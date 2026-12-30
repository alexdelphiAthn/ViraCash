unit UniDataAltasIA;

interface

uses
  inLibConexionesIntf, inLibParametrosIntf;

type
  TSolicitudAltaIA = record
    Empresa, Restriccion, Usuario, Tipo, Almacen, Tercero, Lineas: string;
    Tarifa, Grupo, Periodo, Ambito, EmpresaVentas: string;
    Ranking: Integer;
    Descuento: Currency;
    Faltas: Boolean;
  end;

  TLineaCompraVentasIA = record
    Articulo, Sku, Descripcion: string;
    Cantidad, Coste, Pendiente: Currency;
  end;

  TCompraVentasIA = record
    Proveedor, Alcance, Omisiones, Serie: string;
    Referencias: Integer;
    Unidades, Importe: Currency;
    Lineas: TArray<TLineaCompraVentasIA>;
  end;

  TCampanaIA = record
    Empresa, Almacen, Criterio, Origen, Canje, Codigos, Resumen: string;
    Desde, Hasta: TDateTime;
    Porcentaje: Currency;
  end;

  TEnlaceDocumentoIA = record
    Tipo, Empresa, Serie, Numero, Almacen, Sufijo, Tabla: string;
    function Leer(const ATexto: string): Boolean;
    function Referencia: string;
  end;

function LocalizarDocumentoIA(const AConexiones: IServicioConexiones;
  const AEmpresa, ARestriccion: string; var D: TEnlaceDocumentoIA): Boolean;

function LocalizarArticuloIA(const AConexiones: IServicioConexiones;
  const AReferencia: string; out ACodigo: string): Boolean;
function PrepararCampanaIA(const AConexiones: IServicioConexiones;
  const A: TCampanaIA): TCampanaIA;
function SqlFaltasIA: string;
function PrepararAltaIA(const AConexiones: IServicioConexiones;
  const A: TSolicitudAltaIA): string;
function PrepararPedidoVentasIA(const AConexiones: IServicioConexiones;
  const A: TSolicitudAltaIA; out ACompra: TCompraVentasIA): string;
function GuardarAltaIA(const AConexiones: IServicioConexiones;
  const ACaja: IParametrosCaja; const A: TSolicitudAltaIA;
  const AAprobado: string): string; overload;
function GuardarAltaIA(const AConexiones: IServicioConexiones;
  const ACaja: IParametrosCaja; const A: TSolicitudAltaIA;
  const AAprobado: string; out ANumero: string): string; overload;

implementation

uses
  System.SysUtils, System.DateUtils, System.StrUtils, System.Classes,
  System.RegularExpressions, Data.DB, Uni, UniDataPedidosIA,
  inLibDocumentosTrabajo,
  inLibAnalisisArticuloIA, inLibAnalisisProveedoresIA, UniDataProveedoresIA,
  inLibOpcionesDocumentoIntf, inLibOpcionesDocumento,
  UniDataOpcionesDocumentoRepositorio, UniDataDocumentosTrabajoRepositorio,
  UniDataArticulosResolverRepositorio, UniDataAtributosSkuEnlace,
  UniDataValoresAutomaticosRepositorio, inLibValoresAutomaticos,
  UniDataAppParamRepositorio, UniDataComprasSesionesPresentacionRepositorio,
  inLibComprasImpuestos, UniDataImpuestosRepositorio, inLibCodigosSinBarra;

type
  TGrupoIA = record
    Destino: TOpcionesDocumento;
    Lineas: TArray<TDocTrabajoLineaOrigen>;
  end;

  TPlanIA = record
    Grupos: TArray<TGrupoIA>;
    Compra: TCompraVentasIA;
    Resumen, Omisiones: string;
    Variacion, Pago, Exento, VariosIva, Blanco: string;
    Margen: Currency;
    Escala, Temporada: Integer;
  end;

function SqlFaltasIA: string;
begin
  // Repartir el stock por pedido antes de restar lo pendiente de recibir.
  // El registro de pendientes ya desglosa celdas, almacenes y recepciones.
  Result :=
    'WITH necesidades AS (SELECT empresa, alm, articulo, sku, ' +
    ' SUM(pendiente - cubre) AS falta, COUNT(*) - COUNT(cubre) dudosas' +
    ' FROM (' + SqlPedidosPendientesIA + ') O ' +
    ' GROUP BY empresa, alm, articulo, sku ' +
    ' HAVING SUM(pendiente - cubre) > 0 OR COUNT(*) > COUNT(cubre)), ' +
    ' entradas AS (SELECT CODIGO_EMP_PDR empresa, CODIGO_ALM_PDR alm,' +
    ' CODIGO_UNIDAD_PDR sku, SUM(CANTIDAD_PDR) pte ' +
    ' FROM fza_articulos_pdte_recibir WHERE CANTIDAD_PDR > 0 ' +
    ' AND CODIGO_EMP_PDR = :empresa ' +
    ' GROUP BY CODIGO_EMP_PDR,CODIGO_ALM_PDR,CODIGO_UNIDAD_PDR), ' +
    ' origen AS (SELECT CODIGO_ART_AP art, CASE ' +
    ' WHEN COUNT(*) = 1 THEN MAX(CODIGO_PRV_AP) ' +
    ' WHEN SUM(CASE WHEN ESPROVEEDORPRINCIPAL_AP = ''S'' THEN 1 ' +
    ' ELSE 0 END) = 1 THEN MAX(CASE WHEN ESPROVEEDORPRINCIPAL_AP ' +
    ' = ''S'' THEN CODIGO_PRV_AP END) END proveedor ' +
    ' FROM fza_articulos_proveedores GROUP BY CODIGO_ART_AP) ' +
    ' SELECT N.*, COALESCE(E.pte,0) recibir, P.proveedor ' +
    ' FROM necesidades N LEFT JOIN entradas E ON E.sku = N.sku ' +
    ' AND E.empresa = N.empresa AND E.alm = N.alm ' +
    ' LEFT JOIN origen P ON P.art = N.articulo ' +
    ' ORDER BY N.alm, P.proveedor, N.articulo, N.sku';
end;

function Nueva(C: TUniConnection): TUniQuery;
begin
  Result := TUniQuery.Create(C);
  Result.Connection := C;
end;

function LocalizarArticuloIA(const AConexiones: IServicioConexiones;
  const AReferencia: string; out ACodigo: string): Boolean;
var
  C: TUniConnection;
  Q: TUniQuery;
  Buscado: string;
begin
  ACodigo := '';
  Result := LeerEnlaceArticuloIA(AReferencia, Buscado);
  if Result then
  begin
    C := AConexiones.CrearConexion(nil, uctSegundoPlano);
    try
      Q := Nueva(C);
      Q.SQL.Text := 'SELECT CODIGO_ART_ART FROM fza_articulos ' +
        'WHERE CODIGO_ART_ART = :codigo';
      Q.ParamByName('codigo').AsString := Buscado;
      Q.Open;
      Result := not Q.IsEmpty and
        SameText(Trim(Q.Fields[0].AsString), Buscado);
      if Result then
        ACodigo := Trim(Q.Fields[0].AsString);
    finally
      C.Free;
    end;
  end;
