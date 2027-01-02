{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataTicketsCajaRepositorio                                 }
{    Tipo:       Repositorio                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       30/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Persistencia de reimpresiones, resguardos y recordatorios de Caja.        }
{******************************************************************************}
unit UniDataTicketsCajaRepositorio;

interface

uses
  System.SysUtils, Uni, inLibCatalogoSqlIntf, inLibTicketsCajaIntf,
  inLibCajaDatosFactura, inLibFTicket, inLibCarnetCliente;

type
  TRepositorioTicketsCaja = class(
    TInterfacedObject,
    IRepositorioResguardosCaja,
    IRepositorioTicketsVentaCaja,
    IRepositorioRecordatoriosCaja)
  private
    FConexion: TUniConnection;
    FCatalogoSql: ICatalogoSql;
    FIncidenciasSql: IRegistroIncidenciasSql;
    function AbrirConsulta(
      AIndiceDefinicion: Integer;
      const AConfigurar: TProc<TUniQuery>): TUniQuery;
    procedure ConfigurarOperacion(
      AQuery: TUniQuery;
      const AContexto: TContextoOperacionTicketCaja);
  public
    constructor Create(
      AConexion: TUniConnection;
      const ACatalogoSql: ICatalogoSql = nil;
      const AIncidenciasSql: IRegistroIncidenciasSql = nil);
    class function DefinicionesSql: TDefinicionesSql;
    function ObtenerEmpresaResguardo(
      const AEmpresa: string): TEmpresaResguardoTicketCaja;
    function ObtenerFechaResguardo(
      const AContexto: TContextoOperacionTicketCaja):
      TFechaResguardoTicketCaja;
    function ListarNuevosDepositosResguardo(
      const AContexto: TContextoOperacionTicketCaja):
      TArray<TDepositoResguardoTicketCaja>;
    function ListarEntregasResguardo(
      const AContexto: TContextoOperacionTicketCaja):
      TArray<TEntregaResguardoTicketCaja>;
    function ListarPendientesApartadoResguardo(
      const AContexto: TContextoOperacionTicketCaja):
      TArray<TPendienteApartadoTicketCaja>;
    function ListarDevolucionesEconomicasResguardo(
      const AContexto: TContextoOperacionTicketCaja):
      TArray<TDevolucionEconomicaTicketCaja>;
    function ListarDepositosDevueltosResguardo(
      const AContexto: TContextoOperacionTicketCaja):
      TArray<TDepositoResguardoTicketCaja>;
    function ObtenerTotalPagadoResguardo(
      const AContexto: TContextoOperacionTicketCaja): Currency;
    function ObtenerApartadoResguardo(
      const AContexto: TContextoOperacionTicketCaja):
      TApartadoResguardoTicketCaja;
    function ObtenerCabeceraTicket(
      const AContexto: TContextoOperacionTicketCaja):
      TCabeceraTicketCaja;
    function ListarLineasTicket(
      const ASerie, ANumero: string): TArray<TLineaTicketCaja>;
    function ObtenerCarnetTicket(const AEmpresa, ASerie, ANumero: string):
      TResumenCarnetTicket;
    function ListarPagosTicket(
      const AContexto: TContextoOperacionTicketCaja):
      TArray<TPagoTicketCaja>;
    function ListarValesTicket(
      const AContexto: TContextoOperacionTicketCaja):
      TArray<TValeTicketCaja>;
    function ListarCanjesPromocionTicket(const AEmpresa, ASerie,
      ANumero: string): TArray<TCanjePromocionTicketCaja>;
    function ObtenerEmpresaRecordatorio(
      const AEmpresa: string): TEmpresaRecordatorioTicketCaja;
    function ListarAnticiposRecordatorio(
      const AIdDeposito: string):
      TArray<TAnticipoRecordatorioTicketCaja>;
    function ListarDepositosPendientesRecordatorio(
      const ACodigoCliente: string):
      TArray<TDepositoPendienteTicketCaja>;
    function ListarPieTicket(
      const AEmpresa: string): TArray<string>;
    function ObtenerCodigoBarrasTicket(
      const ASerie, ANumero: string): string;
    function ObtenerReferenciaRectificacionTicket(
      const ASerie, ANumero: string): TReferenciaRectificacionTicket;
  end;

function BuscarOperacionMuestraTicket(AConexion: TUniConnection;
  const AEmpresa, AAlmacen, ACaja: string; ATipo: TTipoTicketTexto;
  out AContexto: TContextoOperacionTicketCaja;
  const APaginaPromocion: string = ''): Boolean;

function CrearRepositoriosTicketsCaja(
  AConexion: TUniConnection;
  const ACatalogoSql: ICatalogoSql = nil;
  const AIncidenciasSql: IRegistroIncidenciasSql = nil):
  TRepositoriosTicketsCaja;

implementation

uses
  UniDataAlmacenesEmpresaRepositorio,
  inLibTicketLotes, inLibPromocionTicket,
  System.Generics.Collections, Data.DB, inLibTrazabilidad,
  inLibCatalogoSqlEjecucion,
  UniDataCatalogoSqlValidacion,
  UniDataGenerarTicketRepositorio, UniDataCarnetCliente,
  UniDataPromocionConsultoriaTpv, inLibPromocionConsultoria;

