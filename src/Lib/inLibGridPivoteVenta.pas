{******************************************************************************}
{                                                                              }
{  Modulo:       inLibGridPivoteVenta                                          }
{    Tipo:       Libreria                                                      }
{ Version:       0.2.0                                                         }
{   Fecha:       30/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripcion:                                                                }
{    Modo de grid "Tallas en horizontal" para pedidos de venta. No             }
{    consolida ni des-pivota datos: cada celda apunta a una linea real y       }
{    el pivot solo filtra/publica cantidades sobre columnas no-bound.          }
{    Tras el anexo SRP (fasciculos V1-V5), esta unidad es el coordinador       }
{    de IModoEntradaGrid: el calculo puro vive en inLibPivoteVentaCalculo,     }
{    el estado en inLibPivoteVentaModelo, el SQL en UniDataPivoteVenta y       }
{    la capa visual en inLibGridPivoteVentaPresentacion.                       }
{******************************************************************************}
unit inLibGridPivoteVenta;

interface

uses
  System.Classes, System.SysUtils, System.Generics.Collections, Data.DB, Uni,
  inLibColumnasSkuIntf, inLibPivoteVentaCalculo,
  inLibPivoteVentaComposicionIntf, inLibPivoteVentaIntf,
  inLibUnidadesMedida;
type
  // Alias de compatibilidad: la banda se declara en el calculo puro y
  // los consumidores siguen usandola desde esta unidad.
  TBandaPivoteVenta = inLibPivoteVentaCalculo.TBandaPivoteVenta;

const
  bpvPedida = inLibPivoteVentaCalculo.bpvPedida;
  bpvEntregada = inLibPivoteVentaCalculo.bpvEntregada;
  bpvPendiente = inLibPivoteVentaCalculo.bpvPendiente;

type
  TCrearLineaPivoteVentaEvent = procedure(
    const ACodigoSku: string) of object;
  TCrearTallaConDtoEvent = procedure(const ASku: string;
    APrecioFilaConDto: Double) of object;
  TPuedeResolverEntradaPivoteVentaEvent = function: Boolean of object;
  TElegirArticuloPivoteVentaEvent = function: string of object;
  TBandaPivoteVentaEvent = procedure(
    ABanda: TBandaPivoteVenta) of object;

  IPivoteVentaAlbaranar = interface
    ['{8CB98D4C-21BC-47F3-8D83-8E39E876F873}']
    function MarcarTodoAAlbaranar: Integer;
    function MarcarFilaAAlbaranar: Integer;
    function VolcarAAlbaranar(ALineas: TList<TPair<string, Currency>>;
                              out AAlmacenComun: string;
                              out AAlmacenUnico: Boolean): Integer;
    procedure LimpiarAAlbaranar;
    // Vuelve a leer las cantidades de las lineas del host (p. ej. tras
    // crear el albaran, que las pone a cero en el servidor).
    procedure RecargarYPublicar;
  end;

  // Borrado del grupo activo del pivote. Una fila del grid en modo
  // tallas horizontales representa un GRUPO articulo+color+precio con
  // varias lineas SKU reales (una por talla): el host debe invocar esto
  // desde su boton "Borrar linea" cuando el modo esta activo, porque un
  // Delete simple sobre el dataset solo elimina la linea representante
  // y el grupo "reaparece" al recargar el pivote.
  IPivoteVentaBorrarGrupo = interface
    ['{B3D1C0AA-4F5E-4C2B-9A77-0E61D8A3C512}']
    function DescartarFilaVacia: Boolean;
    // Borra TODAS las lineas reales del grupo con foco. Devuelve el
    // numero de lineas borradas (0 si no hay grupo bajo el foco).
    function BorrarGrupoActual: Integer;
  end;

  // Alta de un grupo nuevo. En tallas horizontales el grid enseña una
  // vista temporal: el host debe invocar esto desde su botón «Añadir
  // línea» en vez de hacer Append sobre las líneas reales, que deja la
  // vista solo con la fila en blanco.
  IPivoteVentaAnadirLinea = interface
    ['{4A7E19C2-6D35-4B8F-A1E0-93C5D7F2B648}']
    // Abre la fila en blanco de alta con el editor de artículo.
    procedure AnadirLineaNueva;
    procedure CancelarEdicionPendiente;
    function DescartarAltaActual: Boolean;
    function ResolverEntradaConLote(const AEntrada: string;
      const AEscribirLote: TProc): Boolean;
  end;

  // Cantidades que no se pueden grabar hasta completar la cabecera. El host
  // que asigna AlEsperarDatoCabecera las confirma aquí al grabar.
  IPivoteVentaCantidadesEnEspera = interface
    ['{7C0B5D3E-92A4-4E61-8F1D-35B86A20C9D7}']
    // Las graba; si el dato sigue sin estar, lanza el aviso.
    procedure ConfirmarCantidadesEnEspera;
    procedure DescartarCantidadesEnEspera;
    function HayCantidadesEnEspera: Boolean;
  end;

  TGridPivoteVentaConfig = record
    Conexion              : TUniConnection;
    Usuario               : string;
    SourceMaster          : TDataSource;
    // El formulario no vuelve a montar el modo al pasar de documento: la
    // rejilla se recarga sola.
    SeguirDocumento       : Boolean;
    SourceLineas          : TDataSource;
    FieldSerieMaster      : string;
    FieldNumeroMaster     : string;
    FieldLinea            : string;
    FieldArt              : string;
    FieldSku              : string;
    FieldDescripcion      : string;
    FieldTipoCantidad     : string;
    FieldCantidadPedida   : string;
    FieldCantidadEntregada: string;
    FieldCantidadAAlbaranar: string;
    LeerCantidadServicio: TFunc<TDataSet, Double>;
    GuardarCantidadServicio: TProc<TDataSet, Double>;
    FieldPrecioBase       : string;
    CampoPorcentajeDto    : string; // Opcional.
    FieldAlmacen          : string;
    FieldAlmacenMaster    : string;
    MaxColumnas           : Integer;
    OmitirAvisoTallasRecortadas: Boolean;
    // Documento con UNA sola cantidad por linea (facturas de venta):
    // cada grupo articulo+color+precio pinta UNA fila (banda pedida,
    // rotulada 'Cantidad') en vez de las tres bandas Pedido /
    // A albaranar / Pendiente de pedidos.
    BandaUnica            : Boolean;
    // Compras: conserva los costes por talla dentro del mismo color.
    AgruparSinPrecio      : Boolean;
    AgruparPorAlmacen     : Boolean;
    // Recepción por tallas. Solo los documentos que los configuren.
    CampoLote             : string;
    CampoCaducidad        : string;
    // Datos que han de coincidir para compartir fila, como el origen.
    CamposGrupo           : TArray<string>;
    // Rotulo de la banda de servicio ('A albaranar' por defecto;
    // pedidos de compra la rotulan 'A recibir').
    TextoBandaAAlbaranar  : string;
    // Campo de la COPIA VISUAL que recibe la suma de UNIDADES del
    // grupo. Solo aplica con BandaUnica: el importe de la linea
    // representante descuadraba con la suma de las celdas (el importe
    // del documento ya vive en el pie de totales).
    FieldTotalUdsGrupo    : string;
    // Importe de la linea en la COPIA VISUAL. Con bandas, la fila
    // Pedido lo conserva y las de servicio y Pendiente lo dejan vacio:
    // copiaban el total pedido aunque su cantidad fuera otra
    // (FZ-ISSUE-210).
    FieldImporteLinea     : string;
    // Decimales de las celdas segun la unidad de cada grupo (m -> 0,00).
    // Sin asignar, formato general (FZ-ISSUE-211).
    UnidadesMedida        : TUnidadesMedida;
    // Documentos de compra: el artículo tecleado tras «Añadir línea» crea
    // siempre una línea propia aunque ya esté en el documento, para poder
    // darle otra cantidad y otro precio. Sin el botón (lector, entrada
    // rápida) se sigue sumando 1 a la línea existente (FZ-ISSUE-418).
    AnadirLineaNoAcumula  : Boolean;
    // Puerto de persistencia del pivote (V2). Lo compone el formulario
    // consumidor con CrearRepositorioPivoteVenta (UniDataPivoteVenta).
    Repositorios          : TRepositoriosPivoteVenta;
    OnPuedeResolverEntrada: TPuedeResolverEntradaPivoteVentaEvent;
    OnPendienteCancelado: TPuedeResolverEntradaPivoteVentaEvent;
    OnElegirArticulo      : TElegirArticuloPivoteVentaEvent;
    OnCrearLineaSku       : TCrearLineaPivoteVentaEvent;
    OnCrearTallaConDto    : TCrearTallaConDtoEvent;
    ValidarBorradoLinea   : TDataSetNotifyEvent;
    OnBandaCambiada       : TBandaPivoteVentaEvent;
    TabAPrimeraTalla: Boolean;
    AvisoCantidadNegativa: string;
    // Opcional: una cantidad que necesita un dato de la cabecera queda en
    // la celda, con un solo aviso, y se graba con el documento.
    AlEsperarDatoCabecera: procedure of object;
    AlRechazarCantidadPedida: procedure(ARecibida: Double) of object;
    AlLimitarCantidadServicio: procedure(ASolicitada, APendiente: Double)
      of object;
  end;
function CrearModoEntradaGridPivoteVenta(
  const AConfig: TConfigColumnasSku;
  const ACfgPivote: TGridPivoteVentaConfig): IModoEntradaGrid;

implementation

uses
  inLibMensajesVcl,
  Winapi.Windows, System.StrUtils, System.Variants,
  System.UITypes,
  Vcl.Dialogs,
  inLibArticulosAtributosIntf,
  inLibArticulosValidadorIntf,
  inLibAvisoTallasHorizontalVcl,
  inLibErroresBBDD,
  inLibLogIntf,
  inLibGridPivoteVentaPresentacion, inLibGridPivoteVentaVista,
  inLibMsgArticulos, inLibMsgCompras, inLibMsgPresupuestos,
  inLibLineaSku, inLibModoTallasModelo, inLibMsgVentas,
  inLibPivoteVentaModelo, inLibVariacionesRotulos;

