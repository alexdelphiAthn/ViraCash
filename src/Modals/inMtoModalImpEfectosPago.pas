{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoModalImpEfectosPago                                      }
{    Tipo:       Formulario (Modal)                                            }
{ Versión:       1.0.0                                                         }
{   Fecha:       20/06/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Modal de impresión del "Listado de efectos de pago". Lista la cartera     }
{    de pagos a proveedor con filtros por fecha, almacén, proveedor, número    }
{    de efecto, banco/remesa, tipo y situación del efecto.                     }
{******************************************************************************}
unit inMtoModalImpEfectosPago;

interface

uses
  dxSpreadSheet,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.DateUtils, System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms,
  Vcl.Dialogs,
  inMtoModalImpMultiFiltro, cxGraphics, cxLookAndFeels, cxLookAndFeelPainters,
  Vcl.Menus, frxDesgn, Data.DB, MemDS, DBAccess, Uni,
  frxExportXLSX, frxClass, frxDBSet, frxExportBaseDialog, frxExportPDF,
  Vcl.StdCtrls, cxButtons, Vcl.ExtCtrls, cxControls, cxContainer, cxEdit,
  cxTextEdit, cxMaskEdit, cxDropDownEdit, cxCalendar, cxLabel, cxRadioGroup,
  cxCheckListBox, cxCheckBox, cxCustomListBox, cxClasses, dxSkinsForm,
  System.Actions, Vcl.ActnList, frxSmartMemo, frLocalization,
  frLanguageSpanish, frCoreClasses,
  frxExportBaseImageSettingsDialog, JvComponentBase, JvEnterTab,
  cxLocalization, inLibInformeEfectosPagoPersistenciaIntf,
  inLibInformeMultiFiltroPersistenciaIntf,
  inLibResumenSeleccionesInforme;

type
  TfrmPrintEfectosPago = class(TfrmPrintMultiFiltro)
    fxdsEfectosPago: TfrxDBDataset;
  private
    FInicializado: Boolean;
    FEsCobros: Boolean;
    FtxtCliente: TcxTextEdit;
    FVtoDesde, FVtoHasta: TcxDateEdit;
    FSituacionCobro, FRemesaCobro: TcxComboBox;
    FRepositorioEfectos: IRepositorioInformeEfectosPago;
    FResultadoEfectos: IResultadoInformeEfectosPago;
    FrgTipoFecha: TcxRadioGroup;
    FrgSituacion: TcxRadioGroup;
    FtxtNumeroDesde: TcxTextEdit;
    FtxtNumeroHasta: TcxTextEdit;
    FchkSoloTotales: TcxCheckBox;
    FclbTotales: TcxCheckListBox;
    FclbTipos: TcxCheckListBox;
    FclbSituaciones: TcxCheckListBox;
    FclbBancos: TcxCheckListBox;
    procedure CrearControlesCobros;
    procedure BuscarClienteCobros(Sender: TObject);
    procedure RotularInformeCobros;
    procedure CrearControlesPropios;
    procedure CargarChecklist(
      AClb: TcxCheckListBox;
      const AOpciones: TOpcionesInformeEfectosPago);
    procedure CargarTotales;
    procedure TotalesClickCheck(Sender: TObject; AIndex: Integer;
      APrevState, ANewState: TcxCheckBoxState);
    procedure CargarTiposEfecto;
    procedure CargarSituaciones;
    procedure CargarBancosRemesa;
    function CSVTipos: string;
    function CSVSituaciones: string;
    function CSVBancos: string;
    function TextoNumero(AEdit: TcxTextEdit): string;
    function NivelesTotales: TArray<string>;
    procedure IncluirDetalleOcultoEnAcumulados;
    procedure ReportBeforePrint(Component: TfrxReportComponent);
    procedure RotularFechaElegida;
  protected
    procedure ConstruirExcelNativo(AControl: TdxSpreadSheet); override;
    function FiltrosUsados: TFiltrosReport; override;
    function UsaFechaCorte: Boolean; override;
    procedure DescribirSelecciones(
      AResumen: TResumenSeleccionesInforme); override;
    function OrigenProveedores:
      TOrigenProveedoresInformeMultiFiltro; override;
    procedure InicializarFiltros; override;
  public
    procedure ConfigurarCobros;
    procedure preparar_consulta; override;
    procedure AfterReportLoaded; override;
    procedure InformeTraducido; override;
  end;

implementation

{$R *.dfm}

uses
  inLibMsgComun, inMtoGenSearch, UniDataClientesRepositorio, inLibMensajesVcl,
  inLibInformeTabular, inLibInformeTabularExcel,
  inLibMsgFacturas, inLibMsgVentas, inLibTraduccionesInforme,
  UniDataInformeEfectosPagoRepositorio,
  inLibResumenSeleccionesVcl;

