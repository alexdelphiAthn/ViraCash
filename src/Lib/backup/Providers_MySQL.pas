unit Providers_MySQL;

interface

uses
  System.Classes, System.SysUtils, Data.DB, Core_Interfaces, Backup.Types, Uni,
  MySQLUniProvider, system.StrUtils, System.Generics.Collections,
  Providers_MySQL_Helpers, Core_Helpers;

const
    SCHEMADB = 'information_schema';
type
  // Proveedor MySQL de metadatos: implementa los contratos de lectura
  // segregados de Core_Interfaces
  TMySQLMetadataProvider = class(TInterfacedObject,
                                 ILectorEsquemaBBDD,
                                 ILectorObjetosBBDD,
                                 ILectorDatosBBDD)
  private
    FConn: TUniConnection;
    FDBName: string;
    FHost: string;
    FPort: Integer;
    FUser: string;
    FPassword: string;
    FOwnsConnection: Boolean;
    function ColumnasLectura(const ATabla: string): string;
    procedure OrdenarVistasPorDependencias(Vistas: TStringList);
    function DDLReferenciaVista(const DDL, Vista: string): Boolean;
    function ContieneIdentificadorSQL(const Texto,
                                      Identificador: string): Boolean;
    function EsCaracterIdentificadorSQL(Caracter: Char): Boolean;
  public
    constructor Create(Conn: TUniConnection; const DBName: string); overload;
    constructor Create(const Host: string;
                       Port: Integer;
                       const Database,
                       User,
                       Password: string); overload;
    destructor Destroy; override;
    // Métodos de conexión (propios del proveedor, fuera de contrato)
    procedure Connect;
    procedure Disconnect;
    function GetDatabaseName: string;
    // Implementación de los contratos de lectura
    function GetTables: TStringList;
    function GetTableStructure(const TableName: string): TTableInfo;
    function GetTableIndexes(const TableName: string): TArray<TIndexInfo>;
    function GetTriggers: TArray<TTriggerInfo>;
    function GetTriggerDefinition(const TriggerName: string): string;
    function GetViews:TStringList;
    function GetViewDefinition(const ViewName:string):string;
    function GetProcedures:TStringList;
    function GetFunctions:TStringList;
    // Sin consumidor hoy y fuera de contrato (MySQL no tiene secuencias)
    function GetSequences:TSTringList;
    function GetProcedureDefinition(const ProcedureName:string):string;
    function GetFunctionDefinition(const FunctionName:string):string;
    function GetData(const TableName: string;
                     const Filter: string = ''): TDataSet;
    function GetRowCount(const TableName: string;
                         const Filter: string = ''): Integer;
  protected
    class function StripDefiner(const SQL: string): string; static;
  end;

// Raíz de composición: entrega juntas las vistas del proveedor MySQL
function CrearServiciosLecturaMySQL(AConn: TUniConnection;
                                    const ANombreBBDD: string):
                                    TServiciosLecturaBBDD;

implementation

uses
  System.RegularExpressions, inLibErroresBBDD;

const
  // Pausas, en milisegundos, antes de repetir una consulta de la copia.
  ESPERAS_REINTENTO_COPIA: array[0..3] of Cardinal =
    (500, 2000, 5000, 10000);

function CrearServiciosLecturaMySQL(AConn: TUniConnection;
                                    const ANombreBBDD: string):
                                    TServiciosLecturaBBDD;
var
  oProveedor: TMySQLMetadataProvider;
begin
  oProveedor := TMySQLMetadataProvider.Create(AConn, ANombreBBDD);
  // Tras la primera asignación el objeto vive por conteo de referencias
  Result.Esquema := oProveedor;
  Result.Objetos := oProveedor;
  Result.Datos := oProveedor;
end;

// UniDAC abre otra conexión después de cada consulta con columnas de una
// tabla, solo para preguntar si son calculadas. Si la columna va en una
// expresión no pregunta: la estructura se lee así (FZ-ISSUE-2606).
function ColumnasEstructura(const ANombres: array of string): string;
var
  sNombre: string;
