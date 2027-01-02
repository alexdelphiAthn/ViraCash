{******************************************************************************}
{                                                                              }
{  Modulo:       inLibLectorDocumento                                          }
{    Tipo:       Libreria (controladora VCL)                                   }
{ Version:       1.0.0                                                         }
{   Fecha:       09/09/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripcion:                                                                }
{    Lector de codigo de barras a nivel de formulario para las pantallas con  }
{    rejilla de lineas (pedidos, albaranes, facturas, documentos de trabajo,  }
{    traspasos). Reune lo que caja hacia a mano:                              }
{      - engancha TLectorScanner a OnKeyDown / OnKeyPress / OnShortCut del    }
{        formulario (KeyPreview) respetando los manejadores previos;          }
{      - al leer un codigo prepara el alta (cabecera persistida, lineas       }
{        abiertas, modo de entrada construido), lo resuelve sobre una linea   }
{        en blanco con el modo de entrada del grid y deja OTRA linea en       }
{        blanco con el editor abierto, lista para la siguiente lectura;       }
{      - avisa si el codigo no existe y, si el articulo pide color/talla,     }
{        deja el editor en esa misma linea sin saltar.                        }
{    El formulario solo aporta cierres con lo que sabe de si mismo            }
{    (TContextoLectorDocumento); la deteccion sigue en TLectorScanner y la    }
{    escritura de la linea en el modo de entrada (IModoEntradaGrid).          }
{    En las pantallas embebidas en pestanas del principal, OnKeyPress y       }
{    OnShortCut no llegan al formulario hijo por si solos: inMtoPrincipal     }
{    se los reenvia (PrevisualizarTeclaEmbebida e IsShortCut de la pestana).  }
{******************************************************************************}
unit inLibLectorDocumento;

interface

uses
  System.SysUtils, System.Classes, Winapi.Messages, Vcl.Controls, Vcl.Forms,
  Winapi.Windows, Vcl.AppEvnts, Data.DB, cxPC, cxGrid,
  cxGridDBTableView,
  inLibArticulosValidadorIntf, inLibColumnasSkuIntf, inLibLectorScanner,
  inLibLogIntf, inLibTrazabilidad, inLibAsignacionLoteLectura;

type
  TConsultaLectorDocumento = reference to function: Boolean;
  TAccionLectorDocumento = reference to procedure;
  TLineasLectorDocumento = reference to function: TDataSet;
  TValidadorLectorDocumento = reference to function: IArticulosValidador;
  TModoLectorDocumento = reference to function: IModoEntradaGrid;
  TResolverLectorDocumento = reference to function(
    const ACodigo: string): Boolean;
  TAvisoLectorDocumento = reference to procedure(const AMensaje: string);
  TEscribirLoteLectorDocumento = reference to procedure(
    const AAsignacion: TAsignacionLote);

  // F-LOTEC-012: lote o serie de la linea leida. Sin configurar
  // (o con AsignarLote sin valor) el lector se comporta como siempre.
  TTrazabilidadLectorDocumento = record
    // Decide el lote (CrearAsignarLoteLectura). False: no se da de alta
    // la linea (modal cancelado o lectura rechazada, ya avisado).
    AsignarLote: TAsignarLoteLectura;
    // Escribe lote, caducidad y cantidad en la linea actual
    // (EscribirLoteEnLinea con los campos del documento).
    EscribirLote: TEscribirLoteLectorDocumento;
  end;

  // Lo que el formulario sabe de si mismo y el lector necesita. Todo son
  // cierres para que el formulario no entregue sus componentes ni su modulo
  // de datos, que pueden recrearse mientras el lector vive.
  TContextoLectorDocumento = record
    // Formulario con KeyPreview cuyos eventos de teclado se encadenan.
    Formulario: TForm;
    // Rejilla de líneas con entrada de código e Intro sin delimitadores.
    Rejilla: TWinControl;
    // Se admite leer ahora (ficha visible, documento editable...).
    PuedeLeer: TConsultaLectorDocumento;
    // Deja el alta lista: cabecera persistida, lineas abiertas, modo de
    // entrada construido y foco en la rejilla. Opcional.
    PrepararAlta: TAccionLectorDocumento;
    // Dataset de lineas.
    Lineas: TLineasLectorDocumento;
    // Campos que, con valor, marcan que la linea actual ya lleva articulo.
    CamposArticulo: TArray<string>;
    // Validador con el que se comprueba el codigo antes de tocar la linea.
    Validador: TValidadorLectorDocumento;
    // Escribe el codigo en la linea actual (modo de entrada del grid).
    Resolver: TResolverLectorDocumento;
    // Como Resolver pero sin acumular en otra linea del mismo SKU: cada
    // lote o serie va en su linea. Opcional (sin el, Resolver).
    ResolverLinea: TResolverLectorDocumento;
    // En tallas la línea real se crea al resolver la lectura.
    ModoEntrada: TModoLectorDocumento;
    // Hay documentos que graban al calcular el precio del artículo.
    LoteAntesDeResolver: Boolean;
    // Deja el editor abierto en la linea en blanco.
    MostrarEditor: TAccionLectorDocumento;
    // Si la pantalla mantiene una fila de espera propia, puede situar
    // el lector en ella al confirmar una cantidad con Intro.
    TrasCantidad: TAccionLectorDocumento;
    // Sustituye a AsegurarLineaNuevaDocumento cuando el documento tiene su
    // propia forma de dejar una linea en blanco (traspasos). Opcional.
    PrepararLinea: TAccionLectorDocumento;
    // Sustituye al aviso estandar (pruebas). Opcional.
    MostrarAviso: TAvisoLectorDocumento;
    RegistroLog: IRegistroLog;
    procedure ConfigurarEntradaGrid(const AModo: TModoLectorDocumento);
    procedure Validar;
  end;

  TLectorDocumento = class(TObject)
  private
    FContexto: TContextoLectorDocumento;
    FLector: TLectorScanner;
    FEventos: TApplicationEvents;
    FOnKeyDownPrevio: TKeyEvent;
    FOnKeyPressPrevio: TKeyPressEvent;
    FOnShortCutPrevio: TShortCutEvent;
    FProcesando: Boolean;
    FReaperturaPendiente: Boolean;
    FLecturaRechazada: Boolean;
    FAsignandoSinLote: Boolean;
    FLecturaEspecial: TFunc<string, Boolean>;
    FTrazabilidad: TTrazabilidadLectorDocumento;
    FCodigoFila: string;
    FColumnaFila: string;
    FIndiceFila: Integer;
    // Estado de la edición antes de la primera tecla del código.
    FEdicionPrevia: Boolean;
    FTextoPrevio: string;
    procedure MensajeRejilla(var Msg: TMsg; var Handled: Boolean);
    procedure FiltrarSinDocumento(const Msg: TMsg; var Tratado: Boolean);
    procedure CapturarCodigoFila(const Msg: TMsg; var Handled: Boolean);
    procedure RecordarEdicion(AVista: TcxGridDBTableView);
    function LeerCodigoEnCelda(AVista: TcxGridDBTableView;
      AEnCantidad, AEnLinea: Boolean): Boolean;
    procedure RegistrarCaracter(AVista: TcxGridDBTableView;
      const AMensaje: TMsg; AProtegerCelda: Boolean);
    procedure AntesDelClic(var Msg: TMsg; var Handled: Boolean);
    procedure EngancharEventos;
    procedure SoltarEventos;
    procedure FormularioKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure FormularioKeyPress(Sender: TObject; var Key: Char);
    procedure FormularioShortCut(var Msg: TWMKey; var Handled: Boolean);
    function SuprimirFilaDeEspera: Boolean;
    function LeerCodigoDeCelda(const AEntrada: string = ''): Boolean;
    function EsControlRejilla(AControl: TControl): Boolean;
    procedure CodigoLeido(Sender: TObject; const ACodigo: string);
    procedure Avisar(const AMensaje: string);
    procedure RegistrarAviso(const ATexto: string);
    procedure PrepararLinea;
    procedure PrepararPrimeraLineaLectura;
    procedure ReanudarLectura;
    procedure DescartarLecturaSinStock;
    procedure ResolverSinLote(const ACodigo: string; ACompleto: Boolean);
    procedure EnfocarDatoPendiente(const ACampo: string);
    procedure ProcesarCodigo(const ACodigo: string;
      const AResolucion: TArtResolucionEntrada);
    procedure DarDeAltaLinea(const ACodigo: string;
      const AResolucion: TArtResolucionEntrada);
    procedure DarDeAltaLineasConLote(const ACodigo: string;
      const AResolucion: TArtResolucionEntrada);
    function ResolverLinea(const ACodigo: string;
      const AAsignacion: TAsignacionLote): Boolean;
  public
    constructor Create(const AContexto: TContextoLectorDocumento);
    destructor Destroy; override;
    // Da de alta la linea del codigo leido. Publico para las pruebas y para
    // otras vias de lectura del formulario.
    // Las tramas delimitadas pueden llegar desde cualquier control.
    // La entrada sin prefijo se resuelve al recibir Intro.
    procedure ProcesarLectura(const ACodigo: string);
    procedure PrepararLecturaTrasLote;
    property Procesando: Boolean read FProcesando;
    property AsignandoSinLote: Boolean read FAsignandoSinLote;
    property LecturaEspecial: TFunc<string, Boolean>
      read FLecturaEspecial write FLecturaEspecial;
    // F-LOTEC-012: activa la asignacion de lote al leer.
    procedure ConfigurarTrazabilidad(
      const ATrazabilidad: TTrazabilidadLectorDocumento);
    // F-LOTEC-013: una linea por asignacion (lote o serie ya decididos),
    // sin acumular, y otra en blanco al final. Requiere la trazabilidad
    // configurada (EscribirLote).
    procedure DarDeAltaConAsignaciones(const ACodigo: string;
      const AAsignaciones: TArray<TAsignacionLote>);
  end;

