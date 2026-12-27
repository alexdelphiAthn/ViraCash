{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataReparacionesPantalla                                   }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       30/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Datos de la parte de reparaciones de «Reparaciones y garantías»: líneas   }
{    del expediente (detalle de la lista), liquidaciones, tipos de servicio    }
{    y modo de liquidación de los proveedores (editables) y hojas de entrega   }
{    y de liquidación. Las operaciones van por los contratos del repositorio. }
{******************************************************************************}
unit UniDataReparacionesPantalla;

interface

uses
  System.Classes, Data.DB, Uni,
  UniDataReparacionesCircuitoPantalla,
  UniDataReparacionesAlbaranes, UniDataReparacionesFases, UniDataReparacionesMovimientos, inLibReparaciones, inLibReparacionesIntf, inLibReparacionesDocumentos;

type
  TDatosPantallaReparaciones = class(TComponent)
  private
    FCircuito: TDatosCircuitoOrden;
    FAlbaranes: TDatosAlbaranesOrden;
    FMovimientos: TDatosMovimientosReparacion;
    FFases: TDatosFasesReparacion;
    FConexion: TUniConnection;
    FUsuario: string;
    FTarifaArticulos: string;
    FEmpresaArticulos: string;
    FCreandoArticulo: Boolean;
    FCatalogo: ICatalogoReparaciones;
    FReparaciones: IRepositorioReparaciones;
    FLiquidaciones: ILiquidacionesReparaciones;
    FLineas: TUniQuery;
    FdsLineas: TDataSource;
    FListaLiquidaciones: TUniQuery;
    FdsLiquidaciones: TDataSource;
    FTipos: TUniQuery;
    FdsTipos: TDataSource;
    FExternos: TUniQuery;
    FdsExternos: TDataSource;
    function NuevaConsulta(const ASql: string): TUniQuery;
    function NuevoOrigen(ADatos: TDataSet): TDataSource;
    function TipoArticuloActual: TTipoServicio;
    function DebeSincronizarArticulo: Boolean;
    procedure SincronizarArticuloActual;
    procedure TiposNewRecord(DataSet: TDataSet);
    procedure TiposBeforePost(DataSet: TDataSet);
    procedure TiposBeforeDelete(DataSet: TDataSet);
    function Tienda(const AAlmacen: string): TTiendaHojaReparacion;
    procedure CompletarMedidas(var AHoja: THojaReparaciones);
    function LineasHoja(const AWhere: string;
      AId: Int64): TArray<TLineaHojaReparacion>;
  public
    constructor CreateDatos(AOwner: TComponent; AConexion: TUniConnection;
      const AUsuario: string);
    procedure ConfigurarArticulosServicio(const ATarifa, AEmpresa: string);
    // Las líneas siguen al expediente de la lista (campo ID_GAR).
    procedure AsignarMaestro(ADatos: TDataSource);
    function ClaveFotosLocales(AReparacion: Int64): string;
    property Circuito: TDatosCircuitoOrden read FCircuito;
    property Albaranes: TDatosAlbaranesOrden read FAlbaranes;
    procedure RefrescarLineas;
    procedure ComprobarEntrega(AOrden: Int64);
    procedure RegistrarIncidencia(ALinea: Int64; const ATexto: string);
    procedure RefrescarLiquidaciones;
    function Lineas: TDataSource;
    function Liquidaciones: TDataSource;
    function TiposEditables: TDataSource;
    function ExternosEditables: TDataSource;
    // El llamador libera el dataset de búsqueda.
    function ConsultaReferenciaTipo(const ACampo: string): TDataSet;
    procedure AsignarReferenciaTipo(const ACampo, ACodigo: string);
    function CrearArticuloComoServicio(const ATarifa, AEmpresa: string):
      string;
    // Hoja de entrega de las líneas de un externo (AIds, una por línea).
    function HojaEntrega(const AIds: TArray<Int64>;
      const AAlmacen: string; AOrdenCompleta: Boolean = False):
      THojaReparaciones;
    function HojaLiquidacion(ALiquidacion: Int64): THojaReparaciones;
    function HojaInterna(AOrden: Int64;
      const AAlmacen: string): THojaReparaciones;
    property Fases: TDatosFasesReparacion read FFases;
    property Movimientos: TDatosMovimientosReparacion read FMovimientos;
    property Catalogo: ICatalogoReparaciones read FCatalogo;
    property Reparaciones: IRepositorioReparaciones read FReparaciones;
    property LiquidacionesRepositorio: ILiquidacionesReparaciones
      read FLiquidaciones;
  end;

implementation

uses
  UniDataMedidasCliente,
  UniDataCambiosTrabajo,
  UniDataTrabajosCortinas, inLibMsgReparacionesCircuito,
  System.SysUtils, System.Variants, inLibDatasets,
  UniDataReparacionesArticuloServicio,
  inLibMsgReparaciones, inLibErroresBBDD,
  UniDataReparacionesRepositorio;

type
  // Incluye el artículo y el enlace en el mismo Post, también al navegar.
  TConsultaTiposServicio = class(TUniQuery)
  protected
    procedure InternalPost; override;
  end;

procedure TConsultaTiposServicio.InternalPost;
var
  oDatos: TDatosPantallaReparaciones;
  oTransaccion: TUniQuery;
  bPropia: Boolean;
