unit UniDataProveedoresIA;

interface

uses
  inLibConexionesIntf, inLibAnalisisProveedoresIA;

type
  TVentaParaCompraIA = record
    Articulo, Sku: string;
    Unidades, Total: Currency;
    DevolucionNeta, Fraccion: Boolean;
  end;

function ProveedorFiltroIA(const AConexiones: IServicioConexiones;
  const ATexto: string; out ANombre: string): string;

function RankingCompraIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; const AProveedor: string;
  ACantidad: Integer; AHistorico: Boolean; out ACodigo, AAmbito: string):
  TArray<TVentaParaCompraIA>;

function CompararProveedoresIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; out ADetalle: string): string;

function ConsultarSqlIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; const ASql: string;
  APedidos, AVentas: Boolean; out AJson: string): string;
function SqlMasVendidosIA(AHistorico: Boolean; ACantidad: Integer): string;
function MasVendidosIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; AHistorico: Boolean;
  ACantidad: Integer): TArray<TArray<string>>;

function ProveedorPedidoPdf(const AConexiones: IServicioConexiones;
  const Empresa, Nombre, Nif, Referencia: string; out Razon: string): string;

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Collections,
  Data.DB, Uni, UniDataConsultaIA,
  inLibInformeMultiFiltroPersistenciaIntf,
  inLibInformeMovimientosVentasArticuloPersistenciaIntf,
  UniDataInformeMovimientosVentasArticuloRepositorio,
  UniDataInformeMultiFiltroRepositorio, UniDataPedidosIA;

function AlmacenesPermitidos(AConexion: TUniConnection;
  const AFiltro: TFiltroProveedoresIA; out AAmbito: string): string;
var
  Opciones: TOpcionesInformeMultiFiltro;
  Opcion: TOpcionInformeMultiFiltro;
  Empresas: TStringList;
begin
  Result := '';
  Opciones := CrearRepositorioInformeMultiFiltroUniDAC(AConexion,
    AFiltro.Empresa, AFiltro.Almacen).ListarAlmacenes;
  if Length(Opciones) = 0 then
    raise EInvalidOp.Create('Sin almacenes activos autorizados.');
  Empresas := TStringList.Create;
  try
    Empresas.Sorted := True;
    Empresas.Duplicates := dupIgnore;
    for Opcion in Opciones do
    begin
      if (Opcion.Codigo = '') or (Pos(',', Opcion.Codigo) > 0) or
        (Opcion.Empresa = '') then
        raise EInvalidOp.Create('Revisa el código o empresa del almacén.');
      Empresas.Add(Opcion.Empresa);
      if Result <> '' then
        Result := Result + ',';
      Result := Result + Opcion.Codigo;
    end;
    AAmbito := Format('%d empresas y %d almacenes activos autorizados',
      [Empresas.Count, Length(Opciones)]);
    if Empresas.Count = 1 then
      AAmbito := AAmbito + ' (empresa ' + Empresas[0] + ')';
    if AFiltro.Almacen <> '' then
      AAmbito := AAmbito + ' (solo almacén ' + AFiltro.Almacen + ')';
  finally
    Empresas.Free;
  end;
end;

function ProveedorPedidoPdf(const AConexiones: IServicioConexiones;
  const Empresa, Nombre, Nif, Referencia: string; out Razon: string): string;
var
  C: TUniConnection;
  Q: TUniQuery;
  Fiscal: string;
