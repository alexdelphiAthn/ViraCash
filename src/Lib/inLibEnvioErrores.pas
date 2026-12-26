{******************************************************************************}
{                                                                              }
{  Módulo:       inLibEnvioErrores                                             }
{    Tipo:       Servicio                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       02/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Prepara las evidencias y envía incidencias al servicio central.           }
{******************************************************************************}
unit inLibEnvioErrores;

interface

uses
  inLibContextoSesionIntf,
  inLibCopiasSeguridadIntf,
  inLibEnvioErroresIntf,
  inLibLogIntf,
  inLibParametrosIntf;

function CrearServicioEnvioErrores(
  const AContextoSesion: IContextoSesionAplicacion;
  const AParametros: IParametrosAplicacion;
  const ARegistroLog: IRegistroLog;
  const ARepositorioCopias: IRepositorioCopiasSeguridad;
  const ARepositorioDatosEmpresa: IRepositorioDatosEmpresaError;
  const ARepositorioErroresEnvios: IRepositorioErroresEnvios
): IServicioEnvioErrores;

implementation

uses
  Winapi.Windows,
  Winapi.Messages,
  Winapi.DwmApi,
  System.Classes,
  System.Generics.Collections,
  System.IOUtils,
  System.JSON,
  System.Net.HttpClient,
  System.Net.Mime,
  System.SysUtils,
  System.Types,
  System.Zip,
  Vcl.Forms,
  Vcl.Graphics,
  Vcl.Imaging.pngimage,
  inLibViraCashApi,
  inLibCifrado,
  inLibComandoCopiaSeguridad,
  inLibGlobalVar,
  inLibLicenciaAplicacion,
  inLibMsgComun,
  inLibWin;

resourcestring
  SErrorTamanoCopiaSeguridadSoporte =
    'La copia supera el límite de %d MiB.';
  SErrorCopiaSeguridadSoporteNoCreada =
    'No se pudo crear la copia de seguridad protegida.';

const
  cUrlEnvioErroresDefecto =
    'https://webservice.veryverifactu.com/error.php';
  cMaximoLogAdjunto = 8 * 1024 * 1024;
  cMaximoCopiaAdjunta = 200 * 1024 * 1024;
  cPrintWindowContenidoCompleto = 2;
  cEsperaDibujoVentana = 2000;

type
  TServicioEnvioErrores = class(
    TInterfacedObject,
    IServicioEnvioErrores)
  private
    FContextoSesion: IContextoSesionAplicacion;
    FParametros: IParametrosAplicacion;
    FRegistroLog: IRegistroLog;
    FRepositorioCopias: IRepositorioCopiasSeguridad;
    FRepositorioDatosEmpresa: IRepositorioDatosEmpresaError;
    FRepositorioErroresEnvios: IRepositorioErroresEnvios;
    function CapturarPantallazo: string;
    procedure PintarVentana(AVentana: HWND; ADestino: TBitmap;
      const AZona: TRect);
    function CopiarLogReciente(const ARutaOrigen: string): string;
    function CrearRutaTemporal(const AExtension: string): string;
    function LeerRespuesta(const AContenido: string;
      AEstadoHttp: Integer): TResultadoEnvioError;
    function UrlEnvio: string;
    procedure AnadirCampos(
      AFormulario: TMultipartFormData;
      const AEvidencia: TEvidenciaError;
      const AContacto: TContactoError);
    procedure AnadirArchivos(
      AFormulario: TMultipartFormData;
      const AEvidencia: TEvidenciaError);
    procedure AnadirCamposEmpresa(
      AFormulario: TMultipartFormData;
      const ADatos: TDatosEmpresaError);
    function ObtenerDatosEmpresa(
      const ACodigoEmpresa: string): TDatosEmpresaError;
    procedure RegistrarEnvioSeguro(
      const AEvidencia: TEvidenciaError;
      const AContacto: TContactoError;
      const AUrlServicio: string;
      const AResultado: TResultadoEnvioError);
  public
    constructor Create(
      const AContextoSesion: IContextoSesionAplicacion;
      const AParametros: IParametrosAplicacion;
      const ARegistroLog: IRegistroLog;
      const ARepositorioCopias: IRepositorioCopiasSeguridad;
      const ARepositorioDatosEmpresa: IRepositorioDatosEmpresaError;
      const ARepositorioErroresEnvios: IRepositorioErroresEnvios);
    function Preparar(
      const AClaseError, AMensajeError,
      ADetalleError: string): TEvidenciaError;
    function Enviar(
      const AEvidencia: TEvidenciaError;
      const AContacto: TContactoError): TResultadoEnvioError;
    function PrepararCopiaSeguridad(
      var AEvidencia: TEvidenciaError;
      out AError: string): Boolean;
    procedure DescartarCopiaSeguridad(
      var AEvidencia: TEvidenciaError);
    procedure ActivarDiagnosticoCompleto;
    procedure Limpiar(var AEvidencia: TEvidenciaError);
  end;

