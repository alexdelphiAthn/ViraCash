{******************************************************************************}
{                                                                              }
{  Modulo:       UniDataEntradaAlbaranVentaRepositorio                        }
{    Tipo:       Adaptador UniDAC                                              }
{ Version:       1.0.0                                                         }
{   Fecha:       02/08/2026                                                    }
{                                                                              }
{  Descripcion:                                                                }
{    Lecturas UniDAC para la entrada de articulos en albaranes de venta.      }
{******************************************************************************}
unit UniDataEntradaAlbaranVentaRepositorio;

interface

uses
  Uni, inLibEntradaAlbaranVentaPersistenciaIntf, UniDataTarifasPrecioSql;

function CrearRepositorioEntradaAlbaranVentaUniDAC(
  AConexion: TUniConnection): IRepositorioEntradaAlbaranVenta;

// Búsqueda de artículos para TPV, presupuestos, pedidos y albaranes.
// Elegir una sola fila vigente. Un precio de variante permite encontrar
// el artículo, pero no es el precio de todas sus tallas y colores.
const
  SQL_TARIFA_BUSQUEDA_VENTA =
    'ta.CODIGO_TAR_ARTTAR, t.NOMBRE_TAR_TAR, ' +
    'IF(ta.CODIGO_UNIDAD_ARTTAR = '''', ta.PRECIO_FINAL_ARTTAR, NULL) ' +
    'AS PRECIO_FINAL_ARTTAR, ' +
    'IF(ta.CODIGO_UNIDAD_ARTTAR = '''', ta.FECHA_DESDE_ARTTAR, NULL) ' +
    'AS FECHA_DESDE_ARTTAR, ' +
    'IF(ta.CODIGO_UNIDAD_ARTTAR = '''', ta.FECHA_HASTA_ARTTAR, NULL) ' +
    'AS FECHA_HASTA_ARTTAR ';
  SQL_DESDE_BUSQUEDA_VENTA =
    'FROM fza_articulos v ' +
    'LEFT JOIN fza_articulos_familias af ' +
    'ON af.CODIGO_FAM_FAM = v.CODIGO_FAM_ART ' +
    'LEFT JOIN fza_articulos_proveedores pr ' +
    'ON pr.CODIGO_ART_AP = v.CODIGO_ART_ART ' +
    'AND pr.ESPROVEEDORPRINCIPAL_AP = ''S'' ' +
    'LEFT JOIN fza_proveedores p ON p.CODIGO_PRV_PRV = pr.CODIGO_PRV_AP ' +
    'LEFT JOIN fza_articulos_propiedades ap ' +
    'ON ap.CODIGO_ART_ART = v.CODIGO_ART_ART ' +
    'AND ap.CODIGO_PROP_ARTPROP = ''TEMPORADA'' ' +
    'AND ap.CODIGO_UNIDAD_ARTPROP = '''' ' +
    'LEFT JOIN fza_propiedades_valores pv ' +
    'ON pv.ID_PV_ARTPROP = ap.ID_PV_ARTPROP ' +
    'LEFT JOIN fza_articulos_tarifas ta ON ta.CODIGO_UNICO_ARTTAR = (' +
    'SELECT x.CODIGO_UNICO_ARTTAR FROM fza_articulos_tarifas x ' +
    'JOIN fza_tarifas tr ON tr.CODIGO_TAR_ARTTAR = x.CODIGO_TAR_ARTTAR ' +
    'AND tr.ESACTIVO_ARTTAR = ''S'' ' +
    'WHERE x.CODIGO_ART_ARTTAR = v.CODIGO_ART_ART ' +
    'AND x.CODIGO_TAR_ARTTAR = :TARIFA AND x.ESACTIVO_ARTTAR = ''S'' ' +
    'AND x.PRECIO_FINAL_ARTTAR IS NOT NULL ' +
    'AND (x.FECHA_DESDE_ARTTAR IS NULL ' +
    'OR x.FECHA_DESDE_ARTTAR <= :FECHA_TARIFA) ' +
    'AND (x.FECHA_HASTA_ARTTAR IS NULL ' +
    'OR x.FECHA_HASTA_ARTTAR >= :FECHA_TARIFA) ' +
    'AND (x.CODIGO_UNIDAD_ARTTAR = '''' OR EXISTS (' +
    'SELECT 1 FROM fza_articulos_skus s ' +
    'WHERE s.CODIGO_ART_SKU = x.CODIGO_ART_ARTTAR ' +
    'AND s.ESACTIVO_SKU = ''S'' ' +
    'AND (s.CODIGO_UNIDAD_SKU = x.CODIGO_UNIDAD_ARTTAR ' +
    'OR (LOCATE(''/*/'', x.CODIGO_UNIDAD_ARTTAR) = 0 ' +
    'AND LEFT(s.CODIGO_UNIDAD_SKU, CHAR_LENGTH(x.CODIGO_UNIDAD_ARTTAR)+1) ' +
    '= CONCAT(x.CODIGO_UNIDAD_ARTTAR, ''/'')))) ' +
    // El patrón ART/*/TALLA exige un SKU activo con esa talla en el
    // eje principal. No se puede deducir del texto del código de SKU.
    'OR (LOCATE(''/*/'', x.CODIGO_UNIDAD_ARTTAR) > 0 AND EXISTS (' +
    'SELECT 1 FROM fza_articulos_skus SKU ' +
    'JOIN fza_atributos_sku ATS ' +
    'ON ATS.CODIGO_UNIDAD_SKU_SA = SKU.CODIGO_UNIDAD_SKU ' +
    SQL_ATRIBUTO_TALLA +
    'WHERE SKU.CODIGO_ART_SKU = x.CODIGO_ART_ARTTAR ' +
    'AND SKU.ESACTIVO_SKU = ''S'' ' +
    'AND x.CODIGO_UNIDAD_ARTTAR = ' + SQL_UNIDAD_TALLA + '))) ' +
    'ORDER BY (x.CODIGO_UNIDAD_ARTTAR = '''') DESC, ' +
    'x.FECHA_DESDE_ARTTAR DESC, x.CODIGO_UNICO_ARTTAR DESC LIMIT 1) ' +
    'LEFT JOIN fza_tarifas t ON t.CODIGO_TAR_ARTTAR = ta.CODIGO_TAR_ARTTAR ';

  SQL_ARTICULOS_BUSQUEDA_VENTA =
    'SELECT DISTINCT v.CODIGO_ART_ART, v.ESACTIVO_ART, v.DESCRIPCION_ART, ' +
    'v.CODIGO_FAM_ART, af.DESCRIPCION_FAM, ' +
    'pr.CODIGO_PRV_AP AS CODIGO_PRV_PRV, ' +
    'p.RAZON_SOCIAL_PRV AS RAZON_SOCIAL_PROVEEDOR, ' +
    'pr.REF_PROVEEDOR_AP AS REF_PROVEEDOR, ' +
    'pr.ESPROVEEDORPRINCIPAL_AP AS ESPROVEEDORPRINCIPAL, ' +
    'pr.PRECIO_ULT_COMPRA_AP AS PRECIO_ULT_COMPRA, ' +
    SQL_TARIFA_BUSQUEDA_VENTA +
    ', IF(ta.CODIGO_UNIDAD_ARTTAR = '''', ta.PRECIO_SALIDA_ARTTAR, NULL) ' +
    'AS PRECIO_SALIDA_ARTTAR, ' +
    'IF(ta.CODIGO_UNIDAD_ARTTAR = '''', ta.PRECIO_DTO_ARTTAR, NULL) ' +
    'AS PRECIO_DTO_ARTTAR, ' +
    'IF(ta.CODIGO_UNIDAD_ARTTAR = '''', ta.PORCENTAJE_DTO_ARTTAR, NULL) ' +
    'AS PORCENTAJE_DTO_ARTTAR, t.ESIMP_INCL_TAR, ' +
    'iv.NOMBRE_TIPO_IVA_IVATIP, ' +
    'v.TIPO_IVA_ART, v.TIPO_CANTIDAD_ART, ' +
    'v.USUARIO_MODIF, v.INSTANTE_ALTA, v.INSTANTE_MODIF, ' +
    'v.USUARIO_ALTA, v.ESACTIVO_FIJO_ART, ' +
    'COALESCE(pv.PV, ap.VALOR_LIBRE_ARTPROP, '''') AS TEMPORADA ' +
    SQL_DESDE_BUSQUEDA_VENTA +
    'LEFT JOIN fza_ivas_tipos iv ' +
    'ON iv.CODIGO_ABREVIATURA_IVA_IVATIP = v.TIPO_IVA_ART ' +
    'WHERE v.ESACTIVO_ART = ''S'' ORDER BY v.ORDEN_ART';

