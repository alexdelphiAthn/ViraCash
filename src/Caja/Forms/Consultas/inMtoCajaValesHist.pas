{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoCajaValesHist                                            }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Historico de vales emitidos y redimidos.                                  }
{    Consulta de vales generados desde caja.                                   }
{******************************************************************************}
unit inMtoCajaValesHist;

interface

uses
  inLibRegistroPantallas,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, System.Actions, Vcl.Graphics, Vcl.ActnList,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, inMtoGen, dxSkinsCore,
  dxSkinsDefaultPainters, cxGraphics, cxControls,
  cxLookAndFeels, cxLookAndFeelPainters, cxStyles, cxCustomData, cxFilter,
  cxData, cxDataStorage, cxEdit, cxNavigator, dxDateRanges, Data.DB, cxDBData,
  cxContainer, Vcl.Menus, dxSkinsForm, cxClasses, cxLocalization, Vcl.StdCtrls,
  cxButtons, cxDBNavigator, Vcl.Buttons, dxBevel, cxLabel, cxTextEdit,
  cxGridLevel, cxGridCustomView, cxGridCustomTableView, cxGridTableView,
  cxGridDBTableView, cxGrid, cxPC, Vcl.ExtCtrls, UniDataCajaValesHist,
  cxCheckBox, cxCurrencyEdit, cxSpinEdit, cxBlobEdit,
  dxScrollbarAnnotations, dxCore, cxRadioGroup, Vcl.AppEvnts,
  JvComponentBase, JvEnterTab,
  dxShellDialogs, inLibPermisosIntf, inLibReimpresionOperacionCaja;

type
  TfrmMtoCajaValesHist = class(TfrmMtoGen)
    cxGrdDBTabPrinCODIGO_VL: TcxGridDBColumn;
    cxGrdDBTabPrinCODIGO_PADRE_VL: TcxGridDBColumn;
    cxGrdDBTabPrinPIN_SEGURIDAD_VL: TcxGridDBColumn;
    cxGrdDBTabPrinESTADO_VL: TcxGridDBColumn;
    cxGrdDBTabPrinIMPORTE_NOMINAL_VL: TcxGridDBColumn;
    cxGrdDBTabPrinFECHA_EMISION_VL: TcxGridDBColumn;
    cxGrdDBTabPrinFECHA_CADUCIDAD_VL: TcxGridDBColumn;
    cxGrdDBTabPrinCODIGO_EMPRESA_EMI_VL: TcxGridDBColumn;
    cxGrdDBTabPrinCODIGO_ALMACEN_EMI_VL: TcxGridDBColumn;
    cxGrdDBTabPrinCODIGO_CAJA_EMI_VL: TcxGridDBColumn;
    cxGrdDBTabPrinNUMERO_OPERACION_EMI_VL: TcxGridDBColumn;
    cxGrdDBTabPrinSERIE_FACTURA_EMI_VL: TcxGridDBColumn;
    cxGrdDBTabPrinNRO_FACTURA_EMI_VL: TcxGridDBColumn;
    cxGrdDBTabPrinFECHA_REDENCION_VL: TcxGridDBColumn;
    cxGrdDBTabPrinIMPORTE_REDIMIDO_VL: TcxGridDBColumn;
    cxGrdDBTabPrinCODIGO_EMPRESA_RED_VL: TcxGridDBColumn;
    cxGrdDBTabPrinCODIGO_ALMACEN_RED_VL: TcxGridDBColumn;
    cxGrdDBTabPrinCODIGO_CAJA_RED_VL: TcxGridDBColumn;
    cxGrdDBTabPrinNUMERO_OPERACION_RED_VL: TcxGridDBColumn;
    cxGrdDBTabPrinSERIE_FACTURA_RED_VL: TcxGridDBColumn;
    cxGrdDBTabPrinNRO_FACTURA_RED_VL: TcxGridDBColumn;
    cxGrdDBTabPrinCODIGO_CLIENTE_VL: TcxGridDBColumn;
    cxGrdDBTabPrinOBSERVACIONES_VL: TcxGridDBColumn;
    cxGrdDBTabPrinINSTANTEMODIF: TcxGridDBColumn;
    cxGrdDBTabPrinINSTANTEALTA: TcxGridDBColumn;
    cxGrdDBTabPrinUSUARIOALTA: TcxGridDBColumn;
    cxGrdDBTabPrinUSUARIOMODIF: TcxGridDBColumn;
    btnIrOperacionOrigen: TcxButton;
    alValesHist: TActionList;
    actIrOperacionOrigen: TAction;
    btnIrOperacionRedencion: TcxButton;
    actIrOperacionRedencion: TAction;
    btnReimprimirVale: TcxButton;
    actReimprimirVale: TAction;
    btnSaldoVales: TcxButton;
    btnAnularVale: TcxButton;
    procedure btnAnularValeClick(Sender: TObject);
    procedure btnSaldoValesClick(Sender: TObject);
    procedure actIrOperacionOrigenExecute(Sender: TObject);
    procedure actIrOperacionOrigenUpdate(Sender: TObject);
    procedure actIrOperacionRedencionExecute(Sender: TObject);
    procedure actIrOperacionRedencionUpdate(Sender: TObject);
    procedure actReimprimirValeExecute(Sender: TObject);
    procedure actReimprimirValeUpdate(Sender: TObject);
  private
    dmmCajaValesHist: TdmCajaValesHist;
    FDependenciasReimpresion: TDependenciasReimpresionCaja;
    function ClaveOperacionVale(const ATerminal: string): string;
    procedure IrOperacionVale(const ATerminal: string);
    function PuedeReimprimirVale: Boolean;
  public
    constructor Create(
      AOwner: TComponent;
      const AContexto: TContextoAutorizacionPantalla;
      const ADependencias: TDependenciasReimpresionCaja); reintroduce;
      overload;
    function PuedeAccionMto(AAccion: TAccionPermisoMto): Boolean; override;
    procedure CrearTablaPrincipal; override;
    // Restricción de la precarga a la empresa/almacén/caja del usuario
    function SqlRestriccionUsuario: string; override;
    procedure ResetForm; override;
  end;

