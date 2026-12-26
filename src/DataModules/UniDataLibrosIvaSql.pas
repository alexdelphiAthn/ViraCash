{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataLibrosIvaSql                                           }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       06/10/2026                                                    }
{                                                                              }
{  Descripción:                                                                }
{    Consultas del listado «Libros de IVA» (FZ-ISSUE-262). Una fila por        }
{    factura y tramo de IVA (N, R, S, E) con base, cuota y recargo             }
{    redondeados a céntimos:                                                   }
{    - Repercutido: fza_facturas (normales, simplificadas y rectificativas)   }
{      sin borradores, canceladas, anuladas ni facturas sustituidas.          }
{      Las ventas sin fase solo entran con pSINFASE = 'S' (SIF sin activar).  }
{    - Soportado: compras grabadas y compensaciones REAGP satisfechas.        }
{    Parámetros: pDESDE, pHASTA, pEMP (CSV de empresas), pLIB (CSV de         }
{    libros REP/SOP) y pSINFASE (S/N); los CSV vacíos no filtran.             }
{******************************************************************************}
unit UniDataLibrosIvaSql;

interface

function SqlEmpresasLibrosIva: string;
function SqlDetalleLibrosIva(ASoloExpedidas: Boolean = False): string;
function SqlResumenLibrosIva(AgruparTipo: Boolean = False): string;
// FZ-ISSUE-372: cuadro de liquidación por empresa.
function SqlLiquidacionLibrosIva(AConLosDosLibros: Boolean): string;
// FZ-ISSUE-632: facturas del libro soportado sin n.º de fra. proveedor.
function SqlSoportadoSinNumeroProveedorLibrosIva: string;
// FZ-ISSUE-2244: facturas del libro soportado sin NIF del proveedor.
function SqlSoportadoSinNifProveedorLibrosIva: string;
// FZ-ISSUE-733: facturas del libro soportado aún ABIERTAS.
function SqlSoportadoAbiertasLibrosIva: string;
// FZ-ISSUE-2283: tickets fuera del libro porque una factura los sustituye.
function SqlTicketsSustituidosLibrosIva(ASoloExpedidas: Boolean): string;

implementation

uses
  System.StrUtils, UniDataRectificativasSql;

const
  CTramos =
    ' CROSS JOIN (SELECT 1 AS ORD, ''N'' AS TIPO ' +
    '   UNION ALL SELECT 2, ''R'' ' +
    '   UNION ALL SELECT 3, ''S'' ' +
    '   UNION ALL SELECT 4, ''E'') T ';

// Columna del tramo T.ORD: <Alias>.<Prefijo>{N|R|S|E}<Sufijo>.
function Tramo(const AAlias, APrefijo, ASufijo: string): string;
begin
  Result :=
    'CASE T.ORD ' +
    'WHEN 1 THEN ' + AAlias + '.' + APrefijo + 'N' + ASufijo + ' ' +
    'WHEN 2 THEN ' + AAlias + '.' + APrefijo + 'R' + ASufijo + ' ' +
    'WHEN 3 THEN ' + AAlias + '.' + APrefijo + 'S' + ASufijo + ' ' +
    'ELSE ' + AAlias + '.' + APrefijo + 'E' + ASufijo + ' END';
end;

function Importe(const AAlias, APrefijo, ASufijo: string): string;
begin
  Result := 'ROUND(COALESCE(' + Tramo(AAlias, APrefijo, ASufijo) +
    ', 0), 2)';
end;

// Ningún tramo del documento tiene base, IVA ni recargo.
function SinImportes(const AAlias, ASufijo: string): string;
const
  IMPORTES: array[0..2] of string =
    ('TOTAL_BASEI_IVA', 'TOTAL_IVA', 'TOTAL_RE');
  TIPOS: array[0..3] of string = ('N', 'R', 'S', 'E');
var
  sImporte, sTipo: string;
