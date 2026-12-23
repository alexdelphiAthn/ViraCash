{******************************************************************************}
{                                                                              }
{  Módulo:       inLibConfiguracionIni                                         }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       28/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Lectura, escritura y resolución del INI principal de la aplicación.       }
{******************************************************************************}
unit inLibConfiguracionIni;

interface

uses
  System.IniFiles;

// Perfil INI posicional ('viracash_bazar.ini'), antes o después de los
// conmutadores; vacío si no hay. Quien relanza ViraCash lo reenvía
// para no caer en el perfil por defecto (FZ-ISSUE-329). Escrito sin
// extensión ('viracash_bazar') es el mismo perfil: se le añade '.ini'.
function ParametroPerfilIni(const AParametro: string): string;
// Perfil de esta ejecución: el de la línea de órdenes o, si no hay, el
// elegido en el selector de arranque (FijarPerfilSesion).
function PerfilIniArranque: string;
// Solo el de la línea de órdenes: «vcash.exe archivo.ini».
function PerfilIniLineaOrdenes: string;
// FZ-ISSUE-1322. Perfil elegido en el selector al arrancar. Se fija una
// vez, antes de abrir ninguna conexión, y desde entonces todo el proceso
// lo resuelve como si viniera en la línea de órdenes.
procedure FijarPerfilSesion(const ANombre: string);
// Perfil «Perfil=» del vcash.arranque.ini junto al ejecutable (lo deja
// el instalador); vacío si no hay.
function LeerPerfilArranque(const AEjecutable: string): string;
// FZ-ISSUE-1322. Perfil por defecto que el usuario de Windows eligió
// para este ejecutable. Vacío si no eligió ninguno o si ese perfil ya no
// existe en ADirectorio.
function LeerPerfilPredeterminado(
  const ADirectorio, AEjecutable: string): string;
procedure GuardarPerfilPredeterminado(
  const ADirectorio, AEjecutable, ANombre: string);
procedure QuitarPerfilPredeterminado(
  const ADirectorio, AEjecutable: string);
// Orden: parámetro, perfil por defecto del usuario, vcash.arranque.ini y,
// si no hay nada, <ejecutable>.ini.
function ConstruirRutaIni(
  const ADirectorio: string;
  const AEjecutable: string;
  const AParametro: string): string;
function RutaIniAplicacion(
  const ADirectorio: string): string;
// FZ-ISSUE-1321. El perfil vive en la carpeta de cada usuario de Windows
// y el instalador solo escribe el de una cuenta. Para las demás deja una
// copia en «perfiles», junto al ejecutable: la primera vez que una cuenta
// arranca sin su perfil se le copia desde ahí. Sin esa copia arrancaba
// con la conexión por defecto, la de otra instalación.
function RutaPerfilInstalado(
  const AEjecutable, ARutaIni: string): string;
procedure AprovisionarPerfilInstalado(
  const AEjecutable, ARutaIni: string);
function LeerCadenaIni(
  const ASeccion: string;
  const AClave: string;
  const AValorPredeterminado: string;
  const ADirectorio: string): string;
procedure EscribirCadenaIni(
  const ASeccion: string;
  const AClave: string;
  const AValor: string;
  const ADirectorio: string);
procedure EscribirCadenaEnIni(
  const ARutaIni, ASeccion, AClave, AValor: string);
// Deja el INI en el formato que entiende la API de perfiles de Windows
// (TIniFile): fines de línea CR+LF y, si traía BOM UTF-8, UTF-16 con BOM.
// No toca un archivo que ya está bien ni uno que no existe.
procedure NormalizarFormatoIni(const ARutaIni: string);
function PerfilIniSoloLectura(const ARutaIni: string): Boolean;

function AbrirPerfilIniLectura(const ARutaIni: string): TCustomIniFile;

implementation

uses
  inLibMsgComun,
  System.Classes, System.IOUtils, System.SysUtils,
  Winapi.Windows;

// Se avisa antes de conectar: todavía no hay catálogo de traducciones.
resourcestring
  SErrorCopiarPerfilInstalado =
    'No se pudo preparar el perfil %s para este usuario de Windows: %s';
  SErrorPerfilSesionYaElegido =
    'El perfil de conexión de esta ejecución ya está elegido.';

const
  CODEPAGE_UTF8 = 65001;
  CARPETA_PERFILES = 'perfiles';
  // Sin extensión .ini para que no aparezca en la lista de perfiles.
  ARCHIVO_PREDETERMINADO = 'perfil_predeterminado.cfg';
  SECCION_PREDETERMINADO = 'Predeterminado';

