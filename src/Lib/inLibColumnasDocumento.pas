{******************************************************************************}
{                                                                              }
{  Módulo:       inLibColumnasDocumento                                       }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       27/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Creación, visibilidad y captions comunes de las columnas visuales de     }
{    talla y atributo usadas por los documentos de compra, incluida la carga  }
{    de nombres de atributo y la configuración compartida del gestor y el     }
{    pivote de tallas, el desmontaje y construcción del modo, su configuración}
{    base, las columnas host, el pivote por bandas, los atributos globales,  }
{    los hooks de ciclo de vida, la navegación, el modo y la foto activa.   }
{******************************************************************************}
unit inLibColumnasDocumento;

interface

uses
  System.Classes, Vcl.Forms, Vcl.Controls, Data.DB, Uni, cxEdit,
  Datasnap.DBClient, cxPC,
  cxGridCustomTableView, cxGridDBTableView, inLibContextoSesionIntf,
  inLibColumnasSkuIntf, inLibGridTallasInline, inLibGridPivoteCompra,
  inLibGridPivoteVenta, inLibAnfitrionDatosIntf, inLibLogIntf,
  inLibUnidadesMedida, inLibArticulosAtributosIntf,
  inLibColumnasDocumentoLecturasIntf;

type
  TCalculoImportesCompra = procedure(ADestino: TClientDataSet;
    ACabecera, ALineas: TUniQuery; const ASufijo: string);

  TConfigPivoteDocumentoCompra = record
    Conexion: TUniConnection;
    ContextoSesion: IContextoSesionAplicacion;
    RegistroLog: IRegistroLog;
    Usuario: string;
    Vista: TcxGridDBTableView;
    SourceMaster: TDataSource;
    SourceLineas: TDataSource;
    ConsultaLineas: TUniQuery;
    ColumnasTallas: TArray<TcxGridDBColumn>;
    ColColorPivot: TcxGridDBColumn;
    ColColorProveedorPivot: TcxGridDBColumn;
    PrefijoCabecera: string;
    PrefijoLinea: string;
    PrefijoCelda: string;
    NombreTablaDocumento: string;
    AplicarContextoPivote: Boolean;
    TieneCantidadRecibida: Boolean;
    CampoColorTexto: string;
  end;

  TColumnasHostDocumentoCompra = record
    ColLinea: TcxGridDBColumn;
    ColCantidad: TcxGridDBColumn;
    ColTipoCantidad: TcxGridDBColumn;
    ColPrecioCompra: TcxGridDBColumn;
    ColAlmacen: TcxGridDBColumn;
    // Solo en el modo bandas (mcsTallasHorPed): total de unidades.
    ColTotalUds: TcxGridDBColumn;
  end;

  TConjuntoModosColumnasSku = set of TModoColumnasSku;

  TAccionDocumento = procedure of object;
  TValidarDescarteLinea = procedure(ALinea: TDataSet) of object;

procedure CrearColumnasTallasDocumento(
  AVista: TcxGridDBTableView; const APrefijoNombre: string;
  AAncho: Integer; var AColumnas: array of TcxGridDBColumn);
procedure CrearColumnasAtributosDocumento(
  AVista: TcxGridDBTableView; const APrefijoNombre: string;
  var AColumnas: array of TcxGridDBColumn;
  AOnGetDataText: TcxGridGetDataTextEvent = nil);
procedure DesmontarModoEntradaDocumento(
  AVista: TcxGridDBTableView; ADataSet: TDataSet;
  var AModoEntrada: IModoEntradaGrid;
  const ARegistroLog: IRegistroLog = nil);
procedure PrepararReconstruccionModoDocumento(
  AVista: TcxGridDBTableView; ADataSet: TDataSet;
  var AModoEntrada: IModoEntradaGrid;
  var AColumnasTallas: array of TcxGridDBColumn;
  var AColumnasAtributos: array of TcxGridDBColumn;
  var AColColorPivot: TcxGridDBColumn);
function ConstruirModoEntradaDocumento(
  const AModoEntrada: IModoEntradaGrid;
  AOnResuelto: TSkuResueltoEvent;
  AOnEntrarEdicion, AOnSalirEdicion: TNotifyEvent;
  AModoSeleccionado: TModoColumnasSku;
  const AModosDegradables: TConjuntoModosColumnasSku;
  const AContextoLog: string;
  const ARegistroLog: IRegistroLog = nil): Boolean;
procedure ConfigurarColumnaBotonDocumento(
  AColumna: TcxGridDBColumn;
  AOnButtonClick: TcxEditButtonClickEvent;
  AOnValidate: TcxEditValidateEvent = nil);
function ConfigurarColumnaBusquedaDocumento(
  AVista: TcxGridDBTableView; const ACampo: string;
  AOnButtonClick: TcxEditButtonClickEvent;
  AOnValidate: TcxEditValidateEvent = nil): TcxGridDBColumn;
function CrearColumnaColorPivoteDocumento(
  AVista: TcxGridDBTableView; const ANombre: string;
  AAncho: Integer): TcxGridDBColumn;
procedure LiberarModoYGestoresDocumento(
  var AModoEntrada: IModoEntradaGrid;
  var APivote: TGridPivoteCompra;
  var AGestorTallas: TGestorGridTallas;
  const ARegistroLog: IRegistroLog = nil);
procedure ActualizarModoEntradaAlNavegarDocumento(
  AField: TField; ALineas: TDataSet; AMaster: TDataSource;
  AConstruido: Boolean; AModo: TModoColumnasSku;
  AReconstruirTallas: Boolean;
  AConstruir, ADesempaquetar: TAccionDocumento);
procedure ReconstruirModoEntradaEnAltaDocumento(
  AField: TField; ALineas: TDataSet; AMaster: TDataSource;
  AConstruido: Boolean; var AModo: TModoColumnasSku;
  var AAltaReconstruida: Boolean; AConstruir: TAccionDocumento;
  AConservarModo: Boolean = False);
procedure ActualizarFocoLineaDocumento(
  AGestorTallas: TGestorGridTallas;
  APivote: TGridPivoteCompra; AMostrarAtributos: Boolean;
  ACargarAtributos: TAccionDocumento);
procedure ConfigurarEdicionExcelLineasDocumento(
  AVista: TcxGridDBTableView);
// Se está pulsando con el ratón la celda de una línea que ya existe. Al
// entrar así en la rejilla manda esa celda: llevar el foco al artículo
// desplaza las columnas y el clic acaba en otra.
function PulsandoCeldaDocumento(AVista: TcxGridDBTableView): Boolean;
procedure EntrarGridLineasDocumento(
  AFormulario: TForm; AConstruido, AReconstruir: Boolean;
  var AModoEntrada: IModoEntradaGrid;
  AAsegurarLinea, AConstruir: TAccionDocumento;
  AMostrarEditorEntrada: Boolean = True);
procedure ConfigurarSalidaAltaVacia(ALineas: TDataSet;
  const ASufijo: string; ACantidadInicial: Integer = 1;
  AVista: TcxGridDBTableView = nil);
// FZ-ISSUE-2920. Antes de recorrer las líneas al grabar, retirar solo
// el alta sin artículo que espera la siguiente lectura.
procedure DescartarAltaVaciaDocumento(AVista: TcxGridDBTableView;
  ALineas: TDataSet; const ASufijo: string; ACantidadInicial: Integer = 1);
function DescartarFilaSinArticuloConEscape(ARejilla: TWinControl;
  AVista: TcxGridDBTableView; ALineas: TDataSet): Boolean;
// Confirma la edición antes de desmontar la vista. Si el documento
// rechaza descartar un alta sin artículo, conserva la línea y el modo.
procedure ConfirmarLineaDocumento(AVista: TcxGridDBTableView;
  AValidarDescarte: TValidarDescarteLinea = nil);
procedure EnfocarArticuloDocumento(AVista: TcxGridDBTableView);
// F1 desmonta la rejilla y confirma el alta antes de instalar el modo.
// Si el lector esperaba un artículo, debe poder seguir sin otro clic.
function EsperaLecturaDocumento(AVista: TcxGridDBTableView): Boolean;
procedure ReanudarLecturaDocumento(AVista: TcxGridDBTableView;
  const AEntrada: IModoEntradaGrid);
// Botón «Añadir línea»: deja una línea en blanco con el editor de entrada
// abierto. La que ya esté en blanco en inserción se reutiliza: otro Append
// la postearía contra la guarda de línea sin artículo. En tallas
// horizontales el alta la abre el pivote sobre su vista.
procedure AnadirLineaDocumento(ALineas: TDataSet;
  const AModoEntrada: IModoEntradaGrid);
function DescartarAltaTallasDocumento(ARejilla: TWinControl;
  const AModoEntrada: IModoEntradaGrid): Boolean;
// Botón «Borrar línea»: pide confirmación con APregunta y borra la línea
// actual. En tallas horizontales la fila es un grupo con una línea real
// por talla y se borran todas a través del pivote.
procedure BorrarLineaDocumento(ALineas: TDataSet;
  const AModoEntrada: IModoEntradaGrid; const APregunta: string;
  AReanudarEntrada: TNotifyEvent);
function CambiarModoEntradaDocumento(
  var AModo: TModoColumnasSku; ANuevoModo: TModoColumnasSku;
  AVista: TcxGridDBTableView; AConstruir: TAccionDocumento;
  AValidarDescarte: TValidarDescarteLinea = nil): Boolean;
function ProcesarTeclaCambioModoDocumento(
  var ATecla: Word; AShift: TShiftState; AHabilitado: Boolean;
  var AModo: TModoColumnasSku;
  const ACiclo: array of TModoColumnasSku;
  AVista: TcxGridDBTableView; var AEntrada: IModoEntradaGrid;
  AConstruir: TAccionDocumento;
  AValidarDescarte: TValidarDescarteLinea = nil): Boolean;
procedure PersistirPreferenciaPivoteDocumento(
  ADataSet: TDataSet; const ACampo: string; AActivo: Boolean);
procedure ResolverArtSkuActivoDocumento(
  AVista: TcxGridDBTableView; out ACodArt, ACodSku: string);
function DataSourcesParaFotoDocumento(
  ACabecera: TDataSource; AVista: TcxGridDBTableView):
  TArray<TDataSource>;
procedure ConfigurarTablaPrincipalDocumento(
  const AAnfitrion: IAnfitrionDatosDocumento; ACabecera: TDataSource;
  AVistaLineas: TcxGridDBTableView; ASourceLineas: TDataSource;
  const AConsultasDetalle: array of TUniQuery;
  var AClavePrincipal: string; const AClave: string);
function CrearConfigColumnasSkuDocumento(
  const AServicios: TServiciosColumnasSku;
  const AContextoSesion: IContextoSesionAplicacion;
  AVista: TcxGridDBTableView; ADataSet: TDataSet;
  AModo: TModoColumnasSku; const AAlmacenStock,
  APrefijoLinea: string): TConfigColumnasSku;
function CrearColumnaHostDocumento(
  AVista: TcxGridDBTableView; const ACaption, ACampo: string;
  AAncho: Integer; AEditable: Boolean;
  APpiCabecera: Integer = 0): TcxGridDBColumn;
procedure AjustarAnchosTallasPedidoCompra(
  AVista: TcxGridDBTableView; AMaxTallas: Integer);
