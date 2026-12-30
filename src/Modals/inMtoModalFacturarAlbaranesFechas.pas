{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoModalFacturarAlbaranesFechas                             }
{    Tipo:       Formulario (Modal)                                            }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Modal para facturar albaranes filtrando por serie y rango de fechas.      }
{    Permite agrupar por cliente al generar las facturas.                      }
{******************************************************************************}
unit inMtoModalFacturarAlbaranesFechas;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, System.DateUtils, Vcl.Graphics, Vcl.Controls, Vcl.Forms,
  Vcl.Dialogs,
  Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls,
  cxGraphics, cxControls, cxLookAndFeels, cxLookAndFeelPainters,
  cxStyles, cxClasses, cxCustomData, cxFilter, cxData,
  cxDataStorage, cxEdit, cxLabel, cxTextEdit, cxButtons, cxCheckBox,
  cxGridLevel, cxGridCustomView, cxGridCustomTableView, cxGridTableView,
  cxGridDBTableView, cxGrid, dxSkinsCore, dxSkinBlue, cxContainer, cxMaskEdit,
  cxDropDownEdit, cxNavigator, cxPropertiesStore, dxSkinsForm,
  cxCalendar, cxDBData,
  inMtoFrmBase, UniDataAlbaranes, dxCore, cxDateUtils, Vcl.Menus,
  inLibFacturacionAlbaranesFechasPersistenciaIntf,
  inLibOpcionesDocumentoIntf;

type
  TfrmModalFacturarAlbaranesFechas = class(TfrmBase)
    pnlTop: TPanel;
    lblSerie: TcxLabel;
    edtSerie: TcxTextEdit;
    lblFechaDesde: TcxLabel;
    dteDesde: TcxDateEdit;
    lblFechaHasta: TcxLabel;
    dteHasta: TcxDateEdit;
    chkAgruparPorCliente: TcxCheckBox;
    btnBuscar: TcxButton;
    pnlMid: TPanel;
    cxgrdAlbaranes: TcxGrid;
    tvAlbaranes: TcxGridTableView;
    cxgrdlvlAlbaranes: TcxGridLevel;
    colSel: TcxGridColumn;
    colNumero: TcxGridColumn;
    colSerie: TcxGridColumn;
    colFecha: TcxGridColumn;
    colCliente: TcxGridColumn;
    colRazonSocial: TcxGridColumn;
    colTotal: TcxGridColumn;
    pnlBottom: TPanel;
    lblEstado: TcxLabel;
    btnSeleccionarTodos: TcxButton;
    btnFacturar: TcxButton;
    btnCerrar: TcxButton;
    procedure FormCreate(Sender: TObject);
    procedure btnBuscarClick(Sender: TObject);
    procedure btnSeleccionarTodosClick(Sender: TObject);
    procedure btnFacturarClick(Sender: TObject);
    procedure btnCerrarClick(Sender: TObject);
  private
    FRepositorio: IRepositorioFacturacionAlbaranesFechas;
    FAlbaranes: TAlbaranesFacturacionFechas;
    procedure ActualizarAlbaranes(ASeleccion: TStrings = nil);
    procedure CargarGrid(ASeleccion: TStrings);
    function SolicitarOpcionesFacturas(AFechaMaxima: TDateTime;
      out AOpciones: TOpcionesDocumento): Boolean;
  public
    dmmAlbaranes: TdmAlbaranes;
  end;

implementation

{$R *.dfm}

uses
  cxCurrencyEdit, inLibFormatoMonetario, inLibMensajesVcl,
  inLibMsgFacturas, inLibMsgVentas,
  inLibVentasPantallaIntf,
  UniDataVentasPantallaComposicion,
  inMtoModalOpcionesDocumento, inLibMsgOpcionesDocumento,
  UniDataOpcionesDocumentoRepositorio;