const
  SQL_EMPRESA_RESGUARDO =
    'SELECT RAZON_SOCIAL_EMP, FORMATO_DOCUMENTO_EMP ' +
    'FROM fza_empresas ' +
    'WHERE CODIGO_EMP_EMP = :EMP';
  SQL_FECHA_RESGUARDO =
    'SELECT FECHA_OPERACION_OPCAJA, CODIGO_CLI_OPCAJA ' +
    'FROM fza_caja_operaciones ' +
    'WHERE CODIGO_EMP_OPCAJA = :EMP ' +
    'AND CODIGO_ALM_OPCAJA = :ALM ' +
    'AND CODIGO_CAJA_OPCAJA = :CAJA ' +
    'AND NUMERO_OPERACION_OPCAJA = :OP';
  SQL_NUEVOS_DEPOSITOS_RESGUARDO =
    'SELECT d.CODIGO_UNIDAD_DEP, a.DESCRIPCION_ART, ' +
    'd.CODIGO_CLI_DEP, ' +
    '(d.PRECIO_VENTA_DEP * COALESCE(d.CANTIDAD_ORIGINAL_DEP, ' +
    'd.CANTIDAD_PENDIENTE_DEP, 1)) AS TOTAL_PVP ' +
    'FROM fza_depositos_cliente d ' +
    'LEFT JOIN fza_articulos a ' +
    'ON a.CODIGO_ART_ART = d.CODIGO_ART_DEP ' +
    'WHERE d.CODIGO_EMP_DEP = :EMP ' +
    'AND d.CODIGO_ALM_DEP = :ALM ' +
    'AND d.CODIGO_CAJA_DEP = :CAJA ' +
    'AND d.NUMERO_OPERACION_DEP = :OP ' + SQL_ORDEN_DEPOSITOS;
  SQL_ENTREGAS_RESGUARDO =
    'SELECT o.TIPO_OPERACION_OPCAJA, o.IMPORTE_TOTAL_OPCAJA, ' +
    'a.DESCRIPCION_ART ' +
    'FROM fza_caja_operaciones o ' +
    'LEFT JOIN fza_depositos_cliente d ' +
    'ON d.ID_DEPOSITO_DEP = o.ID_DEPOSITO_OPCAJA ' +
    'LEFT JOIN fza_articulos a ' +
    'ON a.CODIGO_ART_ART = d.CODIGO_ART_DEP ' +
    'WHERE o.CODIGO_EMP_OPCAJA = :EMP ' +
    'AND o.CODIGO_ALM_OPCAJA = :ALM ' +
    'AND o.CODIGO_CAJA_OPCAJA = :CAJA ' +
    'AND o.NUMERO_OPERACION_OPCAJA = :OP ' +
    'AND o.TIPO_OPERACION_OPCAJA IN (''CB'', ''DE'') ' +
    'AND o.IMPORTE_TOTAL_OPCAJA > 0 ORDER BY o.ID_OPCAJA';
  // Se reconstruye el apartado a la fecha del cobro. Una prenda sin
  // abono en esta operación sigue pendiente y no es una entrega de caja.
  SQL_PENDIENTES_APARTADO_RESGUARDO =
    'SELECT d.CODIGO_UNIDAD_DEP, ' +
    ' ROUND(d.PRECIO_VENTA_DEP * COALESCE(d.CANTIDAD_ORIGINAL_DEP, ' +
    ' d.CANTIDAD_PENDIENTE_DEP, 1) - COALESCE((' +
    ' SELECT SUM(p.IMPORTE_TOTAL_OPCAJA) FROM fza_caja_operaciones p ' +
    ' WHERE p.ID_DEPOSITO_OPCAJA = d.ID_DEPOSITO_DEP ' +
    ' AND p.CODIGO_EMP_OPCAJA = d.CODIGO_EMP_DEP ' +
    ' AND p.TIPO_OPERACION_OPCAJA IN (''DE'', ''CB'') ' +
    ' AND p.IMPORTE_TOTAL_OPCAJA > 0 ' +
    ' AND p.ID_OPCAJA <= corte.HASTA), 0), 2) AS PENDIENTE_APARTADO ' +
    'FROM (SELECT d.ID_DEPOSITO_DEP, MAX(o.ID_OPCAJA) AS HASTA ' +
    ' FROM fza_caja_operaciones o JOIN fza_depositos_cliente origen ' +
    ' ON origen.ID_DEPOSITO_DEP = o.ID_DEPOSITO_OPCAJA ' +
    ' JOIN fza_depositos_cliente d ON ' + SQL_MISMO_APARTADO +
    ' WHERE o.CODIGO_EMP_OPCAJA = :EMP AND o.CODIGO_ALM_OPCAJA = :ALM ' +
    ' AND o.CODIGO_CAJA_OPCAJA = :CAJA AND o.NUMERO_OPERACION_OPCAJA = :OP ' +
    ' AND o.TIPO_OPERACION_OPCAJA IN (''CB'', ''VE'') ' +
    ' AND origen.CODIGO_EMP_DEP = o.CODIGO_EMP_OPCAJA ' +
    ' AND origen.ESAPARTADO_DEP = ''S'' AND d.ESAPARTADO_DEP = ''S'' ' +
    ' GROUP BY d.ID_DEPOSITO_DEP) corte ' +
    'JOIN fza_depositos_cliente d ' +
    ' ON d.ID_DEPOSITO_DEP = corte.ID_DEPOSITO_DEP ' +
    'WHERE NOT EXISTS (SELECT 1 FROM fza_caja_operaciones fin ' +
    ' WHERE fin.CODIGO_EMP_OPCAJA = d.EMPRESA_CANCEL_DEP ' +
    ' AND fin.CODIGO_ALM_OPCAJA = d.ALMACEN_CANCEL_DEP ' +
    ' AND fin.CODIGO_CAJA_OPCAJA = d.CAJA_CANCEL_DEP ' +
    ' AND fin.NUMERO_OPERACION_OPCAJA = d.NUMERO_OPERACION_CANCEL_DEP ' +
    ' AND fin.ID_OPCAJA <= corte.HASTA) ' +
    'HAVING PENDIENTE_APARTADO > 0 ' + SQL_ORDEN_DEPOSITOS;
  SQL_DEVOLUCIONES_ECONOMICAS_RESGUARDO =
    'SELECT TIPO_OPERACION_OPCAJA, IMPORTE_TOTAL_OPCAJA ' +
    'FROM fza_caja_operaciones ' +
    'WHERE CODIGO_EMP_OPCAJA = :EMP ' +
    'AND CODIGO_ALM_OPCAJA = :ALM ' +
    'AND CODIGO_CAJA_OPCAJA = :CAJA ' +
    'AND NUMERO_OPERACION_OPCAJA = :OP ' +
    'AND TIPO_OPERACION_OPCAJA IN (''DV'')';
  // El cierre cancela el depósito tanto al devolver como al comprar.
  SQL_DEPOSITOS_DEVUELTOS_RESGUARDO =
    'SELECT d.CODIGO_UNIDAD_DEP, a.DESCRIPCION_ART, ' +
    'EXISTS (SELECT 1 FROM fza_caja_operaciones v ' +
    ' WHERE v.ID_DEPOSITO_OPCAJA = d.ID_DEPOSITO_DEP ' +
    ' AND v.CODIGO_EMP_OPCAJA = d.EMPRESA_CANCEL_DEP ' +
    ' AND v.CODIGO_ALM_OPCAJA = d.ALMACEN_CANCEL_DEP ' +
    ' AND v.CODIGO_CAJA_OPCAJA = d.CAJA_CANCEL_DEP ' +
    ' AND v.NUMERO_OPERACION_OPCAJA = d.NUMERO_OPERACION_CANCEL_DEP ' +
    ' AND v.TIPO_OPERACION_OPCAJA = ''VE'' ' +
    ' AND v.IMPORTE_TOTAL_OPCAJA > 0) AS VENDIDO, ' +
    'd.CODIGO_CLI_DEP, ' +
    '(d.PRECIO_VENTA_DEP * COALESCE(d.CANTIDAD_ORIGINAL_DEP, ' +
    'd.CANTIDAD_PENDIENTE_DEP, 1)) AS TOTAL_PVP ' +
    'FROM fza_depositos_cliente d ' +
    'LEFT JOIN fza_articulos a ' +
    'ON a.CODIGO_ART_ART = d.CODIGO_ART_DEP ' +
    'WHERE d.EMPRESA_CANCEL_DEP = :EMP ' +
    'AND d.ALMACEN_CANCEL_DEP = :ALM ' +
    'AND d.CAJA_CANCEL_DEP = :CAJA ' +
    'AND d.NUMERO_OPERACION_CANCEL_DEP = :OP ' + SQL_ORDEN_DEPOSITOS;
  SQL_TOTAL_PAGADO_RESGUARDO =
    'SELECT SUM(IMPORTE_ENTREGADO_PAGO - ' +
    'IMPORTE_CAMBIO_PAGO) AS TOTAL ' +
    'FROM fza_caja_pagos ' +
    'WHERE CODIGO_EMP_PAGO = :EMP ' +
    'AND CODIGO_ALM_PAGO = :ALM ' +
    'AND CODIGO_CAJA_PAGO = :CAJA ' +
    'AND NUMERO_OPERACION_PAGO = :OP';
  SQL_APARTADO_RESGUARDO =
    'SELECT d.NOMBRE_CONTACTO_DEP, d.TELEFONO_CONTACTO_DEP, ' +
    'o.SERIE_FAC_OPCAJA, o.NUMERO_FAC_OPCAJA ' +
    'FROM fza_caja_operaciones o ' +
    'INNER JOIN fza_depositos_cliente d ' +
    'ON d.ID_DEPOSITO_DEP = o.ID_DEPOSITO_OPCAJA ' +
    'WHERE o.CODIGO_EMP_OPCAJA = :EMP ' +
    'AND o.CODIGO_ALM_OPCAJA = :ALM ' +
    'AND o.CODIGO_CAJA_OPCAJA = :CAJA ' +
    'AND o.NUMERO_OPERACION_OPCAJA = :OP ' +
    'AND d.ESAPARTADO_DEP = ''S'' ' +
    'ORDER BY o.ID_OPCAJA ' +
    'LIMIT 1';
  SQL_CABECERA_TICKET =
    'SELECT o.TIPO_OPERACION_OPCAJA, o.FECHA_OPERACION_OPCAJA, ' +
    'o.INSTANTE_ALTA AS INSTANTE_ALTA_OPCAJA, ' +
    'o.CODIGO_EMPLEADO_OPCAJA, o.CODIGO_CLI_OPCAJA, ' +
    'o.CONCEPTO_GASTO_INGRESO_OPCAJA, o.IMPORTE_TOTAL_OPCAJA, ' +
    'f.SERIE_FAC, f.NUMERO_FAC, f.TIPO_FAC, ' +
    SQL_CAMPOS_QR_TICKET +
    'COALESCE(OCTET_LENGTH(f.PDF_FAC), 0) > 0 AS PDF_ARCHIVADO, ' +
    'f.NIF_EMPRESA_FAC, f.FECHA_FAC, ' +
    'f.TOTAL_BASES_FAC, f.TOTAL_IMPUESTOS_FAC, ' +
    'f.TOTAL_RETENCION_FAC, ' +
    'f.TOTAL_LIQUIDO_FAC, f.RAZON_SOCIAL_EMPRESA_FAC, ' +
    'f.DIRECCION1_EMPRESA_FAC, f.CODIGO_POSTAL_EMPRESA_FAC, ' +
    'f.POBLACION_EMPRESA_FAC, f.MOVIL_EMPRESA_FAC, ' +
    'f.TEXTO_LEGAL_EMPRESA_FAC, f.CODIGO_CLI_FAC, ' +
    'f.TOTAL_IVAN_FAC, f.TOTAL_BASEI_IVAN_FAC, ' +
    'f.PORCENTAJE_IVAN_FAC, f.TOTAL_IVAR_FAC, ' +
    'f.TOTAL_BASEI_IVAR_FAC, f.PORCENTAJE_IVAR_FAC, ' +
    'f.TOTAL_IVAS_FAC, f.TOTAL_BASEI_IVAS_FAC, f.PORCENTAJE_IVAS_FAC, ' +
    'f.TOTAL_IVAE_FAC, f.TOTAL_BASEI_IVAE_FAC, f.PORCENTAJE_IVAE_FAC, ' +
    'f.TOTAL_REN_FAC, f.PORCENTAJE_REN_FAC, f.TOTAL_RER_FAC, ' +
    'f.PORCENTAJE_RER_FAC, f.TOTAL_RES_FAC, f.PORCENTAJE_RES_FAC, ' +
    'f.TOTAL_REE_FAC, f.PORCENTAJE_REE_FAC, ' +
    'COALESCE(emp.FORMATO_DOCUMENTO_EMP, ' +
    '''Serie.NroDocumento'') AS FORMATO_DOCUMENTO_EMP, ' +
    'COALESCE(NULLIF(TRIM(empl.DIMINUTIVO_TICKET_EMPL), ''''), ' +
    'NULLIF(TRIM(empl.NOMBRE_EMPL), ''''), ' +
    'o.CODIGO_EMPLEADO_OPCAJA) AS DIMINUTIVO_TICKET_EMPL, ' +
    SQL_CAMPOS_CLIENTE_IMPRESION +
    'FROM fza_caja_operaciones o ' +
    'LEFT JOIN fza_facturas f ' +
    'ON f.SERIE_FAC = o.SERIE_FAC_OPCAJA ' +
    'AND f.NUMERO_FAC = o.NUMERO_FAC_OPCAJA ' +
    SQL_JOIN_QR_TICKET +
    SQL_JOIN_CLIENTE_IMPRESION +
    'LEFT JOIN fza_empresas emp ' +
    'ON emp.CODIGO_EMP_EMP = COALESCE(f.CODIGO_EMP_FAC, ' +
    'o.CODIGO_EMP_OPCAJA) ' +
    'LEFT JOIN fza_empleados empl ' +
    'ON empl.CODIGO_EMPL = o.CODIGO_EMPLEADO_OPCAJA ' +
    'WHERE o.CODIGO_EMP_OPCAJA = :EMP ' +
    'AND o.CODIGO_ALM_OPCAJA = :ALM ' +
    'AND o.CODIGO_CAJA_OPCAJA = :CAJA ' +
    'AND o.NUMERO_OPERACION_OPCAJA = :OP';
  SQL_LINEAS_TICKET =
    'SELECT CODIGO_UNIDAD_FACLIN, ' +
    'TIPO_CANTIDAD_ARTICULO_FACLIN, CANTIDAD_FACLIN, ' +
    'TOTAL_FACLIN, DESCRIPCION_ARTICULO_FACLIN, ' +
    'CODIGO_ART_FACLIN, LOTE_FACLIN, FECHA_CADUCIDAD_FACLIN, ' +
    'PRECIO_SALIDA_FACLIN, PORCENTAJE_DTO_FACLIN, PRECIO_DTO_FACLIN, ' +
    'PRECIO_VENTA_SIVA_ARTICULO_FACLIN, ' +
    'PRECIO_VENTA_CIVA_ARTICULO_FACLIN, TIPO_IVA_ARTICULO_FACLIN, ' +
    'PORCENTAJE_IVA_FACLIN, CODIGO_TAR_FACLIN, ' +
    'ESIMP_INCL_TARIFA_FACLIN, LINEA_FACLIN, ' +
    '(SELECT F.REGLA_PROMOCION_TPV_FAC FROM fza_facturas F ' +
    'WHERE F.SERIE_FAC = SERIE_FAC_FACLIN ' +
    'AND F.NUMERO_FAC = NUMERO_FAC_FACLIN) AS REGLA_PROMOCION ' +
    'FROM fza_facturas_lineas ' +
    'WHERE SERIE_FAC_FACLIN = :SERIE ' +
    'AND NUMERO_FAC_FACLIN = :NRO ' +
    'ORDER BY LINEA_FACLIN';
  SQL_PAGOS_TICKET =
    'SELECT p.CODIGO_FP_CFP, ' +
    'COALESCE(NULLIF(TRIM(fp.DESCRIPCION_FORMA_PAGO_CFP), ''''), ' +
    'p.CODIGO_FP_CFP) AS DESCRIPCION_FORMA_PAGO_CFP, ' +
    'p.IMPORTE_ENTREGADO_PAGO, p.IMPORTE_CAMBIO_PAGO, ' +
    'COALESCE(TRIM(p.REFERENCIA_FACPAG), '''') AS REFERENCIA_FACPAG ' +
    'FROM fza_caja_pagos p ' +
    'LEFT JOIN fza_caja_formas_pago fp ' +
    'ON fp.CODIGO_FP_CFP = p.CODIGO_FP_CFP ' +
    'WHERE p.CODIGO_EMP_PAGO = :EMP ' +
    'AND p.CODIGO_ALM_PAGO = :ALM ' +
    'AND p.CODIGO_CAJA_PAGO = :CAJA ' +
    'AND p.NUMERO_OPERACION_PAGO = :OP ' +
    // La emisión del vale se imprime en su propia sección del ticket.
    'AND NOT (p.CODIGO_FP_CFP = ''VALE'' ' +
    'AND p.IMPORTE_ENTREGADO_PAGO < 0 ' +
    'AND EXISTS (SELECT 1 FROM fza_caja_vales v ' +
    'WHERE v.CODIGO_EMP_EMI_VL = p.CODIGO_EMP_PAGO ' +
    'AND v.CODIGO_ALM_EMI_VL = p.CODIGO_ALM_PAGO ' +
    'AND v.CODIGO_CAJA_EMI_VL = p.CODIGO_CAJA_PAGO ' +
    'AND v.NUMERO_OPERACION_EMI_VL = p.NUMERO_OPERACION_PAGO ' +
    'AND v.CODIGO_VL = TRIM(p.REFERENCIA_FACPAG))) ' +
    'ORDER BY p.NUMERO_LINEA_PAGO';
  SQL_VALES_TICKET =
    'SELECT CODIGO_VL, IMPORTE_NOMINAL_VL, PIN_SEGURIDAD_VL, ' +
    ''''' AS FAMILIA_VPROM, '''' AS ARTICULOS_VPROM, ' +
    ''''' AS PAGINA_VPROM, 0 AS CONTRAVALE, NULL AS REGLA_VPROM ' +
    'FROM fza_caja_vales ' +
    'WHERE CODIGO_EMP_EMI_VL = :EMP ' +
    'AND CODIGO_ALM_EMI_VL = :ALM ' +
    'AND CODIGO_CAJA_EMI_VL = :CAJA ' +
    'AND NUMERO_OPERACION_EMI_VL = :OP ' +
    'UNION ALL ' +
    'SELECT v.CODIGO_VPROM, 0, '''', v.FAMILIA_VPROM, v.ARTICULOS_VPROM, ' +
    'v.PAGINA_VPROM, 0, v.REGLA_VPROM ' +
    'FROM fza_facturas f JOIN fza_caja_vales_promocion v ' +
    'ON v.CODIGO_EMP_VPROM = f.CODIGO_EMP_FAC ' +
    'AND v.SERIE_ORIGEN_VPROM = f.SERIE_FAC ' +
    'AND v.NUMERO_ORIGEN_VPROM = f.NUMERO_FAC ' +
    'WHERE f.CODIGO_EMP_FAC = :EMP AND f.CODIGO_ALM_FAC = :ALM ' +
    'AND f.CODIGO_CAJA_FAC = :CAJA AND f.NUMERO_OPERACION_FAC = :OP ' +
    'UNION ALL ' +
    'SELECT v.CODIGO_VPROM,0,'''','''','''','''',1,NULL ' +
    'FROM fza_facturas f JOIN fza_caja_vales_promocion v ' +
    'ON v.SERIE_ANULACION_VPROM=f.SERIE_FAC ' +
    'AND v.NUMERO_ANULACION_VPROM=f.NUMERO_FAC ' +
    'WHERE f.CODIGO_EMP_FAC=:EMP AND f.CODIGO_ALM_FAC=:ALM ' +
    'AND f.CODIGO_CAJA_FAC=:CAJA AND f.NUMERO_OPERACION_FAC=:OP ' +
    'ORDER BY CODIGO_VL, CONTRAVALE';
  SQL_CANJES_PROMOCION_TICKET =
    'SELECT v.CODIGO_VPROM, l.LINEA_FACLIN, ' +
    'COALESCE(NULLIF(l.CODIGO_UNIDAD_FACLIN, ''''), l.CODIGO_ART_FACLIN) ' +
    'AS ARTICULO_CANJE, l.DESCRIPCION_ARTICULO_FACLIN ' +
    'FROM fza_caja_vales_promocion v ' +
    'LEFT JOIN fza_facturas_lineas l ' +
    'ON l.SERIE_FAC_FACLIN = v.SERIE_CANJE_VPROM ' +
    'AND l.NUMERO_FAC_FACLIN = v.NUMERO_CANJE_VPROM ' +
    // En canjes antiguos solo se identifica una línea elegible inequívoca.
    'AND l.LINEA_FACLIN = COALESCE(v.LINEA_CANJE_VPROM, ' +
    '(SELECT CASE WHEN COUNT(*) = 1 THEN MIN(x.LINEA_FACLIN) END ' +
    'FROM fza_facturas_lineas x WHERE x.SERIE_FAC_FACLIN = v.SERIE_CANJE_VPROM ' +
    'AND x.NUMERO_FAC_FACLIN = v.NUMERO_CANJE_VPROM ' +
    'AND x.CANTIDAD_FACLIN >= 1 ' +
    'AND x.CODIGO_ART_FACLIN NOT IN ('''', ''ACUENTA'', ''ANTICIPO'') ' +
    'AND (FIND_IN_SET(x.CODIGO_ART_FACLIN, v.ARTICULOS_VPROM) > 0 ' +
    'OR (v.FAMILIA_VPROM <> '''' AND x.CODIGO_FAM_FACLIN = v.FAMILIA_VPROM)))) ' +
    'WHERE v.CODIGO_EMP_VPROM = :EMP AND v.SERIE_CANJE_VPROM = :SERIE ' +
    'AND v.NUMERO_CANJE_VPROM = :NRO AND v.INSTANTE_CANJE_VPROM IS NOT NULL ' +
    'ORDER BY v.CODIGO_VPROM';
  SQL_EMPRESA_RECORDATORIO =
    'SELECT CODIGO_EMP_EMP, RAZON_SOCIAL_EMP ' +
    'FROM fza_empresas ' +
    'WHERE CODIGO_EMP_EMP = :EMP';
  SQL_ANTICIPOS_RECORDATORIO =
    'SELECT o.TIPO_OPERACION_OPCAJA, o.IMPORTE_TOTAL_OPCAJA, ' +
    'o.FECHA_OPERACION_OPCAJA, o.CODIGO_EMP_OPCAJA, ' +
    'o.CODIGO_ALM_OPCAJA, o.CODIGO_CAJA_OPCAJA ' +
    'FROM fza_caja_operaciones o ' +
    'WHERE o.TIPO_OPERACION_OPCAJA IN (''CB'', ''DE'') ' +
    'AND o.IMPORTE_TOTAL_OPCAJA > 0 ' +
    'AND o.ID_DEPOSITO_OPCAJA = :IDDEP ' +
    'ORDER BY o.FECHA_OPERACION_OPCAJA';
  SQL_DEPOSITOS_PENDIENTES_RECORDATORIO =
    'SELECT d.ID_DEPOSITO_DEP, d.CODIGO_UNIDAD_DEP, ' +
    'd.CODIGO_EMP_DEP, d.CODIGO_ALM_DEP, d.CODIGO_CAJA_DEP, ' +
    'a.DESCRIPCION_ART, d.PRECIO_VENTA_DEP, ' +
    'd.FECHA_CREACION_DEP, d.IMPORTE_ANTICIPO_DEP, ' +
    'd.CANTIDAD_PENDIENTE_DEP, cli.CODIGO_CLI_CLI, ' +
    'cli.RAZON_SOCIAL_CLI ' +
    'FROM fza_depositos_cliente d ' +
    'LEFT JOIN fza_articulos a ' +
    'ON a.CODIGO_ART_ART = d.CODIGO_ART_DEP ' +
    // El recordatorio resume toda una cuenta, nunca los apartados de
    // Varios. Aplicar también a duplicados y a los PDF del correo.
    'JOIN fza_clientes cli ' +
    'ON cli.CODIGO_CLI_CLI = d.CODIGO_CLI_DEP ' +
    'AND cli.ESVARIOS_CLI = ''N'' ' +
    'WHERE d.CODIGO_CLI_DEP = :CLI ' +
    'AND d.ESTADO_DEP = ''PENDIENTE'' ' +
    SQL_ORDEN_DEPOSITOS;
  SQL_COMPROBAR_PIE_TICKET =
    'SELECT COUNT(*) AS N ' +
    'FROM INFORMATION_SCHEMA.COLUMNS ' +
    'WHERE TABLE_SCHEMA = DATABASE() ' +
    'AND TABLE_NAME = ''fza_empresas'' ' +
    'AND COLUMN_NAME IN (''TEXTO_PIE_TICKET_CAJA_1_EMP'', ' +
    '''TEXTO_PIE_TICKET_CAJA_2_EMP'', ' +
    '''TEXTO_PIE_TICKET_CAJA_3_EMP'', ' +
    '''TEXTO_PIE_TICKET_CAJA_4_EMP'')';
  SQL_PIE_TICKET =
    'SELECT TEXTO_PIE_TICKET_CAJA_1_EMP, ' +
    'TEXTO_PIE_TICKET_CAJA_2_EMP, ' +
    'TEXTO_PIE_TICKET_CAJA_3_EMP, ' +
    'TEXTO_PIE_TICKET_CAJA_4_EMP ' +
    'FROM fza_empresas ' +
    'WHERE CODIGO_EMP_EMP = :EMP';

function DefinicionSql(
  const AOperacion, ASql, AParametros, ACampos: string;
  APolitica: TPoliticaEjecucionSql =
    pesPerfilLecturaConFallback): TDefinicionSql;
begin
  Result := CrearDefinicionSql(
    'RepositorioTicketsCaja',
    AOperacion,
    ASql,
    AParametros,
    ACampos,
    tssSelect,
    APolitica);
end;

class function TRepositorioTicketsCaja.DefinicionesSql:
  TDefinicionesSql;
const
  PARAMETROS_OPERACION = 'EMP,ALM,CAJA,OP';
begin
  SetLength(Result, 19);
  Result[0] := DefinicionSql(
    'ObtenerEmpresaResguardo',
    SQL_EMPRESA_RESGUARDO,
    'EMP',
    'RAZON_SOCIAL_EMP,FORMATO_DOCUMENTO_EMP');
  Result[1] := DefinicionSql(
    'ObtenerFechaResguardo',
    SQL_FECHA_RESGUARDO,
    PARAMETROS_OPERACION,
    'FECHA_OPERACION_OPCAJA,CODIGO_CLI_OPCAJA');
  Result[2] := DefinicionSql(
    'ListarNuevosDepositosResguardo',
    SQL_NUEVOS_DEPOSITOS_RESGUARDO,
    PARAMETROS_OPERACION,
    'CODIGO_UNIDAD_DEP,DESCRIPCION_ART,CODIGO_CLI_DEP,TOTAL_PVP');
  Result[3] := DefinicionSql(
    'ListarEntregasResguardo',
    SQL_ENTREGAS_RESGUARDO,
    PARAMETROS_OPERACION,
    'TIPO_OPERACION_OPCAJA,IMPORTE_TOTAL_OPCAJA,DESCRIPCION_ART');
  Result[4] := DefinicionSql(
    'ListarDevolucionesEconomicasResguardo',
    SQL_DEVOLUCIONES_ECONOMICAS_RESGUARDO,
    PARAMETROS_OPERACION,
    'TIPO_OPERACION_OPCAJA,IMPORTE_TOTAL_OPCAJA');
  Result[5] := DefinicionSql(
    'ListarDepositosDevueltosResguardo',
    SQL_DEPOSITOS_DEVUELTOS_RESGUARDO,
    PARAMETROS_OPERACION,
    'CODIGO_UNIDAD_DEP,DESCRIPCION_ART,CODIGO_CLI_DEP,TOTAL_PVP,VENDIDO');
  Result[6] := DefinicionSql(
    'ObtenerTotalPagadoResguardo',
    SQL_TOTAL_PAGADO_RESGUARDO,
    PARAMETROS_OPERACION,
    'TOTAL');
  Result[7] := DefinicionSql(
    'ObtenerCabeceraTicket',
    SQL_CABECERA_TICKET,
    PARAMETROS_OPERACION,
    'TIPO_OPERACION_OPCAJA,FECHA_OPERACION_OPCAJA,' +
    'INSTANTE_ALTA_OPCAJA,CODIGO_EMPLEADO_OPCAJA,' +
    'CODIGO_CLI_OPCAJA,CONCEPTO_GASTO_INGRESO_OPCAJA,' +
    'IMPORTE_TOTAL_OPCAJA,SERIE_FAC,NUMERO_FAC,NIF_EMPRESA_FAC,' +
    'FASE_FAC,ESTADO_FACCON,VERIFACTU_URL_FACCON,' +
    'PDF_ARCHIVADO,TOTAL_BASES_FAC,TOTAL_IMPUESTOS_FAC,' +
    'FECHA_FAC,TOTAL_LIQUIDO_FAC,RAZON_SOCIAL_EMPRESA_FAC,' +
    'DIRECCION1_EMPRESA_FAC,CODIGO_POSTAL_EMPRESA_FAC,' +
    'POBLACION_EMPRESA_FAC,MOVIL_EMPRESA_FAC,TEXTO_LEGAL_EMPRESA_FAC,' +
    'CODIGO_CLI_FAC,TOTAL_IVAN_FAC,TOTAL_BASEI_IVAN_FAC,' +
    'PORCENTAJE_IVAN_FAC,TOTAL_IVAR_FAC,TOTAL_BASEI_IVAR_FAC,' +
    'PORCENTAJE_IVAR_FAC,TOTAL_IVAS_FAC,TOTAL_BASEI_IVAS_FAC,' +
    'PORCENTAJE_IVAS_FAC,TOTAL_IVAE_FAC,TOTAL_BASEI_IVAE_FAC,' +
    'PORCENTAJE_IVAE_FAC,TOTAL_REN_FAC,PORCENTAJE_REN_FAC,' +
    'TOTAL_RER_FAC,PORCENTAJE_RER_FAC,TOTAL_RES_FAC,' +
    'PORCENTAJE_RES_FAC,TOTAL_REE_FAC,PORCENTAJE_REE_FAC,' +
    'FORMATO_DOCUMENTO_EMP,' +
    'DIMINUTIVO_TICKET_EMPL,RAZON_SOCIAL_CLIENTE_IMP,' +
    'DIRECCION1_CLIENTE_IMP,DIRECCION2_CLIENTE_IMP,' +
    'CODIGO_POSTAL_CLIENTE_IMP,POBLACION_CLIENTE_IMP,' +
    'PROVINCIA_CLIENTE_IMP,NIF_CLIENTE_IMP');
  Result[8] := DefinicionSql(
    'ListarLineasTicket',
    SQL_LINEAS_TICKET,
    'SERIE,NRO',
    'CODIGO_UNIDAD_FACLIN,TIPO_CANTIDAD_ARTICULO_FACLIN,' +
    'CANTIDAD_FACLIN,TOTAL_FACLIN,DESCRIPCION_ARTICULO_FACLIN,' +
    'CODIGO_ART_FACLIN,LOTE_FACLIN,FECHA_CADUCIDAD_FACLIN,' +
    'PRECIO_SALIDA_FACLIN,PORCENTAJE_DTO_FACLIN,PRECIO_DTO_FACLIN,' +
    'PRECIO_VENTA_SIVA_ARTICULO_FACLIN,' +
    'PRECIO_VENTA_CIVA_ARTICULO_FACLIN,TIPO_IVA_ARTICULO_FACLIN,' +
    'PORCENTAJE_IVA_FACLIN,CODIGO_TAR_FACLIN');
  Result[9] := DefinicionSql(
    'ListarPagosTicket',
    SQL_PAGOS_TICKET,
    PARAMETROS_OPERACION,
    'CODIGO_FP_CFP,DESCRIPCION_FORMA_PAGO_CFP,' +
    'IMPORTE_ENTREGADO_PAGO,IMPORTE_CAMBIO_PAGO,REFERENCIA_FACPAG');
  Result[10] := DefinicionSql(
    'ListarValesTicket',
    SQL_VALES_TICKET,
    PARAMETROS_OPERACION,
    'CODIGO_VL,IMPORTE_NOMINAL_VL');
  Result[11] := DefinicionSql(
    'ObtenerEmpresaRecordatorio',
    SQL_EMPRESA_RECORDATORIO,
    'EMP',
    'CODIGO_EMP_EMP,RAZON_SOCIAL_EMP');
  Result[12] := DefinicionSql(
    'ListarAnticiposRecordatorio',
    SQL_ANTICIPOS_RECORDATORIO,
    'IDDEP',
    'TIPO_OPERACION_OPCAJA,IMPORTE_TOTAL_OPCAJA,' +
    'FECHA_OPERACION_OPCAJA,CODIGO_EMP_OPCAJA,' +
    'CODIGO_ALM_OPCAJA,CODIGO_CAJA_OPCAJA');
  Result[13] := DefinicionSql(
    'ListarDepositosPendientesRecordatorio',
    SQL_DEPOSITOS_PENDIENTES_RECORDATORIO,
    'CLI',
    'ID_DEPOSITO_DEP,CODIGO_UNIDAD_DEP,CODIGO_EMP_DEP,' +
    'CODIGO_ALM_DEP,CODIGO_CAJA_DEP,DESCRIPCION_ART,' +
    'PRECIO_VENTA_DEP,FECHA_CREACION_DEP,IMPORTE_ANTICIPO_DEP,' +
    'CANTIDAD_PENDIENTE_DEP,CODIGO_CLI_CLI,RAZON_SOCIAL_CLI');
  Result[14] := DefinicionSql(
    'ComprobarPieTicketDisponible',
    SQL_COMPROBAR_PIE_TICKET,
    '',
    'N',
    pesSoloBase);
  Result[15] := DefinicionSql(
    'ListarPieTicket',
    SQL_PIE_TICKET,
    'EMP',
    'TEXTO_PIE_TICKET_CAJA_1_EMP,TEXTO_PIE_TICKET_CAJA_2_EMP,' +
    'TEXTO_PIE_TICKET_CAJA_3_EMP,TEXTO_PIE_TICKET_CAJA_4_EMP');
  Result[16] := DefinicionSql(
    'ObtenerApartadoResguardo',
    SQL_APARTADO_RESGUARDO,
    PARAMETROS_OPERACION,
    'NOMBRE_CONTACTO_DEP,TELEFONO_CONTACTO_DEP,' +
    'SERIE_FAC_OPCAJA,NUMERO_FAC_OPCAJA');
  Result[17] := DefinicionSql(
    'ListarCanjesPromocionTicket',
    SQL_CANJES_PROMOCION_TICKET,
    'EMP,SERIE,NRO',
    'CODIGO_VPROM,LINEA_FACLIN,ARTICULO_CANJE,DESCRIPCION_ARTICULO_FACLIN');
  Result[18] := DefinicionSql(
    'ListarPendientesApartadoResguardo',
    SQL_PENDIENTES_APARTADO_RESGUARDO,
    PARAMETROS_OPERACION,
    'CODIGO_UNIDAD_DEP,PENDIENTE_APARTADO');
end;

function BuscarOperacionMuestraTicket(AConexion: TUniConnection;
  const AEmpresa, AAlmacen, ACaja: string; ATipo: TTipoTicketTexto;
  out AContexto: TContextoOperacionTicketCaja;
  const APaginaPromocion: string): Boolean;
var
  oConsulta: TUniQuery;
  sTipo, sAlternativo, sCondicion: string;
begin
  Result := False;
  AContexto := Default(TContextoOperacionTicketCaja);
  sTipo := '';
  sAlternativo := '';
  sCondicion := '';
  case ATipo of
    ttVenta: sTipo := 'VE';
    ttDevolucion: sTipo := 'DV';
    ttEntradaCaja: sTipo := 'EC';
    ttGastoCaja, ttRetiradaCaja:
      begin
        sTipo := 'GC';
        if ATipo = ttRetiradaCaja then
          sCondicion := ' AND o.SERIE_REF_ORIGEN_OPCAJA = ''ARQUEO'''
        else
          sCondicion :=
            ' AND COALESCE(o.SERIE_REF_ORIGEN_OPCAJA, '''') <> ''ARQUEO''';
      end;
    ttTraspaso:
      begin
        sTipo := 'TR';
        sAlternativo := 'TA';
      end;
    ttPerdidaTransito: sTipo := 'TP';
    ttDeposito, ttCopiaPrenda:
      begin
        sTipo := 'DE';
        sAlternativo := 'CB';
      end;
    ttValeSaldo:
      begin
        sTipo := 'VE';
        sAlternativo := 'DV';
        sCondicion :=
          ' AND EXISTS (SELECT 1 FROM fza_caja_vales v' +
          ' WHERE v.CODIGO_EMP_EMI_VL = o.CODIGO_EMP_OPCAJA' +
          ' AND v.CODIGO_ALM_EMI_VL = o.CODIGO_ALM_OPCAJA' +
          ' AND v.CODIGO_CAJA_EMI_VL = o.CODIGO_CAJA_OPCAJA' +
          ' AND v.NUMERO_OPERACION_EMI_VL = o.NUMERO_OPERACION_OPCAJA)';
      end;
    ttValePromocional:
      begin
        sTipo := 'VE';
        sCondicion :=
          ' AND EXISTS (SELECT 1 FROM fza_caja_vales_promocion v' +
          ' WHERE v.CODIGO_EMP_VPROM = o.CODIGO_EMP_OPCAJA' +
          ' AND v.SERIE_ORIGEN_VPROM = o.SERIE_FAC_OPCAJA' +
          ' AND v.NUMERO_ORIGEN_VPROM = o.NUMERO_FAC_OPCAJA' +
          ' AND (:PAGINA = '''' OR v.PAGINA_VPROM = :PAGINA))';
      end;
  end;
  if (sTipo <> '') and (AEmpresa <> '') and (AAlmacen <> '') then
  begin
    if sAlternativo = '' then
      sAlternativo := sTipo;
    if ATipo in [ttVenta, ttDevolucion, ttValeSaldo, ttValePromocional] then
      sCondicion := sCondicion +
        ' AND EXISTS (SELECT 1 FROM fza_facturas f' +
        ' WHERE f.CODIGO_EMP_FAC = o.CODIGO_EMP_OPCAJA' +
        ' AND f.SERIE_FAC = o.SERIE_FAC_OPCAJA' +
        ' AND f.NUMERO_FAC = o.NUMERO_FAC_OPCAJA' +
        ' AND EXISTS (SELECT 1 FROM fza_facturas_lineas l' +
        ' WHERE l.SERIE_FAC_FACLIN = f.SERIE_FAC' +
        ' AND l.NUMERO_FAC_FACLIN = f.NUMERO_FAC))';
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := AConexion;
      oConsulta.SQL.Text :=
        'SELECT o.CODIGO_CAJA_OPCAJA, o.NUMERO_OPERACION_OPCAJA' +
        ' FROM fza_caja_operaciones o' +
        ' WHERE o.CODIGO_EMP_OPCAJA = :EMPRESA' +
        ' AND o.CODIGO_ALM_OPCAJA = :ALMACEN' +
        ' AND (:CAJA = '''' OR o.CODIGO_CAJA_OPCAJA = :CAJA)' +
        ' AND o.TIPO_OPERACION_OPCAJA IN (:TIPO, :ALTERNATIVO)' +
        sCondicion +
        ' ORDER BY o.FECHA_OPERACION_OPCAJA DESC,' +
        ' o.NUMERO_OPERACION_OPCAJA DESC LIMIT 1';
      oConsulta.ParamByName('EMPRESA').AsString := AEmpresa;
      oConsulta.ParamByName('ALMACEN').AsString := AAlmacen;
      oConsulta.ParamByName('CAJA').AsString := ACaja;
      oConsulta.ParamByName('TIPO').AsString := sTipo;
      oConsulta.ParamByName('ALTERNATIVO').AsString := sAlternativo;
      if ATipo = ttValePromocional then
        oConsulta.ParamByName('PAGINA').AsString := APaginaPromocion;
      oConsulta.Open;
      Result := not oConsulta.IsEmpty;
      if Result then
      begin
        AContexto.Empresa := AEmpresa;
        AContexto.Almacen := AAlmacen;
        AContexto.Caja := oConsulta.Fields[0].AsString;
        AContexto.Operacion := oConsulta.Fields[1].AsString;
      end;
    finally
      oConsulta.Free;
    end;
  end;