begin
  oDatos := Owner as TDatosPantallaReparaciones;
  if oDatos.DebeSincronizarArticulo then
  begin
    bPropia := not oDatos.FConexion.InTransaction;
    oTransaccion := oDatos.NuevaConsulta('SAVEPOINT REP_ENLACE_SERVICIO');
    try
      if bPropia then
        oDatos.FConexion.StartTransaction
      else
        oTransaccion.Execute;
      try
        oDatos.SincronizarArticuloActual;
        inherited InternalPost;
        if bPropia then
          oDatos.FConexion.Commit
        else
        begin
          oTransaccion.SQL.Text := 'RELEASE SAVEPOINT REP_ENLACE_SERVICIO';
          oTransaccion.Execute;
        end;
      except
        if bPropia then
          oDatos.FConexion.Rollback
        else
        begin
          oTransaccion.SQL.Text :=
            'ROLLBACK TO SAVEPOINT REP_ENLACE_SERVICIO';
          oTransaccion.Execute;
        end;
        raise;
      end;
    finally
      FreeAndNil(oTransaccion);
    end;
  end
  else
    inherited InternalPost;
end;

const
  SQL_LINEAS =
    'SELECT ' + SQL_REVISION_TRABAJO + ' AS REVISION_CAMBIO,' +
    ' L.ID_GARLIN, L.ID_GAR_GARLIN, L.LINEA_GARLIN, ' +
    '       L.TIPO_LINEA_GARLIN, L.CODIGO_GARTIP_GARLIN, ' +
    '       L.DESCRIPCION_GARLIN, L.TIPO_EJECUTOR_GARLIN, ' +
    '       L.CODIGO_EMPL_GARLIN, L.CODIGO_PRV_GARLIN, ' +
    '       COALESCE(E.NOMBRE_EMPL, P.RAZON_SOCIAL_PRV, '''') AS EJECUTOR, ' +
    '       L.CODIGO_UNIDAD_GARLIN, L.CANTIDAD_GARLIN, ' +
    '       L.PRECIO_CLIENTE_GARLIN, L.PRECIO_COSTE_GARLIN, ' +
    '       L.CANTIDAD_GARLIN * L.PRECIO_CLIENTE_GARLIN AS IMPORTE_CLIENTE, ' +
    '       L.CANTIDAD_GARLIN * L.PRECIO_COSTE_GARLIN AS IMPORTE_COSTE, ' +
    '       L.FECHA_INICIO_GARLIN, L.FECHA_FIN_GARLIN, ' +
    '       L.ESINCIDENCIA_GARLIN, L.INCIDENCIA_GARLIN, ' +
    '       L.ID_GARLIQ_GARLIN, L.ID_GARLIQ_CARGO_GARLIN ' +
    '  FROM fza_garantias_lineas L ' +
    '  LEFT JOIN fza_empleados E ON E.CODIGO_EMPL = L.CODIGO_EMPL_GARLIN ' +
    '  LEFT JOIN fza_proveedores P ON P.CODIGO_PRV_PRV = L.CODIGO_PRV_GARLIN ' +
    ' WHERE L.ID_GAR_GARLIN = :ID_GAR ' +
    ' ORDER BY L.LINEA_GARLIN';
  SQL_LIQUIDACIONES =
    'SELECT Q.ID_GARLIQ, Q.SENTIDO_GARLIQ, Q.CODIGO_EMP_GARLIQ, ' +
    '       Q.CODIGO_PRV_GARLIQ, COALESCE(P.RAZON_SOCIAL_PRV, '''') ' +
    '         AS RAZON_SOCIAL_PRV, Q.FECHA_GARLIQ, Q.FECHA_HASTA_GARLIQ, ' +
    '       Q.CANTIDAD_LINEAS_GARLIQ, Q.TOTAL_GARLIQ, Q.TIPO_DOC_GARLIQ, ' +
    '       Q.SERIE_DOC_GARLIQ, Q.NUMERO_DOC_GARLIQ, Q.FECHA_ABONO_GARLIQ, ' +
    '       Q.USUARIO_ALTA ' +
    '  FROM fza_garantias_liquidaciones Q ' +
    '  LEFT JOIN fza_proveedores P ON P.CODIGO_PRV_PRV = Q.CODIGO_PRV_GARLIQ ' +
    ' ORDER BY Q.ID_GARLIQ DESC';
  SQL_TIPOS =
    'SELECT T.CODIGO_GARTIP, T.CATEGORIA_GARTIP, T.DESCRIPCION_GARTIP, ' +
    '       T.CLASE_SERVICIO_GARTIP, ' +
    '       T.MODALIDAD_GARTIP, T.ESPRESUPUESTO_GARTIP, ' +
    '       T.PRECIO_CLIENTE_GARTIP, T.PRECIO_COSTE_GARTIP, ' +
    '       T.CANTIDAD_GARTIP, T.MODO_COBRO_GARTIP, T.DIAS_PLAZO_GARTIP, ' +
    '       T.CODIGO_ART_GARTIP, T.TIPO_EJECUTOR_GARTIP, ' +
    '       T.CODIGO_EMPL_GARTIP, T.CODIGO_PRV_GARTIP, T.ORDEN_GARTIP, ' +
    '       T.ESACTIVO_GARTIP, T.INSTANTE_ALTA, T.USUARIO_ALTA, ' +
    '       T.INSTANTE_MODIF, T.USUARIO_MODIF ' +
    '  FROM fza_garantias_tipos T ' +
    ' ORDER BY T.CATEGORIA_GARTIP, T.ORDEN_GARTIP, T.DESCRIPCION_GARTIP';
  // Los que ya trabajan como externos primero.
  SQL_EXTERNOS =
    'SELECT P.CODIGO_PRV_PRV, P.RAZON_SOCIAL_PRV, ' +
    '       P.ESFACTURACION_DIRECTA_PRV, P.MODO_LIQUIDACION_SERVICIOS_PRV ' +
    '  FROM fza_proveedores P ' +
    ' WHERE P.ESACTIVO_PRV = ''S'' ' +
    ' ORDER BY (P.MODO_LIQUIDACION_SERVICIOS_PRV IS NOT NULL ' +
    '           OR P.ESFACTURACION_DIRECTA_PRV = ''S'') DESC, ' +
    '          P.RAZON_SOCIAL_PRV';

