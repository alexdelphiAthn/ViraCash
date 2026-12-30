unit UniDataConsultaIA;

interface

uses
  System.SysUtils;

type
  TFuenteIA = (fiVentas, fiHistorico, fiStock, fiArticulos,
    fiPedidos, fiTiendas, fiCatalogo, fiFamilias, fiPagosTpv);
  TConsultaIA = class
  private
    FBase, FConsulta: Pointer;
    FInserciones: array[TFuenteIA] of Pointer;
    FFuentes: set of TFuenteIA;
    FPasos, FFilas: Integer;
    FResultado: TArray<TArray<string>>;
    FLimite: UInt64;
    FJson: string;
    procedure Comprobar(ACodigo: Integer);
    procedure Interna(const ASql: UTF8String);
    procedure Preparar(const ASql: UTF8String; out AConsulta: Pointer);
  public
    constructor Create(const ASql: string);
    destructor Destroy; override;
    function Usa(AFuente: TFuenteIA): Boolean;
    procedure Agregar(AFuente: TFuenteIA; const ATextos: array of string;
      const ANumeros: array of Double);
    function Consultar: string;
    property Resultado: TArray<TArray<string>> read FResultado;
    property Json: string read FJson;
  end;

implementation

uses
  Winapi.Windows, System.StrUtils, System.JSON;

const
  LIB = 'winsqlite3.dll';
  TABLAS: array[TFuenteIA] of string =
    ('ventas', 'historico', 'stock', 'articulos', 'pedidos', 'tiendas',
     'catalogo', 'familias', 'pagos_tpv');
  CAMPOS_VENTA = '(proveedor TEXT,nombre TEXT,articulo TEXT,' +
    'unidades REAL,importe REAL,entradas REAL,coste REAL,beneficio REAL)';
  CAMPOS: array[TFuenteIA] of string = (CAMPOS_VENTA, CAMPOS_VENTA,
    '(proveedor TEXT,nombre TEXT,articulo TEXT,unidades REAL)',
    '(articulo TEXT,descripcion TEXT,variantes INTEGER)',
    '(empresa TEXT,serie TEXT,numero TEXT,linea TEXT,fecha TEXT,' +
    'entrega TEXT,cliente TEXT,almacen TEXT,articulo TEXT,' +
    'descripcion TEXT,sku TEXT,pendiente REAL,cubre REAL)',
    '(empresa TEXT,articulo TEXT,sku TEXT,almacen TEXT,tienda TEXT,' +
    'stock REAL,traspaso REAL,pendiente REAL)',
    '(articulo TEXT,descripcion TEXT,activo TEXT,familia TEXT)',
    '(familia TEXT,nombre TEXT,padre TEXT)',
    '(empresa TEXT,almacen TEXT,caja TEXT,fecha TEXT,tipo TEXT,' +
    'forma TEXT,nombre TEXT,pagos INTEGER,entregado REAL,' +
    'cambio REAL,neto REAL)');
  PARAMS: array[TFuenteIA] of string =
    ('(?,?,?,?,?,?,?,?)', '(?,?,?,?,?,?,?,?)', '(?,?,?,?)', '(?,?,?)',
    '(?,?,?,?,?,?,?,?,?,?,?,?,?)', '(?,?,?,?,?,?,?,?)',
    '(?,?,?,?)', '(?,?,?)', '(?,?,?,?,?,?,?,?,?,?,?)');

{$WARN SYMBOL_PLATFORM OFF}
function sqlite3_open(N: PAnsiChar; out B: Pointer): Integer; cdecl;
  external LIB delayed;
function sqlite3_close(B: Pointer): Integer; cdecl; external LIB delayed;
function sqlite3_prepare_v2(B: Pointer; S: PAnsiChar; N: Integer;
  out Q: Pointer; out R: PAnsiChar): Integer; cdecl; external LIB delayed;
function sqlite3_finalize(Q: Pointer): Integer; cdecl; external LIB delayed;
function sqlite3_step(Q: Pointer): Integer; cdecl; external LIB delayed;
function sqlite3_reset(Q: Pointer): Integer; cdecl; external LIB delayed;
function sqlite3_bind_text(Q: Pointer; I: Integer; S: PAnsiChar;
  N: Integer; D: Pointer): Integer; cdecl; external LIB delayed;
function sqlite3_bind_double(Q: Pointer; I: Integer; D: Double): Integer;
  cdecl; external LIB delayed;
function sqlite3_bind_null(Q: Pointer; I: Integer): Integer;
  cdecl; external LIB delayed;
function sqlite3_column_count(Q: Pointer): Integer;
  cdecl; external LIB delayed;
function sqlite3_column_type(Q: Pointer; I: Integer): Integer;
  cdecl; external LIB delayed;
function sqlite3_column_text(Q: Pointer; I: Integer): PAnsiChar;
  cdecl; external LIB delayed;
function sqlite3_column_name(Q: Pointer; I: Integer): PAnsiChar;
  cdecl; external LIB delayed;
