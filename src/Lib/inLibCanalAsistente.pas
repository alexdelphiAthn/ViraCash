unit inLibCanalAsistente;

interface

uses
  Winapi.Windows, System.SysUtils, Vcl.ExtCtrls, inLibServidorMcp,
  inLibPuestoIA, inLibVistaPuestoIA;

type
  TCanalAsistente = class
  private
    FGrupo: THandle;
    FEscritorio: HDESK;
    FTrabajador: Boolean;
    FVista: TVistaPuestoIA;
    FIdChat: DWORD;
    FLectura: THandle;
    FEscritura: THandle;
    FTemporizador: TTimer;
    FServidor: TServidorMcp;
    FPendiente: UTF8String;
    procedure Atender(Sender: TObject);
    procedure DetenerPuesto;
    procedure Desconectar;
    procedure Activar;
    procedure Arrancar(const ARuta, AParametros, AEscritorio: string;
      out ALeer, AEscribir: THandle; AEntrada: THandle = 0;
      ASalida: THandle = 0; AMapa: THandle = 0);
  public
    constructor Create(const ARuta: string; AAccion: TAccionTarifaMcp;
      AVentana: TAccionVentanaMcp; const APerfil: string = '';
      ALimites: TLeerLimitesMcp = nil);
    constructor CrearAislado(const ARuta, APerfil, AIni: string;
      const AInicio: TInicioPuestoIA;
      ASoporte: TAccionVentanaMcp = nil; ALimites: TLeerLimitesMcp = nil);
    constructor CrearServidor(AAccion: TAccionTarifaMcp;
      AVentana: TAccionVentanaMcp; AVista: TVentanaPuestoIA;
      ALimites: TLeerLimitesMcp = nil);
    destructor Destroy; override;
    function Mostrar(AActividad: Boolean = False;
      ATutorial: Boolean = False): Boolean;
  end;

implementation

uses
  Vcl.Forms;

const
  TAM_CANAL = 65536;
  TAM_RESPUESTA = 24 * 1024 * 1024;
  LISTA_HANDLES = $00020002;
  INICIO_EXTENDIDO = $00080000;

type
  TInicioExtendido = record
    Inicio: TStartupInfo;
    Lista: PProcThreadAttributeList;
  end;

// La declaración RTL exige una referencia para un parámetro reservado nil.
function ActualizarLista(ALista: PProcThreadAttributeList;
  AOpciones: DWORD; AAtributo: NativeUInt; AValor: Pointer;
  ATamano: NativeUInt; AAnterior, ALongitud: Pointer): BOOL; stdcall;
  external 'kernel32.dll' name 'UpdateProcThreadAttribute';

procedure ExigirExito(AExito: Boolean);
begin
  if not AExito then
    RaiseLastOSError;
end;

procedure Cerrar(var ACanal: THandle);
begin
  if (ACanal <> 0) and (ACanal <> INVALID_HANDLE_VALUE) then
    CloseHandle(ACanal);
  ACanal := 0;
end;

constructor TCanalAsistente.Create(const ARuta: string;
  AAccion: TAccionTarifaMcp; AVentana: TAccionVentanaMcp;
  const APerfil: string; ALimites: TLeerLimitesMcp);
begin
  inherited Create;
  FServidor := TServidorMcp.Create(AAccion, AVentana, True, False,
    AVentana, ALimites);
  if APerfil = '' then
    Arrancar(ARuta, '--sesion', '', FLectura, FEscritura)
  else
    Arrancar(ARuta, '--sesion --perfil=' + APerfil, '',
      FLectura, FEscritura);
  Activar;
end;

constructor TCanalAsistente.CrearServidor(AAccion: TAccionTarifaMcp;
  AVentana: TAccionVentanaMcp; AVista: TVentanaPuestoIA;
  ALimites: TLeerLimitesMcp);
begin
  inherited Create;
  FTrabajador := True;
  FVista := TVistaPuestoIA.Create(AVista);
  FLectura := GetStdHandle(STD_INPUT_HANDLE);
  FEscritura := GetStdHandle(STD_OUTPUT_HANDLE);
  FServidor := TServidorMcp.Create(AAccion, AVentana, False, False,
    nil, ALimites);
  Activar;
end;

constructor TCanalAsistente.CrearAislado(const ARuta, APerfil,
  AIni: string; const AInicio: TInicioPuestoIA;
  ASoporte: TAccionVentanaMcp; ALimites: TLeerLimitesMcp);
var
  Nombre: string;
  Lectura, Escritura, Mapa: THandle;
