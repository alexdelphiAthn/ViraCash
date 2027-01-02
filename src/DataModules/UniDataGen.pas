{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataGen                                                    }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module base de los mantenimientos (TdmBase).                         }
{    Provee unqryTablaG y servicios comunes (perfiles, GetOwnerForm) que       }
{    heredan los Mtos.                                                         }
{******************************************************************************}
unit UniDataGen;

interface

uses
  System.SysUtils, System.Classes, System.TypInfo, Data.DB, MemDS, DBAccess,
  Uni, inLibUser, inLibWin, inLibAnfitrionDatosIntf,
  inLibAuditoriaDatosIntf, inLibConexionesIntf, inLibContextoSesionIntf,
  inLibPerfilesUsuarioIntf, inLibParametrosIntf,
  inLibFotos, inLibUnidadesMedida, inLibInteraccionDatosIntf,
  inLibLogIntf, inLibMtoGenAplicacionIntf,
  UniDataTotalMaximoLinea;

type
  TRegistrosDocumento = record
    Datos: TDataSet;
    Tabla: string;
    Claves: TArray<string>;
    CamposNoComparados: TArray<string>;
    AntesGrabar: TDataSetNotifyEvent;
    DespuesGrabar: TDataSetNotifyEvent;
    ErrorGrabar: TDataSetErrorEvent;
    ValidandoPost: Boolean;
    TransaccionPropia: Boolean;
    ReleerTrasGrabar: Boolean;
    ProtegerInsercion: Boolean;
  end;
  PRegistrosDocumento = ^TRegistrosDocumento;

  // FZ-ISSUE-233: la linea vende AIncremento mas de lo que tenia y en el
  // almacén hay ADisponible (< AIncremento). El formulario puede pedir
  // confirmación y señalar el rechazo con EStockNoConfirmado.
  TComprobacionStockLineaEvent = procedure(const ASku, AAlmacen, ALote: string;
    ACantidad, AIncremento, ADisponible: Double) of object;

  TdmBase = class(
    TDataModule,
    IAnfitrionDatosDocumento,
    IProveedorAuditoriaDatos,
    IProveedorConexiones,
    IProveedorContextoSesion,
    IProveedorPerfilesUsuario,
    IProveedorParametros,
    IProveedorRegistroLog,
    IProveedorFotosArticulos,
    IProveedorUnidadesMedida
  )
    unqryTablaG: TUniQuery;
    unqryPerfiles: TUniQuery;
    dsPerfiles: TDataSource;
    procedure DataModuleCreate(Sender: TObject);
    procedure DataModuleDestroy(Sender: TObject);
    procedure unqryPerfilesBeforePost(DataSet: TDataSet);
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
    procedure unqryTablaGBeforeInsert(DataSet: TDataSet);
  private
    FAuditoriaDatos: IServicioAuditoriaDatos;
    FConexiones: IServicioConexiones;
    FContextoSesion: IContextoSesionAplicacion;
    FPerfilesLectura: ILectorPerfilesUsuario;
    FPerfilesEscritura: IEscritorPerfilesUsuario;
    FCachePerfiles: ICachePerfilesUsuario;
    FParametrosApp: IParametrosAplicacion;
    FParametrosCaja: IParametrosCaja;
    FRegistroLog: IRegistroLog;
    FFotosArticulos: TFotosArticulos;
    FUnidadesMedida: TUnidadesMedida;
    FSqlBaseBusquedaExterna: string;
    FTablaActualizableBusquedaExterna: string;
    FOnActivarFicha: TNotifyEvent;
    FOnNotificarMensaje: TNotificarMensajeDatosEvent;
    FOnComprobarStockLinea: TComprobacionStockLineaEvent;
    FOnConfirmarMensaje: TConfirmarMensajeDatosEvent;
    FConfirmandoBorrado: Boolean;
    FConfirmandoContador: Boolean;
    FConfirmandoPrecio: Boolean;
    FConfirmandoStockLote: Boolean;
    FBorradoConfirmado: Boolean;
    FBorradoTransaccionPropia: Boolean;
    FVigilanteTotalLinea: TVigilanteTotalMaximoLinea;
    FCabeceraDocumento: TRegistrosDocumento;
    FRellenandoAtributos: Boolean;
    FDetallesDocumento: TArray<TRegistrosDocumento>;
    FGuardasDocumentoInstaladas: Boolean;
    FClaveDocumentoDesactualizado: TArray<Variant>;
    FClaveUltimaLineaConfirmada: TArray<Variant>;
    function EsDocumentoActual(const AClave: TArray<Variant>): Boolean;
    function ClaveDocumentoActual: TArray<Variant>;
    procedure InstalarGuardaDocumento(var ARegistro: TRegistrosDocumento);
    function BuscarRegistroDocumento(ADatos: TDataSet): PRegistrosDocumento;
    procedure AntesGrabarDocumento(ADatos: TDataSet);
    procedure DespuesGrabarDocumento(ADatos: TDataSet);
    procedure ErrorGrabarDocumento(ADatos: TDataSet; E: EDatabaseError;
      var Accion: TDataAction);
    procedure ComprobarRegistroDocumento(
      const ARegistro: TRegistrosDocumento; AUsarOriginal: Boolean;
      AComparar: Boolean = True; AConexion: TUniConnection = nil);
    procedure ComprobarConsultaDiferidaDocumento(
      const ARegistro: TRegistrosDocumento);
    function GetCurrentForm: TComponent;
    function GetAuditoriaDatos: IServicioAuditoriaDatos;
    function GetConexiones: IServicioConexiones;
    function GetContextoSesion: IContextoSesionAplicacion;
    function GetIdentidadSesion: TIdentidadSesion;
    function GetUbicacionSesion: TUbicacionSesion;
    function GetPerfilesLectura: ILectorPerfilesUsuario;
    function GetServiciosPerfilesUsuario: TServiciosPerfilesUsuario;
    function GetParametrosApp: IParametrosAplicacion;
    function GetParametrosCaja: IParametrosCaja;
    function GetRegistroLog: IRegistroLog;
    function GetFotosArticulos: TFotosArticulos;
    function GetUnidadesMedida: TUnidadesMedida;
    function GetConexionPrincipal: TUniConnection;
    procedure SetCurrentForm(const Value: TComponent);
    procedure HeredarAuditoriaDatos(AOwner: TComponent);
    procedure HeredarConexiones(AOwner: TComponent);
    procedure HeredarContextoSesion(AOwner: TComponent);
    procedure HeredarPerfilesUsuario(AOwner: TComponent);
    procedure HeredarParametros(AOwner: TComponent);
    procedure HeredarRegistroLog(AOwner: TComponent);
    procedure HeredarFotosArticulos(AOwner: TComponent);
    procedure HeredarUnidadesMedida(AOwner: TComponent);
    procedure NotificarMensaje(const AMensaje: string;
      ASeveridad: TSeveridadMensajeDatos);
  protected
    // DataSource de la cabecera (dsTablaG del Mto), empujado por el
    // form via AsignarMaestroCabecera.
    FMaestroCabecera: TDataSource;
    procedure RevertirEscrituraDocumento(ADatos: TDataSet;
      AError: Exception);
    procedure ReconectarDocumento(const AClave: TArray<Variant>);
    function ExisteFila(const ASQL: string;
      const AValores: array of Variant): Boolean;
    procedure DoCreate; reintroduce; virtual;
    function GetOwnerForm<T: TComponent>: T;
    procedure ValidarPreciosVenta(ALinea: TDataSet; const ASufijo: string);
    procedure ConfirmarLineaSinPrecio(ALinea: TDataSet;
      const ASufijo: string);
    procedure ValidarPreciosCompra(ALinea: TDataSet; const ASufijo: string);
    procedure ValidarCantidadSinArticulo(ALinea: TDataSet;
      const ASufijo: string);
    function HasOwnerForm: Boolean;
    procedure ActualizarAuditoria(DataSet: TDataSet);
    procedure NotificarInformacion(const AMensaje: string);
    procedure NotificarAdvertencia(const AMensaje: string);
    procedure AvisarCambioTarifaConLineas(ALineas: TDataSet;
      const AAnterior, ANueva: string);
    procedure NotificarError(const AMensaje: string);
    function SolicitarConfirmacion(const AMensaje: string): Boolean;
    // La pantalla la muestra con «No» marcado: un Intro no borra.
    function SolicitarConfirmacionBorrado(const AMensaje: string): Boolean;
    procedure EjecutarContadorDocumento(AProcedimiento: TUniStoredProc);
    procedure ConfigurarCabeceraDocumento(const ATabla, AClaves: string;
      AReleerTrasGrabar: Boolean = False;
      AProtegerInsercion: Boolean = False;
      const ACamposNoComparados: TArray<string> = nil);
    procedure ConfigurarDetalleDocumento(ADatos: TDataSet;
      const ATabla, AClaves: string; AProtegerInsercion: Boolean = False);
    procedure ComprobarCabeceraDocumento(AConexion: TUniConnection);
    procedure ConfirmarStockLote(ALinea: TDataSet; const AAviso: string);
    function ConsultarSinBloquearDetalle(ADatos: TDataSet;
      const AConsultar: TProc): Boolean;
    function CabeceraBloqueadaPorEscrituraDetalle: Boolean; virtual;
    procedure AnotarGuardadoInmediatoLinea;
    procedure DespuesConfirmarGuardadoDocumento(ADatos: TDataSet); virtual;
    function GrabaCabeceraEnTransaccionExterna: Boolean;
    procedure RechazarDocumentoModificado;
    procedure ComprobarValoresRegistroDocumento(ALocal, AServidor: TDataSet;
      AUsarOriginal, AComparar: Boolean;
      const ACamposNoComparados: TArray<string> = nil);
    procedure ComprobarCambiosDiferidosDocumento(ADatos: TDataSet);
    procedure RefrescarDetallesNoEnlazados; virtual;
    // FZ-ISSUE-255: pide confirmación al grabar una línea cuyo total sube
    // por encima del máximo de la empresa de la sesión. Se llama al final
    // del DataModuleCreate, cuando ya están asignados los manejadores de
    // las líneas.
    procedure VigilarTotalMaximoLinea(ALineas: TUniQuery;
      const ACampoTotal: string);
    // Borrado de una cabecera de documento todo o nada (FZ-ISSUE-154):
    // el BeforeDelete abre la transacción en la conexión de unqryTablaG
    // antes de su primera escritura; AfterDelete la confirma y
    // OnDeleteError (o cualquier excepción del BeforeDelete) la revierte.
    procedure IniciarBorradoTransaccional;
    procedure RevertirBorradoTransaccional;
    procedure ConfirmarBorradoTransaccional(DataSet: TDataSet);
    procedure ErrorBorradoTransaccional(DataSet: TDataSet;
      E: EDatabaseError; var Action: TDataAction);
  public
    constructor Create(AOwner: TComponent); override;
    function CrearListaEmpresasCabecera: TDataSource;
    function CrearListaAlmacenesCabecera(
      AExcluirDepositos: Boolean = False;
      ARestringirUsuario: Boolean = False): TDataSource;
    // FZ-ISSUE-255: confirma un total de línea antes de que llegue al
    // dataset (matriz de tallas). True si no hay vigilancia.
    function ConfirmarTotalLineaPendiente(ATotalNuevo: Currency): Boolean;
    property CurrentForm: TComponent read GetCurrentForm write SetCurrentForm;
    property AuditoriaDatos: IServicioAuditoriaDatos
      read GetAuditoriaDatos;
    property Conexiones: IServicioConexiones read GetConexiones;
    property ContextoSesion: IContextoSesionAplicacion
      read GetContextoSesion;
    property IdentidadSesion: TIdentidadSesion
      read GetIdentidadSesion;
    function AlmacenAltaDocumento: string;
    property UbicacionSesion: TUbicacionSesion
      read GetUbicacionSesion;
    property PerfilesLectura: ILectorPerfilesUsuario
      read GetPerfilesLectura;
    property ParametrosApp: IParametrosAplicacion read GetParametrosApp;
    property ParametrosCaja: IParametrosCaja read GetParametrosCaja;
    property RegistroLog: IRegistroLog read GetRegistroLog;
    property FotosArticulos: TFotosArticulos read GetFotosArticulos;
    property UnidadesMedida: TUnidadesMedida read GetUnidadesMedida;
    property ConexionPrincipal: TUniConnection
      read GetConexionPrincipal;
    procedure AsignarAuditoriaDatos(
      const AAuditoriaDatos: IServicioAuditoriaDatos);
    procedure AsignarConexiones(
      const AConexiones: IServicioConexiones);
    procedure AsignarContextoSesion(
      const AContextoSesion: IContextoSesionAplicacion);
    procedure AsignarPerfilesUsuario(
      const AServicios: TServiciosPerfilesUsuario);
    procedure AsignarParametros(
      const AParametrosApp: IParametrosAplicacion;
      const AParametrosCaja: IParametrosCaja);
    procedure AsignarRegistroLog(
      const ARegistroLog: IRegistroLog);
    // El form empuja el DataSource de su cabecera (dsTablaG); el DM ya
    // no sube a buscarlo con GetOwnerForm. Cada TdmXxx sobreescribe
    // para cablear los MasterSource de sus detalles.
    procedure AsignarMaestroCabecera(ADataSource: TDataSource); virtual;
    function UsaCambiosDiferidos: Boolean; virtual;
    // Se están completando color y talla: no es un cambio del documento.
    property RellenandoAtributos: Boolean read FRellenandoAtributos;
    // Rellena los atributos de las líneas a partir de su SKU. El usuario no
    // ha tocado nada: si las líneas se graban con el documento, no quedan
    // como cambios pendientes (FZ-ISSUE-2349).
    procedure RellenarAtributosLineas(ALineas: TUniQuery;
      const ASufijo: string);
    procedure PrepararCambiosDocumento; virtual;
    procedure GrabarCambiosDocumento; virtual;
    procedure AplicarCambiosDiferidos; virtual;
    procedure ConfirmarCambiosDiferidos; virtual;
    procedure RestaurarCambiosDiferidos; virtual;
    // Tabla principal del documento, expuesta por el contrato
    // IAnfitrionDatosDocumento para que inLib* cablee sin conocer
    // TdmBase.
    function ObtenerTablaPrincipal: TDataSet;
    function TieneControlConcurrenciaDocumento: Boolean;
    function DocumentoActualDesactualizado: Boolean;
    function HayGuardadoInmediatoLinea: Boolean;
    procedure ReconocerGuardadoInmediatoLinea;
    procedure ComprobarCambiosConcurrentes;
    procedure CancelarCambiosDiferidosDocumento; virtual;
    function HayCambiosDiferidosDocumento: Boolean; virtual;
    procedure RefrescarTablaPrincipal;
    // Aviso al insertar en la tabla principal: el form suscrito activa
    // su pestania de ficha (antes el DM tocaba pcPantalla del form).
    property OnActivarFicha: TNotifyEvent
      read FOnActivarFicha write FOnActivarFicha;
    property OnNotificarMensaje: TNotificarMensajeDatosEvent
      read FOnNotificarMensaje write FOnNotificarMensaje;
    property OnComprobarStockLinea: TComprobacionStockLineaEvent
      read FOnComprobarStockLinea write FOnComprobarStockLinea;
    property OnConfirmarMensaje: TConfirmarMensajeDatosEvent
      read FOnConfirmarMensaje write FOnConfirmarMensaje;
    property ConfirmandoBorrado: Boolean read FConfirmandoBorrado;
    property ConfirmandoContador: Boolean read FConfirmandoContador;
    property ConfirmandoPrecio: Boolean read FConfirmandoPrecio;
    property ConfirmandoStockLote: Boolean read FConfirmandoStockLote;
    // La pantalla ya ha preguntado si se borra el registro.
    property BorradoConfirmado: Boolean
      read FBorradoConfirmado write FBorradoConfirmado;
    function CrearConexionTrabajo(
      AOwner: TComponent;
      AUso: TUsoConexionTrabajo
    ): TUniConnection;
    procedure ResetGridsProfile(sGrid, sForm, sPermisos:String);
    // Reasigna la conexion (TUniConnection) de todos los datasets/SQL del
    // data module a `NewConn`. Lo usa TfrmMtoGen tras crear el data module
    // para que cada pestaña use una conexion propia del pool en lugar de
    // la conexion principal compartida (asi dos tabs no se serializan).
    procedure ReasignarConexion(NewConn: TUniConnection);
    // Corta consultas/procedimientos UniDAC en curso antes de destruir el
    // mantenimiento. Se llama desde el hilo principal mientras la tarea BBDD
    // corre en background.
    procedure CancelarEjecucionActiva;
    procedure PrepararBusquedaExterna(
      const ACamposClave, AValoresClave: string);
    function RestaurarListaTrasBusquedaExterna: Boolean;
    function AplicarRestriccionUsuario(
      const AFiltro: string): Boolean;
    // Abre las queries detalle/lookup propias del Mto. Default no hace
    // nada; cada TdmXxx override para listar sus queries en el orden
    // adecuado. Lo invoca TfrmMtoGen.AbrirTablaPrincipalAsync DENTRO del
    // thread tras abrir unqryTablaG, asi todas las queries se abren en
    // background mientras la UI muestra el overlay y otros tabs siguen
    // interactivos. Antes esto ocurria sincrono en DataModuleCreate (y
    // congelaba la UI 21s en Articulos).
    procedure AbrirDetalles; virtual;
    // Reactiva los TDataSource y dispara cualquier AfterScroll que se
    // hubiera suprimido durante AbrirDetalles. Se invoca en MAIN thread
    // desde TfrmMtoGen.AbrirTablaPrincipalAsync. Cada Mto override para
    // recorrer sus DataSource concretos.
    procedure ReactivarControlesTrasAbrir; virtual;
  public
    FCurrentForm: TComponent;
    FoPerfilDic: TProfileDicc;
  end;

  // Referencia de clase del data module de documento; los formularios
  // la pasan a AsegurarDataModuleDocumento (movida desde
  // inLibColumnasDocumento en la Fase 2b).
  TClaseDataModuleDocumento = class of TdmBase;

