{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataStockConsultaInfo                                      }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       31/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Lecturas UniDAC para el resumen de la cabecera de la consulta de stock.   }
{******************************************************************************}
unit UniDataStockConsultaInfo;

interface

uses
  Uni,
  inLibStockConsultaInfo;

function CargarInfoCabeceraStock(
  AConexion: TUniConnection;
  const ACodigoArticulo: string;
  const ATarifa: string = 'PVP';
  const ACodigoSku: string = ''): TInfoCabeceraStock;
// Talla del SKU y existencias de su lote en los almacenes indicados.
function CargarPartidaLeidaStock(
  AConexion: TUniConnection;
  const ACodigoSku, ALote: string;
  const AAlmacenes: TArray<string>): TPartidaLeidaStock;

implementation

uses
  System.SysUtils, System.Generics.Collections, Data.DB,
  UniDataPrecioUnidad, UniDataSeleccionFamiliaRepositorio;

procedure CargarDatosArticulo(AConsulta: TUniQuery;
  const ACodigoArticulo, ACodigoSku: string; var AInfo: TInfoCabeceraStock);
var
  CodigoFamilia: string;
begin
  CodigoFamilia := '';
  AConsulta.SQL.Text :=
    'SELECT A.CODIGO_FAM_ART, ' +
    '       (SELECT COALESCE(PV.PV, T.VALOR_LIBRE_ARTPROP) ' +
    '          FROM fza_articulos_propiedades T ' +
    '          LEFT JOIN fza_propiedades_valores PV ' +
    '            ON PV.ID_PV_ARTPROP = T.ID_PV_ARTPROP ' +
    '         WHERE T.CODIGO_ART_ART = A.CODIGO_ART_ART ' +
    '           AND T.CODIGO_PROP_ARTPROP = ''TEMPORADA'' ' +
    '           AND T.CODIGO_UNIDAD_ARTPROP IN (:sku, ' +
    '               SUBSTRING_INDEX(:sku, ''/'', 2), '''') ' +
    '           AND COALESCE(PV.PV, T.VALOR_LIBRE_ARTPROP, '''') <> '''' ' +
    '         ORDER BY FIELD(T.CODIGO_UNIDAD_ARTPROP, :sku, ' +
    '                  SUBSTRING_INDEX(:sku, ''/'', 2), '''') ' +
    '         LIMIT 1) AS TEMPORADA ' +
    '  FROM fza_articulos A ' +
    ' WHERE A.CODIGO_ART_ART = :art';
  AConsulta.ParamByName('art').AsString := ACodigoArticulo;
  AConsulta.ParamByName('sku').AsString := ACodigoSku;
  AConsulta.Open;
  try
    if not AConsulta.IsEmpty then
    begin
      CodigoFamilia := AConsulta.FieldByName('CODIGO_FAM_ART').AsString;
      AInfo.Temporada := AConsulta.FieldByName('TEMPORADA').AsString;
    end;
  finally
    AConsulta.Close;
  end;
  AInfo.RutaFamilia := LeerRutaFamiliaUniDAC(AConsulta.Connection,
    CodigoFamilia);
end;

procedure CargarPropiedades(
  AConsulta: TUniQuery;
  const ACodigoArticulo: string;
  var AInfo: TInfoCabeceraStock);
var
  i: Integer;
