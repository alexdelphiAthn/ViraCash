{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataAplicacionArticuloCompra                              }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       01/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Adaptadores UniDAC del caso de uso de artículos en líneas de compra.      }
{******************************************************************************}
unit UniDataAplicacionArticuloCompra;

interface

uses
  Data.DB, Uni, inLibArticulosResolverIntf,
  inLibArticulosValidadorIntf, inLibAplicacionArticuloCompraIntf;

function SqlCostePropuestoSkuCompra: string;

function CrearRepositorioLecturasArticuloCompraUniDAC(
  AConexion: TUniConnection;
  const AValidador: IArticulosValidador;
  const AResolver: IArticulosResolver):
  IRepositorioLecturasArticuloCompra;
function CrearPuertoLineaArticuloCompraUniDAC(
  AConexion: TUniConnection;
  ACabecera, ALineas: TDataSet): IPuertoLineaArticuloCompra;
function RecogerEntradaArticuloCompra(
  const ACodigoIntroducido: string;
  ACabecera: TDataSet;
  ATipoDocumento: TTipoDocumentoArticuloCompra;
  APivoteActivo: Boolean): TEntradaAplicacionArticuloCompra;

implementation

uses
  System.SysUtils, inLibComprasImpuestos, inLibMsgCompras,
  UniDataAlbaranesCompraMovimientosSql,
  UniDataImpuestosRepositorio, UniDataArticulosValidadorRepositorio,
  UniDataArticulosAtributosRepositorio, inLibColumnasSkuIntf, inLibLineaSku;

