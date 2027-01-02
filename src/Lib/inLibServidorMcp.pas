unit inLibServidorMcp;

interface

uses
  System.JSON, System.SysUtils;

type
  TAccionVentanaMcp = function(const ANombre: string;
    AArgumentos: TJSONObject): string of object;
  TAccionTarifaMcp = function(APorcentaje: Double): string of object;

  TLimitesMcp = record
    Vigente: Boolean;
    Ambito, Resumen: string;
    Excluidas: TArray<string>;
    function Admite(const ANombre: string): Boolean;
  end;
  TLeerLimitesMcp = function: TLimitesMcp of object;

  TServidorMcp = class
  private
    FInicializado: Boolean;
    FListo: Boolean;
    FLimites: TLeerLimitesMcp;
    FSuite: Boolean;
    FSoloConsultarSuite: Boolean;
    FAccion: TAccionTarifaMcp;
    FVentana, FSoporte: TAccionVentanaMcp;
    function OperarVentana(const ANombre: string;
      AArgumentos: TJSONObject): string;
    function Catalogo(AFiltrar: Boolean): TJSONObject;
    function Invocar(const AParametros: TJSONObject): TJSONObject;
  public
    constructor Create(AAccion: TAccionTarifaMcp = nil;
      AVentana: TAccionVentanaMcp = nil; ASuite: Boolean = False;
      ASoloConsultarSuite: Boolean = False;
      ASoporte: TAccionVentanaMcp = nil;
      ALimites: TLeerLimitesMcp = nil);
    function Procesar(const ALinea: string): string;
  end;

implementation

uses
  System.Math, System.StrUtils, System.Generics.Collections,
  inLibMargenTarifa, inLibRedondeo,
  inLibEscritorioSuite;

const
  VERSION_MCP = '2025-11-25';
  MARGEN = 'calcular_margen';
  PRECIO = 'precio_objetivo';
  DESCUENTO = 'simular_descuento';
  SELECCION = 'consultar_seleccion';
  PROPUESTA = 'proponer_descuento';
  CATALOGO_IA = 'analizar_catalogo';

type
  EArgumentoMcp = class(Exception);

function TLimitesMcp.Admite(const ANombre: string): Boolean;
begin
  Result := Vigente and not MatchStr(ANombre, Excluidas);
end;

constructor TServidorMcp.Create(AAccion: TAccionTarifaMcp;
  AVentana: TAccionVentanaMcp; ASuite, ASoloConsultarSuite: Boolean;
  ASoporte: TAccionVentanaMcp; ALimites: TLeerLimitesMcp);
begin
  inherited Create;
  FLimites := ALimites;
  FAccion := AAccion;
  FVentana := AVentana;
  FSoporte := ASoporte;
  FSuite := ASuite;
  FSoloConsultarSuite := ASoloConsultarSuite;
end;

function Texto(ADatos: TJSONObject; const AClave: string): string;
var
  Valor: TJSONValue;
begin
  Result := '';
  if Assigned(ADatos) then
  begin
    Valor := ADatos.GetValue(AClave);
    if Valor is TJSONString then
      Result := Valor.Value;
  end;
end;

function Objeto(ADatos: TJSONObject; const AClave: string): TJSONObject;
var
  Valor: TJSONValue;
begin
  Result := nil;
  if Assigned(ADatos) then
  begin
    Valor := ADatos.GetValue(AClave);
    if Valor is TJSONObject then
      Result := TJSONObject(Valor);
  end;
end;

function Numero(ADatos: TJSONObject; const AClave: string;
  AMin, AMax: Double): Double;
var
  Valor: TJSONValue;
begin
  Valor := ADatos.GetValue(AClave);
  if not (Valor is TJSONNumber) then
    raise EArgumentoMcp.Create('Falta el número «' + AClave + '».');
  Result := TJSONNumber(Valor).AsDouble;
  if IsNan(Result) or IsInfinite(Result) or
    (Result < AMin) or (Result > AMax) then
    raise EArgumentoMcp.Create('Fuera de rango: ' + AClave + '.');
end;

function TServidorMcp.Catalogo(AFiltrar: Boolean): TJSONObject;
var
  Lista: TJSONArray;
  Limites: TLimitesMcp;
  I: Integer;

  procedure Anadir(const ANombre, ADescripcion: string;
    const ACampos: array of string; ATexto: Boolean = False;
    AEscritura: Boolean = False);
  var
    Ficha, Esquema, Propiedades, Campo: TJSONObject;
    Clave: string;
    Necesarios: TJSONArray;
    Minimo, Maximo: Double;
  begin
    Ficha := TJSONObject.Create;
    Lista.AddElement(Ficha);
    Ficha.AddPair('name', ANombre);
    Ficha.AddPair('description', ADescripcion);
    Esquema := TJSONObject.Create;
    Ficha.AddPair('inputSchema', Esquema);
    Esquema.AddPair('type', 'object');
    Esquema.AddPair('additionalProperties', TJSONFalse.Create);
    Propiedades := TJSONObject.Create;
    Esquema.AddPair('properties', Propiedades);
    Necesarios := TJSONArray.Create;
    Esquema.AddPair('required', Necesarios);
    for Clave in ACampos do
    begin
      Necesarios.Add(Clave);
      Campo := TJSONObject.Create;
      Propiedades.AddPair(Clave, Campo);
      if ATexto then
      begin
        Campo.AddPair('type', 'string');
        if (Clave = 'sql') or (Clave = 'lineas') then
          Campo.AddPair('maxLength', TJSONNumber.Create(1600))
        else
          Campo.AddPair('maxLength', TJSONNumber.Create(300));
      end
      else
      begin
        Campo.AddPair('type', 'number');
        Minimo := 0;
        Maximo := 100;
        if Clave = 'dias' then
        begin
          if ANombre <> CATALOGO_IA then
            Minimo := 1;
          Maximo := 365;
        end
        else if Clave = 'ventas_maximas' then
          Maximo := 100000000
        else if (Clave = 'coste') or (Clave = 'precio') or
          (Clave = 'stock_minimo') then
        begin
          Minimo := 0.0001;
          Maximo := 100000000;
        end
        else if Clave = 'margen' then
          Maximo := 99.99;
        Campo.AddPair('minimum', TJSONNumber.Create(Minimo));
        Campo.AddPair('maximum', TJSONNumber.Create(Maximo));
      end;
    end;
    Ficha.AddPair('annotations', TJSONObject.Create
      .AddPair('readOnlyHint', TJSONBool.Create(not AEscritura))
      .AddPair('openWorldHint', TJSONBool.Create(
        ANombre = 'preparar_incidencia')));
  end;

