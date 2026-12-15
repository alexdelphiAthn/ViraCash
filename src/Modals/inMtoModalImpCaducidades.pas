{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoModalImpCaducidades                                      }
{    Tipo:       Formulario modal (impresión)                                  }
{ Versión:       1.0.0                                                         }
{   Fecha:       06/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Informe «Lotes y caducidades» (F-LOTEC-022): el stock por lote, serie o   }
{    temporada de la pantalla «Lotes y caducidades» con sus mismos filtros,    }
{    agrupado por almacén y ordenado por familia y caducidad. A4 horizontal.   }
{******************************************************************************}
unit inMtoModalImpCaducidades;

interface

uses
  dxSpreadSheet,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  inMtoModalGenImp, cxGraphics, cxLookAndFeels, cxLookAndFeelPainters,
  Vcl.Menus, frxDesgn, Data.DB,
  frxExportXLSX, frxClass, frxDBSet, frxExportBaseDialog, frxExportPDF,
  Vcl.StdCtrls, cxButtons, Vcl.ExtCtrls, cxControls, cxContainer, cxEdit,
  cxLabel, Vcl.ComCtrls, dxCore, cxStyles, dxSkinsForm, cxClasses,
  cxLocalization, JvComponentBase, JvEnterTab, System.Actions,
  Vcl.ActnList, frxSmartMemo, frLocalization, frLanguageSpanish,
  frxExportBaseImageSettingsDialog, frCoreClasses,
  inLibResumenSeleccionesInforme, UniDataLotesConsultas;

type
  TfrmPrintCaducidades = class(TfrmPrint)
    dsCaducidadesPrint: TDataSource;
    fxdsCaducidades: TfrxDBDataset;
  private
    FDatos: TdmLotesConsultas;
    FFiltros: TFiltrosLotes;
    FSelecciones: TArray<string>;
    FMostrarCaducidad: Boolean;
  protected
    procedure DoShow; override;
    procedure ConstruirExcelNativo(AControl: TdxSpreadSheet); override;
    procedure DescribirSelecciones(
      AResumen: TResumenSeleccionesInforme); override;
  public
    // ADatos: el data module de la pantalla (su conexión). ASelecciones:
    // pares «título», «valor» de los filtros aplicados, para el resumen.
    constructor CreateInforme(AOwner: TComponent;
      ADatos: TdmLotesConsultas; const AFiltros: TFiltrosLotes;
      const ASelecciones: TArray<string>; AMostrarCaducidad: Boolean);
    procedure preparar_consulta; override;
    procedure AfterReportLoaded; override;
  end;

implementation

uses
  inLibFormatoMonetario, inLibMsgComun, inLibMsgLotesConsultas,
  inLibInformeTabular, inLibInformeTabularExcel;

{$R *.dfm}

constructor TfrmPrintCaducidades.CreateInforme(AOwner: TComponent;
  ADatos: TdmLotesConsultas; const AFiltros: TFiltrosLotes;
  const ASelecciones: TArray<string>; AMostrarCaducidad: Boolean);
begin
  if not Assigned(ADatos) then
    raise EArgumentNilException.Create('ADatos');
  FDatos := ADatos;
  FFiltros := AFiltros;
  FSelecciones := ASelecciones;
  FMostrarCaducidad := AMostrarCaducidad;
  inherited Create(AOwner);
end;

procedure TfrmPrintCaducidades.AfterReportLoaded;

  procedure OcultarCaducidad(const ALote, ACaducidad, ADias: string);
  var
    oLote, oCaducidad, oDias: TfrxComponent;
  begin
    oLote := frxrprt1.FindObject(ALote);
    oCaducidad := frxrprt1.FindObject(ACaducidad);
    oDias := frxrprt1.FindObject(ADias);
    if (oLote is TfrxMemoView) and (oCaducidad is TfrxMemoView) and
       (oDias is TfrxMemoView) and (oLote.Parent = oDias.Parent) and
       (oLote.Parent = oCaducidad.Parent) and
       (oLote.Left + oLote.Width = oCaducidad.Left) and
       (oCaducidad.Left + oCaducidad.Width = oDias.Left) then
      oLote.Width := oDias.Left + oDias.Width - oLote.Left;
    if oCaducidad is TfrxMemoView then
      oCaducidad.Visible := False;
    if oDias is TfrxMemoView then
      oDias.Visible := False;
  end;

