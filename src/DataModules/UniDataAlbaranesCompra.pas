{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataAlbaranesCompra                                        }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       22/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de albaranes de COMPRA.                                       }
{    Espejo simplificado de UniDataAlbaranes adaptado a documentos de          }
{    compra (proveedor en lugar de cliente, precio de compra en lugar          }
{    de venta). Sincroniza movimientos de stock AC desde la cabecera y         }
{    lineas actuales del documento.                                            }
{******************************************************************************}
unit UniDataAlbaranesCompra;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, System.Variants,
  System.Generics.Collections,
  Vcl.ComCtrls, cxListView,
  Datasnap.DBClient, Data.DB, MemDS, DBAccess, Uni,
  frxClass, frxDBSet,
  UniDataGen, UniDataArticulos, inLibUser, inLibLotesLineaDocumento;

type
  TdmAlbaranesCompra = class(TdmBase)
    unqryAlbaranesCompraLineas: TUniQuery;
    dsAlbaranesCompraLineas:    TDataSource;
    unqryEmpDataAlbc:           TUniQuery;
    unqryPrvDataAlbc:           TUniQuery;
    dsPrvDataAlbc:              TDataSource;
    unqryArtDataLinAlbc:        TUniQuery;
    unqrySkusAlbc:              TUniQuery;
    unqryMovimientosProveedor:  TUniQuery;
    dsMovimientosProveedor:     TDataSource;
    unqryFormasPago:            TUniQuery;
    dsFormasPago:               TDataSource;
    unqryCanalesIvaAlbc:        TUniQuery;
    dsCanalesIvaAlbc:           TDataSource;
    dsCanalesAgrariosAlbc:      TDataSource;
    unqryAgricultoresAlbc:      TUniQuery;
    dsAgricultoresAlbc:         TDataSource;
    unqryAlmacenesAlbc:         TUniQuery;
    dsAlmacenesAlbc:            TDataSource;
    unstrdprcGetContadorAlbc:   TUniStoredProc;
    // Definicion de atributos del articulo padre (para columnas
    // dinamicas ATTR1..ATTR5 en modo "atributo por columna").
    unqryDefArticuloAlbc:       TUniQuery;
    unqryTemporadasAlbc:        TUniQuery;
    dsTemporadasAlbc:           TDataSource;
    // Datasets para impresion del albaran via FastReport. Mismo patron
    // que TdmComprasSesiones (unqry*Print -> ds*Print -> fxds*). El
    // .fr3 embebido en el modal inMtoModalImpAlbCompra.dfm los
    // referencia por UserName ('Albaran', 'LineasAlbaran').
    unqryCabAlbcPrint:          TUniQuery;
    dsCabAlbcPrint:             TDataSource;
    fxdsCabAlbc:                TfrxDBDataset;
    unqryLinAlbcPrint:          TUniQuery;
    dsLinAlbcPrint:             TDataSource;
    fxdsLinAlbc:                TfrxDBDataset;
    unqryGuiasAlbcPrint:        TUniQuery;
    dsGuiasAlbcPrint:           TDataSource;
    fxdsGuiasAlbc:              TfrxDBDataset;
    // Lineas "planas" (una fila por SKU sin pivotar por talla) para el
    // formato vertical estilo factura.
    unqryLinAlbcSkuPrint:       TUniQuery;
    dsLinAlbcSkuPrint:          TDataSource;
    fxdsLinAlbcSku:             TfrxDBDataset;
    procedure DataModuleCreate(Sender: TObject);
    procedure DataModuleDestroy(Sender: TObject);
    procedure unqryTablaGAfterOpen(DataSet: TDataSet);
    procedure unqryTablaGAfterInsert(DataSet: TDataSet);
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
    procedure unqryTablaGAfterPost(DataSet: TDataSet);
    procedure unqryTablaGBeforeDelete(DataSet: TDataSet);
    procedure PesoLineaCambiado(Sender: TField);
    procedure ImporteLineaCambiado(Sender: TField);
    procedure unqryAlbaranesCompraLineasAfterOpen(DataSet: TDataSet);
    procedure unqryAlbaranesCompraLineasAfterInsert(DataSet: TDataSet);
    procedure unqryAlbaranesCompraLineasBeforePost(DataSet: TDataSet);
    procedure unqryAlbaranesCompraLineasAfterPost(DataSet: TDataSet);
    procedure unqryAlbaranesCompraLineasAfterDelete(DataSet: TDataSet);
  private
    // True mientras DesempaquetarAtributosLineas postea lineas: cambio
    // puramente descriptivo que NO debe disparar la logica fiscal ni
    // la sincronizacion de movimientos (cascada por linea al navegar).
    FDesempaquetandoAtributos: Boolean;
    FSerieRecepcionSinConfirmar: string;
    FEmpresaSerieAlta: string;
    FNumeroRecepcionSinConfirmar: string;
    FClaveLineasGrabadas: string;
    FPostEsAltaSinConfirmar: Boolean;
    FDiferirRecogida: Boolean;
    FDescartandoAltaVacia: Boolean;
    // >0 mientras el modo de entrada expande/consolida lineas en bloque
    // (una linea por SKU): totales y movimientos se posponen a
    // FinalizarReorganizacionLineas para no regenerarlos por linea.
    FReorganizandoLineas: Integer;
    FReorganizacionPendiente: Boolean;
    FEscrituraRecepcion: TDataSet;
    FOrigenRecepcion: record
      Serie, Numero, Linea: string;
    end;
    FNivelEscrituraRecepcion: Integer;
    FTransaccionEscrituraPropia: Boolean;
    FRevisionesConfirmadas: TDictionary<string, Int64>;
    FRevisionesPendientes: TDictionary<string, Int64>;
    FClaveRevisionEnCurso: string;
    FRevisionEnCurso: Int64;
    FClaveRecepcionObsoleta: string;
    FActualizandoRegimen: Boolean;
    FTiposIvaPrevisualizados: TDictionary<string, string>;
    FReleerIvaLineas: Boolean;
    FLoteCampoPropuesto: string;
    // F-LOTEC-013: lote o serie de las líneas (nil = sin
    // trazabilidad, como siempre).
    FLotesLineas: TLotesLineasDocumento;
    FEntradaPorTallas: Boolean;
    FAlConfirmarLineas: TNotifyEvent;
    // Ventas ya hechas a las que cambia el coste lo que se está borrando
    // y lo ya borrado sin avisar todavía (FZ-ISSUE-2480).
    FVentasBorrando: TStringList;
    FVentasBorradas: TStringList;
    function FilaTallasSinUnidades(DataSet: TDataSet): Boolean;
    procedure AnotarVentasBorrando(const ASku: string);
    procedure ConfirmarVentasBorrando;
    procedure CabeceraAfterDelete(DataSet: TDataSet);
    procedure GrabarAltaConLineaPendiente;
    procedure CancelarLineaVaciaDiferida;
    procedure AsignarNumeroLineaAlbaranCompra(DataSet: TDataSet);
    procedure ConfigurarSqlCabecera;
    function HayLineasMovimiento(const ASerie, ANumero: string): Boolean;
    function LineaTieneCeldasPivote(DataSet: TDataSet): Boolean;
    function ObtenerSkusAlbaranCsv(const ASerie, ANumero: string): string;
    procedure RefrescarMovimientosProveedor;
    procedure RecordarPedidoLinea(DataSet: TDataSet);
    procedure ActualizarPedidoLinea;
    procedure GuardarTotalesTrasCambiarLineas;
    procedure CopiarEmpresaaAlbaranCompra(DataSet: TDataSet);
    procedure EmpresaAltaCambiada(Sender: TField);
    procedure ProponerDatosRecogidaAlta(DataSet: TDataSet);
    procedure AgricultorAlbaranCambiado(Sender: TField);
    procedure FechaRecogidaCambiada(Sender: TField);
    procedure LoteCampoCambiado(Sender: TField);
    procedure ProveedorAlbaranCambiado(Sender: TField);
    procedure RestablecerPropuestaLoteCampo(DataSet: TDataSet);
    procedure ActualizarPropuestaLoteCampo(DataSet: TDataSet);
    function DatosLoteCampoCompletos(DataSet: TDataSet): Boolean;
    procedure CalcularImportes(ACabecera, ALineas: TDataSet);
    procedure ValidarCambioModalidad(Sender: TField);
    procedure RegimenAlbaranCambiado(Sender: TField);
    procedure CargarRetencionAgrariaAlbaran(ADataSet: TDataSet);
    procedure ProponerSerieAlta(const AEmpresa, AAlmacen: string);
    procedure AplicarImpuestosEmpresaAlta;
    function CanalAlbaranEsAgrario: Boolean;
    procedure RecalcularIvaLineasOrdinarias;
    procedure ReleerIvaLineasRecalculadas;
    procedure ValidarAlmacenCabecera;
    procedure PrepararRegimenAlbaran(ADataSet: TDataSet);
    procedure ValidarEdicionRecepcion(DataSet: TDataSet);
    function RevisionCargada(const ASerie, ANumero: string): Int64;
    procedure ClaveRecepcionCargada(out ASerie, ANumero: string);
    function ReservarRevisionRecepcion(const ASerie, ANumero: string): Int64;
    procedure IniciarEscrituraRecepcion(DataSet: TDataSet);
    procedure ConfirmarEscrituraRecepcion(DataSet: TDataSet);
    procedure AnotarLineasGrabadas;
    procedure NotificarLineasConfirmadas;
    procedure CancelarEscrituraRecepcion(DataSet: TDataSet;
      AErrorLinea: Exception = nil);
    procedure ErrorEscrituraRecepcion(DataSet: TDataSet; E: EDatabaseError;
      var Action: TDataAction);
  protected
    function CabeceraBloqueadaPorEscrituraDetalle: Boolean; override;
    procedure DespuesConfirmarGuardadoDocumento(ADatos: TDataSet); override;
  public
    procedure EditarCabeceraConLineaPendiente;
    procedure CompletarLoteCampoParaLineas;
    procedure PrepararCambiosDocumento; override;
    procedure GrabarCambiosDocumento; override;
    property DiferirRecogida: Boolean read FDiferirRecogida
      write FDiferirRecogida;
    procedure LineaCircuitoBeforeDelete(DataSet: TDataSet);
    destructor Destroy; override;
    // Se han guardado líneas, con sus movimientos, fuera de Grabar.
    property AlConfirmarLineas: TNotifyEvent read FAlConfirmarLineas
      write FAlConfirmarLineas;
    function UsaCambiosDiferidos: Boolean; override;
    procedure ConfirmarCambiosDiferidos; override;
    procedure RestaurarCambiosDiferidos; override;
    // F-LOTEC-013: lo llama el formulario con los interruptores leídos.
    procedure ConfigurarLotesLineas(const AConfig: TConfiguracionLotesLineas);
    // Documento actual para el lote de las líneas (tipo AC).
    function DocumentoLotes: TDocumentoLineaLote;
    property EntradaPorTallas: Boolean read FEntradaPorTallas
      write FEntradaPorTallas;
    procedure GetCodigoAutoAlbaranCompra;
    procedure PrevisualizarTotales(ADestino: TClientDataSet);
    function IvaProveedorPendiente: Boolean;
    function PrevisualizarIvaLinea(const AArticulo: string;
      out APorcentaje: Double): Boolean;
    procedure CalcularTotalesAlbaranCompra;
    function EsAlbaranReagp: Boolean;
    function AlbaranTieneLineas: Boolean;
    procedure SincronizarMovimientos;
    function HayRecepcionSinConfirmar: Boolean;
    function HayLineasGrabadasSinAvisar: Boolean;
    procedure ReconocerLineasGrabadas;
    function HayAltaVaciaSinConfirmar: Boolean;
    procedure DescartarAltaVaciaSinConfirmar;
    function TieneEntradasStock: Boolean;
    function VentasPosterioresAlAlbaran: Integer;
    // Las de las líneas borradas desde la última vez que se preguntó.
    function TomarVentasLineasBorradas: Integer;
    procedure ConfirmarRecepcion;
    procedure ExigirRecepcionEditable;
    function RecepcionObsoleta: Boolean;
    procedure DescartarYRecargarRecepcion;
    // Bracket de reorganizacion masiva de lineas (construccion del modo
    // de entrada): entre Iniciar y Finalizar los posts de linea no
    // recalculan totales ni revierten/regeneran movimientos; se hace
    // UNA vez al Finalizar si hubo posts.
    procedure IniciarReorganizacionLineas;
    procedure FinalizarReorganizacionLineas;
    function EnReorganizacionLineas: Boolean;
    // Contrato ColumnSKUcxGrid: desglosa el SKU ART/COLOR/TALLA en las
    // columnas reales ATTR1..5_VALOR_ALBCLIN + NUM_ATRIBUTOS_ALBCLIN
    // (idempotente por comparacion, mismo criterio que pedidos compra).
    procedure DesempaquetarAtributosLineas;
    function BuscarEmpresa(const ACodigo: string): Boolean;
    procedure RefrescarAlmacenes(const ACodigoEmpresa: string);
    procedure EstablecerMovimientosProveedorVisible(AVisible: Boolean);
    // Abre unqryCabAlbcPrint y unqryLinAlbcPrint con los parametros
    // del albaran a imprimir. Mismo nombre/firma que en sesiones.
    procedure PrepararPrint(const ASerie, ANumero: string);
    // Version SKU (lineas planas, sin pivote talla) para el modal
    // vertical estilo factura.
    procedure PrepararPrintSku(const ASerie, ANumero: string);
    // Carga en el listview los almacenes distintos que aparecen en las
    // lineas del albaran (usado por el modal de pegatinas).
    procedure CargarAlmacenesDelAlbaran(const ASerie, ANumero: string;
                                         ALV: TObject);
    // Crea el dataset cdsEtiquetasArt del DM articulos filtrado a los
    // SKUs del albaran. Reutiliza la query base de etiquetas anyadiendo
    // un WHERE por SKU IN (SELECT ... FROM albaranes_compra_lineas).
    procedure CrearDataSetEtiquetasAlb(ADmArt: TObject;
                                        const ASerie, ANumero,
                                              ACodTarifa, AAlmacenesCsv: string;
                                        AFecha: TDateTime);
    procedure OpenTables;
    // Override: abre las queries detalle tras unqryTablaG. Llamada
    // desde TfrmMtoGen.AbrirTablaPrincipalAsync.
    // El form empuja su dsTablaG; el DM ya no usa GetOwnerForm.
    procedure AsignarMaestroCabecera(ADataSource: TDataSource); override;
    procedure AbrirDetalles; override;
  private
    // Conexion por la que salen la transaccion, los bloqueos y las
    // lecturas de la operacion: la misma que usan los datasets.
    function ConexionEscritura: TUniConnection;
  end;

implementation

uses
  UniDataFacturacionAlbaranesCompraRepositorio,
  System.StrUtils, inLibRedondeo, UniDataComprasAgricultores,
  inLibComprasDirectas,
  UniDataArticulosAtributosRepositorio,
  UniDataComprasSesionesVinculos,
  UniDataProveedoresTexto,
  UniDataReparacionesProteccion,
  inLibTrazabilidad, UniDataTrufaClasificacion, inLibTrufaClasificacion,
  UniDataReposicionAutomatica,
  UniDataCodigosBarrasLote,
  inLibLineaSku,
  inLibValoresAutomaticos, UniDataValoresAutomaticosRepositorio,
  inLibContadorLineas, inLibDatasets,
  UniDataContadorLineasRepositorio,
  System.Diagnostics, System.UITypes,
  UniDataAperturaConsultas,
  inLibAlbaranesCompraMovimientos,
  inLibPrestaShopColaSenal,
  UniDataAlbaranesCompraMovimientos,
  UniDataPedidosCompraAlbaranComun, UniDataPedidosCompraPendientes,
  inLibComprasImpuestos, inLibImpuestosLecturasIntf,
  UniDataImpuestosRepositorio, inLibImpuestosComun,
  inLibData, UniDataAlmacenesEmpresaRepositorio,
  inLibArticulosValidadorIntf,
  UniDataArticulosValidadorRepositorio,
  inLibMsgArticulos, inLibMsgCompras, inLibMsgVentas,
  inLibDocumento, inLibDocumentoIntf,
  UniDataDatosProveedorDocumento, UniDataInformeDocumento, inLibErroresBBDD,
  inLibMsgOpcionesDocumento;

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

function TdmAlbaranesCompra.ConexionEscritura: TUniConnection;
begin
  // Cada ventana de mantenimiento crea su propia conexion y reasigna a
  // ella los datasets (TdmBase.ReasignarConexion). La transaccion, los
  // SELECT ... FOR UPDATE y las lecturas de la operacion tienen que ir
  // por esa misma conexion: si salen por la conexion compartida, el
  // UPDATE del dataset acaba esperando un bloqueo que retiene el propio
  // programa desde otra conexion (MariaDB 1205, lock wait timeout).
  Result := nil;
  if Assigned(unqryTablaG) then
    Result := unqryTablaG.Connection;
  if not Assigned(Result) then
    Result := ConexionPrincipal;
end;

