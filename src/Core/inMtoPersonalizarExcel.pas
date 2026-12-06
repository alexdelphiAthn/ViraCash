unit inMtoPersonalizarExcel;

interface

uses
  System.Classes, Vcl.Forms, Vcl.Controls, dxSpreadSheet,
  inLibPersonalizarExcel;

type
  TAplicarPersonalizacionExcel = function(
    const AConfig: TPersonalizacionExcel): Boolean of object;

procedure EditarPersonalizacionExcel(AOwner: TComponent;
  AOriginal: TStream; AActual: TdxSpreadSheet;
  const AFuentes: TFuentesExcelPersonalizado;
  const AConfig: TPersonalizacionExcel;
  AAlAplicar: TAplicarPersonalizacionExcel);

implementation

uses
  Winapi.Windows, System.SysUtils, System.Math, System.StrUtils, System.IOUtils,
  System.Generics.Collections,
  Vcl.ExtCtrls, Vcl.Dialogs, Vcl.Graphics, cxButtons, cxLabel, cxPC, cxEdit,
  cxButtonEdit, cxCheckListBox, cxCheckBox, dxShellDialogs, SynEdit, SynEditTypes,
  SynHighlighterPas, dxSpreadSheetCore, inMtoFrmBase, inMtoPreviewExcel,
  inLibInformeTabular, inLibIdiomaConsultoria, inLibAyudaConsultoria;

type
  TCampoDisenoExcel = record
    Clave: string;
    Nombre: string;
    Rotulo: string;
    Marcado: Boolean;
  end;

  TfrmPersonalizarExcel = class(TfrmBase)
  private
    FCampos: TcxCheckListBox;
    FBusquedaCampos: TcxButtonEdit;
    FCatalogo: TList<TCampoDisenoExcel>;
    FConservarOriginal: TcxCheckBox;
    FPlantilla: TcxLabel;
    FAlGenerar: TSynEdit;
    FMacro: TSynEdit;
    FPestanasDiseno: TcxPageControl;
    FPestanaGenerar: TcxTabSheet;
    FPestanaMacro: TcxTabSheet;
    FVistaPrevia: TdxSpreadSheet;
    FOriginal: TStream;
    FFuentes: TFuentesExcelPersonalizado;
    FEstado: TcxLabel;
    FEditorError: TSynEdit;
    FLineaError: Integer;
    FConfig: TPersonalizacionExcel;
    FAlAplicar: TAplicarPersonalizacionExcel;
    procedure AplicarClick(Sender: TObject);
    procedure AyudaClick(Sender: TObject);
    procedure ProbarClick(Sender: TObject);
    procedure TeclaDiseno(Sender: TObject; var ATecla: Word;
      AModificadores: TShiftState);
    procedure LimpiarError;
    procedure MostrarError(AError: Exception);
    procedure ColorearError(Sender: TObject; ALinea: Integer;
      var AEspecial: Boolean; var ATexto, AFondo: TColor);
    procedure PrepararCampos(APestana: TcxTabSheet);
    procedure FiltrarCampos(Sender: TObject);
    procedure LimpiarBusquedaCampos(Sender: TObject; AButtonIndex: Integer);
    procedure ActualizarMarcasCampos;
    procedure MostrarCampos(ASeleccion: Integer = -1);
    procedure MoverCampo(Sender: TObject);
    procedure ImportarPlantilla(Sender: TObject);
    procedure DisenarPlantilla(Sender: TObject);
    procedure QuitarPlantilla(Sender: TObject);
    procedure MostrarPlantilla;
    procedure RecogerConfiguracion;
  public
    destructor Destroy; override;
    procedure Preparar(AOriginal: TStream; AActual: TdxSpreadSheet;
      const AFuentes: TFuentesExcelPersonalizado;
      const AConfig: TPersonalizacionExcel);
  end;

function AgregarBoton(APadre: TWinControl; const ARotulo: string;
  AIzquierda, AAncho: Integer): TcxButton;