// True si algun campo de articulo de la linea actual lleva valor.
function LineaDocumentoConArticulo(ALineas: TDataSet;
  const ACamposArticulo: array of string): Boolean;

// Deja la linea actual lista para escribir el siguiente articulo: postea la
// linea en curso si ya lleva articulo y anade una en blanco (sin postearla,
// como el boton "Anadir linea") o reutiliza la que ya este en blanco.
procedure AsegurarLineaNuevaDocumento(ALineas: TDataSet;
  const ACamposArticulo: array of string);

// FZ-ISSUE-3097. Aviso al resolver el artículo de una línea de compra.
procedure AvisarArticuloCompra(const AMensaje: string);

// Codigo que se escribe en la linea: el leido, salvo un GS1 (la cadena
// entera no es un codigo de linea), que se sustituye por su SKU.
function CodigoLineaLectura(const ACodigo: string;
  const AResolucion: TArtResolucionEntrada): string;

// Escribe en la linea actual el lote, la caducidad (vacia si no hay) y la
// cantidad de la asignacion. Un nombre de campo vacio no se escribe.
procedure EscribirLoteEnLinea(ALineas: TDataSet;
  const ACampoLote, ACampoCaducidad, ACampoCantidad: string;
  const AAsignacion: TAsignacionLote);

// True si hay cabecera sobre la que dar de alta lineas: dataset abierto con
// registro o en insercion.
function CabeceraDocumentoDisponible(ACabecera: TDataSet): Boolean;

// Lector para los documentos con pestana de lineas y modo de entrada del
// contrato IModoEntradaGrid: al leer, activa la pestana y enfoca la rejilla
// (cuyo OnEnter ya persiste la cabecera, abre las lineas y construye el
// modo), y resuelve con el modo que devuelva AModo en ese momento.
function CrearLectorDocumentoGrid(
  AFormulario: TForm; APaginas: TcxPageControl; APestana: TcxTabSheet;
  ARejilla: TcxGrid;
  const APuedeLeer: TConsultaLectorDocumento;
  const ALineas: TLineasLectorDocumento;
  const ACamposArticulo: array of string;
  const AValidador: TValidadorLectorDocumento;
  const AModo: TModoLectorDocumento;
  const ARegistroLog: IRegistroLog): TLectorDocumento;

implementation

uses
  cxGridCustomTableView, cxEdit, cxTextEdit, cxDropDownEdit,
  cxDBLookupComboBox, inLibGs1,
  Vcl.Dialogs, inLibGridPivoteVenta, inLibMensajesVcl, inLibMsgArticulos,
  inLibMsgPresupuestos, inLibGridPivoteVentaVista, inLibMsgComun,
  inLibColumnasDocumento, inLibErroresBBDD, inLibEnterComoTabDesplegables;

procedure AvisarArticuloCompra(const AMensaje: string);
begin
  AvisarConLector_fza(AMensaje, SReleerTrasPrecioPresupuesto, mtWarning);
end;

{ Funciones de dataset }

function LineaDocumentoConArticulo(ALineas: TDataSet;
  const ACamposArticulo: array of string): Boolean;
var
  sCampo: string;
  Campo: TField;
begin
  Result := False;
  if Assigned(ALineas) and ALineas.Active then
  begin
    for sCampo in ACamposArticulo do
    begin
      Campo := ALineas.FindField(sCampo);
      if Assigned(Campo) and (Trim(Campo.AsString) <> '') then
        Result := True;
    end;
  end;
end;

procedure AsegurarLineaNuevaDocumento(ALineas: TDataSet;
  const ACamposArticulo: array of string);
begin
  if not Assigned(ALineas) then
    raise EArgumentNilException.Create('ALineas');
  if (ALineas.State in [dsEdit, dsInsert]) and
     LineaDocumentoConArticulo(ALineas, ACamposArticulo) then
    ALineas.Post;
  if ALineas.State = dsBrowse then
  begin
    if ALineas.IsEmpty or
       LineaDocumentoConArticulo(ALineas, ACamposArticulo) then
      ALineas.Append
    else
      ALineas.Edit;
  end;
end;

function CodigoLineaLectura(const ACodigo: string;
  const AResolucion: TArtResolucionEntrada): string;
begin
  if AResolucion.EsGs1 and (Trim(AResolucion.CodigoSku) <> '') then
    Result := AResolucion.CodigoSku
  else
    Result := ACodigo;
end;

procedure EscribirLoteEnLinea(ALineas: TDataSet;
  const ACampoLote, ACampoCaducidad, ACampoCantidad: string;
  const AAsignacion: TAsignacionLote);
begin
  if not Assigned(ALineas) then
    raise EArgumentNilException.Create('ALineas');
  if not (ALineas.State in dsEditModes) then
    ALineas.Edit;
  if ACampoLote <> '' then
    ALineas.FieldByName(ACampoLote).AsString := AAsignacion.Lote;
  if ACampoCaducidad <> '' then
  begin
    if AAsignacion.FechaCaducidad = SIN_FECHA then
      ALineas.FieldByName(ACampoCaducidad).Clear
    else
      ALineas.FieldByName(ACampoCaducidad).AsDateTime :=
        AAsignacion.FechaCaducidad;
  end;
  if (ACampoCantidad <> '') and (AAsignacion.Cantidad <> 0) then
    ALineas.FieldByName(ACampoCantidad).AsFloat := AAsignacion.Cantidad;
end;

function CabeceraDocumentoDisponible(ACabecera: TDataSet): Boolean;
begin
  Result := Assigned(ACabecera) and ACabecera.Active and
    ((not ACabecera.IsEmpty) or (ACabecera.State in dsEditModes));
end;

function CrearLectorDocumentoGrid(
  AFormulario: TForm; APaginas: TcxPageControl; APestana: TcxTabSheet;
  ARejilla: TcxGrid;
  const APuedeLeer: TConsultaLectorDocumento;
  const ALineas: TLineasLectorDocumento;
  const ACamposArticulo: array of string;
  const AValidador: TValidadorLectorDocumento;
  const AModo: TModoLectorDocumento;
  const ARegistroLog: IRegistroLog): TLectorDocumento;
var
  Contexto: TContextoLectorDocumento;
  i: Integer;
