unit UniDataCalculoVenta;

interface

uses
  Uni, inLibCalculoVenta;

type
  TTarifaVenta = record
    Codigo, Nombre: string;
    IncluyeIva: Boolean;
    function Texto: string;
  end;
  TPrecioActivo = record
    Tarifa, Unidad, Iva: string;
    Pvp, Final: Currency;
    Dto: Double;
  end;
  TPreciosActivos = TArray<TPrecioActivo>;
  TCatalogoVenta = record
    Tarifas: TArray<TTarifaVenta>;
    Normal, Especial: Integer;
    Almacenes: string;
    function Buscar(const Parametro, Nombre: string): Integer;
  end;

procedure SalidasPorPeriodo(Conexion: TUniConnection; const Almacenes: string;
  const Plan: TPlanVenta; var Articulos: TArticulosVenta;
  const Codigos: TArray<string> = nil);
function PreciosActivos(Conexion: TUniConnection;
  const Articulo: string): TPreciosActivos;
function CatalogoVenta(Conexion: TUniConnection; const Usuario, Grupo,
  NormalCaja, PeriodicaCaja: string; PuedeCrear: Boolean): TCatalogoVenta;
function ConsultarVenta(Conexion: TUniConnection;
  const Origen, Destino: TTarifaVenta; Colores: Boolean;
  const Almacenes: string = '';
  const Codigos: TArray<string> = nil;
  const Proveedor: string = ''): TArticulosVenta;

implementation

uses
  System.SysUtils, System.Generics.Collections, Data.DB,
  inLibMargenTarifa, inLibRedondeo, UniDataTarifasPrecioSql;

function TTarifaVenta.Texto: string;
begin
  Result := Nombre;
  if Result = '' then
    Result := Codigo
  else if not SameText(Nombre, Codigo) then
    Result := Nombre + '  ·  ' + Codigo;
end;

function TCatalogoVenta.Buscar(const Parametro, Nombre: string): Integer;
var
  I, Mejor, Prioridad: Integer;
begin
  Result := -1;
  Mejor := 5;
  for I := 0 to High(Tarifas) do
  begin
    Prioridad := 5;
    if (Parametro <> '') and SameText(Tarifas[I].Codigo, Parametro) then
      Prioridad := 1
    else if (Parametro <> '') and SameText(Tarifas[I].Nombre,
      Parametro) then
      Prioridad := 2
    else if SameText(Tarifas[I].Nombre, Nombre) then
      Prioridad := 3
    else if SameText(Tarifas[I].Codigo, Nombre) then
      Prioridad := 4;
    if Prioridad < Mejor then
    begin
      Mejor := Prioridad;
      Result := I;
    end;
  end;
end;

// Distingue el PVP implícito de un parámetro de caja guardado.
function ValorCaja(Q: TUniQuery; const Usuario, Grupo,
  Clave: string): string;
begin
  Q.Close;
  Q.SQL.Text :=
    'SELECT VALUE_USUPER FROM fza_usuarios_perfiles ' +
    'WHERE KEY_USUPER = ''frmMtoCajaParam'' AND SUBKEY_USUPER = :K ' +
    'AND USUARIO_GRUPO_USUPER IN (:U, :G, ''Todos'') ' +
    'ORDER BY CASE USUARIO_GRUPO_USUPER WHEN :U THEN 1 ' +
    'WHEN :G THEN 2 ELSE 3 END LIMIT 1';
  Q.ParamByName('K').AsString := Clave;
  Q.ParamByName('U').AsString := Usuario;
  Q.ParamByName('G').AsString := Grupo;
  Q.Open;
  Result := Trim(Q.Fields[0].AsString);
end;