begin
  Result := '';
  for sImporte in IMPORTES do
    for sTipo in TIPOS do
      Result := Result + IfThen(Result = '', '', ' AND ') +
        'ROUND(COALESCE(' + AAlias + '.' + sImporte + sTipo + ASufijo +
        ', 0), 2) = 0';
end;

// Facturas emitidas del periodo, antes de quitar los tickets sustituidos.
function FiltroEmitidas: string;
begin
  Result :=
    'WHERE F.FECHA_FAC >= :pDESDE ' +
    '  AND F.FECHA_FAC <= :pHASTA ' +
    '  AND (:pEMP = '''' OR FIND_IN_SET(F.CODIGO_EMP_FAC, :pEMP)) ' +
    '  AND (:pLIB = '''' OR FIND_IN_SET(''REP'', :pLIB)) ' +
    '  AND (:pALM = '''' OR FIND_IN_SET(F.CODIGO_ALM_FAC, :pALM)) ' +
    '  AND COALESCE(F.FASE_FAC, '''') NOT IN ' +
    '    (''BORRADOR'', ''ERROR_BORRADOR'', ''CANCELADA'') ' +
    // Sin fase: histórico emitido sin SIF o borrador pendiente con él.
    '  AND (COALESCE(F.FASE_FAC, '''') <> '''' OR :pSINFASE = ''S'') ' +
    SQLExcluirVentaRetirada('F.CODIGO_EMP_FAC', 'F.SERIE_FAC',
      'F.NUMERO_FAC');
end;

function SqlRepercutido: string;
begin
  Result :=
    'SELECT F.CODIGO_EMP_FAC AS EMPRESA, ' +
    '  COALESCE(E.RAZON_SOCIAL_EMP, F.RAZON_SOCIAL_EMPRESA_FAC, '''') ' +
    '    AS RAZON_SOCIAL_EMPRESA, ' +
    '  ''REP'' AS LIBRO, ' +
    '  F.FECHA_FAC AS FECHA, ' +
    '  F.SERIE_FAC AS SERIE, ' +
    '  F.NUMERO_FAC AS NUMERO, ' +
    '  F.TIPO_FAC AS TIPO_DOC, ' +
    '  COALESCE(F.NIF_CLIENTE_FAC, '''') AS NIF, ' +
    '  COALESCE(F.RAZON_SOCIAL_CLIENTE_FAC, '''') AS NOMBRE, ' +
    '  '''' AS DOC_EXTERNO, ' +
    '  T.ORD AS ORDEN_TIPO, ' +
    '  T.TIPO AS TIPO_IVA, ' +
    '  ' + Tramo('F', 'PORCENTAJE_IVA', '_FAC') + ' AS PORC_IVA, ' +
    '  ' + Importe('F', 'TOTAL_BASEI_IVA', '_FAC') + ' AS BASE, ' +
    '  ' + Importe('F', 'TOTAL_IVA', '_FAC') + ' AS CUOTA_IVA, ' +
    '  ' + Tramo('F', 'PORCENTAJE_RE', '_FAC') + ' AS PORC_RE, ' +
    '  ' + Importe('F', 'TOTAL_RE', '_FAC') + ' AS CUOTA_RE, ' +
    '  0 AS PROPORCION_INVERSION, ' +
    // FZ-ISSUE-2119: una factura de importe cero (un cambio de talla) se
    // anota con una línea a cero para no dejar huecos en la numeración.
    '  (T.ORD = 1 AND ' + SinImportes('F', '_FAC') + ') AS ESCERO ' +
    'FROM fza_facturas F ' +
    CTramos +
    'LEFT JOIN fza_empresas E ON E.CODIGO_EMP_EMP = F.CODIGO_EMP_FAC ' +
    FiltroEmitidas +
    // FZ-ISSUE-388: el ticket convertido en factura normal no se anota
    // además de la factura que lo sustituye.
    SQLExcluirTicketSustituido('F.CODIGO_EMP_FAC', 'F.SERIE_FAC',
      'F.NUMERO_FAC');
