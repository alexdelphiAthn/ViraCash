{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoModalImpLibrosIva                                        }
{    Tipo:       Formulario (Modal)                                            }
{ Versión:       1.0.0                                                         }
{   Fecha:       06/10/2026                                                    }
{                                                                              }
{  Descripción:                                                                }
{    Modal de impresión del listado «Libros de IVA» (FZ-ISSUE-262): IVA       }
{    repercutido (facturas de venta y simplificadas) e IVA soportado          }
{    (facturas de compra) de un ejercicio completo, un trimestre o un mes,    }
{    por factura y tramo de IVA y con resumen por porcentaje. Filtros de      }
{    empresa y libro. Exporta a PDF (FastReport) y a Excel nativo.            }
{******************************************************************************}
unit inMtoModalImpLibrosIva;

interface

uses
  inLibMsgCompras,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  inMtoModalImpMultiFiltro, cxGraphics, cxLookAndFeels, cxLookAndFeelPainters,
  Vcl.Menus, frxDesgn, Data.DB, MemDS, DBAccess, Uni,
  frxExportXLSX, frxClass, frxDBSet, frxExportBaseDialog, frxExportPDF,
  Vcl.StdCtrls, cxButtons, Vcl.ExtCtrls, cxControls, cxContainer, cxEdit,
  cxTextEdit, cxMaskEdit, cxDropDownEdit, cxCalendar, cxLabel, cxSpinEdit,
  cxCheckListBox, cxCheckBox, cxCustomListBox, cxClasses, dxSkinsForm,
  System.Actions, Vcl.ActnList, frxSmartMemo, frLocalization,
  frLanguageSpanish, frCoreClasses,
  frxExportBaseImageSettingsDialog, JvComponentBase, JvEnterTab,
  cxLocalization, inLibInformeLibrosIvaPersistenciaIntf,
  inLibResumenSeleccionesInforme;

type
  TfrmPrintLibrosIva = class(TfrmPrintMultiFiltro)
    fxdsLibrosIva: TfrxDBDataset;
    fxdsResumenIva: TfrxDBDataset;
    // FZ-ISSUE-372: cuadro de liquidación por empresa.
    fxdsLiquidacionIva: TfrxDBDataset;
    procedure btnExcelNativoClick(Sender: TObject);
  private
    FInicializado: Boolean;
    FSoloExpedidas: Boolean;
    FRepositorio: IRepositorioInformeLibrosIva;
    FResultado: IResultadoInformeLibrosIva;
    FclbEmpresas: TcxCheckListBox;
    FclbLibros: TcxCheckListBox;
    FseEjercicio: TcxSpinEdit;
    FcbPeriodo: TcxComboBox;
    FAplicandoPeriodo: Boolean;
    FSerie: TcxTextEdit;
    // FZ-ISSUE-2283: título y una línea por ticket sustituido.
    FNotas: TArray<string>;
    procedure CargarNotas;
    procedure PonerNotas;
    procedure AvisarDescuadres;
    function Repositorio: IRepositorioInformeLibrosIva;
    function Ejercicio: Integer;
    function TextoPeriodo: string;
    procedure CrearControlesPropios;
    procedure CrearSelectorPeriodo;
    procedure CargarEmpresas;
    procedure CargarLibros;
    procedure AplicarPeriodo;
    procedure PeriodoCambiado(Sender: TObject);
    // FZ-ISSUE-2121: fechas distintas de las del periodo = fechas libres.
    procedure FechaCambiada(Sender: TObject);
    function PeriodoLibre: Boolean;
    // Lleva a la página siguiente el título que se quedaría sin su tabla.
    procedure ReportAfterPrintLibros(Component: TfrxReportComponent);
    function CriteriosActuales: TCriteriosInformeLibrosIva;
  protected
    function FiltrosUsados: TFiltrosReport; override;
    function EmpresaAlmacenes: string; override;
    procedure AvisarAntesDeConsulta; override;
    procedure DescribirSelecciones(
      AResumen: TResumenSeleccionesInforme); override;
    procedure InicializarFiltros; override;
  public
    procedure ConfigurarExpedidas;
    procedure preparar_consulta; override;
    procedure AfterReportLoaded; override;
  end;

