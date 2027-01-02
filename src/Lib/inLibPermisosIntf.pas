{******************************************************************************}
{                                                                              }
{  Módulo:       inLibPermisosIntf                                             }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       23/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Contratos y estructuras del sistema de permisos de la aplicación.         }
{******************************************************************************}
unit inLibPermisosIntf;

interface

type
  // paExigirConcesion: solo concede una regla 'S' del propio usuario o de
  // su grupo; la regla de 'Todos' y la ausencia de regla deniegan.
  TPermisoAusente = (
    paPermitir,
    paDenegar,
    paExigirConcesion
  );

  TOrigenPermiso = (
    opAdministrador,
    opUsuario,
    opGrupo,
    opTodos,
    opNoDefinido,
    opNoDisponible
  );

  TAccionPermisoMto = (
    apmConsultar,
    apmInsertar,
    apmModificar,
    apmBorrar,
    apmExcel,
    apmImprimir,
    apmEditarExcel
  );

  TIdentidadPermisos = record
    Usuario        : string;
    Grupo          : string;
    EsAdministrador: Boolean;
    class function Crear(const AUsuario, AGrupo: string;
                         AEsAdministrador: Boolean): TIdentidadPermisos;
                         static;
  end;

  TReglaPermiso = record
    Sujeto   : string;
    Codigo   : string;
    Permitido: Boolean;
    class function Crear(const ASujeto, ACodigo: string;
                         APermitido: Boolean): TReglaPermiso; static;
  end;

  TResultadoPermiso = record
    Codigo   : string;
    Permitido: Boolean;
    Origen   : TOrigenPermiso;
  end;

  IPermisosAplicacion = interface
    ['{DDB43751-6161-495F-B70F-EACE1D1735E3}']
    function GetDisponible: Boolean;
    function Evaluar(const ACodigo: string;
                     APermisoAusente: TPermisoAusente): TResultadoPermiso;
    function TienePermiso(const ACodigo: string;
                          APermisoAusente: TPermisoAusente): Boolean;
    property Disponible: Boolean read GetDisponible;
  end;

  IActualizacionPermisosAplicacion = interface
    ['{F2927E18-ED0A-43A5-80BB-747469E75404}']
    procedure Actualizar;
  end;

  TContextoAutorizacionPantalla = record
  private
    FPermisos: IPermisosAplicacion;
  public
    class function Crear(
      const APermisos: IPermisosAplicacion
    ): TContextoAutorizacionPantalla; static;
    property Permisos: IPermisosAplicacion read FPermisos;
  end;

  IProveedorPermisosAplicacion = interface
    ['{5405FD8F-CE72-47B0-B512-E520B0B8B7AB}']
    function GetPermisos: IPermisosAplicacion;
    property Permisos: IPermisosAplicacion read GetPermisos;
  end;

