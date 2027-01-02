{******************************************************************************}
{                                                                              }
{  Modulo:       UniDataBusquedaDatosRepositorio                              }
{    Tipo:       Adaptador UniDAC                                              }
{ Version:       1.0.0                                                         }
{   Fecha:       02/08/2026                                                    }
{   Autor:       ViraCash                                                      }
{                                                                              }
{  Descripcion:                                                                }
{    Persistencia UniDAC de la busqueda avanzada de articulos y SKU.           }
{******************************************************************************}
unit UniDataBusquedaDatosRepositorio;

interface

uses
  Uni, inLibBusquedaDatosPersistenciaIntf, inLibFamiliasArbol,
  inLibConexionesIntf;

function CrearRepositorioBusquedaDatosUniDAC(
  AConexion: TUniConnection): IRepositorioBusquedaDatos;

function TallaVarianteIA(const AConexiones: IServicioConexiones;
  const ASku: string): string;
function StockZapatosTallaIA(const AConexiones: IServicioConexiones;
  const AEmpresa, AAlmacen, ATalla, AEstilo: string): string;

implementation

uses
  System.Character, System.Classes, System.SysUtils, System.StrUtils, Data.DB,
  UniDataProveedoresTexto,
  UniDataConsultaCancelable,
  UniDataSeleccionFamiliaRepositorio;

