unit UniDataCanalesPedidos;

interface

uses
  System.JSON, UniDataCanalesBase;

type
  TLineaCanal = record
    SKU, Articulo, Texto, Tipo: string;
    Cantidad, Neto, Bruto, IVA: Currency;
  end;

  TPedidoCanal = class(TConsultasCanal)
  private
    FLineas: TArray<TLineaCanal>;
    FFecha, FNombre, FEmail, FDireccion, FCiudad, FCP: string;
    FReceptor, FDestino, FPoblacion, FPostal: string;
    FNeto, FBruto, FTotal, FPortes, FBasePortes: Currency;
    function Dinero(V: TJSONValue; const Ruta: string): Currency;
    procedure Agregar(const SKU, Descripcion: string;
      Cantidad, Base, Total: Currency);
    procedure Shopify(P: TJSONValue);
    procedure Amazon(P: TJSONValue);
    procedure AliExpress(P: TJSONValue);
    procedure GuardarPedido;
  public
    procedure Importar;
    procedure Recibir;
  end;

implementation

uses
  System.SysUtils, System.DateUtils, System.Math, System.StrUtils,
  System.RegularExpressions, inLibCanalesApi;

function TPedidoCanal.Dinero(V: TJSONValue; const Ruta: string): Currency;
var
  M: TJSONValue;
begin
  M := Campo(V, Ruta);
  Exigir(Primero(Valor(M, 'currencyCode'), Valor(M, 'currency_code')) =
    Cuenta('MONEDA_MPCON'), 'MONEDA_DISTINTA');
  Result := DecimalCanal(Valor(M, 'amount'));
end;

procedure TPedidoCanal.Agregar(const SKU, Descripcion: string;
  Cantidad, Base, Total: Currency);
var
  A: TJSONValue;
  L: TLineaCanal;
begin
  Exigir((Cantidad > 0) and (Total >= 0), 'IMPORTE_INVALIDO');
  A := Fila('SELECT a.CODIGO_ART_ART, a.TIPO_IVA_ART, i.TIPO_MPIVA,' +
    ' i.PORCENTAJE_MPIVA FROM fza_articulos a' +
    ' LEFT JOIN fza_articulos_skus s ON a.CODIGO_ART_ART=s.CODIGO_ART_SKU' +
    ' LEFT JOIN fzu_marketplaces_iva i ON i.ID_MPCON_MPIVA=:c' +
    ' AND i.SKU_MPIVA=:u WHERE COALESCE(s.CODIGO_UNIDAD_SKU,' +
    ' a.CODIGO_ART_ART)=:sku AND (s.CODIGO_UNIDAD_SKU IS NOT NULL' +
    ' OR a.ESVARIACION_ART=''N'')', [Id, SKU, SKU]);
  Exigir(Assigned(A), 'SKU_DESCONOCIDO');
  L.Articulo := Valor(A, 'CODIGO_ART_ART');
  L.Tipo := Primero(Valor(A, 'TIPO_MPIVA'), Valor(A, 'TIPO_IVA_ART'));
  L.SKU := SKU;
  L.Texto := Descripcion;
  L.Cantidad := Cantidad;
  L.Bruto := Total;
  if Valor(A, 'PORCENTAJE_MPIVA') <> '' then
  begin
    L.IVA := DecimalCanal(Valor(A, 'PORCENTAJE_MPIVA'));
    if Cuenta('CANAL_MPCON') = 'aliexpress' then
      Base := SimpleRoundTo(Total / (1 + L.IVA / 100), -2);
    Exigir(Abs(Base * (1 + L.IVA / 100) - Total) <= 0.010001,
      'IVA_NO_COINCIDE_CON_CANAL');
  end
  else
  begin
    Exigir((Cuenta('CANAL_MPCON') <> 'aliexpress') or (Total = 0),
      'ALIEXPRESS_FALTA_IVA_SKU');
    L.IVA := 0;
    if Base > 0 then
      L.IVA := (Total - Base) * 100 / Base;
  end;
  Exigir((Base >= 0) and (Total >= Base) and
    ((Base > 0) or (Total = 0)), 'IMPUESTO_INVALIDO');
  L.Neto := Base;
  FNeto := FNeto + Base;
  FBruto := FBruto + Total;
  FLineas := FLineas + [L];
