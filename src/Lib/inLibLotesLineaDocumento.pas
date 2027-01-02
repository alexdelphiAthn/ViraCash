{******************************************************************************}
{                                                                              }
{  Módulo:       inLibLotesLineaDocumento                                      }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       06/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Lote o serie de las líneas de un documento (F-LOTEC-013 y      }
{    siguientes). El módulo de datos lo llama al grabar cada línea: decide     }
{    el lote con la regla común (DecidirLoteLectura: series    }
{    capturadas, lote elegido en el modal), lo valida y deja pendientes las    }
{    líneas de más (una por serie o lote). Con los interruptores apagados no   }
{    toca nada.                                                                }
{******************************************************************************}
unit inLibLotesLineaDocumento;

interface

uses
  System.Generics.Collections, Data.DB, inLibTrazabilidad,
  inLibLotesPersistenciaIntf,
  inLibLotesVisualIntf, inLibAsignacionLoteLectura;

type
  TCamposLoteLinea = record
    Articulo: string;
    Sku: string;
    Descripcion: string;
    Cantidad: string;
    Lote: string;
    Caducidad: string;
    Linea: string;
  end;

  // Lo que el módulo de datos sabe del documento al grabar la línea.
  TDocumentoLineaLote = record
    TipoDocumento: string;
    Serie: string;
    Numero: string;
    CodigoAlmacen: string;
    CodigoProveedor: string;
  end;

  TConsultaSinLoteLector = reference to function: Boolean;
  TAnadirLineasLoteEvent = reference to procedure(const ACodigo: string;
    const AAsignaciones: TArray<TAsignacionLote>);
  TDesglosarLineaLotesEvent = reference to procedure(ALinea: TDataSet;
    const AAsignaciones: TArray<TAsignacionLote>);
  TAvisoLineaLoteEvent = reference to procedure(const AMensaje: string);
  // FZ-ISSUE-327: True si el usuario acepta la pregunta
  TConfirmarLineaLoteEvent = reference to function(
    const AMensaje: string): Boolean;
  // FZ-ISSUE-1061: unidades de ese SKU y lote en las demás líneas del
  // documento (sin ALinea), aún sin grabar en el stock.
  TUnidadesOtrasLineasEvent = reference to function(ALinea: TDataSet;
    const ASku, ALote: string): Double;

  TConfiguracionLotesLineas = record
    EsVenta: Boolean;
    // FZ-ISSUE-3027. Albaranes y devoluciones comprueban por separado
    // el incremento de stock. Las demás ventas deciden aquí una vez.
    ControlStockPropio: Boolean;
    ConfirmarStock: procedure(ALinea: TDataSet; const AAviso: string) of object;
    Activacion: TActivacionTrazabilidad;
    Lectura: ILecturaTrazabilidadArticulo;
    Repositorio: IRepositorioLotes;
    Selector: ISelectorLotesVisual;
    // Sentido de una línea en positivo (en negativo se invierte).
    Sentido: TSentidoLoteLectura;
    Campos: TCamposLoteLinea;
    // Tabla de líneas y campos de su clave (series repetidas).
    Tabla: string;
    CampoSerie: string;
    CampoNumero: string;
    // vgerLoteAsignarFefo / vgerSerieExigirEnVenta en salidas.
    AsignarFefo: Boolean;
    ExigirSerieEnVenta: Boolean;
    DiasAvisoGeneral: Integer;
    AnadirLineas: TAnadirLineasLoteEvent;
    LectorAsignandoSinLote: TConsultaSinLoteLector;
    DesglosarLinea: TDesglosarLineaLotesEvent;
    Avisar: TAvisoLineaLoteEvent;
    // FZ-ISSUE-327: si está asignado y se eligen menos unidades de las que
    // pide la línea, se pregunta antes de rebajarla; «No» deja la línea sin
    // grabar con su cantidad. Sin asignar, se rebaja como hasta ahora.
    ConfirmarMenosUnidades: TConfirmarLineaLoteEvent;
    // F-LOTEC-013: las series o lotes de más se dan de alta copiando la
    // línea recién grabada, en su AfterPost, en vez de por el lector
    // (documentos cuya rejilla descarta las líneas en blanco en diferido).
    CopiarLineasPendientes: Boolean;
    // FZ-ISSUE-1061: documentos cuyas líneas no mueven stock hasta grabar
    // el documento (traspasos). Si está asignado, en las salidas el selector
    // descuenta lo que ya llevan las demás líneas y una partida de
    // reposición no admite más unidades de las que le quedan: el resto se
    // pide a las siguientes partidas.
    UnidadesOtrasLineas: TUnidadesOtrasLineasEvent;
    PermitirLoteEnSalida: Boolean;
    // FZ-ISSUE-2348: campo que distingue las líneas que no tienen número
    // hasta grabar el documento (traspasos). Vacío, vale el de la línea.
    CampoIdentidad: string;
  end;

  TLotesLineasDocumento = class
  private
    FConfig: TConfiguracionLotesLineas;
    FPendienteCodigo: string;
    FPendientes: TArray<TAsignacionLote>;
    FUltimaLinea: TDataSet;
    FCopiando: Boolean;
    // Lote que acaba de elegir ElegirLote: su Post no lo vuelve a validar.
    FLoteElegido: string;
    // El botón de la columna acaba de elegir «(sin lote)» para la línea.
    FSinLoteElegido: Boolean;
    // Líneas que ya han contestado «(sin lote)», con su SKU y su almacén: al
    // recalcular el documento se vuelven a grabar y no se pregunta otra vez.
    FSinLote: TDictionary<string, string>;
    FRespuestaSinLote: string;
    function ClaveLinea(ALinea: TDataSet): string;
    function RespuestaSinLote(ALinea: TDataSet;
      const AAlmacen: string): string;
    function YaElegidaSinLote(ALinea: TDataSet;
      const AAlmacen: string): Boolean;
    procedure CopiarLineaConAsignaciones(ALinea: TDataSet;
      const AAsignaciones: TArray<TAsignacionLote>);
    // Las series o lotes de más: copiando la línea (CopiarLineasPendientes)
    // o por el lector (EncolarAlta).
    procedure DarDeAltaPendientes(ALinea: TDataSet; const ACodigo: string;
      const AAsignaciones: TArray<TAsignacionLote>);
    procedure EncolarAlta(const ACodigo: string;
      const AAsignaciones: TArray<TAsignacionLote>);
    function Contexto(ALinea: TDataSet; const ADocumento: TDocumentoLineaLote;
      const ATrazabilidad: TTrazabilidadArticulo): TContextoLoteLectura;
    function DecidirSinLote(ALinea: TDataSet;
      const ADocumento: TDocumentoLineaLote;
      const ATrazabilidad: TTrazabilidadArticulo;
      out ACancelado: Boolean; AForzarSelector: Boolean = False): Boolean;
    function EsSalidaSinLoteElegida(ALinea: TDataSet;
      const ATrazabilidad: TTrazabilidadArticulo): Boolean;
    procedure ComprobarLoteTecleado(ALinea: TDataSet;
      const ADocumento: TDocumentoLineaLote;
      const ATrazabilidad: TTrazabilidadArticulo; const ALote: string);
    procedure ComprobarCatalogoEntrada(ALinea: TDataSet;
      const ADocumento: TDocumentoLineaLote; const ALote: string);
    function SentidoLinea(ALinea: TDataSet): TSentidoLoteLectura;
    procedure Rechazar(const AMensaje: string);
    function DisponiblesNetos(ALinea: TDataSet;
      const ACodigoAlmacen: string): TLotesDisponibles;
    // Existencias de cada lote más las unidades que ya sacó esta línea, si
    // está grabada y se llevó las últimas de su partida.
    function DisponiblesConLinea(ALinea: TDataSet;
      const ACodigoAlmacen: string): TLotesDisponibles;
    function PartidaDeLinea(ALinea: TDataSet;
      out ACatalogo: TLoteCatalogo): Boolean;
    procedure LimitarPartidaReposicion(ALinea: TDataSet;
      const ADocumento: TDocumentoLineaLote;
      const ATrazabilidad: TTrazabilidadArticulo; const ALote: string);
  public
    constructor Create(const AConfig: TConfiguracionLotesLineas);
    destructor Destroy; override;
    // En la edición por tallas el editor necesita identificar qué campo
    // obligatorio falta para permitir que el usuario vaya a completarlo.
    procedure AntesDePostLinea(ALinea: TDataSet;
      const ADocumento: TDocumentoLineaLote;
      AIdentificarCampoPendiente: Boolean = False);
    // AfterPost: encola el alta de las líneas de más.
    procedure DespuesDePostLinea;
    // Botón de la columna Lote: vuelve a decidir el lote de la línea actual
    // y la graba si se acepta. Indica si se puede leer otro artículo.
    function ElegirLote(ALinea: TDataSet;
      const ADocumento: TDocumentoLineaLote): Boolean;
    function RequierePartidaReposicion(const ASku, AAlmacen: string): Boolean;
    property Configuracion: TConfiguracionLotesLineas read FConfig;
  end;