const
  SQL_LISTAR_FAMILIAS =
    'SELECT CODIGO_FAM_FAM AS COD, ' +
    'COALESCE(NOMBRE_FAM_FAM, DESCRIPCION_FAM, ' +
    'CODIGO_FAM_FAM) AS NOM, ' +
    'COALESCE(CODIGO_PADRE_FAM, '''') AS PADRE ' +
    'FROM fza_articulos_familias ' +
    'WHERE IFNULL(ESACTIVO_FAM, ''S'') = ''S'' ' +
    'ORDER BY ORDEN_FAM, CODIGO_FAM_FAM';
  SQL_LISTAR_PROVEEDORES =
    'SELECT CODIGO_PRV_PRV, RAZON_SOCIAL_PRV, ' +
    SQL_COLUMNA_NOMBRE_MOSTRADO_PRV + ' ' +
    'FROM fza_proveedores ' +
    'WHERE IFNULL(ESACTIVO_PRV, ''S'') = ''S'' ' +
    'ORDER BY ' + CAMPO_NOMBRE_MOSTRADO_PRV + ', CODIGO_PRV_PRV';
  SQL_LISTAR_TEMPORADAS =
    'SELECT PV AS COD, PV AS NOM ' +
    'FROM fza_propiedades_valores ' +
    'WHERE ID_PROP_PV = ''TEMPORADA'' ' +
    'AND IFNULL(ESACTIVO_PV, ''S'') = ''S'' ' +
    'ORDER BY ORDEN_PV IS NULL, ORDEN_PV, PV, ID_PV_ARTPROP';
  SQL_LISTAR_COLORES_PALETA =
    'SELECT NOMBRE_ATB FROM fza_atributos_basicos ' +
    'WHERE ID_VA_ATB = ''CO'' AND ESACTIVO_ATB = ''S'' ' +
    'AND HEX_ATB REGEXP ''^#?[0-9A-Fa-f]{6}$'' ' +
    'ORDER BY ORDEN_ATB, CODIGO_ATB';
  SQL_BUSCAR_HEX_COLOR =
    'SELECT HEX_ATB FROM fza_atributos_basicos ' +
    'WHERE ID_VA_ATB = ''CO'' AND ESACTIVO_ATB = ''S'' ' +
    'AND HEX_ATB IS NOT NULL ' +
    'AND (UPPER(CODIGO_ATB) = :VALOR ' +
    'OR UPPER(REPLACE(CODIGO_ATB, ''_'', '' '')) = :VALOR ' +
    'OR UPPER(NOMBRE_ATB) = :VALOR ' +
    'OR UPPER(DESCRIPCION_ATB) = :VALOR) ' +
    'ORDER BY ORDEN_ATB, CODIGO_ATB LIMIT 1';
  SQL_BUSQUEDA_ANTES_DISTANCIA =
    'SELECT eti.CODIGO_ART_ART, eti.CODIGO_UNIDAD_SKU, ' +
    'eti.DESCRIPCION_ART, eti.ATR_CO, ' +
    'pal.CODIGO_ATB AS CODIGO_COLOR_BASICO, ' +
    'pal.NOMBRE_ATB AS COLOR_BASICO, ' +
    'pal.HEX_ATB AS HEX_COLOR_BASICO, ';
  SQL_BUSQUEDA_DESPUES_DISTANCIA =
    ', eti.ATR_TAL, ' +
    'COALESCE(stk.CANTIDAD_STOCK, 0) AS CANTIDAD_STOCK, ' +
    'COALESCE(stk.CANTIDAD_STOCK_ALMACEN, 0) ' +
    'AS CANTIDAD_STOCK_ALMACEN, stk.ALMACENES_STOCK, ' +
    'eti.CODIGO_BARRAS_CB, eti.CODIGO_FAM_ART, ' +
    'eti.NOMBRE_FAM_FAM, eti.CODIGO_PRV_PRV, ' +
    'eti.RAZON_SOCIAL_PRV, eti.REF_PROVEEDOR, ' +
    'eti.PROP_TEMPORADA, eti.PROP_MARCA, eti.PROP_MATERIAL, ' +
    'eti.PROP_GENERO, eti.ATRIBUTOS_TXT, eti.PROPIEDADES_TXT, ' +
    'eti.ESACTIVO_ART, eti.ESACTIVO_SKU ' +
    'FROM vi_articulos_skus_etiquetas eti ' +
    'LEFT JOIN (SELECT sa.CODIGO_UNIDAD_SKU_SA ' +
    'AS CODIGO_UNIDAD_SKU, atb.CODIGO_ATB, atb.NOMBRE_ATB, ' +
    'atb.DESCRIPCION_ATB, atb.HEX_ATB ' +
    'FROM fza_atributos_sku sa ' +
    'JOIN fza_atributos_valores av ON av.ID_AV = sa.ID_AV_SA ' +
    'AND av.ID_VA_AV = (SELECT EJ452.ID_ATB_VA FROM ' +
    'VI_VARIACIONES_EJES EJ452 WHERE EJ452.ID_VAR_VA = (SELECT ' +
    'SK452.CODIGO_VAR_SKU FROM fza_articulos_skus SK452 WHERE ' +
    'SK452.CODIGO_UNIDAD_SKU = sa.CODIGO_UNIDAD_SKU_SA) AND ' +
    'EJ452.EJE_VA = ''F'') ' +
    'JOIN fza_articulos_skus sku ' +
    'ON sku.CODIGO_UNIDAD_SKU = sa.CODIGO_UNIDAD_SKU_SA ' +
    'LEFT JOIN fza_articulos_atributos_basicos aab ' +
    'ON aab.CODIGO_ART_AAB = sku.CODIGO_ART_SKU ' +
    'AND aab.ID_AV_AAB = av.ID_AV ' +
    'LEFT JOIN fza_articulos_conjuntos_asign aca ' +
    'ON aca.CODIGO_ART_ACA = sku.CODIGO_ART_SKU ' +
    'AND aca.ID_VA_ACA = av.ID_VA_AV ' +
    'LEFT JOIN fza_atributos_conjuntos_det acd ' +
    'ON acd.ID_AC_ACD = aca.ID_AC_ACA ' +
    'AND acd.ID_AV_ACD = av.ID_AV ' +
    'LEFT JOIN fza_atributos_basicos atb ON atb.ID_ATB = CASE ' +
    'WHEN aab.CODIGO_ART_AAB IS NOT NULL THEN aab.ID_ATB_AAB ' +
    'WHEN acd.ID_ATB_ACD IS NOT NULL THEN acd.ID_ATB_ACD ' +
    'ELSE av.ID_ATB_AV END) pal ' +
    'ON pal.CODIGO_UNIDAD_SKU = eti.CODIGO_UNIDAD_SKU ' +
    'LEFT JOIN (SELECT CODIGO_UNIDAD_STK, ' +
    'SUM(CANTIDAD_STK) AS CANTIDAD_STOCK, ' +
    'SUM(CASE WHEN CODIGO_ALM_STK = :ALMACEN_DOC ' +
    'THEN CANTIDAD_STK ELSE 0 END) AS CANTIDAD_STOCK_ALMACEN, ' +
    'GROUP_CONCAT(DISTINCT CODIGO_ALM_STK ' +
    'ORDER BY CODIGO_ALM_STK SEPARATOR '', '') AS ALMACENES_STOCK ' +
    'FROM fza_articulos_stockactual ' +
    'GROUP BY CODIGO_UNIDAD_STK) stk ' +
    'ON stk.CODIGO_UNIDAD_STK = eti.CODIGO_UNIDAD_SKU ' +
    'WHERE 1 = 1';
  // FZ-ISSUE-2299: la vista calcula atributos, propiedades y medidas de
  // todo el catálogo antes de filtrar. Primero se buscan los artículos en
  // las tablas y después se pide a la vista solo esos.
  SQL_CANDIDATOS =
    'SELECT sku.CODIGO_ART_SKU FROM fza_articulos_skus sku ' +
    'JOIN fza_articulos art ON art.CODIGO_ART_ART = sku.CODIGO_ART_SKU ' +
    'WHERE 1 = 1';
  SQL_STOCK_CANDIDATO =
    'COALESCE((SELECT SUM(ST.CANTIDAD_STK) ' +
    'FROM fza_articulos_stockactual ST ' +
    'WHERE ST.CODIGO_UNIDAD_STK = sku.CODIGO_UNIDAD_SKU), 0)';
  // El mismo valor que ATR_CO y ATR_TAL en la vista.
  SQL_EJE_CANDIDATO =
    '(SELECT MAX(AV.AV) FROM fza_atributos_sku SA ' +
    'JOIN fza_atributos_valores AV ON AV.ID_AV = SA.ID_AV_SA ' +
    'JOIN vi_variaciones_ejes EJ ON EJ.ID_VAR_VA = sku.CODIGO_VAR_SKU ' +
    'AND EJ.EJE_VA = ''%s'' AND EJ.ID_ATB_VA = AV.ID_VA_AV ' +
    'WHERE SA.CODIGO_UNIDAD_SKU_SA = sku.CODIGO_UNIDAD_SKU)';
  PARAMETRO_ARTICULO = 'ARTICULO';

type
  TResultadoBusquedaDatosUniDAC = class(
    TInterfacedObject,
    IResultadoBusquedaDatos)
  private
    FDataSet: TDataSet;
  public
    constructor Create(ADataSet: TDataSet);
    destructor Destroy; override;
    function DataSet: TDataSet;
  end;

  // Antes de abrir la consulta, la limita a los artículos candidatos.
  TConsultaBusquedaDatosUniDAC = class(
    TConsultaCancelableUniDAC,
    IResultadoBusquedaDatos,
    IConsultaBusquedaDatos)
  private
    FCandidatos: TUniQuery;
  protected
    procedure Preparar; override;
  public
    destructor Destroy; override;
  end;

  TRepositorioBusquedaDatosUniDAC = class(
    TInterfacedObject,
    IRepositorioBusquedaDatos)
  private
    FConexion: TUniConnection;
    function ListarOpciones(
      const ASql: string): TOpcionesBusquedaDatos;
    function NombreParametroFamilia(AIndice: Integer): string;
    function ExpresionCampo(ACampo: Integer): string;
    function ExpresionCandidato(ACampo: Integer): string;
    function CrearCandidatos(AConexion: TUniConnection;
      const ACriterios: TCriteriosBusquedaDatos): TUniQuery;
    function CondicionValor(const ACriterios: TCriteriosBusquedaDatos;
      const ACampo, AUnidad: string;
      var AValor: string; out AParametro: string): string;
    procedure AsignarFamilias(AConsulta: TUniQuery;
      const AFamilias: string);
    function ListaFamilias(const AFamilias: string): string;
    function ConstruirDistanciaColor: string;
    procedure PrepararConsultaBase(
      AConsulta: TUniQuery;
      AProximidad: Boolean);
    procedure AplicarFiltrosDisponibilidad(
      AConsulta: TUniQuery;
      const ACriterios: TCriteriosBusquedaDatos);
    procedure AplicarFiltrosCatalogo(
      AConsulta: TUniQuery;
      const ACriterios: TCriteriosBusquedaDatos);
    procedure AplicarFiltroValor(
      AConsulta: TUniQuery;
      const ACriterios: TCriteriosBusquedaDatos;
      AProximidad: Boolean;
      var AValor: string;
      out AParametro: string);
    procedure AplicarOrdenYLimite(
      AConsulta: TUniQuery;
      AProximidad: Boolean;
      ALimite: Integer);
    procedure AsignarParametrosBusqueda(
      AConsulta: TUniQuery;
      const ACriterios: TCriteriosBusquedaDatos;
      AProximidad: Boolean;
      const AValor, AParametro: string);
  public
    constructor Create(AConexion: TUniConnection);
    function ListarFamiliasArbol: TFamiliasArbol;
    function LeerRutaFamilia(const ACodigoFamilia: string): string;
    function ConsultarProveedores: IResultadoBusquedaDatos;
    function ListarTemporadas: TOpcionesBusquedaDatos;
    function ListarColoresPaleta: TCadenasBusquedaDatos;
    function BuscarHexColor(
      const AValor: string): string;
    function PrepararBusqueda(
      const ACriterios: TCriteriosBusquedaDatos
    ): IConsultaBusquedaDatos;
  end;

function TallaVarianteIA(const AConexiones: IServicioConexiones;
  const ASku: string): string;
var
  Conexion: TUniConnection;
  Q: TUniQuery;
begin
  Result := '';
  if ASku <> '' then
  begin
    Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
    try
      Q := TUniQuery.Create(Conexion);
      Q.Connection := Conexion;
      Q.ReadOnly := True;
      Q.SQL.Text := 'SELECT ' + Format(SQL_EJE_CANDIDATO, ['P']) +
        ' AS talla FROM fza_articulos_skus sku ' +
        'WHERE sku.CODIGO_UNIDAD_SKU = :sku';
      Q.ParamByName('sku').AsString := ASku;
      Q.Open;
      if not Q.IsEmpty then
        Result := Trim(Q.FieldByName('talla').AsString);
    finally
      Conexion.Free;
    end;
  end;
end;

function StockZapatosTallaIA(const AConexiones: IServicioConexiones;
  const AEmpresa, AAlmacen, ATalla, AEstilo: string): string;
var
  Conexion: TUniConnection;
  Q: TUniQuery;
  Talla, Estilo, Detalle, Ambito: string;
  Pares: Double;
  Articulos: Integer;

  procedure Contar;
  begin
    // Igual que Ctrl+E, el eje P da la talla y el saldo positivo
    // se determina por SKU tras sumar lotes de los almacenes del ámbito.
    Q.SQL.Text :=
      'SELECT f.CODIGO_FAM_FAM, f.NOMBRE_FAM_FAM AS familia, ' +
      'COUNT(DISTINCT sku.CODIGO_ART_SKU) AS modelos, ' +
      'SUM(s.saldo) AS pares FROM (' +
      'SELECT st.CODIGO_UNIDAD_STK, SUM(st.CANTIDAD_STK) AS saldo ' +
      'FROM fza_articulos_stockactual st JOIN fza_almacenes m ' +
      'ON m.CODIGO_ALM_ALM = st.CODIGO_ALM_STK ' +
      'WHERE m.CODIGO_EMP_ALM = :empresa ' +
      'AND (:alm = '''' OR st.CODIGO_ALM_STK = :alm) ' +
      'GROUP BY st.CODIGO_UNIDAD_STK HAVING SUM(st.CANTIDAD_STK) > 0) s ' +
      'JOIN fza_articulos_skus sku ' +
      'ON sku.CODIGO_UNIDAD_SKU = s.CODIGO_UNIDAD_STK ' +
      'JOIN fza_articulos a ON a.CODIGO_ART_ART = sku.CODIGO_ART_SKU ' +
      'JOIN fza_articulos_familias f ON f.CODIGO_FAM_FAM = a.CODIGO_FAM_ART ' +
      'WHERE a.ESACTIVO_ART = ''S'' AND sku.ESACTIVO_SKU = ''S'' ' +
      'AND UPPER(f.NOMBRE_FAM_FAM) REGEXP ' +
      '''(^|[^[:alnum:]])(ZAP|ZAPATOS?)([^[:alnum:]]|$)'' ' +
      'AND (:estilo = '''' OR UPPER(f.NOMBRE_FAM_FAM) REGEXP ' +
      'CONCAT(''(^|[^[:alnum:]])'', :estilo, ''([^[:alnum:]]|$)'')) ' +
      'AND ' + Format(SQL_EJE_CANDIDATO, ['P']) + ' = :talla ' +
      'GROUP BY f.CODIGO_FAM_FAM, f.NOMBRE_FAM_FAM ORDER BY pares DESC';
    Q.ParamByName('empresa').AsString := AEmpresa;
    Q.ParamByName('alm').AsString := AAlmacen;
    Q.ParamByName('estilo').AsString := Estilo;
    Q.ParamByName('talla').AsString := Talla;
    Q.Open;
    Pares := 0;
    Articulos := 0;
    Detalle := '';
    while not Q.Eof do
    begin
      Pares := Pares + Q.FieldByName('pares').AsFloat;
      Inc(Articulos, Q.FieldByName('modelos').AsInteger);
      Detalle := Detalle + sLineBreak + Q.FieldByName('familia').AsString +
        ' · ' + FloatToStr(Q.FieldByName('pares').AsFloat);
      Q.Next;
    end;
  end;

  function EstiloValido: Boolean;
  var
    Letra: Char;
  begin
    Result := Length(Estilo) <= 40;
    for Letra in Estilo do
      if not (Letra.IsLetterOrDigit or (Letra = ' ')) then
        Result := False;
  end;