implementation

uses
  inLibWin, inLibFiltroUsuario, inLibShowMto, inLibMensajesVcl,
  inLibCajaPantallaInyeccion, inLibMsgFacturas,
  UniDataFacturasOperaciones, inMtoCajaFormatosTicket, inMtoModalImpSaldoVales,
  UniDataPromocionConsultoriaTpv, UniDataCarnetCliente, inLibCarnetCliente,
  inLibIdiomaConsultoria;

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

{ TfrmMtoCajaValesHist }

constructor TfrmMtoCajaValesHist.Create(
  AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const ADependencias: TDependenciasReimpresionCaja);
begin
  ValidarDependenciasReimpresionCaja(ADependencias);
  FDependenciasReimpresion := ADependencias;
  inherited Create(AOwner, AContexto);
end;

function TfrmMtoCajaValesHist.SqlRestriccionUsuario: string;
var
  sEmision: string;
  sRedencion: string;
begin
  // Siempre limitar por empresa emisora o redentora. Las restricciones
  // opcionales de terminal se aplican dentro de su rama correspondiente.
  sEmision := ' AND CODIGO_EMP_EMI_VL = ' +
    QuotedStr(UbicacionSesion.Empresa) + SqlFiltroEmpAlmCaja(
      ContextoSesion, ParametrosApp, '',
      'CODIGO_ALM_EMI_VL', 'CODIGO_CAJA_EMI_VL');
  sRedencion := ' AND CODIGO_EMP_RED_VL = ' +
    QuotedStr(UbicacionSesion.Empresa) + SqlFiltroEmpAlmCaja(
      ContextoSesion, ParametrosApp, '',
      'CODIGO_ALM_RED_VL', 'CODIGO_CAJA_RED_VL');
  Result := ' AND ((1 = 1' + sEmision + ')' +
    ' OR (CODIGO_EMP_RED_VL IS NOT NULL' + sRedencion + '))';
end;

function TfrmMtoCajaValesHist.PuedeAccionMto(
  AAccion: TAccionPermisoMto): Boolean;
begin
  Result := (AAccion in [apmConsultar, apmImprimir, apmExcel]) and
    inherited PuedeAccionMto(AAccion);
end;