begin
  Result := TJSONObject.Create;
  Lista := TJSONArray.Create;
  Result.AddPair('tools', Lista);
  Anadir(MARGEN, 'Margen sobre venta. Coste sin IVA, precio con IVA ' +
    'y tipo de IVA en porcentaje. Usa 0 para un precio neto.',
    ['coste', 'precio', 'iva']);
  Anadir(PRECIO, 'PVP para un margen sobre venta en porcentaje. ' +
    'Coste neto y tipo de IVA en porcentaje.', ['coste', 'margen', 'iva']);
  Anadir(DESCUENTO, 'Simula un descuento porcentual sin guardar cambios.',
    ['precio', 'porcentaje']);
  if Assigned(FAccion) then
  begin
    Anadir(SELECCION, 'Cuenta las líneas seleccionadas en la sesión ' +
      'de cambios de tarifa activa.', []);
    Anadir(PROPUESTA, 'Solo por orden explícita. Propone fijar un ' +
      'descuento porcentual en las líneas seleccionadas del borrador. ' +
      'Solo bajo petición expresa. No publica la tarifa.',
      ['porcentaje'], False, True);
  end;
  if FSuite then
  begin
    Anadir('opciones_suite', 'Busca menús y botones de Contazam o ' +
      'Nominazam abiertos. Programa: Contazam o Nominazam. Filtro vacío ' +
      'para listar.', ['programa', 'filtro'], True);
    if not FSoloConsultarSuite then
      Anadir('accion_suite', 'Solicita activar una opción de Contazam o ' +
        'Nominazam con confirmación local. Id devuelto por opciones_suite.',
        ['programa', 'id'], True, True);
  end;
  if Assigned(FSoporte) then
  begin
    Anadir('preparar_tarifas', 'Carga artículos, calcula y guarda un ' +
      'borrador visible sin activar. destino sesion o ' +
      'especial, periodo vacío en sesion o AAAA-MM o AAAA-MM-DD..AAAA-MM-DD ' +
      'en especial. Proveedor principal por nombre/código, temporada exacta ' +
      'o vacío, stock si (solo positivo) o no, descuento porcentual, ' +
      'terminacion 95 o libre. Tarifa de origen y tarifa de destino por ' +
      'código, vacías para las configuradas. No sirve para promociones TPV.',
      ['destino', 'periodo', 'proveedor', 'temporada', 'stock',
       'descuento', 'terminacion', 'origen', 'tarifa'], True, True);
    Anadir('ventas_tpv_hoy', 'En la ventana visible, ventas de hoy ' +
      'del TPV por código exacto de almacén. destino buscar para ' +
      'Buscar / Modificar o listado para dejar el informe preparado.',
      ['almacen', 'destino'], True, True);
    Anadir('articulos_sin_familia', 'Cuenta y muestra en la ventana ' +
      'del usuario los artículos sin familia asignada. Incluye activos ' +
      'e inactivos con o sin stock. Con cero solo responde en el chat.',
      [], True, True);
    Anadir('preparar_inventario', 'Prepara el recuento en el almacén ' +
      'indicado. familia por código o nombre con subfamilias, * sólo ' +
      'para todas. modo todos incluye stock cero, con_stock sólo ' +
      'positivos, negativos sólo negativos. salida excel entrega el ' +
      'XLSX local directamente, pantalla abre la vista previa y ambos ' +
      'hace las dos cosas. Nunca guarda ni regulariza.',
      ['almacen', 'familia', 'modo', 'salida'], True, True);
    Anadir('preparar_inventario_negativos', 'Abre Inventarios y deja ' +
      'la vista previa de todos los negativos de un almacén en tu ' +
      'ventana. Usa su código exacto. No guarda ni regulariza.',
      ['almacen'], True, True);
    Anadir('proponer_listado', 'Recomienda un informe comprobado con ' +
      'botón para abrirlo en el ViraCash visible. Mismos parámetros ' +
      'que preparar_listado. No imprime ni abre ventanas.',
      ['listado', 'periodo', 'filtros'], True, True);
    Anadir('preparar_listado', 'Abre el listado con ' +
      'filtros en la ventana del usuario sin ejecutar ni imprimir. ' +
      'Listado documentos_proveedor, ventas_articulos, ventas_proveedores, ' +
      'ventas_familias, ventas_familia_proveedor, ventas_proveedor_familia, ' +
      'balance, balance_tallas, comparativa, pagos, ' +
      'pagos_tpv (caja activa, filtros vacíos, todas las operaciones), ' +
      'operaciones_tpv (caja activa o almacen=código), ' +
      'ventas_mayor (sin filtros adicionales), ' +
      'cobros, iva o expedidas. Periodo AAAA-MM o AAAA-MM-DD..AAAA-MM-DD ' +
      '(cobros solo AAAA-MM-DD). Filtros vacíos o campo=valor separados ' +
      'por punto y coma, por ejemplo proveedor=Norte;tipo=ALB.',
      ['listado', 'periodo', 'filtros'], True, True);
    Anadir('abrir_albaranes', 'Para ver albaranes de compra, abre ' +
      'Compras / Albaranes en la ventana del usuario y aplica el filtro ' +
      'directamente. Proveedor por nombre o código y periodo AAAA-MM o ' +
      'AAAA-MM-DD..AAAA-MM-DD inclusive. No requiere abrir la lista antes.',
      ['proveedor', 'periodo'], True, True);
    Anadir('proponer_filtro', 'Solo propuesta en la ventana del usuario. ' +
      'Destino albaranes_compra con condiciones AAAA-MM o intervalo ' +
      'AAAA-MM-DD..AAAA-MM-DD y proveedor. O actual con Campo=valor;' +
      'Otro>=10 y proveedor vacío. Condiciones vacías para columnas ' +
      'de actual. Solo la persona puede aplicarlo.',
      ['destino', 'condiciones', 'proveedor'], True);
  end;
  if Assigned(FSoporte) then
    Anadir('preparar_incidencia', 'Solo si el usuario pide contactar ' +
      'con soporte. Abre un borrador editable en ViraCash. Solo envía ' +
      'si el usuario lo confirma allí. Sin datos privados.',
      ['texto'], True, True);
  if Assigned(FVentana) and not Assigned(FSoporte) then
  begin
    Anadir('explorar_programa', 'Segunda instancia. zona menu, informes, ' +
      'acciones, campos, botones, pestanas, datos o filas. filtro vacío ' +
      'o palabras, pagina desde 1. JSON según permisos.',
      ['zona', 'filtro', 'pagina'], True);
    Anadir('accion_programa', 'Segunda instancia. accion abrir, pulsar, ' +
      'pestana, poner, buscar, nuevo, editar, guardar, cancelar, primero, ' +
      'anterior, siguiente o ultimo. destino nombre o id, valor para ' +
      'poner o buscar. Vacío si no procede. Solo acciones solicitadas.',
      ['accion', 'destino', 'valor'], True, True);
  end;
  if Assigned(FVentana) then
  begin
    Anadir('crear_pestana', 'Crea pestaña editable de Consultoría ' +
      'por petición expresa. destino proveedores, clientes o articulos. ' +
      'titulo corto. campos de texto separados por punto y coma, 1 a 8. ' +
      'filas una o varias por ficha. Ejemplo Agenda, ' +
      'Nombre;Cargo;Teléfono;Email, varias.',
      ['destino', 'titulo', 'campos', 'filas'], True, True);
    Anadir('servir_pedidos', 'Ventas Mayor. Crea albaranes vinculados ' +
      'con el stock disponible. Resto pendiente. pedido todos o ' +
      'PE/empresa/serie/numero. articulo, sku, linea, almacen por código ' +
      'exacto o vacío si no se filtra. cantidad disponible o positiva ' +
      'para una línea de un pedido. modo vista o guardar.',
      ['pedido', 'articulo', 'sku', 'linea', 'almacen', 'cantidad',
       'modo'], True, True);
    Anadir('crear_pedidos_faltas', 'Pedidos de compra por faltas de ' +
      'clientes menos entradas pendientes. Empresa actual. Guarda ' +
      'sin enviar.', [], True, True);
    Anadir('pedido_por_ventas', 'Pedido de los más vendidos de un ' +
      'proveedor (nombre o código). cantidad 1-10 artículos. Pide todas ' +
      'las unidades netas por SKU, sin restar stock. periodo historico ' +
      'o 1-3650 días (p. ej. 180). ambito todas o actual. almacen ' +
      'login o código. modo vista ' +
      'o guardar por petición expresa. Devuelve JSON.',
      ['proveedor', 'cantidad', 'periodo', 'ambito', 'almacen', 'modo'],
      True, True);
    Anadir('crear_documento', 'Guardar hoy en la empresa actual. ' +
      'PC pedido compra, AB albarán compra, DC devolución compra, AV ' +
      'albarán venta, DT documento trabajo, ST sesión tarifas. tercero ' +
      'código de proveedor o cliente, vacío para DT/ST. lineas SKU=2;' +
      'SKU2=3. descuento comercial de compra en % o 0.',
      ['tipo', 'almacen', 'tercero', 'lineas', 'descuento'], True, True);
    Anadir('crear_campana', 'Publica en TPV. criterio familia, texto ' +
      'o proveedor principal (proveedor), origen código, nombre o texto. ' +
      'canje familia destino del vale, vacío para descuento directo. ' +
      'desde hoy o AAAA-MM-DD. almacen vacío para todo el ámbito.',
      ['criterio', 'origen', 'canje', 'porcentaje', 'desde', 'dias',
       'almacen'], True, True);
    Anadir('crear_sesion_compra', 'Guarda sesión de compra simple en ' +
      'borrador sin líneas. Códigos de almacén y proveedor.',
      ['almacen', 'proveedor'], True, True);
    Anadir('recomendar_familia', 'Sugiere familia por foto y árbol ' +
      'activo. articulo es código exacto o SKU. Se revisan los datos ' +
      'sensibles antes del envío.', ['articulo'], True);
    Anadir('alta_talla', 'Añade talla al conjunto por ID o nombre. ' +
      'No genera SKU.', ['conjunto', 'talla'], True, True);
    Anadir('operar_ficha', 'Acción nueva, editar o guardar en la ficha ' +
      'activa. ficha es la clase de ver_pantalla. Verifica después.',
      ['ficha', 'accion'], True, True);
    Anadir('fotos_stock', 'Muestra fotos locales de variantes con ' +
      'stock físico positivo de la empresa actual. Filtro por código, ' +
      'descripción o familia (zapato en singular), pagina desde 1.',
      ['filtro', 'pagina'], True);
    Anadir('fotos_vendidos', 'Muestra los artículos más vendidos con ' +
      'foto en la empresa actual por unidades netas. cantidad de 1 a 10, ' +
      'periodo 90 o historico.', ['cantidad', 'periodo'], True);
    Anadir('criterios_informe', 'Verifica en los procedimientos ' +
      'instalados de Movimientos de ventas y Balance qué dato usa ' +
      'el filtro, también en modo Yeti. campo: temporada, proveedor o ' +
      'familia. No consulta ventas ni abre formularios.', ['campo'], True);
    Anadir('ranking_ventas', 'Artículos más vendidos por familia y ' +
      'proveedor, con Excel y acceso al informe. Agrupacion ' +
      'familia_proveedor o proveedor_familia, por unidades netas. ' +
      'Empresa actual, periodo AAAA-MM o AAAA-MM-DD..AAAA-MM-DD.',
      ['periodo', 'agrupacion'], True);
    Anadir('totales_tpv', 'Consulta SQL directa de ventas y devoluciones ' +
      'por forma de pago (efectivo, tarjeta, etc.) en la caja activa. ' +
      'Periodo AAAA-MM o AAAA-MM-DD..AAAA-MM-DD. Para otras cajas o ' +
      'desgloses usa consulta_sql sobre pagos_tpv.', ['periodo'], True);
    Anadir('stock_zapatos_talla', 'Ctrl+E. Cuenta pares de zapatos y ' +
      'referencias con stock positivo por talla exacta (actual para ' +
      'la variante seleccionada en la ventana del usuario) y estilo ' +
      'en la familia (sport, vestir o vacío para todos). Empresa activa.',
      ['talla', 'estilo'], True);
    Anadir('ultimo_pedido_compra', 'Último pedido de compra a un ' +
      'proveedor por nombre o código en la empresa activa. Devuelve ' +
      'enlace PC, fecha, artículos, pares, tallas y colores pedidos.',
      ['proveedor'], True);
    Anadir('pedidos_pendientes', 'Qué pedidos de venta tienen ' +
      'mercancía pendiente de servir o reservar. Calcula cobertura por ' +
      'almacén y variante. No reserva ni abre listados. Ámbito actual ' +
      'o todas.', ['ambito'], True);
    Anadir('consultar_catalogo', 'Cuenta artículos en la API local sin ' +
      'abrir pantallas. texto busca por referencia o descripción, vacío ' +
      'para todos. Devuelve total, con familia y sin familia. Incluye ' +
      'inactivos y agotados.', ['texto'], True);
    Anadir('consulta_sql', 'SELECT o WITH SQLite. actual o todas. ' +
      'pagos_tpv (empresa,almacen,caja,fecha ISO,tipo VE/DV,forma,' +
      'nombre,pagos,entregado,cambio,neto) por día. Suma neto. ' +
      'ventas (90 días), historico, stock, articulos, pedidos (cliente, ' +
      'sku, pendiente), tiendas, catalogo (articulo, descripcion, activo, ' +
      'familia) y familias (familia, nombre, padre). Verifica con COUNT ' +
      'y contrasta el detalle. Hasta 50 filas por lectura.',
      ['ambito', 'sql'], True);
    Anadir('comparar_temporadas', 'Compara dos temporadas por nombre o ' +
      'código al mismo día y mes de hoy en sus respectivos años. ' +
      'Temporada principal y referencia. Ventas, compras y márgenes ' +
      'por proveedor con Excel. Ámbito actual o todas.',
      ['ambito', 'temporada', 'referencia'], True);
    Anadir('margen2_temporada', 'Margen2 por proveedor de Movimientos ' +
      'de ventas por artículos y fechas. Temporada actual (configurada), ' +
      'nombre o código. Histórico hasta hoy. Ámbito actual o todas.',
      ['ambito', 'temporada'], True);
    Anadir('analizar_proveedores', 'Ventas, margen, reposición y stock ' +
      'por proveedor. Ámbito actual o todas.', ['ambito'],
      True);
    Anadir(CATALOGO_IA, 'Propone promociones por exceso de stock. ' +
      'Valores iniciales 10, 3 y 30 días. Para nunca vendidos usa ' +
      'dias=0 y ventas_maximas=0, conserva stock_minimo. No publica.',
      ['stock_minimo', 'ventas_maximas', 'dias']);
    Anadir('activar_promociones', 'Solo en otro turno. Activa y ' +
      'publica el lote revisado de segunda unidad.',
      [], False, True);
    Anadir('analizar_articulo', 'Consulta el stock de la variante, el ' +
      'precio de la tarifa seleccionada y las ventas disponibles en ' +
      'Artículos para recomendar cómo vender más.', []);
    Anadir('buscar_menu', 'Opciones permitidas por texto. Usa informes ' +
      'como filtro para listar informes y listados.', ['filtro'], True);
    Anadir('abrir_menu', 'Activa la opción de buscar_menu por su id.',
      ['id'], True, True);
    Anadir('ver_pantalla', 'Lista los botones y campos de la ventana ' +
      'activa por texto o id. Filtro vacío para todos.', ['filtro'], True);
    Anadir('columnas_visibles', 'Busca las columnas visibles de las ' +
      'rejillas por filtro. Vacío para todas.', ['filtro'], True);
    Anadir('resumir_columna', 'Resumen numérico de las filas marcadas. ' +
      'Usa el id de columnas_visibles.', ['id'], True);
    Anadir('pulsar_control', 'Pulsa el botón por id de ver_pantalla.',
      ['id'], True, True);
    Anadir('escribir_campo', 'Sustituye el texto de un editor visible ' +
      'por id de ver_pantalla.', ['id', 'texto'], True, True);
    Anadir('ver_consultoria', 'Busca pantallas y listados de consultoría ' +
      'por nombre y muestra los campos.', ['filtro'], True);
    Anadir('rotulo_consultoria', 'Cambia un rótulo de la ficha o lista en ' +
      'borrador. Zona: ficha o lista. Usa el id de ver_consultoria.',
      ['id', 'campo', 'zona', 'texto'], True, True);
    Anadir('ver_informe', 'Muestra filtros o textos del diseñador. ' +
      'En vista previa lee texto autorizado. Filtro 1 para página 1, ' +
      '1.2 para su segundo fragmento, vacío para la actual.', ['filtro'],
      True);
    Anadir('editar_informe', 'Sustituye un texto fijo del diseñador ' +
      'FastReport abierto. Usa el id de ver_informe.', ['id', 'texto'],
      True, True);
    Anadir('editar_excel', 'Escribe texto o número en la hoja activa ' +
      'del visor Excel de ViraCash. Celda A1. Tipo: texto o numero.',
      ['celda', 'tipo', 'valor'], True, True);
    Anadir('nueva_promocion', 'Abre el asistente TPV. 3x2 lleva 3, ' +
      'paga 2 y 100 en la tercera.',
      ['nombre', 'lleva', 'paga', 'porcentaje'], True, True);
  end;
  if AFiltrar and Assigned(FLimites) then
  begin
    try
      Limites := FLimites();
    except
      on E: Exception do
        Limites := Default(TLimitesMcp);
    end;
    for I := Lista.Count - 1 downto 0 do
      if not Limites.Admite(Texto(Lista.Items[I] as TJSONObject, 'name')) then
        Lista.Remove(I).Free;
    Result.AddPair('_meta', TJSONObject.Create
      .AddPair('vigente', TJSONBool.Create(Limites.Vigente))
      .AddPair('ambito', Limites.Ambito)
      .AddPair('limites', Limites.Resumen));
  end;
