unit UniDataCanalesCatalogo;

interface

uses
  System.JSON, UniDataCanalesBase;

type
  TCatalogoCanal = class(TConsultasCanal)
  private
    FSeleccion: string;
    procedure RegistrarAlta(const Externo: string);
    procedure Cargar(const Codigo: string);
    procedure Comparar;
  public
    procedure Revisar(const Seleccion: string);
    procedure Publicar;
  end;

implementation

uses
  System.Generics.Collections, System.SysUtils, System.Hash,
  System.RegularExpressions,
  inLibCanalAliExpress, inLibCanalesApi;

procedure TCatalogoCanal.Cargar(const Codigo: string);
var
  T, S, A: string;
  FilasCat: TJSONArray;
begin
  T := Cuenta('CODIGO_TAR_MPCON');
  A := Cuenta('CODIGO_ALM_MPCON');
  Canal.Articulo := Codigo;
  Canal.Ficha := Fila(
    'SELECT s.ID_MPSEL, a.CODIGO_FAM_ART, a.DESCRIPCION_ART,' +
    ' a.ESACTIVO_ART, a.ESVARIACION_ART, t.ESIMP_INCL_TAR,' +
    ' p.EXTERNO_MPPUB, CAST(p.PESO_MPPUB AS CHAR) AS PESO_MPPUB,' +
    ' p.LARGO_MPPUB, p.ANCHO_MPPUB, p.ALTO_MPPUB, p.ATRIBUTOS_MPPUB' +
    ' FROM fzu_marketplaces_seleccion s JOIN fza_articulos a' +
    ' ON a.CODIGO_ART_ART=s.CODIGO_ART_MPSEL JOIN fza_tarifas t' +
    ' ON t.CODIGO_TAR_ARTTAR=:t AND t.ESACTIVO_ARTTAR=''S''' +
    ' JOIN fza_almacenes l ON l.CODIGO_ALM_ALM=:alm' +
    ' AND l.CODIGO_EMP_ALM=:emp AND l.ESACTIVO_ALM=''S''' +
    ' AND l.ESFISICO_ALM=''S'' AND l.TIPO_USO_ALM=''ESTANDAR''' +
    ' LEFT JOIN fzu_marketplaces_publicacion p ON p.ID_MPSEL_MPPUB=s.ID_MPSEL' +
    ' WHERE s.ID_MPCON_MPSEL=:c AND s.CODIGO_ART_MPSEL=:a',
    [T, A, Cuenta('CODIGO_EMP_MPCON'), Id, Codigo]);
  Exigir(Assigned(Canal.Ficha), 'REVISE_SELECCION_ALMACEN_TARIFA');
  S := Valor(Canal.Ficha, 'ID_MPSEL');
  FSeleccion := S;
  Canal.Textos := Filas('SELECT * FROM fzu_marketplaces_textos ' +
    'WHERE ID_MPSEL_MPTXT=:s ORDER BY IDIOMA_MPTXT', [S]);
  Canal.Fotos := Filas('SELECT f.*, o.INSTANTE_MODIF ' +
    'FROM fzu_marketplaces_fotos f JOIN fza_articulos_fotos o ' +
    'ON o.CODIGO_ART_FOT=:a AND COALESCE(o.CODIGO_UNIDAD_FOT,'''')=' +
    'f.SKU_MPFOT AND o.NOMBRE_FOT_FOT=f.NOMBRE_MPFOT ' +
    'WHERE f.ID_MPSEL_MPFOT=:s AND f.ENVIAR_MPFOT=''S'' ' +
    'ORDER BY f.ORDEN_MPFOT,f.ID_MPFOT', [Codigo, S]);
  FilasCat := Filas('SELECT d.CODIGO_MPDES FROM ' +
    'fzu_marketplaces_categorias m JOIN fzu_marketplaces_destinos d ' +
    'ON d.ID_MPDES=m.ID_MPDES_MPCAT WHERE d.ID_MPCON_MPDES=:c ' +
    'AND m.CODIGO_FAM_MPCAT=:f AND d.TIPO_MPDES=''CATEGORIA''',
    [Id, Valor(Canal.Ficha, 'CODIGO_FAM_ART')]);
  Exigir(FilasCat.Count <= 1, 'EQUIVALENCIA_AMBIGUA');
  if FilasCat.Count = 1 then
    Canal.Categoria := Valor(FilasCat.Items[0], 'CODIGO_MPDES');
  Canal.Propiedades := Filas(
    'SELECT pr.NOMBRE_PROP_PROP AS NOMBRE, p.CODIGO_UNIDAD_ARTPROP AS SKU,' +
    ' COALESCE(NULLIF(p.VALOR_LIBRE_ARTPROP,''''),v.PV) AS DATO,' +
    ' (SELECT d.CODIGO_MPDES FROM fzu_marketplaces_caracteristicas m' +
    ' JOIN fzu_marketplaces_destinos d ON d.ID_MPDES=m.ID_MPDES_MPCAR' +
    ' WHERE d.ID_MPCON_MPDES=:c AND d.TIPO_MPDES=''CARACTERISTICA''' +
    ' AND m.CODIGO_PROP_MPCAR=p.CODIGO_PROP_ARTPROP) AS DESTINO' +
    ' FROM fza_articulos_propiedades p JOIN fza_propiedades pr' +
    ' ON pr.CODIGO_PROP_ARTPROP=p.CODIGO_PROP_ARTPROP' +
    ' LEFT JOIN fza_propiedades_valores v ON v.ID_PV_ARTPROP=p.ID_PV_ARTPROP' +
    ' WHERE p.CODIGO_ART_ART=:a ORDER BY 1,2,3', [Id, Codigo]);
  Canal.Variantes := Filas(
    'SELECT x.*, (SELECT CAST(t.PRECIO_FINAL_ARTTAR AS CHAR)' +
    ' FROM fza_articulos_tarifas t WHERE t.CODIGO_ART_ARTTAR=:art' +
    ' AND t.CODIGO_TAR_ARTTAR=:tar AND t.ESACTIVO_ARTTAR=''S''' +
    ' AND COALESCE(t.CODIGO_UNIDAD_ARTTAR,'''') IN ('''',x.SKU)' +
    ' AND COALESCE(t.FECHA_DESDE_ARTTAR,CURRENT_DATE)<=CURRENT_DATE' +
    ' AND COALESCE(t.FECHA_HASTA_ARTTAR,CURRENT_DATE)>=CURRENT_DATE' +
    ' ORDER BY (t.CODIGO_UNIDAD_ARTTAR=x.SKU) DESC,' +
    ' t.INSTANTE_MODIF DESC,t.CODIGO_UNICO_ARTTAR DESC LIMIT 1) AS PRECIO' +
    ' FROM (SELECT COALESCE(s.CODIGO_UNIDAD_SKU,a.CODIGO_ART_ART) AS SKU,' +
    ' COALESCE(s.ESACTIVO_SKU,''S'') AS ACTIVA, CASE WHEN' +
    ' a.ESACTIVO_ART=''S'' AND COALESCE(s.ESACTIVO_SKU,''S'')=''S''' +
    ' THEN FLOOR(GREATEST(COALESCE(SUM(st.CANTIDAD_STK),0),0)) ELSE 0 END' +
    ' AS STOCK FROM fza_articulos a LEFT JOIN fza_articulos_skus s' +
    ' ON s.CODIGO_ART_SKU=a.CODIGO_ART_ART' +
    ' LEFT JOIN fza_articulos_stockactual st' +
    ' ON st.CODIGO_UNIDAD_STK=COALESCE(s.CODIGO_UNIDAD_SKU,a.CODIGO_ART_ART)' +
    ' AND st.CODIGO_ALM_STK=:alm WHERE a.CODIGO_ART_ART=:a' +
    ' AND (s.CODIGO_UNIDAD_SKU IS NOT NULL OR a.ESVARIACION_ART=''N'')' +
    ' GROUP BY a.CODIGO_ART_ART,s.CODIGO_UNIDAD_SKU,a.ESACTIVO_ART,' +
    ' s.ESACTIVO_SKU) x ORDER BY x.SKU', [Codigo, T, A, Codigo]);
  Canal.Opciones := Filas(
    'SELECT COALESCE(s.CODIGO_UNIDAD_SKU,a.CODIGO_ART_ART) AS SKU,' +
    ' av.ID_VA_AV AS TIPO, av.AV AS DATO, (SELECT d.CODIGO_MPDES FROM' +
    ' fzu_marketplaces_caracteristicas m JOIN fzu_marketplaces_destinos d' +
    ' ON d.ID_MPDES=m.ID_MPDES_MPCAR WHERE d.ID_MPCON_MPDES=:c' +
    ' AND d.TIPO_MPDES=''CARACTERISTICA''' +
    ' AND m.CODIGO_PROP_MPCAR=av.ID_VA_AV)' +
    ' AS DESTINO FROM fza_articulos a LEFT JOIN fza_articulos_skus s' +
    ' ON s.CODIGO_ART_SKU=a.CODIGO_ART_ART LEFT JOIN fza_atributos_sku sa' +
    ' ON sa.CODIGO_UNIDAD_SKU_SA=s.CODIGO_UNIDAD_SKU' +
    ' LEFT JOIN fza_atributos_valores av ON av.ID_AV=sa.ID_AV_SA' +
    ' WHERE a.CODIGO_ART_ART=:a ORDER BY 1,2,3', [Id, Codigo]);
