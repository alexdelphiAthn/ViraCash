{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataBackupRepositorio                                      }
{    Tipo:       Adaptador UniDAC                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       04/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Implementa la persistencia MySQL para crear y restaurar copias.           }
{******************************************************************************}
unit UniDataBackupRepositorio;

interface

uses
  Uni,
  inLibBackupPersistenciaIntf;

type
  TIncidenciaMantenimientoTabla = record
    Tabla: string;
    Detalle: string;
  end;
  TResultadoMantenimientoTablas = record
    TablasProcesadas: Integer;
    Incidencias: TArray<TIncidenciaMantenimientoTabla>;
  end;

function CrearFabricaPersistenciaBackupUniDAC:
  IFabricaPersistenciaBackup;
// Mantenimiento de la BBDD activa. Un fallo en una tabla se devuelve
// como incidencia y no impide procesar las demás.
// Comprueba la integridad (CHECK TABLE) de todas las tablas base.
function ComprobarTablasBaseDatos(
  AConexion: TUniConnection): TResultadoMantenimientoTablas;
// Compacta (OPTIMIZE TABLE) solo las tablas base con mucho espacio
// libre: reconstruye la tabla, así que no se aplica a todas.
function OptimizarTablasFragmentadas(
  AConexion: TUniConnection): TResultadoMantenimientoTablas;
// Actualiza las estadísticas (ANALYZE TABLE) de todas las tablas base.
function AnalizarTablasBaseDatos(
  AConexion: TUniConnection): TResultadoMantenimientoTablas;

implementation

uses
  System.Classes, System.Generics.Collections, System.SysUtils,
  MySQLUniProvider,
  Core_Interfaces, Providers_MySQL, Providers_MySQL_Helpers,
  Backup.Types,
  inLibDBStructure,
  UniDataDBStructureRepositorio;

type
  TPersistenciaBackupBase = class(TInterfacedObject)
  private
    FConfiguracion: TConfiguracionConexionBackup;
    FConexion: TUniConnection;
  protected
    procedure Conectar(const ABaseDatos: string);
    function DelimitarIdentificador(const AIdentificador: string): string;
    property Configuracion: TConfiguracionConexionBackup
      read FConfiguracion;
    property Conexion: TUniConnection read FConexion;
  public
    constructor Create(
      const AConfiguracion: TConfiguracionConexionBackup);
    destructor Destroy; override;
  end;

  TPersistenciaCopiaBackupUniDAC = class(
    TPersistenciaBackupBase,
    IPersistenciaCopiaBackup)
  public
    procedure Preparar;
    function ObtenerServiciosLectura: TServiciosLecturaBBDD;
    function ObtenerServiciosSql: TServiciosSqlBBDD;
  end;

  TPersistenciaRestauracionBackupUniDAC = class(
    TPersistenciaBackupBase,
    IPersistenciaRestauracionBackup)
  private
    function ColumnasBinarias(const ANombreTabla: string): TArray<string>;
  public
    procedure PrepararDestino;
    procedure EjecutarSentencia(const ASentencia: string);
    procedure NormalizarBaseDatos;
    function ObtenerTablasConColacionNoValida: TArray<string>;
    procedure NormalizarTabla(const ANombreTabla: string);
    procedure ValidarEstructura;
  end;

  TFabricaPersistenciaBackupUniDAC = class(
    TInterfacedObject,
    IFabricaPersistenciaBackup)
  public
    function CrearCopia(
      const AConfiguracion: TConfiguracionConexionBackup):
      IPersistenciaCopiaBackup;
    function CrearRestauracion(
      const AConfiguracion: TConfiguracionConexionBackup):
      IPersistenciaRestauracionBackup;
  end;

constructor TPersistenciaBackupBase.Create(
  const AConfiguracion: TConfiguracionConexionBackup);
begin
  inherited Create;
  FConfiguracion := AConfiguracion;
  FConexion := TUniConnection.Create(nil);
  FConexion.Pooling := False;
end;

destructor TPersistenciaBackupBase.Destroy;
begin
  FreeAndNil(FConexion);
  inherited Destroy;
end;

