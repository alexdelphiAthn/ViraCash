{******************************************************************************}
{                                                                              }
{  Modulo:       inMtoModalCargarEfectosRemesa                                 }
{    Tipo:       Formulario (Modal)                                            }
{ Version:       2.0.0                                                         }
{   Fecha:       26/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripcion:                                                                }
{    Carga efectos pendientes (sin remesar) en una remesa: nueva o             }
{    existente. Sirve tanto para remesas de COMPRA (pagos) como de VENTA       }
{    (cobros); la variante se elige con CrearParaCompra / CrearParaVenta.      }
{    Sustituye al antiguo }
{    par duplicado inMtoModalCargarEfectosRemesa(Venta).                       }
{******************************************************************************}
unit inMtoModalCargarEfectosRemesa;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  System.UITypes, Vcl.ExtCtrls, Vcl.StdCtrls, Data.DB,
  inMtoFrmBase, JvComponentBase, JvEnterTab,
  cxClasses, cxLocalization, cxGraphics, cxControls, cxLookAndFeels,
  cxLookAndFeelPainters, Vcl.Menus, cxButtons, cxContainer, cxEdit, cxLabel,
  cxTextEdit, cxButtonEdit, cxMaskEdit, cxDropDownEdit, cxRadioGroup,
  cxCalendar, cxCurrencyEdit, cxStyles, cxCustomData, cxFilter, cxData,
  cxDataStorage, cxDBData, cxGridLevel, cxGridCustomView,
  cxGridCustomTableView, cxGridTableView, cxGridDBTableView, cxGrid,
  inLibCargaEfectosRemesaPersistenciaIntf;

const
  WM_ABRIR_REMESAS = WM_USER + 1804;

