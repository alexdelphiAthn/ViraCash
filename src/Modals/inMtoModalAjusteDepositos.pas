unit inMtoModalAjusteDepositos;

interface

uses
  System.Classes, Vcl.Controls, Vcl.Forms, Uni, inMtoFrmBase,
  cxControls, cxContainer, cxEdit, cxButtons, cxLabel, cxTextEdit,
  cxMaskEdit, cxDropDownEdit, cxCalendar, cxCheckBox, cxLookAndFeels,
  cxLookAndFeelPainters, cxGraphics, cxClasses, cxGrid, cxGridLevel,
  cxGridCustomView, cxGridCustomTableView, cxGridTableView,
  UniDataAjusteDepositos;

type
  TfrmModalAjusteDepositos = class(TfrmBase)
    lblDesde: TcxLabel;
    lblHasta: TcxLabel;
    lblOrigen: TcxLabel;
    lblTipo: TcxLabel;
    lblDestino: TcxLabel;
    lblResultado: TcxLabel;
    dteDesde: TcxDateEdit;
    dteHasta: TcxDateEdit;
    cboOrigen: TcxComboBox;
    cboTipo: TcxComboBox;
    cboDestino: TcxComboBox;
    gridDepositos: TcxGrid;
    tvDepositos: TcxGridTableView;
    nivelDepositos: TcxGridLevel;
    colMarca: TcxGridColumn;
    colFecha: TcxGridColumn;
    colCliente: TcxGridColumn;
    colNombre: TcxGridColumn;
    colArticulo: TcxGridColumn;
    colDescripcion: TcxGridColumn;
    colSku: TcxGridColumn;
    colPendiente: TcxGridColumn;
    colTienda: TcxGridColumn;
    colEntrada: TcxGridColumn;
    colDeposito: TcxGridColumn;
    btnBuscar: TcxButton;
    btnMarcar: TcxButton;
    btnTrasladar: TcxButton;
    btnCerrar: TcxButton;
    procedure BuscarClick(Sender: TObject);
    procedure FiltroCambiado(Sender: TObject);
    procedure MarcarClick(Sender: TObject);
    procedure TrasladarClick(Sender: TObject);
  private
    FRepositorio: TRepositorioAjusteDepositos;
    FUsuario: string;
    FOrigenes: TArray<TAlmacenAjusteDepositos>;
    FDestinos: TArray<TAlmacenAjusteDepositos>;
    FDepositos: TArray<TDepositoAjustable>;
    FFiltro: TFiltroAjusteDepositos;
    procedure CargarAlmacenes;
    procedure CargarTipos;
    procedure CargarDepositos;
    procedure AjustarColumnas;
    procedure MostrarDeposito(AFila: Integer;
      const ADeposito: TDepositoAjustable);
    function DepositosMarcados: TArray<TDepositoAjustable>;
    procedure TrasladarMarcados;
    procedure Avisar(const AAviso: string);
  public
    class procedure Ejecutar(AOwner: TComponent; AConexion: TUniConnection;
      const AEmpresa, ATiendaRestringida, AUsuario: string);
  end;

implementation

uses
  System.SysUtils, System.UITypes, System.DateUtils, System.Variants,
  Vcl.Dialogs, inLibMensajesVcl, inLibMsgVentas;

{$R *.dfm}

class procedure TfrmModalAjusteDepositos.Ejecutar(AOwner: TComponent;
  AConexion: TUniConnection;
  const AEmpresa, ATiendaRestringida, AUsuario: string);
var
  Formulario: TfrmModalAjusteDepositos;
begin
  if Trim(AEmpresa) = '' then
    MessageDlg_fza(SAjusteDepositosSinEmpresa, mtWarning, [mbOK], 0)
  else
  begin
    Formulario := TfrmModalAjusteDepositos.Create(AOwner);
    try
      Formulario.FRepositorio := TRepositorioAjusteDepositos.Create(
        AConexion, AEmpresa, ATiendaRestringida);
      Formulario.FUsuario := AUsuario;
      Formulario.CargarAlmacenes;
      Formulario.CargarTipos;
      Formulario.dteDesde.Date := StartOfTheMonth(Date);
      Formulario.dteHasta.Date := Date;
      Formulario.ShowModal;
    finally
      Formulario.FRepositorio.Free;
      Formulario.Free;
    end;
  end;
