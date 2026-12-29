unit inLibGaleriaIA;

interface

uses
  System.JSON, inLibFotosTipos, inLibConexionesIntf,
  inLibAnalisisProveedoresIA;

function PrepararFamiliaIA(const AConexiones: IServicioConexiones;
  AFotos: TProveedorFotosPresentacion; const ACodigo: string;
  ADatos: TJSONObject): string;

function PrepararGaleriaIA(const AConexiones: IServicioConexiones;
  AFotos: TProveedorFotosPresentacion; const AFiltro: TFiltroProveedoresIA;
  AVentas: Boolean; AArgs: TJSONObject; AGaleria: TJSONArray): string;

implementation

uses
  System.SysUtils, System.Classes, System.NetEncoding, UniDataFotosIA,
  UniDataProveedoresIA;

function Miniatura(AFotos: TProveedorFotosPresentacion;
  const AArticulo, ASku: string; out AOrigen: string): string;
var
  Info: TFotoInfo;
  Ruta: string;
  Archivo: TFileStream;
  Bytes: TBytes;
begin
  Result := '';
  AOrigen := 'Sin foto';
  if Assigned(AFotos) then
  begin
    Info := AFotos.Resolver(AArticulo, ASku);
    if Info.Encontrada and (Info.NombreBase <> '') and
      (ExtractFileName(Info.NombreBase) = Info.NombreBase) and
      (Pos(':', Info.NombreBase) = 0) then
    begin
      Ruta := AFotos.RutaFoto(Info, frPx300);
      if Ruta = '' then
        Ruta := AFotos.RutaFoto(Info, frPx600);
      if Ruta = '' then
        Ruta := AFotos.RutaFoto(Info, frReal);
      if Ruta <> '' then
      begin
        Archivo := TFileStream.Create(Ruta, fmOpenRead or fmShareDenyNone);
        try
          if (Archivo.Size > 8) and (Archivo.Size <= 1048576) then
          begin
            SetLength(Bytes, Archivo.Size);
            Archivo.ReadBuffer(Bytes, Length(Bytes));
            if (Bytes[0] = $89) and (Bytes[1] = $50) and
              (Bytes[2] = $4E) and (Bytes[3] = $47) then
            begin
              Result := TNetEncoding.Base64.EncodeBytesToString(Bytes);
              AOrigen := 'Foto de referencia';
              if Info.Origen = foSku then
                AOrigen := 'Foto de variante';
            end;
          end
          else
            AOrigen := 'Miniatura no disponible';
        finally
          Archivo.Free;
        end;
      end;
    end;
  end;
end;

function PrepararFamiliaIA(const AConexiones: IServicioConexiones;
  AFotos: TProveedorFotosPresentacion; const ACodigo: string;
  ADatos: TJSONObject): string;
var
  Datos: TExistenciaFotoIA;
  Rutas: TArray<string>;
  Imagen, Origen, Ruta: string;
  Lista: TJSONArray;
begin
  Datos := DatosFamiliaIA(AConexiones, ACodigo, Rutas);
  Imagen := Miniatura(AFotos, Datos.Articulo, Datos.Sku, Origen);
  if Imagen = '' then
    raise EArgumentException.Create('Sin foto utilizable para ' +
      ACodigo + '. Comprueba la referencia o indica un SKU con foto.');
  Lista := TJSONArray.Create;
  ADatos.AddPair('rutas', Lista);
  for Ruta in Rutas do
    Lista.Add(Ruta);
  ADatos.AddPair('articulo', ACodigo);
  ADatos.AddPair('nombre', Datos.Descripcion);
  ADatos.AddPair('png', Imagen);
  Result := '¿Enviar al proveedor de IA la foto y la descripción de ' +
    ACodigo + ' (' + Datos.Descripcion + ') junto con ' +
    IntToStr(Length(Rutas)) + ' rutas de familias activas con sus ' +
    'códigos para recomendar una familia? ' + Origen +
    '. La ficha quedará intacta.';
