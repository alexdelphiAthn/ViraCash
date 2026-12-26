{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataPedidosCompraPendientes                                }
{    Tipo:       Adaptador UniDAC                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       01/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Sincronización de pendientes y estado de pedidos de compra.              }
{******************************************************************************}
unit UniDataPedidosCompraPendientes;
interface
uses
  Uni, inLibPedidosCompraIntf;
function CrearPendientesPedidoCompraUniDAC(
  AConexion: TUniConnection): IPedidosCompraPendientes;
procedure ExigirPedidoCompraSinRecepciones(AConexion: TUniConnection;
  const ASerie, ANumero: string);
procedure RecalcularRecepcionLineaPedidoCompra(AConexion: TUniConnection;
  const ASerie, ANumero, ALinea, AUsuario: string);
procedure ReponerPendientesAlBorrarAlbaranCompra(AConexion: TUniConnection;
  const ASerie, ANumero, AUsuario: string);
procedure RecalcularEstadoPedido(AConn: TUniConnection;
  const ASeriePedc, ANumPedc, AUsuario: string);
procedure RecalcularPedidosFacturaCompra(AConexion: TUniConnection;
  const ASerieFactura, ANumeroFactura, AUsuario: string);
procedure GenerarPdteRecibirDesdePedidoInterno(
  AConn: TUniConnection;
  const ASeriePedc, ANumPedc, AUsuario: string);
procedure BorrarPdteRecibirDesdePedidoInterno(
  AConn: TUniConnection;
  const ASeriePedc, ANumPedc, ALinea: string);
function CalcularPendienteTotalInterno(AConn: TUniConnection;
  const ASeriePedc, ANumPedc: string): Double;
procedure CancelarRestoPedidoCompra(AConn: TUniConnection;
  const ASerie, ANumero, AUsuario: string);
procedure VincularArticulosProveedorDesdePedido(AConn: TUniConnection;
  const ASerie, ANumero, AUsuario: string);
implementation
uses
  System.SysUtils, Data.DB, DBAccess, inLibMsgCompras, inLibErroresBBDD;
procedure ExigirPedidoCompraSinRecepciones(AConexion: TUniConnection;
  const ASerie, ANumero: string);
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    Consulta.SQL.Text :=
      'SELECT SERIE_PEDC FROM fza_pedidos_compra ' +
      ' WHERE SERIE_PEDC = :s AND NUMERO_PEDC = :n FOR UPDATE';
    Consulta.ParamByName('s').AsString := ASerie;
    Consulta.ParamByName('n').AsString := ANumero;
    Consulta.Open;
    if Consulta.IsEmpty then
      Abort;
    Consulta.Close;
    Consulta.SQL.Text :=
      'SELECT LINEA_ALBCLIN FROM fza_albaranes_compra_lineas ' +
      ' WHERE SERIE_PEDC_ALBCLIN = :s AND NUMERO_PEDC_ALBCLIN = :n ' +
      ' LIMIT 1 FOR UPDATE';
    Consulta.ParamByName('s').AsString := ASerie;
    Consulta.ParamByName('n').AsString := ANumero;
    Consulta.Open;
    if not Consulta.IsEmpty then
      raise EValidacionBBDD.CreateFmt(
        SPedidoCompraConRecepcionesNoBorrable, [ASerie, ANumero]);
  finally
    Consulta.Free;
  end;
end;

