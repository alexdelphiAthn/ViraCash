{******************************************************************************}
{  Módulo:       inLibCajaStockLinea                                           }
{    Tipo:       Librería                                                      }
{   Fecha:       11/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción: Vigila que las unidades de un SKU en el ticket de caja no      }
{               superen el stock de la tienda (FZ-ISSUE-424). Avisa o bloquea  }
{               según la política de stock de caja.                            }
{******************************************************************************}
unit inLibCajaStockLinea;

interface

uses
  System.SysUtils, Data.DB, inLibCajaVentaIntf;

type
  IVigilanteStockVentaCaja = interface
    ['{5B2F6C0E-3D41-4E0B-9B6C-7A1F0C8D4E21}']
    // Al identificar un artículo (lector o tecleado): una unidad más.
    function ComprobarUnidadMas(ALineas: TDataSet;
      const ACodigoSku: string): TResultadoPoliticaStockVenta;
    // Al grabar la línea: lo que esa línea deja vendido del SKU.
    function ComprobarLinea(
      ALinea: TDataSet): TResultadoPoliticaStockVenta;
    // Antes del cobro: consulta de nuevo las ventas nuevas del ticket.
    function ComprobarTicket(
      ALineas: TDataSet): TResultadoPoliticaStockVenta;
    // Los avisos de una lectura solo cuentan si el cajero la acepta.
    procedure IniciarLectura;
    procedure FinalizarLectura(AAceptada: Boolean);
    // Ticket nuevo: lo comprobado en el anterior ya no cuenta.
    procedure Reiniciar;
    // FZ-ISSUE-1102: unidades que la operación repone antes de vender
    // (las del ticket original en una sustitutiva). Se descuentan de lo
    // que el ticket vende de ese SKU hasta el siguiente Reiniciar.
    procedure CompensarUnidades(const ACodigoSku: string;
      ACantidad: Double);
  end;

function CrearVigilanteStockVentaCaja(
  const APolitica: TFunc<IPoliticaStockVenta>;
  const AObtenerAlmacen: TFunc<string>): IVigilanteStockVentaCaja;

// Una inserción carece de fila grabada. Las líneas copiadas de una
// factura pueden conservar el mismo número con otra serie y documento.
function MismaLineaGrabadaCaja(APersistida, AActual: TDataSet): Boolean;

implementation

uses
  inLibMsgArticulos,
  System.Generics.Collections, Datasnap.DBClient;

const
  CAMPO_SKU = 'CODIGO_UNIDAD_FACLIN';
  CAMPO_LINEA = 'LINEA_FACLIN';
  CAMPO_SERIE = 'SERIE_FAC_FACLIN';
  CAMPO_NUMERO = 'NUMERO_FAC_FACLIN';
  CAMPO_CANTIDAD = 'CANTIDAD_FACLIN';
  TOLERANCIA_CANTIDAD = 0.0000005;

type
  TVigilanteStockVentaCaja = class(
    TInterfacedObject,
    IVigilanteStockVentaCaja)
  private
    FPolitica: TFunc<IPoliticaStockVenta>;
    FObtenerAlmacen: TFunc<string>;
    // Unidades de cada SKU ya comprobadas en este ticket: solo se vuelve
    // a preguntar a la política cuando el total sube.
    FComprobado: TDictionary<string, Double>;
    FAvisado: TDictionary<string, Double>;
    FCompensadas: TDictionary<string, Double>;
    FEnLectura: Boolean;
    FClaveAvisoLectura: string;
    FTotalAvisoLectura: Double;
    function Compensadas(const ACodigoSku: string): Double;
    function UnidadesOtrasLineas(ALineas: TDataSet;
      const ACodigoSku: string; AExcluir: TDataSet): Double;
    function Comprobar(const ACodigoSku: string;
      ATotal: Double): TResultadoPoliticaStockVenta;
  public
    constructor Create(
      const APolitica: TFunc<IPoliticaStockVenta>;
      const AObtenerAlmacen: TFunc<string>);
    destructor Destroy; override;
    function ComprobarUnidadMas(ALineas: TDataSet;
      const ACodigoSku: string): TResultadoPoliticaStockVenta;
    function ComprobarLinea(
      ALinea: TDataSet): TResultadoPoliticaStockVenta;
    function ComprobarTicket(
      ALineas: TDataSet): TResultadoPoliticaStockVenta;
    procedure IniciarLectura;
    procedure FinalizarLectura(AAceptada: Boolean);
    procedure Reiniciar;
    procedure CompensarUnidades(const ACodigoSku: string;
      ACantidad: Double);
  end;

function SinIncidencia: TResultadoPoliticaStockVenta;
begin
  Result.Permitida := True;
  Result.Motivo := msvNinguno;
  Result.Mensaje := '';
end;

constructor TVigilanteStockVentaCaja.Create(
  const APolitica: TFunc<IPoliticaStockVenta>;
  const AObtenerAlmacen: TFunc<string>);
