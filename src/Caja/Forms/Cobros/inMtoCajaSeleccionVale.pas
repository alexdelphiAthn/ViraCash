{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoCajaSeleccionVale                                        }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Busqueda y seleccion de vales pendientes de redencion.                    }
{    Filtra por vale o documento de emisión y devuelve el vale al cobro.       }
{******************************************************************************}
unit inMtoCajaSeleccionVale;

{
  Formulario modal para buscar y seleccionar un vale pendiente de redención.

  El código completo identifica el vale. Si se exige PIN se valida en la
  consulta junto con el ámbito del terminal. La lista se vacía al editar.
}

interface

uses
  Winapi.Windows, Winapi.Messages, System.Types,
  System.SysUtils, System.Variants, System.Classes, System.Math,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Data.DB,
  // DevExpress
  cxGraphics, cxControls, cxLookAndFeels, cxLookAndFeelPainters,
  cxContainer, cxEdit, cxTextEdit, cxMaskEdit, cxCurrencyEdit,
  cxLabel, cxButtons, cxGroupBox,
  cxCustomData, cxFilter, cxData, cxDataStorage, cxNavigator,
  cxDBData, cxGridLevel, cxClasses,
  cxGridCustomView, cxGridCustomTableView, cxGridTableView,
  cxGridDBTableView, cxGrid,
  inMtoFrmBase, Vcl.Menus, cxStyles, dxDateRanges,
  dxScrollbarAnnotations, inLibInformesCajaPersistenciaIntf,
  inLibCajaPantallaInyeccion, inLibFaseCobroPersistenciaIntf;