procedure TPersistenciaBackupBase.Conectar(const ABaseDatos: string);
begin
  FConexion.ProviderName := 'MySQL';
  FConexion.Server := FConfiguracion.Host;
  FConexion.Port := FConfiguracion.Puerto;
  FConexion.Database := ABaseDatos;
  FConexion.Username := FConfiguracion.Usuario;
  FConexion.Password := FConfiguracion.Contrasena;
  if FConfiguracion.ProtocoloMySQL <> '' then
    FConexion.SpecificOptions.Values['MySQL.Protocol'] :=
      FConfiguracion.ProtocoloMySQL;
  FConexion.SpecificOptions.Values['MySQL.UseUnicode'] := 'True';
  FConexion.SpecificOptions.Values['MySQL.Charset'] := 'utf8mb4';
  FConexion.SpecificOptions.Values['ConnectionTimeout'] :=
    IntToStr(FConfiguracion.TimeoutConexionSeg);
  FConexion.LoginPrompt := False;
  FConexion.Connected := True;
end;

function DelimitarIdentificadorSql(
  const AIdentificador: string): string;
var
  sIdentificador: string;
begin
  sIdentificador := StringReplace(
    AIdentificador,
    '`',
    '``',
    [rfReplaceAll]);
  Result := '`' + sIdentificador + '`';
end;

function TPersistenciaBackupBase.DelimitarIdentificador(
  const AIdentificador: string): string;
begin
  Result := DelimitarIdentificadorSql(AIdentificador);
end;

procedure TPersistenciaCopiaBackupUniDAC.Preparar;
begin
  Conectar(Configuracion.BaseDatos);
  Conexion.ExecSQL(
    'SET NAMES utf8mb4 COLLATE utf8mb4_spanish_ci');
end;

function TPersistenciaCopiaBackupUniDAC.ObtenerServiciosLectura:
  TServiciosLecturaBBDD;
begin
  Result := CrearServiciosLecturaMySQL(
    Conexion,
    Configuracion.BaseDatos);
end;

function TPersistenciaCopiaBackupUniDAC.ObtenerServiciosSql:
  TServiciosSqlBBDD;
begin
  Result := CrearServiciosSqlMySQL;
end;

procedure TPersistenciaRestauracionBackupUniDAC.PrepararDestino;
var
  sBaseDatos: string;
begin
  Conectar('information_schema');
  Conexion.ExecSQL(
    'SET NAMES utf8mb4 COLLATE utf8mb4_spanish_ci');
  Conexion.ExecSQL(
    'SET SESSION lock_wait_timeout = ' +
    IntToStr(Configuracion.TimeoutComandoSeg));
  sBaseDatos := DelimitarIdentificador(Configuracion.BaseDatos);
  Conexion.ExecSQL(
    'CREATE DATABASE IF NOT EXISTS ' + sBaseDatos +
    ' CHARACTER SET utf8mb4 COLLATE utf8mb4_spanish_ci');
  Conexion.ExecSQL(
    'ALTER DATABASE ' + sBaseDatos +
    ' CHARACTER SET utf8mb4 COLLATE utf8mb4_spanish_ci');
  Conexion.ExecSQL('USE ' + sBaseDatos);
end;

procedure TPersistenciaRestauracionBackupUniDAC.EjecutarSentencia(
  const ASentencia: string);
begin
  Conexion.ExecSQL(ASentencia);
end;

procedure TPersistenciaRestauracionBackupUniDAC.NormalizarBaseDatos;
begin
  Conexion.ExecSQL(
    'ALTER DATABASE ' +
    DelimitarIdentificador(Configuracion.BaseDatos) +
    ' CHARACTER SET utf8mb4 COLLATE utf8mb4_spanish_ci');
end;

function TPersistenciaRestauracionBackupUniDAC.
  ObtenerTablasConColacionNoValida: TArray<string>;
var
  oConsulta: TUniQuery;
  oTablas: TList<string>;
begin
  oTablas := TList<string>.Create;
  try
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := Conexion;
      oConsulta.SQL.Text :=
        'SELECT DISTINCT T.TABLE_NAME ' +
        '  FROM INFORMATION_SCHEMA.TABLES T ' +
        ' WHERE T.TABLE_SCHEMA = DATABASE() ' +
        '   AND T.TABLE_TYPE = ''BASE TABLE'' ' +
        '   AND ((T.TABLE_COLLATION IS NOT NULL ' +
        '     AND T.TABLE_COLLATION <> ''utf8mb4_spanish_ci'') ' +
        '     OR EXISTS (SELECT 1 ' +
        '          FROM INFORMATION_SCHEMA.COLUMNS C ' +
        // Con la base puesta aquí también, el servidor no recorre todas
        // las demás: en uno con 181 pasaba de 50 segundos a menos de uno.
        '         WHERE C.TABLE_SCHEMA = DATABASE() ' +
        '           AND C.TABLE_NAME = T.TABLE_NAME ' +
        '           AND C.CHARACTER_SET_NAME IS NOT NULL ' +
        '           AND (C.CHARACTER_SET_NAME <> ''utf8mb4'' ' +
        // Las columnas utf8mb4_bin distinguen mayúsculas a propósito:
        // códigos de carnet y de vales (FZ-ISSUE-2556).
        '             OR C.COLLATION_NAME NOT IN ' +
        '                (''utf8mb4_spanish_ci'', ''utf8mb4_bin'')))) ' +
        ' ORDER BY T.TABLE_NAME';
      oConsulta.Open;
      while not oConsulta.Eof do
      begin
        oTablas.Add(
          oConsulta.FieldByName('TABLE_NAME').AsString);
        oConsulta.Next;
      end;
    finally
      FreeAndNil(oConsulta);
    end;
    Result := oTablas.ToArray;
  finally
    FreeAndNil(oTablas);
  end;
