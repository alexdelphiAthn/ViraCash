unit inLibCanalAliExpress;

interface

uses
  System.JSON, inLibCanalesApi;

type
  TRegistroAlta = procedure(const Externo: string) of object;

  TCanalAliExpress = class(TCanal)
  private
    function Solicitar(const Metodo, Parametro, Datos: string): TJSONValue;
    function Producto(const URLs, Externo: string): string;
  public
    RegistrarAlta: TRegistroAlta;
    procedure Preparar; override;
    procedure Enviar; override;
    procedure Recibir; override;
  end;

implementation

uses
  Winapi.Windows, System.SysUtils, System.DateUtils, System.Hash,
  System.StrUtils, System.Classes, System.NetEncoding;

function CompararClaves(L: TStringList; I, J: Integer): Integer;
begin
  Result := CompareStr(L.Names[I], L.Names[J]);
end;

procedure TCanalAliExpress.Preparar;
begin
  URLBase := 'https://eco.taobao.com/router/rest';
  Exigir(Config('APP_KEY_MPAE') <> '', 'ALIEXPRESS_FALTA_APP_KEY');
  Token := Secreto('TOKEN');
end;

function TCanalAliExpress.Solicitar(const Metodo, Parametro,
  Datos: string): TJSONValue;
var
  Nombre, Mensaje, Firma, Codigo: string;
  Campos: TStringList;
  I: Integer;
  R: TJSONValue;
begin
  Nombre := 'aliexpress.solution.' + Metodo;
  Campos := TStringList.Create;
  try
    Campos.Values['method'] := Nombre;
    Campos.Values['app_key'] := Config('APP_KEY_MPAE');
    Campos.Values['session'] := Token;
    Campos.Values['v'] := '2.0';
    Campos.Values['format'] := 'json';
    Campos.Values['sign_method'] := 'hmac';
    Campos.Values['timestamp'] := FormatDateTime('yyyy-mm-dd hh:nn:ss',
      IncHour(TTimeZone.Local.ToUniversalTime(Now), 8));
    Campos.Values[Parametro] := Datos;
    Campos.CustomSort(CompararClaves);
    for I := 0 to Campos.Count - 1 do
    begin
      Firma := Firma + Campos.Names[I] + Campos.ValueFromIndex[I];
      Mensaje := Mensaje + Campos.Names[I] + '=' +
        URLCod(Campos.ValueFromIndex[I]) + '&';
    end;
    Mensaje := Mensaje + 'sign=' +
      THashMD5.GetHMAC(Firma, Secreto('SECRET')).ToUpper;
  finally
    Campos.Free;
  end;
  R := Peticion('POST', URLBase, Mensaje, '', True);
  Codigo := Valor(R, 'error_response.code');
  if MatchStr(Codigo, ['7', '15']) or
    Valor(R, 'error_response.sub_code').Contains('limit') then
    raise ETemporal.Create('ALIEXPRESS_OCUPADO');
  Exigir(Campo(R, 'error_response') = nil, 'ALIEXPRESS_API_' + Codigo);
  Result := Campo(R, Nombre.Replace('.', '_') + '_response');
  Exigir(Assigned(Result), 'ALIEXPRESS_RESPUESTA');
end;

function TCanalAliExpress.Producto(const URLs, Externo: string): string;
var
  T, V, P: TJSONValue;
  Titulos, Descripciones, Atributos, Vars, Opc, Id, SKU, Idiomas: string;

  procedure Texto(const Lengua, Nombre, Contenido: string);
  var
    IdiomaWeb, Detalle: string;
  begin
    IdiomaWeb := Lengua.Split(['-'])[0];
    Exigir(not Idiomas.Contains('|' + IdiomaWeb + '|'),
      'ALIEXPRESS_IDIOMA_DUPLICADO');
    Idiomas := Idiomas + '|' + IdiomaWeb + '|';
    Sumar(Titulos, Obj(['language', Q(IdiomaWeb), 'subject', Q(Nombre)]));
    Detalle := Obj(['moduleList', Vector(Obj(['type', Q('html'),
      'html', Obj(['content', Q(TNetEncoding.HTML.Encode(Contenido))])])),
      'version', Q('2.0.0')]);
    Sumar(Descripciones, Obj(['language', Q(IdiomaWeb),
      'web_detail', Q(Detalle)]));
  end;

