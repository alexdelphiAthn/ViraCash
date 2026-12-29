unit inLibAnalisisArticuloIA;

interface

type
  TAnalisisArticuloIA = record
    Articulo, Sku, Tarifa, Unidad: string;
    Precio, Stock, Reciente, Anterior: Double;
    Hoy: TDateTime;
    ConImpuestos, HayPrecio, HayVentas, CajaRestringida: Boolean;
    function Resumen: string;
    function Sugerencia: string;
  end;

  TFiltroCatalogoIA = record
    Empresa, Almacen, Caja: string;
    Hoy: TDateTime;
    Dias: Integer;
    StockMinimo, VentasMaximas: Double;
    function Periodos: string;
    function Criterio: string;
  end;

  TGrupoCatalogoIA = (gcLanzamiento, gcDevoluciones, gcSinMovimiento,
    gcReactivar, gcSegundaUnidad, gcComplemento, gcRevisar);

  TCandidatoIA = record
    Codigo, Nombre, Unidad: string;
    Stock, Vendido, Anterior, Devuelto: Double;
    Alta: TDateTime;
    function Descuento(const AFiltro: TFiltroCatalogoIA): Integer;
    function Grupo(const AFiltro: TFiltroCatalogoIA): TGrupoCatalogoIA;
  end;

  TCatalogoIA = record
    Filtro: TFiltroCatalogoIA;
    Filas: TArray<TCandidatoIA>;
    function Activables: TCatalogoIA;
    function MismoLote(const AOtro: TCatalogoIA): Boolean;
    function ResumenLote: string;
    function Resumen: string;
  end;

function OfertaCatalogoIA(AGrupo: TGrupoCatalogoIA): string;

implementation

uses
  System.SysUtils, System.Math;

function CantidadIA(AValor: Double): string;
begin
  Result := FormatFloat('0.####', AValor);
end;

function TFiltroCatalogoIA.Periodos: string;
begin
  Result := Format('%s a %s frente a %s a %s',
    [DateToStr(Hoy - Dias), DateToStr(Hoy - 1),
    DateToStr(Hoy - 2 * Dias), DateToStr(Hoy - Dias - 1)]);
end;

function TFiltroCatalogoIA.Criterio: string;
begin
  Result := 'Stock mínimo ' + CantidadIA(StockMinimo) +
    ' · Ventas máximas ' + CantidadIA(VentasMaximas) + ' en ' +
    IntToStr(Dias) + ' días completos · Variantes agrupadas por artículo';
end;

function TCandidatoIA.Grupo(
  const AFiltro: TFiltroCatalogoIA): TGrupoCatalogoIA;
begin
  if AFiltro.Caja <> '' then
    Result := gcRevisar
  else if (Devuelto > 0) and (Devuelto * 2 >= Vendido) then
    Result := gcDevoluciones
  else if Alta >= AFiltro.Hoy - AFiltro.Dias then
    Result := gcLanzamiento
  else if (Vendido <= 0) and (Anterior <= 0) then
    Result := gcSinMovimiento
  else if (Vendido >= Stock) or (Stock <= 0) then
    Result := gcRevisar
  else if not SameText(Trim(Unidad), 'Uds') or (Stock < 2) then
    Result := gcComplemento
  else if Vendido < Anterior then
    Result := gcReactivar
  else
    Result := gcSegundaUnidad;
end;

function OfertaCatalogoIA(AGrupo: TGrupoCatalogoIA): string;
begin
  case AGrupo of
    gcLanzamiento: Result := 'Alta reciente · destacar como novedad';
    gcDevoluciones: Result := 'Revisar devoluciones antes de promocionar';
    gcSinMovimiento: Result := 'Sin ventas registradas · exposición destacada';
    gcReactivar: Result := 'Ventas a la baja · 2.ª unidad al 20 % de dto.';
    gcSegundaUnidad: Result := 'Poca salida · 2.ª unidad al 10 % de dto.';
    gcComplemento: Result := 'Venta cruzada con un producto complementario';
  else
    Result := 'Revisar cobertura y alcance antes de promocionar';
  end;
end;

function TCandidatoIA.Descuento(
  const AFiltro: TFiltroCatalogoIA): Integer;
begin
  case Grupo(AFiltro) of
    gcReactivar: Result := 20;
    gcSegundaUnidad: Result := 10;
  else
    Result := 0;
  end;
