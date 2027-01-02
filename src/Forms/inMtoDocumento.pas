{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoDocumento                                                }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       27/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Ancestro común para mantenimientos de documentos de compra y venta.       }
{******************************************************************************}
unit inMtoDocumento;

interface

uses
  Winapi.Messages, Data.DB, Vcl.ExtCtrls, cxButtons, cxLabel, cxGridDBTableView, cxPC,
  inMtoGen, inLibDocumentoIntf, inLibValidacionDocumento,
  inLibVentanaEmbebidaIntf, inLibPrecargaComprasIntf,
  inLibPrecargaCompras, inLibFotoMiniaturaMtoVcl;

const
  WM_AVISO_LINEA_RECHAZADA = WM_APP + 260;

type
  TfrmMtoDocumento = class(TfrmMtoGen)
  private
    FAvisoLineaRechazada: string;
    // FZ-ISSUE-2608: alta que se grabó solo para poder ponerle líneas.
    FSerieAltaPorLineas: string;
    FNumeroAltaPorLineas: string;
    FConfiguracionDocumento: TConfiguracionDocumento;
    FEstrategiaDocumento: IEstrategiaDocumento;
    FVistaLineasDocumento: TcxGridDBTableView;
    FRepositorioPrecarga: IRepositorioPrecargaCompras;
    FPrecargaCompras: TPrecargaCompras;
    FPanelPrecarga: TPanel;
    FBotonPrecarga: TcxButton;
    FBotonGuardarPrecarga: TcxButton;
    FResumenPrecarga: TcxLabel;
    FPrecargaAceptada: Boolean;
    FPerfilPrecargaLeido: Boolean;
    FRolPrecarga: TRolAperturaMantenimiento;
    FConsultaDesdePerfil: Boolean;
    FRolListaPrecarga: TRolAperturaMantenimiento;
    FRetornoListaPendiente: Boolean;
    FRestaurandoLista: Boolean;
    FEventoRetornoInstalado: Boolean;
    FEventoCambioPaginaAnterior: TcxPageChangingEvent;
    FMiniaturaFoto: TMiniaturaFotoMto;
    function UsaPrecargaCompras: Boolean;
    function RestriccionUsuarioDocumento: string;
    procedure AsegurarPrecargaCompras;
    procedure CrearPanelPrecarga;
    procedure ActualizarPanelPrecarga;
    procedure CambiarSeriesPrecarga;
    procedure PrecargaSeriesClick(Sender: TObject);
    procedure LeerPerfilPrecarga;
    function HayConsultaPrincipalEnPerfil: Boolean;
    procedure GuardarPrecarga;
    procedure GuardarPrecargaClick(Sender: TObject);
    procedure ValidarCambioConsultaPrecarga;
    procedure PrepararRetornoDeBusqueda(const ABusq: string);
    procedure InstalarEventoRetornoLista;
    function DebeRestaurarLista(ANuevaPagina: TcxTabSheet): Boolean;
    procedure RetornarAListaNormal;
    procedure PaginaPrecargaCambiando(Sender: TObject;
      NewPage: TcxTabSheet; var AllowChange: Boolean);
    function SeleccionarSeriesPrecarga(
      const ACatalogo: TSeriesPrecargaCompra;
      const ASeleccion: TArray<string>;
      out ANuevaSeleccion: TArray<string>): Boolean;
    function HayLineaPendiente(ALineas: TDataSet): Boolean;
    function DescartarLineaEnCurso: Boolean;
    procedure ResincronizarVistaLineas(ALineas: TDataSet);
    function PuedePublicarLineaAlSalir: Boolean;
    procedure OfrecerEliminarSinLineas(AAlCerrar: Boolean);
    procedure WMAvisoLineaRechazada(var Msg: TMessage);
      message WM_AVISO_LINEA_RECHAZADA;
  protected
    procedure NotificarGuardado; override;
    procedure RecuperarFocoTrasGrabar; override;
    procedure ConfirmarEdicionConStock(ALineas: TDataSet);
    procedure AvisarAltaCompraSinSeries;
    // FZ-ISSUE-430: lineas cuya edicion sin grabar se descarta con
    // «Cancelar» y con Esc. Nil: el documento no participa.
    function LineasCancelables: TDataSet; virtual;
    procedure ActualizarPrendasTrasCancelar; virtual;
    // Como CerrarLineaAlSalirRejilla, pero el aviso de una linea que no
    // se puede grabar no sale dentro del cambio de foco (FZ-ISSUE-430).
    procedure CerrarLineaAlSalirSinAviso(ALineas: TDataSet;
      ABotonBorrar: TcxButton; const ACampos: array of string);
    procedure LimpiarAvisoLineaRechazada;
    // Las líneas necesitan el número de la cabecera: un alta se graba al
    // empezar la primera. Si al dejar el documento no tiene ninguna, se
    // ofrece eliminarlo y se devuelve su número (FZ-ISSUE-2608).
    procedure GrabarCabeceraPorLineas(ACabecera, ALineas: TDataSet;
      const AConfiguracion: TConfiguracionDocumento;
      AValidarCabecera: TAccionCabeceraDocumento);
    function ResolverCambiosAlNavegar: Boolean; override;
    procedure InicializarDocumento(
      const AConfiguracion: TConfiguracionDocumento);
    function ConfiguracionPersistenciaDocumento(
      const AMensajeCabeceraNoDisponible: string
    ): TConfiguracionDocumento;
    function ConfiguracionTallasDocumento:
      TConfiguracionDocumento;
    procedure AsignarVistaLineasDocumento(
      AVista: TcxGridDBTableView);
    procedure RestaurarListaNormalCompras(
      ARol: TRolAperturaMantenimiento); virtual;
    property ConfiguracionDocumento: TConfiguracionDocumento
      read FConfiguracionDocumento;
    property EstrategiaDocumento: IEstrategiaDocumento
      read FEstrategiaDocumento;
  public
    destructor Destroy; override;
    procedure CrearTablaPrincipal; override;
    procedure ResolverArtSkuActivo(
      out ACodArt, ACodSku: string); override;
    function DataSourcesParaFoto: TArray<TDataSource>; override;
    function SqlRestriccionUsuario: string; override;
    function PrepararPrecarga(
      ARol: TRolAperturaMantenimiento): Boolean; override;
    procedure PrepararBusquedaExterna(const ABusq: string); override;
    function CancelarEdicionConEscape: Boolean; override;
    function CloseQuery: Boolean; override;
  published
    procedure btnCancelarClick(Sender: TObject);
  end;

