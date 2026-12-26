{******************************************************************************}
{                                                                              }
{  Módulo:       inLibShowMto                                                  }
{    Tipo:       Librería                                                      }
{ Versión:       2.0.0                                                         }
{   Fecha:       27/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Apertura genérica de formularios de mantenimiento. Resuelve las clases  }
{    por el registro de pantallas (inLibRegistroPantallas) y habla con el     }
{    anfitrión y con los mantenimientos a través de interfaces: esta         }
{    unidad ya no conoce TfrmMtoPrincipal ni TfrmMtoGen.                      }
{******************************************************************************}
unit inLibShowMto;

interface

uses
  Classes, Forms, Menus, Controls, Data.DB, System.SysUtils,
  Vcl.Dialogs, cxPC, inLibUnitForm, inLibFormManager,
  inLibDestinoFacturaPersistenciaIntf, inLibPermisosIntf;

type
  // Lo que ShowMto necesita del formulario principal. TfrmMtoPrincipal
  // lo implementa; así esta librería no depende de la unidad inMto*.
  IAnfitrionPantallas = interface
    ['{3C56E82E-C2DB-418B-8850-5F548E7C9114}']
    // Gestor de ventanas embebidas (lo crea si aún no existe).
    function GestorVentanas: TEmbeddedFormManager;
    // Registro de pantallas cargado de fza_winforms.
    function RegistroPantallas: TfzaWinF;
    // Crea la pantalla con el contexto explícito que decida la composición.
    function CrearPantalla(AClase: TFormClass): TForm;
    // Restaurar la ventana principal y minimizar el menú de caja.
    procedure PrepararAperturaPantalla;
  end;

  IAnfitrionPantallasConsultoria = interface
    ['{485F28D6-436C-41D4-A7F8-8FBA28C4E711}']
    function AbrirPantallaConsultoria(const ACall, AClave: string): TForm;
  end;

  // Para validar el destino antes de cerrar una consulta modal.
  function ComprobarAccesoMto(AOwner: TComponent;
    const ACall: string): Boolean;
  procedure ShowMto(AOwner: TComponent;
                    ACall:String;
                    ABusq:string = '';
                    const AAlAbrir: TProc<TForm> = nil;
                    ASincrono: Boolean = False);
  function CodigoMtoDataSet(ADataSet: TDataSet;
    const ACampoCodigo: string): string;
  function ClaveMtoDataSet(ADataSet: TDataSet;
    const ACampoSerie, ACampoNumero: string): string;
  procedure ShowMtoCodigoDataSet(AOwner: TComponent;
    const ACall: string; ADataSet: TDataSet;
    const ACampoCodigo: string);
  procedure ShowMtoDocumentoDataSet(AOwner: TComponent;
    const ACall: string; ADataSet: TDataSet;
    const ACampoSerie, ACampoNumero: string;
    const AMensajeVacio: string = '');
  function ResolverCallFactura(
    const AResolutor: IResolutorDestinoFactura;
    const ANumero, ASerie: string): string;
  // Abre la factura de la fila activa. Si no hay ninguna, lo dice.
  // AFilasVisibles: las que deja ver el filtro de la rejilla, que no toca
  // la tabla (FZ-ISSUE-2624).
  procedure AbrirFacturaDataSet(AOwner: TComponent;
    const AResolutor: IResolutorDestinoFactura; ADataSet: TDataSet;
    const ACampoSerie, ACampoNumero: string; AFilasVisibles: Integer);
  // Crea el data module de la pantalla desde el registro de clases. El
  // cableado con el form (FCurrentForm, dsTablaG, SQL de perfil) vive
  // ahora en TfrmMtoGen.CrearTablaPrincipal.
  function CrearDataModule(const ADataUnit: string;
                           AOwner: TComponent): TDataModule;

implementation

uses
  inLibMensajesVcl,
  inLibAnfitrionMtoIntf,
  inLibMsgComun,
  inLibMsgConfiguracion,
  inLibErroresBBDD,
      inLibLogIntf,
      inLibRegistroPantallas,
      inLibVentanaEmbebidaIntf;