end;

procedure TPedidoCanal.Shopify(P: TJSONValue);
var
  L, D, A, B: TJSONValue;
  Precio, Base, Bruto: Currency;

  procedure Impuestos(V: TJSONValue);
  var
    T: TJSONValue;
    IVA: Currency;
  begin
    IVA := 0;
    for T in Lista(V, 'taxLines') do
      IVA := IVA + Dinero(T, 'priceSet.shopMoney');
    Base := Precio;
    Bruto := Precio;
    if Valor(P, 'taxesIncluded') = 'true' then
      Base := Base - IVA
    else
      Bruto := Bruto + IVA;
  end;

begin
  FFecha := Valor(P, 'createdAt');
  FTotal := Dinero(P, 'totalPriceSet.shopMoney');
  FEmail := Valor(P, 'email');
  A := Campo(P, 'billingAddress');
  B := Campo(P, 'shippingAddress');
  if A = nil then
    A := B;
  if B = nil then
    B := A;
  FNombre := Primero(Valor(A, 'name'), 'Shopify');
  FDireccion := Valor(A, 'address1');
  FCiudad := Valor(A, 'city');
  FCP := Valor(A, 'zip');
  FReceptor := Valor(B, 'name');
  FDestino := Valor(B, 'address1');
  FPoblacion := Valor(B, 'city');
  FPostal := Valor(B, 'zip');
  for L in Lista(P, 'lineItems.nodes') do
  begin
    Precio := Dinero(L, 'originalTotalSet.shopMoney');
    for D in Lista(L, 'discountAllocations') do
      Precio := Precio - Dinero(D, 'allocatedAmountSet.shopMoney');
    Impuestos(L);
    Agregar(Valor(L, 'sku'), Valor(L, 'name'),
      DecimalCanal(Valor(L, 'quantity')), Base, Bruto);
  end;
  Exigir(Valor(P, 'shippingLines.pageInfo.hasNextPage') <> 'true',
    'SHOPIFY_DEMASIADOS_PORTES');
  for L in Lista(P, 'shippingLines.nodes') do
  begin
    Precio := Dinero(L, 'discountedPriceSet.shopMoney');
    Impuestos(L);
    FPortes := FPortes + Bruto;
    FBasePortes := FBasePortes + Base;
  end;
end;

procedure TPedidoCanal.Amazon(P: TJSONValue);
var
  L, B, D: TJSONValue;
  Base, IVA, Portes, Impuesto, Parte, Monto: Currency;
  Tipo: string;
  ConPortes: Boolean;