implementation

uses
  System.DateUtils,
  UniDataInformeLibrosIvaRepositorio,
  inLibLibrosIva, inLibLibrosIvaExcel, inLibVerifactu,
  inLibResumenSeleccionesVcl, inMtoPreviewExcel, inLibMensajesVcl,
  inLibMsgComun, inLibTraduccionesInforme;

const
  // FZ-ISSUE-632: facturas sin n.º de proveedor listadas en el aviso.
  CMaxFacturasSinNumeroProveedorAviso = 15;

{$R *.dfm}

{ TfrmPrintLibrosIva }

procedure TfrmPrintLibrosIva.ConfigurarExpedidas;
begin
  FSoloExpedidas := True;
  Caption := STituloLibroFacturasExpedidas;
  btnVistaPreliminar.Visible := False;
  btnPDF.Visible := False;
  btnImprimir.Visible := False;
  btnEditar.Visible := False;
  btnExcel.Caption := SConsultarLibroFacturasExpedidas;
end;

function TfrmPrintLibrosIva.EmpresaAlmacenes: string;
begin
  Result := UbicacionSesion.Empresa;
end;

function TfrmPrintLibrosIva.FiltrosUsados: TFiltrosReport;
begin
  Result := [frFechas];
  if FSoloExpedidas then
    Include(Result, frAlmacenes);
end;

procedure TfrmPrintLibrosIva.InicializarFiltros;
begin
  inherited;
  if not FInicializado then
  begin
    CrearControlesPropios;
    FInicializado := True;
  end;
end;

function TfrmPrintLibrosIva.Repositorio: IRepositorioInformeLibrosIva;
begin
  if FRepositorio = nil then
    FRepositorio := CrearRepositorioInformeLibrosIvaUniDAC(
      ConexionPrincipal);
  Result := FRepositorio;
end;

procedure TfrmPrintLibrosIva.CrearControlesPropios;
begin
  CrearSelectorPeriodo;
  if not FSoloExpedidas then
  begin
    FclbEmpresas := CrearTabChecklist(STituloEmpresasLibrosIva);
    CargarEmpresas;
    FclbLibros := CrearTabChecklist(STituloLibrosLibrosIva);
    CargarLibros;
  end;
end;

// Ejercicio y periodo a la derecha de las fechas. Elegir periodo rellena
// las fechas; FZ-ISSUE-786: las fechas siguen editables y, si se teclean,
// manda el rango tecleado (antes eran de solo lectura y se emitía el
// periodo aunque el usuario hubiera escrito otras fechas).
procedure TfrmPrintLibrosIva.CrearSelectorPeriodo;
var
  lblEjercicio: TcxLabel;
  lblPeriodo, lblSerie: TcxLabel;
  sNombre: string;