procedure TdmAlbaranesCompra.ConfigurarSqlCabecera;
const
  SQL_CABECERA =
    'SELECT V.*, ' + SQL_ESTADO_VISIBLE_ALBC +
    ', T.FECHA_RECOGIDA_ALBC, T.PAIS_ORIGEN_ALBC, ' +
    'T.LOTE_CAMPO_ALBC, T.LOTE_REPOSICION_ALBC AS LOTE_RESERVADO_RECOGIDA, ' +
    'COALESCE((SELECT SUM(L.CANTIDAD_ALBCLIN) ' +
    'FROM fza_albaranes_compra_lineas L ' +
    'WHERE L.SERIE_ALBC_ALBCLIN = V.SERIE_ALBC ' +
    'AND L.NUMERO_ALBC_ALBCLIN = V.NUMERO_ALBC), 0) AS TOTAL_CANTIDAD_ALBC, ' +
    '(SELECT A.REVISION_ALBC FROM fza_albaranes_compra A ' +
    'WHERE A.SERIE_ALBC = V.SERIE_ALBC AND A.NUMERO_ALBC = V.NUMERO_ALBC) ' +
    'AS REVISION_EDICION, ' +
    '(SELECT A.MODALIDAD_ALBC FROM fza_albaranes_compra A WHERE ' +
    ' A.SERIE_ALBC = V.SERIE_ALBC AND A.NUMERO_ALBC = V.NUMERO_ALBC) ' +
    ' AS MODALIDAD_ALBC, ' +
    '(SELECT A.CODIGO_CLI_ALBC FROM fza_albaranes_compra A WHERE ' +
    ' A.SERIE_ALBC = V.SERIE_ALBC AND A.NUMERO_ALBC = V.NUMERO_ALBC) ' +
    ' AS CODIGO_CLI_ALBC, ' +
    '(SELECT A.PORCENTAJE_COMPENSACION_ALBC FROM fza_albaranes_compra A ' +
    ' WHERE A.SERIE_ALBC = V.SERIE_ALBC AND A.NUMERO_ALBC = V.NUMERO_ALBC) ' +
    ' AS PORCENTAJE_COMPENSACION_ALBC, ' +
    '(SELECT A.TOTAL_COMPENSACION_ALBC FROM fza_albaranes_compra A ' +
    ' WHERE A.SERIE_ALBC = V.SERIE_ALBC AND A.NUMERO_ALBC = V.NUMERO_ALBC) ' +
    ' AS TOTAL_COMPENSACION_ALBC, ' +
    'CASE WHEN NULLIF(V.NUMERO_FAC_ALBC, '''') IS NOT NULL THEN ' +
    'CONCAT_WS(''/'', NULLIF(V.SERIE_FAC_ALBC, ''''), V.NUMERO_FAC_ALBC) ' +
    'END AS FACTURA_VINCULADA_ALBC FROM vi_albaranes_compra V ' +
    'JOIN fza_albaranes_compra T ON T.SERIE_ALBC=V.SERIE_ALBC ' +
    'AND T.NUMERO_ALBC=V.NUMERO_ALBC ';
  CAMPOS_ALBC: array[0..87] of string = (
    'FECHA_RECOGIDA_ALBC',
    'PAIS_ORIGEN_ALBC',
    'LOTE_CAMPO_ALBC',
    'NUMERO_ALBC',
    'SERIE_ALBC',
    'FECHA_ALBC',
    'INSTANTE_MOVIMIENTO_ALBC',
    'ESTADO_ALBC',
    'NUMERO_PED_ALBC',
    'SERIE_PED_ALBC',
    'NUMERO_FAC_ALBC',
    'SERIE_FAC_ALBC',
    'CODIGO_EMP_ALBC',
    'RAZON_SOCIAL_EMPRESA_ALBC',
    'NIF_EMPRESA_ALBC',
    'MOVIL_EMPRESA_ALBC',
    'EMAIL_EMPRESA_ALBC',
    'DIRECCION1_EMPRESA_ALBC',
    'DIRECCION2_EMPRESA_ALBC',
    'POBLACION_EMPRESA_ALBC',
    'PROVINCIA_EMPRESA_ALBC',
    'CODIGO_PAI_EMPRESA_ALBC',
    'NOMBRE_PAI_EMPRESA_ALBC',
    'CODIGO_POSTAL_EMPRESA_ALBC',
    'CODIGO_PRV_ALBC',
    'RAZON_SOCIAL_PRV_ALBC',
    'NIF_PRV_ALBC',
    'MOVIL_PRV_ALBC',
    'EMAIL_PRV_ALBC',
    'DIRECCION1_PRV_ALBC',
    'DIRECCION2_PRV_ALBC',
    'POBLACION_PRV_ALBC',
    'PROVINCIA_PRV_ALBC',
    'CODIGO_PAI_PRV_ALBC',
    'NOMBRE_PAI_PRV_ALBC',
    'CODIGO_POSTAL_PRV_ALBC',
    'REF_PROVEEDOR_ALBC',
    'CODIGO_ALM_ALBC',
    'TRANSPORTISTA_ALBC',
    'CODIGO_IVA_ALBC',
    'MODALIDAD_ALBC',
    'CODIGO_CLI_ALBC',
    'PORCENTAJE_COMPENSACION_ALBC',
    'TOTAL_COMPENSACION_ALBC',
    'ESIVA_RECARGO_COMPRAS_ALBC',
    'ESIVA_EXENTO_INTRACOMUNITARIO_ALBC',
    'PORCENTAJE_IVAN_ALBC',
    'TOTAL_BASEI_IVAN_ALBC',
    'TOTAL_IVAN_ALBC',
    'PORCENTAJE_REN_ALBC',
    'TOTAL_REN_ALBC',
    'PORCENTAJE_IVAR_ALBC',
    'TOTAL_BASEI_IVAR_ALBC',
    'TOTAL_IVAR_ALBC',
    'PORCENTAJE_RER_ALBC',
    'TOTAL_RER_ALBC',
    'PORCENTAJE_IVAS_ALBC',
    'TOTAL_BASEI_IVAS_ALBC',
    'TOTAL_IVAS_ALBC',
    'PORCENTAJE_RES_ALBC',
    'TOTAL_RES_ALBC',
    'PORCENTAJE_IVAE_ALBC',
    'TOTAL_BASEI_IVAE_ALBC',
    'TOTAL_IVAE_ALBC',
    'PORCENTAJE_REE_ALBC',
    'TOTAL_REE_ALBC',
    'TOTAL_BRUTO_ALBC',
    'PORCENTAJE_DTO_COMERCIAL_ALBC',
    'TOTAL_DTO_COMERCIAL_ALBC',
    'PORCENTAJE_DTO_FINANCIERO_ALBC',
    'TOTAL_DTO_FINANCIERO_ALBC',
    'TOTAL_BASES_ALBC',
    'TOTAL_IMPUESTOS_ALBC',
    'PORCENTAJE_RETENCION_ALBC',
    'TOTAL_RETENCION_ALBC',
    'TOTAL_LIQUIDO_ALBC',
    'FORMA_PAGO_ALBC',
    'ID_PV_TEMPORADA_ALBC',
    'CONTADOR_LINEAS_ALBC',
    'COMENTARIOS_ALBC',
    'OBSERVACIONES_ALBC',
    'ESPIVOTE_HORIZONTAL_ALBC',
    'CODIGO_TAR_ALBC',
    'ESDEPOSITO_ALBC',
    'INSTANTE_MODIF',
    'INSTANTE_ALTA',
    'USUARIO_ALTA',
    'USUARIO_MODIF');
var
  i: Integer;
  sSet: string;
  sCols: string;
  sVals: string;

  procedure AgregarCampoUpdate(const ACampo: string);
  begin
    if sSet = '' then
      sSet := '       ' + ACampo + ' = :' + ACampo
    else
      sSet := sSet + ',' + sLineBreak +
        '       ' + ACampo + ' = :' + ACampo;
  end;

  procedure AgregarCampoInsert(const ACampo: string);
  begin
    if sCols = '' then
    begin
      sCols := ACampo;
      sVals := ':' + ACampo;
    end
    else
    begin
      sCols := sCols + ', ' + ACampo;
      sVals := sVals + ', :' + ACampo;
    end;
  end;

begin
  unqryTablaG.SQL.Text := SQL_CABECERA +
    'ORDER BY V.INSTANTE_MOVIMIENTO_ALBC DESC, V.NUMERO_ALBC DESC';
  unqryTablaG.SQLDelete.Text :=
    'DELETE FROM fza_albaranes_compra ' + sLineBreak +
    'WHERE NUMERO_ALBC = :Old_NUMERO_ALBC ' + sLineBreak +
    '  AND SERIE_ALBC = :Old_SERIE_ALBC';
  sSet := '';
  for i := Low(CAMPOS_ALBC) to High(CAMPOS_ALBC) do
    if not SameText(CAMPOS_ALBC[i], 'CONTADOR_LINEAS_ALBC') then
      AgregarCampoUpdate(CAMPOS_ALBC[i]);
  unqryTablaG.SQLUpdate.Text :=
    'UPDATE fza_albaranes_compra ' + sLineBreak +
    '   SET ' + sLineBreak +
    sSet + sLineBreak +
    ' WHERE NUMERO_ALBC = :Old_NUMERO_ALBC ' + sLineBreak +
    '   AND SERIE_ALBC = :Old_SERIE_ALBC';
  // SQLInsert explicito contra la tabla base: vi_albaranes_compra tiene
  // columnas calculadas y no es insertable-into (MySQL 1471). Mismo
  // patron que el SQLInsert de pedidos de compra.
  sCols := '';
  sVals := '';
  for i := Low(CAMPOS_ALBC) to High(CAMPOS_ALBC) do
    AgregarCampoInsert(CAMPOS_ALBC[i]);
  unqryTablaG.SQLInsert.Text :=
    'INSERT INTO fza_albaranes_compra (ESREPOSICION_AUTO_ALBC, ' +
    sCols + ') ' + sLineBreak + 'VALUES (' +
    'COALESCE((SELECT ESLOTES_REPOSICION_EMP FROM fza_empresas ' +
    'WHERE CODIGO_EMP_EMP = :CODIGO_EMP_ALBC), ''N''), ' +
    sVals + ')';
  // INSTANTE_MOVIMIENTO_ALBC llega en V.* (vi_albaranes_compra lo incluye
  // desde 20261005_compras_prendas_solo_unidades.sql); pedirlo además a la
  // tabla duplicaba la columna (MariaDB 1060).
  unqryTablaG.SQLRefresh.Text :=
    SQL_CABECERA +
    ' WHERE V.NUMERO_ALBC = :NUMERO_ALBC ' + sLineBreak +
    '   AND V.SERIE_ALBC = :SERIE_ALBC';
end;

procedure TdmAlbaranesCompra.DataModuleCreate(Sender: TObject);
begin
  inherited;
  ConfigurarCabeceraDocumento('fza_albaranes_compra',
    'SERIE_ALBC;NUMERO_ALBC', True);
  ConfigurarDetalleDocumento(unqryAlbaranesCompraLineas,
    'fza_albaranes_compra_lineas',
    'SERIE_ALBC_ALBCLIN;NUMERO_ALBC_ALBCLIN;LINEA_ALBCLIN');
  FRevisionesConfirmadas := TDictionary<string, Int64>.Create;
  FRevisionesPendientes := TDictionary<string, Int64>.Create;
  FTiposIvaPrevisualizados := TDictionary<string, string>.Create;
  FVentasBorrando := TStringList.Create;
  FVentasBorradas := TStringList.Create;
  FVentasBorradas.Sorted := True;
  FVentasBorradas.Duplicates := dupIgnore;
  unqryTablaG.BeforeEdit := ValidarEdicionRecepcion;
  unqryTablaG.AfterEdit := ActualizarPropuestaLoteCampo;
  unqryTablaG.AfterScroll := RestablecerPropuestaLoteCampo;
  unqryTablaG.AfterCancel := RestablecerPropuestaLoteCampo;
  unqryAlbaranesCompraLineas.BeforeEdit := ValidarEdicionRecepcion;
  unqryAlbaranesCompraLineas.BeforeInsert := ValidarEdicionRecepcion;
  unqryAlbaranesCompraLineas.BeforeDelete := LineaCircuitoBeforeDelete;
  unqryAlbaranesCompraLineas.OnDeleteError := ErrorEscrituraRecepcion;
  unqryAlbaranesCompraLineas.OnPostError := ErrorEscrituraRecepcion;
  unqryTablaG.OnPostError := ErrorEscrituraRecepcion;
  // FZ-ISSUE-154: el borrado de la cabecera, todo o nada.
  unqryTablaG.AfterDelete := CabeceraAfterDelete;
  unqryTablaG.OnDeleteError := ErrorBorradoTransaccional;
  unqryTablaG.Connection                := ConexionPrincipal;
  unqryTablaG.KeyFields                 := 'NUMERO_ALBC;SERIE_ALBC';
  ConfigurarSqlCabecera;
  unqryAlbaranesCompraLineas.Connection := ConexionPrincipal;
  unqryEmpDataAlbc.Connection           := ConexionPrincipal;
  unqryPrvDataAlbc.Connection           := ConexionPrincipal;
  // Lookup completo de proveedores (NOMBRE_PRV + RAZON_SOCIAL_PRV) para
  // el rotulo resuelto de la cabecera y para el combo de busqueda
  // incremental por codigo (cbbCODIGO_PRV_ALBC). Se abre una vez y se
  // recorre con Locate; no depende del proveedor del albaran en pantalla.
  unqryPrvDataAlbc.SQL.Text := SqlLookupProveedores;
  unqryPrvDataAlbc.Open;
  unqryArtDataLinAlbc.Connection        := ConexionPrincipal;
  unqrySkusAlbc.Connection              := ConexionPrincipal;
  unqryMovimientosProveedor.Connection  := ConexionPrincipal;
  unqryFormasPago.Connection            := ConexionPrincipal;
  unqryCanalesIvaAlbc.Connection        := ConexionPrincipal;
  unqryCanalesIvaAlbc.Open;
  dsCanalesAgrariosAlbc := TDataSource.Create(Self);
  dsCanalesAgrariosAlbc.DataSet :=
    ConsultarCanalesAgrarios(ConexionPrincipal, Self);
  unqryAgricultoresAlbc.Connection := ConexionPrincipal;
  unqryAgricultoresAlbc.SQL.Text := 'SELECT A.*, ' +
    SqlColumnaBusquedaProveedor('A') + ' FROM (' +
    SQL_CLIENTES_AGRICULTORES + ') A ' +
    'ORDER BY A.RAZON_SOCIAL_PRV, A.CODIGO_PRV_PRV';
  unqryAgricultoresAlbc.Open;
  unqryAlmacenesAlbc.Connection         := ConexionPrincipal;
  unstrdprcGetContadorAlbc.Connection   := ConexionPrincipal;
  unqryDefArticuloAlbc.Connection       := ConexionPrincipal;
  unqryTemporadasAlbc.Connection        := ConexionPrincipal;
  unqryTemporadasAlbc.Open;
  // Master-detail server-side: el WHERE del SQL toma los valores de
  // dsTablaG (master), evitando descargar fza_albaranes_compra_lineas
  // entera y filtrar en cliente.
  VigilarTotalMaximoLinea(unqryAlbaranesCompraLineas, 'TOTAL_ALBCLIN');
end;

procedure TdmAlbaranesCompra.AsignarMaestroCabecera(
  ADataSource: TDataSource);
begin
  inherited;
  unqryAlbaranesCompraLineas.MasterSource := ADataSource;
  unqryMovimientosProveedor.MasterSource := ADataSource;
end;

procedure TdmAlbaranesCompra.DataModuleDestroy(Sender: TObject);
begin
  TThread.RemoveQueuedEvents(CancelarLineaVaciaDiferida);
  if Assigned(unqryAlbaranesCompraLineas) and
     unqryAlbaranesCompraLineas.Active then
    unqryAlbaranesCompraLineas.Close;
  if Assigned(unqryMovimientosProveedor) and
     unqryMovimientosProveedor.Active then
    unqryMovimientosProveedor.Close;
  if Assigned(unqryFormasPago) and unqryFormasPago.Active then
    unqryFormasPago.Close;
  if Assigned(unqryAlmacenesAlbc) and unqryAlmacenesAlbc.Active then
    unqryAlmacenesAlbc.Close;
  inherited;
end;

procedure TdmAlbaranesCompra.OpenTables;
begin
  // Delegamos en AbrirDetalles para unificar logging y cronometro.
  AbrirDetalles;
end;

procedure TdmAlbaranesCompra.RefrescarAlmacenes(
  const ACodigoEmpresa: string);
var
  sEmpresa: string;
begin
  sEmpresa := Trim(ACodigoEmpresa);
  if (sEmpresa = '') and unqryTablaG.Active and
     (not unqryTablaG.IsEmpty) then
    sEmpresa := Trim(unqryTablaG.FieldByName('CODIGO_EMP_ALBC').AsString);
  if sEmpresa = '' then
    sEmpresa := Trim(UbicacionSesion.Empresa);
  if (not unqryAlmacenesAlbc.Active) or
     (not SameText(unqryAlmacenesAlbc.ParamByName('EMPRESA').AsString,
                   sEmpresa)) then
  begin
    unqryAlmacenesAlbc.Close;
    unqryAlmacenesAlbc.ParamByName('EMPRESA').AsString := sEmpresa;
    unqryAlmacenesAlbc.Open;
  end;
  if unqryTablaG.Active and
     (unqryTablaG.State in [dsInsert, dsEdit]) then
    AjustarEmpresaAlmacenDataSet(unqryTablaG.Connection, unqryTablaG,
      'CODIGO_EMP_ALBC', 'CODIGO_ALM_ALBC');
end;

procedure TdmAlbaranesCompra.AbrirDetalles;
const
  TAG = 'AlbaranesCompra.AbrirDetalles';
var
  sw: TStopwatch;
begin
  inherited;
  sw := TStopwatch.StartNew;
  RefrescarAlmacenes(UbicacionSesion.Empresa);
  AbrirConsultaConTiempo(
    unqryAlbaranesCompraLineas, TAG, 'unqryAlbaranesCompraLineas',
    RegistroLog);
  AbrirConsultaConTiempo(
    unqryFormasPago, TAG, 'unqryFormasPago', RegistroLog);
  RegistroLog.RegistrarRendimiento(TAG, 'TOTAL', sw.ElapsedMilliseconds);
end;

procedure TdmAlbaranesCompra.CancelarLineaVaciaDiferida;
var
  oArticulo, oSku: TField;
