{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoModalImpRecFac                                           }
{    Tipo:       Formulario (Modal)                                            }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Modal de impresion de recibos de facturas.                                }
{    Soporta seleccion por factura actual o por rango de fechas.               }
{******************************************************************************}
unit inMtoModalImpRecFac;

interface

uses
  dxSpreadSheet,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, inMtoModalGenImp, cxGraphics,
  cxLookAndFeels, cxLookAndFeelPainters, Vcl.Menus, frxDesgn, Data.DB, MemDS,
  DBAccess, Uni, frxExportXLSX, frxClass, frxExportBaseDialog, frxExportPDF,
  Vcl.StdCtrls, cxButtons, Vcl.ExtCtrls, cxControls, cxContainer, cxEdit,
  Vcl.ComCtrls, dxCore, cxDateUtils, cxMaskEdit, cxDropDownEdit, cxCalendar,
  cxRadioGroup, cxGroupBox, cxTextEdit, cxLabel, UniDataFacturas,
  cxStyles, dxSkinsForm, cxClasses, cxLocalization, JvComponentBase, JvEnterTab,
  System.Actions, Vcl.ActnList, frxSmartMemo, frLocalization, frLanguageSpanish,
  frxExportBaseImageSettingsDialog, frCoreClasses,
  inLibInformeRecibosFacturaPersistenciaIntf, frxDBSet,
  System.Generics.Collections, inLibResumenSeleccionesInforme;

type
  TfrmPrintRecFac = class(TfrmPrint)
    lblcxlbl1: TcxLabel;
    edtSerie: TcxTextEdit;
    edtNroFac: TcxTextEdit;
    cxrdgrp1: TcxRadioGroup;
    rbActual: TcxRadioButton;
    rbRangoFechas: TcxRadioButton;
    edtPlazoRecFac: TcxTextEdit;
    procedure rbActualClick(Sender: TObject);
    procedure rbRangoFechasClick(Sender: TObject);
  private
    FPreparadorInforme: IPreparadorInformeRecibosFactura;
    FCriteriosConsultados: TCriteriosInformeRecibosFactura;
    FEsEfectosVenta: Boolean;
    FEfectos: string;
    FConsultaPagos: TUniQuery;
    FDatasetPagos: TfrxDBDataset;
    // Rótulos que cambian en el recibo de compra, por nombre de objeto.
    FRotulosCompra: TDictionary<string, string>;
    function RotuloCompra(const ATexto: string): string;
    procedure ApuntarRotuloCompra(AMemo: TfrxMemoView);
    procedure PonerRotulosCompra;
  protected
    procedure DoShow; override;
    procedure ConstruirExcelNativo(AControl: TdxSpreadSheet); override;
    procedure PrepararDatosEdicion; override;
    procedure DescribirSelecciones(
      AResumen: TResumenSeleccionesInforme); override;
  public
    procedure preparar_consulta; override;
    procedure AfterReportLoaded; override;
    procedure InformeTraducido; override;
    // FZ-ISSUE-102.14: recibos de efectos de cobro de venta mayor.
    // AEfectos = CSV de NUMERO_EFV seleccionados (opción «actual»).
    procedure PrepararEfectosVenta(const AEfectos: string);
    procedure AjustarReciboCompra;
    procedure PrepararEfectosCompra(AConexion: TUniConnection;
      const AEfectos: string);
    { Private declarations }
  public
    dmFac: TdmFacturas;
    destructor Destroy; override;
    { Public declarations }
  end;

implementation

uses
  inLibInformeTabular, inLibInformeTabularExcel,
  UniDataInformeRecibosFacturaRepositorio, inLibMsgFacturas,
  inLibMsgPresupuestos,
  inLibInformeDocumento, inLibTraduccionesInforme;

{$R *.dfm}

{ TfrmPrintRecFac }

destructor TfrmPrintRecFac.Destroy;
begin
  FreeAndNil(FRotulosCompra);
  inherited;
end;

