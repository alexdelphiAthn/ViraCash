unit inLibPerfilAsistenteIA;

interface

function LeerPerfilIA(const APerfil: string): string;
procedure GuardarPerfilIA(const APerfil, AAnterior, AContenido: string);

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.RegularExpressions,
  Winapi.Windows, Winapi.ShlObj, inLibProteccionCredenciales,
  inLibCredencialesConexionWindows;

function Identificador(const APerfil: string): string;
begin
  if not TRegEx.IsMatch(APerfil, '\AViraCash/IA/[A-Fa-f0-9]{64}\z') then
    raise EArgumentException.Create('Perfil de IA no válido.');
  Result := LowerCase(Copy(APerfil, 13, 64));
end;

function ArchivoPerfil(const APerfil: string): string;
var
  Carpeta: array[0..MAX_PATH] of Char;
begin
  if SHGetFolderPath(0, CSIDL_LOCAL_APPDATA, 0, 0, Carpeta) <> S_OK then
    raise EInOutError.Create('No se pudo localizar el perfil de Windows.');
  Result := TPath.Combine(string(Carpeta), 'viracash\asistente-ia\' +
    Identificador(APerfil) + '.dat');
end;

function LeerArchivo(const ARuta, APerfil: string): string;
var
  Prefijo, Texto: string;
begin
  Prefijo := 'ViraCash/IA/' + Identificador(APerfil) + #10;
  Texto := DesprotegerSecretoUsuario(TFile.ReadAllText(ARuta,
    TEncoding.ASCII));
  if not Texto.StartsWith(Prefijo) or (Length(Texto) <= Length(Prefijo)) then
    raise EConvertError.Create('El archivo de IA no corresponde al perfil.');
  Result := Copy(Texto, Length(Prefijo) + 1, MaxInt);
end;

function LeerPerfilIA(const APerfil: string): string;
var
  Ruta: string;
begin
  Ruta := ArchivoPerfil(APerfil);
  if TFile.Exists(Ruta) then
    Result := LeerArchivo(Ruta, APerfil)
  else if not LeerCredencialConexionWindows(APerfil, Result) then
    Result := '';
end;

procedure GuardarPerfilIA(const APerfil, AAnterior, AContenido: string);
var
  Ruta, Temporal, Cifrado: string;
  Bloqueo: THandle;
  Espera: DWORD;
  AnteriorEnWindows: Boolean;
begin
  Ruta := ArchivoPerfil(APerfil);
  TDirectory.CreateDirectory(ExtractFilePath(Ruta));
  Bloqueo := CreateMutex(nil, False,
    PChar('Local\ViraCash.IA.' + Identificador(APerfil)));
  if Bloqueo = 0 then
    RaiseLastOSError;
  try
    Espera := WaitForSingleObject(Bloqueo, 3000);
    if (Espera <> WAIT_OBJECT_0) and (Espera <> WAIT_ABANDONED) then
      raise EInOutError.Create('Otro puesto está guardando el perfil.');
    try
      AnteriorEnWindows := not TFile.Exists(Ruta) and (AAnterior <> '');
      if AAnterior <> LeerPerfilIA(APerfil) then
        raise EInOutError.Create('El perfil ha cambiado. Vuelve a abrir ' +
          'los parámetros de IA.');
      Cifrado := ProtegerSecretoUsuario('ViraCash/IA/' +
        Identificador(APerfil) + #10 + AContenido);
      Temporal := Ruta + '.' + TPath.GetRandomFileName;
      try
        TFile.WriteAllText(Temporal, Cifrado, TEncoding.ASCII);
        if LeerArchivo(Temporal, APerfil) <> AContenido then
          raise EInOutError.Create('Error al comprobar el perfil de IA.');
        if not MoveFileEx(PChar(Temporal), PChar(Ruta),
          MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
          RaiseLastOSError;
      finally
        if TFile.Exists(Temporal) then
          TFile.Delete(Temporal);
      end;
      if LeerPerfilIA(APerfil) <> AContenido then
        raise EInOutError.Create('No se pudo verificar el perfil guardado.');
      if AnteriorEnWindows then
        EliminarCredencialConexionWindows(APerfil);
    finally
      ReleaseMutex(Bloqueo);
    end;
  finally
    CloseHandle(Bloqueo);
  end;
end;

end.
