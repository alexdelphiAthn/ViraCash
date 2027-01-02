{******************************************************************************}
{                                                                              }
{  Módulo:       inLibExcepcionesAplicacion                                    }
{    Tipo:       Servicio                                                      }
{ Versión:       1.1.0                                                         }
{   Fecha:       02/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Registra, presenta y permite enviar las excepciones de la aplicación.     }
{******************************************************************************}
unit inLibExcepcionesAplicacion;

interface

uses
  inLibContextoSesionIntf,
  inLibExcepcionesAplicacionIntf,
  inLibLogIntf;

function CrearGestorExcepcionesAplicacion(
  const AContextoSesion: IContextoSesionAplicacion;
  const ARegistroLog: IRegistroLog;
  const APresentacion: IPresentacionExcepcionesAplicacion
): IGestorExcepcionesAplicacion;

implementation

uses
  inLibMensajesVcl, inLibErroresBBDD, inLibMsgPresupuestos,
  Winapi.Windows,
  Winapi.ShellAPI,
  System.Classes,
  System.SysUtils,
  System.UITypes,
  Vcl.Clipbrd,
  Vcl.Controls,
  Vcl.Dialogs,
  Vcl.ExtCtrls,
  Vcl.Forms,
  Vcl.Graphics,
  Vcl.StdCtrls,
  cxCheckBox,
  cxMemo,
  inLibCajaVentanasIntf, inLibEnvioErroresIntf,
  inLibGlobalVar,
  inLibMsgComun,
  inLibWin;

type
  TGestorExcepcionesAplicacion = class(
    TInterfacedObject,
    IGestorExcepcionesAplicacion)
  private
    FContextoSesion: IContextoSesionAplicacion;
    FEvidencia: TEvidenciaError;
    FEstadoVista: TEstadoVistaErrorAplicacion;
    FGestionandoExcepcion: Boolean;
    FPresentacion: IPresentacionExcepcionesAplicacion;
    FRegistroLog: IRegistroLog;
    FSalidaAplicacionSolicitada: Boolean;
    FServicioEnvioErrores: IServicioEnvioErrores;
    FVista: IVistaErrorAplicacion;
    function ConstruirDetalle(Sender: TObject;
      E: Exception): string;
    procedure AplicarEstadoVista;
    procedure ActivarLogClick(Sender: TObject);
    procedure ActualizarEstadoLog;
    procedure ConfigurarDialogo;
    procedure CopiaSeguridadCambio(Sender: TObject);
    procedure CopiarDetalleClick(Sender: TObject);
    procedure EnviarDesarrolladorClick(Sender: TObject);
    procedure GestionarFueraHiloPrincipal(Sender: TObject;
      E: Exception);
    procedure MostrarDetalle(const ATexto: string);
    procedure MostrarFallback(E: Exception);
    procedure PrepararEvidencia(const AClase, AMensaje,
      ADetalle: string);
    function PrepararCopiaSeguridad: Boolean;
    function PreguntarActivacionLog: Boolean;
    procedure RegistrarDetalleSeguro(E: Exception;
      const ADetalle: string);
    procedure RegistrarRuidoSeguro(E: Exception);
    procedure RegistrarValidacionSegura(Sender: TObject;
      E: Exception);
    procedure MostrarValidacion(E: Exception);
    procedure SalirAplicacionClick(Sender: TObject);
    procedure VerAdjunto(const ARuta: string);
  public
    constructor Create(
      const AContextoSesion: IContextoSesionAplicacion;
      const ARegistroLog: IRegistroLog;
      const APresentacion: IPresentacionExcepcionesAplicacion);
    procedure Gestionar(Sender: TObject; E: Exception);
    procedure AsignarServicioEnvioErrores(
      const AServicio: IServicioEnvioErrores);
  end;

function CrearGestorExcepcionesAplicacion(
  const AContextoSesion: IContextoSesionAplicacion;
  const ARegistroLog: IRegistroLog;
  const APresentacion: IPresentacionExcepcionesAplicacion
): IGestorExcepcionesAplicacion;
begin
  Result := TGestorExcepcionesAplicacion.Create(
    AContextoSesion,
    ARegistroLog,
    APresentacion);
