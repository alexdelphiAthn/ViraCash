unit UniDataFotosIA;

interface

uses
  System.Classes, inLibConexionesIntf;

type
  TExistenciaFotoIA = record
    Articulo, Descripcion, Sku, Unidades: string;
  end;

function DatosFamiliaIA(const AConexiones: IServicioConexiones;
  const ACodigo: string; out ARutas: TArray<string>): TExistenciaFotoIA;
function FamiliasPedidoIA(const AConexiones: IServicioConexiones;
  ACodigos: TStrings): TArray<string>;
function SqlFotosStockIA: string;
function BuscarFotosStockIA(const AConexiones: IServicioConexiones;
  const AEmpresa, AAlmacen, AFiltro: string; APagina: Integer;
  out AMas: Boolean): TArray<TExistenciaFotoIA>;

implementation

uses
  System.SysUtils, System.Generics.Collections, Data.DB,
  Uni, inLibSeleccionFamiliaPersistenciaIntf,
  UniDataSeleccionFamiliaRepositorio;

function LeerRutas(C: TUniConnection;
  ACodigos: TStrings = nil): TArray<string>;
type
  TNodo = record
    Nombre, Padre: string;
  end;
var
  Consulta: IConsultaSeleccionFamilia;
  Datos: TDataSet;
  Arbol: TDictionary<string, TNodo>;
  Nodo: TNodo;
  Rutas: TStringList;
  Codigo, Clave, Ruta: string;
  Nivel, Total: Integer;
begin
  Consulta := CrearRepositorioSeleccionFamiliaUniDAC(C).CrearConsulta;
  Consulta.AplicarFiltro('');
  Datos := Consulta.DataSet;
  Arbol := TDictionary<string, TNodo>.Create;
  Rutas := TStringList.Create;
  try
    while not Datos.Eof do
    begin
      Clave := Trim(Datos.FieldByName('CODIGO_FAM_FAM').AsString);
      Nodo.Nombre := Trim(Datos.FieldByName('NOMBRE_FAM_FAM').AsString);
      Nodo.Padre := UpperCase(Trim(Datos.FieldByName(
        'CODIGO_PADRE_FAM').AsString));
      if (Clave <> '') and (Nodo.Nombre <> '') then
        Arbol.Add(UpperCase(Clave), Nodo);
      Datos.Next;
    end;
    Total := 0;
    Datos.First;
    while not Datos.Eof do
    begin
      Codigo := Trim(Datos.FieldByName('CODIGO_FAM_FAM').AsString);
      Clave := UpperCase(Codigo);
      Ruta := '';
      Nivel := 0;
      // No ofrecer ramas cíclicas, huérfanas o con un padre inactivo.
      while (Clave <> '') and (Nivel < 64) and
        Arbol.TryGetValue(Clave, Nodo) do
      begin
        if Ruta <> '' then
          Ruta := ' → ' + Ruta;
        Ruta := Nodo.Nombre + Ruta;
        Clave := Nodo.Padre;
        Inc(Nivel);
      end;
      if (Clave = '') and (Ruta <> '') then
      begin
        Ruta := Ruta + ' [' + Codigo + ']';
        Inc(Total, Length(Ruta));
        if (Total > 120000) or (Rutas.Count >= 3000) then
          raise EArgumentException.Create('El árbol es demasiado grande ' +
            'para consultarlo completo en una sola petición.');
        Rutas.Add(Ruta);
        if Assigned(ACodigos) then
          ACodigos.Add(Codigo);
      end;
      Datos.Next;
    end;
    if Rutas.Count = 0 then
      raise EArgumentException.Create('Sin rutas de familias activas.');
    if not Assigned(ACodigos) then
      Rutas.Sort;
    Result := Rutas.ToStringArray;
  finally
    Rutas.Free;
    Arbol.Free;
  end;
end;

function DatosFamiliaIA(const AConexiones: IServicioConexiones;
  const ACodigo: string; out ARutas: TArray<string>): TExistenciaFotoIA;
var
  C: TUniConnection;
  Q: TUniQuery;
begin
  if (ACodigo = '') or (Length(ACodigo) > 120) then
    raise EArgumentException.Create('Indica el código de artículo o SKU.');
  C := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Q := TUniQuery.Create(C);
    Q.Connection := C;
    Q.SQL.Text := 'SELECT A.CODIGO_ART_ART, A.DESCRIPCION_ART, ' +
      'K.CODIGO_UNIDAD_SKU FROM fza_articulos A ' +
      'LEFT JOIN fza_articulos_skus K ON K.CODIGO_ART_SKU = ' +
      'A.CODIGO_ART_ART AND K.CODIGO_UNIDAD_SKU = :c ' +
      'AND K.ESACTIVO_SKU = ''S'' WHERE A.ESACTIVO_ART = ''S'' ' +
      'AND (A.CODIGO_ART_ART = :c OR K.CODIGO_UNIDAD_SKU IS NOT NULL) ' +
      'LIMIT 2';
    Q.ParamByName('c').AsString := ACodigo;
    Q.Open;
    if Q.RecordCount <> 1 then
      raise EArgumentException.Create('Necesito un código de artículo ' +
        'o SKU activo e inequívoco.');
    Result := Default(TExistenciaFotoIA);
    Result.Articulo := Q.Fields[0].AsString;
    Result.Descripcion := Q.Fields[1].AsString;
    Result.Sku := Q.Fields[2].AsString;
    Q.Close;
    ARutas := LeerRutas(C);
  finally
    C.Free;
  end;
