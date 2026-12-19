unit UniDataTrufaClasificacion;

interface

uses
  Data.DB, Datasnap.DBClient, Uni, inLibTrufaClasificacion;

type
  TConsultasTrufa = (ctRecogidas, ctTrazabilidad, ctMargenes, ctEnvases,
    ctClasificacion, ctAjustes, ctVersiones, ctCaja, ctCategorias, ctLotesDia);
  TEnvaseTrufa = record
    Id, Sku, Lote, Almacen: string;
    Pais, LoteCampo, Especie: string;
    Neto: Double;
  end;

  TDatosTrufa = class
  private
    FConexion: TUniConnection;
    FEmpresa, FUsuario: string;
    FEnGrupo: Boolean;
    procedure Ejecutar(const ASql: string; const AValores: array of Variant);
    function CrearEnvases(const AOrigen: TAportesTrufa; const APosicion,
      AClave: string; ATara: Double; AUnidades: Integer): TArray<string>;
  public
    constructor Create(AConexion: TUniConnection;
      const AEmpresa, AUsuario: string);
    function EsAlmacen(const ACodigo: string): Boolean;
    function PatronAgrupacion: string;
    procedure GuardarPatronAgrupacion(const APatron: string);
    procedure Abrir(Q: TUniQuery; ATipo: TConsultasTrufa;
      const AFiltro: string; AFecha: TDateTime = 0;
      AVerCostes: Boolean = False);
    procedure AbrirTrazabilidad(ADestino: TClientDataSet;
      const AFiltro: string; AVerCostes: Boolean);
    procedure AbrirClasificacionLote(Q: TUniQuery; AIdGrupo: Int64);
    procedure AbrirVentasParaDevolucion(Q: TUniQuery;
      const ACliente, ASku: string);
    function EsSkuTrufa(const ASku: string): Boolean;
    function HayLotesParaVenta(const ASku, AAlmacen: string): Boolean;
    procedure Guardar(const ALote, AClave: string;
      const AModelo: TClasificacionTrufa; AConfirmar: Boolean);
    procedure Anular(const AClave: string);
    procedure Envasar(const ALote, ACaja, ASku, APosicion, AClave: string;
      ANeto, ATara: Double; AUnidades: Integer);
    procedure Baja(const AId: string);
    procedure Retener(const ALote, AMotivo: string; ABloquear: Boolean);
    function OrigenesAgrupacion(AIdGrupo: Int64): TAportesTrufa;
    procedure AbrirSaldoAgrupacion(Q: TUniQuery; AIdGrupo: Int64);
    function SaldosEnvasado(AIdGrupo: Int64): TAportesTrufa;
    function OrigenesEnvasado(const AOrigenes: TAportesTrufa): TAportesTrufa;
    function AportesEnvaseAgrupado(AIdGrupo: Int64; const ASku: string;
      ANeto: Int64; AUnidades: Integer): TAportesTrufa;
    procedure Registrar(const ALote, AAccion, ATexto: string);
    procedure Clasificar(const AModelo: TClasificacionTrufa;
      const AOrigen: TAportesTrufa; const AGrupo: string; AConfirmar: Boolean);
    function Mezclar(const AOrigen: TAportesTrufa;
      const APosicion, AClave: string; ATara: Double;
      AUnidades: Integer): TArray<string>;
    function EnvasarPlan(AIdGrupo: Int64; const ASku, APosicion: string;
      ATara: Double; ASaldoPrevisto: Int64;
      const APlan: TPlanEnvasesTrufa): TArray<string>;
    function Envases(const AId: string;
      AParaVenta: Boolean = True): TArray<TEnvaseTrufa>;
    procedure VerificarEntrega(const AId, ASerie, ANumero: string);
  end;

function EmpresaTrufa(AConexion: TUniConnection; const AEmpresa: string):
  Boolean;
function EmpresaTrufaEnDocumento(AConexion: TUniConnection;
  ACabecera: TDataSet; const ACampoEmpresa: string): Boolean;
function ProponerLoteCampoRecogida(AConexion: TUniConnection;
  const AAgricultor, ASerie, ANumero: string; AFecha: TDateTime): string;
function ResumenAgrupacionRecogida(AConexion: TUniConnection;
  const AEmpresa, ASerie, ANumero: string; AVerCostes: Boolean): string;
function ValidarDatosRecogida(ACab, ALin: TDataSet): string;
procedure PrepararRecogida(AConexion: TUniConnection; ACab, ALin: TDataSet;
  ARecogidasActivas: Boolean);

implementation

uses
  System.SysUtils, System.Variants, System.Math, System.StrUtils,
  System.Generics.Collections, inLibErroresBBDD, inLibTrazabilidad,
  inLibMsgCompras, UniDataReposicionAutomatica;

const
  Marca: array[Boolean] of string = ('N', 'S');

function LeerPatronAgrupacion(AConexion: TUniConnection;
  const AEmpresa: string): string;
var
  Q: TUniQuery;
begin
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := AConexion;
    Q.SQL.Text := 'SELECT PATRON FROM fza_trufa_ajustes WHERE EMPRESA=:e';
    Q.ParamByName('e').AsString := AEmpresa;
    Q.Open;
    if Q.IsEmpty then
      Result := PATRON_AGRUPACION_DEFECTO
    else
      Result := Q.Fields[0].AsString;
  finally
    Q.Free;
  end;
end;

function TDatosTrufa.PatronAgrupacion: string;
begin
  Result := LeerPatronAgrupacion(FConexion, FEmpresa);
end;

procedure TDatosTrufa.GuardarPatronAgrupacion(const APatron: string);
var
  Patron, Ejemplo: string;
begin
  Patron := UpperCase(Trim(APatron));
  Ejemplo := StringReplace(Patron, '{PAIS}', 'ESP', [rfReplaceAll]);
  Ejemplo := StringReplace(Ejemplo, '{AAAAMMDD}', '20261214', [rfReplaceAll]);
  Ejemplo := StringReplace(Ejemplo, '{ESPECIE}', DupeString('A', 20),
    [rfReplaceAll]);
  if not Patron.Contains('{PAIS}') or not Patron.Contains('{AAAAMMDD}') or
     Ejemplo.Contains('{') or Ejemplo.Contains('}') or
     (Length(Ejemplo) > 39) or (Length(Patron) > 100) then
    raise EValidacionRecogida.Create(SErrorTrufaPatronSinSufijo);
  Ejecutar('INSERT INTO fza_trufa_ajustes(EMPRESA,PATRON,USUARIO_MODIF) ' +
    'VALUES (:e,:p,:u) ON DUPLICATE KEY UPDATE PATRON=VALUES(PATRON),' +
    'USUARIO_MODIF=VALUES(USUARIO_MODIF)', [FEmpresa, Patron, FUsuario]);
end;

function EmpresaTrufa(AConexion: TUniConnection; const AEmpresa: string):
  Boolean;
var
  Q: TUniQuery;
begin
  Result := False;
  if (AEmpresa <> '') and Assigned(AConexion) and AConexion.Connected then
  begin
    Q := TUniQuery.Create(nil);
    try
      Q.Connection := AConexion;
      Q.SQL.Text := 'SELECT ESLOTES_REPOSICION_EMP, ESOPERATIVA_TRUFA_EMP ' +
        'FROM fza_empresas WHERE CODIGO_EMP_EMP=:emp';
      Q.ParamByName('emp').AsString := AEmpresa;
      Q.Open;
      Result := not Q.IsEmpty and TrufaActiva(Q.Fields[0].AsString = 'S',
        Q.Fields[1].AsString = 'S', True);
    finally
      Q.Free;
    end;
  end;
end;

function EmpresaTrufaEnDocumento(AConexion: TUniConnection;
  ACabecera: TDataSet; const ACampoEmpresa: string): Boolean;
var
  Empresa: TField;
begin
  Result := False;
  if Assigned(ACabecera) and ACabecera.Active and not ACabecera.IsEmpty then
  begin
    Empresa := ACabecera.FindField(ACampoEmpresa);
    if Assigned(Empresa) then
      Result := EmpresaTrufa(AConexion, Empresa.AsString);
  end;
