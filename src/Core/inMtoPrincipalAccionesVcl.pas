{******************************************************************************}
{                                                                              }
{  Modulo:       inMtoPrincipalAccionesVcl                                    }
{    Tipo:       Adaptador VCL                                                 }
{ Version:       1.0.0                                                         }
{   Fecha:       05/08/2026                                                    }
{                                                                              }
{  Descripcion:                                                                }
{    Apertura y ciclo de vida de acciones modales del menu principal.         }
{******************************************************************************}
unit inMtoPrincipalAccionesVcl;

interface

uses
  System.Classes, System.SysUtils, Vcl.Forms, cxPC, Uni,
  inLibAnfitrionMtoIntf, inLibLogIntf,
  inLibCargaEfectosRemesaPersistenciaIntf;

type
  TAccionPrincipalVcl = reference to procedure;

procedure MostrarListadoVentas(AOwner: TComponent);
procedure MostrarListadoDocumentosProveedor(AOwner: TComponent);
procedure MostrarListadoEfectosPago(AOwner: TComponent);
procedure MostrarListadoEfectosCobro(AOwner: TComponent);
procedure MostrarListadoLibrosIva(AOwner: TComponent;
  ASoloExpedidas: Boolean = False);
function FacturarAlbaranesCompra(out ASerie, ANumero: string;
  out AReagp: Boolean): Boolean;
function FacturarSimplificadosPeriodo(AOwner: TComponent;
  out ASerie, ANumero: string): Boolean;
procedure MostrarProcesosAuxiliares(
  AOwner: TComponent;
  const AAnfitrionMantenimiento: IAnfitrionMantenimiento;
  const ACompararEsquema: TProc<TForm>);
procedure MostrarCambioArticuloColor(
  AOwner: TComponent;
  AConexion: TUniConnection;
  const AUsuario: string);
procedure MostrarCambioCodigoCliente(AOwner: TComponent;
  AConexion: TUniConnection; const AUsuario: string; APantallas: Integer);
procedure MostrarDeclaracionVerifactu(AOwner: TComponent);
procedure MostrarAyudaWeb(AOwner: TComponent;
  const ATitulo, AUrl: string);
// Con AOwner la ventana recibe los permisos de quien la abre: sin ellos
// no enseña los costes a nadie.
procedure MostrarBalanceAlmacenHorizontal(AOwner: TComponent);
procedure MostrarBalanceAlmacenSinTallas(AOwner: TComponent);
procedure MostrarMovimientosVentasArticulos(AOwner: TComponent);
procedure MostrarComparativaVentas(AOwner: TComponent);
procedure MostrarAcercaDe(
  AOwner: TComponent;
  const ARegistroLog: IRegistroLog);
procedure MostrarConsultaStockPrincipal(
  AFormularioPrincipal: TForm;
  APaginas: TcxPageControl);
procedure DesvincularConsultaStockPrincipal;
function EsPantallaBusquedaDatos(AFormulario: TForm): Boolean;
procedure ActualizarFotoMantenimientoPrincipal(AMantenimiento: TObject);
procedure ActualizarFotoPaginaActivaPrincipal(APaginas: TcxPageControl);
procedure CargarEfectosRemesaPrincipal(
  AOwner: TComponent;
  const ARepositorio: IRepositorioCargaEfectosRemesa;
  AEsVenta: Boolean;
  const AAlCompletar: TAccionPrincipalVcl);

implementation

