{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoCajaInyeccionRaiz                                       }
{    Tipo:       Composición raíz                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       05/08/2026                                                    }
{                                                                              }
{  Descripción:                                                                }
{    Compone los contextos mínimos de Caja y registra sus fábricas.            }
{******************************************************************************}
unit inMtoCajaInyeccionRaiz;

interface

uses
  System.Classes, System.SysUtils, Vcl.Forms,
  Data.DB,
  Uni,
  inLibCajaVentanasIntf,
  inLibContextoSesionIntf,
  inLibPermisosIntf,
  inLibCajaPantallaInyeccion,
  inLibCajaSubsanacionIntf,
  inLibCajasDefectoPersistenciaIntf,
  inLibCajaOperacionesHistPersistenciaIntf,
  inLibCajaPagosHistPersistenciaIntf,
  inLibCajaPantallaHistoricosIntf,
  inLibPerfilesUsuarioIntf,
  inLibReimpresionOperacionCaja, inLibFTicket, inLibPreviewTicket,
  UniDataComposicionAplicacion,
  UniDataCajaPantallaComposicion;

type
  TInyeccionCajaRaiz = class
  private
    FOwnerRaiz: TComponent;
    FComposicion: TComposicionAplicacion;
    FObtenerUbicacionCaja: TFunc<TUbicacionSesion>;
    function Componer(const ANombrePantalla: string):
      TComposicionCajaPantalla;
    function CrearDependenciasInforme(
      const ACaja: TComposicionCajaPantalla
    ): TDependenciasInformeCaja;
    function CrearDependenciasTraspaso(
      const ACaja: TComposicionCajaPantalla
    ): TDependenciasTraspasoCaja;
    function CrearDependenciasReimpresion(
      const ACaja: TComposicionCajaPantalla
    ): TDependenciasReimpresionCaja;
    function PrevisualizarOriginalTicket(const ACaja: TComposicionCajaPantalla;
      ATipo: TTipoTicketTexto; const APaginaPromocion: string;
      const APreview: IPreviewTicket): Boolean;
    function CrearServicioSubsanacion(
      const APermisos: IPermisosAplicacion): IServicioSubsanacionCaja;
  public
    constructor Create(
      AOwnerRaiz: TComponent;
      AComposicion: TComposicionAplicacion;
      const AObtenerUbicacionCaja: TFunc<TUbicacionSesion>);
    procedure RegistrarFabricas;
    procedure RetirarFabricas;
    function CrearOperacion(
      AOwner: TComponent;
      const APermisos: IPermisosAplicacion): IOperacionCaja;
    function CrearConsulta(
      AOwner: TComponent;
      const APermisos: IPermisosAplicacion): IConsultaOperacionesCaja;
    function CrearTraspaso(
      AOwner: TComponent;
      const APermisos: IPermisosAplicacion): ITraspasoCaja;
    procedure MostrarHistoricoSolicitudesTraspaso(
      const ATitulo: string;
      AIconoPestana: Integer = -1);
    procedure MostrarMenu(const APermisos: IPermisosAplicacion;
      const AUbicacionInicial: TUbicacionSesion;
      ANotificarUbicacion: TNotificarUbicacionCaja);
    procedure MostrarParametros;
    procedure MostrarInformesTickets;
    procedure MostrarInformeOperacionesVenta;
    function InformePagos(ADesde, AHasta: TDateTime): TForm;
    function InformeVentas(const AEmpresa, AAlmacen: string;
      ADesde, AHasta: TDateTime): TForm;
    function CrearRepositorioCajasDefecto(
      const ANombrePantalla: string): IRepositorioCajasDefecto;
  end;

implementation

uses
  Vcl.Controls, Vcl.Menus, inMtoInformesPersonalizadosTickets,
  inLibMensajesVcl, inLibMsgConfiguracion,
  cxPC,
  inLibRegistroPantallas,
  inLibFormManager,
  inLibShowMto,
  inLibVentanaEmbebidaIntf,
  inMtoFrmBase,
  inMtoCajaOpe,
  inMtoConsultaOpe,
  inMtoTraspasoOpe,
  inMtoCajaMenu,
  inMtoCajaParam,
  inMtoCajaOperacionesHist,
  inMtoCajaPagosHist,
  inMtoCajaArqueosHist,
  inMtoTraspasoSolicitudesHist,
  inMtoDepositosCliente,
  inMtoCajaValesHist,
  inMtoUsuarios,
  inMtoModalImpOperacionesVenta, inMtoModalImpPagos,
  inMtoCajaFormatosTicket, inLibGenerarTicketBD,
  inLibTicketsCajaIntf, UniDataTicketsCajaRepositorio,
  inLibTraspasoTicket, UniDataTraspasoTicketRepositorio,
  UniDataCajaSubsanacionRepositorio, UniDataPaginasExtension,
  inLibPlantillasTicketTexto, UniDataImpresionRepositorio,
  UniDataMeteorologiaCaja, inLibMeteorologiaCajaHttp, inLibViraCashApi;

