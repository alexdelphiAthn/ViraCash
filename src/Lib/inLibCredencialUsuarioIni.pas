{******************************************************************************}
{                                                                              }
{  Módulo:       inLibCredencialUsuarioIni                                    }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       24/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Persiste la contraseña recordada del usuario mediante DPAPI y migra el    }
{    antiguo PasswordEn cifrado con AES.                                       }
{******************************************************************************}
unit inLibCredencialUsuarioIni;

interface

type
  TOpcionesEntrada = record
    ExigirClave: Boolean;
    RecordarUsuario: Boolean;
    ArranqueAutomatico: Boolean;
    RecordarContrasena: Boolean;
    Usuario: string;
  end;

procedure ExigirClaveAlEntrar(const ARutaIni: string; AExigir: Boolean);
function LeerOpcionesEntrada(const ARutaIni: string): TOpcionesEntrada;
procedure GuardarOpcionesEntrada(const ARutaIni, AUsuario: string;
  ARecordar, AAutomatica, ACambioUsuario, ACambioArranque: Boolean);
function CargarContrasenaUsuarioRecordada(
  const ARutaIni: string): string;
procedure GuardarContrasenaUsuarioRecordada(
  const ARutaIni: string;
  const AContrasena: string);
procedure EliminarContrasenaUsuarioRecordada(
  const ARutaIni: string);

implementation

uses
  inLibConfiguracionIni,
  inLibMsgComun,
  System.Hash, System.IniFiles,
  System.SysUtils,
  inLibCifrado,
  inLibProteccionCredenciales;

resourcestring
  SErrorEscribirContrasenaProtegidaIni =
    'No se pudo escribir la contraseña protegida en el INI (%d/%d bytes).';
  SErrorVerificarContrasenaProtegidaIni =
    'No se pudo verificar la contraseña protegida del INI.';
  SErrorRetirarContrasenaLegadaIni =
    'No se pudo retirar PasswordEn del INI de usuario.';
  SErrorContrasenaRecordadaVacia =
    'La contraseña recordada no puede estar vacía.';
  SErrorBorrarContrasenaRecordadaIni =
    'No se pudo borrar la contraseña recordada del INI.';

const
  SECCION_USUARIO = 'UserInfo';
  CLAVE_ARRANQUE_CONFIRMADO = 'ArranqueConfirmado';
  CLAVE_CONTRASENA_LEGADA = 'PasswordEn';
  CLAVE_CONTRASENA_PROTEGIDA = 'PasswordDpapi';

procedure ComprobarRutaIni(const ARutaIni: string);
begin
  if Trim(ARutaIni) = '' then
  begin
    raise EArgumentException.Create(
      STextoLaRutaDelIniDeUsuarioNoComun);
  end;
end;

// Autorizar un perfil no autoriza sus copias ni otra cuenta o conexión.
function IdentificadorArranque(AIni: TCustomIniFile;
  const AUsuario: string): string;
const
  CAMPOS: array[0..9] of string = ('Motor', 'HostName', 'Puerto', 'Database',
    'Schema', 'User', 'ssh', 'hostssh', 'portssh', 'userssh');
var
  Campo, Texto: string;
begin
  Texto := LowerCase(ExpandFileName(AIni.FileName)) + #0 + Trim(AUsuario);
  for Campo in CAMPOS do
    Texto := Texto + #0 + Trim(AIni.ReadString('ConnData', Campo, ''));
  Result := THashSHA2.GetHashString(Texto);
end;

procedure ExigirClaveAlEntrar(const ARutaIni: string; AExigir: Boolean);
var
  Ini: TIniFile;
begin
  ComprobarRutaIni(ARutaIni);
  Ini := TIniFile.Create(ARutaIni);
  try
    Ini.WriteBool(SECCION_USUARIO, 'ExigirClave', AExigir);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

function LeerOpcionesEntrada(const ARutaIni: string): TOpcionesEntrada;
var
  oIni: TCustomIniFile;