end;

function PrepararGaleriaIA(const AConexiones: IServicioConexiones;
  AFotos: TProveedorFotosPresentacion; const AFiltro: TFiltroProveedoresIA;
  AVentas: Boolean; AArgs: TJSONObject; AGaleria: TJSONArray): string;
var
  Filas: TArray<TArray<string>>;
  Articulo: TExistenciaFotoIA;
  Filtro, Periodo, Cabecera: string;
  Mas, Historico: Boolean;
  Pagina, I, Cantidad, ConFoto: Integer;

  procedure Incluir(const ACodigo, ANombre, ASku, ADato: string);
  var
    Origen, Imagen: string;
  begin
    try
      Imagen := Miniatura(AFotos, ACodigo, ASku, Origen);
    except
      on E: EStreamError do
      begin
        Origen := 'No se pudo leer la foto';
        Imagen := '';
      end;
    end;
    if Imagen <> '' then
      Inc(ConFoto);
    AGaleria.AddElement(TJSONObject.Create.AddPair('articulo', ACodigo)
      .AddPair('nombre', ANombre).AddPair('sku', ASku)
      .AddPair('dato', ADato).AddPair('origen', Origen)
      .AddPair('png', Imagen));
  end;

begin
  ConFoto := 0;
  Mas := False;
  Cabecera := 'Empresa ' + AFiltro.Empresa;
  if AFiltro.Almacen <> '' then
    Cabecera := Cabecera + ' · Almacén ' + AFiltro.Almacen;
  if AVentas then
  begin
    Periodo := AArgs.GetValue<string>('periodo');
    Historico := Periodo = 'historico';
    if not Historico and (Periodo <> '90') then
      raise EArgumentException.Create('Elige 90 o historico.');
    Cantidad := StrToIntDef(AArgs.GetValue<string>('cantidad'), 0);
    Filas := MasVendidosIA(AConexiones, AFiltro, Historico, Cantidad);
    if Historico then
      Periodo := 'todo el histórico'
    else
      Periodo := 'últimos 90 días';
    Cabecera := Cabecera + ' · Más vendidos por unidades netas · ' +
      Periodo + ' hasta el ' + DateToStr(AFiltro.Hoy);
    for I := 0 to High(Filas) do
      Incluir(Filas[I][0], Filas[I][1], '', 'Puesto ' +
        IntToStr(I + 1) + ' · ' +
        FloatToStr(StrToFloat(Filas[I][2], TFormatSettings.Invariant)) +
        ' uds. netas');
  end
  else
  begin
    Filtro := Trim(AArgs.GetValue<string>('filtro'));
    Pagina := StrToIntDef(AArgs.GetValue<string>('pagina'), 0);
    if (Length(Filtro) > 80) or (Pagina < 1) or (Pagina > 10000) then
      raise EArgumentException.Create('Revisa el filtro y la página.');
    if Filtro <> '' then
      Cabecera := Cabecera + ' · Búsqueda «' + Filtro + '»';
    Cabecera := Cabecera + ' · Stock físico por variante sin descontar ' +
      'reservas · Página ' + IntToStr(Pagina);
    for Articulo in BuscarFotosStockIA(AConexiones, AFiltro.Empresa,
      AFiltro.Almacen, Filtro, Pagina, Mas) do
      Incluir(Articulo.Articulo, Articulo.Descripcion, Articulo.Sku,
        Articulo.Unidades + ' uds. en stock');
  end;
  Result := Cabecera + sLineBreak;
  if AGaleria.Count = 0 then
    Result := Result + 'Sin coincidencias en esta consulta.'
  else
    Result := Result + Format('%d resultados, %d con foto.',
      [AGaleria.Count, ConFoto]);
  if Mas then
    Result := Result + ' Escribe /mas para ver la siguiente página.';
end;

end.