begin
  Talla := Trim(ATalla);
  Estilo := UpperCase(Trim(AEstilo));
  if Estilo = 'ESPORT' then
    Estilo := 'SPORT';
  Result := 'Revisa la empresa, la talla y el estilo.';
  if (AEmpresa <> '') and (Length(Talla) <= 30) and EstiloValido then
  begin
    Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
    try
      Q := TUniQuery.Create(Conexion);
      Q.Connection := Conexion;
      Q.ReadOnly := True;
      Conexion.StartTransaction;
      try
        Result := '¿Qué talla quieres consultar? Selecciona una variante ' +
          'en Ctrl+E o escribe la talla.';
        if (Talla <> '') and not SameText(Talla, 'actual') then
        begin
          Contar;
          Ambito := 'Empresa ' + AEmpresa;
          if AAlmacen <> '' then
            Ambito := Ambito + ' · almacén ' + AAlmacen
          else
            Ambito := Ambito + ' · todos sus almacenes';
          if Estilo <> '' then
            Estilo := ' ' + Estilo;
          Result := 'Zapatos' + Estilo + ' · talla ' + Talla +
            sLineBreak + Ambito + sLineBreak + FloatToStr(Pares) +
            ' pares en stock · ' + IntToStr(Articulos) + ' referencias' +
            Detalle + sLineBreak +
            'Por familia de zapatos, solo variantes activas con saldo positivo.';
        end;
      finally
        Conexion.Rollback;
      end;
    finally
      Conexion.Free;
    end;
  end;
