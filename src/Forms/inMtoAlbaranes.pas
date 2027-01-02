{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoAlbaranes                                                }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Mantenimiento de albaranes de venta.                                      }
{    Cabecera, lineas y datos fiscales sobre fza_albaranes.                    }
{******************************************************************************}
unit inMtoAlbaranes;

interface

uses
  inLibRegistroPantallas, inLibPivoteVentaCalculo, inLibPermisosIntf,
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, inMtoDocumento, dxSkinsCore, dxSkinBlue,
  cxClasses, cxPropertiesStore, cxGraphics, cxControls, cxLookAndFeels,
  cxLookAndFeelPainters, cxContainer, cxEdit, dxSkinsForm, cxLabel, cxTextEdit,
  cxScrollBox,
  cxDBEdit, cxStyles, cxCustomData, cxFilter, cxData, cxDataStorage, DB,
  cxDBData,
  cxGridLevel, cxGridCustomView, cxGridCustomTableView, cxGridTableView,
  cxGridDBTableView, cxGrid, cxPC, ExtCtrls, cxButtons, cxMaskEdit,
  cxDropDownEdit, cxCalendar, cxLookupEdit, cxDBLookupEdit, cxDBLookupComboBox,
  cxSpinEdit, cxCurrencyEdit, cxNavigator,
  dxDateRanges, dxScrollbarAnnotations, Vcl.Menus, cxBlobEdit, dxShellDialogs,
  JvComponentBase, JvEnterTab, cxLocalization, Vcl.StdCtrls, cxRadioGroup, cxSplitter,
  cxDBNavigator, Vcl.Buttons, System.UITypes, cxMemo, cxCheckBox, cxGroupBox,
  cxDBLabel, cxButtonEdit, System.Generics.Collections,
  cxGridBandedTableView, cxGridDBBandedTableView, UniDataAlbaranes,
  System.Actions, Vcl.ActnList,
  inLibColumnasSkuIntf, inLibGridPivoteVenta, inLibLectorDocumento,
  inLibDocumento, inLibDocumentoIntf, inLibOpcionesDocumentoIntf,
  inLibEntradaAlbaranVentaPersistenciaIntf,
  inLibVentasPantallaIntf,
  inLibAlbaranesVentaPresentacionArticulo;

const
  WM_REVISAR_ENTER_AS_TAB_ALBARAN = WM_APP + 250;

type
  TfrmMtoAlbaranes = class(TfrmMtoDocumento)
    lblVentaDtoComercial: TcxLabel;
    spnVentaPORCENTAJE_DTO_COMERCIAL_ALB: TcxDBSpinEdit;
    curVentaTOTAL_DTO_COMERCIAL_ALB: TcxDBCurrencyEdit;
    lblVentaDtoFinanciero: TcxLabel;
    spnVentaPORCENTAJE_DTO_FINANCIERO_ALB: TcxDBSpinEdit;
    curVentaTOTAL_DTO_FINANCIERO_ALB: TcxDBCurrencyEdit;
    pnlTopFicha: TPanel;
    splSplitterFicha: TcxSplitter;
    pcCab: TcxPageControl;
    tsCabecera: TcxTabSheet;
    tsEmpresa: TcxTabSheet;
    tsDatosCliente: TcxTabSheet;
    tsEnvio: TcxTabSheet;
    pnlBotonesAcciones: TPanel;
    pnlBodyFicha: TPanel;
    pcAlbaran: TcxPageControl;
    tsLineasAlbaran: TcxTabSheet;
    tsFacturas: TcxTabSheet;
    tsMovimientos: TcxTabSheet;
    tsObservaciones: TcxTabSheet;
    pnlBottomTotales: TPanel;
    cxgrdLineasAlbaran: TcxGrid;
    tvLineasAlbaran: TcxGridDBTableView;
    cxgrdlvlLineasAlbaran: TcxGridLevel;
    cxGrdFacturas: TcxGrid;
    tvFacturas: TcxGridDBTableView;
    cxGrdFacturasLevel: TcxGridLevel;
    cxGrdMovimientos: TcxGrid;
    tvMovimientos: TcxGridDBTableView;
    cxGrdMovimientosLevel: TcxGridLevel;

    // Cabecera
    lblNroAlbaran: TcxLabel;
    txtNUMERO_ALB: TcxDBTextEdit;
    lblSerieAlbaran: TcxLabel;
    cbbSERIE_ALB: TcxDBComboBox;
    lblFechaAlbaran: TcxLabel;
    dteINSTANTEMOVIMIENTO_ALB: TcxDBDateEdit;
    lblEstadoAlbaran: TcxLabel;
    txtESTADO_ALB: TcxDBTextEdit;
    lblPedidoOrigen: TcxLabel;
    txtNUMERO_PED_ALB: TcxDBTextEdit;
    txtSERIE_PED_ALB: TcxDBTextEdit;
    lblFacturaDestino: TcxLabel;
    txtNUMERO_FAC_ALB: TcxDBTextEdit;
    txtSERIE_FAC_ALB: TcxDBTextEdit;
    lblCodigoEmpresa: TcxLabel;
    btnCODIGO_EMP_ALB: TcxDBLookupComboBox;
    lblCodigoAlmacen: TcxLabel;
    cbbCODIGO_ALM_ALB: TcxDBLookupComboBox;
    lblCodigoCliente: TcxLabel;
    btnCODIGO_CLI_ALB: TcxDBButtonEdit;
    cxdblblRAZON_SOCIAL_CLIENTE_ALB: TcxDBLabel;
    lblTarifaAlbaran: TcxLabel;
    cbbTarifaAlbaran: TcxDBLookupComboBox;
    chkTarifaImpuestosIncluidosAlbaran: TcxDBCheckBox;

    // Empresa
    grpEmpresa: TcxGroupBox;
    lblNIFEmp: TcxLabel;
    txtNIF_EMPRESA_ALB: TcxDBTextEdit;
    lblMovEmp: TcxLabel;
    txtMOVIL_EMPRESA_ALB: TcxDBTextEdit;
    lblEmailEmp: TcxLabel;
    txtEMAIL_EMPRESA_ALB: TcxDBTextEdit;
    txtDIRECCION1_EMPRESA_ALB: TcxDBTextEdit;
    txtDIRECCION2_EMPRESA_ALB: TcxDBTextEdit;
    txtPOBLACION_EMPRESA_ALB: TcxDBTextEdit;
    txtPROVINCIA_EMPRESA_ALB: TcxDBTextEdit;
    txtCODIGO_POSTAL_EMPRESA_ALB: TcxDBTextEdit;
    txtNOMBRE_PAI_EMPRESA_ALB: TcxDBTextEdit;

    // Cliente fiscal
    grpClienteFiscal: TcxGroupBox;
    txtRAZON_SOCIAL_CLIENTE_ALB: TcxDBTextEdit;
    txtNIF_CLIENTE_ALB: TcxDBTextEdit;
    txtEMAIL_CLIENTE_ALB: TcxDBTextEdit;
    txtMOVIL_CLIENTE_ALB: TcxDBTextEdit;
    txtDIRECCION1_CLIENTE_ALB: TcxDBTextEdit;
    txtDIRECCION2_CLIENTE_ALB: TcxDBTextEdit;
    txtPOBLACION_CLIENTE_ALB: TcxDBTextEdit;
    txtPROVINCIA_CLIENTE_ALB: TcxDBTextEdit;
    txtCODIGO_POSTAL_CLIENTE_ALB: TcxDBTextEdit;
    txtNOMBRE_PAI_CLIENTE_ALB: TcxDBTextEdit;

    // Cliente envío
    grpClienteEnvio: TcxGroupBox;
    txtNOMBRE_CLI_ENVIO_ALB: TcxDBTextEdit;
    txtMOVIL_CLIENTE_ENVIO_ALB: TcxDBTextEdit;
    txtDIRECCION1_CLIENTE_ENVIO_ALB: TcxDBTextEdit;
    txtDIRECCION2_CLIENTE_ENVIO_ALB: TcxDBTextEdit;
    txtPOBLACION_CLIENTE_ENVIO_ALB: TcxDBTextEdit;
    txtPROVINCIA_CLIENTE_ENVIO_ALB: TcxDBTextEdit;
    txtCODIGO_POSTAL_CLIENTE_ENVIO_ALB: TcxDBTextEdit;
    txtNOMBRE_PAI_CLIENTE_ENVIO_ALB: TcxDBTextEdit;

    // Totales
    lblTotalBases: TcxLabel;
    curTOTAL_BASES_ALB: TcxDBCurrencyEdit;
    lblTotalImpuestos: TcxLabel;
    curTOTAL_IMPUESTOS_ALB: TcxDBCurrencyEdit;
    lblTotalLiquido: TcxLabel;
    curTOTAL_LIQUIDO_ALB: TcxDBCurrencyEdit;
    tsTotales: TcxTabSheet;
    scrTotales: TcxScrollBox;
    lblTotalesTotalBase: TcxLabel;
    curTotalesTOTAL_BASES_ALB: TcxDBCurrencyEdit;
    lblTotalesTotalImpuestos: TcxLabel;
    curTotalesTOTAL_IMPUESTOS_ALB: TcxDBCurrencyEdit;
    lblTotalesPorcRetencion: TcxLabel;
    spnTotalesPORCENTAJE_RETENCION_ALB: TcxDBSpinEdit;
    lblTotalesTotalRetencion: TcxLabel;
    curTotalesTOTAL_RETENCION_ALB: TcxDBCurrencyEdit;
    lblTotalesTotalPagar: TcxLabel;
    curTotalesTOTAL_LIQUIDO_ALB: TcxDBCurrencyEdit;
    lblTotalesFormaPago: TcxLabel;
    cbbTotalesFORMA_PAGO_ALB: TcxDBLookupComboBox;
    lblVendedorAlbaran: TcxLabel;
    cbbCODIGO_VENDEDOR_ALB: TcxDBLookupComboBox;
    chkTotalesESIVA_RECARGO_CLIENTE_ALB: TcxDBCheckBox;
    lblTotalesTotalPrendas: TcxLabel;
    lblTotalPrendasAlb: TcxLabel;
    grpDesgloseImpuestos: TcxGroupBox;
    lblTotalesTotalRe: TcxLabel;
    lblTotalesPorRe: TcxLabel;
    lblTotalesBaseNeta: TcxLabel;
    curTotalesTOTAL_BASEI_IVAN_ALB: TcxDBCurrencyEdit;
    curTotalesTOTAL_BASEI_IVAR_ALB: TcxDBCurrencyEdit;
    curTotalesTOTAL_BASEI_IVAS_ALB: TcxDBCurrencyEdit;
    curTotalesTOTAL_BASEI_IVAE_ALB: TcxDBCurrencyEdit;
    curTotalesTOTAL_REN_ALB: TcxDBCurrencyEdit;
    curTotalesTOTAL_RER_ALB: TcxDBCurrencyEdit;
    curTotalesTOTAL_RES_ALB: TcxDBCurrencyEdit;
    curTotalesTOTAL_REE_ALB: TcxDBCurrencyEdit;
    spnTotalesPORCENTAJE_REN_ALB: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_RER_ALB: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_RES_ALB: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_REE_ALB: TcxDBSpinEdit;
    lblTotalesPorIva: TcxLabel;
    lblTotalesTotalIva: TcxLabel;
    lblTotalesIVAN: TcxLabel;
    lblTotalesIVAR: TcxLabel;
    lblTotalesIVAS: TcxLabel;
    lblTotalesIVAE: TcxLabel;
    spnTotalesPORCENTAJE_IVAN_ALB: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_IVAR_ALB: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_IVAS_ALB: TcxDBSpinEdit;
    spnTotalesPORCENTAJE_IVAE_ALB: TcxDBSpinEdit;
    curTotalesTOTAL_IVAN_ALB: TcxDBCurrencyEdit;
    curTotalesTOTAL_IVAR_ALB: TcxDBCurrencyEdit;
    curTotalesTOTAL_IVAS_ALB: TcxDBCurrencyEdit;
    curTotalesTOTAL_IVAE_ALB: TcxDBCurrencyEdit;

    // Observaciones
    memObservaciones: TcxDBMemo;

    // Botones de acción
    btnAnadirLinea: TcxButton;
    btnBorrarLinea: TcxButton;
    btnFacturarSeleccionadas: TcxButton;
    btnFacturarTodo: TcxButton;
    btnFacturarPorFechas: TcxButton;
    // Boton + accion para saltar al pedido de venta de origen del
    // albaran (atajo Ctrl+May+A via actIrDocumento).
    btnIrDocumento: TcxButton;
    // Panel derecho de la pestana Borradores: abre el borrador
    // seleccionado en la rejilla (un albaran puede tener varios).
    pnlBorradoresAcciones: TcxGroupBox;
    btnIrFacturaCreada: TcxButton;
    ActionList1: TActionList;
    actIrDocumento: TAction;
    actIrFacturaCreada: TAction;
    btnImprimir: TcxButton;

    procedure FormCreate(Sender: TObject);
    procedure btnNuevoClick(Sender: TObject);
    procedure btnGrabarClick(Sender: TObject);
    procedure btnAnadirLineaClick(Sender: TObject);
    procedure btnBorrarLineaClick(Sender: TObject);
    procedure btnFacturarSeleccionadasClick(Sender: TObject);
    procedure btnFacturarTodoClick(Sender: TObject);
    procedure btnFacturarPorFechasClick(Sender: TObject);
    procedure btnImprimirClick(Sender: TObject);
    procedure actIrDocumentoExecute(Sender: TObject);
    procedure actIrFacturaCreadaExecute(Sender: TObject);
    procedure actIrFacturaCreadaUpdate(Sender: TObject);
    procedure cbbSERIE_ALBPropertiesInitPopup(Sender: TObject);
    procedure btnCODIGO_EMP_ALBPropertiesButtonClick(Sender: TObject;
                                                     AButtonIndex: Integer);
    procedure btnCODIGO_CLI_ALBPropertiesButtonClick(Sender: TObject;
                                                     AButtonIndex: Integer);
    procedure btnCODIGO_EMP_ALBPropertiesEditValueChanged(Sender: TObject);
    procedure cbbTarifaAlbaranPropertiesChange(Sender: TObject);
    procedure btnCODIGO_CLI_ALBPropertiesEditValueChanged(Sender: TObject);
    procedure btnCODIGO_EMP_ALBKeyUp(Sender: TObject; var Key: Word;
                                     Shift: TShiftState);
    procedure btnCODIGO_CLI_ALBKeyUp(Sender: TObject; var Key: Word;
                                     Shift: TShiftState);
    procedure cxgrdcArtAlbPropertiesButtonClick(Sender: TObject;
                                                AButtonIndex: Integer);
    procedure cxgrdcArtAlbPropertiesValidate(Sender: TObject;
                var DisplayValue: Variant; var ErrorText: TCaption;
                var Error: Boolean);
    procedure cxgrdcArtAlbSkuPropertiesValidate(Sender: TObject;
                var DisplayValue: Variant; var ErrorText: TCaption;
                var Error: Boolean);
    procedure cxgrdLineasAlbaranEnter(Sender: TObject);
    procedure DescuentosDocumentoCambiados(Sender: TObject);
  private
    FBuscandoDatosCabecera: Boolean;
    FAplicandoArticulo: Boolean;
    // Handlers originales de unqryAlbaranesLineas.AfterPost/AfterDelete
    // (los que trae el DM) guardados para no perder su logica al
    // encadenar el refresco del label de prendas. Ver
    // unqryLineasAfterPostHook / unqryLineasAfterDeleteHook.
    FOldLineasAfterPost: TDataSetNotifyEvent;
    FOldLineasAfterDelete: TDataSetNotifyEvent;
    FOldLineasDataChange: TDataChangeEvent;
    // === CONTRATO DE ENTRADA ColumnSKUcxGrid (patron pedidos) ===
    // Modo seleccionado por el usuario (F1 cicla Auto/SKU/Tallas) y
    // modo montado sobre tvLineasAlbaran. FColsModoConstruido marca
    // que las columnas del dfm murieron en el ClearItems del contrato
    // y las rutas legacy no deben tocarlas.
    FModoEntradaSel: TModoColumnasSku;
    FModoEntrada: IModoEntradaGrid;
    FColsModoConstruido: Boolean;
    FContextoVentas: TContextoAlbaranesVentasPantalla;
    FLectorDocumento: TLectorDocumento;
    FEnvases: TcxButton;
    FBotonElegirLote: TcxButton;
    FReleerTrasRechazo: Boolean;
    procedure LeerEnvases(Sender: TObject);
    procedure ExigirAlbaranListoParaLeerEnvases;
    procedure ElegirLoteVenta;
    function ElegirLoteDevolucion(AVentas: TDataSet): Boolean;
    function ConfirmarCantidadDevolucion(const ASku, ALote: string;
      ACantidad, AVendidas, ADevueltas, APendientes: Double): Boolean;
    function ConfirmarPrecioDevolucion(const ASku, AAlbaran: string;
      AVenta, ADevolucion: Double): Boolean;
    procedure PulsarElegirLoteVenta(Sender: TObject);
    function DevolucionTrufaPendienteDeLote(ALinea: TDataSet): Boolean;
    procedure CancelarTrasGrabarAlbaran(Sender: TObject);
    procedure ServirEnvases(const ATexto: string);
    procedure ActualizarEnvases;
    procedure GrabarAlbaranExecute(Sender: TObject);
    procedure ConfigurarLectorDocumento;
    procedure ConfigurarTrazabilidadVenta;
    procedure SalirEdicionModoEntrada(Sender: TObject);
    procedure WMRevisarEnterAsTabAlbaran(var Msg: TMessage);
      message WM_REVISAR_ENTER_AS_TAB_ALBARAN;
    function BuscarArticuloAlbaran: string;
    function BuscarSkuAlbaran(const ACodigoArt: string): string;
    function ArticuloLineaActivaAlbaran: string;
    procedure AplicarArticuloAlbaran(const ACodigoArt: string);
    function ResolverAplicacionArticuloAlbaran(
      const ACodigoArt: string): TResultadoArticuloAlbaranVenta;
    procedure AsignarStringLinea(
      ADataSet: TDataSet;
      const ACampo, AValor: string);
    procedure LimpiarCampoLinea(
      ADataSet: TDataSet;
      const ACampo: string);
    procedure AplicarDatosArticuloLinea(
      ADataSet: TDataSet;
      const AResultado: TResultadoArticuloAlbaranVenta);
    procedure AplicarPrecioArticuloLinea(
      ADataSet: TDataSet;
      const AResultado: TResultadoArticuloAlbaranVenta);
    procedure CompletarAplicacionArticuloLinea(
      ADataSet: TDataSet;
      const AResultado: TResultadoArticuloAlbaranVenta);
    procedure EnfocarSkuArticuloAlbaran(AAbrirBusqueda: Boolean);
    procedure AsegurarCabeceraPersistidaParaLineas;
    procedure AsegurarPrimeraLineaAlbaran;
    procedure cxgrdcArtAlbSkuPropertiesButtonClick(Sender: TObject;
                AButtonIndex: Integer);
    procedure ActualizarColumnasOpcionalesLinea;
    // Pinta lblTotalPrendasAlb con el total de prendas (suma de
    // CANTIDAD_ALBLIN de todas las lineas). Calculado en Delphi, no
    // persiste en BBDD.
    procedure ActualizarLabelPrendas;
    procedure unqryLineasAfterPostHook(DataSet: TDataSet);
    procedure unqryLineasAfterDeleteHook(DataSet: TDataSet);
    // Contrato ColumnSKUcxGrid: construccion del modo de entrada y
    // columnas propias del albaran tras el ClearItems del contrato.
    procedure ConstruirModoEntrada;
    procedure CrearColumnasHostAlbaran;
    procedure MostrarColumnasAtributoGlobalesAlb;
    procedure ModoEntradaResuelto(const ACodArt, ASku,
                ADescripcion: string; ACompleto: Boolean);
    // Porcentaje de IVA de la cabecera para un tipo (N/R/S/E).
    function PorcentajeIvaAlbaran(const ATipoIva: string): Double;
    // Contrato ObtenerPrecioSku del modo tallas: PVP C/IVA del SKU con
    // la tarifa de cabecera y la fecha del albaran.
    function PrecioSkuTallasAlb(const ACodigoArticulo,
                                ACodigoSku: string): Double;
    // Al salir del grid se cancela la linea vacia auto-anadida: si
    // quedara en dsInsert, cualquier Edit de la cabecera la postearia
    // via master-detail (leccion de pedidos).
    procedure CerrarLineaAntesDeAccion;
    procedure cxgrdLineasAlbaranExit(Sender: TObject);
    procedure ActualizarDesgloseRecargo;
    // Hook OnDataChange de dsTablaG: al navegar entre albaranes
    // (Field=nil) hay que recalcular el total de prendas con las lineas
    // del albaran recien enfocado.
    procedure dsTablaGDataChangeHook(Sender: TObject; Field: TField);
    procedure dsLineasDataChangeHook(Sender: TObject; Field: TField);
    procedure DesactivarEnterAsTabEnCombo(AComp: TcxDBLookupComboBox);
    function SolicitarOpcionesFacturaAlbaran(
      out AOpciones: TOpcionesDocumento): Boolean;
  protected
    // F1 alterna Auto (desglose) -> SKU -> Tallas horizontal con las
    // lineas del albaran a la vista.
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    function LineasCancelables: TDataSet; override;
  public
    dmmAlbaranes: TdmAlbaranes;
    function CancelarEdicionConEscape: Boolean; override;
    // El borrado lo confirma el data module con el número del albarán: sin
    // la pregunta genérica, que salía antes (FZ-ISSUE-2549).
    function ContarHijosActivos: Integer; override;
    destructor Destroy; override;
    procedure AplicarEtiquetas; override;
    procedure CrearTablaPrincipal; override;
    procedure PestanaActivada; override;
  end;