uses
  Vcl.Controls,
  inMtoModalListadoVentas,
  inMtoModalImpDocsProveedor,
  inMtoModalImpEfectosPago,
  inMtoModalImpLibrosIva,
  inMtoModalFacturarAlbaranes,
  inMtoModalFacturarTicket,
  inMtoModalProcesosAuxiliaresBBDD,
  inMtoModalCambioArticuloColor,
  inMtoModalCambioCodigoCliente, UniDataCambioCodigoCliente,
  inLibMsgCambioCodigoCliente, inLibMensajesVcl,
  inLibCambioArticuloColor,
  UniDataCambioArticuloColorRepositorio,
  UniDataCambioArticuloColorHistoricoConsulta,
  inMtoModalVerifactuDecl,
  inMtoModalAyudaWeb,
  inMtoModalImpBalanceTallas,
  inMtoModalImpBalanceSinTallas,
  inMtoModalImpMovVentasArt,
  inMtoModalImpComparativaVentas,
  inMtoSplash,
  inMtoFrmBase, inMtoStockConsulta,
  inMtoBusquedaDatos,
  inMtoFotoArticulo,
  inMtoGen,
  inMtoModalCargarEfectosRemesa;

procedure MostrarListadoVentas(AOwner: TComponent);
var
  Formulario: TfrmModalListadoVentas;
begin
  Formulario := TfrmModalListadoVentas.Create(AOwner);
  try
    Formulario.ShowModal;
  finally
    FreeAndNil(Formulario);
  end;
end;

procedure MostrarListadoDocumentosProveedor(AOwner: TComponent);
var
  Formulario: TfrmPrintDocsProveedor;
begin
  Formulario := TfrmPrintDocsProveedor.Create(AOwner);
  try
    Formulario.NombreIconoMenu := 'mnuListadoDocsProveedor';
    Formulario.ShowModal;
  finally
    FreeAndNil(Formulario);
  end;
end;

procedure MostrarListadoEfectosPago(AOwner: TComponent);
var
  Formulario: TfrmPrintEfectosPago;
begin
  Formulario := TfrmPrintEfectosPago.Create(AOwner);
  try
    Formulario.NombreIconoMenu := 'mnuListadoEfectosPago';
    Formulario.ShowModal;
  finally
    FreeAndNil(Formulario);
  end;
end;

procedure MostrarListadoEfectosCobro(AOwner: TComponent);
var
  Formulario: TfrmPrintEfectosPago;
begin
  Formulario := TfrmPrintEfectosPago.Create(AOwner);
  try
    Formulario.ConfigurarCobros;
    Formulario.NombreIconoMenu := 'mnuListadoEfectosCobro';
    Formulario.ShowModal;
  finally
    Formulario.Free;
  end;
end;

procedure MostrarListadoLibrosIva(AOwner: TComponent;
  ASoloExpedidas: Boolean);
var
  Formulario: TfrmPrintLibrosIva;
begin
  Formulario := TfrmPrintLibrosIva.Create(AOwner);
  try
    Formulario.NombreIconoMenu := 'mnuListadoLibrosIva';
    if ASoloExpedidas then
    begin
      Formulario.ConfigurarExpedidas;
      Formulario.NombreIconoMenu := 'mnuLibroFacturasExpedidas';
    end;
    Formulario.ShowModal;
  finally
    FreeAndNil(Formulario);
  end;
end;

function FacturarAlbaranesCompra(out ASerie, ANumero: string;
  out AReagp: Boolean): Boolean;
var
  Formulario: TfrmModalFacturarAlbaranes;
begin
  ASerie := '';
  ANumero := '';
  AReagp := False;
  Formulario := TfrmModalFacturarAlbaranes.Create(nil);
  try
    Result := Formulario.ShowModal = mrOk;
    if Result then
    begin
      ASerie := Formulario.FacturaSerie;
      ANumero := Formulario.FacturaNumero;
      AReagp := Formulario.EsReagp;
    end;
  finally
    FreeAndNil(Formulario);
  end;
end;

procedure MostrarProcesosAuxiliares(
  AOwner: TComponent;
  const AAnfitrionMantenimiento: IAnfitrionMantenimiento;
  const ACompararEsquema: TProc<TForm>);
begin
  TfrmModalProcesosAuxiliaresBBDD.Ejecutar(
    AOwner,
    AAnfitrionMantenimiento,
    ACompararEsquema);