end;

function TServidorMcp.OperarVentana(const ANombre: string;
  AArgumentos: TJSONObject): string;
var
  Lista, Esquema: TJSONObject;
  Item, Valor: TJSONValue;
  Campo: TJSONPair;
  Letra: Char;
begin
  Result := 'Operación no disponible.';
  Lista := Catalogo(False);
  try
    Esquema := nil;
    for Item in Lista.GetValue('tools') as TJSONArray do
      if Texto(Item as TJSONObject, 'name') = ANombre then
        Esquema := Objeto(Objeto(Item as TJSONObject, 'inputSchema'),
          'properties');
    if not Assigned(Esquema) or not Assigned(AArgumentos) or
      (Esquema.Count <> AArgumentos.Count) then
      raise EArgumentoMcp.Create('Herramienta o parámetros no válidos.');
    for Campo in Esquema do
    begin
      Valor := AArgumentos.GetValue(Campo.JsonString.Value);
      if not (Valor is TJSONString) or (Length(Valor.Value) > 1600) or
        ((Campo.JsonString.Value <> 'sql') and
        (Campo.JsonString.Value <> 'lineas') and
        (Length(Valor.Value) > 300)) then
        raise EArgumentoMcp.Create('Parámetro de texto no válido.');
      for Letra in Valor.Value do
        if (Ord(Letra) < 32) or (Ord(Letra) in [$7F..$9F]) or
          ((Ord(Letra) >= $2028) and (Ord(Letra) <= $202E)) then
          raise EArgumentoMcp.Create('Carácter de control no permitido.');
    end;
    if FSuite and ((ANombre = 'opciones_suite') or
      (ANombre = 'accion_suite')) then
    begin
      if (ANombre = 'accion_suite') and (Texto(AArgumentos, 'id') = '') then
        raise EArgumentoMcp.Create('Falta el identificador de la opción.');
      Result := OpcionesSuite(Texto(AArgumentos, 'programa'),
        Texto(AArgumentos, 'filtro'), Texto(AArgumentos, 'id'));
    end
    else if Assigned(FSoporte) and ((ANombre = 'preparar_incidencia') or
      (ANombre = 'articulos_sin_familia') or
      (ANombre = 'preparar_inventario') or
      (ANombre = 'preparar_inventario_negativos') or
      (ANombre = 'preparar_listado') or (ANombre = 'proponer_listado') or
      (ANombre = 'ventas_tpv_hoy') or
      (ANombre = 'preparar_tarifas') or (ANombre = 'proponer_filtro') or
      (ANombre = 'abrir_albaranes')) then
      Result := FSoporte(ANombre, AArgumentos)
    else if Assigned(FVentana) then
      Result := FVentana(ANombre, AArgumentos);
  finally
    Lista.Free;
  end;
