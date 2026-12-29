{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoLogon                                                    }
{    Tipo:       Formulario (Core)                                             }
{ Versión:       1.1.0                                                         }
{   Fecha:       23/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Esta unidad tiene la primera pantalla donde se autentifica el usuario.    }
{    Presenta la primera pantalla de autenficación de usuario. También permite }
{    Configurar un perfil de conexión de BBDD sin conocer su provider.         }
{******************************************************************************}
unit inMtoLogon;

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, cxLookAndFeelPainters, StdCtrls, cxButtons, rtti,
  UniDataConn, ImgList, Buttons, cxControls, cxContainer,
  Vcl.ExtCtrls, Uni, cxGraphics, cxLookAndFeels, Vcl.Menus, cxEdit, cxCheckBox,
  cxTextEdit, dxSkinsCore, inMtoFrmBase, cxClasses, cxLocalization, cxMemo,
  System.UITypes, dxShellDialogs, dxSkinBlue,
  dxCore, cxStyles, dxSkinsForm, dxSkinOffice2007Blue, cxGeometry,
  cxLabel, cxProgressBar, JvComponentBase, JvEnterTab, JvExControls,
  JvAnimatedImage, JvGIFCtrl, dxSkinBasic, dxSkinBlack, dxSkinBlueprint,
  dxSkinCaramel,
  dxSkinCoffee, dxSkinDarkroom, dxSkinDarkSide, dxSkinDevExpressDarkStyle,
  dxSkinDevExpressStyle, dxSkinFoggy, dxSkinGlassOceans, dxSkinHighContrast,
  dxSkiniMaginary, dxSkinLilian, dxSkinLiquidSky, dxSkinLondonLiquidSky,
  dxSkinMcSkin, dxSkinMetropolis, dxSkinMetropolisDark, dxSkinMoneyTwins,
  dxSkinOffice2007Black, dxSkinOffice2007Green, dxSkinOffice2007Pink,
  dxSkinOffice2007Silver, dxSkinOffice2010Black, dxSkinOffice2010Blue,
  dxSkinOffice2010Silver, dxSkinOffice2013DarkGray, dxSkinOffice2013LightGray,
  dxSkinOffice2013White, dxSkinOffice2016Colorful, dxSkinOffice2016Dark,
  dxSkinOffice2019Black, dxSkinOffice2019Colorful, dxSkinOffice2019DarkGray,
  dxSkinOffice2019White, dxSkinPumpkin, dxSkinSeven, dxSkinSevenClassic,
  dxSkinSharp, dxSkinSharpPlus, dxSkinSilver, dxSkinSpringtime, dxSkinStardust,
  dxSkinSummer2008, dxSkinTheAsphaltWorld, dxSkinTheBezier,
  dxSkinsDefaultPainters, dxSkinValentine, dxSkinVisualStudio2013Blue,
  dxSkinVisualStudio2013Dark, dxSkinVisualStudio2013Light, dxSkinVS2010,
  dxSkinWhiteprint, dxSkinXmas2008Blue,
  inLibContextoSesionIntf, inLibLicenciaAplicacion,
  inLibCopiasSeguridadIntf,
  inLibRestauracionCopiasConexionIntf,
  inLibConexionPerfilIntf,
  inLibConexionesIntf,
  inLibLogonAplicacionIntf,
  inLibArranqueAplicacion, inLibLogIntf;

const
  WM_PONER_DELANTE = WM_APP + 41;

type
  TfrmLogon = class(TfrmBase, IPasosPreparacionLogon)
    lblUsuario: TcxLabel;
    lblContrasena: TcxLabel;
    edtUser: TcxTextEdit;
    edtPass: TcxTextEdit;
    chkRememberPassword: TcxCheckBox;
    chkRememberUser: TCheckBox;
    chkAuto: TcxCheckBox;
    lblReautenticacion: TcxLabel;
    pnlBBDD: TPanel;
    pnlLogin: TPanel;
    pnlButtons: TPanel;
    lblBBDDConfig: TcxLabel;
    lblHostBBDD: TcxLabel;
    lblPortHost: TcxLabel;
    lblNomBBDD: TcxLabel;
    lblUserBBDD: TcxLabel;
    lblPassBBDD: TcxLabel;
    edtHostName: TcxTextEdit;
    btnTunelSsh: TcxButton;
    edtPortBD: TcxTextEdit;
    edtNomBD: TcxTextEdit;
    edtUserBD: TcxTextEdit;
    edtPassBD: TcxTextEdit;
    btnTest: TcxButton;
    btnSubirScript: TcxButton;
    btnCopiaSeguridad: TcxButton;
    btnRecover: TcxButton;
    JvEnterAsTab1: TJvEnterAsTab;
    btnConf: TcxButton;
    btnPerfiles: TcxButton;
    btnAceptar:TButton;
    btnSalir:TButton;
    saveDialog: TFileSaveDialog;
    openDialog: TFileOpenDialog;
    procedure FormCreate(Sender: TObject);
    procedure btnSalirClick(Sender: TObject);
    procedure btnAceptarClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure btnConfClick(Sender: TObject);
    procedure btnPerfilesClick(Sender: TObject);
    procedure btnTunelSshClick(Sender: TObject);
    procedure btnTestClick(Sender: TObject);
    procedure btnSubirScriptClick(Sender: TObject);
    procedure btnCopiaSeguridadClick(Sender: TObject);
    procedure btnRecoverClick(Sender: TObject);
    procedure OpcionEntradaCambiada(Sender: TObject);
    procedure UsuarioCambiado(Sender: TObject);
    procedure GetIniValues;
    procedure EditorConexionMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
  private
    FRutaIni: string;
    FPerfilSoloLectura: Boolean;
    FExigirClave: Boolean;
    FCambioRecordarUsuario: Boolean;
    FCambioArranqueAutomatico: Boolean;
    FArranqueAutomaticoInicial: Boolean;
    FRegistroLogArranque: IRegistroLog;
    FEditorUltimoClic: TObject;
    FClicsEditor: Integer;
    FMomentoUltimoClic: UInt64;
    FPosicionUltimoClic: TPoint;
    FProgressPanel: TPanel;
    FProgressBar: TcxProgressBar;
    FProgressLabel: TcxLabel;
    FProgressDetailLabel: TcxLabel;
    FAlturaClienteSinProgreso: Integer;
    FAlturaPanelBBDDSinProgreso: Integer;
    FPpiSinProgreso: Integer;
    FWorkerOperacion: TThread;
    FCerrarAplicacion: Boolean;
    FEnOperacionLarga: Boolean;
    FCancelaOperacionSolicitada: Boolean;
    FFabricaConexiones: IFabricaConexionesUniDAC;
    FPerfilConexionPendiente: TPerfilConexion;
    FCredencialConexionPendiente: string;
    FConfiguracionConexionPendiente: Boolean;
    // El último intento de conexión se hizo con la contraseña vacía.
    FConexionSinCredencial: Boolean;
    FResultadoInicioSesion: TResultadoInicioSesion;
    FResultadoLicencia: TResultadoLicenciaAplicacion;
    FAparecerDelante: Boolean;
    FRutaRestauracionAdministrativa: string;
    FPanelAbiertoPorProgreso: Boolean;
    // Lo elegido es un .sql: se ejecuta, no se restaura (FZ-ISSUE-2486).
    FEjecutandoScript: Boolean;
    FRestaurandoCopia: Boolean;
    FCasoUsoRestauracion: ICasoUsoRestauracionConexion;
    FConexionLogon: TUniConnection;
    FRepositorioLogon: IRepositorioLogon;
    FAplicacionLogon: IAplicacionLogon;
    // Título sin el perfil en uso, para no repetirlo al traducir.
    FTituloBase: string;
    procedure EditarContrasenaRecordada(Sender: TObject;
      var APermitir: Boolean);
    procedure PrepararLogon;
    procedure MostrarPerfilEnUso;
    function FaltaContrasenaBBDD(E: Exception): Boolean;
    function MensajeErrorConexionBBDD(E: Exception): string;
    function MensajeEstructuraBBDD(const ADetalle: string): string;
    procedure EnfocarContrasenaBBDD;
    function ConectarServidorLogon: Boolean;
    function ValidarEstructuraLogon: Boolean;
    function ConectarAplicacionLogon: Boolean;
    function PrepararLicenciaLogon: Boolean;

    procedure PrepararNuevoEquipo;
    procedure AplicarTraduccionesPantalla;
    function ResolverErrorScriptLogon(
      const ASentencia, AError: string): TDecisionErrorScriptLogon;
    procedure CargarPerfilConexion;
    function CrearPerfilConexionFormulario(
      const ABaseDatos: string): TPerfilConexion;
    function ConexionCoincideConPerfil(
      const APerfil: TPerfilConexion): Boolean;
    function PerfilFormularioCoincideConConfigurado: Boolean;
    function MensajeErrorConexionServidor(E: Exception): string;
    procedure ConectarPerfilTemporal(
      const APerfil: TPerfilConexion;
      const ACredencial: string;
      APrepararGuardado: Boolean);
    procedure ConectarPerfilFormulario(
      const ABaseDatos: string;
      APrepararGuardado: Boolean);
    procedure DesactivarArranqueAutomatico;
    procedure ConfirmarConfiguracionConexionVerificada;
    procedure DescartarConfiguracionConexionPendiente;
    procedure SetIniValues(AAccesoValidado: Boolean);
    procedure AjustarAltoVentana;
    procedure BloquearPantallaOperacion;
    procedure DesbloquearPantallaOperacion;
    procedure RecolocarBarraProgreso;
    procedure MostrarBarraProgreso(const ATextoInicial: string = '');
    procedure OcultarBarraProgreso;
    function PorcentajeProgreso(AValor, ATotal: Integer): Integer;
    function TextoEtapaProgreso(const AEtapa: string): string;
    function TextoDetalleProgreso(
      APaso, ATotal, AFilaGlobal,
      AFilasGlobalTotal: Integer): string;
    procedure SolicitarCancelarOperacionEnCurso;
    procedure WorkerProgreso(const AEtapa: string;
                              APaso, ATotal: Integer;
                              AFilaGlobal,
                              AFilasGlobalTotal: Integer);
    procedure BackupFinalizar(AResultado: TResultadoCopiaSeguridad;
                              const AError: string;
                              ALogBuffer: TStringList);
    procedure SubirScript(const ACredencial: string);
    procedure ConfigurarDialogoCopiaProtegida(const ACarpeta: string = '');
    procedure RestoreFinalizar(AResultado: TResultadoCopiaSeguridad;
                               const AError: string;
                               ALogBuffer: TStringList);
    procedure PrepararWorkerRestauracion(AWorker: TThread);
    function PermisosQueFaltan(const ACredencial: string): string;
    function ErrorConexionServidor(const ACredencial: string): string;
    function ConexionAplicacionPreparada: Boolean;
    function LicenciaAplicacionPreparada: Boolean;
    function ProcesarLicenciaAplicacion(const AEmpresa: string): Boolean;
    procedure InvalidarResultadoInicioSesion;
    function EsAdministradorAutenticado(
      const AResultado: TResultadoAutenticacionLogon): Boolean;
    procedure IniciarRestauracionAdministrativa;
    procedure ReiniciarServiciosLogonTrasRestauracion;
    function ActualizarBaseAlArrancar(
      APorComparacion: Boolean = False;
      AModeloLocal: Boolean = False): Boolean;
    function CrearCopiaPreviaAlArrancar(out ARutaCopia: string): Boolean;
    procedure PonerDelante(var AMensaje: TMessage);
      message WM_PONER_DELANTE;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure DoShow; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(
      AOwner: TComponent;
      const AFabricaConexiones: IFabricaConexionesUniDAC;
      const ARegistroLog: IRegistroLog = nil;
      const ARutaIni: string = ''); reintroduce;
    destructor Destroy; override;
    function EjecutarAutenticacionAutomatica: Boolean;
    function IsInitializeAuto:Boolean;
    function DebeCerrarAplicacion:Boolean;
    function ValidarIntegridadArranque: Boolean;
    procedure PrepararRestauracionAdministrativa(
      const ARutaFichero: string);
    property ResultadoInicioSesion: TResultadoInicioSesion
      read FResultadoInicioSesion;
    property ResultadoLicencia: TResultadoLicenciaAplicacion
      read FResultadoLicencia;
    property AparecerDelante: Boolean
      read FAparecerDelante write FAparecerDelante;
  end;