begin
  Result := '';
  Razon := Nombre;
  C := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Q := TUniQuery.Create(C);
    Q.Connection := C;
    Q.SQL.Text := 'SELECT CODIGO_PRV_PRV, RAZON_SOCIAL_PRV, ' +
      'ESACTIVO_PRV, UPPER(REGEXP_REPLACE(NIF_PRV, ' +
      '''[^a-zA-Z0-9]'', '''')) FROM fza_proveedores WHERE ' +
      '(:nif <> '''' AND UPPER(REGEXP_REPLACE(NIF_PRV, ' +
      '''[^a-zA-Z0-9]'', '''')) = :nif) OR ' +
      'REGEXP_REPLACE(RAZON_SOCIAL_PRV, ''[[:punct:][:space:]]'', '''') ' +
      '= REGEXP_REPLACE(:p, ''[[:punct:][:space:]]'', '''') OR ' +
      'TRIM(NOMBRE_PRV) = :p LIMIT 2';
    Q.ParamByName('nif').AsString := Nif;
    Q.ParamByName('p').AsString := Nombre;
    Q.Open;
    if not Q.IsEmpty then
    begin
      Result := Trim(Q.Fields[0].AsString);
      Razon := Trim(Q.Fields[1].AsString);
      Fiscal := Trim(Q.Fields[3].AsString);
      if (Q.Fields[2].AsString <> 'S') or (Result = '') then
        raise EArgumentException.Create('Revisa el proveedor inactivo.');
      if (Fiscal <> '') and (Nif <> '') and not SameText(Fiscal, Nif) then
        raise EArgumentException.Create('El NIF y el proveedor no coinciden.');
      Q.Next;
      if not Q.Eof then
        raise EArgumentException.Create('Hay varias fichas de proveedor ' +
          'compatibles con el PDF. Revisa las coincidencias.');
      Q.Close;
      Q.SQL.Text := 'SELECT SERIE_PEDC, NUMERO_PEDC, ''PC'' ' +
        'FROM fza_pedidos_compra WHERE CODIGO_EMP_PEDC = :e ' +
        'AND CODIGO_PRV_PEDC = :p AND TRIM(REF_PROVEEDOR_PEDC) = :r ' +
        'UNION ALL SELECT SERIE_SES, NUMERO_SES, ''SE'' ' +
        'FROM fza_compras_sesiones WHERE CODIGO_EMP_SES = :e ' +
        'AND CODIGO_PRV_SES = :p AND TRIM(REF_PRV_SES) = :r LIMIT 1';
      Q.ParamByName('p').AsString := Result;
      Q.ParamByName('e').AsString := Empresa;
      Q.ParamByName('r').AsString := Referencia;
      Q.Open;
      if not Q.IsEmpty then
        raise EArgumentException.CreateFmt('Referencia ya registrada. ' +
          'Revisa %s/%s/%s/%s antes de continuar.', [Q.Fields[2].AsString,
          Empresa, Q.Fields[0].AsString, Q.Fields[1].AsString]);
    end;
  finally
    C.Free;
  end;
end;

function ProveedorFiltroIA(const AConexiones: IServicioConexiones;
  const ATexto: string; out ANombre: string): string;
var
  C: TUniConnection;
  Q: TUniQuery;
  Prioridad: Integer;
begin
  if Trim(ATexto) = '' then
    raise EArgumentException.Create('Indica el proveedor.');
  C := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Q := TUniQuery.Create(C);
    Q.Connection := C;
    // Un albarán histórico puede pertenecer a un proveedor ya inactivo.
    Q.SQL.Text := 'SELECT CODIGO_PRV_PRV, RAZON_SOCIAL_PRV, ' +
      'CASE WHEN CODIGO_PRV_PRV = :p THEN 2 WHEN RAZON_SOCIAL_PRV = :p ' +
      'OR NOMBRE_PRV = :p THEN 1 ELSE 0 END AS preferencia ' +
      'FROM fza_proveedores WHERE CODIGO_PRV_PRV = :p OR ' +
      'INSTR(RAZON_SOCIAL_PRV, :p) > 0 OR INSTR(NOMBRE_PRV, :p) > 0 ' +
      'ORDER BY preferencia DESC, CODIGO_PRV_PRV LIMIT 2';
    Q.ParamByName('p').AsString := Trim(ATexto);
    Q.Open;
    if Q.IsEmpty then
      raise EArgumentException.Create('No encuentro ese proveedor. ' +
        'Indica el código o la razón social.');
    Result := Trim(Q.Fields[0].AsString);
    ANombre := Trim(Q.Fields[1].AsString);
    Prioridad := Q.Fields[2].AsInteger;
    Q.Next;
    if not Q.Eof and (Q.Fields[2].AsInteger = Prioridad) then
      raise EArgumentException.Create('Hay varios proveedores con ese ' +
        'nombre. Indica el código exacto.');
  finally
    C.Free;
  end;
end;

function RankingCompraIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; const AProveedor: string;
  ACantidad: Integer; AHistorico: Boolean; out ACodigo, AAmbito: string):
  TArray<TVentaParaCompraIA>;
var
  Conexion: TUniConnection;
  C: TCriteriosInformeMovimientosVentasArticulo;
  Datos: IResultadoInformeMovimientosVentasArticulo;
  Q: TUniQuery;
  Fila: TVentaParaCompraIA;
  Filas: TList<TVentaParaCompraIA>;
begin
  if (ACantidad < 1) or (ACantidad > 10) or (AProveedor = '') then
    raise EArgumentException.Create('Indica proveedor y de 1 a 10 artículos.');
  Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Q := TUniQuery.Create(Conexion);
    Q.Connection := Conexion;
    Q.SQL.Text := 'SELECT CODIGO_PRV_PRV, CODIGO_PRV_PRV = :p exacto ' +
      'FROM fza_proveedores WHERE ESACTIVO_PRV = ''S'' AND ' +
      '(CODIGO_PRV_PRV = :p OR INSTR(RAZON_SOCIAL_PRV, :p) > 0) ' +
      'ORDER BY exacto DESC, CODIGO_PRV_PRV LIMIT 2';
    Q.ParamByName('p').AsString := AProveedor;
    Q.Open;
    if Q.IsEmpty or ((Q.RecordCount > 1) and
      (Q.Fields[1].AsInteger = 0)) then
      raise EArgumentException.Create('No hay un proveedor activo único ' +
        'para «' + AProveedor + '». Indica su código.');
    ACodigo := Q.Fields[0].AsString;
    Q.Close;
    C := Default(TCriteriosInformeMovimientosVentasArticulo);
    C.FechaDesde := AFiltro.Hoy - 89;
    if AHistorico then
      C.FechaDesde := EncodeDate(1900, 1, 1);
    C.FechaHasta := AFiltro.Hoy;
    C.UsarInicioCompras := True;
    C.InicioCompras := C.FechaDesde;
    C.Almacenes := AlmacenesPermitidos(Conexion, AFiltro, AAmbito);
    C.Empresa := AFiltro.EmpresaSesion;
    C.Tarifa := AFiltro.Tarifa;
    C.Nivel1 := 'PRV';
    C.Nivel2 := 'COL';
    C.Nivel3 := 'TAL';
    C.VerCostes := AFiltro.VerCostes;
    // Las tablas temporales solo pertenecen a esta conexión del informe.
    // El procedimiento aplica devoluciones, anulaciones, lotes y traspasos.
    Datos := CrearRepositorioInformeMovimientosVentasArticuloUniDAC(
      Conexion).Preparar(C);
    Datos.DataSet.Last;
    Datos := nil;
    // PRV sin agrupar por almacén conserva en CODIGO_ALM el separador
    // ASCII 31 y el proveedor atribuido por el informe. No sumar sobre
    // el enlace de variantes: más de un SKU por celda es ambiguo.
    Q.SQL.Text :=
      'WITH v AS (SELECT CODIGO_ART art, ID_COLOR, ID_COPA, ID_TALLA, ' +
      'UDS_VEN uds FROM tmp_mva_ven WHERE CODIGO_ALM = ' +
      'CONCAT(CHAR(31 USING utf8mb4), :p) AND UDS_VEN <> 0), ' +
      'topart AS (SELECT art, SUM(uds) total, MIN(uds) minimo FROM v ' +
      'GROUP BY art HAVING SUM(uds) > 0 ORDER BY total DESC, art LIMIT ' +
      IntToStr(ACantidad) + '), variantes AS (SELECT CODIGO_ART art, ' +
      'ID_COLOR, ID_COPA, ID_TALLA, CASE WHEN COUNT(*) = 1 ' +
      'THEN MAX(CODIGO_UNIDAD) END sku FROM tmp_mva_sku_color GROUP BY ' +
      'CODIGO_ART, ID_COLOR, ID_COPA, ID_TALLA) ' +
      'SELECT t.art, t.total, t.minimo, k.sku, v.uds FROM topart t ' +
      'JOIN v ON v.art = t.art LEFT JOIN variantes k ON k.art = v.art ' +
      'AND k.ID_COLOR = v.ID_COLOR AND k.ID_COPA = v.ID_COPA ' +
      'AND k.ID_TALLA = v.ID_TALLA ORDER BY t.total DESC,t.art,k.sku';
    Q.ParamByName('p').AsString := ACodigo;
    Q.Open;
    Filas := TList<TVentaParaCompraIA>.Create;
    try
      while not Q.Eof do
      begin
        Fila.Articulo := Q.Fields[0].AsString;
        Fila.Total := Q.Fields[1].AsCurrency;
        Fila.DevolucionNeta := Q.Fields[2].AsFloat < 0;
        Fila.Sku := Q.Fields[3].AsString;
        Fila.Unidades := Q.Fields[4].AsCurrency;
        Fila.Fraccion := Frac(Q.Fields[4].AsFloat) <> 0;
        Filas.Add(Fila);
        Q.Next;
      end;
      Result := Filas.ToArray;
    finally
      Filas.Free;
    end;
  finally
    Datos := nil;
    Conexion.Free;
  end;
end;

procedure LeerPeriodo(AConexion: TUniConnection;
  const AFiltro: TFiltroProveedoresIA; const AAlmacenes: string;
  AReciente: Boolean; AAnalisis: TAnalisisProveedoresIA;
  ASql: TConsultaIA = nil);
var
  C: TCriteriosInformeMovimientosVentasArticulo;
  Datos: IResultadoInformeMovimientosVentasArticulo;
  Filas: TDataSet;
  Coste, Beneficio: Currency;
  Nombre, Codigo, Articulo: string;
  Fuente: TFuenteIA;
  Uds, Entradas: Double;
  Importe: Currency;
begin
  Fuente := fiHistorico;
  if AReciente then
    Fuente := fiVentas;
  C := Default(TCriteriosInformeMovimientosVentasArticulo);
  C.FechaDesde := EncodeDate(1900, 1, 1);
  if AReciente then
    C.FechaDesde := AFiltro.Hoy - 89;
  C.FechaHasta := AFiltro.Hoy;
  C.UsarInicioCompras := True;
  C.InicioCompras := C.FechaDesde;
  C.Almacenes := AAlmacenes;
  C.Empresa := AFiltro.EmpresaSesion;
  C.Tarifa := AFiltro.Tarifa;
  C.Nivel1 := 'PRV';
  C.Nivel2 := 'ART';
  C.VerCostes := AFiltro.VerCostes;
  Datos := CrearRepositorioInformeMovimientosVentasArticuloUniDAC(
    AConexion).Preparar(C);
  Filas := Datos.DataSet;
  Filas.First;
  while not Filas.Eof do
  begin
    Nombre := Filas.FieldByName('GRUPO1_ETIQ').AsString;
    if Nombre.StartsWith('Proveedor: ') then
      Delete(Nombre, 1, Length('Proveedor: '));
    Coste := 0;
    Beneficio := 0;
    if (AReciente or Assigned(ASql)) and AFiltro.VerCostes then
    begin
      Coste := Filas.FieldByName('IMP_COSTE').AsCurrency;
      Beneficio := Filas.FieldByName('BENEFICIO').AsCurrency;
    end;
    Codigo := Trim(Filas.FieldByName('GRUPO1_COD').AsString);
    Articulo := Trim(Filas.FieldByName('CODIGO_ART_ART').AsString);
    Uds := Filas.FieldByName('UDS_VENTA').AsFloat;
    Importe := Filas.FieldByName('IMP_VENTA').AsCurrency;
    Entradas := Filas.FieldByName('UNI_ENT_TOT').AsFloat;
    if not Assigned(ASql) then
      AAnalisis.Venta(Codigo, Nombre, Articulo, AReciente, Uds,
        Importe, Coste, Beneficio)
    else if AFiltro.VerCostes then
      ASql.Agregar(Fuente, [Codigo, Nombre, Articulo],
        [Uds, Importe, Entradas, Coste, Beneficio])
    else
      ASql.Agregar(Fuente, [Codigo, Nombre, Articulo],
        [Uds, Importe, Entradas]);
    Filas.Next;
  end;
end;

procedure LeerExistencias(AConexion: TUniConnection;
  const AAlmacenes: string; AAnalisis: TAnalisisProveedoresIA;
  ASql: TConsultaIA = nil);
const
  // La misma prioridad que en Movimientos de ventas por artículos.
  SQL_STOCK =
    'SELECT t.prv, t.art, MAX(p.RAZON_SOCIAL_PRV) AS nombre, ' +
    'SUM(t.uds) AS stock FROM (' +
    'SELECT a.CODIGO_ART_ART AS art, s.CANTIDAD_STK AS uds, ' +
    'COALESCE((SELECT NULLIF(NULLIF(TRIM(l.CODIGO_PRV_LOT), ''''), ' +
    '''0'') FROM fza_articulos_lotes l ' +
    'WHERE l.CODIGO_UNIDAD_LOT = s.CODIGO_UNIDAD_STK ' +
    'AND l.LOTE_LOT = s.LOTE_STK LIMIT 1), ' +
    '(SELECT MAX(ap.CODIGO_PRV_AP) FROM fza_articulos_proveedores ap ' +
    'WHERE ap.CODIGO_ART_AP = a.CODIGO_ART_ART ' +
    'AND ap.ESPROVEEDORPRINCIPAL_AP = ''S''), '''') AS prv ' +
    'FROM fza_articulos_stockactual s LEFT JOIN fza_articulos_skus k ' +
    'ON k.CODIGO_UNIDAD_SKU = s.CODIGO_UNIDAD_STK ' +
    'JOIN fza_articulos a ON a.CODIGO_ART_ART = ' +
    'COALESCE(k.CODIGO_ART_SKU, s.CODIGO_UNIDAD_STK) ' +
    'WHERE a.ESACTIVO_ART = ''S'' AND s.CANTIDAD_STK <> 0 ' +
    'AND FIND_IN_SET(s.CODIGO_ALM_STK, :ALMACENES) > 0) t ' +
    'LEFT JOIN fza_proveedores p ON p.CODIGO_PRV_PRV = t.prv ' +
    'GROUP BY t.prv, t.art';