end;

function TEnlaceDocumentoIA.Leer(const ATexto: string): Boolean;
var
  Partes: TArray<string>;
begin
  Self := Default(TEnlaceDocumentoIA);
  Result := TRegEx.IsMatch(ATexto, '^[A-Za-z]{2}/[A-Za-z0-9_-]{1,20}/' +
    '[A-Za-z0-9_-][A-Za-z0-9_.-]{0,39}/[0-9]{1,20}\z');
  if Result then
  begin
    Partes := ATexto.Split(['/']);
    Tipo := UpperCase(Partes[0]);
    Empresa := Partes[1];
    Serie := Partes[2];
    Numero := Partes[3];
    case IndexStr(Tipo, ['FC', 'FP', 'PE', 'PC', 'AV', 'AB', 'AC', 'DC',
      'SE', 'PV', 'IN']) of
      0: Tabla := 'facturas:FAC';
      1: Tabla := 'facturas_compra:FACC';
      2: Tabla := 'pedidos:PED';
      3: Tabla := 'pedidos_compra:PEDC';
      4: Tabla := 'albaranes:ALB';
      5, 6: Tabla := 'albaranes_compra:ALBC';
      7: Tabla := 'devoluciones_compra:DEVC';
      8: Tabla := 'compras_sesiones:SES';
      9: Tabla := 'presupuestos:PRE';
      10: Tabla := 'inventarios:INV';
    end;
    Result := Tabla <> '';
    if Result then
    begin
      Sufijo := Tabla.Split([':'])[1];
      Tabla := 'fza_' + Tabla.Split([':'])[0];
    end;
  end;
end;

function TEnlaceDocumentoIA.Referencia: string;
begin
  Result := Tipo + '/' + Empresa + '/' + Serie + '/' + Numero;
end;

function LocalizarDocumentoIA(const AConexiones: IServicioConexiones;
  const AEmpresa, ARestriccion: string; var D: TEnlaceDocumentoIA): Boolean;
var
  C: TUniConnection;
  Q: TUniQuery;
  Doc: TEnlaceDocumentoIA;
  S: string;
begin
  Result := (AEmpresa <> '') and Doc.Leer(D.Referencia);
  if Result and not SameText(Doc.Empresa, AEmpresa) then
    Result := TRegEx.IsMatch(AEmpresa, '^[0-9]+$') and
      TRegEx.IsMatch(Doc.Empresa, '^[0-9]+$') and
      (Doc.Empresa.TrimLeft(['0']) = AEmpresa.TrimLeft(['0']));
  if Result then
  begin
    C := AConexiones.CrearConexion(nil, uctSegundoPlano);
    try
      Q := Nueva(C);
      if not SameText(Doc.Empresa, AEmpresa) then
      begin
        // Solo considerar 1 equivalente a 001 si es inequívoco.
        Q.SQL.Text := 'SELECT CODIGO_EMP_EMP FROM fza_empresas WHERE ' +
          'TRIM(LEADING ''0'' FROM CODIGO_EMP_EMP) = :codigo LIMIT 2';
        Q.ParamByName('codigo').AsString := AEmpresa.TrimLeft(['0']);
        Q.Open;
        Result := not Q.IsEmpty and (Q.Fields[0].AsString = AEmpresa);
        Q.Next;
        Result := Result and Q.Eof;
        Q.Close;
      end;
      if Result then
      begin
        S := Doc.Sufijo;
        Q.SQL.Text := 'SELECT SERIE_' + S + ',NUMERO_' + S +
          ',CODIGO_ALM_' + S + ' FROM ' + Doc.Tabla +
          ' WHERE CODIGO_EMP_' + S + ' = :emp AND SERIE_' + S +
          ' = :ser AND TRIM(LEADING ''0'' FROM NUMERO_' + S +
          ') = :num AND (:todo = 1 OR CODIGO_ALM_' + S + ' = :alm)' +
          ' LIMIT 2';
        Q.ParamByName('emp').AsString := AEmpresa;
        Q.ParamByName('ser').AsString := Doc.Serie;
        Q.ParamByName('num').AsString := Doc.Numero.TrimLeft(['0']);
        Q.ParamByName('todo').AsInteger := Ord(ARestriccion = '');
        Q.ParamByName('alm').AsString := ARestriccion;
        Q.Open;
        Result := not Q.IsEmpty;
        if Result then
        begin
          Doc.Empresa := AEmpresa;
          Doc.Serie := Trim(Q.Fields[0].AsString);
          Doc.Numero := Trim(Q.Fields[1].AsString);
          Doc.Almacen := Trim(Q.Fields[2].AsString);
          Q.Next;
          Result := Q.Eof and SameText(Doc.Serie, D.Serie) and
            TRegEx.IsMatch(Doc.Numero, '^[0-9]+$') and
            not Doc.Almacen.Contains(',');
          if Result then
            D := Doc;
        end;
      end;
    finally
      C.Free;
    end;
  end;
end;

function PrepararCampanaIA(const AConexiones: IServicioConexiones;
  const A: TCampanaIA): TCampanaIA;
var
  C: TUniConnection;
  Q: TUniQuery;
  Lista: TStringList;
  Texto: TStringBuilder;
  Codigo, Origen, Destino, Ambito: string;

  function Resolver(const Valor: string; Proveedor: Boolean;
    out Nombre: string): string;
  begin
    Q.Close;
    if Proveedor then
      Q.SQL.Text := 'SELECT CODIGO_PRV_PRV, RAZON_SOCIAL_PRV ' +
        'FROM fza_proveedores WHERE ESACTIVO_PRV = ''S'' AND ' +
        '(CODIGO_PRV_PRV = :valor OR RAZON_SOCIAL_PRV = :valor)'
    else
      Q.SQL.Text := 'SELECT CODIGO_FAM_FAM, NOMBRE_FAM_FAM ' +
        'FROM fza_articulos_familias WHERE ESACTIVO_FAM = ''S'' AND ' +
        '(CODIGO_FAM_FAM = :valor OR NOMBRE_FAM_FAM = :valor)';
    Q.ParamByName('valor').AsString := Valor;
    Q.Open;
    if (Q.RecordCount <> 1) or (Trim(Q.Fields[0].AsString) = '') then
      raise EArgumentException.Create('Revisa el código o nombre exacto ' +
        'de «' + Valor + '». Debe identificar un único registro activo.');
    Result := Q.Fields[0].AsString;
    Nombre := Q.Fields[1].AsString + ' (' + Result + ')';
  end;