end;

constructor TGestorExcepcionesAplicacion.Create(
  const AContextoSesion: IContextoSesionAplicacion;
  const ARegistroLog: IRegistroLog;
  const APresentacion: IPresentacionExcepcionesAplicacion);
begin
  inherited Create;
  if not Assigned(AContextoSesion) then
    raise EArgumentNilException.Create('AContextoSesion');
  if not Assigned(ARegistroLog) then
    raise EArgumentNilException.Create('ARegistroLog');
  if not Assigned(APresentacion) then
    raise EArgumentNilException.Create('APresentacion');
  FContextoSesion := AContextoSesion;
  FPresentacion := APresentacion;
  FRegistroLog := ARegistroLog;
end;

procedure TGestorExcepcionesAplicacion.AsignarServicioEnvioErrores(
  const AServicio: IServicioEnvioErrores);
begin
  FServicioEnvioErrores := AServicio;
end;

function UbicacionDeLaExcepcion(Sender: TObject;
  const AUbicacionSesion: TUbicacionSesion): TUbicacionSesion;
var
  Formulario: TCustomForm;
  Contexto: IContextoOperacionCaja;
  Ubicacion: TUbicacionSesion;
begin
  Result := AUbicacionSesion;
  if TThread.CurrentThread.ThreadID = MainThreadID then
  begin
    Formulario := nil;
    if Sender is TCustomForm then
      Formulario := TCustomForm(Sender)
    else if Sender is TControl then
      Formulario := GetParentForm(TControl(Sender), False)
    else if (Sender = Application) or (Sender = nil) then
      Formulario := Screen.ActiveCustomForm;
    while Assigned(Formulario) and
      not Supports(Formulario, IContextoOperacionCaja, Contexto) do
      Formulario := Formulario.PopupParent;
    if Assigned(Contexto) then
    begin
      Ubicacion := Contexto.UbicacionOperacionCaja;
      if (Ubicacion.Empresa <> '') and (Ubicacion.Almacen <> '') and
         (Ubicacion.Caja <> '') then
        Result := Ubicacion;
    end;
  end;
end;

function TGestorExcepcionesAplicacion.ConstruirDetalle(
  Sender: TObject;
  E: Exception): string;
begin
  Result := ConstruirDetalleExcepcionAplicacion(
    Sender,
    E,
    FContextoSesion.Identidad,
    UbicacionDeLaExcepcion(Sender, FContextoSesion.Ubicacion),
    oAppName,
    oVersion,
    GetComputerName,
    Now,
    ExceptAddr);
end;

procedure TGestorExcepcionesAplicacion.RegistrarRuidoSeguro(
  E: Exception);
begin
  try
    FRegistroLog.RegistrarAviso(
      'AppException ignorado (editor inplace sin Parent): ' +
      E.Message);
  except
    on EFalloLog: Exception do
      OutputDebugString(PChar(
        'ViraCash: fallo al registrar AppException: ' +
        EFalloLog.Message));
  end;
end;

procedure TGestorExcepcionesAplicacion.RegistrarValidacionSegura(
  Sender: TObject;
  E: Exception);
var
  sSender: string;
begin
  sSender := '(nil)';
  if Assigned(Sender) then
    sSender := Sender.ClassName;
  try
    FRegistroLog.RegistrarAviso(
      'Validación de entrada ' + E.ClassName +
      ' [' + sSender + ']: ' + E.Message);
  except
    on EFalloLog: Exception do
      OutputDebugString(PChar(
        'ViraCash: fallo al registrar validación: ' +
        EFalloLog.Message));
  end;
end;

procedure TGestorExcepcionesAplicacion.RegistrarDetalleSeguro(
  E: Exception;
  const ADetalle: string);
begin
  try
    FRegistroLog.RegistrarError(
      'AppException ' + E.ClassName + ': ' + E.Message);
    FRegistroLog.RegistrarError(
      'AppException detalle:' + sLineBreak + ADetalle);
  except
    on EFalloLog: Exception do
      OutputDebugString(PChar(
        'ViraCash: fallo al registrar AppException: ' +
        EFalloLog.Message));
  end;
