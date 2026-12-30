unit inLibAnalisisProveedoresIA;

interface

uses
  System.Generics.Collections;

type
  TNivelesRankingIA = record
    Primero, Segundo, Nombre1, Nombre2: string;
    class function Desde(const AOrden: string): TNivelesRankingIA; static;
    function Titulo: string;
  end;

  TFiltroProveedoresIA = record
    Empresa, Almacen, EmpresaSesion, Tarifa: string;
    Hoy: TDateTime;
    VerCostes: Boolean;
  end;

  TAnalisisProveedoresIA = class
  private type
    TReferencia = class
      Codigo: string;
      Uds, Stock: Double;
      Ventas, Beneficio: Currency;
      SinCoste: Boolean;
    end;

    TProveedor = class
      Codigo, Nombre, EjReponer, EjRevisar: string;
      Referencias: TObjectDictionary<string, TReferencia>;
      Historico, Ventas, Beneficio: Currency;
      Reponer, Revisar: Integer;
      SinCoste: Boolean;
      constructor Create;
      destructor Destroy; override;
      function Linea: string;
    end;
  private
    FProveedores: TObjectDictionary<string, TProveedor>;
    FStock: TDictionary<string, Double>;
    FCostes: Boolean;
    function Ficha(const ACodigo, ANombre, AArticulo: string;
      out AProveedor: TProveedor): TReferencia;
    procedure Clasificar(AProveedor: TProveedor);
  public
    constructor Create(AVerCostes: Boolean);
    destructor Destroy; override;
    procedure Venta(const ACodigo, ANombre, AArticulo: string;
      AReciente: Boolean; AUds: Double;
      AVentas, ACoste, ABeneficio: Currency);
    procedure Existencia(const ACodigo, ANombre, AArticulo: string;
      AStock: Double);
    function Resumen(const AAmbito: string; AHoy: TDateTime;
      out ADetalle: string): string;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Defaults,
  inLibAnalisisArticuloIA;

class function TNivelesRankingIA.Desde(const AOrden: string): TNivelesRankingIA;
begin
  if AOrden = 'familia_proveedor' then
  begin
    Result.Primero := 'FAM';
    Result.Segundo := 'PRV';
    Result.Nombre1 := 'Familia';
    Result.Nombre2 := 'Proveedor';
  end
  else if AOrden = 'proveedor_familia' then
  begin
    Result.Primero := 'PRV';
    Result.Segundo := 'FAM';
    Result.Nombre1 := 'Proveedor';
    Result.Nombre2 := 'Familia';
  end
  else
    raise EArgumentException.Create(
      'Agrupa por familia_proveedor o proveedor_familia.');
end;

function TNivelesRankingIA.Titulo: string;
begin
  Result := Nombre1 + ' → ' + Nombre2 + ' → Artículo';
end;

constructor TAnalisisProveedoresIA.TProveedor.Create;
begin
  inherited Create;
  Referencias := TObjectDictionary<string, TReferencia>.Create(
    [doOwnsValues]);
end;

destructor TAnalisisProveedoresIA.TProveedor.Destroy;
begin
  Referencias.Free;
  inherited;
end;

constructor TAnalisisProveedoresIA.Create(AVerCostes: Boolean);
begin
  inherited Create;
  FCostes := AVerCostes;
  FStock := TDictionary<string, Double>.Create;
  FProveedores := TObjectDictionary<string, TProveedor>.Create(
    [doOwnsValues]);
end;

destructor TAnalisisProveedoresIA.Destroy;
begin
  FProveedores.Free;
  FStock.Free;
  inherited;
end;

function TAnalisisProveedoresIA.Ficha(const ACodigo, ANombre,
  AArticulo: string; out AProveedor: TProveedor): TReferencia;
begin
  if not FProveedores.TryGetValue(ACodigo, AProveedor) then
  begin
    AProveedor := TProveedor.Create;
    FProveedores.Add(ACodigo, AProveedor);
    AProveedor.Codigo := ACodigo;
    AProveedor.SinCoste := not FCostes;
  end;
  if Trim(ANombre) <> '' then
    AProveedor.Nombre := Trim(ANombre);
  if not AProveedor.Referencias.TryGetValue(AArticulo, Result) then
  begin
    Result := TReferencia.Create;
    AProveedor.Referencias.Add(AArticulo, Result);
    Result.Codigo := AArticulo;
  end;
end;

procedure TAnalisisProveedoresIA.Venta(const ACodigo, ANombre,
  AArticulo: string; AReciente: Boolean; AUds: Double;
  AVentas, ACoste, ABeneficio: Currency);
var
  P: TProveedor;
  R: TReferencia;
begin
  R := Ficha(ACodigo, ANombre, AArticulo, P);
  if AReciente then
  begin
    P.Ventas := P.Ventas + AVentas;
    P.Beneficio := P.Beneficio + ABeneficio;
    R.Uds := R.Uds + AUds;
    R.Ventas := R.Ventas + AVentas;
    R.Beneficio := R.Beneficio + ABeneficio;
    if not FCostes or ((AVentas > 0) and (ACoste <= 0)) or
      ((AVentas < 0) and (ACoste >= 0)) then
    begin
      R.SinCoste := True;
      P.SinCoste := True;
    end;
  end
  else
    P.Historico := P.Historico + AVentas;
end;

procedure TAnalisisProveedoresIA.Existencia(const ACodigo, ANombre,
  AArticulo: string; AStock: Double);
