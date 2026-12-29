{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoModalImpDocsProveedor                                   }
{    Tipo:       Formulario (Modal)                                            }
{ Versión:       1.0.0                                                         }
{   Fecha:       20/06/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Modal de impresión del "Listado de documentos proveedor". Lista           }
{    cabeceras de pedidos, albaranes, facturas y devoluciones de compra,       }
{    con filtros de fechas, almacén destino, temporada, proveedor, tipo y      }
{    serie de documento. Se usa la temporada de la cabecera y, si falta, la   }
{    de los documentos de origen o de la sesión de compra.                     }
{******************************************************************************}
unit inMtoModalImpDocsProveedor;

interface

uses
  dxSpreadSheet,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  inMtoModalImpMultiFiltro, cxGraphics, cxLookAndFeels, cxLookAndFeelPainters,
  Vcl.Menus, frxDesgn, Data.DB, MemDS, DBAccess, Uni,
  frxExportXLSX, frxClass, frxDBSet, frxExportBaseDialog, frxExportPDF,
  Vcl.StdCtrls, cxButtons, Vcl.ExtCtrls, cxControls, cxContainer, cxEdit,
  cxTextEdit, cxMaskEdit, cxDropDownEdit, cxCalendar, cxLabel,
  cxCheckListBox, cxCheckBox, cxCustomListBox, cxClasses, dxSkinsForm,
  System.Actions, Vcl.ActnList, frxSmartMemo, frLocalization,
  frLanguageSpanish, frCoreClasses,
  frxExportBaseImageSettingsDialog, JvComponentBase, JvEnterTab,
  cxLocalization, inLibInformeDocumentosProveedorPersistenciaIntf,
  inLibInformeMultiFiltroPersistenciaIntf,
  inLibResumenSeleccionesInforme;

type
  TfrmPrintDocsProveedor = class(TfrmPrintMultiFiltro)
    fxdsDocsProveedor: TfrxDBDataset;
  private
    FInicializado: Boolean;
    FRepositorioDocumentos: IRepositorioInformeDocumentosProveedor;
    FResultadoDocumentos: IResultadoInformeDocumentosProveedor;
    FclbTipos: TcxCheckListBox;
    FclbSeries: TcxCheckListBox;
    FOrdenImporte: TcxCheckBox;
    procedure CrearControlesPropios;
    procedure CargarTiposDocumento;
    procedure CargarSeriesDocumento;
    function CSVTipos: string;
    function CSVSeries: string;
  protected
    procedure ConstruirExcelNativo(AControl: TdxSpreadSheet); override;
    function FiltrosUsados: TFiltrosReport; override;
    function EmpresaAlmacenes: string; override;
    procedure DescribirSelecciones(
      AResumen: TResumenSeleccionesInforme); override;
    function OrigenProveedores:
      TOrigenProveedoresInformeMultiFiltro; override;
    procedure InicializarFiltros; override;
  public
    procedure SeleccionarDocumentos(const ATipo, ASerie: string);
    procedure preparar_consulta; override;
    procedure AfterReportLoaded; override;
  end;

implementation

uses
  inLibInformeTabular, inLibInformeTabularExcel,
  UniDataDocsProveedor,
  UniDataInformeDocumentosProveedorRepositorio,
  inLibResumenSeleccionesVcl, inLibInformeDocumentosProveedorTotales,
  // FZ-ISSUE-609: los resourcestring solo se traducen desde inLibMsg*.
  inLibMsgCompras, inLibMsgOpcionesDocumento;

{$R *.dfm}

{ TfrmPrintDocsProveedor }

function TfrmPrintDocsProveedor.FiltrosUsados: TFiltrosReport;
begin
  Result := [frFechas, frAlmacenes, frProveedores, frTemporadas];
end;

function TfrmPrintDocsProveedor.OrigenProveedores:
  TOrigenProveedoresInformeMultiFiltro;
begin
  Result := opmfDocumentosProveedor;
end;

function TfrmPrintDocsProveedor.EmpresaAlmacenes: string;
begin
  Result := UbicacionSesion.Empresa;
end;

procedure TfrmPrintDocsProveedor.InicializarFiltros;
begin
  inherited;
  btnExcel.OnClick := btnExcelNativoClick;
  if not FInicializado then
  begin
    Caption := Format('%s (%s %s)', [Caption,
      SCaptionEmpresaOpcionesDocumento, EmpresaAlmacenes]);
    CrearControlesPropios;
    FInicializado := True;
  end;
end;

procedure TfrmPrintDocsProveedor.CrearControlesPropios;
begin
  FOrdenImporte := TcxCheckBox.Create(Self);
  FOrdenImporte.Parent := TabFechas;
  FOrdenImporte.SetBounds(196, 38, 410, 28);
  FOrdenImporte.Caption := SOrdenarImporteDocumentosProveedor;
  FclbTipos := CrearTabChecklist(STituloTiposDocumentoInformeProveedor);
  CargarTiposDocumento;
  FclbSeries := CrearTabChecklist(STituloSeriesDocumentoInformeProveedor);
  CargarSeriesDocumento;
