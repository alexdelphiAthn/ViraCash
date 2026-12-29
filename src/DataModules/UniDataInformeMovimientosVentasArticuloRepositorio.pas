unit UniDataInformeMovimientosVentasArticuloRepositorio;

interface

uses
  Uni, inLibInformeMovimientosVentasArticuloPersistenciaIntf;

function CrearRepositorioInformeMovimientosVentasArticuloUniDAC(
  AConexion: TUniConnection):
  IRepositorioInformeMovimientosVentasArticulo;

implementation

uses
  System.SysUtils, System.StrUtils, System.Classes, Data.DB, Datasnap.DBClient,
  System.Generics.Collections, inLibTipoCantidad;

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

// El procedimiento agrupa por artículo. Consultar sus unidades en bloque
// y marcar el nivel más profundo que mezcla magnitudes en cada fila.
// -1 = ninguno, 0 = total, 1..3 = grupos. Si un nivel no está activo,
// hereda el del anterior, como los denominadores de UDS_VENTA_G1..G3.
function NivelesMixtos(AConexion: TUniConnection;
  ADatos: TDataSet): TArray<Integer>;
var
  Consulta: TUniQuery;
  Unidades: TDictionary<string, string>;
  PorGrupo: TDictionary<string, string>;
  Campos: array[1..3] of TField;
  Claves: array[0..3] of string;
  Articulo: TField;
  Valor, Unidad: string;
  I, Nivel: Integer;

  procedure LeerClaves;
  var
    N: Integer;
  begin
    for N := 1 to 3 do
      Claves[N] := Claves[N - 1] + #0 + Campos[N].AsString;
  end;

begin
  Result := nil;
  Consulta := TUniQuery.Create(nil);
  Unidades := TDictionary<string, string>.Create;
  PorGrupo := TDictionary<string, string>.Create;
  try
    Consulta.Connection := AConexion;
    Consulta.SQL.Text :=
      'SELECT CODIGO_ART_ART, TIPO_CANTIDAD_ART FROM fza_articulos ' +
      'WHERE TIPO_CANTIDAD_ART NOT IN ('''', ''Uds'', ''Uds.'')';
    Consulta.Open;
    while not Consulta.Eof do
    begin
      Unidad := NormalizarTipoCantidad(Consulta.Fields[1].AsString);
      if not EsTipoCantidadPredeterminado(Unidad) then
        Unidades.AddOrSetValue(Consulta.Fields[0].AsString, Unidad);
      Consulta.Next;
    end;
    if (Unidades.Count > 0) and not ADatos.IsEmpty then
    begin
      Articulo := ADatos.FieldByName('CODIGO_ART_ART');
      for Nivel := 1 to 3 do
        Campos[Nivel] := ADatos.FieldByName(Format('GRUPO%d_COD', [Nivel]));
      ADatos.First;
      while not ADatos.Eof do
      begin
        LeerClaves;
        if not Unidades.TryGetValue(Articulo.AsString, Unidad) then
          Unidad := 'Uds';
        for Nivel := 0 to 3 do
          if not PorGrupo.TryGetValue(Claves[Nivel], Valor) then
            PorGrupo.Add(Claves[Nivel], Unidad)
          else if (Valor <> '') and not SameText(Valor, Unidad) then
            PorGrupo[Claves[Nivel]] := '';
        ADatos.Next;
      end;
      ADatos.First;
      if PorGrupo[''] = '' then
      begin
        SetLength(Result, ADatos.RecordCount);
        I := 0;
        while not ADatos.Eof do
        begin
          LeerClaves;
          Nivel := 3;
          while (Nivel > 0) and (PorGrupo[Claves[Nivel]] <> '') do
            Dec(Nivel);
          Result[I] := Nivel;
          Inc(I);
          ADatos.Next;
        end;
        ADatos.First;
      end;
    end;
  finally
    PorGrupo.Free;
    Unidades.Free;
    Consulta.Free;
  end;
end;

// El informe permite plantillas personalizadas. Los campos protegidos se
// conservan sin datos para que tampoco se puedan leer desde otra plantilla.
function CopiarMovimientos(AOrigen: TDataSet; AVerCostes: Boolean;
  const ANiveles: TArray<Integer>): IResultadoInformeMovimientosVentasArticulo;
var
  Datos: TClientDataSet;
  I, Fila: Integer;
  Campo: TField;
begin
  Datos := TClientDataSet.Create(nil);
  try
    Datos.FieldDefs.Assign(AOrigen.FieldDefs);
    for I := 0 to Datos.FieldDefs.Count - 1 do
      Datos.FieldDefs[I].Attributes := Datos.FieldDefs[I].Attributes -
        [Data.DB.faRequired, Data.DB.faReadonly];
    if Length(ANiveles) > 0 then
      Datos.FieldDefs.Add('NIVEL_MIXTO', ftInteger);
    Datos.CreateDataSet;
    Datos.LogChanges := False;
    for I := 0 to Datos.FieldCount - 1 do
    begin
      Campo := Datos.Fields[I];
      Campo.Required := False;
      Campo.ReadOnly := False;
      Campo.Visible := AVerCostes or not MatchText(Campo.FieldName,
        ['COSTE_ART', 'IMP_ENT_TOT', 'IMP_COSTE', 'BENEFICIO', 'VENTA_ENT',
         'PCT_BNFCO', 'VENT_ENT', 'MARGEN1', 'MARGEN2']);
    end;
    Fila := 0;
    AOrigen.First;
    while not AOrigen.Eof do
    begin
      Datos.Append;
      for I := 0 to AOrigen.FieldCount - 1 do
        if Datos.Fields[I].Visible then
          Datos.Fields[I].Value := AOrigen.Fields[I].Value;
      if Length(ANiveles) > 0 then
        Datos.FieldByName('NIVEL_MIXTO').AsInteger := ANiveles[Fila];
      Inc(Fila);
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
  Mixtos: TArray<Integer>;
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
    Mixtos := NivelesMixtos(FConexion, oConsulta);
    if ACriterios.VerCostes and (Length(Mixtos) = 0) then
    begin
      Result :=
        TResultadoInformeMovimientosVentasArticuloUniDAC.Create(oConsulta);
      oConsulta := nil;
    end
    else
      Result := CopiarMovimientos(oConsulta, ACriterios.VerCostes, Mixtos);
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