// El diseño es el del recibo de venta: quien firma es el que paga. En el de
// compra firma el que cobra.
function TfrmPrintRecFac.RotuloCompra(const ATexto: string): string;
begin
  Result := '';
  if Pos('DOMICILIO Y NOMBRE', ATexto) > 0 then
    Result := STextoBeneficiarioDelPagoFacturas
  else if Pos('CONFORME, EL LIBRADO', ATexto) > 0 then
    Result := STextoRecibiElBeneficiarioFacturas
  // FZ-ISSUE-749: sin cuenta no hay «<IBAN>» que mostrar.
  else if Pos('<IBAN>', ATexto) > 0 then
    Result := Format(
      '[IIF(<Recibos."IBAN_CLI_REC"> <> '''', %s, '''')]',
      [QuotedStr(SRotuloPagaderoEnReciboCompra)]);
end;

// Al cambiar de formato, un objeto con el mismo nombre puede ser otro.
procedure TfrmPrintRecFac.ApuntarRotuloCompra(AMemo: TfrxMemoView);
var
  sActual: string;
  sRotulo: string;
begin
  sActual := Trim(string(AMemo.Text));
  sRotulo := RotuloCompra(sActual);
  if sRotulo <> '' then
    FRotulosCompra.AddOrSetValue(AMemo.Name, sRotulo)
  else if FRotulosCompra.TryGetValue(AMemo.Name, sRotulo) and
     (sActual <> sRotulo) then
    FRotulosCompra.Remove(AMemo.Name);
end;

procedure TfrmPrintRecFac.PonerRotulosCompra;
var
  oMemo: TfrxMemoView;
  oObjeto: TfrxComponent;
  oRotulo: TPair<string, string>;
begin
  for oRotulo in FRotulosCompra do
  begin
    oObjeto := frxrprt1.FindObject(oRotulo.Key);
    if oObjeto is TfrxMemoView then
    begin
      oMemo := TfrxMemoView(oObjeto);
      oMemo.Text := oRotulo.Value;
      AjustarFuenteTextoInforme(oMemo);
      // En otros idiomas la firma puede no caber en su hueco.
      if Pos('[', oRotulo.Value) = 0 then
        while (Abs(oMemo.Font.Height) > 9) and
              (oMemo.CalcWidth > oMemo.Width) do
          oMemo.Font.Height := -(Abs(oMemo.Font.Height) - 1);
    end;
  end;
end;

// FZ-ISSUE-2581: la traducción del diseño devolvía los rótulos del recibo
// de venta.
procedure TfrmPrintRecFac.InformeTraducido;
begin
  inherited;
  if Assigned(FDatasetPagos) then
    PonerRotulosCompra;
  EncajarRotulosRecibo(frxrprt1);
end;

procedure TfrmPrintRecFac.AfterReportLoaded;
var
  Banda: TfrxComponent;
  iIndice: Integer;
  oVista: TfrxView;
begin
  inherited;
  if dmFac <> nil then
    RebindReportDataSetsByDataModule(frxrprt1, dmFac);
  if Assigned(FDatasetPagos) then
  begin
    if FRotulosCompra = nil then
      FRotulosCompra := TDictionary<string, string>.Create;
    frxrprt1.DataSets.Clear;
    frxrprt1.DataSets.Add(FDatasetPagos);
    for iIndice := 0 to frxrprt1.AllObjects.Count - 1 do
    begin
      Banda := frxrprt1.AllObjects[iIndice];
      if Banda is TfrxDataBand then
        TfrxDataBand(Banda).DataSet := FDatasetPagos;
      if Banda is TfrxView then
      begin
        oVista := TfrxView(Banda);
        if (oVista.DataSetName = 'Facturas') or
           (oVista.DataSetName = 'Recibos') then
          oVista.DataSet := FDatasetPagos;
      end;
      if Banda is TfrxMemoView then
        ApuntarRotuloCompra(TfrxMemoView(Banda));
    end;
    PonerRotulosCompra;
    AjustarReciboCompra;
  end;
  AjustarRotulosReciboFactura(frxrprt1);
  if not Assigned(FDatasetPagos) then
  begin
    Banda := frxrprt1.FindObject('MasterData1');
    if (Banda is TfrxDataBand) and
      (frxrprt1.FindObject('MemoEmisorRecibo') = nil) then
    begin
      oVista := TfrxMemoView.Create(Banda);
      oVista.Name := 'MemoEmisorRecibo';
      oVista.SetBounds(20, Banda.Height + 3, Banda.Width - 40, 32);
      TfrxMemoView(oVista).Font.Size := 10;
      TfrxMemoView(oVista).Font.Style := [fsBold];
      TfrxMemoView(oVista).WordWrap := True;
      TfrxMemoView(oVista).Text := SInformeEmisorDocumento +
        '  [Recibos."EMISOR_REC"]';
      AjustarFuenteTextoInforme(TfrxMemoView(oVista));
      Banda.Height := Banda.Height + 38;
    end;
  end;
  // Efectos: un recibo por página (el diseño admite varios por hoja).
  Banda := frxrprt1.FindObject('MasterData1');
  if (FEsEfectosVenta or Assigned(FDatasetPagos)) and
     (Banda is TfrxDataBand) then
    TfrxDataBand(Banda).StartNewPage := True;
