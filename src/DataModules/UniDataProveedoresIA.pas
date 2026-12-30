unit UniDataProveedoresIA;

interface

uses
  System.SysUtils, inLibConexionesIntf, inLibAnalisisProveedoresIA;

type
  ESeleccionProveedorIA = class(EArgumentException);
  TCandidatoProveedorIA = record
    Codigo, Nombre: string;
  end;

  TVentaParaCompraIA = record
    Articulo, Sku: string;
    Unidades, Total: Currency;
    DevolucionNeta, Fraccion: Boolean;
  end;

function ProveedorFiltroIA(const AConexiones: IServicioConexiones;
  const ATexto: string; out ANombre: string): string;

function OpcionesProveedorIA(const AConexiones: IServicioConexiones;
  const ATexto: string): TArray<TCandidatoProveedorIA>;

function RankingCompraIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; const AProveedor: string;
  ACantidad: Integer; AHistorico: Boolean; out ACodigo, AAmbito: string;
  ADias: Integer = 90): TArray<TVentaParaCompraIA>;

function CompararProveedoresIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; out ADetalle: string): string;

function TotalesTpvIA(const AConexiones: IServicioConexiones;
  const AEmpresa, AAlmacen, ACaja: string; ADesde, AHasta: TDateTime;
  AExcel: Boolean; out AJson: string): string;
function ConsultarSqlIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; const ASql: string;
  APedidos, AVentas, AFamilias: Boolean; out AJson: string;
  APagos: Boolean = False): string;
function CompararTemporadasIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; const ATemporada, AReferencia: string;
  out AJson: string): string;
function Margen2TemporadaIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; const ATemporada, AActual: string;
  out AJson: string): string;
function RankingVentasIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; const AAgrupacion: string;
  ADesde, AHasta: TDateTime; out AJson: string): string;
function SqlMasVendidosIA(AHistorico: Boolean; ACantidad: Integer): string;
function MasVendidosIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; AHistorico: Boolean;
  ACantidad: Integer): TArray<TArray<string>>;

function ProveedorPedidoPdf(const AConexiones: IServicioConexiones;
  const Empresa, Nombre, Nif, Referencia: string; out Razon: string): string;

function ContarArticulosIA(const AConexiones: IServicioConexiones;
  const ATexto: string; out ATotal: Integer): Integer;

implementation

uses
  System.Classes, System.Generics.Collections, System.RegularExpressions,
  System.JSON, System.DateUtils, inLibValoresAutomaticos,
  Data.DB, Uni, UniDataConsultaIA,
  inLibComprasImpuestos, UniDataImpuestosRepositorio,
  inLibInformeMultiFiltroPersistenciaIntf,
  inLibInformeMovimientosVentasArticuloPersistenciaIntf,
  UniDataInformeMovimientosVentasArticuloRepositorio,
  UniDataInformeMultiFiltroRepositorio, UniDataPedidosIA;

function ContarArticulosIA(const AConexiones: IServicioConexiones;
  const ATexto: string; out ATotal: Integer): Integer;
var
  Conexion: TUniConnection;
  Q: TUniQuery;
begin
  Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Q := TUniQuery.Create(Conexion);
    Q.Connection := Conexion;
    Q.ReadOnly := True;
    Q.SQL.Text := 'SELECT COUNT(DISTINCT CODIGO_ART_ART), ' +
      'COUNT(DISTINCT CASE WHEN TRIM(COALESCE(CODIGO_FAM_ART, '''')) ' +
      '= '''' THEN CODIGO_ART_ART END) FROM vi_articulos';
    if Trim(ATexto) <> '' then
    begin
      Q.SQL.Add('WHERE INSTR(UPPER(CODIGO_ART_ART), UPPER(:codigo)) > 0 ' +
        'OR INSTR(UPPER(DESCRIPCION_ART), UPPER(:descripcion)) > 0');
      Q.ParamByName('codigo').AsString := Trim(ATexto);
      Q.ParamByName('descripcion').AsString := Trim(ATexto);
    end;
    Q.Open;
    ATotal := Q.Fields[0].AsInteger;
    Result := Q.Fields[1].AsInteger;
  finally
    Conexion.Free;
  end;
end;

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
    if Empresas.Count = 1 then
      AAmbito := 'Empresa ' + Empresas[0]
    else
      AAmbito := Format('%d empresas', [Empresas.Count]);
    if Length(Opciones) = 1 then
      AAmbito := AAmbito + ' · Almacén ' + Opciones[0].Codigo
    else
      AAmbito := AAmbito + Format(' · %d almacenes activos autorizados',
        [Length(Opciones)]);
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

// Solo sugiere. La selección vuelve a pasar por la consulta de activos.
function OpcionesProveedorIA(const AConexiones: IServicioConexiones;
  const ATexto: string): TArray<TCandidatoProveedorIA>;
var
  Palabras: TStringList;
  Texto, Parte, Puntos, P: string;
  I: Integer;
  Conexion: TUniConnection;
  Q: TUniQuery;
  Fila: TCandidatoProveedorIA;