function CodigoMtoDataSet(ADataSet: TDataSet;
  const ACampoCodigo: string): string;
begin
  Result := '';
  if Assigned(ADataSet) and ADataSet.Active and
     (not ADataSet.IsEmpty) then
    Result := Trim(ADataSet.FieldByName(ACampoCodigo).AsString);
end;

function ClaveMtoDataSet(ADataSet: TDataSet;
  const ACampoSerie, ACampoNumero: string): string;
var
  sNumero: string;
  sSerie: string;
begin
  Result := '';
  sSerie := CodigoMtoDataSet(ADataSet, ACampoSerie);
  sNumero := CodigoMtoDataSet(ADataSet, ACampoNumero);
  if (sSerie <> '') and (sNumero <> '') then
    Result := sSerie + ',' + sNumero;
end;

procedure ShowMtoCodigoDataSet(AOwner: TComponent;
  const ACall: string; ADataSet: TDataSet;
  const ACampoCodigo: string);
begin
  ShowMto(AOwner, ACall,
    CodigoMtoDataSet(ADataSet, ACampoCodigo));
end;

procedure ShowMtoDocumentoDataSet(AOwner: TComponent;
  const ACall: string; ADataSet: TDataSet;
  const ACampoSerie, ACampoNumero: string;
  const AMensajeVacio: string);
var
  sClave: string;
begin
  sClave := ClaveMtoDataSet(
    ADataSet, ACampoSerie, ACampoNumero);
  if sClave <> '' then
    ShowMto(AOwner, ACall, sClave)
  else if AMensajeVacio <> '' then
    ShowMessage_fza(AMensajeVacio);
end;

// Numero de instancia (2..N) de la pantalla ACall que hay en la
// pestania activa; 0 si la pestania activa no es de esta pantalla. Se
// usa para rotar el foco entre las instancias abiertas con Ctrl+K.
function NumInstanciaActiva(AGestor: TEmbeddedFormManager;
                            const ACall: string): Integer;
var
  oForm: TForm;
  sClaveAct, sPrefijo: string;
begin
  Result := 0;
  oForm := AGestor.FormActivo;
  if oForm <> nil then
  begin
    sClaveAct := AGestor.ClaveDeForm(oForm);
    sPrefijo := ACall + '#';
    if Copy(sClaveAct, 1, Length(sPrefijo)) = sPrefijo then
      Result := StrToIntDef(
        Copy(sClaveAct, Length(sPrefijo) + 1, Length(sClaveAct)), 0);
  end;
end;

resourcestring
  SErrorAnfitrionPantallasNoDisponible =
    'El propietario no proporciona el servicio de apertura de ' +
    'pantallas (IAnfitrionPantallas).';
  SErrorMantenimientoEmbebidoNoDisponible =
    'La pantalla registrada no implementa IMantenimientoEmbebido.';

// Descubre el anfitrion o falla ruidosamente (PLAN_SOLID Fase 4):
// abrir una pantalla sin anfitrion era antes un no-op silencioso.
function ExigirAnfitrionPantallas(
  AOwner: TComponent): IAnfitrionPantallas;
begin
  if not Supports(AOwner, IAnfitrionPantallas, Result) then
    raise EServicioNoDisponible.Create(
      SErrorAnfitrionPantallasNoDisponible);
end;

function ExigirRegistroLog(AOwner: TComponent): IRegistroLog;
var
  Proveedor: IProveedorRegistroLog;
begin
  if not Supports(AOwner, IProveedorRegistroLog, Proveedor) then
    raise EServicioNoDisponible.Create(
      STextoElPropietarioNoProporcionaIregistrologComun);
  Result := Proveedor.RegistroLog;
end;

type
  TContextoAperturaPantalla = record
    Anfitrion: IAnfitrionPantallas;
    Gestor: TEmbeddedFormManager;
    Pantalla: TfzaForm;
    RegistroLog: IRegistroLog;
    Busqueda: string;
  end;

  TDestinoAperturaPantalla = record
    Formulario: TForm;
    Clave: string;
    Titulo: string;
    Rol: TRolAperturaMantenimiento;
  end;

