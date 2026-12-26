{******************************************************************************}
{                                                                              }
{  Módulo:       inLibServiciosOffLineElevacion                                }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       20/09/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Plan de instalación de servicios off line y su ejecución en una          }
{    instancia elevada: sin elevación el Programador rechaza las tareas S4U.  }
{******************************************************************************}
unit inLibServiciosOffLineElevacion;

interface

uses
  inLibServiciosOffLineIntf;

const
  CONMUTADOR_SERVICIOS_OFF_LINE = 'servicios-off-line';

type
  TOperacionServicioOffLine = record
    Instalar: Boolean;
    Configuracion: TConfiguracionServicioOffLine;
  end;
  TPlanServiciosOffLine = record
    Entorno: TEntornoServiciosOffLine;
    Credencial: TCredencialServiciosOffLine;
    Operaciones: TArray<TOperacionServicioOffLine>;
  end;
  TRespuestaPermisoServicios = (
    rpsConcedido,
    rpsRechazado,
    rpsError
  );
  // Abre ViraCash con permiso de administrador para aplicar el plan y
  // espera a que termine.
  TLanzadorPlanServicios = reference to function(
    const ARutaPlan: string;
    out AError: string): TRespuestaPermisoServicios;

procedure AnadirOperacionServiciosOffLine(
  var APlan: TPlanServiciosOffLine;
  AInstalar: Boolean;
  const AConfiguracion: TConfiguracionServicioOffLine);
function AplicarPlanServiciosOffLine(
  const AProgramador: IProgramadorServiciosOffLine;
  const APlan: TPlanServiciosOffLine;
  out AMensajes: TArray<string>): Boolean;
// Aplica el plan pidiendo el permiso de administrador si hace falta: sin
// contraseña, siempre; con ella, solo para lo que Windows deniegue, como
// cambiar una tarea que instaló un administrador (FZ-ISSUE-2562). Si la
// cuenta no es administradora, sin contraseña no instala nada: lo dice sin
// pedir el permiso.
function AplicarPlanServiciosOffLineConPermiso(
  const AProgramador: IProgramadorServiciosOffLine;
  const APlan: TPlanServiciosOffLine;
  const ALanzador: TLanzadorPlanServicios;
  out AMensajes: TArray<string>;
  out AError: string): Boolean;
// AError con lo que se intentaba: instalar, quitar o las dos cosas.
function MensajeErrorPlanServiciosOffLine(
  const APlan: TPlanServiciosOffLine;
  const AError: string): string;
function LanzarInstanciaElevadaServicios(
  const ARutaPlan: string;
  out AError: string): TRespuestaPermisoServicios;
// Lo que hace la instancia con permiso: aplica el plan y deja escrito el
// resultado.
function ProcesarPlanServiciosOffLine(
  const ARutaPlan: string;
  const AProgramador: IProgramadorServiciosOffLine): Boolean;
procedure ProcesarArranqueServiciosOffLineElevado;

implementation

uses
  Winapi.ShellAPI,
  Winapi.Windows,
  System.Generics.Collections,
  System.IOUtils,
  System.JSON,
  System.SysUtils,
  inLibMsgServiciosOffLine,
  inLibProgramadorTareasWindows,
  inLibServiciosOffLine;

const
  PREFIJO_CLAVE_COMPARTIDA = 'Local\ViraCash_ServiciosOffLine_';
  LONGITUD_CLAVE_COMPARTIDA = 512;
  // Solo quien la crea, los administradores y el sistema.
  PERMISOS_CLAVE_COMPARTIDA = 'D:P(A;;GA;;;OW)(A;;GA;;;BA)(A;;GA;;;SY)';
  REVISION_PERMISOS = 1;

type
  // La contraseña llega a la instancia con permiso por memoria: nunca se
  // escribe en el plan ni en la línea de órdenes.
  TClaveCompartida = class
  private
    FMapa: THandle;
    FNombre: string;
    procedure Escribir(const AClave: string);
  public
    constructor Create(const AClave: string);
    destructor Destroy; override;
    class function Leer(const ANombre: string): string;
    property Nombre: string read FNombre;
  end;

