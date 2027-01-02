unit inLibLectorScanner;

{ Lector de teclado para VCL. La trama delimitada se intercepta antes de
  los controles y los atajos. El código sin prefijo se resuelve en su
  editor habitual. En botones y rejillas de consulta se admiten códigos
  numéricos con Intro. La cadencia nunca identifica una etiqueta. }

interface

uses
  Winapi.Windows, Winapi.Messages, System.Classes, System.Generics.Collections,
  Vcl.Controls, Vcl.Forms, Vcl.AppEvnts;

type
  TEventoCodigoLeido = procedure(Sender: TObject;
    const ACodigo: string) of object;

  TDelimitadoresLector = record
    Prefijo: Char;
    Sufijo: Char;
    class function IntentarCrear(const APrefijo, ASufijo: string;
      out AResultado: TDelimitadoresLector): Boolean; static;
    class function Leer(AFormulario: TCustomForm): TDelimitadoresLector;
      static;
  end;

  TLectorScanner = class
  private
    FFormulario: TCustomForm;
    FDelimitadores: TDelimitadoresLector;
    FRejillaConsulta: TWinControl;
    FEventos: TApplicationEvents;
    FHandle: HWND;
    FLeyendoTrama: Boolean;
    FBufferTrama: string;
    FUltimoCaracter: Cardinal;
    FSufijosTrama: set of Byte;
    FTiempoTrama: Cardinal;
    FCaracterConsumido: Char;
    FDigitos: string;
    FDestinoDigitos: HWND;
    FCodigosPendientes: TQueue<string>;
    FProcesandoCodigo: Boolean;
    FPausado: Boolean;
    FOnCodigoLeido: TEventoCodigoLeido;
    FOnLecturaIniciada: TNotifyEvent;
    procedure WndProc(var Msg: TMessage);
    procedure ProgramarEntrega;
    procedure ReiniciarPlazo;
    procedure CancelarTrama;
    procedure LimpiarEntrada;
    function GetLecturaPendiente: Boolean;
    function Vigente: Boolean;
    function ConsumirSufijoTrama(ACaracter: Char): Boolean;
    function CodigoConIntro(const Msg: TMsg): Boolean;
    function DestinoSinEdicion(AVentana: HWND): Boolean;
    procedure Desactivar(Sender: TObject);
  protected
    function TiempoMensaje: Cardinal; virtual;
  public
    constructor Create(AFormulario: TCustomForm = nil);
    destructor Destroy; override;
    // Las vistas que ya filtran mensajes llaman a MensajeLector directamente.
    procedure ObservarMensajes(ARejillaConsulta: TWinControl = nil);
    procedure MensajeLector(var Msg: TMsg; var Handled: Boolean);
    function MensajeTrama(var AMensaje: TMsg;
      AContenedor: TWinControl): Boolean;
    procedure KeyDown(var Key: Word; Shift: TShiftState);
    procedure KeyPress(var Key: Char);
    function AtajoTeclado(var AMensaje: TWMKey): Boolean;
    procedure EncolarCodigo(const ACodigo: string);
    procedure PausarEntrega;
    procedure ReanudarEntrega;
    property LeyendoTrama: Boolean read FLeyendoTrama;
    property LecturaPendiente: Boolean read GetLecturaPendiente;
    property OnCodigoLeido: TEventoCodigoLeido read FOnCodigoLeido
      write FOnCodigoLeido;
    property OnLecturaIniciada: TNotifyEvent read FOnLecturaIniciada
      write FOnLecturaIniciada;
  end;

implementation

uses
  System.SysUtils, Vcl.StdCtrls, cxContainer, cxCheckBox, cxDropDownEdit,
  cxEdit, inLibParametrosIntf;

const
  WM_LECTOR_PROCESAR = WM_USER + 200;
  ID_PLAZO_TRAMA = 1;
  MS_TRAMA_INCOMPLETA = 1200;
  MS_SUFIJO_TRAS_TRAMA = 300;
  MINIMO_CIFRAS_SIN_EDITOR = 8;