constructor TDatosPantallaReparaciones.CreateDatos(AOwner: TComponent;
  AConexion: TUniConnection; const AUsuario: string);
var
  oRepositorio: TRepositorioReparacionesUniDAC;
begin
  inherited Create(AOwner);
  FConexion := AConexion;
  FCircuito := TDatosCircuitoOrden.CreateDatos(Self, AConexion, AUsuario);
  FMovimientos := TDatosMovimientosReparacion.CreateDatos(Self, AConexion);
  FUsuario := AUsuario;
  FAlbaranes := TDatosAlbaranesOrden.CreateDatos(Self, AConexion, AUsuario);
  FFases := TDatosFasesReparacion.CreateDatos(Self, AConexion);
  oRepositorio := TRepositorioReparacionesUniDAC.Create(AConexion);
  FCatalogo := oRepositorio;
  FReparaciones := oRepositorio;
  FLiquidaciones := oRepositorio;
  FLineas := NuevaConsulta(SQL_LINEAS);
  FLineas.ReadOnly := True;
  FdsLineas := NuevoOrigen(FLineas);
end;

function TDatosPantallaReparaciones.NuevaConsulta(
  const ASql: string): TUniQuery;
begin
  Result := TUniQuery.Create(Self);
  Result.Connection := FConexion;
  Result.SQL.Text := ASql;
end;

function TDatosPantallaReparaciones.NuevoOrigen(
  ADatos: TDataSet): TDataSource;
begin
  Result := TDataSource.Create(Self);
  Result.DataSet := ADatos;
end;

procedure TDatosPantallaReparaciones.AsignarMaestro(ADatos: TDataSource);
begin
  FMovimientos.AsignarMaestro(ADatos);
  FFases.AsignarMaestro(ADatos);
  FAlbaranes.AsignarMaestro(ADatos);
  FCircuito.AsignarMaestro(ADatos);
  FLineas.MasterSource := ADatos;
  FLineas.MasterFields := 'ID_GAR';
  FLineas.DetailFields := 'ID_GAR_GARLIN';
  // Abierta, sigue sola al expediente de la lista.
  if not FLineas.Active then
    FLineas.Open;
end;

function TDatosPantallaReparaciones.ClaveFotosLocales(
  AReparacion: Int64): string;
var
  oMaestro: TDataSet;
  oAlta: TField;
begin
  Result := '';
  if Assigned(FConexion) and (Trim(FConexion.Database) <> '') and
     Assigned(FLineas.MasterSource) then
  begin
    oMaestro := FLineas.MasterSource.DataSet;
    if Assigned(oMaestro) and oMaestro.Active and not oMaestro.IsEmpty and
       (oMaestro.FieldByName('ID_GAR').AsLargeInt = AReparacion) then
    begin
      // Tras restaurar una copia se puede reutilizar el número interno.
      oAlta := oMaestro.FindField('INSTANTE_ALTA');
      if Assigned(oAlta) and not oAlta.IsNull then
        Result := LowerCase(Trim(FConexion.Server)) + #10 +
          IntToStr(FConexion.Port) + #10 + FConexion.Database + #10 +
          FormatDateTime('yyyymmddhhnnss', oAlta.AsDateTime);
    end;
  end;
end;

procedure TDatosPantallaReparaciones.RegistrarIncidencia(ALinea: Int64;
  const ATexto: string);
var
  oConsulta: TUniQuery;
begin
  if (Trim(ATexto) = '') or (Length(Trim(ATexto)) > 500) then
    raise EArgumentException.Create(SIncidenciaTrabajoObligatoria);
  oConsulta := NuevaConsulta('UPDATE fza_garantias_lineas L ' +
    'JOIN fza_garantias_reclamaciones G ON G.ID_GAR=L.ID_GAR_GARLIN ' +
    'SET L.ESINCIDENCIA_GARLIN=''S'', L.INCIDENCIA_GARLIN=:TEXTO, ' +
    'L.INSTANTE_MODIF=NOW(), L.USUARIO_MODIF=:USUARIO ' +
    'WHERE L.ID_GARLIN=:LINEA AND ' + SQL_REPARACION_ABIERTA);
  try
    oConsulta.ParamByName('TEXTO').AsString := Trim(ATexto);
    oConsulta.ParamByName('USUARIO').AsString := Copy(FUsuario, 1, 100);
    oConsulta.ParamByName('LINEA').AsLargeInt := ALinea;
    oConsulta.Execute;
    if oConsulta.RowsAffected = 0 then
      raise EArgumentException.Create(SIncidenciaTrabajoNoEditable);
  finally
    FreeAndNil(oConsulta);
  end;
end;

procedure TDatosPantallaReparaciones.ComprobarEntrega(AOrden: Int64);
begin
  ExigirEntregaReparacion(FConexion, AOrden, FUsuario);
end;

