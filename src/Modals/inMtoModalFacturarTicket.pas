{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoModalFacturarTicket                                      }
{    Tipo:       Formulario (Modal)                                            }
{ Versión:       2.0.0                                                         }
{   Fecha:       28/09/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Crea una factura NORMAL en sustitución de un ticket. Pide los datos con   }
{    el diálogo común de creación de documentos: cliente (búsqueda y alta      }
{    rápida), serie, número, fecha y forma de pago. El formulario no se        }
{    muestra: sólo aporta la conexión y los servicios heredados de TfrmBase.   }
{******************************************************************************}
unit inMtoModalFacturarTicket;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Vcl.Forms, cxMemo, cxButtons,
  inMtoFrmBase, inLibOpcionesDocumentoIntf,
  inLibFacturacionTicketPersistenciaIntf;

type
  TFacturarTicketResult = record
    Aceptado: Boolean;
    SerieNueva: string;
    NumeroNueva: string;
  end;

  TfrmModalFacturarTicket = class(TfrmBase)
  private
    FSerieTicket: string;
    FNumeroTicket: string;
    FEmpresa: string;
    FServicioFacturacion: IServicioFacturacionTicket;
    FPorPeriodo: Boolean;
    FDesde: TDateTime;
    FHasta: TDateTime;
    FTickets: TTicketsFacturacion;
    FPrestamos: TPrestamosFacturacion;
    FOpcionesRevision: TOpcionesDocumento;
    FResultadoRevision: TFacturarTicketResult;
    FMemoRevision: TcxMemo;
    FBotonEmitir: TcxButton;
    function BuscarCliente(var ACodigo, ADescripcion: string): Boolean;
    function AltaRapidaCliente(const AEmpresa: string;
      var ACodigo, ADescripcion: string): Boolean;
    function ResolverCliente(const ACodigo: string;
      out ADescripcion: string): Boolean;
    function ComprobarClienteFacturaNormal(
      const AOpciones: TOpcionesDocumento; out AMensaje: string): Boolean;
    function ComprobarFacturaNormal(
      const AOpciones: TOpcionesDocumento; out AMensaje: string): Boolean;
    function FormaPagoCliente(const ACliente: string): string;
    function Configurar(const AAlmacen: string;
      AFechaPropuesta: TDateTime = 0): TConfiguracionOpcionesDocumento;
    function CrearFacturaNormal(
      const AOpciones: TOpcionesDocumento): TFacturarTicketResult;
    function ConfigurarPeriodo: TConfiguracionOpcionesDocumento;
    function ComprobarPeriodo(const AOpciones: TOpcionesDocumento;
      out AMensaje: string): Boolean;
    procedure CrearBotonesRevision(APadre: TWinControl);
    function CrearRevision(out ATexto: TcxMemo): TfrmBase;
    procedure RefrescarRevision;
    procedure RecargarTicketsSeleccionados;
    procedure EmitirRevision(Sender: TObject);
    function SeleccionarTicket(const ATickets: TTicketsFacturacion;
      out AIndice: Integer): Boolean;
    function TicketSeleccionado(const ATicket: TTicketFacturacion): Boolean;
    procedure AnadirTicketSinCliente;
    procedure BuscarTicketSinCliente(Sender: TObject);
    procedure RetirarTicket(Sender: TObject);
    function SeleccionarPrestamo(out AIndice: Integer): Boolean;
    procedure RetirarPrestamo(Sender: TObject);
    procedure AnadirRevisionPrestamos(ATexto: TcxMemo);
    function RevisarYEmitirPeriodo(
      const AOpciones: TOpcionesDocumento): TFacturarTicketResult;
    function CrearFacturasPeriodo(
      const ASolicitud: TSolicitudFacturacionTicket): TFacturarTicketResult;
  public
    class function EjecutarPeriodo(
      AOwner: TComponent): TFacturarTicketResult;
    class function Ejecutar(
      AOwner: TComponent;
      const ASerieTicket: string;
      const ANumeroTicket: string;
      const AEmpresa: string;
      const AAlmacen: string;
      APuedeImprimir: Boolean;
      AFechaPropuesta: TDateTime = 0): TFacturarTicketResult;
  end;

implementation

uses
  inLibFormatoDocumento, UniDataFormatoDocumentoRepositorio,
  Data.DB, Datasnap.DBClient, System.UITypes, System.DateUtils, Vcl.Dialogs,
  Vcl.StdCtrls, cxGroupBox, inLibMensajesVcl,
  UniDataNumeracionDocumentos,
  inMtoGenSearch, inLibDocumentoFiscal, inLibFacturasValidacionCabecera,
  inLibMsgFacturas, inLibMsgVentas, inLibMsgOpcionesDocumento,
  inLibFacturasServiciosIntf,
  inLibVerifactuTipos, inLibVerifactu, inMtoModalImpFac,
  inLibVentasPantallaIntf,
  UniDataVentasPantallaComposicion, UniDataFacturacionTicketRepositorio,
  inLibClientesAltaRapida, inMtoModalAltaRapidaCliente,
  UniDataClientesAltaRapida, UniDataVerificacionNifRepositorio,
  inLibVerificacionNifAeat, inLibVerificacionNifRoi,
  inMtoModalOpcionesDocumento, UniDataOpcionesDocumentoRepositorio,
  inLibFacturasProformaIntf;

{$R *.dfm}

const
  CLAVE_CLIENTE = 'CLIENTE';

class function TfrmModalFacturarTicket.EjecutarPeriodo(
  AOwner: TComponent): TFacturarTicketResult;