begin
  lblEjercicio := TcxLabel.Create(Self);
  lblEjercicio.Parent := TabFechas;
  lblEjercicio.Transparent := True;
  lblEjercicio.Caption := SCaptionEjercicioLibrosIva;
  lblEjercicio.Left := 200;
  lblEjercicio.Top := 16;
  FseEjercicio := TcxSpinEdit.Create(Self);
  FseEjercicio.Parent := TabFechas;
  FseEjercicio.Left := 200;
  FseEjercicio.Top := 38;
  FseEjercicio.Width := 90;
  FseEjercicio.Properties.MinValue := 2000;
  FseEjercicio.Properties.MaxValue := 2100;
  FseEjercicio.Value := YearOf(Date);
  lblPeriodo := TcxLabel.Create(Self);
  lblPeriodo.Parent := TabFechas;
  lblPeriodo.Transparent := True;
  lblPeriodo.Caption := SCaptionPeriodoLibrosIva;
  lblPeriodo.Left := 200;
  lblPeriodo.Top := 70;
  FcbPeriodo := TcxComboBox.Create(Self);
  FcbPeriodo.Parent := TabFechas;
  FcbPeriodo.Left := 200;
  FcbPeriodo.Top := 92;
  FcbPeriodo.Width := 200;
  FcbPeriodo.Properties.DropDownListStyle := lsFixedList;
  FcbPeriodo.Properties.DropDownRows := 18;
  for sNombre in NombresPeriodosLibrosIva do
    FcbPeriodo.Properties.Items.Add(sNombre);
  FcbPeriodo.Properties.Items.Add(SPeriodoFechasLibresLibrosIva);
  FcbPeriodo.ItemIndex := PeriodoDeFechaLibrosIva(Date, True);
  FseEjercicio.Properties.OnChange := PeriodoCambiado;
  FcbPeriodo.Properties.OnChange := PeriodoCambiado;
  if FSoloExpedidas then
  begin
    lblSerie := TcxLabel.Create(Self);
    lblSerie.Parent := TabFechas;
    lblSerie.Transparent := True;
    lblSerie.Caption := SSerieExpedidas;
    lblSerie.Left := 420;
    lblSerie.Top := lblEjercicio.Top;
    FSerie := TcxTextEdit.Create(Self);
    FSerie.Parent := TabFechas;
    FSerie.SetBounds(lblSerie.Left, FseEjercicio.Top, 180, FseEjercicio.Height);
  end;
  AplicarPeriodo;
  DteDesde.Properties.OnEditValueChanged := FechaCambiada;
  DteHasta.Properties.OnEditValueChanged := FechaCambiada;
end;

function TfrmPrintLibrosIva.PeriodoLibre: Boolean;
begin
  Result := (FcbPeriodo <> nil) and
    (FcbPeriodo.ItemIndex = CPeriodoIvaFechasLibres);
end;

function TfrmPrintLibrosIva.Ejercicio: Integer;
begin
  if PeriodoLibre then
    Result := YearOf(FechaDesde)
  else
    Result := FseEjercicio.Value;
end;

procedure TfrmPrintLibrosIva.AplicarPeriodo;
var
  dDesde: TDateTime;
  dHasta: TDateTime;
begin
  if (FseEjercicio <> nil) and (FcbPeriodo <> nil) and
     (FcbPeriodo.ItemIndex >= 0) and (not PeriodoLibre) then
  begin
    RangoPeriodoLibrosIva(Ejercicio, FcbPeriodo.ItemIndex, dDesde, dHasta);
    FAplicandoPeriodo := True;
    try
      DteDesde.Date := dDesde;
      DteHasta.Date := dHasta;
    finally
      FAplicandoPeriodo := False;
    end;
  end;
end;

procedure TfrmPrintLibrosIva.FechaCambiada(Sender: TObject);
var
  dDesde: TDateTime;
  dHasta: TDateTime;
begin
  if (not FAplicandoPeriodo) and (not PeriodoLibre) then
  begin
    RangoPeriodoLibrosIva(Ejercicio, FcbPeriodo.ItemIndex, dDesde, dHasta);
    if (Trunc(DteDesde.Date) <> Trunc(dDesde)) or
       (Trunc(DteHasta.Date) <> Trunc(dHasta)) then
      FcbPeriodo.ItemIndex := CPeriodoIvaFechasLibres;
  end;
end;

procedure TfrmPrintLibrosIva.PeriodoCambiado(Sender: TObject);
begin
  AplicarPeriodo;
end;

// El nombre del periodo solo si las fechas son las suyas; con un rango
// tecleado, el propio rango.
function TfrmPrintLibrosIva.TextoPeriodo: string;
var
  dDesde: TDateTime;
  dHasta: TDateTime;
begin
  RangoPeriodoLibrosIva(Ejercicio, FcbPeriodo.ItemIndex, dDesde, dHasta);
  if (not PeriodoLibre) and (Trunc(FechaDesde) = Trunc(dDesde)) and
     (Trunc(FechaHasta) = Trunc(dHasta)) then
    Result := Format(SFormatoPeriodoLibrosIva, [Ejercicio, FcbPeriodo.Text])
  else
    Result := DateToStr(FechaDesde) + ' - ' + DateToStr(FechaHasta);
end;

