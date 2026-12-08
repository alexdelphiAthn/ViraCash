{******************************************************************************}
{                                                                              }
{  Módulo:       inLibOperacionesCajaExcel                                     }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       24/09/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Construcción nativa DevExpress del listado de operaciones de caja: las    }
{    mismas columnas que el informe A4 de FastReport, con valores tipados      }
{    (fechas e importes como números) y el total del periodo.                  }
{******************************************************************************}
unit inLibOperacionesCajaExcel;

interface

uses
  Data.DB, dxSpreadSheet;

type
  TCabeceraListadoOperacionesCaja = record
    Empresa: string;
    Almacen: string;
    Caja: string;
    FechaDesde: TDateTime;
    FechaHasta: TDateTime;
  end;

function ScriptBaseOperacionesCajaExcel: string;

procedure ExportarOperacionesCajaExcel(
  AControl: TdxSpreadSheet;
  const ADatos: TDataSet;
  const ACabecera: TCabeceraListadoOperacionesCaja;
  const AResumen: TArray<string> = nil);

implementation

uses
  System.SysUtils, Vcl.Graphics,
  cxGraphics,
  dxSpreadSheetCore, dxSpreadSheetTypes, dxSpreadSheetStyles,
  dxSpreadSheetGraphics, dxCoreGraphics, dxHashUtils,
  inLibDevExcel,
  inLibHojaCalculoIntf, inLibHojaCalculoDevEx,
  inLibResumenSeleccionesHoja, inLibPersonalizarExcel;

const
  COL_OPERACION = 0;
  COL_FECHA = 1;
  COL_TIPO = 2;
  COL_EMPLEADO = 3;
  COL_CLIENTE = 4;
  COL_SERIE = 5;
  COL_FACTURA = 6;
  COL_CONCEPTO = 7;
  COL_IMPORTE = 8;
  COL_MAXIMA = COL_IMPORTE;
  COLOR_TITULO = $00664B32;
  COLOR_CABECERA = $00EEE9E4;
  COLOR_TOTALES = $00F4F1EE;
  FORMATO_IMPORTE = '#,##0.00" €";-#,##0.00" €"';
  FORMATO_FECHA_HORA = 'dd/mm/yyyy hh:mm';
  FORMATO_FECHA = 'dd/mm/yyyy';

resourcestring
  SNombreHojaOperacionesCaja = 'Operaciones de caja';
  STituloListadoOperacionesCaja = 'OPERACIONES DE CAJA';
  SEtiquetaPeriodoOperacionesCaja = 'Periodo:';
  SEtiquetaHastaOperacionesCaja = 'a';
  SEtiquetaUbicacionOperacionesCaja = 'Empresa / almacén / caja:';
  SColOperacionOperacionesCaja = 'Operación';
  SColFechaOperacionesCaja = 'Fecha';
  SColTipoOperacionesCaja = 'Tipo';
  SColEmpleadoOperacionesCaja = 'Empleado';
  SColClienteOperacionesCaja = 'Cliente';
  SColSerieOperacionesCaja = 'Serie';
  SColFacturaOperacionesCaja = 'Factura';
  SColConceptoOperacionesCaja = 'Concepto';
  SColImporteOperacionesCaja = 'Importe';
  SSinOperacionesCaja = 'Sin operaciones en el periodo';
  STotalOperacionesCaja = 'TOTAL (%d operaciones)';

type
  TExportadorOperacionesCajaExcel = class
  private
    FControl: TdxSpreadSheet;
    FDatos: TDataSet;
    FCabecera: TCabeceraListadoOperacionesCaja;
    FResumen: TArray<string>;
    FHoja: TdxSpreadSheetTableView;
    FFila: Integer;
    FFilaPrimerDato: Integer;
    FNumOperaciones: Integer;
    FTotal: Double;
    function CampoTexto(const ANombre: string): string;
    procedure ConfigurarColumnas;
    procedure EscribirCabeceraColumnas;
    procedure EscribirFecha(AFila, AColumna: Integer;
      AFecha: TDateTime; const AFormato: string);
    procedure EscribirImporte(AFila, AColumna: Integer; AValor: Double);
    procedure EscribirOperacion;
    procedure EscribirSinOperaciones;
    procedure EscribirTitulo;
    procedure EscribirTotales;
    procedure FormatearFila(AFila: Integer; AColor: TColor;
      ANegrita, ABordeSuperior, ABordeInferior: Boolean);
    procedure ProcesarDatos;
  public
    constructor Create(
      AControl: TdxSpreadSheet;
      const ADatos: TDataSet;
      const ACabecera: TCabeceraListadoOperacionesCaja);
    procedure Ejecutar;
  end;

