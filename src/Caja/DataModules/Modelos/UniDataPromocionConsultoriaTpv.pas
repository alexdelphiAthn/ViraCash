unit UniDataPromocionConsultoriaTpv;

interface

uses
  System.SysUtils, Data.DB, Datasnap.DBClient, Uni, inLibFaseCobro,
  inLibFacturasLecturasIntf;

type
  TResultadoCanjePromocion = (rcpCodigoInexistente, rcpValeCanjeado,
    rcpValeAnulado, rcpSinArticulos, rcpAplicado);

  TAjustePromocionDevolucion = record
    TipoIva: string;
    PorcentajeIva, Importe: Currency;
  end;

function AvisoCanjePromocion(AResultado: TResultadoCanjePromocion): string;

function CalcularPromocionTpv(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, AAlmacen: string; AFecha: TDateTime;
  out AVales: TArray<TValePromocional>): TArray<Currency>; overload;
function CalcularPromocionTpv(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, AAlmacen: string; AFecha: TDateTime;
  out AVales: TArray<TValePromocional>;
  out AReglaDescuento: string): TArray<Currency>; overload;
procedure GuardarReglaDescuentoPromocion(AConexion: TUniConnection;
  const ASerie, ANumero, ARegla: string);
function CalcularAjustesPromocionDevolucion(AConexion: TUniConnection;
  ALineas: TDataSet; const AEmpresa, ASerie, ANumero: string):
  TArray<TAjustePromocionDevolucion>;
function DescripcionAjustePromocionDevolucion: string;
procedure AplicarAjustesPromocionDevolucion(ALineas: TDataSet;
  const AAjustes: TArray<TAjustePromocionDevolucion>;
  const AInicializarLinea: TProc<TDataSet> = nil);
function PrevisualizarAjustePromocionDevolucion(AConexion: TUniConnection;
  const ARepositorio: IRepositorioLecturasFactura;
  ACabecera, ALineas: TClientDataSet; const AEmpresa, ASerie, ANumero: string;
  AFecha: TDateTime; out AImporte, ATotal: Currency): Boolean;
procedure ValidarAjustesPromocionDevolucion(AConexion: TUniConnection;
  ALineas: TDataSet; const AEmpresa, ASerie, ANumero: string);
function PrepararCanjePromocion(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, ACodigo: string; out AVale: TValePromocional;
  out ADescuentos: TArray<Currency>): TResultadoCanjePromocion;
procedure RegistrarValesPromocion(AConexion: TUniConnection;
  const AEmpresa, ASerie, ANumero: string;
  const AVales: TArray<TValePromocional>; const ACanje: TValePromocional);
// Nombres de la familia y de los artículos que admite un vale.
procedure DescribirValePromocion(AConexion: TUniConnection;
  const AFamilia, AArticulos: string;
  out ATextoFamilia, ATextoArticulos: string);
function LeerValesPromocionEmitidos(AConexion: TUniConnection;
  const ASerie, ANumero: string): TArray<TValePromocional>;
function LeerValesPromocionAnulados(AConexion: TUniConnection;
  const ASerie, ANumero: string): TArray<TValePromocional>;
procedure RevisarValesPromocionDevolucion(AConexion: TUniConnection;
  const ASerieOrigen, ANumeroOrigen, ASerie, ANumero, AUsuario: string);
function ValesCanjeadosAfectadosDevolucion(AConexion: TUniConnection;
  ALineas: TDataSet; const AEmpresa, ASerie, ANumero: string): TArray<string>;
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
  System.Classes, System.StrUtils, System.JSON, System.Math,
  System.Generics.Collections, UniDataPaginasExtension, UniDataRectificativasSql,
  inLibPromocionConsultoria,
  inLibCajaDescuentos, inLibRedondeo, inLibFacturas, inLibErroresBBDD,
  inLibEAN13,
  inLibIdiomaConsultoria, inLibCajaRectificacion, inLibCajaVentaOperacion,
  inLibCajaVentaIntf, UniDataCajaConsultasRepositorio;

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

function ConsultaVales(AConexion: TUniConnection; const ASql: string):
  TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  Result.Connection := AConexion;
  Result.SQL.Text := ASql;
end;

// Los vales emitidos antes de FZ-ISSUE-2126 llevan 32 letras y números.
function EsCodigoValePromocion(const ACodigo: string): Boolean;
begin
  Result := (Length(ACodigo) = 32) or EsEAN13Valido(ACodigo);
end;

// Código EAN-13 de uso interno (prefijo 28) con diez cifras al azar: se lee
// con el lector o se teclea, y no se puede deducir de otro vale.
function NuevoCodigoValePromocion(AConexion: TUniConnection): string;
const
  PREFIJO_VALE = '28';
var
  oConsulta: TUniQuery;
  rAzar: TGUID;
  nAzar: Int64;
  i: Integer;
  bExiste: Boolean;
begin
  oConsulta := ConsultaVales(AConexion,
    'SELECT 1 FROM fza_caja_vales_promocion WHERE CODIGO_VPROM=:codigo');
  try
    repeat
      rAzar := TGUID.NewGuid;
      nAzar := 0;
      for i := 1 to 7 do
        nAzar := nAzar * 256 + rAzar.D4[i];
      Result := PREFIJO_VALE + Format('%.10d', [nAzar mod 10000000000]);
      Result := Result + CalcularDigitoEAN13(Result);
      oConsulta.Close;
      oConsulta.ParamByName('codigo').AsString := Result;
      oConsulta.Open;
      bExiste := not oConsulta.IsEmpty;
    until not bExiste;
  finally
    oConsulta.Free;
  end;
end;

// FZ-ISSUE-2127: el cliente lee el nombre con su código detrás. Con muchos
// artículos solo van los códigos, para no alargar el ticket.
procedure DescribirValePromocion(AConexion: TUniConnection;
  const AFamilia, AArticulos: string;
  out ATextoFamilia, ATextoArticulos: string);
