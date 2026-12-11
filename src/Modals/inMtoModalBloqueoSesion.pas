unit inMtoModalBloqueoSesion;

interface

uses
  System.Classes, System.SysUtils, System.Generics.Collections,
  Winapi.Windows, Vcl.Forms,
  cxButtons, cxLabel, cxTextEdit, inMtoFrmBase,
  inLibLogonAplicacionIntf;

type
  TfrmModalBloqueoSesion = class(TfrmBase)
    lblUsuario: TcxLabel;
    lblClave: TcxLabel;
    edtClave: TcxTextEdit;
    lblEstado: TcxLabel;
    btnDesbloquear: TcxButton;
    btnSalir: TcxButton;
    procedure FormShow(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure btnDesbloquearClick(Sender: TObject);
    procedure btnSalirClick(Sender: TObject);
  private
    FAutenticar: TFunc<string, TResultadoAutenticacionLogon>;
    FAutenticado: Boolean;
    FVentanasOcultas: TList<HWND>;
  public
    procedure Preparar(const AUsuario, APerfil: string;
      const AAutenticar: TFunc<string, TResultadoAutenticacionLogon>);
    destructor Destroy; override;
  end;

implementation

{$R *.dfm}

uses
  System.UITypes, inLibGlobalVar;

resourcestring
  STituloDesbloquearSesion = 'Desbloquear %s - %s';

procedure TfrmModalBloqueoSesion.Preparar(
  const AUsuario, APerfil: string;
  const AAutenticar: TFunc<string, TResultadoAutenticacionLogon>);
begin
  FAutenticar := AAutenticar;
  Caption := Format(STituloDesbloquearSesion, [oAppName, APerfil]);
  lblUsuario.Caption := AUsuario;
  FVentanasOcultas := TList<HWND>.Create;
end;

procedure TfrmModalBloqueoSesion.FormShow(Sender: TObject);
var
  i: Integer;
  Ventana: TCustomForm;
begin
  for i := 0 to Screen.CustomFormCount - 1 do
  begin
    Ventana := Screen.CustomForms[i];
    if (Ventana <> Self) and (Ventana.Parent = nil) and
      Ventana.HandleAllocated and IsWindowVisible(Ventana.Handle) then
    begin
      FVentanasOcultas.Add(Ventana.Handle);
      ShowWindow(Ventana.Handle, SW_HIDE);
    end;
  end;
end;

procedure TfrmModalBloqueoSesion.btnDesbloquearClick(Sender: TObject);
var
  Resultado: TResultadoAutenticacionLogon;
begin
  try
    Resultado := FAutenticar(edtClave.Text);
    FAutenticado := Resultado.Estado = ealAutenticado;
    if FAutenticado then
      ModalResult := mrOk
    else
      lblEstado.Caption := Resultado.Mensaje;
  except
    on E: Exception do
      lblEstado.Caption := E.Message;
  end;
  edtClave.Clear;
  if not FAutenticado then
    edtClave.SetFocus;
end;

procedure TfrmModalBloqueoSesion.btnSalirClick(Sender: TObject);
begin
  ModalResult := mrClose;
end;

procedure TfrmModalBloqueoSesion.FormCloseQuery(Sender: TObject;
  var CanClose: Boolean);
begin
  CanClose := FAutenticado or (ModalResult = mrClose);
end;

destructor TfrmModalBloqueoSesion.Destroy;
var
  Ventana: HWND;
begin
  if FAutenticado then
    for Ventana in FVentanasOcultas do
      if IsWindow(Ventana) then
        ShowWindow(Ventana, SW_SHOWNA);
  FVentanasOcultas.Free;
  inherited;
end;

end.