implementation

uses
  inLibMensajesVcl,
  System.SysUtils, System.Classes, Winapi.Windows, Vcl.Controls, Vcl.Dialogs,
  Vcl.Forms, System.UITypes, inLibErroresBBDD,
  cxEdit, cxGridCustomTableView, cxGridDBDataDefinitions, cxGrid,
  cxLookAndFeels, inLibColumnasDocumento, inLibDocumento, inLibDatasets,
  inLibFiltroUsuario, inLibMsgCompras, inLibMsgComun,
  UniDataValoresAutomaticosRepositorio,
  inLibPerfilesUsuarioIntf, inLibPerfilesUsuarioValores,
  inLibPrecargaMantenimientos, inMtoGenPresentacionPerfilesVcl,
  UniDataGen, UniDataPrecargaCompras, inMtoModalFiltroCompras,
  System.Variants, inLibMsgVentas, inLibPermisosIntf,
  UniDataNumeracionDocumentos;

const
  CLAVE_PRECARGA_COMPRAS = 'oPrecargaSeriesPrimeraLista';

{$R *.dfm}

destructor TfrmMtoDocumento.Destroy;
begin
  FreeAndNil(FPrecargaCompras);
  FRepositorioPrecarga := nil;
  FEstrategiaDocumento := nil;
  AsignarVistaLineasDocumento(nil);
  inherited;
end;

// Al recorrer las líneas para comprobar cantidades y variantes se
// publica la edición. Si se rechaza por stock, se cancela el guardado
// y el lector queda preparado sobre la fila que se acaba de recuperar.
procedure TfrmMtoDocumento.ConfirmarEdicionConStock(ALineas: TDataSet);
begin
  if Assigned(ALineas) and (ALineas.State = dsEdit) then
  begin
    try
      ALineas.CheckBrowseMode;
    except
      on E: EStockNoConfirmado do
      begin
        RecuperarFocoTrasGrabar;
        raise;
      end;
    end;
  end;
end;

procedure TfrmMtoDocumento.NotificarGuardado;
begin
  AvisarGuardadoConLector_fza(GetParentForm(Self));
end;

procedure TfrmMtoDocumento.RecuperarFocoTrasGrabar;
begin
  EnfocarArticuloDocumento(FVistaLineasDocumento);
end;

procedure TfrmMtoDocumento.AvisarAltaCompraSinSeries;
var
  Series: TStringList;
  Empresa, Tipo: string;
begin
  Empresa := Trim(UbicacionSesion.Empresa);
  Tipo := ConfiguracionDocumento.TipoContador;
  Series := TStringList.Create;
  try
    CargarSeriesEmpresa(ConexionPrincipal, Empresa, Tipo, Series);
    if Series.Count = 0 then
      ShowMessage_fza(Self, Format(SAvisoAltaCompraSinSeries,
        [Tipo, Empresa]));
  finally
    Series.Free;
  end;
end;

procedure TfrmMtoDocumento.InicializarDocumento(
  const AConfiguracion: TConfiguracionDocumento);
