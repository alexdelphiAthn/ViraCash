{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoCajaFormatosTicket                                       }
{    Tipo:       Adaptador visual                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       03/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Formatos FastReport del ticket de caja: data module de impresión de       }
{    facturas listo para usar y edición de los formatos 'Ticket...' desde      }
{    Parámetros de caja, igual que el botón Editar de imprimir factura pero    }
{    con el selector limitado a los formatos de ticket.                        }
{******************************************************************************}
unit inMtoCajaFormatosTicket;

interface

uses
  System.Classes, Uni, UniDataFacturas, inLibParametrosIntf,
  inLibPreviewTicket, inLibReimpresionOperacionCaja;

type
  // Ticket con el formato FastReport del parámetro vgerFormatoTicket,
  // impreso como imagen. Lo usan el cobro y la reimpresión.
  TTicketFormatoCajaVcl = class(TInterfacedObject, ITicketFormatoCaja)
  private
    FConexion: TUniConnection;
    FParametrosCaja: IParametrosCaja;
    FPreview: IPreviewTicket;
    function Formato: string;
  public
    constructor Create(
      AConexion: TUniConnection;
      const AParametrosCaja: IParametrosCaja;
      const APreview: IPreviewTicket);
    function TieneFormato: Boolean;
    function Imprimir(
      const ASerie, ANumero, ANombreImpresora: string;
      ARutasPdf: TStrings; ADuplicado: Boolean = False): Boolean;
  end;

function CrearTicketFormatoCaja(
  AConexion: TUniConnection;
  const AParametrosCaja: IParametrosCaja;
  const APreview: IPreviewTicket): ITicketFormatoCaja;

function CrearDatosImpresionFactura(
  AOwner: TComponent;
  AConexion: TUniConnection;
  const AParametrosCaja: IParametrosCaja): TdmFacturas;

procedure EditarFormatosTicket(
  AConexion: TUniConnection;
  const AParametrosCaja: IParametrosCaja);

implementation

uses
  System.SysUtils, System.UITypes, Vcl.Forms, Vcl.Dialogs,
  inMtoModalImpFac, inLibCajaParam, inLibFacturasComposicion,
  inLibMensajesVcl, inLibFTicket, inLibTicketImagenFR, inLibTicketLotes,
  inLibDir, inLibMsgTickets,
  inLibGenerarTicketIntf, UniDataGenerarTicketRepositorio,
  UniDataFacturasRepositorio,
  UniDataFacturasLecturas,
  UniDataFacturasOperaciones,
  UniDataArticulosResolverRepositorio,
  UniDataVerifactuColaRepositorio, UniDataPromocionConsultoriaTpv,
  inLibFaseCobro, inLibPlantillasTicketTexto, inLibImpresionPersistenciaIntf,
  UniDataImpresionRepositorio, UniDataCarnetCliente, inLibCarnetCliente,
  inLibTicketsCajaIntf, UniDataTicketsCajaRepositorio;

resourcestring
  SFormatoTicketNoEncontrado =
    'No se encuentra el formato de ticket "%s".';
  SFormatoTicketSinPaginas =
    'El formato de ticket "%s" no ha generado ninguna página.';
  SAvisoTicketFastReport =
    'No se pudo imprimir el ticket con el formato "%s": %s' + sLineBreak +
    'Se imprime el ticket de texto.';

function CrearTicketFormatoCaja(
  AConexion: TUniConnection;
  const AParametrosCaja: IParametrosCaja;
  const APreview: IPreviewTicket): ITicketFormatoCaja;
begin
  Result := TTicketFormatoCajaVcl.Create(
    AConexion, AParametrosCaja, APreview);
end;

constructor TTicketFormatoCajaVcl.Create(
  AConexion: TUniConnection;
  const AParametrosCaja: IParametrosCaja;
  const APreview: IPreviewTicket);
begin
  inherited Create;
  FConexion := AConexion;
  FParametrosCaja := AParametrosCaja;
  FPreview := APreview;
end;

function TTicketFormatoCajaVcl.Formato: string;
var
  sMotor: string;