type
  TfrmModalCargarEfectosRemesa = class(TfrmBase)
    pnlTop:          TPanel;
    lblEmpresa:      TcxLabel;
    btnEmpresa:      TcxButtonEdit;
    lblHasta:        TcxLabel;
    dteHasta:        TcxDateEdit;
    btnBuscar:       TcxButton;
    rgModo:          TcxRadioGroup;
    lblRemExistente: TcxLabel;
    cbbRemExistente: TcxComboBox;
    pnlGrid:         TPanel;
    cxgrdEfe:        TcxGrid;
    tvEfe:           TcxGridDBTableView;
    lvlEfe:          TcxGridLevel;
    colSerieFac:     TcxGridDBColumn;
    colNumFac:       TcxGridDBColumn;
    colNumEfe:       TcxGridDBColumn;
    colTercero:      TcxGridDBColumn;
    colVto:          TcxGridDBColumn;
    colPend:         TcxGridDBColumn;
    colEstado:       TcxGridDBColumn;
    pnlButton:       TPanel;
    btnSalir:        TcxButton;
    btnRemesar:      TcxButton;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure btnBuscarClick(Sender: TObject);
    procedure btnRemesarClick(Sender: TObject);
    procedure btnSalirClick(Sender: TObject);
    procedure btnEmpresaPropertiesButtonClick(Sender: TObject;
      AButtonIndex: Integer);
    procedure rgModoPropertiesEditValueChanged(Sender: TObject);
  private
    FTipoRemesa: TTipoCargaEfectosRemesa;
    FRepositorio: IRepositorioCargaEfectosRemesa;
    FConsultaEfectos: IConsultaEfectosRemesa;
    FDsEfe: TDataSource;
    FRemSeries: TStringList;
    FRemNumeros: TStringList;
    FConfirmado: Boolean;
    FRemSerie: string;
    FRemNumero: string;
    FFlechaRemesaPulsada: Boolean;
    function EnFlechaRemesa(X, Y: Integer): Boolean;
    procedure PulsarRemesa(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure SoltarRemesa(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure WMAbrirRemesas(var Msg: TMessage); message WM_ABRIR_REMESAS;
    procedure EmpresaCambiada(Sender: TObject);
    procedure ActualizarModo;
    procedure ActualizarRotulos;
    procedure Configurar(ATipo: TTipoCargaEfectosRemesa);
    procedure CargarRemesasAbiertas(const AEmp: string);
    procedure CargarEfectosPendientes(const AEmp: string);
  public
    class procedure RotularModo(ATipo: TTipoCargaEfectosRemesa;
      AModo: TcxRadioGroup; AExistente: TcxLabel); static;
    procedure AplicarTraduccionActual; override;
    constructor Create(
      AOwner: TComponent;
      const ARepositorio: IRepositorioCargaEfectosRemesa); reintroduce;
      overload;
    procedure PrepararRemesaExistente(const AEmp, ASerie, ANumero: string);
    procedure PrepararNuevaRemesa(const AEmp: string);
    class function CrearParaCompra(AOwner: TComponent):
      TfrmModalCargarEfectosRemesa; overload;
    class function CrearParaCompra(
      AOwner: TComponent;
      const ARepositorio: IRepositorioCargaEfectosRemesa
    ): TfrmModalCargarEfectosRemesa; overload;
    class function CrearParaVenta(AOwner: TComponent):
      TfrmModalCargarEfectosRemesa; overload;
    class function CrearParaVenta(
      AOwner: TComponent;
      const ARepositorio: IRepositorioCargaEfectosRemesa
    ): TfrmModalCargarEfectosRemesa; overload;
    property Confirmado:   Boolean read FConfirmado;
    property RemesaSerie:  string  read FRemSerie;
    property RemesaNumero: string  read FRemNumero;
  end;

implementation

uses
  System.Types, inLibMensajesVcl,
  inLibUser, inLibGenBusq, inLibMsgVentas,
  UniDataConfiguracionPantalla;

{$R *.dfm}

type
  TDesplegableAcceso = class(TcxCustomDropDownEdit);

procedure ForceReferenceToClass(C: TClass); begin end;

constructor TfrmModalCargarEfectosRemesa.Create(
  AOwner: TComponent;
  const ARepositorio: IRepositorioCargaEfectosRemesa);
begin
  ValidarDependenciaConfiguracion(
    ARepositorio,
    'carga de efectos de remesa');
  FRepositorio := ARepositorio;
  inherited Create(AOwner);
end;

class function TfrmModalCargarEfectosRemesa.CrearParaCompra(
  AOwner: TComponent): TfrmModalCargarEfectosRemesa;
begin
  Result := nil;
  ValidarDependenciaConfiguracion(
    nil,
    'carga de efectos de remesa');
end;

class function TfrmModalCargarEfectosRemesa.CrearParaCompra(
  AOwner: TComponent;
  const ARepositorio: IRepositorioCargaEfectosRemesa
): TfrmModalCargarEfectosRemesa;
begin
  Result := TfrmModalCargarEfectosRemesa.Create(
    AOwner,
    ARepositorio);
  Result.Configurar(tcerCompra);
end;

class function TfrmModalCargarEfectosRemesa.CrearParaVenta(
  AOwner: TComponent): TfrmModalCargarEfectosRemesa;
begin
  Result := nil;
  ValidarDependenciaConfiguracion(
    nil,
    'carga de efectos de remesa');
end;

class function TfrmModalCargarEfectosRemesa.CrearParaVenta(
  AOwner: TComponent;
  const ARepositorio: IRepositorioCargaEfectosRemesa
): TfrmModalCargarEfectosRemesa;
begin
  Result := TfrmModalCargarEfectosRemesa.Create(
    AOwner,
    ARepositorio);
  Result.Configurar(tcerVenta);
end;

procedure TfrmModalCargarEfectosRemesa.FormCreate(Sender: TObject);
begin
  inherited;
  Self.Position := poScreenCenter;
  FConfirmado := False;
  FRemSeries  := TStringList.Create;
  FRemNumeros := TStringList.Create;
  ValidarDependenciaConfiguracion(
    FRepositorio,
    'carga de efectos de remesa');
  FDsEfe := TDataSource.Create(Self);
  tvEfe.DataController.DataSource := FDsEfe;
  rgModo.ItemIndex := 0;
  dteHasta.Clear;
  ActualizarModo;
  // Variante por defecto: compra (comportamiento historico de esta
  // unidad). CrearParaVenta la reconfigura justo despues del Create.
  Configurar(tcerCompra);
  btnEmpresa.Text := UbicacionSesion.Empresa;
  btnEmpresa.Properties.OnChange := EmpresaCambiada;
  cbbRemExistente.OnMouseDown := PulsarRemesa;
  cbbRemExistente.OnMouseUp := SoltarRemesa;
end;

procedure TfrmModalCargarEfectosRemesa.Configurar(
  ATipo: TTipoCargaEfectosRemesa);
begin
  FDsEfe.DataSet := nil;
  FConsultaEfectos := nil;
  FTipoRemesa := ATipo;
  ActualizarRotulos;
end;

procedure TfrmModalCargarEfectosRemesa.AplicarTraduccionActual;
begin
  inherited;
  ActualizarRotulos;
end;

procedure TfrmModalCargarEfectosRemesa.ActualizarRotulos;
begin
  RotularModo(FTipoRemesa, rgModo, lblRemExistente);
  if FTipoRemesa = tcerCompra then
  begin
    Caption := STituloCargarEfectosRemesaPago;
    colTercero.Caption := SCaptionProveedorEfectosRemesa;
  end
  else
  begin
    Caption := STituloCargarEfectosRemesaCobro;
    colTercero.Caption := SCaptionClienteEfectosRemesa;
  end;
end;

class procedure TfrmModalCargarEfectosRemesa.RotularModo(
  ATipo: TTipoCargaEfectosRemesa;
  AModo: TcxRadioGroup; AExistente: TcxLabel);
begin
  if ATipo = tcerCompra then
  begin
    AModo.Properties.Items[0].Caption := SCaptionCrearRemesaPago;
    AModo.Properties.Items[1].Caption := SCaptionAnyadirRemesaPago;
    AExistente.Caption := SCaptionRemesaPagoExistente;
  end
  else
  begin
    AModo.Properties.Items[0].Caption := SCaptionCrearRemesaCobro;
    AModo.Properties.Items[1].Caption := SCaptionAnyadirRemesaCobro;
    AExistente.Caption := SCaptionRemesaCobroExistente;
  end;
end;

procedure TfrmModalCargarEfectosRemesa.FormDestroy(Sender: TObject);
begin
  FDsEfe.DataSet := nil;
  FConsultaEfectos := nil;
  FRepositorio := nil;
  FreeAndNil(FRemSeries);
  FreeAndNil(FRemNumeros);
  inherited;
end;

procedure TfrmModalCargarEfectosRemesa.FormKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  // Ctrl+Enter sobre empresa abre su caja de busqueda.
  if (Key = VK_RETURN) and (ssCtrl in Shift) and btnEmpresa.Focused then
  begin
    Key := 0;
    btnEmpresaPropertiesButtonClick(btnEmpresa, 0);
  end;
end;

procedure TfrmModalCargarEfectosRemesa.btnEmpresaPropertiesButtonClick(
  Sender: TObject; AButtonIndex: Integer);
var
  Consulta: IConsultaEfectosRemesa;
  Datos: TDataSet;
  sVal: string;
begin
  inherited;
  Consulta := FRepositorio.ConsultarEmpresas;
  Datos := Consulta.DataSet;
  if BusquedaVisual.EjecutarBusquedaDataSet(
       STituloBuscarEmpresaEfectosRemesa,
       Datos, 'srchEmpRem', Self) then
  begin
    sVal := Datos.FieldByName('CODIGO_EMP_EMP').AsString;
    btnEmpresa.Text := sVal;
  end;
end;

procedure TfrmModalCargarEfectosRemesa.EmpresaCambiada(Sender: TObject);
begin
  FDsEfe.DataSet := nil;
  FConsultaEfectos := nil;
  if rgModo.ItemIndex = 1 then
    CargarRemesasAbiertas(Trim(btnEmpresa.Text));
end;

procedure TfrmModalCargarEfectosRemesa.ActualizarModo;
var
  bExistente: Boolean;
begin
  bExistente := rgModo.ItemIndex = 1;
  lblRemExistente.Enabled := bExistente;
  cbbRemExistente.Enabled := bExistente;
  if bExistente and Assigned(FRemSeries) then
    CargarRemesasAbiertas(Trim(btnEmpresa.Text));
end;

function TfrmModalCargarEfectosRemesa.EnFlechaRemesa(X, Y: Integer): Boolean;
begin
  Result := (Length(cbbRemExistente.ViewInfo.ButtonsInfo) > 0) and
    cbbRemExistente.ViewInfo.ButtonsInfo[0].VisibleBounds.Contains(
      Point(X, Y));
end;

procedure TfrmModalCargarEfectosRemesa.PulsarRemesa(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  // Con la lista abierta, el mismo clic en la flecha solo la cierra.
  FFlechaRemesaPulsada := (Button = mbLeft) and EnFlechaRemesa(X, Y) and
    not TDesplegableAcceso(cbbRemExistente).IsHotAndPopup;
end;

procedure TfrmModalCargarEfectosRemesa.SoltarRemesa(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if (Button = mbLeft) and FFlechaRemesaPulsada and EnFlechaRemesa(X, Y) then
    PostMessage(Handle, WM_ABRIR_REMESAS, 0, 0);
  FFlechaRemesaPulsada := False;
end;

// La flecha no siempre llegaba a abrir la lista (FZ-ISSUE-1804). Se revisa
// al terminar el clic, cuando la apertura normal ya ha tenido su turno.
procedure TfrmModalCargarEfectosRemesa.WMAbrirRemesas(var Msg: TMessage);
begin
  if cbbRemExistente.Focused and cbbRemExistente.Enabled and
     not cbbRemExistente.DroppedDown then
    cbbRemExistente.DroppedDown := True;
end;

procedure TfrmModalCargarEfectosRemesa.rgModoPropertiesEditValueChanged(
  Sender: TObject);
begin
  ActualizarModo;
end;

procedure TfrmModalCargarEfectosRemesa.CargarRemesasAbiertas(
  const AEmp: string);
var
  Remesa: TRemesaAbierta;
  Remesas: TRemesasAbiertas;
  Elegida: string;
begin
  Elegida := cbbRemExistente.Text;
  FRemSeries.Clear;
  FRemNumeros.Clear;
  cbbRemExistente.Properties.Items.Clear;
  cbbRemExistente.ItemIndex := -1;
  Remesas := nil;
  if AEmp <> '' then
    Remesas := FRepositorio.ListarRemesasAbiertas(FTipoRemesa, AEmp);
  for Remesa in Remesas do
  begin
    FRemSeries.Add(Remesa.Serie);
    FRemNumeros.Add(Remesa.Numero);
    cbbRemExistente.Properties.Items.Add(
      Remesa.Serie + ' / ' + Remesa.Numero + '   (' +
      FormatDateTime('dd/mm/yyyy', Remesa.Fecha) + ')');
  end;
  // Volver a cargar la lista no quita la remesa ya elegida.
  cbbRemExistente.ItemIndex :=
    cbbRemExistente.Properties.Items.IndexOf(Elegida);
end;

procedure TfrmModalCargarEfectosRemesa.PrepararRemesaExistente(const AEmp,
  ASerie, ANumero: string);
var
  i: Integer;
begin
  btnEmpresa.Text := AEmp;
  rgModo.ItemIndex := 1;
  ActualizarModo;
  btnBuscarClick(btnBuscar);
  for i := 0 to FRemSeries.Count - 1 do
  begin
    if (FRemSeries[i] = ASerie) and (FRemNumeros[i] = ANumero) then
      cbbRemExistente.ItemIndex := i;
  end;
end;

procedure TfrmModalCargarEfectosRemesa.PrepararNuevaRemesa(
  const AEmp: string);
begin
  btnEmpresa.Text := AEmp;
  rgModo.ItemIndex := 0;
  ActualizarModo;
end;

procedure TfrmModalCargarEfectosRemesa.CargarEfectosPendientes(
  const AEmp: string);
var
  Hasta: TDateTime;
begin
  if VarIsNull(dteHasta.EditValue) or VarIsEmpty(dteHasta.EditValue) then
    Hasta := EncodeDate(2999, 12, 31)
  else
    Hasta := dteHasta.Date;
  FDsEfe.DataSet := nil;
  FConsultaEfectos := FRepositorio.ConsultarEfectosPendientes(
    FTipoRemesa, AEmp, Hasta);
  FDsEfe.DataSet := FConsultaEfectos.DataSet;
end;

procedure TfrmModalCargarEfectosRemesa.btnBuscarClick(Sender: TObject);
var
  sEmp: string;
begin
  inherited;
  sEmp := Trim(btnEmpresa.Text);
  if sEmp = '' then
    ShowMessage_fza(SErrorEmpresaEfectosRemesaNoIndicada)
  else
  begin
    CargarEfectosPendientes(sEmp);
    if cbbRemExistente.ItemIndex < 0 then
      CargarRemesasAbiertas(sEmp);
    if FConsultaEfectos.DataSet.IsEmpty then
      ShowMessage_fza(SInfoEfectosPendientesRemesaNoEncontrados);
  end;
end;

procedure TfrmModalCargarEfectosRemesa.btnRemesarClick(Sender: TObject);
var
  Efectos: TEfectosParaRemesar;
  Resultado: TResultadoCargaEfectosRemesa;
  Creacion: TResultadoCreacionRemesa;
  i, ri, nSel: Integer;
  sSerieRem, sNumRem: string;
  sTextoOmitidos, sAviso: string;
  Omitido: TEfectoOmitidoRemesa;
  bSeguir: Boolean;
  bRemesaNueva: Boolean;
begin
  inherited;
  nSel := tvEfe.Controller.SelectedRecordCount;
  bSeguir := True;
  if nSel = 0 then
  begin
    ShowMessage_fza(SErrorEfectosRemesaNoSeleccionados);
    bSeguir := False;
  end;
  sSerieRem := '';
  sNumRem   := '';
  bRemesaNueva := rgModo.ItemIndex <> 1;
  if bSeguir and (not bRemesaNueva) then
  begin
    // Remesa destino existente; la nueva se crea al cargar los efectos.
    if rgModo.ItemIndex = 1 then
    begin
      if (cbbRemExistente.ItemIndex < 0) or
         (cbbRemExistente.ItemIndex >= FRemSeries.Count) then
      begin
        ShowMessage_fza(SErrorRemesaExistenteNoSeleccionada);
        bSeguir := False;
      end
      else
      begin
        sSerieRem := FRemSeries[cbbRemExistente.ItemIndex];
        sNumRem   := FRemNumeros[cbbRemExistente.ItemIndex];
      end;
    end;
  end;
  if bSeguir then
  begin
    SetLength(Efectos, nSel);
    for i := 0 to nSel - 1 do
    begin
      ri := tvEfe.Controller.SelectedRecords[i].RecordIndex;
      Efectos[i].SerieFactura :=
        VarToStr(tvEfe.DataController.Values[ri, colSerieFac.Index]);
      Efectos[i].NumeroFactura :=
        VarToStr(tvEfe.DataController.Values[ri, colNumFac.Index]);
      Efectos[i].NumeroEfecto := StrToIntDef(
        VarToStr(tvEfe.DataController.Values[ri, colNumEfe.Index]),
        0);
    end;
    // Crear y cargar van en una sola transacción (FZ-ISSUE-152).
    if bRemesaNueva then
    begin
      Resultado := FRepositorio.CrearRemesaConEfectos(
        FTipoRemesa,
        Trim(btnEmpresa.Text),
        Efectos,
        IdentidadSesion.Usuario,
        Creacion);
      sSerieRem := Creacion.Serie;
      sNumRem := Creacion.Numero;
    end
    else
      Resultado := FRepositorio.AnyadirEfectos(
        FTipoRemesa,
        sSerieRem,
        sNumRem,
        Efectos,
        IdentidadSesion.Usuario);
    FRemSerie   := sSerieRem;
    FRemNumero  := sNumRem;
    FConfirmado := Resultado.Procesados > 0;
    if (not bRemesaNueva) or Creacion.Creada then
    begin
      if FTipoRemesa = tcerCompra then
        sTextoOmitidos := STextoEfectosPagadosRemesa
      else
        sTextoOmitidos := STextoEfectosCobradosRemesa;
      sAviso := Format(SInfoEfectosCargadosRemesa,
        [Resultado.Procesados, sSerieRem, sNumRem, sTextoOmitidos,
         Resultado.Omitidos]);
    end
    else if Resultado.Omitidos > 0 then
      sAviso := Format(SInfoRemesaNoCreadaSinEfectos, [Resultado.Omitidos]);
    for Omitido in Resultado.DetalleOmitidos do
      if Omitido.Numero <> '' then
        sAviso := sAviso + sLineBreak + Format(SInfoEfectoOmitidoConRemesa,
          [Omitido.Efecto.SerieFactura, Omitido.Efecto.NumeroFactura,
           Omitido.Efecto.NumeroEfecto, Omitido.Serie, Omitido.Numero])
      else
        sAviso := sAviso + sLineBreak + Format(SInfoEfectoOmitidoSinRemesa,
          [Omitido.Efecto.SerieFactura, Omitido.Efecto.NumeroFactura,
           Omitido.Efecto.NumeroEfecto]);
    if sAviso <> '' then
      ShowMessage_fza(sAviso);
    if FConfirmado then
      ModalResult := mrOk
    else if Resultado.Omitidos > 0 then
      CargarEfectosPendientes(Trim(btnEmpresa.Text));
  end;
end;

procedure TfrmModalCargarEfectosRemesa.btnSalirClick(Sender: TObject);
begin
  inherited;
  FConfirmado := False;
  ModalResult := mrCancel;
end;

initialization
  ForceReferenceToClass(TfrmModalCargarEfectosRemesa);
end.