end;

constructor TResultadoBusquedaDatosUniDAC.Create(ADataSet: TDataSet);
begin
  inherited Create;
  FDataSet := ADataSet;
end;

destructor TResultadoBusquedaDatosUniDAC.Destroy;
begin
  FreeAndNil(FDataSet);
  inherited;
end;

function TResultadoBusquedaDatosUniDAC.DataSet: TDataSet;
begin
  Result := FDataSet;
end;

destructor TConsultaBusquedaDatosUniDAC.Destroy;
begin
  FreeAndNil(FCandidatos);
  inherited;
end;

procedure TConsultaBusquedaDatosUniDAC.Preparar;
var
  aArticulos: TArray<string>;
  oLista: TStringBuilder;
  sArticulo: string;
  i, iArticulo: Integer;
begin
  if Assigned(FCandidatos) then
    AbrirCancelable(FCandidatos);
  if Assigned(FCandidatos) and FCandidatos.Active then
  begin
    aArticulos := [];
    while not FCandidatos.Eof do
    begin
      // Llegan por orden de artículo.
      sArticulo := FCandidatos.Fields[0].AsString;
      if (Length(aArticulos) = 0) or
         (aArticulos[High(aArticulos)] <> sArticulo) then
        aArticulos := aArticulos + [sArticulo];
      FCandidatos.Next;
    end;
    FCandidatos.Close;
    oLista := TStringBuilder.Create;
    try
      for i := 0 to High(aArticulos) do
      begin
        if i > 0 then
          oLista.Append(', ');
        oLista.Append(':' + PARAMETRO_ARTICULO).Append(i);
      end;
      if Length(aArticulos) = 0 then
        oLista.Append('NULL');
      Consulta.SQL[0] := Consulta.SQL[0] +
        ' AND eti.CODIGO_ART_ART IN (' + oLista.ToString + ')';
    finally
      oLista.Free;
    end;
    // Van seguidos y en orden: buscarlos por nombre uno a uno sería lento.
    iArticulo := 0;
    for i := 0 to Consulta.Params.Count - 1 do
      if StartsText(PARAMETRO_ARTICULO, Consulta.Params[i].Name) then
      begin
        Consulta.Params[i].AsString := aArticulos[iArticulo];
        Inc(iArticulo);
      end;
  end;