// Reutiliza o crea el data module del documento validando su clase.
function AsegurarDataModuleDocumento(
  APropietario: TComponent; var ADataModule: TObject;
  AClaseDataModule: TClaseDataModuleDocumento): TdmBase;
function CrearConsultaBusquedaMtoGenUniDAC(
  AOwner: TComponent;
  AConexion: TUniConnection;
  const ASql: string): TDataSet;
function CrearCasoUsoGuardadoMtoGenUniDAC(
  AConexion: TUniConnection): ICasoUsoGuardadoMtoGen;
procedure CargarConfiguracionAltaRapidaMtoGenUniDAC(
  AConexion: TUniConnection;
  const ANombreTabla: string;
  out AConfiguracion: TConfiguracionAltaRapidaMtoGen);
function EjecutarAltaRapidaMtoGenUniDAC(
  AConexion: TUniConnection;
  AConexionContadores: TUniConnection;
  const AConfiguracion: TConfiguracionAltaRapidaMtoGen;
  const ACodigo, ADescripcion, AUsuario: string;
  const AAuditoria: IServicioAuditoriaDatos): TResultadoAltaRapidaMtoGen;

//var
//  dmBase: TdmBase;

implementation

{%CLASSGROUP 'Vcl.Controls.TControl'}

uses
  Vcl.Forms, System.Variants, System.DateUtils, System.StrUtils,
  Datasnap.DBClient, Datasnap.Provider, CRAccess,
  UniDataAlmacenesEmpresaRepositorio, inLibErroresBBDD,
  inLibLineaSku, UniDataArticulosAtributosRepositorio,
  inLibMsgComun, inLibMsgCompras, inLibMsgFacturas, inLibMsgVentas,
  inLibMsgPresupuestos, inLibMsgTrazabilidad,
  inLibRegistroLogNulo,
  inLibDatasets, inLibFiltroUsuario, inLibMtoGenAplicacion,
  inLibPrestaShopColaSenal,
  UniDataValoresAutomaticosRepositorio;

{$R *.dfm}

type
  TUnidadTrabajoMtoGenUniDAC = class(
    TInterfacedObject,
    IUnidadTrabajoMtoGen)
  private
    FConexion: TUniConnection;
  public
    constructor Create(AConexion: TUniConnection);
    function EstaActiva: Boolean;
    procedure Iniciar;
    procedure Confirmar;
    procedure Revertir;
  end;

constructor TUnidadTrabajoMtoGenUniDAC.Create(AConexion: TUniConnection);
begin
  if AConexion = nil then
    raise EArgumentNilException.Create('AConexion');
  inherited Create;
  FConexion := AConexion;
end;

function TUnidadTrabajoMtoGenUniDAC.EstaActiva: Boolean;
begin
  Result := FConexion.InTransaction;
end;

procedure TUnidadTrabajoMtoGenUniDAC.Iniciar;
begin
  FConexion.StartTransaction;
end;

procedure TUnidadTrabajoMtoGenUniDAC.Confirmar;
begin
  FConexion.Commit;
  SolicitarProcesadoPrestaShop;
end;

procedure TUnidadTrabajoMtoGenUniDAC.Revertir;
begin
  FConexion.Rollback;
end;

function CrearCasoUsoGuardadoMtoGenUniDAC(
  AConexion: TUniConnection): ICasoUsoGuardadoMtoGen;
begin
  Result := CrearCasoUsoGuardadoMtoGen(
    TUnidadTrabajoMtoGenUniDAC.Create(AConexion));
end;

function CrearConsultaBusquedaMtoGenUniDAC(
  AOwner: TComponent;
  AConexion: TUniConnection;
  const ASql: string): TDataSet;
var
  oConsulta: TUniQuery;
begin
  if AConexion = nil then
    raise EArgumentNilException.Create('AConexion');
  oConsulta := TUniQuery.Create(AOwner);
  oConsulta.Connection := AConexion;
  oConsulta.SQL.Text := ASql;
  Result := oConsulta;
end;

function ProcesarValorAltaRapidaMtoGen(
  const AValor, ATipo: string): Variant;
begin
  if SameText(ATipo, 'INTEGER') then
    Result := StrToIntDef(AValor, 0)
  else if SameText(ATipo, 'FLOAT') then
    Result := StrToFloatDef(AValor, 0.0)
  else if SameText(ATipo, 'BOOLEAN') then
    Result := SameText(AValor, 'TRUE') or (AValor = '1')
  else
    Result := AValor;
end;

procedure CargarConfiguracionAltaRapidaMtoGenUniDAC(
  AConexion: TUniConnection;
  const ANombreTabla: string;
  out AConfiguracion: TConfiguracionAltaRapidaMtoGen);
var
  oConsulta: TUniQuery;
  iIndice: Integer;