const
  // FZ-ISSUE-2601: la consulta y el informe agrupan por tres niveles.
  MAX_NIVELES_TOTALES = 3;

{ TfrmPrintEfectosPago }

function TfrmPrintEfectosPago.FiltrosUsados: TFiltrosReport;
begin
  if FEsCobros then
    Result := [frFechas]
  else
    Result := [frFechas, frAlmacenes, frProveedores];
end;

function TfrmPrintEfectosPago.UsaFechaCorte: Boolean;
begin
  Result := FEsCobros;
end;

procedure TfrmPrintEfectosPago.ConfigurarCobros;
begin
  FEsCobros := True;
  Name := 'frmPrintEfectosCobro';
  Caption := STituloInformeCobros;
end;

function TfrmPrintEfectosPago.OrigenProveedores:
  TOrigenProveedoresInformeMultiFiltro;
begin
  Result := opmfEfectosPago;
end;

procedure TfrmPrintEfectosPago.InicializarFiltros;
begin
  inherited;
  btnExcel.OnClick := btnExcelNativoClick;
  if not FInicializado then
  begin
    if FEsCobros then
      CrearControlesCobros
    else
    begin
      FRepositorioEfectos := CrearRepositorioInformeEfectosPagoUniDAC(
        ConexionPrincipal);
      CrearControlesPropios;
    end;
    FInicializado := True;
  end;
end;

procedure TfrmPrintEfectosPago.BuscarClienteCobros(Sender: TObject);
var
  Clientes: TUniQuery;
  Busqueda: TfrmMtoSearch;
begin
  Clientes := ClientesInformeCobros(ConexionPrincipal);
  try
    Busqueda := TfrmMtoSearch.Create(nil);
    try
      Busqueda.Name := 'frmMtoCliSearch';
      Busqueda.Caption := SCaptionBuscarClienteInformeCobros;
      Busqueda.dsTablaG.DataSet := Clientes;
      Busqueda.ProcesarPerfiles;
      Busqueda.ShowModal;
      if Busqueda.sFicha = 'S' then
        FtxtCliente.Text := Clientes.Fields[0].AsString;
    finally
      Busqueda.Free;
    end;
  finally
    Clientes.Free;
  end;
end;

procedure TfrmPrintEfectosPago.CrearControlesCobros;
const
  COLUMNA_DESDE = 274;
  COLUMNA_HASTA = 462;
var
  oEtiqueta: TcxLabel;
  Buscar: TcxButton;

  procedure Rotulo(X, Y: Integer; const Texto: string);
  begin
    oEtiqueta := TcxLabel.Create(Self);
    oEtiqueta.Parent := TabFechas;
    oEtiqueta.SetBounds(X, Y, 185, 20);
    oEtiqueta.Caption := Texto;
  end;

  function Lista(X: Integer; const Texto: string;
    const Opciones: array of string): TcxComboBox;
  var
    Opcion: string;
  begin
    Rotulo(X, 78, Texto);
    Result := TcxComboBox.Create(Self);
    Result.Parent := TabFechas;
    Result.SetBounds(X, 100, 160, 23);
    Result.Properties.DropDownListStyle := lsFixedList;
    for Opcion in Opciones do
      Result.Properties.Items.Add(Opcion);
    Result.ItemIndex := 0;
  end;

begin
  // La primera columna deja sitio al rótulo completo del cliente.
  Rotulo(COLUMNA_DESDE, 16, SCaptionVencimientoDesdeInformeCobros);
  FVtoDesde := TcxDateEdit.Create(Self);
  FVtoDesde.Parent := TabFechas;
  FVtoDesde.SetBounds(COLUMNA_DESDE, 38, 160, 23);
  Rotulo(COLUMNA_HASTA, 16, SCaptionVencimientoHastaInformeCobros);
  FVtoHasta := TcxDateEdit.Create(Self);
  FVtoHasta.Parent := TabFechas;
  FVtoHasta.SetBounds(COLUMNA_HASTA, 38, 160, 23);
  Rotulo(16, 78, SClienteInformeCobros);
  FtxtCliente := TcxTextEdit.Create(Self);
  FtxtCliente.Parent := TabFechas;
  FtxtCliente.SetBounds(16, 100, 125, 23);
  FtxtCliente.Properties.MaxLength := 20;
  Buscar := TcxButton.Create(Self);
  Buscar.Parent := TabFechas;
  Buscar.SetBounds(144, 100, 32, 25);
  Buscar.Caption := '...';
  Buscar.Hint := SCaptionBuscarClienteInformeCobros;
  Buscar.ShowHint := True;
  Buscar.OnClick := BuscarClienteCobros;
  FSituacionCobro := Lista(COLUMNA_DESDE, STextoSituacionComun,
    [SSituacionTodasInformeCobros, SSituacionPendienteInformeCobros,
     SSituacionVencidoInformeCobros, SSituacionDevueltoInformeCobros,
     SSituacionRemesadoInformeCobros]);
  FRemesaCobro := Lista(COLUMNA_HASTA, STextoRemesaComun,
    [SRemesaTodasInformeCobros, SConRemesaInformeCobros,
     SSinRemesaInformeCobros]);
  oEtiqueta := TcxLabel.Create(Self);
  oEtiqueta.Parent := TabFechas;
  oEtiqueta.AutoSize := False;
  oEtiqueta.SetBounds(16, 145, 606, 70);
  oEtiqueta.Properties.WordWrap := True;
  oEtiqueta.Caption := SLimiteHistoricoCobros;