begin
  Result := '';
  for sNombre in ANombres do
  begin
    if Result <> '' then
      Result := Result + ', ';
    Result := Result + 'CONCAT(' + sNombre + ') AS ' + sNombre;
  end;
end;

procedure RecuperarConexionCopia(AConexion: TUniConnection);
begin
  AConexion.Connected := False;
  AConexion.Connected := True;
  AConexion.ExecSQL('SET NAMES utf8mb4 COLLATE utf8mb4_spanish_ci');
end;

// FZ-ISSUE-2606: un corte de un momento no puede dejar la noche sin copia.
// La copia solo lee, así que repetir la consulta no cambia nada.
procedure AbrirConsultaCopia(AConsulta: TUniQuery;
  const AOperacion: string);
var
  bPerdida: Boolean;
  bRepetir: Boolean;
  iIntento: Integer;
begin
  bPerdida := False;
  iIntento := 0;
  repeat
    bRepetir := False;
    try
      if bPerdida then
        RecuperarConexionCopia(AConsulta.Connection);
      bPerdida := False;
      AConsulta.Open;
    except
      on E: Exception do
      begin
        if E is EUniError then
        begin
          bPerdida := bPerdida or
            EsConexionPerdidaBBDD(EUniError(E).ErrorCode);
          bRepetir := (bPerdida or
            EsConexionNoAtendidaBBDD(EUniError(E).ErrorCode)) and
            (iIntento <= High(ESPERAS_REINTENTO_COPIA));
        end;
        if not bRepetir then
        begin
          E.Message := AOperacion + ': ' + E.Message;
          raise;
        end;
      end;
    end;
    if bRepetir then
    begin
      Sleep(ESPERAS_REINTENTO_COPIA[iIntento]);
      Inc(iIntento);
    end;
  until not bRepetir;
end;

{ TMySQLMetadataProvider }

function TMySQLMetadataProvider.GetSequences: TStringList;
begin
  // MySQL no tiene secuencias independientes, devolvemos lista vacía.
  Result := TStringList.Create;
end;

function TMySQLMetadataProvider.ColumnasLectura(const ATabla: string): string;
var
  bHayFechas: Boolean;
  oCampos: TUniQuery;
  oLista: TStringBuilder;
  sCampo: string;
begin
  // FZ-ISSUE-2877. Conservar los microsegundos y las fechas cero del
  // servidor antes de que UniDAC convierta los valores a TDateTime.
  Result := '*';
  bHayFechas := False;
  oCampos := TUniQuery.Create(nil);
  try
    oCampos.Connection := FConn;
    oCampos.SQL.Text :=
      'SELECT CONCAT(COLUMN_NAME) AS NOMBRE, ' +
      '       DATA_TYPE IN (''date'',''time'',''datetime'',''timestamp'') ' +
      '       AS ES_FECHA ' +
      'FROM INFORMATION_SCHEMA.COLUMNS ' +
      'WHERE TABLE_SCHEMA = :base AND TABLE_NAME = :tabla ' +
      'AND EXTRA NOT LIKE ''%INVISIBLE%'' ORDER BY ORDINAL_POSITION';
    oCampos.ParamByName('base').AsString := FDBName;
    oCampos.ParamByName('tabla').AsString := ATabla;
    AbrirConsultaCopia(oCampos, 'Columnas de ' + ATabla);
    oLista := TStringBuilder.Create;
    try
      while not oCampos.Eof do
      begin
        sCampo := '`' + StringReplace(oCampos.Fields[0].AsString,
          '`', '``', [rfReplaceAll]) + '`';
        if oLista.Length <> 0 then
          oLista.Append(', ');
        if oCampos.Fields[1].AsInteger > 0 then
        begin
          bHayFechas := True;
          oLista.Append('CAST(' + sCampo + ' AS CHAR) AS ');
        end;
        oLista.Append(sCampo);
        oCampos.Next;
      end;
      if bHayFechas then
        Result := oLista.ToString;
    finally
      oLista.Free;
    end;
  finally
    oCampos.Free;
  end;