begin
  Result := TcxButton.Create(APadre);
  Result.Parent := APadre;
  Result.SetBounds(AIzquierda, 6, AAncho, 32);
  Result.Caption := TextoConsultoria(ARotulo);
end;

procedure AgregarNota(APadre: TWinControl; const ATexto: string);
var
  oNota: TcxLabel;
begin
  oNota := TcxLabel.Create(APadre);
  oNota.Parent := APadre;
  oNota.AutoSize := False;
  oNota.Align := alTop;
  oNota.Height := 57;
  oNota.Properties.WordWrap := True;
  oNota.Caption := TextoConsultoria(ATexto);
end;

function AgregarPestana(APaginas: TcxPageControl;
  const ARotulo: string): TcxTabSheet;
begin
  Result := TcxTabSheet.Create(APaginas);
  Result.PageControl := APaginas;
  Result.Caption := TextoConsultoria(ARotulo);
end;

function AgregarEditor(APadre: TWinControl; const ACodigo: string): TSynEdit;
begin
  Result := TSynEdit.Create(APadre);
  Result.Parent := APadre;
  Result.Align := alClient;
  Result.Font.Name := 'Consolas';
  Result.Font.Size := 11;
  Result.Gutter.ShowLineNumbers := True;
  Result.Gutter.AutoSize := True;
  Result.Highlighter := TSynPasSyn.Create(Result);
  Result.Lines.Text := ACodigo;
end;

function AgregarVisor(APadre: TWinControl;
  const ATitulo: string): TdxSpreadSheet;
var
  oTitulo: TcxLabel;
begin
  oTitulo := TcxLabel.Create(APadre);
  oTitulo.Parent := APadre;
  oTitulo.Align := alTop;
  oTitulo.Caption := TextoConsultoria(ATitulo);
  oTitulo.Style.Font.Style := [fsBold];

  Result := TdxSpreadSheet.Create(APadre);
  Result.Parent := APadre;
  Result.Align := alClient;
  Result.OptionsBehavior.Editing := False;
  Result.OptionsBehavior.Deleting := False;
  Result.OptionsBehavior.Inserting := False;
  Result.OptionsBehavior.Formatting := False;
  Result.OptionsBehavior.DragFilling := False;
  Result.OptionsBehavior.DragMoving := False;
end;

procedure TfrmPersonalizarExcel.Preparar(AOriginal: TStream;
  AActual: TdxSpreadSheet;
  const AFuentes: TFuentesExcelPersonalizado;
  const AConfig: TPersonalizacionExcel);
var
  oBarra, oDiseno, oVisores, oPanelOriginal, oPanelPrevia: TPanel;
  oSeparador: TSplitter;
  oLibroOriginal: TdxSpreadSheet;
  oCampos, oHoja, oReferencia: TcxTabSheet;
  oBoton: TcxButton;
