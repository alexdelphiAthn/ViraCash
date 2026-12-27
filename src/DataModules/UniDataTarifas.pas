{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataTarifas                                                }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de tarifas.                                                   }
{    Mantenimiento de fza_tarifas y consulta de fza_articulos_tarifas          }
{    asociados.                                                                }
{******************************************************************************}
unit UniDataTarifas;

interface

uses
  inLibMsgArticulos, inLibMsgComun, inLibErroresBBDD,
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, System.Variants, UniDataGen, Data.DB,
  MemDS, DBAccess, Uni, inLibUser;

type
  TdmTarifas = class(TdmBase)
    unstrdprcContador: TUniStoredProc;
    unqryArticulosTarifas: TUniQuery;
    dsArticulosTarifas: TDataSource;
    procedure unqryTablaGAfterInsert(DataSet: TDataSet);
    procedure unqryTablaGAfterDelete(DataSet: TDataSet);
    procedure unqryTablaGAfterPost(DataSet: TDataSet);
    procedure unqryTablaGBeforeDelete(DataSet: TDataSet);
    procedure unqryArticulosTarifasAfterDelete(DataSet: TDataSet);
    procedure unqryArticulosTarifasAfterPost(DataSet: TDataSet);
    procedure unqryArticulosTarifasBeforeDelete(DataSet: TDataSet);
    procedure unqryArticulosTarifasBeforePost(DataSet: TDataSet);
    procedure DataModuleCreate(Sender: TObject);
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
  private
    FArticuloTarifaAnteriorPrestaShop: string;
    FArticuloTarifaBorradoPrestaShop: string;
    FEncolarArticuloTarifaPrestaShop: Boolean;
    FEncolarPrecioPrestaShop: Boolean;
    procedure BorrarPreciosYPeriodosTarifa(const ACodigoTarifa: string);
    function CampoPrecioPrestaShopCambiado(
      DataSet: TDataSet): Boolean;
    function EsTarifaPrestaShop(
      AConexion: TUniConnection;
      const ACodigoActual, ACodigoAnterior: string): Boolean;
  public
    procedure GetCodigoAutoFamilia;
    procedure ActualizarDescuentoArticulo(APorcentaje: Double);
    //procedure GetCodigoAutoRetencion;
  end;

procedure ValidarPrecioTarifa(DataSet: TDataSet);

implementation

uses
  UniDataPrestaShopEncolado, UniDataTarifasPeriodicidadRepositorio,
  inLibRedondeo;

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

procedure ValidarPrecioTarifa(DataSet: TDataSet);
var
  Desde, Hasta: TField;
begin
  if (DataSet.FieldByName('PRECIO_SALIDA_ARTTAR').AsCurrency < 0) or
     (DataSet.FieldByName('PRECIO_FINAL_ARTTAR').AsCurrency < 0) then
    raise EValidacionBBDD.Create(SPrecioVentaNegativo);
  Desde := DataSet.FieldByName('FECHA_DESDE_ARTTAR');
  Hasta := DataSet.FieldByName('FECHA_HASTA_ARTTAR');
  if not Desde.IsNull and not Hasta.IsNull and
     (Hasta.AsDateTime < Desde.AsDateTime) then
    raise EValidacionBBDD.Create(SFechasPrecioInvertidas);
end;

procedure TdmTarifas.ActualizarDescuentoArticulo(APorcentaje: Double);
var
  Consulta: TUniQuery;
