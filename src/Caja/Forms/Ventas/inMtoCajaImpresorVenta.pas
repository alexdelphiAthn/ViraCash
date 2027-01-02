{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoCajaImpresorVenta                                        }
{    Tipo:       Adaptador visual                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       29/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Adaptador VCL para imprimir tickets y facturas de una venta de caja.      }
{******************************************************************************}
unit inMtoCajaImpresorVenta;

interface

uses
  System.Classes, Uni, inLibParametrosIntf, inLibPermisosIntf,
  inLibCajaTipos, inLibCajaVentaIntf, inLibTicketsCajaIntf,
  inLibUnidadesMedida, inLibPreviewTicket, inLibGenerarTicketIntf;

type
  TImpresorVentaVcl = class(TInterfacedObject, IImpresorVenta)
  private
    FPropietario: TComponent;
    FParametrosApp: IParametrosAplicacion;
    FConexion: TUniConnection;
    FParametrosCaja: IParametrosCaja;
    FPermisos: IPermisosAplicacion;
    FRepositorioTicketsCaja: IRepositorioTicketsVentaCaja;
    FUnidadesMedida: TUnidadesMedida;
    FPreviewTicket: IPreviewTicket;
    FLecturasImpresionTicket: ILecturasImpresionTicket;
    FAvisadoCajonSinImpresora: Boolean;
    procedure AbrirCajonVenta;
    procedure ImprimirResguardosReparacion(
      const ASolicitud: TSolicitudImpresionVenta);
    procedure AvisarValeCarnetSinTicket(
      const ASolicitud: TSolicitudImpresionVenta);
    procedure ImprimirFacturaA4(
      const ASerie, ANumero: string);
    // Ticket con el formato FastReport del parámetro vgerFormatoTicket,
    // impreso como imagen. False si no hay formato o no se pudo emitir
    // (el llamador imprime entonces el ticket de texto).
    function ImprimirTicketFastReport(
      const ASolicitud: TSolicitudImpresionVenta;
      ARutasPdf: TStrings): Boolean;
  public
    constructor Create(
      APropietario: TComponent;
      const AParametrosApp: IParametrosAplicacion;
      AConexion: TUniConnection;
      const AParametrosCaja: IParametrosCaja;
      const APermisos: IPermisosAplicacion;
      const ARepositorioTicketsCaja: IRepositorioTicketsVentaCaja;
      AUnidades: TUnidadesMedida;
      const APreviewTicket: IPreviewTicket);
    procedure Imprimir(
      const ASolicitud: TSolicitudImpresionVenta;
      ARutasPdf: TStrings);
    procedure GenerarPdfRespaldo(
      const ASolicitud: TSolicitudImpresionVenta;
      ARutasPdf: TStrings);
  end;

implementation

uses
  UniDataReparacionesVentaTpv, inLibReparaciones, inLibGarantiasResguardo,
  frxClass,
  inLibFormatoDocumento, UniDataFormatoDocumentoRepositorio,
  inLibMensajesVcl, inLibMsgCaja, inLibCarnetCliente,
  System.SysUtils, System.UITypes, Data.DB, Vcl.Forms, Vcl.Dialogs,
  UniDataFacturas, inMtoModalImpFac,
  inLibCorreoTickets,
  inLibGenerarTicket, inLibGenerarTicketBD, inLibGenerarTicketCaja,
  inLibFacturasComposicion,
  // Raiz de composicion de este servicio: los adaptadores UniData* se
  // construyen aqui y se inyectan en la factoria de dominio.
  UniDataFacturasRepositorio,
  UniDataFacturasLecturas,
  UniDataFacturasOperaciones,
  UniDataArticulosResolverRepositorio,
  UniDataVerifactuColaRepositorio,
  UniDataGenerarTicketRepositorio,
  inLibCajaParam, inLibFTicket, inLibTicketImagenFR,
  inLibTicketLotes, Datasnap.DBClient,
  inMtoCajaFormatosTicket, UniDataCarnetCliente, UniDataPromocionConsultoriaTpv;

