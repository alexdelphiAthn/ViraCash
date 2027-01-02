{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataConexionFabrica                                       }
{    Tipo:       Adaptador UniDAC                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       24/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Punto único donde un perfil independiente se traduce a una conexión       }
{    UniDAC para MariaDB/MySQL o PostgreSQL.                                   }
{******************************************************************************}
unit UniDataConexionFabrica;

interface

uses
  Data.DB,
  Uni,
  inLibConexionPerfilIntf,
  inLibConexionPerfilIni,
  inLibConexionesIntf;

type
  TConexionAplicacionUniDAC = class(TUniConnection)
  protected
    procedure RegisterClient(Client: TObject;
      Event: TConnectChangeEvent = nil); override;
  end;

function CrearFabricaConexionesUniDAC(
  const AConfiguracion: TConfiguracionConexionResuelta;
  const ARutaIni: string = ''): IFabricaConexionesUniDAC;
function CrearFabricaConexionesAplicacionUniDAC(
  const ADirectorioConfiguracion: string): IFabricaConexionesUniDAC;
function ConexionUsaDestinoTunelSsh(AConexion: TUniConnection;
  const APerfil: TPerfilConexion): Boolean;

implementation

uses
  System.Classes,
  System.SyncObjs,
  System.SysUtils,
  MySQLUniProvider,
  PostgreSQLUniProvider,
  inLibConexionPerfil,
  inLibDialectoSqlIntf,
  inLibDialectosSql,
  inLibErroresBBDD,
  inLibMsgConexion,
  inLibMsgConfiguracion,
  inLibMsgSql,
  inLibTunelMySqlSsh,
  UniDataReconexionAcotada;

type
  TComponenteTunelConexion = class(TComponent)
  public
    Tunel: ITunelMySqlSsh;
    Perfil: TPerfilConexion;
  end;

  TFabricaConexionesUniDAC = class(
    TInterfacedObject,
    IFabricaConexionesUniDAC,
    IEstadoCredencialConexion, IConfiguracionTunelSsh)
  private
    FConfiguracion: TConfiguracionConexionResuelta;
    FDialectoSql: IDialectoSql;
    FProveedorMariaDB: TMySQLUniProvider;
    FProveedorPostgreSQL: TPostgreSQLUniProvider;
    FRutaIni: string;
    FControlTunel: TCriticalSection;
    FTunel: ITunelMySqlSsh;
    FPerfilTunel: TPerfilConexion;
    function GetPerfil: TPerfilConexion;
    function GetCapacidades: TCapacidadesMotorBBDD;
    function GetDialectoSql: IDialectoSql;
    procedure AplicarOpcionesComunes(
      AConexion: TUniConnection;
      const APerfil: TPerfilConexion;
      const ACredencial: string);
    procedure AplicarOpcionesMariaDB(
      AConexion: TUniConnection;
      const APerfil: TPerfilConexion);
    procedure AplicarOpcionesPostgreSQL(
      AConexion: TUniConnection;
      const APerfil: TPerfilConexion);
    procedure AplicarTunelSsh(AConexion: TUniConnection;
      const APerfil: TPerfilConexion);
  public
    constructor Create(
      const AConfiguracion: TConfiguracionConexionResuelta;
      const ARutaIni: string);
    destructor Destroy; override;
    function CrearConexion(AOwner: TComponent): TUniConnection;
    function CrearPerfilAdministrativo(
      const APerfilBase: TPerfilConexion): TPerfilConexion;
    procedure ConfigurarConexion(AConexion: TUniConnection);
    procedure ConfigurarConexionTemporal(
      AConexion: TUniConnection;
      const APerfil: TPerfilConexion;
      const ACredencial: string);
    procedure Conectar(AConexion: TUniConnection);
    procedure ConectarTemporal(
      AConexion: TUniConnection;
      const APerfil: TPerfilConexion;
      const ACredencial: string);
    procedure InicializarSesion(AConexion: TUniConnection);
    procedure InicializarSesionTemporal(
      AConexion: TUniConnection;
      const APerfil: TPerfilConexion);
    procedure ActualizarConfiguracion(
      const APerfil: TPerfilConexion;
      const ACredencial: string);
    procedure GuardarConfiguracion;
    function FormatearError(
      ACodigo: Integer;
      const AMensaje: string;
      AIncluirDetalle: Boolean): string;
    function EtiquetaMotor: string;
    function TieneCredencial: Boolean;
    procedure ActualizarTunelSsh(const APerfil: TPerfilTunelSsh;
      const ACredencial: string);
    function TieneCredencialSsh: Boolean;
  end;

