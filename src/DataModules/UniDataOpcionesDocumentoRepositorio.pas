{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataOpcionesDocumentoRepositorio                           }
{    Tipo:       Adaptador UniDAC                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       28/09/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Datos maestros del diálogo común de creación de documentos: empresas,     }
{    almacenes activos de una empresa, series de una empresa y tipo            }
{    (Empresas > Series vigentes más contadores activos), serie propia de      }
{    un almacén y formas de pago activas.                                      }
{******************************************************************************}
unit UniDataOpcionesDocumentoRepositorio;

interface

uses
  Uni, inLibOpcionesDocumentoIntf;

function CrearLectorOpcionesDocumentoUniDAC(
  AConexion: TUniConnection): ILectorOpcionesDocumento;

function ListarSeriesEmisionCaja(AConexion: TUniConnection;
  const AEmpresa, AAlmacen, ASubtipo: string;
  AFecha: TDateTime): TArray<string>;

implementation

uses
  System.SysUtils, System.StrUtils, System.DateUtils,
  System.Generics.Collections, Data.DB, inLibSerieTokenizada,
  UniDataFacturasRepositorio;

function ListarSeriesEmisionCaja(AConexion: TUniConnection;
  const AEmpresa, AAlmacen, ASubtipo: string;
  AFecha: TDateTime): TArray<string>;
var
  oConsulta: TUniQuery;
  iEjercicio: Integer;
  sSerie, sPlantilla: string;
  bSerieDeOtroEjercicio: Boolean;
begin
  Result := nil;
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := AConexion;
    oConsulta.SQL.Text :=
      'SELECT S.EMPSER, S.SERIE_TOKENIZADA_EMPSER, ' +
      '       E.ESTOKENS_CALENDARIO_NATURAL_EMP ' +
      'FROM fza_empresas_series S JOIN fza_empresas E ' +
      'ON E.CODIGO_EMP_EMP = S.CODIGO_EMP_EMPSER ' +
      'WHERE S.CODIGO_EMP_EMPSER = :EMP AND S.TIPO_DOC_EMPSER = ''FC'' ' +
      'AND S.SUBTIPO_EMPSER = :SUB ' +
      'AND COALESCE(S.CODIGO_ALM_EMPSER, '''') IN ('''', :ALM) ' +
      'AND (S.FECHA_DESDE_EMPSER IS NULL OR S.FECHA_DESDE_EMPSER <= :FECHA) ' +
      'AND (S.FECHA_HASTA_EMPSER IS NULL OR S.FECHA_HASTA_EMPSER >= :FECHA) ' +
      'ORDER BY COALESCE(S.CODIGO_ALM_EMPSER, '''') <> '''' DESC, ' +
      'S.ESDEFECTO_EMPSER DESC, S.EMPSER';
    oConsulta.ParamByName('EMP').AsString := AEmpresa;
    oConsulta.ParamByName('ALM').AsString := AAlmacen;
    oConsulta.ParamByName('SUB').AsString := ASubtipo;
    oConsulta.ParamByName('FECHA').AsDate := DateOf(AFecha);
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      sSerie := Trim(oConsulta.FieldByName('EMPSER').AsString);
      sPlantilla := Trim(
        oConsulta.FieldByName('SERIE_TOKENIZADA_EMPSER').AsString);
      if SameText(
        oConsulta.FieldByName('ESTOKENS_CALENDARIO_NATURAL_EMP').AsString,
        'S') and EsSerieTokenizadaValida(sPlantilla) then
        sSerie := ResolverSerieTokenizada(sPlantilla, AFecha);
      iEjercicio := StrToIntDef(Copy(sSerie, 1, 4), 0);
      bSerieDeOtroEjercicio := (iEjercicio >= 1900) and (iEjercicio <= 2999)
        and ((Length(sSerie) = 4) or
          CharInSet(sSerie[5], ['.', '-', '/'])) and
        (iEjercicio <> YearOf(AFecha));
      if (sSerie <> '') and (sSerie <> '-') and
         not bSerieDeOtroEjercicio and not MatchText(sSerie, Result) then
        Result := Result + [sSerie];
      oConsulta.Next;
    end;
  finally
    oConsulta.Free;
  end;
end;