begin
  Result := A;
  if (A.Empresa = '') or (A.Origen = '') or
    (A.Porcentaje <= 0) or (A.Porcentaje > 100) or
    (Frac(A.Porcentaje * 100) <> 0) or (A.Desde < Date) or
    (A.Hasta < A.Desde) or (A.Hasta >= A.Desde + 366) then
    raise EArgumentException.Create('Revisa el origen, porcentaje ' +
      'y fechas de la campaña.');
  C := AConexiones.CrearConexion(nil, uctSegundoPlano);
  Lista := TStringList.Create;
  Texto := TStringBuilder.Create;
  try
    Q := Nueva(C);
    Ambito := 'todos los almacenes';
    if A.Almacen <> '' then
    begin
      Q.SQL.Text := 'SELECT NOMBRE_ALM_ALM FROM fza_almacenes WHERE ' +
        'CODIGO_EMP_ALM = :e AND CODIGO_ALM_ALM = :a AND ESACTIVO_ALM = ''S''';
      Q.ParamByName('e').AsString := A.Empresa;
      Q.ParamByName('a').AsString := A.Almacen;
      Q.Open;
      if Q.IsEmpty then
        raise EArgumentException.Create('Almacén no disponible.');
      Ambito := A.Almacen + ' ' + Q.Fields[0].AsString;
    end;
    if A.Canje <> '' then
      Result.Canje := Resolver(A.Canje, False, Destino);
    if A.Criterio = 'texto' then
    begin
      if Length(A.Origen) < 3 then
        raise EArgumentException.Create('Concreta la descripción.');
      Codigo := A.Origen;
      Origen := 'descripción que contiene «' + Codigo + '»';
    end
    else
      Codigo := Resolver(A.Origen, A.Criterio = 'proveedor', Origen);
    Q.Close;
    Q.SQL.Text := 'SELECT A.CODIGO_ART_ART, A.DESCRIPCION_ART ' +
      'FROM fza_articulos A WHERE A.ESACTIVO_ART = ''S'' ' +
      'AND COALESCE(A.TIPO_ART, '''') IN ('''', ''ESTANDAR'') ' +
      'AND COALESCE(A.ESACTIVO_FIJO_ART, ''N'') <> ''S'' ';
    if A.Criterio = 'proveedor' then
    begin
      Q.SQL.Add('AND EXISTS (SELECT 1 FROM fza_articulos_proveedores ' +
        ' WHERE CODIGO_ART_AP = A.CODIGO_ART_ART ' +
        ' AND CODIGO_PRV_AP = :origen AND ESPROVEEDORPRINCIPAL_AP = ''S'')');
      Origen := 'proveedor principal ' + Origen;
    end
    else if A.Criterio = 'familia' then
    begin
      Q.SQL.Add('AND A.CODIGO_FAM_ART = :origen');
      Origen := 'familia ' + Origen;
    end
    else if A.Criterio = 'texto' then
      Q.SQL.Add('AND INSTR(UPPER(A.DESCRIPCION_ART), UPPER(:origen)) > 0')
    else
      raise EArgumentException.Create('Usa familia, proveedor o texto.');
    Q.SQL.Add('ORDER BY A.CODIGO_ART_ART');
    Q.ParamByName('origen').AsString := Codigo;
    Q.Open;
    if Q.IsEmpty then
      raise EArgumentException.Create('No hay artículos activos para ' +
        Origen + '. Revisa el filtro.');
    Lista.StrictDelimiter := True;
    while not Q.Eof do
    begin
      Lista.Add(Q.Fields[0].AsString);
      Texto.AppendLine(Q.Fields[0].AsString + ' · ' + Q.Fields[1].AsString);
      Q.Next;
    end;
    Result.Codigos := Lista.CommaText;
    Result.Resumen := 'TPV · empresa ' + A.Empresa + ' · ' + Ambito +
      sLineBreak + DateToStr(A.Desde) + ' a ' + DateToStr(A.Hasta) +
      ' inclusive.' + sLineBreak;
    if A.Canje <> '' then
      Result.Resumen := Result.Resumen + 'Comprar una o más unidades de ' +
        Origen + ' genera un vale por ticket del ' +
        CurrToStr(A.Porcentaje) + ' % sobre una unidad de ' + Destino +
        ' en una compra posterior (la más cara). El periodo limita la ' +
        'emisión. Canje único en la empresa, sin caducidad adicional. ' +
        'Actualiza todas las cajas antes de activar la campaña.'
    else
      Result.Resumen := Result.Resumen + 'Descuento directo del ' +
        CurrToStr(A.Porcentaje) + ' % en cada unidad de ' + Origen + '.';
    Result.Resumen := Result.Resumen + sLineBreak + IntToStr(Lista.Count) +
      ' artículos de origen, todas sus variantes:' + sLineBreak +
      Texto.ToString;
  finally
    Texto.Free;
    Lista.Free;
    C.Free;
  end;
end;

function Serie(C: TUniConnection; const D: TOpcionesDocumento): string;
var
  L: ILectorOpcionesDocumento;
  Series: TArray<string>;
  Preferida: string;
begin
  L := CrearLectorOpcionesDocumentoUniDAC(C);
  Series := L.ListarSeries(D.Empresa, D.Tipo, '');
  if D.Tipo = 'PC' then
    Series := SeriesPedidoDelEjercicio(Series, YearOf(D.Fecha));
  Preferida := L.ObtenerSerieAlmacen(D.Empresa, D.Tipo, '', D.Almacen);
  if not MatchText(Preferida, Series) then
    Preferida := '';
  Result := ProponerSerieOpcionesDocumento(Series, Preferida, '',
    YearOf(D.Fecha));
  if Result = '' then
    raise EArgumentException.Create('Revisa la serie para ' + D.Tipo +
      ' en el almacén ' + D.Almacen + '.');
end;

function NombreAlta(const ATipo: string): string;
begin
  case IndexStr(ATipo, ['PC', 'AV', 'AB', 'DT', 'ST', 'DC']) of
    0: Result := 'Pedido de compra abierto';
    1: Result := 'Albarán de venta · salida de stock';
    2: Result := 'Albarán de compra · entrada de stock';
    3: Result := 'Documento de trabajo';
    4: Result := 'Sesión de tarifas sin publicar';
    5: Result := 'Devolución de compra · salida de stock';
  else
    raise EArgumentException.Create('Tipo de documento no disponible.');
  end;
end;

procedure PrepararSesion(Q: TUniQuery; const A: TSolicitudAltaIA;
  var Plan: TPlanIA);
var
  D: TOpcionesDocumento;
  C: TUniConnection;
  Nombre: string;