end;

function ProponerLoteCampoRecogida(AConexion: TUniConnection;
  const AAgricultor, ASerie, ANumero: string; AFecha: TDateTime): string;
var
  Consulta: TUniQuery;
  Prefijo, Lote: string;
  Recogidas, Secuencia, NumeroLote: Integer;
begin
  Prefijo := AplicarPatronLoteRecepcion(PATRON_LOTE_RECEPCION_DEFECTO,
    AAgricultor, '', AFecha);
  Result := '';
  if Prefijo <> '' then
  begin
    Prefijo := Prefijo + '-';
    Recogidas := 0;
    Secuencia := 0;
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := AConexion;
      Consulta.SQL.Text := 'SELECT LOTE_CAMPO_ALBC FROM fza_albaranes_compra ' +
        'WHERE MODALIDAD_ALBC = ''REAGP'' AND CODIGO_CLI_ALBC = :AGRICULTOR ' +
        'AND FECHA_RECOGIDA_ALBC = :FECHA AND TRIM(LOTE_CAMPO_ALBC) <> '''' ' +
        'AND NOT (SERIE_ALBC = :SERIE AND NUMERO_ALBC = :NUMERO)';
      Consulta.ParamByName('AGRICULTOR').AsString := AAgricultor;
      Consulta.ParamByName('FECHA').AsDate := AFecha;
      Consulta.ParamByName('SERIE').AsString := ASerie;
      Consulta.ParamByName('NUMERO').AsString := ANumero;
      Consulta.Open;
      while not Consulta.Eof do
      begin
        Inc(Recogidas);
        Lote := Consulta.Fields[0].AsString;
        if StartsText(Prefijo, Lote) and
           TryStrToInt(Copy(Lote, Length(Prefijo) + 1, MaxInt), NumeroLote) and
           (NumeroLote < MaxInt) then
          Secuencia := Max(Secuencia, NumeroLote);
        Consulta.Next;
      end;
      Secuencia := Max(Secuencia, Recogidas);
    finally
      Consulta.Free;
    end;
    repeat
      Inc(Secuencia);
      Result := Prefijo + Format('%.2d', [Secuencia]);
    until not LoteReposicionOcupado(AConexion, 'AC', ASerie, ANumero, Result);
  end;
end;

function ResumenAgrupacionRecogida(AConexion: TUniConnection;
  const AEmpresa, ASerie, ANumero: string; AVerCostes: Boolean): string;
var
  Q: TUniQuery;
begin
  Result := '';
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := AConexion;
    Q.SQL.Text := 'SELECT R.AGRUPACION, SUM(G.NETO) AS KG';
    if AVerCostes then
      Q.SQL.Add(', SUM(G.NETO*G.COSTE_KG) AS COSTE');
    Q.SQL.Add('FROM vi_trufa_grupos_recogidas R JOIN vi_trufa_grupos_recogidas G ' +
      'ON G.ID_GRUPO=R.ID_GRUPO WHERE R.EMPRESA=:emp AND R.SERIE=:serie ' +
      'AND R.NUMERO=:numero GROUP BY R.ID_GRUPO,R.AGRUPACION');
    Q.ParamByName('emp').AsString := AEmpresa;
    Q.ParamByName('serie').AsString := ASerie;
    Q.ParamByName('numero').AsString := ANumero;
    Q.Open;
    while not Q.Eof do
    begin
      if Result <> '' then
        Result := Result + sLineBreak;
      Result := Result + Format('Agrupación %s · %.3f kg recibidos',
        [Q.Fields[0].AsString, Q.Fields[1].AsFloat]);
      if AVerCostes then
        Result := Result + Format(' · coste %s',
          [CurrToStrF(Q.FieldByName('COSTE').AsCurrency, ffCurrency, 2)]);
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function ValidarDatosRecogida(ACab, ALin: TDataSet): string;
var
  Bruto, Tara: TField;
begin
  Result := ACab.FieldByName('LOTE_CAMPO_ALBC').AsString;
  if (Trim(Result) = '') or (Trim(Result) <> Result) or (Length(Result) > 50)
    or ACab.FieldByName('FECHA_RECOGIDA_ALBC').IsNull or
    (Trim(ACab.FieldByName('PAIS_ORIGEN_ALBC').AsString) = '') then
    raise EValidacionRecogida.Create(SErrorTrufaDatosLoteCampo);

  Bruto := ALin.FieldByName('PESO_BRUTO_ALBCLIN');
  Tara := ALin.FieldByName('TARA_ALBCLIN');
  if Bruto.IsNull or Tara.IsNull then
    raise EValidacionRecogida.Create(SErrorTrufaIndicarBrutoTara);
  if (Tara.AsFloat < 0) or (Bruto.AsFloat <= Tara.AsFloat) then
    raise EValidacionRecogida.Create(SErrorPesosAlbaranInvalidos);
end;

procedure PrepararRecogida(AConexion: TUniConnection; ACab, ALin: TDataSet;
  ARecogidasActivas: Boolean);
var
  Q: TUniQuery;
  Lote, Sku, Empresa, Categoria, LineaOriginal: string;
begin
  Sku := ALin.FieldByName('CODIGO_UNIDAD_ALBCLIN').AsString;
  Empresa := ACab.FieldByName('CODIGO_EMP_ALBC').AsString;
  if EmpresaTrufa(AConexion, Empresa) then
  begin
    Q := TUniQuery.Create(nil);
    try
      Q.Connection := AConexion;
      // Se ejecuta con el albarán bloqueado. Si la línea llegara a Post,
      // un rollback retiraría la fila de la base, pero no de la rejilla.
      Q.SQL.Text :=
        'SELECT (SELECT CATEGORIA FROM vi_trufa_skus ' +
        '        WHERE EMPRESA=:emp AND SKU=:sku) AS CATEGORIA, ' +
        '       COUNT(L.LINEA_ALBCLIN) AS OTRAS, COUNT(T.SKU) AS RECOGIDAS ' +
        'FROM fza_albaranes_compra_lineas L LEFT JOIN vi_trufa_skus T ' +
        'ON T.EMPRESA=:emp AND T.SKU=L.CODIGO_UNIDAD_ALBCLIN ' +
        'AND T.CATEGORIA=''RECOGIDA'' ' +
        'WHERE L.SERIE_ALBC_ALBCLIN=:serie AND L.NUMERO_ALBC_ALBCLIN=:numero ' +
        'AND (:alta=1 OR L.LINEA_ALBCLIN<>:original)';
      LineaOriginal := '';
      if ALin.State = dsEdit then
        LineaOriginal := VarToStr(ALin.FieldByName('LINEA_ALBCLIN').OldValue);
      Q.ParamByName('emp').AsString := Empresa;
      Q.ParamByName('sku').AsString := Sku;
      Q.ParamByName('serie').AsString := ACab.FieldByName('SERIE_ALBC').AsString;
      Q.ParamByName('numero').AsString := ACab.FieldByName('NUMERO_ALBC').AsString;
      Q.ParamByName('alta').AsInteger := Ord(ALin.State = dsInsert);
      Q.ParamByName('original').AsString := LineaOriginal;
      Q.Open;
      Categoria := Q.FieldByName('CATEGORIA').AsString;
      if (Q.FieldByName('RECOGIDAS').AsInteger > 0) or
         ((Categoria <> '') and (Q.FieldByName('OTRAS').AsInteger > 0)) then
        raise EValidacionRecogida.Create(
          SErrorTrufaUnaLineaPorAlbaran);
      if Categoria <> '' then
      begin
        if Categoria <> 'RECOGIDA' then
          raise EValidacionRecogida.Create(SErrorTrufaVarianteRecogida);
        if not ARecogidasActivas then
          raise EValidacionRecogida.Create(SErrorRecogidasDesactivadas);
        Lote := ValidarDatosRecogida(ACab, ALin);
        ALin.FieldByName('CANTIDAD_ALBCLIN').AsFloat :=
          Gramos(ALin.FieldByName('CANTIDAD_ALBCLIN').AsFloat) / 1000;
        ALin.FieldByName('LOTE_ALBCLIN').AsString := Lote;
        Q.Close;
        Q.SQL.Text := 'CALL PRC_FZA_TRUFA_ASIGNAR_GRUPO(' +
          ':emp,:art,:alm,:pais,:fecha,:lote,:patron)';
        Q.ParamByName('emp').AsString :=
          ACab.FieldByName('CODIGO_EMP_ALBC').AsString;
        Q.ParamByName('art').AsString :=
          ALin.FieldByName('CODIGO_ART_ALBCLIN').AsString;
        Q.ParamByName('alm').AsString :=
          ACab.FieldByName('CODIGO_ALM_ALBC').AsString;
        Q.ParamByName('pais').AsString :=
          ACab.FieldByName('PAIS_ORIGEN_ALBC').AsString;
        Q.ParamByName('fecha').AsDateTime :=
          ACab.FieldByName('FECHA_RECOGIDA_ALBC').AsDateTime;
        Q.ParamByName('lote').AsString := Lote;
        Q.ParamByName('patron').AsString :=
          LeerPatronAgrupacion(AConexion, Empresa);
        Q.Execute;
        // La rejilla puede grabar la línea antes que la cabecera. La
        // reserva del lote y el movimiento consultan la cabecera en BD.
        // La revisión ya está reservada en la transacción de la línea.
        if ACab.State = dsEdit then
        begin
          Q.Close;
          Q.SQL.Text := 'UPDATE fza_albaranes_compra SET ' +
            'FECHA_RECOGIDA_ALBC=:fecha,PAIS_ORIGEN_ALBC=:pais,' +
            'LOTE_CAMPO_ALBC=:lote ' +
            'WHERE SERIE_ALBC=:serie AND NUMERO_ALBC=:numero';
          Q.ParamByName('fecha').AsDateTime :=
            ACab.FieldByName('FECHA_RECOGIDA_ALBC').AsDateTime;
          Q.ParamByName('pais').AsString :=
            ACab.FieldByName('PAIS_ORIGEN_ALBC').AsString;
          Q.ParamByName('lote').AsString := Lote;
          Q.ParamByName('serie').AsString :=
            ALin.FieldByName('SERIE_ALBC_ALBCLIN').AsString;
          Q.ParamByName('numero').AsString :=
            ALin.FieldByName('NUMERO_ALBC_ALBCLIN').AsString;
          Q.ExecSQL;
        end;
      end;
    finally
      Q.Free;
    end;
  end;
end;

constructor TDatosTrufa.Create(AConexion: TUniConnection;
  const AEmpresa, AUsuario: string);
begin
  inherited Create;
  FConexion := AConexion;
  FEmpresa := AEmpresa;
  FUsuario := AUsuario;
end;

procedure TDatosTrufa.Ejecutar(const ASql: string;
  const AValores: array of Variant);
var
  Q: TUniQuery;
  I: Integer;
begin
  if FConexion.InTransaction and not FEnGrupo then
    raise EValidacionRecogida.Create(SErrorTrufaTerminarEdicionAntes);
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := FConexion;
    Q.SQL.Text := ASql;
    for I := 0 to High(AValores) do
      Q.Params[I].Value := AValores[I];
    Q.ExecSQL;
  finally
    Q.Free;
  end;
end;

function TDatosTrufa.EsAlmacen(const ACodigo: string): Boolean;
var
  Q: TUniQuery;
begin
  Result := False;
  if (ACodigo <> '') and (Length(ACodigo) <= 10) then
  begin
    Q := TUniQuery.Create(nil);
    try
      Q.Connection := FConexion;
      Q.SQL.Text := 'SELECT 1 FROM fza_almacenes WHERE CODIGO_ALM_ALM=:alm ' +
        'AND (CODIGO_EMP_ALM=:emp OR ESCOMPARTIDO_ALM=''S'')';
      Q.ParamByName('alm').AsString := ACodigo;
      Q.ParamByName('emp').AsString := FEmpresa;
      Q.Open;
      Result := not Q.IsEmpty;
    finally
      Q.Free;
    end;
  end;
end;

procedure TDatosTrufa.Abrir(Q: TUniQuery; ATipo: TConsultasTrufa;
  const AFiltro: string; AFecha: TDateTime; AVerCostes: Boolean);
begin
  Q.Close;
  Q.Connection := FConexion;
  case ATipo of
    ctRecogidas:
      Q.SQL.Text := 'CALL PRC_FZA_TRUFA_RECOGIDAS(:emp,:dia,:f)';
    ctLotesDia:
      Q.SQL.Text := 'SELECT R.AGRUPACION LOTE,R.RECOGIDA,R.PAIS,R.ESPECIE,' +
        'R.ALMACEN,COUNT(*) RECOGIDAS,SUM(R.NETO) NETO,' +
        'CASE WHEN MAX(R.BLOQUEADO=''S'')=1 THEN ''INMOVILIZADA'' ' +
        'WHEN SUM(EXISTS(SELECT 1 FROM fza_clasificaciones_lote D ' +
        'WHERE D.CODIGO_EMP_CLA=R.EMPRESA AND D.LOTE_CLA=R.LOTE ' +
        'AND D.ESTADO_CLA=''CONFIRMADA''))=COUNT(*) THEN ''CLASIFICADA'' ' +
        'ELSE ''PENDIENTE'' END ESTADO,' +
        'R.ID_GRUPO,MIN(R.LOTE) LOTE_CAMPO ' +
        'FROM vi_trufa_grupos_recogidas R ' +
        'WHERE R.EMPRESA=:emp AND R.RECOGIDA=:dia AND R.ID_GRUPO IS NOT NULL ' +
        'AND (:f='''' OR :f=R.PAIS OR :f=R.AGRUPACION) ' +
        'GROUP BY R.ID_GRUPO,R.AGRUPACION,R.RECOGIDA,R.PAIS,R.ESPECIE,' +
        'R.ALMACEN ORDER BY R.PAIS,R.ESPECIE,R.ALMACEN,R.AGRUPACION';
    ctTrazabilidad:
      begin
        Q.SQL.Text := 'CALL PRC_FZA_TRUFA_TRAZABILIDAD_COSTES(:emp,:f,:costes)';
        Q.ParamByName('costes').AsBoolean := AVerCostes;
      end;
    ctMargenes:
      Q.SQL.Text := 'CALL PRC_FZA_TRUFA_MARGENES(:emp,:f)';
    ctEnvases:
      Q.SQL.Text := 'SELECT COALESCE(E.BULTO_ENV,E.ID_ENV) ENVASE,' +
        'E.ID_ENV ID_ORIGEN,E.LOTE_ENV LOTE,' +
        'IF(E.LOTE_ENV=R.AGRUPACION,NULL,R.LOTE) LOTE_CAMPO,' +
        'R.ESPECIE,R.AGRUPACION,' +
        'R.PAIS,E.SKU_ENV SKU,E.NETO_ENV NETO,' +
        'IF(E.BULTO_ENV LIKE ''MX-%'',''MIXTO'',''SENCILLO'') TIPO_ENVASE,' +
        'IF(E.BULTO_ENV IS NULL,E.NETO_ENV,(SELECT SUM(X.NETO_ENV) ' +
        'FROM fza_envases_lote X WHERE X.BULTO_ENV=E.BULTO_ENV)) NETO_ENVASE,' +
        'E.TARA_ENV TARA,' +
        'E.UBICACION_ENV UBICACION,E.ESTADO_ENV ESTADO,' +
        'E.INSTANTE_ALTA FECHA,E.REIMPRESIONES_ENV REIMPRESIONES ' +
        'FROM fza_envases_lote E JOIN fza_clasificaciones_lote D ' +
        'ON D.ID_CLA=E.ID_CLA_ENV JOIN vi_trufa_grupos_recogidas R ' +
        'ON D.LOTE_CLA=R.LOTE AND D.CODIGO_EMP_CLA=R.EMPRESA ' +
        'WHERE R.EMPRESA=:emp AND :f IN (R.LOTE,R.AGRUPACION) ' +
        'ORDER BY E.INSTANTE_ALTA DESC,E.UNIDAD_ENV';
    ctClasificacion:
      Q.SQL.Text := 'SELECT D.CLAVE_CLA CLAVE,D.GRUPO_CLA GRUPO,' +
        'D.ESTADO_CLA ESTADO,(SELECT COUNT(*) FROM ' +
        'fza_clasificaciones_lote X WHERE X.GRUPO_CLA=D.GRUPO_CLA ' +
        'AND X.CODIGO_EMP_CLA=D.CODIGO_EMP_CLA) ORIGENES,' +
        'D.VERSION_CLA VERSION,D.MOTIVO_CLA MOTIVO,L.PESO_CLIN KG,' +
        'L.TIPO_CLIN CONCEPTO,L.SKU_CLIN CATEGORIA ' +
        'FROM fza_clasificaciones_lote D ' +
        'JOIN fza_clasificaciones_lote_lineas L ON ID_CLA_CLIN=ID_CLA ' +
        'WHERE CODIGO_EMP_CLA=:emp AND LOTE_CLA=:f ' +
        'AND ESTADO_CLA<>''ANULADA'' ORDER BY LINEA_CLIN';
    ctAjustes:
      Q.SQL.Text := 'SELECT EMPRESA,ARTICULO,ESPECIE,SKU,CATEGORIA ' +
        'FROM vi_trufa_skus WHERE EMPRESA=:emp ORDER BY ARTICULO,SKU';
    ctVersiones:
      Q.SQL.Text := 'SELECT ID_TRH VERSION,INSTANTE_ALTA FECHA,' +
        'USUARIO_ALTA OPERARIO,LOTE_TRH LOTE,ACCION_TRH ACCION,' +
        'DETALLE_TRH DETALLE ' +
        'FROM fza_trufa_historial WHERE CODIGO_EMP_TRH=:emp ' +
        'AND (LOTE_TRH=:f OR EXISTS (SELECT 1 FROM vi_trufa_grupos_recogidas R ' +
        'WHERE R.EMPRESA=CODIGO_EMP_TRH AND R.LOTE=LOTE_TRH ' +
        'AND R.AGRUPACION=:f)) ORDER BY ID_TRH DESC';
    ctCaja:
      Q.SQL.Text := 'SELECT LOTE,PRODUCTOR,NOMBRE,ESPECIE,PAIS,AGRUPACION,' +
        'RECOGIDA,NETO FROM vi_trufa_grupos_recogidas ' +
        'WHERE EMPRESA=:emp AND LOTE=:f';
    ctCategorias:
      Q.SQL.Text := 'SELECT P.SKU,P.CATEGORIA,S.CANTIDAD_STK STOCK,' +
        'S.CANTIDAD_STK-COALESCE((SELECT SUM(E.NETO_ENV) ' +
        'FROM fza_envases_lote E WHERE E.LOTE_ENV=P.LOTE_STOCK ' +
        'AND E.SKU_ENV=P.SKU AND E.CODIGO_ALM_ENV=S.CODIGO_ALM_STK ' +
        'AND E.ESTADO_ENV NOT IN (''BAJA'',''SERVIDO'')),0) GRANEL ' +
        'FROM vi_trufa_partidas_traza P JOIN fza_articulos_stockactual S ' +
        'ON S.CODIGO_UNIDAD_STK=P.SKU AND S.LOTE_STK=P.LOTE_STOCK ' +
        'JOIN vi_trufa_recogidas R ON R.LOTE=P.LOTE AND R.EMPRESA=P.EMPRESA ' +
        'AND S.CODIGO_ALM_STK=R.ALMACEN WHERE P.EMPRESA=:emp ' +
        'AND :f IN (P.LOTE,P.LOTE_STOCK) AND P.CATEGORIA<>''RECOGIDA'' ' +
        'AND S.CANTIDAD_STK>0';
  end;
  Q.ParamByName('emp').AsString := FEmpresa;
  if ATipo <> ctAjustes then
    Q.ParamByName('f').AsString := AFiltro;
  if ATipo in [ctRecogidas, ctLotesDia] then
    Q.ParamByName('dia').AsDateTime := Trunc(AFecha);
  Q.Open;
