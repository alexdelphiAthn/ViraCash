{******************************************************************************}
{                                                                              }
{  Modulo:       UniDataFaseCobroRepositorio                                   }
{    Tipo:       Adaptador UniDAC                                              }
{ Version:       1.0.0                                                         }
{   Fecha:       02/08/2026                                                    }
{   Autor:       ViraCash                                                      }
{                                                                              }
{  Descripcion:                                                                }
{    Consultas UniDAC utilizadas durante la fase de cobro.                     }
{******************************************************************************}
unit UniDataFaseCobroRepositorio;

interface

uses
  Uni, inLibFaseCobroPersistenciaIntf;

function CrearRepositorioFaseCobroUniDAC(
  AConexion: TUniConnection
): IRepositorioFaseCobro;

// Expresiones SQL internas de ubicación. Subtipo y fecha van parametrizados.
function FiltroSerieFacturaCaja(
  const AEmpresaSql, AAlmacenSql, ACajaSql: string): string;

function FiltroAmbitoCanjeVale(
  const ARestriccion: TRestriccionCanjeVale): string;
procedure AsignarAmbitoCanjeVale(AConsulta: TUniQuery;
  const ARestriccion: TRestriccionCanjeVale);

function ValidarAlmacenDepositoCredito(AConexion: TUniConnection;
  const AEmpresa, AAlmacenOrigen: string; out AMensaje: string): Boolean;

procedure AsegurarSerieFacturaCaja(AConexion: TUniConnection;
  const AEmpresa, AAlmacen, ACaja, ASerie, ASubtipo, AUsuario: string;
  AFecha: TDateTime; AExigirExistente: Boolean = False);

// FZ-ISSUE-1021: cobros netos (entregado - cambio) de la venta VE de un
// ticket, como «Forma importe» separados por «; ». Vacío si no hay cobros.
function ResumenCobrosTicketCaja(AConexion: TUniConnection;
  const ASerie, ANumero: string; out ATotal: Currency): string;
function TieneRectificativaDiferenciasVigenteCaja(AConexion: TUniConnection;
  const ASerie, ANumero: string): Boolean;

implementation

uses
  System.SysUtils, System.DateUtils, System.StrUtils, Data.DB,
  inLibSerieTokenizada, UniDataValoresAutomaticosRepositorio,
  UniDataAlmacenesEmpresaRepositorio, inLibAlmacenesEmpresaPersistenciaIntf,
  inLibMsgCaja, inLibErroresBBDD, UniDataRectificativasSql;

function FiltroAmbitoCanjeVale(
  const ARestriccion: TRestriccionCanjeVale): string;
begin
  if Trim(ARestriccion.Empresa) = '' then
    raise EValidacionBBDD.Create(SErrorUbicacionCanjeValeNoConfigurada);
  // GRUPO: sin filtro de empresa emisora (FZ-ISSUE-1025).
  Result := '';
  if ARestriccion.Ambito <> acvGrupo then
    Result := ' AND CODIGO_EMP_EMI_VL = :EMP_CANJE';
  if ARestriccion.Ambito in [acvAlmacen, acvCaja] then
  begin
    Result := Result + ' AND CODIGO_ALM_EMI_VL = :ALM_CANJE';
    if ARestriccion.Ambito = acvCaja then
      Result := Result + ' AND CODIGO_CAJA_EMI_VL = :CAJA_CANJE';
  end;
end;

procedure AsignarAmbitoCanjeVale(AConsulta: TUniQuery;
  const ARestriccion: TRestriccionCanjeVale);
begin
  if ARestriccion.Ambito <> acvGrupo then
    AConsulta.ParamByName('EMP_CANJE').AsString :=
      Trim(ARestriccion.Empresa);
  if ARestriccion.Ambito in [acvAlmacen, acvCaja] then
  begin
    AConsulta.ParamByName('ALM_CANJE').AsString := ARestriccion.Almacen;
    if ARestriccion.Ambito = acvCaja then
      AConsulta.ParamByName('CAJA_CANJE').AsString := ARestriccion.Caja;
  end;
end;

function ValidarAlmacenDepositoCredito(AConexion: TUniConnection;
  const AEmpresa, AAlmacenOrigen: string; out AMensaje: string): Boolean;
var
  Repositorio: IRepositorioAlmacenesEmpresa;
