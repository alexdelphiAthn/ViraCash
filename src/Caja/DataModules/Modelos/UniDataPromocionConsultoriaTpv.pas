unit UniDataPromocionConsultoriaTpv;

interface

uses
  Data.DB, Uni, inLibFaseCobro;

type
  TResultadoCanjePromocion = (rcpCodigoInexistente, rcpValeCanjeado,
    rcpValeAnulado, rcpSinArticulos, rcpAplicado);

function AvisoCanjePromocion(AResultado: TResultadoCanjePromocion): string;

function CalcularPromocionTpv(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, AAlmacen: string; AFecha: TDateTime;
  out AVales: TArray<TValePromocional>): TArray<Currency>;
function PrepararCanjePromocion(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, ACodigo: string; out AVale: TValePromocional;
  out ADescuentos: TArray<Currency>): TResultadoCanjePromocion;
procedure RegistrarValesPromocion(AConexion: TUniConnection;
  const AEmpresa, ASerie, ANumero: string;
  const AVales: TArray<TValePromocional>; const ACanje: TValePromocional);
function LeerValesPromocionEmitidos(AConexion: TUniConnection;
  const ASerie, ANumero: string): TArray<TValePromocional>;
function LeerValesPromocionAnulados(AConexion: TUniConnection;
  const ASerie, ANumero: string): TArray<TValePromocional>;
procedure RevisarValesPromocionDevolucion(AConexion: TUniConnection;
  const ASerieOrigen, ANumeroOrigen, ASerie, ANumero, AUsuario: string);
procedure AnularValesPromocionFactura(AConexion: TUniConnection;
  const ASerie, ANumero, AUsuario: string);
procedure ValidarValePromocionAnulable(AConexion: TUniConnection;
  const AEmpresa, ACodigo: string);
procedure AnularValePromocionManual(AConexion: TUniConnection;
  const AEmpresa, ACodigo, AMotivo, AUsuario: string);
procedure AplicarPromocionTpv(ALineas: TDataSet;
  const ADescuentos: TArray<Currency>);

implementation

uses
  System.SysUtils, System.Classes, System.StrUtils, System.JSON, System.Math,
  System.Generics.Collections, UniDataPaginasExtension, UniDataRectificativasSql,
  inLibPromocionConsultoria,
  inLibCajaDescuentos, inLibRedondeo, inLibFacturas, inLibErroresBBDD,
  inLibIdiomaConsultoria;

function AvisoCanjePromocion(AResultado: TResultadoCanjePromocion): string;
begin
  case AResultado of
    rcpCodigoInexistente:
      Result := 'No existe un vale promocional con ese código.';
    rcpValeCanjeado:
      Result := 'El vale promocional ya se ha canjeado.';
    rcpValeAnulado:
      Result := 'El vale promocional está anulado.';
    rcpSinArticulos:
      Result := 'El ticket no tiene artículos admitidos por el vale promocional.';
  else
    Result := '';
  end;
  if Result <> '' then
    Result := TextoConsultoria(Result);
end;

function SerializarEmision(const APagina: TPaginaExtension;
  const ALineas: TArray<TLineaPromocionTpv>;
  const AClaves: TArray<string>; const AAlmacen: string;
  AFecha: TDateTime): string;
var
  Emision, Linea: TJSONObject;
  Lineas: TJSONArray;
  i: Integer;
begin
  Emision := TJSONObject.Create;
  try
    Emision.AddPair('proyecto', APagina.Proyecto);
    Emision.AddPair('articulos', APagina.ArticulosPromocion);
    Emision.AddPair('limitar', APagina.LimitarArticulosPromocion);
    Emision.AddPair('almacen', AAlmacen);
    Emision.AddPair('fecha', TJSONNumber.Create(Double(AFecha)));
    Lineas := TJSONArray.Create;
    Emision.AddPair('lineas', Lineas);
    for i := 0 to High(ALineas) do
    begin
      Linea := TJSONObject.Create;
      Lineas.AddElement(Linea);
      Linea.AddPair('id', AClaves[i]);
      Linea.AddPair('articulo', ALineas[i].Articulo);
      Linea.AddPair('familia', ALineas[i].Familia);
      Linea.AddPair('cantidad', TJSONNumber.Create(Double(ALineas[i].Cantidad)));
      Linea.AddPair('precio', TJSONNumber.Create(Double(ALineas[i].Precio)));
    end;
    Result := Emision.ToJSON;
  finally
    Emision.Free;
  end;
end;

function FamiliaLineaPromocion(AConexion: TUniConnection; ALineas: TDataSet;
  const AArticulo: string; var AConsulta: TUniQuery): string;
var
  Campo: TField;
begin
  Result := '';
  Campo := ALineas.FindField(fcodfam);
  if Assigned(Campo) then
    Result := Trim(Campo.AsString);
  // Los tickets guardados antes de copiar la familia pueden tenerla vacía.
  if Result = '' then
  begin
    if not Assigned(AConsulta) then
    begin
      AConsulta := TUniQuery.Create(nil);
      AConsulta.Connection := AConexion;
      AConsulta.ReadOnly := True;
      AConsulta.SQL.Text := 'SELECT CODIGO_FAM_ART FROM fza_articulos ' +
        'WHERE CODIGO_ART_ART = :ARTICULO';
    end;
    AConsulta.Close;
    AConsulta.ParamByName('ARTICULO').AsString := AArticulo;
    AConsulta.Open;
    if not AConsulta.IsEmpty then
      Result := Trim(AConsulta.Fields[0].AsString);
  end;