begin
  inherited;
  if not FMostrarCaducidad then
  begin
    OcultarCaducidad('MemoHLote', 'MemoHCaducidad', 'MemoHDias');
    OcultarCaducidad('MemoLote', 'MemoCaducidad', 'MemoDias');
  end;
end;

procedure TfrmPrintCaducidades.preparar_consulta;
begin
  inherited;
  dsCaducidadesPrint.DataSet := nil;
  dsCaducidadesPrint.DataSet := FDatos.AbrirInforme(FFiltros);
  fxdsCaducidades.UpdateBounds;
end;

procedure TfrmPrintCaducidades.DescribirSelecciones(
  AResumen: TResumenSeleccionesInforme);
var
  iSeleccion: Integer;
begin
  inherited;
  iSeleccion := 0;
  while iSeleccion + 1 <= High(FSelecciones) do
  begin
    AResumen.Anadir(FSelecciones[iSeleccion], FSelecciones[iSeleccion + 1]);
    Inc(iSeleccion, 2);
  end;
end;

procedure TfrmPrintCaducidades.DoShow;
begin
  inherited;
  btnExcel.OnClick := btnExcelNativoClick;
end;

procedure TfrmPrintCaducidades.ConstruirExcelNativo(
  AControl: TdxSpreadSheet);
var
  aColumnas: TColumnasInformeTabular;
  Selecciones: TArray<string>;
begin
  Selecciones := LineasResumenSelecciones;
  aColumnas := [
    ColumnaInforme('CODIGO_ALM_STK', STextoAlmacenComun, 1),
    ColumnaInforme('NOMBRE_ALM_ALM', STextoNombreAlmacenComun, 2),
    ColumnaInforme('DESCRIPCION_FAM', STextoFamiliaComun2, 2),
    ColumnaInforme('CODIGO_ART_SKU', STextoArticuloComun2, 1),
    ColumnaInforme('DESCRIPCION_ART', STextoDescripcionComun, 3),
    ColumnaInforme('CODIGO_UNIDAD_STK', STextoSkuComun, 1),
    ColumnaInforme('LOTE_STK', STextoLoteComun, 1)];
  if FMostrarCaducidad then
    aColumnas := aColumnas + [
      ColumnaInforme('FECHA_CADUCIDAD', STextoCaducidadComun, 1),
      ColumnaInforme('DIAS_PARA_CADUCAR', STextoDiasParaCaducarComun, 1, '%g')];
  aColumnas := aColumnas + [
    ColumnaInforme('CANTIDAD_STK', STextoCantidadComun, 1, '%g'),
    ColumnaInforme('VALOR_TOTAL_STK', SCaptionColLotesValor, 1,
      '%n', FORMATO_MONEDA_EURO)];
  ExportarInformeTabularExcel(AControl, dsCaducidadesPrint.DataSet,
    Caption, aColumnas, Selecciones);
  AnadirResumenInformeTabularExcel(AControl, dsCaducidadesPrint.DataSet,
    STextoTotalesPorAlmacenComun,
    [ColumnaInforme('CODIGO_ALM_STK', STextoAlmacenComun, 1),
     ColumnaInforme('NOMBRE_ALM_ALM', STextoNombreAlmacenComun, 2),
     ColumnaInforme('CANTIDAD_STK', STextoCantidadComun, 1, '%g'),
     ColumnaInforme('VALOR_TOTAL_STK', SCaptionColLotesValor, 1,
       '%n', FORMATO_MONEDA_EURO)],
    '', True, Selecciones);
end;

end.