implementation

uses
  inMtoPrincipalIntegridadVcl,
  System.Threading,
  inLibContextoSesion,
  inLibConexionesUniDAC,
  inLibParametrosIntf,
  inLibPerfilesUsuarioIntf,
  inLibAppParam,
  inLibGlobalVar,
  inLibActualizacionProceso,
  inLibMsgIntegraciones,
  inLibMsgIntegridadEsquema,
  inLibVentanaEspera,
  inMtoModalActualizacion,
  UniDataPerfiles,
  inLibMensajesVcl, inLibPuestoIA,
  inLibWin,
      inLibConfiguracionIni,
      inLibCredencialUsuarioIni,
      inLibNuevoEquipo,
      inLibTraducciones,
      inLibTraduccionesFastReport,
      inLibMsgComun,
      inLibMsgConfiguracion,
      inLibMsgConexion,
      inLibMsgLogon,
      inLibDir,
      inLibPerfilesArranque,
      inMtoModalPerfilArranque,
      inMtoModalTunelSsh,
      UniDataConexionFabrica,
      Backup.Engine,
      Backup.Types,
      ScriptWriters,
      Core_Interfaces,
      Core_Helpers,
      inLibDBStructure,
      inMtoModalScriptLog,
      inMtoModalGenPass,
      inLibCopiasSeguridad,
      inLibComandoCopiaSeguridad,
      inLibRestauracionCopiasConexion,
      UniDataRestauracionCopiasConexion,
      inMtoLogonRestauracionVcl,
      inMtoRestauracionCopiasVcl,
      inLibLogonAplicacion,
      inLibProteccionDatosFacturacion,
      UniDataLogonRepositorio,
      UniDataTraduccionesRepositorio,
      UniDataDBStructureRepositorio,
      UniDataHuellaEsquema,
      UniDataLicenciaAplicacionRepositorio;

function CrearContextoLogonRestauracionVcl(
  AFormulario: TfrmLogon): TContextoLogonRestauracionVcl;
begin
  Result := Default(TContextoLogonRestauracionVcl);
  Result.Dialogo := AFormulario.openDialog;
  Result.CasoUso := AFormulario.FCasoUsoRestauracion;
  Result.Host := AFormulario.edtHostName.Text;
  Result.Puerto := AFormulario.edtPortBD.Text;
  Result.BaseDatos := AFormulario.edtNomBD.Text;
  Result.Usuario := AFormulario.edtUserBD.Text;
  Result.OnPrepararWorker :=
    AFormulario.PrepararWorkerRestauracion;
  Result.OnProgreso := AFormulario.WorkerProgreso;
  Result.OnFinalizar := AFormulario.RestoreFinalizar;
  Result.ContrasenaConexion := AFormulario.edtPassBD.Text;
  Result.PermisosQueFaltan := AFormulario.PermisosQueFaltan;
  Result.ComprobarConexion := AFormulario.ErrorConexionServidor;
  Result.EstablecerContrasena :=
    procedure(const AContrasena: string)
    begin
      AFormulario.edtPassBD.Text := AContrasena;
    end;
  Result.FicheroElegido :=
    procedure(const ARutaFichero: string)
    begin
      AFormulario.FEjecutandoScript := EsScriptSql(ARutaFichero);
    end;
  Result.MostrarPreparacion :=
    procedure
    begin
      if AFormulario.FEjecutandoScript then
        AFormulario.MostrarBarraProgreso(SCaptionPreparandoScript)
      else
        AFormulario.MostrarBarraProgreso(SCaptionPreparandoRestauracion);
    end;
end;

{$R *.dfm}

// Mientras no existe la ventana principal, la VCL asigna esta ventana
// a la ventana oculta de la aplicacion: se queda sin boton propio en la
// barra de tareas y no se puede minimizar ni mandar al fondo. Se declara
// como ventana de primer nivel, igual que el menu de Caja.
procedure TfrmLogon.CreateParams(var Params: TCreateParams);
begin
  inherited;
  Params.ExStyle   := Params.ExStyle or WS_EX_APPWINDOW;
  Params.WndParent := 0;
end;

// FZ-ISSUE-2184: al cambiar de usuario, el programa nuevo abría la entrada
// detrás de la ventana que hubiera delante. Se espera a que esté visible.
procedure TfrmLogon.DoShow;
begin
  inherited;
  if FAparecerDelante then
    PostMessage(Handle, WM_PONER_DELANTE, 0, 0);
end;

procedure TfrmLogon.PonerDelante(var AMensaje: TMessage);
const
  SIN_MOVER = SWP_NOMOVE or SWP_NOSIZE;
begin
  // Windows puede negar el primer plano a un programa recién abierto: pasar
  // un instante por «siempre visible» la deja delante igualmente.
  SetWindowPos(Handle, HWND_TOPMOST, 0, 0, 0, 0, SIN_MOVER);
  SetWindowPos(Handle, HWND_NOTOPMOST, 0, 0, 0, 0, SIN_MOVER);
  SetForegroundWindow(Handle);
end;

constructor TfrmLogon.Create(
  AOwner: TComponent;
  const AFabricaConexiones: IFabricaConexionesUniDAC;
  const ARegistroLog: IRegistroLog;
  const ARutaIni: string);
begin
  if not Assigned(AFabricaConexiones) then
    raise EArgumentNilException.Create(
      SErrorFabricaConexionesNoAsignada);
  FFabricaConexiones := AFabricaConexiones;
  FRutaIni := ARutaIni;
  if FRutaIni = '' then
    FRutaIni := RutaIniAplicacion(GetUserFolder);
  FPerfilSoloLectura := EsPuestoIA or PerfilIniSoloLectura(FRutaIni);
  FRegistroLogArranque := ARegistroLog;
  inherited Create(AOwner);
end;

procedure TfrmLogon.AplicarTraduccionesPantalla;
begin
  // Sin traducción del título quedaría el que ya lleva el perfil.
  if FTituloBase <> '' then
    Caption := FTituloBase;
  AsignarTraducciones(
    TServicioTraducciones.Create(
      TLectorCatalogoTraduccionesUniDAC.Create(FConexionLogon, RegistroLog),
      RegistroLog,
      ObtenerIdiomaConfigurado(
        TLectorIdiomaConfiguradoUniDAC.Create(FConexionLogon),
        edtUser.Text,
        RegistroLog)));
  AplicarIdiomaFastReport(Traducciones.Idioma);
  Traducciones.Aplicar(Self);
  // Los catálogos anteriores conservan la marca antigua en el título.
  Caption := StringReplace(Caption, 'Factuzam', oAppName,
    [rfReplaceAll, rfIgnoreCase]);
  FTituloBase := Caption;
  MostrarPerfilEnUso;
end;

// FZ-ISSUE-1322: con varias instalaciones en el equipo, el título dice
// contra qué perfil y base se va a entrar.
procedure TfrmLogon.MostrarPerfilEnUso;
var
  oPerfil: TPerfilConexion;
begin
  if FTituloBase = '' then
    FTituloBase := Caption;
  oPerfil := FFabricaConexiones.Perfil;
  Caption := FTituloBase + ' - ' + DescribirPerfil(
    ExtractFileName(FRutaIni),
    oPerfil.Servidor,
    oPerfil.Puerto,
    oPerfil.BaseDatos);
end;

procedure TfrmLogon.btnPerfilesClick(Sender: TObject);
var
  aPerfiles: TArray<TPerfilArranque>;
  rResultado: TResultadoPerfilArranque;
  sDirectorio: string;
  sMensaje: string;
begin
  sDirectorio := GetUserFolder;
  aPerfiles := ListarPerfilesArranque(sDirectorio);
  if Length(aPerfiles) = 0 then
    ShowMessage_fza(Format(SInfoSinPerfilesArranque, [sDirectorio]))
  else
  begin
    rResultado := TfrmModalPerfilArranque.Ejecutar(
      Self,
      mpaPredeterminado,
      aPerfiles,
      ExtractFileName(FRutaIni),
      LeerPerfilPredeterminado(sDirectorio, ParamStr(0)),
      PerfilInstalacion(ParamStr(0)));
    if rResultado.QuitarPredeterminado then
    begin
      QuitarPerfilPredeterminado(sDirectorio, ParamStr(0));
      ShowMessage_fza(SInfoPerfilPredeterminadoQuitado);
    end
    else if rResultado.Aceptado then
    begin
      GuardarPerfilPredeterminado(
        sDirectorio,
        ParamStr(0),
        rResultado.Perfil);
      sMensaje := Format(
        SInfoPerfilPredeterminadoGuardado,
        [ChangeFileExt(rResultado.Perfil, '')]);
      if not SameText(rResultado.Perfil, ExtractFileName(FRutaIni)) then
        sMensaje := sMensaje + sLineBreak + sLineBreak +
          SInfoPerfilPredeterminadoReiniciar;
      ShowMessage_fza(sMensaje);
    end;
  end;
end;

function TfrmLogon.ResolverErrorScriptLogon(
  const ASentencia, AError: string): TDecisionErrorScriptLogon;
var
  Respuesta: Integer;
begin
  Respuesta := MessageDlg_fza(
    Format(SErrorSentenciaScript, [ASentencia, AError]),
    mtError,
    [mbYes, mbNo],
    0);
  if Respuesta = mrYes then
    Result := deslContinuar
  else
    Result := deslDetener;
end;

procedure TfrmLogon.btnSubirScriptClick(Sender: TObject);
var
  sCredencial: string;
begin
  // Igual que al recuperar una copia: vale la contraseña del panel.
  if TCoordinadorLogonRestauracionVcl.ObtenerContrasenaConexion(
       CrearContextoLogonRestauracionVcl(Self),
       sCredencial) then
    SubirScript(sCredencial);
end;

procedure TfrmLogon.SubirScript(const ACredencial: string);
var
  bScriptEjecutado: Boolean;
  oPerfilFormulario: TPerfilConexion;
  oPerfilAdministrativo: TPerfilConexion;
begin
  DescartarConfiguracionConexionPendiente;
  try
    oPerfilFormulario := CrearPerfilConexionFormulario(
      edtNomBD.Text);
    oPerfilAdministrativo :=
      FFabricaConexiones.CrearPerfilAdministrativo(
        oPerfilFormulario);
    ConectarPerfilTemporal(
      oPerfilAdministrativo,
      ACredencial,
      False);
    if ExisteEsquemaLogonUniDAC(
         FConexionLogon,
         edtNomBD.Text) then
    begin
      ConectarPerfilTemporal(
        oPerfilFormulario,
        ACredencial,
        True);
    end;
    opendialog.Title := STituloCargarScript;
    opendialog.DefaultExtension := 'sql';
    openDialog.DefaultFolder := GetUserDeskFolder;

    if openDialog.Execute then
    begin
      bScriptEjecutado := False;
      try
        EjecutarScriptLogonUniDAC(
          FConexionLogon,
          opendialog.FileName,
          ResolverErrorScriptLogon);
        bScriptEjecutado := True;
      except
        on E: EModificacionTablaFacturacionProtegida do
        begin
          RegistroLog.RegistrarAviso(E.Message);
          MessageDlg_fza(E.Message, mtWarning, [mbOK], 0);
        end;
      end;
      if bScriptEjecutado then
      begin
        if FConfiguracionConexionPendiente then
          ConfirmarConfiguracionConexionVerificada;
        RegistroLog.RegistrarInformacion(
          'El script se ejecutó exitosamente');
        ShowMessage_fza(SScriptEjecutado);
      end;
    end
    else
    begin
      DescartarConfiguracionConexionPendiente;
      RegistroLog.RegistrarInformacion(
        'El script no fue ejecutado');
      ShowMessage_fza(SScriptNoEjecutado);
    end;
  finally
    DescartarConfiguracionConexionPendiente;
    if FConexionLogon.Connected then
      FConexionLogon.Disconnect;
  end;
end;

