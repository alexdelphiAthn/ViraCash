unit UniDataAlmacenesEmpresaRepositorio;

interface

uses
  Data.DB, Uni,
  inLibAlmacenesEmpresaPersistenciaIntf;

type
  TRepositorioAlmacenesEmpresaUniDAC = class(
    TInterfacedObject, IRepositorioAlmacenesEmpresa)
  private
    FConexion: TUniConnection;
  public
    constructor Create(AConexion: TUniConnection);
    function AlmacenPerteneceEmpresa(const AEmpresa,
      AAlmacen: string): Boolean;
    function PrimerAlmacenEmpresa(const AEmpresa: string): string;
    function ObtenerAlmacenDepositoEmpresa(
      const AEmpresa: string; const AAlmacenOrigen: string = ''): string;
  end;

  TCustodiaDeposito = record
    Almacen: string;
    Lote: string;
    Caducidad: TDateTime;
    TieneMovimiento: Boolean;
  end;

function AlmacenPerteneceEmpresa(AConexion: TUniConnection;
  const AEmpresa, AAlmacen: string): Boolean;
function EmpresaDocumento(ACabecera: TDataSet): string;
procedure ValidarAlmacenEmpresa(AConexion: TUniConnection;
  const AEmpresa, AAlmacen: string);
procedure ValidarAlmacenesDocumento(AConexion: TUniConnection;
  ACabecera: TDataSet; ADetalle: TDataSet = nil);
function PrimerAlmacenEmpresa(AConexion: TUniConnection;
  const AEmpresa: string): string;
function ResolverAlmacenEmpresa(AConexion: TUniConnection;
  const AEmpresa, AAlmacen: string): string;
procedure AjustarEmpresaAlmacenDataSet(AConexion: TUniConnection;
  ADataSet: TDataSet; const ACampoEmpresa, ACampoAlmacen: string);
procedure AjustarEmpresasAlmacenesDocumento(AConexion: TUniConnection;
  ADataSet: TDataSet);
function ObtenerAlmacenDepositoEmpresa(AConexion: TUniConnection;
  const AEmpresa: string; const AAlmacenOrigen: string = ''): string;
function ObtenerAlmacenCustodiaDeposito(AConexion: TUniConnection;
  const AEmpresa, AIdDeposito: string): string;
function LeerCustodiaDeposito(AConexion: TUniConnection;
  const AEmpresa, AIdDeposito: string): TCustodiaDeposito;
function SqlMovimientoCustodiaDeposito(ABloquear: Boolean): string;