procedure VincularPorcentajeDescuentoVenta(AColumna: TcxGridDBColumn);
procedure VincularImporteDescuentoVenta(AColumna: TcxGridDBColumn;
  const ASufijo: string);
function CrearColumnaDescuentoCompra(AVista: TcxGridDBTableView;
  const ASufijo: string): TcxGridDBColumn;

procedure AplicarVisibilidadModeloProveedor(AVista: TcxGridDBTableView;
  const ACampo: string; AOcultar: Boolean);
function CrearColumnasHostDocumentoCompra(
  AVista: TcxGridDBTableView; AModo: TModoColumnasSku;
  const APrefijoLinea: string): TColumnasHostDocumentoCompra;
procedure RotularColumnasHostDocumentoCompra(
  AVista: TcxGridDBTableView; AModo: TModoColumnasSku;
  const APrefijoLinea: string);
// FZ-ISSUE-211: cantidad, tallas y total de unidades con los decimales de
// la unidad de cada fila. En el modo bandas (sin ColCantidad) la columna
// de unidad queda oculta: el Tipo ya dice «Pedido - m».
procedure VincularCantidadesHostDocumentoCompra(
  const AColumnas: TColumnasHostDocumentoCompra;
  const ATallas: array of TcxGridDBColumn;
  AUnidades: TUnidadesMedida; AValidarCantidad: TcxEditValidateEvent = nil);
// La celda Almacén de la línea solo admite almacenes de la lista (los de
// la empresa del documento, los mismos del combo de la cabecera).
procedure ConvertirColumnaAlmacenEnLista(AColumna: TcxGridDBColumn;
  AAlmacenes: TDataSource);
function CrearConfigPivoteBandasDocumentoCompra(
  AConexion: TUniConnection; const AUsuario: string;
  ASourceMaster, ASourceLineas: TDataSource;
  const APrefijoCabecera, APrefijoLinea,
  ACampoPrecioBase: string;
  AMaxColumnas: Integer): TGridPivoteVentaConfig;
procedure EstablecerVisibilidadColumnasDocumento(
  const AColumnas: array of TcxGridDBColumn; AVisible: Boolean);
function CaptionModoLineasDocumento(const ACaptionBase,
  ACaptionSinConstruir: string; AConstruido: Boolean;
  AModo: TModoColumnasSku; AUsaBandasSeparadas: Boolean): string;
procedure RestablecerCaptionsAtributosDocumento(
  const AColumnas: array of TcxGridDBColumn);
procedure AplicarNombresAtributosDocumento(
  const AColumnas: array of TcxGridDBColumn;
  const ANombres: array of string);
procedure AplicarNombresAtributosGlobalesDocumento(
  AVista: TcxGridDBTableView; const ANombres: array of string);
procedure RotularDesgloseDocumento(AVista: TcxGridDBTableView;
  const ACampoArticulo: string; const ALookup: IArticulosAtributosLookup;
  const AGlobales: IColumnasDocumentoLecturas);
procedure CargarCaptionsAtributosDocumento(AConsulta: TUniQuery;
  ALineas: TDataSet; const ACampoArticulo: string;
  const AColumnas: array of TcxGridDBColumn);
// FZ-ISSUE-436: la columna del eje de fila del pivote («Color») toma el
// nombre del primer atributo del artículo de la línea activa (Aroma...).
// Solo consulta si la columna se ve y el artículo cambia (AArticuloLeido
// lo recuerda quien llama).
procedure ActualizarCaptionEjeFilaDocumento(AConsulta: TUniQuery;
  ALineas: TDataSet; const ACampoArticulo: string;
  AColumna: TcxGridDBColumn; var AArticuloLeido: string);
function CopiarColumnasDocumento(
  const AColumnas: array of TcxGridDBColumn):
  TArray<TcxGridDBColumn>;
function CrearConfigTallasDocumentoCompra(
  const AConfig: TConfigPivoteDocumentoCompra): TGridTallasConfig;
function CrearConfigPivoteDocumentoCompra(
  const AConfig: TConfigPivoteDocumentoCompra;
  AGestor: TGestorGridTallas): TGridPivoteCompraConfig;
procedure ConfigurarEventosTallasDocumento(
  const AColumnas: array of TcxGridDBColumn;
  AOnEditValueChanged: TNotifyEvent;
  AOnValidate: TcxEditValidateEvent);

procedure ReservarTitulosDesglose(AVista: TcxGridDBTableView;
  AMargen: Integer);

procedure VincularImportesCompra(APagina: TcxTabSheet;
  ACabecera, ALineas: TUniQuery; const ASufijo: string;
  ACalcular: TCalculoImportesCompra);

implementation

uses
  System.SysUtils, System.StrUtils, System.Math, System.UITypes,
  System.Variants,
  Winapi.Windows, Vcl.Graphics, Vcl.Dialogs, inLibEnterComoTabDesplegables,
  inLibMensajesVcl, inLibColumnasSku, inLibErroresBBDD,
  cxDataStorage, cxButtonEdit, cxDropDownEdit, cxLookupEdit,
  cxGridTableView,
  cxDBLookupComboBox, cxLookupDBGrid,
  cxGraphics, dxCoreGraphics, inLibAtributosPaleta,
  cxCurrencyEdit, cxSpinEdit, inLibFotos, inLibMsgArticulos,
  inLibMsgComun, inLibMsgCompras, inLibMsgVentas, inLibMsgTrazabilidad,
  inLibFormatoMonetario, inLibGridCantidad, inLibGridPivoteVentaVista,
  inLibVariacionesRotulos, inLibGridArticulos, cxDBEdit;

type
  TSalidaAltaVacia = class(TComponent)
  private
    FVista: TcxGridDBTableView;
    FSufijo: string;
    FCantidadInicial: Integer;
    FAntesDeGuardar: TDataSetNotifyEvent;
    procedure AntesDeGuardar(DataSet: TDataSet);
    procedure CancelarFila;
  protected
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
  public
    destructor Destroy; override;
  end;

  TImportesCompra = class(TDataSource)
  private
    FPagina: TcxTabSheet;
    FCabecera: TUniQuery;
    FLineas: TUniQuery;
    FPrevia: TClientDataSet;
    FSufijo: string;
    FCalcular: TCalculoImportesCompra;
    procedure Actualizar(Sender: TObject);
    procedure CabeceraCambiada(Sender: TObject; Campo: TField);
    procedure Ocultar(Sender: TObject);
  end;

  TDescuentoDocumento = class(TComponent)
  private
    FCampoSalida: string;
    procedure ValidarImporte(Sender: TObject; var DisplayValue: Variant;
      var ErrorText: TCaption; var Error: Boolean);
    class procedure ValidarPorcentaje(Sender: TObject;
      var DisplayValue: Variant; var ErrorText: TCaption;
      var Error: Boolean);
  end;

class procedure TDescuentoDocumento.ValidarPorcentaje(Sender: TObject;
  var DisplayValue: Variant; var ErrorText: TCaption; var Error: Boolean);
var
  Porcentaje: Double;
begin
  if TryStrToFloat(Trim(VarToStr(DisplayValue).Replace('%', '')),
    Porcentaje) and ((Porcentaje < 0) or (Porcentaje > 100)) then
  begin
    Error := True;
    ErrorText := SErrorPorcentajeDescuentoVenta;
  end;
end;

procedure TDescuentoDocumento.ValidarImporte(Sender: TObject;
  var DisplayValue: Variant; var ErrorText: TCaption; var Error: Boolean);
var
  Linea: TDataSet;
  Salida: TField;
  Importe: Double;
begin
  if TryStrToFloat(Trim(VarToStr(DisplayValue)), Importe) then
  begin
    Linea := TcxGridDBTableView(
      TcxGridDBColumn(Owner).GridView).DataController.DataSet;
    Salida := nil;
    if Assigned(Linea) and Linea.Active then
      Salida := Linea.FindField(FCampoSalida);
    if (Importe < 0) or (Assigned(Salida) and
      not Salida.IsNull and (Importe > Salida.AsFloat)) then
    begin
      Error := True;
      ErrorText := SErrorImporteDescuentoVenta;
    end;
  end;
end;

procedure VincularPorcentajeDescuentoVenta(AColumna: TcxGridDBColumn);
var
  Propiedades: TcxSpinEditProperties;
begin
  AColumna.PropertiesClass := TcxSpinEditProperties;
  Propiedades := TcxSpinEditProperties(AColumna.Properties);
  Propiedades.ValueType := vtFloat;
  // Con MaxValue = 100 el editor recorta el dato antes de validarlo.
  Propiedades.MinValue := 0;
  Propiedades.MaxValue := 0;
  Propiedades.DisplayFormat := '0.00 %';
  Propiedades.EditFormat := '0.00';
  Propiedades.OnValidate := TDescuentoDocumento.ValidarPorcentaje;
end;

procedure VincularImporteDescuentoVenta(AColumna: TcxGridDBColumn;
  const ASufijo: string);
var
  Vinculo: TDescuentoDocumento;
begin
  FormatearColumnaMonetaria(AColumna);
  Vinculo := TDescuentoDocumento.Create(AColumna);
  Vinculo.FCampoSalida := 'PRECIO_SALIDA_' + ASufijo;
  AColumna.Properties.OnValidate := Vinculo.ValidarImporte;
end;

procedure TImportesCompra.Actualizar(Sender: TObject);
begin
  if not (csDestroying in ComponentState) and
     not (csDestroying in FPagina.Owner.ComponentState) then
  begin
    if (FPagina.PageControl.ActivePage = FPagina) and
       (FLineas.State in dsEditModes) and FCabecera.Active then
    begin
      FCalcular(FPrevia, FCabecera, FLineas, FSufijo);
      DataSet := FPrevia;
    end
    else
      DataSet := FCabecera;
  end;
end;

procedure TImportesCompra.CabeceraCambiada(Sender: TObject; Campo: TField);
begin
  if Assigned(Campo) and (DataSet = FPrevia) and
     (Campo.FieldName.StartsWith('PORCENTAJE_') or
      Campo.FieldName.StartsWith('ESIVA_') or
      Campo.FieldName.StartsWith('TIPO_IVA_')) then
    Actualizar(Sender);
end;

procedure TImportesCompra.Ocultar(Sender: TObject);
begin
  if not (csDestroying in FPagina.Owner.ComponentState) then
    DataSet := FCabecera;
end;

procedure VincularImportesCompra(APagina: TcxTabSheet;
  ACabecera, ALineas: TUniQuery; const ASufijo: string;
  ACalcular: TCalculoImportesCompra);
var
  Observador: TDataSource;
  Vista: TImportesCompra;
  Control: TComponent;
  Importe: TcxDBCurrencyEdit;
  I: Integer;