end;

procedure TCatalogoCanal.Comparar;
var
  Previa, V, Antes: TJSONValue;
  P: TJSONPair;
  Destino, Huella, Galeria, SKU, N, ListaPrecios: string;
  Viejo, Actual: TJSONObject;
  Nueva, Cambio: Boolean;
begin
  Previa := Fila('SELECT HEX(ARTICULO_MPLEC) AS FICHA,' +
    ' HEX(FOTOS_MPLEC) AS GALERIA, HEX(DESTINO_MPLEC) AS DESTINO,' +
    ' STOCK_MPLEC, ID_MPSEL_MPLEC FROM fzu_marketplaces_lecturas' +
    ' WHERE ID_MPCON_MPLEC=:c AND CODIGO_ART_MPLEC=:a',
    [Id, Canal.Articulo]);
  Nueva := Valor(Previa, 'ID_MPSEL_MPLEC') <> FSeleccion;
  Destino := THashSHA2.GetHashString(Canal.Cuenta.ToJSON).ToUpper;
  Cambio := Nueva or (Destino <> Valor(Previa, 'DESTINO'));
  Viejo := Json(Primero(Valor(Previa, 'STOCK_MPLEC'), '{}')) as TJSONObject;
  Actual := Json('{}') as TJSONObject;
  for V in Canal.Variantes do
  begin
    SKU := Valor(V, 'SKU');
    Sumar(ListaPrecios, Obj(['sku', Q(SKU), 'precio', Q(Valor(V, 'PRECIO')),
      'activa', Q(Valor(V, 'ACTIVA'))]));
    Actual.AddPair(SKU, TJSONNumber.Create(StrToInt64(Valor(V, 'STOCK'))));
  end;
  Huella := THashSHA2.GetHashString(Destino + Canal.Ficha.ToJSON +
    Canal.Categoria + Canal.Propiedades.ToJSON + Canal.Opciones.ToJSON +
    Canal.Textos.ToJSON + ListaPrecios).ToUpper;
  Galeria := THashSHA2.GetHashString(Canal.Fotos.ToJSON).ToUpper;
  if Nueva or (Huella <> Valor(Previa, 'FICHA')) then
    Encolar('ARTICULO', Canal.Articulo);
  if Cambio or (Galeria <> Valor(Previa, 'GALERIA')) then
    Encolar('FOTOS', Canal.Articulo);
  if not Nueva then
    for P in Viejo do
      if Actual.GetValue(P.JsonString.Value) = nil then
        Actual.AddPair(P.JsonString.Value, TJSONNull.Create);
  for P in Actual do
  begin
    SKU := P.JsonString.Value;
    Antes := Viejo.GetValue(SKU);
    if Cambio or (Antes = nil) or (Antes.ToJSON <> P.JsonValue.ToJSON) then
      Encolar('STOCK', SKU);
  end;
  N := Actual.ToJSON;
  if Cambio or (N <> Valor(Previa, 'STOCK_MPLEC')) or
    (Huella <> Valor(Previa, 'FICHA')) or
    (Galeria <> Valor(Previa, 'GALERIA')) then
    Ejecutar('INSERT INTO fzu_marketplaces_lecturas (ID_MPCON_MPLEC,' +
      ' CODIGO_ART_MPLEC,ARTICULO_MPLEC,FOTOS_MPLEC,STOCK_MPLEC,' +
      ' ID_MPSEL_MPLEC,DESTINO_MPLEC) VALUES (:c,:a,UNHEX(:h),UNHEX(:g),' +
      ' :n,:s,UNHEX(:d)) ON DUPLICATE KEY UPDATE' +
      ' ARTICULO_MPLEC=VALUES(ARTICULO_MPLEC),' +
      ' FOTOS_MPLEC=VALUES(FOTOS_MPLEC),' +
      ' STOCK_MPLEC=VALUES(STOCK_MPLEC),' +
      ' ID_MPSEL_MPLEC=VALUES(ID_MPSEL_MPLEC),' +
      ' DESTINO_MPLEC=VALUES(DESTINO_MPLEC)',
      [Id, Canal.Articulo, Huella, Galeria, N, FSeleccion, Destino]);