procedure NormalizarOwnerPantallaCaja(
  AOwnerSolicitado: TComponent;
  AOwnerRaiz: TComponent;
  out AOwnerCreacion: TComponent;
  out AReparentarAplicacion: Boolean);
begin
  AReparentarAplicacion := AOwnerSolicitado = Application;
  AOwnerCreacion := AOwnerSolicitado;
  if not Assigned(AOwnerCreacion) or AReparentarAplicacion then
    AOwnerCreacion := AOwnerRaiz;
end;

procedure ReparentarCajaSiProcede(
  AFormulario: TForm;
  AReparentarAplicacion: Boolean);
begin
  if AReparentarAplicacion then
  begin
    AFormulario.Owner.RemoveComponent(AFormulario);
    Application.InsertComponent(AFormulario);
  end;
end;

constructor TInyeccionCajaRaiz.Create(
  AOwnerRaiz: TComponent;
  AComposicion: TComposicionAplicacion;
  const AObtenerUbicacionCaja: TFunc<TUbicacionSesion>);
begin
  inherited Create;
  if not Assigned(AOwnerRaiz) then
    raise EArgumentNilException.Create('AOwnerRaiz');
  if not Assigned(AComposicion) then
    raise EArgumentNilException.Create('AComposicion');
  FOwnerRaiz := AOwnerRaiz;
  FComposicion := AComposicion;
  FObtenerUbicacionCaja := AObtenerUbicacionCaja;
end;

function TInyeccionCajaRaiz.Componer(
  const ANombrePantalla: string): TComposicionCajaPantalla;
begin
  Result := ComponerCajaPantalla(
    FComposicion.CrearRepositoriosArticulosPantalla(ANombrePantalla),
    FComposicion.CrearRepositoriosCajaPantalla(ANombrePantalla),
    FComposicion.CrearRepositoriosConfiguracionPantalla(ANombrePantalla),
    FComposicion.CrearRepositoriosOperacionesPantalla(ANombrePantalla),
    FComposicion.CrearRepositoriosTicketsCajaPantalla(ANombrePantalla));
end;

function TInyeccionCajaRaiz.CrearDependenciasInforme(
  const ACaja: TComposicionCajaPantalla): TDependenciasInformeCaja;
begin
  Result := Default(TDependenciasInformeCaja);
  Result.ObtenerUbicacionCaja := FObtenerUbicacionCaja;
  Result.Repositorio := ACaja.Informes.CrearRepositorioInformesCaja;
  Result.CajasDefecto := ACaja.Operaciones.CrearRepositorioCajasDefecto;
  Result.Validar;
end;

function TInyeccionCajaRaiz.CrearDependenciasReimpresion(
  const ACaja: TComposicionCajaPantalla): TDependenciasReimpresionCaja;
begin
  Result := Default(TDependenciasReimpresionCaja);
  Result.TraspasoTicket := ACaja.Tickets.CrearRepositorioTraspasoTicket;
  Result.Tickets := ACaja.Tickets.CrearRepositorioTicketsCaja;
  Result.LecturasTicket :=
    ACaja.Tickets.CrearLecturasImpresionTicketCaja;
  ValidarDependenciasReimpresionCaja(Result);
end;

function TInyeccionCajaRaiz.CrearDependenciasTraspaso(
  const ACaja: TComposicionCajaPantalla): TDependenciasTraspasoCaja;
begin
  Result := Default(TDependenciasTraspasoCaja);
  Result.Consultas := ACaja.Consultas.CrearRepositorioConsultasCaja;
  Result.Persistencia := ACaja.Operaciones.CrearRepositorioTraspasoOpe;
  Result.ValidadorArticulos :=
    ACaja.Operaciones.CrearValidadorArticulos;
  Result.AtributosArticulos :=
    ACaja.Operaciones.CrearLookupAtributosArticulos;
  Result.Ticket := ACaja.Tickets.CrearRepositorioTraspasoTicket;
  Result.Validar;