end;

function CrearRepositoriosTicketsCaja(
  AConexion: TUniConnection;
  const ACatalogoSql: ICatalogoSql;
  const AIncidenciasSql: IRegistroIncidenciasSql):
  TRepositoriosTicketsCaja;
var
  Repositorio: TRepositorioTicketsCaja;
begin
  Result := Default(TRepositoriosTicketsCaja);
  Repositorio := TRepositorioTicketsCaja.Create(
    AConexion, ACatalogoSql, AIncidenciasSql);
  Result.Resguardos := Repositorio;
  Result.Tickets := Repositorio;
  Result.Recordatorios := Repositorio;
  Result.Impresion := CrearLecturasImpresionTicket(AConexion);
end;

constructor TRepositorioTicketsCaja.Create(
  AConexion: TUniConnection;
  const ACatalogoSql: ICatalogoSql;
  const AIncidenciasSql: IRegistroIncidenciasSql);
begin
  inherited Create;
  FConexion := AConexion;
  FCatalogoSql := ACatalogoSql;
  FIncidenciasSql := AIncidenciasSql;
end;

function TRepositorioTicketsCaja.AbrirConsulta(
  AIndiceDefinicion: Integer;
  const AConfigurar: TProc<TUniQuery>): TUniQuery;
var
  oDefinicion: TDefinicionSql;
  oQuery: TUniQuery;
