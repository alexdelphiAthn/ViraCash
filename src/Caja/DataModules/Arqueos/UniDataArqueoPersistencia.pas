{******************************************************************************}
{                                                                              }
{  Módulo:       inLibArqueoPersistencia                                       }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       26/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Persistencia del arqueo de caja: graba un TArqueoCaja completo en         }
{    fza_caja_arqueos + fza_caja_arqueos_recuento, marca las operaciones       }
{    del rango con CODIGO_ARQUEO_OPCAJA, y lee arqueos previos.                }
{******************************************************************************}
unit UniDataArqueoPersistencia;

interface

uses
  Uni,
  inLibArqueoPersistencia;

function ConsultarArqueosCambioVenta(AConexion: TUniConnection;
  const ASerie, ANumero: string; ANuevoTotal: Currency;
  AModo: TModoCambioArqueoVenta): TArray<string>;
// Participa en la transacción del guardado; no confirma por su cuenta.
procedure InvalidarArqueosCambioVenta(AConexion: TUniConnection;
  const ASerie, ANumero: string; ANuevoTotal: Currency;
  AModo: TModoCambioArqueoVenta; AEsRoot: Boolean;
  const AConfirmados: TArray<string>);

function CrearPersistenciaArqueo(
  AConexion: TUniConnection;
  AEnviarVentasWs: Boolean = False): IArqueoPersistencia;

procedure DesvincularCierre(AConexion: TUniConnection;
  const ACodigo: string);

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Collections,
  System.DateUtils, Data.DB, DBAccess,
  inLibArqueo, inLibArqueoIntf, inLibMsgCaja, inLibRedondeo,
  UniDataArqueoRepositorio, UniDataVentasWsCola, inLibVentasWsColaIntf;

// FZ-ISSUE-1010: los importes del sistema llegan con los decimales de los
// pagos (p. ej. -449,8497) y se grababan tal cual: con un recuento exacto
// al centimo quedaba DIFERENCIA_TOTAL_ARQ = 0,0002. El arqueo se graba a
// centimos, como se muestra en pantalla y en el justificante.
function ImporteArqueo(AImporte: Currency): Currency;
begin
  Result := RedondearACentimos(AImporte);
end;

function ArqueoACentimos(const AArqueo: TArqueoCaja): TArqueoCaja;
var
  i: Integer;
begin
  Result := AArqueo;
  Result.BrutoLineas := ImporteArqueo(AArqueo.BrutoLineas);
  Result.DescuentosLineas := ImporteArqueo(AArqueo.DescuentosLineas);
  Result.NetoLineas := ImporteArqueo(AArqueo.NetoLineas);
  Result.BrutoOperaciones := ImporteArqueo(AArqueo.BrutoOperaciones);
  Result.DescuentosOperaciones :=
    ImporteArqueo(AArqueo.DescuentosOperaciones);
  Result.Neto := ImporteArqueo(AArqueo.Neto);
  Result.Prestamos := ImporteArqueo(AArqueo.Prestamos);
  Result.Devoluciones := ImporteArqueo(AArqueo.Devoluciones);
  Result.VentasNormales := ImporteArqueo(AArqueo.VentasNormales);
  Result.VentasPrestamos := ImporteArqueo(AArqueo.VentasPrestamos);
  Result.TotalVentas := ImporteArqueo(AArqueo.TotalVentas);
  Result.ValesRecogidos := ImporteArqueo(AArqueo.ValesRecogidos);
  Result.ValesEmitidos := ImporteArqueo(AArqueo.ValesEmitidos);
  Result.CobrosClientes := ImporteArqueo(AArqueo.CobrosClientes);
  Result.PendienteCobro := ImporteArqueo(AArqueo.PendienteCobro);
  Result.IngresosCaja := ImporteArqueo(AArqueo.IngresosCaja);
  Result.EfectivoIngresos := ImporteArqueo(AArqueo.EfectivoIngresos);
  Result.EfectivoEntradas := ImporteArqueo(AArqueo.EfectivoEntradas);
  Result.EfectivoSalidas := ImporteArqueo(AArqueo.EfectivoSalidas);
  Result.EfectivoAnterior := ImporteArqueo(AArqueo.EfectivoAnterior);
  Result.EfectivoCaja := ImporteArqueo(AArqueo.EfectivoCaja);
  Result.OtrosIngresos := ImporteArqueo(AArqueo.OtrosIngresos);
  Result.SaldoRecontar := ImporteArqueo(AArqueo.SaldoRecontar);
  Result.PagosPorForma := Copy(AArqueo.PagosPorForma);
  for i := 0 to High(Result.PagosPorForma) do
    Result.PagosPorForma[i].Importe :=
      ImporteArqueo(Result.PagosPorForma[i].Importe);
end;

// Cada linea a centimos y su diferencia recalculada con esos importes.
function LineasRecuentoACentimos(
  const ALineas: TArray<TArqueoRecuentoLinea>):
    TArray<TArqueoRecuentoLinea>;
var
  i: Integer;
begin
  Result := Copy(ALineas);
  for i := 0 to High(Result) do
  begin
    Result[i].Sistema := ImporteArqueo(Result[i].Sistema);
    Result[i].Recuento := ImporteArqueo(Result[i].Recuento);
    Result[i].Diferencia := Result[i].Recuento - Result[i].Sistema;
  end;
end;