begin
  if (APorcentaje < 0) or (APorcentaje > 100) then
    raise EArgumentOutOfRangeException.Create('APorcentaje');
  if not unqryArticulosTarifas.IsEmpty then
  begin
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := unqryTablaG.Connection;
      Consulta.SQL.Text :=
        'UPDATE fza_articulos_tarifas SET ' +
        'PRECIO_FINAL_ARTTAR = ROUND(' +
        '  PRECIO_SALIDA_ARTTAR * (1 - :PORCENTAJE / 100), 2), ' +
        'PRECIO_DTO_ARTTAR = ' +
        '  PRECIO_SALIDA_ARTTAR - PRECIO_FINAL_ARTTAR, ' +
        'PORCENTAJE_DTO_ARTTAR = :PORCENTAJE, ' +
        'INSTANTE_MODIF = NOW(), USUARIO_MODIF = :USUARIO ' +
        'WHERE CODIGO_UNICO_ARTTAR = :ID ' +
        'AND CODIGO_TAR_ARTTAR = :TARIFA AND ESACTIVO_ARTTAR = ''S''';
      Consulta.ParamByName('PORCENTAJE').AsFloat := APorcentaje;
      Consulta.ParamByName('USUARIO').AsString := IdentidadSesion.Usuario;
      Consulta.ParamByName('ID').AsInteger :=
        unqryArticulosTarifas.FieldByName('CODIGO_UNICO_ARTTAR').AsInteger;
      Consulta.ParamByName('TARIFA').AsString :=
        unqryTablaG.FieldByName('CODIGO_TAR_ARTTAR').AsString;
      Consulta.Execute;
      if (Consulta.RowsAffected > 0) and
         EsTarifaPrestaShop(Consulta.Connection,
           unqryTablaG.FieldByName('CODIGO_TAR_ARTTAR').AsString, '') then
        EncolarPrecioPrestaShop(Consulta.Connection,
          unqryArticulosTarifas.FieldByName('CODIGO_ART_ARTTAR').AsString,
          IdentidadSesion.Usuario);
      // FZ-ISSUE-2693: SQLRefresh identifica la fila por su código
      // único. Reabrir toda la tarifa seleccionaba el primer artículo.
      unqryArticulosTarifas.RefreshRecord;
    finally
      Consulta.Free;
    end;
  end;
end;

procedure TdmTarifas.unqryTablaGAfterInsert(DataSet: TDataSet);
begin
  inherited;
  DataSet.FieldByName('ESACTIVO_ARTTAR').AsString := 'S';
  if DataSet = unqryTablaG then
  begin
    DataSet.FieldByName('ESIMP_INCL_TAR').AsString := 'N';
    DataSet.FieldByName('CODIGO_TAR_ARTTAR').Clear;
  end;
end;

procedure TdmTarifas.unqryArticulosTarifasAfterDelete(
  DataSet: TDataSet);
begin
  try
    if FArticuloTarifaBorradoPrestaShop <> '' then
      EncolarPrecioPrestaShop(
        TUniQuery(DataSet).Connection,
        FArticuloTarifaBorradoPrestaShop,
        IdentidadSesion.Usuario);
  finally
    FArticuloTarifaBorradoPrestaShop := '';
  end;
end;

procedure TdmTarifas.unqryArticulosTarifasAfterPost(
  DataSet: TDataSet);
var
  sArticuloActual: string;
begin
  try
    if FEncolarArticuloTarifaPrestaShop then
    begin
      sArticuloActual := Trim(
        DataSet.FieldByName('CODIGO_ART_ARTTAR').AsString);
      EncolarPrecioPrestaShop(
        TUniQuery(DataSet).Connection,
        sArticuloActual,
        IdentidadSesion.Usuario);
      if (FArticuloTarifaAnteriorPrestaShop <> '') and
         (not SameText(
           FArticuloTarifaAnteriorPrestaShop,
           sArticuloActual)) then
        EncolarPrecioPrestaShop(
          TUniQuery(DataSet).Connection,
          FArticuloTarifaAnteriorPrestaShop,
          IdentidadSesion.Usuario);
    end;
  finally
    FArticuloTarifaAnteriorPrestaShop := '';
    FEncolarArticuloTarifaPrestaShop := False;
  end;
end;

procedure TdmTarifas.unqryArticulosTarifasBeforeDelete(
  DataSet: TDataSet);
begin
  FArticuloTarifaBorradoPrestaShop := '';
  if EsTarifaPrestaShop(
    TUniQuery(DataSet).Connection,
    DataSet.FieldByName('CODIGO_TAR_ARTTAR').AsString,
    '') then
    FArticuloTarifaBorradoPrestaShop := Trim(
      DataSet.FieldByName('CODIGO_ART_ARTTAR').AsString);
end;

procedure TdmTarifas.unqryArticulosTarifasBeforePost(
  DataSet: TDataSet);
var
  sTarifaAnterior: string;
  Precio, PrecioFinal: Currency;
begin
  inherited unqryTablaGBeforePost(DataSet);
  Precio := DataSet.FieldByName('PRECIO_SALIDA_ARTTAR').AsCurrency;
  PrecioFinal := RedondearACentimos(Precio * (1 -
    DataSet.FieldByName('PORCENTAJE_DTO_ARTTAR').AsFloat / 100));
  DataSet.FieldByName('PRECIO_FINAL_ARTTAR').AsCurrency := PrecioFinal;
  ValidarPrecioTarifa(DataSet);
  DataSet.FieldByName('PRECIO_DTO_ARTTAR').AsCurrency := Precio - PrecioFinal;
  GetCodigoAutoFamilia;
  FArticuloTarifaAnteriorPrestaShop := '';
  FEncolarArticuloTarifaPrestaShop := False;
  sTarifaAnterior := '';
  if DataSet.State = dsEdit then
  begin
    FArticuloTarifaAnteriorPrestaShop := Trim(VarToStr(
      DataSet.FieldByName('CODIGO_ART_ARTTAR').OldValue));
    sTarifaAnterior := VarToStr(
      DataSet.FieldByName('CODIGO_TAR_ARTTAR').OldValue);
  end;
  FEncolarArticuloTarifaPrestaShop := EsTarifaPrestaShop(
    TUniQuery(DataSet).Connection,
    DataSet.FieldByName('CODIGO_TAR_ARTTAR').AsString,
    sTarifaAnterior);
