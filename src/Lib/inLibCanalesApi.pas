unit inLibCanalesApi;

interface

uses
  System.SysUtils, System.JSON, System.Generics.Collections,
  System.SyncObjs;

type
  ECanal = class(Exception);
  ETemporal = class(ECanal);
  TDatosCanal = class
  private
    FObjetos: TObjectList<TJSONValue>;
  public
    constructor Create;
    destructor Destroy; override;
    function Guardar(V: TJSONValue): TJSONValue;
    function Json(const S: string): TJSONValue;
    function Lista(V: TJSONValue; const Ruta: string): TJSONArray;
  end;

  TCanal = class(TDatosCanal)
  private
    FToken: string;
  protected
    function Secreto(const Nombre: string): string;
    function Peticion(const Metodo, URL, Cuerpo, Cabecera: string;
      Formulario: Boolean = False; Permite404: Boolean = False): TJSONValue;
    function Config(const Nombre: string): string;
    function Titulo: string;
    function Descripcion: string;
    function Idioma: string;
    function Cantidad(const SKU: string): string;
    property Token: string read FToken write FToken;
  public
    Cuenta, Ficha: TJSONValue;
    Variantes, Opciones, Textos, Fotos, Propiedades: TJSONArray;
    Articulo, Categoria, Clave, Operacion, Identificador: string;
    URLBase, Inicio, Fin, Pagina, Siguiente: string;
    Pedidos: TJSONArray;
    Parada: TEvent;
    Espera: Integer;
    procedure Preparar; virtual; abstract;
    procedure Enviar; virtual; abstract;
    procedure Recibir; virtual; abstract;
    procedure Anotar(const Externo: string; Origen: TJSONValue);
  end;

function Valor(V: TJSONValue; const Ruta: string): string;
function Campo(V: TJSONValue; const Ruta: string): TJSONValue;
function Q(const S: string): string;
function Obj(const Pares: array of string): string;
function Vector(const Elementos: string): string;
procedure Sumar(var Lista: string; const Elemento: string);
procedure Exigir(Valido: Boolean; const Error: string);
function URLCod(const S: string): string;
function DecimalCanal(const S: string): Currency;
function Numero(N: Currency): string;
function Primero(const S, Otro: string): string;

implementation

uses
  System.Classes, System.Net.HttpClient, System.Net.URLClient,
  System.NetEncoding, System.NetConsts, System.Math, System.StrUtils;

function Primero(const S, Otro: string): string;
begin
  Result := S;
  if Result = '' then
    Result := Otro;
end;

function DecimalCanal(const S: string): Currency;
begin
  Exigir(TryStrToCurr(S, Result, TFormatSettings.Invariant),
    'IMPORTE_INVALIDO');
end;

function Numero(N: Currency): string;
begin
  Result := CurrToStr(N, TFormatSettings.Invariant);
end;

function Campo(V: TJSONValue; const Ruta: string): TJSONValue;
begin
  Result := nil;
  if Assigned(V) then
    Result := V.FindValue(Ruta);
  if Result is TJSONNull then
    Result := nil;
end;

function Valor(V: TJSONValue; const Ruta: string): string;
var
  Dato: TJSONValue;
begin
  Result := '';
  Dato := Campo(V, Ruta);
  if Assigned(Dato) then
    Result := Dato.Value;
end;

function Q(const S: string): string;
var
  Texto: TJSONString;
begin
  Texto := TJSONString.Create(S);
  try
    Result := Texto.ToJSON;
  finally
    Texto.Free;
  end;
end;

procedure Sumar(var Lista: string; const Elemento: string);
begin
  if Lista <> '' then
    Lista := Lista + ',';
  Lista := Lista + Elemento;
end;

function Vector(const Elementos: string): string;
begin
  Result := '[' + Elementos + ']';
end;

function Obj(const Pares: array of string): string;
var
  I: Integer;
begin
  I := 0;
  Result := '';
  while I < Length(Pares) do
  begin
    if Pares[I+1] <> '' then
      Sumar(Result, Q(Pares[I]) + ':' + Pares[I+1]);
    Inc(I, 2);
  end;
  Result := '{' + Result + '}';
end;

procedure Exigir(Valido: Boolean; const Error: string);
begin
  if not Valido then
    raise ECanal.Create(Error);
end;

function URLCod(const S: string): string;
begin
  Result := TNetEncoding.URL.Encode(S).Replace('+', '%20')
    .Replace('/', '%2F');
end;

constructor TDatosCanal.Create;
begin
  inherited;
  FObjetos := TObjectList<TJSONValue>.Create;
end;

destructor TDatosCanal.Destroy;
begin
  FObjetos.Free;
  inherited;
end;

function TDatosCanal.Guardar(V: TJSONValue): TJSONValue;
begin
  Exigir(Assigned(V), 'JSON_INVALIDO');
  FObjetos.Add(V);
  Result := V;
end;

