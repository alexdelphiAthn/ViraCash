unit UniDataStockConversionAlbaran;

interface

uses
  System.Classes, System.SysUtils, Uni, UniDataGen;

type
  TControlStockConversion = class
  private type
    TFalta = record
      Sku, Almacen, Lote: string;
      Cantidad, Disponible: Double;
    end;
  private
    FConsultar: TComprobacionStockLineaEvent;
    FConfirmadas, FPendientes: TArray<TFalta>;
    function Confirmada(const AFalta: TFalta): Boolean;
    procedure Preguntar;
  public
    procedure Comprobar(AConexion: TUniConnection;
      const ASerie, ANumero, AUltimaLinea: string);
  end;

procedure ConvertirConStock(AOrigen: TComponent; AConexion: TUniConnection;
  const AConvertir: TProc<TControlStockConversion>);

function StockDisponibleLineaVenta(AConexion: TUniConnection;
  const AArticulo, ASku, AAlmacen, ALote: string;
  out ADisponible: Double; ABloquear: Boolean = False): Boolean;

implementation

uses
  Data.DB, inLibErroresBBDD, inLibMsgArticulos;

type
  EConsultarStockConversion = class(EAbort);

function StockDisponibleLineaVenta(AConexion: TUniConnection;
  const AArticulo, ASku, AAlmacen, ALote: string;
  out ADisponible: Double; ABloquear: Boolean): Boolean;
var
  q: TUniQuery;
  Bloqueo: string;
begin
  ADisponible := 0;
  q := TUniQuery.Create(nil);
  try
    q.Connection := AConexion;
    Bloqueo := '';
    if ABloquear then
      Bloqueo := ' FOR UPDATE';
    q.SQL.Text :=
      'SELECT COALESCE((SELECT UPPER(TRIM(A.TIPO_ART)) ' +
      '                   FROM fza_articulos A ' +
      '                  WHERE A.CODIGO_ART_ART = :ART), ' +
      '                ''ESTANDAR'') AS TIPO, ' +
      '       COALESCE((SELECT SUM(S.CANTIDAD_STK) ' +
      '                   FROM fza_articulos_stockactual S ' +
      '                  WHERE S.CODIGO_UNIDAD_STK = :SKU ' +
      '                    AND S.CODIGO_ALM_STK = :ALM ' +
      '                    AND (:LOTE = '''' OR S.LOTE_STK = :LOTE)' +
      Bloqueo + '), 0) ' +
      '         AS DISPONIBLE';
    q.ParamByName('LOTE').AsString := ALote;
    q.ParamByName('ART').AsString := AArticulo;
    q.ParamByName('SKU').AsString := ASku;
    q.ParamByName('ALM').AsString := AAlmacen;
    q.Open;
    Result := q.FieldByName('TIPO').AsString <> 'SERVICIO';
    ADisponible := q.FieldByName('DISPONIBLE').AsFloat;
  finally
    q.Free;
  end;
end;

function TControlStockConversion.Confirmada(const AFalta: TFalta): Boolean;
var
  Anterior: TFalta;
begin
  Result := False;
  for Anterior in FConfirmadas do
    Result := Result or
      ((Anterior.Sku = AFalta.Sku) and (Anterior.Almacen = AFalta.Almacen)
       and (Anterior.Lote = AFalta.Lote) and
       (Anterior.Cantidad = AFalta.Cantidad) and
       (Anterior.Disponible = AFalta.Disponible));
end;

procedure TControlStockConversion.Comprobar(AConexion: TUniConnection;
  const ASerie, ANumero, AUltimaLinea: string);
var
  Q: TUniQuery;
  Falta: TFalta;
begin
  FPendientes := nil;
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := AConexion;
    // Un pedido puede añadir líneas a un albarán que ya movió stock.
    // Acumular las nuevas aunque la misma variante se lea varias veces.
    Q.SQL.Text :=
      'SELECT L.CODIGO_ART_ALBLIN AS ART, L.CODIGO_UNIDAD_ALBLIN AS SKU,' +
      ' COALESCE(NULLIF(L.CODIGO_ALMACEN_ALBLIN, ''''), A.CODIGO_ALM_ALB)' +
      ' AS ALM, COALESCE(L.LOTE_ALBLIN, '''') AS LOTE,' +
      ' SUM(L.CANTIDAD_ALBLIN) AS UDS FROM fza_albaranes_lineas L' +
      ' JOIN fza_albaranes A ON A.SERIE_ALB=L.SERIE_ALB_ALBLIN' +
      ' AND A.NUMERO_ALB=L.NUMERO_ALB_ALBLIN' +
      ' WHERE L.SERIE_ALB_ALBLIN=:SERIE AND L.NUMERO_ALB_ALBLIN=:NUMERO' +
      ' AND L.LINEA_ALBLIN>:DESDE AND L.CANTIDAD_ALBLIN>0' +
      ' AND L.CODIGO_UNIDAD_ALBLIN<>'''' GROUP BY ART, SKU, ALM, LOTE' +
      ' ORDER BY ALM, SKU, LOTE';
    Q.ParamByName('SERIE').AsString := ASerie;
    Q.ParamByName('NUMERO').AsString := ANumero;
    Q.ParamByName('DESDE').AsString := AUltimaLinea;
    Q.Open;
    while not Q.Eof do
    begin
      Falta.Sku := Q.FieldByName('SKU').AsString;
      Falta.Almacen := Q.FieldByName('ALM').AsString;
      Falta.Lote := Q.FieldByName('LOTE').AsString;
      Falta.Cantidad := Q.FieldByName('UDS').AsFloat;
      if StockDisponibleLineaVenta(AConexion, Q.FieldByName('ART').AsString,
        Falta.Sku, Falta.Almacen, Falta.Lote, Falta.Disponible, True) and
        (Falta.Cantidad > Falta.Disponible + 0.0000001) and
        not Confirmada(Falta) then
        FPendientes := FPendientes + [Falta];
      Q.Next;
    end;
  finally
    Q.Free;
  end;
  if Length(FPendientes) > 0 then
    raise EConsultarStockConversion.CreateFmt(
      SErrorStockInsuficienteLinea, [FPendientes[0].Sku]);
end;

procedure TControlStockConversion.Preguntar;
var
  Falta: TFalta;
begin
  for Falta in FPendientes do
  begin
    FConsultar(Falta.Sku, Falta.Almacen, Falta.Lote,
      Falta.Cantidad, Falta.Cantidad, Falta.Disponible);
    FConfirmadas := FConfirmadas + [Falta];
  end;
end;

procedure ConvertirConStock(AOrigen: TComponent; AConexion: TUniConnection;
  const AConvertir: TProc<TControlStockConversion>);
var
  Control: TControlStockConversion;
  Terminada: Boolean;
begin
  Control := TControlStockConversion.Create;
  try
    if AOrigen is TdmBase then
      Control.FConsultar := TdmBase(AOrigen).OnComprobarStockLinea;
    Terminada := False;
    repeat
      try
        AConvertir(Control);
        Terminada := True;
      except
        on E: EConsultarStockConversion do
        begin
          // FZ-ISSUE-3053. La conversión ya deshizo la operación. No
          // retener bloqueos al preguntar. Revalidar cantidades y saldo
          // dentro de la siguiente transacción antes de mover el stock.
          if AConexion.InTransaction or not Assigned(Control.FConsultar) then
            raise EStockNoConfirmado.Create(E.Message);
          Control.Preguntar;
        end;
      end;
    until Terminada;
  finally
    Control.Free;
  end;
end;

end.