procedure CrearSiFalta(Q: TUniQuery; const Usuario, Nombre: string);
begin
  // No sustituir tarifas inactivas ni modificar sus atributos.
  Q.Close;
  Q.SQL.Text :=
    'INSERT INTO fza_tarifas (CODIGO_TAR_ARTTAR, NOMBRE_TAR_TAR, ' +
    'ESACTIVO_ARTTAR, ESIMP_INCL_TAR, USUARIO_ALTA, USUARIO_MODIF, ' +
    'INSTANTE_ALTA, INSTANTE_MODIF) ' +
    'SELECT :N, :N, ''S'', ''S'', :U, :U, NOW(), NOW() FROM DUAL ' +
    'WHERE NOT EXISTS (SELECT 1 FROM fza_tarifas ' +
    'WHERE CODIGO_TAR_ARTTAR = :N OR TRIM(NOMBRE_TAR_TAR) = :N)';
  Q.ParamByName('U').AsString := Usuario;
  Q.ParamByName('N').AsString := Nombre;
  Q.ExecSQL;
end;

function CatalogoVenta(Conexion: TUniConnection; const Usuario, Grupo,
  NormalCaja, PeriodicaCaja: string; PuedeCrear: Boolean): TCatalogoVenta;
var
  Q: TUniQuery;
  Normal, Especial: string;
  Tarifa: TTarifaVenta;

  procedure LeerTarifas;
  begin
    Q.Close;
    Q.SQL.Text :=
      'SELECT CODIGO_TAR_ARTTAR, NOMBRE_TAR_TAR, ESIMP_INCL_TAR ' +
      'FROM fza_tarifas WHERE ESACTIVO_ARTTAR = ''S'' ' +
      'ORDER BY ORDEN_TAR, CODIGO_TAR_ARTTAR';
    Q.Open;
    Result.Tarifas := nil;
    while not Q.Eof do
    begin
      Tarifa.Codigo := Trim(Q.Fields[0].AsString);
      Tarifa.Nombre := Trim(Q.Fields[1].AsString);
      Tarifa.IncluyeIva := Q.Fields[2].AsString = 'S';
      Result.Tarifas := Result.Tarifas + [Tarifa];
      Q.Next;
    end;
    Result.Normal := Result.Buscar(Normal, 'PVP');
    Result.Especial := Result.Buscar(Especial, 'REBAJAS');
  end;

var
  CrearNormal, CrearEspecial: Boolean;
begin
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := Conexion;
    Normal := ValorCaja(Q, Usuario, Grupo, 'vgerDefTarifa');
    Especial := ValorCaja(Q, Usuario, Grupo, 'vgerTarifaPeriodicaAutomatica');
    if (Trim(NormalCaja) <> '') and
      ((Normal <> '') or not SameText(Trim(NormalCaja), 'PVP')) then
      Normal := Trim(NormalCaja);
    if Trim(PeriodicaCaja) <> '' then
      Especial := Trim(PeriodicaCaja);
    LeerTarifas;
    CrearNormal := (Normal = '') and (Result.Normal < 0);
    CrearEspecial := (Especial = '') and (Result.Especial < 0);
    if PuedeCrear and (Usuario <> '') and
      (CrearNormal or CrearEspecial) then
    begin
      if Conexion.InTransaction then
        raise Exception.Create('Termina la operación en curso antes ' +
          'de crear las tarifas que faltan.');
      Conexion.StartTransaction;
      try
        if CrearNormal then
          CrearSiFalta(Q, Usuario, 'PVP');
        if CrearEspecial then
          CrearSiFalta(Q, Usuario, 'REBAJAS');
        Conexion.Commit;
      except
        Conexion.Rollback;
        raise;
      end;
      LeerTarifas;
    end;
    if Length(Result.Tarifas) = 0 then
      raise Exception.Create('No hay tarifas activas disponibles.');
  finally
    Q.Free;
  end;
end;