implementation

uses
  System.SysUtils, Data.DB;

const
  SQL_SKUS =
    'SELECT SK.CODIGO_UNIDAD_SKU, SK.CODIGO_ART_SKU, ' +
    'GROUP_CONCAT(AV.AV ORDER BY COALESCE(VA.ORDEN_VA, 999), ' +
    'AV.ORDEN_AV SEPARATOR '' / '') AS ATRIBUTOS ' +
    'FROM fza_articulos_skus SK ' +
    'LEFT JOIN fza_atributos_sku SA ' +
    'ON SA.CODIGO_UNIDAD_SKU_SA = SK.CODIGO_UNIDAD_SKU ' +
    'LEFT JOIN fza_atributos_valores AV ' +
    'ON AV.ID_AV = SA.ID_AV_SA ' +
    'LEFT JOIN fza_variaciones_atributos VA ' +
    'ON VA.ID_VAR_VA = SK.CODIGO_VAR_SKU ' +
    'AND VA.ID_ATB_VA = AV.ID_VA_AV ' +
    'WHERE SK.CODIGO_ART_SKU = :art ' +
    'AND COALESCE(SK.ESACTIVO_SKU, ''S'') = ''S'' ' +
    'GROUP BY SK.CODIGO_UNIDAD_SKU, SK.CODIGO_ART_SKU ' +
    'ORDER BY SK.CODIGO_UNIDAD_SKU';
  SQL_CONFIGURACION_ARTICULO =
    'SELECT a.ESTRAZABLE_ART, a.ESVARIACION_ART, ' +
    '(SELECT COUNT(*) ' +
    'FROM fza_articulos_skus sk ' +
    'WHERE sk.CODIGO_ART_SKU = a.CODIGO_ART_ART ' +
    'AND COALESCE(sk.ESACTIVO_SKU, ''S'') = ''S'') AS NUM_SKUS ' +
    'FROM fza_articulos a ' +
    'WHERE a.CODIGO_ART_ART = :art';