begin
  Result := nil;
  Palabras := TStringList.Create;
  try
    for Texto in TRegEx.Split(LowerCase(ATexto), '[^\p{L}\d]+') do
    begin
      Parte := Texto;
      if Parte.EndsWith('iones') then
        Parte := Copy(Parte, 1, Length(Parte) - 2)
      else if (Length(Parte) >= 5) and Parte.EndsWith('s') then
        Delete(Parte, Length(Parte), 1);
      if (Length(Parte) >= 2) and (Palabras.Count < 6) and
        not TRegEx.IsMatch(Parte, '^(de|del|la|las|el|los|sl|sa|slu)$')
        and (Palabras.IndexOf(Parte) < 0) then
        Palabras.Add(Parte);
    end;
    if (Palabras.Count = 0) and (Trim(ATexto) <> '') then
      Palabras.Add(Trim(ATexto));
    Puntos := '0';
    for I := 0 to Palabras.Count - 1 do
    begin
      P := ':p' + IntToStr(I);
      Puntos := Puntos + ' + CASE WHEN INSTR(RAZON_SOCIAL_PRV, ' +
        P + ') > 0 OR INSTR(NOMBRE_PRV, ' + P + ') > 0 THEN 1 ELSE 0 END';
    end;
    Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
    try
      Q := TUniQuery.Create(Conexion);
      Q.Connection := Conexion;
      Q.ReadOnly := True;
      Q.SQL.Text := 'SELECT CODIGO_PRV_PRV, RAZON_SOCIAL_PRV, ' +
        'NOMBRE_PRV, ' + Puntos + ' AS puntos FROM fza_proveedores ' +
        'WHERE ESACTIVO_PRV = ''S'' HAVING puntos > 0 ' +
        'ORDER BY puntos DESC, CODIGO_PRV_PRV LIMIT 6';
      for I := 0 to Palabras.Count - 1 do
        Q.ParamByName('p' + IntToStr(I)).AsString := Palabras[I];
      Q.Open;
      while not Q.Eof do
      begin
        Fila.Codigo := Trim(Q.Fields[0].AsString);
        Fila.Nombre := Trim(Q.Fields[1].AsString);
        Parte := Trim(Q.Fields[2].AsString);
        if Fila.Nombre = '' then
          Fila.Nombre := Parte
        else if (Parte <> '') and not SameText(Parte, Fila.Nombre) then
          Fila.Nombre := Fila.Nombre + ' (' + Parte + ')';
        Result := Result + [Fila];
        Q.Next;
      end;
    finally
      Conexion.Free;
    end;
  finally
    Palabras.Free;
  end;
end;

function RankingCompraIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; const AProveedor: string;
  ACantidad: Integer; AHistorico: Boolean; out ACodigo, AAmbito: string;
  ADias: Integer): TArray<TVentaParaCompraIA>;
var
  Conexion: TUniConnection;
  C: TCriteriosInformeMovimientosVentasArticulo;
  Datos: IResultadoInformeMovimientosVentasArticulo;
  Q: TUniQuery;
  Fila: TVentaParaCompraIA;
  Filas: TList<TVentaParaCompraIA>;
begin
  if not AHistorico and ((ADias < 1) or (ADias > 3650)) then
    raise EArgumentException.Create('Indica entre 1 y 3650 días.');
  if (ACantidad < 1) or (ACantidad > 10) or (AProveedor = '') then
    raise EArgumentException.Create('Indica proveedor y de 1 a 10 artículos.');
  Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Q := TUniQuery.Create(Conexion);
    Q.Connection := Conexion;
    Q.SQL.Text := 'SELECT CODIGO_PRV_PRV, CODIGO_PRV_PRV = :p exacto ' +
      'FROM fza_proveedores WHERE ESACTIVO_PRV = ''S'' AND ' +
      '(CODIGO_PRV_PRV = :p OR (INSTR(RAZON_SOCIAL_PRV, :p) > 0 ' +
      'AND NOT EXISTS (SELECT 1 FROM fza_proveedores p ' +
      'WHERE p.CODIGO_PRV_PRV = :p))) ' +
      'ORDER BY exacto DESC, CODIGO_PRV_PRV LIMIT 2';
    Q.ParamByName('p').AsString := AProveedor;
    Q.Open;
    if Q.IsEmpty or ((Q.RecordCount > 1) and
      (Q.Fields[1].AsInteger = 0)) then
      raise ESeleccionProveedorIA.Create('No hay un proveedor activo único ' +
        'para «' + AProveedor + '». Indica su código.');
    ACodigo := Q.Fields[0].AsString;
    Q.Close;
    C := Default(TCriteriosInformeMovimientosVentasArticulo);
    if AHistorico then
      C.FechaDesde := EncodeDate(1900, 1, 1)
    else
      C.FechaDesde := AFiltro.Hoy - (ADias - 1);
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

function TablaRankingIA(ADatos: TDataSet; const ANiveles: TNivelesRankingIA;
  const APeriodo, AImpuestos: string; out AJson: string): string;
const
  MaxFilas = 20000;
var
  Tabla: TJSONObject;
  Filas, Fila: TJSONArray;
  Anterior1, Anterior2, Codigo1, Codigo2, Nombre1, Nombre2, Articulo: string;
  Grupos: Integer;
  Unidades, Importe, TotalUds, TotalVentas: Currency;

  function Etiqueta(const ACampo, ANombre: string): string;
  begin
    Result := Trim(ADatos.FieldByName(ACampo).AsString);
    if Result.StartsWith(ANombre + ': ') then
      Delete(Result, 1, Length(ANombre) + 2);
    if Result = '' then
      Result := '(sin ' + LowerCase(ANombre) + ')';
  end;