const
  Vigentes =
    ' FROM fza_articulos_tarifas X JOIN fza_tarifas N ' +
    'ON N.CODIGO_TAR_ARTTAR = X.CODIGO_TAR_ARTTAR ' +
    'WHERE N.ESACTIVO_ARTTAR = ''S'' AND X.ESACTIVO_ARTTAR = ''S'' ' +
    'AND (X.FECHA_DESDE_ARTTAR IS NULL OR X.FECHA_DESDE_ARTTAR <= CURDATE()) ' +
    'AND (X.FECHA_HASTA_ARTTAR IS NULL OR X.FECHA_HASTA_ARTTAR >= CURDATE()) ';
  // Una excepción de talla o SKU impide fusionar el artículo por color.
  // El mismo criterio de precedencia que en caja elige el precio de cada
  // referencia. El stock se agrupa después de determinar el alcance.
  Unidades =
    '(SELECT DISTINCT A0.CODIGO_ART_ART AS ART, CASE ' +
    'WHEN S.CODIGO_UNIDAD_SKU IS NULL THEN '''' ' +
    'WHEN V.DETALLE = 1 OR (V.ART IS NOT NULL AND E.ID_VAR_VA IS NULL) ' +
    'THEN S.CODIGO_UNIDAD_SKU ' +
    'WHEN E.ID_VAR_VA IS NOT NULL AND (:COLOR = 1 OR V.ART IS NOT NULL) ' +
    'AND LEFT(S.CODIGO_UNIDAD_SKU, CHAR_LENGTH(A0.CODIGO_ART_ART)+1) = ' +
    'CONCAT(A0.CODIGO_ART_ART,''/'') ' +
    'THEN SUBSTRING_INDEX(S.CODIGO_UNIDAD_SKU,''/'',2) ELSE '''' END UNI ' +
    'FROM fza_articulos A0 LEFT JOIN fza_articulos_skus S ' +
    'ON S.CODIGO_ART_SKU = A0.CODIGO_ART_ART AND S.ESACTIVO_SKU = ''S'' ' +
    'LEFT JOIN vi_variaciones_ejes E ON E.ID_VAR_VA = S.CODIGO_VAR_SKU ' +
    'AND E.EJE_VA = ''F'' LEFT JOIN (' +
    'SELECT X.CODIGO_ART_ARTTAR AS ART, MAX(LOCATE(''/'', ' +
    'X.CODIGO_UNIDAD_ARTTAR, CHAR_LENGTH(X.CODIGO_ART_ARTTAR)+2) > 0 ' +
    'OR LEFT(X.CODIGO_UNIDAD_ARTTAR, CHAR_LENGTH(X.CODIGO_ART_ARTTAR)+1) ' +
    '<> CONCAT(X.CODIGO_ART_ARTTAR,''/'')) AS DETALLE ' + Vigentes +
    'AND COALESCE(X.CODIGO_UNIDAD_ARTTAR,'''') <> '''' ' +
    'GROUP BY X.CODIGO_ART_ARTTAR) V ON V.ART = A0.CODIGO_ART_ART ' +
    'WHERE %s) B ';
  Cobertura =
    ' AND (B.UNI = '''' OR S.CODIGO_UNIDAD_SKU = B.UNI ' +
    'OR LEFT(S.CODIGO_UNIDAD_SKU, CHAR_LENGTH(B.UNI)+1) ' +
    '= CONCAT(B.UNI,''/'')) ';
  // Como en la sesión, la propiedad más específica prevalece.
  Propiedad =
    '(SELECT COALESCE(PV.PV,T.VALOR_LIBRE_ARTPROP) ' +
    'FROM fza_articulos_propiedades T LEFT JOIN fza_propiedades_valores PV ' +
    'ON PV.ID_PV_ARTPROP = T.ID_PV_ARTPROP ' +
    'WHERE T.CODIGO_ART_ART = B.ART AND T.CODIGO_PROP_ARTPROP = ''%s'' ' +
    'AND T.CODIGO_UNIDAD_ARTPROP IN (B.UNI, ' +
    'SUBSTRING_INDEX(B.UNI, ''/'', 2), '''') ' +
    'AND COALESCE(PV.PV,T.VALOR_LIBRE_ARTPROP,'''') <> '''' ' +
    'ORDER BY FIELD(T.CODIGO_UNIDAD_ARTPROP, B.UNI, ' +
    'SUBSTRING_INDEX(B.UNI, ''/'', 2), '''') LIMIT 1) ';
  // Los movimientos se agregan por separado del stock para no multiplicar
  // cantidades al consultar varios almacenes, lotes o tallas.
  Movimientos =
    '(SELECT SUM(CASE WHEN M.TIPO_MOV = ''%s'' THEN ' +
    'GREATEST(M.CANTIDAD_MOV, 0) ELSE GREATEST(-M.CANTIDAD_MOV, 0) END) ' +
    'FROM fza_articulos_skus S JOIN fza_movimientos_almacen M ' +
    'ON M.CODIGO_UNIDAD_MOV = S.CODIGO_UNIDAD_SKU ' +
    'WHERE S.CODIGO_ART_SKU = B.ART ' + Cobertura +
    'AND M.ESACTIVO_MOV = ''S'' AND M.TIPO_MOV IN (''E'', ''S'') ' +
    'AND (:ALM = '''' OR FIND_IN_SET(M.CODIGO_ALM_MOV, :ALM) > 0)) ';
  SqlArticulos =
    'SELECT A.CODIGO_ART_ART, B.UNI, A.DESCRIPCION_ART, ' +
    'A.CODIGO_FAM_ART, F.NOMBRE_FAM_FAM, ' +
    'P.RAZON_SOCIAL_PRV, A.TIPO_IVA_ART, ' +
    'AP.CODIGO_PRV_AP, AP.REF_PROVEEDOR_AP, ' +
    Propiedad + 'AS TEMPORADA, ' + Propiedad + 'AS MARCA, ' +
    Movimientos + 'AS ENTRADAS, ' + Movimientos + 'AS SALIDAS, ' +
    'O.PRECIO_SALIDA_ARTTAR, O.PRECIO_FINAL_ARTTAR, ' +
    'D.PRECIO_SALIDA_ARTTAR AS SAL_DEST, D.PRECIO_FINAL_ARTTAR AS ACTUAL, ' +
    'COALESCE(NULLIF(O.PRECIO_COSTE_ARTTAR, 0), ' +
    '(SELECT C.PRECIO_ULT_COMPRA_SKUC FROM fza_articulos_skus S ' +
    'JOIN fza_articulos_skus_costes C ' +
    'ON C.CODIGO_UNIDAD_SKU_SKUC = S.CODIGO_UNIDAD_SKU ' +
    'WHERE S.CODIGO_ART_SKU = A.CODIGO_ART_ART ' + Cobertura +
    'AND C.PRECIO_ULT_COMPRA_SKUC > 0 ' +
    'ORDER BY C.FECHA_ULT_COMPRA_SKUC DESC, C.INSTANTE_MODIF DESC, ' +
    'S.CODIGO_UNIDAD_SKU LIMIT 1), AP.PRECIO_ULT_COMPRA_AP) AS COSTE, ' +
    '(SELECT SUM(T.CANTIDAD_STK) FROM fza_articulos_skus S ' +
    'JOIN fza_articulos_stockactual T ' +
    'ON T.CODIGO_UNIDAD_STK = S.CODIGO_UNIDAD_SKU ' +
    'WHERE S.CODIGO_ART_SKU = A.CODIGO_ART_ART ' + Cobertura +
    'AND (:ALM = '''' OR FIND_IN_SET(T.CODIGO_ALM_STK, :ALM) > 0)' +
    ') AS STOCK, I.* FROM ' + Unidades +
    'JOIN fza_articulos A ON A.CODIGO_ART_ART = B.ART ' +
    'LEFT JOIN fza_articulos_tarifas O ON O.CODIGO_UNICO_ARTTAR = (%s) ' +
    'LEFT JOIN fza_articulos_familias F ' +
    'ON F.CODIGO_FAM_FAM = A.CODIGO_FAM_ART ' +
    'LEFT JOIN fza_articulos_proveedores AP ' +
    'ON AP.CODIGO_ART_AP = A.CODIGO_ART_ART ' +
    'AND AP.ESPROVEEDORPRINCIPAL_AP = ''S'' ' +
    'LEFT JOIN fza_proveedores P ON P.CODIGO_PRV_PRV = AP.CODIGO_PRV_AP ' +
    'LEFT JOIN (SELECT V.PORCENTAJE_NORMAL_IVA AS N, ' +
    'V.PORCENTAJE_REDUCIDO_IVA AS R, V.PORCENTAJE_SUPERREDUCIDO_IVA AS S, ' +
    'V.PORCENTAJE_EXENTO_IVA AS E FROM fza_ivas V ' +
    'JOIN fza_ivas_grupos G ON G.IVA_IVAGRP = V.IVA_IVAGRP ' +
    'WHERE G.ESDEFAULT_IVA_IVAGRP = ''S'' AND V.FECHA_DESDE_IVA <= CURDATE() ' +
    'AND (V.FECHA_HASTA_IVA IS NULL OR V.FECHA_HASTA_IVA >= CURDATE()) ' +
    'ORDER BY V.FECHA_DESDE_IVA DESC LIMIT 1) I ON 1=1 ' +
    'LEFT JOIN fza_articulos_tarifas D ON D.CODIGO_UNICO_ARTTAR = (%s) ' +
    // La carga explícita conserva las líneas al cambiar a otra tarifa
    // incluso si todavía no tienen precio en origen o destino.
    'WHERE (:PROV = '''' OR AP.CODIGO_PRV_AP = :PROV) ' +
    'AND (:SELECCION = 1 OR :COLOR = 0 ' +
    'OR O.CODIGO_UNICO_ARTTAR IS NOT NULL ' +
    'OR D.CODIGO_UNICO_ARTTAR IS NOT NULL) ' +
    'ORDER BY A.CODIGO_ART_ART, B.UNI';

