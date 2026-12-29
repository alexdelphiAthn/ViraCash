{******************************************************************************}
{                                                                              }
{  Módulo: inMtoModalImpComparativaVentas                                      }
{    Tipo: Informe de gestión                                                  }
{   Fecha: 07/11/2026                                                          }
{   Autor: Alejandro Laorden Hidalgo                                           }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{                                                                              }
{******************************************************************************}
unit inMtoModalImpComparativaVentas;

interface

uses
  System.Classes, Vcl.Controls, Data.DB, Datasnap.DBClient,
  cxCalendar, cxDropDownEdit, cxButtons, frxClass, frxDBSet,
  inMtoModalImpMultiFiltro, inLibComparativaVentasIntf,
  inLibResumenSeleccionesInforme;

type
  TfrmPrintComparativaVentas = class(TfrmPrintMultiFiltro)
  private
    FInicializado: Boolean;
    FDesdeAnterior: TcxDateEdit;
    FHastaAnterior: TcxDateEdit;
    FCriterio: TcxComboBox;
    FTemporadasP1: TFiltroChecklist;
    FTemporadasP2: TFiltroChecklist;
    FDatos: TClientDataSet;
    FDatosInforme: TfrxDBDataset;
    FFiltro: TFiltroComparativaVentas;
    procedure CrearControles;
    procedure ExportarExcelComparativa(Sender: TObject);
    procedure AplicarAnioAnterior(Sender: TObject);
    function LeerFiltro: TFiltroComparativaVentas;
    procedure ConsultarPeriodos(out AActual, AAnterior:
      TVentasDiariasComparativa);
  protected
    procedure ValidarFiltro(const AFiltro: TFiltroComparativaVentas);
    procedure InicializarFiltros; override;
    function FiltrosUsados: TFiltrosReport; override;
    function AbarcaTodasLasEmpresas: Boolean; override;
    procedure DescribirSelecciones(
      AResumen: TResumenSeleccionesInforme); override;
  public
    procedure SeleccionarComparacion(ADesde, AHasta: TDateTime);
    procedure preparar_consulta; override;
    procedure AfterReportLoaded; override;
  end;

implementation

uses
  inLibMsgInformesCliente,
  System.SysUtils, System.DateUtils, System.Variants, System.Math,
  System.Threading, inLibVentanaEspera,
  cxLabel, cxTextEdit, cxEdit,
  inLibComparativaVentas, inLibComparativaVentasInforme,
  inLibInformeTabular, inLibFiltroUsuario,
  UniDataComparativaVentasRepositorio;

{$R *.dfm}

function TfrmPrintComparativaVentas.FiltrosUsados: TFiltrosReport;
begin
  Result := [frFechas, frAlmacenes, frFamilias, frProveedores, frArticulos];
end;

// FZ-ISSUE-2236: como los demás informes de Almacén, suma las empresas que
// el usuario puede consultar y deja elegirlas.
function TfrmPrintComparativaVentas.AbarcaTodasLasEmpresas: Boolean;
begin
  Result := True;
end;

procedure TfrmPrintComparativaVentas.CrearControles;
var
  oEtiqueta: TcxLabel;
  oBoton: TcxButton;
  eCriterio: TCriterioComparativaVentas;
begin
  oEtiqueta := TcxLabel.Create(Self);
  oEtiqueta.Parent := TabFechas;
  oEtiqueta.Transparent := True;
  oEtiqueta.SetBounds(220, 12, 200, 20);
  oEtiqueta.Caption := SInformeSegundoDesdeHasta;
  FDesdeAnterior := TcxDateEdit.Create(Self);
  FDesdeAnterior.Parent := TabFechas;
  FDesdeAnterior.SetBounds(220, 36, 140, 24);
  FHastaAnterior := TcxDateEdit.Create(Self);
  FHastaAnterior.Parent := TabFechas;
  FHastaAnterior.SetBounds(370, 36, 140, 24);
  oBoton := TcxButton.Create(Self);
  oBoton.Parent := TabFechas;
  oBoton.SetBounds(220, 76, 290, 28);
  oBoton.Caption := SInformeAnioAnterior;
  oBoton.OnClick := AplicarAnioAnterior;
  FCriterio := TcxComboBox.Create(Self);
  FCriterio.Parent := TabFechas;
  FCriterio.SetBounds(220, 124, 380, 24);
  FCriterio.Properties.DropDownListStyle := lsFixedList;
  for eCriterio := Low(TCriterioComparativaVentas) to
    High(TCriterioComparativaVentas) do
    FCriterio.Properties.Items.Add(NombreCriterioComparativa(eCriterio));
  FCriterio.ItemIndex := Ord(ccvFacturadoConImpuestos);
  oEtiqueta := TcxLabel.Create(Self);
  oEtiqueta.Parent := TabFechas;
  oEtiqueta.Transparent := True;
  oEtiqueta.AutoSize := False;
  oEtiqueta.SetBounds(220, 166,
    Max(200, TabFechas.ClientWidth - 236),
    Max(140, TabFechas.ClientHeight - 182));
  oEtiqueta.Anchors := [akLeft, akTop, akRight, akBottom];
  oEtiqueta.Properties.WordWrap := True;
  oEtiqueta.Caption :=
    SInformeAyudaComparacion + sLineBreak +
    SInformeAyudaCaja;
  AplicarAnioAnterior(nil);