constructor TExportadorOperacionesCajaExcel.Create(
  AControl: TdxSpreadSheet;
  const ADatos: TDataSet;
  const ACabecera: TCabeceraListadoOperacionesCaja);
begin
  inherited Create;
  FControl := AControl;
  FDatos := ADatos;
  FCabecera := ACabecera;
end;

function TExportadorOperacionesCajaExcel.CampoTexto(
  const ANombre: string): string;
var
  oCampo: TField;
begin
  Result := '';
  oCampo := FDatos.FindField(ANombre);
  if Assigned(oCampo) and not oCampo.IsNull then
    Result := Trim(oCampo.AsString);
end;

procedure TExportadorOperacionesCajaExcel.ConfigurarColumnas;
begin
  FHoja.Columns[COL_OPERACION].Size := 95;
  FHoja.Columns[COL_FECHA].Size := 120;
  FHoja.Columns[COL_TIPO].Size := 50;
  FHoja.Columns[COL_EMPLEADO].Size := 80;
  FHoja.Columns[COL_CLIENTE].Size := 90;
  FHoja.Columns[COL_SERIE].Size := 80;
  FHoja.Columns[COL_FACTURA].Size := 80;
  FHoja.Columns[COL_CONCEPTO].Size := 360;
  FHoja.Columns[COL_IMPORTE].Size := 110;
end;

procedure TExportadorOperacionesCajaExcel.EscribirCabeceraColumnas;
begin
  W(FHoja, FFila, COL_OPERACION, SColOperacionOperacionesCaja, True);
  W(FHoja, FFila, COL_FECHA, SColFechaOperacionesCaja, True, ssahCenter);
  W(FHoja, FFila, COL_TIPO, SColTipoOperacionesCaja, True, ssahCenter);
  W(FHoja, FFila, COL_EMPLEADO, SColEmpleadoOperacionesCaja, True);
  W(FHoja, FFila, COL_CLIENTE, SColClienteOperacionesCaja, True);
  W(FHoja, FFila, COL_SERIE, SColSerieOperacionesCaja, True);
  W(FHoja, FFila, COL_FACTURA, SColFacturaOperacionesCaja, True);
  W(FHoja, FFila, COL_CONCEPTO, SColConceptoOperacionesCaja, True);
  W(FHoja, FFila, COL_IMPORTE, SColImporteOperacionesCaja, True,
    ssahRight);
  FormatearFila(FFila, COLOR_CABECERA, True, True, True);
  Inc(FFila);
end;

procedure TExportadorOperacionesCajaExcel.EscribirFecha(
  AFila, AColumna: Integer; AFecha: TDateTime; const AFormato: string);
begin
  W(FHoja, AFila, AColumna, AFecha, False, ssahCenter);
  FHoja.Cells[AFila, AColumna].Style.DataFormat.FormatCode := AFormato;
end;

procedure TExportadorOperacionesCajaExcel.EscribirImporte(
  AFila, AColumna: Integer; AValor: Double);
begin
  W(FHoja, AFila, AColumna, AValor, False, ssahRight);
  FHoja.Cells[AFila, AColumna].Style.DataFormat.FormatCode :=
    FORMATO_IMPORTE;
end;

procedure TExportadorOperacionesCajaExcel.EscribirOperacion;
var
  oFecha: TField;
  oImporte: TField;
  dImporte: Double;
begin
  W(FHoja, FFila, COL_OPERACION,
    CampoTexto('NUMERO_OPERACION_OPCAJA'));
  oFecha := FDatos.FindField('FECHA_OPERACION_OPCAJA');
  if Assigned(oFecha) and not oFecha.IsNull then
    EscribirFecha(FFila, COL_FECHA, oFecha.AsDateTime, FORMATO_FECHA_HORA);
  W(FHoja, FFila, COL_TIPO,
    CampoTexto('TIPO_OPERACION_OPCAJA'), False, ssahCenter);
  W(FHoja, FFila, COL_EMPLEADO, CampoTexto('CODIGO_EMPLEADO_OPCAJA'));
  W(FHoja, FFila, COL_CLIENTE, CampoTexto('CODIGO_CLI_OPCAJA'));
  W(FHoja, FFila, COL_SERIE, CampoTexto('SERIE_FAC_OPCAJA'));
  // NUMERO_FAC_INF: vacio en los depositos sin factura (guardan '0').
  W(FHoja, FFila, COL_FACTURA, CampoTexto('NUMERO_FAC_INF'));
  W(FHoja, FFila, COL_CONCEPTO,
    CampoTexto('CONCEPTO_GASTO_INGRESO_OPCAJA'));
  dImporte := 0;
  oImporte := FDatos.FindField('IMPORTE_TOTAL_OPCAJA');
  if Assigned(oImporte) and not oImporte.IsNull then
    dImporte := oImporte.AsFloat;
  EscribirImporte(FFila, COL_IMPORTE, dImporte);
  FTotal := FTotal + dImporte;
  Inc(FNumOperaciones);
  Inc(FFila);
