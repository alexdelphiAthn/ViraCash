unit inLibCarnetCliente;

interface

type
  TReglaCarnetCliente = record
    Activa: Boolean;
    PuntosPorEuro, Umbral: Currency;
    EurosPorPunto: Double;
    FamiliasCompra, FamiliasCanje: string;
    Modo: string;
    Plazo: Integer;
  end;

  TValeCarnetCliente = record
    Codigo, Familias: string;
    Cliente, Tienda, NombresFamilias: string;
    Puntos, Importe, Saldo: Currency;
    Periodo, FechaEmision: TDateTime;
    // Recién emitido, no uno anterior pendiente de canjear.
    EsNuevo: Boolean;
  end;

  TAjusteDevolucionCarnet = record
    EmpresaOrigen, SerieOrigen, NumeroOrigen, LineaOrigen: string;
    ClienteOrigen: string;
    Cantidad, CantidadAnterior: Double;
    Vale: string;
    Importe, Puntos: Currency;
  end;

  TResultadoCanjeCarnet = (rccValeNoDisponible, rccSinFamilias,
    rccSinImporte, rccAplicado, rccValeAnulado, rccValeCanjeado);

  TDatosCarnetCaja = record
    Cliente: string;
    ValeCanje: string;
    ImporteCanje: Currency;
    Ajustes: TArray<TAjusteDevolucionCarnet>;
    function ImporteAjustes: Currency;
  end;

  TResumenCarnetTicket = record
    Puntos, AjusteDevolucion, ImporteCanje: Currency;
    SaldoPuntos: Currency;
    TieneSaldoPuntos: Boolean;
    Emitido: TValeCarnetCliente;
  end;

function EsCodigoValeCarnet(const ACodigo: string): Boolean;
function AvisoEstadoValeCarnet(AEstado: TResultadoCanjeCarnet): string;
function EsCodigoCarnet(const ACodigo: string): Boolean;
function FamiliaCarnetIncluida(const AFamilia, ASeleccion: string): Boolean;
function FechaLimiteCarnet(const ARegla: TReglaCarnetCliente;
  AFecha: TDateTime): TDateTime;
function ImporteValeCarnet(APuntos: Currency; ATasa: Double): Currency;
function DiferenciaProporcionalCarnet(ATotal: Currency;
  ACantidad, AAnterior, ANueva: Double; ADecimales: Integer): Currency;

implementation

uses
  System.DateUtils, System.Math, System.SysUtils, System.StrUtils,
  inLibRedondeo;

function TDatosCarnetCaja.ImporteAjustes: Currency;
var
  Ajuste: TAjusteDevolucionCarnet;
begin
  Result := 0;
  for Ajuste in Ajustes do
    Result := Result + Ajuste.Importe;
end;

function EsCodigoValeCarnet(const ACodigo: string): Boolean;
begin
  Result := StartsText('VCV-', Trim(ACodigo));
end;

function AvisoEstadoValeCarnet(AEstado: TResultadoCanjeCarnet): string;
begin
  case AEstado of
    rccValeNoDisponible:
      Result := 'El vale no está disponible para este carnet.';
    rccValeAnulado:
      Result := 'El vale del carnet está anulado.';
    rccValeCanjeado:
      Result := 'El vale del carnet ya se ha canjeado total o parcialmente.';
  else
    Result := '';
  end;
end;

function EsCodigoCarnet(const ACodigo: string): Boolean;
begin
  Result := StartsText('VC-C-', Trim(ACodigo));
end;

function FamiliaCarnetIncluida(const AFamilia, ASeleccion: string): Boolean;
var
  sCodigo: string;
begin
  Result := False;
  for sCodigo in ASeleccion.Split([',']) do
    Result := Result or ((AFamilia <> '') and
      SameText(Trim(AFamilia), Trim(sCodigo)));
end;

function FechaLimiteCarnet(const ARegla: TReglaCarnetCliente;
  AFecha: TDateTime): TDateTime;
begin
  if ARegla.Modo = 'I' then
    Result := DateOf(AFecha)
  else if ARegla.Modo = 'D' then
    Result := IncDay(DateOf(AFecha), -ARegla.Plazo)
  else if ARegla.Modo = 'P' then
    Result := IncMonth(DateOf(AFecha), -ARegla.Plazo)
  else
    Result := IncDay(StartOfTheMonth(AFecha), -1);
end;

function ImporteValeCarnet(APuntos: Currency; ATasa: Double): Currency;
begin
  Result := RedondearDecimales(APuntos * ATasa, 2);
end;

function DiferenciaProporcionalCarnet(ATotal: Currency;
  ACantidad, AAnterior, ANueva: Double; ADecimales: Integer): Currency;
begin
  Result := 0;
  if ACantidad > 0 then
    Result := RedondearDecimales(ATotal * Min(ANueva, ACantidad) /
      ACantidad, ADecimales) - RedondearDecimales(ATotal *
      Min(AAnterior, ACantidad) / ACantidad, ADecimales);
end;

end.