constructor TImpresorVentaVcl.Create(
  APropietario: TComponent;
  const AParametrosApp: IParametrosAplicacion;
  AConexion: TUniConnection;
  const AParametrosCaja: IParametrosCaja;
  const APermisos: IPermisosAplicacion;
  const ARepositorioTicketsCaja: IRepositorioTicketsVentaCaja;
  AUnidades: TUnidadesMedida;
  const APreviewTicket: IPreviewTicket);
begin
  inherited Create;
  FPropietario := APropietario;
  FParametrosApp := AParametrosApp;
  FConexion := AConexion;
  FParametrosCaja := AParametrosCaja;
  FPermisos := APermisos;
  FRepositorioTicketsCaja := ARepositorioTicketsCaja;
  FUnidadesMedida := AUnidades;
  FPreviewTicket := APreviewTicket;
  FLecturasImpresionTicket := CrearLecturasImpresionTicket(FConexion);
end;

function TImpresorVentaVcl.ImprimirTicketFastReport(
  const ASolicitud: TSolicitudImpresionVenta;
  ARutasPdf: TStrings): Boolean;
begin
  Result := ASolicitud.DatosCobro.FRequiereFactura and
    CrearTicketFormatoCaja(
      FConexion, FParametrosCaja, FPreviewTicket).Imprimir(
        ASolicitud.SerieFactura,
        ASolicitud.NumeroFactura,
        FParametrosCaja.ImpresoraCaja,
        ARutasPdf);
end;

procedure TImpresorVentaVcl.ImprimirFacturaA4(
  const ASerie, ANumero: string);
var
  DatosFactura: TdmFacturas;
  Formulario: TfrmPrintFac;
  sEmailFactura: string;
  sEmailRespuesta: string;
  sNombreEmpresa: string;
  sReferencia: string;
  sRutaPdf: string;
begin
  Formulario := nil;
  DatosFactura := CrearDatosImpresionFactura(
    FPropietario, FConexion, FParametrosCaja);
  try
    Formulario := TfrmPrintFac.Create(Application);
    Formulario.ConfigurarRotulosFacturaEmitida;
    Formulario.edtSerie.Text := ASerie;
    Formulario.edtNroFac.Text := ANumero;
    Formulario.ConfigurarDataModule(DatosFactura);
    Formulario.preparar_consulta;
    sEmailFactura := '';
    sEmailRespuesta := '';
    sNombreEmpresa := '';
    if DatosFactura.unqryFacPrint.Active and
       not DatosFactura.unqryFacPrint.IsEmpty then
    begin
      sEmailFactura := Trim(
        DatosFactura.unqryFacPrint.FieldByName(
          'EMAIL_CLIENTE_FAC').AsString);
      sNombreEmpresa := Trim(
        DatosFactura.unqryFacPrint.FieldByName(
          'RAZON_SOCIAL_EMPRESA_FAC').AsString);
      sEmailRespuesta := Trim(
        DatosFactura.unqryFacPrint.FieldByName(
          'EMAIL_EMPRESA_FAC').AsString);
    end;
    sReferencia := FormatearReferenciaFactura(FConexion, ASerie, ANumero);
    Formulario.ConfigurarCorreo(
      sEmailFactura,
      function(
        const ARutaPdf, AEmail: string;
        out AMensaje: string): Boolean
      var
        oRutas: TStringList;
      begin
        oRutas := TStringList.Create;
        try
          oRutas.Add(ARutaPdf);
          Result := EnviarDocumentosPorCorreo(
            FParametrosApp,
            tdcFactura,
            sReferencia,
            sNombreEmpresa,
            AEmail,
            sEmailRespuesta,
            oRutas,
            nil,
            AMensaje);
        finally
          oRutas.Free;
        end;
      end);
    Formulario.ShowModal;
    if not FileExists(Formulario.UltimaRutaPdf) then
    begin
      sRutaPdf := CarpetaTickets(FPreviewTicket) + 'Factura_' +
        FormatDateTime('yyyy_mm_dd_hh_nn_ss_zzz', Now) + '.pdf';
      Formulario.ExportarPdfActual(sRutaPdf);
    end;
  finally
    FreeAndNil(Formulario);
    FreeAndNil(DatosFactura);
  end;
end;

procedure TImpresorVentaVcl.ImprimirResguardosReparacion(
  const ASolicitud: TSolicitudImpresionVenta);
