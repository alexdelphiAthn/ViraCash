{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataEmpresas                                               }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de empresas.                                                  }
{    Queries de fza_empresas, retenciones, series, IVAs, países y facturación  }
{    emitida.                                                                  }
{******************************************************************************}
unit UniDataEmpresas;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, System.Variants, UniDataGen, Data.DB,
  MemDS, DBAccess, Uni, inLibUser, Datasnap.Provider,
  Datasnap.DBClient, Forms, Windows, Dateutils;

type
  TdmEmpresas = class(TdmBase)
    unqryRetenciones: TUniQuery;
    dsRetenciones: TDataSource;
    unqryIvas: TUniQuery;
    dsIvas: TDataSource;
    dsFacturasEmpresas: TDataSource;
    unqryFacturasEmpresas: TUniQuery;
    dsFacturasLineasEmpresas: TDataSource;
    unqryFacturasLineasEmpresas: TUniQuery;
    unqrySeries: TUniQuery;
    dsSeries: TDataSource;
    unqryBancos: TUniQuery;
    dsBancos: TDataSource;
    dsPaises: TDataSource;
    unqryPaises: TUniQuery;
    procedure unqryTablaGAfterInsert(DataSet: TDataSet);
    procedure unqryTablaGAfterPost(DataSet: TDataSet);
    procedure unqryTablaGBeforeInsert(DataSet: TDataSet);
    procedure DataModuleCreate(Sender: TObject);
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
    procedure unqryRetencionesAfterInsert(DataSet: TDataSet);
    procedure unqryRetencionesBeforePost(DataSet: TDataSet);
    procedure unqryRetencionesBeforeInsert(DataSet: TDataSet);
    procedure unqrySeriesBeforePost(DataSet: TDataSet);
    procedure unqrySeriesAfterPost(DataSet: TDataSet);
    procedure unqrySeriesAfterInsert(DataSet: TDataSet);
    procedure unqryBancosBeforePost(DataSet: TDataSet);
    procedure unqryBancosBeforeDelete(DataSet: TDataSet);
    procedure unqryBancosNewRecord(DataSet: TDataSet);
    procedure unqryTablaGAfterDelete(DataSet: TDataSet);
    procedure unqryTablaGBeforeDelete(DataSet: TDataSet);
  private
    FEncolarPrecioPrestaShop: Boolean;
    FCambioNifPendiente: Boolean;
    FGrabandoFicha: Boolean;
    FCrearClienteTraspasos: Boolean;
    FAlValidarCambioNif: TNotifyEvent;
    FAlGuardarCambioNif: TNotifyEvent;
    // FZ-ISSUE-354: la casilla de recargo cambió en esta edición.
    FRecargoCambiado: Boolean;
    // Clientes a los que se pueden emitir las facturas internas TA/TV.
    FClientesTraspasos: TUniQuery;
    FDsClientesTraspasos: TDataSource;
    procedure AplicarCambiosTrasGrabar(DataSet: TDataSet;
      AConexion: TUniConnection);
    procedure AsegurarClienteTraspasos(DataSet: TDataSet);
    procedure GrabarClienteTraspasos(
      DataSet: TDataSet;
      AConexion: TUniConnection);
    procedure GrabarTotalMaximoLinea(
      DataSet: TDataSet;
      AConexion: TUniConnection);
    procedure SincronizarRecargoClienteTraspasos(
      DataSet: TDataSet;
      AConexion: TUniConnection);
    function CampoPrecioPrestaShopCambiado(
      DataSet: TDataSet): Boolean;
    function ConfirmarCambioCriticoEmpresa(const sAccion: string): Boolean;
    function EmpresaAfectaPrestaShop(
      AConexion: TUniConnection;
      const ACodigoActual, ACodigoAnterior: string): Boolean;
    procedure ValidarSerieTokenizada;
    procedure ValidarSerieBase;
    procedure ValidarSerieOtraEmpresa;
    function SerieHaCambiado(const ACampo: string): Boolean;
    procedure ValidarDatosSerie;
    { Private declarations }
  public
    function NifCambiadoEnEdicion: Boolean;
    function CambiaIdentidadFiscal: Boolean;
    procedure GrabarCambiosDocumento; override;
    procedure ConfirmarCambiosDiferidos; override;
    procedure RestaurarCambiosDiferidos; override;
    property AlValidarCambioNif: TNotifyEvent
      read FAlValidarCambioNif write FAlValidarCambioNif;
    property AlGuardarCambioNif: TNotifyEvent
      read FAlGuardarCambioNif write FAlGuardarCambioNif;
    procedure GetCodigoAutoEmpresa;
    procedure GetCodigoAutoRetencion;
    procedure GetCodigoAutoSerie;
    procedure GetCodigoAutoBanco;
//    function GetLastCodeEmpresa:Integer;
//    function GetZonaDefault:String;
    // Override: abre los lookups (Paises, Ivas). Las queries de detail
    // (Retenciones, Series, Historia/Facturacion) son lazy y se abren
    // al activar su sub-pestaña.
    // El form empuja su dsTablaG; el DM ya no usa GetOwnerForm.
    procedure AsignarMaestroCabecera(ADataSource: TDataSource); override;
    procedure AbrirDetalles; override;
    procedure AsegurarRetencionesAbierta;
    procedure AsegurarSeriesAbierta;
    // Códigos para los desplegables de almacén y caja de la serie.
    function AlmacenesSerie: TArray<string>;
    function CajasSerie: TArray<string>;
    procedure AsegurarBancosAbierta;
    procedure AsegurarHistoriaFacturacionAbierta;
    property CrearClienteAlGrabar: Boolean
      read FCrearClienteTraspasos write FCrearClienteTraspasos;
    procedure RefrescarClientesTraspasos;
    property DsClientesTraspasos: TDataSource read FDsClientesTraspasos;
  end;

implementation

uses
  inLibCadenas, inLibDatasets, inLibSerieTokenizada,
  UniDataValoresAutomaticosRepositorio,
  System.Diagnostics,
  UniDataAperturaConsultas,
  inLibFormatoDocumento, inLibDocumentoFiscal, inLibIBAN, inLibMsgComun,
  inLibMsgFacturas, UniDataPrestaShopEncolado,
  inLibClienteTraspasosEmpresa, UniDataClienteTraspasosEmpresaRepositorio,
  UniDataSeriesEmpresaRepositorio, inLibErroresBBDD, inLibMsgConfiguracion,
  inLibLicenciaAplicacion;

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

const
  // Separadores habituales en series (INFOR.26, A/26) que la lista general
  // de símbolos prohíbe
  SIMBOLOS_PERMITIDOS_SERIE = './';

procedure ForceReferenceToClass(C: TClass); begin end;

function TdmEmpresas.ConfirmarCambioCriticoEmpresa(
  const sAccion: string): Boolean;
begin
  Result := SolicitarConfirmacion(
    Format(SPreguntaCambioCriticoEmpresa, [sAccion]));
end;

