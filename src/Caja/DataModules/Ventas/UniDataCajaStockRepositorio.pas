{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataCajaStockRepositorio                                   }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       04/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Adaptador UniDAC de las lecturas de stock usadas por Caja.                }
{******************************************************************************}
unit UniDataCajaStockRepositorio;

interface

uses
  Uni, Datasnap.DBClient,
  inLibCajaStockPersistenciaIntf, inLibUnidadesMedida;

function MascaraCantidadVentaCaja(ALineas: TClientDataSet;
  AUnidades: TUnidadesMedida; AConexion: TUniConnection;
  const ASku: string): string;

function CrearCajaStockRepositorio(
  AConexion: TUniConnection): ICajaStockPersistencia;

procedure ValidarStockCobroCaja(AConexion: TUniConnection;
  ALineas: TClientDataSet; const AAlmacen: string;
  AMascaraCantidadSku: TMascaraCantidadSkuCaja = nil);

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Collections,
  System.Generics.Defaults, Data.DB, inLibErroresBBDD, inLibMsgArticulos,
  inLibMsgTrazabilidad;

function MascaraCantidadVentaCaja(ALineas: TClientDataSet;
  AUnidades: TUnidadesMedida; AConexion: TUniConnection;
  const ASku: string): string;
const
  CAMPO_SKU = 'CODIGO_UNIDAD_FACLIN';
  CAMPO_UNIDAD = 'TIPO_CANTIDAD_ARTICULO_FACLIN';
var
  Clon: TClientDataSet;
  Consulta: TUniQuery;
  Unidad: string;
  EnTicket: Boolean;
begin
  Result := '0.###';
  if Assigned(AUnidades) and (Trim(ASku) <> '') then
  begin
    Unidad := '';
    EnTicket := False;
    if Assigned(ALineas) and ALineas.Active and
       Assigned(ALineas.FindField(CAMPO_UNIDAD)) then
    begin
      EnTicket := SameText(Trim(ALineas.FieldByName(CAMPO_SKU).AsString),
        Trim(ASku));
      if EnTicket then
        Unidad := ALineas.FieldByName(CAMPO_UNIDAD).AsString
      else
      begin
        Clon := TClientDataSet.Create(nil);
        try
          Clon.CloneCursor(ALineas, True);
          EnTicket := Clon.Locate(CAMPO_SKU, Trim(ASku), [loCaseInsensitive]);
          if EnTicket then
            Unidad := Clon.FieldByName(CAMPO_UNIDAD).AsString;
        finally
          Clon.Free;
        end;
      end;
    end;
    // Una primera lectura puede ser rechazada antes de insertar su línea.
    if not EnTicket and Assigned(AConexion) then
    begin
      Consulta := TUniQuery.Create(nil);
      try
        Consulta.Connection := AConexion;
        Consulta.SQL.Text :=
          'SELECT A.TIPO_CANTIDAD_ART FROM fza_articulos_skus S ' +
          'JOIN fza_articulos A ON A.CODIGO_ART_ART = S.CODIGO_ART_SKU ' +
          'WHERE S.CODIGO_UNIDAD_SKU = :SKU';
        Consulta.ParamByName('SKU').AsString := ASku;
        Consulta.Open;
        Unidad := Consulta.Fields[0].AsString;
      finally
        Consulta.Free;
      end;
    end;
    if AUnidades.Existe(Unidad) then
      Result := AUnidades.Mascara(Unidad);
  end;
end;

type
  TCantidadLote = record
    Cantidad: Double;
    EsSerie: Boolean;
  end;
  TCantidadesLote = TDictionary<string, TCantidadLote>;

procedure ValidarStockCobroCaja(AConexion: TUniConnection;
  ALineas: TClientDataSet; const AAlmacen: string;
  AMascaraCantidadSku: TMascaraCantidadSkuCaja);
var
  Lineas: TClientDataSet;
  Consulta: TUniQuery;
  Cantidades: TDictionary<string, Double>;
  Claves: TStringList;
  LotesPorSku: TObjectDictionary<string, TCantidadesLote>;
  Lotes: TCantidadesLote;
  CampoSerie, CampoLote: TField;
  DatosLote: TCantidadLote;
  Sku, Detalle, Lote, Mascara: string;
  Partida: TPair<string, TCantidadLote>;
  Cantidad, Disponible: Double;
