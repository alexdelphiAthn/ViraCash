unit inLibColeccionesScripter;

interface

uses
  System.Classes, atScript, atPascal, IDEMain;

type
  TMotorPascalViraCash = class(TatPascalScripter)
  protected
    procedure BeforeCompile; override;
  end;

  TMotorIDEViraCash = class(TIDEScripter)
  protected
    procedure BeforeCompile; override;
  end;

function ResumenColeccion(AVariable: TatVariableInfo;
  AReferencia: NativeUInt): string;
function SugerenciasScripter(AUnidad: TatScript; const ACodigo: string;
  APosicion: Integer): TStringList;
procedure CargarSugerenciasScripter(AUnidad: TatScript; const ACodigo: string;
  APosicion: Integer; AFirmas, ANombres: TStrings);

implementation

uses
  System.Math, System.SysUtils, System.Variants, System.Generics.Collections,
  System.Rtti, System.RegularExpressions, System.Character;

type
  TBibliotecaColecciones = class;

  TColeccionScript = class
  private
    FBiblioteca: TBibliotecaColecciones;
    function Resumen: string; virtual; abstract;
  public
    destructor Destroy; override;
  end;

  TListaScript<T> = class(TColeccionScript)
  private
    FValores: TList<T>;
    function Resumen: string; override;
    function ObtenerCantidad: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Agregar(const AValor: T);
    function Elemento(AIndice: Integer): T;
    procedure Asignar(AIndice: Integer; const AValor: T);
    procedure Eliminar(AIndice: Integer);
    function Contiene(const AValor: T): Boolean;
    procedure Ordenar;
    procedure Vaciar;
    function ComoArray: Variant;
    property Cantidad: Integer read ObtenerCantidad;
  end;

  TAlLiberar = procedure(AComponente: TComponent) of object;

  TObservadorReferencias = class(TComponent)
  private
    FAlLiberar: TAlLiberar;
  protected
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
  end;

  TListaReferencias = class(TColeccionScript)
  private
    FObservador: TObservadorReferencias;
    FTipo: TClass;
    FValores: TList<TObject>;
    function Resumen: string; override;
    function ObtenerCantidad: Integer;
    procedure QuitarComponente(AComponente: TComponent);
    class function Nueva(ATipo: TClass): TListaReferencias;
  public
    destructor Destroy; override;
    procedure Agregar(AValor: TObject);
    procedure Asignar(AIndice: Integer; AValor: TObject);
    procedure Eliminar(AIndice: Integer);
    function Contiene(AValor: TObject): Boolean;
    procedure Vaciar;
    property Cantidad: Integer read ObtenerCantidad;
  end;

  TDiccionarioScript<TClave, TValor> = class(TColeccionScript)
  private
    FValores: TDictionary<TClave, TValor>;
    FTipoObjeto: TClass;
    FObservador: TObservadorReferencias;
    procedure QuitarComponente(AComponente: TComponent);
    procedure ComprobarValor(AValor: TValor);
    function Resumen: string; override;
    function ObtenerCantidad: Integer;
    function Leer(AClave: TClave): TValor;
    function ObtenerClaves: Variant;
    function ObtenerValores: Variant;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(AClave: TClave; AValor: TValor);
    procedure AddOrSetValue(AClave: TClave; AValor: TValor);
    function ContainsKey(AClave: TClave): Boolean;
    function ContainsValue(AValor: TValor): Boolean;
    procedure Remove(AClave: TClave);
    procedure Clear;
    property Count: Integer read ObtenerCantidad;
    property Keys: Variant read ObtenerClaves;
    property Values: Variant read ObtenerValores;
    property Items[AClave: TClave]: TValor read Leer write AddOrSetValue;
      default;
  end;

  TArrayScript<T> = class
  private
    class function Convertir(const AValor: Variant): T; static;
    class function Leer(const AValores: Variant): TArray<T>; static;
    class function Exportar(const AValores: TArray<T>): Variant; static;
  end;

  TDiccionarioTexto = class
  private
    FValores: TDictionary<string, Variant>;
    function ObtenerCantidad: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Asignar(const AClave: string; AValor: Variant);
    function Valor(const AClave: string): Variant;
    function Contiene(const AClave: string): Boolean;
    procedure Eliminar(const AClave: string);
    procedure Vaciar;
    property Cantidad: Integer read ObtenerCantidad;
  end;

  TBibliotecaColecciones = class(TatScripterLibrary)
  private
    FVivas: TDictionary<NativeUInt, TColeccionScript>;
    procedure Entregar(AMotor: TatVirtualMachine;
      AColeccion: TColeccionScript);
    procedure CrearListaSimple<T>(AMotor: TatVirtualMachine);
    procedure CrearDiccionario<TClave, TValor>(AMotor: TatVirtualMachine);
    procedure RegistrarDiccionario<TClave, TValor>(
      const AClave, AValor: string);
    procedure BuscarValor<TClave, TValor>(AMotor: TatVirtualMachine);
    procedure RegistrarTipos<T>(const ATipo: string);
    procedure OrdenarArray<T>(AMotor: TatVirtualMachine);
    procedure BuscarArray<T>(AMotor: TatVirtualMachine);
    procedure CrearArray<T>(AMotor: TatVirtualMachine);
    function TipoObjeto(AMotor: TatVirtualMachine): TClass;
    procedure RegistrarObjetos(ATipo: TClass);
    procedure CrearDiccionarioObjetos<TClave>(AMotor: TatVirtualMachine);
    procedure CrearArrayObjetos(AMotor: TatVirtualMachine);
    procedure BuscarObjeto(AMotor: TatVirtualMachine);
    procedure RegistrarComponentes(AIDE: TIDEEngine);
    procedure CrearLista(AMotor: TatVirtualMachine);
    procedure Elemento(AMotor: TatVirtualMachine);
    procedure SumarEnteros(AMotor: TatVirtualMachine);
    procedure OrdenarEnteros(AMotor: TatVirtualMachine);
    procedure OrdenarTextos(AMotor: TatVirtualMachine);
  protected
    procedure Init; override;
  public
    destructor Destroy; override;
    class function LibraryName: string; override;
  end;