begin
  NormalizarFormatoIni(ARutaIni);
  oIni := AbrirPerfilIniLectura(ARutaIni);
  try
    Result.ExigirClave := oIni.ReadBool(SECCION_USUARIO, 'ExigirClave', False);
    Result.RecordarUsuario := SameText(oIni.ReadString(SECCION_USUARIO,
      'RememberUser', 'No'), 'Yes');
    Result.RecordarContrasena := SameText(oIni.ReadString(SECCION_USUARIO,
      'RememberPassword', 'No'), 'Yes');
    Result.Usuario := '';
    if Result.RecordarUsuario then
      Result.Usuario := oIni.ReadString(SECCION_USUARIO, 'NomUser', '');
    Result.ArranqueAutomatico := (Trim(Result.Usuario) <> '') and
      Result.RecordarContrasena and SameText(oIni.ReadString(SECCION_USUARIO,
        'AutoLogin', 'No'), 'Yes') and
      (oIni.ReadString(SECCION_USUARIO, CLAVE_ARRANQUE_CONFIRMADO, '') =
       IdentificadorArranque(oIni, Result.Usuario));
  finally
    oIni.Free;
  end;
end;

procedure GuardarOpcionesEntrada(const ARutaIni, AUsuario: string;
  ARecordar, AAutomatica, ACambioUsuario, ACambioArranque: Boolean);
var
  oIni: TIniFile;
  Confirmacion: string;
  Autorizar: Boolean;

  procedure GuardarOpcion(const AClave: string; AMarcada, ACambiada: Boolean);
  begin
    if not AMarcada then
      oIni.WriteString(SECCION_USUARIO, AClave, 'No')
    else if ACambiada then
      oIni.WriteString(SECCION_USUARIO, AClave, 'Yes');
  end;

begin
  oIni := TIniFile.Create(ARutaIni);
  try
    // Una opción heredada puede haberse desactivado con el diálogo abierto.
    GuardarOpcion('RememberUser', ARecordar, ACambioUsuario);
    if ARecordar and SameText(oIni.ReadString(SECCION_USUARIO,
      'RememberUser', 'No'), 'Yes') then
      oIni.WriteString(SECCION_USUARIO, 'NomUser', AUsuario)
    else
      oIni.DeleteKey(SECCION_USUARIO, 'NomUser');
    Confirmacion := IdentificadorArranque(oIni, AUsuario);
    Autorizar := AAutomatica and (Trim(AUsuario) <> '') and
      (oIni.ReadString(SECCION_USUARIO, 'NomUser', '') = AUsuario) and
      SameText(oIni.ReadString(SECCION_USUARIO, 'RememberPassword', 'No'),
        'Yes') and (ACambioArranque or
      (oIni.ReadString(SECCION_USUARIO, CLAVE_ARRANQUE_CONFIRMADO, '') =
       Confirmacion));
    if Autorizar and ACambioArranque then
      oIni.WriteString(SECCION_USUARIO, CLAVE_ARRANQUE_CONFIRMADO,
        Confirmacion)
    else if not Autorizar then
      oIni.DeleteKey(SECCION_USUARIO, CLAVE_ARRANQUE_CONFIRMADO);
    GuardarOpcion('AutoLogin', Autorizar, ACambioArranque);
  finally
    oIni.Free;
  end;
end;

procedure ComprobarContrasenaProtegida(
  const AIni: TIniFile;
  const ADatoProtegido: string;
  const AContrasena: string);
var
  sGuardado: string;
begin
  sGuardado := AIni.ReadString(
    SECCION_USUARIO,
    CLAVE_CONTRASENA_PROTEGIDA,
    '');
  if sGuardado <> ADatoProtegido then
  begin
    raise EInOutError.CreateFmt(
      SErrorEscribirContrasenaProtegidaIni,
      [Length(sGuardado), Length(ADatoProtegido)]);
  end;
  if DesprotegerSecretoUsuario(sGuardado) <> AContrasena then
  begin
    raise EInOutError.Create(SErrorVerificarContrasenaProtegidaIni);
  end;
end;

procedure EliminarClaveLegada(const AIni: TIniFile);
begin
  AIni.DeleteKey(SECCION_USUARIO, CLAVE_CONTRASENA_LEGADA);
  AIni.UpdateFile;
  if AIni.ValueExists(SECCION_USUARIO, CLAVE_CONTRASENA_LEGADA) then
  begin
    raise EInOutError.Create(SErrorRetirarContrasenaLegadaIni);
  end;