begin
  if not Assigned(AModo) then
    raise EArgumentNilException.Create('AModo');
  Contexto := Default(TContextoLectorDocumento);
  Contexto.Formulario := AFormulario;
  Contexto.Rejilla := ARejilla;
  Contexto.PuedeLeer := APuedeLeer;
  Contexto.PrepararAlta :=
    procedure
    begin
      // El OnEnter de la rejilla ya persiste la cabecera, abre las lineas,
      // construye el modo de entrada y apaga el EnterAsTab del formulario.
      if Assigned(APaginas) and Assigned(APestana) then
        APaginas.ActivePage := APestana;
      if Assigned(ARejilla) and ARejilla.CanFocus then
        ARejilla.SetFocus;
    end;
  Contexto.Lineas := ALineas;
  SetLength(Contexto.CamposArticulo, Length(ACamposArticulo));
  for i := 0 to High(ACamposArticulo) do
    Contexto.CamposArticulo[i] := ACamposArticulo[i];
  Contexto.ConfigurarEntradaGrid(AModo);
  Contexto.Validador := AValidador;
  Contexto.Resolver :=
    function(const ACodigo: string): Boolean
    var
      Modo: IModoEntradaGrid;
      Lectura: ILecturaModoEntrada;
    begin
      Modo := AModo();
      // FZ-ISSUE-232: la lectura acumula en la linea del mismo SKU.
      if Supports(Modo, ILecturaModoEntrada, Lectura) then
        Result := Lectura.ResolverLectura(ACodigo)
      else
        Result := Assigned(Modo) and Modo.ResolverEntrada(ACodigo);
    end;
  Contexto.RegistroLog := ARegistroLog;
  Result := TLectorDocumento.Create(Contexto);
end;

{ TContextoLectorDocumento }

procedure TContextoLectorDocumento.ConfigurarEntradaGrid(
  const AModo: TModoLectorDocumento);
var
  Campos: TArray<string>;
  ObtenerLineas: TLineasLectorDocumento;
begin
  ModoEntrada := AModo;
  // En tallas horizontales la fila de alta es visual. El pivote
  // crea o acumula la línea real al resolver el código.
  Campos := CamposArticulo;
  ObtenerLineas := Lineas;
  PrepararLinea :=
    procedure
    begin
      if not Supports(AModo(), IPivoteVentaAnadirLinea) then
        AsegurarLineaNuevaDocumento(ObtenerLineas(), Campos);
    end;
  MostrarEditor :=
    procedure
    var
      Modo: IModoEntradaGrid;
      Pivote: IPivoteVentaAnadirLinea;
    begin
      Modo := AModo();
      if Supports(Modo, IPivoteVentaAnadirLinea, Pivote) then
        Pivote.AnadirLineaNueva
      else if Assigned(Modo) then
        Modo.MostrarEditor;
    end;
end;

procedure TContextoLectorDocumento.Validar;
begin
  if not Assigned(Formulario) then
    raise EArgumentNilException.Create('Formulario');
  if not Assigned(PuedeLeer) then
    raise EArgumentNilException.Create('PuedeLeer');
  if not Assigned(Lineas) then
    raise EArgumentNilException.Create('Lineas');
  if not Assigned(Validador) then
    raise EArgumentNilException.Create('Validador');
  if not Assigned(Resolver) then
    raise EArgumentNilException.Create('Resolver');
  if not Assigned(MostrarEditor) then
    raise EArgumentNilException.Create('MostrarEditor');
  if (not Assigned(PrepararLinea)) and (Length(CamposArticulo) = 0) then
    raise EArgumentException.Create('CamposArticulo');
end;

{ TLectorDocumento }

constructor TLectorDocumento.Create(
  const AContexto: TContextoLectorDocumento);
begin
  inherited Create;
  AContexto.Validar;
  FContexto := AContexto;
  FLector := TLectorScanner.Create(FContexto.Formulario);
  FLector.OnCodigoLeido := CodigoLeido;
  FEventos := TApplicationEvents.Create(nil);
  FEventos.OnMessage := MensajeRejilla;
  EngancharEventos;
end;

destructor TLectorDocumento.Destroy;
begin
  FreeAndNil(FEventos);
  SoltarEventos;
  FreeAndNil(FLector);
  inherited Destroy;
end;

function ClicEnOtraLinea(AVista: TcxGridDBTableView;
  const AMensaje: TMsg): Boolean;
var
  Impacto: TObject;
  Celda: TcxGridRecordCellHitTest;
begin
  Impacto := AVista.GetHitTest(SmallInt(LoWord(AMensaje.lParam)),
    SmallInt(HiWord(AMensaje.lParam)));
  Result := Impacto is TcxGridRecordCellHitTest;
  if Result then
  begin
    Celda := TcxGridRecordCellHitTest(Impacto);
    Result := Assigned(Celda.GridRecord) and Celda.GridRecord.IsData and
      not Celda.GridRecord.Focused;
  end;
end;

function EnColumnaArticulo(AVista: TcxGridDBTableView;
  const ACampos: TArray<string>): Boolean;
var
  Columna: TcxGridDBColumn;
  Campo: string;
begin
  Result := False;
  if AVista.Controller.FocusedColumn is TcxGridDBColumn then
  begin
    Columna := TcxGridDBColumn(AVista.Controller.FocusedColumn);
    for Campo in ACampos do
      Result := Result or SameText(Campo, Columna.DataBinding.FieldName);
  end;
end;

// FZ-ISSUE-3118. Al cerrar los datos puede quedar enfocado un total o
// la lista. Proteger solo el formulario afectado y hasta que vuelva a abrir.
procedure TLectorDocumento.FiltrarSinDocumento(const Msg: TMsg;
  var Tratado: Boolean);
var
  Lineas: TDataSet;
  Ventana: TForm;
begin
  Ventana := FContexto.Formulario;
  if not Tratado and Ventana.HandleAllocated and
     not (csDestroying in Ventana.ComponentState) and
     ((Msg.hwnd = Ventana.Handle) or IsChild(Ventana.Handle, Msg.hwnd)) then
  begin
    Lineas := FContexto.Lineas();
    FReaperturaPendiente := not Assigned(Lineas) or not Lineas.Active;
    if not FReaperturaPendiente then
      FLecturaRechazada := False
    else if FLecturaRechazada and
      (((Msg.message = WM_KEYDOWN) and (Msg.wParam in [VK_RETURN, VK_TAB])) or
       ((Msg.message = WM_CHAR) and (Msg.wParam in [9, 10, 13]))) then
    begin
      Tratado := True;
      FLecturaRechazada := False;
      Avisar(SAvisoReabrirDocumento);
    end
    else if (Msg.message = WM_CHAR) and (Msg.wParam >= 32) then
    begin
      Tratado := True;
      FLecturaRechazada := True;
    end
    else if (Msg.message = WM_KEYDOWN) and (Msg.wParam = VK_ESCAPE) then
      FLecturaRechazada := False;
  end;
end;

procedure TLectorDocumento.MensajeRejilla(var Msg: TMsg; var Handled: Boolean);
var
  Teclado, Clic, HayRejilla: Boolean;
begin
  Teclado := (Msg.message = WM_CHAR) or (Msg.message = WM_KEYDOWN);
  Clic := (Msg.message = WM_LBUTTONDOWN) or (Msg.message = WM_RBUTTONDOWN);
  if Teclado or Clic then
  begin
    HayRejilla := (FContexto.Rejilla is TcxGrid) and
      (Length(FContexto.CamposArticulo) > 0);
    // El filtro de trama tiene prioridad sobre el Intro de la celda.
    // Una sola vía recibe la etiqueta aunque el control tenga KeyPreview.
    FLector.MensajeLector(Msg, Handled);
    if not Handled and Teclado and FReaperturaPendiente then
      FiltrarSinDocumento(Msg, Handled);
    if Handled or Clic or not HayRejilla then
      FCodigoFila := ''
    else if Teclado then
      CapturarCodigoFila(Msg, Handled);
    if Clic and HayRejilla and
       FContexto.CamposArticulo[0].StartsWith('CODIGO_ART_') then
      AntesDelClic(Msg, Handled);
  end;
end;

function EnCantidadDocumento(AVista: TcxGridDBTableView): Boolean;
var
  Campo: string;