end;

procedure TGestorExcepcionesAplicacion.PrepararEvidencia(
  const AClase, AMensaje, ADetalle: string);
begin
  FEvidencia := Default(TEvidenciaError);
  if Assigned(FServicioEnvioErrores) then
  begin
    FEvidencia := FServicioEnvioErrores.Preparar(
      AClase,
      AMensaje,
      ADetalle);
  end;
end;

// Un componente de datos que trabaja en un hilo (TUniScript sin OnError,
// por ejemplo) llama a Application.HandleException desde ese hilo. Crear
// allí la ventana de error interbloquea la VCL con el hilo principal y
// cuelga el programa: se registra aquí y se muestra en el principal.
procedure TGestorExcepcionesAplicacion.GestionarFueraHiloPrincipal(
  Sender: TObject;
  E: Exception);
var
  sClase: string;
  sDetalle: string;
  sMensaje: string;
begin
  try
    sClase := E.ClassName;
    sMensaje := E.Message;
    sDetalle := ConstruirDetalle(Sender, E);
    RegistrarDetalleSeguro(E, sDetalle);
    TThread.Queue(
      nil,
      procedure
      begin
        if not FSalidaAplicacionSolicitada and
           not FGestionandoExcepcion then
        begin
          FGestionandoExcepcion := True;
          try
          try
            PrepararEvidencia(sClase, sMensaje, sDetalle);
            MostrarDetalle(sDetalle);
          except
            on EFalloUI: Exception do
              OutputDebugString(PChar(
                'ViraCash: fallo al mostrar AppException: ' +
                EFalloUI.Message));
          end;
          finally
            FGestionandoExcepcion := False;
          end;
        end;
      end);
  except
    on EFallo: Exception do
      OutputDebugString(PChar(
        'ViraCash: fallo al gestionar AppException de un hilo: ' +
        EFallo.Message));
  end;
end;

procedure TGestorExcepcionesAplicacion.Gestionar(
  Sender: TObject;
  E: Exception);
var
  sDetalle: string;
begin
  if not FSalidaAplicacionSolicitada then
  begin
    if TThread.CurrentThread.ThreadID <> MainThreadID then
      GestionarFueraHiloPrincipal(Sender, E)
    else if FGestionandoExcepcion then
      // ShowModal procesa mensajes: un fallo de repintado no debe abrir
      // otro dialogo ni sustituir FVista/FEvidencia del error original.
      RegistrarDetalleSeguro(E, ConstruirDetalle(Sender, E))
    else
    begin
    FGestionandoExcepcion := True;
    try
    if E is EClipboardException then
      // Un pegado puede coincidir con otro proceso que tiene abierto el
      // portapapeles. Se omite ese intento, sin diálogo técnico ni envío.
      RegistrarValidacionSegura(Sender, E)
    else if EsValidacionAplicacionEsperada(E) then
    begin
      RegistrarValidacionSegura(Sender, E);
      MostrarValidacion(E);
    end
    else if EsRuidoEditorInplace(E) then
      RegistrarRuidoSeguro(E)
    else
    begin
      try
        sDetalle := ConstruirDetalle(Sender, E);
        RegistrarDetalleSeguro(E, sDetalle);
        PrepararEvidencia(E.ClassName, E.Message, sDetalle);
        MostrarDetalle(sDetalle);
      except
        if not FSalidaAplicacionSolicitada then
          MostrarFallback(E);
      end;
    end;
    finally
      FGestionandoExcepcion := False;
    end;
    end;
  end;
end;

procedure TGestorExcepcionesAplicacion.MostrarValidacion(
  E: Exception);
begin
  try
    // FZ-ISSUE-3097. Añadir línea y Grabar también validan el lote
    // fuera del lector. Conservar el aviso ante otra etiqueta.
    if E is EValidacionLoteDocumento then
      AvisarConLector_fza(E.Message, SReleerTrasPrecioPresupuesto, mtWarning)
    else
      MessageDlg_fza(E.Message, mtWarning, [mbOk], 0);
  except
    on EFalloUI: Exception do
      OutputDebugString(PChar(
        'ViraCash: fallo al mostrar validación: ' +
        EFalloUI.Message));
  end;
