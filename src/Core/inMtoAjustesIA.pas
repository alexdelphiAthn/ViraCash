unit inMtoAjustesIA;

interface

uses
  System.Classes;

function ModoIAActivo(const APerfil: string): Boolean;
function AislarIA(const APerfil: string): Boolean;
function EditarAjustesIA(AOwner: TComponent;
  const APerfil, AUsuario: string): Boolean;

implementation

uses
  System.SysUtils, System.JSON, System.RegularExpressions, System.UITypes,
  Vcl.Controls, Vcl.Forms, cxButtons, cxLabel, cxCheckBox, cxTextEdit,
  cxDropDownEdit, inMtoFrmBase, inLibPerfilAsistenteIA,
  inLibMensajesVcl;

type
  TfrmAjustesIA = class(TfrmBase)
  private
    FActivo, FBorrar, FAislado: TcxCheckBox;
    FProveedor: TcxComboBox;
    FModelo, FDireccion, FClave: TcxTextEdit;
    FPerfil, FOriginal, FAnterior, FUrlAnterior, FSecreto: string;
    FInicioLocal: Boolean;
    procedure Preparar(const APerfil, AUsuario: string);
    procedure CambiarProveedor(Sender: TObject);
    procedure Guardar(Sender: TObject);
  end;

function Interpretar(const Contenido: string): TJSONObject;
var
  Valor: TJSONValue;
begin
  Result := nil;
  if Contenido <> '' then
  begin
    Valor := TJSONObject.ParseJSONValue(Contenido);
    if not (Valor is TJSONObject) then
    begin
      Valor.Free;
      raise EConvertError.Create('Perfil de IA no válido.');
    end;
    Result := TJSONObject(Valor);
  end;
end;

function Leer(const APerfil: string): TJSONObject;
begin
  Result := Interpretar(LeerPerfilIA(APerfil));
end;

function ModoIAActivo(const APerfil: string): Boolean;
var
  Perfil: TJSONObject;
begin
  Perfil := Leer(APerfil);
  try
    Result := not Assigned(Perfil) or Perfil.GetValue<Boolean>('activo');
  finally
    Perfil.Free;
  end;
end;

function AislarIA(const APerfil: string): Boolean;
var
  Perfil: TJSONObject;
begin
  Perfil := Leer(APerfil);
  try
    Result := not Assigned(Perfil) or Perfil.GetValue<Boolean>(
      'aislado', True);
  finally
    Perfil.Free;
  end;
end;

procedure TfrmAjustesIA.CambiarProveedor(Sender: TObject);
begin
  FClave.Clear;
  if FProveedor.ItemIndex = 1 then
  begin
    FModelo.Text := 'claude-sonnet-5-6';
    FDireccion.Text := 'https://api.anthropic.com/v1/messages';
  end
  else
  begin
    FModelo.Text := 'gpt-6.3-astra';
    FDireccion.Text := 'https://api.openai.com/v1/responses';
  end;
end;

procedure TfrmAjustesIA.Preparar(const APerfil, AUsuario: string);
var
  Perfil: TJSONObject;
  Aceptar, Cancelar: TcxButton;

  procedure Situar(C: TControl; X, Y, Ancho, Alto: Integer);
  begin
    C.Parent := Self;
    C.SetBounds(ScaleValue(X), ScaleValue(Y), ScaleValue(Ancho),
      ScaleValue(Alto));
  end;

  procedure Rotulo(const Texto: string; X, Y, Ancho, Alto: Integer);
  var
    L: TcxLabel;
  begin
    L := TcxLabel.Create(Self);
    L.AutoSize := False;
    L.Transparent := True;
    L.Properties.WordWrap := True;
    L.Caption := Texto;
    Situar(L, X, Y, Ancho, Alto);
  end;