procedure TfrmLogon.FormCreate(Sender: TObject);
begin
  inherited;
  if Assigned(FRegistroLogArranque) then
    AsignarRegistroLog(FRegistroLogArranque);
  FRegistroLogArranque := nil;
  if EsOrdenParametrosNuevoEquipoValido then
  begin
    CrearCasoUsoPreparacionLogon(
      Self as IPasosPreparacionLogon).Ejecutar;
  end
  else
  begin
    FCerrarAplicacion := True;
    ShowMessage_fza(SErrorOrdenParametrosNuevoEquipo);
  end;
end;

procedure TfrmLogon.PrepararLogon;
begin
  InvalidarResultadoInicioSesion;
  CrearRepositorioLogonUniDAC(
    FFabricaConexiones,
    FRepositorioLogon,
    FConexionLogon);
  FAplicacionLogon := CrearAplicacionLogon(FRepositorioLogon);
  FCasoUsoRestauracion := CrearCasoUsoRestauracionConexion(
    CrearRepositorioRestauracionConexionUniDAC(
      FConexionLogon,
      FFabricaConexiones));
  // Tamano compacto del login (panel BBDD oculto) calculado desde las
  // coordenadas ya escaladas de los controles, para que los botones no se
  // recorten con escalado DPI (el .dfm no trae PixelsPerInch y el tamano
  // fijo anterior no se reescalaba).
  pnlBBDD.Visible := False;
  Self.ClientWidth :=
    pnlButtons.Left + pnlButtons.Width + pnlButtons.Left;
  AjustarAltoVentana;
  {$IFDEF DEBUG}
    RegistroLog.RegistrarInformacion('Arrancando en modo Debug');
  {$ENDIF}
  FCerrarAplicacion := False;
  FEnOperacionLarga := False;
  FCancelaOperacionSolicitada := False;
  FConfiguracionConexionPendiente := False;
  FCredencialConexionPendiente := '';
  FWorkerOperacion := nil;
  FResultadoLicencia :=
    TResultadoLicenciaAplicacion.CrearNoComprobada;
  Self.Position := poScreenCenter;
  edtUser.Text := '';

  GetIniValues;
  edtUser.Properties.OnChange := UsuarioCambiado;
  if FPerfilSoloLectura then
  begin
    RegistroLog.RegistrarAviso(SAvisoPerfilSoloLectura);
    chkAuto.Enabled := False;
    chkRememberUser.Enabled := False;
    chkRememberPassword.Enabled := False;
    if not (chkRememberUser.Checked and chkRememberPassword.Checked) then
      chkAuto.Checked := False;
    pnlLogin.Hint := SAvisoPerfilSoloLectura;
    pnlLogin.ShowHint := True;
    chkAuto.Hint := SAvisoPerfilSoloLectura;
    chkAuto.ShowHint := True;
  end;
  CargarPerfilConexion;
  MostrarPerfilEnUso;
end;

procedure TfrmLogon.CargarPerfilConexion;
var
  oPerfil: TPerfilConexion;
begin
  oPerfil := FFabricaConexiones.Perfil;
  edtHostName.Text := oPerfil.Servidor;
  edtPortBD.Text := IntToStr(oPerfil.Puerto);
  edtNomBD.Text := oPerfil.BaseDatos;
  edtUserBD.Text := oPerfil.Usuario;
  edtPassBD.Text := '';
  btnTunelSsh.Visible := oPerfil.Motor = mbMariaDB;
  btnTunelSsh.Enabled := Supports(FFabricaConexiones, IConfiguracionTunelSsh);
end;

procedure TfrmLogon.btnTunelSshClick(Sender: TObject);
var
  oConfiguracion: IConfiguracionTunelSsh;
  oTunel: TPerfilTunelSsh;
  sClave: string;
begin
  if Supports(FFabricaConexiones, IConfiguracionTunelSsh, oConfiguracion) then
  begin
    oTunel := FFabricaConexiones.Perfil.Ssh;
    if TfrmModalTunelSsh.Ejecutar(Self, oTunel, sClave,
      oConfiguracion.TieneCredencialSsh) then
    begin
      DescartarConfiguracionConexionPendiente;
      oConfiguracion.ActualizarTunelSsh(oTunel, sClave);
      if FConexionLogon.Connected then
        FConexionLogon.Disconnect;
    end;
  end;
end;

function TfrmLogon.CrearPerfilConexionFormulario(
  const ABaseDatos: string): TPerfilConexion;
begin
  Result := FFabricaConexiones.Perfil;
  Result.Servidor := Trim(edtHostName.Text);
  Result.Puerto := StrToIntDef(Trim(edtPortBD.Text), 0);
  Result.BaseDatos := Trim(ABaseDatos);
  Result.Usuario := Trim(edtUserBD.Text);
end;

function TfrmLogon.ConexionCoincideConPerfil(
  const APerfil: TPerfilConexion): Boolean;
begin
  Result := Assigned(FConexionLogon) and
    FConexionLogon.Connected and
    ((APerfil.Ssh.Habilitado and
      ConexionUsaDestinoTunelSsh(FConexionLogon, APerfil)) or
     (not APerfil.Ssh.Habilitado and
      SameText(FConexionLogon.Server, APerfil.Servidor) and
      (FConexionLogon.Port = APerfil.Puerto))) and
    SameText(FConexionLogon.Database, APerfil.BaseDatos) and
    SameText(FConexionLogon.Username, APerfil.Usuario);
end;

function TfrmLogon.PerfilFormularioCoincideConConfigurado: Boolean;
var
  oConfigurado: TPerfilConexion;
  oFormulario: TPerfilConexion;
begin
  oConfigurado := FFabricaConexiones.Perfil;
  oFormulario := CrearPerfilConexionFormulario(
    edtNomBD.Text);
  Result := (oFormulario.Motor = oConfigurado.Motor) and
    SameText(oFormulario.Servidor, oConfigurado.Servidor) and
    (oFormulario.Puerto = oConfigurado.Puerto) and
    SameText(oFormulario.BaseDatos, oConfigurado.BaseDatos) and
    SameText(oFormulario.Usuario, oConfigurado.Usuario);
end;

procedure TfrmLogon.ConectarPerfilTemporal(
  const APerfil: TPerfilConexion;
  const ACredencial: string;
  APrepararGuardado: Boolean);
begin
  DescartarConfiguracionConexionPendiente;
  if FConexionLogon.Connected then
    FConexionLogon.Disconnect;
  FFabricaConexiones.ConectarTemporal(
    FConexionLogon,
    APerfil,
    ACredencial);
  if APrepararGuardado then
  begin
    FPerfilConexionPendiente := APerfil;
    FCredencialConexionPendiente := ACredencial;
    FConfiguracionConexionPendiente := True;
  end;
end;

procedure TfrmLogon.ConectarPerfilFormulario(
  const ABaseDatos: string;
  APrepararGuardado: Boolean);
var
  sCredencial: string;
  oEstadoCredencial: IEstadoCredencialConexion;
begin
  sCredencial := edtPassBD.Text;
  FConexionSinCredencial := sCredencial = '';
  if (sCredencial = '') and
     SameText(ABaseDatos, edtNomBD.Text) and
     PerfilFormularioCoincideConConfigurado then
  begin
    // Aquí se conecta con la contraseña guardada en el perfil.
    FConexionSinCredencial :=
      Supports(FFabricaConexiones, IEstadoCredencialConexion,
        oEstadoCredencial) and
      not oEstadoCredencial.TieneCredencial;
    DescartarConfiguracionConexionPendiente;
    if FConexionLogon.Connected then
      FConexionLogon.Disconnect;
    FFabricaConexiones.Conectar(FConexionLogon);
  end
  else
  begin
    ConectarPerfilTemporal(
      CrearPerfilConexionFormulario(ABaseDatos),
      sCredencial,
      APrepararGuardado);
  end;
  // Conectó: lo que falle después ya no es por la contraseña.
  FConexionSinCredencial := False;
end;

procedure TfrmLogon.DesactivarArranqueAutomatico;
begin
  chkAuto.Checked := False;
  if not FPerfilSoloLectura then
    EscribirCadenaEnIni(FRutaIni, 'UserInfo', 'AutoLogin', 'No');
end;

procedure TfrmLogon.ConfirmarConfiguracionConexionVerificada;
begin
  if FConfiguracionConexionPendiente then
  begin
    FFabricaConexiones.ActualizarConfiguracion(
      FPerfilConexionPendiente,
      FCredencialConexionPendiente);
  end;
  if FPerfilSoloLectura then
  begin
    if FConfiguracionConexionPendiente then
      ShowMessage_fza(SAvisoPerfilSoloLectura);
  end
  else
    FFabricaConexiones.GuardarConfiguracion;
  edtPassBD.Text := '';
  DescartarConfiguracionConexionPendiente;
end;

procedure TfrmLogon.DescartarConfiguracionConexionPendiente;
begin
  FConfiguracionConexionPendiente := False;
  FPerfilConexionPendiente := Default(TPerfilConexion);
  FCredencialConexionPendiente := '';
end;

// FZ-ISSUE-399: sin contraseña el motor contesta con un texto que no
// lo dice («El token proporcionado a la función no es válido»). Si el
// servidor ni siquiera responde (2002, 2003, 2005) vale el aviso general.
function TfrmLogon.FaltaContrasenaBBDD(E: Exception): Boolean;
begin
  Result := FConexionSinCredencial and
     not ((E is EUniError) and
          ((EUniError(E).ErrorCode = 2002) or
           (EUniError(E).ErrorCode = 2003) or
           (EUniError(E).ErrorCode = 2005)));
end;

// FZ-ISSUE-2589: el instalador de MariaDB en Windows crea cuentas que
// admiten contraseña o el usuario de Windows. Si la contraseña no vale, el
// error que llega es el del segundo intento, escrito por Windows.
function RechazoIdentidadWindows(E: Exception): Boolean;
const
  CODIGOS: array[0..4] of Cardinal = (
    $80090303,  // SEC_E_TARGET_UNKNOWN
    $80090308,  // SEC_E_INVALID_TOKEN
    $8009030C,  // SEC_E_LOGON_DENIED
    $8009030E,  // SEC_E_NO_CREDENTIALS
    $80090311); // SEC_E_NO_AUTHENTICATING_AUTHORITY
var
  iCodigo: Cardinal;
  sTexto: string;
begin
  Result := False;
  for iCodigo in CODIGOS do
  begin
    sTexto := SysErrorMessage(iCodigo).TrimRight(['.', ' ']);
    if (sTexto <> '') and (Pos(sTexto, E.Message) > 0) then
      Result := True;
  end;
end;

function TfrmLogon.MensajeErrorConexionServidor(E: Exception): string;
var
  iCodigo: Integer;
  sError, sBoton: string;
begin
  iCodigo := 0;
  if E is EUniError then
    iCodigo := EUniError(E).ErrorCode;
  sError := LowerCase(E.Message);
  if (iCodigo = 1044) or (iCodigo = 1049) or
     (Pos('unknown database', sError) > 0) or
     ((Pos('access denied', sError) > 0) and
      (Pos('to database', sError) > 0)) then
    Result := SErrorAccesoBaseLogon
  else if FaltaContrasenaBBDD(E) then
    Result := SErrorConexionSinContrasenaBBDD
  else if (iCodigo = 1045) or (Pos('access denied', sError) > 0) or
          RechazoIdentidadWindows(E) then
    Result := SErrorCredencialesLogon
  else
    Result := SErrorConexionServidorBBDD;
  // Con el panel abierto no hace falta mandar a él.
  if not pnlBBDD.Visible then
  begin
    sBoton := StringReplace(btnConf.Caption, '&', '', [rfReplaceAll]);
    Result := Result + sLineBreak + sLineBreak +
      Format(SRevisarConexionLogon, [sBoton]);
  end;
end;

// FZ-ISSUE-2571: los botones se nombran como se leen, en cada idioma.
function TfrmLogon.MensajeEstructuraBBDD(const ADetalle: string): string;

  function Rotulo(ABoton: TcxButton): string;
  begin
    Result := StringReplace(ABoton.Caption, '&', '', [rfReplaceAll]);
  end;

begin
  Result := Format(SAvisoEstructuraBBDD, [ADetalle, Rotulo(btnConf),
    Rotulo(btnSubirScript), Rotulo(btnRecover)]);
end;

function TfrmLogon.MensajeErrorConexionBBDD(E: Exception): string;
begin
  Result := MensajeErrorConexionServidor(E);
end;

