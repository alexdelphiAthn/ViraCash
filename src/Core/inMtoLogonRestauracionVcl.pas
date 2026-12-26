{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoLogonRestauracionVcl                                    }
{    Tipo:       Adaptador VCL                                                 }
{ Versión:       1.1.0                                                         }
{   Fecha:       23/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Recoge la restauración solicitada desde la pantalla de conexión.          }
{******************************************************************************}
unit inMtoLogonRestauracionVcl;

interface

uses
  Vcl.Dialogs,
  inLibCopiasSeguridadIntf,
  inLibRestauracionCopiasConexionIntf;

type
  TEstablecerContrasenaConexion = reference to procedure(
    const AContrasena: string);
  TMostrarPreparacionRestauracion = reference to procedure;
  // Permisos que faltan a la cuenta, como sentencias; vacío si no falta.
  TPermisosQueFaltanRestauracion = reference to function(
    const AContrasena: string): string;
  // Por qué no se puede conectar con esa contraseña; vacío si se puede.
  TComprobarConexionRestauracion = reference to function(
    const AContrasena: string): string;
  // Lo que se va a restaurar o ejecutar, ya elegido.
  TFicheroRestauracionElegido = reference to procedure(
    const ARutaFichero: string);
  TContextoLogonRestauracionVcl = record
    Dialogo: TFileOpenDialog;
    CasoUso: ICasoUsoRestauracionConexion;
    Host: string;
    Puerto: string;
    BaseDatos: string;
    Usuario: string;
    RutaFichero: string;
    ContrasenaConexion: string;
    AdministradorAutenticado: Boolean;
    OnPrepararWorker: TPrepararWorkerRestauracionEvent;
    OnProgreso: TProgresoCopiaSeguridadEvent;
    OnFinalizar: TFinalizarCopiaSeguridadEvent;
    EstablecerContrasena: TEstablecerContrasenaConexion;
    FicheroElegido: TFicheroRestauracionElegido;
    MostrarPreparacion: TMostrarPreparacionRestauracion;
    PermisosQueFaltan: TPermisosQueFaltanRestauracion;
    ComprobarConexion: TComprobarConexionRestauracion;
  end;
  TCoordinadorLogonRestauracionVcl = class
  private
    class procedure ConfigurarDialogo(
      ADialogo: TFileOpenDialog); static;
    class function SolicitarContrasenaCopia(
      ADialogo: TFileOpenDialog;
      const ARutaFichero: string;
      out AContrasena: string
    ): Boolean; static;
    class function ConfirmarSinPermisos(
      const AContexto: TContextoLogonRestauracionVcl;
      const ARutaFichero, AContrasena: string): Boolean; static;
  public
    class function ObtenerContrasenaConexion(
      const AContexto: TContextoLogonRestauracionVcl;
      out AContrasena: string): Boolean; static;
    class procedure Ejecutar(
      const AContexto: TContextoLogonRestauracionVcl); static;
  end;

implementation

uses
  inLibMensajesVcl,
  System.SysUtils,
  System.UITypes,
  inMtoModalContrasenaCopia,
  inMtoRestauracionCopiasVcl,
  inLibDir,
  inLibMsgComun,
  inLibMsgConfiguracion;

class procedure TCoordinadorLogonRestauracionVcl.ConfigurarDialogo(
  ADialogo: TFileOpenDialog);
var
  oTipoFichero: TFileTypeItem;
begin
  ADialogo.Title := STituloCargarCopiaSeguridad;
  ADialogo.FileTypes.Clear;
  oTipoFichero := ADialogo.FileTypes.Add;
  oTipoFichero.DisplayName := SCaptionFiltroCopiasCifradas;
  oTipoFichero.FileMask := '*.crypt';
  ADialogo.DefaultExtension := 'crypt';
  ADialogo.DefaultFolder := GetUserDeskFolder;
end;

class function TCoordinadorLogonRestauracionVcl.
  SolicitarContrasenaCopia(
    ADialogo: TFileOpenDialog;
    const ARutaFichero: string;
    out AContrasena: string): Boolean;
begin
  AContrasena := '';
  Result := True;
  if SameText(ExtractFileExt(ARutaFichero), '.crypt') then
  begin
    Result := TfrmModalContrasenaCopia.SolicitarExistente(
      ADialogo.Owner,
      AContrasena);
  end;
end;

// FZ-ISSUE-2552: con una cuenta sin esos permisos la copia se recupera,
// pero el programa no arranca. Se dice antes de tocar la base.
class function TCoordinadorLogonRestauracionVcl.ConfirmarSinPermisos(
  const AContexto: TContextoLogonRestauracionVcl;
  const ARutaFichero, AContrasena: string): Boolean;
