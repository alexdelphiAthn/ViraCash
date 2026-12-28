{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoCajaMenu                                                 }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Menu principal del modulo de caja (TPV).                                  }
{    Acceso a ventas, arqueo, gastos, entrada de cambio y calendario.          }
{******************************************************************************}
unit inMtoCajaMenu;

interface
uses
  inLibRegistroPantallas,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  inMtoFrmBase,
  System.Classes, Vcl.Graphics, Generics.Collections,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, cxGraphics, cxControls, cxLookAndFeels,
  cxLookAndFeelPainters, cxContainer, cxEdit, JvExControls, JvAnimatedImage,
  JvGIFCtrl, cxLabel, Vcl.ExtCtrls, math, cxStyles,
  Data.DB, DBAccess, Uni, Vcl.Menus,
  Vcl.StdCtrls, cxButtons, inLibCajaVentanasIntf, inMtoTraspasoOpe,
  UniDataTraspaso,
  system.IOUtils, system.IniFiles,
  inMtoModalCajDef, JvTFManager, JvTFGlance, JvTFMonths, Vcl.ComCtrls,
  JvExComCtrls, JvMonthCalendar, cxCalendar, CommCtrl,
  inLibVentasCalendario, System.Actions, Vcl.ActnList, dxGDIPlusClasses,
  cxImage, inLibPermisosIntf, inLibCajaPantallaInyeccion,
  inLibCajaMenuTarjetaVcl, inLibCajaMenuMaquetaVcl,
  inLibIndicadoresColasVcl, inLibContextoSesionIntf,
  inLibMeteorologiaCajaVcl;

const
  WM_REACTIVAR_OPERACION_CAJA = WM_APP + 107;