end;

procedure TfrmModalAjusteDepositos.CargarAlmacenes;
var
  Almacen: TAlmacenAjusteDepositos;
  Rotulo: string;
begin
  FOrigenes := FRepositorio.ListarAlmacenes;
  FDestinos := nil;
  for Almacen in FOrigenes do
  begin
    Rotulo := Almacen.Codigo + ' - ' + Almacen.Nombre;
    cboOrigen.Properties.Items.Add(Rotulo);
    if Almacen.Activo then
    begin
      cboDestino.Properties.Items.Add(Rotulo);
      FDestinos := FDestinos + [Almacen];
    end;
  end;
  cboOrigen.ItemIndex := -1;
  cboDestino.ItemIndex := -1;
end;

// En el orden de TTipoMovimientoDeposito.
procedure TfrmModalAjusteDepositos.CargarTipos;
begin
  cboTipo.Properties.Items.Add(SAjusteDepositosTodos);
  cboTipo.Properties.Items.Add(SAjusteDepositosEntradaOriginal);
  cboTipo.Properties.Items.Add(SAjusteDepositosEntradaCambio);
  cboTipo.ItemIndex := Ord(tmdTodos);
end;

procedure TfrmModalAjusteDepositos.FiltroCambiado(Sender: TObject);
begin
  if Assigned(FRepositorio) then
  begin
    FDepositos := nil;
    tvDepositos.DataController.RecordCount := 0;
    lblResultado.Caption := '';
    btnTrasladar.Enabled := False;
    btnMarcar.Enabled := False;
    btnBuscar.Enabled := cboOrigen.ItemIndex >= 0;
  end;
end;

procedure TfrmModalAjusteDepositos.Avisar(const AAviso: string);
begin
  MessageDlg_fza(AAviso, mtWarning, [mbOK], 0);
end;

procedure TfrmModalAjusteDepositos.BuscarClick(Sender: TObject);
begin
  if cboOrigen.ItemIndex < 0 then
  begin
    Avisar(SAjusteDepositosFaltaOrigen);
    cboOrigen.SetFocus;
  end
  else if (dteDesde.Date <= 0) or (dteHasta.Date < dteDesde.Date) then
  begin
    Avisar(SAjusteDepositosFechas);
    dteDesde.SetFocus;
  end
  else
    CargarDepositos;
end;

procedure TfrmModalAjusteDepositos.CargarDepositos;
var
  Fila: Integer;
begin
  FiltroCambiado(Self);
  FFiltro.Origen := FOrigenes[cboOrigen.ItemIndex].Codigo;
  FFiltro.Desde := dteDesde.Date;
  FFiltro.Hasta := dteHasta.Date;
  FFiltro.Tipo := TTipoMovimientoDeposito(cboTipo.ItemIndex);
  FDepositos := FRepositorio.ListarDepositos(FFiltro);
  tvDepositos.DataController.BeginUpdate;
  try
    tvDepositos.DataController.RecordCount := Length(FDepositos);
    for Fila := 0 to High(FDepositos) do
      MostrarDeposito(Fila, FDepositos[Fila]);
  finally
    tvDepositos.DataController.EndUpdate;
  end;
  AjustarColumnas;
  if Length(FDepositos) = 0 then
    lblResultado.Caption := SAjusteDepositosSinResultados
  else
    lblResultado.Caption := Format(SAjusteDepositosAbiertos,
      [Length(FDepositos)]);
  btnTrasladar.Enabled := Length(FDepositos) > 0;
  btnMarcar.Enabled := btnTrasladar.Enabled;
end;

// FZ-ISSUE-2462: cada columna se ensancha lo que pidan su título y sus
// datos; la descripción se queda con el resto.
procedure TfrmModalAjusteDepositos.AjustarColumnas;
var
  oColumna: TcxGridColumn;
  iAncho, iLibre: Integer;