end;

function CalcularPromocionTpv(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, AAlmacen: string; AFecha: TDateTime;
  out AVales: TArray<TValePromocional>): TArray<Currency>;
var
  oRepositorio: TRepositorioPaginas;
  oPromocion: TPromocionConsultoria;
  aPaginas: TArray<TPaginaExtension>;
  oPagina: TPaginaExtension;
  aTicket: TArray<TLineaPromocionTpv>;
  aClaves: TArray<string>;
  oMarca: TBookmark;
  oConsultaFamilia: TUniQuery;
  nMejor, nDescuento: Currency;
  i, iVale: Integer;
  sCodigo, sEmision: string;
  oRestriccion: TRestriccionValePromocion;
begin
  Result := nil;
  AVales := nil;
  oRepositorio := TRepositorioPaginas.Create(AConexion, nil, '');
  try
    aPaginas := oRepositorio.PromocionesTpvPublicadas;
  finally
    oRepositorio.Free;
  end;
  if (Length(aPaginas) > 0) and ALineas.Active and not ALineas.IsEmpty then
  begin
    oConsultaFamilia := nil;
    oMarca := ALineas.GetBookmark;
    ALineas.DisableControls;
    try
      SetLength(aTicket, ALineas.RecordCount);
      SetLength(aClaves, ALineas.RecordCount);
      ALineas.First;
      i := 0;
      while not ALineas.Eof do
      begin
        aClaves[i] := ALineas.FieldByName(fnrolin).AsString;
        if Trim(ALineas.FieldByName('VIENE_DE_DEPOSITO').AsString) = '' then
        begin
          aTicket[i].Articulo :=
            Trim(ALineas.FieldByName('CODIGO_ART_FACLIN').AsString);
          aTicket[i].Cantidad := ALineas.FieldByName(
            'CANTIDAD_FACLIN').AsCurrency;
          aTicket[i].Precio := ALineas.FieldByName(fpreciva).AsCurrency;
          if (aTicket[i].Cantidad <= 0) or (aTicket[i].Precio <= 0) or
            MatchText(aTicket[i].Articulo, ['', 'ACUENTA', 'ANTICIPO']) then
            aTicket[i] := Default(TLineaPromocionTpv)
          else
            aTicket[i].Familia := FamiliaLineaPromocion(AConexion, ALineas,
              aTicket[i].Articulo, oConsultaFamilia);
        end;
        Inc(i);
        ALineas.Next;
      end;
    finally
      oConsultaFamilia.Free;
      if ALineas.BookmarkValid(oMarca) then
        ALineas.GotoBookmark(oMarca);
      ALineas.FreeBookmark(oMarca);
      ALineas.EnableControls;
    end;
    oPromocion := TPromocionConsultoria.Create(nil);
    try
      nMejor := 0;
      for oPagina in aPaginas do
      begin
        try
          oPromocion.Cargar(aTicket, AEmpresa, AAlmacen, AFecha,
            oPagina.ArticulosPromocion, oPagina.LimitarArticulosPromocion,
            oPagina.EmitirValePromocion);
          ProcesarPromocionConsultoria(oPagina.Proyecto, oPromocion, True);
          if Length(oPromocion.Vales) > 0 then
            sEmision := SerializarEmision(oPagina, aTicket, aClaves,
              AAlmacen, AFecha);
          for oRestriccion in oPromocion.Vales do
          begin
            iVale := Length(AVales);
            SetLength(AVales, iVale + 1);
            sCodigo := TGUID.NewGuid.ToString;
            AVales[iVale].Codigo :=
              StringReplace(Copy(sCodigo, 2, 36), '-', '', [rfReplaceAll]);
            AVales[iVale].Familia := oRestriccion.Familia;
            AVales[iVale].Articulos := oRestriccion.Articulos;
            AVales[iVale].Pagina := oPagina.Id;
            AVales[iVale].ReglaEmision := sEmision;
          end;
          nDescuento := oPromocion.Total;
          if nDescuento > nMejor then
          begin
            nMejor := nDescuento;
            Result := Copy(oPromocion.Descuentos);
          end;
        except
          on E: Exception do
            raise EValidacionBBDD.Create(oPagina.Nombre + sLineBreak +
              E.Message);
        end;
      end;
    finally
      oPromocion.Free;
    end;
  end;
end;

function ConsultaVales(AConexion: TUniConnection; const ASql: string):
  TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  Result.Connection := AConexion;
  Result.SQL.Text := ASql;
end;

function LeerValesPromocionEmitidos(AConexion: TUniConnection;
  const ASerie, ANumero: string): TArray<TValePromocional>;
var
  oConsulta: TUniQuery;
  oVale: TValePromocional;