function TDatosCanal.Json(const S: string): TJSONValue;
begin
  Result := Guardar(TJSONObject.ParseJSONValue(S));
end;

function TDatosCanal.Lista(V: TJSONValue; const Ruta: string): TJSONArray;
var
  Dato: TJSONValue;
begin
  Dato := Campo(V, Ruta);
  if not Assigned(Dato) then
    Dato := Guardar(TJSONArray.Create);
  Exigir(Dato is TJSONArray, 'LISTA_INVALIDA');
  Result := TJSONArray(Dato);
end;

function TCanal.Config(const Nombre: string): string;
begin
  Result := Valor(Cuenta, Nombre);
end;

function TCanal.Idioma: string;
begin
  Result := Config('IDIOMA_MPCON');
end;

function TCanal.Titulo: string;
var
  T: TJSONValue;
begin
  Result := Valor(Ficha, 'DESCRIPCION_ART');
  for T in Textos do
    if Valor(T, 'IDIOMA_MPTXT') = Idioma then
      Result := Primero(Valor(T, 'TITULO_MPTXT'), Result);
end;

function TCanal.Descripcion: string;
var
  T: TJSONValue;
begin
  Result := '';
  for T in Textos do
    if Valor(T, 'IDIOMA_MPTXT') = Idioma then
      Result := Valor(T, 'DESCRIPCION_MPTXT');
end;

function TCanal.Cantidad(const SKU: string): string;
var
  V: TJSONValue;
begin
  Result := '0';
  for V in Variantes do
    if Valor(V, 'SKU') = SKU then
      Result := StrToInt64(Valor(V, 'STOCK')).ToString;
end;

procedure TCanal.Anotar(const Externo: string; Origen: TJSONValue);
begin
  Exigir((Externo <> '') and (TEncoding.UTF8.GetByteCount(Externo) <= 512),
    'ID_PEDIDO_INVALIDO');
  Pedidos.AddElement(TJSONObject.Create.AddPair('id', Externo)
    .AddPair('origen', Origen.Clone as TJSONValue));
end;

function TCanal.Secreto(const Nombre: string): string;
begin
  Result := GetEnvironmentVariable('VIRACASH_CANAL_' +
    Config('ID_MPCON') + '_' + Nombre);
  Exigir(Result <> '', 'FALTA_' + Nombre);
end;

function TCanal.Peticion(const Metodo, URL, Cuerpo, Cabecera: string;
  Formulario, Permite404: Boolean): TJSONValue;
var
  Cliente: THTTPClient;
  Contenido: TStringStream;
  Resp: IHTTPResponse;
  Estado: Integer;
  Destino: string;
{$IFDEF DEBUG}
  Puerto: Integer;
{$ENDIF}
begin
  Destino := URL;
{$IFDEF DEBUG}
  Puerto := StrToIntDef(GetEnvironmentVariable('VC_QA_PUERTO_CANALES'), 0);
  if Puerto <> 0 then
  begin
    Exigir((Token = 'prueba-local') and (Puerto > 0) and (Puerto < 65536),
      'SIMULADOR_SOLO_PRUEBAS');
    Destino := 'http://127.0.0.1:' + Puerto.ToString +
      Copy(URL, Pos('/', URL, 9), MaxInt);
  end;
{$ENDIF}
  if Parada.WaitFor(0) = wrSignaled then
    raise ETemporal.Create('CIERRE');
  Cliente := THTTPClient.Create;
  try
    Cliente.HandleRedirects := False;
    Cliente.ConnectionTimeout := 5000;
    Cliente.ResponseTimeout := 20000;
    Cliente.SendTimeout := 15000;
    if Cabecera <> '' then
      Cliente.CustomHeaders[Cabecera] := Token;
    Cliente.ContentType := IfThen(Formulario,
      'application/x-www-form-urlencoded', 'application/json');
    Contenido := nil;
    if Cuerpo <> '' then
      Contenido := TStringStream.Create(Cuerpo, TEncoding.UTF8);
    try
      try
        Resp := Cliente.Execute(Metodo, Destino, Contenido) as IHTTPResponse;
      except
        on E: ENetException do
          raise ETemporal.Create('CONEXION_INTERRUMPIDA');
      end;
      Estado := Resp.StatusCode;
      if (Estado = 408) or (Estado = 429) or (Estado >= 500) then
      begin
        Espera := EnsureRange(StrToIntDef(Resp.HeaderValue['Retry-After'],
          Espera), Espera, 86400);
        raise ETemporal.Create('HTTP_' + Estado.ToString);
      end;
      Result := nil;
      if not (Permite404 and (Estado = 404)) then
      begin
        Exigir((Estado >= 200) and (Estado < 300), 'HTTP_' + Estado.ToString);
        Result := Json(Resp.ContentAsString(TEncoding.UTF8));
      end;
    finally
      Contenido.Free;
    end;
  finally
    Cliente.Free;
  end;
end;

end.