// Todas las empresas en la lista; marcada solo la de la sesión.
procedure TfrmPrintLibrosIva.CargarEmpresas;
var
  aEmpresas: TEmpresasInformeLibrosIva;
  oElemento: TcxCheckListBoxItem;
  rEmpresa: TEmpresaInformeLibrosIva;
begin
  FclbEmpresas.Items.Clear;
  aEmpresas := Repositorio.ListarEmpresas;
  for rEmpresa in aEmpresas do
  begin
    oElemento := FclbEmpresas.Items.Add;
    oElemento.Text := rEmpresa.Codigo + ' - ' + rEmpresa.RazonSocial;
    if SameText(rEmpresa.Codigo, UbicacionSesion.Empresa) then
      oElemento.State := cbsChecked
    else
      oElemento.State := cbsUnchecked;
  end;
end;

procedure TfrmPrintLibrosIva.CargarLibros;

  procedure Agregar(const ACodigo: string);
  var
    oElemento: TcxCheckListBoxItem;
  begin
    oElemento := FclbLibros.Items.Add;
    oElemento.Text := ACodigo + ' - ' + NombreLibroIva(ACodigo);
    oElemento.State := cbsChecked;
  end;

begin
  FclbLibros.Items.Clear;
  Agregar(CLibroIvaRepercutido);
  Agregar(CLibroIvaSoportado);
end;

procedure TfrmPrintLibrosIva.DescribirSelecciones(
  AResumen: TResumenSeleccionesInforme);
begin
  if FcbPeriodo <> nil then
    AResumen.Anadir(SEtiquetaPeriodoLibrosIva, TextoPeriodo);
  if Assigned(FSerie) and (Trim(FSerie.Text) <> '') then
    AResumen.Anadir(SEtiquetaSerieExpedidas, Trim(FSerie.Text));
  inherited;
  if FSoloExpedidas then
    AResumen.Anadir(STituloEmpresasLibrosIva, UbicacionSesion.Empresa)
  else
  begin
    AnadirMarcados(AResumen, STituloEmpresasLibrosIva, FclbEmpresas);
    AnadirMarcados(AResumen, STituloLibrosLibrosIva, FclbLibros);
  end;
end;

function TfrmPrintLibrosIva.CriteriosActuales: TCriteriosInformeLibrosIva;
begin
  Result := Default(TCriteriosInformeLibrosIva);
  Result.FechaDesde := FechaDesde;
  Result.FechaHasta := FechaHasta;
  Result.SoloExpedidas := FSoloExpedidas;
  if FSoloExpedidas then
  begin
    Result.Empresas := UbicacionSesion.Empresa;
    if Result.Empresas = '' then
      raise EArgumentException.Create(STextoDebeIndicarLaEmpresaDeSesionComun);
    Result.Almacenes := CSVAlmacenes;
    if Assigned(FSerie) then
      Result.Serie := Trim(FSerie.Text);
    Result.Libros := CLibroIvaRepercutido;
  end
  else
  begin
    Result.Empresas := SeleccionadosCSV(FclbEmpresas);
    Result.Libros := SeleccionadosCSV(FclbLibros);
  end;
  Result.IncluirSinFase := SinVerifactuActivo(ParametrosApp);
end;

procedure AgregarFacturasAviso(AMensaje: TStrings;
  const ACabecera: string;
  const AFacturas: TFacturasSinNumeroProveedorLibrosIva);
var
  i: Integer;
begin
  if Length(AFacturas) > 0 then
  begin
    if AMensaje.Count > 0 then
      AMensaje.Add('');
    AMensaje.Add(Format(ACabecera, [Length(AFacturas)]));
    AMensaje.Add('');
    i := 0;
    while (i < Length(AFacturas)) and
          (i < CMaxFacturasSinNumeroProveedorAviso) do
    begin
      AMensaje.Add(Format(SLineaSinNumeroProveedorLibrosIva,
        [AFacturas[i].Empresa, AFacturas[i].Serie, AFacturas[i].Numero,
         FormatDateTime('dd/mm/yyyy', AFacturas[i].Fecha),
         AFacturas[i].Proveedor]));
      Inc(i);
    end;
    if Length(AFacturas) > CMaxFacturasSinNumeroProveedorAviso then
      AMensaje.Add(Format(SRestoSinNumeroProveedorLibrosIva,
        [Length(AFacturas) - CMaxFacturasSinNumeroProveedorAviso]));
  end;