begin
  inherited Create;
  // La revisión de soporte requiere al usuario en su escritorio.
  FServidor := TServidorMcp.Create(nil, nil, True, True, ASoporte,
    ALimites);
  FGrupo := CrearGrupoPuestoIA;
  Nombre := PREFIJO_PUESTO + TGUID.NewGuid.ToString;
  FEscritorio := CreateDesktop(PChar(Nombre), nil, nil, 0,
    DESKTOP_CREATEWINDOW or DESKTOP_READOBJECTS or DESKTOP_WRITEOBJECTS,
    nil);
  ExigirExito(FEscritorio <> 0);
  Lectura := 0;
  Escritura := 0;
  Mapa := CrearMemoriaVistaIA;
  try
    Arrancar(ExpandFileName(ParamStr(0)), MODO_PUESTO + ' "' +
      ExtractFileName(AIni) + '" --vista=' + UIntToStr(Mapa),
      Nombre, Lectura, Escritura, 0, 0, Mapa);
    AInicio.Enviar(Escritura);
    Arrancar(ARuta, '--sesion --perfil=' + APerfil + ' --aislado=' +
      UIntToStr(Lectura) + ',' + UIntToStr(Escritura) + ' --vista=' +
      UIntToStr(Mapa), '', FLectura, FEscritura, Lectura, Escritura, Mapa);
  finally
    Cerrar(Mapa);
    Cerrar(Lectura);
    Cerrar(Escritura);
  end;
  Activar;
end;

procedure TCanalAsistente.Activar;
begin
  FTemporizador := TTimer.Create(nil);
  FTemporizador.Interval := 150;
  FTemporizador.OnTimer := Atender;
end;

procedure TCanalAsistente.Arrancar(const ARuta, AParametros,
  AEscritorio: string; out ALeer, AEscribir: THandle;
  AEntrada, ASalida, AMapa: THandle);
var
  Canales: array[0..5] of THandle;
  Cantidad, Banderas: DWORD;
  Proceso: TProcessInformation;
  Info: TInicioExtendido;
  Seguridad: TSecurityAttributes;
  Tamano: NativeUInt;
  Orden: string;
begin
  Seguridad := Default(TSecurityAttributes);
  Seguridad.nLength := SizeOf(Seguridad);
  Seguridad.bInheritHandle := True;
  Info := Default(TInicioExtendido);
  Info.Inicio.cb := SizeOf(Info);
  Info.Inicio.dwFlags := STARTF_USESTDHANDLES;
  Canales[0] := 0;
  Canales[1] := 0;
  Canales[2] := 0;
  Cantidad := 3;
  Banderas := INICIO_EXTENDIDO or CREATE_NO_WINDOW;
  if AEscritorio <> '' then
  begin
    Info.Inicio.lpDesktop := PChar(AEscritorio);
    Banderas := Banderas or CREATE_SUSPENDED or BELOW_NORMAL_PRIORITY_CLASS;
  end;
  if AEntrada <> 0 then
  begin
    Canales[3] := AEntrada;
    Canales[4] := ASalida;
    ExigirExito(SetHandleInformation(AEntrada, HANDLE_FLAG_INHERIT, 1));
    ExigirExito(SetHandleInformation(ASalida, HANDLE_FLAG_INHERIT, 1));
    Cantidad := 5;
  end;
  if AMapa <> 0 then
  begin
    Canales[Cantidad] := AMapa;
    Inc(Cantidad);
  end;
  try
    ExigirExito(CreatePipe(Canales[0], AEscribir, @Seguridad, TAM_CANAL));
    ExigirExito(CreatePipe(ALeer, Canales[1], @Seguridad, TAM_CANAL));
    ExigirExito(SetHandleInformation(ALeer, HANDLE_FLAG_INHERIT, 0));
    ExigirExito(SetHandleInformation(AEscribir, HANDLE_FLAG_INHERIT, 0));
    Canales[2] := CreateFile('NUL', GENERIC_WRITE, FILE_SHARE_WRITE or
      FILE_SHARE_READ, @Seguridad, OPEN_EXISTING, 0, 0);
    ExigirExito(Canales[2] <> INVALID_HANDLE_VALUE);
    Info.Inicio.hStdInput := Canales[0];
    Info.Inicio.hStdOutput := Canales[1];
    Info.Inicio.hStdError := Canales[2];
    Tamano := 0;
    InitializeProcThreadAttributeList(nil, 1, 0, Tamano);
    GetMem(Info.Lista, Tamano);
    try
      ExigirExito(InitializeProcThreadAttributeList(Info.Lista, 1, 0,
        Tamano));
      try
        ExigirExito(ActualizarLista(Info.Lista, 0, LISTA_HANDLES,
          @Canales[0], Cantidad * SizeOf(THandle), nil, nil));
        Orden := '"' + ARuta + '" ' + AParametros;
        ExigirExito(CreateProcess(PChar(ARuta), PChar(Orden), nil, nil,
          True, Banderas, nil, PChar(ExtractFilePath(ARuta)),
          Info.Inicio, Proceso));
        try
          if AEscritorio = '' then
            FIdChat := Proceso.dwProcessId
          else
          try
            ExigirExito(AssignProcessToJobObject(FGrupo, Proceso.hProcess));
            ExigirExito(ResumeThread(Proceso.hThread) <> DWORD(-1));
          except
            TerminateProcess(Proceso.hProcess, 1);
            raise;
          end;
        finally
          CloseHandle(Proceso.hThread);
          CloseHandle(Proceso.hProcess);
        end;
      finally
        DeleteProcThreadAttributeList(Info.Lista);
      end;
    finally
      FreeMem(Info.Lista);
    end;
  finally
    Cerrar(Canales[0]);
    Cerrar(Canales[1]);
    Cerrar(Canales[2]);
  end;