var
  oContexto: TContextoFacturacionTicketVentasPantalla;
  oFormulario: TfrmModalFacturarTicket;
  oOpciones: TOpcionesDocumento;
begin
  Result := Default(TFacturarTicketResult);
  oFormulario := TfrmModalFacturarTicket.Create(AOwner);
  try
    oFormulario.FPorPeriodo := True;
    CrearContextoVentasPantalla(oFormulario.ConexionPrincipal,
      oFormulario.ParametrosApp, oFormulario.ParametrosCaja,
      oFormulario.RegistroLog, oContexto);
    oFormulario.FServicioFacturacion := oContexto.Facturacion;
    if TfrmModalOpcionesDocumento.Solicitar(AOwner,
      CrearLectorOpcionesDocumentoUniDAC(oFormulario.ConexionPrincipal),
      oFormulario.ConfigurarPeriodo, oOpciones) then
    begin
      oFormulario.FEmpresa := oOpciones.Empresa;
      Result := oFormulario.RevisarYEmitirPeriodo(oOpciones);
    end;
  finally
    FreeAndNil(oFormulario);
  end;
end;

function TfrmModalFacturarTicket.ConfigurarPeriodo:
  TConfiguracionOpcionesDocumento;
var
  oPeriodicidad, oMes, oAnyo: TCampoAdicionalOpcionesDocumento;
  iMes: Integer;
  dtPropuesta: TDateTime;
begin
  Result := Configurar('');
  Result.Titulo := SFacturacionSimplificadosTitulo;
  Result.Aviso := SFacturacionSimplificadosAviso;
  Result.Propuesta.Empresa := UbicacionSesion.Empresa;
  Result.Fijos := [];
  Result.Validar := ComprobarPeriodo;
  dtPropuesta := IncMonth(StartOfTheMonth(Date), -1);
  oPeriodicidad := Default(TCampoAdicionalOpcionesDocumento);
  oPeriodicidad.Clave := 'PERIODICIDAD';
  oPeriodicidad.Etiqueta := SFacturacionSimplificadosPeriodicidad;
  oPeriodicidad.Clase := ccaLista;
  oPeriodicidad.Valor := 'M';
  SetLength(oPeriodicidad.Elementos, 2);
  oPeriodicidad.Elementos[0].Codigo := 'M';
  oPeriodicidad.Elementos[0].Nombre := SFacturacionSimplificadosMensual;
  oPeriodicidad.Elementos[1].Codigo := 'T';
  oPeriodicidad.Elementos[1].Nombre := SFacturacionSimplificadosTrimestral;
  oMes := Default(TCampoAdicionalOpcionesDocumento);
  oMes.Clave := 'MES';
  oMes.Etiqueta := SFacturacionSimplificadosMes;
  oMes.Clase := ccaLista;
  oMes.Valor := IntToStr(MonthOf(dtPropuesta));
  SetLength(oMes.Elementos, 12);
  for iMes := 1 to 12 do
  begin
    oMes.Elementos[iMes - 1].Codigo := IntToStr(iMes);
    oMes.Elementos[iMes - 1].Nombre := Format('%.2d', [iMes]);
  end;
  oAnyo := Default(TCampoAdicionalOpcionesDocumento);
  oAnyo.Clave := 'ANYO';
  oAnyo.Etiqueta := SFacturacionSimplificadosAnyo;
  oAnyo.Clase := ccaTexto;
  oAnyo.Valor := IntToStr(YearOf(dtPropuesta));
  oAnyo.LongitudMaxima := 4;
  Result.Propuesta.Adicionales := Result.Propuesta.Adicionales +
    [oPeriodicidad, oMes, oAnyo];
end;

function TfrmModalFacturarTicket.ComprobarPeriodo(
  const AOpciones: TOpcionesDocumento; out AMensaje: string): Boolean;
var
  iMes, iAnyo, iMeses: Integer;
begin
  AMensaje := '';
  iMes := StrToIntDef(AOpciones.Adicional('MES'), 0);
  iAnyo := StrToIntDef(AOpciones.Adicional('ANYO'), 0);
  if (iMes < 1) or (iMes > 12) or (iAnyo < 1900) or
     (iAnyo > 9998) then
    AMensaje := SFacturacionSimplificadosPeriodoInvalido
  else
  begin
    iMeses := 1;
    if AOpciones.Adicional('PERIODICIDAD') = 'T' then
    begin
      iMes := ((iMes - 1) div 3) * 3 + 1;
      iMeses := 3;
    end;
    FDesde := EncodeDate(iAnyo, iMes, 1);
    FHasta := IncMonth(FDesde, iMeses) - 1;
    if FHasta >= Date then
      AMensaje := SFacturacionSimplificadosPeriodoAbierto
    else if (Trunc(AOpciones.Fecha) < FHasta) or
            (Trunc(AOpciones.Fecha) > Date) then
      AMensaje := SFacturacionSimplificadosFechaInvalida
    else
      AMensaje := ErrorFechaFacturaSustitucionTicket(
        AOpciones.Fecha, FHasta, Date);
    if AMensaje = '' then
      AMensaje := ErrorTrimestreFacturaTickets(AOpciones.Fecha, FDesde);
    if AMensaje = '' then
      ComprobarClienteFacturaNormal(AOpciones, AMensaje);
  end;
  Result := AMensaje = '';
end;

procedure TfrmModalFacturarTicket.CrearBotonesRevision(
  APadre: TWinControl);
