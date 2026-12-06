unit inLibTunelMySqlSsh;

interface

type
  ITunelMySqlSsh = interface
    ['{59F4BD2D-D1C5-4636-BC3B-EBBC3FA84395}']
    function PuertoLocal: Word;
    function Disponible: Boolean;
  end;

function AbrirTunelMySqlSsh(const AServidorSsh, AUsuario, AClave, AHuella,
  AServidorMySql: string; APuertoSsh, APuertoMySql: Word;
  ATiempoMs: Integer): ITunelMySqlSsh;

implementation

uses
  System.Classes, System.SysUtils, System.NetEncoding,
  System.Generics.Collections, Winapi.Windows, Winapi.Winsock2, inLibApiSsh2;

const
  TAM_BUFFER = 16384;
  TAM_SOLICITUD_TLS = 36;
  MASCARA_CLIENT_SSL = $08;

type
  TBufferTunel = record
    Datos: array[0..TAM_BUFFER - 1] of AnsiChar;
    Posicion: Integer;
    Longitud: Integer;
    function Vacio: Boolean;
  end;

  TConexionMySql = class
  private
    FApi: TApiSsh2;
    FSocket: TSocket;
    FCanal: TCanalSsh2;
    FDesdeMySql, FDesdeSsh: TBufferTunel;
    FVerificoTls: Boolean;
    FCerrada: Boolean;
    FInicio: UInt64;
    procedure RecibirCliente;
    procedure RecibirServidor;
    procedure EnviarCliente;
    function EnviarServidor: Boolean;
  public
    constructor Create(AApi: TApiSsh2; ASocket: TSocket);
    destructor Destroy; override;
  end;

  TReenvioMySqlSsh = class(TThread)
  private
    FApi: TApiSsh2;
    FEscucha: TSocket;
    FSesion: TSesionSsh2;
    FDestino: UTF8String;
    FPuertoDestino: Word;
    FEsperaMs: Integer;
    procedure EliminarCanalesCerrados(AConexiones: TObjectList<TConexionMySql>);
    procedure AceptarCliente(AConexiones: TObjectList<TConexionMySql>);
    procedure Reenviar(AConexiones: TObjectList<TConexionMySql>;
      var APendiente: TConexionMySql);
  protected
    procedure Execute; override;
  public
    constructor Create(AApi: TApiSsh2; AEscucha: TSocket; ASesion: TSesionSsh2;
      const ADestino: string; APuertoDestino: Word; AEsperaMs: Integer);
  end;

  TTunelMySqlSsh = class(TInterfacedObject, ITunelMySqlSsh)
  private
    FReferenciaApi: IInterface;
    FApi: TApiSsh2;
    FSocketSsh: TSocket;
    FEscucha: TSocket;
    FSesion: TSesionSsh2;
    FHilo: TReenvioMySqlSsh;
    FPuerto: Word;
    FWinsockInicializado: Boolean;
    procedure VerificarHuella(const AHuella: string);
    procedure Autenticar(const AUsuario, AClave: string);
    procedure CrearEscucha;
    function PuertoLocal: Word;
    function Disponible: Boolean;
  public
    constructor Create(const AServidorSsh, AUsuario, AClave, AHuella,
      AServidorMySql: string; APuertoSsh, APuertoMySql: Word;
      ATiempoMs: Integer);
    destructor Destroy; override;
  end;

procedure ComprobarSocket(AResultado: Integer; const AOperacion: string);
begin
  if AResultado = SOCKET_ERROR then
    raise Exception.CreateFmt('%s (Winsock %d).',
      [AOperacion, WSAGetLastError]);
end;

procedure ComprobarSsh(AResultado: Integer; const AOperacion: string);
begin
  if AResultado <> 0 then
    raise Exception.CreateFmt('%s (SSH %d).', [AOperacion, AResultado]);
end;

procedure CambiarBloqueo(ASocket: TSocket; ANoBloqueante: Boolean);
var
  iModo: u_long;
begin
  iModo := Ord(ANoBloqueante);
  ComprobarSocket(ioctlsocket(ASocket, LongInt(FIONBIO), iModo),
    'No se pudo configurar el socket SSH');
end;

function ConectarSocket(const AServidor: string;
  APuerto: Word; ATiempoMs: Integer): TSocket;
var
  rPistas: addrinfoW;
  pDirecciones, pDireccion: PaddrinfoW;
  rEscritura, rError: TFDSet;
  rEspera: TTimeVal;
  iResultado, iError, iLongitud: Integer;
  iLimite, iAhora, iRestante: UInt64;