begin
  if AConexion = nil then
    raise EArgumentNilException.Create('AConexion');
  AConfiguracion := Default(TConfiguracionAltaRapidaMtoGen);
  AConfiguracion.Tabla := ANombreTabla;
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := AConexion;
    oConsulta.SQL.Text :=
      'SELECT CAMPO_OBJETIVO_DEF_VD, VALOR_DEF_VD, ' +
      'TIPO_DATO_DEF_VD, VALORES_POSIBLES_DEF_VD ' +
      'FROM fza_gen_defaults ' +
      'WHERE TABLA_OBJETIVO_DEF_VD = :Tabla';
    oConsulta.ParamByName('Tabla').AsString := ANombreTabla;
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      iIndice := Length(AConfiguracion.Valores);
      SetLength(AConfiguracion.Valores, iIndice + 1);
      AConfiguracion.Valores[iIndice].Campo :=
        oConsulta.FieldByName('CAMPO_OBJETIVO_DEF_VD').AsString;
      AConfiguracion.Valores[iIndice].Valor :=
        ProcesarValorAltaRapidaMtoGen(
          oConsulta.FieldByName('VALOR_DEF_VD').AsString,
          oConsulta.FieldByName('TIPO_DATO_DEF_VD').AsString);
      AConfiguracion.Valores[iIndice].Opciones :=
        oConsulta.FieldByName('VALORES_POSIBLES_DEF_VD').AsString;
      oConsulta.Next;
    end;
    oConsulta.Close;
    oConsulta.SQL.Text :=
      'SELECT TIPO_DOC_CON FROM fza_contadores ' +
      'WHERE TABLAORIGEN_CONTADOR = :Tabla AND SERIE_CON = ''-''';
    oConsulta.ParamByName('Tabla').AsString := ANombreTabla;
    oConsulta.Open;
    if not oConsulta.IsEmpty then
      AConfiguracion.TipoDocumentoContador :=
        oConsulta.FieldByName('TIPO_DOC_CON').AsString;
  finally
    oConsulta.Free;
  end;
end;

function EjecutarAltaRapidaMtoGenUniDAC(
  AConexion: TUniConnection;
  AConexionContadores: TUniConnection;
  const AConfiguracion: TConfiguracionAltaRapidaMtoGen;
  const ACodigo, ADescripcion, AUsuario: string;
  const AAuditoria: IServicioAuditoriaDatos): TResultadoAltaRapidaMtoGen;
var
  oConsulta: TUniQuery;
  sCodigoFinal: string;
  i: Integer;
  bTransaccionPropia: Boolean;
begin
  if AConexion = nil then
    raise EArgumentNilException.Create('AConexion');
  Result := Default(TResultadoAltaRapidaMtoGen);
  sCodigoFinal := ACodigo;
  oConsulta := TUniQuery.Create(nil);
  bTransaccionPropia := not AConexion.InTransaction;
  try
    try
      oConsulta.Connection := AConexion;
      if bTransaccionPropia then
        AConexion.StartTransaction;
      if ((Trim(sCodigoFinal) = '0') or
          (Trim(sCodigoFinal) = '')) and
         (AConfiguracion.TipoDocumentoContador <> '') then
      begin
        sCodigoFinal := ObtenerSiguienteContador(
          AConexionContadores,
          AConfiguracion.TipoDocumentoContador,
          AUsuario);
        if sCodigoFinal = '' then
          raise Exception.Create(SErrorContadorAutomaticoBusqueda);
      end;
      oConsulta.SQL.Text := 'SELECT * FROM ' + AConfiguracion.Tabla +
        ' WHERE 1=0';
      oConsulta.Open;
      oConsulta.Insert;
      if oConsulta.FindField(AConfiguracion.CampoCodigo) <> nil then
        oConsulta.FieldByName(
          AConfiguracion.CampoCodigo).AsString := sCodigoFinal;
      if oConsulta.FindField(AConfiguracion.CampoDescripcion) <> nil then
        oConsulta.FieldByName(
          AConfiguracion.CampoDescripcion).AsString := ADescripcion;
      for i := 0 to High(AConfiguracion.Valores) do
      begin
        if oConsulta.FindField(AConfiguracion.Valores[i].Campo) <> nil then
          oConsulta.FieldByName(
            AConfiguracion.Valores[i].Campo).Value :=
            AConfiguracion.Valores[i].Valor;
      end;
      if AAuditoria <> nil then
        AAuditoria.Actualizar(oConsulta);
      oConsulta.Post;
      if bTransaccionPropia then
        AConexion.Commit;
      Result.Exito := True;
      Result.Codigo := sCodigoFinal;
    except
      on E: Exception do
      begin
        if bTransaccionPropia and AConexion.InTransaction then
          AConexion.Rollback;
        if oConsulta.State in [dsInsert, dsEdit] then
          oConsulta.Cancel;
        Result.Error := E.Message;
      end;
    end;
  finally
    oConsulta.Free;
  end;
end;

constructor TdmBase.Create(AOwner: TComponent);
begin
  HeredarAuditoriaDatos(AOwner);
  HeredarConexiones(AOwner);
  HeredarContextoSesion(AOwner);
  HeredarPerfilesUsuario(AOwner);
  HeredarParametros(AOwner);
  HeredarRegistroLog(AOwner);
  HeredarFotosArticulos(AOwner);
  HeredarUnidadesMedida(AOwner);
  inherited Create(AOwner);
end;

procedure TdmBase.HeredarAuditoriaDatos(AOwner: TComponent);
var
  Proveedor: IProveedorAuditoriaDatos;
begin
  FAuditoriaDatos := nil;
  if Supports(AOwner, IProveedorAuditoriaDatos, Proveedor) then
    FAuditoriaDatos := Proveedor.AuditoriaDatos;
  if not Assigned(FAuditoriaDatos) and
     Assigned(Application.MainForm) and
     (Application.MainForm <> AOwner) and
     Supports(
       Application.MainForm,
       IProveedorAuditoriaDatos,
       Proveedor) then
    FAuditoriaDatos := Proveedor.AuditoriaDatos;
end;

procedure TdmBase.HeredarConexiones(AOwner: TComponent);
var
  Proveedor: IProveedorConexiones;
begin
  FConexiones := nil;
  if Supports(AOwner, IProveedorConexiones, Proveedor) then
    FConexiones := Proveedor.Conexiones;
  if not Assigned(FConexiones) and
     Assigned(Application.MainForm) and
     (Application.MainForm <> AOwner) and
     Supports(
       Application.MainForm,
       IProveedorConexiones,
       Proveedor) then
    FConexiones := Proveedor.Conexiones;
end;

procedure TdmBase.HeredarContextoSesion(AOwner: TComponent);
var
  Proveedor: IProveedorContextoSesion;
begin
  FContextoSesion := nil;
  if Supports(AOwner, IProveedorContextoSesion, Proveedor) then
    FContextoSesion := Proveedor.ContextoSesion;
  if not Assigned(FContextoSesion) and
     Assigned(Application.MainForm) and
     (Application.MainForm <> AOwner) and
     Supports(
       Application.MainForm,
       IProveedorContextoSesion,
       Proveedor) then
    FContextoSesion := Proveedor.ContextoSesion;
end;

procedure TdmBase.HeredarPerfilesUsuario(AOwner: TComponent);
var
  Proveedor: IProveedorPerfilesUsuario;
  Servicios: TServiciosPerfilesUsuario;
begin
  FPerfilesLectura := nil;
  FPerfilesEscritura := nil;
  FCachePerfiles := nil;
  if Supports(AOwner, IProveedorPerfilesUsuario, Proveedor) then
  begin
    Servicios := Proveedor.ServiciosPerfilesUsuario;
    FPerfilesLectura := Servicios.Lectura;
    FPerfilesEscritura := Servicios.Escritura;
    FCachePerfiles := Servicios.Cache;
  end;
  if not Assigned(FPerfilesLectura) and
     Assigned(Application.MainForm) and
     (Application.MainForm <> AOwner) and
     Supports(
       Application.MainForm,
       IProveedorPerfilesUsuario,
       Proveedor) then
  begin
    Servicios := Proveedor.ServiciosPerfilesUsuario;
    FPerfilesLectura := Servicios.Lectura;
    FPerfilesEscritura := Servicios.Escritura;
    FCachePerfiles := Servicios.Cache;
  end;
end;

procedure TdmBase.HeredarParametros(AOwner: TComponent);
var
  Proveedor: IProveedorParametros;
begin
  FParametrosApp := nil;
  FParametrosCaja := nil;
  if Supports(AOwner, IProveedorParametros, Proveedor) then
  begin
    FParametrosApp := Proveedor.ParametrosApp;
    FParametrosCaja := Proveedor.ParametrosCaja;
  end;
  if (not Assigned(FParametrosApp) or
      not Assigned(FParametrosCaja)) and
     Assigned(Application.MainForm) and
     (Application.MainForm <> AOwner) and
     Supports(
       Application.MainForm,
       IProveedorParametros,
       Proveedor) then
  begin
    FParametrosApp := Proveedor.ParametrosApp;
    FParametrosCaja := Proveedor.ParametrosCaja;
  end;
end;

procedure TdmBase.HeredarRegistroLog(AOwner: TComponent);
var
  Proveedor: IProveedorRegistroLog;
begin
  FRegistroLog := nil;
  if Supports(AOwner, IProveedorRegistroLog, Proveedor) then
    FRegistroLog := Proveedor.RegistroLog;
  if not Assigned(FRegistroLog) and
     Assigned(Application.MainForm) and
     (Application.MainForm <> AOwner) and
     Supports(
       Application.MainForm,
       IProveedorRegistroLog,
       Proveedor) then
    FRegistroLog := Proveedor.RegistroLog;
  if not Assigned(FRegistroLog) then
    FRegistroLog := CrearRegistroLogNulo;
end;

procedure TdmBase.AsignarAuditoriaDatos(
  const AAuditoriaDatos: IServicioAuditoriaDatos);
begin
  FAuditoriaDatos := AAuditoriaDatos;
end;

function TdmBase.GetAuditoriaDatos: IServicioAuditoriaDatos;
begin
  Result := FAuditoriaDatos;
end;

procedure TdmBase.AsignarConexiones(
  const AConexiones: IServicioConexiones);
begin
  FConexiones := AConexiones;
end;

function TdmBase.GetConexiones: IServicioConexiones;
begin
  Result := FConexiones;
end;

procedure TdmBase.AsignarContextoSesion(
  const AContextoSesion: IContextoSesionAplicacion);
begin
  FContextoSesion := AContextoSesion;
end;

procedure TdmBase.AsignarPerfilesUsuario(
  const AServicios: TServiciosPerfilesUsuario);
begin
  FPerfilesLectura := AServicios.Lectura;
  FPerfilesEscritura := AServicios.Escritura;
  FCachePerfiles := AServicios.Cache;
end;

procedure TdmBase.AsignarParametros(
  const AParametrosApp: IParametrosAplicacion;
  const AParametrosCaja: IParametrosCaja);
begin
  FParametrosApp := AParametrosApp;
  FParametrosCaja := AParametrosCaja;
end;

procedure TdmBase.AsignarRegistroLog(
  const ARegistroLog: IRegistroLog);
begin
  if Assigned(ARegistroLog) then
    FRegistroLog := ARegistroLog
  else
    FRegistroLog := CrearRegistroLogNulo;
end;