// Al borrar el albarán completo todavía existen sus líneas. Al cambiar
// una línea individual se suman las recepciones que ya están grabadas.
function SqlAsignarCantidadRecibida(const AFiltroAlbaran: string): string;
begin
  Result :=
    ' SET P.CANTIDAD_RECIBIDA_PEDCLIN = COALESCE((' +
    '       SELECT SUM(R.CANTIDAD_ALBCLIN) ' +
    '         FROM fza_albaranes_compra_lineas R ' +
    '         JOIN fza_albaranes_compra A ' +
    '           ON A.SERIE_ALBC = R.SERIE_ALBC_ALBCLIN ' +
    '          AND A.NUMERO_ALBC = R.NUMERO_ALBC_ALBCLIN ' +
    '        WHERE R.SERIE_PEDC_ALBCLIN = P.SERIE_PEDC_PEDCLIN ' +
    '          AND R.NUMERO_PEDC_ALBCLIN = P.NUMERO_PEDC_PEDCLIN ' +
    '          AND R.LINEA_PEDC_ALBCLIN = P.LINEA_PEDCLIN ' +
    AFiltroAlbaran +
    '          AND COALESCE(A.ESTADO_ALBC, '''') <> ''CANCELADO'' ' +
    '     ), 0), ' +
    '     P.USUARIO_MODIF = :usuario, P.INSTANTE_MODIF = NOW() ';
end;

procedure RecalcularRecepcionLineaPedidoCompra(AConexion: TUniConnection;
  const ASerie, ANumero, ALinea, AUsuario: string);
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    Consulta.SQL.Text :=
      'SELECT SERIE_PEDC FROM fza_pedidos_compra ' +
      ' WHERE SERIE_PEDC = :sp AND NUMERO_PEDC = :np FOR UPDATE';
    Consulta.ParamByName('sp').AsString := ASerie;
    Consulta.ParamByName('np').AsString := ANumero;
    Consulta.Open;
    if not Consulta.IsEmpty then
    begin
      Consulta.Close;
      Consulta.SQL.Text :=
        'UPDATE fza_pedidos_compra_lineas P ' +
        SqlAsignarCantidadRecibida('') +
        ' WHERE P.SERIE_PEDC_PEDCLIN = :sp ' +
        '   AND P.NUMERO_PEDC_PEDCLIN = :np AND P.LINEA_PEDCLIN = :lp';
      Consulta.ParamByName('sp').AsString := ASerie;
      Consulta.ParamByName('np').AsString := ANumero;
      Consulta.ParamByName('lp').AsString := ALinea;
      Consulta.ParamByName('usuario').AsString := AUsuario;
      Consulta.ExecSQL;
      GenerarPdteRecibirDesdePedidoInterno(
        AConexion, ASerie, ANumero, AUsuario);
      RecalcularEstadoPedido(AConexion, ASerie, ANumero, AUsuario);
    end;
  finally
    Consulta.Free;
  end;
end;

procedure ReponerPendientesAlBorrarAlbaranCompra(AConexion: TUniConnection;
  const ASerie, ANumero, AUsuario: string);
var
  Pedidos, Consulta: TUniQuery;
  SeriePedido, NumeroPedido: string;
begin
  Pedidos := TUniQuery.Create(nil);
  try
    Consulta := TUniQuery.Create(nil);
    try
      Pedidos.Connection := AConexion;
      Consulta.Connection := AConexion;
      Pedidos.SQL.Text :=
        'SELECT P.SERIE_PEDC, P.NUMERO_PEDC FROM fza_pedidos_compra P ' +
        ' JOIN (SELECT DISTINCT SERIE_PEDC_ALBCLIN, NUMERO_PEDC_ALBCLIN ' +
        '         FROM fza_albaranes_compra_lineas ' +
        '        WHERE SERIE_ALBC_ALBCLIN = :s ' +
        '          AND NUMERO_ALBC_ALBCLIN = :n) R ' +
        '   ON R.SERIE_PEDC_ALBCLIN = P.SERIE_PEDC ' +
        '  AND R.NUMERO_PEDC_ALBCLIN = P.NUMERO_PEDC ' +
        ' ORDER BY P.SERIE_PEDC, P.NUMERO_PEDC FOR UPDATE';
      Pedidos.ParamByName('s').AsString := ASerie;
      Pedidos.ParamByName('n').AsString := ANumero;
      Pedidos.Open;
      while not Pedidos.Eof do
      begin
        SeriePedido := Pedidos.FieldByName('SERIE_PEDC').AsString;
        NumeroPedido := Pedidos.FieldByName('NUMERO_PEDC').AsString;
        Consulta.SQL.Text :=
          'UPDATE fza_pedidos_compra_lineas P ' +
          ' JOIN (SELECT DISTINCT LINEA_PEDC_ALBCLIN AS LINEA ' +
          '         FROM fza_albaranes_compra_lineas ' +
          '        WHERE SERIE_ALBC_ALBCLIN = :s ' +
          '          AND NUMERO_ALBC_ALBCLIN = :n ' +
          '          AND SERIE_PEDC_ALBCLIN = :sp ' +
          '          AND NUMERO_PEDC_ALBCLIN = :np) D ' +
          '   ON D.LINEA = P.LINEA_PEDCLIN ' +
          SqlAsignarCantidadRecibida(
            ' AND (A.SERIE_ALBC <> :s OR A.NUMERO_ALBC <> :n) ') +
          ' WHERE P.SERIE_PEDC_PEDCLIN = :sp ' +
          '   AND P.NUMERO_PEDC_PEDCLIN = :np';
        Consulta.ParamByName('s').AsString := ASerie;
        Consulta.ParamByName('n').AsString := ANumero;
        Consulta.ParamByName('sp').AsString := SeriePedido;
        Consulta.ParamByName('np').AsString := NumeroPedido;
        Consulta.ParamByName('usuario').AsString := AUsuario;
        Consulta.ExecSQL;
        GenerarPdteRecibirDesdePedidoInterno(
          AConexion, SeriePedido, NumeroPedido, AUsuario);
        RecalcularEstadoPedido(
          AConexion, SeriePedido, NumeroPedido, AUsuario);
        Pedidos.Next;
      end;
    finally
      Consulta.Free;
    end;
  finally
    Pedidos.Free;
  end;
end;

procedure VincularArticulosProveedorDesdePedido(AConn: TUniConnection;
  const ASerie, ANumero, AUsuario: string);
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConn;
    // Un pedido acredita la relacion y el modelo, nunca una compra real.
    Consulta.SQL.Text :=
      'INSERT INTO fza_articulos_proveedores (' +
      'CODIGO_PRV_AP, CODIGO_ART_AP, REF_PROVEEDOR_AP, ' +
      'ESPROVEEDORPRINCIPAL_AP, INSTANTE_ALTA, USUARIO_ALTA, ' +
      'INSTANTE_MODIF, USUARIO_MODIF) ' +
      'SELECT X.PROVEEDOR, X.ARTICULO, NULLIF(X.MODELO, ''''), ' +
      'CASE WHEN EXISTS (' +
      'SELECT 1 FROM fza_articulos_proveedores AP ' +
      'WHERE AP.CODIGO_ART_AP = X.ARTICULO ' +
      'AND AP.ESPROVEEDORPRINCIPAL_AP = ''S'') ' +
      'THEN ''N'' ELSE ''S'' END, NOW(), :USUARIO, NOW(), :USUARIO ' +
      'FROM (' +
      'SELECT P.CODIGO_PRV_PEDC AS PROVEEDOR, ' +
      'L.CODIGO_ART_PEDCLIN AS ARTICULO, ' +
      'TRIM(L.REF_PRV_PEDCLIN) AS MODELO, ' +
      'ROW_NUMBER() OVER (PARTITION BY L.CODIGO_ART_PEDCLIN ' +
      'ORDER BY (COALESCE(TRIM(L.REF_PRV_PEDCLIN), '''') <> '''') ' +
      'DESC, CAST(L.LINEA_PEDCLIN AS UNSIGNED) DESC) AS POSICION ' +
      'FROM fza_pedidos_compra P ' +
      'JOIN fza_pedidos_compra_lineas L ' +
      'ON L.SERIE_PEDC_PEDCLIN = P.SERIE_PEDC ' +
      'AND L.NUMERO_PEDC_PEDCLIN = P.NUMERO_PEDC ' +
      'JOIN fza_articulos A ON A.CODIGO_ART_ART = L.CODIGO_ART_PEDCLIN ' +
      'WHERE P.SERIE_PEDC = :SERIE AND P.NUMERO_PEDC = :NUMERO ' +
      'AND P.ESTADO_PEDC <> ''CANCELADO'' ' +
      'AND COALESCE(TRIM(P.CODIGO_PRV_PEDC), '''') NOT IN ('''', ''0'') ' +
      'AND (COALESCE(L.CANTIDAD_PEDCLIN, 0) > 0 OR EXISTS (' +
      'SELECT 1 FROM fza_pedidos_compra_celdas C ' +
      'WHERE C.SERIE_PEDC_PEDCCEL = P.SERIE_PEDC ' +
      'AND C.NUMERO_PEDC_PEDCCEL = P.NUMERO_PEDC ' +
      'AND C.LINEA_PEDC_PEDCCEL = L.LINEA_PEDCLIN ' +
      'AND C.CANTIDAD_PEDCCEL > 0))) X WHERE X.POSICION = 1 ' +
      'ON DUPLICATE KEY UPDATE ' +
      'REF_PROVEEDOR_AP = COALESCE(VALUES(REF_PROVEEDOR_AP), ' +
      'REF_PROVEEDOR_AP), ' +
      'INSTANTE_MODIF = NOW(), USUARIO_MODIF = VALUES(USUARIO_MODIF)';
    Consulta.ParamByName('SERIE').AsString := ASerie;
    Consulta.ParamByName('NUMERO').AsString := ANumero;
    Consulta.ParamByName('USUARIO').AsString := AUsuario;
    Consulta.Execute;
  finally
    Consulta.Free;
  end;
