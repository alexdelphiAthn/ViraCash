unit inLibCalculoVenta;

interface

uses
  inLibTarifasCambiosPeriodos;

const
  MaxEtapas = 5;

type
  TBaseVenta = (bvSalida, bvFinal, bvCoste, bvDestino);
  TOperacionVenta = (ovSuma, ovPorcentaje, ovFijo, ovCopia,
    ovMargenVenta, ovDtoImporte, ovDtoPorcentaje, ovSumaCoste,
    ovMargenCoste, ovPrecioUnico, ovRestaRebaja, ovDtoRebaja,
    ovSumaRebaja, ovConservar);
  TEtapaVenta = record
    Activa: Boolean;
    Valor: Double;
    Desde, Hasta: TDateTime;
  end;
  TPlanVenta = record
    Rebajas, Arriba, SoloFinal: Boolean;
    Origen, Destino: string;
    Base: TBaseVenta;
    Operacion: TOperacionVenta;
    Ajuste, Menos: Double;
    Etapas: array[1..MaxEtapas] of TEtapaVenta;
    procedure Validar;
  end;
  TPrecioVenta = record
    Calculado, Propuesto: Currency;
    Manual: Boolean;
    Aviso: string;
  end;
  TArticuloVenta = record
    Articulo, Unidad, Nombre, Proveedor, Familia, CodigoFamilia: string;
    Temporada, Marca, CodigoProveedor, RefProveedor: string;
    Stock, Entradas, Salidas, Iva: Double;
    SalidasEtapa: array[1..MaxEtapas] of Double;
    ConIva, Marcado, HayDestino, Calculado: Boolean;
    Coste, Salida, FinalOrigen, Actual, SalidaDestino: Currency;
    Precios: array[1..MaxEtapas] of TPrecioVenta;
    function Codigo: string;
    function Referencia(const Plan: TPlanVenta): Currency;
    procedure ImportesPropuesta(const Plan: TPlanVenta; Etapa: Integer;
      out NuevaSalida, NuevoFinal: Currency);
    function Margen(Precio: Currency): string;
    function AvisoPrecio(const Plan: TPlanVenta; Precio: Currency): string;
    function Valido(const Plan: TPlanVenta): Boolean;
    procedure Calcular(const Plan: TPlanVenta);
  end;
  TArticulosVenta = TArray<TArticuloVenta>;

  TRebajaVenta = record
    Proveedor, Temporada: string;
    SoloStock, Terminar95: Boolean;
    Descuento: Double;
    procedure Preparar(var Plan: TPlanVenta);
    function Calcular(const Plan: TPlanVenta; const Lineas: TArticulosVenta;
      out Omitidas: Integer): TArticulosVenta;
  end;

function PorcentajeDto(Salida, Precio: Currency): Double;

implementation

uses
  System.SysUtils, inLibRedondeo, inLibMargenTarifa,
  inLibCalculoSesionTarifa;

procedure TRebajaVenta.Preparar(var Plan: TPlanVenta);
begin
  if (Descuento <= 0) or (Descuento >= 100) then
    raise EArgumentException.Create('El descuento debe ser mayor que 0 ' +
      'y menor que 100.');
  if Plan.Rebajas and (SameText(Plan.Origen, Plan.Destino) or
    (Plan.Etapas[1].Desde <= 0) or (Plan.Etapas[1].Hasta <= 0)) then
    raise EArgumentException.Create('Indica otra tarifa de destino y ' +
      'la vigencia de las rebajas.');
  Plan.Operacion := ovDtoPorcentaje;
  Plan.SoloFinal := True;
  Plan.Arriba := False;
  Plan.Ajuste := 0;
  Plan.Menos := 0;
  if Terminar95 then
  begin
    Plan.Ajuste := 1;
    Plan.Menos := 0.05;
  end;
  Plan.Etapas[1].Activa := True;
  Plan.Etapas[1].Valor := Descuento;
  Plan.Validar;
end;

function TRebajaVenta.Calcular(const Plan: TPlanVenta;
  const Lineas: TArticulosVenta; out Omitidas: Integer): TArticulosVenta;
var
  I, N: Integer;
  A: TArticuloVenta;
  Precio: Currency;