function ImprimirVentana(
  AVentana: HWND;
  ADC: HDC;
  AOpciones: UINT): BOOL; stdcall;
  external user32 name 'PrintWindow';

function CrearServicioEnvioErrores(
  const AContextoSesion: IContextoSesionAplicacion;
  const AParametros: IParametrosAplicacion;
  const ARegistroLog: IRegistroLog;
  const ARepositorioCopias: IRepositorioCopiasSeguridad;
  const ARepositorioDatosEmpresa: IRepositorioDatosEmpresaError;
  const ARepositorioErroresEnvios: IRepositorioErroresEnvios
): IServicioEnvioErrores;
begin
  Result := TServicioEnvioErrores.Create(
    AContextoSesion,
    AParametros,
    ARegistroLog,
    ARepositorioCopias,
    ARepositorioDatosEmpresa,
    ARepositorioErroresEnvios);
end;

constructor TServicioEnvioErrores.Create(
  const AContextoSesion: IContextoSesionAplicacion;
  const AParametros: IParametrosAplicacion;
  const ARegistroLog: IRegistroLog;
  const ARepositorioCopias: IRepositorioCopiasSeguridad;
  const ARepositorioDatosEmpresa: IRepositorioDatosEmpresaError;
  const ARepositorioErroresEnvios: IRepositorioErroresEnvios);
begin
  inherited Create;
  if not Assigned(AContextoSesion) then
    raise EArgumentNilException.Create('AContextoSesion');
  if not Assigned(ARepositorioDatosEmpresa) then
    raise EArgumentNilException.Create('ARepositorioDatosEmpresa');
  if not Assigned(AParametros) then
    raise EArgumentNilException.Create('AParametros');
  if not Assigned(ARegistroLog) then
    raise EArgumentNilException.Create('ARegistroLog');
  if not Assigned(ARepositorioCopias) then
    raise EArgumentNilException.Create('ARepositorioCopias');
  if not Assigned(ARepositorioErroresEnvios) then
    raise EArgumentNilException.Create('ARepositorioErroresEnvios');
  FContextoSesion := AContextoSesion;
  FParametros := AParametros;
  FRegistroLog := ARegistroLog;
  FRepositorioCopias := ARepositorioCopias;
  FRepositorioDatosEmpresa := ARepositorioDatosEmpresa;
  FRepositorioErroresEnvios := ARepositorioErroresEnvios;
end;

function TServicioEnvioErrores.CrearRutaTemporal(
  const AExtension: string): string;
var
  Identificador: TGUID;
  sIdentificador: string;
begin
  CreateGUID(Identificador);
  sIdentificador := GUIDToString(Identificador);
  sIdentificador := StringReplace(
    sIdentificador,
    '{',
    '',
    [rfReplaceAll]);
  sIdentificador := StringReplace(
    sIdentificador,
    '}',
    '',
    [rfReplaceAll]);
  Result := TPath.Combine(
    TPath.GetTempPath,
    'ViraCash_Error_' + sIdentificador + AExtension);
