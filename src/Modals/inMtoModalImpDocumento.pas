{******************************************************************************}
{                                                                              }
{                        Módulo: inMtoModalImpDocumento                        }
{                                Versión: 1.0.0                                }
{                              Fecha: 15/09/2026                               }
{                       Autor: Alejandro Laorden Hidalgo                       }
{                                                                              }
{             Presupuestos e impresión de documentos comerciales.              }
{******************************************************************************}
unit inMtoModalImpDocumento;

interface

uses
  dxSpreadSheet,
  inLibMsgPresupuestos,
  System.Classes, Data.DB, frxClass,
  inMtoModalGenImp, inMtoPreviewExcel, inLibInformeTabular,
  inLibDocumentoIntf, UniDataInformeDocumento,
  inLibResumenSeleccionesInforme;

type
  TfrmPrintDocumento = class(TfrmPrint)
  private
    FDatos: TDatosInformeDocumento;
    FConfiguracion: TConfiguracionDocumento;
    FSerie: string;
    FNumero: string;
    FHorizontal: Boolean;
    procedure CrearInforme;
    procedure ColumnasDocumentoExcel(out ACabecera, ALineas, AImpuestos,
      ATotales: TColumnasInformeTabular);
  protected
    procedure DoShow; override;
    procedure ConstruirExcelNativo(AControl: TdxSpreadSheet); override;
    procedure PrepararDatosEdicion; override;
    procedure DescribirSelecciones(
      AResumen: TResumenSeleccionesInforme); override;
  public
    procedure ConfigurarExcelPersonalizable(AVisor: TfrmMtoPreviewExcel);
      override;
    procedure preparar_consulta; override;
    procedure AfterReportLoaded; override;
    class procedure Ejecutar(AOwner: TComponent;
      ATipo: TTipoDocumento; ASentido: TSentidoDocumento;
      ACabecera: TDataSet; ALineas: TDataSet = nil;
      AHorizontal: Boolean = False);
    class procedure EjecutarReferencia(AOwner: TComponent;
      ATipo: TTipoDocumento; ASentido: TSentidoDocumento;
      const ASerie, ANumero: string; AHorizontal: Boolean = False);
  end;

implementation

uses
  frxDBSet,
  inLibMsgFacturas,
  inLibPersonalizarExcel, inLibInformeTabularExcel, inLibHojaCalculoDevEx,
  System.SysUtils, Vcl.Forms, inLibInformeDocumento,
  inLibDocumento, inLibCorreoTickets, inMtoModalImpFac;

{$R *.dfm}

class procedure TfrmPrintDocumento.Ejecutar(AOwner: TComponent;
  ATipo: TTipoDocumento; ASentido: TSentidoDocumento;
  ACabecera: TDataSet; ALineas: TDataSet; AHorizontal: Boolean);
var
  oConfig: TConfiguracionDocumento;
begin
  if Assigned(ACabecera) and ACabecera.Active and
     (not ACabecera.IsEmpty) then
  begin
    oConfig := CrearConfiguracionDocumento(ATipo, ASentido);
    if Assigned(ALineas) and (ALineas.State in dsEditModes) then
    begin
      if (ALineas.State = dsInsert) and
         (Trim(ALineas.FieldByName(
           oConfig.CampoArticuloLinea).AsString) = '') and
         (Trim(ALineas.FieldByName(
           oConfig.CampoUnidadLinea).AsString) = '') then
        ALineas.Cancel
      else
        ALineas.Post;
    end;
    ACabecera.CheckBrowseMode;
    EjecutarReferencia(AOwner, ATipo, ASentido,
      ACabecera.FieldByName(oConfig.CampoSerieCabecera).AsString,
      ACabecera.FieldByName(oConfig.CampoNumeroCabecera).AsString,
      AHorizontal);
  end;
end;

function NombreInformeDocumento(ATipo: TTipoDocumento;
  ASentido: TSentidoDocumento): string;
begin
  Result := SNombrePresupuestoVenta;
  case ATipo of
    tdPedido:
      if ASentido = sdCompra then
        Result := SNombrePedidoCompra
      else
        Result := SNombrePedidoVenta;
    tdAlbaran:
      if ASentido = sdCompra then
        Result := SNombreAlbaranCompra
      else
        Result := SNombreAlbaranVenta;
  end;
end;

function TipoDocumentoCorreo(ATipo: TTipoDocumento;
  ASentido: TSentidoDocumento;
  out ATipoCorreo: TTipoDocumentoCorreo): Boolean;