const
  NOMBRE_COMPONENTE_TUNEL = 'TunelMySqlSsh';
  SERVIDOR_LOCAL_TUNEL = '127.0.0.1';

procedure TConexionAplicacionUniDAC.RegisterClient(Client: TObject;
  Event: TConnectChangeEvent);
const
  Opcion = 'MySQL.ExtendedFieldsInfo';
var
  Consulta: TUniQuery;
begin
  inherited;
  // FZ-ISSUE-3113. El proveedor abre otra sesión para consultar las
  // columnas generadas en cada Open. Las consultas que necesiten esa
  // detección pueden solicitarla explícitamente antes de abrirse.
  if (Client is TUniQuery) and SameText(ProviderName, 'MySQL') then
  begin
    Consulta := TUniQuery(Client);
    if Consulta.SpecificOptions.IndexOfName(Opcion) < 0 then
      Consulta.SpecificOptions.Values[Opcion] := 'False';
  end;
end;

function MismoDestinoTunel(const A, B: TPerfilConexion): Boolean;
begin
  Result := A.Ssh.Habilitado and B.Ssh.Habilitado and
    SameText(A.Servidor, B.Servidor) and (A.Puerto = B.Puerto) and
    SameText(A.Ssh.Servidor, B.Ssh.Servidor) and
    (A.Ssh.Puerto = B.Ssh.Puerto) and (A.Ssh.Usuario = B.Ssh.Usuario) and
    (A.Ssh.Huella = B.Ssh.Huella);
end;

function ConexionUsaDestinoTunelSsh(AConexion: TUniConnection;
  const APerfil: TPerfilConexion): Boolean;
var
  oComponente: TComponenteTunelConexion;
begin
  oComponente := AConexion.FindComponent(NOMBRE_COMPONENTE_TUNEL)
    as TComponenteTunelConexion;
  Result := Assigned(oComponente) and
    MismoDestinoTunel(oComponente.Perfil, APerfil) and
    SameText(AConexion.Server, SERVIDOR_LOCAL_TUNEL) and
    (AConexion.Port = oComponente.Tunel.PuertoLocal);
end;

procedure AsignarOpcion(
  AConexion: TUniConnection;
  const ANombre, AValor: string);
begin
  AConexion.SpecificOptions.Values[ANombre] := AValor;
end;

procedure ValidarPerfilParaAdaptador(
  const APerfil: TPerfilConexion);
var
  sMotivo: string;
begin
  if not ValidarPerfilConexion(APerfil, sMotivo) then
    raise EArgumentException.Create(
      Format(SErrorPerfilConexionNoValido, [sMotivo]));
  case APerfil.Motor of
    mbMariaDB:
      if not (APerfil.SSL in [sslDesactivado, sslRequerido]) then
        raise EArgumentException.CreateFmt(
          SErrorSSLMySQLNoSoportado,
          [NombreModoSSLConexion(APerfil.SSL)]);
    mbPostgreSQL:
      if APerfil.SSL = sslVerificarCompleto then
        raise EArgumentException.Create(
          SErrorSSLPostgreSQLVerificacionCompletaNoDisponible);
    mbSQLServer:
      raise ENotSupportedException.CreateFmt(
        SErrorMotorConexionPendiente,
        [NombreMotorBBDD(APerfil.Motor)]);
  else
    raise EArgumentOutOfRangeException.Create(
      SErrorMotorBBDDNoReconocido);
  end;
end;

constructor TFabricaConexionesUniDAC.Create(
  const AConfiguracion: TConfiguracionConexionResuelta;
  const ARutaIni: string);
begin
  inherited Create;
  ValidarPerfilParaAdaptador(AConfiguracion.Perfil);
  FConfiguracion := AConfiguracion;
  FControlTunel := TCriticalSection.Create;
  FDialectoSql := CrearDialectoSql(FConfiguracion.Perfil.Motor);
  FRutaIni := ARutaIni;
  FProveedorMariaDB := TMySQLUniProvider.Create(nil);
  FProveedorPostgreSQL := TPostgreSQLUniProvider.Create(nil);