procedure TDatosPantallaReparaciones.RefrescarLineas;
begin
  FAlbaranes.Refrescar;
  FCircuito.Refrescar;
  FMovimientos.Refrescar;
  FFases.Refrescar;
  if FLineas.Active then
    FLineas.Refresh
  else if Assigned(FLineas.MasterSource) and
          Assigned(FLineas.MasterSource.DataSet) and
          FLineas.MasterSource.DataSet.Active then
    FLineas.Open;
end;

procedure TDatosPantallaReparaciones.RefrescarLiquidaciones;
begin
  if Assigned(FListaLiquidaciones) and FListaLiquidaciones.Active then
    FListaLiquidaciones.Refresh;
end;

function TDatosPantallaReparaciones.Lineas: TDataSource;
begin
  Result := FdsLineas;
end;

function TDatosPantallaReparaciones.Liquidaciones: TDataSource;
begin
  if not Assigned(FListaLiquidaciones) then
  begin
    FListaLiquidaciones := NuevaConsulta(SQL_LIQUIDACIONES);
    FListaLiquidaciones.ReadOnly := True;
    FdsLiquidaciones := NuevoOrigen(FListaLiquidaciones);
  end;
  if not FListaLiquidaciones.Active then
    FListaLiquidaciones.Open;
  Result := FdsLiquidaciones;
end;

function TDatosPantallaReparaciones.TiposEditables: TDataSource;
begin
  if not Assigned(FTipos) then
  begin
    ExigirEsquemaTrabajosCortinas(FConexion);
    FTipos := TConsultaTiposServicio.Create(Self);
    FTipos.Connection := FConexion;
    FTipos.SQL.Text := SQL_TIPOS;
    FTipos.KeyFields := 'CODIGO_GARTIP';
    FTipos.UpdatingTable := 'fza_garantias_tipos';
    FTipos.OnNewRecord := TiposNewRecord;
    FTipos.BeforePost := TiposBeforePost;
    FTipos.BeforeDelete := TiposBeforeDelete;
    FdsTipos := NuevoOrigen(FTipos);
  end;
  if not FTipos.Active then
    FTipos.Open;
  Result := FdsTipos;
end;

procedure TDatosPantallaReparaciones.ConfigurarArticulosServicio(
  const ATarifa, AEmpresa: string);
begin
  FTarifaArticulos := ATarifa;
  FEmpresaArticulos := AEmpresa;
end;

function TDatosPantallaReparaciones.DebeSincronizarArticulo: Boolean;
const
  CAMPOS: array[0..3] of string = ('CODIGO_ART_GARTIP',
    'CODIGO_PRV_GARTIP', 'PRECIO_COSTE_GARTIP', 'PRECIO_CLIENTE_GARTIP');
var
  sCampo: string;
begin
  Result := False;
  if not FCreandoArticulo and
     (Trim(FTipos.FieldByName('CODIGO_ART_GARTIP').AsString) <> '') then
  begin
    Result := FTipos.State = dsInsert;
    for sCampo in CAMPOS do
      Result := Result or not VarSameValue(
        FTipos.FieldByName(sCampo).OldValue,
        FTipos.FieldByName(sCampo).Value);
  end;
end;

procedure TDatosPantallaReparaciones.SincronizarArticuloActual;
var
  rEntrada: TArticuloServicioReparacion;
  oArticulos: TArticulosServicioReparacion;
begin
  rEntrada.Tipo := TipoArticuloActual;
  rEntrada.Tarifa := FTarifaArticulos;
  rEntrada.Empresa := FEmpresaArticulos;
  rEntrada.Usuario := FUsuario;
  oArticulos := TArticulosServicioReparacion.Create(FConexion);
  try
    oArticulos.Sincronizar(rEntrada,
      FTipos.FieldByName('CODIGO_ART_GARTIP').AsString);
  finally
    FreeAndNil(oArticulos);
  end;
end;

// Los mismos valores por defecto que fza_garantias_tipos.
procedure TDatosPantallaReparaciones.TiposNewRecord(DataSet: TDataSet);
begin
  DataSet.FieldByName('CLASE_SERVICIO_GARTIP').AsString := 'TALLER';
  DataSet.FieldByName('CATEGORIA_GARTIP').AsString := 'GENERAL';
  DataSet.FieldByName('MODALIDAD_GARTIP').AsString :=
    MODALIDAD_REPARACION_PAGO;
  DataSet.FieldByName('ESPRESUPUESTO_GARTIP').AsString := 'N';
  DataSet.FieldByName('CANTIDAD_GARTIP').AsFloat := 1;
  DataSet.FieldByName('PRECIO_CLIENTE_GARTIP').AsCurrency := 0;
  DataSet.FieldByName('PRECIO_COSTE_GARTIP').AsCurrency := 0;
  DataSet.FieldByName('MODO_COBRO_GARTIP').AsString :=
    COBRO_REPARACION_RECOGIDA;
  DataSet.FieldByName('DIAS_PLAZO_GARTIP').AsInteger := 3;
  DataSet.FieldByName('ORDEN_GARTIP').AsInteger := 0;
  DataSet.FieldByName('ESACTIVO_GARTIP').AsString := 'S';
end;

procedure TDatosPantallaReparaciones.TiposBeforePost(DataSet: TDataSet);
var
  sError: string;
