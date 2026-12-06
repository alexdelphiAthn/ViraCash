unit inLibPersonalizarExcel;

interface

uses
  System.Classes, System.SysUtils, Data.DB, dxSpreadSheet, inLibInformeTabular;

type
  TFuenteExcelPersonalizado = record
    Hoja: string;
    Datos: TDataSet;
    Columnas: TColumnasInformeTabular;
    SoloActual: Boolean;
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
procedure CopiarLibro(AOrigen, ADestino: TdxSpreadSheet);
procedure GenerarExcelPersonalizado(ADestino: TdxSpreadSheet;
  AOriginal: TStream; const AFuentes: TFuentesExcelPersonalizado;
  const AConfig: TPersonalizacionExcel; AAntesDeMostrar: TProc = nil;
  AModo: TModoExcelPersonalizado = mepAplicar);
procedure EjecutarMacroExcel(ADestino: TdxSpreadSheet; const ACodigo: string);

implementation

uses
  System.JSON, System.NetEncoding, System.Variants,
  System.Hash, System.IOUtils, System.Rtti, System.TypInfo,
  atScript, atPascal, Vcl.ScripterInit, dxSpreadSheetCore, dxHashUtils,
  inLibHojaCalculoIntf, inLibHojaCalculoDevEx, inLibInformeTabularExcel;

{$M+}
type
  TExcelScript = class
  private
    FLibro: TdxSpreadSheet;
    FHoja: TdxSpreadSheetTableView;
    FServicios: TServiciosHojaCalculo;
    FInstrucciones: Integer;
    FLineaError: Integer;
    FColumnaError: Integer;
    FMensajeError: string;
    procedure Seleccionar(AHoja: TdxSpreadSheetTableView);
    procedure ComprobarLimite(Sender: TObject);
    procedure CapturarError(Sender: TObject; var AMensaje: string;
      ALinea, AColumna: Integer; var AMostrar: Boolean);
    function Celda(AFila, AColumna: Integer): TdxSpreadSheetCell;
  public
    constructor Create(ALibro: TdxSpreadSheet);
  published
    procedure UsarHoja(const ANombre: string);
    procedure NuevaHoja(const ANombre: string);
    function Leer(AFila, AColumna: Integer): Variant;
    procedure Escribir(AFila, AColumna: Integer; AValor: Variant);
    procedure Formula(AFila, AColumna: Integer; const ATexto: string);
    procedure Negrita(AFila, AColumna: Integer; AActivar: Boolean);
    procedure Fondo(AFila, AColumna, AColor: Integer);
    procedure Formato(AFila, AColumna: Integer; const AFormato: string);
    procedure TamanoFuente(AFila, AColumna, APuntos: Integer);
    procedure Alinear(AFila, AColumna: Integer; const APosicion: string);
    procedure Ancho(AColumna, APixeles: Integer);
    procedure Combinar(AFila, AColumna, AFilas, AColumnas: Integer);
    function InsertarImagen(AFila, AColumna: Integer; const ARuta: string;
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

constructor TExcelScript.Create(ALibro: TdxSpreadSheet);
begin
  inherited Create;
  FLibro := ALibro;
  FInstrucciones := LimiteInstruccionesExcel;
  Seleccionar(FLibro.ActiveSheetAsTable);
end;

procedure TExcelScript.ComprobarLimite(Sender: TObject);
begin
  Dec(FInstrucciones);
  if FInstrucciones < 0 then
    raise EInvalidOpException.Create('La macro superó el límite de ejecución.');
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
    raise EArgumentException.CreateFmt('No existe la hoja %s.', [ANombre]);
  Seleccionar(TdxSpreadSheetTableView(oHoja));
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
    raise EArgumentOutOfRangeException.Create('Celda fuera de la hoja.');
  Result := FHoja.Cells[AFila - 1, AColumna - 1];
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
begin
  Celda(AFila, AColumna);
  FServicios.Formateador.Negrita(AFila - 1, AColumna - 1, AActivar);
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
    raise EArgumentException.Create('Usa izquierda, centro o derecha.');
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
    raise EArgumentOutOfRangeException.Create('Rango fuera de la hoja.');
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

procedure ProcesarScript(ALibro: TdxSpreadSheet; const ACodigo: string;
  ATipo: TTipoScriptExcel; AEjecutar: Boolean);
var
  oMotor: TatPascalScripter;
  oExcel: TExcelScript;
begin
  if Trim(ACodigo) <> '' then
  begin
    oExcel := TExcelScript.Create(ALibro);
    try
      oMotor := TatPascalScripter.Create(nil);
      try
        try
          oMotor.LibOptions.UseScriptFiles := False;
          oMotor.DefineClassByRTTI(TExcelScript, '', [mvPublished]);
          oMotor.AddObject('Excel', oExcel);
          oMotor.OnCompileError := oExcel.CapturarError;
          oMotor.OnRuntimeError := oExcel.CapturarError;
          oMotor.SourceCode.Text := ACodigo;
          oMotor.Compile;
          if AEjecutar then
          begin
            oMotor.CallExecHookEvent := True;
            oMotor.OnExecHook := oExcel.ComprobarLimite;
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
  AModo: TModoExcelPersonalizado);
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
        'Selecciona al menos un campo disponible para generar el libro.');
    oLibro.ActiveSheetIndex := 0;
    if AModo = mepAplicar then
      ProcesarScript(oLibro, AConfig.Macro, tseMacro, False);
    ProcesarScript(oLibro, AConfig.AlGenerar, tseAlGenerar, True);
    if AModo = mepProbarMacro then
      ProcesarScript(oLibro, AConfig.Macro, tseMacro, True);
    if Assigned(AAntesDeMostrar) then
      AAntesDeMostrar;
    CopiarLibro(oLibro, ADestino);
  finally
    oLibro.Free;
  end;
end;

procedure EjecutarMacroExcel(ADestino: TdxSpreadSheet; const ACodigo: string);
var
  oLibro: TdxSpreadSheet;
begin
  oLibro := TdxSpreadSheet.Create(nil);
  try
    CopiarLibro(ADestino, oLibro);
    ProcesarScript(oLibro, ACodigo, tseMacro, True);
    CopiarLibro(oLibro, ADestino);
  finally
    oLibro.Free;
  end;
end;

end.