type
  TRegistroPivoteVenta = class
  private
    FRegistroLog: IRegistroLog;
  public
    constructor Create(const ARegistroLog: IRegistroLog);
    destructor Destroy; override;
    procedure RegistrarInfo(const AMensaje: string);
    procedure RegistrarAdvertencia(const AMensaje: string);
  end;

  // Avisa cuando la cabecera pasa a otro documento: las líneas llegan
  // releídas sin abrir ni grabar nada, y la rejilla no se enteraba.
  TSeguidorDocumentoPivote = class(TDataLink)
  private
    FAlta: Boolean;
    FClave: string;
    FLeerClave: TFunc<string>;
    FAlCambiar: TProc;
    procedure Comprobar;
  protected
    procedure DataSetChanged; override;
    procedure DataSetScrolled(Distance: Integer); override;
    procedure RecordChanged(Field: TField); override;
  public
    constructor Create(const ALeerClave: TFunc<string>;
      const AAlCambiar: TProc);
    procedure Seguir(AFuente: TDataSource);
  end;

  TEstadoGridPivoteVenta = record
    GuardandoCantidad: Boolean;
    EntradaCancelada: Boolean;
  end;

  TGridPivoteVenta = class(TInterfacedObject, IModoEntradaGrid,
                           IPivoteVentaAlbaranar,
                           IPivoteVentaBorrarGrupo,
                           IPivoteVentaAnadirLinea,
                           IPivoteVentaCantidadesEnEspera)
  private
    FConfig           : TConfigColumnasSku;
    FCfg              : TGridPivoteVentaConfig;
    FRepositorio      : IRepositorioEdicionPivoteVenta;
    FModelo           : TModeloPivoteVenta;
    FAvisoTallas      : IAvisoTallasHorizontal;
    FPresentacion     : TPresentacionPivoteVenta;
    FSeguidorDocumento: TSeguidorDocumentoPivote;
    FRegistroEventos  : TRegistroPivoteVenta;
    FOnResuelto       : TSkuResueltoEvent;
    FOnEntrarEdicion  : TNotifyEvent;
    FOnSalirEdicion   : TNotifyEvent;
    FEstado           : TEstadoGridPivoteVenta;
    // Líneas de la fila cuyo precio se ha escrito a mano, con su documento.
    FPreciosEscritos  : TList<string>;
    // Línea provisional borrada -> la que ocupa su sitio, hasta recargar.
    FLineasSustituidas: TDictionary<string, string>;
    FAltaSinUnidades: string;
    FAltaConLote: string;
    FValidarLote: Boolean;
    function HayAltaConLote: Boolean;
    procedure DescartarAltaConLote;
    procedure ConfirmarAltaConLote;
    function ClaveDocumento: string;
    function ClavePrecioEscrito(const ALinea: string): string;
    procedure AnotarPrecioEscrito(const ALinea: string);
    function HayPrecioEscrito(const ALineas: TArray<string>): Boolean;
    function PuedeResolverEntrada: Boolean;
    function ResolverCodigo(const AEntrada: string;
      AAvisarSiFalta: Boolean; const AEscribirLote: TProc = nil): Boolean;
    function CdsLineas: TDataSet;
    function CampoTexto(ADs: TDataSet; const ACampo: string): string;
    function CampoFloat(ADs: TDataSet; const ACampo: string): Double;
    function LeerLote(ADs: TDataSet): TLotePivoteVenta;
    function EsCampoLote(const ACampo: string): Boolean;
    procedure AplicarLote(ADs: TDataSet; const ALote: TLotePivoteVenta);
    procedure PonerTexto(ADs: TDataSet; const ACampo,
                         AValor: string);
    function CantidadServicio(ADs: TDataSet): Double;
    procedure GrabarCantidadServicio(ADs: TDataSet; ACantidad: Double);
    procedure PonerFloat(ADs: TDataSet; const ACampo: string;
                         AValor: Double);
    procedure PrepararLineaSku(ADs: TDataSet;
                               const AArticulo, ASku: string);
    // Sincroniza el flag de guardado con la presentacion para que los
    // validadores inplace no reentren durante una escritura.
    procedure PonerGuardando(AGuardando: Boolean);
    function ObtenerCamposLinea(ADs: TDataSet)
                                : TCamposEntradaLineaPivote;
    procedure RecargarYPublicar;
    procedure CargarCachePivot;
    function LocalizarLineaSku(const ASku: string; APrecio: Double;
                               ATienePrecio: Boolean;
                               out ALinea: string): Boolean;
    // Fila en la que ya está el artículo con ese color, aunque no tenga
    // unidades en la talla de ASku. Deja el cursor en ella.
    function LocalizarFilaArticulo(const AArticulo, ASku: string;
      APrecio: Double; ATienePrecio: Boolean;
      const ALote: TLotePivoteVenta; out ALinea: string): Boolean;
    function ResolverSkuCelda(AClave: Int64;
                              out ASku: string): Boolean;
    // Precio de las líneas reales de la fila ALineaBase. False si la
    // fila todavía no tiene ninguna línea real o no hay campo de precio.
    function PrecioDeGrupo(ALineaBase: Integer;
                           out APrecio: Double): Boolean;
    procedure BorrarSemillasGrupo(ADs: TDataSet;
      const ALineas: TArray<string>; const ALineaNueva: string);
    function CrearLineaDesdeCelda(AClave: Int64; ACantidad: Double;
                                  out ALineaReal: string): Boolean;
    function CrearLineaNuevaConfirmada(AClave: Int64;
                                       ACantidad: Double): Boolean;
    procedure GrabarCantidadEnLineaReal(ADs: TDataSet;
      const ALineaReal: string; AValor: Double; ABanda: TBandaPivoteVenta);
    // False = el total de la línea no se ha confirmado (FZ-ISSUE-255):
    // la línea queda como estaba.
    function PersistirCantidadCelda(AClave: Int64; AValor: Double;
                                    ABanda: TBandaPivoteVenta): Boolean;
    // La parte de PersistirCantidadCelda que escribe, sin recargar.
    function GrabarCantidadCelda(AClave: Int64; AValor: Double;
                                 ABanda: TBandaPivoteVenta): Boolean;
    procedure DejarEnEspera(AClave: Int64; AValor: Double;
                            const AAviso: string);
    // Un código leído que no se puede grabar todavía: la línea queda a cero
    // y sus unidades, en espera en la casilla de su talla.
    function DejarLineaACero(ADs: TDataSet; out ALinea: string): Double;
    procedure DejarLineaEnEspera(const ALinea: string; AUnidades: Double;
                                 const AAviso: string);
    // Graba las cantidades en espera del grupo, o todas si es 0. No recarga:
    // las claves dependen de las líneas cargadas.
    procedure GrabarEnEspera(ALineaBase: Integer);
    // Borra las lineas SKU reales del grupo ALineaBase (sin recargar
    // el pivote). Devuelve el numero de lineas borradas.
    function BorrarLineasGrupo(ALineaBase: Integer): Integer;
    // Compone un SKU semilla para abrir el grupo horizontal. La talla
    // se toma en silencio; los atributos no pivotados pueden pedir valor.
    function ElegirSkuHorizontal(const ACodArt: string): string;
    // Callbacks tipados de la presentacion.
    procedure AlRecargar(Sender: TObject);
    function AlEditarCantidad(AClave: Int64; AValor: Double;
                              ABanda: TBandaPivoteVenta): Boolean;
    function AlResolverEntradaEditor(const AEntrada: string;
                                     out ATextoLinea: string;
                                     out ACancelada: Boolean): Boolean;
    function AlBuscarArticulo: Boolean;
    function AlBorrarGrupo(ALineaBase: Integer): Integer;
    procedure AlLineaFocada(ALineaBase: Integer);
    function AlRotuloEjeFila(const AArticulo: string): string;
    procedure AlEditarCampoHost(ALineaBase: Integer; const ACampo: string;
                                const AValor: Variant);
    procedure AlEntrarEdicion(Sender: TObject);
    procedure AlSalirEdicion(Sender: TObject);
  public
    constructor Create(const AConfig: TConfigColumnasSku;
                       const ACfgPivote: TGridPivoteVentaConfig);
    destructor Destroy; override;
    procedure Construir(
      AOnResuelto: TSkuResueltoEvent;
      AOnEntrarEdicion, AOnSalirEdicion: TNotifyEvent);
    procedure Desmontar;
    procedure MostrarEditor;
    function MarcarTodoAAlbaranar: Integer;
    function MarcarFilaAAlbaranar: Integer;
    function VolcarAAlbaranar(ALineas: TList<TPair<string, Currency>>;
                              out AAlmacenComun: string;
                              out AAlmacenUnico: Boolean): Integer;
    procedure LimpiarAAlbaranar;
    function DescartarFilaVacia: Boolean;
    function BorrarGrupoActual: Integer;
    procedure AnadirLineaNueva;
    procedure CancelarEdicionPendiente;
    function DescartarAltaActual: Boolean;
    procedure ConfirmarCantidadesEnEspera;
    procedure DescartarCantidadesEnEspera;
    function HayCantidadesEnEspera: Boolean;
    function ResolverEntrada(const AEntrada: string): Boolean;
    function ResolverEntradaConLote(const AEntrada: string;
      const AEscribirLote: TProc): Boolean;
  end;
constructor TRegistroPivoteVenta.Create(
  const ARegistroLog: IRegistroLog);
begin
  inherited Create;
  FRegistroLog := ARegistroLog;
end;
destructor TRegistroPivoteVenta.Destroy;
begin
  FRegistroLog := nil;
  inherited;
end;
procedure TRegistroPivoteVenta.RegistrarInfo(const AMensaje: string);
begin
  if Assigned(FRegistroLog) then
    FRegistroLog.RegistrarInformacion(AMensaje);
end;
procedure TRegistroPivoteVenta.RegistrarAdvertencia(
  const AMensaje: string);
begin
  if Assigned(FRegistroLog) then
    FRegistroLog.RegistrarAviso(AMensaje);
end;
{ TSeguidorDocumentoPivote }

constructor TSeguidorDocumentoPivote.Create(
  const ALeerClave: TFunc<string>; const AAlCambiar: TProc);
begin
  inherited Create;
  FLeerClave := ALeerClave;
  FAlCambiar := AAlCambiar;
end;

procedure TSeguidorDocumentoPivote.Seguir(AFuente: TDataSource);
begin
  DataSource := nil;
  FClave := FLeerClave();
  FAlta := Assigned(AFuente) and (AFuente.State = dsInsert);
  DataSource := AFuente;
end;

// Un documento nuevo recibe su número mientras se escribe la primera
// línea: es el mismo documento y no hay que rehacer la rejilla.
procedure TSeguidorDocumentoPivote.Comprobar;
var
  sClave: string;
  bAlta, bCambia: Boolean;
begin
  if Active then
  begin
    sClave := FLeerClave();
    bAlta := DataSet.State = dsInsert;
    if bAlta then
      bCambia := not FAlta
    else
      bCambia := sClave <> FClave;
    FAlta := bAlta;
    FClave := sClave;
    if bCambia then
      FAlCambiar();
  end;
end;

procedure TSeguidorDocumentoPivote.DataSetChanged;
begin
  Comprobar;
end;

procedure TSeguidorDocumentoPivote.DataSetScrolled(Distance: Integer);
begin
  Comprobar;
end;

procedure TSeguidorDocumentoPivote.RecordChanged(Field: TField);
begin
  Comprobar;
end;

function CrearModoEntradaGridPivoteVenta(
  const AConfig: TConfigColumnasSku;
  const ACfgPivote: TGridPivoteVentaConfig): IModoEntradaGrid;
begin
  Result := TGridPivoteVenta.Create(AConfig, ACfgPivote);
end;

constructor TGridPivoteVenta.Create(const AConfig: TConfigColumnasSku;
  const ACfgPivote: TGridPivoteVentaConfig);
var
  oCfgPres: TConfigPresentacionPivoteVenta;
  oCallbacks: TCallbacksPresentacionPivoteVenta;