procedure TfrmMtoCajaValesHist.CrearTablaPrincipal;
begin
  inherited;
  dsTablaG.AutoEdit := False;
  cxGrdDBTabPrin.OptionsData.Editing := False;
  cxGrdDBTabPrin.OptionsData.Inserting := False;
  cxGrdDBTabPrin.OptionsData.Deleting := False;
  btnGrabar.Visible := False;
  dmmCajaValesHist := tdmDataModule as TdmCajaValesHist;
  dmmCajaValesHist.AplicarRestriccionUsuario(SqlRestriccionUsuario);
  pkFieldName := 'CODIGO_VL';
  actReimprimirVale.Visible := PuedeImprimir;
  btnSaldoVales.Visible := PuedeImprimir or PuedeExportar;
  btnAnularVale.Visible := IdentidadSesion.EsAdministrador;
end;

procedure TfrmMtoCajaValesHist.btnSaldoValesClick(Sender: TObject);
var
  oDialogo: TfrmPrintSaldoVales;
  sFiltroUsuario: string;
begin
  if PuedeImprimir or PuedeExportar then
  begin
    sFiltroUsuario := SqlFiltroEmpAlmCaja(ContextoSesion, ParametrosApp, '',
      'V.CODIGO_ALM_EMI_VL', 'V.CODIGO_CAJA_EMI_VL');
    oDialogo := TfrmPrintSaldoVales.Create(Self, dmmCajaValesHist,
      UbicacionSesion.Empresa, sFiltroUsuario, PuedeImprimir, PuedeExportar);
    try
      oDialogo.ShowModal;
    finally
      oDialogo.Free;
    end;
  end;
end;

procedure TfrmMtoCajaValesHist.btnAnularValeClick(Sender: TObject);
var
  sCodigo, sMotivo, sEmpresa, sTitulo: string;
  bCarnet: Boolean;
begin
  if not IdentidadSesion.EsAdministrador then
    Exit;
  if dsTablaG.DataSet.Active and not dsTablaG.DataSet.IsEmpty then
  begin
    sCodigo := dsTablaG.DataSet.FieldByName('CODIGO_VL').AsString;
    if not EsCodigoValeCarnet(sCodigo) then
      sCodigo := '';
  end;
  sTitulo := TextoConsultoria('Anular vale promocional o de carnet');
  if not InputQuery_fza(sTitulo,
    TextoConsultoria('Código del vale promocional o del carnet'), sCodigo) then
    Exit;

  sCodigo := UpperCase(Trim(sCodigo));
  sEmpresa := UbicacionSesion.Empresa;
  bCarnet := EsCodigoValeCarnet(sCodigo);
  if bCarnet then
    ValidarValeCarnetAnulable(ConexionPrincipal, sEmpresa, sCodigo)
  else
    ValidarValePromocionAnulable(ConexionPrincipal, sEmpresa, sCodigo);
  if not InputQuery_fza(sTitulo, Format(
    TextoConsultoria('Motivo de la anulación del vale %s'), [sCodigo]),
    sMotivo) then
    Exit;

  if bCarnet then
    AnularValeCarnetManual(ConexionPrincipal, sEmpresa, sCodigo, sMotivo,
      IdentidadSesion.Usuario)
  else
    AnularValePromocionManual(ConexionPrincipal, sEmpresa, sCodigo, sMotivo,
      IdentidadSesion.Usuario);
  if bCarnet then
    dsTablaG.DataSet.Refresh;
  ShowMessage_fza(TextoConsultoria('El vale está anulado.'));
end;

procedure TfrmMtoCajaValesHist.ResetForm;
begin
  inherited;
end;

// Operacion de caja que emitio (ATerminal = 'EMI') o redimio ('RED') el
// vale, con la clave que espera el historico de operaciones: empresa,
// almacen, caja y numero separados por comas. Vacia si no hay vale activo
// o no consta la operacion.
function TfrmMtoCajaValesHist.ClaveOperacionVale(
  const ATerminal: string): string;
var
  oVale: TDataSet;
  sOperacion: string;
