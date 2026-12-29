{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataDistribucionTiendasRepositorio                         }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       21/09/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Adaptador UniDAC de la distribución entre tiendas: unidades del           }
{    documento de trabajo, stock por almacén y propuestas de traspaso          }
{    (fza_traspasos_propuestas y fza_traspasos_propuestas_lineas).             }
{******************************************************************************}
unit UniDataDistribucionTiendasRepositorio;

interface

uses
  System.SysUtils, Uni,
  inLibDistribucionTiendasIntf, inLibTrazabilidad,
  inLibLotesPersistenciaIntf, inLibPropuestaTraspasoLotes;

type
  // Las propuestas del documento cambiaron (alguien confirmó una) desde que
  // se cargó la distribución: hay que recargar antes de guardar.
  EDistribucionTiendasDesactualizada = class(Exception);
  EDistribucionTiendasFueraRecepcion = class(Exception);

function CrearRepositorioDistribucionTiendasUniDAC(
  AConexion: TUniConnection): IRepositorioDistribucionTiendas;
function EsDistribucionAlbaranCompra(AConsulta: TUniQuery;
  AIdDocumento: Int64): Boolean;
function CupoLoteRecepcionDistribucion(AConsulta: TUniQuery;
  AIdDocumento: Int64; const AOrigen, ASku, ALote: string): Double;
// Documento de la distribución si reparte un albarán de compra; si no, 0.
function IdRecepcionDistribucion(AConexion: TUniConnection;
  AIdDocumento: Int64): Int64;
// Lotes con los que sale una línea de propuesta. Si reparte una recepción,
// solo los suyos y hasta lo que entró. ALote vacío: cualquiera.
function RepartirLineaPropuestaPorLotes(AConexion: TUniConnection;
  const ASku, ALote, AAlmacenOrigen: string; ACantidad: Double;
  AIdRecepcion: Int64; AModo: TModoTrazabilidad;
  const ARepositorio: IRepositorioLotes): TRepartoLotesPropuesta;

procedure AgregarSkuManualDistribucion(AConexion: TUniConnection;
  AIdDocumento: Int64; const AEmpresa, AAlmacen, ASku: string;
  ACantidad: Double; const AUsuario: string);

// SQL expuesto para las pruebas de contrato e integración.
function SqlUnidadesDocumentoDistribucion(
  ALimitarARecepcion: Boolean = False): string;
function SqlAlmacenesDistribucion: string;
function SqlStocksDistribucion(ANumeroSkus: Integer): string;
function SqlAsignacionesDistribucion(
  AIncluirOtrosRepartos: Boolean = False): string;
function SqlFaltaStockPropuesta: string;
function SqlFirmaPropuestasResueltas: string;
function SqlRechazarPropuestaTraspaso: string;
function SqlGuardarPrioridadAlmacen: string;
function SqlCabecerasPropuestasTraspaso(const AFiltro: string): string;
function SqlLineasPropuestasTraspaso(const AFiltro: string): string;
function SqlTraspasosDePropuestas(const AFiltro: string): string;
function SqlInsertarPropuestaTraspaso: string;
function SqlInsertarLineaPropuestaTraspaso: string;
function SqlBorrarLineasPropuestasPendientes: string;
function SqlBorrarPropuestasPendientesVacias: string;
function SqlBloquearPropuestasPendientes: string;

const
  FILTRO_PROPUESTAS_DOCUMENTO = 'P.ID_DTR_TRPRO = :ID_DTR';
  // Las que caja aún puede traspasar: pendientes y trasladadas en parte.
  FILTRO_PROPUESTAS_PENDIENTES_ORIGEN =
    'P.CODIGO_ALM_ORIGEN_TRPRO = :ORIGEN ' +
    'AND P.ESTADO_TRPRO IN (''PENDIENTE'', ''TRASLADADO PARCIAL'')';
  FILTRO_PROPUESTA_POR_ID = 'P.ID_TRPRO = :ID_TRPRO';

implementation

uses
  System.Generics.Collections, Data.DB,
  inLibMsgDistribucionTiendas, System.Math,
  inLibDocumentosTrabajo, inLibDocumentosTrabajoEstados,
  UniDataDocumentosTrabajoRepositorio;

const
  TOLERANCIA_CANTIDAD = 0.000001;
  SEPARADOR_CLAVE = #9;

type
  TRepositorioDistribucionTiendasUniDAC = class(
    TInterfacedObject,
    IRepositorioDistribucionTiendas)
  private
    FConexion: TUniConnection;
    function NuevaConsulta: TUniQuery;
    procedure LeerTraspasosDePropuestas(AConsulta: TUniQuery;
      const AFiltro, AParametro: string; const AValor: Variant;
      var APropuestas: TPropuestasTraspaso);
    function LeerTitulo(
      AConsulta: TUniQuery; AIdDocumento: Int64): string;
    function LeerUnidades(
      AConsulta: TUniQuery;
      AIdDocumento: Int64; ALimitarARecepcion: Boolean):
      TUnidadesDocumentoDistribucion;
    function LeerAlmacenes(
      AConsulta: TUniQuery;
      AIdDocumento: Int64): TAlmacenesDistribucion;
    function LeerStocksConsulta(
      AConsulta: TUniQuery;
      AIdDocumento: Int64;
      const ASkus: TArray<string>): TStocksDistribucion;
    function LeerAsignaciones(
      AConsulta: TUniQuery;
      AIdDocumento: Int64): TAsignacionesDistribucion;
    function LeerPropuestas(
      const AFiltro, AParametro: string;
      const AValor: Variant): TPropuestasTraspaso;
    procedure LeerLineasPropuestas(
      AConsulta: TUniQuery;
      const AFiltro, AParametro: string;
      const AValor: Variant;
      var APropuestas: TPropuestasTraspaso);
    function LeerFirmaResueltas(
      AConsulta: TUniQuery; AIdDocumento: Int64): string;
    procedure CargarPropuestasPendientes(
      AConsulta: TUniQuery;
      AIdDocumento: Int64;
      APendientes: TDictionary<string, Int64>);
    function AsegurarPropuestaPendiente(
      AConsulta: TUniQuery;
      AIdDocumento: Int64;
      const AAsignacion: TAsignacionDistribucion;
      const AUsuario: string;
      APendientes: TDictionary<string, Int64>): Int64;
    procedure InsertarLinea(
      AConsulta: TUniQuery;
      AIdDocumento, AIdPropuesta: Int64;
      const AAsignacion: TAsignacionDistribucion;
      const AUsuario: string);
    procedure SincronizarPropuestas(
      AConsulta: TUniQuery;
      AIdDocumento: Int64;
      const AFirmaResueltas: string;
      const AAsignaciones: TAsignacionesDistribucion;
      const AUsuario: string);
  public
    constructor Create(AConexion: TUniConnection);
    // Lecturas
    function CargarDocumento(
      AIdDocumento: Int64): TDocumentoDistribucion;
    function ListarAlmacenesDestino: TAlmacenesDistribucion;
    function LeerPropuesta(AIdPropuesta: Int64): TPropuestaTraspaso;
    function LeerStocks(
      AIdDocumento: Int64;
      const ASkus: TArray<string>): TStocksDistribucion;
    function ListarPropuestasPendientesOrigen(
      const AAlmacenOrigen: string): TPropuestasTraspaso;
    function ListarPropuestasDocumento(
      AIdDocumento: Int64): TPropuestasTraspaso;
    // Escrituras
    procedure GuardarPrioridadesAlmacenes(
      const APrioridades: TPrioridadesAlmacenDistribucion;
      const AUsuario: string);
    function RechazarPropuesta(
      AIdPropuesta: Int64;
      const AMotivo, AUsuario: string): Boolean;
    function EliminarPropuestaPendiente(AIdPropuesta: Int64): Boolean;
    procedure GuardarPropuestas(
      AIdDocumento: Int64;
      const AFirmaResueltas: string;
      const AAsignaciones: TAsignacionesDistribucion;
      const AUsuario: string);
  end;

function EsDistribucionAlbaranCompra(AConsulta: TUniQuery;
  AIdDocumento: Int64): Boolean;
begin
  AConsulta.Close;
  AConsulta.SQL.Text := 'SELECT 1 FROM fza_documentos_trabajo_lineas ' +
    'WHERE ID_DTR_DTL = :ID_DTR AND TIPO_DOCUMENTO_ORIGEN_DTL = :TIPO LIMIT 1';
  AConsulta.ParamByName('ID_DTR').AsLargeInt := AIdDocumento;
  AConsulta.ParamByName('TIPO').AsString := TIPO_DOCUMENTO_ORIGEN_ALBARAN_COMPRA;
  AConsulta.Open;
  Result := not AConsulta.IsEmpty;
  AConsulta.Close;
end;

// La recepción se identifica por empresa, serie y número del albarán.
// EXISTS evita multiplicar el cupo cuando hay varias líneas del mismo SKU.
function SqlOtraDistribucionAlbaran: string;
begin
  Result :=
    '(P.ID_DTR_TRPRO <> :ID_DTR AND EXISTS (' +
    ' SELECT 1 FROM fza_documentos_trabajo_lineas X ' +
    ' JOIN fza_documentos_trabajo_lineas Y ' +
    ' ON Y.TIPO_DOCUMENTO_ORIGEN_DTL = X.TIPO_DOCUMENTO_ORIGEN_DTL ' +
    ' AND Y.CODIGO_EMP_ORIGEN_DTL = X.CODIGO_EMP_ORIGEN_DTL ' +
    ' AND Y.SERIE_DOCUMENTO_ORIGEN_DTL = X.SERIE_DOCUMENTO_ORIGEN_DTL ' +
    ' AND Y.NUMERO_DOCUMENTO_ORIGEN_DTL = X.NUMERO_DOCUMENTO_ORIGEN_DTL ' +
    ' WHERE X.ID_DTR_DTL = :ID_DTR AND Y.ID_DTR_DTL = P.ID_DTR_TRPRO ' +
    ' AND X.TIPO_DOCUMENTO_ORIGEN_DTL = ' +
    QuotedStr(TIPO_DOCUMENTO_ORIGEN_ALBARAN_COMPRA) + '))';
end;

function CupoLoteRecepcionDistribucion(AConsulta: TUniQuery;
  AIdDocumento: Int64; const AOrigen, ASku, ALote: string): Double;
