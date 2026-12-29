unit UniDataInformeBalanceSinTallasRepositorio;

interface

uses
  Uni, inLibInformeBalanceSinTallasPersistenciaIntf;

function CrearRepositorioInformeBalanceSinTallasUniDAC(
  AConexion: TUniConnection): IRepositorioInformeBalanceSinTallas;
function CompletarResumenBalanceUniDAC(AConexion: TUniConnection;
  const AOrigen: IResultadoInformeBalanceSinTallas;
  const ACriterios: TCriteriosInformeBalanceSinTallas):
  IResultadoInformeBalanceSinTallas;

implementation

uses
  System.SysUtils, Data.DB,
  UniDataBalanceUnidades, UniDataBalanceComplementos;

type
  TResultadoInformeBalanceSinTallasUniDAC = class(
    TInterfacedObject,
    IResultadoInformeBalanceSinTallas)
  private
    FDataSet: TDataSet;
    FUnidades: TIndiceArticulosBalance;
  public
    constructor Create(ADataSet: TDataSet;
      AUnidades: TIndiceArticulosBalance);
    destructor Destroy; override;
    function DataSet: TDataSet;
    function UnidadArticulo(const ACodigoArticulo: string): string;
    function RotuloFila(const ACodigoArticulo: string): string;
  end;

  TRepositorioInformeBalanceSinTallasUniDAC = class(
    TInterfacedObject,
    IRepositorioInformeBalanceSinTallas)
  private
    FConexion: TUniConnection;
  public
    constructor Create(AConexion: TUniConnection);
    function Preparar(
      const ACriterios: TCriteriosInformeBalanceSinTallas
    ): IResultadoInformeBalanceSinTallas;
  end;

constructor TResultadoInformeBalanceSinTallasUniDAC.Create(
  ADataSet: TDataSet; AUnidades: TIndiceArticulosBalance);
begin
  inherited Create;
  FDataSet := ADataSet;
  FUnidades := AUnidades;
end;

destructor TResultadoInformeBalanceSinTallasUniDAC.Destroy;
begin
  FreeAndNil(FUnidades);
  FreeAndNil(FDataSet);
  inherited Destroy;
end;

function TResultadoInformeBalanceSinTallasUniDAC.DataSet: TDataSet;
begin
  Result := FDataSet;
end;

function TResultadoInformeBalanceSinTallasUniDAC.UnidadArticulo(
  const ACodigoArticulo: string): string;
var
  rDatos: TDatosArticuloBalance;
begin
  if FUnidades.TryGetValue(UpperCase(Trim(ACodigoArticulo)), rDatos) then
    Result := rDatos.Unidad
  else
    Result := '';
end;

function TResultadoInformeBalanceSinTallasUniDAC.RotuloFila(
  const ACodigoArticulo: string): string;
var
  rDatos: TDatosArticuloBalance;
begin
  if FUnidades.TryGetValue(UpperCase(Trim(ACodigoArticulo)), rDatos) then
    Result := rDatos.RotuloFila
  else
    Result := '';
end;

constructor TRepositorioInformeBalanceSinTallasUniDAC.Create(
  AConexion: TUniConnection);
begin
  inherited Create;
  FConexion := AConexion;
end;

function TRepositorioInformeBalanceSinTallasUniDAC.Preparar(
  const ACriterios: TCriteriosInformeBalanceSinTallas
): IResultadoInformeBalanceSinTallas;
var
  oConsulta: TUniQuery;
  oDatos: TDataSet;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'CALL PRC_GET_BALANCE_ALMACEN_SIN_TALLAS(' +
      ':pMODO, :pDESDE, :pHASTA, :pALM, :pFAM, :pPRV, :pTMP, :pART, ' +
      ':pTAR, :pDESG, :pBND, :pN1, :pN2, :pN3, :pNFAM)';
    oConsulta.ParamByName('pMODO').AsString := ACriterios.Modo;
    oConsulta.ParamByName('pDESDE').AsDateTime := ACriterios.FechaDesde;
    oConsulta.ParamByName('pHASTA').AsDateTime := ACriterios.FechaHasta;
    oConsulta.ParamByName('pALM').AsString := ACriterios.Almacenes;
    oConsulta.ParamByName('pFAM').AsString := ACriterios.Familias;
    oConsulta.ParamByName('pPRV').AsString := ACriterios.Proveedores;
    oConsulta.ParamByName('pTMP').AsString := ACriterios.Temporadas;
    oConsulta.ParamByName('pART').AsString := ACriterios.Articulos;
    oConsulta.ParamByName('pTAR').AsString := ACriterios.Tarifa;
    oConsulta.ParamByName('pDESG').AsString := ACriterios.Desglosado;
    oConsulta.ParamByName('pBND').AsString := ACriterios.Bandas;
    oConsulta.ParamByName('pN1').AsString := ACriterios.Nivel1;
    oConsulta.ParamByName('pN2').AsString := ACriterios.Nivel2;
    oConsulta.ParamByName('pN3').AsString := ACriterios.Nivel3;
    oConsulta.ParamByName('pNFAM').AsInteger := ACriterios.NivelFamilia;
    oConsulta.Open;
    if ACriterios.VerCostes then
    begin
      oDatos := oConsulta;
      oConsulta := nil;
    end
    else
      oDatos := BalanceSinCostes(oConsulta);
    try
      Result := TResultadoInformeBalanceSinTallasUniDAC.Create(
        oDatos, PrecargarUnidadesBalance(FConexion, oDatos));
    except
      oDatos.Free;
      raise;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function CompletarResumenBalanceUniDAC(AConexion: TUniConnection;
  const AOrigen: IResultadoInformeBalanceSinTallas;
  const ACriterios: TCriteriosInformeBalanceSinTallas):
  IResultadoInformeBalanceSinTallas;
var
  oDatos: TDataSet;
begin
  oDatos := CompletarDatosResumenBalance(AConexion, AOrigen.DataSet,
    ACriterios);
  try
    Result := TResultadoInformeBalanceSinTallasUniDAC.Create(oDatos,
      PrecargarUnidadesBalance(AConexion, oDatos));
  except
    oDatos.Free;
    raise;
  end;
end;

function CrearRepositorioInformeBalanceSinTallasUniDAC(
  AConexion: TUniConnection): IRepositorioInformeBalanceSinTallas;
begin
  Result := TRepositorioInformeBalanceSinTallasUniDAC.Create(AConexion);
end;

end.