begin
  if (A.Almacen = '') or (A.Tercero = '') or
    ((A.Restriccion <> '') and (A.Almacen <> A.Restriccion)) then
    raise EArgumentException.Create('Revisa el almacén y el proveedor.');
  C := Q.Connection;
  Q.SQL.Text := 'SELECT P.RAZON_SOCIAL_PRV, P.CODIGO_FP_PRV, ' +
    'P.ESDESCRIPCION_BLANCO_PRV, P.PORCENTAJE_MARGEN_PRV, ' +
    'P.ESVARIOS_TIPOS_IVA_PRV, P.ESIVA_EXENTO_INTRACOMUNITARIO_PRV ' +
    'FROM fza_almacenes M CROSS JOIN fza_proveedores P ' +
    'WHERE M.CODIGO_EMP_ALM = :e AND M.CODIGO_ALM_ALM = :a ' +
    'AND M.ESACTIVO_ALM = ''S'' AND P.CODIGO_PRV_PRV = :p ' +
    'AND P.ESACTIVO_PRV = ''S''';
  Q.ParamByName('e').AsString := A.Empresa;
  Q.ParamByName('a').AsString := A.Almacen;
  Q.ParamByName('p').AsString := A.Tercero;
  Q.Open;
  if Q.IsEmpty then
    raise EArgumentException.Create('Almacén o proveedor no disponible.');
  Nombre := Q.Fields[0].AsString;
  Plan.Pago := Q.Fields[1].AsString;
  Plan.Blanco := Q.Fields[2].AsString;
  Plan.Margen := Q.Fields[3].AsCurrency;
  Plan.VariosIva := Q.Fields[4].AsString;
  Plan.Exento := Q.Fields[5].AsString;
  Q.Close;
  Q.SQL.Text := 'SELECT CODIGO_VAR FROM fza_variaciones ' +
    'WHERE ESACTIVO_VAR = ''S'' LIMIT 2';
  Q.Open;
  if Q.RecordCount = 1 then
    Plan.Variacion := Q.Fields[0].AsString
  else
    Plan.Variacion := VariacionPropuestaSesionUniDAC(C, 0, A.Tercero);
  Q.Close;
  if Trim(Plan.Variacion) = '' then
    raise EArgumentException.Create('Elige la variación en la ficha.');
  Q.SQL.Text := 'SELECT ID_PV_ARTPROP, PV FROM fza_propiedades_valores ' +
    'WHERE ID_PROP_PV = ''TEMPORADA'' AND ESACTIVO_PV = ''S'' ' +
    'ORDER BY ORDEN_PV IS NULL, ORDEN_PV, PV, ID_PV_ARTPROP';
  Q.Open;
  Plan.Temporada := ResolverTemporadaDefecto(Q,
    LeerTemporadaDefectoUniDAC(C, A.Usuario, A.Grupo));
  Q.Close;
  D := Default(TOpcionesDocumento);
  D.Empresa := A.Empresa;
  D.Tipo := 'SE';
  D.Almacen := A.Almacen;
  D.Fecha := Date;
  D.Serie := UniDataValoresAutomaticosRepositorio.ObtenerSerieDefecto(
    C, A.Empresa, 'SE', A.Almacen);
  if Trim(D.Serie) = '' then
    D.Serie := Serie(C, D);
  SetLength(Plan.Grupos, 1);
  Plan.Grupos[0].Destino := D;
  Plan.Resumen := 'Sesión de compra en borrador · ' + DateToStr(Date) +
    sLineBreak + 'Empresa ' + A.Empresa + ' · almacén ' + A.Almacen +
    ' · serie ' + D.Serie + sLineBreak + 'Proveedor ' + A.Tercero +
    ' · ' + Nombre + sLineBreak + 'Variación ' + Plan.Variacion +
    ' · tarifa ' + A.Tarifa + ' · temporada ' + IntToStr(Plan.Temporada) +
    ' · pago ' + Plan.Pago + ' · margen ' + CurrToStr(Plan.Margen) + '%' +
    sLineBreak + 'Formato simple, sin líneas, pedidos ni albaranes.';
end;

function GuardarSesion(Q: TUniQuery; const A: TSolicitudAltaIA;
  const Plan: TPlanIA): string;
var
  D: TOpcionesDocumento;

  procedure Poner(const Campo, Valor: string);
  begin
    if Valor <> '' then
      Q.FieldByName(Campo + '_SES').AsString := Valor;
  end;

begin
  D := Plan.Grupos[0].Destino;
  Q.SQL.Text := 'SELECT * FROM fza_compras_sesiones ' +
    'WHERE SERIE_SES = :s AND NUMERO_SES = :n';
  Q.ParamByName('s').AsString := D.Serie;
  Q.ParamByName('n').AsString := D.Numero;
  Q.Open;
  if not Q.IsEmpty then
    raise EArgumentException.Create('Revisa el contador de sesiones.');
  Q.Append;
  Poner('SERIE', D.Serie);
  Poner('NUMERO', D.Numero);
  Q.FieldByName('FECHA_SES').AsDateTime := D.Fecha;
  Poner('CODIGO_EMP', A.Empresa);
  Poner('CODIGO_ALM', A.Almacen);
  Poner('CODIGO_PRV', A.Tercero);
  Poner('CODIGO_VAR', Plan.Variacion);
  Poner('CODIGO_TAR', A.Tarifa);
  Poner('FORMA_PAGO', Plan.Pago);
  Poner('ESTADO', 'BORRADOR');
  Poner('MONEDA', 'EUR');
  Poner('TIPO_IVA', 'N');
  Poner('ESPRECIOS_SIN_IVA', 'S');
  Poner('ESREDONDEO_VENTA', 'N');
  Poner('ESPRECIO_POR_SKU', 'N');
  Poner('ESVAR_FIJA', 'N');
  Poner('ESVARIOS_TIPOS_VARIACION', 'N');
  Poner('ESVARIOS_TIPOS_IVA', Plan.VariosIva);
  Poner('ESIVA_EXENTO_INTRACOMUNITARIO', Plan.Exento);
  Poner('ESGENERA_PEDIDO', 'N');
  Poner('ESGENERA_ALBARAN', 'N');
  Poner('ESFORMATO_DISTRIBUIDO', 'N');
  Poner('ESCOPIAR_DESCRIPCION_FAM', 'S');
  Poner('ESDESCRIPCION_BLANCO', Plan.Blanco);
  Q.FieldByName('PORCENTAJE_MARGEN_SES').AsCurrency := Plan.Margen;
  Q.FieldByName('MULTIPLO_REDONDEO_SES').AsFloat := 0;
  Q.FieldByName('AJUSTE_FINAL_SES').AsFloat := 0;
  Q.FieldByName('CONTADOR_LINEAS_SES').AsInteger := 0;
  if Plan.Temporada > 0 then
    Q.FieldByName('ID_PV_TEMPORADA_SES').AsInteger := Plan.Temporada;
  AplicarRecargoComprasEmpresa(CrearLecturasImpuestos(Q.Connection), Q,
    'CODIGO_EMP_SES', 'ESIVA_RECARGO_COMPRAS_SES');
  AplicarPorcentajesIvaCompra(CrearLecturasImpuestos(Q.Connection),
    Q, 'SES');
  Q.FieldByName('USUARIO_ALTA').AsString := A.Usuario;
  Q.FieldByName('INSTANTE_ALTA').AsDateTime := Now;
  Q.Post;
  Q.Close;
  Q.Open;
  if Q.IsEmpty or (Q.FieldByName('ESTADO_SES').AsString <> 'BORRADOR') or
    not SameText(Q.FieldByName('CODIGO_EMP_SES').AsString, A.Empresa) or
    not SameText(Q.FieldByName('CODIGO_PRV_SES').AsString, A.Tercero) then
    raise EInvalidOpException.Create('No se pudo verificar el borrador.');
  Result := 'Sesión de compra SE/' + A.Empresa + '/' + D.Serie + '/' +
    D.Numero +
    ' guardada en borrador · empresa ' + A.Empresa + ' · almacén ' +
    A.Almacen + ' · proveedor ' + A.Tercero + '. Sin líneas.';