begin
  oDefinicion := DefinicionesSql[AIndiceDefinicion];
  oQuery := TUniQuery.Create(nil);
  try
    oQuery.Connection := FConexion;
    EjecutarLecturaSqlConFallback(
      oDefinicion,
      FCatalogoSql,
      procedure(const ASql: string)
      begin
        oQuery.Close;
        oQuery.SQL.Text := ASql;
        AConfigurar(oQuery);
        oQuery.Open;
        ValidarCamposResultadoSql(
          oDefinicion,
          oQuery);
      end,
      FIncidenciasSql);
    Result := oQuery;
  except
    FreeAndNil(oQuery);
    raise;
  end;
end;

procedure TRepositorioTicketsCaja.ConfigurarOperacion(
  AQuery: TUniQuery;
  const AContexto: TContextoOperacionTicketCaja);
begin
  AQuery.ParamByName('EMP').AsString := AContexto.Empresa;
  AQuery.ParamByName('ALM').AsString := AContexto.Almacen;
  AQuery.ParamByName('CAJA').AsString := AContexto.Caja;
  AQuery.ParamByName('OP').AsString := AContexto.Operacion;
end;

function TRepositorioTicketsCaja.ObtenerEmpresaResguardo(
  const AEmpresa: string): TEmpresaResguardoTicketCaja;