end;

destructor TFabricaConexionesUniDAC.Destroy;
begin
  FConfiguracion.Credencial := '';
  FConfiguracion.CredencialSsh := '';
  FTunel := nil;
  FControlTunel.Free;
  FDialectoSql := nil;
  FProveedorPostgreSQL.Free;
  FProveedorMariaDB.Free;
  inherited;
end;

function TFabricaConexionesUniDAC.GetPerfil: TPerfilConexion;
begin
  Result := FConfiguracion.Perfil;
end;

function TFabricaConexionesUniDAC.GetCapacidades: TCapacidadesMotorBBDD;
begin
  Result := ResolverCapacidadesMotorBBDD(FConfiguracion.Perfil.Motor);
end;

function TFabricaConexionesUniDAC.GetDialectoSql: IDialectoSql;
begin
  Result := FDialectoSql;
end;

procedure TFabricaConexionesUniDAC.AplicarOpcionesComunes(
  AConexion: TUniConnection;
  const APerfil: TPerfilConexion;
  const ACredencial: string);
begin
  if not Assigned(AConexion) then
    raise EArgumentNilException.Create(
      SErrorConexionNoAsignada);
  AConexion.SpecificOptions.Clear;
  AConexion.LoginPrompt := False;
  AConexion.Server := APerfil.Servidor;
  AConexion.Port := APerfil.Puerto;
  AConexion.Database := APerfil.BaseDatos;
  AConexion.Username := APerfil.Usuario;
  AConexion.Password := ACredencial;
  AConexion.Pooling := APerfil.Pool.Habilitado;
  AConexion.PoolingOptions.Validate := APerfil.Pool.Validar;
  AConexion.PoolingOptions.MinPoolSize := APerfil.Pool.MinimoConexiones;
  AConexion.PoolingOptions.MaxPoolSize := APerfil.Pool.MaximoConexiones;
  AConexion.PoolingOptions.ConnectionLifetime :=
    APerfil.Pool.TiempoVidaSeg * 1000;
  AsignarOpcion(
    AConexion,
    'ConnectionTimeout',
    IntToStr(APerfil.TimeoutConexionSeg));
  AConexion.Options.LocalFailover := True;
  AConexion.Options.DisconnectedMode := True;
  AcotarReconexion(AConexion);
end;

procedure TFabricaConexionesUniDAC.AplicarOpcionesMariaDB(
  AConexion: TUniConnection;
  const APerfil: TPerfilConexion);
begin
  AsignarOpcion(AConexion, 'MySQL.UseUnicode', 'True');
  AsignarOpcion(AConexion, 'MySQL.Charset', 'utf8mb4');
  AsignarOpcion(AConexion, 'MySQL.Interactive', 'True');
  case APerfil.SSL of
    sslDesactivado:
      AsignarOpcion(AConexion, 'MySQL.Protocol', 'mpDefault');
    sslRequerido:
      AsignarOpcion(AConexion, 'MySQL.Protocol', 'mpSSL');
  else
    raise EArgumentException.CreateFmt(
      SErrorSSLMySQLNoSoportado,
      [NombreModoSSLConexion(APerfil.SSL)]);
  end;
  if APerfil.RutaCertificadoCA <> '' then
    AsignarOpcion(
      AConexion, 'MySQL.SSLCACert', APerfil.RutaCertificadoCA);
  if APerfil.RutaCertificadoCliente <> '' then
    AsignarOpcion(
      AConexion, 'MySQL.SSLCert', APerfil.RutaCertificadoCliente);
  if APerfil.RutaClavePrivada <> '' then
    AsignarOpcion(
      AConexion, 'MySQL.SSLKey', APerfil.RutaClavePrivada);
end;

procedure TFabricaConexionesUniDAC.AplicarOpcionesPostgreSQL(
  AConexion: TUniConnection;
  const APerfil: TPerfilConexion);
const
  MODOS_SSL: array[TModoSSLConexion] of string = (
    'smDisable',
    'smPrefer',
    'smRequire',
    'smVerifyCA',
    'smVerifyFull');