function ConsultarArqueosCambioVenta(AConexion: TUniConnection;
  const ASerie, ANumero: string; ANuevoTotal: Currency;
  AModo: TModoCambioArqueoVenta): TArray<string>;
var
  oConsulta: TUniQuery;
  oCodigos: TList<string>;
  sBloqueo: string;
begin
  Result := nil;
  oConsulta := TUniQuery.Create(nil);
  oCodigos := TList<string>.Create;
  try
    oConsulta.Connection := AConexion;
    sBloqueo := '';
    if AConexion.InTransaction then
      sBloqueo := ' FOR UPDATE';
    oConsulta.SQL.Text :=
      'SELECT TOTAL_LIQUIDO_FAC FROM fza_facturas ' +
      'WHERE SERIE_FAC = :SERIE AND NUMERO_FAC = :NUMERO' + sBloqueo;
    oConsulta.ParamByName('SERIE').AsString := ASerie;
    oConsulta.ParamByName('NUMERO').AsString := ANumero;
    oConsulta.Open;
    if not oConsulta.IsEmpty and CambiaDineroArqueoVenta(
      oConsulta.Fields[0].AsCurrency, ANuevoTotal, AModo) then
    begin
      oConsulta.Close;
      oConsulta.SQL.Text :=
        'SELECT A.CODIGO_ARQ FROM fza_caja_arqueos A ' +
        'WHERE A.FASE_ARQ = ''CERRADO'' AND EXISTS (' +
        'SELECT 1 FROM fza_caja_operaciones O ' +
        'WHERE O.SERIE_FAC_OPCAJA = :SERIE ' +
        'AND O.NUMERO_FAC_OPCAJA = :NUMERO ' +
        'AND O.CODIGO_EMP_OPCAJA = A.CODIGO_EMP_ARQ ' +
        'AND O.CODIGO_ALM_OPCAJA = A.CODIGO_ALM_ARQ ' +
        'AND O.CODIGO_CAJA_OPCAJA = A.CODIGO_CAJA_ARQ ' +
        'AND (O.CODIGO_ARQUEO_OPCAJA = A.CODIGO_ARQ OR (' +
        'O.FECHA_OPERACION_OPCAJA >= A.FECHA_DESDE_ARQ ' +
        'AND O.FECHA_OPERACION_OPCAJA <= A.FECHA_HASTA_ARQ))) ' +
        'ORDER BY A.CODIGO_ARQ' + sBloqueo;
      oConsulta.ParamByName('SERIE').AsString := ASerie;
      oConsulta.ParamByName('NUMERO').AsString := ANumero;
      oConsulta.Open;
      while not oConsulta.Eof do
      begin
        oCodigos.Add(oConsulta.Fields[0].AsString);
        oConsulta.Next;
      end;
      Result := oCodigos.ToArray;
    end;
  finally
    oCodigos.Free;
    oConsulta.Free;
  end;
end;

procedure InvalidarArqueosCambioVenta(AConexion: TUniConnection;
  const ASerie, ANumero: string; ANuevoTotal: Currency;
  AModo: TModoCambioArqueoVenta; AEsRoot: Boolean;
  const AConfirmados: TArray<string>);
var
  aCodigos: TArray<string>;
  sCodigo, sConfirmado: string;
  bConfirmado: Boolean;
  oConsulta: TUniQuery;
begin
  if not AConexion.InTransaction then
    raise EInvalidOpException.Create(STextoFaltaLaTransaccionDeLaVentaCaja);
  aCodigos := ConsultarArqueosCambioVenta(AConexion,
    ASerie, ANumero, ANuevoTotal, AModo);
  if (Length(aCodigos) > 0) and not AEsRoot then
    raise EInvalidOpException.Create(SArqueoVentaRequiereRoot);
  for sCodigo in aCodigos do
  begin
    bConfirmado := False;
    for sConfirmado in AConfirmados do
      bConfirmado := bConfirmado or SameText(sCodigo, sConfirmado);
    if not bConfirmado then
      raise EInvalidOpException.Create(SArqueoVentaSinConfirmar);
  end;
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := AConexion;
    for sCodigo in aCodigos do
    begin
      // La referencia distingue la retirada de los gastos del turno.
      // Las retiradas antiguas se grababan fuera del rango del arqueo.
      DesvincularCierre(AConexion, sCodigo);
      oConsulta.SQL.Text :=
        'DELETE FROM fza_caja_arqueos WHERE CODIGO_ARQ = :ARQUEO';
      oConsulta.ParamByName('ARQUEO').AsString := sCodigo;
      oConsulta.Execute;
    end;
  finally
    oConsulta.Free;
  end;
end;

procedure DesvincularCierre(AConexion: TUniConnection;
  const ACodigo: string);
var
  Consulta: TUniQuery;