end;

// FZ-ISSUE-632: el n.º de factura del proveedor es obligatorio en el libro
// registro de facturas recibidas. FZ-ISSUE-733: los borradores sin cerrar
// también entran. Aviso no bloqueante con las facturas del periodo en cada
// caso, para que el usuario las complete; el informe se emite igualmente.
procedure TfrmPrintLibrosIva.AvisarAntesDeConsulta;
var
  oMensaje: TStringList;
begin
  inherited;
  if (FclbEmpresas <> nil) and (FclbLibros <> nil) then
  begin
    oMensaje := TStringList.Create;
    try
      AgregarFacturasAviso(oMensaje, SAvisoSinNumeroProveedorLibrosIva,
        Repositorio.ListarFacturasSinNumeroProveedor(CriteriosActuales));
      AgregarFacturasAviso(oMensaje, SAvisoSinNifProveedorLibrosIva,
        Repositorio.ListarFacturasSinNifProveedor(CriteriosActuales));
      AgregarFacturasAviso(oMensaje, SAvisoFacturasAbiertasLibrosIva,
        Repositorio.ListarFacturasAbiertas(CriteriosActuales));
      if oMensaje.Count > 0 then
      begin
        // Ninguna ventana de progreso debe cubrir el aviso modal.
        OcultarEspera;
        ShowMessage_fza(TrimRight(oMensaje.Text));
      end;
    finally
      FreeAndNil(oMensaje);
    end;
  end;
end;

procedure TfrmPrintLibrosIva.AvisarDescuadres;
const
  CMaxAvisos = 15;
var
  oDetalle: TDataSet;
  sDocumento, sAnterior, sAviso: string;
  iTotal: Integer;
begin
  oDetalle := FResultado.Detalle;
  iTotal := 0;
  sAviso := '';
  sAnterior := '';
  oDetalle.DisableControls;
  try
    oDetalle.First;
    while not oDetalle.Eof do
    begin
      sDocumento := oDetalle.FieldByName('DOCUMENTO').AsString;
      if (sDocumento <> sAnterior) and
        (oDetalle.FieldByName('LIQUIDO').AsCurrency <>
         oDetalle.FieldByName('LIQUIDO_LIBRO').AsCurrency) then
      begin
        Inc(iTotal);
        if iTotal <= CMaxAvisos then
          sAviso := sAviso + sLineBreak + Format(SLineaDescuadreExpedidas,
            [sDocumento, FormatCurr('#,##0.00',
              oDetalle.FieldByName('LIQUIDO').AsCurrency),
              FormatCurr('#,##0.00',
              oDetalle.FieldByName('LIQUIDO_LIBRO').AsCurrency)]);
      end;
      sAnterior := sDocumento;
      oDetalle.Next;
    end;
    oDetalle.First;
  finally
    oDetalle.EnableControls;
  end;
  if iTotal > 0 then
    ShowMessage_fza(Format(SDescuadresExpedidas, [iTotal]) + sAviso);
end;

// Explica los huecos que dejan en la numeración los tickets que una
// factura sustituye.
procedure TfrmPrintLibrosIva.CargarNotas;
var
  rTicket: TTicketSustituidoLibrosIva;
begin
  FNotas := nil;
  for rTicket in Repositorio.ListarTicketsSustituidos(CriteriosActuales) do
  begin
    if FNotas = nil then
      FNotas := [STicketsSustituidosLibrosIva];
    FNotas := FNotas + [Format('%s   %s   %s   →   %s', [rTicket.Empresa,
      FormatDateTime('dd/mm/yyyy', rTicket.Fecha), rTicket.Ticket,
      rTicket.Factura])];
  end;
end;

// Al final del informe, también con los formatos guardados.
procedure TfrmPrintLibrosIva.PonerNotas;
const
  NOMBRE_NOTAS = 'MemoTicketsSustituidos';
  NOMBRE_BANDA = 'ResumenTicketsSustituidos';