end;

// Definición, tal como la escribe el servidor, de las columnas que
// distinguen mayúsculas en una tabla que por defecto no lo hace.
function TPersistenciaRestauracionBackupUniDAC.ColumnasBinarias(
  const ANombreTabla: string): TArray<string>;
var
  oConsulta: TUniQuery;
  oLineas: TStringList;
  sLinea: string;
begin
  Result := nil;
  oLineas := nil;
  oConsulta := TUniQuery.Create(nil);
  try
    oLineas := TStringList.Create;
    oConsulta.Connection := Conexion;
    oConsulta.SQL.Text := 'SHOW CREATE TABLE ' +
      DelimitarIdentificador(ANombreTabla);
    oConsulta.Open;
    oLineas.Text := oConsulta.Fields[1].AsString;
    for sLinea in oLineas do
    begin
      if Trim(sLinea).StartsWith('`') and
         sLinea.Contains(' COLLATE utf8mb4_bin') then
        Result := Result + [Trim(sLinea).TrimRight([','])];
    end;
  finally
    oLineas.Free;
    oConsulta.Free;
  end;
end;

procedure TPersistenciaRestauracionBackupUniDAC.NormalizarTabla(
  const ANombreTabla: string);
var
  aBinarias: TArray<string>;
  sTabla: string;
begin
  sTabla := 'ALTER TABLE ' + DelimitarIdentificador(ANombreTabla);
  aBinarias := ColumnasBinarias(ANombreTabla);
  // La conversión alcanza a todas las columnas: las que distinguen
  // mayúsculas se devuelven después a como estaban.
  Conexion.ExecSQL(sTabla +
    ' CONVERT TO CHARACTER SET utf8mb4 ' +
    'COLLATE utf8mb4_spanish_ci');
  if Length(aBinarias) > 0 then
    Conexion.ExecSQL(sTabla + ' MODIFY COLUMN ' +
      string.Join(', MODIFY COLUMN ', aBinarias));
end;

procedure TPersistenciaRestauracionBackupUniDAC.ValidarEstructura;
var
  oResultado: TDBStructureCheckResult;
begin
  oResultado := UniDataDBStructureRepositorio.TDBStructureChecker.Check(
    Conexion,
    Configuracion.BaseDatos);
  if not oResultado.IsOK then
  begin
    raise Exception.Create(oResultado.FormattedMessage);
  end;
end;

function TFabricaPersistenciaBackupUniDAC.CrearCopia(
  const AConfiguracion: TConfiguracionConexionBackup):
  IPersistenciaCopiaBackup;
begin
  Result := TPersistenciaCopiaBackupUniDAC.Create(AConfiguracion);
end;

function TFabricaPersistenciaBackupUniDAC.CrearRestauracion(
  const AConfiguracion: TConfiguracionConexionBackup):
  IPersistenciaRestauracionBackup;
begin
  Result := TPersistenciaRestauracionBackupUniDAC.Create(AConfiguracion);
end;

function CrearFabricaPersistenciaBackupUniDAC:
  IFabricaPersistenciaBackup;
begin
  Result := TFabricaPersistenciaBackupUniDAC.Create;
end;

