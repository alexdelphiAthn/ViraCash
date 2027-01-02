{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataConn                                                   }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       19/03/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Esta unidad proporciona la lógica necesaria para realizar la conexión     }
{    principal de todos los datos, por aquí pasa todo desde que se hizo login. }
{******************************************************************************}
unit UniDataConn;

interface

uses
  SysUtils, Classes, DBAccess, Uni, DASQLMonitor, UniSQLMonitor,
  inLibMonitorSQLIntf, inLibParametrosIntf, inLibLogIntf,
  inLibConexionesIntf, Data.DB;

type
  TdmConn = class(TDataModule)
    conUni: TUniConnection;
    UniSQLMonitor1: TUniSQLMonitor;
    procedure connBeforeConnect(Sender: TObject);
    procedure UniSQLMonitor1SQL(Sender: TObject; Text: string;
      Flag: TDATraceFlag);
    procedure DataModuleCreate(Sender: TObject);
    procedure conUniError(Sender: TObject; E: EDAError; var Fail: Boolean);
    procedure conUniAfterConnect(Sender: TObject);
  private
    FFabrica: IFabricaConexionesUniDAC;
    FParametrosApp: IParametrosAplicacion;
    FReceptorMonitorSQL: IReceptorEventosMonitorSQL;
    FRegistroLog: IRegistroLog;
    procedure HeredarRegistroLog;
    procedure CrearConexionPrincipal(Reader: TReader;
      Clase: TComponentClass; var Componente: TComponent);
  protected
    procedure ReadState(Reader: TReader); override;
  public
    destructor Destroy; override;
    procedure AsignarFabrica(
      const AFabrica: IFabricaConexionesUniDAC);
    procedure AsignarParametrosApp(
      const AParametrosApp: IParametrosAplicacion);
    procedure AsignarReceptorMonitorSQL(
      const AReceptor: IReceptorEventosMonitorSQL);
  end;

implementation

uses
  inLibConexionPerfilIntf,
  inLibErroresBBDD,
  inLibMsgConexion,
  inLibRegistroLogNulo,
  UniDataConexionFabrica;

{$R *.dfm}

procedure TdmConn.CrearConexionPrincipal(Reader: TReader;
  Clase: TComponentClass; var Componente: TComponent);
begin
  if Clase = TUniConnection then
    Componente := TConexionAplicacionUniDAC.Create(Self);
end;

procedure TdmConn.ReadState(Reader: TReader);
var
  Anterior: TCreateComponentEvent;
begin
  // Conservar el componente estándar en el diseñador y sus enlaces DFM.
  Anterior := Reader.OnCreateComponent;
  if not Assigned(Anterior) and not (csDesigning in ComponentState) then
    Reader.OnCreateComponent := CrearConexionPrincipal;
  try
    inherited;
  finally
    Reader.OnCreateComponent := Anterior;
  end;
end;

procedure TdmConn.AsignarFabrica(
  const AFabrica: IFabricaConexionesUniDAC);
begin
  if not Assigned(AFabrica) then
    raise EArgumentException.Create(
      SErrorFabricaConexionesNoAsignada);
  FFabrica := AFabrica;
end;

procedure TdmConn.AsignarParametrosApp(
  const AParametrosApp: IParametrosAplicacion);
begin
  FParametrosApp := AParametrosApp;
end;

procedure TdmConn.AsignarReceptorMonitorSQL(
  const AReceptor: IReceptorEventosMonitorSQL);
begin
  FReceptorMonitorSQL := AReceptor;
end;

destructor TdmConn.Destroy;
var
  ServicioMonitorSQL: IServicioMonitorSQL;
begin
  if Supports(
       FReceptorMonitorSQL,
       IServicioMonitorSQL,
       ServicioMonitorSQL) then
    ServicioMonitorSQL.Invalidar;
  FReceptorMonitorSQL := nil;
  FRegistroLog := nil;
  FParametrosApp := nil;
  FFabrica := nil;
  inherited;
end;

procedure TdmConn.connBeforeConnect(Sender: TObject);
var
  oConexion: TUniConnection;
begin
  if not Assigned(FFabrica) then
    raise EInvalidOpException.Create(
      SErrorFabricaConexionesNoAsignada);
  if Sender is TUniConnection then
    oConexion := TUniConnection(Sender)
  else
    oConexion := conUni;
  FFabrica.ConfigurarConexion(oConexion);
end;

procedure TdmConn.conUniAfterConnect(Sender: TObject);
var
  oConexion: TUniConnection;
begin
  if not Assigned(FFabrica) then
    raise EInvalidOpException.Create(
      SErrorFabricaConexionesNoAsignada);
  if Sender is TUniConnection then
    oConexion := TUniConnection(Sender)
  else
    oConexion := conUni;
  FFabrica.InicializarSesion(oConexion);
end;

// El valor es solo para identificar la fila en edición. Nunca se muestra
// el texto del motor ni se atribuye un índice único a la clave primaria.
function EntradaPrimariaDuplicada(const AMensaje: string): string;
const
  IndicePrincipal = '''PRIMARY''';