begin
  if not (csDestroying in ComponentState) and
     Assigned(unqryAlbaranesCompraLineas) and
     unqryAlbaranesCompraLineas.Active and
     (unqryAlbaranesCompraLineas.State in dsEditModes) then
  begin
    oArticulo := unqryAlbaranesCompraLineas.FindField(
      'CODIGO_ART_ALBCLIN');
    oSku := unqryAlbaranesCompraLineas.FindField(
      'CODIGO_UNIDAD_ALBCLIN');
    if (oArticulo <> nil) and (oSku <> nil) and
       (Trim(oArticulo.AsString) = '') and
       (Trim(oSku.AsString) = '') then
      unqryAlbaranesCompraLineas.Cancel;
  end;
end;

procedure TdmAlbaranesCompra.EstablecerMovimientosProveedorVisible(
  AVisible: Boolean);
const
  TAG = 'AlbaranesCompra.MovimientosProveedor';
var
  bDocumentoValido: Boolean;
begin
  bDocumentoValido := False;
  if AVisible then
  begin
    if unqryTablaG.Active then
    begin
      if not unqryTablaG.IsEmpty then
        bDocumentoValido :=
          (Trim(unqryTablaG.FieldByName('SERIE_ALBC').AsString) <> '') and
          (Trim(unqryTablaG.FieldByName('NUMERO_ALBC').AsString) <> '');
    end;
  end;
  if bDocumentoValido then
  begin
    if not unqryMovimientosProveedor.Active then
      AbrirConsultaConTiempo(
        unqryMovimientosProveedor, TAG, 'unqryMovimientosProveedor',
        RegistroLog);
  end
  else if unqryMovimientosProveedor.Active then
    unqryMovimientosProveedor.Close;
end;

procedure TdmAlbaranesCompra.unqryTablaGAfterOpen(DataSet: TDataSet);
var
  oCampoInstante: TField;
begin
  FRevisionesConfirmadas.Clear;
  TNumericField(DataSet.FieldByName('TOTAL_CANTIDAD_ALBC')).DisplayFormat :=
    '#,##0.######';
  DataSet.FieldByName('REVISION_EDICION').Visible := False;
  DataSet.FieldByName('FECHA_RECOGIDA_ALBC').ReadOnly := False;
  DataSet.FieldByName('FECHA_RECOGIDA_ALBC').OnChange := FechaRecogidaCambiada;
  DataSet.FieldByName('PAIS_ORIGEN_ALBC').ReadOnly := False;
  DataSet.FieldByName('LOTE_CAMPO_ALBC').ReadOnly := False;
  DataSet.FieldByName('LOTE_CAMPO_ALBC').OnChange := LoteCampoCambiado;
  DataSet.FieldByName('LOTE_RESERVADO_RECOGIDA').Visible := False;
  DataSet.FieldByName('MODALIDAD_ALBC').ReadOnly := False;
  DataSet.FieldByName('MODALIDAD_ALBC').OnValidate := ValidarCambioModalidad;
  DataSet.FieldByName('MODALIDAD_ALBC').OnChange := RegimenAlbaranCambiado;
  DataSet.FieldByName('CODIGO_IVA_ALBC').OnChange := RegimenAlbaranCambiado;
  DataSet.FieldByName('CODIGO_CLI_ALBC').ReadOnly := False;
  DataSet.FieldByName('CODIGO_CLI_ALBC').OnChange := AgricultorAlbaranCambiado;
  DataSet.FieldByName('CODIGO_PRV_ALBC').OnChange := ProveedorAlbaranCambiado;
  DataSet.FieldByName('PORCENTAJE_COMPENSACION_ALBC').ReadOnly := False;
  DataSet.FieldByName('PORCENTAJE_RETENCION_ALBC').ReadOnly := False;
  DataSet.FieldByName('TOTAL_COMPENSACION_ALBC').ReadOnly := False;
  DataSet.FieldByName('CODIGO_EMP_ALBC').OnChange := EmpresaAltaCambiada;
  // El instante llega en vi_albaranes_compra (garantizado por
  // 20261006_vi_albaranes_compra_instante.sql) y la vista lo marca como
  // solo lectura. Los DML explicitos si lo guardan en la tabla base.
  oCampoInstante := DataSet.FindField('INSTANTE_MOVIMIENTO_ALBC');
  if oCampoInstante <> nil then
    oCampoInstante.ReadOnly := False;
end;

procedure TdmAlbaranesCompra.ProveedorAlbaranCambiado(Sender: TField);
begin
  if (Sender.DataSet.State in dsEditModes) and not EsAlbaranReagp then
  begin
    AplicarIvaExentoIntracomunitarioProveedor(
      CrearLecturasImpuestos(ConexionEscritura), Sender.DataSet,
      'CODIGO_PRV_ALBC', 'ESIVA_EXENTO_INTRACOMUNITARIO_ALBC');
    CalcularTotalesAlbaranCompra;
  end;
end;

procedure TdmAlbaranesCompra.AgricultorAlbaranCambiado(Sender: TField);
var
  FormaPago: TField;
  Valor: Variant;
begin
  if (Sender.DataSet.State in dsEditModes) and EsAlbaranReagp and
     (Sender.AsString <> '') then
  begin
    FormaPago := Sender.DataSet.FieldByName('FORMA_PAGO_ALBC');
    if Trim(FormaPago.AsString) = '' then
    begin
      Valor := unqryAgricultoresAlbc.Lookup('CODIGO_PRV_PRV',
        Sender.AsString, 'CODIGO_FP_PRV');
      if not VarIsNull(Valor) then
        FormaPago.Value := Valor;
    end;
    Sender.DataSet.FieldByName('PORCENTAJE_RETENCION_ALBC').Clear;
    CargarRetencionAgrariaAlbaran(Sender.DataSet);
  end;
  ActualizarPropuestaLoteCampo(Sender.DataSet);
end;

procedure TdmAlbaranesCompra.FechaRecogidaCambiada(Sender: TField);
begin
  ActualizarPropuestaLoteCampo(Sender.DataSet);
end;

procedure TdmAlbaranesCompra.LoteCampoCambiado(Sender: TField);
begin
  if (Sender.DataSet.State in dsEditModes) and
     (unqryAlbaranesCompraLineas.State in dsEditModes) and
     EndsText('/RECOGIDA', unqryAlbaranesCompraLineas.FieldByName(
       'CODIGO_UNIDAD_ALBCLIN').AsString) then
    unqryAlbaranesCompraLineas.FieldByName('LOTE_ALBCLIN').AsString :=
      Sender.AsString;
end;

procedure TdmAlbaranesCompra.RestablecerPropuestaLoteCampo(DataSet: TDataSet);
begin
  FLoteCampoPropuesto := '';
  if Assigned(FTiposIvaPrevisualizados) then
    FTiposIvaPrevisualizados.Clear;
end;

function TdmAlbaranesCompra.DatosLoteCampoCompletos(DataSet: TDataSet):
  Boolean;
begin
  Result := EsAlbaranReagp and RecogidasEnUso(ParametrosApp) and
    (Trim(DataSet.FieldByName('CODIGO_CLI_ALBC').AsString) <> '') and
    not DataSet.FieldByName('FECHA_RECOGIDA_ALBC').IsNull and
    EmpresaTrufa(ConexionEscritura,
      DataSet.FieldByName('CODIGO_EMP_ALBC').AsString);
end;

procedure TdmAlbaranesCompra.ActualizarPropuestaLoteCampo(DataSet: TDataSet);
var
  Lote: TField;
  Serie, Numero, Propuesta: string;
begin
  if (DataSet.State in dsEditModes) and
     (DataSet.FieldByName('LOTE_RESERVADO_RECOGIDA').AsString = '') then
  begin
    Lote := DataSet.FieldByName('LOTE_CAMPO_ALBC');
    if ((Lote.AsString = '') or (Lote.AsString = FLoteCampoPropuesto)) and
       (EsAlbaranReagp or (FLoteCampoPropuesto <> '')) and
       not AlbaranTieneLineas then
    begin
      Propuesta := '';
      if DatosLoteCampoCompletos(DataSet) then
      begin
        ClaveRecepcionCargada(Serie, Numero);
        Propuesta := ProponerLoteCampoRecogida(ConexionEscritura,
          DataSet.FieldByName('CODIGO_CLI_ALBC').AsString, Serie, Numero,
          DataSet.FieldByName('FECHA_RECOGIDA_ALBC').AsDateTime);
      end;
      FLoteCampoPropuesto := Propuesta;
      if Lote.AsString <> Propuesta then
        if Propuesta = '' then
          Lote.Clear
        else
          Lote.AsString := Propuesta;
    end;
  end;
end;

procedure TdmAlbaranesCompra.CompletarLoteCampoParaLineas;
begin
  if (unqryTablaG.State = dsBrowse) and not unqryTablaG.IsEmpty and
     not (unqryAlbaranesCompraLineas.State in dsEditModes) and
     (unqryTablaG.FieldByName('LOTE_CAMPO_ALBC').AsString = '') and
     (unqryTablaG.FieldByName('LOTE_RESERVADO_RECOGIDA').AsString = '') and
     DatosLoteCampoCompletos(unqryTablaG) then
    unqryTablaG.Edit;
end;

procedure TdmAlbaranesCompra.EmpresaAltaCambiada(Sender: TField);
var
  Empresa: string;
begin
  Empresa := Trim(Sender.AsString);
  if (unqryTablaG.State = dsInsert) and
     not SameText(Empresa, FEmpresaSerieAlta) then
  begin
    ProponerSerieAlta(Empresa,
      unqryTablaG.FieldByName('CODIGO_ALM_ALBC').AsString);
    AplicarImpuestosEmpresaAlta;
    ProponerDatosRecogidaAlta(Sender.DataSet);
  end;
  ActualizarPropuestaLoteCampo(Sender.DataSet);
end;

procedure TdmAlbaranesCompra.ProponerDatosRecogidaAlta(DataSet: TDataSet);
var
  Fecha, Pais: TField;
begin
  Fecha := DataSet.FieldByName('FECHA_RECOGIDA_ALBC');
  Pais := DataSet.FieldByName('PAIS_ORIGEN_ALBC');
  if (Fecha.IsNull or (Trim(Pais.AsString) = '')) and
     RecogidasEnUso(ParametrosApp) and EmpresaTrufa(ConexionEscritura,
       DataSet.FieldByName('CODIGO_EMP_ALBC').AsString) then
  begin
    if Trim(Pais.AsString) = '' then
      Pais.AsString := 'ES';
    if Fecha.IsNull then
      Fecha.AsDateTime := Date;
  end;
end;

procedure TdmAlbaranesCompra.RegimenAlbaranCambiado(Sender: TField);
var
  Cabecera: TDataSet;
  CambiaModalidad: Boolean;
begin
  Cabecera := Sender.DataSet;
  CambiaModalidad := Sender.FieldName = 'MODALIDAD_ALBC';
  if not FActualizandoRegimen and (Cabecera.State in dsEditModes) and
     Assigned(ParametrosApp) and ParametrosApp.GetBool('appUsarReagp', False) and
     (Cabecera.FieldByName('CODIGO_EMP_ALBC').AsString <> '') and
     (CambiaModalidad or EsAlbaranReagp) then
  begin
    FActualizandoRegimen := True;
    try
      if EsAlbaranReagp then
      begin
        if CambiaModalidad then
          Cabecera.FieldByName('PORCENTAJE_RETENCION_ALBC').Clear;
        try
          CargarCompensacionDelCanalAgricola(ConexionEscritura, Cabecera,
            'ALBC');
        except
          on E: EValidacionBBDD do
          begin
            // Se puede elegir el canal antes de grabar. El Post valida.
            Cabecera.FieldByName('PORCENTAJE_COMPENSACION_ALBC').Clear;
          end;
        end;
        CargarRetencionAgrariaAlbaran(Cabecera);
      end
      else
      begin
        AplicarImpuestosEmpresaAlta;
        Cabecera.FieldByName('PORCENTAJE_COMPENSACION_ALBC').Clear;
        Cabecera.FieldByName('TOTAL_COMPENSACION_ALBC').Clear;
      end;
      CalcularTotalesAlbaranCompra;
    finally
      FActualizandoRegimen := False;
    end;
  end;
  if CambiaModalidad then
    ActualizarPropuestaLoteCampo(Cabecera);
end;

procedure TdmAlbaranesCompra.CargarRetencionAgrariaAlbaran(ADataSet: TDataSet);
var
  Consulta: TUniQuery;
  Agricultor: string;
begin
  Agricultor := ADataSet.FieldByName('CODIGO_CLI_ALBC').AsString;
  if (Agricultor <> '') and
     ADataSet.FieldByName('PORCENTAJE_RETENCION_ALBC').IsNull then
  begin
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := ConexionEscritura;
      Consulta.SQL.Text := 'SELECT RETENCION_AGRARIA_CLI FROM fza_clientes ' +
        'WHERE CODIGO_CLI_CLI=:c';
      Consulta.ParamByName('c').AsString := Agricultor;
      Consulta.Open;
      if not Consulta.IsEmpty and not Consulta.Fields[0].IsNull then
        ADataSet.FieldByName('PORCENTAJE_RETENCION_ALBC').AsCurrency :=
          Consulta.Fields[0].AsCurrency;
    finally
      Consulta.Free;
    end;
  end;
end;

procedure TdmAlbaranesCompra.AplicarImpuestosEmpresaAlta;
var
  Lecturas: ILecturasImpuestos;
  Consulta: TUniQuery;
  Fecha: TDateTime;
begin
  Lecturas := CrearLecturasImpuestos(ConexionEscritura);
  AplicarRecargoComprasEmpresa(Lecturas, unqryTablaG,
    'CODIGO_EMP_ALBC', 'ESIVA_RECARGO_COMPRAS_ALBC');
  AplicarPorcentajesIvaCompra(Lecturas, unqryTablaG, 'ALBC', True);
  if not EsAlbaranReagp and CanalAlbaranEsAgrario then
  begin
    // El canal de ventas de la empresa puede ser agrario. Para una
    // compra ordinaria, proponer el grupo general vigente por defecto.
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := ConexionEscritura;
      Consulta.SQL.Text := 'SELECT I.CODIGO_IVA FROM fza_ivas I ' +
        'JOIN vi_ivas_grupos G ON G.IVA_IVAGRP = I.IVA_IVAGRP ' +
        'WHERE G.ESDEFAULT_IVA_IVAGRP = ''S'' ' +
        'AND COALESCE(G.ESIVAAGRICOLA_IVA_IVAGRP, ''N'') <> ''S'' ' +
        'AND (I.FECHA_DESDE_IVA IS NULL OR I.FECHA_DESDE_IVA <= :FECHA) ' +
        'AND (I.FECHA_HASTA_IVA IS NULL OR I.FECHA_HASTA_IVA >= :FECHA) ' +
        'ORDER BY I.FECHA_DESDE_IVA DESC, I.CODIGO_IVA DESC LIMIT 1';
      Fecha := unqryTablaG.FieldByName('FECHA_ALBC').AsDateTime;
      if Fecha = 0 then
        Fecha := Date;
      Consulta.ParamByName('FECHA').AsDate := Fecha;
      Consulta.Open;
      unqryTablaG.FieldByName('CODIGO_IVA_ALBC').AsString :=
        Consulta.FieldByName('CODIGO_IVA').AsString;
      if not Consulta.IsEmpty then
        AplicarPorcentajesIvaCompra(Lecturas, unqryTablaG, 'ALBC');
    finally
      Consulta.Free;
    end;
  end;
end;

function TdmAlbaranesCompra.CanalAlbaranEsAgrario: Boolean;
var
  Canal: string;
begin
  Canal := unqryTablaG.FieldByName('CODIGO_IVA_ALBC').AsString;
  Result := (Canal <> '') and not VarIsNull(
    dsCanalesAgrariosAlbc.DataSet.Lookup('CODIGO_IVA', Canal, 'CODIGO_IVA'));
end;

procedure TdmAlbaranesCompra.RecalcularIvaLineasOrdinarias;
var
  Consulta: TUniQuery;
  Lecturas: ILecturasImpuestos;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := ConexionEscritura;
    Consulta.SQL.Text := 'SELECT * FROM fza_albaranes_compra_lineas ' +
      'WHERE SERIE_ALBC_ALBCLIN = :SERIE AND NUMERO_ALBC_ALBCLIN = :NUMERO';
    Consulta.KeyFields := 'SERIE_ALBC_ALBCLIN;NUMERO_ALBC_ALBCLIN;LINEA_ALBCLIN';
    Consulta.ParamByName('SERIE').AsString :=
      unqryTablaG.FieldByName('SERIE_ALBC').AsString;
    Consulta.ParamByName('NUMERO').AsString :=
      unqryTablaG.FieldByName('NUMERO_ALBC').AsString;
    Consulta.Open;
    Lecturas := CrearLecturasImpuestos(ConexionEscritura);
    while not Consulta.Eof do
    begin
      PrepararLineaFiscalCompra(Lecturas, unqryTablaG, Consulta,
        'ALBC', 'ALBCLIN', 'TOTAL_ALBCLIN');
      Consulta.Post;
      Consulta.Next;
    end;
    FReleerIvaLineas := True;
  finally
    Consulta.Free;
  end;
end;

procedure TdmAlbaranesCompra.ReleerIvaLineasRecalculadas;
begin
  if FReleerIvaLineas and not ConexionEscritura.InTransaction then
  begin
    FReleerIvaLineas := False;
    if unqryAlbaranesCompraLineas.State = dsBrowse then
      unqryAlbaranesCompraLineas.Refresh;
  end;
end;

function TdmAlbaranesCompra.IvaProveedorPendiente: Boolean;
var
  Exento: TField;
begin
  Result := False;
  if (unqryTablaG.State = dsEdit) and not EsAlbaranReagp then
  begin
    Exento := unqryTablaG.FieldByName('ESIVA_EXENTO_INTRACOMUNITARIO_ALBC');
    Result := VarToStr(Exento.OldValue) <> Exento.AsString;
  end;