const
  // Umbrales para compactar: espacio libre mínimo y su proporción
  // respecto a los datos e índices de la tabla.
  BYTES_LIBRES_MINIMOS_OPTIMIZAR = 100 * 1024 * 1024;
  PORCENTAJE_LIBRE_MINIMO_OPTIMIZAR = 25;
  SQL_TABLAS_BASE =
    'SELECT TABLE_NAME' +
    '  FROM INFORMATION_SCHEMA.TABLES' +
    ' WHERE TABLE_SCHEMA = DATABASE()' +
    '   AND TABLE_TYPE = ''BASE TABLE''';
  // Sin innodb_file_per_table, DATA_FREE es el espacio libre del
  // tablespace compartido y no dice nada de cada tabla InnoDB.
  SQL_FILTRO_FRAGMENTADAS =
    '   AND DATA_FREE >= %d' +
    '   AND DATA_FREE * 100 >= %d * (DATA_LENGTH + INDEX_LENGTH)' +
    '   AND (ENGINE <> ''InnoDB''' +
    '     OR @@GLOBAL.innodb_file_per_table = 1)';
  SQL_ORDEN_TABLAS = ' ORDER BY TABLE_NAME';

function ObtenerTablasBaseDatos(
  AConexion: TUniConnection;
  const AFiltro: string): TArray<string>;
var
  oConsulta: TUniQuery;
  oTablas: TList<string>;
begin
  oTablas := TList<string>.Create;
  try
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := AConexion;
      oConsulta.SQL.Text :=
        SQL_TABLAS_BASE + AFiltro + SQL_ORDEN_TABLAS;
      oConsulta.Open;
      while not oConsulta.Eof do
      begin
        oTablas.Add(
          oConsulta.FieldByName('TABLE_NAME').AsString);
        oConsulta.Next;
      end;
    finally
      FreeAndNil(oConsulta);
    end;
    Result := oTablas.ToArray;
  finally
    FreeAndNil(oTablas);
  end;
end;

// ANALYZE y OPTIMIZE TABLE no lanzan excepción si la tabla falla: lo
// indican en una fila con Msg_type = 'error'. Devuelve su texto, o
// vacío.
function EjecutarMantenimientoTabla(
  AConexion: TUniConnection;
  const ASentencia, ATabla: string): string;
var
  oConsulta: TUniQuery;
begin
  Result := '';
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := AConexion;
    oConsulta.SQL.Text :=
      ASentencia + ' ' + DelimitarIdentificadorSql(ATabla);
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      if SameText(
        oConsulta.FieldByName('Msg_type').AsString,
        'error') then
      begin
        Result := oConsulta.FieldByName('Msg_text').AsString;
      end;
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function EjecutarMantenimientoTablas(
  AConexion: TUniConnection;
  const ASentencia: string;
  const ATablas: TArray<string>): TResultadoMantenimientoTablas;
var
  iIndice: Integer;
  oIncidencia: TIncidenciaMantenimientoTabla;
  oIncidencias: TList<TIncidenciaMantenimientoTabla>;
begin
  Result := Default(TResultadoMantenimientoTablas);
  oIncidencias := TList<TIncidenciaMantenimientoTabla>.Create;
  try
    iIndice := 0;
    while (iIndice <= High(ATablas)) and AConexion.Connected do
    begin
      oIncidencia.Tabla := ATablas[iIndice];
      try
        oIncidencia.Detalle := EjecutarMantenimientoTabla(
          AConexion,
          ASentencia,
          ATablas[iIndice]);
      except
        on E: Exception do
          oIncidencia.Detalle := E.ClassName + ': ' + E.Message;
      end;
      if oIncidencia.Detalle = '' then
        Inc(Result.TablasProcesadas)
      else
        oIncidencias.Add(oIncidencia);
      Inc(iIndice);
    end;
    Result.Incidencias := oIncidencias.ToArray;
  finally
    FreeAndNil(oIncidencias);
  end;
end;

function ComprobarTablasBaseDatos(
  AConexion: TUniConnection): TResultadoMantenimientoTablas;
begin
  Result := EjecutarMantenimientoTablas(
    AConexion,
    'CHECK TABLE',
    ObtenerTablasBaseDatos(AConexion, ''));
end;

function OptimizarTablasFragmentadas(
  AConexion: TUniConnection): TResultadoMantenimientoTablas;
begin
  Result := EjecutarMantenimientoTablas(
    AConexion,
    'OPTIMIZE TABLE',
    ObtenerTablasBaseDatos(
      AConexion,
      Format(
        SQL_FILTRO_FRAGMENTADAS,
        [BYTES_LIBRES_MINIMOS_OPTIMIZAR,
         PORCENTAJE_LIBRE_MINIMO_OPTIMIZAR])));
end;

function AnalizarTablasBaseDatos(
  AConexion: TUniConnection): TResultadoMantenimientoTablas;
begin
  Result := EjecutarMantenimientoTablas(
    AConexion,
    'ANALYZE TABLE',
    ObtenerTablasBaseDatos(AConexion, ''));
end;

end.