end;

// Lo que se ve de la ventana: Windows cuenta también el borde invisible
// con el que se cambia de tamaño. DWM no aplica la escala de la pantalla:
// si sus medidas se salen de la ventana, están en otra escala y no valen.
function ZonaVisible(AVentana: HWND): TRect;
var
  rVisible: TRect;
begin
  GetWindowRect(AVentana, Result);
  if Succeeded(DwmGetWindowAttribute(AVentana, DWMWA_EXTENDED_FRAME_BOUNDS,
    @rVisible, SizeOf(rVisible))) and (not rVisible.IsEmpty) and
     Result.Contains(rVisible) then
    Result := rVisible;
end;

// Solo ventanas de ViraCash que se estén viendo. Las transparentes al
// ratón son sombras y resplandores.
function AnotarVentanaVisible(AVentana: HWND; ALista: LPARAM): BOOL; stdcall;
var
  iProceso: DWORD;
begin
  GetWindowThreadProcessId(AVentana, iProceso);
  if (iProceso = GetCurrentProcessId) and IsWindowVisible(AVentana) and
     (not IsIconic(AVentana)) and
     (GetWindowLongPtr(AVentana, GWL_EXSTYLE) and WS_EX_TRANSPARENT = 0) and
     (not ZonaVisible(AVentana).IsEmpty) then
    TList<HWND>(ALista).Add(AVentana);
  Result := True;
end;

// Una imagen de un solo color no enseña nada. Se comparan los octetos de
// tres en tres (24 bits) y se deja en cuanto hay uno distinto.
function EsImagenLisa(AImagen: TBitmap): Boolean;
var
  aFila, aPrimera: PByte;
  iFila, iOcteto: Integer;
begin
  Result := True;
  iFila := 0;
  aPrimera := nil;
  if (AImagen.Width > 0) and (AImagen.Height > 0) then
    aPrimera := AImagen.ScanLine[0];
  while Result and Assigned(aPrimera) and (iFila < AImagen.Height) do
  begin
    aFila := AImagen.ScanLine[iFila];
    iOcteto := 0;
    while Result and (iOcteto < AImagen.Width * 3) do
    begin
      Result := aFila[iOcteto] = aPrimera[iOcteto mod 3];
      Inc(iOcteto);
    end;
    Inc(iFila);
  end;
end;

procedure TServicioEnvioErrores.PintarVentana(AVentana: HWND;
  ADestino: TBitmap; const AZona: TRect);
var
  oVentana: TBitmap;
  rVentana, rVisible: TRect;
  iResultado: DWORD_PTR;
begin
  rVisible := ZonaVisible(AVentana);
  GetWindowRect(AVentana, rVentana);
  oVentana := TBitmap.Create;
  try
    oVentana.PixelFormat := pf24bit;
    oVentana.SetSize(rVentana.Width, rVentana.Height);
    // FZ-ISSUE-2505: nunca se copia de la pantalla, que enseñaría también
    // las ventanas de otros programas que estén encima. Si Windows no la
    // imprime, se dibuja ella misma. El lienzo se bloquea porque la VCL
    // suelta los que están libres al acabar cada mensaje.
    // FZ-ISSUE-2547: con el contenido completo, algunos Windows responden
    // que sí y devuelven la ventana en blanco. Se mira lo que ha salido.
    oVentana.Canvas.Lock;
    try
      if not (ImprimirVentana(AVentana, oVentana.Canvas.Handle,
        cPrintWindowContenidoCompleto) and not EsImagenLisa(oVentana)) and
         not (ImprimirVentana(AVentana, oVentana.Canvas.Handle, 0) and
              not EsImagenLisa(oVentana)) then
        SendMessageTimeout(AVentana, WM_PRINT,
          WPARAM(oVentana.Canvas.Handle),
          PRF_CHILDREN or PRF_CLIENT or PRF_ERASEBKGND or PRF_NONCLIENT,
          SMTO_ABORTIFHUNG, cEsperaDibujoVentana, @iResultado);
    finally
      oVentana.Canvas.Unlock;
    end;
    BitBlt(ADestino.Canvas.Handle, rVisible.Left - AZona.Left,
      rVisible.Top - AZona.Top, rVisible.Width, rVisible.Height,
      oVentana.Canvas.Handle, rVisible.Left - rVentana.Left,
      rVisible.Top - rVentana.Top, SRCCOPY);
  finally
    FreeAndNil(oVentana);
  end;