begin
  Result := ANiveles.Titulo + ' · ' + APeriodo;
  Grupos := 0;
  TotalUds := 0;
  TotalVentas := 0;
  Tabla := TJSONObject.Create;
  try
    Tabla.AddPair('alcance', APeriodo);
    Tabla.AddPair('columnas', TJSONArray.Create
      .Add('Código ' + LowerCase(ANiveles.Nombre1)).Add(ANiveles.Nombre1)
      .Add('Código ' + LowerCase(ANiveles.Nombre2)).Add(ANiveles.Nombre2)
      .Add('Artículo').Add('Descripción').Add('Unidades netas')
      .Add('Ventas ' + AImpuestos));
    Filas := TJSONArray.Create;
    Tabla.AddPair('filas', Filas);
    // El procedimiento ya ordena cada nivel y consolida por artículo.
    ADatos.First;
    while not ADatos.Eof and (Filas.Count < MaxFilas) do
    begin
      Codigo1 := Trim(ADatos.FieldByName('GRUPO1_COD').AsString);
      Codigo2 := Trim(ADatos.FieldByName('GRUPO2_COD').AsString);
      Nombre1 := Etiqueta('GRUPO1_ETIQ', ANiveles.Nombre1);
      Nombre2 := Etiqueta('GRUPO2_ETIQ', ANiveles.Nombre2);
      Articulo := Trim(ADatos.FieldByName('CODIGO_ART_ART').AsString);
      Unidades := ADatos.FieldByName('UDS_VENTA').AsCurrency;
      Importe := ADatos.FieldByName('IMP_VENTA').AsCurrency;
      TotalUds := TotalUds + Unidades;
      TotalVentas := TotalVentas + Importe;
      if (Grupos = 0) or (Anterior1 <> Codigo1) or (Anterior2 <> Codigo2) then
      begin
        Inc(Grupos);
        Anterior1 := Codigo1;
        Anterior2 := Codigo2;
        if Grupos <= 10 then
          Result := Result + sLineBreak + Nombre1 + ' · ' + Nombre2 +
            ' · ART/' + Articulo + ' · ' + CurrToStr(Unidades) + ' uds.';
      end;
      Fila := TJSONArray.Create;
      Filas.AddElement(Fila);
      Fila.Add(Codigo1).Add(Nombre1).Add(Codigo2).Add(Nombre2)
        .Add(Articulo).Add(ADatos.FieldByName('DESCRIPCION_ART').AsString);
      Fila.AddElement(TJSONNumber.Create(
        CurrToStr(Unidades, TFormatSettings.Invariant)));
      Fila.AddElement(TJSONNumber.Create(
        CurrToStr(Importe, TFormatSettings.Invariant)));
      ADatos.Next;
    end;
    if Filas.Count = 0 then
      Result := Result + sLineBreak + 'Sin ventas netas en ese periodo.'
    else
    begin
      if not ADatos.Eof then
        Result := Result + sLineBreak + 'Resultado parcial. Primeras ' +
          IntToStr(MaxFilas) + ' filas. Abre el informe para ver el resto.';
      Result := Result + sLineBreak + Format(
        '%d combinaciones · %d filas · %s unidades netas · %s %s',
        [Grupos, Filas.Count, CurrToStr(TotalUds),
         FormatFloat('#,##0.00', TotalVentas), AImpuestos]);
      Result := Result + sLineBreak +
        'Se muestra el primero por combinación (hasta 10 grupos).';
      Tabla.AddPair('parcial', TJSONBool.Create(not ADatos.Eof));
      AJson := Tabla.ToJSON;
    end;
  finally
    Tabla.Free;
  end;
end;

function RankingVentasIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; const AAgrupacion: string;
  ADesde, AHasta: TDateTime; out AJson: string): string;
var
  Conexion: TUniConnection;
  C: TCriteriosInformeMovimientosVentasArticulo;
  Datos: IResultadoInformeMovimientosVentasArticulo;
  Ambito, Impuestos: string;
  Niveles: TNivelesRankingIA;
begin
  AJson := '';
  Niveles := TNivelesRankingIA.Desde(AAgrupacion);
  Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    C := Default(TCriteriosInformeMovimientosVentasArticulo);
    C.Empresa := AFiltro.EmpresaSesion;
    C.Tarifa := AFiltro.Tarifa;
    C.FechaDesde := ADesde;
    C.FechaHasta := AHasta;
    C.UsarInicioCompras := True;
    C.InicioCompras := ADesde;
    C.Almacenes := AlmacenesPermitidos(Conexion, AFiltro, Ambito);
    C.ConImpuestos := ObtenerRecargoComprasEmpresa(
      CrearLecturasImpuestos(Conexion), C.Empresa) = 'S';
    Impuestos := 'sin impuestos';
    if C.ConImpuestos then
      Impuestos := 'con impuestos';
    C.Nivel1 := Niveles.Primero;
    C.Nivel2 := Niveles.Segundo;
    C.Nivel3 := 'ART';
    C.SoloVentas := True;
    C.UsarOrden := True;
    C.Orden := omvaUnidadesVenta;
    C.OrdenDescendente := True;
    Datos := CrearRepositorioInformeMovimientosVentasArticuloUniDAC(
      Conexion).Preparar(C);
    Result := TablaRankingIA(Datos.DataSet, Niveles,
      DateToStr(ADesde) + ' a ' + DateToStr(AHasta) + ' · ' + Ambito,
      Impuestos, AJson);
  finally
    Datos := nil;
    Conexion.Free;
  end;
