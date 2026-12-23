unit inLibPersonalizarExcel;

interface

uses
  System.Classes, System.SysUtils, System.Types, System.Generics.Collections,
  Data.DB, dxSpreadSheet, atPascal, inLibInformeTabular, inLibFotosTipos,
  inLibInformeTabularExcel;

const
  ObjetoExcelPascal = 'Excel';

type
  TFuenteExcelPersonalizado = record
    Hoja: string;
    Datos: TDataSet;
    Columnas: TColumnasInformeTabular;
    ColumnasExportadas: TColumnasInformeTabular;
    HojaExportada: string;
    SoloActual: Boolean;
    DatosOrigen: TDataSet;
    DescripcionOrigen: string;
    Listado: TListadoExcel;
  end;
  TFuentesExcelPersonalizado = TArray<TFuenteExcelPersonalizado>;

  TOpcionColumnaExcel = record
    Hoja, Campo, Titulo: string;
    Original: Boolean;
    function Instruccion(AVisible: Boolean): string;
  end;

  // Sin campo de resultado, devuelve pares nombre/valor en un array Variant.
  TBuscadorEnlaceExcel = reference to function(
    const AOrigen, ACampoClave, ACampoResultado, ACampoFiltro: string;
    const AClave, AFiltro: Variant): Variant;

  TProcedimientosScriptExcel = record
    AntesDeHojas, DespuesDeHojas: string;
    Cabecera: string;
    Articulo: string;
    Lineas: string;
    Impuestos: string;
    Totales: string;
  end;

  TModoExcelPersonalizado = (mepAplicar, mepProbar, mepProbarMacro);
  TTipoScriptExcel = (tseAlGenerar, tseMacro);

  EErrorPascalExcel = class(Exception)
  private
    FTipo: TTipoScriptExcel;
    FLinea: Integer;
    FColumna: Integer;
  public
    constructor Create(ATipo: TTipoScriptExcel; ALinea, AColumna: Integer;
      const AMensaje: string);
    property Tipo: TTipoScriptExcel read FTipo;
    property Linea: Integer read FLinea;
    property Columna: Integer read FColumna;
  end;

  TPersonalizacionExcel = record
    Campos: TArray<string>;
    Plantilla: TBytes;
    NombrePlantilla: string;
    ConservarOriginal: Boolean;
    AlGenerar: string;
    Macro: string;
    function Activa: Boolean;
  end;

function FuenteExcel(const AHoja: string; ADatos: TDataSet;
  const AColumnas: TColumnasInformeTabular;
  ASoloActual: Boolean = False): TFuenteExcelPersonalizado;
function FuenteExcelDesdeDatos(const AHoja: string; ADatos: TDataSet;
  const APreferidas: TColumnasInformeTabular = nil;
  ASoloActual: Boolean = False): TFuenteExcelPersonalizado;
procedure IncorporarListadosExcel(ALibro: TdxSpreadSheet;
  var AFuentes: TFuentesExcelPersonalizado);
function ClaveCampoExcel(const AHoja, ACampo: string): string;
function LeerPersonalizacionExcel(const AUsuario, AInforme: string):
  TPersonalizacionExcel;
procedure EliminarPersonalizacionExcelLocal(const AUsuario, AInforme: string);
function ExistePersonalizacionExcelLocal(const AUsuario, AInforme: string):
  Boolean;
function SerializarPersonalizacionExcel(
  const AConfig: TPersonalizacionExcel): string;
function DeserializarPersonalizacionExcel(const AJson: string):
  TPersonalizacionExcel;
function OpcionesColumnasExcel(const AFuentes: TFuentesExcelPersonalizado):
  TArray<TOpcionColumnaExcel>;
function CompletarScriptListado(const ACodigo, ABase: string;
  const AFuentes: TFuentesExcelPersonalizado): string;
function ScriptBaseExcel: string; overload;
function ScriptBaseExcel(const AProcedimientos: TProcedimientosScriptExcel):
  string; overload;
function ScriptBaseDocumentoTabularExcel(const ACabecera, ALineas,
  AImpuestos, ATotales: TColumnasInformeTabular;
  const ACabeceraOrigen: string = 'Cabecera';
  const ALineasOrigen: string = 'Lineas';
  AIncluirEjemploProveedor: Boolean = False): string;
function ScriptBaseListadoExcel(ALibro: TdxSpreadSheet;
  const AFuentes: TFuentesExcelPersonalizado = nil): string;
function ComentarioFuentesExcel(const AFuentes: TFuentesExcelPersonalizado):
  string;
procedure CopiarLibro(AOrigen, ADestino: TdxSpreadSheet);
function PrepararSugerenciasExcel(AOwner: TComponent;
  AFirmas, ANombres: TStrings): TatPascalScripter;
procedure GenerarExcelPersonalizado(ADestino: TdxSpreadSheet;
  AOriginal: TStream; const AFuentes: TFuentesExcelPersonalizado;
  const AConfig: TPersonalizacionExcel; AAntesDeMostrar: TProc = nil;
  AModo: TModoExcelPersonalizado = mepAplicar;
  AConfigurarDepuracion: TProc<TatPascalScripter, TdxSpreadSheet> = nil;
  AAlEjecutarInstruccion: TNotifyEvent = nil;
  AFotos: TProveedorFotosPresentacion = nil;
  const ABuscador: TBuscadorEnlaceExcel = nil);
procedure EjecutarMacroExcel(ADestino: TdxSpreadSheet; const ACodigo: string;
  const AFuentes: TFuentesExcelPersonalizado = nil;
  AFotos: TProveedorFotosPresentacion = nil;
  const ABuscador: TBuscadorEnlaceExcel = nil);

implementation

uses
  inLibColeccionesScripter,
  System.JSON, System.NetEncoding, System.Variants,
  System.Hash, System.IOUtils, System.Rtti, System.TypInfo, System.StrUtils,
  Vcl.Graphics, cxGraphics, dxSpreadSheetStyles, dxSpreadSheetContainers,
  dxSpreadSheetGraphics, dxSpreadSheetTypes, dxSpreadSheetCoreFormulas,
  dxSpreadSheetClasses, dxSpreadSheetCoreStyles,
  atScript, Vcl.ScripterInit, dxSpreadSheetCore, dxHashUtils,
  inLibHojaCalculoIntf, inLibHojaCalculoDevEx,
  inLibFormatoDocumento, inLibHojaCalculoUtil, inLibIdiomaConsultoria,
  inLibEnlacesConsultoria;

{$M+}
type
  TAccesoCeldaExcel = class(TdxSpreadSheetCell);
  TAccesoHojaExcel = class(TdxSpreadSheetTableView);

  TCeldaOrigenExcel = class
  private
    FTipo: TdxSpreadSheetCellDataType;
    FColumna: Integer;
    FValor: Variant;
    FTexto: TdxSpreadSheetSharedString;
    FTextoConFormato: Boolean;
    FFormula: string;
    FFormato: string;
    FAlineacion: TdxSpreadSheetDataAlignHorz;
    FFondo, FColorTexto, FBordeSuperior, FBordeInferior: Integer;
    FNegrita: Boolean;
    FTamanoFuente: Integer;
    FError: TdxSpreadSheetFormulaErrorCode;
  public
    constructor Create(ACelda: TdxSpreadSheetCell);
    destructor Destroy; override;
    procedure CopiarEn(AHoja: TdxSpreadSheetTableView; AFila: Integer);
  end;

  TFilaInformeExcel = record
    Seccion: string;
    Registro: Integer;
  end;

  TExcelScript = class
  private
    FLibro: TdxSpreadSheet;
    FMotor: TatPascalScripter;
    FFuentes: TFuentesExcelPersonalizado;
    FFotos: TProveedorFotosPresentacion;
    FBuscador: TBuscadorEnlaceExcel;
    FEnlaces: TDictionary<string, Variant>;
    FColumnasOrigen: TObjectDictionary<string, TList<Variant>>;
    FDatosOrigen: TDictionary<TPoint, Variant>;
    FFormatosOrigen: TDictionary<TPoint, string>;
    FFilasOrigen: TObjectDictionary<Integer, TObjectList<TCeldaOrigenExcel>>;
    FHojaOrigen: TdxSpreadSheetTableView;
    FFilasInforme: TArray<TFilaInformeExcel>;
    FCamposInforme: TColumnasInformeTabular;
    FUltimaFilaOrigen: Integer;
    FUltimaColumnaOrigen: Integer;
    FRangosSecciones: array[TSeccionDocumentoExcel] of TRect;
    FHoja: TdxSpreadSheetTableView;
    FServicios: TServiciosHojaCalculo;
    FInstrucciones: Integer;
    FAvanceListado: TArray<Integer>;
    FIndiceListado: Integer;
    FAlEjecutarInstruccion: TNotifyEvent;
    FLineaError: Integer;
    FColumnaError: Integer;
    FMensajeError: string;
    procedure Seleccionar(AHoja: TdxSpreadSheetTableView);
    procedure ComprobarLimite(Sender: TObject);
    procedure ResolverCoordenadas(AMotor: TatVirtualMachine);
    procedure RegistrarColor(const ANombre: string);
    procedure RegistrarColores(AMotor: TatPascalScripter);
    procedure CapturarError(Sender: TObject; var AMensaje: string;
      ALinea, AColumna: Integer; var AMostrar: Boolean);
    function Celda(AFila, AColumna: Integer): TdxSpreadSheetCell;
    procedure PrepararFilasInforme;
    procedure AgregarCampoInforme(var AFuente: TFuenteExcelPersonalizado;
      const AColumna: TColumnaInformeTabular; AHoja: TdxSpreadSheetTableView);
    procedure GuardarDatosOrigen;
    procedure CopiarSeccionOrigen(ASeccion: TSeccionDocumentoExcel);
    function SeccionFilaOrigen(AFila: Integer): TSeccionDocumentoExcel;
    function RangoSeccionOrigen(const ASeccion: string): TRect;
    function BuscarCeldaOrigen(AFila, APosicion: Integer): TCeldaOrigenExcel;
    function BuscarColumnaOrigen(AFila, AColumna: Integer): TCeldaOrigenExcel;
    procedure LeerArticuloOrigen(const AFuente: TFuenteExcelPersonalizado;
      ARegistro: Integer; out AArticulo, ASku: string);
    function InsertarFoto300(const AArticulo, ASku, AInicio, AFin: string):
      Boolean;
    function LeerCampoOrigen(const AFuente, ACampo: string;
      ARegistro: Integer; AComoTexto: Boolean): Variant;
    function BuscarOrigen(const AOrigen, ACampoClave: string;
      AClave: Variant; const ACampoResultado, ACampoFiltro: string;
      AFiltro: Variant): Variant;
  public
    constructor Create(ALibro: TdxSpreadSheet;
      const AFuentes: TFuentesExcelPersonalizado;
      AFotos: TProveedorFotosPresentacion;
      const ABuscador: TBuscadorEnlaceExcel = nil);
    destructor Destroy; override;
  published
    function BuscarEn(const AOrigen, ACampoClave: string; AClave: Variant;
      const ACampoResultado: string): Variant;
    function BuscarEnFiltrado(const AOrigen, ACampoClave: string;
      AClave: Variant; const ACampoResultado, ACampoFiltro: string;
      AFiltro: Variant): Variant;
    function EnlazarRegistro(const AOrigen, ACampoClave: string;
      AClave: Variant): Variant;
    function EnlazarRegistroFiltrado(const AOrigen, ACampoClave: string;
      AClave: Variant; const ACampoFiltro: string; AFiltro: Variant): Variant;
    function CampoEnlazado(ARegistro: Variant; const ACampo: string): Variant;
    function NumeroRegistrosOrigen(const AFuente: string): Integer;
    function CampoOrigen(const AFuente, ACampo: string;
      ARegistro: Integer): Variant;
    function TextoCampoOrigen(const AFuente, ACampo: string;
      ARegistro: Integer): string;
    function DocumentoOrigen(const AFuente, ACampoSerie, ACampoNumero,
      ACampoFormato: string; ARegistro: Integer): string;
    function ReconstruirHoja(AIndice: Integer; const AHuella: string): Boolean;
    function ReconstruirHojaDinamica(AIndice, APrimeraFilaDetalle: Integer):
      Boolean;
    procedure CopiarDatosOrigen(AFila, AColumna, ACantidad: Integer);
    procedure PrepararReconstruccion;
    function CoincideListado(const AHoja, ACampos: string): Boolean;
    function PosicionCampoInforme(const ACampo: string): Integer;
    function HayCeldaOrigen(AFila, AColumna: Integer): Boolean;
    function SeccionInforme(AFila: Integer): string;
    function RegistroInforme(AFila: Integer): Integer;
    function CampoInforme(AColumna: Integer): string;
    function UltimaFilaOrigen: Integer;
    function UltimaColumnaOrigen: Integer;
    function EsFilaCabeceraOrigen(AFila: Integer): Boolean;
    function EsFilaTitulosOrigen(AFila: Integer): Boolean;
    function PrimeraFilaSeccionOrigen(const ASeccion: string): Integer;
    function UltimaFilaSeccionOrigen(const ASeccion: string): Integer;
    function CantidadCeldasOrigen(AFila: Integer): Integer;
    function ColumnaCeldaOrigen(AFila, APosicion: Integer): Integer;
    function FormulaCeldaOrigen(AFila, APosicion: Integer): string;
    function ValorCeldaOrigen(AFila, APosicion: Integer): Variant;
    function RestaurarCeldaEspecialOrigen(AFila, APosicion: Integer): Boolean;
    procedure EscribirValor(AFila, AColumna: Integer; AValor: Variant);
    procedure CopiarCabeceraOrigen;
    procedure CopiarTitulosLineasOrigen;
    procedure CopiarFilaOrigen(AFila: Integer);
    procedure CopiarImpuestosOrigen;
    procedure CopiarTotalesOrigen;
    function DatoOrigen(AFila, AColumna: Integer): Variant;
    function DatoListadoOrigen(AFila: Integer; const ACampo: string): Variant;
    function FormatoOrigen(AFila, AColumna: Integer): string;
    function EstiloOrigen(AFila, AColumna: Integer;
      const AAtributo: string): Variant;
    function RestaurarCeldaEspecialEnOrigen(AFila, AColumna: Integer): Boolean;
    procedure Alto(AFila, APixeles: Integer);
    procedure AlinearHorizontal(AFila, AColumna: Integer;
      const APosicion: string);
    procedure ColumnaVisible(AColumna: Integer; AVisible: Boolean);
    procedure ColumnaInforme(const AHoja, ACampo: string; AVisible: Boolean);
    procedure QuitarColumnasOcultas(const AHoja: string);
    procedure ColorTexto(AFila, AColumna, AColor: Integer);
    procedure AjustarTexto(AFila, AColumna: Integer; AActivar: Boolean);
    procedure BordeInferior(AFila, AColumna, AEstilo: Integer);
    procedure BordeSuperior(AFila, AColumna, AEstilo: Integer);
    procedure UsarHoja(const ANombre: string);
    function NumeroHojas: Integer;
    function UsarHojaPorIndice(AIndice: Integer): Boolean;
    function PrimeraFilaArticulos: Integer;
    function UltimaFilaArticulos: Integer;
    procedure NuevaHoja(const ANombre: string);
    function Leer(AFila, AColumna: Integer): Variant;
    function Referencia(AFila, AColumna: Integer): string;
    function LeerEn(const AReferencia: string): Variant;
    procedure Escribir(AFila, AColumna: Integer; AValor: Variant);
    procedure EscribirEn(const AReferencia: string; AValor: Variant);
    procedure Formula(AFila, AColumna: Integer; const ATexto: string);
    procedure FormulaEn(const AReferencia, ATexto: string);
    procedure Negrita(AFila, AColumna: Integer; AActivar: Boolean);
    procedure Fondo(AFila, AColumna, AColor: Integer);
    procedure Formato(AFila, AColumna: Integer; const AFormato: string);
    procedure TamanoFuente(AFila, AColumna, APuntos: Integer);
    procedure Alinear(AFila, AColumna: Integer; const APosicion: string);
    procedure Ancho(AColumna, APixeles: Integer);
    procedure Combinar(AFila, AColumna, AFilas, AColumnas: Integer);
    function InsertarImagen(AFila, AColumna: Integer; const ARuta: string;
      AAncho, AAlto: Integer): Boolean;
    procedure NegritaEn(const AReferencia: string;
      AActivar: Boolean);
    procedure TamanoFuenteEn(const AReferencia: string;
      APuntos: Integer);
    procedure FormatoEn(const AReferencia: string;
      const AFormato: string);
    procedure ColorTextoEn(const AReferencia: string;
      AColor: Integer);
    procedure FondoEn(const AReferencia: string;
      AColor: Integer);
    procedure AlinearEn(const AReferencia: string;
      const APosicion: string);
    procedure AlinearHorizontalEn(const AReferencia: string;
      const APosicion: string);
    procedure AjustarTextoEn(const AReferencia: string;
      AActivar: Boolean);
    procedure BordeInferiorEn(const AReferencia: string;
      AEstilo: Integer);
    procedure CombinarEn(const AReferencia: string;
      AFilas, AColumnas: Integer);
    procedure AnchoColumna(const AColumna: string; APixeles: Integer);
    procedure ColumnaVisibleEn(const AColumna: string; AVisible: Boolean);
    function InsertarImagenEn(const AReferencia, ARuta: string;
      AAncho, AAlto: Integer): Boolean;
    function IncluirFoto300(const AInicio, AFin: string): Boolean;
    function IncluirFoto300De(const AFuente: string; ARegistro: Integer;
      const AInicio, AFin: string): Boolean;
    function UltimaFila: Integer;
    function UltimaColumna: Integer;
  end;
{$M-}

const
  LimiteInstruccionesExcel = 2000000;

constructor EErrorPascalExcel.Create(ATipo: TTipoScriptExcel;
  ALinea, AColumna: Integer; const AMensaje: string);
begin
  FTipo := ATipo;
  FLinea := ALinea;
  FColumna := AColumna;
  inherited Create(AMensaje);
end;