end;

// FZ-ISSUE-2481: todas las ventanas abiertas, una sobre otra como en la
// pantalla. La principal sola es el menú y minimizada no enseña nada.
function TServicioEnvioErrores.CapturarPantallazo: string;
var
  oCaptura: TBitmap;
  oPng: TPngImage;
  oVentanas: TList<HWND>;
  rZona: TRect;
  i: Integer;
begin
  Result := '';
  oVentanas := TList<HWND>.Create;
  try
    // EnumWindows las da de delante a atrás.
    EnumWindows(@AnotarVentanaVisible, LPARAM(oVentanas));
    rZona := TRect.Empty;
    for i := 0 to oVentanas.Count - 1 do
      if i = 0 then
        rZona := ZonaVisible(oVentanas[i])
      else
        rZona := TRect.Union(rZona, ZonaVisible(oVentanas[i]));
    rZona := TRect.Intersect(rZona, Screen.DesktopRect);
    if not rZona.IsEmpty then
    begin
      oCaptura := TBitmap.Create;
      oPng := TPngImage.Create;
      try
        oCaptura.PixelFormat := pf24bit;
        oCaptura.Canvas.Brush.Color := clGray;
        oCaptura.SetSize(rZona.Width, rZona.Height);
        oCaptura.Canvas.FillRect(Rect(0, 0, rZona.Width, rZona.Height));
        for i := oVentanas.Count - 1 downto 0 do
          PintarVentana(oVentanas[i], oCaptura, rZona);
        oPng.Assign(oCaptura);
        Result := CrearRutaTemporal('.png');
        oPng.SaveToFile(Result);
      finally
        FreeAndNil(oPng);
        FreeAndNil(oCaptura);
      end;
    end;
  finally
    FreeAndNil(oVentanas);
  end;
end;

function TServicioEnvioErrores.CopiarLogReciente(
  const ARutaOrigen: string): string;
var
  FlujoDestino: TFileStream;
  FlujoOrigen: TFileStream;
  iBytes: Int64;
begin
  Result := '';
  if FileExists(ARutaOrigen) then
  begin
    Result := CrearRutaTemporal('.log');
    FlujoOrigen := TFileStream.Create(
      ARutaOrigen,
      fmOpenRead or fmShareDenyNone);
    try
      FlujoDestino := TFileStream.Create(Result, fmCreate);
      try
        iBytes := FlujoOrigen.Size;
        if iBytes > cMaximoLogAdjunto then
        begin
          FlujoOrigen.Position :=
            FlujoOrigen.Size - cMaximoLogAdjunto;
          iBytes := cMaximoLogAdjunto;
        end;
        FlujoDestino.CopyFrom(FlujoOrigen, iBytes);
      finally
        FreeAndNil(FlujoDestino);
      end;
    finally
      FreeAndNil(FlujoOrigen);
    end;
  end;
end;

function TServicioEnvioErrores.Preparar(
  const AClaseError, AMensajeError,
  ADetalleError: string): TEvidenciaError;