function ConvertStringSecurityDescriptorToSecurityDescriptor(
  ATexto: PChar;
  ARevision: DWORD;
  out ADescriptor: Pointer;
  ALongitud: PDWORD): BOOL; stdcall; external 'advapi32.dll'
  name 'ConvertStringSecurityDescriptorToSecurityDescriptorW';

constructor TClaveCompartida.Create(const AClave: string);
var
  oDescriptor: Pointer;
  rSeguridad: TSecurityAttributes;
begin
  inherited Create;
  if Length(AClave) >= LONGITUD_CLAVE_COMPARTIDA then
    raise EArgumentOutOfRangeException.Create(
      SErrorPlanServiciosOffLineNoValido);
  FNombre := PREFIJO_CLAVE_COMPARTIDA + TGUID.NewGuid.ToString;
  if not ConvertStringSecurityDescriptorToSecurityDescriptor(
    PERMISOS_CLAVE_COMPARTIDA,
    REVISION_PERMISOS,
    oDescriptor,
    nil) then
    RaiseLastOSError;
  try
    rSeguridad := Default(TSecurityAttributes);
    rSeguridad.nLength := SizeOf(rSeguridad);
    rSeguridad.lpSecurityDescriptor := oDescriptor;
    FMapa := CreateFileMapping(
      INVALID_HANDLE_VALUE,
      @rSeguridad,
      PAGE_READWRITE,
      0,
      LONGITUD_CLAVE_COMPARTIDA * SizeOf(Char),
      PChar(FNombre));
    if FMapa = 0 then
      RaiseLastOSError;
  finally
    LocalFree(HLOCAL(oDescriptor));
  end;
  Escribir(AClave);
end;

destructor TClaveCompartida.Destroy;
begin
  if FMapa <> 0 then
  begin
    Escribir('');
    CloseHandle(FMapa);
  end;
  inherited;
end;

procedure TClaveCompartida.Escribir(const AClave: string);
var
  pTexto: PChar;
begin
  pTexto := MapViewOfFile(FMapa, FILE_MAP_WRITE, 0, 0, 0);
  if pTexto <> nil then
  begin
    ZeroMemory(pTexto, LONGITUD_CLAVE_COMPARTIDA * SizeOf(Char));
    if AClave <> '' then
      Move(PChar(AClave)^, pTexto^, Length(AClave) * SizeOf(Char));
    UnmapViewOfFile(pTexto);
  end
  else if AClave <> '' then
    RaiseLastOSError;
end;

class function TClaveCompartida.Leer(const ANombre: string): string;
var
  hMapa: THandle;
  pTexto: PChar;
begin
  if not ANombre.StartsWith(PREFIJO_CLAVE_COMPARTIDA) then
    raise EArgumentException.Create(SErrorPlanServiciosOffLineNoValido);
  hMapa := OpenFileMapping(FILE_MAP_READ, False, PChar(ANombre));
  if hMapa = 0 then
    RaiseLastOSError;
  try
    pTexto := MapViewOfFile(hMapa, FILE_MAP_READ, 0, 0, 0);
    if pTexto = nil then
      RaiseLastOSError;
    try
      SetString(Result, pTexto, StrLen(pTexto));
    finally
      UnmapViewOfFile(pTexto);
    end;
  finally
    CloseHandle(hMapa);
  end;
end;

function RutaResultadoPlanServicios(const ARutaPlan: string): string;
begin
  Result := ARutaPlan + '.resultado';
end;

function RutaTemporalPlanServicios: string;
var
  Identificador: TGUID;
begin
  CreateGUID(Identificador);
  Result := TPath.Combine(
    TPath.GetTempPath,
    'ViraCash_ServiciosOffLine_' +
    StringReplace(
      StringReplace(GUIDToString(Identificador), '{', '', []),
      '}',
      '',
      []) + '.plan');
end;

procedure AnadirOperacionServiciosOffLine(
  var APlan: TPlanServiciosOffLine;
  AInstalar: Boolean;
  const AConfiguracion: TConfiguracionServicioOffLine);
var
  iUltima: Integer;