begin
  // Solo se cambia la fuente de las cantidades calculadas. Descuentos,
  // retención y forma de pago siguen editando la cabecera real.
  Vista := TImportesCompra.Create(APagina);
  Vista.FPagina := APagina;
  Vista.FCabecera := ACabecera;
  Vista.FLineas := ALineas;
  Vista.FSufijo := ASufijo;
  Vista.FCalcular := ACalcular;
  Vista.FPrevia := TClientDataSet.Create(Vista);
  Vista.DataSet := ACabecera;
  Vista.AutoEdit := False;
  Observador := TDataSource.Create(Vista);
  Observador.DataSet := ALineas;
  Observador.OnStateChange := Vista.Actualizar;
  Observador := TDataSource.Create(Vista);
  Observador.DataSet := ACabecera;
  Observador.OnDataChange := Vista.CabeceraCambiada;
  APagina.OnShow := Vista.Actualizar;
  APagina.OnHide := Vista.Ocultar;
  for I := 0 to APagina.Owner.ComponentCount - 1 do
  begin
    Control := APagina.Owner.Components[I];
    if (Control is TcxDBCurrencyEdit) and
       APagina.ContainsControl(TcxDBCurrencyEdit(Control)) then
    begin
      Importe := TcxDBCurrencyEdit(Control);
      if Importe.DataBinding.DataField.StartsWith('TOTAL_') then
        Importe.DataBinding.DataSource := Vista;
    end;
  end;
end;

function MedirTextoColumnaDocumento(AColumna: TcxGridDBColumn;
  AEnCabecera: Boolean; const ATexto: string): Integer;
var
  Parametros: TcxViewParams;
  Linea: string;
