unit UniDataCarnetCliente;

interface

uses
  Data.DB, Uni, inLibCarnetCliente;

function LeerReglaCarnet(AConexion: TUniConnection;
  const AEmpresa: string): TReglaCarnetCliente;
function HayCompraCarnet(ALineas: TDataSet): Boolean;
function ExigeOrigenCarnet(AConexion: TUniConnection;
  const AEmpresa: string): Boolean;
procedure GuardarReglaCarnet(AConexion: TUniConnection; const AEmpresa: string;
  const ARegla: TReglaCarnetCliente);
function BuscarClienteCarnet(AConexion: TUniConnection;
  const ACarnet: string): string;
function CarnetDeCliente(AConexion: TUniConnection;
  const ACliente: string): string;
function ConsultarClientesParaCarnet(AConexion: TUniConnection): TUniQuery;
function GuardarCarnetCliente(AConexion: TUniConnection;
  const ACliente, ACarnet, ACarnetMostrado: string): string;
procedure RetirarCarnetCliente(AConexion: TUniConnection;
  const ACliente, ACarnetMostrado: string);
// Con ASoloConsultar devuelve el vale que se emitiría sin guardar nada.
function SolicitarValeCarnet(AConexion: TUniConnection;
  const AEmpresa, ACliente: string;
  ASoloConsultar: Boolean = False): TValeCarnetCliente;
function NombreClienteCarnet(AConexion: TUniConnection;
  const ACliente: string): string;
function PrepararCanjeCarnet(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, ACliente, ACodigo: string;
  out AImporte: Currency): TResultadoCanjeCarnet;
procedure ValidarValeCarnetAnulable(AConexion: TUniConnection;
  const AEmpresa, ACodigo: string);
procedure AnularValeCarnetManual(AConexion: TUniConnection;
  const AEmpresa, ACodigo, AMotivo, AUsuario: string);
function PrepararDevolucionCarnet(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, ASerie, ANumero: string): TArray<TAjusteDevolucionCarnet>;
procedure RegistrarCarnetVenta(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, ASerie, ANumero: string; const ADatos: TDatosCarnetCaja);
function LeerCarnetTicket(AConexion: TUniConnection;
  const AEmpresa, ASerie, ANumero: string): TResumenCarnetTicket;

implementation

uses
  System.SysUtils, System.DateUtils, System.Math, System.StrUtils, DBAccess,
  System.Generics.Collections,
  inLibErroresBBDD, inLibRedondeo, inLibFacturas, inLibCajaDescuentos,
  inLibCajaRectificacion, inLibIdiomaConsultoria;

const
  cBuscarVale =
    'SELECT CODIGO_CAVAL, PERIODO_CAVAL, PUNTOS_CAVAL, IMPORTE_CAVAL, ' +
    'SALDO_CAVAL, FAMILIAS_CAVAL, INSTANTE_ANULACION_CAVAL ' +
    'FROM fza_caja_carnet_vales ';
  cClaveVale = 'CODIGO_CAVAL=:codigo AND CODIGO_EMP_CAVAL=:emp';
  cClavePuntos = 'CODIGO_EMP_CAPUN=:emp AND SERIE_FAC_CAPUN=:serie AND ' +
    'NUMERO_FAC_CAPUN=:numero AND LINEA_FAC_CAPUN=:linea';

type
  TLineaLiquidacionCarnet = record
    Serie, Numero, Linea: string;
    Puntos: Currency;
  end;

function Consulta(AConexion: TUniConnection; const ASql: string): TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  Result.Connection := AConexion;
  Result.SQL.Text := ASql;
end;

procedure ClaveDocumento(AConsulta: TUniQuery;
  const AEmpresa, ASerie, ANumero: string);
begin
  AConsulta.ParamByName('emp').AsString := AEmpresa;
  AConsulta.ParamByName('serie').AsString := ASerie;
  AConsulta.ParamByName('numero').AsString := ANumero;
end;

function LeerReglaCarnet(AConexion: TUniConnection;
  const AEmpresa: string): TReglaCarnetCliente;
var
  Q: TUniQuery;
begin
  Result := Default(TReglaCarnetCliente);
  Q := Consulta(AConexion, 'SELECT ESACTIVA_CAREG, PUNTOS_EURO_CAREG, ' +
    'PUNTOS_MINIMOS_CAREG, EUROS_PUNTO_CAREG, FAMILIAS_COMPRA_CAREG, ' +
    'FAMILIAS_CANJE_CAREG,MODO_CAREG,PLAZO_CAREG ' +
    'FROM fza_consultoria_carnet_reglas ' +
    'WHERE CODIGO_EMP_CAREG=:emp');
  try
    Q.ParamByName('emp').AsString := AEmpresa;
    Q.Open;
    if not Q.IsEmpty then
    begin
      Result.Activa := Q.Fields[0].AsString = 'S';
      Result.PuntosPorEuro := Q.Fields[1].AsCurrency;
      Result.Umbral := Q.Fields[2].AsCurrency;
      Result.EurosPorPunto := Q.Fields[3].AsFloat;
      Result.FamiliasCompra := Q.Fields[4].AsString;
      Result.FamiliasCanje := Q.Fields[5].AsString;
      Result.Modo := Q.Fields[6].AsString;
      Result.Plazo := Q.Fields[7].AsInteger;
    end;
  finally
    Q.Free;
  end;
end;

function ExigeOrigenCarnet(AConexion: TUniConnection;
  const AEmpresa: string): Boolean;
var
  Q: TUniQuery;
begin
  Q := Consulta(AConexion, 'SELECT ' +
    'EXISTS (SELECT 1 FROM fza_consultoria_carnet_reglas ' +
    'WHERE CODIGO_EMP_CAREG=:emp AND ESACTIVA_CAREG=''S'') OR ' +
    'EXISTS (SELECT 1 FROM fza_caja_carnet_puntos WHERE CODIGO_EMP_CAPUN=:emp)');
  try
    Q.ParamByName('emp').AsString := AEmpresa;
    Q.Open;
    Result := Q.Fields[0].AsInteger = 1;
  finally
    Q.Free;
  end;
end;

procedure ValidarFamilias(AConexion: TUniConnection; const ALista: string);
var
  Q: TUniQuery;
  sFamilia: string;
begin
  Q := Consulta(AConexion, 'SELECT CODIGO_FAM_FAM ' +
    'FROM fza_articulos_familias WHERE CODIGO_FAM_FAM=:familia');
  try
    for sFamilia in ALista.Split([',']) do
    begin
      Q.Close;
      Q.ParamByName('familia').AsString := Trim(sFamilia);
      Q.Open;
      if Q.IsEmpty then
        raise EValidacionBBDD.CreateFmt('Familia no válida: %s.', [sFamilia]);
    end;
  finally
    Q.Free;
  end;
end;

procedure GuardarReglaCarnet(AConexion: TUniConnection; const AEmpresa: string;
  const ARegla: TReglaCarnetCliente);
