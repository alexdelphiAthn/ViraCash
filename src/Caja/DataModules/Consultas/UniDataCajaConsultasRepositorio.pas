{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataCajaConsultasRepositorio                               }
{    Tipo:       Repositorio                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       30/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Consultas UniDAC utilizadas por la operativa de caja.                     }
{******************************************************************************}
unit UniDataCajaConsultasRepositorio;

interface

uses
  inLibFormatoDocumentoLecturasIntf,
  Data.DB, Uni,
  inLibCatalogoSqlIntf,
  inLibCajaVentaIntf;

type
  TConsultaCaja = class(
    TInterfacedObject,
    IResultadoConsultaCaja)
  private
    FDataSet: TDataSet;
  public
    constructor Create(ADataSet: TDataSet);
    destructor Destroy; override;
    function DataSet: TDataSet;
  end;
  TRepositorioConsultasCaja = class(
    TInterfacedObject,
    IRepositorioConsultasCaja,
    IResolverDocumentoDevolucionCaja,
    IRepositorioArticulosCaja,
    IFormatoDocumentoLecturas)
  private
    FConexion: TUniConnection;
    FCatalogoSql: ICatalogoSql;
    FIncidenciasSql: IRegistroIncidenciasSql;
    function EjecutarConsulta(
      const ADefinicion: TDefinicionSql;
      const ASql: string): IResultadoConsultaCaja;
    function EjecutarConsultarStock(
      const ASql, ACodigoArticulo: string):
      IResultadoConsultaCaja;
    function EjecutarConsultarEmpleados(
      const ASql, AAlmacen: string): IResultadoConsultaCaja;
    function EjecutarBuscarEmpleado(
      const ASql, ATexto, AAlmacen: string;
      out AEmpleado: TEmpleadoCaja): Boolean;
    function EjecutarObtenerCliente(
      const ASql, ACodigo: string;
      out ACliente: TClienteCaja): Boolean;
    function BuscarNumeroFacturaConCeros(
      const ASerie, ANumero: string; AAnchoMaximo: Integer): string;
    function EjecutarConsultarCabeceraFactura(
      const ASql, ASerie, ANumero: string):
      IResultadoConsultaCaja;
    function EjecutarConsultarLineasFactura(
      const ASql, ASerie, ANumero: string):
      IResultadoConsultaCaja;
    function EjecutarConsultarFacturaPorCodigoBarras(
      const ASql, ACodigoBarras: string):
      IResultadoConsultaCaja;
    function EjecutarConsultarFacturaPorOperacion(
      const ASql, AEmpresa, AAlmacen, ACaja,
      ANumeroOperacion: string):
      IResultadoConsultaCaja;
    function EjecutarConsultarVentasOrigenSku(
      const ASql, ASku, AEmpresa, AAlmacen: string;
      AOtrosAlmacenes, AOtrasEmpresas: Boolean): IResultadoConsultaCaja;
    function EjecutarConsultarArticulos(
      const ASql, ATarifa, ATexto: string;
      AFechaTarifa: TDateTime;
      const AAlmacenStock: string;
      ASoloTarifa, AUsarTexto: Boolean): IResultadoConsultaCaja;
    function EjecutarListarNombresAtributosArticulo(
      const ASql, AArticulo: string): TNombresAtributosCaja;
  public
    function ResolverDocumentoDevolucion(const ASerie, ANumero: string;
      ARecogida: Boolean = False): TDocumentoOrigenDevolucionCaja;
    function LeerFormatoEmpresa(const ACodigoEmpresa: string): string;
    function LeerFormatoFactura(const ASerie, ANumero: string): string;
    constructor Create(
      AConexion: TUniConnection;
      const ACatalogoSql: ICatalogoSql = nil;
      const AIncidenciasSql: IRegistroIncidenciasSql = nil);
    class function DefinicionesSql:
      TDefinicionesSql; static;
    function ConsultarStock(
      const ACodigoArticulo: string): IResultadoConsultaCaja;
    function ConsultarClientes: IResultadoConsultaCaja;
    function ConsultarTarifas: IResultadoConsultaCaja;
    function ConsultarEmpleados(
      const AAlmacen: string): IResultadoConsultaCaja;
    function BuscarEmpleado(
      const ATexto, AAlmacen: string;
      out AEmpleado: TEmpleadoCaja): Boolean;
    function ObtenerCliente(
      const ACodigo: string;
      out ACliente: TClienteCaja): Boolean;
    function ConsultarCabeceraFactura(
      const ASerie, ANumero: string): IResultadoConsultaCaja;
    function ConsultarLineasFactura(
      const ASerie, ANumero: string): IResultadoConsultaCaja;
    function ConsultarFacturaPorCodigoBarras(
      const ACodigoBarras: string): IResultadoConsultaCaja;
    function ConsultarFacturaPorOperacion(
      const AEmpresa, AAlmacen, ACaja,
      ANumeroOperacion: string): IResultadoConsultaCaja;
    function ConsultarVentasOrigenSku(
      const ASku, AEmpresa, AAlmacen: string;
      AOtrosAlmacenes, AOtrasEmpresas: Boolean): IResultadoConsultaCaja;
    function ConsultarArticulosIncremental(
      const ATarifa, ATexto: string;
      AFechaTarifa: TDateTime;
      const AAlmacenStock: string = '';
      ASoloTarifa: Boolean = False): IResultadoConsultaCaja;
    function ConsultarArticulosBusqueda(
      const ATarifa: string;
      AFechaTarifa: TDateTime;
      const AAlmacenStock: string = '';
      ASoloTarifa: Boolean = False): IResultadoConsultaCaja;
    function ListarNombresAtributosArticulo(
      const AArticulo: string): TNombresAtributosCaja;
  end;

function CrearRepositorioArticulosCajaUniDAC(
  AConexion: TUniConnection;
  const ACatalogoSql: ICatalogoSql = nil;
  const AIncidenciasSql: IRegistroIncidenciasSql = nil
): IRepositorioArticulosCaja;

// Resuelve únicamente SUSTITUYE. No convierte un ticket retirado en abono.
function ResolverDocumentoDevolucionCajaUniDAC(AConexion: TUniConnection;
  const ASerie, ANumero: string;
  ARecogida: Boolean = False): TDocumentoOrigenDevolucionCaja;

// Copia los datos fiscales del emisor del documento que se rectifica.
procedure CopiarEmisorDevolucionCajaUniDAC(AConexion: TUniConnection;
  const ADocumento: TDocumentoOrigenDevolucionCaja; ACabecera: TDataSet);

implementation

uses
  UniDataEntradaAlbaranVentaRepositorio,
  UniDataFormatoDocumentoRepositorio,
  System.SysUtils, inLibErroresBBDD, inLibMsgCaja,
  inLibCatalogoSqlEjecucion,
  UniDataCatalogoSqlValidacion,
  UniDataStockConsultaRepositorio;

// La entrega y la venta comparten depósito aunque sean tickets distintos.
// Se consulta también al grabar, bajo el bloqueo de la transacción de caja.
procedure ComprobarEntregaApartado(AConexion: TUniConnection;
  var ADocumento: TDocumentoOrigenDevolucionCaja);
var
  Q: TUniQuery;
  Ticket: string;