const
  PERMISO_ALBARAN_DEVOLVER_SIN_ORIGEN =
    'ventas.albaranes.devolverSinOrigen';
  PERMISO_ALBARAN_DEVOLVER_FUERA_PLAZO =
    'ventas.albaranes.devolverFueraPlazo';
  PERMISO_ALBARAN_DEVOLVER_EXCESO =
    'ventas.albaranes.devolverExceso';
  PERMISO_PEDIDO_COMPRA_CANCELAR_PENDIENTE =
    'compras.pedidos.cancelarPendiente';
  PERMISO_CAJA_CAMBIAR_FECHA = 'caja.cambiarFecha';
  PERMISO_CAJA_CAMBIAR_HORA = 'caja.cambiarHora';
  PERMISO_CAJA_AUTORIZAR_CONSUMO = 'caja.autorizarConsumoPreferente';
  PERMISO_CAJA_VER_COSTE = 'caja.verCoste';
  PERMISO_CAJA_ABRIR_CAJON = 'caja.abrirCajon';
  PERMISO_MENU_DISTRIBUCION_TIENDAS = 'menu.DistribucionTiendas';
  // Desbloquear una carga en transito desde la caja del origen: solo
  // el administrador o quien tenga la concesion (FZ-ISSUE-256).
  PERMISO_CAJA_TRANSITO_DESBLOQUEAR = 'caja.transito.desbloquear';
  PERMISO_ARQUEO_VER_RESUMEN = 'arqueo.verResumen';
  PERMISO_ARQUEO_VER_IMPORTES = 'arqueo.verImportes';
  PERMISO_ARTICULOS_ACTIVAR_DESACTIVAR_WEB =
    'articulos.activarDesactivarWeb';
  // Botones de Caja > Buscar / Modificar operaciones (F10). Sin regla se
  // permiten; se siembran para 'Todos' con el script 20260928.
  PERMISO_CAJA_BUSCAR_REIMPRIMIR = 'caja.buscar.reimprimir';
  PERMISO_CAJA_BUSCAR_PREVISUALIZAR = 'caja.buscar.previsualizar';
  PERMISO_CAJA_BUSCAR_EMAIL = 'caja.buscar.email';
  PERMISO_CAJA_BUSCAR_DEVOLVER_ABONAR = 'caja.buscar.devolverAbonar';
  PERMISO_CAJA_BUSCAR_RECTIFICAR = 'caja.buscar.rectificar';
  PERMISO_CAJA_BUSCAR_ANULAR_FISCAL = 'caja.buscar.anularFiscal';
  PERMISO_CAJA_BUSCAR_CONVERTIR_NORMAL = 'caja.buscar.convertirNormal';
  PERMISO_CAJA_BUSCAR_SUBSANAR = 'caja.buscar.subsanar';
  PERMISO_CAJA_BUSCAR_OTROS_DIAS = 'caja.buscar.otrosDias';

  // Pantallas de administración (FZ-ISSUE-028): un usuario que no es
  // administrador solo entra con concesión expresa a su usuario o grupo.
  PERMISOS_ADMINISTRACION: array[0..42] of string = (
    'menu.mnuEditorPaginas',
    'menu.mnuDisenadorLlamadas',
    'menu.mnuLlamadasCliente',
    'menu.mnuParmetrosdeEntorno',
    'menu.mnuCajaParam',
    'menu.Usuarios',
    'menu.Grupos',
    'menu.UsuariosPerfiles',
    'menu.Permisos',
    'menu.PermisosTabla',
    'menu.HacerCopiadeSeguridad1',
    'menu.GeneradorProcesos',
    'menu.mnuProcesosAuxiliaresBBDD',
    'menu.mnuCambioCodigoCliente',
    'menu.mnuAjusteDepositos',
    'menu.mnuBajasSinLote',
    'menu.Empresas',
    'menu.Almacenes',
    'menu.Contadores',
    'menu.IvasGrupos',
    'menu.Ivas',
    'menu.mnuListadoLibrosIva',
    'menu.mnuLibroFacturasExpedidas',
    'menu.DistribucionTiendas',
    'menu.ComprasSesiones',
    'menu.mnuCrearArtculosyunpedidoounalbarn',
    'menu.PedidosCompra',
    'menu.AlbaranesCompra',
    'menu.DevolucionesCompra',
    'menu.FacturarAlbaranes1',
    'menu.FacturasCompra',
    'menu.ComprasDirectasTerceros',
    'menu.EfectosCompra',
    'menu.RemesasCompra',
    'menu.CargarEfectos1',
    'menu.mnuListadoDocsProveedor',
    'menu.mnuListadoEfectosPago',
    'menu.FormasdePago',
    'menu.Formasdepago2',
    'menu.SesionesCambioTarifa',
    'menu.VerifactuCola',
    'menu.PrestaShopCola',
    'menu.VentasWsCola'
  );
  PERMISO_MENU_PARAMETROS_ENTORNO = 'menu.mnuParmetrosdeEntorno';
  PERMISO_MENU_PARAMETROS_CAJA = 'menu.mnuCajaParam';
  // Mantenimientos de administración: entrar (menú) no autoriza a dar de
  // alta, modificar ni borrar; cada acción exige su propia concesión.
  PANTALLAS_ADMINISTRACION: array[0..7] of string = (
    'Usuarios',
    'Grupos',
    'UsuariosPerfiles',
    'Permisos',
    'PermisosTabla',
    'GeneradorProcesos',
    'Empresas',
    'Almacenes'
  );
  // Compras: documentos cuyo contenido son costes (FZ-ISSUE-2170). Los
  // efectos y las remesas de pago siguen solo con su propio permiso.
  PANTALLAS_DOCUMENTOS_COMPRA: array[0..8] of string = (
    'ComprasSesiones',
    'mnuCrearArtculosyunpedidoounalbarn',
    'PedidosCompra',
    'AlbaranesCompra',
    'DevolucionesCompra',
    'FacturarAlbaranes1',
    'FacturasCompra',
    'ComprasDirectasTerceros',
    'mnuListadoDocsProveedor'
  );

