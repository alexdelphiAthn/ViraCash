{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataGarantiasReclamaciones                                 }
{    Tipo:       Data Module                                                   }
{ Versión:       1.2.0                                                         }
{   Fecha:       30/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Ventas - Reclamaciones de garantía por número de serie (F-LOTEC-021):     }
{    lista filtrable, datos de una serie vendida, alta                         }
{    (PRC_FZA_GARANTIAS_ALTA), cambio de estado y sustitución por otra unidad  }
{    (PRC_FZA_GARANTIAS_SUSTITUIR). Desde el 19/10/2026 la consulta principal  }
{    es editable (ficha con cliente, proveedor y las cuatro fases) con         }
{    SQLUpdate propio, y ofrece la lista de proveedores del desplegable.       }
{    Desde el 30/10/2026 también las reparaciones: modalidad, objeto, fase y   }
{    sus datos de pantalla (UniDataReparacionesPantalla).                      }
{******************************************************************************}
unit UniDataGarantiasReclamaciones;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes,
  Data.DB, MemDS, DBAccess, Uni,
  UniDataGen,
  inLibGarantias, inLibGarantiasResguardo, UniDataReparacionesPantalla;

const
  // Columnas de fza_garantias_reclamaciones que se editan en la ficha, en
  // el orden en que las graba SqlActualizacionGarantia.
  COLUMNAS_FICHA_GARANTIA: array[0..47] of string = (
    'MOTIVO_GAR', 'OBSERVACIONES_GAR', 'MODELO_GAR', 'CODIGO_PRV_GAR',
    'NOMBRE_CLIENTE_GAR', 'TELEFONO_CLIENTE_GAR', 'EMAIL_CLIENTE_GAR',
    'DIRECCION_CLIENTE_GAR', 'CODIGO_POSTAL_CLIENTE_GAR',
    'POBLACION_CLIENTE_GAR', 'PROVINCIA_CLIENTE_GAR',
    'FECHA_RECEPCION_GAR', 'MEDIO_RECEPCION_GAR', 'AGENCIA_RECEPCION_GAR',
    'TRACKING_RECEPCION_GAR', 'OBSERVACIONES_RECEPCION_GAR',
    'FECHA_ENVIO_FAB_GAR', 'RMA_GAR', 'DIRECCION_ENVIO_FAB_GAR',
    'AGENCIA_ENVIO_FAB_GAR', 'TRACKING_ENVIO_FAB_GAR',
    'ESINCIDENCIA_ENVIO_FAB_GAR', 'INCIDENCIA_ENVIO_FAB_GAR',
    'RECLAMACION_TRANSPORTE_ENVIO_FAB_GAR',
    'FECHA_RECEPCION_FAB_GAR', 'TRACKING_RECEPCION_FAB_GAR',
    'ESINCIDENCIA_RECEPCION_FAB_GAR', 'INCIDENCIA_RECEPCION_FAB_GAR',
    'RECLAMACION_TRANSPORTE_RECEPCION_FAB_GAR',
    'OBSERVACIONES_RECEPCION_FAB_GAR',
    'FECHA_ENTREGA_CLI_GAR', 'MEDIO_ENTREGA_CLI_GAR',
    'AGENCIA_ENTREGA_CLI_GAR', 'TRACKING_ENTREGA_CLI_GAR',
    'ESINCIDENCIA_ENTREGA_CLI_GAR', 'INCIDENCIA_ENTREGA_CLI_GAR',
    'RECLAMACION_TRANSPORTE_ENTREGA_CLI_GAR',
    // Reparaciones (30/10/2026).
    'DESCRIPCION_OBJETO_GAR', 'REFERENCIA_OBJETO_GAR', 'DETALLES_GAR',
    'FECHA_PREVISTA_GAR', 'SERIE_COBRO_GAR', 'NUMERO_COBRO_GAR',
    'MODALIDAD_GAR', 'MODO_COBRO_GAR', 'CODIGO_CLI_GAR',
    'CODIGO_CLI_PAGADOR_GAR', 'FRANQUICIA_GAR');

type
  TdmGarantiasReclamaciones = class(TdmBase)
    procedure DataModuleCreate(Sender: TObject);
  private
    FProveedores: TUniQuery;
    FdsProveedores: TDataSource;
    FReparaciones: TDatosPantallaReparaciones;
    FMaestro: TDataSource;
    procedure CompletarImpreso(var ADatos: TResguardoGarantia);
    procedure AplicarRepartoImpreso(var ADatos: TResguardoGarantia);
    procedure TrabajosImpreso(var ADatos: TResguardoGarantia);
    procedure ConfigurarConsulta;
    procedure ValidarPagadorTrabajo(DataSet: TDataSet);
  protected
    function FiltroAlmacenUsuario: string;
  private
    procedure TablaGBeforeInsert(DataSet: TDataSet);
    procedure TablaGBeforeDelete(DataSet: TDataSet);
    procedure TablaGAfterPost(DataSet: TDataSet);
    procedure TablaGBeforePost(DataSet: TDataSet);
  public
    // AEstado: un ESTADO_GAR, FILTRO_GARANTIA_PENDIENTES o '' (todas).
    // ATexto: parte de la serie, del SKU, del cliente, del contacto o del
    // RMA; '' = sin filtro.
    // AModalidad: un MODALIDAD_GAR o '' (todas).
    procedure PrepararReparacionPorId(const AId: string);
    procedure AplicarFiltros(const AEstado, ATexto: string;
      const AModalidad: string = '');
    procedure AsignarMaestroCabecera(ADataSource: TDataSource); override;
    // Líneas, liquidaciones, tipos y externos de las reparaciones; se
    // crean la primera vez que se piden, ya con la conexión heredada.
    function Reparaciones: TDatosPantallaReparaciones;
    function UsaCambiosDiferidos: Boolean; override;
    function HayCambiosDiferidosDocumento: Boolean; override;
    procedure AplicarCambiosDiferidos; override;
    procedure ConfirmarCambiosDiferidos; override;
    procedure RestaurarCambiosDiferidos; override;
    procedure CancelarCambiosDiferidosDocumento; override;
    // Proveedores activos para el desplegable de la ficha. Se crea y abre
    // la primera vez que se pide, ya con la conexión heredada.
    function Proveedores: TDataSource;
    function NombreCliente(const ACodigo: string): string;
    function ClientesBusqueda: TUniQuery;
    function LineasDevolucion(out ASerie, ANumero, AEmpresa,
      AAlmacen: string): TArray<string>;
    function DatosResguardo: TResguardoGarantia;
    function DatosImpreso(ATipo: TDocumentoReparacion;
      AMovimiento: Int64 = 0): TResguardoGarantia;
    function OpcionesSerie(const ASerie: string): TArray<TDatosSerieGarantia>;
    function Alta(const ADatos: TDatosSerieGarantia;
      const AMotivo: string; const AAlmacen: string = ''): Int64;
    procedure CambiarEstado(AId: Int64;
      const AEstado, AResolucion, AObservaciones: string;
      AEsReparacion: Boolean = False);
    procedure Sustituir(AId: Int64;
      const ASerieNueva, AAlmacen, AAlmacenTaras: string);
    // Almacén de taras activo de la empresa; primero el hijo de AAlmacen.
    // '' si no hay ninguno.
    function AlmacenTaras(const AAlmacen: string): string;
  end;

// Lista filtrada y ordenada de la rejilla.
function SqlReclamacionesGarantia: string;
// UPDATE de las columnas de la ficha por ID_GAR (parámetros = campos).
function SqlActualizacionGarantia: string;
// Fila completa de una reclamación (:ID_GAR), para refrescar tras grabar.
function SqlRefrescoGarantia: string;
// Fila de PRC_FZA_GARANTIAS_DATOS_SERIE (vacía = no encontrada).
function LeerDatosSerieGarantia(
  AConsulta: TDataSet): TDatosSerieGarantia;

implementation

uses
  inLibDatasets, UniDataProveedoresTexto,
  inLibReparacionesCircuito, inLibMsgReparacionesCircuito,
  UniDataReparacionesFases, UniDataTrabajosCortinas,
  System.Variants, inLibReparaciones, inLibMsgGarantias, inLibMsgReparaciones, inLibErroresBBDD,
  UniDataReparacionesRepositorio, inLibFiltroUsuario,
  inLibReparacionesPagadores;

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

function TdmGarantiasReclamaciones.LineasDevolucion(out ASerie, ANumero,
  AEmpresa, AAlmacen: string): TArray<string>;
var
  oConsulta: TUniQuery;
  i: Integer;