end;

function ProporcionInversion: string;
begin
  // Las bases de un tramo comparten el descuento comercial de cabecera.
  Result := 'COALESCE((SELECT ' +
    ' SUM(IF(A.ESACTIVO_FIJO_ART = ''S'', ' +
    '        ROUND(L.TOTAL_FACCLIN, 2), 0)) / ' +
    ' NULLIF(SUM(ROUND(L.TOTAL_FACCLIN, 2)), 0) ' +
    ' FROM fza_facturas_compra_lineas L ' +
    ' LEFT JOIN fza_articulos A ON A.CODIGO_ART_ART = L.CODIGO_ART_FACCLIN ' +
    ' WHERE L.SERIE_FACC_FACCLIN = C.SERIE_FACC ' +
    '   AND L.NUMERO_FACC_FACCLIN = C.NUMERO_FACC ' +
    '   AND CASE ' +
    '     WHEN C.ESIVA_EXENTO_INTRACOMUNITARIO_FACC = ''S'' THEN ''E'' ' +
    '     WHEN L.TIPO_IVA_ARTICULO_FACCLIN IN (''N'',''R'',''S'',''E'') ' +
    '       THEN L.TIPO_IVA_ARTICULO_FACCLIN ' +
    '     WHEN COALESCE(L.PORCENTAJE_IVA_FACCLIN, 0) <= 0 THEN ''E'' ' +
    '     WHEN L.PORCENTAJE_IVA_FACCLIN < 6 THEN ''S'' ' +
    '     WHEN L.PORCENTAJE_IVA_FACCLIN < 13 THEN ''R'' ' +
    '     ELSE ''N'' END = T.TIPO), 0)';
end;

function SqlSoportado(AIncluirInversion: Boolean): string;
var
  Inversion: string;