end;

constructor TRepositorioBusquedaDatosUniDAC.Create(
  AConexion: TUniConnection);
begin
  inherited Create;
  FConexion := AConexion;
end;

function TRepositorioBusquedaDatosUniDAC.ListarOpciones(
  const ASql: string): TOpcionesBusquedaDatos;
var
  iOpcion: Integer;
  oConsulta: TUniQuery;
begin
  SetLength(Result, 0);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := ASql;
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      iOpcion := Length(Result);
      SetLength(Result, iOpcion + 1);
      Result[iOpcion].Codigo := oConsulta.FieldByName('COD').AsString;
      Result[iOpcion].Nombre := oConsulta.FieldByName('NOM').AsString;
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioBusquedaDatosUniDAC.LeerRutaFamilia(
  const ACodigoFamilia: string): string;
begin
  Result := LeerRutaFamiliaUniDAC(FConexion, ACodigoFamilia);
end;

function TRepositorioBusquedaDatosUniDAC.ListarFamiliasArbol:
  TFamiliasArbol;
var
  iFamilia: Integer;
  oConsulta: TUniQuery;
begin
  SetLength(Result, 0);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := SQL_LISTAR_FAMILIAS;
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      iFamilia := Length(Result);
      SetLength(Result, iFamilia + 1);
      Result[iFamilia].Codigo :=
        oConsulta.FieldByName('COD').AsString;
      Result[iFamilia].Nombre :=
        oConsulta.FieldByName('NOM').AsString;
      Result[iFamilia].CodigoPadre :=
        oConsulta.FieldByName('PADRE').AsString;
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

// Un parametro por familia elegida: el IN con parametros deja que el
// indice de CODIGO_FAM_ART siga sirviendo.
function TRepositorioBusquedaDatosUniDAC.NombreParametroFamilia(
  AIndice: Integer): string;
begin
  Result := 'FAMILIA' + IntToStr(AIndice);
end;

function TRepositorioBusquedaDatosUniDAC.ConsultarProveedores:
  IResultadoBusquedaDatos;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.ReadOnly := True;
    oConsulta.SQL.Text := SQL_LISTAR_PROVEEDORES;
    oConsulta.Open;
    Result := TResultadoBusquedaDatosUniDAC.Create(oConsulta);
    oConsulta := nil;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioBusquedaDatosUniDAC.ListarTemporadas:
  TOpcionesBusquedaDatos;
begin
  Result := ListarOpciones(SQL_LISTAR_TEMPORADAS);
end;

function TRepositorioBusquedaDatosUniDAC.ListarColoresPaleta:
  TCadenasBusquedaDatos;
var
  iColor: Integer;
  oConsulta: TUniQuery;
begin
  SetLength(Result, 0);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := SQL_LISTAR_COLORES_PALETA;
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      iColor := Length(Result);
      SetLength(Result, iColor + 1);
      Result[iColor] := oConsulta.FieldByName('NOMBRE_ATB').AsString;
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioBusquedaDatosUniDAC.BuscarHexColor(
  const AValor: string): string;
var
  oConsulta: TUniQuery;
begin
  Result := '';
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := SQL_BUSCAR_HEX_COLOR;
    oConsulta.ParamByName('VALOR').AsString := UpperCase(Trim(AValor));
    oConsulta.Open;
    if not oConsulta.IsEmpty then
    begin
      Result := oConsulta.FieldByName('HEX_ATB').AsString;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioBusquedaDatosUniDAC.ExpresionCampo(
  ACampo: Integer): string;
begin
  case ACampo of
    CAMPO_ARTICULO:
      Result := 'eti.CODIGO_ART_ART';
    CAMPO_SKU:
      Result := 'eti.CODIGO_UNIDAD_SKU';
    CAMPO_DESCRIPCION:
      Result := 'eti.DESCRIPCION_ART';
    CAMPO_TALLA:
      Result := 'eti.ATR_TAL';
    CAMPO_COLOR:
      Result := 'eti.ATR_CO';
    CAMPO_COLOR_BASICO:
      Result :=
        'CONCAT_WS('' '', pal.CODIGO_ATB, pal.NOMBRE_ATB, ' +
        'pal.DESCRIPCION_ATB, pal.HEX_ATB)';
    CAMPO_CODIGO_BARRAS:
      Result := 'eti.CODIGO_BARRAS_CB';
    CAMPO_FAMILIA:
      Result :=
        'CONCAT_WS('' '', eti.CODIGO_FAM_ART, eti.NOMBRE_FAM_FAM)';
    CAMPO_PROVEEDOR:
      Result :=
        'CONCAT_WS('' '', eti.CODIGO_PRV_PRV, ' +
        'eti.RAZON_SOCIAL_PRV)';
    CAMPO_REF_PROVEEDOR:
      Result := 'eti.REF_PROVEEDOR';
    CAMPO_TEMPORADA:
      Result := 'eti.PROP_TEMPORADA';
    CAMPO_ALMACEN:
      Result := 'stk.ALMACENES_STOCK';
    CAMPO_PROPIEDADES:
      Result :=
        'CONCAT_WS('' '', eti.ATRIBUTOS_TXT, ' +
        'eti.PROPIEDADES_TXT)';
    else
      Result :=
        'CONCAT_WS('' '', eti.CODIGO_ART_ART, ' +
        'eti.CODIGO_UNIDAD_SKU, eti.DESCRIPCION_ART, eti.ATR_CO, ' +
        'eti.ATR_TAL, eti.CODIGO_BARRAS_CB, eti.CODIGO_FAM_ART, ' +
        'eti.NOMBRE_FAM_FAM, eti.CODIGO_PRV_PRV, ' +
        'eti.RAZON_SOCIAL_PRV, eti.REF_PROVEEDOR, ' +
        'eti.PROP_TEMPORADA, eti.ATRIBUTOS_TXT, ' +
        'eti.PROPIEDADES_TXT, stk.ALMACENES_STOCK, ' +
        'pal.CODIGO_ATB, pal.NOMBRE_ATB, pal.HEX_ATB)';
  end;