end;

procedure TExportadorOperacionesCajaExcel.EscribirSinOperaciones;
begin
  W(FHoja, FFila, COL_OPERACION, SSinOperacionesCaja, False, ssahCenter);
  Merge(FHoja, FFila, COL_OPERACION, COL_MAXIMA + 1, 1);
  FHoja.Cells[FFila, COL_OPERACION].Style.Font.Style := [fsItalic];
  PintarCuadro(FHoja, FFila, 0, FFila, COL_MAXIMA, sscbsThin);
  Inc(FFila);
end;

procedure TExportadorOperacionesCajaExcel.EscribirTitulo;
var
  oServicios: TServiciosHojaCalculo;
begin
  FFila := 1;
  W(FHoja, FFila, 0, STituloListadoOperacionesCaja, True);
  Merge(FHoja, FFila, 0, COL_MAXIMA + 1, 1);
  FHoja.Cells[FFila, 0].Style.Font.Size := 16;
  FHoja.Cells[FFila, 0].Style.Font.Color := clWhite;
  FormatearFila(FFila, COLOR_TITULO, True, False, False);
  Inc(FFila);
  W(FHoja, FFila, 0, SEtiquetaPeriodoOperacionesCaja, True);
  EscribirFecha(FFila, 1, FCabecera.FechaDesde, FORMATO_FECHA);
  W(FHoja, FFila, 2, SEtiquetaHastaOperacionesCaja, False, ssahCenter);
  EscribirFecha(FFila, 3, FCabecera.FechaHasta, FORMATO_FECHA);
  Inc(FFila);
  W(FHoja, FFila, 0, SEtiquetaUbicacionOperacionesCaja, True);
  Merge(FHoja, FFila, 0, 2, 1);
  W(FHoja, FFila, 2,
    FCabecera.Empresa + ' / ' + FCabecera.Almacen + ' / ' +
    FCabecera.Caja);
  Merge(FHoja, FFila, 2, 3, 1);
  Inc(FFila, 2);
  oServicios := CrearServiciosHojaCalculoDevExTabla(FHoja);
  FFila := EscribirResumenSeleccionesHoja(
    oServicios.Escritor, oServicios.Formateador, FFila, 0,
    FResumen);
end;

procedure TExportadorOperacionesCajaExcel.EscribirTotales;
begin
  W(FHoja, FFila, 0,
    Format(STotalOperacionesCaja, [FNumOperaciones]), True, ssahRight);
  Merge(FHoja, FFila, 0, COL_IMPORTE, 1);
  EscribirImporte(FFila, COL_IMPORTE, FTotal);
  FormatearFila(FFila, COLOR_TOTALES, True, True, True);
  Inc(FFila);
end;

procedure TExportadorOperacionesCajaExcel.FormatearFila(
  AFila: Integer; AColor: TColor;
  ANegrita, ABordeSuperior, ABordeInferior: Boolean);
var
  iColumna: Integer;
begin
  for iColumna := 0 to COL_MAXIMA do
  begin
    FHoja.CreateCell(AFila, iColumna);
    FHoja.Cells[AFila, iColumna].Style.Brush.BackgroundColor := AColor;
    if ANegrita then
      FHoja.Cells[AFila, iColumna].Style.Font.Style := [fsBold];
    if ABordeSuperior then
      FHoja.Cells[AFila, iColumna].Style.Borders[bTop].Style := sscbsThin;
    if ABordeInferior then
      FHoja.Cells[AFila, iColumna].Style.Borders[bBottom].Style :=
        sscbsThin;
  end;
end;