begin
  ValidarConfiguracionDocumento(AConfiguracion);
  FConfiguracionDocumento := AConfiguracion;
  FEstrategiaDocumento :=
    CrearEstrategiaDocumento(FConfiguracionDocumento);
end;

procedure TfrmMtoDocumento.AsignarVistaLineasDocumento(
  AVista: TcxGridDBTableView);
begin
  FVistaLineasDocumento := AVista;
  // FZ-ISSUE-1096: el proyecto deja ScrollbarMode = sbmDefault y, con el
  // ajuste de Windows que oculta las barras (por defecto en Windows 11),
  // la barra horizontal solo aparece al pasar el ratón. En las líneas
  // (tallas en horizontal, columnas del documento) quedaban columnas
  // fuera de la vista sin forma visible de llegar a ellas.
  if Assigned(AVista) and (AVista.Control is TcxGrid) then
    TcxGrid(AVista.Control).LookAndFeel.ScrollbarMode := sbmClassic;
end;

function TfrmMtoDocumento.ConfiguracionPersistenciaDocumento(
  const AMensajeCabeceraNoDisponible: string
): TConfiguracionDocumento;
begin
  Result := FConfiguracionDocumento;
  Result.MensajeCabeceraNoDisponible :=
    AMensajeCabeceraNoDisponible;
end;

function TfrmMtoDocumento.ConfiguracionTallasDocumento:
  TConfiguracionDocumento;
begin
  Result := FConfiguracionDocumento;
  Result.MensajeCabeceraNoDisponible := Format(
    SErrorCrearSeleccionarDocumentoAntesLineas,
    [FConfiguracionDocumento.NombreSingular]);
  Result.DocumentoConArticulo :=
    FConfiguracionDocumento.NombreSingular;
  Result.CampoEstadoCabecera :=
    FConfiguracionDocumento.CampoPivoteCabecera;
  Result.ValorEstadoCabecera := 'N';
  Result.CancelarLineaSoloSinNumero := True;
end;

function TfrmMtoDocumento.LineasCancelables: TDataSet;
begin
  Result := nil;
end;

// Hay algo sin grabar en las lineas: una linea en edicion, una en
// inserción con artículo o un editor de celda abierto.
function TfrmMtoDocumento.HayLineaPendiente(ALineas: TDataSet): Boolean;
var
  oEdicion: TcxGridEditingController;
begin
  Result := ALineas.Active and
    ((ALineas.State = dsEdit) or
     ((ALineas.State = dsInsert) and
      LineaCompraTieneArticulo(ALineas, FConfiguracionDocumento)));
  if (not Result) and Assigned(FVistaLineasDocumento) then
  begin
    oEdicion := FVistaLineasDocumento.Controller.EditingController;
    Result := oEdicion.IsEditing;
  end;
end;

// La fila descartada no debe seguir pintada: si la rejilla tiene mas
// filas que las lineas (visto al revalidar FZ-ISSUE-430), se recarga.
procedure TfrmMtoDocumento.ResincronizarVistaLineas(ALineas: TDataSet);
var
  oControlador: TcxGridDBDataController;
begin
  if Assigned(FVistaLineasDocumento) and ALineas.Active and
     not (ALineas.State in dsEditModes) then
  begin
    oControlador := FVistaLineasDocumento.DataController;
    if (oControlador.DataSet = ALineas) and
       (not oControlador.DataModeController.GridMode) and
       (oControlador.RecordCount <> ALineas.RecordCount) then
    begin
      RegistroLog.RegistrarAviso(Format(
        '%s: la rejilla de lineas tenia %d filas y el documento %d; ' +
        'se recarga.',
        [ClassName, oControlador.RecordCount, ALineas.RecordCount]));
      ALineas.DisableControls;
      ALineas.EnableControls;
    end;
  end;
end;

// FZ-ISSUE-430: lo que no se ha grabado en las lineas se descarta. No
// depende de donde este el foco ni de a que origen este enlazada la
// rejilla. True si habia algo que descartar.
function TfrmMtoDocumento.DescartarLineaEnCurso: Boolean;
var
  oEdicion: TcxGridEditingController;
  oLineas: TDataSet;
begin
  Result := False;
  oLineas := LineasCancelables;
  if Assigned(oLineas) then
  begin
    Result := HayLineaPendiente(oLineas);
    if Result then
      RegistroLog.RegistrarInformacion(Format(
        '%s: se descarta la linea sin grabar (estado %d).',
        [ClassName, Ord(oLineas.State)]));
    if Assigned(FVistaLineasDocumento) then
      FVistaLineasDocumento.BeginUpdate;
    oLineas.DisableControls;
    try
      if Assigned(FVistaLineasDocumento) then
      begin
        oEdicion := FVistaLineasDocumento.Controller.EditingController;
        if oEdicion.IsEditing then
          oEdicion.HideEdit(False);
      end;
      DescartarLineaAlCancelar(oLineas);
    finally
      try
        oLineas.EnableControls;
      finally
        if Assigned(FVistaLineasDocumento) then
          FVistaLineasDocumento.EndUpdate;
      end;
    end;
    ResincronizarVistaLineas(oLineas);
  end;