end;

procedure PrepararTalla(Q: TUniQuery; const A: TSolicitudAltaIA;
  var Plan: TPlanIA);
begin
  if (A.Lineas = '') or (Length(A.Lineas) > 20) or
    (SinBarraSku(A.Lineas) <> A.Lineas) then
    raise EArgumentException.Create('Comprueba el valor de la talla.');
  Q.SQL.Text := 'SELECT ID_AC, NOMBRE_AC FROM fza_atributos_conjuntos ' +
    'WHERE ID_VA_AC = ''TAL'' AND ESACTIVO_AC = ''S'' AND ' +
    '(NOMBRE_AC = :escala OR CAST(ID_AC AS CHAR) = :escala)';
  Q.ParamByName('escala').AsString := A.Tercero;
  Q.Open;
  if Q.RecordCount <> 1 then
    raise EArgumentException.Create('Indica el nombre exacto o el ID ' +
      'de un conjunto activo de tallas.');
  Plan.Escala := Q.Fields[0].AsInteger;
  Plan.Resumen := 'Añadir la talla «' + A.Lineas + '» al conjunto ' +
    Q.Fields[1].AsString + ' (ID ' + IntToStr(Plan.Escala) + '). ' +
    'El conjunto es compartido. No genera variantes ni modifica stock.';
  Q.Close;
  Q.SQL.Text := 'SELECT V.ESACTIVO_AV, D.ID_AV_ACD ' +
    'FROM fza_atributos_valores V LEFT JOIN ' +
    'fza_atributos_conjuntos_det D ON D.ID_AV_ACD = V.ID_AV ' +
    'AND D.ID_AC_ACD = :id WHERE V.ID_VA_AV = ''TAL'' ' +
    'AND UPPER(TRIM(V.AV)) = UPPER(:valor) ' +
    'ORDER BY (D.ID_AV_ACD IS NOT NULL) DESC, V.ESACTIVO_AV DESC';
  Q.ParamByName('id').AsInteger := Plan.Escala;
  Q.ParamByName('valor').AsString := A.Lineas;
  Q.Open;
  if not Q.IsEmpty then
  begin
    if not Q.Fields[1].IsNull then
      raise EArgumentException.Create('La talla ya está en el conjunto.');
    if Q.Fields[0].AsString <> 'S' then
      raise EArgumentException.Create('La talla ya existe inactiva.');
  end;
end;

function GuardarTalla(Q: TUniQuery; const A: TSolicitudAltaIA;
  AEscala: Integer): string;
var
  Id, Orden: Integer;
begin
  Q.SQL.Text := 'SELECT COALESCE(MAX(ORDEN_AV),0) + 10 ' +
    'FROM fza_atributos_valores WHERE ID_VA_AV = ''TAL''';
  Q.Open;
  Orden := Q.Fields[0].AsInteger;
  Id := AsegurarValorAtributoNormalizado(Q, 'TAL', A.Lineas, '',
    A.Usuario, Orden, 0);
  if Id <= 0 then
    raise EArgumentException.Create('No se pudo identificar la talla.');
  Q.SQL.Text := 'INSERT INTO fza_atributos_conjuntos_det ' +
    '(ID_AC_ACD, ID_AV_ACD, ORDEN_ACD, INSTANTE_ALTA, ' +
    'USUARIO_ALTA, USUARIO_MODIF) SELECT :id,:valor, ' +
    'COALESCE(MAX(ORDEN_ACD),0)+10, NOW(), :usu, :usu ' +
    'FROM fza_atributos_conjuntos_det WHERE ID_AC_ACD = :id';
  Q.ParamByName('id').AsInteger := AEscala;
  Q.ParamByName('valor').AsInteger := Id;
  Q.ParamByName('usu').AsString := A.Usuario;
  Q.ExecSQL;
  if Q.RowsAffected <> 1 then
    raise EArgumentException.Create('No se añadió la talla.');
  Result := Format('Talla %s (ID %d) añadida al conjunto %d.',
    [A.Lineas, Id, AEscala]);
end;

function Preparar(C: TUniConnection; const A: TSolicitudAltaIA;
  const AConexiones: IServicioConexiones): TPlanIA;