end;

// Los mismos campos, leídos de las tablas. Vacío: ese campo solo lo da la
// vista y la búsqueda no se puede adelantar.
function TRepositorioBusquedaDatosUniDAC.ExpresionCandidato(
  ACampo: Integer): string;
begin
  case ACampo of
    CAMPO_ARTICULO:
      Result := 'sku.CODIGO_ART_SKU';
    CAMPO_SKU:
      Result := 'sku.CODIGO_UNIDAD_SKU';
    CAMPO_DESCRIPCION:
      Result := 'art.DESCRIPCION_ART';
    CAMPO_TALLA:
      Result := Format(SQL_EJE_CANDIDATO, ['P']);
    CAMPO_COLOR:
      Result := Format(SQL_EJE_CANDIDATO, ['F']);
    CAMPO_CODIGO_BARRAS:
      // La condición del código de barras no usa la columna.
      Result := 'sku.CODIGO_UNIDAD_SKU';
    else
      Result := '';
  end;
end;

function TRepositorioBusquedaDatosUniDAC.ListaFamilias(
  const AFamilias: string): string;
var
  iFamilia: Integer;
begin
  Result := '';
  for iFamilia := 0 to High(CodigosFamiliaDesdeCsv(AFamilias)) do
  begin
    if Result <> '' then
      Result := Result + ', ';
    Result := Result + ':' + NombreParametroFamilia(iFamilia);
  end;
end;

procedure TRepositorioBusquedaDatosUniDAC.AsignarFamilias(
  AConsulta: TUniQuery; const AFamilias: string);
var
  iFamilia: Integer;
  aCodigos: TArray<string>;
begin
  aCodigos := CodigosFamiliaDesdeCsv(AFamilias);
  for iFamilia := 0 to High(aCodigos) do
    AConsulta.ParamByName(
      NombreParametroFamilia(iFamilia)).AsString := aCodigos[iFamilia];
end;

// nil si algún filtro solo lo puede resolver la vista. Las condiciones han
// de ser las mismas que las de la búsqueda: con otras, el límite de filas
// dejaría artículos fuera.
function TRepositorioBusquedaDatosUniDAC.CrearCandidatos(
  AConexion: TUniConnection;
  const ACriterios: TCriteriosBusquedaDatos): TUniQuery;
var
  sCampo, sFamilias, sParametro, sValor: string;
begin
  Result := nil;
  sValor := Trim(ACriterios.Valor);
  sCampo := ExpresionCandidato(ACriterios.Campo);
  if (ACriterios.Temporada = '') and
     (ACriterios.Campo <> CAMPO_PROXIMIDAD_COLOR) and
     ((sValor = '') or (sCampo <> '')) then
  begin
    Result := TUniQuery.Create(nil);
    Result.Connection := AConexion;
    Result.ReadOnly := True;
    Result.UniDirectional := True;
    Result.SQL.Text := SQL_CANDIDATOS;
    if ACriterios.Estado = 0 then
      Result.SQL.Add('AND art.ESACTIVO_ART = ''S'' ' +
        'AND sku.ESACTIVO_SKU = ''S''')
    else if ACriterios.Estado = 2 then
      Result.SQL.Add('AND (COALESCE(art.ESACTIVO_ART, ''N'') <> ''S'' ' +
        'OR COALESCE(sku.ESACTIVO_SKU, ''N'') <> ''S'')');
    if ACriterios.Stock = 1 then
      Result.SQL.Add('AND ' + SQL_STOCK_CANDIDATO + ' > 0')
    else if ACriterios.Stock = 2 then
      Result.SQL.Add('AND ' + SQL_STOCK_CANDIDATO + ' <= 0');
    sFamilias := ListaFamilias(ACriterios.Familias);
    if sFamilias <> '' then
      Result.SQL.Add('AND art.CODIGO_FAM_ART IN (' + sFamilias + ')');
    if ACriterios.Proveedor <> '' then
      Result.SQL.Add('AND EXISTS (SELECT 1 FROM ' +
        'fza_articulos_proveedores AP ' +
        'WHERE AP.CODIGO_ART_AP = sku.CODIGO_ART_SKU ' +
        'AND AP.ESPROVEEDORPRINCIPAL_AP = ''S'' ' +
        'AND AP.CODIGO_PRV_AP = :PROVEEDOR)');
    if sValor <> '' then
      Result.SQL.Add('AND ' + CondicionValor(ACriterios, sCampo,
        'sku.CODIGO_UNIDAD_SKU', sValor, sParametro));
    Result.SQL.Add('ORDER BY sku.CODIGO_ART_SKU');
    Result.SQL.Add('LIMIT ' + IntToStr(ACriterios.Limite));
    AsignarFamilias(Result, ACriterios.Familias);
    if ACriterios.Proveedor <> '' then
      Result.ParamByName('PROVEEDOR').AsString := ACriterios.Proveedor;
    if sValor <> '' then
      Result.ParamByName('BUSQUEDA').AsString := sParametro;
  end;