end;

function TInyeccionCajaRaiz.CrearOperacion(
  AOwner: TComponent;
  const APermisos: IPermisosAplicacion): IOperacionCaja;
var
  Caja: TComposicionCajaPantalla;
  Dependencias: TDependenciasOperacionCaja;
  Formulario: TfrmMtoOpeCaja;
begin
  Caja := Componer('frmMtoOpeCaja');
  Dependencias := Default(TDependenciasOperacionCaja);
  Dependencias.ConsultarEstadosColas := FComposicion.LeerEstadosColas;
  Dependencias.ResolverArticulos :=
    Caja.Operaciones.CrearResolverArticulos;
  Dependencias.ValidadorArticulos :=
    Caja.Operaciones.CrearValidadorArticulos;
  Dependencias.AtributosArticulos :=
    Caja.Operaciones.CrearLookupAtributosArticulos;
  Dependencias.Articulos :=
    Caja.Operaciones.CrearRepositorioArticulosCaja;
  Dependencias.TraspasoTicket :=
    Caja.Tickets.CrearRepositorioTraspasoTicket;
  Dependencias.Tickets := Caja.Tickets.CrearRepositorioTicketsCaja;
  Dependencias.FaseCobro.Persistencia :=
    Caja.Operaciones.CrearRepositorioFaseCobro;
  Dependencias.FaseCobro.Vales :=
    Caja.Informes.CrearRepositorioInformesCaja;
  Dependencias.Validar;
  Formulario := TfrmMtoOpeCaja.Create(
    AOwner,
    TContextoAutorizacionPantalla.Crear(APermisos),
    Dependencias);
  (FOwnerRaiz as IAnfitrionPantallas).GestorVentanas.
    RegistrarVentanaExterna(Formulario);
  Result := Formulario;
end;

function TInyeccionCajaRaiz.CrearServicioSubsanacion(
  const APermisos: IPermisosAplicacion): IServicioSubsanacionCaja;
var
  rDependencias: TDependenciasSubsanacionCaja;
begin
  rDependencias := Default(TDependenciasSubsanacionCaja);
  rDependencias.ParametrosApp := FComposicion.ParametrosApp;
  rDependencias.Permisos := APermisos;
  rDependencias.RegistroLog := FComposicion.RegistroLog;
  rDependencias.Usuario := FComposicion.ContextoSesion.Identidad.Usuario;
  Result := CrearServicioSubsanacionCajaUniDAC(
    FComposicion.Conexiones.ConexionPrincipal, rDependencias);
end;

function TInyeccionCajaRaiz.CrearConsulta(
  AOwner: TComponent;
  const APermisos: IPermisosAplicacion): IConsultaOperacionesCaja;
var
  Caja: TComposicionCajaPantalla;
  Dependencias: TDependenciasConsultaOperacionesCaja;
  Formulario: TfrmConsultaOpe;
begin
  Caja := Componer('frmConsultaOpe');
  Dependencias := Default(TDependenciasConsultaOperacionesCaja);
  Dependencias.Subsanacion := CrearServicioSubsanacion(APermisos);
  Dependencias.Facturas :=
    Caja.Consultas.CrearRepositorioConsultaFacturas;
  Dependencias.VentasCalendario :=
    Caja.Consultas.CrearRepositorioVentasCalendario;
  Dependencias.EmisionFiscal :=
    Caja.Consultas.CrearServicioEmisionFiscal;
  Dependencias.TraspasoTicket :=
    Caja.Tickets.CrearRepositorioTraspasoTicket;
  Dependencias.Tickets := Caja.Tickets.CrearRepositorioTicketsCaja;
  Dependencias.LecturasTicket :=
    Caja.Tickets.CrearLecturasImpresionTicketCaja;
  Dependencias.ArticulosOperacion :=
    Caja.Consultas.CrearConsultaArticulosOperacion;
  Dependencias.Validar;
  Formulario := TfrmConsultaOpe.Create(
    AOwner,
    APermisos,
    Dependencias);
  Result := Formulario;
end;

function TInyeccionCajaRaiz.CrearTraspaso(
  AOwner: TComponent;
  const APermisos: IPermisosAplicacion): ITraspasoCaja;
var
  Caja: TComposicionCajaPantalla;
  Dependencias: TDependenciasTraspasoCaja;
begin
  Caja := Componer('frmMtoOpeTraspaso');
  Dependencias := CrearDependenciasTraspaso(Caja);
  Result := TfrmMtoOpeTraspaso.Create(
    AOwner,
    APermisos,
    Dependencias);