// En los documentos de compra puede faltar solo el permiso de ver costes:
// el aviso lo dice, porque el del menú puede estar concedido.
procedure AvisarPantallaDenegada(
  const AContexto: TContextoAperturaPantalla);
var
  Aviso: string;
  Proveedor: IProveedorPermisosAplicacion;
begin
  Aviso := SErrorPermisoAbrirPantalla;
  if EsDocumentoCompra(AContexto.Pantalla.PermisoMenu,
       AContexto.Pantalla.Call) and
     Supports(AContexto.Anfitrion, IProveedorPermisosAplicacion,
       Proveedor) and
     not PuedeVerCostes(Proveedor.Permisos) then
    Aviso := SErrorPermisoCostesAbrirPantalla;
  ShowMessageFmt_fza(Aviso, [AContexto.Pantalla.Caption]);
end;

function ResolverPantallaAccesible(
  const AContexto: TContextoAperturaPantalla;
  const ACall: string): Boolean;
var
  Proveedor: IProveedorPermisosAplicacion;
  Permisos: IPermisosAplicacion;
  Codigo: string;
begin
  Result := Assigned(AContexto.Pantalla);
  if not Result then
    ShowMessageFmt_fza(SResWinFNotFnd, [ACall])
  else if Assigned(AContexto.Pantalla.mnMenuItem) and
          (not AContexto.Pantalla.mnMenuItem.Visible) then
  begin
    AContexto.RegistroLog.RegistrarAviso(
      'Intento de acceso a menú oculto: ' + ACall);
    AvisarPantallaDenegada(AContexto);
    Result := False;
  end
  else if Assigned(AContexto.Pantalla.mnMenuItem) and
          (not AContexto.Pantalla.mnMenuItem.Enabled) then
  begin
    // Los atajos pueden abrir pantallas sin pasar por el menú.
    AContexto.RegistroLog.RegistrarAviso(
      'Intento de acceso a menú desactivado: ' + ACall);
    AvisarPantallaDenegada(AContexto);
    Result := False;
  end
  else if Supports(AContexto.Anfitrion, IProveedorPermisosAplicacion,
    Proveedor) then
  begin
    Permisos := Proveedor.Permisos;
    ActualizarPermisosAplicacion(Permisos);
    Codigo := AContexto.Pantalla.PermisoMenu;
    if Codigo = '' then
      Codigo := 'menu.' + AContexto.Pantalla.Call;
    Result := PuedeAccederPantalla(Permisos, Codigo,
      AContexto.Pantalla.Call);
    if not Result then
      AvisarPantallaDenegada(AContexto);
  end;
end;

function PrepararAccesoMto(AOwner: TComponent; const ACall: string;
  out AContexto: TContextoAperturaPantalla): Boolean;
begin
  AContexto.Anfitrion := ExigirAnfitrionPantallas(AOwner);
  AContexto.RegistroLog := ExigirRegistroLog(AOwner);
  AContexto.Pantalla :=
    AContexto.Anfitrion.RegistroPantallas.GetElement(ACall);
  Result := ResolverPantallaAccesible(AContexto, ACall);
end;

function ComprobarAccesoMto(AOwner: TComponent;
  const ACall: string): Boolean;
var
  Contexto: TContextoAperturaPantalla;
begin
  Result := PrepararAccesoMto(AOwner, ACall, Contexto);
end;

function CalcularNumeroInstancia(
  const AContexto: TContextoAperturaPantalla): Integer;
var
  iActiva: Integer;
  iHueco: Integer;
  iInstancia: Integer;
  iPrimera: Integer;
  iSiguiente: Integer;
begin
  iActiva := NumInstanciaActiva(
    AContexto.Gestor, AContexto.Pantalla.Call);
  iPrimera := 0;
  iSiguiente := 0;
  iHueco := 0;
  for iInstancia := 2 to AContexto.Pantalla.NumVentanas do
  begin
    if Assigned(AContexto.Gestor.FormPorClave(
      AContexto.Pantalla.Call + '#' + IntToStr(iInstancia))) then
    begin
      if iPrimera = 0 then
        iPrimera := iInstancia;
      if (iSiguiente = 0) and (iInstancia > iActiva) then
        iSiguiente := iInstancia;
    end
    else if iHueco = 0 then
      iHueco := iInstancia;
  end;
  if iPrimera = 0 then
    Result := 2
  else if iActiva = 0 then
    Result := iPrimera
  else if iSiguiente > 0 then
    Result := iSiguiente
  else if iHueco > 0 then
    Result := iHueco
  else
    Result := iPrimera;
