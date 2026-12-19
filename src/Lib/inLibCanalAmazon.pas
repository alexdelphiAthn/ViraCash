unit inLibCanalAmazon;

interface

uses
  System.JSON, inLibCanalesApi;

type
  TCanalAmazon = class(TCanal)
  private
    FMercado, FTipo: string;
    function Atributos(V: TJSONValue): TJSONObject;
    function Imagenes(const SKU: string; Actual: TJSONValue): string;
    procedure EnviarSKU(V: TJSONValue);
  public
    procedure Preparar; override;
    procedure Enviar; override;
    procedure Recibir; override;
  end;

implementation

uses
  System.SysUtils, System.StrUtils;

procedure TCanalAmazon.Preparar;
var
  R: TJSONValue;
  Region: string;
begin
  Region := Config('REGION_MPAZ');
  FMercado := Config('MERCADO_MPAZ');
  Exigir(MatchStr(Region, ['eu', 'na', 'fe']) and (FMercado <> '')
    and (Config('VENDEDOR_MPAZ') <> ''), 'AMAZON_CONFIGURACION');
  URLBase := 'https://sellingpartnerapi-' + Region + '.amazon.com';
  if Config('CLIENT_ID_MPAZ') <> '' then
  begin
    R := Peticion('POST', 'https://api.amazon.com/auth/o2/token',
      'grant_type=refresh_token&client_id=' + URLCod(Config('CLIENT_ID_MPAZ'))
      + '&client_secret=' + URLCod(Secreto('CLIENT_SECRET'))
      + '&refresh_token=' + URLCod(Secreto('REFRESH_TOKEN')), '', True);
    Token := Valor(R, 'access_token');
    Exigir(Token <> '', 'AMAZON_LWA');
  end
  else
    Token := Secreto('TOKEN');
end;

function TCanalAmazon.Atributos(V: TJSONValue): TJSONObject;
var
  A: TJSONObject;
  P: TJSONValue;
  SKU, Destino: string;

  procedure Poner(const Nombre, Contenido: string);
  begin
    A.RemovePair(Nombre).Free;
    A.AddPair(Nombre, TJSONObject.ParseJSONValue(Contenido));
  end;

  procedure Texto(const Nombre, Dato: string);
  begin
    Poner(Nombre, Vector(Obj(['value', Q(Dato), 'language_tag',
      Q(Idioma.Replace('-', '_')), 'marketplace_id', Q(FMercado)])));
  end;

begin
  A := Json(Primero(Valor(Ficha, 'ATRIBUTOS_MPPUB'), '{}')) as TJSONObject;
  SKU := Valor(V, 'SKU');
  Texto('item_name', Titulo);
  if Descripcion <> '' then
    Texto('product_description', Descripcion);
  for P in Propiedades do
  begin
    Destino := Valor(P, 'DESTINO');
    if (Destino <> '') and MatchStr(Valor(P, 'SKU'), ['', SKU]) then
      Texto(Destino, Valor(P, 'DATO'));
  end;
  for P in Opciones do
    if (Valor(P, 'SKU') = SKU) and (Valor(P, 'TIPO') <> '') then
    begin
      Destino := Valor(P, 'DESTINO');
      if (Destino = '') and (Valor(P, 'TIPO') = 'CO') then
        Destino := 'color';
      if Destino <> '' then
        Texto(Destino, Valor(P, 'DATO'));
    end;
  Poner('purchasable_offer', Vector(Obj(['currency', Q(Config('MONEDA_MPCON')),
    'marketplace_id', Q(FMercado), 'our_price', Vector(Obj(['schedule',
    Vector(Obj(['value_with_tax',
      Numero(DecimalCanal(Valor(V, 'PRECIO')))]))]))])));
  Result := A;
end;

function TCanalAmazon.Imagenes(const SKU: string; Actual: TJSONValue): string;
var
  Foto, Dato: TJSONValue;
  I: Integer;
  Nombre: string;
  URLs: TArray<string>;
begin
  Result := '';
  for Foto in Fotos do
    if MatchStr(Valor(Foto, 'SKU_MPFOT'), ['', SKU]) then
      URLs := URLs + [Valor(Foto, 'URL_MPFOT')];
  Exigir(Length(URLs) <= 9, 'AMAZON_DEMASIADAS_FOTOS');
  for I := 0 to 8 do
  begin
    Nombre := 'main_product_image_locator';
    if I > 0 then
      Nombre := 'other_product_image_locator_' + I.ToString;
    if I < Length(URLs) then
      Sumar(Result, Obj(['op', Q('replace'), 'path', Q('/attributes/' +
        Nombre), 'value', Vector(Obj(['media_location', Q(URLs[I]),
        'marketplace_id', Q(FMercado)]))]))
    else
      for Dato in Lista(Actual, 'attributes.' + Nombre) do
        if Valor(Dato, 'marketplace_id') = FMercado then
          Sumar(Result, Obj(['op', Q('delete'), 'path',
            Q('/attributes/' + Nombre), 'value', Vector(Obj([
            'marketplace_id', Q(FMercado)]))]));
  end;
