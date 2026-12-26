unit UniDataInformeEfectosPagoRepositorio;

interface

uses
  Uni, inLibInformeEfectosPagoPersistenciaIntf;

function CrearRepositorioInformeEfectosPagoUniDAC(
  AConexion: TUniConnection): IRepositorioInformeEfectosPago;

function ClientesInformeCobros(AConexion: TUniConnection): TUniQuery;

function PrepararInformeCobrosPendientes(AConexion: TUniConnection;
  const AEmpresa, ACliente: string; AFecha: TDateTime;
  ADesde: TDateTime = 0; AHasta: TDateTime = 0;
  ASituacion: Integer = 0; ARemesa: Integer = 0
  ): IResultadoInformeEfectosPago;

implementation

uses
  inLibMsgComun, inLibMsgVentas, inLibMsgFacturas,
  System.SysUtils, System.Classes, System.DateUtils, Data.DB;

const
  ESTADOS_EFECTO: array[0..6] of string = ('PENDIENTE', 'PARCIAL',
    'PAGADO', 'REMESADO', 'DEVUELTO', 'ANULADO', 'CONCILIADO');
  // Descripciones estándar: las que escribe el usuario no se traducen.
  TIPOS_EFECTO: array[0..4] of string = ('Recibo domiciliado',
    'Pago al contado', 'Transferencia bancaria', 'Pagare', 'Confirming');

// La expresión con cada valor conocido cambiado por su texto en pantalla.
function ValorTraducidoSql(const AExpresion, APrefijo: string;
  const AValores: array of string): string;
var
  iValor: Integer;
begin
  Result := 'CASE ' + AExpresion;
  for iValor := 0 to High(AValores) do
    Result := Result + ' WHEN ' + QuotedStr(AValores[iValor]) +
      ' THEN :' + APrefijo + IntToStr(iValor);
  Result := Result + ' ELSE ' + AExpresion + ' END';
end;

procedure PonerValoresTraducidos(AConsulta: TUniQuery;
  const APrefijo, ACampo: string; const AValores: array of string);
var
  iValor: Integer;
begin
  for iValor := 0 to High(AValores) do
    AConsulta.ParamByName(APrefijo + IntToStr(iValor)).AsString :=
      TextoValorDocumento(ACampo, AValores[iValor]);
end;

type
  TResultadoInformeEfectosPagoUniDAC = class(
    TInterfacedObject,
    IResultadoInformeEfectosPago)
  private
    FDataSet: TDataSet;
  public
    constructor Create(ADataSet: TDataSet);
    destructor Destroy; override;
    function DataSet: TDataSet;
  end;

  TRepositorioInformeEfectosPagoUniDAC = class(
    TInterfacedObject,
    IRepositorioInformeEfectosPago)
  private
    FConexion: TUniConnection;
    function ExisteTabla(const ANombreTabla: string): Boolean;
    function LeerOpciones(
      AConsulta: TUniQuery): TOpcionesInformeEfectosPago;
    function CampoFechaSql(ATipoFecha: Integer): string;
    function NivelN(
      const ANiveles: TArray<string>;
      AIndice: Integer): string;
    function GrupoCodigoSql(const ACodigo: string): string;
    function GrupoEtiquetaSql(const ACodigo: string): string;
    function ConstruirSql(
      const ACriterios: TCriteriosInformeEfectosPago): string;
  public
    constructor Create(AConexion: TUniConnection);
    function ListarTipos: TOpcionesInformeEfectosPago;
    function ListarSituaciones: TOpcionesInformeEfectosPago;
    function ListarBancos: TOpcionesInformeEfectosPago;
    function Preparar(
      const ACriterios: TCriteriosInformeEfectosPago
    ): IResultadoInformeEfectosPago;
  end;

constructor TResultadoInformeEfectosPagoUniDAC.Create(ADataSet: TDataSet);
begin
  inherited Create;
  FDataSet := ADataSet;
end;

destructor TResultadoInformeEfectosPagoUniDAC.Destroy;
begin
  FreeAndNil(FDataSet);
  inherited Destroy;
end;

function TResultadoInformeEfectosPagoUniDAC.DataSet: TDataSet;
begin
  Result := FDataSet;
end;

constructor TRepositorioInformeEfectosPagoUniDAC.Create(
  AConexion: TUniConnection);
begin
  inherited Create;
  FConexion := AConexion;
end;

function TRepositorioInformeEfectosPagoUniDAC.ExisteTabla(
  const ANombreTabla: string): Boolean;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'SELECT COUNT(*) AS C FROM INFORMATION_SCHEMA.TABLES ' +
      'WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :TABLA';
    oConsulta.ParamByName('TABLA').AsString := ANombreTabla;
    oConsulta.Open;
    Result := oConsulta.FieldByName('C').AsInteger > 0;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioInformeEfectosPagoUniDAC.LeerOpciones(
  AConsulta: TUniQuery): TOpcionesInformeEfectosPago;