end;

procedure TfrmPrintComparativaVentas.InicializarFiltros;
begin
  inherited;
  if not FInicializado then
  begin
    CrearControles;
    FTemporadasP1 := CrearFiltroTemporadas(SInformeTemporadaP1);
    FTemporadasP2 := CrearFiltroTemporadas(SInformeTemporadaP2);
    btnExcel.OnClick := ExportarExcelComparativa;
    FDatos := TClientDataSet.Create(Self);
    FDatosInforme := TfrxDBDataset.Create(Self);
    FDatosInforme.Name := 'fxdsComparativa';
    FDatosInforme.UserName := 'Comparativa';
    FDatosInforme.DataSet := FDatos;
    CrearInformeTabular(frxReportOrigen, FDatosInforme,
      SInformeComparativa, ColumnasComparativaInforme);
    frxrprt1.AssignAll(frxReportOrigen);
    FInicializado := True;
  end;
end;

procedure TfrmPrintComparativaVentas.ExportarExcelComparativa(
  Sender: TObject);
begin
  ExportarExcelTabular(FDatos, SInformeComparativa,
    'Comparativa_ventas.xlsx', ColumnasComparativaInforme);
end;

procedure TfrmPrintComparativaVentas.SeleccionarComparacion(
  ADesde, AHasta: TDateTime);
begin
  FDesdeAnterior.Date := ADesde;
  FHastaAnterior.Date := AHasta;
end;

procedure TfrmPrintComparativaVentas.AplicarAnioAnterior(Sender: TObject);
begin
  FDesdeAnterior.Date := IncYear(DteDesde.Date, -1);
  FHastaAnterior.Date := IncYear(DteHasta.Date, -1);
end;

function TfrmPrintComparativaVentas.LeerFiltro: TFiltroComparativaVentas;
begin
  Result := Default(TFiltroComparativaVentas);
  Result.Desde := FechaDesde;
  Result.Hasta := FechaHasta;
  if VarIsNull(FDesdeAnterior.EditValue) or
     VarIsNull(FHastaAnterior.EditValue) then
  begin
    TabFechas.PageControl.ActivePage := TabFechas;
    if FDesdeAnterior.CanFocus then FDesdeAnterior.SetFocus;
    raise EcxEditValidationError.Create(SInformeIndicarSegundo);
  end;
  Result.DesdeAnterior := FDesdeAnterior.Date;
  Result.HastaAnterior := FHastaAnterior.Date;
  Result.Empresa := CSVEmpresas;
  if Result.Empresa = '' then
    Result.Empresa := UbicacionSesion.Empresa;
  // La empresa ya limita la consulta. Sin almacenes marcados, tampoco se
  // pierden las facturas que no tienen almacén.
  Result.Almacenes := CSVAlmacenesMarcados;
  if Result.Almacenes = '' then
    Result.Almacenes := AlmacenRestringido(ContextoSesion, ParametrosApp);
  Result.Familias := CSVFamilias;
  Result.Articulos := CSVArticulos;
  Result.Proveedores := CSVProveedores;
  Result.Temporadas := CSVDe(FTemporadasP1);
  Result.TemporadasAnteriores := CSVDe(FTemporadasP2);
  Result.Criterio := TCriterioComparativaVentas(FCriterio.ItemIndex);
  ValidarFiltro(Result);
end;

procedure TfrmPrintComparativaVentas.ValidarFiltro(
  const AFiltro: TFiltroComparativaVentas);
var
  Editor: TcxDateEdit;
