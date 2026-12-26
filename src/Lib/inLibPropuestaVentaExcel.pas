unit inLibPropuestaVentaExcel;

interface

uses
  inLibCalculoVenta;

procedure GuardarPropuestaVenta(const Ruta: string; const Plan: TPlanVenta;
  const Articulos: TArticulosVenta);

implementation

uses
  System.SysUtils, Vcl.Graphics, dxSpreadSheet, dxSpreadSheetCore,
  dxSpreadSheetTypes, dxSpreadSheetStyles, dxSpreadSheetGraphics,
  dxCoreGraphics, dxHashUtils, inLibDevExcel;

procedure EscribirEtapa(Hoja: TdxSpreadSheetTableView; Etapa: Integer;
  const Plan: TPlanVenta; const Articulos: TArticulosVenta);
const
  Titulos: array[0..20] of string = ('Aplicar', 'Articulo', 'SKU',
    'Descripcion', 'P. origen', 'Salida actual', 'Final actual',
    'Salida nueva', 'Dto nuevo', 'Final nuevo', '% dto nuevo',
    'Temporada', 'Proveedor', 'Nombre proveedor', 'Referencia', 'Marca',
    'Entradas', 'Salidas', 'Stock', 'Margen', 'Salidas del periodo');
var
  Fila, I: Integer;
  A: TArticuloVenta;
  Nuevo, Salida: Currency;
  Titulo: string;
begin
  Hoja.BeginUpdate;
  try
    Titulo := 'ViraCash   /   ' + Plan.Origen + '  →  ' + Plan.Destino;
    if Plan.Rebajas then
      Titulo := Titulo + '     ' + DateToStr(Plan.Etapas[Etapa].Desde) +
        '  a  ' + DateToStr(Plan.Etapas[Etapa].Hasta);
    WTexto(Hoja, 0, 0, Titulo);
    Merge(Hoja, 0, 0, Length(Titulos), 1);
    Hoja.Cells[0, 0].Style.Font.Size := 13;
    for I := Low(Titulos) to High(Titulos) do
    begin
      W(Hoja, 2, I, Titulos[I], True);
      Hoja.Cells[2, I].Style.Brush.BackgroundColor := $00564712;
      Hoja.Cells[2, I].Style.Font.Color := clWhite;
      Hoja.Columns[I].Size := 112;
    end;
    Hoja.Columns[1].Size := 150;
    Hoja.Columns[2].Size := 210;
    Hoja.Columns[3].Size := 300;
    Hoja.Columns[11].Size := 192;
    Hoja.Columns[13].Size := 240;
    Hoja.Columns[14].Size := 160;
    Hoja.Columns[20].Size := 170;
    Hoja.Columns[20].Visible := Plan.Rebajas;
    Fila := 3;
    for A in Articulos do
      if A.Marcado and A.Valido(Plan) then
      begin
        A.ImportesPropuesta(Plan, Etapa, Salida, Nuevo);
        WTexto(Hoja, Fila, 0, 'S');
        WTexto(Hoja, Fila, 1, A.Articulo);
        WTexto(Hoja, Fila, 2, A.Unidad);
        WTexto(Hoja, Fila, 3, A.Nombre);
        W(Hoja, Fila, 4, A.Salida);
        if A.HayDestino then
        begin
          W(Hoja, Fila, 5, A.SalidaDestino);
          W(Hoja, Fila, 6, A.Actual);
        end;
        W(Hoja, Fila, 7, Salida);
        W(Hoja, Fila, 8, Salida - Nuevo);
        W(Hoja, Fila, 9, Nuevo);
        W(Hoja, Fila, 10, PorcentajeDto(Salida, Nuevo));
        WTexto(Hoja, Fila, 11, A.Temporada);
        WTexto(Hoja, Fila, 12, A.CodigoProveedor);
        WTexto(Hoja, Fila, 13, A.Proveedor);
        WTexto(Hoja, Fila, 14, A.RefProveedor);
        WTexto(Hoja, Fila, 15, A.Marca);
        W(Hoja, Fila, 16, A.Entradas);
        W(Hoja, Fila, 17, A.Salidas);
        W(Hoja, Fila, 18, A.Stock);
        WTexto(Hoja, Fila, 19, A.Margen(Nuevo));
        if Plan.Rebajas then
          W(Hoja, Fila, 20, A.SalidasEtapa[Etapa]);
        for I := 4 to 9 do
          Hoja.CreateCell(Fila, I).Style.DataFormat.FormatCode :=
            '#,##0.00" €"';
        Inc(Fila);
      end;
  finally
    Hoja.EndUpdate;
  end;
end;

procedure GuardarPropuestaVenta(const Ruta: string; const Plan: TPlanVenta;
  const Articulos: TArticulosVenta);
var
  Libro: TdxSpreadSheet;
  I: Integer;
  Nombre: string;
begin
  Plan.Validar;
  Libro := TdxSpreadSheet.Create(nil);
  try
    Libro.ClearAll;
    for I := 1 to MaxEtapas do
      if Plan.Etapas[I].Activa then
      begin
        Nombre := 'Tarifa';
        if Plan.Rebajas then
          Nombre := 'Rebaja ' + I.ToString;
        EscribirEtapa(Libro.AddSheet(Nombre,
          TdxSpreadSheetTableView) as TdxSpreadSheetTableView,
          I, Plan, Articulos);
      end;
    Libro.SaveToFile(Ruta);
  finally
    Libro.Free;
  end;
end;

end.