var
  oObjeto: TfrxComponent;
  oTitulo: TfrxComponent;
  oBanda: TfrxReportSummary;
  oNotas: TfrxMemoView;
  i: Integer;
begin
  frxrprt1.FindObject(NOMBRE_NOTAS).Free;
  frxrprt1.FindObject(NOMBRE_BANDA).Free;
  oTitulo := frxrprt1.FindObject('ReportTitle1');
  if (FNotas <> nil) and (oTitulo is TfrxReportTitle) then
  begin
    oBanda := nil;
    for i := 0 to oTitulo.Parent.Objects.Count - 1 do
    begin
      oObjeto := TfrxComponent(oTitulo.Parent.Objects[i]);
      if oObjeto is TfrxReportSummary then
        oBanda := TfrxReportSummary(oObjeto);
    end;
    if oBanda = nil then
    begin
      oBanda := TfrxReportSummary.Create(oTitulo.Parent);
      oBanda.Name := NOMBRE_BANDA;
      oBanda.Height := 0;
    end;
    oNotas := TfrxMemoView.Create(oBanda);
    oNotas.Name := NOMBRE_NOTAS;
    oNotas.SetBounds(0, oBanda.Height + 12, TfrxReportTitle(oTitulo).Width,
      16);
    oNotas.Font.Name := 'Arial';
    oNotas.Font.Size := 8;
    oNotas.Text := string.Join(sLineBreak, FNotas);
    AjustarFuenteTextoInforme(oNotas);
    oNotas.WordWrap := True;
    oNotas.StretchMode := smActualHeight;
    oBanda.Height := oNotas.Top + oNotas.Height;
    oBanda.Stretched := True;
    oBanda.AllowSplit := True;
  end;
end;

procedure TfrmPrintLibrosIva.preparar_consulta;
begin
  inherited;
  FResultado := Repositorio.Preparar(CriteriosActuales);
  CargarNotas;
  fxdsLibrosIva.UpdateBounds;
  fxdsResumenIva.UpdateBounds;
  fxdsLiquidacionIva.UpdateBounds;
end;

// El título de un libro y su cabecera van con su primera factura. Se decide
// al terminar el bloque anterior: FastReport mira StartNewPage antes de
// OnBeforePrint, y ahí el cambio solo valía para el bloque siguiente.
procedure TfrmPrintLibrosIva.ReportAfterPrintLibros(
  Component: TfrxReportComponent);

  function Alto(const ANombre: string): Extended;
  var
    oBanda: TfrxComponent;
  begin
    Result := 0;
    oBanda := frxrprt1.FindObject(ANombre);
    if oBanda is TfrxBand then
      Result := TfrxBand(oBanda).Height;
  end;

  // ABandas: el título que puede saltar y lo que debe ir con él.
  procedure ReservarSitio(const ABandas: array of string);
  var
    nNecesario: Extended;
    oTitulo: TfrxComponent;
    sBanda: string;
  begin
    nNecesario := 0;
    for sBanda in ABandas do
      nNecesario := nNecesario + Alto(sBanda);
    oTitulo := frxrprt1.FindObject(ABandas[0]);
    if oTitulo is TfrxBand then
      TfrxBand(oTitulo).StartNewPage :=
        frxrprt1.Engine.FreeSpace < nNecesario;
  end;

begin
  if SameText(Component.Name, 'GroupFooterLibro') then
  begin
    ReservarSitio(['GroupHeaderEmpresa', 'GroupHeaderLibro', 'MasterData1']);
    ReservarSitio(['GroupHeaderLibro', 'MasterData1']);
    ReservarSitio(['HeaderResumen', 'GroupHeaderResumen', 'MasterData2',
      'GroupFooterResumen']);
  end
  else if SameText(Component.Name, 'GroupFooterResumen') then
    ReservarSitio(['GroupHeaderResumen', 'MasterData2',
      'GroupFooterResumen']);
end;