begin
  Inversion := '0';
  if AIncluirInversion then
    Inversion := ProporcionInversion;
  Result :=
    'SELECT C.CODIGO_EMP_FACC, ' +
    '  COALESCE(E.RAZON_SOCIAL_EMP, ''''), ' +
    '  ''SOP'', ' +
    '  C.FECHA_FACC, ' +
    '  C.SERIE_FACC, ' +
    '  C.NUMERO_FACC, ' +
    // FZ-ISSUE-1124: el abono de proveedor se anota como rectificativa,
    // igual que en el libro repercutido.
    '  IF(COALESCE(C.TIPO_FACC, ''NORMAL'') = ''RECTIFICATIVA'', ' +
    '    ''RECTIFICATIVA'', ''COMPRA''), ' +
    '  COALESCE(C.NIF_PRV_FACC, ''''), ' +
    '  COALESCE(C.RAZON_SOCIAL_PRV_FACC, ''''), ' +
    // N.º de factura del proveedor: documento externo o, vacío, la
    // referencia que se teclea en la pantalla (FZ-ISSUE-389).
    '  COALESCE(NULLIF(TRIM(C.DOC_EXTERNO_FACC), ''''), ' +
    '    TRIM(C.REF_PROVEEDOR_FACC), ''''), ' +
    '  T.ORD, ' +
    '  T.TIPO, ' +
    '  ' + Tramo('C', 'PORCENTAJE_IVA', '_FACC') + ', ' +
    '  ' + Importe('C', 'TOTAL_BASEI_IVA', '_FACC') + ', ' +
    '  ' + Importe('C', 'TOTAL_IVA', '_FACC') + ', ' +
    '  ' + Tramo('C', 'PORCENTAJE_RE', '_FACC') + ', ' +
    '  ' + Importe('C', 'TOTAL_RE', '_FACC') + ', ' +
    '  ' + Inversion + ', 0 ' +
    'FROM fza_facturas_compra C ' +
    CTramos +
    'LEFT JOIN fza_empresas E ON E.CODIGO_EMP_EMP = C.CODIGO_EMP_FACC ' +
    'WHERE C.FECHA_FACC >= :pDESDE ' +
    '  AND C.FECHA_FACC <= :pHASTA ' +
    '  AND (:pEMP = '''' OR FIND_IN_SET(C.CODIGO_EMP_FACC, :pEMP)) ' +
    '  AND (:pLIB = '''' OR FIND_IN_SET(''SOP'', :pLIB)) ' +
    '  AND COALESCE(C.ESTADO_FACC, '''') <> ''CANCELADA'' ' +
    '  AND COALESCE(C.MODALIDAD_FACC, '''') <> ''REAGP'' ';
end;

function SqlSoportadoReagp: string;
const
  PagosRecibo =
    'SELECT SERIE_FACC_EFECPAG AS SERIE, NUMERO_FACC_EFECPAG AS NUMERO, ' +
    'FECHA_EFECPAG AS FECHA, IMPORTE_EFECPAG AS IMPORTE ' +
    'FROM fza_efectos_compra_pagos WHERE FECHA_EFECPAG <= :pHASTA ' +
    'AND COALESCE(IMPORTE_EFECPAG, 0) <> 0 ' +
    'UNION ALL ' +
    // Pagos de efectos anteriores a la tabla de movimientos de pago.
    'SELECT E.SERIE_FACC_EFEC, E.NUMERO_FACC_EFEC, E.FECHA_PAGO_EFEC, ' +
    'E.IMPORTE_PAGADO_EFEC FROM fza_efectos_compra E ' +
    'WHERE E.FECHA_PAGO_EFEC <= :pHASTA AND E.IMPORTE_PAGADO_EFEC > 0 ' +
    'AND COALESCE(E.ESTADO_EFEC, '''') NOT IN (''ANULADO'', ''DEVUELTO'') ' +
    'AND NOT EXISTS (SELECT 1 FROM fza_efectos_compra_pagos P ' +
    'WHERE P.SERIE_FACC_EFECPAG = E.SERIE_FACC_EFEC ' +
    'AND P.NUMERO_FACC_EFECPAG = E.NUMERO_FACC_EFEC ' +
    'AND P.NUMERO_EFEC_EFECPAG = E.NUMERO_EFEC)';
  ProporcionPagada =
    'LEAST(GREATEST(A.ACUMULADO, 0), C.TOTAL_LIQUIDO_FACC) / ' +
    'NULLIF(C.TOTAL_LIQUIDO_FACC, 0)';
  ProporcionAnterior =
    'LEAST(GREATEST(A.ACUMULADO - A.IMPORTE, 0), C.TOTAL_LIQUIDO_FACC) / ' +
    'NULLIF(C.TOTAL_LIQUIDO_FACC, 0)';
