{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoAlbaranesCompra                                          }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       22/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Mantenimiento de albaranes de COMPRA.                                     }
{    Cabecera + lineas sobre fza_albaranes_compra. Espejo simplificado         }
{    de inMtoAlbaranes adaptado a documento de compra (proveedor en            }
{    lugar de cliente, precio de compra en lugar de venta).                    }
{                                                                              }
{    Movimientos de stock: el data module (UniDataAlbaranesCompra)             }
{    reconstruye los movimientos AC desde las lineas actuales del              }
{    documento para mantener el kardex sincronizado tras correcciones.         }
{    La generacion de factura sigue pendiente para un hito posterior.          }
{******************************************************************************}
unit inMtoAlbaranesCompra;

interface

uses
  inLibRegistroPantallas, inLibPivoteVentaCalculo,
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls,
  Forms, Dialogs, Uni, System.Types, Datasnap.DBClient,
  inMtoDocumento, dxSkinsCore, dxSkinBlue, dxSkinsForm,
  cxClasses, cxPropertiesStore, cxGraphics, cxControls, cxLookAndFeels,
  cxLookAndFeelPainters, cxContainer, cxEdit, cxLabel, cxScrollBox, cxTextEdit,
  cxDBEdit, cxStyles, cxCustomData, cxFilter, cxData, cxDataStorage, DB,
  cxDBData, cxGridLevel, cxGridCustomView, cxGridCustomTableView,
  cxGridTableView, cxGridDBTableView, cxGrid, cxPC, ExtCtrls, cxButtons,
  cxMaskEdit, cxDropDownEdit, cxCalendar, cxLookupEdit, cxDBLookupEdit,
  cxDBLookupComboBox, cxSpinEdit, cxCurrencyEdit, cxNavigator,
  Vcl.Menus, JvComponentBase, JvEnterTab, cxLocalization, Vcl.StdCtrls,
  cxRadioGroup, cxDBNavigator, Vcl.Buttons, System.UITypes, cxMemo,
  cxCheckBox, cxGroupBox, cxDBLabel, cxButtonEdit, cxGridBandedTableView,
  cxGridDBBandedTableView,
  inLibGridTallasInline, inLibComboPais,
  inLibGridPivoteCompra,
  inLibColumnasSkuIntf, inLibLectorDocumento,
  inLibGridPivoteVenta,
  inLibAplicacionArticuloCompraIntf,
  inLibArticulosAtributosIntf,
  inLibArticulosValidadorIntf,
  inLibBusquedasCompraPersistenciaIntf,
  inLibComprasPantallaIntf,
  inLibPermisosIntf,
  UniDataComprasPantallaComposicion,
  UniDataAlbaranesCompra, cxBlobEdit, dxShellDialogs, System.Actions,
  Vcl.ActnList, cxSplitter, inLibDocumento, inLibDocumentoIntf;

const
  CANT_TALLAS_MAX = MAX_TALLAS_HORIZONTAL;
  CANT_ATRIB_MAX  = 5;
  NOMBRE_PANTALLA_ALBARANES_COMPRA = 'frmMtoAlbaranesCompra';
  WM_REVISAR_ENTER_AS_TAB_ALBARAN_COMPRA = WM_APP + 252;
  WM_CANCELAR_RECEPCION_CON_RATON = WM_APP + 253;
  WM_REFRESCAR_IVA_LINEAS_ALBC = WM_APP + 274;
  // FZ-ISSUE-2084: DevExpress usa de WM_APP + 100 a WM_APP + 580. El 275
  // es DXM_SKINS_POSTREDRAW: con tema, la ventana no recibía el aviso.
  WM_AVISAR_VENTAS_POSTERIORES_ALBC = WM_APP + 675;