end;

procedure TfrmPrintEfectosPago.CrearControlesPropios;
var
  lblDesde: TcxLabel;
  lblHasta: TcxLabel;
begin
  // FZ-ISSUE-2597: con la pantalla al 125 % la letra crecía y las
  // posiciones no, y un rótulo tapaba el final del otro.
  if TabFechas <> nil then
  begin
    FrgTipoFecha := TcxRadioGroup.Create(Self);
    FrgTipoFecha.Parent := TabFechas;
    FrgTipoFecha.Left := Escalar(190);
    FrgTipoFecha.Top := Escalar(12);
    FrgTipoFecha.Width := Escalar(155);
    FrgTipoFecha.Height := Escalar(116);
    FrgTipoFecha.Caption := SCaptionGrupoFecha;
    FrgTipoFecha.Properties.Items.Add.Caption := SCaptionFechaDocumento;
    FrgTipoFecha.Properties.Items.Add.Caption := SCaptionFechaValor;
    FrgTipoFecha.Properties.Items.Add.Caption :=
    SCaptionFechaVencimiento;
    FrgTipoFecha.ItemIndex := 2;
    FrgSituacion := TcxRadioGroup.Create(Self);
    FrgSituacion.Parent := TabFechas;
    FrgSituacion.Left := Escalar(355);
    FrgSituacion.Top := Escalar(12);
    FrgSituacion.Width := Escalar(150);
    FrgSituacion.Height := Escalar(140);
    FrgSituacion.Caption := SCaptionGrupoSituacion;
    FrgSituacion.Properties.Items.Add.Caption := SCaptionSituacionPagados;
    FrgSituacion.Properties.Items.Add.Caption :=
    SCaptionSituacionImpagados;
    FrgSituacion.Properties.Items.Add.Caption :=
    SCaptionSituacionPendientes;
    FrgSituacion.Properties.Items.Add.Caption := SCaptionSituacionTodos;
    FrgSituacion.ItemIndex := 3;
    lblDesde := TcxLabel.Create(Self);
    lblDesde.Parent := TabFechas;
    lblDesde.Transparent := True;
    lblDesde.Left := Escalar(16);
    lblDesde.Top := Escalar(132);
    lblDesde.Caption := SCaptionNumEfectoDesde;
    FtxtNumeroDesde := TcxTextEdit.Create(Self);
    FtxtNumeroDesde.Parent := TabFechas;
    FtxtNumeroDesde.Left := Escalar(16);
    FtxtNumeroDesde.Top := Escalar(154);
    FtxtNumeroDesde.Width := Escalar(160);
    lblHasta := TcxLabel.Create(Self);
    lblHasta.Parent := TabFechas;
    lblHasta.Transparent := True;
    lblHasta.Left := Escalar(190);
    lblHasta.Top := Escalar(132);
    lblHasta.Caption := SCaptionNumEfectoHasta;
    FtxtNumeroHasta := TcxTextEdit.Create(Self);
    FtxtNumeroHasta.Parent := TabFechas;
    FtxtNumeroHasta.Left := Escalar(190);
    FtxtNumeroHasta.Top := Escalar(154);
    FtxtNumeroHasta.Width := Escalar(160);
    FchkSoloTotales := TcxCheckBox.Create(Self);
    FchkSoloTotales.Parent := TabFechas;
    FchkSoloTotales.Left := Escalar(355);
    FchkSoloTotales.Top := Escalar(154);
    FchkSoloTotales.Width := Escalar(170);
    FchkSoloTotales.Caption := SCaptionMostrarSoloTotales;
  end;
  FclbTotales := CrearTabChecklist(STituloTotalesInformeEfectosPago,
    Format(SAyudaTotalesInformeEfectosPago, [MAX_NIVELES_TOTALES]), True);
  FclbTotales.OnClickCheck := TotalesClickCheck;
  CargarTotales;
  FclbTipos := CrearTabChecklist(STituloTiposInformeEfectosPago);
  CargarTiposEfecto;
  FclbSituaciones := CrearTabChecklist(
    STituloSituacionesInformeEfectosPago);
  CargarSituaciones;
  FclbBancos := CrearTabChecklist(STituloBancosInformeEfectosPago);
  CargarBancosRemesa;