end;

procedure TdmTarifas.unqryTablaGAfterDelete(DataSet: TDataSet);
begin
  try
    try
      if FEncolarPrecioPrestaShop then
        EncolarTodosWebPrestaShop(
          TUniQuery(DataSet).Connection,
          True,
          False,
          IdentidadSesion.Usuario);
    except
      RevertirBorradoTransaccional;
      raise;
    end;
    ConfirmarBorradoTransaccional(DataSet);
  finally
    FEncolarPrecioPrestaShop := False;
  end;
end;

// Sin su tarifa, los precios quedarían sin pantalla desde la que quitarlos;
// los periodos y la aplicación del descuento los heredaría otra tarifa
// creada con el mismo código.
procedure TdmTarifas.BorrarPreciosYPeriodosTarifa(
  const ACodigoTarifa: string);
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := unqryTablaG.Connection;
    Consulta.SQL.Text :=
      'DELETE FROM fza_articulos_tarifas WHERE CODIGO_TAR_ARTTAR = :TARIFA';
    Consulta.ParamByName('TARIFA').AsString := ACodigoTarifa;
    Consulta.ExecSQL;
    // Las bases sin la actualización 727 no tienen la tabla de periodos.
    if CrearRepositorioPeriodicidadTarifa(Consulta.Connection).Disponible then
    begin
      Consulta.SQL.Text :=
        'DELETE FROM fza_tarifas_periodos WHERE CODIGO_TAR_TPER = :TARIFA';
      Consulta.ParamByName('TARIFA').AsString := ACodigoTarifa;
      Consulta.ExecSQL;
    end;
    Consulta.SQL.Text :=
      'DELETE FROM fza_tarifas_descuento_valores ' +
      'WHERE CODIGO_TAR_TARDVA = :TARIFA';
    Consulta.ParamByName('TARIFA').AsString := ACodigoTarifa;
    Consulta.ExecSQL;
    Consulta.SQL.Text :=
      'DELETE FROM fza_tarifas_descuento_condiciones ' +
      'WHERE CODIGO_TAR_TARDCO = :TARIFA';
    Consulta.ParamByName('TARIFA').AsString := ACodigoTarifa;
    Consulta.ExecSQL;
  finally
    FreeAndNil(Consulta);
  end;
end;

procedure TdmTarifas.unqryTablaGAfterPost(DataSet: TDataSet);
begin
  try
    if FEncolarPrecioPrestaShop then
      EncolarTodosWebPrestaShop(
        TUniQuery(DataSet).Connection,
        True,
        False,
        IdentidadSesion.Usuario);
  finally
    FEncolarPrecioPrestaShop := False;
  end;
end;

procedure TdmTarifas.unqryTablaGBeforeDelete(DataSet: TDataSet);
begin
  if ExisteFila('SELECT 1 FROM fza_presupuestos ' +
    'WHERE TARIFA_ARTICULO_CLIENTE_PRE = :T',
    [DataSet.FieldByName('CODIGO_TAR_ARTTAR').AsString]) or
    ExisteFila('SELECT 1 FROM fza_presupuestos_lineas ' +
    'WHERE CODIGO_TAR_PRELIN = :T',
    [DataSet.FieldByName('CODIGO_TAR_ARTTAR').AsString]) then
    raise EValidacionBBDD.Create(STarifaPresupuestos);
  inherited;
  FEncolarPrecioPrestaShop := EsTarifaPrestaShop(
    TUniQuery(DataSet).Connection,
    DataSet.FieldByName('CODIGO_TAR_ARTTAR').AsString,
    '');
  IniciarBorradoTransaccional;
  try
    BorrarPreciosYPeriodosTarifa(
      DataSet.FieldByName('CODIGO_TAR_ARTTAR').AsString);
  except
    RevertirBorradoTransaccional;
    raise;
  end;
end;