end;

procedure TGestorExcepcionesAplicacion.MostrarFallback(E: Exception);
begin
  try
    Application.ShowException(E);
  except
    on EFalloUI: Exception do
      OutputDebugString(PChar(
        'ViraCash: fallo al mostrar AppException: ' +
        EFalloUI.Message));
  end;
end;

procedure TGestorExcepcionesAplicacion.ConfigurarDialogo;
var
  Acciones: TAccionesVistaErrorAplicacion;
  Configuracion: TConfiguracionVistaErrorAplicacion;
begin
  Acciones := Default(TAccionesVistaErrorAplicacion);
  Acciones.ActivarLog :=
    procedure
    begin
      ActivarLogClick(nil);
    end;
  Acciones.CambiarCopiaSeguridad :=
    procedure
    begin
      CopiaSeguridadCambio(nil);
    end;
  Acciones.CopiarDetalle :=
    procedure
    begin
      CopiarDetalleClick(nil);
    end;
  Acciones.EnviarError :=
    procedure
    begin
      EnviarDesarrolladorClick(nil);
    end;
  Acciones.VerPantallazo :=
    procedure
    begin
      VerAdjunto(FEvidencia.RutaPantallazo);
    end;
  Acciones.VerLog :=
    procedure
    begin
      VerAdjunto(FEvidencia.RutaLog);
    end;
  Acciones.SalirAplicacion :=
    procedure
    begin
      SalirAplicacionClick(nil);
    end;
  Configuracion := Default(TConfiguracionVistaErrorAplicacion);
  Configuracion.Titulo := STituloErrorProducido;
  Configuracion.EtiquetaEmail := SCaptionEmailContactoError;
  Configuracion.EtiquetaTelefono := SCaptionTelefonoContactoError;
  Configuracion.EtiquetaDescripcion := SCaptionDescripcionError;
  Configuracion.TextoCerrar := SCaptionCerrar;
  Configuracion.TextoSalirAplicacion := SCaptionSalirAplicacion;
  Configuracion.TextoCopiar := SCaptionCopiarPortapapeles;
  Configuracion.TextoEnviar := SCaptionEnviarDesarrollador;
  Configuracion.TextoActivarLog := SCaptionActivarLogCompleto;
  Configuracion.TextoEnviarCopia := SCaptionEnviarCopiaSeguridadError;
  Configuracion.TextoAdjuntarPantallazo := SCaptionAdjuntarPantallazoError;
  Configuracion.TextoAdjuntarLog := SCaptionAdjuntarLogError;
  Configuracion.TextoVerAdjunto := SCaptionVerAdjuntoError;
  Configuracion.PuedeEnviar := Assigned(FServicioEnvioErrores);
  Configuracion.Acciones := Acciones;
  FVista.Configurar(Configuracion);
  FEstadoVista := Default(TEstadoVistaErrorAplicacion);
  FEstadoVista.Evidencias := SCaptionDetalleErrorCabecera + ' ' +
    SInfoEvidenciasError;
  FEstadoVista.PuedeEnviar := Assigned(FServicioEnvioErrores);
  FEstadoVista.HayPantallazo := FileExists(FEvidencia.RutaPantallazo);
  FEstadoVista.HayLog := FileExists(FEvidencia.RutaLog);
  FEstadoVista.ActivarLogVisible :=
    Assigned(FServicioEnvioErrores) and
    not FEvidencia.Log.Completo;
  FEstadoVista.ActivarLogHabilitado := True;
  ActualizarEstadoLog;
  AplicarEstadoVista;
end;

procedure TGestorExcepcionesAplicacion.SalirAplicacionClick(
  Sender: TObject);
begin
  FSalidaAplicacionSolicitada := True;
  Application.Terminate;
end;

procedure TGestorExcepcionesAplicacion.CopiaSeguridadCambio(
  Sender: TObject);