var
  oEmitir, oCancelar, oBuscar, oRetirar: TcxButton;
begin
  oEmitir := TcxButton.Create(APadre);
  oEmitir.Parent := APadre;
  oEmitir.Align := alRight;
  oEmitir.Width := ScaleValue(180);
  oEmitir.Caption := SFacturacionSimplificadosEmitir;
  oEmitir.OnClick := EmitirRevision;
  FBotonEmitir := oEmitir;
  oCancelar := TcxButton.Create(APadre);
  oCancelar.Parent := APadre;
  oCancelar.Align := alRight;
  oCancelar.Width := ScaleValue(120);
  oCancelar.Caption := SFacturacionSimplificadosCancelar;
  oCancelar.Cancel := True;
  oCancelar.ModalResult := mrCancel;
  oBuscar := TcxButton.Create(APadre);
  oBuscar.Parent := APadre;
  oBuscar.Align := alLeft;
  oBuscar.Width := ScaleValue(220);
  oBuscar.Caption := SFacturacionSimplificadosBuscar;
  oBuscar.OnClick := BuscarTicketSinCliente;
  oRetirar := TcxButton.Create(APadre);
  oRetirar.Parent := APadre;
  oRetirar.Align := alLeft;
  oRetirar.Width := ScaleValue(140);
  oRetirar.Caption := SFacturacionSimplificadosRetirar;
  oRetirar.OnClick := RetirarTicket;
  oRetirar := TcxButton.Create(APadre);
  oRetirar.Parent := APadre;
  oRetirar.Align := alLeft;
  oRetirar.Width := ScaleValue(140);
  oRetirar.Caption := SFacturacionPrestamosRetirar;
  oRetirar.OnClick := RetirarPrestamo;
end;

function TfrmModalFacturarTicket.CrearRevision(
  out ATexto: TcxMemo): TfrmBase;
var
  oPie: TcxGroupBox;
begin
  Result := TfrmBase.Create(Self);
  Result.Caption := SFacturacionSimplificadosRevision;
  Result.Position := poScreenCenter;
  Result.Width := ScaleValue(900);
  Result.Height := ScaleValue(620);
  oPie := TcxGroupBox.Create(Result);
  oPie.PanelStyle.Active := True;
  oPie.Transparent := True;
  oPie.Parent := Result;
  oPie.Align := alBottom;
  oPie.Height := ScaleValue(48);
  CrearBotonesRevision(oPie);
  ATexto := TcxMemo.Create(Result);
  ATexto.Parent := Result;
  ATexto.Align := alClient;
  ATexto.Properties.ReadOnly := True;
  ATexto.Properties.ScrollBars := ssBoth;
  ATexto.Properties.WordWrap := False;
end;

procedure TfrmModalFacturarTicket.RefrescarRevision;
resourcestring
  SUnTicket = '1 ticket. Total factura: %s';
var
  oTexto: TcxMemo;
  oTicket: TTicketFacturacion;
  cTotal: Currency;
  sNumero: string;
begin
  oTexto := FMemoRevision;
  oTexto.Lines.BeginUpdate;
  try
    oTexto.Clear;
    oTexto.Lines.Add(SFacturacionSimplificadosCliente + ' ' +
      FOpcionesRevision.DescripcionAdicional(CLAVE_CLIENTE));
    oTexto.Lines.Add(Format(SFacturacionSimplificadosPeriodo,
      [DateToStr(FDesde), DateToStr(FHasta)]));
    oTexto.Lines.Add(SFacturacionSimplificadosFecha + ' ' +
      DateToStr(FOpcionesRevision.Fecha));
    oTexto.Lines.Add(SCaptionSerieOpcionesDocumento + ' ' +
      FOpcionesRevision.Serie);
    sNumero := FOpcionesRevision.Numero;
    if sNumero = '' then
      sNumero := SCaptionNumeroAutomaticoOpcionesDocumento;
    oTexto.Lines.Add(SCaptionNumeroOpcionesDocumento + ' ' + sNumero);
    oTexto.Lines.Add('');
    cTotal := 0;
    for oTicket in FTickets do
    begin
      oTexto.Lines.Add(Format(SFacturacionSimplificadosTotalTicket,
        [oTicket.Serie, oTicket.Numero, DateToStr(oTicket.Fecha),
        FormatCurr('#,##0.00', oTicket.Total)]));
      oTexto.Lines.Add(oTicket.Detalle);
      cTotal := cTotal + oTicket.Total;
    end;
    if Length(FTickets) = 1 then
      oTexto.Lines.Add(Format(SUnTicket, [FormatCurr('#,##0.00', cTotal)]))
    else
      oTexto.Lines.Add(Format(SFacturacionSimplificadosTotal,
        [Length(FTickets), FormatCurr('#,##0.00', cTotal)]));
    AnadirRevisionPrestamos(oTexto);
    FBotonEmitir.Enabled :=
      ((Length(FTickets) > 0) or (Length(FPrestamos) > 0)) and
      (Length(FTickets) <= MAX_TICKETS_FACTURA_F3);
    if Length(FTickets) > MAX_TICKETS_FACTURA_F3 then
      oTexto.Lines.Add(Format(SErrorMaxTicketsFacturaF3,
        [MAX_TICKETS_FACTURA_F3]));
  finally
    oTexto.Lines.EndUpdate;
  end;
end;


procedure TfrmModalFacturarTicket.RecargarTicketsSeleccionados;
var
  Disponibles, Seleccion: TTicketsFacturacion;
  Anterior, Actual: TTicketFacturacion;