function TPersonalizacionExcel.Activa: Boolean;
begin
  Result := (Length(Campos) > 0) or (Length(Plantilla) > 0) or
    (Trim(AlGenerar) <> '') or (Trim(Macro) <> '');
end;

function FuenteExcel(const AHoja: string; ADatos: TDataSet;
  const AColumnas: TColumnasInformeTabular;
  ASoloActual: Boolean): TFuenteExcelPersonalizado;
var
  oColumna: TColumnaInformeTabular;
begin
  Result := Default(TFuenteExcelPersonalizado);
  Result.Hoja := AHoja;
  Result.Datos := ADatos;
  Result.SoloActual := ASoloActual;
  Result.ColumnasExportadas := Copy(AColumnas);
  Result.Columnas := nil;
  if Assigned(ADatos) and ADatos.Active then
    for oColumna in AColumnas do
      if Assigned(ADatos.FindField(oColumna.Campo)) then
        Result.Columnas := Result.Columnas + [oColumna];
end;

function ColumnaDesdeCampo(ACampo: TField): TColumnaInformeTabular;
begin
  Result := ColumnaInforme(ACampo.FieldName, ACampo.DisplayLabel, 1);
  case ACampo.DataType of
    ftSmallint, ftInteger, ftWord, ftAutoInc, ftLargeint, ftLongWord,
    ftShortint, ftByte:
      begin
        Result.Numerica := True;
        Result.Formato := '%g';
      end;
    Data.DB.ftSingle, ftFloat, Data.DB.ftExtended, ftCurrency, ftBCD, ftFMTBcd:
      begin
        Result.Numerica := True;
        Result.Formato := '%n';
      end;
    ftDate: Result.FormatoExcel := 'dd/mm/yyyy';
    ftTime: Result.FormatoExcel := 'hh:mm:ss';
    ftDateTime, ftTimeStamp: Result.FormatoExcel := 'dd/mm/yyyy hh:mm:ss';
    ftBoolean: Result.FormatoExcel := 'General';
  end;
end;

function FuenteExcelDesdeDatos(const AHoja: string; ADatos: TDataSet;
  const APreferidas: TColumnasInformeTabular;
  ASoloActual: Boolean): TFuenteExcelPersonalizado;
const
  TiposExportables = [ftString, ftWideString, ftFixedChar, ftFixedWideChar,
    ftMemo, ftWideMemo, ftSmallint, ftInteger, ftWord, ftAutoInc, ftLargeint,
    ftLongWord, ftShortint, ftByte, Data.DB.ftSingle, ftFloat,
    Data.DB.ftExtended, ftCurrency, ftBCD, ftFMTBcd, ftBoolean, ftDate, ftTime,
    ftDateTime, ftTimeStamp, ftGuid];
var
  oCampo: TField;
  oPreferida, oColumna: TColumnaInformeTabular;
  oIncluidos: TStringList;
begin
  Result := FuenteExcel(AHoja, ADatos, nil, ASoloActual);
  Result.ColumnasExportadas := Copy(APreferidas);
  if Assigned(ADatos) and ADatos.Active then
  begin
    oIncluidos := TStringList.Create;
    try
      oIncluidos.Sorted := True;
      for oPreferida in APreferidas do
      begin
        oCampo := ADatos.FindField(oPreferida.Campo);
        if Assigned(oCampo) and (oCampo.DataType in TiposExportables) and
           (oIncluidos.IndexOf(oCampo.FieldName) < 0) then
        begin
          oColumna := ColumnaDesdeCampo(oCampo);
          oColumna.Titulo := oPreferida.Titulo;
          oColumna.Peso := oPreferida.Peso;
          if oPreferida.Formato <> '' then
            oColumna.Formato := oPreferida.Formato;
          if oPreferida.FormatoExcel <> '' then
            oColumna.FormatoExcel := oPreferida.FormatoExcel;
          Result.Columnas := Result.Columnas + [oColumna];
          oIncluidos.Add(oCampo.FieldName);
        end;
      end;
      for oCampo in ADatos.Fields do
        if (oCampo.DataType in TiposExportables) and
           (oIncluidos.IndexOf(oCampo.FieldName) < 0) then
          Result.Columnas := Result.Columnas + [ColumnaDesdeCampo(oCampo)];
    finally
      oIncluidos.Free;
    end;
  end;
end;

procedure IncorporarListadosExcel(ALibro: TdxSpreadSheet;
  var AFuentes: TFuentesExcelPersonalizado);
var
  i, j, iFuente: Integer;
  oListado: TListadoExcel;
  oFuente: TFuenteExcelPersonalizado;
  oHoja: TdxSpreadSheetTableView;
  oCelda: TdxSpreadSheetCell;
  sTitulo: string;
begin
  for i := 0 to ALibro.ComponentCount - 1 do
    if ALibro.Components[i] is TListadoExcel then
    begin
      oListado := TListadoExcel(ALibro.Components[i]);
      oHoja := ALibro.GetSheetByName(oListado.Hoja) as TdxSpreadSheetTableView;
      if Assigned(oHoja) and (oListado.Titulos.Count > 0) then
      begin
        // Conservar los alias de FastReport de los formatos ya guardados.
        iFuente := -1;
        for j := 0 to High(AFuentes) do
          if Assigned(oListado.Datos) and
            (AFuentes[j].Datos = oListado.Datos) and
            not Assigned(AFuentes[j].Listado) then
          begin
            iFuente := j;
            Break;
          end;
        if iFuente < 0 then
        begin
          oFuente := FuenteExcelDesdeDatos(oListado.Hoja, oListado.Datos);
          AFuentes := AFuentes + [oFuente];
          iFuente := High(AFuentes);
        end;
        AFuentes[iFuente].Listado := oListado;
        SetLength(AFuentes[iFuente].ColumnasExportadas,
          Length(oListado.Campos));
        for j := 0 to High(oListado.Campos) do
        begin
          sTitulo := '';
          oCelda := oHoja.Cells[oListado.Titulos.First, j];
          if Assigned(oCelda) then
            sTitulo := oCelda.AsString;
          if SameText(oListado.Campos[j], 'FOTO') and (sTitulo = '') then
            sTitulo := TextoConsultoria('Foto');
          AFuentes[iFuente].ColumnasExportadas[j] :=
            ColumnaInforme(oListado.Campos[j], sTitulo, 1);
        end;
      end;
    end;
end;

function ClaveCampoExcel(const AHoja, ACampo: string): string;
begin
  Result := AHoja + '.' + ACampo;
end;

function RutaPersonalizacion(const AUsuario, AInforme: string): string;
var
  sBase: string;