end;

function ResolverDestinoApertura(
  const AContexto: TContextoAperturaPantalla):
  TDestinoAperturaPantalla;
var
  iInstancia: Integer;
begin
  Result.Formulario := nil;
  Result.Clave := AContexto.Pantalla.Call;
  Result.Titulo := StripHotkey(AContexto.Pantalla.Caption);
  iInstancia := 0;
  if AContexto.Pantalla.NumVentanas > 1 then
  begin
    if AContexto.Busqueda <> '' then
      iInstancia := 1
    else
      iInstancia := CalcularNumeroInstancia(AContexto);
    Result.Clave := AContexto.Pantalla.Call + '#' +
      IntToStr(iInstancia);
    // La instancia 1 se reserva para las búsquedas internas.
    if iInstancia > 2 then
      Result.Titulo := Result.Titulo + ' ' +
        IntToStr(iInstancia - 1);
  end;
  Result.Rol := RolAperturaMantenimiento(
    AContexto.Busqueda <> '', iInstancia);
  Result.Formulario := AContexto.Gestor.FormPorClave(Result.Clave);
end;

function PrepararModoBusqueda(
  const AContexto: TContextoAperturaPantalla;
  const ADestino: TDestinoAperturaPantalla;
  const AMantenimiento: IMantenimientoEmbebido): Boolean;
begin
  Result := False;
  if AContexto.Busqueda <> '' then
  begin
    if (AContexto.Pantalla.NumVentanas > 1) and
       (ADestino.Clave = AContexto.Pantalla.Call + '#1') then
      AMantenimiento.ActivarModoBusqueda(True)
    else
    begin
      AMantenimiento.ActivarModoBusqueda(False);
      Result := True;
    end;
  end;
end;

// Icono de la pestania: el del item de menu que abre la pantalla. Su
// ImageIndex apunta a la coleccion de iconos del principal, la misma
// que replica la lista de imagenes del marco de pestanias (ver
// TfrmMtoPrincipal.FormCreate). -1 si no hay item o no tiene icono.
function IconoPestanaPantalla(const APantalla: TfzaForm): Integer;
begin
  Result := -1;
  if Assigned(APantalla) and Assigned(APantalla.mnMenuItem) then
    Result := APantalla.mnMenuItem.ImageIndex;
end;

function CrearMantenimiento(
  const AContexto: TContextoAperturaPantalla;
  var ADestino: TDestinoAperturaPantalla): IMantenimientoEmbebido;
var
  bBusquedaTemporal: Boolean;
  oClaseFormulario: TFormClass;
  oGestor: TEmbeddedFormManager;
  oPantalla: TfzaForm;
  sSufijoTitulo: string;