var
  sEmpresa: string;
  oQuery: TUniQuery;
begin
  Result.Encontrada := False;
  sEmpresa := AEmpresa;
  oQuery := AbrirConsulta(
    0,
    procedure(AConsulta: TUniQuery)
    begin
      AConsulta.ParamByName('EMP').AsString := sEmpresa;
    end);
  try
    if not oQuery.IsEmpty then
    begin
      Result.Encontrada := True;
      Result.FormatoDocumento :=
        oQuery.FieldByName('FORMATO_DOCUMENTO_EMP').AsString;
      Result.RazonSocial :=
        oQuery.FieldByName('RAZON_SOCIAL_EMP').AsString;
    end;
  finally
    FreeAndNil(oQuery);
  end;
end;

function TRepositorioTicketsCaja.ObtenerFechaResguardo(
  const AContexto: TContextoOperacionTicketCaja):
  TFechaResguardoTicketCaja;
var
  oContexto: TContextoOperacionTicketCaja;
  oQuery: TUniQuery;
begin
  Result := Default(TFechaResguardoTicketCaja);
  oContexto := AContexto;
  oQuery := AbrirConsulta(
    1,
    procedure(AConsulta: TUniQuery)
    begin
      ConfigurarOperacion(AConsulta, oContexto);
    end);
  try
    if not oQuery.IsEmpty then
    begin
      Result.Encontrada := True;
      Result.FechaOperacion :=
        oQuery.FieldByName('FECHA_OPERACION_OPCAJA').AsDateTime;
      Result.CodigoCliente :=
        Trim(oQuery.FieldByName('CODIGO_CLI_OPCAJA').AsString);
    end;
  finally
    FreeAndNil(oQuery);
  end;
end;

function TRepositorioTicketsCaja.ListarNuevosDepositosResguardo(
  const AContexto: TContextoOperacionTicketCaja):
  TArray<TDepositoResguardoTicketCaja>;
var
  oContexto: TContextoOperacionTicketCaja;
  oDeposito: TDepositoResguardoTicketCaja;
  oLista: TList<TDepositoResguardoTicketCaja>;
  oQuery: TUniQuery;
begin
  oContexto := AContexto;
  oLista := TList<TDepositoResguardoTicketCaja>.Create;
  try
    oQuery := AbrirConsulta(
      2,
      procedure(AConsulta: TUniQuery)
      begin
        ConfigurarOperacion(AConsulta, oContexto);
      end);
    try
      while not oQuery.Eof do
      begin
        oDeposito.Vendido := False;
        oDeposito.CodigoUnidad :=
          oQuery.FieldByName('CODIGO_UNIDAD_DEP').AsString;
        oDeposito.Descripcion :=
          oQuery.FieldByName('DESCRIPCION_ART').AsString;
        oDeposito.CodigoCliente :=
          oQuery.FieldByName('CODIGO_CLI_DEP').AsString;
        oDeposito.TotalPvp :=
          oQuery.FieldByName('TOTAL_PVP').AsCurrency;
        oLista.Add(oDeposito);
        oQuery.Next;
      end;
    finally
      FreeAndNil(oQuery);
    end;
    Result := oLista.ToArray;
  finally
    FreeAndNil(oLista);
  end;
end;

function TRepositorioTicketsCaja.ListarEntregasResguardo(
  const AContexto: TContextoOperacionTicketCaja):
  TArray<TEntregaResguardoTicketCaja>;