end;

function TfrmMtoDocumento.PuedePublicarLineaAlSalir: Boolean;
var
  Destino: TWinControl;
begin
  Destino := Screen.ActiveControl;
  // Grabar y Refrescar deciden qué hacer con la edición. Al pasar a
  // Lista se deja pendiente para que el usuario pueda refrescarla.
  Result := not RefrescandoDatos and
    not (csDestroying in ComponentState) and Assigned(Destino) and
    ContainsControl(Destino) and (Destino <> btnGrabar) and
    (Destino <> btnCancelar) and (Destino <> pcPantalla) and
    (not pcPantalla.ContainsControl(Destino) or
     tsFicha.ContainsControl(Destino));
end;

procedure TfrmMtoDocumento.LimpiarAvisoLineaRechazada;
begin
  FAvisoLineaRechazada := '';
end;

procedure TfrmMtoDocumento.CerrarLineaAlSalirSinAviso(ALineas: TDataSet;
  ABotonBorrar: TcxButton; const ACampos: array of string);
begin
  // FZ-ISSUE-2920. Borrar decide sobre el alta seleccionada. Cancelarla
  // al cambiar el foco situaría el clic sobre el último artículo real.
  if PuedePublicarLineaAlSalir and
     not ((Screen.ActiveControl = ABotonBorrar) and
          (ALineas.State = dsInsert)) then
  begin
    try
      CerrarLineaAlSalirRejilla(ALineas, ACampos);
    except
      on E: EValidacionBBDD do
      begin
        // El diálogo se difiere para completar el cambio de foco.
        FAvisoLineaRechazada := E.Message;
        RegistroLog.RegistrarAviso(
          ClassName + ': linea sin grabar al salir de la rejilla: ' +
          E.Message);
        if HandleAllocated and not (csDestroying in ComponentState) then
          PostMessage(Handle, WM_AVISO_LINEA_RECHAZADA, 0, 0);
      end;
    end;
  end;
end;

procedure TfrmMtoDocumento.WMAvisoLineaRechazada(var Msg: TMessage);
var
  oLineas: TDataSet;
  sAviso: string;
begin
  sAviso := FAvisoLineaRechazada;
  LimpiarAvisoLineaRechazada;
  oLineas := LineasCancelables;
  if (sAviso <> '') and Assigned(oLineas) and oLineas.Active and
     (oLineas.State in dsEditModes) and
     PuedePublicarLineaAlSalir and
     not (Screen.ActiveControl is TcxCustomButton) then
    MessageDlg_fza(sAviso, mtWarning, [mbOK], 0);
end;

procedure TfrmMtoDocumento.GrabarCabeceraPorLineas(ACabecera,
  ALineas: TDataSet; const AConfiguracion: TConfiguracionDocumento;
  AValidarCabecera: TAccionCabeceraDocumento);
var
  bAlta: Boolean;
begin
  bAlta := Assigned(ACabecera) and (ACabecera.State = dsInsert);
  AsegurarCabeceraPersistidaDocumento(ACabecera, ALineas, AConfiguracion,
    AValidarCabecera);
  if bAlta and (ACabecera.State = dsBrowse) then
  begin
    FSerieAltaPorLineas := ACabecera.FieldByName(
      FConfiguracionDocumento.CampoSerieCabecera).AsString;
    FNumeroAltaPorLineas := ACabecera.FieldByName(
      FConfiguracionDocumento.CampoNumeroCabecera).AsString;
  end;
end;

// Pregunta una sola vez por documento, con «No» marcado. Al navegar solo si
// sigue siendo el actual; al cerrar, aunque se haya cambiado de fila.
procedure TfrmMtoDocumento.OfrecerEliminarSinLineas(AAlCerrar: Boolean);
var
  oCabecera, oLineas: TDataSet;
  sCampos, sEmpresa, sNumero, sSerie: string;
  bActual: Boolean;