begin
  Result := nil;
  oClaseFormulario := ClasePantalla(AContexto.Pantalla.UnitForm);
  if not Assigned(oClaseFormulario) then
  begin
    AContexto.RegistroLog.RegistrarError(
      'Pantalla sin clase registrada: ' + AContexto.Pantalla.UnitForm);
    ShowMessageFmt_fza(SClassRttiNotFnd, [AContexto.Pantalla.UnitForm]);
  end
  else
  begin
    try
      ADestino.Formulario :=
        AContexto.Anfitrion.CrearPantalla(oClaseFormulario);
    except
      on E: EConexionMantenimientoBBDD do
      begin
        AContexto.RegistroLog.RegistrarAviso(
          'No se pudo abrir ' + ADestino.Titulo + ': ' + E.Message);
        if E.LimiteConexiones then
          ShowMessageFmt_fza(SErrorAbrirPantallaLimiteConexiones,
            [ADestino.Titulo])
        else
          ShowMessageFmt_fza(SErrorAbrirPantallaConexion,
            [ADestino.Titulo, E.Message]);
      end;
    end;
    if Assigned(ADestino.Formulario) then
    begin
      try
        Result := ADestino.Formulario as IMantenimientoEmbebido;
      except
        FreeAndNil(ADestino.Formulario);
        raise EServicioNoDisponible.Create(
          SErrorMantenimientoEmbebidoNoDisponible);
      end;
      ADestino.Formulario.Hide;
      bBusquedaTemporal := PrepararModoBusqueda(
        AContexto, ADestino, Result);
      try
        oGestor := AContexto.Gestor;
        oPantalla := AContexto.Pantalla;
        sSufijoTitulo := Copy(ADestino.Titulo,
          Length(StripHotkey(oPantalla.Caption)) + 1, MaxInt);
        AContexto.Gestor.EmbedForm(
          ADestino.Formulario, Result, ADestino.Titulo,
          ADestino.Clave, True,
          IconoPestanaPantalla(AContexto.Pantalla),
          function: string
          begin
            Result := StripHotkey(oPantalla.Caption);
            // El número solo distingue ventanas abiertas a la vez.
            if oGestor.InstanciasAbiertas(oPantalla.Call) > 1 then
              Result := Result + sSufijoTitulo;
          end);
        if sSufijoTitulo = '' then
          oGestor.ActualizarTitulos(oPantalla.Call);
        if Assigned(AContexto.Pantalla.mnMenuItem) then
          AContexto.Gestor.AsignarRecursoIcono(ADestino.Formulario,
            AContexto.Pantalla.mnMenuItem.Name);
      finally
        if bBusquedaTemporal then
          Result.DesactivarModoBusqueda;
      end;
      AContexto.RegistroLog.RegistrarInformacion(
        'Pantalla abierta: ' + AContexto.Pantalla.Caption);
      end;
  end;
end;

function ActivarMantenimiento(
  const AContexto: TContextoAperturaPantalla;
  const ADestino: TDestinoAperturaPantalla): IMantenimientoEmbebido;
begin
  Result := AContexto.Gestor.MantenimientoDeForm(
    ADestino.Formulario);
  if not Assigned(Result) then
    raise EServicioNoDisponible.Create(
      SErrorMantenimientoEmbebidoNoDisponible);
  AContexto.Gestor.ActivarFormulario(ADestino.Formulario);
end;

procedure AbrirMantenimiento(
  const AContexto: TContextoAperturaPantalla;
  const ADestino: TDestinoAperturaPantalla;
  const AMantenimiento: IMantenimientoEmbebido; ASincrono: Boolean);
begin
  if Assigned(AMantenimiento) and
     AMantenimiento.PrepararPrecarga(ADestino.Rol) then
  begin
    if AContexto.Busqueda <> '' then
    begin
      AMantenimiento.PrepararBusquedaExterna(AContexto.Busqueda);
      AMantenimiento.AbrirTablaPrincipal(True);
      if not AMantenimiento.LocalizarYEnfocar(AContexto.Busqueda) then
      begin
        if AMantenimiento.ConsultaRestringida then
          ShowMessageFmt_fza(SLocateSinPermiso,
            [AContexto.Busqueda, StripHotkey(AContexto.Pantalla.Caption)])
        else
          ShowMessageFmt_fza(SLocateNotFnd,
            [AContexto.Busqueda, StripHotkey(AContexto.Pantalla.Caption)]);
      end;
    end
    else
      AMantenimiento.AbrirTablaPrincipal(ASincrono);
  end;
end;

procedure ShowMtoRegistrado(AOwner: TComponent;
                  ACall: String;
                  ABusq: string;
                  const AAlAbrir: TProc<TForm>; ASincrono: Boolean);
var
  oContexto: TContextoAperturaPantalla;
  oDestino: TDestinoAperturaPantalla;
  oMto: IMantenimientoEmbebido;
  Reapertura: IReaperturaMantenimiento;
  PuedeMostrar: Boolean;
  CursorAnterior: TCursor;