const
  // La fecha se comparte en una entrega. Cada prenda origina una DE
  // en orden de lectura, incluso sin señal. El primer movimiento evita
  // que cobros o cancelaciones la desplacen. El ID solo desempata los
  // depósitos antiguos sin movimientos. El alias de la consulta es d.
  SQL_SECUENCIA_DEPOSITOS =
    '(SELECT MIN(alta.ID_OPCAJA) FROM fza_caja_operaciones alta ' +
    ' WHERE alta.ID_DEPOSITO_OPCAJA = d.ID_DEPOSITO_DEP ' +
    ' AND alta.TIPO_OPERACION_OPCAJA = ''DE''), d.ID_DEPOSITO_DEP ';
  SQL_ORDEN_DEPOSITOS =
    ' ORDER BY d.FECHA_CREACION_DEP, ' + SQL_SECUENCIA_DEPOSITOS;
  // El cliente Varios puede tener varios apartados, incluso a nombre
  // del mismo contacto. Sin operación de alta solo coincide el propio ID.
  SQL_MISMO_APARTADO =
    ' d.CODIGO_EMP_DEP = origen.CODIGO_EMP_DEP ' +
    ' AND (d.ID_DEPOSITO_DEP = origen.ID_DEPOSITO_DEP OR ' +
    ' (origen.NUMERO_OPERACION_DEP <> '''' ' +
    ' AND d.CODIGO_ALM_DEP = origen.CODIGO_ALM_DEP ' +
    ' AND d.CODIGO_CAJA_DEP = origen.CODIGO_CAJA_DEP ' +
    ' AND d.CODIGO_CLI_DEP = origen.CODIGO_CLI_DEP ' +
    ' AND d.NUMERO_OPERACION_DEP = origen.NUMERO_OPERACION_DEP)) ';
  SERIE_ALTA_DEPOSITO = 'ALTADEP';
  SERIE_RETORNO_DEPOSITO = 'RETORNODEP';
  SERIE_CAMBIO_DEPOSITO = 'CAMBIODEP';
  SQL_ALMACEN_COMPATIBLE =
    '(CODIGO_EMP_ALM = :EMPRESA OR ESCOMPARTIDO_ALM = ''S'')';

implementation

uses
  System.SysUtils, System.Variants,
  inLibData, inLibMsgCaja, inLibMsgComun, inLibErroresBBDD;

type
  TAlmacenDetalleDocumento = record
    Sufijo, Tabla, CampoAlmacen, ClavesCabecera, ClavesDetalle: string;
  end;

const
  SUFIJOS_DOCUMENTO: array[0..10] of string = (
    'PRE', 'PED', 'ALB', 'FAC', 'PEDC', 'ALBC', 'FACC', 'DEVC', 'SES', 'DTR',
    'INV');
  ALMACENES_DETALLE: array[0..19] of TAlmacenDetalleDocumento = (
    (Sufijo: 'PRE'; Tabla: 'fza_presupuestos_lineas';
     CampoAlmacen: 'CODIGO_ALMACEN_PRELIN';
     ClavesCabecera: 'SERIE_PRE;NUMERO_PRE';
     ClavesDetalle: 'SERIE_PRE_PRELIN;NUMERO_PRE_PRELIN'),
    (Sufijo: 'PRE'; Tabla: 'fza_presupuestos_celdas';
     CampoAlmacen: 'CODIGO_ALM_PRECEL';
     ClavesCabecera: 'SERIE_PRE;NUMERO_PRE';
     ClavesDetalle: 'SERIE_PRE_PRECEL;NUMERO_PRE_PRECEL'),
    (Sufijo: 'PED'; Tabla: 'fza_pedidos_lineas';
     CampoAlmacen: 'CODIGO_ALMACEN_PEDLIN';
     ClavesCabecera: 'SERIE_PED;NUMERO_PED';
     ClavesDetalle: 'SERIE_PED_PEDLIN;NUMERO_PED_PEDLIN'),
    (Sufijo: 'PED'; Tabla: 'fza_pedidos_celdas';
     CampoAlmacen: 'CODIGO_ALM_PEDCEL';
     ClavesCabecera: 'SERIE_PED;NUMERO_PED';
     ClavesDetalle: 'SERIE_PED_PEDCEL;NUMERO_PED_PEDCEL'),
    (Sufijo: 'ALB'; Tabla: 'fza_albaranes_lineas';
     CampoAlmacen: 'CODIGO_ALMACEN_ALBLIN';
     ClavesCabecera: 'SERIE_ALB;NUMERO_ALB';
     ClavesDetalle: 'SERIE_ALB_ALBLIN;NUMERO_ALB_ALBLIN'),
    (Sufijo: 'ALB'; Tabla: 'fza_albaranes_celdas';
     CampoAlmacen: 'CODIGO_ALM_ALBCEL';
     ClavesCabecera: 'SERIE_ALB;NUMERO_ALB';
     ClavesDetalle: 'SERIE_ALB_ALBCEL;NUMERO_ALB_ALBCEL'),
    (Sufijo: 'FAC'; Tabla: 'fza_facturas_lineas';
     CampoAlmacen: 'CODIGO_ALM_FACLIN';
     ClavesCabecera: 'SERIE_FAC;NUMERO_FAC';
     ClavesDetalle: 'SERIE_FAC_FACLIN;NUMERO_FAC_FACLIN'),
    (Sufijo: 'PEDC'; Tabla: 'fza_pedidos_compra_lineas';
     CampoAlmacen: 'CODIGO_ALMACEN_PEDCLIN';
     ClavesCabecera: 'SERIE_PEDC;NUMERO_PEDC';
     ClavesDetalle: 'SERIE_PEDC_PEDCLIN;NUMERO_PEDC_PEDCLIN'),
    (Sufijo: 'PEDC'; Tabla: 'fza_pedidos_compra_celdas';
     CampoAlmacen: 'CODIGO_ALM_PEDCCEL';
     ClavesCabecera: 'SERIE_PEDC;NUMERO_PEDC';
     ClavesDetalle: 'SERIE_PEDC_PEDCCEL;NUMERO_PEDC_PEDCCEL'),
    (Sufijo: 'ALBC'; Tabla: 'fza_albaranes_compra_lineas';
     CampoAlmacen: 'CODIGO_ALMACEN_ALBCLIN';
     ClavesCabecera: 'SERIE_ALBC;NUMERO_ALBC';
     ClavesDetalle: 'SERIE_ALBC_ALBCLIN;NUMERO_ALBC_ALBCLIN'),
    (Sufijo: 'ALBC'; Tabla: 'fza_albaranes_compra_celdas';
     CampoAlmacen: 'CODIGO_ALM_ALBCCEL';
     ClavesCabecera: 'SERIE_ALBC;NUMERO_ALBC';
     ClavesDetalle: 'SERIE_ALBC_ALBCCEL;NUMERO_ALBC_ALBCCEL'),
    (Sufijo: 'FACC'; Tabla: 'fza_facturas_compra_lineas';
     CampoAlmacen: 'CODIGO_ALMACEN_FACCLIN';
     ClavesCabecera: 'SERIE_FACC;NUMERO_FACC';
     ClavesDetalle: 'SERIE_FACC_FACCLIN;NUMERO_FACC_FACCLIN'),
    (Sufijo: 'FACC'; Tabla: 'fza_facturas_compra_celdas';
     CampoAlmacen: 'CODIGO_ALM_FACCCEL';
     ClavesCabecera: 'SERIE_FACC;NUMERO_FACC';
     ClavesDetalle: 'SERIE_FACC_FACCCEL;NUMERO_FACC_FACCCEL'),
    (Sufijo: 'DEVC'; Tabla: 'fza_devoluciones_compra_lineas';
     CampoAlmacen: 'CODIGO_ALMACEN_DEVCLIN';
     ClavesCabecera: 'SERIE_DEVC;NUMERO_DEVC';
     ClavesDetalle: 'SERIE_DEVC_DEVCLIN;NUMERO_DEVC_DEVCLIN'),
    (Sufijo: 'DEVC'; Tabla: 'fza_devoluciones_compra_celdas';
     CampoAlmacen: 'CODIGO_ALM_DEVCCEL';
     ClavesCabecera: 'SERIE_DEVC;NUMERO_DEVC';
     ClavesDetalle: 'SERIE_DEVC_DEVCCEL;NUMERO_DEVC_DEVCCEL'),
    (Sufijo: 'SES'; Tabla: 'fza_compras_sesiones_celdas';
     CampoAlmacen: 'CODIGO_ALM_SESCEL';
     ClavesCabecera: 'SERIE_SES;NUMERO_SES';
     ClavesDetalle: 'SERIE_SES_SESCEL;NUMERO_SES_SESCEL'),
    (Sufijo: 'DTR'; Tabla: 'fza_documentos_trabajo_lineas';
     CampoAlmacen: 'CODIGO_ALM_DTL';
     ClavesCabecera: 'ID_DTR';
     ClavesDetalle: 'ID_DTR_DTL'),
    (Sufijo: 'DTR'; Tabla: 'fza_documentos_trabajo_celdas';
     CampoAlmacen: 'CODIGO_ALM_DTRCEL';
     ClavesCabecera: 'ID_DTR';
     ClavesDetalle: 'ID_DTR_DTRCEL'),
    (Sufijo: 'INV'; Tabla: 'fza_inventarios_lineas';
     CampoAlmacen: 'CODIGO_ALM_INVLIN';
     ClavesCabecera: 'CODIGO_EMP_INV;CODIGO_ALM_INV;SERIE_INV;NUMERO_INV';
     ClavesDetalle: 'CODIGO_EMP_INVLIN;CODIGO_ALM_INVLIN;' +
       'SERIE_INV_INVLIN;NUMERO_INV_INVLIN'),
    (Sufijo: 'INV'; Tabla: 'fza_inventarios_celdas';
     CampoAlmacen: 'CODIGO_ALM_INVCEL';
     ClavesCabecera: 'CODIGO_EMP_INV;CODIGO_ALM_INV;SERIE_INV;NUMERO_INV';
     ClavesDetalle: 'CODIGO_EMP_INVCEL;CODIGO_ALM_INV_INVCEL;' +
       'SERIE_INV_INVCEL;NUMERO_INV_INVCEL'));

function SufijoDocumento(ACabecera: TDataSet): string;
var
  Sufijo: string;
begin
  Result := '';
  if Assigned(ACabecera) and ACabecera.Active and not ACabecera.IsEmpty then
    for Sufijo in SUFIJOS_DOCUMENTO do
      if Assigned(ACabecera.FindField('CODIGO_EMP_' + Sufijo)) then
      begin
        Result := Sufijo;
        Break;
      end;
end;

function EmpresaDocumento(ACabecera: TDataSet): string;
var
  Sufijo: string;
begin
  Result := '';
  Sufijo := SufijoDocumento(ACabecera);
  if Sufijo <> '' then
    Result := Trim(ACabecera.FieldByName('CODIGO_EMP_' + Sufijo).AsString);
end;

procedure ValidarAlmacenEmpresa(AConexion: TUniConnection;
  const AEmpresa, AAlmacen: string);
begin
  if (Trim(AAlmacen) <> '') and
     not AlmacenPerteneceEmpresa(AConexion, AEmpresa, AAlmacen) then
    raise EValidacionBBDD.Create(Format(SErrorAlmacenAjenoDocumento,
      [AAlmacen, AEmpresa]));
end;

procedure ValidarAlmacenesPersistidos(AConexion: TUniConnection;
  ACabecera: TDataSet; const AEmpresa: string;
  const ADefinicion: TAlmacenDetalleDocumento);
var
  ClavesCabecera, ClavesDetalle: TArray<string>;
  Campos, Mensaje: string;
  Consulta: TUniQuery;
  i: Integer;
begin
  ClavesCabecera := ADefinicion.ClavesCabecera.Split([';']);
  ClavesDetalle := ADefinicion.ClavesDetalle.Split([';']);
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    Campos := 'D.' + ADefinicion.CampoAlmacen;
    if ADefinicion.CampoAlmacen = 'CODIGO_ALM_DTL' then
      Campos := Campos + ', D.LINEA_DTL, D.CODIGO_UNIDAD_DTL';
    Consulta.SQL.Add('SELECT ' + Campos + ' FROM ' +
      ADefinicion.Tabla + ' D WHERE');
    for i := 0 to High(ClavesDetalle) do
      Consulta.SQL.Add(ClavesDetalle[i] + ' = :clave' + IntToStr(i) +
        ' AND');
    Consulta.SQL.Add('TRIM(D.' + ADefinicion.CampoAlmacen + ') <> ' +
      QuotedStr(''));
    Consulta.SQL.Add('AND NOT EXISTS (SELECT 1 FROM fza_almacenes');
    Consulta.SQL.Add('WHERE CODIGO_ALM_ALM = D.' + ADefinicion.CampoAlmacen +
      ' AND ' + SQL_ALMACEN_COMPATIBLE + ') LIMIT 1');
    for i := 0 to High(ClavesCabecera) do
      Consulta.ParamByName('clave' + IntToStr(i)).Value :=
        ACabecera.FieldByName(ClavesCabecera[i]).Value;
    Consulta.ParamByName('EMPRESA').AsString := AEmpresa;
    Consulta.Open;
    if not Consulta.IsEmpty then
    begin
      Mensaje := Format(SErrorAlmacenAjenoDocumento,
        [Consulta.Fields[0].AsString, AEmpresa]);
      if ADefinicion.CampoAlmacen = 'CODIGO_ALM_DTL' then
        Mensaje := Format(SErrorLineaAlmacenAjeno,
          [Consulta.FieldByName('LINEA_DTL').AsString,
           Consulta.FieldByName('CODIGO_UNIDAD_DTL').AsString, Mensaje]);
      raise EValidacionBBDD.Create(Mensaje);
    end;
  finally
    Consulta.Free;
  end;
end;

procedure ValidarAlmacenesDocumento(AConexion: TUniConnection;
  ACabecera, ADetalle: TDataSet);
var
  Sufijo, Empresa: string;
  Definicion: TAlmacenDetalleDocumento;
  Campo: TField;
begin
  Sufijo := SufijoDocumento(ACabecera);
  if Sufijo <> '' then
  begin
    Empresa := ACabecera.FieldByName('CODIGO_EMP_' + Sufijo).AsString;
    if not Assigned(ADetalle) then
    begin
      Campo := ACabecera.FindField('CODIGO_ALM_' + Sufijo);
      if Assigned(Campo) then
        ValidarAlmacenEmpresa(AConexion, Empresa, Campo.AsString);
    end;
    for Definicion in ALMACENES_DETALLE do
      if Definicion.Sufijo = Sufijo then
      begin
        if Assigned(ADetalle) then
        begin
          Campo := ADetalle.FindField(Definicion.CampoAlmacen);
          if Assigned(Campo) then
          begin
            // FZ-ISSUE-2996. Una línea con origen explícito no puede
            // perderlo al cambiar de fila, aunque se admita heredarlo
            // de la cabecera en el alta.
            if (ADetalle.State = dsEdit) and
               (Trim(Campo.AsString) = '') and
               (Trim(VarToStr(Campo.OldValue)) <> '') then
              raise EValidacionBBDD.Create(SErrorAlmacenLineaVacio);
            ValidarAlmacenEmpresa(AConexion, Empresa, Campo.AsString);
          end;
        end
        else if ACabecera.State <> dsInsert then
          ValidarAlmacenesPersistidos(AConexion, ACabecera, Empresa,
            Definicion);
      end;
  end;
end;

function SqlMovimientoCustodiaDeposito(ABloquear: Boolean): string;
var
  Bloqueo: string;
begin
  Bloqueo := '';
  if ABloquear then
    Bloqueo := ' FOR UPDATE';
  // D es la ficha del depósito. La entrada del último cambio manda
  // sobre la del traspaso que dio de alta el depósito.
  Result :=
    'COALESCE((' +
    ' SELECT M.NUMERO_MOV FROM fza_movimientos_almacen M ' +
    ' WHERE M.CODIGO_EMP_MOV = D.CODIGO_EMP_DEP ' +
    '   AND M.TIPO_DOC_MOV = ''TR'' AND M.TIPO_MOV = ''E'' ' +
    '   AND M.SERIE_DOC_MOV = ''' + SERIE_CAMBIO_DEPOSITO + ''' ' +
    '   AND M.NUMERO_DOC_MOV = D.ID_DEPOSITO_DEP ' +
    '   AND M.ESACTIVO_MOV = ''S'' ' +
    ' ORDER BY M.NUMERO_MOV DESC LIMIT 1' + Bloqueo + '), (' +
    ' SELECT M.NUMERO_MOV FROM fza_movimientos_almacen M ' +
    ' WHERE M.CODIGO_EMP_MOV = D.CODIGO_EMP_DEP ' +
    '   AND M.TIPO_DOC_MOV = ''TR'' AND M.TIPO_MOV = ''E'' ' +
    '   AND M.SERIE_DOC_MOV = ''' + SERIE_ALTA_DEPOSITO + ''' ' +
    '   AND M.NUMERO_DOC_MOV = D.ID_DEPOSITO_DEP ' +
    '   AND M.ESACTIVO_MOV = ''S'' ' +
    ' ORDER BY M.NUMERO_MOV LIMIT 1' + Bloqueo + '), (' +
    ' SELECT M.NUMERO_MOV FROM fza_movimientos_almacen M ' +
    ' JOIN fza_almacenes A ON A.CODIGO_ALM_ALM = M.CODIGO_ALM_MOV ' +
    '    AND A.CODIGO_EMP_ALM = M.CODIGO_EMP_MOV ' +
    ' WHERE M.CODIGO_EMP_MOV = D.CODIGO_EMP_DEP ' +
    '   AND M.CODIGO_ALM_DOC_MOV = D.CODIGO_ALM_DEP ' +
    '   AND M.CODIGO_ALM_CONTRA_MOV = D.CODIGO_ALM_DEP ' +
    '   AND M.CODIGO_CAJA_DOC_MOV = D.CODIGO_CAJA_DEP ' +
    '   AND M.NUMERO_OPERACION_DOC_MOV = D.NUMERO_OPERACION_DEP ' +
    '   AND M.CODIGO_UNIDAD_MOV = D.CODIGO_UNIDAD_DEP ' +
    '   AND M.TIPO_DOC_MOV = ''TR'' AND M.TIPO_MOV = ''E'' ' +
    '   AND M.SERIE_DOC_MOV = '''' AND M.NUMERO_DOC_MOV = '''' ' +
    '   AND M.ESACTIVO_MOV = ''S'' ' +
    '   AND A.TIPO_USO_ALM IN (''DEPÓSITO'', ''DEPOSITO'') ' +
    ' ORDER BY M.NUMERO_MOV LIMIT 1' + Bloqueo + ')) ';
end;

constructor TRepositorioAlmacenesEmpresaUniDAC.Create(
  AConexion: TUniConnection);
begin
  inherited Create;
  FConexion := AConexion;
end;

function TRepositorioAlmacenesEmpresaUniDAC.AlmacenPerteneceEmpresa(
  const AEmpresa, AAlmacen: string): Boolean;
var
  oConsulta: TUniQuery;
begin
  Result := False;
  if Assigned(FConexion) and FConexion.Connected then
  begin
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := FConexion;
      oConsulta.SQL.Text :=
        'SELECT 1 ' +
        '  FROM fza_almacenes ' +
        ' WHERE ' + SQL_ALMACEN_COMPATIBLE +
        '   AND CODIGO_ALM_ALM = :ALMACEN ' +
        ' LIMIT 1';
      oConsulta.ParamByName('EMPRESA').AsString := Trim(AEmpresa);
      oConsulta.ParamByName('ALMACEN').AsString := Trim(AAlmacen);
      oConsulta.Open;
      Result := not oConsulta.IsEmpty;
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

function TRepositorioAlmacenesEmpresaUniDAC.PrimerAlmacenEmpresa(
  const AEmpresa: string): string;
var
  oConsulta: TUniQuery;
begin
  Result := '';
  if Assigned(FConexion) and FConexion.Connected then
  begin
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := FConexion;
      oConsulta.SQL.Text :=
        'SELECT CODIGO_ALM_ALM ' +
        '  FROM fza_almacenes ' +
        ' WHERE CODIGO_EMP_ALM = :EMPRESA ' +
        '   AND COALESCE(ESACTIVO_ALM, ''S'') = ''S'' ' +
        // FZ-ISSUE-786: se propone antes un almacen normal que uno de
        // depositos, transito o taras.
        ' ORDER BY CASE WHEN COALESCE(TIPO_USO_ALM, '''') IN ' +
        '   ('''', ''ESTANDAR'', ''ESTANDARD'') THEN 0 ELSE 1 END, ' +
        '   COALESCE(ORDEN_ALM, 2147483647), ' +
        '          CODIGO_ALM_ALM ' +
        ' LIMIT 1';
      oConsulta.ParamByName('EMPRESA').AsString := Trim(AEmpresa);
      oConsulta.Open;
      if not oConsulta.IsEmpty then
        Result := oConsulta.FieldByName('CODIGO_ALM_ALM').AsString;
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

function TRepositorioAlmacenesEmpresaUniDAC.ObtenerAlmacenDepositoEmpresa(
  const AEmpresa, AAlmacenOrigen: string): string;
var
  oConsulta: TUniQuery;
begin
  Result := '';
  if Assigned(FConexion) and FConexion.Connected then
  begin
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := FConexion;
      oConsulta.SQL.Text :=
        'SELECT CODIGO_ALM_ALM ' +
        '  FROM fza_almacenes ' +
        ' WHERE CODIGO_EMP_ALM = :EMP ' +
        '   AND ESACTIVO_ALM = ''S'' ' +
        '   AND TIPO_USO_ALM IN (''DEPÓSITO'', ''DEPOSITO'') ' +
        '   AND (COALESCE(TRIM(CODIGO_PADRE_ALM), '''') = '''' ' +
        '     OR CODIGO_PADRE_ALM = :ORIGEN) ' +
        ' ORDER BY CASE WHEN CODIGO_PADRE_ALM = :ORIGEN ' +
        '                    AND :ORIGEN <> '''' THEN 0 ELSE 1 END, ' +
        '          COALESCE(ORDEN_ALM, 2147483647), CODIGO_ALM_ALM ' +
        ' LIMIT 1';
      oConsulta.ParamByName('EMP').AsString := Trim(AEmpresa);
      oConsulta.ParamByName('ORIGEN').AsString := Trim(AAlmacenOrigen);
      oConsulta.Open;
      if not oConsulta.IsEmpty then
        Result := oConsulta.FieldByName('CODIGO_ALM_ALM').AsString;
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