var
  P: TProveedor;
  R: TReferencia;
  Total: Double;
begin
  R := Ficha(ACodigo, ANombre, AArticulo, P);
  R.Stock := R.Stock + AStock;
  if not FStock.TryGetValue(AArticulo, Total) then
    Total := 0;
  FStock.AddOrSetValue(AArticulo, Total + AStock);
end;

function Etiqueta(const ATexto: string): string;
var
  C: Char;
begin
  Result := '';
  for C in Copy(ATexto, 1, 50) do
    if (Ord(C) >= 32) and (Ord(C) < $2028) then
      Result := Result + C;
end;

procedure TAnalisisProveedoresIA.Clasificar(AProveedor: TProveedor);
var
  R: TReferencia;
  Total: Double;
  Ejemplo: string;
begin
  AProveedor.Reponer := 0;
  AProveedor.Revisar := 0;
  AProveedor.EjReponer := '';
  AProveedor.EjRevisar := '';
  for R in AProveedor.Referencias.Values do
  begin
    if not FStock.TryGetValue(R.Codigo, Total) then
      Total := 0;
    Ejemplo := Format(' (%s, %.2f uds vendidas, %.2f en stock)',
      [EnlaceArticuloIA(Etiqueta(R.Codigo)), R.Uds, Total]);
    // También cuenta el stock de la misma referencia de otros proveedores.
    if (AProveedor.Codigo <> '') and (R.Uds >= 3) and
      (Total >= 0) and (Total * 3 < R.Uds) and (R.Stock >= 0) and
      not R.SinCoste and (R.Ventas > 0) and (R.Beneficio > 0) then
    begin
      Inc(AProveedor.Reponer);
      if AProveedor.EjReponer = '' then
        AProveedor.EjReponer := Ejemplo;
    end
    else if ((R.Stock > 0) and (R.Stock > R.Uds * 2)) or
      ((R.Ventas > 0) and not R.SinCoste and (R.Beneficio <= 0)) then
    begin
      Inc(AProveedor.Revisar);
      if AProveedor.EjRevisar = '' then
        AProveedor.EjRevisar := Ejemplo;
    end;
  end;
end;

function TAnalisisProveedoresIA.TProveedor.Linea: string;
var
  Margen: string;
begin
  Margen := 'sin calcular';
  if not SinCoste and (Ventas > 0) then
    Margen := Format('%.1f %%', [100.0 * Beneficio / Ventas]);
  if Codigo = '' then
    Result := 'Sin proveedor'
  else
    Result := Trim(Etiqueta(Codigo) + ' ' + Etiqueta(Nombre));
  Result := Result + Format(' · ventas históricas %.2f, 90 días %.2f,' +
    ' margen reciente %s · reponer %d%s · revisar %d%s',
    [Historico, Ventas, Margen, Reponer, EjReponer, Revisar, EjRevisar]);
end;

function TAnalisisProveedoresIA.Resumen(const AAmbito: string;
  AHoy: TDateTime; out ADetalle: string): string;
var
  P: TProveedor;
  Lista: TList<TProveedor>;
  Todo: TStringBuilder;
  Linea: string;
  Mostrados, Compras, Alertas: Integer;
begin
  Lista := TList<TProveedor>.Create;
  try
    Compras := 0;
    Alertas := 0;
    for P in FProveedores.Values do
    begin
      Clasificar(P);
      Lista.Add(P);
      Inc(Compras, P.Reponer);
      Inc(Alertas, P.Revisar);
    end;
    Lista.Sort(TComparer<TProveedor>.Construct(
      function(const I, D: TProveedor): Integer
      begin
        Result := (D.Reponer + D.Revisar) - (I.Reponer + I.Revisar);
        if Result = 0 then
          Result := CompareStr(I.Codigo, D.Codigo);
      end));
    Result := Format('Proveedores · %s · artículos activos. Histórico ' +
      'desde 1900 hasta %s. Últimos 90 días desde %s. Ventas netas ' +
      'sin IVA. %d grupos. Reponer %d referencias con margen positivo, ' +
      'al menos 3 uds vendidas y menos de 30 días de stock. Revisar %d ' +
      'por exceso de stock (>180 días), sin salida o sin beneficio. ' +
      'El resto sin señal concluyente. Sin pedidos.',
      [AAmbito, DateToStr(AHoy), DateToStr(AHoy - 89), Lista.Count,
       Compras, Alertas]);
    if not FCostes then
      Result := Result + ' Sin permiso de costes, no se propone reponer.';
    if Lista.Count = 0 then
      Result := Result + ' No hay movimientos ni stock para comparar.';
    Todo := TStringBuilder.Create;
    try
      Mostrados := 0;
      for P in Lista do
      begin
        Linea := P.Linea;
        if Length(UTF8String(Result)) + Length(UTF8String(Linea)) < 6000
        then
        begin
          Result := Result + sLineBreak + Linea;
          Inc(Mostrados);
        end;
        if Todo.Length < 3500000 then
          Todo.AppendLine(Linea);
      end;
      ADetalle := Todo.ToString;
      if Todo.Length >= 3500000 then
        ADetalle := ADetalle + 'Detalle recortado por tamaño.';
      if Mostrados < Lista.Count then
        Result := Result + sLineBreak + Format(
          'Resumen parcial de %d grupos de %d, por número de señales.',
          [Mostrados, Lista.Count]);
    finally
      Todo.Free;
    end;
  finally
    Lista.Free;
  end;
end;

end.
