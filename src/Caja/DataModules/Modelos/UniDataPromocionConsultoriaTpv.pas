unit UniDataPromocionConsultoriaTpv;

interface

uses
  Data.DB, Uni, inLibFaseCobro;

function CalcularPromocionTpv(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, AAlmacen: string; AFecha: TDateTime;
  out AVales: TArray<TValePromocional>): TArray<Currency>;
function PrepararCanjePromocion(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, ACodigo: string; out AVale: TValePromocional;
  out ADescuentos: TArray<Currency>): Boolean;
procedure RegistrarValesPromocion(AConexion: TUniConnection;
  const AEmpresa, ASerie, ANumero: string;
  const AVales: TArray<TValePromocional>; const ACanje: TValePromocional);
function LeerValesPromocionEmitidos(AConexion: TUniConnection;
  const ASerie, ANumero: string): TArray<TValePromocional>;
procedure AplicarPromocionTpv(ALineas: TDataSet;
  const ADescuentos: TArray<Currency>);

implementation

uses
  System.SysUtils, System.Classes, System.StrUtils, UniDataPaginasExtension,
  inLibPromocionConsultoria,
  inLibCajaDescuentos, inLibRedondeo, inLibFacturas, inLibErroresBBDD,
  inLibIdiomaConsultoria;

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
  oMarca: TBookmark;
  oConsultaFamilia: TUniQuery;
  nMejor, nDescuento: Currency;
  i, iVale: Integer;
  sCodigo: string;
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
      ALineas.First;
      i := 0;
      while not ALineas.Eof do
      begin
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
  out ADescuentos: TArray<Currency>): Boolean;
var
  oConsulta, oConsultaFamilia: TUniQuery;
  oMarca: TBookmark;
  nPrecio, nMejor: Currency;
  i, iMejor: Integer;
  oArticulos: TStringList;
begin
  Result := False;
  AVale := Default(TValePromocional);
  ADescuentos := nil;
  if Length(ACodigo) = 32 then
  begin
    oConsulta := ConsultaVales(AConexion,
      'SELECT FAMILIA_VPROM, PAGINA_VPROM, ARTICULOS_VPROM ' +
      'FROM fza_caja_vales_promocion ' +
      'WHERE CODIGO_VPROM=:codigo AND CODIGO_EMP_VPROM=:empresa ' +
      'AND INSTANTE_CANJE_VPROM IS NULL AND INSTANTE_ANULACION_VPROM IS NULL');
    try
      oConsulta.ParamByName('codigo').AsString := ACodigo;
      oConsulta.ParamByName('empresa').AsString := AEmpresa;
      oConsulta.Open;
      if not oConsulta.IsEmpty then
      begin
        AVale.Familia := oConsulta.Fields[0].AsString;
        AVale.Pagina := oConsulta.Fields[1].AsString;
        AVale.Articulos := oConsulta.Fields[2].AsString;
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
      Result := True;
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
        raise EValidacionBBDD.Create(TextoConsultoria(
          'El vale promocional ya no está disponible.'));
    finally
      oConsulta.Free;
    end;
  end;
  if Length(AVales) > 0 then
  begin
    oConsulta := ConsultaVales(AConexion,
      'INSERT INTO fza_caja_vales_promocion (CODIGO_VPROM, ' +
      'CODIGO_EMP_VPROM, FAMILIA_VPROM, PAGINA_VPROM, SERIE_ORIGEN_VPROM, ' +
      'NUMERO_ORIGEN_VPROM, ARTICULOS_VPROM) ' +
      'SELECT :codigo, :empresa, :familia, :pagina, :serie, :numero, ' +
      ':articulos FROM DUAL WHERE :familia = '''' OR EXISTS (' +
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