function TdmBase.GetContextoSesion: IContextoSesionAplicacion;
begin
  Result := FContextoSesion;
end;

function TdmBase.GetIdentidadSesion: TIdentidadSesion;
begin
  if not Assigned(FContextoSesion) then
    raise Exception.Create(SErrorContextoSesionModuloDatosNoConfigurado);
  Result := FContextoSesion.Identidad;
end;

function TdmBase.GetUbicacionSesion: TUbicacionSesion;
begin
  if not Assigned(FContextoSesion) then
    raise Exception.Create(SErrorContextoSesionModuloDatosNoConfigurado);
  Result := FContextoSesion.Ubicacion;
end;

function PrecioNegativo(ALinea: TDataSet; const ACampo: string): Boolean;
begin
  Result := ALinea.FieldByName(ACampo).AsFloat < 0;
end;

// Una devolución cambia el signo de las unidades, nunca el del precio.
// Comprobar ambos precios antes de que la tarifa recalcule el otro.
procedure TdmBase.ValidarPreciosVenta(ALinea: TDataSet; const ASufijo: string);
var
  Porcentaje, Importe, Salida: Double;
begin
  if PrecioNegativo(ALinea, 'PRECIO_SALIDA_' + ASufijo) or
     PrecioNegativo(ALinea, 'PRECIO_VENTA_SIVA_ARTICULO_' + ASufijo) or
     PrecioNegativo(ALinea, 'PRECIO_VENTA_CIVA_ARTICULO_' + ASufijo) then
    raise EValidacionBBDD.Create(SErrorPrecioFacturaNegativo);
  Porcentaje := ALinea.FieldByName('PORCENTAJE_DTO_' + ASufijo).AsFloat;
  if (Porcentaje < 0) or (Porcentaje > 100) then
    raise EValidacionBBDD.Create(SErrorPorcentajeDescuentoVenta);
  // Tras un error de edición puede quedar un importe sin porcentaje.
  Importe := ALinea.FieldByName('PRECIO_DTO_' + ASufijo).AsFloat;
  Salida := ALinea.FieldByName('PRECIO_SALIDA_' + ASufijo).AsFloat;
  if (Importe < 0) or (Importe > Salida) then
    raise EValidacionBBDD.Create(SErrorImporteDescuentoVenta);
  // Mantener la pregunta del presupuesto. En los demás documentos
  // distinguir la falta de precio de una rebaja explícita del 100 %.
  if (ASufijo = 'PRELIN') or
     (Assigned(FOnConfirmarMensaje) and (Salida = 0) and (Porcentaje = 0)
      and (Trim(ALinea.FieldByName('CODIGO_ART_' + ASufijo).AsString) <> ''))
  then
    ConfirmarLineaSinPrecio(ALinea, ASufijo);
end;

procedure TdmBase.ConfirmarLineaSinPrecio(ALinea: TDataSet;
  const ASufijo: string);
var
  Cabecera, Descripcion: string;
begin
  Cabecera := Copy(ASufijo, 1, Length(ASufijo) - Length('LIN'));
  if (ALinea.FieldByName('CANTIDAD_' + ASufijo).AsFloat <> 0) and
     (ALinea.FieldByName(
       'PRECIO_VENTA_SIVA_ARTICULO_' + ASufijo).AsCurrency = 0) and
     (ALinea.FieldByName(
       'PRECIO_VENTA_CIVA_ARTICULO_' + ASufijo).AsCurrency = 0) and
     ((Trim(ALinea.FieldByName('CODIGO_TAR_' + ASufijo).AsString) <> '') or
      (Trim(unqryTablaG.FieldByName(
        'TARIFA_ARTICULO_CLIENTE_' + Cabecera).AsString) <> '')) then
  begin
    Descripcion := ALinea.FieldByName(
      'DESCRIPCION_ARTICULO_' + ASufijo).AsString;
    FConfirmandoPrecio := True;
    try
      if not SolicitarConfirmacion(Format(SPresupuestoSinPrecio,
        [Descripcion])) then
      begin
        // Retirar el alta o restaurar la línea que se estaba editando.
        ALinea.Cancel;
        raise EPrecioNoConfirmado.Create('');
      end;
      if not (ALinea.State in dsEditModes) then
        Abort;
    finally
      FConfirmandoPrecio := False;
    end;
  end;
end;

procedure TdmBase.ValidarPreciosCompra(ALinea: TDataSet; const ASufijo: string);
begin
  if PrecioNegativo(ALinea, 'PRECIO_COMPRA_SIVA_ARTICULO_' + ASufijo) or
     PrecioNegativo(ALinea, 'PRECIO_COMPRA_CIVA_ARTICULO_' + ASufijo) then
    raise EValidacionBBDD.Create(SErrorPrecioNegativoFacturaCompra);
end;

procedure TdmBase.ValidarCantidadSinArticulo(ALinea: TDataSet;
  const ASufijo: string);
var
  Cantidad: TField;
begin
  // La fila de espera del lector nace con una unidad. Con otra
  // cantidad es una línea empezada y se debe poder corregir.
  Cantidad := ALinea.FieldByName('CANTIDAD_' + ASufijo);
  if not Cantidad.IsNull and (Cantidad.AsFloat <> 1) then
    raise ECampoObligatorioBBDD.Create('CODIGO_ART_' + ASufijo,
      SArticuloNecesarioFacturaCompra);
end;

function TdmBase.AlmacenAltaDocumento: string;
var
  Proveedor: IProveedorUbicacionVisible;
  Sesion, Visible: TUbicacionSesion;
begin
  // Caja puede cambiar de tienda sin cambiar la sesión. Consultar en
  // cada alta, incluso si el mantenimiento ya estaba abierto.
  Sesion := UbicacionSesion;
  Result := Trim(Sesion.Almacen);
  if Supports(Owner, IProveedorUbicacionVisible, Proveedor) or
     Supports(Application.MainForm, IProveedorUbicacionVisible,
       Proveedor) then
  begin
    Visible := Proveedor.UbicacionVisible;
    if (Trim(Visible.Almacen) <> '') and
       SameText(Trim(Visible.Empresa), Trim(Sesion.Empresa)) then
      Result := Trim(Visible.Almacen);
  end;
end;

function TdmBase.GetPerfilesLectura: ILectorPerfilesUsuario;
begin
  Result := FPerfilesLectura;
end;

procedure TdmBase.HeredarFotosArticulos(AOwner: TComponent);
var
  Proveedor: IProveedorFotosArticulos;
begin
  FFotosArticulos := nil;
  if Supports(AOwner, IProveedorFotosArticulos, Proveedor) then
    FFotosArticulos := Proveedor.FotosArticulos;
  if not Assigned(FFotosArticulos) and
     Assigned(Application.MainForm) and
     (Application.MainForm <> AOwner) and
     Supports(
       Application.MainForm,
       IProveedorFotosArticulos,
       Proveedor) then
    FFotosArticulos := Proveedor.FotosArticulos;
end;

procedure TdmBase.HeredarUnidadesMedida(AOwner: TComponent);
var
  Proveedor: IProveedorUnidadesMedida;
begin
  FUnidadesMedida := nil;
  if Supports(AOwner, IProveedorUnidadesMedida, Proveedor) then
    FUnidadesMedida := Proveedor.UnidadesMedida;
  if not Assigned(FUnidadesMedida) and
     Assigned(Application.MainForm) and
     (Application.MainForm <> AOwner) and
     Supports(
       Application.MainForm,
       IProveedorUnidadesMedida,
       Proveedor) then
    FUnidadesMedida := Proveedor.UnidadesMedida;
end;

function TdmBase.GetServiciosPerfilesUsuario:
  TServiciosPerfilesUsuario;
begin
  Result := CrearServiciosPerfilesUsuario(
    FPerfilesLectura,
    FPerfilesEscritura,
    FCachePerfiles);
end;

function TdmBase.GetParametrosApp: IParametrosAplicacion;
begin
  Result := FParametrosApp;
end;

function TdmBase.GetParametrosCaja: IParametrosCaja;
begin
  Result := FParametrosCaja;
end;

function TdmBase.GetRegistroLog: IRegistroLog;
begin
  Result := FRegistroLog;
end;

function TdmBase.GetFotosArticulos: TFotosArticulos;
begin
  Result := FFotosArticulos;
end;

function TdmBase.GetUnidadesMedida: TUnidadesMedida;
begin
  Result := FUnidadesMedida;
end;

function TdmBase.CrearListaEmpresasCabecera: TDataSource;
var
  Consulta: TUniQuery;