begin
  Result := Default(TEvidenciaError);
  Result.InstanteError := Now;
  Result.ClaseError := AClaseError;
  Result.MensajeError := AMensajeError;
  Result.DetalleError := ADetalleError;
  Result.RutaPantallazo := '';
  Result.RutaLog := '';
  Result.RutaCopiaSeguridad := '';
  Result.Log := FRegistroLog.ObtenerEvidencias;
  try
    Result.RutaPantallazo := CapturarPantallazo;
  except
    on E: Exception do
      FRegistroLog.RegistrarAviso(
        'No se pudo preparar el pantallazo del error: ' +
        E.Message);
  end;
  try
    Result.RutaLog := CopiarLogReciente(
      Result.Log.RutaArchivo);
  except
    on E: Exception do
      FRegistroLog.RegistrarAviso(
        'No se pudo preparar el LOG del error: ' + E.Message);
  end;
end;

function TServicioEnvioErrores.PrepararCopiaSeguridad(
  var AEvidencia: TEvidenciaError;
  out AError: string): Boolean;
var
  ResultadoCopia: TResultadoCopiaSeguridad;
  RutaCifrada: string;
  RutaZip: string;
  sContrasena: string;
  sNombreCopia: string;
  Zip: TZipFile;
begin
  Result := False;
  AError := '';
  RutaCifrada := '';
  RutaZip := '';
  try
    sContrasena := TGUID.NewGuid.ToString;
    sNombreCopia := IncluirClaveCifradaEnRutaCopia(
      'copia_seguridad_viracash.crypt', CifrarAES(sContrasena));
    RutaCifrada := CrearRutaTemporal('.crypt');
    RutaZip := IncluirClaveCifradaEnRutaCopia(
      CrearRutaTemporal('.zip'), CifrarAES(sContrasena));
    ResultadoCopia := FRepositorioCopias.CrearCopiaProtegida(
      RutaCifrada,
      sContrasena,
      nil,
      AError);
    if ResultadoCopia = rcsCompletada then
    begin
      Zip := TZipFile.Create;
      try
        Zip.Open(RutaZip, zmWrite);
        Zip.Add(
          RutaCifrada,
          sNombreCopia);
        Zip.Close;
      finally
        FreeAndNil(Zip);
      end;
      if TFile.GetSize(RutaZip) > cMaximoCopiaAdjunta then
      begin
        AError := Format(
          SErrorTamanoCopiaSeguridadSoporte,
          [cMaximoCopiaAdjunta div 1024 div 1024]);
      end
      else
      begin
        DescartarCopiaSeguridad(AEvidencia);
        AEvidencia.RutaCopiaSeguridad := RutaZip;
        RutaZip := '';
        Result := True;
      end;
    end
    else if AError = '' then
      AError := SErrorCopiaSeguridadSoporteNoCreada;
  except
    on E: Exception do
      AError := E.ClassName + ': ' + E.Message;
  end;
  sContrasena := '';
  if (RutaCifrada <> '') and FileExists(RutaCifrada) then
    DeleteFile(RutaCifrada);
  if (RutaZip <> '') and FileExists(RutaZip) then
    DeleteFile(RutaZip);
end;

function BooleanoServicio(AValor: Boolean): string;
begin
  if AValor then
    Result := 'S'
  else
    Result := 'N';
end;

function EstadoLicenciaServicio(
  AEstado: TEstadoLicenciaAplicacion): string;
begin
  case AEstado of
    elaValida:
      Result := 'VALIDA';
    elaInvalida:
      Result := 'INVALIDA';
    elaNoEncontrada:
      Result := 'NO_ENCONTRADA';
    elaSinNifEmpresa:
      Result := 'SIN_NIF_EMPRESA';
  else
    Result := 'DESCONOCIDA';
  end;
end;

procedure TServicioEnvioErrores.AnadirCampos(
  AFormulario: TMultipartFormData;
  const AEvidencia: TEvidenciaError;
  const AContacto: TContactoError);
var
  bCopiaSeguridad: Boolean;
  DatosEmpresa: TDatosEmpresaError;
  Identidad: TIdentidadSesion;
  Ubicacion: TUbicacionSesion;