function TdmEmpresas.CampoPrecioPrestaShopCambiado(
  DataSet: TDataSet): Boolean;

  function Cambio(const ACampo: string): Boolean;
  begin
    Result := not SameText(
      VarToStr(DataSet.FieldByName(ACampo).OldValue),
      VarToStr(DataSet.FieldByName(ACampo).Value));
  end;

begin
  Result := DataSet.State = dsInsert;
  if DataSet.State = dsEdit then
    Result :=
      Cambio('CODIGO_EMP_EMP') or
      Cambio('ESACTIVO_EMP') or
      Cambio('GRUPO_ZONA_IVA_EMP');
end;

function TdmEmpresas.EmpresaAfectaPrestaShop(
  AConexion: TUniConnection;
  const ACodigoActual, ACodigoAnterior: string): Boolean;
var
  sEmpresaPrestaShop: string;
begin
  sEmpresaPrestaShop := LeerCodigoEmpresaPrestaShop(
    AConexion,
    IdentidadSesion.Usuario);
  Result := SameText(Trim(ACodigoActual), sEmpresaPrestaShop) or
    SameText(Trim(ACodigoAnterior), sEmpresaPrestaShop);
end;

procedure TdmEmpresas.unqryRetencionesAfterInsert(DataSet: TDataSet);
begin
  inherited;
  unqryRetenciones.FindField('CODIGO_RETENCION_EMPRET').AsString := '0';
end;

procedure TdmEmpresas.unqryRetencionesBeforeInsert(DataSet: TDataSet);
begin
  inherited;
    if ( (unqryTablaG.State = dsInsert) or
         (unqryTablaG.State = dsEdit)
       ) then
      unqryTablaG.Post;
end;

procedure TdmEmpresas.unqryRetencionesBeforePost(DataSet: TDataSet);
var
  unqrySol: TUniQuery;
  bSinErrores:Boolean;
  function FindField(const ANombre: string): TField;
  begin
    Result := unqryRetenciones.FindField(ANombre);
  end;
begin
  inherited;
  if ( (unqryTablaG.State = dsInsert) or
       (unqryTablaG.State = dsEdit)
   ) then
    unqryTablaG.Post;
  bSinErrores := True;
  if (FindField('PORCENTAJE_EMPRET').AsInteger <= 0) or
     FindField('PORCENTAJE_EMPRET').IsNull then
  begin
    raise ERangeError.CreateFmt(SErrorPorcentajeRetencionEmpresa,
      [FindField('PORCENTAJE_EMPRET').AsInteger]);
    bSinErrores := False;
  end;
  if bSinErrores then
  begin
    unqrySol := TUniQuery.Create(nil);
    try
      unqrySol.Connection := ConexionPrincipal;
      unqrySol.SQL.Text := 'SELECT * ' +
        '  FROM vi_empresas_retenciones ' +
        ' WHERE CODIGO_EMP_EMPRET = :CODIGO_EMP_EMP' +
        '   AND CODIGO_RETENCION_EMPRET <> :CODIGO_PROPIO';
      unqrySol.ParamByName('CODIGO_EMP_EMP').AsString :=
        FindField('CODIGO_EMP_EMPRET').AsString;
      // Sin el propio registro: al editar se comparaba consigo mismo
      if DataSet.State = dsEdit then
        unqrySol.ParamByName('CODIGO_PROPIO').AsString :=
          VarToStr(FindField('CODIGO_RETENCION_EMPRET').OldValue)
      else
        unqrySol.ParamByName('CODIGO_PROPIO').AsString := '';
      unqrySol.Open;
      if not ExistePeriodoUnico(
           unqrySol,
           FindField('FECHA_DESDE_EMPRET'),
           FindField('FECHA_HASTA_EMPRET')) then
      begin
        raise ERangeError.CreateFmt(SErrorRetencionesEmpresaConcurrentes,
          [FindField('CODIGO_EMP_EMPRET').AsString]);
        bSinErrores := False;
      end;
    finally
      FreeAndNil(unqrySol);
    end;
  end;
  if (bSinErrores) then
  begin
    ActualizarAuditoria(DataSet);
    GetCodigoAutoRetencion;
  end
  else
    Abort;
end;

procedure TdmEmpresas.unqrySeriesAfterInsert(DataSet: TDataSet);
begin
  inherited;
  Dataset.FindField('CODIGO_SERIE_EMPSER').AsString := '0';
  if Dataset.FindField('ESDEFECTO_EMPSER') <> nil then
    Dataset.FindField('ESDEFECTO_EMPSER').AsString := 'N';
end;

procedure TdmEmpresas.unqrySeriesAfterPost(DataSet: TDataSet);
begin
  AsegurarContadoresEmpresa(TUniQuery(DataSet).Connection,
    DataSet.FieldByName('CODIGO_EMP_EMPSER').AsString,
    IdentidadSesion.Usuario);
  AsegurarContadorCompraEmpresa(TUniQuery(DataSet).Connection,
    DataSet.FieldByName('CODIGO_EMP_EMPSER').AsString,
    IdentidadSesion.Usuario);
end;

procedure TdmEmpresas.unqrySeriesBeforePost(DataSet: TDataSet);
var
  unqrySol: TUniQuery;
  bSinErrores:Boolean;
//  sCodigoSerie:String;
  function FindField(const ANombre: string): TField;
  begin
    Result := unqrySeries.FindField(ANombre);
  end;
begin
  inherited;
  // El maestro existente se grabará después del detalle. Refrescarlo
  // aquí descartaba la fila de serie todavía en edición.
  if unqryTablaG.State = dsInsert then
    unqryTablaG.Post;
  bSinErrores := True;
  ValidarSerieTokenizada;
  ValidarSerieBase;
  ValidarDatosSerie;
  ValidarSerieOtraEmpresa;
//    if (State = dsEdit) then
//      sCodigoSerie := FindField('CODIGO_SERIE_EMPSER').AsString
//    else
//      sCodigoSerie := '';
  if bSinErrores then
  begin
    unqrySol := TUniQuery.Create(nil);
    try
      unqrySol.Connection := ConexionPrincipal;
      unqrySol.SQL.Text := 'SELECT * ' +
        '  FROM vi_empresas_series ' +
        ' WHERE CODIGO_EMP_EMPSER = :CODIGO_EMP_EMP';
//      if (sCodigoSerie <> '') then
// unqrySol.SQL.Text := unqrySol.SQL.Text + ' AND CODIGO_SERIE_EMPSER <> ' +
//                                                                 sCodigoSerie;
      unqrySol.ParamByName('CODIGO_EMP_EMP').AsString :=
        FindField('CODIGO_EMP_EMPSER').AsString;
      unqrySol.Open;
    finally
      FreeAndNil(unqrySol);
    end;
  end;
  if (bSinErrores) then
  begin
    ActualizarAuditoria(DataSet);
    GetCodigoAutoSerie;
  end
  else
    Abort;

end;