procedure ActualizarPermisosAplicacion(const APermisos: IPermisosAplicacion);
// Relee los permisos: un administrador puede haber desactivado al usuario
// con la sesión abierta (FZ-ISSUE-2177).
function UsuarioSesionVigente(const APermisos: IPermisosAplicacion): Boolean;
function CodigoPermisoMto(const ACall: string;
                           AAccion: TAccionPermisoMto): string;
function EsPermisoAdministracion(const ACodigo: string): Boolean;
// Política de ausencia que corresponde al código: paExigirConcesion para
// las pantallas de administración y paPermitir para el resto.
function PermisoAusenteCodigo(const ACodigo: string): TPermisoAusente;
function CodigoPermisoAccionConsultoria(const APagina, AAccion: string): string;
function EsCodigoPermisoAccionConsultoria(const ACodigo: string): Boolean;
// AMenu es el código del permiso («menu.X») y ALlamada, la pantalla.
function EsDocumentoCompra(const AMenu, ALlamada: string): Boolean;
// El menú y la navegación a una ficha requieren los mismos permisos. A los
// documentos de compra solo entra quien puede ver costes.
function PuedeAccederPantalla(const APermisos: IPermisosAplicacion;
  const AMenu, ALlamada: string): Boolean;
// Abrir y guardar Parámetros del entorno; la comparten la composición que
// abre la pantalla y el propio formulario al guardar.
function PuedeAbrirParametrosAplicacion(
  const APermisos: IPermisosAplicacion): Boolean;
function PuedeAbrirParametrosCaja(
  const APermisos: IPermisosAplicacion): Boolean;
// FZ-ISSUE-1128: costes, márgenes y reconstrucción de stock. Administrador
// siempre; el resto, solo con concesión de 'caja.verCoste'.
function PuedeVerCostes(const APermisos: IPermisosAplicacion): Boolean;
function PuedeCambiarHoraCaja(const APermisos: IPermisosAplicacion): Boolean;
// FZ-ISSUE-2617: recorrer la lista de clientes desde otra pantalla exige el
// mismo permiso que la suya.
function PuedeConsultarClientes(
  const APermisos: IPermisosAplicacion): Boolean;
// FZ-ISSUE-2618: opciones que no dependen solo de su permiso.
function EsMenuReservadoAdministrador(const ACodigo: string): Boolean;
function EsMenuLimitadoPorTienda(const ACodigo: string): Boolean;
function PuedeTraspasarDesdeCaja(
  const APermisos: IPermisosAplicacion): Boolean;

implementation

uses
  System.SysUtils, System.Hash, System.StrUtils;

procedure ActualizarPermisosAplicacion(const APermisos: IPermisosAplicacion);
var
  Actualizacion: IActualizacionPermisosAplicacion;
begin
  if Supports(APermisos, IActualizacionPermisosAplicacion, Actualizacion) then
    Actualizacion.Actualizar;
end;