type
  TfrmMtoAlbaranesCompra = class(TfrmMtoDocumento)
    pnlTopFicha:         TPanel;
    lblRecepcionBloqueada: TcxLabel;
    splSplitterFicha:    TcxSplitter;
    dsImportes: TDataSource;
    importesPrevios: TClientDataSet;
    pcCab:               TcxPageControl;
    tsCabecera:          TcxTabSheet;
    pnlBodyFicha:        TPanel;
    pcAlbaran:           TcxPageControl;
    tsLineasAlbaran:     TcxTabSheet;
    tsObservaciones:     TcxTabSheet;
    tsTotales:           TcxTabSheet;
    scrTotales:          TcxScrollBox;
    pnlBottomTotales:    TPanel;
    cxgrdLineasAlbaran:  TcxGrid;
    tvLineasAlbaran:     TcxGridDBTableView;
    cxgrdlvlLineasAlbaran: TcxGridLevel;
    tsProveedor:         TcxTabSheet;
    cxgrdMovimientosProveedor: TcxGrid;
    tvMovimientosProveedor: TcxGridDBTableView;
    cxgrdlvlMovimientosProveedor: TcxGridLevel;

    // Cabecera
    lblNroAlbaran:    TcxLabel;
    txtNUMERO_ALBC:   TcxDBTextEdit;
    lblSerieAlbaran:  TcxLabel;
    // Serie en combo editable: lista las series 'AB' de la empresa
    // (fza_empresas_series) y permite teclear una nueva.
    cbbSERIE_ALBC:    TcxDBComboBox;
    lblFechaAlbaran:  TcxLabel;
    dteINSTANTEMOVIMIENTO_ALBC: TcxDBDateEdit;
    lblTemporadaAlbaran: TcxLabel;
    cbbTemporadaAlbc: TcxDBLookupComboBox;
    lblPedidoOrigen:  TcxLabel;
    txtNUMERO_PED_ALBC: TcxDBTextEdit;
    txtSERIE_PED_ALBC:  TcxDBTextEdit;
    lblFacturaDestino: TcxLabel;
    lblEstadoRecepcion: TcxLabel;
    txtNUMERO_FAC_ALBC: TcxDBTextEdit;
    txtSERIE_FAC_ALBC:  TcxDBTextEdit;
    lblCodigoEmpresa: TcxLabel;
    btnCODIGO_EMP_ALBC: TcxDBLookupComboBox;
    lblCodigoProveedor: TcxLabel;
    cbbCODIGO_PRV_ALBC: TcxDBLookupComboBox;
    // Rotulo resuelto: nombre comercial del proveedor (con razon social
    // entre parentesis si difiere). Ver ActualizarLabelProveedor.
    lblProveedorNombreAlbc: TcxLabel;
    lblRefProveedor:    TcxLabel;
    txtREF_PROVEEDOR_ALBC: TcxDBTextEdit;
    lblCodigoAlmacen:   TcxLabel;
    cbbCODIGO_ALM_ALBC: TcxDBLookupComboBox;
    // Check informativo: el albaran es mercancia en deposito.
    chkESDEPOSITO_ALBC: TcxDBCheckBox;

    // Totales
    lblTotalBases:        TcxLabel;
    curTOTAL_BASES_ALBC:  TcxDBCurrencyEdit;
    lblTotalImpuestos:    TcxLabel;
    curTOTAL_IMPUESTOS_ALBC: TcxDBCurrencyEdit;
    lblTotalLiquido:      TcxLabel;
    curTOTAL_LIQUIDO_ALBC: TcxDBCurrencyEdit;
    spnTotalesPORCENTAJE_RETENCION_ALBC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_IVAN_ALBC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_REN_ALBC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_IVAR_ALBC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_RER_ALBC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_IVAS_ALBC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_RES_ALBC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_IVAE_ALBC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_REE_ALBC: TcxDBSpinEdit;
    chkTotalesESIVA_RECARGO_COMPRAS_ALBC: TcxDBCheckBox;
    lblTotalesDtoComercial: TcxLabel;
    spnTotalesPORCENTAJE_DTO_COMERCIAL_ALBC: TcxDBSpinEdit;
    curTotalesTOTAL_DTO_COMERCIAL_ALBC: TcxDBCurrencyEdit;
    lblTotalesDtoFinanciero: TcxLabel;
    spnTotalesPORCENTAJE_DTO_FINANCIERO_ALBC: TcxDBSpinEdit;
    curTotalesTOTAL_DTO_FINANCIERO_ALBC: TcxDBCurrencyEdit;
    lblTotalesFormaPago: TcxLabel;
    cbbTotalesFORMA_PAGO_ALBC: TcxDBLookupComboBox;
    lblCanalIvaAlbc: TcxLabel;
    cbbCanalIvaAlbc: TcxDBLookupComboBox;
    cbbCanalAgrarioAlbc: TcxDBLookupComboBox;
    chkReagpAlbc: TcxCheckBox;
    cbbAgricultorAlbc: TcxDBLookupComboBox;
    lblCompensacionAlbc: TcxLabel;
    curCompensacionAlbc: TcxDBCurrencyEdit;
    grpDesgloseImpuestos: TcxGroupBox;
    shpSeparador1: TShape;
    shpSeparador2: TShape;
    shpSeparador3: TShape;
    shpSeparador4: TShape;
    shpSeparador5: TShape;

    // Observaciones
    memObservaciones: TcxDBMemo;

    // Botones de accion
    btnImprimirH: TcxButton;
    btnImprimirV: TcxButton;
    btnPegatinas: TcxButton;
    // Reparte la mercancia recibida entre las tiendas.
    btnDistribuir: TcxButton;
    // Boton para saltar al pedido de compra de origen del albaran
    // (atajo Ctrl+May+A via actIrDocumento).
    btnIrDocumento: TcxButton;
    ActionList1: TActionList;
    actArticulos: TAction;
    actIrDocumento: TAction;
    actIrFacturaCreada: TAction;
    actIrProveedor: TAction;
    btnIrFacturaCreada: TcxButton;
    lblCantidadTotal: TcxLabel;
    txtCantidadTotal: TcxDBTextEdit;
    pnlBotonesAcciones: TPanel;
    btnAnadirLinea: TcxButton;
    btnSalir: TcxButton;
    btnBorrarLinea: TcxButton;
    lblOrigenPrecio: TcxLabel;

    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure ActualizarImportesVisibles(Sender: TObject);
    procedure chkReagpAlbcChange(Sender: TObject);
    procedure pcAlbaranChange(Sender: TObject);
    procedure btnNuevoClick(Sender: TObject);
    procedure btnGrabarClick(Sender: TObject);
    procedure btnCancelarRecepcionClick(Sender: TObject);
    procedure tsFichaAlbaranShow(Sender: TObject);
    function PermitirSalidaRecepcion: Boolean;
    procedure btnImprimirHClick(Sender: TObject);
    procedure btnImprimirVClick(Sender: TObject);
    procedure btnPegatinasClick(Sender: TObject);
    procedure btnDistribuirClick(Sender: TObject);
    // Eventos del grid de lineas — mismos handlers que en Sesiones de compra:
    // sin esto, las celdas talla quedan vacias al navegar, no se sombrean
    // las celdas fuera del conjunto pivot y Enter no salta de celda.
    procedure tvLineasAlbaranFocusedRecordChanged(
                Sender: TcxCustomGridTableView;
                APrevFocusedRecord, AFocusedRecord: TcxCustomGridRecord;
                ANewItemRecordFocusingChanged: Boolean);
    procedure tvLineasAlbaranCustomDrawCell(
                Sender: TcxCustomGridTableView;
                ACanvas: TcxCanvas;
                AViewInfo: TcxGridTableDataCellViewInfo;
                var ADone: Boolean);
    procedure tvLineasAlbaranEditing(
                Sender: TcxCustomGridTableView;
                AItem: TcxCustomGridTableItem;
                var AAllow: Boolean);
    procedure cxgrdLineasAlbaranEnter(Sender: TObject);
    procedure cxgrdLineasAlbaranExit(Sender: TObject);
    procedure actArticulosExecute(Sender: TObject);
    procedure actIrDocumentoExecute(Sender: TObject);
    procedure actIrFacturaCreadaExecute(Sender: TObject);
    procedure actIrProveedorExecute(Sender: TObject);
    procedure cbbSERIE_ALBCPropertiesInitPopup(Sender: TObject);
    procedure btnCODIGO_EMP_ALBCPropertiesButtonClick(Sender: TObject;
                AButtonIndex: Integer);
    procedure btnCODIGO_EMP_ALBCPropertiesEditValueChanged(Sender: TObject);
    procedure SelectorEmisorButtonClick(Sender: TObject;
                AButtonIndex: Integer);
    procedure btnCODIGO_EMP_ALBCKeyUp(Sender: TObject; var Key: Word;
                                      Shift: TShiftState);
    procedure SelectorEmisorKeyUp(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure colLineaAlbcCODIGO_ARTPropertiesButtonClick(Sender: TObject;
                AButtonIndex: Integer);
    procedure colLineaAlbcCODIGO_ARTPropertiesValidate(Sender: TObject;
                var DisplayValue: Variant; var ErrorText: TCaption;
                var Error: Boolean);
    procedure colLineaAlbcCODIGO_UNIDADPropertiesValidate(Sender: TObject;
                var DisplayValue: Variant; var ErrorText: TCaption;
                var Error: Boolean);
    procedure btnAnadirLineaClick(Sender: TObject);
    procedure btnBorrarLineaClick(Sender: TObject);
  private
    FGestorTallas    : TGestorGridTallas;
    FPivote          : TGridPivoteCompra;
    FTallaColumns    : array[0..CANT_TALLAS_MAX-1] of TcxGridDBColumn;
    FAtribColumns    : array[0..CANT_ATRIB_MAX-1]  of TcxGridDBColumn;
    FMostrarAtributos: Boolean;
    FColColorPivot   : TcxGridDBColumn;
    // Artículo cuyo primer atributo titula FColColorPivot (FZ-ISSUE-436).
    FArticuloEjeFila: string;
    FBasicosColor    : TArray<string>;
  protected
    FAplicacionArticuloCompra: IAplicacionArticuloCompra;
    FValidadorArticulos: IArticulosValidador;
    FLookupAtributos: IArticulosAtributosLookup;
    FBusquedaEmpresas: IBusquedaEmpresasComprasPantalla;
    FBusquedaProveedores: IBusquedaProveedoresComprasPantalla;
    FBusquedasArticulos: IBusquedasCompraPersistencia;
  private
    FAfterPostLineasOriginal: TDataSetNotifyEvent;
    FAfterOpenLineasOriginal: TDataSetNotifyEvent;
    FAntesDesplazarOriginal: TDataSetNotifyEvent;
    // === CONTRATO DE ENTRADA ColumnSKUcxGrid ===
    // F1 cicla Auto (desglose) -> SKU -> Tallas horizontal, con el
    // MISMO pivote tallashorped de venta (BANDA UNICA: Cantidad) sobre
    // lineas SKU reales, sin tabla de celdas. El Construir hace
    // ClearItems: las columnas del dfm y las del pivote de compras
    // antiguo mueren y las del documento se recrean en runtime. El
    // pivote de compras (FPivote/ESPIVOTE) queda RETIRADO de esta
    // pantalla (decision 09/07/26, mismo criterio que pedidos compra).
    FModoEntrada: IModoEntradaGrid;
    FModoEntradaSel: TModoColumnasSku;
    FColsModoConstruido: Boolean;
    FConstruyendoModo: Boolean;
    FEdicionModo: TcxGridEditingEvent;
    FAlbaranModoActual: string;
    FClaveBloqueoRecepcion: string;
    FSincronizandoReagp: Boolean;
    FCancelarRecepcionPulsado: Boolean;
    FCancelarRecepcionPendiente: Boolean;
    FMostrandoIvaPrevio: Boolean;
    FRefrescoIvaPendiente: Boolean;
    // FZ-ISSUE-2084: albarán y número de ventas del último aviso.
    FAvisoVentasPendiente: Boolean;
    FClaveVentasAvisadas: string;
    FVentasAvisadas: Integer;
    // El alta en curso ya reconstruyo la vista de tallas (FZ-ISSUE-035).
    FAltaModoReconstruida: Boolean;
    FLectorDocumento: TLectorDocumento;
    FTrufa: TcxTabSheet;
    FResumenAgrupacion: TcxLabel;
    FDatosRecogida: TPanel;
    FPaisProducto: TComboPaisOrigen;
    FNombrePaisProducto: TcxLabel;
    FModoRecogida: Boolean;
    FModoCompraAnterior: TModoColumnasSku;
    procedure ValidarDescuentoLinea(Sender: TObject; var DisplayValue: Variant;
      var ErrorText: TCaption; var Error: Boolean);
    procedure ValidarLoteCampo(Sender: TObject; var DisplayValue: Variant;
      var ErrorText: TCaption; var Error: Boolean);
    procedure EditarDatosRecogida(Sender: TObject);
    procedure CrearSelectorPaisProducto;
    procedure MostrarNombrePaisProducto(const ACodigo: string);
    procedure ActualizarNombrePaisProducto;
    procedure PaisProductoChange(Sender: TObject);
    procedure PaisProductoExit(Sender: TObject);
    procedure PaisProductoButtonClick(Sender: TObject; AButtonIndex: Integer);
    procedure PaisProductoKeyUp(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure CrearPaginaTrufa;
    procedure VerTrufa(Sender: TObject);
    procedure VisibilidadTrufa;
    procedure ActualizarAgrupacion;
    procedure ConfigurarLectorDocumento;
    // F-LOTEC-013: lote o serie de las líneas (módulo de datos
    // y lector), solo con los interruptores encendidos.
    procedure ConfigurarTrazabilidadCompra;
    function AlbaranClaveActual: string;
    procedure CrearColumnasTallas;
    procedure CrearColumnasAtributos;
    procedure CargarBasicosColorArticulo(const ACodigoArt: string);
    procedure InicializarGestorYPivote;
    procedure RefrescarVisibilidadTallas;
    procedure RefrescarVisibilidadAtributos;
    procedure CargarCaptionsAtributosLineaActiva;
    procedure ActualizarCaptionEjeFila;
    procedure dsTablaGDataChangeHook(Sender: TObject; Field: TField);
    // Pinta lblProveedorNombreAlbc con el nombre comercial del proveedor
    // (razon social entre parentesis si difiere). Ver UniDataAlbaranesCompra
    // .unqryPrvDataAlbc (lookup completo de fza_proveedores).
    procedure ActualizarLabelProveedor;
    procedure ActualizarFacturaDestino;
    procedure unqryLineasAfterPostHook(DataSet: TDataSet);
    procedure unqryLineasAfterOpenHook(DataSet: TDataSet);
    procedure TallaEditValueChangedHook(Sender: TObject);
    procedure ValidarCantidadRecibida(Sender: TObject;
      var DisplayValue: Variant; var ErrorText: TCaption; var Error: Boolean);
    procedure TallaValidateHook(Sender: TObject; var DisplayValue: Variant;
                                var ErrorText: TCaption;
                                var Error: Boolean);
    function PuedeIntroducirArticuloAlbaranCompra: Boolean;
    function BuscarArticuloAlbaranCompra: string;
    function BuscarSkuAlbaranCompra(const ACodigoArt: string): string;
    function BuscarEmpresaAlbaranCompra(out ACodigo: string): Boolean;
    function BuscarProveedorAlbaranCompra(out ACodigo: string): Boolean;
    function ArticuloLineaActivaAlbaranCompra: string;
    procedure AplicarArticuloAlbaranCompra(const ACodigoArt: string;
      APrecioFilaConDto: Double = 0);
    procedure EnfocarSkuAlbaranCompra(AAbrirBusqueda: Boolean);
    procedure PresentarArticuloAlbaranCompra(
      const AResultado: TResultadoAplicacionArticuloCompra);
    procedure AsegurarCabeceraPersistidaParaLineas;
    procedure AsegurarPrimeraLineaAlbaranCompra;
    procedure DesactivarEnterAsTabEnCombo(AComp: TcxDBLookupComboBox);
    procedure colLineaAlbcCODIGO_UNIDADPropertiesButtonClick(Sender: TObject;
                AButtonIndex: Integer);
    procedure colLinAlbcColorPivotButtonClick(Sender: TObject;
                AButtonIndex: Integer);
    procedure SalirEdicionModoEntrada(Sender: TObject);
    procedure WMRevisarEnterAsTabAlbaranCompra(var Msg: TMessage);
      message WM_REVISAR_ENTER_AS_TAB_ALBARAN_COMPRA;
    procedure ConstruirModoEntrada;
    procedure ActualizarVisibilidadModeloProveedor;
    procedure CrearColumnasHostAlbaranCompra;
    procedure ConfigurarColumnaIva;
    procedure MostrarIvaLinea(Sender: TcxCustomGridTableItem;
      ARecord: TcxCustomGridRecord; var AText: string);
    procedure ModoEntradaResuelto(const ACodArt, ASku,
                                  ADescripcion: string;
                                  ACompleto: Boolean);
    procedure PivoteVentaCrearLineaSku(const ACodigoSku: string);
    procedure PivoteVentaBandaCambiada(ABanda: TBandaPivoteVenta);
    procedure EditarCabeceraIncompleta;
    procedure ConfirmarCantidadesEnEspera;
    procedure AntesDesplazarHook(DataSet: TDataSet);
    // Rotulo de modo en la pestania de lineas, como en ventas.
    procedure ActualizarCaptionModoLineas;
    procedure ActualizarBloqueoRecepcion;
    procedure AplicarBloqueoLineasRecepcion;
    procedure DesempaquetarLineasEditables;
    procedure CancelarRecepcionMouseDown(Sender: TObject;
      Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure CancelarRecepcionMouseUp(Sender: TObject;
      Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure WMCancelarRecepcionConRaton(var Msg: TMessage);
      message WM_CANCELAR_RECEPCION_CON_RATON;
    procedure WMRefrescarIvaLineas(var Msg: TMessage);
      message WM_REFRESCAR_IVA_LINEAS_ALBC;
    procedure LineasAlbaranConfirmadas(Sender: TObject);
    procedure WMAvisarVentasPosteriores(var Msg: TMessage);
      message WM_AVISAR_VENTAS_POSTERIORES_ALBC;
    function ContarVentasPosteriores(out AAvisadas: Boolean): Integer;
    // Color/Talla visibles con nombres globales en desglose,
    // mismo paso que pedidos de compra.
    procedure MostrarColumnasAtributoGlobalesAlbc;
  protected
    // F1 = ciclar el modo de entrada (KeyPreview de TfrmBase),
    // mismo atajo que pedidos/facturas de venta y pedidos de compra.
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    function HayEditorGridModificado: Boolean; override;
    procedure DescartarCambiosDePantalla; override;
    procedure PrepararGuardado; override;
    function LineasCancelables: TDataSet; override;
    function RecepcionPendiente: Boolean; virtual;
    function PreguntarCancelarRecepcion: TModalResult; virtual;
    function BorrarRecepcionPendiente: Boolean; virtual;
    procedure ConfirmarRecepcion; virtual;
    function ResolverRecepcionPendiente: Boolean;
    function ResolverConflictoRecepcion: Boolean;
    function DescartarAltaTallas: Boolean;
    procedure DescartarEditorRecepcion;
    procedure ActualizarPivoteTrasCancelar;
    procedure NotificarGuardado; override;
  public
    dmmAlbaranesCompra: TdmAlbaranesCompra;
    procedure PestanaActivada; override;
    function ContarHijosActivos: Integer; override;
    procedure AplicarEtiquetas; override;
    procedure CrearTablaPrincipal; override;
    function InterceptarCierre: Boolean; override;
    function CloseQuery: Boolean; override;
    function CancelarEdicionConEscape: Boolean; override;
  end;

function CrearAlbaranesCompraInyectada(
  AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const AComponer: TComponerAlbaranCompraPantalla): TForm;

implementation

uses
  inLibMsgFacturas,
  dxCoreGraphics,
  inMtoTrufaRecogidas, inMtoTrufaClasificacion, UniDataTrufaClasificacion,
  inLibControladorTrufa, inLibTrufaClasificacion,
  UniDataComprasAgricultores, UniDataPaises,
  UniDataReposicionAutomatica,
  inLibComboProveedorDocumentoVcl,
  UniDataEjesVariacion,
  inLibMensajesVcl, inLibCorreoTickets, inLibDatasets, inLibErroresBBDD,
  System.StrUtils, dxCoreClasses,
  inLibTrazabilidad, inLibLotesPersistenciaIntf, inLibAsignacionLoteLectura,
  inLibLotesLineaDocumento, inLibTrazabilidadDocumento,
  UniDataLotesRepositorio, inMtoModalSeleccionLote,
  inLibFiltroUsuario,

  inLibValoresAutomaticos, UniDataValoresAutomaticosRepositorio,
  UniDataAplicacionArticuloCompra,
  inLibGridCantidad,
  inLibColumnasDocumento, UniDataColumnasDocumentoRepositorio,
  UniDataImpuestosRepositorio,
  UniDataGen, inLibGestorGuardianBorradoMto,
  inLibBusquedasCompra,
  inLibValidacionDocumento, UniDataValidacionDocumentoRepositorio,
  inLibPresentacionDocumento, inLibReagpVcl,
  inLibAtributosPaleta,
  inLibMsgArticulos, inLibMsgCompras, inLibEnterComoTabDesplegables,
  UniDataArticulos,
  inMtoModalImpAlbCompra,
  inMtoModalImpAlbCompraV,
  inMtoModalEtiqAlb, inLibShowMto, inLibGenBusq,
  // Distribucion de la mercancia recibida entre las tiendas.
  inLibMsgDistribucionTiendas, inMtoModalDistribucionTiendas,
  UniDataDistribucionTiendasComposicion,
  // Factoria del contrato de entrada ColumnSKUcxGrid.
  inLibColumnasSku,
  // Composicion del puerto de persistencia del pivote (V2).
  UniDataPivoteVenta, UniDataGridPivoteCompraRepositorio,
  UniDataColumnasSkuServicios, UniDataModoTallas;

{$R *.dfm}

type
  TfrmMtoAlbaranesCompraInyectada = class(TfrmMtoAlbaranesCompra)
  private
    FComponer: TComponerAlbaranCompraPantalla;
  public
    constructor Create(
      AOwner: TComponent;
      const AContexto: TContextoAutorizacionPantalla;
      const AComponer: TComponerAlbaranCompraPantalla); reintroduce;
    procedure CrearTablaPrincipal; override;
  end;

procedure ForceReferenceToClass(C: TClass); begin end;

function CrearAlbaranesCompraInyectada(
  AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const AComponer: TComponerAlbaranCompraPantalla): TForm;
begin
  Result := TfrmMtoAlbaranesCompraInyectada.Create(
    AOwner,
    AContexto,
    AComponer);
end;

constructor TfrmMtoAlbaranesCompraInyectada.Create(
  AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const AComponer: TComponerAlbaranCompraPantalla);
begin
  if not Assigned(AComponer) then
    raise EArgumentNilException.Create('AComponer');
  FComponer := AComponer;
  inherited Create(AOwner, AContexto);
end;

procedure TfrmMtoAlbaranesCompraInyectada.CrearTablaPrincipal;
var
  oContexto: TContextoAlbaranCompraPantalla;
  oEntrada: TEntradaDocumentoCompraPantalla;
begin
  inherited;
  oEntrada := Default(TEntradaDocumentoCompraPantalla);
  oEntrada.Conexion := ConexionPrincipal;
  oEntrada.Cabecera := dmmAlbaranesCompra.unqryTablaG;
  oEntrada.Lineas := dmmAlbaranesCompra.unqryAlbaranesCompraLineas;
  FComponer(oEntrada, oContexto);
  FAplicacionArticuloCompra := oContexto.AplicacionArticulo;
  FValidadorArticulos := oContexto.ValidadorArticulos;
  FLookupAtributos := oContexto.LookupAtributos;
  FBusquedaEmpresas := oContexto.BusquedaEmpresas;
  FBusquedaProveedores := oContexto.BusquedaProveedores;
  FBusquedasArticulos := oContexto.BusquedasArticulos;
  FComponer := nil;
end;

// dsTablaG apunta a la cabecera del albaran de compra. El articulo
// activo vive en la fila del sub-grid tvLineasAlbaran
// (CODIGO_ART_ALBCLIN / CODIGO_UNIDAD_ALBCLIN).
function TfrmMtoAlbaranesCompra.BuscarArticuloAlbaranCompra: string;
var
  sPrv: string;
  Datos: TDataSet;
begin
  Result := '';
  if PuedeIntroducirArticuloAlbaranCompra then
  begin
    sPrv := Trim(dmmAlbaranesCompra.unqryTablaG.
                   FieldByName('CODIGO_PRV_ALBC').AsString);
    if dmmAlbaranesCompra.EsAlbaranReagp then
    begin
      Datos := ConsultarArticulosAgricultor(ConexionPrincipal);
      try
        if BusquedaVisual.EjecutarBusquedaDataSet(
          STituloBuscarArticulosAlbaranCompra, Datos,
          'frmMtoReciboAgricolaArtSearch', Self) then
          Result := Datos.FieldByName('CODIGO_ART_ART').AsString;
      finally
        Datos.Free;
      end;
    end
    else
      Result := BuscarArticuloProveedorCompra(
        FBusquedasArticulos, BusquedaVisual, sPrv,
        STituloBuscarArticulosAlbaranCompra, 'frmMtoDevcArtSearch', Self);
  end;
end;

function TfrmMtoAlbaranesCompra.PuedeIntroducirArticuloAlbaranCompra:
  Boolean;
var
  sPrv: string;
begin
  sPrv := '';
  if Assigned(dmmAlbaranesCompra) and
     dmmAlbaranesCompra.unqryTablaG.Active then
    sPrv := Trim(dmmAlbaranesCompra.unqryTablaG.
      FieldByName('CODIGO_PRV_ALBC').AsString);
  if Assigned(dmmAlbaranesCompra) and dmmAlbaranesCompra.EsAlbaranReagp then
    sPrv := Trim(dmmAlbaranesCompra.unqryTablaG.
      FieldByName('CODIGO_CLI_ALBC').AsString);
  Result := not lblRecepcionBloqueada.Visible;
  if Result then
  begin
    Result := (sPrv <> '') and (sPrv <> '0');
    if not Result then
    begin
      if Assigned(dmmAlbaranesCompra) and dmmAlbaranesCompra.EsAlbaranReagp then
        ShowMessage_fza(SClienteAgricultorObligatorio)
      else
        ShowMessage_fza(SErrorProveedorNoSeleccionadoBuscarArticulos);
    end;
  end;
end;

function TfrmMtoAlbaranesCompra.ArticuloLineaActivaAlbaranCompra: string;
begin
  Result := '';
  if Assigned(dmmAlbaranesCompra) then
    Result := ValorTextoDataSetCompra(
      dmmAlbaranesCompra.unqryAlbaranesCompraLineas,
      'CODIGO_ART_ALBCLIN');
end;

function TfrmMtoAlbaranesCompra.BuscarSkuAlbaranCompra(
  const ACodigoArt: string): string;
var
  sArt: string;
begin
  Result := '';
  sArt := Trim(ACodigoArt);
  if not Assigned(dmmAlbaranesCompra) then
    MessageDlg_fza(SErrorAlbaranCompraNoAbierto,
               mtInformation, [mbOk], 0)
  else if sArt = '' then
    MessageDlg_fza(SErrorArticuloNoSeleccionadoBuscarSkusAlbaranCompra,
               mtInformation, [mbOk], 0)
  else
    Result := BuscarSkuArticuloCompra(
      FBusquedasArticulos, BusquedaVisual, sArt,
      Format(STituloBuscarSkusAlbaranCompra, [sArt]),
      'frmMtoAlbcSkuSearch', Self);
end;

procedure TfrmMtoAlbaranesCompra.CargarBasicosColorArticulo(
  const ACodigoArt: string);
begin
  FBasicosColor := ObtenerBasicosArticulo(
    ConexionPrincipal, ACodigoArt, ObtenerAtributoEjeArticulo(
      ConexionPrincipal, ACodigoArt, EJE_VARIACION_FILA));
end;

procedure TfrmMtoAlbaranesCompra.AsegurarCabeceraPersistidaParaLineas;
var
  Cabecera: TDataSet;
begin
  if not Assigned(dmmAlbaranesCompra) then
    raise Exception.Create(SErrorAlbaranCompraNoInicializado)
  else
  begin
    Cabecera := dmmAlbaranesCompra.unqryTablaG;
    // Grabar asigna el número definitivo a la recogida y a su línea
    // en una única transacción.
    if not (FModoRecogida and (Cabecera.State in dsEditModes) and
      ((Cabecera.State = dsEdit) or dmmAlbaranesCompra.EsAlbaranReagp)) then
      AsegurarCabeceraPersistidaCompra(Cabecera,
        dmmAlbaranesCompra.unqryAlbaranesCompraLineas,
        ConfiguracionTallasDocumento, nil);
  end;
end;

procedure TfrmMtoAlbaranesCompra.AplicarArticuloAlbaranCompra(
  const ACodigoArt: string; APrecioFilaConDto: Double);
var
  oEntrada: TEntradaAplicacionArticuloCompra;
  oResultado: TResultadoAplicacionArticuloCompra;
  bPivoteActivo: Boolean;
begin
  if (Trim(ACodigoArt) <> '') and Assigned(dmmAlbaranesCompra) and
     (FAplicacionArticuloCompra <> nil) and
     PuedeIntroducirArticuloAlbaranCompra then
  begin
    AsegurarCabeceraPersistidaParaLineas;
    bPivoteActivo := Assigned(FPivote) and FPivote.Activo;
    oEntrada := RecogerEntradaArticuloCompra(
      ACodigoArt,
      dmmAlbaranesCompra.unqryTablaG,
      tdacAlbaran,
      bPivoteActivo);
    oEntrada.OmitirAvisoProveedorOrigen := FModoRecogida;
    oEntrada.PrecioFilaConDto := APrecioFilaConDto;
    oResultado := FAplicacionArticuloCompra.Ejecutar(
      oEntrada,
      tdacAlbaran);
    PresentarArticuloAlbaranCompra(oResultado);
  end;
end;

procedure TfrmMtoAlbaranesCompra.EnfocarSkuAlbaranCompra(
  AAbrirBusqueda: Boolean);
var
  oColumnaSku: TcxGridDBColumn;
begin
  oColumnaSku := tvLineasAlbaran.GetColumnByFieldName(
    'CODIGO_UNIDAD_ALBCLIN');
  if oColumnaSku <> nil then
  begin
    oColumnaSku.Visible := True;
    TThread.ForceQueue(nil,
      procedure
      begin
        tvLineasAlbaran.Controller.FocusedColumn := oColumnaSku;
        tvLineasAlbaran.Controller.EditingController.ShowEdit;
        if AAbrirBusqueda then
          colLineaAlbcCODIGO_UNIDADPropertiesButtonClick(nil, 0);
      end);
  end;
end;

procedure TfrmMtoAlbaranesCompra.PresentarArticuloAlbaranCompra(
  const AResultado: TResultadoAplicacionArticuloCompra);
begin
  lblOrigenPrecio.Caption := '';
  if AResultado.SkuOrigenPrecio <> '' then
    lblOrigenPrecio.Caption := Format(SPrecioPropuestoDeOtraVariante,
      [AResultado.SkuPropuesto, AResultado.SkuOrigenPrecio]);
  if AResultado.Mensaje <> '' then
    AvisarArticuloCompra(AResultado.Mensaje);
  if AResultado.Aplicado and AResultado.RequiereSku and
     ((FPivote = nil) or (not FPivote.Activo)) then
    EnfocarSkuAlbaranCompra(True);
end;

// Combo de serie de la cabecera: al desplegar se recargan las series
// 'AB' vigentes de la empresa del albaran. Si la empresa no tiene
// ninguna, se avisa y se ofrece ir a Empresas -> Series a crearlas.
procedure TfrmMtoAlbaranesCompra.cbbSERIE_ALBCPropertiesInitPopup(
  Sender: TObject);
var
  sEmpresa: string;
begin
  sEmpresa := '';
  if (dmmAlbaranesCompra <> nil) and dmmAlbaranesCompra.unqryTablaG.Active then
    sEmpresa := Trim(dmmAlbaranesCompra.unqryTablaG.
                       FieldByName('CODIGO_EMP_ALBC').AsString);
  if sEmpresa = '' then
    sEmpresa := Trim(UbicacionSesion.Empresa);
  CargarSeriesEmpresa(
    ConexionPrincipal,
    sEmpresa,
    ConfiguracionDocumento.TipoContador,
    cbbSERIE_ALBC.Properties.Items);
  if cbbSERIE_ALBC.Properties.Items.Count = 0 then
  begin
    if MessageDlg_fza(Format(SPreguntaAbrirSeriesAlbaranCompra, [sEmpresa]),
                  mtConfirmation, [mbYes, mbNo], 0) = mrYes then
      ShowMto(Self.Owner, 'Empresas');
  end;
end;

procedure TfrmMtoAlbaranesCompra.ValidarDescuentoLinea(Sender: TObject;
  var DisplayValue: Variant; var ErrorText: TCaption; var Error: Boolean);
var
  Porcentaje: Double;
begin
  if TryStrToFloat(Trim(StringReplace(VarToStr(DisplayValue), '%', '',
    [rfReplaceAll])), Porcentaje) and
    ((Porcentaje < 0) or (Porcentaje > 100)) then
  begin
    Error := True;
    ErrorText := SErrorDescuentoLineaCompra;
  end;
end;

procedure TfrmMtoAlbaranesCompra.ValidarLoteCampo(Sender: TObject;
  var DisplayValue: Variant; var ErrorText: TCaption; var Error: Boolean);
var
  Valor: string;
begin
  Valor := VarToStr(DisplayValue);
  Error := (Length(Valor) > 50) or (Trim(Valor) <> Valor);
  if Error then
    ErrorText := 'Máximo 50 caracteres, sin espacios iniciales ni finales';
end;

procedure TfrmMtoAlbaranesCompra.EditarDatosRecogida(Sender: TObject);
begin
  if Assigned(dmmAlbaranesCompra) and PuedeAccionMto(apmModificar) then
    dmmAlbaranesCompra.EditarCabeceraConLineaPendiente;
end;

procedure TfrmMtoAlbaranesCompra.CrearSelectorPaisProducto;
var
  Paises: TDataSource;
begin
  FNombrePaisProducto := TcxLabel.Create(Self);
  FNombrePaisProducto.Parent := FDatosRecogida;
  FNombrePaisProducto.AutoSize := False;
  FNombrePaisProducto.Properties.Alignment.Vert := taVCenter;
  FNombrePaisProducto.Properties.ShowEndEllipsis := True;
  FNombrePaisProducto.ShowHint := True;
  FNombrePaisProducto.Transparent := True;
  FNombrePaisProducto.SetBounds(ScaleValue(269), ScaleValue(23),
    ScaleValue(99), ScaleValue(26));

  Paises := TDataSource.Create(FDatosRecogida);
  Paises.DataSet := ConsultarPaisesOrigen(ConexionPrincipal, Paises);
  FPaisProducto := TComboPaisOrigen.Create(Self);
  FPaisProducto.Parent := FDatosRecogida;
  FPaisProducto.DataBinding.DataSource := dsTablaG;
  FPaisProducto.DataBinding.DataField := 'PAIS_ORIGEN_ALBC';
  FPaisProducto.SetBounds(ScaleValue(182), ScaleValue(23),
    ScaleValue(82), ScaleValue(26));
  FPaisProducto.Properties.DropDownListStyle := lsEditList;
  FPaisProducto.Properties.DropDownRows := 15;
  FPaisProducto.Properties.DropDownWidth := ScaleValue(330);
  FPaisProducto.Properties.IncrementalFiltering := True;
  FPaisProducto.Properties.IncrementalFilteringOptions :=
    [ifoHighlightSearchText, ifoUseContainsOperator];
  FPaisProducto.Properties.KeyFieldNames := CAMPO_CODIGO_PAIS_ORIGEN;
  FPaisProducto.Properties.ListColumns.Add.FieldName :=
    CAMPO_BUSQUEDA_PAIS_ORIGEN;
  FPaisProducto.Properties.ListOptions.CaseInsensitive := True;
  FPaisProducto.Properties.ListOptions.ShowHeader := False;
  FPaisProducto.Properties.ListSource := Paises;
  FPaisProducto.Properties.PostPopupValueOnTab := True;
  ConfigurarBotonBusquedaDesplegable(FPaisProducto, PaisProductoButtonClick);
  FPaisProducto.ActiveProperties.OnChange := PaisProductoChange;
  FPaisProducto.ActiveProperties.OnInitPopup := DesactivarEnterAsTabTemporal;
  FPaisProducto.ActiveProperties.OnCloseUp := RestaurarEnterAsTabTemporal;
  FPaisProducto.OnEnter := EditarDatosRecogida;
  FPaisProducto.OnExit := PaisProductoExit;
  FPaisProducto.OnKeyUp := PaisProductoKeyUp;
  ConfigurarComboBusquedaPorCodigo(FPaisProducto,
    SErrorPaisProductoDesconocido);
  ActualizarNombrePaisProducto;
end;

procedure TfrmMtoAlbaranesCompra.MostrarNombrePaisProducto(
  const ACodigo: string);
var
  Nombre: string;
begin
  Nombre := '';
  if Length(ACodigo) = 2 then
    Nombre := VarToStr(FPaisProducto.ActiveProperties.ListSource.DataSet.
      Lookup(CAMPO_CODIGO_PAIS_ORIGEN, UpperCase(ACodigo), 'NOMBRE'));
  FNombrePaisProducto.Caption := Nombre;
  FNombrePaisProducto.Hint := Nombre;
end;

procedure TfrmMtoAlbaranesCompra.ActualizarNombrePaisProducto;
var
  Cabecera: TDataSet;
begin
  if Assigned(FPaisProducto) then
  begin
    Cabecera := dsTablaG.DataSet;
    if Assigned(Cabecera) and Cabecera.Active then
      MostrarNombrePaisProducto(
        Trim(Cabecera.FieldByName('PAIS_ORIGEN_ALBC').AsString))
    else
      MostrarNombrePaisProducto('');
  end;
end;

procedure TfrmMtoAlbaranesCompra.PaisProductoChange(Sender: TObject);
var
  Texto: string;
begin
  Texto := Trim(FPaisProducto.Text);
  if Pos(' - ', Texto) = 3 then
    Texto := Copy(Texto, 1, 2);
  MostrarNombrePaisProducto(Texto);
end;

procedure TfrmMtoAlbaranesCompra.PaisProductoExit(Sender: TObject);
begin
  RestaurarEnterAsTabTemporal(Sender);
  ActualizarNombrePaisProducto;
end;

procedure TfrmMtoAlbaranesCompra.PaisProductoButtonClick(
  Sender: TObject; AButtonIndex: Integer);
var
  Cabecera: TDataSet;
  Pais: TField;
  Codigo: string;
begin
  if (AButtonIndex = 1) and FModoRecogida then
  begin
    Cabecera := dsTablaG.DataSet;
    if Assigned(Cabecera) and Cabecera.Active and
       ((Cabecera.State = dsInsert) or not Cabecera.IsEmpty) and
       (dsTablaG.AutoEdit or (Cabecera.State in dsEditModes)) then
    begin
      Pais := Cabecera.FieldByName('PAIS_ORIGEN_ALBC');
      if Pais.CanModify and
         BusquedaVisual.EjecutarBusqueda(ConexionPrincipal,
           STituloBuscarPaisProducto, SQL_BUSQUEDA_PAISES_ORIGEN,
           CAMPO_CODIGO_PAIS_ORIGEN, Codigo, 'frmMtoAlbcPaisSearch', Self) then
      begin
        EditarDatosRecogida(Sender);
        if not (Cabecera.State in dsEditModes) then
          Cabecera.Edit;
        Pais.AsString := Codigo;
        FPaisProducto.Reset;
      end;
    end;
  end;
end;

procedure TfrmMtoAlbaranesCompra.PaisProductoKeyUp(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_RETURN) and (ssCtrl in Shift) then
  begin
    Key := 0;
    PaisProductoButtonClick(Sender, 1);
  end;
end;

procedure TfrmMtoAlbaranesCompra.CrearPaginaTrufa;
var
  Boton: TcxButton;
  Fecha: TcxDBDateEdit;
  Lote: TcxDBTextEdit;
  Ayuda: TcxLabel;

  procedure Rotulo(const ATexto: string; X: Integer);
  var
    L: TcxLabel;
  begin
    L := TcxLabel.Create(Self);
    L.Parent := FDatosRecogida;
    L.Caption := ATexto;
    L.SetBounds(ScaleValue(X), ScaleValue(2), ScaleValue(180), ScaleValue(20));
  end;

begin
  if RecogidasEnUso(ParametrosApp) then
  begin
    FTrufa := TcxTabSheet.Create(Self);
    FTrufa.PageControl := pcAlbaran;
    FTrufa.Caption := '&5_' + SPestanaRecogidaMateriaPrima;
    FDatosRecogida := TPanel.Create(Self);
    FDatosRecogida.Parent := tsCabecera;
    FDatosRecogida.Align := alBottom;
    FDatosRecogida.Height := ScaleValue(53);
    FDatosRecogida.BevelOuter := bvNone;
    FDatosRecogida.Visible := False;
    Rotulo(SCaptionTrufaFechaRecogida, 16);
    Fecha := TcxDBDateEdit.Create(Self);
    Fecha.Parent := FDatosRecogida;
    Fecha.Properties.InputKind := ikStandard;
    Fecha.Properties.AutoSelect := True;
    Fecha.Properties.SaveTime := False;
    Fecha.DataBinding.DataSource := dsTablaG;
    Fecha.DataBinding.DataField := 'FECHA_RECOGIDA_ALBC';
    Fecha.OnEnter := EditarDatosRecogida;
    Fecha.SetBounds(ScaleValue(16), ScaleValue(23), ScaleValue(145),
      ScaleValue(26));
    Rotulo(SCaptionTrufaPaisProducto, 182);
    CrearSelectorPaisProducto;
    Rotulo(SCaptionTrufaLoteCampo, 374);
    Lote := TcxDBTextEdit.Create(Self);
    Lote.Parent := FDatosRecogida;
    Lote.DataBinding.DataSource := dsTablaG;
    Lote.DataBinding.DataField := 'LOTE_CAMPO_ALBC';
    Lote.OnEnter := EditarDatosRecogida;
    Lote.Properties.MaxLength := 255;
    Lote.Properties.OnValidate := ValidarLoteCampo;
    Lote.SetBounds(ScaleValue(374), ScaleValue(23), ScaleValue(342),
      ScaleValue(26));
    Ayuda := TcxLabel.Create(Self);
    Ayuda.Parent := FTrufa;
    Ayuda.Caption := SInfoTrufaDatosCabecera;
    Ayuda.SetBounds(ScaleValue(16), ScaleValue(14), ScaleValue(460), 24);
    FResumenAgrupacion := TcxLabel.Create(Self);
    FResumenAgrupacion.Parent := FTrufa;
    FResumenAgrupacion.SetBounds(ScaleValue(16), ScaleValue(47),
      ScaleValue(615), ScaleValue(25));
    Boton := TcxButton.Create(Self);
    Boton.Parent := FTrufa;
    Boton.Caption := SCaptionTrufaRecogidasEtiquetas;
    Boton.SetBounds(ScaleValue(16), ScaleValue(90),
      ScaleValue(220), ScaleValue(34));
    Boton.OnClick := VerTrufa;
    VisibilidadTrufa;
  end;
end;

procedure TfrmMtoAlbaranesCompra.VisibilidadTrufa;
var
  Activa: Boolean;
begin
  if Assigned(FTrufa) then
  begin
    Activa := RecogidasEnUso(ParametrosApp) and EmpresaTrufaEnDocumento(
      ConexionPrincipal, dsTablaG.DataSet, 'CODIGO_EMP_ALBC');
    FTrufa.TabVisible := Activa;
    // Visible también depende de la ventana superior; TabVisible no.
    if FModoRecogida <> Activa then
    begin
      FModoRecogida := Activa;
      if Assigned(dmmAlbaranesCompra) then
        dmmAlbaranesCompra.DiferirRecogida := Activa;
      FDatosRecogida.Visible := Activa;
      if Activa then
      begin
        pnlTopFicha.Height := pnlTopFicha.Height + FDatosRecogida.Height;
        FModoCompraAnterior := FModoEntradaSel;
        FModoEntradaSel := mcsSku;
      end
      else
      begin
        pnlTopFicha.Height := pnlTopFicha.Height - FDatosRecogida.Height;
        FModoEntradaSel := FModoCompraAnterior;
      end;
      if FColsModoConstruido and not FConstruyendoModo then
        ConstruirModoEntrada;
    end;
  end;
end;

procedure TfrmMtoAlbaranesCompra.ActualizarAgrupacion;
var
  Datos: TDataSet;
begin
  if Assigned(FResumenAgrupacion) and FTrufa.TabVisible and
     (pcAlbaran.ActivePage = FTrufa) then
  begin
    Datos := dsTablaG.DataSet;
    FResumenAgrupacion.Caption := '';
    if Datos.Active and not Datos.IsEmpty and (Datos.State <> dsInsert) then
      FResumenAgrupacion.Caption := ResumenAgrupacionRecogida(
        dmmAlbaranesCompra.unqryTablaG.Connection,
        Datos.FieldByName('CODIGO_EMP_ALBC').AsString,
        Datos.FieldByName('SERIE_ALBC').AsString,
        Datos.FieldByName('NUMERO_ALBC').AsString, PuedeVerCostes(Permisos));
  end;
end;

procedure TfrmMtoAlbaranesCompra.VerTrufa(Sender: TObject);
var
  P: TPermisosTrufa;
  Cab: TDataSet;
begin
  Cab := dsTablaG.DataSet;
  P.Modificar := PuedeAccionMto(apmModificar);
  P.Imprimir := PuedeImprimir;
  P.Exportar := PuedeAccionMto(apmExcel);
  P.Costes := PuedeVerCostes(Permisos);
  TfrmTrufaRecogidas.Abrir(Self,
    Cab.FieldByName('CODIGO_EMP_ALBC').AsString, IdentidadSesion.Usuario,
    ParametrosApp.GetString('appTemporadaDefecto'),
    ParametrosApp.GetString(PARAMETRO_PATRON_LOTE_RECEPCION,
      PATRON_LOTE_RECEPCION_DEFECTO), '', P);
end;

procedure TfrmMtoAlbaranesCompra.FormCreate(Sender: TObject);
begin
  if not ReagpEnUso(ParametrosApp) then
  begin
    tvLineasAlbaran.GetColumnByFieldName('PESO_BRUTO_ALBCLIN').Free;
    tvLineasAlbaran.GetColumnByFieldName('TARA_ALBCLIN').Free;
  end;
  txtREF_PROVEEDOR_ALBC.OnEnter := EditarDatosRecogida;
  // Columnas no-bound de tallas y atributos ANTES del inherited.
  CrearColumnasTallas;
  CrearColumnasAtributos;
  // Columna no-bound 'Color' solo visible en modo pivote: distingue las
  // lineas representantes que comparten articulo. El pintado del swatch
  // lo hace la libreria de pivote tras crearla (ver mas abajo).
  FColColorPivot := CrearColumnaColorPivoteDocumento(
    tvLineasAlbaran, 'colLinAlbcColorPivot', 110);
  ConfigurarColumnaBotonDocumento(
    FColColorPivot, colLinAlbcColorPivotButtonClick);
  inherited;
  ConfigurarBotonBusquedaDesplegable(cbbCODIGO_PRV_ALBC,
    SelectorEmisorButtonClick);
  ConfigurarBotonBusquedaDesplegable(cbbAgricultorAlbc,
    SelectorEmisorButtonClick);
  cbbAgricultorAlbc.TabOrder := cbbCODIGO_PRV_ALBC.TabOrder;
  ConfigurarColumnaBusquedaDocumento(
    tvLineasAlbaran, 'CODIGO_UNIDAD_ALBCLIN',
    colLineaAlbcCODIGO_UNIDADPropertiesButtonClick,
    colLineaAlbcCODIGO_UNIDADPropertiesValidate);
  btnCancelar.OnClick := btnCancelarRecepcionClick;
  ConfigurarColumnaIva;
  btnCancelar.OnMouseDown := CancelarRecepcionMouseDown;
  btnCancelar.OnMouseUp := CancelarRecepcionMouseUp;
  InicializarGestorYPivote;
  if Assigned(FPivote) then
    FColColorPivot.OnCustomDrawCell := FPivote.CustomDrawColorCell;
  // OnDataChange del master: al navegar entre albaranes, el controlador
  // de pivote recarga y republica. cxGrid pierde los Values[] no-bound al
  // cambiar el record activo.
  dsTablaG.OnDataChange := dsTablaGDataChangeHook;
  dmmAlbaranesCompra.dsAlbaranesCompraLineas.OnStateChange :=
    ActualizarImportesVisibles;
  ActualizarImportesVisibles(Self);
  // Pintar los datos del albarán enfocado al abrir el formulario.
  ActualizarLabelProveedor;
  ActualizarFacturaDestino;
  // AfterPost del detail: cxGrid borra los Values[] no-bound al repintar.
  // Republicamos via el controlador y conservamos la logica original del
  // DM (CalcularTotalesAlbaranCompra).
  FAfterPostLineasOriginal :=
    dmmAlbaranesCompra.unqryAlbaranesCompraLineas.AfterPost;
  dmmAlbaranesCompra.unqryAlbaranesCompraLineas.AfterPost :=
    unqryLineasAfterPostHook;
  FAfterOpenLineasOriginal :=
    dmmAlbaranesCompra.unqryAlbaranesCompraLineas.AfterOpen;
  dmmAlbaranesCompra.unqryAlbaranesCompraLineas.AfterOpen :=
                                             unqryLineasAfterOpenHook;
  FAntesDesplazarOriginal := dmmAlbaranesCompra.unqryTablaG.BeforeScroll;
  dmmAlbaranesCompra.unqryTablaG.BeforeScroll := AntesDesplazarHook;
  FMostrarAtributos := False;
  RefrescarVisibilidadTallas;
  RefrescarVisibilidadAtributos;
  // Contrato de entrada ColumnSKUcxGrid: Tallas horizontal por defecto;
  // si su construccion falla, ConstruirModoEntrada degrada a SKU. F1
  // cicla los modos. El pivote de compras antiguo queda RETIRADO de
  // esta pantalla: se ocultan sus botones y nunca se activa (la
  // preferencia ESPIVOTE de la cabecera se ignora).
  FModoEntradaSel := mcsTallasHorPed;
  FColsModoConstruido := False;
  CrearPaginaTrufa;
  ActualizarCaptionModoLineas;
  // Primera construccion al abrir la pantalla: sin ella, hasta entrar
  // en el grid se veian las columnas del dfm (ningun modo).
  if dmmAlbaranesCompra.unqryAlbaranesCompraLineas.Active then
    ConstruirModoEntrada;
  // El dfm guarda Totales como pagina activa: al abrir, la primera.
  pcAlbaran.ActivePage := tsLineasAlbaran;
end;

procedure TfrmMtoAlbaranesCompra.tsFichaAlbaranShow(Sender: TObject);
begin
  ActualizarBloqueoRecepcion;
  inherited tsFichaShow(Sender);
end;

procedure TfrmMtoAlbaranesCompra.ActualizarBloqueoRecepcion;
var
  Aviso: string;
begin
  Aviso := '';
  if Assigned(dmmAlbaranesCompra) then
    try
      dmmAlbaranesCompra.ExigirRecepcionEditable;
    except
      on E: EValidacionBBDD do
        Aviso := E.Message;
    end;
  FClaveBloqueoRecepcion := AlbaranClaveActual;
  lblRecepcionBloqueada.Caption := Aviso;
  lblRecepcionBloqueada.Hint := Aviso;
  lblRecepcionBloqueada.Visible := Aviso <> '';
  ActualizarFacturaDestino;
  AplicarBloqueoLineasRecepcion;
end;

procedure TfrmMtoAlbaranesCompra.AplicarBloqueoLineasRecepcion;
var
  Editable: Boolean;
begin
  Editable := not lblRecepcionBloqueada.Visible;
  tvLineasAlbaran.OptionsData.Editing := Editable;
  tvLineasAlbaran.OptionsData.Inserting := Editable;
  tvLineasAlbaran.OptionsData.Appending := Editable;
  tvLineasAlbaran.OptionsData.Deleting := Editable;
  btnAnadirLinea.Enabled := Editable;
  btnBorrarLinea.Enabled := Editable;
end;

procedure TfrmMtoAlbaranesCompra.DesempaquetarLineasEditables;
begin
  if not lblRecepcionBloqueada.Visible then
    dmmAlbaranesCompra.DesempaquetarAtributosLineas;
end;

procedure TfrmMtoAlbaranesCompra.ActualizarImportesVisibles(Sender: TObject);
begin
  if Assigned(dmmAlbaranesCompra) and Assigned(dsImportes) and
     not (csDestroying in ComponentState) then
  begin
    if (pcAlbaran.ActivePage = tsTotales) and
       (dmmAlbaranesCompra.unqryAlbaranesCompraLineas.State in dsEditModes)
    then
    begin
      if dmmAlbaranesCompra.EsAlbaranReagp then
        dmmAlbaranesCompra.PrevisualizarTotales(importesPrevios)
      else
        PrevisualizarTotalesCompra(importesPrevios,
          dmmAlbaranesCompra.unqryTablaG,
          dmmAlbaranesCompra.unqryAlbaranesCompraLineas, 'ALBC');
      dsImportes.DataSet := importesPrevios;
    end
    else
      dsImportes.DataSet := dsTablaG.DataSet;
  end;
end;

procedure TfrmMtoAlbaranesCompra.pcAlbaranChange(Sender: TObject);
begin
  if Assigned(dmmAlbaranesCompra) then
  begin
    dmmAlbaranesCompra.EstablecerMovimientosProveedorVisible(
      pcAlbaran.ActivePage = tsProveedor);
    ActualizarImportesVisibles(Self);
    ActualizarAgrupacion;
  end;
end;

procedure TfrmMtoAlbaranesCompra.CrearTablaPrincipal;
begin
  InicializarDocumento(
    CrearConfiguracionDocumento(tdAlbaran, sdCompra));
  AsignarVistaLineasDocumento(tvLineasAlbaran);
  inherited;
  dmmAlbaranesCompra := TdmAlbaranesCompra(
    AsegurarDataModuleDocumento(
      Self, tdmDataModule, TdmAlbaranesCompra));
  dmmAlbaranesCompra.AlConfirmarLineas := LineasAlbaranConfirmadas;
  ConfigurarTablaPrincipalDocumento(
    dmmAlbaranesCompra, dsTablaG, tvLineasAlbaran,
    dmmAlbaranesCompra.dsAlbaranesCompraLineas,
    [dmmAlbaranesCompra.unqryAlbaranesCompraLineas,
     dmmAlbaranesCompra.unqryMovimientosProveedor],
    pkFieldName, 'SERIE_ALBC;NUMERO_ALBC');
  tvMovimientosProveedor.DataController.DataSource :=
    dmmAlbaranesCompra.dsMovimientosProveedor;
  cbbTotalesFORMA_PAGO_ALBC.Properties.ListSource :=
    dmmAlbaranesCompra.dsFormasPago;
  cbbCanalIvaAlbc.Properties.ListSource :=
    dmmAlbaranesCompra.dsCanalesIvaAlbc;
  cbbCanalAgrarioAlbc.Properties.ListSource :=
    dmmAlbaranesCompra.dsCanalesAgrariosAlbc;
  cbbAgricultorAlbc.Properties.ListSource :=
    dmmAlbaranesCompra.dsAgricultoresAlbc;
  ConfigurarComboProveedorDocumento(cbbAgricultorAlbc,
    SClienteAgricultorObligatorio);
  DesactivarEnterAsTabEnCombo(btnCODIGO_EMP_ALBC);
  VincularEmpresaCompra(btnCODIGO_EMP_ALBC, lblCodigoEmpresa,
    dmmAlbaranesCompra.CrearListaEmpresasCabecera);
  ConfigurarBotonBusquedaDesplegable(btnCODIGO_EMP_ALBC,
    btnCODIGO_EMP_ALBCPropertiesButtonClick);
  VincularAlmacenCabecera(cbbCODIGO_ALM_ALBC, btnCODIGO_EMP_ALBC,
    dmmAlbaranesCompra.CrearListaAlmacenesCabecera);
  cbbTemporadaAlbc.Properties.ListSource :=
    dmmAlbaranesCompra.dsTemporadasAlbc;
  cbbTemporadaAlbc.Properties.ListFieldNames := 'PV';
  // ListSource del combo de proveedor: busqueda incremental
  // por codigo o por nombre sobre el texto "codigo - nombre".
  // Reutiliza el lookup unqryPrvDataAlbc, ya cargado para el rotulo.
  cbbCODIGO_PRV_ALBC.Properties.ListSource := dmmAlbaranesCompra.dsPrvDataAlbc;
  // FZ-ISSUE-937: tras elegir o salir se ve el codigo.
  ConfigurarComboProveedorDocumento(cbbCODIGO_PRV_ALBC);
  DesactivarEnterAsTabEnCombo(cbbCODIGO_ALM_ALBC);
  if FLectorDocumento = nil then
  begin
    ConfigurarLectorDocumento;
    ConfigurarTrazabilidadCompra;
  end;
end;

procedure TfrmMtoAlbaranesCompra.ConfigurarTrazabilidadCompra;
var
  oConexion: TUniConnection;
  rDocumento: TDocumentoTrazabilidad;
begin
  rDocumento := Default(TDocumentoTrazabilidad);
  if Assigned(ParametrosApp) then
    rDocumento.Activacion := TActivacionTrazabilidad.Leer(ParametrosApp);
  if Assigned(ParametrosApp) then
  begin
    // La conexión del módulo de datos: la de su transacción y bloqueos.
    oConexion := dmmAlbaranesCompra.unqryTablaG.Connection as TUniConnection;
    rDocumento.Lectura := CrearLecturaTrazabilidadArticuloUniDAC(oConexion);
    rDocumento.Repositorio := CrearRepositorioLotesUniDAC(oConexion);
    rDocumento.Selector := CrearSelectorLotesVisual(Self,
                                                    rDocumento.Repositorio);
    rDocumento.Sentido := sllEntrada;
    rDocumento.Sufijo := 'ALBCLIN';
    rDocumento.Tabla := 'fza_albaranes_compra_lineas';
    rDocumento.CampoSerie := 'SERIE_ALBC_ALBCLIN';
    rDocumento.CampoNumero := 'NUMERO_ALBC_ALBCLIN';
    rDocumento.DiasAvisoGeneral := ParametrosApp.GetInt(
      PARAMETRO_CADUCIDAD_DIAS_AVISO, CADUCIDAD_DIAS_AVISO_DEFECTO);
    rDocumento.Documento :=
      function: TDocumentoLineaLote
      begin
        Result := dmmAlbaranesCompra.DocumentoLotes;
      end;
    rDocumento.Lineas :=
      function: TDataSet
      begin
        Result := dmmAlbaranesCompra.unqryAlbaranesCompraLineas;
      end;
    rDocumento.Lector :=
      function: TLectorDocumento
      begin
        Result := FLectorDocumento;
      end;
    rDocumento.Avisar :=
      procedure(const AMensaje: string)
      begin
        ShowMessage_fza(AMensaje);
      end;
    dmmAlbaranesCompra.ConfigurarLotesLineas(
      ConfiguracionLotesLineasDocumento(rDocumento));
    if Assigned(FLectorDocumento) then
      FLectorDocumento.ConfigurarTrazabilidad(
        TrazabilidadLectorDocumento(rDocumento));
  end;
end;

procedure TfrmMtoAlbaranesCompra.FormDestroy(Sender: TObject);
begin
  FreeAndNil(FLectorDocumento);
  pcAlbaran.OnChange := nil;
  FAplicacionArticuloCompra := nil;
  FValidadorArticulos := nil;
  FLookupAtributos := nil;
  FBusquedaEmpresas := nil;
  FBusquedaProveedores := nil;
  FBusquedasArticulos := nil;
  LiberarModoYGestoresDocumento(
    FModoEntrada, FPivote, FGestorTallas);
  inherited;
end;

// Crea CANT_TALLAS_MAX columnas no-bound al final del grid de lineas.
// Cada columna tiene Tag = 1..N (posicion en el conjunto pivot) y se
// hace visible / oculta por el gestor segun el conjunto activo.
procedure TfrmMtoAlbaranesCompra.CrearColumnasTallas;
begin
  CrearColumnasTallasDocumento(tvLineasAlbaran, 'dbcLinAlbcTalla',
    50, FTallaColumns);
end;

// Columnas no-bound y de solo lectura para el desglose visual del SKU.
procedure TfrmMtoAlbaranesCompra.CrearColumnasAtributos;
begin
  CrearColumnasAtributosDocumento(tvLineasAlbaran,
    'dbcLinAlbcAtrib', FAtribColumns);
end;

procedure TfrmMtoAlbaranesCompra.InicializarGestorYPivote;
var
  oBase: TConfigPivoteDocumentoCompra;
  oConfigTallas: TGridTallasConfig;
  oConfigPivote: TGridPivoteCompraConfig;
begin
  if Assigned(FGestorTallas) then
    FreeAndNil(FGestorTallas);
  if Assigned(FPivote) then
    FreeAndNil(FPivote);
  if Assigned(dmmAlbaranesCompra) then
  begin
    oBase := Default(TConfigPivoteDocumentoCompra);
    oBase.Conexion := dmmAlbaranesCompra.unqryTablaG.Connection;
    oBase.ContextoSesion := ContextoSesion;
    oBase.Usuario := IdentidadSesion.Usuario;
    oBase.Vista := tvLineasAlbaran;
    oBase.SourceMaster := dsTablaG;
    oBase.SourceLineas :=
      dmmAlbaranesCompra.dsAlbaranesCompraLineas;
    oBase.ConsultaLineas :=
      dmmAlbaranesCompra.unqryAlbaranesCompraLineas;
    oBase.ColumnasTallas := CopiarColumnasDocumento(FTallaColumns);
    oBase.ColColorPivot := FColColorPivot;
    oBase.PrefijoCabecera := 'ALBC';
    oBase.PrefijoLinea := 'ALBCLIN';
    oBase.PrefijoCelda := 'ALBCCEL';
    oBase.NombreTablaDocumento := 'albaranes';
    oBase.AplicarContextoPivote := True;
    oBase.RegistroLog := RegistroLog;
    oConfigTallas := CrearConfigTallasDocumentoCompra(oBase);
    oConfigTallas.Persistencia := CrearPersistenciaGridTallasInline(
      oBase.Conexion,
      CrearConfigPersistenciaTallasInline(oConfigTallas));
    // FZ-ISSUE-255: la celda pregunta antes de grabarse.
    oConfigTallas.ConfirmarTotalLinea :=
      function(ATotal: Double): Boolean
      begin
        Result := dmmAlbaranesCompra.ConfirmarTotalLineaPendiente(ATotal);
      end;
    FGestorTallas := TGestorGridTallas.Create(oConfigTallas);
    ConfigurarEventosTallasDocumento(FTallaColumns,
      TallaEditValueChangedHook, TallaValidateHook);
    oConfigPivote := CrearConfigPivoteDocumentoCompra(oBase,
      FGestorTallas);
    oConfigPivote.AvisoCantidadNegativa := SCantidadAlbaranCompraNegativa;
    FPivote := TGridPivoteCompra.Create(
      oConfigPivote,
      CrearRepositorioGridPivoteCompraUniDAC(ConexionPrincipal));
  end;
end;

procedure TfrmMtoAlbaranesCompra.RefrescarVisibilidadTallas;
begin
  // Sin pivote activo: ocultar todas las columnas talla. Con pivote
  // activo: delega en el gestor para mostrar solo las que aplican y
  // pintar captions. La carga de cantidades del pivote la hace el
  // controlador (no usamos FGestorTallas.CargarCantidadesTodasLineas
  // porque en compras la cantidad por SKU vive en la linea, no en
  // una tabla de celdas como en sesiones).
  if (FPivote = nil) or (not FPivote.Activo) or (FGestorTallas = nil) then
    EstablecerVisibilidadColumnasDocumento(FTallaColumns, False)
  else
  begin
    FGestorTallas.RecalcularMaxColumnas;
    FGestorTallas.ActualizarCaptionsLineaActiva;
  end;
end;

procedure TfrmMtoAlbaranesCompra.RefrescarVisibilidadAtributos;
begin
  EstablecerVisibilidadColumnasDocumento(FAtribColumns,
    FMostrarAtributos);
  if FMostrarAtributos then
    CargarCaptionsAtributosLineaActiva;
end;

// Lee los nombres de atributos del articulo de la linea con foco y
// los aplica como captions de las columnas ATTRn. La carga de los
// VALORES por SKU se hara en un hito posterior (cuando este el flujo
// completo de edicion de SKU por talla / color).
procedure TfrmMtoAlbaranesCompra.ActualizarCaptionEjeFila;
begin
  if Assigned(dmmAlbaranesCompra) then
    ActualizarCaptionEjeFilaDocumento(
      dmmAlbaranesCompra.unqryDefArticuloAlbc,
      dmmAlbaranesCompra.unqryAlbaranesCompraLineas,
      'CODIGO_ART_ALBCLIN', FColColorPivot, FArticuloEjeFila);
end;

procedure TfrmMtoAlbaranesCompra.CargarCaptionsAtributosLineaActiva;
begin
  if Assigned(dmmAlbaranesCompra) then
    CargarCaptionsAtributosDocumento(
      dmmAlbaranesCompra.unqryDefArticuloAlbc,
      dmmAlbaranesCompra.unqryAlbaranesCompraLineas,
      'CODIGO_ART_ALBCLIN', FAtribColumns);
end;

procedure TfrmMtoAlbaranesCompra.btnImprimirHClick(Sender: TObject);
var
  form    : TfrmPrintAlbCompra;
  sSerie  : string;
  sNumero : string;
begin
  inherited;
  if not PuedeImprimir then
    Abort;
  if dmmAlbaranesCompra <> nil then
  begin
    if dmmAlbaranesCompra.unqryTablaG.IsEmpty then
      ShowMessage_fza(SErrorAlbaranCompraSinImpresionActivo)
    else
    begin
      if dmmAlbaranesCompra.unqryTablaG.State in [dsEdit, dsInsert] then
        dmmAlbaranesCompra.unqryTablaG.Post;
      if dmmAlbaranesCompra.unqryAlbaranesCompraLineas.State in
         [dsEdit, dsInsert] then
        dmmAlbaranesCompra.unqryAlbaranesCompraLineas.Post;
      sSerie := dmmAlbaranesCompra.unqryTablaG.FieldByName(
        'SERIE_ALBC').AsString;
      sNumero := dmmAlbaranesCompra.unqryTablaG.FieldByName(
        'NUMERO_ALBC').AsString;
      form := TfrmPrintAlbCompra.Create(Self);
      try
        form.dmAlbc := dmmAlbaranesCompra;
        form.edtSerie.Text := sSerie;
        form.edtNumero.Text := sNumero;
        form.ConfigurarDocumentoCorreo(
          tdcAlbaranCompra, sSerie, sNumero);
        form.ShowModal;
      finally
        FreeAndNil(form);
      end;
    end;
  end;
end;

procedure TfrmMtoAlbaranesCompra.btnImprimirVClick(Sender: TObject);
var
  form    : TfrmPrintAlbCompraV;
  sSerie  : string;
  sNumero : string;
begin
  inherited;
  if not PuedeImprimir then
    Abort;
  if dmmAlbaranesCompra <> nil then
  begin
    if dmmAlbaranesCompra.unqryTablaG.IsEmpty then
      ShowMessage_fza(SErrorAlbaranCompraSinImpresionActivo)
    else
    begin
      if dmmAlbaranesCompra.unqryTablaG.State in [dsEdit, dsInsert] then
        dmmAlbaranesCompra.unqryTablaG.Post;
      if dmmAlbaranesCompra.unqryAlbaranesCompraLineas.State in
         [dsEdit, dsInsert] then
        dmmAlbaranesCompra.unqryAlbaranesCompraLineas.Post;
      sSerie := dmmAlbaranesCompra.unqryTablaG.FieldByName(
        'SERIE_ALBC').AsString;
      sNumero := dmmAlbaranesCompra.unqryTablaG.FieldByName(
        'NUMERO_ALBC').AsString;
      form := TfrmPrintAlbCompraV.Create(Self);
      try
        form.dmAlbc := dmmAlbaranesCompra;
        form.edtSerie.Text := sSerie;
        form.edtNumero.Text := sNumero;
        form.ConfigurarDocumentoCorreo(
          tdcAlbaranCompra, sSerie, sNumero);
        form.ShowModal;
      finally
        FreeAndNil(form);
      end;
    end;
  end;
end;


// La mercancía recibida se reparte sobre un documento de trabajo: se crea
// con las líneas del albarán (o se reabre el que ya tuviera) y con él se
// abre la distribución entre almacenes.
procedure TfrmMtoAlbaranesCompra.btnDistribuirClick(Sender: TObject);
var
  ds: TDataSet;
  Albaran: TAlbaranCompraDistribucion;
  Configuracion: TConfiguracionDistribucionTiendas;
  sTitulo: string;
  iRespuesta: Integer;
begin
  inherited;
  if dmmAlbaranesCompra <> nil then
  begin
    ds := dmmAlbaranesCompra.unqryTablaG;
    if ds.IsEmpty then
      ShowMessage_fza(SErrorAlbaranCompraNoActivo)
    else if (ds.State in [dsEdit, dsInsert]) or
            (dmmAlbaranesCompra.unqryAlbaranesCompraLineas.State in
             [dsEdit, dsInsert]) then
      ShowMessage_fza(SErrorAlbaranCompraSinGrabarDistribuir)
    else if dmmAlbaranesCompra.unqryAlbaranesCompraLineas.IsEmpty then
      ShowMessage_fza(SErrorAlbaranCompraSinLineasDistribuir)
    else
    begin
      Albaran.Empresa := ds.FieldByName('CODIGO_EMP_ALBC').AsString;
      Albaran.Almacen := ds.FieldByName('CODIGO_ALM_ALBC').AsString;
      Albaran.Serie := ds.FieldByName('SERIE_ALBC').AsString;
      Albaran.Numero := ds.FieldByName('NUMERO_ALBC').AsString;
      sTitulo := Format(STituloDocumentoDistribucionAlbaran, [
        Albaran.Serie, Albaran.Numero]);
      Configuracion := Default(TConfiguracionDistribucionTiendas);
      Configuracion.IdDocumento :=
        BuscarDocumentoDistribucionAlbaranCompra(
          dmmAlbaranesCompra.unqryTablaG.Connection, Albaran, sTitulo);
      iRespuesta := mrNo;
      if Configuracion.IdDocumento > 0 then
        iRespuesta := MessageDlg_fza(
          Format(SPreguntaAlbaranCompraYaDistribuido, [
            Albaran.Serie, Albaran.Numero, Configuracion.IdDocumento]),
          mtConfirmation, [mbYes, mbNo, mbCancel], 0);
      if iRespuesta = mrNo then
        Configuracion.IdDocumento :=
          CrearDocumentoDistribucionAlbaranCompra(
            dmmAlbaranesCompra.unqryTablaG.Connection, Albaran, sTitulo,
            Trim(IdentidadSesion.Usuario));
      if iRespuesta <> mrCancel then
      begin
        if Configuracion.IdDocumento <= 0 then
          ShowMessage_fza(SErrorAlbaranCompraSinLineasDistribuir)
        else
        begin
          Configuracion.Servicios :=
            CrearServiciosDistribucionTiendasUniDAC(
              dmmAlbaranesCompra,
              dmmAlbaranesCompra.unqryTablaG.Connection, UbicacionSesion);
          Configuracion.Usuario := Trim(IdentidadSesion.Usuario);
          Configuracion.PuedeImprimir := PuedeImprimir;
          if not TfrmModalDistribucionTiendas.Ejecutar(Self,
            Configuracion).HuboCambios and (iRespuesta = mrNo) then
            DescartarRepartoNuevo(dmmAlbaranesCompra.unqryTablaG.Connection,
              Configuracion.IdDocumento, sTitulo, Configuracion.Usuario);
        end;
      end;
    end;
  end;
end;

procedure TfrmMtoAlbaranesCompra.btnPegatinasClick(Sender: TObject);
var
  form    : TfrmPrintEtiqAlb;
  dmArt   : TdmArticulos;
  sSerie  : string;
  sNumero : string;
begin
  inherited;
  if not PuedeImprimir then
    Abort;
  if dmmAlbaranesCompra <> nil then
  begin
    if dmmAlbaranesCompra.unqryTablaG.IsEmpty then
      ShowMessage_fza(SErrorAlbaranCompraNoActivo)
    else
    begin
      if dmmAlbaranesCompra.unqryTablaG.State in [dsEdit, dsInsert] then
        dmmAlbaranesCompra.unqryTablaG.Post;
      sSerie := dmmAlbaranesCompra.unqryTablaG.FieldByName(
        'SERIE_ALBC').AsString;
      sNumero := dmmAlbaranesCompra.unqryTablaG.FieldByName(
        'NUMERO_ALBC').AsString;
  // El modal reutiliza el dataset de etiquetas del DM de articulos
  // (cdsEtiquetasArt, fxdsEtiquetasArt) para que el mismo .fr3 sirva
  // en ambos sitios. Creamos un DM temporal porque el form de
  // albaranes no necesita uno permanente.
  // TdmArticulos.Create dispara DataModuleCreate que ya asigna la
  // conexion. No necesitamos AbrirDetalles ni OpenTables — las queries
  // de print (unqryTarifasPrint, unqryArtPrint) se abren bajo demanda
  // desde el modal / CrearDataSetEtiquetasArt.
      dmArt := TdmArticulos.Create(nil);
    try
      form := TfrmPrintEtiqAlb.Create(Self);
      try
        form.DMArt := dmArt;
        form.DMAlbc := dmmAlbaranesCompra;
        form.Serie := sSerie;
        form.Numero := sNumero;
        form.ShowModal;
      finally
        FreeAndNil(form);
      end;
    finally
      FreeAndNil(dmArt);
    end;
    end;
  end;
end;

function TfrmMtoAlbaranesCompra.ContarHijosActivos: Integer;
begin
  Result := cBorradoConConfirmacionPropia;
end;

function TfrmMtoAlbaranesCompra.RecepcionPendiente: Boolean;
begin
  Result := Assigned(dmmAlbaranesCompra) and
    dmmAlbaranesCompra.HayRecepcionSinConfirmar and
    dmmAlbaranesCompra.TieneEntradasStock;
end;

function TfrmMtoAlbaranesCompra.PreguntarCancelarRecepcion: TModalResult;
begin
  Result := MessageDlg_fza(SPreguntaCancelarRecepcionCompra,
    mtWarning, [mbYes, mbNo, mbCancel], 0, mbCancel);
end;

procedure TfrmMtoAlbaranesCompra.ConfirmarRecepcion;
begin
  ConfirmarCantidadesEnEspera;
  dmmAlbaranesCompra.ConfirmarRecepcion;
end;

function TfrmMtoAlbaranesCompra.BorrarRecepcionPendiente: Boolean;
var
  sClave: string;
begin
  sClave := AlbaranClaveActual;
  // Se descarta primero la fila a medias, sin postearla al borrar.
  DescartarCambiosDePantalla;
  inherited btnCancelarClick(Self);
  actEliminarRegistroExecute(Self);
  Result := AlbaranClaveActual <> sClave;
end;

function TfrmMtoAlbaranesCompra.ResolverRecepcionPendiente: Boolean;
begin
  Result := True;
  if RecepcionPendiente then
    case PreguntarCancelarRecepcion of
      mrYes:
        Result := BorrarRecepcionPendiente;
      mrNo:
        ConfirmarRecepcion;
    else
      Result := False;
    end;
end;

procedure TfrmMtoAlbaranesCompra.DescartarEditorRecepcion;
var
  DatosVista: TDataSet;
begin
  tvLineasAlbaran.Controller.EditingController.HideEdit(False);
  // La cancelación de la cabecera desplaza el cursor. Descartar antes
  // las tallas sin lote para que AntesDesplazarHook no las confirme.
  DescartarCambiosDePantalla;
  DatosVista := tvLineasAlbaran.DataController.DataSet;
  if Assigned(DatosVista) and (DatosVista.State in dsEditModes) then
    tvLineasAlbaran.DataController.Cancel;
end;

procedure TfrmMtoAlbaranesCompra.ActualizarPivoteTrasCancelar;
var
  Pivote: IPivoteVentaAnadirLinea;
begin
  if Supports(FModoEntrada, IPivoteVentaAnadirLinea, Pivote) then
    Pivote.CancelarEdicionPendiente;
end;

function TfrmMtoAlbaranesCompra.ResolverConflictoRecepcion: Boolean;
begin
  Result := Assigned(dmmAlbaranesCompra) and
    dmmAlbaranesCompra.RecepcionObsoleta;
  if Result then
  begin
    // Los avisos de DataChange durante el refresco no deben reorganizar
    // las líneas mientras se está descartando la edición.
    FConstruyendoModo := True;
    try
      DescartarEditorRecepcion;
      dmmAlbaranesCompra.DescartarYRecargarRecepcion;
    finally
      FConstruyendoModo := False;
    end;
    ActualizarBloqueoRecepcion;
    ActualizarPivoteTrasCancelar;
  end;
end;

procedure TfrmMtoAlbaranesCompra.CancelarRecepcionMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if Button = mbLeft then
    FCancelarRecepcionPulsado := True;
end;

procedure TfrmMtoAlbaranesCompra.CancelarRecepcionMouseUp(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if (Button = mbLeft) and FCancelarRecepcionPulsado then
  begin
    FCancelarRecepcionPulsado := False;
    if btnCancelar.Enabled and PtInRect(btnCancelar.ClientRect, Point(X, Y)) then
    begin
      // Si el botón pierde el estado de pulsación durante un repintado,
      // completar el clic después de que DevExpress suelte la captura.
      FCancelarRecepcionPendiente := True;
      PostMessage(Handle, WM_CANCELAR_RECEPCION_CON_RATON, 0, 0);
    end;
  end;
end;

procedure TfrmMtoAlbaranesCompra.WMCancelarRecepcionConRaton(var Msg: TMessage);
begin
  if FCancelarRecepcionPendiente then
  begin
    FCancelarRecepcionPendiente := False;
    if btnCancelar.Enabled then
      btnCancelar.Click;
  end;
end;

procedure TfrmMtoAlbaranesCompra.btnCancelarRecepcionClick(Sender: TObject);
var
  Lineas: TDataSet;
begin
  FCancelarRecepcionPendiente := False;
  if not ResolverConflictoRecepcion and ResolverRecepcionPendiente then
  begin
    if dmmAlbaranesCompra.HayLineasGrabadasSinAvisar then
    begin
      MessageDlg_fza(SAvisoLineasAlbaranGrabadas, mtWarning, [mbOK], 0);
      dmmAlbaranesCompra.ReconocerLineasGrabadas;
    end;
    DescartarEditorRecepcion;
    Lineas := dmmAlbaranesCompra.unqryAlbaranesCompraLineas;
    if Lineas.State in dsEditModes then
      Lineas.Cancel;
    inherited btnCancelarClick(Sender);
    dmmAlbaranesCompra.DescartarAltaVaciaSinConfirmar;
    ActualizarPivoteTrasCancelar;
  end;
end;

function TfrmMtoAlbaranesCompra.PermitirSalidaRecepcion: Boolean;
begin
  Result := True;
  if Assigned(dmmAlbaranesCompra) and
     CheckOpenDatasets(dmmAlbaranesCompra) then
    Result := ResolverRecepcionPendiente;
end;

function TfrmMtoAlbaranesCompra.InterceptarCierre: Boolean;
begin
  Result := True;
  if Assigned(dmmAlbaranesCompra) and
     dmmAlbaranesCompra.HayAltaVaciaSinConfirmar then
  begin
    if CloseQuery then
      Result := inherited InterceptarCierre;
  end
  else if PermitirSalidaRecepcion then
    Result := inherited InterceptarCierre;
end;

function TfrmMtoAlbaranesCompra.CloseQuery: Boolean;
begin
  Result := False;
  if PermitirSalidaRecepcion then
  begin
    Result := inherited CloseQuery;
    if Result and Assigned(dmmAlbaranesCompra) then
      dmmAlbaranesCompra.DescartarAltaVaciaSinConfirmar;
  end;
end;

function TfrmMtoAlbaranesCompra.LineasCancelables: TDataSet;
begin
  Result := nil;
  if Assigned(dmmAlbaranesCompra) then
    Result := dmmAlbaranesCompra.unqryAlbaranesCompraLineas;
end;

function TfrmMtoAlbaranesCompra.DescartarAltaTallas: Boolean;
begin
  Result := not FModoRecogida and
    DescartarAltaTallasDocumento(cxgrdLineasAlbaran, FModoEntrada);
end;

function TfrmMtoAlbaranesCompra.CancelarEdicionConEscape: Boolean;
begin
  Result := ResolverConflictoRecepcion;
  // FZ-ISSUE-2692: en SDI y en pestañas el principal atiende Escape
  // antes de KeyDown. Descartar la fila antes de evaluar la cabecera.
  if not Result then
    Result := DescartarAltaTallas;
  if not Result and Assigned(dmmAlbaranesCompra) and
     dmmAlbaranesCompra.HayAltaVaciaSinConfirmar then
  begin
    btnCancelarRecepcionClick(Self);
    Result := True;
  end;
  // Con la fila del lector vacía, Escape aún no cancela la recepción.
  if not Result and not FModoRecogida and Assigned(dmmAlbaranesCompra) then
    Result := DescartarFilaSinArticuloConEscape(cxgrdLineasAlbaran,
      tvLineasAlbaran, dmmAlbaranesCompra.unqryAlbaranesCompraLineas);
  if not Result then
  begin
    Result := True;
    if PermitirSalidaRecepcion then
      Result := inherited CancelarEdicionConEscape;
  end;
end;

procedure TfrmMtoAlbaranesCompra.btnNuevoClick(Sender: TObject);
begin
  inherited;
  pcCab.ActivePage     := tsCabecera;
  pcAlbaran.ActivePage := tsLineasAlbaran;
end;

// Ventas ya hechas con fecha posterior al albarán. AAvisadas indica si ya
// se dijo ese número en este albarán. Lo anota antes de mostrar nada: el
// aviso atiende mensajes y podría repetirse encima de sí mismo.
function TfrmMtoAlbaranesCompra.ContarVentasPosteriores(
  out AAvisadas: Boolean): Integer;
var
  sClave: string;
begin
  Result := 0;
  AAvisadas := False;
  if Assigned(dmmAlbaranesCompra) and
     dmmAlbaranesCompra.unqryTablaG.Active and
     not dmmAlbaranesCompra.unqryTablaG.IsEmpty and
     (dmmAlbaranesCompra.unqryTablaG.State <> dsInsert) then
  begin
    sClave :=
      dmmAlbaranesCompra.unqryTablaG.FieldByName('SERIE_ALBC').AsString +
      #0 +
      dmmAlbaranesCompra.unqryTablaG.FieldByName('NUMERO_ALBC').AsString;
    if FClaveVentasAvisadas <> sClave then
      FVentasAvisadas := 0;
    Result := dmmAlbaranesCompra.VentasPosterioresAlAlbaran;
    AAvisadas := Result <= FVentasAvisadas;
    FClaveVentasAvisadas := sClave;
    FVentasAvisadas := Result;
  end;
end;

// La línea se guarda sola al salir de ella. El aviso espera a que la
// rejilla termine de cambiar de fila.
procedure TfrmMtoAlbaranesCompra.LineasAlbaranConfirmadas(Sender: TObject);
begin
  if not FAvisoVentasPendiente and HandleAllocated and
     not (csDestroying in ComponentState) then
    FAvisoVentasPendiente := PostMessage(Handle,
      WM_AVISAR_VENTAS_POSTERIORES_ALBC, 0, 0);
end;

procedure TfrmMtoAlbaranesCompra.WMAvisarVentasPosteriores(
  var Msg: TMessage);
var
  bAvisadas: Boolean;
  iVentas, iBorradas: Integer;
begin
  FAvisoVentasPendiente := False;
  if not (csDestroying in ComponentState) then
  begin
    iBorradas := dmmAlbaranesCompra.TomarVentasLineasBorradas;
    iVentas := ContarVentasPosteriores(bAvisadas);
    if iBorradas > 0 then
      AvisarGuardadoConLector_fza(GetParentForm(Self),
        Format(SAvisoLineasBorradasRecalculanVentas, [iBorradas]))
    else if (iVentas > 0) and not bAvisadas then
      AvisarGuardadoConLector_fza(GetParentForm(Self),
        Format(SAvisoAlbaranCompraRecalculaVentas, [iVentas]));
  end;
end;

// FZ-ISSUE-2084: si el albarán queda fechado antes de ventas ya hechas de
// sus artículos, el guardado avisa de que su coste se recalcula.
procedure TfrmMtoAlbaranesCompra.NotificarGuardado;
var
  bAvisadas: Boolean;
  iVentas, iBorradas: Integer;
begin
  iBorradas := dmmAlbaranesCompra.TomarVentasLineasBorradas;
  iVentas := ContarVentasPosteriores(bAvisadas);
  if iVentas > 0 then
    AvisarGuardadoConLector_fza(GetParentForm(Self),
      Format(SAvisoAlbaranCompraRecalculaVentas, [iVentas]))
  else
  begin
    inherited NotificarGuardado;
    if iBorradas > 0 then
      AvisarGuardadoConLector_fza(GetParentForm(Self),
        Format(SAvisoLineasBorradasRecalculanVentas, [iBorradas]));
  end;
end;

procedure TfrmMtoAlbaranesCompra.btnGrabarClick(Sender: TObject);
begin
  if RegistroLog <> nil then
    RegistroLog.RegistrarInformacion('AlbaranesCompra.btnGrabarClick: INICIO');
  ComprobarPermisoGrabar;
  try
    if FModoRecogida then
    begin
      tvLineasAlbaran.Controller.EditingController.HideEdit(True);
      if tvLineasAlbaran.Controller.EditingController.IsEditing then
        Abort;
      if (dmmAlbaranesCompra.unqryAlbaranesCompraLineas.State = dsInsert) and
         (ArticuloLineaActivaAlbaranCompra = '') then
        raise EValidacionRecogida.Create(SAvisoSkuLineaRecogida);
    end
    else
      DescartarAltaVaciaDocumento(tvLineasAlbaran,
        dmmAlbaranesCompra.unqryAlbaranesCompraLineas, 'ALBCLIN');
    if Assigned(FPivote) and FPivote.Activo and not FPivote.Expandido then
      FPivote.PersistirCantidadesPendientes;
    inherited;
    if Assigned(FPivote) and FPivote.Activo then
      FPivote.RecargarYRepublicar;
    if not CheckOpenDatasets(dmmAlbaranesCompra) then
      ConfirmarRecepcion;
  except
    on E: Exception do
      if FModoRecogida and AvisarValidacionRecogida(E) then
        Abort
      else
        raise;
  end;
end;

// Actualiza la cabecera y delega el modo al navegar entre albaranes.
procedure TfrmMtoAlbaranesCompra.dsTablaGDataChangeHook(Sender: TObject;
                                                       Field: TField);
begin
  if Field = nil then
    lblOrigenPrecio.Caption := '';
  if Assigned(dmmAlbaranesCompra) and HandleAllocated and
     not FRefrescoIvaPendiente and
     not (csDestroying in ComponentState) and
     ((Field = nil) or SameText(Field.FieldName, 'CODIGO_PRV_ALBC') or
      SameText(Field.FieldName, 'ESIVA_EXENTO_INTRACOMUNITARIO_ALBC')) and
     (FMostrandoIvaPrevio or dmmAlbaranesCompra.IvaProveedorPendiente) then
  begin
    FRefrescoIvaPendiente := PostMessage(Handle,
      WM_REFRESCAR_IVA_LINEAS_ALBC, 0, 0);
  end;
  if (Field = nil) or SameText(Field.FieldName, 'CODIGO_EMP_ALBC') then
    ActualizarVisibilidadModeloProveedor;
  if (Field = nil) or SameText(Field.FieldName, 'PAIS_ORIGEN_ALBC') then
    ActualizarNombrePaisProducto;
  if (Field = nil) or SameText(Field.FieldName, 'CODIGO_EMP_ALBC') then
  begin
    VisibilidadTrufa;
    ActualizarAgrupacion;
  end;
  if (pcAlbaran.ActivePage = tsTotales) and
     ((Field = nil) or Field.FieldName.StartsWith('PORCENTAJE_')) then
    ActualizarImportesVisibles(Self);
  // Refrescar el rotulo del proveedor al navegar entre albaranes (Field=nil)
  // o al cambiar CODIGO_PRV_ALBC tecleado directamente en el ButtonEdit.
  if (Field = nil) or SameText(Field.FieldName, 'CODIGO_PRV_ALBC') or
     SameText(Field.FieldName, 'MODALIDAD_ALBC') or
     SameText(Field.FieldName, 'CODIGO_CLI_ALBC') then
    ActualizarLabelProveedor;
  if (Field = nil) or SameText(Field.FieldName, 'NUMERO_FAC_ALBC') or
     SameText(Field.FieldName, 'SERIE_FAC_ALBC') or
     SameText(Field.FieldName, 'ESTADO_ALBC') then
    ActualizarFacturaDestino;
  if (Field = nil) and Assigned(dmmAlbaranesCompra) and
     dmmAlbaranesCompra.unqryTablaG.Active and
     (not dmmAlbaranesCompra.unqryTablaG.IsEmpty) then
    dmmAlbaranesCompra.RefrescarAlmacenes(
      dmmAlbaranesCompra.unqryTablaG.FieldByName(
        'CODIGO_EMP_ALBC').AsString);
  if (Field = nil) and Assigned(dmmAlbaranesCompra) then
    dmmAlbaranesCompra.EstablecerMovimientosProveedorVisible(
      pcAlbaran.ActivePage = tsProveedor);
  if Assigned(dmmAlbaranesCompra) and not FConstruyendoModo then
  begin
    if (Field = nil) and (pcPantalla.ActivePage = tsFicha) and
       (FClaveBloqueoRecepcion <> AlbaranClaveActual) then
      ActualizarBloqueoRecepcion;
    ReconstruirModoEntradaEnAltaDocumento(
      Field, dmmAlbaranesCompra.unqryAlbaranesCompraLineas,
      dsTablaG, FColsModoConstruido, FModoEntradaSel,
      FAltaModoReconstruida, ConstruirModoEntrada, True);
    ActualizarModoEntradaAlNavegarDocumento(
      Field, dmmAlbaranesCompra.unqryAlbaranesCompraLineas,
      dsTablaG, FColsModoConstruido, FModoEntradaSel,
      AlbaranClaveActual <> FAlbaranModoActual,
      ConstruirModoEntrada,
      DesempaquetarLineasEditables);
  end;
end;

function TfrmMtoAlbaranesCompra.AlbaranClaveActual: string;
begin
  Result := '';
  if Assigned(dsTablaG.DataSet) and dsTablaG.DataSet.Active then
    Result :=
      Trim(dsTablaG.DataSet.FieldByName('SERIE_ALBC').AsString) + '|' +
      Trim(dsTablaG.DataSet.FieldByName('NUMERO_ALBC').AsString);
end;

procedure TfrmMtoAlbaranesCompra.chkReagpAlbcChange(Sender: TObject);
var
  Cabecera: TDataSet;
  ReagpSolicitado: Boolean;
begin
  if not FSincronizandoReagp and Assigned(dmmAlbaranesCompra) then
  begin
    Cabecera := dmmAlbaranesCompra.unqryTablaG;
    ReagpSolicitado := chkReagpAlbc.Checked;
    if Cabecera.Active and
       (ReagpSolicitado <> dmmAlbaranesCompra.EsAlbaranReagp) then
    begin
      if dmmAlbaranesCompra.AlbaranTieneLineas then
      begin
        ActualizarLabelProveedor;
        ShowMessage_fza(SRegimenAlbaranConLineas);
      end
      else
        try
          if not (Cabecera.State in dsEditModes) then
            Cabecera.Edit;
          if ReagpSolicitado then
            Cabecera.FieldByName('MODALIDAD_ALBC').AsString := 'REAGP'
          else
            Cabecera.FieldByName('MODALIDAD_ALBC').AsString := 'ORDINARIA';
        finally
          ActualizarLabelProveedor;
        end;
    end;
  end;
end;

procedure TfrmMtoAlbaranesCompra.ActualizarLabelProveedor;
var
  Reagp, ReagpHabilitado: Boolean;
begin
  Reagp := Assigned(dmmAlbaranesCompra) and dmmAlbaranesCompra.EsAlbaranReagp;
  ReagpHabilitado := ReagpEnUso(ParametrosApp);
  FSincronizandoReagp := True;
  try
    chkReagpAlbc.Checked := Reagp;
    chkReagpAlbc.Visible := ReagpHabilitado;
    chkReagpAlbc.Properties.ReadOnly := not Assigned(dsTablaG.DataSet) or
      not dsTablaG.DataSet.Active or not dsTablaG.DataSet.CanModify or
      not dsTablaG.AutoEdit;
  finally
    FSincronizandoReagp := False;
  end;
  cbbAgricultorAlbc.Visible := Reagp;
  cbbAgricultorAlbc.Properties.ReadOnly := not ReagpHabilitado;
  cbbCODIGO_PRV_ALBC.Visible := not Reagp;
  cbbCanalIvaAlbc.Visible := not Reagp;
  cbbCanalAgrarioAlbc.Visible := Reagp;
  cbbCanalAgrarioAlbc.Properties.ReadOnly := not ReagpHabilitado;
  lblCompensacionAlbc.Visible := Reagp;
  curCompensacionAlbc.Visible := Reagp;
  grpDesgloseImpuestos.Visible := not Reagp;
  lblTotalImpuestos.Visible := not Reagp;
  curTOTAL_IMPUESTOS_ALBC.Visible := not Reagp;
  if Reagp then
  begin
    lblCodigoProveedor.Caption := SCaptionAgricultorAlbaran;
    lblProveedorNombreAlbc.Caption := '';
  end
  else if Assigned(dmmAlbaranesCompra) then
  begin
    lblCodigoProveedor.Caption := STextoProveedorCompras2;
    lblProveedorNombreAlbc.Caption := TextoProveedorDocumento(
      dmmAlbaranesCompra.unqryTablaG,
      dmmAlbaranesCompra.unqryPrvDataAlbc,
      'CODIGO_PRV_ALBC');
  end
  else
    lblProveedorNombreAlbc.Caption := '';
end;

// Hook AfterPost del detail: encadena la logica original del DM
// (CalcularTotalesAlbaranCompra) con la republicacion del controlador.
procedure TfrmMtoAlbaranesCompra.unqryLineasAfterPostHook(DataSet: TDataSet);
begin
  if Assigned(FAfterPostLineasOriginal) then
    FAfterPostLineasOriginal(DataSet)
  else if Assigned(dmmAlbaranesCompra) then
  begin
    dmmAlbaranesCompra.CalcularTotalesAlbaranCompra;
    if dmmAlbaranesCompra.unqryTablaG.State in dsEditModes then
      dmmAlbaranesCompra.unqryTablaG.Post
    else
      dmmAlbaranesCompra.SincronizarMovimientos;
  end;
  // En reorganizacion del modo de entrada la lib republica al final:
  // republicar por cada linea repite trabajo sin efecto visual.
  if ((dmmAlbaranesCompra = nil) or
      (not dmmAlbaranesCompra.EnReorganizacionLineas)) and
     Assigned(FPivote) and FPivote.Activo then
    FPivote.RecargarYRepublicar;
end;

procedure TfrmMtoAlbaranesCompra.unqryLineasAfterOpenHook(DataSet: TDataSet);
begin
  if Assigned(FAfterOpenLineasOriginal) then
    FAfterOpenLineasOriginal(DataSet);
  if Assigned(FPivote) and FPivote.Activo then
    FPivote.RecargarYRepublicar;
end;

// Al cambiar de linea con foco actualizamos los captions de las columnas
// talla y, si "atributo por columna" esta activo, recargamos los nombres
// de atributo del articulo activo.
procedure TfrmMtoAlbaranesCompra.tvLineasAlbaranFocusedRecordChanged(
  Sender: TcxCustomGridTableView; APrevFocusedRecord,
  AFocusedRecord: TcxCustomGridRecord;
  ANewItemRecordFocusingChanged: Boolean);
begin
  inherited;
  ActualizarFocoLineaDocumento(
    FGestorTallas, FPivote, FMostrarAtributos,
    CargarCaptionsAtributosLineaActiva);
  ActualizarCaptionEjeFila;
end;

// Sombreado de celdas talla fuera del conjunto pivot — delegamos en lib.
procedure TfrmMtoAlbaranesCompra.tvLineasAlbaranCustomDrawCell(
  Sender: TcxCustomGridTableView; ACanvas: TcxCanvas;
  AViewInfo: TcxGridTableDataCellViewInfo; var ADone: Boolean);
begin
  inherited;
  if Assigned(FPivote) then
    FPivote.CustomDrawCellTalla(Sender, ACanvas, AViewInfo, ADone);
end;

// Bloqueo de edicion en celdas talla fuera del conjunto — delegamos en lib.
procedure TfrmMtoAlbaranesCompra.tvLineasAlbaranEditing(
  Sender: TcxCustomGridTableView; AItem: TcxCustomGridTableItem;
  var AAllow: Boolean);
begin
  inherited;
  if Assigned(FEdicionModo) then
    FEdicionModo(Sender, AItem, AAllow)
  else if Assigned(FPivote) then
    FPivote.EditingCeldaTalla(Sender, AItem, AAllow);
  AAllow := AAllow and not lblRecepcionBloqueada.Visible;
  // La columna de color puede seguir visible por otra línea con tallas.
  // El editor sólo existe para los atributos de la línea actual.
  if AAllow and (AItem is TcxGridDBColumn) and (AItem.Tag in [1..5]) and
     SameText(TcxGridDBColumn(AItem).DataBinding.FieldName,
       'ATTR' + IntToStr(AItem.Tag) + '_VALOR_ALBCLIN') and
     Assigned(dmmAlbaranesCompra) then
    AAllow := AItem.Tag <= dmmAlbaranesCompra.unqryAlbaranesCompraLineas.
      FieldByName('NUM_ATRIBUTOS_ALBCLIN').AsInteger;
  if AAllow and (AItem is TcxGridDBColumn) and
     SameText(TcxGridDBColumn(AItem).DataBinding.FieldName,
       'CANTIDAD_ALBCLIN') and Assigned(dmmAlbaranesCompra) then
    AAllow := dmmAlbaranesCompra.unqryAlbaranesCompraLineas.
      FieldByName('PESO_BRUTO_ALBCLIN').IsNull;
end;

// Apaga TJvEnterAsTab al entrar al grid para que Enter navegue de
// celda a celda (combinado con FocusCellOnTab del grid en el DFM) y lo
// reactiva al salir. Misma logica que en Sesiones.
procedure TfrmMtoAlbaranesCompra.cxgrdLineasAlbaranEnter(Sender: TObject);
begin
  inherited;
  DesactivarEnterAsTabTemporal(Sender);
  ConfigurarEdicionExcelLineasDocumento(tvLineasAlbaran);
  EntrarGridLineasDocumento(
    Self, FColsModoConstruido, False, FModoEntrada,
    AsegurarPrimeraLineaAlbaranCompra, ConstruirModoEntrada, False);
end;

procedure TfrmMtoAlbaranesCompra.cxgrdLineasAlbaranExit(Sender: TObject);
var
  Editor: TcxCustomEdit;
begin
  inherited;
  Editor := nil;
  if Assigned(tvLineasAlbaran.Controller.EditingController) and
     tvLineasAlbaran.Controller.EditingController.IsEditing then
    Editor := tvLineasAlbaran.Controller.EditingController.Edit;
  if Editor is TcxCustomDropDownEdit then
    RestaurarEnterAsTabTemporal(Editor)
  else
    RestaurarEnterAsTabTemporal(Sender);
end;

procedure TfrmMtoAlbaranesCompra.SalirEdicionModoEntrada(
  Sender: TObject);
begin
  RestaurarEnterAsTabTemporal(Sender);
  if not (csDestroying in ComponentState) and HandleAllocated then
    PostMessage(Handle, WM_REVISAR_ENTER_AS_TAB_ALBARAN_COMPRA, 0, 0);
end;

procedure TfrmMtoAlbaranesCompra.WMRevisarEnterAsTabAlbaranCompra(
  var Msg: TMessage);
var
  ControlActivo: TWinControl;
begin
  ControlActivo := Screen.ActiveControl;
  if (ControlActivo <> nil) and
     ((ControlActivo = cxgrdLineasAlbaran) or
      cxgrdLineasAlbaran.ContainsControl(ControlActivo)) then
    DesactivarEnterAsTabTemporal(ControlActivo);
end;

procedure TfrmMtoAlbaranesCompra.ActualizarCaptionModoLineas;
begin
  tsLineasAlbaran.Caption := CaptionModoLineasDocumento(
    SCaptionTabLineasCompra, SCaptionTabLineasCompraSinConstruir,
    FColsModoConstruido,
    FModoEntradaSel, False);
end;

procedure TfrmMtoAlbaranesCompra.AplicarEtiquetas;
begin
  inherited;
  if Assigned(Traducciones) then
    Traducciones.Aplicar(Self);
  RotularColumnasHostDocumentoCompra(
    tvLineasAlbaran, FModoEntradaSel, 'ALBCLIN');
  ActualizarVisibilidadModeloProveedor;
  if FColsModoConstruido and (FModoEntradaSel = mcsAuto) then
    ReservarTitulosDesglose(tvLineasAlbaran, ScaleValue(24));
  ActualizarCaptionModoLineas;
end;

procedure TfrmMtoAlbaranesCompra.KeyDown(var Key: Word;
  Shift: TShiftState);
begin
  if (Key = VK_ESCAPE) and (Shift = []) and DescartarAltaTallas then
    Key := 0;
  if (Key = VK_ESCAPE) and (Shift = []) and FModoRecogida and
     Assigned(dmmAlbaranesCompra) and
     (dmmAlbaranesCompra.unqryAlbaranesCompraLineas.State = dsInsert) and
     not EsDesplegableAbierto(Screen.ActiveControl) and
     CancelarEdicionConEscape then
    Key := 0;
  if (Key = VK_F1) and (Shift = []) and
     (pcAlbaran.ActivePage = tsLineasAlbaran) then
    ConfirmarCantidadesEnEspera;
  if not FModoRecogida then
    ProcesarTeclaCambioModoDocumento(
      Key, Shift, (pcAlbaran.ActivePage = tsLineasAlbaran) and
      (dmmAlbaranesCompra <> nil), FModoEntradaSel,
      [mcsAuto, mcsSku, mcsTallasHorPed], tvLineasAlbaran,
      FModoEntrada, ConstruirModoEntrada);
  inherited;
end;

procedure TfrmMtoAlbaranesCompra.ConstruirModoEntrada;
var
  Cfg: TConfigColumnasSku;
  CfgPV: TGridPivoteVentaConfig;
  ds: TDataSet;
  bDegradarASku: Boolean;
  ModoEfectivo: TModoColumnasSku;
begin
  if (dmmAlbaranesCompra <> nil) and
     not (csDestroying in ComponentState) and not FConstruyendoModo then
  begin
    ds := dmmAlbaranesCompra.unqryAlbaranesCompraLineas;
    if ds.Active then
    begin
  FConstruyendoModo := True;
  try
  // El Post de totales tambien notifica Field=nil. Solo un cambio real
  // de albaran debe destruir las columnas: Tab aun puede estar usandolas.
  FAlbaranModoActual := AlbaranClaveActual;
  // Expansion/consolidacion en bloque (una linea por SKU): totales y
  // movimientos se recalculan UNA vez al finalizar en vez de por cada
  // post de linea (cascada de segundos al entrar al modo).
  dmmAlbaranesCompra.IniciarReorganizacionLineas;
  try
  PrepararReconstruccionModoDocumento(tvLineasAlbaran, ds,
    FModoEntrada, FTallaColumns, FAtribColumns, FColColorPivot);
  if Assigned(FPivote) then
    FPivote.OlvidarColumnas;
  FEdicionModo := nil;
  // Solo el DESGLOSE liga columnas a ATTRn: desempaquetar SKU->ATTR
  // (columnas reales _ALBCLIN; idempotente por linea). SKU y tallas
  // horizontal derivan del propio SKU: sin posts al navegar.
  if FModoEntradaSel = mcsAuto then
    DesempaquetarLineasEditables;
  Cfg := CrearConfigColumnasSkuDocumento(
    CrearServiciosColumnasSkuUniDAC(
      dmmAlbaranesCompra.unqryTablaG.Connection,
      function: string
      begin
        Result := ValorTextoDataSetCompra(
          dmmAlbaranesCompra.unqryTablaG,
          'CODIGO_PRV_ALBC');
      end),
    ContextoSesion, tvLineasAlbaran, ds, FModoEntradaSel,
    Trim(dmmAlbaranesCompra.unqryTablaG.
      FieldByName('CODIGO_ALM_ALBC').AsString), 'ALBCLIN');
  Cfg.RegistroLog := RegistroLog;
  Cfg.BusquedaVisual := BusquedaVisual;
  Cfg.DistribuidorTallasVisual := DistribuidorTallasVisual;
  Cfg.ValidadorArticulos := FValidadorArticulos;
  Cfg.LookupAtributos := FLookupAtributos;
  Cfg.UsarCombosAtributos := True;
  Cfg.BuscarSoloPadresEnDesglose := True;
  if FModoRecogida then
  begin
    Cfg.ConfigurarEditorSku :=
      procedure(AVista: TcxGridDBTableView)
      begin
        ConfigurarColumnaBusquedaDocumento(AVista, 'CODIGO_UNIDAD_ALBCLIN',
          colLineaAlbcCODIGO_UNIDADPropertiesButtonClick,
          colLineaAlbcCODIGO_UNIDADPropertiesValidate);
      end;
    Cfg.BuscarSkuEnDocumento :=
      procedure
      begin
        colLineaAlbcCODIGO_UNIDADPropertiesButtonClick(nil, 0);
      end;
  end;
  if FModoEntradaSel = mcsTallasHorPed then
  begin
    CfgPV := CrearConfigPivoteBandasDocumentoCompra(
      dmmAlbaranesCompra.unqryTablaG.Connection,
      IdentidadSesion.Usuario, dsTablaG,
      dmmAlbaranesCompra.dsAlbaranesCompraLineas,
      'ALBC', 'ALBCLIN',
      'PRECIO_COMPRA_SIVA_ARTICULO_ALBCLIN',
      CANT_TALLAS_MAX);
    CfgPV.CampoPorcentajeDto := 'PORCENTAJE_DTO_ALBCLIN';
    CfgPV.CampoLote := 'LOTE_ALBCLIN';
    CfgPV.CampoCaducidad := 'FECHA_CADUCIDAD_ALBCLIN';
    CfgPV.UnidadesMedida := UnidadesMedida;
    CfgPV.OmitirAvisoTallasRecortadas := True;
    // Albaran de compra: UNA sola cantidad por linea -> banda unica.
    CfgPV.BandaUnica := True;
    CfgPV.TabAPrimeraTalla := True;
    CfgPV.AvisoCantidadNegativa := SCantidadAlbaranCompraNegativa;
    // La columna Total del host pasa a UNIDADES del grupo en pivote.
    CfgPV.FieldTotalUdsGrupo := 'TOTAL_ALBCLIN';
    CfgPV.Repositorios :=
      CrearRepositorioPivoteVenta(
        CfgPV.Conexion, CfgPV.Usuario, BusquedaVisual);
    CfgPV.OnPuedeResolverEntrada :=
      PuedeIntroducirArticuloAlbaranCompra;
    CfgPV.OnElegirArticulo := BuscarArticuloAlbaranCompra;
    CfgPV.OnCrearLineaSku := PivoteVentaCrearLineaSku;
    CfgPV.OnCrearTallaConDto := AplicarArticuloAlbaranCompra;
    CfgPV.AnadirLineaNoAcumula := True;
    CfgPV.AgruparSinPrecio := True;
    CfgPV.AgruparPorAlmacen := True;
    CfgPV.OnBandaCambiada := PivoteVentaBandaCambiada;
    CfgPV.AlEsperarDatoCabecera := EditarCabeceraIncompleta;
    FModoEntrada := CrearModoEntradaGridPivoteVenta(Cfg, CfgPV);
  end
  else
    FModoEntrada := CrearModoEntradaGrid(Cfg);
  // El flag ANTES del Construir: si algo aborta a medias, nadie debe
  // tocar las columnas del dfm, muertas en el ClearItems.
  FColsModoConstruido := True;
  bDegradarASku := not ConstruirModoEntradaDocumento(
    FModoEntrada, ModoEntradaResuelto, DesactivarEnterAsTabTemporal,
    SalirEdicionModoEntrada, FModoEntradaSel,
    [mcsTallasHorPed], 'AlbaranesCompra');
  if not bDegradarASku then
  begin
    CrearColumnasHostAlbaranCompra;
    ActualizarVisibilidadModeloProveedor;
    FEdicionModo := tvLineasAlbaran.OnEditing;
    tvLineasAlbaran.OnEditing := tvLineasAlbaranEditing;
    AplicarBloqueoLineasRecepcion;
    // Rotulo por modo EFECTIVO (Auto puede degradar a SKU si faltan
    // las columnas ATTR en la BBDD) y, en desglose, mostrar Color y
    // Talla con nombres globales desde el principio (patron pedidos
    // de compra).
    ModoEfectivo := DetectarModoColumnasSku(Cfg);
    dmmAlbaranesCompra.EntradaPorTallas := ModoEfectivo = mcsTallasHorPed;
    tsLineasAlbaran.Caption := CaptionModoLineasDocumento(
      SCaptionTabLineasCompra, SCaptionTabLineasCompraSinConstruir,
      True, ModoEfectivo, False);
    if not (ModoEfectivo in [mcsSku, mcsTallasHorPed]) then
    begin
      MostrarColumnasAtributoGlobalesAlbc;
      ReservarTitulosDesglose(tvLineasAlbaran, ScaleValue(24));
      RestaurarColumnasDinamicas(tvLineasAlbaran, Cfg.Campos.AttrValor[1]);
    end;
  end;
  finally
    dmmAlbaranesCompra.FinalizarReorganizacionLineas;
  end;
  finally
    FConstruyendoModo := False;
  end;
  // La degradacion se realiza fuera de la guarda de reconstruccion.
  if bDegradarASku then
  begin
    FModoEntradaSel := mcsSku;
    ConstruirModoEntrada;
  end;
    end;
  end;
end;

procedure TfrmMtoAlbaranesCompra.MostrarColumnasAtributoGlobalesAlbc;
begin
  RotularDesgloseDocumento(tvLineasAlbaran, 'CODIGO_ART_ALBCLIN',
    FLookupAtributos,
    CrearColumnasDocumentoLecturas(
      dmmAlbaranesCompra.unqryTablaG.Connection));
end;

procedure TfrmMtoAlbaranesCompra.ActualizarVisibilidadModeloProveedor;
begin
  if Assigned(tvLineasAlbaran) and Assigned(dsTablaG) and
     Assigned(tvLineasAlbaran.GetColumnByFieldName('REF_PRV_ALBCLIN')) then
    AplicarVisibilidadModeloProveedor(tvLineasAlbaran, 'REF_PRV_ALBCLIN',
      EmpresaTrufaEnDocumento(ConexionPrincipal, dsTablaG.DataSet,
        'CODIGO_EMP_ALBC'));
end;

procedure TfrmMtoAlbaranesCompra.CrearColumnasHostAlbaranCompra;
var
  Columnas: TColumnasHostDocumentoCompra;
  Descuento, Peso: TcxGridDBColumn;

  // FZ-ISSUE-2755. La vista SKU de recogidas distribuye el ancho
  // disponible entre todas las columnas, incluidas las de peso y tara.
  procedure ReservarTitulo(Columna: TcxGridDBColumn);
  var
    Estilo: TcxViewParams;
  begin
    Columna.Styles.GetHeaderParams(Estilo);
    Columna.MinWidth := cxTextWidth(Estilo.Font, Columna.Caption) +
      ScaleValue(24);
  end;

begin
  Columnas := CrearColumnasHostDocumentoCompra(
    tvLineasAlbaran, FModoEntradaSel, 'ALBCLIN');
  if Assigned(Columnas.ColCantidad) then
    ReservarTitulo(Columnas.ColCantidad);
  ReservarTitulo(Columnas.ColPrecioCompra);
  ConfigurarColumnaIva;
  Descuento := tvLineasAlbaran.GetColumnByFieldName('PORCENTAJE_DTO_ALBCLIN');
  if Assigned(Descuento) then
  begin
    // MinValue y MaxValue iguales dejan la validación al evento.
    TcxCurrencyEditProperties(Descuento.Properties).MaxValue := 0;
    Descuento.Properties.OnValidate := ValidarDescuentoLinea;
  end;
  if Assigned(Columnas.ColCantidad) and ReagpEnUso(ParametrosApp) then
  begin
    Peso := CrearColumnaHostDocumento(tvLineasAlbaran,
      SCaptionPesoBrutoCompra, 'PESO_BRUTO_ALBCLIN', 88, True);
    Peso.Index := Columnas.ColCantidad.Index;
    ReservarTitulo(Peso);
    CrearColumnaHostDocumento(tvLineasAlbaran, SCaptionTaraCompra,
      'TARA_ALBCLIN', 68, True).Index := Columnas.ColCantidad.Index;
  end;
  ConvertirColumnaAlmacenEnLista(Columnas.ColAlmacen,
    dmmAlbaranesCompra.dsAlmacenesAlbc);
  VincularCantidadesHostDocumentoCompra(Columnas, FTallaColumns,
    UnidadesMedida, ValidarCantidadRecibida);
  if Assigned(ParametrosApp) then
    CrearColumnasLoteDocumento(tvLineasAlbaran, 'ALBCLIN',
      ActivacionVisualReposicion(ConexionPrincipal, ParametrosApp), nil,
      sllEntrada);
end;

procedure TfrmMtoAlbaranesCompra.ConfigurarColumnaIva;
var
  Columna: TcxGridDBColumn;
begin
  Columna := tvLineasAlbaran.GetColumnByFieldName('PORCENTAJE_IVA_ALBCLIN');
  if Assigned(Columna) then
  begin
    Columna.OnGetDisplayText := MostrarIvaLinea;
    if tvLineasAlbaran.GetColumnByFieldName('CODIGO_ART_ALBCLIN') = nil then
      CrearColumnaHostDocumento(tvLineasAlbaran, '', 'CODIGO_ART_ALBCLIN',
        80, False).Visible := False;
  end;
end;

procedure TfrmMtoAlbaranesCompra.WMRefrescarIvaLineas(var Msg: TMessage);
var
  Columna: TcxGridDBColumn;
  Filas: TcxCustomGridRecordsViewInfo;
  Celda: TcxGridTableDataCellViewInfo;
  I: Integer;
begin
  FRefrescoIvaPendiente := False;
  if Assigned(dmmAlbaranesCompra) and not (csDestroying in ComponentState)
  then
  begin
    FMostrandoIvaPrevio := dmmAlbaranesCompra.IvaProveedorPendiente;
    Columna := tvLineasAlbaran.GetColumnByFieldName('PORCENTAJE_IVA_ALBCLIN');
    if Assigned(Columna) and Columna.Visible then
    begin
      // Cuando termina el cambio en el desplegable, recalcular también
      // el texto de las celdas que DevExpress ya tiene en pantalla.
      Filas := tvLineasAlbaran.ViewInfo.RecordsViewInfo;
      for I := 0 to Filas.Count - 1 do
      begin
        Celda := Filas[I].GetCellViewInfoByItem(Columna);
        if Assigned(Celda) then
          Celda.Invalidate(True);
      end;
    end;
  end;
end;

procedure TfrmMtoAlbaranesCompra.MostrarIvaLinea(
  Sender: TcxCustomGridTableItem; ARecord: TcxCustomGridRecord;
  var AText: string);
var
  Articulo: TcxGridDBColumn;
  Porcentaje: Double;
begin
  if Assigned(dmmAlbaranesCompra) and (ARecord is TcxGridDataRow) and
     dmmAlbaranesCompra.IvaProveedorPendiente then
  begin
    Articulo := tvLineasAlbaran.GetColumnByFieldName('CODIGO_ART_ALBCLIN');
    if Assigned(Articulo) and dmmAlbaranesCompra.PrevisualizarIvaLinea(
      VarToStr(ARecord.Values[Articulo.Index]), Porcentaje) then
      AText := FormatFloat('0.##', Porcentaje);
  end;
end;

// Lector de codigo de barras a nivel de formulario: al leer, activa la
// pestana de lineas, enfoca la rejilla (su OnEnter persiste la cabecera,
// abre las lineas y construye el modo) y da de alta la linea dejando otra
// en blanco con el editor abierto, como en caja.
procedure TfrmMtoAlbaranesCompra.ConfigurarLectorDocumento;
begin
  FLectorDocumento := CrearLectorDocumentoGrid(
    Self, pcAlbaran, tsLineasAlbaran, cxgrdLineasAlbaran,
    function: Boolean
    begin
      Result := (pcPantalla.ActivePage = tsFicha) and
        Assigned(dmmAlbaranesCompra) and
        CabeceraDocumentoDisponible(dmmAlbaranesCompra.unqryTablaG);
    end,
    function: TDataSet
    begin
      Result := dmmAlbaranesCompra.unqryAlbaranesCompraLineas;
    end,
    ['CODIGO_ART_ALBCLIN', 'CODIGO_UNIDAD_ALBCLIN'],
    function: IArticulosValidador
    begin
      Result := FValidadorArticulos;
    end,
    function: IModoEntradaGrid
    begin
      Result := FModoEntrada;
    end,
    RegistroLog);
end;

procedure TfrmMtoAlbaranesCompra.ModoEntradaResuelto(const ACodArt, ASku,
  ADescripcion: string; ACompleto: Boolean);
begin
  // El flujo clasico del albaran de compra (precio de compra del
  // proveedor, IVA, modelo proveedor...) se reaprovecha tal cual:
  // AplicarArticuloAlbaranCompra acepta articulo o SKU.
  if ACompleto and (ASku <> '') then
    AplicarArticuloAlbaranCompra(ASku);
end;

procedure TfrmMtoAlbaranesCompra.PivoteVentaCrearLineaSku(
  const ACodigoSku: string);
begin
  AplicarArticuloAlbaranCompra(ACodigoSku);
end;

procedure TfrmMtoAlbaranesCompra.PivoteVentaBandaCambiada(
  ABanda: TBandaPivoteVenta);
begin
  ActualizarCaptionModoLineas;
end;

// Una cantidad espera la referencia del proveedor: el albarán queda en
// edición para poder escribirla, grabar o cancelar.
procedure TfrmMtoAlbaranesCompra.EditarCabeceraIncompleta;
begin
  if dmmAlbaranesCompra.unqryTablaG.State = dsBrowse then
    dmmAlbaranesCompra.unqryTablaG.Edit;
end;

procedure TfrmMtoAlbaranesCompra.ConfirmarCantidadesEnEspera;
var
  Pivote: IPivoteVentaCantidadesEnEspera;
begin
  if Supports(FModoEntrada, IPivoteVentaCantidadesEnEspera, Pivote) then
    Pivote.ConfirmarCantidadesEnEspera;
end;

// FZ-ISSUE-2346: en «Tallas horiz.» las cantidades que esperan un dato de
// la cabecera no están en los datos y se perdían al salir sin preguntar.
function TfrmMtoAlbaranesCompra.HayEditorGridModificado: Boolean;
var
  Pivote: IPivoteVentaCantidadesEnEspera;
begin
  Result := inherited HayEditorGridModificado or
    (Supports(FModoEntrada, IPivoteVentaCantidadesEnEspera, Pivote) and
     Pivote.HayCantidadesEnEspera);
end;

// FZ-ISSUE-2347: al cancelar la cabecera se intentaban grabar.
procedure TfrmMtoAlbaranesCompra.DescartarCambiosDePantalla;
var
  Pivote: IPivoteVentaCantidadesEnEspera;
begin
  inherited;
  if Supports(FModoEntrada, IPivoteVentaCantidadesEnEspera, Pivote) then
    Pivote.DescartarCantidadesEnEspera;
end;

procedure TfrmMtoAlbaranesCompra.PrepararGuardado;
begin
  inherited;
  // Con la referencia recién escrita ya en la cabecera.
  ConfirmarCantidadesEnEspera;
end;

// Cambiar de albarán no puede perder las cantidades en espera: se graban
// o, si sigue faltando la referencia, se avisa y no se cambia.
procedure TfrmMtoAlbaranesCompra.AntesDesplazarHook(DataSet: TDataSet);
begin
  if Assigned(FAntesDesplazarOriginal) then
    FAntesDesplazarOriginal(DataSet);
  if not (csDestroying in ComponentState) then
    ConfirmarCantidadesEnEspera;
end;

procedure TfrmMtoAlbaranesCompra.TallaEditValueChangedHook(Sender: TObject);
begin
  if Assigned(FPivote) and FPivote.Activo then
  begin
    if FPivote.Expandido then
      FPivote.CapturarARecibirEditValueChanged(Sender)
    else
      FPivote.CapturarCantidadEditValueChanged(Sender);
  end
  else if Assigned(FGestorTallas) then
    FGestorTallas.PersistirCeldaActiva(Sender);
end;

procedure TfrmMtoAlbaranesCompra.ValidarCantidadRecibida(Sender: TObject;
  var DisplayValue: Variant; var ErrorText: TCaption; var Error: Boolean);
begin
  if not Error and (StrToFloatDef(VarToStr(DisplayValue), 0) < 0) then
  begin
    Error := True;
    ErrorText := SCantidadAlbaranCompraNegativa;
  end;
end;

procedure TfrmMtoAlbaranesCompra.TallaValidateHook(Sender: TObject;
  var DisplayValue: Variant; var ErrorText: TCaption; var Error: Boolean);
begin
  if (not Error) and Assigned(FPivote) and FPivote.Activo and
     (not FPivote.Expandido) then
    FPivote.PersistirCantidadEditValueChanged(Sender, DisplayValue);
end;

procedure TfrmMtoAlbaranesCompra.actArticulosExecute(Sender: TObject);
begin
  inherited;
  ShowMtoCodigoDataSet(Self.Owner, 'Articulos',
    tvLineasAlbaran.DataController.DataSet,
    'CODIGO_ART_ALBCLIN');
end;

procedure TfrmMtoAlbaranesCompra.actIrProveedorExecute(Sender: TObject);
begin
  if Assigned(dmmAlbaranesCompra) then
    ShowMtoCodigoDataSet(Self.Owner, 'Proveedores',
      dmmAlbaranesCompra.unqryTablaG, 'CODIGO_PRV_ALBC')
  else
    ShowMto(Self.Owner, 'Proveedores');
end;

function TfrmMtoAlbaranesCompra.BuscarEmpresaAlbaranCompra(
  out ACodigo: string): Boolean;
var
  oConsulta: IConsultaComprasPantalla;
  oDatos: TDataSet;
begin
  ACodigo := '';
  oConsulta := FBusquedaEmpresas.ConsultarEmpresas;
  oDatos := oConsulta.DataSet;
  Result := BusquedaVisual.EjecutarBusquedaDataSet(
    STituloBuscarEmpresasAlbaranCompra, oDatos, 'frmMtoEmpFacSearch', Self);
  if Result then
    ACodigo := oDatos.FieldByName('CODIGO_EMP_EMP').AsString;
end;

function TfrmMtoAlbaranesCompra.BuscarProveedorAlbaranCompra(
  out ACodigo: string): Boolean;
var
  oConsulta: IConsultaComprasPantalla;
  oDatos: TDataSet;
begin
  ACodigo := '';
  oConsulta := FBusquedaProveedores.ConsultarProveedores;
  oDatos := oConsulta.DataSet;
  Result := BusquedaVisual.EjecutarBusquedaDataSet(
    STituloBuscarProveedoresAlbaranCompra, oDatos,
    'frmMtoAlbcProvSearch', Self);
  if Result then
    ACodigo := oDatos.FieldByName('CODIGO_PRV_PRV').AsString;
end;

procedure TfrmMtoAlbaranesCompra.btnCODIGO_EMP_ALBCPropertiesButtonClick(
  Sender: TObject; AButtonIndex: Integer);
var
  sCodigo : string;
  ds      : TDataSet;
begin
  inherited;
  if (AButtonIndex = 1) and Assigned(dmmAlbaranesCompra) then
  begin
    ds := dmmAlbaranesCompra.unqryTablaG;
    if ds.IsEmpty then
      MessageDlg_fza(SErrorAlbaranCompraNecesarioElegirEmpresa,
                 mtInformation, [mbOk], 0)
    else if BuscarEmpresaAlbaranCompra(sCodigo) then
    begin
      if not (ds.State in [dsInsert, dsEdit]) then
        ds.Edit;
      ds.FieldByName('CODIGO_EMP_ALBC').AsString := sCodigo;
    end;
  end;
end;

procedure TfrmMtoAlbaranesCompra.DesactivarEnterAsTabEnCombo(
  AComp: TcxDBLookupComboBox);
begin
  AComp.OnEnter := DesactivarEnterAsTabTemporal;
  AComp.OnExit  := RestaurarEnterAsTabTemporal;
  AComp.Properties.OnInitPopup := DesactivarEnterAsTabTemporal;
  AComp.Properties.OnCloseUp   := RestaurarEnterAsTabTemporal;
  AComp.Properties.PostPopupValueOnTab := True;
end;

procedure TfrmMtoAlbaranesCompra.SelectorEmisorButtonClick(
  Sender: TObject; AButtonIndex: Integer);
var
  Combo: TcxDBLookupComboBox;
  Cabecera: TDataSet;
  Codigo: string;
  EsAgricultor, Encontrado: Boolean;
begin
  inherited;
  if (Sender is TcxDBLookupComboBox) and Assigned(dmmAlbaranesCompra) then
  begin
    Combo := TcxDBLookupComboBox(Sender);
    Cabecera := dmmAlbaranesCompra.unqryTablaG;
    if Combo.Visible and not Combo.Properties.ReadOnly and
       (AButtonIndex >= 0) and
       (AButtonIndex < Combo.Properties.Buttons.Count) and
       (Combo.Properties.Buttons[
        AButtonIndex].Kind = bkEllipsis) then
    begin
      if not Cabecera.Active or Cabecera.IsEmpty then
        MessageDlg_fza(SErrorAlbaranCompraNecesarioElegirProveedor,
          mtInformation, [mbOk], 0)
      else if Cabecera.FieldByName(Combo.DataBinding.DataField).CanModify and
              (dsTablaG.AutoEdit or (Cabecera.State in dsEditModes)) then
      begin
        EsAgricultor := Combo = cbbAgricultorAlbc;
        if EsAgricultor then
          Encontrado := BusquedaVisual.EjecutarBusqueda(ConexionPrincipal,
            STituloBuscarAgricultores, SQL_CLIENTES_AGRICULTORES,
            'CODIGO_PRV_PRV', Codigo, 'frmMtoAlbcAgricultorSearch', Self)
        else
          Encontrado := BuscarProveedorAlbaranCompra(Codigo);
        if Encontrado then
        begin
          if not (Cabecera.State in dsEditModes) then
            Cabecera.Edit;
          Cabecera.FieldByName(Combo.DataBinding.DataField).AsString := Codigo;
        end;
      end;
    end;
  end;
end;

procedure TfrmMtoAlbaranesCompra.btnCODIGO_EMP_ALBCPropertiesEditValueChanged(
  Sender: TObject);
var
  e: TcxCustomEdit;
  sEmpresa: string;
begin
  inherited;
  if Assigned(dmmAlbaranesCompra) then
  begin
    if Assigned(dsTablaG.DataSet) and dsTablaG.DataSet.Active and
       (dsTablaG.DataSet.State in dsEditModes) and
       (Sender is TcxCustomEdit) then
    begin
      e := Sender as TcxCustomEdit;
      sEmpresa := Trim(VarToStr(e.EditingValue));
      if sEmpresa <> '' then
        dmmAlbaranesCompra.BuscarEmpresa(sEmpresa);
    end;
    dmmAlbaranesCompra.RefrescarAlmacenes('');
  end;
end;

procedure TfrmMtoAlbaranesCompra.btnCODIGO_EMP_ALBCKeyUp(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  inherited;
  if (Key = VK_RETURN) and (ssCtrl in Shift) then
  begin
    Key := 0;
    btnCODIGO_EMP_ALBCPropertiesButtonClick(Sender, 1);
  end;
end;

procedure TfrmMtoAlbaranesCompra.SelectorEmisorKeyUp(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  inherited;
  if (Key = VK_RETURN) and (ssCtrl in Shift) then
  begin
    Key := 0;
    SelectorEmisorButtonClick(Sender, 1);
  end;
end;

procedure TfrmMtoAlbaranesCompra.colLineaAlbcCODIGO_ARTPropertiesButtonClick(
  Sender: TObject; AButtonIndex: Integer);
var
  sCodigo: string;
begin
  inherited;
  sCodigo := BuscarArticuloAlbaranCompra;
  if sCodigo <> '' then
    AplicarArticuloAlbaranCompra(sCodigo);
end;

procedure TfrmMtoAlbaranesCompra.colLineaAlbcCODIGO_ARTPropertiesValidate(
  Sender: TObject; var DisplayValue: Variant; var ErrorText: TCaption;
  var Error: Boolean);
var
  sCodigo: string;
begin
  inherited;
  if not Error then
  begin
    sCodigo := Trim(VarToStr(DisplayValue));
    if sCodigo <> '' then
    begin
      AplicarArticuloAlbaranCompra(sCodigo);
      if Assigned(dmmAlbaranesCompra) and
         dmmAlbaranesCompra.unqryAlbaranesCompraLineas.Active and
         (dmmAlbaranesCompra.unqryAlbaranesCompraLineas.
            FindField('CODIGO_ART_ALBCLIN') <> nil) then
        DisplayValue := dmmAlbaranesCompra.unqryAlbaranesCompraLineas.
                          FieldByName('CODIGO_ART_ALBCLIN').AsString;
    end;
  end;
end;

procedure TfrmMtoAlbaranesCompra.colLineaAlbcCODIGO_UNIDADPropertiesButtonClick(
  Sender: TObject; AButtonIndex: Integer);
var
  sArt: string;
  sSku: string;
begin
  sArt := ArticuloLineaActivaAlbaranCompra;
  if FModoRecogida and (sArt = '') then
    sSku := BuscarArticuloAlbaranCompra
  else
    sSku := BuscarSkuAlbaranCompra(sArt);
  if sSku <> '' then
    AplicarArticuloAlbaranCompra(sSku);
end;

procedure TfrmMtoAlbaranesCompra.colLineaAlbcCODIGO_UNIDADPropertiesValidate(
  Sender: TObject; var DisplayValue: Variant; var ErrorText: TCaption;
  var Error: Boolean);
var
  sCodigo, SkuActual: string;
  Resolucion: TArtResolucionEntrada;
  Lineas: TDataSet;
begin
  inherited;
  if not Error and Assigned(dmmAlbaranesCompra) then
  begin
    Lineas := dmmAlbaranesCompra.unqryAlbaranesCompraLineas;
    sCodigo := Trim(VarToStr(DisplayValue));
    if FModoRecogida and (sCodigo <> '') then
    begin
      SkuActual := ValorTextoDataSetCompra(Lineas, 'CODIGO_UNIDAD_ALBCLIN');
      if SameText(sCodigo, SkuActual) and
         (ArticuloLineaActivaAlbaranCompra <> '') and
         not Lineas.FieldByName('ATTR1_VALOR_ALBCLIN').IsNull then
        DisplayValue := SkuActual
      else
      begin
        Resolucion := FValidadorArticulos.Resolver(sCodigo);
        Error := not Resolucion.Encontrado or Resolucion.RequiereSku;
        if Error then
        begin
          ErrorText := Resolucion.Mensaje;
          if ErrorText = '' then
            ErrorText := Format(SAvisoArticuloRequiereSku, [sCodigo]);
        end
        else
        begin
          AplicarArticuloAlbaranCompra(sCodigo);
          Error := not SameText(ArticuloLineaActivaAlbaranCompra,
            Resolucion.CodigoArticulo) or
            not SameText(ValorTextoDataSetCompra(Lineas,
              'CODIGO_UNIDAD_ALBCLIN'), Resolucion.CodigoSku);
          if Error then
            ErrorText := SAvisoSkuLineaRecogida
          else
            DisplayValue := ValorTextoDataSetCompra(Lineas,
              'CODIGO_UNIDAD_ALBCLIN');
        end;
      end;
    end
    else if sCodigo <> '' then
    begin
      AplicarArticuloAlbaranCompra(sCodigo);
      if Lineas.Active and Assigned(Lineas.FindField('CODIGO_UNIDAD_ALBCLIN')) then
        DisplayValue := Lineas.FieldByName('CODIGO_UNIDAD_ALBCLIN').AsString;
    end;
  end;
end;

procedure TfrmMtoAlbaranesCompra.AsegurarPrimeraLineaAlbaranCompra;
var
  dsCab: TDataSet;
  dsLin: TDataSet;
  sNumero: string;
  sSerie: string;
begin
  if Assigned(dmmAlbaranesCompra) then
  begin
    dsCab := dmmAlbaranesCompra.unqryTablaG;
    dsLin := dmmAlbaranesCompra.unqryAlbaranesCompraLineas;
    if (dsCab <> nil) and (dsLin <> nil) and dsCab.Active and
       (not dsCab.IsEmpty or (dsCab.State in dsEditModes)) then
    begin
      AsegurarCabeceraPersistidaParaLineas;
      sNumero := Trim(dsCab.FieldByName('NUMERO_ALBC').AsString);
      sSerie := Trim(dsCab.FieldByName('SERIE_ALBC').AsString);
      if ((sNumero <> '') and (sNumero <> '0') and (sSerie <> '')) or
         (FModoRecogida and (dsCab.State = dsInsert)) then
      begin
        if not dsLin.Active then
          dsLin.Open;
        if dsLin.IsEmpty and not (dsLin.State in dsEditModes) then
          dsLin.Append;
      end;
    end;
  end;
end;

procedure TfrmMtoAlbaranesCompra.colLinAlbcColorPivotButtonClick(
  Sender: TObject; AButtonIndex: Integer);
var
  sArt    : string;
  sActual : string;
  sNuevo  : string;
  sMensaje: string;
  Edit    : TWinControl;
  ScrPt   : TPoint;
  WidHint : Integer;
begin
  if (FPivote = nil) or (not FPivote.Activo) then
  begin
    MessageDlg_fza(SErrorActivarTallasHorizontalesParaColor,
               mtInformation, [mbOk], 0);
  end
  else
  begin
    sArt := ArticuloLineaActivaAlbaranCompra;
    if sArt = '' then
      MessageDlg_fza(SErrorArticuloNoSeleccionadoElegirColor,
                 mtInformation, [mbOk], 0)
    else
    begin
      CargarBasicosColorArticulo(sArt);
      if Length(FBasicosColor) = 0 then
        MessageDlg_fza(Format(SErrorArticuloSinColoresBasicosActivos, [sArt]),
                   mtInformation, [mbOk], 0)
      else
      begin
        sActual := FPivote.ColorCodigoLineaActiva;
        ScrPt.X := -1;
        ScrPt.Y := -1;
        WidHint := FColColorPivot.Width;
        if Sender is TWinControl then
        begin
          Edit := TWinControl(Sender);
          ScrPt := Edit.ClientToScreen(Point(0, Edit.Height));
          WidHint := Edit.Width;
        end;
        if SeleccionarAvConPaleta(
          ConexionPrincipal,
          ObtenerAtributoEjeArticulo(ConexionPrincipal,
            sArt, EJE_VARIACION_FILA),
          FBasicosColor,
          sActual,
          sNuevo, ScrPt.X, ScrPt.Y, WidHint, sArt) then
        begin
          if FPivote.CambiarColorLineaActiva(sNuevo, sMensaje) then
            FPivote.RecargarYRepublicar
          else if sMensaje <> '' then
            MessageDlg_fza(sMensaje, mtWarning, [mbOk], 0);
        end
      end;
    end;
  end;
end;

// "Ir a documento" (Ctrl+May+A): salta al pedido de compra del que nace
// el albaran (SERIE_PED_ALBC / NUMERO_PED_ALBC). Si el albaran se creo a
// mano y no procede de ningun pedido, avisamos en lugar de abrir un Mto
// vacio.
procedure TfrmMtoAlbaranesCompra.actIrDocumentoExecute(Sender: TObject);
begin
  inherited;
  if (dmmAlbaranesCompra <> nil) and
     (not dmmAlbaranesCompra.unqryTablaG.IsEmpty) then
    ShowMtoDocumentoDataSet(Self.Owner, 'PedidosCompra',
      dmmAlbaranesCompra.unqryTablaG,
      'SERIE_PED_ALBC', 'NUMERO_PED_ALBC',
      SAvisoAlbaranCompraSinPedido);
end;

procedure TfrmMtoAlbaranesCompra.PestanaActivada;
var
  Lineas: TDataSet;
begin
  inherited;
  if Assigned(dmmAlbaranesCompra) and not FModoRecogida then
  begin
    Lineas := dmmAlbaranesCompra.unqryAlbaranesCompraLineas;
    if PuedeRefrescarFicha(Lineas) and
       not dmmAlbaranesCompra.unqryTablaG.UpdatesPending and
       not dmmAlbaranesCompra.unqryAlbaranesCompraLineas.UpdatesPending then
    begin
      dmmAlbaranesCompra.unqryTablaG.RefreshRecord;
      ActualizarFacturaDestino;
      if Lineas.Active then
      begin
        Lineas.Refresh;
        if Assigned(FPivote) and FPivote.Activo then
          FPivote.RecargarYRepublicar;
      end;
    end;
  end;
end;

procedure TfrmMtoAlbaranesCompra.ActualizarFacturaDestino;
var
  HayDestino: Boolean;
  Estado: string;
  Izquierda: Integer;
begin
  Estado := CodigoMtoDataSet(dsTablaG.DataSet, 'ESTADO_ALBC');
  if SameText(Estado, 'FACTURADO') then
    Estado := CodigoMtoDataSet(dsTablaG.DataSet, 'ESTADO_VISIBLE_ALBC');
  lblEstadoRecepcion.Caption := TextoValorDocumento('ESTADO_ALBC', Estado);
  if SameText(Estado, 'CERRADO') and not lblRecepcionBloqueada.Visible then
    lblEstadoRecepcion.Caption := SNotaRecepcionCerrada;
  Izquierda := txtCantidadTotal.Left + txtCantidadTotal.Width;
  if Izquierda < lblCantidadTotal.Left + lblCantidadTotal.Width then
    Izquierda := lblCantidadTotal.Left + lblCantidadTotal.Width;
  Inc(Izquierda, ScaleValue(20));
  lblFacturaDestino.Left := Izquierda;
  txtNUMERO_FAC_ALBC.Left := Izquierda;
  btnIrFacturaCreada.Left := Izquierda;
  txtSERIE_FAC_ALBC.Left := Izquierda + txtNUMERO_FAC_ALBC.Width +
    ScaleValue(12);
  HayDestino := ClaveMtoDataSet(dsTablaG.DataSet,
    'SERIE_FAC_ALBC', 'NUMERO_FAC_ALBC') <> '';
  lblFacturaDestino.Visible := HayDestino;
  txtNUMERO_FAC_ALBC.Visible := HayDestino;
  txtSERIE_FAC_ALBC.Visible := HayDestino;
  btnIrFacturaCreada.Visible := HayDestino;
  actIrFacturaCreada.Enabled := HayDestino;
end;

procedure TfrmMtoAlbaranesCompra.actIrFacturaCreadaExecute(Sender: TObject);
var
  Pantalla: string;
begin
  inherited;
  if (dmmAlbaranesCompra <> nil) and
     (not dmmAlbaranesCompra.unqryTablaG.IsEmpty) then
  begin
    Pantalla := 'FacturasCompra';
    if dmmAlbaranesCompra.EsAlbaranReagp then
      Pantalla := 'ComprasDirectasTerceros';
    ShowMtoDocumentoDataSet(Self.Owner, Pantalla,
      dmmAlbaranesCompra.unqryTablaG,
      'SERIE_FAC_ALBC', 'NUMERO_FAC_ALBC',
      SAvisoAlbaranCompraSinFactura);
  end;
end;

procedure TfrmMtoAlbaranesCompra.btnAnadirLineaClick(Sender: TObject);
begin
  inherited;
  if FModoRecogida and
     dmmAlbaranesCompra.unqryAlbaranesCompraLineas.Active and
     (dmmAlbaranesCompra.unqryAlbaranesCompraLineas.State in dsEditModes) and
     (ArticuloLineaActivaAlbaranCompra <> '') then
  begin
    MessageDlg_fza('Cada albarán de recogida admite una sola línea.',
      mtInformation, [mbOK], 0);
    Abort;
  end
  else
    ConfirmarLineaDocumento(tvLineasAlbaran);
  if FModoRecogida then
    dmmAlbaranesCompra.CompletarLoteCampoParaLineas;
  AsegurarCabeceraPersistidaParaLineas;
  // El OnEnter de la rejilla abre las lineas y construye el modo de
  // entrada: sin el, el alta se haria sobre las columnas del dfm.
  pcAlbaran.ActivePage := tsLineasAlbaran;
  if cxgrdLineasAlbaran.CanFocus then
    cxgrdLineasAlbaran.SetFocus;
  AnadirLineaDocumento(dmmAlbaranesCompra.unqryAlbaranesCompraLineas,
    FModoEntrada);
end;

procedure TfrmMtoAlbaranesCompra.btnBorrarLineaClick(Sender: TObject);
begin
  inherited;
  if Assigned(dmmAlbaranesCompra) then
    BorrarLineaDocumento(dmmAlbaranesCompra.unqryAlbaranesCompraLineas,
      FModoEntrada, SPreguntaEliminarLineaAlbaranCompra, btnAnadirLineaClick);
end;

initialization
  RegistrarPantalla(TfrmMtoAlbaranesCompra);
  ForceReferenceToClass(TfrmMtoAlbaranesCompra);
end.