type
  // Línea ya grabada (documento de trabajo que se envía a otro documento).
  TLineaLoteGrabada = record
    Linea: string;
    Articulo: string;
    Lote: string;
    FechaCaducidad: TDate;
    Cantidad: Double;
  end;

function CamposLoteLinea(const ASufijo: string): TCamposLoteLinea;
// FZ-ISSUE-327: unidades que cubren las asignaciones elegidas
function TotalAsignaciones(
  const AAsignaciones: TArray<TAsignacionLote>): Double;
// FZ-ISSUE-327: True si las asignaciones no cubren APedida (en positivo)
function FaltanUnidadesAsignadas(APedida: Double;
  const AAsignaciones: TArray<TAsignacionLote>): Boolean;
// Problemas de lote de unas líneas grabadas ('' si todas valen): falta el
// lote o la serie, la serie lleva más de una unidad o, si
// AExigirCaducidad (entradas), falta la caducidad obligatoria. Con todo
// apagado no consulta nada.
function ValidarLotesLineasGrabadas(const ALineas: TArray<TLineaLoteGrabada>;
  const AActivacion: TActivacionTrazabilidad;
  const ALectura: ILecturaTrazabilidadArticulo;
  AExigirCaducidad: Boolean): string;
// Limpia el lote donde no aplica y valida el de la línea. Con todo apagado
// devuelve vllCorrecta sin tocar la línea.
function PrepararLoteLinea(ALinea: TDataSet; const ACampos: TCamposLoteLinea;
  const AActivacion: TActivacionTrazabilidad;
  const ATrazabilidad: TTrazabilidadArticulo): TValidacionLineaLote;
function TextoValidacionLineaLote(AValidacion: TValidacionLineaLote;
  const AArticulo, ALote: string): string;

implementation

uses
  System.SysUtils, System.Classes, System.Math, System.Variants,
  inLibArticulosValidadorIntf,
  inLibMsgTrazabilidad, inLibLecturaGs1Pendiente, inLibErroresBBDD;

const
  // Problemas que se enumeran al enviar; del resto solo se da la cuenta.
  MAXIMO_LINEAS_LISTADAS = 10;

function ValidarLotesLineasGrabadas(const ALineas: TArray<TLineaLoteGrabada>;
  const AActivacion: TActivacionTrazabilidad;
  const ALectura: ILecturaTrazabilidadArticulo;
  AExigirCaducidad: Boolean): string;
var
  dicTrazabilidad: TDictionary<string, TTrazabilidadArticulo>;
  iProblemas: Integer;
  oModo: TModoTrazabilidad;
  oValidacion: TValidacionLineaLote;
  rLinea: TLineaLoteGrabada;
  rTrazabilidad: TTrazabilidadArticulo;
  sLote: string;
begin
  Result := '';
  iProblemas := 0;
  if AActivacion.AlgunModoActivo then
  begin
    if not Assigned(ALectura) then
      raise EArgumentNilException.Create('ALectura');
    dicTrazabilidad := TDictionary<string, TTrazabilidadArticulo>.Create;
    try
      for rLinea in ALineas do
      begin
        if Trim(rLinea.Articulo) <> '' then
        begin
          if not dicTrazabilidad.TryGetValue(UpperCase(rLinea.Articulo),
                                             rTrazabilidad) then
          begin
            rTrazabilidad := ALectura.Leer(rLinea.Articulo);
            dicTrazabilidad.Add(UpperCase(rLinea.Articulo), rTrazabilidad);
          end;
          oModo := AActivacion.ModoEfectivo(rTrazabilidad.Modo);
          sLote := NormalizarLote(rLinea.Lote);
          oValidacion := vllCorrecta;
          if RequiereLote(oModo) then
            oValidacion := ValidarLineaLote(oModo,
              rTrazabilidad.EsCaducidadObligatoria and AExigirCaducidad,
              sLote, rLinea.FechaCaducidad, Abs(rLinea.Cantidad));
          if oValidacion <> vllCorrecta then
          begin
            Inc(iProblemas);
            if iProblemas <= MAXIMO_LINEAS_LISTADAS then
              Result := Result + sLineBreak + Format(SErrorLineaNumeroLote,
                [rLinea.Linea, TextoValidacionLineaLote(oValidacion,
                  rLinea.Articulo, sLote)]);
          end;
        end;
      end;
    finally
      FreeAndNil(dicTrazabilidad);
    end;
  end;
  if iProblemas > MAXIMO_LINEAS_LISTADAS then
    Result := Result + sLineBreak + Format(SErrorMasLineasSinLote,
      [iProblemas - MAXIMO_LINEAS_LISTADAS]);
  if Result <> '' then
    Result := SErrorEnvioLineasSinLote + sLineBreak + Result;
end;

function CamposLoteLinea(const ASufijo: string): TCamposLoteLinea;
begin
  Result.Articulo := 'CODIGO_ART_' + ASufijo;
  Result.Sku := 'CODIGO_UNIDAD_' + ASufijo;
  Result.Descripcion := 'DESCRIPCION_ARTICULO_' + ASufijo;
  Result.Cantidad := 'CANTIDAD_' + ASufijo;
  Result.Lote := 'LOTE_' + ASufijo;
  Result.Caducidad := 'FECHA_CADUCIDAD_' + ASufijo;
  Result.Linea := 'LINEA_' + ASufijo;
end;