begin
  inherited Create;
  FPreciosEscritos := TList<string>.Create;
  FLineasSustituidas := TDictionary<string, string>.Create;
  FConfig := AConfig;
  FRegistroEventos := TRegistroPivoteVenta.Create(FConfig.RegistroLog);
  FConfig.Modo := mcsTallasHorPed;
  FCfg := ACfgPivote;
  if FCfg.MaxColumnas <= 0 then
    FCfg.MaxColumnas := MAX_TALLAS_HORIZONTAL;
  FRepositorio := FCfg.Repositorios.Edicion;
  if ((FRepositorio = nil) or (FCfg.Repositorios.Modelo = nil)) and
     Assigned(FConfig.RegistroLog) then
    // Sin puerto compuesto, el pivote pierde SKU, conjuntos y alta de
    // SKU: el consumidor debe pasar CrearRepositorioPivoteVenta.
    FConfig.RegistroLog.RegistrarAviso(
      'GridPivoteVenta: config sin Repositorio; las resoluciones de ' +
      'SKU y conjuntos quedaran vacias.');
  FModelo := TModeloPivoteVenta.Create(FCfg.Repositorios.Modelo,
    FCfg.BandaUnica, FCfg.TextoBandaAAlbaranar);
  FModelo.AgruparSinPrecio := FCfg.AgruparSinPrecio;
  FModelo.AgruparPorAlmacen := FCfg.AgruparPorAlmacen;
  if not FCfg.OmitirAvisoTallasRecortadas then
    FAvisoTallas := CrearAvisoTallasHorizontal;
  oCfgPres := Default(TConfigPresentacionPivoteVenta);
  oCfgPres.Conexion := FCfg.Conexion;
  oCfgPres.View := FConfig.View;
  oCfgPres.SourceLineas := FCfg.SourceLineas;
  oCfgPres.CdsFallback := FConfig.Cds;
  oCfgPres.CampoArticuloHost := FConfig.Campos.CodigoArt;
  oCfgPres.FieldLinea := FCfg.FieldLinea;
  oCfgPres.FieldArt := FCfg.FieldArt;
  oCfgPres.FieldSku := FCfg.FieldSku;
  oCfgPres.FieldTotalUdsGrupo := FCfg.FieldTotalUdsGrupo;
  oCfgPres.FieldImporteLinea := FCfg.FieldImporteLinea;
  oCfgPres.FieldPrecioBase := FCfg.FieldPrecioBase;
  if FCfg.AgruparPorAlmacen then
    oCfgPres.FieldAlmacen := FCfg.FieldAlmacen;
  oCfgPres.MaxColumnas := FCfg.MaxColumnas;
  oCfgPres.BandaUnica := FCfg.BandaUnica;
  oCfgPres.TabAPrimeraTalla := FCfg.TabAPrimeraTalla;
  oCfgPres.UnidadesMedida := FCfg.UnidadesMedida;
  oCallbacks := Default(TCallbacksPresentacionPivoteVenta);
  oCallbacks.AlRecargar := AlRecargar;
  oCallbacks.AlEditarCantidad := AlEditarCantidad;
  oCallbacks.AlResolverEntradaEditor := AlResolverEntradaEditor;
  oCallbacks.AlBuscarArticulo := AlBuscarArticulo;
  oCallbacks.AlBorrarGrupo := AlBorrarGrupo;
  oCallbacks.AlLineaFocada := AlLineaFocada;
  oCallbacks.AlRotuloEjeFila := AlRotuloEjeFila;
  oCallbacks.AlEditarCampoHost := AlEditarCampoHost;
  oCallbacks.AlEntrarEdicion := AlEntrarEdicion;
  oCallbacks.AlSalirEdicion := AlSalirEdicion;
  oCallbacks.AlLogInfo := FRegistroEventos.RegistrarInfo;
  oCallbacks.AlLogWarning := FRegistroEventos.RegistrarAdvertencia;
  FPresentacion := TPresentacionPivoteVenta.Create(oCfgPres,
    oCallbacks, FModelo);
  FSeguidorDocumento := TSeguidorDocumentoPivote.Create(
    function: string
    begin
      Result := ClaveDocumento;
    end,
    procedure
    begin
      FPresentacion.ArmarRecarga;
    end);
end;

destructor TGridPivoteVenta.Destroy;
begin
  FreeAndNil(FSeguidorDocumento);
  // La presentación restaura sus eventos antes de liberar el modelo.
  FreeAndNil(FPresentacion);
  FreeAndNil(FModelo);
  FreeAndNil(FRegistroEventos);
  FreeAndNil(FPreciosEscritos);
  FreeAndNil(FLineasSustituidas);
  inherited;
end;

function TGridPivoteVenta.PuedeResolverEntrada: Boolean;
begin
  Result := True;
  if Assigned(FCfg.OnPuedeResolverEntrada) then
    Result := FCfg.OnPuedeResolverEntrada;
end;

function TGridPivoteVenta.CdsLineas: TDataSet;
begin
  Result := nil;
  if FCfg.SourceLineas <> nil then
    Result := FCfg.SourceLineas.DataSet;
  if Result = nil then
    Result := FConfig.Cds;
end;

function TGridPivoteVenta.CampoTexto(ADs: TDataSet;
  const ACampo: string): string;
var
  oCampo: TField;
begin
  Result := '';
  if (ADs <> nil) and (ACampo <> '') then
  begin
    oCampo := ADs.FindField(ACampo);
    if oCampo <> nil then
      Result := Trim(oCampo.AsString);
  end;
end;

function TGridPivoteVenta.CampoFloat(ADs: TDataSet;
  const ACampo: string): Double;
var
  oCampo: TField;
begin
  Result := 0;
  if (ADs <> nil) and (ACampo <> '') then
  begin
    oCampo := ADs.FindField(ACampo);
    if oCampo <> nil then
      Result := oCampo.AsFloat;
  end;
end;

procedure TGridPivoteVenta.PonerTexto(ADs: TDataSet;
  const ACampo, AValor: string);
var
  oCampo: TField;
begin
  if (ADs <> nil) and (ACampo <> '') then
  begin
    oCampo := ADs.FindField(ACampo);
    if (oCampo <> nil) and (not oCampo.ReadOnly) then
      oCampo.AsString := AValor;
  end;
end;

function TGridPivoteVenta.EsCampoLote(const ACampo: string): Boolean;
begin
  Result := (ACampo <> '') and (SameText(ACampo, FCfg.CampoLote) or
    SameText(ACampo, FCfg.CampoCaducidad));
end;

function TGridPivoteVenta.LeerLote(ADs: TDataSet): TLotePivoteVenta;
begin
  Result := Default(TLotePivoteVenta);
  if FCfg.CampoLote <> '' then
  begin
    Result.Codigo := CampoTexto(ADs, FCfg.CampoLote);
    if (FCfg.CampoCaducidad <> '') and
       Assigned(ADs.FindField(FCfg.CampoCaducidad)) then
      Result.Caducidad := ADs.FieldByName(FCfg.CampoCaducidad).AsDateTime;
  end;
end;

procedure TGridPivoteVenta.AplicarLote(ADs: TDataSet;
  const ALote: TLotePivoteVenta);
begin
  if ALote.Codigo <> '' then
    PonerTexto(ADs, FCfg.CampoLote, ALote.Codigo);
  if ALote.Caducidad <> 0 then
    ADs.FieldByName(FCfg.CampoCaducidad).AsDateTime := ALote.Caducidad;
end;

function TGridPivoteVenta.CantidadServicio(ADs: TDataSet): Double;
begin
  if Assigned(FCfg.LeerCantidadServicio) then
    Result := FCfg.LeerCantidadServicio(ADs)
  else
    Result := CampoFloat(ADs, FCfg.FieldCantidadAAlbaranar);
end;

procedure TGridPivoteVenta.GrabarCantidadServicio(ADs: TDataSet;
  ACantidad: Double);
begin
  if Assigned(FCfg.GuardarCantidadServicio) then
    FCfg.GuardarCantidadServicio(ADs, ACantidad)
  else
  begin
    if not (ADs.State in dsEditModes) then
      ADs.Edit;
    PonerFloat(ADs, FCfg.FieldCantidadAAlbaranar, ACantidad);
    ADs.Post;
  end;
end;

procedure TGridPivoteVenta.PonerFloat(ADs: TDataSet;
  const ACampo: string; AValor: Double);
var
  oCampo: TField;
begin
  if (ADs <> nil) and (ACampo <> '') then
  begin
    oCampo := ADs.FindField(ACampo);
    if (oCampo <> nil) and (not oCampo.ReadOnly) then
      oCampo.AsFloat := AValor;
  end;
end;

procedure TGridPivoteVenta.PrepararLineaSku(ADs: TDataSet;
  const AArticulo, ASku: string);
var
  sArticulo, sSku: string;
  iSeparador: Integer;
begin
  if (ADs <> nil) and (ADs.State in dsEditModes) then
  begin
    sArticulo := Trim(AArticulo);
    sSku := Trim(ASku);
    if sArticulo = '' then
      sArticulo := CampoTexto(ADs, FConfig.Campos.CodigoArt);
    if sArticulo = '' then
      sArticulo := CampoTexto(ADs, FCfg.FieldArt);
    if sArticulo = '' then
    begin
      iSeparador := Pos('/', sSku);
      if iSeparador > 1 then
        sArticulo := Copy(sSku, 1, iSeparador - 1)
      else
        sArticulo := sSku;
    end;
    SincronizarCamposLineaSku(ADs, FConfig.Campos,
      sArticulo, sSku, FConfig.LookupAtributos);
    PonerTexto(ADs, FCfg.FieldArt, sArticulo);
    PonerTexto(ADs, FCfg.FieldSku, sSku);
  end;
end;

procedure TGridPivoteVenta.PonerGuardando(AGuardando: Boolean);
begin
  FEstado.GuardandoCantidad := AGuardando;
  if FPresentacion <> nil then
    FPresentacion.EdicionSuspendida := AGuardando;
end;

function TGridPivoteVenta.ObtenerCamposLinea(ADs: TDataSet)
  : TCamposEntradaLineaPivote;
begin
  Result := Default(TCamposEntradaLineaPivote);
  Result.Sku := CampoTexto(ADs, FCfg.FieldSku);
  Result.SkuAlternativo := CampoTexto(ADs, 'CODIGO_UNIDAD_PEDLIN');
  Result.CodigoBarras := CampoTexto(ADs, 'CODBAR_ART_PEDLIN');
  Result.CodigoProdPs := CampoTexto(ADs, 'CODIGOPRODPS_PEDLIN');
  Result.Articulo := CampoTexto(ADs, FCfg.FieldArt);
end;

procedure TGridPivoteVenta.Construir(
  AOnResuelto: TSkuResueltoEvent;
  AOnEntrarEdicion, AOnSalirEdicion: TNotifyEvent);
begin
  FOnResuelto := AOnResuelto;
  FOnEntrarEdicion := AOnEntrarEdicion;
  FOnSalirEdicion := AOnSalirEdicion;
  // Cada montaje del modo repuebla las posiciones de conjuntos, igual
  // que la recreacion del gestor en la version monolitica.
  FModelo.InvalidarPosiciones;
  FPresentacion.Montar;
  if FCfg.SeguirDocumento then
    FSeguidorDocumento.Seguir(FCfg.SourceMaster);
end;

procedure TGridPivoteVenta.Desmontar;
begin
  FSeguidorDocumento.Seguir(nil);
  FPresentacion.Desmontar;
end;

procedure TGridPivoteVenta.MostrarEditor;
begin
  RecargarYPublicar;
  if not FPresentacion.EnfocarEditorArticulo then
    AlBuscarArticulo;
end;

function TGridPivoteVenta.HayAltaConLote: Boolean;
var
  Ds: TDataSet;
begin
  Ds := CdsLineas;
  Result := (FAltaConLote <> '') and Assigned(Ds) and
    (Ds.State = dsInsert) and FPresentacion.AltaPendiente and
    (FAltaConLote = ClaveDocumento + CampoTexto(Ds, FCfg.FieldSku));
end;

procedure TGridPivoteVenta.DescartarAltaConLote;
begin
  if HayAltaConLote then
    CdsLineas.Cancel;
  FAltaConLote := '';
  FValidarLote := False;
end;

procedure TGridPivoteVenta.RecargarYPublicar;
var
  oDs: TDataSet;
