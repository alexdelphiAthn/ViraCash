unit UniDataPedidosIA;

interface

uses
  inLibConexionesIntf, inLibLogIntf;

type
  TSolicitudEntregasIA = record
    Empresa, Restriccion, Usuario, Pedido, Articulo, Sku, Linea: string;
    Almacen: string;
    Cantidad: Currency;
    Fecha: TDateTime;
  end;

function PrepararEntregasIA(const AConexiones: IServicioConexiones;
  const A: TSolicitudEntregasIA; out AResumen: string): Boolean;
function GuardarEntregasIA(const AConexiones: IServicioConexiones;
  const A: TSolicitudEntregasIA; const ARevision: string;
  const ALog: IRegistroLog): string;

function UltimoPedidoCompraIA(const AConexiones: IServicioConexiones;
  const AEmpresa, AAlmacen, AProveedor: string; out AJson: string): string;
function SqlPedidosPendientesIA(AServir: Boolean = False): string;
function SqlTiendasPedidosIA: string;
function ConsultarPedidosIA(const AConexiones: IServicioConexiones;
  const AEmpresa, AAlmacen: string; out ADetalle, AExcel: string): string;

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Collections, Uni, Data.DB,
  System.JSON, UniDataDocumentosTrabajoCargaOrigenSql,
  UniDataStockConsultaRepositorio, UniDataPedidos, inLibAnalisisArticuloIA;

function UltimoPedidoCompraIA(const AConexiones: IServicioConexiones;
  const AEmpresa, AAlmacen, AProveedor: string; out AJson: string): string;
