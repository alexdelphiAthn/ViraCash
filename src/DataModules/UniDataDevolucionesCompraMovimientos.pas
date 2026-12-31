{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataDevolucionesCompraMovimientos                          }
{    Tipo:       Adaptador UniDAC                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       30/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Generacion y reversion de movimientos de almacen para devoluciones a      }
{    proveedor. Espejo de inLibAlbaranesCompraMovimientos pero generando       }
{    movimientos de SALIDA (TIPO_MOV='S') en vez de entrada: la cantidad       }
{    del documento va en positivo y el movimiento RESTA del stock, porque      }
{    la mercancia sale del almacen de vuelta al proveedor.                     }
{                                                                              }
{    Usa el procedimiento almacenado PRC_FZA_MOVIMIENTOS_ALMACEN_INSERT,       }
{    que es el unico que toca stock real (fza_articulos_stockactual). El       }
{    signo lo pone el propio SP segun TIPO_MOV ('S' => resta CANTIDAD_STK      }
{    y VALOR_TOTAL_STK). El codigo de documento de los movimientos es 'DC'.    }
{    La reversion borra los movimientos por (TIPO_DOC='DC' + SERIE + NUMERO)   }
{    y recalcula PMP + stock de los SKUs afectados via                         }
{    SP_RECALCULAR_PMP_LOTE_ALMACEN.                                           }
{                                                                              }
{    Fuente de datos para los movimientos:                                     }
{      - fza_devoluciones_compra_celdas si la linea tiene celdas con           }
{        cantidad > 0 (caso edicion manual con tallas).                        }
{      - fza_devoluciones_compra_lineas en caso contrario, una salida por      }
{        linea con CANTIDAD_DEVCLIN.                                           }
{                                                                              }
{    Limitacion conocida: ambos caminos asumen que el SKU de la linea          }
{    (CODIGO_UNIDAD_DEVCLIN) es el correcto. No resolvemos un SKU              }
{    distinto por celda; cuando se permita en un hito futuro habra que         }
{    ampliar ResolverSkuCelda en el bucle de celdas.                           }
{******************************************************************************}
unit UniDataDevolucionesCompraMovimientos;
interface
uses
  Data.DB, Uni, inLibDevolucionesCompraMovimientosIntf;
function CrearMovimientosDevolucionCompraUniDAC(
  AConexion: TUniConnection): IMovimientosDevolucionCompra;
procedure ExigirProveedorDevolucionCompra(const AProveedor: string);
procedure ExigirAlmacenSalidaDevolucionCompra(AConexion: TUniConnection;
  const AEmpresa, AAlmacen: string);
procedure ExigirLoteSalidaDevolucionCompra(AConexion: TUniConnection;
  AEmpresaConPartidas: Boolean; const AArticulo, ALote: string);
function AvisoStockSalidaDevolucionCompra(AConexion: TUniConnection;
  const ASku, AAlmacen, ALote: string; ACantidad: Double;
  ALinea: TDataSet = nil): string;
implementation
uses
  System.SysUtils, System.Math, DBAccess, inLibDocumento,
  inLibDocumentoIntf, UniDataValoresAutomaticosRepositorio,
  inLibMsgCompras, UniDataMovimientosAlmacenRecalculo,
  UniDataDevolucionesCompraMovimientosSql,
  inLibPrestaShopColaSenal,
  inLibDevolucionesCompraMovimientos, UniDataMovimientosLote,
  UniDataReposicionAutomatica, UniDataLotesRepositorio,
  inLibTrazabilidad, inLibErroresBBDD;