begin
  Result := nil;
  ASerie := '';
  ANumero := '';
  AEmpresa := '';
  AAlmacen := '';
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    oConsulta.SQL.Text :=
      'SELECT DISTINCT V.SERIE_FAC_GARVEN, V.NUMERO_FAC_GARVEN, ' +
      'V.LINEA_FACLIN_GARVEN, F.CODIGO_EMP_FAC, F.CODIGO_ALM_FAC ' +
      'FROM fza_garantias_reclamaciones G ' +
      'JOIN fza_almacenes A ON A.CODIGO_ALM_ALM = G.CODIGO_ALM_GAR ' +
      'JOIN fza_reparaciones_ventas V ON V.ID_GAR_GARVEN = G.ID_GAR ' +
      'AND V.SERIE_FAC_GARVEN = G.SERIE_DOC_VENTA_GAR ' +
      'AND V.NUMERO_FAC_GARVEN = G.NUMERO_DOC_VENTA_GAR ' +
      'JOIN fza_facturas F ON F.SERIE_FAC = V.SERIE_FAC_GARVEN ' +
      'AND F.NUMERO_FAC = V.NUMERO_FAC_GARVEN ' +
      'AND F.CODIGO_EMP_FAC = A.CODIGO_EMP_ALM ' +
      'WHERE G.ID_GAR = :ID ORDER BY V.LINEA_FACLIN_GARVEN';
    oConsulta.ParamByName('ID').AsLargeInt :=
      unqryTablaG.FieldByName('ID_GAR').AsLargeInt;
    oConsulta.Open;
    if oConsulta.IsEmpty then
      raise EArgumentException.Create(SErrorDevolucionArregloSinVenta);
    ASerie := oConsulta.FieldByName('SERIE_FAC_GARVEN').AsString;
    ANumero := oConsulta.FieldByName('NUMERO_FAC_GARVEN').AsString;
    AEmpresa := oConsulta.FieldByName('CODIGO_EMP_FAC').AsString;
    AAlmacen := oConsulta.FieldByName('CODIGO_ALM_FAC').AsString;
    while not oConsulta.Eof do
    begin
      i := Length(Result);
      SetLength(Result, i + 1);
      Result[i] := oConsulta.FieldByName('LINEA_FACLIN_GARVEN').AsString;
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TdmGarantiasReclamaciones.ClientesBusqueda: TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  Result.Connection := unqryTablaG.Connection;
  Result.ReadOnly := True;
  Result.SQL.Text := 'SELECT CODIGO_CLI_CLI, RAZON_SOCIAL_CLI ' +
    'FROM fza_clientes ORDER BY RAZON_SOCIAL_CLI, CODIGO_CLI_CLI';
end;

function TdmGarantiasReclamaciones.NombreCliente(
  const ACodigo: string): string;
var
  oConsulta: TUniQuery;
begin
  Result := '';
  if Trim(ACodigo) <> '' then
  begin
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := unqryTablaG.Connection;
      oConsulta.SQL.Text := 'SELECT RAZON_SOCIAL_CLI FROM fza_clientes ' +
        'WHERE CODIGO_CLI_CLI=:CODIGO';
      oConsulta.ParamByName('CODIGO').AsString := Trim(ACodigo);
      oConsulta.Open;
      if not oConsulta.IsEmpty then
        Result := oConsulta.FieldByName('RAZON_SOCIAL_CLI').AsString;
    finally
      oConsulta.Free;
    end;
  end;
end;

procedure ForceReferenceToClass(C: TClass);
begin
end;

function ColumnasFichaSql: string;
var
  sColumna: string;
begin
  Result := '';
  for sColumna in COLUMNAS_FICHA_GARANTIA do
    Result := Result + ', G.' + sColumna;
end;

// El enlace identifica la línea del arreglo, no las otras prendas del
// ticket. Como en Buscar operaciones, se muestra el nombre de ticket y
// se recurre al empleado de caja si las líneas no lo identifican.
function SqlVendedorVentaReparacion: string;
const
  CODIGO_VENDEDOR =
    'NULLIF(TRIM(L.CODIGO_VENDEDOR_FACLIN), '''')';
  NOMBRE_VENDEDOR =
    'COALESCE(NULLIF(TRIM(E.DIMINUTIVO_TICKET_EMPL), ''''), ' +
    'NULLIF(TRIM(E.NOMBRE_EMPL), ''''), ' +
    CODIGO_VENDEDOR + ')';
  NOMBRE_OPERACION =
    'COALESCE(NULLIF(TRIM(EO.DIMINUTIVO_TICKET_EMPL), ''''), ' +
    'NULLIF(TRIM(EO.NOMBRE_EMPL), ''''), ' +
    'NULLIF(TRIM(O.CODIGO_EMPLEADO_OPCAJA), ''''))';