begin
  sBase := GetEnvironmentVariable('LOCALAPPDATA');
  if sBase = '' then
    sBase := TPath.GetHomePath;
  Result := TPath.Combine(TPath.Combine(sBase, 'ViraCash\Excel'),
    THashSHA2.GetHashString(AUsuario + #0 + AInforme) + '.json');
end;

function LeerPersonalizacionExcel(const AUsuario, AInforme: string):
  TPersonalizacionExcel;
var
  sRuta: string;
begin
  Result := Default(TPersonalizacionExcel);
  sRuta := RutaPersonalizacion(AUsuario, AInforme);
  if TFile.Exists(sRuta) then
    Result := DeserializarPersonalizacionExcel(
      TFile.ReadAllText(sRuta, TEncoding.UTF8));
end;

function ExistePersonalizacionExcelLocal(const AUsuario, AInforme: string):
  Boolean;
begin
  Result := TFile.Exists(RutaPersonalizacion(AUsuario, AInforme));
end;

procedure EliminarPersonalizacionExcelLocal(const AUsuario, AInforme: string);
begin
  TFile.Delete(RutaPersonalizacion(AUsuario, AInforme));
end;

function DeserializarPersonalizacionExcel(const AJson: string):
  TPersonalizacionExcel;
var
  oRaiz: TJSONObject;
  oCampos: TJSONArray;
  oCampo: TJSONValue;
begin
  Result := Default(TPersonalizacionExcel);
  oRaiz := TJSONObject.ParseJSONValue(AJson, False, True) as TJSONObject;
  try
    oCampos := oRaiz.GetValue<TJSONArray>('campos');
    for oCampo in oCampos do
      Result.Campos := Result.Campos + [oCampo.Value];
    Result.NombrePlantilla := oRaiz.GetValue<string>('nombre');
    Result.ConservarOriginal :=
      oRaiz.GetValue<Boolean>('conservarOriginal', False);
    Result.Plantilla := TNetEncoding.Base64.DecodeStringToBytes(
      oRaiz.GetValue<string>('plantilla'));
    Result.AlGenerar := oRaiz.GetValue<string>('alGenerar');
    Result.Macro := oRaiz.GetValue<string>('macro');
  finally
    oRaiz.Free;
  end;
end;

function SerializarPersonalizacionExcel(
  const AConfig: TPersonalizacionExcel): string;
var
  sCampo: string;
  oRaiz: TJSONObject;
  oCampos: TJSONArray;
begin
  oRaiz := TJSONObject.Create;
  try
    oCampos := TJSONArray.Create;
    oRaiz.AddPair('campos', oCampos);
    for sCampo in AConfig.Campos do
      oCampos.Add(sCampo);
    oRaiz.AddPair('nombre', AConfig.NombrePlantilla);
    oRaiz.AddPair('conservarOriginal',
      TJSONBool.Create(AConfig.ConservarOriginal));
    oRaiz.AddPair('plantilla',
      TNetEncoding.Base64.EncodeBytesToString(AConfig.Plantilla));
    oRaiz.AddPair('alGenerar', AConfig.AlGenerar);
    oRaiz.AddPair('macro', AConfig.Macro);
    Result := oRaiz.ToJSON;
  finally
    oRaiz.Free;
  end;
end;

constructor TExcelScript.Create(ALibro: TdxSpreadSheet;
  const AFuentes: TFuentesExcelPersonalizado;
  AFotos: TProveedorFotosPresentacion;
  const ABuscador: TBuscadorEnlaceExcel);
begin
  inherited Create;
  FLibro := ALibro;
  // Los campos que añade el script solo pertenecen a esta ejecución.
  FFuentes := Copy(AFuentes);
  FFotos := AFotos;
  FBuscador := ABuscador;
  FColumnasOrigen := TObjectDictionary<string, TList<Variant>>.Create(
    [doOwnsValues]);
  FInstrucciones := LimiteInstruccionesExcel;
  Seleccionar(FLibro.ActiveSheetAsTable);
end;

destructor TExcelScript.Destroy;
begin
  FColumnasOrigen.Free;
  FDatosOrigen.Free;
  FFormatosOrigen.Free;
  FEnlaces.Free;
  FFilasOrigen.Free;
  inherited;
end;

procedure TExcelScript.LeerArticuloOrigen(
  const AFuente: TFuenteExcelPersonalizado; ARegistro: Integer;
  out AArticulo, ASku: string);

  procedure Leer(ADatos: TDataSet);
  var
    oMarca: TBookmark;
  begin
    if Assigned(ADatos) and ADatos.Active and not ADatos.IsEmpty then
      if AFuente.SoloActual or ADatos.IsUniDirectional then
      begin
        if ARegistro = 1 then
          FFotos.LeerArtSkuDeDataSet(ADatos, AArticulo, ASku);
      end
      else if ADatos.State = dsBrowse then
      begin
        oMarca := ADatos.Bookmark;
        ADatos.DisableControls;
        try
          ADatos.First;
          if (ADatos.MoveBy(ARegistro - 1) = ARegistro - 1) and
            not ADatos.Eof then
            FFotos.LeerArtSkuDeDataSet(ADatos, AArticulo, ASku);
        finally
          try
            if ADatos.BookmarkValid(oMarca) then
              ADatos.Bookmark := oMarca;
          finally
            ADatos.EnableControls;
          end;
        end;
      end;
  end;

begin
  AArticulo := '';
  ASku := '';
  if Assigned(FFotos) and (ARegistro >= 1) then
  begin
    Leer(AFuente.DatosOrigen);
    if (AArticulo = '') and (AFuente.Datos <> AFuente.DatosOrigen) then
      Leer(AFuente.Datos);
  end;
end;

function TExcelScript.LeerCampoOrigen(const AFuente, ACampo: string;
  ARegistro: Integer; AComoTexto: Boolean): Variant;
var
  oFuente: TFuenteExcelPersonalizado;
  oDatos: TDataSet;
  oCampo: TField;
  oValores: TList<Variant>;
  oMarca: TBookmark;
  sClave: string;
begin
  sClave := UpperCase(ClaveCampoExcel(AFuente, ACampo)) +
    Chr(Ord(AComoTexto));
  if not FColumnasOrigen.TryGetValue(sClave, oValores) then
  begin
    oDatos := nil;
    oCampo := nil;
    for oFuente in FFuentes do
      if SameText(oFuente.Hoja, AFuente) then
      begin
        oDatos := oFuente.DatosOrigen;
        if Assigned(oDatos) and oDatos.Active then
          oCampo := oDatos.FindField(ACampo);
        if not Assigned(oCampo) then
        begin
          oDatos := oFuente.Datos;
          if Assigned(oDatos) and oDatos.Active then
            oCampo := oDatos.FindField(ACampo);
        end;
        Break;
      end;
    if not Assigned(oCampo) then
      raise EArgumentException.CreateFmt(TextoConsultoria('No existe el campo %s en %s.'),
        [ACampo, AFuente]);
    oValores := TList<Variant>.Create;
    try
      oMarca := oDatos.Bookmark;
      oDatos.DisableControls;
      try
        if not oFuente.SoloActual then
          oDatos.First;
        while not oDatos.Eof do
        begin
          if AComoTexto then
            oValores.Add(oCampo.AsString)
          else
            oValores.Add(oCampo.Value);
          if oFuente.SoloActual then
            Break;
          oDatos.Next;
        end;
      finally
        try
          if not oFuente.SoloActual and oDatos.BookmarkValid(oMarca) then
            oDatos.Bookmark := oMarca;
        finally
          oDatos.EnableControls;
        end;
      end;
      FColumnasOrigen.Add(sClave, oValores);
    except
      oValores.Free;
      raise;
    end;
  end;
  if (ARegistro < 1) or (ARegistro > oValores.Count) then
    raise EArgumentOutOfRangeException.CreateFmt(
      TextoConsultoria('No existe el registro %d en %s.'), [ARegistro, AFuente]);
  Result := oValores[ARegistro - 1];
end;

function TExcelScript.BuscarEn(const AOrigen, ACampoClave: string;
  AClave: Variant; const ACampoResultado: string): Variant;
begin
  Result := BuscarEnFiltrado(AOrigen, ACampoClave, AClave, ACampoResultado,
    '', Null);
end;

function TExcelScript.BuscarEnFiltrado(const AOrigen, ACampoClave: string;
  AClave: Variant; const ACampoResultado, ACampoFiltro: string;
  AFiltro: Variant): Variant;
begin
  if Trim(ACampoResultado) = '' then
    raise EArgumentException.Create(TextoConsultoria(
      'Indica el campo que quieres leer.'));
  Result := BuscarOrigen(AOrigen, ACampoClave, AClave, ACampoResultado,
    ACampoFiltro, AFiltro);
end;

function TExcelScript.EnlazarRegistro(const AOrigen, ACampoClave: string;
  AClave: Variant): Variant;
begin
  Result := EnlazarRegistroFiltrado(AOrigen, ACampoClave, AClave, '', Null);
end;

function TExcelScript.EnlazarRegistroFiltrado(const AOrigen,
  ACampoClave: string; AClave: Variant; const ACampoFiltro: string;
  AFiltro: Variant): Variant;
begin
  Result := BuscarOrigen(AOrigen, ACampoClave, AClave, '', ACampoFiltro,
    AFiltro);
end;

function TExcelScript.CampoEnlazado(ARegistro: Variant;
  const ACampo: string): Variant;
begin
  Result := LeerCampoEnlazado(ARegistro, ACampo);
end;

function TExcelScript.BuscarOrigen(const AOrigen, ACampoClave: string;
  AClave: Variant; const ACampoResultado, ACampoFiltro: string;
  AFiltro: Variant): Variant;
var
  bGuardar: Boolean;
  sCache, sParte: string;
begin
  if not Assigned(FBuscador) then
    raise EInvalidOperation.Create(TextoConsultoria(
      'La consulta de otras tablas o vistas no está disponible.'));
  Result := Null;
  if not (VarIsNull(AClave) or VarIsEmpty(AClave)) then
  begin
    // Las claves de texto pueden repetirse en muchas filas del informe.
    bGuardar := VarIsStr(AClave) and ((ACampoFiltro = '') or VarIsStr(AFiltro));
    if bGuardar then
    begin
      if not Assigned(FEnlaces) then
        FEnlaces := TDictionary<string, Variant>.Create;
      sCache := '';
      for sParte in TArray<string>.Create(AOrigen, ACampoClave,
        ACampoResultado, ACampoFiltro, VarToStr(AClave), VarToStr(AFiltro)) do
        sCache := sCache + IntToStr(Length(sParte)) + ':' + sParte;
    end;
    if not bGuardar or not FEnlaces.TryGetValue(sCache, Result) then
    begin
      Result := FBuscador(AOrigen, ACampoClave, ACampoResultado, ACampoFiltro,
        AClave, AFiltro);
      if bGuardar then
        FEnlaces.Add(sCache, Result);
    end;
  end;
end;

function TExcelScript.NumeroRegistrosOrigen(const AFuente: string): Integer;
var
  oFuente: TFuenteExcelPersonalizado;
  oDatos: TDataSet;
  oMarca: TBookmark;
  bSoloActual, bAlPrincipio, bAlFinal: Boolean;
begin
  oDatos := nil;
  bSoloActual := False;
  for oFuente in FFuentes do
    if SameText(oFuente.Hoja, AFuente) then
    begin
      oDatos := oFuente.DatosOrigen;
      if not Assigned(oDatos) or not oDatos.Active then
        oDatos := oFuente.Datos;
      bSoloActual := oFuente.SoloActual;
      Break;
    end;
  if not Assigned(oDatos) or not oDatos.Active then
    raise EArgumentException.CreateFmt(
      TextoConsultoria('No está disponible la fuente de Excel %s.'), [AFuente]);

  Result := 0;
  if not oDatos.IsEmpty then
    if bSoloActual then
      Result := Ord(not oDatos.Eof)
    else
    begin
      oMarca := oDatos.Bookmark;
      bAlPrincipio := oDatos.Bof;
      bAlFinal := oDatos.Eof;
      oDatos.DisableControls;
      try
        oDatos.First;
        while not oDatos.Eof do
        begin
          Inc(Result);
          oDatos.Next;
        end;
      finally
        try
          if oDatos.BookmarkValid(oMarca) then
          begin
            oDatos.Bookmark := oMarca;
            if bAlFinal then
              oDatos.Next
            else if bAlPrincipio then
              oDatos.Prior;
          end;
        finally
          oDatos.EnableControls;
        end;
      end;
    end;
end;

function TExcelScript.CampoOrigen(const AFuente, ACampo: string;
  ARegistro: Integer): Variant;
begin
  Result := LeerCampoOrigen(AFuente, ACampo, ARegistro, False);
end;

function TExcelScript.TextoCampoOrigen(const AFuente, ACampo: string;
  ARegistro: Integer): string;
begin
  Result := VarToStr(LeerCampoOrigen(AFuente, ACampo, ARegistro, True));
end;

function TExcelScript.DocumentoOrigen(const AFuente, ACampoSerie, ACampoNumero,
  ACampoFormato: string; ARegistro: Integer): string;
var
  sFormato: string;
begin
  sFormato := '';
  if ACampoFormato <> '' then
    sFormato := TextoCampoOrigen(AFuente, ACampoFormato, ARegistro);
  Result := FormatearDocumento(sFormato,
    TextoCampoOrigen(AFuente, ACampoSerie, ARegistro),
    TextoCampoOrigen(AFuente, ACampoNumero, ARegistro));
end;

procedure RecorrerCeldasExcel(AHoja: TdxSpreadSheetTableView;
  const AVisitar: TProc<TdxSpreadSheetCell>; ATopeFila: Integer = MaxInt);
var
  oFila: TdxSpreadSheetTableItem;
  oCelda: TdxSpreadSheetCell;
begin
  oFila := AHoja.Rows.First;
  while Assigned(oFila) and (oFila.Index < ATopeFila) do
  begin
    oCelda := TdxSpreadSheetTableRow(oFila).FirstCell;
    while Assigned(oCelda) do
    begin
      AVisitar(oCelda);
      oCelda := oCelda.Next;
    end;
    oFila := oFila.Next;
  end;
end;

function TextoFormulaExcel(ACelda: TdxSpreadSheetCell): string;
begin
  Result := ACelda.AsFormula.AsText;
  if not Result.StartsWith('=') then
    Result := '=' + Result;
end;

constructor TCeldaOrigenExcel.Create(ACelda: TdxSpreadSheetCell);
begin
  inherited Create;
  FColumna := ACelda.ColumnIndex;
  FTipo := ACelda.DataType;
  FFormato := ACelda.Style.DataFormat.FormatCode;
  FAlineacion := ACelda.Style.AlignHorz;
  FFondo := Integer(ACelda.Style.Brush.BackgroundColor);
  FColorTexto := ACelda.Style.Font.Color;
  FNegrita := fsBold in ACelda.Style.Font.Style;
  FTamanoFuente := ACelda.Style.Font.Size;
  FBordeSuperior := Ord(ACelda.Style.Borders[bTop].Style);
  FBordeInferior := Ord(ACelda.Style.Borders[bBottom].Style);
  case FTipo of
    cdtString:
      begin
        FValor := ACelda.AsString;
        FTexto := ACelda.AsSharedString;
        FTextoConFormato := TAccesoCeldaExcel(ACelda).IsValueFormattedString;
        FTexto.AddRef;
      end;
    cdtFormula:
      FFormula := TextoFormulaExcel(ACelda);
    cdtError:
      FError := ACelda.AsError;
    cdtFloat:
      FValor := ACelda.AsFloat;
  else
    FValor := ACelda.AsVariant;
  end;
end;

destructor TCeldaOrigenExcel.Destroy;
begin
  if Assigned(FTexto) then
    FTexto.Release;
  inherited;
end;

procedure TCeldaOrigenExcel.CopiarEn(AHoja: TdxSpreadSheetTableView;
  AFila: Integer);
var
  oCelda: TdxSpreadSheetCell;
begin
  oCelda := AHoja.CreateCell(AFila, FColumna);
  case FTipo of
    cdtString:
      oCelda.AsSharedString := FTexto;
    cdtFormula:
      oCelda.SetText(FFormula, True);
    cdtError:
      oCelda.AsError := FError;
  else
    oCelda.AsVariant := FValor;
  end;
end;

procedure TExcelScript.PrepararReconstruccion;
var
  eSeccion: TSeccionDocumentoExcel;
begin
  if Assigned(FHoja) then
  begin
    FreeAndNil(FFilasOrigen);
    FHojaOrigen := FHoja;
    FUltimaFilaOrigen := FHoja.Dimensions.Bottom + 1;
    FUltimaColumnaOrigen := FHoja.Dimensions.Right + 1;
    FFilasOrigen :=
      TObjectDictionary<Integer, TObjectList<TCeldaOrigenExcel>>.Create(
        [doOwnsValues]);
    for eSeccion := sdeTitulosLineas to High(TSeccionDocumentoExcel) do
      FRangosSecciones[eSeccion] := RangoSeccionDocumentoExcel(FHoja,
        eSeccion);
    PrepararFilasInforme;
    FHoja.BeginUpdate;
    try
      RecorrerCeldasExcel(FHoja,
        procedure(ACelda: TdxSpreadSheetCell)
        var
          oFila: TObjectList<TCeldaOrigenExcel>;
          rFormula: TRect;
        begin
          if not ACelda.IsEmpty and
            (TAccesoCeldaExcel(ACelda).IsPartOfArrayFormula(rFormula) =
              afpNone) then
          begin
            if not FFilasOrigen.TryGetValue(ACelda.RowIndex, oFila) then
            begin
              oFila := TObjectList<TCeldaOrigenExcel>.Create;
              FFilasOrigen.Add(ACelda.RowIndex, oFila);
            end;
            oFila.Add(TCeldaOrigenExcel.Create(ACelda));
            ACelda.Clear;
          end;
        end);
    finally
      FHoja.EndUpdate;
    end;
  end;
end;

procedure TExcelScript.PrepararFilasInforme;
var
  oFuente: TFuenteExcelPersonalizado;
  oListado: TListadoExcel;
  i, iFila, iFuente: Integer;

  procedure Marcar(AF: Integer; const ASeccion: string; ARegistro: Integer = 0);
  begin
    if (AF >= 0) and (AF < Length(FFilasInforme)) then
    begin
      FFilasInforme[AF].Seccion := ASeccion;
      FFilasInforme[AF].Registro := ARegistro;
    end;
  end;

begin
  FFilasInforme := nil;
  FCamposInforme := nil;
  FIndiceListado := -1;
  for iFuente := 0 to High(FFuentes) do
  begin
    oFuente := FFuentes[iFuente];
    oListado := oFuente.Listado;
    if Assigned(oListado) and SameText(oListado.Hoja, FHoja.Caption) then
    begin
      FIndiceListado := iFuente;
      if oListado.Titulos.Count > 0 then
        FRangosSecciones[sdeTitulosListado] := Rect(0,
          oListado.Titulos.First, FUltimaColumnaOrigen - 1,
          oListado.Titulos.First);
      FCamposInforme := oFuente.ColumnasExportadas;
      SetLength(FFilasInforme, FUltimaFilaOrigen);
      for i := 0 to oListado.Filas.Count - 1 do
        Marcar(oListado.Filas[i], 'Detalle', i + 1);
      for iFila in oListado.Titulos do
        Marcar(iFila, 'Titulos');
      for iFila in oListado.Subtotales do
        Marcar(iFila, 'Subtotal');
      for iFila in oListado.Totales do
        Marcar(iFila, 'Totales');
      Break;
    end;
  end;
end;

function IndiceCampoListado(const AFuente: TFuenteExcelPersonalizado;
  const ACampo: string): Integer;
var
  i: Integer;
begin
  Result := -1;
  if ACampo <> '' then
    for i := 0 to High(AFuente.ColumnasExportadas) do
      if SameText(AFuente.ColumnasExportadas[i].Campo, ACampo) then
      begin
        Result := i;
        Break;
      end;
end;

function TExcelScript.CoincideListado(const AHoja, ACampos: string): Boolean;
begin
  // Las posiciones del formato guardado corresponden al diseño original,
  // antes de añadir los campos elegidos o retirar las columnas ocultas.
  Result := (FHoja = FHojaOrigen) and (FIndiceListado >= 0) and
    SameText(FHoja.Caption, AHoja) and
    SameText(string.Join('|', FFuentes[FIndiceListado].Listado.Campos),
      ACampos);
end;

function TExcelScript.PosicionCampoInforme(const ACampo: string): Integer;
begin
  Result := 0;
  if (FHoja = FHojaOrigen) and (FIndiceListado >= 0) then
    Result := IndiceCampoListado(FFuentes[FIndiceListado], ACampo) + 1;
end;

function TExcelScript.HayCeldaOrigen(AFila, AColumna: Integer): Boolean;
begin
  Result := Assigned(BuscarColumnaOrigen(AFila, AColumna));
end;

function TExcelScript.SeccionInforme(AFila: Integer): string;
begin
  Result := '';
  if (AFila > 0) and (AFila <= FUltimaFilaOrigen) and
    (FHoja = FHojaOrigen) then
  begin
    if AFila <= Length(FFilasInforme) then
      Result := FFilasInforme[AFila - 1].Seccion;
    if Result = '' then
      case SeccionFilaOrigen(AFila - 1) of
        sdeImpuestos: Result := 'Impuestos';
        sdeSubtotal: Result := 'Subtotal';
        sdeTotales: Result := 'Totales';
        sdeArticulos: Result := 'Detalle';
      else
        if EsFilaTitulosOrigen(AFila) then
          Result := 'Titulos'
        else
          Result := 'Cabecera';
      end;
  end;
end;

function TExcelScript.RegistroInforme(AFila: Integer): Integer;
begin
  Result := 0;
  if (FHoja = FHojaOrigen) and (AFila > 0) and
    (AFila <= Length(FFilasInforme)) then
  begin
    // El detalle por campos no necesita recorrer la fila por posiciones.
    CantidadCeldasOrigen(AFila);
    Result := FFilasInforme[AFila - 1].Registro;
  end;
end;

function TExcelScript.CampoInforme(AColumna: Integer): string;
begin
  Result := '';
  if (FHoja = FHojaOrigen) and (AColumna > 0) and
    (AColumna <= Length(FCamposInforme)) then
    Result := FCamposInforme[AColumna - 1].Campo;
end;

function TExcelScript.SeccionFilaOrigen(
  AFila: Integer): TSeccionDocumentoExcel;
var
  eSeccion: TSeccionDocumentoExcel;
  rSeccion: TRect;
begin
  Result := sdeSinMarcar;
  for eSeccion := sdeTitulosLineas to sdeTotales do
  begin
    rSeccion := FRangosSecciones[eSeccion];
    if (AFila >= rSeccion.Top) and (AFila <= rSeccion.Bottom) then
      Exit(eSeccion);
  end;
end;

function TExcelScript.UltimaFilaOrigen: Integer;
begin
  Result := FUltimaFilaOrigen;
end;

function TExcelScript.UltimaColumnaOrigen: Integer;
begin
  Result := FUltimaColumnaOrigen;
end;

function TExcelScript.EsFilaCabeceraOrigen(AFila: Integer): Boolean;
begin
  Result := Assigned(FFilasOrigen) and (FHoja = FHojaOrigen) and
    FFilasOrigen.ContainsKey(AFila - 1) and
    (SeccionFilaOrigen(AFila - 1) = sdeSinMarcar);
end;

function TExcelScript.EsFilaTitulosOrigen(AFila: Integer): Boolean;
begin
  Result := (AFila > 0) and
    (((FHoja = FHojaOrigen) and (AFila <= Length(FFilasInforme)) and
      (FFilasInforme[AFila - 1].Seccion = 'Titulos')) or
     (AFila = UltimaFilaSeccionOrigen('TitulosListado')) or
     (AFila = UltimaFilaSeccionOrigen('TitulosLineas')));
end;

function TExcelScript.RangoSeccionOrigen(const ASeccion: string): TRect;
begin
  if not Assigned(FFilasOrigen) or (FHoja <> FHojaOrigen) then
    Result := Rect(0, -1, 0, -1)
  else if SameText(ASeccion, 'TitulosLineas') then
    Result := FRangosSecciones[sdeTitulosLineas]
  else if SameText(ASeccion, 'Impuestos') then
    Result := FRangosSecciones[sdeImpuestos]
  else if SameText(ASeccion, 'Subtotal') then
    Result := FRangosSecciones[sdeSubtotal]
  else if SameText(ASeccion, 'Totales') then
    Result := FRangosSecciones[sdeTotales]
  else if SameText(ASeccion, 'DatosCabecera') then
    Result := FRangosSecciones[sdeDatosCabecera]
  else if SameText(ASeccion, 'DatosImpuestos') then
    Result := FRangosSecciones[sdeDatosImpuestos]
  else if SameText(ASeccion, 'DatosTotales') then
    Result := FRangosSecciones[sdeDatosTotales]
  else if SameText(ASeccion, 'TitulosListado') then
    Result := FRangosSecciones[sdeTitulosListado]
  else if SameText(ASeccion, 'DetalleListado') then
    Result := FRangosSecciones[sdeDetalleListado]
  else
    raise EArgumentException.CreateFmt(
      TextoConsultoria('No existe la sección %s.'), [ASeccion]);
end;

function TExcelScript.PrimeraFilaSeccionOrigen(const ASeccion: string): Integer;
begin
  Result := RangoSeccionOrigen(ASeccion).Top + 1;
end;

function TExcelScript.UltimaFilaSeccionOrigen(const ASeccion: string): Integer;
begin
  Result := RangoSeccionOrigen(ASeccion).Bottom + 1;
end;

function TExcelScript.CantidadCeldasOrigen(AFila: Integer): Integer;
var
  oFila: TObjectList<TCeldaOrigenExcel>;
begin
  Result := 0;
  if Assigned(FFilasOrigen) and (FHoja = FHojaOrigen) and
    FFilasOrigen.TryGetValue(AFila - 1, oFila) then
  begin
    Result := oFila.Count;
    // Un listado grande puede superar el límite aun sin bucles indebidos.
    // Dar margen por cada celda al avanzar, solo una vez por fila y fuente.
    // Releer filas o preparar otra vez la misma hoja no renueva el margen.
    if (FIndiceListado >= 0) and (FIndiceListado < Length(FAvanceListado)) and
      (AFila > FAvanceListado[FIndiceListado]) then
    begin
      FAvanceListado[FIndiceListado] := AFila;
      Inc(FInstrucciones, 256 * Result);
      if FInstrucciones > LimiteInstruccionesExcel then
        FInstrucciones := LimiteInstruccionesExcel;
    end;
  end;
end;

function TExcelScript.BuscarCeldaOrigen(
  AFila, APosicion: Integer): TCeldaOrigenExcel;
var
  oFila: TObjectList<TCeldaOrigenExcel>;
begin
  if not Assigned(FFilasOrigen) or (FHoja <> FHojaOrigen) or
    not FFilasOrigen.TryGetValue(AFila - 1, oFila) or
    (APosicion < 1) or (APosicion > oFila.Count) then
    raise EArgumentOutOfRangeException.Create(
      TextoConsultoria('La celda no existe en la fila de origen.'));
  Result := oFila[APosicion - 1];
end;

function TExcelScript.ColumnaCeldaOrigen(AFila, APosicion: Integer): Integer;
begin
  Result := BuscarCeldaOrigen(AFila, APosicion).FColumna + 1;
end;

function TExcelScript.FormulaCeldaOrigen(AFila, APosicion: Integer): string;
begin
  Result := BuscarCeldaOrigen(AFila, APosicion).FFormula;
end;

function TExcelScript.ValorCeldaOrigen(AFila, APosicion: Integer): Variant;
begin
  Result := BuscarCeldaOrigen(AFila, APosicion).FValor;
end;

function TExcelScript.RestaurarCeldaEspecialOrigen(
  AFila, APosicion: Integer): Boolean;
var
  oCelda: TCeldaOrigenExcel;
begin
  oCelda := BuscarCeldaOrigen(AFila, APosicion);
  Result := (oCelda.FTipo = cdtError) or oCelda.FTextoConFormato;
  if Result then
    oCelda.CopiarEn(FHoja, AFila - 1);
end;

procedure TExcelScript.EscribirValor(AFila, AColumna: Integer; AValor: Variant);
var
  oCelda: TdxSpreadSheetCell;
begin
  oCelda := Celda(AFila, AColumna);
  if not Assigned(oCelda) then
    oCelda := FHoja.CreateCell(AFila - 1, AColumna - 1);
  if VarIsStr(AValor) then
    oCelda.AsSharedString := TAccesoHojaExcel(FHoja).StringTable.Add(
      VarToStr(AValor))
  else
    oCelda.AsVariant := AValor;
end;

procedure TExcelScript.CopiarFilaOrigen(AFila: Integer);
var
  oFila: TObjectList<TCeldaOrigenExcel>;
  oCelda: TCeldaOrigenExcel;
begin
  if Assigned(FFilasOrigen) and (FHoja = FHojaOrigen) and
    (AFila > 0) and FFilasOrigen.TryGetValue(AFila - 1, oFila) then
  begin
    FHoja.BeginUpdate;
    try
      for oCelda in oFila do
        oCelda.CopiarEn(FHoja, AFila - 1);
    finally
      FHoja.EndUpdate;
    end;
  end;
end;

procedure TExcelScript.CopiarSeccionOrigen(ASeccion: TSeccionDocumentoExcel);
var
  iFila: Integer;
begin
  if Assigned(FFilasOrigen) and (FHoja = FHojaOrigen) then
  begin
    FHoja.BeginUpdate;
    try
      for iFila in FFilasOrigen.Keys do
        if SeccionFilaOrigen(iFila) = ASeccion then
          CopiarFilaOrigen(iFila + 1);
    finally
      FHoja.EndUpdate;
    end;
  end;
end;

procedure TExcelScript.CopiarCabeceraOrigen;
begin
  CopiarSeccionOrigen(sdeSinMarcar);
end;

procedure TExcelScript.CopiarTitulosLineasOrigen;
begin
  CopiarSeccionOrigen(sdeTitulosLineas);
end;

procedure TExcelScript.CopiarImpuestosOrigen;
begin
  CopiarSeccionOrigen(sdeImpuestos);
end;

procedure TExcelScript.CopiarTotalesOrigen;
begin
  CopiarSeccionOrigen(sdeSubtotal);
  CopiarSeccionOrigen(sdeTotales);
end;

function HuellaDisenoExcel(AHoja: TdxSpreadSheetTableView): string;
var
  oPartes: TStringBuilder;
  oCombinada: TdxSpreadSheetMergedCell;
  r: TRect;
begin
  oPartes := TStringBuilder.Create;
  try
    r := AHoja.Dimensions;
    oPartes.AppendFormat('%d,%d,%d,%d', [r.Left, r.Top, r.Right, r.Bottom]);
    oCombinada := AHoja.MergedCells.First;
    while Assigned(oCombinada) do
    begin
      r := oCombinada.Area;
      oPartes.AppendFormat('|M%d,%d,%d,%d',
        [r.Left, r.Top, r.Right, r.Bottom]);
      oCombinada := oCombinada.Next;
    end;
    RecorrerCeldasExcel(AHoja,
      procedure(ACelda: TdxSpreadSheetCell)
      var
        sFormula: string;
      begin
        if ACelda.IsFormula then
        begin
          sFormula := TextoFormulaExcel(ACelda);
          oPartes.AppendFormat('|F%d,%d,%d:%s', [ACelda.RowIndex,
            ACelda.ColumnIndex, Length(sFormula), sFormula]);
        end;
      end);
    Result := THashSHA2.GetHashString(oPartes.ToString);
  finally
    oPartes.Free;
  end;
end;

procedure TExcelScript.GuardarDatosOrigen;
begin
  FDatosOrigen := TDictionary<TPoint, Variant>.Create;
  FFormatosOrigen := TDictionary<TPoint, string>.Create;
  RecorrerCeldasExcel(FHoja,
    procedure(ACelda: TdxSpreadSheetCell)
    begin
      if not ACelda.IsFormula and ACelda.HasValue then
      begin
        FDatosOrigen.Add(Point(ACelda.ColumnIndex, ACelda.RowIndex),
          ACelda.AsVariant);
        FFormatosOrigen.Add(Point(ACelda.ColumnIndex, ACelda.RowIndex),
          ACelda.Style.DataFormat.FormatCode);
      end;
    end);
  FHoja.ClearCells(FHoja.Dimensions, [ccoValues]);
  FHoja.MergedCells.Clear;
end;

function TExcelScript.ReconstruirHoja(AIndice: Integer;
  const AHuella: string): Boolean;
begin
  FreeAndNil(FDatosOrigen);
  FreeAndNil(FFormatosOrigen);
  Result := UsarHojaPorIndice(AIndice) and
    SameText(HuellaDisenoExcel(FHoja), AHuella);
  if Result then
    GuardarDatosOrigen;
end;

function TExcelScript.ReconstruirHojaDinamica(AIndice,
  APrimeraFilaDetalle: Integer): Boolean;
var
  r: TRect;
  oFila: TdxSpreadSheetTableItem;
begin
  FreeAndNil(FDatosOrigen);
  FreeAndNil(FFormatosOrigen);
  Result := UsarHojaPorIndice(AIndice);
  if Result then
  begin
    Celda(APrimeraFilaDetalle, 1);
    r := FHoja.Dimensions;
    r.Top := APrimeraFilaDetalle - 1;
    GuardarDatosOrigen;
    if r.Bottom >= r.Top then
      FHoja.ClearCells(r, [ccoStyles]);
    oFila := FHoja.Rows.First;
    while Assigned(oFila) do
    begin
      if (oFila.Index >= r.Top) and not oFila.DefaultSize then
        oFila.DefaultSize := True;
      oFila := oFila.Next;
    end;
  end;
end;

procedure TExcelScript.CopiarDatosOrigen(AFila, AColumna, ACantidad: Integer);
var
  iColumna: Integer;
  vDato: Variant;
begin
  Celda(AFila, AColumna);
  if (ACantidad < 1) or (ACantidad > 16385 - AColumna) then
    raise EArgumentOutOfRangeException.Create(TextoConsultoria('Rango fuera de la hoja.'));
  if Assigned(FDatosOrigen) then
    for iColumna := AColumna - 1 to AColumna + ACantidad - 2 do
      if FDatosOrigen.TryGetValue(Point(iColumna, AFila - 1), vDato) then
        FHoja.CreateCell(AFila - 1, iColumna).AsVariant := vDato;
end;

function TExcelScript.BuscarColumnaOrigen(
  AFila, AColumna: Integer): TCeldaOrigenExcel;
var
  oFila: TObjectList<TCeldaOrigenExcel>;
  oCelda: TCeldaOrigenExcel;
begin
  Result := nil;
  if Assigned(FFilasOrigen) and (FHoja = FHojaOrigen) and
    FFilasOrigen.TryGetValue(AFila - 1, oFila) then
    for oCelda in oFila do
      if oCelda.FColumna = AColumna - 1 then
        Exit(oCelda);
end;

function TExcelScript.DatoOrigen(AFila, AColumna: Integer): Variant;
var
  oCelda: TCeldaOrigenExcel;
begin
  Result := Null;
  oCelda := BuscarColumnaOrigen(AFila, AColumna);
  if Assigned(oCelda) then
    Result := oCelda.FValor
  else if Assigned(FDatosOrigen) then
    if not FDatosOrigen.TryGetValue(Point(AColumna - 1, AFila - 1), Result) then
      Result := Null;
end;

function TExcelScript.DatoListadoOrigen(AFila: Integer;
  const ACampo: string): Variant;
var
  oFuente: TFuenteExcelPersonalizado;
  iColumna: Integer;
begin
  Result := Null;
  if Assigned(FHojaOrigen) and (FHoja = FHojaOrigen) then
    for oFuente in FFuentes do
      if (Assigned(oFuente.Listado) and
        SameText(oFuente.Listado.Hoja, FHojaOrigen.Caption)) or
        ((oFuente.HojaExportada <> '') and
        SameText(oFuente.HojaExportada, FHojaOrigen.Caption)) then
      begin
        iColumna := IndiceCampoListado(oFuente, ACampo);
        if iColumna >= 0 then
        begin
          Result := DatoOrigen(AFila, iColumna + 1);
          Break;
        end;
      end;
end;

function TExcelScript.FormatoOrigen(AFila, AColumna: Integer): string;
var
  oCelda: TCeldaOrigenExcel;
begin
  Result := '#,##0.######';
  oCelda := BuscarColumnaOrigen(AFila, AColumna);
  if Assigned(oCelda) then
  begin
    if oCelda.FFormato <> '' then
      Result := oCelda.FFormato;
  end
  else if Assigned(FFormatosOrigen) then
    if not FFormatosOrigen.TryGetValue(Point(AColumna - 1, AFila - 1),
      Result) or (Result = '') then
      Result := '#,##0.######';
end;

function TExcelScript.EstiloOrigen(AFila, AColumna: Integer;
  const AAtributo: string): Variant;
var
  oCelda: TCeldaOrigenExcel;
begin
  Result := Null;
  oCelda := BuscarColumnaOrigen(AFila, AColumna);
  if Assigned(oCelda) then
  begin
    if SameText(AAtributo, 'fondo') then
      Result := oCelda.FFondo
    else if SameText(AAtributo, 'colorTexto') then
      Result := oCelda.FColorTexto
    else if SameText(AAtributo, 'tamanoFuente') then
      Result := oCelda.FTamanoFuente
    else if SameText(AAtributo, 'negrita') then
      Result := oCelda.FNegrita
    else if SameText(AAtributo, 'bordeSuperior') then
      Result := oCelda.FBordeSuperior
    else if SameText(AAtributo, 'bordeInferior') then
      Result := oCelda.FBordeInferior
    else if SameText(AAtributo, 'alineacion') then
      case oCelda.FAlineacion of
        ssahLeft: Result := 'izquierda';
        ssahCenter: Result := 'centro';
        ssahRight: Result := 'derecha';
      else
        Result := '';
      end
    else
      raise EArgumentException.CreateFmt(TextoConsultoria(
        'El atributo de formato %s no existe.'), [AAtributo]);
  end;
end;

function TExcelScript.RestaurarCeldaEspecialEnOrigen(
  AFila, AColumna: Integer): Boolean;
var
  oCelda: TCeldaOrigenExcel;
begin
  oCelda := BuscarColumnaOrigen(AFila, AColumna);
  Result := Assigned(oCelda) and ((oCelda.FTipo in [cdtFormula, cdtError]) or
    oCelda.FTextoConFormato);
  if Result then
    oCelda.CopiarEn(FHoja, AFila - 1);
end;

procedure TExcelScript.Alto(AFila, APixeles: Integer);
begin
  Celda(AFila, 1);
  if not Assigned(FHoja.Rows[AFila - 1]) then
    FHoja.Rows.CreateItem(AFila - 1);
  FHoja.Rows[AFila - 1].Size := APixeles;
end;

procedure TExcelScript.AlinearHorizontal(AFila, AColumna: Integer;
  const APosicion: string);
var
  oAlineacion: TdxSpreadSheetDataAlignHorz;
  oCelda: TCeldaOrigenExcel;
begin
  Celda(AFila, AColumna);
  if SameText(APosicion, 'izquierda') then
    oAlineacion := ssahLeft
  else if SameText(APosicion, 'centro') then
    oAlineacion := ssahCenter
  else if SameText(APosicion, 'derecha') then
    oAlineacion := ssahRight
  else if SameText(APosicion, 'origen') then
  begin
    oCelda := BuscarColumnaOrigen(AFila, AColumna);
    if not Assigned(oCelda) then
      Exit;
    oAlineacion := oCelda.FAlineacion;
  end
  else
    raise EArgumentException.Create(TextoConsultoria('Usa izquierda, centro o derecha.'));
  FHoja.CreateCell(AFila - 1, AColumna - 1).Style.AlignHorz := oAlineacion;
end;

procedure TExcelScript.ColumnaVisible(AColumna: Integer; AVisible: Boolean);
begin
  Celda(1, AColumna);
  if not Assigned(FHoja.Columns[AColumna - 1]) then
    FHoja.Columns.CreateItem(AColumna - 1);
  FHoja.Columns[AColumna - 1].Visible := AVisible;
end;

procedure TExcelScript.AgregarCampoInforme(
  var AFuente: TFuenteExcelPersonalizado;
  const AColumna: TColumnaInformeTabular; AHoja: TdxSpreadSheetTableView);
var
  oListado: TListadoExcel;
  oServicios: TServiciosHojaCalculo;
  oDatos: TDataSet;
  oCampo: TField;
  oModelo: TdxSpreadSheetCell;
  oMarca: TBookmark;
  i, iColumna, iFila: Integer;
  bFin, bInicio: Boolean;
begin
  oListado := AFuente.Listado;
  oDatos := oListado.Datos;
  oCampo := oDatos.FieldByName(AColumna.Campo);
  oServicios := CrearServiciosHojaCalculoDevExTabla(AHoja);
  iColumna := AHoja.Dimensions.Right + 1;
  if iColumna < Length(oListado.Campos) then
    iColumna := Length(oListado.Campos);
  SetLength(AFuente.ColumnasExportadas, iColumna + 1);
  AFuente.ColumnasExportadas[iColumna] := AColumna;
  for iFila in oListado.Titulos do
  begin
    oServicios.Escritor.Escribir(iFila, iColumna, AColumna.Titulo);
    oModelo := AHoja.Cells[iFila, 0];
    if Assigned(oModelo) then
      AHoja.Cells[iFila, iColumna].StyleHandle := oModelo.StyleHandle;
    oServicios.Formateador.Negrita(iFila, iColumna);
  end;
  oServicios.Formateador.AnchoColumna(iColumna, 150);
  oMarca := oDatos.Bookmark;
  bFin := oDatos.Eof;
  bInicio := oDatos.Bof;
  oDatos.DisableControls;
  try
    oDatos.First;
    for i := 0 to oListado.Filas.Count - 1 do
    begin
      if oDatos.Eof then
        raise EInvalidOperation.Create(TextoConsultoria(
          'Han cambiado las filas del informe. Vuelve a generarlo.'));
      iFila := oListado.Filas[i];
      if iFila >= 0 then
        EscribirValorInformeExcel(oServicios, iFila, iColumna,
          oCampo, AColumna, nil);
      oDatos.Next;
    end;
    if not oDatos.Eof then
      raise EInvalidOperation.Create(TextoConsultoria(
        'Han cambiado las filas del informe. Vuelve a generarlo.'));
  finally
    try
      if oDatos.BookmarkValid(oMarca) then
      begin
        oDatos.Bookmark := oMarca;
        if bFin then
          oDatos.Next
        else if bInicio then
          oDatos.Prior;
      end;
    finally
      oDatos.EnableControls;
    end;
  end;
end;

procedure TExcelScript.ColumnaInforme(const AHoja, ACampo: string;
  AVisible: Boolean);
var
  oFuente: TFuenteExcelPersonalizado;
  oHoja: TdxSpreadSheetTableView;
  oColumna: TColumnaInformeTabular;
  oFoto: TdxSpreadSheetPictureContainer;
  i, iColumna, iFuente: Integer;
begin
  // Las variantes de un mismo informe pueden omitir una hoja o la foto.
  for iFuente := 0 to High(FFuentes) do
    if Assigned(FFuentes[iFuente].Listado) and
      SameText(FFuentes[iFuente].Listado.Hoja, AHoja) then
    begin
      oFuente := FFuentes[iFuente];
      oHoja := FLibro.GetSheetByName(AHoja) as TdxSpreadSheetTableView;
      iColumna := IndiceCampoListado(oFuente, ACampo);
      if Assigned(oHoja) and (iColumna >= 0) and not AVisible then
      begin
        // Ocultar una columna no oculta sus imágenes flotantes.
        if SameText(ACampo, 'FOTO') then
          for i := oHoja.Containers.Count - 1 downto 0 do
            if oHoja.Containers[i] is TdxSpreadSheetPictureContainer then
            begin
              oFoto := TdxSpreadSheetPictureContainer(oHoja.Containers[i]);
              if Assigned(oFoto.AnchorPoint1.Cell) and
                (oFoto.AnchorPoint1.Cell.ColumnIndex = iColumna) then
                oFoto.Free;
            end;
        oHoja.Columns.CreateItem(iColumna).Visible := False;
      end
      else if Assigned(oHoja) and (iColumna < 0) and AVisible and
        Assigned(oFuente.Listado.Datos) and oFuente.Listado.Datos.Active and
        (oFuente.Listado.Filas.Count > 0) then
        for oColumna in oFuente.Columnas do
          if SameText(oColumna.Campo, ACampo) then
          begin
            AgregarCampoInforme(FFuentes[iFuente], oColumna, oHoja);
            Break;
          end;
      Break;
    end;
end;

procedure TExcelScript.QuitarColumnasOcultas(const AHoja: string);
var
  oHoja: TdxSpreadSheetTableView;
  i: Integer;
begin
  oHoja := FLibro.GetSheetByName(AHoja) as TdxSpreadSheetTableView;
  if Assigned(oHoja) then
    for i := oHoja.Dimensions.Right downto 0 do
      if Assigned(oHoja.Columns[i]) and not oHoja.Columns[i].Visible then
        oHoja.DeleteColumns(i, 1);
end;

procedure TExcelScript.ColorTexto(AFila, AColumna, AColor: Integer);
begin
  Celda(AFila, AColumna);
  FHoja.CreateCell(AFila - 1, AColumna - 1).Style.Font.Color := AColor;
end;

procedure TExcelScript.AjustarTexto(AFila, AColumna: Integer;
  AActivar: Boolean);
begin
  Celda(AFila, AColumna);
  FHoja.CreateCell(AFila - 1, AColumna - 1).Style.WordWrap := AActivar;
end;

procedure TExcelScript.BordeInferior(AFila, AColumna, AEstilo: Integer);
begin
  Celda(AFila, AColumna);
  if (AEstilo < Ord(Low(TdxSpreadSheetCellBorderStyle))) or
    (AEstilo > Ord(High(TdxSpreadSheetCellBorderStyle))) then
    raise EArgumentOutOfRangeException.Create(TextoConsultoria('Estilo de borde desconocido.'));
  FHoja.CreateCell(AFila - 1, AColumna - 1).Style.Borders[bBottom].Style :=
    TdxSpreadSheetCellBorderStyle(AEstilo);
end;

procedure TExcelScript.BordeSuperior(AFila, AColumna, AEstilo: Integer);
begin
  Celda(AFila, AColumna);
  if (AEstilo < Ord(Low(TdxSpreadSheetCellBorderStyle))) or
    (AEstilo > Ord(High(TdxSpreadSheetCellBorderStyle))) then
    raise EArgumentOutOfRangeException.Create(TextoConsultoria(
      'Estilo de borde desconocido.'));
  FHoja.CreateCell(AFila - 1, AColumna - 1).Style.Borders[bTop].Style :=
    TdxSpreadSheetCellBorderStyle(AEstilo);
end;

procedure TExcelScript.ComprobarLimite(Sender: TObject);
begin
  Dec(FInstrucciones);
  if FInstrucciones < 0 then
    raise EInvalidOpException.Create(TextoConsultoria('La macro superó el límite de ejecución.'));
  if Assigned(FAlEjecutarInstruccion) then
    FAlEjecutarInstruccion(Sender);
end;

procedure TExcelScript.CapturarError(Sender: TObject; var AMensaje: string;
  ALinea, AColumna: Integer; var AMostrar: Boolean);
begin
  FLineaError := ALinea;
  FColumnaError := AColumna;
  FMensajeError := AMensaje;
end;

procedure TExcelScript.Seleccionar(AHoja: TdxSpreadSheetTableView);
begin
  FHoja := AHoja;
  FLibro.ActiveSheet := FHoja;
  FServicios := CrearServiciosHojaCalculoDevExTabla(FHoja);
end;

procedure TExcelScript.UsarHoja(const ANombre: string);
var
  oHoja: TdxSpreadSheetCustomView;
begin
  oHoja := FLibro.GetSheetByName(ANombre);
  if not (oHoja is TdxSpreadSheetTableView) then
    raise EArgumentException.CreateFmt(TextoConsultoria('No existe la hoja %s.'), [ANombre]);
  Seleccionar(TdxSpreadSheetTableView(oHoja));
end;

function TExcelScript.NumeroHojas: Integer;
begin
  Result := FLibro.SheetCount;
end;

function TExcelScript.PrimeraFilaArticulos: Integer;
begin
  Result := RangoFilasArticulosExcel(FHoja).Top + 1;
end;

function TExcelScript.UltimaFilaArticulos: Integer;
begin
  Result := RangoFilasArticulosExcel(FHoja).Bottom + 1;
end;

function TExcelScript.UsarHojaPorIndice(AIndice: Integer): Boolean;
begin
  Result := (AIndice >= 1) and (AIndice <= FLibro.SheetCount) and
    (FLibro.Sheets[AIndice - 1] is TdxSpreadSheetTableView);
  if Result then
    Seleccionar(TdxSpreadSheetTableView(FLibro.Sheets[AIndice - 1]));
end;

procedure TExcelScript.NuevaHoja(const ANombre: string);
begin
  if FLibro.GetSheetByName(ANombre) <> nil then
    UsarHoja(ANombre)
  else
    Seleccionar(FLibro.AddSheet(ANombre, TdxSpreadSheetTableView)
      as TdxSpreadSheetTableView);
end;

function TExcelScript.Celda(AFila, AColumna: Integer): TdxSpreadSheetCell;
begin
  if (AFila < 1) or (AFila > 1048576) or
     (AColumna < 1) or (AColumna > 16384) then
    raise EArgumentOutOfRangeException.Create(TextoConsultoria('Celda fuera de la hoja.'));
  Result := FHoja.Cells[AFila - 1, AColumna - 1];
end;

procedure InterpretarCoordenadas(const AReferencia: string;
  out AFila, AColumna: Integer);
begin
  if not LeerReferenciaA1(AReferencia, AFila, AColumna) then
    raise EArgumentException.CreateFmt(
      TextoConsultoria('Coordenadas de Excel no válidas: %s. Indica una celda como B14.'),
      [AReferencia]);
end;

procedure TExcelScript.RegistrarColor(const ANombre: string);
var
  iColor: Longint;
begin
  if IdentToColor(ANombre, iColor) then
    FMotor.AddConstant(ANombre, iColor);
end;

procedure TExcelScript.RegistrarColores(AMotor: TatPascalScripter);
begin
  FMotor := AMotor;
  try
    GetColorValues(RegistrarColor);
  finally
    FMotor := nil;
  end;
end;

procedure TExcelScript.ResolverCoordenadas(AMotor: TatVirtualMachine);
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AMotor.GetInputArgAsWideString(0), iFila, iColumna);
  AMotor.ReturnOutputArg(ReferenciaCelda(iFila - 1, iColumna - 1));
end;

function TExcelScript.Referencia(AFila, AColumna: Integer): string;
begin
  Celda(AFila, AColumna);
  Result := ReferenciaCelda(AFila - 1, AColumna - 1);
end;

function TExcelScript.LeerEn(const AReferencia: string): Variant;
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AReferencia, iFila, iColumna);
  Result := Leer(iFila, iColumna);
