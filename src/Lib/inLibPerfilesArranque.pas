{******************************************************************************}
{                                                                              }
{  Módulo:       inLibPerfilesArranque                                         }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       28/11/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    FZ-ISSUE-1322. Perfiles de conexión disponibles al arrancar: lista,     }
{    descripción (nombre y servidor:puerto/base) y decisión de si hay que    }
{    preguntar al usuario con cuál arrancar. Sin VCL ni conexión.            }
{******************************************************************************}
unit inLibPerfilesArranque;

interface

type
  TPerfilArranque = record
    Nombre: string;
    Servidor: string;
    Puerto: Integer;
    BaseDatos: string;
  end;

// «vcash_demo (127.0.0.1:3307/viracash)».
function DescribirPerfil(
  const ANombre, AServidor: string;
  APuerto: Integer;
  const ABaseDatos: string): string;
function DescribirPerfilArranque(const APerfil: TPerfilArranque): string;
// Lee servidor, puerto y base sin tocar el archivo ni la credencial. Los
// valores ausentes son los mismos que usaría la conexión.
function LeerPerfilArranqueIni(const ARutaIni: string): TPerfilArranque;
// Los *.ini de ADirectorio con sección [ConnData], por nombre.
function ListarPerfilesArranque(
  const ADirectorio: string): TArray<TPerfilArranque>;
// Posición en APerfiles del primer candidato que exista, por orden de
// preferencia; 0 si no hay ninguno. Así la lista no propone el primero
// por orden alfabético, que puede ser la base de otra instalación.
function IndicePerfilPreferido(
  const APerfiles: TArray<TPerfilArranque>;
  const ACandidatos: array of string): Integer;
// Perfil que usaría este ejecutable si nadie eligiera: el del
// vcash.arranque.ini del instalador o, si no hay, <ejecutable>.ini.
function PerfilInstalacion(const AEjecutable: string): string;
// Hay que preguntar si el usuario no ha decidido el perfil (ni parámetro
// ni predeterminado) y hay dos o más para elegir.
function DebeElegirPerfilArranque(
  const ADirectorio, AEjecutable: string): Boolean;
// «vcash.exe archivo.ini» con un archivo que no existe: no se conecta a
// otro perfil (FZ-ISSUE-1298, 1301, 1321). ARuta es la ruta buscada.
function PerfilLineaOrdenesInexistente(
  const ADirectorio: string;
  out ARuta: string): Boolean;

implementation

uses
  System.Generics.Collections,
  System.Generics.Defaults,
  System.IniFiles,
  System.IOUtils,
  System.SysUtils,
  inLibConexionPerfil,
  inLibConexionPerfilIntf,
  inLibConfiguracionIni;

const
  SECCION_CONEXION = 'ConnData';

function DescribirPerfil(
  const ANombre, AServidor: string;
  APuerto: Integer;
  const ABaseDatos: string): string;
begin
  Result := Format(
    '%s (%s:%d/%s)',
    [ChangeFileExt(ExtractFileName(ANombre), ''),
     AServidor,
     APuerto,
     ABaseDatos]);
end;

function DescribirPerfilArranque(const APerfil: TPerfilArranque): string;
begin
  Result := DescribirPerfil(
    APerfil.Nombre,
    APerfil.Servidor,
    APerfil.Puerto,
    APerfil.BaseDatos);
end;

function LeerPerfilArranqueIni(const ARutaIni: string): TPerfilArranque;
var
  eMotor: TMotorBBDD;
  oIni: TIniFile;
  sMotor: string;
begin
  Result := Default(TPerfilArranque);
  Result.Nombre := ExtractFileName(ARutaIni);
  oIni := TIniFile.Create(ARutaIni);
  try
    sMotor := Trim(oIni.ReadString(SECCION_CONEXION, 'Motor', ''));
    if not IntentarParsearMotorBBDD(sMotor, eMotor) then
      eMotor := mbMariaDB;
    Result.Servidor := oIni.ReadString(
      SECCION_CONEXION, 'HostName', '127.0.0.1');
    Result.Puerto := StrToIntDef(
      Trim(oIni.ReadString(SECCION_CONEXION, 'Puerto', '')),
      CrearPerfilConexionPredeterminado(eMotor).Puerto);
    Result.BaseDatos := oIni.ReadString(
      SECCION_CONEXION, 'Database', 'factuzam');
  finally
    oIni.Free;
  end;
end;

function EsPerfilConexion(const ARutaIni: string): Boolean;
var
  oIni: TIniFile;
begin
  oIni := TIniFile.Create(ARutaIni);
  try
    Result := oIni.SectionExists(SECCION_CONEXION);
  finally
    oIni.Free;
  end;
end;

function ListarPerfilesArranque(
  const ADirectorio: string): TArray<TPerfilArranque>;
var
  oLista: TList<TPerfilArranque>;
  sRuta: string;
begin
  oLista := TList<TPerfilArranque>.Create;
  try
    if DirectoryExists(ADirectorio) then
    begin
      for sRuta in TDirectory.GetFiles(ADirectorio, '*.ini') do
      begin
        if SameText(ExtractFileExt(sRuta), '.ini') and
           EsPerfilConexion(sRuta) then
          oLista.Add(LeerPerfilArranqueIni(sRuta));
      end;
    end;
    oLista.Sort(TComparer<TPerfilArranque>.Construct(
      function(const A, B: TPerfilArranque): Integer
      begin
        Result := CompareText(A.Nombre, B.Nombre);
      end));
    Result := oLista.ToArray;
  finally
    oLista.Free;
  end;
end;

function IndicePerfilPreferido(
  const APerfiles: TArray<TPerfilArranque>;
  const ACandidatos: array of string): Integer;
var
  i: Integer;
  iCandidato: Integer;
begin
  Result := -1;
  iCandidato := Low(ACandidatos);
  while (Result < 0) and (iCandidato <= High(ACandidatos)) do
  begin
    if ACandidatos[iCandidato] <> '' then
    begin
      i := 0;
      while (Result < 0) and (i <= High(APerfiles)) do
      begin
        if SameText(APerfiles[i].Nombre, ACandidatos[iCandidato]) then
          Result := i;
        Inc(i);
      end;
    end;
    Inc(iCandidato);
  end;
  if Result < 0 then
    Result := 0;
end;

function PerfilInstalacion(const AEjecutable: string): string;
begin
  Result := LeerPerfilArranque(AEjecutable);
  if Result = '' then
    Result := ChangeFileExt(ExtractFileName(AEjecutable), '.ini');
end;

function DebeElegirPerfilArranque(
  const ADirectorio, AEjecutable: string): Boolean;
begin
  // El vcash.arranque.ini del instalador no evita la pregunta: con dos
  // o más perfiles decide el usuario. Solo vale si no se pregunta.
  Result := (PerfilIniArranque = '') and
    (LeerPerfilPredeterminado(ADirectorio, AEjecutable) = '') and
    (Length(ListarPerfilesArranque(ADirectorio)) >= 2);
end;

function PerfilLineaOrdenesInexistente(
  const ADirectorio: string;
  out ARuta: string): Boolean;
begin
  ARuta := '';
  Result := PerfilIniLineaOrdenes <> '';
  if Result then
  begin
    // Resolverla también trae, si falta, la copia que deja el
    // instalador para las demás cuentas (FZ-ISSUE-1321).
    ARuta := RutaIniAplicacion(ADirectorio);
    Result := not FileExists(ARuta);
  end;
end;

end.