end;

procedure TCanalAmazon.EnviarSKU(V: TJSONValue);
const
  Cabecera = 'x-amz-access-token';
var
  SKU, URL, Cambios: string;
  R, Incidencia: TJSONValue;
  A: TJSONObject;
  P: TJSONPair;
begin
  SKU := Valor(V, 'SKU');
  if Operacion = 'STOCK' then
    SKU := Clave;
  URL := URLBase + '/listings/2021-08-01/items/' +
    URLCod(Config('VENDEDOR_MPAZ')) + '/' + URLCod(SKU) +
    '?marketplaceIds=' + URLCod(FMercado);
  R := nil;
  if Operacion = 'STOCK' then
    Cambios := Obj(['op', Q('merge'), 'path',
      Q('/attributes/fulfillment_availability'), 'value', Vector(Obj([
      'fulfillment_channel_code', Q('DEFAULT'), 'marketplace_id',
      Q(FMercado), 'quantity', Cantidad(SKU)]))])
  else if Operacion = 'FOTOS' then
  begin
    R := Peticion('GET', URL + '&includedData=attributes', '',
      Cabecera, False, True);
    if not Assigned(R) then
      raise ETemporal.Create('AMAZON_SKU_PENDIENTE');
    Cambios := Imagenes(SKU, R);
    R := nil;
  end
  else
  begin
    A := Atributos(V);
    if Peticion('GET', URL, '', Cabecera, False, True) = nil then
      R := Peticion('PUT', URL, Obj(['productType', Q(FTipo),
        'requirements', Q('LISTING'), 'attributes', A.ToJSON]), Cabecera)
    else
      for P in A do
        Sumar(Cambios, Obj(['op', Q('replace'), 'path',
          Q('/attributes/' + P.JsonString.Value), 'value',
          P.JsonValue.ToJSON]));
  end;
  if Cambios <> '' then
  begin
    R := Peticion('PATCH', URL, Obj(['productType', Q(FTipo),
      'patches', Vector(Cambios)]), Cabecera, False, True);
    if not Assigned(R) then
      raise ETemporal.Create('AMAZON_SKU_PENDIENTE');
  end;
  if Assigned(R) then
  begin
    Exigir(Valor(R, 'status') = 'ACCEPTED', 'AMAZON_LISTING_RECHAZADO');
    for Incidencia in Lista(R, 'issues') do
      Exigir(Valor(Incidencia, 'severity') <> 'ERROR', 'AMAZON_LISTING_ERROR');
  end;
end;

procedure TCanalAmazon.Enviar;
var
  V: TJSONValue;
begin
  FTipo := Primero(Categoria, Primero(Config('TIPO_PRODUCTO_MPAZ'), 'PRODUCT'));
  if Operacion = 'STOCK' then
    EnviarSKU(nil)
  else
    for V in Variantes do
      EnviarSKU(V);
end;

procedure TCanalAmazon.Recibir;
var
  R, P: TJSONValue;
  URL: string;
begin
  URL := URLBase + '/orders/2026-01-01/orders?lastUpdatedAfter=' +
    URLCod(Inicio) + '&lastUpdatedBefore=' + URLCod(Fin) +
    '&marketplaceIds=' + URLCod(FMercado) +
    '&includedData=PROCEEDS,BUYER,RECIPIENT,FULFILLMENT&maxResultsPerPage=20';
  if Pagina <> '' then
    URL := URL + '&paginationToken=' + URLCod(Pagina);
  R := Peticion('GET', URL, '', 'x-amz-access-token');
  Exigir(Campo(R, 'orders') is TJSONArray, 'AMAZON_PEDIDOS');
  for P in Lista(R, 'orders') do
    if MatchStr(Valor(P, 'fulfillment.fulfillmentStatus'),
      ['UNSHIPPED', 'PARTIALLY_SHIPPED', 'SHIPPED']) then
      Anotar(Valor(P, 'orderId'), P);
  Siguiente := Valor(R, 'pagination.nextToken');
end;

end.