// Restringir el conjunto antes de calcular precios y movimientos.
// Cada código se vincula como parámetro, también si contiene comillas.
function FiltroArticulos(const Codigos: TArray<string>): string;
var
  Nombres: TArray<string>;
  I: Integer;
begin
  if Length(Codigos) = 0 then
    Result := 'A0.ESACTIVO_ART = ''S'''
  else
  begin
    SetLength(Nombres, Length(Codigos));
    for I := 0 to High(Codigos) do
      Nombres[I] := ':ART' + I.ToString;
    Result := 'A0.CODIGO_ART_ART IN (' + string.Join(',', Nombres) + ')';
  end;
end;

procedure VincularArticulos(Q: TUniQuery; const Codigos: TArray<string>);
var
  I: Integer;
begin
  for I := 0 to High(Codigos) do
    Q.ParamByName('ART' + I.ToString).AsString := Codigos[I];
end;

function ConsultarVenta(Conexion: TUniConnection;
  const Origen, Destino: TTarifaVenta; Colores: Boolean;
  const Almacenes: string;
  const Codigos: TArray<string>; const Proveedor: string): TArticulosVenta;
var
  Q: TUniQuery;
  Lista: TList<TArticuloVenta>;
  A: TArticuloVenta;
  Factor: Double;
begin
  Lista := TList<TArticuloVenta>.Create;
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := Conexion;
    Q.ReadOnly := True;
    Q.SQL.Text := Format(SqlArticulos, ['TEMPORADA', 'MARCA', 'E', 'S',
      FiltroArticulos(Codigos),
      SqlSeleccionPrecioTarifa('B.ART', 'B.UNI', ':ORI', 'CURDATE()'),
      SqlSeleccionPrecioTarifa('B.ART', 'B.UNI', ':DEST', 'CURDATE()')]);
    Q.ParamByName('ALM').AsString := Almacenes;
    VincularArticulos(Q, Codigos);
    Q.ParamByName('PROV').AsString := Proveedor;
    Q.ParamByName('SELECCION').AsInteger := Ord(Length(Codigos) > 0);
    Q.ParamByName('COLOR').AsInteger := Ord(Colores);
    Q.ParamByName('ORI').AsString := Origen.Codigo;
    Q.ParamByName('DEST').AsString := Destino.Codigo;
    Q.Open;
    while not Q.Eof do
    begin
      A := Default(TArticuloVenta);
      A.Articulo := Q.FieldByName('CODIGO_ART_ART').AsString;
      A.Unidad := Q.FieldByName('UNI').AsString;
      A.Nombre := Q.FieldByName('DESCRIPCION_ART').AsString;
      A.CodigoFamilia := Q.FieldByName('CODIGO_FAM_ART').AsString;
      A.Familia := Q.FieldByName('NOMBRE_FAM_FAM').AsString;
      A.Proveedor := Q.FieldByName('RAZON_SOCIAL_PRV').AsString;
      A.CodigoProveedor := Q.FieldByName('CODIGO_PRV_AP').AsString;
      A.RefProveedor := Q.FieldByName('REF_PROVEEDOR_AP').AsString;
      A.Temporada := Q.FieldByName('TEMPORADA').AsString;
      A.Marca := Q.FieldByName('MARCA').AsString;
      A.Entradas := Q.FieldByName('ENTRADAS').AsFloat;
      A.Salidas := Q.FieldByName('SALIDAS').AsFloat;
      A.Iva := PorcentajeIvaPorTipo(Q.FieldByName('TIPO_IVA_ART').AsString,
        Q.FieldByName('N').AsFloat, Q.FieldByName('R').AsFloat,
        Q.FieldByName('S').AsFloat, Q.FieldByName('E').AsFloat);
      A.ConIva := Destino.IncluyeIva;
      A.Stock := Q.FieldByName('STOCK').AsFloat;
      A.Coste := Q.FieldByName('COSTE').AsCurrency;
      A.HayDestino := not Q.FieldByName('ACTUAL').IsNull;
      A.Actual := Q.FieldByName('ACTUAL').AsCurrency;
      A.SalidaDestino := Q.FieldByName('SAL_DEST').AsCurrency;
      Factor := 1;
      if Origen.IncluyeIva <> A.ConIva then
      begin
        Factor := 1 + A.Iva / 100;
        if Origen.IncluyeIva then
          Factor := 1 / Factor;
      end;
      A.Salida := RedondearACentimos(
        Q.FieldByName('PRECIO_SALIDA_ARTTAR').AsFloat * Factor);
      A.FinalOrigen := RedondearACentimos(
        Q.FieldByName('PRECIO_FINAL_ARTTAR').AsFloat * Factor);
      Lista.Add(A);
      Q.Next;
    end;
    Result := Lista.ToArray;
  finally
    Q.Free;
    Lista.Free;
  end;