begin
  AConsulta.SQL.Text :=
    'SELECT P.CODIGO_PROP_ARTPROP, P.NOMBRE_PROP_PROP, P.TIPO_VALOR_PROP, ' +
    '       AP.VALOR_LIBRE_ARTPROP, PV.PV ' +
    '  FROM fza_articulos_propiedades AP ' +
    '  JOIN fza_propiedades P ' +
    '    ON P.CODIGO_PROP_ARTPROP = AP.CODIGO_PROP_ARTPROP ' +
    '  LEFT JOIN fza_propiedades_valores PV ' +
    '    ON PV.ID_PV_ARTPROP = AP.ID_PV_ARTPROP ' +
    ' WHERE AP.CODIGO_ART_ART = :art ' +
    '   AND AP.CODIGO_UNIDAD_ARTPROP = '''' ' +
    '   AND IFNULL(P.ESACTIVO_PROP, ''S'') = ''S'' ' +
    ' ORDER BY P.NOMBRE_PROP_PROP';
  AConsulta.ParamByName('art').AsString := ACodigoArticulo;
  AConsulta.Open;
  SetLength(AInfo.Propiedades, 0);
  i := 0;
  while not AConsulta.Eof do
  begin
    SetLength(AInfo.Propiedades, i + 1);
    AInfo.Propiedades[i].Codigo :=
      AConsulta.FieldByName('CODIGO_PROP_ARTPROP').AsString;
    AInfo.Propiedades[i].Nombre :=
      AConsulta.FieldByName('NOMBRE_PROP_PROP').AsString;
    AInfo.Propiedades[i].TipoValor :=
      AConsulta.FieldByName('TIPO_VALOR_PROP').AsString;
    AInfo.Propiedades[i].ValorLibre :=
      AConsulta.FieldByName('VALOR_LIBRE_ARTPROP').AsString;
    AInfo.Propiedades[i].ValorLista :=
      AConsulta.FieldByName('PV').AsString;
    Inc(i);
    AConsulta.Next;
  end;
  AConsulta.Close;
end;

procedure CargarTarifas(
  AConsulta: TUniQuery;
  const ACodigoArticulo: string;
  var AInfo: TInfoCabeceraStock);
var
  i: Integer;
begin
  AConsulta.SQL.Text :=
    'SELECT AT.CODIGO_TAR_ARTTAR, T.NOMBRE_TAR_TAR, ' +
    '       AT.CODIGO_UNIDAD_ARTTAR, AT.PRECIO_FINAL_ARTTAR, ' +
    '       AT.PRECIO_SALIDA_ARTTAR, ' +
    '       COALESCE(AT.PORCENTAJE_DTO_ARTTAR, 0) <> 0 OR ' +
    '       COALESCE(AT.PRECIO_DTO_ARTTAR, 0) <> 0 AS CON_DESCUENTO ' +
    '  FROM fza_articulos_tarifas AT ' +
    '  JOIN fza_tarifas T ' +
    '    ON T.CODIGO_TAR_ARTTAR = AT.CODIGO_TAR_ARTTAR ' +
    ' WHERE AT.CODIGO_ART_ARTTAR = :art ' +
    '   AND AT.ESACTIVO_ARTTAR = ''S'' ' +
    '   AND (AT.FECHA_DESDE_ARTTAR IS NULL ' +
    '        OR AT.FECHA_DESDE_ARTTAR <= CURRENT_DATE) ' +
    '   AND (AT.FECHA_HASTA_ARTTAR IS NULL ' +
    '        OR AT.FECHA_HASTA_ARTTAR >= CURRENT_DATE) ' +
    '   AND AT.CODIGO_UNICO_ARTTAR = ( ' +
    '         SELECT AT2.CODIGO_UNICO_ARTTAR ' +
    '           FROM fza_articulos_tarifas AT2 ' +
    '          WHERE AT2.CODIGO_ART_ARTTAR = AT.CODIGO_ART_ARTTAR ' +
    '            AND COALESCE(AT2.CODIGO_UNIDAD_ARTTAR, '''') = ' +
    '                COALESCE(AT.CODIGO_UNIDAD_ARTTAR, '''') ' +
    '            AND AT2.CODIGO_TAR_ARTTAR = AT.CODIGO_TAR_ARTTAR ' +
    '            AND AT2.ESACTIVO_ARTTAR = ''S'' ' +
    '            AND (AT2.FECHA_DESDE_ARTTAR IS NULL ' +
    '                 OR AT2.FECHA_DESDE_ARTTAR <= CURRENT_DATE) ' +
    '            AND (AT2.FECHA_HASTA_ARTTAR IS NULL ' +
    '                 OR AT2.FECHA_HASTA_ARTTAR >= CURRENT_DATE) ' +
    '          ORDER BY (AT2.FECHA_HASTA_ARTTAR IS NULL), ' +
    '                   AT2.FECHA_DESDE_ARTTAR DESC, ' +
    '                   AT2.CODIGO_UNICO_ARTTAR DESC ' +
    '          LIMIT 1) ' +
    ' ORDER BY COALESCE(T.ORDEN_TAR, 999999), T.NOMBRE_TAR_TAR, ' +
    '          AT.CODIGO_TAR_ARTTAR, AT.CODIGO_UNIDAD_ARTTAR';
  AConsulta.ParamByName('art').AsString := ACodigoArticulo;
  AConsulta.Open;
  SetLength(AInfo.Tarifas, 0);
  i := 0;
  while not AConsulta.Eof do
  begin
    SetLength(AInfo.Tarifas, i + 1);
    AInfo.Tarifas[i].Codigo :=
      AConsulta.FieldByName('CODIGO_TAR_ARTTAR').AsString;
    AInfo.Tarifas[i].Nombre :=
      AConsulta.FieldByName('NOMBRE_TAR_TAR').AsString;
    AInfo.Tarifas[i].CodigoUnidad :=
      AConsulta.FieldByName('CODIGO_UNIDAD_ARTTAR').AsString;
    AInfo.Tarifas[i].PrecioFinal :=
      AConsulta.FieldByName('PRECIO_FINAL_ARTTAR').AsFloat;
    AInfo.Tarifas[i].PrecioSalida :=
      AConsulta.FieldByName('PRECIO_SALIDA_ARTTAR').AsFloat;
    AInfo.Tarifas[i].TieneDescuento :=
      AConsulta.FieldByName('CON_DESCUENTO').AsInteger <> 0;
    Inc(i);
    AConsulta.Next;
  end;
  AConsulta.Close;
end;

procedure CargarProveedores(
  AConsulta: TUniQuery;
  const ACodigoArticulo: string;
  var AInfo: TInfoCabeceraStock);
var
  i: Integer;
begin
  AConsulta.SQL.Text :=
    'SELECT AP.CODIGO_PRV_AP, P.RAZON_SOCIAL_PRV, ' +
    '       AP.REF_PROVEEDOR_AP, AP.PRECIO_ULT_COMPRA_AP, ' +
    '       AP.ESPROVEEDORPRINCIPAL_AP ' +
    '  FROM fza_articulos_proveedores AP ' +
    '  LEFT JOIN fza_proveedores P ' +
    '    ON P.CODIGO_PRV_PRV = AP.CODIGO_PRV_AP ' +
    ' WHERE AP.CODIGO_ART_AP = :art ' +
    ' ORDER BY AP.ESPROVEEDORPRINCIPAL_AP DESC, ' +
    '          P.RAZON_SOCIAL_PRV';
  AConsulta.ParamByName('art').AsString := ACodigoArticulo;
  AConsulta.Open;
  SetLength(AInfo.Proveedores, 0);
  i := 0;
  while not AConsulta.Eof do
  begin
    SetLength(AInfo.Proveedores, i + 1);
    AInfo.Proveedores[i].Codigo :=
      AConsulta.FieldByName('CODIGO_PRV_AP').AsString;
    AInfo.Proveedores[i].RazonSocial :=
      AConsulta.FieldByName('RAZON_SOCIAL_PRV').AsString;
    AInfo.Proveedores[i].Referencia :=
      AConsulta.FieldByName('REF_PROVEEDOR_AP').AsString;
    AInfo.Proveedores[i].PrecioUltimaCompra :=
      AConsulta.FieldByName('PRECIO_ULT_COMPRA_AP').AsFloat;
    AInfo.Proveedores[i].EsPrincipal :=
      AConsulta.FieldByName(
        'ESPROVEEDORPRINCIPAL_AP').AsString = 'S';
    Inc(i);
    AConsulta.Next;
  end;
  AConsulta.Close;
end;

procedure CargarPreciosMedios(AConsulta: TUniQuery;
  const AArticulo, ASku: string; var AInfo: TInfoCabeceraStock);
var
  I: Integer;
begin
  AConsulta.Close;
  AConsulta.SQL.Text :=
    'SELECT S.CODIGO_ALM_STK, S.CODIGO_UNIDAD_STK, ' +
    'CASE WHEN SUM(S.CANTIDAD_STK) <> 0 THEN ' +
    '  SUM(S.CANTIDAD_STK * S.PRECIO_MEDIO_STK) / SUM(S.CANTIDAD_STK) ' +
    'ELSE MAX(S.PRECIO_MEDIO_STK) END AS PMP ' +
    'FROM fza_articulos_stockactual S JOIN fza_articulos_skus U ' +
    'ON U.CODIGO_UNIDAD_SKU = S.CODIGO_UNIDAD_STK ' +
    'WHERE U.CODIGO_ART_SKU = :ART ' +
    'AND (:SKU = '''' OR S.CODIGO_UNIDAD_STK = :SKU) ' +
    'GROUP BY S.CODIGO_ALM_STK, S.CODIGO_UNIDAD_STK ' +
    'ORDER BY S.CODIGO_ALM_STK, S.CODIGO_UNIDAD_STK';
  AConsulta.ParamByName('ART').AsString := AArticulo;
  AConsulta.ParamByName('SKU').AsString := ASku;
  AConsulta.Open;
  while not AConsulta.Eof do
  begin
    I := Length(AInfo.PreciosMedios);
    SetLength(AInfo.PreciosMedios, I + 1);
    AInfo.PreciosMedios[I].Almacen := AConsulta.Fields[0].AsString;
    AInfo.PreciosMedios[I].Sku := AConsulta.Fields[1].AsString;
    AInfo.PreciosMedios[I].Precio := AConsulta.Fields[2].AsFloat;
    AConsulta.Next;
  end;
  AConsulta.Close;