end;

procedure TInyeccionCajaRaiz.MostrarHistoricoSolicitudesTraspaso(
  const ATitulo: string;
  AIconoPestana: Integer);
const
  CLAVE_HISTORICO = 'CajaSolicitudesTraspasoHist';
var
  Anfitrion: IAnfitrionPantallas;
  Gestor: TEmbeddedFormManager;
  Formulario: TForm;
  Mantenimiento: IMantenimientoEmbebido;
  Caja: TComposicionCajaPantalla;
begin
  Anfitrion := FOwnerRaiz as IAnfitrionPantallas;
  Anfitrion.PrepararAperturaPantalla;
  Gestor := Anfitrion.GestorVentanas;
  Formulario := Gestor.FormPorClave(CLAVE_HISTORICO);
  if Assigned(Formulario) then
  begin
    Gestor.ActivarFormulario(Formulario);
  end
  else
  begin
    Caja := Componer('frmMtoTraspasoSolicitudesHist');
    Formulario := TfrmMtoTraspasoSolicitudesHist.Create(
      FOwnerRaiz,
      FComposicion.Permisos,
      CrearDependenciasInforme(Caja),
      Caja.Tickets.CrearRepositorioTraspasoTicket);
    Mantenimiento := Formulario as IMantenimientoEmbebido;
    Formulario.Hide;
    Gestor.EmbedForm(
      Formulario,
      Mantenimiento,
      // El título sale del menú, que le pone el «&» de su atajo.
      StripHotkey(ATitulo),
      CLAVE_HISTORICO,
      True,
      AIconoPestana);
    Mantenimiento.AbrirTablaPrincipal(False);
  end;
end;

procedure TInyeccionCajaRaiz.MostrarMenu(
  const APermisos: IPermisosAplicacion;
  const AUbicacionInicial: TUbicacionSesion;
  ANotificarUbicacion: TNotificarUbicacionCaja);
var
  Caja: TComposicionCajaPantalla;
  Dependencias: TDependenciasMenuCaja;
begin
  Caja := Componer('frmMtoMenuCaja');
  Dependencias := Default(TDependenciasMenuCaja);
  Dependencias.UbicacionInicial := AUbicacionInicial;
  Dependencias.NotificarUbicacion := ANotificarUbicacion;
  Dependencias.PartesMeteorologia := CrearRepositorioMeteorologiaCaja(
    FComposicion.Conexiones.ConexionPrincipal);
  Dependencias.Meteorologia := CrearServicioMeteorologiaCajaHttp(
    TClienteViraCashApi.UrlBase(FComposicion.ParametrosApp),
    TClienteViraCashApi.Token(FComposicion.ParametrosApp));
  Dependencias.ConsultarEstadosColas := FComposicion.LeerEstadosColas;
  Dependencias.VentasCalendario :=
    Caja.Consultas.CrearRepositorioVentasCalendario;
  Dependencias.CajasDefecto :=
    Caja.Operaciones.CrearRepositorioCajasDefecto;
  Dependencias.EntradaCambio.Consultas :=
    Caja.Consultas.CrearRepositorioConsultasCaja;
  Dependencias.EntradaCambio.Persistencia :=
    Caja.Tickets.CrearRepositorioEntradaCambio;
  Dependencias.EntradaCambio.LecturasTicket :=
    Caja.Tickets.CrearLecturasImpresionTicketCaja;
  Dependencias.Gasto.Consultas :=
    Caja.Consultas.CrearRepositorioConsultasCaja;
  Dependencias.Gasto.Persistencia :=
    Caja.Tickets.CrearRepositorioGastoCaja;
  Dependencias.Gasto.LecturasTicket :=
    Caja.Tickets.CrearLecturasImpresionTicketCaja;
  Dependencias.Arqueo.Consultas :=
    Caja.Consultas.CrearRepositorioConsultasCaja;
  Dependencias.Arqueo.VentasCalendario :=
    Dependencias.VentasCalendario;
  Dependencias.Arqueo.Modal :=
    Caja.Arqueos.CrearRepositorioModalArqueo;
  Dependencias.Arqueo.Persistencia :=
    Caja.Arqueos.CrearPersistenciaArqueoCaja(
      nil,
      Assigned(FComposicion.ParametrosCaja) and
      FComposicion.ParametrosCaja.GetBool(
        'vgerEnviarVentasWS',
        False));
  Dependencias.Arqueo.Arqueo :=
    Caja.Arqueos.CrearRepositorioArqueoCaja;
  Dependencias.Arqueo.Ticket :=
    Caja.Arqueos.CrearRepositorioArqueoTicket;
  Dependencias.Arqueo.Tira :=
    Caja.Arqueos.CrearRepositorioTiraCajaTicket;
  Dependencias.Arqueo.Informes :=
    Caja.Informes.CrearRepositorioInformesCaja;
  Dependencias.Traspaso := CrearDependenciasTraspaso(Caja);
  Dependencias.Validar;
  MostrarMenuCaja(APermisos, Dependencias);
  (FOwnerRaiz as IAnfitrionPantallas).GestorVentanas.
    RegistrarVentanaExterna(BuscarMenuCaja);