var
  Q: TUniQuery;
begin
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := AConexion;
    Q.ReadOnly := True;
    Q.SQL.Text := SQL_STOCK;
    Q.ParamByName('ALMACENES').AsString := AAlmacenes;
    Q.Open;
    while not Q.Eof do
    begin
      if Assigned(ASql) then
        ASql.Agregar(fiStock, [Trim(Q.FieldByName('prv').AsString),
          Q.FieldByName('nombre').AsString,
          Trim(Q.FieldByName('art').AsString)],
          [Q.FieldByName('stock').AsFloat])
      else
        AAnalisis.Existencia(Trim(Q.FieldByName('prv').AsString),
          Q.FieldByName('nombre').AsString,
          Trim(Q.FieldByName('art').AsString),
          Q.FieldByName('stock').AsFloat);
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function CompararProveedoresIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; out ADetalle: string): string;
var
  Conexion: TUniConnection;
  Analisis: TAnalisisProveedoresIA;
  Almacenes, Ambito: string;
begin
  Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Analisis := TAnalisisProveedoresIA.Create(AFiltro.VerCostes);
    try
      Almacenes := AlmacenesPermitidos(Conexion, AFiltro, Ambito);
      LeerPeriodo(Conexion, AFiltro, Almacenes, False, Analisis);
      LeerPeriodo(Conexion, AFiltro, Almacenes, True, Analisis);
      LeerExistencias(Conexion, Almacenes, Analisis);
      Result := Analisis.Resumen(Ambito, AFiltro.Hoy, ADetalle);
    finally
      Analisis.Free;
    end;
  finally
    Conexion.Free;
  end;