begin
  Result := nil;
  oConsulta := ConsultaVales(AConexion,
    'SELECT v.CODIGO_VPROM, v.FAMILIA_VPROM, v.ARTICULOS_VPROM, ' +
    'v.PAGINA_VPROM ' +
    'FROM fza_facturas f JOIN fza_caja_vales_promocion v ' +
    'ON v.CODIGO_EMP_VPROM = f.CODIGO_EMP_FAC ' +
    'AND v.SERIE_ORIGEN_VPROM = f.SERIE_FAC ' +
    'AND v.NUMERO_ORIGEN_VPROM = f.NUMERO_FAC ' +
    'WHERE f.SERIE_FAC = :serie AND f.NUMERO_FAC = :numero ' +
    'ORDER BY v.CODIGO_VPROM');
  try
    oConsulta.ParamByName('serie').AsString := ASerie;
    oConsulta.ParamByName('numero').AsString := ANumero;
    oConsulta.Open;
    oVale := Default(TValePromocional);
    while not oConsulta.Eof do
    begin
      oVale.Codigo := oConsulta.Fields[0].AsString;
      oVale.Familia := oConsulta.Fields[1].AsString;
      oVale.Articulos := oConsulta.Fields[2].AsString;
      oVale.Pagina := oConsulta.Fields[3].AsString;
      Result := Result + [oVale];
      oConsulta.Next;
    end;
  finally
    oConsulta.Free;
  end;
end;

function PrepararCanjePromocion(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, ACodigo: string; out AVale: TValePromocional;
  out ADescuentos: TArray<Currency>): TResultadoCanjePromocion;
var
  oConsulta, oConsultaFamilia: TUniQuery;
  oMarca: TBookmark;
  nPrecio, nMejor: Currency;
  i, iMejor: Integer;
  oArticulos: TStringList;
begin
  Result := rcpCodigoInexistente;
  AVale := Default(TValePromocional);
  ADescuentos := nil;
  if Length(ACodigo) = 32 then
  begin
    oConsulta := ConsultaVales(AConexion,
      'SELECT FAMILIA_VPROM, PAGINA_VPROM, ARTICULOS_VPROM, ' +
      'INSTANTE_CANJE_VPROM, INSTANTE_ANULACION_VPROM ' +
      'FROM fza_caja_vales_promocion ' +
      'WHERE CODIGO_VPROM=:codigo AND CODIGO_EMP_VPROM=:empresa');
    try
      oConsulta.ParamByName('codigo').AsString := ACodigo;
      oConsulta.ParamByName('empresa').AsString := AEmpresa;
      oConsulta.Open;
      if not oConsulta.IsEmpty then
      begin
        if not oConsulta.Fields[4].IsNull then
          Result := rcpValeAnulado
        else if not oConsulta.Fields[3].IsNull then
          Result := rcpValeCanjeado
        else
        begin
          Result := rcpSinArticulos;
          AVale.Familia := oConsulta.Fields[0].AsString;
          AVale.Pagina := oConsulta.Fields[1].AsString;
          AVale.Articulos := oConsulta.Fields[2].AsString;
        end;
      end;
    finally
      oConsulta.Free;
    end;
  end;
  if (AVale.Familia = '') and (AVale.Articulos = '') then
    Exit;
  oConsultaFamilia := nil;
  oArticulos := TStringList.Create;
  oArticulos.StrictDelimiter := True;
  oArticulos.CommaText := AVale.Articulos;
  oArticulos.Sorted := True;
  oMarca := ALineas.GetBookmark;
  ALineas.DisableControls;
  try
    nMejor := 0;
    iMejor := -1;
    i := 0;
    ALineas.First;
    while not ALineas.Eof do
    begin
      nPrecio := ALineas.FieldByName(fpreciva).AsCurrency;
      if (nPrecio > nMejor) and (RedondearDecimales(nPrecio, 2) > 0) and
        (ALineas.FieldByName(fcant).AsCurrency >= 1) and
        (Trim(ALineas.FieldByName('VIENE_DE_DEPOSITO').AsString) = '') and
        not MatchText(ALineas.FieldByName(fcodart).AsString,
          ['', 'ACUENTA', 'ANTICIPO']) and
        ((oArticulos.IndexOf(ALineas.FieldByName(fcodart).AsString) >= 0) or
        ((AVale.Familia <> '') and SameText(FamiliaLineaPromocion(AConexion,
          ALineas, ALineas.FieldByName(fcodart).AsString, oConsultaFamilia),
          AVale.Familia))) then
      begin
        nMejor := nPrecio;
        iMejor := i;
      end;
      Inc(i);
      ALineas.Next;
    end;
    if iMejor >= 0 then
    begin
      SetLength(ADescuentos, i);
      ADescuentos[iMejor] := RedondearDecimales(nMejor, 2);
      AVale.Codigo := ACodigo;
      Result := rcpAplicado;
    end;
  finally
    oConsultaFamilia.Free;
    oArticulos.Free;
    if ALineas.BookmarkValid(oMarca) then
      ALineas.GotoBookmark(oMarca);
    ALineas.FreeBookmark(oMarca);
    ALineas.EnableControls;
  end;
end;

procedure RegistrarValesPromocion(AConexion: TUniConnection;
  const AEmpresa, ASerie, ANumero: string;
  const AVales: TArray<TValePromocional>; const ACanje: TValePromocional);
var
  oConsulta: TUniQuery;
  oVale: TValePromocional;
