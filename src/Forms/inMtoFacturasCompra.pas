{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoFacturasCompra                                          }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       22/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Mantenimiento de facturas de COMPRA.                                     }
{    Cabecera + lineas sobre fza_facturas_compra. Espejo simplificado         }
{    de inMtoFacturas adaptado a documento de compra (proveedor en            }
{    lugar de cliente, precio de compra en lugar de venta).                    }
{                                                                              }
{    Movimientos de stock: el data module (UniDataFacturasCompra)             }
{    detecta transiciones de ESTADO_FACC en BeforePost y dispara en            }
{    AfterPost la generacion (ABIERTA -> CERRADA) o reversion                  }
{    (CERRADA -> ABIERTA) via inLibFacturasCompraMovimientos.                 }
{    La generacion de factura sigue pendiente para un hito posterior.          }
{******************************************************************************}
unit inMtoFacturasCompra;

interface

uses
  inLibRegistroPantallas, inLibPivoteVentaCalculo,
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls,
  Forms, Dialogs, Uni, System.Types,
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
  inLibGridTallasInline,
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
  inLibSeleccionBancoEmpresaPersistenciaIntf,
  UniDataFacturasCompra, cxBlobEdit, dxShellDialogs, System.Actions,
  Vcl.ActnList, cxSplitter, cxListBox, inLibDocumento, inLibDocumentoIntf;

const
  CANT_TALLAS_MAX = MAX_TALLAS_HORIZONTAL;
  CANT_ATRIB_MAX  = 5;
  NOMBRE_PANTALLA_FACTURAS_COMPRA = 'frmMtoFacturasCompra';
  WM_REVISAR_ENTER_AS_TAB_FACTURA_COMPRA = WM_APP + 253;
  // FZ-ISSUE-2244: el 276 es DXM_SKINS_CHILDCHANGED de DevExpress y, con
  // tema, la ventana no recibía el aviso.
  WM_AVISAR_SIN_NIF_FACTURA_COMPRA = WM_APP + 676;

type
  TfrmMtoFacturasCompra = class(TfrmMtoDocumento)
    pnlTopFicha:         TPanel;
    splSplitterFicha:    TcxSplitter;
    pcCab:               TcxPageControl;
    tsCabecera:          TcxTabSheet;
    pnlBotonesAcciones:  TPanel;
    pnlBodyFicha:        TPanel;
    pcFactura:           TcxPageControl;
    tsLineasFactura:     TcxTabSheet;
    tsObservaciones:     TcxTabSheet;
    tsTotales:           TcxTabSheet;
    scrTotales:          TcxScrollBox;
    pnlBottomTotales:    TPanel;
    cxgrdLineasFactura:  TcxGrid;
    tvLineasFactura:     TcxGridDBTableView;
    cxgrdlvlLineasFactura: TcxGridLevel;

    // Cabecera
    lblNroFactura:    TcxLabel;
    txtNUMERO_FACC:   TcxDBTextEdit;
    lblSerieFactura:  TcxLabel;
    cbbSERIE_FACC:    TcxDBComboBox;
    lblFechaFactura:  TcxLabel;
    dteFECHA_FACC:    TcxDBDateEdit;
    lblEstadoFactura: TcxLabel;
    txtESTADO_FACC:   TcxDBTextEdit;
    btnCerrarBorrador: TcxButton;
    lblOrigenStock: TcxLabel;
    lblFacturaRectificada: TcxLabel;
    txtSerieFacturaRectificada: TcxDBTextEdit;
    txtNumeroFacturaRectificada: TcxDBTextEdit;
    btnIrFacturaRectificada: TcxButton;
    lblCodigoEmpresa: TcxLabel;
    btnCODIGO_EMP_FACC: TcxDBLookupComboBox;
    lblCodigoProveedor: TcxLabel;
    cbbCODIGO_PRV_FACC: TcxDBLookupComboBox;
    // Rotulo resuelto: nombre comercial del proveedor (con razon social
    // entre parentesis si difiere). Ver ActualizarLabelProveedor.
    lblProveedorNombreFacc: TcxLabel;
    lblRefProveedor:    TcxLabel;
    txtREF_PROVEEDOR_FACC: TcxDBTextEdit;
    lblCodigoAlmacen:   TcxLabel;
    cbbCODIGO_ALM_FACC: TcxDBLookupComboBox;
    lblFormaPago: TcxLabel;
    cbbFORMA_PAGO_FACC: TcxDBLookupComboBox;
    tsEfectos: TcxTabSheet;
    tsAdjuntos: TcxTabSheet;
    pnlAdjuntos: TPanel;
    btnAdjuntar: TcxButton;
    btnAbrirAdjunto: TcxButton;
    lstAdjuntos: TcxListBox;
    pnlEfectosTop: TPanel;
    btnGenerarEfectos: TcxButton;
    btnRegistrarPago: TcxButton;
    btnEditarVencimiento: TcxButton;
    cxgrdEfectos: TcxGrid;
    tvEfectos: TcxGridDBTableView;
    lvlEfectos: TcxGridLevel;

    // Totales
    lblTotalBases:        TcxLabel;
    curTOTAL_BASES_FACC:  TcxDBCurrencyEdit;
    lblTotalImpuestos:    TcxLabel;
    curTOTAL_IMPUESTOS_FACC: TcxDBCurrencyEdit;
    lblTotalLiquido:      TcxLabel;
    curTOTAL_LIQUIDO_FACC: TcxDBCurrencyEdit;
    spnTotalesPORCENTAJE_RETENCION_FACC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_IVAN_FACC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_REN_FACC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_IVAR_FACC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_RER_FACC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_IVAS_FACC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_RES_FACC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_IVAE_FACC: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_REE_FACC: TcxDBSpinEdit;
    chkTotalesESIVA_RECARGO_COMPRAS_FACC: TcxDBCheckBox;
    lblTotalesDtoComercial: TcxLabel;
    spnTotalesPORCENTAJE_DTO_COMERCIAL_FACC: TcxDBSpinEdit;
    curTotalesTOTAL_DTO_COMERCIAL_FACC: TcxDBCurrencyEdit;
    lblTotalesDtoFinanciero: TcxLabel;
    spnTotalesPORCENTAJE_DTO_FINANCIERO_FACC: TcxDBSpinEdit;
    curTotalesTOTAL_DTO_FINANCIERO_FACC: TcxDBCurrencyEdit;
    lblCantidadTotalTitulo: TcxLabel;
    lblCantidadTotalFacc: TcxLabel;
    lblTotalesFormaPago: TcxLabel;
    cbbTotalesFORMA_PAGO_FACC: TcxDBLookupComboBox;
    grpDesgloseImpuestos: TcxGroupBox;
    shpSeparador1: TShape;
    shpSeparador2: TShape;
    shpSeparador3: TShape;
    shpSeparador4: TShape;
    shpSeparador5: TShape;

    // Observaciones
    memObservaciones: TcxDBMemo;

    // Botones de accion
    btnAnadirLinea:       TcxButton;
    btnBorrarLinea:       TcxButton;
    btnTallasHorizontal:  TcxButton;
    btnAtributosColumna:  TcxButton;
    btnImprimirH: TcxButton;
    btnImprimirV: TcxButton;
    btnPegatinas: TcxButton;
    ActionList1: TActionList;
    actArticulos: TAction;
    actIrProveedor: TAction;

    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure tsAdjuntosShow(Sender: TObject);
    procedure btnAdjuntarClick(Sender: TObject);
    procedure btnAbrirAdjuntoClick(Sender: TObject);
    procedure lstAdjuntosClick(Sender: TObject);
    procedure btnNuevoClick(Sender: TObject);
    procedure btnGrabarClick(Sender: TObject);
    procedure btnAnadirLineaClick(Sender: TObject);
    procedure btnBorrarLineaClick(Sender: TObject);
    procedure btnTallasHorizontalClick(Sender: TObject);
    procedure btnAtributosColumnaClick(Sender: TObject);
    procedure btnImprimirHClick(Sender: TObject);
    procedure btnImprimirVClick(Sender: TObject);
    procedure btnPegatinasClick(Sender: TObject);
    // Eventos del grid de lineas — mismos handlers que en Sesiones de compra:
    // sin esto, las celdas talla quedan vacias al navegar, no se sombrean
    // las celdas fuera del conjunto pivot y Enter no salta de celda.
    procedure tvLineasFacturaFocusedRecordChanged(
                Sender: TcxCustomGridTableView;
                APrevFocusedRecord, AFocusedRecord: TcxCustomGridRecord;
                ANewItemRecordFocusingChanged: Boolean);
    procedure tvLineasFacturaCustomDrawCell(
                Sender: TcxCustomGridTableView;
                ACanvas: TcxCanvas;
                AViewInfo: TcxGridTableDataCellViewInfo;
                var ADone: Boolean);
    procedure tvLineasFacturaEditing(
                Sender: TcxCustomGridTableView;
                AItem: TcxCustomGridTableItem;
                var AAllow: Boolean);
    procedure cxgrdLineasFacturaEnter(Sender: TObject);
    procedure cxgrdLineasFacturaExit(Sender: TObject);
    procedure actArticulosExecute(Sender: TObject);
    procedure actIrProveedorExecute(Sender: TObject);
    procedure cbbSERIE_FACCPropertiesInitPopup(Sender: TObject);
    procedure cbbCODIGO_PRV_FACCPropertiesEditValueChanged(Sender: TObject);
    procedure cbbCODIGO_PRV_FACCPropertiesButtonClick(Sender: TObject;
                AButtonIndex: Integer);
    procedure cbbCODIGO_PRV_FACCKeyUp(Sender: TObject; var Key: Word;
                                      Shift: TShiftState);
    procedure btnGenerarEfectosClick(Sender: TObject);
    procedure tsEfectosShow(Sender: TObject);
    procedure btnCerrarBorradorClick(Sender: TObject);
    procedure btnIrFacturaRectificadaClick(Sender: TObject);
    procedure btnEditarVencimientoClick(Sender: TObject);
    procedure btnRegistrarPagoClick(Sender: TObject);
  private
    FAdjuntos: TArray<TAdjuntoFacturaCompra>;
    FTemporalesAdjuntos: TStrings;
    FActualizandoEmisor: Boolean;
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
    FBusquedaProveedores: IBusquedaProveedoresComprasPantalla;
    FBusquedasArticulos: IBusquedasCompraPersistencia;
  private
    // Guarda contra reentrada del toggle desde dsTablaGDataChangeHook
    // disparado por el Edit/Post de PersistirPreferenciaPivote (entre
    // el Edit y el set, la cabecera tiene el ESPIVOTE viejo y el hook
    // veria discrepancia con Activo).
    FInToggleClick   : Boolean;
    // === CONTRATO DE ENTRADA ColumnSKUcxGrid ===
    // F1 cicla Auto (desglose) -> SKU -> Tallas horizontal, con el
    // MISMO pivote tallashorped de venta (BANDA UNICA: Cantidad) sobre
    // lineas SKU reales, sin tabla de celdas. El Construir hace
    // ClearItems: las columnas del dfm y las del pivote de compras
    // antiguo mueren y las del documento se recrean en runtime. El
    // pivote de compras (FPivote/ESPIVOTE) queda RETIRADO de esta
    // pantalla (mismo criterio que albaranes/pedidos de compra).
    FModoEntrada: IModoEntradaGrid;
    FModoEntradaSel: TModoColumnasSku;
    FColsModoConstruido: Boolean;
    // El alta en curso ya reconstruyo la vista de tallas (FZ-ISSUE-035).
    FAltaModoReconstruida: Boolean;
    FLectorDocumento: TLectorDocumento;
    // AfterPost del módulo de datos (lotes de la línea y totales): el
    // hook lo encadena, como en albaranes y devoluciones de compra.
    FAfterPostLineasOriginal: TDataSetNotifyEvent;
    // Última factura de la que se ha avisado que no lleva NIF.
    FFacturaAvisadaSinNif: string;
    FImpresionVerticalAbierta: Boolean;
    FGenerandoEfectos: Boolean;
    procedure ValidarProveedorDirecto(Sender: TObject;
      var Valor: TcxEditValue; var Texto: TCaption; var Error: Boolean);
    procedure CargarAdjuntos;
    procedure ConfigurarLectorDocumento;
    // F-LOTEC-013: lote de las líneas (solo con interruptores).
    procedure ConfigurarTrazabilidadCompra;
    procedure CrearColumnasTallas;
    procedure CrearColumnasAtributos;
    procedure CargarBasicosColorArticulo(const ACodigoArt: string);
    procedure InicializarGestorYPivote;
    procedure RefrescarVisibilidadTallas;
    procedure RefrescarVisibilidadAtributos;
    procedure CargarCaptionsAtributosLineaActiva;
    procedure ActualizarCaptionEjeFila;
    procedure dsTablaGDataChangeHook(Sender: TObject; Field: TField);
    function FacturaCerrada: Boolean;
    procedure ActualizarBotonEstadoFactura;
    procedure ActualizarBotonGenerarEfectos;
    procedure ActualizarFacturaRectificada;
    function PreguntaCambioEstadoFactura(ACerrar: Boolean): string;
    // Pinta lblProveedorNombreFacc con el nombre comercial del proveedor
    // (razon social entre parentesis si difiere). Ver UniDataFacturasCompra
    // .unqryPrvDataFacc (lookup completo de fza_proveedores).
    procedure ActualizarLabelProveedor;
    procedure ActualizarSelectorEmisor;
    procedure ActualizarCantidadTotal(DataSet: TDataSet = nil);
    procedure unqryLineasAfterPostHook(DataSet: TDataSet);
    procedure AvisarSinNifProveedor;
    function PuedeTomarNifProveedor: Boolean;
    procedure ActualizarGrabarFactura(Sender: TObject);
    procedure GrabarFacturaExecute(Sender: TObject);
    procedure WMAvisarSinNif(var AMensaje: TMessage);
      message WM_AVISAR_SIN_NIF_FACTURA_COMPRA;
    procedure LineaBorrada(DataSet: TDataSet);
    procedure TallaEditValueChangedHook(Sender: TObject);
    procedure TallaValidateHook(Sender: TObject; var DisplayValue: Variant;
                                var ErrorText: TCaption;
                                var Error: Boolean);
    function PuedeIntroducirArticuloFacturaCompra: Boolean;
    function BuscarArticuloFacturaCompra: string;
    function BuscarSkuFacturaCompra(const ACodigoArt: string): string;
    function BuscarProveedorFacturaCompra(out ACodigo: string): Boolean;
    function ArticuloLineaActivaFacturaCompra: string;
    procedure AplicarArticuloFacturaCompra(const ACodigoArt: string);
    procedure EnfocarSkuFacturaCompra(AAbrirBusqueda: Boolean);
    procedure PresentarArticuloFacturaCompra(
      const AResultado: TResultadoAplicacionArticuloCompra);
    procedure colLineaFaccCODIGO_ARTPropertiesButtonClick(Sender: TObject;
                AButtonIndex: Integer);
    procedure colLineaFaccCODIGO_ARTPropertiesValidate(Sender: TObject;
                var DisplayValue: Variant; var ErrorText: TCaption;
                var Error: Boolean);
    procedure colLineaFaccCODIGO_UNIDADPropertiesButtonClick(Sender: TObject;
                AButtonIndex: Integer);
    procedure colLinFaccColorPivotButtonClick(Sender: TObject;
                AButtonIndex: Integer);
    procedure SalirEdicionModoEntrada(Sender: TObject);
    procedure WMRevisarEnterAsTabFacturaCompra(var Msg: TMessage);
      message WM_REVISAR_ENTER_AS_TAB_FACTURA_COMPRA;
    procedure AsegurarCabeceraPersistidaParaLineas;
    procedure AsegurarPrimeraLineaFacturaCompra;
    function PuedeActivarTallasHorizontal(var AMensaje: string): Boolean;
    procedure PersistirPreferenciaPivote;
    procedure ConstruirModoEntrada;
    procedure ActualizarVisibilidadModeloProveedor;
    procedure CrearColumnasHostFacturaCompra;
    procedure ModoEntradaResuelto(const ACodArt, ASku,
                                  ADescripcion: string;
                                  ACompleto: Boolean);
    procedure PivoteVentaCrearLineaSku(const ACodigoSku: string);
    procedure PivoteVentaBandaCambiada(ABanda: TBandaPivoteVenta);
    // Rotulo de modo en la pestania de lineas, como en ventas.
    procedure ActualizarCaptionModoLineas;
    // Color/Talla visibles con nombres globales en desglose,
    // mismo paso que albaranes/pedidos de compra.
    procedure MostrarColumnasAtributoGlobalesFacc;
    // FZ-ISSUE-168: pregunta antes de numerar una factura del proveedor
    // que ya estaba registrada.
    function ConfirmarFacturaRepetida(const ADocumento, AProveedor: string;
      const AExistente: TFacturaCompraRepetida): TDecisionFacturaCompraRepetida;
  protected
    FRepositorioSeleccionBanco: IRepositorioSeleccionBancoEmpresa;
    function LineasCancelables: TDataSet; override;
    // F1 = ciclar el modo de entrada (KeyPreview de TfrmBase),
    // mismo atajo que albaranes y pedidos de compra.
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public
    dmmFacturasCompra: TdmFacturasCompra;
    function CancelarEdicionConEscape: Boolean; override;
    function ContarHijosActivos: Integer; override;
    function CloseQuery: Boolean; override;
    procedure AplicarEtiquetas; override;
    function SqlRestriccionUsuario: string; override;
    function EsPantallaCompraDirecta: Boolean; virtual;
    procedure CrearTablaPrincipal; override;
  end;

