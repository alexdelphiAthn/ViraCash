unit inMtoModalTunelSsh;

interface

uses
  System.Classes, Vcl.Forms, cxButtons, cxCheckBox, cxLabel, cxTextEdit,
  inLibConexionPerfilIntf, inMtoFrmBase;

type
  TfrmModalTunelSsh = class(TfrmBase)
    chkActivar: TcxCheckBox;
    lblServidor: TcxLabel;
    lblPuerto: TcxLabel;
    lblUsuario: TcxLabel;
    lblClave: TcxLabel;
    lblHuella: TcxLabel;
    edtServidor: TcxTextEdit;
    edtPuerto: TcxTextEdit;
    edtUsuario: TcxTextEdit;
    edtClave: TcxTextEdit;
    edtHuella: TcxTextEdit;
    btnAceptar: TcxButton;
    btnCancelar: TcxButton;
  public
    class function Ejecutar(AOwner: TComponent; var APerfil: TPerfilTunelSsh;
      out AClave: string; AClaveGuardada: Boolean): Boolean;
  end;

implementation

{$R *.dfm}

uses
  System.SysUtils, System.UITypes;

class function TfrmModalTunelSsh.Ejecutar(AOwner: TComponent;
  var APerfil: TPerfilTunelSsh; out AClave: string;
  AClaveGuardada: Boolean): Boolean;
var
  oFormulario: TfrmModalTunelSsh;
begin
  AClave := '';
  oFormulario := TfrmModalTunelSsh.Create(AOwner);
  try
    oFormulario.chkActivar.Checked := APerfil.Habilitado;
    oFormulario.edtServidor.Text := APerfil.Servidor;
    oFormulario.edtUsuario.Text := APerfil.Usuario;
    oFormulario.edtHuella.Text := APerfil.Huella;
    oFormulario.edtPuerto.Text := IntToStr(APerfil.Puerto);
    if AClaveGuardada then
      oFormulario.lblClave.Caption := 'Contraseña SSH (vacío conserva la actual)';
    Result := oFormulario.ShowModal = mrOk;
    if Result then
    begin
      APerfil.Habilitado := oFormulario.chkActivar.Checked;
      APerfil.Servidor := Trim(oFormulario.edtServidor.Text);
      APerfil.Puerto := StrToIntDef(Trim(oFormulario.edtPuerto.Text), 0);
      APerfil.Usuario := Trim(oFormulario.edtUsuario.Text);
      APerfil.Huella := Trim(oFormulario.edtHuella.Text);
      AClave := oFormulario.edtClave.Text;
      oFormulario.edtClave.Text := '';
    end;
  finally
    oFormulario.Free;
  end;
end;

end.