var
  Q: TUniQuery;
begin
  if (AEmpresa = '') or (ARegla.PuntosPorEuro <= 0) or (ARegla.Umbral < 0) or
     (ARegla.EurosPorPunto < 0.000001) then
    raise EValidacionBBDD.Create(
      'Revisa el umbral y la conversión del carnet.');
  if not MatchText(ARegla.Modo, ['I', 'M', 'D', 'P']) or
     ((MatchText(ARegla.Modo, ['D', 'P'])) and
      ((ARegla.Plazo < 1) or (ARegla.Plazo > 2400))) then
    raise EValidacionBBDD.Create('Indica una modalidad y un plazo válidos.');
  if ARegla.Activa and ((Trim(ARegla.FamiliasCompra) = '') or
     (Trim(ARegla.FamiliasCanje) = '')) then
    raise EValidacionBBDD.Create(
      'Elige las familias de acumulación y canje del carnet.');
  if Trim(ARegla.FamiliasCompra) <> '' then
    ValidarFamilias(AConexion, ARegla.FamiliasCompra);
  if Trim(ARegla.FamiliasCanje) <> '' then
    ValidarFamilias(AConexion, ARegla.FamiliasCanje);
  Q := Consulta(AConexion, 'INSERT INTO fza_consultoria_carnet_reglas ' +
    '(CODIGO_EMP_CAREG,ESACTIVA_CAREG,PUNTOS_EURO_CAREG,' +
    'PUNTOS_MINIMOS_CAREG,EUROS_PUNTO_CAREG,MODO_CAREG,PLAZO_CAREG,' +
    'FAMILIAS_COMPRA_CAREG,FAMILIAS_CANJE_CAREG) ' +
    'VALUES (:emp,:activa,:puntos,:minimo,:euros,' +
    ':modo,:plazo,:compra,:canje) ' +
    'ON DUPLICATE KEY UPDATE ESACTIVA_CAREG=VALUES(ESACTIVA_CAREG), ' +
    'PUNTOS_EURO_CAREG=VALUES(PUNTOS_EURO_CAREG), ' +
    'PUNTOS_MINIMOS_CAREG=VALUES(PUNTOS_MINIMOS_CAREG), ' +
    'EUROS_PUNTO_CAREG=VALUES(EUROS_PUNTO_CAREG), ' +
    'MODO_CAREG=VALUES(MODO_CAREG),PLAZO_CAREG=VALUES(PLAZO_CAREG), ' +
    'FAMILIAS_COMPRA_CAREG=VALUES(FAMILIAS_COMPRA_CAREG), ' +
    'FAMILIAS_CANJE_CAREG=VALUES(FAMILIAS_CANJE_CAREG)');
  try
    Q.ParamByName('emp').AsString := AEmpresa;
    Q.ParamByName('activa').AsString := IfThen(ARegla.Activa, 'S', 'N');
    Q.ParamByName('puntos').AsCurrency := ARegla.PuntosPorEuro;
    Q.ParamByName('minimo').AsCurrency := ARegla.Umbral;
    Q.ParamByName('euros').AsFloat := ARegla.EurosPorPunto;
    Q.ParamByName('modo').AsString := ARegla.Modo;
    Q.ParamByName('plazo').AsInteger :=
      System.Math.IfThen(MatchText(ARegla.Modo, ['D', 'P']), ARegla.Plazo, 1);
    Q.ParamByName('compra').AsMemo := ARegla.FamiliasCompra;
    Q.ParamByName('canje').AsMemo := ARegla.FamiliasCanje;
    Q.Execute;
  finally
    Q.Free;
  end;
end;

function BuscarClienteCarnet(AConexion: TUniConnection;
  const ACarnet: string): string;
var
  Q: TUniQuery;
begin
  Result := '';
  Q := Consulta(AConexion, 'SELECT CODIGO_CLI_CACLI ' +
    'FROM fza_clientes_carnets ' +
    'JOIN fza_clientes ON CODIGO_CLI_CLI=CODIGO_CLI_CACLI ' +
    'WHERE CODIGO_CACLI=:codigo AND ESACTIVO_CLI=''S'' ' +
    'AND ESVARIOS_CLI<>''S''');
  try
    Q.ParamByName('codigo').AsString := UpperCase(Trim(ACarnet));
    Q.Open;
    if not Q.IsEmpty then
      Result := Q.Fields[0].AsString;
  finally
    Q.Free;
  end;
end;

function CarnetDeCliente(AConexion: TUniConnection;
  const ACliente: string): string;
var
  Q: TUniQuery;
begin
  Result := '';
  Q := Consulta(AConexion, 'SELECT CODIGO_CACLI FROM fza_clientes_carnets ' +
    'WHERE CODIGO_CLI_CACLI=:cli');
  try
    Q.ParamByName('cli').AsString := ACliente;
    Q.Open;
    if not Q.IsEmpty then
      Result := Q.Fields[0].AsString;
  finally
    Q.Free;
  end;
end;

procedure BloquearCliente(AConexion: TUniConnection; const ACliente: string;
  ASoloActivo: Boolean = True);
var
  Q: TUniQuery;
begin
  Q := Consulta(AConexion, 'SELECT CODIGO_CLI_CLI FROM fza_clientes ' +
    'WHERE CODIGO_CLI_CLI=:cli ' +
    'AND (:soloActivo=0 OR (ESACTIVO_CLI=''S'' AND ESVARIOS_CLI<>''S'')) ' +
    'FOR UPDATE');
  try
    Q.ParamByName('cli').AsString := ACliente;
    Q.ParamByName('soloActivo').AsInteger := Ord(ASoloActivo);
    Q.Open;
    if Q.IsEmpty and ASoloActivo then
      raise EValidacionBBDD.Create('Selecciona un cliente con ficha propia.');
  finally
    Q.Free;
  end;
end;

function ConsultarClientesParaCarnet(AConexion: TUniConnection): TUniQuery;
begin
  Result := Consulta(AConexion, 'SELECT CODIGO_CLI_CLI AS `Código`, ' +
    'RAZON_SOCIAL_CLI AS `Razón Social`, NIF_CLI AS `NIF Cliente`, ' +
    'MOVIL_CLI AS `Teléfono Cliente`, POBLACION_CLI AS `Población` ' +
    'FROM fza_clientes WHERE ESACTIVO_CLI=''S'' AND ESVARIOS_CLI<>''S'' ' +
    'ORDER BY RAZON_SOCIAL_CLI, CODIGO_CLI_CLI');
  try
    Result.Open;
  except
    Result.Free;
    raise;
  end;
end;

function GuardarCarnetCliente(AConexion: TUniConnection;
  const ACliente, ACarnet, ACarnetMostrado: string): string;
var
  Q: TUniQuery;
  sCodigo, sExistente: string;
  C: Char;

  procedure AvisarDuplicado;
  begin
    raise EValidacionBBDD.Create(
      'El carnet ya está asociado a otro cliente.');
  end;

