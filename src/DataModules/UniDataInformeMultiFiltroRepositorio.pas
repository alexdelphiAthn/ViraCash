{******************************************************************************}
{                                                                              }
{  Modulo:       UniDataInformeMultiFiltroRepositorio                         }
{    Tipo:       Adaptador UniDAC                                              }
{ Version:       1.0.0                                                         }
{   Fecha:       03/08/2026                                                    }
{   Autor:       ViraCash                                                      }
{                                                                              }
{  Descripcion:                                                                }
{    Lecturas UniDAC de los filtros compartidos por informes multiples.       }
{******************************************************************************}
unit UniDataInformeMultiFiltroRepositorio;

interface

uses
  Uni, inLibInformeMultiFiltroPersistenciaIntf;

function CriterioFiltroInformeIA(AConexion: TUniConnection;
  const ACampo: string; AMovimientos, AConTallas, ASinTallas: Boolean): string;

function CrearRepositorioInformeMultiFiltroUniDAC(
  AConexion: TUniConnection;
  const AEmpresaAlmacenes: string = '';
  const AAlmacenUnico: string = ''): IRepositorioInformeMultiFiltro;

implementation

uses
  System.SysUtils, System.StrUtils, System.RegularExpressions,
  UniDataProveedoresTexto;

const
  SQL_ALMACENES =
    'SELECT CODIGO_ALM_ALM AS COD, NOMBRE_ALM_ALM AS NOM, ' +
    'CODIGO_EMP_ALM AS EMP, RAZON_SOCIAL_EMP AS NOM_EMP ' +
    'FROM fza_almacenes ' +
    'LEFT JOIN fza_empresas ON CODIGO_EMP_EMP = CODIGO_EMP_ALM ' +
    'WHERE ESACTIVO_ALM = ''S'' ' +
    'AND (:EMPRESA = '''' OR CODIGO_EMP_ALM = :EMPRESA) ' +
    'AND (:ALMACEN = '''' OR CODIGO_ALM_ALM = :ALMACEN) ' +
    'ORDER BY ORDEN_ALM, CODIGO_ALM_ALM';
  SQL_FAMILIAS =
    'SELECT CODIGO_FAM_FAM AS COD, ' +
    'COALESCE(NOMBRE_FAM_FAM, DESCRIPCION_FAM, ' +
    'CODIGO_FAM_FAM) AS NOM, ' +
    'COALESCE(CODIGO_PADRE_FAM, '''') AS PADRE ' +
    'FROM fza_articulos_familias ' +
    'WHERE IFNULL(ESACTIVO_FAM, ''S'') = ''S'' ' +
    'ORDER BY ORDEN_FAM, CODIGO_FAM_FAM';
  SQL_PROVEEDORES_ARTICULOS =
    'SELECT p.CODIGO_PRV_PRV AS COD, ' +
    SQL_NOMBRE_MOSTRADO_PRV + ' AS NOM ' +
    'FROM fza_proveedores p ' +
    'WHERE EXISTS (SELECT 1 FROM fza_articulos_proveedores ap ' +
    'WHERE ap.CODIGO_PRV_AP = p.CODIGO_PRV_PRV) ' +
    // FZ-ISSUE-938: tambien el proveedor de un lote o serie, que los
    // informes filtran antes que el catalogo (UniDataFiltroProveedorLoteSql).
    'OR p.CODIGO_PRV_PRV IN (SELECT LP.CODIGO_PRV_LOT ' +
    'FROM fza_articulos_lotes LP ' +
    'WHERE COALESCE(TRIM(LP.CODIGO_PRV_LOT), '''') NOT IN ('''', ''0'')) ' +
    'ORDER BY NOM, p.CODIGO_PRV_PRV';
  SQL_PROVEEDORES_EFECTOS_PAGO =
    'SELECT e.CODIGO_PRV_EFEC AS COD, ' +
    'COALESCE(NULLIF(TRIM(MAX(' + SQL_NOMBRE_MOSTRADO_PRV + ')), ''''), ' +
    'MAX(NULLIF(TRIM(e.RAZON_SOCIAL_PRV_EFEC), '''')), ' +
    'e.CODIGO_PRV_EFEC) AS NOM ' +
    'FROM fza_efectos_compra e ' +
    'LEFT JOIN fza_proveedores p ON p.CODIGO_PRV_PRV = e.CODIGO_PRV_EFEC ' +
    'WHERE COALESCE(e.CODIGO_PRV_EFEC, '''') <> '''' ' +
    'GROUP BY e.CODIGO_PRV_EFEC ' +
    'ORDER BY NOM, e.CODIGO_PRV_EFEC';
  SQL_PROVEEDORES_DOCUMENTOS =
    'SELECT P.CODIGO_PRV_PRV AS COD, ' +
    SQL_NOMBRE_MOSTRADO_PRV + ' AS NOM ' +
    'FROM fza_proveedores P ' +
    'WHERE EXISTS (SELECT 1 FROM fza_pedidos_compra D ' +
    'WHERE D.CODIGO_PRV_PEDC = P.CODIGO_PRV_PRV) ' +
    'OR EXISTS (SELECT 1 FROM fza_albaranes_compra D ' +
    'WHERE D.CODIGO_PRV_ALBC = P.CODIGO_PRV_PRV) ' +
    'OR EXISTS (SELECT 1 FROM fza_facturas_compra D ' +
    'WHERE D.CODIGO_PRV_FACC = P.CODIGO_PRV_PRV) ' +
    'OR EXISTS (SELECT 1 FROM fza_devoluciones_compra D ' +
    'WHERE D.CODIGO_PRV_DEVC = P.CODIGO_PRV_PRV) ' +
    'ORDER BY NOM, P.CODIGO_PRV_PRV';
  SQL_TEMPORADAS =
    'SELECT PV AS COD, PV AS NOM ' +
    'FROM fza_propiedades_valores ' +
    'WHERE ID_PROP_PV = ''TEMPORADA'' ' +
    'AND IFNULL(ESACTIVO_PV, ''S'') = ''S'' ' +
    'ORDER BY ORDEN_PV IS NULL, ORDEN_PV, PV, ID_PV_ARTPROP';
  SQL_ARTICULOS =
    'SELECT CODIGO_ART_ART AS COD, DESCRIPCION_ART AS NOM ' +
    'FROM fza_articulos ' +
    'WHERE ESACTIVO_ART = ''S'' ' +
    'ORDER BY CODIGO_ART_ART';

type
  TRepositorioInformeMultiFiltroUniDAC = class(
    TInterfacedObject,
    IRepositorioInformeMultiFiltro)
  private
    FConexion: TUniConnection;
    FEmpresaAlmacenes: string;
    FAlmacenUnico: string;
    function LeerOpciones(
      AConsulta: TUniQuery): TOpcionesInformeMultiFiltro;
  public
    constructor Create(AConexion: TUniConnection;
      const AEmpresaAlmacenes, AAlmacenUnico: string);
    function ListarAlmacenes: TOpcionesInformeMultiFiltro;
    function ListarFamilias: TFamiliasInformeMultiFiltro;
    function ListarProveedores(
      AOrigen: TOrigenProveedoresInformeMultiFiltro
    ): TOpcionesInformeMultiFiltro;
    function ListarTemporadas: TOpcionesInformeMultiFiltro;
    function ListarArticulos: TOpcionesInformeMultiFiltro;
  end;

constructor TRepositorioInformeMultiFiltroUniDAC.Create(
  AConexion: TUniConnection;
  const AEmpresaAlmacenes, AAlmacenUnico: string);
begin
  inherited Create;
  FConexion := AConexion;
  FEmpresaAlmacenes := Trim(AEmpresaAlmacenes);
  FAlmacenUnico := Trim(AAlmacenUnico);
end;

function TRepositorioInformeMultiFiltroUniDAC.LeerOpciones(
  AConsulta: TUniQuery): TOpcionesInformeMultiFiltro;
var
  iOpcion: Integer;
begin
  SetLength(Result, 0);
  AConsulta.Open;
  while not AConsulta.Eof do
  begin
    iOpcion := Length(Result);
    SetLength(Result, iOpcion + 1);
    Result[iOpcion].Codigo := AConsulta.FieldByName('COD').AsString;
    Result[iOpcion].Nombre := AConsulta.FieldByName('NOM').AsString;
    if AConsulta.FindField('EMP') <> nil then
    begin
      Result[iOpcion].Empresa := AConsulta.FieldByName('EMP').AsString;
      Result[iOpcion].NombreEmpresa :=
        AConsulta.FieldByName('NOM_EMP').AsString;
    end;
    AConsulta.Next;
  end;
end;

function TRepositorioInformeMultiFiltroUniDAC.ListarAlmacenes:
  TOpcionesInformeMultiFiltro;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := SQL_ALMACENES;
    oConsulta.ParamByName('EMPRESA').AsString := FEmpresaAlmacenes;
    oConsulta.ParamByName('ALMACEN').AsString := FAlmacenUnico;
    Result := LeerOpciones(oConsulta);
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioInformeMultiFiltroUniDAC.ListarFamilias:
  TFamiliasInformeMultiFiltro;
var
  iFamilia: Integer;
  oConsulta: TUniQuery;
begin
  SetLength(Result, 0);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := SQL_FAMILIAS;
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      iFamilia := Length(Result);
      SetLength(Result, iFamilia + 1);
      Result[iFamilia].Codigo := oConsulta.FieldByName('COD').AsString;
      Result[iFamilia].Nombre := oConsulta.FieldByName('NOM').AsString;
      Result[iFamilia].CodigoPadre :=
        oConsulta.FieldByName('PADRE').AsString;
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioInformeMultiFiltroUniDAC.ListarProveedores(
  AOrigen: TOrigenProveedoresInformeMultiFiltro
): TOpcionesInformeMultiFiltro;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    case AOrigen of
      opmfEfectosPago:
        oConsulta.SQL.Text := SQL_PROVEEDORES_EFECTOS_PAGO;
      opmfDocumentosProveedor:
        oConsulta.SQL.Text := SQL_PROVEEDORES_DOCUMENTOS;
    else
      oConsulta.SQL.Text := SQL_PROVEEDORES_ARTICULOS;
    end;
    Result := LeerOpciones(oConsulta);
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioInformeMultiFiltroUniDAC.ListarTemporadas:
  TOpcionesInformeMultiFiltro;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := SQL_TEMPORADAS;
    Result := LeerOpciones(oConsulta);
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioInformeMultiFiltroUniDAC.ListarArticulos:
  TOpcionesInformeMultiFiltro;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := SQL_ARTICULOS;
    Result := LeerOpciones(oConsulta);
  finally
    FreeAndNil(oConsulta);
  end;
end;

// Se comprueban las condiciones del filtro, no la mera existencia del
// campo en la consulta. Nunca se devuelve el cuerpo SQL al asistente.
function CriterioInstalado(const ATexto, ACampo: string;
  AMovimientos: Boolean): string;
var
  SQL, Alias, Condicion: string;
  Coincide: Boolean;
begin
  Result := '';
  SQL := TRegEx.Replace(UpperCase(ATexto), '[\s`]+', '');
  if ACampo = 'familia' then
  begin
    if SQL.Contains('ORA.CODIGO_FAM_ARTIN(SELECTCODIGO_FAMFROMTMP_') and
      SQL.Contains('FIND_IN_SET(CODIGO_FAM_FAM,P_FAMILIAS)') then
      Result := 'El filtro compara la familia de la ficha del artículo ' +
        'con las familias seleccionadas en el árbol.';
  end
  else if ACampo = 'proveedor' then
  begin
    if SQL.Contains('FIND_IN_SET(AP.CODIGO_PRV_AP,P_PROVEEDORES)') and
      SQL.Contains('FIND_IN_SET(LFA.CODIGO_PRV_LOT,P_PROVEEDORES)') then
      Result := 'La preselección acepta proveedores asociados al ' +
        'artículo y también el proveedor del lote. No equivale a ' +
        'filtrar únicamente por el proveedor principal.';
  end
  else if ACampo = 'temporada' then
  begin
    Alias := 'TP';
    if AMovimientos then
      Alias := 'TA';
    Condicion := 'WHERE' + Alias + '.CODIGO_ART_ART=A.CODIGO_ART_ART' +
      'AND' + Alias + '.CODIGO_PROP_ARTPROP=''TEMPORADA''' +
      'ANDFIND_IN_SET(COALESCE(' + Alias + 'V.PV,' + Alias +
      '.VALOR_LIBRE_ARTPROP),P_TEMPORADAS)';
    Coincide := SQL.Contains('FROMFZA_ARTICULOS_PROPIEDADES' + Alias) and
      SQL.Contains(Condicion) and not SQL.Contains('TEMPORADA_LOT');
    if AMovimientos then
    begin
      if Coincide and
        (TRegEx.Matches(SQL, 'P_TEMPORADAS').Count = 6) and
        SQL.Contains('ORV_POR_COLOREXISTS(') and
        SQL.Contains('ORNOTV_POR_COLORFIND_IN_SET(COALESCE(' +
          'TMP.TEMPORADA,''''),P_TEMPORADAS)') and
        SQL.Contains('TPC.CODIGO_UNIDAD_ARTPROP=UNIDAD.CODIGO_UNIDAD_COLOR')
        and SQL.Contains('TPA.CODIGO_UNIDAD_ARTPROP=''''') and
        SQL.Contains('COALESCE(MAX(NULLIF(COALESCE(TPCV.PV,') and
        SQL.Contains('MAX(NULLIF(COALESCE(TPAV.PV,') then
        Result := 'Filtra por la propiedad Temporada del artículo. ' +
          'Al desglosar por color o copa usa primero la del color ' +
          'y, si falta, la general del artículo.';
    end
    else if Coincide and (TRegEx.Matches(SQL, 'P_TEMPORADAS').Count = 4)
      and SQL.Contains('VI_ARTICULOS_PROPIEDADES_EFECTIVAS') then
      Result := 'El filtro selecciona artículos por la propiedad ' +
        'Temporada de su ficha. La agrupación usa las propiedades ' +
        'efectivas de las variantes.';
  end;