begin
  if AEnCabecera then
    AColumna.Styles.GetHeaderParams(Parametros)
  else
    AColumna.Styles.GetContentParams(nil, Parametros);
  Result := 0;
  for Linea in ATexto.Split([#13, #10]) do
    Result := Max(Result, cxTextWidth(Parametros.Font, Linea));
end;

// Reservar espacio para los títulos ya traducidos, incluidos Color y Talla.
procedure ReservarTitulosDesglose(AVista: TcxGridDBTableView;
  AMargen: Integer);
var
  I, Minimo: Integer;
  Columna: TcxGridDBColumn;
begin
  AVista.BeginUpdate;
  try
    for I := 0 to AVista.VisibleColumnCount - 1 do
    begin
      Columna := AVista.VisibleColumns[I] as TcxGridDBColumn;
      if Columna.Caption <> '' then
      begin
        Minimo := MedirTextoColumnaDocumento(Columna, True,
          Columna.Caption) + AMargen;
        // Total tiene una cabecera corta. Reservar también signo, millares,
        // decimales y moneda antes de que el autoajuste reparta el ancho.
        if SameText(Columna.DataBinding.FieldName, 'TOTAL_ALBCLIN') or
           SameText(Columna.DataBinding.FieldName, 'TOTAL_DEVCLIN') or
           SameText(Columna.DataBinding.FieldName, 'TOTAL_PRELIN') then
          Minimo := Max(Minimo, MedirTextoColumnaDocumento(Columna, False,
            FormatFloat(FORMATO_MONEDA_EURO, -999999.99)) + AMargen);
        if SameText(Columna.DataBinding.FieldName, 'CODIGO_ART_DEVCLIN') then
          Minimo := Max(Minimo, MedirTextoColumnaDocumento(Columna, False,
            'WWW00000') + AMargen);
        if Columna.MinWidth < Minimo then
          Columna.MinWidth := Minimo;
      end;
    end;
  finally
    AVista.EndUpdate;
  end;
end;

procedure AjustarAnchoColumnaTallasPedidoCompra(
  AVista: TcxGridDBTableView; AColumna: TcxGridDBColumn;
  AMinimo, AMaximo, AMargen, APpi: Integer);
var
  Ancho, AnchoTexto, Registro: Integer;
begin
  Ancho := MulDiv(AMinimo, APpi, USER_DEFAULT_SCREEN_DPI);
  AnchoTexto := MedirTextoColumnaDocumento(AColumna, True,
    AColumna.Caption) + MulDiv(24, APpi, USER_DEFAULT_SCREEN_DPI);
  Ancho := Max(Ancho, AnchoTexto);
  for Registro := 0 to AVista.DataController.RecordCount - 1 do
  begin
    AnchoTexto := MedirTextoColumnaDocumento(AColumna, False,
      AVista.DataController.DisplayTexts[Registro, AColumna.Index]) +
      MulDiv(AMargen, APpi, USER_DEFAULT_SCREEN_DPI);
    Ancho := Max(Ancho, AnchoTexto);
  end;
  Ancho := Min(Ancho,
    MulDiv(AMaximo, APpi, USER_DEFAULT_SCREEN_DPI));
  if AColumna.BestFitMaxWidth > 0 then
    Ancho := Min(Ancho, AColumna.BestFitMaxWidth);
  // Solo crece al presentar: no reinicia anchos/perfiles del usuario.
  // MinWidth queda nativo: cambiarlo antes de ChangeScale puede hacer
  // que DevExpress escale Width dos veces al subir de DPI.
  if AColumna.Width < Ancho then
    AColumna.Width := Ancho;
end;

procedure AjustarAnchosTallasPedidoCompra(
  AVista: TcxGridDBTableView; AMaxTallas: Integer);
var
  Columna: TcxGridDBColumn;
  Indice, Ppi, Minimo, Maximo, Margen: Integer;
begin
  if Assigned(AVista) then
  begin
    Ppi := USER_DEFAULT_SCREEN_DPI;
    if Assigned(AVista.Site) then
      Ppi := AVista.Site.CurrentPPI;
    AVista.BeginUpdate;
    try
      for Indice := 0 to AVista.ColumnCount - 1 do
      begin
        Columna := AVista.Columns[Indice];
        Minimo := 0;
        Maximo := 320;
        Margen := 24;
        if (Columna.Tag >= 1) and (Columna.Tag <= AMaxTallas) and
           (Columna.DataBinding.FieldName = '') then
        begin
          Minimo := 60;
          Maximo := 120;
        end
        else if (Columna.Tag >= -5) and (Columna.Tag <= -1) then
        begin
          Minimo := 125;
          Margen := ANCHO_SWATCH_PX;
        end
        else if SameText(Columna.DataBinding.FieldName,
          'CODIGO_ART_PEDCLIN') then
          Minimo := 160;
        if (Minimo > 0) and
           TcxCustomGridTableItemAccess.CanHorzSize(Columna) then
          AjustarAnchoColumnaTallasPedidoCompra(
            AVista, Columna, Minimo, Maximo, Margen, Ppi);
      end;
    finally
      AVista.EndUpdate;
    end;
  end;
end;

procedure CrearColumnasTallasDocumento(
  AVista: TcxGridDBTableView; const APrefijoNombre: string;
  AAncho: Integer; var AColumnas: array of TcxGridDBColumn);
var
  iIndice: Integer;
  oColumna: TcxGridDBColumn;
  oPropiedades: TcxCurrencyEditProperties;
begin
  if Assigned(AVista) then
  begin
    for iIndice := Low(AColumnas) to High(AColumnas) do
    begin
      oColumna := AVista.CreateColumn;
      oColumna.Name := APrefijoNombre + Format('%.2d', [iIndice + 1]);
      oColumna.Caption := '';
      oColumna.Width := AAncho;
      oColumna.Tag := iIndice + 1;
      oColumna.Visible := False;
      oColumna.DataBinding.ValueTypeClass := TcxFloatValueType;
      oColumna.PropertiesClass := TcxCurrencyEditProperties;
      // La cantidad va a la derecha: el nombre de la talla, encima.
      oColumna.HeaderAlignmentHorz := taRightJustify;
      oPropiedades := TcxCurrencyEditProperties(oColumna.Properties);
      // Sin campo detrás el editor alinearía a la izquierda.
      oPropiedades.Alignment.Horz := taRightJustify;
      oPropiedades.DisplayFormat := '#,##0';
      AColumnas[iIndice] := oColumna;
    end;
  end;
end;

procedure CrearColumnasAtributosDocumento(
  AVista: TcxGridDBTableView; const APrefijoNombre: string;
  var AColumnas: array of TcxGridDBColumn;
  AOnGetDataText: TcxGridGetDataTextEvent);
var
  iIndice: Integer;
  oColumna: TcxGridDBColumn;
begin
  if Assigned(AVista) then
  begin
    for iIndice := Low(AColumnas) to High(AColumnas) do
    begin
      oColumna := AVista.CreateColumn;
      oColumna.Name := APrefijoNombre + Format('%.2d', [iIndice + 1]);
      oColumna.Caption := '';
      oColumna.Width := 90;
      oColumna.Tag := -(iIndice + 1);
      oColumna.Visible := False;
      oColumna.Options.Editing := False;
      if Assigned(AOnGetDataText) then
        oColumna.OnGetDataText := AOnGetDataText;
      AColumnas[iIndice] := oColumna;
    end;
  end;
end;

procedure DesmontarModoEntradaDocumento(
  AVista: TcxGridDBTableView; ADataSet: TDataSet;
  var AModoEntrada: IModoEntradaGrid;
  const ARegistroLog: IRegistroLog);
begin
  if Assigned(AVista) then
  begin
    if AVista.Controller.EditingController.IsEditing then
      try
        AVista.Controller.EditingController.HideEdit(False);
      except
        on E: EInvalidOperation do
          // Ruido del editor inplace durante el desmontaje.
          if Assigned(ARegistroLog) then
            ARegistroLog.RegistrarAviso(
              'DesmontarModoEntradaDocumento: HideEdit ignorado: ' +
              E.Message);
      end;
  end;
  if Assigned(ADataSet) and (ADataSet.State in dsEditModes) then
    ADataSet.Cancel;
  if Assigned(AModoEntrada) then
    AModoEntrada.Desmontar;
  if Assigned(AVista) then
  begin
    AVista.OnInitEdit := nil;
    AVista.OnEditKeyDown := nil;
    // FZ-ISSUE-791: el modo SKU también engancha estas dos (FZ-ISSUE-350);
    // sin quitarlas, Enter en el modo siguiente llamaba al modo liberado.
    AVista.OnEditKeyPress := nil;
    AVista.OnKeyPress := nil;
    AVista.OnEditing := nil;
    AVista.OnFocusedRecordChanged := nil;
    AVista.OnFocusedItemChanged := nil;
    AVista.OnCustomDrawCell := nil;
    AVista.ClearItems;
  end;
  AModoEntrada := nil;
end;

procedure PrepararReconstruccionModoDocumento(
  AVista: TcxGridDBTableView; ADataSet: TDataSet;
  var AModoEntrada: IModoEntradaGrid;
  var AColumnasTallas: array of TcxGridDBColumn;
  var AColumnasAtributos: array of TcxGridDBColumn;
  var AColColorPivot: TcxGridDBColumn);
var
  iIndice: Integer;
begin
  DesmontarModoEntradaDocumento(AVista, ADataSet, AModoEntrada);
  for iIndice := Low(AColumnasTallas) to High(AColumnasTallas) do
    AColumnasTallas[iIndice] := nil;
  for iIndice := Low(AColumnasAtributos) to
    High(AColumnasAtributos) do
    AColumnasAtributos[iIndice] := nil;
  AColColorPivot := nil;
end;

function ConstruirModoEntradaDocumento(
  const AModoEntrada: IModoEntradaGrid;
  AOnResuelto: TSkuResueltoEvent;
  AOnEntrarEdicion, AOnSalirEdicion: TNotifyEvent;
  AModoSeleccionado: TModoColumnasSku;
  const AModosDegradables: TConjuntoModosColumnasSku;
  const AContextoLog: string;
  const ARegistroLog: IRegistroLog): Boolean;
begin
  Result := True;
  try
    AModoEntrada.Construir(
      AOnResuelto, AOnEntrarEdicion, AOnSalirEdicion);
  except
    on E: Exception do
    begin
      if AModoSeleccionado in AModosDegradables then
      begin
        if Assigned(ARegistroLog) then
          ARegistroLog.RegistrarError(
            AContextoLog +
            ': fallo construyendo tallas horizontal, ' +
            'se degrada a SKU: ' + E.Message);
        Result := False;
      end
      else
        raise;
    end;
  end;
end;

procedure ConfigurarColumnaBotonDocumento(
  AColumna: TcxGridDBColumn;
  AOnButtonClick: TcxEditButtonClickEvent;
  AOnValidate: TcxEditValidateEvent);
var
  oBoton: TcxEditButton;
  oPropiedades: TcxButtonEditProperties;
begin
  if Assigned(AColumna) then
  begin
    AColumna.PropertiesClass := TcxButtonEditProperties;
    AColumna.Options.ShowEditButtons := isebAlways;
    oPropiedades := TcxButtonEditProperties(AColumna.Properties);
    oPropiedades.Buttons.Clear;
    oBoton := oPropiedades.Buttons.Add;
    oBoton.Default := True;
    oBoton.Kind := bkEllipsis;
    oPropiedades.OnButtonClick := AOnButtonClick;
    oPropiedades.OnValidate := AOnValidate;
  end;
end;

function ConfigurarColumnaBusquedaDocumento(
  AVista: TcxGridDBTableView; const ACampo: string;
  AOnButtonClick: TcxEditButtonClickEvent;
  AOnValidate: TcxEditValidateEvent): TcxGridDBColumn;
begin
  Result := nil;
  if Assigned(AVista) then
    Result := AVista.GetColumnByFieldName(ACampo);
  ConfigurarColumnaBotonDocumento(
    Result, AOnButtonClick, AOnValidate);
end;

function CrearColumnaColorPivoteDocumento(
  AVista: TcxGridDBTableView; const ANombre: string;
  AAncho: Integer): TcxGridDBColumn;
begin
  Result := nil;
  if Assigned(AVista) then
  begin
    Result := AVista.CreateColumn;
    Result.Name := ANombre;
    Result.Caption := SCaptionColColor;
    Result.Width := AAncho;
    Result.Visible := False;
    Result.Options.Editing := True;
  end;
end;

procedure LiberarModoYGestoresDocumento(
  var AModoEntrada: IModoEntradaGrid;
  var APivote: TGridPivoteCompra;
  var AGestorTallas: TGestorGridTallas;
  const ARegistroLog: IRegistroLog);
begin
  if Assigned(AModoEntrada) then
  begin
    try
      AModoEntrada.Desmontar;
    except
      // El cierre no debe quedar bloqueado por un desmontaje parcial.
      on E: Exception do
        if Assigned(ARegistroLog) then
          ARegistroLog.RegistrarAviso(
            'LiberarModoYGestoresDocumento: Desmontar fallo: ' +
            E.Message);
    end;
    AModoEntrada := nil;
  end;
  FreeAndNil(APivote);
  FreeAndNil(AGestorTallas);
end;

procedure ActualizarModoEntradaAlNavegarDocumento(
  AField: TField; ALineas: TDataSet; AMaster: TDataSource;
  AConstruido: Boolean; AModo: TModoColumnasSku;
  AReconstruirTallas: Boolean;
  AConstruir, ADesempaquetar: TAccionDocumento);
var
  bMasterEditable: Boolean;
begin
  bMasterEditable := Assigned(AMaster) and
    (AMaster.State in dsEditModes);
  if (AField = nil) and Assigned(ALineas) and ALineas.Active and
     (not bMasterEditable) then
  begin
    if (not AConstruido) or
       (AReconstruirTallas and (AModo = mcsTallasHorPed)) then
    begin
      if Assigned(AConstruir) then
        AConstruir;
    end
    else if (AModo = mcsAuto) and Assigned(ADesempaquetar) then
      ADesempaquetar;
  end;
end;

// Alta de cabecera en tallas horizontal: la vista pinta una copia en
// memoria de las lineas y seguia mostrando las del documento anterior
// hasta grabar (FZ-ISSUE-035, como FZ-ISSUE-032 en pedidos). Reconstruye
// una sola vez por alta: el detalle ya llega vacio y la reconstruccion
// no escribe nada. Al salir del alta el indicador se rearma.
// Un alta se teclea en Desglose (peticion del usuario, FZ-ISSUE-238): las
// bandas Pedido / A recibir / Pendiente son para consultar y recibir. El
// modo se queda en Desglose hasta que el usuario lo cambie con F1.
procedure ReconstruirModoEntradaEnAltaDocumento(
  AField: TField; ALineas: TDataSet; AMaster: TDataSource;
  AConstruido: Boolean; var AModo: TModoColumnasSku;
  var AAltaReconstruida: Boolean; AConstruir: TAccionDocumento;
  AConservarModo: Boolean);
begin
  if not (Assigned(AMaster) and (AMaster.State = dsInsert)) then
    AAltaReconstruida := False
  else if (AField = nil) and (not AAltaReconstruida) and AConstruido and
     (AModo = mcsTallasHorPed) and Assigned(ALineas) and
     ALineas.Active and Assigned(AConstruir) then
  begin
    // Antes de construir: la reconstruccion no debe volver a entrar.
    AAltaReconstruida := True;
    // Un albarán de banda única admite la entrada directa por talla.
    if not AConservarModo then
      AModo := mcsAuto;
    AConstruir;
  end;
end;

procedure ActualizarFocoLineaDocumento(
  AGestorTallas: TGestorGridTallas;
  APivote: TGridPivoteCompra; AMostrarAtributos: Boolean;
  ACargarAtributos: TAccionDocumento);
begin
  if Assigned(AGestorTallas) and Assigned(APivote) and
     APivote.Activo then
    AGestorTallas.ActualizarCaptionsLineaActiva;
  if AMostrarAtributos and Assigned(ACargarAtributos) then
    ACargarAtributos;
end;

procedure ConfigurarEdicionExcelLineasDocumento(
  AVista: TcxGridDBTableView);
begin
  if AVista <> nil then
  begin
    AVista.OptionsBehavior.AlwaysShowEditor := True;
    AVista.OptionsBehavior.ImmediateEditor := True;
    AVista.OptionsBehavior.IncSearch := False;
    AVista.OptionsBehavior.IncSearchItem := nil;
    AVista.OptionsBehavior.FocusCellOnCycle := True;
    AVista.OptionsBehavior.FocusCellOnTab := True;
    AVista.OptionsBehavior.GoToNextCellOnEnter := True;
    AVista.OptionsSelection.CellSelect := True;
  end;
end;

function PulsandoCeldaDocumento(AVista: TcxGridDBTableView): Boolean;
var
  oDatos: TDataSet;
begin
  oDatos := AVista.DataController.DataSet;
  Result := (GetKeyState(VK_LBUTTON) < 0) and AVista.Site.HandleAllocated and
    Assigned(oDatos) and oDatos.Active and (oDatos.State <> dsInsert) and
    (AVista.GetHitTest(AVista.Site.ScreenToClient(Mouse.CursorPos)) is
      TcxGridRecordCellHitTest);
end;

procedure EntrarGridLineasDocumento(
  AFormulario: TForm; AConstruido, AReconstruir: Boolean;
  var AModoEntrada: IModoEntradaGrid;
  AAsegurarLinea, AConstruir: TAccionDocumento;
  AMostrarEditorEntrada: Boolean);
begin
  inLibGridTallasInline.ActivarEnterComoTab(
    AFormulario, False);
  if Assigned(AAsegurarLinea) then
    AAsegurarLinea;
  if (not AConstruido) or AReconstruir then
  begin
    if Assigned(AConstruir) then
      AConstruir;
    if Assigned(AAsegurarLinea) then
      AAsegurarLinea;
  end;
  if AMostrarEditorEntrada and Assigned(AModoEntrada) then
    AModoEntrada.MostrarEditor;
end;

// Línea sin identificar el artículo: ni código de artículo, ni SKU, ni
// código de barras. Sin esos campos decide si se ha tocado.
function LineaDocumentoSinArticulo(ADataSet: TDataSet): Boolean;
var
  oCampo: TField;
  bHayCampos: Boolean;
begin
  Result := True;
  bHayCampos := False;
  for oCampo in ADataSet.Fields do
  begin
    if StartsText('CODIGO_ART_', oCampo.FieldName) or
       StartsText('CODIGO_UNIDAD_', oCampo.FieldName) or
       StartsText('CODBAR_', oCampo.FieldName) then
    begin
      bHayCampos := True;
      if Trim(oCampo.AsString) <> '' then
        Result := False;
    end;
  end;
  if not bHayCampos then
    Result := not ADataSet.Modified;
end;

function AltaVaciaDocumento(ALineas: TDataSet; const ASufijo: string;
  ACantidadInicial: Integer): Boolean;
  function SinTexto(const APrefijo: string): Boolean;
  var
    oCampo: TField;
  begin
    oCampo := ALineas.FindField(APrefijo + ASufijo);
    Result := not Assigned(oCampo) or (Trim(oCampo.AsString) = '');
  end;

  function SinImporte(const APrefijo: string): Boolean;
  var
    oCampo: TField;
  begin
    oCampo := ALineas.FindField(APrefijo + ASufijo);
    Result := not Assigned(oCampo) or (oCampo.AsFloat = 0);
  end;

begin
  // El lector deja la cantidad inicial y los valores de la cabecera.
  // Una línea empezada a mano debe seguir pasando por la validación.
  Result := (ALineas.State = dsInsert) and LineaDocumentoSinArticulo(ALineas) and
     SinTexto('CODIGOPRODPS_') and SinTexto('DESCRIPCION_ARTICULO_') and
     SinTexto('LOTE_') and SinTexto('FECHA_CADUCIDAD_') and
     SinImporte('PRECIO_COMPRA_SIVA_ARTICULO_') and
     SinImporte('PRECIO_COMPRA_CIVA_ARTICULO_') and
     SinImporte('PRECIO_VENTA_SIVA_ARTICULO_') and
     SinImporte('PRECIO_VENTA_CIVA_ARTICULO_') and
     SinImporte('PORCENTAJE_DTO_') and SinImporte('PRECIO_DTO_') and
     (ALineas.FieldByName('CANTIDAD_' + ASufijo).AsFloat =
      ACantidadInicial);
end;

destructor TSalidaAltaVacia.Destroy;
begin
  TThread.RemoveQueuedEvents(CancelarFila);
  inherited;
end;

procedure TSalidaAltaVacia.AntesDeGuardar(DataSet: TDataSet);
begin
  // FZ-ISSUE-2925. Al cambiar de fila, el grid intenta confirmar el alta
  // del lector. Igual que en compras, cancelar fuera de la notificación
  // para no invalidar la fila que la rejilla está procesando.
  if AltaVaciaDocumento(DataSet, FSufijo, FCantidadInicial) then
  begin
    TThread.RemoveQueuedEvents(CancelarFila);
    TThread.ForceQueue(nil, CancelarFila);
    Abort;
  end;
  if Assigned(FAntesDeGuardar) then
    FAntesDeGuardar(DataSet);
end;

procedure TSalidaAltaVacia.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  if (Operation = opRemove) and (AComponent = FVista) then
    FVista := nil;
  inherited;
end;

procedure TSalidaAltaVacia.CancelarFila;
var
  Lineas: TDataSet;
begin
  Lineas := TDataSet(Owner);
  if not (csDestroying in Lineas.ComponentState) and
     AltaVaciaDocumento(Lineas, FSufijo, FCantidadInicial) then
  begin
    Lineas.Cancel;
    // FZ-ISSUE-2932. Al abortar el Post, la selección múltiple queda
    // en la fila anterior al alta aunque el cursor ya se ha desplazado.
    if Assigned(FVista) and FVista.OptionsSelection.MultiSelect and
       (FVista.DataController.DataSet = Lineas) and
       Assigned(FVista.Controller.FocusedRecord) then
    begin
      FVista.Controller.ClearSelection;
      FVista.Controller.FocusedRecord.Selected := True;
    end;
  end;
end;

procedure ConfigurarSalidaAltaVacia(ALineas: TDataSet;
  const ASufijo: string; ACantidadInicial: Integer;
  AVista: TcxGridDBTableView);
var
  Salida: TSalidaAltaVacia;
begin
  Salida := TSalidaAltaVacia.Create(ALineas);
  Salida.FVista := AVista;
  if Assigned(AVista) then
    AVista.FreeNotification(Salida);
  Salida.FSufijo := ASufijo;
  Salida.FCantidadInicial := ACantidadInicial;
  Salida.FAntesDeGuardar := ALineas.BeforePost;
  ALineas.BeforePost := Salida.AntesDeGuardar;
end;

procedure DescartarAltaVaciaDocumento(AVista: TcxGridDBTableView;
  ALineas: TDataSet; const ASufijo: string; ACantidadInicial: Integer);
begin
  // El pivote edita su propia fila y puede tener cantidades pendientes.
  if Assigned(ALineas) and (ALineas.State = dsInsert) and
     (AVista.DataController.DataSet = ALineas) then
  begin
    if AVista.Controller.EditingController.IsEditing then
      AVista.Controller.EditingController.HideEdit(True);
    if AltaVaciaDocumento(ALineas, ASufijo, ACantidadInicial) then
      ALineas.Cancel;
  end;
end;

procedure ConfirmarLineaDocumento(AVista: TcxGridDBTableView;
  AValidarDescarte: TValidarDescarteLinea);
var
  oDataSet: TDataSet;
begin
  if Assigned(AVista) then
  begin
    // Vuelca al campo lo tecleado en el editor inplace.
    if AVista.Controller.EditingController.IsEditing then
      AVista.Controller.EditingController.HideEdit(True);
    oDataSet := AVista.DataController.DataSet;
    if Assigned(oDataSet) and (oDataSet.State in dsEditModes) then
    begin
      if (oDataSet.State = dsInsert) and
         LineaDocumentoSinArticulo(oDataSet) then
      begin
        // FZ-ISSUE-2740. La última celda ya ha volcado su valor. Antes de
        // cancelar, dejar que el documento distinga un alta vacía de una
        // línea que el usuario ha empezado a completar sin artículo.
        if Assigned(AValidarDescarte) then
          AValidarDescarte(oDataSet);
        oDataSet.Cancel;
      end
      else if oDataSet.Modified then
        oDataSet.Post
      else
        oDataSet.Cancel;
    end;
  end;
end;

// FZ-ISSUE-3085/3086. La próxima lectura necesita la columna de
// entrada. Mantener el documento en consulta, sin crear un alta ni
// cambiar de pestaña si se grabó desde otra parte de la ficha.
procedure EnfocarArticuloDocumento(AVista: TcxGridDBTableView);
var
  Lineas: TDataSet;
  Columna: TcxGridDBColumn;
  Campo: string;
  I: Integer;
begin
  if Assigned(AVista) and Assigned(AVista.Control) and
     AVista.Control.Showing and AVista.Control.CanFocus and
     AVista.OptionsData.Editing then
  begin
    Lineas := AVista.DataController.DataSet;
    if Assigned(Lineas) and (Lineas.State = dsBrowse) and
       not Lineas.IsEmpty and Lineas.CanModify then
    begin
      AVista.Control.SetFocus;
      Columna := nil;
      for I := 0 to AVista.ColumnCount - 1 do
      begin
        Campo := AVista.Columns[I].DataBinding.FieldName;
        if (Columna = nil) and AVista.Columns[I].Visible and
           (StartsText('CODIGO_ART_', Campo) or
            StartsText('CODIGO_UNIDAD_', Campo)) then
          Columna := AVista.Columns[I];
      end;
      if Assigned(Columna) then
        AVista.Controller.FocusedColumn := Columna;
    end;
  end;
end;

function EsperaLecturaDocumento(AVista: TcxGridDBTableView): Boolean;
var
  Lineas: TDataSet;
  FilaVista: TField;
begin
  Result := False;
  if Assigned(AVista) and Assigned(AVista.Control) and
     Assigned(Screen.ActiveControl) and
     ((Screen.ActiveControl = AVista.Control) or
      AVista.Control.ContainsControl(Screen.ActiveControl)) then
  begin
    Lineas := AVista.DataController.DataSet;
    if Assigned(Lineas) and Lineas.Active then
    begin
      // En tallas la fila de espera se publica en la copia visual
      // con número cero. Sigue lista para leer aunque esté en dsBrowse.
      FilaVista := Lineas.FindField(CAMPO_LINEA_VISTA_PIVOTE);
      Result := ((Lineas.State = dsInsert) or
        (Assigned(FilaVista) and not FilaVista.IsNull and
         (FilaVista.AsInteger = 0))) and LineaDocumentoSinArticulo(Lineas);
    end;
  end;
end;

procedure ReanudarLecturaDocumento(AVista: TcxGridDBTableView;
  const AEntrada: IModoEntradaGrid);
var
  Lineas: TDataSet;
begin
  Lineas := AVista.DataController.DataSet;
  if Assigned(AEntrada) and Assigned(Lineas) and Lineas.Active and
     Lineas.CanModify and AVista.OptionsData.Editing and
     (AVista.OptionsData.Inserting or
      Supports(AEntrada, IPivoteVentaAnadirLinea)) then
    AnadirLineaDocumento(Lineas, AEntrada);
end;

// Tras una validación de cantidad, ocultar solo el editor deja el
// alta pendiente y la siguiente navegación vuelve a fallar.
function DescartarFilaSinArticuloConEscape(ARejilla: TWinControl;
  AVista: TcxGridDBTableView; ALineas: TDataSet): Boolean;
var
  Control: TWinControl;
begin
  Control := Screen.ActiveControl;
  Result := Assigned(ALineas) and (ALineas.State = dsInsert) and
    Assigned(ARejilla) and Assigned(Control) and
    ((Control = ARejilla) or ARejilla.ContainsControl(Control)) and
    not EsDesplegableAbierto(Control) and
    (AVista.DataController.DataSet = ALineas) and
    LineaDocumentoSinArticulo(ALineas);
  if Result then
  begin
    if AVista.Controller.EditingController.IsEditing then
      AVista.Controller.EditingController.HideEdit(False);
    if ALineas.State = dsInsert then
      ALineas.Cancel;
  end;
end;

// Escape llega primero por el atajo del principal en SDI y en pestañas.
// Limitar el descarte al alta enfocada y respetar los desplegables.
function DescartarAltaTallasDocumento(ARejilla: TWinControl;
  const AModoEntrada: IModoEntradaGrid): Boolean;
var
  Control: TWinControl;
  Pivote: IPivoteVentaAnadirLinea;
begin
  Control := Screen.ActiveControl;
  Result := Assigned(ARejilla) and Assigned(Control) and
    ((Control = ARejilla) or ARejilla.ContainsControl(Control)) and
    not EsDesplegableAbierto(Control) and
    Supports(AModoEntrada, IPivoteVentaAnadirLinea, Pivote) and
    Pivote.DescartarAltaActual;
end;

procedure AnadirLineaDocumento(ALineas: TDataSet;
  const AModoEntrada: IModoEntradaGrid);
var
  oPivote: IPivoteVentaAnadirLinea;
begin
  if Assigned(ALineas) and ALineas.Active then
  begin
    if Supports(AModoEntrada, IPivoteVentaAnadirLinea, oPivote) then
      oPivote.AnadirLineaNueva
    else
    begin
      if (ALineas.State <> dsInsert) or
         (not LineaDocumentoSinArticulo(ALineas)) then
        ALineas.Append;
      if Assigned(AModoEntrada) then
        AModoEntrada.MostrarEditor;
    end;
  end;
end;

function PreguntaBorrarLinea(ALineas: TDataSet;
  const APregunta: string): string;
var
  Campo: TField;
  Sku, Articulo, Linea: string;
begin
  for Campo in ALineas.Fields do
    if StartsText('CODIGO_UNIDAD_', Campo.FieldName) then
      Sku := Trim(Campo.AsString)
    else if StartsText('CODIGO_ART_', Campo.FieldName) then
      Articulo := Trim(Campo.AsString)
    else if StartsText('LINEA_', Campo.FieldName) and
            (Pos('_', Campo.FieldName, Length('LINEA_') + 1) = 0) then
      Linea := Trim(Campo.DisplayText);
  if Sku = '' then
    Sku := Articulo;
  Result := APregunta;
  if Sku <> '' then
  begin
    if Linea <> '' then
      Sku := Linea + ' · ' + Sku;
    Result := APregunta + sLineBreak + sLineBreak + Sku;
  end;
end;

procedure BorrarLineaDocumento(ALineas: TDataSet;
  const AModoEntrada: IModoEntradaGrid; const APregunta: string;
  AReanudarEntrada: TNotifyEvent);
var
  oPivote: IPivoteVentaBorrarGrupo;

  procedure ReanudarLectura;
  begin
    // También al cancelar una inserción, el Intro del lector debe
    // encontrar el editor de artículo y no el botón de borrar.
    if Assigned(AReanudarEntrada) and ALineas.Active and
       ALineas.CanModify then
      AReanudarEntrada(nil);
  end;

begin
  if Assigned(ALineas) and ALineas.Active then
  begin
    if Supports(AModoEntrada, IPivoteVentaBorrarGrupo, oPivote) then
    begin
      if oPivote.DescartarFilaVacia then
        ReanudarLectura
      else if MessageDlg_fza(SPreguntaEliminarLineaTallasVenta,
           mtConfirmation, [mbYes, mbNo], 0) = mrYes then
        oPivote.BorrarGrupoActual;
    end
    else if ALineas.State = dsInsert then
    begin
      // Una línea sin publicar sólo tiene un búfer local.
      if LineaDocumentoSinArticulo(ALineas) or
         (MessageDlg_fza(PreguntaBorrarLinea(ALineas, APregunta),
           mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
      begin
        ALineas.Cancel;
        ReanudarLectura;
      end;
    end
    else if (not ALineas.IsEmpty) and
            (MessageDlg_fza(PreguntaBorrarLinea(ALineas, APregunta),
               mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
    begin
      ALineas.Delete;
      ReanudarLectura;
    end;
  end;
end;

// FZ-ISSUE-2997. F1 reconstruye las columnas y confirma la fila.
// No publicar un cambio de almacén sin que se haya aceptado la edición.
function AlmacenPendienteDeConfirmar(AVista: TcxGridDBTableView): Boolean;
var
  Datos: TDataSet;
  Campo: TField;
begin
  Result := False;
  if Assigned(AVista) then
  begin
    Datos := AVista.DataController.DataSet;
    if Assigned(Datos) and (Datos.State = dsEdit) then
    begin
      if AVista.Controller.EditingController.IsEditing then
        AVista.Controller.EditingController.HideEdit(True);
      if (Datos.State = dsEdit) and Datos.Modified then
        for Campo in Datos.Fields do
          if (StartsText('CODIGO_ALMACEN_', Campo.FieldName) or
              SameText(Campo.FieldName, 'CODIGO_ALM_DTL')) and
             not SameText(Trim(Campo.AsString),
               Trim(VarToStr(Campo.OldValue))) then
            Result := True;
    end;
  end;
end;

function CambiarModoEntradaDocumento(
  var AModo: TModoColumnasSku; ANuevoModo: TModoColumnasSku;
  AVista: TcxGridDBTableView; AConstruir: TAccionDocumento;
  AValidarDescarte: TValidarDescarteLinea): Boolean;
begin
  Result := AModo <> ANuevoModo;
  if Result then
  begin
    ConfirmarLineaDocumento(AVista, AValidarDescarte);
    AModo := ANuevoModo;
    if Assigned(AConstruir) then
      AConstruir;
  end;
end;

function ProcesarTeclaCambioModoDocumento(
  var ATecla: Word; AShift: TShiftState; AHabilitado: Boolean;
  var AModo: TModoColumnasSku;
  const ACiclo: array of TModoColumnasSku;
  AVista: TcxGridDBTableView; var AEntrada: IModoEntradaGrid;
  AConstruir: TAccionDocumento;
  AValidarDescarte: TValidarDescarteLinea): Boolean;
var
  iIndice: Integer;
  ModoNuevo: TModoColumnasSku;
  Esperando: Boolean;
begin
  Result := (ATecla = VK_F1) and (AShift = []) and AHabilitado and
    (Length(ACiclo) > 0);
  if Result then
  begin
    ModoNuevo := ACiclo[0];
    for iIndice := Low(ACiclo) to High(ACiclo) do
    begin
      if AModo = ACiclo[iIndice] then
      begin
        if iIndice < High(ACiclo) then
          ModoNuevo := ACiclo[iIndice + 1];
      end;
    end;
    ATecla := 0;
    Esperando := EsperaLecturaDocumento(AVista);
    try
      if AlmacenPendienteDeConfirmar(AVista) then
        ShowMessage_fza(SAvisoCambioAlmacenAntesDeVista)
      else if CambiarModoEntradaDocumento(AModo, ModoNuevo, AVista,
                AConstruir, AValidarDescarte) and Esperando then
        ReanudarLecturaDocumento(AVista, AEntrada);
    except
      on E: EStockNoConfirmado do
      begin
        EnfocarArticuloDocumento(AVista);
        raise;
      end;
    end;
  end;
end;

procedure PersistirPreferenciaPivoteDocumento(
  ADataSet: TDataSet; const ACampo: string; AActivo: Boolean);
var
  oCampo: TField;
  sValor: string;
begin
  oCampo := nil;
  if Assigned(ADataSet) then
  begin
    if ADataSet.Active and (not ADataSet.IsEmpty) then
      oCampo := ADataSet.FindField(ACampo);
  end;
  if Assigned(oCampo) then
  begin
    if not (ADataSet.State in dsEditModes) then
      ADataSet.Edit;
    sValor := 'N';
    if AActivo then
      sValor := 'S';
    oCampo.AsString := sValor;
    ADataSet.Post;
  end;
end;

// DataSource de las líneas reales de la rejilla. En «Tallas horiz.» la
// rejilla muestra una copia en memoria, pero el pivote deja las líneas
// reales en la línea enfocada: la foto (miniatura y Ctrl+F) se engancha
// a ellas y no se pierde al cambiar de modo con F1.
function FuenteLineasFotoDocumento(
  AVista: TcxGridDBTableView): TDataSource;
begin
  Result := nil;
  if Assigned(AVista) then
    Result := AVista.DataController.DataSource;
  if (Result is TDataSourceVistaPivote) and
     Assigned(TDataSourceVistaPivote(Result).Original) then
    Result := TDataSourceVistaPivote(Result).Original;
end;

procedure ResolverArtSkuActivoDocumento(
  AVista: TcxGridDBTableView; out ACodArt, ACodSku: string);
var
  oDataSource: TDataSource;
begin
  ACodArt := '';
  ACodSku := '';
  oDataSource := FuenteLineasFotoDocumento(AVista);
  if Assigned(oDataSource) then
    inLibFotos.LeerArtSkuDeDataSet(
      oDataSource.DataSet, ACodArt, ACodSku);
end;

function DataSourcesParaFotoDocumento(
  ACabecera: TDataSource; AVista: TcxGridDBTableView):
  TArray<TDataSource>;
var
  oDetalle: TDataSource;
begin
  oDetalle := FuenteLineasFotoDocumento(AVista);
  if Assigned(oDetalle) then
    Result := [ACabecera, oDetalle]
  else
    Result := [ACabecera];
end;

procedure ConfigurarTablaPrincipalDocumento(
  const AAnfitrion: IAnfitrionDatosDocumento; ACabecera: TDataSource;
  AVistaLineas: TcxGridDBTableView; ASourceLineas: TDataSource;
  const AConsultasDetalle: array of TUniQuery;
  var AClavePrincipal: string; const AClave: string);
var
  iIndice: Integer;
begin
  if Assigned(AAnfitrion) and Assigned(ACabecera) then
  begin
    ACabecera.DataSet := AAnfitrion.ObtenerTablaPrincipal;
    AAnfitrion.AsignarMaestroCabecera(ACabecera);
  end;
  if Assigned(AVistaLineas) then
    AVistaLineas.DataController.DataSource := ASourceLineas;
  for iIndice := Low(AConsultasDetalle) to
    High(AConsultasDetalle) do
  begin
    if Assigned(AConsultasDetalle[iIndice]) then
      AConsultasDetalle[iIndice].MasterSource := ACabecera;
  end;
  if AClave <> '' then
    AClavePrincipal := AClave;
end;

function CrearConfigColumnasSkuDocumento(
  const AServicios: TServiciosColumnasSku;
  const AContextoSesion: IContextoSesionAplicacion;
  AVista: TcxGridDBTableView; ADataSet: TDataSet;
  AModo: TModoColumnasSku; const AAlmacenStock,
  APrefijoLinea: string): TConfigColumnasSku;
var
  iIndice: Integer;
begin
  Result := Default(TConfigColumnasSku);
  Result.Servicios := AServicios;
  Result.ContextoSesion := AContextoSesion;
  Result.View := AVista;
  Result.Cds := ADataSet;
  Result.Modo := AModo;
  Result.AlmacenStock := AAlmacenStock;
  Result.Distribuido := False;
  Result.Campos.CodigoArt := 'CODIGO_ART_' + APrefijoLinea;
  Result.Campos.CodigoUnidad := 'CODIGO_UNIDAD_' + APrefijoLinea;
  Result.Campos.Descripcion :=
    'DESCRIPCION_ARTICULO_' + APrefijoLinea;
  Result.Campos.Cantidad := 'CANTIDAD_' + APrefijoLinea;
  Result.Campos.Almacen := 'CODIGO_ALMACEN_' + APrefijoLinea;
  Result.Campos.NumAtributos :=
    'NUM_ATRIBUTOS_' + APrefijoLinea;
  for iIndice := 1 to 5 do
  begin
    Result.Campos.AttrValor[iIndice] := 'ATTR' +
      IntToStr(iIndice) + '_VALOR_' + APrefijoLinea;
    Result.Campos.AttrNombre[iIndice] := 'ATTR' +
      IntToStr(iIndice) + '_NOMBRE_' + APrefijoLinea;
  end;
  // En Desglose el reparto automático puede reducir a su mínimo una
  // columna ensanchada a mano aunque Width conserve el valor guardado.
  Result.DesplazamientoHorizontal :=
    DetectarModoColumnasSku(Result) = mcsDesglose;
end;

function CrearColumnaHostDocumento(
  AVista: TcxGridDBTableView; const ACaption, ACampo: string;
  AAncho: Integer; AEditable: Boolean;
  APpiCabecera: Integer): TcxGridDBColumn;
begin
  Result := nil;
  if Assigned(AVista) then
  begin
    Result := AVista.CreateColumn;
    Result.Caption := ACaption;
    Result.DataBinding.FieldName := ACampo;
    // Las columnas creadas al entrar en la rejilla ya no pasan por el
    // escalado inicial del formulario. Medir también el título traducido.
    if (APpiCabecera > 0) and (ACaption <> '') then
      AAncho := Max(AAncho, MedirTextoColumnaDocumento(Result, True,
        ACaption) + MulDiv(26, APpiCabecera, USER_DEFAULT_SCREEN_DPI));
    Result.Width := AAncho;
    Result.Options.Editing := AEditable;
  end;
end;

function CrearColumnaDescuentoCompra(AVista: TcxGridDBTableView;
  const ASufijo: string): TcxGridDBColumn;
begin
  Result := CrearColumnaHostDocumento(AVista,
    SCaptionDescuentoLineaCompra, 'PORCENTAJE_DTO_' + ASufijo, 75, True);
  Result.PropertiesClass := TcxCurrencyEditProperties;
  TcxCurrencyEditProperties(Result.Properties).MinValue := 0;
  TcxCurrencyEditProperties(Result.Properties).MaxValue := 100;
  TcxCurrencyEditProperties(Result.Properties).DisplayFormat := '0.00 "%"';
end;

procedure AplicarVisibilidadModeloProveedor(AVista: TcxGridDBTableView;
  const ACampo: string; AOcultar: Boolean);
var
  Columna: TcxGridDBColumn;
begin
  Columna := AVista.GetColumnByFieldName(ACampo);
  if Assigned(Columna) and (Columna.VisibleForCustomization = AOcultar) then
  begin
    Columna.VisibleForCustomization := not AOcultar;
    Columna.Visible := not AOcultar;
  end;
end;

function CrearColumnasHostDocumentoCompra(
  AVista: TcxGridDBTableView; AModo: TModoColumnasSku;
  const APrefijoLinea: string): TColumnasHostDocumentoCompra;
begin
  Result := Default(TColumnasHostDocumentoCompra);
  Result.ColLinea := CrearColumnaHostDocumento(
    AVista, SCaptionColumnaPedidoLinea,
    'LINEA_' + APrefijoLinea, 60, False);
  CrearColumnaHostDocumento(AVista, SCaptionColumnaPedidoModeloProveedor,
    'REF_PRV_' + APrefijoLinea, 130, True);
  CrearColumnaHostDocumento(AVista, SCaptionColumnaPedidoDescripcion,
    'DESCRIPCION_ARTICULO_' + APrefijoLinea, 260,
    (APrefijoLinea = 'FACCLIN') and (AModo <> mcsTallasHorPed));
  if AModo <> mcsTallasHorPed then
    Result.ColCantidad := CrearColumnaHostDocumento(
      AVista, SCaptionColCantidad,
      'CANTIDAD_' + APrefijoLinea, 80, True);
  // FZ-ISSUE-211: tambien en el modo bandas, para formatear las
  // cantidades con los decimales de la unidad de cada fila.
  Result.ColTipoCantidad := CrearColumnaHostDocumento(
    AVista, '', 'TIPO_CANTIDAD_ARTICULO_' + APrefijoLinea,
    90, False);
  Result.ColPrecioCompra := CrearColumnaHostDocumento(
    AVista, SCaptionColumnaPedidoPrecioCompra,
    'PRECIO_COMPRA_SIVA_ARTICULO_' + APrefijoLinea, 130, True);
  FormatearColumnaMonetaria(Result.ColPrecioCompra);
  if APrefijoLinea = 'ALBCLIN' then
    CrearColumnaDescuentoCompra(AVista, APrefijoLinea);
  CrearColumnaHostDocumento(AVista, SCaptionColumnaPedidoPorcentajeIva,
    'PORCENTAJE_IVA_' + APrefijoLinea, 70, APrefijoLinea <> 'ALBCLIN');
  if AModo = mcsTallasHorPed then
    Result.ColTotalUds := CrearColumnaHostDocumento(AVista,
      SCaptionColumnaCompraTotalUnidades,
      'TOTAL_' + APrefijoLinea, 100, False)
  else
    FormatearColumnaMonetaria(
      CrearColumnaHostDocumento(AVista, SCaptionColumnaPedidoTotal,
        'TOTAL_' + APrefijoLinea, 100, False));
  Result.ColAlmacen := CrearColumnaHostDocumento(AVista,
    SCaptionColumnaPedidoAlmacen,
    'CODIGO_ALMACEN_' + APrefijoLinea, 90, True);
  if Assigned(Result.ColLinea) then
    Result.ColLinea.Index := 0;
end;

procedure RotularColumnasHostDocumentoCompra(
  AVista: TcxGridDBTableView; AModo: TModoColumnasSku;
  const APrefijoLinea: string);
  procedure Rotular(const ACampo, ATexto: string);
  var
    oColumna: TcxGridDBColumn;
  begin
    if Assigned(AVista) then
    begin
      oColumna := AVista.GetColumnByFieldName(ACampo + APrefijoLinea);
      if Assigned(oColumna) then
        oColumna.Caption := ATexto;
    end;
  end;
begin
  Rotular('LINEA_', SCaptionColumnaPedidoLinea);
  Rotular('REF_PRV_', SCaptionColumnaPedidoModeloProveedor);
  Rotular('DESCRIPCION_ARTICULO_', SCaptionColumnaPedidoDescripcion);
  Rotular('CANTIDAD_', SCaptionColCantidad);
  Rotular('PRECIO_COMPRA_SIVA_ARTICULO_', SCaptionColumnaPedidoPrecioCompra);
  Rotular('PORCENTAJE_DTO_', SCaptionDescuentoLineaCompra);
  Rotular('PORCENTAJE_IVA_', SCaptionColumnaPedidoPorcentajeIva);
  if AModo = mcsTallasHorPed then
    Rotular('TOTAL_', SCaptionColumnaCompraTotalUnidades)
  else
    Rotular('TOTAL_', SCaptionColumnaPedidoTotal);
  Rotular('CODIGO_ALMACEN_', SCaptionColumnaPedidoAlmacen);
  Rotular('CODIGO_ART_', SCaptionColArticulo);
  if AModo = mcsSku then
    Rotular('CODIGO_UNIDAD_', SCaptionColSkuArtColorTalla)
  else
    Rotular('CODIGO_UNIDAD_', SCaptionColSku);
  Rotular('LOTE_', SCaptionColumnaLoteSerie);
  Rotular('FECHA_CADUCIDAD_', SCaptionColumnaCaducidad);
end;

procedure VincularCantidadesHostDocumentoCompra(
  const AColumnas: TColumnasHostDocumentoCompra;
  const ATallas: array of TcxGridDBColumn;
  AUnidades: TUnidadesMedida; AValidarCantidad: TcxEditValidateEvent);
var
  bMostrarUnidad: Boolean;
begin
  bMostrarUnidad := AColumnas.ColCantidad <> nil;
  VincularCantidadGrid(AColumnas.ColCantidad, AColumnas.ColTipoCantidad,
    AUnidades, bMostrarUnidad, AValidarCantidad);
  VincularCantidadesGrid(ATallas, AColumnas.ColTipoCantidad, AUnidades,
    bMostrarUnidad);
  VincularCantidadGrid(AColumnas.ColTotalUds, AColumnas.ColTipoCantidad,
    AUnidades, bMostrarUnidad);
end;

// Texto libre generaba stock en almacenes inexistentes (FZ-ISSUE-108).
procedure ConvertirColumnaAlmacenEnLista(AColumna: TcxGridDBColumn;
  AAlmacenes: TDataSource);
var
  Propiedades: TcxLookupComboBoxProperties;
  Columna: TcxLookupDBGridColumn;
begin
  if Assigned(AColumna) and Assigned(AAlmacenes) then
  begin
    AColumna.PropertiesClass := TcxLookupComboBoxProperties;
    Propiedades := TcxLookupComboBoxProperties(AColumna.Properties);
    Propiedades.BeginUpdate;
    try
      Propiedades.ListSource := AAlmacenes;
      Propiedades.KeyFieldNames := 'CODIGO_ALM_ALM';
      Propiedades.ListColumns.Clear;
      Columna := Propiedades.ListColumns.Add;
      Columna.FieldName := 'CODIGO_ALM_ALM';
      Columna.Caption := SCaptionColumnaCodigoAlmacen;
      Columna.Width := 60;
      Columna := Propiedades.ListColumns.Add;
      Columna.FieldName := 'NOMBRE_ALM_ALM';
      Columna.Caption := SCaptionColumnaNombreAlmacen;
      Columna.Width := 160;
      Propiedades.ListFieldIndex := 0;
      Propiedades.DropDownListStyle := lsFixedList;
      Propiedades.DropDownAutoSize := True;
      Propiedades.DropDownRows := 15;
      Propiedades.ImmediatePost := True;
    finally
      Propiedades.EndUpdate;
    end;
  end;
end;

function CrearConfigPivoteBandasDocumentoCompra(
  AConexion: TUniConnection; const AUsuario: string;
  ASourceMaster, ASourceLineas: TDataSource;
  const APrefijoCabecera, APrefijoLinea,
  ACampoPrecioBase: string;
  AMaxColumnas: Integer): TGridPivoteVentaConfig;
begin
  Result := Default(TGridPivoteVentaConfig);
  Result.Conexion := AConexion;
  Result.Usuario := AUsuario;
  Result.SourceMaster := ASourceMaster;
  Result.SourceLineas := ASourceLineas;
  Result.FieldSerieMaster := 'SERIE_' + APrefijoCabecera;
  Result.FieldNumeroMaster := 'NUMERO_' + APrefijoCabecera;
  Result.FieldLinea := 'LINEA_' + APrefijoLinea;
  Result.FieldArt := 'CODIGO_ART_' + APrefijoLinea;
  Result.FieldSku := 'CODIGO_UNIDAD_' + APrefijoLinea;
  Result.FieldDescripcion :=
    'DESCRIPCION_ARTICULO_' + APrefijoLinea;
  Result.FieldTipoCantidad :=
    'TIPO_CANTIDAD_ARTICULO_' + APrefijoLinea;
  Result.FieldCantidadPedida := 'CANTIDAD_' + APrefijoLinea;
  Result.FieldPrecioBase := ACampoPrecioBase;
  Result.FieldAlmacen := 'CODIGO_ALMACEN_' + APrefijoLinea;
  Result.FieldAlmacenMaster :=
    'CODIGO_ALM_' + APrefijoCabecera;
  Result.MaxColumnas := AMaxColumnas;
end;

procedure EstablecerVisibilidadColumnasDocumento(
  const AColumnas: array of TcxGridDBColumn; AVisible: Boolean);
var
  iIndice: Integer;
begin
  for iIndice := Low(AColumnas) to High(AColumnas) do
    if Assigned(AColumnas[iIndice]) then
      AColumnas[iIndice].Visible := AVisible;
end;

function CaptionModoLineasDocumento(const ACaptionBase,
  ACaptionSinConstruir: string; AConstruido: Boolean;
  AModo: TModoColumnasSku; AUsaBandasSeparadas: Boolean): string;
begin
  Result := ACaptionSinConstruir;
  if AConstruido then
  begin
    Result := Format(SCaptionTabModoDesglose, [ACaptionBase]);
    if AModo = mcsSku then
      Result := Format(SCaptionTabModoSku, [ACaptionBase])
    else if AModo = mcsTallasHorPed then
    begin
      if AUsaBandasSeparadas then
        Result := Format(SCaptionTabModoTallasHorizBandas,
                         [ACaptionBase])
      else
        Result := Format(SCaptionTabModoTallasHoriz, [ACaptionBase]);
    end
    else if AUsaBandasSeparadas and (AModo = mcsTallasInline) then
      Result := Format(SCaptionTabModoTallasHoriz, [ACaptionBase]);
  end;
end;

procedure RestablecerCaptionsAtributosDocumento(
  const AColumnas: array of TcxGridDBColumn);
var
  iIndice: Integer;
begin
  for iIndice := Low(AColumnas) to High(AColumnas) do
    if Assigned(AColumnas[iIndice]) then
      AColumnas[iIndice].Caption :=
        Format(SCaptionAtributoN, [iIndice + 1]);
end;

procedure AplicarNombresAtributosDocumento(
  const AColumnas: array of TcxGridDBColumn;
  const ANombres: array of string);
var
  iIndice: Integer;
begin
  iIndice := 0;
  while (iIndice <= High(AColumnas)) and
        (iIndice <= High(ANombres)) do
  begin
    if Assigned(AColumnas[iIndice]) then
      AColumnas[iIndice].Caption := ANombres[iIndice];
    Inc(iIndice);
  end;
end;

procedure RotularDesgloseDocumento(AVista: TcxGridDBTableView;
  const ACampoArticulo: string; const ALookup: IArticulosAtributosLookup;
  const AGlobales: IColumnasDocumentoLecturas);
var
  Lineas: TDataSet;
  Articulo: string;
  Atributos: TArray<TArticuloAtributo>;
  Nombres: TArray<string>;
  I: Integer;
begin
  // FZ-ISSUE-2922. El artículo define los ejes, igual que durante el alta.
  // El catálogo puede mezclar nombres de otras variaciones en ese orden.
  Lineas := AVista.DataController.DataSet;
  if Assigned(Lineas) and Lineas.Active and not Lineas.IsEmpty and
     Assigned(ALookup) then
  begin
    Articulo := Lineas.FieldByName(ACampoArticulo).AsString;
    Nombres := RotulosDesgloseMixto(AVista, ACampoArticulo, Articulo,
      ALookup);
    if (Length(Nombres) = 0) and (Articulo <> '') then
      Atributos := ALookup.ObtenerAtributos(Articulo);
  end;
  if Length(Atributos) > 0 then
  begin
    SetLength(Nombres, Length(Atributos));
    for I := 0 to High(Atributos) do
      Nombres[I] := TraducirRotuloAtributoVariacion(
        Atributos[I].NombreAtributo);
  end
  else if Length(Nombres) = 0 then
    Nombres := AGlobales.ListarNombresAtributosGlobales;
  AplicarNombresAtributosGlobalesDocumento(AVista, Nombres);
end;

procedure AplicarNombresAtributosGlobalesDocumento(
  AVista: TcxGridDBTableView; const ANombres: array of string);
var
  iColumna: Integer;
  iNombre: Integer;
  iOrden: Integer;
  oColumna: TcxGridDBColumn;
begin
  if Assigned(AVista) then
  begin
    iNombre := Low(ANombres);
    iOrden := 1;
    while iNombre <= High(ANombres) do
    begin
      for iColumna := 0 to AVista.ColumnCount - 1 do
      begin
        oColumna := AVista.Columns[iColumna];
        if oColumna.Tag = iOrden then
        begin
          oColumna.Caption := ANombres[iNombre];
          if ContainsText(oColumna.Caption, ' / ') and
             Assigned(AVista.Control) then
            oColumna.MinWidth := Max(oColumna.MinWidth,
              MedirTextoColumnaDocumento(oColumna, True, oColumna.Caption) +
              MulDiv(24, AVista.Control.CurrentPPI, USER_DEFAULT_SCREEN_DPI));
        end;
      end;
      Inc(iNombre);
      Inc(iOrden);
    end;
  end;
end;

function LeerNombresAtributosDocumento(AConsulta: TUniQuery;
  ALineas: TDataSet; const ACampoArticulo: string;
  ACantidadMaxima: Integer): TArray<string>;
var
  iIndice: Integer;
  sArticulo: string;
begin
  SetLength(Result, 0);
  if Assigned(AConsulta) and Assigned(ALineas) and ALineas.Active and
     not ALineas.IsEmpty then
  begin
    sArticulo := ALineas.FieldByName(ACampoArticulo).AsString;
    if sArticulo <> '' then
    begin
      AConsulta.Close;
      try
        AConsulta.ParamByName('ARTICULO').AsString := sArticulo;
        AConsulta.Open;
        iIndice := 0;
        while (not AConsulta.Eof) and
              (iIndice < ACantidadMaxima) do
        begin
          SetLength(Result, iIndice + 1);
          // FZ-ISSUE-2604: el nombre guardado es «Color» o «Talla».
          Result[iIndice] := TraducirRotuloAtributoVariacion(
            AConsulta.FieldByName('NOMBRE_ATRIBUTO').AsString);
          Inc(iIndice);
          AConsulta.Next;
        end;
      finally
        AConsulta.Close;
      end;
    end;
  end;
end;

procedure CargarCaptionsAtributosDocumento(AConsulta: TUniQuery;
  ALineas: TDataSet; const ACampoArticulo: string;
  const AColumnas: array of TcxGridDBColumn);
var
  aNombres: TArray<string>;
begin
  if Assigned(AConsulta) then
  begin
    RestablecerCaptionsAtributosDocumento(AColumnas);
    aNombres := LeerNombresAtributosDocumento(AConsulta, ALineas,
      ACampoArticulo, Length(AColumnas));
    AplicarNombresAtributosDocumento(AColumnas, aNombres);
  end;
end;

procedure ActualizarCaptionEjeFilaDocumento(AConsulta: TUniQuery;
  ALineas: TDataSet; const ACampoArticulo: string;
  AColumna: TcxGridDBColumn; var AArticuloLeido: string);
var
  aNombres: TArray<string>;
  sArticulo: string;
begin
  if Assigned(AConsulta) and Assigned(AColumna) and AColumna.Visible and
     Assigned(ALineas) and ALineas.Active and (not ALineas.IsEmpty) then
  begin
    sArticulo := ALineas.FieldByName(ACampoArticulo).AsString;
    if (sArticulo <> '') and (sArticulo <> AArticuloLeido) then
    begin
      AArticuloLeido := sArticulo;
      aNombres := LeerNombresAtributosDocumento(AConsulta, ALineas,
        ACampoArticulo, 1);
      if (Length(aNombres) > 0) and (Trim(aNombres[0]) <> '') then
        AColumna.Caption := aNombres[0]
      else
        AColumna.Caption := SCaptionColColor;
    end;
  end;
end;

function CopiarColumnasDocumento(
  const AColumnas: array of TcxGridDBColumn):
  TArray<TcxGridDBColumn>;
var
  iIndice: Integer;
begin
  SetLength(Result, Length(AColumnas));
  for iIndice := Low(AColumnas) to High(AColumnas) do
    Result[iIndice] := AColumnas[iIndice];
end;

function CrearConfigTallasDocumentoCompra(
  const AConfig: TConfigPivoteDocumentoCompra): TGridTallasConfig;
begin
  Result := Default(TGridTallasConfig);
  Result.Conexion := AConfig.Conexion;
  Result.ContextoSesion := AConfig.ContextoSesion;
  Result.Usuario := AConfig.Usuario;
  Result.Grid := AConfig.Vista;
  Result.SourceMaster := AConfig.SourceMaster;
  Result.SourceLineas := AConfig.SourceLineas;
  Result.ColumnasTallas := AConfig.ColumnasTallas;
  Result.FieldSerieMaster := 'SERIE_' + AConfig.PrefijoCabecera;
  Result.FieldNumeroMaster := 'NUMERO_' + AConfig.PrefijoCabecera;
  Result.FieldLinea := 'LINEA_' + AConfig.PrefijoLinea;
  Result.FieldArticulo := 'CODIGO_ART_' + AConfig.PrefijoLinea;
  Result.FieldConjuntoPivot := 'ID_AC_PIVOT_' + AConfig.PrefijoLinea;
  Result.FieldPrecioBase :=
    'PRECIO_COMPRA_SIVA_ARTICULO_' + AConfig.PrefijoLinea;
  Result.FieldTotalUds := 'TOTAL_UNIDADES_' + AConfig.PrefijoLinea;
  Result.FieldTotalLinea := 'TOTAL_' + AConfig.PrefijoLinea;
  Result.TablaCeldas := 'fza_' + AConfig.NombreTablaDocumento +
    '_compra_celdas';
  Result.FieldSerieCel := 'SERIE_' + AConfig.PrefijoCabecera + '_' +
    AConfig.PrefijoCelda;
  Result.FieldNumeroCel := 'NUMERO_' + AConfig.PrefijoCabecera + '_' +
    AConfig.PrefijoCelda;
  Result.FieldLineaCel := 'LINEA_' + AConfig.PrefijoCabecera + '_' +
    AConfig.PrefijoCelda;
  Result.FieldFilaCel := 'ID_FILA_' + AConfig.PrefijoCabecera + '_' +
    AConfig.PrefijoCelda;
  Result.FieldAvPivotCel := 'ID_AV_PIVOT_' + AConfig.PrefijoCelda;
  Result.FieldCantidadCel := 'CANTIDAD_' + AConfig.PrefijoCelda;
  Result.FieldAlmacenCel := 'CODIGO_ALM_' + AConfig.PrefijoCelda;
  Result.IdFilaFijo := 1;
  Result.MaxColumnas := Length(AConfig.ColumnasTallas);
end;

function CrearConfigPivoteDocumentoCompra(
  const AConfig: TConfigPivoteDocumentoCompra;
  AGestor: TGestorGridTallas): TGridPivoteCompraConfig;
var
  iCantidadCampos: Integer;
begin
  Result := Default(TGridPivoteCompraConfig);
  Result.Conexion := AConfig.Conexion;
  Result.RegistroLog := AConfig.RegistroLog;
  if AConfig.AplicarContextoPivote then
    Result.ContextoSesion := AConfig.ContextoSesion;
  Result.Grid := AConfig.Vista;
  Result.SourceMaster := AConfig.SourceMaster;
  Result.SourceLineas := AConfig.ConsultaLineas;
  Result.Gestor := AGestor;
  Result.ColColorPivot := AConfig.ColColorPivot;
  Result.ColColorProveedorPivot := AConfig.ColColorProveedorPivot;
  Result.ColumnasTallas := AConfig.ColumnasTallas;
  Result.MaxColumnasTallas := Length(AConfig.ColumnasTallas);
  Result.TablaLineas := 'fza_' + AConfig.NombreTablaDocumento +
    '_compra_lineas';
  Result.FieldSerieMaster := 'SERIE_' + AConfig.PrefijoCabecera;
  Result.FieldNumeroMaster := 'NUMERO_' + AConfig.PrefijoCabecera;
  Result.FieldSerieLin := 'SERIE_' + AConfig.PrefijoCabecera + '_' +
    AConfig.PrefijoLinea;
  Result.FieldNumeroLin := 'NUMERO_' + AConfig.PrefijoCabecera + '_' +
    AConfig.PrefijoLinea;
  Result.FieldLinea := 'LINEA_' + AConfig.PrefijoLinea;
  Result.FieldArt := 'CODIGO_ART_' + AConfig.PrefijoLinea;
  Result.FieldSku := 'CODIGO_UNIDAD_' + AConfig.PrefijoLinea;
  Result.FieldCantidad := 'CANTIDAD_' + AConfig.PrefijoLinea;
  Result.FieldPrecioBase :=
    'PRECIO_COMPRA_SIVA_ARTICULO_' + AConfig.PrefijoLinea;
  Result.FieldTotalUds := 'TOTAL_UNIDADES_' + AConfig.PrefijoLinea;
  Result.FieldTotalLinea := 'TOTAL_' + AConfig.PrefijoLinea;
  if AConfig.TieneCantidadRecibida then
    Result.FieldCantidadRecibida :=
      'CANTIDAD_RECIBIDA_' + AConfig.PrefijoLinea;
  Result.FieldIdAcPivot := 'ID_AC_PIVOT_' + AConfig.PrefijoLinea;
  Result.FieldAlmacen := 'CODIGO_ALMACEN_' + AConfig.PrefijoLinea;
  Result.FieldAlmacenMaster := 'CODIGO_ALM_' + AConfig.PrefijoCabecera;
  Result.FieldColorTexto := AConfig.CampoColorTexto;
  iCantidadCampos := 3;
  if AConfig.TieneCantidadRecibida then
    iCantidadCampos := 4;
  SetLength(Result.CamposOcultosEnPivote, iCantidadCampos);
  Result.CamposOcultosEnPivote[0] :=
    'CODIGO_UNIDAD_' + AConfig.PrefijoLinea;
  Result.CamposOcultosEnPivote[1] :=
    'CANTIDAD_' + AConfig.PrefijoLinea;
  if AConfig.TieneCantidadRecibida then
  begin
    Result.CamposOcultosEnPivote[2] :=
      'CANTIDAD_RECIBIDA_' + AConfig.PrefijoLinea;
    Result.CamposOcultosEnPivote[3] :=
      'TOTAL_' + AConfig.PrefijoLinea;
  end
  else
    Result.CamposOcultosEnPivote[2] :=
      'TOTAL_' + AConfig.PrefijoLinea;
end;

procedure ConfigurarEventosTallasDocumento(
  const AColumnas: array of TcxGridDBColumn;
  AOnEditValueChanged: TNotifyEvent;
  AOnValidate: TcxEditValidateEvent);
var
  iIndice: Integer;
  oPropiedades: TcxCurrencyEditProperties;
begin
  for iIndice := Low(AColumnas) to High(AColumnas) do
  begin
    if Assigned(AColumnas[iIndice]) and
       (AColumnas[iIndice].Properties is
        TcxCurrencyEditProperties) then
    begin
      oPropiedades :=
        TcxCurrencyEditProperties(AColumnas[iIndice].Properties);
      oPropiedades.OnEditValueChanged := AOnEditValueChanged;
      oPropiedades.OnValidate := AOnValidate;
    end;
  end;
end;

end.