begin
  Result := False;
  if AVista.Controller.FocusedColumn is TcxGridDBColumn then
  begin
    Campo := TcxGridDBColumn(AVista.Controller.FocusedColumn).
      DataBinding.FieldName;
    Result := SameText(Campo, 'CANTIDAD') or
      SameText(Campo, 'CANTIDAD_FISICA_INVLIN') or
      (Campo.StartsWith('CANTIDAD_', True) and
       (Campo.LastIndexOf('_') = Length('CANTIDAD')));
  end;
end;

// FZ-ISSUE-3068. El pedido de venta tiene además «A albaranar». Solo se
// mira para reconocer la lectura: su Intro sigue pasando de columna.
function EnCantidadLectura(AVista: TcxGridDBTableView): Boolean;
begin
  Result := EnCantidadDocumento(AVista) or
    ((AVista.Controller.FocusedColumn is TcxGridDBColumn) and
     SameText(TcxGridDBColumn(AVista.Controller.FocusedColumn).
       DataBinding.FieldName, 'CANTIDAD_A_ALBARANAR_PEDLIN'));
end;

// FZ-ISSUE-3088. Capturar la etiqueta original antes de que el editor
// recorte el almacén o descarte el texto en una columna de solo lectura.
function CampoDeLectura(AVista: TcxGridDBTableView): string;
begin
  Result := '';
  if AVista.Controller.FocusedColumn is TcxGridDBColumn then
    Result := TcxGridDBColumn(AVista.Controller.FocusedColumn).
      DataBinding.FieldName;
end;

function EsDescripcionOAlmacen(const ACampo: string): Boolean;
begin
  Result := SameText(ACampo, 'DESCRIPCION') or
    ACampo.StartsWith('DESCRIPCION_ARTICULO_', True) or
    SameText(ACampo, 'CODIGO_ALM_DTL') or
    ACampo.StartsWith('CODIGO_ALMACEN_', True);
end;

// FZ-ISSUE-3094. Tras editar precio o descuento, Intro puede dejar el
// foco en una tarifa, el IVA o un total, según el documento y el orden
// de las columnas. Capturar la etiqueta antes de validar ese editor.
function EsImporteOTarifa(const ACampo: string): Boolean;
begin
  Result := ACampo.StartsWith('PRECIO_', True) or
    ACampo.StartsWith('PORCENTAJE_DTO_', True) or
    ACampo.StartsWith('PORCENTAJE_IVA_', True) or
    ACampo.StartsWith('TIPO_IVA_ARTICULO_', True) or
    ACampo.StartsWith('CODIGO_TAR_', True) or
    ACampo.StartsWith('ESIMP_INCL_TARIFA_', True) or
    ACampo.StartsWith('TOTAL_', True);
end;

// FZ-ISSUE-3101. Traspasos usa los mismos campos sin sufijo.
function EsCampoLote(const ACampo: string): Boolean;
begin
  Result := SameText(ACampo, 'LOTE') or ACampo.StartsWith('LOTE_', True);
end;

function EsCeldaTrazabilidad(const ACampo: string): Boolean;
begin
  Result := EsCampoLote(ACampo) or SameText(ACampo, 'FECHA_CADUCIDAD') or
    ACampo.StartsWith('FECHA_CADUCIDAD_', True);
end;

type
  TListaLector = class(TcxCustomDropDownEdit);

// FZ-ISSUE-3103 y 3125. Los atributos y las listas de búsqueda
// (Vendedor, Tipo de IVA) pueden recibir las teclas en su propia ventana.
function ListaDeCelda(AVista: TcxGridDBTableView): TcxCustomDropDownEdit;
var
  Edicion: TcxGridEditingController;
begin
  Result := nil;
  Edicion := AVista.Controller.EditingController;
  if Edicion.IsEditing and (Edicion.Edit is TcxCustomDropDownEdit) and
     (CampoDeLectura(AVista).StartsWith('ATTR', True) or
      (Edicion.Edit is TcxLookupComboBox)) and
     TcxCustomDropDownEdit(Edicion.Edit).DroppedDown then
    Result := TcxCustomDropDownEdit(Edicion.Edit);
end;

function MensajeListaDeCelda(ARejilla: TcxGrid; AVentana: HWND): Boolean;
var
  Lista: TcxCustomDropDownEdit;
  Ventana: TWinControl;
begin
  Result := False;
  if ARejilla.FocusedView is TcxGridDBTableView then
  begin
    Lista := ListaDeCelda(TcxGridDBTableView(ARejilla.FocusedView));
    if Assigned(Lista) then
    begin
      Ventana := TListaLector(Lista).PopupWindow;
      Result := Assigned(Ventana) and Ventana.HandleAllocated and
        ((AVentana = Ventana.Handle) or IsChild(Ventana.Handle, AVentana));
    end;
  end;
end;

procedure TLectorDocumento.RecordarEdicion(AVista: TcxGridDBTableView);
var
  Edicion: TcxGridEditingController;
begin
  Edicion := AVista.Controller.EditingController;
  FEdicionPrevia := Edicion.IsEditing and
    (Edicion.Edit is TcxCustomTextEdit) and Edicion.Edit.ModifiedAfterEnter;
  FTextoPrevio := '';
  if FEdicionPrevia then
    FTextoPrevio := TcxCustomTextEdit(Edicion.Edit).Text;
end;

const
  LARGO_CODIGO_BARRAS = 8;
  MINIMO_ENTRADA_CELDA = 4;

function NumeroEtiqueta(const ACodigo: string): Boolean;
var
  C: Char;
begin
  Result := Length(ACodigo) >= LARGO_CODIGO_BARRAS;
  if Result then
    for C in ACodigo do
      Result := Result and CharInSet(C, ['0'..'9']);
end;

procedure TLectorDocumento.RegistrarCaracter(AVista: TcxGridDBTableView;
  const AMensaje: TMsg; AProtegerCelda: Boolean);
var
  Caracter: Char;