begin
  Disponibles := FServicioFacturacion.ConsultarTicketsPeriodo(
    FOpcionesRevision.Empresa, FOpcionesRevision.Adicional(CLAVE_CLIENTE),
    FDesde, FHasta) + FServicioFacturacion.ConsultarTicketsSinCliente(
    FOpcionesRevision.Empresa, FDesde, FHasta);
  Seleccion := nil;
  // Conserva las decisiones de la revisión: no añade los tickets
  // retirados por el usuario ni otros que hayan aparecido entretanto.
  for Anterior in FTickets do
    for Actual in Disponibles do
      if (Actual.Serie = Anterior.Serie) and
         (Actual.Numero = Anterior.Numero) then
      begin
        Seleccion := Seleccion + [Actual];
        Break;
      end;
  FTickets := Seleccion;
end;

procedure TfrmModalFacturarTicket.EmitirRevision(Sender: TObject);
var
  Revision: TCustomForm;
begin
  Revision := GetParentForm(FBotonEmitir, False);
  FBotonEmitir.Enabled := False;
  try
    try
      FResultadoRevision := CrearFacturaNormal(FOpcionesRevision);
      if FResultadoRevision.Aceptado then
        Revision.ModalResult := mrOk;
    except
      on E: ETicketPeriodoDesactualizado do
      begin
        MessageDlg_fza(Revision, E.Message, mtWarning, [mbOK], 0);
        RecargarTicketsSeleccionados;
      end;
    end;
  finally
    if not FResultadoRevision.Aceptado then
      RefrescarRevision;
  end;
end;

function TfrmModalFacturarTicket.RevisarYEmitirPeriodo(
  const AOpciones: TOpcionesDocumento): TFacturarTicketResult;
var
  oRevision: TfrmBase;
begin
  Result := Default(TFacturarTicketResult);
  FResultadoRevision := Result;
  FOpcionesRevision := AOpciones;
  FTickets := FServicioFacturacion.ConsultarTicketsPeriodo(
    AOpciones.Empresa, AOpciones.Adicional(CLAVE_CLIENTE), FDesde, FHasta);
  FPrestamos := FServicioFacturacion.ConsultarPrestamosPeriodo(
    AOpciones.Empresa, AOpciones.Adicional(CLAVE_CLIENTE), FDesde, FHasta);
  oRevision := CrearRevision(FMemoRevision);
  try
    RefrescarRevision;
    if oRevision.ShowModal = mrOk then
      Result := FResultadoRevision;
  finally
    FMemoRevision := nil;
    FBotonEmitir := nil;
    FreeAndNil(oRevision);
  end;
end;

function TfrmModalFacturarTicket.SeleccionarTicket(
  const ATickets: TTicketsFacturacion; out AIndice: Integer): Boolean;
var
  oDatos: TClientDataSet;
  oBusqueda: TfrmMtoSearch;
  iIndice: Integer;
begin
  AIndice := -1;
  oDatos := TClientDataSet.Create(nil);
  oBusqueda := nil;
  try
    oDatos.FieldDefs.Add('Indice', ftInteger);
    oDatos.FieldDefs.Add('Serie', ftString, 20);
    oDatos.FieldDefs.Add('Numero', ftString, 20);
    oDatos.FieldDefs.Add('Fecha', ftDate);
    oDatos.FieldDefs.Add('Total', ftCurrency);
    oDatos.CreateDataSet;
    oDatos.LogChanges := False;
    oDatos.FieldByName('Indice').Visible := False;
    for iIndice := 0 to High(ATickets) do
      oDatos.AppendRecord([iIndice, ATickets[iIndice].Serie,
        ATickets[iIndice].Numero, ATickets[iIndice].Fecha,
        ATickets[iIndice].Total]);
    oDatos.ReadOnly := True;
    oDatos.First;
    oBusqueda := TfrmMtoSearch.Create(Self);
    oBusqueda.BuscarSoloColumnasVisibles := True;
    oBusqueda.ExigirFilaSeleccionada := True;
    oBusqueda.Name := 'frmMtoTicketsPeriodoSearch';
    oBusqueda.Caption := SFacturacionSimplificadosBuscar;
    oBusqueda.dsTablaG.DataSet := oDatos;
    oBusqueda.ProcesarPerfiles;
    oBusqueda.ShowModal;
    Result := (oBusqueda.sFicha = 'S') and not oDatos.IsEmpty;
    if Result then
      AIndice := oDatos.FieldByName('Indice').AsInteger;
  finally
    if Assigned(oBusqueda) then
      oBusqueda.dsTablaG.DataSet := nil;
    FreeAndNil(oBusqueda);
    FreeAndNil(oDatos);
  end;
end;

function TfrmModalFacturarTicket.TicketSeleccionado(
  const ATicket: TTicketFacturacion): Boolean;
var
  oTicket: TTicketFacturacion;
begin
  Result := False;
  for oTicket in FTickets do
    if (oTicket.Serie = ATicket.Serie) and
       (oTicket.Numero = ATicket.Numero) then
      Result := True;
end;

procedure TfrmModalFacturarTicket.BuscarTicketSinCliente(Sender: TObject);
begin
  AnadirTicketSinCliente;
end;

procedure TfrmModalFacturarTicket.AnadirTicketSinCliente;
var
  oDisponibles, oCandidatos: TTicketsFacturacion;
  oTicket: TTicketFacturacion;
  iIndice: Integer;