function CrearRepositorio(AConexion: TUniConnection):
  IRepositorioAlmacenesEmpresa;
begin
  Result := TRepositorioAlmacenesEmpresaUniDAC.Create(AConexion);
end;

function AlmacenPerteneceEmpresa(AConexion: TUniConnection;
  const AEmpresa, AAlmacen: string): Boolean;
begin
  Result := inLibData.AlmacenPerteneceEmpresa(
    CrearRepositorio(AConexion), AEmpresa, AAlmacen);
end;

function PrimerAlmacenEmpresa(AConexion: TUniConnection;
  const AEmpresa: string): string;
begin
  Result := inLibData.PrimerAlmacenEmpresa(
    CrearRepositorio(AConexion), AEmpresa);
end;

function ResolverAlmacenEmpresa(AConexion: TUniConnection;
  const AEmpresa, AAlmacen: string): string;
begin
  Result := inLibData.ResolverAlmacenEmpresa(
    CrearRepositorio(AConexion), AEmpresa, AAlmacen);
end;

procedure AjustarEmpresaAlmacenDataSet(AConexion: TUniConnection;
  ADataSet: TDataSet; const ACampoEmpresa, ACampoAlmacen: string);
begin
  inLibData.AjustarEmpresaAlmacenDataSet(
    CrearRepositorio(AConexion), ADataSet,
    ACampoEmpresa, ACampoAlmacen);
