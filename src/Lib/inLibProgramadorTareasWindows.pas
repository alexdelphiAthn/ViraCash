{******************************************************************************}
{                                                                              }
{  Módulo:       inLibProgramadorTareasWindows                                 }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       20/09/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Instala, consulta y quita los servicios off line en el Programador de     }
{    tareas de Windows (interfaz de automatización Schedule.Service).          }
{******************************************************************************}
unit inLibProgramadorTareasWindows;

interface

uses
  inLibServiciosOffLineIntf;

type
  TProgramadorServiciosOffLineWindows = class(
    TInterfacedObject,
    IProgramadorServiciosOffLine)
  private
    function ConectarProgramador: OleVariant;
    procedure Trazar(const APaso: string);
    procedure AsegurarCom;
    function ObtenerCarpetaTareas(
      const AProgramador: OleVariant;
      ACrear: Boolean;
      out ACarpeta: OleVariant): Boolean;
    function ObtenerTarea(
      const ACarpeta: OleVariant;
      const ANombre: string;
      out ATarea: OleVariant): Boolean;
    function ProximaEjecucion(const ATarea: OleVariant): string;
    function UltimoArranque(const ATarea: OleVariant): TDateTime;
  protected
    // Lo que depende de Windows, aparte del orden en que se hace.
    function Elevado: Boolean; virtual;
    function RegistrarTarea(
      const AConfiguracion: TConfiguracionServicioOffLine;
      const AEntorno: TEntornoServiciosOffLine;
      const ACredencial: TCredencialServiciosOffLine;
      ASinInicioPorLotes: Boolean): HRESULT; virtual;
    function FaltaInicioPorLotes(
      const ACredencial: TCredencialServiciosOffLine;
      ARegistro: HRESULT): Boolean; virtual;
    function ConcederInicioPorLotes(
      const ACuenta: string): Boolean; virtual;
  public
    function Consultar(
      AServicio: TServicioOffLine;
      const AEntorno: TEntornoServiciosOffLine
    ): TEstadoServicioOffLine;
    function Instalar(
      const AConfiguracion: TConfiguracionServicioOffLine;
      const AEntorno: TEntornoServiciosOffLine;
      const ACredencial: TCredencialServiciosOffLine
    ): TResultadoServicioOffLine;
    function Desinstalar(
      AServicio: TServicioOffLine;
      const AEntorno: TEntornoServiciosOffLine
    ): TResultadoServicioOffLine;
  end;

function UsuarioWindowsActual: string;
function ProcesoElevado: Boolean;
function SesionSinAdministrador: Boolean;
// Registra la tarea y devuelve lo que contesta Windows: puede quedar
// registrada y avisar de que no arrancará.
function RegistrarDefinicionTarea(
  const ACarpeta, ADefinicion: OleVariant;
  const ANombre: string;
  AOpciones: Integer;
  const ACredencial: TCredencialServiciosOffLine): HRESULT;

implementation

uses
  System.SysUtils,
  System.Variants,
  System.Win.ComObj,
  Winapi.ActiveX,
  Winapi.Windows,
  inLibServiciosOffLine;

const
  PROGID_PROGRAMADOR_TAREAS = 'Schedule.Service';
  CLSID_PROGRAMADOR_TAREAS = '{0F87369F-A4E5-4CFC-BD3E-73E6154572DD}';
  TAREA_CREAR_O_ACTUALIZAR = 6;
  TAREA_ACCESO_CONTRASENA = 1;
  TAREA_ACCESO_S4U = 2;
  // SCHED_S_BATCH_LOGON_PROBLEM: registrada, pero a la cuenta le falta el
  // permiso para arrancarla. No es un error: no salta ninguna excepción.
  TAREA_SIN_INICIO_POR_LOTES = HRESULT($0004131C);
  // «Iniciar sesión como proceso por lotes».
  DERECHO_INICIO_POR_LOTES = 'SeBatchLogonRight';
  DIRECTIVA_CREAR_CUENTA = $00000010;
  DIRECTIVA_BUSCAR_NOMBRES = $00000800;