begin
  Repositorio := TRepositorioAlmacenesEmpresaUniDAC.Create(AConexion);
  Result := Repositorio.ObtenerAlmacenDepositoEmpresa(
    AEmpresa, AAlmacenOrigen) <> '';
  AMensaje := '';
  if not Result then
    AMensaje := Format(SErrorCreditoSinAlmacenDeposito,
      [AEmpresa, AAlmacenOrigen]);
end;

const
  SQL_INICIO_CONTADOR_CAJA =
    'SELECT COALESCE(MAX(CAST(NUMERO_FAC AS UNSIGNED)), 0) + 1 AS INICIO ' +
    'FROM fza_facturas WHERE CODIGO_EMP_FAC = :EMP AND SERIE_FAC = :SERIE';
  SQL_ASEGURAR_CONTADOR_CAJA =
    'INSERT INTO fza_contadores (TIPO_DOC_CON, EMPRESA_CON, SERIE_CON, ' +
    'CON, NUM_DIGITOS_CON, ESACTIVO_CON, DEFAULT_CON, INSTANTE_ALTA, ' +
    'USUARIO_ALTA, USUARIO_MODIF) ' +
    'VALUES (''FC'', :EMP, :SERIE, :INICIO, ' +
    '6, ''S'', ''N'', NOW(), :USUARIO, :USUARIO) ' +
    'ON DUPLICATE KEY UPDATE CON = fza_contadores.CON';
  SQL_BUSCAR_SERIE_CAJA =
    'SELECT CODIGO_SERIE_EMPSER FROM fza_empresas_series ' +
    'WHERE CODIGO_EMP_EMPSER = :EMP AND EMPSER = :SERIE ' +
    'AND TIPO_DOC_EMPSER = ''FC'' AND SUBTIPO_EMPSER = :SUBTIPO ' +
    'AND (CODIGO_ALM_EMPSER = :ALM OR ' +
    'COALESCE(CODIGO_ALM_EMPSER, '''') = '''') ' +
    'AND (CODIGO_CAJA_EMPSER = :CAJA OR ' +
    'COALESCE(CODIGO_CAJA_EMPSER, '''') = '''') ' +
    'AND (FECHA_DESDE_EMPSER IS NULL OR FECHA_DESDE_EMPSER <= :FECHA) ' +
    'AND (FECHA_HASTA_EMPSER IS NULL OR FECHA_HASTA_EMPSER >= :FECHA) ' +
    'LIMIT 1';
  SQL_BLOQUEAR_CONTADOR_SERIES =
    'INSERT INTO fza_contadores (TIPO_DOC_CON, EMPRESA_CON, SERIE_CON, ' +
    'CON, NUM_DIGITOS_CON, ESACTIVO_CON, DEFAULT_CON, INSTANTE_ALTA, ' +
    'USUARIO_ALTA, USUARIO_MODIF) ' +
    'VALUES (''ES'', ''-'', ''-'', 1, 3, ''S'', ''S'', NOW(), ' +
    ':USUARIO, :USUARIO) ' +
    'ON DUPLICATE KEY UPDATE CON = fza_contadores.CON';
  SQL_INSERTAR_SERIE_CAJA =
    'INSERT INTO fza_empresas_series (CODIGO_SERIE_EMPSER, ' +
    'CODIGO_EMP_EMPSER, CODIGO_ALM_EMPSER, CODIGO_CAJA_EMPSER, EMPSER, ' +
    'TIPO_DOC_EMPSER, SUBTIPO_EMPSER, FECHA_DESDE_EMPSER, ' +
    'FECHA_HASTA_EMPSER, ESDEFECTO_EMPSER, ' +
    'INSTANTE_ALTA, INSTANTE_MODIF, USUARIO_ALTA, USUARIO_MODIF) ' +
    'VALUES (:CODIGO, :EMP, :ALM, :CAJA, :SERIE, ''FC'', :SUBTIPO, ' +
    ':FECHA, :HASTA, :DEFECTO, NOW(), NOW(), :USUARIO, :USUARIO)';

function AmbitoSerieFacturaCaja(
  const AEmpresaSql, AAlmacenSql, ACajaSql: string): string;
begin
  Result :=
    'CODIGO_EMP_EMPSER = ' + AEmpresaSql + ' ' +
    '   AND (CODIGO_ALM_EMPSER = ' + AAlmacenSql + ' ' +
    '        OR IFNULL(CODIGO_ALM_EMPSER, '''') = '''') ' +
    '   AND (CODIGO_CAJA_EMPSER = ' + ACajaSql + ' ' +
    '        OR IFNULL(CODIGO_CAJA_EMPSER, '''') = '''') ' +
    '   AND TIPO_DOC_EMPSER = ''FC'' ' +
    '   AND SUBTIPO_EMPSER = :SUBTIPO ';