begin
  for T in Textos do
    Texto(Valor(T, 'IDIOMA_MPTXT'), Valor(T, 'TITULO_MPTXT'),
      Valor(T, 'DESCRIPCION_MPTXT'));
  if Titulos = '' then
    Texto(Idioma, Titulo, '');
  for P in Propiedades do
    if Valor(P, 'SKU') = '' then
    begin
      Id := Valor(P, 'DESTINO');
      if Id <> '' then
        Id := StrToInt64(Id).ToString;
      Sumar(Atributos, Obj(['attribute_name', Q(Valor(P, 'NOMBRE')),
        'attribute_value', Q(Valor(P, 'DATO')),
        'aliexpress_attribute_name_id', Id]));
    end;
  for V in Variantes do
  begin
    SKU := Valor(V, 'SKU');
    Opc := '';
    for P in Opciones do
      if (Valor(P, 'SKU') = SKU) and (Valor(P, 'TIPO') <> '') then
        Sumar(Opc, Obj(['sku_attribute_name', Q(Valor(P, 'TIPO')),
          'sku_attribute_value', Q(Valor(P, 'DATO'))]));
    Sumar(Vars, Obj(['sku_code', Q(SKU), 'price', Q(Valor(V, 'PRECIO')),
      'inventory', Cantidad(SKU), 'sku_attributes_list', Vector(Opc)]));
  end;
  Exigir((Categoria <> '') and (Valor(Ficha, 'PESO_MPPUB') <> '') and
    (Valor(Ficha, 'LARGO_MPPUB') <> '') and (Valor(Ficha, 'ALTO_MPPUB') <> '')
    and (Valor(Ficha, 'ANCHO_MPPUB') <> '') and (Config('FLETE_MPAE') <> '')
    and (Config('SERVICIO_MPAE') <> '') and (Config('DEDUCCION_MPAE') <> '')
    and (Config('PREPARACION_MPAE') <> ''), 'ALIEXPRESS_FALTA_CONFIGURACION');
  Result := Obj(['product_id', Externo, 'main_image_urls_list', URLs,
    'aliexpress_category_id', StrToInt64(Categoria).ToString,
    'language', Q(Idioma.Split(['-'])[0]),
    'weight', Q(Valor(Ficha, 'PESO_MPPUB')),
    'package_length', Valor(Ficha, 'LARGO_MPPUB'),
    'package_height', Valor(Ficha, 'ALTO_MPPUB'),
    'package_width', Valor(Ficha, 'ANCHO_MPPUB'),
    'shipping_lead_time', Config('PREPARACION_MPAE'),
    'service_policy_id', Config('SERVICIO_MPAE'),
    'freight_template_id', Config('FLETE_MPAE'),
    'inventory_deduction_strategy', Q(Config('DEDUCCION_MPAE')),
    'multi_language_subject_list', Vector(Titulos),
    'multi_language_description_list', Vector(Descripciones),
    'attribute_list', Vector(Atributos), 'sku_info_list', Vector(Vars)]);
end;

procedure TCanalAliExpress.Enviar;
var
  Remoto, Id, Datos, URLs: string;
  R, F: TJSONValue;