function ContieneLote(const ALotes: TArray<string>;
  const ALote: string): Boolean;
var
  sLote: string;
begin
  // Sin distinguir mayúsculas, como compara MariaDB.
  Result := False;
  for sLote in ALotes do
  begin
    if SameText(NormalizarLote(sLote), ALote) then
      Result := True;
  end;
end;

procedure EscribirLoteEnCampos(ALinea: TDataSet;
  const ACampos: TCamposLoteLinea; const AAsignacion: TAsignacionLote);
begin
  ALinea.FieldByName(ACampos.Lote).AsString := AAsignacion.Lote;
  if ALinea.FindField(ACampos.Caducidad) <> nil then
  begin
    if AAsignacion.FechaCaducidad = SIN_FECHA then
      ALinea.FieldByName(ACampos.Caducidad).Clear
    else
      ALinea.FieldByName(ACampos.Caducidad).AsDateTime :=
        AAsignacion.FechaCaducidad;
  end;
end;

function TextoCampo(ALinea: TDataSet; const ACampo: string): string;
var
  oCampo: TField;
begin
  Result := '';
  oCampo := ALinea.FindField(ACampo);
  if Assigned(oCampo) then
    Result := Trim(oCampo.AsString);
end;

function FechaCampo(ALinea: TDataSet; const ACampo: string): TDate;
var
  oCampo: TField;
begin
  Result := SIN_FECHA;
  oCampo := ALinea.FindField(ACampo);
  if Assigned(oCampo) and not oCampo.IsNull then
    Result := Trunc(oCampo.AsDateTime);
end;

// La línea es nueva o le han cambiado el lote o el SKU (lo ya grabado no
// se vuelve a validar: su propio movimiento ya ha descontado el stock).
function LoteCambiado(ALinea: TDataSet;
  const ACampos: TCamposLoteLinea): Boolean;

  function Cambiado(const ACampo: string): Boolean;
  var
    oCampo: TField;
  begin
    oCampo := ALinea.FindField(ACampo);
    Result := Assigned(oCampo) and
      not SameText(Trim(VarToStr(oCampo.OldValue)), Trim(oCampo.AsString));
  end;

begin
  Result := (ALinea.State = dsInsert) or Cambiado(ACampos.Lote) or
            Cambiado(ACampos.Sku);
end;

procedure LimpiarCampo(ALinea: TDataSet; const ACampo: string);
var
  oCampo: TField;
begin
  oCampo := ALinea.FindField(ACampo);
  if Assigned(oCampo) and not oCampo.IsNull and (oCampo.AsString <> '') then
    oCampo.Clear;
end;

function PrepararLoteLinea(ALinea: TDataSet; const ACampos: TCamposLoteLinea;
  const AActivacion: TActivacionTrazabilidad;
  const ATrazabilidad: TTrazabilidadArticulo): TValidacionLineaLote;
var
  oModo: TModoTrazabilidad;
  sLote: string;
begin
  Result := vllCorrecta;
  if AActivacion.AlgunModoActivo or
     ATrazabilidad.EsPartidaReposicion then
  begin
    oModo := AActivacion.ModoEfectivo(ATrazabilidad.Modo);
    if ATrazabilidad.EsPartidaReposicion then
      oModo := mtLote;
    if not RequiereLote(oModo) then
    begin
      LimpiarCampo(ALinea, ACampos.Lote);
      LimpiarCampo(ALinea, ACampos.Caducidad);
    end
    else
    begin
      sLote := NormalizarLote(TextoCampo(ALinea, ACampos.Lote));
      if (ALinea.FindField(ACampos.Lote) <> nil) and
         (ALinea.FieldByName(ACampos.Lote).AsString <> sLote) then
        ALinea.FieldByName(ACampos.Lote).AsString := sLote;
      Result := ValidarLineaLote(oModo, ATrazabilidad.EsCaducidadObligatoria,
        sLote, FechaCampo(ALinea, ACampos.Caducidad),
        ALinea.FieldByName(ACampos.Cantidad).AsFloat);
    end;
  end;
end;

function TextoValidacionLineaLote(AValidacion: TValidacionLineaLote;
  const AArticulo, ALote: string): string;
begin
  case AValidacion of
    vllFaltaLote:
      Result := Format(SErrorLineaFaltaLote, [AArticulo]);
    vllLoteSobrante:
      Result := Format(SErrorLineaLoteSobrante, [AArticulo, ALote]);
    vllLoteDemasiadoLargo:
      Result := Format(SErrorLoteLeidoDemasiadoLargo,
                       [ALote, LONGITUD_MAXIMA_LOTE]);
    vllFaltaCaducidad:
      Result := Format(SErrorLineaFaltaCaducidad, [ALote, AArticulo]);
    vllCantidadSerie:
      Result := Format(SErrorLineaCantidadSerie, [AArticulo]);
    vllCaducidadFueraDeRango:
      Result := Format(SErrorLineaCaducidadFueraDeRango,
                       [ALote, AArticulo]);
  else
    Result := '';
  end;
end;

{ TLotesLineasDocumento }

constructor TLotesLineasDocumento.Create(
  const AConfig: TConfiguracionLotesLineas);
begin
  inherited Create;
  if not Assigned(AConfig.Avisar) then
    raise EArgumentNilException.Create('Avisar');
  FConfig := AConfig;
  FSinLote := TDictionary<string, string>.Create;
end;

function TotalAsignaciones(
  const AAsignaciones: TArray<TAsignacionLote>): Double;
var
  rAsignacion: TAsignacionLote;
begin
  Result := 0;
  for rAsignacion in AAsignaciones do
    Result := Result + rAsignacion.Cantidad;
end;

function FaltanUnidadesAsignadas(APedida: Double;
  const AAsignaciones: TArray<TAsignacionLote>): Boolean;
const
  CTolerancia = 0.0005;
begin
  Result := (Length(AAsignaciones) > 0) and
    (TotalAsignaciones(AAsignaciones) < Abs(APedida) - CTolerancia);
end;

procedure TLotesLineasDocumento.Rechazar(const AMensaje: string);
begin
  // El aviso se presenta fuera del Post: un modal dentro de la validacion
  // de un editor puede volver a guardar la misma linea al cambiar el foco.
  if AMensaje <> '' then
    raise EValidacionLoteDocumento.Create(AMensaje);
  Abort;
end;

function TLotesLineasDocumento.Contexto(ALinea: TDataSet;
  const ADocumento: TDocumentoLineaLote;
  const ATrazabilidad: TTrazabilidadArticulo): TContextoLoteLectura;
var
  dCantidad: Double;