procedure TdmEmpresas.unqryBancosNewRecord(DataSet: TDataSet);
begin
  inherited;
  // Codigo a 0 -> lo asigna el contador 'EB' en el BeforePost.
  DataSet.FindField('CODIGO_EMPBAN').AsString          := '0';
  DataSet.FindField('ESACTIVO_EMPBAN').AsString        := 'S';
  DataSet.FindField('ESDEFECTO_COBRO_EMPBAN').AsString := 'N';
  DataSet.FindField('ESDEFECTO_PAGO_EMPBAN').AsString  := 'N';
end;

// La pregunta dice qué cuenta se borra: puede haber varias con el mismo
// nombre.
procedure TdmEmpresas.unqryBancosBeforeDelete(DataSet: TDataSet);
var
  sCuenta: string;
begin
  inherited;
  sCuenta := Trim(DataSet.FieldByName('NOMBRE_EMPBAN').AsString + ' ' +
    DataSet.FieldByName('IBAN_EMPBAN').AsString);
  if not SolicitarConfirmacionBorrado(
    Format(SPreguntaBorrarCuentaEmpresa, [sCuenta])) then
    Abort;
end;

procedure TdmEmpresas.unqryBancosBeforePost(DataSet: TDataSet);
var
  sIban, sCCC, sBanco, sDC, sCuenta: string;
  Banco: TUniQuery;
  stErr: TStringList;
begin
  inherited;
  sIban := Trim(DataSet.FieldByName('IBAN_EMPBAN').AsString);
  if (sIban = '') and
     SameText(DataSet.FieldByName('ESACTIVO_EMPBAN').AsString, 'S') and
     ((DataSet.State = dsInsert) or
      SameText(DataSet.FieldByName('ESDEFECTO_PAGO_EMPBAN').AsString,
        'S')) then
  begin
    NotificarAdvertencia(SAvisoIbanCuentaObligatorio);
    Abort;
  end;
  if sIban <> '' then
  begin
    stErr := TStringList.Create;
    try
      if not TIBAN.ValidarIBAN(sIban, stErr) then
      begin
        NotificarAdvertencia(Format(SErrorIbanEmpresa, [Trim(stErr.Text)]));
        Abort;
      end;
    finally
      stErr.Free;
    end;
    sIban := TIBAN.FormatearElectronico(sIban);
    DataSet.FieldByName('IBAN_EMPBAN').AsString := sIban;
    sCCC := TIBAN.ExtraerCCC(sIban);
    if TIBAN.DescomponerCCC(sCCC, sBanco, sDC, sCuenta) then
    begin
      DataSet.FieldByName('ENTIDAD_EMPBAN').AsString := Copy(sBanco, 1, 4);
      DataSet.FieldByName('OFICINA_EMPBAN').AsString := Copy(sBanco, 5, 4);
      DataSet.FieldByName('DIGITO_CONTROL_EMPBAN').AsString := sDC;
      DataSet.FieldByName('CUENTA_EMPBAN').AsString := sCuenta;
      // El nombre visible se obtiene al enlazar con el catálogo de bancos.
      Banco := TUniQuery.Create(nil);
      try
        Banco.Connection := unqryBancos.Connection;
        Banco.SQL.Text :=
          'SELECT CODIGO_BAN FROM fza_bancos WHERE CODIGO_BAN = :COD';
        Banco.ParamByName('COD').AsString := Copy(sBanco, 1, 4);
        Banco.Open;
        if Banco.IsEmpty then
          NotificarAdvertencia(Format(SAvisoEntidadBancariaDesconocida,
            [Copy(sBanco, 1, 4)]))
        else
          DataSet.FieldByName('CODIGO_BAN_EMPBAN').AsString :=
            Banco.Fields[0].AsString;
      finally
        Banco.Free;
      end;
    end;
  end;
  if unqryTablaG.State in dsEditModes then
    unqryTablaG.Post;
  ActualizarAuditoria(DataSet);
  GetCodigoAutoBanco;
end;

procedure TdmEmpresas.unqryTablaGAfterDelete(DataSet: TDataSet);
begin
  try
    try
      if FEncolarPrecioPrestaShop then
        EncolarTodosWebPrestaShop(
          TUniQuery(DataSet).Connection,
          True,
          False,
          IdentidadSesion.Usuario);
      ConfirmarBorradoTransaccional(DataSet);
    except
      RevertirBorradoTransaccional;
      raise;
    end;
  finally
    FEncolarPrecioPrestaShop := False;
  end;
end;

procedure TdmEmpresas.unqryTablaGAfterInsert(DataSet: TDataSet);
begin
  inherited;
  UniDataValoresAutomaticosRepositorio.AplicarValoresPorDefecto(
    ConexionPrincipal, unqryTablaG, 'fza_empresas');
  unqryTablaG.FindField('GRUPO_ZONA_IVA_EMP').AsString :=
       ObtenerValorPorDefecto(
         ConexionPrincipal,
         'vi_ivas_grupos',
         'IVA_IVAGRP',
         'ESDEFAULT_IVA_IVAGRP');
  if unqryTablaG.FindField('FORMATO_DOCUMENTO_EMP') <> nil then
    unqryTablaG.FindField('FORMATO_DOCUMENTO_EMP').AsString :=
      FORMATO_DOCUMENTO_DEFECTO;
  if unqryTablaG.FindField('ESIVA_RECARGO_COMPRAS_EMP') <> nil then
    unqryTablaG.FindField('ESIVA_RECARGO_COMPRAS_EMP').AsString := 'N';
  unqryTablaG.FieldByName(
    'ESLOTES_REPOSICION_EMP').AsString := 'N';
  unqryTablaG.FieldByName('ESOPERATIVA_TRUFA_EMP').AsString := 'N';
  unqryTablaG.FieldByName(
    'ESTOKENS_CALENDARIO_NATURAL_EMP').AsString := 'N';
end;

// Dato de la serie nuevo, o distinto del que está grabado.
function TdmEmpresas.SerieHaCambiado(const ACampo: string): Boolean;
var
  oCampo: TField;
begin
  oCampo := unqrySeries.FieldByName(ACampo);
  Result := (unqrySeries.State = dsInsert) or
    (Trim(VarToStr(oCampo.OldValue)) <> Trim(oCampo.AsString));
end;

procedure TdmEmpresas.ValidarSerieTokenizada;
var
  sSerieTokenizada: string;
begin
  sSerieTokenizada := Trim(
    unqrySeries.FieldByName('SERIE_TOKENIZADA_EMPSER').AsString);
  unqrySeries.FieldByName('SERIE_TOKENIZADA_EMPSER').AsString :=
    sSerieTokenizada;
  if sSerieTokenizada <> '' then
  begin
    if not EsSerieTokenizadaValida(sSerieTokenizada) then
    begin
      raise EValidacionBBDD.CreateFmt(
        SErrorSerieTokenizadaEmpresa,
        [sSerieTokenizada]);
    end;
    if unqryTablaG.FieldByName(
         'ESTOKENS_CALENDARIO_NATURAL_EMP').AsString <> 'S' then
    begin
      raise EValidacionBBDD.Create(
        SErrorSerieTokenizadaCalendarioNoNatural);
    end;
    // FZ-ISSUE-2326: los documentos usan la plantilla. Si cambia, la serie
    // base se recalcula; si no, la pantalla enseñaba la antigua.
    if (Trim(unqrySeries.FieldByName('EMPSER').AsString) = '') or
       SerieHaCambiado('SERIE_TOKENIZADA_EMPSER') then
      unqrySeries.FieldByName('EMPSER').AsString :=
        ResolverSerieTokenizada(sSerieTokenizada, Date);
  end;