end;

procedure AjustarEmpresasAlmacenesDocumento(AConexion: TUniConnection;
  ADataSet: TDataSet);
begin
  inLibData.AjustarEmpresasAlmacenesDocumento(
    CrearRepositorio(AConexion), ADataSet);
end;

function ObtenerAlmacenDepositoEmpresa(AConexion: TUniConnection;
  const AEmpresa, AAlmacenOrigen: string): string;
begin
  Result := inLibData.ObtenerAlmacenDepositoEmpresa(
    CrearRepositorio(AConexion), AEmpresa, AAlmacenOrigen);
end;

function ObtenerAlmacenCustodiaDeposito(AConexion: TUniConnection;
  const AEmpresa, AIdDeposito: string): string;
begin
  Result := LeerCustodiaDeposito(AConexion, AEmpresa, AIdDeposito).Almacen;
end;

function LeerCustodiaDeposito(AConexion: TUniConnection;
  const AEmpresa, AIdDeposito: string): TCustodiaDeposito;
var
  Consulta: TUniQuery;
  Almacenes: IRepositorioAlmacenesEmpresa;
  AlmacenOrigen: string;
begin
  Result := Default(TCustodiaDeposito);
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    // La ficha guarda la tienda de origen. La entrada del traspaso guarda
    // dónde quedó la mercancía aunque luego se configure otro depósito.
    Consulta.SQL.Text :=
      'SELECT D.CODIGO_ALM_DEP, M.CODIGO_ALM_MOV AS ALMACEN_CUSTODIA, ' +
      'M.LOTE_MOV, M.FECHA_CADUCIDAD_MOV ' +
      'FROM fza_depositos_cliente D ' +
      'LEFT JOIN fza_movimientos_almacen M ON M.NUMERO_MOV = ' +
      SqlMovimientoCustodiaDeposito(AConexion.InTransaction) +
      'WHERE D.CODIGO_EMP_DEP = :EMP AND D.ID_DEPOSITO_DEP = :ID';
    if AConexion.InTransaction then
      Consulta.SQL.Add('FOR UPDATE');
    Consulta.ParamByName('EMP').AsString := AEmpresa;
    Consulta.ParamByName('ID').AsString := AIdDeposito;
    Consulta.Open;
    if Consulta.IsEmpty then
      raise Exception.Create(SErrorOperacionCajaNoEncontrada);
    Result.Almacen := Consulta.FieldByName('ALMACEN_CUSTODIA').AsString;
    Result.TieneMovimiento := Result.Almacen <> '';
    Result.Lote := Consulta.FieldByName('LOTE_MOV').AsString;
    Result.Caducidad := Consulta.FieldByName('FECHA_CADUCIDAD_MOV').AsDateTime;
    AlmacenOrigen := Consulta.FieldByName('CODIGO_ALM_DEP').AsString;
  finally
    Consulta.Free;
  end;
  if not Result.TieneMovimiento then
  begin
    // En depósitos antiguos sin entrada identificable, priorizar el
    // almacén general usado antes de la selección por tienda.
    Almacenes := CrearRepositorio(AConexion);
    Result.Almacen := Almacenes.ObtenerAlmacenDepositoEmpresa(AEmpresa);
    if Result.Almacen = '' then
      Result.Almacen := inLibData.ObtenerAlmacenDepositoEmpresa(
        Almacenes, AEmpresa, AlmacenOrigen);
  end;
end;

end.