var
  Conexion: TUniConnection;
  Q: TUniQuery;

  function Campo(const Nombre: string): string;
  begin
    Result := Trim(Q.FieldByName(Nombre).AsString);
    Result := Result.Replace(#13, ' ').Replace(#10, ' ').Replace(#9, ' ');
  end;

  procedure Filtrar;
  begin
    Q.ParamByName('empresa').AsString := AEmpresa;
    Q.ParamByName('almacen').AsString := AAlmacen;
  end;

  function Lineas(const Serie, Numero, Referencia: string): string;
  var
    Filas, Columnas: TJSONArray;
    Tabla: TJSONObject;
    Total: Currency;
    Articulos: TStringList;
    Cantidad: Currency;
  begin
    // Mismo origen que Documentos de trabajo. Resuelve la talla de cada
    // celda y excluye la línea base cuando ya se contaron sus celdas.
    Q.Close;
    Q.SQL.Text := 'SELECT * FROM (' +
      SqlPrevisualizarLineasDocumentoOrigen('PC') +
      ') D WHERE (:almacen = '''' OR CODIGO_ALMACEN = :almacen) ' +
      'ORDER BY LINEA_DOCUMENTO, CODIGO_SKU, CODIGO_ALMACEN LIMIT 10001';
    Filtrar;
    Q.ParamByName('serie').AsString := Serie;
    Q.ParamByName('numero').AsString := Numero;
    Q.Open;
    Result := Referencia + sLineBreak +
      'No hay líneas de artículos visibles para este pedido en tu ámbito.';
    if not Q.IsEmpty then
    begin
      Total := 0;
      Articulos := TStringList.Create;
      Tabla := TJSONObject.Create;
      try
        Articulos.Sorted := True;
        Articulos.Duplicates := dupIgnore;
        Filas := TJSONArray.Create;
        Tabla.AddPair('filas', Filas);
        Columnas := TJSONArray.Create;
        Tabla.AddPair('columnas', Columnas);
        Columnas.Add('Artículo').Add('Descripción').Add('SKU')
          .Add('Variante').Add('Almacén').Add('Unidades pedidas');
        while not Q.Eof and (Filas.Count < 10000) do
        begin
          Cantidad := Q.FieldByName('CANTIDAD').AsCurrency;
          Total := Total + Cantidad;
          Articulos.Add(Campo('CODIGO_ARTICULO'));
          Filas.Add(TJSONArray.Create.Add(Campo('CODIGO_ARTICULO'))
            .Add(Campo('DESCRIPCION_ARTICULO')).Add(Campo('CODIGO_SKU'))
            .Add(Campo('DESCRIPCION_SKU')).Add(Campo('CODIGO_ALMACEN'))
            .Add(Double(Cantidad)));
          Q.Next;
        end;
        if not Q.Eof then
          Result := Referencia + sLineBreak +
            'Más de 10.000 líneas. Consulta el documento para ver el total.'
        else
        begin
          Result := Referencia + sLineBreak + CurrToStr(Total) +
            ' unidades pedidas · ' + IntToStr(Articulos.Count) +
            ' referencias';
          if AAlmacen <> '' then
            Result := Result + ' · solo almacén ' + AAlmacen;
          Tabla.AddPair('alcance', Result.Replace(sLineBreak, ' · '));
          Tabla.AddPair('parcial', TJSONFalse.Create);
          Tabla.AddPair('celdasRecortadas', TJSONFalse.Create);
          AJson := Tabla.ToJSON;
          if Length(AJson) > 3500000 then
          begin
            AJson := '';
            Result := Result + sLineBreak +
              'El detalle completo está en el enlace del pedido.';
          end;
        end;
      finally
        Tabla.Free;
        Articulos.Free;
      end;
    end;
  end;

  function Consultar: string;
  const
    Ambito = ' FROM fza_pedidos_compra P WHERE CODIGO_EMP_PEDC=:empresa' +
      ' AND (:almacen='''' OR CODIGO_ALM_PEDC=:almacen)' +
      ' AND COALESCE(ESTADO_PEDC,'''') NOT IN (''ANULADO'',''CANCELADO'')';
  var
    Codigo, Nombre, Serie, Numero, Cabecera, Opciones: string;
    Prioridad, Coincidencias: Integer;
  begin
    Result := 'No hay pedidos de compra de «' + AProveedor +
      '» en la empresa ' + AEmpresa + ' dentro de tu ámbito.';
    Q.SQL.Text := 'SELECT CODIGO_PRV_PEDC, MAX(RAZON_SOCIAL_PRV_PEDC) PRV,' +
      ' MIN(CASE WHEN CODIGO_PRV_PEDC=:prv THEN 0' +
      ' WHEN UPPER(TRIM(RAZON_SOCIAL_PRV_PEDC))=UPPER(:prv) THEN 1' +
      ' ELSE 2 END) PRIORIDAD' + Ambito +
      ' AND (CODIGO_PRV_PEDC=:prv OR LOCATE(UPPER(:prv),' +
      ' UPPER(RAZON_SOCIAL_PRV_PEDC))>0)' +
      ' GROUP BY CODIGO_PRV_PEDC ORDER BY PRIORIDAD, CODIGO_PRV_PEDC LIMIT 11';
    Filtrar;
    Q.ParamByName('prv').AsString := AProveedor;
    Q.Open;
    if not Q.IsEmpty then
    begin
      Codigo := Campo('CODIGO_PRV_PEDC');
      Prioridad := Q.FieldByName('PRIORIDAD').AsInteger;
      Opciones := '';
      Coincidencias := 0;
      while not Q.Eof and (Q.FieldByName('PRIORIDAD').AsInteger =
        Prioridad) do
      begin
        Inc(Coincidencias);
        if Coincidencias <= 10 then
          Opciones := Opciones + sLineBreak + Campo('CODIGO_PRV_PEDC') +
            ' · ' + Campo('PRV');
        Q.Next;
      end;
      if Coincidencias > 1 then
        Result := 'Varios proveedores coinciden. Elige el código para ' +
          'consultar su último pedido.' + Opciones
      else
      begin
        Q.Close;
        Q.SQL.Text := 'SELECT SERIE_PEDC, NUMERO_PEDC, FECHA_PEDC,' +
          ' ESTADO_PEDC, RAZON_SOCIAL_PRV_PEDC' + Ambito +
          ' AND CODIGO_PRV_PEDC=:codigo ORDER BY FECHA_PEDC DESC,' +
          ' INSTANTE_ALTA DESC, SERIE_PEDC DESC, NUMERO_PEDC DESC LIMIT 1';
        Filtrar;
        Q.ParamByName('codigo').AsString := Codigo;
        Q.Open;
        if not Q.IsEmpty then
        begin
          Serie := Campo('SERIE_PEDC');
          Numero := Campo('NUMERO_PEDC');
          Nombre := Campo('RAZON_SOCIAL_PRV_PEDC');
          Cabecera := 'PC/' + AEmpresa + '/' + Serie + '/' + Numero +
            sLineBreak + Nombre + ' · ' +
            FormatDateTime('dd/mm/yyyy', Q.FieldByName('FECHA_PEDC')
              .AsDateTime) + ' · ' + Campo('ESTADO_PEDC');
          Result := Lineas(Serie, Numero, Cabecera);
        end;
      end;
    end;
  end;

begin
  AJson := '';
  Result := 'Indica el proveedor por código o nombre y revisa la empresa.';
  if (AEmpresa <> '') and (Trim(AProveedor) <> '') and
    (Length(AProveedor) <= 120) then
  begin
    Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
    try
      Q := TUniQuery.Create(Conexion);
      Q.Connection := Conexion;
      Q.ReadOnly := True;
      Conexion.StartTransaction;
      try
        Result := Consultar;
      finally
        Conexion.Rollback;
      end;
    finally
      Conexion.Free;
    end;
  end;
end;


function OrigenPedidosIA(AServir: Boolean = False): string;
var
  Extras: string;
begin
  Extras := '';
  if AServir then
    Extras := ' L.CODIGO_UNIDAD_PEDLIN AS sku_original, ' +
      ' P.FORMA_PAGO_PED AS pago, ';
  // La ventana de stock resta traspasos y el total pendiente de pedidos.
  // Aquí distribuimos ese total una sola vez, por fecha y línea.
  Result :=
    'WITH lineas AS (' +
    ' SELECT P.CODIGO_EMP_PED AS empresa, P.SERIE_PED AS serie, ' +
    ' P.NUMERO_PED AS numero, L.LINEA_PEDLIN AS linea, ' +
    ' P.CODIGO_CLI_PED AS cliente, ' + Extras +
    ' P.FECHA_PED AS fecha, L.CODIGO_ART_PEDLIN AS articulo, ' +
    ' NULLIF(L.FECHA_ENTREGA_PEDLIN, ''0000-00-00'') AS entrega, ' +
    ' COALESCE(NULLIF(L.CODIGO_ALMACEN_PEDLIN, ''''), ' +
    ' P.CODIGO_ALM_PED) AS alm, ' + SqlSkuPedidoVenta + ' AS sku, ' +
    ' COALESCE(L.CANTIDAD_PEDLIN,0) - ' +
    ' COALESCE(L.CANTIDAD_ENTREGADA_PEDLIN,0) AS pendiente ' +
    ' FROM fza_pedidos_lineas L JOIN fza_pedidos P ' +
    ' ON P.SERIE_PED = L.SERIE_PED_PEDLIN ' +
    ' AND P.NUMERO_PED = L.NUMERO_PED_PEDLIN ' +
    ' WHERE (:empresa = '''' OR P.CODIGO_EMP_PED = :empresa) ' +
    ' AND (:almacen = '''' OR (P.CODIGO_ALM_PED = :almacen ' +
    ' AND COALESCE(NULLIF(L.CODIGO_ALMACEN_PEDLIN, ''''), ' +
    ' P.CODIGO_ALM_PED) = :almacen)) ' +
    ' AND COALESCE(L.CANTIDAD_PEDLIN,0) > ' +
    ' COALESCE(L.CANTIDAD_ENTREGADA_PEDLIN,0) ' +
    ' AND UPPER(COALESCE(P.ESTADO_PED, '''')) NOT IN ' +
    ' (''ENTREGADO'',''CANCELADO'',''CANCELADA'',''ANULADO'',''ANULADA'')' +
    ') ';
end;

function SqlTiendasPedidosIA: string;
begin
  Result := OrigenPedidosIA +
    ', referencias AS (SELECT DISTINCT empresa, articulo, sku ' +
    ' FROM lineas WHERE sku IS NOT NULL), compromisos AS (' +
    ' SELECT empresa, sku, alm, SUM(pendiente) AS pte ' +
    ' FROM lineas GROUP BY empresa, sku, alm) ' +
    ' SELECT R.empresa, R.articulo, R.sku, A.CODIGO_ALM_ALM AS alm, ' +
    ' A.NOMBRE_ALM_ALM AS tienda, COALESCE(SUM(S.CANTIDAD_STK),0) ' +
    ' AS stock, COALESCE(MAX(V.CANTIDAD_PTE_TRASPASAR),0) AS traspaso, ' +
    ' COALESCE(MAX(C.pte),0) AS pedidos FROM referencias R ' +
    ' JOIN fza_almacenes A ON A.CODIGO_EMP_ALM = R.empresa ' +
    ' AND A.ESACTIVO_ALM = ''S'' AND (:almacen = '''' OR ' +
    ' A.CODIGO_ALM_ALM = :almacen) ' +
    ' LEFT JOIN fza_articulos_stockactual S ON S.CODIGO_UNIDAD_STK = ' +
    ' R.sku AND S.CODIGO_ALM_STK = A.CODIGO_ALM_ALM ' +
    ' LEFT JOIN vi_articulos_pdte_traspaso V ON V.CODIGO_UNIDAD_SKU = ' +
    ' R.sku AND V.CODIGO_ALM_ALM = A.CODIGO_ALM_ALM ' +
    ' LEFT JOIN compromisos C ON C.empresa = R.empresa AND C.sku = ' +
    ' R.sku AND C.alm = A.CODIGO_ALM_ALM ' +
    ' GROUP BY R.empresa,R.articulo,R.sku,A.CODIGO_ALM_ALM, ' +
    ' A.NOMBRE_ALM_ALM ORDER BY R.empresa,R.articulo,R.sku,alm ' +
    ' LIMIT 50001';
end;

function SqlPedidosPendientesIA(AServir: Boolean): string;
begin
  Result := OrigenPedidosIA(AServir) +
    ', orden AS (' +
    ' SELECT X.*, SUM(X.pendiente) OVER (PARTITION BY X.sku, X.alm ' +
    ' ORDER BY COALESCE(X.entrega,X.fecha), X.fecha, X.empresa, ' +
    ' X.serie, X.numero, X.linea ROWS BETWEEN UNBOUNDED PRECEDING ' +
    ' AND CURRENT ROW) AS acumulado FROM lineas X' +
    '), saldos AS (' +
    ' SELECT S.CODIGO_UNIDAD_STK AS sku, S.CODIGO_ALM_STK AS alm, ' +
    ' SUM(S.CANTIDAD_STK) - MAX(COALESCE(V.CANTIDAD_PTE_TRASPASAR,0)) ' +
    ' AS saldo FROM fza_articulos_stockactual S ' +
    ' JOIN (SELECT DISTINCT sku, alm FROM lineas) K ' +
    ' ON K.sku = S.CODIGO_UNIDAD_STK AND K.alm = S.CODIGO_ALM_STK ' +
    ' LEFT JOIN vi_articulos_pdte_traspaso V ' +
    ' ON V.CODIGO_UNIDAD_SKU = S.CODIGO_UNIDAD_STK ' +
    ' AND V.CODIGO_ALM_ALM = S.CODIGO_ALM_STK ' +
    ' GROUP BY S.CODIGO_UNIDAD_STK,S.CODIGO_ALM_STK) ' +
    'SELECT O.*, ART.DESCRIPCION_ART AS descripcion, ' +
    ' CASE WHEN O.sku IS NULL OR A.CODIGO_ALM_ALM IS NULL ' +
    ' THEN NULL ELSE GREATEST(0,LEAST(O.pendiente, ' +
    ' COALESCE(S.saldo,0) - O.acumulado + O.pendiente)) END AS cubre ' +
    ' FROM orden O LEFT JOIN fza_almacenes A ON A.CODIGO_ALM_ALM = O.alm ' +
    ' AND A.CODIGO_EMP_ALM = O.empresa ' +
    ' LEFT JOIN fza_articulos ART ON ART.CODIGO_ART_ART = O.articulo ' +
    ' LEFT JOIN saldos S ON S.sku = O.sku AND S.alm = O.alm ' +
    ' ORDER BY COALESCE(O.entrega,O.fecha), O.fecha, O.empresa, ' +
    ' O.serie,O.numero,O.linea';
end;

type
  TLineaEntregaIA = record
    Serie, Numero, Almacen, Articulo, Sku, Linea, Cliente, Pago: string;
    Servir, Pendiente: Currency;
  end;
  TPlanEntregaIA = record
    Resumen: string;
    Lineas: TArray<TLineaEntregaIA>;
  end;

function PrepararEntregas(C: TUniConnection; const A: TSolicitudEntregasIA):
  TPlanEntregaIA;
var
  Q: TUniQuery;
  L: TLineaEntregaIA;
  Lista: TList<TLineaEntregaIA>;
  Detalle: TStringBuilder;
  Ref: string;
  Total, Resto: Currency;
  SinIdentificar, Encontradas: Integer;
  Seleccion: Boolean;

  function Campo(const Nombre: string): string;
  begin
    Result := Trim(Q.FieldByName(Nombre).AsString);
  end;

begin
  if (A.Empresa = '') or (A.Usuario = '') or (A.Fecha <> Date) or
    (A.Pedido = '') or (A.Cantidad < 0) or
    ((A.Pedido = 'todos') and ((A.Cantidad > 0) or (A.Linea <> ''))) or
    ((A.Cantidad > 0) and (A.Articulo = '') and (A.Sku = '') and
    (A.Linea = '')) or ((A.Restriccion <> '') and (A.Almacen <> '') and
    not SameText(A.Almacen, A.Restriccion)) then
    raise EArgumentException.Create('Revisa la empresa y el almacén. ' +
      'Para cantidades concreta pedido y línea, artículo o SKU.');
  Q := TUniQuery.Create(nil);
  Lista := TList<TLineaEntregaIA>.Create;
  Detalle := TStringBuilder.Create;
  try
    Total := 0;
    Resto := 0;
    SinIdentificar := 0;
    Encontradas := 0;
    Q.Connection := C;
    Q.SQL.Text := SqlPedidosPendientesIA(True);
    Q.ParamByName('empresa').AsString := A.Empresa;
    Q.ParamByName('almacen').AsString := A.Restriccion;
    Q.Open;
    while not Q.Eof do
    begin
      L.Serie := Campo('serie');
      L.Numero := Campo('numero');
      Ref := 'PE/' + A.Empresa + '/' + L.Serie + '/' + L.Numero;
      L.Almacen := Campo('alm');
      L.Articulo := Campo('articulo');
      L.Sku := Campo('sku');
      L.Linea := Campo('linea');
      L.Cliente := Campo('cliente');
      L.Pago := Campo('pago');
      Seleccion := ((A.Pedido = 'todos') or SameText(A.Pedido, Ref))
        and ((A.Articulo = '') or SameText(A.Articulo, L.Articulo))
        and ((A.Sku = '') or SameText(A.Sku, L.Sku))
        and ((A.Linea = '') or (A.Linea = L.Linea))
        and ((A.Almacen = '') or SameText(A.Almacen, L.Almacen));
      if Seleccion then
      begin
        Inc(Encontradas);
        L.Servir := Q.FieldByName('cubre').AsCurrency;
        L.Pendiente := Q.FieldByName('pendiente').AsCurrency;
        if (L.Cliente = '') or (L.Sku = '') or (L.Articulo = '') or
          (Campo('sku_original') <> L.Sku) or
          Q.FieldByName('cubre').IsNull then
        begin
          L.Servir := 0;
          Inc(SinIdentificar);
        end;
        if (A.Cantidad > 0) and (L.Servir >= A.Cantidad) then
          L.Servir := A.Cantidad;
        if (L.Servir > 0) and (L.Servir <= L.Pendiente) then
        begin
          Lista.Add(L);
          Total := Total + L.Servir;
          Detalle.AppendLine(Ref + ' · cliente ' + L.Cliente +
            ' · almacén ' + L.Almacen + ' · línea ' + L.Linea +
            ' · ' + EnlaceArticuloIA(L.Articulo) + ' · SKU ' + L.Sku +
            ' · servir ' +
            CurrToStr(L.Servir) + ' de ' + CurrToStr(L.Pendiente) +
            ' · queda ' + CurrToStr(L.Pendiente - L.Servir) +
            ' · pago ' + L.Pago);
        end;
        Resto := Resto + L.Pendiente - L.Servir;
      end;
      Q.Next;
    end;
    if (A.Cantidad > 0) and (Encontradas > 1) then
      raise EArgumentException.Create('Hay varias líneas. Indica el ' +
        'número de línea exacto del pedido.');
    if (A.Cantidad > 0) and (Total <> A.Cantidad) then
      raise EArgumentException.Create('La cantidad solicitada no está ' +
        'disponible o supera lo pendiente. No se ha servido nada.');
    Result.Lineas := Lista.ToArray;
    Result.Resumen := 'Ventas Mayor · empresa ' + A.Empresa + ' · ' +
      DateToStr(A.Fecha) + sLineBreak + 'Un albarán por pedido y ' +
      'almacén, con salida de stock. Sin envío al cliente.' + sLineBreak +
      'Unidades a servir: ' + CurrToStr(Total) +
      '. Quedarán pendientes en la selección: ' + CurrToStr(Resto) +
      '. Líneas sin identificar: ' + IntToStr(SinIdentificar) + '.' +
      sLineBreak + Detalle.ToString;
    if Lista.Count = 0 then
      Result.Resumen := 'No hay líneas con stock para esa selección. ' +
        'Revisa códigos, empresa y ceros iniciales.' + sLineBreak +
        Result.Resumen;
  finally
    Q.Free;
    Lista.Free;
    Detalle.Free;
  end;
end;

function PrepararEntregasIA(const AConexiones: IServicioConexiones;
  const A: TSolicitudEntregasIA; out AResumen: string): Boolean;
var
  C: TUniConnection;
  Plan: TPlanEntregaIA;
begin
  C := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Plan := PrepararEntregas(C, A);
    AResumen := Plan.Resumen;
    Result := Length(Plan.Lineas) > 0;
  finally
    C.Free;
  end;
end;

procedure BloquearEntregasIA(C: TUniConnection; const Plan: TPlanEntregaIA);
var
  Q: TUniQuery;
  L: TLineaEntregaIA;

  procedure Bloquear(const Sql, Primero, Segundo: string);
  begin
    Q.Close;
    Q.SQL.Text := Sql + ' FOR UPDATE';
    Q.ParamByName('p').AsString := Primero;
    Q.ParamByName('s').AsString := Segundo;
    Q.Open;
    if Q.IsEmpty then
      raise EArgumentException.Create('Ha cambiado el pedido o el stock.');
  end;

begin
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := C;
    for L in Plan.Lineas do
    begin
      Bloquear('SELECT 1 FROM fza_pedidos WHERE SERIE_PED=:p ' +
        'AND NUMERO_PED=:s', L.Serie, L.Numero);
      Bloquear('SELECT 1 FROM fza_pedidos_lineas WHERE ' +
        'SERIE_PED_PEDLIN=:p AND NUMERO_PED_PEDLIN=:s', L.Serie, L.Numero);
      Bloquear('SELECT CANTIDAD_STK FROM fza_articulos_stockactual ' +
        'WHERE CODIGO_UNIDAD_STK=:p AND CODIGO_ALM_STK=:s',
        L.Sku, L.Almacen);
    end;
  finally
    Q.Free;
  end;
end;

function CrearEntregasIA(C: TUniConnection; const A: TSolicitudEntregasIA;
  const Plan: TPlanEntregaIA; const ALog: IRegistroLog): string;
var
  L: TLineaEntregaIA;
  Grupos: TStringList;
  Grupo, Pedido: string;
  Cantidades: TList<TPair<string, Currency>>;
  Contexto: TContextoCreacionAlbaranPedido;
  Cliente: string;

  function Clave(const Linea: TLineaEntregaIA): string;
  begin
    Result := Linea.Serie + #9 + Linea.Numero + #9 + Linea.Almacen;
  end;

begin
  Grupos := TStringList.Create;
  Cantidades := TList<TPair<string, Currency>>.Create;
  try
    Grupos.CaseSensitive := True;
    for L in Plan.Lineas do
      if Grupos.IndexOf(Clave(L)) < 0 then
        Grupos.Add(Clave(L));
    Result := 'Albaranes guardados: ' + IntToStr(Grupos.Count) +
      '. Sin envío al cliente.';
    for Grupo in Grupos do
    begin
      Cantidades.Clear;
      Contexto := Default(TContextoCreacionAlbaranPedido);
      for L in Plan.Lineas do
        if Clave(L) = Grupo then
        begin
          Contexto.SeriePedido := L.Serie;
          Contexto.NumeroPedido := L.Numero;
          Contexto.CodigoAlmacen := L.Almacen;
          Contexto.Usuario := A.Usuario;
          Contexto.AlbaranNuevo.Fecha := A.Fecha;
          Contexto.AlbaranNuevo.FormaPago := L.Pago;
          Cliente := L.Cliente;
          Cantidades.Add(TPair<string, Currency>.Create(L.Linea, L.Servir));
        end;
      CrearAlbaranParcialPedido(C, Contexto, Cantidades, A.Empresa,
        Cliente, ALog);
      Pedido := 'PE/' + A.Empresa + '/' + Contexto.SeriePedido + '/' +
        Contexto.NumeroPedido;
      Result := Result + sLineBreak + Pedido + ' → AV/' + A.Empresa +
        '/' + Contexto.SerieAlbaran + '/' + Contexto.NumeroAlbaran;
    end;
  finally
    Cantidades.Free;
    Grupos.Free;
  end;
end;

function GuardarEntregasIA(const AConexiones: IServicioConexiones;
  const A: TSolicitudEntregasIA; const ARevision: string;
  const ALog: IRegistroLog): string;
var
  C: TUniConnection;
  Plan: TPlanEntregaIA;

  procedure Revisar;
  begin
    Plan := PrepararEntregas(C, A);
    if (Length(Plan.Lineas) = 0) or (Plan.Resumen <> ARevision) then
      raise EArgumentException.Create('El pedido o el stock han cambiado.' +
        ' Pide otra revisión. No se creó ningún albarán.');
  end;

begin
  C := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Revisar;
    C.StartTransaction;
    try
      // La primera lectura consistente se hace tras tomar los bloqueos.
      BloquearEntregasIA(C, Plan);
      Revisar;
      Result := CrearEntregasIA(C, A, Plan, ALog);
      if not C.InTransaction then
        raise EInvalidOpException.Create('Verifica el estado del lote.');
      C.Commit;
    except
      if C.InTransaction then
        C.Rollback;
      raise;
    end;
  finally
    C.Free;
  end;
end;

function ConsultarPedidosIA(const AConexiones: IServicioConexiones;
  const AEmpresa, AAlmacen: string; out ADetalle, AExcel: string): string;
var
  Conexion: TUniConnection;
  Q: TUniQuery;
  Lista, Clientes: TStringList;
  Texto, Filas: TStringBuilder;
  Formato: TFormatSettings;
  Tiendas: Integer;
  Linea, Ambito, Id, Extracto: string;
  Pendiente, Cubre: Currency;
  Total, Completas, Parciales, SinStock, Revisar, Incluidas: Integer;

  function Campo(const AClave: string): string;
  begin
    Result := Trim(Q.FieldByName(AClave).AsString);
    Result := Result.Replace(#13, ' ').Replace(#10, ' ').Replace(#9, ' ');
  end;

  function Numero(const AClave: string): string;
  begin
    Result := '';
    if not Q.FieldByName(AClave).IsNull then
      Result := CurrToStr(Q.FieldByName(AClave).AsCurrency, Formato);
  end;

  function Fecha(const AClave: string): string;
  begin
    Result := '';
    if not Q.FieldByName(AClave).IsNull and
      (Q.FieldByName(AClave).AsDateTime > 0) then
      Result := FormatDateTime('yyyy-mm-dd',
        Q.FieldByName(AClave).AsDateTime);
  end;

  procedure Abrir(const ASql: string);
  begin
    Q.Close;
    Q.SQL.Text := ASql;
    Q.ParamByName('empresa').AsString := AEmpresa;
    Q.ParamByName('almacen').AsString := AAlmacen;
    Q.Open;
  end;

begin
  AExcel := '';
  Formato := TFormatSettings.Invariant;
  Tiendas := 0;
  Total := 0;
  Completas := 0;
  Parciales := 0;
  SinStock := 0;
  Revisar := 0;
  Incluidas := 0;
  Extracto := '';
  Ambito := 'empresas autorizadas';
  if AEmpresa <> '' then
    Ambito := 'empresa ' + AEmpresa;
  if AAlmacen <> '' then
    Ambito := Ambito + ', almacén ' + AAlmacen;
  Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Q := TUniQuery.Create(Conexion);
    Q.Connection := Conexion;
    Q.ReadOnly := True;
    Abrir(SqlPedidosPendientesIA);
    Lista := TStringList.Create;
    Texto := TStringBuilder.Create;
    Filas := TStringBuilder.Create;
    Clientes := TStringList.Create;
    try
      Clientes.CaseSensitive := True;
      Clientes.Sorted := True;
      Clientes.Duplicates := dupIgnore;
      Lista.Sorted := True;
      Lista.Duplicates := dupIgnore;
      while not Q.Eof do
      begin
        Inc(Total);
        if (Campo('cliente') <> '') and (Campo('cliente') <> '0') then
          Clientes.Add(Campo('cliente'));
        if (Filas.Length < 3500000) and (Total <= 50000) then
          Filas.AppendLine(string.Join(#9, TArray<string>.Create('P',
            Campo('empresa'),
            Campo('serie'), Campo('numero'), Campo('linea'),
            Fecha('fecha'), Fecha('entrega'), Campo('cliente'),
            Campo('alm'), Campo('articulo'), Campo('descripcion'),
            Campo('sku'), Numero('pendiente'), Numero('cubre'))));
        Id := 'PE/' + Campo('empresa') + '/' + Campo('serie') + '/' +
          Campo('numero');
        Lista.Add(Id);
        Linea := Id + ' · línea ' + Campo('linea') + ' · pedido ' +
          Campo('fecha');
        if Campo('entrega') <> '' then
          Linea := Linea + ' · entrega ' + Campo('entrega');
        Linea := Linea + ' · almacén ' + Campo('alm') + ' · ' +
          EnlaceArticuloIA(Campo('articulo'));
        if Campo('sku') <> '' then
          Linea := Linea + ' · variante ' + Campo('sku');
        Pendiente := Q.FieldByName('pendiente').AsCurrency;
        Linea := Linea + ' · pendiente ' + CurrToStr(Pendiente);
        if Q.FieldByName('cubre').IsNull then
        begin
          Inc(Revisar);
          Linea := Linea + ' · revisar variante o almacén';
        end
        else
        begin
          Cubre := Q.FieldByName('cubre').AsCurrency;
          Linea := Linea + ' · cubre ' + CurrToStr(Cubre);
          if Cubre >= Pendiente then
            Inc(Completas)
          else
          begin
            if Cubre > 0 then
              Inc(Parciales)
            else
              Inc(SinStock);
            Linea := Linea + ' · faltan ' + CurrToStr(Pendiente - Cubre);
          end;
        end;
        if Texto.Length < 3500000 then
          Texto.AppendLine(Linea);
        if (Incluidas = Total - 1) and
          (Length(UTF8String(Extracto + Linea)) < 5600) then
        begin
          Extracto := Extracto + sLineBreak + Linea;
          Inc(Incluidas);
        end;
        Q.Next;
      end;
      if (Total > 0) and (Total <= 50000) and (Filas.Length < 3500000)
      then
      begin
        Abrir(SqlTiendasPedidosIA);
        while not Q.Eof and (Filas.Length < 3500000) do
        begin
          Inc(Tiendas);
          Filas.AppendLine(string.Join(#9, TArray<string>.Create('S',
            Campo('empresa'),
            Campo('articulo'), Campo('sku'), Campo('alm'),
            Campo('tienda'), Numero('stock'), Numero('traspaso'),
            Numero('pedidos'))));
          Q.Next;
        end;
        if (Tiendas <= 50000) and (Filas.Length < 3500000) then
          AExcel := Filas.ToString;
      end;
      ADetalle := Texto.ToString;
      if Texto.Length >= 3500000 then
        ADetalle := ADetalle + 'Detalle recortado por tamaño.';
      Result := 'Pedidos de venta · ' + Ambito + ' · ' +
        IntToStr(Lista.Count) + ' pedidos pendientes de servir.';
      if Total > 0 then
        Result := Result + Format(' De %d líneas, %d con cobertura ' +
          'completa, %d parcial, %d sin stock y %d por verificar. ' +
          'Simulación por fecha de entrega o, en su defecto, de pedido. ' +
          'Se descuentan traspasos pendientes.', [Total, Completas,
          Parciales, SinStock, Revisar]);
      if Total > 0 then
        Result := Result + Format(' %d códigos de cliente distintos ' +
          'identificados (se omiten los vacíos y el 0).', [Clientes.Count]);
      if (AExcel = '') and (Total > 0) then
        Result := Result + ' El Excel supera el límite. Acota la empresa.';
      Result := Result + ' Sin efectuar reservas.' + Extracto;
      if Incluidas < Total then
        Result := Result + sLineBreak + Format(
          'Resumen parcial. Se muestran %d de %d líneas.',
          [Incluidas, Total]);
    finally
      Clientes.Free;
      Filas.Free;
      Texto.Free;
      Lista.Free;
    end;
  finally
    Conexion.Free;
  end;
end;

end.
