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
{    También los botones «…» que se atienden al soltar aunque el editor haya   }
{    perdido la pulsación por el camino (FZ-ISSUE-2275 y 2524).                }
{******************************************************************************}
unit inLibDesplegableRaton;

interface

uses
  System.Classes, Vcl.Controls,
  cxContainer, cxEdit, cxButtonEdit, cxDBEdit, cxDropDownEdit;

type
  TPulsacionBoton = record
    Boton: Integer;
    Izquierdo: Boolean;
    Atendida: Boolean;
    // Se pulsó en ese botón y nadie lo ha atendido todavía.
    function Pendiente(ABoton: Integer): Boolean;
  end;

  TBotonRatonEditProperties = class(TcxButtonEditProperties)
  public
    class function GetContainerClass: TcxContainerClass; override;
  end;

  // Para las columnas de una rejilla: PropertiesClass de la columna.
  TBotonRatonEdit = class(TcxButtonEdit)
  private
    FPulsacion: TPulsacionBoton;
  protected
    procedure DoButtonClick(AButtonVisibleIndex: Integer); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
  public
    class function GetPropertiesClass: TcxCustomEditPropertiesClass; override;
  end;

  // Para las fichas.
  TBotonRatonDBEdit = class(TcxDBButtonEdit)
  private
    FPulsacion: TPulsacionBoton;
  protected
    procedure DoButtonClick(AButtonVisibleIndex: Integer); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
  end;

// Si al soltar la flecha la lista no se ha abierto, la abre. Respeta los
// eventos que ya tuviera el editor. Llamar una vez, tras prepararlo.
procedure AsegurarAperturaConRaton(AEditor: TcxCustomDropDownEdit);

implementation

uses
  Winapi.Windows, System.Types, Vcl.ExtCtrls;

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

{ TPulsacionBoton }

function TPulsacionBoton.Pendiente(ABoton: Integer): Boolean;
begin
  Result := Izquierdo and not Atendida and (ABoton >= 0) and
    (ABoton = Boton);
end;

{ TBotonRatonEditProperties }

class function TBotonRatonEditProperties.GetContainerClass:
  TcxContainerClass;
begin
  Result := TBotonRatonEdit;
end;

{ TBotonRatonEdit }

class function TBotonRatonEdit.GetPropertiesClass:
  TcxCustomEditPropertiesClass;
begin
  Result := TBotonRatonEditProperties;
end;

procedure TBotonRatonEdit.DoButtonClick(AButtonVisibleIndex: Integer);
begin
  FPulsacion.Atendida := True;
  inherited;
end;

procedure TBotonRatonEdit.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  FPulsacion.Boton := ButtonVisibleIndexAt(Point(X, Y));
  FPulsacion.Izquierdo := Button = mbLeft;
  FPulsacion.Atendida := False;
  inherited;
end;

procedure TBotonRatonEdit.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
var
  iBoton: Integer;
begin
  inherited;
  iBoton := ButtonVisibleIndexAt(Point(X, Y));
  if (Button = mbLeft) and FPulsacion.Pendiente(iBoton) and Enabled and
     ActiveProperties.Buttons[
       ViewInfo.ButtonsInfo[iBoton].ButtonIndex].Enabled then
    DoButtonClick(iBoton);
  FPulsacion.Izquierdo := False;
end;

{ TBotonRatonDBEdit }

procedure TBotonRatonDBEdit.DoButtonClick(AButtonVisibleIndex: Integer);
begin
  FPulsacion.Atendida := True;
  inherited;
end;

procedure TBotonRatonDBEdit.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  FPulsacion.Boton := ButtonVisibleIndexAt(Point(X, Y));
  FPulsacion.Izquierdo := Button = mbLeft;
  FPulsacion.Atendida := False;
  inherited;
end;

procedure TBotonRatonDBEdit.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
var
  iBoton: Integer;
begin
  inherited;
  iBoton := ButtonVisibleIndexAt(Point(X, Y));
  if (Button = mbLeft) and FPulsacion.Pendiente(iBoton) and Enabled and
     ActiveProperties.Buttons[
       ViewInfo.ButtonsInfo[iBoton].ButtonIndex].Enabled then
    DoButtonClick(iBoton);
  FPulsacion.Izquierdo := False;
end;

end.