begin
  oDisponibles := FServicioFacturacion.ConsultarTicketsSinCliente(
    FOpcionesRevision.Empresa, FDesde, FHasta);
  oCandidatos := nil;
  for oTicket in oDisponibles do
    if not TicketSeleccionado(oTicket) then
      oCandidatos := oCandidatos + [oTicket];
  if Length(oCandidatos) = 0 then
    ShowMessage_fza(SFacturacionSimplificadosSinCandidatos)
  else if SeleccionarTicket(oCandidatos, iIndice) then
  begin
    FTickets := FTickets + [oCandidatos[iIndice]];
    RefrescarRevision;
  end;
end;

procedure TfrmModalFacturarTicket.RetirarTicket(Sender: TObject);
var
  iIndice, iMover: Integer;
begin
  if (Length(FTickets) > 0) and SeleccionarTicket(FTickets, iIndice) then
  begin
    for iMover := iIndice to High(FTickets) - 1 do
      FTickets[iMover] := FTickets[iMover + 1];
    SetLength(FTickets, Length(FTickets) - 1);
    RefrescarRevision;
  end;
end;

// Los préstamos no tienen ticket: van a una factura F1 aparte que, al
// emitirse, los cierra y queda cobrada.
procedure TfrmModalFacturarTicket.AnadirRevisionPrestamos(ATexto: TcxMemo);
var
  oPrestamo: TPrestamoFacturacion;
  cTotal: Currency;
begin
  if Length(FPrestamos) > 0 then
  begin
    cTotal := 0;
    ATexto.Lines.Add('');
    ATexto.Lines.Add(SFacturacionPrestamosTitulo);
    ATexto.Lines.Add('');
    for oPrestamo in FPrestamos do
    begin
      ATexto.Lines.Add(Format(SFacturacionPrestamosLinea,
        [DateToStr(oPrestamo.Fecha), FloatToStr(oPrestamo.Cantidad),
        oPrestamo.Descripcion, FormatCurr('#,##0.00', oPrestamo.Total)]));
      if oPrestamo.Anticipo <> 0 then
        ATexto.Lines.Add(Format(SFacturacionPrestamosAnticipo,
          [FormatCurr('#,##0.00', oPrestamo.Anticipo)]));
      cTotal := cTotal + oPrestamo.Total;
    end;
    ATexto.Lines.Add('');
    ATexto.Lines.Add(Format(SFacturacionPrestamosTotal,
      [Length(FPrestamos), FormatCurr('#,##0.00', cTotal)]));
  end;
end;

function TfrmModalFacturarTicket.SeleccionarPrestamo(
  out AIndice: Integer): Boolean;
var
  oDatos: TClientDataSet;
  oBusqueda: TfrmMtoSearch;
  iIndice: Integer;
begin
  AIndice := -1;
  oDatos := TClientDataSet.Create(nil);
  oBusqueda := nil;
  try
    oDatos.FieldDefs.Add('Indice', ftInteger);
    oDatos.FieldDefs.Add('Fecha', ftDate);
    oDatos.FieldDefs.Add('Articulo', ftString, 60);
    oDatos.FieldDefs.Add('Descripcion', ftString, 200);
    oDatos.FieldDefs.Add('Total', ftCurrency);
    oDatos.CreateDataSet;
    oDatos.LogChanges := False;
    oDatos.FieldByName('Indice').Visible := False;
    for iIndice := 0 to High(FPrestamos) do
      oDatos.AppendRecord([iIndice, FPrestamos[iIndice].Fecha,
        FPrestamos[iIndice].Sku, FPrestamos[iIndice].Descripcion,
        FPrestamos[iIndice].Total]);
    oDatos.ReadOnly := True;
    oDatos.First;
    oBusqueda := TfrmMtoSearch.Create(Self);
    oBusqueda.BuscarSoloColumnasVisibles := True;
    oBusqueda.ExigirFilaSeleccionada := True;
    oBusqueda.Name := 'frmMtoPrestamosPeriodoSearch';
    oBusqueda.Caption := SFacturacionPrestamosSeleccion;
    oBusqueda.dsTablaG.DataSet := oDatos;
    oBusqueda.ProcesarPerfiles;
    oBusqueda.ShowModal;
    Result := (oBusqueda.sFicha = 'S') and not oDatos.IsEmpty;
    if Result then
      AIndice := oDatos.FieldByName('Indice').AsInteger;
  finally
    if Assigned(oBusqueda) then
      oBusqueda.dsTablaG.DataSet := nil;
    FreeAndNil(oBusqueda);
    FreeAndNil(oDatos);
  end;
end;

procedure TfrmModalFacturarTicket.RetirarPrestamo(Sender: TObject);
resourcestring
  SNoHayPrestamos = 'No hay préstamos que retirar de esta revisión.';
var
  iIndice, iMover: Integer;
begin
  if Length(FPrestamos) = 0 then
    ShowMessage_fza(SNoHayPrestamos)
  else if SeleccionarPrestamo(iIndice) then
  begin
    for iMover := iIndice to High(FPrestamos) - 1 do
      FPrestamos[iMover] := FPrestamos[iMover + 1];
    SetLength(FPrestamos, Length(FPrestamos) - 1);
    RefrescarRevision;
  end;
end;

// Primero la F3 de los tickets y después la F1 de los préstamos, cada una
// en su transacción. Si la segunda falla, la primera ya está emitida y se
// avisa de ello sin perderla.
function TfrmModalFacturarTicket.CrearFacturasPeriodo(
  const ASolicitud: TSolicitudFacturacionTicket): TFacturarTicketResult;