end;

function TCatalogoIA.Activables: TCatalogoIA;
var
  Fila: TCandidatoIA;
  N: Integer;
begin
  Result := Default(TCatalogoIA);
  Result.Filtro := Filtro;
  SetLength(Result.Filas, Length(Filas));
  N := 0;
  for Fila in Filas do
    if Fila.Descuento(Filtro) > 0 then
    begin
      Result.Filas[N] := Fila;
      Inc(N);
    end;
  SetLength(Result.Filas, N);
end;

function TCatalogoIA.MismoLote(const AOtro: TCatalogoIA): Boolean;
var
  I: Integer;
  A, B: TCandidatoIA;
begin
  Result := (Length(Filas) > 0) and (Length(Filas) = Length(AOtro.Filas))
    and (Filtro.Empresa <> '') and (Filtro.Empresa = AOtro.Filtro.Empresa)
    and (Filtro.Almacen = AOtro.Filtro.Almacen) and (Filtro.Caja = '')
    and (AOtro.Filtro.Caja = '') and (Filtro.Hoy = AOtro.Filtro.Hoy)
    and (Filtro.StockMinimo = AOtro.Filtro.StockMinimo)
    and (Filtro.VentasMaximas = AOtro.Filtro.VentasMaximas)
    and (Filtro.Dias = AOtro.Filtro.Dias);
  I := 0;
  while Result and (I < Length(Filas)) do
  begin
    A := Filas[I];
    B := AOtro.Filas[I];
    Result := (Trim(A.Codigo) <> '') and (A.Codigo = B.Codigo) and
      (A.Nombre = B.Nombre) and (A.Unidad = B.Unidad) and
      (A.Stock = B.Stock) and (A.Vendido = B.Vendido) and
      (A.Anterior = B.Anterior) and (A.Devuelto = B.Devuelto) and
      (A.Descuento(Filtro) > 0) and
      (A.Descuento(Filtro) = B.Descuento(AOtro.Filtro));
    Inc(I);
  end;
end;

function TCatalogoIA.ResumenLote: string;
var
  Fila: TCandidatoIA;
  Diez, Veinte: Integer;
begin
  Diez := 0;
  Veinte := 0;
  for Fila in Filas do
    case Fila.Descuento(Filtro) of
      10: Inc(Diez);
      20: Inc(Veinte);
    end;
  Result := '';
  if Diez + Veinte > 0 then
  begin
    Result := Format('Lote TPV de %d artículos · %s a %s, ambos incluidos',
      [Diez + Veinte, DateToStr(Filtro.Hoy), DateToStr(Filtro.Hoy + 6)]);
    if Diez > 0 then
      Result := Result + sLineBreak + Format('10 %% en la segunda unidad ' +
        '· %d artículos', [Diez]);
    if Veinte > 0 then
      Result := Result + sLineBreak + Format('20 %% en la segunda unidad ' +
        '· %d artículos', [Veinte]);
    Result := Result + sLineBreak + 'Todas las variantes. Se combinan ' +
      'referencias del mismo grupo y se descuenta la más barata de cada ' +
      'pareja. El TPV elige el mayor descuento total entre campañas.';
  end;
end;

function TCatalogoIA.Resumen: string;
var
  Totales: array[TGrupoCatalogoIA] of Integer;
  Grupo: TGrupoCatalogoIA;
  Fila: TCandidatoIA;
  I: Integer;
  Codigo: string;