begin
  Result :=
    'COALESCE((SELECT GROUP_CONCAT(DISTINCT ' + NOMBRE_VENDEDOR +
    ' ORDER BY ' + NOMBRE_VENDEDOR + ' SEPARATOR '', '') ' +
    'FROM fza_reparaciones_ventas V ' +
    'JOIN fza_facturas_lineas L ' +
    'ON L.SERIE_FAC_FACLIN = V.SERIE_FAC_GARVEN ' +
    'AND L.NUMERO_FAC_FACLIN = V.NUMERO_FAC_GARVEN ' +
    'AND L.LINEA_FACLIN = V.LINEA_FACLIN_GARVEN ' +
    'AND L.CODIGO_EMP_FACLIN = ALM_ORIGEN.CODIGO_EMP_ALM ' +
    'LEFT JOIN fza_empleados E ON E.CODIGO_EMPL = ' + CODIGO_VENDEDOR +
    ' WHERE V.ID_GAR_GARVEN = G.ID_GAR ' +
    'AND V.SERIE_FAC_GARVEN = G.SERIE_DOC_VENTA_GAR ' +
    'AND V.NUMERO_FAC_GARVEN = G.NUMERO_DOC_VENTA_GAR), ' +
    '(SELECT GROUP_CONCAT(DISTINCT ' + NOMBRE_OPERACION +
    ' ORDER BY ' + NOMBRE_OPERACION + ' SEPARATOR '', '') ' +
    'FROM fza_caja_operaciones O ' +
    'LEFT JOIN fza_empleados EO ' +
    'ON EO.CODIGO_EMPL = O.CODIGO_EMPLEADO_OPCAJA ' +
    'WHERE O.CODIGO_EMP_OPCAJA = F_VENTA.CODIGO_EMP_FAC ' +
    'AND O.CODIGO_ALM_OPCAJA = F_VENTA.CODIGO_ALM_FAC ' +
    'AND O.CODIGO_CAJA_OPCAJA = F_VENTA.CODIGO_CAJA_FAC ' +
    'AND O.NUMERO_OPERACION_OPCAJA = F_VENTA.NUMERO_OPERACION_FAC ' +
    'AND O.SERIE_FAC_OPCAJA = F_VENTA.SERIE_FAC ' +
    'AND O.NUMERO_FAC_OPCAJA = F_VENTA.NUMERO_FAC), '''')';
end;

// SELECT y JOIN comunes a la lista y al refresco: la reclamación, el
// artículo, el cliente de la venta, el proveedor al que se reclama y la
// fase actual (la última con fecha).
function SqlSeleccionGarantias: string;
begin
  Result :=
    'SELECT G.ID_GAR, G.CODIGO_ALM_GAR, G.NUMERO_ORDEN_GAR, ' +
    SQL_REFERENCIA_ORDEN_REPARACION + ' AS REFERENCIA_ORDEN, ' +
    'G.FECHA_RECLAMACION_GAR, G.LOTE_GAR, ' +
    '       G.CODIGO_ART_GAR, ' +
    '       G.CODIGO_UNIDAD_GAR, COALESCE(A.DESCRIPCION_ART, '''') ' +
    '         AS DESCRIPCION_ART, ' +
    // FZ-ISSUE-602: una venta al contado no tiene cliente que mostrar.
    '       CASE WHEN C.CODIGO_CLI_CLI IS NULL AND ' +
    '                 COALESCE(G.CODIGO_CLI_GAR, '''') IN ('''', ''0'') ' +
    '            THEN '''' ' +
    '            ELSE CONCAT_WS('' - '', G.CODIGO_CLI_GAR, ' +
    '                           C.RAZON_SOCIAL_CLI) END AS CLIENTE, ' +
    '       CONCAT_WS('' '', G.TIPO_DOC_VENTA_GAR, ' +
    '                 CONCAT(G.SERIE_DOC_VENTA_GAR, ''/'', ' +
    '                        G.NUMERO_DOC_VENTA_GAR)) AS VENTA, ' +
    '       ' + SqlVendedorVentaReparacion + ' AS VENDEDOR_VENTA, ' +
    '       G.FECHA_VENTA_GAR, G.FECHA_FIN_GARANTIA_GAR, ' +
    '       IF(G.FECHA_FIN_GARANTIA_GAR >= DATE(G.FECHA_RECLAMACION_GAR), ' +
    '          ''S'', ''N'') AS ESEN_GARANTIA, ' +
    '       G.ESTADO_GAR, COALESCE(G.RESOLUCION_GAR, '''') ' +
    '         AS RESOLUCION_GAR, ' +
    '       COALESCE(G.LOTE_SUSTITUTO_GAR, '''') AS LOTE_SUSTITUTO_GAR, ' +
    '       G.USUARIO_ALTA, G.INSTANTE_ALTA, G.USUARIO_MODIF, ' +
    '       G.INSTANTE_MODIF' + ColumnasFichaSql + ', ' +
    '       CASE WHEN G.FECHA_ENTREGA_CLI_GAR IS NOT NULL THEN ''' +
    FASE_GARANTIA_ENTREGA_CLI + ''' ' +
    '            WHEN G.FECHA_RECEPCION_FAB_GAR IS NOT NULL THEN ''' +
    FASE_GARANTIA_RECEPCION_FAB + ''' ' +
    '            WHEN G.FECHA_ENVIO_FAB_GAR IS NOT NULL THEN ''' +
    FASE_GARANTIA_ENVIO_FAB + ''' ' +
    '            WHEN G.FECHA_RECEPCION_GAR IS NOT NULL THEN ''' +
    FASE_GARANTIA_RECEPCION + ''' ' +
    '            ELSE '''' END AS FASE_GAR, ' +
    '       COALESCE(P.RAZON_SOCIAL_PRV, '''') AS RAZON_SOCIAL_PRV, ' +
    '       P.CONTACTO_PRV, P.TELEFONO_CONTACTO_PRV, P.TELEFONO_PRV, ' +
    '       P.MOVIL_PRV, P.EMAIL_PRV, P.DIRECCION1_PRV, ' +
    '       P.CODIGO_POSTAL_PRV, P.POBLACION_PRV, P.PROVINCIA_PRV, ' +
    '       G.CATEGORIA_GAR, G.CODIGO_GARTIP_GAR, ' +
    '       G.ORIGEN_OBJETO_GAR, G.ESPRESUPUESTO_GAR, ' +
    '       G.TOTAL_PRESUPUESTO_GAR, G.FECHA_PRESUPUESTO_GAR, ' +
    '       G.ESTADO_PRESUPUESTO_GAR, G.FECHA_RESPUESTA_PRESUPUESTO_GAR, ' +
    '       G.ESCOBRADO_GAR, ' +
    '       COALESCE(R.TOTAL_CLIENTE, 0) AS TOTAL_CLIENTE_REP, ' +
    '       COALESCE(R.TOTAL_COSTE, 0) AS TOTAL_COSTE_REP, ' +
    '       TRIM(CONCAT_WS('' '', NULLIF(A.DESCRIPCION_ART, ''''), ' +
    '         G.DESCRIPCION_OBJETO_GAR, G.REFERENCIA_OBJETO_GAR)) ' +
    '         AS OBJETO_REP, ' +
    // La cita describe la fase inicial sin cambiar el circuito de estados.
    '       I.CITA_INSTALACION, ' +
    '       CASE WHEN I.CITA_INSTALACION IS NOT NULL AND ' +
    SQL_CODIGO_FASE_ACTUAL + ' IN (''EN_TALLER'', ''EN_RECEPCION'') ' +
    '       AND ' + SQL_FASE_REPARACION + ' = ''' +
    FASE_REPARACION_RECIBIDO + ''' THEN ''' +
    FASE_REPARACION_INSTALACION + ''' ELSE ' + SQL_FASE_REPARACION +
    '       END AS FASE_REP, ' +
    '       ' + SQL_CODIGO_FASE_ACTUAL + ' AS CODIGO_FASE_ACTUAL, ' +
    '       (SELECT F.DESCRIPCION_GARFA FROM fza_garantias_fases F ' +
    '        WHERE F.CODIGO_GARFA = ' + SQL_CODIGO_FASE_ACTUAL +
    ') AS FASE_ACTUAL ' +
    '  FROM fza_garantias_reclamaciones G ' +
    '  LEFT JOIN (SELECT ID_GAR_GARDET, ' +
    '    MIN(FECHA_CITA_GARDET) AS CITA_INSTALACION ' +
    '    FROM fza_reparaciones_detalles ' +
    '    WHERE CLASE_SERVICIO_GARDET = ''INSTALACION'' ' +
    '    GROUP BY ID_GAR_GARDET) I ON I.ID_GAR_GARDET = G.ID_GAR ' +
    '  LEFT JOIN fza_almacenes ALM_ORIGEN ' +
    '    ON ALM_ORIGEN.CODIGO_ALM_ALM = G.CODIGO_ALM_GAR ' +
    '  LEFT JOIN fza_facturas F_VENTA ' +
    '    ON F_VENTA.SERIE_FAC = G.SERIE_DOC_VENTA_GAR ' +
    '   AND F_VENTA.NUMERO_FAC = G.NUMERO_DOC_VENTA_GAR ' +
    '   AND F_VENTA.CODIGO_EMP_FAC = ALM_ORIGEN.CODIGO_EMP_ALM ' +
    '  LEFT JOIN fza_articulos A ON A.CODIGO_ART_ART = G.CODIGO_ART_GAR ' +
    '  LEFT JOIN fza_clientes C ON C.CODIGO_CLI_CLI = G.CODIGO_CLI_GAR ' +
    '  LEFT JOIN fza_proveedores P ON P.CODIGO_PRV_PRV = G.CODIGO_PRV_GAR ' +
    '  LEFT JOIN ' + SQL_RESUMEN_LINEAS_REPARACION + ' R ' +
    '    ON R.ID_GAR_GARLIN = G.ID_GAR ';
end;

// Las abiertas primero, de la más antigua a la más reciente; después las
// cerradas, de la más reciente a la más antigua.
function SqlReclamacionesGarantia: string;
begin
  Result := SqlSeleccionGarantias +
    ' WHERE (:ESTADO = '''' ' +
    '        OR (:ESTADO = ''' + FILTRO_GARANTIA_PENDIENTES + ''' ' +
    '            AND G.ESTADO_GAR IN (''' + ESTADO_GARANTIA_ABIERTA +
    ''', ''' + ESTADO_GARANTIA_EN_SAT + ''')) ' +
    '        OR G.ESTADO_GAR = :ESTADO) ' +
    '   AND (:TEXTO = '''' OR G.LOTE_GAR LIKE :PATRON ' +
    '        OR G.CODIGO_UNIDAD_GAR LIKE :PATRON ' +
    '        OR G.CODIGO_CLI_GAR LIKE :PATRON ' +
    '        OR C.RAZON_SOCIAL_CLI LIKE :PATRON ' +
    '        OR G.NOMBRE_CLIENTE_GAR LIKE :PATRON ' +
    '        OR G.RMA_GAR LIKE :PATRON ' +
    '        OR G.DESCRIPCION_OBJETO_GAR LIKE :PATRON ' +
    '        OR G.REFERENCIA_OBJETO_GAR LIKE :PATRON ' +
    '        OR G.TELEFONO_CLIENTE_GAR LIKE :PATRON ' +
    '        OR CAST(G.ID_GAR AS CHAR) = :TEXTO ' +
    '        OR ' + SQL_REFERENCIA_ORDEN_REPARACION + ' LIKE :PATRON) ' +
    '   AND (:MODALIDAD = '''' OR G.MODALIDAD_GAR = :MODALIDAD) ' +
    ' ORDER BY G.ESTADO_GAR IN (''' + ESTADO_GARANTIA_ABIERTA + ''', ''' +
    ESTADO_GARANTIA_EN_SAT + ''') DESC, ' +
    '          IF(G.ESTADO_GAR IN (''' + ESTADO_GARANTIA_ABIERTA + ''', ''' +
    ESTADO_GARANTIA_EN_SAT + '''), G.FECHA_RECLAMACION_GAR, NULL), ' +
    '          G.FECHA_RECLAMACION_GAR DESC, G.ID_GAR DESC';
end;

function SqlActualizacionGarantia: string;
var
  sColumna: string;
begin
  Result := 'UPDATE fza_garantias_reclamaciones SET ';
  for sColumna in COLUMNAS_FICHA_GARANTIA do
    Result := Result + sColumna + ' = :' + sColumna + ', ';
  Result := Result +
    'USUARIO_MODIF = :USUARIO_MODIF, INSTANTE_MODIF = NOW() ' +
    'WHERE ID_GAR = :Old_ID_GAR AND (' +
    '(CODIGO_CLI_GAR <=> :CODIGO_CLI_GAR AND ' +
    'CODIGO_CLI_PAGADOR_GAR <=> :CODIGO_CLI_PAGADOR_GAR AND ' +
    'FRANQUICIA_GAR <=> :FRANQUICIA_GAR) OR NOT EXISTS (' +
    'SELECT 1 FROM fza_reparaciones_albaranes V ' +
    'WHERE V.ID_GAR_GARALB=fza_garantias_reclamaciones.ID_GAR) OR (' +
    'COALESCE(CODIGO_CLI_PAGADOR_GAR,'''')='''' ' +
    'AND NULLIF(:CODIGO_CLI_PAGADOR_GAR,'''') IS NOT NULL ' +
    'AND CODIGO_CLI_GAR <=> :CODIGO_CLI_GAR ' +
    'AND FRANQUICIA_GAR <=> :FRANQUICIA_GAR ' +
    'AND NOT EXISTS (SELECT 1 FROM fza_reparaciones_albaranes V ' +
    'LEFT JOIN fza_albaranes D ON D.SERIE_ALB=V.SERIE_GARALB ' +
    'AND D.NUMERO_ALB=V.NUMERO_GARALB ' +
    'WHERE V.ID_GAR_GARALB=fza_garantias_reclamaciones.ID_GAR ' +
    'AND V.TIPO_GARALB=''CL'' ' +
    'AND COALESCE(D.CODIGO_CLI_ALB,'''')<>:CODIGO_CLI_GAR) ' +
    'AND NOT EXISTS (SELECT 1 FROM fza_reparaciones_imputaciones I ' +
    'WHERE I.ID_GAR_RCI=fza_garantias_reclamaciones.ID_GAR ' +
    'AND I.TIPO_RCI=''AS'')))';
end;

function SqlRefrescoGarantia: string;
begin
  Result := SqlSeleccionGarantias + ' WHERE G.ID_GAR = :ID_GAR';
end;

procedure TdmGarantiasReclamaciones.DataModuleCreate(Sender: TObject);
begin
  inherited;
  ConfigurarConsulta;
end;

// La consulta lleva alias y JOIN, así que UniDAC no deduce la tabla a
// grabar: UPDATE y refresco explícitos y campos sin marcar como solo
// lectura (los de las tablas unidas no entran en el UPDATE y la ficha
// los muestra bloqueados).
procedure TdmGarantiasReclamaciones.ConfigurarConsulta;
begin
  unqryTablaG.SQL.Text := SqlReclamacionesGarantia;
  unqryTablaG.SQLUpdate.Text := SqlActualizacionGarantia;
  unqryTablaG.SQLRefresh.Text := SqlRefrescoGarantia;
  unqryTablaG.KeyFields := 'ID_GAR';
  unqryTablaG.ReadOnly := False;
  unqryTablaG.Options.SetFieldsReadOnly := False;
  unqryTablaG.ParamByName('ESTADO').AsString := FILTRO_GARANTIA_PENDIENTES;
  unqryTablaG.ParamByName('TEXTO').AsString := '';
  unqryTablaG.ParamByName('PATRON').AsString := '';
  unqryTablaG.ParamByName('MODALIDAD').AsString := '';
  unqryTablaG.BeforeInsert := TablaGBeforeInsert;
  unqryTablaG.BeforeDelete := TablaGBeforeDelete;
  unqryTablaG.AfterPost := TablaGAfterPost;
  unqryTablaG.BeforePost := TablaGBeforePost;
end;

// El alta necesita la serie leída (artículo, cliente y venta salen del
// histórico): no se inserta una fila vacía desde el navegador.
procedure TdmGarantiasReclamaciones.TablaGBeforeInsert(DataSet: TDataSet);
begin
  NotificarInformacion(SInfoAltaGarantiaDesdeNueva);
  Abort;
end;

procedure TdmGarantiasReclamaciones.TablaGBeforeDelete(DataSet: TDataSet);
begin
  NotificarInformacion(SInfoGarantiaNoSeBorra);
  Abort;
end;

procedure TdmGarantiasReclamaciones.ValidarPagadorTrabajo(DataSet: TDataSet);
var
  oConsulta: TUniQuery;
  sCampo, sCodigo: string;
begin
  RepartirTrabajo(DataSet.FieldByName('TOTAL_CLIENTE_REP').AsCurrency,
    DataSet.FieldByName('FRANQUICIA_GAR').AsCurrency,
    DataSet.FieldByName('CODIGO_CLI_GAR').AsString,
    DataSet.FieldByName('CODIGO_CLI_PAGADOR_GAR').AsString);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    for sCampo in ['CODIGO_CLI_GAR', 'CODIGO_CLI_PAGADOR_GAR'] do
    begin
      sCodigo := Trim(DataSet.FieldByName(sCampo).AsString);
      DataSet.FieldByName(sCampo).AsString := sCodigo;
      if (sCodigo <> '') and (sCodigo <> '0') then
      begin
        oConsulta.Close;
        oConsulta.SQL.Text := 'SELECT 1 FROM fza_clientes ' +
          'WHERE CODIGO_CLI_CLI=:CODIGO';
        oConsulta.ParamByName('CODIGO').AsString := sCodigo;
        oConsulta.Open;
        if oConsulta.IsEmpty then
          raise EValidacionBBDD.Create(SPagadorTrabajoNoValido);
      end;
    end;
    for sCampo in ['CODIGO_CLI_GAR', 'CODIGO_CLI_PAGADOR_GAR',
      'FRANQUICIA_GAR'] do
      if (DataSet.State = dsEdit) and
         (VarToStr(DataSet.FieldByName(sCampo).OldValue) <>
          VarToStr(DataSet.FieldByName(sCampo).Value)) then
      begin
        oConsulta.Close;
        oConsulta.SQL.Text := 'SELECT 1 FROM fza_reparaciones_albaranes ' +
          'WHERE ID_GAR_GARALB=:ID LIMIT 1';
        // Añadir un pagador vacío no cambia las ventas ya emitidas para
        // el titular. No se permite si ya hay documentación de aseguradora.
        if (sCampo = 'CODIGO_CLI_PAGADOR_GAR') and
           (Trim(VarToStr(DataSet.FieldByName(sCampo).OldValue)) = '') and
           (VarToStr(DataSet.FieldByName('CODIGO_CLI_GAR').OldValue) =
            VarToStr(DataSet.FieldByName('CODIGO_CLI_GAR').Value)) and
           (VarToStr(DataSet.FieldByName('FRANQUICIA_GAR').OldValue) =
            VarToStr(DataSet.FieldByName('FRANQUICIA_GAR').Value)) then
        begin
          oConsulta.SQL.Text :=
            'SELECT 1 FROM fza_reparaciones_albaranes V ' +
            'LEFT JOIN fza_albaranes D ON D.SERIE_ALB=V.SERIE_GARALB ' +
            'AND D.NUMERO_ALB=V.NUMERO_GARALB ' +
            'WHERE V.ID_GAR_GARALB=:ID AND V.TIPO_GARALB=''CL'' ' +
            'AND COALESCE(D.CODIGO_CLI_ALB,'''')<>:TITULAR ' +
            'UNION ALL SELECT 1 FROM fza_reparaciones_imputaciones ' +
            'WHERE ID_GAR_RCI=:ID AND TIPO_RCI=''AS'' LIMIT 1';
          oConsulta.ParamByName('TITULAR').AsString :=
            DataSet.FieldByName('CODIGO_CLI_GAR').AsString;
        end;
        oConsulta.ParamByName('ID').AsLargeInt :=
          DataSet.FieldByName('ID_GAR').AsLargeInt;
        oConsulta.Open;
        if not oConsulta.IsEmpty then
          raise EValidacionBBDD.Create(SPagadorTrabajoBloqueado);
      end;
  finally
    oConsulta.Free;
  end;