begin
  AConsulta.Close;
  // El movimiento de entrada conserva la partida efectiva incluso
  // cuando el lote de reposición se asignó automáticamente al cerrar.
  AConsulta.SQL.Text :=
    'SELECT GREATEST(0, COALESCE((SELECT SUM(E.CANTIDAD_MOV) ' +
    ' FROM fza_movimientos_almacen E ' +
    ' WHERE E.TIPO_DOC_MOV = ''AC'' AND E.TIPO_MOV = ''E'' ' +
    '   AND E.ESACTIVO_MOV = ''S'' AND E.CODIGO_ALM_MOV = :ORIGEN ' +
    '   AND E.CODIGO_UNIDAD_MOV = :SKU AND COALESCE(E.LOTE_MOV,'''')=:LOTE ' +
    '   AND EXISTS (SELECT 1 FROM fza_documentos_trabajo_lineas D ' +
    '     WHERE D.ID_DTR_DTL = :ID_DTR ' +
    '       AND D.TIPO_DOCUMENTO_ORIGEN_DTL = :TIPO ' +
    '       AND D.CODIGO_EMP_ORIGEN_DTL = E.CODIGO_EMP_MOV ' +
    '       AND D.SERIE_DOCUMENTO_ORIGEN_DTL = E.SERIE_DOC_MOV ' +
    '       AND D.NUMERO_DOCUMENTO_ORIGEN_DTL = E.NUMERO_DOC_MOV)), 0) ' +
    ' - COALESCE((SELECT SUM(S.CANTIDAD_MOV) ' +
    ' FROM fza_traspasos_propuestas P ' +
    ' JOIN fza_caja_operaciones O ON O.SERIE_REF_ORIGEN_OPCAJA = :REF ' +
    '  AND O.NUMERO_REF_ORIGEN_OPCAJA = CAST(P.ID_TRPRO AS CHAR) ' +
    '  AND O.CODIGO_ALM_OPCAJA = :ORIGEN ' +
    ' JOIN fza_movimientos_almacen S ON S.TIPO_DOC_MOV=O.TIPO_OPERACION_OPCAJA ' +
    '  AND S.SERIE_DOC_MOV = O.SERIE_FAC_OPCAJA ' +
    '  AND S.NUMERO_DOC_MOV = O.NUMERO_FAC_OPCAJA ' +
    '  AND S.CODIGO_EMP_MOV = O.CODIGO_EMP_OPCAJA ' +
    '  AND S.CODIGO_ALM_MOV = O.CODIGO_ALM_OPCAJA ' +
    ' WHERE (P.ID_DTR_TRPRO = :ID_DTR OR ' +
    SqlOtraDistribucionAlbaran + ') AND S.TIPO_MOV = ''S'' ' +
    '   AND S.ESACTIVO_MOV = ''S'' ' +
    '   AND S.CODIGO_UNIDAD_MOV = :SKU AND COALESCE(S.LOTE_MOV,'''')=:LOTE ' +
    ' ), 0)) AS CUPO';
  AConsulta.ParamByName('ID_DTR').AsLargeInt := AIdDocumento;
  AConsulta.ParamByName('ORIGEN').AsString := AOrigen;
  AConsulta.ParamByName('SKU').AsString := ASku;
  AConsulta.ParamByName('LOTE').AsString := ALote;
  AConsulta.ParamByName('TIPO').AsString := TIPO_DOCUMENTO_ORIGEN_ALBARAN_COMPRA;
  AConsulta.ParamByName('REF').AsString := SERIE_REFERENCIA_PROPUESTA_TRASPASO;
  AConsulta.Open;
  Result := AConsulta.Fields[0].AsFloat;
  AConsulta.Close;
end;

function IdRecepcionDistribucion(AConexion: TUniConnection;
  AIdDocumento: Int64): Int64;
var
  oConsulta: TUniQuery;
begin
  Result := 0;
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := AConexion;
    if EsDistribucionAlbaranCompra(oConsulta, AIdDocumento) then
      Result := AIdDocumento;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function RepartirLineaPropuestaPorLotes(AConexion: TUniConnection;
  const ASku, ALote, AAlmacenOrigen: string; ACantidad: Double;
  AIdRecepcion: Int64; AModo: TModoTrazabilidad;
  const ARepositorio: IRepositorioLotes): TRepartoLotesPropuesta;
var
  oModo: TModoTrazabilidad;
  aLotes: TLotesDisponibles;
  oConsulta: TUniQuery;
  i, iAdmitidos: Integer;
begin
  oModo := AModo;
  aLotes := [];
  if AIdRecepcion > 0 then
  begin
    iAdmitidos := 0;
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := AConexion;
      // En Yeti la partida de reposición puede existir aunque el
      // artículo no tenga trazabilidad por lote.
      if not RequiereLote(oModo) and
         (CupoLoteRecepcionDistribucion(oConsulta, AIdRecepcion,
           AAlmacenOrigen, ASku, '') + 0.000001 < ACantidad) then
        oModo := mtLote;
      if RequiereLote(oModo) then
        aLotes := ARepositorio.Disponibles(ASku, AAlmacenOrigen);
      for i := 0 to High(aLotes) do
      begin
        if (ALote = '') or SameText(ALote, aLotes[i].Lote) then
        begin
          aLotes[i].Cantidad := Min(aLotes[i].Cantidad,
            CupoLoteRecepcionDistribucion(oConsulta, AIdRecepcion,
              AAlmacenOrigen, ASku, aLotes[i].Lote));
          if aLotes[i].Cantidad > 0 then
          begin
            aLotes[iAdmitidos] := aLotes[i];
            Inc(iAdmitidos);
          end;
        end;
      end;
    finally
      FreeAndNil(oConsulta);
    end;
    SetLength(aLotes, iAdmitidos);
  end
  else
    aLotes := ARepositorio.Disponibles(ASku, AAlmacenOrigen);
  if RequiereLote(oModo) then
    Result := RepartirPropuestaPorLotes(oModo, aLotes, ACantidad, Date)
  else
    Result := RepartirPropuestaSinTrazabilidad(aLotes, ACantidad, Date);
end;

procedure AgregarSkuManualDistribucion(AConexion: TUniConnection;
  AIdDocumento: Int64; const AEmpresa, AAlmacen, ASku: string;
  ACantidad: Double; const AUsuario: string);
var
  Consulta: TUniQuery;
  Propia: Boolean;
  Linea: TDocTrabajoLineaOrigen;
  Repos: TRepositoriosDocumentosTrabajo;
  Solicitado: Double;
begin
  if (ACantidad <= 0) or IsNan(ACantidad) or IsInfinite(ACantidad) then
    raise EArgumentException.Create(
      STextoLasUnidadesDebenSerPositivasDistribucionTiendas);
  if (Trim(AEmpresa) = '') or (Trim(AAlmacen) = '') or (Trim(ASku) = '') then
    raise EArgumentException.Create(
      STextoIndiqueEmpresaAlmacenYSkuDistribucionTiendas);
  Propia := not AConexion.InTransaction;
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := AConexion;
    if Propia then AConexion.StartTransaction;
    try
      Consulta.SQL.Text := 'SELECT ESTADO_DTR FROM fza_documentos_trabajo ' +
        'WHERE ID_DTR=:ID AND CODIGO_EMP_DTR=:EMP FOR UPDATE';
      Consulta.ParamByName('ID').AsLargeInt := AIdDocumento;
      Consulta.ParamByName('EMP').AsString := AEmpresa;
      Consulta.Open;
      if Consulta.IsEmpty or
         not SameText(Consulta.FieldByName('ESTADO_DTR').AsString,'CREADO') then
        raise EArgumentException.Create(
          STextoElDocumentoDebeEstarCreadoDistribucionTiendas);
      Consulta.Close;
      if EsDistribucionAlbaranCompra(Consulta, AIdDocumento) then
        raise EArgumentException.Create(
          SErrorDistribucionRecepcionSinAltasManuales);
      Consulta.SQL.Text := 'SELECT SK.CODIGO_ART_SKU, A.DESCRIPCION_ART, ' +
        '(SELECT COALESCE(SUM(S.CANTIDAD_STK),0) ' +
        ' FROM fza_articulos_stockactual S WHERE S.CODIGO_UNIDAD_STK=:SKU ' +
        ' AND S.CODIGO_ALM_STK=:ALM) AS STOCK ' +
        'FROM fza_articulos_skus SK JOIN fza_articulos A ' +
        'ON A.CODIGO_ART_ART=SK.CODIGO_ART_SKU ' +
        'WHERE SK.CODIGO_UNIDAD_SKU=:SKU AND A.ESACTIVO_ART=''S'' ' +
        'AND EXISTS (SELECT 1 FROM fza_almacenes AL ' +
        'WHERE AL.CODIGO_ALM_ALM=:ALM AND AL.CODIGO_EMP_ALM=:EMP ' +
        'AND AL.ESACTIVO_ALM=''S'')';
      Consulta.ParamByName('SKU').AsString := ASku;
      Consulta.ParamByName('ALM').AsString := AAlmacen;
      Consulta.ParamByName('EMP').AsString := AEmpresa;
      Consulta.Open;
      if Consulta.IsEmpty then
        raise EArgumentException.Create(
          STextoSkuOAlmacenNoDisponibleDistribucionTiendas);
      Linea := Default(TDocTrabajoLineaOrigen);
      Linea.CodigoArticulo := Consulta.FieldByName('CODIGO_ART_SKU').AsString;
      Linea.DescripcionArticulo :=
        Consulta.FieldByName('DESCRIPCION_ART').AsString;
      Linea.CodigoSku := ASku;
      Linea.CodigoAlmacen := AAlmacen;
      Linea.CantidadStock := Consulta.FieldByName('STOCK').AsFloat;
      Linea.Cantidad := ACantidad;
      Linea.Origen := 'MANUAL';
      Consulta.Close;
      Consulta.SQL.Text := 'SELECT COALESCE(SUM(CANTIDAD_DTL),0) AS CANT ' +
        'FROM fza_documentos_trabajo_lineas WHERE ID_DTR_DTL=:ID ' +
        'AND CODIGO_UNIDAD_DTL=:SKU AND CODIGO_ALM_DTL=:ALM';
      Consulta.ParamByName('ID').AsLargeInt := AIdDocumento;
      Consulta.ParamByName('SKU').AsString := ASku;
      Consulta.ParamByName('ALM').AsString := AAlmacen;
      Consulta.Open;
      Solicitado := Consulta.FieldByName('CANT').AsFloat;
      if ACantidad + Solicitado > Linea.CantidadStock + TOLERANCIA_CANTIDAD then
        raise EArgumentException.Create(
          STextoNoHayStockSuficienteParaElSkuDistribucionTiendas);
      Repos := CrearRepositoriosDocumentosTrabajo(AConexion);
      Repos.Lecturas.CompletarDatosArticulo(Linea);
      Repos.Escritura.InsertarLinea(AIdDocumento, Linea, AUsuario);
      if Propia then AConexion.Commit;
    except
      if Propia and AConexion.InTransaction then AConexion.Rollback;
      raise;
    end;
  finally Consulta.Free; end;