begin
  Result := '';
  if Assigned(FParametrosCaja) then
  begin
    sMotor := FParametrosCaja.GetString(cParametroMotorTicket);
    if SameText(sMotor, cMotorTicketFastReports) or
       ((sMotor = '') and not
        SameText(FParametrosCaja.GetString('vgerTipoImpresion'), 'EDITOR')) then
      Result := Trim(FParametrosCaja.GetString(cParametroFormatoTicket, ''));
    if (Result = '') and SameText(sMotor, cMotorTicketFastReports) then
      Result := 'Predeterminado';
  end;
end;

function TTicketFormatoCajaVcl.TieneFormato: Boolean;
begin
  Result := Formato <> '';
end;

function TTicketFormatoCajaVcl.Imprimir(
  const ASerie, ANumero, ANombreImpresora: string;
  ARutasPdf: TStrings; ADuplicado: Boolean): Boolean;
var
  DatosFactura: TdmFacturas;
  Formulario: TfrmPrintFac;
  Ticket: TTicketTermico;
  oLecturas: ILecturasImpresionTicket;
  sCodigoBarras: string;
  aVales: TArray<TValePromocional>;
  Canjes: TArray<TCanjePromocionTicketCaja>;
  rCarnet: TResumenCarnetTicket;
  oFormatos: IRepositorioFormatosImpresion;
  sGrupo, sTituloVale, sMensajeVale: string;
  sFormato: string;
  sRutaPdf: string;
  Empresa: string;
begin
  Result := False;
  sFormato := Formato;
  if (sFormato <> '') and (Trim(ANumero) <> '') then
  begin
    Formulario := nil;
    DatosFactura := nil;
    try
      try
        DatosFactura := CrearDatosImpresionFactura(
          nil, FConexion, FParametrosCaja);
        Formulario := TfrmPrintFac.Create(Application);
        Formulario.edtSerie.Text := ASerie;
        Formulario.edtNroFac.Text := ANumero;
        Formulario.ConfigurarDataModule(DatosFactura);
        if SameText(sFormato, 'Predeterminado') then
          Formulario.ConfigurarDisenoTicketCaja(cPrefijoFormatoTicket);
        Formulario.PrepararConsultaTicket(
          FParametrosCaja.GetBool(PARAMETRO_IMPRIMIR_LOTES_TICKET, False));
        if not Formulario.SeleccionarFormatoSinDialogo(sFormato) then
          raise Exception.CreateFmt(SFormatoTicketNoEncontrado, [sFormato]);
        // AfterReportLoaded rellena 'qrverifactu' solo con Verifactu activo.
        if not Formulario.PrepararPaginasSinImprimir then
          raise Exception.CreateFmt(SFormatoTicketSinPaginas, [sFormato]);
        sCodigoBarras := '';
        if FParametrosCaja.GetBool('vgerImprimirCodBarrasTicket', False) then
        begin
          oLecturas := CrearLecturasImpresionTicket(FConexion);
          sCodigoBarras := oLecturas.ObtenerCodigoBarras(ASerie, ANumero);
        end;
        aVales := LeerValesPromocionEmitidos(FConexion, ASerie, ANumero) +
          LeerValesPromocionAnulados(FConexion, ASerie, ANumero);
        Empresa := DatosFactura.unqryFacPrint.FieldByName(
          'CODIGO_EMP_FAC').AsString;
        Canjes := CrearRepositoriosTicketsCaja(FConexion).Tickets.
          ListarCanjesPromocionTicket(Empresa, ASerie, ANumero);
        rCarnet := LeerCarnetTicket(FConexion, Empresa, ASerie, ANumero);
        if Length(aVales) > 0 then
        begin
          oFormatos := CrearServiciosPersistenciaImpresionUniDAC(FConexion).Formatos;
          sGrupo := FParametrosCaja.GetString(cParametroGrupoEdicionTicket);
          sTituloVale := FParametrosCaja.GetString(cParametroTituloValePromocional);
          sMensajeVale := FParametrosCaja.GetString(cParametroMensajeValePromocional);
        end;
        Ticket := TTicketTermico.Create(ANombreImpresora, FParametrosCaja);
        try
          Ticket.Inicializar;
          if ADuplicado then
            Ticket.EscribirLinea(STicketDuplicado);
          if not ComponerTicketDesdeInforme(
            Formulario.frxrprt1, Ticket, True, sCodigoBarras,
            procedure(ATicket: TTicketTermico)
            var
              oVale: TValePromocional;
              Canje: TCanjePromocionTicketCaja;
            begin
              for Canje in Canjes do
                ATicket.EscribirValePromocionalCanjeado(Canje.Codigo,
                  Canje.Linea, Canje.Articulo, Canje.Descripcion);
              ATicket.EscribirCarnetCliente(rCarnet);
              for oVale in aVales do
                if oVale.Anulacion then
                  ATicket.EscribirValePromocionalAnulado(oVale.Codigo)
                else if not AnexarValePromocionalFastReport(oFormatos, sGrupo,
                  ATicket, oVale.Pagina, oVale.Codigo, oVale.TextoFamilia,
                  oVale.TextoArticulos, sTituloVale, sMensajeVale) then
                  ATicket.EscribirValePromocional(oVale.Codigo,
                    oVale.TextoFamilia, oVale.TextoArticulos, oVale.Pagina);
            end) then
            raise Exception.CreateFmt(SFormatoTicketSinPaginas, [sFormato]);
          sRutaPdf := GetUserFolderTickets + 'Ticket_' +
            FormatDateTime('yyyy_mm_dd_hh_nn_ss', Now) + '.pdf';
          // Impresora DEBUG o vacía: vista previa en lugar de impresión.
          ImprimirOPrevisualizarTicket(FPreview, Ticket,
            Ticket.ObtenerComandos, sRutaPdf, ANombreImpresora);
          if (ARutasPdf <> nil) and FileExists(sRutaPdf) then
            ARutasPdf.Add(sRutaPdf);
          Result := True;
        finally
          FreeAndNil(Ticket);
        end;
      except
        on E: Exception do
          MessageDlg_fza(
            Format(SAvisoTicketFastReport, [sFormato, E.Message]),
            mtWarning, [mbOK], 0);
      end;
    finally
      FreeAndNil(Formulario);
      FreeAndNil(DatosFactura);
    end;
  end;