begin
  FOriginal := AOriginal;
  FFuentes := AFuentes;
  FConfig := AConfig;
  Caption := TextoConsultoria('Personalizar Excel');
  Position := poOwnerFormCenter;
  if Owner is TCustomForm then
  begin
    PopupMode := pmExplicit;
    PopupParent := TCustomForm(Owner);
  end;
  ClientWidth := 1250;
  ClientHeight := 740;
  Constraints.MinWidth := 850;
  Constraints.MinHeight := 540;
  WindowState := wsMaximized;
  KeyPreview := True;
  OnKeyDown := TeclaDiseno;

  oBarra := TPanel.Create(Self);
  oBarra.Parent := Self;
  oBarra.Align := alBottom;
  oBarra.BevelOuter := bvNone;
  oBarra.Height := 44;
  AgregarBoton(oBarra, 'Probar (F9)', 8, 130).OnClick := ProbarClick;
  oBoton := AgregarBoton(oBarra, 'Aplicar y guardar', 146, 160);
  oBoton.OnClick := AplicarClick;
  oBoton := AgregarBoton(oBarra, 'Cancelar', 314, 105);
  oBoton.ModalResult := mrCancel;
  oBoton.Cancel := True;
  AgregarBoton(oBarra, 'Ayuda', 427, 105).OnClick := AyudaClick;

  FEstado := TcxLabel.Create(Self);
  FEstado.Parent := Self;
  FEstado.Top := oBarra.Top - 40;
  FEstado.Align := alBottom;
  FEstado.AutoSize := False;
  FEstado.Height := 40;
  FEstado.ShowHint := True;
  FEstado.Properties.WordWrap := True;
  FEstado.Caption := TextoConsultoria(
    'Pulsa Probar para ver los cambios sin guardarlos.');

  oDiseno := TPanel.Create(Self);
  oDiseno.Parent := Self;
  oDiseno.Align := alLeft;
  oDiseno.Width := 550;
  oDiseno.Constraints.MinWidth := 530;
  oDiseno.BevelOuter := bvNone;
  oSeparador := TSplitter.Create(Self);
  oSeparador.Parent := Self;
  oSeparador.Left := oDiseno.Width;
  oSeparador.Align := alLeft;
  oSeparador.MinSize := 275;

  oVisores := TPanel.Create(Self);
  oVisores.Parent := Self;
  oVisores.Align := alClient;
  oVisores.BevelOuter := bvNone;
  oPanelOriginal := TPanel.Create(oVisores);
  oPanelOriginal.Parent := oVisores;
  oPanelOriginal.Align := alTop;
  oPanelOriginal.Height := 280;
  oPanelOriginal.BevelOuter := bvNone;
  oLibroOriginal := AgregarVisor(oPanelOriginal, 'Original');
  FOriginal.Position := 0;
  oLibroOriginal.LoadFromStream(FOriginal);

  oSeparador := TSplitter.Create(oVisores);
  oSeparador.Parent := oVisores;
  oSeparador.Top := oPanelOriginal.Height;
  oSeparador.Align := alTop;
  oSeparador.MinSize := 120;
  oPanelPrevia := TPanel.Create(oVisores);
  oPanelPrevia.Parent := oVisores;
  oPanelPrevia.Align := alClient;
  oPanelPrevia.BevelOuter := bvNone;
  FVistaPrevia := AgregarVisor(oPanelPrevia, 'Vista previa');
  CopiarLibro(AActual, FVistaPrevia);

  FPestanasDiseno := TcxPageControl.Create(Self);
  FPestanasDiseno.Parent := oDiseno;
  FPestanasDiseno.Align := alClient;
  oCampos := AgregarPestana(FPestanasDiseno, 'Campos');
  oHoja := AgregarPestana(FPestanasDiseno, 'Plantilla');
  FPestanaGenerar := AgregarPestana(FPestanasDiseno, 'Al generar');
  FPestanaMacro := AgregarPestana(FPestanasDiseno, 'Macro manual');
  oReferencia := AgregarPestana(FPestanasDiseno, 'Referencia Pascal');
  FPestanasDiseno.ActivePage := oCampos;

  PrepararCampos(oCampos);

  AgregarNota(oHoja,
    'Crea o edita una plantilla con DevExpress, o importa un archivo .xlsx. ' +
    'Deja libre la zona de datos de cada hoja indicada en Campos.');
  oBarra := TPanel.Create(Self);
  oBarra.Parent := oHoja;
  oBarra.Align := alTop;
  oBarra.BevelOuter := bvNone;
  oBarra.Height := 44;
  AgregarBoton(oBarra, 'Importar plantilla…', 8, 165).OnClick :=
    ImportarPlantilla;
  AgregarBoton(oBarra, 'Editar plantilla…', 182, 165).OnClick :=
    DisenarPlantilla;
  AgregarBoton(oBarra, 'Quitar plantilla', 355, 165).OnClick :=
    QuitarPlantilla;
  FPlantilla := TcxLabel.Create(Self);
  FPlantilla.Parent := oHoja;
  FPlantilla.Align := alTop;
  FConservarOriginal := TcxCheckBox.Create(Self);
  FConservarOriginal.Parent := oHoja;
  FConservarOriginal.Align := alTop;
  FConservarOriginal.Caption := TextoConsultoria(
    'Conservar el libro estándar al añadir campos sin plantilla');
  FConservarOriginal.Checked := AConfig.ConservarOriginal;
  MostrarPlantilla;

  AgregarNota(FPestanaGenerar,
    'Pascal Script. Se ejecuta al cargar el informe. ' +
    'Puede dejarse vacío. Los índices de fila y columna empiezan en 1.');
  FAlGenerar := AgregarEditor(FPestanaGenerar, AConfig.AlGenerar);
  FAlGenerar.OnSpecialLineColors := ColorearError;
  AgregarNota(FPestanaMacro,
    'Pascal Script. Se ejecuta desde el botón Ejecutar macro del visor. ' +
    'Ejemplo: begin Excel.Escribir(1, 1, ''Resumen''); end.');
  FMacro := AgregarEditor(FPestanaMacro, AConfig.Macro);
  FMacro.OnSpecialLineColors := ColorearError;
  AgregarNota(oReferencia,
    'Excel.UsarHoja(nombre) · Excel.NuevaHoja(nombre) · Excel.UltimaFila' +
    sLineBreak +
    'Excel.Leer(fila, columna) · Excel.Escribir(fila, columna, valor)');
  AgregarNota(oReferencia,
    'Excel.Formula(fila, columna, texto) · ' +
    'Excel.Formato(fila, columna, código)' + sLineBreak +
    'Excel.Combinar(fila, columna, filas, columnas) · ' +
    'Excel.Ancho(columna, píxeles)');
  AgregarNota(oReferencia,
    'Excel.Negrita(fila, columna, True) · Excel.Fondo(fila, columna, color)' +
    sLineBreak + 'Las filas y columnas se numeran desde 1.');
  AgregarNota(oReferencia,
    'Excel.TamanoFuente(fila, columna, puntos) · Excel.UltimaColumna' +
    sLineBreak + 'Excel.Alinear(fila, columna, ''centro'') · ' +
    'Excel.InsertarImagen(fila, columna, ruta, ancho, alto)');