// FZ-ISSUE-939: el histórico del SKU (fza_articulos_skus_costes) no guarda
// el proveedor. Solo vale para el proveedor del documento si el artículo no
// tiene relación con otro proveedor o si su última compra fue a este
// proveedor; si no, mandan los datos de su propia relación.
// La última compra es el albarán de esa fecha grabado el último: al grabar
// un albarán con la misma fecha se sobrescribe el coste
// (ActualizarCostesSkuDesdeAlbaranCompra). FECHA_ALBC no tiene hora, así
// que no basta con que el proveedor tenga un albarán ese día: varios
// proveedores pueden haber vendido el SKU el mismo día.
function SqlHistoricoSkuDelProveedor: string;
begin
  Result :=
    'AND (:prv = '''' ' +
    'OR NOT EXISTS (SELECT 1 FROM fza_articulos_proveedores OAP ' +
    'WHERE OAP.CODIGO_ART_AP = :art AND OAP.CODIGO_PRV_AP <> :prv) ' +
    'OR :prv = (SELECT HA.CODIGO_PRV_ALBC ' +
    'FROM fza_albaranes_compra_lineas HL ' +
    'JOIN fza_albaranes_compra HA ON HA.SERIE_ALBC = HL.SERIE_ALBC_ALBCLIN ' +
    'AND HA.NUMERO_ALBC = HL.NUMERO_ALBC_ALBCLIN ' +
    'WHERE HL.CODIGO_UNIDAD_ALBCLIN = SC.CODIGO_UNIDAD_SKU_SKUC ' +
    'AND HA.FECHA_ALBC = SC.FECHA_ULT_COMPRA_SKUC ' +
    'ORDER BY COALESCE(HA.INSTANTE_MODIF, HA.INSTANTE_ALTA) DESC, ' +
    'HA.INSTANTE_MOVIMIENTO_ALBC DESC, HA.SERIE_ALBC DESC, ' +
    'HA.NUMERO_ALBC DESC LIMIT 1)) ';
end;

// Histórico del SKU; si no lo hay, el coste de su fila de tarifa con la
// misma prioridad que el PVP: SKU exacto, talla para cualquier color
// (ART/*/TALLA) y prefijo de color (ART/COLOR). La fila general del
// artículo no entra: ahí manda el último coste del proveedor
// (FZ-ISSUE-466, FZ-ISSUE-634).
function SqlCostePropuestoSkuCompra: string;
begin
  Result :=
    'SELECT COALESCE(SC.PRECIO_ULT_COMPRA_NETO_SKUC, ' +
    'SC.PRECIO_ULT_COMPRA_SKUC) AS COSTE, ' +
    'SC.FECHA_ULT_COMPRA_SKUC AS FECHA_COSTE, 0 AS PRIORIDAD, ' +
    '0 AS LONGITUD, ' +
    'SC.FECHA_ULT_COMPRA_SKUC AS FECHA_ORDEN, 0 AS ID_ORDEN ' +
    'FROM fza_articulos_skus_costes SC ' +
    'WHERE SC.CODIGO_UNIDAD_SKU_SKUC = :sku ' +
    'AND SC.PRECIO_ULT_COMPRA_SKUC IS NOT NULL ' +
    SqlHistoricoSkuDelProveedor +
    'UNION ALL ' +
    'SELECT COALESCE(PT.PRECIO_COSTE_NETO_ARTTAR, PT.PRECIO_COSTE_ARTTAR), ' +
    'PT.FECHA_ULT_COMPRA_ARTTAR, ' +
    // FZ-ISSUE-786 (observación de FZ-782): la tarifa general del
    // artículo (sin unidad) es el último recurso; antes un SKU sin compras
    // ni tarifa propia proponía 0,00.
    'CASE WHEN COALESCE(PT.CODIGO_UNIDAD_ARTTAR, '''') = '''' THEN 4 ' +
    'WHEN PT.CODIGO_UNIDAD_ARTTAR = :sku THEN 1 ' +
    'WHEN LOCATE(''/*/'', PT.CODIGO_UNIDAD_ARTTAR) > 0 THEN 2 ' +
    'ELSE 3 END, CHAR_LENGTH(PT.CODIGO_UNIDAD_ARTTAR), ' +
    'PT.FECHA_DESDE_ARTTAR, PT.CODIGO_UNICO_ARTTAR ' +
    'FROM fza_articulos_tarifas PT ' +
    'WHERE PT.CODIGO_ART_ARTTAR = :art ' +
    'AND PT.CODIGO_TAR_ARTTAR = :tar AND PT.ESACTIVO_ARTTAR = ''S'' ' +
    'AND PT.PRECIO_COSTE_ARTTAR IS NOT NULL ' +
    'AND (COALESCE(PT.CODIGO_PRV_ARTTAR, '''') = '''' ' +
    'OR PT.CODIGO_PRV_ARTTAR = :prv) ' +
    'AND (PT.FECHA_DESDE_ARTTAR IS NULL ' +
    'OR PT.FECHA_DESDE_ARTTAR <= :fecha) ' +
    'AND (PT.FECHA_HASTA_ARTTAR IS NULL ' +
    'OR PT.FECHA_HASTA_ARTTAR >= :fecha) ' +
    'AND (PT.CODIGO_UNIDAD_ARTTAR = :sku ' +
    'OR COALESCE(PT.CODIGO_UNIDAD_ARTTAR, '''') = '''' ' +
    'OR (COALESCE(PT.CODIGO_UNIDAD_ARTTAR, '''') <> '''' ' +
    'AND LOCATE(''/*/'', PT.CODIGO_UNIDAD_ARTTAR) = 0 ' +
    'AND LEFT(:sku, CHAR_LENGTH(PT.CODIGO_UNIDAD_ARTTAR) + 1) ' +
    '= CONCAT(PT.CODIGO_UNIDAD_ARTTAR, ''/'')) ' +
    'OR EXISTS (SELECT 1 FROM fza_atributos_sku ATS ' +
    'JOIN fza_atributos_valores TALLA ON TALLA.ID_AV = ATS.ID_AV_SA ' +
    'AND TALLA.ID_VA_AV = (SELECT EJ452.ID_ATB_VA FROM ' +
    'VI_VARIACIONES_EJES EJ452 WHERE EJ452.ID_VAR_VA = (SELECT ' +
    'AR452.TIPO_VARIACION_ART FROM fza_articulos AR452 WHERE ' +
    'AR452.CODIGO_ART_ART = :art) AND EJ452.EJE_VA = ''P'') ' +
    'WHERE ATS.CODIGO_UNIDAD_SKU_SA = :sku ' +
    'AND PT.CODIGO_UNIDAD_ARTTAR = ' +
    'CONCAT(PT.CODIGO_ART_ARTTAR, ''/*/'', TALLA.AV))) ' +
    'ORDER BY PRIORIDAD, LONGITUD DESC, FECHA_ORDEN DESC, ' +
    'ID_ORDEN DESC LIMIT 2';
end;

type
  TRepositorioLecturasArticuloCompraUniDAC = class(
    TInterfacedObject,
    IRepositorioLecturasArticuloCompra)
  private
    FConexion: TUniConnection;
    FValidador: IArticulosValidador;
    FResolver: IArticulosResolver;
    procedure CompletarCosteSku(const AFecha: TDateTime;
      const ACodigoProveedor: string; var ADatos: TArticuloDatos);
    function HayHistoricoSkuDeOtroProveedor(const ACodigoArticulo,
      ACodigoSku, ACodigoProveedor: string): Boolean;
  public
    constructor Create(
      AConexion: TUniConnection;
      const AValidador: IArticulosValidador;
      const AResolver: IArticulosResolver);
    function ResolverEntrada(
      const AEntrada: string): TArtResolucionEntrada;
    function ResolverDatos(
      const ACodigoArticulo, ACodigoSku: string;
      const AFecha: TDateTime;
      const ACodigoAlmacen,
      ACodigoProveedor: string): TArticuloDatos;
    function ResolverUltimoCoste(
      const ACodigoArticulo,
      ACodigoProveedor: string): TArticuloCoste;
    function BuscarConjuntoPivote(
      const ACodigoArticulo: string): Integer;
    function BuscarModeloProveedor(
      const ACodigoArticulo,
      ACodigoProveedor: string): string;
  end;

  TPuertoLineaArticuloCompraUniDAC = class(
    TInterfacedObject,
    IPuertoLineaArticuloCompra)
  private
    FConexion: TUniConnection;
    FCabecera: TDataSet;
    FLineas: TDataSet;
    procedure LimpiarCampo(const ACampo: string);
    procedure PonerFloat(const ACampo: string; AValor: Double);
    procedure PonerInteger(const ACampo: string; AValor: Integer);
    procedure PonerString(const ACampo, AValor: string);
  public
    constructor Create(
      AConexion: TUniConnection;
      ACabecera, ALineas: TDataSet);
    function PrepararLinea(
      const AConfiguracion: TConfiguracionCamposArticuloCompra;
      out AActual: TLineaActualArticuloCompra): Boolean;
    procedure RevisarPrecioAlbaran(var ALinea: TLineaArticuloCompra;
      out ASkuOrigen: string);
    procedure AplicarLinea(
      const AConfiguracion: TConfiguracionCamposArticuloCompra;
      const ALinea: TLineaArticuloCompra);
  end;

function CampoString(ADataSet: TDataSet; const ACampo: string): string;
var
  oCampo: TField;
begin
  Result := '';
  if Assigned(ADataSet) and ADataSet.Active then
  begin
    oCampo := ADataSet.FindField(ACampo);
    if oCampo <> nil then
      Result := Trim(oCampo.AsString);
  end;
end;

function CampoFecha(ADataSet: TDataSet; const ACampo: string): TDateTime;
var
  oCampo: TField;
begin
  Result := Date;
  if Assigned(ADataSet) and ADataSet.Active then
  begin
    oCampo := ADataSet.FindField(ACampo);
    if (oCampo <> nil) and (not oCampo.IsNull) then
      Result := oCampo.AsDateTime;
  end;
end;

function CrearRepositorioLecturasArticuloCompraUniDAC(
  AConexion: TUniConnection;
  const AValidador: IArticulosValidador;
  const AResolver: IArticulosResolver):
  IRepositorioLecturasArticuloCompra;
begin
  Result := TRepositorioLecturasArticuloCompraUniDAC.Create(
    AConexion,
    AValidador,
    AResolver);
end;

function CrearPuertoLineaArticuloCompraUniDAC(
  AConexion: TUniConnection;
  ACabecera, ALineas: TDataSet): IPuertoLineaArticuloCompra;
begin
  Result := TPuertoLineaArticuloCompraUniDAC.Create(
    AConexion,
    ACabecera,
    ALineas);
end;

function RecogerEntradaArticuloCompra(
  const ACodigoIntroducido: string;
  ACabecera: TDataSet;
  ATipoDocumento: TTipoDocumentoArticuloCompra;
  APivoteActivo: Boolean): TEntradaAplicacionArticuloCompra;
var
  oConfiguracion: TConfiguracionCamposArticuloCompra;
begin
  oConfiguracion := ConfiguracionCamposArticuloCompra(ATipoDocumento);
  Result := Default(TEntradaAplicacionArticuloCompra);
  Result.CodigoIntroducido := ACodigoIntroducido;
  Result.CodigoProveedor := CampoString(
    ACabecera,
    oConfiguracion.CampoProveedorCabecera);
  Result.EsRecepcionAgricola := SameText(
    CampoString(ACabecera, 'MODALIDAD_' + oConfiguracion.SufijoCabecera),
    'REAGP');
  if Result.EsRecepcionAgricola then
    Result.CodigoProveedor := '';
  Result.CodigoAlmacen := CampoString(
    ACabecera,
    oConfiguracion.CampoAlmacenCabecera);
  Result.PreferenciaPivoteHorizontal := CampoString(
    ACabecera,
    oConfiguracion.CampoPreferenciaPivoteCabecera);
  Result.Fecha := CampoFecha(
    ACabecera,
    oConfiguracion.CampoFechaCabecera);
  Result.PivoteActivo := APivoteActivo;
end;

constructor TRepositorioLecturasArticuloCompraUniDAC.Create(
  AConexion: TUniConnection;
  const AValidador: IArticulosValidador;
  const AResolver: IArticulosResolver);
begin
  if not Assigned(AConexion) then
    raise EArgumentNilException.Create('AConexion');
  if AValidador = nil then
    raise EArgumentNilException.Create('AValidador');
  if AResolver = nil then
    raise EArgumentNilException.Create('AResolver');
  inherited Create;
  FConexion := AConexion;
  FValidador := AValidador;
  FResolver := AResolver;
end;

function TRepositorioLecturasArticuloCompraUniDAC.ResolverEntrada(
  const AEntrada: string): TArtResolucionEntrada;
var
  sSku: string;
begin
  Result := FValidador.Resolver(AEntrada);
  // FZ-ISSUE-520: un SKU dado de baja (leído por su EAN o tecleado, que la
  // búsqueda ya no encuentra) no se compra, y el aviso lo dice en vez de
  // «no se encontró».
  if Result.Encontrado then
    sSku := Result.CodigoSku
  else
    sSku := AEntrada;
  if SkuDadoDeBaja(FConexion, sSku) then
  begin
    Result.Encontrado := False;
    Result.Mensaje := Format(SErrorSkuCompraNoActivo, [Trim(sSku)]);
  end;
end;

procedure TRepositorioLecturasArticuloCompraUniDAC.CompletarCosteSku(
  const AFecha: TDateTime; const ACodigoProveedor: string;
  var ADatos: TArticuloDatos);
var
  oConsulta: TUniQuery;
  dFecha: TDateTime;
begin
  // Antes del coste genérico del artículo: histórico del propio SKU o,
  // si aún no se ha comprado, su coste de tarifa vigente (FZ-ISSUE-466).
  if ADatos.Encontrado and (Trim(ADatos.CodigoSku) <> '') then
  begin
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := FConexion;
      oConsulta.SQL.Text := SqlCostePropuestoSkuCompra;
      oConsulta.ParamByName('art').AsString := ADatos.CodigoArticulo;
      oConsulta.ParamByName('sku').AsString := ADatos.CodigoSku;
      oConsulta.ParamByName('tar').AsString :=
        ADatos.PrecioTarifaDefault.CodigoTarifa;
      oConsulta.ParamByName('prv').AsString := ACodigoProveedor;
      dFecha := AFecha;
      if dFecha = 0 then
        dFecha := Date;
      oConsulta.ParamByName('fecha').AsDate := dFecha;
      oConsulta.Open;
      // FZ-ISSUE-939: la tarifa general del artículo (prioridad 4) solo es
      // el último recurso; no pisa el último precio de la relación con el
      // proveedor del documento.
      if not oConsulta.IsEmpty and
         not ((oConsulta.FieldByName('PRIORIDAD').AsInteger = 4) and
              ADatos.UltimoCoste.Encontrado and
              (ADatos.UltimoCoste.PrecioUltCompra <> 0)) then
      begin
        ADatos.UltimoCoste.PrecioUltCompra :=
          oConsulta.FieldByName('COSTE').AsFloat;
        ADatos.UltimoCoste.FechaValidezCompra :=
          oConsulta.FieldByName('FECHA_COSTE').AsDateTime;
        ADatos.UltimoCoste.Encontrado := True;
        // FZ-ISSUE-2993. Tras recibir la talla, el histórico neto
        // ocupa el primer puesto. Conservar también la mejor tarifa
        // específica (SKU, talla o color) para la fila con descuento.
        if oConsulta.FieldByName('PRIORIDAD').AsInteger = 0 then
          oConsulta.Next;
        if not oConsulta.Eof and
           (oConsulta.FieldByName('PRIORIDAD').AsInteger in [1, 2, 3]) then
          ADatos.CosteTarifaVariante :=
            oConsulta.FieldByName('COSTE').AsFloat;
      end;
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

function TRepositorioLecturasArticuloCompraUniDAC.
  HayHistoricoSkuDeOtroProveedor(const ACodigoArticulo, ACodigoSku,
  ACodigoProveedor: string): Boolean;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'SELECT CASE WHEN EXISTS (SELECT 1 ' +
      'FROM fza_articulos_skus_costes SC ' +
      'WHERE SC.CODIGO_UNIDAD_SKU_SKUC = :sku ' +
      'AND SC.PRECIO_ULT_COMPRA_SKUC IS NOT NULL) ' +
      'AND NOT EXISTS (SELECT 1 FROM fza_articulos_skus_costes SC ' +
      'WHERE SC.CODIGO_UNIDAD_SKU_SKUC = :sku ' +
      'AND SC.PRECIO_ULT_COMPRA_SKUC IS NOT NULL ' +
      SqlHistoricoSkuDelProveedor +
      ') THEN 1 ELSE 0 END AS AJENO';
    oConsulta.ParamByName('art').AsString := ACodigoArticulo;
    oConsulta.ParamByName('sku').AsString := ACodigoSku;
    oConsulta.ParamByName('prv').AsString := Trim(ACodigoProveedor);
    oConsulta.Open;
    Result := oConsulta.FieldByName('AJENO').AsInteger = 1;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioLecturasArticuloCompraUniDAC.ResolverDatos(
  const ACodigoArticulo, ACodigoSku: string;
  const AFecha: TDateTime;
  const ACodigoAlmacen,
  ACodigoProveedor: string): TArticuloDatos;
begin
  Result := FResolver.ResolverDatos(
    ACodigoArticulo,
    ACodigoSku,
    '',
    AFecha,
    ACodigoAlmacen,
    ACodigoProveedor);
  // FZ-ISSUE-939: el resolutor propone el histórico del SKU sin mirar de
  // qué proveedor fue. Si no es atribuible al proveedor del documento, el
  // coste de partida es el de su relación (o ninguno).
  if Result.Encontrado and (Trim(Result.CodigoSku) <> '') and
     (Trim(ACodigoProveedor) <> '') and
     HayHistoricoSkuDeOtroProveedor(Result.CodigoArticulo,
       Result.CodigoSku, ACodigoProveedor) then
    Result.UltimoCoste := FResolver.ResolverUltimoCoste(
      Result.CodigoArticulo, ACodigoProveedor, '');
  CompletarCosteSku(AFecha, ACodigoProveedor, Result);
end;

function TRepositorioLecturasArticuloCompraUniDAC.ResolverUltimoCoste(
  const ACodigoArticulo,
  ACodigoProveedor: string): TArticuloCoste;
begin
  Result := FResolver.ResolverUltimoCoste(
    ACodigoArticulo,
    ACodigoProveedor,
    '');
end;

function TRepositorioLecturasArticuloCompraUniDAC.BuscarConjuntoPivote(
  const ACodigoArticulo: string): Integer;
var
  oConsulta: TUniQuery;
begin
  Result := 0;
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'SELECT ACA.ID_AC_ACA ' +
      '  FROM fza_articulos_conjuntos_asign ACA ' +
      ' WHERE ACA.CODIGO_ART_ACA = :art ' +
      '   AND ACA.ID_VA_ACA = (SELECT EJ452.ID_ATB_VA FROM ' +
      'VI_VARIACIONES_EJES EJ452 WHERE EJ452.ID_VAR_VA = (SELECT ' +
      'AR452.TIPO_VARIACION_ART FROM fza_articulos AR452 WHERE ' +
      'AR452.CODIGO_ART_ART = :art) AND EJ452.EJE_VA = ''P'') ' +
      ' ORDER BY ACA.ID_VA_ACA ' +
      ' LIMIT 1';
    oConsulta.ParamByName('art').AsString := ACodigoArticulo;
    oConsulta.Open;
    if not oConsulta.IsEmpty then
      Result := oConsulta.FieldByName('ID_AC_ACA').AsInteger;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioLecturasArticuloCompraUniDAC.BuscarModeloProveedor(
  const ACodigoArticulo,
  ACodigoProveedor: string): string;
var
  oConsulta: TUniQuery;
begin
  Result := '';
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'SELECT AP.REF_PROVEEDOR_AP ' +
      '  FROM fza_articulos_proveedores AP ' +
      ' WHERE AP.CODIGO_ART_AP = :art ' +
      '   AND COALESCE(TRIM(AP.REF_PROVEEDOR_AP), '''') <> '''' ' +
      // FZ-ISSUE-939: con proveedor en el documento, solo su modelo; el de
      // otro proveedor del artículo no se propone.
      '   AND (:prv = '''' OR AP.CODIGO_PRV_AP = :prv) ' +
      ' ORDER BY CASE WHEN AP.CODIGO_PRV_AP = :prv THEN 0 ELSE 1 END, ' +
      '          CASE AP.ESPROVEEDORPRINCIPAL_AP WHEN ''S'' THEN 0 ' +
      '               ELSE 1 END, ' +
      '          AP.FECHA_VALIDEZ_AP DESC, AP.CODIGO_PRV_AP ' +
      ' LIMIT 1';
    oConsulta.ParamByName('art').AsString := ACodigoArticulo;
    oConsulta.ParamByName('prv').AsString := ACodigoProveedor;
    oConsulta.Open;
    if not oConsulta.IsEmpty then
      Result := oConsulta.FieldByName('REF_PROVEEDOR_AP').AsString;
  finally
    FreeAndNil(oConsulta);
  end;