end;

procedure TfrmPrintEfectosPago.CargarChecklist(AClb: TcxCheckListBox;
  const AOpciones: TOpcionesInformeEfectosPago);
var
  i: Integer;
  item: TcxCheckListBoxItem;
  sCod: string;
  sNom: string;
begin
  if AClb <> nil then
  begin
    AClb.Items.Clear;
    for i := 0 to Length(AOpciones) - 1 do
    begin
        sCod := AOpciones[i].Codigo;
        sNom := AOpciones[i].Nombre;
        item := AClb.Items.Add;
        if (sNom <> '') and (sNom <> sCod) then
          item.Text := sCod + ' - ' + sNom
        else
          item.Text := sCod;
        item.State := cbsUnchecked;
    end;
  end;
end;

procedure TfrmPrintEfectosPago.CargarTotales;

  procedure Agregar(const ACod, AEtiq: string; AMarcado: Boolean);
  var
    item: TcxCheckListBoxItem;
  begin
    item := FclbTotales.Items.Add;
    item.Text := ACod + ' - ' + AEtiq;
    if AMarcado then
      item.State := cbsChecked
    else
      item.State := cbsUnchecked;
  end;

begin
  if FclbTotales <> nil then
  begin
    FclbTotales.Items.Clear;
    Agregar('ALM', SCaptionAlmacenesInformeEfectosPago, False);
    Agregar('FECHA', SCaptionFechasInformeEfectosPago, False);
    Agregar('PRV', SCaptionProveedoresInformeEfectosPago, False);
    Agregar('BANCO', STituloBancosInformeEfectosPago, True);
    Agregar('ESTADO', STituloSituacionesInformeEfectosPago, False);
    Agregar('TEFE', STituloTiposInformeEfectosPago, False);
  end;
end;

procedure TfrmPrintEfectosPago.TotalesClickCheck(Sender: TObject;
  AIndex: Integer; APrevState, ANewState: TcxCheckBoxState);
var
  i: Integer;
  iMarcados: Integer;
begin
  // FZ-ISSUE-2601: el cuarto nivel se nombraba en la línea de selección
  // y el informe no agrupaba por él. Ya no se puede marcar.
  if (ANewState = cbsChecked) and (AIndex >= 0) and
     (AIndex < FclbTotales.Items.Count) then
  begin
    iMarcados := 0;
    for i := 0 to FclbTotales.Items.Count - 1 do
      if (i <> AIndex) and (FclbTotales.Items[i].State = cbsChecked) then
        Inc(iMarcados);
    if iMarcados >= MAX_NIVELES_TOTALES then
      FclbTotales.Items[AIndex].State := cbsUnchecked;
  end;
end;

procedure TfrmPrintEfectosPago.CargarTiposEfecto;
begin
  CargarChecklist(FclbTipos, FRepositorioEfectos.ListarTipos);
end;

procedure TfrmPrintEfectosPago.CargarSituaciones;
begin
  CargarChecklist(FclbSituaciones, FRepositorioEfectos.ListarSituaciones);
end;

procedure TfrmPrintEfectosPago.CargarBancosRemesa;
begin
  CargarChecklist(FclbBancos, FRepositorioEfectos.ListarBancos);
end;

function TfrmPrintEfectosPago.CSVTipos: string;
begin
  Result := SeleccionadosCSV(FclbTipos);
end;

function TfrmPrintEfectosPago.CSVSituaciones: string;
begin
  Result := SeleccionadosCSV(FclbSituaciones);
end;

function TfrmPrintEfectosPago.CSVBancos: string;
begin
  Result := SeleccionadosCSV(FclbBancos);
end;

function TfrmPrintEfectosPago.TextoNumero(AEdit: TcxTextEdit): string;
begin
  if AEdit <> nil then
    Result := Trim(AEdit.Text)
  else
    Result := '';
end;

function TfrmPrintEfectosPago.NivelesTotales: TArray<string>;
var
  i: Integer;
  sl: TStringList;
  sCsv: string;