end;

type
  TTemporadaComparada = record
    Nombre: string;
    Anio: Integer;
    Corte: TDateTime;
  end;

function ClaveTemporadaIA(const ATexto: string): string;
begin
  Result := TRegEx.Replace(Trim(ATexto).ToUpperInvariant, '[\s/_-]+', '');
  Result := TRegEx.Replace(Result, '^(OTOÑO|OTONO)?INVIERNO', 'INV');
  Result := TRegEx.Replace(Result, '^(PRIMAVERA)?VERANO', 'VR');
end;

function TemporadaComparadaIA(Q: TUniQuery;
  const ATexto: string): TTemporadaComparada;
var
  Clave, Nombre: string;
  Coincidencias: Integer;
  Anios: TMatchCollection;
begin
  Result := Default(TTemporadaComparada);
  Clave := ClaveTemporadaIA(ATexto);
  Coincidencias := 0;
  Q.First;
  while not Q.Eof do
  begin
    Nombre := Trim(Q.FieldByName('PV').AsString);
    if (Q.FieldByName('ID_PV_ARTPROP').AsString = Trim(ATexto)) or
      (ClaveTemporadaIA(Nombre) = Clave) then
    begin
      Inc(Coincidencias);
      Result.Nombre := Nombre;
    end;
    Q.Next;
  end;
  if (Coincidencias <> 1) or (Clave = '') or Result.Nombre.Contains(',') then
    raise EArgumentException.Create('No hay una coincidencia única para «' +
      ATexto + '». Consulta las temporadas e indica el código.');
  Anios := TRegEx.Matches(Result.Nombre, '(?<!\d)(19|20)\d{2}(?!\d)');
  if Anios.Count <> 1 then
    raise EArgumentException.Create('La temporada «' + Result.Nombre +
      '» no indica un año único para comparar al mismo día.');
  Result.Anio := StrToInt(Anios[0].Value);
end;

function DatosTemporadaIA(Conexion: TUniConnection;
  C: TCriteriosInformeMovimientosVentasArticulo;
  const T: TTemporadaComparada): TJSONObject;
type
  TCompras = record
    Uds, Importe: Double;
  end;
var
  Posteriores: TDictionary<string, TCompras>;
  Compras: TCompras;
  Q: TUniQuery;
  Codigo, Nombre: string;
  Fila, Filas: TJSONArray;

  procedure Consultar(AInicio: TDateTime);
  var
    Datos: IResultadoInformeMovimientosVentasArticulo;
  begin
    C.InicioCompras := AInicio;
    Datos := CrearRepositorioInformeMovimientosVentasArticuloUniDAC(
      Conexion).Preparar(C);
    Datos.DataSet.Last;
    Datos := nil;
    Q.Open;
  end;

  procedure Numero(AValor: Double);
  begin
    Fila.AddElement(TJSONNumber.Create(
      FormatFloat('0.######', AValor, TFormatSettings.Invariant)));
  end;

begin
  C.Temporadas := T.Nombre;
  C.FechaHasta := T.Corte;
  Q := TUniQuery.Create(Conexion);
  Q.Connection := Conexion;
  Q.ReadOnly := True;
  Q.SQL.Text := 'SELECT GRUPO1_COD, MIN(GRUPO1_ETIQ), SUM(UNI_ENT_TOT), ' +
    'SUM(IMP_ENT_TOT), SUM(UDS_VENTA), SUM(IMP_VENTA_REGIMEN), ' +
    'SUM(IMP_COSTE), SUM(BENEFICIO) FROM tmp_mva_resultado ' +
    'GROUP BY GRUPO1_COD ORDER BY GRUPO1_COD';
  Posteriores := TDictionary<string, TCompras>.Create;
  try
    // FechaHasta limita ventas. InicioCompras solo fija el límite inferior
    // de entradas. Restamos las posteriores con los mismos filtros y lotes.
    Consultar(T.Corte + 1);
    while not Q.Eof do
    begin
      Compras.Uds := Q.Fields[2].AsFloat;
      Compras.Importe := Q.Fields[3].AsFloat;
      Posteriores.Add(Trim(Q.Fields[0].AsString), Compras);
      Q.Next;
    end;
    Q.Close;
    Consultar(C.FechaDesde);
    Filas := TJSONArray.Create;
    try
      while not Q.Eof do
      begin
        Codigo := Trim(Q.Fields[0].AsString);
        if not Posteriores.TryGetValue(Codigo, Compras) then
          Compras := Default(TCompras);
        Compras.Uds := Q.Fields[2].AsFloat - Compras.Uds;
        Compras.Importe := Q.Fields[3].AsFloat - Compras.Importe;
        if Abs(Compras.Uds) + Abs(Compras.Importe) +
          Abs(Q.Fields[4].AsFloat) + Abs(Q.Fields[5].AsFloat) > 0.0000005 then
        begin
          Nombre := Trim(Q.Fields[1].AsString);
          if Nombre.StartsWith('Proveedor: ') then
            Delete(Nombre, 1, Length('Proveedor: '));
          Fila := TJSONArray.Create;
          Filas.AddElement(Fila);
          Fila.Add(Codigo).Add(Nombre);
          Numero(Compras.Uds);
          Numero(Compras.Importe);
          for var I := 4 to 7 do
            Numero(Q.Fields[I].AsFloat);
        end;
        Q.Next;
      end;
      Result := TJSONObject.Create.AddPair('nombre', T.Nombre)
        .AddPair('corte', FormatDateTime('dd/mm/yyyy', T.Corte))
        .AddPair('filas', Filas);
      Filas := nil;
    finally
      Filas.Free;
    end;
  finally
    Posteriores.Free;
    Q.Free;
  end;
