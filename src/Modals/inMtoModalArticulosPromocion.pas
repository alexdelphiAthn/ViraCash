unit inMtoModalArticulosPromocion;

interface

uses
  System.Classes, UniDataPaginasExtension;

function EditarArticulosPromocion(AOwner: TComponent;
  ARepositorio: TRepositorioPaginas; var APagina: TPaginaExtension;
  AOfrecerVale: Boolean = True): Boolean;

implementation

uses
  System.SysUtils, Vcl.Forms, Vcl.Controls, Vcl.ExtCtrls, Vcl.StdCtrls,
  Data.DB, cxButtons, cxCheckBox, cxDropDownEdit, cxTextEdit, cxLabel,
  cxGridDBTableView, inMtoFrmBase, inMtoModalAddBlockBase,
  inLibCargaMasivaArticulosPersistenciaIntf, inLibIdiomaConsultoria;

type
  TfrmCargarArticulosPromocion = class(TfrmModalAddBlockBase)
  private
    FBuscar: TcxTextEdit;
    FTemporada: TcxComboBox;
    procedure Preparar(ARepositorio: TRepositorioPaginas);
    procedure Confirmar(Sender: TObject);
    procedure Limpiar(Sender: TObject);
  protected
    function ContextoCargaMasiva: TContextoCargaMasivaArticulos; override;
    function RecogerFiltros: TFiltrosCargaMasivaArticulos; override;
    procedure ConfigurarPreviewExtra; override;
    function EjecutarInsercion(out ANumInsertados: Integer;
      out ACodigos: TArray<string>): Boolean; override;
  end;

  TfrmArticulosPromocion = class(TfrmBase)
  private
    FRepositorio: TRepositorioPaginas;
    FLista: TListBox;
    FTodos, FEmitirVale: TcxCheckBox;
    FCodigoTicket: TcxTextEdit;
    FCargar, FQuitar: TcxButton;
    procedure Preparar(const APagina: TPaginaExtension);
    procedure Cargar(Sender: TObject);
    procedure Quitar(Sender: TObject);
    procedure Actualizar(Sender: TObject);
  end;

{$R *.dfm}
{$R 'inMtoModalSeleccionArticulosPromocion.dfm'}

procedure TfrmCargarArticulosPromocion.Preparar(
  ARepositorio: TRepositorioPaginas);
var
  oEtiqueta: TcxLabel;
begin
  Caption := TextoConsultoria('Cargar artículos en la promoción');
  pnlCabeceraExtra.Height := ScaleValue(62);
  oEtiqueta := TcxLabel.Create(Self);
  oEtiqueta.Parent := pnlCabeceraExtra;
  oEtiqueta.SetBounds(ScaleValue(12), ScaleValue(4), ScaleValue(280),
    ScaleValue(20));
  oEtiqueta.Caption := TextoConsultoria('Código o descripción');
  FBuscar := TcxTextEdit.Create(Self);
  FBuscar.Parent := pnlCabeceraExtra;
  FBuscar.SetBounds(ScaleValue(12), ScaleValue(27), ScaleValue(280),
    ScaleValue(26));
  oEtiqueta := TcxLabel.Create(Self);
  oEtiqueta.Parent := pnlCabeceraExtra;
  oEtiqueta.SetBounds(ScaleValue(310), ScaleValue(4), ScaleValue(220),
    ScaleValue(20));
  oEtiqueta.Caption := TextoConsultoria('Temporada');
  FTemporada := TcxComboBox.Create(Self);
  FTemporada.Parent := pnlCabeceraExtra;
  FTemporada.Properties.DropDownListStyle := lsFixedList;
  FTemporada.SetBounds(ScaleValue(310), ScaleValue(27), ScaleValue(220),
    ScaleValue(26));
  FTemporada.Properties.Items.Add('');
  ARepositorio.TemporadasPromocion(FTemporada.Properties.Items);
  FTemporada.ItemIndex := 0;
  Inicializar;
  chkExcluirYaCargados.Checked := False;
  chkExcluirYaCargados.Visible := False;
  colPrevYaCargado.Visible := False;
  tvPreview.OptionsCustomize.ColumnFiltering := False;
  btnAceptar.OnClick := Confirmar;
  btnLimpiarFiltros.OnClick := Limpiar;
end;

procedure TfrmCargarArticulosPromocion.Confirmar(Sender: TObject);
begin
  btnPrevisualizarClick(nil);
  if Assigned(DatosPreview) and DatosPreview.Active and
    not DatosPreview.IsEmpty then
    btnAceptarClick(Sender);