begin
  // Calcular la diferencia acumulada para que los pagos parciales
  // cuadren al céntimo incluso cuando caen en períodos distintos.
  Result :=
    'SELECT C.CODIGO_EMP_FACC, COALESCE(E.RAZON_SOCIAL_EMP, ''''), ' +
    '  ''SOP'', A.FECHA, C.SERIE_FACC, C.NUMERO_FACC, ''REAGP'', ' +
    '  COALESCE(C.NIF_PRV_FACC, ''''), COALESCE(C.RAZON_SOCIAL_PRV_FACC, ''''), ' +
    '  CONCAT(C.SERIE_FACC, ''/'', C.NUMERO_FACC), 5, ''REAGP'', ' +
    '  C.PORCENTAJE_COMPENSACION_FACC, ' +
    '  ROUND(C.TOTAL_BASES_FACC * (' + ProporcionPagada + '), 2) - ' +
    '  ROUND(C.TOTAL_BASES_FACC * (' + ProporcionAnterior + '), 2), ' +
    '  ROUND(C.TOTAL_COMPENSACION_FACC * (' + ProporcionPagada + '), 2) - ' +
    '  ROUND(C.TOTAL_COMPENSACION_FACC * (' + ProporcionAnterior + '), 2), ' +
    '  0, 0, 0, 0 FROM fza_facturas_compra C ' +
    'JOIN (SELECT D.SERIE, D.NUMERO, D.FECHA, D.IMPORTE, ' +
    '  SUM(D.IMPORTE) OVER (PARTITION BY D.SERIE, D.NUMERO ORDER BY D.FECHA ' +
    '  ROWS UNBOUNDED PRECEDING) AS ACUMULADO ' +
    '  FROM (SELECT P.SERIE, P.NUMERO, P.FECHA, SUM(P.IMPORTE) AS IMPORTE ' +
    '    FROM (' + PagosRecibo + ') P GROUP BY P.SERIE, P.NUMERO, P.FECHA) D ' +
    ') A ON A.SERIE = C.SERIE_FACC AND A.NUMERO = C.NUMERO_FACC ' +
    'LEFT JOIN fza_empresas E ON E.CODIGO_EMP_EMP = C.CODIGO_EMP_FACC ' +
    'WHERE A.FECHA >= :pDESDE AND A.FECHA <= :pHASTA ' +
    '  AND (:pEMP = '''' OR FIND_IN_SET(C.CODIGO_EMP_FACC, :pEMP)) ' +
    '  AND (:pLIB = '''' OR FIND_IN_SET(''SOP'', :pLIB)) ' +
    '  AND C.MODALIDAD_FACC = ''REAGP'' AND C.ESTADO_FACC = ''CERRADA'' ' +
    '  AND C.TOTAL_COMPENSACION_FACC > 0 AND C.TOTAL_LIQUIDO_FACC > 0 ';
end;

// Filas con importe de ambos libros; el porcentaje de recargo solo se
// muestra si el tramo lleva recargo.
function SqlTramos(AIncluirInversion: Boolean = False;
  ASoloExpedidas: Boolean = False): string;
var
  sLibros: string;
begin
  sLibros := SqlRepercutido;
  if ASoloExpedidas then
    sLibros := sLibros +
      ' AND (:pSERIE = '''' OR F.SERIE_FAC = :pSERIE) '
  else
    sLibros := sLibros + ' UNION ALL ' + SqlSoportado(AIncluirInversion) +
      ' UNION ALL ' + SqlSoportadoReagp;
  Result :=
    'SELECT D.EMPRESA, D.RAZON_SOCIAL_EMPRESA, D.LIBRO, D.FECHA, ' +
    '  D.SERIE, D.NUMERO, D.TIPO_DOC, D.NIF, D.NOMBRE, D.DOC_EXTERNO, ' +
    '  D.ORDEN_TIPO, D.TIPO_IVA, D.PORC_IVA, D.BASE, D.CUOTA_IVA, ' +
    '  IF(D.CUOTA_RE = 0, 0, D.PORC_RE) AS PORC_RE, D.CUOTA_RE, ' +
    '  D.PROPORCION_INVERSION ' +
    'FROM (' + sLibros + ') D ' +
    'WHERE D.BASE <> 0 OR D.CUOTA_IVA <> 0 OR D.CUOTA_RE <> 0 ' +
    '  OR D.ESCERO = 1';
end;

function SqlEmpresasLibrosIva: string;
begin
  Result :=
    'SELECT CODIGO_EMP_EMP, RAZON_SOCIAL_EMP ' +
    'FROM fza_empresas ' +
    'ORDER BY IF(ESACTIVO_EMP = ''S'', 0, 1), ORDEN_EMP, CODIGO_EMP_EMP';
end;