procedure TfrmPrintLibrosIva.AfterReportLoaded;
var
  Grupo, Cabecera: TfrxComponent;

  procedure UnirTituloConTabla(const ANombre: string);
  var
    oBanda: TfrxComponent;
  begin
    oBanda := frxrprt1.FindObject(ANombre);
    if oBanda is TfrxDataBand then
      TfrxDataBand(oBanda).KeepHeader := True;
  end;

begin
  inherited;
  fxdsLibrosIva.DataSet := FResultado.Detalle;
  fxdsResumenIva.DataSet := FResultado.Resumen;
  fxdsLiquidacionIva.DataSet := FResultado.Liquidacion;
  frxrprt1.DataSets.Clear;
  frxrprt1.DataSets.Add(fxdsLibrosIva);
  frxrprt1.DataSets.Add(fxdsResumenIva);
  frxrprt1.DataSets.Add(fxdsLiquidacionIva);
  // FZ-ISSUE-2121: sin facturas salía una hoja en blanco, y un título
  // podía quedarse solo al pie de la página. También en los formatos
  // guardados.
  if FResultado.Detalle.IsEmpty then
    PonerLeyendaInforme(frxrprt1, 'MemoSinFacturas',
      SSinFacturasPeriodoLibrosIva)
  else
    PonerLeyendaInforme(frxrprt1, 'MemoSinFacturas', '');
  PonerNotas;
  // El resumen de un libro incluye todas sus tasas y el total.
  // Si pasa a la página siguiente se repiten las columnas del resumen.
  Grupo := frxrprt1.FindObject('GroupHeaderResumen');
  if Grupo is TfrxGroupHeader then
    TfrxGroupHeader(Grupo).KeepTogether := True;
  Cabecera := frxrprt1.FindObject('HeaderResumen');
  if Cabecera is TfrxHeader then
    TfrxHeader(Cabecera).ReprintOnNewPage := True;
  UnirTituloConTabla('MasterData2');
  UnirTituloConTabla('MasterData3');
  frxrprt1.OnBeforePrint := ReportBeforePrintConQR;
  frxrprt1.OnAfterPrint := ReportAfterPrintLibros;
end;

// Excel nativo DevExpress en lugar de la exportación XLSX de FastReport:
// detalle por libro con importes tipados y hoja de resumen por porcentaje.
procedure TfrmPrintLibrosIva.btnExcelNativoClick(Sender: TObject);
var
  oPreview: TfrmMtoPreviewExcel;
  oLiquidacion: TDataSet;
  rCabecera: TCabeceraLibrosIvaExcel;
begin
  AvisarAntesDeConsulta;
  IniciarMedicionDatos;
  preparar_consulta;
  PausarMedicionDatos;
  if FSoloExpedidas then
    AvisarDescuadres;
  // Sin los dos libros no hay liquidación, ni su hoja.
  oLiquidacion := nil;
  if IncluyeLosDosLibrosIva(CriteriosActuales.Libros) then
    oLiquidacion := FResultado.Liquidacion;
  rCabecera.Periodo := TextoPeriodo;
  rCabecera.FechaDesde := Trunc(FechaDesde);
  rCabecera.FechaHasta := Trunc(FechaHasta);
  Self.Hide;
  try
    oPreview := TfrmMtoPreviewExcel.Create(Self);
    try
      oPreview.PopupParent := Self;
      oPreview.DialogoGuardar.InitialDir :=
        ParametrosApp.GetPath('appDirExcel');
      oPreview.DialogoGuardar.FileName := Format(
        SFormatoNombreArchivoLibrosIva,
        [Ejercicio,
         FormatDateTime('mmdd', rCabecera.FechaDesde),
         FormatDateTime('yyyymmdd_hhnnss', Now)]);
      Screen.Cursor := crHourGlass;
      try
        ExportarLibrosIvaExcel(
          oPreview.dxSpreadSheet1,
          FResultado.Detalle,
          FResultado.Resumen,
          rCabecera,
          LineasResumenSelecciones,
          oLiquidacion,
          FNotas);
      finally
        Screen.Cursor := crDefault;
      end;
      oPreview.ShowModal;
    finally
      FreeAndNil(oPreview);
    end;
  finally
    Self.Show;
  end;
end;

end.
