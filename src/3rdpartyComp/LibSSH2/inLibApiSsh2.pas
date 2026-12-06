unit inLibApiSsh2;

interface

uses
  Winapi.Windows, Winapi.Winsock2;

const
  LIBSSH2_ERROR_EAGAIN = -37;
  LIBSSH2_ERROR_SOCKET_SEND = -7;
  LIBSSH2_ERROR_SOCKET_DISCONNECT = -13;
  LIBSSH2_ERROR_SOCKET_RECV = -43;
  LIBSSH2_ERROR_CHANNEL_CLOSED = -26;
  LIBSSH2_ERROR_CHANNEL_EOF_SENT = -27;
  LIBSSH2_METHOD_HOSTKEY = 1;
  LIBSSH2_HOSTKEY_HASH_SHA256 = 3;
  LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR = $00000100;
  LOAD_LIBRARY_SEARCH_SYSTEM32 = $00000800;

type
  TSesionSsh2 = Pointer;
  TCanalSsh2 = Pointer;

  TApiSsh2 = class(TInterfacedObject)
  private
    FModulo: HMODULE;
    FModuloTls: HMODULE;
    FInicializada: Boolean;
    FSalir: procedure; cdecl;
    function Simbolo(const ANombre: AnsiString): Pointer;
  public
    CrearSesion: function(Reservar, Liberar, Redimensionar,
      Datos: Pointer): TSesionSsh2; cdecl;
    LiberarSesion: function(Sesion: TSesionSsh2): Integer; cdecl;
    Bloqueante: procedure(Sesion: TSesionSsh2; Valor: Integer); cdecl;
    TiempoEspera: procedure(Sesion: TSesionSsh2; Milisegundos: LongInt); cdecl;
    PreferirMetodo: function(Sesion: TSesionSsh2; Tipo: Integer;
      Metodos: PAnsiChar): Integer; cdecl;
    Negociar: function(Sesion: TSesionSsh2; Socket: TSocket): Integer; cdecl;
    Huella: function(Sesion: TSesionSsh2; Tipo: Integer): Pointer; cdecl;
    Autenticar: function(Sesion: TSesionSsh2; Usuario: PAnsiChar;
      TamUsuario: Cardinal; Clave: PAnsiChar; TamClave: Cardinal;
      CambioClave: Pointer): Integer; cdecl;
    UltimoError: function(Sesion: TSesionSsh2): Integer; cdecl;
    ConfigurarKeepAlive: procedure(Sesion: TSesionSsh2; PedirRespuesta: Integer;
      Intervalo: Cardinal); cdecl;
    EnviarKeepAlive: function(Sesion: TSesionSsh2;
      SegundosRestantes: PInteger): Integer; cdecl;
    AbrirCanal: function(Sesion: TSesionSsh2; Destino: PAnsiChar;
      Puerto: Integer; Origen: PAnsiChar; PuertoOrigen: Integer): TCanalSsh2;
      cdecl;
    LiberarCanal: function(Canal: TCanalSsh2): Integer; cdecl;
    LeerCanal: function(Canal: TCanalSsh2; Flujo: Integer;
      Buffer: Pointer; Tamano: NativeUInt): NativeInt; cdecl;
    EscribirCanal: function(Canal: TCanalSsh2; Flujo: Integer;
      Buffer: Pointer; Tamano: NativeUInt): NativeInt; cdecl;
    FinCanal: function(Canal: TCanalSsh2): Integer; cdecl;
    VentanaEscritura: function(Canal: TCanalSsh2;
      VentanaInicial: Pointer): LongWord; cdecl;

    constructor Create;
    destructor Destroy; override;
  end;

function ApiSsh2(out AApi: TApiSsh2): IInterface;

implementation

uses
  System.Classes, System.Hash, System.IOUtils, System.SysUtils,
  System.SyncObjs, System.Zip, Winapi.ShlObj;

const
  {$IFDEF WIN64}
  NOMBRE_OPENSSL = 'libssl-3-x64.dll';
  {$ELSE}
  NOMBRE_OPENSSL = 'libssl-3.dll';
  {$ENDIF}

var
  GInicializacion: TCriticalSection;
  GApi: TApiSsh2;
  GReferenciaApi: IInterface;

function CoincideArchivo(const ARuta, AHash: string): Boolean;
begin
  Result := TFile.Exists(ARuta) and
    (THashSHA2.GetHashStringFromFile(ARuta) = AHash);
end;

procedure EscribirArchivo(const ARuta: string; const ABytes: TBytes);
var
  oContenido: TBytesStream;
  sHash, sTemporal: string;
begin
  oContenido := TBytesStream.Create(ABytes);
  try
    sHash := THashSHA2.GetHashString(oContenido);
  finally
    oContenido.Free;
  end;
  if not CoincideArchivo(ARuta, sHash) then
  begin
    sTemporal := ARuta + '.' + TGUID.NewGuid.ToString + '.tmp';
    try
      TFile.WriteAllBytes(sTemporal, ABytes);
      if not MoveFileEx(PChar(sTemporal), PChar(ARuta),
        MOVEFILE_REPLACE_EXISTING) and not CoincideArchivo(ARuta, sHash) then
        raise EInOutError.CreateFmt('No se pudo preparar %s para SSH.',
          [ExtractFileName(ARuta)]);
    finally
      if TFile.Exists(sTemporal) then
        TFile.Delete(sTemporal);
    end;
  end;