function CrearFacturasCompraInyectada(
  AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const AComponer: TComponerFacturaCompraPantalla): TForm;

implementation

uses
  UniDataReposicionAutomatica,
  inLibComboProveedorDocumentoVcl,
  UniDataEjesVariacion,
  inLibMensajesVcl, inLibCorreoTickets,
  System.StrUtils, System.IOUtils, Winapi.ShellAPI,
  inLibTrazabilidad, inLibLotesPersistenciaIntf,
  inLibAsignacionLoteLectura, inLibLotesLineaDocumento,
  inLibTrazabilidadDocumento, UniDataLotesRepositorio,
  inMtoModalSeleccionLote,
  inLibFiltroUsuario, UniDataComprasDirectas, inLibErroresBBDD,
  UniDataComprasAgricultores,
  UniDataAplicacionArticuloCompra,
  inLibGridCantidad,
  inLibColumnasDocumento, UniDataColumnasDocumentoRepositorio,
  UniDataImpuestosRepositorio,
  UniDataTrufaClasificacion,
  UniDataGen, inLibGestorGuardianBorradoMto,
  inLibBusquedasCompra,
  inLibValidacionDocumento, UniDataValidacionDocumentoRepositorio,
  inLibPresentacionDocumento,
  inLibComprasImpuestos,
  inLibAtributosPaleta,
  inLibMsgArticulos, inLibMsgCompras, inLibMsgComun,
  UniDataArticulos,
  inMtoModalImpFacCompra,
  inMtoModalImpFacCompraV,
  inMtoModalEtiqArt, UniDataEtiquetasDocumentosCompra,
  inLibShowMto, inLibGenBusq,
  inLibValoresAutomaticos, UniDataValoresAutomaticosRepositorio,
  // Factoria del contrato de entrada ColumnSKUcxGrid.
  inLibColumnasSku,
  // Composicion del puerto de persistencia del pivote (V2).
  UniDataPivoteVenta, UniDataGridPivoteCompraRepositorio,
  UniDataColumnasSkuServicios, UniDataModoTallas,
  inMtoFacturasCompraPagosVcl, UniDataEfectosCompra;

{$R *.dfm}

type
  TfrmMtoFacturasCompraInyectada = class(TfrmMtoFacturasCompra)
  private
    FComponer: TComponerFacturaCompraPantalla;
  public
    constructor Create(
      AOwner: TComponent;
      const AContexto: TContextoAutorizacionPantalla;
      const AComponer: TComponerFacturaCompraPantalla); reintroduce;
    procedure CrearTablaPrincipal; override;
  end;

procedure ForceReferenceToClass(C: TClass); begin end;

function CrearFacturasCompraInyectada(
  AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const AComponer: TComponerFacturaCompraPantalla): TForm;
begin
  Result := TfrmMtoFacturasCompraInyectada.Create(
    AOwner,
    AContexto,
    AComponer);
end;

constructor TfrmMtoFacturasCompraInyectada.Create(
  AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const AComponer: TComponerFacturaCompraPantalla);
begin
  if not Assigned(AComponer) then
    raise EArgumentNilException.Create('AComponer');
  FComponer := AComponer;
  inherited Create(AOwner, AContexto);
end;

procedure TfrmMtoFacturasCompraInyectada.CrearTablaPrincipal;
var
  oContexto: TContextoFacturaCompraPantalla;
  oEntrada: TEntradaDocumentoCompraPantalla;
begin
  inherited;
  oEntrada := Default(TEntradaDocumentoCompraPantalla);
  oEntrada.Conexion := ConexionPrincipal;
  oEntrada.Cabecera := dmmFacturasCompra.unqryTablaG;
  oEntrada.Lineas := dmmFacturasCompra.unqryFacturasCompraLineas;
  FComponer(oEntrada, oContexto);
  FAplicacionArticuloCompra := oContexto.AplicacionArticulo;
  FValidadorArticulos := oContexto.ValidadorArticulos;
  FLookupAtributos := oContexto.LookupAtributos;
  FBusquedaProveedores := oContexto.BusquedaProveedores;
  FBusquedasArticulos := oContexto.BusquedasArticulos;
  FRepositorioSeleccionBanco := oContexto.SeleccionBanco;
  FComponer := nil;
end;

function TfrmMtoFacturasCompra.ContarHijosActivos: Integer;
begin
  Result := cBorradoConConfirmacionPropia;
end;

procedure TfrmMtoFacturasCompra.cbbSERIE_FACCPropertiesInitPopup(
  Sender: TObject);
var
  sEmpresa: string;
