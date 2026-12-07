unit inLibPersonalizarExcel;

interface

uses
  System.Classes, System.SysUtils, System.Types, System.Generics.Collections,
  Data.DB, dxSpreadSheet, atPascal, inLibInformeTabular;

const
  ObjetoExcelPascal = 'Excel';

type
  TExpresionesOrigenExcel = TDictionary<TPoint, string>;

  TFuenteExcelPersonalizado = record
    Hoja: string;
    Datos: TDataSet;
    Columnas: TColumnasInformeTabular;
    SoloActual: Boolean;
    DatosOrigen: TDataSet;
    HojaDestino: Integer;
    ExpresionesOrigen: TExpresionesOrigenExcel;
    DescripcionOrigen: string;
    PrimeraFilaDetalle: Integer;
    GenerarDetalle: TProc<TStrings, string>;
  end;
  TFuentesExcelPersonalizado = TArray<TFuenteExcelPersonalizado>;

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
function ScriptBaseExcel(ALibro: TdxSpreadSheet;
  const AFuentes: TFuentesExcelPersonalizado = nil): string;
procedure CopiarLibro(AOrigen, ADestino: TdxSpreadSheet);
procedure CargarMiembrosExcel(AFirmas, ANombres: TStrings);
procedure GenerarExcelPersonalizado(ADestino: TdxSpreadSheet;
  AOriginal: TStream; const AFuentes: TFuentesExcelPersonalizado;
  const AConfig: TPersonalizacionExcel; AAntesDeMostrar: TProc = nil;
  AModo: TModoExcelPersonalizado = mepAplicar;
  AConfigurarDepuracion: TProc<TatPascalScripter, TdxSpreadSheet> = nil;
  AAlEjecutarInstruccion: TNotifyEvent = nil);
procedure EjecutarMacroExcel(ADestino: TdxSpreadSheet; const ACodigo: string;
  const AFuentes: TFuentesExcelPersonalizado = nil);

implementation

uses
  System.JSON, System.NetEncoding, System.Variants,
  System.Hash, System.IOUtils, System.Rtti, System.TypInfo,
  Vcl.Graphics, cxGraphics, dxSpreadSheetStyles,
  dxSpreadSheetGraphics, dxSpreadSheetTypes, dxSpreadSheetCoreFormulas,
  atScript, Vcl.ScripterInit, dxSpreadSheetCore, dxHashUtils,
  inLibHojaCalculoIntf, inLibHojaCalculoDevEx, inLibInformeTabularExcel,
  inLibFormatoDocumento, inLibHojaCalculoUtil, inLibIdiomaConsultoria;

{$M+}
type
  TExcelScript = class
  private
    FLibro: TdxSpreadSheet;
    FMotor: TatPascalScripter;
    FFuentes: TFuentesExcelPersonalizado;
    FColumnasOrigen: TObjectDictionary<string, TList<Variant>>;
    FDatosOrigen: TDictionary<TPoint, Variant>;
    FHoja: TdxSpreadSheetTableView;
    FServicios: TServiciosHojaCalculo;
    FInstrucciones: Integer;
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
    procedure GuardarDatosOrigen;
    function LeerCampoOrigen(const AFuente, ACampo: string;
      ARegistro: Integer; AComoTexto: Boolean): Variant;
  public
    constructor Create(ALibro: TdxSpreadSheet;
      const AFuentes: TFuentesExcelPersonalizado);
    destructor Destroy; override;
  published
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
    function DatoOrigen(AFila, AColumna: Integer): Variant;
    procedure Alto(AFila, APixeles: Integer);
    procedure AlinearHorizontal(AFila, AColumna: Integer;
      const APosicion: string);
    procedure ColumnaVisible(AColumna: Integer; AVisible: Boolean);
    procedure ColorTexto(AFila, AColumna, AColor: Integer);
    procedure AjustarTexto(AFila, AColumna: Integer; AActivar: Boolean);
    procedure BordeInferior(AFila, AColumna, AEstilo: Integer);
    procedure UsarHoja(const ANombre: string);
    function UsarHojaPorIndice(AIndice: Integer): Boolean;
    procedure NuevaHoja(const ANombre: string);
    function Leer(AFila, AColumna: Integer): Variant;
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
  const AFuentes: TFuentesExcelPersonalizado);
begin
  inherited Create;
  FLibro := ALibro;
  FFuentes := AFuentes;
  FColumnasOrigen := TObjectDictionary<string, TList<Variant>>.Create(
    [doOwnsValues]);
  FInstrucciones := LimiteInstruccionesExcel;
  Seleccionar(FLibro.ActiveSheetAsTable);
end;