var
  iOpcion: Integer;
begin
  SetLength(Result, 0);
  AConsulta.Open;
  while not AConsulta.Eof do
  begin
    iOpcion := Length(Result);
    SetLength(Result, iOpcion + 1);
    Result[iOpcion].Codigo := AConsulta.FieldByName('COD').AsString;
    Result[iOpcion].Nombre := AConsulta.FieldByName('NOM').AsString;
    AConsulta.Next;
  end;
end;

function TRepositorioInformeEfectosPagoUniDAC.ListarTipos:
  TOpcionesInformeEfectosPago;
var
  iOpcion: Integer;
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'SELECT DISTINCT e.CODIGO_TEFE_EFEC AS COD, ' +
      'COALESCE(NULLIF(t.DESCRIPCION_TEFE, ''''), ' +
      'e.CODIGO_TEFE_EFEC) AS NOM ' +
      'FROM fza_efectos_compra e ' +
      'LEFT JOIN fza_tipos_efecto t ' +
      'ON t.CODIGO_TEFE = e.CODIGO_TEFE_EFEC ' +
      'WHERE COALESCE(e.CODIGO_TEFE_EFEC, '''') <> '''' ' +
      'ORDER BY NOM, COD';
    Result := LeerOpciones(oConsulta);
    for iOpcion := 0 to High(Result) do
      Result[iOpcion].Nombre := TextoValorDocumento(
        'DESCRIPCION_TEFE_VIEW_EFEC', Result[iOpcion].Nombre);
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioInformeEfectosPagoUniDAC.ListarSituaciones:
  TOpcionesInformeEfectosPago;
var
  iOpcion: Integer;
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'SELECT DISTINCT COALESCE(NULLIF(ESTADO_EFEC, ''''), ' +
      '''PENDIENTE'') AS COD, ' +
      'COALESCE(NULLIF(ESTADO_EFEC, ''''), ''PENDIENTE'') AS NOM ' +
      'FROM fza_efectos_compra ORDER BY COD';
    Result := LeerOpciones(oConsulta);
    for iOpcion := 0 to High(Result) do
      Result[iOpcion].Nombre := TextoValorDocumento('ESTADO_EFEC',
        Result[iOpcion].Codigo);
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioInformeEfectosPagoUniDAC.ListarBancos:
  TOpcionesInformeEfectosPago;
var
  bBancos: Boolean;
  bEmpresasBancos: Boolean;
  oConsulta: TUniQuery;
  sSql: string;
begin
  bEmpresasBancos := ExisteTabla('fza_empresas_bancos');
  bBancos := ExisteTabla('fza_bancos');
  sSql :=
    'SELECT DISTINCT COALESCE(NULLIF(e.CODIGO_EMPBAN_EFEC, ''''), ' +
    '''-'') AS COD, ';
  if bEmpresasBancos and bBancos then
    sSql := sSql +
      'COALESCE(NULLIF(b.NOMBRE_BAN, ''''), ' +
      'NULLIF(eb.NOMBRE_EMPBAN, ''''), ' +
      'NULLIF(e.CODIGO_EMPBAN_EFEC, ''''), ' +
      ':TX_SIN_BANCO) AS NOM FROM fza_efectos_compra e ' +
      'LEFT JOIN fza_empresas_bancos eb ' +
      'ON eb.CODIGO_EMPBAN = e.CODIGO_EMPBAN_EFEC ' +
      'LEFT JOIN fza_bancos b ON b.CODIGO_BAN = eb.CODIGO_BAN_EMPBAN '
  else if bEmpresasBancos then
    sSql := sSql +
      'COALESCE(NULLIF(eb.NOMBRE_EMPBAN, ''''), ' +
      'NULLIF(e.CODIGO_EMPBAN_EFEC, ''''), ' +
      ':TX_SIN_BANCO) AS NOM FROM fza_efectos_compra e ' +
      'LEFT JOIN fza_empresas_bancos eb ' +
      'ON eb.CODIGO_EMPBAN = e.CODIGO_EMPBAN_EFEC '
  else
    sSql := sSql +
      'COALESCE(NULLIF(e.CODIGO_EMPBAN_EFEC, ''''), ' +
      ':TX_SIN_BANCO) AS NOM FROM fza_efectos_compra e ';
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := sSql + 'ORDER BY NOM, COD';
    oConsulta.ParamByName('TX_SIN_BANCO').AsString :=
      SSinBancoRemesaEfectosPago;
    Result := LeerOpciones(oConsulta);
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioInformeEfectosPagoUniDAC.CampoFechaSql(
  ATipoFecha: Integer): string;