begin
  iUltima := Length(APlan.Operaciones);
  SetLength(APlan.Operaciones, iUltima + 1);
  APlan.Operaciones[iUltima].Instalar := AInstalar;
  APlan.Operaciones[iUltima].Configuracion := AConfiguracion;
end;

procedure AnadirMensaje(
  var AMensajes: TArray<string>;
  const AMensaje: string);
var
  iUltimo: Integer;
begin
  iUltimo := Length(AMensajes);
  SetLength(AMensajes, iUltimo + 1);
  AMensajes[iUltimo] := AMensaje;
end;

// Si para terminar hace falta el permiso de administrador, AAvisoPermiso
// trae lo que hay que decir cuando no se concede.
function AplicarOperacionServiciosOffLine(
  const AProgramador: IProgramadorServiciosOffLine;
  const APlan: TPlanServiciosOffLine;
  const AOperacion: TOperacionServicioOffLine;
  var AMensajes: TArray<string>;
  out AAvisoPermiso: string): Boolean;
var
  Resultado: TResultadoServicioOffLine;
  sMensaje: string;
  sNombre: string;
begin
  AAvisoPermiso := '';
  sNombre := NombreTareaServicioOffLine(
    AOperacion.Configuracion.Servicio);
  Resultado := Default(TResultadoServicioOffLine);
  if AOperacion.Instalar and
     (ValidarServicioOffLine(
        AOperacion.Configuracion,
        APlan.Entorno) <> esoNinguno) then
  begin
    AnadirMensaje(AMensajes, Format(
      SErrorInstalarServicioOffLine,
      [sNombre, DescripcionErrorServicioOffLine(
        ValidarServicioOffLine(
          AOperacion.Configuracion,
          APlan.Entorno))]));
  end
  else if AOperacion.Instalar then
  begin
    Resultado := AProgramador.Instalar(
      AOperacion.Configuracion,
      APlan.Entorno,
      APlan.Credencial);
    if Resultado.Ok and Resultado.InicioPorLotesDenegado then
    begin
      AnadirMensaje(AMensajes, Format(
        SAvisoServicioOffLineSinInicioDenegado,
        [sNombre, APlan.Credencial.Usuario]));
    end
    else if Resultado.Ok and Resultado.SinInicioPorLotes then
    begin
      // FZ-ISSUE-2595: está registrada, pero Windows no la arrancará
      // hasta que un administrador dé el permiso a la cuenta.
      AAvisoPermiso := Format(
        SAvisoServicioOffLineSinInicio,
        [sNombre, APlan.Credencial.Usuario]);
      AnadirMensaje(AMensajes, AAvisoPermiso);
    end
    else if Resultado.Ok then
    begin
      AnadirMensaje(AMensajes, Format(
        SInfoServicioOffLineInstalado,
        [sNombre, HoraTareaServicioOffLine(
          AOperacion.Configuracion)]));
      if Resultado.InicioPorLotesConcedido then
        AnadirMensaje(AMensajes, Format(
          SInfoServicioOffLineInicioConcedido,
          [APlan.Credencial.Usuario]));
    end
    else
    begin
      sMensaje := Format(
        SErrorInstalarServicioOffLine,
        [sNombre, Resultado.Mensaje]);
      // FZ-ISSUE-2562: Windows puede rechazarla también con el permiso de
      // administrador dado; hay que decir cómo seguir.
      if Resultado.AccesoDenegado and
         (ModoAccesoServiciosOffLine(APlan.Credencial) <> masContrasena) then
        sMensaje := sMensaje + '. ' + Format(
          SAyudaServicioOffLineSinAcceso,
          [APlan.Credencial.Usuario]);
      AnadirMensaje(AMensajes, sMensaje);
    end;
  end
  else
  begin
    Resultado := AProgramador.Desinstalar(
      AOperacion.Configuracion.Servicio,
      APlan.Entorno);
    if Resultado.Ok then
      AnadirMensaje(AMensajes, Format(
        SInfoServicioOffLineQuitado, [sNombre]))
    else
    begin
      AnadirMensaje(AMensajes, Format(
        SErrorQuitarServicioOffLine,
        [sNombre, Resultado.Mensaje]));
    end;
  end;
  if Resultado.AccesoDenegado then
    AAvisoPermiso := Format(SAvisoPermisoServicioOffLine, [sNombre]);
  Result := Resultado.Ok and not Resultado.SinInicioPorLotes;
