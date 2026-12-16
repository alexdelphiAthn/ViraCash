{ Literales visibles de los archivos de consultoría. El mismo recorrido
  sirve para inventariarlos y para localizar la copia de ejecución. }
unit inLibLiteralesProyecto;

interface

uses
  System.JSON, System.Generics.Collections;

const
  ClaveIdiomasProyecto = 'idiomas.json';
  PrefijoLiteral = '@literal.';

type
  TMemoriaTraduccion = class(TDictionary<string, string>)
  public
    procedure Incorporar(const AOriginal, ATraduccion: string);
    procedure Leer(ACatalogo: TJSONObject; const AIdioma: string);
  end;

function CatalogoProyecto(AArchivos: TJSONObject): TJSONObject;
function TextoFila(AFila: TJSONValue; const AIdioma: string): string;
procedure AnotarLiteral(ACatalogo: TJSONObject; const AOriginal: string;
  const AClave: string = '');
function TraducirLiteral(ACatalogo: TJSONObject;
  const AOriginal, AIdioma: string): string;
function ProcesarLiterales(ACatalogo: TJSONObject;
  const AArchivo, ATexto, AIdioma: string): string;

implementation

uses
  System.SysUtils, System.Hash, System.RegularExpressions,
  inLibTraduccionesIntf, inLibFichaConsultoria;

function CatalogoProyecto(AArchivos: TJSONObject): TJSONObject;
var
  Nodo: TJSONValue;
begin
  Result := nil;
  if Assigned(AArchivos) then
  begin
    Nodo := AArchivos.GetValue(ClaveIdiomasProyecto);
    if Nodo is TJSONObject then
      Result := TJSONObject(Nodo);
  end;
end;

function TextoFila(AFila: TJSONValue; const AIdioma: string): string;
begin
  Result := '';
  if AFila is TJSONObject then
    Result := AFila.GetValue<string>(AIdioma, '');
end;

procedure TMemoriaTraduccion.Incorporar(const AOriginal, ATraduccion: string);
var
  Existente: string;
begin
  if (Trim(AOriginal) <> '') and (Trim(ATraduccion) <> '') then
    if not TryGetValue(AOriginal, Existente) then
      Add(AOriginal, ATraduccion)
    else if Existente <> ATraduccion then
      // Un texto con dos traducciones requiere decisión humana.
      Items[AOriginal] := '';
end;

procedure TMemoriaTraduccion.Leer(ACatalogo: TJSONObject;
  const AIdioma: string);
var
  Par: TJSONPair;
begin
  if Assigned(ACatalogo) then
    for Par in ACatalogo do
      Incorporar(TextoFila(Par.JsonValue, IDIOMA_ESPANOL),
        TextoFila(Par.JsonValue, AIdioma));
end;

function ClaveLiteral(const AOriginal: string): string;
begin
  Result := PrefijoLiteral + THashSHA2.GetHashString(AOriginal);
end;

procedure AnotarLiteral(ACatalogo: TJSONObject; const AOriginal,
  AClave: string);
var
  Clave: string;
  Fila: TJSONValue;
begin
  if Trim(AOriginal) <> '' then
  begin
    Clave := AClave;
    if Clave = '' then
      Clave := ClaveLiteral(AOriginal);
    Fila := ACatalogo.GetValue(Clave);
    if Fila = nil then
    begin
      Fila := TJSONObject.Create;
      ACatalogo.AddPair(Clave, Fila);
    end;
    if (Fila is TJSONObject) and
      (TextoFila(Fila, IDIOMA_ESPANOL) = '') then
    begin
      TJSONObject(Fila).RemovePair(IDIOMA_ESPANOL).Free;
      TJSONObject(Fila).AddPair(IDIOMA_ESPANOL, AOriginal);
    end;
  end;
end;

function TraducirLiteral(ACatalogo: TJSONObject;
  const AOriginal, AIdioma: string): string;
var
  Valor: string;