end;

function CompararTemporadasIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; const ATemporada, AReferencia: string;
  out AJson: string): string;
var
  Conexion: TUniConnection;
  Q: TUniQuery;
  C: TCriteriosInformeMovimientosVentasArticulo;
  A, B: TTemporadaComparada;
  Ambito: string;
  Tabla: TJSONObject;
begin
  AJson := '';
  if not AFiltro.VerCostes then
    raise EArgumentException.Create('Necesitas permiso para ver costes.');
  Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Q := TUniQuery.Create(Conexion);
    Q.Connection := Conexion;
    Q.ReadOnly := True;
    Q.SQL.Text := 'SELECT PV, ID_PV_ARTPROP FROM fza_propiedades_valores ' +
      'WHERE ID_PROP_PV = ''TEMPORADA'' AND IFNULL(ESACTIVO_PV,''S'') = ''S''';
    Q.Open;
    A := TemporadaComparadaIA(Q, ATemporada);
    B := TemporadaComparadaIA(Q, AReferencia);
    Q.Close;
    if SameText(A.Nombre, B.Nombre) then
      raise EArgumentException.Create('Elige dos temporadas distintas.');
    if (A.Anio > YearOf(AFiltro.Hoy)) or (B.Anio > YearOf(AFiltro.Hoy)) then
      raise EArgumentException.Create('La temporada aún no ha comenzado.');
    A.Corte := IncYear(AFiltro.Hoy, A.Anio - YearOf(AFiltro.Hoy));
    B.Corte := IncYear(AFiltro.Hoy, B.Anio - YearOf(AFiltro.Hoy));
    if DayOf(A.Corte) <> DayOf(B.Corte) then
    begin
      A.Corte := EncodeDate(A.Anio, 2, 28);
      B.Corte := EncodeDate(B.Anio, 2, 28);
    end;
    C := Default(TCriteriosInformeMovimientosVentasArticulo);
    C.FechaDesde := EncodeDate(1900, 1, 1);
    C.UsarInicioCompras := True;
    C.Almacenes := AlmacenesPermitidos(Conexion, AFiltro, Ambito);
    C.Empresa := AFiltro.EmpresaSesion;
    C.Tarifa := AFiltro.Tarifa;
    C.VerCostes := True;
    C.Nivel1 := 'PRV';
    C.Nivel2 := 'ART';
    Tabla := TJSONObject.Create;
    try
      Tabla.AddPair('alcance', Ambito);
      Tabla.AddPair('temporada', DatosTemporadaIA(Conexion, C, A));
      Tabla.AddPair('referencia', DatosTemporadaIA(Conexion, C, B));
      AJson := Tabla.ToJSON;
      Result := 'Comparativa de temporadas · ' + Ambito;
    finally
      Tabla.Free;
    end;
  finally
    Conexion.Free;
  end;
end;

function Margen2TemporadaIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; const ATemporada, AActual: string;
  out AJson: string): string;
var
  Conexion: TUniConnection;
  C: TCriteriosInformeMovimientosVentasArticulo;
  Datos: IResultadoInformeMovimientosVentasArticulo;
  Q: TUniQuery;
  Temporada, Ambito, Lista, Nombre, Margen: string;
  Tabla: TJSONObject;
  Filas, Fila: TJSONArray;
  I: Integer;