begin
  dCantidad := ALinea.FieldByName(FConfig.Campos.Cantidad).AsFloat;
  Result := Default(TContextoLoteLectura);
  Result.Activacion := FConfig.Activacion;
  Result.Modo := ATrazabilidad.Modo;
  Result.EsCaducidadObligatoria := ATrazabilidad.EsCaducidadObligatoria;
  Result.Sentido := SentidoLinea(ALinea);
  if FConfig.EsVenta and (Result.Sentido = sllSalida) then
    Result.PoliticaFecha := PoliticaFechaVenta(
      ATrazabilidad.ConsumoPreferente, False);
  Result.CodigoAlmacen := ADocumento.CodigoAlmacen;
  Result.DescripcionArticulo := TextoCampo(ALinea,
                                           FConfig.Campos.Descripcion);
  Result.Cantidad := Abs(dCantidad);
  Result.AsignarFefo := FConfig.AsignarFefo;
  Result.ExigirSerieEnVenta := FConfig.ExigirSerieEnVenta;
  Result.DiasAviso := DiasAvisoEfectivos(ATrazabilidad.DiasAviso,
                                         FConfig.DiasAvisoGeneral);
  Result.Hoy := Date;
  Result.SeriesDocumento := FConfig.Lectura.LotesOtrasLineas(FConfig.Tabla,
    FConfig.CampoSerie, FConfig.CampoNumero, FConfig.Campos.Linea,
    FConfig.Campos.Lote, ADocumento.Serie, ADocumento.Numero,
    TextoCampo(ALinea, FConfig.Campos.Linea));
end;

function TLotesLineasDocumento.DisponiblesNetos(ALinea: TDataSet;
  const ACodigoAlmacen: string): TLotesDisponibles;
var
  rLote: TLoteDisponible;
  sSku: string;
begin
  // FZ-ISSUE-1061: existencias de cada lote menos lo que ya llevan las
  // demás líneas del documento (como el TPV con el ticket).
  Result := [];
  sSku := TextoCampo(ALinea, FConfig.Campos.Sku);
  for rLote in FConfig.Repositorio.Disponibles(sSku, ACodigoAlmacen) do
  begin
    Result := Result + [rLote];
    Result[High(Result)].Cantidad := Max(0, rLote.Cantidad -
      FConfig.UnidadesOtrasLineas(ALinea, sSku, rLote.Lote));
  end;
end;

function TLotesLineasDocumento.PartidaDeLinea(ALinea: TDataSet;
  out ACatalogo: TLoteCatalogo): Boolean;
var
  sLote: string;
begin
  sLote := NormalizarLote(TextoCampo(ALinea, FConfig.Campos.Lote));
  Result := (sLote <> '') and FConfig.Repositorio.BuscarLote(
    TextoCampo(ALinea, FConfig.Campos.Sku), sLote, ACatalogo) and
    ACatalogo.EsReposicion;
end;

function TLotesLineasDocumento.DisponiblesConLinea(ALinea: TDataSet;
  const ACodigoAlmacen: string): TLotesDisponibles;
var
  bQuedan: Boolean;
  rCatalogo: TLoteCatalogo;
  rLote, rPropio: TLoteDisponible;
  sLote: string;
begin
  Result := FConfig.Repositorio.Disponibles(
    TextoCampo(ALinea, FConfig.Campos.Sku), ACodigoAlmacen);
  if not LoteCambiado(ALinea, FConfig.Campos) and
     PartidaDeLinea(ALinea, rCatalogo) then
  begin
    sLote := NormalizarLote(TextoCampo(ALinea, FConfig.Campos.Lote));
    bQuedan := False;
    for rLote in Result do
      bQuedan := bQuedan or SameText(rLote.Lote, sLote);
    if not bQuedan then
    begin
      rPropio := Default(TLoteDisponible);
      rPropio.Lote := sLote;
      rPropio.FechaCaducidad := rCatalogo.FechaCaducidad;
      rPropio.Cantidad := Abs(
        ALinea.FieldByName(FConfig.Campos.Cantidad).AsFloat);
      rPropio.EsReposicion := True;
      Result := Result + [rPropio];
    end;
  end;
end;

function TLotesLineasDocumento.RequierePartidaReposicion(
  const ASku, AAlmacen: string): Boolean;
begin
  Result := (ASku <> '') and Assigned(FConfig.Repositorio) and
    SalidaPideLoteReposicion(FConfig.Activacion,
      FConfig.Repositorio, ASku, AAlmacen);
end;

procedure TLotesLineasDocumento.LimitarPartidaReposicion(ALinea: TDataSet;
  const ADocumento: TDocumentoLineaLote;
  const ATrazabilidad: TTrazabilidadArticulo; const ALote: string);
var
  aDisponibles: TLotesDisponibles;
  dCantidad, dQueda, dResto: Double;
  i: Integer;
  rContexto: TContextoLoteLectura;
  rDecision: TDecisionLoteLectura;
  rResolucion: TArtResolucionEntrada;
begin
  // FZ-ISSUE-1061: una partida de reposición no sale con más unidades de
  // las que le quedan (descontadas las demás líneas). Con algo disponible,
  // la línea se queda en lo que queda y el resto se elige en las
  // siguientes partidas (líneas nuevas); si no queda nada, se rechaza.
  dCantidad := ALinea.FieldByName(FConfig.Campos.Cantidad).AsFloat;
  rContexto := Contexto(ALinea, ADocumento, ATrazabilidad);
  aDisponibles := DisponiblesNetos(ALinea, rContexto.CodigoAlmacen);
  dQueda := 0;
  for i := 0 to High(aDisponibles) do
    if SameText(aDisponibles[i].Lote, ALote) then
    begin
      dQueda := aDisponibles[i].Cantidad;
      aDisponibles[i].Cantidad := 0;
    end;
  if dCantidad <= dQueda + 0.000001 then
    Exit;
  if dQueda <= 0.000001 then
    Rechazar(Format(SAvisoLoteSinStockSuficiente,
      [ALote, FormatFloat('0.###', Max(0, dQueda))]));
  dResto := dCantidad - dQueda;
  rResolucion.Clear;
  rResolucion.Encontrado := True;
  rResolucion.CodigoArticulo := TextoCampo(ALinea, FConfig.Campos.Articulo);
  rResolucion.CodigoSku := TextoCampo(ALinea, FConfig.Campos.Sku);
  rContexto.Modo := mtLote;
  rContexto.Cantidad := dResto;
  rContexto.AsignarFefo := False;
  rContexto.UsarDisponibles := True;
  rContexto.Disponibles := aDisponibles;
  rDecision := DecidirLoteLectura(rResolucion, rContexto,
    FConfig.Repositorio, FConfig.Selector);
  if (rDecision.Resultado <> rllAsignado) or
     (Length(rDecision.Asignaciones) = 0) then
    Rechazar(Format(SAvisoLoteSinStockSuficiente,
      [ALote, FormatFloat('0.###', dQueda)]));
  ALinea.FieldByName(FConfig.Campos.Cantidad).AsFloat :=
    Sign(dCantidad) * dQueda;
  FPendienteCodigo := rResolucion.CodigoSku;
  FPendientes := rDecision.Asignaciones;
end;

function TLotesLineasDocumento.DecidirSinLote(ALinea: TDataSet;
  const ADocumento: TDocumentoLineaLote;
  const ATrazabilidad: TTrazabilidadArticulo;
  out ACancelado: Boolean; AForzarSelector: Boolean): Boolean;
var
  dSigno: Double;
  rDecision: TDecisionLoteLectura;
  rResolucion: TArtResolucionEntrada;
  rContexto: TContextoLoteLectura;
