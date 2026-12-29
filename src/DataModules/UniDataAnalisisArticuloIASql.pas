unit UniDataAnalisisArticuloIASql;

interface

function SqlPrecioArticuloIA: string;
function SqlStockArticuloIA: string;
// Solo acepta el fragmento generado por el filtro de sesión de ViraCash.
function SqlVentasArticuloIA(const AFiltro: string): string;
function SqlCatalogoIA(const AFiltro: string): string;

implementation

uses
  UniDataTarifasPrecioSql, UniDataRectificativasSql;

function SqlPrecioArticuloIA: string;
begin
  Result :=
    'SELECT T.ESIMP_INCL_TAR, CASE WHEN ' +
    '(T.FECHA_DESDE_DTO_TAR IS NULL OR T.FECHA_DESDE_DTO_TAR <= :HOY) ' +
    'AND (T.FECHA_HASTA_DTO_TAR IS NULL OR ' +
    'T.FECHA_HASTA_DTO_TAR >= :HOY) THEN P.PRECIO_FINAL_ARTTAR ' +
    'ELSE P.PRECIO_SALIDA_ARTTAR END AS PRECIO ' +
    'FROM fza_articulos_tarifas P JOIN fza_tarifas T ' +
    'ON T.CODIGO_TAR_ARTTAR = P.CODIGO_TAR_ARTTAR ' +
    'WHERE P.CODIGO_UNICO_ARTTAR = (' +
    SqlSeleccionPrecioTarifa(':ART', ':SKU', ':TARIFA', ':HOY') + ')';
end;

function SqlStockArticuloIA: string;
begin
  Result :=
    'SELECT COALESCE(SUM(S.CANTIDAD_STK), 0) AS STOCK ' +
    'FROM fza_articulos_stockactual S JOIN fza_almacenes A ' +
    'ON A.CODIGO_ALM_ALM = S.CODIGO_ALM_STK ' +
    'WHERE S.CODIGO_UNIDAD_STK = :SKU AND A.CODIGO_EMP_ALM = :EMP ' +
    'AND (:ALM = '''' OR S.CODIGO_ALM_STK = :ALM)';
end;

function FiltrosVentas(const AFiltro: string): string;
begin
  Result :=
    'AND F.FECHA_FAC < :HOY AND (:ALM = '''' OR COALESCE(' +
    'NULLIF(L.CODIGO_ALM_FACLIN, ''''), F.CODIGO_ALM_FAC) = :ALM) ' +
    'AND COALESCE(F.FASE_FAC, '''') NOT IN (''BORRADOR'', ' +
    '''ERROR_BORRADOR'', ''CANCELADA'', ''SIN_VERIF_ANULADA'', ' +
    '''VERIFACTU_ANULADA'', ''NOVERIFACTU_ANULADA'') ' +
    'AND NOT EXISTS (SELECT 1 FROM fza_empresas E ' +
    'WHERE E.CODIGO_CLI_TRASPASOS_EMP = F.CODIGO_CLI_FAC ' +
    'AND E.CODIGO_EMP_EMP <> F.CODIGO_EMP_FAC) ' +
    AFiltro +
    SQLExcluirVentaRetirada('F.CODIGO_EMP_FAC', 'F.SERIE_FAC',
      'F.NUMERO_FAC') +
    SQLExcluirTicketSustituido('F.CODIGO_EMP_FAC', 'F.SERIE_FAC',
      'F.NUMERO_FAC');
end;

