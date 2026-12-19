unit inLibCanalShopify;

interface

uses
  System.JSON, inLibCanalesApi;

type
  TCanalShopify = class(TCanal)
  private
    function Graph(const Consulta, Variables: string;
      const Mutacion: string = ''): TJSONValue;
    function DatosFicha(Producto: TJSONValue): string;
    procedure Traducir(const Id: string);
    procedure Stock;
    function Handle: string;
  public
    procedure Preparar; override;
    procedure Enviar; override;
    procedure Recibir; override;
  end;

implementation

uses
  System.SysUtils, System.Hash, System.NetEncoding, System.StrUtils,
  System.RegularExpressions;

const
  GProducto =
    'query Producto($handle:String!) { shop{currencyCode ' +
    'taxesIncluded} productByIdentifier(identifier:{handle:$handle}' +
    ') { id variants(first:250){nodes{id sku} pageInfo{hasNextPage}' +
    '} } }';
  GFicha =
    'mutation Ficha($ident:ProductSetIdentifiers!, ' +
    '$input:ProductSetInput!) { ' +
    'productSet(identifier:$ident,input:$input,synchronous:true){' +
    'product{id} userErrors{code message}} }';
  GPedido =
    'query Pedido($id:ID!,$after:String) { order(id:$id){id ' +
    'createdAt currencyCode taxesIncluded cancelledAt email ' +
    'billingAddress{name address1 city zip} shippingAddress{name ' +
    'address1 city zip} totalPriceSet{shopMoney{amount ' +
    'currencyCode}} shippingLines(first:20){nodes{' +
    'discountedPriceSet{shopMoney{amount currencyCode}} taxLines{' +
    'priceSet{shopMoney{amount currencyCode}}}} pageInfo{' +
    'hasNextPage}} lineItems(first:100,after:$after){nodes{sku name ' +
    'quantity originalTotalSet{shopMoney{amount currencyCode}} ' +
    'discountAllocations{allocatedAmountSet{shopMoney{amount ' +
    'currencyCode}}} taxLines{priceSet{shopMoney{amount ' +
    'currencyCode}}}} pageInfo{hasNextPage endCursor}} } }';
  GBuscarSKU =
    'query BuscarSKU($q:String!,$ubicacion:ID!){ ' +
    'productVariants(first:2,query:$q){nodes{sku product{handle} ' +
    'inventoryItem{id inventoryLevel(locationId:$ubicacion){' +
    'quantities(names:["available"]){quantity}}}}}}';
  GActivar =
    'mutation Activar($item:ID!,$ubicacion:ID!,$key:String!){ ' +
    'inventoryActivate(inventoryItemId:$item,locationId:$ubicacion) ' +
    '@idempotent(key:$key){ inventoryLevel{' +
    'quantities(names:["available"]){quantity}} userErrors{message}' +
    '}}';
  GStock =
    'mutation ' +
    'Stock($input:InventorySetQuantitiesInput!,$key:String!){ ' +
    'inventorySetQuantities(input:$input) @idempotent(key:$key){' +
    'userErrors{code message}}}';
  GDigests =
    'query Digests($id:ID!){translatableResource(resourceId:$id){ ' +
    'translatableContent{key digest}}}';
  GTraducir =
    'mutation Traducir($id:ID!,$t:[TranslationInput!]!){ ' +
    'translationsRegister(resourceId:$id,translations:$t){' +
    'userErrors{message}}}';
  GPublicar =
    'mutation Publicar($id:ID!,$p:ID!){publishablePublish(id:$id, ' +
    'input:[{publicationId:$p}]){userErrors{message}}}';
  GPedidos =
    'query Pedidos($q:String!,$after:String){ ' +
    'orders(first:10,sortKey:UPDATED_AT,query:$q,after:$after){' +
    'nodes{id} pageInfo{hasNextPage endCursor}}}';

procedure TCanalShopify.Preparar;
begin
  Exigir(TRegEx.IsMatch(Config('TIENDA_MPSH'),
    '^[a-z0-9][a-z0-9-]{0,62}$'), 'TIENDA_INVALIDA');
  URLBase := 'https://' + Config('TIENDA_MPSH') +
    '.myshopify.com/admin/api/2026-04/graphql.json';
  Token := Secreto('TOKEN');