end;

function FiltroSerieFacturaCaja(
  const AEmpresaSql, AAlmacenSql, ACajaSql: string): string;
begin
  Result := AmbitoSerieFacturaCaja(AEmpresaSql, AAlmacenSql, ACajaSql) +
    '   AND (FECHA_DESDE_EMPSER <= :FECHA ' +
    '        OR FECHA_DESDE_EMPSER IS NULL) ' +
    '   AND (FECHA_HASTA_EMPSER >= :FECHA ' +
    '        OR FECHA_HASTA_EMPSER IS NULL) ';
end;

// La fecha selecciona la fila vigente. Una plantilla no cambia la
// numeración de una serie fija, aunque su nombre contenga otro año.
procedure ConsultarSeriesCaja(AConexion: TUniConnection;
  const Solicitud: TSolicitudSeriesFaseCobro;
  out Series: TSeriesFaseCobro; const Elegida: string;
  out Desde, Hasta: TDateTime);
var
  Consulta: TUniQuery;
  Serie, Plantilla: string;
  Vigente, Natural: Boolean;
  Fecha, Inicio, Fin, FinAnterior, InicioSiguiente: TDateTime;
begin
  Fecha := DateOf(Solicitud.Fecha);
  FinAnterior := 0;
  InicioSiguiente := 0;
  Desde := Fecha;
  Hasta := 0;
  Series := nil;
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    Consulta.SQL.Text :=
      'SELECT EMPSER, SERIE_TOKENIZADA_EMPSER, FECHA_DESDE_EMPSER, ' +
      'FECHA_HASTA_EMPSER, ESTOKENS_CALENDARIO_NATURAL_EMP, ' +
      '((FECHA_DESDE_EMPSER IS NULL OR FECHA_DESDE_EMPSER <= :FECHA) ' +
      'AND (FECHA_HASTA_EMPSER IS NULL OR FECHA_HASTA_EMPSER >= :FECHA)) ' +
      'AS VIGENTE FROM fza_empresas_series JOIN fza_empresas ' +
      'ON CODIGO_EMP_EMP = CODIGO_EMP_EMPSER WHERE ' +
      AmbitoSerieFacturaCaja(':EMP', ':ALM', ':CAJA') +
      'ORDER BY VIGENTE DESC, ' +
      '(FECHA_DESDE_EMPSER IS NOT NULL OR FECHA_HASTA_EMPSER ' +
      'IS NOT NULL) DESC, ESDEFECTO_EMPSER DESC, ' +
      '(COALESCE(CODIGO_CAJA_EMPSER, '''') <> '''') DESC, ' +
      '(COALESCE(CODIGO_ALM_EMPSER, '''') <> '''') DESC, ' +
      'CASE WHEN FECHA_HASTA_EMPSER < :FECHA THEN ' +
      'DATEDIFF(:FECHA, FECHA_HASTA_EMPSER) ELSE ' +
      'ABS(DATEDIFF(:FECHA, FECHA_DESDE_EMPSER)) END, ' +
      'EMPSER, CODIGO_SERIE_EMPSER';
    Consulta.ParamByName('EMP').AsString := Solicitud.CodigoEmpresa;
    Consulta.ParamByName('ALM').AsString := Solicitud.CodigoAlmacen;
    Consulta.ParamByName('CAJA').AsString := Solicitud.CodigoCaja;
    Consulta.ParamByName('SUBTIPO').AsString := Solicitud.Subtipo;
    Consulta.ParamByName('FECHA').AsDate := Fecha;
    Consulta.Open;
    while not Consulta.Eof do
    begin
      Vigente := Consulta.FieldByName('VIGENTE').AsInteger <> 0;
      Inicio := Consulta.FieldByName('FECHA_DESDE_EMPSER').AsDateTime;
      Fin := Consulta.FieldByName('FECHA_HASTA_EMPSER').AsDateTime;
      if (Fin < Fecha) and (Fin > FinAnterior) then
        FinAnterior := Fin;
      if (Inicio > Fecha) and
         ((InicioSiguiente = 0) or (Inicio < InicioSiguiente)) then
        InicioSiguiente := Inicio;
      Natural := Consulta.FieldByName(
        'ESTOKENS_CALENDARIO_NATURAL_EMP').AsString = 'S';
      Plantilla := Trim(Consulta.FieldByName(
        'SERIE_TOKENIZADA_EMPSER').AsString);
      Serie := '';
      // Si no hay fila vigente solo se reutiliza el patrón, nunca
      // el número de serie de un periodo caducado o futuro.
      if Natural and EsSerieTokenizadaValida(Plantilla) and
         (Vigente or (Length(Series) = 0)) then
      begin
        Serie := ResolverSerieTokenizada(Plantilla, Fecha);
        if SameText(Serie, Elegida) and (Hasta = 0) then
        begin
          PeriodoSerieTokenizada(Plantilla, Fecha, Desde, Hasta);
          if Vigente then
          begin
            if Inicio > Desde then
              Desde := Inicio;
            if (Fin > 0) and (Fin < Hasta) then
              Hasta := Fin;
          end;
        end;
      end
      else if Vigente then
        Serie := Trim(Consulta.FieldByName('EMPSER').AsString);
      if (Serie <> '') and (Serie <> '-') and not MatchText(Serie, Series) then
        Series := Series + [Serie];
      Consulta.Next;
    end;
    // Un alta por patrón tampoco debe invadir las vigencias vecinas.
    if Hasta > 0 then
    begin
      if FinAnterior >= Desde then
        Desde := FinAnterior + 1;
      if (InicioSiguiente > 0) and (InicioSiguiente <= Hasta) then
        Hasta := InicioSiguiente - 1;
    end;
  finally
    Consulta.Free;
  end;