begin
  if (Length(AVales) = 0) and (ACanje.Codigo = '') then
    Exit;
  if not AConexion.InTransaction then
    raise EInvalidOpException.Create('RegistrarValesPromocion');
  if ACanje.Codigo <> '' then
  begin
    oConsulta := ConsultaVales(AConexion,
      'UPDATE fza_caja_vales_promocion ' +
      'SET SERIE_CANJE_VPROM=:serie, NUMERO_CANJE_VPROM=:numero, ' +
      'INSTANTE_CANJE_VPROM=NOW() WHERE CODIGO_VPROM=:codigo ' +
      'AND CODIGO_EMP_VPROM=:empresa AND FAMILIA_VPROM=:familia ' +
      'AND INSTANTE_CANJE_VPROM IS NULL AND INSTANTE_ANULACION_VPROM IS NULL');
    try
      oConsulta.ParamByName('serie').AsString := ASerie;
      oConsulta.ParamByName('numero').AsString := ANumero;
      oConsulta.ParamByName('codigo').AsString := ACanje.Codigo;
      oConsulta.ParamByName('empresa').AsString := AEmpresa;
      oConsulta.ParamByName('familia').AsString := ACanje.Familia;
      oConsulta.Execute;
      if oConsulta.RowsAffected <> 1 then
      begin
        oConsulta.SQL.Text := 'SELECT INSTANTE_CANJE_VPROM, ' +
          'INSTANTE_ANULACION_VPROM FROM fza_caja_vales_promocion ' +
          'WHERE CODIGO_VPROM=:codigo AND CODIGO_EMP_VPROM=:empresa FOR UPDATE';
        oConsulta.ParamByName('codigo').AsString := ACanje.Codigo;
        oConsulta.ParamByName('empresa').AsString := AEmpresa;
        oConsulta.Open;
        if not oConsulta.IsEmpty and not oConsulta.Fields[1].IsNull then
          raise EValidacionBBDD.Create(AvisoCanjePromocion(rcpValeAnulado));
        if not oConsulta.IsEmpty and not oConsulta.Fields[0].IsNull then
          raise EValidacionBBDD.Create(AvisoCanjePromocion(rcpValeCanjeado));
        raise EValidacionBBDD.Create(TextoConsultoria(
          'El vale promocional ya no está disponible.'));
      end;
    finally
      oConsulta.Free;
    end;
  end;
  if Length(AVales) > 0 then
  begin
    oConsulta := ConsultaVales(AConexion,
      'INSERT INTO fza_caja_vales_promocion (CODIGO_VPROM, ' +
      'CODIGO_EMP_VPROM, FAMILIA_VPROM, PAGINA_VPROM, SERIE_ORIGEN_VPROM, ' +
      'NUMERO_ORIGEN_VPROM, ARTICULOS_VPROM, REGLA_VPROM) ' +
      'SELECT :codigo, :empresa, :familia, :pagina, :serie, :numero, ' +
      ':articulos, NULLIF(:regla,'''') FROM DUAL ' +
      'WHERE :familia = '''' OR EXISTS (' +
      'SELECT 1 FROM fza_articulos_familias WHERE CODIGO_FAM_FAM=:familia)');
    try
      oConsulta.ParamByName('serie').AsString := ASerie;
      oConsulta.ParamByName('numero').AsString := ANumero;
      oConsulta.ParamByName('empresa').AsString := AEmpresa;
      for oVale in AVales do
      begin
        oConsulta.ParamByName('codigo').AsString := oVale.Codigo;
        oConsulta.ParamByName('familia').AsString := oVale.Familia;
        oConsulta.ParamByName('articulos').AsMemo := oVale.Articulos;
        oConsulta.ParamByName('pagina').AsString := oVale.Pagina;
        oConsulta.ParamByName('regla').AsMemo := oVale.ReglaEmision;
        oConsulta.Execute;
        if oConsulta.RowsAffected <> 1 then
          raise EValidacionBBDD.Create(TextoConsultoria(
            'No existe la familia indicada en el vale promocional.'));
      end;
    finally
      oConsulta.Free;
    end;
  end;
end;


type
  TLineaVentaPromocional = record
    Clave, Sku, Lote: string;
    Datos: TLineaPromocionTpv;
    Restante: Currency;
  end;

  TEstadoValePromocional = record
    Vale: TValePromocional;
    Canjeado, Anulado: Boolean;
  end;

const
  SQL_ANULAR_VALE_PROMOCIONAL =
    'UPDATE fza_caja_vales_promocion SET INSTANTE_ANULACION_VPROM=NOW(), ' +
    'MOTIVO_ANULACION_VPROM=:motivo, USUARIO_ANULACION_VPROM=:usuario, ' +
    'SERIE_ANULACION_VPROM=NULLIF(:serie,''''), ' +
    'NUMERO_ANULACION_VPROM=NULLIF(:numero,'''') ' +
    'WHERE INSTANTE_CANJE_VPROM IS NULL AND INSTANTE_ANULACION_VPROM IS NULL ';

procedure ParametrosAnulacion(AConsulta: TUniQuery;
  const ASerie, ANumero, AMotivo, AUsuario: string);
begin
  AConsulta.ParamByName('serie').AsString := ASerie;
  AConsulta.ParamByName('numero').AsString := ANumero;
  AConsulta.ParamByName('motivo').AsString := AMotivo;
  AConsulta.ParamByName('usuario').AsString := AUsuario;
end;

procedure ValidarValePromocionAnulable(AConexion: TUniConnection;
  const AEmpresa, ACodigo: string);
var
  Q: TUniQuery;
  sSql: string;