// El tipo sale en el idioma del programa, también en los formatos de
// impresión guardados: FastReport lee el valor del campo tal cual.
function SqlTipoDocumento: string;
begin
  Result :=
    'CASE L.TIPO_DOC ' +
    '  WHEN ''NORMAL'' THEN :pTIPO_NORMAL ' +
    '  WHEN ''SIMPLIFICADA'' THEN :pTIPO_SIMPLIFICADA ' +
    '  WHEN ''RECTIFICATIVA'' THEN :pTIPO_RECTIFICATIVA ' +
    '  WHEN ''COMPRA'' THEN :pTIPO_COMPRA ' +
    '  ELSE L.TIPO_DOC END AS TIPO_DOC';
end;

function SqlDetalleLibrosIva(ASoloExpedidas: Boolean): string;
var
  sDocumento, sFactura: string;
begin
  sDocumento := 'L.DOC_EXTERNO, ';
  sFactura := '';
  if ASoloExpedidas then
  begin
    // La subconsulta conserva una sola fila por tramo de IVA.
    sDocumento :=
      '(SELECT GROUP_CONCAT(CONCAT(R.SERIE_FAC_ORIGEN_FACREL, ''/'', ' +
      '  R.NUMERO_FAC_ORIGEN_FACREL) ORDER BY R.SERIE_FAC_ORIGEN_FACREL, ' +
      '  R.NUMERO_FAC_ORIGEN_FACREL SEPARATOR '', '') ' +
      ' FROM fza_facturas_relaciones R ' +
      ' WHERE R.SERIE_FAC_FACREL = L.SERIE ' +
      ' AND R.NUMERO_FAC_FACREL = L.NUMERO ' +
      ' AND R.TIPO_RELACION_FACREL = ''RECTIFICA'') AS DOC_EXTERNO, ' +
      'ROUND(F.TOTAL_LIQUIDO_FAC, 2) AS LIQUIDO, ' +
      'ROUND(SUM(L.BASE + L.CUOTA_IVA + L.CUOTA_RE) OVER ' +
      '(PARTITION BY L.EMPRESA, L.SERIE, L.NUMERO) ' +
      '- COALESCE(F.TOTAL_RETENCION_FAC, 0), 2) AS LIQUIDO_LIBRO, ';
    sFactura := ' JOIN fza_facturas F ON F.SERIE_FAC = L.SERIE ' +
      ' AND F.NUMERO_FAC = L.NUMERO AND F.CODIGO_EMP_FAC = L.EMPRESA ';
  end;
  Result :=
    'SELECT L.EMPRESA, L.RAZON_SOCIAL_EMPRESA, L.LIBRO, L.FECHA, ' +
    '  CONCAT(L.SERIE, ''/'', L.NUMERO) AS DOCUMENTO, ' +
    SqlTipoDocumento + ', ' +
    '  L.NIF, L.NOMBRE, ' + sDocumento + 'L.TIPO_IVA, L.PORC_IVA, ' +
    '  L.BASE, L.CUOTA_IVA, L.PORC_RE, L.CUOTA_RE, ' +
    '  L.BASE + L.CUOTA_IVA + L.CUOTA_RE AS TOTAL, ' +
    '  ROUND(L.BASE * L.PROPORCION_INVERSION, 2) AS BASE_INVERSION, ' +
    '  ROUND(L.CUOTA_IVA * L.PROPORCION_INVERSION, 2) AS IVA_INVERSION ' +
    'FROM (' + SqlTramos(True, ASoloExpedidas) + ') L ' + sFactura +
    'ORDER BY L.EMPRESA, L.LIBRO, L.FECHA, L.SERIE, L.NUMERO, ' +
    '  L.ORDEN_TIPO';
end;

function SqlResumenLibrosIva(AgruparTipo: Boolean): string;
var
  sTipo, sTipoVisible: string;
