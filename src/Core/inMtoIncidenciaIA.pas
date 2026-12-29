unit inMtoIncidenciaIA;

interface

uses
  System.Classes, inLibEnvioErroresIntf;

function RevisarIncidenciaIA(AOwner: TComponent;
  const ABorrador: string; out AContacto: TContactoError): Boolean;
function EnviarIncidenciaIA(const AServicio: IServicioEnvioErrores;
  const AContacto: TContactoError): string;

implementation

uses
  System.SysUtils, System.UITypes, Vcl.Forms, Vcl.Controls, Vcl.Dialogs,
  cxLabel, cxTextEdit, cxMemo, cxButtons, inMtoFrmBase, inLibMensajesVcl;

type
  TfrmIncidenciaIA = class(TfrmBase)
  private
    FTexto: TcxMemo;
    FEmail, FTelefono: TcxTextEdit;
    procedure Preparar(const ABorrador: string);
    procedure Aceptar(Sender: TObject);
  end;

procedure TfrmIncidenciaIA.Preparar(const ABorrador: string);

  procedure Situar(C: TControl; X, Y, Ancho, Alto: Integer);
  begin
    C.Parent := Self;
    C.SetBounds(ScaleValue(X), ScaleValue(Y), ScaleValue(Ancho),
      ScaleValue(Alto));
  end;

  procedure Rotulo(const ATexto: string; X, Y, Ancho, Alto: Integer);
  var
    L: TcxLabel;
  begin
    L := TcxLabel.Create(Self);
    L.AutoSize := False;
    L.Properties.WordWrap := True;
    L.Caption := ATexto;
    Situar(L, X, Y, Ancho, Alto);
  end;

var
  Enviar, Cancelar: TcxButton;
begin
  Caption := 'Envío de errores · Revisar mensaje al programador';
  BorderStyle := bsDialog;
  Position := poScreenCenter;
  ClientWidth := ScaleValue(600);
  ClientHeight := ScaleValue(484);
  Rotulo('Describe la pantalla, los pasos, lo ocurrido y el resultado ' +
    'esperado. Quita datos personales, claves y cifras privadas del ' +
    'mensaje.', 16, 10, 568, 54);
  FTexto := TcxMemo.Create(Self);
  FTexto.Properties.MaxLength := 1800;
  FTexto.Text := ABorrador;
  Situar(FTexto, 16, 68, 568, 152);
  Rotulo('Correo de contacto', 16, 232, 300, 24);
  Rotulo('Teléfono', 358, 232, 226, 24);
  FEmail := TcxTextEdit.Create(Self);
  FEmail.Properties.MaxLength := 150;
  Situar(FEmail, 16, 258, 328, 28);
  FTelefono := TcxTextEdit.Create(Self);
  FTelefono.Properties.MaxLength := 25;
  Situar(FTelefono, 358, 258, 226, 28);
  Rotulo('Al enviar, soporte recibirá este texto, tu contacto y los ' +
    'datos habituales de Envío de errores (empresa y datos fiscales, ' +
    'usuario, grupo, almacén, caja, equipo, licencia y versión). ' +
    'Sin capturas, archivos de registro, copias ni historial del chat. ' +
    'La solicitud se registra en Ayuda → Envío de errores.',
    16, 300, 568, 118);
  Cancelar := TcxButton.Create(Self);
  Cancelar.Caption := 'Cancelar';
  Cancelar.Cancel := True;
  Cancelar.ModalResult := mrCancel;
  Situar(Cancelar, 228, 432, 130, 36);
  Enviar := TcxButton.Create(Self);
  Enviar.Caption := 'Enviar al programador';
  Enviar.OnClick := Aceptar;
  Situar(Enviar, 372, 432, 212, 36);
end;

procedure TfrmIncidenciaIA.Aceptar(Sender: TObject);
begin
  if (Trim(FTexto.Text) = '') or not EmailSoporteValido(FEmail.Text)
    or not TelefonoSoporteValido(FTelefono.Text) then
    ShowMessage_fza('Revisa el mensaje, el correo y el teléfono.')
  else if MessageDlg_fza('¿Enviar esta solicitud a soporte ahora?',
    mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes then
    ModalResult := mrOk;
end;

function RevisarIncidenciaIA(AOwner: TComponent;
  const ABorrador: string; out AContacto: TContactoError): Boolean;
var
  V: TfrmIncidenciaIA;
begin
  AContacto := Default(TContactoError);
  V := TfrmIncidenciaIA.Create(AOwner);
  try
    V.Preparar(ABorrador);
    Result := V.ShowModal = mrOk;
    if Result then
    begin
      AContacto.Email := Trim(V.FEmail.Text);
      AContacto.Telefono := Trim(V.FTelefono.Text);
      AContacto.Descripcion := Trim(V.FTexto.Text);
    end;
  finally
    V.Free;
  end;
end;

function EnviarIncidenciaIA(const AServicio: IServicioEnvioErrores;
  const AContacto: TContactoError): string;
var
  Datos: TEvidenciaError;
  Envio: TResultadoEnvioError;
begin
  // Preparar captura pantalla y log de excepciones. El borrador manual
  // carece de ambos y solo utiliza el transporte normal de soporte.
  Datos := Default(TEvidenciaError);
  Datos.InstanteError := Now;
  Datos.ClaseError := 'ConsultaAsistenteIA';
  Datos.MensajeError := 'Solicitud de revisión del programa';
  Datos.SinPantallazo := True;
  Datos.SinLog := True;
  Envio := AServicio.Enviar(Datos, AContacto);
  if Envio.Ok then
    Result := 'Soporte recibió la solicitud. Referencia ' +
      Envio.Referencia + '. Seguimiento en Ayuda → Envío de errores.'
  else
    Result := 'Envío sin confirmar. Revisa Ayuda → Envío de errores ' +
      'antes de volver a intentarlo.';
end;

end.