end;

constructor TPuertoLineaArticuloCompraUniDAC.Create(
  AConexion: TUniConnection;
  ACabecera, ALineas: TDataSet);
begin
  if not Assigned(AConexion) then
    raise EArgumentNilException.Create('AConexion');
  if not Assigned(ACabecera) then
    raise EArgumentNilException.Create('ACabecera');
  if not Assigned(ALineas) then
    raise EArgumentNilException.Create('ALineas');
  inherited Create;
  FConexion := AConexion;
  FCabecera := ACabecera;
  FLineas := ALineas;
end;

procedure TPuertoLineaArticuloCompraUniDAC.LimpiarCampo(
  const ACampo: string);
var
  oCampo: TField;
begin
  if ACampo <> '' then
  begin
    oCampo := FLineas.FindField(ACampo);
    if oCampo <> nil then
      oCampo.Clear;
  end;
end;

procedure TPuertoLineaArticuloCompraUniDAC.PonerFloat(
  const ACampo: string;
  AValor: Double);
var
  oCampo: TField;
begin
  if ACampo <> '' then
  begin
    oCampo := FLineas.FindField(ACampo);
    if oCampo <> nil then
      oCampo.AsFloat := AValor;
  end;
end;

procedure TPuertoLineaArticuloCompraUniDAC.PonerInteger(
  const ACampo: string;
  AValor: Integer);
