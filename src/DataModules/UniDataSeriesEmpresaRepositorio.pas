{******************************************************************************}
{                                                                              }
{  Modulo:       UniDataSeriesEmpresaRepositorio                              }
{    Tipo:       Adaptador UniDAC                                              }
{ Version:       1.0.0                                                         }
{   Fecha:       02/08/2026                                                    }
{                                                                              }
{  Descripcion:                                                                }
{    Persistencia UniDAC de las series documentales de una empresa.           }
{******************************************************************************}
unit UniDataSeriesEmpresaRepositorio;

interface

uses
  Uni, inLibSeriesEmpresaPersistenciaIntf;

type
  TDatosSerieEmpresa = record
    Codigo: string;
    Empresa: string;
    Almacen: string;
    Caja: string;
    Tipo: string;
    Subtipo: string;
    Serie: string;
    SerieTokenizada: string;
    EsDefecto: Boolean;
    // Cero: sin fecha.
    FechaDesde: TDateTime;
    FechaHasta: TDateTime;
    // El dato es nuevo o ha cambiado. Una serie antigua sin tipo, o de un
    // almacén que ya no existe, se puede seguir corrigiendo por partes.
    ComprobarTipo: Boolean;
    ComprobarUbicacion: Boolean;
  end;

function CrearRepositorioSeriesEmpresaUniDAC(
  AConexion: TUniConnection): IRepositorioSeriesEmpresa;

// FZ-ISSUE-2324: rechaza con un aviso las series sin tipo, con tipo,
// almacén o caja inexistentes, con las fechas al revés, repetidas o que
// dejarían dos series por defecto para lo mismo.
procedure ValidarSerieEmpresa(AConexion: TUniConnection;
  const ASerie: TDatosSerieEmpresa);

// Códigos para los desplegables de la pestaña Series.
function AlmacenesSerieEmpresa(AConexion: TUniConnection;
  const AEmpresa: string): TArray<string>;
function CajasSerieEmpresa(AConexion: TUniConnection;
  const AEmpresa, AAlmacen: string): TArray<string>;

// FZ-ISSUE-371: fza_facturas (y los demás documentos) tienen la clave
// NUMERO + SERIE sin empresa, mientras los contadores van por empresa: el
// texto de una serie (o su plantilla) no puede repetirse en otra empresa.
// Devuelve la otra empresa que lo usa, sin contar la fila
// ACodigoSerieExcluida (la que se edita). Las series OV de operaciones de
// caja quedan fuera: su tabla no se indexa por serie y número.
function EmpresaQueUsaSerie(
  AConexion: TUniConnection;
  const AEmpresa, ASerie, ASerieTokenizada, ATipo,
    ACodigoSerieExcluida: string): string;

// Crea los contadores ausentes de PV, PE y DC para series configuradas.
// Conserva los existentes, incluidos los desactivados y su numeración.
procedure AsegurarContadoresEmpresa(AConexion: TUniConnection;
  const AEmpresa, AUsuario: string);

implementation

uses
  System.SysUtils, Data.DB, UniDataValoresAutomaticosRepositorio,
  inLibErroresBBDD, inLibMsgComun;