end;

procedure TExcelScript.EscribirEn(const AReferencia: string; AValor: Variant);
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AReferencia, iFila, iColumna);
  Escribir(iFila, iColumna, AValor);
end;

procedure TExcelScript.FormulaEn(const AReferencia, ATexto: string);
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AReferencia, iFila, iColumna);
  Formula(iFila, iColumna, ATexto);
end;

procedure TExcelScript.NegritaEn(const AReferencia: string;
  AActivar: Boolean);
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AReferencia, iFila, iColumna);
  Negrita(iFila, iColumna, AActivar);
end;

procedure TExcelScript.TamanoFuenteEn(const AReferencia: string;
  APuntos: Integer);
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AReferencia, iFila, iColumna);
  TamanoFuente(iFila, iColumna, APuntos);
end;

procedure TExcelScript.FormatoEn(const AReferencia: string;
  const AFormato: string);
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AReferencia, iFila, iColumna);
  Formato(iFila, iColumna, AFormato);
end;

procedure TExcelScript.ColorTextoEn(const AReferencia: string;
  AColor: Integer);
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AReferencia, iFila, iColumna);
  ColorTexto(iFila, iColumna, AColor);
end;

procedure TExcelScript.FondoEn(const AReferencia: string;
  AColor: Integer);
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AReferencia, iFila, iColumna);
  Fondo(iFila, iColumna, AColor);