end;

function FacturarSimplificadosPeriodo(AOwner: TComponent;
  out ASerie, ANumero: string): Boolean;
var
  oResultado: TFacturarTicketResult;
begin
  oResultado := TfrmModalFacturarTicket.EjecutarPeriodo(AOwner);
  Result := oResultado.Aceptado;
  ASerie := oResultado.SerieNueva;
  ANumero := oResultado.NumeroNueva;
end;

procedure MostrarCambioArticuloColor(
  AOwner: TComponent;
  AConexion: TUniConnection;
  const AUsuario: string);
begin
  TfrmModalCambioArticuloColor.Ejecutar(
    AOwner,
    CrearServicioCambioArticuloColor(
      CrearRepositorioCambioArticuloColorUniDAC(AConexion)),
    CrearConsultaCambioArticuloColorHistoricoUniDAC(AConexion),
    AUsuario);
end;

procedure MostrarCambioCodigoCliente(AOwner: TComponent;
  AConexion: TUniConnection; const AUsuario: string; APantallas: Integer);
begin
  if APantallas > 0 then
    ShowMessage_fza(SCambioClienteCerrarPantallas)
  else
    TfrmModalCambioCodigoCliente.Ejecutar(AOwner,
      CrearCambioCodigoCliente(AConexion), AUsuario);
end;

procedure MostrarDeclaracionVerifactu(AOwner: TComponent);
begin
  TfrmModalVerifactuDecl.Ejecutar(AOwner);
end;

procedure MostrarAyudaWeb(AOwner: TComponent;
  const ATitulo, AUrl: string);
begin
  TfrmModalAyudaWeb.Ejecutar(AOwner, ATitulo, AUrl);
end;

procedure MostrarBalanceAlmacenHorizontal(AOwner: TComponent);
var
  Formulario: TfrmPrintBalanceTallas;
begin
  Formulario := TfrmPrintBalanceTallas.Create(AOwner);
  try
    Formulario.NombreIconoMenu := 'mnuBalanceAlmacenHorizontal';
    Formulario.ShowModal;
  finally
    FreeAndNil(Formulario);
  end;
end;

procedure MostrarBalanceAlmacenSinTallas(AOwner: TComponent);
var
  Formulario: TfrmPrintBalanceSinTallas;
begin
  Formulario := TfrmPrintBalanceSinTallas.Create(AOwner);
  try
    Formulario.NombreIconoMenu := 'mnuBalanceAlmacenSinTallas';
    Formulario.ShowModal;
  finally
    FreeAndNil(Formulario);
  end;
end;

procedure MostrarComparativaVentas(AOwner: TComponent);
var
  Formulario: TfrmPrintComparativaVentas;
begin
  Formulario := TfrmPrintComparativaVentas.Create(AOwner);
  try
    Formulario.NombreIconoMenu := 'mnuComparativaVentas';
    Formulario.ShowModal;
  finally
    Formulario.Free;
  end;
end;

procedure MostrarMovimientosVentasArticulos(AOwner: TComponent);
var
  Formulario: TfrmPrintMovVentasArt;
begin
  Formulario := TfrmPrintMovVentasArt.Create(AOwner);
  try
    Formulario.NombreIconoMenu := 'mnuMovVentasArt';
    Formulario.ShowModal;
  finally
    FreeAndNil(Formulario);
  end;
end;

procedure MostrarAcercaDe(
  AOwner: TComponent;
  const ARegistroLog: IRegistroLog);
var
  Formulario: TfrmSplash;
begin
  Formulario := TfrmSplash.Create(AOwner, ARegistroLog);
  try
    Formulario.lblCreditoIA.Visible := True;
    Formulario.ShowModal;
  finally
    FreeAndNil(Formulario);
  end;
end;

procedure MostrarConsultaStockPrincipal(
  AFormularioPrincipal: TForm;
  APaginas: TcxPageControl);