begin
  try
    ValidarComparativaVentas(AFiltro);
  except
    on E: EArgumentException do
    begin
      // FZ-ISSUE-871: entrada de datos, no fallo interno de la aplicacion.
      Editor := FDesdeAnterior;
      if (Trunc(AFiltro.Desde) <= 0) or
         (Trunc(AFiltro.Hasta) <= 0) or
         (Trunc(AFiltro.Hasta) < Trunc(AFiltro.Desde)) or
         (DaysBetween(AFiltro.Desde, AFiltro.Hasta) > 3660) then
        Editor := DteDesde;
      if Assigned(TabFechas) then
        TabFechas.PageControl.ActivePage := TabFechas;
      if Assigned(Editor) and Editor.CanFocus then Editor.SetFocus;
      raise EcxEditValidationError.Create(E.Message);
    end;
  end;
end;

procedure TfrmPrintComparativaVentas.preparar_consulta;
var
  oActual, oAnterior: TVentasDiariasComparativa;
begin
  inherited;
  FFiltro := LeerFiltro;
  ConsultarPeriodos(oActual, oAnterior);
  CargarComparativaInforme(FDatos,
    CalcularComparativaVentas(FFiltro, oActual, oAnterior));
end;

procedure TfrmPrintComparativaVentas.ConsultarPeriodos(
  out AActual, AAnterior: TVentasDiariasComparativa);
var
  oRepositorio: IRepositorioComparativaVentas;
  oVentana: IVentanaEspera;
  oTarea: ITask;
  aVentasActual, aVentasAnterior: TVentasDiariasComparativa;
  Filtro: TFiltroComparativaVentas;
  sError: string;
begin
  Filtro := FFiltro;
  oRepositorio := CrearRepositorioComparativaVentas(ConexionPrincipal);
  oVentana := CrearVentanaProcesoSegundoPlano(
    BoundsRect, CurrentPPI, SInformeComparativa);
  oVentana.Mostrar(SInformeComparativa);
  oVentana.PermitirCancelar(True);
  try
    oTarea := TTask.Run(
      procedure
      begin
        try
          aVentasActual := oRepositorio.Consultar(Filtro, Filtro.Desde,
            Filtro.Hasta);
          aVentasAnterior := oRepositorio.Consultar(Filtro,
            Filtro.DesdeAnterior, Filtro.HastaAnterior, pcvSegundo);
        except
          on E: Exception do
            sError := E.ClassName + ': ' + E.Message;
        end;
      end);
    try
      EsperarTareaAtendiendoMensajes(oTarea,
        procedure
        begin
          if oVentana.Cancelado then
            oRepositorio.Cancelar;
        end);
    finally
      EsperarTareaAtendiendoMensajes(oTarea);
    end;
    if oVentana.Cancelado then
      Abort;
    if sError <> '' then
      raise Exception.Create(sError);
    AActual := aVentasActual;
    AAnterior := aVentasAnterior;
  finally
    oVentana.Ocultar;
  end;
end;

procedure TfrmPrintComparativaVentas.AfterReportLoaded;
var
  oTitulo: TfrxComponent;
begin
  inherited;
  frxrprt1.EngineOptions.UseGlobalDataSetList := False;
  frxrprt1.EnabledDataSets.Clear;
  frxrprt1.EnabledDataSets.Add(FDatosInforme);
  frxrprt1.DataSets.Clear;
  frxrprt1.DataSets.Add(FDatosInforme);
  oTitulo := frxrprt1.FindObject('TituloTabla');
  if oTitulo is TfrxMemoView then
    TfrxMemoView(oTitulo).Text := SInformeTituloComparativa +
      NombreCriterioComparativa(FFiltro.Criterio);
end;

procedure TfrmPrintComparativaVentas.DescribirSelecciones(
  AResumen: TResumenSeleccionesInforme);
begin
  inherited;
  DescribirFiltro(AResumen, FTemporadasP1);
  DescribirFiltro(AResumen, FTemporadasP2);
  // Con varias empresas ya las enumera el resumen común.
  if not VariasEmpresas then
    AResumen.Anadir(SInformeEmpresa, FFiltro.Empresa);
  AResumen.Anadir(SInformeSegundoPeriodo, DateToStr(FFiltro.DesdeAnterior) +
    ' - ' + DateToStr(FFiltro.HastaAnterior));
  AResumen.Anadir(SInformeCriterio,
    NombreCriterioComparativa(FFiltro.Criterio));
  AResumen.Anadir(SInformeComparacion, SInformeDiasPosicion);
  AResumen.Anadir(SInformeVariacion, SInformeFormulaVariacion);
  if FFiltro.Criterio = ccvIngresosCaja then
    AResumen.Anadir(SInformeAlcanceCaja,
      SInformeCobrosNetos);
end;

end.