end;

function TServidorMcp.Invocar(const AParametros: TJSONObject): TJSONObject;
var
  Nombre, Mensaje: string;
  Datos: TJSONObject;
  Fallo: Boolean;
  Coste, Pvp, Iva, Valor, Dto: Double;

  procedure Cantidad(ANumero: Integer);
  begin
    if not Assigned(Datos) or (Datos.Count <> ANumero) then
      raise EArgumentoMcp.Create('Revisa los argumentos de la operación.');
  end;

begin
  Nombre := Texto(AParametros, 'name');
  Datos := Objeto(AParametros, 'arguments');
  Fallo := False;
  try
    // El catálogo orienta al modelo. Una invocación directa también se
    // valida con los permisos actuales, incluso si se revocaron en el turno.
    if Assigned(FLimites) and not FLimites().Admite(Nombre) then
      raise EArgumentoMcp.Create('Operación fuera de los permisos actuales.');
    if (Nombre = MARGEN) or (Nombre = PRECIO) then
    begin
      Cantidad(3);
      Coste := Numero(Datos, 'coste', 0.0001, 100000000);
      Iva := Numero(Datos, 'iva', 0, 100);
      if Nombre = MARGEN then
      begin
        Pvp := Numero(Datos, 'precio', 0.0001, 100000000);
        if not CalcularMargenTarifa(mmtMargenVenta, Coste, Pvp, Iva,
          True, Valor) then
          raise EArgumentoMcp.Create('No se puede calcular el margen.');
        Mensaje := Format('Margen sobre venta: %.2f %%. ' +
          'Precio sin IVA: %.2f €.', [Valor,
          PrecioSinImpuestos(Pvp, Iva, True)]);
      end
      else
      begin
        Valor := Numero(Datos, 'margen', 0, 99.99);
        Pvp := PrecioDesdeMargenTarifa(mmtMargenVenta, Coste, Valor,
          Iva, True);
        Mensaje := Format('Precio objetivo con IVA del %.2f %%: %.2f €.',
          [Iva, RedondearACentimos(Pvp)]);
      end;
    end
    else if Nombre = DESCUENTO then
    begin
      Cantidad(2);
      Pvp := Numero(Datos, 'precio', 0.0001, 100000000);
      Dto := Numero(Datos, 'porcentaje', 0, 100);
      Mensaje := Format('Con un %.2f %% de descuento, el precio pasa ' +
        'de %.2f € a %.2f €. Es una simulación.',
        [Dto, Pvp, PrecioConDescuentoTarifa(Pvp, Dto)]);
    end
    else if Assigned(FAccion) and (Nombre = SELECCION) then
    begin
      if Assigned(Datos) then
        Cantidad(0);
      Mensaje := FAccion(-1);
    end
    else if Assigned(FAccion) and (Nombre = PROPUESTA) then
    begin
      Cantidad(1);
      Dto := Numero(Datos, 'porcentaje', 0, 100);
      if Abs(Dto - RedondearACentimos(Dto)) > 1E-8 then
        raise EArgumentoMcp.Create('Usa como máximo dos decimales.');
      Mensaje := FAccion(Dto);
    end
    else if Assigned(FVentana) and (Nombre = CATALOGO_IA) then
    begin
      Cantidad(3);
      Numero(Datos, 'stock_minimo', 0.0001, 100000000);
      Valor := Numero(Datos, 'dias', 0, 365);
      if (Numero(Datos, 'ventas_maximas', 0, 100000000) > 0) and
        (Valor = 0) then
        raise EArgumentoMcp.Create('Sin ventas históricas requiere ' +
          'ventas_maximas igual a cero.');
      if Frac(Valor) <> 0 then
        raise EArgumentoMcp.Create('Indica un número entero de días.');
      Mensaje := FVentana(Nombre, Datos);
    end
    else if Assigned(FVentana) or FSuite then
      Mensaje := OperarVentana(Nombre, Datos)
    else
      raise EArgumentoMcp.Create('Operación no disponible.');
  except
    on E: EArgumentoMcp do
    begin
      Fallo := True;
      Mensaje := E.Message;
    end;
    on E: Exception do
    begin
      Fallo := True;
      Mensaje := 'Error de ejecución. Comprueba el estado en ViraCash ' +
        'antes de reintentar.';
    end;
  end;
  Result := TJSONObject.Create;
  Result.AddPair('content', TJSONArray.Create.Add(
    TJSONObject.Create.AddPair('type', 'text').AddPair('text', Mensaje)));
  Result.AddPair('isError', TJSONBool.Create(Fallo));
  if MatchStr(Nombre, ['consulta_sql', 'margen2_temporada',
    'ultimo_pedido_compra']) and
    not Fallo and Assigned(Datos) and
    (Datos.GetValue('_consulta') is TJSONObject) then
    Result.AddPair('structuredContent',
      Datos.GetValue('_consulta').Clone as TJSONObject);
  if (Nombre = 'pedido_por_ventas') and not Fallo and Assigned(Datos) then
  begin
    if Datos.GetValue('_pedido') is TJSONObject then
      Result.AddPair('structuredContent',
        Datos.GetValue('_pedido').Clone as TJSONObject)
    else
      Result.AddPair('structuredContent', TJSONObject.Create
        .AddPair('estado', 'sin_propuesta').AddPair('motivo', Mensaje));
  end;
  if not Fallo and Assigned(Datos) and
    (Datos.GetValue('_programa') is TJSONObject) then
    Result.AddPair('structuredContent',
      Datos.GetValue('_programa').Clone as TJSONObject);
  if not Assigned(Result.GetValue('structuredContent')) then
    Result.AddPair('structuredContent', TJSONObject.Create
      .AddPair('herramienta', Nombre)
      .AddPair('error', TJSONBool.Create(Fallo))
      .AddPair('mensaje', Mensaje));
  // Solo para el cliente de escritorio. No forma parte de content.
  if not Fallo and Assigned(Datos) and
    ((Nombre = 'proponer_filtro') or ((Nombre = 'abrir_albaranes') and
    (Datos.GetValue('_aplicado') is TJSONTrue))) and
    (Datos.GetValue('_filtro') is TJSONString) then
    Result.AddPair('_meta', TJSONObject.Create.AddPair('filtro',
      Datos.GetValue<string>('_filtro')));
  if not Fallo and Assigned(Datos) and
    ((Nombre = 'preparar_inventario') or
     (Nombre = 'preparar_inventario_negativos')) and
    (Datos.GetValue('_recuento') is TJSONObject) then
    Result.AddPair('_meta', TJSONObject.Create.AddPair('recuento',
      Datos.GetValue('_recuento').Clone as TJSONObject));
  if not Fallo and (Nombre = 'proponer_listado') and Assigned(Datos) and
    (Datos.GetValue('_propuesta') is TJSONTrue) then
    Result.AddPair('_meta', TJSONObject.Create.AddPair('listado',
      TJSONTrue.Create));
  if not Fallo and (Nombre = 'comparar_temporadas') and Assigned(Datos) and
    (Datos.GetValue('_temporadas') is TJSONObject) then
    Result.AddPair('_meta', TJSONObject.Create.AddPair('temporadas',
      Datos.GetValue('_temporadas').Clone as TJSONObject));
  if not Fallo and (Nombre = 'ranking_ventas') and Assigned(Datos) and
    (Datos.GetValue('_ranking') is TJSONObject) then
    Result.AddPair('_meta', TJSONObject.Create.AddPair('ranking',
      Datos.GetValue('_ranking').Clone as TJSONObject));
  if not Fallo and (Nombre = 'totales_tpv') and Assigned(Datos) and
    (Datos.GetValue('_pagos') is TJSONObject) then
    Result.AddPair('_meta', TJSONObject.Create.AddPair('pagosTpv',
      Datos.GetValue('_pagos').Clone as TJSONObject));
  if not Fallo and (Nombre = CATALOGO_IA) and Assigned(Datos) and
    (Datos.GetValue('_catalogo') is TJSONObject) then
    Result.AddPair('_meta', TJSONObject.Create.AddPair('catalogo',
      Datos.GetValue('_catalogo').Clone as TJSONObject));
  if not Fallo and (Nombre = 'pedidos_pendientes') and Assigned(Datos)
    and (Datos.GetValue('_excelPedidos') is TJSONString) then
    Result.AddPair('_meta', TJSONObject.Create.AddPair('pedidos',
      Datos.GetValue<string>('_excelPedidos')));
  if not Fallo and (Nombre = 'recomendar_familia') and Assigned(Datos)
    and (Datos.GetValue('_familia') is TJSONObject) then
    Result.AddPair('_meta', TJSONObject.Create.AddPair('familia',
      Datos.GetValue('_familia').Clone as TJSONObject));
  if not Fallo and ((Nombre = 'fotos_stock') or
    (Nombre = 'fotos_vendidos')) and Assigned(Datos) and
    (Datos.GetValue('_galeria') is TJSONArray) then
    Result.AddPair('_meta', TJSONObject.Create.AddPair('fotos',
      Datos.GetValue('_galeria').Clone as TJSONArray));