end;

function AplicarPlanServiciosOffLine(
  const AProgramador: IProgramadorServiciosOffLine;
  const APlan: TPlanServiciosOffLine;
  out AMensajes: TArray<string>): Boolean;
var
  iIndice: Integer;
  sAviso: string;
begin
  Result := True;
  AMensajes := nil;
  for iIndice := Low(APlan.Operaciones) to High(APlan.Operaciones) do
  begin
    if not AplicarOperacionServiciosOffLine(
             AProgramador,
             APlan,
             APlan.Operaciones[iIndice],
             AMensajes,
             sAviso) then
      Result := False;
  end;
end;

// Aplica el plan sin pedir permiso. Lo que necesita el de administrador no
// se cuenta como fallo: queda en ADenegado para repetirlo con él, y en
// AAvisos lo que hay que decir si no se concede.
function AplicarPlanSinPermiso(
  const AProgramador: IProgramadorServiciosOffLine;
  const APlan: TPlanServiciosOffLine;
  out ADenegado: TPlanServiciosOffLine;
  out AAvisos: TArray<string>;
  out AMensajes: TArray<string>): Boolean;
var
  aTextos: TArray<string>;
  bHecha: Boolean;
  rOperacion: TOperacionServicioOffLine;
  sAviso: string;
begin
  Result := True;
  AAvisos := nil;
  AMensajes := nil;
  ADenegado := APlan;
  ADenegado.Operaciones := nil;
  for rOperacion in APlan.Operaciones do
  begin
    aTextos := nil;
    bHecha := AplicarOperacionServiciosOffLine(
      AProgramador,
      APlan,
      rOperacion,
      aTextos,
      sAviso);
    if sAviso <> '' then
    begin
      AnadirMensaje(AAvisos, sAviso);
      AnadirOperacionServiciosOffLine(
        ADenegado,
        rOperacion.Instalar,
        rOperacion.Configuracion);
    end
    else
    begin
      AMensajes := AMensajes + aTextos;
      Result := Result and bHecha;
    end;
  end;
end;

function TextoServicioPlan(AServicio: TServicioOffLine): string;
begin
  if AServicio = soCopiaSeguridad then
    Result := 'copia'
  else
    Result := 'precios';
end;

function ServicioPlanDesdeTexto(const ATexto: string): TServicioOffLine;
begin
  if SameText(ATexto, 'copia') then
    Result := soCopiaSeguridad
  else
    Result := soPreciosMedios;
end;

function TextoPlanServicios(
  AJson: TJSONObject;
  const ANombre: string): string;
var
  oValor: TJSONValue;
begin
  Result := '';
  if Assigned(AJson) then
  begin
    oValor := AJson.GetValue(ANombre);
    if Assigned(oValor) and not (oValor is TJSONNull) then
      Result := oValor.Value;
  end;
end;

function EnteroPlanServicios(
  AJson: TJSONObject;
  const ANombre: string): Integer;
begin
  Result := StrToIntDef(TextoPlanServicios(AJson, ANombre), 0);
end;

function GuardarPlanServiciosOffLine(
  const ARutaPlan: string;
  const APlan: TPlanServiciosOffLine;
  const ANombreClave: string;
  out AError: string): Boolean;
var
  iIndice: Integer;
  oElemento: TJSONObject;
  oLista: TJSONArray;
  oPlan: TJSONObject;
