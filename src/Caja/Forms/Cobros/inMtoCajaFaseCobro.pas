{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoCajaFaseCobro                                            }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Formulario de la fase de cobro de caja (TPV).                             }
{    Calcula totales, gestiona formas de pago, vales y tickets.                }
{******************************************************************************}
unit inMtoCajaFaseCobro;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Menus, System.Actions, Vcl.ActnList,
  Data.DB, Math,
  // Componentes DevExpress
  cxGraphics, cxControls, cxLookAndFeels, cxLookAndFeelPainters, cxContainer,
  cxEdit, dxSkinsCore, cxTextEdit, cxMaskEdit, cxSpinEdit, cxCurrencyEdit,
  cxLabel, cxButtons, cxGroupBox, cxStyles, cxCustomData, cxFilter, cxData,
  cxDataStorage, cxNavigator, cxDBData, cxGridLevel, cxClasses,
  cxGridCustomView, cxGridCustomTableView, cxGridTableView, cxGridDBTableView,
  cxGrid, cxDropDownEdit, dxDateRanges, dxScrollbarAnnotations,
  cxCheckBox,
  // Acceso a Datos y Librerías Propias
  VirtualTable,
  inMtoFrmBase, inLibFacturas, inLibFaseCobro, inLibCajaTipos,
  inLibFaseCobroPersistenciaIntf, inLibLectorScanner,
  inMtoCajaReferenciaPago, System.UITypes, dxGDIPlusClasses, cxImage,
  inLibInformesCajaPersistenciaIntf, inLibCajaPantallaInyeccion,
  inLibTpvMvcIntf, inLibCajaSubsanacionIntf, inLibCajaVentanasIntf,
  JvComponentBase, JvEnterTab, cxLocalization;