end;

procedure TDatosTrufa.AbrirClasificacionLote(Q: TUniQuery; AIdGrupo: Int64);
begin
  Q.Close;
  Q.Connection := FConexion;
  Q.SQL.Text := 'SELECT R.AGRUPACION LOTE,D.ESTADO_CLA ESTADO,' +
    'L.TIPO_CLIN CONCEPTO,L.SKU_CLIN CATEGORIA,SUM(L.PESO_CLIN) KG,' +
    'MAX(D.MOTIVO_CLA) MOTIVO FROM vi_trufa_grupos_recogidas R ' +
    'JOIN fza_clasificaciones_lote D ON D.CODIGO_EMP_CLA=R.EMPRESA ' +
    'AND D.LOTE_CLA=R.LOTE JOIN fza_clasificaciones_lote_lineas L ' +
    'ON L.ID_CLA_CLIN=D.ID_CLA WHERE R.EMPRESA=:emp AND R.ID_GRUPO=:id ' +
    'AND D.ESTADO_CLA<>''ANULADA'' GROUP BY R.AGRUPACION,D.ESTADO_CLA,' +
    'L.TIPO_CLIN,L.SKU_CLIN HAVING SUM(L.PESO_CLIN)>0 ' +
    'ORDER BY MIN(L.LINEA_CLIN)';
  Q.ParamByName('emp').AsString := FEmpresa;
  Q.ParamByName('id').AsLargeInt := AIdGrupo;
  Q.Open;