end;

function TdmAlbaranesCompra.PrevisualizarIvaLinea(const AArticulo: string;
  out APorcentaje: Double): Boolean;
var
  Tipo: string;
begin
  APorcentaje := 0;
  Result := (AArticulo <> '') and IvaProveedorPendiente;
  if Result and (unqryTablaG.FieldByName(
    'ESIVA_EXENTO_INTRACOMUNITARIO_ALBC').AsString <> 'S') then
  begin
    if not FTiposIvaPrevisualizados.TryGetValue(AArticulo, Tipo) then
    begin
      Tipo := ObtenerTipoIvaArticulo(
        CrearLecturasImpuestos(ConexionEscritura), AArticulo);
      FTiposIvaPrevisualizados.Add(AArticulo, Tipo);
    end;
    Result := Tipo <> '';
    if Result then
      APorcentaje := PorcentajeIvaCabecera(unqryTablaG, 'ALBC', Tipo);
  end;
end;

procedure TdmAlbaranesCompra.ProponerSerieAlta(
  const AEmpresa, AAlmacen: string);
var
  Serie: string;
begin
  Serie := '';
  if (AEmpresa <> '') and (AEmpresa <> '0') then
    Serie := ObtenerSerieDefecto(ConexionEscritura, AEmpresa,
      CrearConfiguracionDocumento(tdAlbaran, sdCompra).TipoContador,
      AAlmacen);
  if Serie = '-' then
    Serie := '';
  FEmpresaSerieAlta := AEmpresa;
  unqryTablaG.FieldByName('SERIE_ALBC').AsString := Serie;
end;

procedure TdmAlbaranesCompra.unqryTablaGAfterInsert(DataSet: TDataSet);
var
  Empresa, sAlmacenAlta: string;
  function FieldByName(const ANombre: string): TField;
  begin
    Result := unqryTablaG.FieldByName(ANombre);
  end;
  function FindField(const ANombre: string): TField;
  begin
    Result := unqryTablaG.FindField(ANombre);
  end;
begin
  inherited;
  FLoteCampoPropuesto := '';
  FieldByName('NUMERO_ALBC').AsString := '0';
  FieldByName('MODALIDAD_ALBC').AsString := 'ORDINARIA';
  if Assigned(ParametrosApp) then
    AplicarTemporadaDefecto(DataSet, unqryTemporadasAlbc,
      'ID_PV_TEMPORADA_ALBC',
      ParametrosApp.GetString('appTemporadaDefecto'));
    Empresa := Trim(UbicacionSesion.Empresa);
    if Empresa = '' then
      Empresa := '0';
    sAlmacenAlta := AlmacenAltaDocumento;
    ProponerSerieAlta(Empresa, sAlmacenAlta);
    // UniDAC no recarga el detalle mientras el maestro esta en dsInsert.
    // Reabrirlo con numero 0 evita mostrar las lineas del albaran anterior.
    if unqryAlbaranesCompraLineas.Active then
    begin
      unqryAlbaranesCompraLineas.Close;
      unqryAlbaranesCompraLineas.Open;
    end;
    FieldByName('INSTANTE_MOVIMIENTO_ALBC').AsDateTime := Now;
    FieldByName('FECHA_ALBC').AsDateTime :=
      Trunc(FieldByName('INSTANTE_MOVIMIENTO_ALBC').AsDateTime);
    if FindField('ESTADO_ALBC') <> nil then
      FieldByName('ESTADO_ALBC').AsString := 'ABIERTO';
    FieldByName('CODIGO_EMP_ALBC').AsString := Empresa;
    if Trim(UbicacionSesion.Empresa) <> '' then
      BuscarEmpresa(UbicacionSesion.Empresa);
    if FindField('CODIGO_ALM_ALBC') <> nil then
      FieldByName('CODIGO_ALM_ALBC').AsString := sAlmacenAlta;
    FieldByName('CODIGO_PRV_ALBC').AsString := '0';
    if FindField('ESPIVOTE_HORIZONTAL_ALBC') <> nil then
      FieldByName('ESPIVOTE_HORIZONTAL_ALBC').AsString := 'N';
    // Por defecto el albaran NO es deposito; se marca a mano en
    // cabecera. FindField: tolera BBDD sin la migracion aplicada
    // (albaran_compra_deposito.sql).
    if FindField('ESDEPOSITO_ALBC') <> nil then
      FieldByName('ESDEPOSITO_ALBC').AsString := 'N';
    if FindField('ESIVA_EXENTO_INTRACOMUNITARIO_ALBC') <> nil then
      FieldByName('ESIVA_EXENTO_INTRACOMUNITARIO_ALBC').AsString := 'N';
  AplicarImpuestosEmpresaAlta;
  ProponerDatosRecogidaAlta(DataSet);
  RefrescarAlmacenes(
    DataSet.FieldByName('CODIGO_EMP_ALBC').AsString);
end;

function TdmAlbaranesCompra.BuscarEmpresa(const ACodigo: string): Boolean;
var
  sCodigo: string;
begin
  Result := False;
  sCodigo := Trim(ACodigo);
  if (sCodigo <> '') and (sCodigo <> '0') then
  begin
    if not unqryEmpDataAlbc.Active then
      unqryEmpDataAlbc.Open;
    if unqryEmpDataAlbc.Locate('CODIGO_EMP_EMP', sCodigo, []) then
    begin
      CopiarEmpresaaAlbaranCompra(unqryEmpDataAlbc);
      Result := True;
    end;
  end;
end;

procedure TdmAlbaranesCompra.CopiarEmpresaaAlbaranCompra(DataSet: TDataSet);
  function FindField(const ANombre: string): TField;
  begin
    Result := unqryTablaG.FindField(ANombre);
  end;
begin
  if (unqryTablaG.State <> dsEdit) and
     (unqryTablaG.State <> dsInsert) then
    unqryTablaG.Edit;
    FindField('CODIGO_EMP_ALBC').AsString :=
      DataSet.FindField('CODIGO_EMP_EMP').AsString;
    FindField('RAZON_SOCIAL_EMPRESA_ALBC').AsString :=
      DataSet.FindField('RAZON_SOCIAL_EMP').AsString;
    FindField('NIF_EMPRESA_ALBC').AsString :=
      DataSet.FindField('NIF_EMP').AsString;
    FindField('MOVIL_EMPRESA_ALBC').AsString :=
      DataSet.FindField('MOVIL_EMP').AsString;
    FindField('EMAIL_EMPRESA_ALBC').AsString :=
      DataSet.FindField('EMAIL_EMP').AsString;
    FindField('DIRECCION1_EMPRESA_ALBC').AsString :=
      DataSet.FindField('DIRECCION1_EMP').AsString;
    FindField('DIRECCION2_EMPRESA_ALBC').AsString :=
      DataSet.FindField('DIRECCION2_EMP').AsString;
    FindField('POBLACION_EMPRESA_ALBC').AsString :=
      DataSet.FindField('POBLACION_EMP').AsString;
    FindField('PROVINCIA_EMPRESA_ALBC').AsString :=
      DataSet.FindField('PROVINCIA_EMP').AsString;
    FindField('CODIGO_PAI_EMPRESA_ALBC').AsString :=
      DataSet.FindField('CODIGO_PAI_EMP').AsString;
    FindField('NOMBRE_PAI_EMPRESA_ALBC').AsString :=
      DataSet.FindField('NOMBRE_PAI_EMP').AsString;
  FindField('CODIGO_POSTAL_EMPRESA_ALBC').AsString :=
    DataSet.FindField('CODIGO_POSTAL_EMP').AsString;
end;

procedure TdmAlbaranesCompra.ValidarAlmacenCabecera;
begin
  if (unqryTablaG.FindField('CODIGO_ALM_ALBC') <> nil) and
     (Trim(unqryTablaG.FieldByName('CODIGO_ALM_ALBC').AsString) = '') then
  begin
    NotificarAdvertencia(
      SAvisoAlmacenDestinoAlbaranCompraObligatorio);
    Abort;
  end;
end;

function TdmAlbaranesCompra.EsAlbaranReagp: Boolean;
begin
  Result := unqryTablaG.Active and
    SameText(unqryTablaG.FieldByName('MODALIDAD_ALBC').AsString, 'REAGP');
end;

function TdmAlbaranesCompra.AlbaranTieneLineas: Boolean;
var
  Consulta: TUniQuery;
begin
  Result := False;
  if unqryTablaG.Active and (unqryTablaG.State in [dsBrowse, dsEdit]) and
     not unqryTablaG.IsEmpty then
  begin
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := ConexionEscritura;
      Consulta.SQL.Text := 'SELECT 1 FROM fza_albaranes_compra_lineas ' +
        'WHERE SERIE_ALBC_ALBCLIN = :SERIE AND NUMERO_ALBC_ALBCLIN = :NUMERO ' +
        'LIMIT 1';
      Consulta.ParamByName('SERIE').AsString :=
        unqryTablaG.FieldByName('SERIE_ALBC').AsString;
      Consulta.ParamByName('NUMERO').AsString :=
        unqryTablaG.FieldByName('NUMERO_ALBC').AsString;
      Consulta.Open;
      Result := not Consulta.IsEmpty;
    finally
      Consulta.Free;
    end;
  end;
end;

procedure TdmAlbaranesCompra.ValidarCambioModalidad(Sender: TField);
begin
  if (Sender.DataSet.State = dsEdit) and
     (VarToStr(Sender.OldValue) <> Sender.AsString) and
     AlbaranTieneLineas then
    raise EValidacionBBDD.Create(SRegimenAlbaranConLineas);
end;

procedure TdmAlbaranesCompra.PrepararRegimenAlbaran(ADataSet: TDataSet);
var
  Modalidad, Empresa, Fecha, Canal, Porcentaje, IvaExento: TField;
begin
  Modalidad := ADataSet.FieldByName('MODALIDAD_ALBC');
  if Modalidad.AsString = '' then
    Modalidad.AsString := 'ORDINARIA';
  ValidarCambioModalidad(Modalidad);
  if EsAlbaranReagp then
  begin
    if ((ADataSet.State = dsInsert) or
        (VarToStr(Modalidad.OldValue) <> 'REAGP')) and
       (not Assigned(ParametrosApp) or
        not ParametrosApp.GetBool('appUsarReagp', False)) then
      raise EValidacionBBDD.Create(SReagpNoHabilitado);
    Empresa := ADataSet.FieldByName('CODIGO_EMP_ALBC');
    Fecha := ADataSet.FieldByName('FECHA_ALBC');
    Canal := ADataSet.FieldByName('CODIGO_IVA_ALBC');
    Porcentaje := ADataSet.FieldByName('PORCENTAJE_COMPENSACION_ALBC');
    if (ADataSet.State = dsInsert) or
       (VarToStr(Modalidad.OldValue) <> 'REAGP') or
       (VarToStr(Empresa.OldValue) <> Empresa.AsString) or
       (VarToStr(Fecha.OldValue) <> VarToStr(Fecha.Value)) or
       (VarToStr(Canal.OldValue) <> Canal.AsString) or
       (VarToStr(Porcentaje.OldValue) = '') then
      CargarCompensacionDelCanalAgricola(ConexionEscritura, ADataSet, 'ALBC')
    else
      Porcentaje.Value := Porcentaje.OldValue;
    CopiarDatosAgricultorCompra(ConexionEscritura, ADataSet, 'ALBC');
    ADataSet.FieldByName('CODIGO_PRV_ALBC').AsString := '0';
    ADataSet.FieldByName('ESIVA_EXENTO_INTRACOMUNITARIO_ALBC').AsString := 'N';
  end
  else
  begin
    Canal := ADataSet.FieldByName('CODIGO_IVA_ALBC');
    if (Canal.AsString = '') or CanalAlbaranEsAgrario then
      AplicarImpuestosEmpresaAlta;
    if Canal.AsString = '' then
      raise EValidacionBBDD.Create(SErrorCanalIvaAlbaranOrdinario);
    ADataSet.FieldByName('CODIGO_CLI_ALBC').Clear;
    ADataSet.FieldByName('PORCENTAJE_COMPENSACION_ALBC').Clear;
    ADataSet.FieldByName('TOTAL_COMPENSACION_ALBC').Clear;
    CopiarDatosProveedorDocumento(ADataSet, 'ALBC');
    IvaExento := ADataSet.FieldByName('ESIVA_EXENTO_INTRACOMUNITARIO_ALBC');
    if (ADataSet.State = dsEdit) and
       ((VarToStr(Canal.OldValue) <> Canal.AsString) or
        (VarToStr(IvaExento.OldValue) <> IvaExento.AsString)) then
      RecalcularIvaLineasOrdinarias;
  end;
end;

procedure TdmAlbaranesCompra.unqryTablaGBeforePost(DataSet: TDataSet);
var
  i: Integer;
  Proveedor: string;
begin
  Proveedor := Trim(DataSet.FieldByName('CODIGO_PRV_ALBC').AsString);
  if not EsAlbaranReagp and ((Proveedor = '') or (Proveedor = '0')) then
    raise EValidacionBBDD.Create(SProveedorObligatorioAlbaranCompra);
  inherited;
  if DataSet.State = dsEdit then
    ExigirDocumentoOrdenEditable(ConexionEscritura,
      DataSet.FieldByName('SERIE_ALBC').AsString,
      DataSet.FieldByName('NUMERO_ALBC').AsString, True);
  SincronizarInstanteMovimientoDocumento(
    DataSet, 'FECHA_ALBC', 'INSTANTE_MOVIMIENTO_ALBC');
  // Cinturon: los campos NOT NULL con default en BBDD (p. ej.
  // ESPIVOTE_HORIZONTAL_ALBC) llegan como Required a UniDAC y bloquean
  // el Post del alta manual con "must have a value". Mismo criterio
  // que Inventarios / Pedidos de compra.
  for i := 0 to DataSet.FieldCount - 1 do
    DataSet.Fields[i].Required := False;
  // En alta manual el pivote arranca vertical; se activa tras elegir
  // una linea con sistema de tallas.
  if (DataSet.FindField('ESPIVOTE_HORIZONTAL_ALBC') <> nil) and
     (Trim(DataSet.FieldByName('ESPIVOTE_HORIZONTAL_ALBC').AsString) = '')
  then
    DataSet.FieldByName('ESPIVOTE_HORIZONTAL_ALBC').AsString := 'N';
  // FZ-ISSUE-249: datos del proveedor en la cabecera, como los de empresa.
  if (DataSet.State = dsEdit) and not EsAlbaranReagp and
     (VarToStr(DataSet.FieldByName('CODIGO_EMP_ALBC').OldValue) <>
      DataSet.FieldByName('CODIGO_EMP_ALBC').AsString) then
    AplicarImpuestosEmpresaAlta;
  PrepararRegimenAlbaran(DataSet);
  ActualizarPropuestaLoteCampo(DataSet);
  // La factura creada desde el albarán toma este porcentaje.
  if DataSet.FieldByName('PORCENTAJE_RETENCION_ALBC').IsNull then
  begin
    if EsAlbaranReagp then
      CargarRetencionAgrariaAlbaran(DataSet)
    else if DataSet.State = dsInsert then
      DataSet.FieldByName('PORCENTAJE_RETENCION_ALBC').AsCurrency :=
        RetencionDefectoProveedor(ConexionEscritura,
          DataSet.FieldByName('CODIGO_PRV_ALBC').AsString);
  end;
  ValidarAlmacenCabecera;
  if (unqryTablaG.FieldByName('NUMERO_ALBC').AsString = '0') or
     (unqryTablaG.FieldByName('NUMERO_ALBC').AsString = '') then
    GetCodigoAutoAlbaranCompra;
  AplicarPorcentajesIvaCompra(
    CrearLecturasImpuestos(ConexionEscritura), unqryTablaG,
    'ALBC');
  CalcularTotalesAlbaranCompra;
  if DataSet.State = dsEdit then
  begin
    if (DataSet.FieldByName('ESTADO_ALBC').AsString = 'ABIERTO') and
       HayLineasMovimiento(DataSet.FieldByName('SERIE_ALBC').AsString,
         DataSet.FieldByName('NUMERO_ALBC').AsString) then
      DataSet.FieldByName('ESTADO_ALBC').AsString := 'CERRADO';
    IniciarEscrituraRecepcion(DataSet);
  end;
  FPostEsAltaSinConfirmar := (DataSet.State = dsInsert) and
    not GrabaCabeceraEnTransaccionExterna;
end;

procedure TdmAlbaranesCompra.unqryTablaGAfterPost(DataSet: TDataSet);
var
  EsAlta: Boolean;
begin
  EsAlta := FPostEsAltaSinConfirmar;
  FPostEsAltaSinConfirmar := False;
  try
    inherited;
    if FEscrituraRecepcion <> nil then
      FClaveRevisionEnCurso := DataSet.FieldByName('SERIE_ALBC').AsString +
        #0 + DataSet.FieldByName('NUMERO_ALBC').AsString;
    SincronizarMovimientos;
    ConfirmarEscrituraRecepcion(DataSet);
    // La cabecera de un alta manual puede persistirse al añadir una línea.
    // Solo esa alta puede quedar pendiente de confirmación en la ficha.
    if EsAlta then
    begin
      FSerieRecepcionSinConfirmar := DataSet.FieldByName('SERIE_ALBC').AsString;
      FNumeroRecepcionSinConfirmar :=
        DataSet.FieldByName('NUMERO_ALBC').AsString;
    end;
  except
    CancelarEscrituraRecepcion(DataSet);
    raise;
  end;
end;

procedure TdmAlbaranesCompra.unqryTablaGBeforeDelete(DataSet: TDataSet);
var
  q: TUniQuery;
  sSerie: string;
  sNumero: string;
  iBloqueos: Integer;

  procedure AsignarDocumento;
  begin
    q.ParamByName('s').AsString := sSerie;
    q.ParamByName('n').AsString := sNumero;
  end;