begin
  if not AConexion.InTransaction then
    raise EInvalidOpException.Create(STextoFaltaLaTransaccionDeLaVentaCaja);
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    Consulta.SQL.Text :=
      'DELETE O FROM fza_caja_operaciones O ' +
      'JOIN fza_caja_arqueos A ON A.CODIGO_ARQ = O.CODIGO_ARQUEO_OPCAJA ' +
      'WHERE O.CODIGO_ARQUEO_OPCAJA = :ARQUEO ' +
      'AND O.TIPO_OPERACION_OPCAJA = ''GC'' ' +
      'AND O.CODIGO_EMP_OPCAJA = A.CODIGO_EMP_ARQ ' +
      'AND O.CODIGO_ALM_OPCAJA = A.CODIGO_ALM_ARQ ' +
      'AND O.CODIGO_CAJA_OPCAJA = A.CODIGO_CAJA_ARQ ' +
      'AND (O.FECHA_OPERACION_OPCAJA > A.FECHA_HASTA_ARQ ' +
      'OR (O.SERIE_REF_ORIGEN_OPCAJA = ''ARQUEO'' ' +
      'AND O.NUMERO_REF_ORIGEN_OPCAJA = A.CODIGO_ARQ))';
    Consulta.ParamByName('ARQUEO').AsString := ACodigo;
    Consulta.Execute;
    Consulta.SQL.Text :=
      'UPDATE fza_caja_operaciones SET CODIGO_ARQUEO_OPCAJA = NULL ' +
      'WHERE CODIGO_ARQUEO_OPCAJA = :ARQUEO';
    Consulta.ParamByName('ARQUEO').AsString := ACodigo;
    Consulta.Execute;
    Consulta.SQL.Text :=
      'DELETE FROM fza_caja_arqueos_recuento ' +
      'WHERE CODIGO_ARQ_ARQR = :ARQUEO';
    Consulta.ParamByName('ARQUEO').AsString := ACodigo;
    Consulta.Execute;
  finally
    Consulta.Free;
  end;
end;

