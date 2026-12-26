{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoModalImpDepositos                                        }
{    Tipo:       Formulario (Modal)                                            }
{ Versión:       1.0.0                                                         }
{   Fecha:       02/06/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Modal de impresión del histórico de depósitos de clientes (FastReport).   }
{    Informe A4 horizontal con los depósitos, filtrados por empresa /          }
{    almacén / caja y rango de fechas. El usuario puede retocar el formato     }
{    con el diseñador (botón Editar) y guardarlo como formato propio.          }
{                                                                              }
{    Es autocontenido: la consulta, el datasource y el TfrxDBDataset viven     }
{    en este propio formulario, sin depender de un data module externo.        }
{******************************************************************************}
unit inMtoModalImpDepositos;

interface

uses
  dxSpreadSheet,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.DateUtils, System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms,
  Vcl.Dialogs,
  inMtoModalGenImp, cxGraphics, cxLookAndFeels, cxLookAndFeelPainters,
  Vcl.Menus, frxDesgn, Data.DB,
  frxExportXLSX, frxClass, frxDBSet, frxExportBaseDialog, frxExportPDF,
  Vcl.StdCtrls, cxButtons, Vcl.ExtCtrls, cxControls, cxContainer, cxEdit,
  cxTextEdit, cxMaskEdit, cxDropDownEdit, cxCalendar, cxLabel, cxButtonEdit,
  cxDateUtils,
  Vcl.ComCtrls, dxCore, cxStyles, dxSkinsForm, cxClasses, cxLocalization,
  JvComponentBase, JvEnterTab, System.Actions, Vcl.ActnList, frxSmartMemo,
  frLocalization, frLanguageSpanish, frxExportBaseImageSettingsDialog,
  frCoreClasses, inLibInformesCajaPersistenciaIntf,
  inLibContextoSesionIntf,
  inLibCajasDefectoPersistenciaIntf, inLibCajaPantallaInyeccion,
  inLibResumenSeleccionesInforme;

type
  TfrmPrintDepositos = class(TfrmPrint)
    dsDepositosPrint: TDataSource;
    fxdsDepositos: TfrxDBDataset;
    lblFechas: TcxLabel;
    lblDesde: TcxLabel;
    dteDesde: TcxDateEdit;
    lblHasta: TcxLabel;
    dteHasta: TcxDateEdit;
    lblCajaTit: TcxLabel;
    lblEmpresa: TcxLabel;
    edtEmpresa: TcxTextEdit;
    lblAlmacen: TcxLabel;
    bedAlmacen: TcxButtonEdit;
    lblCaja: TcxLabel;
    bedCaja: TcxButtonEdit;
    procedure bedAlmacenPropertiesButtonClick(Sender: TObject;
      AButtonIndex: Integer);
    procedure bedCajaPropertiesButtonClick(Sender: TObject;
      AButtonIndex: Integer);
  private
    // Fija los valores por defecto (rango de fechas y empresa/almacen/caja
    // del usuario) una sola vez al abrir; evita pisarlos en el ciclo
    // Hide/Show que hacen los botones del padre (Imprimir / PDF / etc.).
    FInicializado: Boolean;
    FEsCuenta: Boolean;
    FResumenCuenta: Boolean;
    FClienteCuenta: string;
    FRepositorioPersistencia: IRepositorioInformesCaja;
    FCajaActiva: TUbicacionSesion;
    FRepositorioCajasDefecto: IRepositorioCajasDefecto;
    FResultado: IResultadoInformeCaja;
    procedure ComponerDependencias;
    // Abre el selector estandar de caja (inMtoModalCajDef sobre la vista
    // vi_cajasdef) acotado a la empresa del usuario y vuelca el almacen y
    // la caja elegidos en bedAlmacen / bedCaja.
    procedure SeleccionarAlmacenCaja;
    function ConstruirSolicitud: TSolicitudInformeCaja;
  protected
    procedure ConstruirExcelNativo(AControl: TdxSpreadSheet); override;
    procedure DoShow; override;
    procedure DescribirSelecciones(
      AResumen: TResumenSeleccionesInforme); override;
  public
    constructor Create(
      AOwner: TComponent;
      const ADependencias: TDependenciasInformeCaja); reintroduce;
      overload;
    procedure InformeTraducido; override;
    procedure ConfigurarCuenta(const ACliente: string; AResumen: Boolean);
    procedure preparar_consulta; override;
  end;

implementation

{$R *.dfm}