begin
  AJson := '';
  if not AFiltro.VerCostes then
    raise EArgumentException.Create('Necesitas permiso para ver costes.');
  Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Temporada := Trim(ATemporada);
    if SameText(Temporada, 'actual') or (Temporada = '') then
      Temporada := Trim(AActual);
    Q := TUniQuery.Create(Conexion);
    Q.Connection := Conexion;
    Q.ReadOnly := True;
    Q.SQL.Text := 'SELECT PV, ID_PV_ARTPROP FROM fza_propiedades_valores ' +
      'WHERE ID_PROP_PV = ''TEMPORADA'' AND IFNULL(ESACTIVO_PV,''S'') ' +
      '= ''S'' ORDER BY ORDEN_PV IS NULL, ORDEN_PV, PV, ID_PV_ARTPROP';
    Q.Open;
    if (Temporada = '') or Temporada.Contains(',') or
      (ResolverTemporadaDefecto(Q, Temporada) <= 0) then
    begin
      Lista := '';
      Q.First;
      while not Q.Eof and (Length(Lista) < 800) do
      begin
        Lista := Lista + sLineBreak + Q.Fields[1].AsString + ' · ' +
          Q.Fields[0].AsString;
        Q.Next;
      end;
      if Lista = '' then
        raise EArgumentException.Create('No hay temporadas activas.');
      raise EArgumentException.Create('Elige la temporada para Margen2. ' +
        'Escribe /margen2 seguido del nombre o código.' + Lista);
    end;
    Temporada := Trim(Q.Fields[0].AsString);
    Q.Close;
    if (Temporada = '') or Temporada.Contains(',') then
      raise EArgumentException.Create('Temporada no válida para el informe.');
    C := Default(TCriteriosInformeMovimientosVentasArticulo);
    C.Temporadas := Temporada;
    C.FechaDesde := EncodeDate(1900, 1, 1);
    C.FechaHasta := AFiltro.Hoy;
    C.UsarInicioCompras := True;
    C.InicioCompras := C.FechaDesde;
    C.Almacenes := AlmacenesPermitidos(Conexion, AFiltro, Ambito);
    C.Empresa := AFiltro.EmpresaSesion;
    C.Tarifa := AFiltro.Tarifa;
    C.VerCostes := True;
    C.Nivel1 := 'PRV';
    C.Nivel2 := 'ART';
    Datos := CrearRepositorioInformeMovimientosVentasArticuloUniDAC(
      Conexion).Preparar(C);
    Datos.DataSet.Last;
    Datos := nil;
    // El mismo cociente de totales que usa el informe al ordenar por M2.
    // Una entrada nula no proporciona una base para comparar proveedores.
    Q.SQL.Text := 'SELECT GRUPO1_COD, MIN(GRUPO1_ETIQ), SUM(UDS_VENTA), ' +
      'ROUND(SUM(IMP_VENTA_REGIMEN),2), ROUND(SUM(IMP_ENT_TOT),2), ' +
      'ROUND(SUM(VENTA_ENT),2), ROUND(SUM(VENTA_ENT) / ' +
      'NULLIF(SUM(IMP_ENT_TOT),0) * 100,2) m2, ' +
      'ROUND(SUM(BENEFICIO) / NULLIF(SUM(IMP_COSTE),0) * 100,2) m1 ' +
      'FROM tmp_mva_resultado GROUP BY GRUPO1_COD ' +
      'HAVING SUM(ABS(IMP_ENT_TOT)+ABS(IMP_VENTA_REGIMEN)+' +
      'ABS(UDS_VENTA)) > 0 ORDER BY m2 DESC, GRUPO1_COD LIMIT 51';
    Q.Open;
    Result := 'Margen2 por proveedor · ' + Temporada + ' · ' + Ambito +
      ' · Histórico hasta ' + DateToStr(AFiltro.Hoy);
    Tabla := TJSONObject.Create;
    try
      Tabla.AddPair('columnas', TJSONArray.Create.Add('Proveedor')
        .Add('Nombre').Add('Unidades').Add('Ventas régimen')
        .Add('Compras totales').Add('Ventas menos compras')
        .Add('Margen2 (%)').Add('Margen1 (%)'));
      Filas := TJSONArray.Create;
      Tabla.AddPair('filas', Filas);
      while not Q.Eof and (Filas.Count < 50) do
      begin
        Nombre := Trim(Q.Fields[1].AsString);
        if Nombre.StartsWith('Proveedor: ') then
          Delete(Nombre, 1, Length('Proveedor: '));
        Fila := TJSONArray.Create;
        Filas.AddElement(Fila);
        Fila.Add(Trim(Q.Fields[0].AsString)).Add(Nombre);
        for I := 2 to 7 do
          if Q.Fields[I].IsNull then
            Fila.AddElement(TJSONNull.Create)
          else
            Fila.AddElement(TJSONNumber.Create(
              FloatToStr(Q.Fields[I].AsFloat, TFormatSettings.Invariant)));
        Margen := 'sin base de entradas';
        if not Q.Fields[6].IsNull then
          Margen := FormatFloat('0.00', Q.Fields[6].AsFloat) + ' %';
        Result := Result + sLineBreak + Trim(Q.Fields[0].AsString) +
          ' · ' + Nombre + ' · Margen2 ' + Margen + ' · Ventas ' +
          FormatFloat('0.00', Q.Fields[3].AsFloat) + ' · Compras totales ' +
          FormatFloat('0.00', Q.Fields[4].AsFloat) + ' · Resultado ' +
          FormatFloat('0.00', Q.Fields[5].AsFloat);
        if not Q.Fields[7].IsNull then
          Result := Result + ' · Margen1 ' +
            FormatFloat('0.00', Q.Fields[7].AsFloat) + ' %';
        Q.Next;
      end;
      if Filas.Count = 0 then
        Result := Result + sLineBreak + 'Sin movimientos para esa temporada.';
      if not Q.Eof then
        Result := Result + sLineBreak + 'Resultado parcial. Primeros 50.';
      Tabla.AddPair('parcial', TJSONBool.Create(not Q.Eof));
      Tabla.AddPair('celdasRecortadas', TJSONFalse.Create);
      AJson := Tabla.ToJSON;
    finally
      Tabla.Free;
    end;
  finally
    Datos := nil;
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