begin
  sEmpresa := '';
  if (dmmFacturasCompra <> nil) and
     dmmFacturasCompra.unqryTablaG.Active then
  begin
    sEmpresa := Trim(dmmFacturasCompra.unqryTablaG.
                       FieldByName('CODIGO_EMP_FACC').AsString);
  end;
  if (sEmpresa = '') or (sEmpresa = '0') then
  begin
    sEmpresa := Trim(UbicacionSesion.Empresa);
  end;
  if Assigned(dmmFacturasCompra) then
    dmmFacturasCompra.CargarSeriesCompra(cbbSERIE_FACC.Properties.Items);
  if cbbSERIE_FACC.Properties.Items.Count = 0 then
  begin
    if MessageDlg_fza(Format(SPreguntaAbrirSeriesFacturaCompra, [sEmpresa]),
                  mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    begin
      ShowMto(Self.Owner, 'Empresas');
    end;
  end;
end;

// dsTablaG apunta a la cabecera del factura de compra. El articulo
// activo vive en la fila del sub-grid tvLineasFactura
// (CODIGO_ART_FACCLIN / CODIGO_UNIDAD_FACCLIN).
function TfrmMtoFacturasCompra.BuscarArticuloFacturaCompra: string;
var
  sPrv: string;
  oDatos: TDataSet;
begin
  Result := '';
  if PuedeIntroducirArticuloFacturaCompra then
  begin
    sPrv := Trim(dmmFacturasCompra.unqryTablaG.
                   FieldByName('CODIGO_PRV_FACC').AsString);
    if CampoEmisorCompra(dmmFacturasCompra.unqryTablaG) =
       'CODIGO_CLI_FACC' then
    begin
      oDatos := ConsultarArticulosAgricultor(
        dmmFacturasCompra.unqryTablaG.Connection);
      try
        if BusquedaVisual.EjecutarBusquedaDataSet(
          STituloBuscarArticulosFacturaCompra, oDatos,
          'frmMtoReciboAgricolaArtSearch', Self) then
          Result := oDatos.FieldByName('CODIGO_ART_ART').AsString;
      finally
        FreeAndNil(oDatos);
      end;
    end
    else
      Result := BuscarArticuloProveedorCompra(
        FBusquedasArticulos, BusquedaVisual, sPrv,
        STituloBuscarArticulosFacturaCompra, 'frmMtoFaccArtSearch', Self);
  end;
end;

function TfrmMtoFacturasCompra.PuedeIntroducirArticuloFacturaCompra:
  Boolean;
var
  sPrv: string;
begin
  if FacturaCerrada then
    Exit(False);
  sPrv := '';
  if Assigned(dmmFacturasCompra) and
     dmmFacturasCompra.unqryTablaG.Active then
    sPrv := Trim(dmmFacturasCompra.unqryTablaG.FieldByName(
      CampoEmisorCompra(dmmFacturasCompra.unqryTablaG)).AsString);
  Result := (sPrv <> '') and (sPrv <> '0');
  if not Result then
    MessageDlg_fza(SErrorProveedorNoSeleccionadoBuscarArticulosFacturaCompra,
      mtInformation, [mbOk], 0);
end;

function TfrmMtoFacturasCompra.ArticuloLineaActivaFacturaCompra: string;
begin
  Result := '';
  if Assigned(dmmFacturasCompra) then
    Result := ValorTextoDataSetCompra(
      dmmFacturasCompra.unqryFacturasCompraLineas,
      'CODIGO_ART_FACCLIN');
end;

function TfrmMtoFacturasCompra.BuscarSkuFacturaCompra(
  const ACodigoArt: string): string;
var
  sArt: string;
begin
  Result := '';
  sArt := Trim(ACodigoArt);
  if not Assigned(dmmFacturasCompra) then
    MessageDlg_fza(SErrorFacturaCompraNoAbierta,
               mtInformation, [mbOk], 0)
  else if sArt = '' then
    MessageDlg_fza(SErrorArticuloNoSeleccionadoBuscarSkusFacturaCompra,
               mtInformation, [mbOk], 0)
  else
    Result := BuscarSkuArticuloCompra(
      FBusquedasArticulos, BusquedaVisual, sArt,
      Format(STituloBuscarSkusFacturaCompra, [sArt]),
      'frmMtoFaccSkuSearch', Self);
end;

procedure TfrmMtoFacturasCompra.CargarBasicosColorArticulo(
  const ACodigoArt: string);
begin
  FBasicosColor := ObtenerBasicosArticulo(
    ConexionPrincipal, ACodigoArt, ObtenerAtributoEjeArticulo(
      ConexionPrincipal, ACodigoArt, EJE_VARIACION_FILA));
end;

procedure TfrmMtoFacturasCompra.FormCreate(Sender: TObject);
begin
  // Columnas no-bound de tallas y atributos ANTES del inherited.
  CrearColumnasTallas;
  CrearColumnasAtributos;
  // Columna no-bound 'Color' solo visible en modo pivote: distingue las
  // lineas representantes que comparten articulo. El pintado del swatch
  // lo hace la libreria de pivote tras crearla (ver mas abajo).
  FColColorPivot := CrearColumnaColorPivoteDocumento(
    tvLineasFactura, 'colLinFaccColorPivot', 110);
  ConfigurarColumnaBotonDocumento(
    FColColorPivot, colLinFaccColorPivotButtonClick);
  inherited;
  ConfigurarBotonBusquedaDesplegable(
    cbbCODIGO_PRV_FACC,
    cbbCODIGO_PRV_FACCPropertiesButtonClick);
  ConfigurarColumnaBusquedaDocumento(
    tvLineasFactura, 'CODIGO_ART_FACCLIN',
    colLineaFaccCODIGO_ARTPropertiesButtonClick,
    colLineaFaccCODIGO_ARTPropertiesValidate);
  ConfigurarColumnaBusquedaDocumento(
    tvLineasFactura, 'CODIGO_UNIDAD_FACCLIN',
    colLineaFaccCODIGO_UNIDADPropertiesButtonClick);
  InicializarGestorYPivote;
  if Assigned(FPivote) then
    FColColorPivot.OnCustomDrawCell := FPivote.CustomDrawColorCell;
  // OnDataChange del master: al navegar entre facturas, el controlador
  // de pivote recarga y republica. cxGrid pierde los Values[] no-bound al
  // cambiar el record activo.
  dsTablaG.OnDataChange := dsTablaGDataChangeHook;
  actGrabarRegistro.OnUpdate := ActualizarGrabarFactura;
  actGrabarRegistro.OnExecute := GrabarFacturaExecute;
  btnImprimirH.Visible := not EsReciboAgricola(dsTablaG.DataSet);
  ActualizarFacturaRectificada;
  // Pintar el rotulo del proveedor de la factura enfocada al abrir el form.
  ActualizarLabelProveedor;
  ActualizarCantidadTotal;
  // AfterPost del detail: cxGrid borra los Values[] no-bound al repintar.
  // Republicamos via el controlador y conservamos la logica original del
  // DM: F-LOTEC-013, las series o lotes de más de la línea (copia de la
  // línea) y CalcularTotalesFacturaCompra.
  FAfterPostLineasOriginal :=
    dmmFacturasCompra.unqryFacturasCompraLineas.AfterPost;
  dmmFacturasCompra.unqryFacturasCompraLineas.AfterPost :=
                                             unqryLineasAfterPostHook;
  dmmFacturasCompra.unqryFacturasCompraLineas.AfterDelete := LineaBorrada;
  ActualizarBotonEstadoFactura;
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
  btnTallasHorizontal.Visible := False;
  btnAtributosColumna.Visible := False;
  ActualizarCaptionModoLineas;
  // Primera construccion al abrir la pantalla: sin ella, hasta entrar
  // en el grid se veian las columnas del dfm (ningun modo).
  if Assigned(dmmFacturasCompra) and
     dmmFacturasCompra.unqryFacturasCompraLineas.Active then
    ConstruirModoEntrada;
end;

function TfrmMtoFacturasCompra.EsPantallaCompraDirecta: Boolean;
begin
  Result := False;
end;

// InyectarFiltroSql pega fragmentos « AND ...»: el heredado ya lo es y la
// modalidad se añade igual (FZ-ISSUE-731).
function TfrmMtoFacturasCompra.SqlRestriccionUsuario: string;
begin
  Result := inherited + FiltroModalidadListaCompras(EsPantallaCompraDirecta);
end;

procedure TfrmMtoFacturasCompra.AplicarEtiquetas;
begin
  inherited;
  // La configuración de campos restaura los títulos de la lista.
  if Assigned(Traducciones) then
    Traducciones.Aplicar(Self);
  RotularColumnasHostDocumentoCompra(
    tvLineasFactura, FModoEntradaSel, 'FACCLIN');
  ActualizarVisibilidadModeloProveedor;
  ActualizarCaptionModoLineas;
end;

procedure TfrmMtoFacturasCompra.CrearTablaPrincipal;
begin
  InicializarDocumento(
    CrearConfiguracionDocumento(tdFactura, sdCompra));
  AsignarVistaLineasDocumento(tvLineasFactura);
  inherited;
  dmmFacturasCompra := TdmFacturasCompra(
    AsegurarDataModuleDocumento(
      Self, tdmDataModule, TdmFacturasCompra));
  ConfigurarTablaPrincipalDocumento(
    dmmFacturasCompra, dsTablaG, tvLineasFactura,
    dmmFacturasCompra.dsFacturasCompraLineas,
    [dmmFacturasCompra.unqryFacturasCompraLineas,
     dmmFacturasCompra.unqryEfectos],
    pkFieldName, 'SERIE_FACC;NUMERO_FACC');
  dmmFacturasCompra.EsCompraDirecta := EsPantallaCompraDirecta;
  tvEfectos.DataController.DataSource := dmmFacturasCompra.dsEfectos;
  cbbFORMA_PAGO_FACC.Properties.ListSource :=
    dmmFacturasCompra.dsFormasPago;
  VincularImportesCompra(tsTotales, dmmFacturasCompra.unqryTablaG,
    dmmFacturasCompra.unqryFacturasCompraLineas,
    'FACC', PrevisualizarTotalesCompra);
  cbbTotalesFORMA_PAGO_FACC.Properties.ListSource :=
    dmmFacturasCompra.dsFormasPago;
  // ListSource del combo de proveedor: busqueda incremental
  // por codigo o por nombre sobre el texto "codigo - nombre".
  // Reutiliza el lookup unqryPrvDataFacc, ya cargado para el rotulo.
  cbbCODIGO_PRV_FACC.Properties.ListSource := dmmFacturasCompra.dsPrvDataFacc;
  // FZ-ISSUE-937: tras elegir o salir se ve el codigo.
  if EsPantallaCompraDirecta then
    cbbCODIGO_PRV_FACC.ActiveProperties.OnValidate := ValidarProveedorDirecto;
  ConfigurarComboProveedorDocumento(cbbCODIGO_PRV_FACC);
  VincularEmpresaCompra(btnCODIGO_EMP_FACC, lblCodigoEmpresa,
    dmmFacturasCompra.CrearListaEmpresasCabecera);
  if EsPantallaCompraDirecta then
    cbbCODIGO_ALM_FACC.Properties.ListSource :=
      dmmFacturasCompra.dsAlmacenesFacc
  else
    VincularAlmacenCabecera(cbbCODIGO_ALM_FACC, btnCODIGO_EMP_FACC,
      dmmFacturasCompra.CrearListaAlmacenesCabecera);
  if FLectorDocumento = nil then
  begin
    ConfigurarLectorDocumento;
    ConfigurarTrazabilidadCompra;
  end;
  dmmFacturasCompra.OnFacturaRepetida := ConfirmarFacturaRepetida;
  dmmFacturasCompra.OnConfirmarStock :=
    function(Mensaje: string): Boolean
    begin
      Result := MessageDlg_fza(Mensaje, mtWarning, [mbYes, mbNo],
        0, mbNo) = mrYes;
    end;
end;

function TfrmMtoFacturasCompra.ConfirmarFacturaRepetida(
  const ADocumento, AProveedor: string;
  const AExistente: TFacturaCompraRepetida): TDecisionFacturaCompraRepetida;
var
  sClave, NombreProveedor: string;
begin
  NombreProveedor := '';
  if dmmFacturasCompra.unqryPrvDataFacc.Active then
    NombreProveedor := Trim(VarToStr(
      dmmFacturasCompra.unqryPrvDataFacc.Lookup(
        'CODIGO_PRV_PRV', AProveedor, 'NOMBRE_MOSTRADO_PRV')));
  if NombreProveedor = '' then
    NombreProveedor := AProveedor
  else
    NombreProveedor := NombreProveedor + ' (' + AProveedor + ')';
  case MessageDlg_fza(
         Format(SPreguntaFacturaCompraDocExternoRepetido,
           [ADocumento, NombreProveedor, AExistente.Serie, AExistente.Numero,
            DateToStr(AExistente.Fecha)]),
         mtWarning, [mbYes, mbNo, mbCancel], 0, mbCancel) of
    mrYes:
      Result := dfrRegistrar;
    mrNo:
      begin
        Result := dfrAbrirExistente;
        // El Post se aborta en BeforePost; la navegación va después, fuera
        // del evento del dataset.
        sClave := AExistente.Serie + ',' + AExistente.Numero;
        TThread.ForceQueue(nil,
          procedure
          begin
            if dsTablaG.State in dsEditModes then
              dsTablaG.DataSet.Cancel;
            ShowMto(Self.Owner, 'FacturasCompra', sClave);
          end);
      end;
  else
    Result := dfrCancelar;
  end;
end;

procedure TfrmMtoFacturasCompra.FormDestroy(Sender: TObject);
var
  Ruta: string;
begin
  if Assigned(FTemporalesAdjuntos) then
  begin
    for Ruta in FTemporalesAdjuntos do
      System.SysUtils.DeleteFile(Ruta);
    FreeAndNil(FTemporalesAdjuntos);
  end;
  FreeAndNil(FLectorDocumento);
  FAplicacionArticuloCompra := nil;
  FValidadorArticulos := nil;
  FLookupAtributos := nil;
  FBusquedaProveedores := nil;
  FBusquedasArticulos := nil;
  LiberarModoYGestoresDocumento(
    FModoEntrada, FPivote, FGestorTallas);
  inherited;
end;

// Crea CANT_TALLAS_MAX columnas no-bound al final del grid de lineas.
// Cada columna tiene Tag = 1..N (posicion en el conjunto pivot) y se
// hace visible / oculta por el gestor segun el conjunto activo.
procedure TfrmMtoFacturasCompra.CrearColumnasTallas;
begin
  CrearColumnasTallasDocumento(tvLineasFactura, 'dbcLinFaccTalla',
    50, FTallaColumns);
end;

// Columnas no-bound y de solo lectura para el desglose visual del SKU.
procedure TfrmMtoFacturasCompra.CrearColumnasAtributos;
begin
  CrearColumnasAtributosDocumento(tvLineasFactura,
    'dbcLinFaccAtrib', FAtribColumns);
end;

procedure TfrmMtoFacturasCompra.InicializarGestorYPivote;
var
  oBase: TConfigPivoteDocumentoCompra;
  oConfigTallas: TGridTallasConfig;
  oConfigPivote: TGridPivoteCompraConfig;
begin
  if Assigned(FGestorTallas) then
    FreeAndNil(FGestorTallas);
  if Assigned(FPivote) then
    FreeAndNil(FPivote);
  if Assigned(dmmFacturasCompra) then
  begin
    oBase := Default(TConfigPivoteDocumentoCompra);
    oBase.Conexion := dmmFacturasCompra.unqryTablaG.Connection;
    oBase.ContextoSesion := ContextoSesion;
    oBase.Usuario := IdentidadSesion.Usuario;
    oBase.Vista := tvLineasFactura;
    oBase.SourceMaster := dsTablaG;
    oBase.SourceLineas :=
      dmmFacturasCompra.dsFacturasCompraLineas;
    oBase.ConsultaLineas :=
      dmmFacturasCompra.unqryFacturasCompraLineas;
    oBase.ColumnasTallas := CopiarColumnasDocumento(FTallaColumns);
    oBase.ColColorPivot := FColColorPivot;
    oBase.PrefijoCabecera := 'FACC';
    oBase.PrefijoLinea := 'FACCLIN';
    oBase.PrefijoCelda := 'FACCCEL';
    oBase.NombreTablaDocumento := 'facturas';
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
        Result := dmmFacturasCompra.ConfirmarTotalLineaPendiente(ATotal);
      end;
    FGestorTallas := TGestorGridTallas.Create(oConfigTallas);
    ConfigurarEventosTallasDocumento(FTallaColumns,
      TallaEditValueChangedHook, TallaValidateHook);
    oConfigPivote := CrearConfigPivoteDocumentoCompra(oBase,
      FGestorTallas);
    FPivote := TGridPivoteCompra.Create(
      oConfigPivote,
      CrearRepositorioGridPivoteCompraUniDAC(ConexionPrincipal));
  end;
end;

procedure TfrmMtoFacturasCompra.RefrescarVisibilidadTallas;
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

procedure TfrmMtoFacturasCompra.RefrescarVisibilidadAtributos;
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
procedure TfrmMtoFacturasCompra.ActualizarCaptionEjeFila;
begin
  if Assigned(dmmFacturasCompra) then
    ActualizarCaptionEjeFilaDocumento(
      dmmFacturasCompra.unqryDefArticuloFacc,
      dmmFacturasCompra.unqryFacturasCompraLineas,
      'CODIGO_ART_FACCLIN', FColColorPivot, FArticuloEjeFila);
end;

procedure TfrmMtoFacturasCompra.CargarCaptionsAtributosLineaActiva;
begin
  if Assigned(dmmFacturasCompra) then
    CargarCaptionsAtributosDocumento(
      dmmFacturasCompra.unqryDefArticuloFacc,
      dmmFacturasCompra.unqryFacturasCompraLineas,
      'CODIGO_ART_FACCLIN', FAtribColumns);
end;

procedure TfrmMtoFacturasCompra.btnTallasHorizontalClick(Sender: TObject);
var
  sMensaje: string;
begin
  inherited;
  if (dmmFacturasCompra <> nil) and (FPivote <> nil) and
     not FInToggleClick then
  begin
    FInToggleClick := True;
    try
      if not FPivote.Activo then
      begin
        if PuedeActivarTallasHorizontal(sMensaje) then
        begin
          FPivote.Activar;
          if Sender <> nil then
            PersistirPreferenciaPivote;
        end
        else if Sender <> nil then
          MessageDlg_fza(sMensaje, mtWarning, [mbOk], 0);
      end
      else
      begin
        FPivote.Desactivar;
        if Sender <> nil then
          PersistirPreferenciaPivote;
      end;
    finally
      FInToggleClick := False;
    end;
  end;
end;

procedure TfrmMtoFacturasCompra.PersistirPreferenciaPivote;
begin
  PersistirPreferenciaPivoteDocumento(
    dsTablaG.DataSet, 'ESPIVOTE_HORIZONTAL_FACC', FPivote.Activo);
end;

procedure TfrmMtoFacturasCompra.btnImprimirHClick(Sender: TObject);
var
  form    : TfrmPrintFacCompra;
  sSerie  : string;
  sNumero : string;
begin
  inherited;
  if not PuedeImprimir then
    Abort;
  if dmmFacturasCompra = nil then
    ShowMessage_fza(SErrorFacturaCompraSinImpresionActiva)
  else if dmmFacturasCompra.unqryTablaG.IsEmpty then
    ShowMessage_fza(SErrorFacturaCompraSinImpresionActiva)
  else if EsReciboAgricola(dmmFacturasCompra.unqryTablaG) then
    btnImprimirVClick(Sender)
  else
  begin
    if dmmFacturasCompra.unqryTablaG.State in [dsEdit, dsInsert] then
      dmmFacturasCompra.unqryTablaG.Post;
    if dmmFacturasCompra.unqryFacturasCompraLineas.State in
       [dsEdit, dsInsert] then
      dmmFacturasCompra.unqryFacturasCompraLineas.Post;
    if not dmmFacturasCompra.FacturaActualTieneNifImpresion then
      ShowMessage_fza(SAvisoImpresionCompraSinNif);
    sSerie  := dmmFacturasCompra.unqryTablaG.FieldByName(
                 'SERIE_FACC').AsString;
    sNumero := dmmFacturasCompra.unqryTablaG.FieldByName(
                 'NUMERO_FACC').AsString;
    form := TfrmPrintFacCompra.Create(Self);
    try
      form.dmFacc         := dmmFacturasCompra;
      form.edtSerie.Text  := sSerie;
      form.edtNumero.Text := sNumero;
      form.ConfigurarDocumentoCorreo(
        tdcFacturaCompra, sSerie, sNumero);
      form.ShowModal;
    finally
      FreeAndNil(form);
    end;
  end;
end;

function TfrmMtoFacturasCompra.CloseQuery: Boolean;
begin
  Result := not FImpresionVerticalAbierta and inherited CloseQuery;
end;

procedure TfrmMtoFacturasCompra.btnImprimirVClick(Sender: TObject);
var
  form    : TfrmPrintFacCompraV;
  sSerie  : string;
  sNumero : string;
begin
  inherited;
  if not PuedeImprimir then
    Abort;
  if dmmFacturasCompra = nil then
    ShowMessage_fza(SErrorFacturaCompraSinImpresionActiva)
  else if dmmFacturasCompra.unqryTablaG.IsEmpty then
    ShowMessage_fza(SErrorFacturaCompraSinImpresionActiva)
  else
  begin
    if dmmFacturasCompra.unqryTablaG.State in [dsEdit, dsInsert] then
      dmmFacturasCompra.unqryTablaG.Post;
    if dmmFacturasCompra.unqryFacturasCompraLineas.State in
       [dsEdit, dsInsert] then
      dmmFacturasCompra.unqryFacturasCompraLineas.Post;
    if not dmmFacturasCompra.FacturaActualTieneNifImpresion then
      ShowMessage_fza(SAvisoImpresionCompraSinNif);
    sSerie  := dmmFacturasCompra.unqryTablaG.FieldByName(
                 'SERIE_FACC').AsString;
    sNumero := dmmFacturasCompra.unqryTablaG.FieldByName(
                 'NUMERO_FACC').AsString;
    form := TfrmPrintFacCompraV.Create(Self);
    FImpresionVerticalAbierta := True;
    try
      form.PopupMode := pmExplicit;
      form.PopupParent := Self;
      form.dmFacc         := dmmFacturasCompra;
      form.edtSerie.Text  := sSerie;
      form.edtNumero.Text := sNumero;
      form.ConfigurarDocumentoCorreo(
        tdcFacturaCompra, sSerie, sNumero);
      form.ShowModal;
    finally
      try
        FreeAndNil(form);
      finally
        FImpresionVerticalAbierta := False;
      end;
    end;
  end;
end;

procedure TfrmMtoFacturasCompra.btnPegatinasClick(Sender: TObject);
begin
  inherited;
  if not PuedeImprimir then
    Abort;
  // Una etiqueta por unidad de las lineas, como en pedidos y albaranes
  // (FZ-ISSUE-098).
  if (dmmFacturasCompra = nil) or dmmFacturasCompra.unqryTablaG.IsEmpty then
    ShowMessage_fza(SErrorFacturaCompraSinImpresionActiva)
  else
  begin
    if dmmFacturasCompra.unqryTablaG.State in [dsEdit, dsInsert] then
      dmmFacturasCompra.unqryTablaG.Post;
    if dmmFacturasCompra.unqryFacturasCompraLineas.State in
       [dsEdit, dsInsert] then
      dmmFacturasCompra.unqryFacturasCompraLineas.Post;
    MostrarEtiquetasDocumentoCompra(
      dmmFacturasCompra.unqryTablaG.Connection, dceFactura,
      dmmFacturasCompra.unqryTablaG.FieldByName('SERIE_FACC').AsString,
      dmmFacturasCompra.unqryTablaG.FieldByName('NUMERO_FACC').AsString,
      STituloImpresionEtiquetasBorradorCompra);
  end;
end;

procedure TfrmMtoFacturasCompra.btnAtributosColumnaClick(Sender: TObject);
begin
  inherited;
  FMostrarAtributos := not FMostrarAtributos;
  RefrescarVisibilidadAtributos;
end;

procedure TfrmMtoFacturasCompra.btnNuevoClick(Sender: TObject);
begin
  inherited;
  pcCab.ActivePage     := tsCabecera;
  pcFactura.ActivePage := tsLineasFactura;
end;

procedure TfrmMtoFacturasCompra.btnGrabarClick(Sender: TObject);
var
  sLineasSinSku: string;
begin
  DescartarAltaVaciaDocumento(tvLineasFactura,
    dmmFacturasCompra.unqryFacturasCompraLineas, 'FACCLIN');
  // Aviso: lineas con articulo con variaciones y sin SKU asignado
  // (no mueven stock).
  sLineasSinSku := LineasSinSkuRequerido(
    FValidadorArticulos,
    dmmFacturasCompra.unqryFacturasCompraLineas, 'FACCLIN');
  if (sLineasSinSku = '') or
     (MessageDlg_fza(Format(SPreguntaGrabarFacturaCompraSinSku,
                        [sLineasSinSku]),
                 mtWarning, [mbYes, mbNo], 0) = mrYes) then
  begin
    ComprobarPermisoGrabar;
    if Assigned(FPivote) and FPivote.Activo and
       not FPivote.Expandido then
      FPivote.PersistirCantidadesPendientes;
    dmmFacturasCompra.CompletarNifProveedor;
    inherited;
    if Assigned(FPivote) and FPivote.Activo then
      FPivote.RecargarYRepublicar;
    AvisarSinNifProveedor;
  end;
end;

// FZ-ISSUE-2244: el NIF es obligatorio en el libro de IVA soportado. Se
// avisa una vez por factura, ya grabada.
procedure TfrmMtoFacturasCompra.AvisarSinNifProveedor;
var
  oFactura: TDataSet;
  sFactura: string;
begin
  oFactura := dmmFacturasCompra.unqryTablaG;
  if (oFactura.State = dsBrowse) and (not oFactura.IsEmpty) then
  begin
    sFactura := oFactura.FieldByName('SERIE_FACC').AsString + '/' +
      oFactura.FieldByName('NUMERO_FACC').AsString;
    if (Trim(oFactura.FieldByName('NIF_PRV_FACC').AsString) = '') and
       (sFactura <> FFacturaAvisadaSinNif) then
    begin
      FFacturaAvisadaSinNif := sFactura;
      ShowMessage_fza(SAvisoFacturaCompraSinNifProveedor);
    end;
  end;
end;

// FZ-ISSUE-2477: el aviso pide poner el NIF en la ficha y volver a grabar.
// La factura ya está grabada y sin cambios, así que Grabar se deja activo.
function TfrmMtoFacturasCompra.PuedeTomarNifProveedor: Boolean;
var
  oFactura: TDataSet;
begin
  Result := False;
  if Assigned(dmmFacturasCompra) then
  begin
    oFactura := dmmFacturasCompra.unqryTablaG;
    Result := (oFactura.State = dsBrowse) and (not oFactura.IsEmpty) and
      (Trim(oFactura.FieldByName('NIF_PRV_FACC').AsString) = '') and
      (Trim(oFactura.FieldByName('CODIGO_PRV_FACC').AsString) <> '') and
      (CampoEmisorCompra(oFactura) = 'CODIGO_PRV_FACC') and
      (not FacturaCerrada) and PuedeAccionMto(apmModificar);
  end;
end;

procedure TfrmMtoFacturasCompra.ActualizarGrabarFactura(Sender: TObject);
begin
  // Un solo cambio: apagarlo y encenderlo entre pulsar y soltar el ratón
  // hacía perder el clic (FZ-ISSUE-2531).
  if PuedeTomarNifProveedor then
    TAction(Sender).Enabled := True
  else
    actGrabarRegistroUpdate(Sender);
end;

procedure TfrmMtoFacturasCompra.GrabarFacturaExecute(Sender: TObject);
begin
  ActualizarGrabarFactura(actGrabarRegistro);
  if actGrabarRegistro.Enabled then
    btnGrabarClick(Sender);
end;

procedure TfrmMtoFacturasCompra.WMAvisarSinNif(var AMensaje: TMessage);
begin
  AvisarSinNifProveedor;
end;

// Actualiza la cabecera y delega el modo al navegar entre facturas.
procedure TfrmMtoFacturasCompra.dsTablaGDataChangeHook(Sender: TObject;
                                                       Field: TField);
begin
  if (Field = nil) or SameText(Field.FieldName, 'CODIGO_EMP_FACC') then
    ActualizarVisibilidadModeloProveedor;
  if (Field = nil) and (pcFactura.ActivePage = tsAdjuntos) then
    CargarAdjuntos;
  if (Field = nil) or SameText(Field.FieldName, 'MODALIDAD_FACC') then
  begin
    btnImprimirH.Visible := not EsReciboAgricola(dsTablaG.DataSet);
    ActualizarSelectorEmisor;
  end;
  if ((Field = nil) or SameText(Field.FieldName, 'CODIGO_EMP_FACC')) and
     Assigned(dmmFacturasCompra) and
     dmmFacturasCompra.unqryTablaG.Active and
     (not dmmFacturasCompra.unqryTablaG.IsEmpty) then
    dmmFacturasCompra.RefrescarAlmacenes(
      dmmFacturasCompra.unqryTablaG.FieldByName(
        'CODIGO_EMP_FACC').AsString);
  if Assigned(Field) and SameText(Field.FieldName, 'CODIGO_EMP_FACC') and
     Assigned(dmmFacturasCompra) then
    dmmFacturasCompra.ProponerSerieAlElegirEmpresa;
  // Refrescar el rotulo del proveedor al navegar entre facturas (Field=nil)
  // o al cambiar CODIGO_PRV_FACC tecleado directamente en el ButtonEdit.
  if (Field = nil) or SameText(Field.FieldName, 'CODIGO_PRV_FACC') or
     SameText(Field.FieldName, 'CODIGO_CLI_FACC') then
    ActualizarLabelProveedor;
  // FZ-ISSUE-745: en compras directas la serie sigue al proveedor.
  if Assigned(Field) and
     (SameText(Field.FieldName, 'CODIGO_PRV_FACC') or
      SameText(Field.FieldName, 'CODIGO_CLI_FACC')) and
     Assigned(dmmFacturasCompra) then
    dmmFacturasCompra.ProponerSerieAlElegirProveedor;
  if Field = nil then
    ActualizarCantidadTotal;
  if (Field = nil) or SameText(Field.FieldName, 'ESTADO_FACC') then
  begin
    ActualizarBotonEstadoFactura;
    if pcFactura.ActivePage = tsEfectos then
      ActualizarBotonGenerarEfectos;
  end;
  if (Field = nil) or SameText(Field.FieldName, 'TIPO_FACC') or
     SameText(Field.FieldName, 'SERIE_FACC_RECTIFICADA_FACC') or
     SameText(Field.FieldName, 'NUMERO_FACC_RECTIFICADA_FACC') then
    ActualizarFacturaRectificada;
  if Assigned(dmmFacturasCompra) then
  begin
    ReconstruirModoEntradaEnAltaDocumento(
      Field, dmmFacturasCompra.unqryFacturasCompraLineas,
      dsTablaG, FColsModoConstruido, FModoEntradaSel,
      FAltaModoReconstruida, ConstruirModoEntrada, True);
    // FZ-ISSUE-2702: grabar los totales no cambia de factura. Reconstruir
    // aquí destruiría las columnas mientras se edita la talla o el precio.
    ActualizarModoEntradaAlNavegarDocumento(
      Field, dmmFacturasCompra.unqryFacturasCompraLineas,
      dsTablaG, FColsModoConstruido, FModoEntradaSel,
      not dmmFacturasCompra.GrabandoTotalesTrasLinea,
      ConstruirModoEntrada,
      dmmFacturasCompra.DesempaquetarAtributosLineas);
  end;
end;

procedure TfrmMtoFacturasCompra.CargarAdjuntos;
var
  Adjunto: TAdjuntoFacturaCompra;
begin
  FAdjuntos := nil;
  btnAdjuntar.Enabled := Assigned(dmmFacturasCompra) and
    dmmFacturasCompra.FacturaGuardadaParaAdjuntos and
    PuedeAccionMto(apmModificar);
  if Assigned(dmmFacturasCompra) then
    FAdjuntos := dmmFacturasCompra.ListarAdjuntos;
  lstAdjuntos.Items.BeginUpdate;
  try
    lstAdjuntos.Clear;
    for Adjunto in FAdjuntos do
      lstAdjuntos.Items.Add(Adjunto.Nombre);
  finally
    lstAdjuntos.Items.EndUpdate;
  end;
  lstAdjuntosClick(lstAdjuntos);
end;

procedure TfrmMtoFacturasCompra.tsAdjuntosShow(Sender: TObject);
begin
  CargarAdjuntos;
end;

procedure TfrmMtoFacturasCompra.lstAdjuntosClick(Sender: TObject);
begin
  btnAbrirAdjunto.Enabled := lstAdjuntos.ItemIndex >= 0;
end;

procedure TfrmMtoFacturasCompra.btnAdjuntarClick(Sender: TObject);
var
  Dialogo: TOpenDialog;
  Ruta: string;
begin
  if Assigned(dmmFacturasCompra) and PuedeAccionMto(apmModificar) and
     dmmFacturasCompra.FacturaGuardadaParaAdjuntos then
  begin
    Dialogo := TOpenDialog.Create(nil);
    try
      Dialogo.Filter := FILTRO_ADJUNTOS_COMPRA;
      Dialogo.Options := Dialogo.Options +
        [ofAllowMultiSelect, ofFileMustExist, ofNoChangeDir];
      if Dialogo.Execute(Handle) then
        try
          for Ruta in Dialogo.Files do
            dmmFacturasCompra.ArchivarAdjunto(Ruta);
        finally
          CargarAdjuntos;
        end;
    finally
      Dialogo.Free;
    end;
  end;
end;

procedure TfrmMtoFacturasCompra.btnAbrirAdjuntoClick(Sender: TObject);
var
  Indice: Integer;
  Extension, Ruta: string;
  Archivo: TFileStream;
begin
  Indice := lstAdjuntos.ItemIndex;
  if Assigned(dmmFacturasCompra) and (Indice >= 0) and
     (Indice < Length(FAdjuntos)) then
  begin
    Extension := ExtractFileExt(FAdjuntos[Indice].Nombre);
    if not MatchText(Extension,
      ['.pdf', '.png', '.jpg', '.jpeg', '.tif', '.tiff', '.bmp']) then
      raise EValidacionBBDD.Create(SAdjuntoCompraSinVisor);
    Ruta := TPath.Combine(TPath.GetTempPath,
      'ViraCash_' + TGUID.NewGuid.ToString + Extension);
    try
      Archivo := TFileStream.Create(Ruta, fmCreate);
      try
        dmmFacturasCompra.LeerAdjunto(FAdjuntos[Indice].Id, Archivo);
      finally
        Archivo.Free;
      end;
      if NativeInt(ShellExecute(Handle, 'open', PChar(Ruta),
        nil, nil, SW_SHOWNORMAL)) <= 32 then
        raise EValidacionBBDD.Create(SAdjuntoCompraSinVisor);
      if not Assigned(FTemporalesAdjuntos) then
        FTemporalesAdjuntos := TStringList.Create;
      FTemporalesAdjuntos.Add(Ruta);
    except
      System.SysUtils.DeleteFile(Ruta);
      raise;
    end;
  end;
end;

procedure TfrmMtoFacturasCompra.ActualizarSelectorEmisor;
var
  sCampo: string;
begin
  if Assigned(dmmFacturasCompra) and
     dmmFacturasCompra.unqryTablaG.Active and
     not FActualizandoEmisor then
  begin
    FActualizandoEmisor := True;
    try
      sCampo := CampoEmisorCompra(dmmFacturasCompra.unqryTablaG);
      dmmFacturasCompra.ActualizarDatosEmisor;
      cbbCODIGO_PRV_FACC.DataBinding.DataField := sCampo;
      if sCampo = 'CODIGO_CLI_FACC' then
        lblCodigoProveedor.Caption := SClienteAgricultorEmisor
      else if EsPantallaCompraDirecta then
        lblCodigoProveedor.Caption := SProveedorEmisor;
      lblCodigoProveedor.Hint := lblCodigoProveedor.Caption;
      ActualizarLabelProveedor;
    finally
      FActualizandoEmisor := False;
    end;
  end;
end;

procedure TfrmMtoFacturasCompra.ValidarProveedorDirecto(Sender: TObject;
  var Valor: TcxEditValue; var Texto: TCaption; var Error: Boolean);
var
  Codigo: string;
begin
  // El validador del combo solo ve proveedores habilitados.
  if Error and Assigned(dmmFacturasCompra) and
     (cbbCODIGO_PRV_FACC.DataBinding.DataField = 'CODIGO_PRV_FACC') then
  begin
    Codigo := Trim(VarToStr(Valor));
    if dmmFacturasCompra.TextoProveedorSinFacturacionDirecta(Codigo) <> '' then
    begin
      // FZ-ISSUE-2615: se avisa una vez y queda el proveedor que hubiera.
      // Con el error, el código seguía escrito y el aviso se repetía.
      MessageDlg_fza(Format(SProveedorNoDirecto, [Codigo]), mtWarning,
        [mbOk], 0);
      // El combo muestra «código y nombre», no el código solo.
      Valor := VarToStr(dmmFacturasCompra.unqryPrvDataFacc.Lookup(
        'CODIGO_PRV_PRV', dmmFacturasCompra.unqryTablaG.FieldByName(
          'CODIGO_PRV_FACC').AsString, 'PROVEEDOR_BUSQUEDA'));
      Error := False;
    end;
  end;
end;

procedure TfrmMtoFacturasCompra.ActualizarLabelProveedor;
var
  sSinDirecta: string;
begin
  if Assigned(dmmFacturasCompra) then
  begin
    lblProveedorNombreFacc.Caption := TextoProveedorDocumento(
      dmmFacturasCompra.unqryTablaG,
      dmmFacturasCompra.unqryPrvDataFacc,
      CampoEmisorCompra(dmmFacturasCompra.unqryTablaG));
    // FZ-ISSUE-745: en compras directas la lista solo trae proveedores con
    // facturación directa; otro existente no es «no encontrado».
    if EsPantallaCompraDirecta and
       not EsReciboAgricola(dmmFacturasCompra.unqryTablaG) and
       dmmFacturasCompra.unqryTablaG.Active and
       not dmmFacturasCompra.unqryTablaG.IsEmpty and
       not dmmFacturasCompra.unqryPrvDataFacc.Locate('CODIGO_PRV_PRV',
         Trim(dmmFacturasCompra.unqryTablaG.FieldByName(
           'CODIGO_PRV_FACC').AsString), []) then
    begin
      sSinDirecta := dmmFacturasCompra.TextoProveedorSinFacturacionDirecta(
        dmmFacturasCompra.unqryTablaG.FieldByName(
          'CODIGO_PRV_FACC').AsString);
      if sSinDirecta <> '' then
        lblProveedorNombreFacc.Caption := sSinDirecta;
    end;
  end
  else
    lblProveedorNombreFacc.Caption := '';
end;

function TfrmMtoFacturasCompra.LineasCancelables: TDataSet;
begin
  Result := nil;
  if Assigned(dmmFacturasCompra) then
    Result := dmmFacturasCompra.unqryFacturasCompraLineas;
end;

procedure TfrmMtoFacturasCompra.ActualizarCantidadTotal(DataSet: TDataSet);
begin
  if Assigned(dmmFacturasCompra) then
    lblCantidadTotalFacc.Caption :=
      FormatFloat('#,##0.######', dmmFacturasCompra.CantidadTotalFactura)
  else
    lblCantidadTotalFacc.Caption := '0';
end;

// Hook AfterPost del detail: encadena la logica original del DM
// (CalcularTotalesFacturaCompra) con la republicacion del controlador.
procedure TfrmMtoFacturasCompra.LineaBorrada(DataSet: TDataSet);
begin
  dmmFacturasCompra.TrasBorrarLinea(DataSet);
  ActualizarCantidadTotal;
  if Assigned(FPivote) and FPivote.Activo then
    FPivote.RecargarYRepublicar;
end;

procedure TfrmMtoFacturasCompra.unqryLineasAfterPostHook(DataSet: TDataSet);
begin
  if Assigned(FAfterPostLineasOriginal) then
    FAfterPostLineasOriginal(DataSet)
  else if Assigned(dmmFacturasCompra) then
    dmmFacturasCompra.CalcularTotalesFacturaCompra;
  ActualizarCantidadTotal;
  if Assigned(FPivote) and FPivote.Activo then
    FPivote.RecargarYRepublicar;
  // En un alta normal la cabecera y la línea se graban solas, sin pasar
  // por Grabar. El aviso espera a que termine este guardado.
  if HandleAllocated then
    PostMessage(Handle, WM_AVISAR_SIN_NIF_FACTURA_COMPRA, 0, 0);
end;

// Al cambiar de linea con foco actualizamos los captions de las columnas
// talla y, si "atributo por columna" esta activo, recargamos los nombres
// de atributo del articulo activo.
procedure TfrmMtoFacturasCompra.tvLineasFacturaFocusedRecordChanged(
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
procedure TfrmMtoFacturasCompra.tvLineasFacturaCustomDrawCell(
  Sender: TcxCustomGridTableView; ACanvas: TcxCanvas;
  AViewInfo: TcxGridTableDataCellViewInfo; var ADone: Boolean);
begin
  inherited;
  if Assigned(FPivote) then
    FPivote.CustomDrawCellTalla(Sender, ACanvas, AViewInfo, ADone);
end;

// Bloqueo de edicion en celdas talla fuera del conjunto — delegamos en lib.
procedure TfrmMtoFacturasCompra.tvLineasFacturaEditing(
  Sender: TcxCustomGridTableView; AItem: TcxCustomGridTableItem;
  var AAllow: Boolean);
begin
  inherited;
  if Assigned(FPivote) then
    FPivote.EditingCeldaTalla(Sender, AItem, AAllow);
end;

// Apaga TJvEnterAsTab al entrar al grid para que Enter navegue de
// celda a celda (combinado con FocusCellOnTab del grid en el DFM) y lo
// reactiva al salir. Misma logica que en Sesiones.
procedure TfrmMtoFacturasCompra.cxgrdLineasFacturaEnter(Sender: TObject);
var
  bEnCelda: Boolean;
  iIzquierda: Integer;
  iPrimeraFila: Integer;
begin
  // Antes de tocar la rejilla: ir al artículo la desplaza y el clic caería
  // en otra celda.
  bEnCelda := PulsandoCeldaDocumento(tvLineasFactura);
  iIzquierda := tvLineasFactura.Controller.LeftPos;
  iPrimeraFila := tvLineasFactura.Controller.TopRecordIndex;
  inherited;
  DesactivarEnterAsTabTemporal(Sender);
  if not FacturaCerrada then
  begin
    EntrarGridLineasDocumento(
      Self, FColsModoConstruido, False, FModoEntrada,
      AsegurarPrimeraLineaFacturaCompra, ConstruirModoEntrada,
      not bEnCelda);
    // Si se acaba de guardar la cabecera, las tallas se han rehecho y aún no
    // hay filas: MostrarEditor las carga y se vuelve a donde se pulsó.
    if bEnCelda and Assigned(FModoEntrada) and
       not PulsandoCeldaDocumento(tvLineasFactura) then
    begin
      FModoEntrada.MostrarEditor;
      tvLineasFactura.Controller.TopRecordIndex := iPrimeraFila;
      tvLineasFactura.Controller.LeftPos := iIzquierda;
    end;
  end;
end;

procedure TfrmMtoFacturasCompra.cxgrdLineasFacturaExit(Sender: TObject);
var
  Editor: TcxCustomEdit;
begin
  inherited;
  Editor := nil;
  if Assigned(tvLineasFactura.Controller.EditingController) and
     tvLineasFactura.Controller.EditingController.IsEditing then
    Editor := tvLineasFactura.Controller.EditingController.Edit;
  if Editor is TcxCustomDropDownEdit then
    RestaurarEnterAsTabTemporal(Editor)
  else
    RestaurarEnterAsTabTemporal(Sender);
end;

procedure TfrmMtoFacturasCompra.SalirEdicionModoEntrada(
  Sender: TObject);
begin
  RestaurarEnterAsTabTemporal(Sender);
  if not (csDestroying in ComponentState) and HandleAllocated then
    PostMessage(Handle, WM_REVISAR_ENTER_AS_TAB_FACTURA_COMPRA, 0, 0);
end;

procedure TfrmMtoFacturasCompra.WMRevisarEnterAsTabFacturaCompra(
  var Msg: TMessage);
var
  ControlActivo: TWinControl;
begin
  ControlActivo := Screen.ActiveControl;
  if (ControlActivo <> nil) and
     ((ControlActivo = cxgrdLineasFactura) or
      cxgrdLineasFactura.ContainsControl(ControlActivo)) then
    DesactivarEnterAsTabTemporal(ControlActivo);
end;

procedure TfrmMtoFacturasCompra.ActualizarCaptionModoLineas;
begin
  tsLineasFactura.Caption := CaptionModoLineasDocumento(
    SCaptionTabLineasDocCompra, SCaptionTabLineasDocCompraSinConstruir,
    FColsModoConstruido,
    FModoEntradaSel, False);
end;

function TfrmMtoFacturasCompra.CancelarEdicionConEscape: Boolean;
begin
  Result := DescartarAltaTallasDocumento(cxgrdLineasFactura,
    FModoEntrada);
  if not Result then
    Result := inherited CancelarEdicionConEscape;
end;

procedure TfrmMtoFacturasCompra.KeyDown(var Key: Word;
  Shift: TShiftState);
begin
  if (Key = VK_ESCAPE) and (Shift = []) and
     DescartarAltaTallasDocumento(cxgrdLineasFactura, FModoEntrada) then
    Key := 0;
  ProcesarTeclaCambioModoDocumento(
    Key, Shift, (pcFactura.ActivePage = tsLineasFactura) and
    (dmmFacturasCompra <> nil), FModoEntradaSel,
    [mcsAuto, mcsSku, mcsTallasHorPed], tvLineasFactura,
    FModoEntrada, ConstruirModoEntrada,
    dmmFacturasCompra.ValidarDescarteLineaSinArticulo);
  inherited;
end;

procedure TfrmMtoFacturasCompra.ConstruirModoEntrada;
var
  ServiciosArticulos: TServiciosColumnasSku;
  Cfg: TConfigColumnasSku;
  CfgPV: TGridPivoteVentaConfig;
  ds: TDataSet;
  bDegradarASku: Boolean;
  ModoEfectivo: TModoColumnasSku;
begin
  if (dmmFacturasCompra <> nil) and
     not (csDestroying in ComponentState) then
  begin
    ds := dmmFacturasCompra.unqryFacturasCompraLineas;
    if ds.Active then
    begin
  PrepararReconstruccionModoDocumento(tvLineasFactura, ds,
    FModoEntrada, FTallaColumns, FAtribColumns, FColColorPivot);
  if Assigned(FPivote) then
    FPivote.OlvidarColumnas;
  // Solo el DESGLOSE liga columnas a ATTRn: desempaquetar SKU->ATTR
  // (columnas reales _FACCLIN; idempotente por linea). SKU y tallas
  // horizontal derivan del propio SKU: sin posts al navegar.
  if FModoEntradaSel = mcsAuto then
    dmmFacturasCompra.DesempaquetarAtributosLineas;
  ServiciosArticulos := CrearServiciosColumnasSkuUniDAC(
    dmmFacturasCompra.unqryTablaG.Connection);
  if CampoEmisorCompra(dmmFacturasCompra.unqryTablaG) <>
     'CODIGO_CLI_FACC' then
    ServiciosArticulos := CrearServiciosColumnasSkuUniDAC(
      dmmFacturasCompra.unqryTablaG.Connection,
      function: string
      begin
        Result := ValorTextoDataSetCompra(
          dmmFacturasCompra.unqryTablaG,
          'CODIGO_PRV_FACC');
      end);
  Cfg := CrearConfigColumnasSkuDocumento(
    ServiciosArticulos,
    ContextoSesion, tvLineasFactura, ds, FModoEntradaSel,
    Trim(dmmFacturasCompra.unqryTablaG.
      FieldByName('CODIGO_ALM_FACC').AsString), 'FACCLIN');
  Cfg.RegistroLog := RegistroLog;
  Cfg.BusquedaVisual := BusquedaVisual;
  Cfg.DistribuidorTallasVisual := DistribuidorTallasVisual;
  Cfg.ValidadorArticulos := FValidadorArticulos;
  Cfg.LookupAtributos := FLookupAtributos;
  Cfg.UsarCombosAtributos := True;
  Cfg.BuscarSoloPadresEnDesglose := True;
  if FModoEntradaSel = mcsTallasHorPed then
  begin
    CfgPV := CrearConfigPivoteBandasDocumentoCompra(
      dmmFacturasCompra.unqryTablaG.Connection,
      IdentidadSesion.Usuario, dsTablaG,
      dmmFacturasCompra.dsFacturasCompraLineas,
      'FACC', 'FACCLIN',
      'PRECIO_COMPRA_SIVA_ARTICULO_FACCLIN',
      CANT_TALLAS_MAX);
    CfgPV.UnidadesMedida := UnidadesMedida;
    CfgPV.CampoLote := 'LOTE_FACCLIN';
    CfgPV.CampoCaducidad := 'FECHA_CADUCIDAD_FACCLIN';
    CfgPV.TabAPrimeraTalla := True;
    // Factura de compra: UNA sola cantidad por linea -> banda unica.
    CfgPV.BandaUnica := True;
    // La columna Total del host pasa a UNIDADES del grupo en pivote.
    CfgPV.FieldTotalUdsGrupo := 'TOTAL_FACCLIN';
    CfgPV.Repositorios :=
      CrearRepositorioPivoteVenta(
        CfgPV.Conexion, CfgPV.Usuario, BusquedaVisual);
    CfgPV.OnPuedeResolverEntrada :=
      PuedeIntroducirArticuloFacturaCompra;
    CfgPV.OnElegirArticulo := BuscarArticuloFacturaCompra;
    CfgPV.OnCrearLineaSku := PivoteVentaCrearLineaSku;
    CfgPV.ValidarBorradoLinea := dmmFacturasCompra.ValidarBorradoLinea;
    CfgPV.AnadirLineaNoAcumula := True;
    CfgPV.AgruparSinPrecio := True;
    CfgPV.OnBandaCambiada := PivoteVentaBandaCambiada;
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
    [mcsTallasHorPed], 'FacturasCompra');
  if bDegradarASku then
  begin
    // Reconstruccion completa en SKU: el teardown de la reentrada
    // limpia lo que el pivote dejara a medias. Maximo una reentrada.
    FModoEntradaSel := mcsSku;
    ConstruirModoEntrada;
  end
  else
  begin
    CrearColumnasHostFacturaCompra;
    ActualizarBotonEstadoFactura;
    ActualizarVisibilidadModeloProveedor;
    // Rotulo por modo EFECTIVO (Auto puede degradar a SKU si faltan
    // las columnas ATTR en la BBDD) y, en desglose, mostrar Color y
    // Talla con nombres globales desde el principio (patron albaranes
    // de compra).
    ModoEfectivo := DetectarModoColumnasSku(Cfg);
    dmmFacturasCompra.EntradaPorTallas :=
      ModoEfectivo = mcsTallasHorPed;
    tsLineasFactura.Caption := CaptionModoLineasDocumento(
      SCaptionTabLineasDocCompra, SCaptionTabLineasDocCompraSinConstruir,
      True, ModoEfectivo, False);
    if not (ModoEfectivo in [mcsSku, mcsTallasHorPed]) then
      MostrarColumnasAtributoGlobalesFacc;
    ReservarTitulosDesglose(tvLineasFactura, ScaleValue(24));
    RestaurarColumnasDinamicas(tvLineasFactura, Cfg.Campos.AttrValor[1]);
  end;
    end;
  end;
end;

procedure TfrmMtoFacturasCompra.MostrarColumnasAtributoGlobalesFacc;
begin
  RotularDesgloseDocumento(tvLineasFactura, 'CODIGO_ART_FACCLIN',
    FLookupAtributos,
    CrearColumnasDocumentoLecturas(
      dmmFacturasCompra.unqryTablaG.Connection));
end;

procedure TfrmMtoFacturasCompra.ActualizarVisibilidadModeloProveedor;
begin
  if Assigned(tvLineasFactura) and Assigned(dsTablaG) and
     Assigned(tvLineasFactura.GetColumnByFieldName('REF_PRV_FACCLIN')) then
    AplicarVisibilidadModeloProveedor(tvLineasFactura, 'REF_PRV_FACCLIN',
      EmpresaTrufaEnDocumento(ConexionPrincipal, dsTablaG.DataSet,
        'CODIGO_EMP_FACC'));
end;

procedure TfrmMtoFacturasCompra.CrearColumnasHostFacturaCompra;
var
  Columnas: TColumnasHostDocumentoCompra;
begin
  Columnas := CrearColumnasHostDocumentoCompra(
    tvLineasFactura, FModoEntradaSel, 'FACCLIN');
  ConvertirColumnaAlmacenEnLista(Columnas.ColAlmacen,
    dmmFacturasCompra.dsAlmacenesFacc);
  VincularCantidadesHostDocumentoCompra(Columnas, FTallaColumns,
    UnidadesMedida);
  Columnas.ColPrecioCompra.PropertiesClass :=
    TcxCurrencyEditProperties;
  TcxCurrencyEditProperties(
    Columnas.ColPrecioCompra.Properties).DisplayFormat :=
    '#,##0.00 €';
  if Assigned(ParametrosApp) then
    CrearColumnasLoteDocumento(tvLineasFactura, 'FACCLIN',
      ActivacionVisualReposicion(ConexionPrincipal, ParametrosApp), nil,
      sllEntrada);
end;

procedure TfrmMtoFacturasCompra.ConfigurarTrazabilidadCompra;
var
  oConexion: TUniConnection;
  rConfig: TConfiguracionLotesLineas;
  rDocumento: TDocumentoTrazabilidad;
begin
  rDocumento := Default(TDocumentoTrazabilidad);
  if Assigned(ParametrosApp) then
    rDocumento.Activacion := TActivacionTrazabilidad.Leer(ParametrosApp);
  if Assigned(ParametrosApp) then
  begin
    // La conexión del módulo de datos: la de su transacción.
    oConexion := dmmFacturasCompra.unqryTablaG.Connection as TUniConnection;
    rDocumento.Lectura :=
      CrearLecturaTrazabilidadArticuloUniDAC(oConexion);
    rDocumento.Repositorio := CrearRepositorioLotesUniDAC(oConexion);
    rDocumento.Selector := CrearSelectorLotesVisual(Self,
      rDocumento.Repositorio);
    rDocumento.Sentido := sllEntrada;
    rDocumento.Sufijo := 'FACCLIN';
    rDocumento.Tabla := 'fza_facturas_compra_lineas';
    rDocumento.CampoSerie := 'SERIE_FACC_FACCLIN';
    rDocumento.CampoNumero := 'NUMERO_FACC_FACCLIN';
    rDocumento.ExigirSerieEnVenta := True;
    rDocumento.DiasAvisoGeneral := ParametrosApp.GetInt(
      PARAMETRO_CADUCIDAD_DIAS_AVISO, CADUCIDAD_DIAS_AVISO_DEFECTO);
    rDocumento.Documento :=
      function: TDocumentoLineaLote
      begin
        Result := dmmFacturasCompra.DocumentoLotes;
      end;
    rDocumento.Lineas :=
      function: TDataSet
      begin
        Result := dmmFacturasCompra.unqryFacturasCompraLineas;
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
    // F-LOTEC-013: la rejilla de la factura descarta en diferido las
    // líneas en blanco, así que las series de más no entran por el lector
    // sino copiando la línea grabada.
    rConfig := ConfiguracionLotesLineasDocumento(rDocumento);
    rConfig.CopiarLineasPendientes := True;
    dmmFacturasCompra.ConfigurarLotesLineas(rConfig);
    if Assigned(FLectorDocumento) then
      FLectorDocumento.ConfigurarTrazabilidad(
        TrazabilidadLectorDocumento(rDocumento));
  end;
end;

// Lector de codigo de barras a nivel de formulario: al leer, activa la
// pestana de lineas, enfoca la rejilla (su OnEnter persiste la cabecera,
// abre las lineas y construye el modo) y da de alta la linea dejando otra
// en blanco con el editor abierto, como en caja.
procedure TfrmMtoFacturasCompra.ConfigurarLectorDocumento;
begin
  FLectorDocumento := CrearLectorDocumentoGrid(
    Self, pcFactura, tsLineasFactura, cxgrdLineasFactura,
    function: Boolean
    begin
      Result := (pcPantalla.ActivePage = tsFicha) and
        Assigned(dmmFacturasCompra) and
        CabeceraDocumentoDisponible(dmmFacturasCompra.unqryTablaG);
    end,
    function: TDataSet
    begin
      Result := dmmFacturasCompra.unqryFacturasCompraLineas;
    end,
    ['CODIGO_ART_FACCLIN', 'CODIGO_UNIDAD_FACCLIN'],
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

procedure TfrmMtoFacturasCompra.ModoEntradaResuelto(const ACodArt, ASku,
  ADescripcion: string; ACompleto: Boolean);
begin
  // El flujo clasico de la factura de compra (precio de compra del
  // proveedor, IVA, modelo proveedor...) se reaprovecha tal cual:
  // AplicarArticuloFacturaCompra acepta articulo o SKU.
  if ACompleto and (ASku <> '') then
    AplicarArticuloFacturaCompra(ASku);
end;

procedure TfrmMtoFacturasCompra.PivoteVentaCrearLineaSku(
  const ACodigoSku: string);
begin
  AplicarArticuloFacturaCompra(ACodigoSku);
end;

procedure TfrmMtoFacturasCompra.PivoteVentaBandaCambiada(
  ABanda: TBandaPivoteVenta);
begin
  ActualizarCaptionModoLineas;
end;

procedure TfrmMtoFacturasCompra.TallaEditValueChangedHook(Sender: TObject);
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

procedure TfrmMtoFacturasCompra.TallaValidateHook(Sender: TObject;
  var DisplayValue: Variant; var ErrorText: TCaption; var Error: Boolean);
begin
  if (not Error) and Assigned(FPivote) and FPivote.Activo and
     (not FPivote.Expandido) then
    FPivote.PersistirCantidadEditValueChanged(Sender, DisplayValue);
end;

procedure TfrmMtoFacturasCompra.AsegurarCabeceraPersistidaParaLineas;
begin
  if not Assigned(dmmFacturasCompra) then
    raise Exception.Create(SErrorFacturaCompraNoInicializada)
  else
    AsegurarCabeceraPersistidaCompra(
      dmmFacturasCompra.unqryTablaG,
      dmmFacturasCompra.unqryFacturasCompraLineas,
      ConfiguracionTallasDocumento,
      nil);
end;

procedure TfrmMtoFacturasCompra.AsegurarPrimeraLineaFacturaCompra;
var
  dsCab: TDataSet;
  dsLin: TDataSet;
  sNumero: string;
  sSerie: string;
begin
  if Assigned(dmmFacturasCompra) then
  begin
    dsCab := dmmFacturasCompra.unqryTablaG;
    dsLin := dmmFacturasCompra.unqryFacturasCompraLineas;
    if (dsCab <> nil) and (dsLin <> nil) and dsCab.Active and
       (not dsCab.IsEmpty or (dsCab.State in dsEditModes)) then
    begin
      AsegurarCabeceraPersistidaParaLineas;
      sNumero := Trim(dsCab.FieldByName('NUMERO_FACC').AsString);
      sSerie := Trim(dsCab.FieldByName('SERIE_FACC').AsString);
      if (sNumero <> '') and (sNumero <> '0') and (sSerie <> '') then
      begin
        if not dsLin.Active then
          dsLin.Open;
        if dsLin.IsEmpty and not (dsLin.State in dsEditModes) then
          dsLin.Append;
      end;
    end;
  end;
end;

function TfrmMtoFacturasCompra.PuedeActivarTallasHorizontal(
  var AMensaje: string): Boolean;
begin
  AMensaje := '';
  Result := True;
  if Assigned(dmmFacturasCompra) and Assigned(FPivote) then
    Result := PuedeActivarTallasHorizontalCompra(
      dmmFacturasCompra.unqryTablaG,
      dmmFacturasCompra.unqryFacturasCompraLineas,
      CrearValidacionDocumentoLecturas(
        dmmFacturasCompra.unqryTablaG.Connection),
      ConfiguracionTallasDocumento,
      AsegurarCabeceraPersistidaParaLineas,
      FPivote.ValidarPivotePosible, AMensaje);
end;

procedure TfrmMtoFacturasCompra.AplicarArticuloFacturaCompra(
  const ACodigoArt: string);
var
  oEntrada: TEntradaAplicacionArticuloCompra;
  oResultado: TResultadoAplicacionArticuloCompra;
  bPivoteActivo: Boolean;
begin
  if (Trim(ACodigoArt) <> '') and Assigned(dmmFacturasCompra) and
     (FAplicacionArticuloCompra <> nil) and
     PuedeIntroducirArticuloFacturaCompra then
  begin
    AsegurarCabeceraPersistidaParaLineas;
    bPivoteActivo := Assigned(FPivote) and FPivote.Activo;
    oEntrada := RecogerEntradaArticuloCompra(
      ACodigoArt,
      dmmFacturasCompra.unqryTablaG,
      tdacFactura,
      bPivoteActivo);
    oResultado := FAplicacionArticuloCompra.Ejecutar(
      oEntrada,
      tdacFactura);
    PresentarArticuloFacturaCompra(oResultado);
  end;
end;

procedure TfrmMtoFacturasCompra.EnfocarSkuFacturaCompra(
  AAbrirBusqueda: Boolean);
var
  oColumnaSku: TcxGridDBColumn;
begin
  oColumnaSku := tvLineasFactura.GetColumnByFieldName(
    'CODIGO_UNIDAD_FACCLIN');
  if oColumnaSku <> nil then
  begin
    oColumnaSku.Visible := True;
    TThread.ForceQueue(nil,
      procedure
      begin
        tvLineasFactura.Controller.FocusedColumn := oColumnaSku;
        tvLineasFactura.Controller.EditingController.ShowEdit;
        if AAbrirBusqueda then
          colLineaFaccCODIGO_UNIDADPropertiesButtonClick(nil, 0);
      end);
  end;
end;

procedure TfrmMtoFacturasCompra.PresentarArticuloFacturaCompra(
  const AResultado: TResultadoAplicacionArticuloCompra);
var
  oLineas: TDataSet;
begin
  if AResultado.Mensaje <> '' then
    MessageDlg_fza(AResultado.Mensaje, mtWarning, [mbOk], 0);
  if AResultado.Aplicado then
  begin
    if AResultado.RequiereSku and
       ((FPivote = nil) or (not FPivote.Activo)) then
      EnfocarSkuFacturaCompra(True);
    RefrescarVisibilidadTallas;
    if FMostrarAtributos then
      CargarCaptionsAtributosLineaActiva;
    if Assigned(FPivote) and FPivote.Activo then
    begin
      oLineas := dmmFacturasCompra.unqryFacturasCompraLineas;
      if oLineas.State in dsEditModes then
        oLineas.Post;
    end;
  end;
end;

procedure TfrmMtoFacturasCompra.colLineaFaccCODIGO_ARTPropertiesButtonClick(
  Sender: TObject; AButtonIndex: Integer);
var
  sCodigo: string;
begin
  inherited;
  sCodigo := BuscarArticuloFacturaCompra;
  if sCodigo <> '' then
    AplicarArticuloFacturaCompra(sCodigo);
end;

procedure TfrmMtoFacturasCompra.colLineaFaccCODIGO_ARTPropertiesValidate(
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
      AplicarArticuloFacturaCompra(sCodigo);
      if Assigned(dmmFacturasCompra) and
         dmmFacturasCompra.unqryFacturasCompraLineas.Active and
         (dmmFacturasCompra.unqryFacturasCompraLineas.
            FindField('CODIGO_ART_FACCLIN') <> nil) then
        DisplayValue := dmmFacturasCompra.unqryFacturasCompraLineas.
                          FieldByName('CODIGO_ART_FACCLIN').AsString;
    end;
  end;
end;

procedure TfrmMtoFacturasCompra.colLineaFaccCODIGO_UNIDADPropertiesButtonClick(
  Sender: TObject; AButtonIndex: Integer);
var
  sArt: string;
  sSku: string;
begin
  sArt := ArticuloLineaActivaFacturaCompra;
  sSku := BuscarSkuFacturaCompra(sArt);
  if sSku <> '' then
    AplicarArticuloFacturaCompra(sSku);
end;

procedure TfrmMtoFacturasCompra.colLinFaccColorPivotButtonClick(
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
    sArt := ArticuloLineaActivaFacturaCompra;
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

procedure TfrmMtoFacturasCompra.actArticulosExecute(Sender: TObject);
begin
  inherited;
  ShowMtoCodigoDataSet(Self.Owner, 'Articulos',
    tvLineasFactura.DataController.DataSet,
    'CODIGO_ART_FACCLIN');
end;

procedure TfrmMtoFacturasCompra.actIrProveedorExecute(Sender: TObject);
begin
  if Assigned(dmmFacturasCompra) and
     (CampoEmisorCompra(dmmFacturasCompra.unqryTablaG) =
       'CODIGO_CLI_FACC') then
    ShowMtoCodigoDataSet(Self.Owner, 'Clientes',
      dmmFacturasCompra.unqryTablaG, 'CODIGO_CLI_FACC')
  else if Assigned(dmmFacturasCompra) then
    ShowMtoCodigoDataSet(Self.Owner, 'Proveedores',
      dmmFacturasCompra.unqryTablaG, 'CODIGO_PRV_FACC')
  else
    ShowMto(Self.Owner, 'Proveedores');
end;

procedure TfrmMtoFacturasCompra.cbbCODIGO_PRV_FACCPropertiesEditValueChanged(
  Sender: TObject);
var
  e: TcxCustomEdit;
  sCodigo: string;
begin
  inherited;
  // Al cargar/cambiar el proveedor, precarga su forma de pago en la cabecera.
  if (not FActualizandoEmisor and
      Assigned(dmmFacturasCompra) and Assigned(dsTablaG.DataSet) and
      ((dsTablaG.DataSet.State = dsInsert) or
       (dsTablaG.DataSet.State = dsEdit))) then
  begin
    e := Sender as TcxCustomEdit;
    sCodigo := VarToStr(e.EditingValue);
    dmmFacturasCompra.CargarFormaPagoProveedor(sCodigo);
  end;
  ActualizarLabelProveedor;
end;

// Boton "..." del combo de proveedor: busqueda modal por nombre/razon
// social, acceso alternativo a la busqueda incremental por codigo del
// propio combo.
procedure TfrmMtoFacturasCompra.cbbCODIGO_PRV_FACCPropertiesButtonClick(
  Sender: TObject; AButtonIndex: Integer);
var
  sCodigo : string;
  ds      : TDataSet;
begin
  inherited;
  if (AButtonIndex >= 0) and
     (AButtonIndex < cbbCODIGO_PRV_FACC.Properties.Buttons.Count) and
     (cbbCODIGO_PRV_FACC.Properties.Buttons[
        AButtonIndex].Kind = bkEllipsis) then
  begin
    if Assigned(dmmFacturasCompra) then
    begin
      ds := dmmFacturasCompra.unqryTablaG;
      if ds.IsEmpty then
        MessageDlg_fza(SErrorFacturaCompraElegirProveedorNoSeleccionada,
                   mtInformation, [mbOk], 0)
      else if BuscarProveedorFacturaCompra(sCodigo) then
      begin
        if not (ds.State in [dsInsert, dsEdit]) then
          ds.Edit;
        ds.FieldByName(CampoEmisorCompra(ds)).AsString := sCodigo;
        dmmFacturasCompra.CargarFormaPagoProveedor(sCodigo);
        ActualizarLabelProveedor;
      end;
    end;
  end;
end;

function TfrmMtoFacturasCompra.BuscarProveedorFacturaCompra(
  out ACodigo: string): Boolean;
var
  oConsulta: IConsultaComprasPantalla;
  oDatos: TDataSet;
  sTitulo: string;
begin
  ACodigo := '';
  if EsPantallaCompraDirecta then
    oDatos := dmmFacturasCompra.DatosBusquedaProveedoresDirectos
  else
  begin
    oConsulta := FBusquedaProveedores.ConsultarProveedores;
    oDatos := oConsulta.DataSet;
  end;
  sTitulo := STituloBuscarProveedoresFacturaCompra;
  if CampoEmisorCompra(dmmFacturasCompra.unqryTablaG) =
     'CODIGO_CLI_FACC' then
    sTitulo := STituloBuscarAgricultores;
  Result := BusquedaVisual.EjecutarBusquedaDataSet(
    sTitulo, oDatos,
    'frmMtoFaccProvSearch', Self);
  if Result then
    ACodigo := oDatos.FieldByName('CODIGO_PRV_PRV').AsString;
end;

procedure TfrmMtoFacturasCompra.cbbCODIGO_PRV_FACCKeyUp(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  inherited;
  if (Key = VK_RETURN) and (ssCtrl in Shift) then
  begin
    Key := 0;
    cbbCODIGO_PRV_FACCPropertiesButtonClick(Sender, 1);
  end;
end;

procedure TfrmMtoFacturasCompra.tsEfectosShow(Sender: TObject);
begin
  ActualizarBotonGenerarEfectos;
end;

procedure TfrmMtoFacturasCompra.ActualizarBotonGenerarEfectos;
begin
  if Assigned(btnGenerarEfectos) then
    btnGenerarEfectos.Enabled := not FGenerandoEfectos and
      Assigned(dmmFacturasCompra) and FacturaCerrada and
      dmmFacturasCompra.FacturaActualSinEfectos;
end;

procedure TfrmMtoFacturasCompra.btnGenerarEfectosClick(Sender: TObject);
begin
  inherited;
  if btnGenerarEfectos.Enabled and Assigned(dmmFacturasCompra) and
     FacturaCerrada then
  begin
    if not dmmFacturasCompra.FacturaActualSinEfectos then
    begin
      btnGenerarEfectos.Enabled := False;
      ShowMessage_fza(SAvisoEfectosPagoNoGenerados);
    end
    else
    begin
      FGenerandoEfectos := True;
      btnGenerarEfectos.Enabled := False;
      try
        GenerarEfectosFacturaCompraVcl(
          Self,
          dsTablaG.DataSet,
          FRepositorioSeleccionBanco,
          function: Boolean
          begin
            Result := dmmFacturasCompra.TieneTipoEfectoPagoActivo;
          end,
          function(const ACodigoProveedor: string): string
          begin
            Result := dmmFacturasCompra.GetBancoDefectoProveedor(
              ACodigoProveedor);
          end,
          function(
            const ACodigoBancoEmpresa, AIban: string): Integer
          begin
            Result := dmmFacturasCompra.GenerarEfectos(
              ACodigoBancoEmpresa,
              AIban);
          end);
      finally
        FGenerandoEfectos := False;
        ActualizarBotonGenerarEfectos;
      end;
    end;
  end;
end;

function TfrmMtoFacturasCompra.FacturaCerrada: Boolean;
begin
  Result := Assigned(dsTablaG.DataSet) and dsTablaG.DataSet.Active and
    not dsTablaG.DataSet.IsEmpty and SameText(Trim(
      dsTablaG.DataSet.FieldByName('ESTADO_FACC').AsString), 'CERRADA');
end;

// Un solo botón: «Cerrar borrador» en las abiertas, «Reabrir» en las
// cerradas (FZ-ISSUE-733).
procedure TfrmMtoFacturasCompra.ActualizarFacturaRectificada;
var
  HayOrigen: Boolean;
begin
  HayOrigen := SameText(CodigoMtoDataSet(dsTablaG.DataSet, 'TIPO_FACC'),
    'RECTIFICATIVA') and (ClaveMtoDataSet(dsTablaG.DataSet,
    'SERIE_FACC_RECTIFICADA_FACC', 'NUMERO_FACC_RECTIFICADA_FACC') <> '');
  lblOrigenStock.Visible := not HayOrigen and Assigned(dmmFacturasCompra)
    and not EsPantallaCompraDirecta;
  if lblOrigenStock.Visible then
  begin
    lblOrigenStock.Caption := dmmFacturasCompra.NotaStockFactura;
    lblOrigenStock.Hint := lblOrigenStock.Caption;
  end;
  lblFacturaRectificada.Visible := HayOrigen;
  txtSerieFacturaRectificada.Visible := HayOrigen;
  txtNumeroFacturaRectificada.Visible := HayOrigen;
  btnIrFacturaRectificada.Visible := HayOrigen;
end;

procedure TfrmMtoFacturasCompra.btnIrFacturaRectificadaClick(Sender: TObject);
begin
  ShowMtoDocumentoDataSet(Self.Owner, 'FacturasCompra', dsTablaG.DataSet,
    'SERIE_FACC_RECTIFICADA_FACC', 'NUMERO_FACC_RECTIFICADA_FACC', '');
end;

procedure TfrmMtoFacturasCompra.ActualizarBotonEstadoFactura;
var
  Editable: Boolean;
begin
  Editable := not FacturaCerrada;
  tvLineasFactura.OptionsData.Editing := Editable;
  tvLineasFactura.OptionsData.Inserting := Editable;
  tvLineasFactura.OptionsData.Appending := Editable;
  tvLineasFactura.OptionsData.Deleting := Editable;
  btnAnadirLinea.Enabled := Editable;
  btnBorrarLinea.Enabled := Editable;
  if Assigned(btnCerrarBorrador) then
  begin
    btnCerrarBorrador.Caption := IfThen(FacturaCerrada,
      SCaptionReabrirFacturaCompra, SCaptionCerrarFacturaCompra);
    btnCerrarBorrador.Enabled := Assigned(dsTablaG.DataSet) and
      dsTablaG.DataSet.Active and not dsTablaG.DataSet.IsEmpty and
      (dsTablaG.DataSet.State <> dsInsert);
  end;
end;

// El recibo REAGP no es una factura (FZ-ISSUE-750).
function TfrmMtoFacturasCompra.PreguntaCambioEstadoFactura(
  ACerrar: Boolean): string;
var
  bRecibo: Boolean;
  Aviso: string;
begin
  bRecibo := SameText(Trim(dsTablaG.DataSet.FieldByName(
    'MODALIDAD_FACC').AsString), 'REAGP');
  if ACerrar and bRecibo then
    Result := SPreguntaCerrarReciboCompra
  else if ACerrar then
    Result := SPreguntaCerrarFacturaCompra
  else if bRecibo then
    Result := SPreguntaReabrirReciboCompra
  else
    Result := SPreguntaReabrirFacturaCompra;
  if ACerrar and dmmFacturasCompra.FacturaActualSinEfectos then
  begin
    Aviso := SAvisoCerrarCompraSinEfectos;
    if EsPantallaCompraDirecta then
      Aviso := Format(SAvisoCerrarCompraSinRecibos,
        [StripHotkey(btnGenerarEfectos.Caption), StripHotkey(tsEfectos.Caption)]);
    if not dmmFacturasCompra.TieneTipoEfectoPagoActivo then
      Aviso := Format(SAvisoFormaSinTipoCompra, [cbbFORMA_PAGO_FACC.Text]) +
        sLineBreak + Aviso;
    Result := Aviso + sLineBreak + sLineBreak + Result;
  end;
end;

procedure TfrmMtoFacturasCompra.btnCerrarBorradorClick(Sender: TObject);
var
  bCerrar: Boolean;
begin
  inherited;
  if Assigned(dmmFacturasCompra) and btnCerrarBorrador.Enabled then
  begin
    if dsTablaG.DataSet.State in dsEditModes then
      dsTablaG.DataSet.Post;
    bCerrar := not FacturaCerrada;
    // Al cerrar se vuelve a avisar: es la última ocasión de corregirlo.
    // Si la ficha ya tiene el NIF no falta: se toma al cerrar
    // (FZ-ISSUE-2578).
    if bCerrar and not dmmFacturasCompra.PuedeCompletarNifProveedor then
    begin
      FFacturaAvisadaSinNif := '';
      AvisarSinNifProveedor;
    end;
    if MessageDlg_fza(PreguntaCambioEstadoFactura(bCerrar), mtConfirmation,
         [mbYes, mbNo], 0, mbNo) = mrYes then
      try
        // Antes de cambiar la cabecera, validar también el alta que
        // sigue en edición. Una línea vacía de espera se descarta.
        if bCerrar then
          ConfirmarLineaDocumento(tvLineasFactura,
            dmmFacturasCompra.ValidarDescarteLineaSinArticulo);
        dmmFacturasCompra.CambiarEstadoFactura(bCerrar);
      except
        on E: EValidacionBBDD do
          ShowMessage_fza(E.Message);
      end;
    ActualizarBotonEstadoFactura;
  end;
end;

procedure TfrmMtoFacturasCompra.btnEditarVencimientoClick(Sender: TObject);
begin
  if Assigned(dmmFacturasCompra) and PuedeAccionMto(apmModificar) then
    EditarVencimientoEfectoCompraVcl(dmmFacturasCompra.unqryEfectos,
      procedure(const ACambio: TReprogramacionEfectoCompra)
      begin
        ReprogramarEfectoCompra(
          dmmFacturasCompra.unqryTablaG.Connection,
          IdentidadSesion.Usuario, ACambio);
        dmmFacturasCompra.unqryEfectos.Close;
        dmmFacturasCompra.unqryEfectos.Open;
        dmmFacturasCompra.unqryEfectos.Locate(
          'NUMERO_EFEC', ACambio.Clave.NumeroEfec, []);
      end);
end;

procedure TfrmMtoFacturasCompra.btnRegistrarPagoClick(Sender: TObject);
var
  Efectos: TDataSet;
begin
  inherited;
  Efectos := nil;
  if Assigned(dmmFacturasCompra) then
    Efectos := dmmFacturasCompra.unqryEfectos;
  RegistrarPagoFacturaCompraVcl(
    Efectos,
    function(
      ANumeroEfecto: Integer;
      AFecha: TDateTime;
      AImporte: Double;
      const ATipo, AReferencia: string): Integer
    begin
      Result := dmmFacturasCompra.RegistrarPagoEfecto(
        ANumeroEfecto,
        AFecha,
        AImporte,
        ATipo,
        AReferencia);
    end,
    SInfoEfectoConciliado,
    SErrorConciliarEfecto);
  ActualizarBotonGenerarEfectos;
end;

procedure TfrmMtoFacturasCompra.btnAnadirLineaClick(Sender: TObject);
begin
  inherited;
  // Graba antes la línea en edición (con lo tecleado en la celda): si no,
  // la nueva heredaba lo que se tecleaba y la anterior se grababa con otro
  // artículo y precio 0 (FZ-ISSUE-743).
  ConfirmarLineaDocumento(tvLineasFactura,
    dmmFacturasCompra.ValidarDescarteLineaSinArticulo);
  AsegurarCabeceraPersistidaParaLineas;
  // FZ-ISSUE-422: el foco debe acabar en la celda Articulo. ShowEdit no
  // quita el foco al boton: hay que activar la pestaña y enfocar antes
  // la rejilla (su OnEnter abre las lineas y construye el modo).
  pcFactura.ActivePage := tsLineasFactura;
  if cxgrdLineasFactura.CanFocus then
    cxgrdLineasFactura.SetFocus;
  AnadirLineaDocumento(dmmFacturasCompra.unqryFacturasCompraLineas,
    FModoEntrada);
end;

procedure TfrmMtoFacturasCompra.btnBorrarLineaClick(Sender: TObject);
begin
  inherited;
  if Assigned(dmmFacturasCompra) and not FacturaCerrada then
    BorrarLineaDocumento(dmmFacturasCompra.unqryFacturasCompraLineas,
      FModoEntrada, SPreguntaEliminarLineaFacturaCompra, btnAnadirLineaClick);
end;

initialization
  RegistrarPantalla(TfrmMtoFacturasCompra);
  ForceReferenceToClass(TfrmMtoFacturasCompra);
end.