begin
  // La línea no trae lote: la regla común lo decide (y puede abrir el
  // modal). La primera asignación va en esta línea; el resto, pendiente.
  rResolucion.Clear;
  rResolucion.Encontrado := True;
  rResolucion.CodigoArticulo := TextoCampo(ALinea, FConfig.Campos.Articulo);
  rResolucion.CodigoSku := TextoCampo(ALinea, FConfig.Campos.Sku);
  rContexto := Contexto(ALinea, ADocumento, ATrazabilidad);
  if Assigned(FConfig.UnidadesOtrasLineas) and
     (rContexto.Sentido = sllSalida) then
  begin
    rContexto.UsarDisponibles := True;
    rContexto.Disponibles := DisponiblesNetos(ALinea,
      rContexto.CodigoAlmacen);
    // Las partidas que quedan ya van enteras en las demás líneas.
    if ATrazabilidad.EsPartidaReposicion and
       not HayReposicionDisponible(rContexto.Disponibles) then
      Rechazar(Format(SErrorPartidasAgotadasDocumento,
        [rResolucion.CodigoSku, rContexto.CodigoAlmacen]));
  end
  else if AForzarSelector and ATrazabilidad.EsPartidaReposicion and
          (rContexto.Sentido = sllSalida) then
  begin
    rContexto.UsarDisponibles := True;
    rContexto.Disponibles := DisponiblesConLinea(ALinea,
      rContexto.CodigoAlmacen);
  end;
  if AForzarSelector then
  begin
    rContexto.AsignarFefo := False;
    rContexto.ExigirSerieEnVenta := True;
    rContexto.LoteInicial := TextoCampo(ALinea, FConfig.Campos.Lote);
  end;
  rDecision := DecidirLoteLectura(rResolucion,
    rContexto, FConfig.Repositorio,
    FConfig.Selector);
  ACancelado := rDecision.Resultado = rllCancelado;
  Result := rDecision.Resultado in [rllSinLote, rllAsignado];
  if rDecision.Error <> '' then
    FConfig.Avisar(rDecision.Error)
  else if rDecision.Aviso <> '' then
    FConfig.Avisar(rDecision.Aviso);
  // FZ-ISSUE-327: la línea se rebajaría a lo elegido sin que el usuario lo
  // sepa (en traspasos, justo antes de grabar el documento)
  if Result and Assigned(FConfig.ConfirmarMenosUnidades) and
     FaltanUnidadesAsignadas(
       ALinea.FieldByName(FConfig.Campos.Cantidad).AsFloat,
       rDecision.Asignaciones) then
    Result := FConfig.ConfirmarMenosUnidades(Format(
      SConfirmarMenosUnidadesLoteLinea,
      [FormatFloat('0.###', TotalAsignaciones(rDecision.Asignaciones)),
       FormatFloat('0.###',
         Abs(ALinea.FieldByName(FConfig.Campos.Cantidad).AsFloat)),
       TextoCampo(ALinea, FConfig.Campos.Articulo)]));
  if Result and (Length(rDecision.Asignaciones) > 0) then
  begin
    dSigno := Sign(ALinea.FieldByName(FConfig.Campos.Cantidad).AsFloat);
    if dSigno = 0 then
      dSigno := 1;
    ALinea.FieldByName(FConfig.Campos.Lote).AsString :=
      rDecision.Asignaciones[0].Lote;
    if ALinea.FindField(FConfig.Campos.Caducidad) <> nil then
    begin
      if rDecision.Asignaciones[0].FechaCaducidad = SIN_FECHA then
        ALinea.FieldByName(FConfig.Campos.Caducidad).Clear
      else
        ALinea.FieldByName(FConfig.Campos.Caducidad).AsDateTime :=
          rDecision.Asignaciones[0].FechaCaducidad;
    end;
    if rDecision.Asignaciones[0].Cantidad > 0 then
      ALinea.FieldByName(FConfig.Campos.Cantidad).AsFloat :=
        dSigno * rDecision.Asignaciones[0].Cantidad;
    FPendienteCodigo := rResolucion.CodigoSku;
    FPendientes := Copy(rDecision.Asignaciones, 1, MaxInt);
  end;
end;

function TLotesLineasDocumento.SentidoLinea(
  ALinea: TDataSet): TSentidoLoteLectura;
begin
  // Una línea en negativo va al revés (devolución al proveedor...).
  Result := FConfig.Sentido;
  if ALinea.FieldByName(FConfig.Campos.Cantidad).AsFloat < 0 then
  begin
    if FConfig.Sentido = sllEntrada then
      Result := sllSalida
    else
      Result := sllEntrada;
  end;
end;

destructor TLotesLineasDocumento.Destroy;
begin
  FreeAndNil(FSinLote);
  inherited;
end;

function TLotesLineasDocumento.ClaveLinea(ALinea: TDataSet): string;
var
  sCampo: string;
begin
  sCampo := FConfig.Campos.Linea;
  if FConfig.CampoIdentidad <> '' then
    sCampo := FConfig.CampoIdentidad;
  Result := TextoCampo(ALinea, FConfig.CampoSerie) + '|' +
    TextoCampo(ALinea, FConfig.CampoNumero) + '|' +
    TextoCampo(ALinea, sCampo);
end;

function TLotesLineasDocumento.RespuestaSinLote(ALinea: TDataSet;
  const AAlmacen: string): string;
begin
  Result := TextoCampo(ALinea, FConfig.Campos.Sku) + '|' + Trim(AAlmacen);
end;

function TLotesLineasDocumento.YaElegidaSinLote(ALinea: TDataSet;
  const AAlmacen: string): Boolean;
var
  sRespuesta: string;
begin
  // Con los cambios sin aplicar, el valor anterior de una línea nueva está
  // vacío: por eso se guarda la respuesta.
  // FZ-ISSUE-3046. En traspasos se cargan líneas en memoria antes de
  // preguntar. Un lote vacío y sin cambios no implica que se eligiera
  // «sin lote». La identidad de la línea permite recordar la respuesta.
  Result := Assigned(FConfig.LectorAsignandoSinLote) and
    FConfig.LectorAsignandoSinLote();
  if not Result and (ALinea.State = dsEdit) then
    Result := ((FConfig.CampoIdentidad = '') and
      not LoteCambiado(ALinea, FConfig.Campos)) or
      (FSinLote.TryGetValue(ClaveLinea(ALinea), sRespuesta) and
       SameText(sRespuesta, RespuestaSinLote(ALinea, AAlmacen)));
end;

// EsPartidaReposicion sin lote: el artículo no lleva trazabilidad y solo se
// ha preguntado porque quedan partidas. «(sin lote)» es una respuesta válida
// y la línea sale de las existencias sin lote (FZ-ISSUE-2275).
function TLotesLineasDocumento.EsSalidaSinLoteElegida(ALinea: TDataSet;
  const ATrazabilidad: TTrazabilidadArticulo): Boolean;
begin
  Result := ATrazabilidad.EsPartidaReposicion and
    (SentidoLinea(ALinea) = sllSalida) and
    (NormalizarLote(TextoCampo(ALinea, FConfig.Campos.Lote)) = '');
end;

procedure TLotesLineasDocumento.ComprobarLoteTecleado(ALinea: TDataSet;
  const ADocumento: TDocumentoLineaLote;
  const ATrazabilidad: TTrazabilidadArticulo; const ALote: string);
