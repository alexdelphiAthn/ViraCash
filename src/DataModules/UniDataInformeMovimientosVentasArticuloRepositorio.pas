unit UniDataInformeMovimientosVentasArticuloRepositorio;

interface

uses
  Uni, inLibInformeMovimientosVentasArticuloPersistenciaIntf;

function CrearRepositorioInformeMovimientosVentasArticuloUniDAC(
  AConexion: TUniConnection):
  IRepositorioInformeMovimientosVentasArticulo;

implementation

uses
  System.SysUtils, System.StrUtils, System.Classes, Data.DB, Datasnap.DBClient;

const
  FILAS_POR_BLOQUE_INFORME = 1000;
  // Desde el script 744 el procedimiento recibe también la tarifa y la
  // empresa (PVP y precio de salida). Una BBDD sin 744 tiene 17.
  PARAMETROS_CON_TARIFA = 19;
  SQL_PARAMETROS_PROCEDIMIENTO =
    'SELECT COUNT(*) AS PARAMETROS FROM information_schema.PARAMETERS ' +
    'WHERE SPECIFIC_SCHEMA = DATABASE() ' +
    'AND SPECIFIC_NAME = ''PRC_GET_MOV_VENTAS_ART'' ' +
    'AND ROUTINE_TYPE = ''PROCEDURE''';

type
  TUniQueryMovimientosVentasArticulo = class(TUniQuery);

  TResultadoInformeMovimientosVentasArticuloUniDAC = class(
    TInterfacedObject,
    IResultadoInformeMovimientosVentasArticulo)
  private
    FDataSet: TDataSet;
  public
    constructor Create(ADataSet: TDataSet);
    destructor Destroy; override;
    function DataSet: TDataSet;
  end;

  TRepositorioInformeMovimientosVentasArticuloUniDAC = class(
    TInterfacedObject,
    IRepositorioInformeMovimientosVentasArticulo)
  private
    FConexion: TUniConnection;
    function CodigoOrden(AOrden: TOrdenMovVentasArt): string;
    function AceptaTarifa: Boolean;
  public
    constructor Create(AConexion: TUniConnection);
    function Preparar(
      const ACriterios: TCriteriosInformeMovimientosVentasArticulo
    ): IResultadoInformeMovimientosVentasArticulo;
  end;

constructor TResultadoInformeMovimientosVentasArticuloUniDAC.Create(
  ADataSet: TDataSet);
begin
  inherited Create;
  FDataSet := ADataSet;
end;

destructor TResultadoInformeMovimientosVentasArticuloUniDAC.Destroy;
begin
  FreeAndNil(FDataSet);
  inherited Destroy;
end;

function TResultadoInformeMovimientosVentasArticuloUniDAC.DataSet: TDataSet;
begin
  Result := FDataSet;
end;

constructor TRepositorioInformeMovimientosVentasArticuloUniDAC.Create(
  AConexion: TUniConnection);
begin
  inherited Create;
  FConexion := AConexion;
end;

function TRepositorioInformeMovimientosVentasArticuloUniDAC.CodigoOrden(
  AOrden: TOrdenMovVentasArt): string;
begin
  case AOrden of
    omvaArticuloDescripcion:
      Result := 'AD';
    omvaUnidadesEntrada:
      Result := 'UE';
    omvaImporteEntrada:
      Result := 'IE';
    omvaUnidadesVenta:
      Result := 'UV';
    omvaImporteVenta:
      Result := 'IV';
    omvaImporteCoste:
      Result := 'IC';
    omvaBeneficio:
      Result := 'IB';
    omvaPorcentajeBeneficio:
      Result := 'PB';
    omvaVentaEntrada:
      Result := 'VC';
    omvaPorcentajeVentaEntrada:
      Result := 'VE';
    omvaMargen1:
      Result := 'M1';
    omvaMargen2:
      Result := 'M2';
    omvaPorcentajeVendido:
      Result := 'VD';
    omvaPorcentajeVentas:
      Result := 'PV';
  else
    Result := '';
  end;
end;

function TRepositorioInformeMovimientosVentasArticuloUniDAC.AceptaTarifa:
  Boolean;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := SQL_PARAMETROS_PROCEDIMIENTO;
    oConsulta.Open;
    Result := oConsulta.FieldByName('PARAMETROS').AsInteger >=
      PARAMETROS_CON_TARIFA;
  finally
    FreeAndNil(oConsulta);
  end;
end;

// El informe permite plantillas personalizadas. Los campos protegidos se
// conservan sin datos para que tampoco se puedan leer desde otra plantilla.
function MovimientosSinCostes(
  AOrigen: TDataSet): IResultadoInformeMovimientosVentasArticulo;
var
  Datos: TClientDataSet;
  I: Integer;
  Campo: TField;