end;

procedure TExcelScript.AlinearEn(const AReferencia: string;
  const APosicion: string);
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AReferencia, iFila, iColumna);
  Alinear(iFila, iColumna, APosicion);
end;

procedure TExcelScript.AlinearHorizontalEn(const AReferencia: string;
  const APosicion: string);
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AReferencia, iFila, iColumna);
  AlinearHorizontal(iFila, iColumna, APosicion);
end;

procedure TExcelScript.AjustarTextoEn(const AReferencia: string;
  AActivar: Boolean);
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AReferencia, iFila, iColumna);
  AjustarTexto(iFila, iColumna, AActivar);
end;

procedure TExcelScript.BordeInferiorEn(const AReferencia: string;
  AEstilo: Integer);
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AReferencia, iFila, iColumna);
  BordeInferior(iFila, iColumna, AEstilo);
end;

procedure TExcelScript.CombinarEn(const AReferencia: string;
  AFilas, AColumnas: Integer);
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AReferencia, iFila, iColumna);
  Combinar(iFila, iColumna, AFilas, AColumnas);
end;

function IndiceColumnaExcel(const AColumna: string): Integer;
var
  sColumna: string;
  iFila: Integer;
begin
  sColumna := Trim(AColumna);
  if not LeerReferenciaA1(sColumna + '1', iFila, Result) or
    not SameText(sColumna, ColumnaALetras(Result - 1)) then
    raise EArgumentException.CreateFmt(
      TextoConsultoria('Columna de Excel no válida: %s. Indica una columna como A o AB.'),
      [AColumna]);
end;

procedure TExcelScript.AnchoColumna(const AColumna: string; APixeles: Integer);
begin
  Ancho(IndiceColumnaExcel(AColumna), APixeles);
end;

procedure TExcelScript.ColumnaVisibleEn(const AColumna: string;
  AVisible: Boolean);
begin
  ColumnaVisible(IndiceColumnaExcel(AColumna), AVisible);
end;

function TExcelScript.InsertarImagenEn(const AReferencia, ARuta: string;
  AAncho, AAlto: Integer): Boolean;
var
  iFila, iColumna: Integer;
begin
  InterpretarCoordenadas(AReferencia, iFila, iColumna);
  Result := InsertarImagen(iFila, iColumna, ARuta, AAncho, AAlto);
end;

function TExcelScript.InsertarFoto300(
  const AArticulo, ASku, AInicio, AFin: string): Boolean;
var
  pInicio, pFin: TPoint;
  oInfo: TFotoInfo;
begin
  InterpretarCoordenadas(AInicio, pInicio.Y, pInicio.X);
  InterpretarCoordenadas(AFin, pFin.Y, pFin.X);
  if (pInicio.X > pFin.X) or (pInicio.Y > pFin.Y) then
    raise EArgumentOutOfRangeException.Create(
      TextoConsultoria('Rango fuera de la hoja.'));
  Result := False;
  if Assigned(FFotos) and (AArticulo <> '') then
  begin
    oInfo := FFotos.Resolver(AArticulo, ASku);
    Result := TEscritorHojaCalculoDevEx.InsertarImagenEnRangoDx(FHoja,
      Point(pInicio.X - 1, pInicio.Y - 1), Point(pFin.X - 1, pFin.Y - 1),
      FFotos.RutaFoto(oInfo, frPx300));
  end;
end;

function TExcelScript.IncluirFoto300(const AInicio, AFin: string): Boolean;
var
  oFuente: TFuenteExcelPersonalizado;
  sArticulo, sSku: string;
begin
  sArticulo := '';
  sSku := '';
  for oFuente in FFuentes do
  begin
    LeerArticuloOrigen(oFuente, 1, sArticulo, sSku);
    if sArticulo <> '' then
      Break;
  end;
  Result := InsertarFoto300(sArticulo, sSku, AInicio, AFin);
end;

function TExcelScript.IncluirFoto300De(const AFuente: string;
  ARegistro: Integer; const AInicio, AFin: string): Boolean;
var
  oFuente: TFuenteExcelPersonalizado;
  sArticulo, sSku: string;
begin
  sArticulo := '';
  sSku := '';
  for oFuente in FFuentes do
    if SameText(oFuente.Hoja, AFuente) then
    begin
      LeerArticuloOrigen(oFuente, ARegistro, sArticulo, sSku);
      Break;
    end;
  Result := InsertarFoto300(sArticulo, sSku, AInicio, AFin);
end;

function TExcelScript.Leer(AFila, AColumna: Integer): Variant;
var
  oCelda: TdxSpreadSheetCell;
begin
  Result := Null;
  oCelda := Celda(AFila, AColumna);
  if Assigned(oCelda) then
    Result := oCelda.AsVariant;
end;

procedure TExcelScript.Escribir(AFila, AColumna: Integer; AValor: Variant);
begin
  Celda(AFila, AColumna);
  FServicios.Escritor.Escribir(AFila - 1, AColumna - 1, AValor);
end;

procedure TExcelScript.Formula(AFila, AColumna: Integer; const ATexto: string);
begin
  Celda(AFila, AColumna);
  FServicios.Escritor.EscribirFormula(AFila - 1, AColumna - 1, ATexto);
end;

procedure TExcelScript.Negrita(AFila, AColumna: Integer; AActivar: Boolean);
var
  oFuente: TdxSpreadSheetCellFont;
begin
  Celda(AFila, AColumna);
  oFuente := FHoja.CreateCell(AFila - 1, AColumna - 1).Style.Font;
  if AActivar then
    oFuente.Style := oFuente.Style + [fsBold]
  else
    oFuente.Style := oFuente.Style - [fsBold];
end;

procedure TExcelScript.Fondo(AFila, AColumna, AColor: Integer);
begin
  Celda(AFila, AColumna);
  FServicios.Formateador.FondoCelda(AFila - 1, AColumna - 1, AColor);
end;

procedure TExcelScript.Formato(AFila, AColumna: Integer;
  const AFormato: string);
begin
  Celda(AFila, AColumna);
  FServicios.Formateador.AplicarFormato(AFila - 1, AColumna - 1, AFormato);
end;

procedure TExcelScript.TamanoFuente(AFila, AColumna, APuntos: Integer);
begin
  Celda(AFila, AColumna);
  FServicios.Formateador.TamanoFuente(AFila - 1, AColumna - 1, APuntos);
end;

procedure TExcelScript.Alinear(AFila, AColumna: Integer;
  const APosicion: string);
var
  oAlineacion: TAlineacionCelda;
begin
  Celda(AFila, AColumna);
  if SameText(APosicion, 'izquierda') then
    oAlineacion := acIzquierda
  else if SameText(APosicion, 'centro') then
    oAlineacion := acCentro
  else if SameText(APosicion, 'derecha') then
    oAlineacion := acDerecha
  else
    raise EArgumentException.Create(TextoConsultoria('Usa izquierda, centro o derecha.'));
  FServicios.Formateador.Alinear(AFila - 1, AColumna - 1, oAlineacion);
end;

procedure TExcelScript.Ancho(AColumna, APixeles: Integer);
begin
  Celda(1, AColumna);
  if FHoja.Columns[AColumna - 1] = nil then
    FHoja.Columns.CreateItem(AColumna - 1);
  FServicios.Formateador.AnchoColumna(AColumna - 1, APixeles);
end;

procedure TExcelScript.Combinar(AFila, AColumna, AFilas, AColumnas: Integer);
begin
  Celda(AFila, AColumna);
  if (AFilas < 1) or (AFilas > 1048577 - AFila) or
     (AColumnas < 1) or (AColumnas > 16385 - AColumna) then
    raise EArgumentOutOfRangeException.Create(TextoConsultoria('Rango fuera de la hoja.'));
  FServicios.Escritor.Combinar(AFila - 1, AColumna - 1, AFilas, AColumnas);
end;

function TExcelScript.UltimaFila: Integer;
begin
  Result := FHoja.Dimensions.Bottom + 1;
end;

function TExcelScript.UltimaColumna: Integer;
begin
  Result := FHoja.Dimensions.Right + 1;
end;

function TExcelScript.InsertarImagen(AFila, AColumna: Integer;
  const ARuta: string; AAncho, AAlto: Integer): Boolean;
var
  oImagenes: IImagenesHojaCalculo;
begin
  Celda(AFila, AColumna);
  Result := Supports(FServicios.Escritor, IImagenesHojaCalculo, oImagenes) and
    oImagenes.InsertarImagen(AFila - 1, AColumna - 1, ARuta, AAncho, AAlto);
end;

procedure RegistrarTipoExcel(AMotor: TatPascalScripter);
begin
  AMotor.LibOptions.UseScriptFiles := False;
  AMotor.DefineClassByRTTI(TExcelScript, '', [mvPublished]);
end;

function PrepararSugerenciasExcel(AOwner: TComponent;
  AFirmas, ANombres: TStrings): TatPascalScripter;
const
  Expresion = ObjetoExcelPascal + '.';
  Codigo = 'begin' + sLineBreak + '  ' + Expresion + sLineBreak + 'end.';
var
  oMotor: TatPascalScripter;
  oConsulta: TScripterCodeInsight;
  oMiembros: TStringList;
  oMiembro: TObject;
  sNombre: string;
  i, iSugerido: Integer;
begin
  oMotor := TMotorPascalViraCash.Create(AOwner);
  try
    RegistrarTipoExcel(oMotor);
    oMotor.DefineProp(ObjetoExcelPascal, atScript.tkClass, nil, nil,
      TExcelScript);
    oConsulta := TScripterCodeInsight.Create(oMotor.CurrentScript, Codigo);
    try
      oMiembros := oConsulta.GetCodeCompletion(
        Pos(Expresion, Codigo) + Length(Expresion), iSugerido);
      try
        for i := 0 to oMiembros.Count - 1 do
        begin
          oMiembro := oMiembros.Objects[i];
          sNombre := '';
          if oMiembro is TatProperty then
            sNombre := TatProperty(oMiembro).Name
          else if (oMiembro is TatMethod) and
            not TatMethod(oMiembro).IsClassMethod and
            not SameText(TatMethod(oMiembro).Name, 'Free') then
            sNombre := TatMethod(oMiembro).Name;
          if sNombre <> '' then
          begin
            AFirmas.Add(oMiembros[i]);
            ANombres.Add(sNombre);
          end;
        end;
      finally
        oMiembros.Free;
      end;
    finally
      oConsulta.Free;
    end;
    Result := oMotor;
  except
    oMotor.Free;
    raise;
  end;
end;

procedure ProcesarScript(ALibro: TdxSpreadSheet; const ACodigo: string;
  ATipo: TTipoScriptExcel; AEjecutar: Boolean;
  const AFuentes: TFuentesExcelPersonalizado;
  AFotos: TProveedorFotosPresentacion;
  AConfigurarDepuracion: TProc<TatPascalScripter, TdxSpreadSheet> = nil;
  AAlEjecutarInstruccion: TNotifyEvent = nil;
  const ABuscador: TBuscadorEnlaceExcel = nil);
var
  oMotor: TatPascalScripter;
  oExcel: TExcelScript;
  bActualizarAlFinal: Boolean;
begin
  if Trim(ACodigo) <> '' then
  begin
    oExcel := TExcelScript.Create(ALibro, AFuentes, AFotos, ABuscador);
    try
      if ATipo = tseAlGenerar then
        SetLength(oExcel.FAvanceListado, Length(AFuentes));
      oExcel.FAlEjecutarInstruccion := AAlEjecutarInstruccion;
      oMotor := TMotorPascalViraCash.Create(nil);
      try
        try
          RegistrarTipoExcel(oMotor);
          oMotor.AddObject(ObjetoExcelPascal, oExcel);
          oExcel.RegistrarColores(oMotor);
          oMotor.DefineMethod('Coordenadas', 1, atScript.tkString, nil,
            oExcel.ResolverCoordenadas);
          oMotor.OnCompileError := oExcel.CapturarError;
          oMotor.OnRuntimeError := oExcel.CapturarError;
          oMotor.SourceCode.Text := ACodigo;
          oMotor.Compile;
          if AEjecutar then
          begin
            oMotor.CallExecHookEvent := True;
            oMotor.OnExecHook := oExcel.ComprobarLimite;
            if Assigned(AConfigurarDepuracion) then
              AConfigurarDepuracion(oMotor, ALibro);
            bActualizarAlFinal := (ATipo = tseAlGenerar) and
              not Assigned(AConfigurarDepuracion) and
              not Assigned(AAlEjecutarInstruccion);
            if bActualizarAlFinal then
              ALibro.BeginUpdate;
            try
              oMotor.Execute;
            finally
              if bActualizarAlFinal then
                ALibro.EndUpdate;
            end;
          end;
        except
          on E: Exception do
          begin
            if (oExcel.FLineaError <= 0) and Assigned(oMotor.CurrentScript)
            then
            begin
              oExcel.FLineaError := oMotor.LastExceptionLine;
              oExcel.FColumnaError := oMotor.LastExceptionCol;
            end;
            if oExcel.FMensajeError = '' then
              oExcel.FMensajeError := E.Message;
            raise EErrorPascalExcel.Create(ATipo, oExcel.FLineaError,
              oExcel.FColumnaError, oExcel.FMensajeError);
          end;
        end;
      finally
        oMotor.Free;
      end;
    finally
      oExcel.Free;
    end;
  end;