begin
  AsignarOpcion(AConexion, 'PostgreSQL.UseUnicode', 'True');
  AsignarOpcion(AConexion, 'PostgreSQL.Charset', 'UTF8');
  AsignarOpcion(AConexion, 'PostgreSQL.ApplicationName', 'ViraCash');
  AsignarOpcion(AConexion, 'PostgreSQL.Schema', APerfil.Esquema);
  AsignarOpcion(
    AConexion,
    'PostgreSQL.SSLMode',
    MODOS_SSL[APerfil.SSL]);
  if APerfil.RutaCertificadoCA <> '' then
    AsignarOpcion(
      AConexion,
      'PostgreSQL.SSLCACert',
      APerfil.RutaCertificadoCA);
  if APerfil.RutaCertificadoCliente <> '' then
    AsignarOpcion(
      AConexion,
      'PostgreSQL.SSLCert',
      APerfil.RutaCertificadoCliente);
  if APerfil.RutaClavePrivada <> '' then
    AsignarOpcion(
      AConexion,
      'PostgreSQL.SSLKey',
      APerfil.RutaClavePrivada);
end;

procedure TFabricaConexionesUniDAC.AplicarTunelSsh(AConexion: TUniConnection;
  const APerfil: TPerfilConexion);
var
  oComponente: TComponenteTunelConexion;
  oTunel: ITunelMySqlSsh;
  iTiempoMs: Integer;
begin
  oComponente := AConexion.FindComponent(NOMBRE_COMPONENTE_TUNEL)
    as TComponenteTunelConexion;
  if APerfil.Ssh.Habilitado then
  begin
    FControlTunel.Enter;
    try
      if FConfiguracion.CredencialSsh = '' then
        raise EArgumentException.Create('Falta la contraseña SSH.');
      if not Assigned(FTunel) or not MismoDestinoTunel(FPerfilTunel, APerfil)
        or not FTunel.Disponible then
      begin
        if APerfil.TimeoutConexionSeg > MaxInt div 1000 then
          iTiempoMs := MaxInt
        else
          iTiempoMs := APerfil.TimeoutConexionSeg * 1000;
        FTunel := AbrirTunelMySqlSsh(APerfil.Ssh.Servidor, APerfil.Ssh.Usuario,
          FConfiguracion.CredencialSsh, APerfil.Ssh.Huella,
          APerfil.Servidor, APerfil.Ssh.Puerto, APerfil.Puerto, iTiempoMs);
        FPerfilTunel := APerfil;
      end;
      oTunel := FTunel;
    finally
      FControlTunel.Leave;
    end;
    if not Assigned(oComponente) then
    begin
      oComponente := TComponenteTunelConexion.Create(AConexion);
      oComponente.Name := NOMBRE_COMPONENTE_TUNEL;
    end;
    oComponente.Tunel := oTunel;
    oComponente.Perfil := APerfil;
    AConexion.Server := SERVIDOR_LOCAL_TUNEL;
    AConexion.Port := oTunel.PuertoLocal;
    AsignarOpcion(AConexion, 'MySQL.Protocol', 'mpSSL');
  end
  else
    oComponente.Free;
end;

procedure TFabricaConexionesUniDAC.ConfigurarConexionTemporal(
  AConexion: TUniConnection;
  const APerfil: TPerfilConexion;
  const ACredencial: string);
begin
  if not Assigned(AConexion) then
    raise EArgumentNilException.Create(
      SErrorConexionNoAsignada);
  ValidarPerfilParaAdaptador(APerfil);
  if AConexion.Connected then
    AConexion.Disconnect;
  AConexion.ConnectString := '';
  case APerfil.Motor of
    mbMariaDB:
      AConexion.ProviderName := 'MySQL';
    mbPostgreSQL:
      AConexion.ProviderName := 'PostgreSQL';
  else
    raise EArgumentOutOfRangeException.Create(
      SErrorMotorBBDDNoReconocido);
  end;
  AplicarOpcionesComunes(AConexion, APerfil, ACredencial);
  case APerfil.Motor of
    mbMariaDB:
      AplicarOpcionesMariaDB(AConexion, APerfil);
    mbPostgreSQL:
      AplicarOpcionesPostgreSQL(AConexion, APerfil);
  end;
  AplicarTunelSsh(AConexion, APerfil);
end;