begin
  iLibre := gridDepositos.Width - ScaleValue(24) - colMarca.Width -
    colFecha.Width - colDeposito.Width;
  for oColumna in TArray<TcxGridColumn>.Create(colCliente, colNombre,
    colArticulo, colSku, colPendiente, colTienda, colEntrada) do
  begin
    iAncho := oColumna.Width;
    oColumna.ApplyBestFit;
    if oColumna.Width < iAncho then
      oColumna.Width := iAncho;
    Dec(iLibre, oColumna.Width);
  end;
  if iLibre < ScaleValue(120) then
    iLibre := ScaleValue(120);
  colDescripcion.Width := iLibre;
end;

procedure TfrmModalAjusteDepositos.MostrarDeposito(AFila: Integer;
  const ADeposito: TDepositoAjustable);

  procedure Poner(AColumna: TcxGridColumn; const AValor: Variant);
  begin
    tvDepositos.DataController.Values[AFila, AColumna.Index] := AValor;
  end;

begin
  Poner(colMarca, False);
  Poner(colFecha, ADeposito.Fecha);
  Poner(colCliente, ADeposito.Cliente);
  Poner(colNombre, ADeposito.Nombre);
  Poner(colArticulo, ADeposito.Articulo);
  Poner(colDescripcion, ADeposito.Descripcion);
  Poner(colSku, ADeposito.Sku);
  Poner(colPendiente,
    UnidadesMedida.Formatear(ADeposito.Cantidad, ADeposito.Unidad));
  Poner(colTienda, ADeposito.Tienda);
  if ADeposito.EsAjuste then
    Poner(colEntrada, SAjusteDepositosEntradaCambio)
  else
    Poner(colEntrada, SAjusteDepositosEntradaOriginal);
  Poner(colDeposito, ADeposito.Id);
end;

procedure TfrmModalAjusteDepositos.MarcarClick(Sender: TObject);
var
  Fila: Integer;
begin
  tvDepositos.DataController.BeginUpdate;
  try
    for Fila := 0 to High(FDepositos) do
      tvDepositos.DataController.Values[Fila, colMarca.Index] := True;
  finally
    tvDepositos.DataController.EndUpdate;
  end;
end;

// Los registros están en el orden de FDepositos aunque se ordene la rejilla.
function TfrmModalAjusteDepositos.DepositosMarcados:
  TArray<TDepositoAjustable>;
var
  Fila: Integer;
  Marca: Variant;
begin
  Result := nil;
  tvDepositos.DataController.PostEditingData;
  for Fila := 0 to High(FDepositos) do
  begin
    Marca := tvDepositos.DataController.Values[Fila, colMarca.Index];
    if not VarIsNull(Marca) and Boolean(Marca) then
      Result := Result + [FDepositos[Fila]];
  end;
end;

procedure TfrmModalAjusteDepositos.TrasladarClick(Sender: TObject);
begin
  if Length(DepositosMarcados) = 0 then
  begin
    Avisar(SAjusteDepositosFaltaSeleccion);
    gridDepositos.SetFocus;
  end
  else if cboDestino.ItemIndex < 0 then
  begin
    Avisar(SAjusteDepositosFaltaDestino);
    cboDestino.SetFocus;
  end
  else if SameText(FFiltro.Origen,
     FDestinos[cboDestino.ItemIndex].Codigo) then
  begin
    Avisar(SAjusteDepositosDestinoIgual);
    cboDestino.SetFocus;
  end
  else
    TrasladarMarcados;
end;

procedure TfrmModalAjusteDepositos.TrasladarMarcados;
var
  Seleccion: TArray<TDepositoAjustable>;
  Total: Integer;
begin
  Seleccion := DepositosMarcados;
  Total := Length(Seleccion);
  if MessageDlg_fza(Format(SAjusteDepositosConfirmar,
     [Total, cboOrigen.Text, cboDestino.Text]),
     mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    try
      FRepositorio.CambiarAlmacen(FFiltro,
        FDestinos[cboDestino.ItemIndex].Codigo, FUsuario, Seleccion);
      CargarDepositos;
      lblResultado.Caption := Format(SAjusteDepositosTrasladados, [Total]);
    except
      on E: EAjusteDepositos do
        Avisar(E.Message);
    end;
  end;
end;

end.