begin
  sError := '';
  if Trim(DataSet.FieldByName('CODIGO_GARTIP').AsString) = '' then
    sError := SErrorCodigoTipoServicio
  else if Trim(DataSet.FieldByName('DESCRIPCION_GARTIP').AsString) = '' then
    sError := SErrorDescripcionTipoServicio
  else if not EsModalidadReparacion(
    DataSet.FieldByName('MODALIDAD_GARTIP').AsString) then
    sError := SErrorModalidadReparacion
  else if not EsModoCobroReparacion(
    DataSet.FieldByName('MODO_COBRO_GARTIP').AsString) then
    sError := SErrorModoCobroReparacion;
  if (sError = '') and (ValidarEjecutorReparacion(
    DataSet.FieldByName('TIPO_EJECUTOR_GARTIP').AsString,
    DataSet.FieldByName('CODIGO_EMPL_GARTIP').AsString,
    DataSet.FieldByName('CODIGO_PRV_GARTIP').AsString) <> '') then
    sError := Format(SErrorEjecutorTipoServicio, [
      DataSet.FieldByName('CODIGO_GARTIP').AsString,
      DataSet.FieldByName('DESCRIPCION_GARTIP').AsString]);
  if sError <> '' then
    raise EValidacionBBDD.Create(sError);
  if DataSet.State = dsInsert then
  begin
    DataSet.FieldByName('INSTANTE_ALTA').AsDateTime := Now;
    DataSet.FieldByName('USUARIO_ALTA').AsString := FUsuario;
  end
  else
  begin
    DataSet.FieldByName('INSTANTE_MODIF').AsDateTime := Now;
    DataSet.FieldByName('USUARIO_MODIF').AsString := FUsuario;
  end;
end;

// Un tipo ya usado no se borra: se desactiva.
procedure TDatosPantallaReparaciones.TiposBeforeDelete(DataSet: TDataSet);
var
  oConsulta: TUniQuery;
begin
  oConsulta := NuevaConsulta(
    'SELECT 1 FROM fza_garantias_reclamaciones G ' +
    ' WHERE G.CODIGO_GARTIP_GAR = :TIPO ' +
    'UNION ALL ' +
    'SELECT 1 FROM fza_garantias_lineas L ' +
    ' WHERE L.CODIGO_GARTIP_GARLIN = :TIPO LIMIT 1');
  try
    oConsulta.ParamByName('TIPO').AsString :=
      DataSet.FieldByName('CODIGO_GARTIP').AsString;
    oConsulta.Open;
    if not oConsulta.IsEmpty then
      raise EValidacionBBDD.Create(SErrorTipoServicioUsado);
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TDatosPantallaReparaciones.TipoArticuloActual: TTipoServicio;
var
  oTipos: TDataSet;
begin
  oTipos := TiposEditables.DataSet;
  if oTipos.IsEmpty and (oTipos.State <> dsInsert) then
    raise EArgumentException.Create(SErrorCodigoTipoServicio);
  Result := Default(TTipoServicio);
  Result.Codigo := Trim(oTipos.FieldByName('CODIGO_GARTIP').AsString);
  Result.Descripcion := oTipos.FieldByName('DESCRIPCION_GARTIP').AsString;
  Result.PrecioCliente := oTipos.FieldByName('PRECIO_CLIENTE_GARTIP').AsCurrency;
  Result.PrecioCoste := oTipos.FieldByName('PRECIO_COSTE_GARTIP').AsCurrency;
  Result.Proveedor := oTipos.FieldByName('CODIGO_PRV_GARTIP').AsString;
end;

function CapturarTipoArticulo(ADatos: TDataSet):
  TEdicionesDataSetsPendientes;
var
  iCampo: Integer;
begin
  if not (ADatos.State in dsEditModes) then
    ADatos.Edit;
  SetLength(Result, 1);
  Result[0].DataSet := ADatos;
  Result[0].Estado := ADatos.State;
  Result[0].Clave := 'CODIGO_GARTIP';
  Result[0].ValoresClave := ADatos.FieldByName('CODIGO_GARTIP').OldValue;
  if VarIsNull(Result[0].ValoresClave) then
    Result[0].ValoresClave := ADatos.FieldByName('CODIGO_GARTIP').Value;
  SetLength(Result[0].Campos, ADatos.FieldCount);
  SetLength(Result[0].Valores, ADatos.FieldCount);
  for iCampo := 0 to ADatos.FieldCount - 1 do
  begin
    Result[0].Campos[iCampo] := ADatos.Fields[iCampo].FieldName;
    Result[0].Valores[iCampo] := ADatos.Fields[iCampo].Value;
  end;
end;

function TDatosPantallaReparaciones.CrearArticuloComoServicio(
  const ATarifa, AEmpresa: string): string;
var
  rEntrada: TArticuloServicioReparacion;
  aEdiciones: TEdicionesDataSetsPendientes;
  oArticulos: TArticulosServicioReparacion;
  oTransaccion: TUniQuery;
  bPropia: Boolean;
begin
  ConfigurarArticulosServicio(ATarifa, AEmpresa);
  rEntrada.Tipo := TipoArticuloActual;
  rEntrada.Tarifa := ATarifa;
  rEntrada.Empresa := AEmpresa;
  rEntrada.Usuario := FUsuario;
  aEdiciones := CapturarTipoArticulo(FTipos);
  bPropia := not FConexion.InTransaction;
  oArticulos := TArticulosServicioReparacion.Create(FConexion);
  oTransaccion := NuevaConsulta('SAVEPOINT REP_ARTICULO_SERVICIO');
  FCreandoArticulo := True;
  try
    if bPropia then
      FConexion.StartTransaction
    else
      oTransaccion.Execute;
    try
      FTipos.Post;
      oArticulos.Guardar(rEntrada);
      Result := rEntrada.Tipo.Codigo;
      FTipos.Edit;
      FTipos.FieldByName('CODIGO_ART_GARTIP').AsString := Result;
      FTipos.Post;
      if bPropia then
        FConexion.Commit
      else
      begin
        oTransaccion.SQL.Text := 'RELEASE SAVEPOINT REP_ARTICULO_SERVICIO';
        oTransaccion.Execute;
      end;
    except
      if bPropia then
        FConexion.Rollback
      else
      begin
        oTransaccion.SQL.Text := 'ROLLBACK TO SAVEPOINT REP_ARTICULO_SERVICIO';
        oTransaccion.Execute;
      end;
      RestaurarEdicionesDataSets(aEdiciones);
      raise;
    end;
  finally
    FCreandoArticulo := False;
    FreeAndNil(oTransaccion);
    FreeAndNil(oArticulos);
  end;