begin
  oDs := CdsLineas;
  // Recorrer las líneas con First grabaría la inserción aún incompleta.
  if (oDs <> nil) and oDs.Active and not HayAltaConLote then
  begin
    if FAltaConLote <> '' then
    begin
      FAltaConLote := '';
      FValidarLote := False;
      FPresentacion.FinalizarAlta;
    end;
    CargarCachePivot;
    FLineasSustituidas.Clear;
    FPresentacion.PublicarTodo;
  end;
end;

procedure TGridPivoteVenta.CargarCachePivot;
var
  oDs: TDataSet;
  oBm: TBookmark;
  oDatos: TDatosLineaPivoteVenta;
  oGrupo: TGrupoPivoteVenta;
  aSinConjunto: TArray<Integer>;
  aRecortadas: TArray<TPair<string, Integer>>;
  sSku: string;
  oInfo: TInfoSkuPivoteVenta;
  iLineaRepr, i: Integer;
  bFiltrado, bGrupoNuevo: Boolean;
begin
  FModelo.IniciarCarga;
  FModelo.PendienteCancelado := Assigned(FCfg.OnPendienteCancelado) and
    FCfg.OnPendienteCancelado();
  oDs := CdsLineas;
  // El pivote usa un borrador visual propio. Una inserción real vacía
  // heredada del host impediría recorrer las líneas ya existentes y
  // haría que la vista publicase únicamente la línea 0000.
  if FPresentacion.EsInsercionVacia(oDs) then
    oDs.Cancel;
  if (oDs <> nil) and oDs.Active and (not oDs.IsEmpty) and
     (not FPresentacion.EsInsercionVacia(oDs)) then
  begin
    oBm := oDs.GetBookmark;
    bFiltrado := oDs.Filtered;
    FPresentacion.RecargaSuspendida := True;
    oDs.DisableControls;
    try
      oDs.Filtered := False;
      oDs.First;
      while not oDs.Eof do
      begin
        oDatos := Default(TDatosLineaPivoteVenta);
        oDatos.Articulo := CampoTexto(oDs, FCfg.FieldArt);
        oDatos.LineaTexto := CampoTexto(oDs, FCfg.FieldLinea);
        oDatos.Linea := StrToIntDef(oDatos.LineaTexto, 0);
        oDatos.Precio := CampoFloat(oDs, FCfg.FieldPrecioBase);
        if FCfg.CampoPorcentajeDto <> '' then
          oDatos.PorcentajeDto := oDs.FieldByName(
            FCfg.CampoPorcentajeDto).AsFloat;
        if (oDatos.Articulo <> '') and (oDatos.Linea > 0) then
        begin
          FModelo.ResolverInfoLinea(ObtenerCamposLinea(oDs), sSku,
                                    oInfo);
          oDatos.Sku := sSku;
          oDatos.Info := oInfo;
          oDatos.TipoCantidad :=
            CampoTexto(oDs, FCfg.FieldTipoCantidad);
          oDatos.Pedida :=
            CampoFloat(oDs, FCfg.FieldCantidadPedida);
          oDatos.Entregada :=
            CampoFloat(oDs, FCfg.FieldCantidadEntregada);
          oDatos.AAlbaranar := CantidadServicio(oDs);
          oDatos.Almacen := CampoTexto(oDs, FCfg.FieldAlmacen);
          oDatos.Lote := LeerLote(oDs);
          SetLength(oDatos.ValoresGrupo, Length(FCfg.CamposGrupo));
          for i := 0 to High(FCfg.CamposGrupo) do
            oDatos.ValoresGrupo[i] :=
              oDs.FieldByName(FCfg.CamposGrupo[i]).Value;
          if FModelo.RegistrarLinea(oDatos, iLineaRepr,
                                    bGrupoNuevo) then
            if bGrupoNuevo and Assigned(FConfig.RegistroLog) then
              // Traza de diagnostico (fase de integracion).
              FConfig.RegistroLog.RegistrarInformacion(Format(
                'PivVenta.Cache: repr=%d art=%s tallaAv=%d sku=%s',
                [iLineaRepr, oDatos.Articulo, oInfo.TallaAv, sSku]));
        end;
        oDs.Next;
      end;
      if oDs.BookmarkValid(oBm) then
        oDs.GotoBookmark(oBm);
      oDs.Filtered := bFiltrado;
    finally
      oDs.EnableControls;
      oDs.FreeBookmark(oBm);
      FPresentacion.RecargaSuspendida := False;
    end;
    FModelo.CompletarCarga;
    // FZ-ISSUE-405: artículos con más tallas de las que caben.
    if Assigned(FAvisoTallas) then
    begin
      aRecortadas := FModelo.TallasRecortadas;
      for i := 0 to High(aRecortadas) do
        FAvisoTallas.Anotar(aRecortadas[i].Key, aRecortadas[i].Value,
          MAX_TALLAS_HORIZONTAL);
    end;
    aSinConjunto := FModelo.GruposSinConjunto;
    for i := 0 to High(aSinConjunto) do
      if Assigned(FConfig.RegistroLog) and
         FModelo.Grupo(aSinConjunto[i], oGrupo) then
        // Error DOCUMENTADO: sin conjunto (ni real ni virtual) que
        // cubra las tallas del grupo, sus celdas no tienen columna
        // donde pintarse.
        FConfig.RegistroLog.RegistrarAviso(Format(
          'PivVenta.Cache: NINGUN conjunto global cubre las %d ' +
          'tallas del grupo repr=%d (art=%s); sus cantidades no se ' +
          'pintaran en columnas de talla. Revisar ' +
          'fza_atributos_conjuntos / fza_atributos_sku del articulo.',
          [Length(oGrupo.Tallas), aSinConjunto[i], oGrupo.Articulo]));
  end;
end;

function TGridPivoteVenta.LocalizarLineaSku(const ASku: string;
  APrecio: Double; ATienePrecio: Boolean;
  out ALinea: string): Boolean;
var
  oDs: TDataSet;
  oBm: TBookmark;
  oInfo: TInfoSkuPivoteVenta;
  sSkuLin: string;
  rPrecioLin: Double;
  bFiltrado: Boolean;
begin
  Result := False;
  ALinea := '';
  oDs := CdsLineas;
  if (oDs <> nil) and oDs.Active and (Trim(ASku) <> '') then
  begin
    oBm := oDs.GetBookmark;
    bFiltrado := oDs.Filtered;
    oDs.DisableControls;
    try
      oDs.Filtered := False;
      oDs.First;
      while (not Result) and (not oDs.Eof) do
      begin
        FModelo.ResolverInfoLinea(ObtenerCamposLinea(oDs), sSkuLin,
                                  oInfo);
        if SameText(sSkuLin, Trim(ASku)) then
        begin
          rPrecioLin := CampoFloat(oDs, FCfg.FieldPrecioBase);
          Result := (not ATienePrecio) or
                    (Abs(rPrecioLin - APrecio) < 0.005);
          if Result then
            ALinea := CampoTexto(oDs, FCfg.FieldLinea);
        end;
        if not Result then
          oDs.Next;
      end;
      // Si se encontro, el cursor queda en la linea localizada; solo
      // se restaura la posicion original cuando no hubo coincidencia.
      if (not Result) and oDs.BookmarkValid(oBm) then
        oDs.GotoBookmark(oBm);
      oDs.Filtered := bFiltrado;
    finally
      oDs.EnableControls;
      oDs.FreeBookmark(oBm);
    end;
  end;
end;

function TGridPivoteVenta.LocalizarFilaArticulo(
  const AArticulo, ASku: string; APrecio: Double; ATienePrecio: Boolean;
  const ALote: TLotePivoteVenta; out ALinea: string): Boolean;
var
  oCampos: TCamposEntradaLineaPivote;
  oInfo: TInfoSkuPivoteVenta;
  oGrupo: TGrupoPivoteVenta;
  oDs: TDataSet;
  sSku, sLinea: string;
  iVista, iBase: Integer;
begin
  ALinea := '';
  oCampos := Default(TCamposEntradaLineaPivote);
  oCampos.Sku := ASku;
  FModelo.ResolverInfoLinea(oCampos, sSku, oInfo);
  for iVista in FModelo.LineasVista do
  begin
    iBase := FModelo.ObtenerLineaBase(iVista);
    if (ALinea = '') and FModelo.Grupo(iBase, oGrupo) and
       SameText(oGrupo.Articulo, AArticulo) and
       (oGrupo.ColorAv = oInfo.ColorAv) and
       SameText(oGrupo.Lote.Codigo, ALote.Codigo) and
       (oGrupo.Lote.Caducidad = ALote.Caducidad) and
       SameText(oGrupo.PestanaTexto, oInfo.PestanaTexto) and
       (FCfg.AgruparSinPrecio or (not ATienePrecio) or
        (Abs(oGrupo.Precio - APrecio) < 0.005)) then
    begin
      for sLinea in FModelo.LineasRealesDeGrupo(iBase) do
        if (ALinea = '') or (StrToIntDef(sLinea, 0) = iBase) then
          ALinea := sLinea;
    end;
  end;
  Result := ALinea <> '';
  if Result then
  begin
    oDs := CdsLineas;
    oDs.Filtered := False;
    Result := oDs.Locate(FCfg.FieldLinea, ALinea, []);
  end;
end;

function TGridPivoteVenta.ResolverSkuCelda(AClave: Int64;
  out ASku: string): Boolean;
var
  oCelda: TCeldaPivoteVenta;
  oGrupo: TGrupoPivoteVenta;
  iLineaRepr, iTallaAv, iPestanaAv: Integer;
  sTalla: string;
begin
  ASku := '';
  if FModelo.Celda(AClave, oCelda) then
    ASku := oCelda.Sku;
  Result := Trim(ASku) <> '';
  if (not Result) and (FRepositorio <> nil) then
  begin
    iLineaRepr := LineaBaseDesdeClaveCelda(AClave);
    iTallaAv := TallaAvDesdeClaveCelda(AClave);
    FModelo.Grupo(iLineaRepr, oGrupo);
    if (oGrupo.Articulo <> '') and (iTallaAv > 0) then
    begin
      // Con «Tallas y colores» no hay copa: 0 y la búsqueda de siempre.
      iPestanaAv := FRepositorio.IdValorPestanaSku(oGrupo.SkuBase);
      ASku := FRepositorio.BuscarSkuActivoPorAtributos(
        oGrupo.Articulo, iTallaAv, oGrupo.ColorAv, iPestanaAv);
      Result := Trim(ASku) <> '';
      if not Result then
      begin
        // Alta de SKU al vuelo: prefijo del grupo + talla, con sus
        // atributos de color y talla (INSERT IGNORE idempotente).
        sTalla := FRepositorio.DescripcionTalla(iTallaAv);
        if (oGrupo.SkuPrefijo <> '') and (Trim(sTalla) <> '') then
        begin
          ASku := oGrupo.SkuPrefijo + '/' + sTalla;
          try
            FRepositorio.CrearSkuConAtributos(ASku, oGrupo.Articulo,
              oGrupo.VarSku, oGrupo.ColorAv, iTallaAv, iPestanaAv);
            Result := True;
          except
            // FZ-ISSUE-413: el SKU existe pero está de baja. Se avisa con
            // el motivo real y no se crea la línea.
            on E: ESkuDeBajaPivoteVenta do
            begin
              ASku := '';
              MessageDlg_fza(
                Format(SErrorSkuDeBajaTallasHorizontal, [E.Message]),
                mtWarning, [mbOk], 0);
            end;
          end;
        end;
      end;
    end;
  end;
end;

function TGridPivoteVenta.ClaveDocumento: string;
var
  oCabecera: TDataSet;