procedure AsegurarContadoresEmpresa(AConexion: TUniConnection;
  const AEmpresa, AUsuario: string);
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    // Conserva numeraciones y contadores desactivados. El número inicial
    // se calcula sobre documentos existentes, también de instalaciones viejas.
    Consulta.SQL.Text :=
      'INSERT INTO fza_contadores (TIPO_DOC_CON, EMPRESA_CON, ' +
      'SERIE_CON, CON, NUM_DIGITOS_CON, ESACTIVO_CON, DEFAULT_CON, ' +
      'INSTANTE_ALTA, USUARIO_ALTA, USUARIO_MODIF) ' +
      'SELECT DISTINCT S.TIPO_DOC_EMPSER, S.CODIGO_EMP_EMPSER, ' +
      'S.EMPSER, COALESCE((SELECT MAX(D.NUMERO) FROM (' +
      'SELECT ''PV'' AS TIPO, SERIE_PRE AS SERIE, ' +
      'CAST(NUMERO_PRE AS UNSIGNED) AS NUMERO FROM fza_presupuestos ' +
      'WHERE NUMERO_PRE REGEXP ''^[0-9]+$'' UNION ALL ' +
      'SELECT ''PE'', SERIE_PED, CAST(NUMERO_PED AS UNSIGNED) ' +
      'FROM fza_pedidos WHERE NUMERO_PED REGEXP ''^[0-9]+$'' UNION ALL ' +
      'SELECT ''DC'', SERIE_DEVC, CAST(NUMERO_DEVC AS UNSIGNED) ' +
      'FROM fza_devoluciones_compra ' +
      'WHERE NUMERO_DEVC REGEXP ''^[0-9]+$'') D ' +
      'WHERE D.TIPO = S.TIPO_DOC_EMPSER AND D.SERIE = S.EMPSER), 0) + 1, ' +
      '6, ''S'', ''N'', NOW(), :USUARIO, :USUARIO ' +
      'FROM vi_empresas_series S WHERE S.CODIGO_EMP_EMPSER = :EMPRESA ' +
      'AND S.TIPO_DOC_EMPSER IN (''PV'', ''PE'', ''DC'') ' +
      'AND S.EMPSER <> '''' ' +
      'AND NOT EXISTS (SELECT 1 FROM fza_contadores C ' +
      'WHERE C.TIPO_DOC_CON = S.TIPO_DOC_EMPSER ' +
      'AND C.EMPRESA_CON = S.CODIGO_EMP_EMPSER AND C.SERIE_CON = S.EMPSER) ' +
      'ON DUPLICATE KEY UPDATE CON = fza_contadores.CON';
    Consulta.ParamByName('EMPRESA').AsString := AEmpresa;
    Consulta.ParamByName('USUARIO').AsString := AUsuario;
    Consulta.Execute;
  finally
    Consulta.Free;
  end;
end;

const
  SQL_TIPOS_DOCUMENTO =
    'SELECT DOC.TIPO_DOC, TD.DESCRIPCION_TIPO_DOCUMENTO_TD, ' +
    '       CASE ' +
    '         WHEN DOC.TIPO_DOC IN (''AB'', ''AE'', ''AV'', ''PC'', ''PE'') ' +
    '           OR LOWER(COALESCE(TD.TABLA_ORIGEN_TIPO_DOCUMENTO_TD, ' +
    '                    '''')) LIKE ''%albaran%'' ' +
    '           OR LOWER(COALESCE(TD.TABLA_ORIGEN_TIPO_DOCUMENTO_TD, ' +
    '                    '''')) LIKE ''%pedido%'' ' +
    '         THEN ''N'' ' +
    '         WHEN DOC.TIPO_DOC IN ' +
    '          (''FC'', ''VE'', ''DE'', ''DV'', ''TR'', ''TA'', ''TP'') ' +
    '         THEN ''S'' ELSE ''N'' ' +
    '       END AS ESCAJA ' +
    '  FROM (SELECT CODIGO_TIPO_DOCUMENTO_TD AS TIPO_DOC ' +
    '          FROM fza_tipos_documentos ' +
    '         WHERE TRIM(COALESCE(CODIGO_TIPO_DOCUMENTO_TD, '''')) <> '''' ' +
    '         UNION SELECT TIPO_DOC_CON FROM fza_contadores ' +
    '         WHERE TRIM(COALESCE(TIPO_DOC_CON, '''')) <> '''' ' +
    '         UNION SELECT TIPO_DOC_EMPSER FROM fza_empresas_series ' +
    '         WHERE TRIM(COALESCE(TIPO_DOC_EMPSER, '''')) <> '''' ' +
    '         UNION SELECT ''VE'' ' +
    '         UNION SELECT ''DE'' ' +
    '         UNION SELECT ''DV'' ' +
    '         UNION SELECT ''TR'' ' +
    '         UNION SELECT ''TA'' ' +
    '         UNION SELECT ''TP'') DOC ' +
    '  LEFT JOIN fza_tipos_documentos TD ' +
    '    ON TD.CODIGO_TIPO_DOCUMENTO_TD = DOC.TIPO_DOC ' +
    ' ORDER BY DOC.TIPO_DOC';
  // FZ-ISSUE-999: la serie nueva nace por defecto y sin fechas, así que
  // también la ocupa cualquier serie por defecto aún vigente en la misma
  // ubicación (empresa, tipo, almacén, caja y subtipo), aunque su texto
  // sea otro. Así no quedan dos series por defecto solapadas.
  SQL_EXISTE_SERIE_SOLAPADA =
    'SELECT 1 FROM fza_empresas_series ' +
    'WHERE CODIGO_EMP_EMPSER = :EMP AND TIPO_DOC_EMPSER = :TIPO ' +
    'AND IFNULL(CODIGO_ALM_EMPSER, '''') = :ALMACEN ' +
    'AND IFNULL(CODIGO_CAJA_EMPSER, '''') = :CAJA ' +
    'AND IFNULL(SUBTIPO_EMPSER, '''') = :SUBTIPO ' +
    'AND (IFNULL(SERIE_TOKENIZADA_EMPSER, '''') = :SERIE_TOKENIZADA ' +
    '     OR (ESDEFECTO_EMPSER = ''S'' ' +
    '         AND (FECHA_HASTA_EMPSER IS NULL ' +
    '              OR FECHA_HASTA_EMPSER >= CURDATE()))) ' +
    'LIMIT 1';
  TIPO_SERIE_OPERACIONES_CAJA = 'OV';
  SQL_EMPRESA_QUE_USA_SERIE =
    'SELECT CODIGO_EMP_EMPSER FROM fza_empresas_series ' +
    'WHERE CODIGO_EMP_EMPSER <> :EMP ' +
    'AND CODIGO_SERIE_EMPSER <> :CODIGO ' +
    'AND (EMPSER = :SERIE ' +
    '     OR (:TOKENIZADA <> '''' ' +
    '         AND IFNULL(SERIE_TOKENIZADA_EMPSER, '''') = :TOKENIZADA)) ' +
    'AND NOT (:TIPO = :OV AND IFNULL(TIPO_DOC_EMPSER, '''') = :OV) ' +
    'ORDER BY CODIGO_EMP_EMPSER LIMIT 1';
  SQL_INSERTAR_SERIE =
    'INSERT INTO fza_empresas_series (CODIGO_SERIE_EMPSER, ' +
    'CODIGO_EMP_EMPSER, CODIGO_ALM_EMPSER, CODIGO_CAJA_EMPSER, EMPSER, ' +
    'SERIE_TOKENIZADA_EMPSER, TIPO_DOC_EMPSER, SUBTIPO_EMPSER, ' +
    'FECHA_DESDE_EMPSER, FECHA_HASTA_EMPSER, INSTANTE_ALTA, ' +
    'INSTANTE_MODIF, USUARIO_ALTA, USUARIO_MODIF) VALUES ' +
    '(:CODIGO, :EMP, :ALMACEN, NULLIF(:CAJA, ''''), ' +
    'REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(TRIM(:SERIE_TOKENIZADA), ' +
    '''yyyy'', CAST(YEAR(CURDATE()) AS CHAR)), ' +
    '''yy'', DATE_FORMAT(CURDATE(), ''%y'')), ' +
    '''mm'', DATE_FORMAT(CURDATE(), ''%m'')), ' +
    '''dd'', DATE_FORMAT(CURDATE(), ''%d'')), ' +
    '''q'', CAST(QUARTER(CURDATE()) AS CHAR)), ' +
    ':SERIE_TOKENIZADA, :TIPO, NULLIF(:SUBTIPO, ''''), NULL, NULL, ' +
    'NOW(), NOW(), :USUARIO, :USUARIO)';

type
  TRepositorioSeriesEmpresaUniDAC = class(
    TInterfacedObject,
    IRepositorioSeriesEmpresa)
  private
    FConexion: TUniConnection;
    function ExisteSerieSolapada(
      const AEmpresa, AAlmacen, ACaja, ASerieTokenizada: string;
      const ATipo, ASubtipo: string): Boolean;
    procedure InsertarSerie(
      const AEmpresa, AAlmacen, ACaja, ASerieTokenizada: string;
      const ATipo, ASubtipo: string;
      const AUsuario: string);
  public
    constructor Create(AConexion: TUniConnection);
    function ListarTiposDocumento: TTiposDocumentoEmpresa;
    function CrearSerieSiFalta(
      const AEmpresa, AAlmacen, ACaja, ASerieTokenizada: string;
      const ATipo, ASubtipo: string;
      const AUsuario: string): Boolean;
    function EmpresaQueUsaSerie(
      const AEmpresa, ASerie, ASerieTokenizada: string): string;
  end;

constructor TRepositorioSeriesEmpresaUniDAC.Create(AConexion: TUniConnection);
begin
  inherited Create;
  if AConexion = nil then
    raise EArgumentNilException.Create('AConexion');
  FConexion := AConexion;
end;

function TRepositorioSeriesEmpresaUniDAC.ListarTiposDocumento:
  TTiposDocumentoEmpresa;
var
  Consulta: TUniQuery;
  Posicion: Integer;
begin
  SetLength(Result, 0);
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := FConexion;
    Consulta.SQL.Text := SQL_TIPOS_DOCUMENTO;
    Consulta.Open;
    while not Consulta.Eof do
    begin
      Posicion := Length(Result);
      SetLength(Result, Posicion + 1);
      Result[Posicion].Codigo :=
        Consulta.FieldByName('TIPO_DOC').AsString;
      Result[Posicion].Descripcion :=
        Trim(Consulta.FieldByName('DESCRIPCION_TIPO_DOCUMENTO_TD').AsString);
      Result[Posicion].UsaCaja :=
        Consulta.FieldByName('ESCAJA').AsString = 'S';
      Consulta.Next;
    end;
  finally
    FreeAndNil(Consulta);
  end;
end;

function TRepositorioSeriesEmpresaUniDAC.ExisteSerieSolapada(
  const AEmpresa, AAlmacen, ACaja, ASerieTokenizada: string;
  const ATipo, ASubtipo: string): Boolean;
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := FConexion;
    Consulta.SQL.Text := SQL_EXISTE_SERIE_SOLAPADA;
    Consulta.ParamByName('EMP').AsString := AEmpresa;
    Consulta.ParamByName('ALMACEN').AsString := AAlmacen;
    Consulta.ParamByName('CAJA').AsString := ACaja;
    Consulta.ParamByName('TIPO').AsString := ATipo;
    Consulta.ParamByName('SERIE_TOKENIZADA').AsString :=
      ASerieTokenizada;
    Consulta.ParamByName('SUBTIPO').AsString := ASubtipo;
    Consulta.Open;
    Result := not Consulta.IsEmpty;
  finally
    FreeAndNil(Consulta);
  end;
end;

procedure TRepositorioSeriesEmpresaUniDAC.InsertarSerie(
  const AEmpresa, AAlmacen, ACaja, ASerieTokenizada: string;
  const ATipo, ASubtipo: string;
  const AUsuario: string);
var
  Codigo: string;
  Consulta: TUniQuery;
begin
  Codigo := ObtenerSiguienteContador(FConexion, 'ES', AUsuario);
  if Trim(Codigo) = '' then
    raise Exception.Create(SErrorContadorSerieEmpresa);
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := FConexion;
    Consulta.SQL.Text := SQL_INSERTAR_SERIE;
    Consulta.ParamByName('CODIGO').AsString := Codigo;
    Consulta.ParamByName('EMP').AsString := AEmpresa;
    Consulta.ParamByName('ALMACEN').AsString := AAlmacen;
    Consulta.ParamByName('CAJA').AsString := ACaja;
    Consulta.ParamByName('SERIE_TOKENIZADA').AsString :=
      ASerieTokenizada;
    Consulta.ParamByName('TIPO').AsString := ATipo;
    Consulta.ParamByName('SUBTIPO').AsString := ASubtipo;
    Consulta.ParamByName('USUARIO').AsString := AUsuario;
    Consulta.Execute;
    AsegurarContadoresEmpresa(FConexion, AEmpresa, AUsuario);
  finally
    FreeAndNil(Consulta);
  end;
end;

function TRepositorioSeriesEmpresaUniDAC.CrearSerieSiFalta(
  const AEmpresa, AAlmacen, ACaja, ASerieTokenizada: string;
  const ATipo, ASubtipo: string;
  const AUsuario: string): Boolean;
begin
  Result := not ExisteSerieSolapada(
    AEmpresa,
    AAlmacen,
    ACaja,
    ASerieTokenizada,
    ATipo,
    ASubtipo);
  if Result then
    InsertarSerie(
      AEmpresa,
      AAlmacen,
      ACaja,
      ASerieTokenizada,
      ATipo,
      ASubtipo,
      AUsuario);
end;

function TRepositorioSeriesEmpresaUniDAC.EmpresaQueUsaSerie(
  const AEmpresa, ASerie, ASerieTokenizada: string): string;
begin
  Result := UniDataSeriesEmpresaRepositorio.EmpresaQueUsaSerie(
    FConexion, AEmpresa, ASerie, ASerieTokenizada, '', '');
end;

function PrimerValorSerie(AConexion: TUniConnection; const ASql: string;
  const AValores: array of string): string;
var
  Consulta: TUniQuery;
  i: Integer;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    Consulta.SQL.Text := ASql;
    for i := 0 to High(AValores) do
      Consulta.Params[i].AsString := AValores[i];
    Consulta.Open;
    Result := '';
    if not Consulta.IsEmpty then
      Result := Consulta.Fields[0].AsString;
  finally
    FreeAndNil(Consulta);
  end;
end;

function CodigosSerie(AConexion: TUniConnection; const ASql: string;
  const AValores: array of string): TArray<string>;
var
  Consulta: TUniQuery;
  i: Integer;
begin
  Result := nil;
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    Consulta.SQL.Text := ASql;
    for i := 0 to High(AValores) do
      Consulta.Params[i].AsString := AValores[i];
    Consulta.Open;
    while not Consulta.Eof do
    begin
      Result := Result + [Consulta.Fields[0].AsString];
      Consulta.Next;
    end;
  finally
    FreeAndNil(Consulta);
  end;
end;

function AlmacenesSerieEmpresa(AConexion: TUniConnection;
  const AEmpresa: string): TArray<string>;
begin
  Result := CodigosSerie(AConexion,
    'SELECT CODIGO_ALM_ALM FROM fza_almacenes ' +
    'WHERE CODIGO_EMP_ALM = :EMP AND ESACTIVO_ALM = ''S'' ' +
    'ORDER BY CODIGO_ALM_ALM', [AEmpresa]);
end;

function CajasSerieEmpresa(AConexion: TUniConnection;
  const AEmpresa, AAlmacen: string): TArray<string>;
begin
  Result := CodigosSerie(AConexion,
    'SELECT DISTINCT C.CODIGO_CAJA_ALMCAJ FROM fza_almacenes_cajas C ' +
    'JOIN fza_almacenes A ON A.CODIGO_ALM_ALM = C.CODIGO_ALM_ALMCAJ ' +
    'WHERE A.CODIGO_EMP_ALM = :EMP ' +
    'AND (:ALM = '''' OR C.CODIGO_ALM_ALMCAJ = :ALM) ' +
    'ORDER BY C.CODIGO_CAJA_ALMCAJ', [AEmpresa, AAlmacen]);
