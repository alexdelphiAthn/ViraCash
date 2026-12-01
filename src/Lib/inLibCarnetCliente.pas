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
    Puntos, Importe, Saldo: Currency;
    Periodo: TDateTime;
  end;

  TAjusteDevolucionCarnet = record
    EmpresaOrigen, SerieOrigen, NumeroOrigen, LineaOrigen: string;
    Cantidad, CantidadAnterior: Double;
    Vale: string;
    Importe, Puntos: Currency;
  end;

  TDatosCarnetCaja = record
    Cliente: string;
    ValeCanje: string;
    ImporteCanje: Currency;
    Ajustes: TArray<TAjusteDevolucionCarnet>;
  end;

  TResumenCarnetTicket = record
    Puntos, AjusteDevolucion, ImporteCanje: Currency;
    Emitido: TValeCarnetCliente;
  end;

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