end;

function FamiliasPedidoIA(const AConexiones: IServicioConexiones;
  ACodigos: TStrings): TArray<string>;
var
  C: TUniConnection;
begin
  C := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    ACodigos.Clear;
    Result := LeerRutas(C, ACodigos);
  finally
    C.Free;
  end;
end;

function SqlFotosStockIA: string;
begin
  Result :=
    'SELECT A.CODIGO_ART_ART AS articulo, A.DESCRIPCION_ART AS nombre, ' +
    ' S.CODIGO_UNIDAD_STK AS sku, SUM(S.CANTIDAD_STK) AS stock ' +
    ' FROM fza_articulos_stockactual S ' +
    ' JOIN fza_almacenes M ON M.CODIGO_ALM_ALM = S.CODIGO_ALM_STK ' +
    ' LEFT JOIN fza_articulos_skus K ON K.CODIGO_UNIDAD_SKU = ' +
    ' S.CODIGO_UNIDAD_STK JOIN fza_articulos A ON A.CODIGO_ART_ART = ' +
    ' COALESCE(K.CODIGO_ART_SKU, S.CODIGO_UNIDAD_STK) ' +
    ' LEFT JOIN fza_articulos_familias F ON F.CODIGO_FAM_FAM = ' +
    ' A.CODIGO_FAM_ART WHERE M.CODIGO_EMP_ALM = :empresa ' +
    ' AND (:almacen = '''' OR M.CODIGO_ALM_ALM = :almacen) ' +
    ' AND M.ESACTIVO_ALM = ''S'' AND A.ESACTIVO_ART = ''S'' ' +
    ' AND (INSTR(UPPER(A.CODIGO_ART_ART), :filtro) > 0 OR ' +
    ' INSTR(UPPER(S.CODIGO_UNIDAD_STK), :filtro) > 0 OR ' +
    ' INSTR(UPPER(A.DESCRIPCION_ART), :filtro) > 0 OR ' +
    ' INSTR(UPPER(F.NOMBRE_FAM_FAM), :filtro) > 0 OR ' +
    ' INSTR(UPPER(F.DESCRIPCION_FAM), :filtro) > 0) ' +
    ' GROUP BY A.CODIGO_ART_ART,A.DESCRIPCION_ART,S.CODIGO_UNIDAD_STK ' +
    ' HAVING SUM(S.CANTIDAD_STK) > 0 ' +
    ' ORDER BY EXISTS (SELECT 1 FROM fza_articulos_fotos P ' +
    ' WHERE P.CODIGO_ART_FOT = A.CODIGO_ART_ART AND P.ORDEN_FOT = 1 ' +
    ' AND (P.CODIGO_UNIDAD_FOT = '''' OR ' +
    ' INSTR(S.CODIGO_UNIDAD_STK,P.CODIGO_UNIDAD_FOT) = 1)) DESC, ' +
    ' stock DESC, articulo, sku LIMIT 9 OFFSET :inicio';
end;

function BuscarFotosStockIA(const AConexiones: IServicioConexiones;
  const AEmpresa, AAlmacen, AFiltro: string; APagina: Integer;
  out AMas: Boolean): TArray<TExistenciaFotoIA>;
var
  Conexion: TUniConnection;
  Q: TUniQuery;
  I: Integer;
begin
  Conexion := AConexiones.CrearConexion(nil, uctSegundoPlano);
  try
    Q := TUniQuery.Create(Conexion);
    Q.Connection := Conexion;
    Q.ReadOnly := True;
    Q.SQL.Text := SqlFotosStockIA;
    Q.ParamByName('empresa').AsString := AEmpresa;
    Q.ParamByName('almacen').AsString := AAlmacen;
    Q.ParamByName('filtro').AsString := UpperCase(Trim(AFiltro));
    Q.ParamByName('inicio').AsInteger := (APagina - 1) * 8;
    Q.Open;
    SetLength(Result, 8);
    I := 0;
    while not Q.Eof and (I < 8) do
    begin
      Result[I].Articulo := Q.FieldByName('articulo').AsString;
      Result[I].Descripcion := Q.FieldByName('nombre').AsString;
      Result[I].Sku := Q.FieldByName('sku').AsString;
      Result[I].Unidades := CurrToStr(Q.FieldByName('stock').AsCurrency);
      Inc(I);
      Q.Next;
    end;
    SetLength(Result, I);
    AMas := not Q.Eof;
  finally
    Conexion.Free;
  end;
end;

end.