end;

// Serie vacía o con un símbolo prohibido: dato del usuario, aviso normal
// (EValidacionBBDD) que dice qué falta, sin la pantalla de error.
procedure TdmEmpresas.ValidarSerieBase;
var
  sSerie: string;
  sSimbolo: string;
begin
  sSerie := unqrySeries.FieldByName('EMPSER').AsString;
  if Trim(sSerie) = '' then
    raise EValidacionBBDD.Create(SErrorSerieEmpresaVacia);
  sSimbolo := PrimerSimboloProhibido(sSerie, PerfilesLectura,
    SIMBOLOS_PERMITIDOS_SERIE);
  if sSimbolo <> '' then
    raise EValidacionBBDD.CreateFmt(SErrorSerieEmpresaSimbolo,
      [sSerie, sSimbolo]);
end;

procedure TdmEmpresas.ValidarDatosSerie;
var
  rSerie: TDatosSerieEmpresa;

  function Texto(const ACampo: string): string;
  begin
    Result := Trim(unqrySeries.FieldByName(ACampo).AsString);
  end;

begin
  rSerie := Default(TDatosSerieEmpresa);
  rSerie.Codigo := Texto('CODIGO_SERIE_EMPSER');
  rSerie.Empresa := Texto('CODIGO_EMP_EMPSER');
  rSerie.Almacen := Texto('CODIGO_ALM_EMPSER');
  rSerie.Caja := Texto('CODIGO_CAJA_EMPSER');
  rSerie.Tipo := Texto('TIPO_DOC_EMPSER');
  rSerie.Subtipo := Texto('SUBTIPO_EMPSER');
  rSerie.Serie := Texto('EMPSER');
  rSerie.SerieTokenizada := Texto('SERIE_TOKENIZADA_EMPSER');
  rSerie.EsDefecto := Texto('ESDEFECTO_EMPSER') = 'S';
  rSerie.FechaDesde :=
    unqrySeries.FieldByName('FECHA_DESDE_EMPSER').AsDateTime;
  rSerie.FechaHasta :=
    unqrySeries.FieldByName('FECHA_HASTA_EMPSER').AsDateTime;
  rSerie.ComprobarTipo := SerieHaCambiado('TIPO_DOC_EMPSER');
  rSerie.ComprobarUbicacion := SerieHaCambiado('CODIGO_ALM_EMPSER') or
    SerieHaCambiado('CODIGO_CAJA_EMPSER');
  ValidarSerieEmpresa(ConexionPrincipal, rSerie);
end;

function TdmEmpresas.AlmacenesSerie: TArray<string>;
begin
  Result := AlmacenesSerieEmpresa(ConexionPrincipal,
    unqryTablaG.FieldByName('CODIGO_EMP_EMP').AsString);
end;

function TdmEmpresas.CajasSerie: TArray<string>;
begin
  Result := CajasSerieEmpresa(ConexionPrincipal,
    unqryTablaG.FieldByName('CODIGO_EMP_EMP').AsString,
    Trim(unqrySeries.FieldByName('CODIGO_ALM_EMPSER').AsString));
end;

// FZ-ISSUE-371: el texto de la serie (o su plantilla) no puede estar en
// otra empresa: la segunda factura chocaría con la clave NUMERO + SERIE.
procedure TdmEmpresas.ValidarSerieOtraEmpresa;
var
  sOtraEmpresa: string;
begin
  sOtraEmpresa := EmpresaQueUsaSerie(ConexionPrincipal,
    unqrySeries.FieldByName('CODIGO_EMP_EMPSER').AsString,
    unqrySeries.FieldByName('EMPSER').AsString,
    unqrySeries.FieldByName('SERIE_TOKENIZADA_EMPSER').AsString,
    unqrySeries.FieldByName('TIPO_DOC_EMPSER').AsString,
    unqrySeries.FieldByName('CODIGO_SERIE_EMPSER').AsString);
  // Dato del usuario, no fallo del programa: EValidacionBBDD se muestra
  // como aviso, sin la pantalla de error.
  if sOtraEmpresa <> '' then
    raise EValidacionBBDD.CreateFmt(SErrorSerieUsadaOtraEmpresa,
      [unqrySeries.FieldByName('EMPSER').AsString, sOtraEmpresa]);
end;

procedure TdmEmpresas.unqryTablaGAfterPost(DataSet: TDataSet);
var
  Conexion: TUniConnection;
begin
  Conexion := TUniQuery(DataSet).Connection;
  try
    AplicarCambiosTrasGrabar(DataSet, Conexion);
  finally
    // En autocommit el Post ya se ha confirmado, incluso si falla un
    // ajuste auxiliar. El guardado transaccional notifica tras su commit.
    if not Conexion.InTransaction then
      ConfirmarCambiosDiferidos;
  end;
end;

procedure TdmEmpresas.AplicarCambiosTrasGrabar(DataSet: TDataSet;
  AConexion: TUniConnection);
var
  oCampoFormato: TField;
  oCampoPie1: TField;
  oCampoPie2: TField;
  oCampoPie3: TField;
  oCampoPie4: TField;
  sCodigo: string;
  sFormato: string;
  unqryPie: TUniQuery;
  unqryFormato: TUniQuery;