end;

function CrearDatosImpresionFactura(
  AOwner: TComponent;
  AConexion: TUniConnection;
  const AParametrosCaja: IParametrosCaja): TdmFacturas;
begin
  Result := TdmFacturas.Create(AOwner);
  try
    Result.unqryFacPrint.Connection := AConexion;
    Result.unqryLinFacPrint.Connection := AConexion;
    Result.ConfigurarServicios(
      CrearServiciosFactura(
        AConexion,
        TRepositorioFacturas.Create(AConexion),
        CrearRepositorioLecturasFacturaUniDAC(AConexion),
        CrearPersistenciaFacturasUniDAC(AConexion),
        TRepositorioArticulosResolver.Create(
          AConexion,
          AParametrosCaja),
        CrearServicioVerifactuColaUniDAC(AConexion)));
  except
    FreeAndNil(Result);
    raise;
  end;
end;

procedure EditarFormatosTicket(
  AConexion: TUniConnection;
  const AParametrosCaja: IParametrosCaja);
var
  DatosFactura: TdmFacturas;
  Formulario: TfrmPrintFac;
begin
  Formulario := nil;
  DatosFactura := CrearDatosImpresionFactura(nil, AConexion, AParametrosCaja);
  try
    Formulario := TfrmPrintFac.Create(Application);
    Formulario.ConfigurarDataModule(DatosFactura);
    Formulario.ConfigurarDisenoTicketCaja(cPrefijoFormatoTicket);
    // Mismo flujo que el botón Editar: campos extra, selector y diseñador.
    Formulario.btnEditarClick(Formulario.btnEditar);
  finally
    FreeAndNil(Formulario);
    FreeAndNil(DatosFactura);
  end;
end;

end.