var
  oSolicitud: TSolicitudFacturacionTicket;
  sNumeroTickets, sNumeroPrestamos, sResumen: string;
begin
  Result := Default(TFacturarTicketResult);
  sNumeroTickets := '';
  sNumeroPrestamos := '';
  if Length(FTickets) > 0 then
  begin
    oSolicitud := ASolicitud;
    oSolicitud.Tickets := FTickets;
    oSolicitud.Prestamos := nil;
    sNumeroTickets := FServicioFacturacion.CrearFactura(oSolicitud);
    Result.NumeroNueva := sNumeroTickets;
  end;
  if Length(FPrestamos) > 0 then
  begin
    oSolicitud := ASolicitud;
    oSolicitud.Tickets := nil;
    oSolicitud.Prestamos := FPrestamos;
    // El número manual, si lo hay, ya lo ha usado la factura de tickets.
    if sNumeroTickets <> '' then
      oSolicitud.NumeroManual := '';
    try
      sNumeroPrestamos :=
        FServicioFacturacion.CrearFacturaPrestamos(oSolicitud);
    except
      on E: Exception do
      begin
        if sNumeroTickets = '' then
          raise;
        ShowMessage_fza(Format(SFacturacionPrestamosErrorSegunda,
          [ASolicitud.SerieNueva, sNumeroTickets, E.Message]));
      end;
    end;
    if Result.NumeroNueva = '' then
      Result.NumeroNueva := sNumeroPrestamos;
  end;
  if (sNumeroTickets <> '') and (sNumeroPrestamos <> '') then
  begin
    sResumen := Format(SFacturacionPrestamosFacturaTickets,
      [sLineBreak, ASolicitud.SerieNueva, sNumeroTickets]) +
      Format(SFacturacionPrestamosFacturaPrestamos,
      [sLineBreak, ASolicitud.SerieNueva, sNumeroPrestamos]);
    ShowMessage_fza(Format(SFacturacionPrestamosEmitidas, [sResumen]));
  end;
  Result.SerieNueva := ASolicitud.SerieNueva;
  Result.Aceptado := Result.NumeroNueva <> '';
end;

class function TfrmModalFacturarTicket.Ejecutar(
  AOwner: TComponent;
  const ASerieTicket: string;
  const ANumeroTicket: string;
  const AEmpresa: string;
  const AAlmacen: string;
  APuedeImprimir: Boolean;
  AFechaPropuesta: TDateTime): TFacturarTicketResult;
resourcestring
  SPreguntaImprimirFactura = '¿Desea imprimir la factura?';
  SInfoFacturaCanjeEmitida =
    'Se ha emitido la factura %s\%s en sustitución del ticket %s\%s ' +
    'en modo fiscal %s (F3).';
var
  oContexto: TContextoFacturacionTicketVentasPantalla;
  oFormulario: TfrmModalFacturarTicket;
  oOpciones: TOpcionesDocumento;
  sFormatoDocumento, sAviso: string;
begin
  Result := Default(TFacturarTicketResult);
  oFormulario := TfrmModalFacturarTicket.Create(AOwner);
  try
    oFormulario.FSerieTicket := ASerieTicket;
    oFormulario.FNumeroTicket := ANumeroTicket;
    oFormulario.FEmpresa := AEmpresa;
    CrearContextoVentasPantalla(
      oFormulario.ConexionPrincipal,
      oFormulario.ParametrosApp,
      oFormulario.ParametrosCaja,
      oFormulario.RegistroLog,
      oContexto);
    oFormulario.FServicioFacturacion := oContexto.Facturacion;
    if not oFormulario.FServicioFacturacion.ResolverOrigenCanje(
      oFormulario.FSerieTicket, oFormulario.FNumeroTicket, AEmpresa) then
      ShowMessage_fza(SErrorOrigenCanjeNoDisponible)
    else if TfrmModalOpcionesDocumento.Solicitar(AOwner,
      CrearLectorOpcionesDocumentoUniDAC(oFormulario.ConexionPrincipal),
      oFormulario.Configurar(AAlmacen, AFechaPropuesta), oOpciones) then
    begin
      try
        Result := oFormulario.CrearFacturaNormal(oOpciones);
      except
        on E: EValidacionFactura do
          ShowMessage_fza(E.Message);
      end;
      if Result.Aceptado then
      begin
        sFormatoDocumento := CrearFormatoDocumentoLecturas(
          oFormulario.ConexionPrincipal).LeerFormatoEmpresa(AEmpresa);
        sAviso := FormatearMensajeDocumentos(sFormatoDocumento,
          SInfoFacturaCanjeEmitida,
          [Result.SerieNueva, Result.NumeroNueva, oFormulario.FSerieTicket,
           oFormulario.FNumeroTicket,
           ModoVerifactuTexto(oFormulario.ParametrosApp)]);
        if not APuedeImprimir then
          ShowMessage_fza(sAviso)
        else if MessageDlg_fza(sAviso + sLineBreak + sLineBreak +
          SPreguntaImprimirFactura, mtConfirmation, [mbYes, mbNo], 0,
          mbNo) = mrYes then
          TfrmPrintFac.MostrarPorReferencia(oFormulario,
            Result.SerieNueva, Result.NumeroNueva, True);
      end;
    end;
  finally
    oFormulario.FServicioFacturacion := nil;
    FreeAndNil(oFormulario);
  end;
end;

function TfrmModalFacturarTicket.FormaPagoCliente(
  const ACliente: string): string;