begin
  inherited Create;
  if not Assigned(APolitica) then
    raise EArgumentNilException.Create('APolitica');
  if not Assigned(AObtenerAlmacen) then
    raise EArgumentNilException.Create('AObtenerAlmacen');
  FPolitica := APolitica;
  FObtenerAlmacen := AObtenerAlmacen;
  FComprobado := TDictionary<string, Double>.Create;
  FAvisado := TDictionary<string, Double>.Create;
  FCompensadas := TDictionary<string, Double>.Create;
end;

destructor TVigilanteStockVentaCaja.Destroy;
begin
  FreeAndNil(FCompensadas);
  FreeAndNil(FAvisado);
  FreeAndNil(FComprobado);
  inherited;
end;

procedure TVigilanteStockVentaCaja.IniciarLectura;
begin
  FEnLectura := True;
  FClaveAvisoLectura := '';
  FTotalAvisoLectura := 0;
end;

procedure TVigilanteStockVentaCaja.FinalizarLectura(AAceptada: Boolean);
begin
  if AAceptada and (FClaveAvisoLectura <> '') then
  begin
    FComprobado.AddOrSetValue(FClaveAvisoLectura, FTotalAvisoLectura);
    FAvisado.AddOrSetValue(FClaveAvisoLectura, FTotalAvisoLectura);
  end;
  FEnLectura := False;
  FClaveAvisoLectura := '';
  FTotalAvisoLectura := 0;
end;

procedure TVigilanteStockVentaCaja.Reiniciar;
begin
  FComprobado.Clear;
  FAvisado.Clear;
  FCompensadas.Clear;
end;

procedure TVigilanteStockVentaCaja.CompensarUnidades(
  const ACodigoSku: string; ACantidad: Double);
var
  sClave: string;
begin
  sClave := UpperCase(Trim(ACodigoSku));
  if (sClave <> '') and (ACantidad > 0) then
    FCompensadas.AddOrSetValue(sClave, Compensadas(sClave) + ACantidad);
end;

function TVigilanteStockVentaCaja.Compensadas(
  const ACodigoSku: string): Double;
begin
  if not FCompensadas.TryGetValue(UpperCase(Trim(ACodigoSku)), Result) then
    Result := 0;
end;

function MismaLineaGrabadaCaja(APersistida, AActual: TDataSet): Boolean;
begin
  Result := Assigned(AActual) and (AActual.State <> dsInsert) and
    (APersistida.FieldByName(CAMPO_LINEA).AsString =
     AActual.FieldByName(CAMPO_LINEA).AsString) and
    (APersistida.FieldByName(CAMPO_SERIE).AsString =
     AActual.FieldByName(CAMPO_SERIE).AsString) and
    (APersistida.FieldByName(CAMPO_NUMERO).AsString =
     AActual.FieldByName(CAMPO_NUMERO).AsString);
end;

// En un clon: no mueve el cursor de la rejilla ni dispara sus eventos. La
// línea en edición aún no está en el clon con su valor nuevo, por eso se
// excluye por su número y se suma aparte.
function TVigilanteStockVentaCaja.UnidadesOtrasLineas(ALineas: TDataSet;
  const ACodigoSku: string; AExcluir: TDataSet): Double;
var
  oClon: TClientDataSet;
begin
  Result := 0;
  if (ALineas is TClientDataSet) and ALineas.Active then
  begin
    oClon := TClientDataSet.Create(nil);
    try
      oClon.CloneCursor(TClientDataSet(ALineas), True);
      oClon.First;
      while not oClon.Eof do
      begin
        if SameText(Trim(oClon.FieldByName(CAMPO_SKU).AsString),
             ACodigoSku) and
           not MismaLineaGrabadaCaja(oClon, AExcluir) then
          Result := Result + oClon.FieldByName(CAMPO_CANTIDAD).AsFloat;
        oClon.Next;
      end;
    finally
      FreeAndNil(oClon);
    end;
  end;
end;

function TVigilanteStockVentaCaja.Comprobar(const ACodigoSku: string;
  ATotal: Double): TResultadoPoliticaStockVenta;
var
  dComprobado: Double;
  sClave: string;
begin
  Result := SinIncidencia;
  ATotal := ATotal - Compensadas(ACodigoSku);
  sClave := UpperCase(FObtenerAlmacen()) + #9 + UpperCase(ACodigoSku);
  if not FComprobado.TryGetValue(sClave, dComprobado) then
    dComprobado := 0;
  if FEnLectura and (FClaveAvisoLectura = sClave) then
    dComprobado := FTotalAvisoLectura;
  if ATotal > dComprobado + TOLERANCIA_CANTIDAD then
  begin
    Result := FPolitica().ValidarCantidad(ACodigoSku, FObtenerAlmacen(),
      ATotal);
    if Result.Permitida then
    begin
      if FEnLectura and (Result.Mensaje <> '') then
      begin
        FClaveAvisoLectura := sClave;
        FTotalAvisoLectura := ATotal;
      end
      else
      begin
        FComprobado.AddOrSetValue(sClave, ATotal);
        if Result.Mensaje <> '' then
          FAvisado.AddOrSetValue(sClave, ATotal);
      end;
    end;
  end;