end;

destructor TfrmPersonalizarExcel.Destroy;
begin
  FCatalogo.Free;
  inherited;
end;

procedure TfrmPersonalizarExcel.PrepararCampos(APestana: TcxTabSheet);
var
  oBarra: TPanel;
  oBoton: TcxButton;
  oFuente: TFuenteExcelPersonalizado;
  oColumna: TColumnaInformeTabular;
  oCampo: TCampoDisenoExcel;
  sClave: string;
  i, iSeleccionados: Integer;
begin
  AgregarNota(APestana,
    'Marca los campos que quieres volcar a las hojas de datos. ' +
    'Los encabezados se escriben en la primera fila.');
  FBusquedaCampos := TcxButtonEdit.Create(Self);
  FBusquedaCampos.Parent := APestana;
  FBusquedaCampos.Top := 57;
  FBusquedaCampos.Align := alTop;
  FBusquedaCampos.TextHint :=
    TextoConsultoria('Buscar por nombre de campo');
  FBusquedaCampos.Properties.Buttons[0].Kind := bkText;
  FBusquedaCampos.Properties.Buttons[0].Caption := '×';
  FBusquedaCampos.Properties.OnButtonClick := LimpiarBusquedaCampos;

  oBarra := TPanel.Create(Self);
  oBarra.Parent := APestana;
  oBarra.Align := alBottom;
  oBarra.BevelOuter := bvNone;
  oBarra.Height := 44;
  oBoton := AgregarBoton(oBarra, 'Subir', 8, 88);
  oBoton.Tag := -1;
  oBoton.OnClick := MoverCampo;
  oBoton := AgregarBoton(oBarra, 'Bajar', 104, 88);
  oBoton.Tag := 1;
  oBoton.OnClick := MoverCampo;
  FCampos := TcxCheckListBox.Create(Self);
  FCampos.EditValueFormat := cvfStatesString;
  FCampos.Parent := APestana;
  FCampos.Align := alClient;
  FCatalogo := TList<TCampoDisenoExcel>.Create;
  for oFuente in FFuentes do
    for oColumna in oFuente.Columnas do
    begin
      oCampo.Clave := ClaveCampoExcel(oFuente.Hoja, oColumna.Campo);
      oCampo.Nombre := oColumna.Campo;
      oCampo.Rotulo := oFuente.Hoja + ' · ' + oColumna.Titulo +
        ' (' + oColumna.Campo + ')';
      oCampo.Marcado := MatchText(oCampo.Clave, FConfig.Campos);
      FCatalogo.Add(oCampo);
    end;
  iSeleccionados := 0;
  for sClave in FConfig.Campos do
    for i := iSeleccionados to FCatalogo.Count - 1 do
      if SameText(sClave, FCatalogo[i].Clave) then
      begin
        FCatalogo.Move(i, iSeleccionados);
        Inc(iSeleccionados);
        Break;
      end;
  MostrarCampos;
  FBusquedaCampos.Properties.OnChange := FiltrarCampos;
