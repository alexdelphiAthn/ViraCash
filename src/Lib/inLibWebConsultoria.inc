{ Sesión HTTP y respuestas JSON para formularios de Consultoría. }

constructor TWebConsultoria.Crear(AMotor: TatCustomScripter;
  const AAmbito: string);
begin
  inherited Create(AMotor);
  FAmbito := AAmbito;
  AMotor.DefineClassByRTTI(TWebConsultoria, '', [mvPublished]);
  AMotor.AddObject('Web', Self);
end;

destructor TWebConsultoria.Destroy;
begin
  FEnvio.Free;
  FRespuesta.Free;
  FCliente.Free;
  inherited;
end;

procedure TWebConsultoria.Conectar(const AOrigen: string);
var
  oURI: TURI;
begin
  FreeAndNil(FCliente);
  FreeAndNil(FEnvio);
  FreeAndNil(FRespuesta);
  FOrigen := '';
  oURI := TURI.Create(AOrigen);
  if (oURI.Host = '') or (oURI.UserName <> '') or
     (oURI.Password <> '') or (oURI.Query <> '') or
     (oURI.Fragment <> '') or
     ((oURI.Path <> '') and (oURI.Path <> '/')) or
     (Pos('\', AOrigen) > 0) or
     not ((oURI.Scheme = 'https') or
       ((oURI.Scheme = 'http') and (oURI.Host = '127.0.0.1'))) then
    raise EArgumentException.Create(TextoConsultoria(
      'Indique un origen HTTPS sin ruta ni credenciales.'));
  FOrigen := AOrigen.TrimRight(['/']);
  FCliente := THTTPClient.Create;
  FCliente.AllowCookies := True;
  FCliente.HandleRedirects := False;
  FCliente.ConnectionTimeout := 10000;
  FCliente.ResponseTimeout := 60000;
end;

function TWebConsultoria.Destino(const ARuta: string): string;
begin
  if (FOrigen = '') or not StartsStr('/', ARuta) or
     StartsStr('//', ARuta) or (Pos('\', ARuta) > 0) then
    raise EArgumentException.Create(TextoConsultoria(
      'Revise el origen y la ruta de la petición.'));
  Result := FOrigen + ARuta;
end;

function TWebConsultoria.Referencia: string;
begin
  Result := 'ViraCash/Consultoria/' +
    THashSHA2.GetHashString(FAmbito + #0 + Destino('/'));
end;

procedure TWebConsultoria.GuardarAcceso(const AUsuario, AClave: string);
begin
  if (Trim(AUsuario) = '') or (AClave = '') or
     (Pos(#10, AUsuario) > 0) then
    raise EArgumentException.Create(TextoConsultoria(
      'Escriba el usuario y la contraseña.'));
  GuardarCredencialConexionWindows(Referencia, AUsuario,
    AUsuario + #10 + AClave);
end;

procedure TWebConsultoria.OlvidarAcceso;
begin
  EliminarCredencialConexionWindows(Referencia);
  Conectar(Copy(FOrigen, 1, Length(FOrigen)));
end;

function TWebConsultoria.Acceso(out AClave: string): string;
var
  sAcceso: string;
  i: Integer;
begin
  Result := '';
  AClave := '';
  if LeerCredencialConexionWindows(Referencia, sAcceso) then
  begin
    i := Pos(#10, sAcceso);
    if i > 1 then
    begin
      Result := Copy(sAcceso, 1, i - 1);
      AClave := Copy(sAcceso, i + 1, MaxInt);
    end;
  end;
end;

function TWebConsultoria.Usuario: string;
var
  sClave: string;
begin
  Result := Acceso(sClave);
end;

procedure TWebConsultoria.Credenciales(
  const ACampoUsuario, ACampoClave: string);
var
  sUsuario, sClave: string;
begin
  sUsuario := Acceso(sClave);
  if sUsuario = '' then
    raise EInvalidOpException.Create(TextoConsultoria(
      'Configure primero las credenciales de la web.'));
  Campo(ACampoUsuario, sUsuario);
  Campo(ACampoClave, sClave);
end;

procedure TWebConsultoria.Preparar;
begin
  FreeAndNil(FEnvio);
  FEnvio := TMultipartFormData.Create;
end;

procedure TWebConsultoria.Campo(const ANombre, AValor: string);
begin
  if not Assigned(FEnvio) then
    Preparar;
  FEnvio.AddField(ANombre, AValor);
end;

function TWebConsultoria.HuellaArchivo(const ARuta: string): string;
begin
  Result := '';
  if FileExists(ARuta) then
    Result := LowerCase(THashSHA2.GetHashStringFromFile(ARuta));
end;

procedure TWebConsultoria.Imagen(const ANombre, ARuta: string);
begin
  if not MatchText(ExtractFileExt(ARuta),
    ['.jpg', '.jpeg', '.png', '.webp']) or not FileExists(ARuta) then
    raise EArgumentException.Create(TextoConsultoria(
      'No se encuentra el original JPG, PNG o WebP.'));
  if not Assigned(FEnvio) then
    Preparar;
  FEnvio.AddFile(ANombre, ARuta);
end;

procedure TWebConsultoria.Recibir(const ARespuesta: IHTTPResponse);
var
  sError: string;
begin
  FreeAndNil(FRespuesta);
  FRespuesta := TJSONObject.ParseJSONValue(
    ARespuesta.ContentAsString(TEncoding.UTF8));
  if (ARespuesta.StatusCode < 200) or (ARespuesta.StatusCode >= 300) or
     not Assigned(FRespuesta) then
  begin
    sError := Texto('error');
    if sError = '' then
      sError := Format(TextoConsultoria(
        'Respuesta web no válida (HTTP %d).'), [ARespuesta.StatusCode]);
    raise EInvalidOpException.Create(sError);
  end;
end;

procedure TWebConsultoria.Leer(const ARuta: string);
begin
  Recibir(FCliente.Get(Destino(ARuta)));
end;

procedure TWebConsultoria.Enviar(const ARuta: string);
begin
  if not Assigned(FEnvio) then
    Preparar;
  try
    Recibir(FCliente.Post(Destino(ARuta), FEnvio));
  finally
    FreeAndNil(FEnvio);
  end;
end;

function TWebConsultoria.Texto(const ARuta: string): string;
var
  oValor: TJSONValue;
begin
  Result := '';
  if Assigned(FRespuesta) then
  begin
    oValor := FRespuesta.FindValue(ARuta);
    if Assigned(oValor) and not (oValor is TJSONNull) then
      Result := oValor.Value;
  end;
end;

function TWebConsultoria.Cantidad(const ARuta: string): Integer;
var
  oValor: TJSONValue;
begin
  Result := 0;
  if Assigned(FRespuesta) then
  begin
    oValor := FRespuesta.FindValue(ARuta);
    if oValor is TJSONArray then
      Result := TJSONArray(oValor).Count;
  end;
end;