var
  Q, Pendientes: TUniQuery;
  Plan: TPlanIA;
  Texto, Excluidas: TStringBuilder;
  Parte: string;
  UnidadesLinea: Integer;
  Campos: TArray<string>;
  Importe, Cantidad, PorRecibir: Currency;
  Vistos: TStringList;
  Compra, Numerado: Boolean;

  procedure Incluir(const Almacen, Tercero, Articulo, Sku: string;
    Unidades, Entradas: Currency);
  var
    D: TOpcionesDocumento;
    L: TDocTrabajoLineaOrigen;
    Precio: Currency;
    Indice: Integer;
    Clave, Motivo: string;
    Detalle: TLineaCompraVentasIA;
  begin
    if (Almacen = '') or
      ((A.Restriccion <> '') and (Almacen <> A.Restriccion)) then
      raise EArgumentException.Create('Revisa el almacén permitido.');
    if (Unidades <= 0) or (Unidades > 999999) or
      (Frac(Unidades) <> 0) then
      raise EArgumentException.Create('Revisa las unidades de ' + Sku +
        '. Esta alta admite cantidades enteras positivas.');
    Q.Close;
    Q.SQL.Text := 'SELECT A.CODIGO_ART_ART art, A.DESCRIPCION_ART des, ' +
      ' K.CODIGO_UNIDAD_SKU sku, M.CODIGO_ALM_ALM alm ';
    if Compra then
      Q.SQL.Add(', AP.PRECIO_ULT_COMPRA_AP precio, ' +
        ' P.RAZON_SOCIAL_PRV nombre, P.CODIGO_FP_PRV fp ')
    else if Numerado then
      Q.SQL.Add(', P.RAZON_SOCIAL_CLI nombre, P.CODIGO_FP_CLI fp ');
    Q.SQL.Add('FROM fza_articulos A JOIN fza_articulos_skus K ' +
      'ON A.CODIGO_ART_ART = K.CODIGO_ART_SKU JOIN fza_almacenes M ' +
      'ON M.CODIGO_ALM_ALM = :alm AND M.CODIGO_EMP_ALM = :emp ' +
      'AND M.ESACTIVO_ALM = ''S'' ');
    if Compra then
      Q.SQL.Add('JOIN fza_articulos_proveedores AP ON ' +
        ' AP.CODIGO_ART_AP = A.CODIGO_ART_ART ' +
        ' JOIN fza_proveedores P ON P.CODIGO_PRV_PRV = AP.CODIGO_PRV_AP ' +
        ' AND P.ESACTIVO_PRV = ''S'' AND P.CODIGO_PRV_PRV = :ter ' +
        ' AND AP.PRECIO_ULT_COMPRA_AP > 0 ')
    else if Numerado then
      Q.SQL.Add('JOIN fza_clientes P ON P.CODIGO_CLI_CLI = :ter ' +
        ' AND P.ESACTIVO_CLI = ''S'' ');
    Q.SQL.Add('WHERE K.CODIGO_UNIDAD_SKU = :sku AND ' +
      'K.ESACTIVO_SKU = ''S'' AND A.ESACTIVO_ART = ''S'' AND ' +
      'COALESCE(A.TIPO_ART, '''') IN ('''', ''ESTANDAR'') AND ' +
      'COALESCE(A.ESACTIVO_FIJO_ART, ''N'') <> ''S''');
    Q.ParamByName('alm').AsString := Almacen;
    Q.ParamByName('emp').AsString := A.Empresa;
    Q.ParamByName('sku').AsString := Sku;
    if Numerado then
      Q.ParamByName('ter').AsString := Tercero;
    Q.Open;
    if (Q.RecordCount <> 1) or (Numerado and (Tercero = '')) or
      ((Articulo <> '') and (Articulo <> Q.FieldByName('art').AsString))
      then
    begin
      Motivo := Almacen + ' · ' + EnlaceArticuloIA(Articulo) + ' ' +
        Sku + ' · ' +
        CurrToStr(Unidades) + ' ud. Revisa variante, almacén y tercero';
      if Compra then
        Motivo := Motivo + ' (proveedor principal y coste positivo)';
      if not A.Faltas and (A.Ranking = 0) then
        raise EArgumentException.Create(Motivo);
      Excluidas.AppendLine(Motivo);
    end
    else
    begin
      L := Default(TDocTrabajoLineaOrigen);
      L.Origen := 'MTO';
      L.CodigoAlmacen := Q.FieldByName('alm').AsString;
      L.CodigoSku := Q.FieldByName('sku').AsString;
      L.CodigoArticulo := Q.FieldByName('art').AsString;
      L.Cantidad := Unidades;
      Clave := L.CodigoAlmacen + #9 + L.CodigoSku;
      if Vistos.IndexOf(Clave) >= 0 then
        raise EArgumentException.Create('Variante repetida. Agrupa ' + Sku);
      Vistos.Add(Clave);
      Indice := High(Plan.Grupos);
      if (Indice < 0) or
        (Plan.Grupos[Indice].Destino.Almacen <> L.CodigoAlmacen) or
        (Plan.Grupos[Indice].Destino.Adicional('TERCERO') <> Tercero) then
      begin
        D := Default(TOpcionesDocumento);
        D.Empresa := A.Empresa;
        D.Almacen := L.CodigoAlmacen;
        D.Fecha := Date;
        D.Tipo := A.Tipo;
        Texto.AppendLine.Append(NombreAlta(D.Tipo) + ' · ' + D.Almacen);
        if Numerado then
        begin
          D.MueveStock := D.Tipo <> 'PC';
          D.Serie := Serie(C, D);
          D.FormaPago := Q.FieldByName('fp').AsString;
          SetLength(D.Adicionales, 2);
          D.Adicionales[0].Clave := 'TERCERO';
          D.Adicionales[0].Valor := Tercero;
          Texto.Append(' · serie ' + D.Serie + ' · ' + Tercero + ' ' +
            Q.FieldByName('nombre').AsString);
          if D.FormaPago <> '' then
            Texto.Append(' · pago ' + D.FormaPago);
          if A.Descuento > 0 then
          begin
            D.Adicionales[1].Clave := 'DTO_COMPRA';
            D.Adicionales[1].Valor := CurrToStr(A.Descuento,
              TFormatSettings.Invariant);
            Texto.Append(' · dto. comercial ' + CurrToStr(A.Descuento) +
              '%');
          end;
        end;
        Texto.AppendLine;
        Inc(Indice);
        SetLength(Plan.Grupos, Indice + 1);
        Plan.Grupos[Indice].Destino := D;
      end;
      Plan.Grupos[Indice].Lineas := Plan.Grupos[Indice].Lineas + [L];
      Texto.Append(EnlaceArticuloIA(L.CodigoArticulo) + ' / ' +
        L.CodigoSku + ' ' +
        Q.FieldByName('des').AsString + ' · ' + CurrToStr(Unidades) +
        ' ud.');
      if Entradas > 0 then
        Texto.Append(' (' + IfThen(A.Faltas, 'ya descontadas ', '') +
          CurrToStr(Entradas) +
          IfThen(Entradas = 1, ' pendiente', ' pendientes') + ' de recibir)');
      if Compra then
      begin
        Precio := Q.FieldByName('precio').AsCurrency;
        Texto.Append(' × ' + CurrToStr(Precio));
        Importe := Importe + Precio * Unidades;
        if A.Ranking > 0 then
        begin
          Detalle.Articulo := L.CodigoArticulo;
          Detalle.Sku := L.CodigoSku;
          Detalle.Descripcion := Q.FieldByName('des').AsString;
          Detalle.Cantidad := Unidades;
          Detalle.Coste := Precio;
          Detalle.Pendiente := Entradas;
          Plan.Compra.Unidades := Plan.Compra.Unidades + Unidades;
          Plan.Compra.Lineas := Plan.Compra.Lineas + [Detalle];
        end;
      end;
      Texto.AppendLine;
    end;
  end;

  procedure PorVentas;
  var
    F: TFiltroProveedoresIA;
    V: TVentaParaCompraIA;
    Ventas: TArray<TVentaParaCompraIA>;
    Anterior, Proveedor, Ambito, Motivo, Periodo: string;
    Pte: Currency;
    Dias: Integer;
  begin
    Dias := StrToIntDef(A.Periodo, 0);
    if (A.Tipo <> 'PC') or A.Faltas or (A.Descuento <> 0) or
      (A.Lineas <> '') or (A.Almacen = '') or
      ((A.Periodo <> 'historico') and ((Dias < 1) or (Dias > 3650) or
        (A.Periodo <> IntToStr(Dias)))) or
      not MatchStr(A.Ambito, ['actual', 'todas']) or
      ((A.Ambito = 'actual') and (A.EmpresaVentas <> A.Empresa)) or
      ((A.EmpresaVentas <> '') and (A.EmpresaVentas <> A.Empresa)) then
      raise EArgumentException.Create('Revisa el período, la empresa ' +
        'y el almacén de destino.');
    F := Default(TFiltroProveedoresIA);
    F.EmpresaSesion := A.Empresa;
    F.Empresa := A.EmpresaVentas;
    F.Almacen := A.Restriccion;
    F.Hoy := Date;
    F.Tarifa := A.Tarifa;
    F.VerCostes := True;
    Ventas := RankingCompraIA(AConexiones, F, A.Tercero, A.Ranking,
      A.Periodo = 'historico', Proveedor, Ambito, Dias);
    if Length(Ventas) = 0 then
      raise EArgumentException.Create('Sin artículos con ventas netas ' +
        'positivas para ' + Proveedor + ' en ' + Ambito + '.');
    Plan.Compra.Proveedor := Proveedor;
    Plan.Compra.Alcance := Ambito;
    Anterior := '';
    for V in Ventas do
      if V.Articulo <> Anterior then
      begin
        Inc(Plan.Compra.Referencias);
        Anterior := V.Articulo;
      end;
    Periodo := 'todo el histórico';
    if Dias > 0 then
      Periodo := IntToStr(Dias) + ' días (' +
        DateToStr(F.Hoy - (Dias - 1)) + ' a ' + DateToStr(F.Hoy) + ')';
    Texto.AppendLine('Proveedor ' + Proveedor + ' · ' + Ambito);
    Texto.AppendLine(IntToStr(Plan.Compra.Referencias) + ' de ' +
      IntToStr(A.Ranking) + ' artículos con ventas netas positivas · ' +
      Periodo);
    Texto.AppendLine('Cantidad igual a las ventas netas de cada variante.' +
      ' No se restan stock ni compras pendientes. Riesgo de exceso de ' +
      'stock. Sin envío al proveedor.');
    Pendientes := Nueva(C);
    Pendientes.SQL.Text := 'SELECT COALESCE(SUM(CANTIDAD_PDR),0) ' +
      'FROM fza_articulos_pdte_recibir WHERE CODIGO_EMP_PDR = :e ' +
      'AND CODIGO_ALM_PDR = :a AND CODIGO_UNIDAD_PDR = :s ' +
      'AND CANTIDAD_PDR > 0';
    Pendientes.ParamByName('e').AsString := A.Empresa;
    Pendientes.ParamByName('a').AsString := A.Almacen;
    for V in Ventas do
    begin
      Motivo := '';
      if V.DevolucionNeta then
        Motivo := 'revisa variantes con devoluciones netas'
      else if V.Sku = '' then
        Motivo := 'variante ambigua'
      else if V.Fraccion or (V.Unidades < 1) or (V.Unidades > 999999) then
        Motivo := 'cantidad fuera del rango entero admitido';
      if Motivo <> '' then
        Excluidas.AppendLine(EnlaceArticuloIA(V.Articulo) + ' ' +
          V.Sku + ' · ' +
          CurrToStr(V.Unidades) + ' ud. · ' + Motivo)
      else
      begin
        Pendientes.Close;
        Pendientes.ParamByName('s').AsString := V.Sku;
        Pendientes.Open;
        Pte := Pendientes.Fields[0].AsCurrency;
        Incluir(A.Almacen, Proveedor, V.Articulo, V.Sku, V.Unidades, Pte);
      end;
    end;
    Texto.AppendLine('Total propuesto · ' +
      IntToStr(Length(Plan.Compra.Lineas)) + ' variantes · ' +
      CurrToStr(Plan.Compra.Unidades) + ' ud.');
    Plan.Compra.Importe := Importe;
  end;

