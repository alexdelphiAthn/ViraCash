{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoAppParam                                                 }
{    Tipo:       Formulario (Core)                                             }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Formulario de mantenimiento de parametros de la aplicacion.               }
{    Editor tipo inspector con categorias por usuario y grupo.                 }
{******************************************************************************}
unit inMtoAppParam;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, System.Generics.Collections,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, cxGraphics, cxControls,
  cxLookAndFeels, cxLookAndFeelPainters, cxStyles, cxFilter,
  dxScrollbarAnnotations, cxEdit, cxCheckBox, cxInplaceContainer,
  cxTextEdit, cxContainer, inLibGlobalVar, dxCoreGraphics, cxMaskEdit,
  cxButtonEdit, cxSpinEdit, Vcl.ExtCtrls, inMtoFrmBase, Uni,
  cxDropDownEdit, Vcl.Menus, Vcl.StdCtrls, cxButtons,
  JvComponentBase, JvInspector, JvExControls, System.Actions,
  Vcl.ActnList, dxSkinsCore, System.UITypes, inLibParametrosIntf,
  inLibAppParamPersistenciaIntf, inLibPermisosIntf, inLibInspectorSkin;

type
  PBoolean = ^Boolean;
  PInteger = ^Integer;
  PString  = ^String;
  TInspectorItemEvent = procedure(Sender: TJvCustomInspectorItem) of object;
  TValoresApiHistoricos = record
    UrlFotos: string;
    TokenFotos: string;
    ReferenciaFotos: string;
    UrlRecuentos: string;
    TokenRecuentos: string;
    ReferenciaRecuentos: string;
    UrlComunConfigurada: Boolean;
    TokenComunConfigurado: Boolean;
    ReferenciaComunConfigurada: Boolean;
  end;
  TCambiosAppParam = record
    ValoresPerfil: TValoresPerfilAppParam;
    ErrorLongitud: string;
    Guardados: Integer;
    Ignorados: Integer;
    CambioVerifactu: Boolean;
    CambioTrazabilidad: Boolean;
    CambioRecogidas: Boolean;
  end;
  TfrmMtoAppParam = class(TFrmBase)
    JvInspectorDotNETPainter1: TJvInspectorDotNETPainter;
    ActionList1    : TActionList;
    actGuardar       : TAction;
    actSalir         : TAction;
    actGuardarLayout : TAction;
    JvInspector1: TJvInspector;
    Panel1: TPanel;
    edtBusqueda: TcxButtonEdit;
    cmbGrupoUsuario: TcxComboBox;
    lblDestino: TLabel;
    lblPrioridad: TLabel;
    btnGuardar: TcxButton;
    btnChangeId: TcxButton;
    btnAsistenteIA: TcxButton;
    procedure cxButtonEdit1PropertiesButtonClick(Sender: TObject;
                                                 AButtonIndex: Integer);
    procedure edtBusquedaKeyDown(Sender: TObject; var Key: Word;
                                 Shift: TShiftState);
    procedure FormShow(Sender: TObject);
    procedure edtBusquedaChange(Sender: TObject);
    procedure cmbGrupoUsuarioPropertiesChange(Sender: TObject);
    procedure btnGuardarClick(Sender: TObject);
    procedure btnChangeIdClick(Sender: TObject);
    procedure actGuardarExecute(Sender: TObject);
    procedure actSalirExecute(Sender: TObject);
    procedure actGuardarLayoutExecute(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word;
                          Shift: TShiftState);