type
  // Interfaz ITaskFolder de Windows. Por variantes se pierde el aviso que
  // devuelve el registro; solo se declara lo necesario para llegar a él.
  ICarpetaTareas = interface(IDispatch)
    ['{8CFAC062-A080-4C15-9A88-AA7C2AF80DFC}']
    function LeerNombre(out ANombre: WideString): HRESULT; stdcall;
    function LeerRuta(out ARuta: WideString): HRESULT; stdcall;
    function GetFolder(
      const ARuta: WideString;
      out ACarpeta: IDispatch): HRESULT; stdcall;
    function GetFolders(
      AReservado: Integer;
      out ACarpetas: IDispatch): HRESULT; stdcall;
    function CreateFolder(
      const ANombre: WideString;
      ASeguridad: OleVariant;
      out ACarpeta: IDispatch): HRESULT; stdcall;
    function DeleteFolder(
      const ANombre: WideString;
      AReservado: Integer): HRESULT; stdcall;
    function GetTask(
      const ARuta: WideString;
      out ATarea: IDispatch): HRESULT; stdcall;
    function GetTasks(
      AOpciones: Integer;
      out ATareas: IDispatch): HRESULT; stdcall;
    function DeleteTask(
      const ANombre: WideString;
      AReservado: Integer): HRESULT; stdcall;
    function RegisterTask(
      const ARuta, AXml: WideString;
      AOpciones: Integer;
      AUsuario, AContrasena: OleVariant;
      AAcceso: Integer;
      ASeguridad: OleVariant;
      out ATarea: IDispatch): HRESULT; stdcall;
    function RegisterTaskDefinition(
      const ARuta: WideString;
      const ADefinicion: IDispatch;
      AOpciones: Integer;
      AUsuario, AContrasena: OleVariant;
      AAcceso: Integer;
      ASeguridad: OleVariant;
      out ATarea: IDispatch): HRESULT; stdcall;
  end;
  // Interfaz ITaskDefinition: solo se usa para pasarla al registro.
  IDefinicionTarea = interface(IDispatch)
    ['{F5BC8FC5-536D-4F77-B852-FBC1356FDEB6}']
  end;
  TTextoDirectiva = record
    Longitud: Word;
    LongitudMaxima: Word;
    Texto: PChar;
  end;
  TAtributosDirectiva = record
    Longitud: ULONG;
    Raiz: THandle;
    Nombre: Pointer;
    Atributos: ULONG;
    Seguridad: Pointer;
    Calidad: Pointer;
  end;

function LsaOpenPolicy(
  ASistema: Pointer;
  var AAtributos: TAtributosDirectiva;
  AAcceso: DWORD;
  out ADirectiva: THandle): Integer; stdcall; external 'advapi32.dll';
function LsaAddAccountRights(
  ADirectiva: THandle;
  ACuenta: PSID;
  var ADerecho: TTextoDirectiva;
  ACantidad: ULONG): Integer; stdcall; external 'advapi32.dll';
function LsaClose(
  ADirectiva: THandle): Integer; stdcall; external 'advapi32.dll';

function UsuarioWindowsActual: string;
var
  sDominio: string;
  sUsuario: string;
begin
  sDominio := Trim(GetEnvironmentVariable('USERDOMAIN'));
  sUsuario := Trim(GetEnvironmentVariable('USERNAME'));
  if sDominio = '' then
    sDominio := Trim(GetEnvironmentVariable('COMPUTERNAME'));
  if (sDominio <> '') and (sUsuario <> '') then
    Result := sDominio + '\' + sUsuario
  else
    Result := sUsuario;
end;

// El codigo de error de COM hace falta para diagnosticar: el texto
// del sistema por si solo no dice cual fue.
function MensajeErrorCom(AExcepcion: Exception): string;
begin
  Result := AExcepcion.Message;
  if AExcepcion is EOleSysError then
  begin
    Result := Result + Format(
      ' (0x%.8x)',
      [Cardinal(EOleSysError(AExcepcion).ErrorCode)]);
  end;
end;

// Lo que Windows cuenta del último fallo; vacío si no dice nada.
function DescripcionErrorCom: string;
var
  oInformacion: IErrorInfo;
  sTexto: WideString;