begin
  if FVista.EnviarCopiaSeguridad then
  begin
    FEstadoVista.Evidencias := SAdjuntosConCopia;
    FEstadoVista.EstadoLog := SPreparacionZipSoporte;
    FEstadoVista.NivelEstado := nevaInformacion;
    FEstadoVista.ActivarLogVisible := False;
    // Con la copia no se manda el LOG.
    FEstadoVista.HayLog := False;
  end
  else
  begin
    if Assigned(FServicioEnvioErrores) then
      FServicioEnvioErrores.DescartarCopiaSeguridad(FEvidencia);
    FEstadoVista.Evidencias := SCaptionDetalleErrorCabecera + ' ' +
      SInfoEvidenciasError;
    ActualizarEstadoLog;
    FEstadoVista.HayLog := FileExists(FEvidencia.RutaLog);
    FEstadoVista.ActivarLogVisible :=
      Assigned(FServicioEnvioErrores) and
      not FEvidencia.Log.Completo;
  end;
  AplicarEstadoVista;
end;

// FZ-ISSUE-2428: el pantallazo y el LOG pueden llevar datos de clientes.
// Se abren con el programa que tenga Windows para verlos antes de enviar.
procedure TGestorExcepcionesAplicacion.VerAdjunto(const ARuta: string);
begin
  if FileExists(ARuta) and
     (ShellExecute(Application.ActiveFormHandle, 'open', PChar(ARuta), nil,
       nil, SW_SHOWNORMAL) <= 32) and
     (ShellExecute(Application.ActiveFormHandle, 'openas', PChar(ARuta), nil,
       nil, SW_SHOWNORMAL) <= 32) then
    MessageDlg_fza(Format(SErrorVerAdjuntoError, [ARuta]), mtWarning,
      [mbOk], 0);
end;

procedure TGestorExcepcionesAplicacion.AplicarEstadoVista;
begin
  if Assigned(FVista) then
    FVista.AplicarEstado(FEstadoVista);
end;

procedure TGestorExcepcionesAplicacion.ActualizarEstadoLog;
begin
  if not Assigned(FServicioEnvioErrores) then
  begin
    FEstadoVista.EstadoLog := SErrorNoSePudoEnviarError;
    FEstadoVista.NivelEstado := nevaError;
  end
  else if FEvidencia.Log.Completo then
  begin
    FEstadoVista.EstadoLog := SInfoLogErrorCompleto;
    FEstadoVista.NivelEstado := nevaCorrecto;
  end
  else
  begin
    FEstadoVista.EstadoLog := SAvisoLogErrorIncompleto;
    FEstadoVista.NivelEstado := nevaError;
  end;
end;

procedure TGestorExcepcionesAplicacion.MostrarDetalle(
  const ATexto: string);
begin
  FVista := FPresentacion.CrearVistaError;
  try
    ConfigurarDialogo;
    FVista.EstablecerDetalle(ATexto);
    FVista.Mostrar;
  finally
    if Assigned(FServicioEnvioErrores) then
      FServicioEnvioErrores.Limpiar(FEvidencia);
    FVista := nil;
  end;
end;

function TGestorExcepcionesAplicacion.PreguntarActivacionLog:
  Boolean;
begin
  Result := True;
  if Assigned(FServicioEnvioErrores) and
     not FEvidencia.Log.Completo then
  begin
    if MessageDlg_fza(
         SPreguntaActivarLogCompleto,
         mtConfirmation,
         [mbYes, mbNo],
         0) = mrYes then
    begin
      ActivarLogClick(nil);
      Result := False;
    end;
  end;
end;

function TGestorExcepcionesAplicacion.PrepararCopiaSeguridad:
  Boolean;
var
  sError: string;
begin
  Result := FileExists(FEvidencia.RutaCopiaSeguridad);
  if not Result then
  begin
    Screen.Cursor := crHourGlass;
    FEstadoVista.EstadoLog := SInfoPreparandoCopiaSeguridadError;
    FEstadoVista.NivelEstado := nevaInformacion;
    AplicarEstadoVista;
    Result := FServicioEnvioErrores.PrepararCopiaSeguridad(
      FEvidencia, sError);
    if not Result then
    begin
      Screen.Cursor := crDefault;
      MessageDlg_fza(
        Format(SErrorPrepararCopiaSeguridadError, [sError]),
        mtError, [mbOk], 0);
    end;
    CopiaSeguridadCambio(nil);
  end;