var
  sPermisos: string;
begin
  sPermisos := '';
  if Assigned(AContexto.PermisosQueFaltan) and
     not EsScriptSql(ARutaFichero) then
    sPermisos := AContexto.PermisosQueFaltan(AContrasena);
  Result := sPermisos = '';
  if not Result then
    Result := MessageDlgTextos_fza(
      AContexto.Dialogo.Owner,
      Format(SPreguntaRecuperarSinPermisos, [sPermisos]),
      mtWarning,
      [mbYes, mbCancel],
      [SBotonRecuperarCopia, ''],
      mbCancel) = mrYes;
end;

// FZ-ISSUE-2569: vale la contraseña escrita en el panel; solo se pide si
// falta. Al panel pasa si con ella se puede conectar.
class function TCoordinadorLogonRestauracionVcl.ObtenerContrasenaConexion(
  const AContexto: TContextoLogonRestauracionVcl;
  out AContrasena: string): Boolean;
var
  sError: string;
begin
  AContrasena := AContexto.ContrasenaConexion;
  Result := (AContrasena <> '') or
    InputContrasena_fza(SGetPassBBDD, AContrasena);
  if Result then
  begin
    sError := '';
    if Assigned(AContexto.ComprobarConexion) then
      sError := AContexto.ComprobarConexion(AContrasena);
    Result := sError = '';
    if Result then
      AContexto.EstablecerContrasena(AContrasena)
    else
      ShowMessage_fza(sError);
  end;
end;

class procedure TCoordinadorLogonRestauracionVcl.Ejecutar(
  const AContexto: TContextoLogonRestauracionVcl);
var
  bContinuar: Boolean;
  bDesdeAcceso: Boolean;
  oSolicitud: TSolicitudRestauracionConexion;
  sContrasena: string;
  sContrasenaCopia: string;
begin
  if not Assigned(AContexto.CasoUso) then
  begin
    raise EInvalidOpException.Create(
      SErrorServicioRestauracionNoDisponible);
  end;
  oSolicitud := Default(TSolicitudRestauracionConexion);
  oSolicitud.RutaFichero := AContexto.RutaFichero;
  sContrasena := AContexto.ContrasenaConexion;
  // Desde Otros > Recuperar copia llega ya elegida y confirmada.
  bDesdeAcceso := AContexto.RutaFichero = '';
  if not bDesdeAcceso then
    AContexto.EstablecerContrasena(sContrasena);
  // FZ-ISSUE-2401: sin contraseña termina la operación.
  if (not bDesdeAcceso) or
     ObtenerContrasenaConexion(AContexto, sContrasena) then
  begin
    bContinuar := True;
    if bDesdeAcceso then
    begin
      ConfigurarDialogo(AContexto.Dialogo);
      bContinuar := AContexto.Dialogo.Execute;
      if bContinuar then
        oSolicitud.RutaFichero := AContexto.Dialogo.FileName;
    end;
    if bContinuar then
      bContinuar := SolicitarContrasenaCopia(
        AContexto.Dialogo,
        oSolicitud.RutaFichero,
        sContrasenaCopia);
    if bContinuar and bDesdeAcceso then
      bContinuar := ConfirmarRestauracion(
        AContexto.Dialogo.Owner,
        AContexto.BaseDatos,
        AContexto.Host,
        oSolicitud.RutaFichero);
    if bContinuar then
      bContinuar := ConfirmarSinPermisos(
        AContexto,
        oSolicitud.RutaFichero,
        sContrasena);
    if bContinuar then
    begin
      oSolicitud.Host := AContexto.Host;
      oSolicitud.Puerto := StrToIntDef(AContexto.Puerto, 3306);
      oSolicitud.BaseDatos := AContexto.BaseDatos;
      oSolicitud.Usuario := AContexto.Usuario;
      oSolicitud.ContrasenaConexion := sContrasena;
      oSolicitud.ContrasenaCopia := sContrasenaCopia;
      oSolicitud.AdministradorAutenticado :=
        AContexto.AdministradorAutenticado;
      if Assigned(AContexto.FicheroElegido) then
        AContexto.FicheroElegido(oSolicitud.RutaFichero);
      AContexto.MostrarPreparacion();
      AContexto.CasoUso.Ejecutar(
        oSolicitud,
        AContexto.OnPrepararWorker,
        AContexto.OnProgreso,
        AContexto.OnFinalizar);
    end
    // FZ-ISSUE-2554: se cancele donde se cancele, se dice.
    else
      ShowMessage_fza(TextoRestauracionCancelada(
        oSolicitud.RutaFichero));
  end;
end;

end.