end;

procedure AsegurarSerieFacturaCaja(AConexion: TUniConnection;
  const AEmpresa, AAlmacen, ACaja, ASerie, ASubtipo, AUsuario: string;
  AFecha: TDateTime; AExigirExistente: Boolean);
var
  Consulta: TUniQuery;
  CodigoSerie: string;
  InicioContador: Int64;
  Solicitud: TSolicitudSeriesFaseCobro;
  Series: TSeriesFaseCobro;
  Desde, Hasta: TDateTime;

  procedure BuscarSerie(ABloquear: Boolean);
  begin
    Consulta.Close;
    Consulta.SQL.Text := SQL_BUSCAR_SERIE_CAJA;
    if ABloquear then
      Consulta.SQL.Add('FOR UPDATE');
    Consulta.ParamByName('EMP').AsString := AEmpresa;
    Consulta.ParamByName('SERIE').AsString := ASerie;
    Consulta.ParamByName('SUBTIPO').AsString := ASubtipo;
    Consulta.ParamByName('ALM').AsString := AAlmacen;
    Consulta.ParamByName('CAJA').AsString := ACaja;
    Consulta.ParamByName('FECHA').AsDateTime := Trunc(AFecha);
    Consulta.Open;
  end;

begin
  if (Trim(ASerie) = '') or (Length(ASerie) > 12) then
    raise Exception.Create(STextoIndiqueUnaSerieDeEntre1YCaja);
  if not AConexion.InTransaction then
    raise Exception.Create(STextoLaSerieRequiereLaTransaccionDeLaCaja);
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    Consulta.SQL.Text := SQL_INICIO_CONTADOR_CAJA;
    Consulta.ParamByName('EMP').AsString := AEmpresa;
    Consulta.ParamByName('SERIE').AsString := ASerie;
    Consulta.Open;
    InicioContador := Consulta.FieldByName('INICIO').AsLargeInt;
    Consulta.Close;
    // El contador ya existente conserva número, actividad y configuración.
    // Su PK serializa las altas simultáneas de la misma empresa/serie.
    Consulta.SQL.Text := SQL_ASEGURAR_CONTADOR_CAJA;
    Consulta.ParamByName('EMP').AsString := AEmpresa;
    Consulta.ParamByName('SERIE').AsString := ASerie;
    Consulta.ParamByName('USUARIO').AsString := AUsuario;
    Consulta.ParamByName('INICIO').AsLargeInt := InicioContador;
    Consulta.Execute;
    BuscarSerie(AExigirExistente);
    if Consulta.IsEmpty then
    begin
      Consulta.Close;
      Solicitud.CodigoEmpresa := AEmpresa;
      Solicitud.CodigoAlmacen := AAlmacen;
      Solicitud.CodigoCaja := ACaja;
      Solicitud.Subtipo := ASubtipo;
      Solicitud.Fecha := AFecha;
      ConsultarSeriesCaja(AConexion, Solicitud, Series, ASerie, Desde, Hasta);
      if AExigirExistente and not MatchText(ASerie, Series) then
        raise EValidacionBBDD.Create(SErrorSerieAuxiliarDevolucionCaja);
      // Exclusivo antes del INSERT IGNORE del generador ES: evita dos
      // bloqueos compartidos que luego intenten ascender a exclusivos.
      Consulta.SQL.Text := SQL_BLOQUEAR_CONTADOR_SERIES;
      Consulta.ParamByName('USUARIO').AsString := AUsuario;
      Consulta.Execute;
      CodigoSerie := ObtenerSiguienteContador(AConexion, 'ES', AUsuario);
      // Bloquear ES antes de leer con bloqueo evita que dos series nuevas
      // retengan huecos de empresas_series mientras esperan el contador.
      BuscarSerie(True);
      if Consulta.IsEmpty then
      begin
        Consulta.Close;
        Consulta.SQL.Text := SQL_INSERTAR_SERIE_CAJA;
        Consulta.ParamByName('CODIGO').AsString := CodigoSerie;
        Consulta.ParamByName('EMP').AsString := AEmpresa;
        Consulta.ParamByName('ALM').AsString := AAlmacen;
        Consulta.ParamByName('CAJA').AsString := ACaja;
        Consulta.ParamByName('SERIE').AsString := ASerie;
        Consulta.ParamByName('SUBTIPO').AsString := ASubtipo;
        Consulta.ParamByName('FECHA').AsDate := Desde;
        Consulta.ParamByName('HASTA').AsDate := Hasta;
        if Hasta = 0 then
          Consulta.ParamByName('HASTA').Clear;
        // La serie concreta no sustituye al patrón por defecto.
        Consulta.ParamByName('DEFECTO').AsString := IfThen(Hasta > 0, 'N', 'S');
        Consulta.ParamByName('USUARIO').AsString := AUsuario;
        Consulta.Execute;
      end;
    end;
  finally
    Consulta.Free;
  end;
