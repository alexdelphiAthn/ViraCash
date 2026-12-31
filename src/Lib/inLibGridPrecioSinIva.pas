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
  cxGridDBTableView, Data.DB, inLibArticulosResolverIntf;

// ASufijo es el de los campos de la línea: 'PRELIN', 'ALBLIN', 'PEDLIN'.
procedure VincularPreciosVentaGrid(ASinIva, AConIva: TcxGridDBColumn;
  const ASufijo: string; ACabecera: TDataSet;
  const AResolver: IArticulosResolver);

implementation

uses
  cxGridTableView, System.Classes, cxEdit, inLibVentasImpuestos;

type
  TPrecioVentaGrid = class(TComponent)
  private
    FColumna: TcxGridDBColumn;
    FSufijo: string;
    FConIva: Boolean;
    FCabecera: TDataSet;
    FResolver: IArticulosResolver;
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
    RestaurarSalidaTarifaVenta(oLinea, FCabecera, FSufijo, FResolver,
      FConIva);
  end;
end;

procedure VincularPreciosVentaGrid(ASinIva, AConIva: TcxGridDBColumn;
  const ASufijo: string; ACabecera: TDataSet;
  const AResolver: IArticulosResolver);

  procedure Vincular(AColumna: TcxGridDBColumn; AIncluido: Boolean);
  var
    Vinculo: TPrecioVentaGrid;
  begin
    Vinculo := TPrecioVentaGrid.Create(AColumna);
    Vinculo.FColumna := AColumna;
    Vinculo.FSufijo := ASufijo;
    Vinculo.FConIva := AIncluido;
    Vinculo.FCabecera := ACabecera;
    Vinculo.FResolver := AResolver;
    AColumna.Properties.OnEditValueChanged := Vinculo.PrecioEditado;
  end;

begin
  Vincular(ASinIva, False);
  Vincular(AConIva, True);
end;

end.