function TdmTarifas.CampoPrecioPrestaShopCambiado(
  DataSet: TDataSet): Boolean;

  function Cambio(const ACampo: string): Boolean;
  begin
    Result := not SameText(
      VarToStr(DataSet.FieldByName(ACampo).OldValue),
      VarToStr(DataSet.FieldByName(ACampo).Value));
  end;

begin
  Result := DataSet.State = dsInsert;
  if DataSet.State = dsEdit then
    Result :=
      Cambio('CODIGO_TAR_ARTTAR') or
      Cambio('ESACTIVO_ARTTAR') or
      Cambio('ESIMP_INCL_TAR') or
      Cambio('FECHA_DESDE_DTO_TAR') or
      Cambio('FECHA_HASTA_DTO_TAR');
end;

function TdmTarifas.EsTarifaPrestaShop(
  AConexion: TUniConnection;
  const ACodigoActual, ACodigoAnterior: string): Boolean;
var
  sTarifa: string;
begin
  sTarifa := LeerCodigoTarifaPrestaShop(
    AConexion,
    IdentidadSesion.Usuario);
  Result := SameText(Trim(ACodigoActual), sTarifa) or
    SameText(Trim(ACodigoAnterior), sTarifa);
end;

// FZ-ISSUE-2739. La vista de precios de Artículos descarta las tarifas
// inactivas. Esta ficha debe conservar todas sus líneas, también cuando
// se refresca un precio después de editarlo.
const
  SQL_PRECIOS_FICHA =
    'SELECT P.*, T.NOMBRE_TAR_TAR, T.ESIMP_INCL_TAR, ' +
    'CASE WHEN P.CODIGO_UNIDAD_ARTTAR <> '''' THEN P.CODIGO_UNICO_ARTTAR ' +
    'END AS CODIGO_UNICO_TARIFA_SKU, ' +
    'CASE WHEN P.CODIGO_UNIDAD_ARTTAR = '''' THEN P.CODIGO_UNICO_ARTTAR ' +
    'END AS CODIGO_UNICO_TARIFA_PADRE, ' +
    'IF(P.CODIGO_UNIDAD_ARTTAR = '''', ''PADRE'', ''ESPECIFICO_SKU'') ' +
    'AS ORIGEN_PRECIO, COALESCE(P.PORCENTAJE_MARGEN_ARTTAR, ' +
    'T.PORCENTAJE_MARGEN_TAR) AS PORCENTAJE_MARGEN_EFECTIVO, ' +
    'COALESCE(P.VALOR_MULTIPLO_AJUSTE_ARTTAR, T.VALOR_MULTIPLO_AJUSTE_TAR) ' +
    'AS VALOR_MULTIPLO_AJUSTE_EFECTIVO, COALESCE(P.VALOR_MENOS_AJUSTE_ARTTAR,' +
    ' T.VALOR_MENOS_AJUSTE_TAR) AS VALOR_MENOS_AJUSTE_EFECTIVO, ' +
    'A.DESCRIPCION_ART, A.TIPO_CANTIDAD_ART, A.ESVARIACION_ART, ' +
    'A.TIPO_IVA_ART, I.CODIGO_ABREVIATURA_IVA_IVATIP AS TIPO_IVA_ARTICULO, ' +
    'IF(EXISTS (SELECT 1 FROM fza_articulos_skus S ' +
    'WHERE S.CODIGO_ART_SKU = P.CODIGO_ART_ARTTAR ' +
    'AND S.ESACTIVO_SKU = ''S''),' +
    ' ''S'', ''N'') AS TIENE_SKU, SKU.ESACTIVO_SKU, ' +
    '(SELECT GROUP_CONCAT(V.AV ORDER BY V.ORDEN_AV SEPARATOR '' / '') ' +
    'FROM fza_atributos_sku SA JOIN fza_atributos_valores V ' +
    'ON V.ID_AV = SA.ID_AV_SA WHERE SA.CODIGO_UNIDAD_SKU_SA = ' +
    'P.CODIGO_UNIDAD_ARTTAR) AS DESCRIPCION_SKU, ' +
    'P.CODIGO_PRV_ARTTAR AS CODIGO_PRV_PRV, PR.RAZON_SOCIAL_PRV, ' +
    'P.PRECIO_COSTE_ARTTAR AS PRECIO_ULT_COMPRA, ' +
    'P.FECHA_ULT_COMPRA_ARTTAR AS FECHA_VALIDEZ, ' +
    'A.CODIGO_FAM_ART, F.DESCRIPCION_FAM, ' +
    '(SELECT COUNT(DISTINCT VA.ID_ATB_VA) FROM fza_articulos_skus SK ' +
    'JOIN fza_variaciones_atributos VA ON VA.ID_VAR_VA = SK.CODIGO_VAR_SKU ' +
    'WHERE SK.CODIGO_ART_SKU = P.CODIGO_ART_ARTTAR) AS NUM_ATRIBUTOS_REQ ' +
    'FROM fza_articulos_tarifas P ' +
    'JOIN fza_tarifas T USING (CODIGO_TAR_ARTTAR) ' +
    'JOIN fza_articulos A ON A.CODIGO_ART_ART = P.CODIGO_ART_ARTTAR ' +
    'LEFT JOIN fza_articulos_skus SKU ' +
    'ON SKU.CODIGO_UNIDAD_SKU = P.CODIGO_UNIDAD_ARTTAR ' +
    'AND P.CODIGO_UNIDAD_ARTTAR <> '''' ' +
    'LEFT JOIN fza_proveedores PR ON PR.CODIGO_PRV_PRV = P.CODIGO_PRV_ARTTAR ' +
    'LEFT JOIN fza_articulos_familias F ' +
    'ON F.CODIGO_FAM_FAM = A.CODIGO_FAM_ART ' +
    'LEFT JOIN fza_ivas_tipos I ON I.CODIGO_ABREVIATURA_IVA_IVATIP = ' +
    'A.TIPO_IVA_ART ';