procedure LeerCatalogoIA(AConexion: TUniConnection; ASql: TConsultaIA);
var
  Q: TUniQuery;
begin
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := AConexion;
    Q.ReadOnly := True;
    if ASql.Usa(fiCatalogo) then
    begin
      Q.SQL.Text := 'SELECT CODIGO_ART_ART, DESCRIPCION_ART, ESACTIVO_ART, ' +
        'CODIGO_FAM_ART FROM fza_articulos';
      Q.Open;
      while not Q.Eof do
      begin
        ASql.Agregar(fiCatalogo, [Trim(Q.Fields[0].AsString),
          Q.Fields[1].AsString, Trim(Q.Fields[2].AsString),
          Trim(Q.Fields[3].AsString)], []);
        Q.Next;
      end;
      Q.Close;
    end;
    if ASql.Usa(fiFamilias) then
    begin
      Q.SQL.Text := 'SELECT CODIGO_FAM_FAM, NOMBRE_FAM_FAM, ' +
        'CODIGO_PADRE_FAM FROM fza_articulos_familias';
      Q.Open;
      while not Q.Eof do
      begin
        ASql.Agregar(fiFamilias, [Trim(Q.Fields[0].AsString),
          Q.Fields[1].AsString, Trim(Q.Fields[2].AsString)], []);
        Q.Next;
      end;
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

// Una fila por día, ubicación, tipo y forma de pago. No se copian
// referencias bancarias, clientes ni observaciones al motor del chat.
function ConsultarCobros(AConexion: TUniConnection; const AEmpresa,
  AAlmacenes, ACaja: string; ADesde, AHasta: TDateTime): TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  try
    Result.Connection := AConexion;
    Result.ReadOnly := True;
    Result.SQL.Text :=
      'SELECT CODIGO_EMP_PAGO empresa, CODIGO_ALM_PAGO almacen, ' +
      'CODIGO_CAJA_PAGO caja, DATE(FECHA_PAGO) fecha, ' +
      'TIPO_OPERACION_PAGO tipo, CODIGO_FP_CFP forma, ' +
      'MAX(DESCRIPCION_FP_PAGO) nombre, COUNT(*) pagos, ' +
      'SUM(IMPORTE_ENTREGADO_PAGO) entregado, ' +
      'SUM(IMPORTE_CAMBIO_PAGO) cambio, ' +
      'SUM(IMPORTE_ENTREGADO_PAGO-IMPORTE_CAMBIO_PAGO) neto ' +
      'FROM vi_caja_pagos WHERE TIPO_OPERACION_PAGO IN (''VE'',''DV'') ' +
      'AND FECHA_PAGO >= :desde AND FECHA_PAGO < :hasta ' +
      'AND FIND_IN_SET(CODIGO_ALM_PAGO, :almacenes) > 0 ';
    if AEmpresa <> '' then
      Result.SQL.Add('AND CODIGO_EMP_PAGO = :empresa');
    if ACaja <> '' then
      Result.SQL.Add('AND CODIGO_CAJA_PAGO = :caja');
    Result.SQL.Add('GROUP BY CODIGO_EMP_PAGO, CODIGO_ALM_PAGO, ' +
      'CODIGO_CAJA_PAGO, DATE(FECHA_PAGO), TIPO_OPERACION_PAGO, ' +
      'CODIGO_FP_CFP ORDER BY forma, fecha, tipo');
    if AEmpresa <> '' then
      Result.ParamByName('empresa').AsString := AEmpresa;
    if ACaja <> '' then
      Result.ParamByName('caja').AsString := ACaja;
    Result.ParamByName('almacenes').AsString := AAlmacenes;
    Result.ParamByName('desde').AsDateTime := ADesde;
    Result.ParamByName('hasta').AsDateTime := AHasta;
    Result.Open;
  except
    Result.Free;
    raise;
  end;
end;

procedure LeerCobrosIA(AConexion: TUniConnection;
  const AFiltro: TFiltroProveedoresIA; const AAlmacenes: string;
  ASql: TConsultaIA);
var
  Q: TUniQuery;
begin
  Q := ConsultarCobros(AConexion, AFiltro.Empresa, AAlmacenes, '',
    EncodeDate(1900, 1, 1), AFiltro.Hoy + 1);
  try
    while not Q.Eof do
    begin
      ASql.Agregar(fiPagosTpv, [Q.Fields[0].AsString,
        Q.Fields[1].AsString, Q.Fields[2].AsString,
        FormatDateTime('yyyy-mm-dd', Q.Fields[3].AsDateTime),
        Q.Fields[4].AsString, Q.Fields[5].AsString, Q.Fields[6].AsString],
        [Q.Fields[7].AsInteger, Q.Fields[8].AsCurrency,
        Q.Fields[9].AsCurrency, Q.Fields[10].AsCurrency]);
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function TotalesTpvIA(const AConexiones: IServicioConexiones;
  const AEmpresa, AAlmacen, ACaja: string; ADesde, AHasta: TDateTime;
  AExcel: Boolean; out AJson: string): string;