type
  // Record con los datos del vale seleccionado que se devuelve al formulario
  // padre
  TValeSeleccionado = record
    CodigoVale:   string;
    PinSeguridad: string;
    Importe:      Currency;
    Descripcion:  string;
  end;

  TfrmMtoCajaSeleccionVale = class(TfrmBase)
    pnlPrincipal:   TPanel;
    pnlSuperior:    TPanel;
    pnlBotones:     TPanel;
    lblBuscar:      TcxLabel;
    edtBuscar:      TcxTextEdit;
    btnBuscar:      TcxButton;
    cxgrdVales:     TcxGrid;
    dbtvVales:      TcxGridDBTableView;
    cxgrdlvlVales:  TcxGridLevel;
    colCodigo:      TcxGridDBColumn;
    colEmpresa:     TcxGridDBColumn;
    colAlmacenEmisor:TcxGridDBColumn;
    colCajaEmisora: TcxGridDBColumn;
    colOperacion: TcxGridDBColumn;
    colSerieFactura: TcxGridDBColumn;
    colNumeroFactura: TcxGridDBColumn;
    colEstado:      TcxGridDBColumn;
    colImporte:     TcxGridDBColumn;
    colFechaEmision:TcxGridDBColumn;
    colCaducidad:   TcxGridDBColumn;
    colObservaciones:TcxGridDBColumn;
    dsVales:        TDataSource;
    btnAceptar:     TcxButton;
    btnCancelar:    TcxButton;
    lblPin: TcxLabel;
    edtPin: TcxTextEdit;
    cxLabel1: TcxLabel; // Etiqueta F2 → Cancelar / ESC
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure btnAceptarClick(Sender: TObject);
    procedure btnCancelarClick(Sender: TObject);
    procedure btnBuscarClick(Sender: TObject);
    procedure FormShortCut(var Msg: TWMKey; var Handled: Boolean);
    procedure dbtvValesDblClick(Sender: TObject);
    procedure dbtvValesFocusedRecordChanged(Sender: TcxCustomGridTableView;
      APrevFocusedRecord, AFocusedRecord: TcxCustomGridRecord;
      ANewItemRecordFocusingChanged: Boolean);
    procedure btnESCClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    FDatos: TDataSet;
    FUltimoClic: UInt64;
    FPosicionClic: TPoint;
    FClicsBuscar: Integer;
    FRestriccionVales: TRestriccionCanjeVale;
    FValeSeleccionado: TValeSeleccionado;
    FRepositorioPersistencia: IRepositorioInformesCaja;
    FResultado: IResultadoInformeCaja;
    FExigirPin: Boolean;
    procedure SoltarRatonBuscar(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure LimpiarVales(Sender: TObject);
    function RequierePin: Boolean;
    procedure CargarVales(const AFiltro: string);
    procedure ActualizarBotonAceptar;
    procedure AvisarValeNoDisponible(const ACodigo: string;
      const AVale: TValeNoDisponible);
    function ValidarAmbitoVale: Boolean;
    function ValidarPinYSeleccionar: Boolean;
    procedure ConfigurarGrid;
  public
    constructor Create(
      AOwner: TComponent;
      const ARepositorio: IRepositorioInformesCaja;
      const ARestriccion: TRestriccionCanjeVale); reintroduce;
      overload;
    class function Ejecutar(
      out AValeSeleccionado: TValeSeleccionado): Boolean; overload;
    class function Ejecutar(
      const ARepositorio: IRepositorioInformesCaja;
      const ARestriccion: TRestriccionCanjeVale;
      out AValeSeleccionado: TValeSeleccionado): Boolean; overload;
  end;

implementation

{$R *.dfm}

uses
  inLibMensajesVcl,
  inLibMsgCaja, inLibMsgPresupuestos;

// FZ-ISSUE-3096. El Intro de la siguiente etiqueta no acepta el aviso.
procedure AvisarSeleccionVale(const AMensaje: string);
begin
  AvisarConLector_fza(AMensaje, SReleerTrasPrecioPresupuesto);
end;

{ TfrmMtoCajaSeleccionVale }

constructor TfrmMtoCajaSeleccionVale.Create(
  AOwner: TComponent;
  const ARepositorio: IRepositorioInformesCaja;
  const ARestriccion: TRestriccionCanjeVale);
begin
  ValidarDependenciaCaja(ARepositorio, 'selección de vales');
  FRepositorioPersistencia := ARepositorio;
  FRestriccionVales := ARestriccion;
  inherited Create(AOwner);
end;

class function TfrmMtoCajaSeleccionVale.Ejecutar(
  out AValeSeleccionado: TValeSeleccionado): Boolean;
begin
  ValidarDependenciaCaja(nil, 'selección de vales');
  Result := False;
end;

class function TfrmMtoCajaSeleccionVale.Ejecutar(
  const ARepositorio: IRepositorioInformesCaja;
  const ARestriccion: TRestriccionCanjeVale;
  out AValeSeleccionado: TValeSeleccionado): Boolean;
var
  Frm: TfrmMtoCajaSeleccionVale;
begin
  ValidarDependenciaCaja(ARepositorio, 'selección de vales');
  Result := False;
  Frm := TfrmMtoCajaSeleccionVale.Create(Application, ARepositorio,
    ARestriccion);
  try
    if Frm.ShowModal = mrOk then
    begin
      AValeSeleccionado := Frm.FValeSeleccionado;
      Result := True;
    end;
  finally
    FreeAndNil(Frm);
  end;
end;

procedure TfrmMtoCajaSeleccionVale.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  case Key of
    VK_F12:
      begin
        Key := 0; // Consumimos la tecla
        // Solo ejecuta la acción si el botón aceptar está activo (hay un vale
        // válido seleccionado)
        if btnAceptar.Enabled then
          btnAceptarClick(Self);
      end;
    VK_ESCAPE:
      begin
        Key := 0; // Consumimos la tecla
        btnCancelarClick(Self);
      end;
  end;
end;

procedure TfrmMtoCajaSeleccionVale.FormCreate(Sender: TObject);
begin
  inherited;
  ValidarDependenciaCaja(
    FRepositorioPersistencia,
    'selección de vales');
  Self.KeyPreview := True;
  Self.OnKeyDown := FormKeyDown;
  Self.OnShortCut := FormShortCut;
  edtBuscar.OnMouseUp := SoltarRatonBuscar;
  edtBuscar.Properties.OnChange := LimpiarVales;
  edtPin.Properties.OnChange := LimpiarVales;
  ConfigurarGrid;
end;

procedure TfrmMtoCajaSeleccionVale.SoltarRatonBuscar(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Ahora: UInt64;
begin
  if Button = mbLeft then
  begin
    Ahora := GetTickCount64;
    if (Ahora - FUltimoClic > GetDoubleClickTime) or
       (Abs(X - FPosicionClic.X) > GetSystemMetrics(SM_CXDOUBLECLK)) or
       (Abs(Y - FPosicionClic.Y) > GetSystemMetrics(SM_CYDOUBLECLK)) then
      FClicsBuscar := 0;
    FUltimoClic := Ahora;
    FPosicionClic := Point(X, Y);
    Inc(FClicsBuscar);
    if FClicsBuscar = 3 then
    begin
      edtBuscar.SelectAll;
      FClicsBuscar := 0;
    end;
  end
  else
    FClicsBuscar := 0;
end;

procedure TfrmMtoCajaSeleccionVale.FormDestroy(Sender: TObject);
begin
  dsVales.DataSet := nil;
  FDatos := nil;
  FResultado := nil;
  FRepositorioPersistencia := nil;
  inherited;
end;

procedure TfrmMtoCajaSeleccionVale.FormShow(Sender: TObject);
begin
  inherited;
  FExigirPin := ParametrosCaja.GetBool('vgerRecuperaValePIN', False);
  LimpiarVales(Self);
  if edtBuscar.CanFocus then
    edtBuscar.SetFocus;
end;

procedure TfrmMtoCajaSeleccionVale.ConfigurarGrid;
var
  iColumna, iAncho: Integer;
begin
  colCodigo.Caption        := SCaptionColCodigoVale;
  colEmpresa.Caption       := SCaptionColEmpresaVale;
  colAlmacenEmisor.Caption := SCaptionColAlmacenEmisorVale;
  colCajaEmisora.Caption   := SCaptionColCajaEmisoraVale;
  colOperacion.Caption     := SCaptionColOperacionVale;
  colSerieFactura.Caption  := SCaptionColSerieFacturaVale;
  colNumeroFactura.Caption := SCaptionColNumeroFacturaVale;
  colEstado.Caption        := SCaptionColEstadoVale;
  colImporte.Caption       := SCaptionColImporteVale;
  colFechaEmision.Caption  := SCaptionColFechaEmisionVale;
  colCaducidad.Caption     := SCaptionColCaducidadVale;
  colObservaciones.Caption := SCaptionColObservacionesVale;
  colImporte.PropertiesClassName := 'TcxCurrencyEditProperties';

  // Dejar sitio para la barra vertical sin exceder el área de trabajo.
  iAncho := ScaleValue(24);
  for iColumna := 0 to dbtvVales.ColumnCount - 1 do
    Inc(iAncho, dbtvVales.Columns[iColumna].Width);
  ClientWidth := Min(iAncho, Monitor.WorkareaRect.Width - ScaleValue(32));
end;

function TfrmMtoCajaSeleccionVale.RequierePin: Boolean;
begin
  Result := FExigirPin or
    Trim(edtBuscar.Text).StartsWith(PREFIJO_VALE_ANTERIOR, True);
end;

procedure TfrmMtoCajaSeleccionVale.LimpiarVales(Sender: TObject);
begin
  if not (csDestroying in ComponentState) then
  begin
    FDatos := nil;
    dsVales.DataSet := nil;
    FResultado := nil;
    btnAceptar.Enabled := False;
    lblPin.Visible := RequierePin;
    edtPin.Visible := lblPin.Visible;
    if (Sender = edtBuscar) and (edtPin.Text <> '') then
      edtPin.Text := '';
  end;
end;

procedure TfrmMtoCajaSeleccionVale.CargarVales(const AFiltro: string);
var
  sPin: string;
  Vale: TValeNoDisponible;
begin
  LimpiarVales(Self);
  sPin := Trim(edtPin.Text);
  if AFiltro = '' then
  begin
    AvisarSeleccionVale(lblBuscar.Caption);
    edtBuscar.SetFocus;
  end
  else if RequierePin and (sPin = '') then
  begin
    AvisarSeleccionVale(SErrorPinValeCajaNoIndicado);
    edtPin.SetFocus;
  end
  else if FRepositorioPersistencia.ConsultarValeNoDisponible(
    AFiltro, sPin, FRestriccionVales, Vale) then
    AvisarValeNoDisponible(AFiltro, Vale)
  else
  begin
    FResultado := FRepositorioPersistencia.ConsultarValesPendientes(
      AFiltro, sPin, FRestriccionVales);
    FDatos := FResultado.DataSet;
    dsVales.DataSet := FDatos;
    ActualizarBotonAceptar;
    if FDatos.IsEmpty then
      AvisarSeleccionVale(SAvisoBusquedaValesSinCoincidencias)
    else if (sPin <> '') and ValidarPinYSeleccionar then
      ModalResult := mrOk;
  end;
end;

procedure TfrmMtoCajaSeleccionVale.AvisarValeNoDisponible(
  const ACodigo: string; const AVale: TValeNoDisponible);
var
  Mensaje: string;
begin
  if SameText(AVale.Estado, 'REDIMIDO') then
  begin
    Mensaje := Format(SAvisoValeYaCanjeado, [ACodigo]);
    if AVale.FechaCanje <> 0 then
      Mensaje := Mensaje + sLineBreak +
        Format(SDetalleFechaCanjeVale, [DateTimeToStr(AVale.FechaCanje)]);
    if AVale.TiendaCanje <> '' then
      Mensaje := Mensaje + sLineBreak +
        Format(SDetalleTiendaCanjeVale, [AVale.TiendaCanje]);
    if AVale.OperacionCanje <> '' then
      Mensaje := Mensaje + sLineBreak +
        Format(SDetalleOperacionCanjeVale, [AVale.OperacionCanje]);
  end
  else if SameText(AVale.Estado, 'ANULADO') then
    Mensaje := Format(SAvisoValeAnulado, [ACodigo])
  else if SameText(AVale.Estado, 'CADUCADO') then
    Mensaje := Format(SAvisoValeCaducado, [ACodigo])
  else
    Mensaje := Format(SErrorValeCanjeNoDisponible, [ACodigo]);
  AvisarSeleccionVale(Mensaje);
end;

procedure TfrmMtoCajaSeleccionVale.ActualizarBotonAceptar;
begin
  btnAceptar.Enabled := Assigned(FDatos) and
                        (FDatos.RecordCount > 0) and
                        (dbtvVales.Controller.FocusedRecord <> nil);
end;

procedure TfrmMtoCajaSeleccionVale.btnBuscarClick(Sender: TObject);
begin
  CargarVales(Trim(edtBuscar.Text));
end;

procedure TfrmMtoCajaSeleccionVale.FormShortCut(var Msg: TWMKey;
  var Handled: Boolean);
begin
  // Intercepta Intro antes de que EnterAsTab mueva el foco.
  if not Handled and (Msg.CharCode = VK_RETURN) and
     (edtBuscar.ContainsControl(ActiveControl) or
      edtPin.ContainsControl(ActiveControl)) then
  begin
    Handled := True;
    btnBuscarClick(Self);
  end;
end;

procedure TfrmMtoCajaSeleccionVale.dbtvValesFocusedRecordChanged(
  Sender: TcxCustomGridTableView;
  APrevFocusedRecord, AFocusedRecord: TcxCustomGridRecord;
  ANewItemRecordFocusingChanged: Boolean);
begin
  ActualizarBotonAceptar;
end;

procedure TfrmMtoCajaSeleccionVale.dbtvValesDblClick(Sender: TObject);
begin
  if btnAceptar.Enabled then
    btnAceptarClick(Sender);
end;

function TfrmMtoCajaSeleccionVale.ValidarAmbitoVale: Boolean;
var
  Empresa, Almacen, Caja: string;
begin
  Empresa := FDatos.FieldByName('CODIGO_EMP_EMI_VL').AsString;
  Almacen := FDatos.FieldByName('CODIGO_ALM_EMI_VL').AsString;
  Caja := FDatos.FieldByName('CODIGO_CAJA_EMI_VL').AsString;
  Result := FRestriccionVales.Permite(Empresa, Almacen, Caja);
  if not Result then
    AvisarSeleccionVale(FRestriccionVales.MensajeRechazo(
      FDatos.FieldByName('CODIGO_VL').AsString, Empresa, Almacen, Caja));
end;

function TfrmMtoCajaSeleccionVale.ValidarPinYSeleccionar: Boolean;
begin
  Result := False;
  if not Assigned(FDatos) or FDatos.IsEmpty or
     not SameText(Trim(edtBuscar.Text),
       FDatos.FieldByName('CODIGO_VL').AsString) then
    AvisarSeleccionVale(SErrorValeCajaNoSeleccionado)
  else if ValidarAmbitoVale then
  begin
    FValeSeleccionado.CodigoVale :=
      FDatos.FieldByName('CODIGO_VL').AsString;
    FValeSeleccionado.PinSeguridad := '';
    FValeSeleccionado.Importe :=
      FDatos.FieldByName('IMPORTE_NOMINAL_VL').AsCurrency;
    FValeSeleccionado.Descripcion := FValeSeleccionado.CodigoVale;
    Result := True;
  end;
end;

procedure TfrmMtoCajaSeleccionVale.btnAceptarClick(Sender: TObject);
begin
  if ValidarPinYSeleccionar then
    ModalResult := mrOk;
end;

procedure TfrmMtoCajaSeleccionVale.btnCancelarClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TfrmMtoCajaSeleccionVale.btnESCClick(Sender: TObject);
begin
  inherited;
  ModalResult := mrCancel;
end;

end.