end;

procedure TfrmCargarArticulosPromocion.Limpiar(Sender: TObject);
begin
  FBuscar.Text := '';
  FTemporada.ItemIndex := 0;
  btnLimpiarFiltrosClick(Sender);
end;

function TfrmCargarArticulosPromocion.ContextoCargaMasiva:
  TContextoCargaMasivaArticulos;
begin
  Result := Default(TContextoCargaMasivaArticulos);
  Result.Modo := mcPromocion;
end;

function TfrmCargarArticulosPromocion.RecogerFiltros:
  TFiltrosCargaMasivaArticulos;
begin
  Result := inherited;
  Result.Temporada := Trim(FTemporada.Text);
  Result.TextoArticulo := Trim(FBuscar.Text);
end;

procedure TfrmCargarArticulosPromocion.ConfigurarPreviewExtra;
var
  oColumna: TcxGridDBColumn;
begin
  inherited;
  oColumna := tvPreview.GetColumnByFieldName('TEMPORADA_ART');
  if not Assigned(oColumna) then
  begin
    oColumna := tvPreview.CreateColumn;
    oColumna.DataBinding.FieldName := 'TEMPORADA_ART';
    oColumna.Width := ScaleValue(120);
    oColumna.Options.Editing := False;
  end;
  oColumna.Caption := TextoConsultoria('Temporada');
end;

function TfrmCargarArticulosPromocion.EjecutarInsercion(
  out ANumInsertados: Integer; out ACodigos: TArray<string>): Boolean;
var
  oDatos: TDataSet;
begin
  oDatos := DatosPreview;
  SetLength(ACodigos, oDatos.RecordCount);
  ANumInsertados := 0;
  oDatos.DisableControls;
  try
    oDatos.First;
    while not oDatos.Eof do
    begin
      ACodigos[ANumInsertados] :=
        oDatos.FieldByName('CODIGO_ART_ART').AsString;
      Inc(ANumInsertados);
      oDatos.Next;
    end;
  finally
    oDatos.EnableControls;
  end;
  SetLength(ACodigos, ANumInsertados);
  Result := ANumInsertados > 0;
end;

procedure TfrmArticulosPromocion.Preparar(const APagina: TPaginaExtension);
var
  oBarra, oCodigo: TPanel;
  oEtiqueta: TcxLabel;
  oBoton: TcxButton;

  function Boton(const ATexto: string; AIzquierda: Integer): TcxButton;
  begin
    Result := TcxButton.Create(Self);
    Result.Parent := oBarra;
    Result.SetBounds(ScaleValue(AIzquierda), ScaleValue(8), ScaleValue(140),
      ScaleValue(30));
    Result.Caption := TextoConsultoria(ATexto);
  end;