begin
  Result := Format('%d artículos coinciden. ', [Length(Filas)]) +
    Filtro.Criterio + sLineBreak + Filtro.Periodos + '.' + sLineBreak +
    'Stock físico de la empresa en almacenes permitidos. Ventas ' +
    'positivas facturadas. Las devoluciones se cuentan aparte.';
  if Filtro.Caja <> '' then
    Result := Result + sLineBreak + 'Ventas restringidas por caja. ' +
      'Comprueba el conjunto del almacén antes de proponer descuentos.';
  if Length(Filas) > 0 then
  begin
    FillChar(Totales, SizeOf(Totales), 0);
    for Fila in Filas do
      Inc(Totales[Fila.Grupo(Filtro)]);
    Result := Result + sLineBreak +
      'Propuestas para probar 7 días, sin publicar. Revisa las ' +
      'variantes, el precio, el coste y el margen mínimo antes de ' +
      'descontar. Compara unidades y margen bruto con la semana previa.';
    for Grupo := Low(Grupo) to High(Grupo) do
      if Totales[Grupo] > 0 then
        Result := Result + sLineBreak + IntToStr(Totales[Grupo]) + ' · ' +
          OfertaCatalogoIA(Grupo);
    if ResumenLote <> '' then
      Result := Result + sLineBreak + ResumenLote;
    Result := Result + sLineBreak +
      'Primeros por stock, hasta 8. Código | unidad | stock | ' +
      'ventas | anteriores | devuelto | propuesta';
    for I := 0 to Min(High(Filas), 7) do
    begin
      Fila := Filas[I];
      Codigo := Fila.Codigo.Replace(#13, ' ').Replace(#10, ' ');
      if Length(Codigo) > 60 then
        Codigo := Copy(Codigo, 1, 59) + '…';
      Result := Result + sLineBreak + Codigo + ' | ' +
        Copy(Fila.Unidad, 1, 10) + ' | ' + CantidadIA(Fila.Stock) +
        ' | ' + CantidadIA(Fila.Vendido) + ' | ' +
        CantidadIA(Fila.Anterior) + ' | ' + CantidadIA(Fila.Devuelto) +
        ' | ' + OfertaCatalogoIA(Fila.Grupo(Filtro));
    end;
  end;
end;

function TAnalisisArticuloIA.Resumen: string;
begin
  Result := Format('Artículo %s · SKU %s · Tarifa %s',
    [Articulo, Sku, Tarifa]) + sLineBreak +
    'Stock físico de la empresa en almacenes permitidos a ' +
    DateToStr(Hoy) + ' (' + Unidad + '): ' +
    FormatFloat('0.####', Stock) + sLineBreak;
  if HayPrecio then
  begin
    Result := Result + 'Precio vigente ' + FormatFloat('0.00##', Precio);
    if ConImpuestos then
      Result := Result + ' con impuestos.'
    else
      Result := Result + ' sin impuestos.';
  end
  else
    Result := Result + 'Sin precio vigente para esa combinación.';
  Result := Result + sLineBreak;
  if HayVentas then
  begin
    Result := Result + 'Cantidad neta facturada del SKU en todas las ' +
      'tarifas, con los filtros de la sesión.' + sLineBreak +
      DateToStr(Hoy - 30) + ' a ' + DateToStr(Hoy - 1) + ': ' +
      FormatFloat('0.####', Reciente) + sLineBreak +
      DateToStr(Hoy - 60) + ' a ' + DateToStr(Hoy - 31) + ': ' +
      FormatFloat('0.####', Anterior);
    if CajaRestringida then
      Result := Result + sLineBreak + 'Ventas restringidas por caja. ' +
        'No calcular cobertura con el stock del almacén.'
    else if (Reciente > 0) and (Stock >= 0) then
      Result := Result + sLineBreak + 'Cobertura orientativa al ritmo ' +
        'reciente: ' + FormatFloat('0.0', Stock * 30 / Reciente) + ' días.';
  end
  else
    Result := Result + 'Historial de ventas no disponible.';
end;

function TAnalisisArticuloIA.Sugerencia: string;
begin
  if Stock <= 0 then
    Result := 'Comprueba existencias y reposición antes de promocionar.'
  else if not HayPrecio or (Precio <= 0) then
    Result := 'Revisa la tarifa antes de anunciar un precio.'
  else if not HayVentas or CajaRestringida then
    Result := 'Contrasta ventas y stock del mismo ámbito antes de rebajar.'
  else if Reciente <= 0 then
    Result := 'Comprueba que se ofrece en tienda. Prueba otra ubicación ' +
      'una semana y mide las unidades vendidas antes de rebajar.'
  else if Stock * 30 < Reciente * 7 then
    Result := 'Queda menos de una semana al ritmo reciente. Mantén el ' +
      'precio y revisa el plazo de reposición.'
  else if (Stock > Reciente * 2) and (Reciente < Anterior) then
    Result := 'Hay más de 60 días de cobertura y caen las unidades. ' +
      'Prueba venta cruzada siete días y compara unidades y margen ' +
      'con los mismos días previos. Valida el coste antes de rebajar.'
  else
    Result := 'Prueba siete días de exposición destacada al precio ' +
      'vigente. Compara unidades y margen con la semana anterior.';
end;

end.