begin
  sCodigo := UpperCase(Trim(ACarnet));
  if (sCodigo <> '') and (not EsCodigoCarnet(sCodigo) or
     (Length(sCodigo) <= 5) or (Length(sCodigo) > 48)) then
    raise EValidacionBBDD.Create(
      'El código del carnet debe empezar por VC-C- y tener ' +
      'de 6 a 48 caracteres.');
  for C in sCodigo do
    if not CharInSet(C, ['A'..'Z', '0'..'9', '-']) then
      raise EValidacionBBDD.Create(
        'Usa letras, números y guiones en el carnet.');
  AConexion.StartTransaction;
  try
    BloquearCliente(AConexion, ACliente);
    sExistente := CarnetDeCliente(AConexion, ACliente);
    if sCodigo = '' then
    begin
      sCodigo := sExistente;
      if sCodigo = '' then
        sCodigo := 'VC-C-' + UpperCase(TGUID.NewGuid.ToString.
          Replace('-', '').Replace('{', '').Replace('}', ''));
    end
    else if not SameText(sExistente, ACarnetMostrado) and
            not SameText(sExistente, sCodigo) then
      raise EValidacionBBDD.Create('El carnet del cliente ha cambiado. ' +
        'Vuelve a seleccionar el cliente para ver su carnet actual.');
    // También se reservan los carnets de clientes inactivos.
    Q := Consulta(AConexion, 'SELECT 1 FROM fza_clientes_carnets ' +
      'WHERE CODIGO_CACLI=:codigo AND CODIGO_CLI_CACLI<>:cli');
    try
      Q.ParamByName('cli').AsString := ACliente;
      Q.ParamByName('codigo').AsString := sCodigo;
      Q.Open;
      if not Q.IsEmpty then
        AvisarDuplicado;
    finally
      Q.Free;
    end;
    if sExistente = '' then
      Q := Consulta(AConexion, 'INSERT INTO fza_clientes_carnets ' +
        '(CODIGO_CLI_CACLI,CODIGO_CACLI) VALUES (:cli,:codigo)')
    else
      Q := Consulta(AConexion, 'UPDATE fza_clientes_carnets ' +
        'SET CODIGO_CACLI=:codigo WHERE CODIGO_CLI_CACLI=:cli');
    try
      Q.ParamByName('cli').AsString := ACliente;
      Q.ParamByName('codigo').AsString := sCodigo;
      try
        Q.Execute;
      except
        // El índice único sigue protegiendo dos altas simultáneas.
        on E: ERegistroDuplicadoBBDD do
          AvisarDuplicado;
        on E: EClaveDuplicadaBBDD do
          AvisarDuplicado;
        on E: EUniError do
          if E.ErrorCode = 1062 then
            AvisarDuplicado
          else
            raise;
      end;
    finally
      Q.Free;
    end;
    AConexion.Commit;
    Result := sCodigo;
  except
    AConexion.Rollback;
    raise;
  end;
end;

procedure RetirarCarnetCliente(AConexion: TUniConnection;
  const ACliente, ACarnetMostrado: string);
var
  Q: TUniQuery;
begin
  AConexion.StartTransaction;
  try
    BloquearCliente(AConexion, ACliente, False);
    Q := Consulta(AConexion, 'DELETE FROM fza_clientes_carnets ' +
      'WHERE CODIGO_CLI_CACLI=:cli AND CODIGO_CACLI=:codigo');
    try
      Q.ParamByName('cli').AsString := ACliente;
      Q.ParamByName('codigo').AsString := ACarnetMostrado;
      Q.Execute;
      if Q.RowsAffected = 0 then
        raise EValidacionBBDD.Create('El carnet del cliente ha cambiado. ' +
          'Vuelve a seleccionar el cliente para ver su carnet actual.');
    finally
      Q.Free;
    end;
    AConexion.Commit;
  except
    AConexion.Rollback;
    raise;
  end;
end;

function NombreClienteCarnet(AConexion: TUniConnection;
  const ACliente: string): string;
var
  Q: TUniQuery;
begin
  Result := '';
  Q := Consulta(AConexion, 'SELECT RAZON_SOCIAL_CLI FROM fza_clientes ' +
    'WHERE CODIGO_CLI_CLI=:cli');
  try
    Q.ParamByName('cli').AsString := ACliente;
    Q.Open;
    if not Q.IsEmpty then
      Result := Q.Fields[0].AsString;
  finally
    Q.Free;
  end;
end;

function ValeActual(Q: TUniQuery): TValeCarnetCliente;
begin
  Result := Default(TValeCarnetCliente);
  if not Q.IsEmpty then
  begin
    Result.Codigo := Q.Fields[0].AsString;
    Result.Periodo := Q.Fields[1].AsDateTime;
    Result.Puntos := Q.Fields[2].AsCurrency;
    Result.Importe := Q.Fields[3].AsCurrency;
    Result.Saldo := Q.Fields[4].AsCurrency;
    Result.Familias := Q.Fields[5].AsString;
  end;
end;

function FechaServidorCarnet(AConexion: TUniConnection): TDateTime;
var
  Q: TUniQuery;
begin
  Q := Consulta(AConexion, 'SELECT CURRENT_DATE');
  try
    Q.Open;
    Result := DateOf(Q.Fields[0].AsDateTime);
  finally
    Q.Free;
  end;
end;

function PuntosPendientesLinea(APuntos: Currency;
  ACantidad, ADevuelta: Double): Currency;
begin
  Result := APuntos - DiferenciaProporcionalCarnet(
    APuntos, ACantidad, 0, ADevuelta, 4);
end;

function SaldoPendienteCarnet(AConexion: TUniConnection;
  const AEmpresa, ACliente: string): Currency;
var
  Q: TUniQuery;
begin
  Result := 0;
  Q := Consulta(AConexion, 'SELECT PUNTOS_CAPUN,CANTIDAD_CAPUN,' +
    'CANTIDAD_DEVUELTA_CAPUN FROM fza_caja_carnet_puntos ' +
    'WHERE CODIGO_EMP_CAPUN=:emp AND CODIGO_CLI_CAPUN=:cli ' +
    'AND CODIGO_CAVAL_CAPUN IS NULL AND ' +
    'CANTIDAD_DEVUELTA_CAPUN<CANTIDAD_CAPUN FOR UPDATE');
  try
    Q.ParamByName('emp').AsString := AEmpresa;
    Q.ParamByName('cli').AsString := ACliente;
    Q.Open;
    while not Q.Eof do
    begin
      Result := Result + PuntosPendientesLinea(Q.Fields[0].AsCurrency,
        Q.Fields[1].AsFloat, Q.Fields[2].AsFloat);
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function LiquidarCarnet(AConexion: TUniConnection;
  const AEmpresa, ACliente: string; AFecha: TDateTime;
  const ARegla: TReglaCarnetCliente; AMostrarExistente: Boolean):
  TValeCarnetCliente;
