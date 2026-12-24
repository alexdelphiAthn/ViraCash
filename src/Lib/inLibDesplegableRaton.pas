{******************************************************************************}
{                                                                              }
{  Modulo:       inLibDesplegableRaton                                         }
{    Tipo:       Libreria                                                      }
{ Version:       1.0.0                                                         }
{   Fecha:       24/12/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripcion:                                                                }
{    Apertura con el ratón de los desplegables DevExpress. La lista se pide    }
{    con un mensaje en cola y un clic rápido en la flecha puede descartarlo:   }
{    el campo queda azul y la lista no sale (FZ-ISSUE-1645, 2286 y 2351).      }
{******************************************************************************}
unit inLibDesplegableRaton;

interface

uses
  cxDropDownEdit;

// Si al soltar la flecha la lista no se ha abierto, la abre. Respeta los
// eventos que ya tuviera el editor. Llamar una vez, tras prepararlo.
procedure AsegurarAperturaConRaton(AEditor: TcxCustomDropDownEdit);

implementation

uses
  Winapi.Windows, System.Classes, System.Types, Vcl.Controls, Vcl.ExtCtrls;

const
  // El clic que cierra la lista llega al editor justo después del cierre.
  MARGEN_CIERRE_MS = 100;
  ESPERA_APERTURA_MS = 30;

type
  TDesplegableAcceso = class(TcxCustomDropDownEdit);

  // Propiedad del editor: se libera con él.
  TAperturaConRaton = class(TComponent)
  private
    FEditor: TDesplegableAcceso;
    FEspera: TTimer;
    FFlechaPulsada: Boolean;
    FCierre: UInt64;
    FAlAbrir: TNotifyEvent;
    FAlCerrar: TNotifyEvent;
    FAlPulsar: TMouseEvent;
    FAlSoltar: TMouseEvent;
    function EnFlecha(X, Y: Integer): Boolean;
    procedure Abierta(Sender: TObject);
    procedure Cerrada(Sender: TObject);
    procedure Pulsar(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure Revisar(Sender: TObject);
    procedure Soltar(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
  public
    constructor Crear(AEditor: TcxCustomDropDownEdit);
  end;

constructor TAperturaConRaton.Crear(AEditor: TcxCustomDropDownEdit);
begin
  inherited Create(AEditor);
  FEditor := TDesplegableAcceso(AEditor);
  FEspera := TTimer.Create(Self);
  FEspera.Enabled := False;
  FEspera.Interval := ESPERA_APERTURA_MS;
  FEspera.OnTimer := Revisar;
  FAlAbrir := FEditor.Properties.OnPopup;
  FEditor.Properties.OnPopup := Abierta;
  FAlCerrar := FEditor.Properties.OnCloseUp;
  FEditor.Properties.OnCloseUp := Cerrada;
  FAlPulsar := FEditor.OnMouseDown;
  FEditor.OnMouseDown := Pulsar;
  FAlSoltar := FEditor.OnMouseUp;
  FEditor.OnMouseUp := Soltar;
end;

function TAperturaConRaton.EnFlecha(X, Y: Integer): Boolean;
begin
  Result := FEditor.Enabled and not FEditor.ActiveProperties.ReadOnly and
    (Length(FEditor.ViewInfo.ButtonsInfo) > 0) and
    FEditor.ActiveProperties.Buttons[0].Enabled and
    FEditor.ViewInfo.ButtonsInfo[0].VisibleBounds.Contains(Point(X, Y));
end;

procedure TAperturaConRaton.Abierta(Sender: TObject);
begin
  FEspera.Enabled := False;
  if Assigned(FAlAbrir) then
    FAlAbrir(Sender);
end;

procedure TAperturaConRaton.Cerrada(Sender: TObject);
begin
  FCierre := GetTickCount64;
  if Assigned(FAlCerrar) then
    FAlCerrar(Sender);
end;

procedure TAperturaConRaton.Pulsar(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Assigned(FAlPulsar) then
    FAlPulsar(Sender, Button, Shift, X, Y);
  FEspera.Enabled := False;
  FFlechaPulsada := (Button = mbLeft) and not FEditor.DroppedDown and
    not FEditor.IsHotAndPopup and EnFlecha(X, Y) and
    (GetTickCount64 - FCierre > MARGEN_CIERRE_MS);
end;

procedure TAperturaConRaton.Soltar(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Assigned(FAlSoltar) then
    FAlSoltar(Sender, Button, Shift, X, Y);
  if Button = mbLeft then
  begin
    // La apertura propia aún puede estar en cola: se mira un poco después.
    FEspera.Enabled := FFlechaPulsada and not FEditor.DroppedDown and
      EnFlecha(X, Y);
    FFlechaPulsada := False;
  end;
end;

procedure TAperturaConRaton.Revisar(Sender: TObject);
begin
  FEspera.Enabled := False;
  if FEditor.Showing and FEditor.Enabled and FEditor.Focused and
     not FEditor.ActiveProperties.ReadOnly and not FEditor.DroppedDown then
    FEditor.DroppedDown := True;
end;

procedure AsegurarAperturaConRaton(AEditor: TcxCustomDropDownEdit);
begin
  TAperturaConRaton.Crear(AEditor);
end;

end.