end;

procedure LeerArticulos(AConexion: TUniConnection; ASql: TConsultaIA);
var
  Q: TUniQuery;
begin
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := AConexion;
    Q.ReadOnly := True;
    Q.SQL.Text := 'SELECT a.CODIGO_ART_ART, a.DESCRIPCION_ART, ' +
      'COUNT(DISTINCT e.CODIGO_UNIDAD_SKU) AS variantes ' +
      'FROM fza_articulos a LEFT JOIN vi_articulos_skus_etiquetas e ' +
      'ON e.CODIGO_ART_ART = a.CODIGO_ART_ART ' +
      'WHERE a.ESACTIVO_ART = ''S'' ' +
      'GROUP BY a.CODIGO_ART_ART, a.DESCRIPCION_ART';
    Q.Open;
    while not Q.Eof do
    begin
      ASql.Agregar(fiArticulos, [Trim(Q.Fields[0].AsString),
        Q.Fields[1].AsString], [Q.Fields[2].AsInteger]);
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

procedure CargarPedidos(AConexion: TUniConnection;
  const AFiltro: TFiltroProveedoresIA; AConsulta: TConsultaIA;
  ATiendas: Boolean);
var
  Q: TUniQuery;
  Linea: TArray<string>;
  Pendiente: Double;

  function Campo(const AClave: string): string;
  begin
    Result := Trim(Q.FieldByName(AClave).AsString);
  end;

  function Fecha(const AClave: string): string;
  begin
    Result := '';
    if not Q.FieldByName(AClave).IsNull and
      (Q.FieldByName(AClave).AsDateTime > 0) then
      Result := FormatDateTime('yyyy-mm-dd',
        Q.FieldByName(AClave).AsDateTime);
  end;

