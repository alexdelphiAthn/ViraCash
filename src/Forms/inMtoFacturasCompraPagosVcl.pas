{******************************************************************************}
{                                                                              }
{  Coordinacion VCL de efectos y pagos de facturas de compra.                  }
{                                                                              }
{******************************************************************************}
unit inMtoFacturasCompraPagosVcl;

interface

uses
  System.Classes, System.SysUtils, Data.DB,
  inLibSeleccionBancoEmpresaPersistenciaIntf, UniDataFacturasCompra,
  UniDataEfectosCompra;

type
  TObtenerBancoDefectoProveedor = reference to function(
    const ACodigoProveedor: string): string;
  TGenerarEfectosCompra = reference to function(
    const ACodigoBancoEmpresa, AIban: string): Integer;
  TGuardarReprogramacionEfecto = reference to procedure(
    const ACambio: TReprogramacionEfectoCompra);
  TRegistrarPagoEfectoCompra = reference to function(
    ANumeroEfecto: Integer;
    AFecha: TDateTime;
    AImporte: Double;
    const ATipo, AReferencia: string): Integer;

procedure GenerarEfectosFacturaCompraVcl(
  AOwner: TComponent;
  ACabecera: TDataSet;
  const ARepositorio: IRepositorioSeleccionBancoEmpresa;
  const ATieneTipoEfectoActivo: TFunc<Boolean>;
  const AObtenerBancoDefecto: TObtenerBancoDefectoProveedor;
  const AGenerarEfectos: TGenerarEfectosCompra);
procedure RegistrarPagoFacturaCompraVcl(
  AEfectos: TDataSet;
  const ARegistrarPago: TRegistrarPagoEfectoCompra;
  const AMensajeConciliado, AMensajeError: string);

procedure EditarVencimientoEfectoCompraVcl(AEfectos: TDataSet;
  const AGuardar: TGuardarReprogramacionEfecto);

procedure ImprimirReciboPagoCompraVcl(AOwner: TComponent;
  ADataModule: TdmFacturasCompra);

implementation

uses
  inLibMensajesVcl, UniDataComprasAgricultores,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  System.DateUtils, inLibErroresBBDD, inLibMsgCompras,
  inMtoModalRegistrarPago, inMtoModalSeleccionarBanco, inMtoModalImpRecFac;


procedure GenerarEfectosFacturaCompraVcl(
  AOwner: TComponent;
  ACabecera: TDataSet;
  const ARepositorio: IRepositorioSeleccionBancoEmpresa;
  const ATieneTipoEfectoActivo: TFunc<Boolean>;
  const AObtenerBancoDefecto: TObtenerBancoDefectoProveedor;
  const AGenerarEfectos: TGenerarEfectosCompra);
var
  Resultado: Integer;
  Empresa: string;
  Proveedor: string;
  BancoPreferido: string;
  Banco: TSeleccionBancoResult;
begin
  if Assigned(ACabecera) and
     not SameText(ACabecera.FieldByName('ESTADO_FACC').AsString,
       'CERRADA') then
    ShowMessage_fza(SAvisoGenerarEfectosFacturaAbierta)
  else if Assigned(ACabecera) and not ATieneTipoEfectoActivo() then
    ShowMessage_fza(SAvisoTipoEfectoPagoActivo)
  else if Assigned(ACabecera) then
  begin
    Empresa := ACabecera.FieldByName('CODIGO_EMP_FACC').AsString;
    Proveedor := ACabecera.FieldByName(
      CampoEmisorCompra(ACabecera)).AsString;
    BancoPreferido := AObtenerBancoDefecto(Proveedor);
    Banco := TfrmModalSeleccionarBanco.Ejecutar(
      AOwner,
      Empresa,
      ubePago,
      ARepositorio,
      BancoPreferido);
    if not Banco.Aceptado then
      ShowMessage_fza(SInfoGeneracionEfectosPagoCancelada)
    else
    begin
      Resultado := AGenerarEfectos(Banco.CodigoEmpban, Banco.Iban);
      if Resultado > 0 then
        ShowMessage_fza(Format(SInfoEfectosPagoGenerados, [Resultado]))
      else if Resultado = -2 then
        ShowMessage_fza(SAvisoGenerarEfectosFacturaAbierta)
      else if Resultado = 0 then
        ShowMessage_fza(SAvisoEfectosPagoNoGenerados)
      else
        ShowMessage_fza(SErrorGenerarEfectosPagoSinBorrador);
    end;
  end;
end;

procedure RegistrarPagoFacturaCompraVcl(
  AEfectos: TDataSet;
  const ARegistrarPago: TRegistrarPagoEfectoCompra;
  const AMensajeConciliado, AMensajeError: string);
var
  Formulario: TfrmModalRegistrarPago;
  Clave: TClaveEfectoCompra;
  Resultado: Integer;
  Pendiente: Double;