const
  SQL_LISTAR_EMPRESAS =
    'SELECT CODIGO_EMP_EMP AS CODIGO, ' +
    '       RAZON_SOCIAL_EMP AS NOMBRE ' +
    '  FROM fza_empresas ' +
    ' WHERE IFNULL(ESACTIVO_EMP, ''S'') = ''S'' ' +
    ' ORDER BY ORDEN_EMP, CODIGO_EMP_EMP';
  SQL_ORDEN_ALMACENES =
    ' ORDER BY ORDEN_ALM IS NULL, ORDEN_ALM, CODIGO_ALM_ALM ';
  SQL_LISTAR_ALMACENES =
    'SELECT CODIGO_ALM_ALM AS CODIGO, ' +
    '       NOMBRE_ALM_ALM AS NOMBRE, TIPO_USO_ALM ' +
    '  FROM fza_almacenes ' +
    ' WHERE (CODIGO_EMP_ALM = :EMP OR ESCOMPARTIDO_ALM = ''S'') ' +
    '   AND IFNULL(ESACTIVO_ALM, ''S'') = ''S'' ' +
    SQL_ORDEN_ALMACENES;
  SQL_LISTAR_FORMAS_PAGO =
    'SELECT CODIGO_FP_FP AS CODIGO, ' +
    '       DESCRIPCION_FORMA_PAGO_FP AS NOMBRE ' +
    '  FROM fza_formas_pago ' +
    ' WHERE IFNULL(ESACTIVO_FORMA_PAGO_FP, ''S'') = ''S'' ' +
    ' ORDER BY ORDEN_FORMA_PAGO_FP, CODIGO_FP_FP';
  SQL_VIGENCIA_SERIE =
    '   AND (FECHA_DESDE_EMPSER IS NULL ' +
    '        OR FECHA_DESDE_EMPSER <= :FECHA) ' +
    '   AND (FECHA_HASTA_EMPSER IS NULL ' +
    '        OR FECHA_HASTA_EMPSER >= :FECHA) ';
  // Sin subtipo pedido valen las series normales y las que no lo indican.
  SQL_SUBTIPO_SERIE =
    '   AND (((:SUB = '''' OR (:TIP = ''FP'' AND :SUB = ''NORMAL'')) ' +
    '         AND IFNULL(SUBTIPO_EMPSER, '''') IN ('''', ''NORMAL'')) ' +
    '        OR SUBTIPO_EMPSER = :SUB) ';
  // Los contadores no tienen subtipo: con un subtipo pedido (p. ej.
  // RECTIFICATIVA) van detrás de las series de ese subtipo. Orden: contador
  // por defecto, series generales de la empresa y después las propias de
  // almacén. Una serie marcada como no por defecto en todos sus ámbitos va
  // al final (el contador no opina: SECUNDARIA nula). El contador genérico
  // '-' (sin serie) va el último: el diálogo propone el primero de la lista
  // y creaba albaranes y facturas de compra con serie '-' aunque la empresa
  // tuviera series propias (FZ-ISSUE-209).
  SQL_LISTAR_SERIES =
    'SELECT SERIES.SERIE, MIN(SERIES.ORDEN) AS ORDEN ' +
    '  FROM (SELECT SERIE_CON AS SERIE, ' +
    '               CASE WHEN SERIE_CON = ''-'' THEN 5 ' +
    '                    WHEN :SUB <> '''' THEN 4 ' +
    '                    WHEN DEFAULT_CON = ''S'' THEN 0 ELSE 2 END ' +
    '                 AS ORDEN, ' +
    '               NULL AS SECUNDARIA ' +
    '          FROM fza_contadores ' +
    '         WHERE TIPO_DOC_CON = :TIP ' +
    '           AND ESACTIVO_CON = ''S'' ' +
    '           AND EMPRESA_CON IN (:EMP, ''-'') ' +
    // En albaranes de compra un contador no prorroga la vigencia de
    // una serie. En empresas sin series configuradas se admiten los
    // contadores propios sin ejercicio o del ejercicio en curso.
    '           AND (:TIP <> ''AB'' OR (EMPRESA_CON = :EMP ' +
    '             AND SERIE_CON <> ''-'' AND NOT EXISTS (' +
    '               SELECT 1 FROM fza_empresas_series S ' +
    '               WHERE S.CODIGO_EMP_EMPSER = :EMP ' +
    '                 AND S.TIPO_DOC_EMPSER = :TIP) ' +
    '             AND (SERIE_CON NOT REGEXP ''^(19|2[0-9])[0-9]{2}([./-]|$)'' '+
    '                  OR LEFT(SERIE_CON, 4) = YEAR(:FECHA)) ' +
    '             AND (SERIE_CON NOT REGEXP ''[./-](19|2[0-9])[0-9]{2}$'' ' +
    '                  OR RIGHT(SERIE_CON, 4) = YEAR(:FECHA)))) ' +
    // Las facturas normales con subtipo explícito solo usan series
    // vigentes configuradas en la empresa, aunque haya otros contadores.
    '           AND NOT (:TIP = ''FC'' AND :SUB = ''NORMAL'') ' +
    '           AND NOT (:TIP = ''FP'' AND :SUB IN (''NORMAL'', ''REAGP'')) ' +
    // Un contador de simplificadas no puede colarse como serie normal.
    '           AND NOT EXISTS (SELECT 1 FROM vi_empresas_series X ' +
    '             WHERE X.CODIGO_EMP_EMPSER = :EMP ' +
    '             AND X.TIPO_DOC_EMPSER = :TIP ' +
    '             AND X.EMPSER = SERIE_CON ' +
    '             AND COALESCE(X.SUBTIPO_EMPSER, '''') <> '''' ' +
    '             AND X.SUBTIPO_EMPSER <> ' +
    '                 COALESCE(NULLIF(:SUB, ''''), ''NORMAL'')) ' +
    '         UNION ALL ' +
    '        SELECT EMPSER AS SERIE, ' +
    '               CASE WHEN IFNULL(CODIGO_ALM_EMPSER, '''') = '''' ' +
    '                    THEN 1 ELSE 3 END AS ORDEN, ' +
    '               CASE WHEN ESDEFECTO_EMPSER = ''N'' THEN 1 ELSE 0 END ' +
    '                 AS SECUNDARIA ' +
    '          FROM vi_empresas_series ' +
    '         WHERE CODIGO_EMP_EMPSER = :EMP ' +
    '           AND TIPO_DOC_EMPSER = :TIP ' +
    SQL_SUBTIPO_SERIE +
    SQL_VIGENCIA_SERIE +
    '       ) SERIES ' +
    ' WHERE IFNULL(SERIES.SERIE, '''') <> '''' ';
  SQL_ORDEN_SERIES =
    ' GROUP BY SERIES.SERIE ' +
    ' ORDER BY IFNULL(MIN(SERIES.SECUNDARIA), 0), ORDEN, SERIES.SERIE';
  // La factura normal usa primero la serie general de su empresa.
  SQL_SERIE_GENERAL_FACTURA =
    'SELECT EMPSER FROM vi_empresas_series ' +
    ' WHERE CODIGO_EMP_EMPSER = :EMP ' +
    '   AND TIPO_DOC_EMPSER = ''FC'' ' +
    '   AND SUBTIPO_EMPSER = ''NORMAL'' ' +
    '   AND IFNULL(CODIGO_ALM_EMPSER, '''') = '''' ' +
    SQL_VIGENCIA_SERIE +
    '   AND IFNULL(EMPSER, '''') <> '''' ' +
    ' ORDER BY ESDEFECTO_EMPSER DESC, EMPSER LIMIT 1';
  SQL_OBTENER_SERIE_ALMACEN =
    'SELECT EMPSER ' +
    '  FROM vi_empresas_series ' +
    ' WHERE CODIGO_EMP_EMPSER = :EMP ' +
    '   AND TIPO_DOC_EMPSER = :TIP ' +
    '   AND CODIGO_ALM_EMPSER = :ALM ' +
    SQL_SUBTIPO_SERIE +
    SQL_VIGENCIA_SERIE +
    ' ORDER BY ESDEFECTO_EMPSER DESC, EMPSER ' +
    ' LIMIT 1';

type
  TLectorOpcionesDocumentoUniDAC = class(
    TInterfacedObject,
    ILectorOpcionesDocumento)
  private
    FConexion: TUniConnection;
    function CrearConsulta(const ASql: string): TUniQuery;
    function LeerElementos(
      AConsulta: TUniQuery): TElementosOpcionesDocumento;
  public
    constructor Create(AConexion: TUniConnection);
    function ListarEmpresas: TElementosOpcionesDocumento;
    function ListarAlmacenes(
      const AEmpresa: string): TElementosOpcionesDocumento;
    function PrimerAlmacenEstandar(
      const AEmpresa: string): string;
    function ListarSeries(const AEmpresa, ATipo,
      ASubtipo: string; AFecha: TDateTime = 0): TArray<string>;
    function ObtenerSerieCompraHabitual(const AEmpresa, ATipo: string;
      AFecha: TDateTime; const ADisponibles: TArray<string>): string;
    function ObtenerSerieGeneralFactura(const AEmpresa: string;
      AFecha: TDateTime = 0): string;
    function ObtenerSerieAlmacen(const AEmpresa, ATipo, ASubtipo,
      AAlmacen: string; AFecha: TDateTime = 0): string;
    function ContadorActivo(const AEmpresa, ATipo, ASerie: string): Boolean;
    function ListarFormasPago: TElementosOpcionesDocumento;
  end;

function CrearLectorOpcionesDocumentoUniDAC(
  AConexion: TUniConnection): ILectorOpcionesDocumento;
begin
  Result := TLectorOpcionesDocumentoUniDAC.Create(AConexion);
end;

constructor TLectorOpcionesDocumentoUniDAC.Create(
  AConexion: TUniConnection);
begin
  inherited Create;
  FConexion := AConexion;
end;

function TLectorOpcionesDocumentoUniDAC.CrearConsulta(
  const ASql: string): TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  Result.Connection := FConexion;
  Result.SQL.Text := ASql;
end;

function TLectorOpcionesDocumentoUniDAC.LeerElementos(
  AConsulta: TUniQuery): TElementosOpcionesDocumento;
var
  oElemento: TElementoOpcionesDocumento;
  oElementos: TList<TElementoOpcionesDocumento>;
begin
  oElementos := TList<TElementoOpcionesDocumento>.Create;
  try
    AConsulta.Open;
    while not AConsulta.Eof do
    begin
      if Assigned(AConsulta.FindField('TIPO_USO_ALM')) then
        oElemento.TipoUsoAlmacen := Trim(
          AConsulta.FieldByName('TIPO_USO_ALM').AsString);
      oElemento.Codigo := AConsulta.FieldByName('CODIGO').AsString;
      oElemento.Nombre := AConsulta.FieldByName('NOMBRE').AsString;
      oElementos.Add(oElemento);
      AConsulta.Next;
    end;
    Result := oElementos.ToArray;
  finally
    FreeAndNil(oElementos);
  end;
end;

function TLectorOpcionesDocumentoUniDAC.ListarEmpresas:
  TElementosOpcionesDocumento;
var
  oConsulta: TUniQuery;
begin
  oConsulta := CrearConsulta(SQL_LISTAR_EMPRESAS);
  try
    Result := LeerElementos(oConsulta);
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TLectorOpcionesDocumentoUniDAC.ListarAlmacenes(
  const AEmpresa: string): TElementosOpcionesDocumento;
var
  oConsulta: TUniQuery;
begin
  oConsulta := CrearConsulta(SQL_LISTAR_ALMACENES);
  try
    oConsulta.ParamByName('EMP').AsString := AEmpresa;
    Result := LeerElementos(oConsulta);
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TLectorOpcionesDocumentoUniDAC.PrimerAlmacenEstandar(
  const AEmpresa: string): string;
var
  oConsulta: TUniQuery;
begin
  oConsulta := CrearConsulta(
    'SELECT CODIGO_ALM_ALM FROM fza_almacenes ' +
    'WHERE CODIGO_EMP_ALM = :EMP ' +
    'AND IFNULL(ESACTIVO_ALM, ''S'') = ''S'' ' +
    'AND UPPER(TRIM(TIPO_USO_ALM)) IN (''ESTANDAR'', ''ESTANDARD'') ' +
    SQL_ORDEN_ALMACENES + 'LIMIT 1');
  try
    oConsulta.ParamByName('EMP').AsString := AEmpresa;
    oConsulta.Open;
    Result := '';
    if not oConsulta.IsEmpty then
      Result := oConsulta.FieldByName('CODIGO_ALM_ALM').AsString;
  finally
    oConsulta.Free;
  end;
end;

function TLectorOpcionesDocumentoUniDAC.ListarSeries(const AEmpresa,
  ATipo, ASubtipo: string; AFecha: TDateTime): TArray<string>;
var
  oConsulta: TUniQuery;
  oSeries: TList<string>;
begin
  oSeries := TList<string>.Create;
  try
    oConsulta := CrearConsulta(SQL_LISTAR_SERIES +
      ' AND (:TIP <> ''FC'' OR NOT EXISTS (' +
      SQLSeriesEnOtraEmpresa('SERIES.SERIE', ':EMP', ':TIP', '''-''') +
      ')) AND (NOT (:TIP = ''FP'' AND :SUB IN (''NORMAL'', ''REAGP'')) ' +
      'OR (SERIES.SERIE <> ''-'' AND NOT EXISTS (SELECT 1 ' +
      'FROM fza_facturas_compra F WHERE F.SERIE_FACC = SERIES.SERIE ' +
      'AND (F.CODIGO_EMP_FACC <> :EMP OR COALESCE(F.MODALIDAD_FACC, ' +
      '''ORDINARIA'') <> CASE WHEN :SUB = ''REAGP'' THEN ''REAGP'' ' +
      'ELSE ''ORDINARIA'' END)) AND NOT EXISTS (SELECT 1 ' +
      'FROM vi_empresas_series X WHERE X.EMPSER = SERIES.SERIE ' +
      'AND X.TIPO_DOC_EMPSER = ''FP'' AND (X.CODIGO_EMP_EMPSER <> :EMP ' +
      'OR COALESCE(NULLIF(X.SUBTIPO_EMPSER, ''''), ''NORMAL'') <> :SUB))))' +
      SQL_ORDEN_SERIES);
    try
      oConsulta.ParamByName('EMP').AsString := AEmpresa;
      oConsulta.ParamByName('TIP').AsString := ATipo;
      oConsulta.ParamByName('SUB').AsString := ASubtipo;
      if AFecha <= 0 then
        AFecha := Date;
      oConsulta.ParamByName('FECHA').AsDate := Trunc(AFecha);
      oConsulta.Open;
      while not oConsulta.Eof do
      begin
        oSeries.Add(oConsulta.FieldByName('SERIE').AsString);
        oConsulta.Next;
      end;
    finally
      FreeAndNil(oConsulta);
    end;
    Result := oSeries.ToArray;
  finally
    FreeAndNil(oSeries);
  end;
end;

function TLectorOpcionesDocumentoUniDAC.ObtenerSerieCompraHabitual(
  const AEmpresa, ATipo: string; AFecha: TDateTime;
  const ADisponibles: TArray<string>): string;
var
  Consulta: TUniQuery;
  Sql: string;
  Ejercicio: Word;
begin
  Result := '';
  Sql := '';
  if ATipo = 'AB' then
    Sql := 'SELECT SERIE_ALBC AS SERIE FROM fza_albaranes_compra ' +
      'WHERE CODIGO_EMP_ALBC = :EMP AND ' +
      '(SERIE_ALBC LIKE :PREFIJO OR SERIE_ALBC LIKE :SUFIJO) ' +
      'AND FECHA_ALBC >= :DESDE AND FECHA_ALBC <= :HASTA ' +
      'AND COALESCE(ESTADO_ALBC, '''') <> ''CANCELADO'' ' +
      'GROUP BY SERIE_ALBC ' +
      'ORDER BY COUNT(*) DESC, MAX(FECHA_ALBC) DESC, SERIE_ALBC'
  else if ATipo = 'FP' then
    Sql := 'SELECT SERIE_FACC AS SERIE FROM fza_facturas_compra ' +
      'WHERE CODIGO_EMP_FACC = :EMP AND ' +
      '(SERIE_FACC LIKE :PREFIJO OR SERIE_FACC LIKE :SUFIJO) ' +
      'AND FECHA_FACC >= :DESDE AND FECHA_FACC <= :HASTA ' +
      'AND COALESCE(ESTADO_FACC, '''') <> ''CANCELADA'' ' +
      'AND COALESCE(MODALIDAD_FACC, ''ORDINARIA'') = ''ORDINARIA'' ' +
      'GROUP BY SERIE_FACC ' +
      'ORDER BY COUNT(*) DESC, MAX(FECHA_FACC) DESC, SERIE_FACC';
  if (Sql <> '') and (Length(ADisponibles) > 0) then
  begin
    Ejercicio := YearOf(AFecha);
    Consulta := CrearConsulta(Sql);
    try
      Consulta.ParamByName('EMP').AsString := AEmpresa;
      Consulta.ParamByName('PREFIJO').AsString := IntToStr(Ejercicio) + '.%';
      Consulta.ParamByName('SUFIJO').AsString := '%.' + IntToStr(Ejercicio);
      Consulta.ParamByName('DESDE').AsDate := EncodeDate(Ejercicio, 1, 1);
      Consulta.ParamByName('HASTA').AsDate := EncodeDate(Ejercicio, 12, 31);
      Consulta.Open;
      while (Result = '') and not Consulta.Eof do
      begin
        if MatchText(Consulta.Fields[0].AsString, ADisponibles) then
          Result := Consulta.Fields[0].AsString;
        Consulta.Next;
      end;
    finally
      Consulta.Free;
    end;
  end;
end;

function TLectorOpcionesDocumentoUniDAC.ObtenerSerieGeneralFactura(
  const AEmpresa: string; AFecha: TDateTime): string;
var
  oConsulta: TUniQuery;
begin
  Result := '';
  oConsulta := CrearConsulta(SQL_SERIE_GENERAL_FACTURA);
  try
    oConsulta.ParamByName('EMP').AsString := AEmpresa;
    if AFecha <= 0 then
      AFecha := Date;
    oConsulta.ParamByName('FECHA').AsDate := Trunc(AFecha);
    oConsulta.Open;
    if not oConsulta.IsEmpty then
      Result := oConsulta.FieldByName('EMPSER').AsString;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TLectorOpcionesDocumentoUniDAC.ObtenerSerieAlmacen(
  const AEmpresa, ATipo, ASubtipo, AAlmacen: string;
  AFecha: TDateTime): string;
var
  oConsulta: TUniQuery;
begin
  Result := '';
  if Trim(AAlmacen) <> '' then
  begin
    oConsulta := CrearConsulta(SQL_OBTENER_SERIE_ALMACEN);
    try
      oConsulta.ParamByName('EMP').AsString := AEmpresa;
      oConsulta.ParamByName('TIP').AsString := ATipo;
      oConsulta.ParamByName('SUB').AsString := ASubtipo;
      oConsulta.ParamByName('ALM').AsString := AAlmacen;
      if AFecha <= 0 then
        AFecha := Date;
      oConsulta.ParamByName('FECHA').AsDate := Trunc(AFecha);
      oConsulta.Open;
      if not oConsulta.IsEmpty then
        Result := oConsulta.FieldByName('EMPSER').AsString;
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

function TLectorOpcionesDocumentoUniDAC.ContadorActivo(
  const AEmpresa, ATipo, ASerie: string): Boolean;
var
  Consulta: TUniQuery;
begin
  // El abono de proveedor admite el contador común si no hay uno propio.
  Consulta := CrearConsulta(
    'SELECT ESACTIVO_CON FROM fza_contadores ' +
    'WHERE TIPO_DOC_CON = :TIP AND SERIE_CON = :SERIE ' +
    'AND (EMPRESA_CON = :EMP OR (:TIP = ''FP'' AND EMPRESA_CON = ''-'')) ' +
    'ORDER BY (EMPRESA_CON = :EMP) DESC LIMIT 1');
  try
    Consulta.ParamByName('TIP').AsString := ATipo;
    Consulta.ParamByName('EMP').AsString := AEmpresa;
    Consulta.ParamByName('SERIE').AsString := ASerie;
    Consulta.Open;
    Result := not Consulta.IsEmpty and SameText(Consulta.Fields[0].AsString,
      'S');
  finally
    Consulta.Free;
  end;
end;

function TLectorOpcionesDocumentoUniDAC.ListarFormasPago:
  TElementosOpcionesDocumento;
var
  oConsulta: TUniQuery;
begin
  oConsulta := CrearConsulta(SQL_LISTAR_FORMAS_PAGO);
  try
    Result := LeerElementos(oConsulta);
  finally
    FreeAndNil(oConsulta);
  end;
end;

end.