begin
  inherited;
  ExigirDocumentoOrdenEditable(ConexionEscritura,
    DataSet.FieldByName('SERIE_ALBC').AsString,
    DataSet.FieldByName('NUMERO_ALBC').AsString, True);
  sSerie  := DataSet.FieldByName('SERIE_ALBC').AsString;
  sNumero := DataSet.FieldByName('NUMERO_ALBC').AsString;
  if (sSerie = '') or (sNumero = '') then
  begin
    Abort;
  end;
  q := TUniQuery.Create(nil);
  try
    q.Connection := unqryTablaG.Connection;
    q.SQL.Text :=
      'SELECT COUNT(*) AS N ' +
      '  FROM fza_albaranes_compra ' +
      ' WHERE SERIE_ALBC  = :s ' +
      '   AND NUMERO_ALBC = :n ' +
      '   AND (COALESCE(NUMERO_FAC_ALBC, '''') <> '''' ' +
      '    OR COALESCE(SERIE_FAC_ALBC, '''') <> '''')';
    AsignarDocumento;
    q.Open;
    iBloqueos := q.FieldByName('N').AsInteger;
    q.Close;
    if iBloqueos = 0 then
    begin
      q.SQL.Text :=
        'SELECT COUNT(*) AS N ' +
        '  FROM fza_albaranes_compra_lineas ' +
        ' WHERE SERIE_ALBC_ALBCLIN  = :s ' +
        '   AND NUMERO_ALBC_ALBCLIN = :n ' +
        '   AND (COALESCE(ESFACTURADA_ALBCLIN, ''N'') = ''S'' ' +
        '    OR COALESCE(NUMERO_FAC_ALBCLIN, '''') <> '''' ' +
        '    OR COALESCE(SERIE_FAC_ALBCLIN, '''') <> '''')';
      AsignarDocumento;
      q.Open;
      iBloqueos := q.FieldByName('N').AsInteger;
      q.Close;
    end;
    if iBloqueos = 0 then
    begin
      q.SQL.Text :=
        'SELECT COUNT(*) AS N ' +
        '  FROM fza_facturas_compra_lineas ' +
        ' WHERE SERIE_ALBC_FACCLIN  = :s ' +
        '   AND NUMERO_ALBC_FACCLIN = :n';
      AsignarDocumento;
      q.Open;
      iBloqueos := q.FieldByName('N').AsInteger;
      q.Close;
    end;
    if iBloqueos > 0 then
    begin
      NotificarAdvertencia(SAvisoAlbaranCompraFacturado);
      Abort;
    end;
    ExigirRecepcionEditable;
    if not FDescartandoAltaVacia and not SolicitarConfirmacion(
      Format(SPreguntaBorrarAlbaranCompra,
        [sSerie, sNumero])) then
    begin
      Abort;
    end;
    IniciarBorradoTransaccional;
    try
      if FDescartandoAltaVacia then
      begin
        ReservarRevisionRecepcion(sSerie, sNumero);
        if not HayAltaVaciaSinConfirmar then
          raise EValidacionBBDD.Create(SErrorAltaAlbaranYaNoVacia);
      end;
      ReponerPendientesAlBorrarAlbaranCompra(
        q.Connection, sSerie, sNumero, IdentidadSesion.Usuario);
      if not FDescartandoAltaVacia then
        ReservarRevisionRecepcion(sSerie, sNumero);
      AnotarVentasBorrando('');
      RevertirRecepcionAlbaranCompra(q.Connection, sSerie, sNumero,
        IdentidadSesion.Usuario);
      q.SQL.Text :=
        'DELETE FROM fza_albaranes_compra_celdas ' +
        ' WHERE SERIE_ALBC_ALBCCEL  = :s ' +
        '   AND NUMERO_ALBC_ALBCCEL = :n';
      AsignarDocumento;
      q.ExecSQL;
      q.SQL.Text :=
        'DELETE FROM fza_albaranes_compra_lineas ' +
        ' WHERE SERIE_ALBC_ALBCLIN  = :s ' +
        '   AND NUMERO_ALBC_ALBCLIN = :n';
      AsignarDocumento;
      q.ExecSQL;
      // Igual que al borrar el pedido (FZ-ISSUE-1106).
      DesvincularDocumentoSesionesCompra(
        q.Connection, cTipoDocSesionAlbaranCompra,
        sSerie, sNumero, IdentidadSesion.Usuario);
    except
      RevertirBorradoTransaccional;
      raise;
    end;
  finally
    FreeAndNil(q);
  end;
end;

procedure TdmAlbaranesCompra.unqryAlbaranesCompraLineasAfterInsert(
                                                       DataSet: TDataSet);
  function FieldByName(const ANombre: string): TField;
  begin
    Result := unqryAlbaranesCompraLineas.FieldByName(ANombre);
  end;
  function FindField(const ANombre: string): TField;
  begin
    Result := unqryAlbaranesCompraLineas.FindField(ANombre);
  end;
begin
  inherited;
  FieldByName('NUMERO_ALBC_ALBCLIN').AsString :=
      unqryTablaG.FieldByName('NUMERO_ALBC').AsString;
    FieldByName('SERIE_ALBC_ALBCLIN').AsString :=
      unqryTablaG.FieldByName('SERIE_ALBC').AsString;
    // Sin numero hasta grabar: el BeforePost asigna el definitivo con
    // el contador de lineas. Un 0000 parecia un error (FZ-ISSUE-224).
    FieldByName('LINEA_ALBCLIN').Clear;
    FieldByName('CANTIDAD_ALBCLIN').AsFloat := 1;
    FieldByName('PORCENTAJE_DTO_ALBCLIN').AsFloat := 0;
    if FindField('ESFACTURADA_ALBCLIN') <> nil then
      FieldByName('ESFACTURADA_ALBCLIN').AsString := 'N';
    // Auditoria estandar: las 4 columnas del libro de estilo bbdd §3.7
    // son NOT NULL sin default; hay que rellenarlas en alta. En BeforePost
    // tambien sobrescribimos USUARIO_MODIF para que refleje la ultima edicion.
    FieldByName('USUARIO_ALTA').AsString    := IdentidadSesion.Usuario;
    FieldByName('INSTANTE_ALTA').AsDateTime := Now;
  FieldByName('USUARIO_MODIF').AsString := IdentidadSesion.Usuario;
  FieldByName('INSTANTE_MODIF').AsDateTime := Now;
end;

// True si la linea tiene celdas del pivote antiguo (linea consolidada):
// su TOTAL_UNIDADES guarda el agregado por tallas y no debe machacarse
// con CANTIDAD. Las lineas del modelo contrato no tienen celdas.
function TdmAlbaranesCompra.LineaTieneCeldasPivote(
                                             DataSet: TDataSet): Boolean;
var
  q: TUniQuery;
begin
  q := TUniQuery.Create(nil);
  try
    q.Connection := unqryTablaG.Connection;
    q.SQL.Text :=
      'SELECT 1 ' +
      '  FROM fza_albaranes_compra_celdas ' +
      ' WHERE SERIE_ALBC_ALBCCEL  = :s ' +
      '   AND NUMERO_ALBC_ALBCCEL = :n ' +
      '   AND LINEA_ALBC_ALBCCEL  = :l ' +
      ' LIMIT 1';
    q.ParamByName('s').AsString :=
      DataSet.FieldByName('SERIE_ALBC_ALBCLIN').AsString;
    q.ParamByName('n').AsString :=
      DataSet.FieldByName('NUMERO_ALBC_ALBCLIN').AsString;
    q.ParamByName('l').AsString :=
      DataSet.FieldByName('LINEA_ALBCLIN').AsString;
    q.Open;
    Result := not q.Eof;
  finally
    FreeAndNil(q);
  end;
end;

procedure AplicarPesoNetoLinea(ADataSet: TDataSet);
var
  Bruto, Tara: TField;
begin
  Bruto := ADataSet.FieldByName('PESO_BRUTO_ALBCLIN');
  Tara := ADataSet.FieldByName('TARA_ALBCLIN');
  if Bruto.IsNull then
  begin
    if not Tara.IsNull then
      raise EValidacionBBDD.Create(SErrorTaraSinPesoBruto);
  end
  else
  begin
    if (Bruto.AsFloat <= 0) or (Tara.AsFloat < 0) or
       (Tara.AsFloat >= Bruto.AsFloat) then
      raise EValidacionBBDD.Create(SErrorPesosAlbaranInvalidos);
    ADataSet.FieldByName('CANTIDAD_ALBCLIN').AsFloat :=
      Bruto.AsFloat - Tara.AsFloat;
  end;
end;

procedure TdmAlbaranesCompra.PesoLineaCambiado(Sender: TField);
var
  Bruto, Tara: TField;
begin
  Bruto := Sender.DataSet.FieldByName('PESO_BRUTO_ALBCLIN');
  Tara := Sender.DataSet.FieldByName('TARA_ALBCLIN');
  if (Sender.DataSet.State in dsEditModes) and
     (not Bruto.IsNull or not Tara.IsNull) then
    if not Bruto.IsNull and
       (not Tara.IsNull or not EndsText('/RECOGIDA',
        Sender.DataSet.FieldByName('CODIGO_UNIDAD_ALBCLIN').AsString)) and
       (Tara.AsFloat >= 0) and
       (Bruto.AsFloat > Tara.AsFloat) then
      AplicarPesoNetoLinea(Sender.DataSet)
    else
      Sender.DataSet.FieldByName('CANTIDAD_ALBCLIN').AsFloat := 0;
end;

procedure TdmAlbaranesCompra.ImporteLineaCambiado(Sender: TField);
begin
  ActualizarImporteLineaCompra(Sender, 'ALBCLIN');
end;

procedure TdmAlbaranesCompra.unqryAlbaranesCompraLineasAfterOpen(
  DataSet: TDataSet);
begin
  DataSet.FieldByName('PESO_BRUTO_ALBCLIN').OnChange := PesoLineaCambiado;
  DataSet.FieldByName('TARA_ALBCLIN').OnChange := PesoLineaCambiado;
  DataSet.FieldByName('CANTIDAD_ALBCLIN').OnChange := ImporteLineaCambiado;
  DataSet.FieldByName('PORCENTAJE_DTO_ALBCLIN').OnChange :=
    ImporteLineaCambiado;
  DataSet.FieldByName('PRECIO_COMPRA_SIVA_ARTICULO_ALBCLIN').OnChange :=
    ImporteLineaCambiado;
end;

// FZ-ISSUE-2692: al elegir el color se abre una fila sin recepción.
// El lote se valida y se registra al introducir unidades en cada talla.
function TdmAlbaranesCompra.FilaTallasSinUnidades(DataSet: TDataSet): Boolean;
begin
  Result := FEntradaPorTallas and
    (DataSet.FieldByName('CANTIDAD_ALBCLIN').AsFloat = 0);
end;

procedure TdmAlbaranesCompra.unqryAlbaranesCompraLineasBeforePost(
                                                       DataSet: TDataSet);
var
  sSku, sArt: string;
  function FieldByName(const ANombre: string): TField;
  begin
    Result := unqryAlbaranesCompraLineas.FieldByName(ANombre);
  end;
  function FindField(const ANombre: string): TField;
  begin
    Result := unqryAlbaranesCompraLineas.FindField(ANombre);
  end;
begin
  if not FDesempaquetandoAtributos and
     (DataSet.FieldByName('CANTIDAD_ALBCLIN').AsFloat < 0) then
    raise EValidacionBBDD.Create(SCantidadAlbaranCompraNegativa);
  if FDiferirRecogida and not FDesempaquetandoAtributos and
     (((unqryTablaG.State = dsInsert) and EsAlbaranReagp) or
      EndsText('/RECOGIDA',
        DataSet.FieldByName('CODIGO_UNIDAD_ALBCLIN').AsString)) then
    Abort;
  inherited;
  ExigirDocumentoOrdenEditable(ConexionEscritura,
    DataSet.FieldByName('SERIE_ALBC_ALBCLIN').AsString,
    DataSet.FieldByName('NUMERO_ALBC_ALBCLIN').AsString, True);
  // Desempaquetado ATTR en curso: post descriptivo, sin logica fiscal.
  if not FDesempaquetandoAtributos then
  begin
  // Linea vacia (sin articulo ni SKU): cancelar silenciosamente. El cxGrid
  // hace Post automatico al navegar con flechas (OptionsData.Appending); si
  // la linea es un placeholder vacio que el usuario creo sin querer, el Post
  // fallaria con 'Field LINEA_ALBCLIN must have a value'. Cancel diferido +
  // Abort la descarta sin molestar al usuario. Mismo patron que Sesiones.
  if (Trim(unqryAlbaranesCompraLineas.FieldByName(
             'CODIGO_ART_ALBCLIN').AsString) = '') and
     (Trim(unqryAlbaranesCompraLineas.FieldByName(
             'CODIGO_UNIDAD_ALBCLIN').AsString) = '') then
  begin
    TThread.RemoveQueuedEvents(CancelarLineaVaciaDiferida);
    ValidarCantidadSinArticulo(DataSet, 'ALBCLIN');
    TThread.ForceQueue(nil, CancelarLineaVaciaDiferida);
    Abort;
  end;
  if not EsAlbaranReagp and
     ((Trim(unqryAlbaranesCompraLineas.FieldByName(
              'CODIGO_ART_ALBCLIN').AsString) <> '') or
      (Trim(unqryAlbaranesCompraLineas.FieldByName(
              'CODIGO_UNIDAD_ALBCLIN').AsString) <> '')) and
     ((Trim(unqryTablaG.FieldByName(
              'CODIGO_PRV_ALBC').AsString) = '') or
      (Trim(unqryTablaG.FieldByName(
              'CODIGO_PRV_ALBC').AsString) = '0')) then
  begin
    NotificarAdvertencia(
      SErrorProveedorNoSeleccionadoBuscarArticulos);
    Abort;
  end;
  ValidarPreciosCompra(DataSet, 'ALBCLIN');
  IniciarEscrituraRecepcion(DataSet);
  try
    AsignarNumeroLineaAlbaranCompra(DataSet);
    // Acepta articulo, SKU, codigo de barras o referencia de proveedor.
    NormalizarArticuloSkuEnDataSet(ConexionEscritura,
      unqryAlbaranesCompraLineas, 'CODIGO_ART_ALBCLIN',
      'CODIGO_UNIDAD_ALBCLIN');
    // FZ-ISSUE-520: un SKU dado de baja no recibe existencias.
    ExigirSkuActivoEnDataSet(ConexionEscritura, unqryAlbaranesCompraLineas,
      'CODIGO_ART_ALBCLIN', 'CODIGO_UNIDAD_ALBCLIN', SErrorSkuCompraNoActivo);
    ExigirSkuCompletoEnDataSet(ConexionEscritura, DataSet,
      'CODIGO_ART_ALBCLIN', 'CODIGO_UNIDAD_ALBCLIN');
    AplicarPesoNetoLinea(DataSet);
    PrepararRecogida(ConexionEscritura, unqryTablaG, DataSet,
      RecogidasEnUso(ParametrosApp));
    PrepararReposicionLinea(ConexionEscritura, unqryAlbaranesCompraLineas,
      'ALBCLIN', IdentidadSesion.Usuario, ParametrosApp, unqryTablaG);
    // F-LOTEC-013: antes de los totales (una serie deja la línea en 1).
    if Assigned(FLotesLineas) and not FilaTallasSinUnidades(DataSet) then
      FLotesLineas.AntesDePostLinea(unqryAlbaranesCompraLineas,
        DocumentoLotes, FEntradaPorTallas);
    // Modelo contrato (una linea por SKU): TOTAL_UNIDADES acompana a
    // CANTIDAD. La vista de cabecera lo prefiere al contar prendas y se
    // quedaba con el valor antiguo al editar cantidades en el pivote.
    // Tambien aplica a lineas sin SKU (escalares); solo se respeta el
    // agregado de las consolidadas del pivote antiguo (con celdas).
    // Despues de los lotes: repartir series deja la linea en 1 y antes
    // se quedaba con la cantidad original (FZ-ISSUE-320).
    if (DataSet.FindField('TOTAL_UNIDADES_ALBCLIN') <> nil) and
       (DataSet.FindField('CANTIDAD_ALBCLIN') <> nil) then
    begin
      if (Trim(DataSet.FieldByName('CODIGO_UNIDAD_ALBCLIN').AsString) <> '')
         or (not LineaTieneCeldasPivote(DataSet)) then
        DataSet.FieldByName('TOTAL_UNIDADES_ALBCLIN').AsFloat :=
          DataSet.FieldByName('CANTIDAD_ALBCLIN').AsFloat;
    end;
    // Refrescamos auditoria en cada Post (edicion / alta nueva).
    if FindField('USUARIO_MODIF') <> nil then
      FieldByName('USUARIO_MODIF').AsString   := IdentidadSesion.Usuario;
    if FindField('INSTANTE_MODIF') <> nil then
      FieldByName('INSTANTE_MODIF').AsDateTime:= Now;
    // En alta (State=dsInsert) tambien los campos *_ALTA por si
    // AfterInsert no los puso (p.ej. inserciones programaticas).
    if (DataSet.State = dsInsert) then
    begin
      if (FindField('USUARIO_ALTA') <> nil) and
         (FieldByName('USUARIO_ALTA').AsString = '') then
        FieldByName('USUARIO_ALTA').AsString := IdentidadSesion.Usuario;
      if (FindField('INSTANTE_ALTA') <> nil) and
         FieldByName('INSTANTE_ALTA').IsNull then
        FieldByName('INSTANTE_ALTA').AsDateTime := Now;
    end;

    // Si el usuario tecleo un SKU pero no el articulo, lo deducimos
    // consultando fza_articulos_skus (mismo patron que en venta).
    if (FindField('CODIGO_UNIDAD_ALBCLIN') <> nil) and
       (FindField('CODIGO_ART_ALBCLIN') <> nil) then
    begin
      sSku := Trim(FieldByName('CODIGO_UNIDAD_ALBCLIN').AsString);
      sArt := Trim(FieldByName('CODIGO_ART_ALBCLIN').AsString);
      if (sSku <> '') and (sArt = '') then
      begin
        unqrySkusAlbc.Close;
        unqrySkusAlbc.ParamByName('pSKU').AsString := sSku;
        unqrySkusAlbc.Open;
        if not unqrySkusAlbc.Eof then
          FieldByName('CODIGO_ART_ALBCLIN').AsString :=
            unqrySkusAlbc.FieldByName('CODIGO_ART_SKU').AsString;
        unqrySkusAlbc.Close;
      end;
    end;
    PrepararLineaFiscalCompra(CrearLecturasImpuestos(ConexionEscritura),
      unqryTablaG,
      unqryAlbaranesCompraLineas, 'ALBC', 'ALBCLIN', 'TOTAL_ALBCLIN');
    RecordarPedidoLinea(DataSet);
  except
    CancelarEscrituraRecepcion(DataSet);
    raise;
  end;
  end;
