unit inLibPuestoIA;

interface

uses
  Winapi.Windows, System.SysUtils;

type
  TInicioPuestoIA = record
    Usuario, Clave, Ambito: string;
    procedure Enviar(ACanal: THandle);
    function Recibir: Boolean;
  end;

function EsPuestoIA: Boolean;
function EscritorioActualIA: string;
function CrearGrupoPuestoIA: THandle;
function ConsultarEnChatIA(const ATexto: string): Boolean;

const
  PREFIJO_PUESTO = 'ViraCashIA-';
  MODO_PUESTO = '/puestoIA';

implementation

uses
  System.JSON;

procedure ExigirExito(AExito: Boolean);
begin
  if not AExito then
    RaiseLastOSError;
end;

function EsPuestoIA: Boolean;
begin
  Result := SameText(ParamStr(1), MODO_PUESTO);
end;

function EscritorioActualIA: string;
var
  Nombre: array[0..255] of Char;
  Tamano: DWORD;
begin
  Result := '';
  if GetUserObjectInformation(GetThreadDesktop(GetCurrentThreadId),
    UOI_NAME, @Nombre[0], SizeOf(Nombre), Tamano) then
    Result := PChar(@Nombre[0]);
end;

function CrearGrupoPuestoIA: THandle;
var
  Limites: TJobObjectExtendedLimitInformation;
  Interfaz: TJobObjectBasicUIRestrictions;
begin
  Result := CreateJobObject(nil, nil);
  ExigirExito(Result <> 0);
  try
    Limites := Default(TJobObjectExtendedLimitInformation);
    Limites.BasicLimitInformation.LimitFlags :=
      JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE or JOB_OBJECT_LIMIT_ACTIVE_PROCESS;
    Limites.BasicLimitInformation.ActiveProcessLimit := 1;
    ExigirExito(SetInformationJobObject(Result,
      JobObjectExtendedLimitInformation, @Limites, SizeOf(Limites)));
    Interfaz.UIRestrictionsClass := JOB_OBJECT_UILIMIT_READCLIPBOARD or
      JOB_OBJECT_UILIMIT_WRITECLIPBOARD or JOB_OBJECT_UILIMIT_DESKTOP or
      JOB_OBJECT_UILIMIT_SYSTEMPARAMETERS or
      JOB_OBJECT_UILIMIT_DISPLAYSETTINGS or JOB_OBJECT_UILIMIT_EXITWINDOWS;
    ExigirExito(SetInformationJobObject(Result,
      JobObjectBasicUIRestrictions, @Interfaz, SizeOf(Interfaz)));
  except
    CloseHandle(Result);
    raise;
  end;
end;

// La clave solo cruza el canal de entrada del propio vcash.exe.
// Marco binario de un solo uso, anterior a cualquier petición MCP.
procedure TInicioPuestoIA.Enviar(ACanal: THandle);
  procedure Escribir(const S: string);
  var
    N, Total: DWORD;
  begin
    N := Length(S) * SizeOf(Char);
    if N > 4096 then
      raise EArgumentException.Create('Datos de sesión demasiado largos.');
    ExigirExito(WriteFile(ACanal, N, SizeOf(N), Total, nil) and
      (Total = SizeOf(N)));
    if N > 0 then
      ExigirExito(WriteFile(ACanal, S[1], N, Total, nil) and (Total = N));
  end;
begin
  Escribir(Usuario);
  Escribir(Ambito);
  Escribir(Clave);
end;

function TInicioPuestoIA.Recibir: Boolean;
var
  Canal: THandle;

  function Leer(out S: string): Boolean;
  var
    N, Total: DWORD;
  begin
    Result := ReadFile(Canal, N, SizeOf(N), Total, nil) and
      (Total = SizeOf(N)) and (N <= 4096) and not Odd(N);
    if Result and (N > 0) then
    begin
      SetLength(S, N div SizeOf(Char));
      Result := ReadFile(Canal, S[1], N, Total, nil) and (Total = N);
    end;
  end;

begin
  Canal := GetStdHandle(STD_INPUT_HANDLE);
  Result := EsPuestoIA and (ParamCount = 3) and
    ParamStr(3).StartsWith('--vista=') and
    EscritorioActualIA.StartsWith(PREFIJO_PUESTO) and
    (GetFileType(Canal) = FILE_TYPE_PIPE) and
    (GetFileType(GetStdHandle(STD_OUTPUT_HANDLE)) = FILE_TYPE_PIPE) and
    Leer(Usuario) and (Usuario <> '') and Leer(Ambito) and
    (Ambito <> '') and Leer(Clave);
end;

// Solo bloquea al trabajador. El chat no envía otra llamada hasta
// resolver la actual. Una respuesta tardía o distinta nunca autoriza.
function ConsultarEnChatIA(const ATexto: string): Boolean;
var
  Mensaje: TJSONObject;
  Entrada, Salida: THandle;
  Linea, Esperada, Leida: UTF8String;
  Codigo: string;
  Total, Pendiente: DWORD;
  Hasta: UInt64;
begin
  Result := False;
  if EsPuestoIA and (ATexto <> '') and (Length(ATexto) <= 4000000) then
  begin
    Entrada := GetStdHandle(STD_INPUT_HANDLE);
    Salida := GetStdHandle(STD_OUTPUT_HANDLE);
    Codigo := TGUID.NewGuid.ToString;
    Mensaje := TJSONObject.Create;
    try
      Mensaje.AddPair('confirmar', ATexto);
      Mensaje.AddPair('solicitud', Codigo);
      Linea := UTF8String(Mensaje.ToJSON + #10);
    finally
      Mensaje.Free;
    end;
    Esperada := UTF8String('SI ' + Codigo + #10);
    if WriteFile(Salida, Linea[1], Length(Linea), Total, nil) and
      (Total = DWORD(Length(Linea))) then
    begin
      Hasta := GetTickCount64 + 300000;
      repeat
        if not PeekNamedPipe(Entrada, nil, 0, nil, @Pendiente, nil) then
          Break;
        if Pendiente > 0 then
        begin
          if Pendiente = DWORD(Length(Esperada)) then
          begin
            SetLength(Leida, Pendiente);
            Result := ReadFile(Entrada, Leida[1], Pendiente, Total, nil)
              and (Total = Pendiente) and (Leida = Esperada);
          end;
          Break;
        end;
        Sleep(40);
      until GetTickCount64 >= Hasta;
    end;
  end;
end;

end.
