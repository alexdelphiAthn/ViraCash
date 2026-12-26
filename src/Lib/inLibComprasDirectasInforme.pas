{******************************************************************************}
{  Módulo:       inLibComprasDirectasInforme                                   }
{    Tipo:       Presentación de informes                                     }
{   Fecha:       26/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{******************************************************************************}
unit inLibComprasDirectasInforme;

interface

uses
  Data.DB, frxClass, inLibDocCompraExcel;

procedure AdaptarInformeCompraDirecta(AInforme: TfrxReport;
  ACabecera: TDataSet; AVerticalOriginal: Boolean = False);
procedure AdaptarExcelCompraDirecta(ACabecera: TDataSet;
  var AConfiguracion: TDocCompraCabCfg);
procedure OcultarModeloProveedorInforme(AInforme: TfrxReport);
procedure EnlazarTrazabilidadCompra(AInforme: TfrxReport);
procedure AplicarFormaPagoInformeCompra(AInforme: TfrxReport;
  ACabecera: TDataSet);
procedure AplicarReferenciaInformeCompra(AInforme: TfrxReport;
  ACabecera: TDataSet);
procedure AplicarResumenCantidadesCompra(AInforme: TfrxReport;
  ALineas: TDataSet);

implementation

uses
  System.SysUtils, System.Classes, Vcl.Graphics, frBaseGraphicsTypes,
  inLibComprasDirectas, inLibVerifactu, inLibMsgFacturas;

resourcestring
  STituloAutofactura = 'AUTOFACTURA';
  STituloReciboCompensacion = 'RECIBO DE COMPENSACIÓN REAGP';
  SDestinatario = 'DESTINATARIO';
  SEmisorBeneficiario = 'EMISOR / BENEFICIARIO';
  SBaseCompensacion = 'Base de compensación';
  SCompensacion = 'Compensación REAGP %s%%';
  SRetencion = 'Retención IRPF %s%%';
  STotalAPagar = 'Total a pagar';

procedure OcultarModeloProveedorInforme(AInforme: TfrxReport);
const
  MODELO: array[0..3] of string =
    ('HdrModelo', 'LinModelo', 'HdrRefV', 'LinRefV');
  DESCRIPCION: array[0..3] of string =
    ('HdrDescr', 'LinDescr', 'HdrDescV', 'LinDescV');
var
  i: Integer;
  ColModelo, ColDescripcion: TfrxComponent;
  Borde: Extended;
begin
  for i := Low(MODELO) to High(MODELO) do
  begin
    ColModelo := AInforme.FindObject(MODELO[i]);
    if ColModelo is TfrxMemoView then
    begin
      TfrxMemoView(ColModelo).Visible := False;
      ColDescripcion := AInforme.FindObject(DESCRIPCION[i]);
      if (ColDescripcion is TfrxMemoView) and
         (ColDescripcion.Parent = ColModelo.Parent) and
         (ColDescripcion.Left >= ColModelo.Left + ColModelo.Width - 0.1) then
      begin
        Borde := ColDescripcion.Left + ColDescripcion.Width;
        ColDescripcion.Left := ColModelo.Left;
        ColDescripcion.Width := Borde - ColDescripcion.Left;
      end;
    end;
  end;
end;

procedure EnlazarTrazabilidadCompra(AInforme: TfrxReport);
var
  Lineas, Trazabilidad: TfrxComponent;
begin
  // El lector del DFM heredado no resuelve esta referencia entre bandas.
  // Reconstruirla tambien al cargar formatos guardados (FZ-ISSUE-847).
  Lineas := AInforme.FindObject('DataBandLineas');
  Trazabilidad := AInforme.FindObject('BandaTrazabilidad');
  if (Lineas is TfrxMasterData) and (Trazabilidad is TfrxChild) then
  begin
    TfrxMasterData(Lineas).Child := TfrxChild(Trazabilidad);
    TfrxMasterData(Lineas).KeepChild := True;
  end;
end;

procedure AplicarResumenCantidadesCompra(AInforme: TfrxReport;
  ALineas: TDataSet);
var
  Objeto: TfrxComponent;
begin
  Objeto := AInforme.FindObject('MemoTotalUds');
  if Objeto is TfrxMemoView then
    TfrxMemoView(Objeto).Text := ResumenCantidadesCompra(ALineas);
end;

procedure AplicarFormaPagoInformeCompra(AInforme: TfrxReport;
  ACabecera: TDataSet);
const
  NOMBRE_MEMO = 'MemoFormaPagoDocumento';
var
  oComponente: TfrxComponent;
  oResumen: TfrxReportSummary;
  oMemo: TfrxMemoView;
  oCampo: TField;
  sFormaPago: string;
begin
  sFormaPago := '';
  if Assigned(ACabecera) and ACabecera.Active and not ACabecera.IsEmpty then
  begin
    oCampo := ACabecera.FindField('FORMA_PAGO_IMPRESION');
    if Assigned(oCampo) then
      sFormaPago := Trim(oCampo.AsString);
  end;
  oComponente := AInforme.FindObject(NOMBRE_MEMO);
  oMemo := nil;
  if oComponente is TfrxMemoView then
    oMemo := TfrxMemoView(oComponente)
  else if sFormaPago <> '' then
  begin
    oComponente := AInforme.FindObject('ReportSummaryTotalesFiscales');
    if oComponente is TfrxReportSummary then
    begin
      oResumen := TfrxReportSummary(oComponente);
      oMemo := TfrxMemoView.Create(oResumen);
      oMemo.Name := NOMBRE_MEMO;
      oMemo.SetBounds(0, oResumen.Height + 4, oResumen.Width, 20);
      oResumen.Height := oMemo.Top + oMemo.Height;
      oMemo.Font.Size := 9;
      oMemo.AllowExpressions := False;
      oMemo.StretchMode := smActualHeight;
    end;
  end;
  if Assigned(oMemo) then
  begin
    oMemo.Visible := sFormaPago <> '';
    oMemo.Text := SReferenciaFacturaFormaPago + ': ' + sFormaPago;
  end;
end;

procedure AplicarReferenciaInformeCompra(AInforme: TfrxReport;
  ACabecera: TDataSet);
var
  Objeto: TfrxComponent;
  Memo: TfrxMemoView;
  Referencia: string;
  Indice: Integer;
begin
  if Assigned(ACabecera) and ACabecera.Active and not ACabecera.IsEmpty then
  begin
    Referencia := Trim(ACabecera.FieldByName('REF_PROVEEDOR_FACC').AsString);
    for Indice := 0 to AInforme.AllObjects.Count - 1 do
    begin
      Objeto := AInforme.AllObjects[Indice];
      if (Objeto is TfrxMemoView) and
         (SameText(Objeto.Name, 'MemoRefPrvV') or
          SameText(Objeto.Name, 'MemoSesRefPrv')) then
      begin
        Memo := TfrxMemoView(Objeto);
        Memo.DataField := '';
        Memo.AllowExpressions := False;
        // FZ-ISSUE-2521: partida en dos líneas, la referencia no se veía.
        Memo.WordWrap := False;
        if SameText(Memo.Name, 'MemoRefPrvV') then
          Memo.Text := 'Ref. prov.: ' + Referencia
        else
          Memo.Text := Referencia;
        while (Memo.CalcWidth > Memo.Width) and (Memo.Font.Size > 6) do
          Memo.Font.Size := Memo.Font.Size - 1;
      end;
    end;
  end;
end;

function EsCompraDirecta(ACabecera: TDataSet): Boolean;
begin
  Result := Assigned(ACabecera) and ACabecera.Active and
    (not ACabecera.IsEmpty) and
    (ModalidadCompra(ACabecera.FieldByName('MODALIDAD_FACC').AsString) <>
     mcdOrdinaria);
end;

function TituloCompra(ACabecera: TDataSet): string;
var
  Borrador: Boolean;
begin
  if ModalidadCompra(ACabecera.FieldByName('MODALIDAD_FACC').AsString) =
     mcdReagp then
  begin
    Result := STituloReciboCompensacion;
    Borrador := not SameText(Trim(ACabecera.FieldByName('ESTADO_FACC')
      .AsString), 'CERRADA');
  end
  else
  begin
    Result := STituloAutofactura;
    Borrador := Trim(ACabecera.FieldByName('ESTADO_FISCAL_FACC').AsString) = '';
  end;
  if Borrador then
    Result := 'BORRADOR - ' + Result;
end;

function SustituirCampos(const ATexto: string): string;
const
  ORIGEN: array[0..13] of string = (
    'NOMBRE_ALM_FACC', 'DIRECCION_ALM_FACC', 'CODIGO_POSTAL_ALM_FACC',
    'POBLACION_ALM_FACC', 'PROVINCIA_ALM_FACC', 'CIF_EMP',
    'TELEFONO_ALM_FACC', 'RAZON_SOCIAL_PRV', 'DIRECCION1_PRV',
    'CODIGO_POSTAL_PRV', 'POBLACION_PRV', 'PROVINCIA_PRV', 'CIF_PRV',
    'TELEFONO1_PRV');
  DESTINO: array[0..13] of string = (
    'RAZON_SOCIAL_EMPRESA_FACC', 'DIRECCION1_EMPRESA_FACC',
    'CODIGO_POSTAL_EMPRESA_FACC', 'POBLACION_EMPRESA_FACC',
    'PROVINCIA_EMPRESA_FACC', 'NIF_EMPRESA_FACC', 'MOVIL_EMPRESA_FACC',
    'RAZON_SOCIAL_PRV_FACC', 'DIRECCION1_PRV_FACC', 'CODIGO_POSTAL_PRV_FACC',
    'POBLACION_PRV_FACC', 'PROVINCIA_PRV_FACC', 'NIF_PRV_FACC',
    'MOVIL_PRV_FACC');
var
  iIndice: Integer;
begin
  Result := ATexto;
  for iIndice := Low(ORIGEN) to High(ORIGEN) do
    Result := StringReplace(Result, 'Factura."' + ORIGEN[iIndice] + '"',
      'Factura."' + DESTINO[iIndice] + '"', [rfReplaceAll]);
end;

function RotularFirmaProductor(const ATexto: string): string;
begin
  Result := StringReplace(ATexto, 'Firma del proveedor',
    'Firma del productor', [rfReplaceAll, rfIgnoreCase]);
end;

// Geometría del A4 vertical original, en unidades de FastReport (96 ppp).
procedure MaquetarCabeceraVertical(AInforme: TfrxReport; ACabecera: TDataSet);
var
  Cabecera: TfrxPageHeader;
  Memo, Etiqueta: TfrxMemoView;
  procedure Situar(const ANombre: string; ATop, AAlto: Integer);
  var
    Campo: TfrxMemoView;
  begin
    Campo := AInforme.FindObject(ANombre) as TfrxMemoView;
    Campo.Top := ATop;
    Campo.Height := AAlto;
    Campo.GapX := 6;
  end;
  procedure SituarDocumento(const ANombre: string);
  var
    Campo: TfrxMemoView;
  begin
    Situar(ANombre, 194, 32);
    Campo := AInforme.FindObject(ANombre) as TfrxMemoView;
    Campo.Frame.Typ := [ftTop, ftBottom];
    Campo.Frame.Color := clSilver;
    Campo.VAlign := vaCenter;
    Campo.Font.Size := 10;
  end;
begin
  Cabecera := AInforme.FindObject('PageHeader1') as TfrxPageHeader;
  Cabecera.Height := 244;
  Memo := AInforme.FindObject('MemoTituloV') as TfrxMemoView;
  Memo.SetBounds(0, 8, Cabecera.Width, 44);
  Memo.Font.Size := 17;
  Memo.Frame.Typ := [];
  Memo.VAlign := vaCenter;

  Etiqueta := AInforme.FindObject('MemoPrvLblV') as TfrxMemoView;
  Situar('MemoPrvLblV', 66, 18);
  Etiqueta.Font.Style := [fsBold];
  Etiqueta.Font.Size := 8;
  Memo := AInforme.FindObject('MemoDestinatarioV') as TfrxMemoView;
  if Memo = nil then
  begin
    Memo := TfrxMemoView.Create(Cabecera);
    Memo.Name := 'MemoDestinatarioV';
    Memo.SetBounds(0, Etiqueta.Top, 350, Etiqueta.Height);
    Memo.GapX := Etiqueta.GapX;
    Memo.Font.Assign(Etiqueta.Font);
    Memo.Text := SDestinatario;
  end;
  Situar('MemoEmpRazonV', 88, 34);
  Situar('MemoPrvRazonV', 88, 34);
  Situar('MemoEmpDirV', 124, 30);
  Situar('MemoEmpCpPobV', 154, 16);
  Situar('MemoPrvDirV', 124, 46);
  Situar('MemoEmpCifV', 172, 16);
  Situar('MemoPrvCifV', 172, 16);
  SituarDocumento('MemoNumeroV');
  SituarDocumento('MemoFechaV');
  SituarDocumento('MemoRefPrvV');
  Memo := AInforme.FindObject('MemoRefPrvV') as TfrxMemoView;
  Memo.Visible := Trim(ACabecera.FieldByName('REF_PROVEEDOR_FACC')
    .AsString) <> '';
  Etiqueta := AInforme.FindObject('MemoFechaV') as TfrxMemoView;
  if Memo.Visible then
    Etiqueta.Width := Memo.Left - Etiqueta.Left
  else
    Etiqueta.Width := Cabecera.Width - Etiqueta.Left;
end;

procedure MaquetarLineasVerticales(AInforme: TfrxReport);
const
  COLUMNAS: array[0..7] of string =
    ('Linea', 'Art', 'Sku', 'Ref', 'Desc', 'Cant', 'Prec', 'Tot');
  ANCHOS: array[0..7] of Integer = (40, 86, 86, 66, 224, 56, 74, 86);
var
  Cabecera: TfrxHeader;
  Lineas: TfrxMasterData;
  Titulo, Dato: TfrxMemoView;
  Indice, Izquierda: Integer;
begin
  Cabecera := AInforme.FindObject('HeaderLineasV') as TfrxHeader;
  Cabecera.Top := 280;
  Cabecera.Height := 30;
  Lineas := AInforme.FindObject('DataBandLineasV') as TfrxMasterData;
  Lineas.Top := 324;
  Lineas.Height := 32;
  Lineas.Frame.Typ := [ftBottom];
  Lineas.Frame.Color := clSilver;
  Izquierda := 0;
  for Indice := Low(COLUMNAS) to High(COLUMNAS) do
  begin
    Titulo := AInforme.FindObject('Hdr' + COLUMNAS[Indice] + 'V')
      as TfrxMemoView;
    Dato := AInforme.FindObject('Lin' + COLUMNAS[Indice] + 'V')
      as TfrxMemoView;
    Titulo.SetBounds(Izquierda, 0, ANCHOS[Indice], Cabecera.Height);
    Dato.SetBounds(Izquierda, 0, ANCHOS[Indice], Lineas.Height);
    Titulo.Color := $00EFEFEF;
    Titulo.Font.Color := clBlack;
    Titulo.Frame.Typ := [ftBottom];
    Titulo.Frame.Color := clGray;
    Titulo.HAlign := Dato.HAlign;
    Titulo.GapX := 4;
    Dato.Frame.Typ := [];
    Dato.Font.Size := 9;
    Dato.GapX := 4;
    Dato.GapY := 5;
    Dato.LineSpacing := 2;
    if Dato.WordWrap then
    begin
      Dato.StretchMode := smActualHeight;
      Dato.WordBreak := True;
    end;
    Inc(Izquierda, ANCHOS[Indice]);
  end;
end;

procedure MaquetarDesgloseAutofactura(AInforme: TfrxReport);
var
  Desglose, Total: TfrxMemoView;
  procedure MoverFila(const ANombre: string; ATop: Integer);
  var
    Memo: TfrxMemoView;
  begin
    Memo := AInforme.FindObject(ANombre) as TfrxMemoView;
    Memo.Top := ATop;
    Memo.Height := 22;
    Memo.GapX := 8;
  end;
begin
  Desglose := AInforme.FindObject('MemoTotalesFiscales') as TfrxMemoView;
  Desglose.SetBounds(0, 18, 454, 142);
  Desglose.Font.Name := 'Arial';
  Desglose.Font.Size := 9;
  Desglose.LineSpacing := 3;
  Desglose.GapX := 6;
  Desglose.GapY := 5;
  Desglose.Frame.Typ := [ftTop];
  Desglose.Frame.Color := clSilver;
  Desglose.StretchMode := smActualHeight;
  MoverFila('MemoTotBaseLblV', 18);
  MoverFila('MemoTotBaseV', 18);
  MoverFila('MemoTotIvaLblV', 44);
  MoverFila('MemoTotIvaV', 44);
  Total := AInforme.FindObject('MemoTotLiqV') as TfrxMemoView;
  Total.Top := 74;
  Total.Height := 32;
  Total.GapX := 8;
  Total.Color := $00EFEFEF;
  Total.Frame.Typ := [ftTop];
  Total.Frame.Color := clGray;
end;

procedure AgregarPieCompra(AInforme: TfrxReport; ABanda: TfrxReportSummary;
  ACabecera: TDataSet; AVerticalOriginal: Boolean);
var
  oTexto: TfrxMemoView;
  oEtiquetaQr: TfrxMemoView;
  oQr: TfrxPictureView;
  oImagen: TBytesStream;
  sTexto, sUrl: string;
  oModalidad: TModalidadCompraDirecta;
  dTop: Extended;
begin
  oModalidad := ModalidadCompra(
    ACabecera.FieldByName('MODALIDAD_FACC').AsString);
  sTexto := ClasificarCompraDirecta(oModalidad).TextoLegal;
  if oModalidad = mcdReagp then
    sTexto := RotularFirmaProductor(sTexto);
  dTop := ABanda.Height + 8;
  ABanda.Height := dTop + 136;
  oTexto := TfrxMemoView.Create(ABanda);
  oTexto.Name := 'MemoLegalCompraDirecta';
  oTexto.SetBounds(0, dTop, ABanda.Width - 136, 78);
  oTexto.Font.Size := 9;
  sUrl := ACabecera.FieldByName('URL_QR_FISCAL_FACC').AsString;
  if AVerticalOriginal then
  begin
    if oModalidad = mcdReagp then
      sTexto := StringReplace(sTexto, '. ', '.' + sLineBreak +
        sLineBreak + sLineBreak, []);
    oTexto.GapY := 6;
    oTexto.Frame.Typ := [ftTop];
    oTexto.Frame.Color := clSilver;
    oTexto.StretchMode := smActualHeight;
    ABanda.Stretched := True;
    if sUrl = '' then
    begin
      oTexto.Width := ABanda.Width;
      if oModalidad <> mcdReagp then
        oTexto.Height := 34;
      ABanda.Height := dTop + oTexto.Height;
    end;
  end;
  oTexto.Text := sTexto;
  if sUrl <> '' then
  begin
    oQr := TfrxPictureView.Create(ABanda);
    oQr.Name := 'QrCompraDirecta';
    oQr.SetBounds(ABanda.Width - 114, dTop, 114, 114);
    oEtiquetaQr := TfrxMemoView.Create(ABanda);
    oEtiquetaQr.SetBounds(ABanda.Width - 114, dTop + 116, 114, 16);
    oEtiquetaQr.Font.Size := 8;
    oEtiquetaQr.Text := 'VERI*FACTU';
    oQr.Stretched := True;
    oImagen := TBytesStream.Create(GenerarQRPngVerifactu(sUrl));
    try
      oQr.Picture.LoadFromStream(oImagen);
    finally
      FreeAndNil(oImagen);
    end;
  end;
end;

procedure AdaptarTextosReagp(AMemo: TfrxMemoView);
begin
  AMemo.Text := RotularFirmaProductor(AMemo.Text);
  AMemo.Text := StringReplace(string(AMemo.Text), 'Factura:', 'Recibo:',
    [rfReplaceAll]);
  if Trim(string(AMemo.Text)) = 'FACTURA' then
    AMemo.Text := 'RECIBO';
  if SameText(AMemo.Name, 'MemoPrvCif') or
     SameText(AMemo.Name, 'MemoPrvCifV') then
    AMemo.Text := StringReplace(string(AMemo.Text), 'CIF: ', 'NIF: ',
      [rfReplaceAll]);
end;

procedure AplicarTotalesRecibo(AInforme: TfrxReport; ACabecera: TDataSet;
  AVerticalOriginal: Boolean);
const
  MEMOS_DUPLICADOS: array[0..10] of string = (
    'MemoTotBaseLblV', 'MemoTotBaseV', 'MemoTotIvaLblV', 'MemoTotIvaV',
    'MemoTotLiqV', 'MemoTotBaseLbl', 'MemoTotBase', 'MemoTotIvaLbl',
    'MemoTotIva', 'MemoTotLiq', 'MemoTotalImporte');
var
  Objeto: TfrxComponent;
  Memo: TfrxMemoView;
  Nombre, Texto: string;
  Retencion: Currency;
  function Importe(const ACampo: string): string;
  begin
    Result := FormatFloat('#,##0.00', ACabecera.FieldByName(ACampo)
      .AsCurrency) + ' EUR';
  end;
  function Porcentaje(const ACampo: string): string;
  begin
    Result := FormatFloat('0.##', ACabecera.FieldByName(ACampo).AsCurrency);
  end;
begin
  Objeto := AInforme.FindObject('MemoTotalesFiscales');
  if Objeto is TfrxMemoView then
  begin
    Memo := TfrxMemoView(Objeto);
    Memo.SetBounds(Memo.Parent.Width - 330, Memo.Top, 330, 76);
    Memo.Font.Name := 'Arial';
    Memo.Font.Size := 9;
    Memo.HAlign := haRight;
    Memo.AllowExpressions := False;
    Texto := SBaseCompensacion + ': ' + Importe('TOTAL_BASES_FACC') +
      sLineBreak + Format(SCompensacion,
        [Porcentaje('PORCENTAJE_COMPENSACION_FACC')]) + ': ' +
      Importe('TOTAL_COMPENSACION_FACC');
    Retencion := ACabecera.FieldByName('TOTAL_RETENCION_FACC').AsCurrency;
    if Retencion <> 0 then
      Texto := Texto + sLineBreak + Format(SRetencion,
        [Porcentaje('PORCENTAJE_RETENCION_FACC')]) + ': ' +
        FormatFloat('#,##0.00', -Retencion) + ' EUR';
    Memo.Text := Texto + sLineBreak + STotalAPagar + ': ' +
      Importe('TOTAL_LIQUIDO_FACC');
    for Nombre in MEMOS_DUPLICADOS do
    begin
      Objeto := AInforme.FindObject(Nombre);
      if Objeto is TfrxMemoView then
        TfrxMemoView(Objeto).Visible := False;
    end;
    if AVerticalOriginal then
    begin
      Memo.SetBounds(Memo.Left, 16, Memo.Width, 48);
      if Retencion <> 0 then
        Memo.Height := 68;
      Memo.GapX := 8;
      Memo.GapY := 4;
      Memo.LineSpacing := 4;
      Memo.Frame.Typ := [];
      Memo.Text := Texto;
      Objeto := AInforme.FindObject('MemoTotLiqV');
      TfrxMemoView(Objeto).SetBounds(Memo.Left, Memo.Top + Memo.Height,
        Memo.Width, 32);
      Memo := TfrxMemoView(Objeto);
      Memo.Visible := True;
      Memo.Color := $00EFEFEF;
      Memo.Frame.Typ := [ftTop];
      Memo.Frame.Color := clGray;
      Memo.GapX := 8;
      Memo.AllowExpressions := False;
      Memo.Text := STotalAPagar + ': ' + Importe('TOTAL_LIQUIDO_FACC');
    end;
  end;
end;

procedure AdaptarInformeCompraDirecta(AInforme: TfrxReport;
  ACabecera: TDataSet; AVerticalOriginal: Boolean);
var
  iIndice: Integer;
  oComponente: TfrxComponent;
  oMemo: TfrxMemoView;
  oResumen: TfrxReportSummary;
  EsRecibo: Boolean;
begin
  if EsCompraDirecta(ACabecera) then
  begin
    oResumen := nil;
    EsRecibo := ModalidadCompra(
      ACabecera.FieldByName('MODALIDAD_FACC').AsString) = mcdReagp;
    for iIndice := 0 to AInforme.AllObjects.Count - 1 do
    begin
      oComponente := AInforme.AllObjects[iIndice];
      if oComponente is TfrxReportSummary then
        oResumen := TfrxReportSummary(oComponente);
      if oComponente is TfrxMemoView then
      begin
        oMemo := TfrxMemoView(oComponente);
        if EsRecibo then
          AdaptarTextosReagp(oMemo);
        oMemo.Text := SustituirCampos(string(oMemo.Text));
        if ACabecera.FieldByName('DOCUMENTO_FISCAL_FACC').AsString <> '' then
          oMemo.Text := StringReplace(string(oMemo.Text),
            'Factura."DOCUMENTO_FORMATO"', 'Factura."DOCUMENTO_FISCAL_FACC"',
            [rfReplaceAll]);
        if SameText(oMemo.Name, 'MemoEmpCif') or
           SameText(oMemo.Name, 'MemoEmpCifV') then
          oMemo.Text := 'NIF: [Factura."NIF_EMPRESA_FACC"]';
        if SameText(oMemo.Name, 'MemoTitulo') or
           SameText(oMemo.Name, 'MemoTituloV') or
           (Pos('FACTURA DE COMPRA', UpperCase(oMemo.Text)) > 0) or
           (Pos('RECIBO DE COMPENSACIÓN REAGP', UpperCase(oMemo.Text)) > 0) then
          oMemo.Text := TituloCompra(ACabecera);
        if Trim(string(oMemo.Text)) = 'ALMACÉN DESTINO' then
          oMemo.Text := SDestinatario;
        if Trim(string(oMemo.Text)) = 'PROVEEDOR' then
          oMemo.Text := SEmisorBeneficiario;
      end;
    end;
    if AVerticalOriginal then
    begin
      MaquetarCabeceraVertical(AInforme, ACabecera);
      MaquetarLineasVerticales(AInforme);
      if not EsRecibo then
        MaquetarDesgloseAutofactura(AInforme);
    end;
    if EsRecibo then
      AplicarTotalesRecibo(AInforme, ACabecera, AVerticalOriginal);
    if Assigned(oResumen) and
       (AInforme.FindObject('MemoLegalCompraDirecta') = nil) then
    begin
      if AVerticalOriginal then
      begin
        if EsRecibo then
        begin
          oMemo := AInforme.FindObject('MemoTotLiqV') as TfrxMemoView;
          oResumen.Height := oMemo.Top + oMemo.Height + 12;
        end
        else
        begin
          oMemo := AInforme.FindObject('MemoTotalesFiscales') as TfrxMemoView;
          oResumen.Height := oMemo.Top + oMemo.Height + 12;
        end;
        AplicarFormaPagoInformeCompra(AInforme, ACabecera);
      end;
      AgregarPieCompra(AInforme, oResumen, ACabecera, AVerticalOriginal);
    end;
  end;
end;

procedure AdaptarExcelCompraDirecta(ACabecera: TDataSet;
  var AConfiguracion: TDocCompraCabCfg);
begin
  if EsCompraDirecta(ACabecera) then
  begin
    AConfiguracion.Titulo := TituloCompra(ACabecera);
    AConfiguracion.EtiquetaIzq := SDestinatario;
    AConfiguracion.FieldRazonIzq := 'RAZON_SOCIAL_EMPRESA_FACC';
    AConfiguracion.FieldDirIzq := 'DIRECCION1_EMPRESA_FACC';
    AConfiguracion.FieldCPIzq := 'CODIGO_POSTAL_EMPRESA_FACC';
    AConfiguracion.FieldPobIzq := 'POBLACION_EMPRESA_FACC';
    AConfiguracion.FieldProvIzq := 'PROVINCIA_EMPRESA_FACC';
    AConfiguracion.FieldCifIzq := 'NIF_EMPRESA_FACC';
    AConfiguracion.FieldTelIzq := 'MOVIL_EMPRESA_FACC';
    AConfiguracion.FieldRazonPrv := 'RAZON_SOCIAL_PRV_FACC';
    AConfiguracion.FieldDirPrv := 'DIRECCION1_PRV_FACC';
    AConfiguracion.FieldCPPrv := 'CODIGO_POSTAL_PRV_FACC';
    AConfiguracion.FieldPobPrv := 'POBLACION_PRV_FACC';
    AConfiguracion.FieldProvPrv := 'PROVINCIA_PRV_FACC';
    AConfiguracion.FieldCifPrv := 'NIF_PRV_FACC';
    AConfiguracion.FieldTelPrv := 'MOVIL_PRV_FACC';
  end;
end;

end.