begin
  sTipo := '';
  sTipoVisible := '';
  if AgruparTipo then
  begin
    sTipo := ', L.TIPO_DOC';
    sTipoVisible := ', ' + SqlTipoDocumento;
  end;
  Result :=
    'SELECT L.EMPRESA, L.LIBRO, L.PORC_IVA, L.PORC_RE' + sTipoVisible +
    ', ' +
    '  (L.TIPO_IVA = ''REAGP'') AS ESREAGP, ' +
    '  COUNT(DISTINCT CONCAT(L.SERIE, ''/'', L.NUMERO)) AS DOCUMENTOS, ' +
    '  SUM(L.BASE) AS BASE, SUM(L.CUOTA_IVA) AS CUOTA_IVA, ' +
    '  SUM(L.CUOTA_RE) AS CUOTA_RE, ' +
    '  SUM(L.BASE + L.CUOTA_IVA + L.CUOTA_RE) AS TOTAL ' +
    'FROM (' + SqlTramos(False, AgruparTipo) + ') L ' +
    'GROUP BY L.EMPRESA, L.LIBRO, L.PORC_IVA, L.PORC_RE, ESREAGP' +
    sTipo + ' ' +
    'ORDER BY L.EMPRESA, L.LIBRO' + sTipo +
    ', L.PORC_IVA DESC, L.PORC_RE DESC';
end;

// FZ-ISSUE-372: una fila por empresa con el IVA y el recargo repercutidos
// y soportados del periodo. Resultado = repercutido (IVA + recargo) menos
// el IVA soportado deducible. La empresa acogida al recargo de
// equivalencia (ESIVA_RECARGO_COMPRAS_EMP) no liquida: su IVA y recargo
// soportados no son deducibles y el resultado queda a 0.
function SqlLiquidacionLibrosIva(AConLosDosLibros: Boolean): string;
const
  CEnRecargo =
    'COALESCE(MAX(ER.ESIVA_RECARGO_COMPRAS_EMP), ''N'') = ''S''';
  CIvaRepercutido = 'SUM(IF(L.LIBRO = ''REP'', L.CUOTA_IVA, 0))';
  CReRepercutido = 'SUM(IF(L.LIBRO = ''REP'', L.CUOTA_RE, 0))';
  CIvaSoportado = 'SUM(IF(L.LIBRO = ''SOP'', L.CUOTA_IVA, 0))';
begin
  Result :=
    'SELECT L.EMPRESA, MAX(L.RAZON_SOCIAL_EMPRESA) ' +
    '    AS RAZON_SOCIAL_EMPRESA, ' +
    '  IF(' + CEnRecargo + ', ''S'', ''N'') AS ESRECARGO, ' +
    '  ' + CIvaRepercutido + ' AS IVA_REPERCUTIDO, ' +
    '  ' + CReRepercutido + ' AS RE_REPERCUTIDO, ' +
    '  ' + CIvaSoportado + ' AS IVA_SOPORTADO, ' +
    '  SUM(IF(L.LIBRO = ''SOP'', L.CUOTA_RE, 0)) AS RE_SOPORTADO, ' +
    '  IF(' + CEnRecargo + ', 0, ' + CIvaSoportado + ') ' +
    '    AS IVA_DEDUCIBLE, ' +
    '  IF(' + CEnRecargo + ', 0, ' + CIvaRepercutido + ' + ' +
    CReRepercutido + ' - ' + CIvaSoportado + ') AS RESULTADO ' +
    'FROM (' + SqlTramos + ') L ' +
    'LEFT JOIN fza_empresas ER ON ER.CODIGO_EMP_EMP = L.EMPRESA ' +
    IfThen(AConLosDosLibros, '', 'WHERE 1 = 0 ') +
    'GROUP BY L.EMPRESA ' +
    'ORDER BY L.EMPRESA';
end;