end;

function TMySQLMetadataProvider.GetData(const TableName: string;
                                        const Filter: string = ''): TDataSet;
var
  Query: TUniQuery;
  function QuoteIdentifier(const Identifier: string): string;
  begin
    Result := '`' + StringReplace(Identifier, '`', '``', [rfReplaceAll]) + '`';
  end;
begin
  Query := TUniQuery.Create(nil);
  try
    Query.Connection := FConn;
    FConn.Database := FDBName;
    Query.SQL.Text := 'SELECT ' + ColumnasLectura(TableName) +
      ' FROM ' + QuoteIdentifier(TableName);
    if Filter <> '' then
      Query.SQL.Add('WHERE ' + Filter);
    AbrirConsultaCopia(Query,
      'SELECT * FROM ' + QuoteIdentifier(TableName));
    Result := Query;
  except
    Query.Free;
    raise;
  end;
end;

function TMySQLMetadataProvider.GetRowCount(
  const TableName, Filter: string): Integer;
var
  Query: TUniQuery;
begin
  Result := 0;
  Query := TUniQuery.Create(nil);
  try
    Query.Connection := FConn;
    if Filter = '' then
      Query.SQL.Text :=
        'SELECT COALESCE(TABLE_ROWS, 0)' +
        '  FROM INFORMATION_SCHEMA.TABLES' +
        ' WHERE TABLE_SCHEMA = ' + QuotedStr(FDBName) +
        '   AND TABLE_NAME = ' + QuotedStr(TableName)
    else
      Query.SQL.Text :=
        'SELECT COUNT(*)' +
        '  FROM `' + TableName + '`' +
        ' WHERE ' + Filter;
    AbrirConsultaCopia(Query,
      'Recuento de filas de ' + TableName);
    if not Query.Eof then
      Result := Query.Fields[0].AsInteger;
  finally
    Query.Free;
  end;
end;

function TMySQLMetadataProvider.GetFunctionDefinition(
  const FunctionName: string): string;
var
  Query: TUniQuery;
  DBPrefix: string;
begin
  Query := TUniQuery.Create(nil);
  try
    Query.Connection := FConn;
    Query.Connection.Database := FDBName;
    Query.SQL.Text := 'SHOW CREATE FUNCTION `' + FunctionName + '`'; //
    AbrirConsultaCopia(Query,
      'SHOW CREATE FUNCTION ' + FunctionName);
    Result := Query.Fields[2].AsString; //
    Result := StripDefiner(Result); //
    DBPrefix := '`' + FDBName + '`.';
    Result := StringReplace(Result, DBPrefix, '', [rfReplaceAll, rfIgnoreCase]);
  finally
    Query.Free;
  end;
end;

function TMySQLMetadataProvider.GetFunctions: TStringList;
var
  Query: TUniQuery;
begin
  Result := TStringList.Create;
  Query := TUniQuery.Create(nil);
  try
    Query.Connection := FConn;
//    FConn.Database := SCHEMADB;
    Query.SQL.Text := '   SELECT ROUTINE_NAME '+
                      '     FROM INFORMATION_SCHEMA.ROUTINES ' +
                      '    WHERE ROUTINE_SCHEMA = ' + QuotedStr(FDBName) +
                      '      AND ROUTINE_TYPE = '+ QuotedStr('FUNCTION') +
                      ' ORDER BY ROUTINE_NAME';
    AbrirConsultaCopia(Query,
      'Listado en INFORMATION_SCHEMA.ROUTINES (funciones)');
    while not Query.Eof do
    begin
      Result.Add(Query.FieldByName('ROUTINE_NAME').AsString);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

constructor TMySQLMetadataProvider.Create(Conn: TUniConnection;
  const DBName: string);
begin
  FDBName := DBName;
  Fconn := Conn;
  FConn.ProviderName := 'MySQL';
  FConn.Connected := True;
  FOwnsConnection := False;