uses
  inLibMsgCaja,
  inLibInformeTabular, inLibInformeTabularExcel,
  inMtoModalCajDef, inLibCuentaClientesInforme, inLibTraduccionesInforme;

{ TfrmPrintDepositos }

constructor TfrmPrintDepositos.Create(
  AOwner: TComponent;
  const ADependencias: TDependenciasInformeCaja);
begin
  ADependencias.Validar;
  FRepositorioPersistencia := ADependencias.Repositorio;
  FRepositorioCajasDefecto := ADependencias.CajasDefecto;
  if Assigned(ADependencias.ObtenerUbicacionCaja) then
    FCajaActiva := ADependencias.ObtenerUbicacionCaja();
  inherited Create(AOwner);
end;

procedure TfrmPrintDepositos.ConfigurarCuenta(
  const ACliente: string; AResumen: Boolean);
begin
  FEsCuenta := True;
  fxdsDepositos.UserName := 'Cuenta';
  FResumenCuenta := AResumen;
  FClienteCuenta := Trim(ACliente);
  if AResumen then
  begin
    Name := 'frmPrintDeudoresClientes';
    Caption := STextoDeudoresPorEmpresaYTiendaCaja;
  end
  else
  begin
    if FClienteCuenta = '' then
      raise EArgumentException.Create(STextoSeleccioneUnClienteCaja);
    Name := 'frmPrintExtractoCliente';
    Caption := STextoExtractoDeCuentaDelClienteCaja;
  end;
  lblFechas.Caption := STextoTodasLasEmpresasYTiendasCaja;
  // La ayuda ocupa varias líneas: a la derecha empiezan los botones.
  lblFechas.AutoSize := False;
  lblFechas.Properties.WordWrap := True;
  lblFechas.Width := bedAlmacen.Width;
  lblFechas.Height := ScaleValue(66);
  lblDesde.Visible := False;
  lblHasta.Visible := False;
  dteDesde.Visible := False;
  dteHasta.Visible := False;
  lblCajaTit.Visible := False;
  lblEmpresa.Visible := False;
  edtEmpresa.Visible := False;
  lblAlmacen.Visible := AResumen;
  bedAlmacen.Visible := AResumen;
  if AResumen then
  begin
    lblFechas.Caption := SInfoTiendaVaciaDepositos;
    lblAlmacen.Caption := SCaptionTiendaOpcionalDepositos;
  end;
  lblCaja.Visible := False;
  bedCaja.Visible := False;
  ConstruirInformeCuentaClientes(frxReportOrigen, fxdsDepositos,
    FResumenCuenta);
end;

procedure TfrmPrintDepositos.DoShow;
begin
  inherited;
  btnExcel.OnClick := btnExcelNativoClick;
  ComponerDependencias;
  // Por defecto: rango del primer dia del mes en curso hasta hoy, y la
  // empresa / almacen / caja activos del usuario. El usuario puede ampliar
  // las fechas y cambiar almacen / caja con el boton '...' antes de imprimir.
  if not FInicializado then
  begin
    dteDesde.Date   := EncodeDate(YearOf(Date), MonthOf(Date), 1);
    dteHasta.Date   := Date;
    if FCajaActiva.Almacen = '' then
    begin
      edtEmpresa.Text := UbicacionSesion.Empresa;
      bedAlmacen.Text := UbicacionSesion.Almacen;
      bedCaja.Text := UbicacionSesion.Caja;
    end
    else
    begin
      edtEmpresa.Text := FCajaActiva.Empresa;
      bedAlmacen.Text := FCajaActiva.Almacen;
      bedCaja.Text := FCajaActiva.Caja;
    end;
    if FEsCuenta then
      bedAlmacen.Clear;
    FInicializado   := True;
  end;
end;

procedure TfrmPrintDepositos.ComponerDependencias;
var
  Dependencias: TDependenciasInformeCaja;
begin
  Dependencias.Repositorio := FRepositorioPersistencia;
  Dependencias.CajasDefecto := FRepositorioCajasDefecto;
  Dependencias.Validar;
end;

procedure TfrmPrintDepositos.SeleccionarAlmacenCaja;
var
  frm: TfrmMtoModalCajDef;