procedure TfrmModalFacturarAlbaranesFechas.FormCreate(Sender: TObject);
var
  oContexto: TContextoFacturacionAlbaranesFechasVentasPantalla;
  Importe: TcxCurrencyEditProperties;
begin
  inherited;
  edtSerie.Text   := '';
  dteDesde.Date   := EncodeDate(YearOf(Date), MonthOf(Date), 1);
  dteHasta.Date   := Date;
  chkAgruparPorCliente.Checked := True;
  colTotal.DataBinding.ValueTypeClass := TcxFloatValueType;
  colTotal.PropertiesClass := TcxCurrencyEditProperties;
  Importe := TcxCurrencyEditProperties(colTotal.Properties);
  FormatearPropiedadesMonetarias(Importe);
  Importe.Alignment.Horz := taRightJustify;
  colTotal.HeaderAlignmentHorz := taRightJustify;
  CrearContextoVentasPantalla(
    ConexionPrincipal,
    oContexto);
  FRepositorio := oContexto.Repositorio;
end;

procedure TfrmModalFacturarAlbaranesFechas.btnCerrarClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmModalFacturarAlbaranesFechas.btnBuscarClick(Sender: TObject);
begin
  Screen.Cursor := crHourGlass;
  try
    lblEstado.Caption := SCaptionBuscandoAlbaranes;
    lblEstado.Update;
    ActualizarAlbaranes;
  finally
    Screen.Cursor := crDefault;
  end;
end;

procedure TfrmModalFacturarAlbaranesFechas.ActualizarAlbaranes(
  ASeleccion: TStrings);
begin
  FAlbaranes := FRepositorio.Buscar(edtSerie.Text, dteDesde.Date, dteHasta.Date);
  CargarGrid(ASeleccion);
  lblEstado.Caption := Format(SCaptionAlbaranesEncontrados, [Length(FAlbaranes)]);
end;

procedure TfrmModalFacturarAlbaranesFechas.CargarGrid(ASeleccion: TStrings);
var
  i: Integer;
begin
  tvAlbaranes.DataController.RecordCount := 0;
  tvAlbaranes.DataController.RecordCount := Length(FAlbaranes);
  for i := 0 to High(FAlbaranes) do
  begin
    tvAlbaranes.DataController.Values[i, colSel.Index] :=
      (ASeleccion = nil) or
      (ASeleccion.IndexOf(FAlbaranes[i].Serie + '|' + FAlbaranes[i].Numero) >= 0);
    tvAlbaranes.DataController.Values[i, colNumero.Index]      :=
      FAlbaranes[i].Numero;
    tvAlbaranes.DataController.Values[i, colSerie.Index]       :=
      FAlbaranes[i].Serie;
    tvAlbaranes.DataController.Values[i, colFecha.Index]       :=
      FAlbaranes[i].Fecha;
    tvAlbaranes.DataController.Values[i, colCliente.Index]     :=
      FAlbaranes[i].CodigoCliente;
    tvAlbaranes.DataController.Values[i, colRazonSocial.Index] :=
      FAlbaranes[i].RazonSocial;
    tvAlbaranes.DataController.Values[i, colTotal.Index]       :=
      FAlbaranes[i].Total;
  end;
end;

procedure TfrmModalFacturarAlbaranesFechas.btnSeleccionarTodosClick(
  Sender: TObject);
var
  i: Integer;
  bAlguno: Boolean;
begin
  bAlguno := False;
  for i := 0 to tvAlbaranes.DataController.RecordCount - 1 do
    if not Boolean(tvAlbaranes.DataController.Values[i, colSel.Index]) then
    begin
      bAlguno := True;
      Break;
    end;
  for i := 0 to tvAlbaranes.DataController.RecordCount - 1 do
    tvAlbaranes.DataController.Values[i, colSel.Index] := bAlguno;
end;