end;

function CriterioFiltroInformeIA(AConexion: TUniConnection;
  const ACampo: string; AMovimientos, AConTallas, ASinTallas: Boolean): string;
const
  RUTINAS: array[0..2] of string = ('PRC_GET_MOV_VENTAS_ART',
    'PRC_GET_BALANCE_ALMACEN_TALLAS', 'PRC_GET_BALANCE_ALMACEN_SIN_TALLAS');
  TITULOS: array[0..2] of string = ('Movimientos de ventas (Margen2)',
    'Balance con tallas', 'Balance sin tallas');
var
  Q: TUniQuery;
  I: Integer;
  Texto, Criterio, Examinados: string;
  Permitido: array[0..2] of Boolean;
  Comprobados: Integer;
begin
  if not MatchStr(ACampo, ['temporada', 'proveedor', 'familia']) then
    raise EArgumentException.Create('Elige temporada, proveedor o familia.');
  Permitido[0] := AMovimientos;
  Permitido[1] := AConTallas;
  Permitido[2] := ASinTallas;
  Comprobados := 0;
  Examinados := '';
  Texto := '';
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := AConexion;
    Q.ReadOnly := True;
    Q.SQL.Text := 'SELECT ROUTINE_DEFINITION FROM information_schema.' +
      'ROUTINES WHERE ROUTINE_SCHEMA=DATABASE() AND ' +
      'ROUTINE_TYPE=''PROCEDURE'' AND ROUTINE_NAME=:nombre';
    for I := Low(RUTINAS) to High(RUTINAS) do
      if Permitido[I] then
      begin
        Q.Close;
        Q.ParamByName('nombre').AsString := RUTINAS[I];
        Q.Open;
        Criterio := '';
        if not Q.Eof then
          Criterio := CriterioInstalado(Q.Fields[0].AsString, ACampo, I = 0);
        if Criterio = '' then
          Criterio := 'No he podido verificar este filtro en esta versión.'
        else
        begin
          Inc(Comprobados);
          if Examinados <> '' then
            Examinados := Examinados + ', ';
          Examinados := Examinados + TITULOS[I];
        end;
        Texto := Texto + sLineBreak + TITULOS[I] + ' · ' + Criterio;
      end;
  finally
    Q.Free;
  end;
  if Comprobados = 0 then
    Result := 'No se pudo verificar el criterio en los informes disponibles.'
  else if ACampo = 'temporada' then
    Result := 'En modo Yeti, el filtro usa la temporada registrada en ' +
      'el artículo. No toma la del lote de reposición ni busca la primera ' +
      'compra.' + sLineBreak + Texto + sLineBreak + sLineBreak +
      'Por ejemplo, si la ficha mantiene verano 2025 y solo el lote ' +
      'indica verano 2026, filtrar por verano 2026 no selecciona esa ' +
      'reposición por sí sola.'
  else
    Result := 'Filtro de ' + ACampo + ' comprobado en ViraCash.' +
      sLineBreak + Texto;
  if Examinados <> '' then
    Result := Result + sLineBreak + sLineBreak +
      'Verificado en los procedimientos instalados de ' + Examinados + '.';
end;

function CrearRepositorioInformeMultiFiltroUniDAC(
  AConexion: TUniConnection;
  const AEmpresaAlmacenes, AAlmacenUnico: string):
  IRepositorioInformeMultiFiltro;
begin
  Result := TRepositorioInformeMultiFiltroUniDAC.Create(
    AConexion, AEmpresaAlmacenes, AAlmacenUnico);
end;

end.