begin
  sCsv := SeleccionadosCSV(FclbTotales);
  if sCsv = '' then
  begin
    SetLength(Result, 1);
    Result[0] := 'BANCO';
  end
  else
  begin
    sl := TStringList.Create;
    try
      sl.StrictDelimiter := True;
      sl.Delimiter := ',';
      sl.DelimitedText := sCsv;
      while sl.Count > MAX_NIVELES_TOTALES do
        sl.Delete(sl.Count - 1);
      SetLength(Result, sl.Count);
      for i := 0 to sl.Count - 1 do
        Result[i] := sl[i];
    finally
      FreeAndNil(sl);
    end;
  end;
end;

procedure TfrmPrintEfectosPago.DescribirSelecciones(
  AResumen: TResumenSeleccionesInforme);
begin
  inherited;
  if FEsCobros then
  begin
    AResumen.Anadir(SCorteInformeCobros, DateToStr(FechaHasta));
    AResumen.Anadir(SHistoricoInformeCobros, SLimiteHistoricoCobros);
    if FVtoDesde.Text <> '' then
      AResumen.Anadir(SCaptionVencimientoDesdeInformeCobros, FVtoDesde.Text);
    if FVtoHasta.Text <> '' then
      AResumen.Anadir(SCaptionVencimientoHastaInformeCobros, FVtoHasta.Text);
    AResumen.Anadir(STextoSituacionComun, FSituacionCobro.Text);
    AResumen.Anadir(STextoRemesaComun, FRemesaCobro.Text);
    if Trim(FtxtCliente.Text) <> '' then
      AResumen.Anadir(SColClienteInformeCobros, Trim(FtxtCliente.Text));
  end
  else
  begin
    AnadirOpcionRadio(AResumen, FrgTipoFecha);
    AnadirOpcionRadio(AResumen, FrgSituacion);
    if TextoNumero(FtxtNumeroDesde) <> '' then
      AResumen.Anadir(
        SCaptionNumEfectoDesde, TextoNumero(FtxtNumeroDesde));
    if TextoNumero(FtxtNumeroHasta) <> '' then
      AResumen.Anadir(
        SCaptionNumEfectoHasta, TextoNumero(FtxtNumeroHasta));
    AnadirCasilla(AResumen, FchkSoloTotales);
    // Sin niveles marcados la consulta totaliza por banco.
    AnadirMarcados(
      AResumen,
      STituloTotalesInformeEfectosPago,
      FclbTotales,
      STituloBancosInformeEfectosPago);
    AnadirMarcados(
      AResumen, STituloTiposInformeEfectosPago, FclbTipos);
    AnadirMarcados(
      AResumen, STituloSituacionesInformeEfectosPago, FclbSituaciones);
    AnadirMarcados(
      AResumen, STituloBancosInformeEfectosPago, FclbBancos);
  end;
end;

procedure TfrmPrintEfectosPago.preparar_consulta;
var
  criterios: TCriteriosInformeEfectosPago;
begin
  inherited;
  fxdsEfectosPago.DataSet := nil;
  if FEsCobros then
  begin
    if (Trim(FtxtCliente.Text) <> '') and
      not ExisteClienteCodigo(ConexionPrincipal, Trim(FtxtCliente.Text)) then
    begin
      ShowMessage_fza(Format(SErrorClienteInformeCobrosNoExiste,
        [Trim(FtxtCliente.Text)]));
      Abort;
    end;
    if (FVtoDesde.Date > 0) and (FVtoHasta.Date > 0) and
      (FVtoDesde.Date > FVtoHasta.Date) then
    begin
      ShowMessage_fza(SErrorIntervaloVencimientoInformeCobros);
      Abort;
    end;
    FResultadoEfectos := PrepararInformeCobrosPendientes(ConexionPrincipal,
      UbicacionSesion.Empresa, FtxtCliente.Text, FechaHasta, FVtoDesde.Date,
      FVtoHasta.Date, FSituacionCobro.ItemIndex, FRemesaCobro.ItemIndex);
  end
  else
  begin
    criterios.Empresa := UbicacionSesion.Empresa;
    criterios.FechaDesde := DateOf(FechaDesde);
    criterios.FechaHasta := DateOf(FechaHasta);
    criterios.Almacenes := CSVAlmacenes;
    criterios.Proveedores := CSVProveedores;
    criterios.Tipos := CSVTipos;
    criterios.Situaciones := CSVSituaciones;
    criterios.Bancos := CSVBancos;
    criterios.NumeroDesde := TextoNumero(FtxtNumeroDesde);
    criterios.NumeroHasta := TextoNumero(FtxtNumeroHasta);
    if FrgTipoFecha <> nil then
      criterios.TipoFecha := FrgTipoFecha.ItemIndex
    else
      criterios.TipoFecha := 2;
    if FrgSituacion <> nil then
      criterios.ModoSituacion := FrgSituacion.ItemIndex
    else
      criterios.ModoSituacion := 3;
    criterios.Niveles := NivelesTotales;
    if FRepositorioEfectos = nil then
      FRepositorioEfectos := CrearRepositorioInformeEfectosPagoUniDAC(
        ConexionPrincipal);
    FResultadoEfectos := FRepositorioEfectos.Preparar(criterios);
  end;
  fxdsEfectosPago.DataSet := FResultadoEfectos.DataSet;
  fxdsEfectosPago.UpdateBounds;