procedure TFabricaConexionesUniDAC.ConfigurarConexion(
  AConexion: TUniConnection);
begin
  ConfigurarConexionTemporal(
    AConexion,
    FConfiguracion.Perfil,
    FConfiguracion.Credencial);
end;

function TFabricaConexionesUniDAC.CrearConexion(
  AOwner: TComponent): TUniConnection;
begin
  Result := TConexionAplicacionUniDAC.Create(AOwner);
  try
    ConfigurarConexion(Result);
  except
    Result.Free;
    raise;
  end;
end;

function TFabricaConexionesUniDAC.CrearPerfilAdministrativo(
  const APerfilBase: TPerfilConexion): TPerfilConexion;
begin
  Result := APerfilBase;
  case Result.Motor of
    mbMariaDB:
      begin
        Result.BaseDatos := 'information_schema';
        Result.Esquema := '';
      end;
    mbPostgreSQL:
      begin
        Result.BaseDatos := 'postgres';
        Result.Esquema := 'public';
      end;
  else
    raise EArgumentOutOfRangeException.Create(
      SErrorMotorBBDDNoReconocido);
  end;
end;

procedure TFabricaConexionesUniDAC.ConectarTemporal(
  AConexion: TUniConnection;
  const APerfil: TPerfilConexion;
  const ACredencial: string);
begin
  ConfigurarConexionTemporal(AConexion, APerfil, ACredencial);
  AConexion.Connect;
  try
    InicializarSesionTemporal(AConexion, APerfil);
  except
    if AConexion.Connected then
    begin
      AConexion.RemoveFromPool;
      AConexion.Disconnect;
    end;
    raise;
  end;
end;

procedure TFabricaConexionesUniDAC.Conectar(
  AConexion: TUniConnection);
begin
  ConectarTemporal(
    AConexion,
    FConfiguracion.Perfil,
    FConfiguracion.Credencial);
end;

procedure TFabricaConexionesUniDAC.InicializarSesionTemporal(
  AConexion: TUniConnection;
  const APerfil: TPerfilConexion);
var
  i: Integer;
  oComandos: TComandosInicializacionSesionSql;
  oDialecto: IDialectoSql;
begin
  if not Assigned(AConexion) then
    raise EArgumentNilException.Create(
      SErrorConexionNoAsignada);
  oDialecto := CrearDialectoSql(APerfil.Motor);
  oComandos := oDialecto.ComandosInicializacionSesion;
  for i := 0 to High(oComandos) do
  begin
    try
      AConexion.ExecSQL(oComandos[i].Texto);
    except
      if oComandos[i].Obligatorio then
        raise;
    end;
  end;
end;

procedure TFabricaConexionesUniDAC.InicializarSesion(
  AConexion: TUniConnection);
begin
  InicializarSesionTemporal(AConexion, FConfiguracion.Perfil);
end;

procedure TFabricaConexionesUniDAC.ActualizarConfiguracion(
  const APerfil: TPerfilConexion;
  const ACredencial: string);
begin
  ValidarPerfilParaAdaptador(APerfil);
  FConfiguracion.Perfil := APerfil;
  FConfiguracion.Credencial := ACredencial;
  FDialectoSql := CrearDialectoSql(APerfil.Motor);
  FConfiguracion.ProcedeDeFormatoLegado := False;
end;

procedure TFabricaConexionesUniDAC.GuardarConfiguracion;
begin
  if Trim(FRutaIni) = '' then
    raise EInvalidOpException.Create(
      SErrorFabricaSinRutaConfiguracion);
  GuardarConfiguracionConexionIni(FRutaIni, FConfiguracion);
  FConfiguracion.ProcedeDeFormatoLegado := False;
  FConfiguracion.ReferenciaCredencialAnterior := '';
end;

function TFabricaConexionesUniDAC.FormatearError(
  ACodigo: Integer;
  const AMensaje: string;
  AIncluirDetalle: Boolean): string;
var
  bCatalogado: Boolean;
  sMensajeSeguro: string;