end;

function ClavePareja(const AOrigen, ADestino: string): string;
begin
  Result := AnsiUpperCase(Trim(AOrigen)) + SEPARADOR_CLAVE +
    AnsiUpperCase(Trim(ADestino));
end;

// ===========================================================================
//   SQL
// ===========================================================================

// Color, talla y orden de talla de un SKU. El color es el atributo 'CO';
// la talla, el resto de atributos. El orden sigue el criterio de la
// consulta de stock: artículo, conjunto del artículo y valor global.
function SqlAtributosSku(const ACampoSku, ACampoArticulo: string): string;
begin
  Result :=
    '       COALESCE((SELECT MIN(AVC.AV) ' +
    '                   FROM fza_atributos_sku SAC ' +
    '                   JOIN fza_atributos_valores AVC ' +
    '                     ON AVC.ID_AV = SAC.ID_AV_SA ' +
    '                  WHERE SAC.CODIGO_UNIDAD_SKU_SA = ' + ACampoSku +
    '                    AND AVC.ID_VA_AV = (SELECT ' +
    'EJ452.ID_ATB_VA FROM VI_VARIACIONES_EJES EJ452 WHERE ' +
    'EJ452.ID_VAR_VA = (SELECT SK452.CODIGO_VAR_SKU FROM ' +
    'fza_articulos_skus SK452 WHERE SK452.CODIGO_UNIDAD_SKU = ' +
    'SAC.CODIGO_UNIDAD_SKU_SA) AND EJ452.EJE_VA = ''F'')), '''') AS ' +
    'COLOR, ' +
    '       COALESCE((SELECT GROUP_CONCAT(AVT.AV ' +
    '                          ORDER BY AVT.ID_VA_AV SEPARATOR ''/'') ' +
    '                   FROM fza_atributos_sku SAT ' +
    '                   JOIN fza_atributos_valores AVT ' +
    '                     ON AVT.ID_AV = SAT.ID_AV_SA ' +
    '                  WHERE SAT.CODIGO_UNIDAD_SKU_SA = ' + ACampoSku +
    '                    AND AVT.ID_VA_AV = (SELECT ' +
    'EJ452.ID_ATB_VA FROM VI_VARIACIONES_EJES EJ452 WHERE ' +
    'EJ452.ID_VAR_VA = (SELECT SK452.CODIGO_VAR_SKU FROM ' +
    'fza_articulos_skus SK452 WHERE SK452.CODIGO_UNIDAD_SKU = ' +
    'SAT.CODIGO_UNIDAD_SKU_SA) AND EJ452.EJE_VA = ''P'')), '''') AS ' +
    'TALLA, ' +
    '       COALESCE((SELECT MIN(COALESCE(AAB.ORDEN_AAB, ' +
    '                                     ACD.ORDEN_ACD, ' +
    '                                     AVO.ORDEN_AV)) ' +
    '                   FROM fza_atributos_sku SAO ' +
    '                   JOIN fza_atributos_valores AVO ' +
    '                     ON AVO.ID_AV = SAO.ID_AV_SA ' +
    '                   LEFT JOIN fza_articulos_atributos_basicos AAB ' +
    '                     ON AAB.CODIGO_ART_AAB = ' + ACampoArticulo +
    '                    AND AAB.ID_AV_AAB = AVO.ID_AV ' +
    '                   LEFT JOIN fza_articulos_conjuntos_asign ACA ' +
    '                     ON ACA.CODIGO_ART_ACA = ' + ACampoArticulo +
    '                    AND ACA.ID_VA_ACA = AVO.ID_VA_AV ' +
    '                   LEFT JOIN fza_atributos_conjuntos_det ACD ' +
    '                     ON ACD.ID_AC_ACD = ACA.ID_AC_ACA ' +
    '                    AND ACD.ID_AV_ACD = AVO.ID_AV ' +
    '                  WHERE SAO.CODIGO_UNIDAD_SKU_SA = ' + ACampoSku +
    '                    AND AVO.ID_VA_AV = (SELECT ' +
    'EJ452.ID_ATB_VA FROM VI_VARIACIONES_EJES EJ452 WHERE ' +
    'EJ452.ID_VAR_VA = (SELECT SK452.CODIGO_VAR_SKU FROM ' +
    'fza_articulos_skus SK452 WHERE SK452.CODIGO_UNIDAD_SKU = ' +
    'SAO.CODIGO_UNIDAD_SKU_SA) AND EJ452.EJE_VA = ''P'')), 0) AS ' +
    'ORDEN_TALLA ';
end;

// Una fila por almacén y SKU. El almacén de la línea manda; si no lo
// lleva, el de la cabecera del documento. Las líneas sin SKU cerrado o sin
// unidades no se pueden repartir.
function SqlAsignacionesSegunDocumento(
  const AFiltro: string): string; forward;

function SqlUnidadesDocumentoDistribucion(
  ALimitarARecepcion: Boolean): string;
var
  FiltroRecepcion, Cantidad: string;
begin
  FiltroRecepcion := '';
  Cantidad := 'L.CANTIDAD';
  if ALimitarARecepcion then
  begin
    FiltroRecepcion := ' AND DTL.TIPO_DOCUMENTO_ORIGEN_DTL = ' +
      QuotedStr(TIPO_DOCUMENTO_ORIGEN_ALBARAN_COMPRA);
    Cantidad :=
      'GREATEST(0, L.CANTIDAD - COALESCE((SELECT SUM(' +
      ' A.CONFIRMADA + A.PENDIENTE) FROM (' +
      SqlAsignacionesSegunDocumento(SqlOtraDistribucionAlbaran) + ') A ' +
      ' WHERE A.ORIGEN = L.CODIGO_ALM ' +
      ' AND A.CODIGO_UNIDAD = L.CODIGO_UNIDAD), 0))';
  end;
  Result :=
    'SELECT L.CODIGO_ALM, L.CODIGO_ART, L.CODIGO_UNIDAD, ' +
    '       L.DESCRIPCION, ' + Cantidad + ' AS CANTIDAD, ' +
    SqlAtributosSku('L.CODIGO_UNIDAD', 'L.CODIGO_ART') +
    '  FROM (SELECT COALESCE(NULLIF(DTL.CODIGO_ALM_DTL, ''''), ' +
    '                        DTR.CODIGO_ALM_DTR, '''') AS CODIGO_ALM, ' +
    '               DTL.CODIGO_ART_DTL AS CODIGO_ART, ' +
    '               DTL.CODIGO_UNIDAD_DTL AS CODIGO_UNIDAD, ' +
    '               MAX(COALESCE(DTL.DESCRIPCION_ARTICULO_DTL, '''')) ' +
    '                 AS DESCRIPCION, ' +
    '               SUM(DTL.CANTIDAD_DTL) AS CANTIDAD ' +
    '          FROM fza_documentos_trabajo_lineas DTL ' +
    '          JOIN fza_documentos_trabajo DTR ' +
    '            ON DTR.ID_DTR = DTL.ID_DTR_DTL ' +
    '         WHERE DTL.ID_DTR_DTL = :ID_DTR ' +
    '           AND COALESCE(DTL.CODIGO_UNIDAD_DTL, '''') <> '''' ' +
    FiltroRecepcion +
    '         GROUP BY COALESCE(NULLIF(DTL.CODIGO_ALM_DTL, ''''), ' +
    '                           DTR.CODIGO_ALM_DTR, ''''), ' +
    '                  DTL.CODIGO_ART_DTL, DTL.CODIGO_UNIDAD_DTL ' +
    '        HAVING SUM(DTL.CANTIDAD_DTL) > 0) L ' +
    ' WHERE L.CODIGO_ALM <> '''' ' +
    ' ORDER BY L.CODIGO_ART, COLOR, ORDEN_TALLA, TALLA, L.CODIGO_ALM';
end;

// Solo una tienda puede ser destino: almacén activo de uso estándar. Los
// de taras, depósito o tránsito, nunca. El tipo vacío cuenta como estándar,
// que es el valor por omisión de la columna.
function CondicionSqlAlmacenAdmiteDestino: string;
begin
  Result :=
    '(ALM.ESACTIVO_ALM = ''S'' ' +
    ' AND COALESCE(NULLIF(TRIM(ALM.TIPO_USO_ALM), ''''), ''ESTANDAR'') ' +
    '     IN (''ESTANDAR'', ''ESTANDARD''))';
end;

// Las tiendas y, además, cualquier almacén que el documento use como
// origen o que ya figure como destino en sus propuestas, aunque no lo sea.
function SqlAlmacenesDistribucion: string;
begin
  Result :=
    'SELECT ALM.CODIGO_ALM_ALM, ' +
    '       COALESCE(ALM.NOMBRE_ALM_ALM, '''') AS NOMBRE_ALM_ALM, ' +
    '       COALESCE(ALM.ORDEN_ALM, 0) AS ORDEN_ALM, ' +
    '       COALESCE(ALM.ORDEN_DISTRIBUCION_ALM, 0) ' +
    '         AS ORDEN_DISTRIBUCION_ALM, ' +
    '       CASE WHEN ' + CondicionSqlAlmacenAdmiteDestino +
    '            THEN ''S'' ELSE ''N'' END AS ADMITE_DESTINO ' +
    '  FROM fza_almacenes ALM ' +
    ' WHERE ' + CondicionSqlAlmacenAdmiteDestino +
    '    OR EXISTS (SELECT 1 ' +
    '                 FROM fza_documentos_trabajo_lineas DTL ' +
    '                 JOIN fza_documentos_trabajo DTR ' +
    '                   ON DTR.ID_DTR = DTL.ID_DTR_DTL ' +
    '                WHERE DTL.ID_DTR_DTL = :ID_DTR ' +
    '                  AND COALESCE(NULLIF(DTL.CODIGO_ALM_DTL, ''''), ' +
    '                               DTR.CODIGO_ALM_DTR) = ' +
    '                      ALM.CODIGO_ALM_ALM) ' +
    '    OR EXISTS (SELECT 1 ' +
    '                 FROM fza_traspasos_propuestas PRO ' +
    '                WHERE PRO.ID_DTR_TRPRO = :ID_DTR ' +
    '                  AND PRO.CODIGO_ALM_DESTINO_TRPRO = ' +
    '                      ALM.CODIGO_ALM_ALM) ' +
    ' ORDER BY COALESCE(ALM.ORDEN_ALM, 0), ALM.CODIGO_ALM_ALM';
end;

function NombreParametroSku(AIndice: Integer): string;
begin
  Result := 'SKU' + IntToStr(AIndice);
end;

// La clave del stock empieza por el almacén: se entra por almacén y SKU
// (y en ese orden) para no recorrer la tabla entera. Con ANumeroSkus > 0
// solo se leen esos SKU del documento (:SKU0, :SKU1...).
function SqlStocksDistribucion(ANumeroSkus: Integer): string;
var
  i: Integer;
  sFiltro: string;
begin
  sFiltro := '';
  for i := 0 to ANumeroSkus - 1 do
  begin
    if i > 0 then
      sFiltro := sFiltro + ', ';
    sFiltro := sFiltro + ':' + NombreParametroSku(i);
  end;
  if sFiltro <> '' then
    sFiltro := ' AND DTL.CODIGO_UNIDAD_DTL IN (' + sFiltro + ') ';
  Result :=
    'SELECT STRAIGHT_JOIN STK.CODIGO_ALM_STK, STK.CODIGO_UNIDAD_STK, ' +
    '       SUM(STK.CANTIDAD_STK) AS CANTIDAD ' +
    '  FROM (SELECT DISTINCT DTL.CODIGO_UNIDAD_DTL AS CODIGO_UNIDAD ' +
    '          FROM fza_documentos_trabajo_lineas DTL ' +
    '         WHERE DTL.ID_DTR_DTL = :ID_DTR ' +
    '           AND DTL.CODIGO_UNIDAD_DTL <> '''' ' + sFiltro + ') D ' +
    ' CROSS JOIN fza_almacenes ALM ' +
    '  JOIN fza_articulos_stockactual STK ' +
    '    ON STK.CODIGO_ALM_STK = ALM.CODIGO_ALM_ALM ' +
    '   AND STK.CODIGO_UNIDAD_STK = D.CODIGO_UNIDAD ' +
    ' GROUP BY STK.CODIGO_ALM_STK, STK.CODIGO_UNIDAD_STK';