end;

function PreciosActivos(Conexion: TUniConnection;
  const Articulo: string): TPreciosActivos;
var
  Q: TUniQuery;
  P: TPrecioActivo;
begin
  Result := nil;
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := Conexion;
    Q.SQL.Text :=
      'SELECT N.NOMBRE_TAR_TAR, X.CODIGO_UNIDAD_ARTTAR, ' +
      'N.ESIMP_INCL_TAR, X.PRECIO_SALIDA_ARTTAR, ' +
      'X.PRECIO_FINAL_ARTTAR, X.PORCENTAJE_DTO_ARTTAR, ' +
      'X.CODIGO_TAR_ARTTAR ' + Vigentes +
      'AND X.CODIGO_ART_ARTTAR = :ART ' +
      'ORDER BY N.ORDEN_TAR, X.CODIGO_TAR_ARTTAR, X.CODIGO_UNIDAD_ARTTAR';
    Q.ParamByName('ART').AsString := Articulo;
    Q.Open;
    while not Q.Eof do
    begin
      P.Tarifa := Q.Fields[0].AsString;
      if P.Tarifa = '' then
        P.Tarifa := Q.Fields[6].AsString;
      P.Unidad := Q.Fields[1].AsString;
      if P.Unidad = '' then
        P.Unidad := 'Artículo completo';
      P.Iva := 'No';
      if Q.Fields[2].AsString = 'S' then
        P.Iva := 'Sí';
      P.Pvp := Q.Fields[3].AsCurrency;
      P.Final := Q.Fields[4].AsCurrency;
      P.Dto := Q.Fields[5].AsFloat;
      Result := Result + [P];
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;
procedure SalidasPorPeriodo(Conexion: TUniConnection; const Almacenes: string;
  const Plan: TPlanVenta; var Articulos: TArticulosVenta;
  const Codigos: TArray<string>);