begin
  Caption := TextoConsultoria('Artículos de la promoción') + ' - ' +
    APagina.Nombre;
  Position := poOwnerFormCenter;
  BorderStyle := bsDialog;
  ClientWidth := ScaleValue(630);
  ClientHeight := ScaleValue(459);
  FTodos := TcxCheckBox.Create(Self);
  FTodos.Parent := Self;
  FTodos.Align := alTop;
  FTodos.Height := ScaleValue(34);
  FTodos.Caption := TextoConsultoria('Todos los artículos elegibles');
  FTodos.Checked := not APagina.LimitarArticulosPromocion;
  FEmitirVale := TcxCheckBox.Create(Self);
  FEmitirVale.Parent := Self;
  FEmitirVale.Top := FTodos.BoundsRect.Bottom;
  FEmitirVale.Align := alTop;
  FEmitirVale.Height := ScaleValue(34);
  FEmitirVale.Caption :=
    TextoConsultoria('Emitir un vale para una compra posterior');
  FEmitirVale.Checked := APagina.EmitirValePromocion;
  oCodigo := TPanel.Create(Self);
  oCodigo.Parent := Self;
  oCodigo.Top := FEmitirVale.BoundsRect.Bottom;
  oCodigo.Align := alTop;
  oCodigo.Height := ScaleValue(40);
  oCodigo.BevelOuter := bvNone;
  oEtiqueta := TcxLabel.Create(Self);
  oEtiqueta.Parent := oCodigo;
  oEtiqueta.SetBounds(ScaleValue(8), ScaleValue(8), ScaleValue(240),
    ScaleValue(24));
  oEtiqueta.Caption := TextoConsultoria('Código de ticket personalizado');
  FCodigoTicket := TcxTextEdit.Create(Self);
  FCodigoTicket.Parent := oCodigo;
  FCodigoTicket.SetBounds(ScaleValue(254), ScaleValue(7), ScaleValue(360),
    ScaleValue(25));
  FCodigoTicket.Properties.MaxLength := 40;
  FCodigoTicket.Text := APagina.CodigoTicketPromocion;
  oBarra := TPanel.Create(Self);
  oBarra.Parent := Self;
  oBarra.Align := alBottom;
  oBarra.Height := ScaleValue(46);
  oBarra.BevelOuter := bvNone;
  FCargar := Boton('Cargar artículos…', 8);
  FCargar.OnClick := Cargar;
  FQuitar := Boton('Quitar seleccionados', 156);
  FQuitar.OnClick := Quitar;
  oBoton := Boton('Aceptar', 334);
  oBoton.ModalResult := mrOk;
  oBoton.Default := True;
  oBoton := Boton('Cancelar', 482);
  oBoton.ModalResult := mrCancel;
  oBoton.Cancel := True;
  FLista := TListBox.Create(Self);
  FLista.Parent := Self;
  FLista.Align := alClient;
  FLista.MultiSelect := True;
  FLista.ExtendedSelect := True;
  FLista.Sorted := True;
  FLista.Items.StrictDelimiter := True;
  if APagina.LimitarArticulosPromocion then
    FLista.Items.CommaText := APagina.ArticulosPromocion
  else
    FLista.Items.CommaText := APagina.ArticulosPromocionGuardados;
  FLista.OnClick := Actualizar;
  FTodos.Properties.OnChange := Actualizar;
  Actualizar(nil);
end;

procedure TfrmArticulosPromocion.Cargar(Sender: TObject);
var
  oCarga: TfrmCargarArticulosPromocion;
  sArticulo: string;
begin
  oCarga := TfrmCargarArticulosPromocion.Create(Self,
    FRepositorio.ServiciosCargaPromocion);
  try
    oCarga.Preparar(FRepositorio);
    if oCarga.ShowModal = mrOk then
    begin
      FLista.Items.BeginUpdate;
      try
        for sArticulo in oCarga.FBaseResultado.ArticulosCodigos do
          if FLista.Items.IndexOf(sArticulo) < 0 then
            FLista.Items.Add(sArticulo);
      finally
        FLista.Items.EndUpdate;
      end;
    end;
  finally
    oCarga.Free;
  end;
  Actualizar(nil);
end;

procedure TfrmArticulosPromocion.Quitar(Sender: TObject);
begin
  FLista.DeleteSelected;
  Actualizar(nil);
end;

procedure TfrmArticulosPromocion.Actualizar(Sender: TObject);
begin
  FLista.Enabled := not FTodos.Checked;
  FCargar.Enabled := FLista.Enabled;
  FQuitar.Enabled := FLista.Enabled and (FLista.SelCount > 0);
end;

function EditarArticulosPromocion(AOwner: TComponent;
  ARepositorio: TRepositorioPaginas; var APagina: TPaginaExtension;
  AOfrecerVale: Boolean): Boolean;
var
  oVentana: TfrmArticulosPromocion;
begin
  oVentana := TfrmArticulosPromocion.Create(AOwner);
  try
    oVentana.FRepositorio := ARepositorio;
    oVentana.Preparar(APagina);
    oVentana.FEmitirVale.Visible := AOfrecerVale;
    Result := oVentana.ShowModal = mrOk;
    if Result then
    begin
      APagina.LimitarArticulosPromocion := not oVentana.FTodos.Checked;
      // FZ-ISSUE-2436: con «Todos» la lista no se aplica, pero se guarda
      // por si se vuelve a limitar.
      APagina.ArticulosPromocion := '';
      APagina.ArticulosPromocionGuardados := '';
      if APagina.LimitarArticulosPromocion then
        APagina.ArticulosPromocion := oVentana.FLista.Items.CommaText
      else
        APagina.ArticulosPromocionGuardados :=
          oVentana.FLista.Items.CommaText;
      APagina.EmitirValePromocion := oVentana.FEmitirVale.Checked;
      APagina.CodigoTicketPromocion := Trim(oVentana.FCodigoTicket.Text);
    end;
  finally
    oVentana.Free;
  end;
end;

end.