end;

// Lo trasladado cuenta por lo realmente traspasado; lo pendiente, por lo
// propuesto. Lo trasladado en parte sigue en marcha en caja: cuenta entero
// (o lo traspasado, si pasa de lo propuesto) y no se puede rebajar hasta
// que se dé por trasladado. Lo no aceptado no cuenta: sus unidades vuelven
// a estar por repartir.
function SqlAsignacionesSegunDocumento(const AFiltro: string): string;
begin
  Result :=
    'SELECT P.CODIGO_ALM_ORIGEN_TRPRO AS ORIGEN, ' +
    '       P.CODIGO_ALM_DESTINO_TRPRO AS DESTINO, ' +
    '       L.CODIGO_UNIDAD_TRPROLIN AS CODIGO_UNIDAD, ' +
    '       SUM(CASE WHEN P.ESTADO_TRPRO = ''TRASLADADO'' ' +
    '                THEN L.CANTIDAD_TRASPASADA_TRPROLIN ' +
    '                WHEN P.ESTADO_TRPRO = ''TRASLADADO PARCIAL'' ' +
    '                THEN GREATEST(L.CANTIDAD_TRPROLIN, ' +
    '                              L.CANTIDAD_TRASPASADA_TRPROLIN) ' +
    '                ELSE 0 END) AS CONFIRMADA, ' +
    '       SUM(CASE WHEN P.ESTADO_TRPRO = ''PENDIENTE'' ' +
    '                THEN L.CANTIDAD_TRPROLIN ' +
    '                ELSE 0 END) AS PENDIENTE ' +
    '  FROM fza_traspasos_propuestas P ' +
    '  JOIN fza_traspasos_propuestas_lineas L ' +
    '    ON L.ID_TRPRO_TRPROLIN = P.ID_TRPRO ' +
    ' WHERE (' + AFiltro + ') ' +
    '   AND P.ESTADO_TRPRO IN (''PENDIENTE'', ''TRASLADADO'', ' +
    '                          ''TRASLADADO PARCIAL'') ' +
    ' GROUP BY P.CODIGO_ALM_ORIGEN_TRPRO, P.CODIGO_ALM_DESTINO_TRPRO, ' +
    '          L.CODIGO_UNIDAD_TRPROLIN';
end;

function SqlAsignacionesDistribucion(AIncluirOtrosRepartos: Boolean): string;
var
  Filtro: string;
begin
  Filtro := 'P.ID_DTR_TRPRO = :ID_DTR';
  if AIncluirOtrosRepartos then
    Filtro := Filtro + ' OR ' + SqlOtraDistribucionAlbaran;
  Result := SqlAsignacionesSegunDocumento(Filtro);
end;

// Huella de las propuestas que ya no están pendientes: cuántas son, la
// última y cuándo se resolvió. Cambia en cuanto se traslada o se rechaza
// cualquiera.
function SqlFirmaPropuestasResueltas: string;
begin
  Result :=
    'SELECT CONCAT(COUNT(*), ''|'', COALESCE(MAX(P.ID_TRPRO), 0), ''|'', ' +
    '              COALESCE(DATE_FORMAT(' +
    '                MAX(P.INSTANTE_RESOLUCION_TRPRO), ' +
    '                ''%Y%m%d%H%i%s''), '''')) AS FIRMA ' +
    '  FROM fza_traspasos_propuestas P ' +
    ' WHERE P.ID_DTR_TRPRO = :ID_DTR ' +
    '   AND P.ESTADO_TRPRO <> ''PENDIENTE''';
end;

// El estado va en el predicado: si ya se trasladó o se rechazó, no cuadra
// ninguna fila. Una trasladada en parte no se puede deshacer: no aceptar
// lo que falta la da por trasladada con lo ya traspasado (el CASE lee el
// estado anterior a la asignación).
function SqlRechazarPropuestaTraspaso: string;
begin
  Result :=
    'UPDATE fza_traspasos_propuestas ' +
    '   SET ESTADO_TRPRO = CASE WHEN ESTADO_TRPRO = ''TRASLADADO PARCIAL'' ' +
    '                           THEN ''TRASLADADO'' ' +
    '                           ELSE ''NO ACEPTADO'' END, ' +
    '       MOTIVO_RECHAZO_TRPRO = :MOTIVO, ' +
    '       INSTANTE_RESOLUCION_TRPRO = NOW(), ' +
    '       USUARIO_RESOLUCION_TRPRO = :USUARIO, ' +
    '       USUARIO_MODIF = :USUARIO ' +
    ' WHERE ID_TRPRO = :ID_TRPRO ' +
    '   AND ESTADO_TRPRO IN (''PENDIENTE'', ''TRASLADADO PARCIAL'')';
end;

// Cero o negativo = sin número: el almacén no recibe traspasos desde la
// distribución. A un almacén que no es tienda no se le guarda número.
function SqlGuardarPrioridadAlmacen: string;
begin
  Result :=
    'UPDATE fza_almacenes ALM ' +
    '   SET ALM.ORDEN_DISTRIBUCION_ALM = ' +
    '         CASE WHEN :PRIORIDAD > 0 AND ' +
    CondicionSqlAlmacenAdmiteDestino +
    '              THEN :PRIORIDAD ELSE NULL END, ' +
    '       ALM.USUARIO_MODIF = :USUARIO ' +
    ' WHERE ALM.CODIGO_ALM_ALM = :ALMACEN';
end;

function SqlFaltaStockPropuesta: string;
begin
  Result :=
    '(P.ESTADO_TRPRO IN (''PENDIENTE'', ''TRASLADADO PARCIAL'') ' +
    'AND EXISTS (SELECT 1 FROM fza_traspasos_propuestas_lineas LP ' +
    '  WHERE LP.ID_TRPRO_TRPROLIN = P.ID_TRPRO ' +
    '  AND LP.CANTIDAD_TRPROLIN > LP.CANTIDAD_TRASPASADA_TRPROLIN ' +
    '  AND (SELECT SUM(GREATEST(L.CANTIDAD_TRPROLIN - ' +
    '                     L.CANTIDAD_TRASPASADA_TRPROLIN, 0)) ' +
    '       FROM fza_traspasos_propuestas R ' +
    '       JOIN fza_traspasos_propuestas_lineas L ' +
    '         ON L.ID_TRPRO_TRPROLIN = R.ID_TRPRO ' +
    '      WHERE R.CODIGO_ALM_ORIGEN_TRPRO = P.CODIGO_ALM_ORIGEN_TRPRO ' +
    '        AND R.ESTADO_TRPRO IN ' +
    '            (''PENDIENTE'', ''TRASLADADO PARCIAL'') ' +
    '        AND L.CODIGO_UNIDAD_TRPROLIN = LP.CODIGO_UNIDAD_TRPROLIN) > ' +
    '     GREATEST(0, COALESCE((SELECT SUM(S.CANTIDAD_STK) ' +
    '        FROM fza_articulos_stockactual S ' +
    '        WHERE S.CODIGO_ALM_STK = P.CODIGO_ALM_ORIGEN_TRPRO ' +
    '          AND S.CODIGO_UNIDAD_STK = LP.CODIGO_UNIDAD_TRPROLIN), 0))))';
end;