end;

function TRepositorioBusquedaDatosUniDAC.ConstruirDistanciaColor: string;
var
  sAzul: string;
  sRojo: string;
  sVerde: string;
begin
  sRojo :=
    'CONV(SUBSTRING(REPLACE(pal.HEX_ATB, ''#'', ''''), 1, 2), 16, 10)';
  sVerde :=
    'CONV(SUBSTRING(REPLACE(pal.HEX_ATB, ''#'', ''''), 3, 2), 16, 10)';
  sAzul :=
    'CONV(SUBSTRING(REPLACE(pal.HEX_ATB, ''#'', ''''), 5, 2), 16, 10)';
  Result := 'ROUND(SQRT(POW(' + sRojo +
    ' - :ROJO, 2) + POW(' + sVerde +
    ' - :VERDE, 2) + POW(' + sAzul +
    ' - :AZUL, 2)), 2)';
end;

procedure TRepositorioBusquedaDatosUniDAC.PrepararConsultaBase(
  AConsulta: TUniQuery;
  AProximidad: Boolean);
begin
  AConsulta.Connection := FConexion;
  AConsulta.ReadOnly := True;
  if AProximidad then
  begin
    AConsulta.SQL.Text := SQL_BUSQUEDA_ANTES_DISTANCIA +
      ConstruirDistanciaColor + ' AS DISTANCIA_COLOR' +
      SQL_BUSQUEDA_DESPUES_DISTANCIA;
  end
  else
  begin
    AConsulta.SQL.Text := SQL_BUSQUEDA_ANTES_DISTANCIA +
      'CAST(NULL AS DECIMAL(10, 2)) AS DISTANCIA_COLOR' +
      SQL_BUSQUEDA_DESPUES_DISTANCIA;
  end;
end;

procedure TRepositorioBusquedaDatosUniDAC.AplicarFiltrosDisponibilidad(
  AConsulta: TUniQuery;
  const ACriterios: TCriteriosBusquedaDatos);
begin
  if ACriterios.Estado = 0 then
  begin
    AConsulta.SQL.Add('AND eti.ESACTIVO_ART = ''S''');
    AConsulta.SQL.Add('AND eti.ESACTIVO_SKU = ''S''');
  end
  else if ACriterios.Estado = 2 then
  begin
    AConsulta.SQL.Add(
      'AND (COALESCE(eti.ESACTIVO_ART, ''N'') <> ''S''');
    AConsulta.SQL.Add(
      'OR COALESCE(eti.ESACTIVO_SKU, ''N'') <> ''S'')');
  end;
  if ACriterios.Stock = 1 then
    AConsulta.SQL.Add('AND COALESCE(stk.CANTIDAD_STOCK, 0) > 0')
  else if ACriterios.Stock = 2 then
    AConsulta.SQL.Add('AND COALESCE(stk.CANTIDAD_STOCK, 0) <= 0');
end;

procedure TRepositorioBusquedaDatosUniDAC.AplicarFiltrosCatalogo(
  AConsulta: TUniQuery;
  const ACriterios: TCriteriosBusquedaDatos);
var
  sLista: string;
begin
  sLista := ListaFamilias(ACriterios.Familias);
  if sLista <> '' then
    AConsulta.SQL.Add('AND eti.CODIGO_FAM_ART IN (' + sLista + ')');
  if ACriterios.Proveedor <> '' then
    AConsulta.SQL.Add('AND eti.CODIGO_PRV_PRV = :PROVEEDOR');
  if ACriterios.Temporada <> '' then
    AConsulta.SQL.Add('AND eti.PROP_TEMPORADA = :TEMPORADA');
end;

// Condición sobre el texto buscado, con el parámetro :BUSQUEDA.
function TRepositorioBusquedaDatosUniDAC.CondicionValor(
  const ACriterios: TCriteriosBusquedaDatos;
  const ACampo, AUnidad: string;
  var AValor: string; out AParametro: string): string;
var
  bNegada: Boolean;
  sBarras, sOperador: string;

  function Texto(const AExpresion: string): string;
  begin
    if ACriterios.DistinguirMayusculas then
      Result := 'BINARY COALESCE(' + AExpresion + ', '''')'
    else
      Result := 'UPPER(COALESCE(' + AExpresion + ', ''''))';
  end;

begin
  if not ACriterios.DistinguirMayusculas then
    AValor := UpperCase(AValor);
  bNegada := ACriterios.Coincidencia = 4;
  sOperador := ' LIKE :BUSQUEDA';
  AParametro := '%' + AValor + '%';
  case ACriterios.Coincidencia of
    1:
      AParametro := AValor + '%';
    2:
      begin
        sOperador := ' = :BUSQUEDA';
        AParametro := AValor;
      end;
    3:
      AParametro := '%' + AValor;
  end;
  // Todos los códigos de barras del SKU, también los de sus partidas: la
  // vista solo enseña el principal (FZ-ISSUE-2300).
  sBarras := AUnidad + ' IN (SELECT CB.CODIGO_UNIDAD_CB ' +
    'FROM fza_codigos_barras CB WHERE ' +
    Texto('CB.CODIGO_BARRAS_CB') + sOperador + ')';
  if ACriterios.Campo = CAMPO_CODIGO_BARRAS then
    Result := sBarras
  else if ACriterios.Campo = CAMPO_TODOS then
    Result := '(' + Texto(ACampo) + sOperador + ' OR ' + sBarras + ')'
  else
    Result := Texto(ACampo) + sOperador;
  if bNegada then
    Result := 'NOT (' + Result + ')';