end;

function TServidorMcp.Procesar(const ALinea: string): string;
var
  Entrada, Id: TJSONValue;
  Peticion, Salida, Parametros, Datos: TJSONObject;
  Metodo, Version: string;
  Notificacion: Boolean;

  procedure Error(ACodigo: Integer; const AMensaje: string);
  begin
    Salida.AddPair('error', TJSONObject.Create
      .AddPair('code', TJSONNumber.Create(ACodigo))
      .AddPair('message', AMensaje));
  end;

begin
  Result := '';
  Entrada := TJSONObject.ParseJSONValue(ALinea);
  Salida := TJSONObject.Create;
  try
    Salida.AddPair('jsonrpc', '2.0');
    Peticion := nil;
    Id := nil;
    if Entrada is TJSONObject then
    begin
      Peticion := TJSONObject(Entrada);
      Id := Peticion.GetValue('id');
    end;
    Metodo := Texto(Peticion, 'method');
    Parametros := Objeto(Peticion, 'params');
    Notificacion := False;
    if (Id is TJSONNumber) or (Id is TJSONString) then
      Salida.AddPair('id', Id.Clone as TJSONValue)
    else
      Salida.AddPair('id', TJSONNull.Create);
    if not Assigned(Entrada) then
      Error(-32700, 'JSON no válido')
    else if (Texto(Peticion, 'jsonrpc') <> '2.0') or (Metodo = '') or
      (Assigned(Id) and not ((Id is TJSONNumber) or (Id is TJSONString))) then
      Error(-32600, 'Petición no válida')
    else if not Assigned(Id) then
    begin
      Notificacion := True;
      if (Metodo = 'notifications/initialized') and FInicializado then
        FListo := True;
    end
    else if Metodo = 'initialize' then
    begin
      Version := Texto(Parametros, 'protocolVersion');
      if Version = '' then
        Error(-32602, 'Falta protocolVersion')
      else
      begin
        if (Version <> '2025-06-18') and (Version <> '2025-03-26') then
          Version := VERSION_MCP;
        FInicializado := True;
        FListo := False;
        Datos := TJSONObject.Create;
        Salida.AddPair('result', Datos);
        Datos.AddPair('protocolVersion', Version);
        Datos.AddPair('capabilities', TJSONObject.Create
          .AddPair('tools', TJSONObject.Create));
        Datos.AddPair('serverInfo', TJSONObject.Create
          .AddPair('name', 'viracash').AddPair('version', '1.0.0'));
      end;
    end
    else if Metodo = 'ping' then
      Salida.AddPair('result', TJSONObject.Create)
    else if not FListo then
      Error(-32002, 'Inicializa MCP antes de usar las herramientas')
    else if (Metodo = 'viracash/pedidoPdf') and Assigned(FSoporte)
      and not Notificacion then
    begin
      if not Assigned(Parametros) or
        (Length(Texto(Parametros, 'id')) <> 32) or
        not (((Parametros.Count = 2) and
        not Assigned(Parametros.GetValue('modo'))) or
        ((Parametros.Count = 3) and
        ((Texto(Parametros, 'modo') = 'analizar') or
        (Texto(Parametros, 'modo') = 'sesion'))) or
        ((Parametros.Count = 5) and
        (Texto(Parametros, 'modo') = 'asignar') and
        (Length(Texto(Parametros, 'firma')) = 64) and
        (Parametros.GetValue('familias') is TJSONArray))) then
        Error(-32602, 'Identificador de trabajo no válido')
      else
      begin
        Datos := TJSONObject.Create;
        Salida.AddPair('result', Datos);
        try
          Datos.AddPair('mensaje', FSoporte('pedido_pdf_local', Parametros));
        except
          on E: Exception do
            Datos.AddPair('mensaje', 'Revisa la sesión de compra y el ' +
              'proveedor antes de reintentar. ' + E.ClassName);
        end;
      end;
    end
    else if ((Metodo = 'viracash/aplicarFiltro') or
      (Metodo = 'viracash/restaurarFiltro')) and Assigned(FSoporte)
      and not Notificacion then
    begin
      if not Assigned(Parametros) or (Parametros.Count <> 1) or
        (Length(Texto(Parametros, 'id')) <> 38) then
        Error(-32602, 'Identificador de filtro no válido')
      else
      begin
        Datos := TJSONObject.Create;
        Salida.AddPair('result', Datos);
        try
          if Metodo = 'viracash/aplicarFiltro' then
            Datos.AddPair('mensaje',
              FSoporte('aplicar_filtro_local', Parametros))
          else
            Datos.AddPair('mensaje',
              FSoporte('restaurar_filtro_local', Parametros));
        except
          on E: Exception do
            Datos.AddPair('mensaje', 'No se pudo completar el filtro. ' +
              'Comprueba la lista y la sesión.');
        end;
      end;
    end
    else if (Metodo = 'viracash/tallaVisible') and Assigned(FSoporte)
      and not Notificacion then
    begin
      if Assigned(Parametros) and (Parametros.Count <> 0) then
        Error(-32602, 'La selección no admite parámetros')
      else
      begin
        Datos := TJSONObject.Create;
        Salida.AddPair('result', Datos);
        try
          FSoporte('sku_visible_local', Datos);
        except
          on E: Exception do
            Datos.AddPair('mensaje', 'No se pudo leer la talla seleccionada.');
        end;
      end;
    end
    else if (Metodo = 'viracash/fichaVisible') and Assigned(FSoporte)
      and not Notificacion then
    begin
      if not Assigned(Parametros) or (Parametros.Count <> 2) or
        not (Parametros.GetValue('menu') is TJSONString) or
        not (Parametros.GetValue('accion') is TJSONString) then
        Error(-32602, 'Selecciona la ficha y la acción.')
      else
      begin
        Datos := TJSONObject.Create;
        Salida.AddPair('result', Datos);
        try
          Datos.AddPair('mensaje', FSoporte('ficha_visible_local',
            Parametros));
        except
          on E: Exception do
            Datos.AddPair('mensaje', 'Comprueba la ficha antes de continuar.');
        end;
      end;
    end
    else if (Metodo = 'viracash/tutorial') and Assigned(FSoporte)
      and not Notificacion then
    begin
      if Assigned(Parametros) and (Parametros.Count <> 0) then
        Error(-32602, 'El tutorial no admite parámetros')
      else
      begin
        Datos := TJSONObject.Create;
        Salida.AddPair('result', Datos);
        try
          Datos.AddPair('mensaje', FSoporte('tutorial_local', Datos));
        except
          on E: Exception do
            Datos.AddPair('mensaje', 'No se pudo consultar la ventana.');
        end;
      end;
    end
    // Canal del chat visible. No se publica como herramienta del modelo.
    else if (Metodo = 'viracash/abrirDocumento') and Assigned(FSoporte)
      and not Notificacion then
    begin
      if not Assigned(Parametros) or (Parametros.Count <> 1) or
        (Texto(Parametros, 'referencia') = '') or
        (Length(Texto(Parametros, 'referencia')) > 90) then
        Error(-32602, 'Referencia no válida')
      else
      begin
        Datos := TJSONObject.Create;
        Salida.AddPair('result', Datos);
        try
          Datos.AddPair('mensaje',
            FSoporte('enlace_documento_local', Parametros));
        except
          on E: Exception do
            Datos.AddPair('mensaje', 'No se pudo abrir la ficha. ' +
              'Comprueba la empresa y la conexión.');
        end;
      end;
    end
    else if Metodo = 'tools/list' then
      Salida.AddPair('result', Catalogo(True))
    else if Metodo = 'tools/call' then
    begin
      if (Texto(Parametros, 'name') = '') or
        (Assigned(Parametros.GetValue('arguments')) and
        not Assigned(Objeto(Parametros, 'arguments'))) then
        Error(-32602, 'Parámetros no válidos')
      else
        Salida.AddPair('result', Invocar(Parametros));
    end
    else
      Error(-32601, 'Método no disponible');
    if not Notificacion then
      Result := Salida.ToJSON;
  finally
    Salida.Free;
    Entrada.Free;
  end;
end;

end.