function SqlCabecerasPropuestasTraspaso(const AFiltro: string): string;
begin
  Result :=
    'SELECT P.ID_TRPRO, P.ID_DTR_TRPRO, ' +
    '       COALESCE(DTR.TITULO_DTR, '''') AS TITULO_DTR, ' +
    '       P.INSTANTE_PROPUESTA_TRPRO, P.ESTADO_TRPRO, ' +
    '       P.CODIGO_ALM_ORIGEN_TRPRO, ' +
    '       COALESCE(AO.NOMBRE_ALM_ALM, '''') AS NOMBRE_ORIGEN, ' +
    '       P.CODIGO_ALM_DESTINO_TRPRO, ' +
    '       COALESCE(AD.NOMBRE_ALM_ALM, '''') AS NOMBRE_DESTINO, ' +
    '       COALESCE(P.TIPO_DOC_TRPRO, '''') AS TIPO_DOC_TRPRO, ' +
    '       COALESCE(P.SERIE_DOC_TRPRO, '''') AS SERIE_DOC_TRPRO, ' +
    '       COALESCE(P.NUMERO_DOC_TRPRO, '''') AS NUMERO_DOC_TRPRO, ' +
    '       COALESCE(P.NUMERO_OPERACION_TRPRO, '''') ' +
    '         AS NUMERO_OPERACION_TRPRO, ' +
    '       COALESCE(P.MOTIVO_RECHAZO_TRPRO, '''') ' +
    '         AS MOTIVO_RECHAZO_TRPRO, ' +
            SqlFaltaStockPropuesta + ' AS FALTA_STOCK ' +
    '  FROM fza_traspasos_propuestas P ' +
    '  LEFT JOIN fza_documentos_trabajo DTR ' +
    '    ON DTR.ID_DTR = P.ID_DTR_TRPRO ' +
    '  LEFT JOIN fza_almacenes AO ' +
    '    ON AO.CODIGO_ALM_ALM = P.CODIGO_ALM_ORIGEN_TRPRO ' +
    '  LEFT JOIN fza_almacenes AD ' +
    '    ON AD.CODIGO_ALM_ALM = P.CODIGO_ALM_DESTINO_TRPRO ' +
    ' WHERE ' + AFiltro + ' ' +
    ' ORDER BY P.CODIGO_ALM_ORIGEN_TRPRO, P.CODIGO_ALM_DESTINO_TRPRO, ' +
    '          P.ID_TRPRO';
end;

function SqlLoteUnicoRecepcion(const AIdDocumento, AOrigen, ASku: string):
  string;
begin
  Result :=
    '(SELECT CASE WHEN COUNT(DISTINCT COALESCE(M.LOTE_MOV, '''')) = 1 ' +
    ' THEN NULLIF(MAX(M.LOTE_MOV), '''') END ' +
    ' FROM fza_movimientos_almacen M ' +
    ' WHERE M.TIPO_DOC_MOV = ''AC'' AND M.TIPO_MOV = ''E'' ' +
    '   AND M.ESACTIVO_MOV = ''S'' AND M.CANTIDAD_MOV > 0 ' +
    '   AND M.CODIGO_ALM_MOV = ' + AOrigen +
    '   AND M.CODIGO_UNIDAD_MOV = ' + ASku +
    '   AND EXISTS (SELECT 1 FROM fza_documentos_trabajo_lineas D ' +
    '     WHERE D.ID_DTR_DTL = ' + AIdDocumento +
    '       AND D.TIPO_DOCUMENTO_ORIGEN_DTL = ' +
    QuotedStr(TIPO_DOCUMENTO_ORIGEN_ALBARAN_COMPRA) +
    '       AND D.CODIGO_UNIDAD_DTL = M.CODIGO_UNIDAD_MOV ' +
    '       AND D.CODIGO_EMP_ORIGEN_DTL = M.CODIGO_EMP_MOV ' +
    '       AND D.SERIE_DOCUMENTO_ORIGEN_DTL = M.SERIE_DOC_MOV ' +
    '       AND D.NUMERO_DOCUMENTO_ORIGEN_DTL = M.NUMERO_DOC_MOV))';
end;

function SqlLineasPropuestasTraspaso(const AFiltro: string): string;
begin
  Result :=
    'SELECT L.ID_TRPRO_TRPROLIN, L.CODIGO_ART_TRPROLIN, ' +
    '       COALESCE(L.DESCRIPCION_ARTICULO_TRPROLIN, '''') ' +
    '         AS DESCRIPCION_ARTICULO_TRPROLIN, ' +
    '       L.CODIGO_UNIDAD_TRPROLIN, L.CANTIDAD_TRPROLIN, ' +
    '       L.CANTIDAD_TRASPASADA_TRPROLIN, ' +
    '       COALESCE(NULLIF(L.LOTE_TRPROLIN, ''''), ' +
    SqlLoteUnicoRecepcion('P.ID_DTR_TRPRO', 'P.CODIGO_ALM_ORIGEN_TRPRO',
      'L.CODIGO_UNIDAD_TRPROLIN') + ') AS LOTE, ' +
    SqlAtributosSku('L.CODIGO_UNIDAD_TRPROLIN', 'L.CODIGO_ART_TRPROLIN') +
    '  FROM fza_traspasos_propuestas_lineas L ' +
    '  JOIN fza_traspasos_propuestas P ' +
    '    ON P.ID_TRPRO = L.ID_TRPRO_TRPROLIN ' +
    ' WHERE ' + AFiltro + ' ' +
    ' ORDER BY L.ID_TRPRO_TRPROLIN, L.CODIGO_ART_TRPROLIN, COLOR, ' +
    '          ORDEN_TALLA, TALLA';
end;

function SqlTraspasosDePropuestas(const AFiltro: string): string;
begin
  Result :=
    'SELECT P.ID_TRPRO, O.TIPO_OPERACION_OPCAJA, ' +
    '       O.SERIE_FAC_OPCAJA, O.NUMERO_FAC_OPCAJA ' +
    '  FROM fza_traspasos_propuestas P ' +
    '  JOIN fza_caja_operaciones O ' +
    '    ON O.SERIE_REF_ORIGEN_OPCAJA = :REF_PROPUESTA ' +
    '   AND O.NUMERO_REF_ORIGEN_OPCAJA = CAST(P.ID_TRPRO AS CHAR) ' +
    '   AND O.CODIGO_ALM_OPCAJA = P.CODIGO_ALM_ORIGEN_TRPRO ' +
    '   AND O.CODIGO_ALM_CONTRA_OPCAJA = P.CODIGO_ALM_DESTINO_TRPRO ' +
    ' WHERE (' + AFiltro + ') AND O.ESTRASPASO_OPCAJA = ''S'' ' +
    '   AND O.TIPO_OPERACION_OPCAJA IN (''TR'', ''TA'', ''TP'') ' +
    '   AND COALESCE(O.NUMERO_FAC_OPCAJA, '''') <> '''' ' +
    ' GROUP BY P.ID_TRPRO, O.TIPO_OPERACION_OPCAJA, ' +
    '          O.SERIE_FAC_OPCAJA, O.NUMERO_FAC_OPCAJA ' +
    ' ORDER BY P.ID_TRPRO, MIN(O.ID_OPCAJA)';
end;

function SqlBloquearPropuestasPendientes: string;
begin
  Result :=
    'SELECT P.ID_TRPRO, P.CODIGO_ALM_ORIGEN_TRPRO, ' +
    '       P.CODIGO_ALM_DESTINO_TRPRO ' +
    '  FROM fza_traspasos_propuestas P ' +
    ' WHERE P.ID_DTR_TRPRO = :ID_DTR ' +
    '   AND P.ESTADO_TRPRO = ''PENDIENTE'' ' +
    ' ORDER BY P.ID_TRPRO ' +
    '   FOR UPDATE';
end;

function SqlInsertarPropuestaTraspaso: string;
begin
  Result :=
    'INSERT INTO fza_traspasos_propuestas (' +
    '  ID_DTR_TRPRO, INSTANTE_PROPUESTA_TRPRO, ESTADO_TRPRO, ' +
    '  CODIGO_ALM_ORIGEN_TRPRO, CODIGO_ALM_DESTINO_TRPRO, ' +
    '  INSTANTE_ALTA, USUARIO_ALTA, USUARIO_MODIF) ' +
    'VALUES (' +
    '  :ID_DTR, NOW(), ''PENDIENTE'', :ORIGEN, :DESTINO, ' +
    '  NOW(), :USUARIO, :USUARIO)';
end;

// El artículo y su descripción salen de las líneas del documento: si el
// SKU ya no está en él, no se inserta nada y el llamante lo detecta.
function SqlInsertarLineaPropuestaTraspaso: string;
begin
  Result :=
    'INSERT INTO fza_traspasos_propuestas_lineas (' +
    '  ID_TRPRO_TRPROLIN, CODIGO_UNIDAD_TRPROLIN, CODIGO_ART_TRPROLIN, ' +
    '  DESCRIPCION_ARTICULO_TRPROLIN, CANTIDAD_TRPROLIN, ' +
    '  CANTIDAD_TRASPASADA_TRPROLIN, LOTE_TRPROLIN, INSTANTE_ALTA, USUARIO_ALTA, ' +
    '  USUARIO_MODIF) ' +
    'SELECT :ID_TRPRO, MAX(DTL.CODIGO_UNIDAD_DTL), ' +
    '       MAX(DTL.CODIGO_ART_DTL), ' +
    '       MAX(DTL.DESCRIPCION_ARTICULO_DTL), :CANTIDAD, 0, ' +
    SqlLoteUnicoRecepcion(':ID_DTR', ':ORIGEN', ':CODIGO_UNIDAD') + ', NOW(), ' +
    '       :USUARIO, :USUARIO ' +
    '  FROM fza_documentos_trabajo_lineas DTL ' +
    ' WHERE DTL.ID_DTR_DTL = :ID_DTR ' +
    '   AND DTL.CODIGO_UNIDAD_DTL = :CODIGO_UNIDAD ' +
    'HAVING COUNT(*) > 0';
end;

function SqlBorrarLineasPropuestasPendientes: string;
begin
  Result :=
    'DELETE L ' +
    '  FROM fza_traspasos_propuestas_lineas L ' +
    '  JOIN fza_traspasos_propuestas P ' +
    '    ON P.ID_TRPRO = L.ID_TRPRO_TRPROLIN ' +
    ' WHERE P.ID_DTR_TRPRO = :ID_DTR ' +
    '   AND P.ESTADO_TRPRO = ''PENDIENTE''';
end;

function SqlBorrarPropuestasPendientesVacias: string;
begin
  Result :=
    'DELETE P ' +
    '  FROM fza_traspasos_propuestas P ' +
    ' WHERE P.ID_DTR_TRPRO = :ID_DTR ' +
    '   AND P.ESTADO_TRPRO = ''PENDIENTE'' ' +
    '   AND NOT EXISTS (SELECT 1 ' +
    '                     FROM fza_traspasos_propuestas_lineas L ' +
    '                    WHERE L.ID_TRPRO_TRPROLIN = P.ID_TRPRO)';
end;

// ===========================================================================
//   Repositorio
// ===========================================================================

function CrearRepositorioDistribucionTiendasUniDAC(
  AConexion: TUniConnection): IRepositorioDistribucionTiendas;
begin
  Result := TRepositorioDistribucionTiendasUniDAC.Create(AConexion);
end;

constructor TRepositorioDistribucionTiendasUniDAC.Create(
  AConexion: TUniConnection);
begin
  if AConexion = nil then
    raise EArgumentNilException.Create('AConexion');
  inherited Create;
  FConexion := AConexion;
end;

function TRepositorioDistribucionTiendasUniDAC.NuevaConsulta: TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  Result.Connection := FConexion;
end;