var
  Q: TUniQuery;
  aLineas: TArray<TLineaLiquidacionCarnet>;
  rLinea: TLineaLiquidacionCarnet;
  dPeriodo: TDateTime;
  nPuntos, nAcumulado, nAnterior: Currency;
begin
  Result := Default(TValeCarnetCliente);
  dPeriodo := FechaLimiteCarnet(ARegla, AFecha);
  Q := Consulta(AConexion, cBuscarVale + 'WHERE CODIGO_EMP_CAVAL=:emp ' +
    'AND CODIGO_CLI_CAVAL=:cli AND SALDO_CAVAL>0 ' +
    'AND INSTANTE_ANULACION_CAVAL IS NULL ' +
    'ORDER BY INSTANTE_ALTA DESC,CODIGO_CAVAL DESC LIMIT 1');
  try
    if AMostrarExistente then
    begin
      Q.ParamByName('emp').AsString := AEmpresa;
      Q.ParamByName('cli').AsString := ACliente;
      Q.Open;
      Result := ValeActual(Q);
      Q.Close;
    end;
    if not ARegla.Activa then
      Exit;
    if ARegla.Modo = 'M' then
    begin
      Q.SQL.Text := 'SELECT CODIGO_CAVAL FROM fza_caja_carnet_vales ' +
        'WHERE CODIGO_EMP_CAVAL=:emp AND CODIGO_CLI_CAVAL=:cli ' +
        'AND MODO_CAVAL=''M'' AND PERIODO_CAVAL=:periodo';
      Q.ParamByName('emp').AsString := AEmpresa;
      Q.ParamByName('cli').AsString := ACliente;
      Q.ParamByName('periodo').AsDate := dPeriodo;
      Q.Open;
      if not Q.IsEmpty then
        Exit;
      Q.Close;
    end;
    Q.SQL.Text := 'SELECT SERIE_FAC_CAPUN, NUMERO_FAC_CAPUN, ' +
      'LINEA_FAC_CAPUN, ' +
      'PUNTOS_CAPUN, CANTIDAD_CAPUN, CANTIDAD_DEVUELTA_CAPUN ' +
      'FROM fza_caja_carnet_puntos WHERE CODIGO_EMP_CAPUN=:emp ' +
      'AND CODIGO_CLI_CAPUN=:cli AND CODIGO_CAVAL_CAPUN IS NULL ' +
      'AND FECHA_CAPUN<=:limite AND CANTIDAD_DEVUELTA_CAPUN<CANTIDAD_CAPUN ' +
      'ORDER BY FECHA_CAPUN,SERIE_FAC_CAPUN,NUMERO_FAC_CAPUN,' +
      'LINEA_FAC_CAPUN FOR UPDATE';
    Q.ParamByName('emp').AsString := AEmpresa;
    Q.ParamByName('cli').AsString := ACliente;
    Q.ParamByName('limite').AsDate := dPeriodo;
    Q.Open;
    nPuntos := 0;
    aLineas := nil;
    while not Q.Eof do
    begin
      rLinea.Serie := Q.Fields[0].AsString;
      rLinea.Numero := Q.Fields[1].AsString;
      rLinea.Linea := Q.Fields[2].AsString;
      rLinea.Puntos := PuntosPendientesLinea(Q.Fields[3].AsCurrency,
        Q.Fields[4].AsFloat, Q.Fields[5].AsFloat);
      if rLinea.Puntos > 0 then
      begin
        nPuntos := nPuntos + rLinea.Puntos;
        aLineas := aLineas + [rLinea];
      end;
      Q.Next;
    end;
    if (nPuntos < ARegla.Umbral) or
       (ImporteValeCarnet(nPuntos, ARegla.EurosPorPunto) = 0) then
      Exit;
    Result.EsNuevo := True;
    Result.Puntos := nPuntos;
    Result.Periodo := dPeriodo;
    Result.Importe := ImporteValeCarnet(nPuntos, ARegla.EurosPorPunto);
    Result.Saldo := Result.Importe;
    Result.Familias := ARegla.FamiliasCanje;
    Result.Codigo := 'VCV-' + TGUID.NewGuid.ToString.Replace('-', '').
      Replace('{', '').Replace('}', '');
    Q.Close;
    Q.SQL.Text := 'INSERT INTO fza_caja_carnet_vales ' +
      '(CODIGO_CAVAL,CODIGO_EMP_CAVAL,CODIGO_CLI_CAVAL,PERIODO_CAVAL,' +
      'MODO_CAVAL,PUNTOS_CAVAL,IMPORTE_CAVAL,SALDO_CAVAL,FAMILIAS_CAVAL) ' +
      'VALUES (:codigo,:emp,:cli,:mes,:modo,:puntos,:importe,' +
      ':importe,:familias)';
    Q.ParamByName('codigo').AsString := Result.Codigo;
    Q.ParamByName('emp').AsString := AEmpresa;
    Q.ParamByName('cli').AsString := ACliente;
    Q.ParamByName('mes').AsDate := dPeriodo;
    Q.ParamByName('modo').AsString := ARegla.Modo;
    Q.ParamByName('puntos').AsCurrency := nPuntos;
    Q.ParamByName('importe').AsCurrency := Result.Importe;
    Q.ParamByName('familias').AsMemo := Result.Familias;
    Q.Execute;

    Q.SQL.Text := 'UPDATE fza_caja_carnet_puntos SET ' +
      'CANTIDAD_EMISION_CAPUN=CANTIDAD_DEVUELTA_CAPUN, ' +
      'CODIGO_CAVAL_CAPUN=:codigo,IMPORTE_VALE_CAPUN=:importe WHERE ' +
      cClavePuntos;
    nAcumulado := 0;
    nAnterior := 0;
    for rLinea in aLineas do
    begin
      nAcumulado := nAcumulado + rLinea.Puntos;
      Q.ParamByName('importe').AsCurrency :=
        ImporteValeCarnet(nAcumulado, ARegla.EurosPorPunto) - nAnterior;
      nAnterior := ImporteValeCarnet(nAcumulado, ARegla.EurosPorPunto);
      Q.ParamByName('codigo').AsString := Result.Codigo;
      ClaveDocumento(Q, AEmpresa, rLinea.Serie, rLinea.Numero);
      Q.ParamByName('linea').AsString := rLinea.Linea;
      Q.Execute;
    end;
  finally
    Q.Free;
  end;
end;

procedure CompletarValeImpreso(AConexion: TUniConnection;
  const AEmpresa: string; var AVale: TValeCarnetCliente);
var
  Q: TUniQuery;
  Codigo, Nombre: string;
  Familias: TDictionary<string, string>;