var
  oCliente: TClienteFacturacionTicket;
begin
  Result := FORMA_PAGO_FACTURA_CAJA;
  if Trim(ACliente) <> '' then
  begin
    oCliente := FServicioFacturacion.ConsultarCliente(ACliente);
    if oCliente.Existe and (Trim(oCliente.FormaPago) <> '') then
      Result := oCliente.FormaPago;
  end;
end;

// Propone la serie normal general de la empresa antes que la del almacén.
function TfrmModalFacturarTicket.Configurar(const AAlmacen: string;
  AFechaPropuesta: TDateTime): TConfiguracionOpcionesDocumento;
resourcestring
  SAvisoCanje = 'Se emitirá una factura en sustitución del ticket %s.';
var
  oTipo: TTipoOpcionesDocumento;
  oCliente: TCampoAdicionalOpcionesDocumento;
  sUltimoCliente: string;
begin
  oTipo := Default(TTipoOpcionesDocumento);
  oTipo.Codigo := 'FC';
  oTipo.Subtipo := 'NORMAL';
  oTipo.Nombre := SNombreFacturaVentaOpcionesDocumento;
  oCliente := Default(TCampoAdicionalOpcionesDocumento);
  oCliente.Clave := CLAVE_CLIENTE;
  oCliente.Etiqueta := SCaptionClienteOpcionesDocumento;
  oCliente.Clase := ccaBusqueda;
  oCliente.Obligatorio := True;
  oCliente.MensajeObligatorio := SErrorClienteBorradorNoSeleccionado;
  oCliente.LongitudMaxima := 20;
  oCliente.AlPrincipio := True;
  oCliente.Buscar := BuscarCliente;
  if PuedeAltaRapidaCliente(Permisos) then
    oCliente.Alta := AltaRapidaCliente;
  oCliente.Resolver := ResolverCliente;
  Result := Default(TConfiguracionOpcionesDocumento);
  Result.Titulo := STituloFacturacionTicketOpcionesDocumento;
  Result.Aviso := Format(SAvisoCanje,
    [FormatearDocumento(
      CrearFormatoDocumentoLecturas(ConexionPrincipal).LeerFormatoEmpresa(
        FEmpresa), FSerieTicket, FNumeroTicket)]);
  Result.Tipos := [oTipo];
  Result.Propuesta.Empresa := FEmpresa;
  Result.Propuesta.Almacen := AAlmacen;
  Result.Propuesta.Tipo := 'FC';
  Result.Propuesta.Fecha := Date;
  if AFechaPropuesta > 0 then
    Result.Propuesta.Fecha := DateOf(AFechaPropuesta);
  Result.Fijos := [codEmpresa];
  if not FPorPeriodo then
  begin
    FServicioFacturacion.LeerClienteTicket(FSerieTicket, FNumeroTicket,
      oCliente.Valor, oCliente.Descripcion);
    sUltimoCliente := oCliente.Valor;
    Result.Propuesta.FormaPago := FormaPagoCliente(sUltimoCliente);
    Result.FormaPagoAlCambiarAdicional :=
      function(const AOpciones: TOpcionesDocumento;
        out AFormaPago: string): Boolean
      var
        sCliente: string;
      begin
        sCliente := AOpciones.Adicional(CLAVE_CLIENTE);
        Result := not SameText(sCliente, sUltimoCliente);
        if Result then
        begin
          sUltimoCliente := sCliente;
          AFormaPago := FormaPagoCliente(sCliente);
        end;
      end;
  end;
  Result.Propuesta.Adicionales := [oCliente];
  Result.Visibles := [codEmpresa, codSerie, codNumero, codFecha,
    codFormaPago];
  Result.SerieSoloLista := True;
  Result.PermiteNumeroManual := True;
  Result.Validar := ComprobarFacturaNormal;
end;

function TfrmModalFacturarTicket.BuscarCliente(var ACodigo,
  ADescripcion: string): Boolean;
var
  oClientes: TDataSet;
  oConsulta: IConsultaClientesFacturacionTicket;
  oFormulario: TfrmMtoSearch;
begin
  oConsulta := FServicioFacturacion.ConsultarClientes;
  oClientes := oConsulta.DataSet;
  oFormulario := TfrmMtoSearch.Create(nil);
  try
    oFormulario.Name := 'frmMtoCliSearch';
    oFormulario.Caption := STituloBusquedaClientes;
    oFormulario.dsTablaG.DataSet := oClientes;
    oFormulario.ProcesarPerfiles;
    oFormulario.ShowModal;
    Result := oFormulario.sFicha = 'S';
    if Result then
    begin
      ACodigo := oClientes.FieldByName('Código').AsString;
      ADescripcion := oClientes.FieldByName('Razón Social').AsString;
    end;
  finally
    oFormulario.dsTablaG.DataSet := nil;
    FreeAndNil(oFormulario);
    oConsulta := nil;
  end;
end;

function TfrmModalFacturarTicket.AltaRapidaCliente(const AEmpresa: string;
  var ACodigo, ADescripcion: string): Boolean;
var
  oResultado: TResultadoAltaRapidaCliente;
begin
  oResultado := TfrmModalAltaRapidaCliente.Ejecutar(Self,
    CrearAltaRapidaClientesUniDAC(ConexionPrincipal),
    CrearServicioVerificacionNifAeat(ConexionPrincipal,
      ParametrosApp.GetString('appVerificacionNifUrl', cUrlVerificacionNifAeat)),
    AEmpresa, ParametrosApp.GetString('appVerificacionRoiUrl',
      cUrlVerificacionNifRoi));
  Result := oResultado.Aceptado;
  if Result then
  begin
    ACodigo := oResultado.Codigo;
    ADescripcion := oResultado.RazonSocial;
  end;
