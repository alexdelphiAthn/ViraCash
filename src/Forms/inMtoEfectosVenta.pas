{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoEfectosVenta                                             }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       10/06/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Cartera de efectos de cobro a cliente (consulta).                       }
{******************************************************************************}
unit inMtoEfectosVenta;

interface

uses
  inLibRegistroPantallas,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, System.UITypes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, inMtoGen, dxSkinsCore,
  dxSkinsDefaultPainters, cxGraphics, cxControls,
  cxLookAndFeels, cxLookAndFeelPainters, cxStyles, cxCustomData, cxFilter,
  cxData, cxDataStorage, cxEdit, cxNavigator, dxDateRanges, Data.DB, cxDBData,
  cxContainer, Vcl.Menus, dxSkinsForm, cxClasses, cxLocalization, Vcl.StdCtrls,
  cxButtons, cxDBNavigator, Vcl.Buttons, dxBevel, cxLabel, cxTextEdit,
  cxGridLevel, cxGridCustomView, cxGridCustomTableView, cxGridTableView,
  cxGridDBTableView, cxGrid, cxPC, Vcl.ExtCtrls, UniDataEfectosVenta,
  cxCheckBox, cxSpinEdit, cxBlobEdit, dxScrollbarAnnotations, dxCore,
  cxRadioGroup, cxCurrencyEdit, Vcl.AppEvnts, JvComponentBase, JvEnterTab,
  dxShellDialogs, inLibFusionEfectosIntf, inLibPermisosIntf;

type
  TfrmMtoEfectosVenta = class(TfrmMtoGen)
    dbcGrdDBTabPrinEMPRESA_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinNUMERO_FAC_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinSERIE_FAC_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinNUMERO_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinNOMBRE_CLI_VIEW_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinDESCRIPCION_TEFE_VIEW_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinFECHA_VENCIMIENTO_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinIMPORTE_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinIMPORTE_PENDIENTE_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinESTADO_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinREFERENCIA_DOCUMENTO_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinFECHA_COBRO_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinNUMERO_REMV_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinTIPO_COBRO_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinREFERENCIA_COBRO_EFV: TcxGridDBColumn;
    dbcGrdDBTabPrinUSUARIO_COBRO_EFV: TcxGridDBColumn;
    btnRegistrarCobro: TcxButton;
    btnFusionarEfectos: TcxButton;
    btnEditarVencimiento: TcxButton;
    procedure btnEditarVencimientoClick(Sender: TObject);
    procedure btnRegistrarCobroClick(Sender: TObject);
    procedure btnFusionarEfectosClick(Sender: TObject);
  private
    FCasoUsoFusionEfectos: ICasoUsoFusionEfectos;
  protected
    function PuedeAccionMto(AAccion: TAccionPermisoMto): Boolean; override;
  public
    dmmEfectosVenta: TdmEfectosVenta;
    function ContarHijosActivos: Integer; override;
    procedure CrearTablaPrincipal; override;
    procedure ResetForm; override;
    // Restricción de la precarga a la empresa del usuario
    function SqlRestriccionUsuario: string; override;
  end;

implementation

uses
  inLibMensajesVcl, inLibGestorGuardianBorradoMto,
  inLibWin, inMtoModalRegistrarPago, inLibFiltroUsuario,
  inLibMsgComun, inLibMsgVentas, inLibMsgFacturas, inLibFusionEfectos,
  UniDataFacturasOperaciones,
  UniDataFusionEfectos, inMtoFusionEfectosVcl;

function CrearContextoFusionEfectosVentaVcl(
  AFormulario: TfrmMtoEfectosVenta): TContextoFusionEfectosVcl;
begin
  Result := Default(TContextoFusionEfectosVcl);
  Result.Vista := AFormulario.cxGrdDBTabPrin;
  Result.CasoUso := AFormulario.FCasoUsoFusionEfectos;
  Result.IndiceSerie :=
    AFormulario.dbcGrdDBTabPrinSERIE_FAC_EFV.Index;
  Result.IndiceNumero :=
    AFormulario.dbcGrdDBTabPrinNUMERO_FAC_EFV.Index;
  Result.IndiceEfecto :=
    AFormulario.dbcGrdDBTabPrinNUMERO_EFV.Index;
  Result.MensajeSeleccionInsuficiente :=
    SErrorEfectosVentaFusionInsuficientes;
end;

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

function TfrmMtoEfectosVenta.PuedeAccionMto(
  AAccion: TAccionPermisoMto): Boolean;
begin
  Result := (AAccion <> apmInsertar) and inherited PuedeAccionMto(AAccion);
end;

procedure TfrmMtoEfectosVenta.btnEditarVencimientoClick(Sender: TObject);
var
  Datos: TDataSet;
  Valores: array[0..1] of string;
  Fecha: TDateTime;