var
  oContexto: TContextoOperacionTicketCaja;
  oEntrega: TEntregaResguardoTicketCaja;
  oLista: TList<TEntregaResguardoTicketCaja>;
  oQuery: TUniQuery;
begin
  oContexto := AContexto;
  oLista := TList<TEntregaResguardoTicketCaja>.Create;
  try
    oQuery := AbrirConsulta(
      3,
      procedure(AConsulta: TUniQuery)
      begin
        ConfigurarOperacion(AConsulta, oContexto);
      end);
    try
      while not oQuery.Eof do
      begin
        oEntrega.TipoOperacion :=
          oQuery.FieldByName('TIPO_OPERACION_OPCAJA').AsString;
        oEntrega.Importe :=
          oQuery.FieldByName('IMPORTE_TOTAL_OPCAJA').AsCurrency;
        oEntrega.DescripcionArticulo :=
          oQuery.FieldByName('DESCRIPCION_ART').AsString;
        oLista.Add(oEntrega);
        oQuery.Next;
      end;
    finally
      FreeAndNil(oQuery);
    end;
    Result := oLista.ToArray;
  finally
    FreeAndNil(oLista);
  end;
end;

function TRepositorioTicketsCaja.ListarPendientesApartadoResguardo(
  const AContexto: TContextoOperacionTicketCaja):
  TArray<TPendienteApartadoTicketCaja>;
var
  Contexto: TContextoOperacionTicketCaja;
  Prenda: TPendienteApartadoTicketCaja;
  Lista: TList<TPendienteApartadoTicketCaja>;
  Consulta: TUniQuery;
begin
  Contexto := AContexto;
  Lista := TList<TPendienteApartadoTicketCaja>.Create;
  try
    Consulta := AbrirConsulta(18,
      procedure(Q: TUniQuery)
      begin
        ConfigurarOperacion(Q, Contexto);
      end);
    try
      while not Consulta.Eof do
      begin
        Prenda.CodigoUnidad :=
          Consulta.FieldByName('CODIGO_UNIDAD_DEP').AsString;
        Prenda.Pendiente :=
          Consulta.FieldByName('PENDIENTE_APARTADO').AsCurrency;
        Lista.Add(Prenda);
        Consulta.Next;
      end;
    finally
      Consulta.Free;
    end;
    Result := Lista.ToArray;
  finally
    Lista.Free;
  end;
end;

function TRepositorioTicketsCaja.ListarDevolucionesEconomicasResguardo(
  const AContexto: TContextoOperacionTicketCaja):
  TArray<TDevolucionEconomicaTicketCaja>;
var
  oContexto: TContextoOperacionTicketCaja;
  oDevolucion: TDevolucionEconomicaTicketCaja;
  oLista: TList<TDevolucionEconomicaTicketCaja>;
  oQuery: TUniQuery;
begin
  oContexto := AContexto;
  oLista := TList<TDevolucionEconomicaTicketCaja>.Create;
  try
    oQuery := AbrirConsulta(
      4,
      procedure(AConsulta: TUniQuery)
      begin
        ConfigurarOperacion(AConsulta, oContexto);
      end);
    try
      while not oQuery.Eof do
      begin
        oDevolucion.TipoOperacion :=
          oQuery.FieldByName('TIPO_OPERACION_OPCAJA').AsString;
        oDevolucion.Importe :=
          oQuery.FieldByName('IMPORTE_TOTAL_OPCAJA').AsCurrency;
        oLista.Add(oDevolucion);
        oQuery.Next;
      end;
    finally
      FreeAndNil(oQuery);
    end;
    Result := oLista.ToArray;
  finally
    FreeAndNil(oLista);
  end;
end;

function TRepositorioTicketsCaja.ListarDepositosDevueltosResguardo(
  const AContexto: TContextoOperacionTicketCaja):
  TArray<TDepositoResguardoTicketCaja>;
var
  oContexto: TContextoOperacionTicketCaja;
  oDeposito: TDepositoResguardoTicketCaja;
  oLista: TList<TDepositoResguardoTicketCaja>;
  oQuery: TUniQuery;
begin
  oContexto := AContexto;
  oLista := TList<TDepositoResguardoTicketCaja>.Create;
  try
    oQuery := AbrirConsulta(
      5,
      procedure(AConsulta: TUniQuery)
      begin
        ConfigurarOperacion(AConsulta, oContexto);
      end);
    try
      while not oQuery.Eof do
      begin
        oDeposito.Vendido := oQuery.FieldByName('VENDIDO').AsInteger <> 0;
        oDeposito.CodigoUnidad :=
          oQuery.FieldByName('CODIGO_UNIDAD_DEP').AsString;
        oDeposito.Descripcion :=
          oQuery.FieldByName('DESCRIPCION_ART').AsString;
        oDeposito.CodigoCliente :=
          oQuery.FieldByName('CODIGO_CLI_DEP').AsString;
        oDeposito.TotalPvp :=
          oQuery.FieldByName('TOTAL_PVP').AsCurrency;
        oLista.Add(oDeposito);
        oQuery.Next;
      end;
    finally
      FreeAndNil(oQuery);
    end;
    Result := oLista.ToArray;
  finally
    FreeAndNil(oLista);
  end;
end;

function TRepositorioTicketsCaja.ObtenerTotalPagadoResguardo(
  const AContexto: TContextoOperacionTicketCaja): Currency;
var
  oContexto: TContextoOperacionTicketCaja;
  oQuery: TUniQuery;
begin
  Result := 0;
  oContexto := AContexto;
  oQuery := AbrirConsulta(
    6,
    procedure(AConsulta: TUniQuery)
    begin
      ConfigurarOperacion(AConsulta, oContexto);
    end);
  try
    if not oQuery.IsEmpty then
      Result := oQuery.FieldByName('TOTAL').AsCurrency;
  finally
    FreeAndNil(oQuery);
  end;
end;

function TRepositorioTicketsCaja.ObtenerCabeceraTicket(
  const AContexto: TContextoOperacionTicketCaja):
  TCabeceraTicketCaja;
var
  oContexto: TContextoOperacionTicketCaja;
  oQuery: TUniQuery;
begin
  Result.Encontrada := False;
  oContexto := AContexto;
  oQuery := AbrirConsulta(
    7,
    procedure(AConsulta: TUniQuery)
    begin
      ConfigurarOperacion(AConsulta, oContexto);
    end);
  try
    if not oQuery.IsEmpty then
    begin
      Result.Encontrada := True;
      Result.PdfArchivado :=
        oQuery.FieldByName('PDF_ARCHIVADO').AsInteger <> 0;
      Result.TipoOperacion :=
        oQuery.FieldByName('TIPO_OPERACION_OPCAJA').AsString;
      Result.FechaOperacion :=
        oQuery.FieldByName('FECHA_OPERACION_OPCAJA').AsDateTime;
      Result.InstanteAlta :=
        oQuery.FieldByName('INSTANTE_ALTA_OPCAJA').AsDateTime;
      Result.CodigoEmpleado :=
        oQuery.FieldByName('CODIGO_EMPLEADO_OPCAJA').AsString;
      Result.DiminutivoVendedor :=
        oQuery.FieldByName('DIMINUTIVO_TICKET_EMPL').AsString;
      Result.CodigoClienteOperacion :=
        oQuery.FieldByName('CODIGO_CLI_OPCAJA').AsString;
      Result.Concepto :=
        oQuery.FieldByName(
          'CONCEPTO_GASTO_INGRESO_OPCAJA').AsString;
      Result.ImporteOperacion :=
        oQuery.FieldByName('IMPORTE_TOTAL_OPCAJA').AsCurrency;
      Result.SerieFactura :=
        oQuery.FieldByName('SERIE_FAC').AsString;
      Result.NumeroFactura :=
        oQuery.FieldByName('NUMERO_FAC').AsString;
      Result.FormatoDocumento :=
        oQuery.FieldByName('FORMATO_DOCUMENTO_EMP').AsString;
      Result.TipoFactura := oQuery.FieldByName('TIPO_FAC').AsString;
      Result.NifEmpresaFactura :=
        oQuery.FieldByName('NIF_EMPRESA_FAC').AsString;
      Result.FechaFactura :=
        oQuery.FieldByName('FECHA_FAC').AsDateTime;
      Result.OrigenQr := LeerOrigenQrTicket(oQuery, Result.SerieFactura,
        Result.NumeroFactura);
      Result.ImporteVerifactu :=
        oQuery.FieldByName('TOTAL_BASES_FAC').AsCurrency +
        oQuery.FieldByName('TOTAL_IMPUESTOS_FAC').AsCurrency;
      Result.TotalRetencion :=
        oQuery.FieldByName('TOTAL_RETENCION_FAC').AsCurrency;
      Result.TotalLiquido :=
        oQuery.FieldByName('TOTAL_LIQUIDO_FAC').AsCurrency;
      Result.RazonSocialEmpresa :=
        oQuery.FieldByName('RAZON_SOCIAL_EMPRESA_FAC').AsString;
      Result.DireccionEmpresa :=
        oQuery.FieldByName('DIRECCION1_EMPRESA_FAC').AsString;
      Result.CodigoPostalEmpresa :=
        oQuery.FieldByName('CODIGO_POSTAL_EMPRESA_FAC').AsString;
      Result.PoblacionEmpresa :=
        oQuery.FieldByName('POBLACION_EMPRESA_FAC').AsString;
      Result.MovilEmpresa :=
        oQuery.FieldByName('MOVIL_EMPRESA_FAC').AsString;
      Result.TextoLegalEmpresa :=
        oQuery.FieldByName('TEXTO_LEGAL_EMPRESA_FAC').AsString;
      Result.CodigoClienteFactura :=
        oQuery.FieldByName('CODIGO_CLI_FAC').AsString;
      Result.ClienteImpresion := LeerClienteImpresion(oQuery, '_IMP');
      Result.TotalIvaNormal :=
        oQuery.FieldByName('TOTAL_IVAN_FAC').AsCurrency;
      Result.BaseIvaNormal :=
        oQuery.FieldByName('TOTAL_BASEI_IVAN_FAC').AsCurrency;
      Result.PorcentajeIvaNormal :=
        oQuery.FieldByName('PORCENTAJE_IVAN_FAC').AsFloat;
      Result.TotalIvaReducido :=
        oQuery.FieldByName('TOTAL_IVAR_FAC').AsCurrency;
      Result.BaseIvaReducido :=
        oQuery.FieldByName('TOTAL_BASEI_IVAR_FAC').AsCurrency;
      Result.PorcentajeIvaReducido :=
        oQuery.FieldByName('PORCENTAJE_IVAR_FAC').AsFloat;
      Result.TotalIvaSuperreducido :=
        oQuery.FieldByName('TOTAL_IVAS_FAC').AsCurrency;
      Result.BaseIvaSuperreducido :=
        oQuery.FieldByName('TOTAL_BASEI_IVAS_FAC').AsCurrency;
      Result.PorcentajeIvaSuperreducido :=
        oQuery.FieldByName('PORCENTAJE_IVAS_FAC').AsFloat;
      Result.TotalIvaExento :=
        oQuery.FieldByName('TOTAL_IVAE_FAC').AsCurrency;
      Result.BaseIvaExento :=
        oQuery.FieldByName('TOTAL_BASEI_IVAE_FAC').AsCurrency;
      Result.PorcentajeIvaExento :=
        oQuery.FieldByName('PORCENTAJE_IVAE_FAC').AsFloat;
      Result.TotalReNormal :=
        oQuery.FieldByName('TOTAL_REN_FAC').AsCurrency;
      Result.PorcentajeReNormal :=
        oQuery.FieldByName('PORCENTAJE_REN_FAC').AsFloat;
      Result.TotalReReducido :=
        oQuery.FieldByName('TOTAL_RER_FAC').AsCurrency;
      Result.PorcentajeReReducido :=
        oQuery.FieldByName('PORCENTAJE_RER_FAC').AsFloat;
      Result.TotalReSuperreducido :=
        oQuery.FieldByName('TOTAL_RES_FAC').AsCurrency;
      Result.PorcentajeReSuperreducido :=
        oQuery.FieldByName('PORCENTAJE_RES_FAC').AsFloat;
      Result.TotalReExento :=
        oQuery.FieldByName('TOTAL_REE_FAC').AsCurrency;
      Result.PorcentajeReExento :=
        oQuery.FieldByName('PORCENTAJE_REE_FAC').AsFloat;
    end;
  finally
    FreeAndNil(oQuery);
  end;