end;

constructor TMySQLMetadataProvider.Create(const Host: string; Port: Integer;
  const Database, User, Password: string);
begin
  FHost := Host;
  FPort := Port;
  FDBName := Database;
  FUser := User;
  FPassword := Password;
  FOwnsConnection := True;
  
  FConn := TUniConnection.Create(nil);
  FConn.ProviderName := 'MySQL';
  FConn.Server := FHost;
  FConn.Port := FPort;
  FConn.Database := FDBName;
  FConn.Username := FUser;
  FConn.Password := FPassword;
end;

procedure TMySQLMetadataProvider.Connect;
begin
  if not FConn.Connected then
    FConn.Connected := True;
end;

procedure TMySQLMetadataProvider.Disconnect;
begin
  if FConn.Connected then
    FConn.Connected := False;
end;

function TMySQLMetadataProvider.GetDatabaseName: string;
begin
  Result := FDBName;
end;

destructor TMySQLMetadataProvider.Destroy;
begin
  if FOwnsConnection then
    FConn.Free;
  inherited;
end;

function TMySQLMetadataProvider.GetProcedureDefinition(
  const ProcedureName:string): string;
var
  Query: TUniQuery;
  DBPrefix: string;
begin
  Query := TUniQuery.Create(nil);
  try
    Query.Connection := FConn;
    Query.Connection.Database := FDBName;
    Query.SQL.Text := 'SHOW CREATE PROCEDURE `' + ProcedureName + '`'; //
    AbrirConsultaCopia(Query,
      'SHOW CREATE PROCEDURE ' + ProcedureName);
    Result := Query.Fields[2].AsString; //
    Result := StripDefiner(Result); //
    DBPrefix := '`' + FDBName + '`.';
    Result := StringReplace(Result, DBPrefix, '', [rfReplaceAll, rfIgnoreCase]);
  finally
    Query.Free;
  end;
end;

function TMySQLMetadataProvider.GetProcedures: TStringList;
var
  Query: TUniQuery;
begin
  Result := TStringList.Create;
  Query := TUniQuery.Create(nil);
  try
    Query.Connection := FConn;
//    FConn.Database := SCHEMADB;
    Query.SQL.Text := '   SELECT ROUTINE_NAME '+
                      '     FROM INFORMATION_SCHEMA.ROUTINES ' +
                      '    WHERE ROUTINE_SCHEMA = ' + QuotedStr(FDBName) +
                      '      AND ROUTINE_TYPE = '+ QuotedStr('PROCEDURE') +
                      ' ORDER BY ROUTINE_NAME';
    AbrirConsultaCopia(Query,
      'Listado en INFORMATION_SCHEMA.ROUTINES (procedimientos)');
    while not Query.Eof do
    begin
      Result.Add(Query.FieldByName('ROUTINE_NAME').AsString);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

function TMySQLMetadataProvider.GetTableIndexes(
  const TableName: string): TArray<TIndexInfo>;
var
  Query: TUniQuery;
  IndexList: TList<TIndexInfo>;
  CurrentIndex: TIndexInfo;
  LastIndexName: string;
  ColList: TList<TIndexColumn>;
  IndexCol: TIndexColumn;
begin
  IndexList := TList<TIndexInfo>.Create;
  ColList := TList<TIndexColumn>.Create;
  try
    Query := TUniQuery.Create(nil);
    try
      Query.Connection := FConn;