destructor TExcelScript.Destroy;
begin
  FColumnasOrigen.Free;
  FDatosOrigen.Free;
  inherited;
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
  RecorrerCeldasExcel(FHoja,
    procedure(ACelda: TdxSpreadSheetCell)
    begin
      if not ACelda.IsFormula and ACelda.HasValue then
        FDatosOrigen.Add(Point(ACelda.ColumnIndex, ACelda.RowIndex),
          ACelda.AsVariant);
    end);
  FHoja.ClearCells(FHoja.Dimensions, [ccoValues]);
  FHoja.MergedCells.Clear;
end;

function TExcelScript.ReconstruirHoja(AIndice: Integer;
  const AHuella: string): Boolean;
begin
  FreeAndNil(FDatosOrigen);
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

function TExcelScript.DatoOrigen(AFila, AColumna: Integer): Variant;
begin
  if not Assigned(FDatosOrigen) or
    not FDatosOrigen.TryGetValue(Point(AColumna - 1, AFila - 1), Result) then
    Result := Null;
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
begin
  Celda(AFila, AColumna);
  if SameText(APosicion, 'izquierda') then
    oAlineacion := ssahLeft
  else if SameText(APosicion, 'centro') then
    oAlineacion := ssahCenter
  else if SameText(APosicion, 'derecha') then
    oAlineacion := ssahRight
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

procedure CargarMiembrosExcel(AFirmas, ANombres: TStrings);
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
  oMotor := TatPascalScripter.Create(nil);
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
  finally
    oMotor.Free;
  end;
end;

procedure ProcesarScript(ALibro: TdxSpreadSheet; const ACodigo: string;
  ATipo: TTipoScriptExcel; AEjecutar: Boolean;
  const AFuentes: TFuentesExcelPersonalizado;
  AConfigurarDepuracion: TProc<TatPascalScripter, TdxSpreadSheet> = nil;
  AAlEjecutarInstruccion: TNotifyEvent = nil);
var
  oMotor: TatPascalScripter;
  oExcel: TExcelScript;
begin
  if Trim(ACodigo) <> '' then
  begin
    oExcel := TExcelScript.Create(ALibro, AFuentes);
    try
      oExcel.FAlEjecutarInstruccion := AAlEjecutarInstruccion;
      oMotor := TatPascalScripter.Create(nil);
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
            oMotor.Execute;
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

function CodigoColorExcel(AColor: TColor): string;
begin
  if not ColorToIdent(AColor, Result) then
    Result := '$' + IntToHex(Cardinal(AColor), 8);
end;

procedure EscribirEstiloExcel(ACodigo: TStrings; ACelda: TdxSpreadSheetCell);
var
  sCelda, sFormato, sAlineacion: string;
  oEstilo: TdxSpreadSheetCellStyle;
begin
  oEstilo := ACelda.Style;
  if not oEstilo.IsDefault then
  begin
    sCelda := QuotedStr(ReferenciaCelda(ACelda.RowIndex, ACelda.ColumnIndex));
    sFormato := oEstilo.DataFormat.FormatCode;
    if (sFormato <> '') and not SameText(sFormato, 'General') then
      ACodigo.Add('    Excel.FormatoEn(' + sCelda + ', ' +
        QuotedStr(sFormato) + ');');
    if fsBold in oEstilo.Font.Style then
      ACodigo.Add('    Excel.NegritaEn(' + sCelda + ', True);');
    if oEstilo.Font.Size <> 11 then
      ACodigo.Add(Format('    Excel.TamanoFuenteEn(%s, %d);',
        [sCelda, oEstilo.Font.Size]));
    if (oEstilo.Font.Color <> clDefault) and
      (oEstilo.Font.Color <> clWindowText) and
      (oEstilo.Font.Color <> clBlack) then
      ACodigo.Add(Format('    Excel.ColorTextoEn(%s, %s);',
        [sCelda, CodigoColorExcel(oEstilo.Font.Color)]));
    if (oEstilo.Brush.BackgroundColor <> 0) and
      (oEstilo.Brush.BackgroundColor <> clDefault) then
      ACodigo.Add(Format('    Excel.FondoEn(%s, %s);',
        [sCelda, CodigoColorExcel(oEstilo.Brush.BackgroundColor)]));
    sAlineacion := '';
    case oEstilo.AlignHorz of
      ssahLeft: sAlineacion := 'izquierda';
      ssahCenter: sAlineacion := 'centro';
      ssahRight: sAlineacion := 'derecha';
    end;
    if sAlineacion <> '' then
      ACodigo.Add('    Excel.AlinearHorizontalEn(' + sCelda + ', ' +
        QuotedStr(sAlineacion) + ');');
    if oEstilo.WordWrap then
      ACodigo.Add('    Excel.AjustarTextoEn(' + sCelda + ', True);');
    if not (oEstilo.Borders[bBottom].Style in [sscbsDefault, sscbsNone]) then
      ACodigo.Add(Format('    Excel.BordeInferiorEn(%s, %d);',
        [sCelda, Ord(oEstilo.Borders[bBottom].Style)]));
  end;