end;

type
  TResultadoConsultaFaseCobroUniDAC = class(
    TInterfacedObject,
    IResultadoConsultaFaseCobro)
  private
    FDataSet: TDataSet;
  public
    constructor Create(ADataSet: TDataSet);
    destructor Destroy; override;
    function DataSet: TDataSet;
  end;

  TRepositorioFaseCobroUniDAC = class(
    TInterfacedObject,
    IRepositorioFaseCobro)
  private
    FConexion: TUniConnection;
  public
    constructor Create(AConexion: TUniConnection);
    function ListarSeries(
      const ASolicitud: TSolicitudSeriesFaseCobro
    ): TSeriesFaseCobro;
    function ObtenerResumenNumeracion(
      const ACodigoEmpresa, ASerie: string;
      ANumero: Int64
    ): TResumenNumeracionFaseCobro;
    function ConsultarFormasPago: IResultadoConsultaFaseCobro;
    function ObtenerCliente(
      const ACodigoCliente: string;
      out ACliente: TClienteFaseCobro
    ): Boolean;
    function ExisteValePendiente(
      const ACodigoVale: string;
      const ARestriccion: TRestriccionCanjeVale;
      out AMensaje: string
    ): Boolean;
    function ConsultarValesOrigen(
      const AEmpresa, ASerie, ANumero: string
    ): TValesOrigenFaseCobro;
  end;

constructor TResultadoConsultaFaseCobroUniDAC.Create(ADataSet: TDataSet);
begin
  inherited Create;
  FDataSet := ADataSet;
end;

destructor TResultadoConsultaFaseCobroUniDAC.Destroy;
begin
  FreeAndNil(FDataSet);
  inherited;
end;

function TResultadoConsultaFaseCobroUniDAC.DataSet: TDataSet;
begin
  Result := FDataSet;
end;

constructor TRepositorioFaseCobroUniDAC.Create(AConexion: TUniConnection);
begin
  inherited Create;
  FConexion := AConexion;
end;

function TRepositorioFaseCobroUniDAC.ListarSeries(
  const ASolicitud: TSolicitudSeriesFaseCobro
): TSeriesFaseCobro;
var
  Desde, Hasta: TDateTime;
begin
  ConsultarSeriesCaja(FConexion, ASolicitud, Result, '', Desde, Hasta);
end;

function TRepositorioFaseCobroUniDAC.ObtenerResumenNumeracion(
  const ACodigoEmpresa, ASerie: string;
  ANumero: Int64
): TResumenNumeracionFaseCobro;
var
  oConsulta: TUniQuery;