end;

procedure TfrmPersonalizarExcel.ActualizarMarcasCampos;
var
  oElemento: TcxCheckListBoxItem;
  oCampo: TCampoDisenoExcel;
  i: Integer;
begin
  for i := 0 to FCampos.Items.Count - 1 do
  begin
    oElemento := FCampos.Items[i];
    oCampo := FCatalogo[oElemento.Tag];
    oCampo.Marcado := oElemento.Checked;
    FCatalogo[oElemento.Tag] := oCampo;
  end;
end;

procedure TfrmPersonalizarExcel.MostrarCampos(ASeleccion: Integer);
var
  oCampo: TCampoDisenoExcel;
  oElemento: TcxCheckListBoxItem;
  sBusqueda: string;
  i, iItem: Integer;
begin
  sBusqueda := Trim(FBusquedaCampos.Text);
  iItem := -1;
  FCampos.Items.BeginUpdate;
  try
    FCampos.Items.Clear;
    for i := 0 to FCatalogo.Count - 1 do
    begin
      oCampo := FCatalogo[i];
      if (sBusqueda = '') or ContainsText(oCampo.Nombre, sBusqueda) then
      begin
        oElemento := FCampos.Items.Add;
        oElemento.Text := oCampo.Rotulo;
        oElemento.Checked := oCampo.Marcado;
        oElemento.Tag := i;
        if i = ASeleccion then
          iItem := oElemento.Index;
      end;
    end;
  finally
    FCampos.Items.EndUpdate;
  end;
  FCampos.ItemIndex := iItem;
end;

procedure TfrmPersonalizarExcel.FiltrarCampos(Sender: TObject);
begin
  ActualizarMarcasCampos;
  MostrarCampos;
end;

procedure TfrmPersonalizarExcel.LimpiarBusquedaCampos(Sender: TObject;
  AButtonIndex: Integer);
begin
  FBusquedaCampos.Clear;
  FBusquedaCampos.SetFocus;
end;

procedure TfrmPersonalizarExcel.MoverCampo(Sender: TObject);
var
  iOrigen, iDestino: Integer;
begin
  iOrigen := FCampos.ItemIndex;
  iDestino := iOrigen + TcxButton(Sender).Tag;
  if (iOrigen >= 0) and (iDestino >= 0) and
     (iDestino < FCampos.Items.Count) then
  begin
    ActualizarMarcasCampos;
    iOrigen := FCampos.Items[iOrigen].Tag;
    iDestino := FCampos.Items[iDestino].Tag;
    FCatalogo.Exchange(iOrigen, iDestino);
    MostrarCampos(iDestino);
  end;