function sqlite3_stmt_readonly(Q: Pointer): Integer;
  cdecl; external LIB delayed;
function sqlite3_set_authorizer(B, A, D: Pointer): Integer;
  cdecl; external LIB delayed;
function sqlite3_limit(B: Pointer; C, V: Integer): Integer;
  cdecl; external LIB delayed;
procedure sqlite3_progress_handler(B: Pointer; N: Integer; P, D: Pointer);
  cdecl; external LIB delayed;

{$WARN SYMBOL_PLATFORM ON}

function Permitir(D: Pointer; Accion: Integer;
  Tabla, Funcion, Base, Contexto: PAnsiChar): Integer; cdecl;
var
  T: TFuenteIA;
begin
  Result := 1;
  case Accion of
    21: Result := 0; // SELECT
    20: // READ
      for T := Low(T) to High(T) do
        if SameText(string(UTF8String(Tabla)), TABLAS[T]) then
        begin
          Include(TConsultaIA(D).FFuentes, T);
          Result := 0;
        end;
    31: // FUNCTION
      if MatchText(string(UTF8String(Funcion)), ['sum', 'avg', 'min',
        'max', 'count', 'total', 'coalesce', 'nullif', 'ifnull', 'abs',
        'round', 'length', 'trim', 'upper', 'lower', 'substr', 'like',
        'rank', 'dense_rank', 'row_number', 'lag', 'lead']) then
        Result := 0;
  end;
end;

function Agotado(D: Pointer): Integer; cdecl;
begin
  Dec(TConsultaIA(D).FPasos);
  Result := Ord((GetTickCount64 > TConsultaIA(D).FLimite) or
    (TConsultaIA(D).FPasos <= 0));
end;

procedure TConsultaIA.Comprobar(ACodigo: Integer);
begin
  if ACodigo <> 0 then
    raise EArgumentException.Create('Revisa la consulta y sus columnas. ' +
      'Solo se acepta una lectura SQL de las fuentes autorizadas.');
end;

procedure TConsultaIA.Preparar(const ASql: UTF8String;
  out AConsulta: Pointer);
var
  Resto: PAnsiChar;
begin
  Comprobar(sqlite3_prepare_v2(FBase, PAnsiChar(ASql), Length(ASql),
    AConsulta, Resto));
  if (AConsulta = nil) or (Trim(string(UTF8String(Resto))) <> '') then
    Comprobar(1);
end;

procedure TConsultaIA.Interna(const ASql: UTF8String);
var
  Q: Pointer;
begin
  Preparar(ASql, Q);
  try
    if sqlite3_step(Q) <> 101 then
      Comprobar(1);
  finally
    sqlite3_finalize(Q);
  end;
end;

constructor TConsultaIA.Create(const ASql: string);
var
  T: TFuenteIA;