begin
  sSql := 'SELECT INSTANTE_CANJE_VPROM, INSTANTE_ANULACION_VPROM ' +
    'FROM fza_caja_vales_promocion ' +
    'WHERE CODIGO_EMP_VPROM=:empresa AND CODIGO_VPROM=:codigo';
  if AConexion.InTransaction then
    sSql := sSql + ' FOR UPDATE';
  Q := ConsultaVales(AConexion, sSql);
  try
    Q.ParamByName('empresa').AsString := AEmpresa;
    Q.ParamByName('codigo').AsString := UpperCase(Trim(ACodigo));
    Q.Open;
    if Q.IsEmpty then
      raise EValidacionBBDD.Create(AvisoCanjePromocion(rcpCodigoInexistente));
    if not Q.Fields[1].IsNull then
      raise EValidacionBBDD.Create(AvisoCanjePromocion(rcpValeAnulado));
    if not Q.Fields[0].IsNull then
      raise EValidacionBBDD.Create(AvisoCanjePromocion(rcpValeCanjeado));
  finally
    Q.Free;
  end;
end;

procedure AnularValePromocionManual(AConexion: TUniConnection;
  const AEmpresa, ACodigo, AMotivo, AUsuario: string);
var
  Q: TUniQuery;
begin
  if (Length(Trim(ACodigo)) <> 32) or (Trim(AEmpresa) = '') or
     (Trim(AMotivo) = '') or (Length(Trim(AMotivo)) > 255) or
     (Trim(AUsuario) = '') then
    raise EValidacionBBDD.Create(TextoConsultoria(
      'Indique el código del vale y un motivo de hasta 255 caracteres.'));
  Q := ConsultaVales(AConexion, SQL_ANULAR_VALE_PROMOCIONAL +
    'AND CODIGO_EMP_VPROM=:empresa AND CODIGO_VPROM=:codigo');
  try
    ParametrosAnulacion(Q, '', '', Trim(AMotivo), AUsuario);
    Q.ParamByName('empresa').AsString := AEmpresa;
    Q.ParamByName('codigo').AsString := UpperCase(Trim(ACodigo));
    Q.Execute;
    if Q.RowsAffected <> 1 then
    begin
      ValidarValePromocionAnulable(AConexion, AEmpresa, ACodigo);
      raise EValidacionBBDD.Create(TextoConsultoria(
        'No se ha podido anular el vale promocional.'));
    end;
  finally
    Q.Free;
  end;
end;

procedure AnularValesPromocionFactura(AConexion: TUniConnection;
  const ASerie, ANumero, AUsuario: string);
var
  Q: TUniQuery;
begin
  if not AConexion.InTransaction then
    raise EInvalidOpException.Create('AnularValesPromocionFactura');
  Q := ConsultaVales(AConexion, SQL_ANULAR_VALE_PROMOCIONAL +
    'AND SERIE_ORIGEN_VPROM=:origenSerie AND NUMERO_ORIGEN_VPROM=:origenNumero');
  try
    ParametrosAnulacion(Q, ASerie, ANumero, 'Anulación de la venta de origen',
      AUsuario);
    Q.ParamByName('origenSerie').AsString := ASerie;
    Q.ParamByName('origenNumero').AsString := ANumero;
    Q.Execute;
  finally
    Q.Free;
  end;
end;

function LeerValesPromocionAnulados(AConexion: TUniConnection;
  const ASerie, ANumero: string): TArray<TValePromocional>;
var
  Q: TUniQuery;
  Vale: TValePromocional;
begin
  Result := nil;
  if (ASerie = '') or (ANumero = '') then
    Exit;
  Q := ConsultaVales(AConexion,
    'SELECT CODIGO_VPROM FROM fza_caja_vales_promocion ' +
    'WHERE SERIE_ANULACION_VPROM=:serie AND NUMERO_ANULACION_VPROM=:numero ' +
    'ORDER BY CODIGO_VPROM');
  try
    Q.ParamByName('serie').AsString := ASerie;
    Q.ParamByName('numero').AsString := ANumero;
    Q.Open;
    Vale := Default(TValePromocional);
    Vale.Anulacion := True;
    while not Q.Eof do
    begin
      Vale.Codigo := Q.Fields[0].AsString;
      Result := Result + [Vale];
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function LeerValesParaDevolucion(AConexion: TUniConnection;
  const ASerie, ANumero: string): TArray<TEstadoValePromocional>;
var
  Q: TUniQuery;
  Registro: TEstadoValePromocional;
begin
  Result := nil;
  Q := ConsultaVales(AConexion, 'SELECT CODIGO_VPROM,PAGINA_VPROM,' +
    'FAMILIA_VPROM,ARTICULOS_VPROM,REGLA_VPROM,INSTANTE_CANJE_VPROM,' +
    'INSTANTE_ANULACION_VPROM FROM fza_caja_vales_promocion ' +
    'WHERE SERIE_ORIGEN_VPROM=:serie AND NUMERO_ORIGEN_VPROM=:numero ' +
    'ORDER BY CODIGO_VPROM FOR UPDATE');
  try
    Q.ParamByName('serie').AsString := ASerie;
    Q.ParamByName('numero').AsString := ANumero;
    Q.Open;
    Registro := Default(TEstadoValePromocional);
    while not Q.Eof do
    begin
      Registro.Vale.Codigo := Q.Fields[0].AsString;
      Registro.Vale.Pagina := Q.Fields[1].AsString;
      Registro.Vale.Familia := Q.Fields[2].AsString;
      Registro.Vale.Articulos := Q.Fields[3].AsString;
      Registro.Vale.ReglaEmision := Q.Fields[4].AsString;
      Registro.Canjeado := not Q.Fields[5].IsNull;
      Registro.Anulado := not Q.Fields[6].IsNull;
      Result := Result + [Registro];
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function LeerLineasVentaPromocional(AConexion: TUniConnection;
  const ASerie, ANumero: string): TArray<TLineaVentaPromocional>;