begin
  FFecha := Valor(P, 'createdTime');
  FTotal := Dinero(P, 'proceeds.grandTotal');
  FReceptor := Valor(P, 'recipient.deliveryAddress.name');
  FNombre := Primero(Valor(P, 'buyer.buyerName'),
    Primero(FReceptor, 'Amazon'));
  FEmail := Valor(P, 'buyer.buyerEmail');
  FDestino := Valor(P, 'recipient.deliveryAddress.addressLine1');
  FPoblacion := Valor(P, 'recipient.deliveryAddress.city');
  FPostal := Valor(P, 'recipient.deliveryAddress.postalCode');
  for L in Lista(P, 'orderItems') do
  begin
    Base := 0;
    IVA := 0;
    Portes := 0;
    Impuesto := 0;
    ConPortes := False;
    for B in Lista(L, 'proceeds.breakdowns') do
      if (Valor(B, 'type') = 'SHIPPING') and (Dinero(B, 'subtotal') <> 0) then
        ConPortes := True;
    for B in Lista(L, 'proceeds.breakdowns') do
    begin
      Tipo := Valor(B, 'type');
      Monto := Dinero(B, 'subtotal');
      if Tipo = 'ITEM' then
        Base := Base + Monto
      else if Tipo = 'SHIPPING' then
        Portes := Portes + Monto
      else if MatchStr(Tipo, ['DISCOUNT', 'TAX']) then
      begin
        Parte := 0;
        Exigir(not ConPortes or (Monto = 0) or
          (Lista(B, 'detailedBreakdowns').Count > 0),
          'AMAZON_DESGLOSE_INSUFICIENTE');
        for D in Lista(B, 'detailedBreakdowns') do
          if Valor(D, 'subtype') = 'SHIPPING' then
            Parte := Parte + Dinero(D, 'value');
        if Tipo = 'TAX' then
        begin
          Impuesto := Impuesto + Parte;
          IVA := IVA + Monto - Parte;
        end
        else
        begin
          Portes := Portes - Abs(Parte);
          Base := Base - Abs(Monto) + Abs(Parte);
        end;
      end
      else
        Exigir(Monto = 0, 'AMAZON_CONCEPTO_NO_MAPEADO');
    end;
    Exigir(Base + IVA + Portes + Impuesto = Dinero(L, 'proceeds.proceedsTotal'),
      'AMAZON_DESGLOSE_NO_CUADRA');
    FPortes := FPortes + Portes + Impuesto;
    FBasePortes := FBasePortes + Portes;
    Agregar(Valor(L, 'product.sellerSku'), Valor(L, 'product.title'),
      DecimalCanal(Valor(L, 'quantityOrdered')), Base, Base + IVA);
  end;
end;

procedure TPedidoCanal.AliExpress(P: TJSONValue);
var
  L: TJSONValue;
begin
  FFecha := Valor(P, 'gmt_create');
  FTotal := Dinero(P, 'pay_amount');
  FNombre := Primero(Valor(P, 'buyer_signer_fullname'),
    Primero(Valor(P, 'buyer_login_id'), 'AliExpress'));
  FReceptor := Valor(P, 'direccion.contact_person');
  FDestino := Valor(P, 'direccion.detail_address');
  FPoblacion := Valor(P, 'direccion.city');
  FPostal := Valor(P, 'direccion.zip');
  for L in Lista(P, 'product_list.order_product_dto') do
  begin
    Agregar(Valor(L, 'sku_code'), Valor(L, 'product_name'),
      DecimalCanal(Valor(L, 'product_count')), 0,
      Dinero(L, 'total_product_amount'));
    if Assigned(Campo(L, 'logistics_amount')) then
      FPortes := FPortes + Dinero(L, 'logistics_amount');
  end;
end;

procedure TPedidoCanal.GuardarPedido;
var
  Empresa, Almacen, Serie, Cliente, Documento, Fecha: string;
  L: TLineaCanal;
  I: Integer;