begin
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := AConexion;
    Q.ReadOnly := True;
    if ATiendas then
      Q.SQL.Text := SqlTiendasPedidosIA
    else
      Q.SQL.Text := SqlPedidosPendientesIA;
    Q.ParamByName('empresa').AsString := AFiltro.Empresa;
    Q.ParamByName('almacen').AsString := AFiltro.Almacen;
    Q.Open;
    if ATiendas and (Q.RecordCount > 50000) then
      raise EArgumentException.Create('Acota las tiendas a una empresa.');
    while not Q.Eof do
    begin
      if ATiendas then
        AConsulta.Agregar(fiTiendas, [Campo('empresa'), Campo('articulo'),
          Campo('sku'), Campo('alm'), Campo('tienda')],
          [Q.FieldByName('stock').AsFloat,
           Q.FieldByName('traspaso').AsFloat,
           Q.FieldByName('pedidos').AsFloat])
      else
      begin
        Linea := [Campo('empresa'), Campo('serie'), Campo('numero'),
          Campo('linea'), Fecha('fecha'), Fecha('entrega'),
          Campo('cliente'), Campo('alm'), Campo('articulo'),
          Campo('descripcion'), Campo('sku')];
        Pendiente := Q.FieldByName('pendiente').AsFloat;
        if Q.FieldByName('cubre').IsNull then
          AConsulta.Agregar(fiPedidos, Linea, [Pendiente])
        else
          AConsulta.Agregar(fiPedidos, Linea,
            [Pendiente, Q.FieldByName('cubre').AsFloat]);
      end;
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function SqlMasVendidosIA(AHistorico: Boolean; ACantidad: Integer): string;
var
  Origen: string;