begin
  oCampoFormato := DataSet.FindField('FORMATO_DOCUMENTO_EMP');
  if oCampoFormato <> nil then
  begin
    sCodigo := DataSet.FieldByName('CODIGO_EMP_EMP').AsString;
    sFormato := Trim(oCampoFormato.AsString);
    if sFormato = '' then
      sFormato := FORMATO_DOCUMENTO_DEFECTO;
    unqryFormato := TUniQuery.Create(nil);
    try
      unqryFormato.Connection := AConexion;
      unqryFormato.SQL.Text :=
        'UPDATE fza_empresas ' +
        '   SET FORMATO_DOCUMENTO_EMP = :FORMATO ' +
        ' WHERE CODIGO_EMP_EMP = :CODIGO_EMP';
      unqryFormato.ParamByName('FORMATO').AsString := sFormato;
      unqryFormato.ParamByName('CODIGO_EMP').AsString := sCodigo;
      unqryFormato.Execute;
    finally
      FreeAndNil(unqryFormato);
    end;
  end;
  oCampoPie1 := DataSet.FindField('TEXTO_PIE_TICKET_CAJA_1_EMP');
  oCampoPie2 := DataSet.FindField('TEXTO_PIE_TICKET_CAJA_2_EMP');
  oCampoPie3 := DataSet.FindField('TEXTO_PIE_TICKET_CAJA_3_EMP');
  oCampoPie4 := DataSet.FindField('TEXTO_PIE_TICKET_CAJA_4_EMP');
  if (oCampoPie1 <> nil) and
     (oCampoPie2 <> nil) and
     (oCampoPie3 <> nil) and
     (oCampoPie4 <> nil) then
  begin
    sCodigo := DataSet.FieldByName('CODIGO_EMP_EMP').AsString;
    unqryPie := TUniQuery.Create(nil);
    try
      unqryPie.Connection := AConexion;
      unqryPie.SQL.Text :=
        'UPDATE fza_empresas ' +
        '   SET TEXTO_PIE_TICKET_CAJA_1_EMP = :PIE1, ' +
        '       TEXTO_PIE_TICKET_CAJA_2_EMP = :PIE2, ' +
        '       TEXTO_PIE_TICKET_CAJA_3_EMP = :PIE3, ' +
        '       TEXTO_PIE_TICKET_CAJA_4_EMP = :PIE4 ' +
        ' WHERE CODIGO_EMP_EMP = :CODIGO_EMP';
      unqryPie.ParamByName('PIE1').AsString :=
        Copy(Trim(oCampoPie1.AsString), 1, 42);
      unqryPie.ParamByName('PIE2').AsString :=
        Copy(Trim(oCampoPie2.AsString), 1, 42);
      unqryPie.ParamByName('PIE3').AsString :=
        Copy(Trim(oCampoPie3.AsString), 1, 42);
      unqryPie.ParamByName('PIE4').AsString :=
        Copy(Trim(oCampoPie4.AsString), 1, 42);
      unqryPie.ParamByName('CODIGO_EMP').AsString := sCodigo;
      unqryPie.Execute;
    finally
      FreeAndNil(unqryPie);
    end;
  end;
  GrabarClienteTraspasos(DataSet, AConexion);
  AsegurarContadorCompraEmpresa(AConexion,
    DataSet.FieldByName('CODIGO_EMP_EMP').AsString, IdentidadSesion.Usuario);
  GrabarTotalMaximoLinea(DataSet, AConexion);
  SincronizarRecargoClienteTraspasos(DataSet, AConexion);
  try
    if FEncolarPrecioPrestaShop then
      EncolarTodosWebPrestaShop(
        AConexion,
        True,
        False,
        IdentidadSesion.Usuario);
  finally
    FEncolarPrecioPrestaShop := False;
  end;
end;

function DatosClienteTraspasos(
  ADataSet: TDataSet): TDatosClienteTraspasosEmpresa;
begin
  Result := Default(TDatosClienteTraspasosEmpresa);
  Result.CodigoEmpresa := ADataSet.FieldByName('CODIGO_EMP_EMP').AsString;
  Result.RazonSocial := ADataSet.FieldByName('RAZON_SOCIAL_EMP').AsString;
  Result.Nif := ADataSet.FieldByName('NIF_EMP').AsString;
  Result.Movil := ADataSet.FieldByName('MOVIL_EMP').AsString;
  Result.Email := ADataSet.FieldByName('EMAIL_EMP').AsString;
  Result.Direccion1 := ADataSet.FieldByName('DIRECCION1_EMP').AsString;
  Result.Direccion2 := ADataSet.FieldByName('DIRECCION2_EMP').AsString;
  Result.CodigoPostal := ADataSet.FieldByName('CODIGO_POSTAL_EMP').AsString;
  Result.Poblacion := ADataSet.FieldByName('POBLACION_EMP').AsString;
  Result.Provincia := ADataSet.FieldByName('PROVINCIA_EMP').AsString;
  Result.CodigoPais := ADataSet.FieldByName('CODIGO_PAI_EMP').AsString;
  Result.NombrePais := ADataSet.FieldByName('NOMBRE_PAI_EMP').AsString;
  Result.EsRegimenAgricola := SameText(
    ADataSet.FieldByName('ESREGIMENESPECIALAGRICOLA_EMP').AsString, 'S');
  if ADataSet.FindField('ESIVA_RECARGO_COMPRAS_EMP') <> nil then
    Result.EsRecargoEquivalencia := SameText(
      ADataSet.FieldByName('ESIVA_RECARGO_COMPRAS_EMP').AsString, 'S');
end;

procedure TdmEmpresas.AsegurarClienteTraspasos(DataSet: TDataSet);
var
  oCampo: TField;
begin
  // Toda empresa nueva nace con su cliente de traspasos E_<código>, salvo
  // que el usuario ya haya elegido otro en el desplegable.
  oCampo := DataSet.FindField('CODIGO_CLI_TRASPASOS_EMP');
  if Assigned(oCampo) and
     (((DataSet.State = dsInsert) and (Trim(oCampo.AsString) = '')) or
      (FGrabandoFicha and FCrearClienteTraspasos)) then
  begin
    oCampo.AsString := CrearClienteTraspasosEmpresa(
      TUniQuery(DataSet).Connection,
      DatosClienteTraspasos(DataSet),
      IdentidadSesion.Usuario);
    RefrescarClientesTraspasos;
  end;
end;

procedure TdmEmpresas.GrabarClienteTraspasos(
  DataSet: TDataSet;
  AConexion: TUniConnection);
var
  oCampo   : TField;
  oConsulta: TUniQuery;