end;

function TfrmModalFacturarTicket.ResolverCliente(const ACodigo: string;
  out ADescripcion: string): Boolean;
var
  oCliente: TClienteFacturacionTicket;
begin
  oCliente := FServicioFacturacion.ConsultarCliente(ACodigo);
  Result := oCliente.Existe;
  ADescripcion := oCliente.RazonSocial;
end;

function TfrmModalFacturarTicket.ComprobarClienteFacturaNormal(
  const AOpciones: TOpcionesDocumento; out AMensaje: string): Boolean;
begin
  AMensaje := ErrorClienteFacturarTicket(FServicioFacturacion.ConsultarCliente(
    AOpciones.Adicional(CLAVE_CLIENTE)));
  Result := AMensaje = '';
end;

// La fecha va de la del ticket (y nunca antes del primer día del mismo
// trimestre del ejercicio anterior) a hoy; después, el cliente.
function TfrmModalFacturarTicket.ComprobarFacturaNormal(
  const AOpciones: TOpcionesDocumento; out AMensaje: string): Boolean;
resourcestring
  SConfirmarCanjeSinVencimientos =
    'La factura se emitirá sin vencimientos. Si el ticket ya está ' +
    'cobrado, elija una forma de pago al contado para evitar crear ' +
    'cobros pendientes.' + sLineBreak + sLineBreak +
    'Si queda pendiente la factura completa, puede registrar sus ' +
    'vencimientos en Ventas Mayor > Borradores > Efectos > Generar efectos.' +
    sLineBreak + sLineBreak;
  SResumenCanje =
    'Se emitirá una factura en sustitución del ticket %s.' + sLineBreak +
    'Cliente  %s - %s' + sLineBreak + 'NIF  %s' + sLineBreak +
    'Importe  %s' + sLineBreak + 'Serie  %s    Fecha  %s' +
    sLineBreak + sLineBreak;
  SPreguntaCanje = '¿Desea emitir la factura ahora?';
var
  Ticket: TTicketFacturacion;
  Cliente: TClienteFacturacionTicket;
  Codigo, Aviso: string;
begin
  Ticket := ResumenTicketCanje(ConexionPrincipal, FSerieTicket, FNumeroTicket);
  AMensaje := ErrorFechaFacturaSustitucionTicket(AOpciones.Fecha,
    Ticket.Fecha, Date);
  if Ticket.Fecha = 0 then
    AMensaje := SErrorOrigenCanjeNoDisponible;
  Codigo := AOpciones.Adicional(CLAVE_CLIENTE);
  if AMensaje = '' then
  begin
    Cliente := FServicioFacturacion.ConsultarCliente(Codigo);
    AMensaje := ErrorClienteFacturarTicket(Cliente);
  end;
  Result := AMensaje = '';
  if Result then
  begin
    Aviso := Format(SResumenCanje, [FormatearDocumento(
      CrearFormatoDocumentoLecturas(ConexionPrincipal).LeerFormatoEmpresa(
        FEmpresa), FSerieTicket, FNumeroTicket), Codigo, Cliente.RazonSocial,
      Cliente.Nif, FormatCurr('#,##0.00 €', Ticket.Total), AOpciones.Serie,
      DateToStr(AOpciones.Fecha)]);
    if FServicioFacturacion.FormaPagoAplazada(AOpciones.FormaPago) then
      Aviso := Aviso + SConfirmarCanjeSinVencimientos;
    Result := MessageDlg_fza(Aviso + SPreguntaCanje,
      mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes;
  end;
end;

function TfrmModalFacturarTicket.CrearFacturaNormal(
  const AOpciones: TOpcionesDocumento): TFacturarTicketResult;
var
  oSolicitud: TSolicitudFacturacionTicket;
begin
  oSolicitud := Default(TSolicitudFacturacionTicket);
  oSolicitud.SerieNueva := AOpciones.Serie;
  oSolicitud.Cliente := AOpciones.Adicional(CLAVE_CLIENTE);
  oSolicitud.Fecha := AOpciones.Fecha;
  oSolicitud.Empresa := FEmpresa;
  oSolicitud.SerieTicket := FSerieTicket;
  oSolicitud.NumeroTicket := FNumeroTicket;
  oSolicitud.Usuario := IdentidadSesion.Usuario;
  oSolicitud.NumeroManual := AOpciones.Numero;
  oSolicitud.FormaPago := AOpciones.FormaPago;
  if FPorPeriodo then
  begin
    oSolicitud.FechaDesde := FDesde;
    oSolicitud.FechaHasta := FHasta;
  end;
  PrepararNumeracionDocumento(ConexionPrincipal, dnFactura,
    FEmpresa, oSolicitud.SerieNueva, oSolicitud.Usuario,
    oSolicitud.NumeroManual, RegistroLog,
    function(AMensaje: string): Boolean
    begin
      Result := MessageDlg_fza(AMensaje, mtConfirmation,
        [mbYes, mbNo], 0) = mrYes;
    end);
  if FPorPeriodo then
    Result := CrearFacturasPeriodo(oSolicitud)
  else
  begin
    Result.NumeroNueva := FServicioFacturacion.CrearFactura(oSolicitud);
    Result.SerieNueva := AOpciones.Serie;
    Result.Aceptado := True;
  end;
end;

end.