begin
  if Assigned(AEfectos) and AEfectos.Active and
     (not AEfectos.IsEmpty) then
  begin
    Clave.SerieFac := AEfectos.FieldByName('SERIE_FACC_EFEC').AsString;
    Clave.NumeroFac := AEfectos.FieldByName('NUMERO_FACC_EFEC').AsString;
    Clave.NumeroEfec := AEfectos.FieldByName('NUMERO_EFEC').AsInteger;
    Pendiente := AEfectos.FieldByName('IMPORTE_PENDIENTE_EFEC').AsFloat;
    if Pendiente < 0 then
      ShowMessage_fza(SAvisoPagoEfectoNegativo)
    else
    begin
    Formulario := TfrmModalRegistrarPago.Create(nil);
    try
      Formulario.SetDatos(
        Format(
          STituloRegistrarPagoEfectoFacturaCompra,
          [Clave.NumeroEfec,
           FormatDateTime(
             'dd/mm/yyyy',
             AEfectos.FieldByName('FECHA_VENCIMIENTO_EFEC').AsDateTime),
           Pendiente]),
        Pendiente);
      if Formulario.ShowModal = mrOk then
      begin
        Resultado := ARegistrarPago(
          Clave.NumeroEfec,
          Formulario.Fecha,
          Formulario.Importe,
          Formulario.Tipo,
          Formulario.Referencia);
        if Resultado > 0 then
          ShowMessage_fza(AMensajeConciliado)
        else if Resultado = 0 then
          ShowMessage_fza(EstadoPagoEfectoCompra(AEfectos, Clave,
            AMensajeError))
        else
          ShowMessage_fza(AMensajeError);
      end;
    finally
      Formulario.Free;
    end;
    end;
  end
  else
    ShowMessage_fza(SErrorEfectoCompraNoSeleccionado);
end;

procedure EditarVencimientoEfectoCompraVcl(AEfectos: TDataSet;
  const AGuardar: TGuardarReprogramacionEfecto);
var
  rCambio: TReprogramacionEfectoCompra;
  aValores: array[0..2] of string;
  CampoRef: TField;
begin
  if not Assigned(AEfectos) or not AEfectos.Active or AEfectos.IsEmpty then
    ShowMessage_fza(SErrorEfectoCompraNoSeleccionado)
  else if not SameText(AEfectos.FieldByName('ESTADO_EFEC').AsString,
    'PENDIENTE') then
    ShowMessage_fza(SAvisoEfectoCompraNoPendiente)
  else
  begin
    rCambio.Clave.SerieFac := AEfectos.FieldByName('SERIE_FACC_EFEC').AsString;
    rCambio.Clave.NumeroFac := AEfectos.FieldByName('NUMERO_FACC_EFEC').AsString;
    rCambio.Clave.NumeroEfec := AEfectos.FieldByName('NUMERO_EFEC').AsInteger;
    rCambio.FechaAnterior :=
      AEfectos.FieldByName('FECHA_VENCIMIENTO_EFEC').AsDateTime;
    rCambio.ImporteAnterior := AEfectos.FieldByName('IMPORTE_EFEC').AsCurrency;
    aValores[0] := '';
    if rCambio.FechaAnterior <> 0 then
      aValores[0] := DateToStr(rCambio.FechaAnterior);
    aValores[1] := CurrToStr(rCambio.ImporteAnterior);
    CampoRef := AEfectos.FieldByName('REFERENCIA_DOCUMENTO_EFEC');
    rCambio.ReferenciaAnterior := CampoRef.AsString;
    aValores[2] := rCambio.ReferenciaAnterior;
    if InputQuery(STituloEditarVencimientoEfectoCompra,
      [SCaptionFechaVencimientoEfectoCompra,
      SCaptionImporteVencimientoEfectoCompra, SCaptionReferenciaEfectoCompra],
      aValores,
      function(const Val: array of string): Boolean
      begin
        Result := TryStrToDate(Val[0], rCambio.FechaNueva) and
          (YearOf(rCambio.FechaNueva) >= 1000) and
          TryStrToCurr(Val[1], rCambio.ImporteNuevo);
        if not Result then
          ShowMessage_fza(SAvisoDatosVencimientoEfectoCompra)
        else
        begin
          rCambio.ReferenciaNueva := Val[2];
          if Val[2] <> rCambio.ReferenciaAnterior then
            rCambio.ReferenciaNueva := Trim(Val[2]);
          Result := (CampoRef.Size <= 0) or
            (Length(rCambio.ReferenciaNueva) <= CampoRef.Size);
          if not Result then
            ShowMessage_fza(Format(SAvisoReferenciaEfectoCompraLarga,
              [CampoRef.Size]));
        end;
      end) then
    begin
      try
        AGuardar(rCambio);
      except
        on E: EValidacionBBDD do
          ShowMessage_fza(E.Message);
      end;
    end;
  end;
end;

procedure ImprimirReciboPagoCompraVcl(AOwner: TComponent;
  ADataModule: TdmFacturasCompra);
var
  oFormulario: TfrmPrintRecFac;
  oEfectos: TDataSet;
begin
  oEfectos := ADataModule.unqryEfectos;
  if (not oEfectos.Active) or oEfectos.IsEmpty then
    ShowMessage_fza(SErrorEfectoCompraNoSeleccionado)
  else if oEfectos.FieldByName('IMPORTE_PAGADO_EFEC').AsCurrency <= 0 then
    ShowMessage_fza(SRegistrarPagoAntesDeRecibo)
  else
  begin
    oFormulario := TfrmPrintRecFac.Create(AOwner);
    try
      oFormulario.edtSerie.Text :=
        ADataModule.unqryTablaG.FieldByName('SERIE_FACC').AsString;
      oFormulario.edtNroFac.Text :=
        ADataModule.unqryTablaG.FieldByName('NUMERO_FACC').AsString;
      oFormulario.PrepararEfectosCompra(
        ADataModule.unqryTablaG.Connection,
        oEfectos.FieldByName('NUMERO_EFEC').AsString);
      oFormulario.ShowModal;
    finally
      FreeAndNil(oFormulario);
    end;
  end;
end;

end.