var
  oCaducidad: TField;
  rContexto: TContextoLoteLectura;
  rDecision: TDecisionLoteLectura;
  rResolucion: TArtResolucionEntrada;
begin
  // F-LOTEC-016: un lote o serie tecleado se valida como si se hubiera
  // leído: en salidas debe estar en el almacén (la serie, con stock) y una
  // serie de entrada no puede estar ya en stock.
  rResolucion.Clear;
  rResolucion.Encontrado := True;
  rResolucion.CodigoArticulo := TextoCampo(ALinea, FConfig.Campos.Articulo);
  rResolucion.CodigoSku := TextoCampo(ALinea, FConfig.Campos.Sku);
  rResolucion.Lote := ALote;
  // En una salida la fecha es la del catálogo; la de la línea puede ser
  // la del lote que tenía antes.
  if SentidoLinea(ALinea) <> sllSalida then
    rResolucion.FechaCaducidad := FechaCampo(ALinea,
      FConfig.Campos.Caducidad);
  rContexto := Contexto(ALinea, ADocumento, ATrazabilidad);
  // La serie repetida en el documento la comprueba AntesDePostLinea.
  rContexto.SeriesDocumento := [];
  rDecision := DecidirLoteLectura(rResolucion, rContexto,
    FConfig.Repositorio, FConfig.Selector);
  if rDecision.Resultado = rllRechazado then
    Rechazar(rDecision.Error);
  // FZ-ISSUE-1061: con el reparto entre partidas (LimitarPartidaReposicion)
  // no se avisa de la falta: el resto se elige en las siguientes.
  if rDecision.StockInsuficiente and Assigned(FConfig.ConfirmarStock) then
    FConfig.ConfirmarStock(ALinea, rDecision.Aviso)
  else if (rDecision.Aviso <> '') and
     not (rDecision.StockInsuficiente and FConfig.ControlStockPropio) and
     not (Assigned(FConfig.UnidadesOtrasLineas) and
          ATrazabilidad.EsPartidaReposicion and
          (rContexto.Sentido = sllSalida)) then
    FConfig.Avisar(rDecision.Aviso);
  oCaducidad := ALinea.FindField(FConfig.Campos.Caducidad);
  if Assigned(oCaducidad) and oCaducidad.IsNull and
     (Length(rDecision.Asignaciones) > 0) and
     (rDecision.Asignaciones[0].FechaCaducidad <> SIN_FECHA) then
    oCaducidad.AsDateTime := rDecision.Asignaciones[0].FechaCaducidad;
end;

procedure TLotesLineasDocumento.ComprobarCatalogoEntrada(
  ALinea: TDataSet; const ADocumento: TDocumentoLineaLote;
  const ALote: string);
var
  rCatalogo: TLoteCatalogo;
  oCaducidad: TField;
  sProveedor: string;
  bEntrada: Boolean;
begin
  // Solo los documentos de compra (albarán, factura y devolución a
  // proveedor) traen proveedor: entradas y devoluciones a proveedor.
  if (ALote <> '') and Assigned(FConfig.Repositorio) and
     FConfig.Repositorio.BuscarLote(
       TextoCampo(ALinea, FConfig.Campos.Sku), ALote, rCatalogo) then
  begin
    bEntrada := SentidoLinea(ALinea) = sllEntrada;
    if FConfig.EsVenta and not bEntrada and
       EstaCaducado(rCatalogo.FechaCaducidad, Date) then
      Rechazar(ErrorFechaVencida(PoliticaFechaVenta(
        FConfig.Lectura.Leer(TextoCampo(ALinea,
          FConfig.Campos.Articulo)).ConsumoPreferente, False), ALote));
    sProveedor := Trim(rCatalogo.CodigoProveedor);
    if (sProveedor <> '') and (sProveedor <> '0') and
       (Trim(ADocumento.CodigoProveedor) <> '') and
       (Trim(ADocumento.CodigoProveedor) <> '0') and
       not SameText(sProveedor, Trim(ADocumento.CodigoProveedor)) then
    begin
      if bEntrada then
        Rechazar(Format(SErrorLoteProveedorDistinto,
          [ALote, sProveedor]))
      else
        // FZ-ISSUE-1054: no devolver a un proveedor el lote de otro.
        Rechazar(Format(SErrorLoteDevolucionProveedorDistinto,
          [ALote, sProveedor, Trim(ADocumento.CodigoProveedor)]));
    end;
    oCaducidad := ALinea.FindField(FConfig.Campos.Caducidad);
    if bEntrada and Assigned(oCaducidad) and
       (rCatalogo.FechaCaducidad <> SIN_FECHA) then
    begin
      if oCaducidad.IsNull then
        oCaducidad.AsDateTime := rCatalogo.FechaCaducidad
      else if Trunc(oCaducidad.AsDateTime) <>
              Trunc(rCatalogo.FechaCaducidad) then
        Rechazar(Format(SErrorLoteCaducidadContradictoria,
          [ALote, DateToStr(rCatalogo.FechaCaducidad)]));
    end
    // FZ-ISSUE-2152 y 3049. En salidas manda la fecha del catálogo,
    // incluso si solo se ha editado o borrado la fecha de la línea.
    else if not bEntrada and Assigned(oCaducidad) then
    begin
      if rCatalogo.FechaCaducidad = SIN_FECHA then
        LimpiarCampo(ALinea, FConfig.Campos.Caducidad)
      else if oCaducidad.IsNull or (Trunc(oCaducidad.AsDateTime) <>
                                    Trunc(rCatalogo.FechaCaducidad)) then
        oCaducidad.AsDateTime := rCatalogo.FechaCaducidad;
    end;
  end;
end;

procedure TLotesLineasDocumento.AntesDePostLinea(ALinea: TDataSet;
  const ADocumento: TDocumentoLineaLote;
  AIdentificarCampoPendiente: Boolean);
var
  bConRegla, bCancelado: Boolean;
  oModo: TModoTrazabilidad;
  oValidacion: TValidacionLineaLote;
  rGs1: TLecturaGs1Pendiente;
  rTrazabilidad: TTrazabilidadArticulo;
  rCatalogo: TLoteCatalogo;
  sArticulo, sLote, sCampo, sMensaje: string;