end;

function TCanalShopify.Handle: string;
begin
  Result := 'viracash-' + THashSHA2.GetHashString(Articulo)
    .ToLower.Substring(0, 32);
end;

function TCanalShopify.Graph(const Consulta, Variables,
  Mutacion: string): TJSONValue;
var
  R, E: TJSONValue;
  Codigo: string;
begin
  R := Peticion('POST', URLBase,
    Obj(['query', Q(Consulta), 'variables', Variables]),
    'X-Shopify-Access-Token');
  for E in Lista(R, 'errors') do
  begin
    Codigo := Valor(E, 'extensions.code');
    if MatchStr(Codigo, ['THROTTLED', 'INTERNAL_SERVER_ERROR']) then
      raise ETemporal.Create('SHOPIFY_OCUPADO');
    raise ECanal.Create('SHOPIFY_GRAPHQL');
  end;
  Result := Campo(R, 'data');
  if Mutacion <> '' then
  begin
    Result := Campo(Result, Mutacion);
    Exigir(Campo(Result, 'userErrors') is TJSONArray, 'SHOPIFY_RESPUESTA');
    for E in Lista(Result, 'userErrors') do
    begin
      Codigo := Valor(E, 'code');
      if Codigo = 'CHANGE_FROM_QUANTITY_STALE' then
        raise ETemporal.Create('SHOPIFY_STOCK_MODIFICADO');
      raise ECanal.Create('SHOPIFY_' + Primero(Codigo, 'VALIDACION'));
    end;
  end;
end;

procedure TCanalShopify.Stock;
var
  R, V, Item, Nivel: TJSONValue;
  Ubicacion, Ajuste, Anterior, Literal: string;