// Deja el cursor en la contraseña de la base de datos. En el arranque el
// aviso sale antes de mostrar el formulario y SetFocus no es posible.
procedure TfrmLogon.EnfocarContrasenaBBDD;
begin
  if pnlBBDD.Visible and edtPassBD.CanFocus then
  begin
    if Visible then
      edtPassBD.SetFocus
    else
      ActiveControl := edtPassBD;
  end;
end;

function TfrmLogon.ConectarServidorLogon: Boolean;
begin
  Result := True;
  try
    ConectarPerfilFormulario(
      edtNomBD.Text,
      True);
  except
    on E: Exception do
    begin
      DescartarConfiguracionConexionPendiente;
      RegistroLog.RegistrarError(E.Message);
      ShowMessage_fza(MensajeErrorConexionServidor(E));
      DesactivarArranqueAutomatico;
      if not pnlBBDD.Visible then
        btnConfClick(Self);
      if FConexionSinCredencial then
        EnfocarContrasenaBBDD;
      Result := False;
    end;
  end;
end;

function TfrmLogon.ValidarEstructuraLogon: Boolean;
var
  CheckResult: TDBStructureCheckResult;
begin
  Result := True;
  CheckResult := UniDataDBStructureRepositorio.TDBStructureChecker.Check(
    FConexionLogon,
    edtNomBD.Text);
  if not CheckResult.IsOK then
  begin
    RegistroLog.RegistrarError('Estructura BBDD no válida: ' +
                          CheckResult.FormattedMessage);
    ShowMessage_fza(MensajeEstructuraBBDD(CheckResult.FormattedMessage));
    DesactivarArranqueAutomatico;
    if not pnlBBDD.Visible then
      btnConfClick(Self);
    if FConexionLogon.Connected then
      FConexionLogon.Disconnect;
    DescartarConfiguracionConexionPendiente;
    Result := False;
  end;
end;

function TfrmLogon.ConectarAplicacionLogon: Boolean;
var
  oPerfil: TPerfilConexion;
begin
  Result := True;
  try
    oPerfil := CrearPerfilConexionFormulario(
      edtNomBD.Text);
    if not ConexionCoincideConPerfil(oPerfil) then
    begin
      ConectarPerfilFormulario(
        edtNomBD.Text,
        True);
    end;
    ConfirmarConfiguracionConexionVerificada;
  except
    on E: Exception do
    begin
      DescartarConfiguracionConexionPendiente;
      RegistroLog.RegistrarError(E.Message);
      ShowMessage_fza(MensajeErrorConexionBBDD(E));
      DesactivarArranqueAutomatico;
      if not pnlBBDD.Visible then
        btnConfClick(Self);
      if FConexionSinCredencial then
        EnfocarContrasenaBBDD;
      Result := False;
    end;
  end;
end;


function TfrmLogon.PrepararLicenciaLogon: Boolean;
begin
  AplicarTraduccionesPantalla;
  Result := True;
  if HayConmutadorRegistroLicencia then
    Result := ProcesarLicenciaAplicacion('');
end;

procedure TfrmLogon.PrepararNuevoEquipo;
var
  bConmutadorMantenimiento: Boolean;
  bContinuarPreparacion: Boolean;
  bPendienteInstalacion: Boolean;
  oPerfil: TPerfilConexion;
  sContrasenaNueva: string;
  sRutaIni: string;
begin
  sRutaIni := FRutaIni;
  bConmutadorMantenimiento := HayConmutadorNuevoEquipo;
  bPendienteInstalacion := HayNuevoEquipoPendienteEnIni(sRutaIni);
  if bPendienteInstalacion then
  begin
    oPerfil := FFabricaConexiones.Perfil;
    bPendienteInstalacion := EsPerfilInstalacionDemoLocal(
      oPerfil.Servidor, oPerfil.BaseDatos,
      oPerfil.Usuario, oPerfil.Puerto);
    if not bPendienteInstalacion then
    begin
      RegistroLog.RegistrarAviso(
        'Se ignoró una marca de nuevo equipo fuera del perfil demo local.');
    end;
  end;
  bContinuarPreparacion := bConmutadorMantenimiento or
    bPendienteInstalacion;
  if bContinuarPreparacion then
  begin
    { El destino no se toma del INI: NomUser es editable y no concede
      autoridad para restablecer una cuenta arbitraria. }
    edtUser.Text := USUARIO_INICIAL_NUEVO_EQUIPO;
    bContinuarPreparacion := TfrmModalGenPass.SolicitarNueva(
      Self, edtUser.Text, sContrasenaNueva);
    if not bContinuarPreparacion then
    begin
      RegistroLog.RegistrarInformacion(
        'Configuración de nuevo equipo cancelada.');
      FCerrarAplicacion := True;
    end;
  end;
  if bContinuarPreparacion then
  begin
    try
      try
        FAplicacionLogon.EstablecerContrasenaNuevoEquipo(
          edtUser.Text, sContrasenaNueva,
          bPendienteInstalacion and not bConmutadorMantenimiento);
      except
        on E: ENuevoEquipoDemoYaPreparado do
        begin
          try
            CompletarNuevoEquipoPendienteEnIni(sRutaIni);
          except
            on ECompletar: Exception do
            begin
              RegistroLog.RegistrarAviso(
                'No se pudo retirar la marca ya consumida de primera ' +
                'ejecución: ' + ECompletar.Message);
            end;
          end;
          RegistroLog.RegistrarAviso(E.Message);
          ShowMessage_fza(E.Message);
          bContinuarPreparacion := False;
        end;
        on E: Exception do
        begin
          RegistroLog.RegistrarError(
            'No se pudo completar el arranque de mantenimiento: ' +
            E.ClassName + ': ' + E.Message);
          ShowMessage_fza(Format(SErrorPrepararNuevoEquipo, [E.Message]));
          edtPass.Text := '';
          FCerrarAplicacion := True;
          bContinuarPreparacion := False;
        end;
      end;
      if bContinuarPreparacion then
      begin
        edtPass.Text := sContrasenaNueva;
        { Conserva exactamente las opciones existentes, pero sustituye ahora
          la credencial recordada para no dejar la contraseña anterior si el
          usuario cierra el login manual que pueda mostrarse a continuación. }
        try
          SetIniValues(False);
        except
          on E: Exception do
          begin
            RegistroLog.RegistrarError(
              'La contraseña se cambió, pero no se pudieron guardar las ' +
              'preferencias de inicio: ' + E.ClassName + ': ' + E.Message);
            ShowMessage_fza(Format(
              SErrorGuardarInicioTrasNuevoEquipo,
              [E.Message]));
          end;
        end;
        if bPendienteInstalacion then
        begin
          try
            CompletarNuevoEquipoPendienteEnIni(sRutaIni);
          except
            on E: Exception do
            begin
              RegistroLog.RegistrarAviso(
                'La contraseña se cambió, pero quedó pendiente retirar la ' +
                'marca de primera ejecución: ' + E.Message);
              ShowMessage_fza(Format(
                SErrorCompletarNuevoEquipoPendiente,
                [E.Message]));
            end;
          end;
        end;
        RegistroLog.RegistrarInformacion(
          'Contraseña de acceso restablecida mediante el arranque de ' +
          'mantenimiento.');
      end;
    finally
      { El control conserva la única copia que consumirá el login. }
      sContrasenaNueva := '';
    end;
  end;
end;

function TfrmLogon.ConexionAplicacionPreparada: Boolean;
var
  CheckResult: TDBStructureCheckResult;
  oPerfil: TPerfilConexion;
begin
  Result := False;
  oPerfil := CrearPerfilConexionFormulario(
    edtNomBD.Text);
  try
    if ConexionCoincideConPerfil(oPerfil) and
       (edtPassBD.Text = '') then
    begin
      ConfirmarConfiguracionConexionVerificada;
      Result := True;
    end;
    if not Result then
    begin
      ConectarPerfilFormulario(
        edtNomBD.Text,
        True);
      CheckResult := UniDataDBStructureRepositorio.TDBStructureChecker.Check(
        FConexionLogon,
        edtNomBD.Text);
      if CheckResult.IsOK then
      begin
        ConfirmarConfiguracionConexionVerificada;
        Result := True;
      end
      else
      begin
        RegistroLog.RegistrarError('Estructura BBDD no válida: ' +
                              CheckResult.FormattedMessage);
        ShowMessage_fza(
          MensajeEstructuraBBDD(CheckResult.FormattedMessage));
        DesactivarArranqueAutomatico;
        if not pnlBBDD.Visible then
          btnConfClick(Self);
        if FConexionLogon.Connected then
          FConexionLogon.Disconnect;
        DescartarConfiguracionConexionPendiente;
      end;
    end;
  except
    on E: Exception do
    begin
      DescartarConfiguracionConexionPendiente;
      RegistroLog.RegistrarError(E.Message);
      ShowMessage_fza(MensajeErrorConexionBBDD(E));
      DesactivarArranqueAutomatico;
      if not pnlBBDD.Visible then
        btnConfClick(Self);
      if FConexionSinCredencial then
        EnfocarContrasenaBBDD;
    end;
  end;
end;

function TfrmLogon.LicenciaAplicacionPreparada: Boolean;
begin
  Result := ConexionAplicacionPreparada;
  if Result and HayConmutadorRegistroLicencia then
    Result := PrepararLicenciaLogon;
end;

function TfrmLogon.ProcesarLicenciaAplicacion(
  const AEmpresa: string): Boolean;
var
  Estado: TEstadoLicenciaAplicacion;
  sMensaje,
  sCodigoEsperado,
  sCodigoGuardado,
  sCodigo,
  sDetalleNifs,
  sRutaIni: string;
  iNumeroNifs: Integer;
begin
  Result := True;
  FResultadoLicencia.Comprobada := False;
  FResultadoLicencia.BBDD := FConexionLogon.Database;
  FResultadoLicencia.Empresa := AEmpresa;
  FResultadoLicencia.Estado := elaInvalida;
  FResultadoLicencia.Mensaje := '';
  RegistroLog.RegistrarInformacion(Format(
    'Licencia: INI=%s; servidor=%s; puerto=%d; base=%s',
    [RutaIniLicenciaAplicacion, FConexionLogon.Server,
     FConexionLogon.Port, FConexionLogon.Database]));
  if HayConmutadorRegistroLicencia then
  begin
    Result := False;
    FCerrarAplicacion := True;
    InvalidarResultadoInicioSesion;
    try
      if UniDataLicenciaAplicacionRepositorio.RegistrarLicenciaAplicacion(
                                     FConexionLogon,
                                     sCodigo,
                                     iNumeroNifs,
                                     sDetalleNifs,
                                     sRutaIni) then
      begin
        FResultadoLicencia.Comprobada := True;
        FResultadoLicencia.Estado := elaValida;
        FResultadoLicencia.Mensaje := SMensajeLicenciaEstablecida;
        RegistroLog.RegistrarInformacion(
          'Licencia establecida. Código: ' + sCodigo);
        // La licencia sale de los NIF de la base conectada: se dice cuál
        // es, para que no pase inadvertido un perfil que apunta a otra.
        ShowMessage_fza(
          Format(SLicenciaEstablecida,
            [sCodigo, iNumeroNifs, sRutaIni, Trim(sDetalleNifs)]) +
          sLineBreak + sLineBreak +
          Format(SLicenciaBaseDatos,
            [FConexionLogon.Database, FConexionLogon.Server,
             FConexionLogon.Port]));
      end
      else
      begin
        FResultadoLicencia.Comprobada := True;
        FResultadoLicencia.Estado := elaSinNifEmpresa;
        FResultadoLicencia.Mensaje := SMensajeLicenciaSinNifEmpresa;
        RegistroLog.RegistrarInformacion(
          'No se establece licencia porque no hay NIF de empresa.');
        ShowMessage_fza(SLicenciaNoEstablecidaSinNif);
      end;
    except
      on E: Exception do
      begin
        FResultadoLicencia.Mensaje := E.Message;
        RegistroLog.RegistrarError(
          'Error estableciendo licencia: ' + E.Message);
        ShowMessage_fza(Format(SErrorEstablecerLicencia, [E.Message]));
      end;
    end;
  end
  else
  begin
    try
      if UniDataLicenciaAplicacionRepositorio.ComprobarLicenciaAplicacion(
                                     FConexionLogon,
                                     Estado,
                                     sMensaje,
                                     sCodigoEsperado,
                                     sCodigoGuardado,
                                     AEmpresa) then
      begin
        FResultadoLicencia.Comprobada := True;
        FResultadoLicencia.Estado := Estado;
        FResultadoLicencia.Mensaje := sMensaje;
        if Estado = elaSinNifEmpresa then
          RegistroLog.RegistrarInformacion(sMensaje)
        else
          RegistroLog.RegistrarInformacion('Licencia de aplicación válida.');
      end
      else
      begin
        FResultadoLicencia.Comprobada := True;
        FResultadoLicencia.Estado := Estado;
        FResultadoLicencia.Mensaje :=
          Format(SFormatoMensajeCopiaDemo, [sMensaje]);
        RegistroLog.RegistrarAviso('Aplicación en modo DEMO. ' + sMensaje);
      end;
    except
      on E: Exception do
      begin
        FResultadoLicencia.Comprobada := True;
        FResultadoLicencia.Estado := elaInvalida;
        FResultadoLicencia.Mensaje :=
          Format(SFormatoMensajeCopiaDemo, [E.Message]);
        RegistroLog.RegistrarError('Error validando licencia: ' + E.Message);
        RegistroLog.RegistrarAviso('Aplicación en modo DEMO por error ' +
                                'validando licencia.');
      end;
    end;
  end;