begin
  Exigir(Length(FLineas) > 0, 'PEDIDO_SIN_LINEAS');
  if (FPortes <> 0) or (FBasePortes <> 0) then
    Agregar(Cuenta('SKU_PORTES_MPCON'), 'Gastos de envío', 1,
      FBasePortes, FPortes);
  Exigir(FBruto = FTotal, 'TOTALES_NO_CUADRAN');
  Fecha := Copy(FFecha, 1, 10);
  Exigir(TRegEx.IsMatch(Fecha, '^\d{4}-\d{2}-\d{2}$'), 'FECHA_INVALIDA');
  Empresa := Cuenta('CODIGO_EMP_MPCON');
  Almacen := Cuenta('CODIGO_ALM_MPCON');
  Serie := Cuenta('SERIE_MPCON');
  Cliente := Cuenta('CLIENTE_MPCON');
  Exigir(Assigned(Fila('SELECT 1 FROM fza_clientes ' +
    'WHERE CODIGO_CLI_CLI=:c', [Cliente])), 'CLIENTE_NO_CONFIGURADO');
  Ejecutar('CALL PRC_GET_NEXT_CONTADOR(''PE'',:e,:s,''CANALES'',@numero)',
    [Empresa, Serie]);
  Documento := Valor(Fila('SELECT @numero AS DOCUMENTO', []), 'DOCUMENTO');
  Exigir(Documento <> '', 'REVISE_CONTADOR');
  Ejecutar(
    'INSERT INTO fza_pedidos (NUMERO_PED,SERIE_PED,FECHA_PED,' +
    'ESTADO_PED,CODIGO_EMP_PED,CODIGO_ALM_PED, CODIGO_CLI_PED,' +
    'RAZON_SOCIAL_CLIENTE_FISCAL_PED,EMAIL_CLIENTE_PED, ' +
    'DIRECCION1_CLIENTE_FISCAL_PED,POBLACION_CLIENTE_FISCAL_PED, ' +
    'CODIGO_POSTAL_CLIENTE_FISCAL_PED,NOMBRE_CLI_ENVIO_PED, ' +
    'DIRECCION1_CLIENTE_ENVIO_PED,POBLACION_CLIENTE_ENVIO_PED, ' +
    'CODIGO_POSTAL_CLIENTE_ENVIO_PED,TOTAL_BASES_PED,' +
    'TOTAL_IMPUESTOS_PED, TOTAL_LIQUIDO_PED,CONTADOR_LINEAS_PED,' +
    'INSTANTE_ALTA,USUARIO_ALTA,USUARIO_MODIF) VALUES (:p1,:p2,' +
    ':p3,''IMPORTADO'',:p4,:p5,:p6,:p7,:p8,:p9,:p10,:p11,:p12,' +
    ':p13,:p14,:p15, :p16,:p17,:p18,:p19,NOW(),''CANALES'',' +
    '''CANALES'')',
    [Documento, Serie, Fecha, Empresa, Almacen, Cliente, FNombre, FEmail,
     FDireccion, FCiudad, FCP, Primero(FReceptor, FNombre), FDestino,
     FPoblacion, FPostal, Numero(FNeto), Numero(FBruto - FNeto),
     Numero(FBruto), Format('%.8d', [Length(FLineas) * 10])]);
  I := 0;
  for L in FLineas do
  begin
    Inc(I, 10);
    Ejecutar(
    'INSERT INTO fza_pedidos_lineas (NUMERO_PED_PEDLIN,' +
    'SERIE_PED_PEDLIN,LINEA_PEDLIN,CODIGO_ART_PEDLIN, ' +
    'CODIGO_UNIDAD_PEDLIN,DESCRIPCION_ARTICULO_PEDLIN,' +
    'CANTIDAD_PEDLIN, CANTIDAD_PENDIENTE_PEDLIN,' +
    'ESENTREGADA_PEDLIN,CODIGO_ALMACEN_PEDLIN, ' +
    'TIPO_IVA_ARTICULO_PEDLIN,PORCENTAJE_IVA_PEDLIN, ' +
    'PRECIO_VENTA_SIVA_ARTICULO_PEDLIN,' +
    'PRECIO_VENTA_CIVA_ARTICULO_PEDLIN, TOTAL_PEDLIN,' +
    'INSTANTE_ALTA,USUARIO_ALTA,USUARIO_MODIF) VALUES (:p20,:p21,' +
    ':p22,:p23,:p24,:p25,:p26,:p27,''N'',:p28,:p29,:p30,:p31,:p32,' +
    ':p33,NOW(),''CANALES'',' +
    '''CANALES'')',
      [Documento, Serie, Format('%.4d', [I]), L.Articulo, L.SKU, L.Texto,
       Numero(L.Cantidad), Numero(L.Cantidad), Almacen, L.Tipo, Numero(L.IVA),
       Numero(L.Neto / L.Cantidad), Numero(L.Bruto / L.Cantidad),
       Numero(L.Neto)]);
  end;
  Ejecutar('UPDATE fzu_marketplaces_pedidos SET SERIE_MPPED=:s,' +
    ' NUMERO_MPPED=:n WHERE ID_MPCON_MPPED=:c AND EXTERNO_MPPED=:e',
    [Serie, Documento, Id, Canal.Clave]);
end;

procedure TPedidoCanal.Importar;
var
  Registro, P: TJSONValue;