end;

// FZ-ISSUE-749: series de compra directa de 12 caracteres y texto legal
// (autofactura o recibo REAGP con la firma del proveedor).
procedure TfrmPrintRecFac.AjustarReciboCompra;
var
  oBanda: TfrxComponent;
  oNumero: TfrxComponent;
  oCasilla: TfrxComponent;
  oLegal: TfrxMemoView;
  dAlto: Extended;
begin
  oNumero := frxrprt1.FindObject('Memo2');
  oCasilla := frxrprt1.FindObject('Memo1');
  if oNumero is TfrxMemoView then
  begin
    TfrxMemoView(oNumero).Font.Height := -11;
    TfrxMemoView(oNumero).WordWrap := False;
    // Todo el ancho interior de la casilla «RECIBO NRO»: centrado en su
    // hueco original, «ADE09DCC1761.000001/1» se salía por los lados.
    if oCasilla is TfrxView then
    begin
      TfrxMemoView(oNumero).Left := TfrxView(oCasilla).Left + 2;
      TfrxMemoView(oNumero).Width := TfrxView(oCasilla).Width - 4;
    end;
  end;
  oBanda := frxrprt1.FindObject('MasterData1');
  if (oBanda is TfrxDataBand) and
     (frxrprt1.FindObject('MemoTextoLegalCompra') = nil) then
  begin
    dAlto := TfrxDataBand(oBanda).Height;
    TfrxDataBand(oBanda).Height := dAlto + 48;
    oLegal := TfrxMemoView.Create(oBanda);
    oLegal.Name := 'MemoTextoLegalCompra';
    oLegal.DataSet := FDatasetPagos;
    oLegal.SetBounds(27.8, dAlto + 4, TfrxDataBand(oBanda).Width - 56, 40);
    oLegal.Font.Name := 'Arial';
    oLegal.Font.Height := -11;
    oLegal.WordWrap := True;
    oLegal.Text := '[Recibos."TEXTO_LEGAL_REC"]';
  end;
end;

procedure TfrmPrintRecFac.PrepararEfectosVenta(const AEfectos: string);
begin
  FEsEfectosVenta := True;
  FEfectos := AEfectos;
  lblcxlbl1.Caption := SCaptionEfectoReciboEfectos;
  edtPlazoRecFac.Text := AEfectos;
  rbActual.Caption := SCaptionEfectosSeleccionadosReciboEfectos;
  rbRangoFechas.Caption := SCaptionTodosEfectosReciboEfectos;
end;

procedure TfrmPrintRecFac.PrepararEfectosCompra(AConexion: TUniConnection;
  const AEfectos: string);
begin
  PrepararEfectosVenta(AEfectos);
  FEsEfectosVenta := False;
  FConsultaPagos := CrearConsultaRecibosFacturaUniDAC(Self, AConexion);
  FDatasetPagos := TfrxDBDataset.Create(Self);
  FDatasetPagos.UserName := 'Recibos';
  FDatasetPagos.DataSet := FConsultaPagos;
  FPreparadorInforme := CrearPreparadorInformeRecibosFacturaUniDAC(
    FConsultaPagos);
end;

procedure TfrmPrintRecFac.PrepararDatosEdicion;
begin
  preparar_consulta;
end;

procedure TfrmPrintRecFac.preparar_consulta;
var
  criterios: TCriteriosInformeRecibosFactura;