begin
  rPistas := Default(addrinfoW);
  rPistas.ai_family := AF_UNSPEC;
  rPistas.ai_socktype := SOCK_STREAM;
  rPistas.ai_protocol := IPPROTO_TCP;
  iResultado := GetAddrInfoW(PChar(AServidor), PChar(IntToStr(APuerto)),
    rPistas, pDirecciones);
  if iResultado <> 0 then
    raise Exception.CreateFmt('No se pudo resolver el servidor SSH (%d).',
      [iResultado]);
  Result := INVALID_SOCKET;
  iError := WSAECONNREFUSED;
  try
    iLimite := GetTickCount64 + UInt64(ATiempoMs);
    pDireccion := pDirecciones;
    while Assigned(pDireccion) and (Result = INVALID_SOCKET) and
      (GetTickCount64 < iLimite) do
    begin
      Result := socket(pDireccion.ai_family, SOCK_STREAM, IPPROTO_TCP);
      if Result <> INVALID_SOCKET then
      begin
        try
          CambiarBloqueo(Result, True);
          iResultado := connect(Result, pDireccion.ai_addr^,
            pDireccion.ai_addrlen);
          if iResultado = SOCKET_ERROR then
          begin
            iError := WSAGetLastError;
            if iError = WSAEWOULDBLOCK then
            begin
              iAhora := GetTickCount64;
              iRestante := 0;
              if iAhora < iLimite then
                iRestante := iLimite - iAhora;
              rEspera.tv_sec := iRestante div 1000;
              rEspera.tv_usec := (iRestante mod 1000) * 1000;
              FD_ZERO(rEscritura);
              _FD_SET(Result, rEscritura);
              rError := rEscritura;
              iResultado := Winapi.Winsock2.select(0, nil, @rEscritura,
                @rError, @rEspera);
              iError := WSAETIMEDOUT;
              if iResultado > 0 then
              begin
                iLongitud := SizeOf(iError);
                ComprobarSocket(getsockopt(Result, SOL_SOCKET, SO_ERROR,
                  @iError, iLongitud), 'No se pudo comprobar el socket SSH');
              end
              else if iResultado = SOCKET_ERROR then
                iError := WSAGetLastError;
            end;
          end
          else
            iError := 0;
          if iError = 0 then
            CambiarBloqueo(Result, False);
        except
          closesocket(Result);
          raise;
        end;
        if iError <> 0 then
        begin
          closesocket(Result);
          Result := INVALID_SOCKET;
        end;
      end
      else
        iError := WSAGetLastError;
      pDireccion := pDireccion.ai_next;
    end;
  finally
    FreeAddrInfoW(pDirecciones^);
  end;
  if Result = INVALID_SOCKET then
    raise Exception.CreateFmt('No se pudo conectar al servidor SSH (%d).',
      [iError]);
end;

function TBufferTunel.Vacio: Boolean;
begin
  Result := Posicion = Longitud;
end;

constructor TConexionMySql.Create(AApi: TApiSsh2; ASocket: TSocket);
var
  iSinDemora: Integer;
begin
  inherited Create;
  FApi := AApi;
  FSocket := ASocket;
  FInicio := GetTickCount64;
  iSinDemora := 1;
  ComprobarSocket(setsockopt(FSocket, IPPROTO_TCP, TCP_NODELAY,
    @iSinDemora, SizeOf(iSinDemora)), 'No se pudo configurar el socket MySQL');
  CambiarBloqueo(FSocket, True);
end;

destructor TConexionMySql.Destroy;
begin
  if FCanal <> nil then
    FApi.LiberarCanal(FCanal);
  closesocket(FSocket);
  inherited;
end;

procedure TConexionMySql.RecibirCliente;
var
  iCantidad: Integer;