begin
  bCopiaSeguridad := FileExists(
    AEvidencia.RutaCopiaSeguridad);
  Identidad := FContextoSesion.Identidad;
  Ubicacion := FContextoSesion.Ubicacion;
  AFormulario.AddField('version', oVersion);
  AFormulario.AddField('aplicacion', oAppName);
  AFormulario.AddField(
    'referencia_cliente',
    TClienteViraCashApi.Referencia(FParametros));
  AFormulario.AddField('usuario', Identidad.Usuario);
  AFormulario.AddField('grupo', Identidad.Grupo);
  AFormulario.AddField('empresa', Ubicacion.Empresa);
  DatosEmpresa := ObtenerDatosEmpresa(Ubicacion.Empresa);
  AnadirCamposEmpresa(AFormulario, DatosEmpresa);
  AFormulario.AddField('almacen', Ubicacion.Almacen);
  AFormulario.AddField('caja', Ubicacion.Caja);
  AFormulario.AddField('equipo', GetComputerName);
  if EstadoLicenciaEsDemo(FParametros.Licencia.Estado) then
    AFormulario.AddField('modo_licencia', 'DEMO')
  else
    AFormulario.AddField('modo_licencia', 'REGISTRADA');
  AFormulario.AddField(
    'estado_licencia',
    EstadoLicenciaServicio(FParametros.Licencia.Estado));
  AFormulario.AddField('email', Trim(AContacto.Email));
  AFormulario.AddField('telefono', Trim(AContacto.Telefono));
  AFormulario.AddField('descripcion', AContacto.Descripcion);
  AFormulario.AddField('clase_error', AEvidencia.ClaseError);
  AFormulario.AddField('mensaje_error', AEvidencia.MensajeError);
  AFormulario.AddField('detalle_error', AEvidencia.DetalleError);
  if bCopiaSeguridad then
  begin
    AFormulario.AddField('tipo_evidencia', 'COPIA_SEGURIDAD');
    AFormulario.AddField('log_sql', 'N');
    AFormulario.AddField('log_rendimiento', 'N');
    AFormulario.AddField('log_avanzado', 'N');
    AFormulario.AddField('log_completo', 'N');
  end
  else
  begin
    AFormulario.AddField('tipo_evidencia', 'LOG');
    AFormulario.AddField(
      'log_sql',
      BooleanoServicio(AEvidencia.Log.SQLActivo));
    AFormulario.AddField(
      'log_rendimiento',
      BooleanoServicio(AEvidencia.Log.RendimientoActivo));
    AFormulario.AddField(
      'log_avanzado',
      BooleanoServicio(AEvidencia.Log.AvanzadoActivo));
    AFormulario.AddField(
      'log_completo',
      BooleanoServicio(AEvidencia.Log.Completo));
  end;
end;

procedure TServicioEnvioErrores.AnadirCamposEmpresa(
  AFormulario: TMultipartFormData;
  const ADatos: TDatosEmpresaError);
begin
  AFormulario.AddField(
    'empresa_razon_social', ADatos.RazonSocial);
  AFormulario.AddField('empresa_nif', ADatos.Nif);
  AFormulario.AddField(
    'empresa_sif', ADatos.NumeroInstalacionSif);
  AFormulario.AddField('empresa_codigo_sif', ADatos.CodigoSif);
  AFormulario.AddField('empresa_version_sif', ADatos.VersionSif);
  AFormulario.AddField('empresa_direccion1', ADatos.Direccion1);
  AFormulario.AddField('empresa_direccion2', ADatos.Direccion2);
  AFormulario.AddField(
    'empresa_codigo_postal', ADatos.CodigoPostal);
  AFormulario.AddField('empresa_poblacion', ADatos.Poblacion);
  AFormulario.AddField('empresa_provincia', ADatos.Provincia);
  AFormulario.AddField('empresa_telefono', ADatos.Telefono);
end;

function TServicioEnvioErrores.ObtenerDatosEmpresa(
  const ACodigoEmpresa: string): TDatosEmpresaError;
begin
  Result := Default(TDatosEmpresaError);
  try
    Result := FRepositorioDatosEmpresa.Obtener(ACodigoEmpresa);
  except
    on E: Exception do
      FRegistroLog.RegistrarAviso(
        'No se pudieron obtener los datos de empresa para el error: ' +
        E.Message);
  end;