var
  Q: TUniQuery;
  Indices: TDictionary<string, Integer>;
  I, Fila: Integer;
  Consulta, Campo: string;
  Inicio, Fin: TDateTime;
begin
  // Una consulta para todos los periodos. Cada fecha final incluye
  // también los movimientos con hora del último día.
  if not Plan.Rebajas or (Length(Articulos) = 0) then
    Exit;
  Indices := TDictionary<string, Integer>.Create;
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := Conexion;
    Q.ReadOnly := True;
    Inicio := 0;
    Fin := 0;
    Consulta := 'SELECT B.ART, B.UNI';
    for I := 1 to MaxEtapas do
      if Plan.Etapas[I].Activa then
      begin
        Campo := I.ToString;
        Consulta := Consulta + ', SUM(CASE WHEN M.FECHA_MOV >= :DESDE' +
          Campo + ' AND M.FECHA_MOV < :HASTA' + Campo + ' THEN ' +
          'CASE WHEN M.TIPO_MOV = ''S'' THEN GREATEST(M.CANTIDAD_MOV, 0) ' +
          'ELSE GREATEST(-M.CANTIDAD_MOV, 0) END ELSE 0 END) AS P' + Campo;
        if (Inicio = 0) or (Plan.Etapas[I].Desde < Inicio) then
          Inicio := Plan.Etapas[I].Desde;
        if Plan.Etapas[I].Hasta > Fin then
          Fin := Plan.Etapas[I].Hasta;
      end;
    Q.SQL.Text := Consulta + ' FROM ' +
      Format(Unidades, [FiltroArticulos(Codigos)]) +
      'JOIN fza_articulos_skus S ON S.CODIGO_ART_SKU = B.ART ' + Cobertura +
      'JOIN fza_movimientos_almacen M ' +
      'ON M.CODIGO_UNIDAD_MOV = S.CODIGO_UNIDAD_SKU ' +
      'WHERE M.ESACTIVO_MOV = ''S'' AND M.TIPO_MOV IN (''E'', ''S'') ' +
      'AND M.FECHA_MOV >= :INICIO AND M.FECHA_MOV < :FIN ' +
      'AND (:ALM = '''' OR FIND_IN_SET(M.CODIGO_ALM_MOV, :ALM) > 0) ' +
      'GROUP BY B.ART, B.UNI';
    VincularArticulos(Q, Codigos);
    Q.ParamByName('COLOR').AsInteger := 1;
    Q.ParamByName('ALM').AsString := Almacenes;
    Q.ParamByName('INICIO').AsDateTime := Trunc(Inicio);
    Q.ParamByName('FIN').AsDateTime := Trunc(Fin) + 1;
    for I := 1 to MaxEtapas do
      if Plan.Etapas[I].Activa then
      begin
        Q.ParamByName('DESDE' + I.ToString).AsDateTime :=
          Trunc(Plan.Etapas[I].Desde);
        Q.ParamByName('HASTA' + I.ToString).AsDateTime :=
          Trunc(Plan.Etapas[I].Hasta) + 1;
      end;
    Q.Open;
    for Fila := 0 to High(Articulos) do
    begin
      Indices.Add(Articulos[Fila].Articulo + #0 + Articulos[Fila].Unidad,
        Fila);
      for I := 1 to MaxEtapas do
        Articulos[Fila].SalidasEtapa[I] := 0;
    end;
    while not Q.Eof do
    begin
      if Indices.TryGetValue(Q.Fields[0].AsString + #0 + Q.Fields[1].AsString,
        Fila) then
        for I := 1 to MaxEtapas do
          if Plan.Etapas[I].Activa then
            Articulos[Fila].SalidasEtapa[I] :=
              Q.FieldByName('P' + I.ToString).AsFloat;
      Q.Next;
    end;
  finally
    Q.Free;
    Indices.Free;
  end;
end;

end.