end;

procedure TdmGarantiasReclamaciones.TablaGBeforePost(DataSet: TDataSet);
var
  oModalidad, oEntrega, oRecepcion, oMotivo: TField;
  sEstado: string;
begin
  inherited unqryTablaGBeforePost(DataSet);
  oEntrega := DataSet.FieldByName('FECHA_ENTREGA_CLI_GAR');
  oRecepcion := DataSet.FieldByName('FECHA_RECEPCION_GAR');
  if not oEntrega.IsNull then
  begin
    if not oRecepcion.IsNull and
      (Trunc(oEntrega.AsDateTime) < Trunc(oRecepcion.AsDateTime)) then
      raise EValidacionBBDD.Create(SErrorEntregaGarantiaAnterior);
    sEstado := DataSet.FieldByName('ESTADO_GAR').AsString;
    if (sEstado <> ESTADO_GARANTIA_RESUELTA) and
      (sEstado <> ESTADO_GARANTIA_RECHAZADA) then
      raise EValidacionBBDD.Create(SErrorEntregaGarantiaPendiente);
  end;
  oMotivo := DataSet.FieldByName('MOTIVO_GAR');
  if (Trim(oMotivo.AsString) = '') and
    (Trim(VarToStr(oMotivo.OldValue)) <> '') then
    raise EValidacionBBDD.Create(SErrorFaltaMotivoGarantia);
  ValidarPagadorTrabajo(DataSet);
  oModalidad := DataSet.FieldByName('MODALIDAD_GAR');
  if not EsModalidadReparacion(oModalidad.AsString) then
    raise EValidacionBBDD.Create(SErrorModalidadReparacion);
  if (DataSet.State = dsEdit) and
     (oModalidad.AsString <> VarToStr(oModalidad.OldValue)) then
  begin
    if DataSet.FieldByName('ESCOBRADO_GAR').AsString = 'S' then
      raise EValidacionBBDD.Create(SModalidadReparacionCobrada);
    if oModalidad.AsString <> MODALIDAD_REPARACION_PAGO then
    begin
      if DataSet.FieldByName('TOTAL_CLIENTE_REP').AsCurrency <> 0 then
        raise EValidacionBBDD.Create(SModalidadReparacionConImporte);
      DataSet.FieldByName('MODO_COBRO_GAR').AsString :=
        COBRO_REPARACION_GRATIS;
    end
    else if DataSet.FieldByName('MODO_COBRO_GAR').AsString =
      COBRO_REPARACION_GRATIS then
      DataSet.FieldByName('MODO_COBRO_GAR').AsString :=
        COBRO_REPARACION_RECOGIDA;
  end;
end;

// Tras grabar se relee la fila: la fase y los datos del proveedor elegido
// vienen calculados o de otra tabla.
procedure TdmGarantiasReclamaciones.TablaGAfterPost(DataSet: TDataSet);
begin
  unqryTablaG.RefreshRecord;
end;

function TdmGarantiasReclamaciones.FiltroAlmacenUsuario: string;
begin
  Result := SqlFiltroOrdenesTrabajo(ContextoSesion, ParametrosApp);
end;

procedure TdmGarantiasReclamaciones.PrepararReparacionPorId(
  const AId: string);
