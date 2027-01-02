{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoPrincipal                                                }
{    Tipo:       Formulario (Core)                                             }
{ Versión:       1.1.0                                                         }
{   Fecha:       23/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Esta unidad proporciona la lógica necesaria para presentar la pantalla    }
{    Principal de entrada al programa donde está el menú con todas las opcio-  }
{    nes disponibles. Guarda estructuras como Conexión a BBDD.                 }
{******************************************************************************}
unit inMtoPrincipal;

interface

uses
  inLibVentanaEmbebidaIntf, inLibCanalAsistente, inLibServidorMcp,
  System.JSON,
  Winapi.Windows, Winapi.Messages, Winapi.ShellAPI, System.SysUtils,
  System.Variants,
  System.Classes, Vcl.Graphics, System.Generics.Collections, Vcl.ActnList,
  System.Generics.Defaults,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls, cxGraphics,
  cxControls, cxLookAndFeels, cxLookAndFeelPainters, dxCore, cxContainer,
  cxEdit, dxSkinsForm, cxStyles, cxClasses, Vcl.ExtCtrls, cxLabel,
  Vcl.Menus, cxPC, cxTextEdit, cxMemo, inMtoFrmBase,
  cxLocalization, Vcl.Buttons,
  inLibUnitForm, JvMenus, inLibMenuBarraIconos,
  System.UITypes, Uni, dxShellDialogs, dxSkinsCore, dxSkinBlue,
  JvComponentBase, JvEnterTab, dxSkinBasic, dxSkinBlack, dxSkinBlueprint,
  dxSkinCaramel, dxSkinCoffee, dxSkinDarkroom, dxSkinDarkSide,
  dxSkinDevExpressDarkStyle, dxSkinDevExpressStyle, dxSkinFoggy,
  dxSkinGlassOceans, dxSkinHighContrast, dxSkiniMaginary, dxSkinLilian,
  dxSkinLiquidSky, dxSkinLondonLiquidSky, dxSkinMcSkin, dxSkinMetropolis,
  dxSkinMetropolisDark, dxSkinMoneyTwins, dxSkinOffice2007Black,
  dxSkinOffice2007Blue, dxSkinOffice2007Green, dxSkinOffice2007Pink,
  dxSkinOffice2007Silver, dxSkinOffice2010Black, dxSkinOffice2010Blue,
  dxSkinOffice2010Silver, dxSkinOffice2013DarkGray, dxSkinOffice2013LightGray,
  dxSkinOffice2013White, dxSkinOffice2016Colorful, dxSkinOffice2016Dark,
  dxSkinOffice2019Black, dxSkinOffice2019Colorful, dxSkinOffice2019DarkGray,
  dxSkinOffice2019White, dxSkinPumpkin, dxSkinSeven, dxSkinSevenClassic,
  dxSkinSharp, dxSkinSharpPlus, dxSkinSilver, dxSkinSpringtime, dxSkinStardust,
  dxSkinSummer2008, dxSkinTheAsphaltWorld, dxSkinTheBezier,
  dxSkinsDefaultPainters, dxSkinValentine, dxSkinVisualStudio2013Blue,
  dxSkinVisualStudio2013Dark, dxSkinVisualStudio2013Light, dxSkinVS2010,
  dxSkinWhiteprint, dxSkinWXI, dxSkinXmas2008Blue,
  inLibFormManager, System.Actions,
  Vcl.ComCtrls, JvExComCtrls, JvStatusBar, Vcl.AppEvnts,
  dxGDIPlusClasses, cxImage, Vcl.Imaging.pngimage,
  inLibContextoSesionIntf, inLibParametrosIntf, inLibShowMto,
  inLibConexionesIntf, inLibAnalisisArticuloIA,
  inLibLicenciaAplicacion,
  inLibAnfitrionMtoIntf,
  inLibActualizacionProceso,
  inLibCajaVentanasIntf, inLibPermisosIntf, inLibCalculoVenta,
  inLibCopiasSeguridadIntf,
  inLibArranqueAplicacion,
  inLibExcepcionesAplicacionIntf,
  inLibOperacionesAplicacionIntf,
  inLibDistribuidorPersistenciaIntf,
  inLibPrestaShopCierre, inLibEstadoColasIntf,
  inLibIndicadoresColasVcl, inLibProgresoBarraTareas,
  UniDataComposicionAplicacion,
  inMtoMantenimientosInyeccionRaiz,
  inMtoCajaInyeccionRaiz,
  inMtoConfiguracionInyeccionRaiz,
  inMtoPrincipalPresentacionInicio,
  System.ImageList,
  Vcl.ImgList,
  Vcl.VirtualImageList,
  Vcl.BaseImageCollection,
  Vcl.ImageCollection;

const
  WM_REINICIAR_RESTAURACION = WM_USER + 121;
  WM_CERRAR_PRINCIPAL = WM_USER + 122;
  WM_MOSTRAR_LISTADO_IA = WM_USER + 123;
  // Lado, en pixeles a 96 ppp, del icono de las pestanias del marco
  // principal (el menu usa 16).
  TAMANO_ICONO_PESTANA = 32;