begin
  sSerie := FSerieAltaPorLineas;
  sNumero := FNumeroAltaPorLineas;
  oCabecera := dsTablaG.DataSet;
  if (sNumero <> '') and Assigned(oCabecera) and oCabecera.Active and
     not (oCabecera.State in dsEditModes) then
  begin
    bActual := SameText(sSerie, oCabecera.FieldByName(
        FConfiguracionDocumento.CampoSerieCabecera).AsString) and
      SameText(sNumero, oCabecera.FieldByName(
        FConfiguracionDocumento.CampoNumeroCabecera).AsString);
    if bActual or AAlCerrar then
    begin
      FNumeroAltaPorLineas := '';
      sCampos := FConfiguracionDocumento.CampoSerieCabecera + ';' +
        FConfiguracionDocumento.CampoNumeroCabecera;
      if PuedeAccionMtoVigente(apmBorrar) and
         DocumentoSinLineas(ConexionTrabajo, FConfiguracionDocumento,
           sSerie, sNumero) and
         (bActual or oCabecera.Locate(sCampos,
           VarArrayOf([sSerie, sNumero]), [])) and
         (MessageDlg_fza(Self, Format(SPreguntaEliminarDocumentoSinLineas,
           [sSerie + '/' + sNumero]), mtConfirmation, [mbYes, mbNo], 0,
           mbNo) = mrYes) then
      begin
        sEmpresa := oCabecera.FieldByName('CODIGO_EMP_' +
          FConfiguracionDocumento.PrefijoCabecera).AsString;
        // Una línea en blanco a medias se grabaría al mover la cabecera.
        oLineas := LineasCancelables;
        if Assigned(oLineas) and oLineas.Active and
           (oLineas.State in dsEditModes) then
          oLineas.Cancel;
        EliminarRegistroConfirmado;
        if DevolverNumeroDocumento(ConexionTrabajo,
             FConfiguracionDocumento, sEmpresa, sSerie, sNumero,
             IdentidadSesion.Usuario) then
          RegistroLog.RegistrarInformacion(Format(
            '%s: eliminado %s/%s sin líneas; se devuelve su número.',
            [ClassName, sSerie, sNumero]));
      end;
    end;
  end;
end;

function TfrmMtoDocumento.ResolverCambiosAlNavegar: Boolean;
begin
  Result := inherited ResolverCambiosAlNavegar;
  if Result then
    OfrecerEliminarSinLineas(False);
end;

function TfrmMtoDocumento.CloseQuery: Boolean;
begin
  Result := inherited CloseQuery;
  if Result then
    OfrecerEliminarSinLineas(True);
end;

procedure TfrmMtoDocumento.ActualizarPrendasTrasCancelar;
begin
end;

procedure TfrmMtoDocumento.btnCancelarClick(Sender: TObject);
var
  oLineas: TDataSet;
begin
  // FZ-ISSUE-430: la linea rechazada al grabar seguia en pantalla si
  // «Cancelar» se pulsaba con el foco fuera de la rejilla.
  DescartarLineaEnCurso;
  inherited;
  if tdmDataModule is TdmBase then
    TdmBase(tdmDataModule).CancelarCambiosDiferidosDocumento;
  oLineas := LineasCancelables;
  if Assigned(oLineas) then
    ResincronizarVistaLineas(oLineas);
  // CancelUpdates no dispara AfterPost ni AfterDelete.
  ActualizarPrendasTrasCancelar;
end;

// Esc: primero descarta la linea a medias; solo si no habia nada que
// descartar se vuelve a la lista.
function TfrmMtoDocumento.CancelarEdicionConEscape: Boolean;
begin
  Result := DescartarLineaEnCurso;
end;

procedure TfrmMtoDocumento.ResolverArtSkuActivo(
  out ACodArt, ACodSku: string);
begin
  ACodArt := '';
  ACodSku := '';
  if not ListaFiltradaVacia then
    ResolverArtSkuActivoDocumento(
      FVistaLineasDocumento, ACodArt, ACodSku);
end;

function TfrmMtoDocumento.DataSourcesParaFoto:
  TArray<TDataSource>;
begin
  Result := DataSourcesParaFotoDocumento(
    dsTablaG, FVistaLineasDocumento);
end;

function TfrmMtoDocumento.SqlRestriccionUsuario: string;
begin
  Result := RestriccionUsuarioDocumento;
  if UsaPrecargaCompras and (tdmDataModule is TdmBase) then
    Result := CualificarRestriccionPrecargaCompras(
      TdmBase(tdmDataModule).unqryTablaG, FConfiguracionDocumento, Result);
end;

function TfrmMtoDocumento.RestriccionUsuarioDocumento: string;
begin
  Result := SqlFiltroDocumento(
    ContextoSesion,
    ParametrosApp,
    FConfiguracionDocumento.PrefijoCabecera,
    FConfiguracionDocumento.FiltraCaja);
end;

function TfrmMtoDocumento.UsaPrecargaCompras: Boolean;
begin
  Result := (FConfiguracionDocumento.Sentido = sdCompra) and
    (FConfiguracionDocumento.TipoDocumento in [tdPedido, tdAlbaran]);
end;