end;

function TDatosPantallaReparaciones.ConsultaReferenciaTipo(
  const ACampo: string): TDataSet;
var
  sSql: string;
begin
  sSql := '';
  if ACampo = 'CODIGO_EMPL_GARTIP' then
    sSql := 'SELECT CODIGO_EMPL, NOMBRE_EMPL FROM fza_empleados ' +
      'WHERE ESACTIVO_EMPL = ''S'' ORDER BY NOMBRE_EMPL'
  else if ACampo = 'CODIGO_PRV_GARTIP' then
    sSql := 'SELECT CODIGO_PRV_PRV, NOMBRE_PRV, RAZON_SOCIAL_PRV ' +
      'FROM fza_proveedores WHERE ESACTIVO_PRV = ''S'' ' +
      'ORDER BY RAZON_SOCIAL_PRV'
  else if ACampo = 'CODIGO_ART_GARTIP' then
    sSql := 'SELECT CODIGO_ART_ART, DESCRIPCION_ART FROM fza_articulos ' +
      'WHERE ESACTIVO_ART = ''S'' ORDER BY DESCRIPCION_ART';
  if sSql = '' then
    raise EArgumentException.Create(SErrorReferenciaTipoServicio);
  Result := NuevaConsulta(sSql);
  try
    Result.Open;
  except
    FreeAndNil(Result);
    raise;
  end;
end;

procedure TDatosPantallaReparaciones.AsignarReferenciaTipo(
  const ACampo, ACodigo: string);
var
  oTipos: TDataSet;
begin
  if (ACampo <> 'CODIGO_EMPL_GARTIP') and
     (ACampo <> 'CODIGO_PRV_GARTIP') and (ACampo <> 'CODIGO_ART_GARTIP') then
    raise EArgumentException.Create(SErrorReferenciaTipoServicio);
  oTipos := TiposEditables.DataSet;
  if not (oTipos.State in dsEditModes) then
  begin
    if oTipos.IsEmpty then
      oTipos.Append
    else
      oTipos.Edit;
  end;
  oTipos.FieldByName(ACampo).AsString := ACodigo;
  if ACampo = 'CODIGO_EMPL_GARTIP' then
  begin
    oTipos.FieldByName('TIPO_EJECUTOR_GARTIP').AsString :=
      EJECUTOR_REPARACION_OPERARIO;
    oTipos.FieldByName('CODIGO_PRV_GARTIP').Clear;
  end
  else if ACampo = 'CODIGO_PRV_GARTIP' then
  begin
    oTipos.FieldByName('TIPO_EJECUTOR_GARTIP').AsString :=
      EJECUTOR_REPARACION_EXTERNO;
    oTipos.FieldByName('CODIGO_EMPL_GARTIP').Clear;
  end;
end;

function TDatosPantallaReparaciones.ExternosEditables: TDataSource;
begin
  if not Assigned(FExternos) then
  begin
    FExternos := NuevaConsulta(SQL_EXTERNOS);
    FExternos.KeyFields := 'CODIGO_PRV_PRV';
    FExternos.SQLUpdate.Text :=
      'UPDATE fza_proveedores ' +
      '   SET MODO_LIQUIDACION_SERVICIOS_PRV = ' +
      '       NULLIF(:MODO_LIQUIDACION_SERVICIOS_PRV, ''''), ' +
      '       INSTANTE_MODIF = NOW() ' +
      ' WHERE CODIGO_PRV_PRV = :Old_CODIGO_PRV_PRV';
    FdsExternos := NuevoOrigen(FExternos);
  end;
  if not FExternos.Active then
    FExternos.Open;
  Result := FdsExternos;
end;

function TDatosPantallaReparaciones.Tienda(
  const AAlmacen: string): TTiendaHojaReparacion;
var
  oConsulta: TUniQuery;
begin
  Result := Default(TTiendaHojaReparacion);
  oConsulta := NuevaConsulta(
    'SELECT E.RAZON_SOCIAL_EMP, E.NIF_EMP, M.NOMBRE_ALM_ALM, ' +
    '       COALESCE(NULLIF(M.DIRECCION_ALM, ''''), E.DIRECCION1_EMP) ' +
    '         AS DIRECCION, ' +
    '       CONCAT_WS('' '', M.CODIGO_POSTAL_ALM, M.POBLACION_ALM, ' +
    '                 M.PROVINCIA_ALM) AS POBLACION, M.TELEFONO_ALM ' +
    '  FROM fza_almacenes M ' +
    '  JOIN fza_empresas E ON E.CODIGO_EMP_EMP = M.CODIGO_EMP_ALM ' +
    ' WHERE M.CODIGO_ALM_ALM = :ALMACEN');
  try
    oConsulta.ParamByName('ALMACEN').AsString := AAlmacen;
    oConsulta.Open;
    Result.Empresa := oConsulta.FieldByName('RAZON_SOCIAL_EMP').AsString;
    Result.Nif := oConsulta.FieldByName('NIF_EMP').AsString;
    Result.Tienda := oConsulta.FieldByName('NOMBRE_ALM_ALM').AsString;
    Result.Direccion := oConsulta.FieldByName('DIRECCION').AsString;
    Result.Poblacion := oConsulta.FieldByName('POBLACION').AsString;
    Result.Telefono := oConsulta.FieldByName('TELEFONO_ALM').AsString;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TDatosPantallaReparaciones.LineasHoja(const AWhere: string;
  AId: Int64): TArray<TLineaHojaReparacion>;