function TRepositorioDistribucionTiendasUniDAC.LeerTitulo(
  AConsulta: TUniQuery; AIdDocumento: Int64): string;
begin
  AConsulta.Close;
  AConsulta.SQL.Text :=
    'SELECT DTR.TITULO_DTR ' +
    '  FROM fza_documentos_trabajo DTR ' +
    ' WHERE DTR.ID_DTR = :ID_DTR';
  AConsulta.ParamByName('ID_DTR').AsLargeInt := AIdDocumento;
  AConsulta.Open;
  if AConsulta.IsEmpty then
    raise EArgumentException.CreateFmt(
      SErrorDocumentoDistribucionNoExiste, [AIdDocumento]);
  Result := AConsulta.FieldByName('TITULO_DTR').AsString;
  AConsulta.Close;
end;

function TRepositorioDistribucionTiendasUniDAC.LeerUnidades(
  AConsulta: TUniQuery;
  AIdDocumento: Int64; ALimitarARecepcion: Boolean):
  TUnidadesDocumentoDistribucion;
var
  Lista: TList<TUnidadDocumentoDistribucion>;
  Unidad: TUnidadDocumentoDistribucion;
begin
  Lista := TList<TUnidadDocumentoDistribucion>.Create;
  try
    AConsulta.Close;
    AConsulta.SQL.Text := SqlUnidadesDocumentoDistribucion(ALimitarARecepcion);
    AConsulta.ParamByName('ID_DTR').AsLargeInt := AIdDocumento;
    AConsulta.Open;
    while not AConsulta.Eof do
    begin
      Unidad.CodigoAlmacen := AConsulta.FieldByName('CODIGO_ALM').AsString;
      Unidad.CodigoArticulo :=
        AConsulta.FieldByName('CODIGO_ART').AsString;
      Unidad.DescripcionArticulo :=
        AConsulta.FieldByName('DESCRIPCION').AsString;
      Unidad.CodigoSku := AConsulta.FieldByName('CODIGO_UNIDAD').AsString;
      Unidad.Color := AConsulta.FieldByName('COLOR').AsString;
      Unidad.Talla := AConsulta.FieldByName('TALLA').AsString;
      Unidad.OrdenTalla := AConsulta.FieldByName('ORDEN_TALLA').AsInteger;
      Unidad.Cantidad := AConsulta.FieldByName('CANTIDAD').AsFloat;
      Lista.Add(Unidad);
      AConsulta.Next;
    end;
    AConsulta.Close;
    Result := Lista.ToArray;
  finally
    FreeAndNil(Lista);
  end;
end;

function TRepositorioDistribucionTiendasUniDAC.LeerAlmacenes(
  AConsulta: TUniQuery;
  AIdDocumento: Int64): TAlmacenesDistribucion;
var
  Lista: TList<TAlmacenDistribucion>;
  Almacen: TAlmacenDistribucion;
begin
  Lista := TList<TAlmacenDistribucion>.Create;
  try
    AConsulta.Close;
    AConsulta.SQL.Text := SqlAlmacenesDistribucion;
    AConsulta.ParamByName('ID_DTR').AsLargeInt := AIdDocumento;
    AConsulta.Open;
    while not AConsulta.Eof do
    begin
      Almacen.Codigo := AConsulta.FieldByName('CODIGO_ALM_ALM').AsString;
      Almacen.Nombre := AConsulta.FieldByName('NOMBRE_ALM_ALM').AsString;
      Almacen.Orden := AConsulta.FieldByName('ORDEN_ALM').AsInteger;
      Almacen.Prioridad :=
        AConsulta.FieldByName('ORDEN_DISTRIBUCION_ALM').AsInteger;
      Almacen.AdmiteDestino := SameText(
        AConsulta.FieldByName('ADMITE_DESTINO').AsString, 'S');
      Lista.Add(Almacen);
      AConsulta.Next;
    end;
    AConsulta.Close;
    Result := Lista.ToArray;
  finally
    FreeAndNil(Lista);
  end;
end;

function TRepositorioDistribucionTiendasUniDAC.LeerStocks(
  AIdDocumento: Int64;
  const ASkus: TArray<string>): TStocksDistribucion;
var
  oConsulta: TUniQuery;
begin
  oConsulta := NuevaConsulta;
  try
    Result := LeerStocksConsulta(oConsulta, AIdDocumento, ASkus);
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioDistribucionTiendasUniDAC.LeerStocksConsulta(
  AConsulta: TUniQuery;
  AIdDocumento: Int64;
  const ASkus: TArray<string>): TStocksDistribucion;
var
  Lista: TList<TStockDistribucion>;
  Stock: TStockDistribucion;
  i: Integer;
begin
  Lista := TList<TStockDistribucion>.Create;
  try
    AConsulta.Close;
    AConsulta.SQL.Text := SqlStocksDistribucion(Length(ASkus));
    AConsulta.ParamByName('ID_DTR').AsLargeInt := AIdDocumento;
    for i := 0 to High(ASkus) do
      AConsulta.ParamByName(NombreParametroSku(i)).AsString :=
        Trim(ASkus[i]);
    AConsulta.Open;
    while not AConsulta.Eof do
    begin
      Stock.CodigoAlmacen :=
        AConsulta.FieldByName('CODIGO_ALM_STK').AsString;
      Stock.CodigoSku := AConsulta.FieldByName('CODIGO_UNIDAD_STK').AsString;
      Stock.Cantidad := AConsulta.FieldByName('CANTIDAD').AsFloat;
      Lista.Add(Stock);
      AConsulta.Next;
    end;
    AConsulta.Close;
    Result := Lista.ToArray;
  finally
    FreeAndNil(Lista);
  end;
end;

function TRepositorioDistribucionTiendasUniDAC.LeerAsignaciones(
  AConsulta: TUniQuery;
  AIdDocumento: Int64): TAsignacionesDistribucion;
var
  Lista: TList<TAsignacionDistribucion>;
  Asignacion: TAsignacionDistribucion;
begin
  Lista := TList<TAsignacionDistribucion>.Create;
  try
    AConsulta.Close;
    AConsulta.SQL.Text := SqlAsignacionesDistribucion;
    AConsulta.ParamByName('ID_DTR').AsLargeInt := AIdDocumento;
    AConsulta.Open;
    while not AConsulta.Eof do
    begin
      Asignacion.AlmacenOrigen := AConsulta.FieldByName('ORIGEN').AsString;
      Asignacion.AlmacenDestino :=
        AConsulta.FieldByName('DESTINO').AsString;
      Asignacion.CodigoSku :=
        AConsulta.FieldByName('CODIGO_UNIDAD').AsString;
      Asignacion.CantidadConfirmada :=
        AConsulta.FieldByName('CONFIRMADA').AsFloat;
      Asignacion.CantidadPendiente :=
        AConsulta.FieldByName('PENDIENTE').AsFloat;
      Lista.Add(Asignacion);
      AConsulta.Next;
    end;
    AConsulta.Close;
    Result := Lista.ToArray;
  finally
    FreeAndNil(Lista);
  end;
end;

function TRepositorioDistribucionTiendasUniDAC.CargarDocumento(
  AIdDocumento: Int64): TDocumentoDistribucion;
var
  oConsulta: TUniQuery;
begin
  Result := Default(TDocumentoDistribucion);
  oConsulta := NuevaConsulta;
  try
    Result.IdDocumento := AIdDocumento;
    Result.Titulo := LeerTitulo(oConsulta, AIdDocumento);
    Result.LimitarARecepcion := EsDistribucionAlbaranCompra(
      oConsulta, AIdDocumento);
    Result.Unidades := LeerUnidades(oConsulta, AIdDocumento,
      Result.LimitarARecepcion);
    Result.Almacenes := LeerAlmacenes(oConsulta, AIdDocumento);
    Result.Stocks := LeerStocksConsulta(oConsulta, AIdDocumento, nil);
    // La firma va antes que las asignaciones: si alguien resuelve una
    // propuesta entre las dos lecturas, el guardado posterior se rechaza.
    Result.FirmaResueltas := LeerFirmaResueltas(oConsulta, AIdDocumento);
    Result.Asignaciones := LeerAsignaciones(oConsulta, AIdDocumento);
  finally
    FreeAndNil(oConsulta);
  end;
end;

// ===========================================================================
//   Propuestas: lectura
// ===========================================================================

procedure TRepositorioDistribucionTiendasUniDAC.LeerLineasPropuestas(
  AConsulta: TUniQuery;
  const AFiltro, AParametro: string;
  const AValor: Variant;
  var APropuestas: TPropuestasTraspaso);
var
  Indices: TDictionary<Int64, Integer>;
  Linea: TLineaPropuestaTraspaso;
  i, iPropuesta, iNueva: Integer;
begin
  Indices := TDictionary<Int64, Integer>.Create;
  try
    for i := 0 to High(APropuestas) do
      Indices.AddOrSetValue(APropuestas[i].IdPropuesta, i);
    AConsulta.Close;
    AConsulta.SQL.Text := SqlLineasPropuestasTraspaso(AFiltro);
    AConsulta.ParamByName(AParametro).Value := AValor;
    AConsulta.Open;
    while not AConsulta.Eof do
    begin
      if Indices.TryGetValue(
           AConsulta.FieldByName('ID_TRPRO_TRPROLIN').AsLargeInt,
           iPropuesta) then
      begin
        Linea.CodigoArticulo :=
          AConsulta.FieldByName('CODIGO_ART_TRPROLIN').AsString;
        Linea.DescripcionArticulo := AConsulta.FieldByName(
          'DESCRIPCION_ARTICULO_TRPROLIN').AsString;
        Linea.CodigoSku :=
          AConsulta.FieldByName('CODIGO_UNIDAD_TRPROLIN').AsString;
        Linea.Lote := AConsulta.FieldByName('LOTE').AsString;
        Linea.Color := AConsulta.FieldByName('COLOR').AsString;
        Linea.Talla := AConsulta.FieldByName('TALLA').AsString;
        Linea.OrdenTalla :=
          AConsulta.FieldByName('ORDEN_TALLA').AsInteger;
        Linea.Cantidad :=
          AConsulta.FieldByName('CANTIDAD_TRPROLIN').AsFloat;
        Linea.CantidadTraspasada := AConsulta.FieldByName(
          'CANTIDAD_TRASPASADA_TRPROLIN').AsFloat;
        iNueva := Length(APropuestas[iPropuesta].Lineas);
        SetLength(APropuestas[iPropuesta].Lineas, iNueva + 1);
        APropuestas[iPropuesta].Lineas[iNueva] := Linea;
      end;
      AConsulta.Next;
    end;
    AConsulta.Close;
  finally
    FreeAndNil(Indices);
  end;