var
  Venta: TVentaServiciosReparacion;
  oDatos: TReparacionesVentaTpv;
  oInforme: TfrxReport;
  Resguardo: TResguardoGarantia;
  sCopia: string;
  iCopia: Integer;
begin
  Venta := Default(TVentaServiciosReparacion);
  Venta.Serie := ASolicitud.SerieFactura;
  Venta.Numero := ASolicitud.NumeroFactura;
  Venta.Empresa := ASolicitud.CodigoEmpresa;
  oDatos := TReparacionesVentaTpv.Create(FConexion);
  oInforme := TfrxReport.Create(nil);
  try
    for Resguardo in oDatos.Resguardos(Venta) do
    begin
      iCopia := 0;
      for sCopia in CopiasRecepcionReparacion(Resguardo) do
      begin
        Inc(iCopia);
        CrearInformeDocumentoReparacion(oInforme, Resguardo, drRecepcion,
          frgTicket, sCopia);
        ImprimirResguardoGarantiaTicket(oInforme, FPreviewTicket,
          FParametrosCaja.ImpresoraCaja, CarpetaTickets(FPreviewTicket) +
          'Reparacion_' + IntToStr(Resguardo.Numero) + '_' +
          IntToStr(iCopia) + '_' +
          FormatDateTime('yyyymmdd_hhnnss_zzz', Now) + '.pdf');
      end;
    end;
  finally
    FreeAndNil(oInforme);
    FreeAndNil(oDatos);
  end;
end;

// FZ-ISSUE-2458: la venta ya está hecha, y hay que decirlo para que nadie
// la repita. Una tienda sin impresora no lo lee en cada cobro.
procedure TImpresorVentaVcl.AbrirCajonVenta;
var
  rApertura: TResultadoAperturaCajon;
begin
  rApertura := AbrirCajonTrasVenta(FParametrosCaja);
  if rApertura.Estado = eacSinImpresora then
  begin
    if not FAvisadoCajonSinImpresora then
    begin
      FAvisadoCajonSinImpresora := True;
      MessageDlg_fza(SAvisoCajonVentaSinImpresora, mtInformation, [mbOK], 0);
    end;
  end
  else if not rApertura.Correcto then
    MessageDlg_fza(rApertura.Mensaje, mtWarning, [mbOK], 0);
end;

// FZ-ISSUE-2423: el vale sale impreso en el ticket. Sin ticket nadie se
// enteraba de que existía.
procedure TImpresorVentaVcl.AvisarValeCarnetSinTicket(
  const ASolicitud: TSolicitudImpresionVenta);
var
  rCarnet: TResumenCarnetTicket;
begin
  rCarnet := LeerCarnetTicket(FConexion, ASolicitud.CodigoEmpresa,
    ASolicitud.SerieFactura, ASolicitud.NumeroFactura);
  if rCarnet.Emitido.Codigo <> '' then
    ShowMessage_fza(Format(SAvisoValeCarnetSinTicket,
      [FormatCurr('#,##0.00', rCarnet.Emitido.Importe),
       NombreClienteCarnet(FConexion, rCarnet.Emitido.Cliente)]));
end;

procedure TImpresorVentaVcl.Imprimir(
  const ASolicitud: TSolicitudImpresionVenta;
  ARutasPdf: TStrings);
var
  rContexto: TContextoOperacionTicketCaja;
