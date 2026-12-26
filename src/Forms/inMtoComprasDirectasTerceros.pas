{******************************************************************************}
{  Módulo:       inMtoComprasDirectasTerceros                                  }
{    Tipo:       Formulario (Mto)                                              }
{   Fecha:       26/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{******************************************************************************}
unit inMtoComprasDirectasTerceros;

interface

uses
  System.Classes, Vcl.Forms, Data.DB, cxPC, cxCheckBox, cxDBEdit,
  cxCalendar, cxScrollBox, cxGridDBTableView, cxDBLookupComboBox,
  inMtoFacturasCompra, inLibPermisosIntf,
  UniDataComprasPantallaComposicion;

type
  TfrmMtoComprasDirectasTerceros = class(TfrmMtoFacturasCompra)
  private
    FComponer: TComponerFacturaCompraPantalla;
    FTratamientoAgricola: TcxDBCheckBox;
    FTotalCompensacion: TcxDBCurrencyEdit;
    FCanalAgrario: TcxDBLookupComboBox;
    FAcuerdo: TcxDBCheckBox;
    FRepresentacion: TcxDBCheckBox;
    FFechaContable: TcxDBDateEdit;
    FCuotaDeducible: TcxDBCurrencyEdit;
    FPaginaFiscal: TcxTabSheet;
    FContenedorFiscal: TcxScrollBox;
    FActualizandoTratamiento: Boolean;
    // FZ-ISSUE-752: entrada en stock opcional y sus movimientos.
    FMueveStock: TcxDBCheckBox;
    FPaginaMovimientos: TcxTabSheet;
    FVistaMovimientos: TcxGridDBTableView;
    procedure CrearControlesFiscales;
    procedure CrearControlesStock;
    procedure CrearPestanaMovimientos;
    procedure CambiarPestanaFactura(Sender: TObject);
    procedure IrAMovimiento;
    procedure CrearControlesCompensacion;
    function EnviarRegistroFiscalActual: string;
    procedure CambiarTratamientoAgricola(Sender: TObject);
    procedure ImprimirReciboPago(Sender: TObject);
    procedure EmitirFiscal(Sender: TObject);
    procedure CrearControlesEnvioFiscal;
    procedure ComponerServicios;
  protected
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(AOwner: TComponent;
      const AContexto: TContextoAutorizacionPantalla;
      const AComponer: TComponerFacturaCompraPantalla); reintroduce;
    procedure CrearTablaPrincipal; override;
    procedure AplicarEtiquetas; override;
    function EsPantallaCompraDirecta: Boolean; override;
  end;

function CrearComprasDirectasTercerosInyectada(AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const AComponer: TComponerFacturaCompraPantalla): TForm;

implementation

uses
  System.SysUtils, Vcl.Controls, cxLabel, cxButtons,
  cxCurrencyEdit, cxGrid, cxGridCustomView, inLibShowMto,
  inLibMsgCompras,
  cxDBLabel,
  inLibRegistroPantallas, inLibReagpVcl, inLibComprasDirectas,
  inMtoFacturasCompraPagosVcl, UniDataComprasDirectasFiscal,
  inLibMensajesVcl, inLibDevExp, System.Math, Vcl.Graphics, cxGraphics,
  dxCoreGraphics, UniDataComprasAgricultores;

{$R *.dfm}


constructor TfrmMtoComprasDirectasTerceros.Create(AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const AComponer: TComponerFacturaCompraPantalla);
begin
  if not Assigned(AComponer) then
    raise EArgumentNilException.Create('AComponer');
  FComponer := AComponer;
  inherited Create(AOwner, AContexto);
end;

function CrearComprasDirectasTercerosInyectada(AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const AComponer: TComponerFacturaCompraPantalla): TForm;
begin
  Result := TfrmMtoComprasDirectasTerceros.Create(AOwner,
    AContexto, AComponer);
end;

function TfrmMtoComprasDirectasTerceros.EsPantallaCompraDirecta: Boolean;
begin
  Result := True;
end;

procedure TfrmMtoComprasDirectasTerceros.ComponerServicios;
var
  oContexto: TContextoFacturaCompraPantalla;
  oEntrada: TEntradaDocumentoCompraPantalla;
begin
  oEntrada := Default(TEntradaDocumentoCompraPantalla);
  oEntrada.Conexion := dmmFacturasCompra.unqryTablaG.Connection;
  oEntrada.Cabecera := dmmFacturasCompra.unqryTablaG;
  oEntrada.Lineas := dmmFacturasCompra.unqryFacturasCompraLineas;
  FComponer(oEntrada, oContexto);
  FAplicacionArticuloCompra := oContexto.AplicacionArticulo;
  FValidadorArticulos := oContexto.ValidadorArticulos;
  FLookupAtributos := oContexto.LookupAtributos;
  FBusquedaProveedores := oContexto.BusquedaProveedores;
  FBusquedasArticulos := oContexto.BusquedasArticulos;
  FRepositorioSeleccionBanco := oContexto.SeleccionBanco;
  FComponer := nil;
end;

procedure TfrmMtoComprasDirectasTerceros.CrearTablaPrincipal;
var
  oBoton: TcxButton;
begin
  inherited;
  ComponerServicios;
  CrearControlesFiscales;
  CrearControlesEnvioFiscal;
  CrearControlesStock;
  CrearPestanaMovimientos;
  oBoton := TcxButton.Create(Self);
  oBoton.Name := 'btnImprimirReciboPago';
  oBoton.Parent := pnlEfectosTop;
  // Junto a «Registrar pago», con sus medidas ya escaladas por el PPI.
  oBoton.Caption := SImprimirReciboPago;
  // FZ-ISSUE-755: ancho según el texto traducido («Imprimeix el rebut…»).
  oBoton.SetBounds(
    btnRegistrarPago.Left + btnRegistrarPago.Width + ScaleValue(8),
    btnRegistrarPago.Top,
    Max(ScaleValue(190),
      cxTextWidth(oBoton.Font, oBoton.Caption) + ScaleValue(24)),
    btnRegistrarPago.Height);
  oBoton.OnClick := ImprimirReciboPago;
  btnCODIGO_EMP_FACC.Enabled := False;
end;

function CrearRotulo(AOwner: TComponent; AParent: TWinControl;
  const ATexto: string; ATop: Integer): TcxLabel;
var
  oRotulo: TcxLabel;
begin
  oRotulo := TcxLabel.Create(AOwner);
  oRotulo.Parent := AParent;
  oRotulo.Transparent := True;
  oRotulo.SetBounds(16, ATop, 240, 22);
  oRotulo.Caption := ATexto;
  Result := oRotulo;
end;

procedure TfrmMtoComprasDirectasTerceros.CrearControlesFiscales;
begin
  FPaginaFiscal := TcxTabSheet.Create(Self);
  FPaginaFiscal.PageControl := pcFactura;
  FPaginaFiscal.Caption := SDatosFiscales;
  NumerarPestanasAtajo(pcFactura);
  FContenedorFiscal := TcxScrollBox.Create(Self);
  FContenedorFiscal.Name := 'scrTratamientoFiscal';
  FContenedorFiscal.Parent := FPaginaFiscal;
  FContenedorFiscal.Align := alClient;
  FContenedorFiscal.AutoScroll := True;
  FTratamientoAgricola := TcxDBCheckBox.Create(Self);
  FTratamientoAgricola.Parent := FContenedorFiscal;
  FTratamientoAgricola.Name := 'chkTratamientoAgricola';
  FTratamientoAgricola.SetBounds(16, 16, 430, 26);
  FTratamientoAgricola.Transparent := True;
  FTratamientoAgricola.Caption := STratamientoAgricola;
  FTratamientoAgricola.DataBinding.DataSource := dsTablaG;
  FTratamientoAgricola.DataBinding.DataField := 'MODALIDAD_FACC';
  FTratamientoAgricola.Properties.ValueChecked := 'REAGP';
  FTratamientoAgricola.Properties.ValueUnchecked := 'AUTOFAC';
  FTratamientoAgricola.Properties.OnEditValueChanged :=
    CambiarTratamientoAgricola;
  FTratamientoAgricola.Visible := ReagpEnUso(ParametrosApp);
  FAcuerdo := TcxDBCheckBox.Create(Self);
  FAcuerdo.Name := 'chkAcuerdoAutofactura';
  FAcuerdo.Parent := FContenedorFiscal;
  FAcuerdo.SetBounds(16, 54, 580, 26);
  FAcuerdo.Transparent := True;
  FAcuerdo.Caption := SAcuerdoFacturacion;
  FAcuerdo.DataBinding.DataSource := dsTablaG;
  FAcuerdo.DataBinding.DataField := 'ESACUERDO_AUTOFAC_FACC';
  FAcuerdo.Properties.ValueChecked := 'S';
  FAcuerdo.Properties.ValueUnchecked := 'N';
  if FTratamientoAgricola.Visible then
    CrearControlesCompensacion;
end;

procedure TfrmMtoComprasDirectasTerceros.CrearControlesCompensacion;
var
  Canales: TDataSource;
begin
  CrearRotulo(Self, FContenedorFiscal, SCanalIvaAgrario, 96);
  Canales := TDataSource.Create(Self);
  Canales.DataSet := ConsultarCanalesAgrarios(
    dmmFacturasCompra.unqryTablaG.Connection, Self);
  FCanalAgrario := TcxDBLookupComboBox.Create(Self);
  FCanalAgrario.Name := 'cbbCanalIvaAgrario';
  FCanalAgrario.Parent := FContenedorFiscal;
  FCanalAgrario.SetBounds(270, 96, 320, 26);
  FCanalAgrario.DataBinding.DataSource := dsTablaG;
  FCanalAgrario.DataBinding.DataField := 'CODIGO_IVA_FACC';
  FCanalAgrario.Properties.ListSource := Canales;
  FCanalAgrario.Properties.KeyFieldNames := 'CODIGO_IVA';
  FCanalAgrario.Properties.ListColumns.Add.FieldName :=
    'DESCRIPCION_IVA_IVAGRP';
  FCanalAgrario.Properties.ListOptions.ShowHeader := False;
  CrearRotulo(Self, FContenedorFiscal, STotalCompensacion, 136);
  FTotalCompensacion := TcxDBCurrencyEdit.Create(Self);
  FTotalCompensacion.Name := 'txtTotalCompensacion';
  FTotalCompensacion.Parent := FContenedorFiscal;
  FTotalCompensacion.SetBounds(270, 136, 130, 26);
  FTotalCompensacion.DataBinding.DataSource := dsTablaG;
  FTotalCompensacion.DataBinding.DataField := 'TOTAL_COMPENSACION_FACC';
  FTotalCompensacion.Properties.ReadOnly := True;
end;

procedure TfrmMtoComprasDirectasTerceros.CrearControlesEnvioFiscal;
var
  oBoton: TcxButton;
  oEstado: TcxDBLabel;
begin
  FRepresentacion := TcxDBCheckBox.Create(Self);
  FRepresentacion.Name := 'chkRepresentacionFiscal';
  FRepresentacion.Parent := FContenedorFiscal;
  FRepresentacion.SetBounds(16, 176, 660, 26);
  FRepresentacion.Transparent := True;
  FRepresentacion.Caption := SRepresentacionFiscal;
  FRepresentacion.DataBinding.DataSource := dsTablaG;
  FRepresentacion.DataBinding.DataField := 'ESREPRESENTACION_FISCAL_FACC';
  FRepresentacion.Properties.ValueChecked := 'S';
  FRepresentacion.Properties.ValueUnchecked := 'N';
  CrearRotulo(Self, FContenedorFiscal, SFechaContable, 216);
  FFechaContable := TcxDBDateEdit.Create(Self);
  FFechaContable.Name := 'dteRegistroContable';
  FFechaContable.Parent := FContenedorFiscal;
  FFechaContable.SetBounds(270, 216, 160, 26);
  FFechaContable.DataBinding.DataSource := dsTablaG;
  FFechaContable.DataBinding.DataField := 'FECHA_REGISTRO_CONTABLE_FACC';
  CrearRotulo(Self, FContenedorFiscal, SCuotaDeducible, 256);
  FCuotaDeducible := TcxDBCurrencyEdit.Create(Self);
  FCuotaDeducible.Name := 'txtCuotaDeducible';
  FCuotaDeducible.Parent := FContenedorFiscal;
  FCuotaDeducible.SetBounds(270, 256, 160, 26);
  FCuotaDeducible.DataBinding.DataSource := dsTablaG;
  FCuotaDeducible.DataBinding.DataField := 'CUOTA_DEDUCIBLE_FACC';
  oBoton := TcxButton.Create(Self);
  oBoton.Parent := FContenedorFiscal;
  oBoton.SetBounds(16, 300, 240, 30);
  oBoton.Caption := SGenerarEnviarFiscal;
  oBoton.OnClick := EmitirFiscal;
  oEstado := TcxDBLabel.Create(Self);
  oEstado.Parent := FContenedorFiscal;
  oEstado.SetBounds(270, 300, 220, 28);
  oEstado.Transparent := True;
  oEstado.DataBinding.DataSource := dsTablaG;
  oEstado.DataBinding.DataField := 'ESTADO_FISCAL_FACC';
end;

// FZ-ISSUE-752: como «Generar movimientos de stock» de las facturas de
// venta. Con un documento cerrado la cabecera no admite cambios (751).
procedure TfrmMtoComprasDirectasTerceros.CrearControlesStock;
begin
  FMueveStock := TcxDBCheckBox.Create(Self);
  FMueveStock.Name := 'chkMueveStockCompraDirecta';
  FMueveStock.Parent := FContenedorFiscal;
  // En la primera fila: debajo del botón fiscal quedaba fuera de la zona
  // visible con el alto inicial de la ficha. Junto a la casilla REAGP si
  // se usa; si no, en su sitio, que queda libre.
  if FTratamientoAgricola.Visible then
    FMueveStock.SetBounds(470, 16, 420, 26)
  else
    FMueveStock.SetBounds(16, 16, 580, 26);
  FMueveStock.Transparent := True;
  FMueveStock.Caption := SCaptionMueveStockCompraDirecta;
  FMueveStock.DataBinding.DataSource := dsTablaG;
  FMueveStock.DataBinding.DataField := 'ESMUEVE_STOCK_FACC';
  FMueveStock.Properties.ValueChecked := 'S';
  FMueveStock.Properties.ValueUnchecked := 'N';
end;

function CrearColumnaMovimiento(AVista: TcxGridDBTableView;
  const ACampo, ATitulo: string; AAncho: Integer): TcxGridDBColumn;
begin
  Result := AVista.CreateColumn;
  Result.DataBinding.FieldName := ACampo;
  Result.Caption := ATitulo;
  Result.Width := AAncho;
end;

// PMP y coste con formato de importe (salían «1,2» y «60»).
procedure FormatoImporteMovimiento(AColumna: TcxGridDBColumn;
  const AFormato: string);
begin
  AColumna.PropertiesClass := TcxCurrencyEditProperties;
  TcxCurrencyEditProperties(AColumna.Properties).DisplayFormat := AFormato;
end;

procedure TfrmMtoComprasDirectasTerceros.CrearPestanaMovimientos;
var
  oRejilla: TcxGrid;
begin
  FPaginaMovimientos := TcxTabSheet.Create(Self);
  FPaginaMovimientos.Name := 'tsMovimientosCompraDirecta';
  FPaginaMovimientos.PageControl := pcFactura;
  FPaginaMovimientos.Caption := SCaptionPestanaMovimientosCompraDirecta;
  NumerarPestanasAtajo(pcFactura);
  oRejilla := TcxGrid.Create(Self);
  oRejilla.Name := 'grdMovimientosCompraDirecta';
  oRejilla.Parent := FPaginaMovimientos;
  oRejilla.Align := alClient;
  FVistaMovimientos := oRejilla.CreateView(TcxGridDBTableView)
    as TcxGridDBTableView;
  oRejilla.Levels.Add.GridView := FVistaMovimientos;
  FVistaMovimientos.OptionsData.Editing := False;
  FVistaMovimientos.OptionsData.Inserting := False;
  FVistaMovimientos.OptionsData.Deleting := False;
  FVistaMovimientos.OptionsView.GroupByBox := False;
  CrearColumnaMovimiento(FVistaMovimientos, 'NUMERO_MOV',
    SCaptionColMovNumeroCompraDirecta, 110);
  CrearColumnaMovimiento(FVistaMovimientos, 'FECHA_MOV',
    SCaptionColMovFechaCompraDirecta, 150);
  CrearColumnaMovimiento(FVistaMovimientos, 'LINEA_MOV',
    SCaptionColMovLineaCompraDirecta, 60);
  CrearColumnaMovimiento(FVistaMovimientos, 'NOMBRE_ALMACEN_ORIGEN',
    SCaptionColMovAlmacenCompraDirecta, 140);
  CrearColumnaMovimiento(FVistaMovimientos, 'CODIGO_ART_MOV',
    SCaptionColMovArticuloCompraDirecta, 100);
  CrearColumnaMovimiento(FVistaMovimientos, 'CODIGO_UNIDAD_MOV',
    SCaptionColMovSkuCompraDirecta, 140);
  CrearColumnaMovimiento(FVistaMovimientos, 'DESCRIPCION_ARTICULO_MOV',
    SCaptionColMovDescripcionCompraDirecta, 200);
  CrearColumnaMovimiento(FVistaMovimientos, 'TIPO_MOV',
    SCaptionColMovTipoCompraDirecta, 50);
  CrearColumnaMovimiento(FVistaMovimientos, 'CANTIDAD_MOV',
    SCaptionColMovCantidadCompraDirecta, 90);
  CrearColumnaMovimiento(FVistaMovimientos, 'LOTE_MOV',
    SCaptionColMovLoteCompraDirecta, 120);
  CrearColumnaMovimiento(FVistaMovimientos, 'FECHA_CADUCIDAD_MOV',
    SCaptionColMovCaducidadCompraDirecta, 100);
  FormatoImporteMovimiento(CrearColumnaMovimiento(FVistaMovimientos,
    'PRECIO_MEDIO_MOV', SCaptionColMovPmpCompraDirecta, 90), '#,##0.00## €');
  FormatoImporteMovimiento(CrearColumnaMovimiento(FVistaMovimientos,
    'TOTAL_COSTE_MOV', SCaptionColMovCosteCompraDirecta, 100),
    '#,##0.00 €');
  pcFactura.OnChange := CambiarPestanaFactura;
end;

// La consulta se abre la primera vez que se enseña la pestaña.
procedure TfrmMtoComprasDirectasTerceros.CambiarPestanaFactura(
  Sender: TObject);
begin
  if (pcFactura.ActivePage = FPaginaMovimientos) and
     Assigned(dmmFacturasCompra) and
     not Assigned(FVistaMovimientos.DataController.DataSource) then
    FVistaMovimientos.DataController.DataSource :=
      dmmFacturasCompra.FuenteMovimientosFactura;
end;

// Ctrl+M en la pestaña: el movimiento enfocado, como en las facturas.
procedure TfrmMtoComprasDirectasTerceros.IrAMovimiento;
var
  oDatos: TDataSet;
begin
  oDatos := nil;
  if Assigned(FVistaMovimientos.DataController.DataSource) then
    oDatos := FVistaMovimientos.DataController.DataSet;
  ShowMtoCodigoDataSet(Self.Owner, 'MovimientosAlmacen', oDatos,
    'NUMERO_MOV');
end;

procedure TfrmMtoComprasDirectasTerceros.KeyDown(var Key: Word;
  Shift: TShiftState);
begin
  if (Key = Ord('M')) and (Shift = [ssCtrl]) and
     (pcFactura.ActivePage = FPaginaMovimientos) then
  begin
    Key := 0;
    IrAMovimiento;
  end;
  inherited;
end;

procedure TfrmMtoComprasDirectasTerceros.EmitirFiscal(Sender: TObject);
begin
  if not Permisos.TienePermiso(
    'ComprasDirectasTerceros.modificar', paPermitir) then
    Abort;
  ShowMessage_fza(EnviarRegistroFiscalActual);
end;

function TfrmMtoComprasDirectasTerceros.EnviarRegistroFiscalActual: string;
begin
  if dsTablaG.DataSet.State in dsEditModes then
    dsTablaG.DataSet.Post;
  Result := ProcesarFiscalCompraDirecta(
    dmmFacturasCompra.unqryTablaG.Connection, ParametrosApp,
    dsTablaG.DataSet.FieldByName('SERIE_FACC').AsString,
    dsTablaG.DataSet.FieldByName('NUMERO_FACC').AsString,
    IdentidadSesion.Usuario, UbicacionSesion.Empresa);
  dsTablaG.DataSet.Refresh;
end;

procedure TfrmMtoComprasDirectasTerceros.CambiarTratamientoAgricola(
  Sender: TObject);
begin
  if ReagpEnUso(ParametrosApp) and Assigned(dmmFacturasCompra) and
     (not FActualizandoTratamiento) and
     (dmmFacturasCompra.unqryTablaG.State in dsEditModes) then
  begin
    FActualizandoTratamiento := True;
    try
      FTratamientoAgricola.PostEditValue;
      dmmFacturasCompra.ActualizarModalidadCompra;
    finally
      FActualizandoTratamiento := False;
    end;
  end;
end;

procedure TfrmMtoComprasDirectasTerceros.ImprimirReciboPago(Sender: TObject);
begin
  if not PuedeImprimir then
    Abort;
  ImprimirReciboPagoCompraVcl(Self, dmmFacturasCompra);
end;

procedure TfrmMtoComprasDirectasTerceros.AplicarEtiquetas;
var
  iPago, iDerecha: Integer;
begin
  inherited;
  // El rótulo italiano de almacén es más ancho que el desplegable.
  iDerecha := cbbFORMA_PAGO_FACC.Left + cbbFORMA_PAGO_FACC.Width;
  iPago := Max(cbbCODIGO_ALM_FACC.Left + cbbCODIGO_ALM_FACC.Width,
    lblCodigoAlmacen.Left + Max(lblCodigoAlmacen.Width,
      cxTextWidth(lblCodigoAlmacen.Style.GetVisibleFont,
        lblCodigoAlmacen.Caption) + ScaleValue(4))) + ScaleValue(10);
  lblFormaPago.Left := iPago;
  cbbFORMA_PAGO_FACC.Left := iPago;
  cbbFORMA_PAGO_FACC.Width := Max(ScaleValue(120), iDerecha - iPago);
  Caption := STituloComprasDirectas;
  if CampoEmisorCompra(dsTablaG.DataSet) = 'CODIGO_CLI_FACC' then
    lblCodigoProveedor.Caption := SClienteAgricultorEmisor
  else
    lblCodigoProveedor.Caption := SProveedorEmisor;
  lblCodigoProveedor.AutoSize := True;
  lblCodigoProveedor.Hint := lblCodigoProveedor.Caption;
  lblCodigoProveedor.ShowHint := True;
  lblCodigoEmpresa.Caption := SEmpresaDestinataria;
  tsEfectos.Caption := SRecibosPago;
  btnGenerarEfectos.Caption := SGenerarRecibos;
  btnRegistrarPago.Caption := SRegistrarPago;
  // FZ-ISSUE-2603: la traducción repone los títulos sin su número.
  NumerarPestanasAtajo(pcFactura);
end;

initialization
  RegistrarPantalla(TfrmMtoComprasDirectasTerceros);

end.