var
  oCampo: TField;
begin
  if ACampo <> '' then
  begin
    oCampo := FLineas.FindField(ACampo);
    if oCampo <> nil then
      oCampo.AsInteger := AValor;
  end;
end;

procedure TPuertoLineaArticuloCompraUniDAC.PonerString(
  const ACampo,
  AValor: string);
var
  oCampo: TField;
begin
  if ACampo <> '' then
  begin
    oCampo := FLineas.FindField(ACampo);
    if oCampo <> nil then
      oCampo.AsString := AValor;
  end;
end;

function TPuertoLineaArticuloCompraUniDAC.PrepararLinea(
  const AConfiguracion: TConfiguracionCamposArticuloCompra;
  out AActual: TLineaActualArticuloCompra): Boolean;
var
  oCampo: TField;
begin
  AActual := Default(TLineaActualArticuloCompra);
  Result := Assigned(FLineas) and FLineas.Active;
  if Result then
  begin
    if FLineas.IsEmpty and not (FLineas.State in dsEditModes) then
      FLineas.Append;
    if not (FLineas.State in dsEditModes) then
      FLineas.Edit;
    Result := FLineas.State in dsEditModes;
    if Result then
    begin
      oCampo := FLineas.FindField(AConfiguracion.CampoCantidad);
      if oCampo <> nil then
        AActual.Cantidad := oCampo.AsFloat;
      oCampo := FLineas.FindField(AConfiguracion.CampoCodigoArticulo);
      if oCampo <> nil then
        AActual.CodigoArticulo := oCampo.AsString;
      oCampo := FLineas.FindField(AConfiguracion.CampoCodigoSku);
      if oCampo <> nil then
        AActual.CodigoSku := oCampo.AsString;
      oCampo := FLineas.FindField(AConfiguracion.CampoPrecioCompra);
      if oCampo <> nil then
        AActual.PrecioCompra := oCampo.AsFloat;
    end;
  end;