var
  oConsulta: TUniQuery;
  iLinea: Integer;
begin
  oConsulta := NuevaConsulta(
    'SELECT G.ID_GAR, ' + SQL_REFERENCIA_ORDEN_REPARACION +
    ' AS REFERENCIA_ORDEN, L.FECHA_INICIO_GARLIN, L.FECHA_FIN_GARLIN, ' +
    '       TRIM(CONCAT_WS('' '', G.CODIGO_UNIDAD_GAR, G.LOTE_GAR, ' +
    '         G.DESCRIPCION_OBJETO_GAR, G.REFERENCIA_OBJETO_GAR)) AS OBJETO, ' +
    '       L.DESCRIPCION_GARLIN, G.DETALLES_GAR, ' +
    '       G.FECHA_PREVISTA_GAR, L.CANTIDAD_GARLIN, ' +
    '       L.CANTIDAD_GARLIN * L.PRECIO_COSTE_GARLIN AS IMPORTE ' +
    '  FROM fza_garantias_lineas L ' +
    '  JOIN fza_garantias_reclamaciones G ON G.ID_GAR = L.ID_GAR_GARLIN ' +
    AWhere + ' ORDER BY G.ID_GAR, L.LINEA_GARLIN');
  try
    oConsulta.ParamByName('ID').AsLargeInt := AId;
    oConsulta.Open;
    iLinea := 0;
    while not oConsulta.Eof do
    begin
      SetLength(Result, iLinea + 1);
      Result[iLinea].Reparacion := oConsulta.FieldByName('ID_GAR').AsLargeInt;
      Result[iLinea].Referencia :=
        oConsulta.FieldByName('REFERENCIA_ORDEN').AsString;
      Result[iLinea].Fecha :=
        oConsulta.FieldByName('FECHA_FIN_GARLIN').AsDateTime;
      if oConsulta.FieldByName('FECHA_FIN_GARLIN').IsNull then
        Result[iLinea].Fecha :=
          oConsulta.FieldByName('FECHA_INICIO_GARLIN').AsDateTime;
      Result[iLinea].FechaEntregaCliente :=
        oConsulta.FieldByName('FECHA_PREVISTA_GAR').AsDateTime;
      Result[iLinea].Cantidad :=
        oConsulta.FieldByName('CANTIDAD_GARLIN').AsFloat;
      Result[iLinea].Objeto := oConsulta.FieldByName('OBJETO').AsString;
      Result[iLinea].Trabajo :=
        oConsulta.FieldByName('DESCRIPCION_GARLIN').AsString;
      Result[iLinea].Detalles := oConsulta.FieldByName('DETALLES_GAR').AsString;
      Result[iLinea].Importe := oConsulta.FieldByName('IMPORTE').AsCurrency;
      Inc(iLinea);
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

procedure TDatosPantallaReparaciones.CompletarMedidas(
  var AHoja: THojaReparaciones);
var
  i: Integer;
  sMedidas: string;
begin
  for i := 0 to High(AHoja.Lineas) do
  begin
    sMedidas := TRepositorioMedidasCliente.TextoOrden(FConexion,
      AHoja.Lineas[i].Reparacion);
    if sMedidas <> '' then
      AHoja.Lineas[i].Detalles := AHoja.Lineas[i].Detalles +
        sLineBreak + sMedidas;
  end;
end;

function TDatosPantallaReparaciones.HojaEntrega(const AIds: TArray<Int64>;
  const AAlmacen: string; AOrdenCompleta: Boolean): THojaReparaciones;
var
  iId: Int64;
  oConsulta: TUniQuery;
begin
  Result := Default(THojaReparaciones);
  if Length(AIds) = 0 then
    raise EValidacionBBDD.Create(SErrorSinLineasHoja);
  Result.Tienda := Tienda(AAlmacen);
  Result.Titulo := STituloHojaEntregaExterno;
  Result.Fecha := Date;
  for iId in AIds do
    if AOrdenCompleta then
      Result.Lineas := Result.Lineas + LineasHoja(
        'WHERE L.ID_GAR_GARLIN=(SELECT ID_GAR_GARLIN ' +
        'FROM fza_garantias_lineas WHERE ID_GARLIN=:ID) ' +
        'AND L.CODIGO_PRV_GARLIN=(SELECT CODIGO_PRV_GARLIN ' +
        'FROM fza_garantias_lineas WHERE ID_GARLIN=:ID) ' +
        'AND L.TIPO_EJECUTOR_GARLIN=''EXTERNO'' ' +
        'AND L.CANTIDAD_GARLIN>0 ' +
        'AND (L.FECHA_FIN_GARLIN IS NULL OR L.ID_GARLIN=:ID)', iId)
    else
      Result.Lineas := Result.Lineas + LineasHoja('WHERE L.ID_GARLIN=:ID',
        iId);
  CompletarMedidas(Result);
  oConsulta := NuevaConsulta('SELECT COALESCE(P.RAZON_SOCIAL_PRV, ' +
    'L.CODIGO_PRV_GARLIN) FROM fza_garantias_lineas L ' +
    'LEFT JOIN fza_proveedores P ON P.CODIGO_PRV_PRV = L.CODIGO_PRV_GARLIN ' +
    'WHERE L.ID_GARLIN = :ID');
  try
    oConsulta.ParamByName('ID').AsLargeInt := AIds[0];
    oConsulta.Open;
    Result.Proveedor := oConsulta.Fields[0].AsString;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TDatosPantallaReparaciones.HojaLiquidacion(
  ALiquidacion: Int64): THojaReparaciones;