end;

procedure EscribirCopiaDatosExcel(ACodigo: TStrings;
  AHoja: TdxSpreadSheetTableView;
  AExpresiones: TExpresionesOrigenExcel; ATopeFila: Integer);
var
  iFila, iPrimeraColumna, iUltimaColumna: Integer;
  EscribirRango: TProc;
begin
  EscribirRango :=
    procedure
    begin
      if iFila >= 0 then
        ACodigo.Add(Format('    Excel.CopiarDatosOrigen(%d, %d, %d);',
          [iFila + 1, iPrimeraColumna + 1,
           iUltimaColumna - iPrimeraColumna + 1]));
    end;
  iFila := -1;
  iPrimeraColumna := -1;
  iUltimaColumna := -1;
  RecorrerCeldasExcel(AHoja,
    procedure(ACelda: TdxSpreadSheetCell)
    var
      sExpresion: string;
    begin
      if Assigned(AExpresiones) and AExpresiones.TryGetValue(
        Point(ACelda.ColumnIndex, ACelda.RowIndex), sExpresion) then
      begin
        EscribirRango;
        iFila := -1;
        ACodigo.Add(Format('    Excel.EscribirEn(Coordenadas(%s),',
          [QuotedStr(ReferenciaCelda(ACelda.RowIndex, ACelda.ColumnIndex))]));
        ACodigo.Add('      ' + sExpresion + ');');
      end
      else if ACelda.HasValue and not ACelda.IsFormula then
      begin
        if (ACelda.RowIndex <> iFila) or
          (ACelda.ColumnIndex <> iUltimaColumna + 1) then
        begin
          EscribirRango;
          iFila := ACelda.RowIndex;
          iPrimeraColumna := ACelda.ColumnIndex;
        end;
        iUltimaColumna := ACelda.ColumnIndex;
      end;
    end, ATopeFila);
  EscribirRango;
end;

function ScriptBaseExcel(ALibro: TdxSpreadSheet;
  const AFuentes: TFuentesExcelPersonalizado): string;
var
  oCodigo: TStringList;
  oHoja: TdxSpreadSheetTableView;
  oItem: TdxSpreadSheetTableItem;
  oCombinada: TdxSpreadSheetMergedCell;
  r: TRect;
  iHoja, iTopeFila: Integer;
  oFuente, oDiseno: TFuenteExcelPersonalizado;
  sDetalle: string;
