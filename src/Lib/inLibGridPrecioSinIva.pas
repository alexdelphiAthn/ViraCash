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
{    Traslada el precio tecleado en la rejilla al precio que usa la tarifa.   }
{******************************************************************************}
unit inLibGridPrecioSinIva;

interface

uses
  cxGridDBTableView;

// ASufijo es el de los campos de la línea: 'PRELIN', 'ALBLIN', 'PEDLIN'.
procedure VincularPrecioSinIvaGrid(AColumna: TcxGridDBColumn;
  const ASufijo: string);
procedure VincularPrecioConIvaGrid(AColumna: TcxGridDBColumn;
  const ASufijo: string);

implementation

uses
  cxGridTableView, System.Classes, Data.DB, cxEdit, inLibVentasImpuestos;

type
  TPrecioVentaGrid = class(TComponent)
  private
    FColumna: TcxGridDBColumn;
    FSufijo: string;
    FConIva: Boolean;
    procedure PrecioEditado(Sender: TObject);
  end;

procedure TPrecioVentaGrid.PrecioEditado(Sender: TObject);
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
    if FConIva then
      AplicarPrecioConIvaTecleado(oLinea, FSufijo)
    else
      AplicarPrecioSinIvaTecleado(oLinea, FSufijo);
  end;
end;

procedure VincularPrecioGrid(AColumna: TcxGridDBColumn;
  const ASufijo: string; AConIva: Boolean);
var
  oVinculo: TPrecioVentaGrid;
begin
  oVinculo := TPrecioVentaGrid.Create(AColumna);
  oVinculo.FColumna := AColumna;
  oVinculo.FSufijo := ASufijo;
  oVinculo.FConIva := AConIva;
  AColumna.Properties.OnEditValueChanged := oVinculo.PrecioEditado;
end;

procedure VincularPrecioSinIvaGrid(AColumna: TcxGridDBColumn;
  const ASufijo: string);
begin
  VincularPrecioGrid(AColumna, ASufijo, False);
end;

procedure VincularPrecioConIvaGrid(AColumna: TcxGridDBColumn;
  const ASufijo: string);
begin
  VincularPrecioGrid(AColumna, ASufijo, True);
end;

end.