end;

function CargarPartidaLeidaStock(
  AConexion: TUniConnection;
  const ACodigoSku, ALote: string;
  const AAlmacenes: TArray<string>): TPartidaLeidaStock;
var
  Consulta: TUniQuery;
  i: Integer;
  sAlmacenes: string;
begin
  Result := Default(TPartidaLeidaStock);
  Result.Lote := ALote;
  sAlmacenes := '';
  for i := 0 to High(AAlmacenes) do
  begin
    if i > 0 then
      sAlmacenes := sAlmacenes + ', ';
    sAlmacenes := sAlmacenes + ':ALM' + IntToStr(i);
  end;
  // Sin almacenes marcados no hay existencias que contar.
  if sAlmacenes = '' then
    sAlmacenes := 'NULL';
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    Consulta.SQL.Text :=
      'SELECT (SELECT AV.AV ' +
      '          FROM fza_atributos_sku SA ' +
      '          JOIN fza_atributos_valores AV ON AV.ID_AV = SA.ID_AV_SA ' +
      '          JOIN VI_VARIACIONES_EJES EJE ' +
      '            ON EJE.ID_VAR_VA = SKU.CODIGO_VAR_SKU ' +
      '           AND EJE.ID_ATB_VA = AV.ID_VA_AV ' +
      '           AND EJE.EJE_VA = ''P'' ' +
      '         WHERE SA.CODIGO_UNIDAD_SKU_SA = SKU.CODIGO_UNIDAD_SKU ' +
      '         LIMIT 1) AS TALLA, ' +
      '       (SELECT COALESCE(SUM(STK.CANTIDAD_STK), 0) ' +
      '          FROM fza_articulos_stockactual STK ' +
      '         WHERE STK.CODIGO_UNIDAD_STK = SKU.CODIGO_UNIDAD_SKU ' +
      '           AND STK.LOTE_STK = :LOTE ' +
      '           AND STK.CODIGO_ALM_STK IN (' + sAlmacenes + ')) ' +
      '         AS EXISTENCIAS ' +
      '  FROM fza_articulos_skus SKU ' +
      ' WHERE SKU.CODIGO_UNIDAD_SKU = :SKU';
    Consulta.ParamByName('LOTE').AsString := ALote;
    Consulta.ParamByName('SKU').AsString := ACodigoSku;
    for i := 0 to High(AAlmacenes) do
      Consulta.ParamByName('ALM' + IntToStr(i)).AsString := AAlmacenes[i];
    Consulta.Open;
    if not Consulta.IsEmpty then
    begin
      Result.Talla := Consulta.FieldByName('TALLA').AsString;
      Result.Existencias := Consulta.FieldByName('EXISTENCIAS').AsFloat;
    end;
  finally
    FreeAndNil(Consulta);
  end;