// Una fila por factura del libro soportado (mismas filas que el detalle)
// con el dato indicado vacío.
function SqlSoportadoSinDato(const ACampo: string): string;
begin
  Result :=
    'SELECT L.EMPRESA, L.SERIE, L.NUMERO, ' +
    '  MAX(L.FECHA) AS FECHA, MAX(L.NOMBRE) AS NOMBRE ' +
    'FROM (' + SqlTramos + ') L ' +
    'WHERE L.LIBRO = ''SOP'' ' +
    '  AND TRIM(L.' + ACampo + ') = '''' ' +
    'GROUP BY L.EMPRESA, L.SERIE, L.NUMERO ' +
    'ORDER BY L.EMPRESA, MAX(L.FECHA), L.SERIE, L.NUMERO';
end;

// FZ-ISSUE-632: la columna «N.º fra. proveedor» saldría vacía.
function SqlSoportadoSinNumeroProveedorLibrosIva: string;
begin
  Result := SqlSoportadoSinDato('DOC_EXTERNO');
end;

function SqlSoportadoSinNifProveedorLibrosIva: string;
begin
  Result := SqlSoportadoSinDato('NIF');
end;

// FZ-ISSUE-733: facturas del libro soportado que siguen ABIERTAS.
function SqlSoportadoAbiertasLibrosIva: string;
begin
  Result :=
    'SELECT L.EMPRESA, L.SERIE, L.NUMERO, ' +
    '  MAX(L.FECHA) AS FECHA, MAX(L.NOMBRE) AS NOMBRE ' +
    'FROM (' + SqlTramos + ') L ' +
    'JOIN fza_facturas_compra C ' +
    '  ON C.SERIE_FACC = L.SERIE AND C.NUMERO_FACC = L.NUMERO ' +
    'WHERE L.LIBRO = ''SOP'' ' +
    '  AND COALESCE(C.ESTADO_FACC, '''') = ''ABIERTA'' ' +
    'GROUP BY L.EMPRESA, L.SERIE, L.NUMERO ' +
    'ORDER BY L.EMPRESA, MAX(L.FECHA), L.SERIE, L.NUMERO';
end;

// Los que quita SQLExcluirTicketSustituido, con su factura.
function SqlTicketsSustituidosLibrosIva(ASoloExpedidas: Boolean): string;
begin
  Result :=
    'SELECT F.CODIGO_EMP_FAC AS EMPRESA, F.FECHA_FAC AS FECHA, ' +
    '  CONCAT(F.SERIE_FAC, ''/'', F.NUMERO_FAC) AS TICKET, ' +
    '  CONCAT(N.SERIE_FAC, ''/'', N.NUMERO_FAC) AS FACTURA ' +
    'FROM fza_facturas F ' +
    'JOIN fza_facturas_relaciones R ' +
    '  ON R.SERIE_FAC_ORIGEN_FACREL = F.SERIE_FAC ' +
    ' AND R.NUMERO_FAC_ORIGEN_FACREL = F.NUMERO_FAC ' +
    ' AND R.TIPO_RELACION_FACREL = ''SUSTITUYE'' ' +
    'JOIN fza_facturas N ON N.SERIE_FAC = R.SERIE_FAC_FACREL ' +
    ' AND N.NUMERO_FAC = R.NUMERO_FAC_FACREL ' +
    ' AND N.CODIGO_EMP_FAC = F.CODIGO_EMP_FAC ' +
    ' AND COALESCE(N.FASE_FAC, '''') NOT IN (''BORRADOR'', ' +
    '   ''ERROR_BORRADOR'', ''CANCELADA'', ''SIN_VERIF_ANULADA'', ' +
    '   ''VERIFACTU_ANULADA'', ''NOVERIFACTU_ANULADA'') ' +
    FiltroEmitidas;
  if ASoloExpedidas then
    Result := Result + ' AND (:pSERIE = '''' OR F.SERIE_FAC = :pSERIE) ';
  Result := Result +
    'ORDER BY F.CODIGO_EMP_FAC, F.SERIE_FAC, F.NUMERO_FAC';
end;

end.