const
  MAXIMO_CON_NOMBRE = 15;

  function NombreConCodigo(const ASql, ACodigo: string): string;
  var
    oConsulta: TUniQuery;
  begin
    Result := ACodigo;
    oConsulta := ConsultaVales(AConexion, ASql);
    try
      oConsulta.ParamByName('codigo').AsString := ACodigo;
      oConsulta.Open;
      if Trim(oConsulta.Fields[0].AsString) <> '' then
        Result := Trim(oConsulta.Fields[0].AsString) + ' (' + ACodigo + ')';
    finally
      oConsulta.Free;
    end;
  end;

var
  oArticulos: TStringList;
  i: Integer;
begin
  ATextoFamilia := '';
  ATextoArticulos := '';
  if AFamilia <> '' then
    ATextoFamilia := NombreConCodigo('SELECT NOMBRE_FAM_FAM ' +
      'FROM fza_articulos_familias WHERE CODIGO_FAM_FAM = :codigo',
      AFamilia);
  oArticulos := TStringList.Create;
  try
    oArticulos.StrictDelimiter := True;
    oArticulos.CommaText := AArticulos;
    if oArticulos.Count <= MAXIMO_CON_NOMBRE then
      for i := 0 to oArticulos.Count - 1 do
        oArticulos[i] := NombreConCodigo('SELECT DESCRIPCION_ART ' +
          'FROM fza_articulos WHERE CODIGO_ART_ART = :codigo',
          oArticulos[i]);
    ATextoArticulos := string.Join(', ', oArticulos.ToStringArray);
  finally
    oArticulos.Free;
  end;
end;

function SerializarEmision(const APagina: TPaginaExtension;
  const ALineas: TArray<TLineaPromocionTpv>;
  const AClaves: TArray<string>; const AAlmacen: string;
  AFecha: TDateTime; const ADescuentos: TArray<Currency> = nil): string;
var
  Emision, Linea: TJSONObject;
  Lineas: TJSONArray;
  i: Integer;
begin
  Emision := TJSONObject.Create;
  try
    Emision.AddPair('proyecto', APagina.Proyecto);
    Emision.AddPair('nombre', APagina.Nombre);
    Emision.AddPair('articulos', APagina.ArticulosPromocion);
    Emision.AddPair('limitar', APagina.LimitarArticulosPromocion);
    Emision.AddPair('vale', APagina.EmitirValePromocion);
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
      if i < Length(ADescuentos) then
        Linea.AddPair('descuento', TJSONNumber.Create(Double(ADescuentos[i])));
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
  Regla: string;
begin
  Result := CalcularPromocionTpv(AConexion, ALineas, AEmpresa, AAlmacen,
    AFecha, AVales, Regla);
end;

function CalcularPromocionTpv(AConexion: TUniConnection; ALineas: TDataSet;
  const AEmpresa, AAlmacen: string; AFecha: TDateTime;
  out AVales: TArray<TValePromocional>;
  out AReglaDescuento: string): TArray<Currency>;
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
  sEmision: string;
  oRestriccion: TRestriccionValePromocion;
begin
  Result := nil;
  AVales := nil;
  AReglaDescuento := '';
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
            AVales[iVale].Codigo := NuevoCodigoValePromocion(AConexion);
            AVales[iVale].Familia := oRestriccion.Familia;
            AVales[iVale].Articulos := oRestriccion.Articulos;
            DescribirValePromocion(AConexion, oRestriccion.Familia,
              oRestriccion.Articulos, AVales[iVale].TextoFamilia,
              AVales[iVale].TextoArticulos);
            AVales[iVale].Pagina := oPagina.Id;
            AVales[iVale].PorcentajeCanje := oRestriccion.Porcentaje;
            AVales[iVale].TextoFamilia := TextoCanje(
              AVales[iVale].TextoFamilia, oRestriccion.Porcentaje);
            AVales[iVale].ReglaEmision := ReglaCanje(sEmision,
              oRestriccion.Familia, oRestriccion.Porcentaje);
          end;
          nDescuento := oPromocion.Total;
          if nDescuento > nMejor then
          begin
            nMejor := nDescuento;
            Result := Copy(oPromocion.Descuentos);
            AReglaDescuento := SerializarEmision(oPagina, aTicket, aClaves,
              AAlmacen, AFecha, Result);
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

function LeerValesPromocionEmitidos(AConexion: TUniConnection;
  const ASerie, ANumero: string): TArray<TValePromocional>;
var
  oConsulta: TUniQuery;
  oVale: TValePromocional;
