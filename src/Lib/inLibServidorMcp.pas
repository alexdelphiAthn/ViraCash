unit inLibServidorMcp;

interface

uses
  System.JSON, System.SysUtils;

type
  TAccionVentanaMcp = function(const ANombre: string;
    AArgumentos: TJSONObject): string of object;
  TAccionTarifaMcp = function(APorcentaje: Double): string of object;

  TServidorMcp = class
  private
    FInicializado: Boolean;
    FListo: Boolean;
    FSuite: Boolean;
    FSoloConsultarSuite: Boolean;
    FAccion: TAccionTarifaMcp;
    FVentana: TAccionVentanaMcp;
    function OperarVentana(const ANombre: string;
      AArgumentos: TJSONObject): string;
    function Catalogo: TJSONObject;
    function Invocar(const AParametros: TJSONObject): TJSONObject;
  public
    constructor Create(AAccion: TAccionTarifaMcp = nil;
      AVentana: TAccionVentanaMcp = nil; ASuite: Boolean = False;
      ASoloConsultarSuite: Boolean = False);
    function Procesar(const ALinea: string): string;
  end;

implementation

uses
  System.Math, inLibMargenTarifa, inLibRedondeo, inLibEscritorioSuite;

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

constructor TServidorMcp.Create(AAccion: TAccionTarifaMcp;
  AVentana: TAccionVentanaMcp; ASuite, ASoloConsultarSuite: Boolean);
begin
  inherited Create;
  FAccion := AAccion;
  FVentana := AVentana;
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

function TServidorMcp.Catalogo: TJSONObject;
var
  Lista: TJSONArray;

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
        Campo.AddPair('maxLength', TJSONNumber.Create(300));
      end
      else
      begin
        Campo.AddPair('type', 'number');
        Minimo := 0;
        Maximo := 100;
        if Clave = 'dias' then
        begin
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
      .AddPair('openWorldHint', TJSONFalse.Create));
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
      'ViraCash pide confirmación. No publica la tarifa.',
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
  if Assigned(FVentana) then
  begin
    Anadir(CATALOGO_IA, 'Busca promociones en todo el catálogo activo ' +
      'con exceso de stock y pocas ventas. Sin abrir fichas. Por defecto ' +
      'stock_minimo 10, ventas_maximas 3 y dias 30 (entero). Solo lee ' +
      'y propone. No publica.', ['stock_minimo', 'ventas_maximas', 'dias']);
    Anadir('activar_promociones', 'Solo con petición de activación en ' +
      'un turno posterior. Revalida el último lote del catálogo y pide ' +
      'una confirmación conjunta en ViraCash para crear y publicar las ' +
      'campañas de segunda unidad. No recibe artículos ni reglas.',
      [], False, True);
    Anadir('analizar_articulo', 'Consulta el stock de la variante, el ' +
      'precio de la tarifa seleccionada y las ventas disponibles en ' +
      'Artículos para recomendar cómo vender más. Pide permiso.', []);
    Anadir('buscar_menu', 'Busca opciones habilitadas por texto. ' +
      'Con filtro vacío muestra las primeras.', ['filtro'], True);
    Anadir('abrir_menu', 'Activa la opción de buscar_menu por su id.',
      ['id'], True, True);
    Anadir('ver_pantalla', 'Lista los botones y campos de la ventana ' +
      'activa por texto o id. Filtro vacío para todos.', ['filtro'], True);
    Anadir('columnas_visibles', 'Busca las columnas visibles de las ' +
      'rejillas por filtro. Vacío para todas.', ['filtro'], True);
    Anadir('resumir_columna', 'Resumen numérico de las filas marcadas. ' +
      'Usa el id de columnas_visibles. Requiere aprobación.', ['id'], True);
    Anadir('pulsar_control', 'Pulsa el botón por id de ver_pantalla.',
      ['id'], True, True);
    Anadir('escribir_campo', 'Sustituye el texto de un editor visible ' +
      'por id de ver_pantalla.', ['id', 'texto'], True, True);
    Anadir('ver_consultoria', 'Busca pantallas y listados de consultoría ' +
      'por nombre y muestra los campos.', ['filtro'], True);
    Anadir('rotulo_consultoria', 'Cambia un rótulo de la ficha o lista en ' +
      'borrador. Zona: ficha o lista. Usa el id de ver_consultoria.',
      ['id', 'campo', 'zona', 'texto'], True, True);
    Anadir('ver_informe', 'Busca textos por nombre en el diseñador de ' +
      'FastReport abierto. Usa filtro vacío para ver todos.', ['filtro'],
      True);
    Anadir('editar_informe', 'Sustituye un texto fijo del diseñador ' +
      'FastReport abierto. Usa el id de ver_informe.', ['id', 'texto'],
      True, True);
    Anadir('editar_excel', 'Escribe texto o número en la hoja activa ' +
      'del visor Excel de ViraCash. Celda A1. Tipo: texto o numero.',
      ['celda', 'tipo', 'valor'], True, True);
    Anadir('nueva_promocion', 'Abre el asistente de promociones de TPV ' +
      'con los datos indicados. Ejemplo 3x2: lleva 3, paga 2, porcentaje ' +
      '100 en la tercera unidad. Artículos y publicación en ViraCash.',
      ['nombre', 'lleva', 'paga', 'porcentaje'], True, True);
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
  Lista := Catalogo;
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
      if not (Valor is TJSONString) or (Length(Valor.Value) > 300) then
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
      Numero(Datos, 'ventas_maximas', 0, 100000000);
      Valor := Numero(Datos, 'dias', 1, 365);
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
    else if Metodo = 'tools/list' then
      Salida.AddPair('result', Catalogo)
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