end;

procedure TCatalogoCanal.Revisar(const Seleccion: string);
var
  Codigo: string;
begin
  Codigo := Valor(Fila('SELECT CODIGO_ART_MPSEL FROM ' +
    'fzu_marketplaces_seleccion WHERE ID_MPSEL=:s AND ID_MPCON_MPSEL=:c ' +
    'FOR UPDATE', [Seleccion, Id]), 'CODIGO_ART_MPSEL');
  if Codigo <> '' then
  begin
    Ejecutar('INSERT INTO fzu_marketplaces_fotos (ID_MPSEL_MPFOT,' +
      ' SKU_MPFOT,NOMBRE_MPFOT,ORDEN_MPFOT) SELECT :s,' +
      ' COALESCE(CODIGO_UNIDAD_FOT,''''),NOMBRE_FOT_FOT,ORDEN_FOT' +
      ' FROM fza_articulos_fotos WHERE CODIGO_ART_FOT=:a' +
      ' ON DUPLICATE KEY UPDATE ID_MPFOT=ID_MPFOT', [Seleccion, Codigo]);
    Cargar(Codigo);
    Comparar;
  end;
end;

procedure TCatalogoCanal.RegistrarAlta(const Externo: string);
var
  N: Integer;
begin
  // La reserva se confirma antes del POST. Si se pierde la respuesta
  // el operador debe conciliar el ID externo antes de repetir el alta.
  if Externo = '' then
    N := Ejecutar('UPDATE fzu_marketplaces_publicacion SET ' +
      'EXTERNO_MPPUB=''ALTA_POR_CONCILIAR'' WHERE ID_MPSEL_MPPUB=:s ' +
      'AND COALESCE(EXTERNO_MPPUB,'''')=''''', [FSeleccion])
  else
    N := Ejecutar('UPDATE fzu_marketplaces_publicacion SET ' +
      'EXTERNO_MPPUB=:e WHERE ID_MPSEL_MPPUB=:s ' +
      'AND EXTERNO_MPPUB=''ALTA_POR_CONCILIAR''', [Externo, FSeleccion]);
  Exigir(N = 1, 'ALIEXPRESS_ALTA_POR_CONCILIAR');