var
  Inicio, Fin, Indice: Integer;
begin
  Result := '';
  // El texto entre el valor y el índice depende del idioma del servidor.
  Indice := Length(AMensaje) - Length(IndicePrincipal) + 1;
  if (Indice > 0) and SameText(Copy(AMensaje, Indice), IndicePrincipal) then
  begin
    Inicio := Pos('''', AMensaje);
    Fin := LastDelimiter('''', Copy(AMensaje, 1, Indice - 1));
    if (Inicio > 0) and (Fin > Inicio) then
      Result := Copy(AMensaje, Inicio + 1, Fin - Inicio - 1);
  end;
end;

procedure TdmConn.conUniError(Sender: TObject; E: EDAError; var Fail: Boolean);
var
  bIncluirDetalle: Boolean;
  sValidacion: string;
  Duplicado: ERegistroDuplicadoBBDD;
begin
  if not Assigned(FFabrica) then
    raise EInvalidOpException.Create(
      SErrorFabricaConexionesNoAsignada);
  bIncluirDetalle := {$IFDEF DEBUG}True{$ELSE}
    Assigned(FParametrosApp) and
    FParametrosApp.GetBool('appModoDebug', False){$ENDIF};
  FRegistroLog.RegistrarError(
    FFabrica.FormatearError(E.ErrorCode, E.Message, True));
  Fail := False;
  if (FFabrica.Perfil.Motor = mbMariaDB) and
     ((E.ErrorCode = 1040) or (E.ErrorCode = 1226)) then
    raise ELimiteConexionesBBDD.Create(
      FFabrica.FormatearError(E.ErrorCode, E.Message, False));
  // Mantener el rechazo como excepción para abortar la operación y permitir
  // su rollback; el gestor de UI lo presenta como aviso, también en Release.
  if (FFabrica.Perfil.Motor = mbMariaDB) and
     ObtenerMensajeValidacionBBDD(E.ErrorCode, E.Message,
       sValidacion) then
    raise EValidacionBBDD.Create(
      FFabrica.FormatearError(E.ErrorCode, E.Message, False));
  // Un bloqueo del motor no dice nada del dato ni de la petición: se
  // distingue por su clase para que quien reintente no lo confunda
  // con un rechazo y gaste intentos de más
  if (FFabrica.Perfil.Motor = mbMariaDB) and
     EsBloqueoTemporalBBDD(E.ErrorCode) then
    raise EBloqueoBBDDTemporal.Create(
      E.ErrorCode,
      FFabrica.FormatearError(
        E.ErrorCode, E.Message, bIncluirDetalle));
  if (FFabrica.Perfil.Motor = mbMariaDB) and
     EsConexionPerdidaBBDD(E.ErrorCode) then
    raise EConexionPerdidaBBDD.Create(
      FFabrica.FormatearError(E.ErrorCode, E.Message, False));
  if (FFabrica.Perfil.Motor = mbMariaDB) and (E.ErrorCode = 1062) then
  begin
    if Pos('UQ_CB_CODIGO_BARRAS_CB', UpperCase(E.Message)) > 0 then
      raise EClaveDuplicadaBBDD.Create(
        FFabrica.FormatearError(E.ErrorCode, E.Message, bIncluirDetalle));
    Duplicado := ERegistroDuplicadoBBDD.Create(
      FFabrica.FormatearError(E.ErrorCode, E.Message, False));
    Duplicado.ClavePrimaria := EntradaPrimariaDuplicada(E.Message);
    raise Duplicado;
  end;
  raise EErrorBBDD.Create(
    FFabrica.FormatearError(
      E.ErrorCode, E.Message, bIncluirDetalle));
end;

procedure TdmConn.DataModuleCreate(Sender: TObject);
begin
  HeredarRegistroLog;
  // El monitor se queda activo siempre; el filtrado real lo hace TLog
  // segun IsLogTypeEnabled(ltSQL). El estado del monitor lo reajusta
  // IRegistroLog reajusta el modo al cargar o cambiar los parámetros.
  UniSQLMonitor1.Active := True;
end;

procedure TdmConn.HeredarRegistroLog;
var
  Proveedor: IProveedorRegistroLog;
begin
  FRegistroLog := nil;
  if Supports(Owner, IProveedorRegistroLog, Proveedor) then
    FRegistroLog := Proveedor.RegistroLog;
  if not Assigned(FRegistroLog) then
    FRegistroLog := CrearRegistroLogNulo;
end;

procedure TdmConn.UniSQLMonitor1SQL(Sender: TObject; Text: string;
  Flag: TDATraceFlag);
var
  Evento: TEventoMonitorSQL;
begin
  Evento := emsOtro;
  case Flag of
    tfQExecute:
      Evento := emsEjecutar;
    tfConnect, tfQFetch, tfObjDestroy:
      Evento := emsFinalizar;
    tfError:
      Evento := emsError;
  end;
  if Assigned(FReceptorMonitorSQL) then
    FReceptorMonitorSQL.ProcesarEvento(Text, Evento);
end;

end.