//      FConn.Database := SCHEMADB;
      Query.SQL.Text :=
        'SELECT ' + ColumnasEstructura(['INDEX_NAME', 'COLUMN_NAME']) +
        '     , NON_UNIQUE + 0 AS NON_UNIQUE ' +
        '     , SEQ_IN_INDEX + 0 AS SEQ_IN_INDEX ' +
        '  FROM INFORMATION_SCHEMA.STATISTICS ' +
        ' WHERE TABLE_SCHEMA = ' + QuotedStr(FDBName) +
        '   AND TABLE_NAME = ' + QuotedStr(TableName) + ' ' +
        'ORDER BY INDEX_NAME, SEQ_IN_INDEX';
      AbrirConsultaCopia(Query,
        'INFORMATION_SCHEMA.STATISTICS de ' + TableName);
      LastIndexName := '';
      while not Query.Eof do
      begin
        // Nuevo índice detectado
        if not SameText(Query.FieldByName('INDEX_NAME').AsString,
                        LastIndexName) then
        begin
          // Guardar el índice anterior si existe
          if not SameText(LastIndexName, '') then
          begin
            CurrentIndex.Columns := ColList.ToArray;
            IndexList.Add(CurrentIndex);
            ColList.Clear;
          end;
          // Iniciar nuevo índice
          LastIndexName := Query.FieldByName('INDEX_NAME').AsString;
          CurrentIndex.IndexName := LastIndexName;
          CurrentIndex.IsPrimary := SameText(LastIndexName, 'PRIMARY');
          CurrentIndex.IsUnique :=
            (Query.FieldByName('NON_UNIQUE').AsInteger = 0);
        end;
        // Agregar columna al índice actual
        IndexCol.ColumnName := Query.FieldByName('COLUMN_NAME').AsString;
        IndexCol.SeqInIndex := Query.FieldByName('SEQ_IN_INDEX').AsInteger;
        ColList.Add(IndexCol);
        Query.Next;
      end;
      // Guardar el último índice
      if not SameText(LastIndexName, '') then
      begin
        CurrentIndex.Columns := ColList.ToArray;
        IndexList.Add(CurrentIndex);
      end;
    finally
      Query.Free;
    end;
    Result := IndexList.ToArray;
  finally
    IndexList.Free;
    ColList.Free;
  end;
end;

function TMySQLMetadataProvider.GetTables: TStringList;
var
  Query: TUniQuery;
begin
  Result := TStringList.Create;
  Query := TUniQuery.Create(nil);
  try
    Query.Connection := FConn;
    Query.SQL.Text := 'SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES ' +
                      'WHERE TABLE_SCHEMA = ' + QuotedStr(FDBName) +
                      '  AND TABLE_TYPE = ''BASE TABLE'' ' +
                      'ORDER BY TABLE_NAME';
    AbrirConsultaCopia(Query,
      'Listado en INFORMATION_SCHEMA.TABLES (tablas)');
    while (not(Query.Eof)) do
    begin
      Result.Add(Query.FieldByName('TABLE_NAME').AsString);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

function TMySQLMetadataProvider.GetTableStructure(
  const TableName: string): TTableInfo;
var
  Query: TUniQuery;
  Col: TColumnInfo;