var
  Q: TUniQuery;
  Linea: TLineaVentaPromocional;
begin
  Result := nil;
  Q := ConsultaVales(AConexion, 'SELECT l.LINEA_FACLIN,l.CODIGO_ART_FACLIN,' +
    'l.CODIGO_UNIDAD_FACLIN,l.LOTE_FACLIN,l.CANTIDAD_FACLIN,' +
    'l.PRECIO_VENTA_CIVA_ARTICULO_FACLIN, ' +
    'COALESCE(NULLIF(l.CODIGO_FAM_FACLIN,''''),a.CODIGO_FAM_ART) ' +
    'FROM fza_facturas_lineas l LEFT JOIN fza_articulos a ' +
    'ON a.CODIGO_ART_ART=l.CODIGO_ART_FACLIN ' +
    'WHERE l.SERIE_FAC_FACLIN=:serie AND l.NUMERO_FAC_FACLIN=:numero ' +
    'AND l.CANTIDAD_FACLIN>0 ORDER BY l.LINEA_FACLIN FOR UPDATE');
  try
    Q.ParamByName('serie').AsString := ASerie;
    Q.ParamByName('numero').AsString := ANumero;
    Q.Open;
    while not Q.Eof do
    begin
      Linea.Clave := Q.Fields[0].AsString;
      Linea.Datos.Articulo := Q.Fields[1].AsString;
      Linea.Sku := Q.Fields[2].AsString;
      Linea.Lote := Q.Fields[3].AsString;
      Linea.Datos.Cantidad := Q.Fields[4].AsCurrency;
      Linea.Datos.Precio := Q.Fields[5].AsCurrency;
      Linea.Datos.Familia := Q.Fields[6].AsString;
      Linea.Restante := Linea.Datos.Cantidad;
      Result := Result + [Linea];
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

procedure RestarLineasDevueltas(AConexion: TUniConnection;
  const ASerie, ANumero: string; var ALineas: TArray<TLineaVentaPromocional>);
var
  Q: TUniQuery;
  i: Integer;
  Cantidad, ARestar: Currency;
  sLinea, sArticulo, sSku, sLote: string;
begin
  Q := ConsultaVales(AConexion, 'SELECT l.LINEA_ORIGEN_DEVOLUCION_FACLIN,' +
    'l.CODIGO_ART_FACLIN,l.CODIGO_UNIDAD_FACLIN,l.LOTE_FACLIN,' +
    '-l.CANTIDAD_FACLIN FROM fza_facturas f JOIN fza_facturas_lineas l ' +
    'ON l.SERIE_FAC_FACLIN=f.SERIE_FAC AND l.NUMERO_FAC_FACLIN=f.NUMERO_FAC ' +
    'WHERE l.CANTIDAD_FACLIN<0 AND EXISTS (SELECT 1 FROM fza_caja_operaciones d ' +
    'WHERE d.SERIE_FAC_OPCAJA=f.SERIE_FAC AND d.NUMERO_FAC_OPCAJA=f.NUMERO_FAC ' +
    'AND d.TIPO_OPERACION_OPCAJA=''DV'' AND d.SERIE_REF_ORIGEN_OPCAJA=:serie ' +
    'AND d.NUMERO_REF_ORIGEN_OPCAJA=:numero) ' + SQLRectificativaVigente('f') +
    'ORDER BY l.LINEA_ORIGEN_DEVOLUCION_FACLIN IS NULL,' +
    'f.SERIE_FAC,f.NUMERO_FAC,l.LINEA_FACLIN FOR UPDATE');
  try
    Q.ParamByName('serie').AsString := ASerie;
    Q.ParamByName('numero').AsString := ANumero;
    Q.Open;
    while not Q.Eof do
    begin
      sLinea := Q.Fields[0].AsString;
      sArticulo := Q.Fields[1].AsString;
      sSku := Q.Fields[2].AsString;
      sLote := Q.Fields[3].AsString;
      Cantidad := Q.Fields[4].AsCurrency;
      i := 0;
      while (i < Length(ALineas)) and (Cantidad > 0) do
      begin
        // Para devoluciones anteriores a la trazabilidad, distribuir por
        // artículo, SKU y lote sobre las líneas de origen aún disponibles.
        if ((sLinea <> '') and SameText(sLinea, ALineas[i].Clave)) or
           ((sLinea = '') and SameText(sArticulo, ALineas[i].Datos.Articulo) and
            ((sSku = '') or SameText(sSku, ALineas[i].Sku)) and
            ((sLote = '') or SameText(sLote, ALineas[i].Lote))) then
        begin
          ARestar := Min(Cantidad, ALineas[i].Restante);
          ALineas[i].Restante := ALineas[i].Restante - ARestar;
          Cantidad := Cantidad - ARestar;
        end;
        Inc(i);
      end;
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function MismaRestriccionVale(const A, B: TValePromocional): Boolean;
begin
  Result := (A.Pagina = B.Pagina) and
    SameText(A.Familia, B.Familia) and SameText(A.Articulos, B.Articulos);
end;

function ContarValesRegla(const APagina: TPaginaExtension;
  const ALineas: TArray<TLineaPromocionTpv>;
  const AEmpresa, AAlmacen: string; AFecha: TDateTime;
  const AVale: TValePromocional; AReevaluar: Boolean): Integer;
var
  Promocion: TPromocionConsultoria;
  Restriccion: TRestriccionValePromocion;
begin
  Result := 0;
  Promocion := TPromocionConsultoria.Create(nil);
  try
    Promocion.Cargar(ALineas, AEmpresa, AAlmacen, AFecha,
      APagina.ArticulosPromocion, APagina.LimitarArticulosPromocion,
      True, AReevaluar);
    ProcesarPromocionConsultoria(APagina.Proyecto, Promocion, True);
    for Restriccion in Promocion.Vales do
      if SameText(Restriccion.Familia, AVale.Familia) and
         SameText(Restriccion.Articulos, AVale.Articulos) then
        Inc(Result);
  finally
    Promocion.Free;
  end;
end;

function ValesPermitidosTrasDevolucion(const AVale: TValePromocional;
  const APaginas: TArray<TPaginaExtension>;
  const AVenta: TArray<TLineaVentaPromocional>;
  const AEmpresa, AAlmacen: string; AFecha: TDateTime;
  ACantidadEmitida: Integer): Integer;
var
  Emision: TJSONValue;
  Lineas: TJSONArray;
  Item: TJSONValue;
  Pagina, Candidata: TPaginaExtension;
  Original, Restante: TArray<TLineaPromocionTpv>;
  Linea: TLineaPromocionTpv;
  i: Integer;
  sClave, sAlmacen: string;
  dFecha: TDateTime;
begin
  Result := ACantidadEmitida;
  Pagina := Default(TPaginaExtension);
  sAlmacen := AAlmacen;
  dFecha := AFecha;
  if AVale.ReglaEmision <> '' then
  begin
    Emision := TJSONObject.ParseJSONValue(AVale.ReglaEmision);
    try
      Pagina.Proyecto := Emision.GetValue<string>('proyecto');
      Pagina.ArticulosPromocion := Emision.GetValue<string>('articulos');
      Pagina.LimitarArticulosPromocion := Emision.GetValue<Boolean>('limitar');
      sAlmacen := Emision.GetValue<string>('almacen');
      dFecha := Emision.GetValue<Double>('fecha');
      Lineas := Emision.GetValue<TJSONArray>('lineas');
      for Item in Lineas do
      begin
        sClave := Item.GetValue<string>('id');
        Linea.Articulo := Item.GetValue<string>('articulo');
        Linea.Familia := Item.GetValue<string>('familia');
        Linea.Cantidad := Item.GetValue<Double>('cantidad');
        Linea.Precio := Item.GetValue<Double>('precio');
        i := 0;
        while (i < Length(AVenta)) and (AVenta[i].Clave <> sClave) do
          Inc(i);
        if i < Length(AVenta) then
          Linea.Cantidad := Max(0, Linea.Cantidad -
            (AVenta[i].Datos.Cantidad - AVenta[i].Restante));
        if Linea.Cantidad > 0 then
          Restante := Restante + [Linea];
      end;
    finally
      Emision.Free;
    end;
  end
  else
  begin
    // Un vale anterior al cambio carece de versión de la regla. Solo
    // usar la publicada si coincide con lo que emitió la venta original.
    for Candidata in APaginas do
      if (Candidata.Id = AVale.Pagina) and Candidata.EmitirValePromocion then
        Pagina := Candidata;
    if Pagina.Proyecto = '' then
      Exit;
    for i := 0 to High(AVenta) do
    begin
      Linea := AVenta[i].Datos;
      Original := Original + [Linea];
      if AVenta[i].Restante > 0 then
      begin
        Linea.Cantidad := AVenta[i].Restante;
        Restante := Restante + [Linea];
      end;
    end;
    if ContarValesRegla(Pagina, Original, AEmpresa, AAlmacen, AFecha,
      AVale, True) <> ACantidadEmitida then
      Exit;
  end;
  if Length(Restante) = 0 then
    Result := 0
  else
    Result := ContarValesRegla(Pagina, Restante, AEmpresa, sAlmacen,
      dFecha, AVale, True);
end;

procedure RevisarValesPromocionDevolucion(AConexion: TUniConnection;
  const ASerieOrigen, ANumeroOrigen, ASerie, ANumero, AUsuario: string);
var
  Q: TUniQuery;
  Vales: TArray<TEstadoValePromocional>;
  Venta: TArray<TLineaVentaPromocional>;
  Paginas: TArray<TPaginaExtension>;
  Repositorio: TRepositorioPaginas;
  Estado, Otro: TEstadoValePromocional;
  Pendientes: TDictionary<string, Integer>;
  sEmpresa, sAlmacen, sGrupo: string;
  dFecha: TDateTime;
  bHayVivos, bTotal, bHayAntiguos: Boolean;
  Emitidos, Vigentes, Exceso, Permitidos: Integer;
  Linea: TLineaVentaPromocional;
begin
  if (ASerieOrigen = '') or (ANumeroOrigen = '') or
     (ASerie = '') or (ANumero = '') then
    Exit;
  if not AConexion.InTransaction then
    raise EInvalidOpException.Create('RevisarValesPromocionDevolucion');
  Q := ConsultaVales(AConexion, 'SELECT CODIGO_EMP_FAC,CODIGO_ALM_FAC,FECHA_FAC ' +
    'FROM fza_facturas WHERE SERIE_FAC=:serie AND NUMERO_FAC=:numero FOR UPDATE');
  try
    Q.ParamByName('serie').AsString := ASerieOrigen;
    Q.ParamByName('numero').AsString := ANumeroOrigen;
    Q.Open;
    if Q.IsEmpty then
      Exit;
    sEmpresa := Q.Fields[0].AsString;
    sAlmacen := Q.Fields[1].AsString;
    dFecha := Q.Fields[2].AsDateTime;
  finally
    Q.Free;
  end;
  Vales := LeerValesParaDevolucion(AConexion, ASerieOrigen, ANumeroOrigen);
  bHayVivos := False;
  bHayAntiguos := False;
  for Estado in Vales do
    if not Estado.Anulado and not Estado.Canjeado then
    begin
      bHayVivos := True;
      bHayAntiguos := bHayAntiguos or (Estado.Vale.ReglaEmision = '');
    end;
  if not bHayVivos then
    Exit;
  Venta := LeerLineasVentaPromocional(AConexion, ASerieOrigen, ANumeroOrigen);
  if Length(Venta) = 0 then
    Exit;
  RestarLineasDevueltas(AConexion, ASerieOrigen, ANumeroOrigen, Venta);
  bTotal := True;
  for Linea in Venta do
    bTotal := bTotal and (Linea.Restante = 0);
  if bHayAntiguos and not bTotal then
  begin
    Repositorio := TRepositorioPaginas.Create(AConexion, nil, '');
    try
      Paginas := Repositorio.PromocionesTpvPublicadas;
    finally
      Repositorio.Free;
    end;
  end;
  Pendientes := TDictionary<string, Integer>.Create;
  Q := nil;
  try
    Q := ConsultaVales(AConexion, SQL_ANULAR_VALE_PROMOCIONAL +
      'AND CODIGO_EMP_VPROM=:empresa AND CODIGO_VPROM=:codigo');
    ParametrosAnulacion(Q, ASerie, ANumero, 'Devolución de la venta de origen',
      AUsuario);
    Q.ParamByName('empresa').AsString := sEmpresa;
    for Estado in Vales do
      if not Estado.Anulado and not Estado.Canjeado then
      begin
        sGrupo := Estado.Vale.Pagina + #1 + UpperCase(Estado.Vale.Familia) +
          #1 + UpperCase(Estado.Vale.Articulos);
        if not Pendientes.TryGetValue(sGrupo, Exceso) then
        begin
          Emitidos := 0;
          Vigentes := 0;
          for Otro in Vales do
            if MismaRestriccionVale(Estado.Vale, Otro.Vale) then
            begin
              Inc(Emitidos);
              if not Otro.Anulado then
                Inc(Vigentes);
            end;
          Permitidos := 0;
          if not bTotal then
            Permitidos := ValesPermitidosTrasDevolucion(Estado.Vale, Paginas,
              Venta, sEmpresa, sAlmacen, dFecha, Emitidos);
          Exceso := Max(0, Vigentes - Permitidos);
        end;
        if Exceso > 0 then
        begin
          Q.ParamByName('codigo').AsString := Estado.Vale.Codigo;
          Q.Execute;
          if Q.RowsAffected = 1 then
            Dec(Exceso);
        end;
        Pendientes.AddOrSetValue(sGrupo, Exceso);
      end;
  finally
    Q.Free;
    Pendientes.Free;
  end;
end;


procedure AplicarPromocionTpv(ALineas: TDataSet;
  const ADescuentos: TArray<Currency>);
var
  oMarca: TBookmark;
  i: Integer;
  nCantidad, nSubTotal, nPrecio, nComprobacion: Currency;
begin
  oMarca := ALineas.GetBookmark;
  ALineas.DisableControls;
  try
    ALineas.First;
    for i := 0 to High(ADescuentos) do
    begin
      if ADescuentos[i] > 0 then
      begin
        nCantidad := ALineas.FieldByName('CANTIDAD_FACLIN').AsCurrency;
        nSubTotal := RedondearDecimales(nCantidad *
          ALineas.FieldByName(fpreciva).AsCurrency, 2) - ADescuentos[i];
        nPrecio := nSubTotal / nCantidad;
        nComprobacion := RedondearDecimales(nPrecio * nCantidad, 2);
        if (nSubTotal < 0) or (nComprobacion <> nSubTotal) then
          raise EValidacionBBDD.Create(TextoConsultoria(
            'El descuento de la promoción no se puede repartir en la línea.'));
        ALineas.Edit;
        AplicarPrecioRepartido(ALineas, nPrecio);
        ALineas.Post;
      end;
      ALineas.Next;
    end;
  finally
    if ALineas.BookmarkValid(oMarca) then
      ALineas.GotoBookmark(oMarca);
    ALineas.FreeBookmark(oMarca);
    ALineas.EnableControls;
  end;
end;

end.