begin
  if not AConexion.InTransaction then
    raise EInvalidOpException.Create(
      STextoLaComprobacionDeStockRequiereLaTransaccionArticulos);
  Lineas := TClientDataSet.Create(nil);
  Consulta := TUniQuery.Create(nil);
  Cantidades := TDictionary<string, Double>.Create;
  LotesPorSku := TObjectDictionary<string, TCantidadesLote>.Create(
    [doOwnsValues]);
  Claves := TStringList.Create;
  try
    Lineas.CloneCursor(ALineas, True);
    CampoLote := Lineas.FindField('LOTE_FACLIN');
    CampoSerie := Lineas.FindField('ESSERIE_LOTE');
    Lineas.First;
    while not Lineas.Eof do
    begin
      Sku := UpperCase(Trim(Lineas.FieldByName(
        'CODIGO_UNIDAD_FACLIN').AsString));
      Cantidad := Lineas.FieldByName('CANTIDAD_FACLIN').AsFloat;
      // FZ-ISSUE-1100: se valida el neto del SKU en la operación; las
      // líneas en negativo (unidades que vuelven) compensan las ventas.
      if (Sku <> '') and (Abs(Cantidad) > 0.0000005) and
         SameText(Lineas.FieldByName('TIPO_ARTICULO_FACLIN').AsString,
           'ESTANDAR') and
         (Trim(Lineas.FieldByName('VIENE_DE_DEPOSITO').AsString) = '') and
         (Trim(Lineas.FieldByName('ACCION_DEPOSITO').AsString) = '') then
      begin
        if not Cantidades.TryGetValue(Sku, Disponible) then
          Disponible := 0;
        Cantidades.AddOrSetValue(Sku, Disponible + Cantidad);
        // La devolución solo repone unidades del mismo lote o serie.
        if Assigned(CampoLote) then
        begin
          Lote := Trim(CampoLote.AsString);
          if Lote <> '' then
          begin
            if not LotesPorSku.TryGetValue(Sku, Lotes) then
            begin
              Lotes := TCantidadesLote.Create(TIStringComparer.Ordinal);
              LotesPorSku.Add(Sku, Lotes);
            end;
            if not Lotes.TryGetValue(Lote, DatosLote) then
              DatosLote := Default(TCantidadLote);
            DatosLote.Cantidad := DatosLote.Cantidad + Cantidad;
            DatosLote.EsSerie := DatosLote.EsSerie or
              (Assigned(CampoSerie) and SameText(CampoSerie.AsString, 'S'));
            Lotes.AddOrSetValue(Lote, DatosLote);
          end;
        end;
      end;
      Lineas.Next;
    end;
    // Un cambio de lote puede dejar el SKU a cero y vender otra partida.
    for Sku in Cantidades.Keys do
      if Cantidades[Sku] > 0.0000005 then
        Claves.Add(Sku)
      else if LotesPorSku.TryGetValue(Sku, Lotes) then
        for Partida in Lotes do
          if Partida.Value.Cantidad > 0.0000005 then
          begin
            Claves.Add(Sku);
            Break;
          end;
    // Mismo orden entre cajas; los bloqueos duran hasta commit/rollback.
    Claves.Sort;
    Consulta.Connection := AConexion;
    Consulta.SQL.Text :=
      'SELECT LOTE_STK, CANTIDAD_STK FROM fza_articulos_stockactual ' +
      'WHERE CODIGO_UNIDAD_STK = :SKU AND CODIGO_ALM_STK = :ALMACEN ' +
      'FOR UPDATE';
    for Sku in Claves do
    begin
      Consulta.ParamByName('SKU').AsString := Sku;
      Consulta.ParamByName('ALMACEN').AsString := AAlmacen;
      Consulta.Open;
      Disponible := 0;
      while not Consulta.Eof do
      begin
        Disponible := Disponible +
          Consulta.FieldByName('CANTIDAD_STK').AsFloat;
        Consulta.Next;
      end;
      if LotesPorSku.TryGetValue(Sku, Lotes) then
        for Partida in Lotes do
          if Partida.Value.Cantidad > 0.0000005 then
          begin
            Cantidad := 0;
            if Consulta.Locate('LOTE_STK', Partida.Key,
              [loCaseInsensitive]) then
              Cantidad := Consulta.FieldByName('CANTIDAD_STK').AsFloat;
            if Partida.Value.EsSerie and (Cantidad <= 0) then
              raise EValidacionBBDD.CreateFmt(SErrorSerieNoEnAlmacen,
                [Partida.Key, AAlmacen]);
            if Partida.Value.Cantidad > Cantidad + 0.0000005 then
            begin
              Mascara := MascaraAvisoStockCaja(AMascaraCantidadSku, Sku);
              raise EValidacionBBDD.CreateFmt(SErrorCantidadLoteSuperaStock,
                [Partida.Key, FormatFloat(Mascara, Partida.Value.Cantidad),
                 FormatFloat(Mascara, Cantidad)]);
            end;
          end;
      Consulta.Close;
      if (Cantidades[Sku] > 0.0000005) and
         (Cantidades[Sku] > Disponible + 0.0000005) then
      begin
        Mascara := MascaraAvisoStockCaja(AMascaraCantidadSku, Sku);
        Detalle := Format(SDetalleStockInsuficienteLinea,
          [Sku, FormatFloat(Mascara, Cantidades[Sku]),
           FormatFloat(Mascara, Disponible), AAlmacen]);
        raise EValidacionBBDD.CreateFmt(SErrorStockInsuficienteLinea,
          [Detalle]);
      end;
    end;
  finally
    Claves.Free;
    LotesPorSku.Free;
    Cantidades.Free;
    Consulta.Free;
    Lineas.Free;
  end;