begin
  Datos := dmmEfectosVenta.unqryTablaG;
  if not ListaFiltradaVacia and PuedeAccionMto(apmModificar) then
  begin
    if not Datos.Active or Datos.IsEmpty or
      not SameText(Datos.FieldByName('ESTADO_EFV').AsString, 'PENDIENTE') or
      (Datos.FieldByName('IMPORTE_COBRADO_EFV').AsCurrency <> 0) or
      (Datos.FieldByName('NUMERO_REMV_EFV').AsString <> '') then
      ShowMessage_fza(SAvisoEfectoVentaNoPendiente)
    else
    begin
      Valores[0] := Datos.FieldByName('FECHA_VENCIMIENTO_EFV').AsString;
      Valores[1] := Datos.FieldByName('REFERENCIA_DOCUMENTO_EFV').AsString;
      if InputQuery(STituloEditarVencimientoEfectoVenta,
        [SCaptionFechaVencimientoEfectoVenta, SCaptionReferenciaEfectoVenta],
        Valores,
        function(const Val: array of string): Boolean
        begin
          Result := TryStrToDate(Val[0], Fecha) and
            (Fecha >= EncodeDate(1000, 1, 1)) and (Length(Val[1]) <= 100);
          if not Result then
            ShowMessage_fza(SAvisoDatosVencimientoEfectoVenta);
        end) then
      begin
        if Datos.State = dsEdit then
          Datos.Cancel;
        if not dmmEfectosVenta.EditarVencimiento(Fecha, Trim(Valores[1])) then
          ShowMessage_fza(SAvisoEfectoVentaModificado);
      end;
    end;
  end;
end;

function TfrmMtoEfectosVenta.ContarHijosActivos: Integer;
begin
  // BeforeDelete valida los cobros y remesas antes de pedir confirmación.
  Result := cBorradoConConfirmacionPropia;
end;

procedure TfrmMtoEfectosVenta.CrearTablaPrincipal;
begin
  inherited;
  VincularBarraAlRegistro;
  dmmEfectosVenta := tdmDataModule as TdmEfectosVenta;
  FCasoUsoFusionEfectos := CrearCasoUsoFusionEfectos(
    CrearRepositorioFusionEfectosVentaUniDAC(dmmEfectosVenta));
  pkFieldName := 'SERIE_FAC_EFV;NUMERO_FAC_EFV;NUMERO_EFV';
end;

procedure TfrmMtoEfectosVenta.ResetForm;
begin
  inherited;
end;

function TfrmMtoEfectosVenta.SqlRestriccionUsuario: string;
begin
  // Los efectos de venta llevan la empresa de la factura origen en
  // cabecera; sin almacén ni caja.
  Result := SqlFiltroEmpAlmCaja(
    ContextoSesion,
    ParametrosApp,
    'CODIGO_EMP_EFV',
    '',
    '');
end;

procedure TfrmMtoEfectosVenta.btnRegistrarCobroClick(Sender: TObject);
var
  frm: TfrmModalRegistrarPago;
  q: TDataSet;
  iEfe, iRes: Integer;
  fPend: Double;
  sSerie, sNumero: string;
begin
  inherited;
  if not ListaFiltradaVacia and Assigned(dmmEfectosVenta) and
     dmmEfectosVenta.unqryTablaG.Active and
     (not dmmEfectosVenta.unqryTablaG.IsEmpty) then
  begin
    q     := dmmEfectosVenta.unqryTablaG;
    sSerie := q.FieldByName('SERIE_FAC_EFV').AsString;
    sNumero := q.FieldByName('NUMERO_FAC_EFV').AsString;
    iEfe  := q.FieldByName('NUMERO_EFV').AsInteger;
    fPend := q.FieldByName('IMPORTE_PENDIENTE_EFV').AsFloat;
    if EfectosGestionadosPorAbono(ConexionPrincipal, sSerie, sNumero,
       False) then
      ShowMessage_fza(SAvisoAbonoTotalCobroBloqueado)
    else if (Abs(fPend) <= 0.0001) or
       SameText(q.FieldByName('ESTADO_EFV').AsString, 'ANULADO') then
      ShowMessage_fza(SErrorEfectoSinImportePendiente)
    else
    begin
      frm := TfrmModalRegistrarPago.Create(nil);
      try
        frm.SetDatos(
          Format(STituloRegistrarCobroEfectoVenta, [iEfe, fPend]),
          Abs(fPend));
        if fPend < 0 then
          frm.Caption := STituloDevolucionCliente;
        if frm.ShowModal = mrOk then
        begin
          iRes := dmmEfectosVenta.RegistrarCobro(
            sSerie, sNumero, iEfe, frm.Fecha, frm.Importe, frm.Tipo, frm.Referencia);
          if iRes > 0 then
          begin
            if fPend < 0 then
              ShowMessage_fza(SInfoDevolucionClienteRegistrada)
            else
              ShowMessage_fza(SInfoEfectoConciliado);
          end
          else if iRes = -3 then
            ShowMessage_fza(SAvisoAbonoTotalCobroBloqueado)
          else
            ShowMessage_fza(dmmEfectosVenta.DescribirCobroRechazado(
              sSerie, sNumero, iEfe));
        end;
      finally
        frm.Free;
      end;
    end;
  end
  else
    ShowMessage_fza(SErrorEfectoNoSeleccionado);
end;

procedure TfrmMtoEfectosVenta.btnFusionarEfectosClick(Sender: TObject);
begin
  inherited;
  if not Assigned(dmmEfectosVenta) then
    ShowMessage_fza(SErrorCarteraEfectosNoAbierta)
  else if not ListaFiltradaVacia then
    TCoordinadorFusionEfectosVcl.Ejecutar(
      CrearContextoFusionEfectosVentaVcl(Self));
end;

initialization
  RegistrarPantalla(TfrmMtoEfectosVenta);
  ForceReferenceToClass(TfrmMtoEfectosVenta);
end.