begin
  FPendientes := [];
  FRespuestaSinLote := '';
  FUltimaLinea := ALinea;
  sArticulo := TextoCampo(ALinea, FConfig.Campos.Articulo);
  if Assigned(FConfig.Lectura) and
     (sArticulo <> '') then
  begin
    rTrazabilidad := FConfig.Lectura.Leer(sArticulo);
    sLote := NormalizarLote(TextoCampo(ALinea, FConfig.Campos.Lote));
    if FConfig.PermitirLoteEnSalida and FConfig.Activacion.Lotes and
       (rTrazabilidad.Modo = mtNinguna) and (sLote <> '') and
       (SentidoLinea(ALinea) = sllSalida) then
      rTrazabilidad.Modo := mtLote;
    if (sLote = '') and TomarLecturaReposicion(
        TextoCampo(ALinea, FConfig.Campos.Sku), FConfig.Repositorio,
        sLote) then
      ALinea.FieldByName(FConfig.Campos.Lote).AsString := sLote;
    rTrazabilidad.EsPartidaReposicion := (sLote <> '') and
      Assigned(FConfig.Repositorio) and FConfig.Repositorio.BuscarLote(
        TextoCampo(ALinea, FConfig.Campos.Sku), sLote, rCatalogo) and
      rCatalogo.EsReposicion;
    oModo := FConfig.Activacion.ModoEfectivo(rTrazabilidad.Modo);
    if rTrazabilidad.EsPartidaReposicion then
      oModo := mtLote;
    // FZ-ISSUE-1043: salida sin lote (venta, traspaso, devolución a
    // proveedor) de un artículo con partidas de reposición en el almacén:
    // se pide el lote como si fuera LOTE, proponiendo la más antigua.
    if (oModo = mtNinguna) and (sLote = '') and
       (SentidoLinea(ALinea) = sllSalida) and
       RequierePartidaReposicion(
         TextoCampo(ALinea, FConfig.Campos.Sku),
         Contexto(ALinea, ADocumento, rTrazabilidad).CodigoAlmacen) then
    begin
      oModo := mtLote;
      rTrazabilidad.EsPartidaReposicion := True;
    end;
    bConRegla := RequiereLote(oModo) and
      (TextoCampo(ALinea, FConfig.Campos.Sku) <> '') and
      Assigned(FConfig.Repositorio) and Assigned(FConfig.Selector);
    sLote := NormalizarLote(TextoCampo(ALinea, FConfig.Campos.Lote));
    // Un GS1 que entró por la rejilla trae su lote, serie y caducidad: se
    // toman como leídos (y se validan) en vez de decidir el lote.
    if bConRegla and (sLote = '') and
       TomarLecturaGs1(TextoCampo(ALinea, FConfig.Campos.Sku), rGs1) then
    begin
      sLote := NormalizarLote(rGs1.Lote);
      if (oModo = mtSerie) and (Trim(rGs1.Serie) <> '') then
        sLote := NormalizarLote(rGs1.Serie);
      if sLote <> '' then
      begin
        ALinea.FieldByName(FConfig.Campos.Lote).AsString := sLote;
        if (rGs1.FechaCaducidad <> SIN_FECHA) and
           (ALinea.FindField(FConfig.Campos.Caducidad) <> nil) and
           ALinea.FieldByName(FConfig.Campos.Caducidad).IsNull then
          ALinea.FieldByName(FConfig.Campos.Caducidad).AsDateTime :=
            rGs1.FechaCaducidad;
      end;
    end;
    if bConRegla and (sLote = '') then
    begin
      if not FSinLoteElegido and
         not (EsSalidaSinLoteElegida(ALinea, rTrazabilidad) and
              YaElegidaSinLote(ALinea, ADocumento.CodigoAlmacen)) and
         not DecidirSinLote(ALinea, ADocumento, rTrazabilidad,
           bCancelado) then
        Rechazar('');
      if EsSalidaSinLoteElegida(ALinea, rTrazabilidad) then
      begin
        oModo := mtNinguna;
        rTrazabilidad.EsPartidaReposicion := False;
        FRespuestaSinLote := RespuestaSinLote(ALinea,
          ADocumento.CodigoAlmacen);
      end;
    end
    else if bConRegla and LoteCambiado(ALinea, FConfig.Campos) and
            not SameText(sLote, FLoteElegido) and
            ((oModo = mtSerie) or
             (SentidoLinea(ALinea) = sllSalida)) then
      ComprobarLoteTecleado(ALinea, ADocumento, rTrazabilidad, sLote);
    // Recuperar la fecha antes de exigir la caducidad obligatoria.
    if RequiereLote(oModo) then
      ComprobarCatalogoEntrada(ALinea, ADocumento,
        NormalizarLote(TextoCampo(ALinea, FConfig.Campos.Lote)));
    // Un lote tecleado en una compra sin trazabilidad no debe
    // desaparecer en silencio al limpiar los campos que no aplican.
    if ((ADocumento.TipoDocumento = 'AC') or
        (ADocumento.TipoDocumento = 'FP')) and
       FConfig.Activacion.AlgunModoActivo and (oModo = mtNinguna) and
       (SentidoLinea(ALinea) = sllEntrada) and (sLote <> '') and
       ((ALinea.State = dsInsert) or
        (sLote <> NormalizarLote(VarToStr(
          ALinea.FieldByName(FConfig.Campos.Lote).OldValue)))) then
      Rechazar(TextoValidacionLineaLote(vllLoteSobrante, sArticulo, sLote));
    oValidacion := PrepararLoteLinea(ALinea, FConfig.Campos,
      FConfig.Activacion, rTrazabilidad);
    sLote := NormalizarLote(TextoCampo(ALinea, FConfig.Campos.Lote));
    if oValidacion <> vllCorrecta then
    begin
      sMensaje := TextoValidacionLineaLote(oValidacion, sArticulo, sLote);
      case oValidacion of
        vllFaltaLote: sCampo := FConfig.Campos.Lote;
        vllFaltaCaducidad: sCampo := FConfig.Campos.Caducidad;
      else
        sCampo := '';
      end;
      if sCampo = '' then
        Rechazar(sMensaje)
      else if AIdentificarCampoPendiente then
        raise ECampoObligatorioBBDD.Create(sCampo, sMensaje)
      else
        raise EValidacionLoteDocumento.CreateCampo(sCampo, sMensaje);
    end;
    if Assigned(FConfig.UnidadesOtrasLineas) and (sLote <> '') and
       rTrazabilidad.EsPartidaReposicion and
       (SentidoLinea(ALinea) = sllSalida) and
       (Length(FPendientes) = 0) then
      LimitarPartidaReposicion(ALinea, ADocumento, rTrazabilidad, sLote);
    if (oModo = mtSerie) and (sLote <> '') and
       ContieneLote(FConfig.Lectura.LotesOtrasLineas(FConfig.Tabla,
         FConfig.CampoSerie, FConfig.CampoNumero, FConfig.Campos.Linea,
         FConfig.Campos.Lote, ADocumento.Serie, ADocumento.Numero,
         TextoCampo(ALinea, FConfig.Campos.Linea)), sLote) then
      Rechazar(Format(SErrorSerieRepetidaDocumento, [sLote]));
  end;
end;

procedure TLotesLineasDocumento.EncolarAlta(const ACodigo: string;
  const AAsignaciones: TArray<TAsignacionLote>);
var
  aPendientes: TArray<TAsignacionLote>;
  oAnadir: TAnadirLineasLoteEvent;
  sCodigo: string;
begin
  if (Length(AAsignaciones) > 0) and Assigned(FConfig.AnadirLineas) then
  begin
    // Fuera del Post: el alta de líneas nuevas no cabe dentro de él.
    aPendientes := AAsignaciones;
    sCodigo := ACodigo;
    oAnadir := FConfig.AnadirLineas;
    TThread.ForceQueue(nil,
      procedure
      begin
        oAnadir(sCodigo, aPendientes);
      end);
  end;
end;

procedure TLotesLineasDocumento.DarDeAltaPendientes(ALinea: TDataSet;
  const ACodigo: string; const AAsignaciones: TArray<TAsignacionLote>);