const
  PrefijoLista = 'TLista_';

destructor TColeccionScript.Destroy;
begin
  if Assigned(FBiblioteca) then
    FBiblioteca.FVivas.Remove(NativeUInt(Self));
  inherited;
end;

destructor TBibliotecaColecciones.Destroy;
var
  oColeccion: TColeccionScript;
begin
  if Assigned(FVivas) then
  begin
    for oColeccion in FVivas.Values do
      oColeccion.FBiblioteca := nil;
    FVivas.Free;
  end;
  inherited;
end;

procedure TBibliotecaColecciones.Entregar(AMotor: TatVirtualMachine;
  AColeccion: TColeccionScript);
begin
  try
    if not Assigned(FVivas) then
      FVivas := TDictionary<NativeUInt, TColeccionScript>.Create;
    FVivas.Add(NativeUInt(AColeccion), AColeccion);
    AColeccion.FBiblioteca := Self;
    AMotor.ReturnOutputArg(ObjectToVar(AColeccion));
  except
    AColeccion.Free;
    raise;
  end;
end;

function ResumenColeccion(AVariable: TatVariableInfo;
  AReferencia: NativeUInt): string;
var
  oBiblioteca: TBibliotecaColecciones;
  oColeccion: TColeccionScript;
begin
  Result := '';
  oBiblioteca := TBibliotecaColecciones(
    AVariable.ScriptInfo.Script.Scripter.FindLibraryByClass(
      TBibliotecaColecciones));
  // Solo consultar instancias vivas de esta biblioteca y del tipo declarado.
  if Assigned(oBiblioteca) and Assigned(oBiblioteca.FVivas) and
    oBiblioteca.FVivas.TryGetValue(AReferencia, oColeccion) and
    (oColeccion.ClassType = AVariable.DeclaredClass.ClassRef) then
    Result := oColeccion.Resumen;
end;