procedure TExportadorOperacionesCajaExcel.ProcesarDatos;
begin
  FNumOperaciones := 0;
  FTotal := 0;
  MarcarSeccionDocumentoExcel(FHoja, sdeTitulosLineas, FFila, FFila);
  EscribirCabeceraColumnas;
  FFilaPrimerDato := FFila;
  if Assigned(FDatos) and FDatos.Active and not FDatos.IsEmpty then
  begin
    FDatos.DisableControls;
    try
      FDatos.First;
      while not FDatos.Eof do
      begin
        EscribirOperacion;
        FDatos.Next;
      end;
      FDatos.First;
    finally
      FDatos.EnableControls;
    end;
    PintarCuadro(FHoja, FFilaPrimerDato, 0, FFila - 1, COL_MAXIMA,
      sscbsThin);
    MarcarFilasArticulosExcel(FHoja, FFilaPrimerDato, FFila - 1);
    MarcarSeccionDocumentoExcel(FHoja, sdeTotales, FFila, FFila);
    EscribirTotales;
  end
  else
    EscribirSinOperaciones;
end;

procedure TExportadorOperacionesCajaExcel.Ejecutar;
begin
  FControl.ClearAll;
  FHoja := FControl.AddSheet(
    SNombreHojaOperacionesCaja,
    TdxSpreadSheetTableView) as TdxSpreadSheetTableView;
  FHoja.BeginUpdate;
  try
    EscribirTitulo;
    ProcesarDatos;
    ConfigurarColumnas;
  finally
    FHoja.EndUpdate;
  end;
end;

procedure ExportarOperacionesCajaExcel(
  AControl: TdxSpreadSheet;
  const ADatos: TDataSet;
  const ACabecera: TCabeceraListadoOperacionesCaja;
  const AResumen: TArray<string>);
var
  oExportador: TExportadorOperacionesCajaExcel;
begin
  oExportador := TExportadorOperacionesCajaExcel.Create(
    AControl,
    ADatos,
    ACabecera);
  try
    oExportador.FResumen := AResumen;
    oExportador.Ejecutar;
  finally
    FreeAndNil(oExportador);
  end;
end;