begin
  if Assigned(FConfig.DesglosarLinea) then
    FConfig.DesglosarLinea(ALinea, AAsignaciones)
  else if FConfig.CopiarLineasPendientes then
  begin
    if (Length(AAsignaciones) > 0) and Assigned(ALinea) and
       not FCopiando then
      CopiarLineaConAsignaciones(ALinea, AAsignaciones);
  end
  else
    EncolarAlta(ACodigo, AAsignaciones);
end;

procedure TLotesLineasDocumento.DespuesDePostLinea;
var
  aPendientes: TArray<TAsignacionLote>;
begin
  aPendientes := FPendientes;
  FPendientes := [];
  if Assigned(FUltimaLinea) then
  begin
    // El número de la línea nueva se pone al grabarla.
    if FRespuestaSinLote <> '' then
      FSinLote.AddOrSetValue(ClaveLinea(FUltimaLinea), FRespuestaSinLote)
    else
      FSinLote.Remove(ClaveLinea(FUltimaLinea));
  end;
  DarDeAltaPendientes(FUltimaLinea, FPendienteCodigo, aPendientes);
end;

procedure TLotesLineasDocumento.CopiarLineaConAsignaciones(ALinea: TDataSet;
  const AAsignaciones: TArray<TAsignacionLote>);
var
  aCampos: TArray<string>;
  aValores: TArray<Variant>;
  dSigno: Double;
  iCampo: Integer;
  oCampo: TField;
  rAsignacion: TAsignacionLote;
begin
  // Los datos de la línea recién grabada (precio, IVA, artículo...) salvo
  // su número, lote, caducidad y cantidad, que pone cada asignación.
  aCampos := [];
  aValores := [];
  for oCampo in ALinea.Fields do
  begin
    if (oCampo.FieldKind = fkData) and not oCampo.ReadOnly and
       not SameText(oCampo.FieldName, FConfig.Campos.Linea) and
       not SameText(oCampo.FieldName, FConfig.Campos.Lote) and
       not SameText(oCampo.FieldName, FConfig.Campos.Caducidad) and
       not SameText(oCampo.FieldName, FConfig.Campos.Cantidad) then
    begin
      aCampos := aCampos + [oCampo.FieldName];
      aValores := aValores + [oCampo.Value];
    end;
  end;
  dSigno := Sign(ALinea.FieldByName(FConfig.Campos.Cantidad).AsFloat);
  if dSigno = 0 then
    dSigno := 1;
  FCopiando := True;
  try
    for rAsignacion in AAsignaciones do
    begin
      ALinea.Append;
      for iCampo := 0 to High(aCampos) do
        ALinea.FieldByName(aCampos[iCampo]).Value := aValores[iCampo];
      ALinea.FieldByName(FConfig.Campos.Cantidad).AsFloat :=
        dSigno * rAsignacion.Cantidad;
      EscribirLoteEnCampos(ALinea, FConfig.Campos, rAsignacion);
      ALinea.Post;
    end;
  finally
    FCopiando := False;
  end;
end;

function TLotesLineasDocumento.ElegirLote(ALinea: TDataSet;
  const ADocumento: TDocumentoLineaLote): Boolean;
var
  aPendientes: TArray<TAsignacionLote>;
  oModo: TModoTrazabilidad;
  rTrazabilidad: TTrazabilidadArticulo;
  rCatalogo: TLoteCatalogo;
  bEditada: Boolean;
  bElegido, bCancelado: Boolean;
  sArticulo: string;
  sCodigo: string;
begin
  Result := False;
  sArticulo := TextoCampo(ALinea, FConfig.Campos.Articulo);
  // El botón «…» no puede quedarse callado (FZ-ISSUE-2275).
  if (sArticulo = '') or (TextoCampo(ALinea, FConfig.Campos.Sku) = '') then
    FConfig.Avisar(SAvisoLineaSinArticuloLote)
  else if Assigned(FConfig.Lectura) and
     Assigned(FConfig.Repositorio) and Assigned(FConfig.Selector) then
  begin
    rTrazabilidad := FConfig.Lectura.Leer(sArticulo);
    if FConfig.PermitirLoteEnSalida and FConfig.Activacion.Lotes and
       (rTrazabilidad.Modo = mtNinguna) and
       (SentidoLinea(ALinea) = sllSalida) and
       (Length(FConfig.Repositorio.Disponibles(
         TextoCampo(ALinea, FConfig.Campos.Sku),
         ADocumento.CodigoAlmacen)) > 0) and
       not RequierePartidaReposicion(TextoCampo(ALinea, FConfig.Campos.Sku),
         ADocumento.CodigoAlmacen) then
      rTrazabilidad.Modo := mtLote;
    oModo := FConfig.Activacion.ModoEfectivo(rTrazabilidad.Modo);
    if (oModo = mtNinguna) and (SentidoLinea(ALinea) = sllSalida) then
    begin
      // La línea puede llevar la última partida: sigue pudiendo cambiarse.
      if RequierePartidaReposicion(TextoCampo(ALinea, FConfig.Campos.Sku),
           ADocumento.CodigoAlmacen) or
         (not Assigned(FConfig.UnidadesOtrasLineas) and
          PartidaDeLinea(ALinea, rCatalogo)) then
      begin
        oModo := mtLote;
        rTrazabilidad.EsPartidaReposicion := True;
      end
      else
        FConfig.Avisar(Format(SAvisoSinPartidasLinea,
          [TextoCampo(ALinea, FConfig.Campos.Sku),
           ADocumento.CodigoAlmacen]));
    end
    else if not RequiereLote(oModo) then
      FConfig.Avisar(SAvisoArticuloSinTrazabilidad);
    FPendientes := [];
    if RequiereLote(oModo) then
    begin
      rTrazabilidad.Modo := oModo;
      // FZ-ISSUE-1064: el botón «…» se pulsa con la línea ya grabada; se
      // edita aquí y, si se cancela el selector, la línea no cambia.
      bEditada := not (ALinea.State in dsEditModes);
      if bEditada then
        ALinea.Edit;
      try
        bElegido := DecidirSinLote(ALinea, ADocumento, rTrazabilidad,
          bCancelado, True);
      except
        if bEditada and (ALinea.State = dsEdit) then
          ALinea.Cancel;
        raise;
      end;
      if bElegido then
      begin
        aPendientes := FPendientes;
        sCodigo := FPendienteCodigo;
        FLoteElegido := NormalizarLote(TextoCampo(ALinea,
                                                  FConfig.Campos.Lote));
        FSinLoteElegido := EsSalidaSinLoteElegida(ALinea, rTrazabilidad);
        try
          ALinea.Post;
        finally
          FLoteElegido := '';
          FSinLoteElegido := False;
        end;
        // F-LOTEC-013: en la factura de compra, copiando la línea (la
        // rejilla descarta las líneas en blanco que daría el lector).
        DarDeAltaPendientes(ALinea, sCodigo, aPendientes);
        Result := True;
      end
      else
      begin
        if bEditada and (ALinea.State = dsEdit) then
          ALinea.Cancel;
        // Tras cancelar un cambio en una línea completa, el lector puede
        // continuar. No se fuerza el guardado de una edición pendiente.
        Result := bCancelado and (ALinea.State <> dsInsert) and
          not ALinea.Modified and
          (TextoCampo(ALinea, FConfig.Campos.Lote) <> '');
      end;
    end;
  end;
end;

end.