begin
  if ATipoFecha = 0 then
    Result := 'COALESCE(E.FECHA_FACTURA_VIEW_EFEC, F.FECHA_FACC, ' +
      'E.FECHA_EMISION_EFEC, E.FECHA_VENCIMIENTO_EFEC)'
  else if ATipoFecha = 1 then
    Result := 'COALESCE(F.FECHA_VALOR_FACC, E.FECHA_EMISION_EFEC, ' +
      'E.FECHA_FACTURA_VIEW_EFEC, E.FECHA_VENCIMIENTO_EFEC)'
  else
    Result := 'COALESCE(E.FECHA_VENCIMIENTO_EFEC, ' +
      'E.FECHA_FACTURA_VIEW_EFEC, E.FECHA_EMISION_EFEC)';
end;

function TRepositorioInformeEfectosPagoUniDAC.NivelN(
  const ANiveles: TArray<string>;
  AIndice: Integer): string;
begin
  if (AIndice >= 0) and (AIndice < Length(ANiveles)) then
    Result := ANiveles[AIndice]
  else
    Result := '';
end;

function TRepositorioInformeEfectosPagoUniDAC.GrupoCodigoSql(
  const ACodigo: string): string;
begin
  if SameText(ACodigo, 'ALM') then
    Result := 'COALESCE(NULLIF(D.CODIGO_ALM_EFEC, ''''), ''-'')'
  else if SameText(ACodigo, 'FECHA') then
    Result := 'DATE_FORMAT(D.FECHA_FILTRO_EFEC, ''%Y-%m-%d'')'
  else if SameText(ACodigo, 'PRV') then
    Result := 'COALESCE(NULLIF(D.CODIGO_PRV_EFEC, ''''), ''-'')'
  else if SameText(ACodigo, 'BANCO') then
    Result := 'D.CODIGO_BANCO_REMESA'
  else if SameText(ACodigo, 'ESTADO') then
    Result := 'D.SITUACION_COD_EFEC'
  else if SameText(ACodigo, 'TEFE') then
    Result := 'COALESCE(NULLIF(D.CODIGO_TEFE_EFEC, ''''), ''-'')'
  else
    Result := '''''';
end;

function TRepositorioInformeEfectosPagoUniDAC.GrupoEtiquetaSql(
  const ACodigo: string): string;
begin
  if SameText(ACodigo, 'ALM') then
    Result := 'CONCAT(:GR_ALM, '' '', ' + GrupoCodigoSql('ALM') + ')'
  else if SameText(ACodigo, 'FECHA') then
    Result := 'CONCAT(:GR_FECHA, '' '', DATE_FORMAT(D.FECHA_FILTRO_EFEC, ' +
      '''%d/%m/%Y''))'
  else if SameText(ACodigo, 'PRV') then
    Result := 'CONCAT(:GR_PRV, '' '', D.CODIGO_PRV_EFEC, '' '', ' +
      'D.PROVEEDOR_EFEC)'
  else if SameText(ACodigo, 'BANCO') then
    Result := 'CONCAT(:GR_BANCO, '' '', D.BANCO_REMESA_EFEC)'
  else if SameText(ACodigo, 'ESTADO') then
    Result := 'CONCAT(:GR_ESTADO, '' '', D.SITUACION_EFEC)'
  else if SameText(ACodigo, 'TEFE') then
    Result := 'CONCAT(:GR_TEFE, '' '', D.TIPO_EFECTO_EFEC)'
  else
    Result := '''''';
end;

function TRepositorioInformeEfectosPagoUniDAC.ConstruirSql(
  const ACriterios: TCriteriosInformeEfectosPago): string;
var
  bBancos: Boolean;
  bEmpresasBancos: Boolean;
  sl: TStringList;
  procedure Anadir(const ALinea: string);
  begin
    sl.Add(ALinea);
  end;