end;

function CargarInfoCabeceraStock(
  AConexion: TUniConnection;
  const ACodigoArticulo, ATarifa, ACodigoSku: string): TInfoCabeceraStock;
var
  Consulta: TUniQuery;
  Precio: TPrecioSkuUnidad;
  oPrecios: TList<string>;
begin
  Result := Default(TInfoCabeceraStock);
  if Trim(ACodigoArticulo) <> '' then
  begin
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := AConexion;
      CargarDatosArticulo(Consulta, ACodigoArticulo, ACodigoSku, Result);
      CargarPropiedades(Consulta, ACodigoArticulo, Result);
      CargarTarifas(Consulta, ACodigoArticulo, Result);
      CargarProveedores(Consulta, ACodigoArticulo, Result);
      CargarPreciosMedios(Consulta, ACodigoArticulo, ACodigoSku, Result);
      oPrecios := TList<string>.Create;
      try
        for Precio in ListarPreciosUnidad(AConexion, ACodigoArticulo,
          ATarifa, Date) do
          if Precio.PrecioUnidad.Texto <> '' then
            oPrecios.Add(Precio.CodigoSku + ': ' +
              Precio.PrecioUnidad.Texto);
        Result.PreciosUnidad := oPrecios.ToArray;
      finally
        FreeAndNil(oPrecios);
      end;
    finally
      FreeAndNil(Consulta);
    end;
  end;
end;

end.