//    procedure InspectorEditButtonClick(Sender: TObject;
//                                       Item: TJvCustomInspectorItem);
  private
    FBools            : TList<PBoolean>;
    FInts             : TList<PInteger>;
    FStrs             : TList<PString>;
    FAmbitos: TAmbitosAppParam;
    FValoresOriginales: TDictionary<string, string>;
    FParametrosEdicion: IParametrosEdicion;
    FRepositorioPersistencia: IRepositorioAppParam;
    FCargandoParametros: Boolean;
    FIdiomaInspectorAnterior: string;
    FProcesandoIdioma: Boolean;
    // Idioma de la sesión si no se guarda el que se está probando.
    FIdiomaSesion: string;
    // False hasta que el ámbito del desplegable se carga sin error: sin
    // carga correcta el inspector no se edita ni se guarda.
    FCargaCorrecta: Boolean;
    // Ámbito cuyos valores muestra el inspector (-1 antes de la carga).
    FIndiceAmbito: Integer;
    FValidandoNumero: Boolean;
    // True si la última validación rechazó un número: quien la provocó
    // (guardar, cerrar o cambiar de ámbito) no sigue adelante.
    FNumeroInvalido: Boolean;
    procedure AjustarColumnaNombres(Sender: TObject);
    procedure MostrarNombreCompleto(Sender: TObject; Shift: TShiftState;
      X, Y: Integer);
    procedure AvisarNoEditable(AItem: TJvCustomInspectorItem);
    procedure InspectorSoltarRaton(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure InspectorPulsarTecla(Sender: TObject; var Key: Char);
    procedure ValidarNumero(Sender: TObject; Item: TJvCustomInspectorItem;
      var NewValue: string; var AllowChange: Boolean);
    function IntervalosCorrectos: Boolean;
    function ConfirmarCambiosPendientes(const APregunta: string): Boolean;
    procedure SeleccionarAmbitoSinEvento(AIndice: Integer);
    procedure VolverAHeredar(Sender: TObject);
    procedure InspectorAntesEditar(Sender: TObject;
      Item: TJvCustomInspectorItem; Edit: TCustomEdit);
    procedure InspectorAntesCrearItem(Sender: TObject;
      Data: TJvCustomInspectorData;
      var ItemClass: TJvInspectorItemClass);
    function DescripcionParametroInspector(
      const AParametro: TParamInfo): string;
    procedure InspectorItemEdit(Sender: TJvCustomInspector;
                                Item: TJvCustomInspectorItem;
                                var DisplayStr: string);
    procedure InspectorItemValueChanged(
      Sender: TObject;
      Item: TJvCustomInspectorItem);
    procedure CapturarValoresOriginales;
    function  HayCambiosPendientes: Boolean;
    procedure LimpiarMemoria;
    procedure ResetearADefectos;
    function  ObtenerCategoria(const NombreCat: string)
                : TJvInspectorCustomCategoryItem;
    function AmbitoSeleccionado: string;
    function  BuscarItemPorNombre(ItemPadre: TJvCustomInspectorItem;
                const Nombre: string): TJvCustomInspectorItem;
    procedure FiltrarVerticalGrid(Grid: TJvInspector; Texto: string);
    procedure AplicarBloqueoParametros;
    function UsuarioPuedeEditarParametro(const ANombre: string): Boolean;
    function NombreCategoriaInspector(
      const AParametro: TParamInfo): string;
    function CrearItemInspector(
      ACategoria: TJvInspectorCustomCategoryItem;
      const AParametro: TParamInfo): TJvCustomInspectorItem;
    procedure ConfigurarItemCadena(
      AItem: TJvCustomInspectorItem;
      const ANombre: string);
    procedure ValidarFormulaCodigoArticulo;
    procedure ValidarDelimitadoresLector;
    procedure ValidarPatronLoteRecepcion;
    procedure ValidarListasRegalos;
    procedure AgregarParametroInspector(const AParametro: TParamInfo);
    procedure ConfigurarVisibilidadParametro(
      AItem: TJvCustomInspectorItem);
    procedure InicializarValoresApiHistoricos(
      var AValores: TValoresApiHistoricos);
    procedure RegistrarValorApiHistorico(
      const ANombre, AValor: string;
      var AValores: TValoresApiHistoricos);
    procedure AplicarValorInspector(
      AInspector: TJvInspector;
      const ANombre, AValor: string);
    procedure AplicarValorHistorico(
      AInspector: TJvInspector;
      const ANombre, AValorFotos, AValorRecuentos: string;
      AConfigurado: Boolean);
    procedure AplicarValoresPerfil(
      AInspector: TJvInspector;
      const AValores: TValoresPerfilAppParam;
      var AValoresApi: TValoresApiHistoricos);
    procedure AplicarValoresApiHistoricos(
      AInspector: TJvInspector;
      var AValores: TValoresApiHistoricos);
    procedure CargarParametros(Grid: TJvInspector;
                               const pUsuario, pGrupo: string);
    procedure CargarParametrosAmbito(const AUsuario, AGrupo: string);
    procedure ActualizarEdicionParametros;
    procedure ConstruirInspector;
    procedure InicializarCambiosParametros(
      var ACambios: TCambiosAppParam);
    procedure ClasificarCambioParametro(
      AItem: TJvCustomInspectorItem;
      var ACambios: TCambiosAppParam);
    procedure ClasificarCambiosInspector(
      var ACambios: TCambiosAppParam);
    procedure ActualizarOriginalesParametros(
      const AValores: TValoresPerfilAppParam);
    procedure GuardarCambiosPerfil(
      const AAmbito: string;
      const AValores: TValoresPerfilAppParam);
    procedure AplicarCambiosPrestaShopGuardados(
      const AAmbito: string;
      const AValores: TValoresPerfilAppParam);
    function AmbitoMensajeGuardado(
      const AAmbito: string;
      const ACambios: TCambiosAppParam): string;
    procedure RecargarParametrosGuardados(
      const AAmbito: string;
      const ACambios: TCambiosAppParam);
    procedure RegistrarCambioVerifactuGuardado(
      const AAmbito: string;
      const ACambios: TCambiosAppParam);
    procedure MostrarResultadoGuardado(
      const AAmbito: string;
      const ACambios: TCambiosAppParam);
    procedure GuardarLayout;
    procedure RestaurarLayout;
    procedure AplicarIdiomaInterfaz(const AIdioma: string);
    procedure RestaurarIdiomaSesion;
    function EsIdiomaDescargable(const AIdioma: string): Boolean;
    function ValorParametroInspector(
      const ANombre, ADefecto: string): string;

    // Handlers de listas desplegables
    procedure GetFormulasCodigoArticuloList(
      Sender: TJvCustomInspectorItem;
      Strings: TStrings);
    procedure GetImpresorasInformesList(Sender: TJvCustomInspectorItem;
                                        Strings: TStrings);
    procedure GetIdiomasList(Sender: TJvCustomInspectorItem;
                             Strings: TStrings);
    procedure GetTemasList(Sender: TJvCustomInspectorItem;
                           Strings: TStrings);
    procedure GetPaletasList(Sender: TJvCustomInspectorItem;
                              Strings: TStrings);
    procedure GetDegradadosBordesList(Sender: TJvCustomInspectorItem;
                                      Strings: TStrings);
    procedure GetModosVentanasList(Sender: TJvCustomInspectorItem;
      Strings: TStrings);
    procedure GetModosCalculoPrecioList(Sender: TJvCustomInspectorItem;
      Strings: TStrings);
    procedure GetMotoresBaseDatosList(Sender: TJvCustomInspectorItem;
                                      Strings: TStrings);
    procedure GetTarifasMayorList(Sender: TJvCustomInspectorItem;
      Strings: TStrings);
    procedure GetTemporadasList(Sender: TJvCustomInspectorItem;
                                Strings: TStrings);
    procedure GetNifsEmpresasList(Sender: TJvCustomInspectorItem;
                                  Strings: TStrings);
    procedure GetModosVerifactuList(Sender: TJvCustomInspectorItem;
                                    Strings: TStrings);
    procedure GetPatronesLoteRecepcionList(Sender: TJvCustomInspectorItem;
      Strings: TStrings);
    // Handler para el botón de selección de carpeta
//    procedure OnDirButtonClick(Sender: TObject;
//                               Index: Integer);
    procedure LlenarAmbitos(const AOpciones: TAmbitosAppParam);
    function OrigenesParametros: TArray<TOrigenInspector>;
    procedure PonerOrigenes(const AOrigenes: TArray<TOrigenInspector>);
  public
    procedure AplicarTraduccionActual; override;
    function CloseQuery: Boolean; override;
    function IsShortCut(var Message: TWMKey): Boolean; override;
    constructor Create(
      AOwner: TComponent;
      const AContexto: TContextoAutorizacionPantalla;
      const ARepositorio: IRepositorioAppParam); reintroduce; overload;
  end;

implementation

{$R *.dfm}

uses
  System.Types, inLibMensajesVcl, inLibTemaAplicacion, inLibLectorScanner,
  inLibDesplegableRaton,
  StrUtils, System.Math, Vcl.Printers, inLibAppParam, inLibParametrosBase,
   dxSkinsLookAndFeelPainter,
   dxSkinsDefaultPainters, dxSkinsForm,
  FileCtrl, inLibPathTokens,               // SelectDirectory
   inLibLayoutForm, inLibVerifactu, inLibViraCashApi,
  inLibPosicionFormulario,
   inLibMsgConfiguracion, inLibMsgComun,
   inLibTraducciones, inLibTraduccionesIntf,
   inLibTraduccionesDescargaPersistenciaIntf,
   inMtoModalDescargaTraduccion, inLibLogIntf,
   inLibComprasSesionesCodigoArticulo,
   UniDataConfiguracionPantalla,
   UniDataTraduccionesDescargaRepositorio,
   UniDataPrestaShopEncolado, inLibResplandorBordesVcl,
   inLibMotorBaseDatos, inLibTrazabilidad, inLibReparaciones,
   inLibTrufaClasificacion,
   inLibMsgTrazabilidad, inLibErroresBBDD,
   inLibTraduccionesFastReport,
   inLibMargenTarifa, inLibListasRegalos, inLibMsgListasRegalos;

type
  // Undo devuelve al editor en línea el valor vigente del parámetro.
  TItemInspectorAcceso = class(TJvCustomInspectorItem);

  TInspectorDatoPrivado = class(TJvInspectorStringItem)
  private
    FDibujando: Boolean;
  protected
    function GetDisplayValue: string; override;
  public
    procedure DrawValue(const ACanvas: TCanvas); override;
  end;

  // FZ-ISSUE-2515: enseña el modo traducido y guarda el valor de siempre.
  TInspectorModoPrecio = class(TJvInspectorStringItem)
  protected
    function GetDisplayValue: string; override;
    procedure SetDisplayValue(const Value: string); override;
  end;

function TInspectorDatoPrivado.GetDisplayValue: string;
begin
  // JVCL usa DisplayValue también para cargar y deshacer en el editor.
  Result := inherited GetDisplayValue;
  if (FDibujando or not Editing) and (Result <> '') then
    Result := '********';
end;

procedure TInspectorDatoPrivado.DrawValue(const ACanvas: TCanvas);
begin
  FDibujando := True;
  try
    inherited;
  finally
    FDibujando := False;
  end;
end;

procedure TfrmMtoAppParam.InspectorAntesEditar(Sender: TObject;
  Item: TJvCustomInspectorItem; Edit: TCustomEdit);
begin
  // Antes de que JVCL haga visible el editor y le asigne el valor.
  if (Item is TInspectorDatoPrivado) and (Edit is TEdit) then
    TEdit(Edit).PasswordChar := '*';
end;

function TInspectorModoPrecio.GetDisplayValue: string;
begin
  Result := inherited GetDisplayValue;
  if SameText(Result, MODO_CALCULO_PRECIO_COEFICIENTE) then
    Result := SModoPrecioCoeficiente
  else if SameText(Result, MODO_CALCULO_PRECIO_MARGEN) then
    Result := SModoPrecioMargen;
end;

procedure TInspectorModoPrecio.SetDisplayValue(const Value: string);
var
  sValor: string;
begin
  sValor := Value;
  if SameText(Value, SModoPrecioCoeficiente) then
    sValor := MODO_CALCULO_PRECIO_COEFICIENTE
  else if SameText(Value, SModoPrecioMargen) then
    sValor := MODO_CALCULO_PRECIO_MARGEN;
  inherited SetDisplayValue(sValor);
end;

function ErrorNumeroParametro(
  const ANombre, ADescripcion, ATexto: string): string;
var
  iMaximo: Integer;
  iMinimo: Integer;
  iNumero: Integer;
begin
  Result := '';
  if not TryStrToInt(Trim(ATexto), iNumero) then
    Result := Format(SNumeroParametroInvalido, [ADescripcion])
  else if IntervaloParametroAplicacion(ANombre, iMinimo, iMaximo) and
    ((iNumero < iMinimo) or (iNumero > iMaximo)) then
    if iMaximo = MaxInt then
      Result := Format(SNumeroParametroMinimo, [ADescripcion, iMinimo])
    else
      Result := Format(
        SNumeroParametroIntervalo, [ADescripcion, iMinimo, iMaximo]);
end;

procedure TfrmMtoAppParam.InspectorAntesCrearItem(
  Sender: TObject;
  Data: TJvCustomInspectorData;
  var ItemClass: TJvInspectorItemClass);
begin
  if SameText(Data.Name, PARAMETRO_DEGRADADO_BORDES) then
    ItemClass := TInspectorDegradadoBordes
  else if SameText(Data.Name, PARAMETRO_MARGEN_TARIFAS_COEFICIENTE) then
    ItemClass := TInspectorModoPrecio
  else if SameText(Data.Name, 'appPrestaShopApiKey') or
          SameText(Data.Name, 'appPrestaShopUrl') or
          SameText(Data.Name, 'appPrestaShopClaveListasRegalos') then
    ItemClass := TInspectorDatoPrivado;
end;

function TfrmMtoAppParam.DescripcionParametroInspector(
  const AParametro: TParamInfo): string;
var
  Parametro: TParamInfo;
begin
  Parametro := AParametro;
  // La definición puede haberse creado con otro idioma activo.
  if SameText(Parametro.Nombre, 'appIdioma') then
    Parametro.Descripcion := SDescripcionParametroIdioma;
  Result := TraducirDescripcionParametro('inMtoAppParam', Parametro);
  if EsParametroInstalacionListas(AParametro.Nombre) then
    Result := Result + SDescripcionParametrosInstalacionListas;
end;

function CambioPrestaShopRequiereReencolado(
  const ANombre: string): Boolean;
begin
  Result := SameText(
    ANombre,
    'appPrestaShopSincronizarStockPrecios') or
    SameText(ANombre, 'appPrestaShopCrearArticulos') or
    SameText(ANombre, 'appPrestaShopActivo') or
    SameText(ANombre, 'appPrestaShopStockActivo') or
    SameText(ANombre, 'appPrestaShopUrl') or
    SameText(ANombre, 'appPrestaShopApiKey') or
    SameText(ANombre, 'appPrestaShopTarifa') or
    SameText(ANombre, 'appPrestaShopReglaIvaNormal') or
    SameText(ANombre, 'appPrestaShopReglaIvaReducido') or
    SameText(ANombre, 'appPrestaShopReglaIvaSuperreducido') or
    SameText(ANombre, 'appPrestaShopReglaIvaExento') or
    SameText(ANombre, 'appPrestaShopEmpresa') or
    SameText(ANombre, 'appPrestaShopIdTienda') or
    SameText(ANombre, 'appPrestaShopIdIdioma') or
    SameText(ANombre, 'appPrestaShopIdCategoriaRaiz');
end;

function ValoresIncluyenReencoladoPrestaShop(
  const AValores: TValoresPerfilAppParam): Boolean;
var
  oValor: TValorPerfilAppParam;
begin
  Result := False;
  for oValor in AValores do
    Result := Result or
      CambioPrestaShopRequiereReencolado(oValor.Subclave);
end;

function EsAmbitoSesionParametros(
  const AAmbito, AUsuario, AGrupo, ATodos: string): Boolean; forward;

constructor TfrmMtoAppParam.Create(
  AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const ARepositorio: IRepositorioAppParam);
begin
  FRepositorioPersistencia := ARepositorio;
  ValidarDependenciaConfiguracion(
    FRepositorioPersistencia,
    'persistencia de parámetros de aplicación');
  inherited Create(AOwner, AContexto);
end;

procedure RegistrarCambioConfiguracionVerifactuSeguro(
  const ARegistroLog: IRegistroLog;
  const AParametrosApp: IParametrosAplicacion;
  AConexion: TUniConnection;
  const AUsuario: string;
  const ADetalle: string);
begin
  try
    if AConexion <> nil then
      RegistrarEventoVerifactu(AParametrosApp, AConexion, AUsuario,
        cEventoNoVerifactuCambioConfig,
        'Cambio de configuración Verifactu', ADetalle);
  except
    on E: Exception do
      ARegistroLog.RegistrarError(
        'No se pudo registrar el cambio de configuración Verifactu: ' +
        E.Message);
  end;
end;

function TfrmMtoAppParam.UsuarioPuedeEditarParametro(
  const ANombre: string): Boolean;
begin
  // El acceso al formulario sólo permite personalizar la presentación.
  Result := SameText(IdentidadSesion.GrupoRaiz, 'S') or
    MatchText(ANombre, ['appModoVentanas', 'appTema', 'appPaleta',
      PARAMETRO_MAXIMIZAR_MANTENIMIENTOS, PARAMETRO_DEGRADADO_BORDES,
      'appIdioma', 'appVerMiniaturasGrids', 'appStockOcultarCeros',
      'appFormatoHojaCalculo', 'appDirExcel', 'appDirPDF',
      'appImpresoraInformes', 'appImpresoraEsperaSegundos',
      PARAMETRO_EDITOR_TAMANO_FUENTE, PARAMETRO_EDITOR_TABULACION,
      PARAMETRO_EDITOR_GUIA, PARAMETRO_EDITOR_NUMEROS_LINEA,
      PARAMETRO_EDITOR_SANGRIA, PARAMETRO_EDITOR_AJUSTAR_LINEAS]);
  if EsParametroInstalacionListas(ANombre) then
    Result := Result and SameText(AmbitoSeleccionado, oAll);
end;

// -----------------------------------------------------------------------
// CICLO DE VIDA
// -----------------------------------------------------------------------

// FZ-ISSUE-2167: aprovechar la anchura al maximizar sin tapar los valores
// ni reducir una anchura mayor elegida por el usuario.
procedure TfrmMtoAppParam.AjustarColumnaNombres(Sender: TObject);
var
  i, j, iAncho, iDisponible: Integer;
  oCategoria: TJvCustomInspectorItem;
begin
  iAncho := JvInspector1.Divider;
  iDisponible := JvInspector1.ClientWidth - MulDiv(320, CurrentPPI, 96);
  Canvas.Font.Assign(JvInspectorDotNETPainter1.NameFont);
  for i := 0 to JvInspector1.Root.Count - 1 do
  begin
    oCategoria := JvInspector1.Root.Items[i];
    for j := 0 to oCategoria.Count - 1 do
      iAncho := Max(iAncho, Canvas.TextWidth(
        oCategoria.Items[j].DisplayName) + MulDiv(60, CurrentPPI, 96));
  end;
  if iDisponible > MulDiv(150, CurrentPPI, 96) then
    JvInspector1.Divider := Min(iAncho, iDisponible);
end;

// El nombre que no cabe se lee entero al dejar el ratón encima.
procedure TfrmMtoAppParam.MostrarNombreCompleto(Sender: TObject;
  Shift: TShiftState; X, Y: Integer);
var
  i: Integer;
  oItem: TJvCustomInspectorItem;
  sNombre: string;
begin
  sNombre := '';
  Canvas.Font.Assign(JvInspectorDotNETPainter1.NameFont);
  for i := JvInspector1.TopIndex to JvInspector1.VisibleCount - 1 do
  begin
    oItem := JvInspector1.VisibleItems[i];
    if (X < JvInspector1.Divider) and
       PtInRect(oItem.Rects[iprItem], Point(X, Y)) and
       (Canvas.TextWidth(oItem.DisplayName) + MulDiv(40, CurrentPPI, 96) >
        JvInspector1.Divider) then
      sNombre := oItem.DisplayName;
  end;
  if JvInspector1.Hint <> sNombre then
  begin
    Application.CancelHint;
    JvInspector1.Hint := sNombre;
  end;
end;

// FZ-ISSUE-2392: un valor que no se puede cambiar no abría el editor ni
// decía por qué.
procedure TfrmMtoAppParam.AvisarNoEditable(AItem: TJvCustomInspectorItem);
begin
  if FCargaCorrecta and Assigned(AItem) and
     not (AItem is TJvInspectorCustomCategoryItem) and
     (AItem.ReadOnly or JvInspector1.ReadOnly) then
  begin
    if EsParametroInstalacionListas(AItem.Name) and
       SameText(IdentidadSesion.GrupoRaiz, 'S') then
      ShowMessage_fza(SAvisoParametroSoloTodos)
    else
      ShowMessage_fza(SAvisoParametroSoloAdministrador);
  end;
end;

procedure TfrmMtoAppParam.InspectorSoltarRaton(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  i: Integer;
  oItem: TJvCustomInspectorItem;
begin
  oItem := nil;
  for i := JvInspector1.TopIndex to JvInspector1.VisibleCount - 1 do
    if PtInRect(JvInspector1.VisibleItems[i].Rects[iprValueArea],
         Point(X, Y)) then
      oItem := JvInspector1.VisibleItems[i];
  if Button = mbLeft then
    AvisarNoEditable(oItem);
end;

procedure TfrmMtoAppParam.InspectorPulsarTecla(Sender: TObject;
  var Key: Char);
begin
  if Key >= ' ' then
    AvisarNoEditable(JvInspector1.Selected);
end;

procedure TfrmMtoAppParam.FormCreate(Sender: TObject);
var
  Proveedor: IProveedorParametrosEdicion;
begin
  inherited;
  if not Supports(Owner, IProveedorParametrosEdicion, Proveedor) then
    raise Exception.Create(SErrorProveedorEdicionParametrosNoConfigurado);
  FParametrosEdicion := Proveedor.ParametrosAppEdicion;
  ValidarDependenciaConfiguracion(
    FRepositorioPersistencia,
    'persistencia de parámetros de aplicación');
  if not Assigned(FParametrosEdicion) then
    raise Exception.Create(
      SErrorParametrosAplicacionEditablesNoConfigurados);
  if jvntrstb1 <> nil then
    jvntrstb1.EnterAsTab := False;
  FBools             := TList<PBoolean>.Create;
  FInts              := TList<PInteger>.Create;
  FStrs              := TList<PString>.Create;
  FValoresOriginales := TDictionary<string, string>.Create;
  AplicarPintorSkin(JvInspector1, JvInspectorDotNETPainter1);
  CrearMenuHerencia(JvInspector1, AmbitoSeleccionado, VolverAHeredar);
  AsegurarAperturaConRaton(cmbGrupoUsuario);
  JvInspector1.OnItemEdit := InspectorItemEdit;
  JvInspector1.BeforeItemCreate := InspectorAntesCrearItem;
  JvInspector1.BeforeEdit := InspectorAntesEditar;
  JvInspector1.OnItemValueChanged := InspectorItemValueChanged;
  JvInspector1.OnItemValueChanging := ValidarNumero;
  JvInspector1.ShowHint := True;
  JvInspector1.OnMouseMove := MostrarNombreCompleto;
  JvInspector1.OnMouseUp := InspectorSoltarRaton;
  JvInspector1.OnKeyPress := InspectorPulsarTecla;
  FIndiceAmbito := -1;
  FIdiomaInspectorAnterior := IDIOMA_ESPANOL;
  if Assigned(Traducciones) then
    FIdiomaSesion := Traducciones.Idioma;
//  JvInspector1.OnEditButtonClick := InspectorEditButtonClick;
end;

// Un número mal escrito o fuera de su intervalo no llega al parámetro: se
// avisa con una ventanita y el editor recupera el valor que tenía
// (FZ-ISSUE-2085 y FZ-ISSUE-2086).
procedure TfrmMtoAppParam.ValidarNumero(Sender: TObject;
  Item: TJvCustomInspectorItem; var NewValue: string;
  var AllowChange: Boolean);
var
  sError: string;
begin
  if Assigned(Item.Data) and (Item.Data.TypeInfo.Kind = tkInteger) then
  begin
    sError := ErrorNumeroParametro(
      Item.Name, NombreSinOrigen(Item.DisplayName), NewValue);
    AllowChange := sError = '';
    if AllowChange then
      NewValue := Trim(NewValue)
    else
    begin
      FNumeroInvalido := True;
      TItemInspectorAcceso(Item).Undo;
      if not FValidandoNumero then
      begin
        FValidandoNumero := True;
        try
          ShowMessage_fza(sError);
        finally
          FValidandoNumero := False;
        end;
      end;
    end;
  end;
end;

// Los valores guardados antes de existir la validación pueden seguir fuera
// de su intervalo: se piden corregidos antes de guardar.
function TfrmMtoAppParam.IntervalosCorrectos: Boolean;
var
  aParametros: TArray<TParamInfo>;
  iMaximo: Integer;
  iMinimo: Integer;
  iValor: Integer;
  oItem: TJvCustomInspectorItem;
  rParametro: TParamInfo;
begin
  Result := True;
  aParametros := FParametrosEdicion.ListarDefiniciones;
  for rParametro in aParametros do
  begin
    if Result and (rParametro.Tipo = tpInteger) and
       IntervaloParametroAplicacion(
         rParametro.Nombre, iMinimo, iMaximo) and
       UsuarioPuedeEditarParametro(rParametro.Nombre) then
    begin
      oItem := BuscarItemPorNombre(JvInspector1.Root, rParametro.Nombre);
      if Assigned(oItem) and Assigned(oItem.Data) and
         (oItem.Data.TypeInfo.Kind = tkInteger) then
      begin
        iValor := oItem.Data.AsOrdinal;
        if (iValor < iMinimo) or (iValor > iMaximo) then
        begin
          Result := False;
          if iMaximo = MaxInt then
            ShowMessage_fza(Format(SNumeroParametroMinimo,
              [NombreSinOrigen(oItem.DisplayName), iMinimo]))
          else
            ShowMessage_fza(Format(
              SNumeroParametroFueraIntervalo,
              [NombreSinOrigen(oItem.DisplayName), iValor, iMinimo,
               iMaximo]));
        end;
      end;
    end;
  end;
end;

// Cerrar o cambiar de ámbito con cambios sin guardar pregunta antes
// (FZ-ISSUE-2087). Devuelve False si hay que quedarse donde se estaba.
function TfrmMtoAppParam.ConfirmarCambiosPendientes(
  const APregunta: string): Boolean;
begin
  Result := True;
  if FCargaCorrecta and btnGuardar.Enabled and
     not FCargandoParametros and not FProcesandoIdioma then
  begin
    FNumeroInvalido := False;
    if HayCambiosPendientes and not FNumeroInvalido then
    begin
      case MessageDlg_fza(APregunta, mtConfirmation,
        [mbYes, mbNo, mbCancel], 0, mbCancel) of
        mrYes:
          begin
            btnGuardarClick(Self);
            Result := not HayCambiosPendientes;
          end;
        mrNo:
          Result := True;
      else
        Result := False;
      end;
    end;
    Result := Result and not FNumeroInvalido;
  end;
  if Result then
    RestaurarIdiomaSesion;
end;

function TfrmMtoAppParam.CloseQuery: Boolean;
begin
  Result := inherited CloseQuery;
  if Result and cmbGrupoUsuario.DroppedDown then
  begin
    cmbGrupoUsuario.DroppedDown := False;
    Result := False;
  end
  else if Result then
    Result := ConfirmarCambiosPendientes(
      SPreguntaGuardarAlCerrarParametros);
end;

procedure TfrmMtoAppParam.VolverAHeredar(Sender: TObject);
var
  Clave, Ambito, Descripcion: string;
  Usuario: string;
  Cambios: TCambiosAppParam;
begin
  if FCargaCorrecta and btnGuardar.Enabled and
     PuedeAbrirParametrosAplicacion(Permisos) and PuedeHeredar(JvInspector1) then
  begin
    Clave := JvInspector1.Selected.Name;
    Ambito := AmbitoSeleccionado;
    Descripcion := NombreSinOrigen(JvInspector1.Selected.DisplayName);
    if (Ambito <> '') and UsuarioPuedeEditarParametro(Clave) and
       (MessageDlg_fza(Format(SPreguntaHeredarParametro,
         [Descripcion, Ambito]), mtConfirmation, [mbYes, mbNo],
         0, mbNo) = mrYes) and
       ConfirmarCambiosPendientes(SPreguntaOtrosCambios) then
    begin
      PerfilesEscritura.EliminarPerfil(Ambito, 'frmMtoAppParam', Clave);
      InicializarCambiosParametros(Cambios);
      Cambios.Guardados := 1;
      SetLength(Cambios.ValoresPerfil, 1);
      Cambios.ValoresPerfil[0].Subclave := Clave;
      Cambios.CambioVerifactu := StartsText('appVerifactu', Clave) or
        StartsText('appNoVerifactu', Clave) or StartsText('appSii', Clave);
      Cambios.CambioTrazabilidad :=
        MatchText(Clave, [PARAMETRO_GARANTIAS, PARAMETRO_REPARACIONES,
          PARAMETRO_TRAZABILIDAD_LOTES, PARAMETRO_TRAZABILIDAD_SERIES]);
      AplicarCambiosPrestaShopGuardados(Ambito, Cambios.ValoresPerfil);
      RecargarParametrosGuardados(Ambito, Cambios);
      RegistrarCambioVerifactuGuardado(Ambito, Cambios);
      Usuario := '';
      if FAmbitos[FIndiceAmbito].EsUsuario then
        Usuario := Ambito;
      CargarParametrosAmbito(Usuario, FAmbitos[FIndiceAmbito].Grupo);
    end;
  end;
end;

procedure TfrmMtoAppParam.SeleccionarAmbitoSinEvento(AIndice: Integer);
begin
  cmbGrupoUsuario.Properties.OnChange := nil;
  try
    cmbGrupoUsuario.ItemIndex := AIndice;
  finally
    cmbGrupoUsuario.Properties.OnChange := cmbGrupoUsuarioPropertiesChange;
  end;
end;

function TfrmMtoAppParam.IsShortCut(var Message: TWMKey): Boolean;
var
  Item: TItemInspectorAcceso;
begin
  // El atajo de Salir recibe Esc antes que el editor de JVCL.
  Item := TItemInspectorAcceso(JvInspector1.Selected);
  if (Message.CharCode = VK_ESCAPE) and Assigned(Item) and
     Item.DroppedDown then
  begin
    Item.CloseUp(False);
    Result := True;
  end
  else
    Result := inherited IsShortCut(Message);
end;

procedure TfrmMtoAppParam.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  ControlActivo: TWinControl;
  EsBoton      : Boolean;
  EsInspector  : Boolean;
begin
  // ShowModal deshabilita el principal, cuyo Ctrl+F4 cierra pestañas.
  // El diálogo atiende su propio atajo y respeta los cambios pendientes.
  if (Key = VK_F4) and (Shift = [ssCtrl]) then
  begin
    Key := 0;
    actSalirExecute(Self);
  end
  else if (Key = VK_RETURN) and
     not cmbGrupoUsuario.DroppedDown and
     not cmbGrupoUsuario.Focused and not edtBusqueda.Focused and
     (not (ssCtrl in Shift)) and
     (not (ssAlt in Shift)) then
  begin
    ControlActivo := Screen.ActiveControl;
    EsBoton       := (ControlActivo <> nil) and
                     (ControlActivo is TcxButton);
    EsInspector   := (ControlActivo <> nil) and
                     ((ControlActivo = JvInspector1) or
                      JvInspector1.ContainsControl(ControlActivo));
    if (ControlActivo = edtBusqueda) or
       edtBusqueda.ContainsControl(ControlActivo) then
      edtBusquedaKeyDown(Sender, Key, Shift)
    else if (not EsBoton) and (not EsInspector) then
    begin
      Key := 0;
      if ActiveControl <> nil then
        SelectNext(ActiveControl, not (ssShift in Shift), True)
      else
        SelectNext(Self, True, True);
    end;
  end;
end;

procedure TfrmMtoAppParam.FormDestroy(Sender: TObject);
begin
  FCargandoParametros := True;
  JvInspector1.BeforeEdit := nil;
  JvInspector1.OnItemValueChanged := nil;
  JvInspector1.OnItemValueChanging := nil;
  JvInspector1.Root.Clear;
  FParametrosEdicion := nil;
  FRepositorioPersistencia := nil;
  LimpiarMemoria;
  FreeAndNil(FBools);
  FreeAndNil(FInts);
  FreeAndNil(FStrs);
  FreeAndNil(FValoresOriginales);
  inherited;
end;

procedure TfrmMtoAppParam.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  inherited;
  // Sin caFree: el form se muestra con ShowModal y lo libera el caller
  // (FreeAndNil). caFree aqui provocaba Release + FreeAndNil dobles y
  // el boton X no cerraba la ventana a la primera (bug M2).
end;

procedure TfrmMtoAppParam.LimpiarMemoria;
var
  pB: PBoolean; pI: PInteger; pS: PString;
begin
  for pB in FBools do Dispose(pB);  FBools.Clear;
  for pI in FInts  do Dispose(pI);  FInts.Clear;
  for pS in FStrs  do Dispose(pS);  FStrs.Clear;
end;

// -----------------------------------------------------------------------
// CONSTRUCCIÓN DEL INSPECTOR
// -----------------------------------------------------------------------

function TfrmMtoAppParam.ObtenerCategoria(
  const NombreCat: string): TJvInspectorCustomCategoryItem;
var
  i: Integer;
begin
  Result := nil;
  i := 0;
  while (i < JvInspector1.Root.Count) and (Result = nil) do
  begin
    if (JvInspector1.Root.Items[i] is TJvInspectorCustomCategoryItem) and
       SameText(JvInspector1.Root.Items[i].DisplayName, NombreCat) then
      Result := TJvInspectorCustomCategoryItem(JvInspector1.Root.Items[i]);
    Inc(i);
  end;
  if Result = nil then
  begin
    Result := TJvInspectorCustomCategoryItem.Create(JvInspector1.Root, nil);
    Result.DisplayName := NombreCat;
    Result.Expanded    := True;
  end;
end;

function TfrmMtoAppParam.NombreCategoriaInspector(
  const AParametro: TParamInfo): string;
begin
  Result := TraducirCategoriaParametro(
    'inMtoAppParam',
    AParametro.Categoria);
end;

function TfrmMtoAppParam.CrearItemInspector(
  ACategoria: TJvInspectorCustomCategoryItem;
  const AParametro: TParamInfo): TJvCustomInspectorItem;
var
  pBool: PBoolean;
  pInt: PInteger;
  pStr: PString;
begin
  Result := nil;
  case AParametro.Tipo of
    tpBoolean:
      begin
        New(pBool);
        FBools.Add(pBool);
        pBool^ := SameText(AParametro.ValorPorDefecto, 'True') or
          (AParametro.ValorPorDefecto = '1');
        Result := TJvInspectorVarData.New(
          ACategoria, AParametro.Nombre, TypeInfo(Boolean), pBool);
        if Result is TJvInspectorBooleanItem then
          TJvInspectorBooleanItem(Result).ShowAsCheckBox := True;
      end;
    tpInteger:
      begin
        New(pInt);
        FInts.Add(pInt);
        pInt^ := StrToIntDef(AParametro.ValorPorDefecto, 0);
        Result := TJvInspectorVarData.New(
          ACategoria, AParametro.Nombre, TypeInfo(Integer), pInt);
      end;
    tpString:
      begin
        New(pStr);
        FStrs.Add(pStr);
        pStr^ := AParametro.ValorPorDefecto;
        Result := TJvInspectorVarData.New(
          ACategoria, AParametro.Nombre, TypeInfo(string), pStr);
      end;
  end;
end;

procedure TfrmMtoAppParam.ConfigurarItemCadena(
  AItem: TJvCustomInspectorItem;
  const ANombre: string);
begin
  if SameText(
       ANombre,
       CLAVE_FORMULA_CODIGO_ARTICULO_SESION) then
  begin
    AItem.Flags := AItem.Flags +
      [iifValueList, iifAllowNonListValues];
    AItem.OnGetValueList := GetFormulasCodigoArticuloList;
  end
  else if SameText(ANombre, 'appImpresoraInformes') then
  begin
    AItem.Flags := AItem.Flags +
      [iifValueList, iifAllowNonListValues];
    AItem.OnGetValueList := GetImpresorasInformesList;
  end
  else if SameText(ANombre, 'appTema') then
  begin
    AItem.Flags := AItem.Flags + [iifValueList];
    AItem.OnGetValueList := GetTemasList;
  end
  else if SameText(ANombre, 'appModoVentanas') then
  begin
    AItem.Flags := AItem.Flags + [iifValueList];
    AItem.OnGetValueList := GetModosVentanasList;
  end
  else if SameText(ANombre, PARAMETRO_DEGRADADO_BORDES) then
  begin
    AItem.Flags := AItem.Flags + [iifValueList];
    AItem.OnGetValueList := GetDegradadosBordesList;
  end
  else if SameText(ANombre, PARAMETRO_MARGEN_TARIFAS_COEFICIENTE) then
  begin
    AItem.Flags := AItem.Flags + [iifValueList];
    AItem.OnGetValueList := GetModosCalculoPrecioList;
  end
  else if SameText(ANombre, PARAMETRO_MOTOR_BASE_DATOS) then
  begin
    AItem.Flags := AItem.Flags + [iifValueList];
    AItem.OnGetValueList := GetMotoresBaseDatosList;
  end
  else if SameText(ANombre, 'appPaleta') then
  begin
    AItem.Flags := AItem.Flags +
      [iifValueList, iifAllowNonListValues];
    AItem.OnGetValueList := GetPaletasList;
  end
  else if SameText(ANombre, 'appIdioma') then
  begin
    AItem.Flags := AItem.Flags + [iifValueList];
    AItem.OnGetValueList := GetIdiomasList;
  end
  else if SameText(ANombre, PARAMETRO_TARIFA_VENTA_MAYOR) then
  begin
    AItem.Flags := AItem.Flags + [iifValueList];
    AItem.OnGetValueList := GetTarifasMayorList;
  end
  else if SameText(ANombre, 'appTemporadaDefecto') then
  begin
    AItem.Flags := AItem.Flags +
      [iifValueList, iifAllowNonListValues];
    AItem.OnGetValueList := GetTemporadasList;
  end
  else if SameText(ANombre, 'appVerifactuModo') then
  begin
    AItem.Flags := AItem.Flags + [iifValueList];
    AItem.OnGetValueList := GetModosVerifactuList;
  end
  else if SameText(ANombre, 'appVerifactuSifNif') then
  begin
    AItem.Flags := AItem.Flags +
      [iifValueList, iifAllowNonListValues];
    AItem.OnGetValueList := GetNifsEmpresasList;
  end
  else if StartsText('appDir', ANombre) then
    AItem.Flags := AItem.Flags + [iifEditButton]
  else if SameText(ANombre, PARAMETRO_PATRON_LOTE_RECEPCION) then
  begin
    AItem.Flags := AItem.Flags + [iifValueList, iifAllowNonListValues];
    AItem.OnGetValueList := GetPatronesLoteRecepcionList;
  end;
end;

procedure TfrmMtoAppParam.ValidarFormulaCodigoArticulo;
var
  oItem: TJvCustomInspectorItem;
begin
  oItem := BuscarItemPorNombre(
    JvInspector1.Root,
    CLAVE_FORMULA_CODIGO_ARTICULO_SESION);
  if Assigned(oItem) and Assigned(oItem.Data) then
    try
      TFormulaCodigoArticuloSesion.Validar(oItem.Data.AsString);
    except
      on E: EFormulaCodigoArticuloSesion do
      begin
        FNumeroInvalido := True;
        ShowMessage_fza(E.Message);
      end;
    end;
end;

procedure TfrmMtoAppParam.ValidarDelimitadoresLector;
var
  Delimitadores: TDelimitadoresLector;
begin
  if not TDelimitadoresLector.IntentarCrear(
    ValorParametroInspector(PARAMETRO_PREFIJO_LECTOR, PREFIJO_LECTOR_DEFECTO),
    ValorParametroInspector(PARAMETRO_SUFIJO_LECTOR, SUFIJO_LECTOR_DEFECTO),
    Delimitadores) then
    raise EValidacionBBDD.Create(SDelimitadoresLectorInvalidos);
end;

procedure TfrmMtoAppParam.ValidarPatronLoteRecepcion;
var
  oItem: TJvCustomInspectorItem;
begin
  oItem := BuscarItemPorNombre(JvInspector1.Root,
    PARAMETRO_PATRON_LOTE_RECEPCION);
  if Assigned(oItem) and Assigned(oItem.Data) and
     not PatronLoteRecepcionValido(oItem.Data.AsString) then
    raise EValidacionBBDD.Create(SErrorPatronLoteRecepcionNoValido);
end;

procedure TfrmMtoAppParam.AgregarParametroInspector(
  const AParametro: TParamInfo);
var
  oCategoria: TJvInspectorCustomCategoryItem;
  oItem: TJvCustomInspectorItem;
begin
  // Categoría vacía = parámetro histórico cargado solo como respaldo.
  if AParametro.Categoria <> '' then
  begin
    oCategoria := ObtenerCategoria(
      NombreCategoriaInspector(AParametro));
    oItem := CrearItemInspector(oCategoria, AParametro);
    oItem.DisplayName := DescripcionParametroInspector(AParametro);
    if AParametro.Tipo = tpString then
      ConfigurarItemCadena(oItem, AParametro.Nombre);
  end;
end;

procedure TfrmMtoAppParam.ConstruirInspector;
var
  oParametro: TParamInfo;
  aParametros: TArray<TParamInfo>;
begin
  aParametros := FParametrosEdicion.ListarDefiniciones;
  FCargandoParametros := True;
  JvInspector1.BeginUpdate;
  try
    JvInspector1.Root.Clear;
    LimpiarMemoria;
    for oParametro in aParametros do
      AgregarParametroInspector(oParametro);
    AplicarBloqueoParametros;
  finally
    JvInspector1.EndUpdate;
    FCargandoParametros := False;
  end;
end;

procedure TfrmMtoAppParam.ConfigurarVisibilidadParametro(
  AItem: TJvCustomInspectorItem);
begin
  AItem.ReadOnly := not UsuarioPuedeEditarParametro(AItem.Name);
  // F-LOTEC: los parámetros de lotes y series solo se ven con
  // su interruptor encendido.
  AItem.Hidden :=
    (SameText(AItem.Name, 'appPrestaShopApiKey') and
     (IdentidadSesion.GrupoRaiz <> 'S')) or
    not TActivacionTrazabilidad.Leer(ParametrosApp).ParametroVisible(
      AItem.Name);
end;

procedure TfrmMtoAppParam.AplicarBloqueoParametros;
var
  i: Integer;
  j: Integer;
  NodoPrincipal: TJvCustomInspectorItem;
  ParamItem: TJvCustomInspectorItem;
begin
  for i := 0 to JvInspector1.Root.Count - 1 do
  begin
    NodoPrincipal := JvInspector1.Root.Items[i];
    if NodoPrincipal is TJvInspectorCustomCategoryItem then
    begin
      for j := 0 to NodoPrincipal.Count - 1 do
      begin
        ParamItem := NodoPrincipal.Items[j];
        ConfigurarVisibilidadParametro(ParamItem);
      end;
    end;
  end;
end;

// -----------------------------------------------------------------------
// HANDLERS DE LISTAS
// -----------------------------------------------------------------------

procedure TfrmMtoAppParam.GetFormulasCodigoArticuloList(
  Sender: TJvCustomInspectorItem;
  Strings: TStrings);
begin
  Strings.Clear;
  Strings.Add(FORMULA_CODIGO_ARTICULO_SESION_DEFECTO);
  Strings.Add(FORMULA_CODIGO_ARTICULO_MODELO_PROVEEDOR);
end;

procedure TfrmMtoAppParam.GetImpresorasInformesList(
  Sender: TJvCustomInspectorItem; Strings: TStrings);
var
  i: Integer;
begin
  Strings.Clear;
  Strings.Add('');
  for i := 0 to Printer.Printers.Count - 1 do
    Strings.Add(Printer.Printers[i]);
end;

procedure TfrmMtoAppParam.GetIdiomasList(
  Sender: TJvCustomInspectorItem;
  Strings: TStrings);
var
  arrIdiomas: TCadenasAppParam;
  sIdioma: string;
begin
  Strings.Clear;
  Strings.Add(IDIOMA_ESPANOL);
  Strings.Add(IDIOMA_INGLES);
  Strings.Add(IDIOMA_CATALAN);
  Strings.Add(IDIOMA_CHINO_SIMPLIFICADO);
  Strings.Add(IDIOMA_ITALIANO);
  arrIdiomas := FRepositorioPersistencia.ListarIdiomas;
  for sIdioma in arrIdiomas do
  begin
    if (Trim(sIdioma) <> '') and
       (Strings.IndexOf(Trim(sIdioma)) < 0) then
    begin
      Strings.Add(Trim(sIdioma));
    end;
  end;
  if Strings.IndexOf(IDIOMA_PSEUDO) < 0 then
  begin
    Strings.Add(IDIOMA_PSEUDO);
  end;
end;
function TfrmMtoAppParam.EsIdiomaDescargable(
  const AIdioma: string): Boolean;
begin
  Result :=
    SameText(AIdioma, IDIOMA_INGLES) or
    SameText(AIdioma, IDIOMA_CATALAN) or
    SameText(AIdioma, IDIOMA_CHINO_SIMPLIFICADO) or
    SameText(AIdioma, IDIOMA_ITALIANO);
end;

function TfrmMtoAppParam.ValorParametroInspector(
  const ANombre, ADefecto: string): string;
var
  oItem: TJvCustomInspectorItem;
begin
  Result := ADefecto;
  oItem := BuscarItemPorNombre(JvInspector1.Root, ANombre);
  if Assigned(oItem) and Assigned(oItem.Data) then
    Result := oItem.Data.AsString;
end;

procedure TfrmMtoAppParam.AplicarIdiomaInterfaz(
  const AIdioma: string);
var
  aOrigenes: TArray<TOrigenInspector>;
  iFormulario: Integer;
begin
  if Assigned(Traducciones) then
  begin
    // Las marcas de origen se reconocen por su texto: se leen antes.
    aOrigenes := OrigenesParametros;
    Traducciones.EstablecerIdioma(AIdioma);
    Traducciones.Recargar;
    AplicarIdiomaFastReport(Traducciones.Idioma);
    for iFormulario := 0 to Screen.FormCount - 1 do
    begin
      if Screen.Forms[iFormulario] is TfrmBase then
        TfrmBase(Screen.Forms[iFormulario]).AplicarTraduccionActual;
    end;
    PonerOrigenes(aOrigenes);
    if Length(FAmbitos) > 0 then
    begin
      LlenarAmbitos(FAmbitos);
      SeleccionarAmbitoSinEvento(FIndiceAmbito);
    end;
  end;
end;

// El idioma se aplica al elegirlo para poder verlo. Si no se guarda, la
// sesión vuelve al que tenía (FZ-ISSUE-2474).
procedure TfrmMtoAppParam.RestaurarIdiomaSesion;
begin
  if Assigned(Traducciones) and (FIdiomaSesion <> '') and
     not SameText(Traducciones.Idioma, FIdiomaSesion) then
  begin
    FProcesandoIdioma := True;
    try
      try
        AplicarIdiomaInterfaz(FIdiomaSesion);
      except
        on E: Exception do
        begin
          RegistroLog.RegistrarError(
            'Vuelta al idioma ' + FIdiomaSesion + ': ' + E.Message);
          ShowMessage_fza(Format(
            SErrorSeleccionIdiomaNoAplicado,
            [FIdiomaSesion, E.Message]));
        end;
      end;
    finally
      FProcesandoIdioma := False;
    end;
  end;
end;

function TfrmMtoAppParam.OrigenesParametros: TArray<TOrigenInspector>;
var
  aParametros: TArray<TParamInfo>;
  i: Integer;
  oItem: TJvCustomInspectorItem;
begin
  Result := nil;
  if Assigned(FParametrosEdicion) then
  begin
    aParametros := FParametrosEdicion.ListarDefiniciones;
    SetLength(Result, Length(aParametros));
    for i := 0 to High(aParametros) do
    begin
      Result[i] := oiNinguno;
      oItem := BuscarItemPorNombre(JvInspector1.Root,
        aParametros[i].Nombre);
      if Assigned(oItem) then
        Result[i] := OrigenMostrado(oItem.DisplayName);
    end;
  end;
end;

procedure TfrmMtoAppParam.PonerOrigenes(
  const AOrigenes: TArray<TOrigenInspector>);
var
  aParametros: TArray<TParamInfo>;
  i: Integer;
  oItem: TJvCustomInspectorItem;
begin
  if Length(AOrigenes) > 0 then
  begin
    aParametros := FParametrosEdicion.ListarDefiniciones;
    for i := 0 to High(AOrigenes) do
    begin
      oItem := BuscarItemPorNombre(JvInspector1.Root,
        aParametros[i].Nombre);
      if Assigned(oItem) then
        PonerOrigen(oItem, AOrigenes[i]);
    end;
  end;
end;

procedure TfrmMtoAppParam.LlenarAmbitos(
  const AOpciones: TAmbitosAppParam);
begin
  cmbGrupoUsuario.Properties.OnChange := nil;
  try
    FAmbitos := PrepararAmbitos(cmbGrupoUsuario.Properties.Items,
      IdentidadSesion.Usuario, IdentidadSesion.Grupo, oAll, AOpciones);
  finally
    cmbGrupoUsuario.Properties.OnChange := cmbGrupoUsuarioPropertiesChange;
  end;
end;

procedure TfrmMtoAppParam.AplicarTraduccionActual;
var
  rParametro: TParamInfo;
  oItem: TJvCustomInspectorItem;
begin
  inherited;
  if Assigned(FParametrosEdicion) then
  begin
    JvInspector1.BeginUpdate;
    try
      for rParametro in FParametrosEdicion.ListarDefiniciones do
      begin
        oItem := BuscarItemPorNombre(JvInspector1.Root, rParametro.Nombre);
        if Assigned(oItem) then
        begin
          oItem.DisplayName := Copy(oItem.DisplayName, 1,
            Length(oItem.DisplayName) -
            Length(NombreSinOrigen(oItem.DisplayName))) +
            DescripcionParametroInspector(rParametro);
          if Assigned(oItem.Parent) then
            oItem.Parent.DisplayName := NombreCategoriaInspector(rParametro);
        end;
      end;
    finally
      JvInspector1.EndUpdate;
    end;
  end;
end;

procedure TfrmMtoAppParam.InspectorItemValueChanged(
  Sender: TObject;
  Item: TJvCustomInspectorItem);
var
  bAplicado: Boolean;
  bDescargar: Boolean;
  oInstalador: IInstaladorTraduccionesPersistencia;
  sError: string;
  sIdioma: string;
  sToken: string;
  sUrlBase: string;
begin
  if (not FCargandoParametros) and
     (not FProcesandoIdioma) and
     Assigned(Item) and
     Assigned(Item.Data) and
     SameText(Item.Name, 'appIdioma') then
  begin
    sIdioma := NormalizarIdiomaAplicacion(Item.Data.AsString);
    if not SameText(sIdioma, FIdiomaInspectorAnterior) then
    begin
      FProcesandoIdioma := True;
      try
        bAplicado := True;
        sError := '';
        try
          if EsIdiomaDescargable(sIdioma) then
          begin
            sUrlBase := Trim(
              ValorParametroInspector(
                'appApiUrl',
                cUrlViraCashApiDefecto));
            if sUrlBase = '' then
              sUrlBase := cUrlViraCashApiDefecto;
            sToken := Trim(
              ValorParametroInspector('appApiToken', ''));
            oInstalador := TInstaladorTraduccionesUniDAC.Create(
              ConexionPrincipal);
            bDescargar := not oInstalador.DisponibleLocalmente(
              sIdioma);
            bAplicado := TfrmModalDescargaTraduccion.Ejecutar(
              Self,
              oInstalador,
              sUrlBase,
              sToken,
              sIdioma,
              bDescargar,
              AplicarIdiomaInterfaz,
              sError);
          end
          else
            AplicarIdiomaInterfaz(sIdioma);
        except
          on E: Exception do
          begin
            bAplicado := False;
            sError := E.Message;
            RegistroLog.RegistrarError(
              'Aplicación del idioma ' + sIdioma + ': ' + E.Message);
          end;
        end;
        if bAplicado then
          FIdiomaInspectorAnterior := sIdioma
        else
        begin
          Item.DisplayValue := FIdiomaInspectorAnterior;
          ShowMessage_fza(
            Format(
              SErrorSeleccionIdiomaNoAplicado,
              [sIdioma, sError]));
        end;
      finally
        FProcesandoIdioma := False;
      end;
    end;
  end;
end;

procedure TfrmMtoAppParam.GetTemasList(
  Sender: TJvCustomInspectorItem; Strings: TStrings);
var
  I: Integer;
  LSorted: TStringList;
begin
  // Enumeración dinámica: muestra todos los skins registrados en la app
  LSorted := TStringList.Create;
  try
    LSorted.Sorted := True;
    LSorted.Duplicates := dupIgnore;
    for I := 0 to cxLookAndFeelPaintersManager.Count - 1 do
    begin
      if cxLookAndFeelPaintersManager[I].LookAndFeelStyle = lfsSkin then
        LSorted.Add(cxLookAndFeelPaintersManager[I].LookAndFeelName);
    end;
    Strings.Assign(LSorted);
  finally
    LSorted.Free;
  end;
end;

procedure TfrmMtoAppParam.GetPaletasList(Sender: TJvCustomInspectorItem;
                                         Strings: TStrings);
var
  LSkinName: string;
  LItemTema: TJvCustomInspectorItem;
  LPainter: TcxCustomLookAndFeelPainter;
  // Usamos la clase de información de tu unidad
  LPainterInfo: TdxSkinLookAndFeelPainterInfo;
  I: Integer;
begin
  Strings.BeginUpdate;
  try
    Strings.Clear;
    Strings.Add('Default');

    // 1. Obtener el nombre del skin seleccionado actualmente en el inspector
    LItemTema := BuscarItemPorNombre(JvInspector1.Root, 'appTema');

    if (LItemTema <> nil) and Assigned(LItemTema.Data) then
      LSkinName := LItemTema.Data.AsString
    else
      LSkinName := ParametrosApp.GetString('appTema');

    if Trim(LSkinName) <> '' then
    begin
      // 2. Usar el manager global nativo disponible en esta versión
      if cxLookAndFeelPaintersManager.GetPainter(LSkinName, LPainter) then
      begin
        // 3. Extraer la información interna del Skin de forma segura
        if LPainter.GetPainterData(LPainterInfo) then
        begin
          if Assigned(LPainterInfo.Skin) and
             (LPainterInfo.Skin.ColorPalettes.Count > 0) then
          begin
            for I := 0 to LPainterInfo.Skin.ColorPalettes.Count - 1 do
              Strings.Add(LPainterInfo.Skin.ColorPalettes[I].Name);
          end;
        end;
      end;
    end;
  finally
    Strings.EndUpdate;
  end;
end;

procedure TfrmMtoAppParam.GetModosVerifactuList(
  Sender: TJvCustomInspectorItem; Strings: TStrings);
begin
  Strings.Clear;
  Strings.Add(cModoVerifactuSin);
  Strings.Add(cModoVerifactuVerifactu);
  Strings.Add(cModoVerifactuNoVerifactu);
  Strings.Add(cModoVerifactuSii);
end;

procedure TfrmMtoAppParam.GetPatronesLoteRecepcionList(
  Sender: TJvCustomInspectorItem; Strings: TStrings);
begin
  Strings.Clear;
  Strings.Add(PATRON_LOTE_RECEPCION_DEFECTO);
  Strings.Add(PATRON_LOTE_RECEPCION_REFERENCIA);
  Strings.Add('{COD_PROV}-' + PATRON_LOTE_RECEPCION_REFERENCIA);
  Strings.Add(PATRON_LOTE_RECEPCION_PREGUNTAR);
  Strings.Add(PATRON_LOTE_RECEPCION_PREGUNTAR + PATRON_LOTE_RECEPCION_DEFECTO);
end;

procedure TfrmMtoAppParam.GetModosVentanasList(
  Sender: TJvCustomInspectorItem; Strings: TStrings);
begin
  Strings.Clear;
  Strings.Add('MDI');
  Strings.Add('SDI');
end;

procedure TfrmMtoAppParam.GetDegradadosBordesList(
  Sender: TJvCustomInspectorItem; Strings: TStrings);
begin
  Strings.Clear;
  Strings.Add(SDegradadoBordesSin);
  Strings.Add(SDegradadoBordesSuave);
  Strings.Add(SDegradadoBordesIntenso);
end;

procedure TfrmMtoAppParam.GetModosCalculoPrecioList(
  Sender: TJvCustomInspectorItem; Strings: TStrings);
begin
  Strings.Clear;
  Strings.Add(SModoPrecioMargen);
  Strings.Add(SModoPrecioCoeficiente);
end;

procedure TfrmMtoAppParam.GetMotoresBaseDatosList(
  Sender: TJvCustomInspectorItem; Strings: TStrings);
var
  Motor: TMotorBaseDatos;
begin
  Strings.Clear;
  for Motor := Low(TMotorBaseDatos) to High(TMotorBaseDatos) do
    Strings.Add(TextoMotorBaseDatos(Motor));
end;

procedure TfrmMtoAppParam.GetTarifasMayorList(
  Sender: TJvCustomInspectorItem; Strings: TStrings);
var
  Tarifa: string;
begin
  Strings.Clear;
  Strings.Add('');
  for Tarifa in FRepositorioPersistencia.ListarTarifas do
    Strings.Add(Tarifa);
end;

procedure TfrmMtoAppParam.GetTemporadasList(
  Sender: TJvCustomInspectorItem;
  Strings: TStrings);
var
  arrTemporadas: TCadenasAppParam;
  sTemporada: string;
begin
  Strings.Clear;
  Strings.Add('');
  arrTemporadas := FRepositorioPersistencia.ListarTemporadas;
  for sTemporada in arrTemporadas do
  begin
    Strings.Add(sTemporada);
  end;
end;

procedure TfrmMtoAppParam.GetNifsEmpresasList(
  Sender: TJvCustomInspectorItem;
  Strings: TStrings);
var
  arrNifs: TCadenasAppParam;
  sNif: string;
begin
  Strings.Clear;
  Strings.Add('');
  arrNifs := FRepositorioPersistencia.ListarNifsEmpresas;
  for sNif in arrNifs do
  begin
    Strings.Add(sNif);
  end;
end;
procedure TfrmMtoAppParam.InspectorItemEdit(Sender: TJvCustomInspector;
  Item: TJvCustomInspectorItem; var DisplayStr: string);
var
  Dir: string;
begin
  if (Item <> nil) and StartsText('appDir', Item.Name) then
  begin
    // El valor guardado puede contener un token: se expande para el diálogo
    Dir := ExpandPathTokens(DisplayStr);
    if SelectDirectory(SSolicitudSeleccionarCarpetaParametros, '', Dir,
                       [sdNewUI, sdNewFolder]) then
      DisplayStr := PathToToken(Dir);
  end;
end;


// -----------------------------------------------------------------------
// CARGA Y GUARDADO  (idéntico al de CajaParam)
// -----------------------------------------------------------------------

procedure TfrmMtoAppParam.CapturarValoresOriginales;
var
  i, j        : Integer;
  NodoPrincipal, ParamItem: TJvCustomInspectorItem;
  ValorExtraido: string;
begin
  FValoresOriginales.Clear;
  for i := 0 to JvInspector1.Root.Count - 1 do
  begin
    NodoPrincipal := JvInspector1.Root.Items[i];
    if NodoPrincipal is TJvInspectorCustomCategoryItem then
      for j := 0 to NodoPrincipal.Count - 1 do
      begin
        ParamItem := NodoPrincipal.Items[j];
        if ParamItem.Data <> nil then
        begin
          case ParamItem.Data.TypeInfo.Kind of
            tkEnumeration:
              if ParamItem.Data.AsOrdinal <> 0 then
                ValorExtraido := 'True'
              else
                ValorExtraido := 'False';
            tkInteger:
              ValorExtraido := IntToStr(ParamItem.Data.AsOrdinal);
          else
            ValorExtraido := ParamItem.Data.AsString;
          end;
          FValoresOriginales.AddOrSetValue(ParamItem.Name, ValorExtraido);
        end;
      end;
  end;
end;

procedure TfrmMtoAppParam.ResetearADefectos;
var
  Parametros: TArray<TParamInfo>;
  Param: TParamInfo;
  ItemData: TJvCustomInspectorItem;
begin
  Parametros := FParametrosEdicion.ListarDefiniciones;
  for Param in Parametros do
  begin
    ItemData := BuscarItemPorNombre(JvInspector1.Root, Param.Nombre);
    if ItemData <> nil then
    begin
      MostrarOrigen(ItemData, '', '');
      ItemData.DisplayValue := Param.ValorPorDefecto;
    end;
  end;
end;

procedure TfrmMtoAppParam.InicializarValoresApiHistoricos(
  var AValores: TValoresApiHistoricos);
begin
  AValores.UrlFotos := cUrlViraCashApiDefecto;
  AValores.TokenFotos := '';
  AValores.ReferenciaFotos := '';
  AValores.UrlRecuentos := '';
  AValores.TokenRecuentos := '';
  AValores.ReferenciaRecuentos := '';
  AValores.UrlComunConfigurada := False;
  AValores.TokenComunConfigurado := False;
  AValores.ReferenciaComunConfigurada := False;
end;

procedure TfrmMtoAppParam.RegistrarValorApiHistorico(
  const ANombre, AValor: string;
  var AValores: TValoresApiHistoricos);
begin
  if SameText(ANombre, 'appApiUrl') then
    AValores.UrlComunConfigurada := Trim(AValor) <> ''
  else if SameText(ANombre, 'appApiToken') then
    AValores.TokenComunConfigurado := Trim(AValor) <> ''
  else if SameText(ANombre, 'appApiReferencia') then
    AValores.ReferenciaComunConfigurada := Trim(AValor) <> ''
  else if SameText(ANombre, 'appFotosUrlDescarga') then
    AValores.UrlFotos := AValor
  else if SameText(ANombre, 'appFotosApiKey') then
    AValores.TokenFotos := AValor
  else if SameText(ANombre, 'appFotosCarpetaCliente') then
    AValores.ReferenciaFotos := AValor
  else if SameText(ANombre, 'appRecuentoUrl') then
    AValores.UrlRecuentos := AValor
  else if SameText(ANombre, 'appRecuentoApiKey') then
    AValores.TokenRecuentos := AValor
  else if SameText(ANombre, 'appRecuentoCarpetaCliente') then
    AValores.ReferenciaRecuentos := AValor;
end;

procedure TfrmMtoAppParam.AplicarValorInspector(
  AInspector: TJvInspector;
  const ANombre, AValor: string);
var
  oItem: TJvCustomInspectorItem;
  sValor: string;
begin
  sValor := AValor;
  if SameText(ANombre, 'appDirHistoricoCaja') then
    sValor := RutaHistoricoCaja(sValor);
  if SameText(ANombre, PARAMETRO_MARGEN_TARIFAS_COEFICIENTE) then
    sValor := NombreModoCalculoPrecio(sValor);
  oItem := BuscarItemPorNombre(AInspector.Root, ANombre);
  if (oItem <> nil) and (oItem.Data <> nil) then
  begin
    try
      if (sValor = '') and
         (oItem.Data.TypeInfo.Kind in [tkInteger, tkFloat]) then
        sValor := '0';
      oItem.DisplayValue := sValor;
    except
      // El resto de parámetros se sigue aplicando.
      on E: Exception do
        RegistroLog.RegistrarAviso(
          'AppParam: no se pudo aplicar el parámetro "' +
          ANombre + '": ' + E.Message);
    end;
  end;
end;

procedure TfrmMtoAppParam.AplicarValorHistorico(
  AInspector: TJvInspector;
  const ANombre, AValorFotos, AValorRecuentos: string;
  AConfigurado: Boolean);
var
  oItem: TJvCustomInspectorItem;
  sValor: string;
begin
  if not AConfigurado then
  begin
    sValor := AValorFotos;
    if Trim(sValor) = '' then
      sValor := AValorRecuentos;
    oItem := BuscarItemPorNombre(AInspector.Root, ANombre);
    if (Trim(sValor) <> '') and (oItem <> nil) and
       (oItem.Data <> nil) then
      oItem.DisplayValue := sValor;
  end;
end;

procedure TfrmMtoAppParam.AplicarValoresPerfil(
  AInspector: TJvInspector;
  const AValores: TValoresPerfilAppParam;
  var AValoresApi: TValoresApiHistoricos);
var
  oValor: TValorPerfilAppParam;
begin
  for oValor in AValores do
  begin
    RegistrarValorApiHistorico(
      oValor.Subclave, oValor.Valor, AValoresApi);
    if not EsParametroInstalacionListas(oValor.Subclave) then
    begin
      AplicarValorInspector(
        AInspector, oValor.Subclave, oValor.Valor);
      MostrarOrigen(BuscarItemPorNombre(AInspector.Root, oValor.Subclave),
        oValor.Origen, AmbitoSeleccionado);
    end;
  end;
end;

procedure TfrmMtoAppParam.AplicarValoresApiHistoricos(
  AInspector: TJvInspector;
  var AValores: TValoresApiHistoricos);
begin
  if (Trim(AValores.UrlFotos) = '') and
     (Trim(AValores.UrlRecuentos) = '') then
    AValores.UrlFotos := cUrlViraCashApiDefecto;
  AplicarValorHistorico(
    AInspector, 'appApiUrl', AValores.UrlFotos,
    AValores.UrlRecuentos, AValores.UrlComunConfigurada);
  AplicarValorHistorico(
    AInspector, 'appApiToken', AValores.TokenFotos,
    AValores.TokenRecuentos, AValores.TokenComunConfigurado);
  AplicarValorHistorico(
    AInspector, 'appApiReferencia', AValores.ReferenciaFotos,
    AValores.ReferenciaRecuentos,
    AValores.ReferenciaComunConfigurada);
end;

procedure TfrmMtoAppParam.CargarParametros(
  Grid: TJvInspector;
  const pUsuario, pGrupo: string);
var
  oValoresApi: TValoresApiHistoricos;
  aValores: TValoresPerfilAppParam;
  ValoresInstalacion: TValoresPerfilAppParam;
  ValorInstalacion: TValorPerfilAppParam;
begin
  // Primero se leen los valores y solo después se resetea el inspector:
  // si la lectura falla, conserva lo que mostraba y FCargaCorrecta queda
  // en False. Resetear antes dejaba los valores por defecto frente a los
  // originales del ámbito anterior y Guardar los grababa como cambios
  // (FZ-ISSUE-125: Verifactu pasaba a SIN).
  FCargaCorrecta := False;
  aValores := FRepositorioPersistencia.CargarValores(
    pUsuario, pGrupo, 'frmMtoAppParam');
  ValoresInstalacion := FRepositorioPersistencia.CargarValores(
    '', oAll, 'frmMtoAppParam');
  FCargandoParametros := True;
  try
    if Assigned(Grid.Selected) and Grid.Selected.Editing then
      Grid.Selected.DoneEdit(True);
    ResetearADefectos;
    Grid.Refresh;
    InicializarValoresApiHistoricos(oValoresApi);
    Grid.BeginUpdate;
    try
      AplicarValoresPerfil(Grid, aValores, oValoresApi);
      for ValorInstalacion in ValoresInstalacion do
        if EsParametroInstalacionListas(ValorInstalacion.Subclave) then
        begin
          AplicarValorInspector(Grid, ValorInstalacion.Subclave,
            ValorInstalacion.Valor);
          MostrarOrigen(BuscarItemPorNombre(Grid.Root,
            ValorInstalacion.Subclave), oAll, AmbitoSeleccionado);
        end;
      AplicarValoresApiHistoricos(Grid, oValoresApi);
    finally
      Grid.EndUpdate;
    end;
    CapturarValoresOriginales;
    // La previsualización pertenece a la sesión, no al perfil compartido.
    if SameText(pUsuario, IdentidadSesion.Usuario) and
       Assigned(Traducciones) then
      AplicarValorInspector(Grid, 'appIdioma', Traducciones.Idioma);
    Grid.RefreshValues;
    FIdiomaInspectorAnterior := NormalizarIdiomaAplicacion(
      ValorParametroInspector('appIdioma', IDIOMA_ESPANOL));
    FCargaCorrecta := True;
  finally
    FCargandoParametros := False;
  end;
end;

procedure TfrmMtoAppParam.CargarParametrosAmbito(
  const AUsuario, AGrupo: string);
begin
  try
    CargarParametros(JvInspector1, AUsuario, AGrupo);
  except
    on E: Exception do
    begin
      RegistroLog.RegistrarError(
        'AppParam: no se pudieron cargar los parámetros de "' +
        cmbGrupoUsuario.Text + '": ' + E.Message);
      ShowMessage_fza(Format(
        SErrorCargarParametrosAmbito,
        [cmbGrupoUsuario.Text, E.Message]));
    end;
  end;
  ActualizarEdicionParametros;
end;

procedure TfrmMtoAppParam.ActualizarEdicionParametros;
var
  bSoloLectura: Boolean;
begin
  // Un usuario normal edita lo suyo y lo de su grupo; los parametros de
  // 'Todos' (y cualquier otro sujeto) solo los ve en modo lectura. Los
  // administradores editan todo. Sin una carga correcta nadie edita.
  bSoloLectura := (not FCargaCorrecta) or
                  ((IdentidadSesion.GrupoRaiz <> 'S') and
                   (not SameText(AmbitoSeleccionado,
                                 IdentidadSesion.Usuario)) and
                   (not SameText(AmbitoSeleccionado,
                                 IdentidadSesion.Grupo)));
  JvInspector1.ReadOnly := bSoloLectura;
  FiltrarVerticalGrid(JvInspector1, edtBusqueda.Text);
  btnGuardar.Enabled := not bSoloLectura;
  actGuardar.Enabled := not bSoloLectura;
end;

function ValorInspectorParaGuardar(
  AItem: TJvCustomInspectorItem): string;
begin
  Result := '';
  if AItem.Data <> nil then
  begin
    case AItem.Data.TypeInfo.Kind of
      tkEnumeration:
        if AItem.Data.AsOrdinal <> 0 then
          Result := 'True'
        else
          Result := 'False';
      tkInteger:
        Result := IntToStr(AItem.Data.AsOrdinal);
    else
      Result := AItem.Data.AsString;
    end;
  end;
end;

// FZ-ISSUE-2391: sin sus scripts la opción salía en el menú y no se podía
// abrir. Un valor que ya estuviera activado no impide guardar lo demás.
procedure TfrmMtoAppParam.ValidarListasRegalos;
var
  oItem: TJvCustomInspectorItem;
  sOriginal: string;
begin
  oItem := BuscarItemPorNombre(JvInspector1.Root, PARAMETRO_LISTAS_REGALOS);
  if not FValoresOriginales.TryGetValue(
    PARAMETRO_LISTAS_REGALOS, sOriginal) then
    sOriginal := '';
  if Assigned(oItem) and UsuarioPuedeEditarParametro(oItem.Name) and
     SameText(ValorInspectorParaGuardar(oItem), 'True') and
     not SameText(sOriginal, 'True') and
     not FRepositorioPersistencia.PantallaRegistrada(
       PANTALLA_LISTAS_REGALOS) then
    raise EValidacionBBDD.Create(SErrorListasRegalosSinInstalar);
end;

procedure TfrmMtoAppParam.InicializarCambiosParametros(
  var ACambios: TCambiosAppParam);
begin
  SetLength(ACambios.ValoresPerfil, 0);
  ACambios.ErrorLongitud := '';
  ACambios.Guardados := 0;
  ACambios.Ignorados := 0;
  ACambios.CambioVerifactu := False;
  ACambios.CambioTrazabilidad := False;
  ACambios.CambioRecogidas := False;
end;

procedure TfrmMtoAppParam.ClasificarCambioParametro(
  AItem: TJvCustomInspectorItem;
  var ACambios: TCambiosAppParam);
var
  EsCambioReal: Boolean;
  sValor: string;
begin
  sValor := ValorInspectorParaGuardar(AItem);
  EsCambioReal := True;
  if FValoresOriginales.ContainsKey(AItem.Name) then
    if AItem is TInspectorDatoPrivado then
      EsCambioReal := FValoresOriginales[AItem.Name] <> sValor
    else
      EsCambioReal := not SameText(
        FValoresOriginales[AItem.Name], sValor);
  if EsCambioReal then
  begin
    if UsuarioPuedeEditarParametro(AItem.Name) then
    begin
      if ACambios.ErrorLongitud = '' then
        ACambios.ErrorLongitud := ErrorLongitudParametroPerfil(
          NombreSinOrigen(AItem.DisplayName), sValor);
      SetLength(
        ACambios.ValoresPerfil,
        Length(ACambios.ValoresPerfil) + 1);
      ACambios.ValoresPerfil[
        High(ACambios.ValoresPerfil)].Subclave := AItem.Name;
      ACambios.ValoresPerfil[
        High(ACambios.ValoresPerfil)].Valor := sValor;
      Inc(ACambios.Guardados);
      if SameText(AItem.Name, PARAMETRO_RECOGIDAS) or
         SameText(AItem.Name, 'appUsarReagp') then
        ACambios.CambioRecogidas := True;
      if SameText(AItem.Name, PARAMETRO_GARANTIAS) or
         SameText(AItem.Name, PARAMETRO_REPARACIONES) or
         SameText(AItem.Name, PARAMETRO_TRAZABILIDAD_LOTES) or
         SameText(AItem.Name, PARAMETRO_TRAZABILIDAD_SERIES) then
        ACambios.CambioTrazabilidad := True;
      if StartsText('appVerifactu', AItem.Name) or
         StartsText('appNoVerifactu', AItem.Name) or
         StartsText('appSii', AItem.Name) then
        ACambios.CambioVerifactu := True;
    end
    else
      Inc(ACambios.Ignorados);
  end;
end;

procedure TfrmMtoAppParam.ClasificarCambiosInspector(
  var ACambios: TCambiosAppParam);
var
  i: Integer;
  j: Integer;
  oCategoria: TJvCustomInspectorItem;
begin
  for i := 0 to JvInspector1.Root.Count - 1 do
  begin
    oCategoria := JvInspector1.Root.Items[i];
    if oCategoria is TJvInspectorCustomCategoryItem then
    begin
      for j := 0 to oCategoria.Count - 1 do
        ClasificarCambioParametro(oCategoria.Items[j], ACambios);
    end;
  end;
end;

procedure TfrmMtoAppParam.ActualizarOriginalesParametros(
  const AValores: TValoresPerfilAppParam);
var
  oValor: TValorPerfilAppParam;
begin
  for oValor in AValores do
  begin
    FValoresOriginales.AddOrSetValue(oValor.Subclave, oValor.Valor);
    MostrarOrigen(BuscarItemPorNombre(JvInspector1.Root, oValor.Subclave),
      AmbitoSeleccionado, AmbitoSeleccionado);
  end;
end;

procedure TfrmMtoAppParam.GuardarCambiosPerfil(
  const AAmbito: string;
  const AValores: TValoresPerfilAppParam);
begin
  if Length(AValores) > 0 then
  begin
    FRepositorioPersistencia.GuardarValores(
      AAmbito, 'frmMtoAppParam', AValores);
    ActualizarOriginalesParametros(AValores);
  end;
end;

procedure TfrmMtoAppParam.AplicarCambiosPrestaShopGuardados(
  const AAmbito: string;
  const AValores: TValoresPerfilAppParam);
var
  bCrearArticulos: Boolean;
  bSincronizar: Boolean;
begin
  if ValoresIncluyenReencoladoPrestaShop(AValores) and
     EsAmbitoSesionParametros(
       AAmbito,
       IdentidadSesion.Usuario,
       IdentidadSesion.Grupo,
       oAll) then
  begin
    FParametrosEdicion.Recargar(
      IdentidadSesion.Usuario,
      IdentidadSesion.Grupo);
    bSincronizar := ParametrosApp.GetBool(
      'appPrestaShopSincronizarStockPrecios', False);
    bCrearArticulos := ParametrosApp.GetBool(
      'appPrestaShopCrearArticulos', False);
    if bSincronizar or bCrearArticulos then
      EncolarTodosWebPrestaShop(
        ConexionPrincipal,
        True,
        bSincronizar,
        IdentidadSesion.Usuario);
  end;
end;

function EsAmbitoSesionParametros(
  const AAmbito, AUsuario, AGrupo, ATodos: string): Boolean;
begin
  Result := SameText(AAmbito, AUsuario) or
    SameText(AAmbito, AGrupo) or
    SameText(AAmbito, ATodos);
end;

function TfrmMtoAppParam.AmbitoMensajeGuardado(
  const AAmbito: string;
  const ACambios: TCambiosAppParam): string;
begin
  Result := AAmbito;
end;

procedure TfrmMtoAppParam.RecargarParametrosGuardados(
  const AAmbito: string;
  const ACambios: TCambiosAppParam);
var
  sTema: string;
  sPaleta: string;
  I: Integer;
begin
  if EsAmbitoSesionParametros(
       AAmbito,
       IdentidadSesion.Usuario,
       IdentidadSesion.Grupo,
       oAll) then
  begin
    FParametrosEdicion.Recargar(
      IdentidadSesion.Usuario,
      IdentidadSesion.Grupo);
    if Assigned(Traducciones) then
      FIdiomaSesion := Traducciones.Idioma;
    // El degradado de los bordes sí cambia en caliente, en todas las
    // ventanas abiertas.
    for I := 0 to Screen.FormCount - 1 do
      if Screen.Forms[I] is TfrmBase then
        TfrmBase(Screen.Forms[I]).AplicarDegradadoBordes;
    // Tema y paleta, también en caliente: los controladores del skin
    // delegan en RootLookAndFeel y los editores de código lo escuchan.
    if ACambios.CambioTrazabilidad then
      ShowMessage_fza(SAvisoReiniciarMenusTrazabilidad);
    sTema := ParametrosApp.GetString('appTema');
    sPaleta := ParametrosApp.GetString('appPaleta');
    if TemaAplicacionCambia(sTema, sPaleta) then
    begin
      try
        AplicarTemaAplicacion(sTema, sPaleta);
      except
        on E: Exception do
          RegistroLog.RegistrarAviso(
            'Error al cambiar el skin en caliente: ' + E.Message);
      end;
    end;
  end;
end;

procedure TfrmMtoAppParam.RegistrarCambioVerifactuGuardado(
  const AAmbito: string;
  const ACambios: TCambiosAppParam);
begin
  if ACambios.CambioVerifactu then
    RegistrarCambioConfiguracionVerifactuSeguro(
      RegistroLog,
      ParametrosApp,
      ConexionPrincipal,
      IdentidadSesion.Usuario,
      'Parámetros guardados para ' + AAmbito + ': ' +
      IntToStr(ACambios.Guardados));
end;

procedure TfrmMtoAppParam.MostrarResultadoGuardado(
  const AAmbito: string;
  const ACambios: TCambiosAppParam);
begin
  if ACambios.Guardados > 0 then
  begin
    if ACambios.Guardados = 1 then
      ShowMessage_fza(Format(SInfoParametroGuardado,
        [AmbitoMensajeGuardado(AAmbito, ACambios)]))
    else
      ShowMessage_fza(Format(
        SInfoParametrosGuardados,
        [ACambios.Guardados, AmbitoMensajeGuardado(AAmbito, ACambios)]));
    RecargarParametrosGuardados(AAmbito, ACambios);
    RegistrarCambioVerifactuGuardado(AAmbito, ACambios);
    if ACambios.Ignorados > 0 then
      ShowMessage_fza(Format(
        SAvisoParametrosRestringidosIgnorados,
        [ACambios.Ignorados]));
  end
  else if ACambios.Ignorados > 0 then
    ShowMessage_fza(Format(
      SAvisoParametrosRestringidosNoGuardados,
      [ACambios.Ignorados]))
  else
    ShowMessage_fza(SInfoSinCambiosParametros);
end;

procedure TfrmMtoAppParam.btnGuardarClick(Sender: TObject);
var
  oCambios: TCambiosAppParam;
  sAmbito, sError: string;
begin
  if FCargandoParametros or FProcesandoIdioma then
    raise EInvalidOperation.Create(
      SCaptionCargandoDatosEspere);
  FNumeroInvalido := False;
  JvInspector1.SaveValues;
  if not FNumeroInvalido then
    ValidarFormulaCodigoArticulo;
  // Con un valor rechazado el aviso ya se mostró: no se guarda a medias.
  if not FNumeroInvalido then
  begin
    ValidarPatronLoteRecepcion;
    ValidarDelimitadoresLector;
    ValidarListasRegalos;
    if not PuedeAbrirParametrosAplicacion(Permisos) then
      ShowMessage_fza(SErrorPermisoGuardarParametros)
    else if not FCargaCorrecta then
      ShowMessage_fza(Format(
        SErrorGuardarParametrosSinCarga,
        [cmbGrupoUsuario.Text]))
    else if not IntervalosCorrectos then
      FNumeroInvalido := True
    else if cmbGrupoUsuario.ItemIndex >= 0 then
    begin
      sAmbito := AmbitoSeleccionado;
      InicializarCambiosParametros(oCambios);
      ClasificarCambiosInspector(oCambios);
      sError := oCambios.ErrorLongitud;
      if sError = '' then
        sError := ErrorTextoParametroAplicacion(
          oCambios.ValoresPerfil, FRepositorioPersistencia);
      if sError <> '' then
      begin
        FNumeroInvalido := True;
        ShowMessage_fza(sError);
      end
      else
      begin
        GuardarCambiosPerfil(sAmbito, oCambios.ValoresPerfil);
        AplicarCambiosPrestaShopGuardados(
          sAmbito,
          oCambios.ValoresPerfil);
        MostrarResultadoGuardado(sAmbito, oCambios);
        if oCambios.CambioRecogidas then
          ShowMessage_fza(SAvisoMenusRecogida);
      end;
    end;
  end;
end;

// -----------------------------------------------------------------------
// LAYOUT (geometría + divider del inspector)
// -----------------------------------------------------------------------

procedure TfrmMtoAppParam.GuardarLayout;
var
  Layout: TLayoutSaver;
begin
  Layout := TLayoutSaver.Create(
    Self.Name, PerfilesEscritura, SolicitudPermisoLayout);
  try
    Layout.GuardarGeometria(Self);
    Layout.GuardarDividerInspector('Divider', JvInspector1);
    if Layout.PreguntarYGrabar(
         SDescripcionPersonalizacionParametrosAplicacion) then
      ShowMessage_fza(SInfoLayoutGuardado);
  finally
    FreeAndNil(Layout);
  end;
end;

procedure TfrmMtoAppParam.RestaurarLayout;
var
  Layout: TLayoutLoader;
begin
  Layout := TLayoutLoader.Create(
    Self.Name, ContextoSesion, PerfilesLectura);
  try
    if Layout.Disponible then
    begin
      Layout.RestaurarGeometria(Self);
      Layout.RestaurarDividerInspector('Divider', JvInspector1);
    end;
  finally
    FreeAndNil(Layout);
  end;
end;

procedure TfrmMtoAppParam.actGuardarLayoutExecute(Sender: TObject);
begin
  GuardarLayout;
end;

// -----------------------------------------------------------------------
// EVENTOS DE FORMULARIO
// -----------------------------------------------------------------------

function TfrmMtoAppParam.AmbitoSeleccionado: string;
begin
  Result := '';
  if (cmbGrupoUsuario.ItemIndex >= 0) and
     (cmbGrupoUsuario.ItemIndex < Length(FAmbitos)) then
    Result := FAmbitos[cmbGrupoUsuario.ItemIndex].Nombre;
end;

procedure TfrmMtoAppParam.FormShow(Sender: TObject);
var
  Opciones: TAmbitosAppParam;
begin
  AplicarTemaCabeceraParametros(Panel1);
  ConstruirInspector;
  Opciones := nil;
  if IdentidadSesion.GrupoRaiz = 'S' then
    Opciones := FRepositorioPersistencia.ListarAmbitos;
  LlenarAmbitos(Opciones);
  btnChangeId.Visible := False;
  cmbGrupoUsuario.Visible := True;
  cmbGrupoUsuario.Properties.OnChange := nil;
  try
    cmbGrupoUsuario.ItemIndex := 0;
  finally
    cmbGrupoUsuario.Properties.OnChange := cmbGrupoUsuarioPropertiesChange;
  end;
  cmbGrupoUsuarioPropertiesChange(cmbGrupoUsuario);
  RestaurarLayout;
  EncajarFormularioAreaTrabajo(Self);
  Panel1.OnResize := AjustarColumnaNombres;
  AjustarColumnaNombres(Self);
  if edtBusqueda.CanFocus then
    edtBusqueda.SetFocus;
end;

procedure TfrmMtoAppParam.cmbGrupoUsuarioPropertiesChange(Sender: TObject);
var
  bCargar: Boolean;
  iNuevo: Integer;
  sUsuario, sGrupo: string;
begin
  iNuevo := cmbGrupoUsuario.ItemIndex;
  if (iNuevo >= 0) and (iNuevo < Length(FAmbitos)) then
  begin
    bCargar := True;
    if (FIndiceAmbito >= 0) and (iNuevo <> FIndiceAmbito) then
    begin
      // Los cambios pendientes son del ámbito que se abandona: se vuelve
      // a él para preguntar y, si procede, guardar allí.
      SeleccionarAmbitoSinEvento(FIndiceAmbito);
      bCargar := ConfirmarCambiosPendientes(Format(
        SPreguntaGuardarAlCambiarAmbito, [AmbitoSeleccionado]));
      if bCargar then
        SeleccionarAmbitoSinEvento(iNuevo);
    end;
    if bCargar then
    begin
      sUsuario := '';
      if FAmbitos[iNuevo].EsUsuario then
        sUsuario := AmbitoSeleccionado;
      sGrupo := FAmbitos[iNuevo].Grupo;
      CargarParametrosAmbito(sUsuario, sGrupo);
      FIndiceAmbito := iNuevo;
    end;
  end;
end;

procedure TfrmMtoAppParam.actGuardarExecute(Sender: TObject);
begin
  inherited;
  btnGuardarClick(Sender);
  if not FNumeroInvalido then
    Close;
end;

procedure TfrmMtoAppParam.actSalirExecute(Sender: TObject);
begin
  inherited;
  // CloseQuery pregunta si hay cambios sin guardar, también con la X.
  if cmbGrupoUsuario.DroppedDown then
    cmbGrupoUsuario.DroppedDown := False
  else
    Close;
end;

function TfrmMtoAppParam.HayCambiosPendientes: Boolean;
var
  i, j         : Integer;
  NodoPrincipal: TJvCustomInspectorItem;
  ParamItem    : TJvCustomInspectorItem;
  ValorActual  : string;
begin
  // Recorremos los items igual que en btnGuardarClick comparando contra los
  // valores capturados al cargar; basta un cambio para devolver True
  Result := False;
  if FValoresOriginales <> nil then
  begin
    JvInspector1.SaveValues;
    for i := 0 to JvInspector1.Root.Count - 1 do
    begin
      NodoPrincipal := JvInspector1.Root.Items[i];
      if NodoPrincipal is TJvInspectorCustomCategoryItem then
      begin
        for j := 0 to NodoPrincipal.Count - 1 do
        begin
          ParamItem := NodoPrincipal.Items[j];
          if ParamItem.Data <> nil then
            case ParamItem.Data.TypeInfo.Kind of
              tkEnumeration:
                if ParamItem.Data.AsOrdinal <> 0 then
                  ValorActual := 'True'
                else
                  ValorActual := 'False';
              tkInteger:
                ValorActual := IntToStr(ParamItem.Data.AsOrdinal);
            else
              ValorActual := ParamItem.Data.AsString;
            end
          else
            ValorActual := '';
          if UsuarioPuedeEditarParametro(ParamItem.Name) and
             FValoresOriginales.ContainsKey(ParamItem.Name) then
          begin
            if ParamItem is TInspectorDatoPrivado then
              Result := Result or
                (FValoresOriginales[ParamItem.Name] <> ValorActual)
            else
              Result := Result or not SameText(
                FValoresOriginales[ParamItem.Name], ValorActual);
          end
          else if UsuarioPuedeEditarParametro(ParamItem.Name) then
            Result := Result or (ValorActual <> '');
        end;
      end;
    end;
  end;
end;

procedure TfrmMtoAppParam.btnChangeIdClick(Sender: TObject);
begin
  cmbGrupoUsuario.DroppedDown := True;
end;

function TfrmMtoAppParam.BuscarItemPorNombre(
  ItemPadre: TJvCustomInspectorItem;
  const Nombre: string): TJvCustomInspectorItem;
var
  i        : Integer;
  Encontrado: TJvCustomInspectorItem;
begin
  Result := nil;
  i := 0;
  while (i < ItemPadre.Count) and (Result = nil) do
  begin
    if SameText(ItemPadre.Items[i].Name, Nombre) then
      Result := ItemPadre.Items[i]
    else if ItemPadre.Items[i] is TJvInspectorCustomCategoryItem then
    begin
      Encontrado := BuscarItemPorNombre(ItemPadre.Items[i], Nombre);
      if Encontrado <> nil then
        Result := Encontrado;
    end;
    Inc(i);
  end;
end;

procedure TfrmMtoAppParam.FiltrarVerticalGrid(Grid: TJvInspector;
  Texto: string);
begin
  Grid.BeginUpdate;
  try
    AplicarBloqueoParametros;
  finally
    Grid.EndUpdate;
  end;
  FiltrarInspector(Grid, Texto, True);
end;

procedure TfrmMtoAppParam.edtBusquedaChange(Sender: TObject);
begin
  FiltrarVerticalGrid(JvInspector1, edtBusqueda.Text);
end;

procedure TfrmMtoAppParam.cxButtonEdit1PropertiesButtonClick(
  Sender: TObject; AButtonIndex: Integer);
begin
  FiltrarVerticalGrid(JvInspector1, edtBusqueda.Text);
end;

procedure TfrmMtoAppParam.edtBusquedaKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    Key := 0;
    cxButtonEdit1PropertiesButtonClick(Sender, 0);
  end;
end;

end.