end;

procedure TfrmPrintDocsProveedor.CargarTiposDocumento;

  procedure Agregar(const ACodigo, AEtiqueta: string);
  var
    oElemento: TcxCheckListBoxItem;
  begin
    oElemento := FclbTipos.Items.Add;
    oElemento.Text := ACodigo + ' - ' + AEtiqueta;
    oElemento.State := cbsUnchecked;
  end;

begin
  if FclbTipos <> nil then
  begin
    FclbTipos.Items.Clear;
    Agregar('PED', SCaptionPedidosInformeProveedor);
    Agregar('ALB', SCaptionAlbaranesInformeProveedor);
    Agregar('FAC', SCaptionFacturasInformeProveedor);
    Agregar('DEV', SCaptionDevolucionesInformeProveedor);
  end;
end;

procedure TfrmPrintDocsProveedor.CargarSeriesDocumento;
var
  aSeries: TArray<string>;
  oElemento: TcxCheckListBoxItem;
  sSerie: string;
begin
  if FclbSeries <> nil then
  begin
    FclbSeries.Items.Clear;
    aSeries := ListarSeriesDocumentosCompra(ConexionPrincipal,
      UbicacionSesion.Empresa);
    for sSerie in aSeries do
    begin
      oElemento := FclbSeries.Items.Add;
      oElemento.Text := sSerie;
      oElemento.State := cbsUnchecked;
    end;
  end;
end;

procedure TfrmPrintDocsProveedor.SeleccionarDocumentos(
  const ATipo, ASerie: string);

  procedure Marcar(ALista: TcxCheckListBox; const ACodigo: string;
    ATipoDocumento: Boolean);
  var
    I: Integer;
    Codigo: string;
  begin
    if ACodigo <> '' then
    begin
      for I := 0 to ALista.Items.Count - 1 do
      begin
        Codigo := ALista.Items[I].Text;
        if ATipoDocumento then
          Codigo := Copy(Codigo, 1, 3);
        if SameText(Codigo, ACodigo) then
          ALista.Items[I].State := cbsChecked;
      end;
      if not SameText(SeleccionadosCSV(ALista), ACodigo) then
        raise EArgumentException.Create('Comprueba el tipo o la serie ' +
          'en los documentos de proveedor.');
    end;
  end;

begin
  Marcar(FclbTipos, ATipo, True);
  Marcar(FclbSeries, ASerie, False);
end;

function TfrmPrintDocsProveedor.CSVSeries: string;
begin
  Result := SeleccionadosCSV(FclbSeries);
end;

function TfrmPrintDocsProveedor.CSVTipos: string;
begin
  Result := SeleccionadosCSV(FclbTipos);
end;

procedure TfrmPrintDocsProveedor.DescribirSelecciones(
  AResumen: TResumenSeleccionesInforme);
begin
  AResumen.Anadir(SCaptionEmpresaOpcionesDocumento, EmpresaAlmacenes);
  inherited;
  AnadirMarcados(
    AResumen, STituloTiposDocumentoInformeProveedor, FclbTipos);
  AnadirMarcados(
    AResumen, STituloSeriesDocumentoInformeProveedor, FclbSeries);
end;

procedure TfrmPrintDocsProveedor.preparar_consulta;
var
  criterios: TCriteriosInformeDocumentosProveedor;
begin
  inherited;
  criterios.Empresa := UbicacionSesion.Empresa;
  criterios.FechaDesde := FechaDesde;
  criterios.FechaHasta := FechaHasta;
  criterios.Almacenes := CSVAlmacenes;
  criterios.Proveedores := CSVProveedores;
  criterios.Temporadas := CSVTemporadas;
  criterios.Tipos := CSVTipos;
  criterios.Series := CSVSeries;
  criterios.OrdenImporte := Assigned(FOrdenImporte) and FOrdenImporte.Checked;
  if FRepositorioDocumentos = nil then
    FRepositorioDocumentos :=
      CrearRepositorioInformeDocumentosProveedorUniDAC(ConexionPrincipal);
  fxdsDocsProveedor.DataSet := nil;
  FResultadoDocumentos := FRepositorioDocumentos.Preparar(criterios);
  fxdsDocsProveedor.DataSet := FResultadoDocumentos.DataSet;
  fxdsDocsProveedor.UpdateBounds;
end;

procedure TfrmPrintDocsProveedor.AfterReportLoaded;
begin
  inherited;
  fxdsDocsProveedor.DataSet := FResultadoDocumentos.DataSet;
  frxrprt1.DataSets.Clear;
  frxrprt1.DataSets.Add(fxdsDocsProveedor);
  // FZ-ISSUE-247: el total general no suma pedido + albaran + factura de
  // la misma compra.
  AjustarTotalGeneralDocumentosProveedor(frxrprt1,
    fxdsDocsProveedor.UserName, STotalComprasNetasInformeProveedor);