end;

procedure TfrmPrintEfectosPago.AfterReportLoaded;
begin
  inherited;
  fxdsEfectosPago.DataSet := FResultadoEfectos.DataSet;
  frxrprt1.DataSets.Clear;
  frxrprt1.DataSets.Add(fxdsEfectosPago);
  frxrprt1.OnBeforePrint := ReportBeforePrint;
  IncluirDetalleOcultoEnAcumulados;
  if FEsCobros then
    RotularInformeCobros
  else
    RotularFechaElegida;
end;

// El diseño es el del listado de pagos: su traducción ponía «Proveedor» y
// «Pagado» también en el de cobros (FZ-ISSUE-2533).
procedure TfrmPrintEfectosPago.InformeTraducido;
const
  // Datos que ya llegan traducidos: en chino necesitan su letra.
  DATOS: array[0..5] of string = ('MemoSituacion', 'MemoEfecto',
    'MemoBanco', 'MemoGrupo1', 'MemoGrupo2', 'MemoGrupo3');
var
  oDato: TfrxComponent;
  sNombre: string;
begin
  inherited;
  if FEsCobros then
    RotularInformeCobros
  else
  begin
    // La traducción del formato repone «Fecha vencimiento».
    RotularFechaElegida;
    for sNombre in DATOS do
    begin
      oDato := frxrprt1.FindObject(sNombre);
      if oDato is TfrxMemoView then
        AjustarFuenteDatoInforme(TfrxMemoView(oDato), STextoSituacionComun);
    end;
  end;
end;

procedure TfrmPrintEfectosPago.RotularInformeCobros;
var
  Indice: Integer;
  Objeto: TfrxComponent;

  procedure AjustarColumna(const Nombre: string; X, Ancho: Integer);
  var
    Vista: TfrxComponent;
  begin
    Vista := frxrprt1.FindObject(Nombre);
    if Vista is TfrxMemoView then
    begin
      Vista.Left := X;
      Vista.Width := Ancho;
    end;
  end;
  procedure PonerTexto(const ANombre, ATexto: string);
  var
    oComponente: TfrxComponent;
  begin
    oComponente := frxrprt1.FindObject(ANombre);
    if oComponente is TfrxMemoView then
    begin
      TfrxMemoView(oComponente).Memo.Text := ATexto;
      AjustarFuenteTextoInforme(TfrxMemoView(oComponente));
    end;
  end;
begin
  PonerTexto('MemoTitulo', STituloInformeCobros);
  PonerTexto('MemoFechaTitulo', SCorteInformeCobros + ' ' +
    DateToStr(FechaHasta));
  PonerTexto('MemoHPvdor', SCabeceraClienteInformeCobros);
  PonerTexto('MemoHPagado', SColCobradoInformeCobros);
  PonerTexto('MemoHPendiente', SColPendienteInformeCobros);
  PonerTexto('MemoHNro', SColNumeroEfectoInformeCobros);
  PonerTexto('MemoHDias', STextoDiasComun);
  PonerTexto('MemoHSituacion', STextoSituacionComun);
  Objeto := frxrprt1.FindObject('MemoSituacion');
  if Objeto is TfrxMemoView then
    AjustarFuenteDatoInforme(TfrxMemoView(Objeto),
      SSituacionPendienteInformeCobros);
  AjustarColumna('MemoHEfecto', 130, 82);
  AjustarColumna('MemoEfecto', 130, 82);
  AjustarColumna('MemoHAlm', 214, 34);
  AjustarColumna('MemoAlm', 214, 34);
  AjustarColumna('MemoHPvdor', 250, 44);
  AjustarColumna('MemoPvdor', 250, 44);
  AjustarColumna('MemoHSituacion', 296, 114);
  AjustarColumna('MemoSituacion', 296, 114);
  for Indice := 0 to frxrprt1.AllObjects.Count - 1 do
  begin
    Objeto := TfrxComponent(frxrprt1.AllObjects[Indice]);
    if (Objeto is TfrxMemoView) and (Objeto.Parent is TfrxMasterData) then
      TfrxMemoView(Objeto).Font.Size := 8;
  end;
end;