begin
  Result := True;
  ATipoCorreo := tdcPresupuesto;
  case ATipo of
    tdPedido:
      if ASentido = sdCompra then
        ATipoCorreo := tdcPedidoCompra
      else
        ATipoCorreo := tdcPedido;
    tdAlbaran:
      if ASentido = sdCompra then
        ATipoCorreo := tdcAlbaranCompra
      else
        ATipoCorreo := tdcAlbaran;
    tdPresupuesto:
      ATipoCorreo := tdcPresupuesto;
  else
    Result := False;
  end;
end;

class procedure TfrmPrintDocumento.EjecutarReferencia(AOwner: TComponent;
  ATipo: TTipoDocumento; ASentido: TSentidoDocumento;
  const ASerie, ANumero: string; AHorizontal: Boolean);
var
  eTipoCorreo: TTipoDocumentoCorreo;
  oFormulario: TfrmPrintDocumento;
begin
  if ATipo = tdFactura then
    TfrmPrintFac.MostrarPorReferencia(AOwner, ASerie, ANumero)
  else
  begin
    oFormulario := TfrmPrintDocumento.Create(AOwner);
    try
      oFormulario.FConfiguracion :=
        CrearConfiguracionDocumento(ATipo, ASentido);
      oFormulario.Name := 'frmPrintDocumento' +
        oFormulario.FConfiguracion.PrefijoCabecera;
      oFormulario.FHorizontal := AHorizontal and (ATipo = tdPedido) and
        (ASentido = sdCompra);
      if oFormulario.FHorizontal then
        oFormulario.Name := oFormulario.Name + 'H';
      oFormulario.FSerie := ASerie;
      oFormulario.FNumero := ANumero;
      oFormulario.FDatos := TDatosInformeDocumento.Create(oFormulario);
      oFormulario.Caption := Format(STituloImprimirDocumento,
        [NombreInformeDocumento(ATipo, ASentido)]);
      oFormulario.CrearInforme;
      if TipoDocumentoCorreo(ATipo, ASentido, eTipoCorreo) then
        oFormulario.ConfigurarDocumentoCorreo(eTipoCorreo, ASerie, ANumero);
      oFormulario.ShowModal;
    finally
      FreeAndNil(oFormulario);
    end;
  end;
end;

procedure TfrmPrintDocumento.CrearInforme;
var
  sTercero: string;
  oLineas: TfrxDBDataset;
  bPedidoCompra: Boolean;
begin
  sTercero := SInformeClienteDocumento;
  if FConfiguracion.Sentido = sdCompra then
    sTercero := SInformeProveedorDocumento;
  bPedidoCompra := (FConfiguracion.TipoDocumento = tdPedido) and
    (FConfiguracion.Sentido = sdCompra);
  oLineas := FDatos.Lineas;
  if FHorizontal then
    oLineas := FDatos.LineasHorizontales;
  CrearInformeDocumento(frxrprt1, FDatos.Cabecera, oLineas,
    FDatos.Impuestos, NombreInformeDocumento(
      FConfiguracion.TipoDocumento, FConfiguracion.Sentido), sTercero,
    (FConfiguracion.Sentido = sdVenta) and
    (FConfiguracion.TipoDocumento in [tdPresupuesto, tdPedido]),
    bPedidoCompra, FHorizontal);
  frxReportOrigen.AssignAll(frxrprt1);
end;

procedure TfrmPrintDocumento.PrepararDatosEdicion;
begin
  preparar_consulta;
end;

procedure TfrmPrintDocumento.preparar_consulta;
begin
  FDatos.Abrir(ConexionPrincipal, FConfiguracion, FSerie, FNumero,
    FHorizontal);
end;

procedure TfrmPrintDocumento.AfterReportLoaded;
var
  iObjeto: Integer;
  oObjeto: TfrxComponent;