end;

procedure TInyeccionCajaRaiz.MostrarParametros;
var
  Caja: TComposicionCajaPantalla;
  Dependencias: TDependenciasParametrosCaja;
  Formulario: TfrmMtoCajaParam;
begin
  if not PuedeAbrirParametrosCaja(FComposicion.Permisos) then
    ShowMessage_fza(SErrorPermisoParametrosCaja)
  else
  begin
    Caja := Componer('frmMtoCajaParam');
    Dependencias := Default(TDependenciasParametrosCaja);
    Dependencias.Edicion := FComposicion.ParametrosCajaEdicion;
    Dependencias.Persistencia :=
      Caja.Configuracion.CrearRepositorioAppParam;
    Dependencias.Validar;
    Formulario := TfrmMtoCajaParam.Create(
      FOwnerRaiz,
      TContextoAutorizacionPantalla.Crear(FComposicion.Permisos),
      Dependencias);
    try
      Formulario.ShowModal;
    finally
      Formulario.Free;
    end;
  end;
end;

function TInyeccionCajaRaiz.PrevisualizarOriginalTicket(
  const ACaja: TComposicionCajaPantalla; ATipo: TTipoTicketTexto;
  const APaginaPromocion: string; const APreview: IPreviewTicket): Boolean;
var
  rUbicacion: TUbicacionSesion;
  rOperacion: TContextoOperacionTicketCaja;
  rDependencias: TDependenciasReimpresionCaja;
  rEntorno: TEntornoReimpresionCaja;
  rReimpresion: TOperacionReimpresionCaja;
  oProveedor: IProveedorPreviewTicket;
  oOrigen: IOrigenMuestraTicketCaja;
  oCaptura: ICapturaMuestraTicketCaja;
  rMuestra: TMuestraTicketCaja;
  sSerie, sNumero: string;
begin
  rUbicacion := FComposicion.ContextoSesion.Ubicacion;
  Result := Supports(APreview, ICapturaMuestraTicketCaja, oCaptura) and
    Supports(FOwnerRaiz, IProveedorPreviewTicket, oProveedor) and
    Supports(oProveedor.PreviewTicket, IOrigenMuestraTicketCaja, oOrigen) and
    oOrigen.ObtenerMuestra(ATipo, APaginaPromocion, rMuestra);
  if Result then
    oCaptura.CapturarMuestra(rMuestra)
  else if ATipo in [ttSolicitud, ttReposicion] then
  begin
    Result := BuscarSolicitudMuestraTicket(
      FComposicion.Conexiones.GetConexionPrincipal, rUbicacion.Empresa,
      rUbicacion.Almacen, ATipo = ttReposicion, sSerie, sNumero);
    if Result then
      TTraspasoTicket.ImprimirSolicitud(APreview,
        ACaja.Tickets.CrearRepositorioTraspasoTicket, sNumero, sSerie);
  end
  else if BuscarOperacionMuestraTicket(
    FComposicion.Conexiones.GetConexionPrincipal, rUbicacion.Empresa,
    rUbicacion.Almacen, rUbicacion.Caja, ATipo, rOperacion, APaginaPromocion) then
  begin
    Result := True;
    rDependencias := CrearDependenciasReimpresion(ACaja);
    if ATipo in [ttVenta, ttDevolucion, ttValeSaldo, ttValePromocional] then
      ImprimirTicketDesdeBD(FComposicion.ParametrosApp, APreview,
        FComposicion.Unidades, rDependencias.Tickets.Tickets,
        rOperacion.Empresa, rOperacion.Almacen, rOperacion.Caja,
        rOperacion.Operacion, 'DEBUG', nil, False,
        FComposicion.ParametrosCaja.GetBool('vgerImprimirCodBarrasTicket'),
        FComposicion.ParametrosCaja.GetBool('vgerImprimirLoteCaducidadTicket'),
        FComposicion.ParametrosCaja)
    else
    begin
      rEntorno := Default(TEntornoReimpresionCaja);
      rEntorno.ParametrosApp := FComposicion.ParametrosApp;
      rEntorno.ParametrosCaja := FComposicion.ParametrosCaja;
      rEntorno.Preview := APreview;
      rEntorno.Unidades := FComposicion.Unidades;
      rEntorno.EmpresaSesion := rUbicacion.Empresa;
      rReimpresion := Default(TOperacionReimpresionCaja);
      rReimpresion.Empresa := rOperacion.Empresa;
      rReimpresion.Almacen := rOperacion.Almacen;
      rReimpresion.Caja := rOperacion.Caja;
      rReimpresion.NumeroOperacion := rOperacion.Operacion;
      case ATipo of
        ttTraspaso: rReimpresion.Tipos := 'TR';
        ttPerdidaTransito: rReimpresion.Tipos := 'TP';
        ttEntradaCaja: rReimpresion.Tipos := 'EC';
        ttGastoCaja, ttRetiradaCaja: rReimpresion.Tipos := 'GC';
        ttDeposito, ttCopiaPrenda: rReimpresion.TieneDepositos := True;
      end;
      Result := ReimprimirOperacionCaja(rEntorno, rDependencias,
        rReimpresion, 'DEBUG');
    end;
  end;