begin
  // La fecha de emisión no es el límite del período de acumulación.
  Q := Consulta(AConexion, 'SELECT V.CODIGO_CLI_CAVAL, V.INSTANTE_ALTA, ' +
    'COALESCE(NULLIF(TRIM(A.NOMBRE_ALM_ALM), ''''), F.CODIGO_ALM_FAC) ' +
    'FROM fza_caja_carnet_vales V ' +
    'LEFT JOIN fza_caja_carnet_documentos D ' +
    'ON D.CODIGO_EMP_CADOC=V.CODIGO_EMP_CAVAL ' +
    'AND D.VALE_EMITIDO_CADOC=V.CODIGO_CAVAL ' +
    'LEFT JOIN fza_facturas F ON F.CODIGO_EMP_FAC=D.CODIGO_EMP_CADOC ' +
    'AND F.SERIE_FAC=D.SERIE_FAC_CADOC ' +
    'AND F.NUMERO_FAC=D.NUMERO_FAC_CADOC ' +
    'LEFT JOIN fza_almacenes A ON A.CODIGO_ALM_ALM=F.CODIGO_ALM_FAC ' +
    'WHERE V.CODIGO_CAVAL=:codigo AND V.CODIGO_EMP_CAVAL=:emp');
  try
    Q.ParamByName('codigo').AsString := AVale.Codigo;
    Q.ParamByName('emp').AsString := AEmpresa;
    Q.Open;
    if not Q.IsEmpty then
    begin
      AVale.Cliente := Q.Fields[0].AsString;
      AVale.FechaEmision := Q.Fields[1].AsDateTime;
      AVale.Tienda := Q.Fields[2].AsString;
      if AVale.Tienda = '' then
        AVale.Tienda := 'Empresa ' + AEmpresa + ' (sin tienda asociada)';
    end;
    Q.Close;
    // Una sola lectura, conservando el orden y los códigos ya dados de baja.
    Q.SQL.Text := 'SELECT CODIGO_FAM_FAM, ' +
      'COALESCE(NULLIF(TRIM(NOMBRE_FAM_FAM), ''''), DESCRIPCION_FAM) ' +
      'FROM fza_articulos_familias ' +
      'WHERE FIND_IN_SET(CODIGO_FAM_FAM, :familias)>0';
    Q.ParamByName('familias').AsMemo :=
      StringReplace(AVale.Familias, ', ', ',', [rfReplaceAll]);
    Q.Open;
    Familias := TDictionary<string, string>.Create;
    try
      while not Q.Eof do
      begin
        Familias.AddOrSetValue(UpperCase(Trim(Q.Fields[0].AsString)),
          Trim(Q.Fields[1].AsString));
        Q.Next;
      end;
      for Codigo in AVale.Familias.Split([',']) do
      begin
        if not Familias.TryGetValue(UpperCase(Trim(Codigo)), Nombre) or
           (Nombre = '') then
          Nombre := Trim(Codigo);
        if AVale.NombresFamilias <> '' then
          AVale.NombresFamilias := AVale.NombresFamilias + ', ';
        AVale.NombresFamilias := AVale.NombresFamilias + Nombre;
      end;
    finally
      Familias.Free;
    end;
  finally
    Q.Free;
  end;
end;

function SolicitarValeCarnet(AConexion: TUniConnection;
  const AEmpresa, ACliente: string;
  ASoloConsultar: Boolean): TValeCarnetCliente;
begin
  AConexion.StartTransaction;
  try
    BloquearCliente(AConexion, ACliente);
    if CarnetDeCliente(AConexion, ACliente) = '' then
      raise EValidacionBBDD.Create('El cliente no dispone de carnet.');
    Result := LiquidarCarnet(AConexion, AEmpresa, ACliente,
      FechaServidorCarnet(AConexion), LeerReglaCarnet(AConexion, AEmpresa),
      True);
    if Result.Codigo <> '' then
      CompletarValeImpreso(AConexion, AEmpresa, Result);
    if ASoloConsultar then
      AConexion.Rollback
    else
      AConexion.Commit;
  except
    AConexion.Rollback;
    raise;
  end;
end;

function EsLineaCompraCarnet(ALineas: TDataSet): Boolean;
var
  oAccion: TField;
begin
  oAccion := ALineas.FindField('ACCION_DEPOSITO');
  Result := (ALineas.FieldByName(fcant).AsFloat > 0) and
    (ALineas.FieldByName(ftotciva).AsCurrency > 0) and
    (Trim(ALineas.FieldByName('VIENE_DE_DEPOSITO').AsString) = '') and
    (not Assigned(oAccion) or not MatchText(oAccion.AsString,
      ['NUEVO_DEP', 'AUMENTAR_DEP']));
end;

function HayCompraCarnet(ALineas: TDataSet): Boolean;
var
  oPosicion: TBookmark;
begin
  Result := False;
  oPosicion := ALineas.GetBookmark;
  ALineas.DisableControls;
  try
    ALineas.First;
    while not Result and not ALineas.Eof do
    begin
      Result := EsLineaCompraCarnet(ALineas);
      ALineas.Next;
    end;
  finally
    if ALineas.BookmarkValid(oPosicion) then
      ALineas.GotoBookmark(oPosicion);
    ALineas.FreeBookmark(oPosicion);
    ALineas.EnableControls;
  end;
end;

procedure ReducirPrecioCarnet(ALineas: TDataSet; AImporte: Currency);
var
  nCantidad: Double;
  nTotal, nPrecio, nObtenido: Currency;
begin
  if AImporte > 0 then
  begin
    nCantidad := Abs(ALineas.FieldByName(fcant).AsFloat);
    nTotal := RedondearDecimales(nCantidad *
      ALineas.FieldByName(fpreciva).AsCurrency, 2) - AImporte;
    nPrecio := nTotal / nCantidad;
    // FZ-ISSUE-1916: se compara como Currency. Un Double con céntimos no
    // coincide con el mismo importe en Currency.
    nObtenido := RedondearDecimales(nPrecio * nCantidad, 2);
    if (nTotal < 0) or (nObtenido <> nTotal) then
      raise EValidacionBBDD.Create(
        'No se puede repartir el importe del carnet en esta línea.');
    ALineas.Edit;
    AplicarPrecioRepartido(ALineas, nPrecio);
    nObtenido := RedondearDecimales(
      Abs(ALineas.FieldByName(ftotciva).AsCurrency), 2);
    if nObtenido <> nTotal then
      raise EValidacionBBDD.Create(
        'El importe final del carnet difiere del calculado para esta línea.');
    ALineas.Post;
  end;
end;

function PrepararCanjeCarnet(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, ACliente, ACodigo: string;
  out AImporte: Currency): TResultadoCanjeCarnet;
var
  Q: TUniQuery;
  rVale: TValeCarnetCliente;
  oPosicion: TBookmark;
  nDisponible, nLinea, nAplicar: Currency;
begin
  AImporte := 0;
  Result := rccValeNoDisponible;
  Q := Consulta(AConexion, cBuscarVale + 'WHERE ' + cClaveVale +
    ' AND CODIGO_CLI_CAVAL=:cli');
  try
    Q.ParamByName('codigo').AsString := UpperCase(Trim(ACodigo));
    Q.ParamByName('emp').AsString := AEmpresa;
    Q.ParamByName('cli').AsString := ACliente;
    Q.Open;
    if Q.IsEmpty then
      Exit;
    if not Q.FieldByName('INSTANTE_ANULACION_CAVAL').IsNull then
      Exit(rccValeAnulado);
    rVale := ValeActual(Q);
    if rVale.Saldo <= 0 then
      Exit(rccValeCanjeado);
  finally
    Q.Free;
  end;
  Result := rccSinFamilias;
  nDisponible := rVale.Saldo;
  oPosicion := ALineas.GetBookmark;
  ALineas.DisableControls;
  try
    ALineas.First;
    while not ALineas.Eof and (nDisponible > 0) do
    begin
      if EsLineaCompraCarnet(ALineas) and FamiliaCarnetIncluida(
        ALineas.FieldByName(fcodfam).AsString,
           rVale.Familias) then
      begin
        Result := rccSinImporte;
        nLinea := RedondearDecimales(ALineas.FieldByName(fcant).AsCurrency *
          ALineas.FieldByName(fpreciva).AsCurrency, 2);
        nAplicar := Min(nLinea, nDisponible);
        if nAplicar > 0 then
        begin
          ReducirPrecioCarnet(ALineas, nAplicar);
          nDisponible := nDisponible - nAplicar;
          AImporte := AImporte + nAplicar;
        end;
      end;
      ALineas.Next;
    end;
    if AImporte > 0 then
      Result := rccAplicado;
  finally
    if ALineas.BookmarkValid(oPosicion) then
      ALineas.GotoBookmark(oPosicion);
    ALineas.FreeBookmark(oPosicion);
    ALineas.EnableControls;
  end;
end;

procedure ValidarValeCarnetAnulable(AConexion: TUniConnection;
  const AEmpresa, ACodigo: string);
var
  Q: TUniQuery;
  sSql: string;
begin
  sSql := cBuscarVale + 'WHERE ' + cClaveVale;
  if AConexion.InTransaction then
    sSql := sSql + ' FOR UPDATE';
  Q := Consulta(AConexion, sSql);
  try
    Q.ParamByName('codigo').AsString := UpperCase(Trim(ACodigo));
    Q.ParamByName('emp').AsString := AEmpresa;
    Q.Open;
    if Q.IsEmpty then
      raise EValidacionBBDD.Create(TextoConsultoria(
        'No existe un vale del carnet con ese código en esta empresa.'));
    if not Q.FieldByName('INSTANTE_ANULACION_CAVAL').IsNull then
      raise EValidacionBBDD.Create(TextoConsultoria(
        AvisoEstadoValeCarnet(rccValeAnulado)));
    if (Q.FieldByName('SALDO_CAVAL').AsCurrency <= 0) or
       (Q.FieldByName('SALDO_CAVAL').AsCurrency <
        Q.FieldByName('IMPORTE_CAVAL').AsCurrency) then
      raise EValidacionBBDD.Create(TextoConsultoria(
        AvisoEstadoValeCarnet(rccValeCanjeado)));
  finally
    Q.Free;
  end;
end;

procedure AnularValeCarnetManual(AConexion: TUniConnection;
  const AEmpresa, ACodigo, AMotivo, AUsuario: string);
var
  Q: TUniQuery;
begin
  if not EsCodigoValeCarnet(ACodigo) or (Trim(AEmpresa) = '') or
     (Trim(AMotivo) = '') or (Length(Trim(AMotivo)) > 255) or
     (Trim(AUsuario) = '') then
    raise EValidacionBBDD.Create(TextoConsultoria(
      'Indique el código del vale y un motivo de hasta 255 caracteres.'));
  Q := Consulta(AConexion, 'UPDATE fza_caja_carnet_vales ' +
    'SET INSTANTE_ANULACION_CAVAL=NOW(), MOTIVO_ANULACION_CAVAL=:motivo, ' +
    'USUARIO_ANULACION_CAVAL=:usuario WHERE ' + cClaveVale +
    ' AND INSTANTE_ANULACION_CAVAL IS NULL ' +
    'AND SALDO_CAVAL=IMPORTE_CAVAL AND SALDO_CAVAL>0');
  try
    Q.ParamByName('codigo').AsString := UpperCase(Trim(ACodigo));
    Q.ParamByName('emp').AsString := AEmpresa;
    Q.ParamByName('motivo').AsString := Trim(AMotivo);
    Q.ParamByName('usuario').AsString := AUsuario;
    Q.Execute;
    if Q.RowsAffected <> 1 then
    begin
      ValidarValeCarnetAnulable(AConexion, AEmpresa, ACodigo);
      raise EValidacionBBDD.Create(TextoConsultoria(
        'No se ha podido anular el vale del carnet.'));
    end;
  finally
    Q.Free;
  end;
end;

function PrepararDevolucionCarnet(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, ASerie, ANumero: string): TArray<TAjusteDevolucionCarnet>;
var
  Q: TUniQuery;
  oPosicion: TBookmark;
  rAjuste, rAnterior: TAjusteDevolucionCarnet;
  nComprada, nBase, nBruto: Double;
begin
  Result := nil;
  if (ASerie = '') or (ANumero = '') then
    Exit;
  Q := Consulta(AConexion, 'SELECT 1 FROM fza_caja_carnet_puntos ' +
    'WHERE CODIGO_EMP_CAPUN=:emp AND SERIE_FAC_CAPUN=:serie ' +
    'AND NUMERO_FAC_CAPUN=:numero LIMIT 1');
  try
    ClaveDocumento(Q, AEmpresa, ASerie, ANumero);
    Q.Open;
    if Q.IsEmpty then
    begin
      FreeAndNil(Q);
      Exit;
    end;
    Q.Close;
    Q.SQL.Text := 'SELECT CANTIDAD_CAPUN,CANTIDAD_DEVUELTA_CAPUN,' +
      'CANTIDAD_EMISION_CAPUN,PUNTOS_CAPUN,CODIGO_CAVAL_CAPUN,' +
      'IMPORTE_VALE_CAPUN,CODIGO_CLI_CAPUN ' +
      'FROM fza_caja_carnet_puntos WHERE ' + cClavePuntos;
  except
    Q.Free;
    raise;
  end;
  oPosicion := ALineas.GetBookmark;
  ALineas.DisableControls;
  try
    ALineas.First;
    while not ALineas.Eof do
    begin
      rAjuste := Default(TAjusteDevolucionCarnet);
      rAjuste.Cantidad := -ALineas.FieldByName(fcant).AsFloat;
      rAjuste.LineaOrigen := Trim(ALineas.FieldByName(
        CAMPO_LINEA_ORIGEN_DEVOLUCION).AsString);
      if (rAjuste.Cantidad > 0) and (rAjuste.LineaOrigen = '') then
        raise EValidacionBBDD.Create(
          'Selecciona la línea del ticket original para devolver el artículo.');
      if rAjuste.Cantidad > 0 then
      begin
        Q.Close;
        ClaveDocumento(Q, AEmpresa, ASerie, ANumero);
        Q.ParamByName('linea').AsString := rAjuste.LineaOrigen;
        Q.Open;
        if not Q.IsEmpty then
        begin
          rAjuste.EmpresaOrigen := AEmpresa;
          rAjuste.SerieOrigen := ASerie;
          rAjuste.NumeroOrigen := ANumero;
          rAjuste.ClienteOrigen := Q.Fields[6].AsString;
          nComprada := Q.Fields[0].AsFloat;
          rAjuste.CantidadAnterior := Q.Fields[1].AsFloat;
          for rAnterior in Result do
            if rAnterior.LineaOrigen = rAjuste.LineaOrigen then
              rAjuste.CantidadAnterior :=
                rAjuste.CantidadAnterior + rAnterior.Cantidad;
          if rAjuste.CantidadAnterior + rAjuste.Cantidad > nComprada + 0.0000005
          then
            raise EValidacionBBDD.Create(
              'La cantidad devuelta supera la compra asociada al carnet.');
          rAjuste.Vale := Q.Fields[4].AsString;
          if rAjuste.Vale = '' then
            rAjuste.Puntos := -DiferenciaProporcionalCarnet(
              Q.Fields[3].AsCurrency, nComprada, rAjuste.CantidadAnterior,
              rAjuste.CantidadAnterior + rAjuste.Cantidad, 4)
          else
          begin
            nBase := Q.Fields[2].AsFloat;
            rAjuste.Importe := DiferenciaProporcionalCarnet(
              Q.Fields[5].AsCurrency, nComprada - nBase,
              rAjuste.CantidadAnterior - nBase,
              rAjuste.CantidadAnterior - nBase + rAjuste.Cantidad, 2);
            nBruto := RedondearDecimales(rAjuste.Cantidad *
              ALineas.FieldByName(fpreciva).AsCurrency, 2);
            rAjuste.Importe := Min(rAjuste.Importe, nBruto);
            ReducirPrecioCarnet(ALineas, rAjuste.Importe);
          end;
          Result := Result + [rAjuste];
        end;
      end;
      ALineas.Next;
    end;
  finally
    if ALineas.BookmarkValid(oPosicion) then
      ALineas.GotoBookmark(oPosicion);
    ALineas.FreeBookmark(oPosicion);
    ALineas.EnableControls;
    Q.Free;
  end;
end;

function RegistrarPuntosCarnet(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, ASerie, ANumero, ACliente: string; AFecha: TDateTime;
  const ARegla: TReglaCarnetCliente): Currency;
var
  Q: TUniQuery;
  oPosicion: TBookmark;
  nPuntos: Currency;
begin
  Result := 0;
  Q := Consulta(AConexion, 'INSERT INTO fza_caja_carnet_puntos ' +
    '(CODIGO_EMP_CAPUN,SERIE_FAC_CAPUN,NUMERO_FAC_CAPUN,LINEA_FAC_CAPUN,' +
    'CODIGO_CLI_CAPUN,FECHA_CAPUN,CANTIDAD_CAPUN,PUNTOS_CAPUN) ' +
    'VALUES (:emp,:serie,:numero,:linea,:cli,:mes,:cantidad,:puntos)');
  oPosicion := ALineas.GetBookmark;
  ALineas.DisableControls;
  try
    ClaveDocumento(Q, AEmpresa, ASerie, ANumero);
    Q.ParamByName('cli').AsString := ACliente;
    Q.ParamByName('mes').AsDate := AFecha;
    ALineas.First;
    while not ALineas.Eof do
    begin
      if EsLineaCompraCarnet(ALineas) and FamiliaCarnetIncluida(
        ALineas.FieldByName(fcodfam).AsString,
           ARegla.FamiliasCompra) then
      begin
        nPuntos := RedondearDecimales(ALineas.FieldByName(ftotciva).AsCurrency *
          ARegla.PuntosPorEuro, 4);
        if nPuntos > 0 then
        begin
          Q.ParamByName('linea').AsString :=
            ALineas.FieldByName(fnrolin).AsString;
          Q.ParamByName('cantidad').AsFloat :=
            ALineas.FieldByName(fcant).AsFloat;
          Q.ParamByName('puntos').AsCurrency := nPuntos;
          Q.Execute;
          Result := Result + nPuntos;
        end;
      end;
      ALineas.Next;
    end;
  finally
    if ALineas.BookmarkValid(oPosicion) then
      ALineas.GotoBookmark(oPosicion);
    ALineas.FreeBookmark(oPosicion);
    ALineas.EnableControls;
    Q.Free;
  end;
end;

procedure RegistrarCarnetVenta(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, ASerie, ANumero: string; const ADatos: TDatosCarnetCaja);
var
  Q: TUniQuery;
  rAjuste, rOrigen: TAjusteDevolucionCarnet;
  rRegla: TReglaCarnetCliente;
  rResumen: TResumenCarnetTicket;
  dFecha: TDateTime;
begin
  if (ADatos.Cliente = '') and (Length(ADatos.Ajustes) = 0) then
    Exit;
  if not AConexion.InTransaction or (ASerie = '') or (ANumero = '') then
    raise EInvalidOpException.Create(
      'Falta el documento para registrar el carnet.');
  rResumen := Default(TResumenCarnetTicket);
  if Length(ADatos.Ajustes) > 0 then
  begin
    rOrigen := ADatos.Ajustes[0];
    BloquearCliente(AConexion, rOrigen.ClienteOrigen, False);
  end;
  Q := Consulta(AConexion, 'UPDATE fza_caja_carnet_puntos SET ' +
    'CANTIDAD_DEVUELTA_CAPUN=CANTIDAD_DEVUELTA_CAPUN+' +
    'CAST(:uds AS DECIMAL(19,6)) WHERE ' + cClavePuntos +
    ' AND CANTIDAD_DEVUELTA_CAPUN=CAST(:anterior AS DECIMAL(19,6)) ' +
    'AND COALESCE(CODIGO_CAVAL_CAPUN,'''')=:vale ' +
    'AND CANTIDAD_DEVUELTA_CAPUN+CAST(:uds AS DECIMAL(19,6))<=CANTIDAD_CAPUN');
  try
    for rAjuste in ADatos.Ajustes do
    begin
      ClaveDocumento(Q, rAjuste.EmpresaOrigen, rAjuste.SerieOrigen,
        rAjuste.NumeroOrigen);
      Q.ParamByName('linea').AsString := rAjuste.LineaOrigen;
      Q.ParamByName('uds').AsFloat := rAjuste.Cantidad;
      Q.ParamByName('anterior').AsFloat := rAjuste.CantidadAnterior;
      Q.ParamByName('vale').AsString := rAjuste.Vale;
      Q.Execute;
      if Q.RowsAffected <> 1 then
        raise EValidacionBBDD.Create(
          'Han cambiado los puntos del ticket original. ' +
          'Vuelve a abrir el cobro.');
      rResumen.AjusteDevolucion := rResumen.AjusteDevolucion + rAjuste.Importe;
      rResumen.Puntos := rResumen.Puntos + rAjuste.Puntos;
    end;
    if Length(ADatos.Ajustes) > 0 then
    begin
      rResumen.SaldoPuntos := SaldoPendienteCarnet(
        AConexion, rOrigen.EmpresaOrigen, rOrigen.ClienteOrigen);
      rResumen.TieneSaldoPuntos := True;
    end;
    if ADatos.Cliente <> '' then
    begin
      BloquearCliente(AConexion, ADatos.Cliente);
      if ADatos.ImporteCanje > 0 then
      begin
        Q.SQL.Text := 'UPDATE fza_caja_carnet_vales ' +
          'SET SALDO_CAVAL=SALDO_CAVAL-:importe WHERE ' + cClaveVale +
          ' AND CODIGO_CLI_CAVAL=:cli AND SALDO_CAVAL>=:importe ' +
          'AND INSTANTE_ANULACION_CAVAL IS NULL';
        Q.ParamByName('codigo').AsString := UpperCase(Trim(ADatos.ValeCanje));
        Q.ParamByName('emp').AsString := AEmpresa;
        Q.ParamByName('cli').AsString := ADatos.Cliente;
        Q.ParamByName('importe').AsCurrency := ADatos.ImporteCanje;
        Q.Execute;
        if Q.RowsAffected <> 1 then
        begin
          Q.SQL.Text := 'SELECT INSTANTE_ANULACION_CAVAL ' +
            'FROM fza_caja_carnet_vales WHERE ' + cClaveVale +
            ' AND CODIGO_CLI_CAVAL=:cli FOR UPDATE';
          Q.ParamByName('codigo').AsString := UpperCase(Trim(ADatos.ValeCanje));
          Q.ParamByName('emp').AsString := AEmpresa;
          Q.ParamByName('cli').AsString := ADatos.Cliente;
          Q.Open;
          if not Q.IsEmpty and not Q.Fields[0].IsNull then
            raise EValidacionBBDD.Create(TextoConsultoria(
              AvisoEstadoValeCarnet(rccValeAnulado)));
          raise EValidacionBBDD.Create(
            'El saldo del vale ha cambiado. Vuelve a abrir el cobro.');
        end;
      end;
      rRegla := LeerReglaCarnet(AConexion, AEmpresa);
      if rRegla.Activa then
      begin
        dFecha := FechaServidorCarnet(AConexion);
        rResumen.Puntos := rResumen.Puntos + RegistrarPuntosCarnet(
          AConexion, ALineas, AEmpresa, ASerie, ANumero, ADatos.Cliente,
          dFecha, rRegla);
        rResumen.Emitido := LiquidarCarnet(
          AConexion, AEmpresa, ADatos.Cliente, dFecha, rRegla, False);
        rResumen.SaldoPuntos := SaldoPendienteCarnet(
          AConexion, AEmpresa, ADatos.Cliente);
        rResumen.TieneSaldoPuntos := True;
      end;
    end;
    if (rResumen.Puntos <> 0) or (rResumen.AjusteDevolucion <> 0) or
       (ADatos.ImporteCanje <> 0) or (rResumen.Emitido.Codigo <> '') or
       rResumen.TieneSaldoPuntos then
    begin
      Q.SQL.Text := 'INSERT INTO fza_caja_carnet_documentos ' +
        '(CODIGO_EMP_CADOC,SERIE_FAC_CADOC,NUMERO_FAC_CADOC,PUNTOS_CADOC,' +
        'AJUSTE_DEVOLUCION_CADOC,VALE_EMITIDO_CADOC,VALE_CANJEADO_CADOC,' +
        'IMPORTE_CANJEADO_CADOC,SALDO_PUNTOS_CADOC) VALUES ' +
        '(:emp,:serie,:numero,:puntos,:ajuste,NULLIF(:emitido,''''),' +
        'NULLIF(:canjeado,''''),:canje,:saldoPuntos)';
      ClaveDocumento(Q, AEmpresa, ASerie, ANumero);
      Q.ParamByName('puntos').AsCurrency := rResumen.Puntos;
      Q.ParamByName('ajuste').AsCurrency := rResumen.AjusteDevolucion;
      Q.ParamByName('emitido').AsString := rResumen.Emitido.Codigo;
      Q.ParamByName('canjeado').AsString := ADatos.ValeCanje;
      Q.ParamByName('canje').AsCurrency := ADatos.ImporteCanje;
      Q.ParamByName('saldoPuntos').DataType := ftCurrency;
      if rResumen.TieneSaldoPuntos then
        Q.ParamByName('saldoPuntos').AsCurrency := rResumen.SaldoPuntos
      else
        Q.ParamByName('saldoPuntos').Clear;
      Q.Execute;
    end;
  finally
    Q.Free;
  end;
end;

function LeerCarnetTicket(AConexion: TUniConnection;
  const AEmpresa, ASerie, ANumero: string): TResumenCarnetTicket;
var
  Q: TUniQuery;
  sVale: string;
begin
  Result := Default(TResumenCarnetTicket);
  if (ASerie = '') or (ANumero = '') then
    Exit;
  Q := Consulta(AConexion, 'SELECT PUNTOS_CADOC,AJUSTE_DEVOLUCION_CADOC,' +
    'IMPORTE_CANJEADO_CADOC,VALE_EMITIDO_CADOC,SALDO_PUNTOS_CADOC ' +
    'FROM fza_caja_carnet_documentos ' +
    'WHERE CODIGO_EMP_CADOC=:emp AND SERIE_FAC_CADOC=:serie ' +
    'AND NUMERO_FAC_CADOC=:numero');
  try
    ClaveDocumento(Q, AEmpresa, ASerie, ANumero);
    Q.Open;
    if not Q.IsEmpty then
    begin
      Result.Puntos := Q.Fields[0].AsCurrency;
      Result.AjusteDevolucion := Q.Fields[1].AsCurrency;
      Result.ImporteCanje := Q.Fields[2].AsCurrency;
      sVale := Q.Fields[3].AsString;
      Result.TieneSaldoPuntos := not Q.Fields[4].IsNull;
      if Result.TieneSaldoPuntos then
        Result.SaldoPuntos := Q.Fields[4].AsCurrency;
      if sVale <> '' then
      begin
        Q.Close;
        Q.SQL.Text := cBuscarVale + 'WHERE ' + cClaveVale;
        Q.ParamByName('codigo').AsString := sVale;
        Q.ParamByName('emp').AsString := AEmpresa;
        Q.Open;
        Result.Emitido := ValeActual(Q);
        Q.Close;
        if Result.Emitido.Codigo <> '' then
          CompletarValeImpreso(AConexion, AEmpresa, Result.Emitido);
      end;
    end;
  finally
    Q.Free;
  end;
end;

end.