begin
  Result := '';
  oVale := dsTablaG.DataSet;
  if (oVale <> nil) and oVale.Active and (not oVale.IsEmpty) then
  begin
    sOperacion :=
      Trim(oVale.FieldByName(
        'NUMERO_OPERACION_' + ATerminal + '_VL').AsString);
    if sOperacion <> '' then
      Result :=
        Trim(oVale.FieldByName(
          'CODIGO_EMP_' + ATerminal + '_VL').AsString) + ',' +
        Trim(oVale.FieldByName(
          'CODIGO_ALM_' + ATerminal + '_VL').AsString) + ',' +
        Trim(oVale.FieldByName(
          'CODIGO_CAJA_' + ATerminal + '_VL').AsString) + ',' +
        sOperacion;
  end;
end;

procedure TfrmMtoCajaValesHist.IrOperacionVale(const ATerminal: string);
var
  sClave: string;
begin
  sClave := ClaveOperacionVale(ATerminal);
  if sClave <> '' then
    ShowMto(Self.Owner, 'CajaOperacionesHist', sClave);
end;

procedure TfrmMtoCajaValesHist.actIrOperacionOrigenExecute(
  Sender: TObject);
begin
  IrOperacionVale('EMI');
end;

procedure TfrmMtoCajaValesHist.actIrOperacionOrigenUpdate(
  Sender: TObject);
begin
  TAction(Sender).Enabled := ClaveOperacionVale('EMI') <> '';
end;

procedure TfrmMtoCajaValesHist.actIrOperacionRedencionExecute(
  Sender: TObject);
begin
  IrOperacionVale('RED');
end;

procedure TfrmMtoCajaValesHist.actIrOperacionRedencionUpdate(
  Sender: TObject);
begin
  TAction(Sender).Enabled := ClaveOperacionVale('RED') <> '';
end;

// El vale no tiene ticket propio: sale en el de la venta que lo emitio
// (codigo e importe a favor), asi que se reimprime ese ticket.
function TfrmMtoCajaValesHist.PuedeReimprimirVale: Boolean;
begin
  Result := PuedeImprimir and (ClaveOperacionVale('EMI') <> '');
end;

procedure TfrmMtoCajaValesHist.actReimprimirValeUpdate(Sender: TObject);
begin
  TAction(Sender).Enabled := PuedeReimprimirVale;
end;

procedure TfrmMtoCajaValesHist.actReimprimirValeExecute(Sender: TObject);
var
  oVale: TDataSet;
  Entorno: TEntornoReimpresionCaja;
  Operacion: TOperacionReimpresionCaja;
begin
  if PuedeReimprimirVale then
  begin
    oVale := dsTablaG.DataSet;
    Operacion := Default(TOperacionReimpresionCaja);
    Operacion.Empresa := oVale.FieldByName('CODIGO_EMP_EMI_VL').AsString;
    Operacion.Almacen := oVale.FieldByName('CODIGO_ALM_EMI_VL').AsString;
    Operacion.Caja := oVale.FieldByName('CODIGO_CAJA_EMI_VL').AsString;
    Operacion.NumeroOperacion :=
      oVale.FieldByName('NUMERO_OPERACION_EMI_VL').AsString;
    Operacion.TieneFactura :=
      Trim(oVale.FieldByName('NUMERO_FAC_EMI_VL').AsString) <> '';
    Entorno := Default(TEntornoReimpresionCaja);
    Entorno.ParametrosApp := ParametrosApp;
    Entorno.ParametrosCaja := ParametrosCaja;
    Entorno.Preview := PreviewTicket;
    Entorno.Unidades := UnidadesMedida;
    Entorno.EmpresaSesion := UbicacionSesion.Empresa;
    Entorno.PdfPendiente :=
      CrearArchivoPdfPendienteUniDAC(ConexionPrincipal);
    Entorno.PdfContexto := ContextoSesion;
    Entorno.PdfLog := RegistroLog;
    Entorno.TicketFormato := CrearTicketFormatoCaja(
      ConexionPrincipal, ParametrosCaja, PreviewTicket);
    Screen.Cursor := crHourGlass;
    try
      if not ReimprimirOperacionCaja(
        Entorno,
        FDependenciasReimpresion,
        Operacion,
        'DEBUG') then
        ShowMessage_fza(SErrorOperacionSinTicket);
    finally
      Screen.Cursor := crDefault;
    end;
  end;
end;

initialization
  RegistrarPantalla(TfrmMtoCajaValesHist);
  ForceReferenceToClass(TfrmMtoCajaValesHist);
end.
