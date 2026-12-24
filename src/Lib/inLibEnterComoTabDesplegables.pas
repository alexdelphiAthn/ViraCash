{******************************************************************************}
{                                                                              }
{  Modulo:       inLibEnterComoTabDesplegables                                 }
{    Tipo:       Libreria                                                      }
{ Version:       1.0.0                                                         }
{   Fecha:       27/09/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripcion:                                                                }
{    Deteccion de un desplegable DevExpress abierto (combo, lookup, fecha...)  }
{    para que las conversiones propias de Enter en Tab (p. ej. la de           }
{    TfrmMtoGen en pantallas embebidas) no se coman el Enter con el que la     }
{    lista elige su valor.                                                     }
{******************************************************************************}
unit inLibEnterComoTabDesplegables;

interface

uses
  Vcl.Controls;

// True si AControl (o el editor que lo contiene, como el control interno
// de un combo, un editor de cxGrid o su ventana emergente) está desplegado.
function EsDesplegableAbierto(AControl: TWinControl): Boolean;

implementation

uses
  cxContainer, cxDropDownEdit;

function EsDesplegableAbierto(AControl: TWinControl): Boolean;
var
  Control: TWinControl;
begin
  Result := False;
  Control := AControl;
  while (not Result) and (Control <> nil) do
  begin
    // El calendario, la calculadora y el filtro de una columna reciben el
    // foco en una ventana independiente. Su editor no aparece en la cadena
    // de Parent.
    if Control is TcxCustomPopupWindow then
      Result := TcxCustomPopupWindow(Control).IsVisible
    else if Control is TcxCustomDropDownEdit then
      Result := TcxCustomDropDownEdit(Control).DroppedDown;
    Control := Control.Parent;
  end;
end;

end.