end;

procedure TGestorExcepcionesAplicacion.ActivarLogClick(
  Sender: TObject);
begin
  if Assigned(FServicioEnvioErrores) then
  begin
    FServicioEnvioErrores.ActivarDiagnosticoCompleto;
    FEstadoVista.EstadoLog := SInfoLogActivadoRepetir;
    FEstadoVista.NivelEstado := nevaCorrecto;
    FEstadoVista.ActivarLogHabilitado := False;
    AplicarEstadoVista;
  end;
end;

procedure TGestorExcepcionesAplicacion.EnviarDesarrolladorClick(
  Sender: TObject);
var
  bContinuar: Boolean;
  bEnviarCopia: Boolean;
  Contacto: TContactoError;
  Resultado: TResultadoEnvioError;
  sMensaje: string;
begin
  Contacto.Email := Trim(FVista.Email);
  Contacto.Telefono := Trim(FVista.Telefono);
  Contacto.Descripcion := FVista.Descripcion;
  if not EmailSoporteValido(Contacto.Email) or
     not TelefonoSoporteValido(Contacto.Telefono) then
  begin
    MessageDlg_fza(
      SErrorContactoEnvioErrorNoValido,
      mtWarning,
      [mbOk],
      0);
  end
  else
  begin
    bEnviarCopia := FVista.EnviarCopiaSeguridad;
    FEvidencia.SinPantallazo := not FVista.EnviarPantallazo;
    FEvidencia.SinLog := bEnviarCopia or not FVista.EnviarLog;
    if bEnviarCopia or FEvidencia.SinLog then
      bContinuar := True
    else
      bContinuar := PreguntarActivacionLog;
    if bContinuar then
    begin
      FEstadoVista.PuedeEnviar := False;
      AplicarEstadoVista;
      Screen.Cursor := crHourGlass;
      try
        if bEnviarCopia then
          bContinuar := PrepararCopiaSeguridad;
        if bContinuar then
        begin
          Resultado := FServicioEnvioErrores.Enviar(
            FEvidencia,
            Contacto);
        end;
      finally
        Screen.Cursor := crDefault;
      end;
      if bContinuar then
      begin
        sMensaje := Resultado.Mensaje;
        if Resultado.Ok then
        begin
          sMensaje := Format(
            SInfoErrorEnviado,
            [Resultado.Referencia]);
          if Resultado.UrlSeguimiento <> '' then
          begin
            sMensaje := sMensaje + sLineBreak + sLineBreak +
              Format(
                SInfoSeguimientoError,
                [Resultado.UrlSeguimiento]);
          end;
          if bEnviarCopia then
          begin
            sMensaje := sMensaje + sLineBreak + sLineBreak +
              SInfoEnviarContrasenaCopiaError;
          end;
          FVista.InsertarDetalle(sMensaje + sLineBreak);
          FRegistroLog.RegistrarInformacion(sMensaje);
          FPresentacion.MostrarMensaje(sMensaje);
        end
        else
        begin
          FEstadoVista.PuedeEnviar := True;
          AplicarEstadoVista;
          FRegistroLog.RegistrarAviso(
            'No se pudo enviar AppException: ' + sMensaje);
          MessageDlg_fza(sMensaje, mtError, [mbOk], 0);
        end;
      end;
      if not bContinuar then
      begin
        FEstadoVista.PuedeEnviar := True;
        AplicarEstadoVista;
      end;
    end;
  end;
end;

procedure TGestorExcepcionesAplicacion.CopiarDetalleClick(
  Sender: TObject);
begin
  if Assigned(FVista) then
  begin
    try
      Clipboard.AsText := FVista.TextoDetalle;
    except
      on E: Exception do
        FRegistroLog.RegistrarAviso(
          'No se pudo copiar al portapapeles: ' + E.Message);
    end;
  end;
end;

end.