begin
  Result := '';
  oCabecera := nil;
  if Assigned(FCfg.SourceMaster) then
    oCabecera := FCfg.SourceMaster.DataSet;
  if Assigned(oCabecera) and oCabecera.Active then
    Result := CampoTexto(oCabecera, FCfg.FieldSerieMaster) + '|' +
      CampoTexto(oCabecera, FCfg.FieldNumeroMaster) + '|';
end;

function TGridPivoteVenta.ClavePrecioEscrito(const ALinea: string): string;
begin
  Result := ClaveDocumento + Trim(ALinea);
end;

procedure TGridPivoteVenta.AnotarPrecioEscrito(const ALinea: string);
var
  sClave: string;
begin
  sClave := ClavePrecioEscrito(ALinea);
  if not FPreciosEscritos.Contains(sClave) then
    FPreciosEscritos.Add(sClave);
end;

function TGridPivoteVenta.HayPrecioEscrito(
  const ALineas: TArray<string>): Boolean;
var
  sLinea: string;
begin
  Result := False;
  for sLinea in ALineas do
    Result := Result or
      FPreciosEscritos.Contains(ClavePrecioEscrito(sLinea));
end;

function TGridPivoteVenta.PrecioDeGrupo(ALineaBase: Integer;
  out APrecio: Double): Boolean;
var
  oDs: TDataSet;
  aLineas: TArray<string>;
  sNueva: string;
begin
  Result := False;
  APrecio := 0;
  oDs := CdsLineas;
  if (oDs <> nil) and oDs.Active and (FCfg.FieldPrecioBase <> '') and
     (oDs.FindField(FCfg.FieldPrecioBase) <> nil) then
  begin
    aLineas := FModelo.LineasRealesDeGrupo(ALineaBase);
    if Length(aLineas) > 0 then
    begin
      Result := oDs.Locate(FCfg.FieldLinea, aLineas[0], []);
      // Con dos tallas en espera, la primera ya ha borrado la línea
      // provisional: el precio está en la que la sustituye.
      if not Result and
         FLineasSustituidas.TryGetValue(aLineas[0], sNueva) then
        Result := oDs.Locate(FCfg.FieldLinea, sNueva, []);
      if Result then
        APrecio := CampoFloat(oDs, FCfg.FieldPrecioBase);
    end;
  end;
end;

// FZ-ISSUE-791: la semilla del grupo (línea del color a cero que lo
// sostiene hasta teclear una talla) sobra en cuanto el grupo tiene otra
// talla con cantidad; antes quedaba grabada con 0. Se borra con Delete
// para que el data module ajuste lo pendiente, como BorrarLineasGrupo.
procedure TGridPivoteVenta.BorrarSemillasGrupo(ADs: TDataSet;
  const ALineas: TArray<string>; const ALineaNueva: string);
var
  sLinea: string;
begin
  for sLinea in ALineas do
    if (sLinea <> ALineaNueva) and
       ADs.Locate(FCfg.FieldLinea, sLinea, []) and
       (CampoFloat(ADs, FCfg.FieldCantidadPedida) = 0) and
       (CampoFloat(ADs, FCfg.FieldCantidadEntregada) = 0) and
       (CantidadServicio(ADs) = 0) then
    begin
      ADs.Delete;
      FLineasSustituidas.AddOrSetValue(sLinea, ALineaNueva);
      FPresentacion.SustituirLinea(sLinea, ALineaNueva);
    end;
end;

function TGridPivoteVenta.CrearLineaDesdeCelda(AClave: Int64;
  ACantidad: Double; out ALineaReal: string): Boolean;
var
  oDs: TDataSet;
  sSku: string;
  rPrecioGrupo: Double;
  oGrupo: TGrupoPivoteVenta;
  rDescuentoGrupo: Double;
  bFiltrado, bPrecioEscrito, bPrecioGrupo: Boolean;
  i: Integer;
  aLineasGrupo: TArray<string>;
begin
  Result := False;
  ALineaReal := '';
  oDs := CdsLineas;
  if (ACantidad > 0) and (oDs <> nil) and oDs.Active and
     ResolverSkuCelda(AClave, sSku) then
  begin
    bFiltrado := oDs.Filtered;
    oDs.DisableControls;
    PonerGuardando(True);
    try
      oDs.Filtered := False;
      // En ventas se conserva el precio del grupo (FZ-ISSUE-410).
      // En compras resuelve el documento (FZ-ISSUE-635). Con descuento
      // recibe el precio común de la fila antes del descuento. El precio
      // manual o la falta de coste conservan la regla de FZ-ISSUE-2273.
      aLineasGrupo := FModelo.LineasRealesDeGrupo(
        LineaBaseDesdeClaveCelda(AClave));
      bPrecioEscrito := HayPrecioEscrito(aLineasGrupo);
      bPrecioGrupo := PrecioDeGrupo(
        LineaBaseDesdeClaveCelda(AClave), rPrecioGrupo);
      rDescuentoGrupo := 0;
      if FModelo.Grupo(LineaBaseDesdeClaveCelda(AClave), oGrupo) then
        rDescuentoGrupo := oGrupo.PorcentajeDto;
      oDs.Append;
      try
        // El callback del documento puede hacer Post. La identidad SKU y
        // sus campos obligatorios deben existir antes de cederle el control.
        PrepararLineaSku(oDs, '', sSku);
        AplicarLote(oDs, oGrupo.Lote);
        // Solo una fila con precio común fija el precio antes del dto.
        if Assigned(FCfg.OnCrearTallaConDto) and bPrecioGrupo and
           (rDescuentoGrupo <> 0) and not oGrupo.PreciosDistintos and
           (rPrecioGrupo > 0) then
          FCfg.OnCrearTallaConDto(sSku, rPrecioGrupo)
        else if Assigned(FCfg.OnCrearLineaSku) then
          FCfg.OnCrearLineaSku(sSku);
        if not (oDs.State in dsEditModes) then
          oDs.Edit;
        // Al aplicar el SKU se propone el almacén de cabecera. La talla
        // nueva pertenece al destino de la fila en la que se escribió.
        if oGrupo.Almacen <> '' then
          PonerTexto(oDs, FCfg.FieldAlmacen, oGrupo.Almacen);
        for i := 0 to High(oGrupo.ValoresGrupo) do
          oDs.FieldByName(FCfg.CamposGrupo[i]).Value :=
            oGrupo.ValoresGrupo[i];
        if bPrecioGrupo and (not FCfg.AgruparSinPrecio or bPrecioEscrito or
           (CampoFloat(oDs, FCfg.FieldPrecioBase) = 0)) then
          PonerFloat(oDs, FCfg.FieldPrecioBase, rPrecioGrupo);
        if FCfg.CampoPorcentajeDto <> '' then
          oDs.FieldByName(FCfg.CampoPorcentajeDto).AsFloat :=
            rDescuentoGrupo;
        PonerFloat(oDs, FCfg.FieldCantidadPedida, ACantidad);
        PonerFloat(oDs, FCfg.FieldCantidadEntregada, 0);
        PonerFloat(oDs, FCfg.FieldCantidadAAlbaranar, 0);
        oDs.Post;
        ALineaReal := CampoTexto(oDs, FCfg.FieldLinea);
        Result := ALineaReal <> '';
        if Result then
        begin
          if bPrecioEscrito then
            AnotarPrecioEscrito(ALineaReal);
          BorrarSemillasGrupo(oDs, aLineasGrupo, ALineaReal);
          // El cursor vuelve a la línea creada.
          oDs.Locate(FCfg.FieldLinea, ALineaReal, []);
        end;
      except
        if oDs.State in dsEditModes then
          oDs.Cancel;
        raise;
      end;
      oDs.Filtered := bFiltrado;
    finally
      PonerGuardando(False);
      oDs.EnableControls;
    end;
  end;
end;

// Graba en la línea real la cantidad de una celda según la banda.
procedure TGridPivoteVenta.GrabarCantidadEnLineaReal(ADs: TDataSet;
  const ALineaReal: string; AValor: Double; ABanda: TBandaPivoteVenta);
var
  rPedida, rEntregada, rPendBase: Double;
  bBorrar: Boolean;
begin
  if ADs.Locate(FCfg.FieldLinea, ALineaReal, []) then
  begin
    rPedida := CampoFloat(ADs, FCfg.FieldCantidadPedida);
    rEntregada :=
      CampoFloat(ADs, FCfg.FieldCantidadEntregada);
    if ABanda = bpvPedida then
    begin
      // En compras la recepción pertenece al albarán. Al rechazar
      // la edición, el validador restaura la celda sin editar la línea.
      if Assigned(FCfg.AlRechazarCantidadPedida) and
         (AValor < rEntregada) then
      begin
        FCfg.AlRechazarCantidadPedida(rEntregada);
        Abort;
      end;
      bBorrar := (AValor <= 0) and (rEntregada <= 0);
      if bBorrar then
        bBorrar := MessageDlg_fza(
          SPreguntaEliminarLineaSkuCantidadCero,
          mtConfirmation, [mbYes, mbNo], 0) = mrYes;
      if bBorrar then
        ADs.Delete
      else
      begin
        if not (ADs.State in dsEditModes) then
          ADs.Edit;
        PonerFloat(ADs, FCfg.FieldCantidadPedida, AValor);
        if rEntregada > AValor then
          PonerFloat(ADs, FCfg.FieldCantidadEntregada,
                     AValor);
        ADs.Post;
      end;
    end
    else if ABanda = bpvEntregada then
    begin
      if AValor < 0 then
        AValor := 0;
      rPendBase := PendienteBasePivoteVenta(rPedida,
                                            rEntregada);
      if AValor > rPendBase then
      begin
        if Assigned(FCfg.AlLimitarCantidadServicio) then
          FCfg.AlLimitarCantidadServicio(AValor, rPendBase)
        else
          MessageBeep(MB_ICONWARNING);
        AValor := rPendBase;
      end;
      GrabarCantidadServicio(ADs, AValor);
    end
    else
    begin
      if AValor < 0 then
        AValor := 0;
      rPendBase := PendienteBasePivoteVenta(rPedida,
                                            rEntregada);
      if AValor > rPendBase then
      begin
        MessageBeep(MB_ICONWARNING);
        AValor := rPendBase;
      end;
      GrabarCantidadServicio(ADs, rPendBase - AValor);
    end;
  end;
end;

// Celda sin línea: el alta también pasa por el total máximo (FZ-ISSUE-255).
function TGridPivoteVenta.CrearLineaNuevaConfirmada(AClave: Int64;
  ACantidad: Double): Boolean;
var
  sLineaReal: string;
begin
  try
    // Sin línea creada (p. ej. SKU de baja, FZ-ISSUE-413) la celda vuelve
    // a su valor anterior; un cero en una celda vacía no pide línea.
    Result := CrearLineaDesdeCelda(AClave, ACantidad, sLineaReal) or
      (ACantidad <= 0);
  except
    on EAbort do
    begin
      if CdsLineas.State in dsEditModes then
        CdsLineas.Cancel;
      Result := False;
    end;
  end;
end;

function TGridPivoteVenta.GrabarCantidadCelda(AClave: Int64;
  AValor: Double; ABanda: TBandaPivoteVenta): Boolean;
var
  oDs: TDataSet;
  oCelda: TCeldaPivoteVenta;
  sLineaReal: string;
  iLineaFoco: Integer;
  bFiltrado: Boolean;