end;

procedure TDatosTrufa.AbrirVentasParaDevolucion(Q: TUniQuery;
  const ACliente, ASku: string);
begin
  Q.Close;
  Q.Connection := FConexion;
  Q.SQL.Text := 'SELECT M.LOTE_MOV LOTE,MAX(M.FECHA_MOV) ULTIMA_VENTA ' +
    'FROM fza_movimientos_almacen M WHERE M.CODIGO_EMP_MOV=:e ' +
    'AND M.CODIGO_CLI_MOV=:c AND M.CODIGO_UNIDAD_MOV=:s ' +
    'AND M.TIPO_DOC_MOV IN (''AV'',''FC'',''VE'',''LT'') ' +
    'AND M.ESACTIVO_MOV=''S'' AND M.TIPO_MOV=''S'' AND M.CANTIDAD_MOV>0 ' +
    'AND M.LOTE_MOV<>'''' GROUP BY M.LOTE_MOV ORDER BY ULTIMA_VENTA DESC';
  Q.ParamByName('e').AsString := FEmpresa;
  Q.ParamByName('c').AsString := ACliente;
  Q.ParamByName('s').AsString := ASku;
  Q.Open;
end;

function TDatosTrufa.EsSkuTrufa(const ASku: string): Boolean;
var
  Q: TUniQuery;
begin
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := FConexion;
    Q.SQL.Text := 'SELECT 1 FROM vi_trufa_skus WHERE EMPRESA=:e AND SKU=:s';
    Q.ParamByName('e').AsString := FEmpresa;
    Q.ParamByName('s').AsString := ASku;
    Q.Open;
    Result := not Q.IsEmpty;
  finally
    Q.Free;
  end;
end;

function TDatosTrufa.HayLotesParaVenta(const ASku,
  AAlmacen: string): Boolean;
var
  Q: TUniQuery;
begin
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := FConexion;
    Q.SQL.Text := 'CALL PRC_FZA_LOTES_DISPONIBLES(:s,:a)';
    Q.ParamByName('s').AsString := ASku;
    Q.ParamByName('a').AsString := AAlmacen;
    Q.Open;
    Result := not Q.IsEmpty;
  finally
    Q.Free;
  end;
end;

procedure TDatosTrufa.AbrirTrazabilidad(ADestino: TClientDataSet;
  const AFiltro: string; AVerCostes: Boolean);
const
  CamposOrigen: array[0..7] of string = ('PRODUCTOR', 'PRODUCTOR_NOMBRE',
    'COMPRA', 'NETO', 'COSTE_ORIGEN_KG', 'COSTE_ORIGEN', 'SALDO_CATEGORIA',
    'OPERARIO');
  CamposExpedicion: array[0..4] of string = ('DOCUMENTO', 'ALMACEN',
    'CLIENTE', 'FACTURA', 'ENVASE');
var
  Q: TUniQuery;
  FilasConsolidadas: TDictionary<string, Integer>;
  CampoOrigen, CampoKg: TField;
  Nombre, Tipo, Categoria, Concepto, Documento, Clave: string;
  NumeroFila: Integer;
  IdGrupo: Int64;
  Fecha: TDateTime;
  Agrupar, Clasificacion, EsTraspasoAgrupacion,
    SalidaCampo, EsMovimientoInterno: Boolean;

  procedure CopiarFila;
  var
    Campo: TField;
  begin
    ADestino.Append;
    for Campo in Q.Fields do
      if not Campo.IsNull then
        ADestino.FieldByName(Campo.FieldName).Value := Campo.Value;
    ADestino.FieldByName('LOTE_CAMPO').AsString :=
      Q.FieldByName('LOTE').AsString;
    if not Q.FieldByName('LOTE_DEVUELTO').IsNull then
      ADestino.FieldByName('LOTE_CAMPO').AsString :=
        Q.FieldByName('LOTE_DEVUELTO').AsString;
  end;

  procedure PrepararFilaLote;
  var
    Campo: string;
  begin
    ADestino.FieldByName('LOTE').AsString :=
      Q.FieldByName('AGRUPACION').AsString;
    for Campo in CamposOrigen do
      ADestino.FieldByName(Campo).Clear;
    if Clasificacion and not EsTraspasoAgrupacion then
    begin
      ADestino.FieldByName('DOCUMENTO').Clear;
      ADestino.FieldByName('VERSION').Clear;
      ADestino.FieldByName('ENVASES').Clear;
      if not SameText(Concepto, 'CATEGORIA') then
        ADestino.FieldByName('CATEGORIA').AsString := Concepto;
    end;
  end;

begin
  Q := TUniQuery.Create(nil);
  FilasConsolidadas := TDictionary<string, Integer>.Create;
  try
    Abrir(Q, ctTrazabilidad, AFiltro, 0, AVerCostes);
    ADestino.Close;
    ADestino.IndexFieldNames := '';
    ADestino.FieldDefs.Clear;
    for CampoOrigen in Q.Fields do
      if CampoOrigen.DataType in [ftBCD, ftFMTBcd] then
        ADestino.FieldDefs.Add(CampoOrigen.FieldName, ftFloat)
      else
        ADestino.FieldDefs.Add(CampoOrigen.FieldName, CampoOrigen.DataType,
          CampoOrigen.Size);
    ADestino.FieldDefs.Add('LOTE_CAMPO', ftWideString, 50);
    ADestino.CreateDataSet;
    ADestino.LogChanges := False;
    ADestino.FieldByName('LOTE_CAMPO').Visible := False;
    ADestino.FieldByName('ID_GRUPO').Visible := False;
    CampoKg := ADestino.FieldByName('KG');
    while not Q.Eof do
    begin
      IdGrupo := Q.FieldByName('ID_GRUPO').AsLargeInt;
      Tipo := Q.FieldByName('TIPO').AsString;
      Categoria := Q.FieldByName('CATEGORIA').AsString;
      Concepto := Q.FieldByName('CONCEPTO').AsString;
      Documento := Q.FieldByName('DOCUMENTO').AsString;
      Clasificacion := (IdGrupo > 0) and (Tipo = 'CL');
      EsTraspasoAgrupacion := Clasificacion and StartsText('AG/', Documento);
      SalidaCampo := EsTraspasoAgrupacion and
        (Q.FieldByName('SENTIDO').AsString = 'S');
      EsMovimientoInterno := Clasificacion and
        (Categoria = 'RECOGIDA') and (Concepto = '');
      if not EsMovimientoInterno then
      begin
        Agrupar := (IdGrupo > 0) and not SalidaCampo and
          (Clasificacion or ((Tipo <> 'AC') and (Categoria <> 'RECOGIDA')));
        if Agrupar then
        begin
          Clave := IntToStr(IdGrupo) + #31 + Tipo + #31 + Categoria + #31 +
            Concepto + #31 + Q.FieldByName('SENTIDO').AsString +
            #31 + Q.FieldByName('LOTE_DEVUELTO').AsString;
          if not Clasificacion or EsTraspasoAgrupacion then
            for Nombre in CamposExpedicion do
              Clave := Clave + #31 + Q.FieldByName(Nombre).AsString;
          if FilasConsolidadas.TryGetValue(Clave, NumeroFila) then
          begin
            ADestino.RecNo := NumeroFila;
            ADestino.Edit;
            CampoKg.AsFloat := CampoKg.AsFloat + Q.FieldByName('KG').AsFloat;
            Fecha := Q.FieldByName('FECHA').AsDateTime;
            if Fecha > ADestino.FieldByName('FECHA').AsDateTime then
              ADestino.FieldByName('FECHA').AsDateTime := Fecha;
            if Q.FieldByName('BLOQUEADO').AsString = 'S' then
              ADestino.FieldByName('BLOQUEADO').AsString := 'S';
            ADestino.Post;
          end
          else
          begin
            CopiarFila;
            PrepararFilaLote;
            ADestino.Post;
            FilasConsolidadas.Add(Clave, ADestino.RecNo);
          end;
        end
        else
        begin
          CopiarFila;
          ADestino.Post;
        end;
      end;
      Q.Next;
    end;
    ADestino.IndexFieldNames := 'FECHA';
    ADestino.First;
  finally
    FilasConsolidadas.Free;
    Q.Free;
  end;
end;

procedure TDatosTrufa.Guardar(const ALote, AClave: string;
  const AModelo: TClasificacionTrufa; AConfirmar: Boolean);
var
  P: TPesosTrufa;
begin
  P := AModelo.Pesos;
  Ejecutar('CALL PRC_FZA_TRUFA_CLASIFICACION_CONFIRMAR(' +
    ':emp,:l,:c,:kg,:p1,:p2,:p3,:p4,:p5,:p6,:p7,:p8,:m,:s,:u)',
    [FEmpresa, ALote, AClave, AModelo.Entrada / 1000,
     P[1] / 1000, P[2] / 1000, P[3] / 1000, P[4] / 1000,
     P[5] / 1000, P[6] / 1000, P[7] / 1000, P[8] / 1000,
     AModelo.Motivo, Marca[AConfirmar], FUsuario]);
end;

procedure TDatosTrufa.Anular(const AClave: string);
begin
  Ejecutar('CALL PRC_FZA_TRUFA_CLASIFICACION_ANULAR(:e,:c,:u)',
    [FEmpresa, AClave, FUsuario]);
end;

procedure TDatosTrufa.Envasar(const ALote, ACaja, ASku, APosicion,
  AClave: string; ANeto, ATara: Double; AUnidades: Integer);
begin
  Ejecutar('CALL PRC_FZA_TRUFA_ENVASES_CREAR(' +
    ':e,:l,:c,:s,:n,:t,:a,:p,:k,:u)', [FEmpresa, ALote, ACaja, ASku,
    ANeto, ATara, AUnidades, APosicion, AClave, FUsuario]);
end;

procedure TDatosTrufa.Baja(const AId: string);
begin
  Ejecutar('CALL PRC_FZA_TRUFA_ENVASES_ANULAR(:e,:i,:u)',
    [FEmpresa, AId, FUsuario]);
end;

function TDatosTrufa.OrigenesAgrupacion(AIdGrupo: Int64): TAportesTrufa;
var
  Q: TUniQuery;
  Aporte: TAporteTrufa;
begin
  Result := nil;
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := FConexion;
    Q.SQL.Text := 'SELECT LOTE, NETO, AGRUPACION, BLOQUEADO ' +
      'FROM vi_trufa_grupos_recogidas WHERE EMPRESA=:emp AND ID_GRUPO=:id ' +
      'ORDER BY LOTE';
    if FConexion.InTransaction then
      Q.SQL.Add(' FOR UPDATE');
    Q.ParamByName('emp').AsString := FEmpresa;
    Q.ParamByName('id').AsLargeInt := AIdGrupo;
    Q.Open;
    while not Q.Eof do
    begin
      if Q.FieldByName('BLOQUEADO').AsString = 'S' then
        raise EValidacionRecogida.Create(SErrorTrufaAgrupacionRetenida);
      Aporte := Default(TAporteTrufa);
      Aporte.Lote := Q.FieldByName('LOTE').AsString;
      Aporte.Gramos := Gramos(Q.FieldByName('NETO').AsFloat);
      Aporte.IdGrupo := AIdGrupo;
      Aporte.Agrupacion := Q.FieldByName('AGRUPACION').AsString;
      Aporte.Clave := TGUID.NewGuid.ToString;
      Result := Result + [Aporte];
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

procedure TDatosTrufa.AbrirSaldoAgrupacion(Q: TUniQuery; AIdGrupo: Int64);
begin
  Q.Close;
  Q.Connection := FConexion;
  Q.SQL.Text := 'SELECT G.LOTE,G.SKU,G.LOTE AGRUPACION, ' +
    'S.CANTIDAD_STK-COALESCE((SELECT SUM(E.NETO_ENV) FROM fza_envases_lote E ' +
    'WHERE E.LOTE_ENV=G.LOTE AND E.SKU_ENV=G.SKU AND E.CODIGO_ALM_ENV=G.ALMACEN ' +
    'AND E.ESTADO_ENV NOT IN (''BAJA'',''SERVIDO'')),0) AS GRANEL ' +
    'FROM vi_trufa_stock_grupos G JOIN fza_articulos_stockactual S ' +
    'ON S.CODIGO_UNIDAD_STK=G.SKU AND S.LOTE_STK=G.LOTE AND S.CODIGO_ALM_STK=G.ALMACEN ' +
    'JOIN fza_articulos_lotes T ON T.CODIGO_UNIDAD_LOT=G.SKU AND T.LOTE_LOT=G.LOTE ' +
    'WHERE G.EMPRESA=:emp AND G.ID_GRUPO=:id AND T.ESINMOVILIZADO_LOT=''N'' ' +
    'HAVING GRANEL>0 UNION ALL SELECT P.LOTE,P.SKU,R.AGRUPACION, ' +
    'S.CANTIDAD_STK-COALESCE((SELECT SUM(E.NETO_ENV) ' +
    'FROM fza_envases_lote E JOIN fza_clasificaciones_lote D ' +
    'ON D.ID_CLA=E.ID_CLA_ENV WHERE E.LOTE_ENV=P.LOTE ' +
    'AND D.CODIGO_EMP_CLA=R.EMPRESA AND E.SKU_ENV=P.SKU ' +
    'AND E.CODIGO_ALM_ENV=R.ALMACEN ' +
    'AND E.ESTADO_ENV NOT IN (''BAJA'',''SERVIDO'')),0) AS GRANEL ' +
    'FROM vi_trufa_grupos_recogidas R JOIN vi_trufa_partidas P ' +
    'ON P.EMPRESA=R.EMPRESA AND P.LOTE=R.LOTE AND P.COMPRA=R.COMPRA ' +
    'JOIN fza_articulos_stockactual S ON S.CODIGO_UNIDAD_STK=P.SKU ' +
    'AND S.LOTE_STK=P.LOTE AND S.CODIGO_ALM_STK=R.ALMACEN ' +
    'WHERE R.EMPRESA=:emp AND R.ID_GRUPO=:id AND R.BLOQUEADO=''N'' ' +
    'AND P.CATEGORIA<>''RECOGIDA'' AND NOT EXISTS (SELECT 1 ' +
    'FROM fza_trufa_stock_grupo G WHERE G.ID_GRUPO=R.ID_GRUPO AND G.SKU=P.SKU) ' +
    'HAVING GRANEL>0 ORDER BY SKU,LOTE';
  Q.ParamByName('emp').AsString := FEmpresa;
  Q.ParamByName('id').AsLargeInt := AIdGrupo;
  Q.Open;
end;

function TDatosTrufa.SaldosEnvasado(AIdGrupo: Int64): TAportesTrufa;
var
  Q: TUniQuery;
  Saldo: TAporteTrufa;
begin
  Result := nil;
  Q := TUniQuery.Create(nil);
  try
    AbrirSaldoAgrupacion(Q, AIdGrupo);
    while not Q.Eof do
    begin
      Saldo := Default(TAporteTrufa);
      Saldo.Lote := Q.FieldByName('LOTE').AsString;
      Saldo.Sku := Q.FieldByName('SKU').AsString;
      Saldo.Agrupacion := Q.FieldByName('AGRUPACION').AsString;
      Saldo.IdGrupo := AIdGrupo;
      Saldo.Gramos := Trunc(Q.FieldByName('GRANEL').AsFloat * 1000 + 1E-7);
      if Saldo.Gramos > 0 then
        Result := Result + [Saldo];
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function TDatosTrufa.OrigenesEnvasado(
  const AOrigenes: TAportesTrufa): TAportesTrufa;
var
  Q: TUniQuery;
  Aporte, Recogida: TAporteTrufa;
  Incluidas: TDictionary<Int64, Byte>;
begin
  Result := nil;
  Q := TUniQuery.Create(nil);
  Incluidas := TDictionary<Int64, Byte>.Create;
  try
    Q.Connection := FConexion;
    Q.SQL.Text := 'SELECT MAX(LOTE) AS LOTE FROM vi_trufa_stock_grupos ' +
      'WHERE EMPRESA=:emp AND ID_GRUPO=:id';
    for Recogida in AOrigenes do
    begin
      Aporte := Recogida;
      if Recogida.IdGrupo > 0 then
      begin
        Q.Close;
        Q.ParamByName('emp').AsString := FEmpresa;
        Q.ParamByName('id').AsLargeInt := Recogida.IdGrupo;
        Q.Open;
        if not Q.FieldByName('LOTE').IsNull then
        begin
          Aporte.Lote := Q.FieldByName('LOTE').AsString;
          Aporte.Agrupacion := Aporte.Lote;
        end;
      end;
      if (Aporte.Lote = Recogida.Lote) or Incluidas.TryAdd(Aporte.IdGrupo, 0) then
        Result := Result + [Aporte];
    end;
  finally
    Q.Free;
    Incluidas.Free;
  end;
end;

function TDatosTrufa.AportesEnvaseAgrupado(AIdGrupo: Int64;
  const ASku: string; ANeto: Int64; AUnidades: Integer): TAportesTrufa;
var
  Aporte, Saldo: TAporteTrufa;
  Saldos: TAportesTrufa;
  Total, Acumulado, Antes, Asignado: Int64;
begin
  Result := nil;
  if (ANeto <= 0) or (AUnidades <= 0) then
    raise EValidacionRecogida.Create(SErrorTrufaPesoYUnidades);
  Total := 0;
  for Saldo in SaldosEnvasado(AIdGrupo) do
    if SameText(Saldo.Sku, ASku) then
    begin
      Aporte := Saldo;
      Aporte.Clave := TGUID.NewGuid.ToString;
      Aporte.Gramos := Saldo.Gramos div AUnidades;
      Saldos := Saldos + [Aporte];
      Inc(Total, Aporte.Gramos);
    end;
  if ANeto > Total then
    raise EValidacionRecogida.Create(SErrorTrufaSinSaldoAgrupacion);
  Acumulado := 0;
  Antes := 0;
  for Saldo in Saldos do
  begin
    Aporte := Saldo;
    Inc(Acumulado, Aporte.Gramos);
    Asignado := Round(Acumulado / Total * ANeto);
    Aporte.Gramos := Asignado - Antes;
    Antes := Asignado;
    if Aporte.Gramos > 0 then
      Result := Result + [Aporte];
  end;
end;

procedure TDatosTrufa.Retener(const ALote, AMotivo: string;
  ABloquear: Boolean);
begin
  Ejecutar('CALL PRC_FZA_TRUFA_RETENER_AGRUPACION(:e,:l,:s,:m,:u)',
    [FEmpresa, ALote, Marca[ABloquear], AMotivo, FUsuario]);
end;

procedure TDatosTrufa.Registrar(const ALote, AAccion, ATexto: string);
begin
  // Las fichas con muchas ventas pueden superar los 16.000 caracteres.
  if AAccion = 'FICHA' then
    Ejecutar('INSERT INTO fza_trufa_historial ' +
      '(CODIGO_EMP_TRH,LOTE_TRH,ACCION_TRH,DETALLE_TRH,' +
      'USUARIO_ALTA,USUARIO_MODIF) VALUES (:e,:l,:a,:t,:u,:m)',
      [FEmpresa, ALote, AAccion, ATexto, FUsuario, FUsuario])
  else
    Ejecutar('CALL PRC_FZA_TRUFA_REGISTRAR(:e,:l,:a,:t,:u)',
      [FEmpresa, ALote, AAccion, ATexto, FUsuario]);
end;

procedure TDatosTrufa.Clasificar(const AModelo: TClasificacionTrufa;
  const AOrigen: TAportesTrufa; const AGrupo: string; AConfirmar: Boolean);
var
  Modelo: TClasificacionTrufa;
  Filas: TRepartoTrufa;
  I, Incluidas: Integer;
  Id, Grupo: Int64;
  Grupos: TArray<Int64>;
  Origen, Actual: TAporteTrufa;
begin
  Modelo := AModelo;
  // El motivo manual es opcional. Si falta, la confirmación conserva
  // las categorías anotadas para la merma en todos los orígenes.
  if AConfirmar then
    Modelo.Motivo := AModelo.MotivoRegistrado;
  Filas := Repartir(Modelo, AOrigen);
  if FConexion.InTransaction then
    raise EValidacionRecogida.Create(SErrorTrufaTerminarEdicion);
  FConexion.StartTransaction;
  FEnGrupo := True;
  try
    try
      for Origen in AOrigen do
        if Origen.IdGrupo > 0 then
          Grupos := Grupos + [Origen.IdGrupo];
      TArray.Sort<Int64>(Grupos);
      Id := 0;
      for Grupo in Grupos do
        if Id <> Grupo then
        begin
          Id := Grupo;
          Ejecutar('CALL PRC_FZA_TRUFA_BLOQUEAR_GRUPO(:e,:id)', [FEmpresa, Id]);
          for Actual in OrigenesAgrupacion(Id) do
          begin
            Incluidas := 0;
            for Origen in AOrigen do
              if (Origen.IdGrupo = Id) and SameText(Origen.Lote, Actual.Lote)
                 and (Origen.Gramos = Actual.Gramos) then
                Inc(Incluidas);
            if Incluidas <> 1 then
              raise EValidacionRecogida.Create(
                SErrorTrufaAgrupacionCambiada);
          end;
        end;
      for I := 0 to High(Filas) do
      begin
        Guardar(AOrigen[I].Lote, AOrigen[I].Clave, Filas[I], AConfirmar);
        if Length(Filas) > 1 then
          Ejecutar('UPDATE fza_clasificaciones_lote SET GRUPO_CLA=:g ' +
            'WHERE CLAVE_CLA=:c AND CODIGO_EMP_CLA=:e',
            [AGrupo, AOrigen[I].Clave, FEmpresa]);
      end;
      if AConfirmar then
      begin
        Id := 0;
        for Grupo in Grupos do
          if Id <> Grupo then
          begin
            Id := Grupo;
            Ejecutar('CALL PRC_FZA_TRUFA_PUBLICAR_GRUPO(:e,:id,:u)',
              [FEmpresa, Id, FUsuario]);
          end;
      end;
      FConexion.Commit;
    except
      if FConexion.InTransaction then
        FConexion.Rollback;
      raise;
    end;
  finally
    FEnGrupo := False;
  end;
end;

function TDatosTrufa.CrearEnvases(const AOrigen: TAportesTrufa;
  const APosicion, AClave: string; ATara: Double;
  AUnidades: Integer): TArray<string>;
var
  Origen: TAporteTrufa;
  Tara: Double;
  Prefijo: string;
  Q: TUniQuery;
  I: Integer;
begin
  if Length(AOrigen) = 0 then
    raise EValidacionRecogida.Create(SErrorTrufaIndicarPartidas);
  Tara := ATara;
  Prefijo := 'MX-';
  if MismaAgrupacion(AOrigen) then
    Prefijo := 'GX-';
  for Origen in AOrigen do
  begin
    if (Origen.IdGrupo > 0) and SameText(Origen.Lote, Origen.Agrupacion) then
      Ejecutar('CALL PRC_FZA_TRUFA_ENVASE_GRUPO(:e,:id,:s,:n,:t,:a,:p,:k,:u)',
        [FEmpresa, Origen.IdGrupo, Origen.Sku, Origen.Gramos / 1000,
         Tara, AUnidades, APosicion, Origen.Clave, FUsuario])
    else
      Envasar(Origen.Lote, Origen.Lote, Origen.Sku, APosicion,
        Origen.Clave, Origen.Gramos / 1000, Tara, AUnidades);
    // La tara corresponde al bulto completo. Se registra una sola vez.
    Tara := 0;
    if Length(AOrigen) > 1 then
      Ejecutar('UPDATE fza_envases_lote SET BULTO_ENV=CONCAT(:prefijo,' +
        'UPPER(LEFT(SHA2(CONCAT(:g,''/'',UNIDAD_ENV),256),24))) ' +
        'WHERE CLAVE_ENV=:c', [Prefijo, AClave, Origen.Clave]);
  end;
  if (Length(AOrigen) > 1) and (Prefijo = 'MX-') then
    for Origen in AOrigen do
      Ejecutar('INSERT INTO fza_trufa_historial (CODIGO_EMP_TRH,LOTE_TRH,' +
        'ACCION_TRH,DETALLE_TRH,USUARIO_ALTA,USUARIO_MODIF) ' +
        'SELECT DISTINCT D.CODIGO_EMP_CLA,COALESCE(O.LOTE,D.LOTE_CLA),' +
        '''MEZCLA_ENVASE'',CONCAT(''Mezcla confirmada: '',E.BULTO_ENV,' +
        '''. Partida '',E.LOTE_ENV,'' ('',E.NETO_ENV,'' kg)''),:u,:m ' +
        'FROM fza_envases_lote E JOIN fza_clasificaciones_lote D ' +
        'ON D.ID_CLA=E.ID_CLA_ENV LEFT JOIN fza_trufa_stock_grupo S ' +
        'ON S.SKU=E.SKU_ENV AND S.LOTE=E.LOTE_ENV ' +
        'LEFT JOIN fza_trufa_origenes_dia O ON O.ID_GRUPO=S.ID_GRUPO ' +
        'AND O.EMPRESA=D.CODIGO_EMP_CLA ' +
        'WHERE D.CODIGO_EMP_CLA=:e AND E.CLAVE_ENV=:c',
        [FUsuario, FUsuario, FEmpresa, Origen.Clave]);
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := FConexion;
    Q.SQL.Text := 'SELECT COALESCE(E.BULTO_ENV,E.ID_ENV) ENVASE ' +
      'FROM fza_envases_lote E JOIN fza_clasificaciones_lote D ' +
      'ON D.ID_CLA=E.ID_CLA_ENV WHERE E.CLAVE_ENV=:clave ' +
      'AND D.CODIGO_EMP_CLA=:emp ORDER BY E.UNIDAD_ENV';
    Q.ParamByName('clave').AsString := AOrigen[0].Clave;
    Q.ParamByName('emp').AsString := FEmpresa;
    Q.Open;
    if Q.RecordCount <> AUnidades then
      raise EValidacionRecogida.Create(SErrorTrufaEnvasesNoIdentificados);
    SetLength(Result, AUnidades);
    for I := 0 to High(Result) do
    begin
      Result[I] := Q.Fields[0].AsString;
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function TDatosTrufa.Mezclar(const AOrigen: TAportesTrufa;
  const APosicion, AClave: string; ATara: Double;
  AUnidades: Integer): TArray<string>;
begin
  if FConexion.InTransaction then
    raise EValidacionRecogida.Create(SErrorTrufaTerminarEdicion);
  FConexion.StartTransaction;
  FEnGrupo := True;
  try
    try
      Result := CrearEnvases(AOrigen, APosicion, AClave, ATara, AUnidades);
      FConexion.Commit;
    except
      if FConexion.InTransaction then
        FConexion.Rollback;
      raise;
    end;
  finally
    FEnGrupo := False;
  end;
end;

function TDatosTrufa.EnvasarPlan(AIdGrupo: Int64; const ASku,
  APosicion: string; ATara: Double; ASaldoPrevisto: Int64;
  const APlan: TPlanEnvasesTrufa): TArray<string>;
var
  Saldo: TAporteTrufa;
  Disponible: Int64;
  Partidas: Integer;
  EnvasesCreados: TList<string>;

  procedure CrearTramo(ANeto: Int64; AUnidades: Integer);
  var
    Aportes: TAportesTrufa;
    UnidadesEnTramo: Integer;
  begin
    while AUnidades > 0 do
    begin
      UnidadesEnTramo := AUnidades;
      // Si aún hay varios lotes de campo, cada envase puede necesitar un
      // reparto distinto para aprovechar los gramos que quedan por origen.
      if Partidas > 1 then
        UnidadesEnTramo := 1;
      Aportes := AportesEnvaseAgrupado(AIdGrupo, ASku, ANeto, UnidadesEnTramo);
      EnvasesCreados.AddRange(CrearEnvases(Aportes, APosicion,
        TGUID.NewGuid.ToString, ATara, UnidadesEnTramo));
      Dec(AUnidades, UnidadesEnTramo);
    end;
  end;

begin
  if (APlan.Unidades < 1) or (APlan.Unidades > MAX_ENVASES_POR_ALTA) or
     (APlan.Neto <= 0) or (APlan.UnidadesConGramoExtra < 0) or
     (APlan.UnidadesConGramoExtra >= APlan.Unidades) then
    raise EValidacionRecogida.Create(SErrorTrufaRevisarPesoUnidades);
  if FConexion.InTransaction then
    raise EValidacionRecogida.Create(SErrorTrufaTerminarEdicion);
  EnvasesCreados := TList<string>.Create;
  try
    FConexion.StartTransaction;
    FEnGrupo := True;
    try
      try
        Ejecutar('CALL PRC_FZA_TRUFA_BLOQUEAR_GRUPO(:e,:id)',
          [FEmpresa, AIdGrupo]);
        Disponible := 0;
        Partidas := 0;
        for Saldo in SaldosEnvasado(AIdGrupo) do
          if SameText(Saldo.Sku, ASku) then
          begin
            Inc(Disponible, Saldo.Gramos);
            Inc(Partidas);
          end;
        if Disponible <> ASaldoPrevisto then
          raise EValidacionRecogida.Create(
            SErrorTrufaSaldoCategoriaCambiado);
        CrearTramo(APlan.Neto + 1, Integer(APlan.UnidadesConGramoExtra));
        CrearTramo(APlan.Neto, Integer(APlan.Unidades - APlan.UnidadesConGramoExtra));
        Result := EnvasesCreados.ToArray;
        FConexion.Commit;
      except
        if FConexion.InTransaction then
          FConexion.Rollback;
        raise;
      end;
    finally
      FEnGrupo := False;
    end;
  finally
    EnvasesCreados.Free;
  end;
end;

procedure TDatosTrufa.VerificarEntrega(const AId, ASerie, ANumero: string);
var
  Q: TUniQuery;
begin
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := FConexion;
    Q.SQL.Text := 'SELECT COUNT(*) FROM fza_envases_lote E JOIN ' +
      'fza_clasificaciones_lote D ON ID_CLA_ENV=ID_CLA ' +
      'WHERE CODIGO_EMP_CLA=:emp AND COALESCE(BULTO_ENV,ID_ENV)=:id ' +
      'AND (ESTADO_ENV<>''SERVIDO'' OR IFNULL(SERIE_ALB_ENV,'''')<>:s ' +
      'OR IFNULL(NUMERO_ALB_ENV,'''')<>:n) FOR UPDATE';
    Q.ParamByName('emp').AsString := FEmpresa;
    Q.ParamByName('id').AsString := AId;
    Q.ParamByName('s').AsString := ASerie;
    Q.ParamByName('n').AsString := ANumero;
    Q.Open;
    if Q.Fields[0].AsInteger <> 0 then
      raise EValidacionBBDD.CreateFmt(SErrorTrufaServicioEnvaseIncompleto, [AId]);
  finally
    Q.Free;
  end;
end;

function TDatosTrufa.Envases(const AId: string;
  AParaVenta: Boolean): TArray<TEnvaseTrufa>;
var
  Q: TUniQuery;
  Estado, Documento: string;
begin
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := FConexion;
    Q.SQL.Text := 'SELECT SKU_ENV,LOTE_ENV,CODIGO_ALM_ENV,NETO_ENV,' +
      'ID_ENV,ESTADO_ENV,BLOQUEADO,R.PAIS,R.LOTE LOTE_CAMPO,R.ESPECIE,' +
      'SERIE_ALB_ENV,NUMERO_ALB_ENV ' +
      'FROM fza_envases_lote JOIN fza_clasificaciones_lote ' +
      'ON ID_CLA=ID_CLA_ENV JOIN vi_trufa_recogidas R ON R.LOTE=LOTE_CLA ' +
      'AND R.EMPRESA=CODIGO_EMP_CLA ' +
      'WHERE COALESCE(BULTO_ENV,ID_ENV)=:i AND CODIGO_EMP_CLA=:e ' +
      'ORDER BY LOTE_ENV';
    Q.ParamByName('i').AsString := AId;
    Q.ParamByName('e').AsString := FEmpresa;
    Q.Open;
    if Q.IsEmpty then
      raise EValidacionBBDD.CreateFmt(SErrorTrufaEnvaseNoDisponible, [AId]);
    Result := nil;
    while not Q.Eof do
    begin
      if ((Q.Fields[5].AsString <> 'DISPONIBLE') and
         (AParaVenta or (Q.Fields[5].AsString <> 'SERVIDO'))) or
         (Q.Fields[6].AsString <> 'N') then
      begin
        Estado := Q.FieldByName('ESTADO_ENV').AsString;
        if (Estado = 'DISPONIBLE') and (Q.Fields[6].AsString <> 'N') then
          Estado := 'RETENIDO';
        Documento := '';
        if Q.FieldByName('NUMERO_ALB_ENV').AsString <> '' then
          Documento := SInfoTrufaPartidaEnAlbaran +
            Q.FieldByName('SERIE_ALB_ENV').AsString + '/' +
            Q.FieldByName('NUMERO_ALB_ENV').AsString;
        raise EValidacionBBDD.CreateFmt(SErrorTrufaEnvaseEstadoPartida,
          [AId, Estado, Documento]);
      end;
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)].Sku := Q.Fields[0].AsString;
      Result[High(Result)].Lote := Q.Fields[1].AsString;
      Result[High(Result)].Almacen := Q.Fields[2].AsString;
      Result[High(Result)].Neto := Q.Fields[3].AsFloat;
      Result[High(Result)].Id := Q.Fields[4].AsString;
      Result[High(Result)].Pais := Q.FieldByName('PAIS').AsString;
      Result[High(Result)].LoteCampo := Q.FieldByName('LOTE_CAMPO').AsString;
      Result[High(Result)].Especie := Q.FieldByName('ESPECIE').AsString;
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

end.