end;

procedure TfrmPrintDocsProveedor.ConstruirExcelNativo(
  AControl: TdxSpreadSheet);
var
  Selecciones: TArray<string>;
  Cantidad: TColumnaInformeTabular;
begin
  Selecciones := LineasResumenSelecciones;
  Cantidad := ColumnaInforme('UNIDADES_DOC', STextoCantidadCompras,
    1, '%g', '', 'UNIDAD_MEDIDA_DOC', 'MASCARA_UNIDADES_DOC');
  ExportarInformeTabularExcel(AControl, FResultadoDocumentos.DataSet,
    Caption,
    [ColumnaInforme('TIPO_DOC_NOMBRE', STextoTipoDeDocumentoCompras, 1),
     ColumnaInforme('CODIGO_PRV', STextoProveedorCompras2, 1),
     ColumnaInforme('RAZON_SOCIAL_PRV', STextoNombreProveedorCompras, 1),
     ColumnaInforme('TIPO_DOC', STextoTipoCompras, 1),
     ColumnaInforme('DOCUMENTO_DOC', STextoDocumentoCompras2, 1),
     ColumnaInforme('FACTURA_ALBARAN_DOC', SNombreTipoFacturaInformeProveedor, 1),
     ColumnaInforme('FECHA_DOC', STextoFechaCompras2, 1),
     ColumnaInforme('REF_PROVEEDOR_DOC', STextoReferenciaProveedorCompras, 1),
     ColumnaInforme('CODIGO_ALM_DOC', STextoAlmacenCompras, 1),
     ColumnaInforme('TEMPORADA_DOC', STextoTemporadaCompras, 1),
     ColumnaInforme('CANTIDAD_DOC', SLineasDocumentosProveedor, 1, '%g'),
     Cantidad,
     ColumnaInforme('TOTAL_BASES_DOC', STextoBaseImponibleCompras, 1, '%n'),
     ColumnaInforme('TOTAL_IVA_DOC', STextoIvaCompras2, 1, '%n'),
     ColumnaInforme('TOTAL_RE_DOC', STextoRecargoCompras, 1, '%n'),
     ColumnaInforme('TOTAL_RETENCION_DOC', STextoRetencionIrpfCompras,
       1, '%n'),
     ColumnaInforme('TOTAL_LIQUIDO_DOC', STextoTotalLiquidoCompras2, 1, '%n')],
    Selecciones, False, True);
  AnadirResumenInformeTabularExcel(AControl, FResultadoDocumentos.DataSet,
    STextoTotalesPorTipoYProveedorCompras,
    [ColumnaInforme('TIPO_DOC_NOMBRE', STextoTipoDeDocumentoCompras, 1),
     ColumnaInforme('CODIGO_PRV', STextoProveedorCompras2, 1),
     ColumnaInforme('RAZON_SOCIAL_PRV', STextoNombreProveedorCompras, 1),
     ColumnaInforme('CANTIDAD_DOC', SLineasDocumentosProveedor, 1, '%g'),
     Cantidad,
     ColumnaInforme('TOTAL_BASES_DOC', STextoBaseImponibleCompras, 1, '%n'),
     ColumnaInforme('TOTAL_IVA_DOC', STextoIvaCompras2, 1, '%n'),
     ColumnaInforme('TOTAL_RE_DOC', STextoRecargoCompras, 1, '%n'),
     ColumnaInforme('TOTAL_RETENCION_DOC', STextoRetencionIrpfCompras,
       1, '%n'),
     ColumnaInforme('TOTAL_LIQUIDO_DOC', STextoTotalLiquidoCompras2, 1, '%n')],
    '', False, nil, True);
  AnadirResumenInformeTabularExcel(AControl, FResultadoDocumentos.DataSet,
    STextoComprasNetasCompras,
    [ColumnaInforme('TIPO_DOC_NOMBRE', STextoTipoDeDocumentoCompras, 1),
     ColumnaInforme('CODIGO_PRV', STextoProveedorCompras2, 1),
     ColumnaInforme('RAZON_SOCIAL_PRV', STextoNombreProveedorCompras, 1),
     ColumnaInforme('CANTIDAD_DOC', SLineasDocumentosProveedor, 1, '%g'),
     Cantidad,
     ColumnaInforme('TOTAL_BASES_DOC', STextoBaseImponibleCompras, 1, '%n'),
     ColumnaInforme('TOTAL_IVA_DOC', STextoIvaCompras2, 1, '%n'),
     ColumnaInforme('TOTAL_RE_DOC', STextoRecargoCompras, 1, '%n'),
     ColumnaInforme('TOTAL_RETENCION_DOC', STextoRetencionIrpfCompras,
       1, '%n'),
     ColumnaInforme('TOTAL_LIQUIDO_DOC', STextoTotalLiquidoCompras2, 1, '%n')],
    'COMPRA_NETA_DOC', True, nil, True);
end;

end.