end;

// El proveedor y los SKU guardan el neto, ya descontada la cabecera.
// Solo se repone el precio anterior a ese descuento si la propuesta
// corresponde a la compra localizada. Las tarifas propias siguen mandando.
procedure TPuertoLineaArticuloCompraUniDAC.RevisarPrecioAlbaran(
  var ALinea: TLineaArticuloCompra; out ASkuOrigen: string);
var
  Consulta: TUniQuery;
begin
  ASkuOrigen := '';
  if (FCabecera.FieldByName('PORCENTAJE_DTO_COMERCIAL_ALBC').AsFloat > 0)
     or (FCabecera.FieldByName('TOTAL_DTO_COMERCIAL_ALBC').AsFloat > 0) then
  begin
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := FConexion;
      Consulta.SQL.Text :=
        'SELECT L.CODIGO_UNIDAD_ALBCLIN AS SKU, ' +
        'L.PRECIO_COMPRA_SIVA_ARTICULO_ALBCLIN * ' +
        '(1 - IFNULL(L.PORCENTAJE_DTO_ALBCLIN,0) / 100) AS PRECIO, ' +
        SQL_PRECIO_NETO_ALBARAN + ' AS NETO ' +
        'FROM fza_albaranes_compra_lineas L ' +
        'JOIN fza_albaranes_compra A ' +
        'ON A.SERIE_ALBC = L.SERIE_ALBC_ALBCLIN ' +
        'AND A.NUMERO_ALBC = L.NUMERO_ALBC_ALBCLIN ' +
        'WHERE A.CODIGO_PRV_ALBC = :prv AND L.CODIGO_ART_ALBCLIN = :art ' +
        'AND L.CANTIDAD_ALBCLIN > 0 ' +
        'ORDER BY (L.CODIGO_UNIDAD_ALBCLIN = :sku) DESC, ' +
        'A.FECHA_ALBC DESC, COALESCE(A.INSTANTE_MODIF,A.INSTANTE_ALTA) ' +
        'DESC, A.INSTANTE_MOVIMIENTO_ALBC DESC, A.SERIE_ALBC DESC, ' +
        'A.NUMERO_ALBC DESC, L.LINEA_ALBCLIN DESC LIMIT 1';
      Consulta.ParamByName('prv').AsString :=
        FCabecera.FieldByName('CODIGO_PRV_ALBC').AsString;
      Consulta.ParamByName('art').AsString := ALinea.CodigoArticulo;
      Consulta.ParamByName('sku').AsString := ALinea.CodigoSku;
      Consulta.Open;
      if not Consulta.IsEmpty and
         (Abs(Consulta.FieldByName('NETO').AsFloat -
           ALinea.PrecioCompra) < 0.0001) then
      begin
        ALinea.PrecioCompra := Consulta.FieldByName('PRECIO').AsFloat;
        if (ALinea.CodigoSku <> '') and not SameText(ALinea.CodigoSku,
           Consulta.FieldByName('SKU').AsString) then
          ASkuOrigen := Consulta.FieldByName('SKU').AsString;
      end;
    finally
      Consulta.Free;
    end;
  end;