end;

procedure TfrmPersonalizarExcel.MostrarPlantilla;
begin
  if FConfig.NombrePlantilla = '' then
    FPlantilla.Caption := TextoConsultoria('Libro estándar del informe')
  else
    FPlantilla.Caption := FConfig.NombrePlantilla;
end;

procedure TfrmPersonalizarExcel.ImportarPlantilla(Sender: TObject);
var
  oDialogo: TdxOpenFileDialog;
begin
  oDialogo := TdxOpenFileDialog.Create(Self);
  try
    oDialogo.ForceFileSystem := True;
    oDialogo.Filter := 'Excel (*.xlsx)|*.xlsx';
    oDialogo.Options := oDialogo.Options + [ofFileMustExist];
    if oDialogo.Execute(Handle) then
    begin
      FConfig.Plantilla := TFile.ReadAllBytes(oDialogo.FileName);
      FConfig.NombrePlantilla := ExtractFileName(oDialogo.FileName);
      MostrarPlantilla;
    end;
  finally
    oDialogo.Free;
  end;
end;

procedure TfrmPersonalizarExcel.DisenarPlantilla(Sender: TObject);
var
  oVisor: TfrmMtoPreviewExcel;
  oFlujo: TBytesStream;
begin
  oVisor := TfrmMtoPreviewExcel.Create(Self);
  try
    oVisor.PopupParent := Self;
    oVisor.Caption := TextoConsultoria('Plantilla Excel');
    oVisor.btnGuardar.OnClick := nil;
    oVisor.btnGuardar.ModalResult := mrOk;
    oVisor.btnGuardar.Caption := TextoConsultoria('Usar esta plantilla');
    if Length(FConfig.Plantilla) = 0 then
    begin
      oVisor.dxSpreadSheet1.ClearAll;
      oVisor.dxSpreadSheet1.AddSheet('Resumen', TdxSpreadSheetTableView);
    end
    else
    begin
      oFlujo := TBytesStream.Create(FConfig.Plantilla);
      try
        oVisor.dxSpreadSheet1.LoadFromStream(oFlujo);
      finally
        oFlujo.Free;
      end;
    end;
    if oVisor.ShowModal = mrOk then
    begin
      oFlujo := TBytesStream.Create;
      try
        oVisor.dxSpreadSheet1.SaveToStream(oFlujo);
        FConfig.Plantilla := Copy(oFlujo.Bytes, 0, oFlujo.Size);
        if FConfig.NombrePlantilla = '' then
          FConfig.NombrePlantilla := TextoConsultoria('Diseño propio');
        MostrarPlantilla;
      finally
        oFlujo.Free;
      end;
    end;
  finally
    oVisor.Free;
  end;
end;

procedure TfrmPersonalizarExcel.QuitarPlantilla(Sender: TObject);
begin
  FConfig.Plantilla := nil;
  FConfig.NombrePlantilla := '';
  MostrarPlantilla;
end;

procedure TfrmPersonalizarExcel.RecogerConfiguracion;
var
  oCampo: TCampoDisenoExcel;
begin
  ActualizarMarcasCampos;
  FConfig.Campos := nil;
  for oCampo in FCatalogo do
    if oCampo.Marcado then
      FConfig.Campos := FConfig.Campos + [oCampo.Clave];
  FConfig.ConservarOriginal := FConservarOriginal.Checked;
  FConfig.AlGenerar := FAlGenerar.Lines.Text;
  FConfig.Macro := FMacro.Lines.Text;
end;

procedure TfrmPersonalizarExcel.AplicarClick(Sender: TObject);
begin
  LimpiarError;
  RecogerConfiguracion;
  try
    if FAlAplicar(FConfig) then
      ModalResult := mrOk;
  except
    on E: Exception do
      MostrarError(E);
  end;
end;

procedure TfrmPersonalizarExcel.ProbarClick(Sender: TObject);
var
  oModo: TModoExcelPersonalizado;