begin
  // 1. Inicializamos el resultado y la consulta
  Result := TTableInfo.Create;
  Result.TableName := TableName;
  Query := TUniQuery.Create(nil);
  try
    Query.Connection := FConn;
    // 2. Consulta a INFORMATION_SCHEMA optimizada y parametrizada
    Query.SQL.Text := 'SELECT ' + ColumnasEstructura([
                        'COLUMN_NAME',
                        'COLUMN_TYPE',
                        'IS_NULLABLE',
                        'COLUMN_KEY',
                        'EXTRA',
                        'COLUMN_DEFAULT',
                        'CHARACTER_MAXIMUM_LENGTH',
                        'COLUMN_COMMENT']) +
                      '  FROM INFORMATION_SCHEMA.COLUMNS ' +
                      ' WHERE TABLE_SCHEMA = :DbName ' +
                      '   AND TABLE_NAME = :TbName ' +
                      ' ORDER BY ORDINAL_POSITION';
    // Asignamos los parámetros para seguridad y robustez
    Query.ParamByName('DbName').AsString := FDBName;
    Query.ParamByName('TbName').AsString := TableName;
    AbrirConsultaCopia(Query,
      'INFORMATION_SCHEMA.COLUMNS de ' + TableName);
    // 3. Iteramos por las columnas encontradas
    while not Query.Eof do
    begin
      // IMPORTANTE: Si TColumnInfo es una CLASE, descomenta la línea de abajo.
      // Si es un RECORD, déjala comentada.
      // Col := TColumnInfo.Create;
      // Lectura de campos básicos
      Col.ColumnName := Query.FieldByName('COLUMN_NAME').AsString;
      Col.DataType   := Query.FieldByName('COLUMN_TYPE').AsString;
      // 'YES' o 'NO'
      Col.IsNullable := Query.FieldByName('IS_NULLABLE').AsString;
      // 'PRI', 'UNI', etc.
      Col.ColumnKey  := Query.FieldByName('COLUMN_KEY').AsString;
      // 'auto_increment', etc.
      Col.Extra      := Query.FieldByName('EXTRA').AsString;
      // --- Lógica CRÍTICA para el Valor por Defecto (Solución Error 1067) ---
      if Query.FieldByName('COLUMN_DEFAULT').IsNull then
      begin
        // Si es nulo en la BD, usamos una marca especial interna.
        // NOTA: Tu generador de SQL debe saber que '<NULL>' significa
        // sin default .
        Col.ColumnDefault := '<NULL>';
      end
      else
      begin
        // Si tiene un valor real (incluso cadena vacía ''), lo tomamos tal
        // cual.
        Col.ColumnDefault := Query.FieldByName('COLUMN_DEFAULT').AsString;
      end;
      // Manejo de longitud máxima
      if not Query.FieldByName('CHARACTER_MAXIMUM_LENGTH').IsNull then
        Col.CharMaxLength :=
          Query.FieldByName('CHARACTER_MAXIMUM_LENGTH').AsString
      else
        Col.CharMaxLength := '0';
      // Manejo de comentarios
      if not Query.FieldByName('COLUMN_COMMENT').IsNull then
        Col.ColumnComment := Query.FieldByName('COLUMN_COMMENT').AsString
      else
        Col.ColumnComment := '';
      // Agregamos la columna a la lista
      Result.Columns.Add(Col);
      Query.Next;
    end;
  finally
    Query.Free;
  end;
end;

function TMySQLMetadataProvider.GetTriggerDefinition(
  const TriggerName: string): string;
var
  Query: TUniQuery;
  DBPrefix: string;
begin
  Query := TUniQuery.Create(nil);
  try
    Query.Connection := FConn;
    FConn.Database := FDBName;
    Query.SQL.Text := 'SHOW CREATE TRIGGER `' + TriggerName + '`'; //
    AbrirConsultaCopia(Query,
      'SHOW CREATE TRIGGER ' + TriggerName);
    Result := Query.Fields[2].AsString; //
    Result := StripDefiner(Result); //
    DBPrefix := '`' + FDBName + '`.';
    Result := StringReplace(Result, DBPrefix, '', [rfReplaceAll, rfIgnoreCase]);
  finally
    Query.Free;
  end;
end;

function TMySQLMetadataProvider.GetTriggers: TArray<TTriggerInfo>;
var
  Query: TUniQuery;
  TriggerList: TList<TTriggerInfo>;
  Trigger: TTriggerInfo;
begin
  TriggerList := TList<TTriggerInfo>.Create;
  try
    Query := TUniQuery.Create(nil);
    try