end;

// Otra serie de la misma empresa, tipo, almacén, caja y subtipo que
// cumpla ACondicion y coincida algún día con ASerie.
function OtraSerieIgualAmbito(AConexion: TUniConnection;
  const ASerie: TDatosSerieEmpresa; const ACondicion: string;
  const AValores: TArray<string>): string;
const
  SQL_MISMO_AMBITO =
    'SELECT EMPSER FROM fza_empresas_series ' +
    'WHERE CODIGO_EMP_EMPSER = :EMP AND CODIGO_SERIE_EMPSER <> :CODIGO ' +
    'AND TIPO_DOC_EMPSER = :TIPO ' +
    'AND IFNULL(CODIGO_ALM_EMPSER, '''') = :ALMACEN ' +
    'AND IFNULL(CODIGO_CAJA_EMPSER, '''') = :CAJA ' +
    'AND IFNULL(SUBTIPO_EMPSER, '''') = :SUBTIPO ' +
    'AND IFNULL(FECHA_DESDE_EMPSER, ''1900-01-01'') <= :HASTA ' +
    'AND IFNULL(FECHA_HASTA_EMPSER, ''9999-12-31'') >= :DESDE AND ';
var
  sDesde: string;
  sHasta: string;
begin
  sDesde := '1900-01-01';
  if ASerie.FechaDesde <> 0 then
    sDesde := FormatDateTime('yyyy-mm-dd', ASerie.FechaDesde);
  sHasta := '9999-12-31';
  if ASerie.FechaHasta <> 0 then
    sHasta := FormatDateTime('yyyy-mm-dd', ASerie.FechaHasta);
  Result := PrimerValorSerie(AConexion,
    SQL_MISMO_AMBITO + ACondicion + ' LIMIT 1',
    TArray<string>.Create(ASerie.Empresa, ASerie.Codigo, ASerie.Tipo,
      ASerie.Almacen, ASerie.Caja, ASerie.Subtipo, sHasta, sDesde) +
      AValores);
end;

procedure ValidarTipoSerieEmpresa(AConexion: TUniConnection;
  const ASerie: TDatosSerieEmpresa);
begin
  if ASerie.Tipo = '' then
    raise EValidacionBBDD.CreateFmt(SErrorSerieEmpresaSinTipo,
      [ASerie.Serie]);
  if PrimerValorSerie(AConexion,
       'SELECT T.TIPO FROM (' +
       'SELECT CODIGO_TIPO_DOCUMENTO_TD AS TIPO FROM fza_tipos_documentos ' +
       'UNION SELECT TIPO_DOC_CON FROM fza_contadores ' +
       'UNION SELECT ''VE'' UNION SELECT ''DE'' UNION SELECT ''DV'' ' +
       'UNION SELECT ''TR'' UNION SELECT ''TA'' UNION SELECT ''TP'' ' +
       'UNION SELECT ''TS'' UNION SELECT ''OV'') T ' +
       'WHERE T.TIPO = :TIPO LIMIT 1', [ASerie.Tipo]) = '' then
    raise EValidacionBBDD.CreateFmt(SErrorSerieEmpresaTipoInexistente,
      [ASerie.Tipo]);
end;

procedure ValidarUbicacionSerieEmpresa(AConexion: TUniConnection;
  const ASerie: TDatosSerieEmpresa);
begin
  if (ASerie.Almacen <> '') and (PrimerValorSerie(AConexion,
       'SELECT CODIGO_ALM_ALM FROM fza_almacenes ' +
       'WHERE CODIGO_ALM_ALM = :ALM', [ASerie.Almacen]) = '') then
    raise EValidacionBBDD.CreateFmt(SErrorSerieEmpresaAlmacenInexistente,
      [ASerie.Almacen]);
  if (ASerie.Caja <> '') and (PrimerValorSerie(AConexion,
       'SELECT CODIGO_CAJA_ALMCAJ FROM fza_almacenes_cajas ' +
       'WHERE CODIGO_CAJA_ALMCAJ = :CAJA ' +
       'AND (:ALM = '''' OR CODIGO_ALM_ALMCAJ = :ALM) LIMIT 1',
       [ASerie.Caja, ASerie.Almacen]) = '') then
    raise EValidacionBBDD.CreateFmt(SErrorSerieEmpresaCajaInexistente,
      [ASerie.Caja]);