begin
  if PrepararAccesoMto(AOwner, ACall, oContexto) then
  begin
    oContexto.Gestor := oContexto.Anfitrion.GestorVentanas;
    oContexto.Busqueda := ABusq;
    oDestino := ResolverDestinoApertura(oContexto);
    PuedeMostrar := True;
    if Assigned(oDestino.Formulario) then
    begin
      if (oContexto.Busqueda = '') and
         Supports(oDestino.Formulario, IReaperturaMantenimiento, Reapertura) then
        PuedeMostrar := Reapertura.PrepararReapertura;
      if PuedeMostrar then
      begin
        oMto := ActivarMantenimiento(oContexto, oDestino);
        if oContexto.Busqueda <> '' then
          AbrirMantenimiento(oContexto, oDestino, oMto, ASincrono);
      end;
    end
    else
    begin
      CursorAnterior := Screen.Cursor;
      Screen.Cursor := crHourGlass;
      try
        oContexto.Anfitrion.PrepararAperturaPantalla;
        oMto := CrearMantenimiento(oContexto, oDestino);
        if Assigned(oDestino.Formulario) then
        begin
          oContexto.Gestor.ActivarFormulario(oDestino.Formulario);
          oDestino.Formulario.Update;
        end;
        AbrirMantenimiento(oContexto, oDestino, oMto, ASincrono);
      finally
        Screen.Cursor := CursorAnterior;
      end;
    end;
    // Sin búsqueda, una pantalla existente conserva su consulta y edición.
    if PuedeMostrar and Assigned(AAlAbrir) and Assigned(oDestino.Formulario) then
      AAlAbrir(oDestino.Formulario);
  end;
end;

procedure ShowMto(AOwner: TComponent; ACall, ABusq: string;
  const AAlAbrir: TProc<TForm>; ASincrono: Boolean);
var
  oAnfitrion: IAnfitrionPantallasConsultoria;
  oFormulario: TForm;
begin
  if EsLlamadaConsultoria(ACall) and
     Supports(AOwner, IAnfitrionPantallasConsultoria, oAnfitrion) then
  begin
    oFormulario := oAnfitrion.AbrirPantallaConsultoria(ACall, ABusq);
    if Assigned(oFormulario) and Assigned(AAlAbrir) then
      AAlAbrir(oFormulario);
  end
  else
    ShowMtoRegistrado(AOwner, ACall, ABusq, AAlAbrir, ASincrono);
end;

function CrearDataModule(const ADataUnit: string;
                         AOwner: TComponent): TDataModule;
var
  Clase: TComponentClass;
  RegistroLog: IRegistroLog;
begin
  Result := nil;
  RegistroLog := ExigirRegistroLog(AOwner);
  Clase := ClaseDataModule(ADataUnit);
  if Clase = nil then
    RegistroLog.RegistrarError(
      'Data module sin clase registrada: ' + ADataUnit)
  else
    Result := TDataModule(Clase.Create(AOwner));
end;

function ResolverCallFactura(
  const AResolutor: IResolutorDestinoFactura;
  const ANumero, ASerie: string): string;
begin
  Result := 'Facturas';
  if Assigned(AResolutor) then
    Result := AResolutor.Resolver(ANumero, ASerie);
end;

procedure AbrirFacturaDataSet(AOwner: TComponent;
  const AResolutor: IResolutorDestinoFactura; ADataSet: TDataSet;
  const ACampoSerie, ACampoNumero: string; AFilasVisibles: Integer);
var
  sNumero: string;
  sSerie: string;
begin
  sNumero := CodigoMtoDataSet(ADataSet, ACampoNumero);
  sSerie := CodigoMtoDataSet(ADataSet, ACampoSerie);
  if AFilasVisibles = 0 then
    ShowMessage_fza(SAvisoListaVaciaSinDocumento)
  else if (sNumero <> '') and (sSerie <> '') then
    ShowMto(AOwner, ResolverCallFactura(AResolutor, sNumero, sSerie),
      sNumero + ',' + sSerie)
  // FZ-ISSUE-2411: sin documento, el botón parecía no funcionar.
  else if Assigned(ADataSet) and ADataSet.Active and
          not ADataSet.IsEmpty then
    ShowMessage_fza(SAvisoFilaSinFactura)
  else
    ShowMessage_fza(SAvisoListaVaciaSinDocumento);
end;

end.