end;

procedure TCatalogoCanal.Publicar;
var
  Codigo: string;
  V: TJSONValue;
begin
  Codigo := Canal.Clave;
  if Canal.Operacion = 'STOCK' then
  begin
    Codigo := Valor(Fila(
      'SELECT l.CODIGO_ART_MPLEC FROM fzu_marketplaces_lecturas l' +
      ' JOIN fzu_marketplaces_seleccion s ON s.ID_MPSEL=l.ID_MPSEL_MPLEC' +
      ' AND s.ID_MPCON_MPSEL=l.ID_MPCON_MPLEC' +
      ' AND s.CODIGO_ART_MPSEL=l.CODIGO_ART_MPLEC WHERE l.ID_MPCON_MPLEC=:c' +
      ' AND JSON_CONTAINS_PATH(l.STOCK_MPLEC,''one'',' +
      ' CONCAT(''$.'',JSON_QUOTE(:k)))' +
      ' ORDER BY (JSON_TYPE(JSON_EXTRACT(l.STOCK_MPLEC,' +
      ' CONCAT(''$.'',JSON_QUOTE(:sku))))=''NULL'') LIMIT 1',
      [Id, Canal.Clave, Canal.Clave]), 'CODIGO_ART_MPLEC');
    Exigir(Codigo <> '', 'SKU_SIN_SELECCION');
  end;
  Cargar(Codigo);
  if Canal.Operacion = 'ARTICULO' then
  begin
    Exigir(Canal.Variantes.Count > 0, 'ARTICULO_SIN_SKU');
    for V in Canal.Variantes do
      Exigir((Valor(V, 'PRECIO') <> '') and
        (DecimalCanal(Valor(V, 'PRECIO')) >= 0), 'PRECIO_NO_DISPONIBLE');
    if Cuenta('CANAL_MPCON') <> 'shopify' then
    begin
      Exigir(Valor(Canal.Ficha, 'ESIMP_INCL_TAR') = 'S',
        'REQUIERE_TARIFA_CON_IMPUESTOS');
      Exigir(Valor(Canal.Ficha, 'ESACTIVO_ART') = 'S',
        'BAJA_REQUIERE_RETIRADA');
    end;
  end;
  if (Canal.Operacion = 'FOTOS') or ((Canal is TCanalAliExpress)
    and (Canal.Operacion = 'ARTICULO')) then
    for V in Canal.Fotos do
      Exigir(TRegEx.IsMatch(Valor(V, 'URL_MPFOT'), '^https://[^/ ]+'),
        'FOTO_SIN_URL_HTTPS');
  if Canal is TCanalAliExpress then
    TCanalAliExpress(Canal).RegistrarAlta := RegistrarAlta;
  Canal.Preparar;
  Canal.Enviar;
end;

end.
