unit inLibCalculoSesionTarifa;

// Funciones extraídas de UniDataTarifasCambios. La sesión y la vista
// previa usan el mismo criterio de aplicación y redondeo.
interface

uses
  inLibTarifasCambiosPeriodos;

function CalcularImporte(AImporteBase: Double;
  const ATipoAplicacion: string; AValorAplicacion: Double): Double;
function RedondearImporte(AImporte: Double;
  AValorRedondeo: Double; AValorMenos: Double;
  EsRedondearArriba: Boolean): Double;
procedure DescuentoSesion(ASalida, APorcentaje: Double;
  out AFinal, ADto, APorcentajeReal: Double;
  const Parametros: TParametrosCalculoTarifa);

function SalidaSesion(ADestino, AOrigen: Double): Double;

implementation

uses
  System.SysUtils, System.Math, inLibRedondeo;

function CalcularImporte(AImporteBase: Double;
  const ATipoAplicacion: string; AValorAplicacion: Double): Double;
begin
  if SameText(ATipoAplicacion, 'INCREMENTO_LINEAL') then
    Result := AImporteBase + AValorAplicacion
  else if SameText(ATipoAplicacion, 'INCREMENTO_PORCENTUAL') then
    Result := AImporteBase + (AImporteBase * AValorAplicacion / 100)
  else if SameText(ATipoAplicacion, 'PRECIO_FIJO') then
    Result := AValorAplicacion
  else
    Result := AImporteBase;
end;

function RedondearImporte(AImporte: Double;
  AValorRedondeo: Double; AValorMenos: Double;
  EsRedondearArriba: Boolean): Double;
begin
  Result := AImporte;
  if AValorRedondeo > 0 then
  begin
    if EsRedondearArriba then
      Result := Ceil(Result / AValorRedondeo) * AValorRedondeo
    else
      Result := RedondearAMultiplo(Result, AValorRedondeo);
  end;
  Result := Result - AValorMenos;
  if Result < 0 then
    Result := 0;
  Result := RedondearACentimos(Result);
end;

procedure DescuentoSesion(ASalida, APorcentaje: Double;
  out AFinal, ADto, APorcentajeReal: Double;
  const Parametros: TParametrosCalculoTarifa);
begin
  AFinal := ASalida;
  if APorcentaje > 0 then
    AFinal := RedondearImporte(ASalida * (1 - APorcentaje / 100),
      Parametros.ValorRedondeo, Parametros.ValorMenos,
      Parametros.EsRedondearArriba);
  ADto := Max(ASalida - AFinal, 0);
  APorcentajeReal := 0;
  if ASalida > 0 then
    APorcentajeReal := Round(ADto / ASalida * 100 * 100) / 100;
end;


function SalidaSesion(ADestino, AOrigen: Double): Double;
begin
  Result := ADestino;
  if Result <= 0 then
    Result := AOrigen;
end;

end.