begin
  Result := TDataSource.Create(Self);
  Consulta := TUniQuery.Create(Result);
  Consulta.Connection := ConexionPrincipal;
  Consulta.ReadOnly := True;
  Consulta.SQL.Text :=
    'SELECT CODIGO_EMP_EMP, ' +
    '       CONCAT_WS('' - '', CODIGO_EMP_EMP, ' +
    '         NULLIF(TRIM(RAZON_SOCIAL_EMP), '''')) AS TEXTO_EMPRESA ' +
    'FROM fza_empresas ORDER BY CODIGO_EMP_EMP';
  Consulta.Open;
  Result.DataSet := Consulta;
end;

function TdmBase.CrearListaAlmacenesCabecera(
  AExcluirDepositos, ARestringirUsuario: Boolean): TDataSource;
var
  Consulta: TUniQuery;
begin
  // La cabecera permite cambiar de emisor. Las líneas siguen usando
  // sus listas propias, limitadas a la empresa y sus compartidos.
  Result := TDataSource.Create(Self);
  Consulta := TUniQuery.Create(Result);
  Consulta.Connection := ConexionPrincipal;
  Consulta.ReadOnly := True;
  Consulta.SQL.Text :=
    'SELECT A.CODIGO_ALM_ALM, A.CODIGO_EMP_ALM, ' +
    '       CONCAT_WS('' - '', A.CODIGO_ALM_ALM, ' +
    '         NULLIF(TRIM(A.NOMBRE_ALM_ALM), '''')) AS TEXTO_ALMACEN, ' +
    '       CONCAT_WS('' - '', A.CODIGO_EMP_ALM, ' +
    '         NULLIF(TRIM(E.RAZON_SOCIAL_EMP), '''')) AS TEXTO_EMPRESA ' +
    'FROM fza_almacenes A ' +
    'LEFT JOIN fza_empresas E ON E.CODIGO_EMP_EMP = A.CODIGO_EMP_ALM ' +
    'WHERE A.ESACTIVO_ALM = ''S'' ' +
    '  AND COALESCE(A.TIPO_USO_ALM, '''') NOT IN (''TRÁNSITO'', ''TRANSITO'')';
  if AExcluirDepositos then
    Consulta.SQL.Add('AND UPPER(TRIM(COALESCE(A.TIPO_USO_ALM, ''''))) ' +
      'NOT IN (''DEPÓSITO'', ''DEPOSITO'')');
  if ARestringirUsuario then
    Consulta.SQL.Add(SqlFiltroEmpAlmCaja(ContextoSesion, ParametrosApp,
      'A.CODIGO_EMP_ALM', 'A.CODIGO_ALM_ALM', ''));
  Consulta.SQL.Add('ORDER BY COALESCE(A.ORDEN_ALM, 2147483647), ' +
    'A.CODIGO_ALM_ALM');
  Consulta.Open;
  Result.DataSet := Consulta;
end;

function TdmBase.GetConexionPrincipal: TUniConnection;
begin
  Result := nil;
  if Assigned(FConexiones) then
    Result := FConexiones.ConexionPrincipal;
  if not Assigned(Result) and
     not (csDesigning in ComponentState) then
    raise Exception.Create(SErrorServicioConexionesDatosNoConfigurado);
end;

function TdmBase.CrearConexionTrabajo(
  AOwner: TComponent;
  AUso: TUsoConexionTrabajo): TUniConnection;
begin
  if not Assigned(FConexiones) then
    raise Exception.Create(SErrorServicioConexionesDatosNoConfigurado);
  Result := FConexiones.CrearConexion(AOwner, AUso);
end;

procedure TdmBase.ActualizarAuditoria(DataSet: TDataSet);
begin
  if Assigned(FAuditoriaDatos) then
    FAuditoriaDatos.Actualizar(DataSet)
  else if not (csDesigning in ComponentState) then
    raise Exception.Create(SErrorServicioAuditoriaDatosNoConfigurado);
end;

procedure TdmBase.NotificarMensaje(const AMensaje: string;
  ASeveridad: TSeveridadMensajeDatos);
begin
  if Assigned(FOnNotificarMensaje) then
    FOnNotificarMensaje(Self, AMensaje, ASeveridad)
  else
  begin
    case ASeveridad of
      smdInformacion:
        FRegistroLog.RegistrarInformacion(AMensaje);
      smdAdvertencia:
        FRegistroLog.RegistrarAviso(AMensaje);
      smdError:
        FRegistroLog.RegistrarError(AMensaje);
    end;
  end;
end;

procedure TdmBase.NotificarInformacion(const AMensaje: string);
begin
  NotificarMensaje(AMensaje, smdInformacion);
end;

procedure TdmBase.NotificarAdvertencia(const AMensaje: string);
begin
  NotificarMensaje(AMensaje, smdAdvertencia);
end;

procedure TdmBase.AvisarCambioTarifaConLineas(ALineas: TDataSet;
  const AAnterior, ANueva: string);
begin
  // Una tarifa nueva no debe sobrescribir precios ya negociados.
  if ALineas.Active and not ALineas.IsEmpty and
     (Trim(AAnterior) <> '') and (Trim(ANueva) <> '') and
     not SameText(Trim(AAnterior), Trim(ANueva)) then
    NotificarAdvertencia(Format(SAvisoCambioTarifaConLineas,
      [Trim(AAnterior), Trim(ANueva)]));
end;

procedure TdmBase.NotificarError(const AMensaje: string);
begin
  NotificarMensaje(AMensaje, smdError);
end;

function TdmBase.SolicitarConfirmacion(
  const AMensaje: string): Boolean;
begin
  Result := FBorradoConfirmado;
  if Result then
    FRegistroLog.RegistrarInformacion(
      'Ya confirmado en pantalla: ' + AMensaje)
  else if Assigned(FOnConfirmarMensaje) then
    Result := FOnConfirmarMensaje(Self, AMensaje)
  else
    FRegistroLog.RegistrarAviso(
      'Confirmación de datos sin presentador: ' + AMensaje);
end;

function TdmBase.SolicitarConfirmacionBorrado(
  const AMensaje: string): Boolean;
begin
  FConfirmandoBorrado := True;
  try
    Result := SolicitarConfirmacion(AMensaje);
  finally
    FConfirmandoBorrado := False;
  end;
end;

procedure TdmBase.VigilarTotalMaximoLinea(ALineas: TUniQuery;
  const ACampoTotal: string);
begin
  FVigilanteTotalLinea := TVigilanteTotalMaximoLinea.Create(Self, ALineas,
    ACampoTotal,
    function: Currency
    var
      oArticulo: TField;
      sArticulo: string;
    begin
      // TOTAL_ALBLIN -> CODIGO_ART_ALBLIN: el artículo de la línea para el
      // máximo automático (FZ-ISSUE-331).
      sArticulo := '';
      oArticulo := ALineas.FindField(
        'CODIGO_ART_' + Copy(ACampoTotal, Length('TOTAL_') + 1, MaxInt));
      if Assigned(oArticulo) then
        sArticulo := oArticulo.AsString;
      Result := LeerTotalMaximoLinea(ALineas.Connection,
        UbicacionSesion.Empresa, sArticulo);
    end,
    function(const AMensaje: string): Boolean
    begin
      Result := SolicitarConfirmacion(AMensaje);
    end);
end;

function TdmBase.ConfirmarTotalLineaPendiente(
  ATotalNuevo: Currency): Boolean;
begin
  Result := (not Assigned(FVigilanteTotalLinea)) or
            FVigilanteTotalLinea.ConfirmarTotalPendiente(ATotalNuevo);
end;

procedure TdmBase.EjecutarContadorDocumento(AProcedimiento: TUniStoredProc);
begin
  EjecutarContadorDocumentoUniDAC(AProcedimiento,
    IdentidadSesion.EsAdministrador,
    function(AMensaje: string): Boolean
    begin
      // FZ-ISSUE-3100. Distinguir la autorización del contador en la
      // vista sin depender del idioma ni del texto de la pregunta.
      FConfirmandoContador := True;
      try
        Result := SolicitarConfirmacion(AMensaje);
      finally
        FConfirmandoContador := False;
      end;
    end, RegistroLog);
end;

procedure TdmBase.DoCreate;
var
  Conexion: TUniConnection;
begin
  FoPerfilDic := nil;
  Conexion := ConexionPrincipal;
  if Assigned(Conexion) then
  begin
    unqryTablaG.Connection := Conexion;
    unqryPerfiles.Connection := Conexion;
  end;
end;

procedure TdmBase.DataModuleCreate(Sender: TObject);
begin
  DoCreate;
end;

procedure TdmBase.DataModuleDestroy(Sender: TObject);
begin
  unqryTablaG.Close;
  unqryPerfiles.Close;
  if (FoPerfilDic <> nil) then
    FreeAndNil(FoPerfilDic);
//  oPerfilDic.Free;
end;

function TdmBase.GetCurrentForm: TComponent;
begin
  Result := FCurrentForm;
end;

procedure TdmBase.SetCurrentForm(const Value: TComponent);
begin
  FCurrentForm := Value;
end;

function TdmBase.GetOwnerForm<T>: T;
begin
  Result := nil;
  if Assigned(FCurrentForm) and (FCurrentForm is T) then
    Result := T(FCurrentForm)
  else if (Self.Owner <> nil) and (Self.Owner is T) then
    Result := T(Self.Owner);
end;

function TdmBase.HasOwnerForm: Boolean;
begin
  Result := Assigned(FCurrentForm) and
            not (csDestroying in FCurrentForm.ComponentState);
end;

procedure TdmBase.IniciarBorradoTransaccional;
begin
  FBorradoTransaccionPropia := not unqryTablaG.Connection.InTransaction;
  if FBorradoTransaccionPropia then
    unqryTablaG.Connection.StartTransaction;
end;

procedure TdmBase.RevertirBorradoTransaccional;
begin
  if FBorradoTransaccionPropia then
  begin
    if unqryTablaG.Connection.InTransaction then
      unqryTablaG.Connection.Rollback;
    FBorradoTransaccionPropia := False;
  end;
end;

procedure TdmBase.ConfirmarBorradoTransaccional(DataSet: TDataSet);
begin
  if FBorradoTransaccionPropia then
  begin
    try
      unqryTablaG.Connection.Commit;
      FBorradoTransaccionPropia := False;
    except
      RevertirBorradoTransaccional;
      raise;
    end;
    SolicitarProcesadoPrestaShop;
  end;
end;

procedure TdmBase.ErrorBorradoTransaccional(DataSet: TDataSet;
  E: EDatabaseError; var Action: TDataAction);
begin
  RevertirBorradoTransaccional;
  Action := daFail;
end;

procedure TdmBase.ReasignarConexion(NewConn: TUniConnection);
var
  i: Integer;
  Comp: TComponent;
  ds: TCustomDADataSet;
  sql: TCustomDASQL;
begin
  if NewConn <> nil then
  begin
    for i := 0 to ComponentCount - 1 do
    begin
      Comp := Components[i];
      // TUniQuery, TUniTable y TUniStoredProc derivan de este tipo.
      if Comp is TCustomDADataSet then
      begin
        ds := TCustomDADataSet(Comp);
        // Los datasets activos conservan la conexion con la que abrieron.
        if not ds.Active then
          ds.Connection := NewConn;
      end
      // TUniSQL y TUniScript no tienen estado activo.
      else if Comp is TCustomDASQL then
      begin
        sql := TCustomDASQL(Comp);
        sql.Connection := NewConn;
      end;
    end;
    if Assigned(FCabeceraDocumento.Datos) and
       not FGuardasDocumentoInstaladas then
    begin
      InstalarGuardaDocumento(FCabeceraDocumento);
      for i := 0 to High(FDetallesDocumento) do
        if FDetallesDocumento[i].Datos is TUniQuery then
          InstalarGuardaDocumento(FDetallesDocumento[i]);
      FGuardasDocumentoInstaladas := True;
    end;
  end;
end;

procedure TdmBase.AbrirDetalles;
begin
  // Default: nada. Los Mtos con queries detalle/lookup override este metodo.
end;

procedure TdmBase.ConfigurarCabeceraDocumento(const ATabla, AClaves: string;
  AReleerTrasGrabar, AProtegerInsercion: Boolean;
  const ACamposNoComparados: TArray<string>);
begin
  FCabeceraDocumento.Datos := unqryTablaG;
  FCabeceraDocumento.Tabla := ATabla;
  FCabeceraDocumento.Claves := AClaves.Split([';']);
  FCabeceraDocumento.CamposNoComparados := ACamposNoComparados;
  FCabeceraDocumento.ReleerTrasGrabar := AReleerTrasGrabar;
  FCabeceraDocumento.ProtegerInsercion := AProtegerInsercion;
end;

procedure TdmBase.ConfigurarDetalleDocumento(ADatos: TDataSet;
  const ATabla, AClaves: string; AProtegerInsercion: Boolean);
var
  Detalle: TRegistrosDocumento;
begin
  Detalle := Default(TRegistrosDocumento);
  Detalle.Datos := ADatos;
  Detalle.Tabla := ATabla;
  Detalle.Claves := AClaves.Split([';']);
  Detalle.ProtegerInsercion := AProtegerInsercion;
  FDetallesDocumento := FDetallesDocumento + [Detalle];
end;

procedure TdmBase.InstalarGuardaDocumento(
  var ARegistro: TRegistrosDocumento);
begin
  ARegistro.AntesGrabar := ARegistro.Datos.BeforePost;
  ARegistro.DespuesGrabar := ARegistro.Datos.AfterPost;
  ARegistro.ErrorGrabar := ARegistro.Datos.OnPostError;
  ARegistro.Datos.BeforePost := AntesGrabarDocumento;
  ARegistro.Datos.AfterPost := DespuesGrabarDocumento;
  ARegistro.Datos.OnPostError := ErrorGrabarDocumento;
end;

function TdmBase.BuscarRegistroDocumento(
  ADatos: TDataSet): PRegistrosDocumento;
var
  i: Integer;
begin
  if ADatos = unqryTablaG then
    Result := @FCabeceraDocumento
  else
  begin
    Result := nil;
    for i := 0 to High(FDetallesDocumento) do
      if FDetallesDocumento[i].Datos = ADatos then
      begin
        Result := @FDetallesDocumento[i];
        Break;
      end;
  end;
end;

procedure TdmBase.ConfirmarStockLote(ALinea: TDataSet; const AAviso: string);
begin
  FConfirmandoStockLote := True;
  try
    ConsultarSinBloquearDetalle(ALinea,
      procedure
      begin
        if not Assigned(FOnConfirmarMensaje) or
           not FOnConfirmarMensaje(Self, AAviso + sLineBreak +
             SPreguntaIncorporarLoteSinStock) then
        begin
          // El cálculo de la factura puede intentar el Post antes
          // de que el lector recupere el control.
          ALinea.Cancel;
          raise EStockNoConfirmado.Create(AAviso);
        end;
      end);
  finally
    FConfirmandoStockLote := False;
  end;
end;

function TdmBase.ConsultarSinBloquearDetalle(ADatos: TDataSet;
  const AConsultar: TProc): Boolean;
var
  Registro: PRegistrosDocumento;
  Conexion: TUniConnection;
  Estado: TDataSetState;
begin
  Registro := BuscarRegistroDocumento(ADatos);
  Conexion := unqryTablaG.Connection;
  Estado := ADatos.State;
  // Solo se puede reiniciar la transacción propia del BeforePost.
  // El llamador debe repetir las escrituras y validar de nuevo el saldo.
  Result := Assigned(Registro) and Registro.ValidandoPost and
    Registro.TransaccionPropia and Conexion.InTransaction;
  if Result then
  begin
    Conexion.Rollback;
    Registro.TransaccionPropia := False;
  end;
  AConsultar;
  if Result then
  begin
    if (ADatos.State <> Estado) or Conexion.InTransaction then
      RechazarDocumentoModificado;
    Conexion.StartTransaction;
    Registro.TransaccionPropia := True;
    ComprobarRegistroDocumento(FCabeceraDocumento,
      unqryTablaG.State = dsEdit);
    if Estado = dsEdit then
      ComprobarRegistroDocumento(Registro^, True);
  end;
end;

procedure TdmBase.AntesGrabarDocumento(ADatos: TDataSet);
var
  Registro: PRegistrosDocumento;
  Conexion: TUniConnection;
  ProtegerInsercion, Edicion: Boolean;
begin
  Registro := BuscarRegistroDocumento(ADatos);
  // Un diálogo de validación puede provocar otro Post del mismo dataset.
  // No sobrescribir la propiedad de la transacción del primer intento.
  if FConfirmandoPrecio or Registro.ValidandoPost then
    Abort;
  Conexion := unqryTablaG.Connection;
  Edicion := ADatos.State = dsEdit;
  ProtegerInsercion := (ADatos.State = dsInsert) and Registro.ProtegerInsercion;
  // La rejilla puede hacer Post por navegación, validación o salida del
  // editor. El bloqueo debe abarcar también esas escrituras inmediatas.
  if not TUniQuery(ADatos).CachedUpdates and
     (Edicion or ProtegerInsercion or Registro.ReleerTrasGrabar) then
    Registro.TransaccionPropia := not Conexion.InTransaction;
  try
    if Registro.TransaccionPropia then
      Conexion.StartTransaction;
    if (Edicion or ProtegerInsercion) and
       not TUniQuery(ADatos).CachedUpdates then
    begin
      if ADatos <> unqryTablaG then
        ComprobarRegistroDocumento(FCabeceraDocumento,
          unqryTablaG.State = dsEdit, Registro.TransaccionPropia);
      if Edicion and ((ADatos <> unqryTablaG) or
         not CabeceraBloqueadaPorEscrituraDetalle) then
        ComprobarRegistroDocumento(Registro^, True);
    end;
    if Assigned(Registro.AntesGrabar) then
    begin
      Registro.ValidandoPost := True;
      try
        Registro.AntesGrabar(ADatos);
      finally
        Registro.ValidandoPost := False;
      end;
    end;
    // FZ-ISSUE-2440: al mirar un documento solo se completan en pantalla
    // las tallas y colores; el almacén se comprueba al cambiarlo.
    if (ADatos <> unqryTablaG) and not FRellenandoAtributos then
      ValidarAlmacenesDocumento(Conexion, unqryTablaG, ADatos);
  except
    if Registro.TransaccionPropia then
    begin
      Registro.TransaccionPropia := False;
      if Conexion.InTransaction then
        Conexion.Rollback;
    end;
    raise;
  end;
end;

procedure TdmBase.DespuesGrabarDocumento(ADatos: TDataSet);
var
  Registro: PRegistrosDocumento;
  Conexion: TUniConnection;
  TransaccionPropia: Boolean;
begin
  Registro := BuscarRegistroDocumento(ADatos);
  Conexion := unqryTablaG.Connection;
  TransaccionPropia := Registro.TransaccionPropia;
  Registro.TransaccionPropia := False;
  try
    if Assigned(Registro.DespuesGrabar) then
      Registro.DespuesGrabar(ADatos);
    // La siguiente edición debe partir de los valores que guardó el
    // servidor, incluidos los que completan sus defaults y triggers.
    // La fila sigue bloqueada por la escritura hasta confirmar.
    if Registro.ReleerTrasGrabar and (ADatos.State = dsBrowse) then
      unqryTablaG.RefreshRecord;
    if TransaccionPropia then
      Conexion.Commit;
  except
    on E: Exception do
    begin
      if TransaccionPropia then
        RevertirEscrituraDocumento(ADatos, E);
      raise;
    end;
  end;
  if TransaccionPropia then
    DespuesConfirmarGuardadoDocumento(ADatos);
end;

// La conexión es la del mantenimiento. No repetir el Post ni avanzar a
// otro documento si al volver a abrir la lista ya no figura la misma clave.
procedure TdmBase.ReconectarDocumento(const AClave: TArray<Variant>);
var
  Conexion: TUniConnection;
  Valor: Variant;
begin
  Conexion := unqryTablaG.Connection;
  if Length(AClave) = 0 then
    raise EDocumentoEliminadoBBDD.Create(SAvisoDocumentoEliminado);
  if Length(AClave) = 1 then
    Valor := AClave[0]
  else
    Valor := VarArrayOf(AClave);
  Conexion.Disconnect;
  Conexion.Connect;
  unqryTablaG.DisableControls;
  try
    unqryTablaG.Open;
    if not unqryTablaG.Locate(string.Join(';', FCabeceraDocumento.Claves),
       Valor, []) then
      raise EDocumentoEliminadoBBDD.Create(SAvisoDocumentoEliminado);
  finally
    unqryTablaG.EnableControls;
  end;
  // En DisconnectedMode, Disconnect puede mantener abiertos los
  // cursores con la línea revertida. Open por sí solo no los sustituye.
  RefrescarTablaPrincipal;
  AbrirDetalles;
  ReactivarControlesTrasAbrir;
end;

procedure TdmBase.RevertirEscrituraDocumento(ADatos: TDataSet;
  AError: Exception);
var
  Clave: TArray<Variant>;
  Conexion: TUniConnection;
begin
  Conexion := unqryTablaG.Connection;
  try
    if ADatos <> unqryTablaG then
      Clave := ClaveDocumentoActual;
    if Conexion.InTransaction then
    try
      Conexion.Rollback;
    except
      on E: EConexionPerdidaBBDD do
      begin
        if not (AError is EConexionPerdidaBBDD) then
          raise;
        if Assigned(FRegistroLog) then
          FRegistroLog.RegistrarError(E.Message);
      end;
    end;
    // FZ-ISSUE-3114. En AfterPost la línea ya está en el cursor local.
    // Releer también los totales y movimientos de la misma transacción.
    if ADatos <> unqryTablaG then
    begin
      FClaveDocumentoDesactualizado := Clave;
      if unqryTablaG.State = dsEdit then
        unqryTablaG.Cancel;
      // FZ-ISSUE-3118. La sesión cortada ya no sirve para refrescar.
      if AError is EConexionPerdidaBBDD then
        ReconectarDocumento(Clave)
      else
        RefrescarTablaPrincipal;
      if not EsDocumentoActual(Clave) or not ADatos.Active then
        raise EDocumentoEliminadoBBDD.Create(SAvisoDocumentoEliminado);
      FClaveDocumentoDesactualizado := nil;
    end;
  except
    // Si persiste el corte no mostrar una línea sin verificar.
    on E: Exception do
    begin
      if ADatos <> unqryTablaG then
      begin
        ADatos.Close;
        unqryTablaG.Close;
      end;
      if Assigned(FRegistroLog) then
        FRegistroLog.RegistrarError(E.Message);
    end;
  end;
end;

procedure TdmBase.DespuesConfirmarGuardadoDocumento(ADatos: TDataSet);
begin
end;

procedure TdmBase.ErrorGrabarDocumento(ADatos: TDataSet;
  E: EDatabaseError; var Accion: TDataAction);
var
  Registro: PRegistrosDocumento;
begin
  Registro := BuscarRegistroDocumento(ADatos);
  try
    try
      if Assigned(Registro.ErrorGrabar) then
        Registro.ErrorGrabar(ADatos, E, Accion);
    except
      Accion := daFail;
      raise;
    end;
  finally
    if Registro.TransaccionPropia and (Accion <> daRetry) then
    begin
      Registro.TransaccionPropia := False;
      if unqryTablaG.Connection.InTransaction then
        unqryTablaG.Connection.Rollback;
    end;
  end;
end;

procedure TdmBase.ComprobarRegistroDocumento(
  const ARegistro: TRegistrosDocumento; AUsarOriginal, AComparar: Boolean;
  AConexion: TUniConnection);
var
  Consulta: TUniQuery;
  Clave, Parametro: string;
  i: Integer;

  function ValorLeido(ACampo: TField): Variant;
  begin
    if AUsarOriginal then
      Result := ACampo.OldValue
    else
      Result := ACampo.Value;
  end;

begin
  Consulta := TUniQuery.Create(nil);
  try
    if Assigned(AConexion) then
      Consulta.Connection := AConexion
    else
      Consulta.Connection := unqryTablaG.Connection;
    Consulta.ReadOnly := True;
    Consulta.SQL.Add('SELECT * FROM ' + ARegistro.Tabla + ' WHERE');
    for i := 0 to High(ARegistro.Claves) do
    begin
      if i > 0 then
        Consulta.SQL.Add('AND');
      Clave := ARegistro.Claves[i];
      Parametro := 'CLAVE' + IntToStr(i);
      Consulta.SQL.Add(Clave + ' = :' + Parametro);
    end;
    Consulta.SQL.Add('FOR UPDATE');
    for i := 0 to High(ARegistro.Claves) do
      Consulta.ParamByName('CLAVE' + IntToStr(i)).Value :=
        ValorLeido(ARegistro.Datos.FieldByName(ARegistro.Claves[i]));
    Consulta.Open;
    if Consulta.IsEmpty then
    begin
      if ARegistro.Datos = unqryTablaG then
        raise EDocumentoEliminadoBBDD.Create(SAvisoDocumentoEliminado);
      RechazarDocumentoModificado;
    end;
    ComprobarValoresRegistroDocumento(ARegistro.Datos, Consulta,
      AUsarOriginal, AComparar, ARegistro.CamposNoComparados);
  finally
    Consulta.Free;
  end;
end;

function TdmBase.ClaveDocumentoActual: TArray<Variant>;
var
  i: Integer;
  Campo: TField;
begin
  Result := nil;
  if TieneControlConcurrenciaDocumento and unqryTablaG.Active and
     not unqryTablaG.IsEmpty and (unqryTablaG.State <> dsInsert) then
  begin
    SetLength(Result, Length(FCabeceraDocumento.Claves));
    for i := 0 to High(Result) do
    begin
      Campo := unqryTablaG.FieldByName(FCabeceraDocumento.Claves[i]);
      if unqryTablaG.State = dsEdit then
        Result[i] := Campo.OldValue
      else
        Result[i] := Campo.Value;
    end;
  end;
end;

function TdmBase.EsDocumentoActual(const AClave: TArray<Variant>): Boolean;
var
  Clave: TArray<Variant>;
  i: Integer;
begin
  Result := Length(AClave) > 0;
  if Result then
  begin
    Clave := ClaveDocumentoActual;
    Result := Length(Clave) = Length(AClave);
    i := 0;
    while Result and (i < Length(Clave)) do
    begin
      Result := VarSameValue(Clave[i], AClave[i]);
      Inc(i);
    end;
  end;
end;

function TdmBase.DocumentoActualDesactualizado: Boolean;
begin
  Result := EsDocumentoActual(FClaveDocumentoDesactualizado);
end;

// FZ-ISSUE-2828. Solo lo anotan los detalles que persisten por separado.
// El guardado del formulario todavía puede revertir su propia transacción.
procedure TdmBase.AnotarGuardadoInmediatoLinea;
begin
  if not unqryTablaG.Connection.InTransaction then
    FClaveUltimaLineaConfirmada := ClaveDocumentoActual;
end;

function TdmBase.HayGuardadoInmediatoLinea: Boolean;
begin
  Result := EsDocumentoActual(FClaveUltimaLineaConfirmada);
end;

procedure TdmBase.ReconocerGuardadoInmediatoLinea;
begin
  if HayGuardadoInmediatoLinea then
    FClaveUltimaLineaConfirmada := nil;
end;

procedure TdmBase.RechazarDocumentoModificado;
begin
  FClaveDocumentoDesactualizado := ClaveDocumentoActual;
  raise EValidacionBBDD.Create(SAvisoDocumentoModificado);
end;

function TdmBase.CabeceraBloqueadaPorEscrituraDetalle: Boolean;
begin
  Result := False;
end;

function TdmBase.GrabaCabeceraEnTransaccionExterna: Boolean;
begin
  Result := unqryTablaG.Connection.InTransaction and
    not FCabeceraDocumento.TransaccionPropia;
end;

procedure TdmBase.ComprobarCabeceraDocumento(AConexion: TUniConnection);
begin
  ComprobarRegistroDocumento(FCabeceraDocumento, unqryTablaG.State = dsEdit,
    True, AConexion);
end;

procedure TdmBase.ComprobarValoresRegistroDocumento(ALocal, AServidor: TDataSet;
  AUsarOriginal, AComparar: Boolean;
  const ACamposNoComparados: TArray<string>);
var
  Campo, CampoLeido: TField;
  Original, Actual: Variant;
begin
  for Campo in AServidor.Fields do
  begin
    CampoLeido := ALocal.FindField(Campo.FieldName);
    if Assigned(CampoLeido) and (CampoLeido.FieldKind = fkData) and
       (AComparar or StartsText('ESTADO_', Campo.FieldName) or
        StartsText('FASE_', Campo.FieldName) or
        StartsText('ESCONSOLIDADA_', Campo.FieldName)) and
       not StartsText('CONTADOR_LINEAS_', Campo.FieldName) and
       not MatchText(Campo.FieldName, ACamposNoComparados) and
       not (Campo.DataType in [ftBytes, ftVarBytes, ftBlob, ftGraphic]) then
    begin
      if AUsarOriginal then
        Original := CampoLeido.OldValue
      else
        Original := CampoLeido.Value;
      Actual := Campo.Value;
      // La auditoría local conserva milisegundos aunque la columna
      // de la base los descarte. Comparamos también los datos.
      if SameText(Campo.FieldName, 'INSTANTE_MODIF') or
         SameText(Campo.FieldName, 'INSTANTE_ALTA') then
      begin
        if not VarIsNull(Original) and not VarIsNull(Actual) then
        begin
          Original := RecodeMilliSecond(VarToDateTime(Original), 0);
          Actual := RecodeMilliSecond(VarToDateTime(Actual), 0);
        end;
      end;
      if not VarSameValue(Original, Actual) then
        RechazarDocumentoModificado;
    end;
  end;
end;

function TdmBase.TieneControlConcurrenciaDocumento: Boolean;
begin
  Result := Assigned(FCabeceraDocumento.Datos);
end;

procedure TdmBase.ComprobarCambiosConcurrentes;
var
  Detalle: TRegistrosDocumento;
begin
  if TieneControlConcurrenciaDocumento and unqryTablaG.Active and
     not unqryTablaG.IsEmpty and (unqryTablaG.State <> dsInsert) then
  begin
    // La cabecera serializa los guardados del mismo documento. Los
    // bloqueos se mantienen hasta el commit o rollback del guardado.
    ComprobarRegistroDocumento(FCabeceraDocumento,
      unqryTablaG.State = dsEdit);
    for Detalle in FDetallesDocumento do
      if Detalle.Datos.Active then
      begin
        if (Detalle.Datos is TUniQuery) and
           TUniQuery(Detalle.Datos).CachedUpdates then
          ComprobarConsultaDiferidaDocumento(Detalle)
        else if Detalle.Datos.State = dsEdit then
          ComprobarRegistroDocumento(Detalle, True);
        if (Detalle.Datos is TClientDataSet) and
           (TClientDataSet(Detalle.Datos).ChangeCount > 0) then
          ComprobarCambiosDiferidosDocumento(Detalle.Datos);
      end;
  end;
end;

procedure TdmBase.ComprobarConsultaDiferidaDocumento(
  const ARegistro: TRegistrosDocumento);
var
  Consulta: TUniQuery;
  Tipos: TUpdateRecordTypes;
  Posicion: TBookmark;
begin
  Consulta := TUniQuery(ARegistro.Datos);
  if Consulta.UpdatesPending then
  begin
    Posicion := Consulta.GetBookmark;
    Tipos := Consulta.UpdateRecordTypes;
    Consulta.DisableControls;
    try
      Consulta.UpdateRecordTypes := [rtModified, rtDeleted];
      Consulta.First;
      while not Consulta.Eof do
      begin
        ComprobarRegistroDocumento(ARegistro, True);
        Consulta.Next;
      end;
    finally
      try
        Consulta.UpdateRecordTypes := Tipos;
        if Consulta.BookmarkValid(Posicion) then
          Consulta.GotoBookmark(Posicion);
      finally
        Consulta.FreeBookmark(Posicion);
        Consulta.EnableControls;
      end;
    end;
  end;
end;

procedure TdmBase.ComprobarCambiosDiferidosDocumento(ADatos: TDataSet);
var
  DetalleOriginal: TRegistrosDocumento;
  Cambios: TPacketDataSet;
begin
  ComprobarRegistroDocumento(FCabeceraDocumento,
    unqryTablaG.State = dsEdit, False);
  DetalleOriginal := BuscarRegistroDocumento(ADatos)^;
  Cambios := TPacketDataSet.Create(nil);
  try
    // Leer el mismo paquete que ApplyUpdates. El cursor compartido puede
    // exponer registros vacíos del índice de cambios tras varios guardados.
    Cambios.Data := TClientDataSet(ADatos).Delta;
    DetalleOriginal.Datos := Cambios;
    Cambios.First;
    while not Cambios.Eof do
    begin
      Cambios.InitAltRecBuffers;
      if Cambios.UpdateStatus in [usModified, usDeleted] then
        ComprobarRegistroDocumento(DetalleOriginal, True);
      Cambios.Next;
    end;
  finally
    Cambios.Free;
  end;
end;

function TdmBase.HayCambiosDiferidosDocumento: Boolean;
begin
  Result := False;
end;

// FZ-ISSUE-2934. Al cancelar, UniDAC deja activo el vecino de la
// línea eliminada. Recuperar la primera línea restaurada por su clave,
// también si hay varios SKU iguales o el usuario ordenó la rejilla.
procedure CancelarDetalleDiferido(const ADetalle: TRegistrosDocumento);
var
  Consulta: TUniQuery;
  Tipos: TUpdateRecordTypes;
  Posicion: TBookmark;
  Campos: string;
  Clave: Variant;
  HayBorrado: Boolean;
begin
  Consulta := TUniQuery(ADetalle.Datos);
  Tipos := Consulta.UpdateRecordTypes;
  Posicion := Consulta.GetBookmark;
  Consulta.DisableControls;
  try
    try
      Consulta.UpdateRecordTypes := [rtDeleted];
      Consulta.First;
      HayBorrado := not Consulta.IsEmpty;
      if HayBorrado then
      begin
        Campos := string.Join(';', ADetalle.Claves);
        Clave := Consulta.FieldValues[Campos];
      end;
    finally
      Consulta.UpdateRecordTypes := Tipos;
      if Consulta.BookmarkValid(Posicion) then
        Consulta.GotoBookmark(Posicion);
    end;
    Consulta.CancelUpdates;
    if HayBorrado then
      Consulta.Locate(Campos, Clave, []);
  finally
    Consulta.FreeBookmark(Posicion);
    Consulta.EnableControls;
  end;
end;

procedure TdmBase.CancelarCambiosDiferidosDocumento;
var
  Detalle: TRegistrosDocumento;
begin
  for Detalle in FDetallesDocumento do
    if Detalle.Datos.Active then
    begin
      if (Detalle.Datos is TUniQuery) and
         TUniQuery(Detalle.Datos).UpdatesPending then
        CancelarDetalleDiferido(Detalle)
      else if (Detalle.Datos is TClientDataSet) and
              (TClientDataSet(Detalle.Datos).ChangeCount > 0) then
        TClientDataSet(Detalle.Datos).CancelUpdates;
    end;
end;

procedure TdmBase.RefrescarDetallesNoEnlazados;
begin
end;

procedure TdmBase.RefrescarTablaPrincipal;
var
  Conexion: TUniConnection;
  Detalles: TArray<TUniQuery>;
  Consulta: TUniQuery;
  Clave: Variant;
  ConservarDocumento, TransaccionPropia: Boolean;
  i: Integer;
begin
  if not Assigned(FCabeceraDocumento.Datos) then
    unqryTablaG.Refresh
  else
  begin
    ConservarDocumento := DocumentoActualDesactualizado;
    if ConservarDocumento then
    begin
      if Length(FClaveDocumentoDesactualizado) = 1 then
        Clave := FClaveDocumentoDesactualizado[0]
      else
        Clave := VarArrayOf(FClaveDocumentoDesactualizado);
    end;
    Conexion := unqryTablaG.Connection;
    TransaccionPropia := not Conexion.InTransaction;
    if TransaccionPropia then
      Conexion.StartTransaction(ilRepeatableRead);
    try
      for i := 0 to ComponentCount - 1 do
        if Components[i] is TUniQuery then
        begin
          Consulta := TUniQuery(Components[i]);
          if Assigned(Consulta.MasterSource) and
             (Consulta.MasterSource.DataSet = unqryTablaG) and
             (Consulta.Active or
              Assigned(BuscarRegistroDocumento(Consulta))) then
            Detalles := Detalles + [Consulta];
        end;
      for Consulta in Detalles do
        Consulta.DisableControls;
      try
        for Consulta in Detalles do
          Consulta.Close;
        unqryTablaG.Refresh;
        if ConservarDocumento and not DocumentoActualDesactualizado then
          unqryTablaG.Locate(string.Join(';', FCabeceraDocumento.Claves),
            Clave, []);
        for Consulta in Detalles do
          Consulta.Open;
        RefrescarDetallesNoEnlazados;
      finally
        for Consulta in Detalles do
          Consulta.EnableControls;
      end;
      if TransaccionPropia then
        Conexion.Commit;
      if ConservarDocumento then
        FClaveDocumentoDesactualizado := nil;
    except
      if TransaccionPropia and Conexion.InTransaction then
        Conexion.Rollback;
      raise;
    end;
  end;
end;

procedure TdmBase.ReactivarControlesTrasAbrir;
begin
  // Default: nada.
end;

procedure TdmBase.CancelarEjecucionActiva;
var
  i: Integer;
  Comp: TComponent;
begin
  for i := 0 to ComponentCount - 1 do
  begin
    Comp := Components[i];
    try
      if Comp is TUniQuery then
        TUniQuery(Comp).BreakExec
      else if Comp is TUniStoredProc then
        TUniStoredProc(Comp).BreakExec;
    except
      on E: Exception do
        FRegistroLog.RegistrarError('No se pudo cancelar ' + Comp.Name + ': ' +
                              E.Message);
    end;
  end;
end;

// Alias de la tabla derivada de la busqueda externa. MariaDB atribuye las
// columnas de una tabla derivada a su alias; si el alias no coincide con
// UpdatingTable, UniDAC deja los campos en solo lectura (SetFieldsReadOnly)
// y la instancia de busqueda (Clientes 1, Proveedores 1...) no se puede
// editar. Con el nombre de la tabla los metadatos son los del modo normal.
// Si el modulo no fija UpdatingTable, no se le asigna aqui: con la tabla
// derivada como unica tabla exterior UniDAC ya actualiza sobre su alias
// (= la tabla), y forzarla cuando la consulta interna la nombra con alias
// ('FROM vi_albaranes_compra V') dejaba todos los campos en solo lectura
// ("Field 'NUMERO_ALBC' cannot be modified" al pulsar + en el albaran de
// compra abierto con Ir al documento, FZ-ISSUE-214).
// Si el modulo si la fija, se retira mientras dura la busqueda y se repone
// al restaurar la lista: cuando la consulta nombra la tabla con alias
// ('FROM fza_facturas_compra F') UniDAC la ve dos veces, dentro y como
// alias de la derivada, y no abre ("Ambiguous UpdatingTable value" al
// abrir el borrador de factura de compra recien creado, FZ-ISSUE-417).
function AliasBusquedaExterna(const ATabla: string): string;
var
  c: Char;
begin
  Result := Trim(ATabla);
  if LastDelimiter('.', Result) > 0 then
    Result := Copy(Result, LastDelimiter('.', Result) + 1, MaxInt);
  Result := StringReplace(Result, '`', '', [rfReplaceAll]);
  for c in Result do
    if not CharInSet(c, ['A'..'Z', 'a'..'z', '0'..'9', '_', '$']) then
      Result := '';
  if Result = '' then
    Result := 'sub_busqueda'
  else
    Result := '`' + Result + '`';
end;

procedure TdmBase.PrepararBusquedaExterna(
  const ACamposClave, AValoresClave: string);
var
  aCampos: TArray<string>;
  aValores: TArray<string>;
  i: Integer;
  sBase: string;
  sTabla: string;
  sWhere: string;
begin
  if (ACamposClave <> '') and (AValoresClave <> '') and
     Assigned(unqryTablaG) then
  begin
    unqryTablaG.Close;
    if FSqlBaseBusquedaExterna = '' then
    begin
      FSqlBaseBusquedaExterna := unqryTablaG.SQL.Text;
      FTablaActualizableBusquedaExterna := unqryTablaG.UpdatingTable;
    end
    else
      unqryTablaG.SQL.Text := FSqlBaseBusquedaExterna;
    aCampos := ACamposClave.Split([';']);
    aValores := AValoresClave.Split([',']);
    sWhere := '';
    for i := 0 to High(aCampos) do
    begin
      if (i <= High(aValores)) and (Trim(aCampos[i]) <> '') then
      begin
        if sWhere <> '' then
          sWhere := sWhere + ' AND ';
        sWhere := sWhere + Trim(aCampos[i]) + ' = ' +
          QuotedStr(Trim(aValores[i]));
      end;
    end;
    if sWhere <> '' then
    begin
      sBase := TrimRight(FSqlBaseBusquedaExterna);
      while (sBase <> '') and (sBase[Length(sBase)] = ';') do
        sBase := TrimRight(Copy(sBase, 1, Length(sBase) - 1));
      sTabla := FTablaActualizableBusquedaExterna;
      if sTabla = '' then
        sTabla := ExtraerTablaDeSQL(FSqlBaseBusquedaExterna);
      unqryTablaG.UpdatingTable := '';
      unqryTablaG.SQL.Text := 'SELECT * FROM (' + sLineBreak +
        sBase + sLineBreak + ') ' +
        AliasBusquedaExterna(sTabla) +
        ' WHERE ' + sWhere;
    end;
  end;
end;

function TdmBase.RestaurarListaTrasBusquedaExterna: Boolean;
begin
  Result := False;
  if Assigned(unqryTablaG) and (FSqlBaseBusquedaExterna <> '') then
  begin
    if (unqryTablaG.State in dsEditModes) or CheckOpenDatasets(Self) then
      raise EDatabaseError.Create(SErrorRestaurarListaEnEdicion);
    unqryTablaG.Close;
    unqryTablaG.SQL.Text := FSqlBaseBusquedaExterna;
    unqryTablaG.UpdatingTable := FTablaActualizableBusquedaExterna;
    FSqlBaseBusquedaExterna := '';
    FTablaActualizableBusquedaExterna := '';
    Result := True;
  end;
end;

function TdmBase.AplicarRestriccionUsuario(
  const AFiltro: string): Boolean;
begin
  Result := False;
  if Assigned(unqryTablaG) and (AFiltro <> '') and
     (Pos(AFiltro, unqryTablaG.SQL.Text) = 0) then
  begin
    if unqryTablaG.Active then
      unqryTablaG.Close;
    unqryTablaG.SQL.Text := InyectarFiltroSql(
      unqryTablaG.SQL.Text,
      AFiltro);
    Result := True;
  end;
end;

procedure TdmBase.ResetGridsProfile(sGrid, sForm, sPermisos: String);
var
  unqrySol:TUniQuery;
begin
  unqrySol := TUniQuery.Create(nil);
  unqrySol.Connection := ConexionPrincipal;
  unqrySol.SQL.Text := 'DELETE FROM fza_usuarios_perfiles ' +
                       '      WHERE USUARIO_GRUPO_USUPER = :user ' +
                       '        AND KEY_USUPER = :form ';
//                       '        AND SUBKEY_USUPER LIKE ' +
//                                                      QuotedSTr(sGrid + '_%');
  unqrysol.ParamByName('user').AsString := sPermisos;
  unqrysol.ParamByName('form').AsString := sForm;
  unqrySol.Execute;
  FreeAndNil(unqrySol);
end;

procedure TdmBase.unqryPerfilesBeforePost(DataSet: TDataSet);
begin
  ActualizarAuditoria(DataSet);
  FRegistroLog.RegistrarEvento(
    Self.UnitName,
    DataSet.Name,
    'BeforePost',
    'state=' + GetEnumName(
      TypeInfo(TDataSetState),
      Ord(DataSet.State)));
end;

// Guarda el maestro empujado por el form; los TdmXxx sobreescriben y
// cablean aqui los MasterSource de sus queries de detalle.
procedure TdmBase.AsignarMaestroCabecera(ADataSource: TDataSource);
begin
  FMaestroCabecera := ADataSource;
end;

procedure TdmBase.unqryTablaGBeforeInsert(DataSet: TDataSet);
begin
  // El DM ya no toca la UI: avisa y el form activa su pestania Ficha.
  if Assigned(FOnActivarFicha) then
    FOnActivarFicha(Self);
  FRegistroLog.RegistrarEvento(
    Self.UnitName,
    DataSet.Name,
    'BeforeInsert',
    '');
end;

function TdmBase.ExisteFila(const ASQL: string;
  const AValores: array of Variant): Boolean;
var
  Consulta: TUniQuery;
  I: Integer;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := unqryTablaG.Connection;
    Consulta.SQL.Text := ASQL + ' LIMIT 1';
    for I := Low(AValores) to High(AValores) do
      Consulta.Params[I].Value := AValores[I];
    Consulta.Open;
    Result := not Consulta.IsEmpty;
  finally
    Consulta.Free;
  end;
end;

procedure TdmBase.unqryTablaGBeforePost(DataSet: TDataSet);
begin
  ValidarAlmacenesDocumento(unqryTablaG.Connection, DataSet);
  AjustarEmpresasAlmacenesDocumento(unqryTablaG.Connection, DataSet);
  ActualizarAuditoria(DataSet);
  FRegistroLog.RegistrarEvento(
    Self.UnitName,
    DataSet.Name,
    'BeforePost',
    'state=' + GetEnumName(
      TypeInfo(TDataSetState),
      Ord(DataSet.State)));
end;

function TdmBase.UsaCambiosDiferidos: Boolean;
begin
  Result := False;
end;

procedure TdmBase.RellenarAtributosLineas(ALineas: TUniQuery;
  const ASufijo: string);
var
  bHabiaCambios: Boolean;
begin
  // Al refrescar el documento la cabecera avisa con las líneas cerradas.
  if ALineas.Active then
  begin
    bHabiaCambios := ALineas.UpdatesPending;
    FRellenandoAtributos := True;
    try
      DesempaquetarAtributosLineasSku(ALineas, ASufijo,
        TRepositorioArticulosAtributos.Create(ALineas.Connection));
    finally
      FRellenandoAtributos := False;
    end;
    if ALineas.CachedUpdates and not bHabiaCambios then
      ALineas.CommitUpdates;
  end;
end;

procedure TdmBase.PrepararCambiosDocumento;
begin
end;

procedure TdmBase.GrabarCambiosDocumento;
begin
  GrabarDatasets(Self, ObtenerTablaPrincipal);
  AplicarCambiosDiferidos;
  ValidarAlmacenesDocumento(unqryTablaG.Connection, unqryTablaG);
end;

procedure TdmBase.AplicarCambiosDiferidos;
begin
end;

procedure TdmBase.ConfirmarCambiosDiferidos;
begin
end;

procedure TdmBase.RestaurarCambiosDiferidos;
begin
end;

function TdmBase.ObtenerTablaPrincipal: TDataSet;
begin
  Result := unqryTablaG;
end;

function AsegurarDataModuleDocumento(
  APropietario: TComponent; var ADataModule: TObject;
  AClaseDataModule: TClaseDataModuleDocumento): TdmBase;
begin
  if not Assigned(AClaseDataModule) then
    raise EArgumentNilException.Create(
      STextoNoSeHaIndicadoLaClaseDelComun);
  if Assigned(ADataModule) then
  begin
    if ADataModule.ClassType.InheritsFrom(AClaseDataModule) then
      Result := TdmBase(ADataModule)
    else
      raise EInvalidCast.CreateFmt(
        STextoElDataModuleSNoEsDeComun,
        [ADataModule.ClassName, AClaseDataModule.ClassName]);
  end
  else
  begin
    Result := AClaseDataModule.Create(APropietario);
    ADataModule := Result;
  end;
end;

end.