begin
  case ASolicitud.TipoImpresion of
    tiConTicket:
      if not ImprimirTicketFastReport(ASolicitud, ARutasPdf) then
      begin
        rContexto.Empresa := ASolicitud.CodigoEmpresa;
        rContexto.Almacen := ASolicitud.CodigoAlmacen;
        rContexto.Caja := ASolicitud.CodigoCaja;
        rContexto.Operacion := ASolicitud.NumeroOperacion;
        ASolicitud.DatosCobro.PendienteAnticipo := PendienteAnticipoTicket(
          FRepositorioTicketsCaja, rContexto,
          FRepositorioTicketsCaja.ListarLineasTicket(
            ASolicitud.SerieFactura, ASolicitud.NumeroFactura));
        ASolicitud.DatosCobro.ResumenCarnet := LeerCarnetTicket(FConexion,
          ASolicitud.CodigoEmpresa, ASolicitud.SerieFactura,
          ASolicitud.NumeroFactura);
        ASolicitud.DatosCobro.ValesPromocion :=
          ASolicitud.DatosCobro.ValesPromocion + LeerValesPromocionAnulados(
            FConexion, ASolicitud.SerieFactura, ASolicitud.NumeroFactura);
        ImprimirT(
          FParametrosApp,
          FPreviewTicket,
          FUnidadesMedida,
          FConexion,
          FLecturasImpresionTicket,
          ASolicitud.CodigoEmpresa,
          ASolicitud.CodigoAlmacen,
          ASolicitud.CodigoCaja,
          ASolicitud.NumeroOperacion,
          ASolicitud.DatosCobro,
          FParametrosCaja.ImpresoraCaja,
          False,
          ASolicitud.FechaOperacion,
          ARutasPdf,
          FParametrosCaja.GetBool(
            'vgerImprimirCodBarrasTicket', False),
          FParametrosCaja.GetBool(PARAMETRO_IMPRIMIR_LOTES_TICKET, False),
          FParametrosCaja);
      end;
    tiFactura:
      begin
        ImprimirFacturaA4(
          ASolicitud.SerieFactura,
          ASolicitud.NumeroFactura);
      end;
    tiTicketRegalo:
      begin
        ImprimirT(
          FParametrosApp,
          FPreviewTicket,
          FUnidadesMedida,
          FConexion,
          FLecturasImpresionTicket,
          ASolicitud.CodigoEmpresa,
          ASolicitud.CodigoAlmacen,
          ASolicitud.CodigoCaja,
          ASolicitud.NumeroOperacion,
          ASolicitud.DatosCobro,
          FParametrosCaja.ImpresoraCaja,
          True,
          ASolicitud.FechaOperacion,
          nil,
          FParametrosCaja.GetBool(
            'vgerImprimirCodBarrasTicket', False),
          FParametrosCaja.GetBool(PARAMETRO_IMPRIMIR_LOTES_TICKET, False),
          FParametrosCaja);
        ImprimirT(
          FParametrosApp,
          FPreviewTicket,
          FUnidadesMedida,
          FConexion,
          FLecturasImpresionTicket,
          ASolicitud.CodigoEmpresa,
          ASolicitud.CodigoAlmacen,
          ASolicitud.CodigoCaja,
          ASolicitud.NumeroOperacion,
          ASolicitud.DatosCobro,
          FParametrosCaja.ImpresoraCaja,
          False,
          ASolicitud.FechaOperacion,
          ARutasPdf,
          FParametrosCaja.GetBool(
            'vgerImprimirCodBarrasTicket', False),
          FParametrosCaja.GetBool(PARAMETRO_IMPRIMIR_LOTES_TICKET, False),
          FParametrosCaja);
      end;
    tiSinTicket:
    begin
      AvisarValeCarnetSinTicket(ASolicitud);
      // FZ-ISSUE-395: la apertura acompaña al cobro, así que no depende
      // del permiso de abrir el cajón sin venta, y solo se intenta si
      // algún pago es de una forma de pago que abre el cajón.
      if (not Assigned(ASolicitud.DatosCobro)) or
         ASolicitud.DatosCobro.AlgunPagoAbreCajon then
        AbrirCajonVenta;
    end;
  end;
  ImprimirResguardosReparacion(ASolicitud);
end;

procedure TImpresorVentaVcl.GenerarPdfRespaldo(
  const ASolicitud: TSolicitudImpresionVenta;
  ARutasPdf: TStrings);
begin
  ImprimirTicketDesdeBD(
    FParametrosApp,
    FPreviewTicket,
    FUnidadesMedida,
    FRepositorioTicketsCaja,
    ASolicitud.CodigoEmpresa,
    ASolicitud.CodigoAlmacen,
    ASolicitud.CodigoCaja,
    ASolicitud.NumeroOperacion,
    'DEBUG',
    ARutasPdf,
    True,
    FParametrosCaja.GetBool(
      'vgerImprimirCodBarrasTicket', False),
    FParametrosCaja.GetBool(PARAMETRO_IMPRIMIR_LOTES_TICKET, False),
    FParametrosCaja);
end;

end.