function ScriptBaseOperacionesCajaExcel: string;
const
  CabeceraOperaciones = '''
    procedure EscribirCabecera;
    var
      Fila: Integer;
    begin
      Excel.EscribirEn('A2', 'OPERACIONES DE CAJA');
      Excel.EscribirEn('A3', 'Periodo:');
      Excel.EscribirEn('B3', Excel.DatoOrigen(3, 2));
      Excel.EscribirEn('C3', 'a');
      Excel.EscribirEn('D3', Excel.DatoOrigen(3, 4));
      Excel.FormatoEn('B3', 'dd/mm/yyyy');
      Excel.FormatoEn('D3', 'dd/mm/yyyy');
      Excel.EscribirEn('A4', 'Empresa / almacén / caja:');
      Excel.EscribirEn('C4', Excel.DatoOrigen(4, 3));
      for Fila := 5 to Excel.UltimaFilaOrigen do
        if Excel.EsFilaCabeceraOrigen(Fila) then
          EscribirFila(Fila); // Selección aplicada o aviso sin operaciones.

      // Anchos de las columnas en píxeles.
      Excel.AnchoColumna('A', 95);  // Operación
      Excel.AnchoColumna('B', 120); // Fecha
      Excel.AnchoColumna('C', 50);  // Tipo
      Excel.AnchoColumna('D', 80);  // Empleado
      Excel.AnchoColumna('E', 90);  // Cliente
      Excel.AnchoColumna('F', 80);  // Serie
      Excel.AnchoColumna('G', 80);  // Factura
      Excel.AnchoColumna('H', 360); // Concepto
      Excel.AnchoColumna('I', 110); // Importe
    end;
    ''';

  DetalleOperacion = '''
    procedure EscribirOperacion(Fila, Registro: Integer);
    var
      Importe: Double;
    begin
      Excel.EscribirValor(Fila, 1,
        Excel.TextoCampoOrigen('Operaciones',
          'NUMERO_OPERACION_OPCAJA', Registro));
      Excel.AlinearHorizontal(Fila, 1, 'izquierda');
      Excel.EscribirValor(Fila, 2,
        Excel.CampoOrigen('Operaciones', 'FECHA_OPERACION_OPCAJA', Registro));
      Excel.AlinearHorizontal(Fila, 2, 'centro');
      Excel.Formato(Fila, 2, 'dd/mm/yyyy hh:mm');
      Excel.EscribirValor(Fila, 3,
        Excel.TextoCampoOrigen('Operaciones', 'TIPO_OPERACION_OPCAJA',
          Registro));
      Excel.AlinearHorizontal(Fila, 3, 'centro');
      Excel.EscribirValor(Fila, 4,
        Excel.TextoCampoOrigen('Operaciones', 'CODIGO_EMPLEADO_OPCAJA',
          Registro));
      Excel.AlinearHorizontal(Fila, 4, 'izquierda');
      Excel.EscribirValor(Fila, 5,
        Excel.TextoCampoOrigen('Operaciones', 'CODIGO_CLI_OPCAJA', Registro));
      Excel.AlinearHorizontal(Fila, 5, 'izquierda');
      Excel.EscribirValor(Fila, 6,
        Excel.TextoCampoOrigen('Operaciones', 'SERIE_FAC_OPCAJA', Registro));
      Excel.AlinearHorizontal(Fila, 6, 'izquierda');
      Excel.EscribirValor(Fila, 7,
        Excel.TextoCampoOrigen('Operaciones', 'NUMERO_FAC_INF', Registro));
      Excel.AlinearHorizontal(Fila, 7, 'izquierda');
      Excel.EscribirValor(Fila, 8, Excel.TextoCampoOrigen('Operaciones',
        'CONCEPTO_GASTO_INGRESO_OPCAJA', Registro));
      Excel.AlinearHorizontal(Fila, 8, 'izquierda');
      Importe := 0;
      if Excel.TextoCampoOrigen('Operaciones', 'IMPORTE_TOTAL_OPCAJA',
        Registro) <> '' then
        Importe := Excel.CampoOrigen('Operaciones', 'IMPORTE_TOTAL_OPCAJA',
          Registro);
      Excel.EscribirValor(Fila, 9, Importe);
      Excel.AlinearHorizontal(Fila, 9, 'derecha');
      Excel.Formato(Fila, 9, '#,##0.00" €";-#,##0.00" €"');

      // Ejemplo: añade una columna J. Activa también su título más abajo.
      // Excel.EscribirValor(Fila, 10, 'Mi dato');
    end;
    ''';

  LineasOperaciones = '''
    procedure EscribirOperaciones;
    var
      Fila, Titulo, Primera, Ultima, Columna: Integer;
    begin
      Titulo := Excel.PrimeraFilaSeccionOrigen('TitulosLineas');
      if Titulo > 0 then
      begin
        Excel.EscribirValor(Titulo, 1, 'Operación');
        Excel.EscribirValor(Titulo, 2, 'Fecha');
        Excel.EscribirValor(Titulo, 3, 'Tipo');
        Excel.EscribirValor(Titulo, 4, 'Empleado');
        Excel.EscribirValor(Titulo, 5, 'Cliente');
        Excel.EscribirValor(Titulo, 6, 'Serie');
        Excel.EscribirValor(Titulo, 7, 'Factura');
        Excel.EscribirValor(Titulo, 8, 'Concepto');
        Excel.EscribirValor(Titulo, 9, 'Importe');
        for Columna := 1 to 9 do
          FormatearTitulo(Titulo, Columna, Columna);
        // Excel.EscribirValor(Titulo, 10, 'Mi columna');
        // FormatearTitulo(Titulo, 10, 8);
      end;
      Primera := Excel.PrimeraFilaArticulos;
      Ultima := Excel.UltimaFilaArticulos;
      if Primera > 0 then
        for Fila := Primera to Ultima do
          EscribirOperacion(Fila, Fila - Primera + 1);
    end;
    ''';

  TotalesOperaciones = '''
    procedure EscribirTotales;
    var
      Fila, Primera, Ultima: Integer;
    begin
      Fila := Excel.PrimeraFilaSeccionOrigen('Totales');
      Primera := Excel.PrimeraFilaArticulos;
      Ultima := Excel.UltimaFilaArticulos;
      if (Fila > 0) and (Primera > 0) then
      begin
        Excel.EscribirValor(Fila, 1,
          'TOTAL (' + IntToStr(Ultima - Primera + 1) + ' operaciones)');
        Excel.Formula(Fila, 9, '=SUM(I' + IntToStr(Primera) +
          ':I' + IntToStr(Ultima) + ')');
        Excel.AlinearHorizontal(Fila, 9, 'derecha');
        Excel.Formato(Fila, 9, '#,##0.00" €";-#,##0.00" €"');
      end;
    end;
    ''';
var
  oProcedimientos: TProcedimientosScriptExcel;
begin
  oProcedimientos.Cabecera := CabeceraOperaciones;
  oProcedimientos.Articulo := DetalleOperacion;
  oProcedimientos.Lineas := LineasOperaciones;
  oProcedimientos.Totales := TotalesOperaciones;
  Result := StringReplace(ScriptBaseExcel(oProcedimientos),
    '      EscribirLineas;', '      EscribirOperaciones;', []);
end;

end.