begin
  Result := False;
  AError := '';
  oPlan := TJSONObject.Create;
  try
    try
      oPlan.AddPair('perfil', APlan.Entorno.PerfilIni);
      oPlan.AddPair('usuario_tarea', APlan.Credencial.Usuario);
      oPlan.AddPair('clave_en', ANombreClave);
      oLista := TJSONArray.Create;
      for iIndice := Low(APlan.Operaciones) to
                     High(APlan.Operaciones) do
      begin
        oElemento := TJSONObject.Create;
        oElemento.AddPair(
          'servicio',
          TextoServicioPlan(
            APlan.Operaciones[iIndice].Configuracion.Servicio));
        oElemento.AddPair(
          'instalar',
          TJSONBool.Create(APlan.Operaciones[iIndice].Instalar));
        oElemento.AddPair(
          'hora',
          IntToStr(APlan.Operaciones[iIndice].Configuracion.Hora));
        oElemento.AddPair(
          'minuto',
          IntToStr(APlan.Operaciones[iIndice].Configuracion.Minuto));
        oElemento.AddPair(
          'carpeta',
          APlan.Operaciones[iIndice].Configuracion.Carpeta);
        oElemento.AddPair(
          'nombre',
          APlan.Operaciones[iIndice].Configuracion.NombreFichero);
        oLista.AddElement(oElemento);
      end;
      oPlan.AddPair('operaciones', oLista);
      TFile.WriteAllText(ARutaPlan, oPlan.ToJSON, TEncoding.UTF8);
      Result := True;
    except
      on E: Exception do
        AError := E.Message;
    end;
  finally
    oPlan.Free;
  end;
end;

// El plan vive en el temporal del usuario, asi que la instancia elevada
// no se fia de el: el ejecutable es siempre el suyo propio y los
// argumentos se reconstruyen a partir del servicio y del perfil.
function CargarPlanServiciosOffLine(
  const ARutaPlan: string;
  out APlan: TPlanServiciosOffLine;
  out AError: string): Boolean;
var
  Configuracion: TConfiguracionServicioOffLine;
  iIndice: Integer;
  oElemento: TJSONObject;
  oJson: TJSONValue;
  oLista: TJSONValue;
  oPlan: TJSONObject;
  sNombreClave: string;
begin
  Result := False;
  AError := '';
  APlan := Default(TPlanServiciosOffLine);
  try
    oJson := TJSONObject.ParseJSONValue(
      TFile.ReadAllText(ARutaPlan, TEncoding.UTF8));
    try
      if not (oJson is TJSONObject) then
        AError := SErrorPlanServiciosOffLineNoValido
      else
      begin
        oPlan := TJSONObject(oJson);
        APlan.Entorno.RutaEjecutable := ExpandFileName(ParamStr(0));
        APlan.Entorno.PerfilIni := TextoPlanServicios(oPlan, 'perfil');
        APlan.Credencial.Usuario := TextoPlanServicios(
          oPlan,
          'usuario_tarea');
        // El plan solo dice donde esta la contrasena. Sin ella se
        // registra en modo S4U.
        sNombreClave := TextoPlanServicios(oPlan, 'clave_en');
        if sNombreClave <> '' then
          APlan.Credencial.Contrasena := TClaveCompartida.Leer(
            sNombreClave);
        oLista := oPlan.GetValue('operaciones');
        if oLista is TJSONArray then
        begin
          for iIndice := 0 to TJSONArray(oLista).Count - 1 do
          begin
            oElemento := TJSONArray(oLista).Items[iIndice] as
              TJSONObject;
            Configuracion := Default(TConfiguracionServicioOffLine);
            Configuracion.Servicio := ServicioPlanDesdeTexto(
              TextoPlanServicios(oElemento, 'servicio'));
            Configuracion.Hora := EnteroPlanServicios(
              oElemento,
              'hora');
            Configuracion.Minuto := EnteroPlanServicios(
              oElemento,
              'minuto');
            Configuracion.Carpeta := TextoPlanServicios(
              oElemento,
              'carpeta');
            Configuracion.NombreFichero := TextoPlanServicios(
              oElemento,
              'nombre');
            AnadirOperacionServiciosOffLine(
              APlan,
              SameText(
                TextoPlanServicios(oElemento, 'instalar'),
                'true'),
              Configuracion);
          end;
        end;
        Result := (APlan.Credencial.Usuario <> '') and
                  (Length(APlan.Operaciones) > 0) and
                  EsPerfilServiciosOffLineValido(APlan.Entorno.PerfilIni);
        if not Result then
          AError := SErrorPlanServiciosOffLineNoValido;
      end;
    finally
      oJson.Free;
    end;
  except
    on E: Exception do
      AError := E.Message;
  end;