begin
  // La columna no está en el SQLUpdate del DFM (como el formato de
  // documentos y el pie del ticket): se graba aquí.
  oCampo := DataSet.FindField('CODIGO_CLI_TRASPASOS_EMP');
  if oCampo <> nil then
  begin
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := AConexion;
      oConsulta.SQL.Text :=
        'UPDATE fza_empresas ' +
        '   SET CODIGO_CLI_TRASPASOS_EMP = NULLIF(:CLIENTE, '''') ' +
        ' WHERE CODIGO_EMP_EMP = :CODIGO_EMP';
      oConsulta.ParamByName('CLIENTE').AsString := Trim(oCampo.AsString);
      oConsulta.ParamByName('CODIGO_EMP').AsString :=
        DataSet.FieldByName('CODIGO_EMP_EMP').AsString;
      oConsulta.Execute;
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

// FZ-ISSUE-255. Fuera del SQLUpdate del DFM, como el cliente de traspasos:
// sin el script 20261006_empresas_total_maximo_linea.sql la vista no trae
// la columna y no se graba nada. Vacío o 0 = sin límite (NULL).
procedure TdmEmpresas.GrabarTotalMaximoLinea(
  DataSet: TDataSet;
  AConexion: TUniConnection);
var
  oCampo   : TField;
  oConsulta: TUniQuery;
begin
  oCampo := DataSet.FindField('TOTAL_MAXIMO_LINEA_EMP');
  if oCampo <> nil then
  begin
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := AConexion;
      oConsulta.SQL.Text :=
        'UPDATE fza_empresas ' +
        '   SET TOTAL_MAXIMO_LINEA_EMP = NULLIF(GREATEST(:TOTAL, 0), 0) ' +
        ' WHERE CODIGO_EMP_EMP = :CODIGO_EMP';
      oConsulta.ParamByName('TOTAL').AsCurrency := oCampo.AsCurrency;
      oConsulta.ParamByName('CODIGO_EMP').AsString :=
        DataSet.FieldByName('CODIGO_EMP_EMP').AsString;
      oConsulta.Execute;
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

// FZ-ISSUE-354. El recargo del cliente de traspasos decide si la factura
// TA/TV lleva recargo: si la empresa entra o sale del régimen, su cliente
// la sigue. Sólo cuando cambia la casilla, para no deshacer en cada
// grabación un ajuste hecho a mano en la ficha del cliente.
procedure TdmEmpresas.SincronizarRecargoClienteTraspasos(
  DataSet: TDataSet;
  AConexion: TUniConnection);
var
  oCliente: TField;
begin
  try
    oCliente := DataSet.FindField('CODIGO_CLI_TRASPASOS_EMP');
    if FRecargoCambiado and (oCliente <> nil) then
      ActualizarRecargoClienteTraspasos(
        AConexion,
        oCliente.AsString,
        DatosClienteTraspasos(DataSet).EsRecargoEquivalencia,
        IdentidadSesion.Usuario);
  finally
    FRecargoCambiado := False;
  end;
end;

procedure TdmEmpresas.RefrescarClientesTraspasos;
begin
  if FClientesTraspasos.Active then
    FClientesTraspasos.Refresh;
end;

procedure TdmEmpresas.DataModuleCreate(Sender: TObject);
begin
  inherited;
  // Solo asignaciones de Connection y MasterSource. Los .Open se han
  // movido a AbrirDetalles (callback main thread con overlay visible)
  // para no congelar la UI durante la creacion del data module.
  unqryRetenciones.Connection            := ConexionPrincipal;
  unqrySeries.Connection                 := ConexionPrincipal;
  unqryBancos.Connection                 := ConexionPrincipal;
  unqryIvas.Connection                   := ConexionPrincipal;
  unqryFacturasEmpresas.Connection       := ConexionPrincipal;
  unqryFacturasLineasEmpresas.Connection := ConexionPrincipal;
  unqryPaises.Connection                 := ConexionPrincipal;
  unqryTablaG.AfterPost                  := unqryTablaGAfterPost;
  unqryTablaG.BeforeInsert               := unqryTablaGBeforeInsert;
  unqryTablaG.OnDeleteError := ErrorBorradoTransaccional;
  FClientesTraspasos := TUniQuery.Create(Self);
  FClientesTraspasos.Connection := ConexionPrincipal;
  FClientesTraspasos.SQL.Text := SQL_CLIENTES_TRASPASOS_EMPRESA;
  FClientesTraspasos.ReadOnly := True;
  FDsClientesTraspasos := TDataSource.Create(Self);
  FDsClientesTraspasos.DataSet := FClientesTraspasos;
end;

procedure TdmEmpresas.AsignarMaestroCabecera(ADataSource: TDataSource);
begin
  inherited;
  unqryFacturasEmpresas.MasterSource := ADataSource;
  unqryFacturasLineasEmpresas.MasterSource := ADataSource;
  unqryRetenciones.MasterSource := ADataSource;
  unqrySeries.MasterSource := ADataSource;
  unqryBancos.MasterSource := ADataSource;
end;

procedure TdmEmpresas.AbrirDetalles;
const
  TAG = 'Empresas.AbrirDetalles';
var
  sw: TStopwatch;
begin
  inherited;
  sw := TStopwatch.StartNew;
  // Solo lookups. Las queries de detail (Retenciones, Series,
  // FacturasEmpresas, FacturasLineasEmpresas) son lazy: se abren al
  // activar su pestaña via AsegurarXxxAbierta.
  AbrirConsultaConTiempo(
    unqryPaises, TAG, 'unqryPaises', RegistroLog);
  AbrirConsultaConTiempo(
    unqryIvas, TAG, 'unqryIvas', RegistroLog);
  AbrirConsultaConTiempo(
    FClientesTraspasos, TAG, 'ClientesTraspasos', RegistroLog);
  RegistroLog.RegistrarRendimiento(TAG, 'TOTAL', sw.ElapsedMilliseconds);
end;

procedure TdmEmpresas.AsegurarRetencionesAbierta;
var swQ: TStopwatch;
begin
  if not unqryRetenciones.Active then
  begin
  swQ := TStopwatch.StartNew;
  try
    unqryRetenciones.Open;
    RegistroLog.RegistrarRendimiento('Empresas.Lazy', 'unqryRetenciones OK',
      swQ.ElapsedMilliseconds);
  except
    on E: Exception do
    begin
      RegistroLog.RegistrarRendimiento('Empresas.Lazy',
        'unqryRetenciones ERROR=' + E.Message, swQ.ElapsedMilliseconds);
      raise;
    end;
  end;
  end;
end;

procedure TdmEmpresas.AsegurarSeriesAbierta;
var swQ: TStopwatch;
begin
  if not unqrySeries.Active then
  begin
  swQ := TStopwatch.StartNew;
  try
    unqrySeries.Open;
    RegistroLog.RegistrarRendimiento('Empresas.Lazy', 'unqrySeries OK',
      swQ.ElapsedMilliseconds);
  except
    on E: Exception do
    begin
      RegistroLog.RegistrarRendimiento('Empresas.Lazy',
        'unqrySeries ERROR=' + E.Message, swQ.ElapsedMilliseconds);
      raise;
    end;
  end;
  end;
end;

procedure TdmEmpresas.AsegurarBancosAbierta;
var swQ: TStopwatch;
begin
  if not unqryBancos.Active then
  begin
  swQ := TStopwatch.StartNew;
  try
    unqryBancos.Open;
    RegistroLog.RegistrarRendimiento('Empresas.Lazy', 'unqryBancos OK',
      swQ.ElapsedMilliseconds);
  except
    on E: Exception do
    begin
      RegistroLog.RegistrarRendimiento('Empresas.Lazy',
        'unqryBancos ERROR=' + E.Message, swQ.ElapsedMilliseconds);
      raise;
    end;
  end;
  end;
end;

procedure TdmEmpresas.AsegurarHistoriaFacturacionAbierta;
var swQ: TStopwatch;
begin
  // Las dos queries van en pareja: cabecera + lineas de facturas
  // emitidas a la empresa.
  if not (unqryFacturasEmpresas.Active and
          unqryFacturasLineasEmpresas.Active) then
  begin
  swQ := TStopwatch.StartNew;
  try
    if not unqryFacturasEmpresas.Active then
      unqryFacturasEmpresas.Open;
    if not unqryFacturasLineasEmpresas.Active then
      unqryFacturasLineasEmpresas.Open;
    RegistroLog.RegistrarRendimiento('Empresas.Lazy',
      'unqryFacturasEmpresas+Lineas OK', swQ.ElapsedMilliseconds);
  except
    on E: Exception do
    begin
      RegistroLog.RegistrarRendimiento('Empresas.Lazy',
        'unqryFacturasEmpresas+Lineas ERROR=' + E.Message,
        swQ.ElapsedMilliseconds);
      raise;
    end;
  end;
  end;
end;

procedure TdmEmpresas.GetCodigoAutoEmpresa;
begin
  if unqryTablaG.FindField('CODIGO_EMP_EMP').AsString = '0' then
  begin
      unqryTablaG.FindField('CODIGO_EMP_EMP').AsString :=
                          ObtenerSiguienteContador(
                                                   ConexionPrincipal,
                                                   'EM',
                                                   IdentidadSesion.Usuario);
  end;
  if unqryTablaG.FindField('ORDEN_EMP').AsString = '0' then
  begin
      unqryTablaG.FindField('ORDEN_EMP').AsString :=
                          ObtenerSiguienteContador(
                                                   ConexionPrincipal,
                                                   'EO',
                                                   IdentidadSesion.Usuario);
  end;
end;

procedure TdmEmpresas.unqryTablaGBeforeDelete(DataSet: TDataSet);
var
  sEmpresa: string;
  qryBorrarLineas: TUniQuery;
begin
  inherited;
  FEncolarPrecioPrestaShop := False;
  if not ConfirmarCambioCriticoEmpresa(SAccionBorrarEmpresa) then
  begin
    Abort;
  end;
  if unqryFacturasEmpresas.RecordCount > 0 then
  begin
    if not SolicitarConfirmacion(
      SPreguntaBorrarEmpresaConFacturas) then
    begin
      Abort;
    end;
  end;
  FEncolarPrecioPrestaShop := EmpresaAfectaPrestaShop(
    TUniQuery(DataSet).Connection,
    DataSet.FieldByName('CODIGO_EMP_EMP').AsString,
    '');
  // AfterDelete ya puede apuntar a otra empresa. Limpiar los detalles
  // mientras conservamos la clave, en la misma transaccion del maestro.
  sEmpresa := DataSet.FieldByName('CODIGO_EMP_EMP').AsString;
  IniciarBorradoTransaccional;
  try
    qryBorrarLineas := TUniQuery.Create(nil);
    try
      qryBorrarLineas.Connection := TUniQuery(DataSet).Connection;
      qryBorrarLineas.SQL.Text :=
        'DELETE FROM fza_empresas_retenciones ' +
        'WHERE CODIGO_EMP_EMPRET = :EMPRESA';
      qryBorrarLineas.ParamByName('EMPRESA').AsString := sEmpresa;
      qryBorrarLineas.ExecSQL;
      qryBorrarLineas.SQL.Text :=
        'DELETE FROM fza_empresas_series ' +
        'WHERE CODIGO_EMP_EMPSER = :EMPRESA';
      qryBorrarLineas.ParamByName('EMPRESA').AsString := sEmpresa;
      qryBorrarLineas.ExecSQL;
      qryBorrarLineas.SQL.Text :=
        'DELETE FROM fza_empresas_bancos ' +
        'WHERE CODIGO_EMP_EMPBAN = :EMPRESA';
      qryBorrarLineas.ParamByName('EMPRESA').AsString := sEmpresa;
      qryBorrarLineas.ExecSQL;
    finally
      qryBorrarLineas.Free;
    end;
  except
    RevertirBorradoTransaccional;
    FEncolarPrecioPrestaShop := False;
    raise;
  end;
end;

procedure TdmEmpresas.unqryTablaGBeforeInsert(DataSet: TDataSet);
begin
  inherited;
  if not ConfirmarCambioCriticoEmpresa(SAccionCrearEmpresa) then
  begin
    Abort;
  end;
end;

function TdmEmpresas.NifCambiadoEnEdicion: Boolean;
var
  Nif: TField;
begin
  Nif := unqryTablaG.FindField('NIF_EMP');
  Result := (unqryTablaG.State = dsEdit) and Assigned(Nif) and
    (NormalizarNifLicencia(VarToStr(Nif.OldValue)) <>
     NormalizarNifLicencia(Nif.AsString));
end;

function TdmEmpresas.CambiaIdentidadFiscal: Boolean;
var
  Nombre: string;
  Campo: TField;
begin
  Result := NifCambiadoEnEdicion;
  for Nombre in TArray<string>.Create('CODIGO_EMP_EMP', 'RAZON_SOCIAL_EMP',
    'ESACTIVO_EMP', 'CODIGO_CERTIFICADO_EMP', 'TIPO_CERTIFICADO_EMP',
    'TITULAR_CERTIFICADO_EMP') do
  begin
    Campo := unqryTablaG.FindField(Nombre);
    if Assigned(Campo) and
       (Trim(VarToStr(Campo.OldValue)) <> Trim(Campo.AsString)) then
      Result := True;
  end;
end;

procedure TdmEmpresas.GrabarCambiosDocumento;
begin
  FGrabandoFicha := True;
  try
    inherited;
  finally
    FGrabandoFicha := False;
  end;
end;

procedure TdmEmpresas.ConfirmarCambiosDiferidos;
begin
  inherited;
  if FCambioNifPendiente then
  begin
    FCambioNifPendiente := False;
    if Assigned(FAlGuardarCambioNif) then
      FAlGuardarCambioNif(Self);
  end;
end;

procedure TdmEmpresas.RestaurarCambiosDiferidos;
begin
  FCambioNifPendiente := False;
  inherited;
end;

procedure TdmEmpresas.unqryTablaGBeforePost(DataSet: TDataSet);
var
  bError:Boolean;
  sCodigoAnterior: string;
  sCodigoEmpresa: String;
  sFormatoDocumento: string;
  procedure ExigirDatosObligatorios;
  var
    bEsEspana, bFaltaNif, bFaltaNombre: Boolean;
    sCampo, sMensaje: string;
  begin
    bEsEspana := PaisEsEspana(
      unqryTablaG.FieldByName('CODIGO_PAI_EMP').AsString,
      unqryTablaG.FieldByName('NOMBRE_PAI_EMP').AsString);
    bFaltaNif := bEsEspana and
      (Trim(unqryTablaG.FieldByName('NIF_EMP').AsString) = '');
    bFaltaNombre :=
      unqryTablaG.FieldByName('RAZON_SOCIAL_EMP').AsString = '';
    if bFaltaNombre or bFaltaNif then
    begin
      sCampo := 'RAZON_SOCIAL_EMP';
      if bFaltaNombre and bFaltaNif then
        sMensaje := SErrorFaltanRazonSocialNifEmpresa
      else if bFaltaNombre then
        sMensaje := Format(SErrorBBDDCampoObligatorio,
          [SEtiquetaRazonSocialEmpresa])
      else
      begin
        sCampo := 'NIF_EMP';
        sMensaje := SErrorFaltaNifEmpresa;
      end;
      unqryTablaG.FieldByName(sCampo).FocusControl;
      raise ECampoObligatorioBBDD.Create(sCampo, sMensaje);
    end;
  end;
  function FindField(const ANombre: string): TField;
  begin
    Result := unqryTablaG.FindField(ANombre);
  end;
begin
  if DataSet.FieldByName('ESLOTES_REPOSICION_EMP').AsString <> 'S' then
    DataSet.FieldByName('ESOPERATIVA_TRUFA_EMP').AsString := 'N';
  inherited;
  FEncolarPrecioPrestaShop := False;
  FRecargoCambiado := False;
  FCambioNifPendiente := False;
  FindField('RAZON_SOCIAL_EMP').AsString :=
    Trim(FindField('RAZON_SOCIAL_EMP').AsString);
  // Validar antes de grabar detalles también en altas (FZ-ISSUE-845).
  ExigirDatosObligatorios;
  if PaisEsEspana(FindField('CODIGO_PAI_EMP').AsString,
      FindField('NOMBRE_PAI_EMP').AsString) and
     not DocumentoFiscalValido(FindField('NIF_EMP').AsString) then
  begin
    FindField('NIF_EMP').FocusControl;
    raise EValidacionBBDD.CreateFmt(SErrorNifEmpresaFactura,
      [MensajeDocumentoFiscalInvalido(FindField('NIF_EMP').AsString)]);
  end;
  if NifCambiadoEnEdicion then
  begin
    if not SolicitarConfirmacion(SPreguntaGuardarNifEmpresa) then
      Abort;
    FCambioNifPendiente := True;
  end
  else if (DataSet.State = dsEdit) and DataSet.Modified and
          CambiaIdentidadFiscal and
          not ConfirmarCambioCriticoEmpresa(SAccionEditarEmpresa) then
    Abort;
  if FCambioNifPendiente and Assigned(FAlValidarCambioNif) then
  begin
    if unqryTablaG.Connection.InTransaction and not FGrabandoFicha then
      raise EValidacionBBDD.Create(SErrorCambiarNifTransaccionActiva);
    FAlValidarCambioNif(Self);
  end;
  bError := False;
  if ((unqryRetenciones.State = dsInsert) or
      (unqryRetenciones.State = dsEdit)) then
         unqryRetenciones.Post;
  if FindField('FORMATO_DOCUMENTO_EMP') <> nil then
    begin
      sFormatoDocumento := Trim(
        FindField('FORMATO_DOCUMENTO_EMP').AsString);
      if sFormatoDocumento = '' then
        sFormatoDocumento := FORMATO_DOCUMENTO_DEFECTO;
      if Pos(',', sFormatoDocumento) > 0 then
      begin
        raise ERangeError.Create(SErrorFormatoDocumentoConComa);
      end;
      FindField('FORMATO_DOCUMENTO_EMP').AsString :=
        sFormatoDocumento;
    end;
    if FindField('TEXTO_PIE_TICKET_CAJA_1_EMP') <> nil then
      FindField('TEXTO_PIE_TICKET_CAJA_1_EMP').AsString :=
        Copy(Trim(FindField('TEXTO_PIE_TICKET_CAJA_1_EMP').AsString), 1, 42);
    if FindField('TEXTO_PIE_TICKET_CAJA_2_EMP') <> nil then
      FindField('TEXTO_PIE_TICKET_CAJA_2_EMP').AsString :=
        Copy(Trim(FindField('TEXTO_PIE_TICKET_CAJA_2_EMP').AsString), 1, 42);
    if FindField('TEXTO_PIE_TICKET_CAJA_3_EMP') <> nil then
      FindField('TEXTO_PIE_TICKET_CAJA_3_EMP').AsString :=
        Copy(Trim(FindField('TEXTO_PIE_TICKET_CAJA_3_EMP').AsString), 1, 42);
    if FindField('TEXTO_PIE_TICKET_CAJA_4_EMP') <> nil then
      FindField('TEXTO_PIE_TICKET_CAJA_4_EMP').AsString :=
        Copy(Trim(FindField('TEXTO_PIE_TICKET_CAJA_4_EMP').AsString), 1, 42);
    sCodigoEmpresa := Trim(FindField('CODIGO_EMP_EMP').AsString);
    if (sCodigoEmpresa = '') or
       SimbolosProhibidos(sCodigoEmpresa, PerfilesLectura) then
    begin
      raise ERangeError.CreateFmt(SErrorCodigoEmpresa,
                                 [sCodigoEmpresa]);
    end;
  if bError then
    Abort
  else
  begin
    GetCodigoAutoEmpresa;
    sCodigoAnterior := '';
    if DataSet.State = dsEdit then
      sCodigoAnterior := VarToStr(
        DataSet.FieldByName('CODIGO_EMP_EMP').OldValue);
    FRecargoCambiado := (DataSet.State = dsEdit) and
      (FindField('ESIVA_RECARGO_COMPRAS_EMP') <> nil) and
      not SameText(
        VarToStr(FindField('ESIVA_RECARGO_COMPRAS_EMP').OldValue),
        FindField('ESIVA_RECARGO_COMPRAS_EMP').AsString);
    FEncolarPrecioPrestaShop :=
      CampoPrecioPrestaShopCambiado(DataSet) and
      EmpresaAfectaPrestaShop(
        TUniQuery(DataSet).Connection,
        DataSet.FieldByName('CODIGO_EMP_EMP').AsString,
        sCodigoAnterior);
    // El alta y el enlace se hacen al final de las validaciones,
    // dentro de la transacción de guardado de la ficha.
    AsegurarClienteTraspasos(DataSet);
  end;
end;

procedure TdmEmpresas.GetCodigoAutoRetencion;
begin
  if unqryRetenciones.FindField('CODIGO_RETENCION_EMPRET').AsString = '0' then
  begin
      unqryRetenciones.FindField('CODIGO_RETENCION_EMPRET').AsString :=
                          ObtenerSiguienteContador(
                                                   ConexionPrincipal,
                                                   'RT',
                                                   IdentidadSesion.Usuario);
    end;
end;

procedure TdmEmpresas.GetCodigoAutoSerie;
begin
  if unqrySeries.FindField('CODIGO_SERIE_EMPSER').AsString = '0' then
  begin
      unqrySeries.FindField('CODIGO_SERIE_EMPSER').AsString :=
                         ObtenerSiguienteContador(
                                                  ConexionPrincipal,
                                                  'ES',
                                                  IdentidadSesion.Usuario);
  end;
end;

procedure TdmEmpresas.GetCodigoAutoBanco;
begin
  if unqryBancos.FindField('CODIGO_EMPBAN').AsString = '0' then
  begin
      unqryBancos.FindField('CODIGO_EMPBAN').AsString :=
                         ObtenerSiguienteContador(
                                                  ConexionPrincipal,
                                                  'EB',
                                                  IdentidadSesion.Usuario);
  end;
end;





initialization
  RegistrarDataModule(TdmEmpresas);
  ForceReferenceToClass(TdmEmpresas);
end.