//      FConn.Database := SCHEMADB;
      Query.Connection := FConn;
      // CORRECCIÓN: Concatenación y espacios
      Query.SQL.Text :=
        'SELECT TRIGGER_NAME, ' +
        '       EVENT_MANIPULATION, ' +
        '       ACTION_TIMING, ' +
        '       ACTION_STATEMENT, ' +
        '       EVENT_OBJECT_TABLE ' +
        '  FROM INFORMATION_SCHEMA.TRIGGERS ' +
        ' WHERE TRIGGER_SCHEMA = ' + QuotedStr(FDBName) + ' ' +
        'ORDER BY EVENT_OBJECT_TABLE, TRIGGER_NAME';
      AbrirConsultaCopia(Query,
        'Listado en INFORMATION_SCHEMA.TRIGGERS');
      while not Query.Eof do
      begin
        Trigger.TriggerName := Query.FieldByName('TRIGGER_NAME').AsString;
        Trigger.EventManipulation :=
                               Query.FieldByName('EVENT_MANIPULATION').AsString;
        Trigger.ActionTiming := Query.FieldByName('ACTION_TIMING').AsString;
        Trigger.ActionStatement :=
                                 Query.FieldByName('ACTION_STATEMENT').AsString;
        Trigger.EventObjectTable :=
                               Query.FieldByName('EVENT_OBJECT_TABLE').AsString;
        TriggerList.Add(Trigger);
        Query.Next;
      end;
    finally
      Query.Free;
    end;
    Result := TriggerList.ToArray;
  finally
    TriggerList.Free;
  end;
end;

function TMySQLMetadataProvider.GetViewDefinition(
  const ViewName: string): string;
var
  Query: TUniQuery;
  DBPrefix: string;
begin
  Query := TUniQuery.Create(nil);
  try
    Query.Connection := FConn;
    FConn.Database := FDBName;
    Query.SQL.Text := 'SHOW CREATE VIEW `' + ViewName + '`';
    AbrirConsultaCopia(Query,
      'SHOW CREATE VIEW ' + ViewName);
    Result := Query.Fields[1].AsString;
    Result := StripDefiner(Result);
    DBPrefix := '`' + FDBName + '`.';
    Result := StringReplace(Result, DBPrefix, '', [rfReplaceAll, rfIgnoreCase]);
  finally
    Query.Free;
  end;
end;

function TMySQLMetadataProvider.GetViews: TStringList;
var
  Query: TUniQuery;
begin
  Result := TStringList.Create;
  Query := TUniQuery.Create(nil);
  try
    Query.Connection := FConn;
    Fconn.Database := SCHEMADB;
    Query.SQL.Text := 'SELECT TABLE_NAME' +
                      '  FROM INFORMATION_SCHEMA.VIEWS ' +
                      ' WHERE TABLE_SCHEMA = ' + QuotedStr(FDBName) + ' ' +
                      'ORDER BY TABLE_NAME';
    AbrirConsultaCopia(Query,
      'Listado en INFORMATION_SCHEMA.VIEWS');
    while not Query.Eof do
    begin
      Result.Add(Query.FieldByName('TABLE_NAME').AsString);
      Query.Next;
    end;
    OrdenarVistasPorDependencias(Result);
  finally
    Query.Free;
  end;
end;

procedure TMySQLMetadataProvider.OrdenarVistasPorDependencias(
  Vistas: TStringList);
var
  oDDL: TDictionary<string, string>;
  oOrdenadas: TStringList;
  oPendientes: TStringList;
  bAgregado: Boolean;
  bDepende: Boolean;
  sNombre: string;
  sDep: string;
  sDDL: string;
  i, j: Integer;
begin
  oDDL := TDictionary<string, string>.Create;
  oOrdenadas := TStringList.Create;
  oPendientes := TStringList.Create;
  try
    for i := 0 to Vistas.Count - 1 do
      oDDL.Add(Vistas[i], GetViewDefinition(Vistas[i]));
    oPendientes.Assign(Vistas);
    oPendientes.Sort;
    while oPendientes.Count > 0 do
    begin
      bAgregado := False;
      i := 0;
      while i < oPendientes.Count do
      begin
        sNombre := oPendientes[i];
        bDepende := False;
        if oDDL.TryGetValue(sNombre, sDDL) then
        begin
          for j := 0 to oPendientes.Count - 1 do
          begin
            sDep := oPendientes[j];
            if not SameText(sDep, sNombre) then
            begin
              if DDLReferenciaVista(sDDL, sDep) then
                bDepende := True;
            end;
          end;
        end;
        if not bDepende then
        begin
          oOrdenadas.Add(sNombre);
          oPendientes.Delete(i);
          bAgregado := True;
        end
        else
          Inc(i);
      end;
      if not bAgregado then
      begin
        oOrdenadas.Add(oPendientes[0]);
        oPendientes.Delete(0);
      end;
    end;
    Vistas.Assign(oOrdenadas);
  finally
    oDDL.Free;
    oOrdenadas.Free;
    oPendientes.Free;
  end;