end;

procedure GuardarResultadoPlanServiciosOffLine(
  const ARutaPlan: string;
  AOk: Boolean;
  const AMensajes: TArray<string>;
  const AError: string);
var
  iIndice: Integer;
  oLista: TJSONArray;
  oResultado: TJSONObject;
begin
  oResultado := TJSONObject.Create;
  try
    try
      oResultado.AddPair('ok', TJSONBool.Create(AOk));
      oResultado.AddPair('error', AError);
      oLista := TJSONArray.Create;
      for iIndice := Low(AMensajes) to High(AMensajes) do
        oLista.Add(AMensajes[iIndice]);
      oResultado.AddPair('mensajes', oLista);
      TFile.WriteAllText(
        RutaResultadoPlanServicios(ARutaPlan),
        oResultado.ToJSON,
        TEncoding.UTF8);
    except
      on E: Exception do
        OutputDebugString(PChar(E.Message));
    end;
  finally
    oResultado.Free;
  end;
end;

function LeerResultadoPlanServiciosOffLine(
  const ARutaPlan: string;
  out AMensajes: TArray<string>;
  out AError: string): Boolean;
var
  iIndice: Integer;
  oJson: TJSONValue;
  oLista: TJSONValue;
  oResultado: TJSONObject;
begin
  Result := False;
  AError := '';
  AMensajes := nil;
  if not TFile.Exists(RutaResultadoPlanServicios(ARutaPlan)) then
    AError := SErrorElevacionServiciosOffLineSinRespuesta
  else
  begin
    try
      oJson := TJSONObject.ParseJSONValue(
        TFile.ReadAllText(
          RutaResultadoPlanServicios(ARutaPlan),
          TEncoding.UTF8));
      try
        if not (oJson is TJSONObject) then
          AError := SErrorElevacionServiciosOffLineSinRespuesta
        else
        begin
          oResultado := TJSONObject(oJson);
          Result := oResultado.GetValue('ok') is TJSONTrue;
          AError := TextoPlanServicios(oResultado, 'error');
          oLista := oResultado.GetValue('mensajes');
          if oLista is TJSONArray then
          begin
            for iIndice := 0 to TJSONArray(oLista).Count - 1 do
            begin
              AnadirMensaje(
                AMensajes,
                TJSONArray(oLista).Items[iIndice].Value);
            end;
          end;
        end;
      finally
        oJson.Free;
      end;
    except
      on E: Exception do
        AError := E.Message;
    end;
  end;
end;

function LanzarInstanciaElevadaServicios(
  const ARutaPlan: string;
  out AError: string): TRespuestaPermisoServicios;
var
  iCodigo: DWORD;
  Informacion: TShellExecuteInfo;
  sParametros: string;
  sRutaActual: string;
begin
  Result := rpsError;
  AError := '';
  sRutaActual := ExpandFileName(ParamStr(0));
  sParametros := '/' + CONMUTADOR_SERVICIOS_OFF_LINE + '="' +
    ARutaPlan + '"';
  ZeroMemory(@Informacion, SizeOf(Informacion));
  Informacion.cbSize := SizeOf(Informacion);
  Informacion.fMask := SEE_MASK_NOCLOSEPROCESS;
  Informacion.lpVerb := 'runas';
  Informacion.lpFile := PChar(sRutaActual);
  Informacion.lpParameters := PChar(sParametros);
  Informacion.lpDirectory := PChar(ExtractFilePath(sRutaActual));
  Informacion.nShow := SW_SHOWNORMAL;
  if not ShellExecuteEx(@Informacion) then
  begin
    if GetLastError = ERROR_CANCELLED then
    begin
      Result := rpsRechazado;
      AError := SErrorElevacionServiciosOffLineRechazada;
    end
    else
      AError := SysErrorMessage(GetLastError);
  end
  else
  begin
    WaitForSingleObject(Informacion.hProcess, INFINITE);
    if GetExitCodeProcess(Informacion.hProcess, iCodigo) then
      Result := rpsConcedido
    else
      AError := SysErrorMessage(GetLastError);
    CloseHandle(Informacion.hProcess);
  end;
