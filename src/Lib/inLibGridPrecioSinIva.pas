{******************************************************************************}
{                                                                              }
{  Módulo:       inLibGridPrecioSinIva                                         }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       24/12/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Columna «PVP S/IVA» de las líneas de venta. Con una tarifa de impuestos   }
{    incluidos, el precio que se escribe en ella pasa al precio con IVA.       }
{******************************************************************************}
unit inLibGridPrecioSinIva;

interface

uses
  cxGridDBTableView;

// ASufijo es el de los campos de la línea: 'PRELIN', 'ALBLIN', 'PEDLIN'.
procedure VincularPrecioSinIvaGrid(AColumna: TcxGridDBColumn;
  const ASufijo: string);

implementation

uses
  cxGridTableView, System.Classes, Data.DB, cxEdit, inLibVentasImpuestos;

type
  TPrecioSinIvaGrid = class(TComponent)
  private
    FColumna: TcxGridDBColumn;
    FSufijo: string;
    procedure PrecioEditado(Sender: TObject);
  end;

procedure TPrecioSinIvaGrid.PrecioEditado(Sender: TObject);
var
  oLinea: TDataSet;
begin
  oLinea := TcxGridDBTableView(
    FColumna.GridView).DataController.DataSet;
  // El editor de la celda llega sin Parent mientras se cierra.
  if Assigned(oLinea) and (Sender is TcxCustomEdit) and
     Assigned(TcxCustomEdit(Sender).Parent) then
  begin
    TcxCustomEdit(Sender).PostEditValue;
    AplicarPrecioSinIvaTecleado(oLinea, FSufijo);
  end;
end;

procedure VincularPrecioSinIvaGrid(AColumna: TcxGridDBColumn;
  const ASufijo: string);
var
  oVinculo: TPrecioSinIvaGrid;
begin
  oVinculo := TPrecioSinIvaGrid.Create(AColumna);
  oVinculo.FColumna := AColumna;
  oVinculo.FSufijo := ASufijo;
  AColumna.Properties.OnEditValueChanged := oVinculo.PrecioEditado;
end;

end.