begin
  sMensajeSeguro := AMensaje;
  if FConfiguracion.Credencial <> '' then
    sMensajeSeguro := StringReplace(
      sMensajeSeguro,
      FConfiguracion.Credencial,
      '***',
      [rfReplaceAll]);
  bCatalogado := False;
  if FConfiguracion.Perfil.Motor = mbMariaDB then
  begin
    bCatalogado := True;
    case ACodigo of
      1644: bCatalogado := ObtenerMensajeValidacionBBDD(
        ACodigo, sMensajeSeguro, Result);
      1062: Result := SErrorBBDDDuplicado;
      1048,
      1364: Result := SErrorBBDDCamposObligatorios;
      1054: Result := SErrorConsultaCampoDesconocido;
      1146: Result := SErrorConsultaTablaNoExiste;
      1142,
      1143: Result := SErrorBBDDSinPermisos;
      1216,
      1452: Result := SErrorBBDDClaveForaneaNoExiste;
      1217,
      1451: Result := SErrorBBDDRegistroDependiente;
      1406: Result := SErrorBBDDDatoDemasiadoLargo;
      1045: Result := SErrorBBDDCredencialesIncorrectas;
      2003: Result := SErrorConexionServidorMotor;
      2006: Result := SErrorConexionPerdidaMotor;
      2013: Result := SErrorBBDDConexionPerdidaConsulta;
      1205: Result := SErrorBBDDTimeoutBloqueo;
      1213: Result := SErrorBBDDDeadlock;
      1050: Result := SErrorConsultaTablaYaExiste;
      1304: Result := SErrorConsultaProcedimientoYaExiste;
    else
      bCatalogado := False;
    end;
  end;
  if not bCatalogado then
  begin
    if AIncluirDetalle then
      Result := Format(
        SErrorBBDDGenerico,
        [ACodigo, sMensajeSeguro])
    else
      Result := Format(
        SErrorConexionMotorSinDetalle,
        [ACodigo]);
  end;
  if AIncluirDetalle and bCatalogado and (ACodigo <> 0) then
    Result := Result + Format(
      SDetalleErrorMotorBBDD,
      [EtiquetaMotor, ACodigo, sMensajeSeguro]);
end;

function TFabricaConexionesUniDAC.EtiquetaMotor: string;
begin
  Result := NombreMotorBBDD(FConfiguracion.Perfil.Motor);
end;

function TFabricaConexionesUniDAC.TieneCredencial: Boolean;
begin
  Result := FConfiguracion.Credencial <> '';
end;

procedure TFabricaConexionesUniDAC.ActualizarTunelSsh(
  const APerfil: TPerfilTunelSsh; const ACredencial: string);
var
  oPerfil: TPerfilConexion;
  sClave: string;
begin
  FControlTunel.Enter;
  try
    oPerfil := FConfiguracion.Perfil;
    oPerfil.Ssh := APerfil;
    ValidarPerfilParaAdaptador(oPerfil);
    sClave := FConfiguracion.CredencialSsh;
    if ACredencial <> '' then
      sClave := ACredencial;
    if APerfil.Habilitado and (sClave = '') then
      raise EArgumentException.Create('Falta la contraseña SSH.');
    if (sClave <> FConfiguracion.CredencialSsh) or
       not MismoDestinoTunel(FConfiguracion.Perfil, oPerfil) then
      FTunel := nil;
    FConfiguracion.Perfil.Ssh := APerfil;
    FConfiguracion.CredencialSsh := sClave;
  finally
    FControlTunel.Leave;
  end;
end;

function TFabricaConexionesUniDAC.TieneCredencialSsh: Boolean;
begin
  Result := FConfiguracion.CredencialSsh <> '';
end;

function CrearFabricaConexionesUniDAC(
  const AConfiguracion: TConfiguracionConexionResuelta;
  const ARutaIni: string): IFabricaConexionesUniDAC;
begin
  Result := TFabricaConexionesUniDAC.Create(
    AConfiguracion,
    ARutaIni);
end;

function CrearFabricaConexionesAplicacionUniDAC(
  const ADirectorioConfiguracion: string): IFabricaConexionesUniDAC;
var
  sRutaIni: string;
  oConfiguracion: TConfiguracionConexionResuelta;
begin
  sRutaIni := RutaPerfilConexionAplicacion(
    ADirectorioConfiguracion);
  oConfiguracion := CargarConfiguracionConexionIni(sRutaIni);
  Result := CrearFabricaConexionesUniDAC(
    oConfiguracion,
    sRutaIni);
end;

end.