begin
  PrepararBusquedaExterna('ID_GAR', AId);
  // El documento puede estar terminado o fuera de los filtros de la lista.
  unqryTablaG.ParamByName('ESTADO').AsString := '';
  unqryTablaG.ParamByName('TEXTO').AsString := '';
  unqryTablaG.ParamByName('PATRON').AsString := '%';
  unqryTablaG.ParamByName('MODALIDAD').AsString := '';
end;

procedure TdmGarantiasReclamaciones.AplicarFiltros(
  const AEstado, ATexto: string; const AModalidad: string);
begin
  if unqryTablaG.Active then
    unqryTablaG.Close;
  AplicarRestriccionUsuario(FiltroAlmacenUsuario);
  unqryTablaG.ParamByName('ESTADO').AsString := Trim(AEstado);
  unqryTablaG.ParamByName('TEXTO').AsString := Trim(ATexto);
  unqryTablaG.ParamByName('PATRON').AsString := '%' + Trim(ATexto) + '%';
  unqryTablaG.ParamByName('MODALIDAD').AsString := Trim(AModalidad);
  unqryTablaG.Open;
end;

procedure TdmGarantiasReclamaciones.AsignarMaestroCabecera(
  ADataSource: TDataSource);
begin
  inherited;
  FMaestro := ADataSource;
  if Assigned(FReparaciones) then
    FReparaciones.AsignarMaestro(FMaestro);
end;

// FZ-ISSUE-3106. La consulta de tipos pertenece al panel de reparaciones,
// fuera de los datasets que recorre el mantenimiento de la cabecera.
function TdmGarantiasReclamaciones.UsaCambiosDiferidos: Boolean;
begin
  Result := inherited or HayCambiosDiferidosDocumento;
end;

function TdmGarantiasReclamaciones.HayCambiosDiferidosDocumento: Boolean;
begin
  Result := inherited or
    (Assigned(FReparaciones) and FReparaciones.HayCambiosTipos);
end;

procedure TdmGarantiasReclamaciones.AplicarCambiosDiferidos;
begin
  inherited;
  if Assigned(FReparaciones) then
    FReparaciones.AplicarCambiosTipos;
end;

procedure TdmGarantiasReclamaciones.ConfirmarCambiosDiferidos;
begin
  inherited;
  if Assigned(FReparaciones) then
    FReparaciones.ConfirmarCambiosTipos;
end;

procedure TdmGarantiasReclamaciones.RestaurarCambiosDiferidos;
begin
  inherited;
  if Assigned(FReparaciones) then
    FReparaciones.RestaurarCambiosTipos;
end;

procedure TdmGarantiasReclamaciones.CancelarCambiosDiferidosDocumento;
begin
  if Assigned(FReparaciones) and FReparaciones.HayCambiosTipos then
  begin
    FReparaciones.CancelarCambiosTipos;
    CancelarDatasets(Self, unqryTablaG);
  end;
  inherited;
end;

function TdmGarantiasReclamaciones.Reparaciones: TDatosPantallaReparaciones;
begin
  if not Assigned(FReparaciones) then
  begin
    FReparaciones := TDatosPantallaReparaciones.CreateDatos(Self,
      unqryTablaG.Connection, IdentidadSesion.Usuario);
    if Assigned(FMaestro) then
      FReparaciones.AsignarMaestro(FMaestro);
  end;
  Result := FReparaciones;
end;

function TdmGarantiasReclamaciones.Proveedores: TDataSource;
begin
  if not Assigned(FProveedores) then
  begin
    FProveedores := TUniQuery.Create(Self);
    FProveedores.Connection := unqryTablaG.Connection;
    FProveedores.SQL.Text :=
      'SELECT P.CODIGO_PRV_PRV, P.RAZON_SOCIAL_PRV, ' +
      SqlNombreMostradoProveedor('P') + ' AS ' +
      CAMPO_NOMBRE_MOSTRADO_PRV +
      '  FROM fza_proveedores P ' +
      ' WHERE P.ESACTIVO_PRV = ''S'' ' +
      ' ORDER BY ' + CAMPO_NOMBRE_MOSTRADO_PRV +
      ', P.CODIGO_PRV_PRV';
    FProveedores.ReadOnly := True;
    FdsProveedores := TDataSource.Create(Self);
    FdsProveedores.DataSet := FProveedores;
  end;
  if (not FProveedores.Active) and Assigned(FProveedores.Connection) then
    FProveedores.Open;
  Result := FdsProveedores;
end;