end;

type
  TCajaStockRepositorio = class(
    TInterfacedObject,
    ICajaStockPersistencia)
  private
    FConexion: TUniConnection;
  public
    constructor Create(AConexion: TUniConnection);
    function ObtenerEstadoSku(
      const ACodigoSku: string): TEstadoSkuCajaStock;
    function ObtenerCantidadDisponible(
      const ACodigoSku, ACodigoAlmacen: string): Double;
    function SkuSinControlStock(const ACodigoSku: string): Boolean;
  end;

function CrearCajaStockRepositorio(
  AConexion: TUniConnection): ICajaStockPersistencia;
begin
  Result := TCajaStockRepositorio.Create(AConexion);
end;

constructor TCajaStockRepositorio.Create(AConexion: TUniConnection);
begin
  inherited Create;
  FConexion := AConexion;
end;

function TCajaStockRepositorio.ObtenerEstadoSku(
  const ACodigoSku: string): TEstadoSkuCajaStock;
var
  oConsulta: TUniQuery;
begin
  Result := Default(TEstadoSkuCajaStock);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'SELECT ESACTIVO_SKU ' +
      '  FROM fza_articulos_skus ' +
      ' WHERE CODIGO_UNIDAD_SKU = :SKU';
    oConsulta.ParamByName('SKU').AsString := ACodigoSku;
    oConsulta.Open;
    Result.Existe := not oConsulta.IsEmpty;
    if Result.Existe then
    begin
      Result.Activo :=
        oConsulta.FieldByName('ESACTIVO_SKU').AsString = 'S';
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TCajaStockRepositorio.ObtenerCantidadDisponible(
  const ACodigoSku, ACodigoAlmacen: string): Double;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    if Trim(ACodigoAlmacen) <> '' then
    begin
      oConsulta.SQL.Text :=
        'SELECT COALESCE(SUM(CANTIDAD_STK), 0) AS CANTIDAD ' +
        '  FROM fza_articulos_stockactual ' +
        ' WHERE CODIGO_UNIDAD_STK = :SKU ' +
        '   AND CODIGO_ALM_STK = :ALMACEN';
      oConsulta.ParamByName('ALMACEN').AsString := ACodigoAlmacen;
    end
    else
    begin
      oConsulta.SQL.Text :=
        'SELECT COALESCE(SUM(CANTIDAD_STK), 0) AS CANTIDAD ' +
        '  FROM fza_articulos_stockactual ' +
        ' WHERE CODIGO_UNIDAD_STK = :SKU';
    end;
    oConsulta.ParamByName('SKU').AsString := ACodigoSku;
    oConsulta.Open;
    Result := oConsulta.FieldByName('CANTIDAD').AsFloat;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TCajaStockRepositorio.SkuSinControlStock(
  const ACodigoSku: string): Boolean;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'SELECT A.TIPO_ART ' +
      '  FROM fza_articulos_skus S ' +
      '  JOIN fza_articulos A ON A.CODIGO_ART_ART = S.CODIGO_ART_SKU ' +
      ' WHERE S.CODIGO_UNIDAD_SKU = :SKU';
    oConsulta.ParamByName('SKU').AsString := ACodigoSku;
    oConsulta.Open;
    Result := (not oConsulta.IsEmpty) and
      (Trim(oConsulta.FieldByName('TIPO_ART').AsString) <> '') and
      not SameText(Trim(oConsulta.FieldByName('TIPO_ART').AsString),
        'ESTANDAR');
  finally
    FreeAndNil(oConsulta);
  end;
end;

end.