begin
  Result := True;
  oDs := CdsLineas;
  iLineaFoco := LineaBaseDesdeClaveCelda(AClave);
  PonerGuardando(True);
  try
    if FModelo.Celda(AClave, oCelda) then
    begin
      sLineaReal := oCelda.Linea;
      bFiltrado := oDs.Filtered;
      oDs.DisableControls;
      try
        oDs.Filtered := False;
        try
          try
            GrabarCantidadEnLineaReal(oDs, sLineaReal, AValor, ABanda);
          except
            // Volver a filtrar intentaría grabar la línea rechazada.
            if oDs.State in dsEditModes then
              oDs.Cancel;
            if not (ExceptObject is EAbort) then
              raise;
            Result := False;
          end;
        finally
          oDs.Filtered := bFiltrado;
        end;
        LocalizarLineaRealPivote(oDs, FCfg.FieldLinea, iLineaFoco);
      finally
        oDs.EnableControls;
      end;
    end
    else if ABanda = bpvPedida then
      Result := CrearLineaNuevaConfirmada(AClave, AValor)
    else
      MessageDlg_fza(SInfoLineaPedidoTallaNoExiste,
                 mtInformation, [mbOk], 0);
  finally
    PonerGuardando(False);
  end;
end;

function TGridPivoteVenta.PersistirCantidadCelda(AClave: Int64;
  AValor: Double; ABanda: TBandaPivoteVenta): Boolean;
begin
  Result := (ABanda = bpvPedida) or not FModelo.PendienteCancelado;
  if Result and not FEstado.GuardandoCantidad then
  begin
    Result := GrabarCantidadCelda(AClave, AValor, ABanda);
    if Result and (AValor > 0) then
      FAltaSinUnidades := '';
    if ABanda = bpvPedida then
    begin
      FModelo.QuitarDeEspera(AClave);
      // Al recargar, la fila puede quedar a nombre de otra línea.
      GrabarEnEspera(LineaBaseDesdeClaveCelda(AClave));
    end;
    RecargarYPublicar;
  end;
end;

// La celda se quedaba en edición y volvía a avisar cada vez que perdía el
// foco, sin dejar escribir el dato que faltaba (FZ-ISSUE-2273).
procedure TGridPivoteVenta.DejarEnEspera(AClave: Int64; AValor: Double;
  const AAviso: string);
var
  bPrimera: Boolean;
begin
  bPrimera := not FModelo.HayEnEspera;
  FModelo.PonerEnEspera(AClave, AValor);
  FCfg.AlEsperarDatoCabecera();
  if bPrimera then
    ShowMessageDiferido_fza(AAviso);
end;

function TGridPivoteVenta.DejarLineaACero(ADs: TDataSet;
  out ALinea: string): Double;
begin
  if ADs.State = dsInsert then
  begin
    Result := CampoFloat(ADs, FCfg.FieldCantidadPedida);
    PonerFloat(ADs, FCfg.FieldCantidadPedida, 0);
    ADs.Post;
  end
  else
  begin
    // El código ya estaba en el documento: se le sumaba una unidad.
    Result := 1;
    ADs.Cancel;
  end;
  ALinea := CampoTexto(ADs, FCfg.FieldLinea);
end;

procedure TGridPivoteVenta.DejarLineaEnEspera(const ALinea: string;
  AUnidades: Double; const AAviso: string);
var
  iClave: Int64;
begin
  if FModelo.ClaveDeLineaReal(ALinea, iClave) then
  begin
    DejarEnEspera(iClave, AUnidades +
      FModelo.ValorCantidadBanda(iClave, bpvPedida), AAviso);
    RecargarYPublicar;
  end;
end;

procedure TGridPivoteVenta.GrabarEnEspera(ALineaBase: Integer);
var
  oPar: TPair<Int64, Double>;
begin
  for oPar in FModelo.CantidadesEnEspera do
    if (ALineaBase = 0) or
       (LineaBaseDesdeClaveCelda(oPar.Key) = ALineaBase) then
    begin
      GrabarCantidadCelda(oPar.Key, oPar.Value, bpvPedida);
      FModelo.QuitarDeEspera(oPar.Key);
    end;
end;

procedure TGridPivoteVenta.ConfirmarCantidadesEnEspera;
begin
  if FModelo.HayEnEspera and not FEstado.GuardandoCantidad then
  begin
    try
      GrabarEnEspera(0);
    finally
      RecargarYPublicar;
    end;
  end;
end;

procedure TGridPivoteVenta.DescartarCantidadesEnEspera;
begin
  if FModelo.HayEnEspera then
  begin
    FModelo.VaciarEspera;
    RecargarYPublicar;
  end;
end;

function TGridPivoteVenta.HayCantidadesEnEspera: Boolean;
begin
  Result := FModelo.HayEnEspera;
end;

function TGridPivoteVenta.BorrarLineasGrupo(
  ALineaBase: Integer): Integer;
var
  oDs: TDataSet;
  aLineas: TArray<string>;
  i: Integer;
  bFiltrado: Boolean;
begin
  Result := 0;
  oDs := CdsLineas;
  if (oDs <> nil) and oDs.Active and (ALineaBase > 0) then
  begin
    // Lineas reales del grupo: una por talla (o la unica "sin talla").
    aLineas := FModelo.LineasRealesDeGrupo(ALineaBase);
    if Length(aLineas) > 0 then
    begin
      // Soltar la insercion vacia auto-anadida (o cualquier edicion a
      // medias) antes de mover el cursor por el dataset real.
      if oDs.State in dsEditModes then
        oDs.Cancel;
      bFiltrado := oDs.Filtered;
      oDs.DisableControls;
      PonerGuardando(True);
      try
        oDs.Filtered := False;
        // Una talla vinculada debe impedir el borrado del grupo
        // antes de que se retire la primera de sus líneas.
        if Assigned(FCfg.ValidarBorradoLinea) then
          for i := 0 to High(aLineas) do
            if oDs.Locate(FCfg.FieldLinea, aLineas[i], []) then
              FCfg.ValidarBorradoLinea(oDs);
        for i := 0 to High(aLineas) do
          if oDs.Locate(FCfg.FieldLinea, aLineas[i], []) then
          begin
            // Delete linea a linea (NO SQL directo): el BeforeDelete
            // del data module ajusta el stock pendiente por linea.
            oDs.Delete;
            Inc(Result);
          end;
        FModelo.QuitarGrupoDeEspera(ALineaBase);
      finally
        try
          oDs.Filtered := bFiltrado;
        finally
          PonerGuardando(False);
          oDs.EnableControls;
        end;
      end;
    end;
  end;
end;

function TGridPivoteVenta.DescartarFilaVacia: Boolean;
begin
  // La fila de alta 0000 no representa ningún grupo del documento.
  Result := FPresentacion.LineaBaseFocada = 0;
  if Result then
    DescartarAltaActual;
end;

function TGridPivoteVenta.BorrarGrupoActual: Integer;
begin
  Result := BorrarLineasGrupo(FPresentacion.LineaBaseFocada);
  if Result > 0 then
    RecargarYPublicar;
end;

function TGridPivoteVenta.DescartarAltaActual: Boolean;
var
  Base: Integer;
  Lineas: TArray<string>;
  Ds: TDataSet;
begin
  Base := FPresentacion.LineaBaseFocada;
  // FZ-ISSUE-2721. La primera fila 0000 también aparece sin pulsar
  // Añadir. Al salir del editor se volvería a validar el código rechazado.
  Result := (Base = 0) and (FPresentacion.AltaPendiente or
    FPresentacion.HayArticuloProvisional);
  // Esc solo descarta la fila 0000 o la última fila de color recién
  // abierta. Nunca elimina otras tallas ni cantidades pendientes.
  if (Base > 0) and (FAltaSinUnidades <> '') and
     not FModelo.HayEnEspera then
  begin
    Lineas := FModelo.LineasRealesDeGrupo(Base);
    Ds := CdsLineas;
    Result := (Length(Lineas) = 1) and Assigned(Ds) and
      (Ds.State = dsBrowse) and
      (ClaveDocumento + Lineas[0] = FAltaSinUnidades) and
      (CampoTexto(Ds, FCfg.FieldLinea) = Lineas[0]) and
      (CampoFloat(Ds, FCfg.FieldCantidadPedida) = 0);
  end;
  if Result then
  begin
    FConfig.View.Controller.EditingController.HideEdit(False);
    if Base > 0 then
      BorrarLineasGrupo(Base)
    else
    begin
      DescartarAltaConLote;
      FPresentacion.FinalizarAlta;
    end;
    FAltaSinUnidades := '';
    RecargarYPublicar;
  end;
end;

procedure TGridPivoteVenta.CancelarEdicionPendiente;
begin
  DescartarAltaConLote;
  FModelo.VaciarEspera;
  FPresentacion.FinalizarAlta;
  RecargarYPublicar;
end;

procedure TGridPivoteVenta.ConfirmarAltaConLote;
begin
  // Antes de una segunda lectura no reutilizar el alta pendiente ni
  // trasladar su lote al siguiente artículo.
  if HayAltaConLote then
  begin
    CdsLineas.Post;
    RecargarYPublicar;
  end;
end;

procedure TGridPivoteVenta.AnadirLineaNueva;
begin
  ConfirmarAltaConLote;
  FAltaSinUnidades := '';
  FPresentacion.IniciarAltaLinea;
end;

function TGridPivoteVenta.MarcarFilaAAlbaranar: Integer;
var
  aLineas: TArray<string>;
  oCampos: TCamposRecepcionFilaPivote;
begin
  aLineas := FModelo.LineasRealesDeGrupo(FPresentacion.LineaBaseFocada);
  oCampos.Linea := FCfg.FieldLinea;
  oCampos.Pedida := FCfg.FieldCantidadPedida;
  oCampos.Recibida := FCfg.FieldCantidadEntregada;
  oCampos.ARecibir := FCfg.FieldCantidadAAlbaranar;
  PonerGuardando(True);
  FPresentacion.RecargaSuspendida := True;
  try
    Result := MarcarPendientesFilaPivote(CdsLineas, oCampos, aLineas,
      FCfg.GuardarCantidadServicio);
  finally
    FPresentacion.RecargaSuspendida := False;
    PonerGuardando(False);
  end;
  RecargarYPublicar;
  FPresentacion.RefrescarSite;
end;

function TGridPivoteVenta.MarcarTodoAAlbaranar: Integer;
var
  oDs: TDataSet;
  rPend, rPedida, rEntregada: Double;
  bFiltrado: Boolean;
  sLineaFoco: string;
begin
  oDs := CdsLineas;
  if (oDs <> nil) and oDs.Active and
     (Assigned(FCfg.GuardarCantidadServicio) or
      (oDs.FindField(FCfg.FieldCantidadAAlbaranar) <> nil)) then
  begin
    Result := 0;
    if oDs.State in dsEditModes then
      oDs.Post;
    bFiltrado := oDs.Filtered;
    sLineaFoco := CampoTexto(oDs, FCfg.FieldLinea);
    oDs.DisableControls;
    try
      oDs.Filtered := False;
      oDs.First;
      while not oDs.Eof do
      begin
        rPedida := CampoFloat(oDs, FCfg.FieldCantidadPedida);
        rEntregada := CampoFloat(oDs, FCfg.FieldCantidadEntregada);
        rPend := PendienteBasePivoteVenta(rPedida, rEntregada);
        GrabarCantidadServicio(oDs, rPend);
        if rPend > 0 then
          Inc(Result);
        oDs.Next;
      end;
      oDs.Filtered := bFiltrado;
      if sLineaFoco <> '' then
        oDs.Locate(FCfg.FieldLinea, sLineaFoco, []);
    finally
      oDs.EnableControls;
    end;
    RecargarYPublicar;
  end
  else
  begin
    Result := FModelo.MarcarTodoAAlbaranarEnCache;
    FPresentacion.PublicarCantidadesPivot;
  end;
  FPresentacion.RefrescarSite;