var
  // FZ-ISSUE-1322. Única variable de unidad: el perfil elegido en el
  // selector vale para todo el proceso y se fija una sola vez.
  GPerfilSesion: string;

// La API de perfiles de Windows solo toma CR+LF como fin de línea. Un INI
// escrito por otra herramienta con CR+CR+LF (Python en modo texto con
// '\r\n'), CR o LF sueltos queda con claves pegadas al reescribirlo:
// «PoolMax=30» + «Schema=» acaba en «PoolMax=30<CR>Schema=». Con BOM
// UTF-8 la API no reconoce la primera sección y la duplica al final
// (FZ-ISSUE-945).
function NormalizarFinesLineaIni(const ATexto: string): string;
begin
  Result := ATexto;
  while Pos(#13#13#10, Result) > 0 do
    Result := StringReplace(
      Result,
      #13#13#10,
      #13#10,
      [rfReplaceAll]);
  Result := AdjustLineBreaks(Result, tlbsCRLF);
  if (Result <> '') and
     not Result.EndsWith(#13#10) then
    Result := Result + #13#10;
end;

function PerfilIniSoloLectura(const ARutaIni: string): Boolean;
var
  Archivo: THandle;
begin
  Result := False;
  if FileExists(ARutaIni) then
  begin
    // El atributo por sí solo no detecta los permisos de la carpeta.
    Archivo := CreateFile(PChar(ARutaIni), GENERIC_WRITE,
      FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE,
      nil, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0);
    Result := Archivo = INVALID_HANDLE_VALUE;
    if not Result then
      CloseHandle(Archivo);
  end;
end;

procedure NormalizarFormatoIni(const ARutaIni: string);
var
  aBytes: TBytes;
  bCambiarCodificacion: Boolean;
  iPreambulo: Integer;
  oCodificacion: TEncoding;
  oDestino: TEncoding;
  sNormalizado: string;
  sTexto: string;
begin
  if (Trim(ARutaIni) <> '') and
     FileExists(ARutaIni) then
  begin
    aBytes := TFile.ReadAllBytes(ARutaIni);
    oCodificacion := nil;
    iPreambulo := TEncoding.GetBufferEncoding(
      aBytes,
      oCodificacion,
      TEncoding.Default);
    sTexto := oCodificacion.GetString(
      aBytes,
      iPreambulo,
      Length(aBytes) - iPreambulo);
    sNormalizado := NormalizarFinesLineaIni(sTexto);
    // UTF-16 conserva cualquier carácter y la API lo lee sin conversión.
    bCambiarCodificacion :=
      (iPreambulo > 0) and
      (oCodificacion.CodePage = CODEPAGE_UTF8);
    if bCambiarCodificacion then
      oDestino := TEncoding.Unicode
    else
      oDestino := oCodificacion;
    if (bCambiarCodificacion or (sNormalizado <> sTexto)) and
       not PerfilIniSoloLectura(ARutaIni) then
    begin
      if iPreambulo > 0 then
        aBytes := oDestino.GetPreamble + oDestino.GetBytes(sNormalizado)
      else
        aBytes := oDestino.GetBytes(sNormalizado);
      TFile.WriteAllBytes(ARutaIni, aBytes);
    end;
  end;
end;

function AbrirPerfilIniLectura(const ARutaIni: string): TCustomIniFile;
begin
  // FZ-ISSUE-1731. Windows omite la primera sección si hay BOM UTF-8.
  // En un perfil protegido solo podemos interpretarlo en memoria.
  if PerfilIniSoloLectura(ARutaIni) then
    Result := TMemIniFile.Create(ARutaIni)
  else
    Result := TIniFile.Create(ARutaIni);
end;

function EsNombrePerfilValido(const ANombre: string): Boolean;
begin
  Result := (ANombre <> '') and
    (ExtractFileName(ANombre) = ANombre) and
    (Pos(':', ANombre) = 0) and
    SameText(ExtractFileExt(ANombre), '.ini');
end;

function LeerPerfilArranque(const AEjecutable: string): string;
var
  sRuta: string;
  oIni: TIniFile;
begin
  Result := '';
  sRuta := ChangeFileExt(AEjecutable, '.arranque.ini');
  if FileExists(sRuta) then
  begin
    oIni := TIniFile.Create(sRuta);
    try
      Result := Trim(oIni.ReadString('Arranque', 'Perfil', ''));
    finally
      oIni.Free;
    end;
    if (Result <> '') and
       not EsNombrePerfilValido(Result) then
      raise EConvertError.Create(
        STextoElPerfilDeArranqueDebeSerUnComun);
  end;
end;

function RutaArchivoPredeterminado(const ADirectorio: string): string;
begin
  Result := TPath.Combine(ADirectorio, ARCHIVO_PREDETERMINADO);
end;

// Cada instalación (DEMO, DEMO 2, comercial) tiene su propio defecto.
function ClavePredeterminado(const AEjecutable: string): string;
begin
  Result := UpperCase(ExpandFileName(AEjecutable));
end;

function LeerPerfilPredeterminado(
  const ADirectorio, AEjecutable: string): string;
var
  oIni: TIniFile;
  sRuta: string;
begin
  Result := '';
  sRuta := RutaArchivoPredeterminado(ADirectorio);
  if FileExists(sRuta) then
  begin
    oIni := TIniFile.Create(sRuta);
    try
      Result := Trim(oIni.ReadString(
        SECCION_PREDETERMINADO,
        ClavePredeterminado(AEjecutable),
        ''));
    finally
      oIni.Free;
    end;
    // Un defecto que no se puede usar no debe llevar a otro perfil.
    if not EsNombrePerfilValido(Result) or
       not FileExists(TPath.Combine(ADirectorio, Result)) then
      Result := '';
  end;
end;

procedure GuardarPerfilPredeterminado(
  const ADirectorio, AEjecutable, ANombre: string);
var
  oIni: TIniFile;
begin
  if not EsNombrePerfilValido(ANombre) then
    raise EArgumentException.Create(
      STextoElPerfilDeArranqueDebeSerUnComun);
  ForceDirectories(ADirectorio);
  oIni := TIniFile.Create(RutaArchivoPredeterminado(ADirectorio));
  try
    oIni.WriteString(
      SECCION_PREDETERMINADO,
      ClavePredeterminado(AEjecutable),
      ANombre);
  finally
    oIni.Free;
  end;
end;

procedure QuitarPerfilPredeterminado(
  const ADirectorio, AEjecutable: string);
var
  bVacio: Boolean;
  oClaves: TStringList;
  oIni: TIniFile;
  sRuta: string;
begin
  sRuta := RutaArchivoPredeterminado(ADirectorio);
  if FileExists(sRuta) then
  begin
    oClaves := TStringList.Create;
    try
      oIni := TIniFile.Create(sRuta);
      try
        oIni.DeleteKey(
          SECCION_PREDETERMINADO,
          ClavePredeterminado(AEjecutable));
        oIni.ReadSection(SECCION_PREDETERMINADO, oClaves);
      finally
        oIni.Free;
      end;
      bVacio := oClaves.Count = 0;
    finally
      oClaves.Free;
    end;
    // FZ-ISSUE-1326: sin entradas de ninguna instalación el archivo
    // sobra; quedaba con solo la cabecera [Predeterminado].
    if bVacio and not System.SysUtils.DeleteFile(sRuta) then
      RaiseLastOSError;
  end;
end;

function ParametroPerfilIni(const AParametro: string): string;
begin
  Result := Trim(AParametro);
  if (Result <> '') and CharInSet(Result[1], ['/', '-']) then
    Result := ''
  // Tomado tal cual, el nombre sin extensión no encontraba el perfil y se
  // creaba otro con la conexión por defecto: la licencia se registraba
  // contra una base que no era la del perfil.
  else if (Result <> '') and (ExtractFileExt(Result) = '') then
    Result := Result + '.ini';
end;

function PerfilIniLineaOrdenes: string;
var
  i: Integer;
begin
  Result := '';
  i := 1;
  while (i <= ParamCount) and (Result = '') do
  begin
    Result := ParametroPerfilIni(ParamStr(i));
    Inc(i);
  end;
end;

function PerfilIniArranque: string;
begin
  Result := PerfilIniLineaOrdenes;
  if Result = '' then
    Result := GPerfilSesion;
end;

procedure FijarPerfilSesion(const ANombre: string);
begin
  if not EsNombrePerfilValido(ANombre) then
    raise EArgumentException.Create(
      STextoElPerfilDeArranqueDebeSerUnComun);
  if (GPerfilSesion <> '') and
     not SameText(GPerfilSesion, ANombre) then
    raise EInvalidOpException.Create(SErrorPerfilSesionYaElegido);
  GPerfilSesion := ANombre;
end;

function ConstruirRutaIni(
  const ADirectorio: string;
  const AEjecutable: string;
  const AParametro: string): string;
var
  sParametro: string;
  sNombreFichero: string;
begin
  sParametro := ParametroPerfilIni(AParametro);
  if sParametro = '' then
    sParametro := LeerPerfilPredeterminado(ADirectorio, AEjecutable);
  if sParametro = '' then
    sParametro := LeerPerfilArranque(AEjecutable);
  if sParametro = '' then
    sNombreFichero := ChangeFileExt(
      ExtractFileName(AEjecutable),
      '.ini')
  else
    sNombreFichero := sParametro;
  Result := TPath.Combine(ADirectorio, sNombreFichero);
end;

function RutaPerfilInstalado(
  const AEjecutable, ARutaIni: string): string;
begin
  Result := TPath.Combine(
    TPath.Combine(ExtractFilePath(AEjecutable), CARPETA_PERFILES),
    ExtractFileName(ARutaIni));
end;

// Un perfil sin servidor ni base no es un perfil: es el resto que deja
// un arranque fallido («[UserInfo] AutoLogin=No»).
function PerfilTieneConexion(const ARutaIni: string): Boolean;
var
  oIni: TCustomIniFile;
begin
  oIni := AbrirPerfilIniLectura(ARutaIni);
  try
    Result :=
      (Trim(oIni.ReadString('ConnData', 'HostName', '')) <> '') or
      (Trim(oIni.ReadString('ConnData', 'Database', '')) <> '');
  finally
    oIni.Free;
  end;
end;

procedure AprovisionarPerfilInstalado(
  const AEjecutable, ARutaIni: string);
var
  bExiste: Boolean;
  iError: Cardinal;
  sOrigen: string;
begin
  if Trim(ARutaIni) <> '' then
  begin
    sOrigen := RutaPerfilInstalado(AEjecutable, ARutaIni);
    if FileExists(sOrigen) and
       not SameFileName(sOrigen, ARutaIni) then
    begin
      bExiste := FileExists(ARutaIni);
      // Un perfil con conexión no se toca. Uno sin ella sí se sustituye:
      // por existir no recibía la copia y la cuenta seguía arrancando
      // con la conexión por defecto, la de otra instalación.
      if not bExiste or not PerfilTieneConexion(ARutaIni) then
      begin
        ForceDirectories(ExtractFileDir(ARutaIni));
        if not CopyFile(PChar(sOrigen), PChar(ARutaIni), not bExiste) then
        begin
          iError := GetLastError;
          // Sin perfil previo, si otra ventana lo acaba de crear vale
          // el suyo.
          if bExiste or not FileExists(ARutaIni) then
            raise EInOutError.CreateFmt(
              SErrorCopiarPerfilInstalado,
              [ExtractFileName(ARutaIni), SysErrorMessage(iError)]);
        end;
      end;
    end;
  end;
end;

function RutaIniAplicacion(
  const ADirectorio: string): string;
begin
  Result := ConstruirRutaIni(
    ADirectorio,
    ParamStr(0),
    PerfilIniArranque);
  AprovisionarPerfilInstalado(ParamStr(0), Result);
end;

procedure EscribirCadenaIni(
  const ASeccion: string;
  const AClave: string;
  const AValor: string;
  const ADirectorio: string);
begin
  EscribirCadenaEnIni(RutaIniAplicacion(ADirectorio), ASeccion,
    AClave, AValor);
end;

procedure EscribirCadenaEnIni(
  const ARutaIni, ASeccion, AClave, AValor: string);
var
  oIni: TIniFile;
begin
  NormalizarFormatoIni(ARutaIni);
  oIni := TIniFile.Create(ARutaIni);
  try
    oIni.WriteString(
      ASeccion,
      AClave,
      AValor);
  finally
    FreeAndNil(oIni);
  end;
end;

function LeerCadenaIni(
  const ASeccion: string;
  const AClave: string;
  const AValorPredeterminado: string;
  const ADirectorio: string): string;
var
  oIni: TCustomIniFile;
begin
  oIni := AbrirPerfilIniLectura(RutaIniAplicacion(ADirectorio));
  try
    Result := oIni.ReadString(
      ASeccion,
      AClave,
      AValorPredeterminado);
    if (Result = AValorPredeterminado) and (oIni is TIniFile) then
    begin
      EscribirCadenaIni(
        ASeccion,
        AClave,
        AValorPredeterminado,
        ADirectorio);
    end;
  finally
    FreeAndNil(oIni);
  end;
end;

end.