class function TDelimitadoresLector.IntentarCrear(
  const APrefijo, ASufijo: string;
  out AResultado: TDelimitadoresLector): Boolean;

  function LeerAscii(const ATexto: string; out ACaracter: Char): Boolean;
  var
    Digito: Char;
    Valor: Integer;
  begin
    Valor := 0;
    Result := Length(ATexto) = 3;
    if Result then
      for Digito in ATexto do
      begin
        Result := Result and CharInSet(Digito, ['0'..'9']);
        Valor := Valor * 10 + Ord(Digito) - Ord('0');
      end;
    Result := Result and (Valor >= 1) and (Valor <= 127);
    if Result then
      ACaracter := Char(Valor);
  end;

begin
  AResultado := Default(TDelimitadoresLector);
  Result := LeerAscii(APrefijo, AResultado.Prefijo) and
    LeerAscii(ASufijo, AResultado.Sufijo) and
    (AResultado.Prefijo <> AResultado.Sufijo) and
    not CharInSet(AResultado.Prefijo, [#8, #9, #10, #13, #27]);
end;

class function TDelimitadoresLector.Leer(
  AFormulario: TCustomForm): TDelimitadoresLector;
var
  Proveedor: IProveedorParametros;
  Parametros: IParametrosAplicacion;
  Inicio, Fin: string;
begin
  if Supports(AFormulario, IProveedorParametros, Proveedor) then
    Parametros := Proveedor.ParametrosApp;
  if not Assigned(Parametros) and
     Supports(Application.MainForm, IProveedorParametros, Proveedor) then
    Parametros := Proveedor.ParametrosApp;
  Inicio := PREFIJO_LECTOR_DEFECTO;
  Fin := SUFIJO_LECTOR_DEFECTO;
  if Assigned(Parametros) then
  begin
    Inicio := Parametros.GetString(PARAMETRO_PREFIJO_LECTOR, Inicio);
    Fin := Parametros.GetString(PARAMETRO_SUFIJO_LECTOR, Fin);
  end;
  // Un perfil heredado inválido nunca debe bloquear el teclado.
  if not IntentarCrear(Inicio, Fin, Result) then
    IntentarCrear(PREFIJO_LECTOR_DEFECTO, SUFIJO_LECTOR_DEFECTO, Result);
end;

function CaracterTecla(ATecla: Word): Char;
begin
  Result := #0;
  if (GetKeyState(VK_CONTROL) < 0) and (GetKeyState(VK_MENU) >= 0) and
     (ATecla in [Ord('A')..Ord('Z')]) then
    Result := Char(ATecla - Ord('A') + 1)
  else if ATecla in [VK_TAB, VK_RETURN, VK_ESCAPE, VK_BACK] then
    Result := Char(ATecla);
end;

constructor TLectorScanner.Create(AFormulario: TCustomForm);
begin
  inherited Create;
  FFormulario := AFormulario;
  FCodigosPendientes := TQueue<string>.Create;
  FHandle := System.Classes.AllocateHWnd(WndProc);
end;

destructor TLectorScanner.Destroy;
begin
  FEventos.Free;
  if FHandle <> 0 then
  begin
    KillTimer(FHandle, ID_PLAZO_TRAMA);
    System.Classes.DeallocateHWnd(FHandle);
  end;
  FCodigosPendientes.Free;
  inherited;
end;

procedure TLectorScanner.ObservarMensajes(ARejillaConsulta: TWinControl);
begin
  if not Assigned(FFormulario) then
    raise EArgumentNilException.Create('Formulario');
  FRejillaConsulta := ARejillaConsulta;
  if not Assigned(FEventos) then
  begin
    FEventos := TApplicationEvents.Create(nil);
    FEventos.OnMessage := MensajeLector;
    FEventos.OnDeactivate := Desactivar;
  end;
end;

procedure TLectorScanner.Desactivar(Sender: TObject);
begin
  LimpiarEntrada;
end;

function TLectorScanner.TiempoMensaje: Cardinal;
begin
  Result := Cardinal(GetMessageTime);
end;

function Pertenece(AVentana: HWND; AContenedor: TWinControl): Boolean;
var
  Raiz: TWinControl;
  Propietario: TWinControl;
begin
  Result := Assigned(AContenedor) and AContenedor.HandleAllocated and
    ((AVentana = AContenedor.Handle) or
     IsChild(AContenedor.Handle, AVentana));
  // Una lista DevExpress puede recibir teclas en otra ventana superior.
  // El propietario del editor, no el del diálogo, determina su destino.
  if not Result and Assigned(AContenedor) and (AVentana <> 0) then
  begin
    Raiz := FindControl(GetAncestor(AVentana, GA_ROOT));
    if Raiz is TcxCustomPopupWindow then
    begin
      Propietario := TcxCustomPopupWindow(Raiz).OwnerControl;
      Result := Assigned(Propietario) and
        AContenedor.ContainsControl(Propietario);
    end;
  end;
end;

function TLectorScanner.Vigente: Boolean;
begin
  Result := not Assigned(FFormulario) or
    (not (csDestroying in FFormulario.ComponentState) and
     FFormulario.HandleAllocated and FFormulario.Showing and
     FFormulario.Enabled and
     ((GetActiveWindow = GetAncestor(FFormulario.Handle, GA_ROOT)) or
      Pertenece(GetActiveWindow, FFormulario)));
end;

type
  TLista = class(TcxCustomDropDownEdit);

// Una lectura con una lista abierta no debe aceptar el elemento resaltado.
procedure CerrarListaDelFormulario(AFormulario: TCustomForm);
var
  Control: TWinControl;
begin
  Control := Screen.ActiveControl;
  if Assigned(Control) and Control.HandleAllocated and
     Pertenece(Control.Handle, AFormulario) then
  begin
    while Assigned(Control) and not (Control is TcxCustomDropDownEdit) do
      if Control is TcxCustomPopupWindow then
        Control := TcxCustomPopupWindow(Control).OwnerControl
      else
        Control := Control.Parent;
    if Assigned(Control) and TLista(Control).DroppedDown then
      TLista(Control).CloseUp(crCancel);
  end;
end;

procedure TLectorScanner.WndProc(var Msg: TMessage);
var
  Codigo: string;
begin
  if (Msg.Msg = WM_TIMER) and (Msg.WParam = ID_PLAZO_TRAMA) then
  begin
    if FLeyendoTrama and
       (GetTickCount - FUltimoCaracter >= MS_TRAMA_INCOMPLETA) then
      CancelarTrama;
  end
  else if Msg.Msg = WM_LECTOR_PROCESAR then
  begin
    if not FPausado and not FProcesandoCodigo and
       (FCodigosPendientes.Count > 0) then
    begin
      if not Vigente then
        FCodigosPendientes.Clear
      else
      begin
        Codigo := FCodigosPendientes.Dequeue;
        FProcesandoCodigo := True;
        try
          if Assigned(FOnCodigoLeido) then
          begin
            CerrarListaDelFormulario(FFormulario);
            FOnCodigoLeido(Self, Codigo);
          end;
        finally
          FProcesandoCodigo := False;
          ProgramarEntrega;
        end;
      end;
    end;
  end
  else
    Msg.Result := DefWindowProc(FHandle, Msg.Msg, Msg.WParam, Msg.LParam);
end;

procedure TLectorScanner.ProgramarEntrega;
begin
  if not FPausado and not FProcesandoCodigo and
     (FCodigosPendientes.Count > 0) then
    if not PostMessage(FHandle, WM_LECTOR_PROCESAR, 0, 0) then
      RaiseLastOSError;
end;

procedure TLectorScanner.PausarEntrega;
begin
  FPausado := True;
end;

procedure TLectorScanner.ReanudarEntrega;
begin
  FPausado := False;
  ProgramarEntrega;
end;

procedure TLectorScanner.EncolarCodigo(const ACodigo: string);
begin
  if Assigned(FOnCodigoLeido) and (Trim(ACodigo) <> '') then
  begin
    FCodigosPendientes.Enqueue(Trim(ACodigo));
    if FCodigosPendientes.Count = 1 then
      ProgramarEntrega;
  end;
end;

function TLectorScanner.GetLecturaPendiente: Boolean;
begin
  Result := FLeyendoTrama or FProcesandoCodigo or
    (FCodigosPendientes.Count > 0);
end;

procedure TLectorScanner.ReiniciarPlazo;
begin
  FUltimoCaracter := GetTickCount;
  if SetTimer(FHandle, ID_PLAZO_TRAMA, MS_TRAMA_INCOMPLETA, nil) = 0 then
  begin
    CancelarTrama;
    RaiseLastOSError;
  end;
end;

procedure TLectorScanner.CancelarTrama;
begin
  if FLeyendoTrama then
    KillTimer(FHandle, ID_PLAZO_TRAMA);
  FLeyendoTrama := False;
  FBufferTrama := '';
end;

procedure TLectorScanner.LimpiarEntrada;
begin
  CancelarTrama;
  FDigitos := '';
  FSufijosTrama := [];
  FCaracterConsumido := #0;
end;

function TLectorScanner.ConsumirSufijoTrama(ACaracter: Char): Boolean;
begin
  Result := CharInSet(ACaracter, [#10, #13]) and
    (Ord(ACaracter) in FSufijosTrama) and
    ((TiempoMensaje - FTiempoTrama) <= MS_SUFIJO_TRAS_TRAMA);
  if Result and (ACaracter = #13) then
    Exclude(FSufijosTrama, 13)
  else
    FSufijosTrama := [];
end;

procedure TLectorScanner.KeyPress(var Key: Char);
var
  Codigo: string;
begin
  // Consultar el perfil al empezar. Un cambio guardado en Parámetros
  // se aplica en la siguiente etiqueta, nunca a mitad de la actual.
  if not FLeyendoTrama then
    FDelimitadores := TDelimitadoresLector.Leer(FFormulario);
  if Key = FDelimitadores.Prefijo then
  begin
    LimpiarEntrada;
    FLeyendoTrama := True;
    ReiniciarPlazo;
    Key := #0;
    if Assigned(FOnLecturaIniciada) then
      FOnLecturaIniciada(Self);
  end
  else if FLeyendoTrama then
  begin
    if Key = FDelimitadores.Sufijo then
    begin
      Codigo := FBufferTrama;
      CancelarTrama;
      case Key of
        #13: FSufijosTrama := [10];
        #10: FSufijosTrama := [];
      else
        FSufijosTrama := [10, 13];
      end;
      FTiempoTrama := TiempoMensaje;
      EncolarCodigo(Codigo);
    end
    else if Key = #27 then
      CancelarTrama
    else if not CharInSet(Key, [#10, #13]) then
    begin
      FBufferTrama := FBufferTrama + Key;
      ReiniciarPlazo;
    end;
    Key := #0;
  end
  else
  begin
    if ((FCaracterConsumido <> #0) and (Key = FCaracterConsumido)) or
       ConsumirSufijoTrama(Key) then
      Key := #0;
    FCaracterConsumido := #0;
  end;
end;

procedure TLectorScanner.KeyDown(var Key: Word; Shift: TShiftState);
begin
  FCaracterConsumido := #0;
  if Key = VK_RETURN then
  begin
    if FLeyendoTrama or ConsumirSufijoTrama(#13) then
      FCaracterConsumido := #13;
  end
  else if (Key = Ord('J')) and (ssCtrl in Shift) and
          not (ssAlt in Shift) then
  begin
    if ConsumirSufijoTrama(#10) then
      FCaracterConsumido := #10;
  end
  else if not (Key in [VK_CONTROL, VK_SHIFT, VK_MENU]) then
    FSufijosTrama := [];
  if FCaracterConsumido <> #0 then
    Key := 0;
end;

function TLectorScanner.AtajoTeclado(var AMensaje: TWMKey): Boolean;
var
  Tecla: Word;
begin
  Tecla := AMensaje.CharCode;
  KeyDown(Tecla, KeyDataToShiftState(AMensaje.KeyData));
  Result := Tecla = 0;
  if Result then
    AMensaje.CharCode := 0;
end;

function TLectorScanner.MensajeTrama(var AMensaje: TMsg;
  AContenedor: TWinControl): Boolean;
var
  Caracter: Char;
  Tecla: Word;
begin
  Result := False;
  if (AMensaje.message = WM_CHAR) or (AMensaje.message = WM_KEYDOWN) then
  begin
    if not Pertenece(AMensaje.hwnd, AContenedor) then
      LimpiarEntrada
    else if AMensaje.message = WM_CHAR then
    begin
      Caracter := Char(AMensaje.wParam);
      KeyPress(Caracter);
      Result := Caracter = #0;
    end
    else
    begin
      Tecla := Word(AMensaje.wParam);
      // Antes de los atajos de la ventana. Ctrl+C sigue copiando fuera
      // de una trama con los delimitadores de fábrica.
      Caracter := CaracterTecla(Tecla);
      if (Caracter <> #0) and not FLeyendoTrama then
        FDelimitadores := TDelimitadoresLector.Leer(FFormulario);
      if (Caracter <> #0) and ((Caracter = FDelimitadores.Prefijo) or
         (FLeyendoTrama and (Caracter = FDelimitadores.Sufijo))) then
      begin
        KeyPress(Caracter);
        Result := True;
      end
      else if FLeyendoTrama then
      begin
        // No entregar KeyDown al editor. Una rejilla podría iniciar
        // la edición antes de que llegue el WM_CHAR correspondiente.
        if Tecla = VK_ESCAPE then
          CancelarTrama
        else if not (Tecla in [VK_TAB, VK_RETURN]) then
          TranslateMessage(AMensaje);
        Result := True;
      end
      else if FSufijosTrama <> [] then
      begin
        KeyDown(Tecla, KeyDataToShiftState(AMensaje.lParam));
        Result := Tecla = 0;
        // Al tratar el mensaje aquí Windows no genera un segundo WM_CHAR.
        FCaracterConsumido := #0;
      end;
    end;
  end;
end;

function TLectorScanner.DestinoSinEdicion(AVentana: HWND): Boolean;
var
  Control: TWinControl;
begin
  Control := FindControl(AVentana);
  Result := (Control = FFormulario) or (Control is TButtonControl) or
    (Control is TcxCustomCheckBox) or
    (Assigned(FRejillaConsulta) and FRejillaConsulta.HandleAllocated and
     ((AVentana = FRejillaConsulta.Handle) or
      IsChild(FRejillaConsulta.Handle, AVentana)));
end;

// En controles sin edición, una secuencia numérica larga seguida de
// Intro se valida en la propia pantalla. Incluso si el código interno
// no es GTIN o es desconocido, ese Intro no debe accionar un botón.
function TLectorScanner.CodigoConIntro(const Msg: TMsg): Boolean;
var
  Codigo: string;
begin
  Result := False;
  if FDestinoDigitos <> Msg.hwnd then
    FDigitos := '';
  if (Msg.message = WM_CHAR) and
     (Msg.wParam >= Ord('0')) and (Msg.wParam <= Ord('9')) and
     DestinoSinEdicion(Msg.hwnd) then
  begin
    FDestinoDigitos := Msg.hwnd;
    FDigitos := FDigitos + Char(Msg.wParam);
    Result := True;
  end
  else if (FDigitos <> '') and
    (((Msg.message = WM_KEYDOWN) and (Msg.wParam = VK_RETURN) and
     (KeyDataToShiftState(Msg.lParam) = [])) or
     ((Msg.message = WM_CHAR) and (Msg.wParam = 13))) then
  begin
    Codigo := FDigitos;
    FDigitos := '';
    Result := Length(Codigo) >= MINIMO_CIFRAS_SIN_EDITOR;
    if Result then
      EncolarCodigo(Codigo);
  end
  else if (Msg.message = WM_CHAR) or
          not (Word(Msg.wParam) in [Ord('0')..Ord('9'),
            VK_NUMPAD0..VK_NUMPAD9]) then
    FDigitos := '';
end;

procedure TLectorScanner.MensajeLector(var Msg: TMsg; var Handled: Boolean);
begin
  if (Msg.message = WM_LBUTTONDOWN) or (Msg.message = WM_RBUTTONDOWN) then
    LimpiarEntrada
  else if (Msg.message = WM_CHAR) or (Msg.message = WM_KEYDOWN) then
  begin
    if Handled or not Vigente or not Pertenece(Msg.hwnd, FFormulario) then
      LimpiarEntrada
    else
    begin
      Handled := MensajeTrama(Msg, FFormulario);
      if not Handled then
        Handled := CodigoConIntro(Msg);
    end;
  end;
end;

end.