begin
  Ubicacion := Q(Config('UBICACION_MPSH'));
  Literal := Clave.Replace('\', '\\').Replace('"', '\"');
  R := Graph(GBuscarSKU, Obj(['q', Q('sku:"' + Literal + '"'),
    'ubicacion', Ubicacion]));
  Item := nil;
  for V in Lista(R, 'productVariants.nodes') do
    if (Valor(V, 'sku') = Clave) and (Valor(V, 'product.handle') = Handle) then
    begin
      Exigir(Item = nil, 'SHOPIFY_SKU_AMBIGUO');
      Item := Campo(V, 'inventoryItem');
    end;
  if Item = nil then
    raise ETemporal.Create('SHOPIFY_SKU_PENDIENTE');
  Nivel := Campo(Item, 'inventoryLevel');
  if Nivel = nil then
  begin
    R := Graph(GActivar, Obj(['item', Q(Valor(Item, 'id')),
      'ubicacion', Ubicacion, 'key', Q(Identificador + '-activar')]),
      'inventoryActivate');
    Nivel := Campo(R, 'inventoryLevel');
  end;
  Anterior := StrToInt(Valor(Nivel, 'quantities[0].quantity')).ToString;
  Ajuste := Obj(['inventoryItemId', Q(Valor(Item, 'id')),
    'locationId', Ubicacion, 'quantity', Cantidad(Clave),
    'changeFromQuantity', Anterior]);
  Graph(GStock, Obj(['key', Q(THashSHA2.GetHashString(
    Identificador + ':' + Anterior + ':' + Cantidad(Clave))),
    'input', Obj(['name', Q('available'), 'reason', Q('correction'),
    'quantities', Vector(Ajuste)])]), 'inventorySetQuantities');
end;

function TCanalShopify.DatosFicha(Producto: TJSONValue): string;
var
  V, O, Anterior: TJSONValue;
  Grupo: TJSONPair;
  Grupos: TJSONObject;
  Valores: TJSONArray;
  Nombre, Dato, Id, Opc, Vars, Tipos, Props, Cat: string;
  Existe: Boolean;
begin
  Exigir(Valor(Producto, 'variants.pageInfo.hasNextPage') <> 'true',
    'SHOPIFY_DEMASIADAS_VARIANTES');
  Grupos := Json('{}') as TJSONObject;
  for V in Variantes do
  begin
    Opc := '';
    Id := '';
    for Anterior in Lista(Producto, 'variants.nodes') do
      if Valor(Anterior, 'sku') = Valor(V, 'SKU') then
        Id := Q(Valor(Anterior, 'id'));
    for O in Opciones do
      if Valor(O, 'SKU') = Valor(V, 'SKU') then
      begin
        Nombre := Primero(Valor(O, 'TIPO'), 'Title');
        Dato := Primero(Valor(O, 'DATO'), 'Default Title');
        Sumar(Opc, Obj(['optionName', Q(Nombre), 'name', Q(Dato)]));
        Valores := Grupos.GetValue(Nombre) as TJSONArray;
        if Valores = nil then
        begin
          Valores := TJSONArray.Create;
          Grupos.AddPair(Nombre, Valores);
        end;
        Existe := False;
        for Anterior in Valores do
          Existe := Existe or (Valor(Anterior, 'name') = Dato);
        if not Existe then
          Valores.AddElement(TJSONObject.Create.AddPair('name', Dato));
      end;
    Sumar(Vars, Obj(['sku', Q(Valor(V, 'SKU')), 'id', Id,
      'price', Q(Valor(V, 'PRECIO')), 'inventoryItem', '{"tracked":true}',
      'optionValues', Vector(Opc)]));
  end;
  for Grupo in Grupos do
    Sumar(Tipos, Obj(['name', Q(Grupo.JsonString.Value),
      'values', Grupo.JsonValue.ToJSON]));
  for O in Propiedades do
    Sumar(Props, Obj(['nombre', Q(Primero(Valor(O, 'DESTINO'),
      Valor(O, 'NOMBRE'))), 'valor', Q(Valor(O, 'DATO')),
      'sku', Q(Valor(O, 'SKU'))]));
  if Categoria <> '' then
    Cat := Q(Categoria);
  Result := Obj(['handle', Q(Handle), 'title', Q(Titulo),
    'descriptionHtml', Q(TNetEncoding.HTML.Encode(Descripcion)),
    'productType', Q(Valor(Ficha, 'CODIGO_FAM_ART')), 'category', Cat,
    'status', Q(IfThen(Valor(Ficha, 'ESACTIVO_ART') = 'S',
      'ACTIVE', 'DRAFT')), 'productOptions', Vector(Tipos),
    'variants', Vector(Vars), 'metafields', Vector(Obj([
    'namespace', Q('viracash'), 'key', Q('caracteristicas'),
    'type', Q('json'), 'value', Q(Vector(Props))]))]);
end;

procedure TCanalShopify.Traducir(const Id: string);
var
  R, T, D: TJSONValue;
  Cambios, Nombre, Texto: string;
begin
  R := nil;
  for T in Textos do
    if Valor(T, 'IDIOMA_MPTXT') <> Idioma then
    begin
      if R = nil then
        R := Graph(GDigests, Obj(['id', Q(Id)]));
      for D in Lista(R, 'translatableResource.translatableContent') do
      begin
        Nombre := Valor(D, 'key');
        if MatchStr(Nombre, ['title', 'body_html']) then
        begin
          Texto := Valor(T, 'TITULO_MPTXT');
          if Nombre = 'body_html' then
            Texto := TNetEncoding.HTML.Encode(Valor(T, 'DESCRIPCION_MPTXT'));
          Sumar(Cambios, Obj(['key', Q(Nombre), 'value', Q(Texto),
            'locale', Q(Valor(T, 'IDIOMA_MPTXT').Split(['-'])[0]),
            'translatableContentDigest', Q(Valor(D, 'digest'))]));
        end;
      end;
    end;
  if Cambios <> '' then
    Graph(GTraducir, Obj(['id', Q(Id), 't', Vector(Cambios)]),
      'translationsRegister');
end;

procedure TCanalShopify.Enviar;
var
  R, P, F: TJSONValue;
  Id, Archivos, URL, Nombre: string;
begin
  if Operacion = 'STOCK' then
    Stock
  else
  begin
    R := Graph(GProducto, Obj(['handle', Q(Handle)]));
    P := Campo(R, 'productByIdentifier');
    if Operacion = 'FOTOS' then
    begin
      if P = nil then
        raise ETemporal.Create('SHOPIFY_ARTICULO_PENDIENTE');
      for F in Fotos do
      begin
        URL := Valor(F, 'URL_MPFOT');
        Nombre := THashSHA2.GetHashString(Articulo + ':' +
          Valor(F, 'SKU_MPFOT') + ':' + Valor(F, 'NOMBRE_MPFOT'));
        Sumar(Archivos, Obj(['originalSource', Q(URL),
          'contentType', Q('IMAGE'), 'alt', Q(Valor(F, 'NOMBRE_MPFOT')),
          'filename', Q(Nombre + ExtractFileExt(URL.Split(['?'])[0])),
          'duplicateResolutionMode', Q('REPLACE')]));
      end;
      Graph(GFicha, Obj(['ident', Obj(['id', Q(Valor(P, 'id'))]),
        'input', Obj(['files', Vector(Archivos)])]), 'productSet');
    end
    else
    begin
      Exigir((Valor(R, 'shop.currencyCode') = Config('MONEDA_MPCON'))
        and (Valor(R, 'shop.taxesIncluded') = IfThen(
        Valor(Ficha, 'ESIMP_INCL_TAR') = 'S', 'true', 'false')),
        'SHOPIFY_TARIFA_INCOMPATIBLE');
      R := Graph(GFicha, Obj(['ident', Obj(['handle', Q(Handle)]),
        'input', DatosFicha(P)]), 'productSet');
      Id := Valor(R, 'product.id');
      Exigir(Id <> '', 'SHOPIFY_FALTA_ID');
      Traducir(Id);
      if (Config('PUBLICACION_MPSH') <> '') and
        (Valor(Ficha, 'ESACTIVO_ART') = 'S') then
        Graph(GPublicar, Obj(['id', Q(Id), 'p',
          Q(Config('PUBLICACION_MPSH'))]), 'publishablePublish');
    end;
  end;
end;

procedure TCanalShopify.Recibir;
var
  R, Nodo, P, Extra, Linea, Info: TJSONValue;
  Filtro, Cursor: string;
begin
  Filtro := 'updated_at:>=''' + Inicio + ''' updated_at:<=''' +
    Fin + ''' financial_status:paid';
  R := Graph(GPedidos, Obj(['q', Q(Filtro), 'after',
    IfThen(Pagina = '', 'null', Q(Pagina))]));
  Exigir(Campo(R, 'orders.nodes') is TJSONArray, 'SHOPIFY_PEDIDOS');
  for Nodo in Lista(R, 'orders.nodes') do
  begin
    P := Campo(Graph(GPedido, Obj(['id', Q(Valor(Nodo, 'id')),
      'after', 'null'])), 'order');
    if Assigned(P) and (Campo(P, 'cancelledAt') = nil) then
    begin
      Info := Campo(P, 'lineItems.pageInfo');
      Cursor := '';
      while Valor(Info, 'hasNextPage') = 'true' do
      begin
        Exigir(Valor(Info, 'endCursor') <> Cursor, 'SHOPIFY_CURSOR');
        Cursor := Valor(Info, 'endCursor');
        Extra := Graph(GPedido, Obj(['id', Q(Valor(Nodo, 'id')),
          'after', Q(Cursor)]));
        Info := Campo(Extra, 'order.lineItems.pageInfo');
        Exigir(Assigned(Info), 'SHOPIFY_DETALLE');
        for Linea in Lista(Extra, 'order.lineItems.nodes') do
          Lista(P, 'lineItems.nodes').AddElement(Linea.Clone as TJSONValue);
      end;
      Anotar(Valor(Nodo, 'id'), P);
    end;
  end;
  if Valor(R, 'orders.pageInfo.hasNextPage') = 'true' then
  begin
    Siguiente := Valor(R, 'orders.pageInfo.endCursor');
    Exigir(Siguiente <> '', 'SHOPIFY_CURSOR');
  end;
end;

end.