end;

function TGridPivoteVenta.VolcarAAlbaranar(
  ALineas: TList<TPair<string, Currency>>;
  out AAlmacenComun: string; out AAlmacenUnico: Boolean): Integer;
begin
  Result := FModelo.VolcarAAlbaranar(ALineas, AAlmacenComun,
                                     AAlmacenUnico);
end;

procedure TGridPivoteVenta.LimpiarAAlbaranar;
var
  oDs: TDataSet;
  bFiltrado: Boolean;
  sLineaFoco: string;
begin
  FModelo.LimpiarAAlbaranarEnCache;
  oDs := CdsLineas;
  if (oDs <> nil) and oDs.Active and
     (Assigned(FCfg.GuardarCantidadServicio) or
      (oDs.FindField(FCfg.FieldCantidadAAlbaranar) <> nil)) then
  begin
    if oDs.State in dsEditModes then
      oDs.Post;
    bFiltrado := oDs.Filtered;
    sLineaFoco := CampoTexto(oDs, FCfg.FieldLinea);
    oDs.DisableControls;
    try
      oDs.Filtered := False;
      oDs.First;
      while not oDs.Eof do
      begin
        if CantidadServicio(oDs) <> 0 then
          GrabarCantidadServicio(oDs, 0);
        oDs.Next;
      end;
      oDs.Filtered := bFiltrado;
      if sLineaFoco <> '' then
        oDs.Locate(FCfg.FieldLinea, sLineaFoco, []);
    finally
      oDs.EnableControls;
    end;
    RecargarYPublicar;
  end
  else
    FPresentacion.PublicarCantidadesPivot;
  FPresentacion.RefrescarSite;
end;

function EsAtributoColor(
  const AAtributos: TArray<TArticuloAtributo>; AIndice: Integer): Boolean;
begin
  Result := (Length(AAtributos) > 1) and (AIndice = 0);
end;

// FZ-ISSUE-436: nombre del atributo que hace de «color» en el artículo
// (el eje de fila del pivote): «Aroma» en una variación Aroma y Medida.
function TGridPivoteVenta.AlRotuloEjeFila(
  const AArticulo: string): string;
var
  oLookup: IArticulosAtributosLookup;
  aAtribs: TArray<TArticuloAtributo>;
  i: Integer;
begin
  Result := '';
  oLookup := FConfig.LookupAtributos;
  if Assigned(oLookup) then
  begin
    aAtribs := oLookup.ObtenerAtributos(AArticulo);
    for i := High(aAtribs) downto 0 do
      if EsAtributoColor(aAtribs, i) then
        Result := TraducirRotuloAtributoVariacion(aAtribs[i].NombreAtributo);
  end;
end;

function IdValorSeleccionado(
  const AValores: TArray<TArticuloAtributoValor>;
  const AValor: string): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(AValores) do
    if SameText(AValores[i].Valor, AValor) then
      Result := AValores[i].IdValor;
end;

function SeleccionarValorHorizontal(
  const ASelector: IPresentacionAtributosSku;
  const ASelectorAnclado: ISelectorValorAtributoAnclado;
  const AAtributo: TArticuloAtributo;
  const AValores: TArray<TArticuloAtributoValor>;
  AEsTalla, AEsColor: Boolean;
  const AAnclaje: TAnclajeSelectorAtributo;
  out AValor: string): Boolean;
var
  aValoresTexto: TArray<string>;
  i: Integer;
begin
  Result := Length(AValores) > 0;
  AValor := '';
  if Result then
  begin
    if AEsTalla or (Length(AValores) = 1) then
      AValor := AValores[0].Valor
    else
    begin
      SetLength(aValoresTexto, Length(AValores));
      for i := 0 to High(AValores) do
        aValoresTexto[i] := AValores[i].Valor;
      if AEsColor and AAnclaje.Valido and
         Assigned(ASelectorAnclado) then
        Result := ASelectorAnclado.SeleccionarEn(
          AAtributo.NombreAtributo, aValoresTexto,
          AAnclaje, AValor)
      else
        Result := Assigned(ASelector) and ASelector.Seleccionar(
          AAtributo.NombreAtributo, aValoresTexto, AValor);
    end;
  end;
end;

function BuscarSkuSemillaCompatible(
  const ARepositorio: IRepositorioEdicionPivoteVenta;
  const AArticulo: string;
  const ATallas: TArray<TArticuloAtributoValor>;
  AColorAv: Integer): string;
var
  i: Integer;
begin
  Result := '';
  i := 0;
  while (i < Length(ATallas)) and (Result = '') do
  begin
    // Solo se usa con color y talla (bSoloColorTalla): sin pestañas.
    Result := ARepositorio.BuscarSkuActivoPorAtributos(
      AArticulo, ATallas[i].IdValor, AColorAv, 0);
    Inc(i);
  end;
end;

function TGridPivoteVenta.ElegirSkuHorizontal(
  const ACodArt: string): string;
var
  oLookup: IArticulosAtributosLookup;
  aAtribs: TArray<TArticuloAtributo>;
  aAvs: TArray<TArticuloAtributoValor>;
  aTallas: TArray<TArticuloAtributoValor>;
  oAnclajeColor: TAnclajeSelectorAtributo;
  sAvNuevo: string;
  i, iColorAv, j: Integer;
  bCancelado, bEsColor, bEsTalla, bSoloColorTalla,
    bTieneColor: Boolean;
begin
  // La talla es la dimensión de las columnas: se resuelve en silencio
  // una variante real compatible y nunca se pregunta en este modo.
  Result := '';
  oLookup := FConfig.LookupAtributos;
  if not Assigned(oLookup) then
    raise Exception.Create(SErrorLookupAtributosNoInyectado);
  try
    aAtribs := oLookup.ObtenerAtributos(ACodArt);
    bTieneColor := False;
    for i := 0 to High(aAtribs) do
      if EsAtributoColor(aAtribs, i) then
        bTieneColor := True;
    FPresentacion.MostrarColorProvisional(bTieneColor);
    if Length(aAtribs) = 0 then
      ShowMessage_fza(Format(SAvisoArticuloSinAtributos, [ACodArt]))
    else
    begin
      Result := ACodArt;
      bCancelado := False;
      bSoloColorTalla := True;
      iColorAv := 0;
      aTallas := nil;
      oAnclajeColor := Default(TAnclajeSelectorAtributo);
      FPresentacion.ObtenerAnclajeColor(oAnclajeColor);
      i := 0;
      while (i < Length(aAtribs)) and (not bCancelado) do
      begin
        // Solo AVs presentes en SKUs del articulo (no el conjunto).
        aAvs := oLookup.ObtenerAvsEnSkus(ACodArt, i + 1);
        bEsTalla := TModeloTallas.EsAtributoTalla(aAtribs, i);
        bEsColor := EsAtributoColor(aAtribs, i);
        bSoloColorTalla := bSoloColorTalla and
          (bEsTalla or bEsColor);
        if bEsTalla then
        begin
          SetLength(aTallas, Length(aAvs));
          for j := 0 to High(aAvs) do
            aTallas[j] := aAvs[j];
        end;
        // Los atributos no pivotados, como el color, siguen definiendo
        // el grupo horizontal y pueden necesitar selección.
        bCancelado := not SeleccionarValorHorizontal(
          FConfig.Servicios.Paleta,
          FConfig.Servicios.PaletaAnclada, aAtribs[i], aAvs,
          bEsTalla, bEsColor, oAnclajeColor, sAvNuevo);
        if not bCancelado then
        begin
          Result := Result + '/' + sAvNuevo;
          if bEsColor then
            iColorAv := IdValorSeleccionado(aAvs, sAvNuevo);
        end;
        Inc(i);
      end;
      if bCancelado then
        Result := ''
      else if bSoloColorTalla and (FRepositorio <> nil) and
              (Length(aTallas) > 0) then
        Result := BuscarSkuSemillaCompatible(
          FRepositorio, ACodArt, aTallas, iColorAv);
    end;
  finally
    FPresentacion.MostrarColorProvisional(False);
    oLookup := nil;
  end;
end;

function TGridPivoteVenta.ResolverEntrada(
  const AEntrada: string): Boolean;
begin
  Result := ResolverCodigo(AEntrada, True);
end;

function TGridPivoteVenta.ResolverEntradaConLote(const AEntrada: string;
  const AEscribirLote: TProc): Boolean;
begin
  Result := ResolverCodigo(AEntrada, True, AEscribirLote);
end;

function TGridPivoteVenta.ResolverCodigo(const AEntrada: string;
  AAvisarSiFalta: Boolean; const AEscribirLote: TProc): Boolean;
var
  oValidador: IArticulosValidador;
  oRes: TArtResolucionEntrada;
  oDs: TDataSet;
  sAviso, sSku, sLinea: string;
  rEnEspera, rPrecio: Double;
  bPrecio, bLineaVacia, bSeguir, bSemillaHorizontal: Boolean;
  bLineaPropia, bFilaRepetida: Boolean;
  LoteAlta: TLotePivoteVenta;
  Vista: TDataSet;