end;

procedure TdmAlbaranesCompra.AsignarNumeroLineaAlbaranCompra(
                                                       DataSet: TDataSet);
var
  iNuevaLinea: Integer;
  sLinea: string;
  sNumero: string;
  sSerie: string;
begin
  if DataSet.FindField('LINEA_ALBCLIN') <> nil then
  begin
    sLinea := Trim(DataSet.FieldByName('LINEA_ALBCLIN').AsString);
    sNumero := Trim(unqryTablaG.FieldByName('NUMERO_ALBC').AsString);
    sSerie  := Trim(unqryTablaG.FieldByName('SERIE_ALBC').AsString);
    if (sLinea = '') or (StrToIntDef(sLinea, 0) = 0) or
       ((DataSet.State = dsInsert) and
        LineaDocExiste(CrearContadorLineasDocumento(ConexionEscritura),
          LIN_ALBARANES_COMPRA, sSerie,
          sNumero, sLinea)) then
    begin
      if (sNumero = '') or (sNumero = '0') or (sSerie = '') then
        raise Exception.Create(SErrorCabeceraAlbaranSinGrabar);
      if DataSet.FindField('NUMERO_ALBC_ALBCLIN') <> nil then
        DataSet.FieldByName('NUMERO_ALBC_ALBCLIN').AsString := sNumero;
      if DataSet.FindField('SERIE_ALBC_ALBCLIN') <> nil then
        DataSet.FieldByName('SERIE_ALBC_ALBCLIN').AsString := sSerie;
      iNuevaLinea := GetSiguienteLineaDocLibre(
        CrearContadorLineasDocumento(ConexionEscritura),
        CONT_ALBARANES_COMPRA, LIN_ALBARANES_COMPRA, sSerie, sNumero);
      if iNuevaLinea = 0 then
      begin
        iNuevaLinea := StrToIntDef(
          unqryTablaG.FieldByName('CONTADOR_LINEAS_ALBC').AsString, 0) + 10;
      end;
      AsignarCampoTextoSiEditable(
        unqryTablaG,
        'CONTADOR_LINEAS_ALBC',
        Format('%.8d', [iNuevaLinea]));
      DataSet.FieldByName('LINEA_ALBCLIN').AsString :=
        Format('%.4d', [iNuevaLinea]);
    end;
  end;
end;

destructor TdmAlbaranesCompra.Destroy;
begin
  FreeAndNil(FTiposIvaPrevisualizados);
  FreeAndNil(FRevisionesPendientes);
  FreeAndNil(FRevisionesConfirmadas);
  FreeAndNil(FLotesLineas);
  FreeAndNil(FVentasBorrando);
  FreeAndNil(FVentasBorradas);
  inherited;
end;

procedure TdmAlbaranesCompra.ConfigurarLotesLineas(
  const AConfig: TConfiguracionLotesLineas);
var
  rConfig: TConfiguracionLotesLineas;
begin
  FreeAndNil(FLotesLineas);
  if Assigned(AConfig.Lectura) then
  begin
    // Las series pertenecen a la misma compra: conservan su precio y dto.
    // El lector volvería a proponer el coste neto recién actualizado.
    rConfig := AConfig;
    rConfig.CopiarLineasPendientes := True;
    FLotesLineas := TLotesLineasDocumento.Create(rConfig);
  end;
end;

function TdmAlbaranesCompra.DocumentoLotes: TDocumentoLineaLote;
begin
  Result := Default(TDocumentoLineaLote);
  Result.TipoDocumento := 'AC';
  Result.Serie := Trim(unqryTablaG.FieldByName('SERIE_ALBC').AsString);
  Result.Numero := Trim(unqryTablaG.FieldByName('NUMERO_ALBC').AsString);
  Result.CodigoAlmacen :=
    Trim(unqryTablaG.FieldByName('CODIGO_ALM_ALBC').AsString);
  if EsAlbaranReagp and
     (unqryTablaG.FieldByName('LOTE_CAMPO_ALBC').AsString <> '') then
    Result.CodigoProveedor :=
      Trim(unqryTablaG.FieldByName('CODIGO_CLI_ALBC').AsString)
  else
    Result.CodigoProveedor :=
      Trim(unqryTablaG.FieldByName('CODIGO_PRV_ALBC').AsString);
end;

// Tras el borrado el cursor ya no identifica la línea de origen.
// Conservar su clave también al cambiar la cantidad, antes de copiar lotes.
procedure TdmAlbaranesCompra.RecordarPedidoLinea(DataSet: TDataSet);
var
  Cantidad: TField;
begin
  FOrigenRecepcion.Linea := '';
  Cantidad := DataSet.FieldByName('CANTIDAD_ALBCLIN');
  if (DataSet.State <> dsEdit) or
     not VarSameValue(Cantidad.OldValue, Cantidad.Value) then
  begin
    FOrigenRecepcion.Serie :=
      Trim(DataSet.FieldByName('SERIE_PEDC_ALBCLIN').AsString);
    FOrigenRecepcion.Numero :=
      Trim(DataSet.FieldByName('NUMERO_PEDC_ALBCLIN').AsString);
    FOrigenRecepcion.Linea :=
      Trim(DataSet.FieldByName('LINEA_PEDC_ALBCLIN').AsString);
  end;
end;

procedure TdmAlbaranesCompra.ActualizarPedidoLinea;
begin
  if (FOrigenRecepcion.Serie <> '') and (FOrigenRecepcion.Numero <> '') and
     (FOrigenRecepcion.Linea <> '') then
    RecalcularRecepcionLineaPedidoCompra(ConexionEscritura,
      FOrigenRecepcion.Serie, FOrigenRecepcion.Numero,
      FOrigenRecepcion.Linea, IdentidadSesion.Usuario);
  FOrigenRecepcion.Linea := '';
end;

procedure TdmAlbaranesCompra.unqryAlbaranesCompraLineasAfterPost(
                                                       DataSet: TDataSet);
begin
  try
    inherited;
    if not FDesempaquetandoAtributos then
      ActualizarPedidoLinea;
    // Antes de copiar lotes pendientes: el cursor cambiará de línea.
    if not FilaTallasSinUnidades(DataSet) then
    begin
      GenerarCodigoLoteLinea(TUniQuery(DataSet).Connection, DataSet,
        'ALBCLIN', IdentidadSesion.Usuario, ParametrosApp);
      if Assigned(FLotesLineas) then
        FLotesLineas.DespuesDePostLinea;
    end;
    GuardarTotalesTrasCambiarLineas;
    ConfirmarEscrituraRecepcion(DataSet);
  except
    on E: Exception do
    begin
      CancelarEscrituraRecepcion(DataSet, E);
      raise;
    end;
  end;
  NotificarLineasConfirmadas;
end;

procedure TdmAlbaranesCompra.unqryAlbaranesCompraLineasAfterDelete(
                                                       DataSet: TDataSet);
begin
  try
    inherited;
    ActualizarPedidoLinea;
    GuardarTotalesTrasCambiarLineas;
    ConfirmarEscrituraRecepcion(DataSet);
  except
    CancelarEscrituraRecepcion(DataSet);
    raise;
  end;
  ConfirmarVentasBorrando;
end;

procedure TdmAlbaranesCompra.CabeceraAfterDelete(DataSet: TDataSet);
begin
  ConfirmarBorradoTransaccional(DataSet);
  ConfirmarVentasBorrando;
end;

procedure TdmAlbaranesCompra.GetCodigoAutoAlbaranCompra;
var
  iNumero: Int64;
  sNumero: string;
begin
  if Trim(unqryTablaG.FieldByName('SERIE_ALBC').AsString) = '' then
  begin
    NotificarAdvertencia(SErrorSerieOpcionesDocumento);
    Abort;
  end;
  unstrdprcGetContadorAlbc.Params.Clear;
  unstrdprcGetContadorAlbc.Params.CreateParam(
    ftString, 'pserie', ptInput);
  unstrdprcGetContadorAlbc.Params.CreateParam(
    ftString, 'ptipodoc', ptInput);
  unstrdprcGetContadorAlbc.Params.CreateParam(
    ftString, 'pEMPRESA_CONTADOR', ptInput);
  unstrdprcGetContadorAlbc.Params.CreateParam(
    ftString, 'pUSUARIOMODIF', ptInput);
  unstrdprcGetContadorAlbc.Params.CreateParam(
    ftString, 'pcont', ptOutput);
  unstrdprcGetContadorAlbc.ParamByName('pserie').AsString :=
    unqryTablaG.FieldByName('SERIE_ALBC').AsString;
  unstrdprcGetContadorAlbc.ParamByName('ptipodoc').AsString :=
    CrearConfiguracionDocumento(tdAlbaran, sdCompra).TipoContador;
  unstrdprcGetContadorAlbc.ParamByName('pUSUARIOMODIF').AsString :=
    IdentidadSesion.Usuario;
  unstrdprcGetContadorAlbc.ParamByName(
    'pEMPRESA_CONTADOR').AsString :=
    unqryTablaG.FieldByName('CODIGO_EMP_ALBC').AsString;
  EjecutarContadorDocumento(unstrdprcGetContadorAlbc);
  sNumero := Trim(
    unstrdprcGetContadorAlbc.ParamByName('pcont').AsString);
  if (sNumero = '') or (not TryStrToInt64(sNumero, iNumero)) or
     (iNumero <= 0) then
    raise Exception.Create(Format(SErrorContadorAlbaranCompra,
      [unqryTablaG.FieldByName('SERIE_ALBC').AsString,
       unqryTablaG.FieldByName('CODIGO_EMP_ALBC').AsString]));
  unqryTablaG.FieldByName('NUMERO_ALBC').AsString := sNumero;
end;

procedure TdmAlbaranesCompra.PrevisualizarTotales(ADestino: TClientDataSet);
var
  Campo: TField;
  Linea: TDataSet;
  Consulta: TUniQuery;
  Neto: Double;
begin
  ADestino.Close;
  ADestino.FieldDefs.Clear;
  for Campo in unqryTablaG.Fields do
    if Campo.FieldName.StartsWith('TOTAL_') or
       Campo.FieldName.StartsWith('PORCENTAJE_') then
      ADestino.FieldDefs.Add(Campo.FieldName, ftFloat)
    else if Campo.FieldName.StartsWith('ESIVA_') or
       (Campo.FieldName = 'MODALIDAD_ALBC') or
       (Campo.FieldName = 'CODIGO_EMP_ALBC') or
       (Campo.FieldName = 'CODIGO_IVA_ALBC') then
      ADestino.FieldDefs.Add(Campo.FieldName, ftWideString, 64);
  ADestino.CreateDataSet;
  ADestino.Append;
  for Campo in ADestino.Fields do
    Campo.Value := unqryTablaG.FieldByName(Campo.FieldName).Value;

  Linea := unqryAlbaranesCompraLineas;
  Neto := CalcularPrecioNetoCompra(
    Linea.FieldByName('PRECIO_COMPRA_SIVA_ARTICULO_ALBCLIN').AsFloat,
    Linea.FieldByName('PORCENTAJE_DTO_ALBCLIN').AsFloat);
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := ConexionEscritura;
    Consulta.SQL.Text :=
      'SELECT TOTAL_ALBCLIN, TIPO_IVA_ARTICULO_ALBCLIN, ' +
      'PORCENTAJE_IVA_ALBCLIN FROM fza_albaranes_compra_lineas ' +
      'WHERE SERIE_ALBC_ALBCLIN = :serie AND NUMERO_ALBC_ALBCLIN = :num ' +
      'AND NOT (LINEA_ALBCLIN <=> :linea) ' +
      'UNION ALL SELECT :importe, ''E'', 0';
    Consulta.ParamByName('serie').Value :=
      unqryTablaG.FieldByName('SERIE_ALBC').Value;
    Consulta.ParamByName('num').Value :=
      unqryTablaG.FieldByName('NUMERO_ALBC').Value;
    Consulta.ParamByName('linea').DataType := ftString;
    if Linea.State = dsEdit then
      Consulta.ParamByName('linea').AsString :=
        Linea.FieldByName('LINEA_ALBCLIN').AsString
    else
      Consulta.ParamByName('linea').Clear;
    Consulta.ParamByName('importe').AsFloat := RedondearACentimos(
      Neto * Linea.FieldByName('CANTIDAD_ALBCLIN').AsFloat);
    Consulta.Open;
    CalcularImportes(ADestino, Consulta);
    ADestino.Post;
  finally
    Consulta.Free;
  end;
end;

procedure TdmAlbaranesCompra.CalcularImportes(ACabecera, ALineas: TDataSet);
var
  Base, Compensacion, Retencion: Currency;
begin
  CalcularTotalesDocumentoCompra(
    CrearLecturasImpuestos(ConexionEscritura), ACabecera,
    ALineas, 'ALBC', 'TOTAL_ALBCLIN',
    'TIPO_IVA_ARTICULO_ALBCLIN', 'PORCENTAJE_IVA_ALBCLIN');
  if EsAlbaranReagp then
  begin
    Base := ACabecera.FieldByName('TOTAL_BASES_ALBC').AsCurrency;
    Compensacion := CalcularCompensacionAgricola(Base,
      ACabecera.FieldByName(
        'PORCENTAJE_COMPENSACION_ALBC').AsCurrency);
    Retencion := CalcularRetencionAgricola(Base, Compensacion,
      ACabecera.FieldByName('PORCENTAJE_RETENCION_ALBC').AsCurrency);
    ACabecera.FieldByName('TOTAL_COMPENSACION_ALBC').AsCurrency :=
      Compensacion;
    ACabecera.FieldByName('TOTAL_RETENCION_ALBC').AsCurrency :=
      Retencion;
    ACabecera.FieldByName('TOTAL_LIQUIDO_ALBC').AsCurrency :=
      Base + Compensacion - Retencion -
      ACabecera.FieldByName('TOTAL_DTO_FINANCIERO_ALBC').AsCurrency;
  end;
end;

procedure TdmAlbaranesCompra.CalcularTotalesAlbaranCompra;
var
  oLineasGrabadas: TUniQuery;
begin
  // Los posts del desempaquetado ATTR no alteran importes: saltar el
  // recalculo por linea (cascada de consultas de IVA al navegar).
  if not FDesempaquetandoAtributos then
  begin
    // Reorganizacion en bloque en curso: un unico recalculo al Finalizar.
    if FReorganizandoLineas > 0 then
      FReorganizacionPendiente := True
    else if unqryTablaG.Active and
      ((unqryTablaG.State = dsInsert) or not unqryTablaG.IsEmpty) then
    begin
      // Recorrer el detalle del grid puede publicar una línea pendiente
      // y volver a grabar la cabecera desde AfterPost.
      oLineasGrabadas := TUniQuery.Create(nil);
      try
        oLineasGrabadas.Connection := ConexionEscritura;
        oLineasGrabadas.SQL.Text := unqryAlbaranesCompraLineas.SQL.Text;
        oLineasGrabadas.ParamByName('SERIE_ALBC').AsString :=
          unqryTablaG.FieldByName('SERIE_ALBC').AsString;
        oLineasGrabadas.ParamByName('NUMERO_ALBC').AsString :=
          unqryTablaG.FieldByName('NUMERO_ALBC').AsString;
        oLineasGrabadas.Open;
        CalcularImportes(unqryTablaG, oLineasGrabadas);
      finally
        FreeAndNil(oLineasGrabadas);
      end;
    end;
  end;
end;

procedure TdmAlbaranesCompra.GuardarTotalesTrasCambiarLineas;
begin
  if not FDesempaquetandoAtributos then
  begin
    if FReorganizandoLineas > 0 then
      FReorganizacionPendiente := True
    else if unqryTablaG.Active and not unqryTablaG.IsEmpty then
    begin
      // La cabecera visible puede tener ya los importes tras un reintento.
      // Escribirlos dentro de la transacción de la línea en cualquier caso.
      if not (unqryTablaG.State in dsEditModes) then
        unqryTablaG.Edit;
      // BeforePost recalcula desde las líneas grabadas y AfterPost
      // sincroniza los movimientos en la misma conexión.
      unqryTablaG.Post;
      // Neto líneas es un agregado de la vista, fuera del UPDATE.
      unqryTablaG.RefreshRecord;
    end;
  end;
end;

function TdmAlbaranesCompra.HayLineasMovimiento(const ASerie,
  ANumero: string): Boolean;
var
  q: TUniQuery;