begin
  LimpiarError;
  RecogerConfiguracion;
  oModo := mepProbar;
  if FPestanasDiseno.ActivePage = FPestanaMacro then
    oModo := mepProbarMacro;
  try
    GenerarExcelPersonalizado(FVistaPrevia, FOriginal, FFuentes,
      FConfig, nil, oModo);
    FEstado.Caption := TextoConsultoria(
      'Vista previa actualizada. Los cambios siguen sin guardar.');
  except
    on E: Exception do
      MostrarError(E);
  end;
end;

procedure TfrmPersonalizarExcel.TeclaDiseno(Sender: TObject; var ATecla: Word;
  AModificadores: TShiftState);
begin
  if (ATecla = VK_F9) and (AModificadores = []) then
  begin
    ATecla := 0;
    ProbarClick(Sender);
  end;
end;

procedure TfrmPersonalizarExcel.LimpiarError;
begin
  FLineaError := 0;
  if Assigned(FEditorError) then
    FEditorError.Invalidate;
  FEditorError := nil;
  FEstado.Hint := '';
  FEstado.Caption := '';
  FEstado.Style.TextColor := clWindowText;
end;

procedure TfrmPersonalizarExcel.MostrarError(AError: Exception);
var
  oError: EErrorPascalExcel;
  oPestana: TcxTabSheet;
  iColumna: Integer;
begin
  FEstado.Style.TextColor := clMaroon;
  FEstado.Caption := AError.Message;
  if AError is EErrorPascalExcel then
  begin
    oError := EErrorPascalExcel(AError);
    if oError.Tipo = tseMacro then
    begin
      FEditorError := FMacro;
      oPestana := FPestanaMacro;
    end
    else
    begin
      FEditorError := FAlGenerar;
      oPestana := FPestanaGenerar;
    end;
    FPestanasDiseno.ActivePage := oPestana;
    if (oError.Linea > 0) and (FEditorError.Lines.Count > 0) then
    begin
      FLineaError := Min(oError.Linea, FEditorError.Lines.Count);
      iColumna := EnsureRange(oError.Columna, 1,
        Length(FEditorError.Lines[FLineaError - 1]) + 1);
      FEditorError.CaretXY := BufferCoord(iColumna, FLineaError);
      FEditorError.EnsureCursorPosVisible;
      FEditorError.Invalidate;
      FEstado.Caption := Format(TextoConsultoria('%s, línea %d: %s'),
        [oPestana.Caption, oError.Linea, AError.Message]);
    end;
    if FEditorError.CanFocus then
      FEditorError.SetFocus;
  end;
  FEstado.Hint := FEstado.Caption;
end;

procedure TfrmPersonalizarExcel.ColorearError(Sender: TObject; ALinea: Integer;
  var AEspecial: Boolean; var ATexto, AFondo: TColor);
begin
  if (Sender = FEditorError) and (ALinea = FLineaError) then
  begin
    AEspecial := True;
    ATexto := clBlack;
    AFondo := RGB(255, 215, 215);
  end;
end;

procedure TfrmPersonalizarExcel.AyudaClick(Sender: TObject);
begin
  AbrirAyudaConsultoria(Handle, Self, 'personalizar-excel');
end;

procedure EditarPersonalizacionExcel(AOwner: TComponent;
  AOriginal: TStream; AActual: TdxSpreadSheet;
  const AFuentes: TFuentesExcelPersonalizado;
  const AConfig: TPersonalizacionExcel;
  AAlAplicar: TAplicarPersonalizacionExcel);
var
  oVentana: TfrmPersonalizarExcel;
begin
  oVentana := TfrmPersonalizarExcel.CreateNew(AOwner);
  try
    oVentana.FAlAplicar := AAlAplicar;
    oVentana.Preparar(AOriginal, AActual, AFuentes, AConfig);
    oVentana.ShowModal;
  finally
    oVentana.Free;
  end;
end;

end.