begin
  SetLength(Result, Length(Lineas));
  N := 0;
  Omitidas := 0;
  for I := 0 to High(Lineas) do
    if ((Proveedor = '') or SameText(Proveedor,
      Trim(Lineas[I].CodigoProveedor))) and
      ((Temporada = '') or SameText(Temporada, Trim(Lineas[I].Temporada)))
      and (not SoloStock or (Lineas[I].Stock > 0)) then
    begin
      A := Lineas[I];
      A.Calcular(Plan);
      Precio := A.Precios[1].Propuesto;
      // Una rebaja nunca debe encarecer una oferta que ya esté vigente.
      if A.Valido(Plan) and (Precio > 0) and
        (Precio < A.Referencia(Plan)) and
        ((A.Actual <= 0) or (Precio < A.Actual)) and
        ((A.FinalOrigen <= 0) or (Precio < A.FinalOrigen)) then
      begin
        A.Marcado := True;
        A.Calculado := True;
        Result[N] := A;
        Inc(N);
      end
      else
        Inc(Omitidas);
    end;
  SetLength(Result, N);
end;

procedure TPlanVenta.Validar;
var
  Fechas: TVigenciasPeriodoTarifa;
  Periodo: TVigenciaPeriodoTarifa;
  I: Integer;
  Error: string;
begin
  if (Origen = '') or (Destino = '') then
    raise EArgumentException.Create('Selecciona la tarifa de referencia.');
  if (Ajuste < 0) or (Menos < 0) then
    raise EArgumentException.Create('El ajuste y el menos deben ser ≥ 0.');
  Fechas := nil;
  for I := 1 to MaxEtapas do
    if Etapas[I].Activa then
    begin
      if (Operacion in [ovDtoImporte..ovSumaRebaja, ovFijo]) and
        (Etapas[I].Valor < 0) then
        raise EArgumentException.Create('El importe no puede ser negativo.');
      if (Operacion in [ovDtoPorcentaje, ovDtoRebaja]) and
        (Etapas[I].Valor >= 100) then
        raise EArgumentException.Create('El descuento debe ser menor de 100.');
      if (Operacion = ovMargenVenta) and
        not ValorMargenTarifaValido(mmtMargenVenta, Etapas[I].Valor) then
        raise EArgumentException.Create('Usa un margen entre 0 y 99,99 %.');
      Periodo.Id := I;
      Periodo.Numero := I;
      Periodo.Desde := Etapas[I].Desde;
      Periodo.Hasta := Etapas[I].Hasta;
      Fechas := Fechas + [Periodo];
    end;
  if Length(Fechas) = 0 then
    raise EArgumentException.Create('Activa al menos un periodo.');
  if Rebajas then
  begin
    Error := ErrorVigenciasPeriodosTarifa(Fechas);
    if Error <> '' then
      raise EArgumentException.Create(Error);
  end;
end;

function PorcentajeDto(Salida, Precio: Currency): Double;
begin
  Result := 0;
  if Salida > 0 then
    Result := RedondearDecimales(100 * (1 - Precio / Salida), 2);
end;

function TArticuloVenta.Codigo: string;
begin
  Result := Unidad;
  if Result = '' then
    Result := Articulo;
end;

function TArticuloVenta.Referencia(const Plan: TPlanVenta): Currency;
begin
  if HayDestino then
    Result := SalidaSesion(SalidaDestino, Salida)
  else
    Result := Salida;
end;

procedure TArticuloVenta.ImportesPropuesta(const Plan: TPlanVenta;
  Etapa: Integer; out NuevaSalida, NuevoFinal: Currency);
begin
  NuevoFinal := Precios[Etapa].Propuesto;
  NuevaSalida := NuevoFinal;
  if Plan.Rebajas or Plan.SoloFinal then
    NuevaSalida := Referencia(Plan);
end;

function TArticuloVenta.Margen(Precio: Currency): string;
var
  Valor: Double;
begin
  Result := '—';
  if CalcularMargenTarifa(mmtMargenVenta, Coste, Precio, Iva, ConIva,
    Valor) then
    Result := FormatFloat('0.00', Valor) + ' %';
end;

function TArticuloVenta.AvisoPrecio(const Plan: TPlanVenta;
  Precio: Currency): string;
begin
  Result := '';
  if Precio <= 0 then
    Result := 'El precio debe ser positivo.'
  else if (Plan.Rebajas or Plan.SoloFinal) and
    (Precio > Referencia(Plan)) then
    Result := 'El precio final supera el PVP de referencia.';
end;

function TArticuloVenta.Valido(const Plan: TPlanVenta): Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 1 to MaxEtapas do
    if Plan.Etapas[I].Activa and (Precios[I].Aviso <> '') then
      Result := False;