end;

procedure TServicioEnvioErrores.AnadirArchivos(
  AFormulario: TMultipartFormData;
  const AEvidencia: TEvidenciaError);
begin
  if not AEvidencia.SinPantallazo and
     FileExists(AEvidencia.RutaPantallazo) then
  begin
    AFormulario.AddFile(
      'pantallazo',
      AEvidencia.RutaPantallazo,
      'image/png');
  end;
  if FileExists(AEvidencia.RutaCopiaSeguridad) then
  begin
    AFormulario.AddFile(
      'copia_seguridad',
      AEvidencia.RutaCopiaSeguridad,
      'application/zip');
  end
  else if not AEvidencia.SinLog and FileExists(AEvidencia.RutaLog) then
  begin
    AFormulario.AddFile(
      'log',
      AEvidencia.RutaLog,
      'text/plain');
  end;
end;

function JsonTexto(
  AJson: TJSONObject;
  const ANombre: string): string;
var
  Valor: TJSONValue;
begin
  Result := '';
  Valor := AJson.GetValue(ANombre);
  if Valor is TJSONString then
    Result := Valor.Value;
end;

function TServicioEnvioErrores.LeerRespuesta(
  const AContenido: string;
  AEstadoHttp: Integer): TResultadoEnvioError;
var
  Json: TJSONObject;
  Valor: TJSONValue;
begin
  Result.Ok := (AEstadoHttp >= 200) and
               (AEstadoHttp < 300);
  Result.EstadoHttp := AEstadoHttp;
  Result.Referencia := '';
  Result.TokenSeguimiento := '';
  Result.UrlSeguimiento := '';
  Result.UrlEstado := '';
  Result.Estado := '';
  Result.Mensaje := Format(
    SErrorRespuestaEnvioError,
    [AEstadoHttp]);
  Valor := TJSONObject.ParseJSONValue(AContenido);
  if Valor is TJSONObject then
  begin
    Json := TJSONObject(Valor);
    try
      Result.Referencia := JsonTexto(Json, 'referencia');
      Result.TokenSeguimiento :=
        JsonTexto(Json, 'token_seguimiento');
      Result.UrlSeguimiento :=
        JsonTexto(Json, 'url_seguimiento');
      Result.UrlEstado := JsonTexto(Json, 'url_estado');
      Result.Estado := JsonTexto(Json, 'estado');
      if JsonTexto(Json, 'message') <> '' then
        Result.Mensaje := JsonTexto(Json, 'message');
    finally
      FreeAndNil(Json);
    end;
  end
  else
    FreeAndNil(Valor);
end;

function TServicioEnvioErrores.UrlEnvio: string;
begin
  Result := Trim(FParametros.GetString('appErroresUrl', ''));
  if Result = '' then
    Result := cUrlEnvioErroresDefecto;
end;

function TServicioEnvioErrores.Enviar(
  const AEvidencia: TEvidenciaError;
  const AContacto: TContactoError): TResultadoEnvioError;
var
  Formulario: TMultipartFormData;
  Http: THTTPClient;
  Respuesta: TStringStream;
  ResultadoHttp: IHTTPResponse;
  sUrlServicio: string;
