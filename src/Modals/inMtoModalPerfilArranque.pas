{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoModalPerfilArranque                                      }
{    Tipo:       Modal                                                         }
{ Versión:       1.0.0                                                         }
{   Fecha:       28/11/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    FZ-ISSUE-1322. Elige el perfil de conexión: al arrancar, cuando hay     }
{    varios y ninguno decidido, o desde el login para fijar o quitar el     }
{    perfil predeterminado. Solo muestra y devuelve la elección.            }
{******************************************************************************}
unit inMtoModalPerfilArranque;

interface

uses
  System.Classes,
  System.SysUtils,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.StdCtrls,
  cxButtons,
  cxCheckBox,
  cxClasses,
  cxContainer,
  cxControls,
  cxEdit,
  cxGraphics,
  cxLabel,
  cxListBox,
  cxLocalization,
  cxLookAndFeelPainters,
  cxLookAndFeels,
  JvComponentBase,
  JvEnterTab,
  Vcl.Menus,
  inLibPerfilesArranque,
  inMtoFrmBase;

type
  TModoPerfilArranque = (mpaArranque, mpaPredeterminado);

  TResultadoPerfilArranque = record
    Aceptado: Boolean;
    Perfil: string;
    Recordar: Boolean;
    QuitarPredeterminado: Boolean;
  end;

  TfrmModalPerfilArranque = class(TfrmBase)
    lblIndicacion: TcxLabel;
    lstPerfiles: TcxListBox;
    chkRecordar: TcxCheckBox;
    btnQuitarPredeterminado: TcxButton;
    btnCancelar: TcxButton;
    btnAceptar: TcxButton;
    procedure btnAceptarClick(Sender: TObject);
    procedure btnCancelarClick(Sender: TObject);
    procedure btnQuitarPredeterminadoClick(Sender: TObject);
    procedure lstPerfilesDblClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
  private
    FPerfiles: TArray<TPerfilArranque>;
    FResultado: TResultadoPerfilArranque;
    procedure Preparar(
      AModo: TModoPerfilArranque;
      const APerfiles: TArray<TPerfilArranque>;
      const AEnUso, APredeterminado, AInstalacion: string);
  public
    // AInstalacion: perfil que usa este ejecutable si nadie elige (el
    // del instalador). Se marca en la lista y, a falta de predeterminado
    // y de perfil en uso, es el que queda seleccionado.
    class function Ejecutar(
      AOwner: TComponent;
      AModo: TModoPerfilArranque;
      const APerfiles: TArray<TPerfilArranque>;
      const AEnUso, APredeterminado, AInstalacion: string):
        TResultadoPerfilArranque;
  end;

// Selector del arranque. Devuelve False si el usuario no quiere abrir
// ViraCash; si elige, deja fijado el perfil de la sesión y, si marcó
// «Recordar», también el predeterminado.
function ElegirPerfilArranque(
  const ADirectorio, AEjecutable: string): Boolean;

implementation

{$R *.dfm}

uses
  Winapi.Windows,
  inLibConfiguracionIni,
  inLibMsgConfiguracion;

function ElegirPerfilArranque(
  const ADirectorio, AEjecutable: string): Boolean;
var
  rResultado: TResultadoPerfilArranque;
begin
  Result := True;
  if DebeElegirPerfilArranque(ADirectorio, AEjecutable) then
  begin
    rResultado := TfrmModalPerfilArranque.Ejecutar(
      nil,
      mpaArranque,
      ListarPerfilesArranque(ADirectorio),
      '',
      '',
      PerfilInstalacion(AEjecutable));
    Result := rResultado.Aceptado;
    if Result then
    begin
      FijarPerfilSesion(rResultado.Perfil);
      if rResultado.Recordar then
        GuardarPerfilPredeterminado(
          ADirectorio,
          AEjecutable,
          rResultado.Perfil);
    end;
  end;
end;

class function TfrmModalPerfilArranque.Ejecutar(
  AOwner: TComponent;
  AModo: TModoPerfilArranque;
  const APerfiles: TArray<TPerfilArranque>;
  const AEnUso, APredeterminado, AInstalacion: string):
    TResultadoPerfilArranque;