begin
  inherited;
  frxrprt1.EnabledDataSets.Clear;
  frxrprt1.EnabledDataSets.Add(FDatos.Cabecera);
  frxrprt1.EnabledDataSets.Add(FDatos.Lineas);
  frxrprt1.EnabledDataSets.Add(FDatos.Impuestos);
  frxrprt1.DataSets.Clear;
  frxrprt1.DataSets.Add(FDatos.Cabecera);
  frxrprt1.DataSets.Add(FDatos.Lineas);
  frxrprt1.DataSets.Add(FDatos.Impuestos);
  if FHorizontal then
  begin
    frxrprt1.EnabledDataSets.Add(FDatos.LineasHorizontales);
    frxrprt1.DataSets.Add(FDatos.LineasHorizontales);
  end;
  for iObjeto := 0 to frxrprt1.AllObjects.Count - 1 do
  begin
    oObjeto := TfrxComponent(frxrprt1.AllObjects[iObjeto]);
    if (oObjeto is TfrxDataBand) and
       SameText(TfrxDataBand(oObjeto).DataSetName, 'Lineas') then
      TfrxDataBand(oObjeto).DataSet := FDatos.Lineas
    else if (oObjeto is TfrxDataBand) and
       SameText(TfrxDataBand(oObjeto).DataSetName, 'LineasHorizontales') then
      TfrxDataBand(oObjeto).DataSet := FDatos.LineasHorizontales
    else if (oObjeto is TfrxDataBand) and
       SameText(TfrxDataBand(oObjeto).DataSetName, 'Impuestos') then
      TfrxDataBand(oObjeto).DataSet := FDatos.Impuestos;
  end;
  if FHorizontal then
    AjustarMedidasCompra(frxrprt1, FDatos.LineasHorizontales.DataSet, True);
end;

procedure TfrmPrintDocumento.DoShow;
begin
  inherited;
  btnExcel.OnClick := btnExcelNativoClick;
end;

procedure TfrmPrintDocumento.DescribirSelecciones(
  AResumen: TResumenSeleccionesInforme);
var
  Datos: TDataSet;
begin
  if FConfiguracion.Sentido = sdCompra then
    inherited;
  if (FConfiguracion.Sentido = sdCompra) and Assigned(FDatos.Cabecera) then
  begin
    Datos := FDatos.Cabecera.DataSet;
    if not Datos.IsEmpty then
    begin
      AResumen.Anadir(STextoNumeroFacturas2,
        Datos.FieldByName('SERIE').AsString + '/' +
        Datos.FieldByName('NUMERO').AsString);
      AResumen.Anadir(STextoEmpresaFacturas2,
        Datos.FieldByName('EMPRESA').AsString);
    end;
  end;
end;

procedure TfrmPrintDocumento.ColumnasDocumentoExcel(out ACabecera, ALineas,
  AImpuestos, ATotales: TColumnasInformeTabular);
begin
  ACabecera :=
    [ColumnaInforme('SERIE', STextoSerieFacturas, 1),
     ColumnaInforme('NUMERO', STextoNumeroFacturas2, 1),
     ColumnaInforme('FECHA', STextoFechaFacturas3, 1),
     ColumnaInforme('EMPRESA', STextoEmpresaFacturas2, 3),
     ColumnaInforme('NIF_EMPRESA', STextoNifEmpresaFacturas, 1),
     ColumnaInforme('BLOQUE_EMPRESA', STextoDireccionEmpresaFacturas, 3),
     ColumnaInforme('TERCERO', STextoClienteProveedorFacturas, 3),
     ColumnaInforme('NIF_TERCERO', STextoNifTerceroFacturas, 1),
     ColumnaInforme('BLOQUE_TERCERO', STextoDireccionTerceroFacturas, 3),
     ColumnaInforme('FORMA_PAGO_DESCRIPCION', STextoFormaDePagoFacturas2, 2),
     ColumnaInforme('VALIDEZ', STextoValidezFacturas, 2),
     ColumnaInforme('NOTAS', STextoNotasFacturas, 4)];
  ALineas :=
    [ColumnaInforme('LINEA', STextoLineaFacturas, 1, '%g'),
     ColumnaInforme('ARTICULO', STextoArticuloFacturas, 1),
     ColumnaInforme('SKU', STextoSkuFacturas, 1),
     ColumnaInforme('DESCRIPCION', STextoDescripcionFacturas, 3),
     ColumnaInforme('VARIACION', STextoVariacionFacturas, 1),
     ColumnaInforme('TALLAS', STextoTallasFacturas, 3),
     ColumnaInforme('DETALLE', STextoDetalleFacturas, 3),
     ColumnaInforme('UNIDAD', STextoUnidadFacturas, 1),
     ColumnaInforme('CANTIDAD', STextoCantidadFacturas, 1, '%g', '',
        'UNIDAD'),
     ColumnaInforme('PRECIO', STextoPrecioFacturas, 1, '%n',
        FormatoEuroExcel),
     ColumnaInforme('IVA', STextoIvaFacturas2, 1, '%n',
        FormatoPorcentajePuntosExcel),
     ColumnaInforme('TOTAL', STextoTotalFacturas, 1, '%n',
        FormatoEuroExcel)];
  if (FConfiguracion.Sentido = sdVenta) and
    (FConfiguracion.TipoDocumento in [tdPresupuesto, tdPedido]) then
    ALineas := ALineas + [
      ColumnaInforme('PRECIO_ANTES_DTO', STextoPrecioAntesDelDescuentoFacturas,
        2, '%n',
        FormatoEuroExcel),
      ColumnaInforme('PORCENTAJE_DTO', STextoDescuentoFacturas, 1, '%n',
        FormatoPorcentajePuntosExcel)];
  AImpuestos :=
    [ColumnaInforme('NOMBRE', STextoTipoDeIvaFacturas, 1),
     ColumnaInforme('PORCENTAJE', STextoIvaFacturas2, 1, '%n',
        FormatoPorcentajePuntosExcel),
     ColumnaInforme('BASE', STextoBaseImponibleFacturas2, 1, '%n',
        FormatoEuroExcel),
     ColumnaInforme('CUOTA', STextoCuotaIvaFacturas, 1, '%n',
        FormatoEuroExcel),
     ColumnaInforme('PORCENTAJE_RE', STextoRecargoFacturas2, 1, '%n',
        FormatoPorcentajePuntosExcel),
     ColumnaInforme('CUOTA_RE', STextoCuotaRecargoFacturas, 1, '%n',
        FormatoEuroExcel)];
  ATotales :=
    [ColumnaInforme('BASES', STextoBaseImponibleFacturas2, 1, '%n',
        FormatoEuroExcel),
     ColumnaInforme('TOTAL_IVA', STextoIvaFacturas3, 1, '%n',
        FormatoEuroExcel),
     ColumnaInforme('RECARGO', STextoRecargoFacturas, 1, '%n',
        FormatoEuroExcel),
     ColumnaInforme('RETENCION', STextoRetencionFacturas, 1, '%n',
        FormatoEuroExcel),
     ColumnaInforme('TOTAL', STextoTotalFacturas, 1, '%n',
        FormatoEuroExcel)];