function SqlVentasArticuloIA(const AFiltro: string): string;
begin
  Result :=
    'SELECT SUM(IF(F.FECHA_FAC >= :CORTE, L.CANTIDAD_FACLIN, 0)) N, ' +
    'SUM(IF(F.FECHA_FAC < :CORTE, L.CANTIDAD_FACLIN, 0)) P ' +
    'FROM fza_facturas F JOIN fza_facturas_lineas L ' +
    'ON L.SERIE_FAC_FACLIN = F.SERIE_FAC ' +
    'AND L.NUMERO_FAC_FACLIN = F.NUMERO_FAC ' +
    'WHERE F.CODIGO_EMP_FAC = :EMP AND L.CODIGO_ART_FACLIN = :ART ' +
    'AND COALESCE(NULLIF(L.CODIGO_UNIDAD_FACLIN, ''''), ' +
    'L.CODIGO_ART_FACLIN) = :SKU AND F.FECHA_FAC >= :INICIO ' +
    FiltrosVentas(AFiltro);
end;

function SqlCatalogoIA(const AFiltro: string): string;
begin
  // Cada subconsulta devuelve como máximo una fila por artículo.
  // Evita multiplicar existencias por líneas de venta o por almacén.
  Result :=
    'SELECT A.CODIGO_ART_ART AS ARTICULO, A.DESCRIPCION_ART AS NOMBRE, ' +
    'A.TIPO_CANTIDAD_ART AS UNIDAD, A.INSTANTE_ALTA AS ALTA, X.STOCK, ' +
    'COALESCE(V.VENDIDO, 0) AS VENDIDO, ' +
    'COALESCE(V.ANTERIOR, 0) AS ANTERIOR, ' +
    'COALESCE(V.DEVUELTO, 0) AS DEVUELTO ' +
    'FROM fza_articulos A JOIN (' +
    'SELECT COALESCE(K.CODIGO_ART_SKU, S.CODIGO_UNIDAD_STK) AS ART, ' +
    'SUM(S.CANTIDAD_STK) AS STOCK FROM fza_articulos_stockactual S ' +
    'JOIN fza_almacenes M ON M.CODIGO_ALM_ALM = S.CODIGO_ALM_STK ' +
    'LEFT JOIN fza_articulos_skus K ' +
    'ON K.CODIGO_UNIDAD_SKU = S.CODIGO_UNIDAD_STK ' +
    'WHERE M.CODIGO_EMP_ALM = :EMP ' +
    'AND (:ALM = '''' OR S.CODIGO_ALM_STK = :ALM) ' +
    'AND (K.CODIGO_UNIDAD_SKU IS NULL OR K.ESACTIVO_SKU = ''S'') ' +
    'GROUP BY COALESCE(K.CODIGO_ART_SKU, S.CODIGO_UNIDAD_STK) ' +
    'HAVING SUM(S.CANTIDAD_STK) >= :MINIMO) X ' +
    'ON X.ART = A.CODIGO_ART_ART LEFT JOIN (' +
    'SELECT L.CODIGO_ART_FACLIN AS ART, ' +
    'SUM(CASE WHEN F.FECHA_FAC >= :CORTE AND L.CANTIDAD_FACLIN > 0 ' +
    'THEN L.CANTIDAD_FACLIN ELSE 0 END) AS VENDIDO, ' +
    'SUM(CASE WHEN F.FECHA_FAC < :CORTE AND L.CANTIDAD_FACLIN > 0 ' +
    'THEN L.CANTIDAD_FACLIN ELSE 0 END) AS ANTERIOR, ' +
    'SUM(CASE WHEN F.FECHA_FAC >= :CORTE AND L.CANTIDAD_FACLIN < 0 ' +
    'THEN -L.CANTIDAD_FACLIN ELSE 0 END) AS DEVUELTO ' +
    'FROM fza_facturas F JOIN fza_facturas_lineas L ' +
    'ON L.SERIE_FAC_FACLIN = F.SERIE_FAC ' +
    'AND L.NUMERO_FAC_FACLIN = F.NUMERO_FAC ' +
    'WHERE F.CODIGO_EMP_FAC = :EMP AND F.FECHA_FAC >= :INICIO ' +
    FiltrosVentas(AFiltro) +
    ' GROUP BY L.CODIGO_ART_FACLIN) V ON V.ART = A.CODIGO_ART_ART ' +
    'WHERE A.ESACTIVO_ART = ''S'' AND COALESCE(A.TIPO_ART, '''') ' +
    'IN ('''', ''ESTANDAR'') AND COALESCE(A.ESACTIVO_FIJO_ART, ''N'') ' +
    '<> ''S'' AND COALESCE(V.VENDIDO, 0) <= :MAXIMO ' +
    'ORDER BY X.STOCK DESC, VENDIDO ASC, A.CODIGO_ART_ART';
end;

end.