begin
  criterios := Default(TCriteriosInformeRecibosFactura);
  criterios.EsEfectosCompra := Assigned(FConsultaPagos);
  criterios.ReciboActual := rbActual.Checked;
  criterios.Serie := edtSerie.Text;
  criterios.NumeroFactura := edtNroFac.Text;
  criterios.NumeroRecibo := edtPlazoRecFac.Text;
  criterios.EsEfectosVenta := FEsEfectosVenta;
  criterios.Efectos := FEfectos;
  if FPreparadorInforme = nil then
    FPreparadorInforme := CrearPreparadorInformeRecibosFacturaUniDAC(
      dmFac.unqryRecibosPrint);
  FPreparadorInforme.Preparar(criterios);
  FCriteriosConsultados := criterios;
  if Assigned(FDatasetPagos) then
    FDatasetPagos.UpdateBounds
  else
    dmFac.fxdsRecibos.UpdateBounds;
end;

procedure TfrmPrintRecFac.rbActualClick(Sender: TObject);
begin
   inherited;
//   dedDesde.Enabled := false;
//   dedHasta.Enabled := false;
end;

procedure TfrmPrintRecFac.rbRangoFechasClick(Sender: TObject);
begin
  inherited;
  //dedDesde.Enabled := true;
  //dedHasta.Enabled := true;
end;

procedure TfrmPrintRecFac.DoShow;
begin
  inherited;
  btnExcel.OnClick := btnExcelNativoClick;
end;

procedure TfrmPrintRecFac.DescribirSelecciones(
  AResumen: TResumenSeleccionesInforme);
begin
  if FCriteriosConsultados.EsEfectosCompra then
  begin
    inherited;
    AResumen.Anadir(STextoFacturaFacturas,
      FCriteriosConsultados.Serie + '/' + FCriteriosConsultados.NumeroFactura);
    if FCriteriosConsultados.ReciboActual then
      AResumen.Anadir(rbActual.Caption, FCriteriosConsultados.Efectos);
  end;
end;

procedure TfrmPrintRecFac.ConstruirExcelNativo(
  AControl: TdxSpreadSheet);
var
  oDatos: TDataSet;
  Selecciones: TArray<string>;
begin
  Selecciones := LineasResumenSelecciones;
  if Assigned(FConsultaPagos) then
    oDatos := FConsultaPagos
  else
    oDatos := dmFac.unqryRecibosPrint;
  ExportarInformeTabularExcel(AControl, oDatos,
    Caption,
    [ColumnaInforme('DOCUMENTO_FACTURA_FORMATO', STextoFacturaFacturas, 1),
     ColumnaInforme('NUMERO_PLAZO_REC', STextoPlazoFacturas, 1),
     ColumnaInforme('ESTADO_RECIBO_REC', STextoEstadoFacturas2, 1),
     ColumnaInforme('CODIGO_CLI_REC', STextoCodigoTerceroFacturas, 1),
     ColumnaInforme('RAZON_SOCIAL_CLI_REC', STextoNombreTerceroFacturas, 3),
     ColumnaInforme('DIRECCION1_CLIENTE_RECIBO_REC', STextoDireccionFacturas,
       3),
     ColumnaInforme('CODIGO_POSTAL_CLI_REC', STextoCodigoPostalFacturas, 1),
     ColumnaInforme('POBLACION_CLI_REC', STextoPoblacionFacturas, 1),
     ColumnaInforme('PROVINCIA_CLI_REC', STextoProvinciaFacturas, 1),
     ColumnaInforme('IBAN_CLI_REC', STextoIbanFacturas, 2),
     ColumnaInforme('FECHA_EXPEDICION_RECIBO_REC', STextoExpedicionFacturas, 1),
     ColumnaInforme('FECHA_VENCIMIENTO_RECIBO_REC', STextoVencimientoFacturas,
       1),
     ColumnaInforme('EUROS_RECIBO_REC', STextoImporteFacturas, 1, '%n')],
    Selecciones, False, True);
  AnadirResumenInformeTabularExcel(AControl, oDatos,
    STextoTotalesPorTerceroFacturas,
    [ColumnaInforme('CODIGO_CLI_REC', STextoCodigoTerceroFacturas, 1),
     ColumnaInforme('RAZON_SOCIAL_CLI_REC', STextoNombreTerceroFacturas, 3),
     ColumnaInforme('EUROS_RECIBO_REC', STextoImporteFacturas, 1, '%n')],
    '', True, nil, True);
end;

end.