begin
  bEmpresasBancos := ExisteTabla('fza_empresas_bancos');
  bBancos := ExisteTabla('fza_bancos');
  sl := TStringList.Create;
  try
    Anadir('SELECT D.*,');
    Anadir('       ' + GrupoCodigoSql(NivelN(ACriterios.Niveles, 0)) +
      ' AS GRUPO1_COD,');
    Anadir('       ' + GrupoEtiquetaSql(NivelN(ACriterios.Niveles, 0)) +
      ' AS GRUPO1_ETIQ,');
    Anadir('       ' + GrupoCodigoSql(NivelN(ACriterios.Niveles, 1)) +
      ' AS GRUPO2_COD,');
    Anadir('       ' + GrupoEtiquetaSql(NivelN(ACriterios.Niveles, 1)) +
      ' AS GRUPO2_ETIQ,');
    Anadir('       ' + GrupoCodigoSql(NivelN(ACriterios.Niveles, 2)) +
      ' AS GRUPO3_COD,');
    Anadir('       ' + GrupoEtiquetaSql(NivelN(ACriterios.Niveles, 2)) +
      ' AS GRUPO3_ETIQ');
    Anadir('FROM (');
    Anadir('SELECT CONCAT(E.SERIE_FACC_EFEC, ''.'', E.NUMERO_FACC_EFEC,');
    Anadir('       ''/'', LPAD(E.NUMERO_EFEC, 3, ''0'')) ' +
      'AS IDENTIFICADOR_EFECTO,');
    Anadir(ValorTraducidoSql('COALESCE(NULLIF(' +
      'E.DESCRIPCION_TEFE_VIEW_EFEC, ''''), :TX_SIN_TIPO)', 'TT',
      TIPOS_EFECTO) + ' AS TIPO_EFECTO_EFEC,');
    Anadir('COALESCE(NULLIF(F.CODIGO_ALM_FACC, ''''), '''') ' +
      'AS CODIGO_ALM_EFEC,');
    Anadir('COALESCE(NULLIF(E.CODIGO_PRV_EFEC, ''''), '''') ' +
      'AS CODIGO_PRV_EFEC,');
    Anadir('COALESCE(NULLIF(E.NOMBRE_PRV_VIEW_EFEC, ''''), ' +
      'NULLIF(E.RAZON_SOCIAL_PRV_EFEC, ''''), E.CODIGO_PRV_EFEC) ' +
      'AS PROVEEDOR_EFEC,');
    Anadir('COALESCE(NULLIF(E.ESTADO_EFEC, ''''), ''PENDIENTE'') ' +
      'AS SITUACION_COD_EFEC,');
    Anadir(ValorTraducidoSql('COALESCE(NULLIF(E.ESTADO_EFEC, ''''), ' +
      '''PENDIENTE'')', 'TE', ESTADOS_EFECTO) + ' AS SITUACION_EFEC,');
    Anadir('E.FECHA_VENCIMIENTO_EFEC,');
    Anadir('COALESCE(E.FECHA_FACTURA_VIEW_EFEC, F.FECHA_FACC) ' +
      'AS FECHA_DOCUMENTO_EFEC,');
    Anadir('COALESCE(F.FECHA_VALOR_FACC, E.FECHA_EMISION_EFEC) ' +
      'AS FECHA_VALOR_EFEC,');
    Anadir(CampoFechaSql(ACriterios.TipoFecha) + ' AS FECHA_FILTRO_EFEC,');
    Anadir('DATEDIFF(E.FECHA_VENCIMIENTO_EFEC, ' +
      'COALESCE(E.FECHA_FACTURA_VIEW_EFEC, F.FECHA_FACC, ' +
      'E.FECHA_EMISION_EFEC)) AS DIAS_EFEC,');
    Anadir('GREATEST(COALESCE(E.IMPORTE_EFEC, 0), 0) ' +
      'AS IMPORTE_BRUTO_EFEC,');
    Anadir('CASE WHEN E.ESTADO_EFEC = ''PAGADO'' THEN 0 ' +
      'ELSE GREATEST(COALESCE(E.IMPORTE_PENDIENTE_EFEC, 0), 0) END ' +
      'AS IMPORTE_PENDIENTE_BRUTO_EFEC,');
    Anadir('(SELECT COALESCE(-SUM(C.IMPORTE_EFEC), 0) ' +
      'FROM fza_efectos_compra C ' +
      'WHERE C.SERIE_FACC_CONCILIACION_EFEC = E.SERIE_FACC_EFEC ' +
      'AND C.NUMERO_FACC_CONCILIACION_EFEC = E.NUMERO_FACC_EFEC ' +
      'AND C.NUMERO_EFEC_CONCILIACION_EFEC = E.NUMERO_EFEC ' +
      'AND C.CODIGO_EMP_EFEC = E.CODIGO_EMP_EFEC ' +
      'AND C.CODIGO_PRV_EFEC = E.CODIGO_PRV_EFEC ' +
      'AND C.TIPO_PAGO_EFEC = ''COMPENSACION'' ' +
      'AND C.ESTADO_EFEC = ''CONCILIADO'' AND C.IMPORTE_EFEC < 0) ' +
      'AS IMPORTE_COMPENSADO_EFEC,');
    Anadir('COALESCE(E.IMPORTE_EFEC, 0) AS IMPORTE_EFEC,');
    Anadir('CASE WHEN E.ESTADO_EFEC = ''PAGADO'' THEN ' +
      'COALESCE(E.IMPORTE_EFEC, E.IMPORTE_PAGADO_EFEC, 0) ' +
      'ELSE COALESCE(E.IMPORTE_PAGADO_EFEC, 0) END AS IMPORTE_PAGADO_EFEC,');
    Anadir('CASE WHEN E.ESTADO_EFEC = ''PAGADO'' THEN 0 ' +
      'ELSE COALESCE(E.IMPORTE_PENDIENTE_EFEC, 0) END ' +
      'AS IMPORTE_PENDIENTE_EFEC,');
    Anadir('E.SERIE_FACC_EFEC, E.NUMERO_FACC_EFEC, E.NUMERO_EFEC,');
    Anadir('E.CODIGO_TEFE_EFEC,');
    Anadir('COALESCE(NULLIF(E.SERIE_REMC_EFEC, ''''), '''') ' +
      'AS SERIE_REMC_EFEC,');
    Anadir('COALESCE(NULLIF(E.NUMERO_REMC_EFEC, ''''), '''') ' +
      'AS NUMERO_REMC_EFEC,');
    Anadir('CASE WHEN COALESCE(NULLIF(E.SERIE_REMC_EFEC, ''''), '''') = '''' ' +
      'THEN COALESCE(NULLIF(E.NUMERO_REMC_EFEC, ''''), '''') ' +
      'WHEN COALESCE(NULLIF(E.NUMERO_REMC_EFEC, ''''), '''') = '''' ' +
      'THEN E.SERIE_REMC_EFEC ELSE CONCAT(E.SERIE_REMC_EFEC, ''/'', ' +
      'E.NUMERO_REMC_EFEC) END AS REMESA_EFEC,');
    Anadir('COALESCE(NULLIF(E.CODIGO_EMPBAN_EFEC, ''''), ''-'') ' +
      'AS CODIGO_BANCO_REMESA,');
    if bEmpresasBancos and bBancos then
      Anadir('COALESCE(NULLIF(B.NOMBRE_BAN, ''''), ' +
        'NULLIF(EB.NOMBRE_EMPBAN, ''''), ' +
        'NULLIF(E.CODIGO_EMPBAN_EFEC, ''''), :TX_SIN_BANCO) ' +
        'AS BANCO_REMESA_EFEC,')
    else if bEmpresasBancos then
      Anadir('COALESCE(NULLIF(EB.NOMBRE_EMPBAN, ''''), ' +
        'NULLIF(E.CODIGO_EMPBAN_EFEC, ''''), :TX_SIN_BANCO) ' +
        'AS BANCO_REMESA_EFEC,')
    else
      Anadir('COALESCE(NULLIF(E.CODIGO_EMPBAN_EFEC, ''''), ' +
        ':TX_SIN_BANCO) AS BANCO_REMESA_EFEC,');
    Anadir('COALESCE(NULLIF(E.REFERENCIA_DOCUMENTO_EFEC, ''''), ' +
      'NULLIF(E.DOC_EXTERNO_EFEC, ''''), CONCAT(E.SERIE_FACC_EFEC, ''/'', ' +
      'E.NUMERO_FACC_EFEC)) AS REFERENCIA_EFEC');
    Anadir('FROM vi_efectos_compra E');
    Anadir('LEFT JOIN fza_facturas_compra F ' +
      'ON F.SERIE_FACC = E.SERIE_FACC_EFEC ' +
      'AND F.NUMERO_FACC = E.NUMERO_FACC_EFEC');
    if bEmpresasBancos then
      Anadir('LEFT JOIN fza_empresas_bancos EB ' +
        'ON EB.CODIGO_EMPBAN = E.CODIGO_EMPBAN_EFEC');
    if bEmpresasBancos and bBancos then
      Anadir('LEFT JOIN fza_bancos B ' +
        'ON B.CODIGO_BAN = EB.CODIGO_BAN_EMPBAN');
    Anadir('WHERE E.CODIGO_EMP_EFEC = :pEMPRESA');
    Anadir(') D');
    Anadir('WHERE D.FECHA_FILTRO_EFEC >= :pDESDE');
    Anadir('AND D.FECHA_FILTRO_EFEC <= :pHASTA');
    Anadir('AND (:pALM = '''' OR FIND_IN_SET(D.CODIGO_ALM_EFEC, :pALM))');
    Anadir('AND (:pPRV = '''' OR FIND_IN_SET(D.CODIGO_PRV_EFEC, :pPRV))');
    Anadir('AND (:pTIP = '''' OR FIND_IN_SET(D.CODIGO_TEFE_EFEC, :pTIP))');
    Anadir('AND (:pEST = '''' OR FIND_IN_SET(D.SITUACION_COD_EFEC, :pEST))');
    Anadir('AND (:pBAN = '''' OR FIND_IN_SET(D.CODIGO_BANCO_REMESA, :pBAN))');
    Anadir('AND (:pNUMDESDE = '''' OR ' +
      'D.IDENTIFICADOR_EFECTO >= :pNUMDESDE)');
    Anadir('AND (:pNUMHASTA = '''' OR ' +
      'D.IDENTIFICADOR_EFECTO <= :pNUMHASTA)');
    Anadir('AND (:pMODOEST = 3 OR (:pMODOEST = 0 AND ' +
      'ABS(D.IMPORTE_PENDIENTE_EFEC) <= 0.0001) ' +
      'OR (:pMODOEST = 1 AND ' +
      'D.SITUACION_COD_EFEC = ''DEVUELTO'') OR (:pMODOEST = 2 AND ' +
      'ABS(D.IMPORTE_PENDIENTE_EFEC) > 0.0001 ' +
      'AND D.SITUACION_COD_EFEC NOT IN ' +
      '(''PAGADO'', ''ANULADO'', ''CONCILIADO'')))');
    Anadir('ORDER BY GRUPO1_COD, GRUPO2_COD, GRUPO3_COD, ' +
      'D.FECHA_VENCIMIENTO_EFEC, D.IDENTIFICADOR_EFECTO');
    Result := sl.Text;
  finally
    FreeAndNil(sl);
  end;
end;

function TRepositorioInformeEfectosPagoUniDAC.Preparar(
  const ACriterios: TCriteriosInformeEfectosPago
): IResultadoInformeEfectosPago;
var
  oConsulta: TUniQuery;

  // El rótulo solo está en la consulta si se agrupa por ese dato.
  procedure PonerGrupo(const ANombre, ATexto: string);
  begin
    if oConsulta.Params.FindParam(ANombre) <> nil then
      oConsulta.ParamByName(ANombre).AsString := ATexto;
  end;

begin
  if Trim(ACriterios.Empresa) = '' then
    raise EArgumentException.Create(STextoDebeIndicarLaEmpresaDeSesionComun);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := ConstruirSql(ACriterios);
    PonerValoresTraducidos(oConsulta, 'TE', 'ESTADO_EFEC', ESTADOS_EFECTO);
    PonerValoresTraducidos(oConsulta, 'TT', 'DESCRIPCION_TEFE_VIEW_EFEC',
      TIPOS_EFECTO);
    oConsulta.ParamByName('TX_SIN_BANCO').AsString :=
      SSinBancoRemesaEfectosPago;
    oConsulta.ParamByName('TX_SIN_TIPO').AsString :=
      STipoNoDefinidoEfectosPago;
    PonerGrupo('GR_ALM', SGrupoAlmacenEfectosPago);
    PonerGrupo('GR_FECHA', SGrupoFechaEfectosPago);
    PonerGrupo('GR_PRV', SGrupoProveedorEfectosPago);
    PonerGrupo('GR_BANCO', SGrupoBancoEfectosPago);
    PonerGrupo('GR_ESTADO', SGrupoSituacionEfectosPago);
    PonerGrupo('GR_TEFE', SGrupoTipoEfectosPago);
    oConsulta.ParamByName('pEMPRESA').AsString := ACriterios.Empresa;
    oConsulta.ParamByName('pDESDE').AsDateTime := ACriterios.FechaDesde;
    oConsulta.ParamByName('pHASTA').AsDateTime := ACriterios.FechaHasta;
    oConsulta.ParamByName('pALM').AsString := ACriterios.Almacenes;
    oConsulta.ParamByName('pPRV').AsString := ACriterios.Proveedores;
    oConsulta.ParamByName('pTIP').AsString := ACriterios.Tipos;
    oConsulta.ParamByName('pEST').AsString := ACriterios.Situaciones;
    oConsulta.ParamByName('pBAN').AsString := ACriterios.Bancos;
    oConsulta.ParamByName('pNUMDESDE').AsString := ACriterios.NumeroDesde;
    oConsulta.ParamByName('pNUMHASTA').AsString := ACriterios.NumeroHasta;
    oConsulta.ParamByName('pMODOEST').AsInteger := ACriterios.ModoSituacion;
    oConsulta.Open;
    Result := TResultadoInformeEfectosPagoUniDAC.Create(oConsulta);
  except
    FreeAndNil(oConsulta);
    raise;
  end;
end;

function ClientesInformeCobros(AConexion: TUniConnection): TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  try
    Result.Connection := AConexion;
    Result.SQL.Text :=
      'SELECT CODIGO_CLI_CLI AS `Código`, RAZON_SOCIAL_CLI AS `Razón Social`, ' +
      'NIF_CLI AS NIF FROM fza_clientes ORDER BY RAZON_SOCIAL_CLI';
    Result.Open;
  except
    Result.Free;
    raise;
  end;
end;

function PrepararInformeCobrosPendientes(AConexion: TUniConnection;
  const AEmpresa, ACliente: string; AFecha: TDateTime;
  ADesde: TDateTime; AHasta: TDateTime;
  ASituacion: Integer; ARemesa: Integer): IResultadoInformeEfectosPago;
var
  oConsulta: TUniQuery;
begin
  if Trim(AEmpresa) = '' then
    raise EArgumentException.Create(STextoDebeIndicarLaEmpresaDeSesionComun);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := AConexion;
    // Un cobro parcial deja un efecto cobrado y otro por el resto.
    // Se conserva el importe cobrado después de la fecha de corte.
    oConsulta.SQL.Text :=
      'WITH CARTERA AS (' +
      ' SELECT E.*, F.CODIGO_ALM_FAC, F.ESCONSOLIDADA_FAC, F.FECHA_FAC,' +
      ' T.DESCRIPCION_TEFE, CASE' +
      ' WHEN E.ESTADO_EFV = ''DEVUELTO'' THEN 3' +
      ' WHEN E.ESTADO_EFV = ''REMESADO'' THEN 4' +
      ' WHEN E.FECHA_VENCIMIENTO_EFV <= :CORTE THEN 2' +
      ' ELSE 1 END AS ESTADO_CORTE,' +
      ' CASE WHEN E.ESTADO_EFV IN (''ANULADO'', ''CONCILIADO'') THEN' +
      '   CASE WHEN E.INSTANTE_MODIF >= :LIMITE THEN COALESCE(' +
      '        E.IMPORTE_EFV, 0) ELSE 0 END' +
      ' WHEN E.FECHA_COBRO_EFV >= :LIMITE THEN COALESCE(E.IMPORTE_EFV, 0)' +
      ' ELSE COALESCE(E.IMPORTE_PENDIENTE_EFV, E.IMPORTE_EFV, 0)' +
      ' END AS SALDO_CORTE' +
      ' FROM fza_efectos_venta E' +
      ' LEFT JOIN fza_facturas F ON F.SERIE_FAC = E.SERIE_FAC_EFV' +
      '   AND F.NUMERO_FAC = E.NUMERO_FAC_EFV' +
      ' LEFT JOIN fza_tipos_efecto T ON T.CODIGO_TEFE = E.CODIGO_TEFE_EFV' +
      ' WHERE E.CODIGO_EMP_EFV = :EMPRESA AND E.FECHA_EMISION_EFV < :LIMITE' +
      '   AND (:CLIENTE = '''' OR E.CODIGO_CLI_EFV = :CLIENTE)' +
      '   AND (E.INSTANTE_ALTA < :LIMITE OR NOT EXISTS (' +
      '     SELECT 1 FROM fza_efectos_venta O' +
      '     WHERE O.SERIE_FAC_CONCILIACION_EFV = E.SERIE_FAC_EFV' +
      '       AND O.NUMERO_FAC_CONCILIACION_EFV = E.NUMERO_FAC_EFV' +
      '       AND O.NUMERO_EFV_CONCILIACION_EFV = E.NUMERO_EFV)))' +
      ' SELECT CONCAT_WS(''/'', SERIE_FAC_EFV, NUMERO_FAC_EFV,' +
      '   NUMERO_EFV) AS IDENTIFICADOR_EFECTO,' +
      ' ' + ValorTraducidoSql('COALESCE(DESCRIPCION_TEFE, ' +
      'CODIGO_TEFE_EFV)', 'TT', TIPOS_EFECTO) + ' AS TIPO_EFECTO_EFEC,' +
      ' CODIGO_ALM_FAC AS CODIGO_ALM_EFEC, CODIGO_CLI_EFV AS CODIGO_PRV_EFEC,' +
      ' RAZON_SOCIAL_CLI_EFV AS PROVEEDOR_EFEC,' +
      ' CAST(:CORTE AS DATE) AS FECHA_FILTRO_EFEC,' +
      ' COALESCE(FECHA_FAC, FECHA_EMISION_EFV) AS FECHA_DOCUMENTO_EFEC,' +
      ' FECHA_VENCIMIENTO_EFV AS FECHA_VENCIMIENTO_EFEC,' +
      ' IF(FECHA_COBRO_EFV < :LIMITE, FECHA_COBRO_EFV, NULL) AS FECHA_VALOR_EFEC,' +
      ' DATEDIFF(:CORTE, FECHA_VENCIMIENTO_EFV) AS DIAS_EFEC,' +
      ' IMPORTE_EFV AS IMPORTE_EFEC, IMPORTE_EFV AS IMPORTE_BRUTO_EFEC,' +
      ' IMPORTE_EFV - SALDO_CORTE AS IMPORTE_PAGADO_EFEC,' +
      ' SALDO_CORTE AS IMPORTE_PENDIENTE_EFEC,' +
      ' SALDO_CORTE AS IMPORTE_PENDIENTE_BRUTO_EFEC,' +
      ' 0 AS IMPORTE_COMPENSADO_EFEC,' +
      ' CONCAT(IF(ESCONSOLIDADA_FAC = ''S'', '''',' +
      ' CONCAT(:TX_BORRADOR, '' - '')),' +
      ' ELT(ESTADO_CORTE, :TX_PENDIENTE, :TX_VENCIDO, :TX_DEVUELTO,' +
      ' :TX_REMESADO)) AS SITUACION_EFEC,' +
      ' CONCAT_WS(''/'', NULLIF(NULLIF(TRIM(SERIE_REMV_EFV), ''-''), ''''),' +
      '   NULLIF(NUMERO_REMV_EFV, '''')) AS REMESA_EFEC,' +
      ' CODIGO_EMPBAN_EFV AS BANCO_REMESA_EFEC,' +
      ' COALESCE(CODIGO_CLI_EFV, '''') AS GRUPO1_COD,' +
      ' CONCAT_WS('' - '', NULLIF(CODIGO_CLI_EFV, ''''),' +
      '    NULLIF(RAZON_SOCIAL_CLI_EFV, '''')) AS GRUPO1_ETIQ,' +
      ' '''' AS GRUPO2_COD, '''' AS GRUPO2_ETIQ,' +
      ' '''' AS GRUPO3_COD, '''' AS GRUPO3_ETIQ' +
      ' FROM CARTERA WHERE SALDO_CORTE <> 0' +
      ' AND (:SITUACION = 0 OR ESTADO_CORTE = :SITUACION)' +
      ' AND (:REMESA = 0 OR IF(COALESCE(NUMERO_REMV_EFV, '''') = '''',' +
      ' 2, 1) = :REMESA)' +
      ' AND (:DESDE IS NULL OR FECHA_VENCIMIENTO_EFV >= :DESDE)' +
      ' AND (:HASTA IS NULL OR FECHA_VENCIMIENTO_EFV <= :HASTA)' +
      ' ORDER BY GRUPO1_COD, FECHA_VENCIMIENTO_EFV, SERIE_FAC_EFV,' +
      ' NUMERO_FAC_EFV, NUMERO_EFV';
    PonerValoresTraducidos(oConsulta, 'TT', 'DESCRIPCION_TEFE_VIEW_EFV',
      TIPOS_EFECTO);
    oConsulta.ParamByName('TX_BORRADOR').AsString := SBorradorInformeCobros;
    oConsulta.ParamByName('TX_PENDIENTE').AsString :=
      SSituacionPendienteInformeCobros;
    oConsulta.ParamByName('TX_VENCIDO').AsString :=
      SSituacionVencidoInformeCobros;
    oConsulta.ParamByName('TX_DEVUELTO').AsString :=
      SSituacionDevueltoInformeCobros;
    oConsulta.ParamByName('TX_REMESADO').AsString :=
      SSituacionRemesadoInformeCobros;
    oConsulta.ParamByName('EMPRESA').AsString := AEmpresa;
    oConsulta.ParamByName('CLIENTE').AsString := Trim(ACliente);
    oConsulta.ParamByName('CORTE').AsDateTime := DateOf(AFecha);
    oConsulta.ParamByName('LIMITE').AsDateTime := IncDay(DateOf(AFecha));
    oConsulta.ParamByName('SITUACION').AsInteger := ASituacion;
    oConsulta.ParamByName('REMESA').AsInteger := ARemesa;
    oConsulta.ParamByName('DESDE').DataType := ftDate;
    oConsulta.ParamByName('HASTA').DataType := ftDate;
    if ADesde > 0 then
      oConsulta.ParamByName('DESDE').AsDate := ADesde
    else
      oConsulta.ParamByName('DESDE').Clear;
    if AHasta > 0 then
      oConsulta.ParamByName('HASTA').AsDate := AHasta
    else
      oConsulta.ParamByName('HASTA').Clear;
    oConsulta.Open;
    Result := TResultadoInformeEfectosPagoUniDAC.Create(oConsulta);
  except
    oConsulta.Free;
    raise;
  end;
end;

function CrearRepositorioInformeEfectosPagoUniDAC(
  AConexion: TUniConnection): IRepositorioInformeEfectosPago;
begin
  Result := TRepositorioInformeEfectosPagoUniDAC.Create(AConexion);
end;

end.