// FZ-ISSUE-431: el rótulo de la cabecera decía siempre «Fecha vencimiento»;
// ahora nombra la fecha por la que se filtra (documento, valor o
// vencimiento).
procedure TfrmPrintEfectosPago.RotularFechaElegida;
var
  oRotulo: TfrxComponent;
  sTexto: string;
begin
  oRotulo := frxrprt1.FindObject('MemoFechaTitulo');
  if (oRotulo is TfrxMemoView) and (FrgTipoFecha <> nil) then
  begin
    case FrgTipoFecha.ItemIndex of
      0: sTexto := STextoFechaDocumentoComun;
      1: sTexto := STextoFechaValorComun;
      2: sTexto := SFechaVencimientoEfectosPago;
    else
      sTexto := '';
    end;
    if sTexto <> '' then
    begin
      TfrxMemoView(oRotulo).Memo.Text := sTexto;
      AjustarFuenteTextoInforme(TfrxMemoView(oRotulo));
    end;
  end;
end;

// "Mostrar sólo totales" oculta MasterData1 y FastReport no acumula las
// bandas invisibles salvo con el indicador 1 de SUM (FZ-ISSUE-003).
procedure TfrmPrintEfectosPago.IncluirDetalleOcultoEnAcumulados;
const
  SReferenciaDetalle = ',MasterData1)';
  SReferenciaDetalleOculto = ',MasterData1,1)';
var
  iComponente: Integer;
  oMemo: TfrxMemoView;
begin
  for iComponente := 0 to frxrprt1.AllObjects.Count - 1 do
  begin
    if TObject(frxrprt1.AllObjects[iComponente]) is TfrxMemoView then
    begin
      oMemo := TfrxMemoView(frxrprt1.AllObjects[iComponente]);
      oMemo.Memo.Text := StringReplace(
        oMemo.Memo.Text, SReferenciaDetalle,
        SReferenciaDetalleOculto, [rfReplaceAll, rfIgnoreCase]);
    end;
  end;
end;

procedure TfrmPrintEfectosPago.ReportBeforePrint(
  Component: TfrxReportComponent);
var
  nivel: Integer;
  sNom: string;
begin
  ReportBeforePrintConQR(Component);
  if (Component.Name = 'MemoFecDoc') and Assigned(FResultadoEfectos) then
    Component.Visible := FResultadoEfectos.DataSet.FieldByName(
      'FECHA_DOCUMENTO_EFEC').AsDateTime > 0;
  if Component is TfrxBand then
  begin
    sNom := Component.Name;
    nivel := 0;
    if (Pos('GroupHeaderG', sNom) = 1) or
       (Pos('GroupFooterG', sNom) = 1) then
      nivel := StrToIntDef(Copy(sNom, Length(sNom), 1), 0);
    if (nivel >= 1) and (nivel <= 3) and
       (FResultadoEfectos <> nil) and FResultadoEfectos.DataSet.Active then
      TfrxBand(Component).Visible :=
        FResultadoEfectos.DataSet.FieldByName(
          Format('GRUPO%d_ETIQ', [nivel])).AsString <> ''
    else if sNom = 'MasterData1' then
      TfrxBand(Component).Visible :=
        (FchkSoloTotales = nil) or (not FchkSoloTotales.Checked);
  end;
end;

procedure TfrmPrintEfectosPago.ConstruirExcelNativo(
  AControl: TdxSpreadSheet);
var
  aGrupos, aImportes: TColumnasInformeTabular;
  iNivel, iNiveles: Integer;
  Selecciones: TArray<string>;