begin
  Result := Default(TResumenNumeracionFaseCobro);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'SELECT COUNT(*) AS NFILAS, ' +
      '       MIN(CAST(NUMERO_FAC AS UNSIGNED)) AS NMIN, ' +
      '       MAX(CAST(NUMERO_FAC AS UNSIGNED)) AS NMAX, ' +
      '       MAX(LENGTH(NUMERO_FAC)) AS NLEN, ' +
      '       SUM(CASE WHEN CAST(NUMERO_FAC AS UNSIGNED) = :NUMERO ' +
      '                THEN 1 ELSE 0 END) AS NEXISTE ' +
      '  FROM fza_facturas ' +
      ' WHERE CODIGO_EMP_FAC = :EMPRESA ' +
      '   AND SERIE_FAC = :SERIE';
    oConsulta.ParamByName('NUMERO').AsLargeInt := ANumero;
    oConsulta.ParamByName('EMPRESA').AsString := ACodigoEmpresa;
    oConsulta.ParamByName('SERIE').AsString := ASerie;
    oConsulta.Open;
    Result.Filas := oConsulta.FieldByName('NFILAS').AsLargeInt;
    Result.Minimo := oConsulta.FieldByName('NMIN').AsLargeInt;
    Result.Maximo := oConsulta.FieldByName('NMAX').AsLargeInt;
    Result.Longitud := oConsulta.FieldByName('NLEN').AsInteger;
    Result.ExistentesNumero :=
      oConsulta.FieldByName('NEXISTE').AsLargeInt;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioFaseCobroUniDAC.ConsultarFormasPago:
  IResultadoConsultaFaseCobro;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  oConsulta.Connection := FConexion;
  oConsulta.SQL.Text :=
    'SELECT * ' +
    '  FROM fza_caja_formas_pago ' +
    ' WHERE ESACTIVO_FORMA_PAGO_CFP = ''S'' ' +
    ' ORDER BY ORDEN_VISUAL_FORMA_PAGO_CFP';
  oConsulta.Open;
  Result := TResultadoConsultaFaseCobroUniDAC.Create(oConsulta);
end;

function TRepositorioFaseCobroUniDAC.ObtenerCliente(
  const ACodigoCliente: string;
  out ACliente: TClienteFaseCobro
): Boolean;
var
  oConsulta: TUniQuery;
begin
  ACliente := Default(TClienteFaseCobro);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'SELECT RAZON_SOCIAL_CLI, EMAIL_CLI, ' +
      '       ESPERMITE_DEUDA_CLI, ESVARIOS_CLI, ' +
      '       TOTAL_LIMITE_CREDITO_CLI, ' +
      '       TOTAL_DEUDA_CLI ' +
      '  FROM fza_clientes ' +
      ' WHERE CODIGO_CLI_CLI = :CODIGO ' +
      ' LIMIT 1';
    oConsulta.ParamByName('CODIGO').AsString := ACodigoCliente;
    oConsulta.Open;
    Result := not oConsulta.IsEmpty;
    if Result then
    begin
      ACliente.Nombre :=
        oConsulta.FieldByName('RAZON_SOCIAL_CLI').AsString;
      ACliente.Email := oConsulta.FieldByName('EMAIL_CLI').AsString;
      ACliente.PermiteDeuda :=
        oConsulta.FieldByName('ESPERMITE_DEUDA_CLI').AsString = 'S';
      ACliente.EsClienteVarios :=
        oConsulta.FieldByName('ESVARIOS_CLI').AsString = 'S';
      ACliente.LimiteCredito :=
        oConsulta.FieldByName('TOTAL_LIMITE_CREDITO_CLI').AsCurrency;
      ACliente.DeudaActual :=
        oConsulta.FieldByName('TOTAL_DEUDA_CLI').AsCurrency;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioFaseCobroUniDAC.ExisteValePendiente(
  const ACodigoVale: string;
  const ARestriccion: TRestriccionCanjeVale;
  out AMensaje: string
): Boolean;
var
  oConsulta: TUniQuery;