type
  TcxPageControlPropertiesAccess = class(TcxPageControlProperties);
  TOrigenCierre = (
    ocSinOrigen, ocMenuSalir, ocEscape, ocAltF4, ocCierreVentana,
    ocMensajePrincipal, ocMensajeAplicacion, ocUbicacionInvalida,
    ocReinicioRestauracion, ocActualizacion, ocInvocarLogin, ocCerrarSesion,
    ocErrorInicio, ocSalidaDesdeBloqueo);

  TfrmMtoPrincipal = class(
    TfrmBase,
    IProveedorParametrosEdicion,
    IAnfitrionPantallas,
    IAnfitrionPantallasConsultoria,
    IAnfitrionMantenimiento,
    IProveedorMenuPantallas,
    IAnfitrionCajaVentanas,
    IProveedorUbicacionVisible,
    IPresentacionOperacionesAplicacion,
    IPasosArranqueAplicacion
  )
    mnuConsultoria, mnuEditorPaginas, mnuSepConsultoria: TMenuItem;
    mnuCarnetConsultoria, mnuReglaCarnet, mnuAsociarCarnet,
      mnuEmitirValeCarnet: TMenuItem;
    mnuCaja: TMenuItem;
    mnuMenuCaja, mnuValeCarnetCaja: TMenuItem;
    mnuAlmacenes: TMenuItem;
    mnuCerrarSesion: TMenuItem;
    mnuBloquearSesion: TMenuItem;
    mnuInvocarLogin: TMenuItem;
    mnuCajaParam: TMenuItem;
    mnuInformesPersonalizadosTickets: TMenuItem;
    JvStatusBar1: TJvStatusBar;
    saveDialog: TFileSaveDialog;
    openDialog: TFileOpenDialog;
    mnuParmetrosdeEntorno: TMenuItem;
    N2: TMenuItem;
    Compras1: TMenuItem;
    FormasdePagoCaja1: TMenuItem;
    Pedidos1: TMenuItem;
    Albaranes1: TMenuItem;
    Devoluciones1: TMenuItem;
    FacturarAlbaranes1: TMenuItem;
    mnuFacturacionSimplificados: TMenuItem;
    mnuFacturacionEmpresasMayor: TMenuItem;
    Facturas1: TMenuItem;
    mnuComprasDirectasTerceros: TMenuItem;
    EfectosCompra1: TMenuItem;
    RemesasCompra1: TMenuItem;
    CargarEfectos1: TMenuItem;
    Sesiones1: TMenuItem;
    mnuCrearArtculosyunpedidoounalbarn: TMenuItem;
    Formasdepago2: TMenuItem;
    mnuComprasListados: TMenuItem;
    mnuListadoDocsProveedor: TMenuItem;
    mnuListadoEfectosPago: TMenuItem;
    mnuListadoEfectosCobro: TMenuItem;
    dxSkinController1: TdxSkinController;
    mnuAlmacen: TMenuItem;
    Movimientosdealmacn1: TMenuItem;
    mnuInventarios: TMenuItem;
    mnuDocumentosTrabajo: TMenuItem;
    mnuDistribucionTiendas: TMenuItem;
    mnuCargasTransito: TMenuItem;
    mnuGarantiasReclamaciones: TMenuItem;
    mnuListasRegalosPrestaShop: TMenuItem;
    mnuLotesCaducidades: TMenuItem;
    mnuRecogidasMateriasPrimas: TMenuItem;
    mnuBuscarSerie: TMenuItem;
    mnuPropiedades: TMenuItem;
    mnuVariaciones: TMenuItem;
    mnuAtributosConjuntos: TMenuItem;
    mnuCajaPagosHist: TMenuItem;
    mnuCajaValesHist: TMenuItem;
    mnuVerifactu: TMenuItem;
    mnuVerifactuDeclaracion: TMenuItem;
    mnuVerifactuCola: TMenuItem;
    mnuVerifactuLog: TMenuItem;
    mnuCajaOperacionesHist: TMenuItem;
    mnuDepositosCliente: TMenuItem;
    mnuFacturasSimplif: TMenuItem;
    mnuFacturasProforma: TMenuItem;
    mnuCajaArqueosHist: TMenuItem;
    mnuCajaSolicitudesTraspasoHist: TMenuItem;
    mnuAlmacenInformes: TMenuItem;
    mnuBalanceAlmacenHorizontal: TMenuItem;
    mnuBalanceAlmacenSinTallas: TMenuItem;
    mnuMovVentasArt: TMenuItem;
    mnuComparativaVentas: TMenuItem;
    EfectosVenta1: TMenuItem;
    RemesasVenta1: TMenuItem;
    CargarEfectosVenta1: TMenuItem;
    mnuTPVListados: TMenuItem;
    mnuListadoOperacionesVenta: TMenuItem;
    icoMenu: TImageCollection;
    vilMenu: TVirtualImageList;
    vilPestanas: TVirtualImageList;
    procedure mnuMenuCajaClick(Sender: TObject);
    procedure mnuCerrarSesionClick(Sender: TObject);
    procedure mnuBloquearSesionClick(Sender: TObject);
    procedure mnuInvocarLoginClick(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure mnuCajaParamClick(Sender: TObject);
    procedure mnuInformesPersonalizadosTicketsClick(Sender: TObject);
    procedure mnuListadoOperacionesVentaClick(Sender: TObject);
    procedure mnuCajaSolicitudesTraspasoHistClick(Sender: TObject);
    procedure mnuParmetrosdeEntornoClick(Sender: TObject);
//    procedure mnuPropiedadesValoresClick(Sender: TObject);
    procedure mnuVerifactuDeclaracionClick(Sender: TObject);
    procedure mnuBalanceAlmacenHorizontalClick(Sender: TObject);
    procedure mnuBalanceAlmacenSinTallasClick(Sender: TObject);
    procedure mnuMovVentasArtClick(Sender: TObject);
    procedure mnuComparativaVentasClick(Sender: TObject);
    procedure mnuListadoDocsProveedorClick(Sender: TObject);
    procedure mnuListadoEfectosPagoClick(Sender: TObject);
    procedure mnuListadoEfectosCobroClick(Sender: TObject);
    procedure mnuListadoLibrosIvaClick(Sender: TObject);
    procedure mnuLibroFacturasExpedidasClick(Sender: TObject);
    procedure pcPrincipalChange(Sender: TObject);
  public
    // Re-vincula la pantalla flotante de fotos (si esta abierta) al
    // Mto recibido y refresca el articulo / SKU activo. NO la abre
    // automaticamente: para abrirla el usuario debe pulsar Ctrl+F
    // en el Mto activo. Llamado desde pcPrincipalChange (cambio de
    // pestana) y desde TfrmMtoGen.FormShow para mantener el contexto.
    procedure EngancharFotoAlMto(AMto: TObject);
    // IAnfitrionPantallas: lo que inLibShowMto necesita del principal
    // (asi la libreria ya no conoce TfrmMtoPrincipal).
    function GestorVentanas: TEmbeddedFormManager;
    function RegistroPantallas: TfzaWinF;
    function AbrirPantallaConsultoria(const ACall, AClave: string): TForm;
    function CrearPantalla(AClase: TFormClass): TForm;
    procedure PrepararAperturaPantalla;
    function ResolverCallPantalla(const AUnidadClase: string): string;
    function ResolverDataModulePantalla(
      const AUnidadClase: string): string;
    procedure CancelarEdicionesPantallas;
    procedure PrepararLoginPorCambioNif(AMantenimiento: TObject);
    procedure SolicitarLoginPorCambioNif;
    procedure VincularFotoMantenimiento(AMantenimiento: TObject);
    function CrearCopiaPreviaScriptSoporte: Boolean;
    function CrearCopiaPreviaActualizacion(
      out ARutaCopia: string): Boolean;
    function MenuAplicacion: TMainMenu;
    function CrearOperacionCaja(
      AOwner: TComponent;
      const APermisos: IPermisosAplicacion): IOperacionCaja;
    function CrearConsultaOperacionesCaja(
      AOwner: TComponent;
      const APermisos: IPermisosAplicacion): IConsultaOperacionesCaja;
    function CrearTraspasoCaja(
      AOwner: TComponent;
      const APermisos: IPermisosAplicacion): ITraspasoCaja;
    function CrearRepositorioDistribuidorVisual:
      IRepositorioDistribuidor;
  published
    tmr1: TTimer;
    StyleRepository1: TcxStyleRepository;
    StylCab: TcxStyle;
    EditStyleController: TcxEditStyleController;
    LookAndFeelController1: TcxLookAndFeelController;
    Panel1: TPanel;
    pcPrincipal: TcxPageControl;
    imgFondoLogo: TImage;
    pnlPPBottom: TPanel;
    cxMemo1: TcxMemo;
    jvMnMenuPrin: TJvMainMenu;
    Archivo1: TMenuItem;
    Ventas1: TMenuItem;
    Utilidades1: TMenuItem;
    Ayuda1: TMenuItem;
    mnuEmpresas: TMenuItem;
    mnuClientes: TMenuItem;
    mnuProveedores: TMenuItem;
    mnuArticulos: TMenuItem;
    mnuFacturas: TMenuItem;
    ablasAuxiliares1: TMenuItem;
    mnuColoresBasicos: TMenuItem;
    mnuGestionTarifas: TMenuItem;
    mnuTarifas: TMenuItem;
    mnuCalculoTarifas: TMenuItem;
    mnuTarifasEspecialesRebajas: TMenuItem;
    mnuFamilias: TMenuItem;
    Salir1: TMenuItem;
    mnuGruposdeIVA: TMenuItem;
    mnuIvas: TMenuItem;
    mnuListadoLibrosIva: TMenuItem;
    mnuLibroFacturasExpedidas: TMenuItem;
    mnuContadores: TMenuItem;
    mnuPaises: TMenuItem;
    mnuUnidadesMedida: TMenuItem;
    N1: TMenuItem;
    UsuariosGruposyPerfiles1: TMenuItem;
    HacerCopiadeSeguridad1: TMenuItem;
    mnuEjecutarScript: TMenuItem;
    mnuCambioArticuloColor: TMenuItem;
    mnuCambioCodigoCliente: TMenuItem;
    mnuAjusteMovimientos: TMenuItem;
    mnuAjusteDepositos: TMenuItem;
    mnuBajasSinLote: TMenuItem;
    mnuSesionesCambioTarifa: TMenuItem;
    mnuProcesosAuxiliaresBBDD: TMenuItem;
    mnuGeneradorProcesos: TMenuItem;
    mnuUsuarios: TMenuItem;
    mnuEmpleados: TMenuItem;
    mnuGrupos: TMenuItem;
    mnuPerfiles: TMenuItem;
    mnuPermisos: TMenuItem;
    mnuPermisosTabla: TMenuItem;
    Acercade1: TMenuItem;
    mnuManualWeb: TMenuItem;
    mnuVerAsistenteAI: TMenuItem;
    mnuTutorialIA: TMenuItem;
    mnuVerActividadIA: TMenuItem;
    mnuErroresEnvios: TMenuItem;
    mnuComprobarActualizaciones: TMenuItem;
    mnuComprobarIntegridad: TMenuItem;
    mnuAbrirCarpetaLog: TMenuItem;
    mnuRevertirActualizacion: TMenuItem;
    mnuServiciosOffLine: TMenuItem;
    mnuConsultaStocks: TMenuItem;
    mnuArticulosSimilares: TMenuItem;
    mnuColasEnvios: TMenuItem;
    mnuPrestaShopCola: TMenuItem;
    mnuVentasWsCola: TMenuItem;
    Listados1: TMenuItem;
    mnuLisVentas: TMenuItem;
    mnuPedidosVenta: TMenuItem;
    mnuPresupuestosVenta: TMenuItem;
    mnuAlbaranesVenta: TMenuItem;
    procedure CargarEfectosVenta1Click(Sender: TObject);
    procedure Sesiones1Click(Sender: TObject);
    procedure FacturarAlbaranes1Click(Sender: TObject);
    procedure mnuFacturacionSimplificadosClick(Sender: TObject);
    procedure mnuFacturacionEmpresasMayorClick(Sender: TObject);
    procedure CargarEfectos1Click(Sender: TObject);
    procedure Formasdepago2Click(Sender: TObject);
    procedure mnuTarifasClick(Sender: TObject);
    procedure CalculoTarifasClick(Sender: TObject);
    procedure mnArchivoSalirClick(Sender: TObject);
    procedure CopiasdeSeguridad1Click(Sender: TObject);
    // Handler unico de los menus de apertura de pantalla: resuelve
    // el CALL del item (fza_winforms) y delega en ShowMto. Sustituye a
    // ~45 OnClick identicos. Pantalla nueva = fila en fza_winforms +
    // OnClick del item = MenuGenericoClick (sin handler nuevo).
    procedure MenuConsultoriaClick(Sender: TObject);
    procedure CarnetConsultoriaClick(Sender: TObject);
    procedure EditorPaginasClick(Sender: TObject);
    procedure PaginaPublicadaClick(Sender: TObject);
    procedure MenuGenericoClick(Sender: TObject);
    procedure mnuEjecutarScriptClick(Sender: TObject);
    procedure mnuCambioArticuloColorClick(Sender: TObject);
    procedure mnuCambioCodigoClienteClick(Sender: TObject);
    procedure mnuAjusteDepositosClick(Sender: TObject);
    procedure mnuBajasSinLoteClick(Sender: TObject);
    procedure mnuRecogidasMateriasPrimasClick(Sender: TObject);
    procedure mnuProcesosAuxiliaresBBDDClick(Sender: TObject);
    procedure tmr1Timer(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormShow(Sender: TObject);
    procedure mnuAcercadeClick(Sender: TObject);
    procedure mnuManualWebClick(Sender: TObject);
    procedure mnuVerAsistenteAIClick(Sender: TObject);
    procedure mnuComprobarActualizacionesClick(Sender: TObject);
    procedure mnuComprobarIntegridadClick(Sender: TObject);
    procedure mnuAbrirCarpetaLogClick(Sender: TObject);
    procedure mnuRevertirActualizacionClick(Sender: TObject);
    procedure mnuServiciosOffLineClick(Sender: TObject);
    procedure mnuConsultaStocksClick(Sender: TObject);
    procedure mnuArticulosSimilaresClick(Sender: TObject);
    function IsShortCut(var Message: TWMKey): Boolean; override;
//    procedure undmp1Error(Sender: TObject; E: Exception; SQL: string;
//      var Action: TErrorAction);
    procedure mnuLisVentasClick(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure mnuAlmacenClick(Sender: TObject);
    procedure mnuVentasMayorClick(Sender: TObject);
    procedure WMFreeControl(var Msg: TMessage); message WM_FREECONTROL;
  private
    FException: Boolean;
    // Cierre decidido por el programa: no se pregunta al usuario.
    FSalidaForzada: Boolean;
    FSavedNCMValid: Boolean;
    FProgressBar: TProgressBar;
    FProgressLabel: TcxLabel;
    // El mismo progreso en el icono de la barra de tareas, para seguir
    // la copia con el programa minimizado.
    FProgresoBarraTareas: TProgresoBarraTareas;
    FResultadoUltimaCopia: TResultadoCopiaSeguridad;
    FReiniciando: Boolean;
    FCierreEnCurso: Boolean;
    FAsistente: TCanalAsistente;
    FAmbitoIA: string;
    FListadoIA: TForm;
    FMenuListadoIA: TMenuItem;
    FAmbitoListadoIA: string;
    FLotePendienteIA: TCatalogoIA;
    FUsuarioLoteIA: string;
    FSesionBloqueada: Boolean;
    FSalidaDesdeBloqueo: Boolean;
    FOrigenCierre: TOrigenCierre;
    FFinSesionWindows: Boolean;
    FNivelModalCierrePendiente: Integer;
    FRelanzarLoginPendiente: Boolean;
    FRutaIniSesion: string;
    FAccesoAutomatico: Boolean;
    FMarcaSesion: string;
    FRutaRestauracionPendiente: string;
    FRutaCopiaEnCurso: string;
    FFalloCargaPermisosAvisado: Boolean;
    FIdentidadBarra: TIdentidadSesion;
    FPanelModoDemo: TStatusPanel;
    FMenusOcultosPorPermisos: TDictionary<TMenuItem, Boolean>;
    FGestorExcepciones: IGestorExcepcionesAplicacion;
    FFabricaConexiones: IFabricaConexionesUniDAC;
    FComposicion: TComposicionAplicacion;
    FIndicadoresColas: TIndicadoresColasVcl;
    FInyeccionMantenimientos: TInyeccionMantenimientosRaiz;
    FInyeccionCaja: TInyeccionCajaRaiz;
    FUbicacionMenuCaja: TUbicacionSesion;
    FInyeccionConfiguracion: TInyeccionConfiguracionRaiz;
    FCoordinadorOperaciones: ICasoUsoCopiasSeguridad;
    FPresentacionInicio: TPresentacionInicioPrincipal;
    FPainterMenu: TJvMenuBarIconPainter;
    FFirmaComprobada: Boolean;
    // Handlers de aplicacion (OnException/OnIdle/OnMessage) registrados via
    // TApplicationEvents: una asignacion directa Application.OnX queda
    // anulada en cuanto cualquier form crea su propio TApplicationEvents
    // (multicaster de la VCL), p.ej. el generador de procesos.
    FAppEvents: TApplicationEvents;
    FMenusPublicados: TComponent;
    FMenusVisibilidadTemporal, FMenusHabilitacionTemporal: TArray<TMenuItem>;
    procedure WMReiniciarRestauracion(
      var AMensaje: TMessage); message WM_REINICIAR_RESTAURACION;
    procedure PrepararContextoAplicacion(
      const AContextoSesion: IContextoSesionAplicacion;
      out AIdentidad: TIdentidadSesion;
      out AUbicacion: TUbicacionSesion);
    procedure MostrarSplashInicio;
    procedure CrearInfraestructuraAplicacion;
    procedure CrearParametrosSesion(
      const AResultadoLicencia: TResultadoLicenciaAplicacion);
    procedure CrearServiciosSesion;
    procedure ComprobarConfiguracionFiscal;
    procedure AvisarFalloSincronizacionSif(AMensaje: string);
    procedure CargarDatosArranque;
    procedure RegistrarFabricasPantallas;
    procedure IniciarProcesosSegundoPlano;
    function PerfilAsistente: string;
    function VentanaVistaIA: TForm;
    procedure ConfigurarIA(Sender: TObject);
    function AmbitoAsistente: string;
    function LimitesAsistente: TLimitesMcp;
    function PermitirMenuIA(AItem: TMenuItem; AVigencia: Boolean): Boolean;
    function PuedePrepararListadoIA: Boolean;
    function PermiteAlta(Item: TMenuItem;
      Accion: TAccionPermisoMto = apmInsertar): Boolean;
    function PuedeInventarioIA(const AEmpresa, AAlmacen: string;
      AExcel: Boolean = False): Boolean;
    function PrepararInformeIA(AArgs: TJSONObject;
      AProponer: Boolean): string;
    function VentasDiaIA(AArgs: TJSONObject): string;
    procedure MostrarListadoIA(var AMensaje: TMessage);
      message WM_MOSTRAR_LISTADO_IA;
    function OperarTarifaAsistente(APorcentaje: Double): string;
    function AbrirEnlaceIA(const ATexto: string): string;
    function OperarVentanaAsistente(const AOrden: string;
      AArgs: TJSONObject): string;
    procedure AbrirColaDesdeIndicador(ATipo: TTipoColaEstado);
    procedure ActualizarUbicacionBarraEstado(
      const AUbicacion: TUbicacionSesion);
    procedure ActualizarEstadoSesion(
      const AIdentidad: TIdentidadSesion;
      const AUbicacion: TUbicacionSesion);
    procedure ConfigurarPresentacionPrincipal;
    procedure RegistrarInicioAplicacion;
    procedure CargarServiciosAplicacion(
      const AResultadoLicencia: TResultadoLicenciaAplicacion);
    procedure ActivarAplicacion;
    procedure PresentarAplicacion(
      const AIdentidad: TIdentidadSesion;
      const AUbicacion: TUbicacionSesion);
    procedure FinalizarArranqueAplicacion;
    procedure AbrirUrlAyuda(const ATitulo, AUrl: string);
    procedure AppException(Sender: TObject; E: Exception);
    procedure AplicarPermisosMenu;
    procedure ActualizarTitulosTarifas;
    function GuardarPropuestaTarifa(const Plan: TPlanVenta;
      const Articulos: TArticulosVenta; Aplicar: Boolean): Boolean;
    procedure AplicarInterruptoresTrazabilidad;
    procedure AplicarInterruptorTransito;
    procedure AplicarVisibilidadCarnetCliente;
    procedure AplicarInterruptorRecogidas;
    function PuedeAccionRecogidas(AAccion: TAccionPermisoMto): Boolean;
    procedure AplicarInterruptorListasRegalos;
    procedure MostrarAvisoCaducidadesLotes;
    function ComprobarUbicacionSesionArranque: Boolean;
    function PuedeAbrirMenu(AItem: TMenuItem;
      AConsultarVigencia: Boolean = True): Boolean;
    procedure AvisarFalloCargaPermisos(const ADetalle: string);
    procedure ConfigurarTiposDestinoCopia;
    procedure IniciarCopiaSeguridad(const ARutaFichero: string);
    function SolicitarDestinoCopia(
      out ARutaFichero: string
    ): Boolean;
    function CrearCopiaPreviaScript: Boolean;
    function CrearCopiaConEspera(const ARutaFichero: string): Boolean;
    procedure ActualizarVisibilidadActualizaciones;
    procedure EjecutarPantallaActualizacion(
      AModo: TModoPantallaActualizacion);
    procedure ComprobarIntegridadEjecutables;
    procedure RevisarScriptsPendientesActualizacion;
    procedure RestaurarCopiaPreviaActualizacion(
      const ARutaCopia: string);
    procedure PrepararReinicioRestauracion;
    function ConsultarDecisionCierrePrestaShop:
      TDecisionCierrePrestaShop;
    procedure RelanzarLoginSiPendiente;
    function PosponerCierrePorModal: Boolean;
    function PrepararCierreAplicacion: Boolean;
    procedure RegistrarDiagnosticoCierre(const AMensaje: string;
      AAviso: Boolean = False);
    procedure CerrarConOrigen(AOrigen: TOrigenCierre);
    procedure PublicarCierreConOrigen(AOrigen: TOrigenCierre);
    procedure WMCerrarPrincipal(var AMensaje: TMessage);
      message WM_CERRAR_PRINCIPAL;
    procedure WMClose(var AMensaje: TWMClose); message WM_CLOSE;
    procedure WMSysCommand(var AMensaje: TWMSysCommand);
      message WM_SYSCOMMAND;
    procedure WMQueryEndSession(var AMensaje: TWMQueryEndSession);
      message WM_QUERYENDSESSION;
    // Fin de la sesión de Windows: llega a esta ventana y a la oculta de
    // TApplication, que sin el gancho haría Halt y esperaría a los hilos.
    procedure WMEndSession(
      var Message: TWMEndSession); message WM_ENDSESSION;
    function AtenderMensajeVentanaAplicacion(
      var AMensaje: TMessage): Boolean;
    procedure TerminarPorFinSesionWindows(AIndicadores: LPARAM);
    procedure SolicitarCancelarOperacionEnCurso;
    procedure ApplicationEvents1Idle(Sender: TObject; var Done: Boolean);
    function AltoProgresoOperacion: Integer;
    procedure ActualizarTextoModoDemo;
    procedure AjustarBarraEstado;
    function GetParametrosAppEdicion: IParametrosEdicion;
    function GetParametrosCajaEdicion: IParametrosEdicion;
    // Atajos globales capturados a nivel de aplicacion (las ventanas de caja
    // son top-level y no pasan por IsShortCut): F9 abre el cajon desde
    // cualquier ventana si hay impresora de tickets asignada y Ctrl+U abre
    // la consulta de stock; Ctrl+E abre la consulta de articulos similares.
    procedure AppMessage(var Msg: TMsg; var Handled: Boolean);
    procedure PrincipalKeyPress(Sender: TObject; var Key: Char);
    procedure AbrirCajonDesdePresentacion;
    // Ramas de IsShortCut, que queda como coordinador del enrutado.
    function F9AsignadoAlCobro: Boolean;
    function TeclaCajonDisponible(const AMessage: TWMKey): Boolean;
    procedure CerrarConAltF4(AFormularioActivo: TCustomForm;
      AEsFlotante: Boolean);
    procedure CerrarConCtrlF4(AFormularioActivo: TCustomForm;
      AEsFlotante: Boolean);
    function AtenderEscape(var Message: TWMKey;
      AFormularioActivo: TCustomForm; AEsFlotante: Boolean): Boolean;
    function AvisarAtajoDenegado(AAtajo: TShortCut): Boolean;
    function AtenderAtajoMenuPrincipal(var Message: TWMKey): Boolean;
  protected
    procedure CreateWnd; override;
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
    procedure DestroyWnd; override;
  public
    { Public declarations }
    FormManager : TEmbeddedFormManager;
    function UbicacionVisible: TUbicacionSesion;
    function DespacharBorradoContextual(ATecla: Word;
      AShift: TShiftState): Boolean;
    procedure AplicarTraduccionActual; override;
    destructor Destroy; override;
    // Además de los bordes, el degradado del fondo de la principal.
    procedure AplicarDegradadoBordes; override;
    procedure IniciarAsistente(const AClave, AAmbito: string;
      AReinicio: Boolean = False);
    procedure InicializarAplicacion(
      const AFabricaConexiones: IFabricaConexionesUniDAC;
      const AContextoSesion: IContextoSesionAplicacion;
      const AResultadoLicencia: TResultadoLicenciaAplicacion;
      const ARutaIni: string; AAccesoAutomatico: Boolean = False);
    procedure FormResize(Sender: TObject);
    procedure MostrarOperacion;
    procedure ActualizarProgreso(
      const AEtapa: string;
      APaso, ATotal: Integer;
      AFilaGlobal, AFilasGlobalTotal: Integer);
    procedure MostrarCancelando;
    procedure FinalizarOperacion(
      ATipo: TTipoOperacionAplicacion;
      AResultado: TResultadoCopiaSeguridad;
      const AError: string;
      ALogBuffer: TStringList);
  end;

// Los atajos de apertura del menú principal tienen prioridad sobre las
// acciones locales que comparten la combinación.
function EjecutarAtajoApertura(AMenu: TMainMenu;
  AAtajo: TShortCut): Boolean;

implementation

uses
  inMtoModalBloqueoSesion, inLibCredencialUsuarioIni,
  UniDataLogonRepositorio, inLibLogonAplicacion, inLibLogonAplicacionIntf,
  inLibTextosProyecto, inLibIdiomaConsultoria, inLibTraduccionesIntf,
  inMtoModalListadoVentas, inMtoAsistenteVcl, inMtoAjustesIA,
  System.Hash, inLibPuestoIA,
  inMtoCajaOperacionesHist, System.IOUtils, inLibPedidoOcr,
  UniDataCargaMasivaArticulosRepositorio,
  inLibArchivosPedidoSesion, inMtoComprasSesiones, inMtoProveedores,
  inMtoArticulos, inMtoInventarios, inMtoModalAddBlockInventario,
  UniDataInformeMultiFiltroRepositorio,
  UniDataProveedoresIA, inLibAnalisisProveedoresIA, UniDataPedidosIA,
  UniDataBusquedaDatosRepositorio,
  inLibGaleriaIA, UniDataFotosIA, UniDataAltasIA, System.StrUtils,
  System.DateUtils,
  inMtoModalAsistentePromocion, inMtoProyectoConsultoria,
  inMtoIncidenciaIA, inLibEnvioErroresIntf,
  inMtoCalculoVenta, inMtoTarifasCambios, UniDataCalculoVenta,
  inMtoModalCarnetCliente,
  inLibPerfilesArranque,
  UniDataReposicionAutomatica,
  inLibControladorTrufa, inMtoTrufaRecogidas,
  inLibMensajesVcl,
  inLibMsgTrazabilidad,
  inLibTrazabilidad, inLibReparaciones, inLibMsgReparaciones,
  inLibListasRegalos,
  inLibCajaParam, inLibAppParam,
  inLibMsgLotesConsultas,
  UniDataLotesConsultas,
  inLibMsgLogon,
  UniDataUbicacionSesion, inMtoGen, Data.DB,
  UniDataDestinoFacturaRepositorio,
  inLibEnterComoTabDesplegables,
  inLibSeparadorDecimalTeclado,
  inLibWin,
  inLibResplandorBordesVcl,
  inLibRejillaCabecerasVcl,
  inLibAjusteBarraEstadoVcl,
  cxGrid,
  inLibDevExp,
  inLibGlobalVar,
  inLibExcepcionesAplicacion,
  inLibTraduccionesFastReport,
  inLibMonitorSQLIntf,
  inLibMonitorSQLLog,
  inLibMenuIconos,
  inLibPerfilesUsuarioIntf,
  inLibFiltrosGuardadosIntf,
  inLibRegistroPantallas,
  inLibMsgCaja,
  inLibMsgCambioArticuloColor,
  inLibMsgComun,
  inLibMsgConfiguracion,
  inLibFirmaEjecutableVcl,
  inLibCopiasSeguridadReglas,
  inLibComandoCopiaSeguridad,
  inLibVentanaBarraTareas,
  inLibDir,
  inMtoCajaMenu,
  inLibGenerarTicketCaja,
  inMtoPrincipalAccionesVcl, UniDataPaginasExtension, inMtoPaginaExtension,
  inMtoConsultoriaMto,
  inLibErroresBBDD,
  inMtoDisenadorPaginas,
  inMtoModalAjusteDepositos, inLibFiltroUsuario,
  inMtoModalBajasSinLote,
  inMtoModalScriptLog,
  inMtoRestauracionCopiasVcl,
  System.RegularExpressions,
  inMtoModalErrorAplicacion,
  inMtoPrincipalCertificadosVcl,
  inMtoComandoImprimirFacturas,
  inLibActualizacionEstado,
  inLibActualizacionInstalacion,
  inLibMsgIntegraciones,
  inLibMsgVerifactu,
  inMtoModalActualizacion,
  inMtoPrincipalIntegridadVcl,
  inLibProgramadorTareasWindows,
  inLibServiciosOffLine,
  inLibServiciosOffLineIntf,
  inMtoModalServiciosOffLine;

function CrearContextoRestauracionCopiasVcl(
  AFormulario: TfrmMtoPrincipal): TContextoRestauracionCopiasVcl;
begin
  Result := Default(TContextoRestauracionCopiasVcl);
  Result.Owner := AFormulario;
  Result.Dialogo := AFormulario.openDialog;
  Result.CasoUso := AFormulario.FCoordinadorOperaciones;
  Result.RutaCopias := AFormulario.ParametrosApp.GetPath(
    'appDirCopiasSeguridad');
  Result.BaseDatos := AFormulario.ConexionPrincipal.Database;
  Result.Servidor := AFormulario.ConexionPrincipal.Server;
  Result.EsAdministrador :=
    AFormulario.ContextoSesion.Identidad.EsAdministrador;
  Result.Visible := AFormulario.mnuEjecutarScript.Visible and
    Result.EsAdministrador;
  Result.ComprobarDDL :=
    function(const ASQL: string): Boolean
    begin
      Result := TRegEx.IsMatch(
        ASQL,
        '\b(CREATE|ALTER|DROP|TRUNCATE|RENAME)\b',
        [roIgnoreCase]);
    end;
  Result.SolicitarCopiaPrevia :=
    function(out ARutaFichero: string): Boolean
    begin
      Result := AFormulario.SolicitarDestinoCopia(ARutaFichero);
    end;
end;

{$R *.dfm}

const
  URL_MANUAL_WEB = 'https://viracash.net/manual/index.html';

type
  TClaseFrmBase = class of TfrmBase;
  TVisorMonitorSQLMemo = class(
    TInterfacedObject,
    IVisorMonitorSQL
  )
  private
    FMemo: TcxMemo;
    FLineas: TStringList;
    FActualizacion: TTimer;
    FPendiente: Boolean;
    procedure Actualizar(Sender: TObject);
  public
    constructor Create(AMemo: TcxMemo);
    destructor Destroy; override;
    procedure EstablecerVisible(AVisible: Boolean);
    procedure MostrarSQL(const ASQL: string);
  end;

constructor TVisorMonitorSQLMemo.Create(AMemo: TcxMemo);
begin
  inherited Create;
  FMemo := AMemo;
  FLineas := TStringList.Create;
  FActualizacion := TTimer.Create(nil);
  FActualizacion.Enabled := False;
  FActualizacion.Interval := 200;
  FActualizacion.OnTimer := Actualizar;
end;

destructor TVisorMonitorSQLMemo.Destroy;
begin
  FActualizacion.Free;
  FLineas.Free;
  inherited;
end;

procedure TVisorMonitorSQLMemo.EstablecerVisible(AVisible: Boolean);
begin
  if Assigned(FMemo) then
  begin
    FActualizacion.Enabled := AVisible;
    FMemo.Visible := AVisible;
    if Assigned(FMemo.Parent) then
      FMemo.Parent.Visible := AVisible;
  end;
end;

procedure TVisorMonitorSQLMemo.Actualizar(Sender: TObject);
var
  Texto: string;
begin
  // Solo el temporizador del hilo principal toca el control. No mantener
  // el bloqueo durante la actualización de la ventana.
  System.TMonitor.Enter(FLineas);
  try
    if FPendiente then
    begin
      Texto := FLineas.Text;
      FPendiente := False;
    end;
  finally
    System.TMonitor.Exit(FLineas);
  end;
  if (Texto <> '') and FMemo.Visible then
  begin
    FMemo.Lines.Text := Texto;
    FMemo.SelStart := Length(Texto);
  end;
end;

procedure TVisorMonitorSQLMemo.MostrarSQL(const ASQL: string);
const
  MaxConsultasVisibles = 100;
var
  Linea: string;
begin
  // El fichero conserva el registro completo. Limitar solo la vista para
  // que cada consulta no vuelva a procesar todo el texto de la sesión.
  Linea := FormatDateTime('hh:nn:ss.zzz', Now) + ' - ' + ASQL;
  System.TMonitor.Enter(FLineas);
  try
    if FLineas.Count >= MaxConsultasVisibles then
      FLineas.Delete(0);
    FLineas.Add(Linea);
    FPendiente := True;
  finally
    System.TMonitor.Exit(FLineas);
  end;
end;

procedure TfrmMtoPrincipal.ApplicationEvents1Idle(Sender: TObject;
                                                  var Done: Boolean);
var
  EstadoTeclas: string;
begin
  if Assigned(FCoordinadorOperaciones) and
     FCoordinadorOperaciones.EnCurso then
    Done := True
  else
  begin
    EstadoTeclas := '';
    if (GetKeyState(VK_CAPITAL) and 1) <> 0 then
      EstadoTeclas := EstadoTeclas + 'CAPS  ';
    if (GetKeyState(VK_NUMLOCK) and 1) <> 0 then
      EstadoTeclas := EstadoTeclas + 'NUM  ';
    if (GetKeyState(VK_SCROLL) and 1) <> 0 then
      EstadoTeclas := EstadoTeclas + 'SCRL  ';
    // Insert también da de alta registros. Su bit global de alternancia
    // no indica el modo de edición del control que tiene el foco.
    EstadoTeclas := Trim(EstadoTeclas);
    if jvStatusBar1.Panels[0].Text <> EstadoTeclas then
    begin
      jvStatusBar1.Panels[0].Text := EstadoTeclas;
      AjustarBarraEstado;
    end;
    if Assigned(FPresentacionInicio) then
      FPresentacionInicio.ActualizarFondo;
    // El título de cada columna, alineado como su contenido, en todas
    // las rejillas que se están viendo (también modales y caja).
    AlinearCabecerasRejillasVisibles;
  end;
end;

function TfrmMtoPrincipal.AltoProgresoOperacion: Integer;
begin
  Result := 0;
  if Assigned(FProgressBar) and FProgressBar.Visible then
    Result := pnlPPBottom.Height;
end;

procedure TfrmMtoPrincipal.AjustarBarraEstado;
begin
  JvStatusBar1.SizeGrip := not (
    Assigned(FPresentacionInicio) and FPresentacionInicio.Compacta);
  if Assigned(FPresentacionInicio) then
    FPresentacionInicio.AjustarTamanoPrincipal(
      AnchoNecesarioBarraEstado(JvStatusBar1), JvStatusBar1.Height,
      AltoProgresoOperacion);
  if not JvStatusBar1.SizeGrip then
    AjustarPanelesBarraEstado(JvStatusBar1, [], [0, 1, 2, 3], True)
  else
    AjustarPanelesBarraEstado(
      JvStatusBar1, [100, 300, 300, 150], [0, 1, 2, 3], True);
end;

// FZ-ISSUE-1042: la primera línea de una recepción Yeti pide el lote con la
// propuesta PROVEEDOR-AAAAMMDD-n y la fecha de entrada del documento.
function ConfirmarLoteReposicionVcl(const ASku: string;
  AFechaEntrada: TDate; var ALote: string;
  const AValidar: TValidacionLoteReposicion): Boolean;
var
  Valores: array of string;
  sFecha: string;
begin
  if AFechaEntrada > 0 then
    sFecha := FormatDateTime('dd/mm/yyyy', AFechaEntrada)
  else
    sFecha := FormatDateTime('dd/mm/yyyy', Date);
  SetLength(Valores, 1);
  Valores[0] := ALote;
  Result := InputQuery_fza(SCaptionLoteReposicion,
    [Format(SPreguntaLoteReposicion, [ASku, sFecha])], Valores,
    function(const AValores: array of string): Boolean
    var
      sValor, sAviso: string;
    begin
      sValor := Trim(AValores[0]);
      Result := False;
      if sValor = '' then
        ShowMessage_fza(SErrorLoteReposicionVacio)
      else if Length(sValor) > LONGITUD_MAXIMA_LOTE_REPOSICION then
        ShowMessage_fza(Format(SErrorLoteReposicionLargo,
          [LONGITUD_MAXIMA_LOTE_REPOSICION]))
      else
      begin
        // FZ-ISSUE-1051: lote de otra recepción, sin cerrar la ventana.
        sAviso := '';
        if Assigned(AValidar) then
          sAviso := AValidar(sValor);
        if sAviso <> '' then
          ShowMessage_fza(sAviso)
        else
          Result := True;
      end;
    end);
  if Result then
    ALote := Trim(Valores[0]);
end;

procedure TfrmMtoPrincipal.FormCreate(Sender: TObject);
begin
  inherited;
  ConfirmacionLoteReposicion := ConfirmarLoteReposicionVcl;
  // Painter propio: JVCL no dibuja iconos en los items de la barra.
  // Asignar ItemPainter ya pone Style := msItemPainter.
  FPainterMenu := TJvMenuBarIconPainter.Create(Self);
  jvMnMenuPrin.ItemPainter := FPainterMenu;

  icoMenu.Images.Clear;
  CargarIconosDesdeRecursos(icoMenu, jvMnMenuPrin.Items);
  vilMenu.ImageCollection := icoMenu;
  vilMenu.AutoFill := True;
  vilMenu.SetSize(16, 16);
  jvMnMenuPrin.Images := vilMenu;
  AsignarIconosMenu(jvMnMenuPrin.Items, icoMenu);
  mnuGestionTarifas.ImageIndex := mnuTarifas.ImageIndex;
  mnuCalculoTarifas.ImageIndex := mnuTarifas.ImageIndex;
  mnuTarifasEspecialesRebajas.ImageIndex := mnuSesionesCambioTarifa.ImageIndex;

  // Pestanias del marco principal: el mismo juego de iconos que el
  // menu, pero mas grande. AutoFill replica la coleccion en el mismo
  // orden en las dos listas, asi que el ImageIndex de un item de menu
  // vale tal cual para la pestania que abre (inLibShowMto).
  vilPestanas.ImageCollection := icoMenu;
  vilPestanas.AutoFill := True;
  vilPestanas.SetSize(TAMANO_ICONO_PESTANA, TAMANO_ICONO_PESTANA);
  pcPrincipal.Images := vilPestanas;
  // KeyPreview: las teclas de las pestanas embebidas llegan aqui y se
  // reenvian al formulario de la pestana activa (PrincipalKeyPress).
  OnKeyPress := PrincipalKeyPress;
end;

function TfrmMtoPrincipal.GetParametrosAppEdicion: IParametrosEdicion;
begin
  Result := FComposicion.ParametrosAppEdicion;
end;

function TfrmMtoPrincipal.GetParametrosCajaEdicion: IParametrosEdicion;
begin
  Result := FComposicion.ParametrosCajaEdicion;
end;

procedure TfrmMtoPrincipal.PrepararContextoAplicacion(
  const AContextoSesion: IContextoSesionAplicacion;
  out AIdentidad: TIdentidadSesion;
  out AUbicacion: TUbicacionSesion);
begin
  if not Assigned(AContextoSesion) then
    raise EArgumentNilException.Create(
      SErrorContextoInicioSesionNoProporcionado);
  AsignarContextoSesion(AContextoSesion);
  AIdentidad := ContextoSesion.Identidad;
  AUbicacion := ContextoSesion.Ubicacion;
  FAppEvents := TApplicationEvents.Create(Self);
  FAppEvents.OnException := AppException;
  FSavedNCMValid := False;
  FAppEvents.OnIdle := ApplicationEvents1Idle;
  FAppEvents.OnMessage := AppMessage;
  Application.HookMainWindow(AtenderMensajeVentanaAplicacion);
  FreeAndNil(FPresentacionInicio);
  FPresentacionInicio := TPresentacionInicioPrincipal.Create(
    Self,
    pcPrincipal,
    imgFondoLogo,
    LookAndFeelController1,
    dxSkinController1,
    RegistroLog);
end;

procedure TfrmMtoPrincipal.MostrarSplashInicio;
begin
  if not EsPuestoIA then
    FPresentacionInicio.MostrarSplash;
end;

procedure TfrmMtoPrincipal.ActualizarTitulosTarifas;
begin
  // Los catálogos anteriores conservan los nombres de Archivo y Otros.
  if Assigned(Traducciones) and
    SameText(Traducciones.Idioma, IDIOMA_ESPANOL) then
  begin
    if SameText(StripHotkey(mnuTarifas.Caption), 'Tarifas') then
      mnuTarifas.Caption := 'Definición de tarifas';
    if SameText(StripHotkey(mnuSesionesCambioTarifa.Caption),
      'Sesiones de cambio de tarifa') then
      mnuSesionesCambioTarifa.Caption := 'Sesiones de tarifas';
  end;
end;

procedure TfrmMtoPrincipal.AplicarTraduccionActual;
begin
  inherited;
  ActualizarTitulosTarifas;
  if Assigned(FormManager) then
    FormManager.ActualizarTitulos;
  if Assigned(FPanelModoDemo) then
  begin
    ActualizarTextoModoDemo;
    AjustarBarraEstado;
  end;
end;

procedure TfrmMtoPrincipal.ActualizarTextoModoDemo;
begin
  FPanelModoDemo.Text := Format(SModoDemo, [LIMITE_FACTURAS_DEMO_DIA]);
end;

procedure TfrmMtoPrincipal.CrearInfraestructuraAplicacion;
begin
  FormManager := TEmbeddedFormManager.Create(Self.pcPrincipal);
  FGestorExcepciones := CrearGestorExcepcionesAplicacion(
    ContextoSesion,
    RegistroLog,
    CrearPresentacionExcepcionesAplicacionVcl);
  FComposicion := TComposicionAplicacion.Create(
    Self,
    FFabricaConexiones,
    ContextoSesion,
    RegistroLog,
    PreviewTicket,
    TRegistroMonitorSQLLog.Create(
      RegistroLog,
      TVisorMonitorSQLMemo.Create(cxMemo1)),
    FGestorExcepciones,
    Self as IPresentacionOperacionesAplicacion);
  AsignarConfiguracionCampos(FComposicion.ConfiguracionCampos);
  FCoordinadorOperaciones := FComposicion.Operaciones;
  AsignarMonitorSQL(FComposicion.MonitorSQL);
  RegistroLog.AsignarMonitorSQL(FComposicion.MonitorSQL);
  AsignarConexiones(FComposicion.Conexiones);
  AsignarUnidadesMedida(FComposicion.Unidades);
  AsignarAuditoriaDatos(FComposicion.AuditoriaDatos);
  tmr1Timer(nil);
  FComposicion.CrearPerfiles;
  AsignarPerfilesUsuario(FComposicion.ServiciosPerfiles);
end;

procedure TfrmMtoPrincipal.CrearParametrosSesion(
  const AResultadoLicencia: TResultadoLicenciaAplicacion);
begin
  FComposicion.CrearParametros(AResultadoLicencia);
  AsignarParametros(
    FComposicion.ParametrosApp,
    FComposicion.ParametrosCaja);
  AsignarTraducciones(FComposicion.Traducciones);
  AplicarIdiomaFastReport(Traducciones.Idioma);
  // Evita que VCL añada aceleradores latinos a los menús en chino.
  if SameText(Traducciones.Idioma, 'zh-CN') then
    jvMnMenuPrin.AutoHotkeys := maManual;
  Traducciones.Aplicar(Self);
  ActualizarTitulosTarifas;
  FPresentacionInicio.AplicarTraduccionesSplash(Traducciones);
end;

procedure TfrmMtoPrincipal.CrearServiciosSesion;
begin
  FComposicion.CrearServiciosSesion;
  AsignarFotosArticulos(FComposicion.Fotos);
  AsignarFiltrosGuardados(FComposicion.ServiciosFiltros);
end;

procedure TfrmMtoPrincipal.ComprobarConfiguracionFiscal;
begin
  FComposicion.ComprobarConfiguracionFiscal(
    oVersion,
    AvisarFalloSincronizacionSif);
end;

procedure TfrmMtoPrincipal.AvisarFalloSincronizacionSif(AMensaje: string);
begin
  MessageDlg_fza(
    Format(SAvisoSincronizacionInstalacionSifFallida, [oVersion, AMensaje]),
    mtWarning, [mbOK], 0);
end;

procedure TfrmMtoPrincipal.CargarDatosArranque;
var
  sErrorPermisos: string;
begin
  sErrorPermisos := FComposicion.CargarDatosArranque;
  AsignarInformesGuiasCache(FComposicion.InformesGuias);
  AsignarPermisos(FComposicion.Permisos);
  if sErrorPermisos <> '' then
    AvisarFalloCargaPermisos(sErrorPermisos);
end;

procedure TfrmMtoPrincipal.RegistrarFabricasPantallas;
begin
  FInyeccionMantenimientos := TInyeccionMantenimientosRaiz.Create(
    Self,
    FComposicion);
  FInyeccionMantenimientos.RegistrarFabricas;
  FInyeccionCaja := TInyeccionCajaRaiz.Create(Self, FComposicion,
    function: TUbicacionSesion
    begin
      Result := FUbicacionMenuCaja;
      if (Result.Empresa = '') or (Result.Almacen = '') or
         (Result.Caja = '') then
        Result := ContextoSesion.Ubicacion;
    end);
  FInyeccionCaja.RegistrarFabricas;
  FInyeccionConfiguracion := TInyeccionConfiguracionRaiz.Create(
    Self,
    FComposicion);
  FInyeccionConfiguracion.RegistrarFabricas;
end;

function TfrmMtoPrincipal.OperarTarifaAsistente(
  APorcentaje: Double): string;
begin
  if FSesionBloqueada or FCierreEnCurso or Application.Terminated or
    ContextoSesion.CerrandoAplicacion or (Application.ModalLevel > 0) then
    Result := 'Sesión no disponible. Revisa ViraCash.'
  else if EsPuestoIA and (FAmbitoIA <> AmbitoAsistente) then
    Result := 'El ámbito de la sesión ha cambiado. Reinicia el chat.'
  else if not (FormManager.FormActivo is TfrmMtoTarifasCambios) then
    Result := 'Abre Sesiones de cambios de tarifa y selecciona las líneas.'
  else
  begin
    Result := TfrmMtoTarifasCambios(FormManager.FormActivo)
      .OperarSeleccionAsistente(APorcentaje);
    if APorcentaje >= 0 then
      RegistroLog.RegistrarInformacion(Format(
        'Asistente de tarifas. Usuario %s, descuento %.2f %%. %s',
        [IdentidadSesion.Usuario, APorcentaje, Result]));
  end;
end;

type
  TEdicionEnlaceIA = class(TfrmMtoGen);

function HayEdicionAsistente: Boolean;
var
  I: Integer;
  F: TForm;
begin
  Result := False;
  for I := 0 to Screen.FormCount - 1 do
  begin
    F := Screen.Forms[I];
    if (F is TfrmMtoGen) and Assigned(TfrmMtoGen(F).dsTablaG) and
      Assigned(TfrmMtoGen(F).dsTablaG.DataSet) and
      TfrmMtoGen(F).dsTablaG.DataSet.Active and
      ((TfrmMtoGen(F).dsTablaG.State in [dsEdit, dsInsert]) or
      TEdicionEnlaceIA(F).HayEdicionesPendientes or
      TEdicionEnlaceIA(F).HayEditorGridModificado) then
      Result := True;
  end;
end;

function TfrmMtoPrincipal.AbrirEnlaceIA(const ATexto: string): string;
var
  D: TEnlaceDocumentoIA;
  Menu: TMenuItem;
  Pantalla, Clave, Empresa, Restriccion, Ambito: string;
  Verificado, EsArticulo, Encontrado: Boolean;
  Abierto: TForm;

  function Disponible: Boolean;
  begin
    Result := not EsPuestoIA and not FSesionBloqueada and
      ((FAmbitoIA = '') or (FAmbitoIA = Ambito)) and
      not FCierreEnCurso and not Application.Terminated and
      (Application.ModalLevel = 0) and (Ambito = AmbitoAsistente) and
      Assigned(Menu) and Menu.Visible and Menu.Enabled and
      PuedeAbrirMenu(Menu, True);
  end;

  function Coincide(F: TForm): Boolean;
  var
    Datos: TDataSet;
    function Valor(const AClave: string): string;
    var
      Campo: TField;
    begin
      Campo := Datos.FindField(AClave + '_' + D.Sufijo);
      Result := '';
      if Assigned(Campo) then
        Result := Trim(Campo.AsString);
    end;
  begin
    Result := (F is TfrmMtoGen) and (F = FormManager.FormActivo);
    if Result then
    begin
      Datos := TfrmMtoGen(F).dsTablaG.DataSet;
      Result := Assigned(Datos) and Datos.Active and not Datos.IsEmpty;
      if Result then
      begin
        if EsArticulo then
          Result := Assigned(Datos.FindField('CODIGO_ART_ART')) and
            (Trim(Datos.FieldByName('CODIGO_ART_ART').AsString) = Clave)
        else
          Result := SameText(Valor('CODIGO_EMP'), D.Empresa) and
            SameText(Valor('CODIGO_ALM'), D.Almacen) and
            (Valor('SERIE') = D.Serie) and (Valor('NUMERO') = D.Numero);
      end;
    end;
  end;

begin
  Result := 'Referencia no válida. Usa ART/CODIGO o FC/1/A1/00009.';
  EsArticulo := LeerEnlaceArticuloIA(ATexto, Clave);
  if D.Leer(ATexto) or EsArticulo then
  begin
    Menu := nil;
    case IndexStr(D.Tipo, ['FC', 'FP', 'PE', 'PC', 'AV', 'AB', 'AC',
      'DC', 'SE', 'PV', 'IN']) of
      0: Menu := mnuFacturas;
      1: Menu := Facturas1;
      2: Menu := mnuPedidosVenta;
      3: Menu := Pedidos1;
      4: Menu := mnuAlbaranesVenta;
      5, 6: Menu := Albaranes1;
      7: Menu := Devoluciones1;
      8: Menu := Sesiones1;
      9: Menu := mnuPresupuestosVenta;
      10: Menu := mnuInventarios;
    end;
    Ambito := AmbitoAsistente;
    Empresa := Trim(ContextoSesion.Ubicacion.Empresa);
    Restriccion := AlmacenRestringido(ContextoSesion, ParametrosApp);
    if EsArticulo then
    begin
      Menu := mnuArticulos;
      Result := 'Artículo no disponible. Revisa el código o tus permisos.';
      Encontrado := Disponible and (Empresa <> '') and
        LocalizarArticuloIA(FComposicion.Conexiones, ATexto, Clave);
    end
    else
    begin
      Result := 'Documento no disponible en la empresa activa (' + Empresa +
        '). Revisa la referencia, tus permisos o si hay coincidencias ' +
        'en varios almacenes.';
      if (D.Tipo = 'FC') and not Disponible then
        Menu := mnuFacturasSimplif;
      Encontrado := Disponible and LocalizarDocumentoIA(
        FComposicion.Conexiones, Empresa, Restriccion, D);
      Clave := D.Serie + ',' + D.Numero;
    end;
    if Encontrado then
    begin
      if D.Tipo = 'FC' then
      begin
        Clave := D.Numero + ',' + D.Serie;
        if ResolverCallFactura(
          CrearResolutorDestinoFacturaUniDAC(ConexionPrincipal),
          D.Numero, D.Serie) = 'FacturasSimplif' then
          Menu := mnuFacturasSimplif
        else
          Menu := mnuFacturas;
      end;
      Pantalla := RegistroPantallas.CallRegistrado(Menu);
      if Disponible and (Pantalla <> '') then
      begin
        Result := 'Hay una ficha en edición. Termínala y pulsa el enlace ' +
          'de nuevo. Se mantiene la ficha actual.';
        if not HayEdicionAsistente then
        begin
          Abierto := nil;
          Application.Restore;
          SetForegroundWindow(Handle);
          ShowMto(Self, Pantalla, Clave,
            procedure(F: TForm)
            begin
              Abierto := F;
            end, True);
          Verificado := Coincide(Abierto);
          Result := 'No se ha podido verificar la referencia en la ' +
            'ficha. Comprueba los filtros antes de continuar.';
          if Verificado and Disponible then
          begin
            if EsArticulo then
              Result := 'Ficha del artículo ' + Clave +
                ' abierta en tu ventana de ViraCash.'
            else
              Result := 'Documento abierto en tu ventana de ViraCash.';
          end;
        end;
      end;
    end;
  end;
end;

function TfrmMtoPrincipal.PuedePrepararListadoIA: Boolean;
var
  Item: TMenuItem;
begin
  Result := not EsPuestoIA and not FSesionBloqueada and
    not FCierreEnCurso and not Application.Terminated and
    not ContextoSesion.CerrandoAplicacion and (Application.ModalLevel = 0)
    and (FAmbitoListadoIA = AmbitoAsistente) and
    ((FAmbitoIA = '') or (FAmbitoIA = FAmbitoListadoIA)) and
    Assigned(FMenuListadoIA) and PuedeAbrirMenu(FMenuListadoIA, True);
  if Result and (FMenuListadoIA = mnuCajaPagosHist) then
    Result := PermiteAlta(mnuCajaPagosHist, apmImprimir);
  Item := FMenuListadoIA;
  while Result and Assigned(Item) and Assigned(Item.Parent) do
  begin
    Result := Item.Visible and Item.Enabled;
    Item := Item.Parent;
  end;
end;

function TfrmMtoPrincipal.PermiteAlta(Item: TMenuItem;
  Accion: TAccionPermisoMto): Boolean;
var
  Registro, Codigo: string;
begin
  Registro := FComposicion.RegistroPantallas.CallRegistrado(Item);
  Codigo := CodigoPermisoMto(Registro, Accion);
  Result := (Registro <> '') and Item.Visible and Item.Enabled and
    PuedeAbrirMenu(Item) and
    Permisos.TienePermiso(Codigo, PermisoAusenteCodigo(Codigo));
end;

function TfrmMtoPrincipal.PuedeInventarioIA(
  const AEmpresa, AAlmacen: string; AExcel: Boolean): Boolean;
var
  Empresa, Almacen: string;
begin
  Empresa := EmpresaRestringida(ContextoSesion, ParametrosApp);
  Almacen := AlmacenRestringido(ContextoSesion, ParametrosApp);
  Result := (FMenuListadoIA = mnuInventarios) and PuedePrepararListadoIA and
    UsuarioSesionVigente(Permisos) and
    ((AExcel and PermiteAlta(mnuInventarios, apmExcel)) or
     (not AExcel and PermiteAlta(mnuInventarios) and
      PermiteAlta(mnuInventarios, apmModificar))) and
    PuedeAbrirMenu(mnuArticulos) and (AEmpresa <> '') and (AAlmacen <> '')
    and (AEmpresa = Trim(ContextoSesion.Ubicacion.Empresa)) and
    ((Empresa = '') or (Empresa = AEmpresa)) and
    ((Almacen = '') or SameText(Almacen, AAlmacen)) and
    (CajaRestringida(ContextoSesion, ParametrosApp) = '');
end;

// El canal puede contestar al chat antes de entrar en el bucle modal.
// El mensaje no contiene punteros ni instrucciones procedentes del modelo.
procedure TfrmMtoPrincipal.MostrarListadoIA(var AMensaje: TMessage);
var
  Formulario, Ficha: TForm;
  Vista: TfrmModalAddBlockInventario;
begin
  if Assigned(FListadoIA) then
  begin
    Formulario := FListadoIA;
    FListadoIA := nil;
    try
      if PuedePrepararListadoIA then
      begin
        Application.Restore;
        SetForegroundWindow(Handle);
        if Formulario is TfrmModalAddBlockInventario then
        begin
          Vista := TfrmModalAddBlockInventario(Formulario);
          Ficha := FormManager.FormActivo;
          if (Ficha is TfrmMtoInventarios) and
            PuedeInventarioIA(Vista.Empresa, Vista.Almacen) and
            (Vista.ShowModal = mrOk) then
          begin
            if (FormManager.FormActivo <> Ficha) or
              not PuedeInventarioIA(Vista.Empresa, Vista.Almacen) then
              raise EArgumentException.Create(
                'La sesión cambió. No se creó el inventario.');
            TfrmMtoInventarios(Ficha).CrearConRecuentoIA(Vista);
          end;
        end
        else
          Formulario.ShowModal;
      end;
    finally
      Formulario.Free;
    end;
  end;
end;

function TfrmMtoPrincipal.VentasDiaIA(AArgs: TJSONObject): string;
var
  Empresa, Almacen, Destino: string;
  Ficha: TForm;
begin
  if Assigned(FListadoIA) or (Application.ModalLevel <> 0) then
    raise EArgumentException.Create('Cierra primero el diálogo actual.');
  Empresa := Trim(ContextoSesion.Ubicacion.Empresa);
  Almacen := Trim(AArgs.GetValue<string>('almacen'));
  Destino := AArgs.GetValue<string>('destino');
  if (Empresa = '') or (Almacen = '') or
    not MatchStr(Destino, ['buscar', 'listado']) then
    raise EArgumentException.Create('Revisa la empresa y el almacén.');
  FAmbitoListadoIA := AmbitoAsistente;
  if Destino = 'buscar' then
    FMenuListadoIA := mnuCajaOperacionesHist
  else
    FMenuListadoIA := mnuListadoOperacionesVenta;
  if not PuedePrepararListadoIA then
    raise EArgumentException.Create('Revisa el acceso a las ventas del TPV.');
  if Destino = 'listado' then
  begin
    FListadoIA := FInyeccionCaja.InformeVentas(Empresa, Almacen, Date, Date);
    if not PuedePrepararListadoIA or
      not PostMessage(Handle, WM_MOSTRAR_LISTADO_IA, 0, 0) then
    begin
      FreeAndNil(FListadoIA);
      raise EArgumentException.Create('No se pudo abrir el listado.');
    end;
    Result := 'Listado de operaciones de venta preparado. Sin imprimir.';
  end
  else
  begin
    Ficha := FormManager.FormActivo;
    if (Ficha is TfrmMtoGen) and
      (TEdicionEnlaceIA(Ficha).HayEdicionesPendientes or
       TEdicionEnlaceIA(Ficha).HayEditorGridModificado) then
      raise EArgumentException.Create('Termina la edición antes de abrir.');
    if not (Ficha is TfrmMtoCajaOperacionesHist) then
      ShowMto(Self, 'CajaOperacionesHist', '',
        procedure(Abierta: TForm)
        begin
          Ficha := Abierta;
        end, True);
    if not (Ficha is TfrmMtoCajaOperacionesHist) or
      (FormManager.FormActivo <> Ficha) or not PuedePrepararListadoIA then
      raise EArgumentException.Create('No pude abrir Buscar / Modificar.');
    TfrmMtoCajaOperacionesHist(Ficha).VerVentasDia(Empresa, Almacen);
    Application.Restore;
    SetForegroundWindow(Handle);
    Result := 'Buscar / Modificar · ventas del día. Operaciones: ' +
      IntToStr(TfrmMtoGen(Ficha).cxGrdDBTabPrin.DataController.
        FilteredRecordCount) + '.';
  end;
  Result := Result + sLineBreak + DateToStr(Date) + ' · Empresa ' +
    Empresa + ' · Almacén ' + Almacen;
end;

function TfrmMtoPrincipal.PrepararInformeIA(AArgs: TJSONObject;
  AProponer: Boolean): string;
var
  Desde, Hasta: TDateTime;
  Listado, Periodo, Almacen, Filtros: string;
begin
  if Assigned(FListadoIA) or (Application.ModalLevel <> 0) then
    raise EArgumentException.Create('Cierra primero el diálogo actual.');
  FAmbitoListadoIA := AmbitoAsistente;
  Listado := AArgs.GetValue<string>('listado');
  Filtros := Trim(AArgs.GetValue<string>('filtros'));
  Periodo := AArgs.GetValue<string>('periodo');
  if Listado = 'pagos_tpv' then
    FMenuListadoIA := mnuCajaPagosHist
  else if Listado = 'operaciones_tpv' then
    FMenuListadoIA := mnuListadoOperacionesVenta
  else if Listado = 'ventas_mayor' then
    FMenuListadoIA := mnuLisVentas
  else
    FMenuListadoIA := MenuListadoIA(Self, Listado);
  if not PuedePrepararListadoIA then
    raise EArgumentException.Create('El listado no está disponible ' +
      'con los permisos actuales.');
  if MatchStr(Listado, ['pagos_tpv', 'operaciones_tpv', 'ventas_mayor']) then
  begin
    PeriodoFiltroIA(Periodo, Desde, Hasta);
    Hasta := Hasta - 1;
    Almacen := '';
    if (Listado = 'operaciones_tpv') and
      StartsText('almacen=', Filtros) and (Pos(';', Filtros) = 0) then
    begin
      Almacen := Trim(Copy(Filtros, 9, MaxInt));
      if Almacen = '' then
        raise EArgumentException.Create('Falta el almacén.');
    end
    else if Filtros <> '' then
      raise EArgumentException.Create('El listado no admite ese filtro.');
    if Listado = 'pagos_tpv' then
      FListadoIA := FInyeccionCaja.InformePagos(Desde, Hasta)
    else if Listado = 'operaciones_tpv' then
      FListadoIA := FInyeccionCaja.InformeVentas(
        Trim(ContextoSesion.Ubicacion.Empresa), Almacen, Desde, Hasta)
    else
    begin
      FListadoIA := TfrmModalListadoVentas.Create(Self);
      try
        TfrmModalListadoVentas(FListadoIA).PrepararPeriodo(Desde, Hasta);
      except
        FreeAndNil(FListadoIA);
        raise;
      end;
    end;
    Result := 'Listado preparado en tu ventana de ViraCash. ' +
      DateToStr(Desde) + ' a ' + DateToStr(Hasta);
    if Listado = 'pagos_tpv' then
      Result := Result + '. Incluye todos los tipos de operación de caja.';
  end
  else
    FListadoIA := PrepararListadoIA(Self, FMenuListadoIA,
      FComposicion.Conexiones, Trim(ContextoSesion.Ubicacion.Empresa),
      AArgs, Result);
  if AProponer then
  begin
    FreeAndNil(FListadoIA);
    if not PuedePrepararListadoIA then
      raise EArgumentException.Create('La sesión ha cambiado.');
    Result := 'Te propongo «' +
      StringReplace(FMenuListadoIA.Caption, '&', '', [rfReplaceAll]) +
      '» para ' + Periodo + '.';
    if MatchStr(Listado, ['ventas_familia_proveedor',
      'ventas_proveedor_familia']) then
      Result := Result + sLineBreak +
        TNivelesRankingIA.Desde(Copy(Listado, 8, MaxInt)).Titulo;
    if Filtros <> '' then
      Result := Result + sLineBreak + 'Filtros · ' + Filtros;
    AArgs.AddPair('_propuesta', TJSONTrue.Create);
  end
  else if not PuedePrepararListadoIA or
    not PostMessage(Handle, WM_MOSTRAR_LISTADO_IA, 0, 0) then
  begin
    FreeAndNil(FListadoIA);
    raise EArgumentException.Create('No se pudo abrir el listado.');
  end;
end;

function TfrmMtoPrincipal.OperarVentanaAsistente(const AOrden: string;
  AArgs: TJSONObject): string;
var
  Ventana: TForm;
  Repo: TRepositorioPaginas;
  Filtro: TFiltroCatalogoIA;
  Lote: TCatalogoIA;
  Llamada, PermisoExcel, Ambito, Alcance, Resumen, Detalle: string;
  Comparativa: TFiltroProveedoresIA;
  FilasExcel, FilasJson: string;
  TablaJson: TJSONObject;
  Galeria: TJSONArray;
  ConPedidos, ConVentas, ConFamilias, ConPagos: Boolean;
  Contacto: TContactoError;
  Alta: TSolicitudAltaIA;

  function GestionarFiltro: string;
  var
    Plan: TFiltroChatIA;
    Ficha: TForm;
    Empresa, Marca, Codigo, Nombre, Indice, Destino, Regla: string;
    Compra, Automatico: Boolean;

    function Autorizado: Boolean;
    begin
      Result := not EsPuestoIA and (Application.ModalLevel = 0) and
        (Marca = AmbitoAsistente) and not FSesionBloqueada and
        ((FAmbitoIA = '') or (FAmbitoIA = Marca)) and
        (Empresa <> '') and not FCierreEnCurso;
      if Result and Compra then
        Result := Albaranes1.Enabled and Albaranes1.Visible and
          PuedeAbrirMenu(Albaranes1, True) and PuedeVerCostes(Permisos)
      else if Result then
        Result := (Ficha is TfrmMtoGen) and
          not MatchStr(Ficha.ClassName, ['TfrmMtoUsuarios',
          'TfrmMtoUsuariosPerfiles', 'TfrmMtoPermisos']) and
          (TEdicionEnlaceIA(Ficha).CallPantalla <> '') and
          ComprobarAccesoMto(Self, TEdicionEnlaceIA(Ficha).CallPantalla);
    end;

    function Aplicar(const AId: string; Volver: Boolean): string;
    begin
      Result := 'Revisa la empresa, los permisos o la ficha activa.';
      Compra := Plan.EsAlbaranes;
      if not Plan.Vigente(Marca, AId, Volver) then
        Result := 'Esta propuesta ya no está vigente. Pide otra.'
      else if Autorizado then
      begin
        if (Ficha is TfrmMtoGen) and
          (TEdicionEnlaceIA(Ficha).HayEdicionesPendientes or
           TEdicionEnlaceIA(Ficha).HayEditorGridModificado) then
          raise EArgumentException.Create('Termina la edición antes de ' +
            'filtrar la lista.');
        if Compra and not Volver and
          (not Assigned(Ficha) or
          (Ficha.ClassName <> 'TfrmMtoAlbaranesCompra')) then
        begin
          Ficha := nil;
          ShowMto(Self, 'AlbaranesCompra', '',
            procedure(Abierta: TForm)
            begin
              Ficha := Abierta;
            end, True);
        end;
        if Autorizado and (Ficha is TfrmMtoGen) and
          (FormManager.FormActivo = Ficha) and
          not TEdicionEnlaceIA(Ficha).HayEdicionesPendientes and
          not TEdicionEnlaceIA(Ficha).HayEditorGridModificado then
        begin
          Result := Plan.Aplicar(Ficha, Marca, AId, Volver);
          if not Volver then
            Result := Result + sLineBreak + 'Empresa ' + Empresa;
          Application.Restore;
          SetForegroundWindow(Handle);
        end
        else
          Result := 'Revisa la ficha activa o termina la edición.';
      end;
    end;

  begin
    Plan := FiltroChatIA(Self);
    Ficha := Ventana;
    Empresa := Trim(ContextoSesion.Ubicacion.Empresa);
    Marca := AmbitoAsistente;
    Result := 'Revisa la empresa y los permisos o abre la lista del ' +
      'mantenimiento en tu ventana.';
    Automatico := AOrden = 'abrir_albaranes';
    if Automatico or (AOrden = 'proponer_filtro') then
    begin
      if Automatico then
      begin
        Destino := 'albaranes_compra';
        Regla := Trim(AArgs.GetValue<string>('periodo'));
      end
      else
      begin
        Destino := AArgs.GetValue<string>('destino');
        Regla := Trim(AArgs.GetValue<string>('condiciones'));
      end;
      Nombre := Trim(AArgs.GetValue<string>('proveedor'));
      Compra := Destino = 'albaranes_compra';
      if Compra then
        Result := 'Revisa la sesión y los permisos de Compras / Albaranes.'
      else if (Destino <> 'actual') or (Nombre <> '') then
        raise EArgumentException.Create('Revisa el destino del filtro.');
      if Autorizado then
      begin
        Codigo := '';
        if Compra then
          Codigo := ProveedorFiltroIA(FComposicion.Conexiones,
            AArgs.GetValue<string>('proveedor'), Nombre);
        if Autorizado then
        begin
          Result := Plan.Proponer(Ficha, Marca, Regla, Codigo, Nombre,
            AArgs) + sLineBreak + 'Empresa ' + Empresa;
          if Automatico then
          begin
            Indice := AArgs.GetValue<string>('_filtro');
            Result := Aplicar(Indice, False);
            if Plan.Vigente(Marca, Indice, True) then
              AArgs.AddPair('_aplicado', TJSONTrue.Create);
          end;
        end;
      end;
    end
    else
      Result := Aplicar(AArgs.GetValue<string>('id'),
        AOrden = 'restaurar_filtro_local');
  end;

  function PuedeConsultarCatalogo: Boolean;
  begin
    Result := not FSesionBloqueada and not FCierreEnCurso and
      (Llamada <> '') and mnuArticulos.Enabled and mnuArticulos.Visible and
      PuedeAbrirMenu(mnuArticulos) and Permisos.TienePermiso(
        PermisoExcel, PermisoAusenteCodigo(PermisoExcel)) and
      (Filtro.Empresa <> '') and
      (Filtro.Empresa = Trim(ContextoSesion.Ubicacion.Empresa)) and
      (Filtro.Almacen = AlmacenRestringido(ContextoSesion, ParametrosApp))
      and (Filtro.Caja = CajaRestringida(ContextoSesion, ParametrosApp));
  end;

  function EmpresaPermitida: string;
  begin
    Result := EmpresaRestringida(ContextoSesion, ParametrosApp);
    if (Result = '') and (Alcance = 'actual') then
      Result := Filtro.Empresa;
  end;

  function PermisoBusqueda: Boolean;
  begin
    Result := mnuArticulosSimilares.Visible and mnuArticulosSimilares.Enabled
      and mnuArticulosSimilares.Parent.Visible and
      mnuArticulosSimilares.Parent.Enabled and
      PuedeAbrirMenu(mnuArticulosSimilares, False);
  end;

  function VarianteVisible: string;
  var
    Articulo, Sku: string;
  begin
    Result := '';
    if PermisoBusqueda and (Ventana is TfrmBase) and Ventana.Showing and
      Ventana.Enabled and (Application.ModalLevel = 0) then
    begin
      TfrmBase(Ventana).ResolverArtSkuStock(Articulo, Sku);
      if Trim(Sku) <> '' then
        AArgs.AddPair('talla',
          TallaVarianteIA(FComposicion.Conexiones, Trim(Sku)));
    end;
  end;

  function ConsultarZapatos: string;
  var
    Texto: string;

    function Autorizado: Boolean;
    begin
      Result := (Ambito = AmbitoAsistente) and (Filtro.Empresa <> '') and
        (Filtro.Empresa = Trim(ContextoSesion.Ubicacion.Empresa)) and
        (EmpresaPermitida = Filtro.Empresa) and PermisoBusqueda and
        (Filtro.Almacen = AlmacenRestringido(ContextoSesion, ParametrosApp));
    end;

  begin
    Ambito := AmbitoAsistente;
    Alcance := 'actual';
    Filtro.Empresa := Trim(ContextoSesion.Ubicacion.Empresa);
    Filtro.Almacen := AlmacenRestringido(ContextoSesion, ParametrosApp);
    Result := 'Revisa la empresa y el permiso de búsqueda de Ctrl+E.';
    if Autorizado then
    begin
      Texto := StockZapatosTallaIA(FComposicion.Conexiones,
        Filtro.Empresa, Filtro.Almacen, AArgs.GetValue<string>('talla'),
        AArgs.GetValue<string>('estilo'));
      Result := 'La sesión ha cambiado. Consulta cancelada.';
      if Autorizado then
        Result := Texto;
    end;
  end;

  function PuedeConsultarCompra: Boolean;
  begin
    Result := (Ambito = AmbitoAsistente) and (Filtro.Empresa <> '') and
      (Filtro.Empresa = Trim(ContextoSesion.Ubicacion.Empresa)) and
      (EmpresaPermitida = Filtro.Empresa) and
      (Filtro.Almacen = AlmacenRestringido(ContextoSesion, ParametrosApp))
      and (CajaRestringida(ContextoSesion, ParametrosApp) = '') and
      Pedidos1.Parent.Visible and Pedidos1.Parent.Enabled and
      PermiteAlta(Pedidos1, apmExcel) and PuedeVerCostes(Permisos);
  end;

  function ConsultarCompra: string;
  var
    Json, Texto: string;
  begin
    Ambito := AmbitoAsistente;
    Alcance := 'actual';
    Filtro.Empresa := Trim(ContextoSesion.Ubicacion.Empresa);
    Filtro.Almacen := AlmacenRestringido(ContextoSesion, ParametrosApp);
    Result := 'Revisa la empresa y los permisos de consulta y ' +
      'exportación de Pedidos de compra.';
    if PuedeConsultarCompra then
    begin
      Texto := UltimoPedidoCompraIA(FComposicion.Conexiones,
        Filtro.Empresa, Filtro.Almacen,
        Trim(AArgs.GetValue<string>('proveedor')), Json);
      Result := 'La sesión ha cambiado. Consulta cancelada.';
      if PuedeConsultarCompra then
      begin
        Result := Texto;
        if Json <> '' then
          AArgs.AddPair('_consulta', TJSONObject.ParseJSONValue(Json));
      end;
    end;
  end;

  function MenuFicha(const Id: string): TMenuItem;
  var
    Componente: TComponent;
    Item: TMenuItem;
  begin
    Result := nil;
    if MatchStr(Id, ['mnuClientes', 'mnuArticulos', 'mnuProveedores',
      'mnuFamilias', 'mnuInventarios', 'Pedidos1', 'Albaranes1',
      'mnuPedidosVenta', 'mnuAlbaranesVenta', 'Sesiones1',
      'mnuSesionesCambioTarifa']) then
    begin
      Componente := FindComponent(Id);
      if Componente is TMenuItem then
      begin
        Item := TMenuItem(Componente);
        Result := Item;
        while Assigned(Item) and Assigned(Item.Parent) do
        begin
          if not Item.Visible or not Item.Enabled then
            Result := nil;
          Item := Item.Parent;
        end;
        if Assigned(Result) and not PuedeAbrirMenu(Result, False) then
          Result := nil;
      end;
    end;
  end;

  function AccionFichaVisible: string;
  var
    Item: TMenuItem;
    Id, Pantalla, Accion, Marca: string;
    Ficha: TForm;
    M: TfrmMtoGen;

    function MismaFicha: Boolean;
    begin
      Result := not FSesionBloqueada and not FCierreEnCurso and
        (Application.ModalLevel = 0) and (Marca = AmbitoAsistente) and
        (FormManager.FormActivo = Ficha) and (Ficha is TfrmMtoGen) and
        SameText(TEdicionEnlaceIA(Ficha).CallPantalla, Pantalla) and
        Ficha.Showing and Ficha.Enabled;
    end;

  begin
    Result := 'Ficha no disponible. Revisa tus permisos o cierra el diálogo.';
    Id := AArgs.GetValue<string>('menu');
    Accion := AArgs.GetValue<string>('accion');
    Marca := AmbitoAsistente;
    Item := MenuFicha(Id);
    if Assigned(Item) and (Application.ModalLevel = 0) and
      MatchStr(Accion, ['abrir', 'alta', 'nueva']) and
      PuedeAbrirMenu(mnuVerAsistenteAI, False) then
    begin
      Pantalla := FComposicion.RegistroPantallas.CallRegistrado(Item);
      if HayEdicionAsistente then
        Result := 'Hay una ficha en edición. Termínala antes de continuar.'
      else if (Pantalla <> '') and ((Accion = 'abrir') or
        PermiteAlta(Item, apmInsertar)) then
      begin
        Ficha := FormManager.FormActivo;
        if (Accion <> 'alta') and not MismaFicha then
        begin
          Ficha := nil;
          Application.Restore;
          ShowMto(Self, Pantalla, '',
            procedure(Abierta: TForm)
            begin
              Ficha := Abierta;
            end, True);
        end;
        Result := 'La ficha no está activa. No se ha iniciado el alta.';
        if MismaFicha then
        begin
          M := TfrmMtoGen(Ficha);
          SetForegroundWindow(Handle);
          if Accion = 'abrir' then
          begin
            if (M.dsTablaG.State = dsBrowse) and M.tsFicha.TabVisible and
              M.tsFicha.Enabled and not M.dsTablaG.DataSet.IsEmpty then
              M.pcPantalla.ActivePage := M.tsFicha;
            if M.pcPantalla.ActivePage = M.tsFicha then
              Result := 'Ficha abierta en tu ventana de ViraCash.'
            else
              Result := 'Lista abierta en tu ventana de ViraCash.';
          end
          else
          begin
            Result := 'El botón + no está disponible en esta ficha.';
            M.actInsertarRegistro.Update;
            if MismaFicha and not HayEdicionAsistente and
              PermiteAlta(Item, apmInsertar) and
              (M.dsTablaG.State = dsBrowse) and
              M.actInsertarRegistro.Visible and M.actInsertarRegistro.Enabled then
            begin
              M.actInsertarRegistro.Execute;
              Result := 'Comprueba la ficha. No he podido verificar el alta.';
              if MismaFicha and (M.dsTablaG.State = dsInsert) then
                Result := 'Ficha nueva sin guardar en tu ventana. ' +
                  'Completa los datos y pulsa Guardar o Cancelar.';
            end;
          end;
        end;
      end;
    end;
  end;

  procedure OpcionesFicha;
  var
    Acciones, Rutas: TJSONObject;
    Par: TJSONPair;
    Item: TMenuItem;
  begin
    Rutas := AArgs.GetValue('rutas') as TJSONObject;
    Acciones := AArgs.GetValue('acciones') as TJSONObject;
    if Assigned(Rutas) and Assigned(Acciones) then
    begin
      var Fichas := TJSONArray.Create;
      AArgs.AddPair('fichas', Fichas);
      for Par in Rutas do
      begin
        Item := MenuFicha(Par.JsonString.Value);
        if Assigned(Item) then
        begin
          var Pantalla := FComposicion.RegistroPantallas.CallRegistrado(Item);
          if Pantalla <> '' then
          begin
            Fichas.Add(Item.Name);
            if (Ventana is TfrmMtoGen) and
              SameText(TEdicionEnlaceIA(Ventana).CallPantalla, Pantalla)
              and Assigned(Acciones.GetValue('alta')) and
              Permisos.TienePermiso(CodigoPermisoMto(Pantalla, apmInsertar),
                PermisoAusenteCodigo(CodigoPermisoMto(Pantalla, apmInsertar)))
              then
              Acciones.AddPair('menuAlta', Item.Name);
          end;
        end;
      end;
    end;
  end;

  function PuedeVerPedidos: Boolean;
  var
    Registro, Exportar: string;
  begin
    Result := False;
    if mnuPedidosVenta.Visible and mnuPedidosVenta.Enabled then
    begin
      Registro := FComposicion.RegistroPantallas.CallRegistrado(
        mnuPedidosVenta);
      Exportar := CodigoPermisoMto(Registro, apmExcel);
      Result := (Registro <> '') and Ventas1.Visible and Ventas1.Enabled
        and mnuPedidosVenta.Visible and mnuPedidosVenta.Enabled and
        PuedeAbrirMenu(mnuPedidosVenta) and Permisos.TienePermiso(
        Exportar, PermisoAusenteCodigo(Exportar));
    end;
  end;

  function PuedeVerFamilias: Boolean;
  begin
    Result := mnuFamilias.Visible and mnuFamilias.Enabled and
      PuedeAbrirMenu(mnuFamilias);
  end;

  function PuedeVerMovimientos: Boolean;
  begin
    Result := mnuAlmacenInformes.Visible and mnuAlmacenInformes.Enabled
      and mnuMovVentasArt.Visible and mnuMovVentasArt.Enabled and
      PuedeAbrirMenu(mnuMovVentasArt);
  end;

  function PuedeDarAlta: Boolean;
  begin
    Result := EsPuestoIA and not FSesionBloqueada and not FCierreEnCurso
      and not Application.Terminated and (Application.ModalLevel = 0)
      and UsuarioSesionVigente(Permisos)
      and not ContextoSesion.CerrandoAplicacion
      and (Ambito = AmbitoAsistente) and (Ambito = FAmbitoIA)
      and (Alta.Usuario = IdentidadSesion.Usuario) and
      (Alta.Empresa <> '') and (Alta.Empresa = EmpresaPermitida) and
      (Alta.Empresa = Trim(ContextoSesion.Ubicacion.Empresa)) and
      (Alta.Restriccion = AlmacenRestringido(ContextoSesion, ParametrosApp))
      and (CajaRestringida(ContextoSesion, ParametrosApp) = '');
    if Result then
    begin
      if AOrden = 'servir_pedidos' then
        Result := PermiteAlta(mnuAlbaranesVenta)
      else if Alta.Tipo = 'SE' then
        Result := PermiteAlta(Sesiones1) and PuedeVerCostes(Permisos) and
          mnuCrearArtculosyunpedidoounalbarn.Visible and
          mnuCrearArtculosyunpedidoounalbarn.Enabled and
          PuedeAbrirMenu(mnuCrearArtculosyunpedidoounalbarn)
      else if Alta.Tipo = 'TAL' then
        Result := PermiteAlta(mnuAtributosConjuntos, apmModificar) and
          PermiteAlta(mnuVariaciones)
      else
      begin
        Result := PermiteAlta(mnuDocumentosTrabajo) and
          PuedeAbrirMenu(mnuArticulos);
        if Result then
          case IndexStr(Alta.Tipo, ['DT', 'ST', 'PC', 'AV', 'AB', 'DC']) of
            0: Result := True;
            1: Result := PermiteAlta(mnuSesionesCambioTarifa) and
              PuedeVerCostes(Permisos);
            2: Result := PermiteAlta(Pedidos1) and PuedeVerCostes(Permisos)
              and (not Alta.Faltas or PuedeVerPedidos) and
              ((Alta.Ranking = 0) or (PuedeVerMovimientos and
              PuedeConsultarCatalogo and ((Alta.Ambito = 'actual') or
              (Alta.EmpresaVentas = EmpresaRestringida(ContextoSesion,
                ParametrosApp)))));
            3: Result := PermiteAlta(mnuAlbaranesVenta);
            4: Result := PermiteAlta(Albaranes1) and PuedeVerCostes(Permisos);
            5: Result := PermiteAlta(Devoluciones1) and
              PuedeVerCostes(Permisos);
          else
            Result := False;
          end;
      end;
    end;
  end;

  function PedidoVentas(const Modo: string): string;
  var
    Compra: TCompraVentasIA;
    Fila: TLineaCompraVentasIA;
    Lineas: TJSONArray;
    Datos: TJSONObject;
    Propuesta, Estado, Numero, Firma: string;

    function Valor(Importe: Currency): TJSONNumber;
    begin
      Result := TJSONNumber.Create(
        CurrToStr(Importe, TFormatSettings.Invariant));
    end;

  begin
    if not MatchStr(Modo, ['vista', 'guardar']) and
      not Modo.StartsWith('guardar:') then
      raise EArgumentException.Create('Elige vista o guardar.');
    Propuesta := PrepararPedidoVentasIA(FComposicion.Conexiones, Alta,
      Compra);
    if not PuedeDarAlta then
      raise EArgumentException.Create('Cambió la sesión. Sin pedido.');
    // Un lote revisado se vincula a la propuesta y a su sesión.
    Firma := THashSHA2.GetHashString(string.Join(#0, [
      Ambito, Alta.Empresa, Alta.Usuario, Alta.Almacen, Alta.Periodo,
      Alta.Ambito, Compra.Serie, Compra.Proveedor, Propuesta]));
    if Modo.StartsWith('guardar:') and (Modo <> 'guardar:' + Firma) then
      raise EArgumentException.Create('La propuesta ha cambiado. ' +
        'Vuelve a revisar los pedidos antes de guardar.');
    Numero := '';
    Estado := 'propuesta';
    Result := 'Propuesta sin guardar.' + sLineBreak + Propuesta;
    if Modo <> 'vista' then
    begin
      ActualizarPermisosAplicacion(Permisos);
      if not PuedeDarAlta then
        raise EArgumentException.Create('Cambió la sesión. Sin pedido.');
      Result := GuardarAltaIA(FComposicion.Conexiones, ParametrosCaja,
        Alta, Propuesta, Numero);
      Estado := 'guardado';
    end;
    if not PuedeDarAlta then
      raise EArgumentException.Create('Cambió la sesión. Comprueba los ' +
        'pedidos en Compras antes de repetir.');
    Datos := TJSONObject.Create;
    AArgs.AddPair('_pedido', Datos);
    Datos.AddPair('estado', Estado);
    if Estado = 'propuesta' then
      Datos.AddPair('firma', Firma);
    if (Estado = 'guardado') and (Numero <> '') then
      Datos.AddPair('enlace', 'PC/' + Alta.Empresa + '/' + Compra.Serie +
        '/' + Numero);
    Datos.AddPair('empresa', Alta.Empresa);
    Datos.AddPair('almacen', Alta.Almacen);
    Datos.AddPair('periodo', Alta.Periodo);
    Datos.AddPair('ambito', Alta.Ambito);
    Datos.AddPair('alcance', Compra.Alcance);
    Datos.AddPair('proveedor', Compra.Proveedor);
    Datos.AddPair('serie', Compra.Serie);
    Datos.AddPair('numero', Numero);
    Datos.AddPair('solicitados', TJSONNumber.Create(Alta.Ranking));
    Datos.AddPair('conVentas', TJSONNumber.Create(Compra.Referencias));
    Datos.AddPair('unidades', Valor(Compra.Unidades));
    Datos.AddPair('importeSinIva', Valor(Compra.Importe));
    Datos.AddPair('omisiones', Compra.Omisiones);
    Lineas := TJSONArray.Create;
    Datos.AddPair('lineas', Lineas);
    for Fila in Compra.Lineas do
      Lineas.AddElement(TJSONObject.Create.AddPair('articulo', Fila.Articulo)
        .AddPair('sku', Fila.Sku).AddPair('descripcion', Fila.Descripcion)
        .AddPair('cantidad', Valor(Fila.Cantidad))
        .AddPair('coste', Valor(Fila.Coste))
        .AddPair('pendienteRecibir', Valor(Fila.Pendiente)));
  end;

  function NuevaPestana: string;
  var
    Destino, Titulo, Campos, Formato, Resumen: string;
    Item: TMenuItem;

    function Autorizado: Boolean;
    begin
      Result := EsPuestoIA and not FSesionBloqueada and not FCierreEnCurso
        and not Application.Terminated and (Application.ModalLevel = 0)
        and (Ambito = AmbitoAsistente) and (Ambito = FAmbitoIA) and
        UsuarioSesionVigente(Permisos) and Assigned(Item) and
        Item.Enabled and Item.Visible and PuedeAbrirMenu(Item, True) and
        Repo.PuedeDisenar;
    end;

  begin
    Ambito := AmbitoAsistente;
    Destino := Trim(AArgs.GetValue<string>('destino'));
    Titulo := Trim(AArgs.GetValue<string>('titulo'));
    Campos := Trim(AArgs.GetValue<string>('campos'));
    Formato := Trim(AArgs.GetValue<string>('filas'));
    case IndexStr(Destino, ['proveedores', 'clientes', 'articulos']) of
      0: Item := mnuProveedores;
      1: Item := mnuClientes;
      2: Item := mnuArticulos;
    else
      Item := nil;
    end;
    Result := 'Se necesita permiso de diseño de Consultoría y acceso ' +
      'al mantenimiento en la segunda instancia.';
    Repo := TRepositorioPaginas.Create(ConexionPrincipal, Permisos,
      IdentidadSesion.Usuario);
    try
      if Autorizado then
      begin
        Resumen := Repo.PestanaAsistente(Destino, Titulo, Campos, Formato,
          False);
        Result := 'Sin publicar. No se creó la pestaña.';
        if (Resumen <> '') and Autorizado then
          Result := Repo.PestanaAsistente(Destino, Titulo, Campos, Formato,
            True);
      end;
    finally
      Repo.Free;
    end;
  end;

  function PedidoPdfLocal: string;
  var
    Id, Origen, Carpeta, Pdf, Json, Empresa, Almacen, Referencia: string;
    Nombre, Nif, Razon, Codigo, Respuesta, Marca, AltaNueva: string;
    Pedido: TPedidoOcr;
    Paginas, Familias: TArray<string>;
    Modo: string;
    Unidades, Total: Double;
    Propuestas: Integer;
    Bien, Clasificar: Boolean;

    function Autorizado: Boolean;
    begin
      Result := not EsPuestoIA and not FSesionBloqueada and
        not FCierreEnCurso and (Application.ModalLevel = 0) and
        not Assigned(FListadoIA) and (Marca = AmbitoAsistente) and
        (Empresa <> '') and (Almacen <> '') and
        UsuarioSesionVigente(Permisos) and PuedeVerCostes(Permisos) and
        (Empresa = Trim(ContextoSesion.Ubicacion.Empresa)) and
        (Almacen = Trim(ContextoSesion.Ubicacion.Almacen)) and
        PermiteAlta(Sesiones1) and PermiteAlta(Sesiones1, apmModificar) and
        PermiteAlta(Pedidos1) and PuedeAbrirMenu(mnuProveedores) and
        (not Clasificar or (PermiteAlta(mnuArticulos, apmExcel) and
        mnuFamilias.Visible and mnuFamilias.Enabled and
        PuedeAbrirMenu(mnuFamilias))) and
        PuedeAbrirMenu(mnuCrearArtculosyunpedidoounalbarn) and
        (CajaRestringida(ContextoSesion, ParametrosApp) = '');
    end;

    // Los índices solo son válidos para estas líneas consolidadas y este
    // árbol. La IA nunca proporciona códigos de familia ni de artículo.
    function PrepararFamilias: string;
    var
      Codigos: TStringList;
      Datos: TJSONObject;
      Rutas, Filas, Seleccion: TJSONArray;
      Ruta, Firma: string;
      Linea: TLineaPedidoOcr;
      I, Opcion: Integer;
    begin
      Result := '';
      if (Length(Pedido.Lineas) = 0) or (Length(Pedido.Lineas) > 1500) then
        raise EArgumentException.Create('Revisa el número de líneas.');
      Codigos := TStringList.Create;
      Datos := TJSONObject.Create;
      try
        Rutas := TJSONArray.Create;
        Datos.AddPair('rutas', Rutas);
        for Ruta in FamiliasPedidoIA(FComposicion.Conexiones, Codigos) do
          Rutas.Add(Ruta);
        Filas := TJSONArray.Create;
        Datos.AddPair('lineas', Filas);
        for Linea in Pedido.Lineas do
          Filas.AddElement(TJSONObject.Create
            .AddPair('modelo', Linea.Modelo)
            .AddPair('descripcion', Linea.Descripcion)
            .AddPair('color', Linea.Color)
            .AddPair('foto', Linea.CodigoFoto));
        Firma := THashSHA2.GetHashString(string.Join(#0, [
          Marca, Id, Origen, Datos.ToJSON,
          THashSHA2.GetHashStringFromFile(Json)]));
        if Modo = 'analizar' then
        begin
          Datos.AddPair('firma', Firma);
          Result := Datos.ToJSON;
        end
        else
        begin
          Seleccion := AArgs.GetValue('familias') as TJSONArray;
          if (Firma <> AArgs.GetValue<string>('firma')) or
            (Seleccion.Count <> Filas.Count) then
            raise EArgumentException.Create('Cambió la sesión, el ' +
              'documento o el árbol de familias. Vuelve a adjuntar el PDF.');
          SetLength(Familias, Filas.Count);
          Propuestas := 0;
          for I := 0 to Seleccion.Count - 1 do
          begin
            if not (Seleccion.Items[I] is TJSONNumber) or
              not TryStrToInt(Seleccion.Items[I].Value, Opcion) or
              (Opcion < 0) or (Opcion > Codigos.Count) then
              raise EArgumentException.Create('Familia no válida.');
            if Opcion > 0 then
            begin
              Familias[I] := Codigos[Opcion - 1];
              Inc(Propuestas);
            end;
          end;
        end;
      finally
        Datos.Free;
        Codigos.Free;
      end;
    end;

    function Verificar: Boolean;
    var
      Linea: TLineaPedidoOcr;
      Talla: TTallaPedidoOcr;
      I: Integer;
    begin
      Pedido := TLectorPedidoOcr.Cargar(Json);
      Nombre := Trim(Pedido.RazonSocialProveedor);
      Nif := TRegEx.Replace(UpperCase(Pedido.NifProveedor),
        '[^A-Z0-9]', '');
      Referencia := Trim(Pedido.ReferenciaDocumento);
      Result := (Nombre <> '') and (Referencia <> '') and
        (Length(Nombre) <= 150) and (Length(Referencia) <= 80) and
        not TRegEx.IsMatch(Nombre + Referencia, '[\x00-\x1F]') and
        ((Origen = 'ia') or (Pedido.TieneValidacion and Pedido.Cuadra and
        not Pedido.RequiereRevision and
        (Trim(Pedido.AdvertenciasValidacion) = '') and
        (Trim(Pedido.InferenciasValidacion) = '')));
      Unidades := 0;
      Total := 0;
      Detalle := '';
      I := 0;
      for Linea in Pedido.Lineas do
      begin
        Inc(I);
        Result := Result and (Trim(Linea.Modelo) <> '') and
          (Linea.Cantidad > 0) and
          ((Linea.Moneda = '') or SameText(Linea.Moneda, 'EUR') or
          (Linea.Moneda = '€')) and (Length(Linea.Tallas) > 0);
        for Talla in Linea.Tallas do
          Result := Result and (Trim(Talla.Talla) <> '') and
            (Talla.Cantidad >= 0) and (Frac(Talla.Cantidad) = 0) and
            not Talla.TarifaConflictiva and ((Talla.Cantidad = 0) or
            (Talla.TienePrecioCompra and (Talla.PrecioCompra > 0)) or
            (not Talla.TienePrecioCompra and (Linea.PrecioCompra > 0)));
        Unidades := Unidades + Linea.Cantidad;
        Total := Total + TLectorPedidoOcr.ImporteLinea(Linea);
        if I <= 4 then
          Detalle := Detalle + sLineBreak + Linea.Modelo + ' ' +
            Linea.Color + ' · ' + FloatToStr(Linea.Cantidad) + ' uds.';
      end;
      Result := Result and (Unidades > 0) and (Total > 0);
    end;

  begin
    Marca := AmbitoAsistente;
    Empresa := Trim(ContextoSesion.Ubicacion.Empresa);
    Almacen := Trim(ContextoSesion.Ubicacion.Almacen);
    Id := AArgs.GetValue<string>('id');
    Origen := AArgs.GetValue<string>('origen');
    Modo := AArgs.GetValue<string>('modo', '');
    Clasificar := MatchStr(Modo, ['analizar', 'asignar']);
    Propuestas := 0;
    if not MatchStr(Modo, ['', 'sesion', 'analizar', 'asignar']) or
      not TRegEx.IsMatch(Id, '^[0-9a-f]{32}$') or
      not MatchStr(Origen, ['ocr', 'ia']) or not Autorizado then
      raise EArgumentException.Create('Revisa el almacén, la empresa y ' +
        'los permisos de compras, sesiones y proveedores.' +
        IfThen(Clasificar, ' Revisa también Familias y la exportación ' +
        'de Artículos.', ''));
    Carpeta := TPath.Combine(TPath.GetTempPath, 'ViraCashPedidoIA_' + Id);
    Pdf := TPath.Combine(Carpeta, 'pedido.pdf');
    Json := TPath.Combine(Carpeta, 'pedido.tesseract.pedido.json');
    if not TFile.Exists(Pdf) or not TFile.Exists(Json) then
      raise EArgumentException.Create('Falta el documento temporal.');
    try
      Bien := Verificar;
    except
      on E: Exception do
      begin
        RegistroLog.RegistrarAviso('Lectura del pedido PDF ' + E.ClassName);
        Bien := False;
      end;
    end;
    if not Bien and (Origen = 'ocr') then
      Result := 'REVISAR_OCR'
    else if not Bien then
      Result := 'No se pudieron verificar los datos extraídos. Sin cambios.'
    else if Modo = 'analizar' then
      Result := PrepararFamilias
    else
    begin
      if Modo = 'asignar' then
        PrepararFamilias;
      Codigo := ProveedorPedidoPdf(FComposicion.Conexiones, Empresa,
        Nombre, Nif, Referencia, Razon);
      if (Codigo = '') and not PermiteAlta(mnuProveedores) then
        raise EArgumentException.Create('Falta permiso de alta de proveedor.');
      Resumen := 'Empresa ' + Empresa + ' · Almacén ' + Almacen +
        sLineBreak + 'Lectura ' + UpperCase(Origen) + ' · ' + Nombre +
        ' · NIF ' + IfThen(Nif = '', 'sin identificar', Nif) +
        sLineBreak + 'Referencia ' + Referencia + ' · ' +
        IntToStr(Length(Pedido.Lineas)) + ' líneas · ' +
        FloatToStr(Unidades) + ' uds. · ' + FormatFloat('0.00', Total) +
        ' € antes de impuestos.' + Detalle + sLineBreak;
      if Codigo <> '' then
        Resumen := Resumen + 'Proveedor ' + Codigo + ' · ' + Razon;
      if Modo = 'asignar' then
        Resumen := Resumen + sLineBreak +
          Format('La IA propone familia en %d de %d líneas. Se asignará ' +
          'solo a líneas nuevas sin familia. Revisa las demás en la ' +
          'sesión. El pedido se crea aparte.',
          [Propuestas, Length(Familias)])
      else if Modo = '' then
        Resumen := Resumen + sLineBreak + 'Revisa la creación de ' +
          'artículos y el pedido en el diálogo final.';
      ActualizarPermisosAplicacion(Permisos);
      if not Autorizado or
        (Codigo <> ProveedorPedidoPdf(FComposicion.Conexiones,
        Empresa, Nombre, Nif, Referencia, Razon)) then
        raise EArgumentException.Create('La sesión o el proveedor cambió.');
      AltaNueva := '';
      if Codigo = '' then
      begin
        if not PermiteAlta(mnuProveedores) then
          raise EArgumentException.Create('Revisa el permiso de alta.');
        ShowMto(Self, FComposicion.RegistroPantallas.CallRegistrado(
          mnuProveedores), '',
          procedure(F: TForm)
          begin
            if (Marca = AmbitoAsistente) and not FSesionBloqueada then
              Codigo := (F as TfrmMtoProveedores).AltaProveedorPedidoIA(
                Nombre, Nif);
          end, True);
        AltaNueva := 'Proveedor creado ' + Codigo + '. ';
      end;
      if (Codigo = '') or not Autorizado or
        (Codigo <> ProveedorPedidoPdf(FComposicion.Conexiones, Empresa,
        Nombre, Nif, Referencia, Razon)) then
        raise EArgumentException.Create('Revisa la ficha de proveedor ' +
          'antes de continuar.');
      Paginas := ResolverPaginasFuentePedido(Pedido);
      Respuesta := 'No se abrió Sesiones de compra.';
      ShowMto(Self, 'ComprasSesiones', '',
        procedure(F: TForm)
        begin
          if (Marca = AmbitoAsistente) and not FSesionBloqueada then
            Respuesta := (F as TfrmMtoComprasSesiones).ImportarPedidoIA(
              Pdf, Codigo, Referencia, Paginas, Pedido, Familias,
              Modo <> '');
        end, True);
      Result := AltaNueva + Respuesta + sLineBreak + Resumen;
    end;
  end;

  function ArticulosSinFamilia(AEsperados: Integer): string;
  var
    Ficha: TForm;
    Cantidad: Integer;
  begin
    if Assigned(FListadoIA) or (Application.ModalLevel <> 0) then
      raise EArgumentException.Create('Cierra primero el diálogo actual.');
    FAmbitoListadoIA := AmbitoAsistente;
    FMenuListadoIA := mnuArticulos;
    if not PuedePrepararListadoIA or not UsuarioSesionVigente(Permisos) then
      raise EArgumentException.Create('Revisa el acceso a Artículos.');
    Ficha := FormManager.FormActivo;
    if (Ficha is TfrmMtoGen) and
      (TEdicionEnlaceIA(Ficha).HayEdicionesPendientes or
       TEdicionEnlaceIA(Ficha).HayEditorGridModificado) then
      raise EArgumentException.Create('Termina la edición antes de filtrar.');
    if not (Ficha is TfrmMtoArticulos) then
      ShowMto(Self, FComposicion.RegistroPantallas.CallRegistrado(
        mnuArticulos), '',
        procedure(Abierta: TForm)
        begin
          Ficha := Abierta;
        end, True);
    if not (Ficha is TfrmMtoArticulos) or
      (FormManager.FormActivo <> Ficha) or not PuedePrepararListadoIA or
      not UsuarioSesionVigente(Permisos) then
      raise EArgumentException.Create('No pude abrir Artículos.');
    Cantidad := TfrmMtoArticulos(Ficha).MostrarSinFamiliaIA;
    if Cantidad <> AEsperados then
      raise EArgumentException.Create('El catálogo y la lista han dado ' +
        'resultados distintos. Repite la consulta para verificar el total.');
    Application.Restore;
    SetForegroundWindow(Handle);
    if Cantidad = 1 then
      Result := 'Hay 1 artículo sin familia.'
    else
      Result := Format('Hay %d artículos sin familia.', [Cantidad]);
    Result := Result + ' He dejado el filtro en Artículos. ' +
      'Se incluyen activos e inactivos, con y sin stock.';
  end;

  function ConsultarCriteriosInforme: string;
  var
    Firma, Campo, Texto: string;
    Movimientos, Tallas, Balance: Boolean;
    Conexion: TUniConnection;

    function Acceso(Item: TMenuItem): Boolean;
    begin
      Result := mnuAlmacenInformes.Visible and mnuAlmacenInformes.Enabled
        and Item.Visible and Item.Enabled and PuedeAbrirMenu(Item, False);
    end;

  begin
    Firma := AmbitoAsistente;
    Campo := LowerCase(Trim(AArgs.GetValue<string>('campo')));
    Movimientos := PuedeVerMovimientos;
    Tallas := Acceso(mnuBalanceAlmacenHorizontal);
    Balance := Acceso(mnuBalanceAlmacenSinTallas);
    Result := 'Sin acceso a los informes solicitados.';
    if Movimientos or Tallas or Balance then
    begin
      Conexion := FComposicion.Conexiones.CrearConexion(nil, uctSegundoPlano);
      try
        Texto := CriterioFiltroInformeIA(Conexion, Campo, Movimientos,
          Tallas, Balance);
      finally
        Conexion.Free;
      end;
      if UsuarioSesionVigente(Permisos) and (Firma = AmbitoAsistente) and
        not FSesionBloqueada and not FCierreEnCurso and
        (not Movimientos or PuedeVerMovimientos) and
        (not Tallas or Acceso(mnuBalanceAlmacenHorizontal)) and
        (not Balance or Acceso(mnuBalanceAlmacenSinTallas)) then
        Result := Texto;
    end;
  end;

  function ConsultarPagosTpv: string;
  var
    Lugar: TUbicacionSesion;
    Desde, Hasta: TDateTime;
    Firma, Datos: string;
    Excel: Boolean;
    Informe: TJSONObject;

    function Autorizado: Boolean;
    var
      E, A, C: string;
    begin
      E := EmpresaRestringida(ContextoSesion, ParametrosApp);
      A := AlmacenRestringido(ContextoSesion, ParametrosApp);
      C := CajaRestringida(ContextoSesion, ParametrosApp);
      Result := not FSesionBloqueada and not FCierreEnCurso and
        UsuarioSesionVigente(Permisos) and (Firma = AmbitoAsistente) and
        ((FAmbitoIA = '') or (Firma = FAmbitoIA)) and
        ((E = '') or (E = Lugar.Empresa)) and
        ((A = '') or (A = Lugar.Almacen)) and
        ((C = '') or (C = Lugar.Caja)) and
        mnuCajaPagosHist.Visible and mnuCajaPagosHist.Enabled and
        PuedeAbrirMenu(mnuCajaPagosHist) and
        (not Excel or PermiteAlta(mnuCajaPagosHist, apmExcel));
    end;

  begin
    Firma := AmbitoAsistente;
    Lugar := ContextoSesion.Ubicacion;
    Excel := PermiteAlta(mnuCajaPagosHist, apmExcel);
    Result := 'Sin acceso a los pagos de la caja activa.';
    if Autorizado then
    begin
      PeriodoFiltroIA(AArgs.GetValue<string>('periodo'), Desde, Hasta);
      Result := TotalesTpvIA(FComposicion.Conexiones, Trim(Lugar.Empresa),
        Trim(Lugar.Almacen), Trim(Lugar.Caja), Desde, Hasta, Excel, Datos);
      if not Autorizado then
        Result := 'Consulta cancelada o sesión cambiada. Sin datos.'
      else if Datos <> '' then
      begin
        Informe := TJSONObject.ParseJSONValue(Datos) as TJSONObject;
        AArgs.AddPair('_pagos', Informe);
        Informe.AddPair('mostrar', TJSONBool.Create(
          PermiteAlta(mnuCajaPagosHist, apmImprimir)));
      end;
    end;
  end;

  function ResumenArticulos(AMostrar: Boolean): string;
  var
    Cantidad, Total: Integer;
    Firma, Texto: string;

    function Autorizado: Boolean;
    begin
      Result := UsuarioSesionVigente(Permisos) and not FSesionBloqueada and
        not FCierreEnCurso and (Firma = AmbitoAsistente) and
        ((FAmbitoIA = '') or (Firma = FAmbitoIA)) and
        mnuArticulos.Visible and mnuArticulos.Enabled and
        PuedeAbrirMenu(mnuArticulos, False);
    end;

  begin
    Firma := AmbitoAsistente;
    Texto := '';
    if not AMostrar then
      Texto := Trim(AArgs.GetValue<string>('texto'));
    Result := 'Revisa el acceso a Artículos.';
    if Autorizado then
    begin
      Cantidad := ContarArticulosIA(FComposicion.Conexiones, Texto, Total);
      if Autorizado then
      begin
        AArgs.AddPair('_programa', TJSONObject.Create
          .AddPair('total', TJSONNumber.Create(Total))
          .AddPair('sinFamilia', TJSONNumber.Create(Cantidad))
          .AddPair('conFamilia', TJSONNumber.Create(Total - Cantidad)));
        if AMostrar and (Cantidad > 0) then
          Result := ArticulosSinFamilia(Cantidad)
        else if Total = 0 then
          Result := 'No hay artículos que coincidan con la consulta.'
        else if AMostrar then
          Result := Format('No hay artículos sin familia. He comprobado ' +
            'los %d artículos del catálogo, incluidos los inactivos y ' +
            'los que no tienen stock.', [Total])
        else
          Result := Format('Artículos encontrados: %d. Sin familia: %d. ' +
            'Con familia: %d.', [Total, Cantidad, Total - Cantidad]);
      end;
    end;
  end;

  function PrepararInventario: string;
  var
    Empresa, Almacen, Familia, Modo, Salida, Pantalla: string;
    Ficha: TForm;
    Cantidad: Integer;
    R: TRecuentoIA;
    Tabla: TJSONObject;
    VerPantalla, Excel: Boolean;
  begin
    if Assigned(FListadoIA) or (Application.ModalLevel <> 0) then
      raise EArgumentException.Create('Cierra primero el diálogo abierto.');
    Empresa := Trim(ContextoSesion.Ubicacion.Empresa);
    Almacen := Trim(AArgs.GetValue<string>('almacen', ''));
    if SameText(Almacen, 'mi almacén') then
      Almacen := Trim(ContextoSesion.Ubicacion.Almacen);
    if Almacen = '' then
      raise EArgumentException.Create('Indica el código del almacén.');
    if AOrden = 'preparar_inventario_negativos' then
    begin
      Familia := '*';
      Modo := 'negativos';
      Salida := 'ambos';
    end
    else
    begin
      Familia := Trim(AArgs.GetValue<string>('familia'));
      Modo := Trim(AArgs.GetValue<string>('modo'));
      Salida := Trim(AArgs.GetValue<string>('salida'));
    end;
    if not MatchStr(Salida, ['excel', 'pantalla', 'ambos']) then
      raise EArgumentException.Create('Elige Excel, pantalla o ambos.');
    FAmbitoListadoIA := AmbitoAsistente;
    FMenuListadoIA := mnuInventarios;
    VerPantalla := Salida <> 'excel';
    Excel := (Salida <> 'pantalla') and
      PuedeInventarioIA(Empresa, Almacen, True);
    if VerPantalla and not PuedeInventarioIA(Empresa, Almacen) then
      raise EArgumentException.Create('No puedes preparar inventarios ' +
        'para ese almacén en esta sesión.');
    if not VerPantalla and not Excel then
      raise EArgumentException.Create('No puedes exportar inventarios ' +
        'para ese almacén en esta sesión.');
    R := ResolverRecuentoIA(ConexionPrincipal, Empresa, Almacen,
      Familia, Modo);
    Almacen := R.Almacen;
    Result := Format('Empresa %s · almacén %s · %s',
      [Empresa, Almacen, R.Nombre]);
    if R.Familia <> '' then
      Result := Result + ' (' + R.Familia + ') y subfamilias';
    if Modo = 'negativos' then
      Result := Result + ' · sólo negativos'
    else if Modo = 'con_stock' then
      Result := Result + ' · sólo stock positivo';
    Result := Result + '. ';
    Tabla := nil;
    try
      if Excel then
      begin
        Tabla := FilasRecuentoIA(ConexionPrincipal, R);
        if not PuedeInventarioIA(Empresa, Almacen, True) then
          raise EArgumentException.Create('Ha cambiado la sesión.');
        Cantidad := (Tabla.GetValue('filas') as TJSONArray).Count;
        if Cantidad = 0 then
          Result := Result + 'No hay líneas para el recuento. '
        else
          Result := Result + Format('%d líneas de recuento. ', [Cantidad]);
      end
      else if Salida = 'ambos' then
        Result := Result + 'Sin permiso para exportar a Excel. ';
      if VerPantalla then
      begin
        Ficha := FormManager.FormActivo;
        if (Ficha is TfrmMtoGen) and
          (TEdicionEnlaceIA(Ficha).HayEdicionesPendientes or
           TEdicionEnlaceIA(Ficha).HayEditorGridModificado) then
          raise EArgumentException.Create('Termina la edición antes de abrir.');
        Pantalla := FComposicion.RegistroPantallas.CallRegistrado(
          mnuInventarios);
        if not (Ficha is TfrmMtoInventarios) then
          ShowMto(Self, Pantalla, '',
            procedure(Abierta: TForm)
            begin
              Ficha := Abierta;
            end, True);
        if not (Ficha is TfrmMtoInventarios) or
          (FormManager.FormActivo <> Ficha) or
          not PuedeInventarioIA(Empresa, Almacen) then
          raise EArgumentException.Create('No pude abrir Inventarios.');
        FListadoIA := TfrmMtoInventarios(Ficha).PrepararRecuentoIA(
          Self, Empresa, Almacen, R.Familia, Modo, Cantidad);
        if (FormManager.FormActivo <> Ficha) or
          not PuedeInventarioIA(Empresa, Almacen) or
          not PostMessage(Handle, WM_MOSTRAR_LISTADO_IA, 0, 0) then
        begin
          FreeAndNil(FListadoIA);
          raise EArgumentException.Create('No se pudo mostrar la vista previa.');
        end;
        Result := Result + Format('Vista previa en Inventarios ' +
          '(%d artículos). ', [Cantidad]);
        if (Cantidad > 0) and (Modo = 'negativos') then
          Result := Result + 'Al confirmar se cargarán con cantidad ' +
            'física cero. Sólo «Regularizar» cambia el stock. ';
      end;
      if Assigned(Tabla) and
        ((Tabla.GetValue('filas') as TJSONArray).Count > 0) then
      begin
        AArgs.AddPair('_recuento', Tabla);
        Tabla := nil;
      end;
      Result := Result + 'No se ha guardado ningún inventario.';
    finally
      Tabla.Free;
    end;
  end;

  function PrepararTarifas: string;
  var
    Opcion: TMenuItem;
    Catalogo: TCatalogoVenta;
    Rebaja: TRebajaVenta;
    Plan: TPlanVenta;
    Lineas: TArticulosVenta;
    Origen, Destino, Omitidas, I: Integer;
    Modo, Stock, Final, Valor, Nombre, Periodo, Firma, Respuesta: string;

    function Autorizado: Boolean;
    begin
      Result := not EsPuestoIA and not FSesionBloqueada and
        not FCierreEnCurso and (Application.ModalLevel = 0) and
        not Assigned(FListadoIA) and (Firma = AmbitoAsistente) and
        UsuarioSesionVigente(Permisos) and PuedeVerCostes(Permisos) and
        Opcion.Visible and Opcion.Enabled and PuedeAbrirMenu(Opcion) and
        PermiteAlta(mnuSesionesCambioTarifa) and
        PermiteAlta(mnuSesionesCambioTarifa, apmModificar) and
        PuedeAbrirMenu(mnuArticulos) and
        (AlmacenRestringido(ContextoSesion, ParametrosApp) = '') and
        (CajaRestringida(ContextoSesion, ParametrosApp) = '');
    end;

    function Indice(const Campo: string; Defecto: Integer): Integer;
    var
      Codigo: string;
      J: Integer;
    begin
      Codigo := Trim(AArgs.GetValue<string>(Campo));
      Result := Defecto;
      if Codigo <> '' then
      begin
        Result := -1;
        for J := 0 to High(Catalogo.Tarifas) do
          if SameText(Codigo, Catalogo.Tarifas[J].Codigo) then
            Result := J;
      end;
      if Result < 0 then
        raise EArgumentException.Create('Revisa la tarifa activa de ' +
          Campo + ' y su código.');
    end;

  begin
    Firma := AmbitoAsistente;
    Modo := AArgs.GetValue<string>('destino');
    Stock := AArgs.GetValue<string>('stock');
    Final := AArgs.GetValue<string>('terminacion');
    Periodo := Trim(AArgs.GetValue<string>('periodo'));
    Valor := Trim(AArgs.GetValue<string>('descuento')).Replace(',', '.');
    Rebaja := Default(TRebajaVenta);
    if not MatchStr(Modo, ['sesion', 'especial']) or
      not MatchStr(Stock, ['si', 'no']) or
      not MatchStr(Final, ['95', 'libre']) or
      not TRegEx.IsMatch(Valor, '^\d{1,2}([.]\d{1,2})?$') or
      not TryStrToFloat(Valor, Rebaja.Descuento, TFormatSettings.Invariant)
      then
      raise EArgumentException.Create('Revisa los datos del descuento.');
    Plan := Default(TPlanVenta);
    Plan.Rebajas := Modo = 'especial';
    Opcion := mnuCalculoTarifas;
    if Plan.Rebajas then
    begin
      Opcion := mnuTarifasEspecialesRebajas;
      PeriodoFiltroIA(Periodo, Plan.Etapas[1].Desde, Plan.Etapas[1].Hasta);
    end
    else if Periodo <> '' then
      raise EArgumentException.Create('Para fechas usa tarifa especial.');
    if not Autorizado then
      raise EArgumentException.Create('Revisa los permisos de tarifas, ' +
        'el almacén y los diálogos abiertos.');
    Rebaja.SoloStock := Stock = 'si';
    Rebaja.Terminar95 := Final = '95';
    Rebaja.Temporada := Trim(AArgs.GetValue<string>('temporada'));
    Nombre := 'todos';
    if Trim(AArgs.GetValue<string>('proveedor')) <> '' then
      Rebaja.Proveedor := ProveedorFiltroIA(FComposicion.Conexiones,
        AArgs.GetValue<string>('proveedor'), Nombre);
    Catalogo := CatalogoVenta(ConexionPrincipal, IdentidadSesion.Usuario,
      IdentidadSesion.Grupo, ParametrosCaja.TarifaDefecto,
      ParametrosCaja.GetString('vgerTarifaPeriodicaAutomatica', ''), False);
    Origen := Indice('origen', Catalogo.Normal);
    if Plan.Rebajas then
      Destino := Indice('tarifa', Catalogo.Especial)
    else
      Destino := Indice('tarifa', Origen);
    Plan.Origen := Catalogo.Tarifas[Origen].Codigo;
    Plan.Destino := Catalogo.Tarifas[Destino].Codigo;
    Rebaja.Preparar(Plan);
    Lineas := Rebaja.Calcular(Plan, ConsultarVenta(ConexionPrincipal,
      Catalogo.Tarifas[Origen], Catalogo.Tarifas[Destino], Plan.Rebajas,
      '', nil, Rebaja.Proveedor), Omitidas);
    if Length(Lineas) = 0 then
      raise EArgumentException.CreateFmt('Sin precios que rebajar. ' +
        'Revisa la temporada y el stock. Omitidas por precio %d.',
        [Omitidas]);
    Resumen := Format('%d líneas de %s a %s · Descuento %s %%',
      [Length(Lineas), Plan.Origen, Plan.Destino, Valor]) + sLineBreak +
      'Proveedor principal ' + Nombre + ' · Temporada ' +
      IfThen(Rebaja.Temporada = '', 'todas', Rebaja.Temporada) +
      sLineBreak + IfThen(Rebaja.SoloStock, 'Solo stock positivo',
      'Con y sin stock') + ' · Todos los almacenes' + sLineBreak +
      IfThen(Rebaja.Terminar95, 'Ajuste a 1 menos 0,05', 'Sin ajuste');
    if Plan.Rebajas then
      Resumen := Resumen + ' · Vigencia ' + Periodo;
    Resumen := Resumen + sLineBreak + 'Líneas omitidas por precio ' +
      Omitidas.ToString;
    Detalle := '';
    for I := 0 to High(Lineas) do
      if I < 4 then
        Detalle := Detalle + sLineBreak + Lineas[I].Codigo + ' · ' +
          FormatFloat('0.00', Lineas[I].Referencia(Plan)) + ' → ' +
          FormatFloat('0.00', Lineas[I].Precios[1].Propuesto);
    Result := 'Sin cambios.';
    if Autorizado then
    begin
      ActualizarPermisosAplicacion(Permisos);
      if not Autorizado then
        raise EArgumentException.Create('Revisa la sesión y los permisos.');
      Respuesta := 'No se abrió Sesiones de tarifas.';
      ShowMto(Self, FComposicion.RegistroPantallas.CallRegistrado(
        mnuSesionesCambioTarifa), '',
        procedure(Formulario: TForm)
        begin
          if (Firma <> AmbitoAsistente) or FSesionBloqueada or
            not UsuarioSesionVigente(Permisos) or not PuedeAbrirMenu(Opcion)
            then
            raise EArgumentException.Create('La sesión ha cambiado.');
          Respuesta := (Formulario as TfrmMtoTarifasCambios).
            GuardarBorradorIA(Plan, Lineas) + sLineBreak + Resumen + Detalle;
        end, True);
      Result := Respuesta;
    end;
  end;

  function TramitarEntregas: string;
  var
    S: TSolicitudEntregasIA;
    Modo, Unidades, Revision: string;
    HayLineas: Boolean;

    function Autorizado: Boolean;
    begin
      Result := PuedeDarAlta and PuedeVerPedidos and
        PermiteAlta(mnuPedidosVenta, apmModificar) and (S.Fecha = Date);
    end;

  begin
    Ambito := AmbitoAsistente;
    Alcance := 'actual';
    Alta := Default(TSolicitudAltaIA);
    Alta.Tipo := 'AV';
    Alta.Empresa := Trim(ContextoSesion.Ubicacion.Empresa);
    Filtro.Empresa := Alta.Empresa;
    Alta.Usuario := IdentidadSesion.Usuario;
    Alta.Restriccion := AlmacenRestringido(ContextoSesion, ParametrosApp);
    S := Default(TSolicitudEntregasIA);
    S.Empresa := Alta.Empresa;
    S.Usuario := Alta.Usuario;
    S.Restriccion := Alta.Restriccion;
    S.Fecha := Date;
    S.Pedido := Trim(AArgs.GetValue<string>('pedido'));
    S.Articulo := Trim(AArgs.GetValue<string>('articulo'));
    S.Sku := Trim(AArgs.GetValue<string>('sku'));
    S.Linea := Trim(AArgs.GetValue<string>('linea'));
    S.Almacen := Trim(AArgs.GetValue<string>('almacen'));
    Modo := Trim(AArgs.GetValue<string>('modo'));
    Unidades := Trim(AArgs.GetValue<string>('cantidad'));
    if not MatchStr(Modo, ['vista', 'guardar']) or
      ((Unidades <> 'disponible') and
      (not TRegEx.IsMatch(Unidades, '^\d{1,9}([.]\d{1,4})?$') or
       not TryStrToCurr(Unidades, S.Cantidad, TFormatSettings.Invariant) or
       (S.Cantidad <= 0))) then
      raise EArgumentException.Create('Revisa el modo y la cantidad.');
    if not Autorizado then
      raise EArgumentException.Create('Revisa la empresa y los permisos ' +
        'de pedidos y albaranes de venta mayor.');
    HayLineas := PrepararEntregasIA(FComposicion.Conexiones, S, Revision);
    Result := 'Sin cambios.';
    if HayLineas and (Modo = 'guardar') then
    begin
      ActualizarPermisosAplicacion(Permisos);
      if Autorizado then
        Result := GuardarEntregasIA(FComposicion.Conexiones, S,
          Revision, RegistroLog)
      else
        Result := 'La sesión ha cambiado. No se crearon albaranes.';
    end
    else if Autorizado then
      Result := 'Sin guardar.' + sLineBreak + Revision;
  end;

  function ElegirProveedor: string;
  var
    Opciones: TArray<TCandidatoProveedorIA>;
    Opcion: TCandidatoProveedorIA;
    Datos: TJSONObject;
    Filas: TJSONArray;
  begin
    if not PuedeDarAlta or not PuedeAbrirMenu(mnuProveedores) then
      raise EArgumentException.Create('Indica el código del proveedor ' +
        'o revisa los permisos de Proveedores.');
    Opciones := OpcionesProveedorIA(FComposicion.Conexiones, Alta.Tercero);
    if not PuedeDarAlta or not PuedeAbrirMenu(mnuProveedores) then
      raise EArgumentException.Create('Cambió la sesión. Sin pedido.');
    Datos := TJSONObject.Create;
    AArgs.AddPair('_pedido', Datos);
    Datos.AddPair('estado', 'elegir_proveedor');
    Filas := TJSONArray.Create;
    Datos.AddPair('filas', Filas);
    Result := 'Proveedores activos similares a «' + Alta.Tercero + '»';
    if Length(Opciones) = 0 then
      Result := 'Sin coincidencias activas para «' + Alta.Tercero + '».';
    for Opcion in Opciones do
    begin
      Filas.AddElement(TJSONArray.Create.Add(Opcion.Codigo)
        .Add(Opcion.Nombre));
      Result := Result + sLineBreak + Opcion.Codigo + ' · ' + Opcion.Nombre;
    end;
    Result := Result + sLineBreak + 'Indica el código. Sin pedido.';
  end;

  function TramitarAlta: string;
  var
    Activacion: TActivacionTrazabilidad;
  begin
    Ambito := AmbitoAsistente;
    Alcance := 'actual';
    Alta := Default(TSolicitudAltaIA);
    Alta.Empresa := Trim(ContextoSesion.Ubicacion.Empresa);
    Filtro.Empresa := Alta.Empresa;
    Alta.Restriccion := AlmacenRestringido(ContextoSesion, ParametrosApp);
    Alta.Usuario := IdentidadSesion.Usuario;
    Alta.Faltas := AOrden = 'crear_pedidos_faltas';
    if Alta.Faltas then
      Alta.Tipo := 'PC'
    else if AOrden = 'pedido_por_ventas' then
    begin
      Alta.Tipo := 'PC';
      Alta.Tercero := Trim(AArgs.GetValue<string>('proveedor'));
      Alta.Ranking := StrToIntDef(AArgs.GetValue<string>('cantidad'), 0);
      if (Alta.Ranking < 1) or (Alta.Ranking > 10) then
        raise EArgumentException.Create('Elige de 1 a 10 artículos.');
      Alta.Tarifa := ParametrosCaja.TarifaDefecto;
      Alta.Periodo := Trim(AArgs.GetValue<string>('periodo'));
      Alta.Ambito := Trim(AArgs.GetValue<string>('ambito'));
      Alta.EmpresaVentas := Alta.Empresa;
      if Alta.Ambito = 'todas' then
        Alta.EmpresaVentas := EmpresaRestringida(ContextoSesion,
          ParametrosApp);
      Alta.Almacen := Trim(AArgs.GetValue<string>('almacen'));
      if SameText(Alta.Almacen, 'login') then
        Alta.Almacen := Trim(ContextoSesion.Ubicacion.Almacen);
      if Alta.Almacen = '' then
        raise EArgumentException.Create('Tu sesión no tiene un almacén ' +
          'de destino. Indica el código de almacén.');
      Filtro.Almacen := Alta.Restriccion;
      Filtro.Caja := CajaRestringida(ContextoSesion, ParametrosApp);
      Llamada := FComposicion.RegistroPantallas.CallRegistrado(mnuArticulos);
      PermisoExcel := CodigoPermisoMto(Llamada, apmExcel);
    end
    else if AOrden = 'crear_sesion_compra' then
    begin
      Alta.Tipo := 'SE';
      Alta.Almacen := Trim(AArgs.GetValue<string>('almacen'));
      Alta.Tercero := Trim(AArgs.GetValue<string>('proveedor'));
      Alta.Tarifa := ParametrosCaja.TarifaDefecto;
      Alta.Grupo := IdentidadSesion.Grupo;
    end
    else if AOrden = 'alta_talla' then
    begin
      Alta.Tipo := 'TAL';
      Alta.Lineas := Trim(AArgs.GetValue<string>('talla'));
      Alta.Tercero := Trim(AArgs.GetValue<string>('conjunto'));
    end
    else
    begin
      Alta.Tipo := UpperCase(Trim(AArgs.GetValue<string>('tipo')));
      if not MatchStr(Alta.Tipo, ['DT', 'ST', 'PC', 'AV', 'AB', 'DC']) then
        raise EArgumentException.Create('Revisa el tipo de documento.');
      Alta.Almacen := Trim(AArgs.GetValue<string>('almacen'));
      Alta.Tercero := Trim(AArgs.GetValue<string>('tercero'));
      Alta.Lineas := Trim(AArgs.GetValue<string>('lineas'));
      if not TryStrToCurr(AArgs.GetValue<string>('descuento'),
        Alta.Descuento, TFormatSettings.Invariant) or
        (Frac(Alta.Descuento * 100) <> 0) then
        raise EArgumentException.Create('Revisa el descuento de compra.');
      Activacion := TActivacionTrazabilidad.Leer(ParametrosApp);
      if MatchStr(Alta.Tipo, ['AV', 'AB', 'DC']) and
        Activacion.AlgunModoActivo then
        raise EArgumentException.Create('Usa la ficha para comprobar ' +
          'los lotes y caducidades antes de mover stock.');
    end;
    Result := 'Revisa la segunda instancia, la empresa, la caja y los ' +
      'permisos de alta en Documentos de trabajo y en el destino. ' +
      'Para tallas revisa Colecciones y Variaciones.';
    if Alta.Tipo = 'SE' then
      Result := 'Revisa la segunda instancia, la empresa, la caja y ' +
        'los permisos de alta en Sesiones de compra y de ver costes.';
    if Alta.Ranking > 0 then
    begin
      Result := 'Revisa permisos de Movimientos de ventas, exportar ' +
        'Artículos, ver costes y crear documentos de trabajo y pedidos.';
      if PuedeDarAlta then
        try
          Result := PedidoVentas(AArgs.GetValue<string>('modo'));
        except
          on E: ESeleccionProveedorIA do
            Result := ElegirProveedor;
        end;
    end
    else if PuedeDarAlta then
    begin
      Resumen := PrepararAltaIA(FComposicion.Conexiones, Alta);
      Result := 'Operación cancelada o sesión cambiada. Sin altas.';
      ActualizarPermisosAplicacion(Permisos);
      if PuedeDarAlta then
        Result := GuardarAltaIA(FComposicion.Conexiones, ParametrosCaja,
          Alta, Resumen);
    end;
  end;

  function TramitarCampana: string;
  var
    Solicitud, Plan, Actual: TCampanaIA;
    Dias: Integer;
    Inicio: string;

    function Autorizado: Boolean;
    begin
      Result := EsPuestoIA and UsuarioSesionVigente(Permisos) and
        (FAmbitoIA = Ambito) and
        (Ambito = AmbitoAsistente) and (Application.ModalLevel = 0) and
        (Filtro.Caja = '') and (EmpresaPermitida = Filtro.Empresa) and
        PuedeConsultarCatalogo and Repo.PuedeDisenar;
    end;

  begin
    Ambito := AmbitoAsistente;
    Alcance := 'actual';
    Llamada := FComposicion.RegistroPantallas.CallRegistrado(mnuArticulos);
    PermisoExcel := CodigoPermisoMto(Llamada, apmExcel);
    Filtro.Empresa := Trim(ContextoSesion.Ubicacion.Empresa);
    Filtro.Almacen := AlmacenRestringido(ContextoSesion, ParametrosApp);
    Filtro.Caja := CajaRestringida(ContextoSesion, ParametrosApp);
    Solicitud := Default(TCampanaIA);
    Solicitud.Empresa := Filtro.Empresa;
    Solicitud.Almacen := Trim(AArgs.GetValue<string>('almacen'));
    if Filtro.Almacen <> '' then
    begin
      if (Solicitud.Almacen <> '') and
        (Solicitud.Almacen <> Filtro.Almacen) then
        raise EArgumentException.Create('Revisa el almacén autorizado.');
      Solicitud.Almacen := Filtro.Almacen;
    end;
    Solicitud.Criterio := Trim(AArgs.GetValue<string>('criterio'));
    Solicitud.Origen := Trim(AArgs.GetValue<string>('origen'));
    Solicitud.Canje := Trim(AArgs.GetValue<string>('canje'));
    Inicio := Trim(AArgs.GetValue<string>('desde'));
    Solicitud.Desde := Date;
    if (Inicio <> 'hoy') and ((Length(Inicio) <> 10) or
      not TryISO8601ToDate(Inicio, Solicitud.Desde, True)) then
      raise EArgumentException.Create('Indica hoy o fecha AAAA-MM-DD.');
    if not TryStrToCurr(AArgs.GetValue<string>('porcentaje'),
      Solicitud.Porcentaje, TFormatSettings.Invariant) or
      not TryStrToInt(AArgs.GetValue<string>('dias'), Dias) or
      (Dias < 1) or (Dias > 366) then
      raise EArgumentException.Create('Revisa el porcentaje y los días.');
    Solicitud.Hasta := Solicitud.Desde + Dias - 1;
    Repo := TRepositorioPaginas.Create(ConexionPrincipal, Permisos,
      IdentidadSesion.Usuario);
    try
      Result := 'Revisa la segunda instancia, el acceso a Artículos ' +
        'y el permiso de diseño de Consultoría.';
      if Autorizado then
      begin
        Plan := PrepararCampanaIA(FComposicion.Conexiones, Solicitud);
        Result := 'Operación cancelada o datos cambiados. Sin publicar.';
        ActualizarPermisosAplicacion(Permisos);
        if Autorizado then
        begin
          Actual := PrepararCampanaIA(FComposicion.Conexiones, Solicitud);
          if (Actual.Resumen = Plan.Resumen) and
            (Actual.Codigos = Plan.Codigos) and
            (Actual.Canje = Plan.Canje) and Autorizado then
            Result := PublicarCampanaIA(Repo, PlantillaPromocionAsistente,
              Plan);
        end;
      end;
    finally
      Repo.Free;
    end;
  end;

  function PuedeMostrarFotos: Boolean;
  begin
    Result := PuedeConsultarCatalogo and (Ambito = AmbitoAsistente) and
      (Filtro.Caja = '') and (Comparativa.Empresa = EmpresaPermitida) and
      (Comparativa.Empresa = Filtro.Empresa) and
      ((AOrden <> 'fotos_vendidos') or PuedeVerMovimientos);
    if Result and (AOrden = 'recomendar_familia') then
      Result := mnuFamilias.Visible and mnuFamilias.Enabled and
        PuedeAbrirMenu(mnuFamilias) and UsuarioSesionVigente(Permisos);
  end;

  function RecomendarFamilia: string;
  var
    Datos: TJSONObject;
  begin
    Result := 'Revisa el acceso a Artículos, exportación y Familias.';
    if PuedeMostrarFotos then
    begin
      Datos := TJSONObject.Create;
      try
        try
          PrepararFamiliaIA(FComposicion.Conexiones,
            FComposicion.Fotos, Trim(AArgs.GetValue<string>('articulo')),
            Datos);
          Result := 'Consulta cancelada. No se ha enviado la foto.';
          if PuedeMostrarFotos then
          begin
            AArgs.AddPair('_familia', Datos);
            Datos := nil;
            Result := 'Foto y árbol preparados para la consulta.';
          end;
        except
          on E: EArgumentException do
            Result := E.Message;
          on E: EStreamError do
            Result := 'No se pudo leer la foto del artículo.';
        end;
      finally
        Datos.Free;
      end;
    end;
  end;

  function PuedeComparar: Boolean;
  begin
    Result := PuedeConsultarCatalogo and (Ambito = AmbitoAsistente) and
      (Comparativa.Empresa = EmpresaPermitida) and (Comparativa.Hoy = Date)
      and (Comparativa.VerCostes = PuedeVerCostes(Permisos));
    if Result and (AOrden = 'pedidos_pendientes') then
      Result := PuedeVerPedidos
    else if Result and (AOrden = 'consulta_sql') then
      Result := (not ConPedidos or PuedeVerPedidos) and
        (not ConVentas or PuedeVerMovimientos) and
        (not ConFamilias or PuedeVerFamilias) and
        (not ConPagos or PermiteAlta(mnuCajaPagosHist, apmExcel))
    else if Result then
      Result := PuedeVerMovimientos;
  end;

  function PuedeContactar: Boolean;
  begin
    Result := not EsPuestoIA and not FSesionBloqueada and
      not FCierreEnCurso and (Application.ModalLevel = 0) and
      (Ambito = AmbitoAsistente) and Assigned(FComposicion.Soporte) and
      mnuErroresEnvios.Visible and mnuErroresEnvios.Enabled and
      PuedeAbrirMenu(mnuErroresEnvios);
  end;

begin
  Result := 'Sesión no disponible. Revisa ViraCash.';
  if not (FSesionBloqueada or FCierreEnCurso or Application.Terminated
    or ContextoSesion.CerrandoAplicacion) and
    ((FAmbitoIA = '') or (FAmbitoIA = AmbitoAsistente)) and
    // El tutorial sólo refleja opciones de la sesión en pantalla.
    // Evita consultar la base en cada sondeo de la interfaz.
    (((AOrden = 'tutorial_local') and Assigned(Permisos) and
      Permisos.Disponible) or ((AOrden <> 'tutorial_local') and
      UsuarioSesionVigente(Permisos))) then
  begin
    if Application.ModalLevel > 0 then
      Ventana := Screen.ActiveForm
    else
      Ventana := FormManager.FormActivo;
    if (AOrden = 'tutorial_local') and not EsPuestoIA then
    begin
      if PuedeAbrirMenu(mnuVerAsistenteAI, False) then
      begin
        Result := PrepararTutorialIA(jvMnMenuPrin.Items, PermitirMenuIA,
          Ventana, AArgs);
        OpcionesFicha;
      end;
    end
    else if (AOrden = 'ficha_visible_local') and not EsPuestoIA then
      Result := AccionFichaVisible
    else if (AOrden = 'sku_visible_local') and not EsPuestoIA then
      Result := VarianteVisible
    else if AOrden = 'stock_zapatos_talla' then
      Result := ConsultarZapatos
    else if AOrden = 'ultimo_pedido_compra' then
      Result := ConsultarCompra
    else if AOrden = 'consultar_catalogo' then
      Result := ResumenArticulos(False)
    else if AOrden = 'criterios_informe' then
      Result := ConsultarCriteriosInforme
    else if AOrden = 'totales_tpv' then
      Result := ConsultarPagosTpv
    else if MatchStr(AOrden, ['explorar_programa', 'accion_programa']) and
      EsPuestoIA then
      Result := OperarProgramaIA(jvMnMenuPrin.Items, PermitirMenuIA,
        Ventana, AOrden, AArgs)
    else if MatchStr(AOrden, ['proponer_filtro', 'abrir_albaranes',
      'pedido_pdf_local', 'preparar_tarifas', 'preparar_listado',
      'proponer_listado', 'ventas_tpv_hoy', 'preparar_inventario_negativos',
      'preparar_inventario', 'articulos_sin_familia',
      'aplicar_filtro_local',
      'restaurar_filtro_local']) and not EsPuestoIA then
    begin
      try
        if AOrden = 'pedido_pdf_local' then
          Result := PedidoPdfLocal
        else if AOrden = 'articulos_sin_familia' then
          Result := ResumenArticulos(True)
        else if AOrden = 'preparar_tarifas' then
          Result := PrepararTarifas
        else if MatchStr(AOrden, ['preparar_inventario',
          'preparar_inventario_negativos']) then
          Result := PrepararInventario
        else if AOrden = 'ventas_tpv_hoy' then
          Result := VentasDiaIA(AArgs)
        else if MatchStr(AOrden, ['preparar_listado', 'proponer_listado']) then
          Result := PrepararInformeIA(AArgs, AOrden = 'proponer_listado')
        else
          Result := GestionarFiltro;
      except
        on E: EArgumentException do
          Result := E.Message;
      end;
    end
    else if (AOrden = 'enlace_documento_local') and not EsPuestoIA then
      Result := AbrirEnlaceIA(AArgs.GetValue<string>('referencia'))
    else if MatchStr(AOrden, ['crear_pedidos_faltas', 'crear_documento',
      'alta_talla', 'crear_campana', 'crear_sesion_compra',
      'pedido_por_ventas', 'servir_pedidos', 'crear_pestana']) then
    begin
      try
        if AOrden = 'crear_pestana' then
          Result := NuevaPestana
        else if AOrden = 'servir_pedidos' then
          Result := TramitarEntregas
        else if AOrden = 'crear_campana' then
          Result := TramitarCampana
        else
          Result := TramitarAlta;
      except
        on E: EArgumentException do
          Result := E.Message;
      end;
    end
    else if AOrden = 'preparar_incidencia' then
    begin
      Ambito := AmbitoAsistente;
      Result := 'Sin envío. Comprueba el acceso a Envío de errores ' +
        'y cierra los diálogos abiertos en ViraCash.';
      if PuedeContactar then
      begin
        Result := 'Solicitud cancelada o sesión cambiada. Sin envío.';
        if RevisarIncidenciaIA(Self, AArgs.GetValue<string>('texto'),
          Contacto) and PuedeContactar then
          Result := EnviarIncidenciaIA(FComposicion.Soporte, Contacto);
      end;
    end
    else if MatchStr(AOrden, ['fotos_stock', 'fotos_vendidos',
      'recomendar_familia']) then
    begin
      Ambito := AmbitoAsistente;
      Alcance := 'actual';
      Llamada := FComposicion.RegistroPantallas.CallRegistrado(mnuArticulos);
      PermisoExcel := CodigoPermisoMto(Llamada, apmExcel);
      Filtro.Empresa := Trim(ContextoSesion.Ubicacion.Empresa);
      Filtro.Almacen := AlmacenRestringido(ContextoSesion, ParametrosApp);
      Filtro.Caja := CajaRestringida(ContextoSesion, ParametrosApp);
      Comparativa := Default(TFiltroProveedoresIA);
      Comparativa.Empresa := EmpresaPermitida;
      Comparativa.EmpresaSesion := Filtro.Empresa;
      Comparativa.Almacen := Filtro.Almacen;
      Comparativa.Tarifa := ParametrosCaja.TarifaDefecto;
      Comparativa.Hoy := Date;
      Result := 'Revisa la empresa, la restricción de caja y permisos ' +
        'de Artículos y, para los más vendidos, Movimientos de ventas.';
      if AOrden = 'recomendar_familia' then
        Result := RecomendarFamilia
      else if PuedeMostrarFotos then
      begin
        Galeria := TJSONArray.Create;
        try
          try
            Resumen := PrepararGaleriaIA(FComposicion.Conexiones,
              FComposicion.Fotos, Comparativa, AOrden = 'fotos_vendidos',
              AArgs, Galeria);
            Result := 'Sesión cambiada. Sin datos.';
            if PuedeMostrarFotos then
            begin
              AArgs.AddPair('_galeria', Galeria);
              Galeria := nil;
              Result := Resumen;
            end;
          except
            on E: EArgumentException do
              Result := E.Message;
          end;
        finally
          Galeria.Free;
        end;
      end;
    end
    else if (AOrden = 'analizar_proveedores') or
      (AOrden = 'margen2_temporada') or (AOrden = 'ranking_ventas') or
      (AOrden = 'comparar_temporadas') or
      (AOrden = 'consulta_sql') or (AOrden = 'pedidos_pendientes') then
    begin
      Ambito := AmbitoAsistente;
      if AOrden = 'ranking_ventas' then
        Alcance := 'actual'
      else
        Alcance := LowerCase(Trim(AArgs.GetValue<string>('ambito')));
      Llamada := FComposicion.RegistroPantallas.CallRegistrado(mnuArticulos);
      PermisoExcel := CodigoPermisoMto(Llamada, apmExcel);
      Filtro.Empresa := Trim(ContextoSesion.Ubicacion.Empresa);
      Filtro.Almacen := AlmacenRestringido(ContextoSesion, ParametrosApp);
      Filtro.Caja := CajaRestringida(ContextoSesion, ParametrosApp);
      Comparativa.Empresa := EmpresaPermitida;
      Comparativa.Almacen := Filtro.Almacen;
      Comparativa.EmpresaSesion := Filtro.Empresa;
      Comparativa.Tarifa := ParametrosCaja.TarifaDefecto;
      Comparativa.Hoy := Date;
      Comparativa.VerCostes := PuedeVerCostes(Permisos);
      ConPedidos := (AOrden = 'consulta_sql') and PuedeVerPedidos;
      ConVentas := (AOrden = 'consulta_sql') and PuedeVerMovimientos;
      ConFamilias := (AOrden = 'consulta_sql') and PuedeVerFamilias;
      ConPagos := (AOrden = 'consulta_sql') and
        PermiteAlta(mnuCajaPagosHist, apmExcel);
      if (Alcance <> 'todas') and (Alcance <> 'actual') then
        Result := 'Elige el ámbito actual o todas.'
      else if Filtro.Caja <> '' then
        Result := 'El informe no permite limitar por caja. ' +
          'No se ha ampliado el acceso de la sesión.'
      else if not PuedeComparar then
      begin
        if AOrden = 'pedidos_pendientes' then
          Result := 'Comprueba la empresa y los permisos de consulta ' +
            'y exportación de Pedidos de venta y Artículos.'
        else
          Result := 'Revisa empresa y permisos de Movimientos de ventas ' +
            'por artículos y de consulta y exportación de Artículos.';
      end
      else
      begin
        if AOrden = 'pedidos_pendientes' then
          Resumen := ConsultarPedidosIA(FComposicion.Conexiones,
            Comparativa.Empresa, Comparativa.Almacen, Detalle, FilasExcel)
        else if AOrden = 'ranking_ventas' then
        begin
          try
            var DesdeRanking, HastaRanking: TDateTime;
            PeriodoFiltroIA(AArgs.GetValue<string>('periodo'),
              DesdeRanking, HastaRanking);
            Resumen := RankingVentasIA(FComposicion.Conexiones, Comparativa,
              AArgs.GetValue<string>('agrupacion'), DesdeRanking,
              HastaRanking - 1, FilasJson);
          except
            on E: EArgumentException do
              Resumen := E.Message;
          end;
        end
        else if AOrden = 'comparar_temporadas' then
        begin
          try
            Resumen := CompararTemporadasIA(FComposicion.Conexiones,
              Comparativa, AArgs.GetValue<string>('temporada'),
              AArgs.GetValue<string>('referencia'), FilasJson);
          except
            on E: EArgumentException do
              Resumen := E.Message;
          end;
        end
        else if AOrden = 'margen2_temporada' then
        begin
          try
            Resumen := Margen2TemporadaIA(FComposicion.Conexiones,
              Comparativa, AArgs.GetValue<string>('temporada'),
              ParametrosApp.GetString('appTemporadaDefecto'), FilasJson);
          except
            on E: EArgumentException do
              Resumen := E.Message;
          end;
        end
        else if AOrden = 'consulta_sql' then
        begin
          Detalle := AArgs.GetValue<string>('sql');
          try
            Resumen := ConsultarSqlIA(FComposicion.Conexiones,
              Comparativa, Detalle, ConPedidos, ConVentas, ConFamilias,
              FilasJson, ConPagos);
          except
            on E: EArgumentException do
              Resumen := E.Message;
          end;
        end
        else
          Resumen := CompararProveedoresIA(FComposicion.Conexiones,
            Comparativa, Detalle);
        Result := 'Consulta cancelada o sesión cambiada. Sin datos.';
        if PuedeComparar then
        begin
          Result := Resumen;
          if MatchStr(AOrden, ['consulta_sql', 'margen2_temporada']) and
            (FilasJson <> '') then
          begin
            TablaJson := TJSONObject.ParseJSONValue(FilasJson) as TJSONObject;
            AArgs.AddPair('_consulta', TablaJson);
            TablaJson.AddPair('ambito', Alcance);
            TablaJson.AddPair('alcance', Resumen.Split([#13, #10])[0]);
          end;
          if (AOrden = 'comparar_temporadas') and (FilasJson <> '') then
            AArgs.AddPair('_temporadas', TJSONObject.ParseJSONValue(FilasJson));
          if (AOrden = 'ranking_ventas') and (FilasJson <> '') then
            AArgs.AddPair('_ranking', TJSONObject.ParseJSONValue(FilasJson));
          if (AOrden = 'pedidos_pendientes') and (FilasExcel <> '') then
            AArgs.AddPair('_excelPedidos', FilasExcel);
        end;
      end;
    end
    else if EsPuestoIA and (Application.ModalLevel > 0) and
      EsVentanaInformeIA(Ventana) then
      Result := OperarVentanaIa(Ventana, AOrden, AArgs)
    else if EsPuestoIA and (Application.ModalLevel > 0) and
      ((AOrden = 'ver_pantalla') or (AOrden = 'pulsar_control')) then
      Result := OperarAvisoIA(Ventana, AOrden, AArgs)
    else if EsPuestoIA and not Assigned(Ventana) and
      (AOrden = 'ver_pantalla') then
      Result := 'Segunda instancia lista, sin ficha activa. ' +
        'Escribe /menu artículos para buscar una opción.'
    else if (AOrden = 'activar_promociones') and
      (Application.ModalLevel = 0) then
    begin
      Lote := FLotePendienteIA;
      FLotePendienteIA := Default(TCatalogoIA);
      Filtro := Lote.Filtro;
      Llamada := FComposicion.RegistroPantallas.CallRegistrado(mnuArticulos);
      PermisoExcel := CodigoPermisoMto(Llamada, apmExcel);
      Result := 'No hay lote vigente para esta sesión. Pide un análisis ' +
        'de promociones y revisa los permisos.';
      if (Length(Lote.Filas) > 0) and (Filtro.Hoy = Date) and
        (FUsuarioLoteIA = IdentidadSesion.Usuario) and
        PuedeConsultarCatalogo then
      begin
        Repo := TRepositorioPaginas.Create(ConexionPrincipal, Permisos,
          IdentidadSesion.Usuario);
        try
          Result := 'Necesitas permiso de diseño de Consultoría.';
          if Repo.PuedeDisenar then
          begin
            Result := 'Lote cancelado o desactualizado. No se publicó ' +
              'ninguna campaña. Vuelve a analizar antes de reintentar.';
            if RevisarLoteIA(Self, FComposicion.Conexiones, Lote) and
              PuedeConsultarCatalogo and Repo.PuedeDisenar and
              (FUsuarioLoteIA = IdentidadSesion.Usuario) and
              (Filtro.Hoy = Date) then
              Result := ActivarLoteIA(Repo, Lote);
          end;
        finally
          Repo.Free;
        end;
      end;
    end
    else if (AOrden = 'analizar_catalogo') and
      (Application.ModalLevel = 0) then
    begin
      Llamada := FComposicion.RegistroPantallas.CallRegistrado(mnuArticulos);
      PermisoExcel := CodigoPermisoMto(Llamada, apmExcel);
      FLotePendienteIA := Default(TCatalogoIA);
      FUsuarioLoteIA := IdentidadSesion.Usuario;
      Filtro.Empresa := Trim(ContextoSesion.Ubicacion.Empresa);
      Filtro.Almacen := AlmacenRestringido(ContextoSesion, ParametrosApp);
      Filtro.Caja := CajaRestringida(ContextoSesion, ParametrosApp);
      Filtro.Hoy := Date;
      Filtro.StockMinimo := AArgs.GetValue<Double>('stock_minimo');
      Filtro.VentasMaximas := AArgs.GetValue<Double>('ventas_maximas');
      Filtro.Dias := Trunc(AArgs.GetValue<Double>('dias'));
      if PuedeConsultarCatalogo then
      begin
        Result := ProponerCatalogoIA(Self, FComposicion.Conexiones,
          Filtro, Lote);
        if PuedeConsultarCatalogo and
          (FUsuarioLoteIA = IdentidadSesion.Usuario) then
        begin
          if Length(Lote.Filas) > 0 then
            AArgs.AddPair('_catalogo', Lote.TablaChat);
          FLotePendienteIA := Lote.Activables;
        end
        else
          Result := 'El ámbito o los permisos han cambiado. Cancelado.';
      end
      else
        Result := 'Elige una empresa y comprueba los permisos de consulta ' +
          'y exportación de Artículos.';
    end
    else if ((AOrden = 'buscar_menu') or (AOrden = 'abrir_menu')) and
      (Application.ModalLevel = 0) then
      Result := OperarMenuIa(jvMnMenuPrin.Items, PermitirMenuIA,
        AOrden, AArgs)
    else if ((AOrden = 'ver_consultoria') or
      (AOrden = 'rotulo_consultoria') or (AOrden = 'nueva_promocion'))
      and (Application.ModalLevel = 0) then
    begin
      Repo := TRepositorioPaginas.Create(ConexionPrincipal, Permisos,
        IdentidadSesion.Usuario);
      try
        Result := OperarConsultoriaIa(Self, Repo, AOrden, AArgs);
      finally
        Repo.Free;
      end;
    end
    else
      Result := OperarVentanaIa(Ventana, AOrden, AArgs);
    RegistroLog.RegistrarInformacion(Format('Asistente %s · %s',
      [IdentidadSesion.Usuario, AOrden]));
  end;
end;

function TfrmMtoPrincipal.PerfilAsistente: string;
begin
  Result := 'ViraCash/IA/' + THashSHA2.GetHashString(
    LowerCase(ExpandFileName(FRutaIniSesion)) + '|' +
    IdentidadSesion.Usuario);
end;

function TfrmMtoPrincipal.LimitesAsistente: TLimitesMcp;
var
  Perfil: TLimitesMcp;
  Articulos, Catalogo, Costes, Pedidos, Movimientos, Familias,
    SinCaja, SinAlmacen, Altas, Documentos, Compra, Inventarios,
    ExcelInventarios, Tarifas, Consultas: Boolean;
  Fuentes: string;

  function Acceso(Item: TMenuItem): Boolean;
  begin
    Result := Assigned(Item) and PuedeAbrirMenu(Item, False);
    while Result and Assigned(Item) and Assigned(Item.Parent) do
    begin
      Result := Item.Visible and Item.Enabled;
      Item := Item.Parent;
    end;
  end;

  function Accion(Item: TMenuItem; Tipo: TAccionPermisoMto): Boolean;
  var
    Registro, Codigo: string;
  begin
    Registro := FComposicion.RegistroPantallas.CallRegistrado(Item);
    Codigo := CodigoPermisoMto(Registro, Tipo);
    Result := (Registro <> '') and Acceso(Item) and
      Permisos.TienePermiso(Codigo, PermisoAusenteCodigo(Codigo));
  end;

  procedure Requiere(APermitido: Boolean; const ANombres: array of string);
  var
    Nombre: string;
  begin
    if not APermitido then
      for Nombre in ANombres do
        Perfil.Excluidas := Perfil.Excluidas + [Nombre];
  end;

begin
  Perfil := Default(TLimitesMcp);
  Perfil.Vigente := not FSesionBloqueada and not FCierreEnCurso and
    not Application.Terminated and not ContextoSesion.CerrandoAplicacion and
    UsuarioSesionVigente(Permisos) and
    ((FAmbitoIA = '') or (FAmbitoIA = AmbitoAsistente));
  if Perfil.Vigente then
  begin
    // Sólo el canal local recibe la firma. El resumen no lleva nombres,
    // códigos, identificadores de sesión ni datos de conexión.
    Perfil.Ambito := AmbitoAsistente;
    Perfil.Resumen := 'Ámbito de la sesión de ViraCash.';
    if EmpresaRestringida(ContextoSesion, ParametrosApp) <> '' then
      Perfil.Resumen := Perfil.Resumen + ' Solo la empresa asignada.';
    SinAlmacen := AlmacenRestringido(ContextoSesion, ParametrosApp) = '';
    if not SinAlmacen then
      Perfil.Resumen := Perfil.Resumen + ' Solo el almacén asignado.';
    SinCaja := CajaRestringida(ContextoSesion, ParametrosApp) = '';
    if not SinCaja then
      Perfil.Resumen := Perfil.Resumen + ' Solo la caja asignada.';
    Costes := PuedeVerCostes(Permisos);
    if not Costes then
      Perfil.Resumen := Perfil.Resumen + ' Sin acceso a costes ni margen.';
    Articulos := Acceso(mnuArticulos);
    Catalogo := Accion(mnuArticulos, apmExcel) and
      (Trim(ContextoSesion.Ubicacion.Empresa) <> '');
    Familias := Acceso(mnuFamilias);
    Pedidos := Accion(mnuPedidosVenta, apmExcel);
    Movimientos := Acceso(mnuMovVentasArt);
    Consultas := Catalogo and SinCaja;
    if Consultas then
    begin
      Fuentes := 'articulos, catalogo, stock';
      if Familias then
        Fuentes := Fuentes + ', familias';
      if Movimientos then
        Fuentes := Fuentes + ', ventas, historico';
      if Pedidos then
        Fuentes := Fuentes + ', pedidos, tiendas';
      if Accion(mnuCajaPagosHist, apmExcel) then
        Fuentes := Fuentes + ', pagos_tpv';
      Perfil.Resumen := Perfil.Resumen + ' Fuentes SQL disponibles ' +
        Fuentes + '.';
    end
    else
      Perfil.Resumen := Perfil.Resumen + ' Sin consulta SQL.';
    Requiere(Acceso(mnuArticulosSimilares), ['stock_zapatos_talla']);
    Requiere(Articulos, ['articulos_sin_familia', 'consultar_catalogo']);
    Requiere(Catalogo, ['analizar_catalogo', 'activar_promociones']);
    Requiere(Consultas, ['consulta_sql', 'fotos_stock']);
    Requiere(Consultas and Movimientos, ['analizar_proveedores',
      'margen2_temporada', 'ranking_ventas', 'fotos_vendidos']);
    Requiere(Consultas and Movimientos and Costes, ['comparar_temporadas']);
    Requiere(Consultas and Familias, ['recomendar_familia']);
    Requiere(Consultas and Pedidos, ['pedidos_pendientes']);
    Requiere(SinCaja and Costes and Accion(Pedidos1, apmExcel),
      ['ultimo_pedido_compra']);
    Requiere(Acceso(Albaranes1) and Costes, ['abrir_albaranes']);
    Requiere(Movimientos or Acceso(mnuBalanceAlmacenHorizontal) or
      Acceso(mnuBalanceAlmacenSinTallas), ['criterios_informe']);
    Requiere(Acceso(mnuCajaPagosHist), ['totales_tpv']);
    Requiere(Acceso(mnuCajaOperacionesHist) or
      Acceso(mnuListadoOperacionesVenta), ['ventas_tpv_hoy']);
    Requiere(Acceso(mnuErroresEnvios), ['preparar_incidencia']);
    Inventarios := Articulos and SinCaja and Accion(mnuInventarios,
      apmInsertar) and Accion(mnuInventarios, apmModificar);
    ExcelInventarios := Articulos and SinCaja and
      Accion(mnuInventarios, apmExcel);
    Requiere(Inventarios or ExcelInventarios, ['preparar_inventario']);
    Requiere(Inventarios, ['preparar_inventario_negativos']);
    if Inventarios and not ExcelInventarios then
      Perfil.Resumen := Perfil.Resumen + ' Inventarios solo en pantalla.'
    else if ExcelInventarios and not Inventarios then
      Perfil.Resumen := Perfil.Resumen + ' Inventarios solo en Excel.';
    Tarifas := Accion(mnuSesionesCambioTarifa, apmModificar);
    Requiere(Acceso(mnuSesionesCambioTarifa), ['consultar_seleccion']);
    Requiere(Tarifas, ['proponer_descuento']);
    Requiere(Tarifas and Costes and SinCaja and SinAlmacen and Articulos
      and Accion(mnuSesionesCambioTarifa, apmInsertar) and
      (Acceso(mnuCalculoTarifas) or Acceso(mnuTarifasEspecialesRebajas)),
      ['preparar_tarifas']);
    Altas := EsPuestoIA and SinCaja;
    Documentos := Altas and Articulos and
      Accion(mnuDocumentosTrabajo, apmInsertar);
    Compra := Documentos and Costes and Accion(Pedidos1, apmInsertar);
    Requiere(Documentos, ['crear_documento']);
    Requiere(Compra and Pedidos, ['crear_pedidos_faltas']);
    Requiere(Compra and Consultas and Movimientos, ['pedido_por_ventas']);
    Requiere(Altas and Pedidos and Accion(mnuPedidosVenta, apmModificar)
      and Accion(mnuAlbaranesVenta, apmInsertar), ['servir_pedidos']);
    Requiere(Altas and Costes and Accion(Sesiones1, apmInsertar) and
      Acceso(mnuCrearArtculosyunpedidoounalbarn), ['crear_sesion_compra']);
    Requiere(Altas and Accion(mnuAtributosConjuntos, apmModificar) and
      Accion(mnuVariaciones, apmInsertar), ['alta_talla']);
    Requiere(EsPuestoIA and Catalogo, ['crear_campana']);
  end;
  Result := Perfil;
end;

function TfrmMtoPrincipal.AmbitoAsistente: string;
var
  Lugar: TUbicacionSesion;
begin
  Lugar := ContextoSesion.Ubicacion;
  Result := THashSHA2.GetHashString(string.Join(#0, [
    PerfilAsistente, ConexionPrincipal.Server,
    IntToStr(ConexionPrincipal.Port), ConexionPrincipal.Database,
    IdentidadSesion.Grupo, Lugar.Empresa, Lugar.Almacen, Lugar.Caja]));
end;

function TfrmMtoPrincipal.VentanaVistaIA: TForm;
begin
  Result := nil;
  if EsPuestoIA and not (FSesionBloqueada or FCierreEnCurso or
    Application.Terminated or ContextoSesion.CerrandoAplicacion) and
    (FAmbitoIA = AmbitoAsistente) then
  begin
    if Application.ModalLevel > 0 then
      Result := Screen.ActiveForm
    else
    begin
      Result := FormManager.FormActivo;
      if not Assigned(Result) then
        Result := Self;
    end;
  end;
end;

function TfrmMtoPrincipal.PermitirMenuIA(AItem: TMenuItem;
  AVigencia: Boolean): Boolean;
begin
  // Los informes del menú se abren también cuando usan un diálogo
  // propio en vez del registro de mantenimientos.
  Result := (AItem <> mnuVerAsistenteAI) and (AItem <> mnuTutorialIA) and
    (AItem <> mnuVerActividadIA) and (not EsPuestoIA or
    EsMenuInformeIA(AItem) or (AItem = mnuCrearArtculosyunpedidoounalbarn) or
    (AItem = mnuConsultaStocks) or (AItem = mnuArticulosSimilares) or
    (AItem = mnuCajaSolicitudesTraspasoHist) or (AItem = mnuTarifas) or
    (AItem = mnuCalculoTarifas) or (AItem = mnuTarifasEspecialesRebajas) or
    (AItem = mnuBajasSinLote) or (AItem = mnuAjusteDepositos) or
    (AItem = Formasdepago2) or (AItem = FacturarAlbaranes1) or
    (AItem = CargarEfectos1) or (AItem = CargarEfectosVenta1) or
    ((FComposicion.RegistroPantallas.CallRegistrado(AItem) <> '') and
    (AItem <> mnuMenuCaja) and (AItem <> mnuValeCarnetCaja) and
    (AItem <> mnuEjecutarScript) and (AItem <> mnuUsuarios) and
    (AItem <> mnuGeneradorProcesos) and (AItem <> mnuGrupos) and
    (AItem <> mnuPerfiles) and
    (AItem <> mnuPermisos) and (AItem <> mnuPermisosTabla) and
    (AItem <> mnuCajaParam))) and
    PuedeAbrirMenu(AItem, AVigencia);
  if Result and (AItem = mnuParmetrosdeEntorno) then
    Result := PuedeAbrirParametrosAplicacion(Permisos);
  if Result and (AItem = mnuCajaParam) then
    Result := mnuMenuCaja.Visible;
end;

procedure TfrmMtoPrincipal.ConfigurarIA(Sender: TObject);
begin
  if EditarAjustesIA(Self, PerfilAsistente, IdentidadSesion.Usuario) then
    IniciarAsistente('', '', True);
end;

procedure TfrmMtoPrincipal.IniciarAsistente(const AClave, AAmbito: string;
  AReinicio: Boolean);
var
  Ruta: string;
  Inicio: TInicioPuestoIA;
  Datos: TArray<string>;
begin
  FreeAndNil(FAsistente);
  FAmbitoIA := '';
  FLotePendienteIA := Default(TCatalogoIA);
  Ruta := ExtractFilePath(ParamStr(0)) + 'ViraCashIA.exe';
  if EsPuestoIA then
  begin
    if (AAmbito <> AmbitoAsistente) or not ModoIAActivo(PerfilAsistente)
      or not AislarIA(PerfilAsistente) then
      ExitProcess(3);
    FAmbitoIA := AAmbito;
    FAsistente := TCanalAsistente.CrearServidor(OperarTarifaAsistente,
      OperarVentanaAsistente, VentanaVistaIA, LimitesAsistente);
  end
  else if FileExists(Ruta) and not Application.Terminated then
  try
    if ModoIAActivo(PerfilAsistente) then
    begin
      if AislarIA(PerfilAsistente) then
      begin
        Inicio.Usuario := IdentidadSesion.Usuario;
        Inicio.Ambito := AmbitoAsistente;
        Datos := [AClave];
        if not AReinicio or Vcl.Dialogs.InputQuery(
          'Conectar la segunda instancia',
          [#1'Contraseña de ViraCash para ' + Inicio.Usuario], Datos) then
        begin
          FAmbitoIA := Inicio.Ambito;
          Inicio.Clave := Datos[0];
          FAsistente := TCanalAsistente.CrearAislado(Ruta,
            PerfilAsistente, FRutaIniSesion, Inicio, OperarVentanaAsistente,
            LimitesAsistente);
        end;
      end
      else
        FAsistente := TCanalAsistente.Create(Ruta, OperarTarifaAsistente,
          OperarVentanaAsistente, PerfilAsistente, LimitesAsistente);
    end;
  except
    on E: Exception do
    begin
      RegistroLog.RegistrarAviso('Arranque del asistente: ' + E.Message);
      if AReinicio then
        ShowMessage_fza('No se pudo iniciar el asistente. ' +
          'Consulta el registro de ViraCash.');
    end;
  end;
end;

procedure TfrmMtoPrincipal.IniciarProcesosSegundoPlano;
begin
  if not EsPuestoIA then
    FComposicion.IniciarProcesosSegundoPlano;
  FreeAndNil(FIndicadoresColas);
  FIndicadoresColas := TIndicadoresColasVcl.Create(
    Self, JvStatusBar1,
    function: TEstadosColas
    begin
      Result := FComposicion.LeerEstadosColas;
    end,
    procedure
    begin
      AjustarBarraEstado;
    end,
    procedure(ATipo: TTipoColaEstado)
    begin
      AbrirColaDesdeIndicador(ATipo);
    end, JvStatusBar1.Panels[JvStatusBar1.Panels.Count - 1]);
end;

procedure TfrmMtoPrincipal.AbrirColaDesdeIndicador(ATipo: TTipoColaEstado);
var
  oMenu: TMenuItem;
begin
  oMenu := nil;
  case ATipo of
    tceWs: oMenu := mnuVentasWsCola;
    tceHacienda: oMenu := mnuVerifactuCola;
    tcePrestaShop: oMenu := mnuPrestaShopCola;
  end;
  if Assigned(oMenu) and oMenu.Visible and oMenu.Enabled and
     PuedeAbrirMenu(oMenu) then
    oMenu.Click;
end;

function TfrmMtoPrincipal.UbicacionVisible: TUbicacionSesion;
begin
  Result := FUbicacionMenuCaja;
  if Trim(Result.Almacen) = '' then
    Result := ContextoSesion.Ubicacion;
end;

procedure TfrmMtoPrincipal.ActualizarUbicacionBarraEstado(
  const AUbicacion: TUbicacionSesion);
begin
  FUbicacionMenuCaja := AUbicacion;
  try
    JvStatusBar1.Panels[3].Text := TextoUbicacionSesion(
      FComposicion.DmConn.conUni, AUbicacion);
  except
    on E: Exception do
    begin
      RegistroLog.RegistrarAviso(E.Message);
      JvStatusBar1.Panels[3].Text := TextoUbicacionSesion(nil, AUbicacion);
    end;
  end;
  JvStatusBar1.Hint := JvStatusBar1.Panels[3].Text;
  JvStatusBar1.ShowHint := True;
  AjustarBarraEstado;
end;

procedure TfrmMtoPrincipal.ActualizarEstadoSesion(
  const AIdentidad: TIdentidadSesion;
  const AUbicacion: TUbicacionSesion);
var
  sDistintivo: string;
begin
  FIdentidadBarra := AIdentidad;
  sDistintivo := '';
  jvStatusBar1.Panels[1].Text := FComposicion.DmConn.conUni.Server + ':' +
    IntToStr(FComposicion.DmConn.conUni.Port) + ' (' +
    FComposicion.DmConn.conUni.Database + ')';
  if AIdentidad.EsAdministrador then
    sDistintivo := ' ✪';
  if FAccesoAutomatico then
    sDistintivo := sDistintivo + ' · ' + SAccesoAutomaticoSesion;
  jvStatusBar1.Panels[2].Text := AIdentidad.Usuario + ' (' +
    AIdentidad.Grupo + ') ' + sDistintivo;
  ActualizarUbicacionBarraEstado(AUbicacion);
  // FZ-ISSUE-1322: el título dice qué perfil y qué base están en uso.
  FPresentacionInicio.AplicarTitulo(
    Self,
    EstadoLicenciaEsDemo(ParametrosApp.Licencia.Estado),
    oAppName,
    oVersion,
    DescribirPerfil(
      ExtractFileName(FRutaIniSesion),
      FComposicion.DmConn.conUni.Server,
      FComposicion.DmConn.conUni.Port,
      FComposicion.DmConn.conUni.Database));
end;

procedure TfrmMtoPrincipal.ConfigurarPresentacionPrincipal;
begin
  AplicarInterruptoresTrazabilidad;
  AplicarInterruptorTransito;
  AplicarInterruptorRecogidas;
  AplicarInterruptorListasRegalos;
  ActualizarVisibilidadActualizaciones;
  if not ContextoSesion.Identidad.EsAdministrador then
  begin
    mnuEjecutarScript.Visible := False;
    mnuEjecutarScript.Enabled := False;
  end;
  AplicarPermisosMenu;
  MenuConsultoriaClick(nil);
  // Visibilidad inicial del panel de monitor SQL: ya no la decide solo el
  // {$IFDEF DEBUG}. AplicarModosDepuracion la sincronizará con los flags
  // appModoDebug / appModoDebugSQL que acaba de cargar el servicio.
  pnlPPBottom.Visible := False;
  cxMemo1.Visible     := False;
  RegistroLog.AplicarModosDepuracion(ParametrosApp);
  FPresentacionInicio.Configurar(ParametrosApp, oVersion);
  FormManager.ModoSDI := SameText(
    Trim(ParametrosApp.GetString('appModoVentanas', 'SDI')), 'SDI');
  Self.OnResize := FormResize;
  AjustarBarraEstado;
end;

procedure TfrmMtoPrincipal.RegistrarInicioAplicacion;
begin
  FComposicion.RegistrarInicioFiscal;
end;

procedure TfrmMtoPrincipal.InicializarAplicacion(
  const AFabricaConexiones: IFabricaConexionesUniDAC;
  const AContextoSesion: IContextoSesionAplicacion;
  const AResultadoLicencia: TResultadoLicenciaAplicacion;
  const ARutaIni: string; AAccesoAutomatico: Boolean);
begin
  FAccesoAutomatico := AAccesoAutomatico;
  FRutaIniSesion := ARutaIni;
  FFabricaConexiones := AFabricaConexiones;
  CrearCasoUsoArranqueAplicacion(
    Self as IPasosArranqueAplicacion).Ejecutar(
      AContextoSesion,
      AResultadoLicencia);
end;

procedure TfrmMtoPrincipal.CargarServiciosAplicacion(
  const AResultadoLicencia: TResultadoLicenciaAplicacion);
begin
  CrearParametrosSesion(AResultadoLicencia);
  CrearServiciosSesion;
  if not EsPuestoIA then
    ComprobarConfiguracionFiscal;
  CargarDatosArranque;
end;

procedure TfrmMtoPrincipal.ActivarAplicacion;
begin
  RegistrarFabricasPantallas;
  IniciarProcesosSegundoPlano;
end;

procedure TfrmMtoPrincipal.PresentarAplicacion(
  const AIdentidad: TIdentidadSesion;
  const AUbicacion: TUbicacionSesion);
begin
  if ParametrosApp.Licencia.Comprobada and
     EstadoLicenciaEsDemo(ParametrosApp.Licencia.Estado) then
  begin
    FPanelModoDemo := JvStatusBar1.Panels.Add;
    // Dejar el panel del reloj al final.
    FPanelModoDemo.Index := JvStatusBar1.Panels.Count - 2;
    ActualizarTextoModoDemo;
  end;
  ActualizarEstadoSesion(AIdentidad, AUbicacion);
  ConfigurarPresentacionPrincipal;
end;

procedure TfrmMtoPrincipal.FinalizarArranqueAplicacion;
begin
  if EsPuestoIA then
  begin
    if not ComprobarUbicacionSesionArranque then
      ExitProcess(4);
  end
  else
  begin
    LimpiarEjecutablesAnteriores(ExpandFileName(ParamStr(0)));
    RegistrarInicioAplicacion;
    FPresentacionInicio.CerrarSplash(1000);
    if not ComprobarUbicacionSesionArranque then
      Exit;
    MostrarAvisoCaducidadCertificados(ConexionPrincipal, RegistroLog);
    MostrarAvisoCaducidadesLotes;
    ComprobarIntegridadEjecutables;
    RevisarScriptsPendientesActualizacion;
    FComposicion.FinalizarArranqueFiscal;
  end;
end;

procedure TfrmMtoPrincipal.FormResize(Sender: TObject);
begin
  if Assigned(FPresentacionInicio) then
    FPresentacionInicio.CentrarFondo;
  AjustarBarraEstado;
end;

procedure TfrmMtoPrincipal.mnuTarifasClick(Sender: TObject);
begin
  if (mnuTarifas.Visible = True) then
    ShowMto(Self, 'Tarifas');
end;

procedure TfrmMtoPrincipal.CalculoTarifasClick(Sender: TObject);
var
  Catalogo: TCatalogoVenta;
  Guardar: TGuardarEnSesion;
  Ventana: TForm;
  Sesiones: string;

  function Permitido(const Pantalla: string;
    Accion: TAccionPermisoMto): Boolean;
  var
    Codigo: string;
  begin
    Codigo := CodigoPermisoMto(Pantalla, Accion);
    Result := Permisos.TienePermiso(Codigo, PermisoAusenteCodigo(Codigo));
  end;

begin
  if (Sender is TMenuItem) and TMenuItem(Sender).Visible and
    PuedeAbrirMenu(TMenuItem(Sender)) then
  begin
    Sesiones := RegistroPantallas.CallRegistrado(mnuSesionesCambioTarifa);
    Catalogo := CatalogoVenta(ConexionPrincipal, IdentidadSesion.Usuario,
      IdentidadSesion.Grupo, ParametrosCaja.TarifaDefecto,
      ParametrosCaja.GetString('vgerTarifaPeriodicaAutomatica', ''),
      Permitido('Tarifas', apmInsertar));
    if FormManager.FormActivo is TfrmMtoTarifasCambios then
      Catalogo.Almacenes :=
        TfrmMtoTarifasCambios(FormManager.FormActivo).AlmacenesStock;
    Guardar := nil;
    if Permitido(Sesiones, apmInsertar) and
      Permitido(Sesiones, apmModificar) then
      Guardar := GuardarPropuestaTarifa;
    Ventana := CrearVentanaCalculoVenta(Self, ConexionPrincipal, Catalogo,
      Sender = mnuTarifasEspecialesRebajas, Permitido(Sesiones, apmExcel),
      Guardar);
    try
      FormManager.RegistrarVentanaExterna(Ventana);
      FormManager.ActivarFormulario(Ventana);
    except
      Ventana.Free;
      raise;
    end;
  end;
end;

function TfrmMtoPrincipal.GuardarPropuestaTarifa(const Plan: TPlanVenta;
  const Articulos: TArticulosVenta; Aplicar: Boolean): Boolean;
var
  Opcion: TMenuItem;
  Guardada: Boolean;
begin
  if Plan.Rebajas then
    Opcion := mnuTarifasEspecialesRebajas
  else
    Opcion := mnuCalculoTarifas;
  if not PuedeAbrirMenu(Opcion) then
    raise Exception.CreateFmt(SErrorPermisoAbrirPantalla, [Opcion.Caption]);
  // Abrir la sesión solo al guardar. La carga síncrona permite situarse
  // en el borrador recién creado antes de la confirmación habitual.
  Guardada := False;
  ShowMto(Self, RegistroPantallas.CallRegistrado(mnuSesionesCambioTarifa), '',
    procedure(Formulario: TForm)
    begin
      Guardada := (Formulario as TfrmMtoTarifasCambios).PasarPropuestaSesion(
        Plan, Articulos, Aplicar);
    end, True);
  Result := Guardada;
end;

procedure TfrmMtoPrincipal.ConfigurarTiposDestinoCopia;
var
  oTipoFichero: TFileTypeItem;
begin
  saveDialog.FileTypes.Clear;
  oTipoFichero := saveDialog.FileTypes.Add;
  oTipoFichero.DisplayName := SCaptionFiltroCopiasCifradas;
  oTipoFichero.FileMask := '*.crypt';
  saveDialog.FileTypeIndex := 1;
end;

function TfrmMtoPrincipal.SolicitarDestinoCopia(
  out ARutaFichero: string): Boolean;
var
  sExtension: string;
begin
  ARutaFichero := '';
  sExtension := TPoliticaCopiasSeguridad.ExtensionModo(mpcCifrada);
  saveDialog.Title := STituloGuardarCopiaSeguridad;
  saveDialog.DefaultExtension := Copy(sExtension, 2, MaxInt);
  saveDialog.DefaultFolder := ParametrosApp.GetPath(
    'appDirCopiasSeguridad');
  saveDialog.Options := saveDialog.Options +
    [fdoStrictFileTypes, fdoOverwritePrompt];
  ConfigurarTiposDestinoCopia;
  saveDialog.FileName := NombreCopiaSeguridad(
    'copiaseguridad', ConexionPrincipal.Database, Now);
  Result := saveDialog.Execute;
  if Result then
  begin
    ARutaFichero := QuitarClaveDeRutaCopia(
      ChangeFileExt(saveDialog.FileName, sExtension));
    if not SameText(ARutaFichero, saveDialog.FileName) and
       FileExists(ARutaFichero) then
      Result := MessageDlg_fza(SPreguntaReemplazarFichero,
        mtConfirmation, [mbYes, mbNo], 0) = mrYes;
    if not Result then
      ARutaFichero := '';
  end;
end;

procedure TfrmMtoPrincipal.IniciarCopiaSeguridad(
  const ARutaFichero: string);
begin
  FRutaCopiaEnCurso := ARutaFichero;
  FCoordinadorOperaciones.IniciarCopia(ARutaFichero, '');
end;

procedure TfrmMtoPrincipal.CopiasdeSeguridad1Click(Sender: TObject);
var
  sRutaFichero: string;
begin
  if not PuedeAbrirMenu(HacerCopiadeSeguridad1) then
    RegistroLog.RegistrarAviso(
      'Intento de copia de seguridad sin permiso')
  else if FCoordinadorOperaciones.EnCurso then
    ShowMessage_fza(SAvisoCopiaConOperacionEnCurso)
  else if SolicitarDestinoCopia(sRutaFichero) then
    IniciarCopiaSeguridad(sRutaFichero);
end;

// validar iban online https://www.iban.com
// validar nif europeo https://ec.europa.eu/taxation_customs/tin/#/check-tin

procedure TfrmMtoPrincipal.AvisarFalloCargaPermisos(
  const ADetalle: string);
begin
  if not FFalloCargaPermisosAvisado then
  begin
    FFalloCargaPermisosAvisado := True;
    RegistroLog.RegistrarError(
      'No se pudieron cargar los permisos: ' + ADetalle);
    MessageDlg_fza(Format(SAvisoCargaPermisosRestringidos, [GetLogFolder]),
               mtWarning, [mbOK], 0);
  end;
end;

procedure TfrmMtoPrincipal.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  if Assigned(FMenusOcultosPorPermisos) and (Operation = opRemove) and
     (AComponent is TMenuItem) then
    FMenusOcultosPorPermisos.Remove(TMenuItem(AComponent));
  inherited;
end;

procedure TfrmMtoPrincipal.AplicarPermisosMenu;
var
  Indice: Integer;

  function ProcesarItem(AItem: TMenuItem): Boolean;
  var
    Hijo: Integer;
    Permitido, Habilitado: Boolean;
  begin
    Permitido := False;
    if AItem.Caption <> '-' then
    begin
      if AItem.Count = 0 then
        Permitido := PuedeAbrirMenu(AItem, False)
      else
        for Hijo := 0 to AItem.Count - 1 do
          if ProcesarItem(AItem.Items[Hijo]) then
            Permitido := True;
      if Permitido then
      begin
        if FMenusOcultosPorPermisos.TryGetValue(AItem, Habilitado) then
        begin
          FMenusOcultosPorPermisos.Remove(AItem);
          AItem.RemoveFreeNotification(Self);
          AItem.Visible := True;
          AItem.Enabled := Habilitado;
        end;
      end
      else if AItem.Visible and not FMenusOcultosPorPermisos.ContainsKey(AItem) then
      begin
        FMenusOcultosPorPermisos.Add(AItem, AItem.Enabled);
        AItem.FreeNotification(Self);
        AItem.Visible := False;
        AItem.Enabled := False;
      end;
    end;
    Result := Permitido and AItem.Visible;
  end;

begin
  if Assigned(Permisos) and (Menu <> nil) then
  begin
    if FMenusOcultosPorPermisos = nil then
      FMenusOcultosPorPermisos := TDictionary<TMenuItem, Boolean>.Create;
    for Indice := 0 to Menu.Items.Count - 1 do
      ProcesarItem(Menu.Items[Indice]);
    AplicarVisibilidadCarnetCliente;
    AplicarInterruptorRecogidas;
  end;
end;

procedure TfrmMtoPrincipal.AplicarVisibilidadCarnetCliente;
var
  bMostrar: Boolean;
begin
  bMostrar := ParametrosCaja.GetBool(PARAMETRO_MOSTRAR_CARNET_CLIENTE, False);
  mnuValeCarnetCaja.Visible := bMostrar and mnuMenuCaja.Visible and
    PuedeAbrirMenu(mnuValeCarnetCaja, False);
  mnuValeCarnetCaja.Enabled := mnuValeCarnetCaja.Visible;
  mnuCarnetConsultoria.Visible := bMostrar and mnuEditorPaginas.Visible;
  mnuCarnetConsultoria.Enabled := mnuCarnetConsultoria.Visible and
    mnuEditorPaginas.Enabled;
end;

procedure TfrmMtoPrincipal.CarnetConsultoriaClick(Sender: TObject);
begin
  if Sender = mnuValeCarnetCaja then
  begin
    if mnuValeCarnetCaja.Visible and mnuMenuCaja.Visible and
       PuedeAbrirMenu(mnuValeCarnetCaja) then
      EmitirValeCarnetConsultoria(ConexionPrincipal,
        ContextoSesion.Ubicacion.Empresa, True);
  end
  else if mnuCarnetConsultoria.Visible and mnuEditorPaginas.Visible then
  begin
    if Sender = mnuReglaCarnet then
      ConfigurarCarnetConsultoria(ConexionPrincipal,
        ContextoSesion.Ubicacion.Empresa)
    else if Sender = mnuAsociarCarnet then
      AsociarCarnetConsultoria(ConexionPrincipal)
    else if Sender = mnuEmitirValeCarnet then
      EmitirValeCarnetConsultoria(ConexionPrincipal,
        ContextoSesion.Ubicacion.Empresa);
  end;
end;

procedure TfrmMtoPrincipal.MenuConsultoriaClick(Sender: TObject);
const
  // Diseñador, carnet de cliente y separador.
  ITEMS_FIJOS_CONSULTORIA = 3;
var
  R: TRepositorioPaginas;
  P: TPaginaExtension;
  Paginas: TArray<TPaginaExtension>;
  Item, Padre, Ancestro, Candidato: TMenuItem;
  Pantalla: TfzaForm;
  i: Integer;

  function PadrePantalla(const APagina: TPaginaExtension): TMenuItem;
  var
    j: Integer;
    oMenu: TComponent;
  begin
    Result := nil;
    if APagina.MenuNuevo <> '' then
    begin
      for j := 0 to jvMnMenuPrin.Items.Count - 1 do
      begin
        Candidato := jvMnMenuPrin.Items[j];
        if (Candidato.Owner = FMenusPublicados) and
           SameText(Candidato.Hint, APagina.MenuNuevo) then
          Result := Candidato;
      end;
      if not Assigned(Result) then
      begin
        Result := TMenuItem.Create(FMenusPublicados);
        Result.Caption := StringReplace(APagina.MenuNuevo, '&', '&&',
          [rfReplaceAll]);
        Result.Hint := APagina.MenuNuevo;
        jvMnMenuPrin.Items.Add(Result);
      end;
    end
    else if APagina.MenuPadre <> '' then
    begin
      oMenu := FindComponent(APagina.MenuPadre);
      if oMenu is TMenuItem then
      begin
        Candidato := TMenuItem(oMenu);
        if (Candidato.GetParentMenu = jvMnMenuPrin) and (Candidato.Count > 0) then
          Result := Candidato;
      end;
    end;
    if not Assigned(Result) then
      Result := mnuConsultoria;
  end;

begin
  for Item in FMenusVisibilidadTemporal do
    Item.Visible := False;
  for Item in FMenusHabilitacionTemporal do
    Item.Enabled := False;
  FMenusVisibilidadTemporal := nil;
  FMenusHabilitacionTemporal := nil;
  RegistroPantallas.RecargarConsultoria;
  FreeAndNil(FMenusPublicados);
  FMenusPublicados := TComponent.Create(Self);
  R := TRepositorioPaginas.Create(ConexionPrincipal,Permisos,
    IdentidadSesion.Usuario);
  try
    mnuEditorPaginas.Caption := TextoConsultoria('Diseñador de consultoría') + '…';
    mnuEditorPaginas.Visible := R.PuedeDisenar;
    mnuEditorPaginas.Enabled := mnuEditorPaginas.Visible;
    Paginas := R.Publicaciones;
    // Las opciones sin posición aportan las entradas sobre las que se
    // insertan las opciones con posición, de menor a mayor.
    TArray.Sort<TPaginaExtension>(Paginas,
      TComparer<TPaginaExtension>.Construct(
        function(const A, B: TPaginaExtension): Integer
        begin
          Result := A.PosicionMenu - B.PosicionMenu;
          if Result = 0 then
            Result := CompareText(B.Id, A.Id);
          if (A.PosicionMenu = 0) and (B.PosicionMenu = 0) then
            Result := -Result;
        end));
    for P in Paginas do
      if not P.EsPromocionTpv and (P.TienePantallaPropia or P.Menu) then
      begin
        Item := TMenuItem.Create(FMenusPublicados);
        Item.Hint := P.Id;
        Item.OnClick := PaginaPublicadaClick;
        Padre := mnuConsultoria;
        if P.TieneConfiguracionMenu then
        begin
          Padre := PadrePantalla(P);
          Item.Caption := StringReplace(
            RotuloProyecto(P.Proyecto, P.RotuloPantalla), '&', '&&',
            [rfReplaceAll]);
          if P.IconoPantalla <> '' then
            try
              Item.ImageIndex := IndiceIconoMenu(icoMenu, P.IconoPantalla);
            except
              on E: Exception do
                RegistroLog.RegistrarAviso('Icono de Consultoría: ' + E.Message);
            end;
          if P.TienePantallaPropia then
          begin
            Item.Name := P.ComponenteMenuPantalla;
            Item.ShortCut := P.AtajoPantalla;
            Item.OnClick := MenuGenericoClick;
            Pantalla := RegistroPantallas.GetElement(P.LlamadaPantalla);
            if Assigned(Pantalla) then
            begin
              Pantalla.mnMenuItem := Item;
              Pantalla.PermisoMenu :=
                'consultoria.' + P.ClavePermiso + '.abrir';
            end;
          end;
          Ancestro := Padre;
          while Assigned(Ancestro) and (Ancestro <> mnuConsultoria) and
            (Ancestro <> jvMnMenuPrin.Items) do
          begin
            if not Ancestro.Visible then
            begin
              FMenusVisibilidadTemporal :=
                FMenusVisibilidadTemporal + [Ancestro];
              Ancestro.Visible := True;
            end;
            if not Ancestro.Enabled then
            begin
              FMenusHabilitacionTemporal :=
                FMenusHabilitacionTemporal + [Ancestro];
              Ancestro.Enabled := True;
            end;
            Ancestro := Ancestro.Parent;
          end;
        end
        else if P.Grupo = '' then
          Item.Caption := StringReplace(RotuloProyecto(P.Proyecto, P.Nombre),
            '&', '&&', [rfReplaceAll])
        else
          Item.Caption := StringReplace(P.Grupo + ' · ' +
            RotuloProyecto(P.Proyecto, P.Nombre), '&', '&&', [rfReplaceAll]);
        i := Padre.Count;
        if P.TieneConfiguracionMenu and (P.PosicionMenu > 0) and
           (P.PosicionMenu <= i) then
          i := P.PosicionMenu - 1;
        Padre.Insert(i, Item);
      end;
    // La barra solo separa algo si hay herramientas y publicaciones.
    mnuSepConsultoria.Visible := mnuEditorPaginas.Visible and
      (mnuConsultoria.Count > ITEMS_FIJOS_CONSULTORIA);
    mnuConsultoria.Visible := mnuEditorPaginas.Visible or
      (mnuConsultoria.Count > ITEMS_FIJOS_CONSULTORIA);
    mnuConsultoria.Enabled := mnuConsultoria.Visible;
    AplicarVisibilidadCarnetCliente;
  finally
    R.Free;
  end;
end;

procedure TfrmMtoPrincipal.EditorPaginasClick(Sender: TObject);
begin
  if EditarPaginasExtension(Self) then
    MenuConsultoriaClick(nil);
end;

procedure TfrmMtoPrincipal.PaginaPublicadaClick(Sender: TObject);
var
  R: TRepositorioPaginas;
  P: TPaginaExtension;
begin
  R := TRepositorioPaginas.Create(ConexionPrincipal,Permisos,
    IdentidadSesion.Usuario);
  try
    for P in R.Publicaciones do
      if SameText(P.Id, TMenuItem(Sender).Hint) then
        if P.TienePantallaPropia then
          ShowMto(Self, P.LlamadaPantalla)
        else if P.Menu and P.EsMantenimientoCompleto then
          AbrirMantenimientoConsultoria(Self,R,P)
        else if P.Menu then
          AbrirPaginaMenu(Self,R,P);
  finally
    R.Free;
  end;
end;

function TfrmMtoPrincipal.AbrirPantallaConsultoria(
  const ACall, AClave: string): TForm;
var
  R: TRepositorioPaginas;
  P: TPaginaExtension;
begin
  R := TRepositorioPaginas.Create(ConexionPrincipal, Permisos,
    IdentidadSesion.Usuario);
  try
    if not (R.BuscarDestinoPublicado(ACall, P) and P.TienePantallaPropia) then
      raise EValidacionBBDD.CreateFmt(TextoConsultoria(
        'No existe el mantenimiento «%s».'), [ACall]);
    Result := AbrirMantenimientoConsultoria(Self, R, P, AClave);
  finally
    R.Free;
  end;
end;

procedure TfrmMtoPrincipal.AplicarInterruptorTransito;
begin
  mnuCargasTransito.Visible := UsarAlmacenesTransito(ParametrosCaja) and
    PuedeAbrirMenu(mnuCargasTransito);
  mnuCargasTransito.Enabled := mnuCargasTransito.Visible;
end;

function TfrmMtoPrincipal.PuedeAccionRecogidas(
  AAccion: TAccionPermisoMto): Boolean;
var
  Pantalla, Codigo: string;
begin
  // Conserva los permisos con los que se accedía desde Lotes y caducidades.
  Pantalla := FComposicion.RegistroPantallas.CallRegistrado(mnuLotesCaducidades);
  if Pantalla = '' then
    Pantalla := 'LotesCaducidades';
  Codigo := CodigoPermisoMto(Pantalla, AAccion);
  Result := Assigned(Permisos) and
    Permisos.TienePermiso(Codigo, PermisoAusenteCodigo(Codigo));
end;

procedure TfrmMtoPrincipal.AplicarInterruptorRecogidas;
begin
  mnuRecogidasMateriasPrimas.Visible := Assigned(FComposicion) and
    RecogidasEnUso(ParametrosApp) and
    PuedeAbrirMenu(mnuRecogidasMateriasPrimas, False) and
    PuedeAbrirMenu(mnuLotesCaducidades, False) and
    PuedeAccionRecogidas(apmConsultar);
  mnuRecogidasMateriasPrimas.Enabled := mnuRecogidasMateriasPrimas.Visible;
end;

procedure TfrmMtoPrincipal.mnuAlmacenClick(Sender: TObject);
begin
  AplicarInterruptorTransito;
  AplicarInterruptorRecogidas;
end;

procedure TfrmMtoPrincipal.mnuRecogidasMateriasPrimasClick(Sender: TObject);
var
  P: TPermisosTrufa;
begin
  AplicarInterruptorRecogidas;
  if mnuRecogidasMateriasPrimas.Enabled then
  begin
    P.Modificar := PuedeAccionRecogidas(apmModificar);
    P.Imprimir := PuedeAccionRecogidas(apmImprimir);
    P.Exportar := PuedeAccionRecogidas(apmExcel);
    P.Costes := PuedeVerCostes(Permisos);
    TfrmTrufaRecogidas.Abrir(Self, UbicacionSesion.Empresa,
      IdentidadSesion.Usuario, ParametrosApp.GetString('appTemporadaDefecto'),
      ParametrosApp.GetString(PARAMETRO_PATRON_LOTE_RECEPCION,
        PATRON_LOTE_RECEPCION_DEFECTO), '', P);
  end;
end;

procedure TfrmMtoPrincipal.mnuBajasSinLoteClick(Sender: TObject);
var
  Contexto: IContextoSesionAplicacion;
begin
  if Assigned(FComposicion) and Assigned(FComposicion.DmConn) and
     PuedeAbrirMenu(mnuBajasSinLote) then
  begin
    Contexto := FComposicion.ContextoSesion;
    TfrmModalBajasSinLote.Ejecutar(Self, FComposicion.DmConn.conUni,
      Contexto.Ubicacion.Empresa, Contexto.Ubicacion.Almacen,
      AlmacenRestringido(Contexto, ParametrosApp), Contexto.Identidad.Usuario);
  end;
end;

// Se reevalúa al desplegar Ventas Mayor: encender o apagar appListasRegalos
// en Parámetros surte efecto sin reiniciar. Encendido, el permiso del menú
// sigue decidiendo si se puede abrir.
procedure TfrmMtoPrincipal.AplicarInterruptorListasRegalos;
begin
  mnuListasRegalosPrestaShop.Visible :=
    ParametrosApp.GetBool(PARAMETRO_LISTAS_REGALOS, False) and
    PuedeAbrirMenu(mnuListasRegalosPrestaShop);
  mnuListasRegalosPrestaShop.Enabled := mnuListasRegalosPrestaShop.Visible;
end;

procedure TfrmMtoPrincipal.mnuVentasMayorClick(Sender: TObject);
begin
  AplicarInterruptorListasRegalos;
  mnuListadoEfectosCobro.Visible := EfectosVenta1.Visible;
  mnuListadoEfectosCobro.Enabled := EfectosVenta1.Enabled;
end;

// F-LOTEC: los menús de trazabilidad solo existen con su interruptor
// (con todo apagado la aplicación es la de antes).
procedure TfrmMtoPrincipal.AplicarInterruptoresTrazabilidad;
var
  Activacion: TActivacionTrazabilidad;
  bReparaciones: Boolean;
begin
  Activacion := TActivacionTrazabilidad.Leer(ParametrosApp);
  // Reparaciones y garantías: con cualquiera de sus dos interruptores.
  bReparaciones := ParametrosApp.GetBool(PARAMETRO_REPARACIONES, False);
  if bReparaciones then
    mnuGarantiasReclamaciones.Caption := STituloReparacionesGarantias
  else if not Activacion.Garantias then
  begin
    mnuGarantiasReclamaciones.Visible := False;
    mnuGarantiasReclamaciones.Enabled := False;
  end;
  if not Activacion.AlgunModoActivo and
     not HayPartidasReposicion(ConexionPrincipal) then
  begin
    mnuLotesCaducidades.Visible := False;
    mnuLotesCaducidades.Enabled := False;
  end;
  if not (Activacion.Series or Activacion.Lotes) then
  begin
    mnuBuscarSerie.Visible := False;
    mnuBuscarSerie.Enabled := False;
  end;
end;

// F-LOTEC-018: con lotes y appCaducidadAvisoArranque, cuántos lotes con
// stock están caducados o caducan en el plazo. Un fallo (p. ej. sin el
// script 784) no impide arrancar: queda en el LOG.
procedure TfrmMtoPrincipal.MostrarAvisoCaducidadesLotes;
var
  Aviso: TAvisoCaducidades;
begin
  if TActivacionTrazabilidad.Leer(ParametrosApp).Lotes and
     ParametrosApp.GetBool(PARAMETRO_CADUCIDAD_AVISO_ARRANQUE) then
  try
    Aviso := ContarCaducidades(ConexionPrincipal,
      ContextoSesion.Ubicacion.Empresa,
      ParametrosApp.GetInt(PARAMETRO_CADUCIDAD_DIAS_AVISO,
        CADUCIDAD_DIAS_AVISO_DEFECTO));
    if Aviso.HayAviso then
      MessageDlg_fza(Format(SAvisoCaducidadesArranque,
        [Aviso.Caducados, Aviso.Proximos]), mtWarning, [mbOK], 0);
  except
    on E: Exception do
      RegistroLog.RegistrarAviso(
        'Aviso de caducidades no disponible: ' + E.Message);
  end;
end;

// FZ-ISSUE-398: la empresa, el almacén y la caja por defecto del usuario
// tienen que existir (tras una migración quedan los de la demo). Se avisa
// con un error; quien puede entrar en Usuarios sigue, para corregirlo, y
// al resto se le saca del programa. False = se está cerrando.
function TfrmMtoPrincipal.ComprobarUbicacionSesionArranque: Boolean;
var
  Inexistente: TUbicacionSesionInexistente;
  sUsuario: string;
begin
  Result := True;
  try
    Inexistente := ComprobarUbicacionSesion(ConexionPrincipal,
      ContextoSesion.Ubicacion);
  except
    on E: Exception do
    begin
      RegistroLog.RegistrarAviso(
        'Comprobación de la ubicación de la sesión no disponible: ' +
        E.Message);
      Inexistente := Default(TUbicacionSesionInexistente);
    end;
  end;
  if Inexistente.Alguna then
  begin
    sUsuario := ContextoSesion.Identidad.Usuario;
    Result := PuedeAbrirMenu(mnuUsuarios);
    if Result then
    begin
      RegistroLog.RegistrarError(Format(
        SErrorUbicacionSesionInexistente, [sUsuario, Inexistente.Detalle]));
      MessageDlg_fza(Format(SErrorUbicacionSesionInexistente,
        [sUsuario, Inexistente.Detalle]), mtError, [mbOK], 0);
    end
    else
    begin
      RegistroLog.RegistrarError(Format(
        SErrorUbicacionSesionInexistenteSalir,
        [sUsuario, Inexistente.Detalle]));
      MessageDlg_fza(Format(SErrorUbicacionSesionInexistenteSalir,
        [sUsuario, Inexistente.Detalle]), mtError, [mbOK], 0);
      FSalidaForzada := True;
      PublicarCierreConOrigen(ocUbicacionInvalida);
    end;
  end;
end;

// Las pantallas de administración (PERMISOS_ADMINISTRACION) exigen una
// concesión del usuario o de su grupo; el resto se permite si no hay regla.
function TfrmMtoPrincipal.PuedeAbrirMenu(AItem: TMenuItem;
  AConsultarVigencia: Boolean): Boolean;
var
  sCodigo: string;
begin
  if AConsultarVigencia then
    ActualizarPermisosAplicacion(Permisos);
  if AItem = mnuInformesPersonalizadosTickets then
    Result := IdentidadSesion.GrupoRaiz = 'S'
  else
  begin
    if AItem = mnuFacturacionEmpresasMayor then
      AItem := mnuFacturasProforma;
    sCodigo := FComposicion.RegistroPantallas.CodigoMenu(AItem);
    Result := PuedeAccederPantalla(Permisos, sCodigo,
      FComposicion.RegistroPantallas.CallRegistrado(AItem));
    // FZ-ISSUE-2690: el vale requiere su permiso y el del Menú de Caja.
    if Result and (AItem = mnuValeCarnetCaja) then
      Result := PuedeAbrirMenu(mnuMenuCaja, False);
    // Las dos calculadoras muestran costes y crean sesiones. El permiso
    // de su propio menú nunca sustituye al de consulta de sesiones.
    if Result and ((AItem = mnuCalculoTarifas) or
      (AItem = mnuTarifasEspecialesRebajas)) then
      Result := PuedeVerCostes(Permisos) and
        (RegistroPantallas.CallRegistrado(mnuSesionesCambioTarifa) <> '') and
        PuedeAbrirMenu(mnuSesionesCambioTarifa, False);
    // FZ-ISSUE-2496: la opción abre la pantalla de Sesiones, registrada en
    // el submenú. Sin ese permiso no se ofrece.
    if Result and (AItem = mnuCrearArtculosyunpedidoounalbarn) then
      Result := PuedeAccederPantalla(Permisos,
        FComposicion.RegistroPantallas.CodigoMenu(Sesiones1),
        FComposicion.RegistroPantallas.CallRegistrado(Sesiones1));
    // FZ-ISSUE-2169: facturar entre empresas es tarea de la central. Un
    // usuario limitado a su tienda necesita el permiso concedido.
    if Result and (AItem = mnuFacturasProforma) and
       (AlmacenRestringido(ContextoSesion, ParametrosApp) <> '') then
      Result := Permisos.TienePermiso(sCodigo, paDenegar);
  end;
end;

procedure TfrmMtoPrincipal.ActualizarProgreso(
  const AEtapa: string;
  APaso, ATotal: Integer;
  AFilaGlobal, AFilasGlobalTotal: Integer);
var
  iPorcentaje: Integer;
begin
  if Assigned(FProgressBar) and FProgressBar.Visible then
  begin
    if AFilasGlobalTotal > 0 then
    begin
      FProgressBar.Max := AFilasGlobalTotal;
      FProgressBar.Position := AFilaGlobal;
      FProgresoBarraTareas.Valor(AFilaGlobal, AFilasGlobalTotal);
    end;
    // Con un solo paso (comprimir y cifrar) no se sabe cuánto falta.
    if AFilasGlobalTotal > 1 then
    begin
      iPorcentaje := Trunc(100 * (AFilaGlobal / AFilasGlobalTotal));
      // Se cuentan antes de empezar: pueden entrar filas mientras tanto.
      if iPorcentaje > 100 then
        iPorcentaje := 100;
      FProgressLabel.Caption := Format(SProgresoCopiaSeguridadEnCurso,
        [iPorcentaje, Format('%s  %d / %d', [AEtapa, APaso, ATotal])]);
    end
    else
    begin
      FProgressLabel.Caption := AEtapa;
      FProgresoBarraTareas.Indeterminado;
    end;
    FProgressBar.Update;
    FProgressLabel.Update;
  end;
end;

procedure TfrmMtoPrincipal.FinalizarOperacion(
  ATipo: TTipoOperacionAplicacion;
  AResultado: TResultadoCopiaSeguridad;
  const AError: string;
  ALogBuffer: TStringList);
var
  bCopiaPreviaRestauracion: Boolean;
  bReiniciarRestauracion: Boolean;
  LogForm: TfrmMtoModalScriptLog;
begin
  if Assigned(FProgressBar) then
    FProgressBar.Visible := False;
  if Assigned(FProgressLabel) then
    FProgressLabel.Visible := False;
  if Assigned(FProgresoBarraTareas) then
    FProgresoBarraTareas.Quitar;
  pnlPPBottom.Visible := False;
  AjustarBarraEstado;
  if ATipo = toaCopiaSeguridad then
    FResultadoUltimaCopia := AResultado;
  bCopiaPreviaRestauracion :=
    (ATipo = toaCopiaSeguridad) and
    (FRutaRestauracionPendiente <> '');
  bReiniciarRestauracion :=
    bCopiaPreviaRestauracion and
    (AResultado = rcsCompletada);
  if bCopiaPreviaRestauracion then
  begin
    FreeAndNil(ALogBuffer);
    if AResultado = rcsCancelada then
      ShowMessage_fza(SOperacionCancelada)
    else if AResultado = rcsFallida then
      ShowMessage_fza(Format(SErrorCrearCopiaSeguridad, [AError]));
    if not bReiniciarRestauracion then
      FRutaRestauracionPendiente := '';
  end
  else if (AResultado = rcsFallida) and (AError = '') then
    FreeAndNil(ALogBuffer)
  else if ATipo = toaCopiaSeguridad then
  begin
    FreeAndNil(ALogBuffer);
    if AResultado = rcsCancelada then
      ShowMessage_fza(SOperacionCancelada)
    else if AResultado = rcsCompletada then
      ShowMessage_fza(Format(SInfoCopiaSeguridadGuardadaEn,
        [FRutaCopiaEnCurso]))
    else
      ShowMessage_fza(Format(SErrorCrearCopiaSeguridad, [AError]));
  end
  else if ATipo = toaRestauracion then
  begin
    if AResultado = rcsCancelada then
    begin
      FreeAndNil(ALogBuffer);
      ShowMessage_fza(SAvisoRestauracionCancelada);
    end
    else
    begin
      LogForm := TfrmMtoModalScriptLog.Create(Self);
      LogForm.Caption := STituloProgresoRecuperacionCopia;
      LogForm.LogMemo.Lines.Add(
        SEncabezadoRestauracionCopiaSeguridad);
      LogForm.LogMemo.Lines.Add(
        '-------------------------------------------------');
      if Assigned(ALogBuffer) then
      begin
        LogForm.AppendLines(ALogBuffer);
        FreeAndNil(ALogBuffer);
      end;
      LogForm.Show;
      if AResultado = rcsCompletada then
        ShowMessage_fza(SInfoCopiaRecuperada)
      else
        ShowMessage_fza(Format(SErrorRestaurarCopiaSeguridad, [AError]));
    end;
  end;
  if bReiniciarRestauracion then
  begin
    PostMessage(
      Handle,
      WM_REINICIAR_RESTAURACION,
      0,
      0);
  end;
end;

procedure TfrmMtoPrincipal.SolicitarCancelarOperacionEnCurso;
begin
  if Assigned(FCoordinadorOperaciones) and
     FCoordinadorOperaciones.EnCurso then
  begin
    if FCoordinadorOperaciones.CancelacionSolicitada then
      ShowMessage_fza(SCancelacionSolicitada)
    else if MessageDlg_fza(
         SPreguntaCancelarOperacion,
         mtWarning,
         [mbYes, mbNo],
         0,
         mbNo) = mrYes then
    begin
      FCoordinadorOperaciones.SolicitarCancelacion;
    end;
  end;
end;

procedure TfrmMtoPrincipal.MostrarOperacion;
begin
  if FProgressLabel = nil then
  begin
    FProgressLabel := TcxLabel.Create(Self);
    FProgressLabel.Parent := pnlPPBottom;
    FProgressLabel.Align := alTop;
    FProgressLabel.AutoSize := False;
    FProgressLabel.Height := 26;
    FProgressLabel.Caption := '';
    FProgressLabel.Transparent := True;
  end;
  if FProgressBar = nil then
  begin
    FProgressBar := TProgressBar.Create(Self);
    FProgressBar.Parent := pnlPPBottom;
    FProgressBar.Align := alTop;
    FProgressBar.Height := 18;
    FProgressBar.Min := 0;
    FProgressBar.Max := 100;
    FProgressBar.Position := 0;
    FProgressBar.Smooth := True;
  end;
  if FProgresoBarraTareas = nil then
    FProgresoBarraTareas := TProgresoBarraTareas.Create(Handle);
  // Hasta que se cuentan las filas no hay porcentaje.
  FProgresoBarraTareas.Indeterminado;
  FProgressLabel.Visible := True;
  FProgressBar.Visible := True;
  pnlPPBottom.Visible := True;
  AjustarBarraEstado;
  FProgressBar.Position := 0;
  FProgressLabel.Caption := SCaptionPreparando;
  FProgressBar.Update;
  FProgressLabel.Update;
end;

procedure TfrmMtoPrincipal.MostrarCancelando;
begin
  if Assigned(FProgressLabel) then
  begin
    FProgressLabel.Caption := SCaptionCancelandoOperacion;
    FProgressLabel.Update;
  end;
end;

function TfrmMtoPrincipal.CrearCopiaConEspera(
  const ARutaFichero: string): Boolean;
var
  hSinEvento: THandle;
begin
  FResultadoUltimaCopia := rcsFallida;
  IniciarCopiaSeguridad(ARutaFichero);
  hSinEvento := 0;
  // El llamador necesita el resultado antes de aplicar el script.
  // La exportación y el cifrado los ejecuta el worker, nunca la UI.
  while FCoordinadorOperaciones.EnCurso do
  begin
    Application.ProcessMessages;
    CheckSynchronize(0);
    if FCoordinadorOperaciones.EnCurso then
      MsgWaitForMultipleObjects(
        0, hSinEvento, False, 50, QS_ALLINPUT);
  end;
  Result := FResultadoUltimaCopia = rcsCompletada;
end;

function TfrmMtoPrincipal.CrearCopiaPreviaScript: Boolean;
var
  sRutaFichero: string;
begin
  Result := SolicitarDestinoCopia(sRutaFichero);
  if Result then
    Result := CrearCopiaConEspera(sRutaFichero);
end;

procedure TfrmMtoPrincipal.PrepararReinicioRestauracion;
begin
  if FRutaRestauracionPendiente <> '' then
  begin
    ShowMessage_fza(
      TextoReinicioRestauracion(FRutaRestauracionPendiente));
    FReiniciando := True;
    FRelanzarLoginPendiente := True;
    CerrarConOrigen(ocReinicioRestauracion);
  end;
end;

procedure TfrmMtoPrincipal.WMReiniciarRestauracion(
  var AMensaje: TMessage);
begin
  PrepararReinicioRestauracion;
  AMensaje.Result := 0;
end;

function TfrmMtoPrincipal.CrearCopiaPreviaScriptSoporte: Boolean;
begin
  Result := CrearCopiaPreviaScript;
end;

procedure TfrmMtoPrincipal.FormActivate(Sender: TObject);
begin
  inherited;
  AplicarInterruptorTransito;
end;

procedure TfrmMtoPrincipal.AplicarDegradadoBordes;
begin
  inherited;
  if Assigned(FPresentacionInicio) then
    FPresentacionInicio.AplicarDegradadoFondo(
      IntensidadDegradadoBordes <> irSin);
end;

destructor TfrmMtoPrincipal.Destroy;
begin
  FreeAndNil(FAsistente);
  Application.UnhookMainWindow(AtenderMensajeVentanaAplicacion);
  if Assigned(FInyeccionConfiguracion) then
    FInyeccionConfiguracion.RetirarFabricas;
  FreeAndNil(FInyeccionConfiguracion);
  if Assigned(FInyeccionCaja) then
    FInyeccionCaja.RetirarFabricas;
  FreeAndNil(FInyeccionCaja);
  if Assigned(FInyeccionMantenimientos) then
    FInyeccionMantenimientos.RetirarFabricas;
  FreeAndNil(FInyeccionMantenimientos);
  FCoordinadorOperaciones := nil;
  FGestorExcepciones := nil;
  FreeAndNil(FPresentacionInicio);
  FreeAndNil(FMenusOcultosPorPermisos);
  FreeAndNil(FIndicadoresColas);
  FreeAndNil(FProgresoBarraTareas);
  FreeAndNil(FComposicion);
  FFabricaConexiones := nil;
  inherited;
end;

function TfrmMtoPrincipal.ConsultarDecisionCierrePrestaShop:
  TDecisionCierrePrestaShop;
var
  oBoton: TTaskDialogButtonItem;
  oDialogo: TTaskDialog;
begin
  Result := dcpCancelar;
  oDialogo := TTaskDialog.Create(Self);
  try
    oDialogo.Caption := Application.Title;
    oDialogo.Title := STituloCierreColaPrestaShop;
    oDialogo.Text := STextoCierreColaPrestaShop;
    oDialogo.CommonButtons := [];
    oDialogo.Flags := [
      tfAllowDialogCancellation,
      tfPositionRelativeToWindow,
      tfUseCommandLinks];
    oDialogo.MainIcon := tdiWarning;

    oBoton := TTaskDialogButtonItem(oDialogo.Buttons.Add);
    oBoton.Caption := SBotonEsperarCierrePrestaShop;
    oBoton.CommandLinkHint := SPistaEsperarCierrePrestaShop;
    oBoton.ModalResult := mrYes;
    oDialogo.Buttons.DefaultButton := oBoton;

    oBoton := TTaskDialogButtonItem(oDialogo.Buttons.Add);
    oBoton.Caption := SBotonForzarCierrePrestaShop;
    oBoton.CommandLinkHint := SPistaForzarCierrePrestaShop;
    oBoton.ModalResult := mrNo;

    oBoton := TTaskDialogButtonItem(oDialogo.Buttons.Add);
    oBoton.Caption := SBotonCancelarCierrePrestaShop;
    oBoton.CommandLinkHint := SPistaCancelarCierrePrestaShop;
    oBoton.ModalResult := mrCancel;

    if oDialogo.Execute(Handle) then
    begin
      case oDialogo.ModalResult of
        mrYes:
          Result := dcpEsperar;
        mrNo:
          Result := dcpCerrarDeTodosModos;
      else
        Result := dcpCancelar;
      end;
    end;
  finally
    FreeAndNil(oDialogo);
  end;
end;

procedure TfrmMtoPrincipal.RelanzarLoginSiPendiente;
var
  iResultado: HINST;
  sParametros: string;
begin
  if FRelanzarLoginPendiente then
  begin
    FRelanzarLoginPendiente := False;
    sParametros := '"' + FRutaIniSesion + '" /relogin';
    if FRutaRestauracionPendiente <> '' then
    begin
      sParametros := sParametros + ' /restaurar "' +
        FRutaRestauracionPendiente + '"';
    end;
    // El programa nuevo puede ponerse delante al pedir la contraseña.
    AllowSetForegroundWindow(DWORD(-1));
    iResultado := ShellExecute(
      0,
      'open',
      PChar(Application.ExeName),
      PChar(sParametros),
      nil,
      SW_SHOWNORMAL);
    if NativeInt(iResultado) <= 32 then
    begin
      RegistroLog.RegistrarError(
        'No se pudo relanzar ViraCash para solicitar el login. Código: ' +
        IntToStr(NativeInt(iResultado)));
      ShowMessage_fza(Format(
        SErrorRelanzarViraCash,
        [NativeInt(iResultado)]));
    end;
    FRutaRestauracionPendiente := '';
  end;
end;

procedure TfrmMtoPrincipal.FormClose(Sender: TObject; var Action: TCloseAction);
const
  TextoOrigen: array[TOrigenCierre] of string = (
    'llamada a Close sin origen registrado',
    'usuario, menú Archivo > Salir',
    'usuario, tecla Escape en el menú principal',
    'usuario, atajo Alt+F4',
    'WM_SYSCOMMAND/SC_CLOSE (cierre de ventana)',
    'WM_CLOSE recibido por la ventana principal',
    'WM_CLOSE recibido por la ventana de aplicación',
    'ubicación de sesión no válida al arrancar',
    'reinicio para restaurar una copia de seguridad',
    'reinicio para instalar una actualización',
    'usuario, cambiar de usuario',
    'usuario, cerrar sesión',
    'error al mostrar la ventana principal',
    'usuario, ventana de bloqueo > Salir de ViraCash');
var
  GestorContexto: IGestorContextoSesion;
begin
  // Sin desmarcar hasta que acabe el proceso: un segundo FormClose durante
  // las esperas de este liberaría la composición que aún se está usando.
  FCierreEnCurso := True;
  RegistrarDiagnosticoCierre(
    'Origen del cierre de ViraCash: ' + TextoOrigen[FOrigenCierre]);
  if FMarcaSesion <> '' then
  begin
    RemoveProp(Handle, PChar(FMarcaSesion));
    FMarcaSesion := '';
  end;
  FreeAndNil(FAsistente);
  // Señalar a las tareas de segundo plano que la app se esta cerrando, ANTES
  // de empezar a liberar formularios y conexiones. Asi no arrancan trabajo
  // nuevo ni tocan formularios en destruccion
  // (ver inMtoGen.EjecutarEnBackground
  // y el destructor de TfrmMtoGen).
  if Supports(
    ContextoSesion,
    IGestorContextoSesion,
    GestorContexto
  ) then
    GestorContexto.MarcarCierreAplicacion;
  // El lote usa Synchronize para mantener VCL/FastReport en el hilo
  // principal. Se cancela y espera antes de invalidar las conexiones.
  DetenerLoteImpresionFacturasAlCerrar;
  if Assigned(FComposicion) then
  begin
    if not EsPuestoIA then
    begin
      FComposicion.RegistrarCierreFiscal;
      FComposicion.DetenerProcesosSegundoPlano;
    end;
  end;
  // Las ventas flotantes conservan referencias a servicios de la sesion.
  // Deben destruirse antes de liberar la composicion que los proporciona.
  LiberarOperacionesCaja;
  inherited;
  try
    RegistroLog.RegistrarInformacion('Cerrando ventana principal');
    tmr1.Enabled := False;
    if Assigned(FormManager) then
    try
      FormManager.CloseAll;
    except
      on E: Exception do
        RegistroLog.RegistrarError('Error en CloseAll: ' + E.Message);
    end;
    AsignarFotosArticulos(nil);
    AsignarUnidadesMedida(nil);
    AsignarTraducciones(nil);
    AsignarParametros(nil, nil);
    DesvincularConsultaStockPrincipal;
    AsignarPerfilesUsuario(
      CrearServiciosPerfilesUsuario(nil, nil, nil));
    AsignarFiltrosGuardados(
      CrearServiciosFiltrosGuardados(nil, nil, nil));
    AsignarAuditoriaDatos(nil);
    RegistroLog.AsignarMonitorSQL(nil);
    AsignarMonitorSQL(nil);
    AsignarConexiones(nil);
    AsignarInformesGuiasCache(nil);
    FCoordinadorOperaciones := nil;
    FreeAndNil(FIndicadoresColas);
    FreeAndNil(FComposicion);
    FFabricaConexiones := nil;
    if Assigned(FAppEvents) then
    begin
      FAppEvents.OnException := nil;
      FAppEvents.OnMessage := nil;
    end;
    FGestorExcepciones := nil;
    RelanzarLoginSiPendiente;
  finally
    RegistroLog.RegistrarInformacion('Ventana principal Cerrada');
    Action := caFree;
  end;
end;

function TfrmMtoPrincipal.PosponerCierrePorModal: Boolean;
var
  FormularioModal: TCustomForm;
begin
  Result := Application.ModalLevel > 0;
  if Result then
  begin
    FormularioModal := Screen.FocusedForm;
    if Assigned(FormularioModal) and
       (fsModal in FormularioModal.FormState) then
    begin
      // ShowModal debe retornar y liberar el formulario antes de destruir
      // los servicios de sesion que todavia conserva el modal.
      FormularioModal.Close;
      FNivelModalCierrePendiente := Application.ModalLevel;
      PublicarCierreConOrigen(FOrigenCierre);
    end;
  end;
end;

function TfrmMtoPrincipal.PrepararCierreAplicacion: Boolean;
var
  CierreConfirmado: Boolean;
  ModalCerrado: Boolean;
  EmpresaDestino: string;
begin
  CierreConfirmado := FNivelModalCierrePendiente > 0;
  ModalCerrado := not CierreConfirmado or
    (Application.ModalLevel < FNivelModalCierrePendiente);
  FNivelModalCierrePendiente := 0;
  // Si el modal veto su cierre, se cancela tambien la salida pendiente.
  if not ModalCerrado then
    Result := False
  else if Assigned(FCoordinadorOperaciones) and
     FCoordinadorOperaciones.EnCurso then
  begin
    Result := False;
    SolicitarCancelarOperacionEnCurso;
  end
  // Cierre por reinicio de sesión ('Cambiar de usuario'): omite sólo la pregunta
  // general. La protección de una fila PrestaShop activa se aplica después.
  else if FReiniciando or CierreConfirmado or FSalidaForzada or
    (FOrigenCierre = ocCerrarSesion) then
    Result := True
  else
  begin
    Result := MessageDlg_fza(SPreguntaSalirAplicacion,
      mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes;
  end;
  if Result then
  begin
    if not FReiniciando then
      Result := PuedenCerrarOperacionesCaja
    else if FRelanzarLoginPendiente and
       (FRutaRestauracionPendiente = '') and HayOperacionesCajaPendientes then
    begin
      Result := False;
      MessageDlg_fza(SAvisoVentasPendientesAlCambiarUsuario,
        mtWarning, [mbOK], 0);
    end;
  end;
  if Result and Assigned(FormManager) then
  begin
    EmpresaDestino := '';
    if FRelanzarLoginPendiente and (FRutaRestauracionPendiente = '') then
    begin
      try
        EmpresaDestino := EmpresaAsignadaUsuario(
          ConexionPrincipal, IdentidadSesion.Usuario);
      except
        on E: Exception do
          RegistroLog.RegistrarAviso(
            'No se pudo consultar la empresa del próximo inicio: ' +
            E.Message);
      end;
    end;
    if (EmpresaDestino <> '') and
       not SameText(EmpresaDestino, UbicacionSesion.Empresa) then
      Result := FormManager.PrepararCierre(
        function(AFormulario: TForm): Boolean
        begin
          if AFormulario is TfrmMtoGen then
            Result := TfrmMtoGen(AFormulario).CloseQueryAlCambiarEmpresa(
              EmpresaDestino)
          else
            Result := AFormulario.CloseQuery;
        end)
    else
      Result := FormManager.PrepararCierre;
  end;
  if Result and Assigned(FComposicion) then
  begin
    Result := FComposicion.PrepararCierrePrestaShop(
      function: TDecisionCierrePrestaShop
      begin
        Result := ConsultarDecisionCierrePrestaShop;
      end);
  end;
  if Result then
    Result := not PosponerCierrePorModal;
  if (not Result) and (FNivelModalCierrePendiente = 0) and
     FRelanzarLoginPendiente then
  begin
    FRelanzarLoginPendiente := False;
    FReiniciando := False;
    FRutaRestauracionPendiente := '';
  end;
end;

procedure TfrmMtoPrincipal.FormCloseQuery(Sender: TObject;
  var CanClose: Boolean);
begin
  inherited;
  // Los diálogos del cierre y las esperas a los hilos (TThread.WaitFor)
  // atienden mensajes: otra petición de cierre que llegue mientras se
  // decide o se ejecuta uno (varios clics en cerrar) se descarta.
  CanClose := not FCierreEnCurso and
    (not FSesionBloqueada or FSalidaDesdeBloqueo);
  if CanClose then
  begin
    FCierreEnCurso := True;
    try
      CanClose := PrepararCierreAplicacion;
      if CanClose and (FOrigenCierre = ocCerrarSesion) then
        ExigirClaveAlEntrar(FRutaIniSesion, True);
    finally
      FCierreEnCurso := False;
    end;
  end;
end;

procedure TfrmMtoPrincipal.RegistrarDiagnosticoCierre(
  const AMensaje: string; AAviso: Boolean);
begin
  if Assigned(RegistroLog) then
  try
    if AAviso then
      RegistroLog.RegistrarAviso(AMensaje)
    else
      RegistroLog.RegistrarInformacion(AMensaje);
  except
    on E: EInOutError do
      OutputDebugString(PChar(AMensaje + '. Error al escribir el log: ' +
        E.Message));
  end;
end;

procedure TfrmMtoPrincipal.CerrarConOrigen(AOrigen: TOrigenCierre);
var
  OrigenAnterior: TOrigenCierre;
begin
  OrigenAnterior := FOrigenCierre;
  FOrigenCierre := AOrigen;
  try
    Close;
  finally
    FOrigenCierre := OrigenAnterior;
  end;
end;

procedure TfrmMtoPrincipal.PublicarCierreConOrigen(AOrigen: TOrigenCierre);
begin
  PostMessage(Handle, WM_CERRAR_PRINCIPAL, Ord(AOrigen), 0);
end;

procedure TfrmMtoPrincipal.WMCerrarPrincipal(var AMensaje: TMessage);
begin
  if AMensaje.WParam <= WPARAM(Ord(High(TOrigenCierre))) then
    CerrarConOrigen(TOrigenCierre(AMensaje.WParam));
  AMensaje.Result := 0;
end;

procedure TfrmMtoPrincipal.WMClose(var AMensaje: TWMClose);
begin
  if FOrigenCierre = ocSinOrigen then
    CerrarConOrigen(ocMensajePrincipal)
  else
    inherited;
end;

procedure TfrmMtoPrincipal.WMSysCommand(var AMensaje: TWMSysCommand);
var
  OrigenAnterior: TOrigenCierre;
begin
  if Assigned(FPresentacionInicio) and FPresentacionInicio.Compacta and
     (((AMensaje.CmdType and $FFF0) = SC_MAXIMIZE) or
      ((AMensaje.CmdType and $FFF0) = SC_SIZE)) then
    AMensaje.Result := 0
  else if (AMensaje.CmdType and $FFF0) = SC_CLOSE then
  begin
    OrigenAnterior := FOrigenCierre;
    FOrigenCierre := ocCierreVentana;
    try
      inherited;
    finally
      FOrigenCierre := OrigenAnterior;
    end;
  end
  else
    inherited;
end;

function DetalleFinSesionWindows(AIndicadores: LPARAM): string;
var
  Indicadores: Cardinal;
begin
  Indicadores := Cardinal(AIndicadores);
  Result := ' (indicadores 0x' + IntToHex(Indicadores, 8);
  if (Indicadores and ENDSESSION_LOGOFF) <> 0 then
    Result := Result + ', cerrar sesión de usuario';
  if (Indicadores and ENDSESSION_CLOSEAPP) <> 0 then
    Result := Result + ', Windows solicita cerrar la aplicación';
  if (Indicadores and ENDSESSION_CRITICAL) <> 0 then
    Result := Result + ', cierre crítico';
  Result := Result + ')';
end;

procedure TfrmMtoPrincipal.WMQueryEndSession(
  var AMensaje: TWMQueryEndSession);
begin
  RegistrarDiagnosticoCierre(
    'WM_QUERYENDSESSION recibido por la ventana principal' +
    DetalleFinSesionWindows(TMessage(AMensaje).LParam));
  inherited;
end;

procedure TfrmMtoPrincipal.WMEndSession(var Message: TWMEndSession);
begin
  // EndSession = False: otro programa vetó el fin de sesión y se sigue.
  if Message.EndSession then
    TerminarPorFinSesionWindows(TMessage(Message).LParam)
  else
    RegistrarDiagnosticoCierre(
      'WM_ENDSESSION cancelado por Windows' +
      DetalleFinSesionWindows(TMessage(Message).LParam));
  Message.Result := 0;
end;

function TfrmMtoPrincipal.AtenderMensajeVentanaAplicacion(
  var AMensaje: TMessage): Boolean;
begin
  Result := False;
  case AMensaje.Msg of
    WM_CLOSE:
      if Application.MainForm = Self then
      begin
        CerrarConOrigen(ocMensajeAplicacion);
        Result := True;
      end;
    WM_QUERYENDSESSION:
      RegistrarDiagnosticoCierre(
        'WM_QUERYENDSESSION recibido por la ventana de aplicación' +
        DetalleFinSesionWindows(AMensaje.LParam));
    WM_ENDSESSION:
      if TWMEndSession(AMensaje).EndSession then
        TerminarPorFinSesionWindows(AMensaje.LParam);
  end;
end;

procedure TfrmMtoPrincipal.TerminarPorFinSesionWindows(
  AIndicadores: LPARAM);
var
  GestorContexto: IGestorContextoSesion;
begin
  if not FFinSesionWindows then
  begin
    FFinSesionWindows := True;
    RegistrarDiagnosticoCierre(
      'Origen del cierre de ViraCash: WM_ENDSESSION confirmado' +
      DetalleFinSesionWindows(AIndicadores) +
      '. Fin de la sesión de Windows: salida inmediata, se descartan ' +
      'los cambios sin grabar', True);
    if Supports(
      ContextoSesion,
      IGestorContextoSesion,
      GestorContexto
    ) then
      GestorContexto.MarcarCierreAplicacion;
    if Assigned(FComposicion) then
      FComposicion.RegistrarCierreFiscal;
    RegistrarDiagnosticoCierre('Ventana principal Cerrada');
    // Ni FormClose ni Halt: esperarían a las colas y a sus peticiones
    // HTTP, y Windows mostraría ViraCash como programa que impide cerrar
    // la sesión. Las transacciones abiertas las deshace el servidor al
    // caer la conexión.
    TerminateProcess(GetCurrentProcess, 0);
  end;
end;

procedure TfrmMtoPrincipal.mnArchivoSalirClick(Sender: TObject);
begin
  CerrarConOrigen(ocMenuSalir);
end;

procedure TfrmMtoPrincipal.CreateWnd;
begin
  inherited;
  if FMarcaSesion <> '' then
    SetProp(Handle, PChar(FMarcaSesion), 1);
end;

procedure TfrmMtoPrincipal.DestroyWnd;
begin
  if FMarcaSesion <> '' then
    RemoveProp(Handle, PChar(FMarcaSesion));
  inherited;
end;

procedure TfrmMtoPrincipal.FormShow(Sender: TObject);
begin
  if FException then
    PublicarCierreConOrigen(ocErrorInicio);
  if not FException then
  begin
    if not EsPuestoIA and not SameFileName(FRutaIniSesion, GetUserFolder +
      ChangeFileExt(ExtractFileName(ParamStr(0)), '.ini')) then
    begin
      FMarcaSesion := MarcaSesionViraCash(ParamStr(0), GetUserFolder);
      SetProp(Handle, PChar(FMarcaSesion), 1);
    end;
    // Garantiza el z-order y la visibilidad con el formulario ya visible
    imgFondoLogo.BringToFront;
    if Assigned(FPresentacionInicio) then
      FPresentacionInicio.ActualizarFondo;
    // Con la ventana ya creada: fondo del skin en la barra y submenus.
    FPainterMenu.AplicarFondo(jvMnMenuPrin);
    // Una vez por sesión, en segundo plano: la firma EV del ejecutable.
    if not EsPuestoIA and not FFirmaComprobada then
    begin
      FFirmaComprobada := True;
      ComprobarFirmaEjecutableAlArrancar(RegistroLog);
    end;
  end;
end;

procedure TfrmMtoPrincipal.AbrirCajonDesdePresentacion;
var
  Resultado: TResultadoAperturaCajon;
begin
  Resultado := AbrirCajonSinVenta(Permisos, ParametrosCaja);
  if not Resultado.Correcto then
  begin
    MessageDlg_fza(Resultado.Mensaje, mtWarning, [mbOK], 0);
  end;
end;

procedure TfrmMtoPrincipal.AppMessage(var Msg: TMsg; var Handled: Boolean);
var
  oControlActivo: TWinControl;
  oVentana: TForm;
  oTecla: TWMKey;
begin
  // Un diálogo puede haber consumido ya el Intro del lector.
  if Handled or FSesionBloqueada then
    Exit;
  oControlActivo := Screen.ActiveControl;
  Handled := Assigned(FormManager) and
    FormManager.ProcesarArrastre(Msg);
  if not Handled and Assigned(FormManager) then
    Handled := FormManager.ProcesarCambioVentana(Msg);
  if not Handled and
    ((Msg.message = WM_KEYDOWN) or (Msg.message = WM_SYSKEYDOWN)) then
    Handled := DespacharBorradoContextual(Word(Msg.wParam),
      KeyDataToShiftState(Msg.lParam));
  // FZ-ISSUE-204: '.' y ',' indistintos como separador decimal en los
  // editores numericos; el caracter se corrige y sigue su curso.
  if not Handled then
    TraducirSeparadorDecimal(Msg);
  // FZ-ISSUE-223: pegado normalizado y aviso de lo que la mascara de la
  // cantidad descartaria en silencio.
  if not Handled then
    Handled := ControlarEntradaDecimal(Msg);
  // Solo pulsaciones de tecla y descartando la autorrepeticion (bit 30).
  if (not Handled) and (Msg.message = WM_KEYDOWN) and
     ((Msg.lParam and $40000000) = 0) then
  begin
    // F9: abrir el cajon portamonedas desde cualquier ventana del programa
    // (caja, mantenimientos o el propio principal) si hay impresora de
    // tickets asignada. Sin impresora solo responde con la sesion de caja
    // abierta, para avisar de la falta de
    // configuracion. F9 sola, sin Ctrl/Alt/Mayus.
    if (Msg.wParam = WPARAM(VK_ESCAPE)) and
       Assigned(FCoordinadorOperaciones) and
       FCoordinadorOperaciones.EnCurso then
    begin
      SolicitarCancelarOperacionEnCurso;
      Handled := True;
    end
    else if (Msg.wParam = WPARAM(VK_ESCAPE)) and
            (Application.ModalLevel > 0) and
            not EsDesplegableAbierto(oControlActivo) and
            Assigned(Screen.ActiveForm) and
            (Screen.ActiveForm <> Self) then
    begin
      Screen.ActiveForm.Close;
      Handled := True;
    end
    else if (Msg.wParam = WPARAM(VK_F9)) and not F9AsignadoAlCobro and
       (ImpresoraCajaAsignada(ParametrosCaja) or
        MenuCajaAbierto) and
       (GetKeyState(VK_CONTROL) >= 0) and (GetKeyState(VK_MENU) >= 0) and
       (GetKeyState(VK_SHIFT) >= 0) then
    begin
      AbrirCajonDesdePresentacion;
      Handled := True;
    end
    // Ctrl+A conserva Seleccionar todo cuando el foco esta en un editor,
    // tambien el de una celda de rejilla (FZ-ISSUE-226).
    // La apertura de Articulos utiliza Ctrl+R.
    else if (Msg.wParam = WPARAM(Ord('A'))) and
            (GetKeyState(VK_CONTROL) < 0) and
            (GetKeyState(VK_MENU) >= 0) and
            (GetKeyState(VK_SHIFT) >= 0) and
            Assigned(oControlActivo) and
            ((oControlActivo is TcxCustomTextEdit) or
             (oControlActivo is TCustomEdit)) then
    begin
      if oControlActivo is TcxCustomTextEdit then
        TcxCustomTextEdit(oControlActivo).SelectAll
      else
        TCustomEdit(oControlActivo).SelectAll;
      Handled := True;
    end
    // Ctrl+E: consulta de articulos similares desde cualquier ventana.
    else if (Msg.wParam = WPARAM(Ord('E'))) and
             (GetKeyState(VK_CONTROL) < 0) and
             (GetKeyState(VK_MENU) >= 0) and
             (GetKeyState(VK_SHIFT) >= 0) then
    begin
      mnuArticulosSimilaresClick(Self);
      Handled := True;
    end
    // Ctrl+U: consulta de stock global, precargando el articulo en foco.
    else if (Msg.wParam = WPARAM(Ord('U'))) and
             (GetKeyState(VK_CONTROL) < 0) and
             (GetKeyState(VK_MENU) >= 0) and (GetKeyState(VK_SHIFT) >= 0) then
    begin
      mnuConsultaStocksClick(Self);
      Handled := True;
    end;
  end;
  if not Handled and (Application.ModalLevel = 0) and
     Assigned(FormManager) and ((Msg.lParam and $40000000) = 0) and
     ((Msg.message = WM_KEYDOWN) or (Msg.message = WM_SYSKEYDOWN)) then
  begin
    if Screen.ActiveForm is TfrmMtoConsultoria then
      oVentana := TfrmMtoConsultoria(Screen.ActiveForm)
    else
      oVentana := FormManager.FormActivo;
    if (oVentana is TfrmMtoConsultoria) and
       ((Msg.hwnd = oVentana.Handle) or IsChild(oVentana.Handle, Msg.hwnd)) then
    begin
      oTecla := Default(TWMKey);
      oTecla.Msg := Msg.message;
      oTecla.CharCode := Word(Msg.wParam);
      oTecla.KeyData := Msg.lParam;
      Handled := TfrmMtoConsultoria(oVentana).AtenderAtajoConsultoria(oTecla);
    end;
  end;
end;

function EsFormularioFlotante(
  AFormulario, AFormularioPrincipal: TCustomForm): Boolean;
begin
  Result := Assigned(AFormulario) and
    (AFormulario <> AFormularioPrincipal) and
    (AFormulario.Parent = nil);
end;

function FormularioPestanaActiva(
  APaginas: TcxPageControl): TCustomForm;
var
  Pestana: TcxTabSheet;
  PaginaActiva: Integer;
begin
  Result := nil;
  if APaginas.PageCount > 0 then
  begin
    PaginaActiva := APaginas.ActivePageIndex;
    if PaginaActiva >= 0 then
    begin
      Pestana := APaginas.Pages[PaginaActiva] as TcxTabSheet;
      if (Pestana.ControlCount > 0) and
         (Pestana.Controls[0] is TCustomForm) then
        Result := Pestana.Controls[0] as TCustomForm;
    end;
  end;
end;

function TfrmMtoPrincipal.DespacharBorradoContextual(
  ATecla: Word; AShift: TShiftState): Boolean;
var
  Receptor: TCustomForm;
begin
  Result := False;
  if (ATecla = VK_DELETE) and (ssCtrl in AShift) and
    not (ssAlt in AShift) and (Application.ModalLevel = 0) then
  begin
    if not Active and EsFormularioFlotante(Screen.ActiveForm, Self) then
      Receptor := Screen.ActiveForm
    else
      Receptor := FormularioPestanaActiva(pcPrincipal);
    Result := ConsumirBorradoContextual(Receptor);
  end;
end;

// KeyPreview del principal: la VCL entrega el OnKeyPress de los controles
// de una pestana embebida a la ventana superior (este formulario), no al
// formulario de la pestana. Se le reenvia para que su OnKeyPress (p. ej. el
// lector de codigo de barras) vea la tecla antes que el control con foco.
// Solo cuando el foco esta dentro de esa pestana: el resto de teclas del
// principal (menu, barra) no son suyas.
procedure TfrmMtoPrincipal.PrincipalKeyPress(Sender: TObject;
  var Key: Char);
var
  FormularioPestana: TCustomForm;
  ControlActivo: TWinControl;
begin
  FormularioPestana := FormularioPestanaActiva(pcPrincipal);
  ControlActivo := Screen.ActiveControl;
  if (FormularioPestana is TfrmBase) and Assigned(ControlActivo) and
     FormularioPestana.ContainsControl(ControlActivo) then
    TfrmBase(FormularioPestana).PrevisualizarTeclaEmbebida(Key);
end;

function EjecutarAtajoApertura(AMenu: TMainMenu;
  AAtajo: TShortCut): Boolean;
var
  Elemento: TMenuItem;
  Ancestro: TMenuItem;
  Disponible: Boolean;
begin
  Result := False;
  // Ctrl+Mayús del menú es una apertura global, también sin Alt:
  // «Ir a documento» de Pedidos/Sesiones no debe consumir Ctrl+Mayús+A.
  // Se conserva el tratamiento de Ctrl+Alt+Mayús frente a AltGr.
  if (AAtajo and (scCtrl or scShift)) = (scCtrl or scShift) then
  begin
    Elemento := AMenu.FindItem(AAtajo, fkShortCut);
    if Assigned(Elemento) then
    begin
      Result := True;
      Disponible := True;
      Ancestro := Elemento;
      while Assigned(Ancestro) do
      begin
        Disponible := Disponible and Ancestro.Visible and Ancestro.Enabled;
        Ancestro := Ancestro.Parent;
      end;
      if Disponible then
        Elemento.Click;
    end;
  end;
end;

// F9 sola (sin Ctrl/Alt/Mayus ni autorrepeticion) -> abrir el cajon
// portamonedas, mismo criterio que AppMessage. Via redundante: cubre el
// foco en el principal y sus pestañas embebidas aunque Application.OnMessage
// quede desenganchado; si AppMessage ya trato la tecla, el mensaje no se
// despacha y este punto no llega a ejecutarse (no hay doble apertura).
function TfrmMtoPrincipal.F9AsignadoAlCobro: Boolean;
var
  Cobro: IAtajoCajonCobro;
begin
  Result := Supports(Screen.ActiveForm, IAtajoCajonCobro, Cobro) and
    Cobro.UsaF9EnCobro;
end;

function TfrmMtoPrincipal.TeclaCajonDisponible(
  const AMessage: TWMKey): Boolean;
begin
  Result := not F9AsignadoAlCobro and
    (HiWord(AMessage.KeyData) and KF_REPEAT = 0) and
    (ImpresoraCajaAsignada(ParametrosCaja) or MenuCajaAbierto) and
    (GetKeyState(VK_CONTROL) >= 0) and (GetKeyState(VK_MENU) >= 0) and
    (GetKeyState(VK_SHIFT) >= 0);
end;

// Alt+F4 cierra solo la pantalla si es una pestaña separada.
procedure TfrmMtoPrincipal.CerrarConAltF4(AFormularioActivo: TCustomForm;
  AEsFlotante: Boolean);
begin
  if AEsFlotante and Assigned(FormManager) and
     (FormManager.FormActivo = AFormularioActivo) then
    AFormularioActivo.Close
  else
    CerrarConOrigen(ocAltF4);
end;

// Ctrl+F4 -> cerrar pestaña activa o ventana flotante
procedure TfrmMtoPrincipal.CerrarConCtrlF4(AFormularioActivo: TCustomForm;
  AEsFlotante: Boolean);
begin
  if AEsFlotante then
    AFormularioActivo.Close
  else if pcPrincipal.PageCount > 0 then
    FormManager.CloseActiveForm;
end;

// ESC -> cerrar pestaña activa (o la ventana independiente en SDI) o salir
function TfrmMtoPrincipal.AtenderEscape(var Message: TWMKey;
  AFormularioActivo: TCustomForm; AEsFlotante: Boolean): Boolean;
var
  FormularioPestana: TCustomForm;
begin
  // Primero cancela la lista; no debe cerrar su pestana anfitriona.
  if EsDesplegableAbierto(Screen.ActiveControl) then
    Result := False
  else if Application.ModalLevel > 0 then
    Result := inherited IsShortCut(Message)
  else if AEsFlotante then
  begin
    if Assigned(FormManager) and FormManager.ModoSDI and
       Assigned(FormManager.MantenimientoDeForm(
         TForm(AFormularioActivo))) then
    begin
      if not ((AFormularioActivo is TfrmBase) and
              TfrmBase(AFormularioActivo).CancelarEdicionConEscape) then
        FormManager.CloseActiveForm;
      Result := True;
    end
    else
      Result := inherited IsShortCut(Message);
  end
  else if pcPrincipal.PageCount = 0 then
  begin
    PublicarCierreConOrigen(ocEscape);
    Result := True;
  end
  else
  begin
    // FZ-ISSUE-430: con una linea a medias, Esc la descarta y la ficha
    // sigue delante. Volver a la lista sacaba el foco de la rejilla,
    // que aceptaba lo tecleado e intentaba grabar la linea.
    FormularioPestana := FormularioPestanaActiva(pcPrincipal);
    if not ((FormularioPestana is TfrmBase) and
            TfrmBase(FormularioPestana).CancelarEdicionConEscape) then
      FormManager.CloseActiveForm;
    Result := True;
  end;
end;

function TfrmMtoPrincipal.AvisarAtajoDenegado(AAtajo: TShortCut): Boolean;
var
  oItem: TMenuItem;
  sTitulo: string;
begin
  sTitulo := '';
  if (AAtajo <> 0) and Assigned(FMenusOcultosPorPermisos) then
    for oItem in FMenusOcultosPorPermisos.Keys do
      if (oItem.ShortCut = AAtajo) and (oItem.Count = 0) then
        sTitulo := StringReplace(oItem.Caption, '&', '', [rfReplaceAll]);
  Result := sTitulo <> '';
  if Result then
    ShowMessage_fza(Format(SErrorPermisoAbrirPantalla, [sTitulo]));
end;

// Atajos de apertura del menu principal, que mandan sin modales.
function TfrmMtoPrincipal.AtenderAtajoMenuPrincipal(
  var Message: TWMKey): Boolean;
var
  Atajo: TShortCut;
begin
  Result := False;
  Atajo := ShortCutFromMessage(Message);
  if Application.ModalLevel = 0 then
  begin
    if (Atajo and (scCtrl or scShift)) = (scCtrl or scShift) then
      Result := AvisarAtajoDenegado(Atajo);
    if not Result then
      Result := EjecutarAtajoApertura(jvMnMenuPrin, Atajo);
  end;
  // FZ-ISSUE-476: Formas de pago conserva su atajo sin Alt.
  if not Result and (Application.ModalLevel = 0) and
     (Atajo = Formasdepago2.ShortCut) then
    Result := jvMnMenuPrin.IsShortCut(Message);
end;

function TfrmMtoPrincipal.IsShortCut(var Message: TWMKey): Boolean;
var
  FormularioActivo: TCustomForm;
  FormularioPestana: TCustomForm;
  bEsFlotante: Boolean;
begin
  if FSesionBloqueada then
    Exit(False);
  Result := DespacharBorradoContextual(Message.CharCode,
    KeyDataToShiftState(Message.KeyData));
  FormularioActivo := Screen.ActiveForm;
  // Pestaña separada o ventana independiente (modo SDI).
  bEsFlotante := EsFormularioFlotante(FormularioActivo, Self);
  if not Result then
  begin
    if (Message.CharCode = VK_F9) and TeclaCajonDisponible(Message) then
    begin
      AbrirCajonDesdePresentacion;
      Result := True;
    end
    else if (Message.CharCode = VK_F4) and
            (HiWord(Message.KeyData) and KF_ALTDOWN <> 0) then
    begin
      CerrarConAltF4(FormularioActivo, bEsFlotante);
      Result := True;
    end
    else if (Message.CharCode = VK_F4) and
            (GetKeyState(VK_CONTROL) < 0) and
            (HiWord(Message.KeyData) and KF_ALTDOWN = 0) then
    begin
      CerrarConCtrlF4(FormularioActivo, bEsFlotante);
      Result := True;
    end
    else if Message.CharCode = VK_ESCAPE then
      Result := AtenderEscape(Message, FormularioActivo, bEsFlotante)
    else
    begin
      Result := AtenderAtajoMenuPrincipal(Message);
      if not Result and bEsFlotante then
      begin
        // Incluye OnShortCut y las sobrecargas del formulario activo.
        Result := FormularioActivo.IsShortCut(Message);
        // Las acciones locales tienen prioridad (p. ej. ir al artículo).
        // Si no consumen la tecla, se consultan los atajos de apertura.
        if not Result and (Application.ModalLevel = 0) then
          Result := AvisarAtajoDenegado(ShortCutFromMessage(Message)) or
            jvMnMenuPrin.IsShortCut(Message);
      end
      else if not Result then
      begin
        // La VCL no consulta por si sola los atajos de la pestana.
        FormularioPestana := FormularioPestanaActiva(pcPrincipal);
        if Assigned(FormularioPestana) then
          Result := FormularioPestana.IsShortCut(Message);
        if not Result and (Application.ModalLevel = 0) then
          Result := AvisarAtajoDenegado(ShortCutFromMessage(Message)) or
            jvMnMenuPrin.IsShortCut(Message);
        if not Result then
          Result := inherited IsShortCut(Message);
      end;
    end;
  end;
end;

procedure TfrmMtoPrincipal.mnuEjecutarScriptClick(Sender: TObject);
var
  oPreparacion: TPreparacionRestauracionCopiasVcl;
begin
  ActualizarPermisosAplicacion(Permisos);
  if Assigned(FCoordinadorOperaciones) and
     FCoordinadorOperaciones.EnCurso then
  begin
    ShowMessage_fza(SErrorOperacionRestauracionEnCurso);
  end
  else if ContextoSesion.Identidad.EsAdministrador and
     TCoordinadorRestauracionCopiasVcl.Ejecutar(
       CrearContextoRestauracionCopiasVcl(Self),
       oPreparacion) then
  begin
    FRutaRestauracionPendiente :=
      oPreparacion.RutaRestauracion;
    try
      if oPreparacion.RutaCopiaPrevia <> '' then
      begin
        IniciarCopiaSeguridad(oPreparacion.RutaCopiaPrevia);
      end
      else
        PrepararReinicioRestauracion;
    except
      FRutaRestauracionPendiente := '';
      FReiniciando := False;
      FRelanzarLoginPendiente := False;
      raise;
    end;
  end;
end;

procedure TfrmMtoPrincipal.tmr1Timer(Sender: TObject);
var
  ADateStr          : string;
  ATimeStr          : string;
  bConectado        : Boolean;
  sTexto            : string;
  oPanelFecha       : TStatusPanel;
  IdentidadVigente  : TIdentidadSesion;
begin
  if Assigned(Permisos) and not ContextoSesion.CerrandoAplicacion then
  begin
    ActualizarPermisosAplicacion(Permisos);
    IdentidadVigente := ContextoSesion.Identidad;
    if Assigned(FAsistente) and (FAmbitoIA <> '') and
      (FAmbitoIA <> AmbitoAsistente) then
    begin
      if EsPuestoIA then
        Application.Terminate
      else
        FreeAndNil(FAsistente);
      RegistroLog.RegistrarAviso('Cambio de sesión. Puesto IA detenido.');
    end;
    if Permisos.Disponible and
      ((IdentidadVigente.Grupo <> FIdentidadBarra.Grupo) or
       (IdentidadVigente.GrupoRaiz <> FIdentidadBarra.GrupoRaiz)) then
    begin
      ActualizarEstadoSesion(IdentidadVigente, ContextoSesion.Ubicacion);
      mnuEjecutarScript.Visible := IdentidadVigente.EsAdministrador;
      mnuEjecutarScript.Enabled := IdentidadVigente.EsAdministrador;
      ActualizarVisibilidadActualizaciones;
    end;
    if Permisos.Disponible then
      AplicarPermisosMenu;
  end;
  bConectado := False;
  ADateStr := DateToStr(Now);
  ATimeStr := FormatDateTime('hh:mm', Now);
  if Assigned(FComposicion) and Assigned(FComposicion.DmConn) then
    bConectado := FComposicion.DmConn.conUni.Connected;
  if bConectado then
    sTexto := ADateStr + ' ' + ATimeStr + '  ' + SEstadoBBDDConectado
  else
  begin
    sTexto := ADateStr + ' ' + ATimeStr + '  ' + SEstadoBBDDSinConexion;
    RegistroLog.RegistrarError('Se ha perdido la conexión con la BBDD');
  end;
  oPanelFecha := JvStatusBar1.Panels[JvStatusBar1.Panels.Count - 1];
  if oPanelFecha.Text <> sTexto then
  begin
    oPanelFecha.Text := sTexto;
    AjustarBarraEstado;
  end;
end;

procedure TfrmMtoPrincipal.WMFreeControl(var Msg: TMessage);
var
  TabACerrar: TcxTabSheet;
begin
  TabACerrar := TcxTabSheet(Msg.LParam);
  if FormManager <> nil then
  begin
    FormManager.CloseFormByCaption(TabACerrar.Caption);
  end
  else
  begin
    FreeAndNil(TabACerrar);
  end;
end;

procedure TfrmMtoPrincipal.mnuLisVentasClick(Sender: TObject);
begin
  inherited;
  MostrarListadoVentas(Self);
end;

procedure TfrmMtoPrincipal.mnuListadoDocsProveedorClick(Sender: TObject);
begin
  inherited;
  MostrarListadoDocumentosProveedor(Self);
end;

procedure TfrmMtoPrincipal.mnuListadoEfectosCobroClick(Sender: TObject);
begin
  if EfectosVenta1.Visible and EfectosVenta1.Enabled then
    MostrarListadoEfectosCobro(Self);
end;

procedure TfrmMtoPrincipal.mnuListadoEfectosPagoClick(Sender: TObject);
begin
  inherited;
  MostrarListadoEfectosPago(Self);
end;

procedure TfrmMtoPrincipal.mnuListadoLibrosIvaClick(Sender: TObject);
begin
  inherited;
  if PuedeAbrirMenu(mnuListadoLibrosIva) then
    MostrarListadoLibrosIva(Self);
end;

procedure TfrmMtoPrincipal.mnuLibroFacturasExpedidasClick(Sender: TObject);
begin
  inherited;
  if PuedeAbrirMenu(mnuLibroFacturasExpedidas) then
    MostrarListadoLibrosIva(Self, True);
end;

procedure TfrmMtoPrincipal.mnuMenuCajaClick(Sender: TObject);
begin
  inherited;
  if mnuMenuCaja.Visible then
  begin
    FInyeccionCaja.MostrarMenu(Permisos, FUbicacionMenuCaja,
      ActualizarUbicacionBarraEstado);
    Self.WindowState := wsMinimized;
  end;
end;

procedure TfrmMtoPrincipal.AbrirUrlAyuda(const ATitulo, AUrl: string);
begin
  MostrarAyudaWeb(Self, StripHotkey(ATitulo), AUrl);
end;

procedure TfrmMtoPrincipal.mnuVerAsistenteAIClick(Sender: TObject);
var
  Actividad, Tutorial: Boolean;
begin
  inherited;
  Actividad := Sender = mnuVerActividadIA;
  Tutorial := Sender = mnuTutorialIA;
  if (Sender is TMenuItem) and not (EsPuestoIA or FSesionBloqueada or
    FCierreEnCurso or Application.Terminated) and
    PuedeAbrirMenu(TMenuItem(Sender)) then
  begin
    if not ModoIAActivo(PerfilAsistente) then
      ShowMessage_fza('Activa el modo IA en Otros > ' +
        'Parámetros del entorno > Asistente IA.')
    else if not Assigned(FAsistente) or
      not FAsistente.Mostrar(Actividad, Tutorial) then
    begin
      if not FileExists(ExtractFilePath(ParamStr(0)) + 'ViraCashIA.exe') then
        ShowMessage_fza('Falta ViraCashIA.exe en la carpeta de ViraCash.')
      else
      begin
        IniciarAsistente('', '', True);
        if Assigned(FAsistente) and
          not FAsistente.Mostrar(Actividad, Tutorial) then
          ShowMessage_fza('No se pudo abrir la ventana del asistente.');
      end;
    end;
  end;
end;

procedure TfrmMtoPrincipal.mnuAcercadeClick(Sender: TObject);
begin
  inherited;
  MostrarAcercaDe(Self, RegistroLog);
end;

// Los servicios off line programan tareas de Windows para toda la
// instalacion: solo el administrador los toca.
procedure TfrmMtoPrincipal.mnuServiciosOffLineClick(Sender: TObject);
var
  Entorno: TEntornoServiciosOffLine;
begin
  inherited;
  Entorno := Default(TEntornoServiciosOffLine);
  Entorno.RutaEjecutable := ExpandFileName(ParamStr(0));
  Entorno.PerfilIni := PerfilIniServiciosOffLine(
    FRutaIniSesion,
    GetUserFolder);
  Entorno.Usuario := UsuarioWindowsActual;
  Entorno.CuentaNoAdministradora := SesionSinAdministrador;
  Entorno.CarpetaCopiasPredeterminada := ParametrosApp.GetPath(
    'appDirCopiasSeguridad');
  TfrmModalServiciosOffLine.Ejecutar(
    Self,
    TProgramadorServiciosOffLineWindows.Create,
    Entorno);
end;

procedure TfrmMtoPrincipal.ActualizarVisibilidadActualizaciones;
var
  bAdministrador: Boolean;
begin
  bAdministrador := ContextoSesion.Identidad.EsAdministrador;
  mnuComprobarActualizaciones.Visible := bAdministrador;
  mnuComprobarActualizaciones.Enabled := bAdministrador;
  mnuRevertirActualizacion.Visible := bAdministrador;
  mnuServiciosOffLine.Visible := bAdministrador;
  mnuServiciosOffLine.Enabled := bAdministrador;
  mnuRevertirActualizacion.Enabled := bAdministrador and
    Assigned(ConexionPrincipal) and
    LeerEstadoActualizacion.SePuedeRevertirEn(ConexionPrincipal.Server,
      ConexionPrincipal.Port, ConexionPrincipal.Database);
end;

procedure TfrmMtoPrincipal.RestaurarCopiaPreviaActualizacion(
  const ARutaCopia: string);
begin
  // La restauracion reutiliza el flujo de Recuperar Copia de Seguridad,
  // que reinicia la aplicacion sin conexiones abiertas.
  MessageDlg_fza(
    Format(SAvisoElegirCopiaPreviaActualizacion, [ARutaCopia]),
    mtInformation,
    [mbOk],
    0);
  mnuEjecutarScriptClick(Self);
end;

procedure TfrmMtoPrincipal.EjecutarPantallaActualizacion(
  AModo: TModoPantallaActualizacion);
var
  Resultado: TResultadoActualizacion;
begin
  TfrmModalActualizacion.Ejecutar(
    Self,
    Self,
    ParametrosApp,
    GetParametrosAppEdicion,
    ConexionPrincipal,
    oVersion,
    AModo,
    Resultado);
  if Trim(Resultado.Mensaje) <> '' then
  begin
    if Resultado.Ok then
      MessageDlg_fza(Resultado.Mensaje, mtInformation, [mbOk], 0)
    else
      MessageDlg_fza(Resultado.Mensaje, mtError, [mbOk], 0);
  end;
  ActualizarVisibilidadActualizaciones;
  if Resultado.SolicitaRestaurarCopia then
    RestaurarCopiaPreviaActualizacion(Resultado.RutaCopiaPrevia)
  else if Resultado.RequiereSalir then
  begin
    ShowMessage_fza(SAvisoSalirTrasActualizacion);
    CerrarConOrigen(ocActualizacion);
  end;
end;

procedure TfrmMtoPrincipal.ComprobarIntegridadEjecutables;
var
  sMensaje: string;
begin
  // La primera vez que arranca la version instalada se contrasta la
  // huella SHA-256 de cada ejecutable con la que publico el servicio.
  if not ComprobarIntegridadActualizacion(oVersion, sMensaje) then
  begin
    RegistroLog.RegistrarError(sMensaje);
    MessageDlg_fza(sMensaje, mtError, [mbOk], 0);
  end;
end;

procedure TfrmMtoPrincipal.RevisarScriptsPendientesActualizacion;
var
  Estado: TEstadoActualizacion;
  sError: string;
begin
  if ContextoSesion.Identidad.EsAdministrador then
  begin
    Estado := LeerEstadoActualizacion;
    if not RevalidarScriptsPendientesActualizacion(ConexionPrincipal,
      Estado, sError) then
      RegistroLog.RegistrarAviso(sError);
    // El estado de la publicación puede corresponder a otro modelo.
    // La integridad del arranque ya se contrastó con el ejecutable.
    if Estado.Existe and Estado.HayScriptsPendientes and
      Estado.CorrespondeABase(ConexionPrincipal.Server,
        ConexionPrincipal.Port, ConexionPrincipal.Database) then
      RegistroLog.RegistrarInformacion(Format(
        'Actualización %s con %d scripts pendientes de revisión.',
        [Estado.VersionDestino, Length(Estado.Pendientes)]));
  end;
end;

procedure TfrmMtoPrincipal.mnuComprobarActualizacionesClick(
  Sender: TObject);
begin
  inherited;
  if mnuComprobarActualizaciones.Visible then
    EjecutarPantallaActualizacion(mpaComprobar);
end;

procedure TfrmMtoPrincipal.mnuComprobarIntegridadClick(Sender: TObject);
begin
  inherited;
  ComprobarIntegridadEsquemaVcl(Self, ConexionPrincipal, RegistroLog);
end;

procedure TfrmMtoPrincipal.mnuAbrirCarpetaLogClick(Sender: TObject);
var
  sCarpeta: string;
  sMensaje: string;
  iResultado: HINST;
begin
  sCarpeta := GetLogFolder;
  iResultado := ShellExecute(Handle, 'explore', PChar(sCarpeta),
    nil, nil, SW_SHOWNORMAL);
  if NativeInt(iResultado) <= 32 then
  begin
    sMensaje := Format(SErrorAbrirCarpetaLog,
      [sCarpeta, NativeInt(iResultado)]);
    RegistroLog.RegistrarError(sMensaje);
    ShowMessage_fza(sMensaje);
  end;
end;

procedure TfrmMtoPrincipal.mnuRevertirActualizacionClick(
  Sender: TObject);
begin
  inherited;
  if mnuRevertirActualizacion.Visible and
     mnuRevertirActualizacion.Enabled then
    EjecutarPantallaActualizacion(mpaRevertir);
end;

function TfrmMtoPrincipal.CrearCopiaPreviaActualizacion(
  out ARutaCopia: string): Boolean;
begin
  Result := SolicitarDestinoCopia(ARutaCopia);
  if Result then
    Result := CrearCopiaConEspera(ARutaCopia);
  if not Result then
    ARutaCopia := '';
end;

procedure TfrmMtoPrincipal.mnuConsultaStocksClick(Sender: TObject);
begin
  if mnuConsultaStocks.Enabled then
    MostrarConsultaStockPrincipal(Self, pcPrincipal);
end;

procedure TfrmMtoPrincipal.mnuArticulosSimilaresClick(Sender: TObject);
var
  LForm: TForm;
begin
  if mnuArticulosSimilares.Enabled then
  begin
    LForm := Screen.ActiveForm;
    if not EsPantallaBusquedaDatos(LForm) then
    begin
      FInyeccionConfiguracion.EjecutarBusquedaDatos(Self, LForm);
    end;
  end;
end;

procedure TfrmMtoPrincipal.mnuManualWebClick(Sender: TObject);
begin
  inherited;
  AbrirUrlAyuda(mnuManualWeb.Caption, URL_MANUAL_WEB);
end;

procedure TfrmMtoPrincipal.mnuProcesosAuxiliaresBBDDClick(
  Sender: TObject);
begin
  inherited;
  if mnuProcesosAuxiliaresBBDD.Visible and
     PuedeAbrirMenu(mnuProcesosAuxiliaresBBDD) then
    MostrarProcesosAuxiliares(Self, Self,
      procedure(AFormulario: TForm)
      begin
        ComprobarIntegridadEsquemaVcl(AFormulario, ConexionPrincipal,
          RegistroLog);
      end);
end;

procedure TfrmMtoPrincipal.mnuCambioArticuloColorClick(Sender: TObject);
begin
  inherited;
  if pcPrincipal.PageCount > 0 then
  begin
    MessageDlg_fza(
      SErrorCerrarPantallasCambioArticuloColor,
      mtWarning,
      [mbOK],
      0);
  end
  else if mnuCambioArticuloColor.Visible and
     Assigned(FComposicion) and
     Assigned(FComposicion.DmConn) then
  begin
    MostrarCambioArticuloColor(
      Self,
      FComposicion.DmConn.conUni,
      FComposicion.ContextoSesion.Identidad.Usuario);
  end;
end;

procedure TfrmMtoPrincipal.mnuCambioCodigoClienteClick(Sender: TObject);
begin
  if mnuCambioCodigoCliente.Visible and mnuCambioCodigoCliente.Enabled and
     Assigned(FComposicion) and Assigned(FComposicion.DmConn) then
    MostrarCambioCodigoCliente(Self, FComposicion.DmConn.conUni,
      FComposicion.ContextoSesion.Identidad.Usuario, pcPrincipal.PageCount);
end;

procedure TfrmMtoPrincipal.mnuAjusteDepositosClick(Sender: TObject);
var
  Contexto: IContextoSesionAplicacion;
begin
  if Assigned(FComposicion) and Assigned(FComposicion.DmConn) and
     PuedeAbrirMenu(mnuAjusteDepositos) then
  begin
    Contexto := FComposicion.ContextoSesion;
    TfrmModalAjusteDepositos.Ejecutar(Self, FComposicion.DmConn.conUni,
      Contexto.Ubicacion.Empresa, AlmacenRestringido(Contexto, ParametrosApp),
      Contexto.Identidad.Usuario);
  end;
end;

procedure TfrmMtoPrincipal.MenuGenericoClick(Sender: TObject);
var
  oItem: TMenuItem;
  sCall: string;
begin
  if (Sender is TMenuItem) then
  begin
    oItem := TMenuItem(Sender);
    // Mismo guardado que los handlers viejos: solo abre si el item
    // esta visible (permisos de menu ya aplicados).
    if oItem.Visible then
    begin
      sCall := FComposicion.RegistroPantallas.CallRegistrado(oItem);
      if sCall <> '' then
        ShowMto(Self, sCall)
      else
      begin
        // Sin fila en fza_winforms (script de la pantalla sin aplicar):
        // antes no pasaba nada; ahora queda en el LOG y se avisa.
        RegistroLog.RegistrarAviso(Format(
          'Menú %s («%s») sin pantalla registrada en fza_winforms',
          [oItem.Name, StripHotkey(oItem.Caption)]));
        ShowMessage_fza(Format(SAvisoMenuSinPantallaRegistrada,
          [StripHotkey(oItem.Caption)]));
      end;
    end;
  end;
end;

procedure TfrmMtoPrincipal.mnuCajaParamClick(Sender: TObject);
begin
  inherited;
  if mnuMenuCaja.Visible then
  begin
    FInyeccionCaja.MostrarParametros;
    AplicarInterruptorTransito;
    AplicarVisibilidadCarnetCliente;
  end;
end;

procedure TfrmMtoPrincipal.mnuInformesPersonalizadosTicketsClick(
  Sender: TObject);
begin
  if mnuInformesPersonalizadosTickets.Visible and mnuMenuCaja.Visible and
     PuedeAbrirMenu(mnuInformesPersonalizadosTickets) then
    FInyeccionCaja.MostrarInformesTickets;
end;

procedure TfrmMtoPrincipal.mnuListadoOperacionesVentaClick(
  Sender: TObject);
begin
  inherited;
  if mnuListadoOperacionesVenta.Visible then
    FInyeccionCaja.MostrarInformeOperacionesVenta;
end;

procedure TfrmMtoPrincipal.mnuCajaSolicitudesTraspasoHistClick(
  Sender: TObject);
begin
  inherited;
  if mnuCajaSolicitudesTraspasoHist.Visible then
    FInyeccionCaja.MostrarHistoricoSolicitudesTraspaso(
      mnuCajaSolicitudesTraspasoHist.Caption,
      mnuCajaSolicitudesTraspasoHist.ImageIndex);
end;

procedure TfrmMtoPrincipal.CargarEfectosVenta1Click(Sender: TObject);
begin
  inherited;
  if CargarEfectosVenta1.Visible then
    CargarEfectosRemesaPrincipal(
      nil,
      FInyeccionConfiguracion.CrearRepositorioCargaEfectos(
        'frmModalCargarEfectosVenta'),
      True,
      procedure
      begin
        ShowMto(Self, 'RemesasVenta');
      end);
end;

procedure TfrmMtoPrincipal.Sesiones1Click(Sender: TObject);
begin
  inherited;
  if mnuCrearArtculosyunpedidoounalbarn.Visible then
    ShowMto(Self, 'ComprasSesiones');
end;

procedure TfrmMtoPrincipal.FacturarAlbaranes1Click(Sender: TObject);
var
  Serie, Numero: string;
  Reagp: Boolean;
begin
  inherited;
  if FacturarAlbaranes1.Visible and
     FacturarAlbaranesCompra(Serie, Numero, Reagp) then
  begin
    if Reagp then
      ShowMto(Self, 'ComprasDirectasTerceros', Serie + ',' + Numero)
    else
      ShowMto(Self, 'FacturasCompra', Serie + ',' + Numero);
  end;
end;

procedure TfrmMtoPrincipal.mnuFacturacionSimplificadosClick(Sender: TObject);
var
  sSerie, sNumero: string;
begin
  if PuedeAbrirMenu(mnuFacturacionSimplificados) and
     FacturarSimplificadosPeriodo(Self, sSerie, sNumero) then
    ShowMto(Self, 'Facturas', sNumero + ',' + sSerie);
end;

procedure TfrmMtoPrincipal.mnuFacturacionEmpresasMayorClick(
  Sender: TObject);
begin
  // La misma pantalla que en el menú TPV (FZ-ISSUE-2135).
  MenuGenericoClick(mnuFacturasProforma);
end;

procedure TfrmMtoPrincipal.CargarEfectos1Click(Sender: TObject);
begin
  inherited;
  if CargarEfectos1.Visible then
    CargarEfectosRemesaPrincipal(
      nil,
      FInyeccionConfiguracion.CrearRepositorioCargaEfectos(
        'frmModalCargarEfectosCompra'),
      False,
      procedure
      begin
        ShowMto(Self, 'RemesasCompra');
      end);
end;

procedure TfrmMtoPrincipal.Formasdepago2Click(Sender: TObject);
begin
  inherited;
  if Formasdepago2.Visible then
    ShowMto(Self, 'FormasdePago');
end;

procedure TfrmMtoPrincipal.mnuCerrarSesionClick(Sender: TObject);
begin
  // FZ-ISSUE-2249: el programa vuelve a la pantalla de entrada. Se
  // diferencia de «Invocar login» en que siempre pide la contraseña.
  FReiniciando := True;
  FRelanzarLoginPendiente := True;
  CerrarConOrigen(ocCerrarSesion);
end;

procedure TfrmMtoPrincipal.mnuBloquearSesionClick(Sender: TObject);
var
  Dialogo: TfrmModalBloqueoSesion;
  ClaveIA: string;
  I: Integer;
begin
  if FSesionBloqueada or FCierreEnCurso then
    Exit;
  // La ventana de bloqueo oculta tanto las fichas separadas como
  // la principal. Conservar su edición antes de que se pierda el foco.
  for I := 0 to Screen.FormCount - 1 do
    if Screen.Forms[I] is TfrmMtoGen then
      try
        TfrmMtoGen(Screen.Forms[I]).ConservarEdicionParaBloqueo;
      except
        // Un campo incompleto nunca debe impedir bloquear la sesión.
        on E: Exception do
          RegistroLog.RegistrarAviso('Bloquear sesión. Editor pendiente ' +
            E.ClassName);
      end;
  Dialogo := TfrmModalBloqueoSesion.Create(Self);
  try
    Dialogo.Preparar(IdentidadSesion.Usuario,
      ChangeFileExt(ExtractFileName(FRutaIniSesion), ''),
      function(Clave: string): TResultadoAutenticacionLogon
      var
        Repositorio: IRepositorioLogon;
        Conexion: TUniConnection;
      begin
        CrearRepositorioLogonUniDAC(FFabricaConexiones, Repositorio, Conexion);
        FFabricaConexiones.Conectar(Conexion);
        Result := CrearAplicacionLogon(Repositorio).Autenticar(
          IdentidadSesion.Usuario, Clave);
        if Result.Estado = ealAutenticado then
          ClaveIA := Clave;
      end);
    ExigirClaveAlEntrar(FRutaIniSesion, True);
    FreeAndNil(FAsistente);
    FSesionBloqueada := True;
    try
      repeat
        case Dialogo.ShowModal of
          mrOk:
          begin
            ExigirClaveAlEntrar(FRutaIniSesion, False);
            IniciarAsistente(ClaveIA, '');
            ClaveIA := '';
            Break;
          end;
          mrClose:
          begin
            // Si el cierre se cancela, las ventanas siguen ocultas.
            FSalidaDesdeBloqueo := True;
            try
              CerrarConOrigen(ocSalidaDesdeBloqueo);
            finally
              FSalidaDesdeBloqueo := False;
            end;
          end;
        end;
      until FCierreEnCurso or Application.Terminated;
    finally
      FSesionBloqueada := False;
    end;
  finally
    Dialogo.Free;
  end;
end;

procedure TfrmMtoPrincipal.PrepararLoginPorCambioNif(AMantenimiento: TObject);
begin
  if FCierreEnCurso then
    raise EValidacionBBDD.Create(SAvisoGuardarNifFueraDelCierre);
  if Assigned(FCoordinadorOperaciones) and FCoordinadorOperaciones.EnCurso then
    raise EValidacionBBDD.Create(SErrorCambiarNifTransaccionActiva);
  if HayOperacionesCajaPendientes then
    raise EValidacionBBDD.Create(SAvisoVentasPendientesAlCambiarUsuario);
  if Assigned(FormManager) and not FormManager.PrepararCierre(
    function(AFormulario: TForm): Boolean
    begin
      Result := (AFormulario = AMantenimiento) or AFormulario.CloseQuery;
    end) then
    Abort;
  if Assigned(FComposicion) and not FComposicion.PrepararCierrePrestaShop(
    function: TDecisionCierrePrestaShop
    begin
      Result := ConsultarDecisionCierrePrestaShop;
    end) then
    Abort;
end;

procedure TfrmMtoPrincipal.SolicitarLoginPorCambioNif;
begin
  FReiniciando := True;
  FRelanzarLoginPendiente := True;
  PublicarCierreConOrigen(ocInvocarLogin);
end;

procedure TfrmMtoPrincipal.mnuInvocarLoginClick(Sender: TObject);
begin
  // El nuevo proceso solicita la contraseña tras aprobar el cierre.
  FReiniciando := True;
  FRelanzarLoginPendiente := True;
  CerrarConOrigen(ocInvocarLogin);
end;

procedure TfrmMtoPrincipal.mnuParmetrosdeEntornoClick(Sender: TObject);
begin
  inherited;
  FInyeccionConfiguracion.MostrarParametrosAplicacion(ConfigurarIA);
  AplicarInterruptorRecogidas;
end;

//procedure TfrmMtoPrincipal.mnuPropiedadesValoresClick(Sender: TObject);
//begin
//  if (mnuPropiedadesValores.Visible) then
//    ShowMto(Self, 'PropiedadesValores');
//end;

procedure TfrmMtoPrincipal.mnuVerifactuDeclaracionClick(Sender: TObject);
begin
  if (mnuVerifactuDeclaracion.Visible) then
    MostrarDeclaracionVerifactu(Self);
end;

procedure TfrmMtoPrincipal.mnuBalanceAlmacenHorizontalClick(Sender: TObject);
begin
  // Informe A4 horizontal (FastReport) del balance de almacén por tallas
  // con foto. El usuario filtra modo (entre fechas / acumulados), nivel de
  // detalle, fechas, almacén y familia en el propio modal.
  if mnuBalanceAlmacenHorizontal.Visible then
    MostrarBalanceAlmacenHorizontal(Self);
end;

procedure TfrmMtoPrincipal.mnuBalanceAlmacenSinTallasClick(Sender: TObject);
begin
  // Informe vertical (FastReport) del balance de almacén SIN tallas: una fila
  // por (artículo, color, banda). Incluye todos los artículos, también los no
  // tallables que el informe horizontal deja fuera. Mismos filtros, modos,
  // bandas y agrupaciones.
  if mnuBalanceAlmacenSinTallas.Visible then
    MostrarBalanceAlmacenSinTallas(Self);
end;

procedure TfrmMtoPrincipal.mnuComparativaVentasClick(Sender: TObject);
begin
  if mnuComparativaVentas.Visible then
    MostrarComparativaVentas(Self);
end;

procedure TfrmMtoPrincipal.mnuMovVentasArtClick(Sender: TObject);
begin
  // Informe A4 horizontal (FastReport) del ranking de ventas por artículos y
  // fechas: una fila por artículo (o por artículo+almacén si se agrupa por
  // almacén) con las magnitudes de compra/venta del periodo y dos márgenes.
  // Mismos filtros que el balance más la fecha "Inicio compras".
  if mnuMovVentasArt.Visible and PuedeAbrirMenu(mnuMovVentasArt) then
    MostrarMovimientosVentasArticulos(Self);
end;

// Foto flotante transversal: cuando el usuario cambia de pestana
// (=Mto activo), si la pantalla flotante ya esta abierta la
// re-vincula al nuevo Mto. Si no esta abierta no hacemos nada: el
// usuario la abre manualmente con Ctrl+F cuando quiera.
procedure TfrmMtoPrincipal.pcPrincipalChange(Sender: TObject);
var
  FormularioPestana: TCustomForm;
begin
  if Assigned(FPresentacionInicio) then
    FPresentacionInicio.ActualizarFondo;
  ActualizarFotoPaginaActivaPrincipal(pcPrincipal);
  // FZ-ISSUE-435: la pantalla que vuelve a estar delante puede releer lo
  // que se cambió en otra pestaña.
  FormularioPestana := FormularioPestanaActiva(pcPrincipal);
  if FormularioPestana is TfrmBase then
    TfrmBase(FormularioPestana).PestanaActivada;
end;

// --- IAnfitrionPantallas -------------------------------------------
function TfrmMtoPrincipal.GestorVentanas: TEmbeddedFormManager;
var
  Parametros: IParametrosAplicacion;
begin
  if FormManager = nil then
    FormManager := TEmbeddedFormManager.Create(pcPrincipal);
  Parametros := ParametrosApp;
  FormManager.MaximizarMantenimientos := not Assigned(Parametros) or
    Parametros.GetBool(PARAMETRO_MAXIMIZAR_MANTENIMIENTOS, True);
  Result := FormManager;
end;

function TfrmMtoPrincipal.RegistroPantallas: TfzaWinF;
begin
  Result := FComposicion.RegistroPantallas;
end;

function TfrmMtoPrincipal.CrearPantalla(AClase: TFormClass): TForm;
var
  Contexto: TContextoAutorizacionPantalla;
begin
  if not AClase.InheritsFrom(TfrmBase) then
  begin
    raise EInvalidCast.Create(
      SErrorPantallaNoHeredaFrmBase);
  end;
  if TieneFabricaPantalla(AClase) then
    Result := CrearPantallaInyectada(AClase, Self)
  else
  begin
    Contexto := TContextoAutorizacionPantalla.Crear(Permisos);
    Result := TClaseFrmBase(AClase).Create(Self, Contexto);
  end;
end;

function TfrmMtoPrincipal.ResolverCallPantalla(
  const AUnidadClase: string): string;
begin
  Result := FComposicion.RegistroPantallas.CallDeUnit(AUnidadClase);
end;

function TfrmMtoPrincipal.ResolverDataModulePantalla(
  const AUnidadClase: string): string;
begin
  Result := FComposicion.RegistroPantallas.GetDataModuleName(
    AUnidadClase);
end;

procedure TfrmMtoPrincipal.CancelarEdicionesPantallas;
begin
  if Assigned(FormManager) then
    CancelarGridsFormulario(FormManager.FormActivo);
end;

procedure TfrmMtoPrincipal.VincularFotoMantenimiento(
  AMantenimiento: TObject);
begin
  EngancharFotoAlMto(AMantenimiento);
end;

function TfrmMtoPrincipal.MenuAplicacion: TMainMenu;
begin
  Result := Menu;
end;

function TfrmMtoPrincipal.CrearOperacionCaja(
  AOwner: TComponent;
  const APermisos: IPermisosAplicacion): IOperacionCaja;
begin
  Result := FInyeccionCaja.CrearOperacion(AOwner, APermisos);
end;

function TfrmMtoPrincipal.CrearConsultaOperacionesCaja(
  AOwner: TComponent;
  const APermisos: IPermisosAplicacion): IConsultaOperacionesCaja;
begin
  Result := FInyeccionCaja.CrearConsulta(AOwner, APermisos);
end;

function TfrmMtoPrincipal.CrearTraspasoCaja(
  AOwner: TComponent;
  const APermisos: IPermisosAplicacion): ITraspasoCaja;
begin
  Result := FInyeccionCaja.CrearTraspaso(AOwner, APermisos);
end;

function TfrmMtoPrincipal.CrearRepositorioDistribuidorVisual:
  IRepositorioDistribuidor;
begin
  Result := FInyeccionConfiguracion.CrearRepositorioDistribuidor;
end;

// Restaurar la ventana principal y apartar el menu de caja antes de
// abrir una pantalla de gestion (antes lo hacia inLibShowMto tocando
// este form directamente).
procedure TfrmMtoPrincipal.PrepararAperturaPantalla;
var
  iForm: Integer;
begin
  if WindowState = wsMinimized then
    ShowWindow(Handle, SW_RESTORE);
  for iForm := 0 to Screen.FormCount - 1 do
  begin
    if (Screen.Forms[iForm].ClassName = 'TfrmMtoMenuCaja') and
       (Screen.Forms[iForm].WindowState <> wsMinimized) then
      Screen.Forms[iForm].WindowState := wsMinimized;
  end;
end;

procedure TfrmMtoPrincipal.EngancharFotoAlMto(AMto: TObject);
begin
  ActualizarFotoMantenimientoPrincipal(AMto);
end;

// Reenvío compatible con TApplicationEvents.OnException.
procedure TfrmMtoPrincipal.AppException(Sender: TObject; E: Exception);
begin
  FGestorExcepciones.Gestionar(Sender, E);
end;

end.