begin
  oCodigo := TStringList.Create;
  try
    for oFuente in AFuentes do
      if Assigned(oFuente.GenerarDetalle) then
      begin
        oFuente.GenerarDetalle(oCodigo,
          'EscribirDetalleHoja' + IntToStr(oFuente.HojaDestino));
        oCodigo.Add('');
      end;
    oCodigo.Add('begin');
    oCodigo.Add('  // ' + TextoConsultoria('Los valores se toman del informe que se está abriendo.'));
    for oFuente in AFuentes do
      if oFuente.DescripcionOrigen <> '' then
        oCodigo.Add('  // ' + oFuente.Hoja + ': ' +
          TextoConsultoria(oFuente.DescripcionOrigen));
    for iHoja := 0 to ALibro.SheetCount - 1 do
      if ALibro.Sheets[iHoja] is TdxSpreadSheetTableView then
      begin
        oHoja := TdxSpreadSheetTableView(ALibro.Sheets[iHoja]);
        oCodigo.Add('');
        oCodigo.Add(Format('  // ' + TextoConsultoria('Hoja %d'), [iHoja + 1]));
        oDiseno := Default(TFuenteExcelPersonalizado);
        for oFuente in AFuentes do
          if (oFuente.HojaDestino = iHoja + 1) and
            (Assigned(oFuente.ExpresionesOrigen) or
             Assigned(oFuente.GenerarDetalle)) then
          begin
            oDiseno := oFuente;
            Break;
          end;
        iTopeFila := MaxInt;
        sDetalle := '';
        if Assigned(oDiseno.GenerarDetalle) then
        begin
          iTopeFila := oDiseno.PrimeraFilaDetalle - 1;
          sDetalle := 'EscribirDetalleHoja' + IntToStr(iHoja + 1);
          oCodigo.Add(Format('  if Excel.ReconstruirHojaDinamica(%d, %d) then',
            [iHoja + 1, oDiseno.PrimeraFilaDetalle]));
        end
        else
        begin
          oCodigo.Add('  // ' + TextoConsultoria(
            'Si cambia la estructura de una hoja, se conserva la de origen.'));
          oCodigo.Add(Format('  if Excel.ReconstruirHoja(%d,', [iHoja + 1]));
          oCodigo.Add('    ' + QuotedStr(HuellaDisenoExcel(oHoja)) + ') then');
        end;
        oCodigo.Add('  begin');
        oCodigo.Add('    // ' + TextoConsultoria(
          'Datos de la ejecución actual (fila, columna, cantidad).'));
        oCodigo.Add('    // ' + TextoConsultoria(
          'Puedes escribir un título con Excel.EscribirEn.'));
        EscribirCopiaDatosExcel(oCodigo, oHoja, oDiseno.ExpresionesOrigen,
          iTopeFila);
        oCodigo.Add('');
        oCodigo.Add('    // ' + TextoConsultoria('Fórmulas'));
        RecorrerCeldasExcel(oHoja,
          procedure(ACelda: TdxSpreadSheetCell)
          begin
            if ACelda.IsFormula then
              oCodigo.Add(Format('    Excel.FormulaEn(%s, %s);',
                [QuotedStr(ReferenciaCelda(ACelda.RowIndex, ACelda.ColumnIndex)),
                 QuotedStr(TextoFormulaExcel(ACelda))]));
          end, iTopeFila);
        oCodigo.Add('');
        oCodigo.Add('    // ' + TextoConsultoria('Columnas, filas y combinaciones'));
        oItem := oHoja.Columns.First;
        while Assigned(oItem) do
        begin
          if not oItem.Visible then
            oCodigo.Add(Format('    Excel.ColumnaVisibleEn(%s, False);',
              [QuotedStr(ColumnaALetras(oItem.Index))]))
          else if not oItem.DefaultSize then
            oCodigo.Add(Format('    Excel.AnchoColumna(%s, %d);',
              [QuotedStr(ColumnaALetras(oItem.Index)), oItem.Size]));
          oItem := oItem.Next;
        end;
        oItem := oHoja.Rows.First;
        while Assigned(oItem) and (oItem.Index < iTopeFila) do
        begin
          if oItem.Visible and not oItem.DefaultSize then
            oCodigo.Add(Format('    Excel.Alto(%d, %d);',
              [oItem.Index + 1, oItem.Size]));
          oItem := oItem.Next;
        end;
        oCombinada := oHoja.MergedCells.First;
        while Assigned(oCombinada) do
        begin
          r := oCombinada.Area;
          if r.Bottom < iTopeFila then
            oCodigo.Add(Format('    Excel.CombinarEn(%s, %d, %d);',
              [QuotedStr(ReferenciaCelda(r.Top, r.Left)), r.Bottom - r.Top + 1,
               r.Right - r.Left + 1]));
          oCombinada := oCombinada.Next;
        end;
        oCodigo.Add('');
        oCodigo.Add('    // ' + TextoConsultoria('Formatos de celda'));
        RecorrerCeldasExcel(oHoja,
          procedure(ACelda: TdxSpreadSheetCell)
          begin
            EscribirEstiloExcel(oCodigo, ACelda);
          end, iTopeFila);
        if sDetalle <> '' then
          oCodigo.Add('    ' + sDetalle + ';');
        oCodigo.Add('  end;');
      end;
    oCodigo.Add('  Excel.UsarHojaPorIndice(1);');
    oCodigo.Add('end.');
    Result := oCodigo.Text;
  finally
    oCodigo.Free;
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
  AAlEjecutarInstruccion: TNotifyEvent);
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
      ProcesarScript(oLibro, AConfig.Macro, tseMacro, False, AFuentes);
    ProcesarScript(oLibro, AConfig.AlGenerar, tseAlGenerar, True, AFuentes,
      AConfigurarDepuracion, AAlEjecutarInstruccion);
    if AModo = mepProbarMacro then
      ProcesarScript(oLibro, AConfig.Macro, tseMacro, True, AFuentes);
    if Assigned(AAntesDeMostrar) then
      AAntesDeMostrar;
    CopiarLibro(oLibro, ADestino);
  finally
    oLibro.Free;
  end;
end;

procedure EjecutarMacroExcel(ADestino: TdxSpreadSheet; const ACodigo: string;
  const AFuentes: TFuentesExcelPersonalizado);
var
  oLibro: TdxSpreadSheet;
begin
  oLibro := TdxSpreadSheet.Create(nil);
  try
    CopiarLibro(ADestino, oLibro);
    ProcesarScript(oLibro, ACodigo, tseMacro, True, AFuentes);
    CopiarLibro(oLibro, ADestino);
  finally
    oLibro.Free;
  end;
end;

end.