begin
  Result := nil;
  oConsulta := ConsultaVales(AConexion,
    'SELECT v.CODIGO_VPROM, v.FAMILIA_VPROM, v.ARTICULOS_VPROM, ' +
    'v.PAGINA_VPROM, v.REGLA_VPROM ' +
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
      oVale.ReglaEmision := oConsulta.Fields[4].AsString;
      oVale.PorcentajeCanje := LeerCanje(oVale.ReglaEmision, oVale.Familia);
      DescribirValePromocion(AConexion, oVale.Familia, oVale.Articulos,
        oVale.TextoFamilia, oVale.TextoArticulos);
      oVale.TextoFamilia := TextoCanje(oVale.TextoFamilia,
        oVale.PorcentajeCanje);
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
  if EsCodigoValePromocion(ACodigo) then
  begin
    oConsulta := ConsultaVales(AConexion,
      'SELECT FAMILIA_VPROM, PAGINA_VPROM, ARTICULOS_VPROM, ' +
      'INSTANTE_CANJE_VPROM, INSTANTE_ANULACION_VPROM, REGLA_VPROM ' +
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
          AVale.ReglaEmision := oConsulta.Fields[5].AsString;
          AVale.PorcentajeCanje := LeerCanje(AVale.ReglaEmision,
            AVale.Familia);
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
        AVale.LineaCanje := ALineas.FieldByName('LINEA_FACLIN').AsString;
        AVale.ArticuloCanje :=
          ALineas.FieldByName('CODIGO_UNIDAD_FACLIN').AsString;
        if AVale.ArticuloCanje = '' then
          AVale.ArticuloCanje := ALineas.FieldByName(fcodart).AsString;
        AVale.DescripcionCanje := ALineas.FieldByName(fdesart).AsString;
      end;
      Inc(i);
      ALineas.Next;
    end;
    if (iMejor >= 0) and (ImporteCanje(nMejor, AVale.PorcentajeCanje)
      > 0) then
    begin
      SetLength(ADescuentos, i);
      ADescuentos[iMejor] := ImporteCanje(nMejor, AVale.PorcentajeCanje);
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
      'LINEA_CANJE_VPROM=NULLIF(:linea, ''''), INSTANTE_CANJE_VPROM=NOW() ' +
      'WHERE CODIGO_VPROM=:codigo ' +
      'AND CODIGO_EMP_VPROM=:empresa AND FAMILIA_VPROM=:familia ' +
      'AND INSTANTE_CANJE_VPROM IS NULL AND INSTANTE_ANULACION_VPROM IS NULL');
    try
      oConsulta.ParamByName('serie').AsString := ASerie;
      oConsulta.ParamByName('numero').AsString := ANumero;
      oConsulta.ParamByName('linea').AsString := ACanje.LineaCanje;
      oConsulta.ParamByName('codigo').AsString := ACanje.Codigo;
      oConsulta.ParamByName('empresa').AsString := AEmpresa;
      if ACanje.PorcentajeCanje > 0 then
        oConsulta.ParamByName('familia').AsString := ''
      else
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
      'SELECT :codigo, :empresa, :destino, :pagina, :serie, :numero, ' +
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
        if oVale.PorcentajeCanje > 0 then
          oConsulta.ParamByName('destino').AsString := ''
        else
          oConsulta.ParamByName('destino').AsString := oVale.Familia;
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
    Restante, Descuento, PrecioBruto, Total, PorcentajeIva: Currency;
    TipoIva: string;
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
  if not EsCodigoValePromocion(Trim(ACodigo)) or (Trim(AEmpresa) = '') or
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
  const AEmpresa, ASerie, ANumero: string;
  ABloquear: Boolean = True): TArray<TEstadoValePromocional>;
var
  Q: TUniQuery;
  Registro: TEstadoValePromocional;
begin
  Result := nil;
  Q := ConsultaVales(AConexion, 'SELECT CODIGO_VPROM,PAGINA_VPROM,' +
    'FAMILIA_VPROM,ARTICULOS_VPROM,REGLA_VPROM,INSTANTE_CANJE_VPROM,' +
    'INSTANTE_ANULACION_VPROM FROM fza_caja_vales_promocion ' +
    'WHERE CODIGO_EMP_VPROM=:emp AND SERIE_ORIGEN_VPROM=:serie ' +
    'AND NUMERO_ORIGEN_VPROM=:numero ORDER BY CODIGO_VPROM');
  try
    if ABloquear then
      Q.SQL.Add('FOR UPDATE');
    Q.ParamByName('emp').AsString := AEmpresa;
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
      Registro.Vale.PorcentajeCanje := LeerCanje(Registro.Vale.ReglaEmision,
        Registro.Vale.Familia);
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
  const ASerie, ANumero: string;
  ABloquear: Boolean = True): TArray<TLineaVentaPromocional>;
var
  Q: TUniQuery;
  Linea: TLineaVentaPromocional;
begin
  Result := nil;
  Q := ConsultaVales(AConexion, 'SELECT l.LINEA_FACLIN,l.CODIGO_ART_FACLIN,' +
    'l.CODIGO_UNIDAD_FACLIN,l.LOTE_FACLIN,l.CANTIDAD_FACLIN,' +
    'l.PRECIO_VENTA_CIVA_ARTICULO_FACLIN, ' +
    'COALESCE(NULLIF(l.CODIGO_FAM_FACLIN,''''),a.CODIGO_FAM_ART),' +
    'l.TIPO_IVA_ARTICULO_FACLIN,l.PORCENTAJE_IVA_FACLIN,l.TOTAL_FACLIN,' +
    'l.PRECIO_SALIDA_FACLIN * IF(l.ESIMP_INCL_TARIFA_FACLIN=''S'',1,' +
    '1+COALESCE(l.PORCENTAJE_IVA_FACLIN,0)/100) ' +
    'FROM fza_facturas_lineas l LEFT JOIN fza_articulos a ' +
    'ON a.CODIGO_ART_ART=l.CODIGO_ART_FACLIN ' +
    'WHERE l.SERIE_FAC_FACLIN=:serie AND l.NUMERO_FAC_FACLIN=:numero ' +
    'AND l.CANTIDAD_FACLIN>0 ORDER BY l.LINEA_FACLIN');
  try
    if ABloquear then
      Q.SQL.Add('FOR UPDATE');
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
      Linea.TipoIva := Q.Fields[7].AsString;
      Linea.PorcentajeIva := Q.Fields[8].AsCurrency;
      Linea.Total := Q.Fields[9].AsCurrency;
      Linea.PrecioBruto := Q.Fields[10].AsCurrency;
      Linea.Descuento := 0;
      Result := Result + [Linea];
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

procedure RestarLineaDevuelta(var ALineas: TArray<TLineaVentaPromocional>;
  const AClave, AArticulo, ASku, ALote: string; ACantidad: Currency);
var
  i: Integer;
  Restar: Currency;
begin
  i := 0;
  while (i < Length(ALineas)) and (ACantidad > 0) do
  begin
    if ((AClave <> '') and SameText(AClave, ALineas[i].Clave)) or
       ((AClave = '') and SameText(AArticulo, ALineas[i].Datos.Articulo) and
        ((ASku = '') or SameText(ASku, ALineas[i].Sku)) and
        ((ALote = '') or SameText(ALote, ALineas[i].Lote))) then
    begin
      Restar := Min(ACantidad, ALineas[i].Restante);
      ALineas[i].Restante := ALineas[i].Restante - Restar;
      ACantidad := ACantidad - Restar;
    end;
    Inc(i);
  end;
end;

const
  SQL_DEVOLUCIONES_PROMOCION =
    ' AND EXISTS (SELECT 1 FROM fza_caja_operaciones d ' +
    'WHERE d.SERIE_FAC_OPCAJA=f.SERIE_FAC AND d.NUMERO_FAC_OPCAJA=f.NUMERO_FAC ' +
    'AND d.TIPO_OPERACION_OPCAJA=''DV'' AND d.SERIE_REF_ORIGEN_OPCAJA=:serie ' +
    'AND d.NUMERO_REF_ORIGEN_OPCAJA=:numero) ';

procedure RestarLineasDevueltas(AConexion: TUniConnection;
  const ASerie, ANumero: string; var ALineas: TArray<TLineaVentaPromocional>;
  ABloquear: Boolean = True);
var
  Q: TUniQuery;
begin
  Q := ConsultaVales(AConexion, 'SELECT l.LINEA_ORIGEN_DEVOLUCION_FACLIN,' +
    'l.CODIGO_ART_FACLIN,l.CODIGO_UNIDAD_FACLIN,l.LOTE_FACLIN,' +
    '-l.CANTIDAD_FACLIN FROM fza_facturas f JOIN fza_facturas_lineas l ' +
    'ON l.SERIE_FAC_FACLIN=f.SERIE_FAC AND l.NUMERO_FAC_FACLIN=f.NUMERO_FAC ' +
    'WHERE l.CANTIDAD_FACLIN<0 AND COALESCE(l.CODIGO_ART_FACLIN,'''')<>:ajuste' +
    SQL_DEVOLUCIONES_PROMOCION + SQLRectificativaVigente('f') +
    'ORDER BY l.LINEA_ORIGEN_DEVOLUCION_FACLIN IS NULL,' +
    'f.SERIE_FAC,f.NUMERO_FAC,l.LINEA_FACLIN');
  try
    if ABloquear then
      Q.SQL.Add('FOR UPDATE');
    Q.ParamByName('ajuste').AsString := CODIGO_AJUSTE_PROMOCION_TPV;
    Q.ParamByName('serie').AsString := ASerie;
    Q.ParamByName('numero').AsString := ANumero;
    Q.Open;
    while not Q.Eof do
    begin
      RestarLineaDevuelta(ALineas, Q.Fields[0].AsString, Q.Fields[1].AsString,
        Q.Fields[2].AsString, Q.Fields[3].AsString, Q.Fields[4].AsCurrency);
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function MismaRestriccionVale(const A, B: TValePromocional): Boolean;
begin
  Result := (A.Pagina = B.Pagina) and
    (A.PorcentajeCanje = B.PorcentajeCanje) and
    SameText(A.Familia, B.Familia) and SameText(A.Articulos, B.Articulos);
end;

function ClaveRestriccionVale(const AVale: TValePromocional): string;
begin
  Result := AVale.Pagina + #1 + UpperCase(AVale.Familia) + #1 +
    UpperCase(AVale.Articulos) + #1 + CurrToStr(AVale.PorcentajeCanje);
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
      if (Restriccion.Porcentaje = AVale.PorcentajeCanje) and
         SameText(Restriccion.Familia, AVale.Familia) and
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
  Vales := LeerValesParaDevolucion(AConexion, sEmpresa, ASerieOrigen,
    ANumeroOrigen);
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
        sGrupo := ClaveRestriccionVale(Estado.Vale);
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


procedure GuardarReglaDescuentoPromocion(AConexion: TUniConnection;
  const ASerie, ANumero, ARegla: string);
var
  Q: TUniQuery;
begin
  if ARegla <> '' then
  begin
    Q := ConsultaVales(AConexion, 'UPDATE fza_facturas ' +
      'SET REGLA_PROMOCION_TPV_FAC=:regla ' +
      'WHERE SERIE_FAC=:serie AND NUMERO_FAC=:numero');
    try
      Q.ParamByName('serie').AsString := ASerie;
      Q.ParamByName('numero').AsString := ANumero;
      Q.ParamByName('regla').AsMemo := ARegla;
      Q.Execute;
    finally
      Q.Free;
    end;
  end;
end;

function EjecutarDescuento(const APagina: TPaginaExtension;
  const ALineas: TArray<TLineaPromocionTpv>;
  const AEmpresa, AAlmacen: string; AFecha: TDateTime): TArray<Currency>;
var
  Promocion: TPromocionConsultoria;
begin
  Promocion := TPromocionConsultoria.Create(nil);
  try
    Promocion.Cargar(ALineas, AEmpresa, AAlmacen, AFecha,
      APagina.ArticulosPromocion, APagina.LimitarArticulosPromocion,
      APagina.EmitirValePromocion, True);
    ProcesarPromocionConsultoria(APagina.Proyecto, Promocion, True);
    Result := Copy(Promocion.Descuentos);
  finally
    Promocion.Free;
  end;
end;

procedure LeerReglaHistorica(const ARegla: string;
  var ALineas: TArray<TLineaVentaPromocional>;
  out APagina: TPaginaExtension; var AAlmacen: string; var AFecha: TDateTime);
var
  Emision, Item: TJSONValue;
  Lineas: TJSONArray;
  Clave: string;
  i: Integer;
begin
  Emision := TJSONObject.ParseJSONValue(ARegla);
  try
    APagina.Proyecto := Emision.GetValue<string>('proyecto');
    APagina.ArticulosPromocion := Emision.GetValue<string>('articulos');
    APagina.LimitarArticulosPromocion := Emision.GetValue<Boolean>('limitar');
    APagina.EmitirValePromocion := Emision.GetValue<Boolean>('vale', False);
    AAlmacen := Emision.GetValue<string>('almacen');
    AFecha := Emision.GetValue<Double>('fecha');
    Lineas := Emision.GetValue<TJSONArray>('lineas');
    for Item in Lineas do
    begin
      Clave := Item.GetValue<string>('id');
      i := 0;
      while (i < Length(ALineas)) and (ALineas[i].Clave <> Clave) do
        Inc(i);
      if i < Length(ALineas) then
      begin
        ALineas[i].Datos.Familia := Item.GetValue<string>('familia');
        ALineas[i].Datos.Precio := Item.GetValue<Double>('precio');
        ALineas[i].Descuento := Item.GetValue<Double>('descuento');
      end;
    end;
  finally
    Emision.Free;
  end;
end;

function IdentificarPromocionAnterior(AConexion: TUniConnection;
  var ALineas: TArray<TLineaVentaPromocional>;
  const AEmpresa, AAlmacen: string; AFecha: TDateTime): TPaginaExtension;
var
  Repositorio: TRepositorioPaginas;
  Pagina: TPaginaExtension;
  Cesta: TArray<TLineaPromocionTpv>;
  Descuentos: TArray<Currency>;
  nDescuento: Currency;
  i: Integer;
  Coincide: Boolean;
begin
  Result := Default(TPaginaExtension);
  SetLength(Cesta, Length(ALineas));
  nDescuento := 0;
  for i := 0 to High(ALineas) do
  begin
    ALineas[i].Datos.Precio := ALineas[i].PrecioBruto;
    ALineas[i].Descuento := RedondearDecimales(
      ALineas[i].Datos.Cantidad * ALineas[i].PrecioBruto -
      ALineas[i].Total, 2);
    nDescuento := nDescuento + ALineas[i].Descuento;
    Cesta[i] := ALineas[i].Datos;
  end;
  if nDescuento <= 0 then
    Exit;
  Repositorio := TRepositorioPaginas.Create(AConexion, nil, '');
  try
    for Pagina in Repositorio.PromocionesTpvPublicadas do
    begin
      Descuentos := EjecutarDescuento(Pagina, Cesta, AEmpresa, AAlmacen,
        AFecha);
      Coincide := Length(Descuentos) = Length(Cesta);
      i := 0;
      while Coincide and (i < Length(Cesta)) do
      begin
        Coincide := Descuentos[i] = ALineas[i].Descuento;
        Inc(i);
      end;
      if Coincide then
      begin
        // Ante dos reglas compatibles con el ticket, no atribuirlo a una.
        if Result.Proyecto <> '' then
          Exit(Default(TPaginaExtension));
        Result := Pagina;
      end;
    end;
  finally
    Repositorio.Free;
  end;
end;

procedure SumarAjuste(var AAjustes: TArray<TAjustePromocionDevolucion>;
  const ATipo: string; AIva, AImporte: Currency);
var
  i: Integer;
  Ajuste: TAjustePromocionDevolucion;
begin
  if AImporte = 0 then
    Exit;
  i := 0;
  while (i < Length(AAjustes)) and ((AAjustes[i].TipoIva <> ATipo) or
    (AAjustes[i].PorcentajeIva <> AIva)) do
    Inc(i);
  if i < Length(AAjustes) then
    AAjustes[i].Importe := AAjustes[i].Importe + AImporte
  else
  begin
    Ajuste.TipoIva := ATipo;
    Ajuste.PorcentajeIva := AIva;
    Ajuste.Importe := AImporte;
    AAjustes := AAjustes + [Ajuste];
  end;
end;

procedure LeerCambiosAnteriores(AConexion: TUniConnection;
  const ASerie, ANumero: string; var ALineas: TArray<TLineaVentaPromocional>;
  var AAjustes: TArray<TAjustePromocionDevolucion>);
var
  Q: TUniQuery;
  Linea: TLineaVentaPromocional;
begin
  Q := ConsultaVales(AConexion, 'SELECT l.CODIGO_ART_FACLIN,' +
    'COALESCE(NULLIF(l.CODIGO_FAM_FACLIN,''''),a.CODIGO_FAM_ART),' +
    'l.CANTIDAD_FACLIN,l.PRECIO_SALIDA_FACLIN,l.TIPO_IVA_ARTICULO_FACLIN,' +
    'l.PORCENTAJE_IVA_FACLIN,l.TOTAL_FACLIN,l.ESIMP_INCL_TARIFA_FACLIN ' +
    'FROM fza_facturas f JOIN fza_facturas_lineas l ' +
    'ON l.SERIE_FAC_FACLIN=f.SERIE_FAC AND l.NUMERO_FAC_FACLIN=f.NUMERO_FAC ' +
    'LEFT JOIN fza_articulos a ON a.CODIGO_ART_ART=l.CODIGO_ART_FACLIN ' +
    'WHERE (l.CANTIDAD_FACLIN>0 OR l.CODIGO_ART_FACLIN=:ajuste) ' +
    SQL_DEVOLUCIONES_PROMOCION + SQLRectificativaVigente('f') +
    'ORDER BY f.SERIE_FAC,f.NUMERO_FAC,l.LINEA_FACLIN FOR UPDATE');
  try
    Q.ParamByName('ajuste').AsString := CODIGO_AJUSTE_PROMOCION_TPV;
    Q.ParamByName('serie').AsString := ASerie;
    Q.ParamByName('numero').AsString := ANumero;
    Q.Open;
    while not Q.Eof do
    begin
      if Q.Fields[0].AsString = CODIGO_AJUSTE_PROMOCION_TPV then
        SumarAjuste(AAjustes, Q.Fields[4].AsString, Q.Fields[5].AsCurrency,
          -Q.Fields[6].AsCurrency)
      else
      begin
        Linea := Default(TLineaVentaPromocional);
        Linea.Datos.Articulo := Q.Fields[0].AsString;
        Linea.Datos.Familia := Q.Fields[1].AsString;
        Linea.Datos.Cantidad := Q.Fields[2].AsCurrency;
        Linea.Restante := Linea.Datos.Cantidad;
        Linea.Datos.Precio := Q.Fields[3].AsCurrency;
        Linea.TipoIva := Q.Fields[4].AsString;
        Linea.PorcentajeIva := Q.Fields[5].AsCurrency;
        if not SameText(Q.Fields[7].AsString, 'S') then
          Linea.Datos.Precio := Linea.Datos.Precio *
            (1 + Linea.PorcentajeIva / 100);
        ALineas := ALineas + [Linea];
      end;
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function AplicarCambioPendiente(AConexion: TUniConnection; ALineas: TDataSet;
  var ACesta: TArray<TLineaVentaPromocional>;
  out AEntradas: TArray<TLineaVentaPromocional>;
  AIncluirEntradas: Boolean = True): Boolean;
var
  Marca: TBookmark;
  ConsultaFamilia: TUniQuery;
  Linea: TLineaVentaPromocional;
  Origen, Articulo: string;
  Cantidad: Currency;
begin
  Result := False;
  AEntradas := nil;
  ConsultaFamilia := nil;
  Marca := ALineas.GetBookmark;
  ALineas.DisableControls;
  try
    ALineas.First;
    while not ALineas.Eof do
    begin
      Articulo := Trim(ALineas.FieldByName(fcodart).AsString);
      Cantidad := ALineas.FieldByName(fcant).AsCurrency;
      if not MatchText(Articulo, ['', 'ACUENTA', 'ANTICIPO',
        CODIGO_AJUSTE_PROMOCION_TPV]) and
        (Trim(ALineas.FieldByName('VIENE_DE_DEPOSITO').AsString) = '') then
      begin
        if Cantidad < 0 then
        begin
          Origen := ALineas.FieldByName(CAMPO_LINEA_ORIGEN_DEVOLUCION).AsString;
          RestarLineaDevuelta(ACesta, Origen, Articulo,
            ALineas.FieldByName('CODIGO_UNIDAD_FACLIN').AsString,
            ALineas.FieldByName('LOTE_FACLIN').AsString, -Cantidad);
          Result := True;
        end
        else if AIncluirEntradas and (Cantidad > 0) then
        begin
          Linea := Default(TLineaVentaPromocional);
          Linea.Datos.Articulo := Articulo;
          Linea.Datos.Familia := FamiliaLineaPromocion(AConexion, ALineas,
            Articulo, ConsultaFamilia);
          Linea.Datos.Cantidad := Cantidad;
          Linea.Restante := Cantidad;
          Linea.TipoIva := ALineas.FieldByName(ftipiva).AsString;
          Linea.PorcentajeIva := ALineas.FieldByName(fporiva).AsCurrency;
          Linea.Datos.Precio := ALineas.FieldByName(fpreciosal).AsCurrency;
          if not SameText(ALineas.FieldByName(fimpcl).AsString, 'S') then
            Linea.Datos.Precio := Linea.Datos.Precio *
              (1 + Linea.PorcentajeIva / 100);
          AEntradas := AEntradas + [Linea];
        end;
      end;
      ALineas.Next;
    end;
  finally
    ConsultaFamilia.Free;
    if ALineas.BookmarkValid(Marca) then
      ALineas.GotoBookmark(Marca);
    ALineas.FreeBookmark(Marca);
    ALineas.EnableControls;
  end;
end;

function ValesCanjeadosAfectadosDevolucion(AConexion: TUniConnection;
  ALineas: TDataSet; const AEmpresa, ASerie, ANumero: string): TArray<string>;
var
  Vales: TArray<TEstadoValePromocional>;
  Antes, Despues, Entradas: TArray<TLineaVentaPromocional>;
  Grupos: TDictionary<string, Boolean>;
  Estado, Otro: TEstadoValePromocional;
  Clave: string;
  I, Emitidos, Canjeados, PermitidosAntes, PermitidosDespues: Integer;
  HayCanjeados, CambiaCesta, Afectado: Boolean;
begin
  Result := nil;
  if (ASerie = '') or (ANumero = '') then
    Exit;
  Vales := LeerValesParaDevolucion(AConexion, AEmpresa, ASerie, ANumero, False);
  HayCanjeados := False;
  for Estado in Vales do
    HayCanjeados := HayCanjeados or (Estado.Canjeado and not Estado.Anulado);
  if not HayCanjeados then
    Exit;
  Antes := LeerLineasVentaPromocional(AConexion, ASerie, ANumero, False);
  RestarLineasDevueltas(AConexion, ASerie, ANumero, Antes, False);
  Despues := Copy(Antes);
  if not AplicarCambioPendiente(AConexion, ALineas, Despues, Entradas,
    False) then
    Exit;
  CambiaCesta := False;
  for I := 0 to High(Antes) do
    CambiaCesta := CambiaCesta or (Antes[I].Restante <> Despues[I].Restante);
  if not CambiaCesta then
    Exit;

  Grupos := TDictionary<string, Boolean>.Create;
  try
    for Estado in Vales do
      if Estado.Canjeado and not Estado.Anulado then
      begin
        Clave := ClaveRestriccionVale(Estado.Vale);
        if not Grupos.TryGetValue(Clave, Afectado) then
        begin
          Emitidos := 0;
          Canjeados := 0;
          for Otro in Vales do
            if MismaRestriccionVale(Estado.Vale, Otro.Vale) then
            begin
              Inc(Emitidos);
              if Otro.Canjeado and not Otro.Anulado then
                Inc(Canjeados);
            end;
          // Si no se congeló la regla, avisar sin atribuir una pérdida exacta.
          Afectado := Estado.Vale.ReglaEmision = '';
          if not Afectado then
          begin
            PermitidosAntes := ValesPermitidosTrasDevolucion(Estado.Vale, nil,
              Antes, AEmpresa, '', 0, Emitidos);
            PermitidosDespues := ValesPermitidosTrasDevolucion(Estado.Vale,
              nil, Despues, AEmpresa, '', 0, Emitidos);
            Afectado := (PermitidosDespues < Canjeados) and
              (PermitidosDespues < PermitidosAntes);
          end;
          Grupos.Add(Clave, Afectado);
        end;
        if Afectado then
          Result := Result + [Estado.Vale.Codigo];
      end;
  finally
    Grupos.Free;
  end;
end;

function CalcularAjustesPromocionDevolucion(AConexion: TUniConnection;
  ALineas: TDataSet; const AEmpresa, ASerie, ANumero: string):
  TArray<TAjustePromocionDevolucion>;
var
  Q: TUniQuery;
  Regla, Almacen: string;
  Fecha: TDateTime;
  Pagina: TPaginaExtension;
  Lineas, Entradas, Restantes: TArray<TLineaVentaPromocional>;
  Cesta: TArray<TLineaPromocionTpv>;
  Descuentos: TArray<Currency>;
  Linea: TLineaVentaPromocional;
  Datos: TLineaPromocionTpv;
  i: Integer;
begin
  Result := nil;
  if (ASerie = '') or (ANumero = '') then
    Exit;
  Q := ConsultaVales(AConexion,
    'SELECT REGLA_PROMOCION_TPV_FAC,CODIGO_ALM_FAC,FECHA_FAC ' +
    'FROM fza_facturas WHERE CODIGO_EMP_FAC=:emp AND SERIE_FAC=:serie ' +
    'AND NUMERO_FAC=:numero');
  try
    Q.ParamByName('emp').AsString := AEmpresa;
    Q.ParamByName('serie').AsString := ASerie;
    Q.ParamByName('numero').AsString := ANumero;
    Q.Open;
    if Q.IsEmpty then
      Exit;
    Regla := Q.Fields[0].AsString;
    Almacen := Q.Fields[1].AsString;
    Fecha := Q.Fields[2].AsDateTime;
  finally
    Q.Free;
  end;
  Lineas := LeerLineasVentaPromocional(AConexion, ASerie, ANumero);
  if Regla <> '' then
    LeerReglaHistorica(Regla, Lineas, Pagina, Almacen, Fecha)
  else
    Pagina := IdentificarPromocionAnterior(AConexion, Lineas, AEmpresa,
      Almacen, Fecha);
  if Pagina.Proyecto = '' then
    Exit;

  RestarLineasDevueltas(AConexion, ASerie, ANumero, Lineas);
  if not AplicarCambioPendiente(AConexion, ALineas, Lineas, Entradas) then
    Exit;
  LeerCambiosAnteriores(AConexion, ASerie, ANumero, Lineas, Result);
  Lineas := Lineas + Entradas;
  for Linea in Lineas do
    if (Linea.Restante > 0) and (Linea.Datos.Precio > 0) then
    begin
      SumarAjuste(Result, Linea.TipoIva, Linea.PorcentajeIva,
        RedondearDecimales(Linea.Descuento *
          (Linea.Restante / Linea.Datos.Cantidad), 2));
      Datos := Linea.Datos;
      Datos.Cantidad := Linea.Restante;
      Restantes := Restantes + [Linea];
      Cesta := Cesta + [Datos];
    end;
  if Length(Cesta) > 0 then
  begin
    Descuentos := EjecutarDescuento(Pagina, Cesta, AEmpresa, Almacen, Fecha);
    for i := 0 to High(Descuentos) do
      SumarAjuste(Result, Restantes[i].TipoIva, Restantes[i].PorcentajeIva,
        -Descuentos[i]);
  end;
end;

function DescripcionAjustePromocionDevolucion: string;
begin
  Result := TextoConsultoria('Ajuste de promoción');
end;

procedure AplicarAjustesPromocionDevolucion(ALineas: TDataSet;
  const AAjustes: TArray<TAjustePromocionDevolucion>;
  const AInicializarLinea: TProc<TDataSet>);
var
  Ajuste: TAjustePromocionDevolucion;
  Marca: TBookmark;
begin
  Marca := ALineas.GetBookmark;
  ALineas.DisableControls;
  try
    for Ajuste in AAjustes do
      if Ajuste.Importe <> 0 then
      begin
        ALineas.Append;
        if Assigned(AInicializarLinea) then
          AInicializarLinea(ALineas);
        ALineas.FieldByName(fcodart).AsString := CODIGO_AJUSTE_PROMOCION_TPV;
        ALineas.FieldByName(fdesart).AsString :=
          DescripcionAjustePromocionDevolucion;
        ALineas.FieldByName('TIPO_ARTICULO_FACLIN').AsString := 'SERVICIO';
        ALineas.FieldByName('TIPO_CANTIDAD_ARTICULO_FACLIN').AsString := 'Uds';
        ALineas.FieldByName(fimpcl).AsString := 'S';
        ALineas.FieldByName(ftipiva).AsString := Ajuste.TipoIva;
        ALineas.FieldByName(fporiva).AsCurrency := Ajuste.PorcentajeIva;
        if Assigned(ALineas.FindField(CAMPO_PORCENTAJE_IVA_ORIGEN)) then
        begin
          ALineas.FieldByName(CAMPO_PORCENTAJE_IVA_ORIGEN).AsCurrency :=
            Ajuste.PorcentajeIva;
          ALineas.FieldByName(CAMPO_TIPO_IVA_ORIGEN).AsString := Ajuste.TipoIva;
        end;
        ALineas.FieldByName(fcant).AsInteger := Sign(Ajuste.Importe);
        ALineas.FieldByName(fpreciosal).AsCurrency := Abs(Ajuste.Importe);
        AplicarPrecioRepartido(ALineas, Abs(Ajuste.Importe));
        ALineas.Post;
      end;
  finally
    if ALineas.BookmarkValid(Marca) then
      ALineas.GotoBookmark(Marca);
    ALineas.FreeBookmark(Marca);
    ALineas.EnableControls;
  end;
end;

procedure CopiarDatosPrevisualizacion(AOrigen, ADestino: TClientDataSet);
var
  Datos: OleVariant;
begin
  // Leer Data del cursor original confirmaría su edición pendiente.
  ADestino.CloneCursor(AOrigen, True);
  Datos := ADestino.Data;
  ADestino.Close;
  ADestino.Data := Datos;
end;

function PrevisualizarAjustePromocionDevolucion(AConexion: TUniConnection;
  const ARepositorio: IRepositorioLecturasFactura;
  ACabecera, ALineas: TClientDataSet; const AEmpresa, ASerie, ANumero: string;
  AFecha: TDateTime; out AImporte, ATotal: Currency): Boolean;
var
  Cabecera, Lineas: TClientDataSet;
  Ajustes: TArray<TAjustePromocionDevolucion>;
  Ajuste: TAjustePromocionDevolucion;
  Campo: TField;
  Documento: TDocumentoOrigenDevolucionCaja;
  Totales: TFacturaTotales;
  NumeroLinea: Integer;
  HayAjuste: Boolean;
begin
  Result := False;
  AImporte := 0;
  ATotal := 0;
  if (ASerie = '') or (ANumero = '') or not ACabecera.Active or
     ACabecera.IsEmpty or not ALineas.Active or ALineas.IsEmpty then
    Exit;

  Lineas := TClientDataSet.Create(nil);
  try
    // Se consulta la cesta publicada por el cálculo de la rejilla.
    // El cursor y la fila de escaneo deben permanecer disponibles.
    CopiarDatosPrevisualizacion(ALineas, Lineas);
    if not HayLineasNegativasVenta(Lineas) then
      Exit;
    Ajustes := CalcularAjustesPromocionDevolucion(AConexion, Lineas,
      AEmpresa, ASerie, ANumero);
    HayAjuste := False;
    for Ajuste in Ajustes do
      HayAjuste := HayAjuste or (Ajuste.Importe <> 0);
    if not HayAjuste then
      Exit;

    Cabecera := TClientDataSet.Create(nil);
    try
      CopiarDatosPrevisualizacion(ACabecera, Cabecera);
      if Cabecera.IsEmpty then
        Cabecera.Append
      else
        Cabecera.Edit;
      for Campo in ACabecera.Fields do
        if Campo.FieldKind = fkData then
          Cabecera.FieldByName(Campo.FieldName).Value := Campo.Value;
      Cabecera.Post;
      EscribirFechaCabeceraVenta(Cabecera, AFecha);
      if not SameText(Cabecera.FieldByName('CODIGO_EMP_FAC').AsString,
        AEmpresa) then
      begin
        Documento := ResolverDocumentoDevolucionCajaUniDAC(AConexion,
          ASerie, ANumero);
        CopiarEmisorDevolucionCajaUniDAC(AConexion, Documento, Cabecera);
      end;

      NumeroLinea := 0;
      AplicarAjustesPromocionDevolucion(Lineas, Ajustes,
        procedure(ALinea: TDataSet)
        begin
          Inc(NumeroLinea);
          ALinea.FieldByName(fserielin).AsString := CODIGO_AJUSTE_PROMOCION_TPV;
          ALinea.FieldByName(fnrofaclin).AsString := '0';
          ALinea.FieldByName(fnrolin).AsString := Format('%.4d', [NumeroLinea]);
        end);
      Totales := TFacturaTotales.Create(AConexion, ARepositorio,
        Cabecera, Lineas);
      try
        Result := Totales.ProcesarFacturaCompleta and
          not Totales.CalculoOmitido;
        if Result then
        begin
          ATotal := Totales.Totales.TotalLiquido;
          for Ajuste in Ajustes do
            AImporte := AImporte + Ajuste.Importe;
        end;
      finally
        Totales.Free;
      end;
    finally
      Cabecera.Free;
    end;
  finally
    Lineas.Free;
  end;
end;

procedure ValidarAjustesPromocionDevolucion(AConexion: TUniConnection;
  ALineas: TDataSet; const AEmpresa, ASerie, ANumero: string);
var
  Diferencias: TArray<TAjustePromocionDevolucion>;
  Ajuste: TAjustePromocionDevolucion;
  Marca: TBookmark;
begin
  if (ASerie = '') or (ANumero = '') then
    Exit;
  Diferencias := CalcularAjustesPromocionDevolucion(AConexion, ALineas,
    AEmpresa, ASerie, ANumero);
  Marca := ALineas.GetBookmark;
  ALineas.DisableControls;
  try
    ALineas.First;
    while not ALineas.Eof do
    begin
      if ALineas.FieldByName(fcodart).AsString = CODIGO_AJUSTE_PROMOCION_TPV then
        SumarAjuste(Diferencias, ALineas.FieldByName(ftipiva).AsString,
          ALineas.FieldByName(fporiva).AsCurrency,
          -ALineas.FieldByName(ftotciva).AsCurrency);
      ALineas.Next;
    end;
  finally
    if ALineas.BookmarkValid(Marca) then
      ALineas.GotoBookmark(Marca);
    ALineas.FreeBookmark(Marca);
    ALineas.EnableControls;
  end;
  for Ajuste in Diferencias do
    if Ajuste.Importe <> 0 then
      raise EValidacionBBDD.Create(TextoConsultoria(
        'Ha cambiado el ajuste de promoción. Abra el cobro de nuevo.'));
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