end;

function TVigilanteStockVentaCaja.ComprobarUnidadMas(ALineas: TDataSet;
  const ACodigoSku: string): TResultadoPoliticaStockVenta;
var
  sSku: string;
begin
  Result := SinIncidencia;
  sSku := Trim(ACodigoSku);
  if sSku <> '' then
    Result := Comprobar(sSku,
      UnidadesOtrasLineas(ALineas, sSku, nil) + 1);
end;

function TVigilanteStockVentaCaja.ComprobarLinea(
  ALinea: TDataSet): TResultadoPoliticaStockVenta;
var
  sSku: string;
  dCantidad: Double;
begin
  Result := SinIncidencia;
  sSku := Trim(ALinea.FieldByName(CAMPO_SKU).AsString);
  dCantidad := ALinea.FieldByName(CAMPO_CANTIDAD).AsFloat;
  // Devoluciones (cantidad negativa) y líneas sin SKU no consumen stock.
  if (sSku <> '') and (dCantidad > 0) then
    Result := Comprobar(sSku,
      dCantidad + UnidadesOtrasLineas(ALinea, sSku, ALinea));
end;

function CrearVigilanteStockVentaCaja(
  const APolitica: TFunc<IPoliticaStockVenta>;
  const AObtenerAlmacen: TFunc<string>): IVigilanteStockVentaCaja;
begin
  Result := TVigilanteStockVentaCaja.Create(APolitica, AObtenerAlmacen);
end;

function TVigilanteStockVentaCaja.ComprobarTicket(
  ALineas: TDataSet): TResultadoPoliticaStockVenta;
var
  Clon: TClientDataSet;
  Cantidades: TDictionary<string, Double>;
  Par: TPair<string, Double>;
  Sku, Clave: string;
  Cantidad, Acumulada, Avisada: Double;
  ResultadoSku: TResultadoPoliticaStockVenta;
begin
  Result := SinIncidencia;
  if not (ALineas is TClientDataSet) then
    raise EArgumentException.Create(
      STextoElTicketRequiereTclientdatasetArticulos);
  Clon := TClientDataSet.Create(nil);
  Cantidades := TDictionary<string, Double>.Create;
  try
    Clon.CloneCursor(TClientDataSet(ALineas), True);
    Clon.First;
    while not Clon.Eof do
    begin
      Sku := UpperCase(Trim(Clon.FieldByName(CAMPO_SKU).AsString));
      Cantidad := Clon.FieldByName(CAMPO_CANTIDAD).AsFloat;
      // FZ-ISSUE-1100: las unidades que la propia operación devuelve
      // (líneas en negativo del mismo SKU, p. ej. −1 y +1 al corregir el
      // precio en una rectificativa) compensan; se valida el neto.
      if (Sku <> '') and (Abs(Cantidad) > TOLERANCIA_CANTIDAD) and
         SameText(Clon.FieldByName('TIPO_ARTICULO_FACLIN').AsString,
           'ESTANDAR') and
         (Trim(Clon.FieldByName('VIENE_DE_DEPOSITO').AsString) = '') and
         (Trim(Clon.FieldByName('ACCION_DEPOSITO').AsString) = '') then
      begin
        if not Cantidades.TryGetValue(Sku, Acumulada) then
          Acumulada := 0;
        Cantidades.AddOrSetValue(Sku, Acumulada + Cantidad);
      end;
      Clon.Next;
    end;
    for Par in Cantidades do
    if Par.Value - Compensadas(Par.Key) > TOLERANCIA_CANTIDAD then
    begin
      ResultadoSku := FPolitica().ValidarCantidad(
        Par.Key, FObtenerAlmacen(), Par.Value - Compensadas(Par.Key));
      // Reconsultar siempre al cobrar mantiene el bloqueo si cambia el
      // stock o el parámetro. Solo se omite un aviso ya presentado (768).
      Clave := UpperCase(FObtenerAlmacen()) + #9 + Par.Key;
      if ResultadoSku.Permitida and (ResultadoSku.Mensaje <> '') then
      begin
        if FAvisado.TryGetValue(Clave, Avisada) and
           (Par.Value <= Avisada + TOLERANCIA_CANTIDAD) then
          ResultadoSku := SinIncidencia
        else
          FAvisado.AddOrSetValue(Clave, Par.Value);
      end;
      if ResultadoSku.Motivo <> msvNinguno then
      begin
        Result.Motivo := ResultadoSku.Motivo;
        Result.Permitida := Result.Permitida and ResultadoSku.Permitida;
        if Result.Mensaje <> '' then
          Result.Mensaje := Result.Mensaje + sLineBreak;
        Result.Mensaje := Result.Mensaje + ResultadoSku.Mensaje;
      end;
    end;
  finally
    FreeAndNil(Cantidades);
    FreeAndNil(Clon);
  end;
end;

end.