type
  TUnidadTrabajoMovimientosDevolucionCompraUniDAC = class(
    TInterfacedObject,
    IUnidadTrabajoMovimientosDevolucionCompra)
  private
    FConexion: TUniConnection;
  public
    constructor Create(AConexion: TUniConnection);
    function EstaActiva: Boolean;
    procedure Iniciar;
    procedure Confirmar;
    procedure Revertir;
  end;

  TMovimientosDevolucionCompraUniDAC = class(
    TInterfacedObject,
    IMovimientosDevolucionCompra)
  private
    FConexion: TUniConnection;
  public
    constructor Create(AConexion: TUniConnection);
    procedure GenerarDesdeDevolucion(
      const ASerieDevc, ANumDevc, AUsuario: string);
    procedure RevertirDesdeDevolucion(
      const ASerieDevc, ANumDevc, AUsuario: string);
    procedure SincronizarDesdeDevolucion(
      const ASerieDevc, ANumDevc, AUsuario: string;
      AGenerar: Boolean);
  end;
function EstrategiaDevolucionCompra: IEstrategiaDocumento;
begin
  Result := CrearEstrategiaDocumento(
    CrearConfiguracionDocumento(tdDevolucion, sdCompra));
end;

procedure ExigirProveedorDevolucionCompra(const AProveedor: string);
begin
  if (Trim(AProveedor) = '') or (Trim(AProveedor) = '0') then
    raise EValidacionBBDD.Create(SErrorProveedorDevolucionCompraObligatorio);
end;

procedure ExigirAlmacenSalidaDevolucionCompra(AConexion: TUniConnection;
  const AEmpresa, AAlmacen: string);
var
  Consulta: TUniQuery;