begin
  Plan := Default(TPlanIA);
  Q := Nueva(C);
  if A.Tipo = 'SE' then
    PrepararSesion(Q, A, Plan)
  else if A.Tipo = 'TAL' then
    PrepararTalla(Q, A, Plan)
  else
  begin
    Compra := MatchStr(A.Tipo, ['PC', 'AB', 'DC']);
    Numerado := Compra or (A.Tipo = 'AV');
    if (A.Descuento < 0) or (A.Descuento > 100) or
      ((A.Descuento <> 0) and not Compra) or
      (A.Faltas and ((A.Tipo <> 'PC') or (A.Descuento <> 0))) then
      raise EArgumentException.Create('Revisa el descuento de compra.');
    if not Numerado and (A.Tercero <> '') then
      raise EArgumentException.Create('Deja el tercero vacío.');
    Importe := 0;
    Texto := TStringBuilder.Create;
    Excluidas := TStringBuilder.Create;
    Vistos := TStringList.Create;
    try
      Vistos.Sorted := True;
      Texto.AppendLine('Empresa ' + A.Empresa + ' · ' +
        DateToStr(Date) + ' · ' + A.Usuario);
      if A.Ranking > 0 then
        PorVentas
      else if A.Faltas then
      begin
        Texto.AppendLine('Pedidos de compra por todas las faltas de ' +
          'clientes del ámbito actual. Se descuenta lo pendiente de ' +
          'recibir. Sin reservas ni envíos a proveedores.');
        Pendientes := Nueva(C);
        Pendientes.SQL.Text := SqlFaltasIA;
        Pendientes.ParamByName('empresa').AsString := A.Empresa;
        Pendientes.ParamByName('almacen').AsString := A.Restriccion;
        Pendientes.Open;
        while not Pendientes.Eof do
        begin
          PorRecibir := Pendientes.FieldByName('recibir').AsCurrency;
          Cantidad := Pendientes.FieldByName('falta').AsCurrency -
            PorRecibir;
          if Pendientes.FieldByName('dudosas').AsInteger > 0 then
            Excluidas.AppendLine(EnlaceArticuloIA(
              Pendientes.FieldByName('articulo').AsString) +
              ' · comprueba variante o almacén')
          else if Cantidad > 0 then
            Incluir(Pendientes.FieldByName('alm').AsString,
              Pendientes.FieldByName('proveedor').AsString,
              Pendientes.FieldByName('articulo').AsString,
              Pendientes.FieldByName('sku').AsString, Cantidad, PorRecibir);
          Pendientes.Next;
        end;
      end
      else
        for Parte in A.Lineas.Split([';']) do
        begin
          Campos := Parte.Split(['=']);
          if (Length(Campos) <> 2) or (Trim(Campos[0]) = '') or
            not TryStrToInt(Trim(Campos[1]), UnidadesLinea) then
            raise EArgumentException.Create('Usa SKU=2;SKU2=3.');
          Incluir(A.Almacen, A.Tercero, '', Trim(Campos[0]), UnidadesLinea, 0);
        end;
      if (A.Ranking > 0) and (Length(Plan.Grupos) = 0) then
        raise EArgumentException.Create('Ninguna de las referencias ' +
          'vendidas tiene líneas aptas para este pedido.' + sLineBreak +
          Copy(Excluidas.ToString, 1, 2000));
      if Length(Plan.Grupos) = 0 then
        raise EArgumentException.Create('Sin documentos que crear. ' +
          'Revisa las existencias y lo pendiente de recibir.' + sLineBreak +
          Copy(Excluidas.ToString, 1, 2000));
      Texto.AppendLine.AppendLine('Documentos de trabajo a crear: ' +
        IntToStr(Length(Plan.Grupos)) + '. Sin envío externo.');
      if Compra then
        Texto.AppendLine('Importe estimado tras descuento, sin IVA: ' +
          FormatCurr('0.00', Importe * (100 - A.Descuento) / 100))
      else if A.Tipo = 'AV' then
        Texto.AppendLine('Se aplican los precios de tarifa del cliente.');
      if Excluidas.Length > 0 then
      begin
        Plan.Omisiones := 'Fuera del lote' + sLineBreak + Excluidas.ToString;
        Texto.AppendLine(Plan.Omisiones);
      end;
      if A.Ranking > 0 then
      begin
        Plan.Compra.Serie := Plan.Grupos[0].Destino.Serie;
        Plan.Compra.Omisiones := Plan.Omisiones;
      end;
      Plan.Resumen := Texto.ToString;
    finally
      Texto.Free;
      Excluidas.Free;
      Vistos.Free;
    end;
  end;
  Result := Plan;