begin
  AMensaje := Format(SErrorValeCanjeNoDisponible, [ACodigoVale]);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'SELECT CODIGO_EMP_EMI_VL, CODIGO_ALM_EMI_VL, ' +
      '       CODIGO_CAJA_EMI_VL FROM fza_caja_vales ' +
      ' WHERE CODIGO_VL = :CODIGO ' +
      '   AND ESTADO_VL = ''PENDIENTE'' ' +
      '   AND (FECHA_CADUCIDAD_VL IS NULL ' +
      '        OR FECHA_CADUCIDAD_VL >= CURDATE()) LIMIT 1';
    oConsulta.ParamByName('CODIGO').AsString := ACodigoVale;
    oConsulta.Open;
    Result := not oConsulta.IsEmpty;
    if Result then
    begin
      Result := ARestriccion.Permite(
        oConsulta.FieldByName('CODIGO_EMP_EMI_VL').AsString,
        oConsulta.FieldByName('CODIGO_ALM_EMI_VL').AsString,
        oConsulta.FieldByName('CODIGO_CAJA_EMI_VL').AsString);
      if not Result then
        AMensaje := ARestriccion.MensajeRechazo(ACodigoVale,
          oConsulta.FieldByName('CODIGO_EMP_EMI_VL').AsString,
          oConsulta.FieldByName('CODIGO_ALM_EMI_VL').AsString,
          oConsulta.FieldByName('CODIGO_CAJA_EMI_VL').AsString);
    end;
    if Result then
      AMensaje := '';
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioFaseCobroUniDAC.ConsultarValesOrigen(
  const AEmpresa, ASerie, ANumero: string
): TValesOrigenFaseCobro;
var
  oConsulta: TUniQuery;
  oVale: TValeOrigenFaseCobro;
begin
  Result := Default(TValesOrigenFaseCobro);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    // Canjeado en el origen, menos los vales emitidos en esa misma
    // operación (cambio) y los ya devueltos en vale por otras
    // devoluciones (hijos de los vales canjeados).
    oConsulta.SQL.Text :=
      'SELECT MIN(R.CODIGO_VL) AS CODIGO_VL, ' +
      '       COALESCE(SUM(R.IMPORTE_REDIMIDO_VL), 0) - ' +
      '       (SELECT COALESCE(SUM(E.IMPORTE_NOMINAL_VL), 0) ' +
      '          FROM fza_caja_vales E ' +
      '         WHERE E.CODIGO_EMP_EMI_VL = :EMP ' +
      '           AND E.SERIE_FAC_EMI_VL = :SERIE ' +
      '           AND E.NUMERO_FAC_EMI_VL = :NUMERO) - ' +
      '       (SELECT COALESCE(SUM(H.IMPORTE_NOMINAL_VL), 0) ' +
      '          FROM fza_caja_vales H ' +
      '          JOIN fza_caja_vales P ' +
      '            ON P.CODIGO_VL = H.CODIGO_PADRE_VL ' +
      '         WHERE P.CODIGO_EMP_RED_VL = :EMP ' +
      '           AND P.SERIE_FAC_RED_VL = :SERIE ' +
      '           AND P.NUMERO_FAC_RED_VL = :NUMERO ' +
      '           AND H.ESTADO_VL <> ''ANULADO'' ' +
      '           AND NOT (H.CODIGO_EMP_EMI_VL = :EMP ' +
      '                AND H.SERIE_FAC_EMI_VL = :SERIE ' +
      '                AND H.NUMERO_FAC_EMI_VL = :NUMERO)) ' +
      '         AS IMPORTE ' +
      '  FROM fza_caja_vales R ' +
      ' WHERE R.CODIGO_EMP_RED_VL = :EMP ' +
      '   AND R.SERIE_FAC_RED_VL = :SERIE ' +
      '   AND R.NUMERO_FAC_RED_VL = :NUMERO ' +
      '   AND R.ESTADO_VL = ''REDIMIDO''';
    oConsulta.ParamByName('EMP').AsString := AEmpresa;
    oConsulta.ParamByName('SERIE').AsString := ASerie;
    oConsulta.ParamByName('NUMERO').AsString := ANumero;
    oConsulta.Open;
    if (not oConsulta.IsEmpty) and
       (oConsulta.FieldByName('IMPORTE').AsCurrency > 0) then
    begin
      Result.ImporteCanjeado := oConsulta.FieldByName('IMPORTE').AsCurrency;
      Result.CodigoValeCanjeado :=
        oConsulta.FieldByName('CODIGO_VL').AsString;
    end;
    oConsulta.Close;
    oConsulta.SQL.Text :=
      'SELECT CODIGO_VL, IMPORTE_NOMINAL_VL ' +
      '  FROM fza_caja_vales ' +
      ' WHERE CODIGO_EMP_EMI_VL = :EMP ' +
      '   AND SERIE_FAC_EMI_VL = :SERIE ' +
      '   AND NUMERO_FAC_EMI_VL = :NUMERO ' +
      '   AND ESTADO_VL = ''PENDIENTE'' ' +
      '   AND (FECHA_CADUCIDAD_VL IS NULL ' +
      '        OR FECHA_CADUCIDAD_VL >= CURDATE()) ' +
      ' ORDER BY CODIGO_VL';
    oConsulta.ParamByName('EMP').AsString := AEmpresa;
    oConsulta.ParamByName('SERIE').AsString := ASerie;
    oConsulta.ParamByName('NUMERO').AsString := ANumero;
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      oVale.Codigo := oConsulta.FieldByName('CODIGO_VL').AsString;
      oVale.Importe :=
        oConsulta.FieldByName('IMPORTE_NOMINAL_VL').AsCurrency;
      Result.ValesPendientes := Result.ValesPendientes + [oVale];
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function ResumenCobrosTicketCaja(AConexion: TUniConnection;
  const ASerie, ANumero: string; out ATotal: Currency): string;