begin
  // No se permite cambiar de empresa: acotamos el selector a la empresa
  // del usuario. De la fila elegida tomamos almacen y caja.
  frm := TfrmMtoModalCajDef.Create(
    Self,
    FRepositorioCajasDefecto);
  try
    frm.Cargar(edtEmpresa.Text);
    // Cierra el cronometro SQL antes de entrar en el selector modal.
    CerrarMonitorSQLPendiente;
    frm.sEmpresa := edtEmpresa.Text;
    frm.sAlmacen := bedAlmacen.Text;
    frm.sCaja    := bedCaja.Text;
    frm.ShowModal;
    if frm.sFicha = 'S' then
    begin
      bedAlmacen.Text := frm.AlmacenSeleccionado;
      bedCaja.Text    := frm.CajaSeleccionada;
    end;
  finally
    FreeAndNil(frm);
  end;
end;

procedure TfrmPrintDepositos.bedAlmacenPropertiesButtonClick(Sender: TObject;
  AButtonIndex: Integer);
begin
  SeleccionarAlmacenCaja;
end;

procedure TfrmPrintDepositos.bedCajaPropertiesButtonClick(Sender: TObject;
  AButtonIndex: Integer);
begin
  SeleccionarAlmacenCaja;
end;

procedure TfrmPrintDepositos.preparar_consulta;
var
  Cuenta: IRepositorioCuentaClientes;
begin
  inherited;
  // Filtro por empresa / almacen / caja (los tres exactos) y por la fecha de
  // creacion del deposito. FECHA_CREACION_DEP es datetime, por eso el rango
  // se aplica sobre DATE(...) para que el BETWEEN sea inclusivo por dia.
  dsDepositosPrint.DataSet := nil;
  if FEsCuenta then
  begin
    if not Supports(FRepositorioPersistencia,
      IRepositorioCuentaClientes, Cuenta) then
      raise EIntfCastError.Create(STextoRepositorioDeCuentaNoDisponibleCaja);
    FResultado := Cuenta.ConsultarCuentaClientes(
      FClienteCuenta, FResumenCuenta, bedAlmacen.Text);
  end
  else
    FResultado := FRepositorioPersistencia.ConsultarDepositos(
      ConstruirSolicitud);
  dsDepositosPrint.DataSet := FResultado.DataSet;
  fxdsDepositos.UpdateBounds;
end;

// El estado se imprime en el idioma de la sesión, también con los formatos
// guardados, que piden el código.
procedure TfrmPrintDepositos.InformeTraducido;
const
  ESTADO = '[Depositos."ESTADO_DEP"]';
var
  iObjeto: Integer;
  oMemo: TfrxMemoView;
begin
  inherited;
  for iObjeto := 0 to frxrprt1.AllObjects.Count - 1 do
    if TObject(frxrprt1.AllObjects[iObjeto]) is TfrxMemoView then
    begin
      oMemo := TfrxMemoView(frxrprt1.AllObjects[iObjeto]);
      if Trim(string(oMemo.Text)) = ESTADO then
      begin
        oMemo.Text := '[Depositos."ESTADO_TEXTO_INF"]';
        AjustarFuenteDatoInforme(oMemo, STextoEstadoCaja);
      end
      else if FEsCuenta and (oMemo.Name = 'DatoESTADO') then
        AjustarFuenteDatoInforme(oMemo, STextoEstadoCaja);
    end;
end;

procedure TfrmPrintDepositos.DescribirSelecciones(
  AResumen: TResumenSeleccionesInforme);
var
  oDatos: TDataSet;
  sTienda, sNombre: string;
begin
  inherited;
  if FEsCuenta then
  begin
    sTienda := Trim(bedAlmacen.Text);
    if FResumenCuenta and (sTienda <> '') then
    begin
      oDatos := dsDepositosPrint.DataSet;
      if Assigned(oDatos) and oDatos.Active and not oDatos.IsEmpty and
         SameText(oDatos.FieldByName('ALMACEN').AsString, sTienda) then
      begin
        sNombre := Trim(oDatos.FieldByName('TIENDA').AsString);
        if (sNombre <> '') and not SameText(sNombre, sTienda) then
          sTienda := sTienda + ' - ' + sNombre;
      end;
      AResumen.Anadir(STextoTiendaCaja, sTienda);
    end
    else
      AResumen.Anadir(STextoAmbitoCaja, STextoTodasLasEmpresasYTiendasCaja);
    // FZ-ISSUE-2598: salía en español en todos los idiomas.
    AResumen.Anadir(STextoClienteCaja, FClienteCuenta);
    AResumen.Anadir(STextoSituacionCaja,
      STextoSaldoActualNoSaldoAFechaHistoricaCaja);
  end
  else
  begin
    AResumen.AnadirRangoFechas(
      lblFechas.Caption, dteDesde.Date, dteHasta.Date);
    AResumen.Anadir(lblEmpresa.Caption, edtEmpresa.Text);
    AResumen.Anadir(lblAlmacen.Caption, bedAlmacen.Text);
    AResumen.Anadir(lblCaja.Caption, bedCaja.Text);
  end;