implementation

uses
  inLibGestorGuardianBorradoMto,
  UniDataTrufaClasificacion, inLibReagpVcl, UniDataReposicionAutomatica,
  inLibErroresBBDD,
  inMtoModalImpDocumento,
  inLibMensajesVcl,
  inLibDevExp,
  inLibDesplegableRaton,
  inMtoModalFacturarAlbaranesFechas, inLibGridCantidad,
  inLibGridPrecioSinIva,
  inMtoModalOpcionesDocumento,
  inLibMsgOpcionesDocumento, UniDataOpcionesDocumentoRepositorio,
  inLibGenBusq, inLibShowMto, inLibFiltroUsuario,
  inLibArticulosResolverIntf, inLibArticulosValidadorIntf,
  inLibVentasImpuestos, UniDataImpuestosRepositorio,
  inLibValoresAutomaticos, UniDataValoresAutomaticosRepositorio,
  UniDataDestinoFacturaRepositorio,
  inMtoFacturasConsolidacionVcl,
  inLibUser,
  inLibColumnasSku, UniDataPivoteVenta,
  inLibColumnasDocumento, UniDataColumnasDocumentoRepositorio,
  inLibFormatoMonetario,
  UniDataGen,
  inLibValidacionDocumento, inLibPresentacionDocumento,
  inLibMsgArticulos, inLibMsgComun, inLibMsgFacturas, inLibMsgVentas,
  UniDataVentasPantallaComposicion, Uni,
  inLibTrazabilidad, inLibAsignacionLoteLectura, inLibLotesLineaDocumento,
  inLibTrazabilidadDocumento, inLibTrazabilidadDocumentoUniDAC;

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

destructor TfrmMtoAlbaranes.Destroy;
begin
  FreeAndNil(FLectorDocumento);
  // El modo debe soltar sus eventos mientras el grid y el dataset existen.
  if FModoEntrada <> nil then
  begin
    try
      FModoEntrada.Desmontar;
    except
      on E: Exception do
        if RegistroLog <> nil then
          RegistroLog.RegistrarAviso(
            'Albaranes.Destroy: Desmontar fallo: ' + E.Message);
    end;
    FModoEntrada := nil;
  end;
  FContextoVentas := Default(TContextoAlbaranesVentasPantalla);
  inherited;
end;

procedure TfrmMtoAlbaranes.cbbSERIE_ALBPropertiesInitPopup(Sender: TObject);
var
  sEmpresa: string;