end;

procedure TPuertoLineaArticuloCompraUniDAC.AplicarLinea(
  const AConfiguracion: TConfiguracionCamposArticuloCompra;
  const ALinea: TLineaArticuloCompra);
var
  Campos: TCamposColumnasSku;
  I: Integer;
begin
  if ALinea.CodigoSku <> '' then
  begin
    Campos.CodigoArt := AConfiguracion.CampoCodigoArticulo;
    Campos.CodigoUnidad := AConfiguracion.CampoCodigoSku;
    Campos.NumAtributos := 'NUM_ATRIBUTOS_' + AConfiguracion.SufijoLinea;
    for I := 1 to 5 do
    begin
      Campos.AttrValor[I] := Format('ATTR%d_VALOR_%s',
        [I, AConfiguracion.SufijoLinea]);
      Campos.AttrNombre[I] := Format('ATTR%d_NOMBRE_%s',
        [I, AConfiguracion.SufijoLinea]);
    end;
    SincronizarCamposLineaSku(FLineas, Campos, ALinea.CodigoArticulo,
      ALinea.CodigoSku, TRepositorioArticulosAtributos.Create(FConexion));
  end
  else
  begin
    PonerString(AConfiguracion.CampoCodigoArticulo, ALinea.CodigoArticulo);
    PonerString(AConfiguracion.CampoCodigoSku, ALinea.CodigoSku);
  end;
  PonerString(AConfiguracion.CampoReferenciaProveedor,
              ALinea.ReferenciaProveedor);
  PonerString(AConfiguracion.CampoCodigoFamilia,
              ALinea.CodigoFamilia);
  PonerString(AConfiguracion.CampoNombreFamilia,
              ALinea.NombreFamilia);
  PonerString(AConfiguracion.CampoDescripcionArticulo,
              ALinea.DescripcionArticulo);
  PonerString(AConfiguracion.CampoTipoCantidad, ALinea.TipoCantidad);
  PonerString(AConfiguracion.CampoTipoIva, ALinea.TipoIva);
  if ALinea.AsignarAlmacen then
    PonerString(AConfiguracion.CampoAlmacenLinea,
                ALinea.CodigoAlmacen);
  if ALinea.IdConjuntoPivote > 0 then
    PonerInteger(AConfiguracion.CampoIdConjuntoPivote,
                 ALinea.IdConjuntoPivote)
  else
    LimpiarCampo(AConfiguracion.CampoIdConjuntoPivote);
  if ALinea.AsignarCantidad then
    PonerFloat(AConfiguracion.CampoCantidad, ALinea.Cantidad);
  if ALinea.AsignarTotalUnidades then
    PonerFloat(AConfiguracion.CampoTotalUnidades,
               ALinea.TotalUnidades);
  PonerFloat(AConfiguracion.CampoPrecioCompra, ALinea.PrecioCompra);
  PonerFloat(AConfiguracion.CampoTotal, ALinea.Total);
  PrepararLineaFiscalCompra(
    CrearLecturasImpuestos(FConexion),
    FCabecera,
    FLineas,
    AConfiguracion.SufijoCabecera,
    AConfiguracion.SufijoLinea,
    AConfiguracion.CampoTotal);
end;

end.