const
  SQL_INSERTAR_ARQUEO =
    'INSERT INTO fza_caja_arqueos (' +
    '  CODIGO_ARQ,' +
    '  CODIGO_EMP_ARQ,' +
    '  CODIGO_ALM_ARQ,' +
    '  CODIGO_CAJA_ARQ,' +
    '  FECHA_DESDE_ARQ,' +
    '  FECHA_HASTA_ARQ,' +
    '  FASE_ARQ,' +
    '  CODIGO_EMPLEADO_ARQ,' +
    '  CANTIDAD_VENTAS_ARQ,' +
    '  CANTIDAD_OPERACIONES_ARQ,' +
    '  TOTAL_BRUTO_LINEAS_ARQ,' +
    '  TOTAL_DESCUENTOS_LINEAS_ARQ,' +
    '  TOTAL_BRUTO_OPERACIONES_ARQ,' +
    '  TOTAL_DESCUENTOS_OPERACIONES_ARQ,' +
    '  TOTAL_NETO_ARQ,' +
    '  TOTAL_VALES_RECOGIDOS_ARQ,' +
    '  TOTAL_VALES_EMITIDOS_ARQ,' +
    '  TOTAL_COBROS_CLIENTES_ARQ,' +
    '  TOTAL_PENDIENTE_COBRO_ARQ,' +
    '  TOTAL_INGRESOS_CAJA_ARQ,' +
    '  TOTAL_EFECTIVO_INGRESOS_ARQ,' +
    '  TOTAL_EFECTIVO_ENTRADAS_ARQ,' +
    '  TOTAL_EFECTIVO_SALIDAS_ARQ,' +
    '  TOTAL_EFECTIVO_ANTERIOR_ARQ,' +
    '  TOTAL_EFECTIVO_CAJA_ARQ,' +
    '  TOTAL_OTROS_INGRESOS_ARQ,' +
    '  TOTAL_SALDO_RECONTAR_ARQ,' +
    '  OBSERVACIONES_ARQ,' +
    '  INSTANTE_ALTA,' +
    '  USUARIO_ALTA,' +
    '  USUARIO_MODIF' +
    ') VALUES (' +
    '  :pCODIGO,' +
    '  :pEMP,' +
    '  :pALM,' +
    '  :pCAJA,' +
    '  :pFDESDE,' +
    '  :pFHASTA,' +
    '  ''CERRADO'',' +
    '  :pEMPLEADO,' +
    '  :pCNT_VENTAS,' +
    '  :pCNT_OPE,' +
    '  :pBRUTO_LIN,' +
    '  :pDESC_LIN,' +
    '  :pBRUTO_OPE,' +
    '  :pDESC_OPE,' +
    '  :pNETO,' +
    '  :pVALES_REC,' +
    '  :pVALES_EMI,' +
    '  :pCOBROS_CLI,' +
    '  :pPEND_COB,' +
    '  :pING_CAJA,' +
    '  :pEFT_ING,' +
    '  :pEFT_ENT,' +
    '  :pEFT_SAL,' +
    '  :pEFT_ANT,' +
    '  :pEFT_CAJA,' +
    '  :pOTROS_ING,' +
    '  :pSALDO_REC,' +
    '  :pOBS,' +
    '  NOW(),' +
    '  :pUSUARIO,' +
    '  :pUSUARIO2' +
    ')';
  SQL_COLUMNAS_OPCIONALES =
    'SELECT COLUMN_NAME' +
    '  FROM INFORMATION_SCHEMA.COLUMNS' +
    ' WHERE TABLE_SCHEMA = DATABASE()' +
    '   AND TABLE_NAME   = ''fza_caja_arqueos''' +
    '   AND COLUMN_NAME IN (' +
    '     ''TOTAL_PRESTAMOS_ARQ'',' +
    '     ''TOTAL_VENTAS_NORMALES_ARQ'',' +
    '     ''TOTAL_VENTAS_PRESTAMOS_ARQ'',' +
    '     ''TOTAL_DEVOLUCIONES_ARQ'',' +
    '     ''TOTAL_VENTAS_ARQ'',' +
    '     ''TOTAL_RECUENTO_ARQ'',' +
    '     ''DIFERENCIA_TOTAL_ARQ'',' +
    '     ''EFECTIVO_DEJADO_CAJA_ARQ'',' +
    '     ''DESGLOSE_BILLETES_ARQ'',' +
    '     ''IMPORTE_RETIRADA_ARQ'',' +
    '     ''CONCEPTO_RETIRADA_ARQ'')';
  SQL_INSERTAR_RECUENTO =
    'INSERT INTO fza_caja_arqueos_recuento (' +
    '  CODIGO_ARQ_ARQR,' +
    '  CODIGO_FP_CFP_ARQR,' +
    '  DESCRIPCION_FP_ARQR,' +
    '  ESCAJON_ARQR,' +
    '  IMPORTE_SISTEMA_ARQR,' +
    '  IMPORTE_RECUENTO_ARQR,' +
    '  DIFERENCIA_ARQR,' +
    '  INSTANTE_ALTA,' +
    '  USUARIO_ALTA,' +
    '  USUARIO_MODIF' +
    ') VALUES (' +
    '  :pARQ,' +
    '  :pFP,' +
    '  :pDESC,' +
    '  :pCAJON,' +
    '  :pSIST,' +
    '  :pREC,' +
    '  :pDIF,' +
    '  NOW(),' +
    '  :pUSUARIO,' +
    '  :pUSUARIO2' +
    ')';
  SQL_NOMBRE_TURNO_ARQUEO =
    'CONCAT(''viracash_arqueos_'', MD5(DATABASE()))';

  SQL_MARCAR_OPERACIONES =
    'UPDATE fza_caja_operaciones' +
    '   SET CODIGO_ARQUEO_OPCAJA = :pARQ' +
    SQL_RANGO_OPERACIONES_ARQUEO +
    '   AND (CODIGO_ARQUEO_OPCAJA IS NULL' +
    '        OR CODIGO_ARQUEO_OPCAJA = '''')';
  SQL_INSERTAR_RETIRADA =
    'INSERT INTO fza_caja_operaciones (' +
    '  CODIGO_EMP_OPCAJA, CODIGO_ALM_OPCAJA,' +
    '  CODIGO_CAJA_OPCAJA, NUMERO_OPERACION_OPCAJA,' +
    '  TIPO_OPERACION_OPCAJA, IMPORTE_TOTAL_OPCAJA,' +
    '  FECHA_OPERACION_OPCAJA, FECHA_OP_DIA_OPCAJA,' +
    '  CODIGO_EMPLEADO_OPCAJA,' +
    '  CONCEPTO_GASTO_INGRESO_OPCAJA,' +
    '  ESTADO_DEVOLUCION_OPCAJA,' +
    '  CODIGO_ARQUEO_OPCAJA,' +
    '  SERIE_REF_ORIGEN_OPCAJA, NUMERO_REF_ORIGEN_OPCAJA,' +
    '  USUARIO_ALTA, USUARIO_MODIF, INSTANTE_ALTA' +
    ') VALUES (' +
    '  :EMP, :ALM, :CAJA, :NUMOP,' +
    '  ''GC'', :IMP, :FECHA, DATE(:FECHA),' +
    '  :EMPL, :CONCEPTO, ''N'', :ARQ, ''ARQUEO'', :ARQ,' +
    '  :USR2, :USR3, NOW())';

type
  TPersistenciaArqueoUniDAC = class(
    TInterfacedObject,
    IArqueoPersistencia)
  private
    FConexion: TUniConnection;
    FEnviarVentasWs: Boolean;
  public
    constructor Create(
      AConexion: TUniConnection;
      AEnviarVentasWs: Boolean);
    function GrabarArqueo(
      const AArqueo: TArqueoCaja;
      const ALineasRecuento: TArray<TArqueoRecuentoLinea>;
      ATotalRecuento, ADiferenciaTotal, AEfectivoDejado,
      AImporteRetirada: Currency;
      const AConceptoRetirada, ADesgloseBilletes, AObservaciones,
      ACodigoEmpleado, AUsuario: string): string;
  end;
  TGrabacionArqueo = class
  private
    FConexion: TUniConnection;
    FEnviarVentasWs: Boolean;
    FRepositorioVentasWs: IAltaVentasWsCola;
    FArqueo: TArqueoCaja;
    FLineasRecuento: TArray<TArqueoRecuentoLinea>;
    FTotalRecuento: Currency;
    FDiferenciaTotal: Currency;
    FEfectivoDejado: Currency;
    FImporteRetirada: Currency;
    FConceptoRetirada: string;
    FDesgloseBilletes: string;
    FObservaciones: string;
    FCodigoEmpleado: string;
    FUsuario: string;
    FCodigoArqueo: string;
    FNumeroRetirada: string;
    function CrearConsulta(const ASql: string): TUniQuery;
    function ConstruirSetOpcional: string;
    procedure AdquirirTurnoArqueo;
    procedure ReservarNumeroRetirada;
    procedure InsertarCabecera;
    procedure AsignarParametrosOpcionales(AQuery: TUniQuery);
    procedure ActualizarColumnasOpcionales;
    procedure InsertarLineasRecuento;
    procedure MarcarOperaciones;
    procedure InsertarRetirada;
    procedure EncolarCierre;
  public
    constructor Create(
      AConexion: TUniConnection;
      const ARepositorioVentasWs: IAltaVentasWsCola;
      AEnviarVentasWs: Boolean;
      const AArqueo: TArqueoCaja;
      const ALineasRecuento: TArray<TArqueoRecuentoLinea>;
      ATotalRecuento, ADiferenciaTotal, AEfectivoDejado,
      AImporteRetirada: Currency;
      const AConceptoRetirada, ADesgloseBilletes, AObservaciones,
      ACodigoEmpleado, AUsuario: string);
    function Ejecutar: string;
  end;

function NuevoUuid: string;
var
  Guid: TGUID;
  sGuid: string;
begin
  CreateGUID(Guid);
  sGuid := GUIDToString(Guid);
  Result := Copy(sGuid, 2, 36);
end;

{ --------------------------------------------------------------------------- }
{   Genera CODIGO_ARQ: YYYYMMDD-NN global del día                             }
{ --------------------------------------------------------------------------- }
function GenerarCodigoArqueo(
  AConn: TUniConnection; AFecha: TDate): string;
var
  Query: TUniQuery;
  sBase: string;
  iSeq: Integer;
begin
  { Formato compacto para caber en CODIGO_ARQUEO_OPCAJA (varchar(20)):
    YYYYMMDD-NN. La secuencia es global del día porque CODIGO_ARQ enlaza la
    tabla hija de recuento y no puede repetirse entre cajas. }
  sBase := FormatDateTime('yyyymmdd', AFecha);
  Query := TUniQuery.Create(nil);
  try
    Query.Connection := AConn;
    Query.SQL.Text :=
      'SELECT COALESCE(MAX(CAST(SUBSTRING(CODIGO_ARQ, 10)' +
      '       AS UNSIGNED)), 0) AS ULTIMO' +
      ' FROM (' +
      ' SELECT CODIGO_ARQ FROM fza_caja_arqueos ' +
      ' WHERE CODIGO_ARQ LIKE :pBASE UNION ALL ' +
      ' SELECT CODIGO_ARQ_ARQR FROM fza_caja_arqueos_recuento ' +
      ' WHERE CODIGO_ARQ_ARQR LIKE :pDETALLE UNION ALL ' +
      ' SELECT CODIGO_ARQUEO_OPCAJA FROM fza_caja_operaciones ' +
      ' WHERE CODIGO_ARQUEO_OPCAJA LIKE :pOPERACION) AS USADOS';
    // También se reservan los números con restos de borrados antiguos.
    Query.ParamByName('pBASE').AsString := sBase + '-%';
    Query.ParamByName('pDETALLE').AsString := sBase + '-%';
    Query.ParamByName('pOPERACION').AsString := sBase + '-%';
    Query.Open;
    iSeq := Query.FieldByName('ULTIMO').AsInteger + 1;
  finally
    FreeAndNil(Query);
  end;
  Result := sBase + '-' + Format('%.2d', [iSeq]);
end;

{ --------------------------------------------------------------------------- }
{   Graba cabecera + detalle del recuento en una transacción                  }
{ --------------------------------------------------------------------------- }
constructor TGrabacionArqueo.Create(
  AConexion: TUniConnection;
  const ARepositorioVentasWs: IAltaVentasWsCola;
  AEnviarVentasWs: Boolean;
  const AArqueo: TArqueoCaja;
  const ALineasRecuento: TArray<TArqueoRecuentoLinea>;
  ATotalRecuento, ADiferenciaTotal, AEfectivoDejado,
  AImporteRetirada: Currency;
  const AConceptoRetirada, ADesgloseBilletes, AObservaciones,
  ACodigoEmpleado, AUsuario: string);
var
  iLinea: Integer;
begin
  inherited Create;
  FConexion := AConexion;
  FRepositorioVentasWs := ARepositorioVentasWs;
  FEnviarVentasWs := AEnviarVentasWs;
  // FZ-ISSUE-1010: todo a centimos. Los totales del recuento se rehacen
  // con las lineas ya redondeadas para que cuadren con su detalle.
  FArqueo := ArqueoACentimos(AArqueo);
  FLineasRecuento := LineasRecuentoACentimos(ALineasRecuento);
  FTotalRecuento := ImporteArqueo(ATotalRecuento);
  FDiferenciaTotal := ImporteArqueo(ADiferenciaTotal);
  if Length(FLineasRecuento) > 0 then
  begin
    FTotalRecuento := 0;
    FDiferenciaTotal := 0;
    for iLinea := 0 to High(FLineasRecuento) do
    begin
      FTotalRecuento := FTotalRecuento + FLineasRecuento[iLinea].Recuento;
      FDiferenciaTotal := FDiferenciaTotal +
        FLineasRecuento[iLinea].Diferencia;
    end;
  end;
  FEfectivoDejado := ImporteArqueo(AEfectivoDejado);
  FImporteRetirada := ImporteArqueo(AImporteRetirada);
  FConceptoRetirada := AConceptoRetirada;
  FDesgloseBilletes := ADesgloseBilletes;
  FObservaciones := AObservaciones;
  FCodigoEmpleado := ACodigoEmpleado;
  FUsuario := AUsuario;
end;

procedure TGrabacionArqueo.EncolarCierre;
var
  iIdCola: Int64;
begin
  if FEnviarVentasWs and Assigned(FRepositorioVentasWs) then
  begin
    iIdCola := FRepositorioVentasWs.EncolarEvento(
      NuevoUuid,
      'CIERRE_CAJA',
      FArqueo.Empresa,
      'CIERRE',
      FCodigoArqueo,
      FUsuario);
    if iIdCola = 0 then
      raise Exception.CreateFmt(
        SErrorEncolarCierreVentasWs,
        [FCodigoArqueo]);
  end;
end;

function TGrabacionArqueo.CrearConsulta(const ASql: string): TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  try
    Result.Connection := FConexion;
    Result.SQL.Text := ASql;
  except
    FreeAndNil(Result);
    raise;
  end;
end;

procedure TGrabacionArqueo.ReservarNumeroRetirada;
var
  oNumerador: TUniStoredProc;
begin
  FNumeroRetirada := '';
  if FImporteRetirada > 0 then
  begin
    oNumerador := TUniStoredProc.Create(nil);
    try
      oNumerador.Connection := FConexion;
      oNumerador.StoredProcName := 'PRC_GET_NEXT_OP_CAJA';
      oNumerador.Params.CreateParam(
        ftString, 'pEmpresa', ptInput).AsString := FArqueo.Empresa;
      oNumerador.Params.CreateParam(
        ftString, 'pAlmacen', ptInput).AsString := FArqueo.Almacen;
      oNumerador.Params.CreateParam(
        ftString, 'pCaja', ptInput).AsString := FArqueo.Caja;
      oNumerador.Params.CreateParam(
        ftString, 'pUsuario', ptInput).AsString := FUsuario;
      oNumerador.Params.CreateParam(
        ftString, 'pSerie', ptOutput).Size := 12;
      oNumerador.Params.CreateParam(
        ftString, 'pcont', ptOutput).Size := 20;
      oNumerador.Prepare;
      oNumerador.Execute;
      FNumeroRetirada := oNumerador.ParamByName('pcont').AsString;
    finally
      FreeAndNil(oNumerador);
    end;
  end;
end;

procedure TGrabacionArqueo.InsertarCabecera;
var
  oConsulta: TUniQuery;
begin
  oConsulta := CrearConsulta(SQL_INSERTAR_ARQUEO);
  try
    oConsulta.ParamByName('pCODIGO').AsString := FCodigoArqueo;
    oConsulta.ParamByName('pEMP').AsString := FArqueo.Empresa;
    oConsulta.ParamByName('pALM').AsString := FArqueo.Almacen;
    oConsulta.ParamByName('pCAJA').AsString := FArqueo.Caja;
    oConsulta.ParamByName('pFDESDE').AsDateTime := FArqueo.FechaDesde;
    oConsulta.ParamByName('pFHASTA').AsDateTime := FArqueo.FechaHasta;
    oConsulta.ParamByName('pEMPLEADO').AsString := FCodigoEmpleado;
    oConsulta.ParamByName('pCNT_VENTAS').AsInteger :=
      FArqueo.CantidadVentas;
    oConsulta.ParamByName('pCNT_OPE').AsInteger :=
      FArqueo.CantidadOperaciones;
    oConsulta.ParamByName('pBRUTO_LIN').AsCurrency := FArqueo.BrutoLineas;
    oConsulta.ParamByName('pDESC_LIN').AsCurrency :=
      FArqueo.DescuentosLineas;
    oConsulta.ParamByName('pBRUTO_OPE').AsCurrency :=
      FArqueo.BrutoOperaciones;
    oConsulta.ParamByName('pDESC_OPE').AsCurrency :=
      FArqueo.DescuentosOperaciones;
    oConsulta.ParamByName('pNETO').AsCurrency := FArqueo.Neto;
    oConsulta.ParamByName('pVALES_REC').AsCurrency :=
      FArqueo.ValesRecogidos;
    oConsulta.ParamByName('pVALES_EMI').AsCurrency :=
      FArqueo.ValesEmitidos;
    oConsulta.ParamByName('pCOBROS_CLI').AsCurrency :=
      FArqueo.CobrosClientes;
    oConsulta.ParamByName('pPEND_COB').AsCurrency :=
      FArqueo.PendienteCobro;
    oConsulta.ParamByName('pING_CAJA').AsCurrency := FArqueo.IngresosCaja;
    oConsulta.ParamByName('pEFT_ING').AsCurrency :=
      FArqueo.EfectivoIngresos;
    oConsulta.ParamByName('pEFT_ENT').AsCurrency :=
      FArqueo.EfectivoEntradas;
    oConsulta.ParamByName('pEFT_SAL').AsCurrency :=
      FArqueo.EfectivoSalidas;
    oConsulta.ParamByName('pEFT_ANT').AsCurrency :=
      FArqueo.EfectivoAnterior;
    oConsulta.ParamByName('pEFT_CAJA').AsCurrency := FArqueo.EfectivoCaja;
    oConsulta.ParamByName('pOTROS_ING').AsCurrency := FArqueo.OtrosIngresos;
    oConsulta.ParamByName('pSALDO_REC').AsCurrency := FArqueo.SaldoRecontar;
    oConsulta.ParamByName('pOBS').AsString := FObservaciones;
    oConsulta.ParamByName('pUSUARIO').AsString := FUsuario;
    oConsulta.ParamByName('pUSUARIO2').AsString := FUsuario;
    oConsulta.Execute;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TGrabacionArqueo.ConstruirSetOpcional: string;
var
  oConsulta: TUniQuery;
  sColumna: string;
begin
  Result := '';
  oConsulta := CrearConsulta(SQL_COLUMNAS_OPCIONALES);
  try
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      if Result <> '' then
        Result := Result + ', ';
      sColumna := oConsulta.FieldByName('COLUMN_NAME').AsString;
      Result := Result + sColumna + ' = :p' + sColumna;
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

procedure TGrabacionArqueo.AsignarParametrosOpcionales(
  AQuery: TUniQuery);
begin
  if AQuery.FindParam('pTOTAL_PRESTAMOS_ARQ') <> nil then
    AQuery.ParamByName('pTOTAL_PRESTAMOS_ARQ').AsCurrency :=
      FArqueo.Prestamos;
  if AQuery.FindParam('pTOTAL_VENTAS_NORMALES_ARQ') <> nil then
    AQuery.ParamByName('pTOTAL_VENTAS_NORMALES_ARQ').AsCurrency :=
      FArqueo.VentasNormales;
  if AQuery.FindParam('pTOTAL_VENTAS_PRESTAMOS_ARQ') <> nil then
    AQuery.ParamByName('pTOTAL_VENTAS_PRESTAMOS_ARQ').AsCurrency :=
      FArqueo.VentasPrestamos;
  if AQuery.FindParam('pTOTAL_DEVOLUCIONES_ARQ') <> nil then
    AQuery.ParamByName('pTOTAL_DEVOLUCIONES_ARQ').AsCurrency :=
      FArqueo.Devoluciones;
  if AQuery.FindParam('pTOTAL_VENTAS_ARQ') <> nil then
    AQuery.ParamByName('pTOTAL_VENTAS_ARQ').AsCurrency :=
      FArqueo.TotalVentas;
  if AQuery.FindParam('pTOTAL_RECUENTO_ARQ') <> nil then
    AQuery.ParamByName('pTOTAL_RECUENTO_ARQ').AsCurrency :=
      FTotalRecuento;
  if AQuery.FindParam('pDIFERENCIA_TOTAL_ARQ') <> nil then
    AQuery.ParamByName('pDIFERENCIA_TOTAL_ARQ').AsCurrency :=
      FDiferenciaTotal;
  if AQuery.FindParam('pEFECTIVO_DEJADO_CAJA_ARQ') <> nil then
    AQuery.ParamByName('pEFECTIVO_DEJADO_CAJA_ARQ').AsCurrency :=
      FEfectivoDejado;
  if AQuery.FindParam('pDESGLOSE_BILLETES_ARQ') <> nil then
    AQuery.ParamByName('pDESGLOSE_BILLETES_ARQ').AsString :=
      FDesgloseBilletes;
  if AQuery.FindParam('pIMPORTE_RETIRADA_ARQ') <> nil then
    AQuery.ParamByName('pIMPORTE_RETIRADA_ARQ').AsCurrency :=
      FImporteRetirada;
  if AQuery.FindParam('pCONCEPTO_RETIRADA_ARQ') <> nil then
    AQuery.ParamByName('pCONCEPTO_RETIRADA_ARQ').AsString :=
      FConceptoRetirada;
end;

procedure TGrabacionArqueo.ActualizarColumnasOpcionales;
var
  oConsulta: TUniQuery;
  sSet: string;
begin
  sSet := ConstruirSetOpcional;
  if sSet <> '' then
  begin
    oConsulta := CrearConsulta(
      'UPDATE fza_caja_arqueos SET ' + sSet +
      ' WHERE CODIGO_ARQ = :pCODIGO');
    try
      oConsulta.ParamByName('pCODIGO').AsString := FCodigoArqueo;
      AsignarParametrosOpcionales(oConsulta);
      oConsulta.Execute;
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

procedure TGrabacionArqueo.InsertarLineasRecuento;
var
  iLinea: Integer;
  oConsulta: TUniQuery;
begin
  for iLinea := 0 to High(FLineasRecuento) do
  begin
    oConsulta := CrearConsulta(SQL_INSERTAR_RECUENTO);
    try
      oConsulta.ParamByName('pARQ').AsString := FCodigoArqueo;
      oConsulta.ParamByName('pFP').AsString :=
        FLineasRecuento[iLinea].CodigoFP;
      oConsulta.ParamByName('pDESC').AsString :=
        FLineasRecuento[iLinea].Descripcion;
      oConsulta.ParamByName('pCAJON').AsString :=
        FLineasRecuento[iLinea].EsCajon;
      oConsulta.ParamByName('pSIST').AsCurrency :=
        FLineasRecuento[iLinea].Sistema;
      oConsulta.ParamByName('pREC').AsCurrency :=
        FLineasRecuento[iLinea].Recuento;
      oConsulta.ParamByName('pDIF').AsCurrency :=
        FLineasRecuento[iLinea].Diferencia;
      oConsulta.ParamByName('pUSUARIO').AsString := FUsuario;
      oConsulta.ParamByName('pUSUARIO2').AsString := FUsuario;
      oConsulta.Execute;
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

procedure TGrabacionArqueo.MarcarOperaciones;
var
  oConsulta: TUniQuery;
  Pendientes: Integer;
begin
  if LeerOperacionesArqueo(FConexion, FArqueo, True, Pendientes) <>
    FArqueo.OperacionesCalculadas then
    raise EArqueoDesactualizado.Create(SErrorOperacionesArqueoCambiadas);

  oConsulta := CrearConsulta(SQL_MARCAR_OPERACIONES);
  try
    oConsulta.ParamByName('pARQ').AsString := FCodigoArqueo;
    AsignarRangoOperacionesArqueo(oConsulta, FArqueo);
    oConsulta.Execute;
    // También detecta inserciones entre la lectura y el UPDATE si el
    // aislamiento de la conexión no bloquea los huecos del rango.
    if oConsulta.RowsAffected <> Pendientes then
      raise EArqueoDesactualizado.Create(SErrorOperacionesArqueoCambiadas);
  finally
    FreeAndNil(oConsulta);
  end;
end;

procedure TGrabacionArqueo.InsertarRetirada;
var
  oConsulta: TUniQuery;
begin
  if FImporteRetirada > 0 then
  begin
    oConsulta := CrearConsulta(SQL_INSERTAR_RETIRADA);
    try
      oConsulta.ParamByName('EMP').AsString := FArqueo.Empresa;
      oConsulta.ParamByName('ALM').AsString := FArqueo.Almacen;
      oConsulta.ParamByName('CAJA').AsString := FArqueo.Caja;
      oConsulta.ParamByName('NUMOP').AsString := FNumeroRetirada;
      oConsulta.ParamByName('IMP').AsCurrency := FImporteRetirada;
      oConsulta.ParamByName('FECHA').AsDateTime := FArqueo.FechaHasta;
      // FZ-ISSUE-396: la columna de empleado lleva el vendedor del
      // cierre, no el usuario (que ya va en USUARIO_ALTA).
      oConsulta.ParamByName('EMPL').AsString := FCodigoEmpleado;
      oConsulta.ParamByName('CONCEPTO').AsString := FConceptoRetirada;
      oConsulta.ParamByName('ARQ').AsString := FCodigoArqueo;
      oConsulta.ParamByName('USR2').AsString := FUsuario;
      oConsulta.ParamByName('USR3').AsString := FUsuario;
      oConsulta.Execute;
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

procedure TGrabacionArqueo.AdquirirTurnoArqueo;
var
  Consulta: TUniQuery;
begin
  Consulta := CrearConsulta(
    'SELECT GET_LOCK(' + SQL_NOMBRE_TURNO_ARQUEO + ', 2)');
  try
    Consulta.Open;
    if Consulta.Fields[0].AsInteger <> 1 then
      raise EArqueoDesactualizado.Create(SErrorTurnoArqueoOcupado);
  finally
    Consulta.Free;
  end;
end;

function TGrabacionArqueo.Ejecutar: string;
begin
  AdquirirTurnoArqueo;
  if ExisteCierreEnPeriodo(FConexion, FArqueo.Empresa,
    FArqueo.Almacen, FArqueo.Caja, FArqueo.FechaDesde,
    FArqueo.FechaHasta) then
    raise EArqueoDesactualizado.Create(SErrorArqueoCajaDuplicado);

  FCodigoArqueo := GenerarCodigoArqueo(FConexion, FArqueo.FechaHasta);
  ReservarNumeroRetirada;
  FConexion.StartTransaction;
  try
    InsertarCabecera;
    ActualizarColumnasOpcionales;
    InsertarLineasRecuento;
    MarcarOperaciones;
    InsertarRetirada;
    EncolarCierre;
    FConexion.Commit;
    Result := FCodigoArqueo;
  except
    FConexion.Rollback;
    raise;
  end;
end;

constructor TPersistenciaArqueoUniDAC.Create(
  AConexion: TUniConnection;
  AEnviarVentasWs: Boolean);
begin
  inherited Create;
  FConexion := AConexion;
  FEnviarVentasWs := AEnviarVentasWs;
end;

function TPersistenciaArqueoUniDAC.GrabarArqueo(
  const AArqueo: TArqueoCaja;
  const ALineasRecuento: TArray<TArqueoRecuentoLinea>;
  ATotalRecuento, ADiferenciaTotal, AEfectivoDejado,
  AImporteRetirada: Currency;
  const AConceptoRetirada, ADesgloseBilletes, AObservaciones,
  ACodigoEmpleado, AUsuario: string): string;
var
  ConexionCierre: TUniConnection;
  RepositorioVentasWs: IAltaVentasWsCola;
  Grabacion: TGrabacionArqueo;
begin
  ConexionCierre := TUniConnection.Create(nil);
  try
    ConexionCierre.Assign(FConexion);
    ConexionCierre.Pooling := False;
    ConexionCierre.Options.DisconnectedMode := False;
    ConexionCierre.Options.LocalFailover := False;
    ConexionCierre.BeforeConnect := nil;
    ConexionCierre.AfterConnect := FConexion.AfterConnect;
    ConexionCierre.Connect;
    if FEnviarVentasWs then
      RepositorioVentasWs := CrearRepositorioVentasWsColaUniDAC(
        ConexionCierre);
    Grabacion := TGrabacionArqueo.Create(ConexionCierre, RepositorioVentasWs,
      FEnviarVentasWs, AArqueo, ALineasRecuento, ATotalRecuento,
      ADiferenciaTotal, AEfectivoDejado, AImporteRetirada,
      AConceptoRetirada, ADesgloseBilletes, AObservaciones,
      ACodigoEmpleado, AUsuario);
    try
      Result := Grabacion.Ejecutar;
    finally
      Grabacion.Free;
    end;
  finally
    RepositorioVentasWs := nil;
    // La sesión privada libera el turno incluso si el cierre falla.
    ConexionCierre.Free;
  end;
end;

function CrearPersistenciaArqueo(
  AConexion: TUniConnection;
  AEnviarVentasWs: Boolean): IArqueoPersistencia;
begin
  Result := TPersistenciaArqueoUniDAC.Create(AConexion, AEnviarVentasWs);
end;

end.