end;

// Solo la sesión principal puede pedir al chat que vuelva al frente.
function TCanalAsistente.Mostrar(AActividad, ATutorial: Boolean): Boolean;
var
  Aviso: UTF8String;
  Cantidad, Escritos: DWORD;
begin
  Result := not FTrabajador and (FIdChat <> 0) and (FLectura <> 0) and
    (FEscritura <> 0) and PeekNamedPipe(FLectura, nil, 0, nil, @Cantidad, nil);
  if Result then
  begin
    Aviso := '{"jsonrpc":"2.0","method":"notifications/viracash/';
    if ATutorial then
      Aviso := Aviso + 'tutorial"}'#10
    else if AActividad then
      Aviso := Aviso + 'actividad"}'#10
    else
      Aviso := Aviso + 'mostrar"}'#10;
    AllowSetForegroundWindow(FIdChat);
    Result := WriteFile(FEscritura, Aviso[1], Length(Aviso), Escritos, nil)
      and (Escritos = DWORD(Length(Aviso)));
  end;
end;

procedure TCanalAsistente.Desconectar;
begin
  if Assigned(FTemporizador) then
    FTemporizador.Enabled := False;
  Cerrar(FLectura);
  Cerrar(FEscritura);
  DetenerPuesto;
  if FTrabajador then
    Application.Terminate;
end;

procedure TCanalAsistente.DetenerPuesto;
begin
  Cerrar(FGrupo);
  if FEscritorio <> 0 then
  begin
    CloseDesktop(FEscritorio);
    FEscritorio := 0;
  end;
end;

destructor TCanalAsistente.Destroy;
begin
  Desconectar;
  FTemporizador.Free;
  FVista.Free;
  FServidor.Free;
  inherited;
end;

// El cliente espera cada respuesta antes de pedir la siguiente.
// Se procesa en VCL para usar solo la selección y permisos vigentes.
procedure TCanalAsistente.Atender(Sender: TObject);
var
  Cantidad, Leidos, Escritos: DWORD;
  Datos, Respuesta: UTF8String;
  Peticion: string;
  Fin: Integer;
begin
  FTemporizador.Enabled := False;
  try
    if Assigned(FVista) then
      FVista.Actualizar;
    if not PeekNamedPipe(FLectura, nil, 0, nil, @Cantidad, nil) or
      (Cantidad + DWORD(Length(FPendiente)) > TAM_CANAL) then
      Desconectar
    else if Cantidad > 0 then
    begin
      SetLength(Datos, Cantidad);
      if not ReadFile(FLectura, Datos[1], Cantidad, Leidos, nil) then
        Desconectar
      else
      begin
        FPendiente := FPendiente + Copy(Datos, 1, Leidos);
        Fin := Pos(AnsiChar(#10), FPendiente);
        while (Fin > 0) and (FLectura <> 0) do
        begin
          Peticion := Trim(string(Copy(FPendiente, 1, Fin - 1)));
          if (FGrupo <> 0) and (Peticion = '{"jsonrpc":"2.0",' +
            '"method":"notifications/viracash/detener"}') then
            DetenerPuesto;
          Respuesta := UTF8String(FServidor.Procesar(Peticion));
          Delete(FPendiente, 1, Fin);
          if Respuesta <> '' then
          begin
            Respuesta := Respuesta + #10;
            if (Length(Respuesta) > TAM_RESPUESTA) or
              not WriteFile(FEscritura, Respuesta[1], Length(Respuesta),
                Escritos, nil) or (Escritos <> DWORD(Length(Respuesta))) then
              Desconectar;
          end;
          Fin := Pos(AnsiChar(#10), FPendiente);
        end;
      end;
    end;
  finally
    FTemporizador.Enabled := FLectura <> 0;
  end;
end;

end.