type
  TfrmMtoMenuCaja = class(TfrmBase, IReceptorFechaCaja)
    lblF5: TcxLabel;
    lblF10: TcxLabel;
    lblBuscarModificar: TcxLabel;
    lblVentas: TcxLabel;
    clkHora: TcxClock;
    tmrReloj: TTimer;
    lblF6: TcxLabel;
    lblEntradaCambio: TcxLabel;
    lblF7: TcxLabel;
    lblGastosCaja: TcxLabel;
    lblArqueo: TcxLabel;
    lblF11: TcxLabel;
    lblSalir: TcxLabel;
    lblESC: TcxLabel;
    lblFecha: TcxLabel;
    lblF3: TcxLabel;
    lblTraspasos: TcxLabel;
    lblEmpresa: TcxLabel;
    calMes: TCalendarioMenuCaja;
    alCajaMenu: TActionList;
    actSalirMenu: TAction;
    cxImage1: TcxImage;
    procedure Timer1Timer(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure lblEntradaCambioClick(Sender: TObject);
    procedure lblGastosCajaClick(Sender: TObject);
    procedure lblArqueoClick(Sender: TObject);
    procedure lblTraspasosClick(Sender: TObject);
    procedure CerrarTraspaso(Sender: TObject; var Action: TCloseAction);
    procedure JvMonthCalendar1GetMonthBoldInfo(Sender: TObject;
      Month, Year: Cardinal; var MonthBoldInfo: Cardinal);
    procedure JvMonthCalendar1DblClick(Sender: TObject);
    procedure JvMonthCalendar1KeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure FormDestroy(Sender: TObject);
    procedure lblESCClick(Sender: TObject);
    procedure cxButton1Click(Sender: TObject);
    procedure lblVentasClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure lblEmpresaDblClick(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormShortCut(var Msg: TWMKey; var Handled: Boolean);
    procedure JvMonthCalendar1Click(Sender: TObject);
    procedure lblBuscarModificarClick(Sender: TObject);
    procedure lblF10Click(Sender: TObject);
    procedure Action1Execute(Sender: TObject);
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
    procedure WMActivate(var Mensaje: TWMActivate); message WM_ACTIVATE;
    procedure WMReactivarOperacionCaja(var Mensaje: TMessage);
      message WM_REACTIVAR_OPERACION_CAJA;
    procedure WMRestaurarMenuCaja(var Mensaje: TMessage);
      message WM_RESTAURAR_MENU_CAJA;
    procedure WMSize(var Mensaje: TWMSize); message WM_SIZE;
    procedure WMSysCommand(var Mensaje: TWMSysCommand);
      message WM_SYSCOMMAND;
  private
    FCerrando: Boolean;
    FIndicadoresColas: TIndicadoresColasVcl;
    FMeteorologia: TIndicadorMeteorologiaCaja;
    FVentasCal: TVentasCalendarioCache;
    FDependenciasInyeccion: TDependenciasMenuCaja;
    function ReactivarTraspaso: Boolean;
    procedure AbrirBuscarModificar;
  private
    FUltimoTickReloj: TDateTime;
    FColorFecha: TColor;
    // Tarjetas del menú (se crean en ejecución; los textos salen de las
    // etiquetas ocultas del DFM para conservar su traducción) y navegación
    // por teclado.
    FTarjetas: TArray<TTarjetaMenuCaja>;
    FSelectedIndex: Integer;
    FTituloVentas: string;
    // Caja y cierre del último aviso de venta tras el arqueo.
    FUltimoCierreAvisado: string;
    procedure ActualizarAvisoVentas;
    procedure AvisarVentaTrasArqueo;
    procedure MostrarFechaCaja;
    function ConfirmarFechaVenta: Boolean;
    function RotuloAlmacen: string;
    procedure MostrarUbicacionCaja;
    procedure CrearTarjetas;
    procedure MaquetarPantalla;
    procedure AjustarAltoColas;
    procedure UbicarMeteorologia;
    procedure AbrirHistoricoMeteorologia(Sender: TObject);
    procedure AbrirObservacionesDia(Sender: TObject);
    procedure TarjetaSeleccionar(Sender: TObject);
    procedure SetSelectedIndex(NewIndex: Integer);
    procedure ExecuteSelectedItem;
    procedure AbrirSelectorCaja;
    procedure AplicarUbicacionCaja(const AUbicacion: TUbicacionSesion);
    procedure RecargarCalendario;
    procedure clkHoraDblClick(Sender: TObject);
  public
    FFechaCaja: TDateTime;
    FEmpresa, FAlmacen, FCaja: string;
    constructor Create(
      AOwner: TComponent;
      const APermisos: IPermisosAplicacion;
      const ADependencias: TDependenciasMenuCaja); reintroduce; overload;
    // Cambiar el idioma con la ventana abierta dejaba las tarjetas en el
    // anterior y el pie sin empresa ni caja (FZ-ISSUE-2546).
    procedure AplicarTraduccionActual; override;
    procedure ActualizarFechaCaja(AFechaCaja: TDateTime);
    function FechaOperacionCaja(const AEmpresa, AAlmacen,
      ACaja: string): TDateTime;
    property FechaCaja: TDateTime read FFechaCaja;
  end;

function BuscarMenuCaja: TfrmMtoMenuCaja;
function MenuCajaAbierto: Boolean;
procedure MostrarMenuCaja(
  const APermisos: IPermisosAplicacion); overload;
procedure MostrarMenuCaja(
  const APermisos: IPermisosAplicacion;
  const ADependencias: TDependenciasMenuCaja); overload;

implementation

uses
  inLibMensajesVcl, inLibCajaEstiloVcl,
  DateUtils,
  inMtoModalArqueo, inMtoModalEntradaCambio, inMtoModalGastoCaja,
  inLibMsgCaja, inLibTraducciones, inLibVentanaBarraTareas,
  inMtoModalMeteorologiaCaja, inMtoModalObservacionesCaja,
  inLibMeteorologiaCajaIntf, inLibMsgConfiguracion,
  inLibCajasDefectoPersistenciaIntf, inLibModalArqueoPersistenciaIntf;

const
  // Identificador de aplicación propio: botón separado en la barra de
  // tareas, con el icono del menú de caja, aunque la barra combine botones.
  GRUPO_BARRA_TAREAS_CAJA = 'ViraCash.Caja';
  ICONO_MENU_CAJA = 'MNUMENUCAJA';

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

function BuscarMenuCaja: TfrmMtoMenuCaja;
var
  Componente: TComponent;
begin
  Componente := Application.FindComponent('frmMtoMenuCaja');
  if (Componente is TfrmMtoMenuCaja) and
     not (csDestroying in Componente.ComponentState) then
    Result := TfrmMtoMenuCaja(Componente)
  else
    Result := nil;
end;

function MenuCajaAbierto: Boolean;
begin
  Result := BuscarMenuCaja <> nil;
end;

procedure MostrarMenuCaja(
  const APermisos: IPermisosAplicacion);
begin
  ValidarDependenciaCaja(nil, 'contexto del menú de Caja');
end;

procedure MostrarMenuCaja(
  const APermisos: IPermisosAplicacion;
  const ADependencias: TDependenciasMenuCaja);
var
  bMostrada: Boolean;
  Formulario: TfrmMtoMenuCaja;
  Visible: IOperacionCaja;
begin
  Formulario := BuscarMenuCaja;
  Visible := BuscarOperacionCajaVisible;
  if Assigned(Visible) then
  begin
    // Con la visible vacía se vuelve a la venta que quedó pendiente.
    bMostrada := Assigned(Formulario) and
      not Visible.TieneTrabajoPendiente and
      MostrarOperacionCajaPendiente(Formulario, Formulario.FEmpresa,
        Formulario.FAlmacen, Formulario.FCaja);
    if not bMostrada then
      ReactivarOperacionCajaVisible;
  end
  else
  begin
    if Formulario = nil then
    begin
      Formulario := TfrmMtoMenuCaja.Create(
        Application,
        APermisos,
        ADependencias);
      Formulario.Show;
    end
    else
    begin
      if Formulario.WindowState = wsMinimized then
        Formulario.WindowState := wsNormal;
      Formulario.BringToFront;
    end;
  end;
end;

constructor TfrmMtoMenuCaja.Create(
  AOwner: TComponent;
  const APermisos: IPermisosAplicacion;
  const ADependencias: TDependenciasMenuCaja);
begin
  ADependencias.Validar;
  FDependenciasInyeccion := ADependencias;
  inherited Create(AOwner, APermisos);
  if Assigned(FDependenciasInyeccion.ConsultarEstadosColas) then
    FIndicadoresColas := TIndicadoresColasVcl.CrearBarra(
      Self, FDependenciasInyeccion.ConsultarEstadosColas,
      AjustarAltoColas);
  if Assigned(FDependenciasInyeccion.PartesMeteorologia) and
     Assigned(FDependenciasInyeccion.Meteorologia) then
  begin
    FMeteorologia := TIndicadorMeteorologiaCaja.Create(Self,
      FDependenciasInyeccion.PartesMeteorologia,
      FDependenciasInyeccion.Meteorologia, RegistroLog);
    FMeteorologia.EstablecerAlmacen(FEmpresa, FAlmacen);
    FMeteorologia.AlAbrirHistorico := AbrirHistoricoMeteorologia;
    FMeteorologia.AlEditarObservaciones := AbrirObservacionesDia;
  end;
end;

procedure TfrmMtoMenuCaja.CreateParams(var Params: TCreateParams);
begin
  inherited;
  Params.ExStyle   := Params.ExStyle or WS_EX_APPWINDOW;
  Params.WndParent := 0;
end;

procedure TfrmMtoMenuCaja.CreateWnd;
begin
  inherited;
  AsignarGrupoBarraTareas(Handle, GRUPO_BARRA_TAREAS_CAJA);
  AsignarIconoVentanaDesdePng(Handle, ICONO_MENU_CAJA);
end;

procedure TfrmMtoMenuCaja.DestroyWnd;
begin
  // La propiedad debe quitarse antes de destruir la ventana.
  QuitarGrupoBarraTareas(Handle);
  LiberarIconoVentana(Handle);
  inherited;
end;

procedure TfrmMtoMenuCaja.WMActivate(var Mensaje: TWMActivate);
begin
  inherited;
  // La restauracion de Windows termina despues de WM_ACTIVATE. Se difiere
  // la reposicion para que el menu no tape la operacion de caja visible.
  if Mensaje.Active <> WA_INACTIVE then
    PostMessage(Handle, WM_REACTIVAR_OPERACION_CAJA, 0, 0);
end;

function TfrmMtoMenuCaja.ReactivarTraspaso: Boolean;
var
  i: Integer;
  Ventana: TForm;
begin
  Result := False;
  for i := 0 to Screen.FormCount - 1 do
  begin
    Ventana := Screen.Forms[i];
    if (Ventana is TfrmMtoOpeTraspaso) and
       (Ventana.PopupParent = Self) and Ventana.Visible and
       not (csDestroying in Ventana.ComponentState) then
    begin
      Result := True;
      if Ventana.Enabled and IsWindowEnabled(Ventana.Handle) then
      begin
        if Ventana.WindowState = wsMinimized then
          Ventana.WindowState := wsNormal;
        Ventana.BringToFront;
        SetForegroundWindow(Ventana.Handle);
        Winapi.Windows.SetActiveWindow(Ventana.Handle);
        if Ventana.CanFocus then
          Ventana.SetFocus;
      end;
      Break;
    end;
  end;
end;

procedure TfrmMtoMenuCaja.WMReactivarOperacionCaja(var Mensaje: TMessage);
begin
  // Al minimizar la ventana principal, TApplication.Minimize oculta las
  // ventanas que dependen del menú (ventas, traspasos, arqueo...) y sólo las
  // devuelve al restaurar la principal. El menú tiene botón propio en la
  // barra de tareas: al traerlo desde ahí se vuelven a mostrar.
  if not FCerrando then
  begin
    if not IsIconic(Handle) then
      ShowOwnedPopups(Handle, True);
    ActualizarAvisoVentas;
    if not ReactivarTraspaso then
      ReactivarOperacionCajaVisible;
  end;
  Mensaje.Result := 0;
end;

procedure TfrmMtoMenuCaja.WMRestaurarMenuCaja(var Mensaje: TMessage);
begin
  // El mensaje se procesa después de ocultar Ventas o Traspasos.
  if not FCerrando and not Application.Terminated and
     not (csDestroying in ComponentState) and
     Assigned(Application.MainForm) and
     not (csDestroying in Application.MainForm.ComponentState) then
  begin
    if WindowState = wsMinimized then
      WindowState := wsNormal;
    ActualizarAvisoVentas;
    Show;
    BringToFront;
    SetForegroundWindow(Handle);
    Winapi.Windows.SetActiveWindow(Handle);
    if calMes.CanFocus then
      calMes.SetFocus
    else
      Winapi.Windows.SetFocus(Handle);
  end;
  Mensaje.Result := 0;
end;

procedure TfrmMtoMenuCaja.WMSize(var Mensaje: TWMSize);
begin
  inherited;
  if Mensaje.SizeType <> SIZE_MINIMIZED then
    PostMessage(Handle, WM_REACTIVAR_OPERACION_CAJA, 0, 0);
end;

procedure TfrmMtoMenuCaja.WMSysCommand(var Mensaje: TWMSysCommand);
begin
  inherited;
  if Mensaje.CmdType and $FFF0 = SC_RESTORE then
    PostMessage(Handle, WM_REACTIVAR_OPERACION_CAJA, 0, 0);
end;

procedure TfrmMtoMenuCaja.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  FCerrando := True;
  Action := caFree;
  if not Application.Terminated and Assigned(Application.MainForm) and
     Application.MainForm.HandleAllocated and
     not (csDestroying in Application.MainForm.ComponentState) and
     (Application.MainForm.WindowState = wsMinimized) then
    // Windows conserva el tamaño y el estado anteriores a minimizar.
    ShowWindow(Application.MainForm.Handle, SW_RESTORE);
end;

procedure TfrmMtoMenuCaja.FormCloseQuery(Sender: TObject;
                                         var CanClose: Boolean);
begin
  CanClose := False;
  if not FCerrando then
  begin
    FCerrando := True;
    try
      CanClose := PuedenCerrarOperacionesCaja;
    finally
      FCerrando := False;
    end;
  end;
end;

procedure TfrmMtoMenuCaja.FormCreate(Sender: TObject);
var
  bContinuar: Boolean;
  Ubicacion: TUbicacionSesion;
begin
  inherited;
  FDependenciasInyeccion.Validar;
  bContinuar := True;
  Self.Position := poScreenCenter;
  // forzar mes actual (evita fecha cacheada en DFM)
  calMes.ConfigurarIdioma(Traducciones);
  FFechaCaja := FechaOperacionSesion(ContextoSesion);
  calMes.Date := Trunc(FFechaCaja);

  Application.ShowHint     := True;
  Application.HintPause    := 500;
  Application.HintHidePause := 5000;
  calMes.ShowHint       := True;
  calMes.ParentShowHint := False;
  lblFecha.Caption := FormatearFechaHoraIdioma(
    'dddd d mmmm yyyy',
    Now,
    Traducciones);
  // Permiso: si no puede cambiar fecha, deshabilitar calendario
  if (not Assigned(Permisos)) or
     (not Permisos.TienePermiso(
       PERMISO_CAJA_CAMBIAR_FECHA,
       paPermitir)) then
    calMes.Enabled := False;
  // Crear el caché ANTES de cualquier cosa que pueda disparar eventos del
  // calendario
  FVentasCal := TVentasCalendarioCache.Create(
    ConexionPrincipal,
    FDependenciasInyeccion.VentasCalendario);
  // La maqueta crea el handle del calendario, que pide enseguida los días en
  // negrita: tiene que ir después de crear el caché.
  CrearTarjetas;
  AdaptarLogotipoCaja(cxImage1);
  MaquetarPantalla;
  FColorFecha := lblFecha.Style.TextColor;

  if ParametrosCaja.GetBool('vgerShowCajaSelection', True) then
    AbrirSelectorCaja
  else
  begin
    Ubicacion := UbicacionSesion;
    if (Ubicacion.Empresa = '') or (Ubicacion.Almacen = '') or
       (Ubicacion.Caja = '') then
    begin
      // FZ-ISSUE-2180: la caja se abría y la venta no se podía cobrar.
      ShowMessage_fza(SErrorCajaSinUbicacion);
      bContinuar := False;
      PostMessage(Self.Handle, WM_CLOSE, 0, 0);
    end
    else
      AplicarUbicacionCaja(Ubicacion);
  end;

  if bContinuar then
  begin
    calMes.Invalidate;
    ActualizarFechaCaja(FechaOperacionSesion(ContextoSesion));
    clkHora.OnDblClick := clkHoraDblClick;
    FSelectedIndex := -1;
    SetSelectedIndex(0);
  end;
end;

procedure TfrmMtoMenuCaja.FormDestroy(Sender: TObject);
begin
  FreeAndNil(FMeteorologia);
  FreeAndNil(FIndicadoresColas);
  FreeAndNil(FVentasCal);
  FDependenciasInyeccion := Default(TDependenciasMenuCaja);
end;

procedure TfrmMtoMenuCaja.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Shift <> [] then
    Exit;
  case Key of
    VK_F3:
      begin
        Key := 0;
        lblTraspasosClick(Sender);
      end;
    VK_F5:     lblVentasClick(Sender);
    VK_F6:     lblEntradaCambioClick(Sender);
    VK_F7:     lblGastosCajaClick(Sender);
    VK_ESCAPE: lblESCClick(Sender);
    VK_F10:    AbrirBuscarModificar;
    VK_F11:    lblArqueoClick(Sender);
  end;
end;

procedure TfrmMtoMenuCaja.FormShortCut(var Msg: TWMKey; var Handled: Boolean);
var
  Tecla: Word;
begin
  // Los atajos funcionan incluso sin un control hijo con el foco.
  // Handled evita que la misma tecla vuelva a ejecutar FormKeyDown.
  if (GetKeyState(VK_SHIFT) < 0) or (GetKeyState(VK_CONTROL) < 0) or
    (GetKeyState(VK_MENU) < 0) then
    Exit;
  case Msg.CharCode of
    VK_F3, VK_F5, VK_F6, VK_F7, VK_F10, VK_F11, VK_ESCAPE:
      begin
        Handled := True;
        Tecla := Msg.CharCode;
        FormKeyDown(Self, Tecla, []);
      end;
    VK_UP:
      begin
        SetSelectedIndex(FSelectedIndex - 1);
        Handled := True;
      end;
    VK_DOWN:
      begin
        SetSelectedIndex(FSelectedIndex + 1);
        Handled := True;
      end;
    VK_RETURN:
      begin
        ExecuteSelectedItem;
        Handled := True;
      end;
  end;
end;

function TfrmMtoMenuCaja.FechaOperacionCaja(
  const AEmpresa, AAlmacen, ACaja: string): TDateTime;
begin
  Result := 0;
  if SameText(FEmpresa, AEmpresa) and SameText(FAlmacen, AAlmacen) and
     SameText(FCaja, ACaja) then
    Result := FFechaCaja;
end;

procedure TfrmMtoMenuCaja.ActualizarFechaCaja(AFechaCaja: TDateTime);
var
  FechaSesion: IFechaCajaSesion;
begin
  if AFechaCaja = 0 then
    AFechaCaja := Now;
  FFechaCaja := AFechaCaja;
  if Supports(ContextoSesion, IFechaCajaSesion, FechaSesion) then
    FechaSesion.EstablecerFechaCaja(AFechaCaja);
  FUltimoTickReloj := Now;
  calMes.Date := DateOf(FFechaCaja);
  MostrarFechaCaja;
  clkHora.Time := FFechaCaja;
end;

procedure TfrmMtoMenuCaja.Timer1Timer(Sender: TObject);
var
  dtAhora: TDateTime;
begin
  dtAhora := Now;
  if FUltimoTickReloj = 0 then
    FUltimoTickReloj := dtAhora;
  if FFechaCaja = 0 then
    FFechaCaja := dtAhora;
  FFechaCaja := FFechaCaja + (dtAhora - FUltimoTickReloj);
  FUltimoTickReloj := dtAhora;
  clkHora.Time := FFechaCaja;
  MostrarFechaCaja;
end;

procedure TfrmMtoMenuCaja.MostrarFechaCaja;
begin
  if SameDate(FFechaCaja, Date) then
  begin
    lblFecha.Style.TextColor := FColorFecha;
    lblFecha.Caption := FormatearFechaHoraIdioma(
      'dddd d mmmm yyyy', FFechaCaja, Traducciones);
  end
  else
  begin
    lblFecha.Style.TextColor := clRed;
    lblFecha.Caption := SCaptionFechaVentaCaja + sLineBreak +
      DateToStr(FFechaCaja);
  end;
end;

function TfrmMtoMenuCaja.ConfirmarFechaVenta: Boolean;
begin
  Result := SameDate(FFechaCaja, Date);
  if not Result then
  begin
    Result := MessageDlg_fza(Self, Format(SPreguntaAbrirVentasOtraFecha,
      [DateToStr(Date), DateToStr(FFechaCaja)]), mtWarning,
      [mbYes, mbNo], 0, mbNo) = mrYes;
    if not Result then
      ActualizarFechaCaja(Date + Frac(FFechaCaja));
  end;
end;

procedure TfrmMtoMenuCaja.clkHoraDblClick(Sender: TObject);
var
  sHora: string;
  dtHora: TDateTime;
  dtFechaBase: TDateTime;
begin
  if PuedeCambiarHoraCaja(Permisos) then
  begin
    dtFechaBase := FFechaCaja;
    if dtFechaBase = 0 then
      dtFechaBase := Now;
    sHora := FormatDateTime('hh:nn', dtFechaBase);
    if InputQuery_fza(STituloHoraCaja, SSolicitudHoraCaja, sHora) then
    begin
      if TryStrToTime(sHora, dtHora) then
        ActualizarFechaCaja(DateOf(dtFechaBase) + Frac(dtHora))
      else
        ShowMessage_fza(SErrorHoraCajaNoValida);
    end;
  end;
end;

procedure TfrmMtoMenuCaja.AbrirBuscarModificar;
var
  oAnfitrion: IAnfitrionCajaVentanas;
  oConsulta: IConsultaOperacionesCaja;
  oFormulario: TCustomForm;
begin
  if (FEmpresa = '') or (FAlmacen = '') or (FCaja = '') then
  begin
    ShowMessage_fza(SErrorUbicacionCajaBuscarOperacionesNoAsignada);
  end
  else
  begin
    oAnfitrion := ExigirAnfitrionCaja(Application.MainForm);
    oConsulta :=
      oAnfitrion.CrearConsultaOperacionesCaja(Application, Permisos);
    oFormulario := oConsulta.FormularioConsultaCaja;
    try
      oFormulario.PopupParent := Self;
      oConsulta.PrepararValores(FEmpresa, FAlmacen, FCaja, FFechaCaja);
      oFormulario.Show;
    except
      FreeAndNil(oFormulario);
      raise;
    end;
  end;
end;

function TfrmMtoMenuCaja.RotuloAlmacen: string;
var
  Solicitud: TSolicitudCajasDefecto;
  Consulta: IResultadoCajasDefecto;
  Nombre: string;
begin
  Result := FAlmacen;
  Solicitud := Default(TSolicitudCajasDefecto);
  Solicitud.EmpresaFiltro := FEmpresa;
  Solicitud.EmpresaRestringida := FEmpresa;
  Solicitud.AlmacenRestringido := FAlmacen;
  Solicitud.CajaRestringida := FCaja;
  Consulta := FDependenciasInyeccion.CajasDefecto.Consultar(Solicitud);
  if Assigned(Consulta) and not Consulta.DataSet.IsEmpty then
  begin
    Nombre := Trim(Consulta.DataSet.FieldByName('NombreAlmacén').AsString);
    if Nombre <> '' then
      Result := FAlmacen + ' · ' + Nombre;
  end;
end;

procedure TfrmMtoMenuCaja.MostrarUbicacionCaja;
begin
  lblEmpresa.Caption := Format(SCaptionEmpresaAlmacenCaja,
    [FEmpresa, RotuloAlmacen, FCaja]);
end;

procedure TfrmMtoMenuCaja.AplicarTraduccionActual;
var
  oTarjeta: TTarjetaMenuCaja;
begin
  // El rótulo de Ventas puede enseñar la venta pendiente: se repone para
  // que lo que se guarde sea el título ya traducido.
  if Length(FTarjetas) > 0 then
    lblVentas.Caption := FTituloVentas;
  inherited;
  // Al crear la ventana aún no hay tarjetas, y FormCreate pone los textos.
  if Length(FTarjetas) > 0 then
  begin
    FTituloVentas := lblVentas.Caption;
    for oTarjeta in FTarjetas do
    begin
      oTarjeta.Hint := oTarjeta.EtiquetaTitulo.Hint;
      oTarjeta.Invalidate;
    end;
    calMes.ConfigurarIdioma(Traducciones);
    MostrarFechaCaja;
    MostrarUbicacionCaja;
    ActualizarAvisoVentas;
  end;
end;

procedure TfrmMtoMenuCaja.AplicarUbicacionCaja(
  const AUbicacion: TUbicacionSesion);
begin
  FEmpresa := AUbicacion.Empresa;
  FAlmacen := AUbicacion.Almacen;
  FCaja := AUbicacion.Caja;
  MostrarUbicacionCaja;
  RecargarCalendario;
  if Assigned(FMeteorologia) then
    FMeteorologia.EstablecerAlmacen(FEmpresa, FAlmacen);
  if Assigned(FDependenciasInyeccion.NotificarUbicacion) and
     (FEmpresa <> '') and (FAlmacen <> '') and (FCaja <> '') then
    FDependenciasInyeccion.NotificarUbicacion(AUbicacion);
end;

procedure TfrmMtoMenuCaja.AbrirSelectorCaja;
var
  frm: TfrmMtoModalCajDef;
  Ubicacion: TUbicacionSesion;
begin
  if (FEmpresa <> '') and (FAlmacen <> '') and (FCaja <> '') then
    Ubicacion := TUbicacionSesion.Crear(FEmpresa, FAlmacen, FCaja)
  else
  begin
    Ubicacion := FDependenciasInyeccion.UbicacionInicial;
    if (Ubicacion.Empresa = '') or (Ubicacion.Almacen = '') or
       (Ubicacion.Caja = '') then
      Ubicacion := UbicacionSesion;
  end;
  frm := TfrmMtoModalCajDef.Create(
    Self,
    FDependenciasInyeccion.CajasDefecto, FFechaCaja);
  try
    // Cierra el cronometro SQL antes de entrar en el selector modal.
    CerrarMonitorSQLPendiente;
    frm.sEmpresa := Ubicacion.Empresa;
    frm.sAlmacen := Ubicacion.Almacen;
    frm.sCaja := Ubicacion.Caja;
    frm.ShowModal;
    if frm.sFicha = 'S' then
      AplicarUbicacionCaja(TUbicacionSesion.Crear(frm.EmpresaSeleccionada,
        frm.AlmacenSeleccionado, frm.CajaSeleccionada))
    else
      PostMessage(Self.Handle, WM_CLOSE, 0, 0);
  finally
    FreeAndNil(frm);
  end;
end;

procedure TfrmMtoMenuCaja.Action1Execute(Sender: TObject);
begin
  inherited;
  lblESCClick(Sender);
end;

procedure TfrmMtoMenuCaja.RecargarCalendario;
begin
  // Si el contexto cambió, esto vacía el caché internamente
  FVentasCal.Reconfigurar(FEmpresa, FAlmacen, FCaja);
  calMes.Invalidate;
end;

procedure TfrmMtoMenuCaja.JvMonthCalendar1GetMonthBoldInfo(Sender: TObject;
  Month, Year: Cardinal; var MonthBoldInfo: Cardinal);
begin
  if Assigned(FVentasCal) then
    MonthBoldInfo := FVentasCal.MaskBoldDelMes(Year, Month)
  else
    MonthBoldInfo := 0;
end;

procedure TfrmMtoMenuCaja.JvMonthCalendar1Click(Sender: TObject);
begin
  ActualizarFechaCaja(DateOf(calMes.Date) + Frac(FFechaCaja));
  // Si quieres mostrar el resumen del día clickado, descomenta:
  // VentaDia := FVentasCal.GetVentasDia(FFechaCaja);
  // if Assigned(VentaDia) then
  //   ShowMessage_fza(VentaDia.GetHintText);
end;

procedure TfrmMtoMenuCaja.JvMonthCalendar1DblClick(Sender: TObject);
begin
  ActualizarFechaCaja(DateOf(calMes.Date) + Frac(FFechaCaja));
end;

procedure TfrmMtoMenuCaja.JvMonthCalendar1KeyDown(Sender: TObject;
                                                  var Key: Word;
  Shift: TShiftState);
begin
  // El calendario reclama las flechas y Enter al nivel de Win32, así que las
  // capturamos aquí para que la navegación del menú funcione aun con el foco
  // sobre él. Key := 0 evita además que el calendario las procese.
  case Key of
    VK_UP:
      begin
        SetSelectedIndex(FSelectedIndex - 1);
        Key := 0;
      end;
    VK_DOWN:
      begin
        SetSelectedIndex(FSelectedIndex + 1);
        Key := 0;
      end;
    VK_RETURN:
      begin
        ExecuteSelectedItem;
        Key := 0;
      end;
  end;
end;

procedure TfrmMtoMenuCaja.cxButton1Click(Sender: TObject);
begin
  calMes.Date := Now;
end;

// =============================================================================
// Tarjetas del menú y navegación: ratón y teclado comparten la selección;
// Enter o clic ejecutan la acción de la etiqueta asociada.
// =============================================================================

procedure TfrmMtoMenuCaja.CrearTarjetas;

  procedure Agregar(AIndice: Integer; ATecla, ATitulo: TcxLabel;
    const AIcono: string);
  var
    oTarjeta: TTarjetaMenuCaja;
  begin
    oTarjeta := TTarjetaMenuCaja.Create(Self);
    oTarjeta.Parent := Self;
    oTarjeta.Tag := AIndice;
    oTarjeta.Tecla := ATecla.Caption;
    oTarjeta.EtiquetaTitulo := ATitulo;
    oTarjeta.Hint := ATitulo.Hint;
    // El tamaño del icono depende del estilo: se fija antes de cargarlo.
    if AIndice < 3 then
      oTarjeta.Estilo := etcGrande
    else
      oTarjeta.Estilo := etcCompacta;
    oTarjeta.CargarIcono(AIcono);
    oTarjeta.OnClick := ATitulo.OnClick;
    oTarjeta.OnSeleccionar := TarjetaSeleccionar;
    FTarjetas[AIndice] := oTarjeta;
  end;

begin
  SetLength(FTarjetas, 7);
  // Orden visual y de navegación: fila grande, fila compacta y salir.
  FTituloVentas := lblVentas.Caption;
  Agregar(0, lblF5, lblVentas, 'MNUMENUCAJA');
  Agregar(1, lblF10, lblBuscarModificar, 'MNUCAJAOPERACIONESHIST');
  Agregar(2, lblF11, lblArqueo, 'MNUCAJAARQUEOSHIST');
  Agregar(3, lblF6, lblEntradaCambio, 'MNUCAJAPAGOSHIST');
  Agregar(4, lblF7, lblGastosCaja, 'FORMASDEPAGOCAJA1');
  Agregar(5, lblF3, lblTraspasos, 'MNUCAJASOLICITUDESTRASPASOHIST');
  FTarjetas[5].Visible := PuedeTraspasarDesdeCaja(Permisos);
  Agregar(6, lblESC, lblSalir, 'SALIR1');
end;

procedure TfrmMtoMenuCaja.MaquetarPantalla;
var
  rControles: TControlesMenuCaja;
begin
  // El calendario nativo se autoajusta; la maqueta le da su tamaño mínimo.
  // DevExpress conserva el tamaño indicado por la maqueta.
  rControles.Logo := cxImage1;
  rControles.Calendario := calMes;
  rControles.Reloj := clkHora;
  rControles.Fecha := lblFecha;
  rControles.Empresa := lblEmpresa;
  rControles.Tarjetas := FTarjetas;
  MaquetarMenuCaja(Self, rControles);
  AjustarAltoColas;
  UbicarMeteorologia;
end;

// FZ-ISSUE-2398: la barra de las colas tapaba la línea de la caja. La
// ventana crece lo que ocupa la barra, y solo mientras se ve.
procedure TfrmMtoMenuCaja.AjustarAltoColas;
var
  iAltoBarra: Integer;
begin
  // Antes de maquetar, las posiciones son las del DFM y no sirven.
  if Length(FTarjetas) > 0 then
  begin
    iAltoBarra := 0;
    if Assigned(FIndicadoresColas) then
      iAltoBarra := FIndicadoresColas.AltoVisible;
    ClientHeight := lblEmpresa.BoundsRect.Bottom +
      MulDiv(10, CurrentPPI, 96) + iAltoBarra;
  end;
end;

procedure TfrmMtoMenuCaja.UbicarMeteorologia;
var
  iArriba, iAlto: Integer;
begin
  if Assigned(FMeteorologia) and Assigned(FTarjetas[6]) then
  begin
    iArriba := lblFecha.BoundsRect.Bottom + MulDiv(2, CurrentPPI, 96);
    iAlto := FTarjetas[6].Top - iArriba - MulDiv(4, CurrentPPI, 96);
    FMeteorologia.Ubicar(lblFecha.Left, iArriba,
      FTarjetas[6].Width - MulDiv(4, CurrentPPI, 96),
      Min(iAlto, MulDiv(60, CurrentPPI, 96)));
  end;
end;

procedure TfrmMtoMenuCaja.AbrirObservacionesDia(Sender: TObject);
var
  oRepositorio: IRepositorioObservacionesCaja;
begin
  if Supports(FDependenciasInyeccion.PartesMeteorologia,
    IRepositorioObservacionesCaja, oRepositorio) then
  begin
    CerrarMonitorSQLPendiente;
    TfrmModalObservacionesCaja.Ejecutar(Self, oRepositorio,
      FEmpresa, FAlmacen, IdentidadSesion.Usuario, FFechaCaja);
  end
  else
    ShowMessage_fza(Self, 'Las observaciones de METEO no están ' +
      'disponibles en esta caja.');
end;

procedure TfrmMtoMenuCaja.AbrirHistoricoMeteorologia(Sender: TObject);
begin
  TfrmModalMeteorologiaCaja.Ejecutar(Self,
    FDependenciasInyeccion.PartesMeteorologia.LeerUbicacion(
      FEmpresa, FAlmacen), FDependenciasInyeccion.Meteorologia);
end;

procedure TfrmMtoMenuCaja.TarjetaSeleccionar(Sender: TObject);
begin
  SetSelectedIndex(TTarjetaMenuCaja(Sender).Tag);
end;

procedure TfrmMtoMenuCaja.SetSelectedIndex(NewIndex: Integer);
var
  Cnt, I, Paso: Integer;
begin
  Cnt := Length(FTarjetas);
  if Cnt > 0 then
  begin
    if NewIndex < FSelectedIndex then
      Paso := -1
    else
      Paso := 1;
    NewIndex := ((NewIndex mod Cnt) + Cnt) mod Cnt;
    for I := 1 to Cnt - 1 do
    begin
      if FTarjetas[NewIndex].Visible then
        Break;
      NewIndex := (NewIndex + Paso + Cnt) mod Cnt;
    end;
    if NewIndex <> FSelectedIndex then
    begin
      FSelectedIndex := NewIndex;
      for I := 0 to Cnt - 1 do
        FTarjetas[I].Seleccionada := I = FSelectedIndex;
    end;
  end;
end;

procedure TfrmMtoMenuCaja.ExecuteSelectedItem;
begin
  if (FSelectedIndex >= 0) and (FSelectedIndex < Length(FTarjetas)) and
     FTarjetas[FSelectedIndex].Visible and
     Assigned(FTarjetas[FSelectedIndex].OnClick) then
    FTarjetas[FSelectedIndex].OnClick(FTarjetas[FSelectedIndex]);
end;

// F5 - Ventas
procedure TfrmMtoMenuCaja.ActualizarAvisoVentas;
var
  Pendiente: IOperacionCaja;
begin
  if (Length(FTarjetas) > 0) and Assigned(FTarjetas[0]) then
  begin
    Pendiente := BuscarOperacionCajaPendiente(Self, nil,
      FEmpresa, FAlmacen, FCaja);
    if Assigned(Pendiente) then
      lblVentas.Caption := Format(STituloVentaPendienteCaja,
        [Pendiente.FormularioCaja.Tag])
    else
      lblVentas.Caption := FTituloVentas;
    FTarjetas[0].Invalidate;
  end;
end;

// FZ-ISSUE-2198: la caja ya se ha arqueado hoy y se vuelve a vender. Se
// avisa una vez por cierre; la venta entra en el arqueo siguiente.
procedure TfrmMtoMenuCaja.AvisarVentaTrasArqueo;
var
  dCierre: TDateTime;
  sClave: string;
  Solicitud: TSolicitudResumenModalArqueo;
begin
  if Assigned(FDependenciasInyeccion.Arqueo.Modal) then
  begin
    Solicitud := Default(TSolicitudResumenModalArqueo);
    Solicitud.Empresa := FEmpresa;
    Solicitud.Almacen := FAlmacen;
    Solicitud.Caja := FCaja;
    Solicitud.FechaDesde := DateOf(FFechaCaja);
    Solicitud.FechaHasta := EndOfTheDay(FFechaCaja);
    if FDependenciasInyeccion.Arqueo.Modal.UltimoCierreEnRango(
         Solicitud, dCierre) then
    begin
      sClave := FEmpresa + '|' + FAlmacen + '|' + FCaja + '|' +
        FormatDateTime('yyyymmddhhnnss', dCierre);
      if sClave <> FUltimoCierreAvisado then
      begin
        FUltimoCierreAvisado := sClave;
        ShowMessage_fza(Format(SAvisoVentaTrasArqueo,
          [FCaja, FormatDateTime('dd/mm/yyyy hh:nn', dCierre)]));
      end;
    end;
  end;
end;

procedure TfrmMtoMenuCaja.lblVentasClick(Sender: TObject);
var
  oAnfitrion: IAnfitrionCajaVentanas;
  oOperacion: IOperacionCaja;
  oFormulario: TCustomForm;
begin
  if not UsuarioSesionVigente(Permisos) then
  begin
    ShowMessage_fza(SErrorUsuarioNoVigenteCaja);
    Abort;
  end;
  if not MostrarOperacionCajaPendiente(Self, FEmpresa, FAlmacen, FCaja) and
     ConfirmarFechaVenta then
  begin
    AvisarVentaTrasArqueo;
    oAnfitrion := ExigirAnfitrionCaja(Application.MainForm);
    oOperacion := oAnfitrion.CrearOperacionCaja(Application, Permisos);
    oFormulario := oOperacion.FormularioCaja;
    try
      oFormulario.PopupParent := Self;
      oFormulario.Tag := 1;
      oFormulario.Caption := Format(STituloOperacionNCajaReal,
                                    [1, Self.FCaja]);
      oOperacion.PrepararValores(
        Self.FEmpresa, Self.FAlmacen, Self.FCaja, Self.FFechaCaja);
      oFormulario.Show;
    except
      FreeAndNil(oFormulario);
      raise;
    end;
  end;
end;

// F10 - Buscar/Modificar
procedure TfrmMtoMenuCaja.lblBuscarModificarClick(Sender: TObject);
begin
  inherited;
  AbrirBuscarModificar;
end;

procedure TfrmMtoMenuCaja.lblF10Click(Sender: TObject);
begin
  inherited;
  AbrirBuscarModificar;
end;

// F6 - Entrada de Cambio
procedure TfrmMtoMenuCaja.lblEmpresaDblClick(Sender: TObject);
begin
  if ParametrosCaja.GetBool('vgerShowCajaSelection', True) then
    AbrirSelectorCaja;
end;

procedure TfrmMtoMenuCaja.lblEntradaCambioClick(Sender: TObject);
begin
  TfrmModalEntradaCambio.Ejecutar(
    Self,
    ConexionPrincipal,
    FDependenciasInyeccion.EntradaCambio,
    FEmpresa,
    FAlmacen,
    FCaja,
    FFechaCaja);
end;

// F7 - Gastos por Caja
procedure TfrmMtoMenuCaja.lblGastosCajaClick(Sender: TObject);
begin
  TfrmModalGastoCaja.Ejecutar(
    Self,
    ConexionPrincipal,
    FDependenciasInyeccion.Gasto,
    FEmpresa,
    FAlmacen,
    FCaja,
    FFechaCaja);
end;

// F11 - Arqueo
procedure TfrmMtoMenuCaja.lblArqueoClick(Sender: TObject);
begin
  if (FEmpresa = '') or (FAlmacen = '') or (FCaja = '') then
  begin
    ShowMessage_fza(SErrorUbicacionCajaArqueoNoAsignada);
  end
  else
  begin
    TfrmModalArqueo.Ejecutar(Self,
      ConexionPrincipal,
      FDependenciasInyeccion.Arqueo,
      FEmpresa,
      FAlmacen,
      FCaja,
      DateOf(FFechaCaja),
      DateOf(FFechaCaja));
  end;
end;

// F3 - Traspasos
procedure TfrmMtoMenuCaja.CerrarTraspaso(Sender: TObject;
  var Action: TCloseAction);
begin
  Action := caFree;
  if (BuscarMenuCaja = Self) and not FCerrando and HandleAllocated then
    PostMessage(Handle, WM_RESTAURAR_MENU_CAJA, 0, 0);
end;

procedure TfrmMtoMenuCaja.lblTraspasosClick(Sender: TObject);
var
  frmTraspaso: TfrmMtoOpeTraspaso;
begin
  if not PuedeTraspasarDesdeCaja(Permisos) then
    ShowMessage_fza(Format(SErrorPermisoAbrirPantalla,
      [lblTraspasos.Caption]))
  else if (FEmpresa = '') or (FAlmacen = '') or (FCaja = '') then
    ShowMessage_fza(SErrorUbicacionCajaTraspasoNoAsignada)
  else if not ReactivarTraspaso then
  begin
    frmTraspaso := TfrmMtoOpeTraspaso.Create(
      Application,
      Permisos,
      FDependenciasInyeccion.Traspaso);
    try
      frmTraspaso.PopupMode := pmExplicit;
      frmTraspaso.PopupParent := Self;
      frmTraspaso.OnClose := CerrarTraspaso;
      frmTraspaso.Caption := Format(STituloTraspasosAlmacenCaja,
                                    [Self.FAlmacen, Self.FCaja]);
      frmTraspaso.PrepararValores(mtTraspaso, Self.FEmpresa, Self.FAlmacen,
                                  Self.FCaja, Self.FFechaCaja);
      frmTraspaso.Show;
    except
      FreeAndNil(frmTraspaso);
      raise;
    end;
  end;
end;

// ESC - Salir
procedure TfrmMtoMenuCaja.lblESCClick(Sender: TObject);
begin
  Close;
end;

initialization
  RegistrarPantalla(TfrmMtoMenuCaja);
  ForceReferenceToClass(TfrmMtoMenuCaja);
end.
