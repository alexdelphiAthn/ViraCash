{******************************************************************************}
{                                                                              }
{  Modulo:       UniDataMovimientosSkuRepositorio                              }
{    Tipo:       Adaptador UniDAC                                              }
{ Version:       1.0.0                                                         }
{   Fecha:       07/08/2026                                                    }
{                                                                              }
{  Descripcion:                                                                }
{    Consulta el kardex de un SKU y ejecuta la reconstruccion global de stock. }
{******************************************************************************}
unit UniDataMovimientosSkuRepositorio;

interface

uses
  Uni, inLibContextoSesionIntf, inLibParametrosIntf,
  inLibMovimientosSkuPersistenciaIntf;

// El contexto limita la consulta si el usuario tiene las consultas
// restringidas a su empresa, almacén y caja.
function CrearRepositorioMovimientosSkuUniDAC(
  AConexion: TUniConnection;
  const AContexto: IContextoSesionAplicacion;
  const AParametros: IParametrosAplicacion): IRepositorioMovimientosSku;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  Data.DB,
  inLibFiltroUsuario,
  inLibPrestaShopColaSenal;

const
  SQL_MOVIMIENTOS_SKU =
    'SELECT m.NUMERO_MOV, m.FECHA_MOV, m.TIPO_DOC_MOV, ' +
    'm.SERIE_DOC_MOV, m.NUMERO_DOC_MOV, m.LINEA_MOV, ' +
    'm.CODIGO_ALM_MOV, m.CODIGO_ALM_CONTRA_MOV, m.TIPO_MOV, ' +
    'm.CANTIDAD_MOV, m.PRECIO_COSTE_UNITARIO_MOV, ' +
    'm.TOTAL_COSTE_MOV, m.PRECIO_MEDIO_MOV, m.ESACTIVO_MOV, ' +
    'SUM(CASE WHEN m.ESACTIVO_MOV = ''S'' THEN ' +
    '  CASE m.TIPO_MOV WHEN ''E'' THEN m.CANTIDAD_MOV ' +
    '    WHEN ''S'' THEN -m.CANTIDAD_MOV ELSE 0 END ' +
    '  ELSE 0 END) OVER (ORDER BY m.FECHA_MOV, m.NUMERO_MOV ' +
    '  ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS SALDO_STOCK ' +
    'FROM fza_movimientos_almacen m ' +
    'WHERE m.CODIGO_UNIDAD_MOV = :SKU ' +
    'AND (:EMPRESA = '''' OR m.CODIGO_EMP_MOV = :EMPRESA ' +
    ' OR m.CODIGO_EMP_MOV IS NULL) ' +
    'AND (:ALMACEN = '''' OR m.CODIGO_ALM_MOV = :ALMACEN ' +
    ' OR m.CODIGO_ALM_MOV IS NULL) ' +
    'ORDER BY m.FECHA_MOV DESC, m.NUMERO_MOV DESC';

type
  TConsultaMovimientosSkuUniDAC = class(
    TInterfacedObject,
    IConsultaMovimientosSku)
  private
    FConsulta: TUniQuery;
  public
    constructor Create(AConsulta: TUniQuery);
    destructor Destroy; override;
    function DataSet: TDataSet;
  end;

  TRepositorioMovimientosSkuUniDAC = class(
    TInterfacedObject,
    IRepositorioMovimientosSku)
  private
    FConexion: TUniConnection;
    FContexto: IContextoSesionAplicacion;
    FParametros: IParametrosAplicacion;
  public
    constructor Create(AConexion: TUniConnection;
      const AContexto: IContextoSesionAplicacion;
      const AParametros: IParametrosAplicacion);
    function ConsultarMovimientos(
      const ACodigoSku: string): IConsultaMovimientosSku;
    function ReconstruirStock: string;
  end;

constructor TConsultaMovimientosSkuUniDAC.Create(AConsulta: TUniQuery);
begin
  inherited Create;
  FConsulta := AConsulta;
end;

destructor TConsultaMovimientosSkuUniDAC.Destroy;
begin
  FreeAndNil(FConsulta);
  inherited;
end;

function TConsultaMovimientosSkuUniDAC.DataSet: TDataSet;
begin
  Result := FConsulta;
end;

constructor TRepositorioMovimientosSkuUniDAC.Create(
  AConexion: TUniConnection;
  const AContexto: IContextoSesionAplicacion;
  const AParametros: IParametrosAplicacion);
begin
  inherited Create;
  if AConexion = nil then
    raise EArgumentNilException.Create('AConexion');
  if AContexto = nil then
    raise EArgumentNilException.Create('AContexto');
  FConexion := AConexion;
  FContexto := AContexto;
  FParametros := AParametros;
end;

function TRepositorioMovimientosSkuUniDAC.ConsultarMovimientos(
  const ACodigoSku: string): IConsultaMovimientosSku;
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := FConexion;
    Consulta.SQL.Text := SQL_MOVIMIENTOS_SKU;
    Consulta.ParamByName('SKU').AsString := ACodigoSku;
    Consulta.ParamByName('EMPRESA').AsString := EmpresaRestringida(
      FContexto, FParametros);
    Consulta.ParamByName('ALMACEN').AsString := AlmacenRestringido(
      FContexto, FParametros);
    Consulta.Open;
    Result := TConsultaMovimientosSkuUniDAC.Create(Consulta);
  except
    FreeAndNil(Consulta);
    raise;
  end;
end;

function TRepositorioMovimientosSkuUniDAC.ReconstruirStock: string;
var
  Consulta: TUniQuery;
begin
  Result := '';
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := FConexion;
    Consulta.SQL.Text := 'CALL PRC_RECALCULAR_STOCK()';
    Consulta.Open;
    if not Consulta.IsEmpty then
      Result := Consulta.FieldByName('MENSAJE').AsString;
    if (not FConexion.InTransaction) and
       (not StartsText('ERROR', Result)) then
      SolicitarProcesadoPrestaShop;
  finally
    FreeAndNil(Consulta);
  end;
end;

function CrearRepositorioMovimientosSkuUniDAC(
  AConexion: TUniConnection;
  const AContexto: IContextoSesionAplicacion;
  const AParametros: IParametrosAplicacion): IRepositorioMovimientosSku;
begin
  Result := TRepositorioMovimientosSkuUniDAC.Create(AConexion, AContexto,
    AParametros);
end;

end.