var
  Conexion: TUniConnection;
  Q: TUniQuery;
  Libro: TJSONObject;
  Filas, Totales: TJSONArray;
  Alcance, Forma, Nombre: string;
  Entregado, Cambio, Neto, Total: Currency;
  Pagos: Integer;
  Formato: TFormatSettings;
begin
  AJson := '';
  if (AEmpresa = '') or (AAlmacen = '') or (ACaja = '') or
    (Pos(',', AAlmacen) > 0) or (AHasta <= ADesde) then
    raise EArgumentException.Create('Revisa la caja activa y el periodo.');
  Formato := TFormatSettings.Create('es-ES');
  Alcance := Format('Empresa %s · %s · caja %s · %s a %s',
    [AEmpresa, AAlmacen, ACaja, FormatDateTime('dd/mm/yyyy', ADesde),
    FormatDateTime('dd/mm/yyyy', AHasta - 1)]);
  Result := Alcance + sLineBreak;
  Total := 0;
  Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Q := ConsultarCobros(Conexion, AEmpresa, AAlmacen, ACaja,
      ADesde, AHasta);
    try
      Libro := TJSONObject.Create;
      try
        Totales := TJSONArray.Create;
        Libro.AddPair('totales', Totales);
        Filas := TJSONArray.Create;
        Libro.AddPair('dias', Filas);
        if Q.Eof then
          Result := Result + 'Sin cobros de ventas ni devoluciones.'
        else
          Result := Result + 'Cobros netos de ventas y devoluciones TPV';
        while not Q.Eof do
        begin
          Forma := Q.Fields[5].AsString;
          Nombre := Trim(Q.Fields[6].AsString);
          if Nombre = '' then
            Nombre := Forma;
          Entregado := 0;
          Cambio := 0;
          Neto := 0;
          Pagos := 0;
          repeat
            Inc(Pagos, Q.Fields[7].AsInteger);
            Entregado := Entregado + Q.Fields[8].AsCurrency;
            Cambio := Cambio + Q.Fields[9].AsCurrency;
            Neto := Neto + Q.Fields[10].AsCurrency;
            if AExcel and (Filas.Count <= 25000) then
              Filas.Add(TJSONArray.Create
                .Add(FormatDateTime('yyyy-mm-dd', Q.Fields[3].AsDateTime))
                .Add(Q.Fields[4].AsString).Add(Forma).Add(Nombre)
                .Add(Q.Fields[7].AsInteger).Add(Q.Fields[8].AsCurrency)
                .Add(Q.Fields[9].AsCurrency).Add(Q.Fields[10].AsCurrency));
            Q.Next;
          until Q.Eof or (Forma <> Q.Fields[5].AsString);
          Total := Total + Neto;
          Totales.Add(TJSONArray.Create.Add(Forma).Add(Nombre).Add(Pagos)
            .Add(Entregado).Add(Cambio).Add(Neto));
          Result := Result + sLineBreak + Nombre + ' (' + Forma + ') · ' +
            FormatFloat('#,##0.00', Neto, Formato) + ' €';
        end;
        if Totales.Count > 0 then
        begin
          Result := Result + sLineBreak + 'Total de todas las formas · ' +
            FormatFloat('#,##0.00', Total, Formato) + ' €';
          Libro.AddPair('alcance', Alcance);
          if Filas.Count > 25000 then
          begin
            Libro.RemovePair('dias').Free;
            Result := Result + sLineBreak +
              'Excel solo con totales. Más de 25.000 filas diarias.';
          end;
          if not AExcel then
          begin
            Libro.RemovePair('totales').Free;
            Libro.RemovePair('dias').Free;
          end;
          AJson := Libro.ToJSON;
        end;
      finally
        Libro.Free;
      end;
    finally
      Q.Free;
    end;
  finally
    Conexion.Free;
  end;
end;

function ConsultarSqlIA(const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroProveedoresIA; const ASql: string;
  APedidos, AVentas, AFamilias: Boolean; out AJson: string;
  APagos: Boolean): string;
var
  Conexion: TUniConnection;
  Q: TConsultaIA;
  Almacenes, Ambito: string;
begin
  AJson := '';
  Q := TConsultaIA.Create(ASql);
  try
    if Q.Usa(fiPagosTpv) and not APagos then
      raise EArgumentException.Create('Sin permiso para Pagos de caja.');
    if Q.Usa(fiFamilias) and not AFamilias then
      raise EArgumentException.Create('Sin permiso para Familias.');
    if (Q.Usa(fiPedidos) or Q.Usa(fiTiendas)) and not APedidos then
      raise EArgumentException.Create('Sin permiso para Pedidos.');
    if (Q.Usa(fiVentas) or Q.Usa(fiHistorico)) and not AVentas then
      raise EArgumentException.Create('Sin permiso para Movimientos.');
    Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
    try
      Almacenes := AlmacenesPermitidos(Conexion, AFiltro, Ambito);
      if Q.Usa(fiPagosTpv) then
        LeerCobrosIA(Conexion, AFiltro, Almacenes, Q);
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
      if Q.Usa(fiCatalogo) or Q.Usa(fiFamilias) then
        LeerCatalogoIA(Conexion, Q);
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