function UsuarioSesionVigente(const APermisos: IPermisosAplicacion): Boolean;
begin
  ActualizarPermisosAplicacion(APermisos);
  Result := Assigned(APermisos) and APermisos.Disponible;
end;

function CodigoPermisoAccionConsultoria(
  const APagina, AAccion: string): string;
begin
  Result := 'consultoria.accion.' + Copy(THashSHA2.GetHashString(
    LowerCase(APagina) + '/' + LowerCase(AAccion)), 1, 32) + '.ejecutar';
end;

function EsCodigoPermisoAccionConsultoria(const ACodigo: string): Boolean;
begin
  Result := StartsText('consultoria.accion.', ACodigo) and
    EndsText('.ejecutar', ACodigo);
end;

class function TContextoAutorizacionPantalla.Crear(
  const APermisos: IPermisosAplicacion): TContextoAutorizacionPantalla;
begin
  Result.FPermisos := APermisos;
end;

class function TIdentidadPermisos.Crear(
  const AUsuario, AGrupo: string;
  AEsAdministrador: Boolean): TIdentidadPermisos;
begin
  Result.Usuario := Trim(AUsuario);
  Result.Grupo := Trim(AGrupo);
  Result.EsAdministrador := AEsAdministrador;
end;

class function TReglaPermiso.Crear(
  const ASujeto, ACodigo: string;
  APermitido: Boolean): TReglaPermiso;
begin
  Result.Sujeto := Trim(ASujeto);
  Result.Codigo := Trim(ACodigo);
  Result.Permitido := APermitido;
end;

function CodigoPermisoMto(const ACall: string;
                           AAccion: TAccionPermisoMto): string;
const
  SUFIJOS: array[TAccionPermisoMto] of string = (
    'consultar',
    'insertar',
    'modificar',
    'borrar',
    'excel',
    'imprimir',
    'editarexcel'
  );
begin
  Result := Trim(ACall) + '.' + SUFIJOS[AAccion];
end;

function EsPermisoAdministracion(const ACodigo: string): Boolean;
const
  ACCIONES_EDICION: array[0..2] of TAccionPermisoMto = (
    apmInsertar,
    apmModificar,
    apmBorrar
  );
var
  Accion: TAccionPermisoMto;
  sCall: string;
  sCodigo: string;
begin
  Result := False;
  for sCodigo in PERMISOS_ADMINISTRACION do
    if SameText(sCodigo, Trim(ACodigo)) then
      Result := True;
  for sCall in PANTALLAS_ADMINISTRACION do
    for Accion in ACCIONES_EDICION do
      if SameText(CodigoPermisoMto(sCall, Accion), Trim(ACodigo)) then
        Result := True;
end;

// El acceso y los cambios en una página requieren concesión expresa.
function EsPermisoConsultoriaConConcesion(const ACodigo: string): Boolean;
const
  PREFIJO = 'consultoria.';
var
  sCodigo: string;
begin
  sCodigo := LowerCase(Trim(ACodigo));
  Result := (Copy(sCodigo, 1, Length(PREFIJO)) = PREFIJO) and
    ((Copy(sCodigo, Length(sCodigo) - 5, 6) = '.abrir') or
     (Copy(sCodigo, Length(sCodigo) - 6, 7) = '.editar') or
     (Copy(sCodigo, Length(sCodigo) - 8, 9) = '.insertar') or
     (Copy(sCodigo, Length(sCodigo) - 6, 7) = '.borrar'));
end;