end;

function PrepararAltaIA(const AConexiones: IServicioConexiones;
  const A: TSolicitudAltaIA): string;
var
  C: TUniConnection;
begin
  C := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Result := Preparar(C, A, AConexiones).Resumen;
  finally
    C.Free;
  end;
end;

function PrepararPedidoVentasIA(const AConexiones: IServicioConexiones;
  const A: TSolicitudAltaIA; out ACompra: TCompraVentasIA): string;
var
  C: TUniConnection;
  Plan: TPlanIA;
begin
  C := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Plan := Preparar(C, A, AConexiones);
    ACompra := Plan.Compra;
    Result := Plan.Resumen;
  finally
    C.Free;
  end;
end;

function Materializar(const R: TRepositoriosDocumentosTrabajo;
  const Grupo: TGrupoIA; const A: TSolicitudAltaIA): string;
var
  D: TOpcionesDocumento;
  Id, Sesion: Int64;
  Linea: TDocTrabajoLineaOrigen;
  I, N: Integer;
begin
  D := Grupo.Destino;
  Id := R.Escritura.CrearDocumento('Asistente · ' + NombreAlta(A.Tipo),
    D.Empresa, D.Almacen, A.Usuario);
  if Id <= 0 then
    raise EArgumentException.Create('Revisa el documento de trabajo.');
  for I := 0 to High(Grupo.Lineas) do
  begin
    Linea := Grupo.Lineas[I];
    R.Lecturas.CompletarDatosArticulo(Linea);
    R.Escritura.InsertarLinea(Id, Linea, A.Usuario);
  end;
  Result := 'Documento de trabajo ' + IntToStr(Id) + ' · ' + D.Almacen;
  if A.Tipo = 'ST' then
  begin
    Sesion := R.Materializacion.CrearSesionTarifa(Id, A.Usuario);
    Result := Result + ' → sesión de tarifas ' + IntToStr(Sesion);
  end
  else if A.Tipo <> 'DT' then
  begin
    case IndexStr(A.Tipo, ['PC', 'AV', 'AB', 'DC']) of
      0: N := R.Materializacion.CrearPedidoCompra(Id, D, A.Usuario);
      1: N := R.Materializacion.CrearAlbaran(Id, D, A.Usuario);
      2: N := R.Materializacion.CrearAlbaranCompra(Id, D, A.Usuario);
      3: N := R.Materializacion.CrearDevolucionCompra(Id, D, A.Usuario);
    else
      N := -1;
    end;
    if N <> Length(Grupo.Lineas) then
      raise EArgumentException.Create('No coinciden las líneas.');
    Result := Result + ' → ' + A.Tipo + '/' + A.Empresa + '/' +
      D.Serie + '/' + D.Numero +
      ' · ' + D.Adicional('TERCERO') + ' · ' + IntToStr(N) +
      IfThen(N = 1, ' línea', ' líneas');
  end;
end;

procedure Numerar(const AConexiones: IServicioConexiones;
  const A: TSolicitudAltaIA; var Plan: TPlanIA);
var
  C: TUniConnection;
  R: TRepositoriosDocumentosTrabajo;
  D: TOpcionesDocumento;
  I: Integer;
begin
  // El procedimiento de contadores confirma su propia transacción.
  C := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    R := CrearRepositoriosDocumentosTrabajo(C);
    for I := 0 to High(Plan.Grupos) do
    begin
      D := Plan.Grupos[I].Destino;
      D.Numero := R.Materializacion.SiguienteContador(D.Serie, A.Tipo,
        A.Empresa, A.Usuario);
      if (Trim(D.Numero) = '') or (D.Numero = '0') then
        raise EArgumentException.Create('Revisa el contador ' + D.Serie);
      Plan.Grupos[I].Destino.Numero := D.Numero;
    end;
  finally
    R := Default(TRepositoriosDocumentosTrabajo);
    C.Free;
  end;
end;

function GuardarAltaIA(const AConexiones: IServicioConexiones;
  const ACaja: IParametrosCaja; const A: TSolicitudAltaIA;
  const AAprobado: string): string;
var
  Numero: string;
begin
  Result := GuardarAltaIA(AConexiones, ACaja, A, AAprobado, Numero);
end;

function GuardarAltaIA(const AConexiones: IServicioConexiones;
  const ACaja: IParametrosCaja; const A: TSolicitudAltaIA;
  const AAprobado: string; out ANumero: string): string;
var
  C: TUniConnection;
  R: TRepositoriosDocumentosTrabajo;
  Q: TUniQuery;
  Plan: TPlanIA;
  Grupo: TGrupoIA;
begin
  C := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Q := Nueva(C);
    Q.SQL.Text := 'SELECT GET_LOCK(''viracash.altas.ia'',5)';
    Q.Open;
    if Q.Fields[0].AsInteger <> 1 then
      raise EArgumentException.Create('Otra alta está en curso.');
    Q.Close;
    try
      C.StartTransaction;
      try
        Plan := Preparar(C, A, AConexiones);
        if (AAprobado = '') or (Plan.Resumen <> AAprobado) then
          raise EArgumentException.Create('Los datos han cambiado. ' +
            'Solicita una nueva revisión.');
        if A.Tipo = 'SE' then
        begin
          Numerar(AConexiones, A, Plan);
          Result := GuardarSesion(Nueva(C), A, Plan);
        end
        else if A.Tipo = 'TAL' then
          Result := GuardarTalla(Nueva(C), A, Plan.Escala)
        else
        begin
          if MatchStr(A.Tipo, ['PC', 'AV', 'AB', 'DC']) then
            Numerar(AConexiones, A, Plan);
          R := CrearRepositoriosDocumentosTrabajo(C,
            TRepositorioArticulosResolver.Create(C, ACaja));
          Result := 'Guardado en ViraCash · empresa ' + A.Empresa +
            '. Sin envío externo.';
          for Grupo in Plan.Grupos do
            Result := Result + sLineBreak + Materializar(R, Grupo, A);
          if Plan.Omisiones <> '' then
            Result := Result + sLineBreak + Plan.Omisiones;
        end;
        if not C.InTransaction then
          raise EInvalidOpException.Create('Verifica el estado del lote.');
        C.Commit;
        if A.Ranking > 0 then
          ANumero := Plan.Grupos[0].Destino.Numero;
      except
        if C.InTransaction then
          C.Rollback;
        raise;
      end;
    finally
      Q.SQL.Text := 'SELECT RELEASE_LOCK(''viracash.altas.ia'')';
      Q.Open;
    end;
  finally
    R := Default(TRepositoriosDocumentosTrabajo);
    C.Free;
  end;
end;

end.