end;

procedure ValidarSerieEmpresa(AConexion: TUniConnection;
  const ASerie: TDatosSerieEmpresa);
var
  sOtra: string;
begin
  if AConexion = nil then
    raise EArgumentNilException.Create('AConexion');
  if ASerie.ComprobarTipo then
    ValidarTipoSerieEmpresa(AConexion, ASerie);
  if ASerie.ComprobarUbicacion then
    ValidarUbicacionSerieEmpresa(AConexion, ASerie);
  if (ASerie.FechaDesde <> 0) and (ASerie.FechaHasta <> 0) and
     (ASerie.FechaDesde > ASerie.FechaHasta) then
    raise EValidacionBBDD.CreateFmt(SErrorSerieEmpresaFechas,
      [DateToStr(ASerie.FechaDesde), DateToStr(ASerie.FechaHasta)]);
  if ASerie.Tipo <> '' then
  begin
    sOtra := OtraSerieIgualAmbito(AConexion, ASerie,
      '(EMPSER = :SERIE OR (:TOKENIZADA <> '''' ' +
      'AND IFNULL(SERIE_TOKENIZADA_EMPSER, '''') = :TOKENIZADA))',
      [ASerie.Serie, ASerie.SerieTokenizada]);
    if sOtra <> '' then
      raise EValidacionBBDD.CreateFmt(SErrorSerieEmpresaRepetida, [sOtra]);
    // Una serie ya terminada no compite: se cierra la vieja poniéndole
    // «Hasta» y se marca la nueva.
    if ASerie.EsDefecto and
       ((ASerie.FechaHasta = 0) or (ASerie.FechaHasta >= Date)) then
    begin
      sOtra := OtraSerieIgualAmbito(AConexion, ASerie,
        'ESDEFECTO_EMPSER = ''S'' AND (FECHA_HASTA_EMPSER IS NULL ' +
        'OR FECHA_HASTA_EMPSER >= CURDATE())', []);
      if sOtra <> '' then
        raise EValidacionBBDD.CreateFmt(SErrorSerieEmpresaDosPorDefecto,
          [sOtra]);
    end;
  end;