function PermisoAusenteCodigo(const ACodigo: string): TPermisoAusente;
begin
  if EsPermisoAdministracion(ACodigo) or
     EsPermisoConsultoriaConConcesion(ACodigo) or
     EsCodigoPermisoAccionConsultoria(ACodigo) or
     SameText(ACodigo, PERMISO_ALBARAN_DEVOLVER_SIN_ORIGEN) or
     SameText(ACodigo, PERMISO_ALBARAN_DEVOLVER_FUERA_PLAZO) or
     SameText(ACodigo, PERMISO_ALBARAN_DEVOLVER_EXCESO) or
     SameText(ACodigo, PERMISO_PEDIDO_COMPRA_CANCELAR_PENDIENTE) then
    Result := paExigirConcesion
  else if SameText(ACodigo, PERMISO_CAJA_VER_COSTE) or
    SameText(ACodigo, PERMISO_CAJA_CAMBIAR_HORA) or
    SameText(ACodigo, PERMISO_CAJA_AUTORIZAR_CONSUMO) or
    EndsText(CodigoPermisoMto('', apmEditarExcel), Trim(ACodigo)) then
    Result := paDenegar
  else
    Result := paPermitir;
end;

function EsDocumentoCompra(const AMenu, ALlamada: string): Boolean;
var
  Pantalla: string;
begin
  Result := False;
  for Pantalla in PANTALLAS_DOCUMENTOS_COMPRA do
    if SameText(AMenu, 'menu.' + Pantalla) or
       SameText(ALlamada, Pantalla) then
      Result := True;
end;

function PuedeAccederPantalla(const APermisos: IPermisosAplicacion;
  const AMenu, ALlamada: string): Boolean;
var
  Consulta: string;
begin
  Result := Assigned(APermisos);
  if Result and (AMenu <> '') then
    Result := APermisos.TienePermiso(AMenu, PermisoAusenteCodigo(AMenu));
  if Result and (ALlamada <> '') then
  begin
    Consulta := CodigoPermisoMto(ALlamada, apmConsultar);
    Result := APermisos.TienePermiso(Consulta, PermisoAusenteCodigo(Consulta));
  end;
  if Result and EsDocumentoCompra(AMenu, ALlamada) then
    Result := PuedeVerCostes(APermisos);
end;

function PuedeAbrirParametrosAplicacion(
  const APermisos: IPermisosAplicacion): Boolean;
begin
  Result := Assigned(APermisos) and
            APermisos.TienePermiso(
              PERMISO_MENU_PARAMETROS_ENTORNO,
              paExigirConcesion);
end;

function PuedeAbrirParametrosCaja(
  const APermisos: IPermisosAplicacion): Boolean;
begin
  Result := Assigned(APermisos) and APermisos.TienePermiso(
    PERMISO_MENU_PARAMETROS_CAJA, paExigirConcesion);
end;

function PuedeVerCostes(const APermisos: IPermisosAplicacion): Boolean;
begin
  Result := Assigned(APermisos) and
            APermisos.TienePermiso(PERMISO_CAJA_VER_COSTE, paDenegar);
end;

function PuedeCambiarHoraCaja(const APermisos: IPermisosAplicacion): Boolean;
begin
  Result := Assigned(APermisos) and APermisos.TienePermiso(
    PERMISO_CAJA_CAMBIAR_HORA, PermisoAusenteCodigo(PERMISO_CAJA_CAMBIAR_HORA));
end;

function PuedeConsultarClientes(
  const APermisos: IPermisosAplicacion): Boolean;
var
  Codigo: string;
begin
  Codigo := CodigoPermisoMto('Clientes', apmConsultar);
  Result := Assigned(APermisos) and
    APermisos.TienePermiso(Codigo, PermisoAusenteCodigo(Codigo));
end;

function EsMenuReservadoAdministrador(const ACodigo: string): Boolean;
begin
  Result := SameText(ACodigo, 'menu.mnuInformesPersonalizadosTickets');
end;

function EsMenuLimitadoPorTienda(const ACodigo: string): Boolean;
begin
  Result := SameText(ACodigo, 'menu.FacturasProforma') or
    SameText(ACodigo, 'menu.mnuFacturasProforma');
end;

function PuedeTraspasarDesdeCaja(
  const APermisos: IPermisosAplicacion): Boolean;
begin
  Result := Assigned(APermisos) and APermisos.TienePermiso(
    PERMISO_MENU_DISTRIBUCION_TIENDAS, paExigirConcesion);
end;

end.