procedure TfrmMtoDocumento.CrearTablaPrincipal;
begin
  FreeAndNil(FPrecargaCompras);
  FRepositorioPrecarga := nil;
  FPerfilPrecargaLeido := False;
  FPrecargaAceptada := False;
  FConsultaDesdePerfil := False;
  FRetornoListaPendiente := False;
  FRolListaPrecarga := ramPrimeraLista;
  if Assigned(FPanelPrecarga) then
    FPanelPrecarga.Visible := False;
  inherited;
  VincularBarraAlRegistro;
  // FZ-ISSUE-1090: el documento nuevo se crea con «Nuevo». La flecha abajo
  // sobre el último de la lista no puede dar de alta uno vacío.
  cxGrdDBTabPrin.OptionsData.Appending := False;
  // Foto de la línea activa bajo el icono de la barra derecha; sigue al
  // registro y abre el visor igual que Ctrl+F.
  if not Assigned(FMiniaturaFoto) and Assigned(FotosArticulos) then
    FMiniaturaFoto := TMiniaturaFotoMto.Create(Self, pButtonRightBar,
      pButtonBDStat, FotosArticulos, ResolverArtSkuActivo,
      DataSourcesParaFoto, actFotoArticulo);
end;

procedure TfrmMtoDocumento.AsegurarPrecargaCompras;
begin
  if not Assigned(FPrecargaCompras) and UsaPrecargaCompras and
     (tdmDataModule is TdmBase) then
  begin
    FRepositorioPrecarga := CrearRepositorioPrecargaCompras(
      TdmBase(tdmDataModule).unqryTablaG, FConfiguracionDocumento,
      RestriccionUsuarioDocumento);
    FPrecargaCompras := TPrecargaCompras.Create(FRepositorioPrecarga);
  end;
end;

function TfrmMtoDocumento.PrepararPrecarga(
  ARol: TRolAperturaMantenimiento): Boolean;
begin
  if ARol = ramBusqueda then
    ValidarCambioConsultaPrecarga;
  Result := True;
  FRolPrecarga := ARol;
  if ARol <> ramBusqueda then
  begin
    FRolListaPrecarga := ARol;
    if UsaPrecargaCompras and (tdmDataModule is TdmBase) then
      TdmBase(tdmDataModule).RestaurarListaTrasBusquedaExterna;
    AsegurarPrecargaCompras;
  end;
  if Assigned(FPrecargaCompras) then
  begin
    if (ARol = ramPrimeraLista) and not FPerfilPrecargaLeido then
      LeerPerfilPrecarga;
    Result := FPrecargaCompras.Preparar(ARol, SeleccionarSeriesPrecarga);
    if Result then
      FPrecargaAceptada := ARol <> ramBusqueda;
    ActualizarPanelPrecarga;
  end;
  if (ARol <> ramBusqueda) and not FRestaurandoLista then
    FRetornoListaPendiente := False;
end;

procedure TfrmMtoDocumento.PrepararBusquedaExterna(const ABusq: string);
begin
  if (tdmDataModule is TdmBase) and (ABusq <> '') and
     (pkFieldName <> '') then
  begin
    ValidarCambioConsultaPrecarga;
    if Assigned(FPrecargaCompras) then
    begin
      FPrecargaCompras.PrepararBusquedaExterna;
      FPrecargaAceptada := False;
      FRolPrecarga := ramBusqueda;
      ActualizarPanelPrecarga;
    end;
    // UniDataGen debe guardar como base el SQL sin el filtro de precarga.
    inherited;
    PrepararRetornoDeBusqueda(ABusq);
  end;
end;

procedure TfrmMtoDocumento.ValidarCambioConsultaPrecarga;
var
  Modulo: TdmBase;
  CabeceraEnEdicion: Boolean;
begin
  if UsaPrecargaCompras and (tdmDataModule is TdmBase) then
  begin
    Modulo := TdmBase(tdmDataModule);
    CabeceraEnEdicion := Assigned(Modulo.unqryTablaG) and
      (Modulo.unqryTablaG.State in dsEditModes);
    if CabeceraEnEdicion or CheckOpenDatasets(Modulo) then
      raise EDatabaseError.Create(SErrorPrecargaComprasEnEdicion);
  end;
end;

procedure TfrmMtoDocumento.PrepararRetornoDeBusqueda(const ABusq: string);
begin
  if UsaPrecargaCompras and (tdmDataModule is TdmBase) and
     (ABusq <> '') and (pkFieldName <> '') and Assigned(tsLista) and
     tsLista.TabVisible and not EsInstanciaBusqueda then
  begin
    FRetornoListaPendiente := True;
    InstalarEventoRetornoLista;
  end;
end;