end;

function CrearRepositorioSeriesEmpresaUniDAC(
  AConexion: TUniConnection): IRepositorioSeriesEmpresa;
begin
  Result := TRepositorioSeriesEmpresaUniDAC.Create(AConexion);
end;

function EmpresaQueUsaSerie(
  AConexion: TUniConnection;
  const AEmpresa, ASerie, ASerieTokenizada, ATipo,
    ACodigoSerieExcluida: string): string;
var
  Consulta: TUniQuery;
begin
  if AConexion = nil then
    raise EArgumentNilException.Create('AConexion');
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    Consulta.SQL.Text := SQL_EMPRESA_QUE_USA_SERIE;
    Consulta.ParamByName('EMP').AsString := Trim(AEmpresa);
    Consulta.ParamByName('CODIGO').AsString := Trim(ACodigoSerieExcluida);
    Consulta.ParamByName('SERIE').AsString := Trim(ASerie);
    Consulta.ParamByName('TOKENIZADA').AsString := Trim(ASerieTokenizada);
    Consulta.ParamByName('TIPO').AsString := Trim(ATipo);
    Consulta.ParamByName('OV').AsString := TIPO_SERIE_OPERACIONES_CAJA;
    Consulta.Open;
    Result := '';
    if not Consulta.IsEmpty then
      Result := Consulta.Fields[0].AsString;
  finally
    FreeAndNil(Consulta);
  end;
end;

end.