type
  TTipoImpresionTicket = inLibCajaTipos.TTipoImpresionVenta;
  TEntradaFaseCobro = record
    CodigoEmpresa: string;
    CodigoAlmacen: string;
    CodigoCaja: string;
    EmpresaEmisora: string;
    AlmacenEmision: string;
    CajaEmision: string;
    Fecha: TDateTime;
    CodigoCliente: string;
    EmailCliente: string;
    NifCliente: string;
    CodigoPaisCliente: string;
    NombrePaisCliente: string;
    RectificaA: string;
    HayLineasDeposito: Boolean;
    // Ticket de origen de la devolución o rectificación (FZ-363)
    EmpresaOrigen: string;
    SerieOrigen: string;
    NumeroOrigen: string;
  end;
  TResultadoFaseCobro = record
    TipoImpresion: TTipoImpresionTicket;
    SerieDocumento: string;
    SerieFactura: string;
    FechaFactura: TDateTime;
    NumeroManual: string;
    DatosCobro: TDatosFaseCobro;
  end;
  TfrmMtoCajaFaseCobro = class(TfrmBase, IAtajoCajonCobro)
    pnlPrincipal: TPanel;
    pnlIzquierdo: TPanel;
    pnlDerecho: TPanel;
    dsFormasPago: TDataSource;
    txtTotalPagar: TcxCurrencyEdit;
    txtPendienteCobro: TcxCurrencyEdit;
    txtCantidadLineas: TcxTextEdit;
    txtBrutoLineas: TcxCurrencyEdit;
    txtPorcenDtoLineal: TcxTextEdit;
    txtTotalDtoLineal: TcxCurrencyEdit;
    txtPorcenDtoGlobal: TcxCurrencyEdit;
    txtDtoGlobal: TcxCurrencyEdit;
    lblNumDoc: TcxLabel;
    edtNumeroDoc: TcxTextEdit;
    cbbSERIE_FAC: TcxComboBox;
    pnlCuenta: TPanel;
    lblPendienteCobro: TcxLabel;
    lblImporteACuenta: TcxLabel;
    txtDejarCuenta: TcxCurrencyEdit;
    txtPendienteCuenta: TcxCurrencyEdit;
    pnlCambioVales: TPanel;
    lblValeEmitido: TcxLabel;
    lblValeRecogido: TcxLabel;
    txtValeRecogido: TcxCurrencyEdit;
    txtValeEmitido: TcxCurrencyEdit;
    txtCambio: TcxCurrencyEdit;
    cxgrdFormasPago: TcxGrid;
    dbtvFormasPago: TcxGridDBTableView;
    dbmAtajoCobro: TcxGridDBColumn;
    dbmImporte: TcxGridDBColumn;
    btnSinTicket: TcxButton;
    btnF11: TcxButton;
    btnConTicket: TcxButton;
    btnF12: TcxButton;
    btnSinPrecios: TcxButton;
    btnF10: TcxButton;
    btnDeposito: TcxButton;
    btnF7: TcxButton;
    btnFactura: TcxButton;
    btnF8: TcxButton;
    btnBuscarVale: TcxButton;
    btnF6: TcxButton;
    btnMasDatos: TcxButton;
    btnF2: TcxButton;
    btnAtras: TcxButton;
    btnValePromocional: TcxButton;
    btnESC: TcxButton;
    alFaseCobro: TActionList;
    actSalir: TAction;
    pnlLogoLeft: TPanel;
    pnlContenedor: TPanel;
    pnlFormasPago: TPanel;
    pnlTotales: TPanel;
    lblImporteDtoLineal: TcxLabel;
    lblImporteTotalAPagar: TcxLabel;
    lblDescuento: TcxLabel;
    lblSuma: TcxLabel;
    // Edits de Importes
    cxgrdlvlFormasPago: TcxGridLevel;
    // Columnas Grid
    cxgrdbclmnCodigo: TcxGridDBColumn;
    dbmDescripcion: TcxGridDBColumn;
    // Panel Inferior (Totales finales)
    lblPendienteCobroAlt: TcxLabel;
    lblDevolucionCambio: TcxLabel;
    styRepoCobro: TcxStyleRepository;
    styCobroLine: TcxStyle;
    dbtvFormasPagoESDIVISA_FORMA_PAGO_CFP: TcxGridDBColumn;
    dbtvFormasPagoESCRIPTO_FORMA_PAGO_CFP: TcxGridDBColumn;
    dbtvFormasPagoESIMPORTE_DIVISA: TcxGridDBColumn;
    actBuscarVale: TAction;
    actSinTicket: TAction;
    actConTicket: TAction;
    actSinPrecios: TAction;
    actDepositoCliente: TAction;
    actFactura: TAction;
    cxImage1: TcxImage;
    imgEnviarEmail: TImage;
    chkEnviarEmail: TcxCheckBox;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure dbmImportePropertiesEditValueChanged(Sender: TObject);
    procedure dbmImportePropertiesValidate(Sender: TObject;
      var DisplayValue: Variant; var ErrorText: TCaption;
      var Error: Boolean);
    procedure btnAtrasClick(Sender: TObject);
    procedure txtPorcenDtoGlobalPropertiesChange(Sender: TObject);
    procedure txtPorcenDtoGlobalPropertiesValidate(Sender: TObject;
      var DisplayValue: Variant; var ErrorText: TCaption;
      var Error: Boolean);
    procedure txtTotalPagarPropertiesChange(Sender: TObject);
    procedure txtTotalPagarPropertiesValidate(Sender: TObject;
      var DisplayValue: Variant; var ErrorText: TCaption;
      var Error: Boolean);
    procedure FormDestroy(Sender: TObject);
    procedure actSalirExecute(Sender: TObject);
    procedure btnESCClick(Sender: TObject);
    procedure dbmImporteGetDisplayText(Sender: TcxCustomGridTableItem;
      ARecord: TcxCustomGridRecord; var AText: string);
    procedure txtValeEmitidoExit(Sender: TObject);
    procedure txtValeEmitidoKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure txtValeEmitidoMouseUp(Sender: TObject;
      Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure dbtvFormasPagoEditChanged(Sender: TcxCustomGridTableView;
      AItem: TcxCustomGridTableItem);
    procedure btnBuscarValeClick(Sender: TObject);
    procedure btnF6Click(Sender: TObject);
    procedure dbtvFormasPagoEditing(Sender: TcxCustomGridTableView;
      AItem: TcxCustomGridTableItem; var AAllow: Boolean);
    procedure actBuscarValeExecute(Sender: TObject);
    procedure btnSinTicketClick(Sender: TObject);
    procedure btnConTicketClick(Sender: TObject);
    procedure btnSinPreciosClick(Sender: TObject);
    procedure btnF7Click(Sender: TObject);
    procedure actSinTicketExecute(Sender: TObject);
    procedure actConTicketExecute(Sender: TObject);
    procedure actSinPreciosExecute(Sender: TObject);
    procedure actDepositoClienteExecute(Sender: TObject);
    procedure btnDepositoClick(Sender: TObject);
    procedure btnFacturaClick(Sender: TObject);
    procedure actFacturaExecute(Sender: TObject);
    procedure chkEnviarEmailPropertiesEditValueChanged(Sender: TObject);
  private
    FTipoImpresion: TTipoImpresionTicket;
    // Rótulo de «Imp dto. Lineal» ya traducido (FZ-ISSUE-1138).
    FCaptionDtoLineal: string;
    FOrigenDescuento: string;
    FImporteOrigenDescuento: Currency;
    // Fila de la tarifa y los descuentos de línea cuando una promoción o un
    // vale rebaja además la venta (FZ-ISSUE-3066).
    FEtiquetaOtrosDescuentos: TcxLabel;
    FPorcentajeOtrosDescuentos: TcxTextEdit;
    FImporteOtrosDescuentos: TcxCurrencyEdit;
    FDatosCobro: TDatosFaseCobro;
    FRepositorioPersistencia: IRepositorioFaseCobro;
    FRepositorioVales: IRepositorioInformesCaja;
    FMemTablePagos: TVirtualTable;
    FLectorImporte: TLectorScanner;
    FCifrasPago: Integer;
    FActualizandoDescuento: Boolean;
    FEditorDescuentoActual: TcxCurrencyEdit;
    FEmailEnvio: string;
    FActualizandoEmail: Boolean;
    FCodigoEmpresa: string;
    FEmpresaEmisora: string;
    FAlmacenEmision: string;
    FCajaEmision: string;
    FCodigoCliente: string;
    FEmailCliente: string;
    FNifCliente: string;
    FCodigoPaisCliente: string;
    FNombrePaisCliente: string;
    FSerieFactura: string;
    FFechaFactura: TDateTime;
    FNumeroManual: string;
    FRectificaA: string;
    FCodigoAlmacen: string;
    FCodigoCaja: string;
    FFecha: TDate;
    FHayLineasDeposito: Boolean;
    FEmpresaOrigen: string;
    FSerieOrigen: string;
    FNumeroOrigen: string;
    FModoSubsanacion: Boolean;
    FPagosSubsanacion: TPagosSubsanacionCaja;
    FPagosFijosSubsanacion: TPagosSubsanacionCaja;
    // FZ-ISSUE-369: totales recalculados como factura completa (F8).
    FTotalesComoFactura: Boolean;
    // Parámetro vgerUsarValesCobro: sin vales se ocultan su botón y su
    // panel, y la rejilla de formas de pago ocupa el hueco.
    FUsarVales: Boolean;
    FAtajosCobro: TArray<string>;
    FTopRejillaConVales: Integer;
    FAltoRejillaConVales: Integer;
    // Tarjetas que sustituyen en pantalla a pnlCuenta y pnlCambioVales
    // (ConvertirPanelEnTarjetaCaja deja oculto el panel original).
    FTarjetaCuenta: TControl;
    FTarjetaVales: TControl;
    procedure AjustarVisibilidadVales;
    procedure ColocarBotonesCobro;
    procedure PrepararModoSubsanacion;
    function RecalcularTotalesComoTipo(
      const ATipoFactura: string): Boolean;
    function RecalcularTotalesComoTicket: Boolean;
    procedure ConfirmarCobroTpv(ATipo: TTipoImpresionVenta);
    procedure ConfirmarFacturaTpv;
    procedure DejarEnCuentaTpv(Sender: TObject);
    function AutorizarEmisionActual: Boolean;
    function RecalcularComoFacturaTpv: Boolean;
    function SolicitarDocumentoFacturaTpv: Boolean;
    procedure AceptarFacturaTpv;
    procedure AvisarRechazoFacturaTpv(ARechazo: TRechazoFacturaTpv);
    procedure AvisarRechazoCreditoTpv(ARechazo: TRechazoCreditoTpv);
    function EstablecerCreditoTpv: Boolean;
    procedure AceptarCobroTpv(ATipo: TTipoImpresionVenta);
    function ValidarCobroSubsanacion: Boolean;
    function PedirContactoApartado: Boolean;
    function ValidaryConfirmar:boolean;
    function ValidarDepositoCredito: Boolean;
    function ConfirmarAplicacionDevolucion(AImporte,
      AFinanciado: Currency): Boolean;
    function ConfirmarEditoresCobro: Boolean;
    function PuedeEmitir(const ASerie: string; AFecha: TDateTime): Boolean;
    function SerieAdmiteFecha(var ASerie: string;
      AFecha: TDateTime; const ASubtipo: string): Boolean;
    procedure AvisarSiNumeracionConHuecos(const ASerie: string);
    function NumeroManualIntroducido: string;
    function ValidarHuecoManual(const ASerie, ANumero: string;
      out ANumeroFmt: string): Boolean;
    procedure CargarFormasPago;
    procedure AplicarValesOrigenSiProcede;
    procedure ConfirmarValeEmitido;
    function ActualizarImportesDevolucion: Boolean;
    procedure MostrarDescuentoLineal(ABruto, ADescuento,
                                     ATotal: Currency);
    procedure RotularOrigenDescuento;
    procedure SepararOtrosDescuentos(ABruto, AImporte: Currency);
    procedure ColocarFilasTotales;
    function SeriesEmision(const ASubtipo: string;
      AFecha: TDateTime): TSeriesFaseCobro;
    procedure CargarComboSeries;
    procedure AjustarFormatoEditorActivo;
    procedure ActualizarInterfaz;
    function PuedeOfrecerCredito: Boolean;
    procedure ActualizarBotonesCreditoYBorrador;
    procedure ActualizarImportesDescuento;
    function PuedeAplicarDescuentoGlobal: Boolean;
    procedure PrevisualizarPorcentaje(APorcentaje: Currency);
    function ConfirmarEditoresDescuento: Boolean;
    procedure ConfigurarTablaVirtual;
    procedure RechazarEtiqueta(Sender: TObject; const ACodigo: string);
    procedure FiltrarLecturaPago(var Msg: TMsg; var Tratado: Boolean);
    procedure ConfigurarModoDevolucion;
    procedure ConfigurarModoCobroNormal;
    procedure RellenarPendienteEnFormaActual;
    procedure EscribirImporteEnFormaActual(AImporte: Double;
      ADesdeAtajo: Boolean = False);
    procedure AnularImporteEnFormaActual;
    procedure MemTablePagosAfterPost(DataSet: TDataSet);
    procedure FMemTablePagosBeforePost(DataSet: TDataSet);
    procedure AplicarEstiloCaja;
    procedure PulsarTotales(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure DibujarIconoEmail;
    function GetEnviarEmail: Boolean;
  public
    function UsaF9EnCobro: Boolean;
    function IsShortCut(var Message: TWMKey): Boolean; override;
    constructor Create(
      AOwner: TComponent;
      const ADependencias: TDependenciasFaseCobro); reintroduce;
      overload;
    property DatosCobro: TDatosFaseCobro read FDatosCobro;
    property TipoImpresion: TTipoImpresionTicket read FTipoImpresion;
    property EnviarEmail: Boolean read GetEnviarEmail;
    property EmailEnvio: string read FEmailEnvio;
    // Promoción o vale que rebaja la venta; vacío si no hay.
    property OrigenDescuento: string read FOrigenDescuento
      write FOrigenDescuento;
    // Lo que rebaja ese origen, sin la tarifa ni los descuentos de línea.
    property ImporteOrigenDescuento: Currency read FImporteOrigenDescuento
      write FImporteOrigenDescuento;
    procedure Configurar(const AEntrada: TEntradaFaseCobro);
    procedure ConfigurarValePromocional(const ARotulo: string;
      AAlPedirVale: TNotifyEvent);
    // Subsanación: sólo cambia la forma de pago y conserva vales y deuda.
    // Los cambios de descuento requieren una factura rectificativa.
    procedure ConfigurarSubsanacion(const APagos: TPagosSubsanacionCaja;
      AHayLineasFijas: Boolean);
    function PagosSubsanacion: TPagosSubsanacionCaja;
    function ObtenerResultado: TResultadoFaseCobro;
    // FZ-ISSUE-369: si se cancela tras F8, la venta vuelve a calcularse
    // como ticket.
    procedure DeshacerTotalesFactura;
    procedure CargarDatosDesdeFactura(TotalesFactura: TFacturaTotales);
    procedure AlRecalcularDatos(Sender: TObject);
    function AlRequerirReferencia(AInfo: TFormaPagoInfo;
                                  ADatosActuales: TDatosReferencia): Boolean;
  end;

implementation

{$R *.dfm}

uses
  Vcl.AppEvnts, inLibMsgPresupuestos,
  dxCoreGraphics, inLibControladorVentaTpv,
  inLibTipoCantidad, inLibMensajesVcl, inLibRedondeo, inLibFaseCobroCalculo,
  UniDataFaseCobroRepositorio,
  inLibCarnetCliente,
  inMtoCajaSeleccionVale, inMtoModalOpcionesDocumento,
  inLibOpcionesDocumentoIntf, inLibMsgOpcionesDocumento,
  UniDataOpcionesDocumentoRepositorio, Uni,
     UniDataCaja, inLibDocumentoFiscal, inLibCorreoTickets, inLibMsgCaja,
  inLibCajaEstiloVcl, inLibMsgSubsanacionCaja, inLibMsgTickets,
  inLibAvisoHuecosNumeracion, inLibCajaParam, System.StrUtils,
  System.Types;

type
  TControlConRaton = class(TControl);

// FZ-ISSUE-3096. También durante los avisos de Cobro se puede seguir
// leyendo. Mantener el aviso y pedir otra lectura tras aceptarlo.
procedure AvisarCobro(const AMensaje: string; ATipo: TMsgDlgType = mtCustom);
begin
  AvisarConLector_fza(AMensaje, SReleerTrasPrecioPresupuesto, ATipo);
end;

// FormatFloat admite tres secciones: positivo, negativo y cero. Poniendo en
// la del cero un literal vacío ('' entre comillas simples) el importe a cero
// se ve en blanco, en vez de un 0,00 que hay que borrar antes de teclear.
function ConCeroEnBlanco(const AFormato: string): string;
begin
  Result := AFormato + ';-' + AFormato + ';' + #39#39;
end;

constructor TfrmMtoCajaFaseCobro.Create(
  AOwner: TComponent;
  const ADependencias: TDependenciasFaseCobro);
begin
  ADependencias.Validar;
  FRepositorioPersistencia := ADependencias.Persistencia;
  FRepositorioVales := ADependencias.Vales;
  inherited Create(AOwner);
end;

procedure TfrmMtoCajaFaseCobro.Configurar(
  const AEntrada: TEntradaFaseCobro);
begin
  FCodigoEmpresa := AEntrada.CodigoEmpresa;
  FCodigoAlmacen := AEntrada.CodigoAlmacen;
  FCodigoCaja := AEntrada.CodigoCaja;
  if Trim(AEntrada.EmpresaEmisora) = '' then
  begin
    FEmpresaEmisora := FCodigoEmpresa;
    FAlmacenEmision := FCodigoAlmacen;
    FCajaEmision := FCodigoCaja;
  end
  else
  begin
    FEmpresaEmisora := AEntrada.EmpresaEmisora;
    FAlmacenEmision := AEntrada.AlmacenEmision;
    FCajaEmision := AEntrada.CajaEmision;
  end;
  FUsarVales := UsarValesCobro(ParametrosCaja);
  FDatosCobro.RestriccionVales := TRestriccionCanjeVale.Crear(
    ParametrosCaja.GetString('vgerAmbitoCanjeVale', 'TODOS'),
    FCodigoEmpresa, FCodigoAlmacen, FCodigoCaja);
  FFecha := AEntrada.Fecha;
  FCodigoCliente := AEntrada.CodigoCliente;
  FEmailCliente := AEntrada.EmailCliente;
  FNifCliente := AEntrada.NifCliente;
  FCodigoPaisCliente := AEntrada.CodigoPaisCliente;
  FNombrePaisCliente := AEntrada.NombrePaisCliente;
  FRectificaA := AEntrada.RectificaA;
  FHayLineasDeposito := AEntrada.HayLineasDeposito;
  FEmpresaOrigen := AEntrada.EmpresaOrigen;
  FSerieOrigen := AEntrada.SerieOrigen;
  FNumeroOrigen := AEntrada.NumeroOrigen;
end;

procedure TfrmMtoCajaFaseCobro.ConfigurarSubsanacion(
  const APagos: TPagosSubsanacionCaja; AHayLineasFijas: Boolean);
var
  oPago: TPagoSubsanacionCaja;
begin
  FModoSubsanacion := True;
  FPagosSubsanacion := nil;
  FPagosFijosSubsanacion := nil;
  for oPago in APagos do
    if MatchText(Trim(oPago.FormaPago), ['VALE', 'DEUDA']) then
      FPagosFijosSubsanacion := FPagosFijosSubsanacion + [oPago]
    else
      FPagosSubsanacion := FPagosSubsanacion + [oPago];
  FHayLineasDeposito := FHayLineasDeposito or AHayLineasFijas;
end;

procedure TfrmMtoCajaFaseCobro.PrepararModoSubsanacion;
var
  oControl: TControl;
  oPago: TPagoSubsanacionCaja;
  sCodigo: string;
  dRestante, dImporte, dVales: Currency;
  i: Integer;
begin
  Caption := SSubsanacionTituloSoloCobro;
  for oControl in TArray<TControl>.Create(btnSinPrecios,
    btnDeposito, btnFactura, btnBuscarVale, btnMasDatos, chkEnviarEmail,
    imgEnviarEmail, cbbSERIE_FAC, edtNumeroDoc, lblNumDoc,
    FTarjetaCuenta) do
    oControl.Visible := False;
  ColocarBotonesCobro;
  btnConTicket.Caption := SSubsanacionBoton;
  // F11 también subsana: graba la corrección sin reimprimir el ticket.
  btnSinTicket.Caption := SSubsanacionBotonSinTicket;
  FMemTablePagos.DisableControls;
  try
    // Cualquier forma de pago (divisas, criptomonedas y bonos incluidos)
    // salvo vales y deuda: los del ticket se conservan y no se añaden.
    FMemTablePagos.First;
    while not FMemTablePagos.Eof do
    begin
      sCodigo := FMemTablePagos.FieldByName('CODIGO_FP_CFP').AsString;
      if MatchText(sCodigo, ['VALE', 'DEUDA']) then
        FMemTablePagos.Delete
      else
        FMemTablePagos.Next;
    end;
    dVales := 0;
    for oPago in FPagosFijosSubsanacion do
      dVales := dVales + oPago.Importe;
    FDatosCobro.EstablecerValesFijos(dVales);
    // Los cobros vigentes se precargan hasta el total corregido: si bajó,
    // se recortan en orden; si subió, la diferencia va al último.
    dRestante := FDatosCobro.ImporteTotalPagar - dVales;
    for i := 0 to High(FPagosSubsanacion) do
    begin
      oPago := FPagosSubsanacion[i];
      dImporte := Min(oPago.Importe, dRestante);
      if i = High(FPagosSubsanacion) then
        dImporte := dRestante;
      if (dImporte > 0) and FMemTablePagos.Locate('CODIGO_FP_CFP',
        oPago.FormaPago, [loCaseInsensitive]) then
      begin
        dRestante := dRestante - dImporte;
        FMemTablePagos.Edit;
        FMemTablePagos.FieldByName('IMPORTE_ENTREGADO').AsFloat :=
          FMemTablePagos.FieldByName('IMPORTE_ENTREGADO').AsFloat +
          dImporte;
        if Trim(oPago.Referencia) <> '' then
          FMemTablePagos.FieldByName('REFERENCIA').AsString :=
            oPago.Referencia;
        // Divisa o cripto: se conserva la moneda y el importe entregado en
        // ella, en proporción si el cobro en euros se ha recortado.
        if Trim(oPago.CodigoDivisa) <> '' then
          FMemTablePagos.FieldByName('CODIGO_DIVISA').AsString :=
            oPago.CodigoDivisa;
        FMemTablePagos.FieldByName('RED_BLOCKCHAIN').AsString :=
          oPago.RedBlockchain;
        if oPago.FactorCambio > 0 then
          FMemTablePagos.FieldByName('FACTOR_CAMBIO').AsFloat :=
            oPago.FactorCambio;
        if (oPago.ImporteDivisa <> 0) and (oPago.Importe <> 0) then
        begin
          FMemTablePagos.FieldByName('IMPORTE_DIVISA').AsFloat :=
            FMemTablePagos.FieldByName('IMPORTE_DIVISA').AsFloat +
            oPago.ImporteDivisa * (dImporte / oPago.Importe);
          FMemTablePagos.FieldByName('ESIMPORTE_DIVISA').AsString := 'N';
        end;
        FMemTablePagos.Post;
      end;
    end;
    FMemTablePagos.First;
  finally
    FMemTablePagos.EnableControls;
  end;
end;

function TfrmMtoCajaFaseCobro.PedirContactoApartado: Boolean;
var
  oValores: array of string;
  oContacto: TContactoApartado;
begin
  // El cliente de Varios no identifica a nadie: el apartado guarda quién
  // se lleva las prendas para localizarle y para la copia de la prenda.
  SetLength(oValores, 2);
  oValores[0] := FDatosCobro.ContactoApartado.Nombre;
  oValores[1] := FDatosCobro.ContactoApartado.Telefono;
  Result := InputQuery_fza(
    STituloApartadoCaja,
    [SNombreContactoApartadoCaja, STelefonoContactoApartadoCaja],
    oValores,
    function(const AValores: array of string): Boolean
    begin
      Result := Trim(AValores[0]) <> '';
      if not Result then
        AvisarCobro(SErrorNombreContactoApartadoCaja)
      else if Trim(AValores[1]) = '' then
        Result := MessageDlg_fza(SPreguntaApartadoSinTelefono,
          mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes;
    end);
  if Result then
  begin
    oContacto.Nombre := oValores[0];
    oContacto.Telefono := oValores[1];
    FDatosCobro.EstablecerContactoApartado(oContacto);
  end;
end;

function TfrmMtoCajaFaseCobro.ValidarCobroSubsanacion: Boolean;
begin
  // Los vales del ticket ya están en ImporteValeRecogido; no se admiten
  // vales nuevos (ni el que se emitiría por exceso) ni dejar a cuenta.
  Result := (Abs(FDatosCobro.ImportePendiente) < 0.01) and
    (Abs(FDatosCobro.ImporteCambio) < 0.01) and
    (FDatosCobro.ImporteValeEmitido = 0) and
    (FDatosCobro.ImporteDejarCuenta = 0) and
    (FDatosCobro.ValesRecogidos.Count = 0);
  if not Result then
    AvisarCobro(SSubsanacionCobroExacto, mtError);
end;

function TfrmMtoCajaFaseCobro.PagosSubsanacion: TPagosSubsanacionCaja;
var
  oPago: TPagoSubsanacionCaja;
begin
  // Vales y deuda del ticket, tal cual, y los cobros de la rejilla.
  Result := Copy(FPagosFijosSubsanacion);
  FMemTablePagos.DisableControls;
  try
    FMemTablePagos.First;
    while not FMemTablePagos.Eof do
    begin
      oPago := Default(TPagoSubsanacionCaja);
      oPago.FormaPago :=
        FMemTablePagos.FieldByName('CODIGO_FP_CFP').AsString;
      oPago.Referencia := Trim(
        FMemTablePagos.FieldByName('REFERENCIA').AsString);
      oPago.Importe := RedondearDecimales(
        FMemTablePagos.FieldByName('IMPORTE_ENTREGADO').AsFloat -
        FMemTablePagos.FieldByName('IMPORTE_CAMBIO').AsCurrency, 2);
      oPago.CodigoDivisa :=
        FMemTablePagos.FieldByName('CODIGO_DIVISA').AsString;
      oPago.RedBlockchain :=
        FMemTablePagos.FieldByName('RED_BLOCKCHAIN').AsString;
      oPago.FactorCambio :=
        FMemTablePagos.FieldByName('FACTOR_CAMBIO').AsFloat;
      oPago.ImporteDivisa :=
        FMemTablePagos.FieldByName('IMPORTE_DIVISA').AsFloat;
      if oPago.Importe <> 0 then
        Result := Result + [oPago];
      FMemTablePagos.Next;
    end;
  finally
    FMemTablePagos.EnableControls;
  end;
end;

function TfrmMtoCajaFaseCobro.ObtenerResultado:
  TResultadoFaseCobro;
begin
  Result := Default(TResultadoFaseCobro);
  Result.TipoImpresion := FTipoImpresion;
  Result.SerieDocumento := Trim(cbbSERIE_FAC.Text);
  Result.SerieFactura := FSerieFactura;
  Result.FechaFactura := FFechaFactura;
  Result.NumeroManual := FNumeroManual;
  Result.DatosCobro := FDatosCobro;
end;

function TfrmMtoCajaFaseCobro.SeriesEmision(const ASubtipo: string;
  AFecha: TDateTime): TSeriesFaseCobro;
var
  Solicitud: TSolicitudSeriesFaseCobro;
begin
  Solicitud.CodigoEmpresa := FEmpresaEmisora;
  Solicitud.CodigoAlmacen := FAlmacenEmision;
  Solicitud.CodigoCaja := FCajaEmision;
  Solicitud.Fecha := Trunc(AFecha);
  Solicitud.Subtipo := ASubtipo;
  Result := FRepositorioPersistencia.ListarSeries(Solicitud);
end;

procedure TfrmMtoCajaFaseCobro.CargarComboSeries;
var
  Series: TSeriesFaseCobro;
  sSerie: string;
begin
  if FRectificaA <> '' then
    Series := SeriesEmision('RECTIFICATIVA', FFecha)
  else
    Series := SeriesEmision('SIMPLIFICADA', FFecha);
  cbbSERIE_FAC.Properties.Items.BeginUpdate;
  try
    cbbSERIE_FAC.Properties.Items.Clear;
    cbbSERIE_FAC.ItemIndex := -1;
    cbbSERIE_FAC.Text := '';
    for sSerie in Series do
    begin
      cbbSERIE_FAC.Properties.Items.Add(sSerie);
    end;
  finally
    cbbSERIE_FAC.Properties.Items.EndUpdate;
  end;
  if (cbbSERIE_FAC.Properties.Items.Count > 0) and
     (cbbSERIE_FAC.ItemIndex = -1) then
  begin
    cbbSERIE_FAC.ItemIndex := 0;
  end;
end;
procedure TfrmMtoCajaFaseCobro.ConfirmarCobroTpv(
  ATipo: TTipoImpresionVenta);
var
  oInteraccion: TInteraccionConfirmacionCobroTpv;
begin
  oInteraccion.ValidarCobro := ValidarYConfirmar;
  oInteraccion.ValidarSubsanacion := ValidarCobroSubsanacion;
  oInteraccion.RecalcularComoTicket := RecalcularTotalesComoTicket;
  oInteraccion.AutorizarEmision := AutorizarEmisionActual;
  oInteraccion.Aceptar := AceptarCobroTpv;
  TControladorVentaTpv.ConfirmarCobro(ATipo,
    FModoSubsanacion, oInteraccion);
end;

function TfrmMtoCajaFaseCobro.AutorizarEmisionActual: Boolean;
begin
  Result := PuedeEmitir(cbbSERIE_FAC.Text, FFecha);
end;

procedure TfrmMtoCajaFaseCobro.AceptarCobroTpv(
  ATipo: TTipoImpresionVenta);
begin
  FTipoImpresion := ATipo;
  ModalResult := mrOk;
end;

procedure TfrmMtoCajaFaseCobro.btnConTicketClick(Sender: TObject);
begin
  ConfirmarCobroTpv(tiConTicket);
end;

procedure TfrmMtoCajaFaseCobro.btnDepositoClick(Sender: TObject);
begin
  inherited;
  btnF7Click(Sender);
end;

const
  TIPO_FACTURA_COMPLETA_CAJA = 'NORMAL';
  TIPO_FACTURA_TICKET_CAJA = 'SIMPLIFICADA';

// El diálogo propone la serie normal de la empresa emisora.
function SolicitarSerieFechaFacturaCaja(AOwner: TComponent;
  AConexion: TUniConnection; const AEmpresa, AAlmacen: string;
  AFecha: TDateTime; const AListar: TListarSeriesOpcionesDocumento;
  out AOpciones: TOpcionesDocumento): Boolean;
var
  oConfig: TConfiguracionOpcionesDocumento;
  oTipo: TTipoOpcionesDocumento;
begin
  oTipo := Default(TTipoOpcionesDocumento);
  oTipo.Codigo := 'FC';
  oTipo.Subtipo := TIPO_FACTURA_COMPLETA_CAJA;
  oConfig := Default(TConfiguracionOpcionesDocumento);
  oConfig.Titulo := STituloFacturaCajaOpcionesDocumento;
  oConfig.Tipos := [oTipo];
  oConfig.Propuesta.Empresa := AEmpresa;
  oConfig.Propuesta.Almacen := AAlmacen;
  oConfig.Propuesta.Tipo := 'FC';
  oConfig.Propuesta.Fecha := Trunc(AFecha);
  oConfig.ListarSeriesPermitidas := AListar;
  oConfig.Visibles := [codEmpresa, codSerie, codFecha];
  oConfig.Fijos := [codEmpresa];
  oConfig.SerieSoloLista := True;
  Result := TfrmModalOpcionesDocumento.Solicitar(AOwner,
    CrearLectorOpcionesDocumentoUniDAC(AConexion), oConfig, AOpciones);
end;

procedure TfrmMtoCajaFaseCobro.btnFacturaClick(Sender: TObject);
begin
  ConfirmarFacturaTpv;
end;

procedure TfrmMtoCajaFaseCobro.ConfirmarFacturaTpv;
var
  oEstado: TEstadoFacturaTpv;
  oInteraccion: TInteraccionFacturaTpv;
begin
  oEstado.EsSubsanacion := FModoSubsanacion;
  oEstado.RectificaA := FRectificaA;
  oEstado.ImporteTotal := FDatosCobro.ImporteTotalPagar;
  oEstado.CodigoCliente := FCodigoCliente;
  oEstado.NifCliente := FNifCliente;
  oEstado.CodigoPais := FCodigoPaisCliente;
  oEstado.NombrePais := FNombrePaisCliente;
  oInteraccion.Avisar := AvisarRechazoFacturaTpv;
  oInteraccion.ValidarCobro := ValidarYConfirmar;
  oInteraccion.RecalcularComoFactura := RecalcularComoFacturaTpv;
  oInteraccion.SolicitarDocumento := SolicitarDocumentoFacturaTpv;
  oInteraccion.Aceptar := AceptarFacturaTpv;
  TControladorVentaTpv.ConfirmarFactura(oEstado, oInteraccion);
end;

procedure TfrmMtoCajaFaseCobro.AvisarRechazoFacturaTpv(
  ARechazo: TRechazoFacturaTpv);
begin
  case ARechazo of
    rfRectificativa:
      AvisarCobro(SErrorRectificacionCajaNoAdmiteBorrador);
    rfTotalNoPositivo:
      AvisarCobro(SErrorTotalCajaNoAdmiteBorrador);
    rfSinCliente:
      AvisarCobro(SErrorClienteBorradorCajaNoAsignado);
    rfSinNif:
      AvisarCobro(SErrorNifClienteBorradorCajaNoIndicado);
    rfDocumentoInvalido:
      AvisarCobro(SErrorDocumentoFiscalClienteCajaNoValido +
        MensajeDocumentoFiscalInvalido(FNifCliente));
  end;
end;

function TfrmMtoCajaFaseCobro.RecalcularComoFacturaTpv: Boolean;
begin
  Result := RecalcularTotalesComoTipo(TIPO_FACTURA_COMPLETA_CAJA);
end;

function TfrmMtoCajaFaseCobro.SolicitarDocumentoFacturaTpv: Boolean;
var
  oDatos: TOpcionesDocumento;
begin
  Result := SolicitarSerieFechaFacturaCaja(Self, ConexionPrincipal,
    FEmpresaEmisora, FAlmacenEmision, FFecha,
    function(Fecha: TDateTime): TArray<string>
    begin
      Result := SeriesEmision(TIPO_FACTURA_COMPLETA_CAJA, Fecha);
    end, oDatos);
  if Result then
    Result := SerieAdmiteFecha(oDatos.Serie, oDatos.Fecha, 'NORMAL');
  if Result then
  begin
    AvisarSiNumeracionConHuecos(oDatos.Serie);
    FNumeroManual := '';
    FSerieFactura := oDatos.Serie;
    FFechaFactura := oDatos.Fecha;
  end;
end;

procedure TfrmMtoCajaFaseCobro.AceptarFacturaTpv;
begin
  AceptarCobroTpv(tiFactura);
end;

// FZ-ISSUE-369: TFacturaTotales no aplica recargo ni retención a la
// factura SIMPLIFICADA, y la caja calcula como ticket. Al elegir factura
// completa se recalcula como NORMAL y, al volver a un ticket, como
// SIMPLIFICADA. Si cambia el total, la pantalla sigue abierta para
// ajustar el cobro (el usuario vuelve a pulsar el botón).
function TfrmMtoCajaFaseCobro.RecalcularTotalesComoTipo(
  const ATipoFactura: string): Boolean;
var
  oTotales: TFacturaTotales;
  cAnterior: Currency;
begin
  Result := True;
  oTotales := FDatosCobro.TotalesFactura;
  if (oTotales <> nil) and
     not SameText(oTotales.Cabecera.FieldByName('TIPO_FAC').AsString,
       ATipoFactura) then
  begin
    cAnterior := FDatosCobro.ImporteTotalPagar;
    oTotales.Cabecera.Edit;
    oTotales.Cabecera.FieldByName('TIPO_FAC').AsString := ATipoFactura;
    oTotales.Cabecera.Post;
    oTotales.ProcesarFacturaCompleta;
    FDatosCobro.CargarDatosFactura(oTotales);
    FTotalesComoFactura :=
      SameText(ATipoFactura, TIPO_FACTURA_COMPLETA_CAJA);
    Result := FDatosCobro.ImporteTotalPagar = cAnterior;
    if not Result then
      AvisarCobro(Format(SAvisoTotalCobroCambiaTipoFactura,
        [FormatCurr(',0.00 €', cAnterior),
         FormatCurr(',0.00 €', FDatosCobro.ImporteTotalPagar)]));
  end;
end;

function TfrmMtoCajaFaseCobro.RecalcularTotalesComoTicket: Boolean;
begin
  Result := not FTotalesComoFactura or
    RecalcularTotalesComoTipo(TIPO_FACTURA_TICKET_CAJA);
end;

procedure TfrmMtoCajaFaseCobro.DeshacerTotalesFactura;
var
  oTotales: TFacturaTotales;
begin
  oTotales := FDatosCobro.TotalesFactura;
  if FTotalesComoFactura and (oTotales <> nil) then
  begin
    oTotales.Cabecera.Edit;
    oTotales.Cabecera.FieldByName('TIPO_FAC').AsString :=
      TIPO_FACTURA_TICKET_CAJA;
    oTotales.Cabecera.Post;
    oTotales.ProcesarFacturaCompleta;
    FTotalesComoFactura := False;
  end;
end;

procedure TfrmMtoCajaFaseCobro.actFacturaExecute(Sender: TObject);
begin
  //F8 -> Factura completa
  btnFacturaClick(Sender);
end;

procedure TfrmMtoCajaFaseCobro.btnSinTicketClick(Sender: TObject);
begin
  ConfirmarCobroTpv(tiSinTicket);
end;

procedure TfrmMtoCajaFaseCobro.btnSinPreciosClick(Sender: TObject);
begin
  ConfirmarCobroTpv(tiTicketRegalo);
end;

function TfrmMtoCajaFaseCobro.ValidarDepositoCredito: Boolean;
var
  Mensaje: string;
begin
  Result := ValidarAlmacenDepositoCredito(
    ConexionPrincipal, FCodigoEmpresa, FCodigoAlmacen, Mensaje);
  if not Result then
    AvisarCobro(Mensaje);
end;

function TfrmMtoCajaFaseCobro.ConfirmarEditoresCobro: Boolean;
begin
  Result := ConfirmarEditoresDescuento;
  if Result then
  begin
    ConfirmarValeEmitido;
    if dbtvFormasPago.Controller.EditingController.IsEditing then
      dbtvFormasPago.Controller.EditingController.HideEdit(True);
    if FMemTablePagos.State in [dsEdit, dsInsert] then
      FMemTablePagos.Post;
  end;
end;

function TfrmMtoCajaFaseCobro.ValidarYConfirmar: Boolean;
var
  Res: TResultadoValidacion;
begin
  Result := ConfirmarEditoresCobro;
  if Result then
  begin
    Res := FDatosCobro.ValidarParaCobro(PuedeOfrecerCredito);
    Result := Res.Valido;
    if not Result then
    begin
      if Res.PermitirContinuar and not FModoSubsanacion and
         FHayLineasDeposito and FDatosCobro.EsClienteVarios and
         FDatosCobro.EsCobroSoloDepositos then
        Result := MessageDlg_fza(Self, Format(SPreguntaRecogidaParcial,
          [FDatosCobro.ImportePendiente]), mtWarning,
          [mbYes, mbNo], 0, mbNo) = mrYes
      else
        AvisarCobro(Res.Mensaje, mtError);
    end;
    if Result and (FDatosCobro.ImporteDejarCuenta > 0) then
      Result := ValidarDepositoCredito;
  end;
end;

function TfrmMtoCajaFaseCobro.ConfirmarEditoresDescuento: Boolean;
begin
  Result := True;
  if txtTotalPagar.ModifiedAfterEnter then
    Result := txtTotalPagar.ValidateEdit;
  if Result and txtPorcenDtoGlobal.ModifiedAfterEnter then
    Result := txtPorcenDtoGlobal.ValidateEdit;
  if Result then
  begin
    txtTotalPagar.PostEditValue;
    txtPorcenDtoGlobal.PostEditValue;
  end;
end;

function TfrmMtoCajaFaseCobro.SerieAdmiteFecha(var ASerie: string;
  AFecha: TDateTime; const ASubtipo: string): Boolean;
var
  dUltima: TDateTime;
  oConfig: TConfiguracionOpcionesDocumento;
  oTipo: TTipoOpcionesDocumento;
  oElegido: TOpcionesDocumento;
  sAviso: string;
begin
  Result := True;
  dUltima := TdmCajaOpe.FechaUltimoTicketSerie(
    ConexionPrincipal,
    FEmpresaEmisora,
    ASerie);
  if (dUltima > 0) and (Trunc(AFecha) < Trunc(dUltima)) then
  begin
    Result := False;
    sAviso := Format(SErrorFechaSerieEmisionCajaNoValida,
      [ASerie, FormatDateTime('dd/mm/yyyy', dUltima),
       FormatDateTime('dd/mm/yyyy', AFecha)]);
    if MessageDlg_fza(sAviso + sLineBreak + sLineBreak +
         SPreguntaCambiarSerieFechaVenta, mtWarning,
         [mbYes, mbNo], 0, mbNo) = mrYes then
    begin
      oTipo := Default(TTipoOpcionesDocumento);
      oTipo.Codigo := 'FC';
      oTipo.Subtipo := ASubtipo;
      oConfig := Default(TConfiguracionOpcionesDocumento);
      oConfig.Titulo := STituloCambiarSerieFechaVenta;
      oConfig.Aviso := sAviso;
      oConfig.Tipos := [oTipo];
      oConfig.Propuesta.Empresa := FEmpresaEmisora;
      oConfig.Propuesta.Almacen := FAlmacenEmision;
      oConfig.Propuesta.Tipo := 'FC';
      oConfig.Propuesta.Serie := ASerie;
      oConfig.Propuesta.Fecha := Trunc(AFecha);
      oConfig.Visibles := [codEmpresa, codSerie, codFecha];
      oConfig.Fijos := [codEmpresa, codFecha];
      oConfig.SerieSoloLista := True;
      oConfig.ListarSeriesPermitidas :=
        function(Fecha: TDateTime): TArray<string>
        begin
          Result := SeriesEmision(ASubtipo, Fecha);
        end;
      oConfig.Validar :=
        function(const AOpciones: TOpcionesDocumento;
          out AMensaje: string): Boolean
        var
          dUltimaElegida: TDateTime;
        begin
          dUltimaElegida := TdmCajaOpe.FechaUltimoTicketSerie(
            ConexionPrincipal, FEmpresaEmisora, AOpciones.Serie);
          Result := (dUltimaElegida = 0) or
            (Trunc(AFecha) >= Trunc(dUltimaElegida));
          if not Result then
            AMensaje := Format(SErrorFechaSerieEmisionCajaNoValida,
              [AOpciones.Serie, FormatDateTime('dd/mm/yyyy', dUltimaElegida),
               FormatDateTime('dd/mm/yyyy', AFecha)]);
        end;
      Result := TfrmModalOpcionesDocumento.Solicitar(Self,
        CrearLectorOpcionesDocumentoUniDAC(ConexionPrincipal),
        oConfig, oElegido);
      if Result then
        ASerie := oElegido.Serie;
    end;
  end;
end;

procedure TfrmMtoCajaFaseCobro.AvisarSiNumeracionConHuecos(
  const ASerie: string);
var
  Resumen: TResumenNumeracionFaseCobro;
  iHuecos: Int64;
begin
  if (Trim(ASerie) <> '') and
     ParametrosCaja.GetBool('vgerAvisoHuecosNumeracion', True) then
  begin
    Resumen := FRepositorioPersistencia.ObtenerResumenNumeracion(
      FEmpresaEmisora,
      ASerie,
      0);
    iHuecos := HuecosNumeracion(
      Resumen.Filas, Resumen.Minimo, Resumen.Maximo);
    // FZ-ISSUE-394: una vez por sesión y serie; se repite solo si
    // aparecen huecos nuevos (los migrados no saltan en cada venta).
    if RegistroAvisosHuecosNumeracion.DebeAvisar(
         FEmpresaEmisora, ASerie, iHuecos) then
    begin
      AvisarCobro(Format(
          SAvisoHuecosNumeracionSerieCaja,
          [
            ASerie,
            iHuecos,
            Resumen.Minimo,
            Resumen.Maximo
          ]), mtWarning);
    end;
  end;
end;
function TfrmMtoCajaFaseCobro.NumeroManualIntroducido: string;
var
  s: string;
begin
  // Vacio o todo ceros (placeholder '00000000') => numeracion automatica.
  s := Trim(edtNumeroDoc.Text);
  if StrToInt64Def(s, 0) = 0 then
    Result := ''
  else
    Result := s;
end;

function TfrmMtoCajaFaseCobro.ValidarHuecoManual(
  const ASerie, ANumero: string;
  out ANumeroFmt: string
): Boolean;
var
  Resumen: TResumenNumeracionFaseCobro;
  iNumero: Int64;
begin
  Result := False;
  ANumeroFmt := '';
  iNumero := StrToInt64Def(Trim(ANumero), 0);
  if iNumero <= 0 then
  begin
    AvisarCobro(SErrorNumeroBorradorCajaNoValido, mtError);
  end
  else
  begin
    Resumen := FRepositorioPersistencia.ObtenerResumenNumeracion(
      FEmpresaEmisora,
      ASerie,
      iNumero);
    if Resumen.ExistentesNumero > 0 then
    begin
      AvisarCobro(Format(
          SErrorNumeroBorradorCajaExistente,
          [iNumero, ASerie]), mtError);
    end
    else if (Resumen.Maximo <= Resumen.Minimo) or
            (iNumero <= Resumen.Minimo) or
            (iNumero >= Resumen.Maximo) then
    begin
      AvisarCobro(Format(
          SErrorNumeroBorradorCajaNoEsHueco,
          [iNumero, ASerie, Resumen.Minimo, Resumen.Maximo]), mtError);
    end
    else
    begin
      ANumeroFmt := IntToStr(iNumero);
      while Length(ANumeroFmt) < Resumen.Longitud do
      begin
        ANumeroFmt := '0' + ANumeroFmt;
      end;
      Result := True;
    end;
  end;
end;
function TfrmMtoCajaFaseCobro.PuedeEmitir(const ASerie: string;
  AFecha: TDateTime): Boolean;
var
  sManual, sNumeroFmt, sSerie, sSubtipo: string;
begin
  sSerie := Trim(ASerie);
  Result := sSerie <> '';
  // FZ-ISSUE-200: sin series de rectificativas, explicar donde se
  // configuran en lugar del aviso generico.
  if (not Result) and (FRectificaA <> '') and
     (cbbSERIE_FAC.Properties.Items.Count = 0) then
  begin
    if not SameText(FEmpresaEmisora, FCodigoEmpresa) then
      AvisarCobro(SErrorSerieAuxiliarDevolucionCaja)
    else
      AvisarCobro(SAvisoSinSerieRectificativaCaja);
  end
  else if not Result then
    AvisarCobro(STextoNoHayUnaSerieDeFacturaDisponibleCaja);
  if Result and (Length(sSerie) > 12) then
  begin
    Result := False;
    AvisarCobro(STextoLaSerieNoPuedeSuperarLos12Caja);
  end;
  if not Result and cbbSERIE_FAC.CanFocus then
    cbbSERIE_FAC.SetFocus;
  if Result then
  begin
    // Decide entre relleno de hueco (numero manual escrito en 'Nº doc. venta')
    // y emision normal con numeracion automatica.
    sManual := NumeroManualIntroducido;
    if sManual <> '' then
    begin
      // Relleno de hueco: validar el numero; no aplica el control de fecha,
      // el documento del hueco lleva su propia fecha (normalmente anterior).
      Result := ValidarHuecoManual(sSerie, sManual, sNumeroFmt);
      if Result then
        FNumeroManual := sNumeroFmt;
    end
    else
    begin
      // Emision normal: control de fecha y aviso (no bloqueante) de huecos.
      FNumeroManual := '';
      sSubtipo := 'SIMPLIFICADA';
      if FRectificaA <> '' then
        sSubtipo := 'RECTIFICATIVA';
      Result := SerieAdmiteFecha(sSerie, AFecha, sSubtipo);
      if Result then
      begin
        cbbSERIE_FAC.Text := sSerie;
        AvisarSiNumeracionConHuecos(sSerie);
      end;
    end;
  end;
end;

function TfrmMtoCajaFaseCobro.AlRequerirReferencia(AInfo: TFormaPagoInfo;
                                     ADatosActuales: TDatosReferencia): Boolean;
var
  DatosRef: TDatosReferencia;
begin
  DatosRef := ADatosActuales;
  Result := TfrmCajaReferenciaPago.Ejecutar(AInfo,
                                            txtPendienteCobro.value,
                                            DatosRef);
end;

procedure TfrmMtoCajaFaseCobro.FormCreate(Sender: TObject);
var
  Dependencias: TDependenciasFaseCobro;
begin
  inherited;
  Dependencias.Persistencia := FRepositorioPersistencia;
  Dependencias.Vales := FRepositorioVales;
  Dependencias.Validar;
  FActualizandoEmail := False;
  FUsarVales := True;
  FTopRejillaConVales := cxgrdFormasPago.Top;
  FAltoRejillaConVales := cxgrdFormasPago.Height;
  FEmailEnvio := '';
  chkEnviarEmail.Checked := False;
  AplicarEstiloCaja;
  DibujarIconoEmail;
  ConfigurarTablaVirtual;
  FDatosCobro := TDatosFaseCobro.Create(
    FRepositorioPersistencia,
    FMemTablePagos);
  FDatosCobro.OnRecalculado := AlRecalcularDatos;
  FDatosCobro.OnRequiereReferencia := AlRequerirReferencia;
//  CargarFormasPago;
  dsFormasPago.DataSet := FMemTablePagos;
  FMemTablePagos.AfterPost := MemTablePagosAfterPost;
  FMemTablePagos.BeforePost := FMemTablePagosBeforePost;
  FLectorImporte := TLectorScanner.Create(Self);
  FLectorImporte.OnCodigoLeido := RechazarEtiqueta;
  TApplicationEvents.Create(Self).OnMessage := FiltrarLecturaPago;
end;

// Botones de acción apilados sin huecos: los ocultos (vales sin usar,
// subsanación) no dejan su sitio vacío.
procedure TfrmMtoCajaFaseCobro.ColocarBotonesCobro;
const
  PASO_BOTON = 50;
  ALTO_BOTON = 44;
var
  Botones: TArray<TcxButton>;
  Boton: TcxButton;
  iFila, iVisibles, iPaso, iAlto, iMargen: Integer;
begin
  Botones := [btnSinTicket, btnConTicket, btnSinPrecios, btnDeposito,
    btnFactura, btnBuscarVale, btnValePromocional, btnMasDatos, btnAtras];
  iVisibles := 0;
  for Boton in Botones do
    if Boton.Visible then
      Inc(iVisibles);
  iMargen := EscalarCaja(Self, 8);
  iPaso := Min(EscalarCaja(Self, PASO_BOTON),
    (btnAtras.Parent.ClientHeight - 2 * iMargen) div Max(1, iVisibles));
  iAlto := Min(EscalarCaja(Self, ALTO_BOTON),
    iPaso - EscalarCaja(Self, 4));
  iFila := 0;
  for Boton in Botones do
    if Boton.Visible then
    begin
      Boton.SetBounds(EscalarCaja(Self, 10), iMargen + iFila * iPaso,
        Boton.Parent.ClientWidth - EscalarCaja(Self, 20), iAlto);
      Inc(iFila);
    end;
end;

procedure TfrmMtoCajaFaseCobro.ConfigurarValePromocional(
  const ARotulo: string; AAlPedirVale: TNotifyEvent);
begin
  btnValePromocional.Caption := ARotulo;
  btnValePromocional.OnClick := AAlPedirVale;
  btnValePromocional.Visible := Assigned(AAlPedirVale);
  ColocarBotonesCobro;
end;

// Sin vales en la tienda el panel de vales desaparece y la rejilla sube a
// ocupar su hueco. Si aun así hay importe de vale (p. ej. el vale del
// ticket de origen en una devolución) el panel se muestra: nunca se oculta
// un importe que se va a grabar.
procedure TfrmMtoCajaFaseCobro.AjustarVisibilidadVales;
var
  bMostrar: Boolean;
begin
  bMostrar := FUsarVales or
    (Assigned(FDatosCobro) and
     ((Abs(FDatosCobro.ImporteValeRecogido) >= 0.01) or
      (Abs(FDatosCobro.ImporteValeEmitido) >= 0.01)));
  if bMostrar <> FTarjetaVales.Visible then
  begin
    FTarjetaVales.Visible := bMostrar;
    if bMostrar then
      cxgrdFormasPago.SetBounds(cxgrdFormasPago.Left, FTopRejillaConVales,
        cxgrdFormasPago.Width, FAltoRejillaConVales)
    else
      cxgrdFormasPago.SetBounds(cxgrdFormasPago.Left, FTarjetaVales.Top,
        cxgrdFormasPago.Width,
        FAltoRejillaConVales + FTopRejillaConVales - FTarjetaVales.Top);
  end;
end;

// Mismo aspecto que el menú y la operación de caja. Cada acción tenía dos
// botones (tecla y texto) que hacen lo mismo: queda el de texto como tarjeta
// con la tecla en una píldora y se oculta el de la tecla.
procedure TfrmMtoCajaFaseCobro.AplicarEstiloCaja;
var
  Estilo: TEstiloCaja;
  Etiqueta: TcxLabel;
  Botones: TArray<TcxButton>;
  Teclas: TArray<TcxButton>;
  Bloqueable: TcxCustomEdit;
  I: Integer;
begin
  AdaptarLogotipoCaja(cxImage1);
  Estilo := TEstiloCaja.Create(Self);
  QuitarBiselesCaja([pnlLogoLeft, pnlContenedor]);
  // Un recuadro bloqueado no recibe el ratón: el clic llega a su tarjeta.
  TControlConRaton(ConvertirPanelEnTarjetaCaja(pnlTotales,
    EscalarCaja(Self, 4))).OnMouseDown := PulsarTotales;
  for Bloqueable in TArray<TcxCustomEdit>.Create(txtPorcenDtoLineal,
    txtTotalDtoLineal, txtPorcenDtoGlobal) do
  begin
    Bloqueable.StyleDisabled.Color := MezclaCaja(
      TColoresCaja.Actuales.Texto, TColoresCaja.Actuales.Tarjeta, 15);
    Bloqueable.StyleDisabled.TextColor := TColoresCaja.Actuales.Texto;
  end;
  FTarjetaCuenta := ConvertirPanelEnTarjetaCaja(pnlCuenta,
    EscalarCaja(Self, 4));
  FTarjetaVales := ConvertirPanelEnTarjetaCaja(pnlCambioVales,
    EscalarCaja(Self, 4));
  for Etiqueta in TArray<TcxLabel>.Create(lblSuma, lblImporteDtoLineal,
    lblDescuento, lblImporteTotalAPagar, lblImporteACuenta,
    lblPendienteCobro, lblValeRecogido, lblValeEmitido, lblDevolucionCambio,
    lblPendienteCobroAlt, lblNumDoc) do
    EstilarEtiquetaCaja(Etiqueta, 20, True);
  // Serie, número y envío por correo en negrita, como los importes.
  chkEnviarEmail.Style.Font.Name := FUENTE_CAJA;
  chkEnviarEmail.Style.Font.Style := [fsBold];
  chkEnviarEmail.Style.Font.Pitch := fpDefault;
  chkEnviarEmail.Style.TextColor := TColoresCaja.Actuales.Texto;
  cbbSERIE_FAC.Style.Font.Style := [fsBold];
  cbbSERIE_FAC.Style.Font.Pitch := fpDefault;
  edtNumeroDoc.Style.Font.Style := [fsBold];
  edtNumeroDoc.Style.Font.Pitch := fpDefault;
  Estilo.EstilarRejilla(dbtvFormasPago);
  for I := 0 to dbtvFormasPago.ColumnCount - 1 do
    dbtvFormasPago.Columns[I].Styles.Header := nil;

  Botones := TArray<TcxButton>.Create(btnSinTicket, btnConTicket,
    btnSinPrecios, btnDeposito, btnFactura, btnBuscarVale, btnMasDatos,
    btnAtras);
  Teclas := TArray<TcxButton>.Create(btnF11, btnF12, btnF10, btnF7, btnF8,
    btnF6, btnF2, btnESC);
  for I := 0 to High(Botones) do
  begin
    Teclas[I].Visible := False;
    Estilo.EstilarBoton(Botones[I], Teclas[I].Caption, nil, 20);
  end;
  Estilo.EstilarBoton(btnValePromocional, '', nil, 20);
  ColocarBotonesCobro;
end;

// FZ-ISSUE-2386: al pulsar un descuento bloqueado por el depósito, el foco
// seguía en las formas de pago y lo escrito acababa en Efectivo.
procedure TfrmMtoCajaFaseCobro.PulsarTotales(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Recuadro: TControl;
begin
  if FHayLineasDeposito then
    for Recuadro in TArray<TControl>.Create(txtPorcenDtoLineal,
      txtTotalDtoLineal, txtPorcenDtoGlobal) do
      if not Recuadro.Enabled and
         PtInRect(Recuadro.BoundsRect, Point(X, Y)) then
        AvisarCobro(SErrorDescuentoArticuloDeposito);
end;

procedure TfrmMtoCajaFaseCobro.DibujarIconoEmail;
var
  Lienzo: TCanvas;
begin
  imgEnviarEmail.Picture.Bitmap.SetSize(24, 18);
  imgEnviarEmail.Picture.Bitmap.PixelFormat := pf32bit;
  imgEnviarEmail.Picture.Bitmap.TransparentColor := clFuchsia;
  imgEnviarEmail.Picture.Bitmap.Transparent := True;
  Lienzo := imgEnviarEmail.Picture.Bitmap.Canvas;
  Lienzo.Brush.Color := clFuchsia;
  Lienzo.FillRect(Rect(0, 0, 24, 18));
  Lienzo.Brush.Style := bsClear;
  Lienzo.Pen.Color := TColoresCaja.Actuales.Texto;
  Lienzo.Pen.Width := 2;
  Lienzo.Rectangle(1, 2, 23, 17);
  Lienzo.MoveTo(2, 3);
  Lienzo.LineTo(12, 11);
  Lienzo.LineTo(22, 3);
  Lienzo.MoveTo(2, 16);
  Lienzo.LineTo(9, 9);
  Lienzo.MoveTo(22, 16);
  Lienzo.LineTo(15, 9);
end;

function TfrmMtoCajaFaseCobro.GetEnviarEmail: Boolean;
begin
  Result := chkEnviarEmail.Checked and (Trim(FEmailEnvio) <> '');
end;

procedure TfrmMtoCajaFaseCobro.chkEnviarEmailPropertiesEditValueChanged(
  Sender: TObject);
var
  sMensaje: string;
  bContinuar: Boolean;
begin
  if not FActualizandoEmail then
  begin
    if chkEnviarEmail.Checked then
    begin
      bContinuar := CorreoTicketsConfigurado(ParametrosApp, sMensaje);
      if not bContinuar then
        AvisarCobro(sMensaje)
      else
      begin
        FEmailEnvio := Trim(FEmailEnvio);
        if FEmailEnvio = '' then
          bContinuar := InputQuery_fza(STituloEnviarDocumentacionCaja,
            SSolicitudCorreoDocumentacionCaja, FEmailEnvio);
        if bContinuar and (Trim(FEmailEnvio) = '') then
        begin
          AvisarCobro(SErrorCorreoDocumentacionCajaNoIndicado);
          bContinuar := False;
        end;
      end;
      if not bContinuar then
      begin
        FActualizandoEmail := True;
        try
          chkEnviarEmail.Checked := False;
        finally
          FActualizandoEmail := False;
        end;
      end;
    end;
  end;
end;

procedure TfrmMtoCajaFaseCobro.FMemTablePagosBeforePost(DataSet: TDataSet);
var
  Importe: Currency;
  EsDivisa, EsCripto: Boolean;
begin
  if not ((DataSet.State = dsEdit) and
     (DataSet.FieldByName('CODIGO_FP_CFP').AsString = 'VALE')) then
  begin
    Importe := DataSet.FieldByName('IMPORTE_ENTREGADO').AsCurrency;
    EsDivisa :=
      DataSet.FieldByName('ESDIVISA_FORMA_PAGO_CFP').AsString = 'S';
    EsCripto :=
      DataSet.FieldByName('ESCRIPTO_FORMA_PAGO_CFP').AsString = 'S';
    if Abs(Importe) < 0.01 then
    begin
      DataSet.FieldByName('REFERENCIA').AsString := '';
      DataSet.FieldByName('RED_BLOCKCHAIN').AsString := '';
//    DataSet.FieldByName('CODIGO_DIVISA').AsString := 'EUR';
      DataSet.FieldByName('FACTOR_CAMBIO').AsFloat := 1;
      DataSet.FieldByName('IMPORTE_DIVISA').AsFloat := 0;
      DataSet.FieldByName('IMPORTE_CAMBIO').AsCurrency := 0;
      if EsDivisa or EsCripto then
        DataSet.FieldByName('ESIMPORTE_DIVISA').AsString := 'S';
    end;
  end;
end;

procedure TfrmMtoCajaFaseCobro.MemTablePagosAfterPost(DataSet: TDataSet);
begin
  if Assigned(FDatosCobro) then
    FDatosCobro.Recalcular;
end;

procedure TfrmMtoCajaFaseCobro.FormDestroy(Sender: TObject);
begin
  FreeAndNil(FLectorImporte);
  inherited;
  if Assigned(FDatosCobro) then
    FreeAndNil(FDatosCobro);
  FRepositorioVales := nil;
  FRepositorioPersistencia := nil;
end;

procedure TfrmMtoCajaFaseCobro.CargarFormasPago;
var
  Resultado: IResultadoConsultaFaseCobro;
  oFormasPago: TDataSet;
  iCampo: Integer;
  oCampoDestino, oCampoAtajo: TField;
  Tecla: string;

  procedure ReservarCabecera(Columna: TcxGridDBColumn);
  var
    Estilo: TcxViewParams;
  begin
    Columna.Styles.GetHeaderParams(Estilo);
    Columna.MinWidth := cxTextWidth(Estilo.Font, Columna.Caption) +
      ScaleValue(28);
  end;

begin
  FAtajosCobro := nil;
  Resultado := FRepositorioPersistencia.ConsultarFormasPago;
  oFormasPago := Resultado.DataSet;
  oCampoAtajo := oFormasPago.FindField('ATAJO_COBRO_CFP');
  dbmAtajoCobro.Visible := Assigned(oCampoAtajo);
  // El ajuste automático reparte el resto del espacio entre las tres.
  ReservarCabecera(dbmDescripcion);
  ReservarCabecera(dbmImporte);
  if dbmAtajoCobro.Visible then
    ReservarCabecera(dbmAtajoCobro);
  if FMemTablePagos.Active then
  begin
    FMemTablePagos.Close;
  end;
  FMemTablePagos.FieldDefs.Clear;
  FMemTablePagos.Fields.Clear;
  FMemTablePagos.FieldDefs.Assign(oFormasPago.FieldDefs);
  // Float: con cripto el factor tiene más de 4 decimales (FZ-569).
  FMemTablePagos.FieldDefs.Add('FACTOR_CAMBIO', ftFloat);
  FMemTablePagos.FieldDefs.Add('ESIMPORTE_DIVISA', ftString, 1);
  FMemTablePagos.FieldDefs.Add('REFERENCIA', ftString, 255);
  FMemTablePagos.FieldDefs.Add('RED_BLOCKCHAIN', ftString, 50);
  FMemTablePagos.FieldDefs.Add('IMPORTE_ENTREGADO', ftFloat);
  FMemTablePagos.FieldDefs.Add('IMPORTE_DIVISA', ftFloat);
  FMemTablePagos.FieldDefs.Add('IMPORTE_CAMBIO', ftCurrency);
  FMemTablePagos.FieldDefs.Add('CODIGO_DIVISA', ftString, 6);
  FMemTablePagos.Open;
  FMemTablePagos.DisableControls;
  try
    oFormasPago.First;
    while not oFormasPago.Eof do
    begin
      if Assigned(oCampoAtajo) then
      begin
        Tecla := oCampoAtajo.AsString;
        if MatchStr(Tecla, ATAJOS_FORMAS_PAGO) then
          FAtajosCobro := FAtajosCobro + [Tecla];
      end;
      FMemTablePagos.Append;
      for iCampo := 0 to oFormasPago.FieldCount - 1 do
      begin
        oCampoDestino := FMemTablePagos.FindField(
          oFormasPago.Fields[iCampo].FieldName);
        if Assigned(oCampoDestino) and
           not oFormasPago.Fields[iCampo].IsNull then
        begin
          oCampoDestino.Value := oFormasPago.Fields[iCampo].Value;
        end;
      end;
      FMemTablePagos.FieldByName('FACTOR_CAMBIO').AsFloat := 1;
      FMemTablePagos.FieldByName('ESIMPORTE_DIVISA').AsString := 'S';
      FMemTablePagos.FieldByName('REFERENCIA').AsString := '';
      FMemTablePagos.FieldByName('RED_BLOCKCHAIN').AsString := '';
      FMemTablePagos.FieldByName('IMPORTE_ENTREGADO').AsFloat := 0;
      FMemTablePagos.FieldByName('IMPORTE_DIVISA').AsFloat := 0;
      FMemTablePagos.FieldByName('IMPORTE_CAMBIO').AsCurrency := 0;
      FMemTablePagos.FieldByName('CODIGO_DIVISA').AsString := 'EUR';
      FMemTablePagos.Post;
      oFormasPago.Next;
    end;
    FMemTablePagos.First;
  finally
    FMemTablePagos.EnableControls;
  end;
end;

function TfrmMtoCajaFaseCobro.UsaF9EnCobro: Boolean;
begin
  Result := MatchStr('F9', FAtajosCobro);
end;

function TfrmMtoCajaFaseCobro.IsShortCut(var Message: TWMKey): Boolean;
var
  Tecla: string;
begin
  Result := inherited IsShortCut(Message);
  if not Result and (Message.CharCode in [VK_F1..VK_F12]) and
     (ShortCutFromMessage(Message) = Message.CharCode) then
  begin
    Tecla := 'F' + IntToStr(Message.CharCode - VK_F1 + 1);
    Result := MatchStr(Tecla, FAtajosCobro);
    if Result and (Message.KeyData and $40000000 = 0) and
       ConfirmarEditoresCobro and
       FMemTablePagos.Locate('ATAJO_COBRO_CFP', Tecla, []) and
       not SameText(FMemTablePagos.FieldByName('CODIGO_FP_CFP').AsString,
         'VALE') then
      RellenarPendienteEnFormaActual;
  end;
end;

procedure TfrmMtoCajaFaseCobro.RellenarPendienteEnFormaActual;
var
  Pendiente: Currency;
begin
  Pendiente := FDatosCobro.ImportePendiente;
  if Pendiente > 0 then
  begin
    if FDatosCobro.EsDevolucionEconomica then
      Pendiente := -Pendiente;
    Pendiente := Pendiente +
      FMemTablePagos.FieldByName('IMPORTE_ENTREGADO').AsCurrency;
    EscribirImporteEnFormaActual(Pendiente, True);
  end;
end;

procedure TfrmMtoCajaFaseCobro.RechazarEtiqueta(Sender: TObject;
  const ACodigo: string);
begin
  AvisarCobro(SErrorEtiquetaEnCobro);
end;

// FZ-ISSUE-3090. La primera cifra abre el editor y puede cambiar el foco.
// Contar también los ceros iniciales y las cifras enviadas al grid antes
// de que se abra el editor. No depender de la velocidad del lector.
procedure TfrmMtoCajaFaseCobro.FiltrarLecturaPago(var Msg: TMsg;
  var Tratado: Boolean);
const
  LONGITUD_EAN_MINIMA = 8;
var
  Termina: Boolean;
begin
  if (Msg.message = WM_LBUTTONDOWN) or (Msg.message = WM_RBUTTONDOWN) then
    FCifrasPago := 0
  else if (Msg.message = WM_CHAR) or (Msg.message = WM_KEYDOWN) then
  begin
    if Tratado or (Screen.ActiveForm <> Self) or
       (csDestroying in ComponentState) or
       not cxgrdFormasPago.HandleAllocated or
       not IsChild(cxgrdFormasPago.Handle, Msg.hwnd) or
       (dbtvFormasPago.Controller.FocusedColumn <> dbmImporte) then
      FCifrasPago := 0
    else if Assigned(FLectorImporte) and
      FLectorImporte.MensajeTrama(Msg, cxgrdFormasPago) then
    begin
      Tratado := True;
      FCifrasPago := 0;
    end
    else
    begin
      Termina := ((Msg.message = WM_KEYDOWN) and
        (Msg.wParam in [VK_RETURN, VK_TAB, VK_F1..VK_F12])) or
        ((Msg.message = WM_CHAR) and (Msg.wParam in [9, 10, 13]));
      if Termina then
      begin
        Tratado := FCifrasPago >= LONGITUD_EAN_MINIMA;
        FCifrasPago := 0;
        if Tratado then
        begin
          dbtvFormasPago.Controller.EditingController.HideEdit(False);
          AvisarCobro(SErrorEtiquetaEnCobro);
        end;
      end
      else if Msg.message = WM_CHAR then
      begin
        if (Msg.wParam >= Ord('0')) and (Msg.wParam <= Ord('9')) then
          Inc(FCifrasPago)
        else
          FCifrasPago := 0;
      end
      else if Msg.wParam in [VK_ESCAPE, VK_BACK, VK_DELETE,
        VK_PRIOR..VK_DOWN] then
        FCifrasPago := 0;
    end;
  end;
end;

procedure TfrmMtoCajaFaseCobro.ConfigurarTablaVirtual;
begin
  FMemTablePagos := TVirtualTable.Create(Self);
end;

procedure TfrmMtoCajaFaseCobro.dbmImportePropertiesEditValueChanged(
  Sender: TObject);
var
  ImporteActual: Double;
  v: Variant;
begin
  ImporteActual := 0;
  if Sender is TcxCurrencyEdit then
  begin
    v := TcxCurrencyEdit(Sender).EditingValue;
    if not (VarIsNull(v) or VarIsEmpty(v)) then
      ImporteActual := Double(v);
  end
  else if Sender is TcxCustomEdit then
  begin
    TcxCustomEdit(Sender).PostEditValue;
    ImporteActual := FMemTablePagos.FieldByName('IMPORTE_ENTREGADO').AsFloat;
  end;
  if Abs(ImporteActual) >= 0.0000000001 then
  begin
    if FDatosCobro.EsDevolucionEconomica then
    begin
      FDatosCobro.Recalcular;
      EscribirImporteEnFormaActual(-Abs(ImporteActual));
    end
    else
      EscribirImporteEnFormaActual(ImporteActual);
  end
  else
    AnularImporteEnFormaActual;
end;

// Poner a cero un importe ya entregado: sin el Post la rejilla deja la fila
// en edición y el pendiente no se recalcula hasta tocar otro campo. No pasa
// por EscribirImporteEnFormaActual para no pedir referencia de un cero.
procedure TfrmMtoCajaFaseCobro.AnularImporteEnFormaActual;
begin
  if FMemTablePagos.Active and not FMemTablePagos.IsEmpty then
  begin
    FMemTablePagos.Edit;
    FMemTablePagos.FieldByName('IMPORTE_ENTREGADO').AsFloat := 0;
    FMemTablePagos.Post;
  end;
end;

procedure TfrmMtoCajaFaseCobro.AjustarFormatoEditorActivo;
var
  EsCripto, EsDivisa: Boolean;
  EditProps: TcxCurrencyEditProperties;
  ActiveEdit: TcxCustomEdit;
begin
  EsCripto :=
    (FMemTablePagos.FieldByName('ESCRIPTO_FORMA_PAGO_CFP').AsString = 'S');
  EsDivisa :=
    (FMemTablePagos.FieldByName('ESDIVISA_FORMA_PAGO_CFP').AsString = 'S');
  ActiveEdit := dbtvFormasPago.Controller.EditingController.Edit;
  if Assigned(ActiveEdit) and (ActiveEdit is TcxCurrencyEdit) then
  begin
    EditProps := TcxCurrencyEditProperties(
      TcxCurrencyEdit(ActiveEdit).ActiveProperties);
    if EsCripto then
    begin
      EditProps.DecimalPlaces := 9;
      EditProps.DisplayFormat := '#,##0.#########';
      EditProps.EditFormat := ConCeroEnBlanco('#########0.#########');
    end
    else if EsDivisa then
    begin
      EditProps.DecimalPlaces := 2;
      EditProps.DisplayFormat := ',0.00';
      EditProps.EditFormat := ConCeroEnBlanco(',0.00');
    end
    else
    begin
      EditProps.DecimalPlaces := 2;
      EditProps.DisplayFormat := ',0.00 €';
      EditProps.EditFormat := ConCeroEnBlanco(',0.00 €');
    end;
  end;
end;

// Al entrar en la celda el importe a cero sale en blanco, así que salir de
// ella sin teclear nada tiene que valer: se toma como cero.
procedure TfrmMtoCajaFaseCobro.dbmImportePropertiesValidate(Sender: TObject;
  var DisplayValue: Variant; var ErrorText: TCaption; var Error: Boolean);
begin
  if Trim(VarToStr(DisplayValue)) = '' then
  begin
    DisplayValue := '0';
    ErrorText    := '';
    Error        := False;
  end;
end;

procedure TfrmMtoCajaFaseCobro.dbtvFormasPagoEditChanged(
  Sender: TcxCustomGridTableView; AItem: TcxCustomGridTableItem);
begin
  inherited;
  if AItem = dbmImporte then
    AjustarFormatoEditorActivo;
end;

procedure TfrmMtoCajaFaseCobro.dbtvFormasPagoEditing(
  Sender: TcxCustomGridTableView; AItem: TcxCustomGridTableItem;
  var AAllow: Boolean);
begin
  inherited;
  if FMemTablePagos.FieldByName('CODIGO_FP_CFP').AsString = 'VALE' then
    AAllow := False;
end;

procedure TfrmMtoCajaFaseCobro.EscribirImporteEnFormaActual(
  AImporte: Double; ADesdeAtajo: Boolean);
var
  fp: TFormaPagoInfo;
  dr: TDatosReferencia;
  EsDivisa, EsCripto: Boolean;
begin
  EsDivisa :=
    FMemTablePagos.FieldByName('ESDIVISA_FORMA_PAGO_CFP').AsString = 'S';
  EsCripto  :=
    FMemTablePagos.FieldByName('ESCRIPTO_FORMA_PAGO_CFP').AsString = 'S';
  fp.Codigo := FMemTablePagos.FieldByName('CODIGO_FP_CFP').AsString;
  fp.Descripcion :=
    FMemTablePagos.FieldByName('DESCRIPCION_FORMA_PAGO_CFP').AsString;
  fp.RequiereReferencia :=
          FMemTablePagos.FieldByName(
            'ESREQ_REFERENCIA_FORMA_PAGO_CFP').AsString = 'S';
  dr.Init;
  dr.EsDivisa  := EsDivisa;
  dr.EsCripto  := EsCripto;
  dr.Pendiente := FDatosCobro.ImportePendiente;
  if EsDivisa or EsCripto or fp.RequiereReferencia then
  begin
    if not ADesdeAtajo then
    begin
      FMemTablePagos.Edit;
      FMemTablePagos.FieldByName('IMPORTE_ENTREGADO').AsFloat := AImporte;
      FMemTablePagos.Post;
    end;
    if TfrmCajaReferenciaPago.Ejecutar(fp, Abs(AImporte), dr,
      ADesdeAtajo) then
    begin
      FMemTablePagos.Edit;
      FMemTablePagos.FieldByName('IMPORTE_ENTREGADO').AsFloat := AImporte;
      FMemTablePagos.FieldByName('REFERENCIA').AsString       := dr.Referencia;
      FMemTablePagos.FieldByName('RED_BLOCKCHAIN').AsString   :=
                                                            dr.RedBlockchain;
      if EsDivisa then
      begin
        FMemTablePagos.FieldByName('IMPORTE_DIVISA').AsFloat    :=
                                                               dr.ImporteDivisa;
        FMemTablePagos.FieldByName('FACTOR_CAMBIO').AsFloat  :=
                                                                dr.FactorCambio;
        FMemTablePagos.FieldByName('ESIMPORTE_DIVISA').AsString := 'N';
        FMemTablePagos.FieldByName('IMPORTE_ENTREGADO').AsFloat :=
                                                                dr.ImporteEuros;
      end;
      FMemTablePagos.Post;
    end
    else if not ADesdeAtajo then
    begin
      FMemTablePagos.Edit;
      FMemTablePagos.FieldByName('REFERENCIA').AsString       := '';
      FMemTablePagos.FieldByName('RED_BLOCKCHAIN').AsString   := '';
      FMemTablePagos.FieldByName('IMPORTE_ENTREGADO').AsFloat := 0;
      FMemTablePagos.FieldByName('FACTOR_CAMBIO').AsFloat := 1;
      FMemTablePagos.FieldByName('IMPORTE_DIVISA').AsFloat    := 0;
      FMemTablePagos.FieldByName('ESIMPORTE_DIVISA').AsString := 'S';
      FMemTablePagos.Post;
    end;
  end
  else
  begin
    FMemTablePagos.Edit;
    FMemTablePagos.FieldByName('IMPORTE_ENTREGADO').AsFloat := AImporte;
    FMemTablePagos.FieldByName('ESIMPORTE_DIVISA').AsString := 'N';
    FMemTablePagos.FieldByName('RED_BLOCKCHAIN').AsString := '';
    FMemTablePagos.Post;
  end;
  FDatosCobro.Recalcular;
end;

procedure TfrmMtoCajaFaseCobro.dbmImporteGetDisplayText(
  Sender: TcxCustomGridTableItem;
  ARecord: TcxCustomGridRecord;
  var AText: string);
var
  EsDivisa: Boolean;
  Importe: Currency;
  RecordIndex: Integer;
  IdxDivisa, IdxCripto, IdxImporte, IdxEsDivisa: Integer;
  vImporte, vEsDivisa: Variant;
begin
  // DevExpress pide el texto con ARecord = nil cuando el editor no está
  // ligado a un registro: se deja el texto por defecto.
  RecordIndex := -1;
  if ARecord <> nil then
    RecordIndex := ARecord.RecordIndex;
  if RecordIndex >= 0 then
  begin
  var DC := dbtvFormasPago.DataController;
  IdxDivisa  := DC.GetItemByFieldName('ESDIVISA_FORMA_PAGO_CFP').Index;
  IdxCripto  := DC.GetItemByFieldName('ESCRIPTO_FORMA_PAGO_CFP').Index;
  IdxImporte := DC.GetItemByFieldName('IMPORTE_ENTREGADO').Index;
  IdxEsDivisa := DC.GetItemByFieldName('ESIMPORTE_DIVISA').Index;
  EsDivisa :=
    (VarToStr(DC.Values[RecordIndex, IdxDivisa]) = 'S') or
    (VarToStr(DC.Values[RecordIndex, IdxCripto]) = 'S');
  if EsDivisa then
  begin
    vImporte := DC.Values[RecordIndex, IdxImporte];
    if VarIsNull(vImporte) or VarIsEmpty(vImporte) then
      Importe := 0
    else
      Importe := Currency(vImporte);
    vEsDivisa := DC.Values[RecordIndex, IdxEsDivisa];
    if VarIsNull(vEsDivisa) or VarIsEmpty(vEsDivisa) then
    begin
      AText := ''
    end
    else
    begin
      if Importe > 0 then
        AText := FormatFloat('#,##0.000000000', Importe);
      if (vEsDivisa = 'N') then
        AText := FormatCurr(',0.00 €', Importe);
    end;
    end;
  end;
end;

procedure TfrmMtoCajaFaseCobro.CargarDatosDesdeFactura(TotalesFactura:
                                                       TFacturaTotales);
begin
  if TotalesFactura <> nil then
  begin
    FDatosCobro.CargarDatosFactura(TotalesFactura);
    // FZ-ISSUE-1013: el abono del anticipo de un apartado (ACUENTA, -1)
    // no es una prenda: no resta en la suma de unidades del cobro.
    // FZ-ISSUE-2125: el ajuste de una promoción tampoco lo es.
    txtCantidadLineas.Text := ResumenCantidadesPorTipo(
      TotalesFactura.Lineas, 'CANTIDAD_FACLIN',
      'TIPO_CANTIDAD_ARTICULO_FACLIN', 'CODIGO_ART_FACLIN',
      ['ACUENTA', 'ANTICIPO', CODIGO_AJUSTE_PROMOCION_TPV], UnidadesMedida);
    txtCantidadLineas.Hint := txtCantidadLineas.Text;
    txtCantidadLineas.ShowHint := True;
    // El resumen mixto puede exceder el ancho del campo. Mostrar el
    // número de líneas y conservar el desglose completo en la ayuda.
    if Pos(' + ', txtCantidadLineas.Text) > 0 then
    begin
      lblSuma.Caption := STextoLineasCaja;
      txtCantidadLineas.Text := IntToStr(TotalesFactura.Lineas.RecordCount);
    end;
    txtBrutoLineas.Value := RedondearACentimos(
      TotalesFactura.Totales.TotalBruto);
    MostrarDescuentoLineal(TotalesFactura.Totales.TotalBruto,
      TotalesFactura.Totales.TotalDescuentosLineas,
      TotalesFactura.Totales.TotalLiquido);
    FDatosCobro.Recalcular;
  end;
end;

// FZ-ISSUE-363: el vale de origen se precarga como pago recogido en la
// tabla de pagos, que no existe hasta CargarFormasPago (FormShow) y que
// ese método vuelve a crear. Por eso se aplica justo después, y no al
// cargar la factura (daba «closed dataset»).
// FZ-ISSUE-1138: en un cambio, la línea devuelta con descuento deja un
// descuento neto negativo (se devuelve al cliente) sobre una suma que ya es
// la diferencia del cambio: «-30 %» y «-6,00» no se entendían. Se rotula
// «Dto. devuelto» con el importe en positivo (suma + dto. devuelto = total)
// y sin porcentaje. El resto de casos, como siempre.
procedure TfrmMtoCajaFaseCobro.MostrarDescuentoLineal(ABruto, ADescuento,
  ATotal: Currency);
var
  ImporteCarnet, Origen, Visible: Currency;
begin
  Visible := DescuentoQueCuadra(ABruto, ADescuento, ATotal);
  if FCaptionDtoLineal = '' then
    FCaptionDtoLineal := lblImporteDtoLineal.Caption;
  ImporteCarnet := FDatosCobro.Carnet.ImporteAjustes;
  if ImporteCarnet > 0 then
  begin
    txtPorcenDtoLineal.Text := '';
    if RedondearACentimos(ADescuento + ImporteCarnet) = 0 then
    begin
      lblImporteDtoLineal.Caption := 'Vale del carnet no devuelto';
      txtTotalDtoLineal.Value := ImporteCarnet;
    end
    else
    begin
      lblImporteDtoLineal.Caption := 'Dto. con vale del carnet';
      txtPorcenDtoLineal.Text := FormatCurr('0.00 €', ImporteCarnet);
      txtTotalDtoLineal.Value := Visible;
    end;
  end
  else if (ADescuento < 0) and (ABruto >= 0) then
  begin
    lblImporteDtoLineal.Caption := SCaptionDtoDevueltoCobroCaja;
    txtTotalDtoLineal.Value := -Visible;
    txtPorcenDtoLineal.Text := '';
  end
  else
  begin
    lblImporteDtoLineal.Caption := FCaptionDtoLineal;
    txtTotalDtoLineal.Value := Visible;
    // FZ-ISSUE-2461: con importes de más de dos decimales salía 99,96 %
    // aunque el descuento que se ve fuera igual a la suma.
    if (RedondearACentimos(ABruto) <> 0) and
       (RedondearACentimos(Visible) = RedondearACentimos(ABruto)) then
      txtPorcenDtoLineal.Text := '100 %'
    else if ABruto <> 0 then
      txtPorcenDtoLineal.Text := FormatFloat('0.## %',
        (ADescuento / ABruto) * 100)
    else
      txtPorcenDtoLineal.Text := '0 %';
    if (FOrigenDescuento <> '') and (ADescuento > 0) then
    begin
      Origen := RedondearACentimos(FImporteOrigenDescuento);
      if (Origen > 0) and (Origen < Visible) and (ABruto > 0) then
      begin
        SepararOtrosDescuentos(ABruto, Visible - Origen);
        txtTotalDtoLineal.Value := Origen;
        txtPorcenDtoLineal.Text := FormatFloat('0.## %',
          (Origen / ABruto) * 100);
      end;
      RotularOrigenDescuento;
    end;
  end;
end;

// FZ-ISSUE-3066: la promoción solo se atribuye lo suyo. Lo que ya rebajaban
// la tarifa y los descuentos de línea va encima, con su rótulo de siempre.
procedure TfrmMtoCajaFaseCobro.SepararOtrosDescuentos(ABruto,
  AImporte: Currency);
var
  Tarjeta: TWinControl;
begin
  if not Assigned(FEtiquetaOtrosDescuentos) then
  begin
    Tarjeta := lblImporteDtoLineal.Parent;
    FEtiquetaOtrosDescuentos := TcxLabel.Create(Self);
    FEtiquetaOtrosDescuentos.Parent := Tarjeta;
    FEtiquetaOtrosDescuentos.Left := lblImporteDtoLineal.Left;
    FEtiquetaOtrosDescuentos.Transparent := lblImporteDtoLineal.Transparent;
    EstilarEtiquetaCaja(FEtiquetaOtrosDescuentos, 20, True);
    FEtiquetaOtrosDescuentos.Caption := FCaptionDtoLineal;
    FPorcentajeOtrosDescuentos := TcxTextEdit.Create(Self);
    FPorcentajeOtrosDescuentos.Parent := Tarjeta;
    FPorcentajeOtrosDescuentos.Properties.Assign(
      txtPorcenDtoLineal.Properties);
    FPorcentajeOtrosDescuentos.Style.BorderStyle :=
      txtPorcenDtoLineal.Style.BorderStyle;
    FPorcentajeOtrosDescuentos.StyleDisabled.Color :=
      txtPorcenDtoLineal.StyleDisabled.Color;
    FPorcentajeOtrosDescuentos.StyleDisabled.TextColor :=
      txtPorcenDtoLineal.StyleDisabled.TextColor;
    FPorcentajeOtrosDescuentos.BoundsRect := txtPorcenDtoLineal.BoundsRect;
    FPorcentajeOtrosDescuentos.Enabled := False;
    FImporteOtrosDescuentos := TcxCurrencyEdit.Create(Self);
    FImporteOtrosDescuentos.Parent := Tarjeta;
    FImporteOtrosDescuentos.Properties.Assign(txtTotalDtoLineal.Properties);
    FImporteOtrosDescuentos.StyleDisabled.Color :=
      txtTotalDtoLineal.StyleDisabled.Color;
    FImporteOtrosDescuentos.StyleDisabled.TextColor :=
      txtTotalDtoLineal.StyleDisabled.TextColor;
    FImporteOtrosDescuentos.BoundsRect := txtTotalDtoLineal.BoundsRect;
    FImporteOtrosDescuentos.Enabled := False;
    ColocarFilasTotales;
  end;
  FPorcentajeOtrosDescuentos.Text := FormatFloat('0.## %',
    (AImporte / ABruto) * 100);
  FImporteOtrosDescuentos.Value := AImporte;
end;

// Reparte cinco filas en el alto de las cuatro habituales.
procedure TfrmMtoCajaFaseCobro.ColocarFilasTotales;
var
  Arriba, Paso, Margen: Integer;

  procedure Colocar(AFila: Integer; AEtiqueta: TControl;
    const ACampos: array of TControl);
  var
    Campo: TControl;
  begin
    for Campo in ACampos do
      Campo.Top := Arriba + AFila * Paso;
    AEtiqueta.Top := Arriba + AFila * Paso +
      (txtBrutoLineas.Height - AEtiqueta.Height) div 2;
  end;

begin
  Margen := EscalarCaja(Self, 4);
  Arriba := Margen;
  Paso := (txtBrutoLineas.Parent.ClientHeight - 2 * Margen -
    txtBrutoLineas.Height) div 4;
  Colocar(0, lblSuma, [txtCantidadLineas, txtBrutoLineas]);
  Colocar(1, FEtiquetaOtrosDescuentos,
    [FPorcentajeOtrosDescuentos, FImporteOtrosDescuentos]);
  Colocar(2, lblImporteDtoLineal, [txtPorcenDtoLineal, txtTotalDtoLineal]);
  Colocar(3, lblDescuento, [txtPorcenDtoGlobal, txtDtoGlobal]);
  Colocar(4, lblImporteTotalAPagar, [txtTotalPagar]);
end;

// FZ-ISSUE-2122: el rótulo dice qué promoción rebaja la venta. Si no cabe
// se corta, y el nombre completo queda en la ayuda.
procedure TfrmMtoCajaFaseCobro.RotularOrigenDescuento;
var
  sRotulo: string;
  iAncho: Integer;
begin
  sRotulo := FOrigenDescuento;
  iAncho := txtPorcenDtoLineal.Left - lblImporteDtoLineal.Left -
    EscalarCaja(Self, 8);
  while (Length(sRotulo) > 1) and
        (cxTextWidth(lblImporteDtoLineal.Style.GetVisibleFont, sRotulo) >
          iAncho) do
    sRotulo := TrimRight(Copy(sRotulo, 1, Length(sRotulo) - 2)) + '…';
  lblImporteDtoLineal.Caption := sRotulo;
  lblImporteDtoLineal.Hint := FOrigenDescuento;
  lblImporteDtoLineal.ShowHint := True;
end;

procedure TfrmMtoCajaFaseCobro.AplicarValesOrigenSiProcede;
begin
  if (not FModoSubsanacion) and
     (Trim(FSerieOrigen) <> '') and (Trim(FNumeroOrigen) <> '') then
    FDatosCobro.AplicarValesOrigen(
      FRepositorioPersistencia.ConsultarValesOrigen(
        FEmpresaOrigen, FSerieOrigen, FNumeroOrigen));
end;

procedure TfrmMtoCajaFaseCobro.AlRecalcularDatos(Sender: TObject);
var
  EsTotal0: Boolean;
begin
  ActualizarImportesDescuento;
  txtCambio.Value       := FDatosCobro.ImporteCambio;
  txtValeRecogido.Value := FDatosCobro.ImporteValeRecogido;
  txtValeEmitido.Value := FDatosCobro.ImporteValeEmitido;
  EsTotal0 := (Abs(FDatosCobro.ImporteTotalPagar) < 0.01);
  if FDatosCobro.EsDevolucionEconomica then
  begin
    btnConTicket.Enabled := ActualizarImportesDevolucion;
    btnSinTicket.Enabled := btnConTicket.Enabled;
    btnSinPrecios.Enabled := btnConTicket.Enabled;
    btnBuscarVale.Enabled := false;
  end
  else
  begin
    txtPendienteCobro.Value  := FDatosCobro.ImportePendiente;
    txtPendienteCuenta.Value := FDatosCobro.ImportePendiente;
    btnConTicket.Enabled  := (FDatosCobro.ImportePendiente <= 0.01) or EsTotal0;
    btnSinTicket.Enabled  := (FDatosCobro.ImportePendiente <= 0.01) or EsTotal0;
    btnSinPrecios.Enabled := (FDatosCobro.ImportePendiente <= 0.01) or EsTotal0;
    btnBuscarVale.Enabled := (FDatosCobro.ImportePendiente > 0.01)
       and not EsTotal0;
  end;
  btnF6.Enabled := btnBuscarVale.Enabled;
  btnF12.Enabled := btnConTicket.Enabled;
  btnF11.Enabled := btnSinTicket.Enabled;
  btnF10.Enabled := btnSinPrecios.Enabled;
  ActualizarBotonesCreditoYBorrador;
  AjustarVisibilidadVales;
end;

procedure TfrmMtoCajaFaseCobro.ActualizarInterfaz;
begin
  ActualizarImportesDescuento;
  txtCambio.Value         := FDatosCobro.ImporteCambio;
  txtValeRecogido.Value   := FDatosCobro.ImporteValeRecogido;
  txtValeEmitido.Value    := FDatosCobro.ImporteValeEmitido;
  if FDatosCobro.EsDevolucionEconomica then
  begin
    btnConTicket.Enabled := ActualizarImportesDevolucion;
  end
  else
  begin
    txtPendienteCobro.Value  := FDatosCobro.ImportePendiente;
    txtPendienteCuenta.Value := FDatosCobro.ImportePendiente;
    btnConTicket.Enabled := (FDatosCobro.ImportePendiente <= 0.01);
  end;
  btnF12.Enabled := btnConTicket.Enabled;
  // Subsanar sin ticket se admite siempre que se admita subsanar: aquí no
  // hay emisión de documento que distinga a un botón del otro.
  if FModoSubsanacion then
  begin
    btnSinTicket.Enabled := btnConTicket.Enabled;
    btnF11.Enabled := btnSinTicket.Enabled;
  end;
  if FDatosCobro.EsDevolucionEconomica then
    ConfigurarModoDevolucion
  else
    ConfigurarModoCobroNormal;
  ActualizarBotonesCreditoYBorrador;
end;

function TfrmMtoCajaFaseCobro.PuedeOfrecerCredito: Boolean;
begin
  Result := not FModoSubsanacion and (FDatosCobro.ImporteTotalPagar > 0) and
    ParametrosCaja.GetBool('vgerVentasCredito', True) and
    FDatosCobro.PuedeDejarEnCuenta;
end;

procedure TfrmMtoCajaFaseCobro.ActualizarBotonesCreditoYBorrador;
var
  PermiteCredito, TotalPositivo: Boolean;
  Excesos: TResultadoValidacion;
begin
  // Tras el Post, con el cambio ya calculado. El aviso en línea evita
  // interrumpir al cajero cuando va a corregir el importe.
  Excesos := FDatosCobro.ValidarExcesosPago;
  if not FDatosCobro.EsDevolucionEconomica then
  begin
    lblPendienteCobroAlt.ShowHint := not Excesos.Valido;
    lblPendienteCobroAlt.Hint := Excesos.Mensaje;
    if Excesos.Valido then
    begin
      lblPendienteCobroAlt.Caption := SCaptionPendienteCobro;
      lblPendienteCobroAlt.Style.TextColor := TColoresCaja.Actuales.Texto;
    end
    else
    begin
      lblPendienteCobroAlt.Style.TextColor := clMaroon;
      if FDatosCobro.ImporteExcesoSinCambio > 0.001 then
        lblPendienteCobroAlt.Caption := Format('Exceso sin cambio de %m',
          [FDatosCobro.ImporteExcesoSinCambio])
      else
        lblPendienteCobroAlt.Caption := 'Límite de efectivo superado';
      btnConTicket.Enabled := False;
      btnSinTicket.Enabled := False;
      btnSinPrecios.Enabled := False;
      btnF10.Enabled := False;
      btnF11.Enabled := False;
      btnF12.Enabled := False;
    end;
  end;
  TotalPositivo := Excesos.Valido and not FModoSubsanacion and
    (FDatosCobro.ImporteTotalPagar > 0);
  PermiteCredito := Excesos.Valido and PuedeOfrecerCredito;
  btnDeposito.Enabled := PermiteCredito;
  btnF7.Enabled := PermiteCredito;
  btnFactura.Enabled := TotalPositivo and (FRectificaA = '');
  btnF8.Enabled := btnFactura.Enabled;
end;

function TfrmMtoCajaFaseCobro.PuedeAplicarDescuentoGlobal: Boolean;
begin
  Result := Assigned(FDatosCobro);
  if Result then
    Result := not FModoSubsanacion and not FHayLineasDeposito and
      (FDatosCobro.ImporteAntesDescuento > 0) and
      ParametrosCaja.GetBool('vgerDescuentos', True);
end;

procedure TfrmMtoCajaFaseCobro.ActualizarImportesDescuento;
begin
  FActualizandoDescuento := True;
  try
    if FEditorDescuentoActual <> txtPorcenDtoGlobal then
      txtPorcenDtoGlobal.Value := FDatosCobro.PorcentajeDescuentoGlobal;
    txtDtoGlobal.Value := FDatosCobro.ImporteDescuentoGlobal;
    if FEditorDescuentoActual <> txtTotalPagar then
      txtTotalPagar.Value := FDatosCobro.ImporteTotalPagar;
  finally
    FActualizandoDescuento := False;
  end;
  txtPorcenDtoGlobal.Enabled := PuedeAplicarDescuentoGlobal;
  txtTotalPagar.Properties.ReadOnly := not PuedeAplicarDescuentoGlobal;
end;

procedure TfrmMtoCajaFaseCobro.ConfigurarModoDevolucion;
begin
  txtPorcenDtoGlobal.Enabled := False;
  txtTotalPagar.Properties.ReadOnly := True;
  txtValeEmitido.Properties.ReadOnly := False;
end;

function TfrmMtoCajaFaseCobro.ActualizarImportesDevolucion: Boolean;
var
  dExceso, dValeMinimo: Currency;
begin
  dExceso := FDatosCobro.ImporteDevueltoDeMas;
  dValeMinimo := FDatosCobro.ImporteValeObligatorio;
  if dValeMinimo > Abs(FDatosCobro.ImporteTotalPagar) then
    dValeMinimo := Abs(FDatosCobro.ImporteTotalPagar);
  lblValeEmitido.Caption := SCaptionValeEmitido;
  if dValeMinimo > 0 then
    lblValeEmitido.Caption := Format(SCaptionValeDevolucionMinimo,
      [dValeMinimo]);
  if dExceso > 0.01 then
  begin
    lblPendienteCobroAlt.Caption := SCaptionExcesoDevolucion;
    txtPendienteCobro.Value := dExceso;
  end
  else
  begin
    lblPendienteCobroAlt.Caption := SCaptionPendienteDevolver;
    txtPendienteCobro.Value := FDatosCobro.ImporteDevolucionPendiente;
  end;
  txtPendienteCuenta.Value := 0;
  Result := (dExceso <= 0.01) and
    (FDatosCobro.ImporteDevolucionPendiente <= 0.01);
end;

procedure TfrmMtoCajaFaseCobro.ConfigurarModoCobroNormal;
begin
  // Si hay líneas de depósito, el descuento global no está permitido
  if FHayLineasDeposito then
  begin
    txtPorcenDtoGlobal.Enabled := False;
    txtPorcenDtoGlobal.Value   := 0;
    // Opcional: tooltip explicativo
    txtPorcenDtoGlobal.Hint    := SHintSinDescuentoGlobalDeposito;
    txtPorcenDtoGlobal.ShowHint := True;
  end
  else
    txtPorcenDtoGlobal.Enabled :=
      PuedeAplicarDescuentoGlobal;

  txtValeEmitido.Properties.ReadOnly := True;
  lblValeEmitido.Caption := SCaptionValeEmitido;
  lblPendienteCobroAlt.Caption := SCaptionPendienteCobro;
end;

procedure TfrmMtoCajaFaseCobro.txtValeEmitidoMouseUp(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if (Button = mbLeft) and (Shift = []) and
     not txtValeEmitido.Properties.ReadOnly then
    txtValeEmitido.SelectAll;
end;

procedure TfrmMtoCajaFaseCobro.ConfirmarValeEmitido;
var
  rValidacion: TResultadoValidacion;
begin
  if Assigned(FDatosCobro) and FDatosCobro.EsDevolucionEconomica then
  begin
    txtValeEmitido.PostEditValue;
    if txtValeEmitido.Value <> FDatosCobro.ImporteValeEmitido then
    begin
      rValidacion := FDatosCobro.EmitirVale(txtValeEmitido.Value);
      if not rValidacion.Valido then
      begin
        txtValeEmitido.Value := FDatosCobro.ImporteValeEmitido;
        AvisarCobro(rValidacion.Mensaje);
      end;
    end;
  end;
end;

procedure TfrmMtoCajaFaseCobro.txtValeEmitidoExit(Sender: TObject);
begin
  ConfirmarValeEmitido;
end;

procedure TfrmMtoCajaFaseCobro.txtValeEmitidoKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    Key := 0;
    ConfirmarValeEmitido;
  end;
end;


procedure TfrmMtoCajaFaseCobro.btnESCClick(Sender: TObject);
begin
  inherited;
  btnAtrasClick(Sender);
end;

procedure TfrmMtoCajaFaseCobro.btnF6Click(Sender: TObject);
begin
  inherited;
  btnBuscarValeClick(Sender);
end;

procedure TfrmMtoCajaFaseCobro.btnF7Click(Sender: TObject);
var
  Validacion: TResultadoValidacion;
begin
  inherited;
  if not FModoSubsanacion and ConfirmarEditoresCobro then
  begin
    Validacion := FDatosCobro.ValidarSignoPagos;
    if Validacion.Valido then
      Validacion := FDatosCobro.ValidarExcesosPago;
    if Validacion.Valido then
      DejarEnCuentaTpv(Sender)
    else
      AvisarCobro(Validacion.Mensaje, mtWarning);
  end;
end;

procedure TfrmMtoCajaFaseCobro.DejarEnCuentaTpv(Sender: TObject);
var
  oEstado: TEstadoCreditoTpv;
  oInteraccion: TInteraccionCreditoTpv;
begin
  oEstado := Default(TEstadoCreditoTpv);
  oEstado.EsSubsanacion := FModoSubsanacion;
  if not FModoSubsanacion then
  begin
    oEstado.BloqueadoPorCaja :=
      not ParametrosCaja.GetBool('vgerVentasCredito', True);
    oEstado.PuedeDejarEnCuenta := FDatosCobro.PuedeDejarEnCuenta;
    oEstado.EsClienteVarios := FDatosCobro.EsClienteVarios;
    oEstado.ImportePendiente := FDatosCobro.ImportePendiente;
    oEstado.ImporteTotal := FDatosCobro.ImporteTotalPagar;
    oEstado.ImporteEntregado := FDatosCobro.ImporteEntregado;
    oEstado.ImporteDevolucion := FDatosCobro.ImporteDevolucionParaCredito;
    oEstado.ImporteExcesoSinCambio := FDatosCobro.ImporteExcesoSinCambio;
  end;
  oInteraccion.Avisar := AvisarRechazoCreditoTpv;
  oInteraccion.ConfirmarAplicacionDevolucion := ConfirmarAplicacionDevolucion;
  oInteraccion.ValidarDeposito :=
    function: Boolean
    begin
      Result := ValidarDepositoCredito;
      if Result and not oEstado.EsClienteVarios then
        Result := MessageDlg_fza(Self, Format(
          'Las prendas pasan al almacén de depósitos hasta saldar la cuenta.' +
          sLineBreak + 'Puede consultarlas en Cta. Cliente (F2).' +
          sLineBreak + '¿Dejar %m a crédito?', [oEstado.ImportePendiente]),
          mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes;
    end;
  oInteraccion.PedirContacto := PedirContactoApartado;
  oInteraccion.EstablecerCredito := EstablecerCreditoTpv;
  oInteraccion.ActualizarVista := ActualizarInterfaz;
  // Conservar el Sender que recibía el botón antes de la extracción.
  oInteraccion.ConfirmarConTicket :=
    procedure
    begin
      btnConTicketClick(Sender);
    end;
  TControladorVentaTpv.DejarEnCuenta(oEstado, oInteraccion);
end;

function TfrmMtoCajaFaseCobro.ConfirmarAplicacionDevolucion(AImporte,
  AFinanciado: Currency): Boolean;
var
  Mensaje: string;
begin
  // El reparto del descuento global ajusta las líneas al aceptar el cobro.
  if FDatosCobro.ImporteDescuentoGlobal > 0 then
    Mensaje := Format(SPreguntaDevolucionFinanciadaConDescuento,
      [AFinanciado])
  else
    Mensaje := Format(SPreguntaDevolucionFinanciada, [AImporte, AFinanciado]);
  Result := MessageDlg_fza(Mensaje, mtWarning, [mbYes, mbNo], 0,
    mbNo) = mrYes;
end;

procedure TfrmMtoCajaFaseCobro.AvisarRechazoCreditoTpv(
  ARechazo: TRechazoCreditoTpv);
begin
  case ARechazo of
    rcBloqueadoPorCaja:
      AvisarCobro(SErrorCreditoBloqueadoCaja);
    rcNoPermitido:
      AvisarCobro(SErrorCreditoClienteCajaNoPermitido);
    rcTotalNoPositivo:
      AvisarCobro(SErrorTotalCajaNoAdmiteCredito);
    rcSinPendiente:
      AvisarCobro(SErrorImporteCreditoCajaNoPendiente);
    rcExcesoSinCambio:
      AvisarCobro(Format(SErrorExcesoPagoSinCambio,
        [FDatosCobro.ImporteExcesoSinCambio]));
    rcExcesoEntregado:
      if FHayLineasDeposito and FDatosCobro.EsCobroSoloDepositos then
        AvisarCobro(Format(SErrorAbonoSuperaPendienteDepositoCaja,
          [FDatosCobro.ImporteEntregado, FDatosCobro.ImporteTotalPagar]))
      else
        AvisarCobro(Format(SErrorEntregaSuperaTotalCreditoCaja,
          [FDatosCobro.ImporteEntregado, FDatosCobro.ImporteTotalPagar]));
    rcSinEntrega:
      AvisarCobro(SErrorApartadoCajaSinEntrega);
  end;
end;

function TfrmMtoCajaFaseCobro.EstablecerCreditoTpv: Boolean;
var
  oResultado: TResultadoValidacion;
begin
  oResultado := FDatosCobro.EstablecerDejarEnCuenta(
    FDatosCobro.ImportePendiente);
  Result := oResultado.Valido;
  if not Result then
    AvisarCobro(oResultado.Mensaje);
end;

procedure TfrmMtoCajaFaseCobro.btnAtrasClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TfrmMtoCajaFaseCobro.btnBuscarValeClick(Sender: TObject);
var
  ValeSeleccionado: TValeSeleccionado;
  PendienteActual, Exceso: Currency;
begin
  inherited;
  if FUsarVales and not FModoSubsanacion and TfrmMtoCajaSeleccionVale.Ejecutar(
    FRepositorioVales, FDatosCobro.RestriccionVales,
    ValeSeleccionado) then
  begin
    // 1. Averiguamos cuánto se debe antes de aplicar el vale
    if FDatosCobro.EsDevolucionEconomica then
      PendienteActual := FDatosCobro.ImporteDevolucionPendiente
    else
      PendienteActual := FDatosCobro.ImportePendiente;
    // 2. Calculamos si el vale es mayor que la deuda
    Exceso := 0;
    if ValeSeleccionado.Importe > PendienteActual then
      Exceso := ValeSeleccionado.Importe - PendienteActual;
    // 3. Registramos siempre el vale recogido por su TOTAL
    FDatosCobro.RegistrarValeRecogido(
      ValeSeleccionado.CodigoVale,
      ValeSeleccionado.Importe
    );
    // 4. Si ha sobrado dinero, generamos automáticamente un vale emitido
    if Exceso > 0 then
    begin
      FDatosCobro.EmitirVale(Exceso);
      FDatosCobro.EstablecerValePadre(ValeSeleccionado.CodigoVale);
    end;
    // 5. Recalcular refrescará la interfaz y los totales
    FDatosCobro.Recalcular;
  end;
end;

procedure TfrmMtoCajaFaseCobro.FormShow(Sender: TObject);
var
  Cliente: TClienteFaseCobro;
  ImporteCarnet: Currency;
begin
  inherited;
  Caption := Caption + Format(SUbicacionVentaCaja,
    [FCodigoEmpresa, FCodigoAlmacen]) + ' · Caja ' + FCodigoCaja;
  ImporteCarnet := FDatosCobro.Carnet.ImporteAjustes;
  if ImporteCarnet > 0 then
    Caption := Caption + ' · Se descuentan ' +
      FormatCurr('0.00 €', ImporteCarnet) + ' por el vale del carnet';
  FEmailEnvio := Trim(FEmailCliente);
  // Modo rectificación: número de la factura rectificada a la vista
  if FRectificaA <> '' then
    Caption := Caption + STextoRectificaLaFacturaCaja + FRectificaA;
  if Trim(FCodigoCliente) <> '' then
  begin
    if FRepositorioPersistencia.ObtenerCliente(
         FCodigoCliente,
         Cliente) then
    begin
      if FEmailEnvio = '' then
      begin
        FEmailEnvio := Trim(Cliente.Email);
      end;
      FDatosCobro.EstablecerCliente(FCodigoCliente, Cliente);
    end;
  end;
  CargarComboSeries;
  CargarFormasPago;
  AplicarValesOrigenSiProcede;
  if not FUsarVales then
  begin
    btnBuscarVale.Visible := False;
    actBuscarVale.Enabled := False;
    ColocarBotonesCobro;
  end;
  if FModoSubsanacion then
    PrepararModoSubsanacion;
  ActualizarInterfaz;
  AjustarVisibilidadVales;
  if cxgrdFormasPago.CanFocus then
  begin
    cxgrdFormasPago.SetFocus;
    if dbtvFormasPago.Controller.SelectedRecordCount > 0 then
      dbtvFormasPago.Controller.FocusedColumn := dbmImporte;
  end;
end;

procedure TfrmMtoCajaFaseCobro.actBuscarValeExecute(Sender: TObject);
begin
  inherited;
  btnBuscarValeClick(Sender);
end;

procedure TfrmMtoCajaFaseCobro.actConTicketExecute(Sender: TObject);
begin
  inherited;
  btnConTicketClick(Sender);
end;

procedure TfrmMtoCajaFaseCobro.actDepositoClienteExecute(Sender: TObject);
begin
  inherited;
  btnDepositoClick(Sender);
end;

procedure TfrmMtoCajaFaseCobro.actSalirExecute(Sender: TObject);
begin
  inherited;
  btnAtrasClick(Sender);
end;

procedure TfrmMtoCajaFaseCobro.actSinPreciosExecute(Sender: TObject);
begin
  inherited;
  btnSinPreciosClick(Sender);
end;

procedure TfrmMtoCajaFaseCobro.actSinTicketExecute(Sender: TObject);
begin
  inherited;
  btnSinTicketClick(Sender);
end;

procedure TfrmMtoCajaFaseCobro.PrevisualizarPorcentaje(
  APorcentaje: Currency);
begin
  FEditorDescuentoActual := txtPorcenDtoGlobal;
  try
    FDatosCobro.AplicarDescuentoGlobal(APorcentaje);
  finally
    FEditorDescuentoActual := nil;
  end;
end;

procedure TfrmMtoCajaFaseCobro.txtPorcenDtoGlobalPropertiesChange(
  Sender: TObject);
var
  Valor: Variant;
begin
  if not FActualizandoDescuento and PuedeAplicarDescuentoGlobal then
  begin
    Valor := txtPorcenDtoGlobal.EditingValue;
    // El campo vacío es "sin descuento": se aplica un 0 %
    if VarIsNull(Valor) or VarIsEmpty(Valor) or (Trim(VarToStr(Valor)) = '') then
      Valor := 0;
    if VarIsNumeric(Valor) and (Valor >= 0) and (Valor <= 100) then
      PrevisualizarPorcentaje(Valor)
    else if FDatosCobro.PorcentajeDescuentoGlobal <>
       txtPorcenDtoGlobal.EditValue then
      PrevisualizarPorcentaje(txtPorcenDtoGlobal.EditValue);
  end;
end;

// Sin descuento el campo se ve en blanco, de modo que dejarlo así no es un
// error de formato: equivale a un 0 %.
procedure TfrmMtoCajaFaseCobro.txtPorcenDtoGlobalPropertiesValidate(
  Sender: TObject; var DisplayValue: Variant; var ErrorText: TCaption;
  var Error: Boolean);
var
  Valor: Variant;
  Anterior: Currency;
begin
  if Trim(VarToStr(DisplayValue)) = '' then
  begin
    DisplayValue := '0';
    ErrorText := '';
    Error := False;
  end
  else if not FActualizandoDescuento and PuedeAplicarDescuentoGlobal then
  begin
    if not Error then
      txtPorcenDtoGlobal.PrepareEditValue(DisplayValue, Valor, True);
    if Error or not VarIsNumeric(Valor) or (Valor < 0) or (Valor > 100) then
    begin
      // FZ-ISSUE-3095. El prefijo de la etiqueta pudo ser un porcentaje
      // válido. Reponer el último valor confirmado, también en el editor.
      Anterior := txtPorcenDtoGlobal.EditValue;
      if FDatosCobro.PorcentajeDescuentoGlobal <> Anterior then
        PrevisualizarPorcentaje(Anterior);
      DisplayValue := CurrToStr(Anterior);
      ErrorText := '';
      Error := False;
      AvisarCobro(SErrorPorcentajeDtoCajaFueraDeRango, mtWarning);
    end;
  end;
end;

procedure TfrmMtoCajaFaseCobro.txtTotalPagarPropertiesValidate(
  Sender: TObject; var DisplayValue: Variant; var ErrorText: TCaption;
  var Error: Boolean);
var
  Resultado: TResultadoValidacion;
  Importe: Currency;
  Valor: Variant;
begin
  if not Error and not FActualizandoDescuento and
     not txtTotalPagar.Properties.ReadOnly then
  begin
    if VarIsNull(DisplayValue) or VarIsEmpty(DisplayValue) then
      Resultado := TResultadoValidacion.Error(Format(
        SErrorTotalCobroFueraRango,
        [FDatosCobro.ImporteAntesDescuento]))
    else
    begin
      // FZ-ISSUE-3087. Al perder el foco, Value y EditingValue pueden
      // devolver el total anterior. Convertir lo que se acaba de teclear.
      txtTotalPagar.PrepareEditValue(DisplayValue, Valor, True);
      Resultado := FDatosCobro.ValidarTotalPagar(
        Valor, PuedeAplicarDescuentoGlobal);
    end;
    if not Resultado.Valido then
    begin
      // Al teclear un importe largo se pudo aplicar un descuento parcial.
      Importe := txtTotalPagar.EditValue;
      if Importe <> FDatosCobro.ImporteTotalPagar then
        FDatosCobro.AplicarTotalPagar(Importe, PuedeAplicarDescuentoGlobal);
      DisplayValue := CurrToStr(FDatosCobro.ImporteTotalPagar);
      ErrorText := '';
      AvisarCobro(Resultado.Mensaje, mtWarning);
    end;
  end;
end;

procedure TfrmMtoCajaFaseCobro.txtTotalPagarPropertiesChange(
  Sender: TObject);
var
  Resultado: TResultadoValidacion;
  Valor: Variant;
begin
  if not FActualizandoDescuento and PuedeAplicarDescuentoGlobal then
  begin
    Valor := txtTotalPagar.EditingValue;
    if VarIsNumeric(Valor) then
    begin
      Resultado := FDatosCobro.ValidarTotalPagar(
        Valor, PuedeAplicarDescuentoGlobal);
      if Resultado.Valido then
      begin
        FEditorDescuentoActual := txtTotalPagar;
        try
          FDatosCobro.AplicarTotalPagar(Valor, PuedeAplicarDescuentoGlobal);
        finally
          FEditorDescuentoActual := nil;
        end;
      end;
    end;
  end;
end;

end.