begin
  Registro := Fila('SELECT PEDIDO_MPPED,NUMERO_MPPED FROM' +
    ' fzu_marketplaces_pedidos WHERE ID_MPCON_MPPED=:c' +
    ' AND EXTERNO_MPPED=:e FOR UPDATE', [Id, Canal.Clave]);
  Exigir(Assigned(Registro), 'PEDIDO_NO_RECIBIDO');
  if Valor(Registro, 'NUMERO_MPPED') = '' then
  begin
    P := Campo(Json(Valor(Registro, 'PEDIDO_MPPED')), 'origen');
    Exigir(Assigned(P), 'PEDIDO_INCOMPLETO');
    if Cuenta('CANAL_MPCON') = 'shopify' then
      Shopify(P)
    else if Cuenta('CANAL_MPCON') = 'amazon' then
      Amazon(P)
    else
      AliExpress(P);
    GuardarPedido;
  end;
end;

procedure TPedidoCanal.Recibir;
var
  Cursor, P: TJSONValue;
  Actual, Nuevo, Externo: string;
  Desde, Hasta: TDateTime;
begin
  Actual := Valor(Fila('SELECT CURSOR_MPCUR FROM fzu_marketplaces_cursor' +
    ' WHERE ID_MPCON_MPCUR=:c', [Id]), 'CURSOR_MPCUR');
  Cursor := Json(Primero(Actual, '{}'));
  Canal.Inicio := Primero(Valor(Cursor, 'inicio'),
    Cuenta('PEDIDOS_DESDE_MPCON'));
  Exigir(TRegEx.IsMatch(Canal.Inicio, '(Z|[+-]\d\d:\d\d)$'),
    'FECHA_INICIAL_SIN_ZONA');
  Desde := ISO8601ToDate(Canal.Inicio, True);
  Hasta := Min(IncDay(Desde), IncMinute(TTimeZone.Local.ToUniversalTime(Now),
    -3));
  Canal.Fin := Primero(Valor(Cursor, 'fin'), DateToISO8601(Hasta, True));
  Canal.Pagina := Valor(Cursor, 'pagina');
  if Desde < ISO8601ToDate(Canal.Fin, True) then
  begin
    Canal.Pedidos := Guardar(TJSONArray.Create) as TJSONArray;
    Canal.Preparar;
    Canal.Recibir;
    if Canal.Siguiente = '' then
      Nuevo := Obj(['inicio', Q(Canal.Fin)])
    else
      Nuevo := Obj(['inicio', Q(Canal.Inicio), 'fin', Q(Canal.Fin),
        'pagina', Q(Canal.Siguiente)]);
    BD.StartTransaction;
    try
      Ejecutar('INSERT INTO fzu_marketplaces_cursor VALUES (:c,'''')' +
        ' ON DUPLICATE KEY UPDATE ID_MPCON_MPCUR=ID_MPCON_MPCUR', [Id]);
      Exigir(Valor(Fila('SELECT CURSOR_MPCUR FROM fzu_marketplaces_cursor' +
        ' WHERE ID_MPCON_MPCUR=:c FOR UPDATE', [Id]), 'CURSOR_MPCUR') =
        Actual, 'CURSOR_MODIFICADO');
      for P in Canal.Pedidos do
      begin
        Externo := Valor(P, 'id');
        Ejecutar('INSERT INTO fzu_marketplaces_pedidos' +
          ' (ID_MPCON_MPPED,EXTERNO_MPPED,PEDIDO_MPPED) VALUES (:c,:e,:p)' +
          ' ON DUPLICATE KEY UPDATE EXTERNO_MPPED=EXTERNO_MPPED',
          [Id, Externo, P.ToJSON]);
        Encolar('PEDIDO', Externo);
      end;
      Ejecutar('UPDATE fzu_marketplaces_cursor SET CURSOR_MPCUR=:n ' +
        'WHERE ID_MPCON_MPCUR=:c', [Nuevo, Id]);
      BD.Commit;
    except
      BD.Rollback;
      raise;
    end;
  end;
end;

end.