begin
  if (ACantidad < 1) or (ACantidad > 10) then
    raise EArgumentException.Create('Elige entre 1 y 10 artículos.');
  Origen := 'ventas';
  if AHistorico then
    Origen := 'historico';
  Result := 'WITH v AS (SELECT articulo, SUM(unidades) AS uds FROM ' +
    Origen + ' WHERE TRIM(articulo) <> '''' GROUP BY articulo ' +
    'HAVING SUM(unidades) > 0 ORDER BY uds DESC, articulo LIMIT ' +
    IntToStr(ACantidad) + ') SELECT v.articulo, a.descripcion, ' +
    'v.uds FROM v LEFT JOIN articulos a USING(articulo) ' +
    'ORDER BY v.uds DESC, v.articulo';
end;

function MasVendidosIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; AHistorico: Boolean;
  ACantidad: Integer): TArray<TArray<string>>;
var
  Conexion: TUniConnection;
  Q: TConsultaIA;
  Almacenes, Ambito: string;
begin
  Q := TConsultaIA.Create(SqlMasVendidosIA(AHistorico, ACantidad));
  try
    Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
    try
      Almacenes := AlmacenesPermitidos(Conexion, AFiltro, Ambito);
      LeerPeriodo(Conexion, AFiltro, Almacenes, not AHistorico, nil, Q);
      LeerArticulos(Conexion, Q);
      Q.Consultar;
      Result := Q.Resultado;
    finally
      Conexion.Free;
    end;
  finally
    Q.Free;
  end;
end;

function ConsultarSqlIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; const ASql: string;
  APedidos, AVentas: Boolean; out AJson: string): string;
var
  Conexion: TUniConnection;
  Q: TConsultaIA;
  Almacenes, Ambito: string;
begin
  AJson := '';
  Q := TConsultaIA.Create(ASql);
  try
    if (Q.Usa(fiPedidos) or Q.Usa(fiTiendas)) and not APedidos then
      raise EArgumentException.Create('Sin permiso para Pedidos.');
    if (Q.Usa(fiVentas) or Q.Usa(fiHistorico)) and not AVentas then
      raise EArgumentException.Create('Sin permiso para Movimientos.');
    Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
    try
      Almacenes := AlmacenesPermitidos(Conexion, AFiltro, Ambito);
      if Q.Usa(fiPedidos) then
        CargarPedidos(Conexion, AFiltro, Q, False);
      if Q.Usa(fiTiendas) then
        CargarPedidos(Conexion, AFiltro, Q, True);
      if Q.Usa(fiVentas) then
        LeerPeriodo(Conexion, AFiltro, Almacenes, True, nil, Q);
      if Q.Usa(fiHistorico) then
        LeerPeriodo(Conexion, AFiltro, Almacenes, False, nil, Q);
      if Q.Usa(fiStock) then
        LeerExistencias(Conexion, Almacenes, nil, Q);
      if Q.Usa(fiArticulos) then
        LeerArticulos(Conexion, Q);
      Result := 'SQL · ' + Ambito + ' · ' + DateToStr(AFiltro.Hoy) +
        sLineBreak + Q.Consultar;
      AJson := Q.Json;
    finally
      Conexion.Free;
    end;
  finally
    Q.Free;
  end;
end;

end.