end;

function TfrmPrintDepositos.ConstruirSolicitud: TSolicitudInformeCaja;
begin
  Result.Empresa := edtEmpresa.Text;
  Result.Almacen := bedAlmacen.Text;
  Result.Caja := bedCaja.Text;
  Result.FechaDesde := dteDesde.Date;
  Result.FechaHasta := dteHasta.Date;
end;

procedure TfrmPrintDepositos.ConstruirExcelNativo(
  AControl: TdxSpreadSheet);
var
  aColumnas: TColumnasInformeTabular;
  Selecciones: TArray<string>;
begin
  Selecciones := LineasResumenSelecciones;
  if not FEsCuenta then
  begin
    ExportarInformeTabularExcel(AControl, dsDepositosPrint.DataSet,
      Caption,
      [ColumnaInforme('ID_DEPOSITO_DEP', STextoDepositoCaja, 1),
       ColumnaInforme('FECHA_CREACION_DEP', STextoFechaCaja, 1),
       ColumnaInforme('CODIGO_CLI_DEP', STextoClienteCaja, 1),
       ColumnaInforme('CODIGO_UNIDAD_DEP', STextoSkuCaja, 1),
       ColumnaInforme('PRECIO_VENTA_DEP', STextoPrecioVentaCaja, 1, '%n'),
       // FZ-ISSUE-1035: cantidad pendiente e importe (precio x cantidad).
       ColumnaInforme('CANTIDAD_INF', STextoCantidadPdteCaja, 1, '%g'),
       ColumnaInforme('IMPORTE_INF', STextoImporteCaja, 1, '%n'),
       ColumnaInforme('IMPORTE_ANTICIPO_DEP', STextoAnticipoCaja, 1, '%n'),
       ColumnaInforme('ESTADO_TEXTO_INF', STextoEstadoCaja, 1),
       ColumnaInforme('NUMERO_OPERACION_DEP', STextoOperacionCaja, 1)],
      Selecciones);
  end
  else
  begin
    if FResumenCuenta then
      aColumnas :=
        [ColumnaInforme('CLIENTE', STextoClienteCaja, 1),
         ColumnaInforme('NOMBRE', STextoNombreCaja, 1),
         ColumnaInforme('LIMITE', STextoLimiteGlobalCaja, 1, '%n'),
         ColumnaInforme('NOMBRE_EMPRESA', STextoEmpresaCaja, 1),
         ColumnaInforme('TIENDA', STextoTiendaCaja, 1),
         ColumnaInforme('FECHA', STextoFechaCaja, 1),
         ColumnaInforme('DIAS', STextoAntiguedadDiasCaja, 1, '%g'),
         ColumnaInforme('PENDIENTE', STextoPendienteCaja, 1, '%n')]
    else
      aColumnas :=
        [ColumnaInforme('CLIENTE', STextoClienteCaja, 1),
         ColumnaInforme('NOMBRE', STextoNombreCaja, 1),
         ColumnaInforme('LIMITE', STextoLimiteGlobalCaja, 1, '%n'),
         ColumnaInforme('NOMBRE_EMPRESA', STextoEmpresaCaja, 1),
         ColumnaInforme('TIENDA', STextoTiendaCaja, 1),
         ColumnaInforme('FECHA', STextoFechaCaja, 1),
         ColumnaInforme('DEPOSITO', STextoDepositoCaja, 1),
         ColumnaInforme('ESTADO', STextoEstadoCaja, 1),
         ColumnaInforme('IMPORTE', STextoImporteCaja, 1, '%n'),
         ColumnaInforme('ENTREGADO', STextoEntregadoCaja, 1, '%n'),
         ColumnaInforme('PENDIENTE', STextoPendienteCaja, 1, '%n')];
    ExportarInformeTabularExcel(AControl, dsDepositosPrint.DataSet,
      Caption, aColumnas, Selecciones);
    AnadirResumenInformeTabularExcel(AControl, dsDepositosPrint.DataSet,
      STextoTotalesPorClienteCaja,
      [ColumnaInforme('CLIENTE', STextoClienteCaja, 1),
       ColumnaInforme('NOMBRE', STextoNombreCaja, 1),
       ColumnaInforme('PENDIENTE', STextoPendienteCaja, 1, '%n')],
      '', True, Selecciones);
  end;
end;

end.