begin
  inherited Create;
  if (Length(ASql) > 1600) or (Pos(#0, ASql) > 0) or
    not (StartsText('SELECT ', Trim(ASql)) or
    StartsText('WITH ', Trim(ASql))) then
    Comprobar(1);
  Comprobar(sqlite3_open(':memory:', FBase));
  Interna('PRAGMA temp_store=MEMORY');
  for T := Low(T) to High(T) do
  begin
    Interna(UTF8String('CREATE TABLE ' + TABLAS[T] + CAMPOS[T]));
    Preparar(UTF8String('INSERT INTO ' + TABLAS[T] + ' VALUES ' +
      PARAMS[T]), FInserciones[T]);
  end;
  // El SQL de la IA se prepara solo sobre esta base efímera, sin disco.
  sqlite3_limit(FBase, 0, 16384);
  sqlite3_limit(FBase, 1, 2000);
  sqlite3_limit(FBase, 2, 20);
  sqlite3_limit(FBase, 3, 32);
  sqlite3_limit(FBase, 4, 4);
  sqlite3_limit(FBase, 5, 8000);
  sqlite3_limit(FBase, 7, 0);
  sqlite3_limit(FBase, 8, 128);
  sqlite3_limit(FBase, 9, 0);
  Comprobar(sqlite3_set_authorizer(FBase, @Permitir, Self));
  Preparar(UTF8String(ASql), FConsulta);
  if (sqlite3_stmt_readonly(FConsulta) = 0) or (FFuentes = []) then
    Comprobar(1);
  // Solo las inserciones parametrizadas internas se ejecutan en la carga.
  Comprobar(sqlite3_set_authorizer(FBase, nil, nil));
  sqlite3_limit(FBase, 9, 13);
end;

destructor TConsultaIA.Destroy;
var
  T: TFuenteIA;
begin
  if Assigned(FBase) then
  begin
    sqlite3_finalize(FConsulta);
    for T := Low(T) to High(T) do
      sqlite3_finalize(FInserciones[T]);
    sqlite3_close(FBase);
  end;
  inherited;
end;

function TConsultaIA.Usa(AFuente: TFuenteIA): Boolean;
begin
  Result := AFuente in FFuentes;
end;

procedure TConsultaIA.Agregar(AFuente: TFuenteIA;
  const ATextos: array of string; const ANumeros: array of Double);
var
  Q: Pointer;
  Texto: string;
  Valor: UTF8String;
  Numero: Double;
  I: Integer;
begin
  Inc(FFilas);
  if FFilas > 250000 then
    raise EArgumentException.Create('Demasiadas filas de origen. ' +
      'Selecciona menos fuentes o una sola empresa.');
  Q := FInserciones[AFuente];
  I := 0;
  for Texto in ATextos do
  begin
    Inc(I);
    Valor := UTF8String(Texto);
    Comprobar(sqlite3_bind_text(Q, I, PAnsiChar(Valor), Length(Valor),
      Pointer(-1)));
  end;
  for Numero in ANumeros do
  begin
    Inc(I);
    Comprobar(sqlite3_bind_double(Q, I, Numero));
  end;
  // Una línea sin variante verificada no hereda la cobertura anterior.
  if (AFuente = fiPedidos) and (I = 12) then
    Comprobar(sqlite3_bind_null(Q, 13))
  else if AFuente in [fiVentas, fiHistorico] then
    while I < 8 do
    begin
      Inc(I);
      Comprobar(sqlite3_bind_null(Q, I));
    end;
  if sqlite3_step(Q) <> 101 then
    Comprobar(1);
  Comprobar(sqlite3_reset(Q));
end;

function TConsultaIA.Consultar: string;
var
  Estado, I, Filas, Tipo: Integer;
  Datos: TJSONObject;
  Fila, Tabla: TJSONArray;
  Recortado: Boolean;
  Linea: string;
  Valor: PAnsiChar;

  procedure Celda(const ATexto: string);
  var
    S: string;
  begin
    S := ATexto.Replace(#13, ' ').Replace(#10, ' ').Replace(#9, ' ');
    if Length(S) > 95 then
    begin
      S := Copy(S, 1, 94) + '…';
      Recortado := True;
    end;
    // Incluir únicamente lo que se presenta para su autorización.
    if Tipo = 5 then
      Fila.AddElement(TJSONNull.Create)
    else if (Tipo in [1, 2]) and not S.Contains('Inf') then
      Fila.AddElement(TJSONNumber.Create(S))
    else
      Fila.Add(S);
    if I > 0 then
      Linea := Linea + ' | ';
    Linea := Linea + S;
  end;

begin
  Interna('PRAGMA query_only=ON');
  sqlite3_limit(FBase, 9, 0);
  Comprobar(sqlite3_set_authorizer(FBase, @Permitir, Self));
  FPasos := 20000;
  FLimite := GetTickCount64 + 4000;
  sqlite3_progress_handler(FBase, 1000, @Agotado, Self);
  FJson := '';
  Recortado := False;
  Datos := TJSONObject.Create;
  try
    Fila := TJSONArray.Create;
    Datos.AddPair('columnas', Fila);
    Tabla := TJSONArray.Create;
    Datos.AddPair('filas', Tabla);
    Tipo := 3;
    Linea := '';
    for I := 0 to sqlite3_column_count(FConsulta) - 1 do
      Celda(string(UTF8String(sqlite3_column_name(FConsulta, I))));
    Result := Linea;
    Filas := 0;
    Estado := sqlite3_step(FConsulta);
    while (Estado = 100) and (Filas < 50) and
      (Length(UTF8String(Result)) < 4800) do
    begin
      Linea := '';
      Fila := TJSONArray.Create;
      Tabla.AddElement(Fila);
      SetLength(FResultado, Filas + 1);
      SetLength(FResultado[Filas], sqlite3_column_count(FConsulta));
      for I := 0 to sqlite3_column_count(FConsulta) - 1 do
      begin
        Tipo := sqlite3_column_type(FConsulta, I);
        Valor := sqlite3_column_text(FConsulta, I);
        if Valor = nil then
          Celda('NULL')
        else
        begin
          FResultado[Filas][I] := string(UTF8String(Valor));
          Celda(FResultado[Filas][I]);
        end;
      end;
      Result := Result + sLineBreak + Linea;
      Inc(Filas);
      Estado := sqlite3_step(FConsulta);
    end;
    if Estado = 100 then
      Result := Result + sLineBreak + 'Resultado parcial. Acota o agrupa.'
    else if Estado <> 101 then
      raise EArgumentException.Create('Límite de cálculo o consulta ' +
        'no válida. Simplifica los cruces.')
    else if Filas = 0 then
      Result := Result + sLineBreak + 'Sin filas.';
    Datos.AddPair('parcial', TJSONBool.Create(Estado = 100));
    Datos.AddPair('celdasRecortadas', TJSONBool.Create(Recortado));
    FJson := Datos.ToJSON;
  finally
    Datos.Free;
  end;
end;

end.