function SqlTiendaResguardoGarantia: string;
begin
  Result :=
    'SELECT E.RAZON_SOCIAL_EMP, E.NIF_EMP, E.EMAIL_EMP, ' +
    '       A.NOMBRE_ALM_ALM, K.ATR_CO, K.ATR_TAL, ' +
    '       COALESCE(NULLIF(A.DIRECCION_ALM, ''''), E.DIRECCION1_EMP) ' +
    '         AS DIRECCION, ' +
    '       CONCAT_WS('' '', A.CODIGO_POSTAL_ALM, A.POBLACION_ALM, ' +
    '                 A.PROVINCIA_ALM) AS POBLACION, A.TELEFONO_ALM ' +
    '  FROM fza_garantias_reclamaciones G ' +
    '  JOIN fza_almacenes A ON A.CODIGO_ALM_ALM = G.CODIGO_ALM_GAR ' +
    '  JOIN fza_empresas E ON E.CODIGO_EMP_EMP = A.CODIGO_EMP_ALM ' +
    '  LEFT JOIN vi_articulos_skus_etiquetas K ' +
    '    ON K.CODIGO_UNIDAD_SKU = G.CODIGO_UNIDAD_GAR ' +
    ' WHERE G.ID_GAR = :ID';
end;

function TdmGarantiasReclamaciones.DatosResguardo: TResguardoGarantia;
var
  oConsulta: TUniQuery;
  oDetalles: TDatosTrabajosCortinas;
begin
  Result := Default(TResguardoGarantia);
  if unqryTablaG.IsEmpty then
    raise EValidacionBBDD.Create(SInfoSinReclamacion);
  Result.Numero := unqryTablaG.FieldByName('ID_GAR').AsLargeInt;
  Result.Referencia :=
    unqryTablaG.FieldByName('REFERENCIA_ORDEN').AsString;
  Result.Fecha := unqryTablaG.FieldByName('FECHA_RECLAMACION_GAR').AsDateTime;
  if not unqryTablaG.FieldByName('INSTANTE_ALTA').IsNull and
     (Trunc(Result.Fecha) = Trunc(unqryTablaG.FieldByName(
       'INSTANTE_ALTA').AsDateTime)) then
    Result.Fecha := unqryTablaG.FieldByName('INSTANTE_ALTA').AsDateTime;
  Result.Recepcion := unqryTablaG.FieldByName('FECHA_RECEPCION_GAR').AsDateTime;
  Result.Cliente := unqryTablaG.FieldByName('NOMBRE_CLIENTE_GAR').AsString;
  if Trim(Result.Cliente) = '' then
    Result.Cliente := unqryTablaG.FieldByName('CLIENTE').AsString;
  Result.TelefonoCliente :=
    unqryTablaG.FieldByName('TELEFONO_CLIENTE_GAR').AsString;
  Result.Articulo := unqryTablaG.FieldByName('CODIGO_ART_GAR').AsString;
  Result.Descripcion := unqryTablaG.FieldByName('DESCRIPCION_ART').AsString;
  Result.Modelo := unqryTablaG.FieldByName('MODELO_GAR').AsString;
  Result.Serie := unqryTablaG.FieldByName('LOTE_GAR').AsString;
  Result.Motivo := unqryTablaG.FieldByName('MOTIVO_GAR').AsString;
  Result.Observaciones :=
    unqryTablaG.FieldByName('OBSERVACIONES_RECEPCION_GAR').AsString;
  Result.Medio := unqryTablaG.FieldByName('MEDIO_RECEPCION_GAR').AsString;
  Result.DocumentoVenta := unqryTablaG.FieldByName('VENTA').AsString;
  Result.FechaVenta := unqryTablaG.FieldByName('FECHA_VENTA_GAR').AsDateTime;
  Result.FinGarantia :=
    unqryTablaG.FieldByName('FECHA_FIN_GARANTIA_GAR').AsDateTime;
  Result.EnGarantia :=
    unqryTablaG.FieldByName('ESEN_GARANTIA').AsString = 'S';
  Result.Modalidad := unqryTablaG.FieldByName('MODALIDAD_GAR').AsString;
  Result.Objeto := unqryTablaG.FieldByName('OBJETO_REP').AsString;
  Result.Detalles := unqryTablaG.FieldByName('DETALLES_GAR').AsString;
  Result.FechaPrevista :=
    unqryTablaG.FieldByName('FECHA_PREVISTA_GAR').AsDateTime;
  Result.ModoCobro := unqryTablaG.FieldByName('MODO_COBRO_GAR').AsString;
  Result.Importe :=
    unqryTablaG.FieldByName('TOTAL_CLIENTE_REP').AsCurrency;
  Result.EsCobrado := unqryTablaG.FieldByName('ESCOBRADO_GAR').AsString = 'S';
  if unqryTablaG.FieldByName('ESPRESUPUESTO_GAR').AsString = 'S' then
    Result.Presupuesto :=
      unqryTablaG.FieldByName('TOTAL_PRESUPUESTO_GAR').AsCurrency;
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    oConsulta.SQL.Text := SqlTiendaResguardoGarantia;
    oConsulta.ParamByName('ID').AsLargeInt := Result.Numero;
    oConsulta.Open;
    if oConsulta.IsEmpty then
      raise EValidacionBBDD.Create(SErrorTiendaResguardo);
    Result.Sku := unqryTablaG.FieldByName('CODIGO_UNIDAD_GAR').AsString;
    Result.Color := oConsulta.FieldByName('ATR_CO').AsString;
    Result.Talla := oConsulta.FieldByName('ATR_TAL').AsString;
    Result.Empresa := oConsulta.FieldByName('RAZON_SOCIAL_EMP').AsString;
    Result.Nif := oConsulta.FieldByName('NIF_EMP').AsString;
    Result.Tienda := oConsulta.FieldByName('NOMBRE_ALM_ALM').AsString;
    Result.DireccionTienda := oConsulta.FieldByName('DIRECCION').AsString;
    Result.PoblacionTienda := oConsulta.FieldByName('POBLACION').AsString;
    Result.TelefonoTienda := oConsulta.FieldByName('TELEFONO_ALM').AsString;
    Result.EmailEmpresa := oConsulta.FieldByName('EMAIL_EMP').AsString;
  finally
    FreeAndNil(oConsulta);
  end;
  CompletarImpreso(Result);
  TrabajosImpreso(Result);
  AplicarRepartoImpreso(Result);
  oDetalles := TDatosTrabajosCortinas.Create(unqryTablaG.Connection);
  try
    oDetalles.CompletarResguardo(Result.Numero,Result);
  finally
    FreeAndNil(oDetalles);
  end;
end;

function TdmGarantiasReclamaciones.DatosImpreso(
  ATipo: TDocumentoReparacion; AMovimiento: Int64): TResguardoGarantia;
var
  oConsulta: TUniQuery;
begin
  Result := DatosResguardo;
  // Una etiqueta nueva no reutiliza el tracking de un envío anterior.
  // Agencia, fecha y tracking se obtienen del seguimiento seleccionado.
  if ATipo in [drFabricante, drCliente] then
    Result.Fecha := Date;
  if AMovimiento > 0 then
  begin
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := unqryTablaG.Connection;
      oConsulta.SQL.Text :=
        'SELECT INSTANTE_GARMOV, AGENCIA_GARMOV, TRACKING_GARMOV, ' +
        '       OBJETO_GARMOV ' +
        '  FROM fza_garantias_movimientos ' +
        ' WHERE ID_GARMOV = :MOVIMIENTO AND ID_GAR_GARMOV = :ID';
      oConsulta.ParamByName('MOVIMIENTO').AsLargeInt := AMovimiento;
      oConsulta.ParamByName('ID').AsLargeInt := Result.Numero;
      oConsulta.Open;
      if oConsulta.IsEmpty then
        raise EValidacionBBDD.Create(SMovimientoAnteriorInvalido);
      Result.Movimiento := AMovimiento;
      Result.Fecha := oConsulta.FieldByName('INSTANTE_GARMOV').AsDateTime;
      Result.Agencia := oConsulta.FieldByName('AGENCIA_GARMOV').AsString;
      Result.Seguimiento := oConsulta.FieldByName('TRACKING_GARMOV').AsString;
      Result.Objeto := oConsulta.FieldByName('OBJETO_GARMOV').AsString;
    finally
      oConsulta.Free;
    end;
  end;
end;

procedure TdmGarantiasReclamaciones.CompletarImpreso(
  var ADatos: TResguardoGarantia);
begin
  ADatos.DireccionCliente :=
    unqryTablaG.FieldByName('DIRECCION_CLIENTE_GAR').AsString;
  ADatos.PoblacionCliente := Trim(
    unqryTablaG.FieldByName('CODIGO_POSTAL_CLIENTE_GAR').AsString + ' ' +
    unqryTablaG.FieldByName('POBLACION_CLIENTE_GAR').AsString + ' ' +
    unqryTablaG.FieldByName('PROVINCIA_CLIENTE_GAR').AsString);
  ADatos.EmailCliente :=
    unqryTablaG.FieldByName('EMAIL_CLIENTE_GAR').AsString;
  ADatos.Fabricante := unqryTablaG.FieldByName('RAZON_SOCIAL_PRV').AsString;
  ADatos.DireccionFabricante :=
    unqryTablaG.FieldByName('DIRECCION_ENVIO_FAB_GAR').AsString;
  if (Trim(ADatos.DireccionFabricante) = '') and
     (Trim(unqryTablaG.FieldByName('DIRECCION1_PRV').AsString) <> '') then
    ADatos.DireccionFabricante :=
      unqryTablaG.FieldByName('DIRECCION1_PRV').AsString + sLineBreak +
      unqryTablaG.FieldByName('CODIGO_POSTAL_PRV').AsString + ' ' +
      unqryTablaG.FieldByName('POBLACION_PRV').AsString + ' ' +
      unqryTablaG.FieldByName('PROVINCIA_PRV').AsString;
  ADatos.TelefonoFabricante :=
    unqryTablaG.FieldByName('TELEFONO_PRV').AsString;
  ADatos.EmailFabricante := unqryTablaG.FieldByName('EMAIL_PRV').AsString;
  ADatos.Rma := unqryTablaG.FieldByName('RMA_GAR').AsString;
  ADatos.Entrega :=
    unqryTablaG.FieldByName('FECHA_ENTREGA_CLI_GAR').AsDateTime;
  ADatos.Resolucion := unqryTablaG.FieldByName('RESOLUCION_GAR').AsString;
  ADatos.Intervencion :=
    unqryTablaG.FieldByName('OBSERVACIONES_RECEPCION_FAB_GAR').AsString;
  ADatos.SerieSustituta :=
    unqryTablaG.FieldByName('LOTE_SUSTITUTO_GAR').AsString;
  if unqryTablaG.FieldByName('NUMERO_COBRO_GAR').AsString <> '' then
    ADatos.DocumentoCobro :=
      unqryTablaG.FieldByName('SERIE_COBRO_GAR').AsString + '/' +
      unqryTablaG.FieldByName('NUMERO_COBRO_GAR').AsString;
  ADatos.EstadoPresupuesto :=
    unqryTablaG.FieldByName('ESTADO_PRESUPUESTO_GAR').AsString;
end;

procedure TdmGarantiasReclamaciones.AplicarRepartoImpreso(
  var ADatos: TResguardoGarantia);
var
  aReparto: TArray<TRepartoConceptoOrden>;
  i: Integer;
begin
  if FReparaciones.Circuito.Gestionada(ADatos.Numero) then
  begin
    ADatos.Importe := FReparaciones.Circuito.Cierre.ImporteCliente(
      ADatos.Numero);
    ADatos.EsCobrado := FReparaciones.Circuito.Cierre.SaldoCliente(
      ADatos.Numero)<=0;
    aReparto := FReparaciones.Circuito.Cobertura.Reparto(ADatos.Numero);
    if Length(aReparto)<>Length(ADatos.Trabajos) then
      raise EArgumentException.Create(SCircuitoConflicto);
    for i := 0 to High(aReparto) do
      ADatos.Trabajos[i].Importe := aReparto[i].Cliente;
  end;
end;

procedure TdmGarantiasReclamaciones.TrabajosImpreso(
  var ADatos: TResguardoGarantia);
var
  oConsulta: TUniQuery;
  iLinea: Integer;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    oConsulta.SQL.Text :=
      'SELECT DESCRIPCION_GARLIN, CANTIDAD_GARLIN, ' +
      '       CANTIDAD_GARLIN * PRECIO_CLIENTE_GARLIN AS IMPORTE, ' +
      '       FECHA_FIN_GARLIN ' +
      '  FROM fza_garantias_lineas ' +
      ' WHERE ID_GAR_GARLIN = :ID ORDER BY LINEA_GARLIN';
    oConsulta.ParamByName('ID').AsLargeInt := ADatos.Numero;
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      iLinea := Length(ADatos.Trabajos);
      SetLength(ADatos.Trabajos, iLinea + 1);
      ADatos.Trabajos[iLinea].Descripcion :=
        oConsulta.FieldByName('DESCRIPCION_GARLIN').AsString;
      ADatos.Trabajos[iLinea].Cantidad :=
        oConsulta.FieldByName('CANTIDAD_GARLIN').AsFloat;
      ADatos.Trabajos[iLinea].Importe :=
        oConsulta.FieldByName('IMPORTE').AsCurrency;
      ADatos.Trabajos[iLinea].Terminado :=
        not oConsulta.FieldByName('FECHA_FIN_GARLIN').IsNull;
      oConsulta.Next;
    end;
  finally
    oConsulta.Free;
  end;
end;

function LeerDatosSerieGarantia(
  AConsulta: TDataSet): TDatosSerieGarantia;
begin
  Result := Default(TDatosSerieGarantia);
  Result.Encontrada := not AConsulta.IsEmpty;
  if Result.Encontrada then
  begin
    Result.Sku := AConsulta.FieldByName('CODIGO_UNIDAD_LOT').AsString;
    Result.Serie := AConsulta.FieldByName('LOTE_LOT').AsString;
    Result.Articulo := AConsulta.FieldByName('CODIGO_ART_SKU').AsString;
    Result.Descripcion := AConsulta.FieldByName('DESCRIPCION_ART').AsString;
    Result.TieneMeses :=
      AConsulta.FieldByName('MESES_GARANTIA_ART').AsInteger > 0;
    Result.MesesGarantia :=
      AConsulta.FieldByName('MESES_GARANTIA_ART').AsInteger;
    Result.Vendida := not AConsulta.FieldByName('FECHA_VENTA').IsNull;
    Result.TipoDocVenta := AConsulta.FieldByName('TIPO_DOC_VENTA').AsString;
    Result.SerieDocVenta :=
      AConsulta.FieldByName('SERIE_DOC_VENTA').AsString;
    Result.NumeroDocVenta :=
      AConsulta.FieldByName('NUMERO_DOC_VENTA').AsString;
    Result.FechaVenta := AConsulta.FieldByName('FECHA_VENTA').AsDateTime;
    Result.Cliente := AConsulta.FieldByName('CODIGO_CLI').AsString;
    Result.RazonSocialCliente :=
      AConsulta.FieldByName('RAZON_SOCIAL_CLI').AsString;
    Result.FechaFinGarantia :=
      AConsulta.FieldByName('FECHA_FIN_GARANTIA').AsDateTime;
    Result.EnGarantia :=
      AConsulta.FieldByName('ESEN_GARANTIA').AsString = 'S';
    Result.Devuelta := AConsulta.FieldByName('ESDEVUELTA').AsString = 'S';
    Result.AlmacenStock :=
      AConsulta.FieldByName('CODIGO_ALM_STOCK').AsString;
    Result.AlmacenVenta :=
      AConsulta.FieldByName('CODIGO_ALM_VENTA').AsString;
    Result.ReclamacionesAbiertas :=
      AConsulta.FieldByName('RECLAMACIONES_ABIERTAS').AsInteger;
  end;
end;

// A diferencia de la consulta de una serie, un lote puede tener varios
// SKU y varias ventas por SKU. Conservar también los SKU sin venta.
function TdmGarantiasReclamaciones.OpcionesSerie(
  const ASerie: string): TArray<TDatosSerieGarantia>;
var
  oConsulta: TUniQuery;
  i: Integer;
begin
  Result := nil;
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    oConsulta.SQL.Text :=
      'SELECT DISTINCT L.CODIGO_UNIDAD_LOT, ' +
      'L.LOTE_LOT, ' +
      'K.CODIGO_ART_SKU, ' +
      'A.DESCRIPCION_ART, ' +
      'A.MESES_GARANTIA_ART, ' +
      'V.TIPO_DOC_MOV AS TIPO_DOC_VENTA, ' +
      'V.SERIE_DOC_MOV AS SERIE_DOC_VENTA, ' +
      'V.NUMERO_DOC_MOV AS NUMERO_DOC_VENTA, ' +
      'DATE(V.FECHA_MOV) AS FECHA_VENTA, ' +
      'COALESCE(NULLIF(FS.CODIGO_CLI_FAC, ''''), ' +
      'NULLIF(V.CODIGO_CLI_MOV, '''')) AS CODIGO_CLI, ' +
      'C.RAZON_SOCIAL_CLI, ' +
      'V.CODIGO_ALM_MOV AS CODIGO_ALM_VENTA, ' +
      'IF(V.NUMERO_MOV IS NULL OR A.MESES_GARANTIA_ART IS NULL, NULL, ' +
      'DATE(V.FECHA_MOV) + INTERVAL A.MESES_GARANTIA_ART MONTH) ' +
      'AS FECHA_FIN_GARANTIA, ' +
      'IF(V.NUMERO_MOV IS NOT NULL AND A.MESES_GARANTIA_ART IS NOT NULL ' +
      'AND DATE(V.FECHA_MOV) + INTERVAL A.MESES_GARANTIA_ART MONTH ' +
      '>= CURDATE(), ''S'', ''N'') AS ESEN_GARANTIA, ' +
      'IF(EXISTS ( ' +
      'SELECT 1 ' +
      'FROM fza_movimientos_almacen D ' +
      'WHERE D.CODIGO_UNIDAD_MOV = L.CODIGO_UNIDAD_LOT ' +
      'AND D.LOTE_MOV = L.LOTE_LOT ' +
      'AND D.ESACTIVO_MOV = ''S'' ' +
      'AND D.TIPO_MOV = ''E'' ' +
      'AND D.TIPO_DOC_MOV IN (''VE'', ''FC'', ''AV'') ' +
      'AND D.FECHA_MOV >= V.FECHA_MOV), ''S'', ''N'') AS ESDEVUELTA, ' +
      '(SELECT MIN(S.CODIGO_ALM_STK) ' +
      'FROM fza_articulos_stockactual S ' +
      'WHERE S.CODIGO_UNIDAD_STK = L.CODIGO_UNIDAD_LOT ' +
      'AND S.LOTE_STK = L.LOTE_LOT ' +
      'AND S.CANTIDAD_STK > 0) AS CODIGO_ALM_STOCK, ' +
      '(SELECT COUNT(*) ' +
      'FROM fza_garantias_reclamaciones G ' +
      'WHERE G.LOTE_GAR = L.LOTE_LOT ' +
      'AND G.CODIGO_UNIDAD_GAR = L.CODIGO_UNIDAD_LOT ' +
      'AND G.ESTADO_GAR IN (''ABIERTA'', ''EN_SAT'')) ' +
      'AS RECLAMACIONES_ABIERTAS ' +
      'FROM fza_articulos_lotes L ' +
      'LEFT JOIN fza_articulos_skus K ' +
      'ON K.CODIGO_UNIDAD_SKU = L.CODIGO_UNIDAD_LOT ' +
      'LEFT JOIN fza_articulos A ' +
      'ON A.CODIGO_ART_ART = K.CODIGO_ART_SKU ' +
      'LEFT JOIN fza_movimientos_almacen V ' +
      'ON V.CODIGO_UNIDAD_MOV = L.CODIGO_UNIDAD_LOT ' +
      'AND V.LOTE_MOV = L.LOTE_LOT ' +
      'AND V.ESACTIVO_MOV = ''S'' AND V.TIPO_MOV = ''S'' ' +
      'AND V.TIPO_DOC_MOV IN (''VE'', ''FC'', ''AV'') ' +
      'LEFT JOIN fza_facturas_relaciones FR ' +
      'ON FR.ID_FACREL = ( ' +
      'SELECT MAX(R.ID_FACREL) ' +
      'FROM fza_facturas_relaciones R ' +
      'JOIN fza_facturas FN ' +
      'ON FN.SERIE_FAC = R.SERIE_FAC_FACREL ' +
      'AND FN.NUMERO_FAC = R.NUMERO_FAC_FACREL ' +
      'WHERE V.TIPO_DOC_MOV IN (''VE'', ''FC'') ' +
      'AND R.SERIE_FAC_ORIGEN_FACREL = V.SERIE_DOC_MOV ' +
      'AND R.NUMERO_FAC_ORIGEN_FACREL = V.NUMERO_DOC_MOV ' +
      'AND R.TIPO_RELACION_FACREL = ''SUSTITUYE'' ' +
      'AND FN.CODIGO_EMP_FAC = V.CODIGO_EMP_MOV ' +
      'AND COALESCE(FN.FASE_FAC, '''') NOT IN ( ' +
      '''BORRADOR'', ''ERROR_BORRADOR'', ''CANCELADA'', ' +
      '''SIN_VERIF_ANULADA'', ' +
      '''VERIFACTU_ANULADA'', ''NOVERIFACTU_ANULADA'')) ' +
      'LEFT JOIN fza_facturas FS ' +
      'ON FS.SERIE_FAC = FR.SERIE_FAC_FACREL ' +
      'AND FS.NUMERO_FAC = FR.NUMERO_FAC_FACREL ' +
      'LEFT JOIN fza_clientes C ' +
      'ON C.CODIGO_CLI_CLI = COALESCE(NULLIF(FS.CODIGO_CLI_FAC, ''''), ' +
      'NULLIF(V.CODIGO_CLI_MOV, '''')) ' +
      'WHERE L.LOTE_LOT = :SERIE ' +
      'ORDER BY L.CODIGO_UNIDAD_LOT, FECHA_VENTA DESC, ' +
      'SERIE_DOC_VENTA, NUMERO_DOC_VENTA ';
    oConsulta.ParamByName('SERIE').AsString := Trim(ASerie);
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      i := Length(Result);
      SetLength(Result, i + 1);
      Result[i] := LeerDatosSerieGarantia(oConsulta);
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

// PRC_FZA_GARANTIAS_ALTA copia el cliente, el modelo y el proveedor del
// artículo y deja la recepción de hoy en tienda.
function TdmGarantiasReclamaciones.Alta(const ADatos: TDatosSerieGarantia;
  const AMotivo, AAlmacen: string): Int64;
var
  oConsulta: TUniQuery;
  bPropia: Boolean;
begin
  if Trim(AMotivo) = '' then
    raise EValidacionBBDD.Create(SErrorFaltaMotivoGarantia);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    oConsulta.SQL.Text :=
      'CALL PRC_FZA_GARANTIAS_ALTA(:SKU, :SERIE, :ARTICULO, :CLIENTE, ' +
      ':TIPO, :SERIE_DOC, :NUMERO_DOC, :VENTA, :FIN, :MOTIVO, :ALMACEN, ' +
      ':USUARIO, @ID_GAR)';
    oConsulta.ParamByName('SKU').AsString := ADatos.Sku;
    oConsulta.ParamByName('SERIE').AsString := ADatos.Serie;
    oConsulta.ParamByName('ARTICULO').AsString := ADatos.Articulo;
    oConsulta.ParamByName('CLIENTE').AsString := ADatos.Cliente;
    oConsulta.ParamByName('TIPO').AsString := ADatos.TipoDocVenta;
    oConsulta.ParamByName('SERIE_DOC').AsString := ADatos.SerieDocVenta;
    oConsulta.ParamByName('NUMERO_DOC').AsString := ADatos.NumeroDocVenta;
    oConsulta.ParamByName('VENTA').DataType := ftDate;
    oConsulta.ParamByName('FIN').DataType := ftDate;
    if ADatos.Vendida then
      oConsulta.ParamByName('VENTA').AsDate := ADatos.FechaVenta;
    if ADatos.Vendida and ADatos.TieneMeses then
      oConsulta.ParamByName('FIN').AsDate := ADatos.FechaFinGarantia;
    oConsulta.ParamByName('MOTIVO').AsString := Copy(Trim(AMotivo), 1, 500);
    if Trim(AAlmacen) <> '' then
      oConsulta.ParamByName('ALMACEN').AsString := Trim(AAlmacen)
    else
      oConsulta.ParamByName('ALMACEN').AsString :=
        AlmacenRecepcionGarantia(ADatos, UbicacionSesion.Almacen);
    oConsulta.ParamByName('USUARIO').AsString :=
      Copy(IdentidadSesion.Usuario, 1, 50);
    bPropia := not oConsulta.Connection.InTransaction;
    if bPropia then
      oConsulta.Connection.StartTransaction;
    try
      oConsulta.ExecSQL;
      oConsulta.SQL.Text := 'SELECT @ID_GAR AS ID';
      oConsulta.Open;
      Result := oConsulta.FieldByName('ID').AsLargeInt;
      if not CoberturaGarantiaAcreditada(ADatos) then
      begin
        oConsulta.Close;
        oConsulta.SQL.Text := 'UPDATE fza_garantias_reclamaciones ' +
          'SET MODALIDAD_GAR=:MODALIDAD, MODO_COBRO_GAR=:COBRO ' +
          'WHERE ID_GAR=:ID';
        oConsulta.ParamByName('MODALIDAD').AsString :=
          MODALIDAD_REPARACION_PAGO;
        oConsulta.ParamByName('COBRO').AsString :=
          COBRO_REPARACION_RECOGIDA;
        oConsulta.ParamByName('ID').AsLargeInt := Result;
        oConsulta.Execute;
      end;
      AsignarNumeroOrdenReparacion(oConsulta.Connection, Result,
        IdentidadSesion.Usuario);
      Reparaciones.Fases.RegistrarInicial(Result, IdentidadSesion.Usuario);
      if bPropia then
        oConsulta.Connection.Commit;
    except
      if bPropia and oConsulta.Connection.InTransaction then
        oConsulta.Connection.Rollback;
      raise;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

// Solo cambia reclamaciones abiertas: una cerrada no se reabre por error.
procedure TdmGarantiasReclamaciones.CambiarEstado(AId: Int64;
  const AEstado, AResolucion, AObservaciones: string;
  AEsReparacion: Boolean);
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    if AEsReparacion and (AEstado = ESTADO_GARANTIA_EN_SAT) then
      Reparaciones.Fases.EnviarAlSat(AId, AObservaciones,
        IdentidadSesion.Usuario)
    else if AEsReparacion and
      (AEstado = ESTADO_GARANTIA_RESUELTA) and
      (AResolucion = RESOLUCION_GARANTIA_REPARADA) then
      Reparaciones.Fases.PrepararRecogida(AId, AObservaciones,
        IdentidadSesion.Usuario)
    else
    begin
      oConsulta.Close;
      oConsulta.SQL.Text :=
        'UPDATE fza_garantias_reclamaciones ' +
        '   SET ESTADO_GAR = :ESTADO, ' +
        '       FECHA_ENVIO_FAB_GAR = CASE WHEN :ESTADO = ''' +
        ESTADO_GARANTIA_EN_SAT + ''' THEN ' +
        '         COALESCE(FECHA_ENVIO_FAB_GAR, CURDATE()) ' +
        '         ELSE FECHA_ENVIO_FAB_GAR END, ' +
        '       RESOLUCION_GAR = NULLIF(:RESOLUCION, ''''), ' +
        '       FECHA_RESOLUCION_GAR = IF(:ESTADO IN (''' +
        ESTADO_GARANTIA_RESUELTA + ''', ''' + ESTADO_GARANTIA_RECHAZADA +
        '''), NOW(), NULL), ' +
        '       OBSERVACIONES_GAR = IF(:OBSERVACIONES = '''', ' +
        '         OBSERVACIONES_GAR, CONCAT_WS('' / '', ' +
        '           NULLIF(OBSERVACIONES_GAR, ''''), :OBSERVACIONES)), ' +
        '       INSTANTE_MODIF = NOW(), USUARIO_MODIF = :USUARIO ' +
        ' WHERE ID_GAR = :ID ' +
        '   AND ESTADO_GAR IN (''' + ESTADO_GARANTIA_ABIERTA + ''', ''' +
        ESTADO_GARANTIA_EN_SAT + ''') ' +
        '   AND CHAR_LENGTH(CONCAT_WS('' / '', ' +
        '     NULLIF(OBSERVACIONES_GAR, ''''), ' +
        '     NULLIF(:OBSERVACIONES, ''''))) <= 500';
      oConsulta.ParamByName('ESTADO').AsString := AEstado;
      oConsulta.ParamByName('RESOLUCION').AsString := AResolucion;
      oConsulta.ParamByName('OBSERVACIONES').AsString :=
        Trim(AObservaciones);
      oConsulta.ParamByName('USUARIO').AsString :=
        Copy(IdentidadSesion.Usuario, 1, 50);
      oConsulta.ParamByName('ID').AsLargeInt := AId;
      oConsulta.ExecSQL;
      if (oConsulta.RowsAffected = 0) and (Trim(AObservaciones) <> '') then
      begin
        oConsulta.SQL.Text :=
          'SELECT OBSERVACIONES_GAR FROM fza_garantias_reclamaciones ' +
          'WHERE ID_GAR = :ID';
        oConsulta.ParamByName('ID').AsLargeInt := AId;
        oConsulta.Open;
        if not oConsulta.IsEmpty and
           (Length(oConsulta.Fields[0].AsString) +
            Length(Trim(AObservaciones)) +
            3 * Ord(oConsulta.Fields[0].AsString <> '') > 500) then
          raise EValidacionBBDD.Create(SErrorObservacionesOrdenLargas);
      end;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

procedure TdmGarantiasReclamaciones.Sustituir(AId: Int64;
  const ASerieNueva, AAlmacen, AAlmacenTaras: string);
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    oConsulta.SQL.Text :=
      'CALL PRC_FZA_GARANTIAS_SUSTITUIR(:ID, :SERIE, :ALMACEN, :TARAS, ' +
      ':USUARIO)';
    oConsulta.ParamByName('ID').AsLargeInt := AId;
    oConsulta.ParamByName('SERIE').AsString := Trim(ASerieNueva);
    oConsulta.ParamByName('ALMACEN').AsString := AAlmacen;
    oConsulta.ParamByName('TARAS').AsString := AAlmacenTaras;
    oConsulta.ParamByName('USUARIO').AsString :=
      Copy(IdentidadSesion.Usuario, 1, 50);
    oConsulta.ExecSQL;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TdmGarantiasReclamaciones.AlmacenTaras(
  const AAlmacen: string): string;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    oConsulta.SQL.Text :=
      'SELECT T.CODIGO_ALM_ALM ' +
      '  FROM fza_almacenes T ' +
      '  JOIN fza_almacenes A ON A.CODIGO_ALM_ALM = :ALM ' +
      ' WHERE T.ESACTIVO_ALM = ''S'' ' +
      '   AND T.TIPO_USO_ALM = ''TARAS'' ' +
      '   AND T.CODIGO_EMP_ALM = A.CODIGO_EMP_ALM ' +
      ' ORDER BY (COALESCE(T.CODIGO_PADRE_ALM, '''') = :ALM) DESC, ' +
      '          T.ORDEN_ALM, T.CODIGO_ALM_ALM ' +
      ' LIMIT 1';
    oConsulta.ParamByName('ALM').AsString := AAlmacen;
    oConsulta.Open;
    Result := oConsulta.FieldByName('CODIGO_ALM_ALM').AsString;
  finally
    FreeAndNil(oConsulta);
  end;
end;

initialization
  RegistrarDataModule(TdmGarantiasReclamaciones);
  ForceReferenceToClass(TdmGarantiasReclamaciones);
end.