end;

procedure TfrmLogon.EditorConexionMouseUp(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  iMomento: UInt64;
begin
  if Button = mbLeft then
  begin
    iMomento := GetTickCount64;
    if (FEditorUltimoClic = Sender) and
       (iMomento - FMomentoUltimoClic <= GetDoubleClickTime) and
       (Abs(X - FPosicionUltimoClic.X) <=
        GetSystemMetrics(SM_CXDOUBLECLK)) and
       (Abs(Y - FPosicionUltimoClic.Y) <=
        GetSystemMetrics(SM_CYDOUBLECLK)) then
      Inc(FClicsEditor)
    else
      FClicsEditor := 1;
    FEditorUltimoClic := Sender;
    FMomentoUltimoClic := iMomento;
    FPosicionUltimoClic.X := X;
    FPosicionUltimoClic.Y := Y;
    if FClicsEditor = 3 then
    begin
      TcxTextEdit(Sender).SelectAll;
      FClicsEditor := 0;
    end;
  end
  else
    FClicsEditor := 0;
end;

// FZ-ISSUE-2454: el panel de la base de datos es más alto que el acceso.
// Durante una operación manda la barra de progreso.
procedure TfrmLogon.AjustarAltoVentana;
var
  iAlto: Integer;
begin
  if not FEnOperacionLarga then
  begin
    iAlto := pnlButtons.Top + pnlButtons.Height + pnlLogin.Top;
    if pnlBBDD.Visible and (iAlto < pnlBBDD.Top + pnlBBDD.Height) then
      iAlto := pnlBBDD.Top + pnlBBDD.Height;
    ClientHeight := iAlto;
  end;
end;

procedure TfrmLogon.btnConfClick(Sender: TObject);
begin
  if (pnlBBDD.Visible = True) then
  begin
    pnlBBDD.Visible := False;
    ClientWidth := pnlButtons.Left + pnlButtons.Width + pnlButtons.Left;
  end
  else
  begin
    pnlBBDD.Visible := True;
    ClientWidth := pnlBBDD.Left + pnlBBDD.Width + pnlButtons.Left;
  end;
  AjustarAltoVentana;
end;

procedure TfrmLogon.BloquearPantallaOperacion;
begin
  FEnOperacionLarga := True;
  Screen.Cursor := crHourGlass;
  btnAceptar.Enabled := False;
  btnSalir.Enabled := False;
  btnConf.Enabled := False;
  btnPerfiles.Enabled := False;
  btnTest.Enabled := False;
  btnSubirScript.Enabled := False;
  btnCopiaSeguridad.Enabled := False;
  btnRecover.Enabled := False;
  btnTunelSsh.Enabled := False;
  edtUser.Enabled := False;
  edtPass.Enabled := False;
  chkRememberUser.Enabled := False;
  chkRememberPassword.Enabled := False;
  chkAuto.Enabled := False;
  edtHostName.Enabled := False;
  edtPortBD.Enabled := False;
  edtNomBD.Enabled := False;
  edtUserBD.Enabled := False;
  edtPassBD.Enabled := False;
end;

procedure TfrmLogon.DesbloquearPantallaOperacion;
begin
  FEnOperacionLarga := False;
  FRestaurandoCopia := False;
  Screen.Cursor := crDefault;
  btnAceptar.Enabled := True;
  btnSalir.Enabled := True;
  btnConf.Enabled := True;
  btnPerfiles.Enabled := True;
  btnTest.Enabled := True;
  btnSubirScript.Enabled := True;
  btnCopiaSeguridad.Enabled := True;
  btnRecover.Enabled := True;
  btnTunelSsh.Enabled := Supports(FFabricaConexiones, IConfiguracionTunelSsh);
  edtUser.Enabled := True;
  edtPass.Enabled := True;
  chkRememberUser.Enabled := not FPerfilSoloLectura;
  chkRememberPassword.Enabled := not FPerfilSoloLectura;
  chkAuto.Enabled := not FPerfilSoloLectura;
  edtHostName.Enabled := True;
  edtPortBD.Enabled := True;
  edtNomBD.Enabled := True;
  edtUserBD.Enabled := True;
  edtPassBD.Enabled := True;
end;

procedure TfrmLogon.RecolocarBarraProgreso;
var
  iAltoBarra: Integer;
  iAltoDetalle: Integer;
  iAltoNecesario: Integer;
  iAltoTitulo: Integer;
  iAncho: Integer;
  iMargen: Integer;
  iSeparacion: Integer;
  iTopAcciones: Integer;
begin
  if FProgressPanel <> nil then
  begin
    iMargen := MulDiv(
      4, CurrentPPI, USER_DEFAULT_SCREEN_DPI);
    iSeparacion := MulDiv(
      4, CurrentPPI, USER_DEFAULT_SCREEN_DPI);
    iAltoTitulo := MulDiv(
      24, CurrentPPI, USER_DEFAULT_SCREEN_DPI);
    iAltoDetalle := MulDiv(
      42, CurrentPPI, USER_DEFAULT_SCREEN_DPI);
    iAltoBarra := MulDiv(
      22, CurrentPPI, USER_DEFAULT_SCREEN_DPI);
    iTopAcciones := btnTest.Top;
    if btnSubirScript.Top < iTopAcciones then
      iTopAcciones := btnSubirScript.Top;
    if btnCopiaSeguridad.Top < iTopAcciones then
      iTopAcciones := btnCopiaSeguridad.Top;
    if btnRecover.Top < iTopAcciones then
      iTopAcciones := btnRecover.Top;
    iAncho := btnRecover.Left + btnRecover.Width -
      btnCopiaSeguridad.Left;
    FProgressPanel.Left := btnCopiaSeguridad.Left;
    FProgressPanel.Top := iTopAcciones;
    FProgressPanel.Width := iAncho;
    if FProgressLabel <> nil then
    begin
      FProgressLabel.Left := 0;
      FProgressLabel.Top := 0;
      FProgressLabel.Width := FProgressPanel.Width;
      FProgressLabel.Height := iAltoTitulo;
    end;
    if FProgressDetailLabel <> nil then
    begin
      FProgressDetailLabel.Left := 0;
      FProgressDetailLabel.Top := iAltoTitulo + iSeparacion;
      FProgressDetailLabel.Width := FProgressPanel.Width;
      FProgressDetailLabel.Height := iAltoDetalle;
    end;
    if FProgressBar <> nil then
    begin
      FProgressBar.Left := 0;
      FProgressBar.Top := iAltoTitulo + iAltoDetalle +
        (iSeparacion * 2);
      FProgressBar.Width := FProgressPanel.Width;
      FProgressBar.Height := iAltoBarra;
    end;
    FProgressPanel.Height := iAltoTitulo + iAltoDetalle +
      iAltoBarra + (iSeparacion * 2);
    iAltoNecesario := FProgressPanel.Top +
      FProgressPanel.Height + iMargen;
    if pnlBBDD.ClientHeight < iAltoNecesario then
    begin
      pnlBBDD.Height := pnlBBDD.Height +
        iAltoNecesario - pnlBBDD.ClientHeight;
    end;
    iAltoNecesario := pnlBBDD.Top + pnlBBDD.Height;
    if ClientHeight < iAltoNecesario then
    begin
      ClientHeight := iAltoNecesario;
      MakeFullyVisible(Monitor);
    end;
  end;
end;

procedure TfrmLogon.MostrarBarraProgreso(const ATextoInicial: string);
begin
  // La barra vive en el panel de la base de datos. Desde Otros > Recuperar
  // copia está cerrado y no se veía nada (FZ-ISSUE-2557).
  if not pnlBBDD.Visible then
  begin
    FPanelAbiertoPorProgreso := True;
    btnConfClick(Self);
  end;
  if not FEnOperacionLarga then
  begin
    FAlturaClienteSinProgreso := ClientHeight;
    FAlturaPanelBBDDSinProgreso := pnlBBDD.Height;
    FPpiSinProgreso := CurrentPPI;
  end;
  BloquearPantallaOperacion;
  btnTest.Visible := False;
  btnSubirScript.Visible := False;
  btnCopiaSeguridad.Visible := False;
  btnRecover.Visible := False;
  if FProgressPanel = nil then
  begin
    FProgressPanel := TPanel.Create(Self);
    FProgressPanel.Visible := False;
    FProgressPanel.Parent := pnlBBDD;
    FProgressPanel.BevelOuter := bvNone;
    FProgressPanel.ParentBackground := False;
    FProgressPanel.Color := pnlBBDD.Color;
  end;
  if FProgressBar = nil then
  begin
    FProgressBar := TcxProgressBar.Create(Self);
    FProgressBar.Parent := FProgressPanel;
    FProgressBar.Properties.Max := 100;
    FProgressBar.Properties.ShowTextStyle := cxtsPercent;
    FProgressBar.Position := 0;
    FProgressBar.TabStop := False;
  end;
  if FProgressLabel = nil then
  begin
    FProgressLabel := TcxLabel.Create(Self);
    FProgressLabel.Parent := FProgressPanel;
    FProgressLabel.AutoSize := False;
    FProgressLabel.Caption := '';
    FProgressLabel.Properties.ShowEndEllipsis := True;
    FProgressLabel.Transparent := True;
    FProgressLabel.Style.Color := pnlBBDD.Color;
    FProgressLabel.Style.Font.Style := [fsBold];
    FProgressLabel.ShowHint := True;
  end;
  if FProgressDetailLabel = nil then
  begin
    FProgressDetailLabel := TcxLabel.Create(Self);
    FProgressDetailLabel.Parent := FProgressPanel;
    FProgressDetailLabel.AutoSize := False;
    FProgressDetailLabel.Caption := '';
    FProgressDetailLabel.Properties.WordWrap := True;
    FProgressDetailLabel.Transparent := True;
    FProgressDetailLabel.Style.Color := pnlBBDD.Color;
    FProgressDetailLabel.ShowHint := True;
  end;
  RecolocarBarraProgreso;
  FProgressPanel.Visible := True;
  FProgressLabel.Visible := True;
  FProgressDetailLabel.Visible := True;
  FProgressBar.Visible := True;
  FProgressBar.Position := 0;
  if ATextoInicial = '' then
    FProgressLabel.Caption := SCaptionPreparando
  else
    FProgressLabel.Caption := ATextoInicial;
  FProgressLabel.Hint := FProgressLabel.Caption;
  FProgressDetailLabel.Caption := '';
  FProgressDetailLabel.Hint := '';
  FProgressPanel.BringToFront;
  FProgressBar.Update;
  FProgressLabel.Update;
  FProgressDetailLabel.Update;
end;

procedure TfrmLogon.OcultarBarraProgreso;
begin
  if FProgressBar <> nil then
    FProgressBar.Visible := False;
  if FProgressLabel <> nil then
    FProgressLabel.Visible := False;
  if FProgressDetailLabel <> nil then
    FProgressDetailLabel.Visible := False;
  if FProgressPanel <> nil then
    FProgressPanel.Visible := False;
  btnTest.Visible := True;
  btnSubirScript.Visible := True;
  btnCopiaSeguridad.Visible := True;
  btnRecover.Visible := True;
  if (FAlturaPanelBBDDSinProgreso > 0) and
     (FPpiSinProgreso > 0) then
  begin
    pnlBBDD.Height := MulDiv(
      FAlturaPanelBBDDSinProgreso,
      CurrentPPI,
      FPpiSinProgreso);
  end;
  if (FAlturaClienteSinProgreso > 0) and
     (FPpiSinProgreso > 0) then
  begin
    ClientHeight := MulDiv(
      FAlturaClienteSinProgreso,
      CurrentPPI,
      FPpiSinProgreso);
  end;
  FAlturaPanelBBDDSinProgreso := 0;
  FAlturaClienteSinProgreso := 0;
  FPpiSinProgreso := 0;
  DesbloquearPantallaOperacion;
  if FPanelAbiertoPorProgreso and pnlBBDD.Visible then
    btnConfClick(Self);
  FPanelAbiertoPorProgreso := False;
end;

function TfrmLogon.PorcentajeProgreso(AValor, ATotal: Integer): Integer;
begin
  Result := 0;
  if ATotal > 0 then
  begin
    Result := Trunc((AValor * 100.0) / ATotal);
    if Result < 0 then
      Result := 0;
    if Result > 100 then
      Result := 100;
  end;
end;

function TfrmLogon.TextoEtapaProgreso(const AEtapa: string): string;
var
  sEtapa: string;
begin
  sEtapa := Trim(AEtapa);
  sEtapa := StringReplace(sEtapa, ' (KB)', '', [rfReplaceAll, rfIgnoreCase]);
  if sEtapa = '' then
    sEtapa := SCaptionProcesandoProgresoLogon;
  Result := sEtapa;
end;

function TfrmLogon.TextoDetalleProgreso(
  APaso, ATotal, AFilaGlobal,
  AFilasGlobalTotal: Integer): string;
var
  sTotal: string;
begin
  Result := '';
  if ATotal > 0 then
  begin
    Result := Format(
      '%s / %s (%d%%)',
      [FormatFloat('#,##0', APaso),
       FormatFloat('#,##0', ATotal),
       PorcentajeProgreso(APaso, ATotal)]);
  end;
  if (AFilasGlobalTotal > 0) and
     ((AFilaGlobal <> APaso) or
      (AFilasGlobalTotal <> ATotal)) then
  begin
    sTotal := Format(
      SFormatoProgresoTotalLogon,
      [FormatFloat('#,##0', AFilaGlobal),
       FormatFloat('#,##0', AFilasGlobalTotal),
       PorcentajeProgreso(AFilaGlobal, AFilasGlobalTotal)]);
    if Result <> '' then
      Result := Result + sLineBreak;
    Result := Result + sTotal;
  end;
end;

procedure TfrmLogon.SolicitarCancelarOperacionEnCurso;
var
  sPregunta: string;
begin
  if FEnOperacionLarga then
  begin
    sPregunta := SPreguntaCancelarOperacion;
    if FRestaurandoCopia then
      sPregunta := SPreguntaCancelarRestauracion;
    if FCancelaOperacionSolicitada then
      ShowMessage_fza(SCancelacionSolicitada)
    else if MessageDlg_fza(sPregunta, mtWarning, [mbYes, mbNo], 0,
                       mbNo) = mrYes then
    begin
      FCancelaOperacionSolicitada := True;
      if Assigned(FWorkerOperacion) then
        FWorkerOperacion.Terminate;
      if FProgressLabel <> nil then
      begin
        FProgressLabel.Caption := SCaptionCancelandoOperacion;
        FProgressLabel.Hint := FProgressLabel.Caption;
        FProgressLabel.Update;
      end;
      if FProgressDetailLabel <> nil then
      begin
        FProgressDetailLabel.Caption := '';
        FProgressDetailLabel.Hint := '';
        FProgressDetailLabel.Update;
      end;
    end;
  end;
end;

procedure TfrmLogon.WorkerProgreso(const AEtapa: string;
                                   APaso, ATotal: Integer;
                                   AFilaGlobal,
                                   AFilasGlobalTotal: Integer);
var
  iValor: Integer;
  iTotal: Integer;
begin
  if (FProgressBar <> nil) and FProgressBar.Visible then
  begin
    iValor := APaso;
    iTotal := ATotal;
    if AFilasGlobalTotal > 0 then
    begin
      iValor := AFilaGlobal;
      iTotal := AFilasGlobalTotal;
    end;
    FProgressBar.Properties.Max := 100;
    FProgressBar.Position := PorcentajeProgreso(iValor, iTotal);
    FProgressLabel.Caption := TextoEtapaProgreso(AEtapa);
    FProgressLabel.Hint := FProgressLabel.Caption;
    FProgressDetailLabel.Caption := TextoDetalleProgreso(
      APaso,
      ATotal,
      AFilaGlobal,
      AFilasGlobalTotal);
    FProgressDetailLabel.Hint := FProgressDetailLabel.Caption;
    FProgressBar.Update;
    FProgressLabel.Update;
    FProgressDetailLabel.Update;
  end;
end;

procedure TfrmLogon.BackupFinalizar(
  AResultado: TResultadoCopiaSeguridad;
  const AError: string; ALogBuffer: TStringList);
begin
  FWorkerOperacion := nil;
  FCancelaOperacionSolicitada := False;
  OcultarBarraProgreso;
  FCasoUsoRestauracion := CrearCasoUsoRestauracionConexion(
    CrearRepositorioRestauracionConexionUniDAC(
      FConexionLogon,
      FFabricaConexiones));
  if AResultado = rcsCancelada then
    ShowMessage_fza(SOperacionCancelada)
  else if AResultado = rcsCompletada then
  begin
    RegistroLog.RegistrarInformacion(
      edtUser.Text + ' Guardó copia exitosamente');
    ShowMessage_fza(Format(SInfoCopiaSeguridadGuardadaEn,
      [saveDialog.FileName]));
  end
  else
  begin
    RegistroLog.RegistrarError('La copia falló: ' + AError);
    ShowMessage_fza(Format(SErrorCrearCopiaSeguridad, [AError]));
  end;
end;

procedure TfrmLogon.RestoreFinalizar(
  AResultado: TResultadoCopiaSeguridad;
  const AError: string; ALogBuffer: TStringList);
var
  LogForm: TfrmMtoModalScriptLog;
  sCabecera, sCancelada, sError, sHecho: string;
begin
  FWorkerOperacion := nil;
  FCancelaOperacionSolicitada := False;
  OcultarBarraProgreso;
  sCabecera := SEncabezadoRestauracionCopiaSeguridadLogon;
  sCancelada := SRestauracionCancelada;
  sError := SErrorRestaurarCopiaSeguridad;
  sHecho := SInfoCopiaRecuperada;
  if FEjecutandoScript then
  begin
    sHecho := SScriptSuccess;
    sCabecera := SEncabezadoEjecucionScript;
    sCancelada := SAvisoRestauracionCancelada;
    sError := SErrorEjecutarScript;
  end;
  if AResultado = rcsCancelada then
  begin
    if ALogBuffer <> nil then
      FreeAndNil(ALogBuffer);
    ShowMessage_fza(sCancelada);
  end
  else
  begin
    LogForm := TfrmMtoModalScriptLog.Create(Self);
    if not FEjecutandoScript then
      LogForm.Caption := STituloProgresoRecuperacionCopia;
    LogForm.LogMemo.Lines.Add(sCabecera);
    LogForm.LogMemo.Lines.Add(
      '-------------------------------------------------');
    if ALogBuffer <> nil then
    begin
      LogForm.AppendLines(ALogBuffer);
      FreeAndNil(ALogBuffer);
    end;
    LogForm.Show;
    if AResultado = rcsCompletada then
      ShowMessage_fza(sHecho)
    else
    begin
      RegistroLog.RegistrarError('Error en restauración: ' + AError);
      ShowMessage_fza(Format(sError, [AError]));
    end;
  end;
  ReiniciarServiciosLogonTrasRestauracion;
end;

function TfrmLogon.EsAdministradorAutenticado(
  const AResultado: TResultadoAutenticacionLogon): Boolean;
var
  oIdentidad: TIdentidadSesion;
begin
  oIdentidad := TIdentidadSesion.Crear(
    AResultado.Usuario,
    AResultado.Grupo,
    AResultado.EsGrupoAdministrador);
  Result := oIdentidad.EsAdministrador;
end;

procedure TfrmLogon.IniciarRestauracionAdministrativa;
var
  oContexto: TContextoLogonRestauracionVcl;
begin
  oContexto := CrearContextoLogonRestauracionVcl(Self);
  oContexto.RutaFichero := FRutaRestauracionAdministrativa;
  oContexto.ContrasenaConexion := FConexionLogon.Password;
  oContexto.AdministradorAutenticado := True;
  try
    TCoordinadorLogonRestauracionVcl.Ejecutar(oContexto);
    FRutaRestauracionAdministrativa := '';
  except
    FWorkerOperacion := nil;
    FCancelaOperacionSolicitada := False;
    if FEnOperacionLarga then
      OcultarBarraProgreso;
    raise;
  end;
end;

procedure TfrmLogon.ReiniciarServiciosLogonTrasRestauracion;
begin
  FRutaRestauracionAdministrativa := '';
  AsignarTraducciones(nil);
  FCasoUsoRestauracion := nil;
  FAplicacionLogon := nil;
  if Assigned(FConexionLogon) and FConexionLogon.Connected then
  begin
    FConexionLogon.RemoveFromPool;
    FConexionLogon.Disconnect;
  end;
  FRepositorioLogon := nil;
  FConexionLogon := nil;
  PrepararLogon;
end;

// Lo que tendría que ejecutar el administrador del servidor para que el
// programa arranque con esta cuenta. Si no se puede mirar no se avisa: la
// propia recuperación dirá qué falla al conectar.
function TfrmLogon.PermisosQueFaltan(const ACredencial: string): string;
var
  oConexion: TUniConnection;
begin
  Result := '';
  oConexion := FFabricaConexiones.CrearConexion(nil);
  try
    try
      FFabricaConexiones.ConectarTemporal(oConexion,
        FFabricaConexiones.CrearPerfilAdministrativo(
          CrearPerfilConexionFormulario(edtNomBD.Text)), ACredencial);
      Result := PermisosIntegridadQueFaltan(oConexion);
      oConexion.RemoveFromPool;
    except
      on E: Exception do
        RegistroLog.RegistrarAviso(
          'No se han podido mirar los permisos de la cuenta: ' + E.Message);
    end;
  finally
    oConexion.Free;
  end;
end;

// Conecta al servidor sin abrir ninguna base: la de destino puede no
// existir todavía, porque la recuperación la crea.
function TfrmLogon.ErrorConexionServidor(const ACredencial: string): string;
var
  oConexion: TUniConnection;
begin
  Result := '';
  oConexion := FFabricaConexiones.CrearConexion(nil);
  try
    try
      FFabricaConexiones.ConectarTemporal(oConexion,
        FFabricaConexiones.CrearPerfilAdministrativo(
          CrearPerfilConexionFormulario('')), ACredencial);
      oConexion.RemoveFromPool;
    except
      on E: Exception do
      begin
        RegistroLog.RegistrarError(E.Message);
        FConexionSinCredencial := ACredencial = '';
        Result := MensajeErrorConexionServidor(E);
      end;
    end;
  finally
    oConexion.Free;
  end;
end;

procedure TfrmLogon.PrepararWorkerRestauracion(
  AWorker: TThread);
begin
  FCancelaOperacionSolicitada := False;
  FWorkerOperacion := AWorker;
  // FZ-ISSUE-2570: abandonarla deja la base incompleta; un script, no.
  FRestaurandoCopia := not FEjecutandoScript;
end;

procedure TfrmLogon.ConfigurarDialogoCopiaProtegida(
  const ACarpeta: string);
var
  oTipoFichero: TFileTypeItem;
begin
  saveDialog.Title := STituloGuardarCopiaSeguridad;
  if DirectoryExists(ACarpeta) then
    saveDialog.DefaultFolder := ExpandFileName(ACarpeta)
  else
    saveDialog.DefaultFolder := GetCurrentDir;
  saveDialog.DefaultExtension := 'crypt';
  saveDialog.Options := saveDialog.Options +
    [fdoStrictFileTypes];
  saveDialog.FileTypes.Clear;
  oTipoFichero := saveDialog.FileTypes.Add;
  oTipoFichero.DisplayName := SCaptionFiltroCopiasCifradas;
  oTipoFichero.FileMask := '*.crypt';
  saveDialog.FileTypeIndex := 1;
  saveDialog.FileName := NombreCopiaSeguridad(
    'copiaseguridad', FConexionLogon.Database, Now);
end;

procedure TfrmLogon.btnCopiaSeguridadClick(Sender: TObject);
var
  iButtonSel: Integer;
  oWorker: TThread;
begin
  ConectarPerfilFormulario(
    edtNomBD.Text,
    True);
  iButtonSel := 0;
  ConfigurarDialogoCopiaProtegida;
  if saveDialog.Execute then
  begin
    saveDialog.FileName := QuitarClaveDeRutaCopia(
      ChangeFileExt(saveDialog.FileName, '.crypt'));
    if FileExists(savedialog.FileName) then
    begin
      iButtonSel := MessageDlg_fza(SPreguntaReemplazarFichero,
                               mtCustom, [mbYes, mbNo], 0);
    end;
    if ((iButtonSel = mrYes) or
        (not FileExists(saveDialog.FileName))) then
    begin
      ConfirmarConfiguracionConexionVerificada;
      oWorker := nil;
      try
        MostrarBarraProgreso(SCaptionPreparandoCopiaSeguridad);
        oWorker := CrearWorkerCopiaProtegidaConexion(
          FConexionLogon,
          saveDialog.FileName,
          FConexionLogon.Password,
          WorkerProgreso,
          BackupFinalizar);
        FCancelaOperacionSolicitada := False;
        FWorkerOperacion := oWorker;
        oWorker.Start;
      except
        FWorkerOperacion := nil;
        FCancelaOperacionSolicitada := False;
        FreeAndNil(oWorker);
        if FEnOperacionLarga then
          OcultarBarraProgreso;
        DescartarConfiguracionConexionPendiente;
        raise;
      end;
    end
    else if FileExists(saveDialog.FileName) then
      DescartarConfiguracionConexionPendiente;
  end
  else
  begin
    DescartarConfiguracionConexionPendiente;
    RegistroLog.RegistrarError('La copia se canceló');
    ShowMessage_fza(SCopiaSeguridadCancelada);
  end;
end;

procedure TfrmLogon.btnRecoverClick(Sender: TObject);
begin
  try
    TCoordinadorLogonRestauracionVcl.Ejecutar(
      CrearContextoLogonRestauracionVcl(Self));
  except
    FWorkerOperacion := nil;
    FCancelaOperacionSolicitada := False;
    if FEnOperacionLarga then
      OcultarBarraProgreso;
    raise;
  end;
end;

procedure TfrmLogon.btnTestClick(Sender: TObject);
begin
  try
    ConectarPerfilFormulario(edtNomBD.Text, True);
  except
    on E: Exception do
    begin
      DescartarConfiguracionConexionPendiente;
      RegistroLog.RegistrarError(E.Message);
      ShowMessage_fza(MensajeErrorConexionServidor(E));
      if FConexionSinCredencial then
        EnfocarContrasenaBBDD;
      Abort;
    end;
  end;
  ConfirmarConfiguracionConexionVerificada;
  RegistroLog.RegistrarInformacion(SconnSuccBBDD);
  ShowMessage_fza(SConnSuccBBDD);
end;

procedure TfrmLogon.btnSalirClick(Sender: TObject);
begin
  if FEnOperacionLarga then
  begin
    SolicitarCancelarOperacionEnCurso;
  end
  // FZ-ISSUE-1024: tras 'Cambiar de usuario', Salir (o Esc) cierra ViraCash;
  // se confirma antes para no salir por un Esc involuntario.
  else if (not FindCmdLineSwitch('relogin', True)) or
    (MessageDlg_fza(SPreguntaSalirAplicacion, mtConfirmation,
      [mbYes, mbNo], 0) = mrYes) then
  begin
    ModalResult := mrCancel;
    Close;
  end;
end;

procedure TfrmLogon.btnAceptarClick(Sender: TObject);
var
  Resultado: TResultadoAutenticacionLogon;
begin
  InvalidarResultadoInicioSesion;
  if Trim(edtUser.Text) = '' then
  begin
    ModalResult := mrNone;
    if Assigned(Sender) then
    begin
      ShowMessage_fza(SIndicarUsuarioLogon);
      if edtUser.CanFocus then
        edtUser.SetFocus;
    end;
  end
  else if chkAuto.Checked and
     not (chkRememberUser.Checked and chkRememberPassword.Checked) then
  begin
    ShowMessage_fza(SAvisoOpcionesArranqueAutomatico);
    ModalResult := mrNone;
  end
  else if not LicenciaAplicacionPreparada then
  begin
    if FCerrarAplicacion then
    begin
      ModalResult := mrCancel;
      Close;
    end
    else
      ModalResult := mrNone;
  end
  else
  begin
    Resultado := FAplicacionLogon.Autenticar(
      edtUser.Text,
      edtPass.Text);
    case Resultado.Estado of
      ealAutenticado:
      begin
        RegistroLog.RegistrarInformacion('Login correcto');
        if FRutaRestauracionAdministrativa <> '' then
        begin
          if EsAdministradorAutenticado(Resultado) then
          begin
            RegistroLog.RegistrarInformacion(
              'Administrador revalidado para restaurar una copia.');
            if ConfirmarRestauracion(
                 Self,
                 edtNomBD.Text,
                 edtHostName.Text,
                 FRutaRestauracionAdministrativa) then
            begin
              IniciarRestauracionAdministrativa;
            end
            else
            begin
              // FZ-ISSUE-2582: se cancele donde se cancele, se dice.
              ShowMessage_fza(TextoRestauracionCancelada(
                FRutaRestauracionAdministrativa));
              FRutaRestauracionAdministrativa := '';
            end;
          end
          else
          begin
            RegistroLog.RegistrarAviso(
              SErrorRestauracionRequiereAdministrador);
            ShowMessage_fza(SErrorRestauracionRequiereAdministrador);
          end;
          ModalResult := mrNone;
        end
        else
        begin
          ProcesarLicenciaAplicacion(Resultado.Empresa);
          try
            if not FPerfilSoloLectura then
            begin
              SetIniValues(True);
              if FExigirClave then
                ExigirClaveAlEntrar(FRutaIni, False);
            end;
          except
            on E: Exception do
            begin
              RegistroLog.RegistrarError(
                'Login correcto, pero falló el guardado de preferencias: ' +
                E.ClassName + ': ' + E.Message);
              ShowMessage_fza(Format(
                SErrorGuardarPreferenciasInicioSesion,
                [E.Message]));
            end;
          end;
          FResultadoInicioSesion :=
            TResultadoInicioSesion.CrearAutenticado(
              TIdentidadSesion.Crear(
                Resultado.Usuario,
                Resultado.Grupo,
                Resultado.EsGrupoAdministrador),
              TUbicacionSesion.Crear(
                Resultado.Empresa,
                Resultado.Almacen,
                Resultado.Caja));
          PostMessage(Handle, WM_CLOSE, 0, 0);
          ModalResult := mrOK;
        end;
      end;
      ealCredencialesInvalidas:
      begin
        RegistroLog.RegistrarAviso(SErrorAuthPass);
        if Sender <> nil then
          ShowMessage_fza(SErrorAuthPass);
        ModalResult := mrNone;
      end;
      ealNoDisponible:
      begin
        RegistroLog.RegistrarError(
          'Autenticación no disponible: ' + Resultado.Mensaje);
        if Sender <> nil then
          ShowMessage_fza(Resultado.Mensaje);
        ModalResult := mrNone;
      end;
      ealError:
      begin
        RegistroLog.RegistrarError(
          'Error de autenticación: ' + Resultado.Mensaje);
        if Sender <> nil then
          ShowMessage_fza(Resultado.Mensaje);
        ModalResult := mrNone;
      end;
    end;
  end;
end;

function TfrmLogon.EjecutarAutenticacionAutomatica: Boolean;
begin
  Result := False;
  try
    btnAceptarClick(nil);
    Result := FResultadoInicioSesion.Autenticado;
  except
    on E: Exception do
    begin
      RegistroLog.RegistrarError(
        'Fallo en auto-login: ' + E.ClassName + ': ' + E.Message);
      ShowMessage_fza(Format(SErrorInicioAutomatico, [E.Message]));
      InvalidarResultadoInicioSesion;
      ModalResult := mrNone;
    end;
  end;
end;

procedure TfrmLogon.InvalidarResultadoInicioSesion;
begin
  FResultadoInicioSesion :=
    TResultadoInicioSesion.CrearNoAutenticado;
end;

// FZ-ISSUE-1024: TfrmBase.KeyDown cierra los modales con Esc (mrCancel)
// antes de llegar a OnKeyDown, así que la tecla Esc cerraba ViraCash tras
// 'Cambiar de usuario' sin la confirmación de Salir. Aquí Esc va a FormKeyDown:
// confirma la salida o cancela la operación larga en curso.
procedure TfrmLogon.KeyDown(var Key: Word; Shift: TShiftState);
begin
  if Key in [VK_ESCAPE, VK_F12] then
    FormKeyDown(Self, Key, Shift)
  else
    inherited KeyDown(Key, Shift);
end;

procedure TfrmLogon.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if FEnOperacionLarga then
  begin
    if Key = VK_ESCAPE then
      SolicitarCancelarOperacionEnCurso;
    Key := 0;
  end
  else if Key = VK_F12 then
  begin
    Key := 0;
    if btnAceptar.Enabled then
      btnAceptar.Click;
  end
  else if Key = VK_ESCAPE then
  begin
    btnSalirClick(nil);
    Key := 0;
  end;
end;

procedure TfrmLogon.SetIniValues(AAccesoValidado: Boolean);
var
  bConfirmarArranque: Boolean;
  bCredencialEliminada: Boolean;
  sErrorEliminarCredencial: string;
  sRutaIni: string;
begin
  sRutaIni := FRutaIni;
  if chkRememberPassword.Checked then
  begin
    try
      GuardarContrasenaUsuarioRecordada(
        sRutaIni,
        edtPass.Text);
      EscribirCadenaEnIni(
        FRutaIni, 'UserInfo', 'RememberPassword', 'Yes');
    except
      on E: Exception do
      begin
        RegistroLog.RegistrarError(
          'No se pudo proteger la contraseña recordada: ' +
          E.ClassName + ': ' + E.Message);
        bCredencialEliminada := True;
        sErrorEliminarCredencial := '';
        try
          EliminarContrasenaUsuarioRecordada(sRutaIni);
        except
          on EEliminar: Exception do
          begin
            bCredencialEliminada := False;
            sErrorEliminarCredencial := EEliminar.Message;
            RegistroLog.RegistrarError(
              'Tampoco se pudo retirar la contraseña recordada: ' +
              EEliminar.ClassName + ': ' + EEliminar.Message);
          end;
        end;
        chkAuto.Checked := False;
        if bCredencialEliminada then
        begin
          chkRememberPassword.Checked := False;
          EscribirCadenaEnIni(
            FRutaIni, 'UserInfo', 'RememberPassword', 'No');
          ShowMessage_fza(Format(
            SErrorGuardarContrasenaUsuario,
            [E.Message]));
        end
        else
        begin
          { No se oculta una credencial que quizá siga en el fichero. }
          chkRememberPassword.Checked := True;
          EscribirCadenaEnIni(
            FRutaIni, 'UserInfo', 'RememberPassword', 'Yes');
          ShowMessage_fza(Format(
            SErrorGuardarContrasenaUsuarioNoRetirada,
            [E.Message, sErrorEliminarCredencial]));
        end;
      end;
    end;
  end
  else
  begin
    bCredencialEliminada := True;
    try
      EliminarContrasenaUsuarioRecordada(sRutaIni);
    except
      on E: Exception do
      begin
        bCredencialEliminada := False;
        RegistroLog.RegistrarError(
          'No se pudo retirar la contraseña recordada: ' +
          E.ClassName + ': ' + E.Message);
        chkRememberPassword.Checked := True;
        chkAuto.Checked := False;
        EscribirCadenaEnIni(
          FRutaIni, 'UserInfo', 'RememberPassword', 'Yes');
        ShowMessage_fza(Format(
          SErrorEliminarContrasenaUsuario,
          [E.Message]));
      end;
    end;
    if bCredencialEliminada then
    begin
      EscribirCadenaEnIni(
        FRutaIni, 'UserInfo', 'RememberPassword', 'No');
    end;
  end;

  // Al aceptar cuenta el valor final, también si el editor no emitió OnChange.
  bConfirmarArranque := AAccesoValidado and chkAuto.Checked and
    (not FArranqueAutomaticoInicial or FCambioArranqueAutomatico);
  GuardarOpcionesEntrada(sRutaIni, edtUser.Text, chkRememberUser.Checked,
    chkAuto.Checked, FCambioRecordarUsuario, bConfirmarArranque);
  if bConfirmarArranque and not LeerOpcionesEntrada(sRutaIni).ArranqueAutomatico then
    raise EInOutError.Create(SErrorConfirmarArranqueAutomatico);
  FCambioRecordarUsuario := False;
  FCambioArranqueAutomatico := False;
end;

procedure TfrmLogon.OpcionEntradaCambiada(Sender: TObject);
begin
  if Sender = chkRememberUser then
    FCambioRecordarUsuario := True;
  if Sender = chkAuto then
    FCambioArranqueAutomatico := True;
end;

procedure TfrmLogon.EditarContrasenaRecordada(Sender: TObject;
  var APermitir: Boolean);
begin
  if APermitir then
  begin
    // La primera edición sustituye la clave guardada antes de ofrecer el ojo.
    edtPass.OnEditing := nil;
    edtPass.Clear;
    edtPass.Properties.ShowPasswordRevealButton := True;
  end;
end;

procedure TfrmLogon.UsuarioCambiado(Sender: TObject);
begin
  edtPass.Text := '';
end;

procedure TfrmLogon.GetIniValues;
var
  oOpciones: TOpcionesEntrada;
  sRutaIni: string;
begin
  sRutaIni := FRutaIni;
  oOpciones := LeerOpcionesEntrada(sRutaIni);
  FExigirClave := oOpciones.ExigirClave;
  FArranqueAutomaticoInicial := oOpciones.ArranqueAutomatico;
  chkAuto.Checked := FArranqueAutomaticoInicial;
  chkRememberUser.Checked := oOpciones.RecordarUsuario;
  chkRememberPassword.Checked := oOpciones.RecordarContrasena;
  edtUser.Text := oOpciones.Usuario;
  edtPass.Text := '';
  // Durante la reautenticación se suspenden estas preferencias de acceso.
  chkAuto.Visible := not FExigirClave;
  chkRememberPassword.Visible := not FExigirClave;
  lblReautenticacion.Caption := SAvisoReautenticacion;
  lblReautenticacion.Visible := FExigirClave;
  if FExigirClave and (Trim(edtUser.Text) <> '') then
    ActiveControl := edtPass;
  if chkRememberPassword.Checked and not FExigirClave and
    not FindCmdLineSwitch('relogin', True) and (Trim(edtUser.Text) <> '') then
  begin
    try
      edtPass.Text := CargarContrasenaUsuarioRecordada(sRutaIni);
      if edtPass.Text = '' then
      begin
        RegistroLog.RegistrarAviso(
          'No hay una contraseña de usuario recordada utilizable.');
      end;
    except
      on E: Exception do
      begin
        edtPass.Text := '';
        RegistroLog.RegistrarAviso(
          'No se pudo recuperar la contraseña recordada: ' +
          E.ClassName + ': ' + E.Message);
      end;
    end;
  end;
  edtPass.Properties.ShowPasswordRevealButton := edtPass.Text = '';
  if not edtPass.Properties.ShowPasswordRevealButton then
    edtPass.OnEditing := EditarContrasenaRecordada;
  chkAuto.Properties.OnChange := OpcionEntradaCambiada;
  FCambioRecordarUsuario := False;
  FCambioArranqueAutomatico := False;
  RegistroLog.RegistrarInformacion('Leyendo archivo ini de usuario');
end;

function TfrmLogon.IsInitializeAuto: Boolean;
begin
  // El conmutador /relogin (reinicio desde 'Cambiar de usuario' del menu
  // principal) ignora el auto-login para forzar la reidentificacion
  // manual, sin alterar la configuracion guardada del auto-login.
  if FExigirClave or FindCmdLineSwitch('relogin', True) then
    Result := False
  else
    Result := chkAuto.Checked and
      (Trim(edtUser.Text) <> '') and
      (edtPass.Text <> '');
  {$IFDEF DEBUG}
    //Result := False;
  {$ENDIF }
end;

procedure TfrmLogon.PrepararRestauracionAdministrativa(
  const ARutaFichero: string);
begin
  FRutaRestauracionAdministrativa := ExpandFileName(ARutaFichero);
  edtPass.Text := '';
  RegistroLog.RegistrarInformacion(
    'Restauración administrativa pendiente de revalidación: ' +
    FRutaRestauracionAdministrativa);
end;

function TfrmLogon.DebeCerrarAplicacion: Boolean;
begin
  Result := FCerrarAplicacion;
end;

function TfrmLogon.CrearCopiaPreviaAlArrancar(
  out ARutaCopia: string): Boolean;
var
  oRepositorio: IRepositorioCopiasSeguridad;
  oTarea: ITask;
  oEspera: IVentanaEspera;
  eResultado: TResultadoCopiaSeguridad;
  sError: string;
  sRuta: string;
begin
  Result := False;
  ARutaCopia := '';
  oRepositorio := TRepositorioCopiasSeguridadUniDAC.Create(
    ContextoSesion, ConexionPrincipal);
  ConfigurarDialogoCopiaProtegida(
    Trim(ParametrosApp.GetPath('appDirCopiasSeguridad')));
  saveDialog.Options := saveDialog.Options + [fdoOverwritePrompt];
  saveDialog.FileName := NombreCopiaSeguridad(
    'viracash_antes_actualizacion', ConexionPrincipal.Database, Now);
  // La copia se solicita desde el modal de actualizacion: el login esta
  // deshabilitado mientras ese modal sigue abierto.
  if saveDialog.Execute(GetActiveWindow) then
  begin
    sRuta := QuitarClaveDeRutaCopia(
      ChangeFileExt(saveDialog.FileName, '.crypt'));
    if not SameText(sRuta, saveDialog.FileName) and FileExists(sRuta) then
    begin
      if MessageDlg_fza(SPreguntaReemplazarFichero,
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
        sRuta := '';
    end;
    if sRuta <> '' then
    begin
      eResultado := rcsFallida;
      oEspera := CrearVentanaEspera(BoundsRect, CurrentPPI, Handle);
      oEspera.Mostrar(SCaptionPreparandoCopiaSeguridad);
      try
        oTarea := TTask.Run(
          procedure
          begin
            try
              eResultado := oRepositorio.CrearCopia(sRuta, '', nil, sError);
            except
              on E: Exception do
                sError := E.ClassName + ': ' + E.Message;
            end;
          end);
        EsperarTareaAtendiendoMensajes(oTarea);
      finally
        oEspera.Ocultar;
      end;
      Result := eResultado = rcsCompletada;
      if Result then
        ARutaCopia := sRuta
      else
      begin
        RegistroLog.RegistrarError(sError);
        MessageDlg_fza(Format(SErrorCrearCopiaSeguridad, [sError]),
          mtError, [mbOk], 0);
      end;
    end;
  end;
end;

function TfrmLogon.ActualizarBaseAlArrancar(
  APorComparacion, AModeloLocal: Boolean): Boolean;
var
  oConexion: TUniConnection;
  oPerfiles: TdmPerfiles;
  oParametros: TServiciosParametrosAplicacion;
  oResultado: TResultadoActualizacion;
  eModo: TModoPantallaActualizacion;
begin
  Result := False;
  if FResultadoInicioSesion.Autenticado and
     FResultadoInicioSesion.Identidad.EsAdministrador then
  begin
    oConexion := FFabricaConexiones.CrearConexion(nil);
    try
      FFabricaConexiones.Conectar(oConexion);
      AsignarConexiones(TServicioConexionesUniDAC.Create(
        oConexion, FFabricaConexiones));
      AsignarContextoSesion(TContextoSesionAplicacion.Create(
        FResultadoInicioSesion.Identidad,
        FResultadoInicioSesion.Ubicacion));
      try
        oPerfiles := TdmPerfiles.Create(Self);
        try
          oParametros := CrearParametrosAplicacion(oPerfiles, oPerfiles,
            RegistroLog, IdentidadSesion.Usuario, IdentidadSesion.Grupo);
          try
            AsignarParametros(oParametros.Lectura, nil);
            eModo := mpaComprobar;
            if AModeloLocal then
              eModo := mpaCompararModeloLocal
            else if APorComparacion then
              eModo := mpaCompararModelo;
            TfrmModalActualizacion.Ejecutar(Self, nil,
              oParametros.Lectura, oParametros.Edicion, oConexion,
              oVersion, eModo, oResultado,
              function(out ARutaCopia: string): Boolean
              begin
                Result := CrearCopiaPreviaAlArrancar(ARutaCopia);
              end, True);
            if Trim(oResultado.Mensaje) <> '' then
              ShowMessage_fza(oResultado.Mensaje);
            FCerrarAplicacion := oResultado.RequiereSalir;
            if FCerrarAplicacion then
            begin
              RegistroLog.RegistrarInformacion(
                'Actualización desde el login: cierre para reiniciar.');
              ShowMessage_fza(SAvisoSalirTrasActualizacion);
              Application.Terminate;
            end;
            Result := oResultado.Ok and not oResultado.Cancelado and
              not FCerrarAplicacion;
          finally
            AsignarParametros(nil, nil);
            oParametros := Default(TServiciosParametrosAplicacion);
          end;
        finally
          oPerfiles.Free;
        end;
      finally
        AsignarContextoSesion(nil);
        AsignarConexiones(nil);
      end;
    finally
      oConexion.Free;
    end;
  end;
end;

function TfrmLogon.ValidarIntegridadArranque: Boolean;
const
  // Desarrollo: False omite la validación; True la activa.
  // Restablecer a True antes de distribuir el ejecutable.
  ValidarIntegridad = True;
begin
  if ValidarIntegridad then
  begin
    try
      if not EsPuestoIA and FResultadoInicioSesion.Autenticado and
         FResultadoInicioSesion.Identidad.EsAdministrador then
        Result := ValidarIntegridadEsquemaAlArrancar(
          Self, FFabricaConexiones, RegistroLog,
          function: Boolean
          begin
            Result := ActualizarBaseAlArrancar;
          end,
          function: Boolean
          begin
            Result := ActualizarBaseAlArrancar(True);
          end,
          function: Boolean
          begin
            Result := ActualizarBaseAlArrancar(True, True);
          end)
      else
        Result := ValidarIntegridadEsquemaAlArrancar(
          Self, FFabricaConexiones, RegistroLog);
    except
      on E: Exception do
      begin
        Result := False;
        RegistroLog.RegistrarError(E.ClassName + ': ' + E.Message);
        MessageDlg_fza(Format(SErrorActualizarIntegridadArranque,
          [E.Message]), mtError, [mbOk], 0);
      end;
    end;
  end
  else
  begin
    RegistroLog.RegistrarInformacion(
      'Validación de integridad al arrancar omitida en desarrollo.');
    Result := True;
  end;
end;

destructor TfrmLogon.Destroy;
begin
  FAplicacionLogon := nil;
  FRepositorioLogon := nil;
  FConexionLogon := nil;
  FFabricaConexiones := nil;
  inherited;
end;

procedure TfrmLogon.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  DescartarConfiguracionConexionPendiente;
  AsignarTraducciones(nil);
  if Assigned(FConexionLogon) and FConexionLogon.Connected then
    FConexionLogon.Disconnect;
  if Assigned(FConexionLogon) then
    FConexionLogon.Pooling := false;
end;

procedure TfrmLogon.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if FEnOperacionLarga then
  begin
    CanClose := False;
    SolicitarCancelarOperacionEnCurso;
  end
  else
    CanClose := True;
end;

end.