end;

const
  FormatoTitulos = '''
    procedure FormatearTitulo(Fila, Columna, ColumnaModelo: Integer);
    var
      Fondo: Variant;
      Alineacion: string;
    begin
      // Cambia aquí el formato de los títulos o toma otra columna como modelo.
      Fondo := Excel.EstiloOrigen(Fila, ColumnaModelo, 'fondo');
      if not VarIsNull(Fondo) then
      begin
        Excel.Fondo(Fila, Columna, Fondo);
        Excel.ColorTexto(Fila, Columna,
          Excel.EstiloOrigen(Fila, ColumnaModelo, 'colorTexto'));
        Excel.Negrita(Fila, Columna,
          Excel.EstiloOrigen(Fila, ColumnaModelo, 'negrita'));
        Alineacion := Excel.EstiloOrigen(Fila, ColumnaModelo, 'alineacion');
        if Alineacion <> '' then
          Excel.AlinearHorizontal(Fila, Columna, Alineacion);
        Excel.BordeSuperior(Fila, Columna,
          Excel.EstiloOrigen(Fila, ColumnaModelo, 'bordeSuperior'));
        Excel.BordeInferior(Fila, Columna,
          Excel.EstiloOrigen(Fila, ColumnaModelo, 'bordeInferior'));
      end;
    end;
    ''';
  CodigoImpuestosOrigen =
    'procedure EscribirImpuestos;' + sLineBreak +
    'var' + sLineBreak +
    '  Fila, Primera: Integer;' + sLineBreak +
    'begin' + sLineBreak +
    '  Primera := Excel.PrimeraFilaSeccionOrigen(''Impuestos'');' +
      sLineBreak +
    '  if Primera > 0 then' + sLineBreak +
    '    for Fila := Primera to Excel.UltimaFilaSeccionOrigen(''Impuestos'') do' +
      sLineBreak +
    '      EscribirFila(Fila);' + sLineBreak +
    'end;' + sLineBreak;
  CodigoTotalesOrigen =
    'procedure EscribirTotales;' + sLineBreak +
    'var' + sLineBreak +
    '  Fila, Primera: Integer;' + sLineBreak +
    'begin' + sLineBreak +
    '  Primera := Excel.PrimeraFilaSeccionOrigen(''Subtotal'');' +
      sLineBreak +
    '  if Primera > 0 then' + sLineBreak +
    '    for Fila := Primera to Excel.UltimaFilaSeccionOrigen(''Subtotal'') do' +
      sLineBreak +
    '      EscribirFila(Fila);' + sLineBreak +
    '  Primera := Excel.PrimeraFilaSeccionOrigen(''Totales'');' +
      sLineBreak +
    '  if Primera > 0 then' + sLineBreak +
    '    for Fila := Primera to Excel.UltimaFilaSeccionOrigen(''Totales'') do' +
      sLineBreak +
    '      EscribirFila(Fila);' + sLineBreak +
    'end;' + sLineBreak;

function ScriptBaseExcel: string;
begin
  Result := ScriptBaseExcel(Default(TProcedimientosScriptExcel));
end;

function ScriptBaseExcel(const AProcedimientos: TProcedimientosScriptExcel):
  string;
var
  sInicioPrincipal, sSecciones, sLlamadas: string;

  procedure Sustituir(const AInicio, AFin, AProcedimiento: string);
  var
    iInicio, iFin: Integer;
  begin
    if AProcedimiento <> '' then
    begin
      iInicio := Pos(AInicio, Result);
      iFin := Pos(AFin, Result, iInicio + Length(AInicio));
      Delete(Result, iInicio, iFin - iInicio);
      Insert(AProcedimiento + sLineBreak + sLineBreak, Result, iInicio);
    end;
  end;