end;

procedure TRepositorioBusquedaDatosUniDAC.AplicarFiltroValor(
  AConsulta: TUniQuery;
  const ACriterios: TCriteriosBusquedaDatos;
  AProximidad: Boolean;
  var AValor: string;
  out AParametro: string);
begin
  AParametro := AValor;
  if AProximidad then
    AConsulta.SQL.Add(
      'AND pal.HEX_ATB REGEXP ''^#?[0-9A-Fa-f]{6}$''')
  else if AValor <> '' then
    AConsulta.SQL.Add('AND ' + CondicionValor(ACriterios,
      ExpresionCampo(ACriterios.Campo), 'eti.CODIGO_UNIDAD_SKU',
      AValor, AParametro));
end;

procedure TRepositorioBusquedaDatosUniDAC.AplicarOrdenYLimite(
  AConsulta: TUniQuery;
  AProximidad: Boolean;
  ALimite: Integer);
begin
  if AProximidad then
  begin
    AConsulta.SQL.Add(
      'ORDER BY DISTANCIA_COLOR, eti.CODIGO_ART_ART,');
    AConsulta.SQL.Add('eti.CODIGO_UNIDAD_SKU');
  end
  else
  begin
    AConsulta.SQL.Add(
      'ORDER BY eti.CODIGO_ART_ART, eti.ATR_CO, eti.ATR_TAL,');
    AConsulta.SQL.Add('eti.CODIGO_UNIDAD_SKU');
  end;
  AConsulta.SQL.Add('LIMIT ' + IntToStr(ALimite));
end;

procedure TRepositorioBusquedaDatosUniDAC.AsignarParametrosBusqueda(
  AConsulta: TUniQuery;
  const ACriterios: TCriteriosBusquedaDatos;
  AProximidad: Boolean;
  const AValor, AParametro: string);
begin
  AConsulta.ParamByName('ALMACEN_DOC').AsString := ACriterios.Almacen;
  AsignarFamilias(AConsulta, ACriterios.Familias);
  if ACriterios.Proveedor <> '' then
    AConsulta.ParamByName('PROVEEDOR').AsString := ACriterios.Proveedor;
  if ACriterios.Temporada <> '' then
    AConsulta.ParamByName('TEMPORADA').AsString := ACriterios.Temporada;
  if AProximidad then
  begin
    AConsulta.ParamByName('ROJO').AsInteger := ACriterios.Rojo;
    AConsulta.ParamByName('VERDE').AsInteger := ACriterios.Verde;
    AConsulta.ParamByName('AZUL').AsInteger := ACriterios.Azul;
  end
  else if AValor <> '' then
    AConsulta.ParamByName('BUSQUEDA').AsString := AParametro;
end;

function TRepositorioBusquedaDatosUniDAC.PrepararBusqueda(
  const ACriterios: TCriteriosBusquedaDatos
): IConsultaBusquedaDatos;
var
  bProximidad: Boolean;
  oConexion: TUniConnection;
  oConsulta: TUniQuery;
  oResultado: TConsultaBusquedaDatosUniDAC;
  sParametro: string;
  sValor: string;
begin
  Result := nil;
  bProximidad := ACriterios.Campo = CAMPO_PROXIMIDAD_COLOR;
  sValor := Trim(ACriterios.Valor);
  oConsulta := nil;
  // Cancelar puede cortar la conexión: la sesión principal se conserva.
  oConexion := TUniConnection.Create(nil);
  try
    oConexion.Assign(FConexion);
    oConexion.LoginPrompt := False;
    oConsulta := TUniQuery.Create(nil);
    PrepararConsultaBase(oConsulta, bProximidad);
    oConsulta.Connection := oConexion;
    AplicarFiltrosDisponibilidad(oConsulta, ACriterios);
    AplicarFiltrosCatalogo(oConsulta, ACriterios);
    AplicarFiltroValor(
      oConsulta,
      ACriterios,
      bProximidad,
      sValor,
      sParametro);
    AplicarOrdenYLimite(oConsulta, bProximidad, ACriterios.Limite);
    AsignarParametrosBusqueda(
      oConsulta,
      ACriterios,
      bProximidad,
      sValor,
      sParametro);
    oResultado := TConsultaBusquedaDatosUniDAC.Create(
      oConexion, oConsulta);
    Result := oResultado;
    oConsulta := nil;
    oResultado.FCandidatos := CrearCandidatos(oConexion, ACriterios);
    oConexion := nil;
  except
    // Lo que ya es del resultado lo libera él.
    if Result = nil then
    begin
      FreeAndNil(oConsulta);
      FreeAndNil(oConexion);
    end;
    raise;
  end;
end;

function CrearRepositorioBusquedaDatosUniDAC(
  AConexion: TUniConnection): IRepositorioBusquedaDatos;
begin
  Result := TRepositorioBusquedaDatosUniDAC.Create(AConexion);
end;

end.