var
  oFormulario: TfrmModalPerfilArranque;
begin
  oFormulario := TfrmModalPerfilArranque.Create(AOwner);
  try
    oFormulario.Preparar(
      AModo, APerfiles, AEnUso, APredeterminado, AInstalacion);
    oFormulario.ShowModal;
    Result := oFormulario.FResultado;
  finally
    FreeAndNil(oFormulario);
  end;
end;

procedure TfrmModalPerfilArranque.Preparar(
  AModo: TModoPerfilArranque;
  const APerfiles: TArray<TPerfilArranque>;
  const AEnUso, APredeterminado, AInstalacion: string);
var
  i: Integer;
  sTexto: string;
begin
  FPerfiles := APerfiles;
  FResultado := Default(TResultadoPerfilArranque);
  if AModo = mpaArranque then
  begin
    Caption := STituloElegirPerfilArranque;
    lblIndicacion.Caption := SIndicacionElegirPerfilArranque;
    btnAceptar.Caption := SBotonAbrirPerfilArranque;
  end
  else
  begin
    Caption := STituloPerfilPredeterminado;
    lblIndicacion.Caption := SIndicacionPerfilPredeterminado;
    btnAceptar.Caption := SBotonUsarPerfilPredeterminado;
  end;
  chkRecordar.Visible := AModo = mpaArranque;
  btnQuitarPredeterminado.Visible :=
    (AModo = mpaPredeterminado) and (APredeterminado <> '');
  lstPerfiles.Items.BeginUpdate;
  try
    lstPerfiles.Items.Clear;
    for i := 0 to High(FPerfiles) do
    begin
      sTexto := DescribirPerfilArranque(FPerfiles[i]);
      if SameText(FPerfiles[i].Nombre, AEnUso) then
        sTexto := Format(SPerfilArranqueEnUso, [sTexto]);
      if SameText(FPerfiles[i].Nombre, APredeterminado) then
        sTexto := Format(SPerfilArranquePredeterminado, [sTexto])
      else if (APredeterminado = '') and
              SameText(FPerfiles[i].Nombre, AInstalacion) then
        sTexto := Format(SPerfilArranqueInstalacion, [sTexto]);
      lstPerfiles.Items.Add(sTexto);
    end;
  finally
    lstPerfiles.Items.EndUpdate;
  end;
  if lstPerfiles.Items.Count > 0 then
    lstPerfiles.ItemIndex := IndicePerfilPreferido(
      FPerfiles, [APredeterminado, AEnUso, AInstalacion]);
  btnAceptar.Enabled := lstPerfiles.Items.Count > 0;
  ActiveControl := lstPerfiles;
end;

procedure TfrmModalPerfilArranque.btnAceptarClick(Sender: TObject);
begin
  if btnAceptar.Enabled and
     (lstPerfiles.ItemIndex >= 0) and
     (lstPerfiles.ItemIndex <= High(FPerfiles)) then
  begin
    FResultado.Aceptado := True;
    FResultado.Perfil := FPerfiles[lstPerfiles.ItemIndex].Nombre;
    FResultado.Recordar := chkRecordar.Visible and chkRecordar.Checked;
    ModalResult := mrOk;
  end;
end;

procedure TfrmModalPerfilArranque.btnCancelarClick(Sender: TObject);
begin
  FResultado := Default(TResultadoPerfilArranque);
  ModalResult := mrCancel;
end;

procedure TfrmModalPerfilArranque.btnQuitarPredeterminadoClick(
  Sender: TObject);
begin
  FResultado := Default(TResultadoPerfilArranque);
  FResultado.QuitarPredeterminado := True;
  ModalResult := mrOk;
end;

procedure TfrmModalPerfilArranque.lstPerfilesDblClick(Sender: TObject);
begin
  btnAceptarClick(Sender);
end;

procedure TfrmModalPerfilArranque.FormKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  if Key = VK_F12 then
  begin
    Key := 0;
    btnAceptarClick(Sender);
  end;
end;

end.