end;

procedure GuardarContrasenaProtegida(
  const AIni: TIniFile;
  const AContrasena: string);
var
  sProtegido: string;
begin
  if AContrasena = '' then
  begin
    raise EArgumentException.Create(SErrorContrasenaRecordadaVacia);
  end;
  sProtegido := ProtegerSecretoUsuario(AContrasena);
  AIni.WriteString(
    SECCION_USUARIO,
    CLAVE_CONTRASENA_PROTEGIDA,
    sProtegido);
  AIni.UpdateFile;
  ComprobarContrasenaProtegida(
    AIni,
    sProtegido,
    AContrasena);
  EliminarClaveLegada(AIni);
end;

function DescifrarContrasenaLegada(
  const ADatoCifrado: string): string;
begin
  Result := DescifrarAES(ADatoCifrado);
  // DescifrarAES valida cada formato con su propia clave. Recifrar con
  // CifrarAES usa el formato actual y no coincide con el legado valido.
  if Result = '' then
  begin
    raise EConvertError.Create(
      STextoPasswordenNoContieneUnaContrasenaAesValidaComun);
  end;
end;

function CargarContrasenaUsuarioRecordada(
  const ARutaIni: string): string;
var
  oIni: TCustomIniFile;
  sLegado: string;
  sProtegido: string;
begin
  ComprobarRutaIni(ARutaIni);
  Result := '';
  oIni := AbrirPerfilIniLectura(ARutaIni);
  try
    sProtegido := oIni.ReadString(
      SECCION_USUARIO,
      CLAVE_CONTRASENA_PROTEGIDA,
      '');
    sLegado := oIni.ReadString(
      SECCION_USUARIO,
      CLAVE_CONTRASENA_LEGADA,
      '');
    if sProtegido <> '' then
    begin
      try
        Result := DesprotegerSecretoUsuario(sProtegido);
      except
        if sLegado = '' then
        begin
          raise;
        end;
        Result := DescifrarContrasenaLegada(sLegado);
        if oIni is TIniFile then
          GuardarContrasenaProtegida(TIniFile(oIni), Result);
      end;
      if (oIni is TIniFile) and oIni.ValueExists(
        SECCION_USUARIO,
        CLAVE_CONTRASENA_LEGADA) then
      begin
        EliminarClaveLegada(TIniFile(oIni));
      end;
    end
    else if sLegado <> '' then
    begin
      Result := DescifrarContrasenaLegada(sLegado);
      if oIni is TIniFile then
        GuardarContrasenaProtegida(TIniFile(oIni), Result);
    end;
  finally
    FreeAndNil(oIni);
  end;
end;

procedure GuardarContrasenaUsuarioRecordada(
  const ARutaIni: string;
  const AContrasena: string);
var
  oIni: TIniFile;
begin
  ComprobarRutaIni(ARutaIni);
  oIni := TIniFile.Create(ARutaIni);
  try
    GuardarContrasenaProtegida(oIni, AContrasena);
  finally
    FreeAndNil(oIni);
  end;
end;

procedure EliminarContrasenaUsuarioRecordada(
  const ARutaIni: string);
var
  oIni: TIniFile;
begin
  ComprobarRutaIni(ARutaIni);
  oIni := TIniFile.Create(ARutaIni);
  try
    oIni.DeleteKey(SECCION_USUARIO, CLAVE_CONTRASENA_PROTEGIDA);
    oIni.DeleteKey(SECCION_USUARIO, CLAVE_CONTRASENA_LEGADA);
    oIni.UpdateFile;
    if oIni.ValueExists(
        SECCION_USUARIO,
        CLAVE_CONTRASENA_PROTEGIDA) or
      oIni.ValueExists(
        SECCION_USUARIO,
        CLAVE_CONTRASENA_LEGADA) then
    begin
      raise EInOutError.Create(SErrorBorrarContrasenaRecordadaIni);
    end;
  finally
    FreeAndNil(oIni);
  end;
end;

end.