end;

function PrepararRuntime: string;
var
  aCarpeta: array[0..MAX_PATH - 1] of Char;
  aBytes: TBytes;
  oRecurso: TResourceStream;
  oZip: TZipFile;
  sArchivo, sDestino: string;
  i: Integer;
begin
  if SHGetFolderPath(0, CSIDL_LOCAL_APPDATA, 0, SHGFP_TYPE_CURRENT,
    aCarpeta) <> S_OK then
    raise EInOutError.Create('No se pudo obtener la carpeta local de usuario.');
  oRecurso := TResourceStream.Create(HInstance, 'VIRACASH_SSH_RUNTIME',
    RT_RCDATA);
  try
    Result := TPath.Combine(aCarpeta, 'viracash\runtime-ssh\' +
      THashSHA2.GetHashString(oRecurso));
    oRecurso.Position := 0;
    oZip := TZipFile.Create;
    try
      oZip.Open(oRecurso, zmRead);
      for i := 0 to oZip.FileCount - 1 do
      begin
        sArchivo := StringReplace(oZip.FileNames[i], '/', PathDelim,
          [rfReplaceAll]);
        sDestino := TPath.Combine(Result, sArchivo);
        ForceDirectories(ExtractFilePath(sDestino));
        oZip.Read(i, aBytes);
        EscribirArchivo(sDestino, aBytes);
      end;
    finally
      oZip.Free;
    end;
  finally
    oRecurso.Free;
  end;
end;

function TApiSsh2.Simbolo(const ANombre: AnsiString): Pointer;
begin
  Result := GetProcAddress(FModulo, PAnsiChar(ANombre));
  if Result = nil then
    raise Exception.CreateFmt('No se encuentra %s en libssh2.',
      [string(ANombre)]);
end;

constructor TApiSsh2.Create;
var
  Inicializar: function(Opciones: Integer): Integer; cdecl;
  sRuta: string;
begin
  inherited Create;
  sRuta := PrepararRuntime;
  FModuloTls := LoadLibraryEx(PChar(TPath.Combine(sRuta, NOMBRE_OPENSSL)), 0,
    LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR or LOAD_LIBRARY_SEARCH_SYSTEM32);
  if FModuloTls = 0 then
    raise Exception.CreateFmt('No se pudo cargar OpenSSL de ViraCash (%d).',
      [GetLastError]);
  FModulo := LoadLibraryEx(PChar(TPath.Combine(sRuta, 'ssh\libssh2-1.dll')), 0,
    LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR or LOAD_LIBRARY_SEARCH_SYSTEM32);
  if FModulo = 0 then
    raise Exception.CreateFmt('No se pudo cargar libssh2 de ViraCash (%d).',
      [GetLastError]);
  @Inicializar := Simbolo('libssh2_init');
  @FSalir := Simbolo('libssh2_exit');
  @CrearSesion := Simbolo('libssh2_session_init_ex');
  @LiberarSesion := Simbolo('libssh2_session_free');
  @Bloqueante := Simbolo('libssh2_session_set_blocking');
  @TiempoEspera := Simbolo('libssh2_session_set_timeout');
  @PreferirMetodo := Simbolo('libssh2_session_method_pref');
  @Negociar := Simbolo('libssh2_session_handshake');
  @Huella := Simbolo('libssh2_hostkey_hash');
  @Autenticar := Simbolo('libssh2_userauth_password_ex');
  @UltimoError := Simbolo('libssh2_session_last_errno');
  @ConfigurarKeepAlive := Simbolo('libssh2_keepalive_config');
  @EnviarKeepAlive := Simbolo('libssh2_keepalive_send');
  @AbrirCanal := Simbolo('libssh2_channel_direct_tcpip_ex');
  @LiberarCanal := Simbolo('libssh2_channel_free');
  @LeerCanal := Simbolo('libssh2_channel_read_ex');
  @EscribirCanal := Simbolo('libssh2_channel_write_ex');
  @FinCanal := Simbolo('libssh2_channel_eof');
  @VentanaEscritura := Simbolo('libssh2_channel_window_write_ex');
  if Inicializar(0) <> 0 then
    raise Exception.Create('No se pudo inicializar libssh2 de ViraCash.');
  FInicializada := True;
end;

destructor TApiSsh2.Destroy;
begin
  if FInicializada then
    FSalir;
  if FModulo <> 0 then
    FreeLibrary(FModulo);
  if FModuloTls <> 0 then
    FreeLibrary(FModuloTls);
  inherited;
end;

function ApiSsh2(out AApi: TApiSsh2): IInterface;
begin
  GInicializacion.Enter;
  try
    if GApi = nil then
    begin
      GApi := TApiSsh2.Create;
      GReferenciaApi := GApi;
    end;
    AApi := GApi;
    Result := GReferenciaApi;
  finally
    GInicializacion.Leave;
  end;
end;

initialization
  GInicializacion := TCriticalSection.Create;

finalization
  GReferenciaApi := nil;
  GInicializacion.Free;

end.