begin
  Result := False;
  FEstado.EntradaCancelada := False;
  if not PuedeResolverEntrada then
    FEstado.EntradaCancelada := True
  else if Trim(AEntrada) <> '' then
  begin
    ConfirmarAltaConLote;
    oValidador := FConfig.ValidadorArticulos;
    if not Assigned(oValidador) then
      raise Exception.Create(SErrorValidadorArticulosNoInyectado);
    try
      oRes := oValidador.Resolver(Trim(AEntrada));
    finally
      oValidador := nil;
    end;
    if oRes.Encontrado then
    begin
      bSeguir := True;
      bSemillaHorizontal := False;
      sSku := oRes.CodigoSku;
      if (sSku = '') and oRes.RequiereSku then
      begin
        // El artículo padre abre un grupo: la talla se resuelve en
        // silencio porque el usuario la introduce en sus columnas.
        FPresentacion.MostrarArticuloProvisional(
          oRes.CodigoArticulo);
        sSku := ElegirSkuHorizontal(oRes.CodigoArticulo);
        bSemillaHorizontal := sSku <> '';
        if sSku = '' then
        begin
          FPresentacion.MostrarArticuloProvisional('');
          FEstado.EntradaCancelada := True;
          bSeguir := False;
        end;
      end;
      if bSeguir then
      begin
        if sSku = '' then
          sSku := oRes.CodigoArticulo;
        rPrecio := 0;
        bPrecio := False;
        if Assigned(FConfig.ObtenerPrecioSku) then
        begin
          rPrecio := FConfig.ObtenerPrecioSku(oRes.CodigoArticulo,
                                              sSku);
          bPrecio := True;
        end;
        oDs := CdsLineas;
        // FZ-ISSUE-2692: la fila 0000 solo existe en la copia visual.
        // Leerla antes de cambiar de registro en las líneas reales.
        LoteAlta := Default(TLotePivoteVenta);
        if (FCfg.CampoLote <> '') and Assigned(FConfig.View) then
        begin
          Vista := FConfig.View.DataController.DataSet;
          if Assigned(Vista) and Vista.Active and
             (CampoTexto(Vista, FCfg.FieldLinea) = '0000') then
            LoteAlta := LeerLote(Vista);
        end;
        rEnEspera := 0;
        // Una asignación del lector pertenece a una única línea real.
        bLineaPropia := Assigned(AEscribirLote) or
          (FCfg.AnadirLineaNoAcumula and FPresentacion.AltaPendiente and
           (not bSemillaHorizontal or (FCfg.CampoLote <> '')));
        // FZ-ISSUE-2611: la fila nueva desaparecía sin decir que el
        // artículo ya tiene la suya.
        bFilaRepetida := not Assigned(AEscribirLote) and bSemillaHorizontal and
          FPresentacion.AltaPendiente and
          (not (oDs.State in dsEditModes)) and
          LocalizarFilaArticulo(oRes.CodigoArticulo, sSku, rPrecio,
            bPrecio, LoteAlta, sLinea);
        try
          if (not bFilaRepetida) and (not bLineaPropia) and
             LocalizarLineaSku(sSku, rPrecio, bPrecio, sLinea) then
          begin
            oDs.Filtered := False;
            if not bSemillaHorizontal then
            begin
              if not (oDs.State in dsEditModes) then
                oDs.Edit;
              PonerFloat(oDs, FCfg.FieldCantidadPedida,
                CampoFloat(oDs, FCfg.FieldCantidadPedida) + 1);
              oDs.Post;
            end;
          end
          else if not bFilaRepetida then
          begin
            if Assigned(FCfg.OnCrearLineaSku) then
            begin
              if oDs.Filtered then
                oDs.Filtered := False;
              bLineaVacia := (oDs.State = dsInsert) and
                (CampoTexto(oDs, FCfg.FieldArt) = '') and
                (CampoTexto(oDs, FCfg.FieldSku) = '');
              if not bLineaVacia then
                oDs.Append;
              // Algunos hosts completan y publican la linea dentro del
              // callback; los campos requeridos deben preceder a ese Post.
              PrepararLineaSku(oDs, oRes.CodigoArticulo, sSku);
              if Assigned(AEscribirLote) then
                AEscribirLote()
              else
                AplicarLote(oDs, LoteAlta);
              FCfg.OnCrearLineaSku(sSku);
              if oDs.State in dsEditModes then
              begin
                if bSemillaHorizontal then
                begin
                  // La fila enlazada sostiene el grupo hasta que se edita
                  // una talla; totales y movimientos ignoran cantidades
                  // cero.
                  PonerFloat(oDs, FCfg.FieldCantidadPedida, 0);
                  PonerFloat(oDs, FCfg.FieldCantidadEntregada, 0);
                  PonerFloat(oDs, FCfg.FieldCantidadAAlbaranar, 0);
                end;
                oDs.Post;
                // También el pedido sin lotes tiene una fila de color
                // provisional. Solo se marca la que acabamos de crear.
                if bSemillaHorizontal and
                   (CampoFloat(oDs, FCfg.FieldCantidadPedida) = 0) then
                  FAltaSinUnidades := ClaveDocumento +
                    CampoTexto(oDs, FCfg.FieldLinea);
              end;
            end;
          end;
        except
          // La línea se quedaba sin grabar en el editor y cada cambio de
          // foco volvía a leer el código y sumaba otra unidad
          // (FZ-ISSUE-2282).
          on E: EDatoCabeceraPendienteBBDD do
          begin
            if not Assigned(FCfg.AlEsperarDatoCabecera) or
               not (oDs.State in dsEditModes) then
              raise;
            sAviso := E.Message;
            rEnEspera := DejarLineaACero(oDs, sLinea);
          end;
          on E: ECampoObligatorioBBDD do
          begin
            if not EsCampoLote(E.NombreCampo) or (oDs.State <> dsInsert) then
              raise;
            // FZ-ISSUE-3128. El lector ya resolvió la unidad. Enlazar la
            // fila 0000 con el alta real hasta completar el lote o pulsar
            // Esc. El lector muestra el aviso y enfoca el dato que falta.
            if AAvisarSiFalta then
            begin
              FAltaConLote := ClaveDocumento + CampoTexto(oDs, FCfg.FieldSku);
              FPresentacion.MostrarAltaConLote;
              raise;
            end;
            oDs.Cancel;
            FEstado.EntradaCancelada := True;
            bSeguir := False;
            ShowMessageDiferido_fza(E.Message);
          end;
        end;
        if bSeguir then
        begin
          FPresentacion.FinalizarAlta;
          RecargarYPublicar;
          if rEnEspera > 0 then
            DejarLineaEnEspera(sLinea, rEnEspera, sAviso);
          if bFilaRepetida then
          begin
            FPresentacion.EnfocarLineaReal(sLinea);
            ShowMessageDiferido_fza(Format(SAvisoArticuloYaEnTallasHorizontal,
              [oRes.CodigoArticulo, sLinea]));
          end;
          Result := True;
        end;
      end;
    end
    else if AAvisarSiFalta then
      ShowMessage_fza(Format(SErrorArticuloSkuNoEncontrado,
                         [Trim(AEntrada)]));
  end;
end;

procedure TGridPivoteVenta.AlRecargar(Sender: TObject);
begin
  // Validar fuera del OnChange de la copia visual. Si falta otro dato,
  // mantener ambas filas enlazadas para que se pueda corregir.
  if FValidarLote and HayAltaConLote then
  begin
    FValidarLote := False;
    try
      CdsLineas.Post;
    except
      on E: ECampoObligatorioBBDD do
      begin
        if not EsCampoLote(E.NombreCampo) then
          raise;
        AvisarConLector_fza(E.Message, SReleerTrasPrecioPresupuesto);
      end;
      on E: EValidacionLoteDocumento do
        AvisarConLector_fza(E.Message, SReleerTrasPrecioPresupuesto);
    end;
  end;
  RecargarYPublicar;
end;

function TGridPivoteVenta.AlEditarCantidad(AClave: Int64;
  AValor: Double; ABanda: TBandaPivoteVenta): Boolean;
begin
  Result := True;
  if PuedeResolverEntrada then
  begin
    if (ABanda = bpvPedida) and (AValor < 0) and
       (FCfg.AvisoCantidadNegativa <> '') then
    begin
      ShowMessageDiferido_fza(FCfg.AvisoCantidadNegativa);
      Result := False;
    end
    else
    begin
      try
        Result := PersistirCantidadCelda(AClave, AValor, ABanda);
      except
        on E: EDatoCabeceraPendienteBBDD do
        begin
          if not Assigned(FCfg.AlEsperarDatoCabecera) or
             (ABanda <> bpvPedida) then
            raise;
          DejarEnEspera(AClave, AValor, E.Message);
        end;
        on E: ECampoObligatorioBBDD do
        begin
          // Recuperar la cantidad anterior para poder ir a la columna
          // que falta sin que el cambio de foco vuelva a intentar el Post.
          if not EsCampoLote(E.NombreCampo) then
            raise;
          ShowMessageDiferido_fza(E.Message);
          Result := False;
        end;
      end;
    end;
  end;
end;

function TGridPivoteVenta.AlResolverEntradaEditor(
  const AEntrada: string; out ATextoLinea: string;
  out ACancelada: Boolean): Boolean;
begin
  // El editor muestra el error con el código y conserva el foco.
  Result := ResolverCodigo(AEntrada, False);
  ACancelada := FEstado.EntradaCancelada;
  if ACancelada then
    ATextoLinea := ''
  else
    ATextoLinea := CampoTexto(CdsLineas, FCfg.FieldArt);
end;

function TGridPivoteVenta.AlBuscarArticulo: Boolean;
var
  sArticulo: string;
begin
  Result := False;
  sArticulo := '';
  if PuedeResolverEntrada then
  begin
    if Assigned(FCfg.OnElegirArticulo) then
      sArticulo := FCfg.OnElegirArticulo
    else if FRepositorio <> nil then
      FRepositorio.ElegirArticuloDesdeBusqueda(
        FConfig.AlmacenStock, sArticulo);
    if sArticulo <> '' then
      Result := ResolverEntrada(sArticulo);
  end;
end;

function TGridPivoteVenta.AlBorrarGrupo(ALineaBase: Integer): Integer;
begin
  Result := BorrarLineasGrupo(ALineaBase);
end;

procedure TGridPivoteVenta.AlLineaFocada(ALineaBase: Integer);
begin
  LocalizarLineaRealPivote(CdsLineas, FCfg.FieldLinea, ALineaBase);
end;

// Precio, IVA, almacen... tecleados sobre la fila de un grupo. La vista
// es una copia en memoria y cada talla es una linea real: el valor se
// escribe en todas ellas con Post linea a linea, para que el data module
// recalcule importes y totales como en el modo SKU (FZ-ISSUE-033).
procedure TGridPivoteVenta.AlEditarCampoHost(ALineaBase: Integer;
  const ACampo: string; const AValor: Variant);
var
  oDs: TDataSet;
  oCampo: TField;
  aLineas: TArray<string>;
  i: Integer;
  rPrecioAnterior: Double;
  bFiltrado: Boolean;
begin
  oDs := CdsLineas;
  if (ALineaBase = 0) and HayAltaConLote and
     not FEstado.GuardandoCantidad then
  begin
    oCampo := oDs.FindField(ACampo);
    if Assigned(oCampo) and not oCampo.ReadOnly then
    begin
      oCampo.Value := AValor;
      if EsCampoLote(ACampo) then
      begin
        FValidarLote := True;
        FPresentacion.ArmarRecarga;
      end;
    end;
  end
  else if (not FEstado.GuardandoCantidad) and (oDs <> nil) and
     oDs.Active and (ALineaBase > 0) then
  begin
    oCampo := oDs.FindField(ACampo);
    if (oCampo <> nil) and (not oCampo.ReadOnly) then
    begin
      aLineas := FModelo.LineasRealesDeGrupo(ALineaBase);
      if FPresentacion.EsInsercionVacia(oDs) then
        oDs.Cancel;
      bFiltrado := oDs.Filtered;
      oDs.DisableControls;
      PonerGuardando(True);
      FPresentacion.RecargaSuspendida := True;
      try
        oDs.Filtered := False;
        if Length(aLineas) = 0 then
        begin
          if LocalizarLineaRealPivote(oDs, FCfg.FieldLinea,
                                      ALineaBase) then
            aLineas := [CampoTexto(oDs, FCfg.FieldLinea)];
        end;
        for i := 0 to High(aLineas) do
          if oDs.Locate(FCfg.FieldLinea, aLineas[i], []) then
          begin
            rPrecioAnterior := CampoFloat(oDs, FCfg.FieldPrecioBase);
            oDs.Edit;
            try
              oCampo.Value := AValor;
              if SameText(ACampo, FCfg.FieldPrecioBase) or
                 (CampoFloat(oDs, FCfg.FieldPrecioBase) <>
                  rPrecioAnterior) then
                AnotarPrecioEscrito(aLineas[i]);
              oDs.Post;
            except
              if oDs.State in dsEditModes then
                oDs.Cancel;
              raise;
            end;
          end;
        LocalizarLineaRealPivote(oDs, FCfg.FieldLinea, ALineaBase);
      finally
        oDs.Filtered := bFiltrado;
        FPresentacion.RecargaSuspendida := False;
        PonerGuardando(False);
        oDs.EnableControls;
        // Una sola recarga al final: el precio forma parte de la clave
        // del grupo y los importes los recalcula el Post del documento.
        FPresentacion.ArmarRecarga;
      end;
    end;
  end;
end;

procedure TGridPivoteVenta.AlEntrarEdicion(Sender: TObject);
begin
  if Assigned(FOnEntrarEdicion) then
    FOnEntrarEdicion(Sender);
end;

procedure TGridPivoteVenta.AlSalirEdicion(Sender: TObject);
begin
  if Assigned(FOnSalirEdicion) then
    FOnSalirEdicion(Sender);
end;

end.