begin
  if FDesdeMySql.Vacio then
  begin
    FDesdeMySql.Posicion := 0;
    FDesdeMySql.Longitud := 0;
  end;
  if FDesdeMySql.Vacio or not FVerificoTls then
  begin
    iCantidad := recv(FSocket, FDesdeMySql.Datos[FDesdeMySql.Longitud],
      TAM_BUFFER - FDesdeMySql.Longitud, 0);
    if iCantidad = 0 then
      FCerrada := True
    else if iCantidad > 0 then
      Inc(FDesdeMySql.Longitud, iCantidad)
    else if WSAGetLastError <> WSAEWOULDBLOCK then
      FCerrada := True;

    if not FVerificoTls and (FDesdeMySql.Longitud >= TAM_SOLICITUD_TLS) then
    begin
      FVerificoTls :=
        (Ord(FDesdeMySql.Datos[0]) = TAM_SOLICITUD_TLS - 4) and
        (FDesdeMySql.Datos[1] = #0) and (FDesdeMySql.Datos[2] = #0) and
        (FDesdeMySql.Datos[3] = #1) and
        ((Ord(FDesdeMySql.Datos[5]) and MASCARA_CLIENT_SSL) <> 0);
      FCerrada := FCerrada or not FVerificoTls;
    end;
  end;
end;

function TConexionMySql.EnviarServidor: Boolean;
var
  iCantidad: NativeInt;
begin
  Result := True;
  if FVerificoTls and not FDesdeMySql.Vacio then
  begin
    iCantidad := FApi.EscribirCanal(FCanal, 0,
      @FDesdeMySql.Datos[FDesdeMySql.Posicion],
      FDesdeMySql.Longitud - FDesdeMySql.Posicion);
    if iCantidad > 0 then
      Inc(FDesdeMySql.Posicion, iCantidad)
    else if (iCantidad = LIBSSH2_ERROR_CHANNEL_CLOSED) or
            (iCantidad = LIBSSH2_ERROR_CHANNEL_EOF_SENT) then
      FCerrada := True
    else if (iCantidad < 0) and (iCantidad <> LIBSSH2_ERROR_EAGAIN) then
      ComprobarSsh(iCantidad, 'Error al escribir en el canal SSH');
    Result := iCantidad <> LIBSSH2_ERROR_EAGAIN;
  end;
end;

procedure TConexionMySql.RecibirServidor;
var
  iCantidad: NativeInt;
begin
  if FDesdeSsh.Vacio then
  begin
    iCantidad := FApi.LeerCanal(FCanal, 0, @FDesdeSsh.Datos[0], TAM_BUFFER);
    if iCantidad > 0 then
    begin
      FDesdeSsh.Posicion := 0;
      FDesdeSsh.Longitud := iCantidad;
    end
    else if iCantidad = LIBSSH2_ERROR_CHANNEL_CLOSED then
      FCerrada := True
    else if (iCantidad < 0) and (iCantidad <> LIBSSH2_ERROR_EAGAIN) then
      ComprobarSsh(iCantidad, 'Error al leer el canal SSH');
  end;
end;

procedure TConexionMySql.EnviarCliente;
var
  iCantidad: Integer;
begin
  if not FDesdeSsh.Vacio then
  begin
    iCantidad := send(FSocket, FDesdeSsh.Datos[FDesdeSsh.Posicion],
      FDesdeSsh.Longitud - FDesdeSsh.Posicion, 0);
    if iCantidad > 0 then
      Inc(FDesdeSsh.Posicion, iCantidad)
    else if (iCantidad = SOCKET_ERROR) and
      (WSAGetLastError <> WSAEWOULDBLOCK) then
      FCerrada := True;
  end;
  if FDesdeSsh.Vacio and (FApi.FinCanal(FCanal) <> 0) then
    FCerrada := True;
end;

constructor TReenvioMySqlSsh.Create(AApi: TApiSsh2; AEscucha: TSocket;
  ASesion: TSesionSsh2; const ADestino: string; APuertoDestino: Word;
  AEsperaMs: Integer);
begin
  inherited Create(True);
  FApi := AApi;
  FEscucha := AEscucha;
  FSesion := ASesion;
  FDestino := UTF8String(ADestino);
  FPuertoDestino := APuertoDestino;
  FEsperaMs := AEsperaMs;
end;

procedure TReenvioMySqlSsh.EliminarCanalesCerrados(
  AConexiones: TObjectList<TConexionMySql>);
var
  i: Integer;
begin
  for i := AConexiones.Count - 1 downto 0 do
    if AConexiones[i].FCerrada then
    begin
      FApi.Bloqueante(FSesion, 1);
      try
        AConexiones.Delete(i);
      finally
        FApi.Bloqueante(FSesion, 0);
      end;
    end;
end;

procedure TReenvioMySqlSsh.AceptarCliente(
  AConexiones: TObjectList<TConexionMySql>);
var
  iCliente: TSocket;
  iError: Integer;
  oConexion: TConexionMySql;
begin
  iCliente := accept(FEscucha, nil, nil);
  if iCliente <> INVALID_SOCKET then
  begin
    oConexion := TConexionMySql.Create(FApi, iCliente);
    AConexiones.Add(oConexion);
    FApi.Bloqueante(FSesion, 1);
    try
      oConexion.FCanal := FApi.AbrirCanal(FSesion, PAnsiChar(FDestino),
        FPuertoDestino, '127.0.0.1', 0);
    finally
      FApi.Bloqueante(FSesion, 0);
    end;
    if oConexion.FCanal = nil then
    begin
      oConexion.FCerrada := True;
      iError := FApi.UltimoError(FSesion);
      if (iError = LIBSSH2_ERROR_SOCKET_SEND) or
         (iError = LIBSSH2_ERROR_SOCKET_DISCONNECT) or
         (iError = LIBSSH2_ERROR_SOCKET_RECV) then
        ComprobarSsh(iError, 'Se perdió la comunicación SSH');
    end;
  end
  else if WSAGetLastError <> WSAEWOULDBLOCK then
    ComprobarSocket(SOCKET_ERROR, 'No se pudo aceptar la conexión MySQL local');
end;

procedure TReenvioMySqlSsh.Reenviar(
  AConexiones: TObjectList<TConexionMySql>; var APendiente: TConexionMySql);
var
  oConexion: TConexionMySql;
begin
  for oConexion in AConexiones do
    if not oConexion.FCerrada then
    begin
      oConexion.RecibirCliente;
      if not oConexion.FCerrada then
      begin
        if not oConexion.FVerificoTls and
           (GetTickCount64 - oConexion.FInicio >= UInt64(FEsperaMs)) then
          oConexion.FCerrada := True
        else
        begin
          if (APendiente = nil) and
             (FApi.VentanaEscritura(oConexion.FCanal, nil) <> 0) and
             not oConexion.EnviarServidor then
            APendiente := oConexion;
          oConexion.RecibirServidor;
          oConexion.EnviarCliente;
        end;
      end;
    end;
end;

procedure TReenvioMySqlSsh.Execute;
var
  oConexiones: TObjectList<TConexionMySql>;
  oPendiente: TConexionMySql;
  iPendienteDesde: UInt64;
  iCodigo: Integer;
begin
  oConexiones := nil;
  oPendiente := nil;
  iPendienteDesde := 0;
  try
    oConexiones := TObjectList<TConexionMySql>.Create;
    FApi.Bloqueante(FSesion, 0);
    while not Terminated do
    begin
      // Antes de escribir en otro canal se repite EAGAIN con el mismo buffer.
      if Assigned(oPendiente) then
      begin
        if oPendiente.EnviarServidor then
          oPendiente := nil
        else if GetTickCount64 - iPendienteDesde >= UInt64(FEsperaMs) then
          raise Exception.Create('Tiempo agotado al escribir por SSH.');
      end;
      if not Assigned(oPendiente) then
      begin
        EliminarCanalesCerrados(oConexiones);
        AceptarCliente(oConexiones);
        iCodigo := FApi.EnviarKeepAlive(FSesion, nil);
        if iCodigo <> LIBSSH2_ERROR_EAGAIN then
          ComprobarSsh(iCodigo, 'Se perdió la comunicación SSH');
        iPendienteDesde := GetTickCount64;
      end;
      Reenviar(oConexiones, oPendiente);
      if oConexiones.Count = 0 then
        Sleep(25)
      else
        Sleep(5);
    end;
  finally
    closesocket(FEscucha);
    FApi.Bloqueante(FSesion, 1);
    oConexiones.Free;
  end;
end;

constructor TTunelMySqlSsh.Create(
  const AServidorSsh, AUsuario, AClave, AHuella, AServidorMySql: string;
  APuertoSsh, APuertoMySql: Word; ATiempoMs: Integer);
var
  rWinsock: TWSAData;
  iCodigo: Integer;
begin
  inherited Create;
  FSocketSsh := INVALID_SOCKET;
  FEscucha := INVALID_SOCKET;
  FReferenciaApi := ApiSsh2(FApi);
  iCodigo := WSAStartup($0202, rWinsock);
  if iCodigo <> 0 then
    raise Exception.CreateFmt('No se pudo iniciar Winsock (%d).', [iCodigo]);
  FWinsockInicializado := True;
  FSocketSsh := ConectarSocket(AServidorSsh, APuertoSsh, ATiempoMs);
  FSesion := FApi.CrearSesion(nil, nil, nil, nil);
  if FSesion = nil then
    raise Exception.Create('No se pudo crear la sesión SSH.');
  FApi.TiempoEspera(FSesion, ATiempoMs);
  ComprobarSsh(FApi.PreferirMetodo(FSesion, LIBSSH2_METHOD_HOSTKEY,
    'ssh-ed25519'), 'No se pudo seleccionar la clave de servidor ED25519');
  ComprobarSsh(FApi.Negociar(FSesion, FSocketSsh),
    'No se pudo negociar la sesión SSH');
  VerificarHuella(AHuella);
  Autenticar(AUsuario, AClave);
  FApi.ConfigurarKeepAlive(FSesion, 1, 30);
  CrearEscucha;
  FHilo := TReenvioMySqlSsh.Create(FApi, FEscucha, FSesion, AServidorMySql,
    APuertoMySql, ATiempoMs);
  FHilo.Start;
  FEscucha := INVALID_SOCKET;
end;

destructor TTunelMySqlSsh.Destroy;
begin
  if Assigned(FHilo) then
  begin
    FHilo.Terminate;
    FHilo.WaitFor;
    FHilo.Free;
  end;
  if FSesion <> nil then
    FApi.LiberarSesion(FSesion);
  if FEscucha <> INVALID_SOCKET then
    closesocket(FEscucha);
  if FSocketSsh <> INVALID_SOCKET then
    closesocket(FSocketSsh);
  if FWinsockInicializado then
    WSACleanup;
  inherited;
end;

procedure TTunelMySqlSsh.VerificarHuella(const AHuella: string);
var
  pHuella: Pointer;
  aBytesHuella: TBytes;
  sHuella: string;
begin
  pHuella := FApi.Huella(FSesion, LIBSSH2_HOSTKEY_HASH_SHA256);
  if pHuella = nil then
    raise Exception.Create('No se pudo calcular la huella del servidor SSH.');
  SetLength(aBytesHuella, 32);
  Move(pHuella^, aBytesHuella[0], Length(aBytesHuella));
  sHuella := TNetEncoding.Base64.EncodeBytesToString(aBytesHuella);
  sHuella := 'SHA256:' + Copy(sHuella, 1, 43);
  if sHuella <> AHuella then
    raise Exception.Create('La huella del servidor SSH no coincide.');
end;

procedure TTunelMySqlSsh.Autenticar(const AUsuario, AClave: string);
var
  sUsuario, sClave: UTF8String;
begin
  sUsuario := UTF8String(AUsuario);
  sClave := UTF8String(AClave);
  try
    ComprobarSsh(FApi.Autenticar(FSesion, PAnsiChar(sUsuario),
      Length(sUsuario), PAnsiChar(sClave), Length(sClave), nil),
      'No se pudo autenticar al usuario SSH');
  finally
    if sClave <> '' then
      FillChar(PAnsiChar(sClave)^, Length(sClave), 0);
  end;
end;

procedure TTunelMySqlSsh.CrearEscucha;
var
  rLocal: TSockAddrIn;
  iTamano, iExclusivo: Integer;
begin
  FEscucha := socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
  if FEscucha = INVALID_SOCKET then
    ComprobarSocket(SOCKET_ERROR, 'No se pudo crear el socket MySQL local');
  iExclusivo := 1;
  ComprobarSocket(setsockopt(FEscucha, SOL_SOCKET, not SO_REUSEADDR,
    @iExclusivo, SizeOf(iExclusivo)), 'No se pudo proteger el puerto local');
  rLocal := Default(TSockAddrIn);
  rLocal.sin_family := AF_INET;
  rLocal.sin_addr.S_addr := inet_addr('127.0.0.1');
  iTamano := SizeOf(rLocal);
  ComprobarSocket(bind(FEscucha, TSockAddr(rLocal), iTamano),
    'No se pudo reservar el puerto local del túnel');
  ComprobarSocket(listen(FEscucha, SOMAXCONN),
    'No se pudo escuchar en el puerto local del túnel');
  ComprobarSocket(getsockname(FEscucha, TSockAddr(rLocal), iTamano),
    'No se pudo obtener el puerto local del túnel');
  FPuerto := ntohs(rLocal.sin_port);
  CambiarBloqueo(FEscucha, True);
end;

function TTunelMySqlSsh.PuertoLocal: Word;
begin
  Result := FPuerto;
end;

function TTunelMySqlSsh.Disponible: Boolean;
begin
  Result := Assigned(FHilo) and
    (WaitForSingleObject(FHilo.Handle, 0) = WAIT_TIMEOUT);
end;

function AbrirTunelMySqlSsh(const AServidorSsh, AUsuario, AClave, AHuella,
  AServidorMySql: string; APuertoSsh, APuertoMySql: Word;
  ATiempoMs: Integer): ITunelMySqlSsh;
begin
  Result := TTunelMySqlSsh.Create(AServidorSsh, AUsuario, AClave, AHuella,
    AServidorMySql, APuertoSsh, APuertoMySql, ATiempoMs);
end;

end.