end;
procedure CancelarRestoPedidoCompra(AConn: TUniConnection;
  const ASerie, ANumero, AUsuario: string);
var
  Consulta: TUniQuery;
  Propia: Boolean;
begin
  Consulta := TUniQuery.Create(nil);
  Propia := not AConn.InTransaction;
  try
    if Propia then
      AConn.StartTransaction;
    try
      Consulta.Connection := AConn;
      Consulta.SQL.Text :=
        'UPDATE fza_pedidos_compra SET ESTADO_PEDC = ''CANCELADO'', ' +
        'USUARIO_MODIF = :USUARIO, INSTANTE_MODIF = NOW() ' +
        'WHERE SERIE_PEDC = :SERIE AND NUMERO_PEDC = :NUMERO ' +
        'AND ESTADO_PEDC = ''PARCIAL''';
      Consulta.ParamByName('SERIE').AsString := ASerie;
      Consulta.ParamByName('NUMERO').AsString := ANumero;
      Consulta.ParamByName('USUARIO').AsString := AUsuario;
      Consulta.Execute;
      if Consulta.RowsAffected > 0 then
      begin
        Consulta.SQL.Text :=
          'UPDATE fza_pedidos_compra_lineas ' +
          'SET CANTIDAD_A_RECIBIR_PEDCLIN = 0 ' +
          'WHERE SERIE_PEDC_PEDCLIN = :SERIE AND NUMERO_PEDC_PEDCLIN = :NUMERO ' +
          'AND CANTIDAD_A_RECIBIR_PEDCLIN <> 0';
        Consulta.ParamByName('SERIE').AsString := ASerie;
        Consulta.ParamByName('NUMERO').AsString := ANumero;
        Consulta.Execute;
        BorrarPdteRecibirDesdePedidoInterno(AConn, ASerie, ANumero, '');
      end;
      if Propia then
        AConn.Commit;
    except
      if Propia and AConn.InTransaction then
        AConn.Rollback;
      raise;
    end;
  finally
    Consulta.Free;
  end;