begin
  q := TUniQuery.Create(nil);
  try
    q.Connection := unqryTablaG.Connection;
    q.SQL.Text :=
      'SELECT COUNT(*) AS N ' +
      '  FROM fza_albaranes_compra_lineas ' +
      ' WHERE SERIE_ALBC_ALBCLIN  = :s ' +
      '   AND NUMERO_ALBC_ALBCLIN = :n ' +
      '   AND IFNULL(CANTIDAD_ALBCLIN, 0) <> 0';
    q.ParamByName('s').AsString := ASerie;
    q.ParamByName('n').AsString := ANumero;
    q.Open;
    Result := q.FieldByName('N').AsInteger > 0;
  finally
    FreeAndNil(q);
  end;
end;

procedure TdmAlbaranesCompra.RefrescarMovimientosProveedor;
begin
  if unqryMovimientosProveedor.Active then
  begin
    unqryMovimientosProveedor.Close;
    unqryMovimientosProveedor.Open;
  end;
end;

procedure TdmAlbaranesCompra.SincronizarMovimientos;
var
  bTransaccionPropia: Boolean;
  sNumero: string;
  sSerie: string;
begin
  // Los posts del desempaquetado ATTR no tocan cantidades ni SKUs:
  // saltar el borrado/recreacion de movimientos y recalculo de PMP.
  if not FDesempaquetandoAtributos then
  begin
    // La reorganizacion pospone la regeneracion completa de movimientos.
    if FReorganizandoLineas > 0 then
      FReorganizacionPendiente := True
    else if unqryTablaG.Active and (not unqryTablaG.IsEmpty) then
    begin
      sSerie := Trim(unqryTablaG.FieldByName('SERIE_ALBC').AsString);
      sNumero := Trim(unqryTablaG.FieldByName('NUMERO_ALBC').AsString);
      if (sSerie <> '') and (sNumero <> '') and (sNumero <> '0') then
      begin
        bTransaccionPropia := not unqryTablaG.Connection.InTransaction;
        if bTransaccionPropia then
          unqryTablaG.Connection.StartTransaction;
        try
          if not BloquearAlbaranCompra(
            unqryTablaG.Connection, sSerie, sNumero) then
            raise Exception.Create(SErrorAlbaranCompraNoActivo);
          inLibAlbaranesCompraMovimientos.
            RevertirMovimientosDesdeAlbaranCompra(
            CrearMovimientosAlbaranCompraUniDAC(unqryTablaG.Connection),
            sSerie, sNumero, IdentidadSesion.Usuario);
          if HayLineasMovimiento(sSerie, sNumero) then
            inLibAlbaranesCompraMovimientos.
              GenerarMovimientosDesdeAlbaranCompra(
                CrearMovimientosAlbaranCompraUniDAC(
                  unqryTablaG.Connection),
                sSerie, sNumero, IdentidadSesion.Usuario);
          if bTransaccionPropia then
            unqryTablaG.Connection.Commit;
        except
          if bTransaccionPropia and
             unqryTablaG.Connection.InTransaction then
            unqryTablaG.Connection.Rollback;
          raise;
        end;
        RefrescarMovimientosProveedor;
        if not unqryTablaG.Connection.InTransaction then
          SolicitarProcesadoPrestaShop;
      end;
    end;
  end;
end;

function TdmAlbaranesCompra.HayRecepcionSinConfirmar: Boolean;
begin
  Result := unqryTablaG.Active and not unqryTablaG.IsEmpty and
    (FSerieRecepcionSinConfirmar <> '') and
    (FNumeroRecepcionSinConfirmar <> '') and
    (unqryTablaG.FieldByName('SERIE_ALBC').AsString =
      FSerieRecepcionSinConfirmar) and
    (unqryTablaG.FieldByName('NUMERO_ALBC').AsString =
      FNumeroRecepcionSinConfirmar);
end;

function TdmAlbaranesCompra.HayAltaVaciaSinConfirmar: Boolean;
var
  Consulta: TUniQuery;
begin
  Result := False;
  if HayRecepcionSinConfirmar then
  begin
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := ConexionEscritura;
      Consulta.SQL.Text :=
        'SELECT 1 FROM fza_albaranes_compra A ' +
        'WHERE A.SERIE_ALBC = :SERIE AND A.NUMERO_ALBC = :NUMERO ' +
        'AND A.ESTADO_ALBC = ''ABIERTO'' ' +
        'AND NOT EXISTS (SELECT 1 FROM fza_albaranes_compra_lineas L ' +
        '  WHERE L.SERIE_ALBC_ALBCLIN = A.SERIE_ALBC ' +
        '    AND L.NUMERO_ALBC_ALBCLIN = A.NUMERO_ALBC) ' +
        'AND NOT EXISTS (SELECT 1 FROM fza_movimientos_almacen M ' +
        '  WHERE M.TIPO_DOC_MOV = ''AC'' AND M.ESACTIVO_MOV = ''S'' ' +
        '    AND M.SERIE_DOC_MOV = A.SERIE_ALBC ' +
        '    AND M.NUMERO_DOC_MOV = A.NUMERO_ALBC)';
      Consulta.ParamByName('SERIE').AsString := FSerieRecepcionSinConfirmar;
      Consulta.ParamByName('NUMERO').AsString := FNumeroRecepcionSinConfirmar;
      Consulta.Open;
      Result := not Consulta.IsEmpty;
    finally
      Consulta.Free;
    end;
  end;
end;

procedure TdmAlbaranesCompra.DescartarAltaVaciaSinConfirmar;
var
  Serie, Numero: string;
  EsRecogida: Boolean;
begin
  if (unqryTablaG.State = dsBrowse) and HayAltaVaciaSinConfirmar then
  begin
    Serie := FSerieRecepcionSinConfirmar;
    Numero := FNumeroRecepcionSinConfirmar;
    EsRecogida := RecogidasEnUso(ParametrosApp) and
      EmpresaTrufa(ConexionEscritura,
        unqryTablaG.FieldByName('CODIGO_EMP_ALBC').AsString);
    FDescartandoAltaVacia := True;
    try
      unqryTablaG.Delete;
    finally
      FDescartandoAltaVacia := False;
    end;
    ConfirmarRecepcion;
    if EsRecogida then
      NotificarAdvertencia(Format(SAvisoNumeracionRecogidaDescartada,
        [Serie, Numero]))
    else
      NotificarInformacion(Format(SInfoAltaAlbaranVaciaDescartada,
        [Serie, Numero]));
  end;
end;

function TdmAlbaranesCompra.HayLineasGrabadasSinAvisar: Boolean;
var
  Serie, Numero: string;
begin
  Result := False;
  if (FClaveLineasGrabadas <> '') and unqryTablaG.Active and
     not unqryTablaG.IsEmpty and (unqryTablaG.State <> dsInsert) then
  begin
    ClaveRecepcionCargada(Serie, Numero);
    Result := FClaveLineasGrabadas = Serie + #0 + Numero;
  end;
end;

procedure TdmAlbaranesCompra.ReconocerLineasGrabadas;
begin
  if HayLineasGrabadasSinAvisar then
    FClaveLineasGrabadas := '';
end;

procedure TdmAlbaranesCompra.ConfirmarRecepcion;
begin
  ReconocerLineasGrabadas;
  FSerieRecepcionSinConfirmar := '';
  FNumeroRecepcionSinConfirmar := '';
end;

function TdmAlbaranesCompra.TieneEntradasStock: Boolean;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    oConsulta.SQL.Text :=
      'SELECT 1 FROM fza_movimientos_almacen ' +
      'WHERE TIPO_DOC_MOV = :TIPO AND SERIE_DOC_MOV = :SERIE ' +
      'AND NUMERO_DOC_MOV = :NUMERO AND ESACTIVO_MOV = ''S'' ' +
      'AND TIPO_MOV = ''E'' AND CANTIDAD_MOV <> 0 LIMIT 1';
    oConsulta.ParamByName('TIPO').AsString := 'AC';
    oConsulta.ParamByName('SERIE').AsString :=
      unqryTablaG.FieldByName('SERIE_ALBC').AsString;
    oConsulta.ParamByName('NUMERO').AsString :=
      unqryTablaG.FieldByName('NUMERO_ALBC').AsString;
    oConsulta.Open;
    Result := not oConsulta.IsEmpty;
  finally
    FreeAndNil(oConsulta);
  end;
end;

const
  // Entradas del albarán con ventas posteriores del mismo SKU y almacén.
  SQL_VENTAS_POSTERIORES =
    '  FROM fza_movimientos_almacen D ' +
    '  JOIN fza_movimientos_almacen V ' +
    '    ON V.CODIGO_ALM_MOV = D.CODIGO_ALM_MOV ' +
    '   AND V.CODIGO_UNIDAD_MOV = D.CODIGO_UNIDAD_MOV ' +
    '   AND V.ESACTIVO_MOV = ''S'' AND V.TIPO_DOC_MOV = ''VE'' ' +
    '   AND V.TIPO_MOV = ''S'' AND V.FECHA_MOV > D.FECHA_MOV ' +
    ' WHERE D.TIPO_DOC_MOV = :TIPO AND D.SERIE_DOC_MOV = :SERIE ' +
    '   AND D.NUMERO_DOC_MOV = :NUMERO AND D.ESACTIVO_MOV = ''S'' ' +
    '   AND D.TIPO_MOV = ''E'' AND D.CANTIDAD_MOV <> 0';

// FZ-ISSUE-2084: ventas ya registradas, de los mismos SKU y almacén, con
// fecha posterior a las entradas de este albarán. El recálculo cronológico
// del precio medio les cambia el coste.
function TdmAlbaranesCompra.VentasPosterioresAlAlbaran: Integer;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    oConsulta.SQL.Text :=
      'SELECT COUNT(DISTINCT V.SERIE_DOC_MOV, V.NUMERO_DOC_MOV) VENTAS ' +
      SQL_VENTAS_POSTERIORES;
    oConsulta.ParamByName('TIPO').AsString := 'AC';
    oConsulta.ParamByName('SERIE').AsString :=
      unqryTablaG.FieldByName('SERIE_ALBC').AsString;
    oConsulta.ParamByName('NUMERO').AsString :=
      unqryTablaG.FieldByName('NUMERO_ALBC').AsString;
    oConsulta.Open;
    Result := oConsulta.FieldByName('VENTAS').AsInteger;
  finally
    FreeAndNil(oConsulta);
  end;
end;

// Se miran antes de borrar: después ya no quedan las entradas. Con ASku
// vacío, las de todo el albarán.
procedure TdmAlbaranesCompra.AnotarVentasBorrando(const ASku: string);
var
  oConsulta: TUniQuery;