end;

procedure TInyeccionCajaRaiz.MostrarInformesTickets;
var
  Caja: TComposicionCajaPantalla;
  oRepositorio: TRepositorioPaginas;
  oPagina: TPaginaExtension;
  aPromociones: TArray<TTicketPromocionDiseno>;
  rPromo: TTicketPromocionDiseno;
begin
  Caja := Componer('frmMtoCajaParam');
  aPromociones := nil;
  oRepositorio := TRepositorioPaginas.Create(
    FComposicion.Conexiones.GetConexionPrincipal, nil, '');
  try
    for oPagina in oRepositorio.PromocionesTpvConTicket do
    begin
      rPromo.Id := oPagina.Id;
      rPromo.Codigo := oPagina.CodigoTicketPromocion;
      rPromo.Nombre := oPagina.Nombre;
      aPromociones := aPromociones + [rPromo];
    end;
  finally
    oRepositorio.Free;
  end;
  MostrarInformesPersonalizadosTickets(FOwnerRaiz as TWinControl,
    FComposicion.ServiciosPerfiles, FComposicion.ParametrosCaja,
    CrearServiciosPersistenciaImpresionUniDAC(
      FComposicion.Conexiones.GetConexionPrincipal).Formatos,
    procedure
    begin
      EditarFormatosTicket(FComposicion.Conexiones.GetConexionPrincipal,
        FComposicion.ParametrosCaja);
    end,
    function(ATipo: TTipoTicketTexto; const APaginaPromocion: string;
      const APreview: IPreviewTicket): Boolean
    begin
      Result := PrevisualizarOriginalTicket(Caja, ATipo, APaginaPromocion,
        APreview);
    end, aPromociones);
end;

function TInyeccionCajaRaiz.InformePagos(
  ADesde, AHasta: TDateTime): TForm;
var
  Caja: TComposicionCajaPantalla;
  Formulario: TfrmPrintPagos;
begin
  Caja := Componer('frmMtoCajaPagosHist');
  Formulario := TfrmPrintPagos.Create(FOwnerRaiz,
    CrearDependenciasInforme(Caja));
  try
    Formulario.PrepararPeriodo(ADesde, AHasta);
    Result := Formulario;
  except
    Formulario.Free;
    raise;
  end;
end;

function TInyeccionCajaRaiz.InformeVentas(const AEmpresa,
  AAlmacen: string; ADesde, AHasta: TDateTime): TForm;
var
  Caja: TComposicionCajaPantalla;
  Formulario: TfrmPrintOperacionesVenta;
begin
  Caja := Componer('frmPrintOperacionesVenta');
  Formulario := TfrmPrintOperacionesVenta.Create(FOwnerRaiz,
    Caja.Informes.CrearRepositorioInformesCaja, FObtenerUbicacionCaja());
  try
    Formulario.PrepararVentas(AEmpresa, AAlmacen, ADesde, AHasta);
    Result := Formulario;
  except
    Formulario.Free;
    raise;
  end;