begin
  Remoto := Valor(Ficha, 'EXTERNO_MPPUB');
  Exigir(Remoto <> 'ALTA_POR_CONCILIAR', 'ALIEXPRESS_ALTA_POR_CONCILIAR');
  if (Remoto = '') and (Operacion <> 'ARTICULO') then
    raise ETemporal.Create('ALIEXPRESS_ARTICULO_PENDIENTE');
  if Remoto <> '' then
    Id := Q(Remoto);
  if Operacion = 'STOCK' then
  begin
    Datos := Vector(Obj(['product_id', Id, 'multiple_sku_update_list',
      Vector(Obj(['sku_code', Q(Clave), 'inventory', Cantidad(Clave)]))]));
    R := Solicitar('batch.product.inventory.update',
      'mutiple_product_update_list', Datos);
    Exigir((Valor(R, 'update_success') = 'true') and
      (Lista(R, 'update_failed_list.synchronize_product_response_dto')
      .Count = 0), 'ALIEXPRESS_STOCK_RECHAZADO');
  end
  else
  begin
    Exigir((Fotos.Count >= 1) and (Fotos.Count <= 6),
      'ALIEXPRESS_REQUIERE_ENTRE_UNA_Y_SEIS_FOTOS');
    for F in Fotos do
      Sumar(URLs, Q(Valor(F, 'URL_MPFOT')));
    if Operacion = 'ARTICULO' then
      Datos := Producto(Vector(URLs), Id)
    else
      Datos := Obj(['main_image_urls_list', Vector(URLs), 'product_id', Id]);
    if Remoto = '' then
    begin
      RegistrarAlta('');
      R := Solicitar('product.post', 'post_product_request', Datos);
      Remoto := Valor(R, 'result.product_id');
      Exigir(Remoto <> '', 'ALIEXPRESS_ALTA_POR_CONCILIAR');
      RegistrarAlta(Remoto);
    end
    else
    begin
      R := Solicitar('product.edit', 'edit_product_request', Datos);
      Exigir(Valor(R, 'result.product_id') = Remoto,
        'ALIEXPRESS_PRODUCTO_NO_CONFIRMADO');
    end;
  end;
end;

function Pacifico(const Fecha: string): string;
var
  Zona: TTimeZoneInformation;
  UTC, Local: TSystemTime;
begin
  // Horario del Pacífico de EE. UU. desde 2007.
  Zona := Default(TTimeZoneInformation);
  Zona.Bias := 480;
  Zona.DaylightBias := -60;
  Zona.DaylightDate.wMonth := 3;
  Zona.DaylightDate.wDay := 2;
  Zona.DaylightDate.wHour := 2;
  Zona.StandardDate.wMonth := 11;
  Zona.StandardDate.wDay := 1;
  Zona.StandardDate.wHour := 2;
  DateTimeToSystemTime(ISO8601ToDate(Fecha, True), UTC);
  Exigir(SystemTimeToTzSpecificLocalTime(@Zona, UTC, Local), 'FECHA');
  Result := FormatDateTime('yyyy-mm-dd hh:nn:ss', SystemTimeToDateTime(Local));
end;

procedure TCanalAliExpress.Recibir;
var
  R, P, Detalle, Direccion: TJSONValue;
  N: Integer;
  Id: string;
begin
  N := StrToIntDef(Pagina, 1);
  R := Campo(Solicitar('order.get', 'param0', Obj(['current_page',
    N.ToString, 'page_size', '20', 'modified_date_start', Q(Pacifico(Inicio)),
    'modified_date_end', Q(Pacifico(Fin))])), 'result');
  Exigir(Valor(R, 'success') = 'true', 'ALIEXPRESS_PEDIDOS');
  for P in Lista(R, 'target_list.order_dto') do
    if MatchStr(Valor(P, 'order_status'), ['WAIT_SELLER_SEND_GOODS',
      'SELLER_PART_SEND_GOODS', 'WAIT_BUYER_ACCEPT_GOODS', 'FINISH']) then
    begin
      Id := Valor(P, 'order_id');
      Detalle := Solicitar('order.info.get', 'param1',
        Obj(['order_id', StrToInt64(Id).ToString]));
      Exigir((Campo(Detalle, 'result.data') is TJSONObject) and
        (Valor(Detalle, 'result.error_code') = ''), 'ALIEXPRESS_DETALLE');
      Direccion := Campo(Detalle, 'result.data.receipt_address');
      if Assigned(Direccion) then
        TJSONObject(P).AddPair('direccion', Direccion.Clone as TJSONValue);
      Anotar(Id, P);
    end;
  if N < StrToInt(Valor(R, 'total_page')) then
    Siguiente := (N + 1).ToString;
end;

end.