begin
  Datos := TClientDataSet.Create(nil);
  try
    Datos.FieldDefs.Assign(AOrigen.FieldDefs);
    for I := 0 to Datos.FieldDefs.Count - 1 do
      Datos.FieldDefs[I].Attributes := Datos.FieldDefs[I].Attributes -
        [Data.DB.faRequired, Data.DB.faReadonly];
    Datos.CreateDataSet;
    Datos.LogChanges := False;
    for I := 0 to Datos.FieldCount - 1 do
    begin
      Campo := Datos.Fields[I];
      Campo.Required := False;
      Campo.ReadOnly := False;
      Campo.Visible := not MatchText(Campo.FieldName,
        ['COSTE_ART', 'IMP_ENT_TOT', 'IMP_COSTE', 'BENEFICIO', 'VENTA_ENT',
         'PCT_BNFCO', 'VENT_ENT', 'MARGEN1', 'MARGEN2']);
    end;
    AOrigen.First;
    while not AOrigen.Eof do
    begin
      Datos.Append;
      for I := 0 to Datos.FieldCount - 1 do
        if Datos.Fields[I].Visible then
          Datos.Fields[I].Value := AOrigen.Fields[I].Value;
      Datos.Post;
      AOrigen.Next;
    end;
    Datos.First;
    Result := TResultadoInformeMovimientosVentasArticuloUniDAC.Create(Datos);
    Datos := nil;
  finally
    Datos.Free;
  end;
end;

function TRepositorioInformeMovimientosVentasArticuloUniDAC.Preparar(
  const ACriterios: TCriteriosInformeMovimientosVentasArticulo
): IResultadoInformeMovimientosVentasArticulo;
var
  bAceptaTarifa: Boolean;
  oConsulta: TUniQuery;
begin
  bAceptaTarifa := AceptaTarifa;
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.FetchRows := FILAS_POR_BLOQUE_INFORME;
    TUniQueryMovimientosVentasArticulo(oConsulta).FetchAll := True;
    oConsulta.SQL.Text :=
      'CALL PRC_GET_MOV_VENTAS_ART(' +
      ':pDESDE, :pHASTA, :pINICMP, :pALM, :pFAM, :pPRV, :pTMP, :pART, ' +
      ':pN1, :pN2, :pN3, :pNFAM, :pSOLOVEN, :pCONIMP, :pORDEN, ' +
      ':pORDENDESC, :pENTGLOBAL';
    if bAceptaTarifa then
      oConsulta.SQL.Text := oConsulta.SQL.Text + ', :pTARIFA, :pEMPRESA';
    oConsulta.SQL.Text := oConsulta.SQL.Text + ')';
    oConsulta.ParamByName('pDESDE').AsDateTime := ACriterios.FechaDesde;
    oConsulta.ParamByName('pHASTA').AsDateTime := ACriterios.FechaHasta;
    if ACriterios.UsarInicioCompras then
      oConsulta.ParamByName('pINICMP').AsDateTime :=
        ACriterios.InicioCompras
    else
      oConsulta.ParamByName('pINICMP').Clear;
    oConsulta.ParamByName('pALM').AsString := ACriterios.Almacenes;
    oConsulta.ParamByName('pFAM').AsString := ACriterios.Familias;
    oConsulta.ParamByName('pPRV').AsString := ACriterios.Proveedores;
    oConsulta.ParamByName('pTMP').AsString := ACriterios.Temporadas;
    oConsulta.ParamByName('pART').AsString := ACriterios.Articulos;
    oConsulta.ParamByName('pN1').AsString := ACriterios.Nivel1;
    oConsulta.ParamByName('pN2').AsString := ACriterios.Nivel2;
    oConsulta.ParamByName('pN3').AsString := ACriterios.Nivel3;
    oConsulta.ParamByName('pNFAM').AsInteger := ACriterios.NivelFamilia;
    if ACriterios.SoloVentas then
      oConsulta.ParamByName('pSOLOVEN').AsString := 'S'
    else
      oConsulta.ParamByName('pSOLOVEN').AsString := 'N';
    if ACriterios.ConImpuestos then
      oConsulta.ParamByName('pCONIMP').AsString := 'S'
    else
      oConsulta.ParamByName('pCONIMP').AsString := 'N';
    if ACriterios.UsarOrden and
       (ACriterios.VerCostes or
        not (ACriterios.Orden in ORDENES_CON_COSTE_MOV_VENTAS)) then
      oConsulta.ParamByName('pORDEN').AsString :=
        CodigoOrden(ACriterios.Orden)
    else
      oConsulta.ParamByName('pORDEN').AsString := '';
    if ACriterios.OrdenDescendente then
      oConsulta.ParamByName('pORDENDESC').AsString := 'S'
    else
      oConsulta.ParamByName('pORDENDESC').AsString := 'N';
    if ACriterios.EntradasGlobales then
      oConsulta.ParamByName('pENTGLOBAL').AsString := 'S'
    else
      oConsulta.ParamByName('pENTGLOBAL').AsString := 'N';
    if bAceptaTarifa then
    begin
      oConsulta.ParamByName('pTARIFA').AsString := ACriterios.Tarifa;
      oConsulta.ParamByName('pEMPRESA').AsString := ACriterios.Empresa;
    end;
    oConsulta.Open;
    if ACriterios.VerCostes then
    begin
      Result :=
        TResultadoInformeMovimientosVentasArticuloUniDAC.Create(oConsulta);
      oConsulta := nil;
    end
    else
      Result := MovimientosSinCostes(oConsulta);
  finally
    FreeAndNil(oConsulta);
  end;
end;

function CrearRepositorioInformeMovimientosVentasArticuloUniDAC(
  AConexion: TUniConnection):
  IRepositorioInformeMovimientosVentasArticulo;
begin
  Result :=
    TRepositorioInformeMovimientosVentasArticuloUniDAC.Create(AConexion);
end;

end.