begin
  FVentasBorrando.Clear;
  // Al reorganizar, las líneas se borran para volver a escribirse.
  if FReorganizandoLineas = 0 then
  begin
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := ConexionEscritura;
      oConsulta.SQL.Text :=
        'SELECT DISTINCT V.SERIE_DOC_MOV, V.NUMERO_DOC_MOV ' +
        SQL_VENTAS_POSTERIORES + ' AND (:SKU = '''' OR ' +
        'D.CODIGO_UNIDAD_MOV = :SKU OR LEFT(D.CODIGO_UNIDAD_MOV, ' +
        'CHAR_LENGTH(:SKU) + 1) = CONCAT(:SKU, ''/''))';
      oConsulta.ParamByName('TIPO').AsString := 'AC';
      oConsulta.ParamByName('SERIE').AsString :=
        unqryTablaG.FieldByName('SERIE_ALBC').AsString;
      oConsulta.ParamByName('NUMERO').AsString :=
        unqryTablaG.FieldByName('NUMERO_ALBC').AsString;
      oConsulta.ParamByName('SKU').AsString := ASku;
      oConsulta.Open;
      while not oConsulta.Eof do
      begin
        FVentasBorrando.Add(oConsulta.Fields[0].AsString + '/' +
          oConsulta.Fields[1].AsString);
        oConsulta.Next;
      end;
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

procedure TdmAlbaranesCompra.ConfirmarVentasBorrando;
begin
  FVentasBorradas.AddStrings(FVentasBorrando);
  FVentasBorrando.Clear;
  if FVentasBorradas.Count > 0 then
    NotificarLineasConfirmadas;
end;

function TdmAlbaranesCompra.TomarVentasLineasBorradas: Integer;
begin
  Result := FVentasBorradas.Count;
  FVentasBorradas.Clear;
end;

procedure TdmAlbaranesCompra.IniciarReorganizacionLineas;
begin
  Inc(FReorganizandoLineas);
end;

procedure TdmAlbaranesCompra.FinalizarReorganizacionLineas;
begin
  if FReorganizandoLineas > 0 then
    Dec(FReorganizandoLineas);
  if FReorganizandoLineas = 0 then
  begin
    // La reorganizacion escribe lineas y celdas por SQL directo: sin
    // reabrir el detalle, el grid y el pivote publican datos rancios
    // (tallas vacias hasta reconstruir el modo con F1). Antes lo
    // "arreglaban" las reaperturas en cascada del master-detail.
    if unqryAlbaranesCompraLineas.Active then
    begin
      unqryAlbaranesCompraLineas.Close;
      unqryAlbaranesCompraLineas.Open;
    end;
    // Si hubo posts pospuestos, recalcular totales y movimientos UNA
    // sola vez (ya con datos frescos).
    if FReorganizacionPendiente then
    begin
      FReorganizacionPendiente := False;
      GuardarTotalesTrasCambiarLineas;
      NotificarLineasConfirmadas;
    end;
  end;
end;

function TdmAlbaranesCompra.EnReorganizacionLineas: Boolean;
begin
  Result := FReorganizandoLineas > 0;
end;

procedure TdmAlbaranesCompra.PrepararPrint(const ASerie, ANumero: string);
var
  Config: TConfiguracionDocumento;
begin
  unqryCabAlbcPrint.Close;
  unqryCabAlbcPrint.ParamByName('SERIE_ALBC').AsString  := ASerie;
  unqryCabAlbcPrint.ParamByName('NUMERO_ALBC').AsString := ANumero;
  unqryCabAlbcPrint.Open;
  Config := CrearConfiguracionDocumento(tdAlbaran, sdCompra);
  unqryLinAlbcPrint.Close;
  unqryLinAlbcPrint.SQL.Text := SqlImpresionHorizontalCompra(Config, False);
  unqryLinAlbcPrint.ParamByName('SERIE').AsString := ASerie;
  unqryLinAlbcPrint.ParamByName('NUMERO').AsString := ANumero;
  unqryLinAlbcPrint.Open;
  unqryGuiasAlbcPrint.Close;
  unqryGuiasAlbcPrint.SQL.Text := SqlImpresionHorizontalCompra(Config, True);
  unqryGuiasAlbcPrint.ParamByName('SERIE').AsString := ASerie;
  unqryGuiasAlbcPrint.ParamByName('NUMERO').AsString := ANumero;
  unqryGuiasAlbcPrint.Open;
end;

procedure TdmAlbaranesCompra.CargarAlmacenesDelAlbaran(
                                      const ASerie, ANumero: string;
                                      ALV: TObject);
var
  oQry  : TUniQuery;
  oLv   : TcxListView;
  oItem : TListItem;
begin
  if ALV is TcxListView then
  begin
    oLv := TcxListView(ALV);
    oLv.Items.BeginUpdate;
    try
      oLv.Items.Clear;
      oQry := TUniQuery.Create(nil);
      try
        oQry.Connection := ConexionEscritura;
        oQry.SQL.Text :=
          'SELECT DISTINCT L.CODIGO_ALMACEN_ALBCLIN AS COD, ' +
          '       COALESCE(A.NOMBRE_ALM_ALM, ' +
          'L.CODIGO_ALMACEN_ALBCLIN) AS NOM ' +
          '  FROM fza_albaranes_compra_lineas L ' +
          '  LEFT JOIN fza_almacenes A ON A.CODIGO_ALM_ALM = ' +
          'L.CODIGO_ALMACEN_ALBCLIN ' +
          ' WHERE L.SERIE_ALBC_ALBCLIN = :s ' +
          'AND L.NUMERO_ALBC_ALBCLIN = :n ' +
          '   AND COALESCE(L.CODIGO_ALMACEN_ALBCLIN, '''') <> '''' ' +
          ' ORDER BY COD';
        oQry.ParamByName('s').AsString := ASerie;
        oQry.ParamByName('n').AsString := ANumero;
        oQry.Open;
        while not oQry.Eof do
        begin
          oItem := oLv.Items.Add;
          oItem.Caption := oQry.FieldByName('COD').AsString;
          oItem.SubItems.Add(oQry.FieldByName('NOM').AsString);
          oItem.Checked := True;
          oQry.Next;
        end;
      finally
        FreeAndNil(oQry);
      end;
    finally
      oLv.Items.EndUpdate;
    end;
  end;
end;

procedure TdmAlbaranesCompra.CrearDataSetEtiquetasAlb(ADmArt: TObject;
                                  const ASerie, ANumero,
                                        ACodTarifa, AAlmacenesCsv: string;
                                  AFecha: TDateTime);
var
  oDmArt  : TdmArticulos;
  sSkus   : string;
begin
  // Reutilizamos el dataset / lookup de etiquetas del DM de articulos
  // (cdsEtiquetasArt, unqryArtPrint, fxdsEtiquetasArt) para que el
  // mismo .fr3 sirva en ambos modales. La query base filtra YA en
  // servidor por SKU IN (...) — la version anterior cargaba todos y
  // filtraba en cliente, tardaba 10 s sobre una BBDD con muchos SKUs.
  if ADmArt is TdmArticulos then
  begin
    oDmArt := TdmArticulos(ADmArt);
    sSkus  := ObtenerSkusAlbaranCsv(ASerie, ANumero);
    if sSkus <> '' then
    begin
      oDmArt.CrearDataSetEtiquetasArt('', ACodTarifa, AAlmacenesCsv,
        AFecha, sSkus);
    end;
  end;
end;

function TdmAlbaranesCompra.ObtenerSkusAlbaranCsv(
                                  const ASerie, ANumero: string): string;
var
  oQry : TUniQuery;
begin
  // Devuelve una lista de SKUs lista para inyectar en un IN (...) SQL:
  // ''SKU1'',''SKU2'',... — cada uno entrecomillado y escapado.
  Result := '';
  oQry := TUniQuery.Create(nil);
  try
    oQry.Connection := ConexionEscritura;
    oQry.SQL.Text :=
      'SELECT DISTINCT CODIGO_UNIDAD_ALBCLIN ' +
      '  FROM fza_albaranes_compra_lineas ' +
      ' WHERE SERIE_ALBC_ALBCLIN = :s AND NUMERO_ALBC_ALBCLIN = :n ' +
      '   AND COALESCE(CODIGO_UNIDAD_ALBCLIN, '''') <> ''''';
    oQry.ParamByName('s').AsString := ASerie;
    oQry.ParamByName('n').AsString := ANumero;
    oQry.Open;
    while not oQry.Eof do
    begin
      if Result <> '' then Result := Result + ',';
      Result := Result + QuotedStr(
        oQry.FieldByName('CODIGO_UNIDAD_ALBCLIN').AsString);
      oQry.Next;
    end;
  finally
    FreeAndNil(oQry);
  end;
end;

procedure TdmAlbaranesCompra.PrepararPrintSku(const ASerie, ANumero: string);
begin
  unqryCabAlbcPrint.Close;
  unqryCabAlbcPrint.ParamByName('SERIE_ALBC').AsString  := ASerie;
  unqryCabAlbcPrint.ParamByName('NUMERO_ALBC').AsString := ANumero;
  unqryCabAlbcPrint.Open;
  unqryLinAlbcSkuPrint.Close;
  unqryLinAlbcSkuPrint.ParamByName('SERIE_ALBC').AsString  := ASerie;
  unqryLinAlbcSkuPrint.ParamByName('NUMERO_ALBC').AsString := ANumero;
  unqryLinAlbcSkuPrint.Open;
end;

// Contrato ColumnSKUcxGrid: desglosa el SKU (ART/COLOR/TALLA) en las
// columnas reales ATTR1..5_VALOR_ALBCLIN + NUM_ATRIBUTOS_ALBCLIN.
// Idempotente POR COMPARACION (mismo criterio que pedidos de compra):
// solo edita la linea si algun ATTR o el numero de atributos difiere.
procedure TdmAlbaranesCompra.DesempaquetarAtributosLineas;
begin
  if unqryAlbaranesCompraLineas.Active and
     (not unqryAlbaranesCompraLineas.IsEmpty) and
     (unqryAlbaranesCompraLineas.FindField('ATTR1_VALOR_ALBCLIN') <> nil) and
     (unqryAlbaranesCompraLineas.FindField('NUM_ATRIBUTOS_ALBCLIN') <> nil) and
     (not unqryAlbaranesCompraLineas.ReadOnly) then
  begin
    // Evita recálculos fiscales y movimientos durante los Post descriptivos.
    FDesempaquetandoAtributos := True;
    try
      DesempaquetarAtributosLineasSku(unqryAlbaranesCompraLineas, 'ALBCLIN',
        TRepositorioArticulosAtributos.Create(unqryAlbaranesCompraLineas.Connection));
    finally
      FDesempaquetandoAtributos := False;
    end;
  end;
end;


procedure TdmAlbaranesCompra.EditarCabeceraConLineaPendiente;
begin
  if unqryTablaG.Active and (unqryTablaG.State = dsBrowse) and
     not unqryTablaG.IsEmpty and
     (unqryAlbaranesCompraLineas.State in dsEditModes) then
  begin
    // Edit comprueba el modo de navegación de las líneas enlazadas.
    // Los datos de la recogida se corrigen sin publicar la línea pendiente.
    unqryTablaG.DisableControls;
    try
      unqryTablaG.Edit;
    finally
      unqryTablaG.EnableControls;
    end;
  end;
end;

procedure TdmAlbaranesCompra.GrabarAltaConLineaPendiente;
var
  Edicion: TEdicionDataSetPendiente;
  Linea: TDataSet;
  I: Integer;
begin
  Linea := unqryAlbaranesCompraLineas;
  for Edicion in CapturarEdicionesDataSets(Self) do
    if Edicion.DataSet = Linea then
    begin
      Linea.Cancel;
      unqryTablaG.Post;
      if not Linea.Active then
        Linea.Open;
      Linea.Append;
      for I := Low(Edicion.Campos) to High(Edicion.Campos) do
        if not MatchText(Edicion.Campos[I], ['SERIE_ALBC_ALBCLIN',
          'NUMERO_ALBC_ALBCLIN', 'LINEA_ALBCLIN']) then
          Linea.FieldByName(Edicion.Campos[I]).Value := Edicion.Valores[I];
    end;
end;

procedure TdmAlbaranesCompra.PrepararCambiosDocumento;
var
  Linea: TDataSet;
  Lote, Serie, Numero: string;
begin
  inherited;
  Linea := unqryAlbaranesCompraLineas;
  if FDiferirRecogida and (Linea.State in dsEditModes) and
     EndsText('/RECOGIDA', Linea.FieldByName('CODIGO_UNIDAD_ALBCLIN').AsString)
  then
  begin
    // Validar con la cabecera y la línea todavía en edición, antes de
    // publicar el alta provisional o asignar números definitivos.
    Lote := ValidarDatosRecogida(unqryTablaG, Linea);
    ClaveRecepcionCargada(Serie, Numero);
    Linea.FieldByName('LOTE_ALBCLIN').AsString := Lote;
    if LoteReposicionOcupado(ConexionEscritura, 'AC', Serie, Numero, Lote) then
      raise EValidacionRecogida.CreateFmt(
        'El lote %s ya pertenece a otra recepción. Indique otro lote.',
        [Lote]);
  end;
end;

procedure TdmAlbaranesCompra.GrabarCambiosDocumento;
var
  Empresa: string;
  DiferirAntes: Boolean;
begin
  if EsAlbaranReagp and
     unqryTablaG.FieldByName('PORCENTAJE_RETENCION_ALBC').IsNull then
  begin
    Empresa := unqryTablaG.FieldByName('CODIGO_EMP_ALBC').AsString;
    if not unqryEmpDataAlbc.Active then
      unqryEmpDataAlbc.Open;
    if SameText(VarToStr(unqryEmpDataAlbc.Lookup('CODIGO_EMP_EMP',
      Empresa, 'ESRETENCIONES_EMP')), 'S') then
      raise EValidacionBBDD.Create('Indique el porcentaje de retención ' +
        'agraria en Totales. Introduzca 0 si no corresponde retener.');
  end;
  DiferirAntes := FDiferirRecogida;
  FDiferirRecogida := False;
  try
    // La línea publica los totales en AfterPost. En una edición se
    // graba primero para que ambos Post no se reentren.
    if (unqryTablaG.State = dsInsert) and EsAlbaranReagp and
       (unqryAlbaranesCompraLineas.State = dsInsert) then
      GrabarAltaConLineaPendiente
    else if (unqryTablaG.State = dsEdit) and
      (unqryAlbaranesCompraLineas.State in dsEditModes) then
      unqryAlbaranesCompraLineas.Post;
    inherited;
  finally
    FDiferirRecogida := DiferirAntes;
  end;
end;

procedure TdmAlbaranesCompra.LineaCircuitoBeforeDelete(DataSet: TDataSet);
var
  sSku: string;
begin
  ExigirDocumentoOrdenEditable(ConexionEscritura,
    DataSet.FieldByName('SERIE_ALBC_ALBCLIN').AsString,
    DataSet.FieldByName('NUMERO_ALBC_ALBCLIN').AsString, True);
  RecordarPedidoLinea(DataSet);
  // Sin SKU, el artículo no tiene variaciones y se mueve con su código.
  sSku := Trim(DataSet.FieldByName('CODIGO_UNIDAD_ALBCLIN').AsString);
  if sSku = '' then
    sSku := Trim(DataSet.FieldByName('CODIGO_ART_ALBCLIN').AsString);
  FVentasBorrando.Clear;
  if sSku <> '' then
    AnotarVentasBorrando(sSku);
  IniciarEscrituraRecepcion(DataSet);
end;

procedure TdmAlbaranesCompra.ValidarEdicionRecepcion(DataSet: TDataSet);
begin
  ExigirRecepcionEditable;
end;

procedure TdmAlbaranesCompra.ExigirRecepcionEditable;
var
  Conexion: TUniConnection;
  Serie, Numero: string;
begin
  // La lectura de la ficha puede completar atributos descriptivos del SKU.
  if not FDesempaquetandoAtributos and unqryTablaG.Active and
     not unqryTablaG.IsEmpty and (unqryTablaG.State <> dsInsert) then
  begin
    Conexion := ConexionEscritura;
    Serie := unqryTablaG.FieldByName('SERIE_ALBC').AsString;
    Numero := unqryTablaG.FieldByName('NUMERO_ALBC').AsString;
    if AlbaranCompraTienePartidas(Conexion, Serie, Numero) then
      ExigirPartidasAlbaranCompraSinUso(Conexion, Serie, Numero,
        IdentidadSesion.Usuario);
  end;
end;

function TdmAlbaranesCompra.RevisionCargada(
  const ASerie, ANumero: string): Int64;
var
  Clave: string;
  Revision: Int64;
begin
  Clave := ASerie + #0 + ANumero;
  Result := unqryTablaG.FieldByName('REVISION_EDICION').AsLargeInt;
  // La cabecera en memoria puede conservar la revisión con la que se abrió.
  // Usar las revisiones propias, incluidas las de la transacción en curso.
  if FRevisionesConfirmadas.TryGetValue(Clave, Revision) and
     (Revision > Result) then
    Result := Revision;
  if ConexionEscritura.InTransaction and
     FRevisionesPendientes.TryGetValue(Clave, Revision) and
     (Revision > Result) then
    Result := Revision;
end;

procedure TdmAlbaranesCompra.ClaveRecepcionCargada(out ASerie, ANumero: string);
begin
  if unqryTablaG.State = dsEdit then
  begin
    ASerie := VarToStr(unqryTablaG.FieldByName('SERIE_ALBC').OldValue);
    ANumero := VarToStr(unqryTablaG.FieldByName('NUMERO_ALBC').OldValue);
  end
  else
  begin
    ASerie := unqryTablaG.FieldByName('SERIE_ALBC').AsString;
    ANumero := unqryTablaG.FieldByName('NUMERO_ALBC').AsString;
  end;
end;

function TdmAlbaranesCompra.ReservarRevisionRecepcion(
  const ASerie, ANumero: string): Int64;
var
  Revision: Int64;
begin
  Revision := RevisionCargada(ASerie, ANumero);
  try
    ReservarRevisionAlbaranCompra(ConexionEscritura, ASerie, ANumero,
      Revision);
    Result := Revision + 1;
  except
    on E: ERevisionAlbaranCompraObsoleta do
    begin
      FClaveRecepcionObsoleta := ASerie + #0 + ANumero;
      raise;
    end;
  end;
end;

function TdmAlbaranesCompra.RecepcionObsoleta: Boolean;
var
  Serie, Numero: string;
begin
  Result := False;
  if (FClaveRecepcionObsoleta <> '') and unqryTablaG.Active and
     not unqryTablaG.IsEmpty and (unqryTablaG.State <> dsInsert) then
  begin
    ClaveRecepcionCargada(Serie, Numero);
    Result := FClaveRecepcionObsoleta = (Serie + #0 + Numero);
  end;
end;

procedure TdmAlbaranesCompra.DescartarYRecargarRecepcion;
begin
  // Cancelar primero los detalles: refrescar la cabecera puede hacer
  // que UniDAC intente grabarlos al sincronizar el maestro y el detalle.
  CancelarDatasets(Self, unqryTablaG);
  FRevisionesConfirmadas.Remove(FClaveRecepcionObsoleta);
  unqryTablaG.Refresh;
  if unqryAlbaranesCompraLineas.Active then
    unqryAlbaranesCompraLineas.Refresh;
  FClaveRecepcionObsoleta := '';
end;

function TdmAlbaranesCompra.CabeceraBloqueadaPorEscrituraDetalle: Boolean;
var
  Serie, Numero: string;
begin
  Result := False;
  if (FEscrituraRecepcion = unqryAlbaranesCompraLineas) and
     ConexionEscritura.InTransaction then
  begin
    ClaveRecepcionCargada(Serie, Numero);
    Result := FClaveRevisionEnCurso = (Serie + #0 + Numero);
  end;
end;

procedure TdmAlbaranesCompra.IniciarEscrituraRecepcion(DataSet: TDataSet);
var
  Conexion: TUniConnection;
  Serie, Numero: string;
begin
  if FEscrituraRecepcion = DataSet then
    Inc(FNivelEscrituraRecepcion)
  else if (FEscrituraRecepcion = nil) and
          (unqryTablaG.State <> dsInsert) then
  begin
    Conexion := ConexionEscritura;
    ClaveRecepcionCargada(Serie, Numero);
    FTransaccionEscrituraPropia := not Conexion.InTransaction;
    if FTransaccionEscrituraPropia then
      Conexion.StartTransaction;
    FEscrituraRecepcion := DataSet;
    FNivelEscrituraRecepcion := 1;
    try
      // La reserva de lote modifica la auditoría de la cabecera en
      // esta transacción. Comparar y bloquear antes de esa escritura.
      if DataSet = unqryAlbaranesCompraLineas then
        ComprobarCabeceraDocumento(Conexion);
      FRevisionEnCurso := ReservarRevisionRecepcion(Serie, Numero);
      FClaveRevisionEnCurso := Serie + #0 + Numero;
      if not BloquearAlbaranCompra(Conexion, Serie, Numero) then
        raise EValidacionBBDD.Create(SErrorAlbaranCompraNoActivo);
      if AlbaranCompraTienePartidas(Conexion, Serie, Numero) then
        ExigirPartidasAlbaranCompraSinUso(Conexion, Serie, Numero,
          IdentidadSesion.Usuario);
    except
      CancelarEscrituraRecepcion(DataSet);
      raise;
    end;
  end;
end;

procedure TdmAlbaranesCompra.ConfirmarEscrituraRecepcion(DataSet: TDataSet);
begin
  if FEscrituraRecepcion = DataSet then
  begin
    Dec(FNivelEscrituraRecepcion);
    if FNivelEscrituraRecepcion = 0 then
    begin
      if FTransaccionEscrituraPropia then
      begin
        ConexionEscritura.Commit;
        if DataSet = unqryAlbaranesCompraLineas then
          AnotarLineasGrabadas;
        FRevisionesConfirmadas.AddOrSetValue(
          FClaveRevisionEnCurso, FRevisionEnCurso);
      end
      else
        // Grabar del mantenimiento confirma la transacción después del Post.
        FRevisionesPendientes.AddOrSetValue(
          FClaveRevisionEnCurso, FRevisionEnCurso);
      FEscrituraRecepcion := nil;
      if FTransaccionEscrituraPropia then
        SolicitarProcesadoPrestaShop;
    end;
  end;
end;

// FZ-ISSUE-2716: solo se avisa tras confirmar una línea fuera de Grabar.
// Las altas de albarán tienen su propio diálogo al cancelar.
procedure TdmAlbaranesCompra.AnotarLineasGrabadas;
begin
  if not FDesempaquetandoAtributos and (FReorganizandoLineas = 0) and
     not HayRecepcionSinConfirmar then
    FClaveLineasGrabadas := FClaveRevisionEnCurso;
end;

// FZ-ISSUE-2084: dentro de Grabar la transacción sigue abierta y es el
// propio guardado del documento quien avisa.
procedure TdmAlbaranesCompra.NotificarLineasConfirmadas;
begin
  if Assigned(FAlConfirmarLineas) and not FDesempaquetandoAtributos and
     (FReorganizandoLineas = 0) and not ConexionEscritura.InTransaction then
    FAlConfirmarLineas(Self);
end;

function TdmAlbaranesCompra.UsaCambiosDiferidos: Boolean;
begin
  Result := True;
end;

procedure TdmAlbaranesCompra.ConfirmarCambiosDiferidos;
var
  Revision: TPair<string, Int64>;
begin
  for Revision in FRevisionesPendientes do
    FRevisionesConfirmadas.AddOrSetValue(Revision.Key, Revision.Value);
  FRevisionesPendientes.Clear;
  ReleerIvaLineasRecalculadas;
end;

procedure TdmAlbaranesCompra.RestaurarCambiosDiferidos;
begin
  FRevisionesPendientes.Clear;
  ReleerIvaLineasRecalculadas;
end;

procedure TdmAlbaranesCompra.DespuesConfirmarGuardadoDocumento(
  ADatos: TDataSet);
begin
  inherited;
  ReleerIvaLineasRecalculadas;
  // En edición, el documento confirma después del Post de la línea.
  if ADatos = unqryAlbaranesCompraLineas then
  begin
    AnotarLineasGrabadas;
    NotificarLineasConfirmadas;
  end;
end;

procedure TdmAlbaranesCompra.CancelarEscrituraRecepcion(DataSet: TDataSet;
  AErrorLinea: Exception);
begin
  if FEscrituraRecepcion = DataSet then
  begin
    FEscrituraRecepcion := nil;
    FNivelEscrituraRecepcion := 0;
    if FTransaccionEscrituraPropia then
    begin
      if Assigned(AErrorLinea) then
        RevertirEscrituraDocumento(DataSet, AErrorLinea)
      else if ConexionEscritura.InTransaction then
        ConexionEscritura.Rollback;
    end;
  end;
end;

procedure TdmAlbaranesCompra.ErrorEscrituraRecepcion(DataSet: TDataSet;
  E: EDatabaseError; var Action: TDataAction);
begin
  CancelarEscrituraRecepcion(DataSet);
  Action := daFail;
end;

initialization
  RegistrarDataModule(TdmAlbaranesCompra);
end.