end;

// Modo del artículo, solo cuando la línea trae lote (con F-LOTEC aplicado).
function ArticuloEsSerie(AConexion: TUniConnection;
  const AArticulo: string): Boolean;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := AConexion;
    oConsulta.SQL.Text :=
      'SELECT TIPO_TRAZABILIDAD_ART FROM fza_articulos ' +
      'WHERE CODIGO_ART_ART = :ART';
    oConsulta.ParamByName('ART').AsString := AArticulo;
    oConsulta.Open;
    Result := SameText(Trim(oConsulta.Fields[0].AsString), 'SERIE');
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioTicketsCaja.ListarLineasTicket(
  const ASerie, ANumero: string): TArray<TLineaTicketCaja>;
var
  sNumero: string;
  sSerie: string;
  oLinea: TLineaTicketCaja;
  oLista: TList<TLineaTicketCaja>;
  oQuery: TUniQuery;
begin
  sSerie := ASerie;
  sNumero := ANumero;
  oLista := TList<TLineaTicketCaja>.Create;
  try
    oQuery := AbrirConsulta(
      8,
      procedure(AConsulta: TUniQuery)
      begin
        AConsulta.ParamByName('SERIE').AsString := sSerie;
        AConsulta.ParamByName('NRO').AsString := sNumero;
      end);
    try
      while not oQuery.Eof do
      begin
        oLinea := Default(TLineaTicketCaja);
        oLinea.ClaveAgrupacion := ClaveAgrupacionTicket(oQuery);
        oLinea.CodigoUnidad :=
          oQuery.FieldByName('CODIGO_UNIDAD_FACLIN').AsString;
        oLinea.TipoCantidad :=
          oQuery.FieldByName(
            'TIPO_CANTIDAD_ARTICULO_FACLIN').AsString;
        oLinea.Cantidad :=
          oQuery.FieldByName('CANTIDAD_FACLIN').AsFloat;
        oLinea.Total :=
          oQuery.FieldByName('TOTAL_FACLIN').AsCurrency;
        oLinea.TotalBruto := ImporteBrutoLineaTicket(oQuery);
        oLinea.PrecioSalida :=
          oQuery.FieldByName('PRECIO_SALIDA_FACLIN').AsFloat;
        oLinea.PorcentajeDescuento :=
          oQuery.FieldByName('PORCENTAJE_DTO_FACLIN').AsFloat;
        oLinea.ImporteDescuento :=
          oQuery.FieldByName('PRECIO_DTO_FACLIN').AsFloat;
        oLinea.Descripcion :=
          oQuery.FieldByName(
            'DESCRIPCION_ARTICULO_FACLIN').AsString;
        oLinea.Promocion := TextoPromocionLineaTicket(
          oQuery.FieldByName('REGLA_PROMOCION').AsString,
          oQuery.FieldByName('LINEA_FACLIN').AsString, N_CHAR_LIN);
        oLinea.Lote := Trim(oQuery.FieldByName('LOTE_FACLIN').AsString);
        oLinea.FechaCaducidad := 0;
        if not oQuery.FieldByName('FECHA_CADUCIDAD_FACLIN').IsNull then
          oLinea.FechaCaducidad :=
            Trunc(oQuery.FieldByName('FECHA_CADUCIDAD_FACLIN').AsDateTime);
        oLinea.EsSerie := (oLinea.Lote <> '') and
          ActivacionVigente.AlgunModoActivo and
          ArticuloEsSerie(oQuery.Connection,
            oQuery.FieldByName('CODIGO_ART_FACLIN').AsString);
        oLista.Add(oLinea);
        oQuery.Next;
      end;
    finally
      FreeAndNil(oQuery);
    end;
    Result := oLista.ToArray;
  finally
    FreeAndNil(oLista);
  end;
end;

function TRepositorioTicketsCaja.ListarPagosTicket(
  const AContexto: TContextoOperacionTicketCaja):
  TArray<TPagoTicketCaja>;
var
  oContexto: TContextoOperacionTicketCaja;
  oPago: TPagoTicketCaja;
  oLista: TList<TPagoTicketCaja>;
  oQuery: TUniQuery;
begin
  oContexto := AContexto;
  oLista := TList<TPagoTicketCaja>.Create;
  try
    oQuery := AbrirConsulta(
      9,
      procedure(AConsulta: TUniQuery)
      begin
        ConfigurarOperacion(AConsulta, oContexto);
      end);
    try
      while not oQuery.Eof do
      begin
        oPago.CodigoFormaPago :=
          oQuery.FieldByName('CODIGO_FP_CFP').AsString;
        oPago.DescripcionFormaPago :=
          oQuery.FieldByName('DESCRIPCION_FORMA_PAGO_CFP').AsString;
        oPago.ImporteEntregado :=
          oQuery.FieldByName('IMPORTE_ENTREGADO_PAGO').AsCurrency;
        oPago.ImporteCambio :=
          oQuery.FieldByName('IMPORTE_CAMBIO_PAGO').AsCurrency;
        oPago.Referencia :=
          oQuery.FieldByName('REFERENCIA_FACPAG').AsString;
        oLista.Add(oPago);
        oQuery.Next;
      end;
    finally
      FreeAndNil(oQuery);
    end;
    Result := oLista.ToArray;
  finally
    FreeAndNil(oLista);
  end;
end;

function TRepositorioTicketsCaja.ObtenerCarnetTicket(
  const AEmpresa, ASerie, ANumero: string): TResumenCarnetTicket;
begin
  Result := LeerCarnetTicket(FConexion, AEmpresa, ASerie, ANumero);
end;

function TRepositorioTicketsCaja.ListarValesTicket(
  const AContexto: TContextoOperacionTicketCaja):
  TArray<TValeTicketCaja>;
var
  oContexto: TContextoOperacionTicketCaja;
  oVale: TValeTicketCaja;
  Porcentaje: Currency;
  oLista: TList<TValeTicketCaja>;
  oQuery: TUniQuery;
begin
  oContexto := AContexto;
  oLista := TList<TValeTicketCaja>.Create;
  try
    oQuery := AbrirConsulta(
      10,
      procedure(AConsulta: TUniQuery)
      begin
        ConfigurarOperacion(AConsulta, oContexto);
      end);
    try
      while not oQuery.Eof do
      begin
        oVale.Codigo :=
          oQuery.FieldByName('CODIGO_VL').AsString;
        oVale.ImporteNominal :=
          oQuery.FieldByName('IMPORTE_NOMINAL_VL').AsCurrency;
        oVale.Pin := oQuery.FieldByName('PIN_SEGURIDAD_VL').AsString;
        oVale.FamiliaPromocion := oQuery.FieldByName('FAMILIA_VPROM').AsString;
        oVale.PaginaPromocion := oQuery.FieldByName('PAGINA_VPROM').AsString;
        oVale.AnulacionPromocion := oQuery.FieldByName('CONTRAVALE').AsInteger <> 0;
        oVale.ArticulosPromocion :=
          oQuery.FieldByName('ARTICULOS_VPROM').AsString;
        Porcentaje := 0;
        if Assigned(oQuery.FindField('REGLA_VPROM')) then
          Porcentaje := LeerCanje(oQuery.FieldByName('REGLA_VPROM').AsString,
            oVale.FamiliaPromocion);
        DescribirValePromocion(FConexion, oVale.FamiliaPromocion,
          oVale.ArticulosPromocion, oVale.TextoFamilia,
          oVale.TextoArticulos);
        oVale.TextoFamilia := TextoCanje(oVale.TextoFamilia, Porcentaje);
        oLista.Add(oVale);
        oQuery.Next;
      end;
    finally
      FreeAndNil(oQuery);
    end;
    Result := oLista.ToArray;
  finally
    FreeAndNil(oLista);
  end;
end;

function TRepositorioTicketsCaja.ListarCanjesPromocionTicket(
  const AEmpresa, ASerie, ANumero: string): TArray<TCanjePromocionTicketCaja>;
var
  Consulta: TUniQuery;
  Lista: TList<TCanjePromocionTicketCaja>;
  Canje: TCanjePromocionTicketCaja;