end;

function EjecutarPlanServiciosOffLineElevado(
  const APlan: TPlanServiciosOffLine;
  const ALanzador: TLanzadorPlanServicios;
  out ARespuesta: TRespuestaPermisoServicios;
  out AMensajes: TArray<string>;
  out AError: string): Boolean;
var
  oClave: TClaveCompartida;
  sNombreClave: string;
  sPlan: string;
begin
  Result := False;
  ARespuesta := rpsError;
  AMensajes := nil;
  sPlan := RutaTemporalPlanServicios;
  oClave := nil;
  try
    try
      sNombreClave := '';
      if APlan.Credencial.Contrasena <> '' then
      begin
        oClave := TClaveCompartida.Create(APlan.Credencial.Contrasena);
        sNombreClave := oClave.Nombre;
      end;
      if GuardarPlanServiciosOffLine(
           sPlan,
           APlan,
           sNombreClave,
           AError) then
        ARespuesta := ALanzador(sPlan, AError);
      if ARespuesta = rpsConcedido then
        Result := LeerResultadoPlanServiciosOffLine(
          sPlan,
          AMensajes,
          AError);
    except
      on E: Exception do
        AError := E.Message;
    end;
  finally
    oClave.Free;
  end;
  if TFile.Exists(sPlan) then
    DeleteFile(PChar(sPlan));
  if TFile.Exists(RutaResultadoPlanServicios(sPlan)) then
    DeleteFile(PChar(RutaResultadoPlanServicios(sPlan)));
end;

// FZ-ISSUE-2562: sin contraseña, a una cuenta que no es administradora no
// se le puede instalar nada: el permiso lo daría otra cuenta, y a esa
// Windows no le deja programar sin contraseña tareas de la primera. Se
// dice sin pedirlo. Quitar sí se puede: queda en APedido.
function ApartarInstalacionesSinContrasena(
  const APlan: TPlanServiciosOffLine;
  out APedido: TPlanServiciosOffLine;
  var AMensajes: TArray<string>): Boolean;
var
  rOperacion: TOperacionServicioOffLine;
begin
  Result := True;
  APedido := APlan;
  if APlan.Entorno.CuentaNoAdministradora then
  begin
    APedido.Operaciones := nil;
    for rOperacion in APlan.Operaciones do
    begin
      if rOperacion.Instalar then
      begin
        Result := False;
        AnadirMensaje(AMensajes, Format(
          SAvisoServicioOffLinePideContrasena,
          [NombreTareaServicioOffLine(
             rOperacion.Configuracion.Servicio),
           APlan.Credencial.Usuario]));
      end
      else
      begin
        AnadirOperacionServiciosOffLine(
          APedido,
          rOperacion.Instalar,
          rOperacion.Configuracion);
      end;
    end;
  end;
end;

function PlanContiene(const APlan: TPlanServiciosOffLine;
  AInstalar: Boolean): Boolean;
var
  rOperacion: TOperacionServicioOffLine;
begin
  Result := False;
  for rOperacion in APlan.Operaciones do
    Result := Result or (rOperacion.Instalar = AInstalar);
end;

function MensajeErrorPlanServiciosOffLine(
  const APlan: TPlanServiciosOffLine;
  const AError: string): string;
var
  aApartados: TArray<string>;
  rPedido: TPlanServiciosOffLine;
begin
  rPedido := APlan;
  // Lo que no se llegó a pedir ya lleva su propio aviso.
  if ModoAccesoServiciosOffLine(APlan.Credencial) <> masContrasena then
    ApartarInstalacionesSinContrasena(APlan, rPedido, aApartados);
  if not PlanContiene(rPedido, False) then
    Result := Format(SErrorElevacionServiciosOffLine, [AError])
  else if PlanContiene(rPedido, True) then
    Result := Format(SErrorElevacionCambiosServiciosOffLine, [AError])
  else
    Result := Format(SErrorElevacionQuitarServiciosOffLine, [AError]);
end;