end;

procedure TArticuloVenta.Calcular(const Plan: TPlanVenta);
var
  I: Integer;
  Base, Valor, Nuevo, Factor, Rebaja, Dto, Porcentaje: Double;
  Parametros: TParametrosCalculoTarifa;
  UsaCoste, UsaBase: Boolean;
  P: TPrecioVenta;

  function Operar(Importe: Double; const Tipo: string;
    Cantidad: Double): Double;
  begin
    Result := RedondearImporte(CalcularImporte(Importe, Tipo, Cantidad),
      Plan.Ajuste, Plan.Menos, Plan.Arriba);
  end;

  function Descontar(Importe: Double): Double;
  begin
    DescuentoSesion(Importe, Valor, Result, Dto, Porcentaje, Parametros);
  end;

begin
  Parametros := Default(TParametrosCalculoTarifa);
  Parametros.ValorRedondeo := Plan.Ajuste;
  Parametros.ValorMenos := Plan.Menos;
  Parametros.EsRedondearArriba := Plan.Arriba;
  Rebaja := 0;
  if HayDestino and (Actual < SalidaDestino) then
    Rebaja := Actual
  else if FinalOrigen < Salida then
    Rebaja := FinalOrigen;
  Factor := 1;
  if ConIva then
    Factor := Factor + Iva / 100;
  Base := Salida;
  case Plan.Base of
    bvCoste: Base := Coste * Factor;
    bvFinal: Base := FinalOrigen;
    bvDestino: Base := Actual;
  end;
  UsaBase := Plan.Operacion in [ovSuma, ovPorcentaje, ovCopia];
  UsaCoste := (UsaBase and (Plan.Base = bvCoste)) or
    (Plan.Operacion in [ovSumaCoste, ovMargenCoste, ovMargenVenta]);
  for I := 1 to MaxEtapas do
  begin
    P := Default(TPrecioVenta);
    if Plan.Etapas[I].Activa then
    begin
      Valor := Plan.Etapas[I].Valor;
      Nuevo := 0;
      case Plan.Operacion of
        ovSuma: Nuevo := Operar(Base, 'INCREMENTO_LINEAL', Valor);
        ovPorcentaje:
          Nuevo := Operar(Base, 'INCREMENTO_PORCENTUAL', Valor);
        ovFijo, ovPrecioUnico: Nuevo := Operar(0, 'PRECIO_FIJO', Valor);
        ovCopia: Nuevo := Operar(Base, 'COPIAR', 0);
        ovMargenVenta:
          Nuevo := Operar(PrecioDesdeMargenTarifa(mmtMargenVenta, Coste,
            Valor, Iva, ConIva), 'COPIAR', 0);
        ovDtoImporte:
          Nuevo := Operar(Referencia(Plan), 'INCREMENTO_LINEAL', -Valor);
        ovDtoPorcentaje: Nuevo := Descontar(Referencia(Plan));
        ovSumaCoste:
          Nuevo := Operar(Coste * Factor, 'INCREMENTO_LINEAL',
            Valor * Factor);
        ovMargenCoste:
          Nuevo := Operar(Coste * Factor, 'INCREMENTO_PORCENTUAL', Valor);
        ovRestaRebaja: Nuevo := Operar(Rebaja, 'INCREMENTO_LINEAL', -Valor);
        ovDtoRebaja: Nuevo := Descontar(Rebaja);
        ovSumaRebaja: Nuevo := Operar(Rebaja, 'INCREMENTO_LINEAL', Valor);
        ovConservar: Nuevo := Rebaja;
      end;
      if UsaCoste and (Coste <= 0) then
        P.Aviso := 'Sin coste disponible.'
      else if UsaBase and (Plan.Base = bvDestino) and not HayDestino then
        P.Aviso := 'Sin precio en la tarifa de destino.'
      else if UsaBase and (Base <= 0) then
        P.Aviso := 'Sin precio de referencia.'
      else if (Plan.Operacion in [ovRestaRebaja..ovConservar]) and
        (Rebaja <= 0) then
        P.Aviso := 'Sin rebaja previa.'
      else
      begin
        P.Calculado := Nuevo;
        P.Propuesto := P.Calculado;
        P.Aviso := AvisoPrecio(Plan, P.Propuesto);
      end;
    end;
    Precios[I] := P;
  end;
end;

end.