begin
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := AConexion;
    Q.SQL.Text :=
      'SELECT DISTINCT C.ID_OPCAJA, C.TIPO_OPERACION_OPCAJA, ' +
      ' C.SERIE_FAC_OPCAJA, C.NUMERO_FAC_OPCAJA, ' +
      ' C.IMPORTE_DEVUELTO_ACUM_OPCAJA ' +
      'FROM (SELECT :SERIE AS S, :NUMERO AS N UNION ' +
      ' SELECT SERIE_FAC_ORIGEN_FACREL, NUMERO_FAC_ORIGEN_FACREL ' +
      ' FROM fza_facturas_relaciones WHERE SERIE_FAC_FACREL = :SERIE ' +
      ' AND NUMERO_FAC_FACREL = :NUMERO ' +
      ' AND TIPO_RELACION_FACREL = ''SUSTITUYE'') F ' +
      'JOIN fza_caja_operaciones O ON O.SERIE_FAC_OPCAJA = F.S ' +
      ' AND O.NUMERO_FAC_OPCAJA = F.N AND O.CODIGO_EMP_OPCAJA = :EMP ' +
      'JOIN fza_depositos_cliente D ON D.ID_DEPOSITO_DEP = ' +
      ' O.ID_DEPOSITO_OPCAJA AND D.CODIGO_EMP_DEP = :EMP ' +
      'JOIN fza_caja_operaciones C ON C.ID_DEPOSITO_OPCAJA = ' +
      ' D.ID_DEPOSITO_DEP AND C.CODIGO_EMP_OPCAJA = :EMP ' +
      'WHERE D.ESAPARTADO_DEP = ''S'' AND D.ESTADO_DEP = ''CERRADO'' ' +
      ' AND O.IMPORTE_TOTAL_OPCAJA > 0 AND C.IMPORTE_TOTAL_OPCAJA > 0 ' +
      ' AND ((O.TIPO_OPERACION_OPCAJA IN (''DE'',''CB'') ' +
      ' AND C.TIPO_OPERACION_OPCAJA = ''VE'') OR ' +
      ' (O.TIPO_OPERACION_OPCAJA = ''VE'' ' +
      ' AND C.TIPO_OPERACION_OPCAJA IN (''DE'',''CB'')))';
    if AConexion.InTransaction then
      Q.SQL.Add(' FOR UPDATE');
    Q.ParamByName('SERIE').AsString := ADocumento.Serie;
    Q.ParamByName('NUMERO').AsString := ADocumento.Numero;
    Q.ParamByName('EMP').AsString := ADocumento.Empresa;
    Q.Open;
    while not Q.Eof do
    begin
      if Q.FieldByName('TIPO_OPERACION_OPCAJA').AsString = 'VE' then
      begin
        Ticket := Q.FieldByName('SERIE_FAC_OPCAJA').AsString + '/' +
          Q.FieldByName('NUMERO_FAC_OPCAJA').AsString;
        raise EValidacionBBDD.CreateFmt(SErrorAnticipoConsumidoCaja, [Ticket]);
      end;
      // Entregas reembolsadas por separado con versiones anteriores.
      ADocumento.AnticipoReintegrado := ADocumento.AnticipoReintegrado +
        Q.FieldByName('IMPORTE_DEVUELTO_ACUM_OPCAJA').AsCurrency;
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function LeerDocumentoDevolucion(AConsulta: TUniQuery):
  TDocumentoOrigenDevolucionCaja;
begin
  Result.AnticipoReintegrado := 0;
  Result.Empresa := AConsulta.FieldByName('CODIGO_EMP_FAC').AsString;
  Result.Serie := AConsulta.FieldByName('SERIE_FAC').AsString;
  Result.Numero := AConsulta.FieldByName('NUMERO_FAC').AsString;
  Result.Almacen := AConsulta.FieldByName('CODIGO_ALM_FAC').AsString;
  Result.Tipo := AConsulta.FieldByName('TIPO_FAC').AsString;
  Result.Fase := AConsulta.FieldByName('FASE_FAC').AsString;
end;

function ResolverDocumentoDevolucionCajaUniDAC(AConexion: TUniConnection;
  const ASerie, ANumero: string;
  ARecogida: Boolean): TDocumentoOrigenDevolucionCaja;
var
  Consulta: TUniQuery;
  Origen: TDocumentoOrigenDevolucionCaja;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    Consulta.SQL.Text :=
      'SELECT CODIGO_EMP_FAC, SERIE_FAC, NUMERO_FAC, CODIGO_ALM_FAC, ' +
      ' TIPO_FAC, FASE_FAC FROM fza_facturas ' +
      ' WHERE SERIE_FAC = :SERIE AND NUMERO_FAC = :NUMERO';
    if AConexion.InTransaction then
      Consulta.SQL.Add(' FOR UPDATE');
    Consulta.ParamByName('SERIE').AsString := ASerie;
    Consulta.ParamByName('NUMERO').AsString := ANumero;
    Consulta.Open;
    if Consulta.IsEmpty then
      raise EValidacionBBDD.Create(SErrorFacturaAbonarNoVigente);
    Origen := LeerDocumentoDevolucion(Consulta);
    Consulta.Close;
    Consulta.SQL.Text :=
      'SELECT F.CODIGO_EMP_FAC, F.SERIE_FAC, F.NUMERO_FAC, ' +
      ' F.CODIGO_ALM_FAC, F.TIPO_FAC, F.FASE_FAC ' +
      ' FROM fza_facturas_relaciones R LEFT JOIN fza_facturas F ' +
      ' ON F.SERIE_FAC = R.SERIE_FAC_FACREL ' +
      ' AND F.NUMERO_FAC = R.NUMERO_FAC_FACREL ' +
      ' AND F.CODIGO_EMP_FAC = :EMPRESA ' +
      ' WHERE R.SERIE_FAC_ORIGEN_FACREL = :SERIE ' +
      ' AND R.NUMERO_FAC_ORIGEN_FACREL = :NUMERO ' +
      ' AND R.TIPO_RELACION_FACREL = ''SUSTITUYE''';
    if AConexion.InTransaction then
      Consulta.SQL.Add(' FOR UPDATE');
    Consulta.ParamByName('EMPRESA').AsString := Origen.Empresa;
    Consulta.ParamByName('SERIE').AsString := Origen.Serie;
    Consulta.ParamByName('NUMERO').AsString := Origen.Numero;
    Consulta.Open;
    Result := Origen;
    if not Consulta.IsEmpty then
    begin
      Result := LeerDocumentoDevolucion(Consulta);
      Consulta.Next;
      if not Consulta.Eof or (Result.Numero = '') or
         not SameText(Result.Tipo, 'NORMAL') then
        raise EValidacionBBDD.Create(SErrorFacturaAbonarNoVigente);
    end;
    if (Trim(Result.Fase) = '') or
       SameText(Result.Fase, 'BORRADOR') or
       SameText(Result.Fase, 'ERROR_BORRADOR') or
       SameText(Result.Fase, 'CANCELADA') or
       SameText(Result.Fase, 'SUBSANACION') or
       SameText(Result.Fase, 'SIN_VERIF_ANULADA') or
       SameText(Result.Fase, 'VERIFACTU_ANULADA') or
       SameText(Result.Fase, 'NOVERIFACTU_ANULADA') then
      raise EValidacionBBDD.Create(SErrorFacturaAbonarNoVigente);
    Consulta.Close;
    // F4 puede recoger el resto tras consumir una señal. Rectificar o
    // devolver siempre vuelve a validar el anticipo en modo estricto.
    if not ARecogida or (Result.Serie <> Origen.Serie) or
       (Result.Numero <> Origen.Numero) then
      ComprobarEntregaApartado(AConexion, Result);
  finally
    Consulta.Free;
  end;
end;

procedure CopiarEmisorDevolucionCajaUniDAC(AConexion: TUniConnection;
  const ADocumento: TDocumentoOrigenDevolucionCaja; ACabecera: TDataSet);
const
  CAMPOS_EMISOR =
    'CODIGO_EMP_FAC, NIF_EMPRESA_FAC, RAZON_SOCIAL_EMPRESA_FAC, ' +
    'MOVIL_EMPRESA_FAC, EMAIL_EMPRESA_FAC, DIRECCION1_EMPRESA_FAC, ' +
    'DIRECCION2_EMPRESA_FAC, POBLACION_EMPRESA_FAC, PROVINCIA_EMPRESA_FAC, ' +
    'CODIGO_POSTAL_EMPRESA_FAC, CODIGO_PAI_EMPRESA_FAC, ' +
    'NOMBRE_PAI_EMPRESA_FAC, ESRETENCIONES_EMPRESA_FAC, ' +
    'GRUPO_ZONA_IVA_EMPRESA_FAC';
var
  Consulta: TUniQuery;
  Campo: TField;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    Consulta.SQL.Text := 'SELECT ' + CAMPOS_EMISOR +
      ' FROM fza_facturas WHERE SERIE_FAC = :SERIE AND NUMERO_FAC = :NUMERO';
    Consulta.ParamByName('SERIE').AsString := ADocumento.Serie;
    Consulta.ParamByName('NUMERO').AsString := ADocumento.Numero;
    Consulta.Open;
    if Consulta.IsEmpty or
       (Trim(Consulta.FieldByName('NIF_EMPRESA_FAC').AsString) = '') then
      raise EValidacionBBDD.Create(SErrorEmisorDevolucionCajaIncompleto);
    if not (ACabecera.State in dsEditModes) then
      ACabecera.Edit;
    for Campo in Consulta.Fields do
      ACabecera.FieldByName(Campo.FieldName).Value := Campo.Value;
    ACabecera.Post;
  finally
    Consulta.Free;
  end;
end;

function TRepositorioConsultasCaja.ResolverDocumentoDevolucion(
  const ASerie, ANumero: string;
  ARecogida: Boolean): TDocumentoOrigenDevolucionCaja;
var
  Cabecera: IResultadoConsultaCaja;
begin
  // Conserva la búsqueda con ceros del número escrito por el usuario.
  Cabecera := ConsultarCabeceraFactura(ASerie, ANumero);
  if Cabecera.DataSet.IsEmpty then
    raise EValidacionBBDD.Create(SErrorFacturaAbonarNoVigente);
  Result := ResolverDocumentoDevolucionCajaUniDAC(FConexion,
    Cabecera.DataSet.FieldByName('SERIE_FAC').AsString,
    Cabecera.DataSet.FieldByName('NUMERO_FAC').AsString, ARecogida);
end;