const
  SQL_COBROS_TICKET =
    'SELECT COALESCE(NULLIF(TRIM(f.DESCRIPCION_FORMA_PAGO_CFP), ''''), ' +
    'p.CODIGO_FP_CFP) AS FORMA, ' +
    'SUM(p.IMPORTE_ENTREGADO_PAGO - ' +
    'COALESCE(p.IMPORTE_CAMBIO_PAGO, 0)) AS IMPORTE ' +
    'FROM fza_caja_operaciones o ' +
    'JOIN fza_caja_pagos p ON p.CODIGO_EMP_PAGO = o.CODIGO_EMP_OPCAJA ' +
    'AND p.CODIGO_ALM_PAGO = o.CODIGO_ALM_OPCAJA ' +
    'AND p.CODIGO_CAJA_PAGO = o.CODIGO_CAJA_OPCAJA ' +
    'AND p.NUMERO_OPERACION_PAGO = o.NUMERO_OPERACION_OPCAJA ' +
    'LEFT JOIN fza_caja_formas_pago f ' +
    'ON f.CODIGO_FP_CFP = p.CODIGO_FP_CFP ' +
    'WHERE o.SERIE_FAC_OPCAJA = :SERIE ' +
    'AND o.NUMERO_FAC_OPCAJA = :NUMERO ' +
    'AND o.TIPO_OPERACION_OPCAJA = ''VE'' ' +
    'GROUP BY p.CODIGO_FP_CFP, FORMA ' +
    'ORDER BY p.CODIGO_FP_CFP';
var
  oConsulta: TUniQuery;
  cImporte: Currency;
begin
  Result := '';
  ATotal := 0;
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := AConexion;
    oConsulta.SQL.Text := SQL_COBROS_TICKET;
    oConsulta.ParamByName('SERIE').AsString := Trim(ASerie);
    oConsulta.ParamByName('NUMERO').AsString := Trim(ANumero);
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      cImporte := oConsulta.FieldByName('IMPORTE').AsCurrency;
      if cImporte <> 0 then
      begin
        if Result <> '' then
          Result := Result + '; ';
        Result := Result + oConsulta.FieldByName('FORMA').AsString + ' ' +
          FormatCurr('#,##0.00', cImporte);
        ATotal := ATotal + cImporte;
      end;
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TieneRectificativaDiferenciasVigenteCaja(AConexion: TUniConnection;
  const ASerie, ANumero: string): Boolean;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := AConexion;
    oConsulta.SQL.Text :=
      'SELECT 1 FROM fza_facturas_relaciones r ' +
      'JOIN fza_facturas f ON f.SERIE_FAC = r.SERIE_FAC_FACREL ' +
      ' AND f.NUMERO_FAC = r.NUMERO_FAC_FACREL ' +
      'WHERE r.SERIE_FAC_ORIGEN_FACREL = :SERIE ' +
      'AND r.NUMERO_FAC_ORIGEN_FACREL = :NUMERO ' +
      'AND r.TIPO_RELACION_FACREL = ''RECTIFICA'' ' +
      'AND f.TIPO_RECTIFICATIVA_FAC = ''I'' ' +
      SQLRectificativaVigente('f') + ' LIMIT 1';
    oConsulta.ParamByName('SERIE').AsString := Trim(ASerie);
    oConsulta.ParamByName('NUMERO').AsString := Trim(ANumero);
    oConsulta.Open;
    Result := not oConsulta.IsEmpty;
  finally
    oConsulta.Free;
  end;
end;

function CrearRepositorioFaseCobroUniDAC(
  AConexion: TUniConnection
): IRepositorioFaseCobro;
begin
  Result := TRepositorioFaseCobroUniDAC.Create(AConexion);
end;

end.