begin
  sInicioPrincipal := 'begin' + sLineBreak +
    AProcedimientos.AntesDeHojas + '  for Hoja';
  sSecciones := '';
  sLlamadas := '';
  if AProcedimientos.Impuestos <> '' then
  begin
    sSecciones := AProcedimientos.Impuestos + sLineBreak + sLineBreak;
    sLlamadas := '      EscribirImpuestos;' + sLineBreak;
  end;
  if AProcedimientos.Totales <> '' then
  begin
    sSecciones := sSecciones + AProcedimientos.Totales + sLineBreak +
      sLineBreak;
    sLlamadas := sLlamadas + '      EscribirTotales;' + sLineBreak;
  end;
  Result :=
    'var' + sLineBreak +
    '  Hoja: Integer;' + sLineBreak +
    sLineBreak +
    FormatoTitulos + sLineBreak + sLineBreak +
    'procedure EscribirFila(Fila: Integer);' + sLineBreak +
    'var' + sLineBreak +
    '  Posicion, Columna: Integer;' + sLineBreak +
    '  Formula: string;' + sLineBreak +
    '  Valor: Variant;' + sLineBreak +
    '  EsTitulo: Boolean;' + sLineBreak +
    'begin' + sLineBreak +
    '  EsTitulo := Excel.EsFilaTitulosOrigen(Fila);' + sLineBreak +
    '  // Las columnas de cada fila se toman del documento abierto.' +
      sLineBreak +
    '  for Posicion := 1 to Excel.CantidadCeldasOrigen(Fila) do' +
      sLineBreak +
    '  begin' + sLineBreak +
    '    Columna := Excel.ColumnaCeldaOrigen(Fila, Posicion);' + sLineBreak +
    '    Formula := Excel.FormulaCeldaOrigen(Fila, Posicion);' + sLineBreak +
    '    if Formula <> '''' then' + sLineBreak +
    '      Excel.Formula(Fila, Columna, Formula)' + sLineBreak +
    '    else if not Excel.RestaurarCeldaEspecialOrigen(Fila, Posicion) then' +
      sLineBreak +
    '    begin' + sLineBreak +
    '      Valor := Excel.ValorCeldaOrigen(Fila, Posicion);' + sLineBreak +
    '      // Cambia el valor antes de escribirlo. Ejemplo para la columna B.' +
      sLineBreak +
    '      // if Columna = 2 then Valor := ''Texto nuevo'';' + sLineBreak +
    '      Excel.EscribirValor(Fila, Columna, Valor);' + sLineBreak +
    '    end;' + sLineBreak +
    '    if EsTitulo then FormatearTitulo(Fila, Columna, Columna);' +
      sLineBreak +
    '    // Cambia la alineación o el formato de una columna concreta.' +
      sLineBreak +
    '    // if Columna = 2 then' + sLineBreak +
    '    //   Excel.AlinearHorizontal(Fila, Columna, ''izquierda'');' +
      sLineBreak +
    '    // if Columna = 9 then Excel.Formato(Fila, Columna, ''#,##0.00" €"'');' +
      sLineBreak +
    '  end;' + sLineBreak +
    '  // Añade una celda al final de la fila. Sustituye 10 por tu columna.' +
      sLineBreak +
    '  // Excel.EscribirValor(Fila, 10, ''Texto adicional'');' + sLineBreak +
    'end;' + sLineBreak +
    sLineBreak +
    'procedure EscribirCabecera;' + sLineBreak +
    'var' + sLineBreak +
    '  Fila: Integer;' + sLineBreak +
    'begin' + sLineBreak +
    '  for Fila := 1 to Excel.UltimaFilaOrigen do' + sLineBreak +
    '    if Excel.EsFilaCabeceraOrigen(Fila) then' + sLineBreak +
    '      EscribirFila(Fila);' + sLineBreak +
    '  // Excel.Escribir(1, 1, ''Mi documento'');' + sLineBreak +
    'end;' + sLineBreak +
    sLineBreak +
    'procedure EscribirArticulo(Fila, Registro: Integer);' + sLineBreak +
    'begin' + sLineBreak +
    '  EscribirFila(Fila);' + sLineBreak +
    '  // Ejemplo de formato para la primera columna de cada artículo.' +
      sLineBreak +
    '  // Excel.Negrita(Fila, 1, True);' + sLineBreak +
    '  // Ejemplo de proveedor principal para las líneas de un pedido de venta:' +
      sLineBreak +
    '  // Excel.Escribir(Fila, Excel.UltimaColumnaOrigen + 1,' + sLineBreak +
    '  //   Excel.TextoCampoOrigen(''Lineas'', ''PROVEEDOR'', Registro));' +
      sLineBreak +
    'end;' + sLineBreak +
    sLineBreak +
    'procedure EscribirLineas;' + sLineBreak +
    'var' + sLineBreak +
    '  Fila, Primera, Ultima, Titulo: Integer;' + sLineBreak +
    'begin' + sLineBreak +
    '  Primera := Excel.PrimeraFilaSeccionOrigen(''TitulosLineas'');' +
      sLineBreak +
    '  Titulo := Excel.UltimaFilaSeccionOrigen(''TitulosLineas'');' +
      sLineBreak +
    '  if Primera > 0 then' + sLineBreak +
    '    for Fila := Primera to Titulo do' + sLineBreak +
    '      EscribirFila(Fila);' + sLineBreak +
    '  // Si añades el proveedor, activa también su título:' + sLineBreak +
    '  // Excel.Escribir(Titulo, Excel.UltimaColumnaOrigen + 1, ''Proveedor'');' +
      sLineBreak +
    '  Primera := Excel.PrimeraFilaArticulos;' + sLineBreak +
    '  Ultima := Excel.UltimaFilaArticulos;' + sLineBreak +
    '  if Primera > 0 then' + sLineBreak +
    '    for Fila := Primera to Ultima do' + sLineBreak +
    '      EscribirArticulo(Fila, Fila - Primera + 1);' + sLineBreak +
    'end;' + sLineBreak +
    sLineBreak +
    sInicioPrincipal + ' := 1 to Excel.NumeroHojas do' + sLineBreak +
    '    if Excel.UsarHojaPorIndice(Hoja) then' + sLineBreak +
    '    begin' + sLineBreak +
    '      // Guarda los datos de origen y deja listo el diseño de la hoja.' +
      sLineBreak +
    '      Excel.PrepararReconstruccion;' + sLineBreak +
    '      EscribirCabecera;' + sLineBreak +
    '      EscribirLineas;' + sLineBreak +
    sLlamadas +
    '    end;' + sLineBreak +
    AProcedimientos.DespuesDeHojas +
    '  Excel.UsarHojaPorIndice(1);' + sLineBreak +
    'end.' + sLineBreak;
  Sustituir('procedure EscribirCabecera;', 'procedure EscribirArticulo(',
    AProcedimientos.Cabecera);
  Sustituir('procedure EscribirArticulo(', 'procedure EscribirLineas;',
    AProcedimientos.Articulo);
  Sustituir('procedure EscribirLineas;', sInicioPrincipal,
    AProcedimientos.Lineas);
  Insert(sSecciones, Result, Pos(sInicioPrincipal, Result));
end;

function CodigoCamposDocumentoExcel(const AFuente, ARegistro: string;
  const AColumnas: TColumnasInformeTabular; const ASangria: string): string;
var
  oColumna: TColumnaInformeTabular;
  iColumna: Integer;
  sNumeroColumna, sMetodo, sFormato, sAlineacion: string;
begin
  Result := '';
  for iColumna := 0 to High(AColumnas) do
  begin
    oColumna := AColumnas[iColumna];
    sNumeroColumna := IntToStr(iColumna + 1);
    sMetodo := 'CampoOrigen';
    sAlineacion := 'derecha';
    if not oColumna.Numerica and not oColumna.Campo.StartsWith('FECHA') then
    begin
      sMetodo := 'TextoCampoOrigen';
      sAlineacion := 'izquierda';
    end;
    Result := Result + ASangria + 'Excel.EscribirValor(Fila, ' +
      sNumeroColumna + ',' + sLineBreak + ASangria + '  Excel.' + sMetodo +
      '(' + QuotedStr(AFuente) + ', ' + QuotedStr(oColumna.Campo) +
      ', ' + ARegistro + '));' + sLineBreak;
    Result := Result + ASangria + 'Excel.AlinearHorizontal(Fila, ' +
      sNumeroColumna + ', ' + QuotedStr(sAlineacion) + ');' + sLineBreak;
    sFormato := oColumna.FormatoExcel;
    if (sFormato = '') and oColumna.Numerica then
    begin
      sFormato := '#,##0.00';
      if oColumna.Formato = '%g' then
        sFormato := 'General';
    end;
    if oColumna.CampoUnidadExcel <> '' then
      Result := Result + ASangria + 'Excel.Formato(Fila, ' + sNumeroColumna +
        ', Excel.FormatoOrigen(Fila, ' + sNumeroColumna + '));' + sLineBreak
    else if sFormato <> '' then
      Result := Result + ASangria + 'Excel.Formato(Fila, ' + sNumeroColumna +
        ', ' + QuotedStr(sFormato) + ');' + sLineBreak;
  end;
end;

function CodigoSeccionDocumentoExcel(const ASeccion, AFuente: string;
  const AColumnas: TColumnasInformeTabular): string;
var
  sSeccion, sDatos: string;
begin
  sSeccion := QuotedStr(ASeccion);
  sDatos := QuotedStr('Datos' + ASeccion);
  Result :=
    'procedure Escribir' + ASeccion + ';' + sLineBreak +
    'var' + sLineBreak +
    '  Fila, Primera, Registro: Integer;' + sLineBreak +
    'begin' + sLineBreak +
    '  Primera := Excel.PrimeraFilaSeccionOrigen(' + sSeccion + ');' +
      sLineBreak +
    '  if Primera > 0 then' + sLineBreak +
    '    for Fila := Primera to Excel.UltimaFilaSeccionOrigen(' +
      sSeccion + ') do' + sLineBreak +
    '      if (Excel.PrimeraFilaSeccionOrigen(' + sDatos + ') = 0) or' +
      sLineBreak +
    '        (Fila < Excel.PrimeraFilaSeccionOrigen(' + sDatos + ')) then' +
      sLineBreak +
    '        EscribirFila(Fila);' + sLineBreak +
    '  Primera := Excel.PrimeraFilaSeccionOrigen(' + sDatos + ');' +
      sLineBreak +
    '  if Primera > 0 then' + sLineBreak +
    '    for Registro := 1 to Excel.NumeroRegistrosOrigen(' +
      QuotedStr(AFuente) + ') do' + sLineBreak +
    '    begin' + sLineBreak +
    '      Fila := Primera + Registro - 1;' + sLineBreak +
    CodigoCamposDocumentoExcel(AFuente, 'Registro', AColumnas, '      ') +
    '    end;' + sLineBreak +
    'end;';
end;

function ScriptBaseDocumentoTabularExcel(const ACabecera, ALineas,
  AImpuestos, ATotales: TColumnasInformeTabular;
  const ACabeceraOrigen, ALineasOrigen: string;
  AIncluirEjemploProveedor: Boolean): string;
var
  oProcedimientos: TProcedimientosScriptExcel;
  iColumna: Integer;
  sColumna, sTitulos: string;
begin
  oProcedimientos.Cabecera :=
    'procedure EscribirCabecera;' + sLineBreak +
    'var' + sLineBreak +
    '  Fila, Datos: Integer;' + sLineBreak +
    'begin' + sLineBreak +
    '  Datos := Excel.PrimeraFilaSeccionOrigen(''DatosCabecera'');' +
      sLineBreak +
    '  for Fila := 1 to Excel.UltimaFilaOrigen do' + sLineBreak +
    '    if Excel.EsFilaCabeceraOrigen(Fila) and (Fila <> Datos) then' +
      sLineBreak +
    '      EscribirFila(Fila);' + sLineBreak +
    '  if Datos > 0 then' + sLineBreak +
    '  begin' + sLineBreak +
    '    Fila := Datos;' + sLineBreak +
    CodigoCamposDocumentoExcel(ACabeceraOrigen, '1', ACabecera, '    ') +
    '  end;' + sLineBreak +
    'end;';
  oProcedimientos.Articulo :=
    'procedure EscribirArticulo(Fila, Registro: Integer);' + sLineBreak +
    'begin' + sLineBreak +
    CodigoCamposDocumentoExcel(ALineasOrigen, 'Registro', ALineas, '  ');
  if AIncluirEjemploProveedor then
    oProcedimientos.Articulo := oProcedimientos.Articulo +
    '  // Excel.Escribir(Fila, Excel.UltimaColumnaOrigen + 1,' + sLineBreak +
    '  //   Excel.TextoCampoOrigen(''Lineas'', ''PROVEEDOR'', Registro));' +
      sLineBreak;
  oProcedimientos.Articulo := oProcedimientos.Articulo + 'end;';
  if Length(AImpuestos) > 0 then
    oProcedimientos.Impuestos := CodigoSeccionDocumentoExcel('Impuestos',
      'Impuestos', AImpuestos);
  if Length(ATotales) > 0 then
    oProcedimientos.Totales := CodigoSeccionDocumentoExcel('Totales',
      ACabeceraOrigen, ATotales);
  if Length(ALineas) > 0 then
  begin
    sTitulos := 'procedure EscribirTitulosListado(Fila: Integer);' +
      sLineBreak + 'begin' + sLineBreak;
    for iColumna := 0 to High(ALineas) do
    begin
      sColumna := IntToStr(iColumna + 1);
      sTitulos := sTitulos + '  Excel.EscribirValor(Fila, ' + sColumna +
        ', ' + QuotedStr(ALineas[iColumna].Titulo) + ');' + sLineBreak +
        '  FormatearTitulo(Fila, ' + sColumna + ', ' + sColumna + ');' +
        sLineBreak;
    end;
    oProcedimientos.Articulo := sTitulos + 'end;' + sLineBreak + sLineBreak +
      oProcedimientos.Articulo;
  end;
  Result := ScriptBaseExcel(oProcedimientos);
  if Length(ALineas) > 0 then
    Result := StringReplace(Result,
      '  if Primera > 0 then' + sLineBreak +
      '    for Fila := Primera to Titulo do' + sLineBreak +
      '      EscribirFila(Fila);',
      '  if Primera > 0 then' + sLineBreak + '  begin' + sLineBreak +
      '    for Fila := Primera to Titulo - 1 do' + sLineBreak +
      '      EscribirFila(Fila);' + sLineBreak +
      '    EscribirTitulosListado(Titulo);' + sLineBreak + '  end;', []);
end;

function ComentarioFuentesExcel(const AFuentes: TFuentesExcelPersonalizado):
  string;
var
  oFuente: TFuenteExcelPersonalizado;
  oColumna: TColumnaInformeTabular;
  oTexto: TStringBuilder;
begin
  oTexto := TStringBuilder.Create;
  try
    for oFuente in AFuentes do
      if not Assigned(oFuente.Listado) and (oFuente.HojaExportada = '') and
        (Length(oFuente.Columnas) > 0) then
      begin
        oTexto.AppendLine('// Campos disponibles en ' + oFuente.Hoja + ':');
        for oColumna in oFuente.Columnas do
          oTexto.AppendLine('//   ' + oColumna.Campo);
        oTexto.AppendLine;
      end;
    Result := oTexto.ToString;
  finally
    oTexto.Free;
  end;
end;

function TOpcionColumnaExcel.Instruccion(AVisible: Boolean): string;
begin
  Result := 'Excel.ColumnaInforme(' + QuotedStr(Hoja) + ', ' +
    QuotedStr(Campo) + ', ' + BoolToStr(AVisible, True) + ');';
end;

function OpcionesColumnasExcel(const AFuentes: TFuentesExcelPersonalizado):
  TArray<TOpcionColumnaExcel>;
var
  oFuente: TFuenteExcelPersonalizado;
  oColumna: TColumnaInformeTabular;
  oOpciones: TList<TOpcionColumnaExcel>;

  procedure Agregar(AOriginal: Boolean);
  var
    oOpcion: TOpcionColumnaExcel;
  begin
    oOpcion.Hoja := oFuente.Listado.Hoja;
    oOpcion.Campo := oColumna.Campo;
    oOpcion.Titulo := oColumna.Titulo.Replace(#13, ' ').Replace(#10, ' ');
    if oOpcion.Titulo = '' then
      oOpcion.Titulo := oOpcion.Campo;
    oOpcion.Original := AOriginal;
    oOpciones.Add(oOpcion);
  end;

begin
  oOpciones := TList<TOpcionColumnaExcel>.Create;
  try
    for oFuente in AFuentes do
      if Assigned(oFuente.Listado) then
      begin
        for oColumna in oFuente.ColumnasExportadas do
          if oColumna.Campo <> '' then
            Agregar(True);
        if Assigned(oFuente.Listado.Datos) and
          (oFuente.Listado.Filas.Count > 0) then
          for oColumna in oFuente.Columnas do
            if IndiceCampoListado(oFuente, oColumna.Campo) < 0 then
              Agregar(False);
      end;
    Result := oOpciones.ToArray;
  finally
    oOpciones.Free;
  end;
end;

procedure CodigoSeleccionColumnas(const AFuentes: TFuentesExcelPersonalizado;
  const AOpciones: TArray<TOpcionColumnaExcel>; out AElegir, AQuitar: string);
var
  oFuente: TFuenteExcelPersonalizado;
  oOpcion: TOpcionColumnaExcel;
  oTexto: TStringBuilder;
begin
  AElegir := '';
  AQuitar := '';
  if Length(AOpciones) > 0 then
  begin
    oTexto := TStringBuilder.Create;
    try
      oTexto.AppendLine('begin');
      oTexto.AppendLine('  // Elige los campos aquí o en el panel lateral.');
      oTexto.AppendLine('  // True muestra el campo y False lo oculta.');
      for oOpcion in AOpciones do
        oTexto.AppendLine('  ' + oOpcion.Instruccion(oOpcion.Original) +
          ' // ' + oOpcion.Titulo);
      AElegir := oTexto.ToString;
      oTexto.Clear;
      // En hojas con fórmulas dependientes se mantienen las referencias.
      for oFuente in AFuentes do
        if Assigned(oFuente.Listado) and
          oFuente.Listado.ColumnasIndependientes then
          oTexto.AppendLine('  Excel.QuitarColumnasOcultas(' +
            QuotedStr(oFuente.Listado.Hoja) + ');');
      AQuitar := oTexto.ToString;
    finally
      oTexto.Free;
    end;
  end;
end;

// Solo para reconocer los dos formatos automáticos anteriores. Si hay
// una sola edición manual, el editor debe conservar su código íntegro.
function ScriptListadoAnterior(const AFuentes: TFuentesExcelPersonalizado;
  ACompleto: Boolean): string;
const
  CodigoInforme = '''
    procedure FormatearCabecera(Fila, Columna: Integer);
    begin
      // Título del informe, filtros de selección y cabeceras de grupo.
      FormatearTitulo(Fila, Columna, Columna);
      Excel.TamanoFuente(Fila, Columna,
        Excel.EstiloOrigen(Fila, Columna, 'tamanoFuente'));
      // Excel.ColorTexto(Fila, Columna, clNavy);
    end;

    procedure FormatearCampo(Fila, Columna: Integer; Campo: string);
    var
      Mascara, Alineacion: string;
    begin
      // Cada registro conserva los decimales de su unidad y su tipo.
      Mascara := Excel.FormatoOrigen(Fila, Columna);
      Alineacion := 'origen';
      // if Campo = 'IMP_VENTA' then Mascara := '#,##0.00" €"';
      // if Campo = 'ARTICULO' then Alineacion := 'izquierda';
      Excel.Formato(Fila, Columna, Mascara);
      Excel.AlinearHorizontal(Fila, Columna, Alineacion);
    end;

    procedure EscribirCabecera(Fila, Columna: Integer);
    begin
      FormatearCabecera(Fila, Columna);
      // if Fila = 2 then Excel.EscribirValor(Fila, Columna, 'Mi informe');
    end;

    procedure EscribirTitulosListado(Fila, Columna: Integer; Campo: string);
    begin
      FormatearTitulo(Fila, Columna, Columna);
      // if Campo = 'IMP_VENTA' then Excel.Escribir(Fila, Columna, 'Ventas');
    end;

    procedure EscribirArticulo(Fila, Columna, Registro: Integer; Campo: string);
    begin
      FormatearCampo(Fila, Columna, Campo);
      // Para leer otro campo de esta fila usa Excel.DatoListadoOrigen.
      // Ejemplo: Excel.DatoListadoOrigen(Fila, 'IMP_VENTA')
      // Registro es la posición real del dato, sin contar grupos ni totales.
      // if Campo = 'ARTICULO' then Excel.Negrita(Fila, Columna, True);
    end;

    procedure EscribirImpuestos(Fila, Columna: Integer; Campo: string);
    begin
      FormatearCampo(Fila, Columna, Campo);
    end;

    procedure EscribirSubtotal(Fila, Columna: Integer; Campo: string);
    begin
      FormatearTitulo(Fila, Columna, Columna);
      Excel.Formato(Fila, Columna, Excel.FormatoOrigen(Fila, Columna));
      // Excel.Fondo(Fila, Columna, clSilver);
    end;

    procedure EscribirTotales(Fila, Columna: Integer; Campo: string);
    begin
      FormatearTitulo(Fila, Columna, Columna);
      Excel.Formato(Fila, Columna, Excel.FormatoOrigen(Fila, Columna));
      // if Campo = 'IMP_VENTA' then Excel.ColorTexto(Fila, Columna, clBlue);
      // Para sustituir un total, usa Excel.EscribirValor o Excel.Formula.
      // No sumes también los subtotales de grupo.
    end;

    procedure EscribirFila(Fila: Integer);
    var
      Posicion, Columna, Registro: Integer;
      Seccion, Campo, Formula: string;
      Valor: Variant;
    begin
      Seccion := Excel.SeccionInforme(Fila);
      Registro := Excel.RegistroInforme(Fila);
      for Posicion := 1 to Excel.CantidadCeldasOrigen(Fila) do
      begin
        Columna := Excel.ColumnaCeldaOrigen(Fila, Posicion);
        Campo := Excel.CampoInforme(Columna);
        // Conserva las fórmulas y los importes calculados por el informe.
        Formula := Excel.FormulaCeldaOrigen(Fila, Posicion);
        if Formula <> '' then
          Excel.Formula(Fila, Columna, Formula)
        else if not Excel.RestaurarCeldaEspecialOrigen(Fila, Posicion) then
        begin
          Valor := Excel.ValorCeldaOrigen(Fila, Posicion);
          // Puedes cambiar Valor aquí antes de escribir la celda.
          Excel.EscribirValor(Fila, Columna, Valor);
        end;
        if Seccion = 'Detalle' then
          EscribirArticulo(Fila, Columna, Registro, Campo)
        else if Seccion = 'Titulos' then
          EscribirTitulosListado(Fila, Columna, Campo)
        else if Seccion = 'Subtotal' then
          EscribirSubtotal(Fila, Columna, Campo)
        else if Seccion = 'Totales' then
          EscribirTotales(Fila, Columna, Campo)
        else if Seccion = 'Impuestos' then
          EscribirImpuestos(Fila, Columna, Campo)
        else
          EscribirCabecera(Fila, Columna);
      end;
      // Aquí puedes añadir celdas que no existen en la fila original.
      // if Seccion = 'Totales' then
      //   Excel.EscribirValor(Fila, Excel.UltimaColumnaOrigen + 1, 'Total');
    end;

    procedure EscribirLineas;
    var
      Fila: Integer;
    begin
      for Fila := 1 to Excel.UltimaFilaOrigen do
        EscribirFila(Fila);
    end;

    begin
      ElegirColumnas;
      for Hoja := 1 to Excel.NumeroHojas do
        if Excel.UsarHojaPorIndice(Hoja) then
        begin
          Excel.PrepararReconstruccion;
          EscribirLineas;
        end;
      Excel.UsarHojaPorIndice(1);
    ''';
var
  sElegir, sQuitar: string;
begin
  CodigoSeleccionColumnas(AFuentes, OpcionesColumnasExcel(AFuentes),
    sElegir, sQuitar);
  if ACompleto then
    Result := 'var' + sLineBreak + '  Hoja: Integer;' + sLineBreak +
      sLineBreak + 'procedure ElegirColumnas;' + sLineBreak + sElegir +
      'end;' + sLineBreak + sLineBreak +
      '// Estilo común de títulos, cabeceras y totales.' + sLineBreak +
      FormatoTitulos + sLineBreak + sLineBreak + CodigoInforme + sLineBreak
  else
    Result := sElegir;
  Result := Result + sQuitar + 'end.' + sLineBreak;
end;

function CompletarScriptListado(const ACodigo, ABase: string;
  const AFuentes: TFuentesExcelPersonalizado): string;
var
  sAnterior, sCompleto, sSufijo: string;
  oOpcion: TOpcionColumnaExcel;
  sInicial, sCambio: string;
begin
  Result := ACodigo;
  if (Trim(ACodigo) <> '') and
    ABase.Contains('procedure ElegirColumnas;') then
  begin
    sSufijo := Trim(ComentarioFuentesExcel(AFuentes));
    if Trim(ACodigo) = Trim(ScriptBaseExcel) then
      Result := ABase
    else if (sSufijo <> '') and (Trim(ACodigo) =
      Trim(ComentarioFuentesExcel(AFuentes) + ScriptBaseExcel)) then
      Result := ABase + sLineBreak + sLineBreak + sSufijo
    else if ACodigo.Contains('Excel.ColumnaInforme(') and
      not ACodigo.Contains('procedure EscribirArticulo(Fila, Registro:') then
    begin
      sAnterior := ScriptListadoAnterior(AFuentes,
        ACodigo.Contains('procedure ElegirColumnas;'));
      sCompleto := ABase;
      for oOpcion in OpcionesColumnasExcel(AFuentes) do
      begin
        sInicial := oOpcion.Instruccion(oOpcion.Original);
        sCambio := oOpcion.Instruccion(not oOpcion.Original);
        if ACodigo.Contains(sCambio) then
        begin
          sAnterior := sAnterior.Replace(sInicial, sCambio);
          sCompleto := sCompleto.Replace(sInicial, sCambio);
        end;
      end;
      if Trim(ACodigo) = Trim(sAnterior) then
        Result := sCompleto
      else if Trim(ACodigo) = Trim(sAnterior + sLineBreak + sLineBreak +
        sSufijo) then
        Result := sCompleto + sLineBreak + sLineBreak + sSufijo;
    end;
  end;
end;

function ScriptBaseListadoExcel(ALibro: TdxSpreadSheet;
  const AFuentes: TFuentesExcelPersonalizado): string;
const
  CabeceraListado = '''
    procedure EscribirCabecera;
    var
      Fila, Titulo, Primera, Ultima: Integer;
    begin
      Titulo := Excel.PrimeraFilaSeccionOrigen('TitulosListado');
      Primera := Excel.PrimeraFilaSeccionOrigen('DetalleListado');
      Ultima := Excel.UltimaFilaSeccionOrigen('DetalleListado');
      for Fila := 1 to Excel.UltimaFilaOrigen do
        if Excel.EsFilaCabeceraOrigen(Fila) and (Fila <> Titulo) and
          ((Fila < Primera) or (Fila > Ultima)) then
          EscribirFila(Fila);
    end;
    ''';

  DetalleListado = '''
    procedure EscribirLineas;
    var
      Fila, Titulo, Primera, Ultima: Integer;
    begin
      Titulo := Excel.PrimeraFilaSeccionOrigen('TitulosListado');
      if Titulo > 0 then
      begin
        EscribirTitulosListado(Titulo);
        Primera := Excel.PrimeraFilaSeccionOrigen('DetalleListado');
        Ultima := Excel.UltimaFilaSeccionOrigen('DetalleListado');
      end
      else
      begin
        Primera := Excel.PrimeraFilaSeccionOrigen('TitulosLineas');
        Ultima := Excel.UltimaFilaSeccionOrigen('TitulosLineas');
        if Primera > 0 then
          for Fila := Primera to Ultima do
            EscribirFila(Fila);
        Primera := Excel.PrimeraFilaArticulos;
        Ultima := Excel.UltimaFilaArticulos;
      end;
      if Primera > 0 then
        for Fila := Primera to Ultima do
          EscribirArticulo(Fila, Fila - Primera + 1);
    end;
    ''';

  CabeceraInforme = '''
    procedure FormatearCabecera(Fila: Integer);
    var
      Posicion, Columna: Integer;
    begin
      for Posicion := 1 to Excel.CantidadCeldasOrigen(Fila) do
      begin
        Columna := Excel.ColumnaCeldaOrigen(Fila, Posicion);
        FormatearTitulo(Fila, Columna, Columna);
        Excel.TamanoFuente(Fila, Columna,
          Excel.EstiloOrigen(Fila, Columna, 'tamanoFuente'));
        // Excel.ColorTexto(Fila, Columna, clNavy);
      end;
    end;

    procedure EscribirCabecera;
    var
      Fila, Titulo: Integer;
    begin
      Titulo := Excel.PrimeraFilaSeccionOrigen('TitulosListado');
      if Titulo = 0 then Titulo := Excel.UltimaFilaOrigen + 1;
      for Fila := 1 to Titulo - 1 do
      begin
        EscribirFila(Fila);
        FormatearCabecera(Fila);
      end;
      // Excel.EscribirValor(2, 1, 'Mi informe');
    end;
    ''';

  TotalesInforme = '''
    procedure EscribirImpuestos(Fila: Integer);
    begin
      EscribirFila(Fila);
    end;

    procedure EscribirSubtotal(Fila: Integer);
    var
      Posicion, Columna: Integer;
    begin
      EscribirFila(Fila);
      for Posicion := 1 to Excel.CantidadCeldasOrigen(Fila) do
      begin
        Columna := Excel.ColumnaCeldaOrigen(Fila, Posicion);
        FormatearTitulo(Fila, Columna, Columna);
        Excel.Formato(Fila, Columna, Excel.FormatoOrigen(Fila, Columna));
        // Excel.Fondo(Fila, Columna, clSilver);
      end;
    end;

    procedure EscribirTotales(Fila: Integer);
    var
      Posicion, Columna: Integer;
      Campo: string;
    begin
      // Conserva los importes y fórmulas del informe sin sumar los grupos.
      EscribirFila(Fila);
      for Posicion := 1 to Excel.CantidadCeldasOrigen(Fila) do
      begin
        Columna := Excel.ColumnaCeldaOrigen(Fila, Posicion);
        Campo := Excel.CampoInforme(Columna);
        FormatearTitulo(Fila, Columna, Columna);
        Excel.Formato(Fila, Columna, Excel.FormatoOrigen(Fila, Columna));
        // if Campo = 'IMP_VENTA' then Excel.ColorTexto(Fila, Columna, clBlue);
      end;
      // Excel.EscribirValor(Fila, Excel.UltimaColumnaOrigen + 1, 'Total');
    end;
    ''';

  LineasInforme = '''
    procedure EscribirLineas;
    var
      Fila, Titulo: Integer;
      Seccion: string;
      MismasColumnas: Boolean;
    begin
      Titulo := Excel.PrimeraFilaSeccionOrigen('TitulosListado');
      if Titulo > 0 then
      begin
        MismasColumnas := CoincidenColumnas;
        for Fila := Titulo to Excel.UltimaFilaOrigen do
        begin
          Seccion := Excel.SeccionInforme(Fila);
          if (Seccion = 'Titulos') and MismasColumnas then
            EscribirTitulosListado(Fila)
          else if (Seccion = 'Detalle') and MismasColumnas then
            EscribirArticulo(Fila, Excel.RegistroInforme(Fila))
          else if Seccion = 'Subtotal' then
            EscribirSubtotal(Fila)
          else if Seccion = 'Totales' then
            EscribirTotales(Fila)
          else if Seccion = 'Impuestos' then
            EscribirImpuestos(Fila)
          else
          begin
            EscribirFila(Fila);
            if Seccion = 'Cabecera' then FormatearCabecera(Fila);
          end;
        end;
      end;
    end;
    ''';

var
  oHoja: TdxSpreadSheetTableView;
  oCelda: TdxSpreadSheetCell;
  rTitulo: TRect;
  iHoja, iFuente: Integer;
  bInforme: Boolean;
  aOpciones: TArray<TOpcionColumnaExcel>;
  sElegir, sQuitar, sCoincide, sVariable: string;
  sTitulo, sColumna, sCondicion, sLectura, sDato: string;
  oTitulos, oDetalle: TStringBuilder;
  oProcedimientos: TProcedimientosScriptExcel;

  function LecturaDeRejilla(AColumna: Integer): string;
  var
    oFuente: TFuenteExcelPersonalizado;
    sCampo: string;
  begin
    Result := 'Excel.DatoOrigen(Fila, ' + IntToStr(AColumna + 1) + ')';
    for oFuente in AFuentes do
      if (oFuente.HojaExportada <> '') and
        SameText(oFuente.HojaExportada, oHoja.Caption) and
        (AColumna < Length(oFuente.ColumnasExportadas)) then
      begin
        sCampo := oFuente.ColumnasExportadas[AColumna].Campo;
        if IndiceCampoListado(oFuente, sCampo) = AColumna then
        begin
          Result := 'Excel.DatoListadoOrigen(Fila, ' + QuotedStr(sCampo) + ')';
          Break;
        end;
      end;
  end;

  function LecturaAlternativa(const AEtiqueta: string; AColumna: Integer):
    string;
  var
    oFuente: TFuenteExcelPersonalizado;
    oColumna: TColumnaInformeTabular;
  begin
    Result := '';
    for oFuente in AFuentes do
      if not oFuente.SoloActual and (oFuente.HojaExportada = '') and
        (AColumna < Length(oFuente.ColumnasExportadas)) then
      begin
        oColumna := oFuente.ColumnasExportadas[AColumna];
        if (oColumna.Campo <> '') and SameText(oColumna.Titulo, AEtiqueta) and
          Assigned(oFuente.Datos) and
          Assigned(oFuente.Datos.FindField(oColumna.Campo)) then
        begin
          if Result <> '' then
            Exit('');
          Result := 'Excel.CampoOrigen(' + QuotedStr(oFuente.Hoja) + ', ' +
            QuotedStr(oColumna.Campo) + ', Registro)';
        end;
      end;
  end;

  procedure AnadirColumna(const AColumna, ATitulo, ATexto, ADato,
    ALectura: string; const AOpcional: string = '');
  var
    sBase, sMargen, sPosicion: string;
  begin
    sBase := '    ';
    if AOpcional <> '' then
      sBase := '      ';
    sMargen := sBase;
    oDetalle.AppendLine(sBase + '// ' + ATitulo);
    if ALectura <> '' then
      oDetalle.AppendLine('    // Campo: ' + ALectura);
    if AOpcional <> '' then
    begin
      sPosicion := sBase + 'Columna := Excel.PosicionCampoInforme(' +
        QuotedStr(AOpcional) + ');';
      oTitulos.AppendLine(sPosicion);
      oDetalle.AppendLine(sPosicion);
      oTitulos.AppendLine(sBase + 'if Columna > 0 then');
      oTitulos.AppendLine(sBase + 'begin');
      sMargen := sBase + '  ';
    end;
    if bInforme and ATexto.StartsWith('Excel.DatoOrigen(') then
    begin
      oTitulos.AppendLine(sMargen +
        'if not Excel.RestaurarCeldaEspecialEnOrigen(Fila, ' +
        AColumna + ') then');
      sMargen := sMargen + '  ';
    end;
    oTitulos.AppendLine(sMargen + 'Excel.EscribirValor(Fila, ' +
      AColumna + ', ' + ATexto + ');');
    if AOpcional = '' then
      sMargen := sBase;
    oTitulos.AppendLine(sMargen + 'FormatearTitulo(Fila, ' +
      AColumna + ', ' + AColumna + ');');
    if AOpcional <> '' then
      oTitulos.AppendLine(sBase + 'end;');
    if bInforme then
    begin
      // Las filas de un grupo pueden dejar columnas vacías o solo la foto.
      oDetalle.AppendLine(sBase + 'if Excel.HayCeldaOrigen(Fila, ' +
        AColumna + ') then').AppendLine(sBase + 'begin');
      sMargen := sBase + '  ';
    end;
    oDetalle.AppendLine(sMargen +
      'if not Excel.RestaurarCeldaEspecialEnOrigen(Fila, ' +
      AColumna + ') then');
    oDetalle.AppendLine(sMargen + '  Excel.EscribirValor(Fila, ' +
      AColumna + ', ' + ADato + ');');
    oDetalle.AppendLine(sMargen + 'Excel.AlinearHorizontal(Fila, ' +
      AColumna + ', ''origen'');');
    oDetalle.AppendLine(sMargen + 'Excel.Formato(Fila, ' + AColumna +
      ', Excel.FormatoOrigen(Fila, ' + AColumna + '));');
    if bInforme then
      oDetalle.AppendLine(sBase + 'end;');
    oDetalle.AppendLine;
  end;

  procedure ColumnasDelInforme(const AFuente: TFuenteExcelPersonalizado);
  var
    i, iFila: Integer;
    oListado: TListadoExcel;
    oOpcion: TOpcionColumnaExcel;
    oCeldaTitulo: TdxSpreadSheetCell;
    sNombre, sCampo, sTexto, sExpresion: string;
    bOpcionales: Boolean;
  begin
    oListado := AFuente.Listado;
    sCoincide := sCoincide + sCondicion + sLineBreak +
      '    Result := Excel.CoincideListado(' + QuotedStr(oListado.Hoja) +
      ',' + sLineBreak + '      ' +
      QuotedStr(string.Join('|', oListado.Campos)) + ');' + sLineBreak;
    for i := 0 to High(oListado.Campos) do
    begin
      sColumna := IntToStr(i + 1);
      sCampo := oListado.Campos[i];
      sNombre := AFuente.ColumnasExportadas[i].Titulo.Replace(#13, ' ')
        .Replace(#10, ' ');
      if sNombre = '' then
        sNombre := sCampo;
      if sNombre = '' then
        sNombre := 'Columna ' + sColumna;
      sExpresion := 'Excel.DatoOrigen(Fila, ' + sColumna + ')';
      sDato := sExpresion;
      if IndiceCampoListado(AFuente, sCampo) = i then
        sDato := 'Excel.DatoListadoOrigen(Fila, ' + QuotedStr(sCampo) + ')';
      // Los títulos de tallas pueden cambiar de un grupo al siguiente.
      sTexto := QuotedStr(sNombre);
      for iFila in oListado.Titulos do
      begin
        oCeldaTitulo := oHoja.Cells[iFila, i];
        if not Assigned(oCeldaTitulo) or
          (oCeldaTitulo.DataType <> cdtString) or
          TAccesoCeldaExcel(oCeldaTitulo).IsValueFormattedString or
          (oCeldaTitulo.AsString <> sNombre) then
        begin
          sTexto := sExpresion;
          Break;
        end;
      end;
      if MatchText(sCampo, oListado.TitulosVariables) then
      begin
        sNombre := sCampo;
        sTexto := sExpresion;
      end;
      if sTexto = sExpresion then
        oTitulos.AppendLine('    // ' + sNombre);
      if SameText(sCampo, 'FOTO') then
        oDetalle.AppendLine('    // La imagen se activa en ElegirColumnas.');
      AnadirColumna(sColumna, sNombre, sTexto, sDato, '');
    end;
    bOpcionales := False;
    for oOpcion in aOpciones do
      if not oOpcion.Original and SameText(oOpcion.Hoja, oListado.Hoja) then
      begin
        if not bOpcionales then
        begin
          bOpcionales := True;
          sVariable := 'var' + sLineBreak + '  Columna: Integer;' + sLineBreak;
          // Evitar recorrer los campos opcionales por cada fila sin extras.
          sTexto := '    // Campos añadidos desde ElegirColumnas.' +
            sLineBreak + '    if Excel.UltimaColumnaOrigen > ' +
            IntToStr(Length(oListado.Campos)) + ' then';
          oTitulos.AppendLine(sTexto).AppendLine('    begin');
          oDetalle.AppendLine(sTexto).AppendLine('    begin');
        end;
        AnadirColumna('Columna', oOpcion.Titulo, QuotedStr(oOpcion.Titulo),
          'Excel.DatoListadoOrigen(Fila, ' + QuotedStr(oOpcion.Campo) + ')',
          '', oOpcion.Campo);
      end;
    if bOpcionales then
    begin
      oTitulos.AppendLine('    end;');
      oDetalle.AppendLine('    end;');
    end;
  end;

begin
  Result := '';
  aOpciones := OpcionesColumnasExcel(AFuentes);
  CodigoSeleccionColumnas(AFuentes, aOpciones, sElegir, sQuitar);
  bInforme := Length(aOpciones) > 0;
  sVariable := '';
  if bInforme then
    sCoincide := 'function CoincidenColumnas: Boolean;' + sLineBreak +
      'begin' + sLineBreak + '  Result := False;' + sLineBreak;
  oTitulos := TStringBuilder.Create;
  try
    oDetalle := TStringBuilder.Create;
    try
      for iHoja := 0 to ALibro.SheetCount - 1 do
        if ALibro.Sheets[iHoja] is TdxSpreadSheetTableView then
        begin
          oHoja := TdxSpreadSheetTableView(ALibro.Sheets[iHoja]);
          iFuente := 0;
          if bInforme then
          begin
            while (iFuente < Length(AFuentes)) and
              (not Assigned(AFuentes[iFuente].Listado) or
              not SameText(AFuentes[iFuente].Listado.Hoja, oHoja.Caption)) do
              Inc(iFuente);
            if iFuente = Length(AFuentes) then
              Continue;
            rTitulo.Top := AFuentes[iFuente].Listado.Titulos.First;
          end
          else
          begin
            if RangoSeccionDocumentoExcel(oHoja, sdeImpuestos).Top >= 0 then
              oProcedimientos.Impuestos := CodigoImpuestosOrigen;
            if (RangoSeccionDocumentoExcel(oHoja, sdeSubtotal).Top >= 0) or
              (RangoSeccionDocumentoExcel(oHoja, sdeTotales).Top >= 0) then
              oProcedimientos.Totales := CodigoTotalesOrigen;
            rTitulo := RangoSeccionDocumentoExcel(oHoja, sdeTitulosListado);
          end;
          if rTitulo.Top >= 0 then
          begin
            sCondicion := '  if Hoja = ' + IntToStr(iHoja + 1) + ' then';
            oTitulos.AppendLine(sCondicion).AppendLine('  begin');
            if oDetalle.Length > 0 then
              oDetalle.AppendLine('  else');
            oDetalle.AppendLine(sCondicion).AppendLine('  begin');
            if bInforme then
              ColumnasDelInforme(AFuentes[iFuente])
            else
            begin
              oCelda :=
                TdxSpreadSheetTableRow(oHoja.Rows[rTitulo.Top]).FirstCell;
              while Assigned(oCelda) do
              begin
                if not oCelda.IsEmpty then
                begin
                  sColumna := IntToStr(oCelda.ColumnIndex + 1);
                  sTitulo := StringReplace(oCelda.AsString, #13, ' ',
                    [rfReplaceAll]);
                  sTitulo := StringReplace(sTitulo, #10, ' ', [rfReplaceAll]);
                  sLectura := LecturaAlternativa(sTitulo, oCelda.ColumnIndex);
                  sDato := LecturaDeRejilla(oCelda.ColumnIndex);
                  if (sLectura <> '') and (RangoSeccionDocumentoExcel(
                    oHoja, sdeDetalleListado).Top < 0) then
                    oTitulos.AppendLine('    // Campo: ' + sLectura);
                  AnadirColumna(sColumna, sTitulo, QuotedStr(sTitulo),
                    sDato, sLectura);
                end;
                oCelda := oCelda.Next;
              end;
            end;
            oTitulos.AppendLine('    // Ejemplo: aplica el formato de la ' +
              'columna A a un título nuevo.');
            oTitulos.AppendLine('    // FormatearTitulo(Fila, ' +
              'Excel.UltimaColumnaOrigen + 1, 1);');
            oTitulos.AppendLine('  end;');
            oDetalle.AppendLine('  end');
          end;
        end;
      if oDetalle.Length > 0 then
      begin
        oProcedimientos.Cabecera := CabeceraListado;
        oProcedimientos.Articulo :=
          'procedure EscribirTitulosListado(Fila: Integer);' + sLineBreak +
          sVariable + 'begin' + sLineBreak + oTitulos.ToString + 'end;' +
          sLineBreak +
          sLineBreak + 'procedure EscribirArticulo(Fila, Registro: Integer);' +
          sLineBreak + sVariable + 'begin' + sLineBreak + oDetalle.ToString +
          '  else' + sLineBreak + '    EscribirFila(Fila);' + sLineBreak +
          '  // Para añadir otra columna, escribe su dato aquí y su título' +
          sLineBreak + '  // en EscribirTitulosListado.' + sLineBreak +
          '  // Excel.EscribirValor(Fila, Excel.UltimaColumnaOrigen + 1,' +
          sLineBreak + '  //   ''Mi dato'');' + sLineBreak + 'end;';
        oProcedimientos.Lineas := DetalleListado;
        if bInforme then
        begin
          oProcedimientos.Cabecera := CabeceraInforme;
          oProcedimientos.Lineas := TotalesInforme + sLineBreak + sLineBreak +
            sCoincide + 'end;' + sLineBreak + sLineBreak +
            'procedure ElegirColumnas;' + sLineBreak + sElegir + 'end;' +
            sLineBreak + sLineBreak + LineasInforme;
          oProcedimientos.AntesDeHojas := '  ElegirColumnas;' + sLineBreak;
          oProcedimientos.DespuesDeHojas := sQuitar;
        end;
      end;
      if (oDetalle.Length > 0) or (oProcedimientos.Impuestos <> '') or
        (oProcedimientos.Totales <> '') then
        Result := ScriptBaseExcel(oProcedimientos);
    finally
      oDetalle.Free;
    end;
  finally
    oTitulos.Free;
  end;
end;

procedure CopiarLibro(AOrigen, ADestino: TdxSpreadSheet);
var
  oFlujo: TMemoryStream;
begin
  oFlujo := TMemoryStream.Create;
  try
    AOrigen.SaveToStream(oFlujo);
    oFlujo.Position := 0;
    ADestino.LoadFromStream(oFlujo);
    ADestino.ActiveSheetIndex := AOrigen.ActiveSheetIndex;
  finally
    oFlujo.Free;
  end;
end;

procedure GenerarExcelPersonalizado(ADestino: TdxSpreadSheet;
  AOriginal: TStream; const AFuentes: TFuentesExcelPersonalizado;
  const AConfig: TPersonalizacionExcel; AAntesDeMostrar: TProc;
  AModo: TModoExcelPersonalizado;
  AConfigurarDepuracion: TProc<TatPascalScripter, TdxSpreadSheet>;
  AAlEjecutarInstruccion: TNotifyEvent;
  AFotos: TProveedorFotosPresentacion;
  const ABuscador: TBuscadorEnlaceExcel);
var
  oLibro: TdxSpreadSheet;
  oPlantilla: TBytesStream;
  oFuente: TFuenteExcelPersonalizado;
  oColumnas: TColumnasInformeTabular;
  oColumna: TColumnaInformeTabular;
  sCampo: string;
begin
  oLibro := TdxSpreadSheet.Create(nil);
  try
    if Length(AConfig.Plantilla) > 0 then
    begin
      oPlantilla := TBytesStream.Create(AConfig.Plantilla);
      try
        oLibro.LoadFromStream(oPlantilla);
      finally
        oPlantilla.Free;
      end;
    end
    else if (Length(AConfig.Campos) = 0) or AConfig.ConservarOriginal then
    begin
      AOriginal.Position := 0;
      oLibro.LoadFromStream(AOriginal);
    end
    else
      oLibro.ClearAll;
    for oFuente in AFuentes do
    begin
      oColumnas := nil;
      for sCampo in AConfig.Campos do
        for oColumna in oFuente.Columnas do
          if SameText(sCampo, ClaveCampoExcel(oFuente.Hoja, oColumna.Campo))
          then
            oColumnas := oColumnas + [oColumna];
      if Length(oColumnas) > 0 then
        VolcarCamposInformeExcel(oLibro, oFuente.Datos, oFuente.Hoja,
          oColumnas, oFuente.SoloActual);
    end;
    if oLibro.SheetCount = 0 then
      raise EArgumentException.Create(
        TextoConsultoria('Selecciona al menos un campo disponible para generar el libro.'));
    oLibro.ActiveSheetIndex := 0;
    if AModo = mepAplicar then
      ProcesarScript(oLibro, AConfig.Macro, tseMacro, False, AFuentes, AFotos);
    ProcesarScript(oLibro, AConfig.AlGenerar, tseAlGenerar, True, AFuentes, AFotos,
      AConfigurarDepuracion, AAlEjecutarInstruccion, ABuscador);
    if AModo = mepProbarMacro then
      ProcesarScript(oLibro, AConfig.Macro, tseMacro, True, AFuentes, AFotos,
        nil, nil, ABuscador);
    if Assigned(AAntesDeMostrar) then
      AAntesDeMostrar;
    CopiarLibro(oLibro, ADestino);
  finally
    oLibro.Free;
  end;
end;

procedure EjecutarMacroExcel(ADestino: TdxSpreadSheet; const ACodigo: string;
  const AFuentes: TFuentesExcelPersonalizado;
  AFotos: TProveedorFotosPresentacion;
  const ABuscador: TBuscadorEnlaceExcel);
var
  oLibro: TdxSpreadSheet;
begin
  oLibro := TdxSpreadSheet.Create(nil);
  try
    CopiarLibro(ADestino, oLibro);
    ProcesarScript(oLibro, ACodigo, tseMacro, True, AFuentes, AFotos,
      nil, nil, ABuscador);
    CopiarLibro(oLibro, ADestino);
  finally
    oLibro.Free;
  end;
end;

end.