begin
  FPerfil := APerfil;
  FOriginal := LeerPerfilIA(APerfil);
  Caption := 'Asistente IA · ' + AUsuario + ' · perfil ' +
    LowerCase(Copy(APerfil, 13, 8));
  BorderStyle := bsDialog;
  Position := poScreenCenter;
  ClientWidth := ScaleValue(584);
  ClientHeight := ScaleValue(454);
  FActivo := TcxCheckBox.Create(Self);
  FActivo.Name := 'iaActivo';
  FActivo.Caption := 'Activar modo IA y abrir el chat en segundo plano';
  FActivo.Checked := True;
  Situar(FActivo, 16, 12, 550, 28);
  Rotulo('Proveedor', 16, 60, 130, 26);
  FProveedor := TcxComboBox.Create(Self);
  FProveedor.Name := 'iaProveedor';
  FProveedor.Properties.DropDownListStyle := lsFixedList;
  FProveedor.Properties.Items.Add('OpenAI');
  FProveedor.Properties.Items.Add('Claude');
  Situar(FProveedor, 152, 56, 410, 28);
  Rotulo('Modelo', 16, 100, 130, 26);
  FModelo := TcxTextEdit.Create(Self);
  FModelo.Name := 'iaModelo';
  FModelo.Properties.MaxLength := 128;
  Situar(FModelo, 152, 96, 410, 28);
  Rotulo('Dirección web', 16, 140, 130, 26);
  FDireccion := TcxTextEdit.Create(Self);
  FDireccion.Name := 'iaDireccion';
  FDireccion.Properties.MaxLength := 400;
  Situar(FDireccion, 152, 136, 410, 28);
  Rotulo('Clave API', 16, 180, 130, 26);
  FClave := TcxTextEdit.Create(Self);
  FClave.Name := 'iaClave';
  FClave.Properties.EchoMode := eemPassword;
  FClave.Properties.MaxLength := 600;
  Situar(FClave, 152, 176, 410, 28);
  FBorrar := TcxCheckBox.Create(Self);
  FBorrar.Name := 'iaBorrar';
  FBorrar.Caption := 'Borrar la clave guardada';
  Situar(FBorrar, 150, 210, 408, 26);
  FAislado := TcxCheckBox.Create(Self);
  FAislado.Name := 'iaAislado';
  FAislado.Caption := 'Usar una segunda instancia en un escritorio ' +
    'separado (recomendado)';
  FAislado.Checked := True;
  Situar(FAislado, 16, 280, 558, 30);
  FProveedor.ItemIndex := 0;
  CambiarProveedor(nil);
  Perfil := Interpretar(FOriginal);
  try
    if Assigned(Perfil) then
    begin
      FActivo.Checked := Perfil.GetValue<Boolean>('activo');
      FAislado.Checked := Perfil.GetValue<Boolean>('aislado', True);
      FAnterior := Perfil.GetValue<string>('proveedor');
      FProveedor.ItemIndex := FProveedor.Properties.Items.IndexOf(FAnterior);
      FModelo.Text := Perfil.GetValue<string>('modelo');
      FUrlAnterior := Perfil.GetValue<string>('url');
      {$IFDEF VIRACASH_BUILD_QA}
      if not Assigned(Perfil.GetValue('modeloElegido')) and
        (FAnterior = 'OpenAI') and (FModelo.Text = 'gpt-6.2-sol') and
        (FUrlAnterior = 'https://api.openai.com/v1/responses') then
        FModelo.Text := 'gpt-6.3-astra';
      {$ENDIF}
      FDireccion.Text := FUrlAnterior;
      FSecreto := Perfil.GetValue<string>('clave');
      FInicioLocal := not Perfil.GetValue<Boolean>('activarAlAbrir', True);
    end;
  finally
    Perfil.Free;
  end;
  FProveedor.Properties.OnChange := CambiarProveedor;
  FBorrar.Enabled := FSecreto <> '';
  if FBorrar.Enabled then
    Rotulo('Clave guardada. Déjala en blanco para conservarla si ' +
      'mantienes el proveedor y la dirección.', 16, 240, 546, 50)
  else
    Rotulo('Sin clave guardada. Puedes utilizar los comandos locales.',
      16, 240, 546, 50);
  Rotulo('Guardar reinicia el chat y borra la conversación. Con una ' +
    'clave, el proveedor se activa por defecto y recibe tus preguntas ' +
    'y los resultados autorizados. Puedes desmarcarlo en el chat.',
    16, 318, 548, 72);
  Aceptar := TcxButton.Create(Self);
  Aceptar.Caption := 'Guardar';
  Aceptar.OnClick := Guardar;
  Situar(Aceptar, 312, 405, 120, 32);
  Cancelar := TcxButton.Create(Self);
  Cancelar.Caption := 'Cancelar';
  Cancelar.Cancel := True;
  Cancelar.ModalResult := mrCancel;
  Situar(Cancelar, 442, 405, 120, 32);
end;

procedure TfrmAjustesIA.Guardar(Sender: TObject);
var
  Url, Clave, Modelo, Contenido: string;
  Perfil: TJSONObject;
  Cambio: Boolean;
begin
  Url := Trim(FDireccion.Text);
  Modelo := Trim(FModelo.Text);
  Clave := Trim(FClave.Text);
  Cambio := (Url <> FUrlAnterior) or (FProveedor.Text <> FAnterior);
  if not TRegEx.IsMatch(Url,
    '^https://[a-zA-Z0-9.-]+(:[0-9]{1,5})?/[a-zA-Z0-9._~/-]+$') then
    ShowMessage_fza('Indica la dirección HTTPS completa de la API, ' +
      'sin credenciales ni parámetros.')
  else if not TRegEx.IsMatch(Modelo, '^[a-zA-Z0-9_./:-]+$') then
    ShowMessage_fza('Indica el identificador de modelo de la API.')
  else if (Clave <> '') and (FBorrar.Checked or
    not TRegEx.IsMatch(Clave, '^[!-~]+$')) then
    ShowMessage_fza('Revisa la clave API y la opción de borrado.')
  else if Cambio and (FSecreto <> '') and (Clave = '') and
    not FBorrar.Checked then
    ShowMessage_fza('Has cambiado el destino. Introduce otra clave ' +
      'o marca la opción de borrar la anterior.')
  else
  begin
    if (Clave = '') and not FBorrar.Checked and not Cambio then
      Clave := FSecreto;
    Perfil := TJSONObject.Create;
    try
      Perfil.AddPair('activo', TJSONBool.Create(FActivo.Checked));
      Perfil.AddPair('aislado', TJSONBool.Create(FAislado.Checked));
      Perfil.AddPair('proveedor', FProveedor.Text);
      Perfil.AddPair('modelo', Modelo);
      Perfil.AddPair('modeloElegido', TJSONTrue.Create);
      Perfil.AddPair('url', Url);
      Perfil.AddPair('clave', Clave);
      if FInicioLocal and not Cambio and (Clave <> '') then
        Perfil.AddPair('activarAlAbrir', TJSONFalse.Create);
      Contenido := Perfil.ToJSON;
      GuardarPerfilIA(FPerfil, FOriginal, Contenido);
      ModalResult := mrOk;
    finally
      Perfil.Free;
    end;
  end;
end;

function EditarAjustesIA(AOwner: TComponent;
  const APerfil, AUsuario: string): Boolean;
var
  Ventana: TfrmAjustesIA;
begin
  Ventana := TfrmAjustesIA.Create(AOwner);
  try
    Ventana.Preparar(APerfil, AUsuario);
    Result := Ventana.ShowModal = mrOk;
  finally
    Ventana.Free;
  end;
end;

end.