var
  oConsulta: TUniQuery;
  bCargo: Boolean;
begin
  Result := Default(THojaReparaciones);
  oConsulta := NuevaConsulta('SELECT Q.SENTIDO_GARLIQ, Q.FECHA_GARLIQ, ' +
    'COALESCE(P.RAZON_SOCIAL_PRV, Q.CODIGO_PRV_GARLIQ) AS PROVEEDOR, ' +
    // La tienda de los trabajos liquidados (la del primero).
    '(SELECT G.CODIGO_ALM_GAR FROM fza_garantias_lineas L ' +
    '   JOIN fza_garantias_reclamaciones G ON G.ID_GAR = L.ID_GAR_GARLIN ' +
    '  WHERE L.ID_GARLIQ_GARLIN = Q.ID_GARLIQ ' +
    '     OR L.ID_GARLIQ_CARGO_GARLIN = Q.ID_GARLIQ ' +
    '  ORDER BY L.ID_GARLIN LIMIT 1) AS ALMACEN ' +
    'FROM fza_garantias_liquidaciones Q ' +
    'LEFT JOIN fza_proveedores P ON P.CODIGO_PRV_PRV = Q.CODIGO_PRV_GARLIQ ' +
    'WHERE Q.ID_GARLIQ = :ID');
  try
    oConsulta.ParamByName('ID').AsLargeInt := ALiquidacion;
    oConsulta.Open;
    if oConsulta.IsEmpty then
      raise EValidacionBBDD.CreateFmt(SErrorLiquidacionNoExiste,
        [ALiquidacion]);
    bCargo := oConsulta.FieldByName('SENTIDO_GARLIQ').AsString =
      LIQUIDACION_REPARACION_CARGO;
    Result.Fecha := oConsulta.FieldByName('FECHA_GARLIQ').AsDateTime;
    Result.Proveedor := oConsulta.FieldByName('PROVEEDOR').AsString;
    Result.Tienda := Tienda(oConsulta.FieldByName('ALMACEN').AsString);
  finally
    FreeAndNil(oConsulta);
  end;
  Result.Titulo := STituloHojaLiquidacionPago;
  Result.Lineas := LineasHoja('WHERE L.ID_GARLIQ_GARLIN = :ID',
    ALiquidacion);
  if bCargo then
  begin
    Result.Titulo := STituloHojaCargoFabricante;
    Result.Lineas := LineasHoja('WHERE L.ID_GARLIQ_CARGO_GARLIN = :ID',
      ALiquidacion);
  end;
  Result.Liquidacion := ALiquidacion;
  Result.EsImporte := True;
end;


function TDatosPantallaReparaciones.HojaInterna(AOrden: Int64;
  const AAlmacen: string): THojaReparaciones;
var
  oConsulta: TUniQuery;
  oResumen: TDataSet;
  i: Integer;
  oPosicion: TBookmark;
begin
  Result := Default(THojaReparaciones);
  Result.Tienda := Tienda(AAlmacen);
  Result.Titulo := SCircuitoImprimir;
  Result.Fecha := Date;
  oResumen := FCircuito.Resumen.DataSet;
  oPosicion := oResumen.Bookmark;
  oConsulta := NuevaConsulta('SELECT CANTIDAD_GARLIN*PRECIO_COSTE_GARLIN ' +
    'FROM fza_garantias_lineas WHERE ID_GARLIN=:LINEA ' +
    'AND ID_GAR_GARLIN=:ORDEN');
  oResumen.DisableControls;
  try
    oResumen.First;
    while not oResumen.Eof do
    begin
      i := Length(Result.Lineas);
      SetLength(Result.Lineas, i + 1);
      Result.Lineas[i].Reparacion := AOrden;
      Result.Lineas[i].Trabajo := oResumen.FieldByName('DESCRIPCION').AsString;
      oConsulta.Close;
      oConsulta.ParamByName('LINEA').AsLargeInt :=
        oResumen.FieldByName('LINEA').AsLargeInt;
      oConsulta.ParamByName('ORDEN').AsLargeInt := AOrden;
      oConsulta.Open;
      Result.Lineas[i].Detalles := Format(SCircuitoDetalleHoja,
        [oResumen.FieldByName('HORAS_PREVISTAS').AsString,
         oResumen.FieldByName('HORAS_REALES').AsString,
         oResumen.FieldByName('HORAS_FACTURABLES').AsString,
         oResumen.FieldByName('UTILIZADO').AsString,
         oResumen.FieldByName('DEVUELTO').AsString,
         oConsulta.Fields[0].AsString]) + sLineBreak + SCircuitoHuecoHoja;
      oResumen.Next;
    end;
  finally
    if oResumen.BookmarkValid(oPosicion) then
      oResumen.Bookmark := oPosicion;
    oResumen.EnableControls;
    FreeAndNil(oConsulta);
  end;
  CompletarMedidas(Result);
end;

end.