begin
  Selecciones := LineasResumenSelecciones;
  AControl.ClearAll;
  if FEsCobros then
  begin
    AnadirHojaInformeTabularExcel(AControl, FResultadoEfectos.DataSet,
      SHojaEfectosInformeCobros,
      [ColumnaInforme('IDENTIFICADOR_EFECTO', STextoEfectoComun, 1),
       ColumnaInforme('TIPO_EFECTO_EFEC', STextoTipoComun, 1),
       ColumnaInforme('CODIGO_ALM_EFEC', STextoAlmacenComun, 1),
       ColumnaInforme('CODIGO_PRV_EFEC', SColClienteInformeCobros, 1),
       ColumnaInforme('PROVEEDOR_EFEC', SColNombreClienteInformeCobros, 1),
       ColumnaInforme('SITUACION_EFEC', STextoSituacionComun, 1),
       ColumnaInforme('FECHA_FILTRO_EFEC', SCorteInformeCobros, 1),
       ColumnaInforme('FECHA_VENCIMIENTO_EFEC', STextoVencimientoComun, 1),
       ColumnaInforme('DIAS_EFEC', STextoDiasComun, 1, '%g'),
       ColumnaInforme('FECHA_DOCUMENTO_EFEC', STextoFechaDocumentoComun, 1),
       ColumnaInforme('FECHA_VALOR_EFEC', STextoFechaValorComun, 1),
       ColumnaInforme('IMPORTE_BRUTO_EFEC', SColBrutoInformeCobros, 1, '%n'),
       ColumnaInforme('IMPORTE_PAGADO_EFEC', SColCobradoInformeCobros, 1,
         '%n'),
       ColumnaInforme('IMPORTE_PENDIENTE_EFEC', SColPendienteInformeCobros,
         1, '%n'),
       ColumnaInforme('IMPORTE_COMPENSADO_EFEC', STextoCompensadoComun, 1, '%n'),
       ColumnaInforme('REMESA_EFEC', STextoRemesaComun, 1),
       ColumnaInforme('BANCO_REMESA_EFEC', STextoBancoRemesaComun, 1)],
      False, Caption, Selecciones);
    AnadirResumenInformeTabularExcel(AControl, FResultadoEfectos.DataSet,
      SHojaTotalesInformeCobros,
      [ColumnaInforme('GRUPO1_ETIQ', SColClienteInformeCobros, 2),
       ColumnaInforme('IMPORTE_PENDIENTE_EFEC', SColPendienteInformeCobros,
         1, '%n')],
      '', True, Selecciones);
  end
  else
  begin
    if (FchkSoloTotales = nil) or (not FchkSoloTotales.Checked) then
      AnadirHojaInformeTabularExcel(AControl, FResultadoEfectos.DataSet,
        SHojaEfectosPago,
        [ColumnaInforme('IDENTIFICADOR_EFECTO', STextoEfectoComun, 1),
         ColumnaInforme('TIPO_EFECTO_EFEC', STextoTipoComun, 1),
         ColumnaInforme('CODIGO_ALM_EFEC', STextoAlmacenComun, 1),
         ColumnaInforme('CODIGO_PRV_EFEC', STextoProveedorComun, 1),
         ColumnaInforme('PROVEEDOR_EFEC', STextoNombreProveedorComun, 1),
         ColumnaInforme('SITUACION_EFEC', STextoSituacionComun, 1),
         ColumnaInforme('FECHA_FILTRO_EFEC', STextoFechaSeleccionadaComun, 1),
         ColumnaInforme('FECHA_VENCIMIENTO_EFEC', STextoVencimientoComun, 1),
         ColumnaInforme('DIAS_EFEC', STextoDiasComun, 1, '%g'),
         ColumnaInforme('FECHA_DOCUMENTO_EFEC', STextoFechaDocumentoComun, 1),
         ColumnaInforme('FECHA_VALOR_EFEC', STextoFechaValorComun, 1),
         ColumnaInforme('IMPORTE_EFEC', STextoImporteComun, 1, '%n'),
         ColumnaInforme('IMPORTE_PAGADO_EFEC', STextoPagadoComun, 1, '%n'),
         ColumnaInforme('IMPORTE_PENDIENTE_EFEC', STextoPendienteComun, 1, '%n'),
         ColumnaInforme('IMPORTE_COMPENSADO_EFEC', STextoCompensadoComun, 1,
           '%n'),
         ColumnaInforme('REMESA_EFEC', STextoRemesaComun, 1),
         ColumnaInforme('BANCO_REMESA_EFEC', STextoBancoRemesaComun, 1)],
        False, Caption, Selecciones);
    aImportes :=
      [ColumnaInforme('IMPORTE_EFEC', STextoImporteComun, 1, '%n'),
       ColumnaInforme('IMPORTE_PAGADO_EFEC', STextoPagadoComun, 1, '%n'),
       ColumnaInforme('IMPORTE_PENDIENTE_EFEC', STextoPendienteComun, 1, '%n'),
       ColumnaInforme('IMPORTE_COMPENSADO_EFEC', STextoCompensadoComun, 1, '%n')];
    aGrupos := nil;
    iNiveles := Length(NivelesTotales);
    if iNiveles > 3 then
      iNiveles := 3;
    for iNivel := 1 to iNiveles do
    begin
      aGrupos := aGrupos + [ColumnaInforme(
        Format('GRUPO%d_ETIQ', [iNivel]),
        Format(SColumnaGrupoEfectosPago, [iNivel]), 2)];
      AnadirResumenInformeTabularExcel(AControl, FResultadoEfectos.DataSet,
        Format(STextoTotalesNivelDComun, [iNivel]), aGrupos + aImportes,
        '', True, Selecciones);
    end;
  end;
  AnadirSeleccionInformeExcel(AControl, Caption, Selecciones);
end;

end.