procedure TdmTarifas.DataModuleCreate(Sender: TObject);
begin
  inherited;
  unqryTablaG.OnDeleteError := ErrorBorradoTransaccional;
  unstrdprcContador.Connection := ConexionPrincipal;
  unqryArticulosTarifas.Connection := ConexionPrincipal;
  unqryArticulosTarifas.SQL.Text := SQL_PRECIOS_FICHA +
    'ORDER BY T.ORDEN_TAR, A.ORDEN_ART, P.CODIGO_UNIDAD_ARTTAR';
  unqryArticulosTarifas.SQLRefresh.Text := SQL_PRECIOS_FICHA +
    'WHERE P.CODIGO_UNICO_ARTTAR = :CODIGO_UNICO_ARTTAR';
  unqryArticulosTarifas.Open;
end;

procedure TdmTarifas.GetCodigoAutoFamilia;
begin
  if unqryTablaG.FindField('CODIGO_TAR_ARTTAR').AsString = '0' then
  begin
    unstrdprcContador.Params.Clear;
    unstrdprcContador.Params.CreateParam(ftString, 'ptipodoc', ptInput);
    unstrdprcContador.Params.CreateParam(ftInteger, 'pcont', ptOutput);
    unstrdprcContador.Params.CreateParam(
      ftInteger, 'pUSUARIO_MODIF', ptInput);
    unstrdprcContador.ParamByName('pUSUARIO_MODIF').AsString :=
      IdentidadSesion.Usuario;
    unstrdprcContador.ParamByName('ptipodoc').AsString := 'TF';
    unstrdprcContador.ExecProc;
    unqryTablaG.FindField('CODIGO_TAR_ARTTAR').AsString :=
      unstrdprcContador.ParamByName('pcont').AsString;
  end;
end;

procedure TdmTarifas.unqryTablaGBeforePost(DataSet: TDataSet);
var
  sCodigoAnterior: string;
begin
  if Trim(DataSet.FieldByName('NOMBRE_TAR_TAR').AsString) = '' then
    raise ECampoObligatorioBBDD.Create('NOMBRE_TAR_TAR',
      SNombreTarifaRequerido);
  if (DataSet.State = dsInsert) and
     (Trim(DataSet.FieldByName('CODIGO_TAR_ARTTAR').AsString) = '') then
    DataSet.FieldByName('CODIGO_TAR_ARTTAR').AsString := '0';
  inherited;
  FEncolarPrecioPrestaShop := False;
  GetCodigoAutoFamilia;
  sCodigoAnterior := '';
  if DataSet.State = dsEdit then
    sCodigoAnterior := VarToStr(
      DataSet.FieldByName('CODIGO_TAR_ARTTAR').OldValue);
  FEncolarPrecioPrestaShop :=
    CampoPrecioPrestaShopCambiado(DataSet) and
    EsTarifaPrestaShop(
      TUniQuery(DataSet).Connection,
      DataSet.FieldByName('CODIGO_TAR_ARTTAR').AsString,
      sCodigoAnterior);
end;

initialization
  RegistrarDataModule(TdmTarifas);
  ForceReferenceToClass(TdmTarifas);
end.