begin
  Result := '';
  if (GetErrorInfo(0, oInformacion) = S_OK) and
     Assigned(oInformacion) and
     Succeeded(oInformacion.GetDescription(sTexto)) then
    Result := Trim(sTexto);
end;

function RegistrarDefinicionTarea(
  const ACarpeta, ADefinicion: OleVariant;
  const ANombre: string;
  AOpciones: Integer;
  const ACredencial: TCredencialServiciosOffLine): HRESULT;
var
  iAcceso: Integer;
  oTarea: IDispatch;
  vContrasena: OleVariant;
begin
  iAcceso := TAREA_ACCESO_S4U;
  vContrasena := Null;
  if ModoAccesoServiciosOffLine(ACredencial) = masContrasena then
  begin
    iAcceso := TAREA_ACCESO_CONTRASENA;
    vContrasena := ACredencial.Contrasena;
  end;
  Result := (IDispatch(ACarpeta) as ICarpetaTareas).RegisterTaskDefinition(
    ANombre,
    IDispatch(ADefinicion) as IDefinicionTarea,
    AOpciones,
    ACredencial.Usuario,
    vContrasena,
    iAcceso,
    Null,
    oTarea);
  if Failed(Result) then
    raise EOleSysError.Create(DescripcionErrorCom, Result, 0);
end;

function TProgramadorServiciosOffLineWindows.ObtenerCarpetaTareas(
  const AProgramador: OleVariant;
  ACrear: Boolean;
  out ACarpeta: OleVariant): Boolean;