type
  TConsultaEntradaAlbaranVentaUniDAC = class(
    TInterfacedObject,
    IConsultaEntradaAlbaranVenta)
  private
    FConsulta: TUniQuery;
  public
    constructor Create(AConsulta: TUniQuery);
    destructor Destroy; override;
    function DataSet: TDataSet;
  end;

  TRepositorioEntradaAlbaranVentaUniDAC = class(
    TInterfacedObject,
    IRepositorioEntradaAlbaranVenta)
  private
    FConexion: TUniConnection;
    function NuevaConsulta: TUniQuery;
  public
    constructor Create(AConexion: TUniConnection);
    function ConsultarArticulos(
      const ATarifa: string;
      AFecha: TDateTime): IConsultaEntradaAlbaranVenta;
    function ConsultarSkus(
      const ACodigoArticulo: string): IConsultaEntradaAlbaranVenta;
    function LeerConfiguracionArticulo(
      const ACodigoArticulo: string): TConfiguracionArticuloAlbaranVenta;
  end;

constructor TConsultaEntradaAlbaranVentaUniDAC.Create(
  AConsulta: TUniQuery);
begin
  inherited Create;
  FConsulta := AConsulta;
end;

destructor TConsultaEntradaAlbaranVentaUniDAC.Destroy;
begin
  FreeAndNil(FConsulta);
  inherited;
end;

function TConsultaEntradaAlbaranVentaUniDAC.DataSet: TDataSet;
begin
  Result := FConsulta;
end;

constructor TRepositorioEntradaAlbaranVentaUniDAC.Create(
  AConexion: TUniConnection);
begin
  inherited Create;
  if AConexion = nil then
    raise EArgumentNilException.Create('AConexion');
  FConexion := AConexion;
end;

function TRepositorioEntradaAlbaranVentaUniDAC.NuevaConsulta:
  TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  Result.Connection := FConexion;
end;

function TRepositorioEntradaAlbaranVentaUniDAC.ConsultarArticulos(
  const ATarifa: string;
  AFecha: TDateTime): IConsultaEntradaAlbaranVenta;
var
  Consulta: TUniQuery;
begin
  Consulta := NuevaConsulta;
  try
    Consulta.SQL.Text := SQL_ARTICULOS_BUSQUEDA_VENTA;
    Consulta.ParamByName('tarifa').AsString := ATarifa;
    Consulta.ParamByName('FECHA_TARIFA').AsDate := AFecha;
    Consulta.Open;
    Result := TConsultaEntradaAlbaranVentaUniDAC.Create(Consulta);
  except
    FreeAndNil(Consulta);
    raise;
  end;
end;

function TRepositorioEntradaAlbaranVentaUniDAC.ConsultarSkus(
  const ACodigoArticulo: string): IConsultaEntradaAlbaranVenta;
var
  Consulta: TUniQuery;
begin
  Consulta := NuevaConsulta;
  try
    Consulta.SQL.Text := SQL_SKUS;
    Consulta.ParamByName('art').AsString := ACodigoArticulo;
    Consulta.Open;
    Result := TConsultaEntradaAlbaranVentaUniDAC.Create(Consulta);
  except
    FreeAndNil(Consulta);
    raise;
  end;
end;

function TRepositorioEntradaAlbaranVentaUniDAC.LeerConfiguracionArticulo(
  const ACodigoArticulo: string): TConfiguracionArticuloAlbaranVenta;
var
  Consulta: TUniQuery;
begin
  Result := Default(TConfiguracionArticuloAlbaranVenta);
  Consulta := NuevaConsulta;
  try
    Consulta.SQL.Text := SQL_CONFIGURACION_ARTICULO;
    Consulta.ParamByName('art').AsString := ACodigoArticulo;
    Consulta.Open;
    if not Consulta.IsEmpty then
    begin
      Result.EsTrazable :=
        Consulta.FieldByName('ESTRAZABLE_ART').AsString = 'S';
      Result.EsVariacion :=
        Consulta.FieldByName('ESVARIACION_ART').AsString = 'S';
      Result.NumeroSkus := Consulta.FieldByName('NUM_SKUS').AsInteger;
    end;
  finally
    FreeAndNil(Consulta);
  end;
end;

function CrearRepositorioEntradaAlbaranVentaUniDAC(
  AConexion: TUniConnection): IRepositorioEntradaAlbaranVenta;
begin
  Result := TRepositorioEntradaAlbaranVentaUniDAC.Create(AConexion);
end;

end.