begin
  sEmpresa := '';
  if (dmmAlbaranes <> nil) and dmmAlbaranes.unqryTablaG.Active then
  begin
    sEmpresa := Trim(dmmAlbaranes.unqryTablaG.
                       FieldByName('CODIGO_EMP_ALB').AsString);
  end;
  if (sEmpresa = '') or (sEmpresa = '0') then
  begin
    sEmpresa := Trim(UbicacionSesion.Empresa);
  end;
  CargarSeriesEmpresa(
    ConexionPrincipal,
    sEmpresa,
    ConfiguracionDocumento.TipoContador,
    cbbSERIE_ALB.Properties.Items);
  if cbbSERIE_ALB.Properties.Items.Count = 0 then
  begin
    if MessageDlg_fza(Format(SPreguntaAbrirSeriesAlbaranVenta, [sEmpresa]),
                  mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    begin
      ShowMto(Self.Owner, 'Empresas');
    end;
  end;
end;

// dsTablaG apunta a la cabecera de albaran. El articulo activo vive en
// la fila del sub-grid tvLineasAlbaran (CODIGO_ART_ALBLIN /
// CODIGO_UNIDAD_ALBLIN).
function TfrmMtoAlbaranes.BuscarArticuloAlbaran: string;
var
  Consulta: IConsultaEntradaAlbaranVenta;
  Datos   : TDataSet;
  Campo   : TField;
  sTarifa : string;
  dFecha  : TDateTime;
begin
  Result := '';
  if Assigned(dmmAlbaranes) then
  begin
    sTarifa := dmmAlbaranes.unqryTablaG.
                 FieldByName('TARIFA_ARTICULO_CLIENTE_ALB').AsString;
    dFecha := Date;
    if not dmmAlbaranes.unqryTablaG.FieldByName('FECHA_ALB').IsNull then
      dFecha := dmmAlbaranes.unqryTablaG.FieldByName('FECHA_ALB').AsDateTime;
    Consulta := FContextoVentas.EntradaArticulos.ConsultarArticulos(
      sTarifa,
      dFecha);
    Datos := Consulta.DataSet;
    if BusquedaVisual.EjecutarBusquedaDataSet(
        STituloBuscarArticulosLineasAlbaran,
        Datos,
        'frmMtoArtFacSearch',
        Self) then
    begin
      Campo := Datos.FindField('CODIGO_ART_ART');
      if Campo = nil then
        Campo := Datos.FindField('CODIGO_ART');
      if Campo <> nil then
        Result := Campo.AsString;
    end;
  end;
end;

function TfrmMtoAlbaranes.ArticuloLineaActivaAlbaran: string;
var
  ds: TDataSet;
begin
  Result := '';
  if Assigned(dmmAlbaranes) then
  begin
    ds := dmmAlbaranes.unqryAlbaranesLineas;
    if Assigned(ds) and ds.Active and (not ds.IsEmpty) and
       (ds.FindField('CODIGO_ART_ALBLIN') <> nil) then
      Result := Trim(ds.FieldByName('CODIGO_ART_ALBLIN').AsString);
  end;
end;

function TfrmMtoAlbaranes.BuscarSkuAlbaran(
  const ACodigoArt: string): string;
var
  Consulta: IConsultaEntradaAlbaranVenta;
  Datos: TDataSet;
  sArt: string;
begin
  Result := '';
  sArt := Trim(ACodigoArt);
  if not Assigned(dmmAlbaranes) then
    MessageDlg_fza(SErrorAlbaranVentaNoAbierto,
               mtInformation, [mbOk], 0)
  else if sArt = '' then
    MessageDlg_fza(SErrorArticuloNoSeleccionadoBuscarSkusAlbaranVenta,
               mtInformation, [mbOk], 0)
  else
  begin
    Consulta := FContextoVentas.EntradaArticulos.ConsultarSkus(sArt);
    Datos := Consulta.DataSet;
    if BusquedaVisual.EjecutarBusquedaDataSet(
        Format(STituloBuscarSkusAlbaran, [sArt]),
        Datos,
        'frmMtoAlbSkuSearch',
        Self) and (Datos.FindField('CODIGO_UNIDAD_SKU') <> nil) then
      Result := Datos.FieldByName('CODIGO_UNIDAD_SKU').AsString;
  end;
end;

function TfrmMtoAlbaranes.ResolverAplicacionArticuloAlbaran(
  const ACodigoArt: string): TResultadoArticuloAlbaranVenta;
var
  Entrada: TEntradaArticuloAlbaranVenta;
begin
  Entrada := Default(TEntradaArticuloAlbaranVenta);
  Entrada.CodigoEntrada := Trim(ACodigoArt);
  Entrada.CodigoTarifa := dmmAlbaranes.unqryTablaG.FieldByName(
    'TARIFA_ARTICULO_CLIENTE_ALB').AsString;
  Entrada.Fecha := Date;
  if not dmmAlbaranes.unqryTablaG.FieldByName('FECHA_ALB').IsNull then
    Entrada.Fecha :=
      dmmAlbaranes.unqryTablaG.FieldByName('FECHA_ALB').AsDateTime;
  Result := ResolverArticuloAlbaranVenta(
    FContextoVentas.ValidadorArticulos,
    FContextoVentas.ResolverArticulos,
    Entrada);
end;

procedure TfrmMtoAlbaranes.AsignarStringLinea(
  ADataSet: TDataSet;
  const ACampo, AValor: string);
var
  Campo: TField;
begin
  Campo := ADataSet.FindField(ACampo);
  if Campo <> nil then
    Campo.AsString := AValor;
end;

procedure TfrmMtoAlbaranes.LimpiarCampoLinea(
  ADataSet: TDataSet;
  const ACampo: string);
var
  Campo: TField;
begin
  Campo := ADataSet.FindField(ACampo);
  if Campo <> nil then
    Campo.Clear;
end;

procedure TfrmMtoAlbaranes.AplicarDatosArticuloLinea(
  ADataSet: TDataSet;
  const AResultado: TResultadoArticuloAlbaranVenta);
begin
  AsignarStringLinea(
    ADataSet, 'CODIGO_ART_ALBLIN', AResultado.Datos.CodigoArticulo);
  AsignarStringLinea(
    ADataSet, 'CODIGO_UNIDAD_ALBLIN', AResultado.Datos.CodigoSku);
  AsignarStringLinea(ADataSet, 'DESCRIPCION_VARIACION_ALBLIN',
    AResultado.Datos.DescripcionSku);
  if not AResultado.Datos.EsVariacion then
    LimpiarCampoLinea(ADataSet, 'DESCRIPCION_VARIACION_ALBLIN');
  // FZ-ISSUE-1114: como NormalizarCamposOpcionalesLinea (FZ-ISSUE-1056),
  // una partida de reposición (Modo Yeti) conserva su lote aunque el
  // artículo no sea trazable. En «Tallas horiz.» esto corre tras resolver
  // el SKU, con el lote ya elegido; al borrarlo, cada Post volvía a abrir
  // «Elegir lote».
  if (not AResultado.Datos.EsTrazable) and
     ((ADataSet.FindField('LOTE_ALBLIN') = nil) or
      not EsPartidaReposicion(
        dmmAlbaranes.unqryTablaG.Connection as TUniConnection,
        AResultado.Datos.CodigoSku,
        ADataSet.FieldByName('LOTE_ALBLIN').AsString)) then
  begin
    LimpiarCampoLinea(ADataSet, 'LOTE_ALBLIN');
    LimpiarCampoLinea(ADataSet, 'FECHA_CADUCIDAD_ALBLIN');
  end;
  AsignarStringLinea(
    ADataSet, 'CODIGO_FAM_ALBLIN', AResultado.Datos.CodigoFamilia);
  AsignarStringLinea(ADataSet, 'NOMBRE_FAM_ALBLIN',
    AResultado.Datos.DescripcionFamilia);
  AsignarStringLinea(ADataSet, 'DESCRIPCION_ARTICULO_ALBLIN',
    AResultado.Datos.DescripcionArticulo);
  AsignarStringLinea(ADataSet, 'TIPO_CANTIDAD_ARTICULO_ALBLIN',
    AResultado.Datos.TipoCantidad);
  AsignarStringLinea(
    ADataSet, 'TIPO_IVA_ARTICULO_ALBLIN', AResultado.Datos.TipoIVA);
  AsignarStringLinea(ADataSet, 'CODIGO_TAR_ALBLIN',
    AResultado.CodigoTarifa);
end;

procedure TfrmMtoAlbaranes.AplicarPrecioArticuloLinea(
  ADataSet: TDataSet;
  const AResultado: TResultadoArticuloAlbaranVenta);
begin
  AplicarPrecioTarifaAlbaranVenta(ADataSet, AResultado,
    dmmAlbaranes.unqryTablaG.FieldByName(
      'ESIMP_INCL_TARIFA_CLIENTE_ALB').AsString);
end;

procedure TfrmMtoAlbaranes.EnfocarSkuArticuloAlbaran(
  AAbrirBusqueda: Boolean);
var
  ColumnaSku: TcxGridDBColumn;
begin
  ColumnaSku := tvLineasAlbaran.GetColumnByFieldName(
    'CODIGO_UNIDAD_ALBLIN');
  if ColumnaSku <> nil then
  begin
    ColumnaSku.Visible := True;
    TThread.ForceQueue(nil,
      procedure
      begin
        tvLineasAlbaran.Controller.FocusedColumn := ColumnaSku;
        tvLineasAlbaran.Controller.EditingController.ShowEdit;
        if AAbrirBusqueda then
          cxgrdcArtAlbSkuPropertiesButtonClick(nil, 0);
      end);
  end;
end;

procedure TfrmMtoAlbaranes.CompletarAplicacionArticuloLinea(
  ADataSet: TDataSet;
  const AResultado: TResultadoArticuloAlbaranVenta);
begin
  AplicarDatosArticuloLinea(ADataSet, AResultado);
  AplicarPrecioArticuloLinea(ADataSet, AResultado);
  PrepararLineaFiscalVenta(
    CrearLecturasImpuestos(dmmAlbaranes.unqryTablaG.Connection),
    dmmAlbaranes.unqryTablaG,
    ADataSet,
    'ALB',
    'ALBLIN',
    'TOTAL_ALBLIN');
  ActualizarColumnasOpcionalesLinea;
  if AResultado.Datos.RequiereSku then
    EnfocarSkuArticuloAlbaran(True);
end;

procedure TfrmMtoAlbaranes.AplicarArticuloAlbaran(
  const ACodigoArt: string);
var
  DataSetLineas: TDataSet;
  Resultado: TResultadoArticuloAlbaranVenta;
begin
  if (Trim(ACodigoArt) <> '') and Assigned(dmmAlbaranes) and
     (not FAplicandoArticulo) then
  begin
    DataSetLineas := dmmAlbaranes.unqryAlbaranesLineas;
    if Assigned(DataSetLineas) and DataSetLineas.Active then
    begin
      FAplicandoArticulo := True;
      try
        if DataSetLineas.IsEmpty then
          DataSetLineas.Append;
        if not (DataSetLineas.State in dsEditModes) then
          DataSetLineas.Edit;
        Resultado := ResolverAplicacionArticuloAlbaran(ACodigoArt);
        if Resultado.Preparado then
          CompletarAplicacionArticuloLinea(DataSetLineas, Resultado)
        else if Resultado.Mensaje <> '' then
          MessageDlg_fza(Resultado.Mensaje, mtWarning, [mbOk], 0);
      finally
        FAplicandoArticulo := False;
      end;
    end;
  end;
end;

// Lector de codigo de barras a nivel de formulario: al leer, activa la
// pestana de lineas, enfoca la rejilla (su OnEnter persiste la cabecera,
// abre las lineas y construye el modo) y da de alta la linea dejando otra
// en blanco con el editor abierto, como en caja.
procedure TfrmMtoAlbaranes.ConfigurarLectorDocumento;
begin
  ConfigurarSalidaAltaVacia(dmmAlbaranes.unqryAlbaranesLineas,
    'ALBLIN', 1, tvLineasAlbaran);
  FLectorDocumento := CrearLectorDocumentoGrid(
    Self, pcAlbaran, tsLineasAlbaran, cxgrdLineasAlbaran,
    function: Boolean
    begin
      Result := (pcPantalla.ActivePage = tsFicha) and
        Assigned(dmmAlbaranes) and
        CabeceraDocumentoDisponible(dmmAlbaranes.unqryTablaG);
    end,
    function: TDataSet
    begin
      Result := dmmAlbaranes.unqryAlbaranesLineas;
    end,
    ['CODIGO_ART_ALBLIN', 'CODIGO_UNIDAD_ALBLIN'],
    function: IArticulosValidador
    begin
      Result := FContextoVentas.ValidadorArticulos;
    end,
    function: IModoEntradaGrid
    begin
      Result := FModoEntrada;
    end,
    RegistroLog);
  if Assigned(FLectorDocumento) then
    FLectorDocumento.LecturaEspecial :=
      function(Codigo: string): Boolean
      begin
        Result := Assigned(FEnvases) and FEnvases.Visible and
          (Length(Codigo) = 27) and
          (Codigo.StartsWith('EV-') or Codigo.StartsWith('MX-') or
           Codigo.StartsWith('GX-'));
        if Result then
          ServirEnvases(Codigo);
      end;
end;

procedure TfrmMtoAlbaranes.ConfigurarTrazabilidadVenta;
var
  rDocumento: TDocumentoTrazabilidad;
begin
  // La conexión del módulo de datos: la de su transacción y bloqueos.
  rDocumento := DocumentoTrazabilidadUniDAC(Self,
    dmmAlbaranes.unqryTablaG.Connection as TUniConnection, ParametrosApp,
    sllSalida, TablaLineasLote('ALBLIN', 'fza_albaranes_lineas',
                               'SERIE_ALB_ALBLIN', 'NUMERO_ALB_ALBLIN'));
  rDocumento.EsVenta := True;
  if Assigned(ParametrosApp) then
  begin
    rDocumento.Documento :=
      function: TDocumentoLineaLote
      begin
        Result := dmmAlbaranes.DocumentoLotes;
      end;
    rDocumento.Lineas :=
      function: TDataSet
      begin
        Result := dmmAlbaranes.unqryAlbaranesLineas;
      end;
    rDocumento.Lector :=
      function: TLectorDocumento
      begin
        Result := FLectorDocumento;
      end;
    dmmAlbaranes.ConfigurarLotesLineas(
      ConfiguracionLotesLineasDocumento(rDocumento));
    if Assigned(FLectorDocumento) then
      FLectorDocumento.ConfigurarTrazabilidad(
        TrazabilidadLectorDocumento(rDocumento));
  end;
end;

procedure TfrmMtoAlbaranes.ModoEntradaResuelto(const ACodArt, ASku,
  ADescripcion: string; ACompleto: Boolean);
begin
  // El flujo fiscal clasico del albaran (tarifa de cabecera,IVA,//
  // precios,total) se reaprovecha tal cual: AplicarArticuloAlbaran
  // acepta articulo o SKU.
  if ACompleto and (ASku <> '') then
    AplicarArticuloAlbaran(ASku);
end;

function TfrmMtoAlbaranes.PorcentajeIvaAlbaran(
  const ATipoIva: string): Double;
begin
  Result := PorcentajeIvaDocumentoVenta(CrearLecturasImpuestos(
    dmmAlbaranes.unqryTablaG.Connection), dmmAlbaranes.unqryTablaG,
    'ALB', ATipoIva);
end;

function TfrmMtoAlbaranes.PrecioSkuTallasAlb(const ACodigoArticulo,
  ACodigoSku: string): Double;
var
  Resolver: IArticulosResolver;
  Datos: TArticuloDatos;
  Precio: TArticuloPrecio;
  sTarifa: string;
  dFecha: TDateTime;
  rPorIva: Double;
begin
  Result := 0;
  if Assigned(dmmAlbaranes) and dmmAlbaranes.unqryTablaG.Active then
  begin
    sTarifa := dmmAlbaranes.unqryTablaG.
                 FieldByName('TARIFA_ARTICULO_CLIENTE_ALB').AsString;
    dFecha := Date;
    if not dmmAlbaranes.unqryTablaG.FieldByName('FECHA_ALB').IsNull then
      dFecha := dmmAlbaranes.unqryTablaG.
                  FieldByName('FECHA_ALB').AsDateTime;
    Resolver := FContextoVentas.ResolverArticulos;
    try
      Datos := Resolver.ResolverDatos(ACodigoArticulo, ACodigoSku,
                                      sTarifa, dFecha);
      if Datos.Encontrado then
      begin
        Precio := Datos.PrecioPedido;
        rPorIva := PorcentajeIvaAlbaran(Datos.TipoIVA);
        // FieldPrecioBase del albaran es el PVP C/IVA de la linea.
        if Precio.EsImpIncl then
          Result := Precio.PrecioFinal
        else
          Result := Precio.PrecioFinal * (1 + rPorIva / 100);
      end;
    finally
      Resolver := nil;
    end;
  end;
end;

function TfrmMtoAlbaranes.CancelarEdicionConEscape: Boolean;
begin
  Result := DescartarAltaTallasDocumento(cxgrdLineasAlbaran, FModoEntrada);
  if not Result then
    Result := inherited CancelarEdicionConEscape;
end;

procedure TfrmMtoAlbaranes.KeyDown(var Key: Word; Shift: TShiftState);
begin
  ProcesarTeclaCambioModoDocumento(
    Key, Shift, pcAlbaran.ActivePage = tsLineasAlbaran,
    FModoEntradaSel, [mcsAuto, mcsSku, mcsTallasHorPed],
    tvLineasAlbaran, FModoEntrada, ConstruirModoEntrada);
  inherited;
end;

procedure TfrmMtoAlbaranes.ConstruirModoEntrada;
var
  Cfg: TConfigColumnasSku;
  CfgPV: TGridPivoteVentaConfig;
  ds: TDataSet;
begin
  if (dmmAlbaranes <> nil) and not (csDestroying in ComponentState) then
  begin
    ds := dmmAlbaranes.unqryAlbaranesLineas;
    if ds.Active then
    begin
  DesmontarModoEntradaDocumento(tvLineasAlbaran, ds, FModoEntrada);
  // Solo el desglose necesita materializar los atributos de la SKU.
  if FModoEntradaSel = mcsAuto then
    dmmAlbaranes.DesempaquetarAtributosLineas;
  Cfg := CrearConfigColumnasSkuDocumento(
    FContextoVentas.ColumnasSku,
    ContextoSesion,
    tvLineasAlbaran, ds, FModoEntradaSel,
    dmmAlbaranes.unqryTablaG.FieldByName(
      'CODIGO_ALM_ALB').AsString, 'ALBLIN');
  Cfg.RegistroLog := RegistroLog;
  Cfg.BusquedaVisual := BusquedaVisual;
  Cfg.DistribuidorTallasVisual := DistribuidorTallasVisual;
  Cfg.ValidadorArticulos := FContextoVentas.ValidadorArticulos;
  Cfg.LookupAtributos := FContextoVentas.AtributosArticulos;
  Cfg.UsarCombosAtributos := True;
  Cfg.BuscarSoloPadresEnDesglose := True;
  Cfg.DesplazamientoHorizontal := True;
  Cfg.ObtenerPrecioSku := PrecioSkuTallasAlb;
  if FModoEntradaSel = mcsTallasHorPed then
  begin
    // Las líneas ya descuentan stock por SKU. Agrupar solo en pantalla
    // evita borrarlas y volver a descontarlas al salir de tallas.
    CfgPV := Default(TGridPivoteVentaConfig);
    CfgPV.UnidadesMedida := UnidadesMedida;
    CfgPV.Conexion := dmmAlbaranes.unqryTablaG.Connection;
    CfgPV.Usuario := IdentidadSesion.Usuario;
    CfgPV.SourceMaster := dsTablaG;
    CfgPV.SourceLineas := dmmAlbaranes.dsAlbaranesLineas;
    CfgPV.SeguirDocumento := True;
    CfgPV.FieldSerieMaster := 'SERIE_ALB';
    CfgPV.FieldNumeroMaster := 'NUMERO_ALB';
    CfgPV.FieldLinea := 'LINEA_ALBLIN';
    CfgPV.FieldArt := 'CODIGO_ART_ALBLIN';
    CfgPV.FieldSku := 'CODIGO_UNIDAD_ALBLIN';
    CfgPV.FieldDescripcion := 'DESCRIPCION_ARTICULO_ALBLIN';
    CfgPV.FieldTipoCantidad := 'TIPO_CANTIDAD_ARTICULO_ALBLIN';
    CfgPV.FieldCantidadPedida := 'CANTIDAD_ALBLIN';
    CfgPV.FieldPrecioBase := 'PRECIO_VENTA_CIVA_ARTICULO_ALBLIN';
    CfgPV.CampoPorcentajeDto := 'PORCENTAJE_DTO_ALBLIN';
    CfgPV.FieldAlmacen := 'CODIGO_ALMACEN_ALBLIN';
    CfgPV.FieldAlmacenMaster := 'CODIGO_ALM_ALB';
    CfgPV.AgruparPorAlmacen := True;
    CfgPV.CampoLote := 'LOTE_ALBLIN';
    CfgPV.CampoCaducidad := 'FECHA_CADUCIDAD_ALBLIN';
    CfgPV.BandaUnica := True;
    CfgPV.MaxColumnas := MAX_TALLAS_HORIZONTAL;
    CfgPV.FieldTotalUdsGrupo := 'CANTIDAD_ALBLIN';
    CfgPV.FieldImporteLinea := 'TOTAL_ALBLIN';
    CfgPV.Repositorios := CrearRepositorioPivoteVenta(
      CfgPV.Conexion, CfgPV.Usuario, BusquedaVisual);
    CfgPV.OnCrearLineaSku := AplicarArticuloAlbaran;
    FModoEntrada := CrearModoEntradaGridPivoteVenta(Cfg, CfgPV);
  end
  else
    FModoEntrada := CrearModoEntradaGrid(Cfg);
  // El flag ANTES del Construir: si aborta a medias, nadie debe tocar
  // las columnas del dfm, muertas en el ClearItems.
  FColsModoConstruido := True;
  ConstruirModoEntradaDocumento(FModoEntrada, ModoEntradaResuelto,
    DesactivarEnterAsTabTemporal, SalirEdicionModoEntrada,
    FModoEntradaSel, [], '');
  CrearColumnasHostAlbaran;
  tvLineasAlbaran.OptionsBehavior.GoToNextCellOnEnter := True;
  tvLineasAlbaran.OptionsBehavior.FocusCellOnTab := True;
  tvLineasAlbaran.OptionsBehavior.FocusCellOnCycle := True;
  case DetectarModoColumnasSku(Cfg) of
    mcsSku: tsLineasAlbaran.Caption := SCaptionLineasSku;
    mcsTallasHorPed:
      tsLineasAlbaran.Caption := SCaptionLineasTallasHoriz;
  else
    begin
      tsLineasAlbaran.Caption := SCaptionLineasDesglose;
      MostrarColumnasAtributoGlobalesAlb;
      RestaurarColumnasDinamicas(tvLineasAlbaran, Cfg.Campos.AttrValor[1]);
    end;
  end;
  // El rótulo de líneas cambia con el modo: se renumera para Alt+número.
  NumerarPestanasAtajo(pcAlbaran);
    end;
  end;
end;

procedure TfrmMtoAlbaranes.AplicarEtiquetas;
  procedure Rotular(const ACampo, ATexto: string);
  var
    Columna: TcxGridDBColumn;
  begin
    Columna := tvLineasAlbaran.GetColumnByFieldName(ACampo);
    if Assigned(Columna) then
      Columna.Caption := ATexto;
  end;
begin
  inherited;
  // El perfil puede recuperar títulos españoles después de crear la rejilla.
  if Assigned(Traducciones) then
    Traducciones.Aplicar(Self);
  Rotular('LINEA_ALBLIN', SCaptionColumnaPedidoLinea);
  Rotular('DESCRIPCION_ARTICULO_ALBLIN', SCaptionColumnaPedidoDescripcion);
  Rotular('CANTIDAD_ALBLIN', SCaptionColCantidad);
  Rotular('PRECIO_VENTA_SIVA_ARTICULO_ALBLIN',
    SCaptionColumnaPedidoPrecioSinIva);
  Rotular('PRECIO_VENTA_CIVA_ARTICULO_ALBLIN',
    SCaptionColumnaPedidoPrecioConIva);
  Rotular('PRECIO_SALIDA_ALBLIN', SCaptionColumnaPedidoPrecioSalida);
  Rotular('PORCENTAJE_DTO_ALBLIN', SCaptionColumnaPedidoPorcentajeDto);
  Rotular('PRECIO_DTO_ALBLIN', SCaptionColumnaPedidoImporteDto);
  Rotular('CODIGO_TAR_ALBLIN', SCaptionColumnaPedidoTarifa);
  Rotular('ESIMP_INCL_TARIFA_ALBLIN', SCaptionColumnaPedidoImpuestosIncluidos);
  Rotular('TOTAL_ALBLIN', SCaptionColumnaPedidoTotal);
  Rotular('CODIGO_ALMACEN_ALBLIN', SCaptionColumnaPedidoAlmacen);
  Rotular('LOTE_ALBLIN', SCaptionColumnaAlbaranLote);
  Rotular('FECHA_CADUCIDAD_ALBLIN', SCaptionColumnaAlbaranCaducidad);
  Rotular('ESFACTURADA_ALBLIN', SCaptionColumnaAlbaranFacturada);
  Rotular('REFERENCIA_DEVOLUCION', SColReferenciaDevolucion);
  Rotular('EXCESO_ALBLIN', SColExcesoDevolucion);
  Rotular('AUTORIZA_EXCESO_ALBLIN', SColAutorizaExceso);
  NumerarPestanasAtajo(pcAlbaran);
end;

procedure TfrmMtoAlbaranes.CrearColumnasHostAlbaran;
  function Col(const ACaption, ACampo: string; AAncho: Integer;
               AEditable: Boolean): TcxGridDBColumn;
  begin
    Result := CrearColumnaHostDocumento(tvLineasAlbaran, ACaption,
      ACampo, AAncho, AEditable, ScaleValue(USER_DEFAULT_SCREEN_DPI));
  end;
var
  ColCant, ColTipo, ColLinea, ColLote, ColCad: TcxGridDBColumn;
  ColPrecioSinIva, ColPrecioConIva, ColTotal: TcxGridDBColumn;
  ColImpIncl, ColSku: TcxGridDBColumn;
  bHayTrazables: Boolean;
  ds: TDataSet;
  Bm: TBookmark;
  PropiedadesCheck: TcxCheckBoxProperties;
  ActivacionLotes: TActivacionTrazabilidad;
begin
  // Columnas propias del albaran tras el ClearItems del contrato.
  ColLinea := Col(SCaptionColumnaPedidoLinea, 'LINEA_ALBLIN', 60, False);
  if (FModoEntradaSel = mcsAuto) and ReagpEnUso(ParametrosApp) and
     EmpresaTrufaEnDocumento(ConexionPrincipal, dsTablaG.DataSet,
       'CODIGO_EMP_ALB') then
  begin
    ColSku := tvLineasAlbaran.GetColumnByFieldName('CODIGO_UNIDAD_ALBLIN');
    if not Assigned(ColSku) then
      ColSku := Col('SKU', 'CODIGO_UNIDAD_ALBLIN', 180, False);
    ColSku.Caption := 'SKU';
    ColSku.Width := ScaleValue(180);
    ColSku.Options.Editing := False;
    ColSku.Visible := True;
    ColSku.VisibleForCustomization := True;
  end;
  Col(SCaptionColumnaPedidoDescripcion,
    'DESCRIPCION_ARTICULO_ALBLIN', 220, False);
  Col(SCaptionPropiedadesArticuloDocumento,
    'PROPIEDADES_ARTICULO', 300, False).Visible := False;
  ColCant := Col(SCaptionColCantidad, 'CANTIDAD_ALBLIN', 80,
                 FModoEntradaSel <> mcsTallasHorPed);
  ColTipo := Col('', 'TIPO_CANTIDAD_ARTICULO_ALBLIN', 20, False);
  ColTipo.Visible := False;
  ColTipo.VisibleForCustomization := False;
  // Decimales de la cantidad segun la unidad de la linea (metros...).
  VincularCantidadGrid(ColCant, ColTipo, UnidadesMedida);
  ColPrecioSinIva := Col(
    SCaptionColumnaPedidoPrecioSinIva,
    'PRECIO_VENTA_SIVA_ARTICULO_ALBLIN', 90, True);
  ColPrecioConIva := Col(
    SCaptionColumnaPedidoPrecioConIva,
    'PRECIO_VENTA_CIVA_ARTICULO_ALBLIN', 90, True);
  FormatearColumnaMonetaria(Col(SCaptionColumnaPedidoPrecioSalida,
    'PRECIO_SALIDA_ALBLIN', 95, True));
  VincularPorcentajeDescuentoVenta(Col(SCaptionColumnaPedidoPorcentajeDto,
    'PORCENTAJE_DTO_ALBLIN', 65, True));
  VincularImporteDescuentoVenta(Col(SCaptionColumnaPedidoImporteDto,
    'PRECIO_DTO_ALBLIN', 90, True), 'ALBLIN');
  Col(SCaptionColumnaPedidoTarifa, 'CODIGO_TAR_ALBLIN',
    ScaleValue(118), False);
  ColImpIncl := Col(SCaptionColumnaPedidoImpuestosIncluidos,
    'ESIMP_INCL_TARIFA_ALBLIN', 75, False);
  ColImpIncl.PropertiesClass := TcxCheckBoxProperties;
  PropiedadesCheck := TcxCheckBoxProperties(ColImpIncl.Properties);
  PropiedadesCheck.ReadOnly := True;
  PropiedadesCheck.ValueChecked := 'S';
  PropiedadesCheck.ValueUnchecked := 'N';
  ColTotal := Col(SCaptionColumnaPedidoTotal, 'TOTAL_ALBLIN', 95, False);
  Col(SCaptionColumnaPedidoAlmacen, 'CODIGO_ALMACEN_ALBLIN', 75, True);
  ColLote := Col(SCaptionColumnaAlbaranLote, 'LOTE_ALBLIN',
    ScaleValue(156), True);
  tvLineasAlbaran.OptionsBehavior.CellHints := True;
  ColCad := Col(SCaptionColumnaAlbaranCaducidad,
    'FECHA_CADUCIDAD_ALBLIN', 90, True);
  Col(SCaptionColumnaAlbaranFacturada, 'ESFACTURADA_ALBLIN', 60, False);
  Col(SColReferenciaDevolucion, 'REFERENCIA_DEVOLUCION',
    ScaleValue(175), False);
  Col(SColExcesoDevolucion, 'EXCESO_ALBLIN', ScaleValue(108), False);
  Col(SColAutorizaExceso, 'AUTORIZA_EXCESO_ALBLIN', ScaleValue(148), False);
  FormatearColumnaMonetaria(ColPrecioSinIva);
  FormatearColumnaMonetaria(ColPrecioConIva);
  VincularPreciosVentaGrid(ColPrecioSinIva, ColPrecioConIva, 'ALBLIN',
    dmmAlbaranes.unqryTablaG, FContextoVentas.ResolverArticulos);
  FormatearColumnaMonetaria(ColTotal);
  // Lote / caducidad solo aplican a articulos trazables y el DM los
  // limpia en el resto: se muestran unicamente si alguna linea del
  // albaran trae valor (siguen disponibles en la personalizacion).
  bHayTrazables := False;
  ds := dmmAlbaranes.unqryAlbaranesLineas;
  if ds.Active and (not ds.IsEmpty) and
     (ds.FindField('LOTE_ALBLIN') <> nil) then
  begin
    Bm := ds.GetBookmark;
    ds.DisableControls;
    try
      ds.First;
      while (not ds.Eof) and (not bHayTrazables) do
      begin
        if (Trim(ds.FieldByName('LOTE_ALBLIN').AsString) <> '') or
           (not ds.FieldByName('FECHA_CADUCIDAD_ALBLIN').IsNull) then
          bHayTrazables := True;
        ds.Next;
      end;
      if ds.BookmarkValid(Bm) then
        ds.GotoBookmark(Bm);
    finally
      ds.EnableControls;
      ds.FreeBookmark(Bm);
    end;
  end;
  ColLote.Visible := bHayTrazables;
  ColCad.Visible := bHayTrazables;
  // F-LOTEC-016: con los interruptores, siempre visibles y con botón.
  if Assigned(ParametrosApp) then
  begin
    ActivacionLotes := ActivacionVisualReposicion(ConexionPrincipal,
      ParametrosApp);
    if ReagpEnUso(ParametrosApp) and EmpresaTrufaEnDocumento(
      ConexionPrincipal, dsTablaG.DataSet, 'CODIGO_EMP_ALB') then
    begin
      ActivacionLotes.LotesSoloReposicion := not ActivacionLotes.Lotes;
      ActivacionLotes.Lotes := True;
    end;
    CrearColumnasLoteDocumento(tvLineasAlbaran, 'ALBLIN',
      ActivacionLotes,
      procedure
      begin
        ElegirLoteVenta;
      end);
  end;
  // Orden normal del documento: la LINEA delante del bloque de
  // articulo que creo el modo (las columnas del host nacen detras).
  ColLinea.Index := 0;
end;

function TfrmMtoAlbaranes.ElegirLoteDevolucion(AVentas: TDataSet): Boolean;
begin
  Result := False;
  if AVentas.IsEmpty then
    MessageDlg_fza(SAvisoSinLotesVendidosAlbaran, mtWarning, [mbOK], 0)
  else
  begin
    // FZ-ISSUE-2733. El buscador genera sus columnas desde el dataset.
    AVentas.FieldByName('SERIE').Visible := False;
    AVentas.FieldByName('NUMERO').Visible := False;
    AVentas.FieldByName('LINEA').DisplayLabel := SCaptionColumnaPedidoLinea;
    AVentas.FieldByName('LOTE').DisplayLabel := SCaptionColumnaAlbaranLote;
    AVentas.FieldByName('FECHA').DisplayLabel := SFechaMovimientosArticulo;
    AVentas.FieldByName('ALBARAN').DisplayLabel := SColDevolucionAlbaran;
    AVentas.FieldByName('PRECIO_SIN_IVA').DisplayLabel := SColDevolucionPrecio;
    AVentas.FieldByName('CADUCIDAD').DisplayLabel := SColDevolucionCaducidad;
    AVentas.FieldByName('VENDIDAS').DisplayLabel := SColDevolucionVendidas;
    AVentas.FieldByName('DEVUELTAS').DisplayLabel := SColDevolucionDevueltas;
    AVentas.FieldByName('PENDIENTES').DisplayLabel := SColDevolucionPendientes;
    Result := BusquedaVisual.EjecutarBusquedaDataSet(
      STituloLotesVendidosAlbaran, AVentas, 'frmMtoAlbVentaOrigen', Self);
  end;
end;

function TfrmMtoAlbaranes.ConfirmarCantidadDevolucion(
  const ASku, ALote: string; ACantidad, AVendidas, ADevueltas,
  APendientes: Double): Boolean;
const
  Formato = '0.######';
var
  Articulo, Texto: string;
  Autorizado: Boolean;
begin
  Articulo := ASku;
  if ALote <> '' then
    Articulo := Articulo + ' (' + SCaptionColumnaAlbaranLote +
      ' ' + ALote + ')';
  Autorizado := Assigned(Permisos) and Permisos.TienePermiso(
    PERMISO_ALBARAN_DEVOLVER_EXCESO,
    PermisoAusenteCodigo(PERMISO_ALBARAN_DEVOLVER_EXCESO));
  if Autorizado then
  begin
    if ACantidad = 1 then
      Texto := SPreguntaExcesoDevolucionUnidad
    else
      Texto := SPreguntaExcesoDevolucion;
  end
  else if ACantidad = 1 then
    Texto := SErrorPermisoExcesoDevolucionUnidad
  else
    Texto := SErrorPermisoExcesoDevolucion;
  Texto := Format(Texto, [Articulo, FormatFloat(Formato, AVendidas),
    FormatFloat(Formato, ADevueltas), FormatFloat(Formato, APendientes),
    FormatFloat(Formato, ACantidad)]);
  Result := False;
  if Autorizado then
    Result := MessageDlg_fza(Texto, mtWarning, [mbYes, mbNo],
      0, mbNo) = mrYes
  else
    MessageDlg_fza(Texto, mtWarning, [mbOK], 0);
end;

function TfrmMtoAlbaranes.ConfirmarPrecioDevolucion(
  const ASku, AAlbaran: string; AVenta, ADevolucion: Double): Boolean;
begin
  Result := MessageDlg_fza(Format(SPreguntaPrecioDevolucionAlbaran,
    [ASku, AAlbaran, FormatFloat('0.00###', AVenta),
     FormatFloat('0.00###', ADevolucion)]), mtWarning, [mbYes, mbNo],
    0, mbNo) = mrYes;
end;

procedure TfrmMtoAlbaranes.ElegirLoteVenta;
var
  Cabecera, Linea: TDataSet;
  Datos: TDatosTrufa;
  Consulta: TUniQuery;
  Sku: string;
  MostrarSelectorHabitual: Boolean;
begin
  Cabecera := dmmAlbaranes.unqryTablaG;
  Linea := dmmAlbaranes.unqryAlbaranesLineas;
  MostrarSelectorHabitual := True;
  if ReagpEnUso(ParametrosApp) and Linea.Active and not Linea.IsEmpty then
  begin
    Sku := Linea.FieldByName('CODIGO_UNIDAD_ALBLIN').AsString;
    Datos := TDatosTrufa.Create(ConexionPrincipal,
      Cabecera.FieldByName('CODIGO_EMP_ALB').AsString, IdentidadSesion.Usuario);
    try
      if Datos.EsSkuTrufa(Sku) and
         (Linea.FieldByName('CANTIDAD_ALBLIN').AsFloat < 0) then
      begin
        MostrarSelectorHabitual := False;
        Consulta := TUniQuery.Create(nil);
        try
          Datos.AbrirVentasParaDevolucion(Consulta,
            Cabecera.FieldByName('CODIGO_CLI_ALB').AsString, Sku);
          if Consulta.IsEmpty then
            MessageDlg_fza('Este cliente no tiene lotes vendidos de este SKU.',
              mtWarning, [mbOK], 0)
          else if BusquedaVisual.EjecutarBusquedaDataSet(
            'Lotes vendidos a este cliente', Consulta,
            'frmMtoAlbLoteDevolucion', Self) then
          begin
            if not (Linea.State in dsEditModes) then
              Linea.Edit;
            Linea.FieldByName('LOTE_ALBLIN').AsString :=
              Consulta.FieldByName('LOTE').AsString;
          end;
        finally
          Consulta.Free;
        end;
      end
      else if Datos.EsSkuTrufa(Sku) and not Datos.HayLotesParaVenta(Sku,
        Cabecera.FieldByName('CODIGO_ALM_ALB').AsString) then
      begin
        MostrarSelectorHabitual := False;
        MessageDlg_fza('Este artículo no tiene partidas disponibles ' +
          'para la venta en este almacén.', mtWarning, [mbOK], 0);
      end;
    finally
      Datos.Free;
    end;
  end;
  if MostrarSelectorHabitual and dmmAlbaranes.ElegirLoteLinea and
     Assigned(FLectorDocumento) then
    FLectorDocumento.PrepararLecturaTrasLote;
end;

procedure TfrmMtoAlbaranes.PulsarElegirLoteVenta(Sender: TObject);
begin
  LimpiarAvisoLineaRechazada;
  tvLineasAlbaran.Controller.EditingController.HideEdit(True);
  ElegirLoteVenta;
end;

function TfrmMtoAlbaranes.DevolucionTrufaPendienteDeLote(
  ALinea: TDataSet): Boolean;
var
  Datos: TDatosTrufa;
begin
  Result := False;
  if Assigned(FBotonElegirLote) and FBotonElegirLote.Visible and
     (ALinea.State in dsEditModes) and
     (ALinea.FieldByName('CANTIDAD_ALBLIN').AsFloat < 0) and
     (Trim(ALinea.FieldByName('LOTE_ALBLIN').AsString) = '') then
  begin
    Datos := TDatosTrufa.Create(ConexionPrincipal,
      dsTablaG.DataSet.FieldByName('CODIGO_EMP_ALB').AsString,
      IdentidadSesion.Usuario);
    try
      Result := Datos.EsSkuTrufa(
        ALinea.FieldByName('CODIGO_UNIDAD_ALBLIN').AsString);
    finally
      Datos.Free;
    end;
  end;
end;

procedure TfrmMtoAlbaranes.MostrarColumnasAtributoGlobalesAlb;
begin
  RotularDesgloseDocumento(tvLineasAlbaran, 'CODIGO_ART_ALBLIN',
    FContextoVentas.AtributosArticulos,
    CrearColumnasDocumentoLecturas(
      dmmAlbaranes.unqryTablaG.Connection));
end;

procedure TfrmMtoAlbaranes.cxgrdLineasAlbaranExit(Sender: TObject);
var
  Editor: TcxCustomEdit;
  bCancelando: Boolean;
begin
  inherited;
  // Al salir del grid hacia la cabecera, la linea vacia auto-anadida
  // (AsegurarPrimeraLineaAlbaran) se cancela: si quedara en dsInsert,//
  // cualquier Edit de la cabecera la postearia via CheckBrowseMode del
  // master-detail y chocaria con la guarda de linea sin articulo. La
  // linea con articulo se graba (FZ-ISSUE-202: el pie la acompana).
  Editor := nil;
  if Assigned(tvLineasAlbaran.Controller.EditingController) and
     tvLineasAlbaran.Controller.EditingController.IsEditing then
    Editor := tvLineasAlbaran.Controller.EditingController.Edit;
  if Editor is TcxCustomDropDownEdit then
    RestaurarEnterAsTabTemporal(Editor)
  else
    RestaurarEnterAsTabTemporal(Sender);
  if Assigned(dmmAlbaranes) then
  begin
    // FZ-ISSUE-430: hacia «Cancelar» no se acepta lo tecleado ni se
    // graba la linea; lo que no estaba grabado se descarta.
    bCancelando := Screen.ActiveControl = btnCancelar;
    if Editor <> nil then
      tvLineasAlbaran.Controller.EditingController.HideEdit(
        not bCancelando);
    if bCancelando then
      DescartarLineaAlCancelar(dmmAlbaranes.unqryAlbaranesLineas)
    // Antes de elegir el origen, un Post puede dejar en la rejilla una
    // devolución que la base de datos ha deshecho.
    // La impresión y el borrador validan en su propio clic. Si el
    // cambio de foco absorbe EAbort, no debe continuar la acción.
    else if (Screen.ActiveControl <> FBotonElegirLote) and
      (Screen.ActiveControl <> btnImprimir) and
      (Screen.ActiveControl <> btnFacturarTodo) and
      (Screen.ActiveControl <> btnFacturarSeleccionadas) and
      (Screen.ActiveControl <> btnFacturarPorFechas) and
      not ((Screen.ActiveControl = btnGrabar) and
        (dmmAlbaranes.unqryAlbaranesLineas.State in dsEditModes) and
        (dmmAlbaranes.unqryAlbaranesLineas.FieldByName(
          'CANTIDAD_ALBLIN').AsFloat < 0)) and
      not DevolucionTrufaPendienteDeLote(dmmAlbaranes.unqryAlbaranesLineas) then
      CerrarLineaAlSalirSinAviso(dmmAlbaranes.unqryAlbaranesLineas,
        btnBorrarLinea, ['CODIGO_ART_ALBLIN', 'CODIGO_UNIDAD_ALBLIN']);
  end;
end;

procedure TfrmMtoAlbaranes.SalirEdicionModoEntrada(Sender: TObject);
begin
  RestaurarEnterAsTabTemporal(Sender);
  if not (csDestroying in ComponentState) and HandleAllocated then
    PostMessage(Handle, WM_REVISAR_ENTER_AS_TAB_ALBARAN, 0, 0);
end;

procedure TfrmMtoAlbaranes.WMRevisarEnterAsTabAlbaran(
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

function TfrmMtoAlbaranes.LineasCancelables: TDataSet;
begin
  Result := nil;
  if Assigned(dmmAlbaranes) then
    Result := dmmAlbaranes.unqryAlbaranesLineas;
end;

function TfrmMtoAlbaranes.ContarHijosActivos: Integer;
begin
  Result := cBorradoConConfirmacionPropia;
end;

procedure TfrmMtoAlbaranes.CrearTablaPrincipal;
begin
  InicializarDocumento(
    CrearConfiguracionDocumento(tdAlbaran, sdVenta));
  AsignarVistaLineasDocumento(tvLineasAlbaran);
  inherited;
  dmmAlbaranes := TdmAlbaranes(AsegurarDataModuleDocumento(
    Self, tdmDataModule, TdmAlbaranes));
  dmmAlbaranes.PermisosDevolucion := Permisos;
  dmmAlbaranes.OnElegirLoteDevolucion := ElegirLoteDevolucion;
  dmmAlbaranes.OnConfirmarCantidadDevolucion := ConfirmarCantidadDevolucion;
  dmmAlbaranes.OnConfirmarPrecioDevolucion := ConfirmarPrecioDevolucion;
  CrearContextoVentasPantalla(
    dmmAlbaranes.unqryTablaG.Connection,
    ParametrosCaja,
    CrearServiciosSqlVentasPantalla(
      Self.Name,
      PerfilesLectura,
      PerfilesEscritura,
      RegistroLog),
    FContextoVentas);
  ConfigurarTablaPrincipalDocumento(
    dmmAlbaranes, dsTablaG, tvLineasAlbaran,
    dmmAlbaranes.dsAlbaranesLineas,
    [dmmAlbaranes.unqryAlbaranesLineas,
     dmmAlbaranes.unqryFacturas,
     dmmAlbaranes.unqryMovimientosAlb],
    pkFieldName, 'SERIE_ALB;NUMERO_ALB');
  cxgrdLineasAlbaran.OnEnter := cxgrdLineasAlbaranEnter;
  cxgrdLineasAlbaran.OnExit := cxgrdLineasAlbaranExit;
  tvFacturas.DataController.DataSource      := dmmAlbaranes.dsFacturas;
  tvMovimientos.DataController.DataSource   := dmmAlbaranes.dsMovimientosAlb;
  if not PuedeVerCostes(Permisos) then
    RestringirColumnas([
      tvMovimientos.GetColumnByFieldName('PRECIO_MEDIO_MOV'),
      tvMovimientos.GetColumnByFieldName('TOTAL_COSTE_MOV')]);
  cbbTotalesFORMA_PAGO_ALB.Properties.ListSource := dmmAlbaranes.dsFormasPago;
  cbbCODIGO_VENDEDOR_ALB.Properties.ListSource := dmmAlbaranes.dsVendedores;
  DesactivarEnterAsTabEnCombo(btnCODIGO_EMP_ALB);
  VincularEmpresaDocumento(btnCODIGO_EMP_ALB,
    dmmAlbaranes.CrearListaEmpresasCabecera);
  ConfigurarBotonBusquedaDesplegable(btnCODIGO_EMP_ALB,
    btnCODIGO_EMP_ALBPropertiesButtonClick);
  VincularAlmacenCabecera(cbbCODIGO_ALM_ALB, btnCODIGO_EMP_ALB,
    dmmAlbaranes.CrearListaAlmacenesCabecera);
  cbbTarifaAlbaran.Properties.ListSource := dmmAlbaranes.dsTarifas;
  DesactivarEnterAsTabEnCombo(cbbCODIGO_ALM_ALB);
  DesactivarEnterAsTabEnCombo(cbbTarifaAlbaran);
  AsegurarAperturaConRaton(cbbTarifaAlbaran);
  // Total de prendas (pestana Totales): se recalcula tras cada Post/Delete
  // de linea y al navegar entre albaranes. Se conservan los handlers
  // originales (los que trae el DM) encadenandolos desde los hooks.
  FOldLineasAfterPost   := dmmAlbaranes.unqryAlbaranesLineas.AfterPost;
  FOldLineasAfterDelete := dmmAlbaranes.unqryAlbaranesLineas.AfterDelete;
  FOldLineasDataChange  := dmmAlbaranes.dsAlbaranesLineas.OnDataChange;
  dmmAlbaranes.unqryAlbaranesLineas.AfterPost   := unqryLineasAfterPostHook;
  dmmAlbaranes.unqryAlbaranesLineas.AfterDelete := unqryLineasAfterDeleteHook;
  dmmAlbaranes.dsAlbaranesLineas.OnDataChange := dsLineasDataChangeHook;
  dsTablaG.OnDataChange := dsTablaGDataChangeHook;
  ActualizarDesgloseRecargo;
  ActualizarColumnasOpcionalesLinea;
  ActualizarLabelPrendas;
  // Primera construccion del contrato al abrir la pantalla: sin ella,// hasta
  // entrar en el grid se veian las columnas del dfm.
  if dmmAlbaranes.unqryAlbaranesLineas.Active then
    ConstruirModoEntrada;
  if FLectorDocumento = nil then
  begin
    ConfigurarLectorDocumento;
    ConfigurarTrazabilidadVenta;
  end;
end;

procedure TfrmMtoAlbaranes.ActualizarLabelPrendas;
begin
  if Assigned(dmmAlbaranes) then
    lblTotalPrendasAlb.Caption := TextoTotalPrendasDocumento(
      dmmAlbaranes.unqryTablaG, dmmAlbaranes.TotalPrendasAlbaran, '#,##0.######')
  else
    lblTotalPrendasAlb.Caption := '0';
end;

procedure TfrmMtoAlbaranes.ActualizarColumnasOpcionalesLinea;
var
  ds: TDataSet;
  sArticulo: string;
  Configuracion: TConfiguracionArticuloAlbaranVenta;

  procedure PonerVisibleCampo(const ACampo: string; AVisible: Boolean);
  var
    Col: TcxGridDBColumn;
  begin
    Col := tvLineasAlbaran.GetColumnByFieldName(ACampo);
    if Col <> nil then
      Col.Visible := AVisible;
  end;

begin
  // Con el contrato construido, las columnas del dfm que esta rutina
  // muestra/oculta han muerto en el ClearItems: las gestiona el modo.
  if not FColsModoConstruido then
  begin
  sArticulo := '';
  Configuracion := Default(TConfiguracionArticuloAlbaranVenta);
  if (dmmAlbaranes <> nil) and
     Assigned(dmmAlbaranes.unqryAlbaranesLineas) then
  begin
    ds := dmmAlbaranes.unqryAlbaranesLineas;
    if ds.Active and (not ds.IsEmpty) and
       (ds.FindField('CODIGO_ART_ALBLIN') <> nil) then
      sArticulo := Trim(ds.FieldByName('CODIGO_ART_ALBLIN').AsString);
  end;
  if sArticulo <> '' then
    Configuracion := FContextoVentas.EntradaArticulos.
      LeerConfiguracionArticulo(sArticulo);
  PonerVisibleCampo('LOTE_ALBLIN', Configuracion.EsTrazable);
  PonerVisibleCampo(
    'FECHA_CADUCIDAD_ALBLIN',
    Configuracion.EsTrazable);
  PonerVisibleCampo(
    'CODIGO_UNIDAD_ALBLIN',
    Configuracion.EsVariacion or (Configuracion.NumeroSkus > 1));
  PonerVisibleCampo('DESCRIPCION_VARIACION_ALBLIN',
    Configuracion.EsVariacion or (Configuracion.NumeroSkus > 1));
  PonerVisibleCampo('CODIGO_ALMACEN_ALBLIN', False);
  end;
end;

procedure TfrmMtoAlbaranes.unqryLineasAfterPostHook(DataSet: TDataSet);
begin
  if Assigned(FOldLineasAfterPost) then
    FOldLineasAfterPost(DataSet);
  ActualizarLabelPrendas;
end;

procedure TfrmMtoAlbaranes.unqryLineasAfterDeleteHook(DataSet: TDataSet);
begin
  if Assigned(FOldLineasAfterDelete) then
    FOldLineasAfterDelete(DataSet);
  ActualizarLabelPrendas;
end;

procedure TfrmMtoAlbaranes.ActualizarDesgloseRecargo;
begin
  MostrarRecargoDocumento(dsTablaG.DataSet, 'ALB',
    [lblTotalesTotalRe, lblTotalesPorRe,
     spnTotalesPORCENTAJE_REN_ALB, curTotalesTOTAL_REN_ALB,
     spnTotalesPORCENTAJE_RER_ALB, curTotalesTOTAL_RER_ALB,
     spnTotalesPORCENTAJE_RES_ALB, curTotalesTOTAL_RES_ALB,
     spnTotalesPORCENTAJE_REE_ALB, curTotalesTOTAL_REE_ALB]);
end;

procedure TfrmMtoAlbaranes.dsTablaGDataChangeHook(Sender: TObject;
                                                   Field: TField);
begin
  if (Field = nil) or SameText(Field.FieldName, 'CODIGO_EMP_ALB') then
    ActualizarEnvases;
  ActualizarDesgloseRecargo;
  if (Field = nil) and Assigned(dmmAlbaranes) and
     dmmAlbaranes.unqryTablaG.Active and
     (not dmmAlbaranes.unqryTablaG.IsEmpty) then
    dmmAlbaranes.RefrescarAlmacenes(
      dmmAlbaranes.unqryTablaG.FieldByName('CODIGO_EMP_ALB').AsString);
  if Field = nil then
    ActualizarLabelPrendas;
  // Construye o desempaqueta el modo tras cambiar de albaran.
  if Assigned(dmmAlbaranes) then
    ActualizarModoEntradaAlNavegarDocumento(
      Field, dmmAlbaranes.unqryAlbaranesLineas,
      dsTablaG, FColsModoConstruido, FModoEntradaSel, False,
      ConstruirModoEntrada,
      dmmAlbaranes.DesempaquetarAtributosLineas);
end;

procedure TfrmMtoAlbaranes.dsLineasDataChangeHook(Sender: TObject;
                                                   Field: TField);
begin
  if Assigned(FOldLineasDataChange) then
    FOldLineasDataChange(Sender, Field);
  if (Field = nil) or SameText(Field.FieldName, 'CODIGO_ART_ALBLIN') or
     SameText(Field.FieldName, 'CODIGO_UNIDAD_ALBLIN') then
    ActualizarColumnasOpcionalesLinea;
end;

procedure TfrmMtoAlbaranes.ActualizarEnvases;
begin
  if Assigned(FEnvases) then
    FEnvases.Visible := ReagpEnUso(ParametrosApp) and
      Assigned(dsTablaG.DataSet) and dsTablaG.DataSet.Active and
      EmpresaTrufa(ConexionPrincipal,
        dsTablaG.DataSet.FieldByName('CODIGO_EMP_ALB').AsString);
  if Assigned(FBotonElegirLote) and Assigned(FEnvases) then
    FBotonElegirLote.Visible := FEnvases.Visible;
end;

procedure TfrmMtoAlbaranes.LeerEnvases(Sender: TObject);
var
  Texto: string;
begin
  try
    ExigirAlbaranListoParaLeerEnvases;
    Texto := '';
    if InputQuery(SExpedicionMateriasPrimas,
      'Lea el envase o indique varios separados por espacios', Texto) then
      ServirEnvases(Texto);
  except
    on E: EValidacionBBDD do
      MessageDlg_fza(Self, E.Message, mtWarning, [mbOK], 0);
  end;
end;

procedure TfrmMtoAlbaranes.ExigirAlbaranListoParaLeerEnvases;
var
  Cabecera, Lineas: TDataSet;
begin
  Cabecera := dsTablaG.DataSet;
  Lineas := dmmAlbaranes.unqryAlbaranesLineas;
  if Cabecera.IsEmpty or (Cabecera.State in dsEditModes) or
     dmmAlbaranes.unqryTablaG.Connection.InTransaction then
    raise EValidacionBBDD.Create('Grabe el albarán antes de leer envases');
  if (Lineas.State = dsInsert) and not LineaDocumentoConArticulo(Lineas,
    ['CODIGO_ART_ALBLIN', 'CODIGO_UNIDAD_ALBLIN']) then
    Lineas.Cancel;
  if Lineas.State in dsEditModes then
    raise EValidacionBBDD.Create('Termine la edición antes de leer envases');
end;

procedure TfrmMtoAlbaranes.ServirEnvases(const ATexto: string);
var
  Cab, Lin: TDataSet;
  Conexion: TUniConnection;
  Datos: TDatosTrufa;
  Parte: TEnvaseTrufa;
  Partes: TArray<TEnvaseTrufa>;
  Id, Mensaje: string;
  Leidos: TDictionary<string, Byte>;
  EscrituraIniciada: Boolean;
  Lecturas: TArray<string>;
  Articulo: TResultadoArticuloAlbaranVenta;
  FechaTarifa: TDateTime;
begin
  ComprobarPermisoGrabar;
  Lecturas := UpperCase(ATexto).Split([' ', #9, #10, #13],
    TStringSplitOptions.ExcludeEmpty);
  if Length(Lecturas) > 0 then
  try
    Leidos := TDictionary<string, Byte>.Create;
    try
      for Id in Lecturas do
        if not Leidos.TryAdd(Id, 0) then
          raise EValidacionBBDD.CreateFmt('Envase repetido: %s', [Id]);
    finally
      Leidos.Free;
    end;
    ExigirAlbaranListoParaLeerEnvases;
    Cab := dsTablaG.DataSet;
    Lin := dmmAlbaranes.unqryAlbaranesLineas;
    Conexion := dmmAlbaranes.unqryTablaG.Connection as TUniConnection;
    Datos := TDatosTrufa.Create(Conexion,
      Cab.FieldByName('CODIGO_EMP_ALB').AsString, IdentidadSesion.Usuario);
    try
      for Id in Lecturas do
        Datos.Envases(Id);
      if UpperCase(ATexto).Contains('MX-') and
         (MessageDlg('La lectura incluye un envase mixto. Se servirán todos ' +
           'sus orígenes juntos, con una línea por lote. Si un origen se ' +
           've afectado, revise el envase entero. Compruebe que el cliente ' +
           'admite varios orígenes.' + sLineBreak + sLineBreak +
           '¿Añadir la lectura al albarán?', mtWarning, [mbYes, mbNo], 0,
           mbNo) <> mrYes) then
        Abort;
      Lin.DisableControls;
      try
      EscrituraIniciada := False;
      Conexion.StartTransaction;
      try
        // Validar el conjunto completo antes de insertar la primera línea.
        for Id in Lecturas do
          Partes := Partes + Datos.Envases(Id);
        for Parte in Partes do
          if Parte.Almacen <> Cab.FieldByName('CODIGO_ALM_ALB').AsString then
            raise EValidacionBBDD.CreateFmt('El envase %s pertenece a otro almacén',
              [Parte.Id]);
        dmmAlbaranes.ComprobarCambiosConcurrentes;
        for Parte in Partes do
        begin
          Articulo := ResolverAplicacionArticuloAlbaran(Parte.Sku);
          if not Articulo.Preparado then
            raise EValidacionBBDD.Create(Articulo.Mensaje);
          FechaTarifa := Cab.FieldByName('FECHA_ALB').AsDateTime;
          Articulo.Precio := FContextoVentas.ResolverArticulos.ResolverPrecio(
            Articulo.Datos.CodigoArticulo, Parte.Sku, Articulo.CodigoTarifa,
            FechaTarifa);
          Articulo.Datos.RequiereSku := False;
          EscrituraIniciada := True;
          Lin.Append;
          AplicarDatosArticuloLinea(Lin, Articulo);
          AplicarPrecioArticuloLinea(Lin, Articulo);
          Lin.FieldByName('CODIGO_UNIDAD_ALBLIN').AsString := Parte.Sku;
          Lin.FieldByName('LOTE_ALBLIN').AsString := Parte.Lote;
          Lin.FieldByName('CANTIDAD_ALBLIN').AsFloat := Parte.Neto;
          Lin.FieldByName('ID_ENVASE_ALBLIN').AsString := Parte.Id;
          Lin.Post;
        end;
        for Id in Lecturas do
          Datos.VerificarEntrega(Id, Cab.FieldByName('SERIE_ALB').AsString,
            Cab.FieldByName('NUMERO_ALB').AsString);
        Conexion.Commit;
      except
        if Conexion.InTransaction then
          Conexion.Rollback;
        if EscrituraIniciada then
        begin
          Lin.Cancel;
          Cab.Cancel;
          dmmAlbaranes.RefrescarTablaPrincipal;
        end;
        raise;
      end;
      finally
        Lin.EnableControls;
      end;
    finally
      Datos.Free;
    end;
  except
    on E: EUniError do
      if ObtenerMensajeValidacionBBDD(E.ErrorCode, E.Message, Mensaje) then
        MessageDlg_fza(Self, Mensaje, mtWarning, [mbOK], 0)
      else
        raise;
    on E: EValidacionBBDD do
      MessageDlg_fza(Self, E.Message, mtWarning, [mbOK], 0);
  end;
end;

procedure TfrmMtoAlbaranes.FormCreate(Sender: TObject);
var
  colFact: TcxGridDBColumn;
  stFact: TcxStyle;
begin
  inherited;
  btnCancelar.OnClick := CancelarTrasGrabarAlbaran;
  if ReagpEnUso(ParametrosApp) then
  begin
    FEnvases := TcxButton.Create(Self);
    FEnvases.Parent := tsLineasAlbaran;
    FEnvases.Align := alTop;
    FEnvases.Height := ScaleValue(32);
    FEnvases.Caption := SLeerEnvasesMateriasPrimas;
    FEnvases.OnClick := LeerEnvases;
    FBotonElegirLote := TcxButton.Create(Self);
    FBotonElegirLote.Parent := pnlBotonesAcciones;
    FBotonElegirLote.SetBounds(ScaleValue(830), ScaleValue(6),
      ScaleValue(104), ScaleValue(28));
    FBotonElegirLote.Caption := SCaptionElegirLoteVenta;
    FBotonElegirLote.OnClick := PulsarElegirLoteVenta;
    ActualizarEnvases;
  end;
  actGrabarRegistro.OnExecute := GrabarAlbaranExecute;
  // Contrato de entrada ColumnSKUcxGrid: Auto por defecto (resuelve a
  // desglose); F1 cicla los modos con las lineas a la vista.
  FModoEntradaSel := mcsAuto;
  FColsModoConstruido := False;
  // Cantidad con decimales segun la unidad de cada linea (telas por metros...).
  VincularCantidadGrid(
    tvLineasAlbaran.GetColumnByFieldName('CANTIDAD_ALBLIN'),
    tvLineasAlbaran.GetColumnByFieldName(
      'TIPO_CANTIDAD_ARTICULO_ALBLIN'),
    UnidadesMedida);
  ConfigurarColumnaBusquedaDocumento(
    tvLineasAlbaran, 'CODIGO_UNIDAD_ALBLIN',
    cxgrdcArtAlbSkuPropertiesButtonClick,
    cxgrdcArtAlbSkuPropertiesValidate);
  // Resaltar la columna ESFACTURADA_ALBLIN cuando exista (S/N).
  colFact := tvLineasAlbaran.GetColumnByFieldName('ESFACTURADA_ALBLIN');
  if colFact <> nil then
  begin
    stFact := TcxStyle.Create(Self);
    stFact.AssignedValues := [svColor];
    stFact.Color := $00C4E1FF;
    colFact.Styles.Content := stFact;
  end;
  ActualizarColumnasOpcionalesLinea;
end;

procedure TfrmMtoAlbaranes.btnNuevoClick(Sender: TObject);
begin
  inherited;
  pcCab.ActivePage    := tsCabecera;
  pcAlbaran.ActivePage := tsLineasAlbaran;
end;

procedure TfrmMtoAlbaranes.GrabarAlbaranExecute(Sender: TObject);
begin
  actGrabarRegistroUpdate(actGrabarRegistro);
  if actGrabarRegistro.Enabled then
    btnGrabarClick(Sender);
end;

procedure TfrmMtoAlbaranes.btnGrabarClick(Sender: TObject);
var
  sLineasCero: string;
  sLineasSinSku: string;
  Linea: TDataSet;
begin
  LimpiarAvisoLineaRechazada;
  FReleerTrasRechazo := True;
  Linea := dmmAlbaranes.unqryAlbaranesLineas;
  // F12 no cambia el foco: aceptar primero la celda activa, como al
  // pulsar Grabar, antes de validar y guardar todos los datasets.
  tvLineasAlbaran.Controller.EditingController.HideEdit(True);
  DescartarAltaVaciaDocumento(tvLineasAlbaran,
    Linea, 'ALBLIN');
  if DevolucionTrufaPendienteDeLote(Linea) then
  begin
    ElegirLoteVenta;
    if Trim(Linea.FieldByName('LOTE_ALBLIN').AsString) = '' then
      Abort;
  end;
  // Aviso: lineas con articulo y cantidad 0 (FZ-ISSUE-206). Solo en
  // Desglose y SKU: en tallas una celda vacia es una cantidad 0 normal.
  ConfirmarEdicionConStock(Linea);
  sLineasCero := '';
  if FModoEntradaSel in [mcsAuto, mcsSku] then
    sLineasCero := LineasConCantidadCero(
      dmmAlbaranes.unqryAlbaranesLineas, 'ALBLIN');
  // Aviso: lineas con articulo con variaciones y sin SKU asignado
  // (no mueven stock).
  sLineasSinSku := LineasSinSkuRequerido(
    FContextoVentas.ValidadorArticulos,
    dmmAlbaranes.unqryAlbaranesLineas, 'ALBLIN');
  if ((sLineasCero = '') or
      (MessageDlg_fza(Format(SPreguntaGrabarAlbaranVentaCantidadCero,
                  [sLineasCero]),
                  mtWarning, [mbYes, mbNo], 0) = mrYes)) and
     ((sLineasSinSku = '') or
      (MessageDlg_fza(Format(SPreguntaGrabarAlbaranVentaSinSku,
                  [sLineasSinSku]),
                  mtWarning, [mbYes, mbNo], 0) = mrYes)) then
  begin
    inherited;
    FReleerTrasRechazo := False;
  end;
end;

procedure TfrmMtoAlbaranes.CancelarTrasGrabarAlbaran(Sender: TObject);
begin
  btnCancelarClick(Sender);
  if FReleerTrasRechazo and Assigned(dmmAlbaranes) and
     dmmAlbaranes.unqryTablaG.Active and
     (dmmAlbaranes.unqryTablaG.State = dsBrowse) then
  begin
    dmmAlbaranes.RefrescarTablaPrincipal;
    FReleerTrasRechazo := False;
  end;
end;

procedure TfrmMtoAlbaranes.btnCODIGO_EMP_ALBPropertiesButtonClick(
  Sender: TObject; AButtonIndex: Integer);
begin
  if (AButtonIndex = 1) and Assigned(dmmAlbaranes) then
  begin
    FBuscandoDatosCabecera := True;
    try
      if BusquedaVisual.EjecutarBusqueda(
        ConexionPrincipal,
        STituloBuscarEmpresasAlbaran,
           dmmAlbaranes.unqryEmpDataAlb,
           'frmMtoEmpFacSearch',
           Self) then
      begin
        dmmAlbaranes.CopiarEmpresaaAlbaran(dmmAlbaranes.unqryEmpDataAlb);
        dmmAlbaranes.RefrescarAlmacenes(
          dmmAlbaranes.unqryEmpDataAlb.FieldByName(
            'CODIGO_EMP_EMP').AsString);
      end;
    finally
      FBuscandoDatosCabecera := False;
    end;
  end;
end;

procedure TfrmMtoAlbaranes.btnCODIGO_CLI_ALBPropertiesButtonClick(
  Sender: TObject; AButtonIndex: Integer);
begin
  if Assigned(dmmAlbaranes) then
  begin
    FBuscandoDatosCabecera := True;
    try
      if BusquedaVisual.EjecutarBusqueda(
        ConexionPrincipal,
        STituloBuscarClientesAlbaran,
           dmmAlbaranes.unqryCliDataAlb,
           'frmMtoCliFacSearch',
           Self) then
      begin
        dmmAlbaranes.CopiarClienteaAlbaran(dmmAlbaranes.unqryCliDataAlb);
      end;
    finally
      FBuscandoDatosCabecera := False;
    end;
  end;
end;

procedure TfrmMtoAlbaranes.btnCODIGO_EMP_ALBPropertiesEditValueChanged(
  Sender: TObject);
var
  e: TcxCustomEdit;
  sCodigo: string;
begin
  inherited;
  if (not FBuscandoDatosCabecera) and Assigned(dmmAlbaranes) and
     Assigned(dsTablaG.DataSet) and dsTablaG.DataSet.Active and
     (dsTablaG.DataSet.State in dsEditModes) and
     (Sender is TcxCustomEdit) then
  begin
    e := Sender as TcxCustomEdit;
    sCodigo := Trim(VarToStr(e.EditingValue));
    if (sCodigo <> '') and (sCodigo <> '0') then
    begin
      FBuscandoDatosCabecera := True;
      try
        dmmAlbaranes.BuscarEmpresa(sCodigo);
        dmmAlbaranes.RefrescarAlmacenes(sCodigo);
      finally
        FBuscandoDatosCabecera := False;
      end;
    end;
  end;
end;

procedure TfrmMtoAlbaranes.DesactivarEnterAsTabEnCombo(
  AComp: TcxDBLookupComboBox);
begin
  AComp.OnEnter := DesactivarEnterAsTabTemporal;
  AComp.OnExit  := RestaurarEnterAsTabTemporal;
  AComp.Properties.OnInitPopup := DesactivarEnterAsTabTemporal;
  AComp.Properties.OnCloseUp   := RestaurarEnterAsTabTemporal;
  AComp.Properties.PostPopupValueOnTab := True;
end;

procedure TfrmMtoAlbaranes.cbbTarifaAlbaranPropertiesChange(
  Sender: TObject);
var
  Editor: TcxCustomEdit;
  sTarifa: string;
begin
  inherited;
  if Assigned(dmmAlbaranes) and Assigned(dsTablaG.DataSet) and
     dsTablaG.DataSet.Active and
     (dsTablaG.DataSet.State in dsEditModes) then
  begin
    Editor := Sender as TcxCustomEdit;
    sTarifa := Trim(VarToStr(Editor.EditingValue));
    dmmAlbaranes.ActualizarImpuestosTarifaCabecera(sTarifa);
  end;
end;

procedure TfrmMtoAlbaranes.btnCODIGO_CLI_ALBPropertiesEditValueChanged(
  Sender: TObject);
var
  e: TcxCustomEdit;
  sCodigo: string;
begin
  inherited;
  if (not FBuscandoDatosCabecera) and Assigned(dmmAlbaranes) and
     Assigned(dsTablaG.DataSet) and dsTablaG.DataSet.Active and
     (dsTablaG.DataSet.State in dsEditModes) and
     (Sender is TcxCustomEdit) then
  begin
    e := Sender as TcxCustomEdit;
    sCodigo := Trim(VarToStr(e.EditingValue));
    if (sCodigo <> '') and (sCodigo <> '0') then
    begin
      FBuscandoDatosCabecera := True;
      try
        // Aviso al salir del campo; grabar lo impide igualmente (FZ-301)
        if not dmmAlbaranes.BuscarCliente(sCodigo) then
          TThread.ForceQueue(nil,
            procedure
            begin
              MessageDlg_fza(Format(SAvisoClienteAlbaranNoExiste,
                [sCodigo]), mtWarning, [mbOk], 0);
            end);
      finally
        FBuscandoDatosCabecera := False;
      end;
    end;
  end;
end;

procedure TfrmMtoAlbaranes.btnCODIGO_EMP_ALBKeyUp(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  inherited;
  if (Key = VK_RETURN) and (ssCtrl in Shift) then
  begin
    Key := 0;
    btnCODIGO_EMP_ALBPropertiesButtonClick(Sender, 1);
  end;
end;

procedure TfrmMtoAlbaranes.btnCODIGO_CLI_ALBKeyUp(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  inherited;
  if (Key = VK_RETURN) and (ssCtrl in Shift) then
  begin
    Key := 0;
    btnCODIGO_CLI_ALBPropertiesButtonClick(Sender, 0);
  end;
end;

procedure TfrmMtoAlbaranes.cxgrdcArtAlbPropertiesButtonClick(
  Sender: TObject; AButtonIndex: Integer);
var
  sCodigo: string;
begin
  inherited;
  sCodigo := BuscarArticuloAlbaran;
  if sCodigo <> '' then
    AplicarArticuloAlbaran(sCodigo);
end;

procedure TfrmMtoAlbaranes.cxgrdcArtAlbPropertiesValidate(Sender: TObject;
  var DisplayValue: Variant; var ErrorText: TCaption; var Error: Boolean);
var
  sCodigo: string;
begin
  inherited;
  if not Error then
  begin
    sCodigo := Trim(VarToStr(DisplayValue));
    if sCodigo <> '' then
    begin
      AplicarArticuloAlbaran(sCodigo);
      if Assigned(dmmAlbaranes) and
         dmmAlbaranes.unqryAlbaranesLineas.Active and
         (dmmAlbaranes.unqryAlbaranesLineas.
            FindField('CODIGO_ART_ALBLIN') <> nil) then
        DisplayValue := dmmAlbaranes.unqryAlbaranesLineas.
                          FieldByName('CODIGO_ART_ALBLIN').AsString;
    end;
  end;
end;

procedure TfrmMtoAlbaranes.cxgrdcArtAlbSkuPropertiesButtonClick(
  Sender: TObject; AButtonIndex: Integer);
var
  sArt: string;
  sSku: string;
begin
  sArt := ArticuloLineaActivaAlbaran;
  sSku := BuscarSkuAlbaran(sArt);
  if sSku <> '' then
    AplicarArticuloAlbaran(sSku);
end;

procedure TfrmMtoAlbaranes.cxgrdcArtAlbSkuPropertiesValidate(Sender: TObject;
  var DisplayValue: Variant; var ErrorText: TCaption; var Error: Boolean);
var
  sCodigo: string;
begin
  if not Error then
  begin
    sCodigo := Trim(VarToStr(DisplayValue));
    if sCodigo <> '' then
    begin
      AplicarArticuloAlbaran(sCodigo);
      if Assigned(dmmAlbaranes) and
         dmmAlbaranes.unqryAlbaranesLineas.Active and
         (dmmAlbaranes.unqryAlbaranesLineas.
            FindField('CODIGO_UNIDAD_ALBLIN') <> nil) then
        DisplayValue := dmmAlbaranes.unqryAlbaranesLineas.
                          FieldByName('CODIGO_UNIDAD_ALBLIN').AsString;
    end;
  end;
end;

procedure TfrmMtoAlbaranes.AsegurarCabeceraPersistidaParaLineas;
var
  oConfiguracion: TConfiguracionDocumento;
begin
  if not Assigned(dmmAlbaranes) then
    raise Exception.Create(SErrorAlbaranVentaNoInicializado)
  else
  begin
    oConfiguracion := ConfiguracionPersistenciaDocumento(
      SErrorCrearSeleccionarAlbaranAntesLineas);
    oConfiguracion.RecrearLineaVacia := True;
    GrabarCabeceraPorLineas(
      dmmAlbaranes.unqryTablaG,
      dmmAlbaranes.unqryAlbaranesLineas,
      oConfiguracion, nil);
  end;
end;

procedure TfrmMtoAlbaranes.AsegurarPrimeraLineaAlbaran;
var
  dsCab: TDataSet;
  dsLin: TDataSet;
  sNumero: string;
  sSerie: string;
begin
  if Assigned(dmmAlbaranes) then
  begin
    dsCab := dmmAlbaranes.unqryTablaG;
    dsLin := dmmAlbaranes.unqryAlbaranesLineas;
    if (dsCab <> nil) and (dsLin <> nil) and dsCab.Active and
       (not dsCab.IsEmpty or (dsCab.State in dsEditModes)) then
    begin
      AsegurarCabeceraPersistidaParaLineas;
      sNumero := Trim(dsCab.FieldByName('NUMERO_ALB').AsString);
      sSerie := Trim(dsCab.FieldByName('SERIE_ALB').AsString);
      if (sNumero <> '') and (sNumero <> '0') and (sSerie <> '') then
      begin
        if not dsLin.Active then
          dsLin.Open;
        if (FModoEntradaSel <> mcsTallasHorPed) and dsLin.IsEmpty and
           not (dsLin.State in dsEditModes) then
          dsLin.Append;
      end;
    end;
  end;
end;

procedure TfrmMtoAlbaranes.cxgrdLineasAlbaranEnter(Sender: TObject);
begin
  inherited;
  DesactivarEnterAsTabTemporal(Sender);
  AsegurarPrimeraLineaAlbaran;
  // Contrato de entrada: primera construccion al entrar en el grid
  // (las lineas ya estan abiertas como detail del albaran).
  if FModoEntrada = nil then
    ConstruirModoEntrada;
  if FModoEntrada <> nil then
    FModoEntrada.MostrarEditor;
end;

procedure TfrmMtoAlbaranes.btnAnadirLineaClick(Sender: TObject);
begin
  inherited;
  AsegurarCabeceraPersistidaParaLineas;
  // FZ-ISSUE-422: el foco debe acabar en la celda Articulo, como en los
  // documentos de compra. ShowEdit no quita el foco al boton: hay que
  // enfocar antes la rejilla (su OnEnter construye el modo de entrada).
  pcAlbaran.ActivePage := tsLineasAlbaran;
  if cxgrdLineasAlbaran.CanFocus then
    cxgrdLineasAlbaran.SetFocus;
  AnadirLineaDocumento(dmmAlbaranes.unqryAlbaranesLineas, FModoEntrada);
end;

procedure TfrmMtoAlbaranes.btnBorrarLineaClick(Sender: TObject);
begin
  inherited;
  BorrarLineaDocumento(dmmAlbaranes.unqryAlbaranesLineas, FModoEntrada,
    SPreguntaEliminarLineaAlbaranVenta, btnAnadirLineaClick);
end;

// Dialogo comun antes de crear el borrador de factura: serie (la del
// almacen del albaran), numero, fecha y forma de pago (la del albaran).
function TfrmMtoAlbaranes.SolicitarOpcionesFacturaAlbaran(
  out AOpciones: TOpcionesDocumento): Boolean;
var
  oConfig: TConfiguracionOpcionesDocumento;
  ds: TDataSet;
begin
  ds := dmmAlbaranes.unqryTablaG;
  oConfig := Default(TConfiguracionOpcionesDocumento);
  oConfig.Titulo := STituloFacturaAlbaranOpcionesDocumento;
  oConfig.Tipos := TiposFacturaDesdeAlbaran;
  oConfig.Propuesta.Empresa := ds.FieldByName('CODIGO_EMP_ALB').AsString;
  oConfig.Propuesta.Almacen := ds.FieldByName('CODIGO_ALM_ALB').AsString;
  oConfig.Propuesta.Tipo := 'FC';
  oConfig.Propuesta.Fecha := ds.FieldByName('FECHA_ALB').AsDateTime;
  if oConfig.Propuesta.Fecha = 0 then
    oConfig.Propuesta.Fecha := Date;
  oConfig.Propuesta.FormaPago := dmmAlbaranes.FormaPagoFacturaAlbaran(
    ds.FieldByName('SERIE_ALB').AsString,
    ds.FieldByName('NUMERO_ALB').AsString);
  // Empresa y almacen son los del albaran; el almacen no se muestra pero
  // decide la serie propuesta.
  oConfig.Visibles := [codEmpresa, codTipo, codSerie, codNumero, codFecha,
    codFormaPago];
  oConfig.Fijos := [codEmpresa];
  oConfig.PermiteNumeroManual := True;
  ConfigurarConsolidacionCreacion(oConfig, ParametrosApp);
  Result := (Trim(ds.FieldByName('NIF_CLIENTE_ALB').AsString) <> '') or
    (MessageDlg_fza(SPreguntaAlbaranClienteSinNif, mtWarning, [mbYes, mbNo],
      0, mbNo) = mrYes);
  if Result then
    Result := TfrmModalOpcionesDocumento.Solicitar(Self,
      CrearLectorOpcionesDocumentoUniDAC(ConexionPrincipal), oConfig,
      AOpciones);
end;

// FZ-ISSUE-3054. Rechazar el incremento de stock también cancela
// la acción que intentó publicar esa cantidad.
procedure TfrmMtoAlbaranes.CerrarLineaAntesDeAccion;
begin
  if Assigned(dmmAlbaranes) then
    CerrarLineaAlSalirRejilla(dmmAlbaranes.unqryAlbaranesLineas,
      ['CODIGO_ART_ALBLIN', 'CODIGO_UNIDAD_ALBLIN']);
end;

procedure TfrmMtoAlbaranes.btnFacturarSeleccionadasClick(Sender: TObject);
var
  ds: TDataSet;
  lst, Facturadas: TList<string>;
  sNumFac, sSerFac, sLinea, sFacturada: string;
  i, iLineaCol, iFactCol: Integer;
  rec: TcxCustomGridRecord;
  bContinuar: Boolean;
  oOpciones: TOpcionesDocumento;
begin
  inherited;
  CerrarLineaAntesDeAccion;
  if dsTablaG.State in dsEditModes then
    dsTablaG.DataSet.Post;
  ds := dmmAlbaranes.unqryAlbaranesLineas;
  bContinuar := ds.Active and (ds.RecordCount > 0);
  if not bContinuar then
  begin
    ShowMessage_fza(SErrorAlbaranVentaSinLineas)
  end;
  if bContinuar and
     (tvLineasAlbaran.Controller.SelectedRowCount = 0) then
  begin
    ShowMessage_fza(SAvisoSeleccionarLineasBorradorAlbaran);
    bContinuar := False;
  end;
  if bContinuar then
  begin
    lst := TList<string>.Create;
    Facturadas := nil;
    try
      Facturadas := TList<string>.Create;
      iLineaCol := -1;
      iFactCol  := -1;
      if tvLineasAlbaran.GetColumnByFieldName('LINEA_ALBLIN') <> nil then
        iLineaCol :=
          tvLineasAlbaran.GetColumnByFieldName('LINEA_ALBLIN').Index;
      if tvLineasAlbaran.GetColumnByFieldName('ESFACTURADA_ALBLIN') <> nil then
        iFactCol :=
          tvLineasAlbaran.GetColumnByFieldName('ESFACTURADA_ALBLIN').Index;
      if iLineaCol >= 0 then
      begin
        for i := 0 to tvLineasAlbaran.Controller.SelectedRowCount - 1 do
        begin
          rec := tvLineasAlbaran.Controller.SelectedRows[i];
          sLinea := VarToStr(rec.Values[iLineaCol]);
          if iFactCol >= 0 then
            sFacturada := VarToStr(rec.Values[iFactCol])
          else
            sFacturada := 'N';
          if (sLinea <> '') and (sFacturada <> 'S') then
            lst.Add(sLinea)
          else if sLinea <> '' then
            Facturadas.Add(sLinea);
        end;
      end;
      if lst.Count = 0 then
        ShowMessage_fza(dmmAlbaranes.AvisoFacturacion(Facturadas))
      else if (MessageDlg_fza(Format(
        SPreguntaGenerarBorradorLineasAlbaran, [lst.Count]),
        mtConfirmation, [mbYes, mbNo], 0) = mrYes) and
        SolicitarOpcionesFacturaAlbaran(oOpciones) then
      begin
        if dmmAlbaranes.CrearFacturaDesdeAlbaran(
          sNumFac, sSerFac, lst, oOpciones) then
        begin
          MostrarFacturaCreadaVcl(Self.Owner,
            CrearResolutorDestinoFacturaUniDAC(ConexionPrincipal),
            sSerFac, sNumFac, oOpciones.Almacen,
            oOpciones.ConsolidarAlCrear);
        end
        else
          ShowMessage_fza(SErrorCrearBorradorFactura);
      end;
    finally
      Facturadas.Free;
      FreeAndNil(lst);
    end;
  end;
end;

procedure TfrmMtoAlbaranes.btnFacturarTodoClick(Sender: TObject);
var
  sNumFac, sSerFac: string;
  oOpciones: TOpcionesDocumento;
begin
  inherited;
  CerrarLineaAntesDeAccion;
  if dsTablaG.State in dsEditModes then
    dsTablaG.DataSet.Post;
  if not dmmAlbaranes.unqryAlbaranesLineas.Active or
     (dmmAlbaranes.unqryAlbaranesLineas.RecordCount = 0) then
    ShowMessage_fza(SErrorAlbaranVentaSinLineas)
  else if SameText(dmmAlbaranes.unqryTablaG.FieldByName(
    'ESTADO_ALB').AsString, 'FACTURADO') then
    ShowMessage_fza(dmmAlbaranes.AvisoFacturacion)
  else if SameText(dmmAlbaranes.unqryTablaG.FieldByName(
    'ESTADO_ALB').AsString, 'CANCELADO') then
    ShowMessage_fza(SErrorAlbaranSinPendientesFacturacion)
  else if (MessageDlg_fza(SPreguntaGenerarBorradorTodoAlbaran,
    mtConfirmation, [mbYes, mbNo], 0) = mrYes) and
    SolicitarOpcionesFacturaAlbaran(oOpciones) then
  begin
    if dmmAlbaranes.CrearFacturaDesdeAlbaran(
      sNumFac, sSerFac, nil, oOpciones) then
    begin
      MostrarFacturaCreadaVcl(Self.Owner,
        CrearResolutorDestinoFacturaUniDAC(ConexionPrincipal),
        sSerFac, sNumFac, oOpciones.Almacen, oOpciones.ConsolidarAlCrear);
    end
    else
      ShowMessage_fza(SErrorCrearBorradorFactura);
  end;
end;

procedure TfrmMtoAlbaranes.btnFacturarPorFechasClick(Sender: TObject);
var
  form: TfrmModalFacturarAlbaranesFechas;
begin
  inherited;
  CerrarLineaAntesDeAccion;
  form := TfrmModalFacturarAlbaranesFechas.Create(Self);
  try
    form.dmmAlbaranes := dmmAlbaranes;
    if not dmmAlbaranes.unqryTablaG.IsEmpty then
      form.edtSerie.Text := dmmAlbaranes.unqryTablaG.FieldByName(
        'SERIE_ALB').AsString;
    form.ShowModal;
    dmmAlbaranes.unqryTablaG.Close;
    dmmAlbaranes.unqryTablaG.Open;
  finally
    FreeAndNil(form);
  end;
end;

procedure TfrmMtoAlbaranes.btnImprimirClick(Sender: TObject);
begin
  inherited;
  CerrarLineaAntesDeAccion;
  if PuedeImprimir and Assigned(dmmAlbaranes) then
  begin
    TfrmPrintDocumento.Ejecutar(Self, tdAlbaran, sdVenta,
      dmmAlbaranes.unqryTablaG, dmmAlbaranes.unqryAlbaranesLineas);
  end;
end;


// "Ir a documento" (Ctrl+May+A): salta al pedido de venta del que nace
// el albaran (SERIE_PED_ALB / NUMERO_PED_ALB). Si el albaran se creo a
// mano y no procede de ningun pedido, avisamos en lugar de abrir un Mto
// vacio.
procedure TfrmMtoAlbaranes.actIrDocumentoExecute(Sender: TObject);
begin
  inherited;
  if (dmmAlbaranes <> nil) and
     (not dmmAlbaranes.unqryTablaG.IsEmpty) then
    ShowMtoDocumentoDataSet(Self.Owner, 'Pedidos',
      dmmAlbaranes.unqryTablaG,
      'SERIE_PED_ALB', 'NUMERO_PED_ALB',
      SAvisoAlbaranSinPedidoVenta);
end;

procedure TfrmMtoAlbaranes.actIrFacturaCreadaUpdate(Sender: TObject);
begin
  if Assigned(dmmAlbaranes) and
     dmmAlbaranes.unqryFacturas.Active and
     (not dmmAlbaranes.unqryFacturas.IsEmpty) then
    actIrFacturaCreada.Enabled :=
      (Trim(dmmAlbaranes.unqryFacturas.
        FieldByName('SERIE_FAC').AsString) <> '') and
      (Trim(dmmAlbaranes.unqryFacturas.
        FieldByName('NUMERO_FAC').AsString) <> '')
  else
    actIrFacturaCreada.Enabled := False;
end;

procedure TfrmMtoAlbaranes.actIrFacturaCreadaExecute(Sender: TObject);
var
  sSerieFac, sNumeroFac: string;
  sCallFactura: string;
begin
  inherited;
  // Borrador de la fila seleccionada en la pestana Borradores, no el
  // de la cabecera: las lineas del albaran pueden estar repartidas
  // entre varios borradores.
  if (dmmAlbaranes <> nil) and
     dmmAlbaranes.unqryFacturas.Active and
     (not dmmAlbaranes.unqryFacturas.IsEmpty) then
  begin
    sSerieFac  := Trim(dmmAlbaranes.unqryFacturas.
                         FieldByName('SERIE_FAC').AsString);
    sNumeroFac := Trim(dmmAlbaranes.unqryFacturas.
                         FieldByName('NUMERO_FAC').AsString);
    if (sSerieFac <> '') and (sNumeroFac <> '') then
    begin
      sCallFactura := ResolverCallFactura(
        CrearResolutorDestinoFacturaUniDAC(ConexionPrincipal),
        sNumeroFac,
        sSerieFac);
      ShowMto(Self.Owner, sCallFactura, sNumeroFac + ',' + sSerieFac);
    end
    else
      ShowMessage_fza(SAvisoAlbaranSinBorrador);
  end;
end;

procedure TfrmMtoAlbaranes.PestanaActivada;
begin
  inherited;
  if Assigned(dmmAlbaranes) and
     PuedeRefrescarFicha(dmmAlbaranes.unqryAlbaranesLineas) and
     not dmmAlbaranes.unqryTablaG.UpdatesPending and
     not dmmAlbaranes.unqryAlbaranesLineas.UpdatesPending then
  begin
    dmmAlbaranes.unqryTablaG.RefreshRecord;
    if dmmAlbaranes.unqryAlbaranesLineas.Active then
      dmmAlbaranes.unqryAlbaranesLineas.Refresh;
    if dmmAlbaranes.unqryFacturas.Active then
      dmmAlbaranes.unqryFacturas.Refresh;
  end;
end;

procedure TfrmMtoAlbaranes.DescuentosDocumentoCambiados(Sender: TObject);
begin
  if Assigned(dmmAlbaranes) and
     (dmmAlbaranes.unqryTablaG.State in dsEditModes) then
    dmmAlbaranes.CalcularTotalesAlbaran;
end;

initialization
  RegistrarPantalla(TfrmMtoAlbaranes);
  ForceReferenceToClass(TfrmMtoAlbaranes);

end.
