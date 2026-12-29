{******************************************************************************}
{                                                                              }
{  Módulo:       inLibBalanceSinTallasExcel                                    }
{    Tipo:       Librería                                                      }
{ Versión:       1.1.0                                                         }
{   Fecha:       29/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Fachada de exportación Excel para el balance de almacén sin tallas.       }
{******************************************************************************}
unit inLibBalanceSinTallasExcel;

interface

uses
  Data.DB, dxSpreadSheet, inLibFotos, inLibBalanceExcelComun,
  inLibUnidadesMedida, inLibBalanceCantidades;

procedure ExportarBalanceSinTallasExcel(ASheetControl: TdxSpreadSheet;
  const QDatos: TDataSet; AFotos: TFotosArticulos); overload;
// Con aviso de avance (fila procesada y total) para la ventana de espera
// y, opcional, el resumen de selecciones debajo del título.
procedure ExportarBalanceSinTallasExcel(ASheetControl: TdxSpreadSheet;
  const QDatos: TDataSet; AFotos: TFotosArticulos;
  const AProgreso: TProgresoBalanceExcel;
  const AResumen: TArray<string> = nil;
  const ADecimalesArticulo: TDecimalesArticulo = nil;
  const AUnidadArticulo: TUnidadArticuloBalance = nil;
  const ARotuloFila: TRotuloFilaBalance = nil); overload;

implementation

procedure ExportarBalanceSinTallasExcel(ASheetControl: TdxSpreadSheet;
  const QDatos: TDataSet; AFotos: TFotosArticulos);
begin
  ExportarBalanceExcel(ASheetControl, QDatos, AFotos, tbeSinTallas);
end;

procedure ExportarBalanceSinTallasExcel(ASheetControl: TdxSpreadSheet;
  const QDatos: TDataSet; AFotos: TFotosArticulos;
  const AProgreso: TProgresoBalanceExcel;
  const AResumen: TArray<string>;
  const ADecimalesArticulo: TDecimalesArticulo;
  const AUnidadArticulo: TUnidadArticuloBalance;
  const ARotuloFila: TRotuloFilaBalance);
begin
  ExportarBalanceExcel(ASheetControl, QDatos, AFotos, tbeSinTallas,
    AProgreso, AResumen, ADecimalesArticulo, AUnidadArticulo, ARotuloFila);
end;

end.