begin
  Lista := TList<TCanjePromocionTicketCaja>.Create;
  try
    Consulta := AbrirConsulta(17,
      procedure(AConsulta: TUniQuery)
      begin
        AConsulta.ParamByName('EMP').AsString := AEmpresa;
        AConsulta.ParamByName('SERIE').AsString := ASerie;
        AConsulta.ParamByName('NRO').AsString := ANumero;
      end);
    try
      while not Consulta.Eof do
      begin
        Canje.Codigo := Consulta.FieldByName('CODIGO_VPROM').AsString;
        Canje.Linea := Consulta.FieldByName('LINEA_FACLIN').AsString;
        Canje.Articulo := Consulta.FieldByName('ARTICULO_CANJE').AsString;
        Canje.Descripcion :=
          Consulta.FieldByName('DESCRIPCION_ARTICULO_FACLIN').AsString;
        Lista.Add(Canje);
        Consulta.Next;
      end;
    finally
      Consulta.Free;
    end;
    Result := Lista.ToArray;
  finally
    Lista.Free;
  end;
end;

function TRepositorioTicketsCaja.ObtenerEmpresaRecordatorio(
  const AEmpresa: string): TEmpresaRecordatorioTicketCaja;
var
  sEmpresa: string;
  oQuery: TUniQuery;
begin
  Result.Encontrada := False;
  sEmpresa := AEmpresa;
  oQuery := AbrirConsulta(
    11,
    procedure(AConsulta: TUniQuery)
    begin
      AConsulta.ParamByName('EMP').AsString := sEmpresa;
    end);
  try
    if not oQuery.IsEmpty then
    begin
      Result.Encontrada := True;
      Result.Codigo :=
        oQuery.FieldByName('CODIGO_EMP_EMP').AsString;
      Result.RazonSocial :=
        oQuery.FieldByName('RAZON_SOCIAL_EMP').AsString;
    end;
  finally
    FreeAndNil(oQuery);
  end;
end;

function TRepositorioTicketsCaja.ListarAnticiposRecordatorio(
  const AIdDeposito: string):
  TArray<TAnticipoRecordatorioTicketCaja>;
var
  sIdDeposito: string;
  oAnticipo: TAnticipoRecordatorioTicketCaja;
  oLista: TList<TAnticipoRecordatorioTicketCaja>;
  oQuery: TUniQuery;
begin
  sIdDeposito := AIdDeposito;
  oLista := TList<TAnticipoRecordatorioTicketCaja>.Create;
  try
    oQuery := AbrirConsulta(
      12,
      procedure(AConsulta: TUniQuery)
      begin
        AConsulta.ParamByName('IDDEP').AsString := sIdDeposito;
      end);
    try
      while not oQuery.Eof do
      begin
        oAnticipo.TipoOperacion :=
          oQuery.FieldByName('TIPO_OPERACION_OPCAJA').AsString;
        oAnticipo.Importe :=
          oQuery.FieldByName('IMPORTE_TOTAL_OPCAJA').AsCurrency;
        oAnticipo.FechaOperacion :=
          oQuery.FieldByName('FECHA_OPERACION_OPCAJA').AsDateTime;
        oAnticipo.Empresa :=
          oQuery.FieldByName('CODIGO_EMP_OPCAJA').AsString;
        oAnticipo.Almacen :=
          oQuery.FieldByName('CODIGO_ALM_OPCAJA').AsString;
        oAnticipo.Caja :=
          oQuery.FieldByName('CODIGO_CAJA_OPCAJA').AsString;
        oLista.Add(oAnticipo);
        oQuery.Next;
      end;
    finally
      FreeAndNil(oQuery);
    end;
    Result := oLista.ToArray;
  finally
    FreeAndNil(oLista);
  end;
end;

function TRepositorioTicketsCaja.ListarDepositosPendientesRecordatorio(
  const ACodigoCliente: string):
  TArray<TDepositoPendienteTicketCaja>;
var
  sCodigoCliente: string;
  oDeposito: TDepositoPendienteTicketCaja;
  oLista: TList<TDepositoPendienteTicketCaja>;
  oQuery: TUniQuery;
begin
  sCodigoCliente := ACodigoCliente;
  oLista := TList<TDepositoPendienteTicketCaja>.Create;
  try
    oQuery := AbrirConsulta(
      13,
      procedure(AConsulta: TUniQuery)
      begin
        AConsulta.ParamByName('CLI').AsString := sCodigoCliente;
      end);
    try
      while not oQuery.Eof do
      begin
        oDeposito.IdDeposito :=
          oQuery.FieldByName('ID_DEPOSITO_DEP').AsString;
        oDeposito.CodigoUnidad :=
          oQuery.FieldByName('CODIGO_UNIDAD_DEP').AsString;
        oDeposito.Empresa :=
          oQuery.FieldByName('CODIGO_EMP_DEP').AsString;
        oDeposito.Almacen :=
          oQuery.FieldByName('CODIGO_ALM_DEP').AsString;
        oDeposito.Caja :=
          oQuery.FieldByName('CODIGO_CAJA_DEP').AsString;
        oDeposito.Descripcion :=
          oQuery.FieldByName('DESCRIPCION_ART').AsString;
        oDeposito.PrecioVenta :=
          oQuery.FieldByName('PRECIO_VENTA_DEP').AsCurrency;
        oDeposito.FechaCreacion :=
          oQuery.FieldByName('FECHA_CREACION_DEP').AsDateTime;
        oDeposito.ImporteAnticipo :=
          oQuery.FieldByName('IMPORTE_ANTICIPO_DEP').AsCurrency;
        oDeposito.CantidadPendiente :=
          oQuery.FieldByName('CANTIDAD_PENDIENTE_DEP').AsFloat;
        oDeposito.CodigoCliente :=
          oQuery.FieldByName('CODIGO_CLI_CLI').AsString;
        oDeposito.RazonSocialCliente :=
          oQuery.FieldByName('RAZON_SOCIAL_CLI').AsString;
        oLista.Add(oDeposito);
        oQuery.Next;
      end;
    finally
      FreeAndNil(oQuery);
    end;
    Result := oLista.ToArray;
  finally
    FreeAndNil(oLista);
  end;
end;

function TRepositorioTicketsCaja.ListarPieTicket(
  const AEmpresa: string): TArray<string>;
var
  i: Integer;
  sEmpresa: string;
  oDefinicion: TDefinicionSql;
  oQuery: TUniQuery;
begin
  SetLength(Result, 0);
  sEmpresa := AEmpresa;
  oDefinicion := DefinicionesSql[14];
  oQuery := TUniQuery.Create(nil);
  try
    oQuery.Connection := FConexion;
    if Assigned(FCatalogoSql) then
      oQuery.SQL.Text := FCatalogoSql.Resolver(
        oDefinicion).Texto
    else
      oQuery.SQL.Text := oDefinicion.SqlBase;
    oQuery.Open;
    ValidarCamposResultadoSql(
      oDefinicion,
      oQuery);
    if oQuery.FieldByName('N').AsInteger = 4 then
    begin
      FreeAndNil(oQuery);
      oQuery := AbrirConsulta(
        15,
        procedure(AConsulta: TUniQuery)
        begin
          AConsulta.ParamByName('EMP').AsString := sEmpresa;
        end);
      if not oQuery.IsEmpty then
      begin
        SetLength(Result, 4);
        for i := 1 to Length(Result) do
          Result[i - 1] := Trim(oQuery.FieldByName(
            'TEXTO_PIE_TICKET_CAJA_' + IntToStr(i) + '_EMP').AsString);
      end;
    end;
  finally
    FreeAndNil(oQuery);
  end;
end;

function TRepositorioTicketsCaja.ObtenerApartadoResguardo(
  const AContexto: TContextoOperacionTicketCaja):
  TApartadoResguardoTicketCaja;
var
  oContexto: TContextoOperacionTicketCaja;
  oQuery: TUniQuery;
begin
  Result := Default(TApartadoResguardoTicketCaja);
  oContexto := AContexto;
  oQuery := AbrirConsulta(
    16,
    procedure(AConsulta: TUniQuery)
    begin
      ConfigurarOperacion(AConsulta, oContexto);
    end);
  try
    Result.Encontrado := not oQuery.IsEmpty;
    if Result.Encontrado then
    begin
      Result.NombreContacto :=
        oQuery.FieldByName('NOMBRE_CONTACTO_DEP').AsString;
      Result.TelefonoContacto :=
        oQuery.FieldByName('TELEFONO_CONTACTO_DEP').AsString;
      Result.SerieFactura :=
        oQuery.FieldByName('SERIE_FAC_OPCAJA').AsString;
      Result.NumeroFactura :=
        oQuery.FieldByName('NUMERO_FAC_OPCAJA').AsString;
    end;
  finally
    FreeAndNil(oQuery);
  end;
  // Sin factura (número '0') no hay ticket que buscar ni código que leer.
  if Result.NumeroFactura = '0' then
    Result.NumeroFactura := '';
  Result.CodigoBarras := ObtenerCodigoBarrasTicket(
    Result.SerieFactura,
    Result.NumeroFactura);
end;

function TRepositorioTicketsCaja.ObtenerReferenciaRectificacionTicket(
  const ASerie, ANumero: string): TReferenciaRectificacionTicket;
begin
  Result := LeerReferenciaRectificacionTicket(FConexion, ASerie, ANumero);
end;

function TRepositorioTicketsCaja.ObtenerCodigoBarrasTicket(
  const ASerie, ANumero: string): string;
var
  oQuery: TUniQuery;
begin
  // EAN-13 del ticket ('' si la factura no lo tiene o si la columna
  // aún no existe: script codigo_barras_ticket.sql sin aplicar).
  Result := '';
  if (Trim(ASerie) <> '') and (Trim(ANumero) <> '') then
  begin
    oQuery := TUniQuery.Create(nil);
    try
      oQuery.Connection := FConexion;
      oQuery.SQL.Text :=
        'SELECT COUNT(*) AS N ' +
        '  FROM INFORMATION_SCHEMA.COLUMNS ' +
        ' WHERE TABLE_SCHEMA = DATABASE() ' +
        '   AND TABLE_NAME = ''fza_facturas'' ' +
        '   AND COLUMN_NAME = ''CODIGO_BARRAS_FAC''';
      oQuery.Open;
      if oQuery.FieldByName('N').AsInteger > 0 then
      begin
        oQuery.Close;
        oQuery.SQL.Text :=
          'SELECT CODIGO_BARRAS_FAC ' +
          '  FROM fza_facturas ' +
          ' WHERE SERIE_FAC = :SERIE ' +
          '   AND NUMERO_FAC = :NUMERO';
        oQuery.ParamByName('SERIE').AsString := ASerie;
        oQuery.ParamByName('NUMERO').AsString := ANumero;
        oQuery.Open;
        if not oQuery.IsEmpty then
          Result := Trim(
            oQuery.FieldByName('CODIGO_BARRAS_FAC').AsString);
      end;
    finally
      FreeAndNil(oQuery);
    end;
  end;
end;

end.