function AplicarPlanServiciosOffLineConPermiso(
  const AProgramador: IProgramadorServiciosOffLine;
  const APlan: TPlanServiciosOffLine;
  const ALanzador: TLanzadorPlanServicios;
  out AMensajes: TArray<string>;
  out AError: string): Boolean;
var
  aAvisos: TArray<string>;
  aTextos: TArray<string>;
  bElevado: Boolean;
  eRespuesta: TRespuestaPermisoServicios;
  rDenegado: TPlanServiciosOffLine;
  rPedido: TPlanServiciosOffLine;
begin
  AError := '';
  if ProcesoElevado then
    Result := AplicarPlanServiciosOffLine(AProgramador, APlan, AMensajes)
  else if ModoAccesoServiciosOffLine(APlan.Credencial) <>
          masContrasena then
  begin
    // FZ-ISSUE-2562: lo que sin contraseña no puede salir, no se pide.
    AMensajes := nil;
    Result := ApartarInstalacionesSinContrasena(
      APlan,
      rPedido,
      AMensajes);
    if Length(rPedido.Operaciones) > 0 then
    begin
      bElevado := EjecutarPlanServiciosOffLineElevado(
        rPedido,
        ALanzador,
        eRespuesta,
        aTextos,
        AError);
      Result := Result and bElevado;
      AMensajes := AMensajes + aTextos;
      // FZ-ISSUE-2596: sin el permiso queda otra salida, y hay que
      // decirla.
      if eRespuesta = rpsRechazado then
      begin
        // FZ-ISSUE-2607: el motivo de siempre habla de dejar tareas
        // preparadas, y aquí también se quitan.
        if PlanContiene(rPedido, False) then
          AError := SErrorElevacionCambiosServiciosOffLineRechazada;
        AError := Trim(AError + ' ' + Format(
          SAyudaServicioOffLineSinAcceso,
          [APlan.Credencial.Usuario]));
      end;
    end;
  end
  else
  begin
    Result := AplicarPlanSinPermiso(
      AProgramador,
      APlan,
      rDenegado,
      aAvisos,
      AMensajes);
    if Length(rDenegado.Operaciones) > 0 then
    begin
      bElevado := EjecutarPlanServiciosOffLineElevado(
        rDenegado,
        ALanzador,
        eRespuesta,
        aTextos,
        AError);
      Result := Result and bElevado;
      AMensajes := AMensajes + aTextos;
      if eRespuesta <> rpsConcedido then
        AMensajes := AMensajes + aAvisos;
      if eRespuesta = rpsRechazado then
        AError := '';
    end;
  end;
end;

// FindCmdLineSwitch solo se come el separador ':' del valor pegado,
// asi que con '/conmutador=ruta' el '=' llega dentro del valor.
function ValorConmutadorPlan(const AValor: string): string;
begin
  Result := Trim(AValor);
  if (Result <> '') and CharInSet(Result[1], ['=', ':']) then
    Delete(Result, 1, 1);
  Result := Trim(Result);
end;

function ProcesarPlanServiciosOffLine(
  const ARutaPlan: string;
  const AProgramador: IProgramadorServiciosOffLine): Boolean;
var
  aMensajes: TArray<string>;
  Plan: TPlanServiciosOffLine;
  sError: string;
begin
  aMensajes := nil;
  Result := CargarPlanServiciosOffLine(ARutaPlan, Plan, sError);
  if Result then
    Result := AplicarPlanServiciosOffLine(AProgramador, Plan, aMensajes);
  GuardarResultadoPlanServiciosOffLine(
    ARutaPlan,
    Result,
    aMensajes,
    sError);
end;

procedure ProcesarArranqueServiciosOffLineElevado;
var
  sPlan: string;
begin
  sPlan := '';
  if FindCmdLineSwitch(CONMUTADOR_SERVICIOS_OFF_LINE, sPlan, True) and
     (ValorConmutadorPlan(sPlan) <> '') then
  begin
    sPlan := ValorConmutadorPlan(sPlan);
    if ProcesarPlanServiciosOffLine(
         sPlan,
         TProgramadorServiciosOffLineWindows.Create) then
      Halt(0)
    else
      Halt(1);
  end;
end;

end.