end;

type
  TPedidosCompraPendientesUniDAC = class(
    TInterfacedObject, IPedidosCompraPendientes)
  private
    FConexion: TUniConnection;
  public
    constructor Create(AConexion: TUniConnection);
    procedure GenerarPdteRecibirDesdePedido(
      const ASeriePedc, ANumPedc, AUsuario: string);
    procedure BorrarPdteRecibirDesdePedido(
      const ASeriePedc, ANumPedc: string;
      const ALinea: string = '');
    function CalcularPendienteTotal(
      const ASeriePedc, ANumPedc: string): Double;
  end;
// FZ-ISSUE-931: un borrador no completa la facturación del pedido.
// Se comprueban las líneas para admitir albaranes con varios pedidos.
function PedidoCompraFacturado(AConexion: TUniConnection;
  const ASerie, ANumero: string): Boolean;
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    Consulta.SQL.Text :=
      'SELECT COUNT(*) AS TOTAL, ' +
      ' SUM(CASE WHEN L.ESFACTURADA_ALBCLIN = ''S'' ' +
      ' AND F.ESTADO_FACC IN (''CERRADA'', ''CONTABILIZADA'', ''PAGADA'') ' +
      ' THEN 1 ELSE 0 END) AS FACTURADAS ' +
      ' FROM fza_albaranes_compra_lineas L ' +
      ' JOIN fza_albaranes_compra A ' +
      ' ON A.SERIE_ALBC = L.SERIE_ALBC_ALBCLIN ' +
      ' AND A.NUMERO_ALBC = L.NUMERO_ALBC_ALBCLIN ' +
      ' LEFT JOIN fza_facturas_compra F ' +
      ' ON F.SERIE_FACC = L.SERIE_FAC_ALBCLIN ' +
      ' AND F.NUMERO_FACC = L.NUMERO_FAC_ALBCLIN ' +
      ' WHERE L.SERIE_PEDC_ALBCLIN = :SERIE ' +
      ' AND L.NUMERO_PEDC_ALBCLIN = :NUMERO ' +
      ' AND COALESCE(A.ESTADO_ALBC, '''') <> ''CANCELADO''';
    Consulta.ParamByName('SERIE').AsString := ASerie;
    Consulta.ParamByName('NUMERO').AsString := ANumero;
    Consulta.Open;
    Result := (Consulta.FieldByName('TOTAL').AsInteger > 0) and
      (Consulta.FieldByName('TOTAL').AsInteger =
       Consulta.FieldByName('FACTURADAS').AsInteger);
  finally
    Consulta.Free;
  end;
end;