begin
  if Trim(AAlmacen) = '' then
    raise EValidacionBBDD.Create(SErrorAlmacenSalidaDevolucionCompra);
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    Consulta.SQL.Text := 'SELECT UPPER(TRIM(TIPO_USO_ALM)) ' +
      'IN (''DEPOSITO'', ''DEPÓSITO'') AS ES_DEPOSITO ' +
      'FROM fza_almacenes WHERE CODIGO_EMP_ALM = :EMPRESA ' +
      'AND CODIGO_ALM_ALM = :ALMACEN AND ESACTIVO_ALM = ''S'' ' +
      'AND UPPER(TRIM(COALESCE(TIPO_USO_ALM, ''''))) ' +
      'NOT IN (''TRANSITO'', ''TRÁNSITO'')';
    Consulta.ParamByName('EMPRESA').AsString := Trim(AEmpresa);
    Consulta.ParamByName('ALMACEN').AsString := Trim(AAlmacen);
    Consulta.Open;
    if Consulta.IsEmpty then
      raise EValidacionBBDD.Create(SErrorAlmacenSalidaDevolucionCompra);
    if Consulta.FieldByName('ES_DEPOSITO').AsInteger <> 0 then
      raise EValidacionBBDD.CreateFmt(SErrorAlmacenDepositoDevolucionCompra,
        [AAlmacen]);
  finally
    Consulta.Free;
  end;
end;

procedure ExigirLoteSalidaDevolucionCompra(AConexion: TUniConnection;
  AEmpresaConPartidas: Boolean; const AArticulo, ALote: string);
var
  Activacion: TActivacionTrazabilidad;
begin
  // FZ-ISSUE-3050. Las partidas de reposición pueden coexistir con
  // unidades sueltas. Solo la trazabilidad activa obliga a usar lote.
  Activacion := ActivacionVigente;
  if AEmpresaConPartidas and (Trim(ALote) = '') and
     Activacion.AlgunModoActivo and
     RequiereLote(Activacion.ModoEfectivo(
       CrearLecturaTrazabilidadArticuloUniDAC(AConexion).Leer(AArticulo).Modo))
  then
    raise EValidacionBBDD.Create(SErrorLoteSalidaDevolucionCompra);
end;

function AvisoStockSalidaDevolucionCompra(AConexion: TUniConnection;
  const ASku, AAlmacen, ALote: string; ACantidad: Double;
  ALinea: TDataSet): string;
var
  Consulta: TUniQuery;
  Disponible, Total, Descontado: Double;
  Referencia: string;

  procedure SumarPartidas;
  var
    Cantidad: Double;
  begin
    Consulta.ParamByName('SKU').AsString := ASku;
    Consulta.ParamByName('ALM').AsString := AAlmacen;
    Consulta.Open;
    while not Consulta.Eof do
    begin
      Cantidad := Consulta.Fields[1].AsFloat;
      Total := Total + Cantidad;
      if SameText(Trim(Consulta.Fields[0].AsString), ALote) then
        Disponible := Disponible + Cantidad;
      Consulta.Next;
    end;
    Consulta.Close;
  end;

begin
  Result := '';
  // FZ-ISSUE-2970: el saldo registrado es orientativo.
  // Una talla, otro almacén u otro lote no cubren la cantidad solicitada.
  if (ASku <> '') and (ACantidad > 0) then
  begin
    Disponible := 0;
    Total := 0;
    Descontado := 0;
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := AConexion;
      Consulta.SQL.Text :=
        'SELECT LOTE_STK, CANTIDAD_STK FROM fza_articulos_stockactual ' +
        'WHERE CODIGO_UNIDAD_STK=:SKU AND CODIGO_ALM_STK=:ALM FOR UPDATE';
      SumarPartidas;
      // Antes del Post solo se recupera lo descontado por esta línea.
      // Al regenerar ya se ha revertido el documento completo.
      if Assigned(ALinea) and (ALinea.State = dsEdit) then
      begin
        Consulta.SQL.Text :=
          'SELECT LOTE_MOV, CANTIDAD_MOV FROM fza_movimientos_almacen ' +
          'WHERE TIPO_DOC_MOV=:TIPO AND SERIE_DOC_MOV=:SERIE ' +
          'AND NUMERO_DOC_MOV=:NUMERO AND LINEA_MOV=:LINEA ' +
          'AND CODIGO_UNIDAD_MOV=:SKU AND CODIGO_ALM_MOV=:ALM ' +
          'AND TIPO_MOV=''S'' AND ESACTIVO_MOV=''S'' FOR UPDATE';
        Consulta.ParamByName('TIPO').AsString :=
          EstrategiaDevolucionCompra.TipoDocumentoMovimientoStock;
        Consulta.ParamByName('SERIE').AsString :=
          ALinea.FieldByName('SERIE_DEVC_DEVCLIN').AsString;
        Consulta.ParamByName('NUMERO').AsString :=
          ALinea.FieldByName('NUMERO_DEVC_DEVCLIN').AsString;
        Consulta.ParamByName('LINEA').AsString :=
          ALinea.FieldByName('LINEA_DEVCLIN').AsString;
        Descontado := Disponible;
        SumarPartidas;
        Descontado := Disponible - Descontado;
      end;
      Disponible := Max(0.0, Min(Total, Disponible));
      // Al reducir o volver a grabar una salida ya confirmada, no
      // se vuelve a preguntar por las mismas unidades físicas.
      if (ACantidad - Descontado > 0.0000001) and
         (ACantidad - Disponible > 0.0000001) then
      begin
        Referencia := ASku;
        if ALote <> '' then
          Referencia := Referencia + ' (' + ALote + ')';
        Result := Format(SPreguntaStockDevolucionCompra,
          [Referencia, AAlmacen, Disponible, ACantidad]);
      end;
    finally
      Consulta.Free;
    end;
  end;
end;

// Carga los datos minimos del devolucion necesarios para construir los
// movimientos: empresa (para el parametro p_CODIGO_EMPRESA_MOV) y
// almacen por defecto de la cabecera (fallback cuando linea/celda no
// llevan almacen propio).
procedure LeerCabeceraDevolucion(AConn: TUniConnection;
                              const ASerieDevc, ANumDevc: string;
                              out ACodigoEmp, ACodigoAlmCab: string;
                              out AInstanteMovimiento: TDateTime);
var
  q: TUniQuery;
begin
  ACodigoEmp    := '';
  ACodigoAlmCab := '';
  AInstanteMovimiento := Now;
  q := TUniQuery.Create(nil);
  try
    q.Connection := AConn;
    q.SQL.Text :=
      'SELECT CODIGO_EMP_DEVC, CODIGO_ALM_DEVC, CODIGO_PRV_DEVC, ' +
      '       COALESCE(INSTANTE_MOVIMIENTO_DEVC, ' +
      '                CAST(FECHA_DEVC AS datetime), NOW()) ' +
      '         AS INSTANTE_MOVIMIENTO ' +
      '  FROM fza_devoluciones_compra ' +
      ' WHERE SERIE_DEVC = :s AND NUMERO_DEVC = :n';
    q.ParamByName('s').AsString := ASerieDevc;
    q.ParamByName('n').AsString := ANumDevc;
    q.Open;
    if q.Eof then
      raise Exception.CreateFmt(
        SErrorDevolucionCompraMovimientosNoEncontrada,
        [ASerieDevc, ANumDevc]);
    ACodigoEmp    := q.FieldByName('CODIGO_EMP_DEVC').AsString;
    ACodigoAlmCab := Trim(q.FieldByName('CODIGO_ALM_DEVC').AsString);
    ExigirProveedorDevolucionCompra(
      q.FieldByName('CODIGO_PRV_DEVC').AsString);
    ExigirAlmacenSalidaDevolucionCompra(AConn, ACodigoEmp, ACodigoAlmCab);
    AInstanteMovimiento :=
      q.FieldByName('INSTANTE_MOVIMIENTO').AsDateTime;
  finally
    FreeAndNil(q);
  end;
end;
procedure PrepararInsercionMovimiento(AConn: TUniConnection;
                                      AProcedimiento: TUniStoredProc);
begin
  AProcedimiento.Connection := AConn;
  AProcedimiento.StoredProcName := 'PRC_FZA_MOVIMIENTOS_ALMACEN_INSERT';
  AProcedimiento.Params.Clear;
  AProcedimiento.Params.CreateParam(ftString, 'p_NUMERO_MOV', ptInput);
  AProcedimiento.Params.CreateParam(ftString, 'p_TIPO_DOC_MOV', ptInput);
  AProcedimiento.Params.CreateParam(ftString, 'p_SERIE_DOC_MOV', ptInput);
  AProcedimiento.Params.CreateParam(ftString, 'p_NRO_DOC_MOV', ptInput);
  AProcedimiento.Params.CreateParam(ftString, 'p_LINEA_MOV', ptInput);
  AProcedimiento.Params.CreateParam(ftString, 'p_CODIGO_EMPRESA_MOV', ptInput);
  AProcedimiento.Params.CreateParam(ftString, 'p_CODIGO_ALMACEN_MOV', ptInput);
  AProcedimiento.Params.CreateParam(ftString,
    'p_CODIGO_ALMACEN_CONTRA_MOV', ptInput);
  AProcedimiento.Params.CreateParam(ftString, 'p_CODIGO_UNIDAD_MOV', ptInput);
  AProcedimiento.Params.CreateParam(ftString, 'p_TIPO_MOVIMIENTO_MOV', ptInput);
  AProcedimiento.Params.CreateParam(ftBCD, 'p_CANTIDAD_MOV', ptInput);
  AProcedimiento.Params.CreateParam(ftBCD, 'p_PRECIO_MEDIO_MOV', ptInput);
  AProcedimiento.Params.CreateParam(ftBCD, 'p_TOTAL_COSTE_MOV', ptInput);
  AProcedimiento.Params.CreateParam(ftString, 'p_USUARIO', ptInput);
  AProcedimiento.Params.CreateParam(ftString, 'p_ALMACEN_DOC', ptInput);
  AProcedimiento.Params.CreateParam(ftString, 'p_NUMOP_DOC', ptInput);
  AProcedimiento.Params.CreateParam(ftString, 'p_CODIGO_CAJA_DOC_MOV', ptInput);
  AProcedimiento.Params.CreateParam(ftString, 'p_CODCLIENTE', ptInput);
  AProcedimiento.Params.CreateParam(ftString, 'p_CODARTICULO', ptInput);
end;
procedure GenerarMovimientosDesdeDevolucionCompra(AConn: TUniConnection;
                                               const ASerieDevc, ANumDevc,
                                                     AUsuario: string);
var
  qSrc, qChk: TUniQuery;
  spIns: TUniStoredProc;
  spInsLote: TUniStoredProc;
  sCodigoEmp, sCodigoAlmCab, sCodigoAlm, sCodigoSku, sCodigoArt,
  sNumeroMov, sLinea, sLote: string;
  bEmpresaConPartidas: Boolean;
  iCount: Integer;
  dtInstanteMovimiento: TDateTime;
  rCantidad, rPrecio, rTotal: Double;
begin
  LeerCabeceraDevolucion(AConn,
                         ASerieDevc,
                         ANumDevc,
                         sCodigoEmp,
                         sCodigoAlmCab,
                         dtInstanteMovimiento);
  bEmpresaConPartidas := EmpresaReposicionActiva(AConn, sCodigoEmp);
  // Sanidad: bloquear doble generacion. Si ya hay movs de la devolucion, no
  // generamos otra vez. La reversion debe llamarse explicita antes.
  qChk := TUniQuery.Create(nil);
  try
    qChk.Connection := AConn;
    qChk.SQL.Text :=
      'SELECT COUNT(*) AS N ' +
      '  FROM fza_movimientos_almacen ' +
      ' WHERE TIPO_DOC_MOV   = :t ' +
      '   AND SERIE_DOC_MOV  = :s ' +
      '   AND NUMERO_DOC_MOV = :n';
    qChk.ParamByName('t').AsString :=
      EstrategiaDevolucionCompra.TipoDocumentoMovimientoStock;
    qChk.ParamByName('s').AsString := ASerieDevc;
    qChk.ParamByName('n').AsString := ANumDevc;
    qChk.Open;
    if qChk.FieldByName('N').AsInteger > 0 then
      raise Exception.CreateFmt(
        SErrorDevolucionCompraMovimientosYaGenerados,
        [ASerieDevc, ANumDevc]);
  finally
    FreeAndNil(qChk);
  end;
  qSrc := TUniQuery.Create(nil);
  spIns := TUniStoredProc.Create(nil);
  spInsLote := TUniStoredProc.Create(nil);
  try
    qSrc.Connection := AConn;
    // Union de dos selects:
    //   A) Lineas SIN celdas con cantidad > 0: una salida por linea.
    //   B) Celdas con cantidad > 0: una salida por celda.
    // Asi cubrimos el flujo de materializacion (que solo escribe
    // lineas) y el de edicion manual con tallas (que escribe celdas).
    qSrc.SQL.Text := SqlOrigenMovimientosDevolucionCompra;
    qSrc.ParamByName('s1').AsString      := ASerieDevc;
    qSrc.ParamByName('n1').AsString      := ANumDevc;
    qSrc.ParamByName('alm_cab1').AsString := sCodigoAlmCab;
    qSrc.ParamByName('s2').AsString      := ASerieDevc;
    qSrc.ParamByName('n2').AsString      := ANumDevc;
    qSrc.ParamByName('alm_cab2').AsString := sCodigoAlmCab;
    qSrc.Open;
    PrepararInsercionMovimiento(AConn, spIns);
    iCount := 0;
    while not qSrc.Eof do
    begin
      sCodigoSku := qSrc.FieldByName('SKU').AsString;
      sCodigoArt := qSrc.FieldByName('ARTICULO').AsString;
      sCodigoAlm := Trim(qSrc.FieldByName('ALMACEN').AsString);
      sLote := Trim(qSrc.FieldByName('LOTE').AsString);
      rCantidad  := qSrc.FieldByName('CANTIDAD').AsFloat;
      rPrecio    := qSrc.FieldByName('PRECIO').AsFloat;
      rTotal     := rCantidad * rPrecio;
      // Lineas sin SKU no pueden mover stock; las saltamos. No es
      // fatal porque pueden ser lineas de servicio o lineas en
      // construccion.
      if Trim(sCodigoSku) <> '' then
      begin
        if not SameText(sCodigoAlm, sCodigoAlmCab) then
          ExigirAlmacenSalidaDevolucionCompra(AConn, sCodigoEmp, sCodigoAlm);
        ExigirLoteSalidaDevolucionCompra(AConn, bEmpresaConPartidas,
          sCodigoArt, sLote);
        sNumeroMov := ObtenerSiguienteContador(
          AConn, 'MV', AUsuario);
      // LINEA_DEVCLIN ya viene en formato '0010', '0020', etc. Lo
      // reusamos tal cual como LINEA_MOV.
      sLinea := qSrc.FieldByName('LINEA').AsString;
      spIns.ParamByName('p_NUMERO_MOV').AsString          := sNumeroMov;
      spIns.ParamByName('p_TIPO_DOC_MOV').AsString :=
        EstrategiaDevolucionCompra.TipoDocumentoMovimientoStock;
      spIns.ParamByName('p_SERIE_DOC_MOV').AsString       := ASerieDevc;
      spIns.ParamByName('p_NRO_DOC_MOV').AsString         := ANumDevc;
      spIns.ParamByName('p_LINEA_MOV').AsString           := sLinea;
      spIns.ParamByName('p_CODIGO_EMPRESA_MOV').AsString  := sCodigoEmp;
      spIns.ParamByName('p_CODIGO_ALMACEN_MOV').AsString  := sCodigoAlm;
      spIns.ParamByName('p_CODIGO_ALMACEN_CONTRA_MOV').Clear;
      spIns.ParamByName('p_CODIGO_UNIDAD_MOV').AsString   := sCodigoSku;
      spIns.ParamByName('p_TIPO_MOVIMIENTO_MOV').AsString :=
        EstrategiaDevolucionCompra.TipoMovimientoStock;
      spIns.ParamByName('p_CANTIDAD_MOV').AsFloat         := rCantidad;
      spIns.ParamByName('p_PRECIO_MEDIO_MOV').AsFloat     := rPrecio;
      spIns.ParamByName('p_TOTAL_COSTE_MOV').AsFloat      := rTotal;
      spIns.ParamByName('p_USUARIO').AsString             := AUsuario;
      spIns.ParamByName('p_ALMACEN_DOC').AsString         := sCodigoAlm;
      spIns.ParamByName('p_NUMOP_DOC').AsString           := '';
      spIns.ParamByName('p_CODIGO_CAJA_DOC_MOV').AsString := '';
      spIns.ParamByName('p_CODCLIENTE').AsString          := '';
      spIns.ParamByName('p_CODARTICULO').AsString         := sCodigoArt;
      // F-LOTEC-013: con lote o serie, ..._INSERT_LOTE.
      EjecutarMovimientoConLote(spIns, spInsLote, sLote,
        FechaCaducidadMovimiento(qSrc),
        bEmpresaConPartidas or (qSrc.FieldByName('VINCULADA').AsInteger <> 0));
        Inc(iCount);
      end;
      qSrc.Next;
    end;
    if iCount = 0 then
      raise Exception.CreateFmt(
        SErrorDevolucionCompraSinCantidadParaMovimientos,
        [ASerieDevc, ANumDevc]);
    FecharYEncolarMovimientosDocumento(
      AConn,
      EstrategiaDevolucionCompra.TipoDocumentoMovimientoStock,
      ASerieDevc,
      ANumDevc,
      dtInstanteMovimiento,
      'DEVOLUCION_COMPRA',
      AUsuario);
  finally
    FreeAndNil(qSrc);
    FreeAndNil(spInsLote);
    FreeAndNil(spIns);
  end;
end;
procedure RevertirMovimientosDesdeDevolucionCompra(AConn: TUniConnection;
                                                 const ASerieDevc, ANumDevc,
                                                       AUsuario: string);
var
  qExec: TUniQuery;
begin
  qExec  := TUniQuery.Create(nil);
  try
    qExec.Connection  := AConn;
    qExec.SQL.Text :=
      'CALL PRC_FZA_MOVIMIENTOS_ALMACEN_DELETE_DOC(:t, :s, :n)';
    qExec.ParamByName('t').AsString :=
      EstrategiaDevolucionCompra.TipoDocumentoMovimientoStock;
    qExec.ParamByName('s').AsString := ASerieDevc;
    qExec.ParamByName('n').AsString := ANumDevc;
    qExec.ExecSQL;
  finally
    FreeAndNil(qExec);
  end;
end;
constructor TMovimientosDevolucionCompraUniDAC.Create(
  AConexion: TUniConnection);
begin
  if not Assigned(AConexion) then
    raise EArgumentNilException.Create('AConexion');
  inherited Create;
  FConexion := AConexion;
end;
procedure TMovimientosDevolucionCompraUniDAC.GenerarDesdeDevolucion(
  const ASerieDevc, ANumDevc, AUsuario: string);
begin
  GenerarMovimientosDesdeDevolucionCompra(
    FConexion, ASerieDevc, ANumDevc, AUsuario);
end;
procedure TMovimientosDevolucionCompraUniDAC.RevertirDesdeDevolucion(
  const ASerieDevc, ANumDevc, AUsuario: string);
begin
  RevertirMovimientosDesdeDevolucionCompra(
    FConexion, ASerieDevc, ANumDevc, AUsuario);
end;
procedure TMovimientosDevolucionCompraUniDAC.SincronizarDesdeDevolucion(
  const ASerieDevc, ANumDevc, AUsuario: string;
  AGenerar: Boolean);
begin
  RevertirMovimientosDesdeDevolucionCompra(
    FConexion, ASerieDevc, ANumDevc, AUsuario);
  if AGenerar then
    GenerarMovimientosDesdeDevolucionCompra(
      FConexion, ASerieDevc, ANumDevc, AUsuario);
end;
function CrearMovimientosDevolucionCompraUniDAC(
  AConexion: TUniConnection): IMovimientosDevolucionCompra;
begin
  Result := ProtegerMovimientosDevolucionCompra(
    TMovimientosDevolucionCompraUniDAC.Create(AConexion),
    TUnidadTrabajoMovimientosDevolucionCompraUniDAC.Create(AConexion));
end;

constructor TUnidadTrabajoMovimientosDevolucionCompraUniDAC.Create(
  AConexion: TUniConnection);
begin
  if not Assigned(AConexion) then
    raise EArgumentNilException.Create('AConexion');
  inherited Create;
  FConexion := AConexion;
end;

function TUnidadTrabajoMovimientosDevolucionCompraUniDAC.EstaActiva: Boolean;
begin
  Result := FConexion.InTransaction;
end;

procedure TUnidadTrabajoMovimientosDevolucionCompraUniDAC.Iniciar;
begin
  FConexion.StartTransaction;
end;

procedure TUnidadTrabajoMovimientosDevolucionCompraUniDAC.Confirmar;
begin
  FConexion.Commit;
  SolicitarProcesadoPrestaShop;
end;

procedure TUnidadTrabajoMovimientosDevolucionCompraUniDAC.Revertir;
begin
  FConexion.Rollback;
end;
end.