// Una factura por albaran (o por cliente): la serie vacia deja la de
// cada albaran, la forma de pago vacia la de cada albaran y el numero
// sale siempre del contador.
function TfrmModalFacturarAlbaranesFechas.SolicitarOpcionesFacturas(AFechaMaxima: TDateTime;
  out AOpciones: TOpcionesDocumento): Boolean;
var
  oConfig: TConfiguracionOpcionesDocumento;
begin
  oConfig := Default(TConfiguracionOpcionesDocumento);
  oConfig.Titulo := STituloFacturasAlbaranesOpcionesDocumento;
  oConfig.Tipos := TiposFacturaDesdeAlbaran;
  oConfig.Propuesta.Empresa := UbicacionSesion.Empresa;
  oConfig.Propuesta.Tipo := 'FC';
  oConfig.Propuesta.Fecha := AFechaMaxima;
  if oConfig.Propuesta.Fecha = 0 then
    oConfig.Propuesta.Fecha := Date;
  oConfig.Visibles := [codTipo, codSerie, codNumero, codFecha, codFormaPago];
  // Proponer la serie de facturas y exigirla antes de numerar el lote.
  oConfig.SerieOpcional := False;
  Result := TfrmModalOpcionesDocumento.Solicitar(Self,
    CrearLectorOpcionesDocumentoUniDAC(ConexionPrincipal), oConfig,
    AOpciones);
end;

procedure TfrmModalFacturarAlbaranesFechas.btnFacturarClick(Sender: TObject);
var
  i: Integer;
  Facturas: TArray<string>;
  Aviso: string;
  dFechaMaxima: TDateTime;
  lst: TStringList;
  sNumAlb, sSerAlb: string;
  oOpciones: TOpcionesDocumento;
begin
  if dmmAlbaranes = nil then
  begin
    ShowMessage_fza(SErrorDataModuleAlbaranesNoAsignado);
  end
  else
  begin
    dFechaMaxima := 0;
    lst := TStringList.Create;
    try
      for i := 0 to tvAlbaranes.DataController.RecordCount - 1 do
      begin
        if Boolean(
          tvAlbaranes.DataController.Values[i, colSel.Index]) then
        begin
          sNumAlb := VarToStr(
            tvAlbaranes.DataController.Values[i, colNumero.Index]);
          sSerAlb := VarToStr(
            tvAlbaranes.DataController.Values[i, colSerie.Index]);
          lst.Add(sSerAlb + '|' + sNumAlb);
          if FAlbaranes[i].Fecha > dFechaMaxima then
            dFechaMaxima := FAlbaranes[i].Fecha;
        end;
      end;
      if lst.Count = 0 then
        ShowMessage_fza(SErrorAlbaranesNoSeleccionados)
      else if SolicitarOpcionesFacturas(dFechaMaxima, oOpciones) then
      begin
        Screen.Cursor := crHourGlass;
        try
          lblEstado.Caption := Format(
            SCaptionCreandoBorradoresAlbaranes, [lst.Count]);
          lblEstado.Update;
          Aviso := '';
          try
            Facturas := dmmAlbaranes.FacturarAlbaranesLista(lst,
              chkAgruparPorCliente.Checked, oOpciones);
          except
            on E: EAlbaranNoDisponibleFacturacion do
              Aviso := E.Message + sLineBreak + SInfoLoteAlbaranesSinBorradores;
          end;
          ActualizarAlbaranes(lst);
          Screen.Cursor := crDefault;
          if Aviso <> '' then
            MessageDlg_fza(Self, Aviso, mtWarning, [mbOK], 0)
          else
            ShowMessage_fza(Self, Format(SInfoBorradoresGenerados,
              [Length(Facturas)]) + sLineBreak +
              string.Join(sLineBreak, Facturas));
        finally
          Screen.Cursor := crDefault;
          lblEstado.Caption := Format(SCaptionAlbaranesEncontrados,
            [Length(FAlbaranes)]);
        end;
      end;
    finally
      FreeAndNil(lst);
    end;
  end;
end;

end.