procedure TfrmMtoDocumento.InstalarEventoRetornoLista;
begin
  if not FEventoRetornoInstalado then
  begin
    FEventoCambioPaginaAnterior := pcPantalla.OnPageChanging;
    pcPantalla.OnPageChanging := PaginaPrecargaCambiando;
    FEventoRetornoInstalado := True;
  end;
end;

function TfrmMtoDocumento.DebeRestaurarLista(
  ANuevaPagina: TcxTabSheet): Boolean;
begin
  Result := FRetornoListaPendiente and not FRestaurandoLista and
    UsaPrecargaCompras and not EsInstanciaBusqueda and
    Assigned(tsLista) and (ANuevaPagina = tsLista) and
    tsLista.TabVisible and not (csLoading in ComponentState) and
    not (csDestroying in ComponentState);
end;

procedure TfrmMtoDocumento.PaginaPrecargaCambiando(Sender: TObject;
  NewPage: TcxTabSheet; var AllowChange: Boolean);
begin
  if Assigned(FEventoCambioPaginaAnterior) then
    FEventoCambioPaginaAnterior(Sender, NewPage, AllowChange);
  if AllowChange and DebeRestaurarLista(NewPage) then
    RetornarAListaNormal;
end;

procedure TfrmMtoDocumento.RetornarAListaNormal;
var
  RolLista: TRolAperturaMantenimiento;
begin
  ValidarCambioConsultaPrecarga;
  RolLista := FRolListaPrecarga;
  if RolLista = ramBusqueda then
    RolLista := ramPrimeraLista;
  FRestaurandoLista := True;
  try
    RestaurarListaNormalCompras(RolLista);
    // Cancelar permite ver la Lista pendiente, pero nunca la abre sin filtro.
    FRetornoListaPendiente := False;
  finally
    FRestaurandoLista := False;
  end;
end;

procedure TfrmMtoDocumento.RestaurarListaNormalCompras(
  ARol: TRolAperturaMantenimiento);
begin
  if PrepararPrecarga(ARol) then
    AbrirTablaPrincipal(False);
end;

function TfrmMtoDocumento.SeleccionarSeriesPrecarga(
  const ACatalogo: TSeriesPrecargaCompra;
  const ASeleccion: TArray<string>;
  out ANuevaSeleccion: TArray<string>): Boolean;
begin
  Result := TfrmModalFiltroCompras.Ejecutar(
    Self, NombreDocumentoPrecargaCompras(FConfiguracionDocumento), ACatalogo,
    ASeleccion, FRepositorioPrecarga, ANuevaSeleccion);
end;

procedure TfrmMtoDocumento.CrearPanelPrecarga;
begin
  FPanelPrecarga := TPanel.Create(Self);
  FPanelPrecarga.Parent := tsLista;
  FPanelPrecarga.Align := alTop;
  FPanelPrecarga.Height := MulDiv(48, CurrentPPI, 96);
  FPanelPrecarga.BevelOuter := bvNone;
  FBotonPrecarga := TcxButton.Create(Self);
  FBotonPrecarga.Parent := FPanelPrecarga;
  FBotonPrecarga.Align := alLeft;
  FBotonPrecarga.AlignWithMargins := True;
  FBotonPrecarga.Margins.SetBounds(
    MulDiv(6, CurrentPPI, 96), MulDiv(6, CurrentPPI, 96),
    MulDiv(10, CurrentPPI, 96), MulDiv(6, CurrentPPI, 96));
  FBotonPrecarga.Width := MulDiv(176, CurrentPPI, 96);
  FBotonPrecarga.Caption := SCaptionFiltrosPrecargaCompras;
  FBotonPrecarga.OnClick := PrecargaSeriesClick;
  FBotonGuardarPrecarga := TcxButton.Create(Self);
  FBotonGuardarPrecarga.Parent := FPanelPrecarga;
  FBotonGuardarPrecarga.Align := alRight;
  FBotonGuardarPrecarga.AlignWithMargins := True;
  FBotonGuardarPrecarga.Margins.Assign(FBotonPrecarga.Margins);
  FBotonGuardarPrecarga.Width := MulDiv(178, CurrentPPI, 96);
  FBotonGuardarPrecarga.Caption := SCaptionGuardarPrecargaCompras;
  FBotonGuardarPrecarga.OnClick := GuardarPrecargaClick;
  FResumenPrecarga := TcxLabel.Create(Self);
  FResumenPrecarga.Parent := FPanelPrecarga;
  FResumenPrecarga.Align := alClient;
  FResumenPrecarga.AutoSize := False;
  FResumenPrecarga.AlignWithMargins := True;
  FResumenPrecarga.Margins.SetBounds(
    0, MulDiv(6, CurrentPPI, 96), MulDiv(6, CurrentPPI, 96), 0);
  FResumenPrecarga.Properties.WordWrap := True;
  FResumenPrecarga.ShowHint := True;