function TRepositorioConsultasCaja.ConsultarTarifas:
  IResultadoConsultaCaja;
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := FConexion;
    Consulta.SQL.Text :=
      'SELECT CODIGO_TAR_ARTTAR AS CODIGO_TAR, ' +
      'NOMBRE_TAR_TAR AS NOMBRE_TAR, ESIMP_INCL_TAR, ' +
      'ESACTIVO_ARTTAR AS ESACTIVO_TAR FROM fza_tarifas ' +
      'ORDER BY ORDEN_TAR, CODIGO_TAR_ARTTAR';
    Consulta.Open;
    Result := TConsultaCaja.Create(Consulta);
    Consulta := nil;
  finally
    Consulta.Free;
  end;
end;

const
  SQL_CONSULTAR_STOCK =
    'CALL PRC_GET_CAJA_STOCK_PIVOTADO(:ARTICULO)';
  SQL_CONSULTAR_CLIENTES =
    'SELECT CODIGO_CLI_CLI AS `Código`, ' +
    'RAZON_SOCIAL_CLI AS `Razón Social`, ' +
    'NIF_CLI AS `NIF Cliente`, ' +
    'MOVIL_CLI AS `Teléfono Cliente`, ' +
    'ESPERMITE_DEUDA_CLI AS `Cuenta Crédito`, ' +
    'TOTAL_LIMITE_CREDITO_CLI AS `Límite Crédito`, ' +
    'TOTAL_DEUDA_CLI AS `Deuda Usada` ' +
    'FROM fza_clientes ' +
    'WHERE ESACTIVO_CLI = ''S'' ' +
    'ORDER BY RAZON_SOCIAL_CLI';
  SQL_CONSULTAR_EMPLEADOS =
    'SELECT E.CODIGO_EMPL AS `Código de Empleado`, ' +
    'COALESCE(NULLIF(TRIM(E.NOMBRE_EMPL), ''''), ' +
    'NULLIF(TRIM(E.DIMINUTIVO_TICKET_EMPL), ''''), E.CODIGO_EMPL) ' +
    'AS `Nombre de Empleado`, ' +
    'COALESCE(NULLIF(TRIM(A.NOMBRE_ALM_ALM), ''''), ' +
    'E.CODIGO_ALM_EMPL) AS `Tienda` ' +
    'FROM fza_empleados E ' +
    'LEFT JOIN fza_almacenes A ON A.CODIGO_ALM_ALM = E.CODIGO_ALM_EMPL ' +
    'WHERE E.ESACTIVO_EMPL = ''S'' ' +
    'AND E.CODIGO_EMPL IS NOT NULL ' +
    // Los de la tienda, los que no tienen ninguna y los de las demás.
    'ORDER BY CASE WHEN E.CODIGO_ALM_EMPL = :ALMACEN THEN 0 ' +
    'WHEN COALESCE(E.CODIGO_ALM_EMPL, '''') = '''' THEN 1 ELSE 2 END, ' +
    'E.CODIGO_EMPL';
  SQL_BUSCAR_EMPLEADO =
    'SELECT CODIGO_EMPL, ' +
    'COALESCE(NULLIF(TRIM(DIMINUTIVO_TICKET_EMPL), ''''), ' +
    'NULLIF(TRIM(NOMBRE_EMPL), ''''), CODIGO_EMPL) ' +
    'AS DIMINUTIVO_TICKET_EMPL ' +
    'FROM fza_empleados ' +
    'WHERE ESACTIVO_EMPL = ''S'' ' +
    'AND CODIGO_EMPL IS NOT NULL ' +
    'AND (CODIGO_EMPL LIKE :TOKEN ' +
    'OR DIMINUTIVO_TICKET_EMPL LIKE :TOKEN) ' +
    'ORDER BY (CONCAT(''%'', CODIGO_EMPL, ''%'') = :TOKEN) DESC, ' +
    '(COALESCE(CODIGO_ALM_EMPL, '''') = :ALMACEN) DESC, ' +
    'CODIGO_EMPL ASC LIMIT 1';
  SQL_OBTENER_CLIENTE =
    'SELECT ESACTIVO_CLI, RAZON_SOCIAL_CLI, NIF_CLI, MOVIL_CLI, ' +
    'EMAIL_CLI, ' +
    'DIRECCION1_CLI, DIRECCION2_CLI, POBLACION_CLI, ' +
    'PROVINCIA_CLI, CODIGO_POSTAL_CLI, CODIGO_PAI_CLI, ' +
    'NOMBRE_PAI_CLI, ESIVA_RECARGO_CLI, ' +
    'CODIGO_OFICINA_CONTABLE_CLI, CODIGO_ORGANO_GESTOR_CLI, ' +
    'CODIGO_UNIDAD_TRAMITADORA_CLI, ESIVA_EXENTO_CLI, ' +
    'ESREGIMENESPECIALAGRICOLA_CLI, ESRETENCIONES_CLI, ' +
    'ESINTRACOMUNITARIO_CLI, CODIGO_FP_CLI, ' +
    'TARIFA_ARTICULO_CLI, ESPERMITE_DEUDA_CLI, ESVARIOS_CLI ' +
    'FROM fza_clientes WHERE CODIGO_CLI_CLI = :CODIGO';
  SQL_CONSULTAR_CABECERA_FACTURA =
    'SELECT * FROM fza_facturas ' +
    'WHERE SERIE_FAC = :SERIE ' +
    'AND NUMERO_FAC = :NUMERO';
  // FZ-998: momento de la venta que se enseña al buscar un ticket. En un
  // documento migrado INSTANTE_ALTA es el de la migración, no el de la
  // venta; entonces vale la fecha de la factura.
  SQL_FECHA_VENTA =
    'CASE WHEN DATE(INSTANTE_ALTA) = DATE(FECHA_FAC) ' +
    'THEN INSTANTE_ALTA ELSE FECHA_FAC END AS INSTANTE_ALTA ';
  // FZ-998: una línea sin SKU ni artículo (texto libre, o el detalle no
  // disponible de una venta migrada) se reconoce por su descripción; si
  // no, tras devolverla se volvía a proponer.
  SQL_MISMA_LINEA_DEVUELTA =
    '   AND (dl.CODIGO_UNIDAD_FACLIN = L.CODIGO_UNIDAD_FACLIN ' +
    '     OR (COALESCE(L.CODIGO_UNIDAD_FACLIN, '''') = '''' ' +
    '       AND COALESCE(L.CODIGO_ART_FACLIN, '''') = '''' ' +
    '       AND COALESCE(dl.CODIGO_UNIDAD_FACLIN, '''') = '''' ' +
    '       AND COALESCE(dl.CODIGO_ART_FACLIN, '''') = '''' ' +
    '       AND COALESCE(dl.DESCRIPCION_ARTICULO_FACLIN, '''') = ' +
    '         COALESCE(L.DESCRIPCION_ARTICULO_FACLIN, ''''))) ';
  // CANTIDAD_DEVUELTA_VENTA (FZ-ISSUE-392): unidades del SKU de la línea
  // ya devueltas de esta venta; la devolución solo carga lo pendiente.
  // Es SQLCantidadDevueltaVenta de UniDataRectificativasSql para
  // (L.SERIE_FAC_FACLIN, L.NUMERO_FAC_FACLIN, L.CODIGO_UNIDAD_FACLIN).
  SQL_CONSULTAR_LINEAS_FACTURA =
    'SELECT L.*, ' +
    '(SELECT COALESCE(-SUM(dl.CANTIDAD_FACLIN), 0) ' +
    ' FROM fza_caja_operaciones dv ' +
    ' JOIN fza_facturas df ' +
    '   ON df.SERIE_FAC = dv.SERIE_FAC_OPCAJA ' +
    '  AND df.NUMERO_FAC = dv.NUMERO_FAC_OPCAJA ' +
    ' JOIN fza_facturas_lineas dl ' +
    '   ON dl.SERIE_FAC_FACLIN = df.SERIE_FAC ' +
    '  AND dl.NUMERO_FAC_FACLIN = df.NUMERO_FAC ' +
    ' WHERE dv.SERIE_REF_ORIGEN_OPCAJA = L.SERIE_FAC_FACLIN ' +
    '   AND dv.NUMERO_REF_ORIGEN_OPCAJA = L.NUMERO_FAC_FACLIN ' +
    '   AND dv.TIPO_OPERACION_OPCAJA = ''DV'' ' +
    SQL_MISMA_LINEA_DEVUELTA +
    '   AND dl.CANTIDAD_FACLIN < 0 ' +
    '   AND COALESCE(df.FASE_FAC, '''') NOT IN (''CANCELADA'', ' +
    '     ''SIN_VERIF_ANULADA'', ''VERIFACTU_ANULADA'', ' +
    '     ''NOVERIFACTU_ANULADA'')) AS CANTIDAD_DEVUELTA_VENTA, ' +
    '(SELECT COALESCE(-SUM(dl.TOTAL_FACLIN), 0) ' +
    ' FROM fza_caja_operaciones dv ' +
    ' JOIN fza_facturas df ' +
    '   ON df.SERIE_FAC = dv.SERIE_FAC_OPCAJA ' +
    '  AND df.NUMERO_FAC = dv.NUMERO_FAC_OPCAJA ' +
    ' JOIN fza_facturas_lineas dl ' +
    '   ON dl.SERIE_FAC_FACLIN = df.SERIE_FAC ' +
    '  AND dl.NUMERO_FAC_FACLIN = df.NUMERO_FAC ' +
    ' WHERE dv.SERIE_REF_ORIGEN_OPCAJA = L.SERIE_FAC_FACLIN ' +
    '   AND dv.NUMERO_REF_ORIGEN_OPCAJA = L.NUMERO_FAC_FACLIN ' +
    '   AND dv.TIPO_OPERACION_OPCAJA = ''DV'' ' +
    SQL_MISMA_LINEA_DEVUELTA +
    '   AND ((L.CODIGO_ART_FACLIN = ''ACUENTA'' ' +
    '       AND dl.CANTIDAD_FACLIN > 0) OR ' +
    '     (COALESCE(L.CODIGO_ART_FACLIN, '''') <> ''ACUENTA'' ' +
    '       AND dl.CANTIDAD_FACLIN < 0)) ' +
    '   AND COALESCE(df.FASE_FAC, '''') NOT IN (''CANCELADA'', ' +
    '     ''SIN_VERIF_ANULADA'', ''VERIFACTU_ANULADA'', ' +
    '     ''NOVERIFACTU_ANULADA'')) AS IMPORTE_DEVUELTO_VENTA ' +
    'FROM fza_facturas_lineas L ' +
    'WHERE L.SERIE_FAC_FACLIN = :SERIE ' +
    'AND L.NUMERO_FAC_FACLIN = :NUMERO ' +
    'ORDER BY L.LINEA_FACLIN';
  SQL_CONSULTAR_FACTURA_COD_BARRAS =
    'SELECT SERIE_FAC, NUMERO_FAC, TIPO_FAC, FECHA_FAC, ' +
    'CODIGO_EMP_FAC, CODIGO_ALM_FAC, CODIGO_CAJA_FAC, ' +
    'NUMERO_OPERACION_FAC, TOTAL_LIQUIDO_FAC, ' + SQL_FECHA_VENTA +
    'FROM fza_facturas ' +
    'WHERE CODIGO_BARRAS_FAC = :CODIGO';
  SQL_CONSULTAR_FACTURA_OPERACION =
    'SELECT SERIE_FAC, NUMERO_FAC, TIPO_FAC, FECHA_FAC, ' +
    'CODIGO_EMP_FAC, CODIGO_ALM_FAC, CODIGO_CAJA_FAC, ' +
    'NUMERO_OPERACION_FAC, TOTAL_LIQUIDO_FAC, ' + SQL_FECHA_VENTA +
    'FROM fza_facturas ' +
    'WHERE CODIGO_EMP_FAC = :EMP ' +
    'AND CODIGO_ALM_FAC = :ALM ' +
    'AND CODIGO_CAJA_FAC = :CAJA ' +
    // El cajero teclea el número sin los ceros del contador
    'AND TRIM(LEADING ''0'' FROM NUMERO_OPERACION_FAC) = ' +
    'TRIM(LEADING ''0'' FROM :OPERACION)';
  SQL_CONSULTAR_VENTAS_ORIGEN_SKU =
    'SELECT f.SERIE_FAC, f.NUMERO_FAC, f.TIPO_FAC, ' +
    'CASE WHEN DATE(f.INSTANTE_ALTA) = DATE(f.FECHA_FAC) ' +
    'THEN f.INSTANTE_ALTA ELSE f.FECHA_FAC END AS INSTANTE_ALTA, ' +
    'f.CODIGO_EMP_FAC, f.CODIGO_ALM_FAC, ' +
    'f.CODIGO_CAJA_FAC, f.NUMERO_OPERACION_FAC, ' +
    'f.TOTAL_LIQUIDO_FAC, SUM(l.CANTIDAD_FACLIN) AS CANTIDAD_FACLIN, ' +
    'SUM(l.TOTAL_FACLIN) AS TOTAL_FACLIN, ' +
    'MAX(l.LOTE_FACLIN) AS LOTE_FACLIN, ' +
    'MAX(l.FECHA_CADUCIDAD_FACLIN) AS FECHA_CADUCIDAD_FACLIN, ' +
    'COUNT(DISTINCT COALESCE(TRIM(l.LOTE_FACLIN), '''')) AS NUM_LOTES ' +
    'FROM fza_facturas_lineas l ' +
    'JOIN fza_facturas f ON f.SERIE_FAC = l.SERIE_FAC_FACLIN ' +
    'AND f.NUMERO_FAC = l.NUMERO_FAC_FACLIN ' +
    'WHERE l.CODIGO_UNIDAD_FACLIN = :SKU ' +
    'AND ((f.CODIGO_EMP_FAC = :EMP ' +
    'AND (f.CODIGO_ALM_FAC = :ALM OR :OTROS_ALM = 1)) ' +
    'OR (:OTRAS_EMP = 1 AND f.CODIGO_EMP_FAC <> :EMP)) ' +
    'AND l.CANTIDAD_FACLIN > 0 ' +
    'AND f.TIPO_FAC IN (''SIMPLIFICADA'', ''NORMAL'') ' +
    'AND f.ESCONSOLIDADA_FAC = ''S'' ' +
    'AND COALESCE(f.FASE_FAC, '''') NOT IN ('''', ''BORRADOR'', ' +
    '''ERROR_BORRADOR'', ''CANCELADA'', ''ANULADA'', ''SUBSANACION'', ' +
    '''SIN_VERIF_ANULADA'', ''VERIFACTU_ANULADA'', ''NOVERIFACTU_ANULADA'') ' +
    'AND EXISTS (SELECT 1 FROM fza_caja_operaciones o ' +
    'WHERE o.CODIGO_EMP_OPCAJA = f.CODIGO_EMP_FAC ' +
    'AND o.CODIGO_ALM_OPCAJA = f.CODIGO_ALM_FAC ' +
    'AND o.CODIGO_CAJA_OPCAJA = f.CODIGO_CAJA_FAC ' +
    'AND o.NUMERO_OPERACION_OPCAJA = f.NUMERO_OPERACION_FAC ' +
    'AND o.TIPO_OPERACION_OPCAJA = ''VE'' ' +
    'AND ((o.SERIE_FAC_OPCAJA = f.SERIE_FAC ' +
    'AND o.NUMERO_FAC_OPCAJA = f.NUMERO_FAC) ' +
    'OR (NULLIF(TRIM(o.SERIE_FAC_OPCAJA), '''') IS NULL ' +
    'AND NULLIF(TRIM(o.NUMERO_FAC_OPCAJA), '''') IS NULL))) ' +
    'AND f.FECHA_FAC >= (CURDATE() - INTERVAL 12 MONTH) ' +
    'GROUP BY f.SERIE_FAC, f.NUMERO_FAC, f.TIPO_FAC, f.FECHA_FAC, ' +
    'f.INSTANTE_ALTA, f.CODIGO_EMP_FAC, f.CODIGO_ALM_FAC, ' +
    'f.CODIGO_CAJA_FAC, f.NUMERO_OPERACION_FAC, f.TOTAL_LIQUIDO_FAC ' +
    'ORDER BY f.INSTANTE_ALTA DESC, f.SERIE_FAC, f.NUMERO_FAC ' +
    'LIMIT 200';
  SQL_FILTRO_ARTICULOS_CAJA =
    'WHERE v.ESACTIVO_ART = ''S'' ' +
    'AND (:SOLO_TARIFA = 0 OR ta.CODIGO_TAR_ARTTAR IS NOT NULL) ' +
    'AND (:ALMACEN_STOCK = '''' OR EXISTS (' +
    'SELECT 1 FROM fza_articulos_skus sk ' +
    'JOIN fza_articulos_stockactual st ' +
    'ON st.CODIGO_UNIDAD_STK = sk.CODIGO_UNIDAD_SKU ' +
    'WHERE sk.CODIGO_ART_SKU = v.CODIGO_ART_ART ' +
    'AND sk.ESACTIVO_SKU = ''S'' ' +
    'AND st.CODIGO_ALM_STK = :ALMACEN_STOCK ' +
    'GROUP BY sk.CODIGO_UNIDAD_SKU HAVING SUM(st.CANTIDAD_STK) > 0)) ';
  SQL_CONSULTAR_ARTICULOS_INCREMENTAL =
    'SELECT DISTINCT v.CODIGO_ART_ART AS INPUT_BUSQUEDA, ' +
    'v.CODIGO_ART_ART AS CODIGO_PADRE, v.DESCRIPCION_ART, ' +
    'p.RAZON_SOCIAL_PRV AS RAZON_SOCIAL_PROVEEDOR, ' +
    'pr.REF_PROVEEDOR_AP AS REF_PROVEEDOR, pv.PV AS TEMPORADA ' +
    SQL_DESDE_BUSQUEDA_VENTA +
    SQL_FILTRO_ARTICULOS_CAJA +
    'AND v.CODIGO_ART_ART LIKE :TOKEN ' +
    'ORDER BY INPUT_BUSQUEDA LIMIT 20';
  SQL_CONSULTAR_ARTICULOS_BUSQUEDA =
    'SELECT DISTINCT v.CODIGO_ART_ART, v.DESCRIPCION_ART, ' +
    'af.DESCRIPCION_FAM, pv.PV AS TEMPORADA, ' +
    'p.RAZON_SOCIAL_PRV AS RAZON_SOCIAL_PROVEEDOR, ' +
    'pr.REF_PROVEEDOR_AP AS REF_PROVEEDOR, ' +
    SQL_TARIFA_BUSQUEDA_VENTA +
    SQL_DESDE_BUSQUEDA_VENTA +
    SQL_FILTRO_ARTICULOS_CAJA +
    'ORDER BY v.CODIGO_ART_ART';
  SQL_LISTAR_NOMBRES_ATRIBUTOS_ARTICULO =
    'SELECT vat.NOMBRE_VA AS NOMBRE_ATRIBUTO ' +
    'FROM fza_articulos a ' +
    'JOIN fza_variaciones_atributos vat ' +
    'ON vat.ID_VAR_VA = a.TIPO_VARIACION_ART ' +
    'WHERE a.CODIGO_ART_ART = :ARTICULO ' +
    'ORDER BY vat.ORDEN_VA LIMIT 5';

function DefinicionConsultarStock: TDefinicionSql;
begin
  Result := CrearDefinicionSql(
    'RepositorioConsultasCaja',
    'ConsultarStock',
    SQL_CONSULTAR_STOCK,
    'ARTICULO',
    'Codigo,Almacen',
    tssCall,
    pesPerfilLecturaConFallback);
end;

function DefinicionConsultarClientes: TDefinicionSql;
begin
  Result := CrearDefinicionSql(
    'RepositorioConsultasCaja',
    'ConsultarClientes',
    SQL_CONSULTAR_CLIENTES,
    '',
    'Código,Razón Social,NIF Cliente,Teléfono Cliente,' +
    'Cuenta Crédito,Límite Crédito,Deuda Usada',
    tssSelect,
    pesPerfilLecturaConFallback);
end;

function DefinicionConsultarEmpleados: TDefinicionSql;
begin
  Result := CrearDefinicionSql(
    'RepositorioConsultasCaja',
    'ConsultarEmpleados',
    SQL_CONSULTAR_EMPLEADOS,
    'ALMACEN',
    'Código de Empleado,Nombre de Empleado,Tienda',
    tssSelect,
    pesPerfilLecturaConFallback);
end;

function DefinicionBuscarEmpleado: TDefinicionSql;
begin
  Result := CrearDefinicionSql(
    'RepositorioConsultasCaja',
    'BuscarEmpleado',
    SQL_BUSCAR_EMPLEADO,
    'TOKEN,ALMACEN',
    'CODIGO_EMPL,DIMINUTIVO_TICKET_EMPL',
    tssSelect,
    pesPerfilLecturaConFallback);
end;

function DefinicionObtenerCliente: TDefinicionSql;
begin
  Result := CrearDefinicionSql(
    'RepositorioConsultasCaja',
    'ObtenerCliente',
    SQL_OBTENER_CLIENTE,
    'CODIGO',
    'RAZON_SOCIAL_CLI,NIF_CLI,MOVIL_CLI,EMAIL_CLI,' +
    'DIRECCION1_CLI,DIRECCION2_CLI,POBLACION_CLI,' +
    'PROVINCIA_CLI,CODIGO_POSTAL_CLI,CODIGO_PAI_CLI,' +
    'NOMBRE_PAI_CLI,ESIVA_RECARGO_CLI,' +
    'CODIGO_OFICINA_CONTABLE_CLI,CODIGO_ORGANO_GESTOR_CLI,' +
    'CODIGO_UNIDAD_TRAMITADORA_CLI,ESIVA_EXENTO_CLI,' +
    'ESREGIMENESPECIALAGRICOLA_CLI,ESRETENCIONES_CLI,' +
    'ESINTRACOMUNITARIO_CLI,CODIGO_FP_CLI,' +
    'TARIFA_ARTICULO_CLI,ESPERMITE_DEUDA_CLI,ESVARIOS_CLI',
    tssSelect,
    pesPerfilLecturaConFallback);
end;

function DefinicionConsultarCabeceraFactura: TDefinicionSql;
begin
  Result := CrearDefinicionSql(
    'RepositorioConsultasCaja',
    'ConsultarCabeceraFactura',
    SQL_CONSULTAR_CABECERA_FACTURA,
    'SERIE,NUMERO',
    'CODIGO_CLI_FAC',
    tssSelect,
    pesPerfilLecturaConFallback);
end;

function DefinicionConsultarLineasFactura: TDefinicionSql;
begin
  Result := CrearDefinicionSql(
    'RepositorioConsultasCaja',
    'ConsultarLineasFactura',
    SQL_CONSULTAR_LINEAS_FACTURA,
    'SERIE,NUMERO',
    'CANTIDAD_FACLIN',
    tssSelect,
    pesPerfilLecturaConFallback);
end;

function DefinicionConsultarFacturaPorCodigoBarras: TDefinicionSql;
begin
  Result := CrearDefinicionSql(
    'RepositorioConsultasCaja',
    'ConsultarFacturaPorCodigoBarras',
    SQL_CONSULTAR_FACTURA_COD_BARRAS,
    'CODIGO',
    'SERIE_FAC,NUMERO_FAC,CODIGO_EMP_FAC,CODIGO_ALM_FAC',
    tssSelect,
    pesPerfilLecturaConFallback);
end;

function DefinicionConsultarFacturaPorOperacion: TDefinicionSql;
begin
  Result := CrearDefinicionSql(
    'RepositorioConsultasCaja',
    'ConsultarFacturaPorOperacion',
    SQL_CONSULTAR_FACTURA_OPERACION,
    'EMP,ALM,CAJA,OPERACION',
    'SERIE_FAC,NUMERO_FAC,CODIGO_EMP_FAC,CODIGO_ALM_FAC',
    tssSelect,
    pesPerfilLecturaConFallback);
end;

function DefinicionConsultarVentasOrigenSku: TDefinicionSql;
begin
  Result := CrearDefinicionSql(
    'RepositorioConsultasCaja',
    'ConsultarVentasOrigenSku',
    SQL_CONSULTAR_VENTAS_ORIGEN_SKU,
    'SKU,EMP,ALM,OTROS_ALM,OTRAS_EMP',
    'SERIE_FAC,NUMERO_FAC,CODIGO_ALM_FAC,INSTANTE_ALTA,' +
    'LOTE_FACLIN,FECHA_CADUCIDAD_FACLIN,NUM_LOTES',
    tssSelect,
    pesPerfilLecturaConFallback);
end;

function DefinicionConsultarArticulosIncremental: TDefinicionSql;
begin
  Result := CrearDefinicionSql(
    'RepositorioConsultasCaja',
    'ConsultarArticulosIncremental',
    SQL_CONSULTAR_ARTICULOS_INCREMENTAL,
    'TARIFA,FECHA_TARIFA,TOKEN,ALMACEN_STOCK,SOLO_TARIFA',
    'INPUT_BUSQUEDA,CODIGO_PADRE,DESCRIPCION_ART',
    tssSelect,
    pesPerfilLecturaConFallback);
end;

function DefinicionConsultarArticulosBusqueda: TDefinicionSql;
begin
  Result := CrearDefinicionSql(
    'RepositorioConsultasCaja',
    'ConsultarArticulosBusqueda',
    SQL_CONSULTAR_ARTICULOS_BUSQUEDA,
    'TARIFA,FECHA_TARIFA,ALMACEN_STOCK,SOLO_TARIFA',
    'CODIGO_ART_ART,DESCRIPCION_ART,DESCRIPCION_FAM',
    tssSelect,
    pesPerfilLecturaConFallback);
end;

function DefinicionListarNombresAtributosArticulo: TDefinicionSql;
begin
  Result := CrearDefinicionSql(
    'RepositorioConsultasCaja',
    'ListarNombresAtributosArticulo',
    SQL_LISTAR_NOMBRES_ATRIBUTOS_ARTICULO,
    'ARTICULO',
    'NOMBRE_ATRIBUTO',
    tssSelect,
    pesPerfilLecturaConFallback);
end;

constructor TConsultaCaja.Create(ADataSet: TDataSet);
begin
  inherited Create;
  FDataSet := ADataSet;
end;

destructor TConsultaCaja.Destroy;
begin
  FreeAndNil(FDataSet);
  inherited;
end;

function TConsultaCaja.DataSet: TDataSet;
begin
  Result := FDataSet;
end;

function TRepositorioConsultasCaja.LeerFormatoEmpresa(
  const ACodigoEmpresa: string): string;
begin
  Result := CrearFormatoDocumentoLecturas(FConexion)
    .LeerFormatoEmpresa(ACodigoEmpresa);
end;

function TRepositorioConsultasCaja.LeerFormatoFactura(
  const ASerie, ANumero: string): string;
begin
  Result := CrearFormatoDocumentoLecturas(FConexion)
    .LeerFormatoFactura(ASerie, ANumero);
end;

constructor TRepositorioConsultasCaja.Create(
  AConexion: TUniConnection;
  const ACatalogoSql: ICatalogoSql;
  const AIncidenciasSql: IRegistroIncidenciasSql);
begin
  inherited Create;
  FConexion := AConexion;
  FCatalogoSql := ACatalogoSql;
  FIncidenciasSql := AIncidenciasSql;
end;

class function TRepositorioConsultasCaja.DefinicionesSql:
  TDefinicionesSql;
begin
  SetLength(Result, 13);
  Result[0] := DefinicionConsultarStock;
  Result[1] := DefinicionConsultarClientes;
  Result[2] := DefinicionConsultarEmpleados;
  Result[3] := DefinicionBuscarEmpleado;
  Result[4] := DefinicionObtenerCliente;
  Result[5] := DefinicionConsultarCabeceraFactura;
  Result[6] := DefinicionConsultarLineasFactura;
  Result[7] := DefinicionConsultarFacturaPorCodigoBarras;
  Result[8] := DefinicionConsultarFacturaPorOperacion;
  Result[9] := DefinicionConsultarVentasOrigenSku;
  Result[10] := DefinicionConsultarArticulosIncremental;
  Result[11] := DefinicionConsultarArticulosBusqueda;
  Result[12] := DefinicionListarNombresAtributosArticulo;
end;

function TRepositorioConsultasCaja.EjecutarConsulta(
  const ADefinicion: TDefinicionSql;
  const ASql: string): IResultadoConsultaCaja;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := ASql;
    oConsulta.Open;
    ValidarCamposResultadoSql(
      ADefinicion,
      oConsulta);
    Result := TConsultaCaja.Create(oConsulta);
    oConsulta := nil;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioConsultasCaja.EjecutarConsultarStock(
  const ASql, ACodigoArticulo: string):
  IResultadoConsultaCaja;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    if not AbrirConsultaStockPorPestanas(
      oConsulta, ACodigoArticulo, False) then
    begin
      oConsulta.SQL.Text := ASql;
      oConsulta.ParamByName('ARTICULO').AsString := ACodigoArticulo;
      oConsulta.Open;
    end;
    ValidarCamposResultadoSql(
      DefinicionConsultarStock,
      oConsulta);
    Result := TConsultaCaja.Create(oConsulta);
    oConsulta := nil;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioConsultasCaja.EjecutarConsultarEmpleados(
  const ASql, AAlmacen: string): IResultadoConsultaCaja;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := ASql;
    oConsulta.ParamByName('ALMACEN').AsString := AAlmacen;
    oConsulta.Open;
    ValidarCamposResultadoSql(DefinicionConsultarEmpleados, oConsulta);
    Result := TConsultaCaja.Create(oConsulta);
    oConsulta := nil;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioConsultasCaja.EjecutarBuscarEmpleado(
  const ASql, ATexto, AAlmacen: string;
  out AEmpleado: TEmpleadoCaja): Boolean;
var
  oConsulta: TUniQuery;
  sToken: string;
begin
  AEmpleado := Default(TEmpleadoCaja);
  sToken := Trim(ATexto);
  Result := sToken <> '';
  if Result then
  begin
    sToken := '%' + sToken + '%';
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := FConexion;
      oConsulta.SQL.Text := ASql;
      oConsulta.ParamByName('TOKEN').AsString := sToken;
      oConsulta.ParamByName('ALMACEN').AsString := AAlmacen;
      oConsulta.Open;
      ValidarCamposResultadoSql(
        DefinicionBuscarEmpleado,
        oConsulta);
      Result := not oConsulta.IsEmpty;
      if Result then
      begin
        AEmpleado.Codigo :=
          oConsulta.FieldByName('CODIGO_EMPL').AsString;
        AEmpleado.Nombre :=
          oConsulta.FieldByName(
            'DIMINUTIVO_TICKET_EMPL').AsString;
      end;
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

function TRepositorioConsultasCaja.EjecutarObtenerCliente(
  const ASql, ACodigo: string;
  out ACliente: TClienteCaja): Boolean;
var
  oConsulta: TUniQuery;
begin
  ACliente := Default(TClienteCaja);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := ASql;
    oConsulta.ParamByName('CODIGO').AsString := ACodigo;
    oConsulta.Open;
    ValidarCamposResultadoSql(
      DefinicionObtenerCliente,
      oConsulta);
    Result := not oConsulta.IsEmpty;
    if Result then
    begin
      ACliente.Codigo := ACodigo;
      ACliente.RazonSocial :=
        oConsulta.FieldByName('RAZON_SOCIAL_CLI').AsString;
      ACliente.Nif :=
        oConsulta.FieldByName('NIF_CLI').AsString;
      ACliente.Movil :=
        oConsulta.FieldByName('MOVIL_CLI').AsString;
      ACliente.Email :=
        oConsulta.FieldByName('EMAIL_CLI').AsString;
      ACliente.Direccion1 :=
        oConsulta.FieldByName('DIRECCION1_CLI').AsString;
      ACliente.Direccion2 :=
        oConsulta.FieldByName('DIRECCION2_CLI').AsString;
      ACliente.Poblacion :=
        oConsulta.FieldByName('POBLACION_CLI').AsString;
      ACliente.Provincia :=
        oConsulta.FieldByName('PROVINCIA_CLI').AsString;
      ACliente.CodigoPostal :=
        oConsulta.FieldByName('CODIGO_POSTAL_CLI').AsString;
      ACliente.CodigoPais :=
        oConsulta.FieldByName('CODIGO_PAI_CLI').AsString;
      ACliente.NombrePais :=
        oConsulta.FieldByName('NOMBRE_PAI_CLI').AsString;
      ACliente.EsIvaRecargo :=
        oConsulta.FieldByName('ESIVA_RECARGO_CLI').AsString;
      ACliente.CodigoOficinaContable :=
        oConsulta.FieldByName(
          'CODIGO_OFICINA_CONTABLE_CLI').AsString;
      ACliente.CodigoOrganoGestor :=
        oConsulta.FieldByName(
          'CODIGO_ORGANO_GESTOR_CLI').AsString;
      ACliente.CodigoUnidadTramitadora :=
        oConsulta.FieldByName(
          'CODIGO_UNIDAD_TRAMITADORA_CLI').AsString;
      ACliente.EsIvaExento :=
        oConsulta.FieldByName('ESIVA_EXENTO_CLI').AsString;
      ACliente.EsRegimenEspecialAgricola :=
        oConsulta.FieldByName(
          'ESREGIMENESPECIALAGRICOLA_CLI').AsString;
      ACliente.EsRetenciones :=
        oConsulta.FieldByName('ESRETENCIONES_CLI').AsString;
      ACliente.EsIntracomunitario :=
        oConsulta.FieldByName(
          'ESINTRACOMUNITARIO_CLI').AsString;
      ACliente.CodigoFormaPago :=
        oConsulta.FieldByName('CODIGO_FP_CLI').AsString;
      ACliente.TarifaArticulo :=
        oConsulta.FieldByName(
          'TARIFA_ARTICULO_CLI').AsString;
      ACliente.EsPermiteDeuda :=
        oConsulta.FieldByName(
          'ESPERMITE_DEUDA_CLI').AsString;
      ACliente.EsClienteVarios :=
        oConsulta.FieldByName('ESVARIOS_CLI').AsString;
      // Los perfiles de consulta anteriores pueden omitir el estado.
      if oConsulta.FindField('ESACTIVO_CLI') = nil then
      begin
        oConsulta.Close;
        oConsulta.SQL.Text := 'SELECT ESACTIVO_CLI FROM fza_clientes ' +
          'WHERE CODIGO_CLI_CLI = :CODIGO';
        oConsulta.ParamByName('CODIGO').AsString := ACodigo;
        oConsulta.Open;
      end;
      ACliente.Inactivo := not SameText(
        oConsulta.FieldByName('ESACTIVO_CLI').AsString, 'S');
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioConsultasCaja.BuscarNumeroFacturaConCeros(
  const ASerie, ANumero: string; AAnchoMaximo: Integer): string;
var
  Consulta: TUniQuery;
  Numero: string;
  Parametros: string;
  Indice: Integer;
  Ancho: Integer;
  EsNumerico: Boolean;
begin
  Result := '';
  Numero := Trim(ANumero);
  EsNumerico := Numero <> '';
  for Indice := 1 to Length(Numero) do
  begin
    EsNumerico := EsNumerico and CharInSet(Numero[Indice], ['0'..'9']);
  end;
  if EsNumerico then
  begin
    while (Length(Numero) > 1) and (Numero[1] = '0') do
    begin
      Delete(Numero, 1, 1);
    end;
    if Length(Numero) <= AAnchoMaximo then
    begin
      Parametros := '';
      for Ancho := Length(Numero) to AAnchoMaximo do
      begin
        if Parametros <> '' then
        begin
          Parametros := Parametros + ', ';
        end;
        Parametros := Parametros + ':N' + IntToStr(Ancho);
      end;
      Consulta := TUniQuery.Create(nil);
      try
        Consulta.Connection := FConexion;
        // Cada candidato mantiene la búsqueda por serie/número indexada.
        // No convierte a entero ni presupone el ancho del contador actual:
        // admite también tickets históricos con otro relleno de ceros.
        Consulta.SQL.Text :=
          'SELECT NUMERO_FAC FROM fza_facturas ' +
          'WHERE SERIE_FAC = :SERIE AND NUMERO_FAC IN (' +
          Parametros + ') LIMIT 2';
        Consulta.ParamByName('SERIE').AsString := Trim(ASerie);
        for Ancho := Length(Numero) to AAnchoMaximo do
        begin
          Consulta.ParamByName('N' + IntToStr(Ancho)).AsString :=
            StringOfChar('0', Ancho - Length(Numero)) + Numero;
        end;
        Consulta.Open;
        // Si hay dos documentos distintos, debe indicarse el número exacto.
        if Consulta.RecordCount = 1 then
        begin
          Result := Consulta.FieldByName('NUMERO_FAC').AsString;
        end;
      finally
        Consulta.Free;
      end;
    end;
  end;
end;

function TRepositorioConsultasCaja.
  EjecutarConsultarCabeceraFactura(
  const ASql, ASerie, ANumero: string):
  IResultadoConsultaCaja;
var
  oConsulta: TUniQuery;
  NumeroGuardado: string;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := ASql;
    oConsulta.ParamByName('SERIE').AsString := Trim(ASerie);
    oConsulta.ParamByName('NUMERO').AsString := Trim(ANumero);
    oConsulta.Open;
    if oConsulta.IsEmpty then
    begin
      NumeroGuardado := BuscarNumeroFacturaConCeros(
        ASerie, ANumero, oConsulta.FieldByName('NUMERO_FAC').Size);
      if NumeroGuardado <> '' then
      begin
        oConsulta.Close;
        oConsulta.ParamByName('NUMERO').AsString := NumeroGuardado;
        oConsulta.Open;
      end;
    end;
    ValidarCamposResultadoSql(
      DefinicionConsultarCabeceraFactura,
      oConsulta);
    Result := TConsultaCaja.Create(oConsulta);
    oConsulta := nil;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioConsultasCaja.
  EjecutarConsultarLineasFactura(
  const ASql, ASerie, ANumero: string):
  IResultadoConsultaCaja;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := ASql;
    oConsulta.ParamByName('SERIE').AsString := ASerie;
    oConsulta.ParamByName('NUMERO').AsString := ANumero;
    oConsulta.Open;
    ValidarCamposResultadoSql(
      DefinicionConsultarLineasFactura,
      oConsulta);
    Result := TConsultaCaja.Create(oConsulta);
    oConsulta := nil;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioConsultasCaja.ConsultarStock(
  const ACodigoArticulo: string): IResultadoConsultaCaja;
var
  oDefinicion: TDefinicionSql;
  oResultado: IResultadoConsultaCaja;
begin
  oDefinicion := DefinicionConsultarStock;
  oResultado := nil;
  EjecutarLecturaSqlConFallback(
    oDefinicion,
    FCatalogoSql,
    procedure(const ASql: string)
    begin
      oResultado := EjecutarConsultarStock(
        ASql,
        ACodigoArticulo);
    end,
    FIncidenciasSql);
  Result := oResultado;
end;

function TRepositorioConsultasCaja.ConsultarClientes:
  IResultadoConsultaCaja;
var
  oDefinicion: TDefinicionSql;
  oResultado: IResultadoConsultaCaja;
begin
  oDefinicion := DefinicionConsultarClientes;
  oResultado := nil;
  EjecutarLecturaSqlConFallback(
    oDefinicion,
    FCatalogoSql,
    procedure(const ASql: string)
    begin
      oResultado := EjecutarConsulta(
        oDefinicion,
        ASql);
    end,
    FIncidenciasSql);
  Result := oResultado;
end;

function TRepositorioConsultasCaja.ConsultarEmpleados(
  const AAlmacen: string): IResultadoConsultaCaja;
var
  oDefinicion: TDefinicionSql;
  oResultado: IResultadoConsultaCaja;
begin
  oDefinicion := DefinicionConsultarEmpleados;
  oResultado := nil;
  EjecutarLecturaSqlConFallback(
    oDefinicion,
    FCatalogoSql,
    procedure(const ASql: string)
    begin
      oResultado := EjecutarConsultarEmpleados(ASql, AAlmacen);
    end,
    FIncidenciasSql);
  Result := oResultado;
end;

function TRepositorioConsultasCaja.BuscarEmpleado(
  const ATexto, AAlmacen: string;
  out AEmpleado: TEmpleadoCaja): Boolean;
var
  bEncontrado: Boolean;
  oDefinicion: TDefinicionSql;
  oEmpleado: TEmpleadoCaja;
begin
  bEncontrado := False;
  oEmpleado := Default(TEmpleadoCaja);
  oDefinicion := DefinicionBuscarEmpleado;
  EjecutarLecturaSqlConFallback(
    oDefinicion,
    FCatalogoSql,
    procedure(const ASql: string)
    begin
      bEncontrado := EjecutarBuscarEmpleado(
        ASql,
        ATexto,
        AAlmacen,
        oEmpleado);
    end,
    FIncidenciasSql);
  AEmpleado := oEmpleado;
  Result := bEncontrado;
end;

function TRepositorioConsultasCaja.ObtenerCliente(
  const ACodigo: string;
  out ACliente: TClienteCaja): Boolean;
var
  bEncontrado: Boolean;
  oCliente: TClienteCaja;
  oDefinicion: TDefinicionSql;
begin
  bEncontrado := False;
  oCliente := Default(TClienteCaja);
  oDefinicion := DefinicionObtenerCliente;
  EjecutarLecturaSqlConFallback(
    oDefinicion,
    FCatalogoSql,
    procedure(const ASql: string)
    begin
      bEncontrado := EjecutarObtenerCliente(
        ASql,
        ACodigo,
        oCliente);
    end,
    FIncidenciasSql);
  ACliente := oCliente;
  Result := bEncontrado;
end;

function TRepositorioConsultasCaja.ConsultarCabeceraFactura(
  const ASerie, ANumero: string): IResultadoConsultaCaja;
var
  oDefinicion: TDefinicionSql;
  oResultado: IResultadoConsultaCaja;
begin
  oDefinicion := DefinicionConsultarCabeceraFactura;
  oResultado := nil;
  EjecutarLecturaSqlConFallback(
    oDefinicion,
    FCatalogoSql,
    procedure(const ASql: string)
    begin
      oResultado := EjecutarConsultarCabeceraFactura(
        ASql,
        ASerie,
        ANumero);
    end,
    FIncidenciasSql);
  Result := oResultado;
end;

function TRepositorioConsultasCaja.ConsultarLineasFactura(
  const ASerie, ANumero: string): IResultadoConsultaCaja;
var
  oDefinicion: TDefinicionSql;
  oResultado: IResultadoConsultaCaja;
begin
  oDefinicion := DefinicionConsultarLineasFactura;
  oResultado := nil;
  EjecutarLecturaSqlConFallback(
    oDefinicion,
    FCatalogoSql,
    procedure(const ASql: string)
    begin
      oResultado := EjecutarConsultarLineasFactura(
        ASql,
        ASerie,
        ANumero);
    end,
    FIncidenciasSql);
  Result := oResultado;
end;

function TRepositorioConsultasCaja.
  EjecutarConsultarFacturaPorCodigoBarras(
  const ASql, ACodigoBarras: string):
  IResultadoConsultaCaja;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := ASql;
    oConsulta.ParamByName('CODIGO').AsString := ACodigoBarras;
    oConsulta.Open;
    ValidarCamposResultadoSql(
      DefinicionConsultarFacturaPorCodigoBarras,
      oConsulta);
    Result := TConsultaCaja.Create(oConsulta);
    oConsulta := nil;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioConsultasCaja.
  EjecutarConsultarFacturaPorOperacion(
  const ASql, AEmpresa, AAlmacen, ACaja,
  ANumeroOperacion: string):
  IResultadoConsultaCaja;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := ASql;
    oConsulta.ParamByName('EMP').AsString := AEmpresa;
    oConsulta.ParamByName('ALM').AsString := AAlmacen;
    oConsulta.ParamByName('CAJA').AsString := ACaja;
    oConsulta.ParamByName('OPERACION').AsString :=
      ANumeroOperacion;
    oConsulta.Open;
    ValidarCamposResultadoSql(
      DefinicionConsultarFacturaPorOperacion,
      oConsulta);
    Result := TConsultaCaja.Create(oConsulta);
    oConsulta := nil;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioConsultasCaja.
  EjecutarConsultarVentasOrigenSku(
  const ASql, ASku, AEmpresa, AAlmacen: string;
  AOtrosAlmacenes, AOtrasEmpresas: Boolean): IResultadoConsultaCaja;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := ASql;
    oConsulta.ParamByName('SKU').AsString := ASku;
    oConsulta.ParamByName('EMP').AsString := AEmpresa;
    oConsulta.ParamByName('ALM').AsString := AAlmacen;
    oConsulta.ParamByName('OTROS_ALM').AsInteger := Ord(AOtrosAlmacenes);
    oConsulta.ParamByName('OTRAS_EMP').AsInteger := Ord(AOtrasEmpresas);
    oConsulta.Open;
    ValidarCamposResultadoSql(
      DefinicionConsultarVentasOrigenSku,
      oConsulta);
    Result := TConsultaCaja.Create(oConsulta);
    oConsulta := nil;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioConsultasCaja.EjecutarConsultarArticulos(
  const ASql, ATarifa, ATexto: string;
  AFechaTarifa: TDateTime;
  const AAlmacenStock: string;
  ASoloTarifa, AUsarTexto: Boolean): IResultadoConsultaCaja;
var
  oConsulta: TUniQuery;
  oDefinicion: TDefinicionSql;
begin
  if AUsarTexto then
  begin
    oDefinicion := DefinicionConsultarArticulosIncremental;
  end
  else
  begin
    oDefinicion := DefinicionConsultarArticulosBusqueda;
  end;
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := ASql;
    oConsulta.ParamByName('TARIFA').AsString := ATarifa;
    oConsulta.ParamByName('FECHA_TARIFA').AsDate := AFechaTarifa;
    oConsulta.ParamByName('ALMACEN_STOCK').AsString := AAlmacenStock;
    oConsulta.ParamByName('SOLO_TARIFA').AsInteger := Ord(ASoloTarifa);
    if AUsarTexto then
    begin
      oConsulta.ParamByName('TOKEN').AsString := '%' + ATexto + '%';
    end;
    oConsulta.Open;
    ValidarCamposResultadoSql(
      oDefinicion,
      oConsulta);
    Result := TConsultaCaja.Create(oConsulta);
    oConsulta := nil;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioConsultasCaja.
  EjecutarListarNombresAtributosArticulo(
  const ASql, AArticulo: string): TNombresAtributosCaja;
var
  iNombre: Integer;
  oConsulta: TUniQuery;
begin
  SetLength(Result, 0);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := ASql;
    oConsulta.ParamByName('ARTICULO').AsString := AArticulo;
    oConsulta.Open;
    ValidarCamposResultadoSql(
      DefinicionListarNombresAtributosArticulo,
      oConsulta);
    while not oConsulta.Eof do
    begin
      iNombre := Length(Result);
      SetLength(Result, iNombre + 1);
      Result[iNombre] :=
        oConsulta.FieldByName('NOMBRE_ATRIBUTO').AsString;
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioConsultasCaja.ConsultarFacturaPorCodigoBarras(
  const ACodigoBarras: string): IResultadoConsultaCaja;
var
  oDefinicion: TDefinicionSql;
  oResultado: IResultadoConsultaCaja;
begin
  oDefinicion := DefinicionConsultarFacturaPorCodigoBarras;
  oResultado := nil;
  EjecutarLecturaSqlConFallback(
    oDefinicion,
    FCatalogoSql,
    procedure(const ASql: string)
    begin
      oResultado := EjecutarConsultarFacturaPorCodigoBarras(
        ASql,
        ACodigoBarras);
    end,
    FIncidenciasSql);
  Result := oResultado;
end;

function TRepositorioConsultasCaja.ConsultarFacturaPorOperacion(
  const AEmpresa, AAlmacen, ACaja,
  ANumeroOperacion: string): IResultadoConsultaCaja;
var
  oDefinicion: TDefinicionSql;
  oResultado: IResultadoConsultaCaja;
begin
  oDefinicion := DefinicionConsultarFacturaPorOperacion;
  oResultado := nil;
  EjecutarLecturaSqlConFallback(
    oDefinicion,
    FCatalogoSql,
    procedure(const ASql: string)
    begin
      oResultado := EjecutarConsultarFacturaPorOperacion(
        ASql,
        AEmpresa,
        AAlmacen,
        ACaja,
        ANumeroOperacion);
    end,
    FIncidenciasSql);
  Result := oResultado;
end;

function TRepositorioConsultasCaja.ConsultarVentasOrigenSku(
  const ASku, AEmpresa, AAlmacen: string;
  AOtrosAlmacenes, AOtrasEmpresas: Boolean): IResultadoConsultaCaja;
var
  oDefinicion: TDefinicionSql;
  oResultado: IResultadoConsultaCaja;
begin
  oDefinicion := DefinicionConsultarVentasOrigenSku;
  oResultado := nil;
  EjecutarLecturaSqlConFallback(
    oDefinicion,
    FCatalogoSql,
    procedure(const ASql: string)
    begin
      oResultado := EjecutarConsultarVentasOrigenSku(
        ASql,
        ASku,
        AEmpresa,
        AAlmacen,
        AOtrosAlmacenes,
        AOtrasEmpresas);
    end,
    FIncidenciasSql);
  Result := oResultado;
end;

function TRepositorioConsultasCaja.ConsultarArticulosIncremental(
  const ATarifa, ATexto: string;
  AFechaTarifa: TDateTime;
  const AAlmacenStock: string;
  ASoloTarifa: Boolean): IResultadoConsultaCaja;
var
  oDefinicion: TDefinicionSql;
  oResultado: IResultadoConsultaCaja;
begin
  oDefinicion := DefinicionConsultarArticulosIncremental;
  oResultado := nil;
  EjecutarLecturaSqlConFallback(
    oDefinicion,
    FCatalogoSql,
    procedure(const ASql: string)
    begin
      oResultado := EjecutarConsultarArticulos(
        ASql,
        ATarifa,
        ATexto,
        AFechaTarifa,
        AAlmacenStock,
        ASoloTarifa,
        True);
    end,
    FIncidenciasSql);
  Result := oResultado;
end;

function TRepositorioConsultasCaja.ConsultarArticulosBusqueda(
  const ATarifa: string;
  AFechaTarifa: TDateTime;
  const AAlmacenStock: string;
  ASoloTarifa: Boolean): IResultadoConsultaCaja;
var
  oDefinicion: TDefinicionSql;
  oResultado: IResultadoConsultaCaja;
begin
  oDefinicion := DefinicionConsultarArticulosBusqueda;
  oResultado := nil;
  EjecutarLecturaSqlConFallback(
    oDefinicion,
    FCatalogoSql,
    procedure(const ASql: string)
    begin
      oResultado := EjecutarConsultarArticulos(
        ASql,
        ATarifa,
        '',
        AFechaTarifa,
        AAlmacenStock,
        ASoloTarifa,
        False);
    end,
    FIncidenciasSql);
  Result := oResultado;
end;

function TRepositorioConsultasCaja.ListarNombresAtributosArticulo(
  const AArticulo: string): TNombresAtributosCaja;
var
  aNombres: TNombresAtributosCaja;
  oDefinicion: TDefinicionSql;
begin
  SetLength(aNombres, 0);
  oDefinicion := DefinicionListarNombresAtributosArticulo;
  EjecutarLecturaSqlConFallback(
    oDefinicion,
    FCatalogoSql,
    procedure(const ASql: string)
    begin
      aNombres := EjecutarListarNombresAtributosArticulo(
        ASql,
        AArticulo);
    end,
    FIncidenciasSql);
  Result := aNombres;
end;

function CrearRepositorioArticulosCajaUniDAC(
  AConexion: TUniConnection;
  const ACatalogoSql: ICatalogoSql;
  const AIncidenciasSql: IRegistroIncidenciasSql
): IRepositorioArticulosCaja;
begin
  Result := TRepositorioConsultasCaja.Create(
    AConexion,
    ACatalogoSql,
    AIncidenciasSql);
end;

end.