begin
  Result := AOriginal;
  if Assigned(ACatalogo) and (AOriginal <> '') then
  begin
    Valor := TextoFila(ACatalogo.GetValue(ClaveLiteral(AOriginal)), AIdioma);
    if Trim(Valor) <> '' then
      Result := Valor;
  end;
end;

const
  Cadena = '''(?:''''|[^''\r\n])*''';
  Fragmento = '(?:' + Cadena + '|#[0-9]{1,5})';
  Literal = Fragmento + '(?:\s*(?:\+\s*)?' + Fragmento + ')*';
  Comentario = '//[^\r\n]*|\{[^}]*\}|\(\*[\s\S]*?\*\)';
  // Consumir también las cadenas ajenas a la interfaz, para no interpretar
  // como código lo que está dentro de un comentario o una consulta.
  PatronScript = '(?i)' + Comentario + '|' + Cadena +
    '|\bIdiomas\s*\.\s*Texto\s*\(\s*(' + Cadena + ')\s*,\s*(' +
    Literal + ')(?=\s*\))' +
    '|(?:\b(?:ShowMessage|MessageDlg|InputQuery|InputBox)\s*\(\s*' +
    '|\b(?:Error|Caption|Hint|DisplayLabel|TextHint)\s*:=\s*)' +
    '(' + Literal + ')(?=\s*[,;)]|\s+else\b|\s+end\b)';
  PatronFormulario = '(?im)^\s*(?:\w+\.)*' +
    '(?:Caption|Hint|DisplayLabel|TextHint|NullText)\s*=\s*' +
    '(' + Literal + ')(?=[ \t]*\r?$)';

function Decodificar(const ALiteral: string): string;
var
  Parte: TMatch;
  Codigo: Integer;
begin
  Result := '';
  for Parte in TRegEx.Matches(ALiteral, Fragmento) do
    if Parte.Value[1] = '#' then
    begin
      Codigo := StrToInt(Copy(Parte.Value, 2, MaxInt));
      if Codigo <= High(Word) then
        Result := Result + Char(Codigo);
    end
    else
      Result := Result + AnsiDequotedStr(Parte.Value, '''');
end;

function ProcesarLiterales(ACatalogo: TJSONObject;
  const AArchivo, ATexto, AIdioma: string): string;
var
  Patron, Original, Valor, Clave: string;
  M: TMatch;
  Grupo: TGroup;
  Formulario: Boolean;
  Desde: Integer;
begin
  Result := ATexto;
  Formulario := SameText(ExtractFileExt(AArchivo), '.sfm');
  if Formulario then
    Patron := PatronFormulario
  else
    Patron := PatronScript;
  if Assigned(ACatalogo) and (Formulario or
    SameText(ExtractFileExt(AArchivo), '.psc')) then
  begin
    Desde := 1;
    Result := '';
    for M in TRegEx.Matches(ATexto, Patron) do
      if M.Groups.Count > 1 then
      begin
        Clave := '';
        if Formulario then
          Grupo := M.Groups[1]
        else if M.Groups[1].Length > 0 then
        begin
          Clave := Decodificar(M.Groups[1].Value);
          Grupo := M.Groups[2];
        end
        else
          Grupo := M.Groups[3];
        if Grupo.Length > 0 then
        begin
          Original := Decodificar(Grupo.Value);
          if AIdioma = '' then
            AnotarLiteral(ACatalogo, Original, Clave)
          else if Clave = '' then
          begin
            Valor := TraducirLiteral(ACatalogo, Original, AIdioma);
            if Valor <> Original then
            begin
              Result := Result + Copy(ATexto, Desde, Grupo.Index - Desde);
              if Formulario then
                Result := Result + LiteralDfm(Valor)
              else
                // El texto traducido es un dato, nunca código Pascal.
                Result := Result + 'Idiomas.Texto(' +
                  QuotedStr(ClaveLiteral(Original)) + ', ' + Grupo.Value + ')';
              Desde := Grupo.Index + Grupo.Length;
            end;
          end;
        end;
      end;
    Result := Result + Copy(ATexto, Desde, MaxInt);
  end;
end;

end.