begin
  Caracter := Char(AMensaje.wParam);
  if (Caracter < #32) or (Length(FCodigoFila) >= 256) then
    FCodigoFila := '';
  if Caracter >= #32 then
  begin
    if AProtegerCelda and (FCodigoFila = '') then
      RecordarEdicion(AVista);
    FCodigoFila := FCodigoFila + Caracter;
  end;
end;

// El código sin delimitadores se resuelve entero al llegar Intro.
// Ni una pausa entre cifras ni el tiempo hasta Intro cambian el resultado.
function TLectorDocumento.LeerCodigoEnCelda(AVista: TcxGridDBTableView;
  AEnCantidad, AEnLinea: Boolean): Boolean;
var
  Edicion: TcxGridEditingController;
  Resolucion: TArtResolucionEntrada;
  Codigo: string;
  ConservarTexto, EnLote: Boolean;
  Lista: TcxCustomDropDownEdit;

  // Los números largos sin registrar deben generar aviso en el
  // recuento. En Lote y en referencias del proveedor pueden ser el
  // propio dato que se está introduciendo a mano.
  function AvisarSiDesconocido: Boolean;
  begin
    Result := not EnLote and
      (EsDescripcionOAlmacen(FColumnaFila) or
       EsImporteOTarifa(FColumnaFila) or
       EsCeldaTrazabilidad(FColumnaFila) or
       FColumnaFila.EndsWith('_INVLIN', True) or
       FColumnaFila.StartsWith('ATTR', True) or
       FColumnaFila.StartsWith('CODIGO_VENDEDOR_', True) or
       ((AVista.Controller.FocusedColumn is TcxGridDBColumn) and
        not TcxGridDBColumn(AVista.Controller.FocusedColumn).Options.Editing));
  end;

  // FZ-ISSUE-3124. En Artículo de la vista de tallas, evitar que
  // el editor valide el código o retenga su inicio tras una pausa.
  function DesconocidoEnTallas(const ACodigo: string): Boolean;
  begin
    Result := not Resolucion.Encontrado and (Length(ACodigo) > 10) and
      NumeroEtiqueta(ACodigo) and
      EnColumnaArticulo(AVista, FContexto.CamposArticulo);
  end;

  function EsEtiqueta(const AEntrada: TArtResolucionEntrada): Boolean;
  begin
    Result := AEntrada.Encontrado and (AEntrada.EsGs1 or
      (AEntrada.Tipo in [atcCodigoBarras, atcSerie, atcLote]));
    // Una etiqueta por unidad puede venir clasificada como lote sin
    // llevar lote. Solo dejar en este editor el lote o serie literal.
    if Result and EnLote and not AEntrada.EsGs1 then
      Result := not SameText(AEntrada.EntradaOriginal, AEntrada.Lote) and
        not SameText(AEntrada.EntradaOriginal, AEntrada.Serie);
  end;

  // Cantidad escrita sin confirmar seguida de un GTIN. Se conserva
  // el prefijo manual solo si el sufijo identifica una etiqueta real.
  function SepararCantidad: Boolean;
  const
    Largos: array[0..3] of Integer = (14, 13, 12, 8);
  var
    Largo: Integer;
    Prefijo, Etiqueta: string;
    Entrada: TArtResolucionEntrada;
    Cantidad: Double;
  begin
    Result := False;
    for Largo in Largos do
      if not Result and (Length(Codigo) > Largo) then
      begin
        Etiqueta := Codigo.Substring(Length(Codigo) - Largo);
        Prefijo := Copy(Codigo, 1, Length(Codigo) - Largo);
        if EsGtinValido(Etiqueta) and TryStrToFloat(Prefijo, Cantidad) then
        begin
          Entrada := FContexto.Validador().Resolver(Etiqueta);
          if EsEtiqueta(Entrada) then
          begin
            Codigo := Etiqueta;
            Resolucion := Entrada;
            FTextoPrevio := Prefijo;
            ConservarTexto := True;
            Result := True;
          end;
        end;
      end;
  end;

begin
  Result := False;
  EnLote := EsCampoLote(FColumnaFila);
  Codigo := FCodigoFila;
  ConservarTexto := FEdicionPrevia;
  if Length(Codigo) >= MINIMO_ENTRADA_CELDA then
  begin
    Resolucion := FContexto.Validador().Resolver(Codigo);
    Result := EsEtiqueta(Resolucion) or DesconocidoEnTallas(Codigo) or
      ((AEnCantidad or AEnLinea) and NumeroEtiqueta(Codigo)) or
      ((Length(Codigo) > 10) and NumeroEtiqueta(Codigo) and
       AvisarSiDesconocido);
    if AEnCantidad and not Resolucion.Encontrado and
       not EsGtinValido(Codigo) and SepararCantidad then
      Result := True;
  end;
  if Result then
  begin
    Edicion := AVista.Controller.EditingController;
    Lista := ListaDeCelda(AVista);
    if Assigned(Lista) then
      TListaLector(Lista).CloseUp(crCancel);
    if Edicion.IsEditing then
    begin
      if ConservarTexto and (Edicion.Edit is TcxCustomTextEdit) then
      begin
        TcxCustomTextEdit(Edicion.Edit).Text := FTextoPrevio;
        Edicion.Edit.ModifiedAfterEnter := True;
        Edicion.HideEdit(True);
      end
      else
        Edicion.HideEdit(False);
    end;
    if not Edicion.IsEditing then
      ProcesarCodigo(Codigo, Resolucion);
  end;
end;

// Capturar la ráfaga antes de que Intro valide la celda. En una línea
// resuelta el editor puede ser de solo lectura y perder el código. En
// una nueva hay que separar el código desconocido de la lectura siguiente.
procedure TLectorDocumento.CapturarCodigoFila(const Msg: TMsg;
  var Handled: Boolean);
var
  Vista: TcxGridDBTableView;
  Lineas: TDataSet;
  Codigo: string;
  Campo: string;
  EnCantidad, EnLinea, ProtegerCelda, EntradaTallas, SinFila: Boolean;
begin
  if Handled or FProcesando or FLector.LeyendoTrama or
     (csDestroying in FContexto.Formulario.ComponentState) or
     not FContexto.Rejilla.HandleAllocated or
     (not IsChild(FContexto.Rejilla.Handle, Msg.hwnd) and
      not MensajeListaDeCelda(TcxGrid(FContexto.Rejilla), Msg.hwnd)) or
     not (TcxGrid(FContexto.Rejilla).FocusedView is TcxGridDBTableView) then
    FCodigoFila := ''
  else
  begin
    Vista := TcxGridDBTableView(TcxGrid(FContexto.Rejilla).FocusedView);
    Lineas := Vista.DataController.DataSet;
    Campo := CampoDeLectura(Vista);
    if (Campo <> FColumnaFila) or
       (FIndiceFila <> Vista.Controller.FocusedRowIndex) then
      FCodigoFila := '';
    FColumnaFila := Campo;
    FIndiceFila := Vista.Controller.FocusedRowIndex;
    EnCantidad := EnCantidadLectura(Vista);
    // FZ-ISSUE-3098. Tras F1 la copia de tallas puede quedar en Línea
    // (solo lectura) o Artículo sin editor. Recoger el código desde la
    // primera tecla y resolverlo en el modo activo, sin cambiar de fila
    // al pulsar F1 ni interferir con la edición manual de las tallas.
    EnLinea := Campo.StartsWith('LINEA_', True);
    EntradaTallas := Assigned(Lineas) and Lineas.Active and
      (EnLinea or EnColumnaArticulo(Vista, FContexto.CamposArticulo)) and
      Assigned(Lineas.FindField(CAMPO_LINEA_VISTA_PIVOTE));
    // FZ-ISSUE-3103. Cualquier celda de las líneas puede recibir una
    // etiqueta, incluidas las calculadas y las casillas. Artículo y SKU
    // conservan su búsqueda parcial y la edición de un alta sin resolver.
    // FZ-ISSUE-3126. Sin registros no hay editor que reciba las
    // cifras. Resolver la etiqueta antes de que Intro abra un alta vacía.
    SinFila := Assigned(Lineas) and (Lineas.State = dsBrowse) and
      Lineas.IsEmpty and not Vista.Controller.EditingController.IsEditing;
    ProtegerCelda := SinFila or EntradaTallas or
      not EnColumnaArticulo(Vista, FContexto.CamposArticulo);
    if not Assigned(Lineas) or
       not (Lineas.State in [dsBrowse, dsEdit, dsInsert]) or
       (not EntradaTallas and (Lineas <> FContexto.Lineas())) or
       (EsDesplegableAbierto(Screen.ActiveControl) and
        not Assigned(ListaDeCelda(Vista))) then
      FCodigoFila := ''
    else if (Msg.message = WM_KEYDOWN) and (Msg.wParam = VK_RETURN) and
       (KeyDataToShiftState(Msg.lParam) = []) and
       ProtegerCelda and (FCodigoFila <> '') and Lineas.CanModify and
       FContexto.PuedeLeer() and
       LeerCodigoEnCelda(Vista, EnCantidad, EnLinea or SinFila) then
    begin
      Handled := True;
      FCodigoFila := '';
    end
    else if (Msg.message = WM_KEYDOWN) and (Msg.wParam = VK_RETURN) and
       (KeyDataToShiftState(Msg.lParam) = []) and
       EnCantidadDocumento(Vista) and Lineas.CanModify and
       Vista.Controller.EditingController.IsEditing and
       LineaDocumentoConArticulo(Lineas, FContexto.CamposArticulo) and
       FContexto.PuedeLeer() then
    begin
      // FZ-ISSUE-3055. Intro valida la cantidad y prepara el lector.
      // Tab conserva la navegación a precio. La siguiente lectura se
      // ocupa de grabar la fila y de añadir o acumular la nueva prenda.
      Handled := True;
      FCodigoFila := '';
      Vista.Controller.EditingController.HideEdit(True);
      if not Vista.Controller.EditingController.IsEditing then
      begin
        if Assigned(FContexto.TrasCantidad) then
          FContexto.TrasCantidad()
        else
          FContexto.MostrarEditor();
      end;
    end
    else if Msg.message = WM_CHAR then
      RegistrarCaracter(Vista, Msg, ProtegerCelda)
    else if Msg.wParam = VK_RETURN then
    begin
      Codigo := FCodigoFila;
      FCodigoFila := '';
      // Mantener la búsqueda manual de texto parcial en el alta.
      if not ProtegerCelda and (Length(Codigo) >= MINIMO_ENTRADA_CELDA) and
         (KeyDataToShiftState(Msg.lParam) = []) then
        Handled := LeerCodigoDeCelda(Codigo);
    end
    else if Word(Msg.wParam) in [VK_TAB, VK_ESCAPE, VK_BACK, VK_DELETE,
      VK_PRIOR..VK_DOWN, VK_F1..VK_F12] then
      FCodigoFila := '';
  end;
end;

// FZ-ISSUE-2925. Si el Post se aborta al cambiar de fila, el grid pierde
// la celda pulsada. Quitar el alta intacta antes de que procese el clic.
procedure TLectorDocumento.AntesDelClic(var Msg: TMsg; var Handled: Boolean);
var
  Vista: TcxGridDBTableView;
  Lineas: TDataSet;
  Sufijo: string;
begin
  if (Msg.message = WM_LBUTTONDOWN) and not Handled and
     not (csDestroying in FContexto.Formulario.ComponentState) and
     FContexto.Rejilla.HandleAllocated and
     IsChild(FContexto.Rejilla.Handle, Msg.hwnd) and
     (TcxGrid(FContexto.Rejilla).FocusedView is TcxGridDBTableView) then
  begin
    Vista := TcxGridDBTableView(TcxGrid(FContexto.Rejilla).FocusedView);
    if Assigned(Vista.Site) and Vista.Site.HandleAllocated and
       (Msg.hwnd = Vista.Site.Handle) and FContexto.PuedeLeer() then
    begin
      Lineas := FContexto.Lineas();
      Sufijo := FContexto.CamposArticulo[0].Substring(Length('CODIGO_ART_'));
      if Assigned(Lineas) and (Lineas.State = dsInsert) and
         (Vista.DataController.DataSet = Lineas) and
         Assigned(Lineas.FindField('CANTIDAD_' + Sufijo)) and
         not LineaDocumentoConArticulo(Lineas, FContexto.CamposArticulo) and
         not (Vista.Controller.EditingController.IsEditing and
           Vista.Controller.EditingController.Edit.ModifiedAfterEnter) and
         ClicEnOtraLinea(Vista, Msg) then
        DescartarAltaVaciaDocumento(Vista, Lineas, Sufijo,
          Ord(Sufijo <> 'DTL'));
    end;
  end;
end;

procedure TLectorDocumento.EngancharEventos;
begin
  FContexto.Formulario.KeyPreview := True;
  FOnKeyDownPrevio := FContexto.Formulario.OnKeyDown;
  FOnKeyPressPrevio := FContexto.Formulario.OnKeyPress;
  FOnShortCutPrevio := FContexto.Formulario.OnShortCut;
  FContexto.Formulario.OnKeyDown := FormularioKeyDown;
  FContexto.Formulario.OnKeyPress := FormularioKeyPress;
  FContexto.Formulario.OnShortCut := FormularioShortCut;
end;

procedure TLectorDocumento.SoltarEventos;
begin
  if Assigned(FContexto.Formulario) and
     not (csDestroying in FContexto.Formulario.ComponentState) then
  begin
    FContexto.Formulario.OnKeyDown := FOnKeyDownPrevio;
    FContexto.Formulario.OnKeyPress := FOnKeyPressPrevio;
    FContexto.Formulario.OnShortCut := FOnShortCutPrevio;
  end;
end;

procedure TLectorDocumento.FormularioKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  FLector.KeyDown(Key, Shift);
  if (Key <> 0) and Assigned(FOnKeyDownPrevio) then
    FOnKeyDownPrevio(Sender, Key, Shift);
  if (Key = VK_DELETE) and (Shift = []) and SuprimirFilaDeEspera then
    Key := 0;
end;

// Supr sobre «Línea» cancela el alta, pero la rejilla se queda en
// esa columna. Respetar su confirmación y preparar la próxima lectura
// solo si aceptó. Dentro de un editor, Supr sigue borrando texto.
function TLectorDocumento.SuprimirFilaDeEspera: Boolean;
var
  Vista: TcxGridDBTableView;
  Lineas: TDataSet;
begin
  Result := False;
  if not FProcesando and (Length(FContexto.CamposArticulo) > 0) and
     (FContexto.Rejilla is TcxGrid) and
     (TcxGrid(FContexto.Rejilla).FocusedView is TcxGridDBTableView) and
     EsControlRejilla(Screen.ActiveControl) and FContexto.PuedeLeer() then
  begin
    Vista := TcxGridDBTableView(TcxGrid(FContexto.Rejilla).FocusedView);
    Lineas := FContexto.Lineas();
    if Assigned(Lineas) and (Lineas.State = dsInsert) and
       (Vista.DataController.DataSet = Lineas) and
       Assigned(Vista.Site) and Vista.Site.Focused and
       Vista.OptionsData.Deleting and
       not Vista.Controller.EditingController.IsEditing and
       (Vista.Controller.SelectedRecordCount <= 1) and
       not LineaDocumentoConArticulo(Lineas, FContexto.CamposArticulo) then
    begin
      Result := True;
      // En los borradores la fila especial de alta no admite Delete.
      // Mantener esa misma fila en vez de borrar un registro real.
      if Vista.Controller.IsNewItemRowFocused then
        FContexto.MostrarEditor()
      else
      begin
        Vista.Controller.DeleteSelection;
        if (Lineas.State = dsBrowse) and Lineas.CanModify and
           FContexto.PuedeLeer() then
        begin
          PrepararLinea;
          FContexto.MostrarEditor();
        end;
      end;
    end;
  end;
end;

procedure TLectorDocumento.FormularioKeyPress(Sender: TObject;
  var Key: Char);
begin
  FLector.KeyPress(Key);
  if (Key <> #0) and Assigned(FOnKeyPressPrevio) then
    FOnKeyPressPrevio(Sender, Key);
end;

// OnShortCut se dispara en CN_KEYDOWN, antes que CM_DIALOGKEY (jvEnterTab
// convierte Enter en Tab) y que el boton con foco (Enter = clic): el Enter
// del lector se consume aqui para que nadie mas lo vea.
procedure TLectorDocumento.FormularioShortCut(var Msg: TWMKey;
  var Handled: Boolean);
begin
  Handled := FLector.AtajoTeclado(Msg);
  if not Handled and (Msg.CharCode = VK_RETURN) and
     (KeyDataToShiftState(Msg.KeyData) = []) then
    Handled := LeerCodigoDeCelda;
  if (not Handled) and Assigned(FOnShortCutPrevio) then
    FOnShortCutPrevio(Msg, Handled);
end;

// El autocompletado puede dejar un sufijo seleccionado. Solo cuenta el
// texto introducido, nunca la sugerencia ni una elección del desplegable.
function CodigoEditorArticulo(AVista: TcxGridDBTableView;
  const ACampos: TArray<string>): string;
var
  Editor: TcxCustomTextEdit;
begin
  Result := '';
  if EnColumnaArticulo(AVista, ACampos) and
     (AVista.Controller.EditingController.Edit is TcxCustomTextEdit) then
  begin
    Editor := TcxCustomTextEdit(AVista.Controller.EditingController.Edit);
    if Editor.ModifiedAfterEnter and
       not ((Editor is TcxCustomDropDownEdit) and
            TcxCustomDropDownEdit(Editor).DroppedDown) then
    begin
      Result := Editor.Text;
      if Editor.SelLength > 0 then
        Result := Copy(Result, 1, Editor.SelStart);
      Result := Trim(Result);
    end;
  end;
end;

// Las búsquedas parciales y los artículos padre conservan su editor.
function TLectorDocumento.LeerCodigoDeCelda(const AEntrada: string): Boolean;
var
  Vista: TcxGridDBTableView;
  Codigo: string;
  Resolucion: TArtResolucionEntrada;
begin
  Result := False;
  if not FProcesando and not FLector.LeyendoTrama and
     (FContexto.Rejilla is TcxGrid) and
     EsControlRejilla(Screen.ActiveControl) and
     (TcxGrid(FContexto.Rejilla).FocusedView is TcxGridDBTableView) and
     FContexto.PuedeLeer() then
  begin
    Vista := TcxGridDBTableView(TcxGrid(FContexto.Rejilla).FocusedView);
    Codigo := AEntrada;
    if Codigo = '' then
      Codigo := CodigoEditorArticulo(Vista, FContexto.CamposArticulo)
    else if not LineaDocumentoConArticulo(FContexto.Lineas(),
      FContexto.CamposArticulo) and
      (CodigoEditorArticulo(Vista, FContexto.CamposArticulo) <> Codigo) then
      // El código debe coincidir con el contenido del editor.
      Codigo := '';
    if Codigo <> '' then
    begin
      Resolucion := FContexto.Validador().Resolver(Codigo);
      Result := Resolucion.Encontrado and not Resolucion.RequiereSku and
        ((Resolucion.Tipo in [atcCodigoBarras, atcSerie, atcLote]) or
         Resolucion.EsGs1 or
         (Assigned(FTrazabilidad.AsignarLote) and
          (Resolucion.Tipo in [atcCodigoArt, atcCodigoSku]) and
          not LineaDocumentoConArticulo(FContexto.Lineas(),
            FContexto.CamposArticulo)));
      if NumeroEtiqueta(AEntrada) and not Resolucion.Encontrado then
        Result := True;
      if Result then
      begin
        // El alta trabaja sobre una sola línea, sin validar dos veces el
        // texto crudo ni escribirlo en la línea que ya estaba grabada.
        if Vista.Controller.EditingController.IsEditing then
          Vista.Controller.EditingController.HideEdit(False);
        ProcesarCodigo(Codigo, Resolucion);
      end;
    end;
  end;
end;

function TLectorDocumento.EsControlRejilla(AControl: TControl): Boolean;
var
  Control: TControl;
begin
  Result := False;
  Control := AControl;
  while (Control <> nil) and (not Result) do
  begin
    Result := Control = FContexto.Rejilla;
    Control := Control.Parent;
  end;
end;

procedure TLectorDocumento.CodigoLeido(Sender: TObject;
  const ACodigo: string);
var
  Lineas: TDataSet;
begin
  if FReaperturaPendiente then
  begin
    Lineas := FContexto.Lineas();
    FReaperturaPendiente := not Assigned(Lineas) or not Lineas.Active;
    FLecturaRechazada := False;
  end;
  if FReaperturaPendiente then
    Avisar(SAvisoReabrirDocumento)
  else
    ProcesarLectura(ACodigo);
end;

procedure TLectorDocumento.Avisar(const AMensaje: string);
begin
  if Assigned(FContexto.MostrarAviso) then
    FContexto.MostrarAviso(AMensaje)
  else
    // FZ-ISSUE-3092. Otra etiqueta no puede aceptar el aviso de la
    // anterior. El diálogo indica que hace falta repetir la lectura.
    AvisarConLector_fza(AMensaje, SReleerTrasPrecioPresupuesto);
end;

procedure TLectorDocumento.RegistrarAviso(const ATexto: string);
begin
  if Assigned(FContexto.RegistroLog) then
    FContexto.RegistroLog.RegistrarAviso(ATexto);
end;

// Tras cerrar el selector, el código siguiente pertenece a otro artículo.
// Cada documento conserva su forma de preparar la línea y su editor.
procedure TLectorDocumento.PrepararLecturaTrasLote;
begin
  if not FProcesando then
    ReanudarLectura;
end;

procedure TLectorDocumento.ReanudarLectura;
var
  Lineas: TDataSet;
begin
  if FContexto.PuedeLeer() then
  begin
    Lineas := FContexto.Lineas();
    if Assigned(Lineas) and Lineas.Active and Lineas.CanModify then
    begin
      if Assigned(FContexto.PrepararAlta) then
        FContexto.PrepararAlta();
      PrepararLinea;
      FContexto.MostrarEditor();
    end;
  end;
end;

procedure TLectorDocumento.PrepararLinea;
var
  Lineas: TDataSet;
  EraAlta: Boolean;

  procedure Preparar;
  begin
    if Assigned(FContexto.PrepararLinea) then
      FContexto.PrepararLinea()
    else
      AsegurarLineaNuevaDocumento(Lineas, FContexto.CamposArticulo);
  end;

begin
  Lineas := FContexto.Lineas();
  EraAlta := Assigned(Lineas) and (Lineas.State = dsInsert);
  try
    Preparar;
  except
    on E: EAbort do
    begin
      // Si el usuario descartó el alta al confirmar el precio, la
      // siguiente lectura necesita una fila vacía y el foco de vuelta.
      // No tocar una línea que siga en edición para corregir sus datos.
      if FProcesando and EraAlta and (Lineas.State = dsBrowse) and
         Lineas.CanModify and FContexto.PuedeLeer() then
      begin
        if Assigned(FContexto.PrepararAlta) then
          FContexto.PrepararAlta();
        Preparar;
        FContexto.MostrarEditor();
      end;
      raise;
    end;
  end;
end;

function MensajeCodigoNoEncontrado(
  const AResolucion: TArtResolucionEntrada;
  const ACodigo: string): string;
begin
  if Trim(AResolucion.Mensaje) <> '' then
    Result := AResolucion.Mensaje
  else
    Result := Format(SErrorArticuloEntradaNoEncontrado, [ACodigo]);
end;

// El codigo se comprueba ANTES de tocar la linea: un codigo desconocido no
// debe dejar una linea a medias, y hace falta saber si el articulo pide
// color/talla para decidir si se salta a la linea siguiente (SKU cerrado) o
// el editor se queda en esta para completarla.
procedure TLectorDocumento.DarDeAltaLinea(const ACodigo: string;
  const AResolucion: TArtResolucionEntrada);
var
  Lineas: TDataSet;
  Resolucion: TArtResolucionEntrada;
  sCodigo: string;
begin
  if Assigned(FContexto.PrepararAlta) then
    FContexto.PrepararAlta();
  Lineas := FContexto.Lineas();
  if (not Assigned(Lineas)) or (not Lineas.Active) then
    RegistrarAviso(
      'LectorDocumento: sin lineas abiertas para "' + ACodigo + '"')
  else if not Lineas.CanModify then
    Avisar(SErrorLineasDocumentoNoEditables)
  else if not Assigned(FLecturaEspecial) or
          not FLecturaEspecial(ACodigo) then
  begin
    if AResolucion.Encontrado then
      Resolucion := AResolucion
    else
      Resolucion := FContexto.Validador().Resolver(ACodigo);
    sCodigo := CodigoLineaLectura(ACodigo, Resolucion);
    if not Resolucion.Encontrado then
    begin
      Avisar(MensajeCodigoNoEncontrado(Resolucion, ACodigo));
      if not LineaDocumentoConArticulo(Lineas, FContexto.CamposArticulo) then
        FContexto.MostrarEditor();
    end
    else if Assigned(FTrazabilidad.AsignarLote) and
            not Resolucion.RequiereSku then
      DarDeAltaLineasConLote(sCodigo, Resolucion)
    else
      // Si el modo de entrada resuelve el lote (Inventarios), necesita
      // la etiqueta completa. El SKU solo ya no identifica la partida.
      ResolverSinLote(ACodigo, not Resolucion.RequiereSku);
  end;
end;

procedure TLectorDocumento.DescartarLecturaSinStock;
var
  Lineas: TDataSet;
begin
  // Solo se cancela la edición de la lectura que se acaba de rechazar.
  Lineas := FContexto.Lineas();
  if Assigned(Lineas) and Lineas.Active and Lineas.CanModify then
  begin
    if Lineas.State in dsEditModes then
      Lineas.Cancel;
    PrepararLinea;
    FContexto.MostrarEditor();
  end;
end;

// FZ-ISSUE-3057. La primera preparación puede validar una edición
// anterior. Si se rechazó y ya se restauró la fila, la lectura que
// ha provocado esa validación sigue pendiente. No repetir el alta
// ni reintentar un rechazo de la propia lectura.
procedure TLectorDocumento.PrepararPrimeraLineaLectura;
var
  Lineas: TDataSet;
  Editando: Boolean;
begin
  Lineas := FContexto.Lineas();
  Editando := Assigned(Lineas) and (Lineas.State = dsEdit) and
    LineaDocumentoConArticulo(Lineas, FContexto.CamposArticulo);
  try
    PrepararLinea;
  except
    on E: EStockNoConfirmado do
    begin
      if not Editando or (Lineas <> FContexto.Lineas()) or
         (Lineas.State <> dsBrowse) or not Lineas.CanModify or
         not FContexto.PuedeLeer() then
        raise;
      PrepararLinea;
    end;
  end;
end;

procedure TLectorDocumento.ResolverSinLote(const ACodigo: string;
  ACompleto: Boolean);
begin
  PrepararPrimeraLineaLectura;
  try
    if FContexto.Resolver(ACodigo) then
    begin
      if ACompleto then
        PrepararLinea;
      FContexto.MostrarEditor();
    end;
  except
    on E: EStockNoConfirmado do
    begin
      DescartarLecturaSinStock;
      raise;
    end;
  end;
end;

function TLectorDocumento.ResolverLinea(const ACodigo: string;
  const AAsignacion: TAsignacionLote): Boolean;
var
  Modo: IModoEntradaGrid;
  Pivote: IPivoteVentaAnadirLinea;
begin
  if Assigned(FContexto.ModoEntrada) then
    Modo := FContexto.ModoEntrada();
  if Supports(Modo, IPivoteVentaAnadirLinea, Pivote) then
  begin
    // FZ-ISSUE-2945. El pivote puede grabar antes de devolver el control.
    Result := Pivote.ResolverEntradaConLote(ACodigo,
      procedure
      begin
        FTrazabilidad.EscribirLote(AAsignacion);
      end);
  end
  else
  begin
    if FContexto.LoteAntesDeResolver then
      FTrazabilidad.EscribirLote(AAsignacion);
    if Assigned(Modo) then
      Result := Modo.ResolverEntrada(ACodigo)
    else if Assigned(FContexto.ResolverLinea) then
      Result := FContexto.ResolverLinea(ACodigo)
    else
      Result := FContexto.Resolver(ACodigo);
    if Result and not FContexto.LoteAntesDeResolver then
      FTrazabilidad.EscribirLote(AAsignacion);
  end;
end;

// F-LOTEC-012: el lote se decide antes de tocar la linea (un modal
// cancelado o una serie rechazada no dejan nada). Sin lote, el alta de
// siempre; con lote, una linea por asignacion sin acumular.
procedure TLectorDocumento.DarDeAltaLineasConLote(const ACodigo: string;
  const AResolucion: TArtResolucionEntrada);
var
  aAsignaciones: TArray<TAsignacionLote>;
begin
  if FTrazabilidad.AsignarLote(AResolucion, aAsignaciones) then
  begin
    if Length(aAsignaciones) = 0 then
      ResolverSinLote(ACodigo, True)
    else
      DarDeAltaConAsignaciones(ACodigo, aAsignaciones);
  end
  else if not LineaDocumentoConArticulo(FContexto.Lineas(),
    FContexto.CamposArticulo) then
    FContexto.MostrarEditor();
end;

procedure TLectorDocumento.DarDeAltaConAsignaciones(const ACodigo: string;
  const AAsignaciones: TArray<TAsignacionLote>);
var
  iAsignacion: Integer;
  EsResuelta: Boolean;
begin
  if not Assigned(FTrazabilidad.EscribirLote) then
    raise EArgumentNilException.Create('EscribirLote');
  EsResuelta := False;
  if Length(AAsignaciones) > 0 then
  begin
    PrepararPrimeraLineaLectura;
    try
      for iAsignacion := 0 to High(AAsignaciones) do
      begin
        // FZ-ISSUE-3050. El usuario ya eligió «sin lote». El Post
        // puede ocurrir al resolver el artículo o al avanzar de fila.
        FAsignandoSinLote := AAsignaciones[iAsignacion].Lote = '';
        try
          if ResolverLinea(ACodigo, AAsignaciones[iAsignacion]) then
            EsResuelta := True;
          if EsResuelta or (iAsignacion < High(AAsignaciones)) then
            PrepararLinea;
        finally
          FAsignandoSinLote := False;
        end;
      end;
      if EsResuelta then
        FContexto.MostrarEditor();
    except
      on E: EStockNoConfirmado do
      begin
        DescartarLecturaSinStock;
        raise;
      end;
    end;
  end;
end;

procedure TLectorDocumento.ConfigurarTrazabilidad(
  const ATrazabilidad: TTrazabilidadLectorDocumento);
begin
  if Assigned(ATrazabilidad.AsignarLote) and
     not Assigned(ATrazabilidad.EscribirLote) then
    raise EArgumentNilException.Create('EscribirLote');
  FTrazabilidad := ATrazabilidad;
end;

procedure TLectorDocumento.ProcesarLectura(const ACodigo: string);
begin
  ProcesarCodigo(ACodigo, Default(TArtResolucionEntrada));
end;

procedure TLectorDocumento.EnfocarDatoPendiente(const ACampo: string);
var
  Vista: TcxGridDBTableView;
  Col: TcxGridDBColumn;
begin
  if (ACampo <> '') and (FContexto.Rejilla is TcxGrid) and
     (TcxGrid(FContexto.Rejilla).FocusedView is TcxGridDBTableView) then
  begin
    Vista := TcxGridDBTableView(TcxGrid(FContexto.Rejilla).FocusedView);
    Col := Vista.GetColumnByFieldName(ACampo);
    if Assigned(Col) and Col.Visible and Col.Options.Editing then
    begin
      Col.MakeVisible;
      Vista.Controller.FocusedColumn := Col;
      Vista.Controller.EditingController.ShowEdit;
    end;
  end;
end;

procedure TLectorDocumento.ProcesarCodigo(const ACodigo: string;
  const AResolucion: TArtResolucionEntrada);
var
  sCodigo: string;
  Lineas: TDataSet;
begin
  sCodigo := Trim(ACodigo);
  if (sCodigo <> '') and (not FProcesando) and FContexto.PuedeLeer() then
  begin
    FProcesando := True;
    try
      try
        DarDeAltaLinea(sCodigo, AResolucion);
      except
        // Linea rechazada al grabar (lote, serie...): ya se ha avisado.
        on E: EAbort do
        begin
          RegistrarAviso('LectorDocumento: linea no grabada para "' +
            sCodigo + '"');
          // Al acumular un SKU se cancela el alta y se edita otra fila.
          // Si se rechaza el precio en ese Post, PrepararLinea no ha
          // podido reponer el editor. Respetar cualquier edición en curso.
          if (E is EPrecioNoConfirmado) or (E is EStockNoConfirmado) then
          begin
            Lineas := FContexto.Lineas();
            if Assigned(Lineas) and (Lineas.State = dsBrowse) then
              ReanudarLectura;
          end;
        end;
        on E: Exception do
        begin
          // El alta corre fuera del flujo de teclas (mensaje diferido del
          // lector): el error se ensena aqui, no se pierde.
          RegistrarAviso('LectorDocumento: ' + E.ClassName + ': ' +
            E.Message);
          Lineas := FContexto.Lineas();
          FReaperturaPendiente := Assigned(Lineas) and not Lineas.Active;
          if FReaperturaPendiente then
            Avisar(E.Message + sLineBreak + SAvisoReabrirDocumento)
          else if E is EConexionPerdidaBBDD then
            Avisar(E.Message + sLineBreak + SAvisoRevisarLectura)
          else
          begin
            Avisar(E.Message);
            // FZ-ISSUE-3128. Devolver el foco después del aviso, sin
            // avanzar ni iniciar una segunda alta de la misma etiqueta.
            if Assigned(Lineas) and (Lineas.State = dsInsert) then
            begin
              if E is ECampoObligatorioBBDD then
                EnfocarDatoPendiente(ECampoObligatorioBBDD(E).NombreCampo)
              else if E is EValidacionLoteDocumento then
                EnfocarDatoPendiente(EValidacionLoteDocumento(E).NombreCampo);
            end;
          end;
        end;
      end;
    finally
      FProcesando := False;
    end;
  end;
end;

end.