begin
  Result.Ok := False;
  Result.EstadoHttp := 0;
  Result.Referencia := '';
  Result.TokenSeguimiento := '';
  Result.UrlSeguimiento := '';
  Result.UrlEstado := '';
  Result.Estado := 'ERROR_ENVIO';
  Result.Mensaje := SErrorNoSePudoEnviarError;
  sUrlServicio := UrlEnvio;
  if EmailSoporteValido(AContacto.Email) and
     TelefonoSoporteValido(AContacto.Telefono) then
  begin
    Http := THTTPClient.Create;
    Formulario := TMultipartFormData.Create;
    Respuesta := TStringStream.Create('', TEncoding.UTF8);
    try
      try
        Http.ConnectionTimeout := 15000;
        if FileExists(AEvidencia.RutaCopiaSeguridad) then
          Http.ResponseTimeout := 600000
        else
          Http.ResponseTimeout := 60000;
        Http.CustomHeaders['User-Agent'] :=
          oAppName + '/' + oVersion;
        AnadirCampos(Formulario, AEvidencia, AContacto);
        AnadirArchivos(Formulario, AEvidencia);
        ResultadoHttp := Http.Post(
          sUrlServicio,
          Formulario,
          Respuesta);
        Result := LeerRespuesta(
          Respuesta.DataString,
          ResultadoHttp.StatusCode);
      except
        on E: Exception do
          Result.Mensaje := E.Message;
      end;
    finally
      FreeAndNil(Respuesta);
      FreeAndNil(Formulario);
      FreeAndNil(Http);
    end;
  end
  else
    Result.Mensaje := SErrorContactoEnvioErrorNoValido;
  if Result.Ok and (Result.Estado = '') then
    Result.Estado := 'NUEVO';
  RegistrarEnvioSeguro(
    AEvidencia,
    AContacto,
    sUrlServicio,
    Result);
end;

procedure TServicioEnvioErrores.RegistrarEnvioSeguro(
  const AEvidencia: TEvidenciaError;
  const AContacto: TContactoError;
  const AUrlServicio: string;
  const AResultado: TResultadoEnvioError);
var
  Identidad: TIdentidadSesion;
  Registro: TRegistroEnvioErrorLocal;
begin
  Identidad := FContextoSesion.Identidad;
  Registro := Default(TRegistroEnvioErrorLocal);
  Registro.InstanteError := AEvidencia.InstanteError;
  Registro.InstanteEnvio := Now;
  Registro.UrlServicio := AUrlServicio;
  Registro.UrlSeguimiento := AResultado.UrlSeguimiento;
  Registro.UrlEstado := AResultado.UrlEstado;
  Registro.Referencia := AResultado.Referencia;
  Registro.TokenSeguimiento := AResultado.TokenSeguimiento;
  Registro.Estado := AResultado.Estado;
  Registro.CodigoHttp := AResultado.EstadoHttp;
  Registro.ClaseError := AEvidencia.ClaseError;
  Registro.MensajeError := AEvidencia.MensajeError;
  Registro.DetalleError := AEvidencia.DetalleError;
  Registro.MensajeEnvio := AResultado.Mensaje;
  Registro.EmailContacto := Trim(AContacto.Email);
  Registro.TelefonoContacto := Trim(AContacto.Telefono);
  Registro.Descripcion := AContacto.Descripcion;
  Registro.Usuario := Identidad.Usuario;
  try
    FRepositorioErroresEnvios.Registrar(Registro);
  except
    on E: Exception do
      FRegistroLog.RegistrarAviso(
        'No se pudo guardar el historial local del error: ' +
        E.Message);
  end;
end;

procedure TServicioEnvioErrores.ActivarDiagnosticoCompleto;
begin
  FRegistroLog.ActivarDiagnosticoCompleto;
end;

procedure BorrarTemporal(const ARuta: string);
begin
  if (ARuta <> '') and FileExists(ARuta) then
    DeleteFile(ARuta);
end;

procedure TServicioEnvioErrores.DescartarCopiaSeguridad(
  var AEvidencia: TEvidenciaError);
begin
  BorrarTemporal(AEvidencia.RutaCopiaSeguridad);
  AEvidencia.RutaCopiaSeguridad := '';
end;

procedure TServicioEnvioErrores.Limpiar(
  var AEvidencia: TEvidenciaError);
begin
  BorrarTemporal(AEvidencia.RutaPantallazo);
  BorrarTemporal(AEvidencia.RutaLog);
  DescartarCopiaSeguridad(AEvidencia);
  AEvidencia.RutaPantallazo := '';
  AEvidencia.RutaLog := '';
end;

end.