end;

procedure TRepositorioDistribucionTiendasUniDAC.LeerTraspasosDePropuestas(
  AConsulta: TUniQuery; const AFiltro, AParametro: string;
  const AValor: Variant; var APropuestas: TPropuestasTraspaso);
var
  Indices: TDictionary<Int64, Integer>;
  Documento: TDocumentoTraspasoPropuesta;
  i, Indice: Integer;
begin
  Indices := TDictionary<Int64, Integer>.Create;
  try
    for i := 0 to High(APropuestas) do
      Indices.Add(APropuestas[i].IdPropuesta, i);
    AConsulta.Close;
    AConsulta.SQL.Text := SqlTraspasosDePropuestas(AFiltro);
    AConsulta.ParamByName(AParametro).Value := AValor;
    AConsulta.ParamByName('REF_PROPUESTA').AsString :=
      SERIE_REFERENCIA_PROPUESTA_TRASPASO;
    AConsulta.Open;
    while not AConsulta.Eof do
    begin
      if Indices.TryGetValue(AConsulta.FieldByName('ID_TRPRO').AsLargeInt,
        Indice) then
      begin
        Documento.Tipo :=
          AConsulta.FieldByName('TIPO_OPERACION_OPCAJA').AsString;
        Documento.Serie := AConsulta.FieldByName('SERIE_FAC_OPCAJA').AsString;
        Documento.Numero := AConsulta.FieldByName('NUMERO_FAC_OPCAJA').AsString;
        APropuestas[Indice].Traspasos :=
          APropuestas[Indice].Traspasos + [Documento];
      end;
      AConsulta.Next;
    end;
    AConsulta.Close;
  finally
    Indices.Free;
  end;
end;

function TRepositorioDistribucionTiendasUniDAC.LeerPropuestas(
  const AFiltro, AParametro: string;
  const AValor: Variant): TPropuestasTraspaso;
var
  oConsulta: TUniQuery;
  Lista: TList<TPropuestaTraspaso>;
  Propuesta: TPropuestaTraspaso;
begin
  oConsulta := NuevaConsulta;
  Lista := TList<TPropuestaTraspaso>.Create;
  try
    oConsulta.SQL.Text := SqlCabecerasPropuestasTraspaso(AFiltro);
    oConsulta.ParamByName(AParametro).Value := AValor;
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      Propuesta := Default(TPropuestaTraspaso);
      Propuesta.IdPropuesta :=
        oConsulta.FieldByName('ID_TRPRO').AsLargeInt;
      Propuesta.IdDocumento :=
        oConsulta.FieldByName('ID_DTR_TRPRO').AsLargeInt;
      Propuesta.TituloDocumento :=
        oConsulta.FieldByName('TITULO_DTR').AsString;
      Propuesta.Instante :=
        oConsulta.FieldByName('INSTANTE_PROPUESTA_TRPRO').AsDateTime;
      Propuesta.Estado := oConsulta.FieldByName('ESTADO_TRPRO').AsString;
      Propuesta.AlmacenOrigen :=
        oConsulta.FieldByName('CODIGO_ALM_ORIGEN_TRPRO').AsString;
      Propuesta.NombreAlmacenOrigen :=
        oConsulta.FieldByName('NOMBRE_ORIGEN').AsString;
      Propuesta.AlmacenDestino :=
        oConsulta.FieldByName('CODIGO_ALM_DESTINO_TRPRO').AsString;
      Propuesta.NombreAlmacenDestino :=
        oConsulta.FieldByName('NOMBRE_DESTINO').AsString;
      Propuesta.TipoDocumento :=
        oConsulta.FieldByName('TIPO_DOC_TRPRO').AsString;
      Propuesta.SerieDocumento :=
        oConsulta.FieldByName('SERIE_DOC_TRPRO').AsString;
      Propuesta.NumeroDocumento :=
        oConsulta.FieldByName('NUMERO_DOC_TRPRO').AsString;
      Propuesta.NumeroOperacion :=
        oConsulta.FieldByName('NUMERO_OPERACION_TRPRO').AsString;
      Propuesta.MotivoRechazo :=
        oConsulta.FieldByName('MOTIVO_RECHAZO_TRPRO').AsString;
      Propuesta.FaltaStock := oConsulta.FieldByName('FALTA_STOCK').AsInteger <> 0;
      Lista.Add(Propuesta);
      oConsulta.Next;
    end;
    Result := Lista.ToArray;
    if Length(Result) > 0 then
    begin
      LeerLineasPropuestas(oConsulta, AFiltro, AParametro, AValor, Result);
      LeerTraspasosDePropuestas(oConsulta, AFiltro, AParametro, AValor, Result);
    end;
  finally
    FreeAndNil(Lista);
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioDistribucionTiendasUniDAC.ListarPropuestasDocumento(
  AIdDocumento: Int64): TPropuestasTraspaso;
begin
  Result := LeerPropuestas(
    FILTRO_PROPUESTAS_DOCUMENTO, 'ID_DTR', AIdDocumento);
end;

function TRepositorioDistribucionTiendasUniDAC.
  ListarPropuestasPendientesOrigen(
  const AAlmacenOrigen: string): TPropuestasTraspaso;
begin
  Result := LeerPropuestas(
    FILTRO_PROPUESTAS_PENDIENTES_ORIGEN, 'ORIGEN', AAlmacenOrigen);
end;

function TRepositorioDistribucionTiendasUniDAC.LeerPropuesta(
  AIdPropuesta: Int64): TPropuestaTraspaso;
var
  Propuestas: TPropuestasTraspaso;
begin
  Propuestas := LeerPropuestas(
    FILTRO_PROPUESTA_POR_ID, 'ID_TRPRO', AIdPropuesta);
  if Length(Propuestas) = 0 then
    raise EArgumentException.CreateFmt(
      SErrorPropuestaTraspasoNoExiste, [AIdPropuesta]);
  Result := Propuestas[0];
end;

// ===========================================================================
//   Propuestas: escritura
// ===========================================================================

function TRepositorioDistribucionTiendasUniDAC.LeerFirmaResueltas(
  AConsulta: TUniQuery; AIdDocumento: Int64): string;
begin
  AConsulta.Close;
  AConsulta.SQL.Text := SqlFirmaPropuestasResueltas;
  AConsulta.ParamByName('ID_DTR').AsLargeInt := AIdDocumento;
  AConsulta.Open;
  Result := AConsulta.FieldByName('FIRMA').AsString;
  AConsulta.Close;
end;

procedure TRepositorioDistribucionTiendasUniDAC.CargarPropuestasPendientes(
  AConsulta: TUniQuery;
  AIdDocumento: Int64;
  APendientes: TDictionary<string, Int64>);
begin
  AConsulta.Close;
  AConsulta.SQL.Text := SqlBloquearPropuestasPendientes;
  AConsulta.ParamByName('ID_DTR').AsLargeInt := AIdDocumento;
  AConsulta.Open;
  while not AConsulta.Eof do
  begin
    // Si hubiera más de una pendiente para la pareja, vale la primera.
    if not APendientes.ContainsKey(ClavePareja(
         AConsulta.FieldByName('CODIGO_ALM_ORIGEN_TRPRO').AsString,
         AConsulta.FieldByName('CODIGO_ALM_DESTINO_TRPRO').AsString)) then
      APendientes.Add(
        ClavePareja(
          AConsulta.FieldByName('CODIGO_ALM_ORIGEN_TRPRO').AsString,
          AConsulta.FieldByName('CODIGO_ALM_DESTINO_TRPRO').AsString),
        AConsulta.FieldByName('ID_TRPRO').AsLargeInt);
    AConsulta.Next;
  end;
  AConsulta.Close;
end;

function TRepositorioDistribucionTiendasUniDAC.AsegurarPropuestaPendiente(
  AConsulta: TUniQuery;
  AIdDocumento: Int64;
  const AAsignacion: TAsignacionDistribucion;
  const AUsuario: string;
  APendientes: TDictionary<string, Int64>): Int64;
var
  sClave: string;
begin
  sClave := ClavePareja(
    AAsignacion.AlmacenOrigen, AAsignacion.AlmacenDestino);
  if not APendientes.TryGetValue(sClave, Result) then
  begin
    AConsulta.Close;
    AConsulta.SQL.Text := SqlInsertarPropuestaTraspaso;
    AConsulta.ParamByName('ID_DTR').AsLargeInt := AIdDocumento;
    AConsulta.ParamByName('ORIGEN').AsString :=
      Trim(AAsignacion.AlmacenOrigen);
    AConsulta.ParamByName('DESTINO').AsString :=
      Trim(AAsignacion.AlmacenDestino);
    AConsulta.ParamByName('USUARIO').AsString := AUsuario;
    AConsulta.Execute;
    AConsulta.SQL.Text := 'SELECT LAST_INSERT_ID() AS ID_TRPRO';
    AConsulta.Open;
    Result := AConsulta.FieldByName('ID_TRPRO').AsLargeInt;
    AConsulta.Close;
    APendientes.Add(sClave, Result);
  end;
end;

procedure TRepositorioDistribucionTiendasUniDAC.InsertarLinea(
  AConsulta: TUniQuery;
  AIdDocumento, AIdPropuesta: Int64;
  const AAsignacion: TAsignacionDistribucion;
  const AUsuario: string);
begin
  AConsulta.Close;
  AConsulta.SQL.Text := SqlInsertarLineaPropuestaTraspaso;
  AConsulta.ParamByName('ID_TRPRO').AsLargeInt := AIdPropuesta;
  AConsulta.ParamByName('ID_DTR').AsLargeInt := AIdDocumento;
  AConsulta.ParamByName('CODIGO_UNIDAD').AsString :=
    Trim(AAsignacion.CodigoSku);
  AConsulta.ParamByName('ORIGEN').AsString := AAsignacion.AlmacenOrigen;
  AConsulta.ParamByName('CANTIDAD').AsFloat :=
    AAsignacion.CantidadPendiente;
  AConsulta.ParamByName('USUARIO').AsString := AUsuario;
  AConsulta.Execute;
  if AConsulta.RowsAffected <> 1 then
    raise EInvalidOpException.CreateFmt(
      SErrorSkuDistribucionFueraDocumento, [AAsignacion.CodigoSku]);
end;