end;

procedure TInyeccionCajaRaiz.MostrarInformeOperacionesVenta;
var
  Caja: TComposicionCajaPantalla;
  Formulario: TfrmPrintOperacionesVenta;
begin
  Caja := Componer('frmPrintOperacionesVenta');
  Formulario := TfrmPrintOperacionesVenta.Create(
    FOwnerRaiz, Caja.Informes.CrearRepositorioInformesCaja,
    FObtenerUbicacionCaja());
  try
    Formulario.ShowModal;
  finally
    Formulario.Free;
  end;
end;

function TInyeccionCajaRaiz.CrearRepositorioCajasDefecto(
  const ANombrePantalla: string): IRepositorioCajasDefecto;
var
  Caja: TComposicionCajaPantalla;
begin
  Caja := Componer(ANombrePantalla);
  Result := Caja.Operaciones.CrearRepositorioCajasDefecto;
end;

procedure TInyeccionCajaRaiz.RegistrarFabricas;
begin
  RegistrarFabricaPantalla(
    TfrmMtoCajaArqueosHist,
    function(AOwner: TComponent): TForm
    var
      Caja: TComposicionCajaPantalla;
      Formulario: TfrmMtoCajaArqueosHist;
      OwnerCreacion: TComponent;
      ReparentarAplicacion: Boolean;
    begin
      NormalizarOwnerPantallaCaja(
        AOwner,
        FOwnerRaiz,
        OwnerCreacion,
        ReparentarAplicacion);
      Caja := Componer('frmMtoCajaArqueosHist');
      Formulario := TfrmMtoCajaArqueosHist.Create(
        OwnerCreacion,
        TContextoAutorizacionPantalla.Crear(FComposicion.Permisos),
        CrearDependenciasInforme(Caja),
        Caja.Arqueos.CrearRepositorioArqueoCaja,
        Caja.Arqueos.CrearRepositorioArqueoTicket);
      ReparentarCajaSiProcede(Formulario, ReparentarAplicacion);
      Result := Formulario;
    end);

  RegistrarFabricaPantalla(
    TfrmMtoDepositosCliente,
    function(AOwner: TComponent): TForm
    var
      Caja: TComposicionCajaPantalla;
      Formulario: TfrmMtoDepositosCliente;
      OwnerCreacion: TComponent;
      ReparentarAplicacion: Boolean;
    begin
      NormalizarOwnerPantallaCaja(
        AOwner,
        FOwnerRaiz,
        OwnerCreacion,
        ReparentarAplicacion);
      Caja := Componer('frmMtoDepositosCliente');
      Formulario := TfrmMtoDepositosCliente.Create(
        OwnerCreacion,
        TContextoAutorizacionPantalla.Crear(FComposicion.Permisos),
        CrearDependenciasInforme(Caja),
        CrearDependenciasReimpresion(Caja), FObtenerUbicacionCaja);
      ReparentarCajaSiProcede(Formulario, ReparentarAplicacion);
      Result := Formulario;
    end);

  RegistrarFabricaPantalla(
    TfrmMtoCajaValesHist,
    function(AOwner: TComponent): TForm
    var
      Caja: TComposicionCajaPantalla;
      Formulario: TfrmMtoCajaValesHist;
      OwnerCreacion: TComponent;
      ReparentarAplicacion: Boolean;
    begin
      NormalizarOwnerPantallaCaja(
        AOwner,
        FOwnerRaiz,
        OwnerCreacion,
        ReparentarAplicacion);
      Caja := Componer('frmMtoCajaValesHist');
      Formulario := TfrmMtoCajaValesHist.Create(
        OwnerCreacion,
        TContextoAutorizacionPantalla.Crear(FComposicion.Permisos),
        CrearDependenciasReimpresion(Caja));
      ReparentarCajaSiProcede(Formulario, ReparentarAplicacion);
      Result := Formulario;
    end);

  RegistrarFabricaPantalla(
    TfrmMtoUsuarios,
    function(AOwner: TComponent): TForm
    var
      Caja: TComposicionCajaPantalla;
      Formulario: TfrmMtoUsuarios;
      OwnerCreacion: TComponent;
      ReparentarAplicacion: Boolean;
    begin
      NormalizarOwnerPantallaCaja(
        AOwner,
        FOwnerRaiz,
        OwnerCreacion,
        ReparentarAplicacion);
      Caja := Componer('frmMtoUsuarios');
      Formulario := TfrmMtoUsuarios.Create(
        OwnerCreacion,
        TContextoAutorizacionPantalla.Crear(FComposicion.Permisos),
        Caja.Operaciones.CrearRepositorioCajasDefecto);
      ReparentarCajaSiProcede(Formulario, ReparentarAplicacion);
      Result := Formulario;
    end);

  RegistrarFabricaPantalla(
    TfrmMtoCajaOperacionesHist,
    function(AOwner: TComponent): TForm
    var
      Caja: TComposicionCajaPantalla;
      Dependencias: TDependenciasOperacionesHistoricasCaja;
      Formulario: TfrmMtoCajaOperacionesHist;
      OwnerCreacion: TComponent;
      ReparentarAplicacion: Boolean;
    begin
      NormalizarOwnerPantallaCaja(
        AOwner,
        FOwnerRaiz,
        OwnerCreacion,
        ReparentarAplicacion);
      Caja := Componer('frmMtoCajaOperacionesHist');
      Dependencias := Default(TDependenciasOperacionesHistoricasCaja);
      Dependencias.CrearPersistencia :=
        function(ADataSet: TDataSet): IRepositorioCajaOperacionesHist
        begin
          Result := Caja.Historicos.CrearRepositorioCajaOperacionesHist(
            ADataSet);
        end;
      Dependencias.CrearPerfiles :=
        function: IGrabadorPerfilesHistoricoCaja
        begin
          Result := Caja.Historicos.CrearGrabadorPerfiles(
            FComposicion.Conexiones,
            FComposicion.ContextoSesion,
            FComposicion.ServiciosPerfiles.Cache);
        end;
      Dependencias.Informe := CrearDependenciasInforme(Caja);
      Dependencias.ArticulosOperacion :=
        Caja.Consultas.CrearConsultaArticulosOperacion;
      Dependencias.Reimpresion := CrearDependenciasReimpresion(Caja);
      Dependencias.Validar;
      Formulario := TfrmMtoCajaOperacionesHist.Create(
        OwnerCreacion,
        TContextoAutorizacionPantalla.Crear(FComposicion.Permisos),
        Dependencias);
      ReparentarCajaSiProcede(Formulario, ReparentarAplicacion);
      Result := Formulario;
    end);

  RegistrarFabricaPantalla(
    TfrmMtoCajaPagosHist,
    function(AOwner: TComponent): TForm
    var
      Caja: TComposicionCajaPantalla;
      Dependencias: TDependenciasPagosHistoricosCaja;
      Formulario: TfrmMtoCajaPagosHist;
      OwnerCreacion: TComponent;
      ReparentarAplicacion: Boolean;
    begin
      NormalizarOwnerPantallaCaja(
        AOwner,
        FOwnerRaiz,
        OwnerCreacion,
        ReparentarAplicacion);
      Caja := Componer('frmMtoCajaPagosHist');
      Dependencias := Default(TDependenciasPagosHistoricosCaja);
      Dependencias.CrearPersistencia :=
        function(ADataSet: TDataSet): IRepositorioCajaPagosHist
        begin
          Result := Caja.Historicos.CrearRepositorioCajaPagosHist(
            ADataSet);
        end;
      Dependencias.CrearPerfiles :=
        function: IGrabadorPerfilesHistoricoCaja
        begin
          Result := Caja.Historicos.CrearGrabadorPerfiles(
            FComposicion.Conexiones,
            FComposicion.ContextoSesion,
            FComposicion.ServiciosPerfiles.Cache);
        end;
      Dependencias.Informe := CrearDependenciasInforme(Caja);
      Dependencias.Validar;
      Formulario := TfrmMtoCajaPagosHist.Create(
        OwnerCreacion,
        TContextoAutorizacionPantalla.Crear(FComposicion.Permisos),
        Dependencias);
      ReparentarCajaSiProcede(Formulario, ReparentarAplicacion);
      Result := Formulario;
    end);
end;

procedure TInyeccionCajaRaiz.RetirarFabricas;
begin
  RetirarFabricaPantalla(TfrmMtoCajaPagosHist);
  RetirarFabricaPantalla(TfrmMtoCajaOperacionesHist);
  RetirarFabricaPantalla(TfrmMtoUsuarios);
  RetirarFabricaPantalla(TfrmMtoCajaValesHist);
  RetirarFabricaPantalla(TfrmMtoDepositosCliente);
  RetirarFabricaPantalla(TfrmMtoCajaArqueosHist);
end;

end.