end;

procedure TfrmMtoDocumento.ActualizarPanelPrecarga;
var
  aSeries: TArray<string>;
begin
  if FRolPrecarga <> ramBusqueda then
  begin
    if not Assigned(FPanelPrecarga) then
      CrearPanelPrecarga;
    aSeries := FPrecargaCompras.SeriesSeleccionadas;
    if not FPrecargaAceptada then
      FResumenPrecarga.Caption := SInfoPrecargaComprasPendiente
    else if FConsultaDesdePerfil then
      FResumenPrecarga.Caption := SInfoPrecargaComprasPerfil
    else if Length(aSeries) = 0 then
      FResumenPrecarga.Caption := SInfoPrecargaComprasTodas
    else if Length(aSeries) = 1 then
      FResumenPrecarga.Caption := Format(
        SInfoPrecargaComprasSerie, [aSeries[0]])
    else
      FResumenPrecarga.Caption := Format(
        SInfoPrecargaComprasVarias, [Length(aSeries)]);
    FResumenPrecarga.Hint := string.Join(', ', aSeries);
  end;
  if Assigned(FPanelPrecarga) then
  begin
    FPanelPrecarga.Visible := FRolPrecarga <> ramBusqueda;
    FBotonGuardarPrecarga.Visible := FRolPrecarga = ramPrimeraLista;
    FBotonGuardarPrecarga.Enabled :=
      FPrecargaAceptada and not FConsultaDesdePerfil;
  end;
end;

procedure TfrmMtoDocumento.CambiarSeriesPrecarga;
begin
  if CheckOpenDatasets(TdmBase(tdmDataModule)) then
    ShowMessage_fza(SErrorPrecargaComprasEnEdicion)
  else if FPrecargaCompras.CambiarSeries(SeleccionarSeriesPrecarga) then
  begin
    FPrecargaAceptada := True;
    FConsultaDesdePerfil := False;
    ActualizarPanelPrecarga;
    AbrirTablaPrincipal(False);
  end;
end;

procedure TfrmMtoDocumento.PrecargaSeriesClick(Sender: TObject);
begin
  CambiarSeriesPrecarga;
end;

function TfrmMtoDocumento.HayConsultaPrincipalEnPerfil: Boolean;
var
  oModulo: TdmBase;
begin
  oModulo := TdmBase(tdmDataModule);
  Result := SameText(GetPerfilValueDef(
    oPerfilDic, 'oGetSQLFromDB', 'False'), 'True') and
    (Trim(GetPerfilValueTextDef(
      oModulo.FoPerfilDic, 'unqryTablaG', '')) <> '');
end;

procedure TfrmMtoDocumento.LeerPerfilPrecarga;
var
  aSeries: TArray<string>;
  sPreferencia: string;
begin
  sPreferencia := GetPerfilValueTextDef(
    oPerfilDic, CLAVE_PRECARGA_COMPRAS, '');
  if LeerSeleccionPrecarga(sPreferencia, aSeries) then
    FPrecargaCompras.EstablecerFiltroUsuario(aSeries)
  else if Assigned(oPerfilDic) and
          oPerfilDic.ContainsKey(CLAVE_PRECARGA_COMPRAS) then
    raise EConvertError.Create(SErrorPrecargaComprasPerfilVacio)
  else if HayConsultaPrincipalEnPerfil then
  begin
    // Nunca imponer un valor automatico sobre una configuracion explicita.
    FPrecargaCompras.RespetarFiltroExistente;
    FConsultaDesdePerfil := True;
  end;
  FPerfilPrecargaLeido := True;
end;

procedure TfrmMtoDocumento.GuardarPrecarga;
var
  sPermisos: string;
  sSeleccion: string;
  oValor: TDictValue;
begin
  if FPrecargaAceptada and SolicitarDestinoPerfilMto(
    Self, Caption, SDescripcionGuardarPrecargaCompras, False,
    sPermisos) then
  begin
    sSeleccion := SerializarSeleccionPrecarga(
      FPrecargaCompras.SeriesSeleccionadas);
    // VALUE_TEXT permite muchas series sin el limite de 200 caracteres.
    PerfilesEscritura.GrabarPerfil(
      sPermisos, Name, CLAVE_PRECARGA_COMPRAS, 'S', sSeleccion);
    if Assigned(oPerfilDic) then
    begin
      oValor.sValue := 'S';
      oValor.sValueText := sSeleccion;
      oPerfilDic.AddOrSetValue(CLAVE_PRECARGA_COMPRAS, oValor);
    end;
    ShowMessage_fza(SInfoPrecargaComprasGuardada);
  end;
end;

procedure TfrmMtoDocumento.GuardarPrecargaClick(Sender: TObject);
begin
  GuardarPrecarga;
end;

end.