end;

function TMySQLMetadataProvider.DDLReferenciaVista(const DDL,
  Vista: string): Boolean;
begin
  Result := ContainsText(DDL, '`' + Vista + '`') or
            ContainsText(DDL, '"' + Vista + '"') or
            ContieneIdentificadorSQL(DDL, Vista);
end;

function TMySQLMetadataProvider.ContieneIdentificadorSQL(const Texto,
  Identificador: string): Boolean;
var
  TextoNorm: string;
  IdNorm: string;
  Posicion: Integer;
  LenId: Integer;
  Inicio: Boolean;
  Fin: Boolean;
begin
  Result := False;
  TextoNorm := LowerCase(Texto);
  IdNorm := LowerCase(Identificador);
  LenId := Length(IdNorm);
  Posicion := PosEx(IdNorm, TextoNorm, 1);
  while Posicion > 0 do
  begin
    Inicio := (Posicion = 1) or
      (not EsCaracterIdentificadorSQL(TextoNorm[Posicion - 1]));
    Fin := (Posicion + LenId > Length(TextoNorm)) or
      (not EsCaracterIdentificadorSQL(TextoNorm[Posicion + LenId]));
    if Inicio and Fin then
      Result := True;
    if not Result then
      Posicion := PosEx(IdNorm, TextoNorm, Posicion + LenId)
    else
      Posicion := 0;
  end;
end;

function TMySQLMetadataProvider.EsCaracterIdentificadorSQL(
  Caracter: Char): Boolean;
begin
  Result := ((Caracter >= 'a') and (Caracter <= 'z')) or
            ((Caracter >= 'A') and (Caracter <= 'Z')) or
            ((Caracter >= '0') and (Caracter <= '9')) or
            (Caracter = '_');
end;

class function TMySQLMetadataProvider.StripDefiner(
  const SQL: string): string;
const
  // SHOW CREATE entrecomilla la cuenta. Se admiten también cuentas simples,
  // comillas duplicadas y escapes de los literales, sin consumir el cuerpo.
  sParteCuenta =
    '(?:`(?:``|[^`])*`|' +
    '''(?:''''|\\.|[^''\\])*''|' +
    '"(?:""|\\.|[^"\\])*"|' +
    '[A-Z0-9_$%.\-]+)';
  sPatronCabecera =
    '\A(?<inicio>\s*CREATE\s+(?:OR\s+REPLACE\s+)?' +
    '(?:ALGORITHM\s*=\s*(?:UNDEFINED|MERGE|TEMPTABLE)\s+)?)' +
    'DEFINER\s*=\s*' +
    '(?:CURRENT_USER(?:\s*\(\s*\))?|' +
    sParteCuenta + '(?:\s*@\s*' + sParteCuenta + ')?)' +
    '\s+(?=(?:SQL\s+SECURITY\s+(?:DEFINER|INVOKER)\s+)?' +
    '(?:VIEW|PROCEDURE|FUNCTION|TRIGGER|EVENT)\b)';
var
  oCoincidencia: TMatch;
begin
  Result := SQL;
  // Solo se retira DEFINER=<cuenta> de la cabecera. Buscar PROCEDURE u otras
  // palabras en todo el DDL truncaba vistas que las incluían como literales.
  // SQL SECURITY se conserva: INVOKER no debe convertirse en DEFINER.
  oCoincidencia := TRegEx.Match(SQL, sPatronCabecera, [roIgnoreCase]);
  if oCoincidencia.Success then
    Result := oCoincidencia.Groups['inicio'].Value +
      Copy(SQL, oCoincidencia.Length + 1, MaxInt);
end;


end.