procedure RecalcularPedidosFacturaCompra(AConexion: TUniConnection;
  const ASerieFactura, ANumeroFactura, AUsuario: string);
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    // El origen de las líneas permite buscar por la clave de la factura,
    // incluso después de desvincular los albaranes durante su borrado.
    Consulta.SQL.Text :=
      'SELECT DISTINCT L.SERIE_PEDC_ALBCLIN, L.NUMERO_PEDC_ALBCLIN ' +
      ' FROM fza_facturas_compra_lineas F ' +
      ' JOIN fza_albaranes_compra_lineas L ' +
      ' ON L.SERIE_ALBC_ALBCLIN = F.SERIE_ALBC_FACCLIN ' +
      ' AND L.NUMERO_ALBC_ALBCLIN = F.NUMERO_ALBC_FACCLIN ' +
      ' AND (L.LINEA_ALBCLIN = F.LINEA_ALBC_FACCLIN ' +
      ' OR NULLIF(F.LINEA_ALBC_FACCLIN, '''') IS NULL) ' +
      ' WHERE F.SERIE_FACC_FACCLIN = :SERIE ' +
      ' AND F.NUMERO_FACC_FACCLIN = :NUMERO ' +
      ' AND COALESCE(L.SERIE_PEDC_ALBCLIN, '''') <> '''' ' +
      ' AND COALESCE(L.NUMERO_PEDC_ALBCLIN, '''') <> '''' ' +
      ' ORDER BY L.SERIE_PEDC_ALBCLIN, L.NUMERO_PEDC_ALBCLIN';
    Consulta.ParamByName('SERIE').AsString := ASerieFactura;
    Consulta.ParamByName('NUMERO').AsString := ANumeroFactura;
    Consulta.Open;
    while not Consulta.Eof do
    begin
      RecalcularEstadoPedido(AConexion,
        Consulta.FieldByName('SERIE_PEDC_ALBCLIN').AsString,
        Consulta.FieldByName('NUMERO_PEDC_ALBCLIN').AsString, AUsuario);
      Consulta.Next;
    end;
  finally
    Consulta.Free;
  end;
end;

// Recalcula ESTADO_PEDC en funcion de la cantidad pendiente total. Lo
// pendiente se mide línea a línea: lo recibido de más en una no completa
// otra (FZ-ISSUE-2415).
// Reglas:
//   * Pedido sin lineas o cancelado por el usuario: no se toca.
//   * Recibido por completo: RECIBIDO; si está facturado, FACTURADO.
//   * Algo recibido pero no todo: PARCIAL.
//   * Nada recibido: ABIERTO.
procedure RecalcularEstadoPedido(AConn: TUniConnection;
                                  const ASeriePedc, ANumPedc,
                                        AUsuario: string);
var
  q: TUniQuery;
  rPedida, rRecibida, rPendiente: Double;
  sEstado, sEstadoActual: string;
begin
  q := TUniQuery.Create(nil);
  try
    q.Connection := AConn;
    q.SQL.Text :=
      'SELECT IFNULL(SUM(CANTIDAD_PEDCLIN),0)           AS PEDIDA, ' +
      '       IFNULL(SUM(CANTIDAD_RECIBIDA_PEDCLIN),0)  AS RECIBIDA, ' +
      '       IFNULL(SUM(GREATEST(CANTIDAD_PEDCLIN - ' +
      '         IFNULL(CANTIDAD_RECIBIDA_PEDCLIN,0),0)),0) AS PENDIENTE ' +
      '  FROM fza_pedidos_compra_lineas ' +
      ' WHERE SERIE_PEDC_PEDCLIN  = :s ' +
      '   AND NUMERO_PEDC_PEDCLIN = :n';
    q.ParamByName('s').AsString := ASeriePedc;
    q.ParamByName('n').AsString := ANumPedc;
    q.Open;
    rPedida   := q.FieldByName('PEDIDA').AsFloat;
    rRecibida := q.FieldByName('RECIBIDA').AsFloat;
    rPendiente := q.FieldByName('PENDIENTE').AsFloat;
    q.Close;
    q.SQL.Text :=
      'SELECT ESTADO_PEDC FROM fza_pedidos_compra ' +
      ' WHERE SERIE_PEDC = :s AND NUMERO_PEDC = :n';
    q.ParamByName('s').AsString := ASeriePedc;
    q.ParamByName('n').AsString := ANumPedc;
    q.Open;
    if not q.Eof then
    begin
      sEstadoActual := UpperCase(Trim(
        q.FieldByName('ESTADO_PEDC').AsString));
      q.Close;
      // Un pedido cancelado por el usuario conserva su estado.
      if sEstadoActual <> 'CANCELADO' then
      begin
        if rPedida <= 0 then
          sEstado := 'ABIERTO'
        else if rPendiente <= 0.000001 then
        begin
          sEstado := 'RECIBIDO';
          if PedidoCompraFacturado(AConn, ASeriePedc, ANumPedc) then
            sEstado := 'FACTURADO';
        end
        else if rRecibida > 0 then
          sEstado := 'PARCIAL'
        else
          sEstado := 'ABIERTO';
        if sEstado <> sEstadoActual then
        begin
          q.SQL.Text :=
            'UPDATE fza_pedidos_compra ' +
            '   SET ESTADO_PEDC    = :e, ' +
            '       USUARIO_MODIF  = :u, ' +
            '       INSTANTE_MODIF = NOW() ' +
            ' WHERE SERIE_PEDC = :s AND NUMERO_PEDC = :n';
          q.ParamByName('e').AsString := sEstado;
          q.ParamByName('u').AsString := AUsuario;
          q.ParamByName('s').AsString := ASeriePedc;
          q.ParamByName('n').AsString := ANumPedc;
          q.ExecSQL;
        end;
      end;
    end;
  finally
    FreeAndNil(q);
  end;
end;
procedure BorrarPdteRecibirDesdePedidoInterno(AConn: TUniConnection;
                                        const ASeriePedc, ANumPedc: string;
                                        const ALinea: string);
var
  q: TUniQuery;
begin
  q := TUniQuery.Create(nil);
  try
    q.Connection := AConn;
    if ALinea = '' then
    begin
      q.SQL.Text :=
        'DELETE FROM fza_articulos_pdte_recibir ' +
        ' WHERE SERIE_DOC_PDR  = :s ' +
        '   AND NUMERO_DOC_PDR = :n';
      q.ParamByName('s').AsString := ASeriePedc;
      q.ParamByName('n').AsString := ANumPedc;
    end
    else
    begin
      q.SQL.Text :=
        'DELETE FROM fza_articulos_pdte_recibir ' +
        ' WHERE SERIE_DOC_PDR  = :s ' +
        '   AND NUMERO_DOC_PDR = :n ' +
        '   AND LINEA_PDR      = :l';
      q.ParamByName('s').AsString  := ASeriePedc;
      q.ParamByName('n').AsString  := ANumPedc;
      q.ParamByName('l').AsInteger := StrToIntDef(ALinea, 0);
    end;
    q.ExecSQL;
  finally
    FreeAndNil(q);
  end;
end;
procedure GenerarPdteRecibirDesdePedidoInterno(AConn: TUniConnection;
                                         const ASeriePedc, ANumPedc,
                                               AUsuario: string);
var
  q, qIns: TUniQuery;
  sSku, sArt, sAlm, sPrv, sEmp: string;
  rPendiente, rPrecio: Double;
  iLinea: Integer;
  dFechaPed, dFechaPrev: TDateTime;
  bFechaPrevNull: Boolean;
begin
  // Borramos todo lo que habia y reinsertamos. Mucho mas simple que un
  // diff y los pedidos no suelen tener mas de unas decenas de lineas.
  BorrarPdteRecibirDesdePedidoInterno(
    AConn, ASeriePedc, ANumPedc, '');
  q    := TUniQuery.Create(nil);
  qIns := TUniQuery.Create(nil);
  try
    dFechaPrev := 0;
    q.Connection    := AConn;
    qIns.Connection := AConn;
    q.SQL.Text :=
      'SELECT L.LINEA_PEDCLIN, L.CODIGO_UNIDAD_PEDCLIN, ' +
      '       L.CODIGO_ART_PEDCLIN, ' +
      '       IFNULL(NULLIF(L.CODIGO_ALMACEN_PEDCLIN, ''''), ' +
      '              P.CODIGO_ALM_PEDC) AS ALM_EFE, ' +
      '       L.CANTIDAD_PEDCLIN - IFNULL(L.CANTIDAD_RECIBIDA_PEDCLIN,0) AS ' +
      'PENDIENTE, ' +
      '       CASE WHEN IFNULL(P.ESIVA_EXENTO_INTRACOMUNITARIO_PEDC, ''N'') ' +
      '<> ''S'' ' +
      '             AND IFNULL(P.ESIVA_RECARGO_COMPRAS_PEDC, ''N'') = ''S'' ' +
      '            THEN L.PRECIO_COMPRA_SIVA_ARTICULO_PEDCLIN * ' +
      '              (1 + (IFNULL(L.PORCENTAJE_IVA_PEDCLIN, 0) + ' +
      '                CASE IFNULL(L.TIPO_IVA_ARTICULO_PEDCLIN, ''N'') ' +
      '                  WHEN ''N'' THEN IFNULL(V.PORCENTAJE_NORMAL_RE_IVA, 0) '
        +
      '                  WHEN ''R'' THEN ' +
      'IFNULL(V.PORCENTAJE_REDUCIDO_RE_IVA, 0) ' +
      '                  WHEN ''S'' THEN ' +
      'IFNULL(V.PORCENTAJE_SUPERREDUCIDO_RE_IVA, 0) ' +
      '                  WHEN ''E'' THEN IFNULL(V.PORCENTAJE_EXENTO_RE_IVA, 0) '
        +
      '                  ELSE 0 END) / 100) ' +
      '            ELSE L.PRECIO_COMPRA_SIVA_ARTICULO_PEDCLIN END * ' +
      '       CASE WHEN IFNULL(P.TOTAL_BRUTO_PEDC, 0) > 0 THEN ' +
      '              GREATEST(0, 1 - CASE ' +
      '                WHEN IFNULL(P.TOTAL_DTO_COMERCIAL_PEDC, 0) <> 0 ' +
      '                THEN IFNULL(P.TOTAL_DTO_COMERCIAL_PEDC, 0) / ' +
      'P.TOTAL_BRUTO_PEDC ' +
      '                ELSE IFNULL(P.PORCENTAJE_DTO_COMERCIAL_PEDC, 0) / 100 ' +
      'END) ' +
      '            ELSE GREATEST(0, 1 - ' +
      'IFNULL(P.PORCENTAJE_DTO_COMERCIAL_PEDC, 0) / 100) ' +
      '       END * (1 - IFNULL(L.PORCENTAJE_DTO_PEDCLIN, 0) / 100) ' +
      '       AS PRECIO, ' +
      '       P.CODIGO_PRV_PEDC, P.CODIGO_EMP_PEDC, ' +
      '       P.FECHA_PEDC, P.FECHA_PREVISTA_PEDC ' +
      '  FROM fza_pedidos_compra_lineas L ' +
      '  JOIN fza_pedidos_compra P ' +
      '    ON P.SERIE_PEDC  = L.SERIE_PEDC_PEDCLIN ' +
      '   AND P.NUMERO_PEDC = L.NUMERO_PEDC_PEDCLIN ' +
      '  LEFT JOIN fza_ivas V ON V.CODIGO_IVA = P.CODIGO_IVA_PEDC ' +
      ' WHERE L.SERIE_PEDC_PEDCLIN  = :s ' +
      '   AND L.NUMERO_PEDC_PEDCLIN = :n ' +
      '   AND L.CODIGO_UNIDAD_PEDCLIN IS NOT NULL ' +
      '   AND L.CODIGO_UNIDAD_PEDCLIN <> '''' ' +
      '   AND P.ESTADO_PEDC <> ''CANCELADO'' ' +
      '   AND L.CANTIDAD_PEDCLIN - IFNULL(L.CANTIDAD_RECIBIDA_PEDCLIN,0) > 0';
    q.ParamByName('s').AsString := ASeriePedc;
    q.ParamByName('n').AsString := ANumPedc;
    q.Open;
    while not q.Eof do
    begin
      iLinea     := StrToIntDef(q.FieldByName('LINEA_PEDCLIN').AsString, 0);
      sSku       := q.FieldByName('CODIGO_UNIDAD_PEDCLIN').AsString;
      sArt       := q.FieldByName('CODIGO_ART_PEDCLIN').AsString;
      sAlm       := q.FieldByName('ALM_EFE').AsString;
      rPendiente := q.FieldByName('PENDIENTE').AsFloat;
      rPrecio    := q.FieldByName('PRECIO').AsFloat;
      sPrv       := q.FieldByName('CODIGO_PRV_PEDC').AsString;
      sEmp       := q.FieldByName('CODIGO_EMP_PEDC').AsString;
      // Fecha pedido: si la cabecera no tiene fecha, usamos hoy.
      if q.FieldByName('FECHA_PEDC').IsNull then
        dFechaPed := Date
      else
        dFechaPed := q.FieldByName('FECHA_PEDC').AsDateTime;
      bFechaPrevNull := q.FieldByName('FECHA_PREVISTA_PEDC').IsNull;
      if not bFechaPrevNull then
        dFechaPrev := q.FieldByName('FECHA_PREVISTA_PEDC').AsDateTime;
      // Defensa: sin almacen no podemos enganchar el compromiso a ningun
      // sitio. Saltamos esa linea — el usuario corrige y vuelve a grabar.
      if (sSku <> '') and (sAlm <> '') and (rPendiente > 0) then
      begin
        qIns.SQL.Text :=
          'INSERT INTO fza_articulos_pdte_recibir ' +
          '  (CODIGO_UNIDAD_PDR, CODIGO_ALM_PDR, ' +
          '   SERIE_DOC_PDR, NUMERO_DOC_PDR, LINEA_PDR, ' +
          '   CODIGO_ART_PDR, CODIGO_PRV_PDR, CODIGO_EMP_PDR, ' +
          '   CANTIDAD_PDR, PRECIO_COMPRA_PDR, FECHA_PEDIDO_PDR, ' +
          '   FECHA_PREVISTA_PDR, INSTANTE_ALTA, USUARIO_ALTA, ' +
          '   INSTANTE_MODIF, USUARIO_MODIF) ' +
          'VALUES (:sku, :alm, :s, :n, :l, :art, :prv, :emp, ' +
          '        :qty, :pre, :fped, :fprev, NOW(), :u, NOW(), :u) ' +
          'ON DUPLICATE KEY UPDATE ' +
          '  CANTIDAD_PDR        = :qty, ' +
          '  PRECIO_COMPRA_PDR   = :pre, ' +
          '  FECHA_PEDIDO_PDR    = :fped, ' +
          '  FECHA_PREVISTA_PDR  = :fprev, ' +
          '  INSTANTE_MODIF      = NOW(), ' +
          '  USUARIO_MODIF       = :u';
        qIns.ParamByName('sku').AsString := sSku;
        qIns.ParamByName('alm').AsString := sAlm;
        qIns.ParamByName('s').AsString := ASeriePedc;
        qIns.ParamByName('n').AsString := ANumPedc;
        qIns.ParamByName('l').AsInteger := iLinea;
        qIns.ParamByName('art').AsString := sArt;
        qIns.ParamByName('prv').AsString := sPrv;
        qIns.ParamByName('emp').AsString := sEmp;
        qIns.ParamByName('qty').AsFloat := rPendiente;
        qIns.ParamByName('pre').AsFloat := rPrecio;
        qIns.ParamByName('fped').AsDateTime := dFechaPed;
        if bFechaPrevNull then
          qIns.ParamByName('fprev').Clear
        else
          qIns.ParamByName('fprev').AsDateTime := dFechaPrev;
        qIns.ParamByName('u').AsString := AUsuario;
        qIns.ExecSQL;
      end;
      q.Next;
    end;
  finally
    FreeAndNil(q);
    FreeAndNil(qIns);
  end;
end;
function CalcularPendienteTotalInterno(AConn: TUniConnection;
                                 const ASeriePedc, ANumPedc: string): Double;
var
  q: TUniQuery;
begin
  q := TUniQuery.Create(nil);
  try
    q.Connection := AConn;
    q.SQL.Text :=
      'SELECT IFNULL(SUM(GREATEST(CANTIDAD_PEDCLIN - ' +
      '         IFNULL(CANTIDAD_RECIBIDA_PEDCLIN,0),0)),0) AS PEND ' +
      '  FROM fza_pedidos_compra_lineas ' +
      ' WHERE SERIE_PEDC_PEDCLIN  = :s ' +
      '   AND NUMERO_PEDC_PEDCLIN = :n';
    q.ParamByName('s').AsString := ASeriePedc;
    q.ParamByName('n').AsString := ANumPedc;
    q.Open;
    Result := q.FieldByName('PEND').AsFloat;
  finally
    FreeAndNil(q);
  end;
end;
// Mayor numero de linea (LINEA_ALBCLIN) ya presente en un albaran de
// compra; 0 si no tiene lineas. Sirve para continuar la numeracion al
// incorporar lineas a un albaran existente.
constructor TPedidosCompraPendientesUniDAC.Create(
  AConexion: TUniConnection);
begin
  inherited Create;
  FConexion := AConexion;
end;
procedure TPedidosCompraPendientesUniDAC.
  GenerarPdteRecibirDesdePedido(
  const ASeriePedc, ANumPedc, AUsuario: string);
begin
  GenerarPdteRecibirDesdePedidoInterno(
    FConexion, ASeriePedc, ANumPedc, AUsuario);
end;
procedure TPedidosCompraPendientesUniDAC.
  BorrarPdteRecibirDesdePedido(
  const ASeriePedc, ANumPedc, ALinea: string);
begin
  BorrarPdteRecibirDesdePedidoInterno(
    FConexion, ASeriePedc, ANumPedc, ALinea);
end;
function TPedidosCompraPendientesUniDAC.CalcularPendienteTotal(
  const ASeriePedc, ANumPedc: string): Double;
begin
  Result := CalcularPendienteTotalInterno(
    FConexion, ASeriePedc, ANumPedc);
end;
function CrearPendientesPedidoCompraUniDAC(
  AConexion: TUniConnection): IPedidosCompraPendientes;
begin
  Result := TPedidosCompraPendientesUniDAC.Create(AConexion);
end;
end.