end;

procedure TfrmPrintDocumento.ConfigurarExcelPersonalizable(
  AVisor: TfrmMtoPreviewExcel);
var
  aCabecera, aLineas, aImpuestos, aTotales: TColumnasInformeTabular;
  aFuentes: TFuentesExcelPersonalizado;
begin
  ColumnasDocumentoExcel(aCabecera, aLineas, aImpuestos, aTotales);
  aFuentes := [
    FuenteExcelDesdeDatos('Cabecera', FDatos.Cabecera.DataSet, aCabecera),
    FuenteExcelDesdeDatos('Lineas', FDatos.Lineas.DataSet, aLineas),
    FuenteExcelDesdeDatos('Impuestos', FDatos.Impuestos.DataSet, aImpuestos)];
  if FHorizontal then
    aFuentes := aFuentes + [FuenteExcelDesdeDatos('LineasHorizontales',
      FDatos.LineasHorizontales.DataSet)];
  AVisor.HabilitarPersonalizacion(IdentificadorExcelInforme, aFuentes, '',
    ScriptBaseDocumentoTabularExcel(aCabecera, aLineas, aImpuestos, aTotales,
      'Cabecera', 'Lineas', FConfiguracion.Sentido = sdVenta));
end;

procedure TfrmPrintDocumento.ConstruirExcelNativo(
  AControl: TdxSpreadSheet);
var
  aCabecera, aLineas, aImpuestos, aTotales: TColumnasInformeTabular;
begin
  ColumnasDocumentoExcel(aCabecera, aLineas, aImpuestos, aTotales);
  AControl.ClearAll;
  AnadirHojaInformeTabularExcel(AControl, FDatos.Cabecera.DataSet,
    'Cabecera', aCabecera, False, Caption, LineasResumenSelecciones,
    True, False, sdeDatosCabecera);
  AnadirHojaInformeTabularExcel(AControl, FDatos.Lineas.DataSet,
    'Líneas', aLineas, False, '', nil, True, True, sdeSinMarcar,
    UnidadesMedida);
  AnadirHojaInformeTabularExcel(AControl, FDatos.Impuestos.DataSet,
    'Impuestos', aImpuestos, False, '', nil, True, False, sdeImpuestos);
  AnadirHojaInformeTabularExcel(AControl, FDatos.Cabecera.DataSet,
    STextoTotalFacturas, aTotales, False, '', nil, True, False, sdeTotales);
end;

end.