function MostrarDato(const ADato: TValue): string;
begin
  if ADato.IsObject then
  begin
    if ADato.AsObject <> nil then
      Result := '$' + IntToHex(NativeUInt(ADato.AsObject), SizeOf(Pointer) * 2)
    else
      Result := 'nil';
  end
  else
  begin
    Result := ADato.ToString;
    if Length(Result) > 60 then
      Result := Copy(Result, 1, 59) + '…';
    if ADato.IsType<string> then
      Result := QuotedStr(Result.Replace(#13, '\r').Replace(#10, '\n'));
  end;
end;

function FinalResumen(const ATexto: string; ACantidad: Integer): string;
begin
  Result := ATexto;
  if ACantidad > 8 then
    Result := Result + ', …';
  Result := Result + '] (' + IntToStr(ACantidad) + ')';
end;

function TListaScript<T>.Resumen: string;
var
  i: Integer;
begin
  Result := '[';
  for i := 0 to Min(7, FValores.Count - 1) do
  begin
    if i > 0 then
      Result := Result + ', ';
    Result := Result + MostrarDato(TValue.From<T>(FValores[i]));
  end;
  Result := FinalResumen(Result, FValores.Count);
end;

function TListaReferencias.Resumen: string;
var
  i: Integer;
begin
  Result := '[';
  for i := 0 to Min(7, FValores.Count - 1) do
  begin
    if i > 0 then
      Result := Result + ', ';
    Result := Result + MostrarDato(TValue.From<TObject>(FValores[i]));
  end;
  Result := FinalResumen(Result, FValores.Count);
end;

function TDiccionarioScript<TClave, TValor>.Resumen: string;
var
  oPar: TPair<TClave, TValor>;
  i: Integer;
begin
  Result := '[';
  i := 0;
  for oPar in FValores do
  begin
    if i > 0 then
      Result := Result + ', ';
    Result := Result + MostrarDato(TValue.From<TClave>(oPar.Key)) + ' → ' +
      MostrarDato(TValue.From<TValor>(oPar.Value));
    Inc(i);
    if i = 8 then
      Break;
  end;
  Result := FinalResumen(Result, FValores.Count);
end;

procedure TBibliotecaColecciones.CrearListaSimple<T>(
  AMotor: TatVirtualMachine);
begin
  Entregar(AMotor, TListaScript<T>.Create);
end;

procedure TBibliotecaColecciones.CrearDiccionario<TClave, TValor>(
  AMotor: TatVirtualMachine);
begin
  Entregar(AMotor, TDiccionarioScript<TClave, TValor>.Create);
end;

function NombreLista(const ATipo: string): string;
begin
  Result := PrefijoLista + ATipo + '_';
end;

function CodigoParaScripter(const ACodigo: string): string;
const
  // Ignora cadenas, comentarios y directivas antes de buscar tipos.
  Patron = '''(?:''''|[^''])*(?:''|$)|//[^\r\n]*|\{[^}]*(?:\}|$)|' +
    '\(\*[\s\S]*?(?:\*\)|$)|\b(?:(TLista|TArray)[ \t]*<[ \t]*(\w+)' +
    '|TDictionary[ \t]*<[ \t]*(\w+)[ \t]*,[ \t]*(\w+))[ \t]*>';
var
  i: Integer;
  oCoincidencia: TMatch;
  sNombre: string;
begin
  Result := ACodigo;
  if ACodigo.Contains('>') and ACodigo.Contains('<') then
  begin
    oCoincidencia := TRegEx.Match(ACodigo, Patron, [roIgnoreCase]);
    while oCoincidencia.Success do
    begin
      if oCoincidencia.Groups.Count > 1 then
      begin
        if oCoincidencia.Groups[1].Length > 0 then
        begin
          sNombre := oCoincidencia.Groups[1].Value + '_' +
            oCoincidencia.Groups[2].Value + '_';
        end
        else
        begin
          sNombre := 'TDictionary_' + oCoincidencia.Groups[3].Value + '_' +
            oCoincidencia.Groups[4].Value + '_';
        end;
        // Misma longitud para conservar posiciones del editor y depurador.
        sNombre := sNombre.PadRight(oCoincidencia.Length);
        for i := 1 to Length(sNombre) do
        begin
          Result[oCoincidencia.Index + i - 1] := sNombre[i];
        end;
      end;
      oCoincidencia := oCoincidencia.NextMatch;
    end;
  end;
end;

procedure CompletarIndice(AUnidad: TatScript; var ACodigo: string;
  var APosicion: Integer);
var
  oIndice: TMatch;
  oConsulta: TScripterCodeInsight;
  oMiembros: TStringList;
  oMetodo: TatMethod;
  i, iSugerida: Integer;
  bDiccionario: Boolean;
begin
  // El asistente omite los corchetes. Consulta el tipo de la variable en
  // su ámbito antes de hacer explícita la propiedad predeterminada Items.
  oIndice := TRegEx.Match(Copy(ACodigo, 1, APosicion - 1),
    '\[[^\[\]\r\n]*\]\s*\.\w*$');
  if oIndice.Success then
  begin
    oConsulta := TScripterCodeInsight.Create(AUnidad, ACodigo);
    try
      oMiembros := oConsulta.GetCodeCompletion(APosicion, iSugerida);
      try
        bDiccionario := False;
        for i := 0 to oMiembros.Count - 1 do
        begin
          if oMiembros.Objects[i] is TatMethod then
          begin
            oMetodo := TatMethod(oMiembros.Objects[i]);
            if TatMethods(oMetodo.Collection).atClass.Name.StartsWith(
              'TDictionary_', True) then
            begin
              bDiccionario := True;
            end;
          end;
        end;
        if bDiccionario then
        begin
          Insert('.Items', ACodigo, oIndice.Index);
          Inc(APosicion, Length('.Items'));
        end;
      finally
        oMiembros.Free;
      end;
    finally
      oConsulta.Free;
    end;
  end;
end;

function SugerenciasScripter(AUnidad: TatScript; const ACodigo: string;
  APosicion: Integer): TStringList;
var
  oConsulta: TScripterCodeInsight;
  sCodigo: string;
  iSugerida: Integer;
  oTipo: TMatch;
begin
  sCodigo := ACodigo;
  if AUnidad is TatPascalScript then
  begin
    sCodigo := CodigoParaScripter(ACodigo);
    if (sCodigo <> ACodigo) and sCodigo.Contains('TDictionary_') then
    begin
      CompletarIndice(AUnidad, sCodigo, APosicion);
    end;
  end;
  oConsulta := TScripterCodeInsight.Create(AUnidad, sCodigo);
  try
    Result := oConsulta.CreateCodeCompletionList(APosicion, iSugerida);
  finally
    oConsulta.Free;
  end;
  // El asistente de TMS resuelve variables pero no el constructor del tipo.
  if sCodigo <> ACodigo then
  begin
    oTipo := TRegEx.Match(Copy(sCodigo, 1, APosicion - 1),
      '\b((?:TLista|TDictionary|TArray)_\w+_)\s*\.\w*$', [roIgnoreCase]);
    if oTipo.Success and
      Assigned(AUnidad.Scripter.ClassByName(oTipo.Groups[1].Value)) then
    begin
      Result.Clear;
      Result.Add('Create');
      if oTipo.Groups[1].Value.StartsWith('TArray_', True) then
      begin
        Result.Add('IndexOf(Valores, Valor)');
        if Assigned(AUnidad.Scripter.ClassByName(
          oTipo.Groups[1].Value).MethodByName('Sort')) then
        begin
          Result.Add('Sort(var Valores)');
        end;
      end;
    end;
  end;
end;

procedure CargarSugerenciasScripter(AUnidad: TatScript; const ACodigo: string;
  APosicion: Integer; AFirmas, ANombres: TStrings);
var
  oLista: TStringList;
  sEntrada, sNombre: string;
  i: Integer;
begin
  AFirmas.Clear;
  ANombres.Clear;
  oLista := SugerenciasScripter(AUnidad, ACodigo, APosicion);
  try
    for sEntrada in oLista do
    begin
      // Mostrar la firma, pero insertar solo el identificador.
      sNombre := TrimLeft(sEntrada);
      i := 1;
      while (i <= Length(sNombre)) and
        (sNombre[i].IsLetterOrDigit or (sNombre[i] = '_')) do
      begin
        Inc(i);
      end;
      if i > 1 then
      begin
        AFirmas.Add(sEntrada);
        ANombres.Add(Copy(sNombre, 1, i - 1));
      end;
    end;
  finally
    oLista.Free;
  end;
end;

procedure PrepararListas(AMotor: TatCustomScripter);
var
  i: Integer;
  oUnidad: TatScript;
  sOriginal, sCodigo: string;
begin
  for i := 0 to AMotor.Scripts.Count - 1 do
  begin
    oUnidad := AMotor.Scripts[i];
    if oUnidad is TatPascalScript then
    begin
      sOriginal := oUnidad.Parser.Strings.Text;
      sCodigo := CodigoParaScripter(sOriginal);
      if sCodigo <> sOriginal then
      begin
        oUnidad.Parser.Strings.Text := sCodigo;
      end;
    end;
  end;
end;

procedure TMotorPascalViraCash.BeforeCompile;
begin
  inherited;
  PrepararListas(Self);
end;

procedure TMotorIDEViraCash.BeforeCompile;
begin
  inherited;
  PrepararListas(Self);
end;

class function TListaReferencias.Nueva(ATipo: TClass):
  TListaReferencias;
begin
  Result := TListaReferencias.Create;
  try
    Result.FTipo := ATipo;
    Result.FValores := TList<TObject>.Create;
    Result.FObservador := TObservadorReferencias.Create(nil);
    Result.FObservador.FAlLiberar := Result.QuitarComponente;
  except
    Result.Free;
    raise;
  end;
end;

destructor TListaReferencias.Destroy;
begin
  FObservador.Free;
  FValores.Free;
  inherited;
end;

procedure TObservadorReferencias.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and Assigned(FAlLiberar) then
  begin
    FAlLiberar(AComponent);
  end;
end;

procedure TListaReferencias.QuitarComponente(AComponente: TComponent);
var
  i: Integer;
begin
  for i := FValores.Count - 1 downto 0 do
  begin
    if FValores[i] = AComponente then
    begin
      FValores.Delete(i);
    end;
  end;
end;

procedure ValidarObjeto(AValor: TObject; ATipo: TClass);
begin
  if not (AValor is ATipo) then
  begin
    raise EArgumentException.CreateFmt('Se esperaba %s.', [ATipo.ClassName]);
  end;
end;

procedure Observar(AValor: TObject; AObservador: TObservadorReferencias);
begin
  if AValor is TComponent then
  begin
    TComponent(AValor).FreeNotification(AObservador);
  end;
end;

procedure DejarDeObservar(AValor: TObject;
  AObservador: TObservadorReferencias);
begin
  if AValor is TComponent then
  begin
    TComponent(AValor).RemoveFreeNotification(AObservador);
  end;
end;

function TListaReferencias.ObtenerCantidad: Integer;
begin
  Result := FValores.Count;
end;

procedure TListaReferencias.Agregar(AValor: TObject);
begin
  ValidarObjeto(AValor, FTipo);
  FValores.Add(AValor);
  Observar(AValor, FObservador);
end;

procedure TListaReferencias.Asignar(AIndice: Integer; AValor: TObject);
var
  oAnterior: TObject;
begin
  ValidarObjeto(AValor, FTipo);
  oAnterior := FValores[AIndice];
  FValores[AIndice] := AValor;
  Observar(AValor, FObservador);
  if not FValores.Contains(oAnterior) then
  begin
    DejarDeObservar(oAnterior, FObservador);
  end;
end;

procedure TListaReferencias.Eliminar(AIndice: Integer);
var
  oAnterior: TObject;
begin
  oAnterior := FValores[AIndice];
  FValores.Delete(AIndice);
  if not FValores.Contains(oAnterior) then
  begin
    DejarDeObservar(oAnterior, FObservador);
  end;
end;

function TListaReferencias.Contiene(AValor: TObject): Boolean;
begin
  ValidarObjeto(AValor, FTipo);
  Result := FValores.Contains(AValor);
end;

procedure TListaReferencias.Vaciar;
var
  oValor: TObject;
begin
  for oValor in FValores do
  begin
    DejarDeObservar(oValor, FObservador);
  end;
  FValores.Clear;
end;

function LeerArray(AMotor: TatVirtualMachine): Variant; forward;

function TBibliotecaColecciones.TipoObjeto(AMotor: TatVirtualMachine): TClass;
var
  sNombre: string;
  oClase: TatClass;
begin
  // Los prefijos y los tipos de clave no contienen guiones bajos.
  sNombre := AMotor.CurrentClass.Name;
  if sNombre.StartsWith('TDictionary_', True) then
  begin
    sNombre := sNombre.Substring(Length('TDictionary_'));
  end;
  sNombre := sNombre.Substring(sNombre.IndexOf('_') + 1);
  sNombre := sNombre.Substring(0, Length(sNombre) - 1);
  oClase := Scripter.ClassByName(sNombre);
  if (oClase = nil) or (oClase.ClassRef = nil) then
  begin
    raise EArgumentException.CreateFmt('Clase desconocida %s.', [sNombre]);
  end;
  Result := oClase.ClassRef;
end;

procedure TBibliotecaColecciones.CrearLista(AMotor: TatVirtualMachine);
begin
  Entregar(AMotor, TListaReferencias.Nueva(TipoObjeto(AMotor)));
end;

procedure TBibliotecaColecciones.CrearDiccionarioObjetos<TClave>(
  AMotor: TatVirtualMachine);
var
  oDatos: TDiccionarioScript<TClave, TObject>;
  oTipo: TClass;
begin
  oTipo := TipoObjeto(AMotor);
  oDatos := TDiccionarioScript<TClave, TObject>.Create;
  try
    oDatos.FTipoObjeto := oTipo;
    oDatos.FObservador := TObservadorReferencias.Create(nil);
    oDatos.FObservador.FAlLiberar := oDatos.QuitarComponente;
  except
    oDatos.Free;
    raise;
  end;
  Entregar(AMotor, oDatos);
end;

function ExportarObjetos(const AValores: TArray<TObject>): Variant;
var
  i: Integer;
begin
  Result := VarArrayCreate([0, High(AValores)], varVariant);
  for i := 0 to High(AValores) do
  begin
    Result[i] := ObjectToVar(AValores[i]);
  end;
end;

procedure TBibliotecaColecciones.CrearArrayObjetos(AMotor: TatVirtualMachine);
var
  oTipo: TClass;
  aObjetos: TArray<TObject>;
  aValores: Variant;
  i, iInicio: Integer;
begin
  oTipo := TipoObjeto(AMotor);
  if (AMotor.InputArgCount = 1) and
    VarIsArray(AMotor.GetInputArgAsVariant(0)) then
  begin
    aValores := LeerArray(AMotor);
    iInicio := VarArrayLowBound(aValores, 1);
    SetLength(aObjetos, VarArrayHighBound(aValores, 1) - iInicio + 1);
    for i := 0 to High(aObjetos) do
    begin
      aObjetos[i] := VarToObject(aValores[iInicio + i]);
    end;
  end
  else
  begin
    SetLength(aObjetos, AMotor.InputArgCount);
    for i := 0 to High(aObjetos) do
    begin
      aObjetos[i] := AMotor.GetInputArgAsObject(i);
    end;
  end;
  for i := 0 to High(aObjetos) do
  begin
    ValidarObjeto(aObjetos[i], oTipo);
  end;
  AMotor.ReturnOutputArgAsVariant(ExportarObjetos(aObjetos));
end;

procedure TBibliotecaColecciones.BuscarObjeto(AMotor: TatVirtualMachine);
var
  aValores: Variant;
  oValor: TObject;
  i, iResultado: Integer;
begin
  aValores := LeerArray(AMotor);
  oValor := AMotor.GetInputArgAsObject(1);
  ValidarObjeto(oValor, TipoObjeto(AMotor));
  i := VarArrayLowBound(aValores, 1);
  iResultado := -1;
  while (iResultado < 0) and (i <= VarArrayHighBound(aValores, 1)) do
  begin
    if VarToObject(aValores[i]) = oValor then
    begin
      iResultado := i;
    end;
    Inc(i);
  end;
  AMotor.ReturnOutputArg(iResultado);
end;

procedure TBibliotecaColecciones.Elemento(AMotor: TatVirtualMachine);
var
  oLista: TListaReferencias;
  iIndice: Integer;
begin
  oLista := AMotor.CurrentObject as TListaReferencias;
  iIndice := AMotor.GetInputArgAsInteger(0);
  AMotor.ReturnOutputArg(ObjectToVar(oLista.FValores[iIndice]));
end;

procedure TBibliotecaColecciones.RegistrarObjetos(ATipo: TClass);
var
  oLista, oArray: TatClass;
  sTipo: string;
begin
  sTipo := ATipo.ClassName;
  if Scripter.ClassByName(sTipo) = nil then
  begin
    Scripter.DefineClass(ATipo);
  end;
  oLista := Scripter.DefineClassByRTTI(TListaReferencias, NombreLista(sTipo));
  oLista.MethodByName('Agregar').UpdateParameterHints('Valor: ' + sTipo);
  oLista.MethodByName('Asignar').UpdateParameterHints(
    'Indice: Integer; Valor: ' + sTipo);
  oLista.MethodByName('Contiene').UpdateParameterHints('Valor: ' + sTipo);
  oLista.DefineMethod('Create', 0, tkClass, TListaReferencias,
    CrearLista, True);
  oLista.DefineMethod('Elemento', 1, tkClass, ATipo, Elemento,
    False, 0, 'Indice: Integer');

  RegistrarDiccionario<Integer, TObject>('Integer', sTipo);
  RegistrarDiccionario<Int64, TObject>('Int64', sTipo);
  RegistrarDiccionario<string, TObject>('string', sTipo);
  RegistrarDiccionario<Double, TObject>('Double', sTipo);
  RegistrarDiccionario<Boolean, TObject>('Boolean', sTipo);

  // Al resolver A[i].Propiedad, TMS consulta la clase declarada de A.
  // El índice lo gestiona el array, incluso para clases como TStringList.
  oArray := Scripter.DefineClass(ATipo, 'TArray_' + sTipo + '_');
  oArray.DefaultProperty := nil;
  oArray.DefineMethod('Create', High(Byte), tkVariant, nil,
    CrearArrayObjetos, True, High(Byte));
  oArray.DefineMethod('IndexOf', 2, tkInteger, nil, BuscarObjeto, True,
    0, 'Valores: array of ' + sTipo + '; Valor: ' + sTipo);
end;

procedure TBibliotecaColecciones.RegistrarComponentes(AIDE: TIDEEngine);
var
  i: Integer;
begin
  for i := 0 to AIDE.RegisteredComps.Count - 1 do
  begin
    RegistrarObjetos(AIDE.RegisteredComps[i].CompClass);
  end;
end;

constructor TListaScript<T>.Create;
begin
  inherited Create;
  FValores := TList<T>.Create;
end;

destructor TListaScript<T>.Destroy;
begin
  FValores.Free;
  inherited;
end;

function TListaScript<T>.ObtenerCantidad: Integer;
begin
  Result := FValores.Count;
end;

procedure TListaScript<T>.Agregar(const AValor: T);
begin
  FValores.Add(AValor);
end;

function TListaScript<T>.Elemento(AIndice: Integer): T;
begin
  Result := FValores[AIndice];
end;

procedure TListaScript<T>.Asignar(AIndice: Integer; const AValor: T);
begin
  FValores[AIndice] := AValor;
end;

procedure TListaScript<T>.Eliminar(AIndice: Integer);
begin
  FValores.Delete(AIndice);
end;

function TListaScript<T>.Contiene(const AValor: T): Boolean;
begin
  Result := FValores.Contains(AValor);
end;

procedure TListaScript<T>.Ordenar;
begin
  FValores.Sort;
end;

procedure TListaScript<T>.Vaciar;
begin
  FValores.Clear;
end;

function TListaScript<T>.ComoArray: Variant;
var
  i: Integer;
begin
  // TMS convierte un array dinámico vacío devuelto por RTTI en un valor nulo.
  Result := VarArrayCreate([0, FValores.Count - 1], varVariant);
  for i := 0 to FValores.Count - 1 do
  begin
    Result[i] := TValue.From<T>(FValores[i]).AsVariant;
  end;
end;

constructor TDiccionarioScript<TClave, TValor>.Create;
begin
  inherited Create;
  FValores := TDictionary<TClave, TValor>.Create;
end;

procedure TDiccionarioScript<TClave, TValor>.QuitarComponente(
  AComponente: TComponent);
var
  vClave: TClave;
begin
  // La misma instancia puede estar asociada a más de una clave.
  for vClave in FValores.Keys.ToArray do
  begin
    if TValue.From<TValor>(FValores[vClave]).AsObject = AComponente then
    begin
      FValores.Remove(vClave);
    end;
  end;
end;

procedure TDiccionarioScript<TClave, TValor>.ComprobarValor(AValor: TValor);
var
  oValor: TObject;
begin
  if Assigned(FTipoObjeto) then
  begin
    oValor := TValue.From<TValor>(AValor).AsObject;
    ValidarObjeto(oValor, FTipoObjeto);
    Observar(oValor, FObservador);
  end;
end;

destructor TDiccionarioScript<TClave, TValor>.Destroy;
begin
  FObservador.Free;
  FValores.Free;
  inherited;
end;

function TDiccionarioScript<TClave, TValor>.ObtenerCantidad: Integer;
begin
  Result := FValores.Count;
end;

function TDiccionarioScript<TClave, TValor>.Leer(AClave: TClave): TValor;
begin
  Result := FValores[AClave];
end;

procedure TDiccionarioScript<TClave, TValor>.Add(AClave: TClave;
  AValor: TValor);
begin
  ComprobarValor(AValor);
  FValores.Add(AClave, AValor);
end;

procedure TDiccionarioScript<TClave, TValor>.AddOrSetValue(AClave: TClave;
  AValor: TValor);
begin
  ComprobarValor(AValor);
  FValores.AddOrSetValue(AClave, AValor);
end;

function TDiccionarioScript<TClave, TValor>.ContainsKey(
  AClave: TClave): Boolean;
begin
  Result := FValores.ContainsKey(AClave);
end;

procedure TBibliotecaColecciones.BuscarValor<TClave, TValor>(
  AMotor: TatVirtualMachine);
var
  oDatos: TDiccionarioScript<TClave, TValor>;
  vClave: TClave;
  vValor: TValor;
  bExiste: Boolean;
begin
  oDatos := AMotor.CurrentObject as TDiccionarioScript<TClave, TValor>;
  vClave := TArrayScript<TClave>.Convertir(AMotor.GetInputArgAsVariant(0));
  bExiste := oDatos.FValores.TryGetValue(vClave, vValor);
  if TypeInfo(TValor) = TypeInfo(TObject) then
  begin
    AMotor.SetInputArg(1, ObjectToVar(TValue.From<TValor>(vValor).AsObject));
  end
  else
  begin
    AMotor.SetInputArg(1, TValue.From<TValor>(vValor).AsVariant);
  end;
  AMotor.ReturnOutputArg(bExiste);
end;

procedure TBibliotecaColecciones.RegistrarDiccionario<TClave, TValor>(
  const AClave, AValor: string);
var
  oClase: TatClass;
  oItems: TatProperty;
begin
  oClase := Scripter.DefineClassByRTTI(TDiccionarioScript<TClave, TValor>,
    'TDictionary_' + AClave + '_' + AValor + '_');
  if TypeInfo(TValor) = TypeInfo(TObject) then
  begin
    oItems := oClase.PropertyByName('Items');
    oClase.DefaultProperty := oClase.DefineProp('Items', tkClass,
      TMachineProc(oItems.Getter), TMachineProc(oItems.Setter),
      Scripter.ClassByName(AValor).ClassRef, False, 1);
    oClase.DefineMethod('Create', 0, tkClass,
      TDiccionarioScript<TClave, TObject>, CrearDiccionarioObjetos<TClave>,
      True);
    oClase.MethodByName('Add').UpdateParameterHints(
      'Clave: ' + AClave + '; Valor: ' + AValor);
    oClase.MethodByName('AddOrSetValue').UpdateParameterHints(
      'Clave: ' + AClave + '; Valor: ' + AValor);
    oClase.MethodByName('ContainsValue').UpdateParameterHints(
      'Valor: ' + AValor);
  end
  else
    oClase.DefineMethod('Create', 0, tkClass,
      TDiccionarioScript<TClave, TValor>, CrearDiccionario<TClave, TValor>,
      True);
  // La salida puede venir sin inicializar. No se convierte antes de buscar.
  oClase.DefineMethod('TryGetValue', 2, tkEnumeration, nil,
    BuscarValor<TClave, TValor>, False, 0,
    'Clave: ' + AClave + '; Valor: ' + AValor).SetVarArgs([1]);
end;

function TDiccionarioScript<TClave, TValor>.ContainsValue(
  AValor: TValor): Boolean;
begin
  Result := FValores.ContainsValue(AValor);
end;

function TDiccionarioScript<TClave, TValor>.ObtenerClaves: Variant;
begin
  Result := TArrayScript<TClave>.Exportar(FValores.Keys.ToArray);
end;

function TDiccionarioScript<TClave, TValor>.ObtenerValores: Variant;
begin
  if TypeInfo(TValor) = TypeInfo(TObject) then
  begin
    Result := ExportarObjetos(
      TDiccionarioScript<TClave, TObject>(Self).FValores.Values.ToArray);
  end
  else
  begin
    Result := TArrayScript<TValor>.Exportar(FValores.Values.ToArray);
  end;
end;

procedure TDiccionarioScript<TClave, TValor>.Remove(AClave: TClave);
begin
  FValores.Remove(AClave);
end;

procedure TDiccionarioScript<TClave, TValor>.Clear;
begin
  FValores.Clear;
  if Assigned(FObservador) then
  begin
    FreeAndNil(FObservador);
    FObservador := TObservadorReferencias.Create(nil);
    FObservador.FAlLiberar := QuitarComponente;
  end;
end;

procedure TBibliotecaColecciones.RegistrarTipos<T>(const ATipo: string);
var
  oArray: TatClass;
begin
  Scripter.DefineClassByRTTI(TListaScript<T>, NombreLista(ATipo))
    .DefineMethod('Create', 0, tkClass, TListaScript<T>, CrearListaSimple<T>,
      True);
  RegistrarDiccionario<T, Integer>(ATipo, 'Integer');
  RegistrarDiccionario<T, Int64>(ATipo, 'Int64');
  RegistrarDiccionario<T, string>(ATipo, 'string');
  RegistrarDiccionario<T, Double>(ATipo, 'Double');
  RegistrarDiccionario<T, Boolean>(ATipo, 'Boolean');

  oArray := Scripter.DefineClass(TArrayScript<T>, 'TArray_' + ATipo + '_');
  oArray.DefineMethod('Create', High(Byte), tkVariant, nil,
    CrearArray<T>, True, High(Byte));
  oArray.DefineMethod('Sort', 1, tkNone, nil, OrdenarArray<T>, True,
    0, 'var Valores: array of ' + ATipo).SetVarArgs([0]);
  oArray.DefineMethod('IndexOf', 2, tkInteger, nil, BuscarArray<T>, True,
    0, 'Valores: array of ' + ATipo + '; Valor: ' + ATipo);
end;

class function TArrayScript<T>.Convertir(const AValor: Variant): T;
var
  vTipo: TVarType;
begin
  vTipo := VarType(TValue.From<T>(Default(T)).AsVariant);
  if VarIsNull(AValor) or VarIsEmpty(AValor) or
    (VarIsStr(AValor) <> (vTipo = varUString)) or
    (VarIsType(AValor, varBoolean) <> (vTipo = varBoolean)) or
    ((vTipo in [varInteger, varInt64]) and not VarIsOrdinal(AValor)) then
  begin
    raise EArgumentException.Create('Tipo de elemento incorrecto.');
  end;
  Result := TValue.FromVariant(VarAsType(AValor, vTipo)).AsType<T>;
end;

class function TArrayScript<T>.Leer(const AValores: Variant): TArray<T>;
var
  i, iInicio: Integer;
begin
  iInicio := VarArrayLowBound(AValores, 1);
  SetLength(Result, VarArrayHighBound(AValores, 1) - iInicio + 1);
  for i := 0 to High(Result) do
  begin
    Result[i] := Convertir(AValores[iInicio + i]);
  end;
end;

class function TArrayScript<T>.Exportar(const AValores: TArray<T>): Variant;
var
  i: Integer;
  vTipo: TVarType;
begin
  vTipo := VarType(TValue.From<T>(Default(T)).AsVariant);
  // Los arrays de automatización almacenan las cadenas como BSTR.
  if vTipo = varUString then
  begin
    vTipo := varOleStr;
  end;
  Result := VarArrayCreate([0, High(AValores)], vTipo);
  for i := 0 to High(AValores) do
  begin
    Result[i] := TValue.From<T>(AValores[i]).AsVariant;
  end;
end;

procedure TBibliotecaColecciones.CrearArray<T>(AMotor: TatVirtualMachine);
var
  i: Integer;
  aValores: TArray<T>;
begin
  if (AMotor.InputArgCount = 1) and
    VarIsArray(AMotor.GetInputArgAsVariant(0)) then
  begin
    aValores := TArrayScript<T>.Leer(LeerArray(AMotor));
  end
  else
  begin
    SetLength(aValores, AMotor.InputArgCount);
    for i := 0 to High(aValores) do
    begin
      aValores[i] := TArrayScript<T>.Convertir(AMotor.GetInputArgAsVariant(i));
    end;
  end;
  AMotor.ReturnOutputArgAsVariant(TArrayScript<T>.Exportar(aValores));
end;

procedure TBibliotecaColecciones.OrdenarArray<T>(AMotor: TatVirtualMachine);
var
  aValores: TArray<T>;
begin
  aValores := TArrayScript<T>.Leer(LeerArray(AMotor));
  TArray.Sort<T>(aValores);
  AMotor.SetInputArgValue(0,
    TValue.From<Variant>(TArrayScript<T>.Exportar(aValores)));
end;

procedure TBibliotecaColecciones.BuscarArray<T>(AMotor: TatVirtualMachine);
var
  aValores: TArray<T>;
  vValor: T;
begin
  aValores := TArrayScript<T>.Leer(LeerArray(AMotor));
  vValor := TArrayScript<T>.Convertir(AMotor.GetInputArgAsVariant(1));
  AMotor.ReturnOutputArg(Integer(TArray.IndexOf<T>(aValores, vValor)));
end;

constructor TDiccionarioTexto.Create;
begin
  inherited Create;
  FValores := TDictionary<string, Variant>.Create;
end;

destructor TDiccionarioTexto.Destroy;
begin
  FValores.Free;
  inherited;
end;

function TDiccionarioTexto.ObtenerCantidad: Integer;
begin
  Result := FValores.Count;
end;

procedure TDiccionarioTexto.Asignar(const AClave: string; AValor: Variant);
begin
  FValores.AddOrSetValue(AClave, AValor);
end;

function TDiccionarioTexto.Valor(const AClave: string): Variant;
begin
  Result := FValores[AClave];
end;

function TDiccionarioTexto.Contiene(const AClave: string): Boolean;
begin
  Result := FValores.ContainsKey(AClave);
end;

procedure TDiccionarioTexto.Eliminar(const AClave: string);
begin
  FValores.Remove(AClave);
end;

procedure TDiccionarioTexto.Vaciar;
begin
  FValores.Clear;
end;

class function TBibliotecaColecciones.LibraryName: string;
begin
  Result := 'Colecciones';
end;

procedure TBibliotecaColecciones.Init;
begin
  RegistrarTipos<Integer>('Integer');
  RegistrarTipos<string>('string');
  RegistrarTipos<Int64>('Int64');
  RegistrarTipos<Double>('Double');
  RegistrarTipos<Boolean>('Boolean');
  RegistrarObjetos(TObject);
  RegistrarObjetos(TComponent);
  RegistrarObjetos(TStringList);
  if (Scripter is TIDEScripter) and
    Assigned(TIDEScripter(Scripter).Engine) then
  begin
    RegistrarComponentes(TIDEScripter(Scripter).Engine);
  end;
  Scripter.DefineClassByRTTI(TDiccionarioTexto);
  Scripter.DefineMethod('SumarEnteros', 1, tkInt64, nil, SumarEnteros,
    False, 0, 'Valores: array of Integer');
  Scripter.DefineMethod('OrdenarEnteros', 1, tkVariant, nil, OrdenarEnteros,
    False, 0, 'Valores: array of Integer');
  Scripter.DefineMethod('OrdenarTextos', 1, tkVariant, nil, OrdenarTextos,
    False, 0, 'Valores: array of string');
end;

function LeerArray(AMotor: TatVirtualMachine): Variant;
begin
  Result := AMotor.GetInputArgAsVariant(0);
  if VarArrayDimCount(Result) <> 1 then
  begin
    raise EArgumentException.Create('Se requiere un array de una dimensión.');
  end;
end;

function LeerEnteros(AMotor: TatVirtualMachine): TArray<Integer>;
var
  aValores, vValor: Variant;
  i, iInicio: Integer;
begin
  aValores := LeerArray(AMotor);
  iInicio := VarArrayLowBound(aValores, 1);
  SetLength(Result, VarArrayHighBound(aValores, 1) - iInicio + 1);
  for i := 0 to High(Result) do
  begin
    vValor := aValores[iInicio + i];
    if not VarIsOrdinal(vValor) or VarIsType(vValor, varBoolean) then
    begin
      raise EArgumentException.CreateFmt(
        'Se esperaba un entero en la posición %d.', [iInicio + i]);
    end;
    Result[i] := vValor;
  end;
end;

procedure TBibliotecaColecciones.SumarEnteros(AMotor: TatVirtualMachine);
var
  iValor: Integer;
  iSuma: Int64;
begin
  iSuma := 0;
  for iValor in LeerEnteros(AMotor) do
  begin
    Inc(iSuma, iValor);
  end;
  AMotor.ReturnOutputArg(iSuma);
end;

procedure TBibliotecaColecciones.OrdenarEnteros(AMotor: TatVirtualMachine);
var
  aEnteros: TArray<Integer>;
  aResultado: Variant;
  i: Integer;
begin
  aEnteros := LeerEnteros(AMotor);
  TArray.Sort<Integer>(aEnteros);
  aResultado := VarArrayCreate([0, High(aEnteros)], varVariant);
  for i := 0 to High(aEnteros) do
  begin
    aResultado[i] := aEnteros[i];
  end;
  AMotor.ReturnOutputArgAsVariant(aResultado);
end;

procedure TBibliotecaColecciones.OrdenarTextos(AMotor: TatVirtualMachine);
var
  aValores, aResultado, vValor: Variant;
  aTextos: TArray<string>;
  i, iInicio: Integer;
begin
  aValores := LeerArray(AMotor);
  iInicio := VarArrayLowBound(aValores, 1);
  SetLength(aTextos, VarArrayHighBound(aValores, 1) - iInicio + 1);
  for i := 0 to High(aTextos) do
  begin
    vValor := aValores[iInicio + i];
    if not VarIsStr(vValor) then
    begin
      raise EArgumentException.CreateFmt(
        'Se esperaba un texto en la posición %d.', [iInicio + i]);
    end;
    aTextos[i] := vValor;
  end;
  TArray.Sort<string>(aTextos);
  aResultado := VarArrayCreate([0, High(aTextos)], varVariant);
  for i := 0 to High(aTextos) do
  begin
    aResultado[i] := aTextos[i];
  end;
  AMotor.ReturnOutputArgAsVariant(aResultado);
end;

initialization
  RegisterScripterLibrary(TBibliotecaColecciones, True);

finalization
  UnregisterScripterLibrary(TBibliotecaColecciones);

end.