// Las líneas de las propuestas pendientes se rehacen enteras: son pocas y
// así lo guardado es exactamente lo que se ve en el cuadrante.
procedure TRepositorioDistribucionTiendasUniDAC.SincronizarPropuestas(
  AConsulta: TUniQuery;
  AIdDocumento: Int64;
  const AFirmaResueltas: string;
  const AAsignaciones: TAsignacionesDistribucion;
  const AUsuario: string);
var
  Pendientes: TDictionary<string, Int64>;
  i: Integer;
begin
  Pendientes := TDictionary<string, Int64>.Create;
  try
    // Con las pendientes ya bloqueadas, nadie puede resolver otra hasta
    // que esta transacción termine.
    CargarPropuestasPendientes(AConsulta, AIdDocumento, Pendientes);
    if LeerFirmaResueltas(AConsulta, AIdDocumento) <> AFirmaResueltas then
      raise EDistribucionTiendasDesactualizada.Create(
        SErrorDistribucionTiendasDesactualizada);
    AConsulta.Close;
    AConsulta.SQL.Text := SqlBorrarLineasPropuestasPendientes;
    AConsulta.ParamByName('ID_DTR').AsLargeInt := AIdDocumento;
    AConsulta.Execute;
    for i := 0 to High(AAsignaciones) do
    begin
      if AAsignaciones[i].CantidadPendiente > TOLERANCIA_CANTIDAD then
        InsertarLinea(
          AConsulta,
          AIdDocumento,
          AsegurarPropuestaPendiente(
            AConsulta, AIdDocumento, AAsignaciones[i], AUsuario,
            Pendientes),
          AAsignaciones[i],
          AUsuario);
    end;
    AConsulta.Close;
    AConsulta.SQL.Text := SqlBorrarPropuestasPendientesVacias;
    AConsulta.ParamByName('ID_DTR').AsLargeInt := AIdDocumento;
    AConsulta.Execute;
  finally
    FreeAndNil(Pendientes);
  end;
end;

procedure ExigirRepartoDentroDelDocumento(AConsulta: TUniQuery;
  AIdDocumento: Int64);
var
  EsRecepcion: Boolean;
  Filtro, Mensaje: string;
begin
  EsRecepcion := EsDistribucionAlbaranCompra(AConsulta, AIdDocumento);
  Filtro := '';
  Mensaje := SErrorDistribucionSuperaDocumento;
  if EsRecepcion then
  begin
    Filtro := ' AND L.TIPO_DOCUMENTO_ORIGEN_DTL = :TIPO ';
    Mensaje := SErrorDistribucionSuperaRecepcion;
  end;
  AConsulta.SQL.Text := 'SELECT R.ORIGEN, R.CODIGO_UNIDAD FROM (' +
    SqlAsignacionesDistribucion(EsRecepcion) + ') R ' +
    'GROUP BY R.ORIGEN, R.CODIGO_UNIDAD ' +
    'HAVING SUM(R.PENDIENTE) > 0 AND ' +
    'SUM(R.CONFIRMADA + R.PENDIENTE) > COALESCE((' +
    ' SELECT SUM(L.CANTIDAD_DTL) FROM fza_documentos_trabajo_lineas L ' +
    ' JOIN fza_documentos_trabajo D ON D.ID_DTR = L.ID_DTR_DTL ' +
    ' WHERE L.ID_DTR_DTL = :ID_DTR ' + Filtro +
    '   AND L.CODIGO_UNIDAD_DTL = R.CODIGO_UNIDAD ' +
    '   AND COALESCE(NULLIF(L.CODIGO_ALM_DTL, ''''), D.CODIGO_ALM_DTR) = ' +
    '       R.ORIGEN), 0) + 0.000001 ' +
    'LIMIT 1';
  AConsulta.ParamByName('ID_DTR').AsLargeInt := AIdDocumento;
  if EsRecepcion then
    AConsulta.ParamByName('TIPO').AsString :=
      TIPO_DOCUMENTO_ORIGEN_ALBARAN_COMPRA;
  AConsulta.Open;
  if not AConsulta.IsEmpty then
    raise EDistribucionTiendasFueraRecepcion.CreateFmt(
      Mensaje, [
        AConsulta.FieldByName('CODIGO_UNIDAD').AsString,
        AConsulta.FieldByName('ORIGEN').AsString]);
  AConsulta.Close;
end;

procedure TRepositorioDistribucionTiendasUniDAC.GuardarPropuestas(
  AIdDocumento: Int64;
  const AFirmaResueltas: string;
  const AAsignaciones: TAsignacionesDistribucion;
  const AUsuario: string);
var
  oConsulta: TUniQuery;
  bTransaccionPropia: Boolean;
begin
  oConsulta := NuevaConsulta;
  try
    bTransaccionPropia := not FConexion.InTransaction;
    if bTransaccionPropia then
      FConexion.StartTransaction;
    try
      // Confirmación, edición y reparto toman primero la misma cabecera.
      oConsulta.SQL.Text := 'SELECT ESTADO_DTR FROM fza_documentos_trabajo ' +
        'WHERE ID_DTR = :ID FOR UPDATE';
      oConsulta.ParamByName('ID').AsLargeInt := AIdDocumento;
      oConsulta.Open;
      if oConsulta.IsEmpty or
         EsDocumentoTrabajoArchivado(oConsulta.Fields[0].AsString) then
        raise EDistribucionTiendasDesactualizada.Create(
          SErrorDistribucionTiendasDesactualizada);
      oConsulta.Close;
      // Serializar dos documentos distintos de la misma recepción antes
      // de leer las propuestas y comprobar el límite global.
      oConsulta.SQL.Text :=
        'SELECT C.NUMERO_ALBC FROM fza_documentos_trabajo_lineas L ' +
        'JOIN fza_albaranes_compra C ON C.CODIGO_EMP_ALBC = ' +
        'L.CODIGO_EMP_ORIGEN_DTL AND C.SERIE_ALBC = ' +
        'L.SERIE_DOCUMENTO_ORIGEN_DTL AND C.NUMERO_ALBC = ' +
        'L.NUMERO_DOCUMENTO_ORIGEN_DTL ' +
        'WHERE L.ID_DTR_DTL = :ID AND L.TIPO_DOCUMENTO_ORIGEN_DTL = :TIPO ' +
        'FOR UPDATE';
      oConsulta.ParamByName('ID').AsLargeInt := AIdDocumento;
      oConsulta.ParamByName('TIPO').AsString :=
        TIPO_DOCUMENTO_ORIGEN_ALBARAN_COMPRA;
      oConsulta.Open;
      oConsulta.Close;
      SincronizarPropuestas(
        oConsulta, AIdDocumento, AFirmaResueltas, AAsignaciones, AUsuario);
      ExigirRepartoDentroDelDocumento(oConsulta, AIdDocumento);
      if bTransaccionPropia then
        FConexion.Commit;
    except
      if bTransaccionPropia then
        FConexion.Rollback;
      raise;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioDistribucionTiendasUniDAC.RechazarPropuesta(
  AIdPropuesta: Int64;
  const AMotivo, AUsuario: string): Boolean;
var
  oConsulta: TUniQuery;
begin
  oConsulta := NuevaConsulta;
  try
    oConsulta.SQL.Text := SqlRechazarPropuestaTraspaso;
    oConsulta.ParamByName('MOTIVO').AsString := Copy(Trim(AMotivo), 1, 255);
    oConsulta.ParamByName('USUARIO').AsString := AUsuario;
    oConsulta.ParamByName('ID_TRPRO').AsLargeInt := AIdPropuesta;
    oConsulta.Execute;
    Result := oConsulta.RowsAffected = 1;
  finally
    FreeAndNil(oConsulta);
  end;
end;

procedure TRepositorioDistribucionTiendasUniDAC.GuardarPrioridadesAlmacenes(
  const APrioridades: TPrioridadesAlmacenDistribucion;
  const AUsuario: string);
var
  oConsulta: TUniQuery;
  bTransaccionPropia: Boolean;
  i: Integer;
begin
  oConsulta := NuevaConsulta;
  try
    bTransaccionPropia := not FConexion.InTransaction;
    if bTransaccionPropia then
      FConexion.StartTransaction;
    try
      oConsulta.SQL.Text := SqlGuardarPrioridadAlmacen;
      for i := 0 to High(APrioridades) do
      begin
        oConsulta.ParamByName('PRIORIDAD').AsInteger :=
          APrioridades[i].Prioridad;
        oConsulta.ParamByName('USUARIO').AsString := AUsuario;
        oConsulta.ParamByName('ALMACEN').AsString :=
          Trim(APrioridades[i].CodigoAlmacen);
        oConsulta.Execute;
      end;
      if bTransaccionPropia then
        FConexion.Commit;
    except
      if bTransaccionPropia then
        FConexion.Rollback;
      raise;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

// Sin documento solo cuadran las tiendas: los almacenes que admiten ser
// destino.
function TRepositorioDistribucionTiendasUniDAC.ListarAlmacenesDestino:
  TAlmacenesDistribucion;
var
  oConsulta: TUniQuery;
begin
  oConsulta := NuevaConsulta;
  try
    Result := LeerAlmacenes(oConsulta, 0);
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioDistribucionTiendasUniDAC.EliminarPropuestaPendiente(
  AIdPropuesta: Int64): Boolean;
var
  oConsulta: TUniQuery;
  bTransaccionPropia: Boolean;
begin
  oConsulta := NuevaConsulta;
  try
    bTransaccionPropia := not FConexion.InTransaction;
    if bTransaccionPropia then
      FConexion.StartTransaction;
    try
      // La cabecera se borra primero y con el estado en el predicado: si
      // entre tanto se confirmó, no se toca nada.
      oConsulta.SQL.Text :=
        'DELETE FROM fza_traspasos_propuestas ' +
        ' WHERE ID_TRPRO = :ID_TRPRO ' +
        '   AND ESTADO_TRPRO = ''PENDIENTE''';
      oConsulta.ParamByName('ID_TRPRO').AsLargeInt := AIdPropuesta;
      oConsulta.Execute;
      Result := oConsulta.RowsAffected = 1;
      if Result then
      begin
        oConsulta.SQL.Text :=
          'DELETE FROM fza_traspasos_propuestas_lineas ' +
          ' WHERE ID_TRPRO_TRPROLIN = :ID_TRPRO';
        oConsulta.ParamByName('ID_TRPRO').AsLargeInt := AIdPropuesta;
        oConsulta.Execute;
      end;
      if bTransaccionPropia then
        FConexion.Commit;
    except
      if bTransaccionPropia then
        FConexion.Rollback;
      raise;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

end.