begin
  Result := True;
  try
    Trazar('GetFolder');
    ACarpeta := AProgramador.GetFolder(
      '\' + CARPETA_TAREAS_OFF_LINE);
  except
    on EOleSysError do
    begin
      if ACrear then
      begin
        ACarpeta := AProgramador.GetFolder('\').CreateFolder(
          CARPETA_TAREAS_OFF_LINE);
      end
      else
      begin
        ACarpeta := Unassigned;
        Result := False;
      end;
    end;
  end;
end;

function TProgramadorServiciosOffLineWindows.ObtenerTarea(
  const ACarpeta: OleVariant;
  const ANombre: string;
  out ATarea: OleVariant): Boolean;
begin
  Result := True;
  try
    Trazar('GetTask ' + ANombre);
    ATarea := ACarpeta.GetTask(ANombre);
  except
    on EOleSysError do
    begin
      ATarea := Unassigned;
      Result := False;
    end;
  end;
end;

function TProgramadorServiciosOffLineWindows.ProximaEjecucion(
  const ATarea: OleVariant): string;
var
  dtProxima: TDateTime;
begin
  Result := '';
  try
    dtProxima := ATarea.NextRunTime;
    if dtProxima > 0 then
      Result := DateTimeToStr(dtProxima);
  except
    on EOleSysError do
      Result := '';
  end;
end;

// Una tarea que no ha arrancado nunca devuelve una fecha de 1999.
function TProgramadorServiciosOffLineWindows.UltimoArranque(
  const ATarea: OleVariant): TDateTime;
begin
  try
    Result := ATarea.LastRunTime;
  except
    on EOleSysError do
      Result := 0;
  end;
end;

// Las trazas salen por OutputDebugString: aparecen en el panel
// Events del IDE y en cualquier visor de depuracion, y no molestan
// en produccion. Sirven para saber en que llamada de COM falla una
// instalacion concreta.
procedure TProgramadorServiciosOffLineWindows.Trazar(
  const APaso: string);
begin
  OutputDebugString(PChar('ServiciosOffLine: ' + APaso));
end;

// El hilo que abre la pantalla no siempre trae COM inicializado.
// No se llama a CoUninitialize: despues de despachar por variantes
// deja la automatizacion en un estado que revienta al finalizar el
// proceso, y en el hilo de la VCL COM debe seguir vivo de todos
// modos mientras dure la aplicacion.
procedure TProgramadorServiciosOffLineWindows.AsegurarCom;
var
  hResultado: HRESULT;
begin
  hResultado := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  Trazar(Format('CoInitializeEx = 0x%.8x', [Cardinal(hResultado)]));
end;

// Sin elevacion, el Programador rechaza registrar una tarea S4U
// (la que corre sin sesion y sin contrasena).
function ProcesoElevado: Boolean;
var
  Elevacion: TOKEN_ELEVATION;
  hToken: THandle;
  iDevueltos: DWORD;
begin
  Result := False;
  hToken := 0;
  if OpenProcessToken(GetCurrentProcess, TOKEN_QUERY, hToken) then
  begin
    try
      iDevueltos := 0;
      if GetTokenInformation(
           hToken,
           TokenElevation,
           @Elevacion,
           SizeOf(Elevacion),
           iDevueltos) then
        Result := Elevacion.TokenIsElevated <> 0;
    finally
      CloseHandle(hToken);
    end;
  end;
end;

// FZ-ISSUE-2562: la sesión es de una cuenta que no es administradora: ni
// tiene el permiso ni la mitad recortada del de un administrador. Si lo
// pide, se lo dará otra cuenta.
function SesionSinAdministrador: Boolean;
const
  ELEVACION_PREDETERMINADA = 1;
var
  hToken: THandle;
  iDevueltos: DWORD;
  iTipo: DWORD;
begin
  Result := False;
  hToken := 0;
  if not ProcesoElevado and
     OpenProcessToken(GetCurrentProcess, TOKEN_QUERY, hToken) then
  begin
    try
      iDevueltos := 0;
      iTipo := 0;
      if GetTokenInformation(
           hToken,
           TokenElevationType,
           @iTipo,
           SizeOf(iTipo),
           iDevueltos) then
        Result := iTipo = ELEVACION_PREDETERMINADA;
    finally
      CloseHandle(hToken);
    end;
  end;
end;

// Hay equipos donde el ProgID no resuelve y COM responde 'clase no
// registrada': se reintenta con el CLSID del Programador de tareas.
function TProgramadorServiciosOffLineWindows.ConectarProgramador:
  OleVariant;
begin
  try
    Trazar('CreateOleObject por ProgID');
    Result := CreateOleObject(PROGID_PROGRAMADOR_TAREAS);
  except
    on E: EOleSysError do
    begin
      Trazar('ProgID fallido: ' + MensajeErrorCom(E));
      Trazar('CreateComObject por CLSID');
      Result := CreateComObject(
        StringToGUID(CLSID_PROGRAMADOR_TAREAS)) as IDispatch;
    end;
  end;
  Trazar('Connect');
  Result.Connect;
  Trazar('Connect correcto');
end;

function TProgramadorServiciosOffLineWindows.Consultar(
  AServicio: TServicioOffLine;
  const AEntorno: TEntornoServiciosOffLine): TEstadoServicioOffLine;
var
  oCarpeta: OleVariant;
  oProgramador: OleVariant;
  oTarea: OleVariant;
begin
  Result := Default(TEstadoServicioOffLine);
  Result.Configuracion := ConfiguracionPredeterminadaServicioOffLine(
    AServicio,
    AEntorno);
  try
    AsegurarCom;
    try
      oProgramador := ConectarProgramador;
      if ObtenerCarpetaTareas(oProgramador, False, oCarpeta) and
         ObtenerTarea(
           oCarpeta,
           NombreTareaServicioOffLine(AServicio),
           oTarea) then
      begin
        Result := InterpretarXmlTareaServicioOffLine(
          oTarea.Xml,
          AServicio,
          AEntorno);
        Result.Habilitada := oTarea.Enabled;
        Result.ProximaEjecucion := ProximaEjecucion(oTarea);
        ValorarArranqueServicioOffLine(
          oTarea.Xml,
          UltimoArranque(oTarea),
          Now,
          Result);
      end;
    finally
      // Las variantes sueltan su interfaz al limpiarse.
      oTarea := Unassigned;
      oCarpeta := Unassigned;
      oProgramador := Unassigned;
    end;
  except
    on E: Exception do
    begin
      Result.Error := MensajeErrorCom(E);
      Trazar('Consultar ha fallado: ' + Result.Error);
    end;
  end;
end;

function TProgramadorServiciosOffLineWindows.Elevado: Boolean;
begin
  Result := ProcesoElevado;
end;

function TProgramadorServiciosOffLineWindows.RegistrarTarea(
  const AConfiguracion: TConfiguracionServicioOffLine;
  const AEntorno: TEntornoServiciosOffLine;
  const ACredencial: TCredencialServiciosOffLine;
  ASinInicioPorLotes: Boolean): HRESULT;
var
  oCarpeta: OleVariant;
  oDefinicion: OleVariant;
  oProgramador: OleVariant;
begin
  AsegurarCom;
  try
    oProgramador := ConectarProgramador;
    ObtenerCarpetaTareas(oProgramador, True, oCarpeta);
    oDefinicion := oProgramador.NewTask(0);
    oDefinicion.XmlText := ConstruirXmlTareaServicioOffLine(
      AConfiguracion,
      AEntorno,
      ACredencial,
      Now,
      ASinInicioPorLotes);
    Result := RegistrarDefinicionTarea(
      oCarpeta,
      oDefinicion,
      NombreTareaServicioOffLine(AConfiguracion.Servicio),
      TAREA_CREAR_O_ACTUALIZAR,
      ACredencial);
    Trazar(Format('Registrada = 0x%.8x', [Cardinal(Result)]));
  finally
    oDefinicion := Unassigned;
    oCarpeta := Unassigned;
    oProgramador := Unassigned;
  end;
end;

// Separa «dominio\cuenta». Sin dominio, la cuenta es de este equipo, salvo
// que lleve el suyo detrás («cuenta@dominio»).
procedure SepararCuenta(
  const ACuenta: string;
  out ADominio, ANombre: string);
var
  iBarra: Integer;
begin
  iBarra := Pos('\', ACuenta);
  ADominio := Copy(ACuenta, 1, iBarra - 1);
  ANombre := Copy(ACuenta, iBarra + 1);
  if (ADominio = '') and (Pos('@', ANombre) = 0) then
    ADominio := '.';
end;

// Con la contraseña se prueba el mismo inicio de sesión que hará el
// Programador; sin ella solo queda lo que ha contestado al registrarla.
function TProgramadorServiciosOffLineWindows.FaltaInicioPorLotes(
  const ACredencial: TCredencialServiciosOffLine;
  ARegistro: HRESULT): Boolean;
var
  hSesion: THandle;
  iError: DWORD;
  sDominio: string;
  sNombre: string;
begin
  Result := ARegistro = TAREA_SIN_INICIO_POR_LOTES;
  if ModoAccesoServiciosOffLine(ACredencial) = masContrasena then
  begin
    SepararCuenta(ACredencial.Usuario, sDominio, sNombre);
    hSesion := 0;
    if LogonUser(
         PChar(sNombre),
         Pointer(sDominio),
         PChar(ACredencial.Contrasena),
         LOGON32_LOGON_BATCH,
         LOGON32_PROVIDER_DEFAULT,
         hSesion) then
    begin
      CloseHandle(hSesion);
      Result := False;
    end
    else
    begin
      iError := GetLastError;
      if (iError = ERROR_LOGON_NOT_GRANTED) or
         (iError = ERROR_LOGON_TYPE_NOT_GRANTED) then
        Result := True;
    end;
  end;
end;

// Es lo que hace Windows al programar una tarea desde su asistente. Solo
// lo consigue un administrador.
function TProgramadorServiciosOffLineWindows.ConcederInicioPorLotes(
  const ACuenta: string): Boolean;
var
  aDominio: TArray<Char>;
  aSid: TArray<Byte>;
  eUso: SID_NAME_USE;
  hDirectiva: THandle;
  iDominio: DWORD;
  iSid: DWORD;
  rAtributos: TAtributosDirectiva;
  rDerecho: TTextoDirectiva;
  sCuenta: string;
begin
  Result := False;
  sCuenta := ACuenta;
  if sCuenta.StartsWith('.\') then
    Delete(sCuenta, 1, 2);
  iSid := 0;
  iDominio := 0;
  LookupAccountName(
    nil, PChar(sCuenta), nil, iSid, nil, iDominio, eUso);
  SetLength(aSid, iSid);
  SetLength(aDominio, iDominio);
  if (iSid > 0) and LookupAccountName(
       nil,
       PChar(sCuenta),
       PSID(aSid),
       iSid,
       PChar(aDominio),
       iDominio,
       eUso) then
  begin
    rAtributos := Default(TAtributosDirectiva);
    rAtributos.Longitud := SizeOf(rAtributos);
    if LsaOpenPolicy(
         nil,
         rAtributos,
         DIRECTIVA_CREAR_CUENTA or DIRECTIVA_BUSCAR_NOMBRES,
         hDirectiva) = 0 then
    begin
      rDerecho.Texto := DERECHO_INICIO_POR_LOTES;
      rDerecho.Longitud := Length(DERECHO_INICIO_POR_LOTES) *
        SizeOf(Char);
      rDerecho.LongitudMaxima := rDerecho.Longitud + SizeOf(Char);
      Result := LsaAddAccountRights(
        hDirectiva,
        PSID(aSid),
        rDerecho,
        1) = 0;
      LsaClose(hDirectiva);
    end;
  end;
  Trazar('Permiso de inicio por lotes: ' + BoolToStr(Result, True));
end;

function TProgramadorServiciosOffLineWindows.Instalar(
  const AConfiguracion: TConfiguracionServicioOffLine;
  const AEntorno: TEntornoServiciosOffLine;
  const ACredencial: TCredencialServiciosOffLine
): TResultadoServicioOffLine;
var
  hRegistro: HRESULT;
begin
  Result := Default(TResultadoServicioOffLine);
  try
    hRegistro := RegistrarTarea(
      AConfiguracion, AEntorno, ACredencial, False);
    if FaltaInicioPorLotes(ACredencial, hRegistro) then
    begin
      if Elevado then
      begin
        if ConcederInicioPorLotes(ACredencial.Usuario) then
        begin
          // Una directiva de la red puede negarlo igual: se comprueba.
          hRegistro := RegistrarTarea(
            AConfiguracion, AEntorno, ACredencial, False);
          Result.InicioPorLotesConcedido := not FaltaInicioPorLotes(
            ACredencial, hRegistro);
        end;
        Result.InicioPorLotesDenegado :=
          not Result.InicioPorLotesConcedido;
      end;
      Result.SinInicioPorLotes := not Result.InicioPorLotesConcedido;
      // La tarea lo lleva apuntado: la pantalla lo seguirá avisando.
      if Result.SinInicioPorLotes then
        RegistrarTarea(AConfiguracion, AEntorno, ACredencial, True);
    end;
    Result.Ok := True;
  except
    on E: Exception do
    begin
      Result.Mensaje := MensajeErrorCom(E);
      Result.AccesoDenegado := (E is EOleSysError) and
        (EOleSysError(E).ErrorCode = E_ACCESSDENIED);
      Trazar('Operacion fallida: ' + Result.Mensaje);
    end;
  end;
end;

function TProgramadorServiciosOffLineWindows.Desinstalar(
  AServicio: TServicioOffLine;
  const AEntorno: TEntornoServiciosOffLine): TResultadoServicioOffLine;
var
  oCarpeta: OleVariant;
  oProgramador: OleVariant;
  oTarea: OleVariant;
begin
  Result := Default(TResultadoServicioOffLine);
  try
    AsegurarCom;
    try
      oProgramador := ConectarProgramador;
      if ObtenerCarpetaTareas(oProgramador, False, oCarpeta) and
         ObtenerTarea(
           oCarpeta,
           NombreTareaServicioOffLine(AServicio),
           oTarea) then
      begin
        oCarpeta.DeleteTask(
          NombreTareaServicioOffLine(AServicio),
          0);
      end;
      Result.Ok := True;
    finally
      oTarea := Unassigned;
      oCarpeta := Unassigned;
      oProgramador := Unassigned;
    end;
  except
    on E: Exception do
    begin
      Result.Mensaje := MensajeErrorCom(E);
      Result.AccesoDenegado := (E is EOleSysError) and
        (EOleSysError(E).ErrorCode = E_ACCESSDENIED);
      Trazar('Operacion fallida: ' + Result.Mensaje);
    end;
  end;
end;

end.