var
  FormularioActivo: TForm;
  Pestana: TcxTabSheet;
  Articulo: string;
  Sku: string;
begin
  FormularioActivo := Screen.ActiveForm;
  if (FormularioActivo = AFormularioPrincipal) and
     Assigned(APaginas) and
     (APaginas.PageCount > 0) and
     (APaginas.ActivePageIndex >= 0) then
  begin
    Pestana := APaginas.Pages[APaginas.ActivePageIndex] as TcxTabSheet;
    if (Pestana.ControlCount > 0) and
       (Pestana.Controls[0] is TForm) then
      FormularioActivo := TForm(Pestana.Controls[0]);
  end;
  Articulo := '';
  Sku := '';
  if FormularioActivo is TfrmBase then
    TfrmBase(FormularioActivo).ResolverArtSkuStock(Articulo, Sku);
  MostrarStockConsulta(Articulo, Sku);
end;

procedure DesvincularConsultaStockPrincipal;
begin
  DesvincularPerfilesStockConsulta;
end;

function EsPantallaBusquedaDatos(AFormulario: TForm): Boolean;
begin
  Result := AFormulario is TfrmMtoBusquedaDatos;
end;

procedure ActualizarFotoMantenimientoPrincipal(AMantenimiento: TObject);
var
  Articulo: string;
  FormularioFoto: TfrmFotoArticulo;
  Mantenimiento: TfrmMtoGen;
  Sku: string;
begin
  FormularioFoto := FotoFlotanteActual;
  if (FormularioFoto <> nil) and FormularioFoto.Visible and
     (AMantenimiento is TfrmMtoGen) then
  begin
    Mantenimiento := TfrmMtoGen(AMantenimiento);
    Mantenimiento.ResolverArtSkuActivo(Articulo, Sku);
    FormularioFoto.VincularDataSources(
      Mantenimiento.DataSourcesParaFoto,
      Mantenimiento.ResolverArtSkuActivo);
    FormularioFoto.SetArticuloSku(Articulo, Sku);
  end;
end;

procedure ActualizarFotoPaginaActivaPrincipal(APaginas: TcxPageControl);
var
  FormularioFoto: TfrmFotoArticulo;
  Pestana: TcxTabSheet;
begin
  FormularioFoto := FotoFlotanteActual;
  if APaginas.ActivePageIndex < 0 then
  begin
    if (FormularioFoto <> nil) and FormularioFoto.Visible then
    begin
      FormularioFoto.VincularDataSources([], nil);
      FormularioFoto.SetArticuloSku('', '');
    end;
  end
  else
  begin
    Pestana := APaginas.Pages[APaginas.ActivePageIndex] as TcxTabSheet;
    if (Pestana.ControlCount = 0) or
       not (Pestana.Controls[0] is TfrmMtoGen) then
    begin
      if (FormularioFoto <> nil) and FormularioFoto.Visible then
        FormularioFoto.VincularDataSources([], nil);
    end
    else
      ActualizarFotoMantenimientoPrincipal(Pestana.Controls[0]);
  end;
end;

procedure CargarEfectosRemesaPrincipal(
  AOwner: TComponent;
  const ARepositorio: IRepositorioCargaEfectosRemesa;
  AEsVenta: Boolean;
  const AAlCompletar: TAccionPrincipalVcl);
var
  Formulario: TfrmModalCargarEfectosRemesa;
begin
  if AEsVenta then
    Formulario := TfrmModalCargarEfectosRemesa.CrearParaVenta(
      AOwner,
      ARepositorio)
  else
    Formulario := TfrmModalCargarEfectosRemesa.CrearParaCompra(
      AOwner,
      ARepositorio);
  try
    if (Formulario.ShowModal = mrOk) and Assigned(AAlCompletar) then
      AAlCompletar();
  finally
    Formulario.Free;
  end;
end;

end.
