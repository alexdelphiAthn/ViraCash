unit inMtoPersonalizarExcel;

interface

uses
  System.Classes, Vcl.Forms, Vcl.Controls, dxSpreadSheet,
  dxSpreadSheetFormulaBar,
  inLibPersonalizarExcel;

type
  TAplicarPersonalizacionExcel = function(
    const AConfig: TPersonalizacionExcel): Boolean of object;

function AgregarBarraConsultaExcel(ALibro: TdxSpreadSheet):
  TdxSpreadSheetFormulaBar;

procedure EditarPersonalizacionExcel(AOwner: TComponent;
  AOriginal: TStream;
  const AFuentes: TFuentesExcelPersonalizado;
  const AConfig: TPersonalizacionExcel;
  AAlAplicar: TAplicarPersonalizacionExcel;
  const AScriptBase: string = '';
  const ABuscador: TBuscadorEnlaceExcel = nil);

implementation

uses
  Winapi.Windows, Winapi.D2D1, System.SysUtils, System.Math, System.StrUtils,
  System.Generics.Collections, System.RegularExpressions,
  Vcl.ExtCtrls, Vcl.Graphics,
  cxButtons, cxLabel, cxPC, cxEdit, cxButtonEdit, cxListBox, cxCheckListBox,
  cxLookAndFeelPainters, cxCheckBox,
  SynEdit, SynEditTypes, SynEditHighlighter, SynHighlighterPas,
  SynCompletionProposal, SynEditMiscClasses, SynDWrite, atPascal,
  dxSpreadSheetCore, dxSpreadSheetFunctions, cxDropDownEdit, cxTextEdit,
  dxSpreadSheetFormulasHelpers, dxSpreadSheetInsertFunctionDialog,
  inLibTraducciones, inLibTraduccionesIntf,
  inLibHojaCalculoDevEx, inLibColeccionesScripter,
  inLibVariablesScripter,
  inMtoFrmBase, inLibEditorCodigoSkin, inLibInformeTabular,
  inLibIdiomaConsultoria, inLibAyudaConsultoria;

type
  TAccesoCatalogoExcel = class(TdxSpreadSheetInsertFunctionDialogForm);

  TBarraConsultaExcel = class(TdxSpreadSheetFormulaBar)
  private
    FResumen: TcxLabel;
    FAutosuma: TcxButton;
    FTextoResumen: string;
    FCatalogo: TdxSpreadSheetInsertFunctionDialogForm;
    procedure MostrarFuncion(Sender: TObject);
    procedure TeclaFuncion(Sender: TObject; var ATecla: Word;
      AEstado: TShiftState);
    procedure FiltrarFunciones(Sender: TObject);
    procedure PrepararCatalogo;
    procedure AutosumaClick(Sender: TObject);
    function SoloLectura: Boolean;
  protected
    procedure UpdateEditValue; override;
    procedure UpdateInnerControlsState; override;
    procedure HandlerFocusChanged(Sender: TObject); override;
    procedure DoExecuteInsertFunctionDialog; override;
  public
    procedure Preparar(ALibro: TdxSpreadSheet);
  end;

  TfrmPersonalizarExcel = class(TfrmBase, IEditoresEstiloPascal)
  private
    FColumnas: TcxCheckListBox;
    FOpciones: TArray<TOpcionColumnaExcel>;
    FPatronColumna: TRegEx;
    FCampos: TcxListBox;
    FBusquedaCampos: TcxButtonEdit;
    FReferenciasCampos: TStringList;
    FAlGenerar: TSynEdit;
    FMotorSugerencias: TatPascalScripter;
    FFirmasExcel, FNombresExcel: TStringList;
    FPestanasDiseno: TcxPageControl;
    FPestanaGenerar: TcxTabSheet;
    FBarraPrincipal: TPanel;
    FBarraDepuracion: TPanel;
    FPrevisualizarDepuracion: TcxButton;
    FLibroDepuracion: TdxSpreadSheet;
    FVariables: TVentanaVariablesScripter;
    FMotorDepuracion: TatPascalScripter;
    FPuntos: TList<Integer>;
    FDetenido: Boolean;
    FLineaEjecucion: Integer;
    FUltimaLinea: Integer;
    FOriginal: TStream;
    FFuentes: TFuentesExcelPersonalizado;
    FEstado: TcxLabel;
    FLineaError: Integer;
    FConfig: TPersonalizacionExcel;
    FDetalleGenerico: Boolean;
    FBuscador: TBuscadorEnlaceExcel;
    FAlAplicar: TAplicarPersonalizacionExcel;
    procedure AplicarClick(Sender: TObject);
    procedure AyudaClick(Sender: TObject);
    procedure IrAlDetalleClick(Sender: TObject);
    procedure IrASeccion(Sender: TObject);
    procedure ProbarClick(Sender: TObject);
    procedure OriginalClick(Sender: TObject);
    procedure MostrarLibro(const ATitulo: string;
      ACargar: TProc<TdxSpreadSheet>);
    procedure GenerarVistaPrevia(ADepurar: Boolean);
    procedure DepurarClick(Sender: TObject);
    procedure ConfigurarDepuracion(AMotor: TatPascalScripter;
      ALibro: TdxSpreadSheet);
    procedure PrevisualizarDepuracionClick(Sender: TObject);
    procedure AtenderPausa(Sender: TObject);
    procedure RevisarPunto(Sender: TObject);
    procedure MostrarPausa(Sender: TObject);
    procedure AccionDepuracion(Sender: TObject);
    procedure DepurarTecla(ATecla: Word);
    procedure AlternarPunto(ALinea: Integer);
    procedure PulsarMargen(Sender: TObject; ABoton: TMouseButton;
      AX, AY, ALinea: Integer; AMarca: TSynEditMark);
    procedure EditarCodigo(Sender: TObject);
    procedure CompletarExcel(ATipo: SynCompletionType; Sender: TObject;
      var ATexto: string; var AX, AY: Integer; var AMostrar: Boolean);
    procedure ConsultarCierre(Sender: TObject; var APuedeCerrar: Boolean);
    procedure TeclaDiseno(Sender: TObject; var ATecla: Word;
      AModificadores: TShiftState);
    procedure LimpiarError;
    procedure MostrarError(AError: Exception);
    procedure PintarMargenDepuracion(ADestino: ID2D1RenderTarget;
      ARect: TRect; const APrimeraFila, AUltimaFila: Integer;
      var APintarPredeterminado: Boolean);
    procedure ColorearError(Sender: TObject; ALinea: Integer;
      var AEspecial: Boolean; var ATexto, AFondo: TColor);
    procedure MostrarColumnas;
    procedure CambiarColumna(Sender: TObject; AIndex: Integer;
      APrevState, ANewState: TcxCheckBoxState);
    procedure PrepararCampos(APestana: TcxTabSheet);
    procedure PrepararReferencia(APestana: TcxTabSheet);
    procedure InsertarReferencia(Sender: TObject);
    procedure InsertarEnCodigo(const ATexto: string);
    procedure FiltrarCampos(Sender: TObject);
    procedure LimpiarBusquedaCampos(Sender: TObject; AButtonIndex: Integer);
    procedure MostrarCampos;
    procedure InsertarCampo(Sender: TObject);
    procedure RecogerConfiguracion;
  public
    destructor Destroy; override;
    procedure Preparar(AOriginal: TStream;
      const AFuentes: TFuentesExcelPersonalizado;
      const AConfig: TPersonalizacionExcel; const AScriptBase: string);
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

function AgregarEditor(AOwner: TComponent; APadre: TWinControl;
  const ACodigo: string): TSynEdit;
begin
  Result := TSynEdit.Create(AOwner);
  Result.Parent := APadre;
  Result.Align := alClient;
  Result.Font.Name := 'Consolas';
  Result.Font.Size := 14;
  Result.Gutter.Font.Name := 'Consolas';
  Result.Gutter.Font.Size := 11;
  Result.Gutter.ShowLineNumbers := True;
  Result.Gutter.AutoSize := True;
  Result.Highlighter := TSynPasSyn.Create(Result);
  Result.Lines.Text := ACodigo;
end;

function AgregarBarraConsultaExcel(ALibro: TdxSpreadSheet):
  TdxSpreadSheetFormulaBar;
var
  oBarra: TBarraConsultaExcel;
begin
  oBarra := TBarraConsultaExcel.Create(ALibro.Parent);
  oBarra.Preparar(ALibro);
  Result := oBarra;
end;

procedure TBarraConsultaExcel.Preparar(ALibro: TdxSpreadSheet);
var
  oPanel: TPanel;

  function CrearBoton(const ATitulo: string; AAncho: Integer;
    AAccion: TNotifyEvent): TcxButton;
  begin
    Result := TcxButton.Create(oPanel);
    Result.Parent := oPanel;
    Result.Left := oPanel.Width;
    Result.Align := alLeft;
    Result.AlignWithMargins := True;
    Result.Width := oPanel.ScaleValue(AAncho);
    Result.Caption := ATitulo;
    Result.OnClick := AAccion;
  end;

begin
  Parent := ALibro.Parent;
  oPanel := TPanel.Create(Self);
  oPanel.Parent := Parent;
  oPanel.BevelOuter := bvNone;
  oPanel.Height := oPanel.ScaleValue(38);
  oPanel.Top := Parent.ClientHeight;
  oPanel.Align := alTop;
  FAutosuma := CrearBoton('Σ  ' + TextoConsultoria('Autosuma'), 128,
    AutosumaClick);
  FAutosuma.Hint := TextoConsultoria('Sumar toda la columna activa');
  FAutosuma.ShowHint := True;
  FResumen := TcxLabel.Create(oPanel);
  FResumen.Parent := oPanel;
  FResumen.AutoSize := False;
  FResumen.Align := alClient;
  FResumen.AlignWithMargins := True;
  FResumen.Properties.Alignment.Vert := taVCenter;
  FResumen.Properties.ShowAccelChar := False;
  FResumen.ShowHint := True;
  FTextoResumen := TextoConsultoria(
    'Suma: %s     Promedio: %s     Números: %d');
  Top := Parent.ClientHeight;
  Align := alTop;
  SpreadSheet := ALibro;
  ButtonBox.Properties.Buttons[2].Hint := TextoConsultoria(
    'Insertar función');
end;

procedure TBarraConsultaExcel.UpdateEditValue;
const
  Formato = '#,##0.00####';
var
  rDatos: TResumenCeldasExcel;
  sPromedio: string;
begin
  inherited;
  if Assigned(FResumen) and not (csDestroying in ComponentState) then
  begin
    FAutosuma.Enabled := Assigned(ActiveSheet) and not IsContainerFocused;
    rDatos := Default(TResumenCeldasExcel);
    if FAutosuma.Enabled then
      rDatos := ResumenSeleccionExcel(ActiveSheet);
    sPromedio := '—';
    if rDatos.Numeros > 0 then
      sPromedio := FormatFloat(Formato, rDatos.Suma / rDatos.Numeros);
    FResumen.Caption := Format(FTextoResumen, [
      FormatFloat(Formato, rDatos.Suma), sPromedio, rDatos.Numeros]);
    FResumen.Hint := FResumen.Caption;
  end;
end;

function TBarraConsultaExcel.SoloLectura: Boolean;
begin
  Result := not Assigned(ActiveSheet) or
    not SpreadSheet.OptionsBehavior.Editing or
    ActiveSheet.OptionsProtection.Protected;
end;

procedure TBarraConsultaExcel.UpdateInnerControlsState;
begin
  inherited;
  NameBox.Properties.ReadOnly := SoloLectura;
  if SoloLectura then
    FormulaEdit.Properties.ReadOnly := True;
end;

procedure TBarraConsultaExcel.HandlerFocusChanged(Sender: TObject);
begin
  // Permitir seleccionar y copiar la fórmula sin abrir el editor de celda.
  if (Sender <> FormulaEdit) or not SoloLectura then
    inherited;
end;

procedure TBarraConsultaExcel.MostrarFuncion(Sender: TObject);
var
  oFuncion: TdxSpreadSheetFunctionInfo;
  rTexto: TTextoFuncionExcel;
  sFirma: string;
begin
  oFuncion := FCatalogo.lbFunctions.ItemObject as TdxSpreadSheetFunctionInfo;
  if Assigned(oFuncion) then
  begin
    rTexto := TextoFuncionExcel(oFuncion.Name);
    sFirma := oFuncion.ToString;
    sFirma := rTexto.Nombre + Copy(sFirma, Length(oFuncion.Name) + 1);
    sFirma := ReplaceText(sFirma, 'value', 'valor');
    sFirma := ReplaceText(sFirma, 'array', 'matriz');
    FCatalogo.lliFunctionDefinition.Caption := sFirma;
    FCatalogo.lliFunctionDescription.Caption := rTexto.Descripcion;
  end
  else
  begin
    FCatalogo.lliFunctionDefinition.Caption := '';
    FCatalogo.lliFunctionDescription.Caption := 'Sin resultados';
  end;
end;

procedure TBarraConsultaExcel.TeclaFuncion(Sender: TObject;
  var ATecla: Word; AEstado: TShiftState);
begin
  if FCatalogo.lbFunctions.Items.Count > 0 then
  begin
    FCatalogo.teSearchBoxKeyDown(Sender, ATecla, AEstado);
    if ATecla in [VK_UP, VK_DOWN] then
      MostrarFuncion(Sender);
  end;
end;

procedure TBarraConsultaExcel.FiltrarFunciones(Sender: TObject);
var
  oLista: TcxListBox;
  oFuncion, oExacta: TdxSpreadSheetFunctionInfo;
  eCategoria: TdxSpreadSheetFunctionType;
  i: Integer;
  rTexto: TTextoFuncionExcel;
  sFiltro: string;
begin
  oLista := FCatalogo.lbFunctions;
  sFiltro := Trim(FCatalogo.teSearchBox.Text);
  FCatalogo.teSearchBox.Properties.Buttons[0].Visible := sFiltro = '';
  FCatalogo.teSearchBox.Properties.Buttons[1].Visible := sFiltro <> '';
  eCategoria := TdxSpreadSheetFunctionType(FCatalogo.cbCategory.ItemObject);
  oExacta := nil;
  oLista.Items.BeginUpdate;
  try
    oLista.Clear;
    for i := 0 to dxSpreadSheetFunctionsRepository.Count - 1 do
    begin
      oFuncion := dxSpreadSheetFunctionsRepository.Items[i];
      if oFuncion.IsValid and ((eCategoria = ftCommon) or
        (oFuncion.TypeID = eCategoria)) then
      begin
        rTexto := TextoFuncionExcel(oFuncion.Name);
        if (sFiltro = '') or ContainsText(rTexto.Nombre, sFiltro) or
          ContainsText(oFuncion.Name, sFiltro) or
          ContainsText(rTexto.Descripcion, sFiltro) then
        begin
          if SameText(rTexto.Nombre, sFiltro) or
            (not Assigned(oExacta) and SameText(oFuncion.Name, sFiltro)) then
            oExacta := oFuncion;
          oLista.AddItem(rTexto.Nombre, oFuncion);
        end;
      end;
    end;
  finally
    oLista.Items.EndUpdate;
  end;
  FCatalogo.btnOk.Enabled := oLista.Items.Count > 0;
  if Assigned(oExacta) then
    oLista.ItemObject := oExacta
  else if FCatalogo.btnOk.Enabled then
    oLista.ItemIndex := 0;
  MostrarFuncion(nil);
end;

procedure TBarraConsultaExcel.PrepararCatalogo;
const
  Categorias: array[TdxSpreadSheetFunctionType] of string = (
    'Todas', 'Compatibilidad', 'Fecha y hora', 'Matemáticas', 'Financieras',
    'Información', 'Búsqueda y referencia', 'Lógicas', 'Estadísticas',
    'Texto', 'Cubo', 'Base de datos', 'Ingeniería');
var
  oIdioma: IServicioTraducciones;
  oItems: TStrings;
  i: Integer;
begin
  TAccesoCatalogoExcel(FCatalogo).Initialize(SpreadSheet);
  FCatalogo.Caption := TextoConsultoria('Insertar función');
  FCatalogo.btnCancel.Caption := TextoConsultoria('Cancelar');
  FCatalogo.btnOk.Caption := TextoConsultoria('Insertar');
  if SoloLectura or IsContainerFocused then
  begin
    FCatalogo.Caption := TextoConsultoria('Fórmulas');
    FCatalogo.dxLayoutItem1.Visible := False;
    FCatalogo.btnCancel.Caption := TextoConsultoria('Cerrar');
  end;
  oIdioma := ResolverServicioTraducciones(Self);
  if not Assigned(oIdioma) or SameText(oIdioma.Idioma, IDIOMA_ESPANOL) then
  begin
    FCatalogo.liCategory.Caption := 'Categoría';
    FCatalogo.liSearchBox.Caption := 'Buscar función';
    FCatalogo.teSearchBox.TextHint := 'SUMA, PROMEDIO, CONTAR…';
    oItems := FCatalogo.cbCategory.Properties.Items;
    for i := 0 to oItems.Count - 1 do
      oItems[i] := Categorias[TdxSpreadSheetFunctionType(oItems.Objects[i])];
    FCatalogo.cbCategory.ItemIndex := 0;
    FCatalogo.lbFunctions.Sorted := True;
    FCatalogo.lbFunctions.OnClick := MostrarFuncion;
    FCatalogo.cbCategory.Properties.OnChange := FiltrarFunciones;
    FCatalogo.teSearchBox.Properties.OnChange := FiltrarFunciones;
    FCatalogo.teSearchBox.OnKeyDown := TeclaFuncion;
    FiltrarFunciones(nil);
  end;
  FCatalogo.ActiveControl := FCatalogo.teSearchBox;
end;

procedure TBarraConsultaExcel.DoExecuteInsertFunctionDialog;
var
  oFuncion: TdxSpreadSheetFunctionInfo;
  bEditando: Boolean;
begin
  bEditando := IsEditing;
  FCatalogo := dxSpreadSheetInsertFunctionDialogClass.Create(
    GetParentForm(Self));
  try
    PrepararCatalogo;
    if (FCatalogo.ShowModal = mrOk) and not SoloLectura and
      not IsContainerFocused and Assigned(FCatalogo.lbFunctions.ItemObject)
    then
    begin
      oFuncion := TdxSpreadSheetFunctionInfo(FCatalogo.lbFunctions.ItemObject);
      FormulaEdit.SetFocus;
      // Empezar una fórmula en el editor sin concatenar el valor anterior.
      // Si ya se editaba una fórmula se conserva el punto de inserción.
      if not bEditando and (FormulaEdit.Text <> '') then
        FormulaEdit.Text := '';
      TdxModifyFormulasHelper.Insert(oFuncion.Name, FormulaEdit);
    end;
  finally
    FreeAndNil(FCatalogo);
  end;
end;

procedure TBarraConsultaExcel.AutosumaClick(Sender: TObject);
begin
  if Assigned(ActiveSheet) and not IsContainerFocused then
  begin
    SetFocusToSpreadSheet;
    if not ActiveSheet.IsEditing then
      AutosumaColumnaExcel(ActiveSheet);
  end;
end;

function AgregarVisor(APadre: TWinControl): TdxSpreadSheet;
begin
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
  const AFuentes: TFuentesExcelPersonalizado;
  const AConfig: TPersonalizacionExcel; const AScriptBase: string);
var
  oCampos, oReferencia: TcxTabSheet;
  oColumnas: TPanel;
  oSecciones: TcxComboBox;
  oSeparador: TSplitter;
  oPropuesta: TSynCompletionProposal;
  oBanda: TSynGutterBand;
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
  OnCloseQuery := ConsultarCierre;
  FPuntos := TList<Integer>.Create;

  FBarraPrincipal := TPanel.Create(Self);
  FBarraPrincipal.Parent := Self;
  FBarraPrincipal.Align := alTop;
  FBarraPrincipal.BevelOuter := bvNone;
  FBarraPrincipal.Height := 44;
  oBoton := AgregarBoton(FBarraPrincipal, 'Previsualizar', 8, 128);
  oBoton.OnClick := ProbarClick;
  oBoton.Hint := TextoConsultoria('Previsualizar') + ' (F9)';
  oBoton.ShowHint := True;
  AgregarBoton(FBarraPrincipal, 'Guardar', 144, 104).OnClick := AplicarClick;
  AgregarBoton(FBarraPrincipal, 'Ver Original', 256, 126).OnClick :=
    OriginalClick;
  AgregarBoton(FBarraPrincipal, 'Depurar', 390, 111).OnClick := DepurarClick;
  AgregarBoton(FBarraPrincipal, 'Ayuda', 509, 90).OnClick := AyudaClick;
  oBoton := AgregarBoton(FBarraPrincipal, 'Cerrar', 607, 95);
  oBoton.ModalResult := mrCancel;
  oBoton.Cancel := True;
  AgregarBoton(FBarraPrincipal, 'Ir al detalle', 710, 126).OnClick :=
    IrAlDetalleClick;

  FBarraDepuracion := TPanel.Create(Self);
  FBarraDepuracion.Parent := Self;
  FBarraDepuracion.Top := FBarraPrincipal.Height;
  FBarraDepuracion.Align := alTop;
  FBarraDepuracion.BevelOuter := bvNone;
  FBarraDepuracion.Height := 44;
  FBarraDepuracion.Visible := False;
  oBoton := AgregarBoton(FBarraDepuracion, 'Entrar (F7)', 8, 126);
  oBoton.Tag := VK_F7;
  oBoton.OnClick := AccionDepuracion;
  oBoton := AgregarBoton(FBarraDepuracion, 'Paso (F8)', 142, 126);
  oBoton.Tag := VK_F8;
  oBoton.OnClick := AccionDepuracion;
  oBoton := AgregarBoton(FBarraDepuracion, 'Continuar (F9)', 276, 150);
  oBoton.Tag := VK_F9;
  oBoton.OnClick := AccionDepuracion;
  oBoton := AgregarBoton(FBarraDepuracion, 'Detener', 434, 104);
  oBoton.Tag := VK_ESCAPE;
  oBoton.OnClick := AccionDepuracion;
  FPrevisualizarDepuracion := AgregarBoton(FBarraDepuracion,
    'Previsualizar', 546, 128);
  FPrevisualizarDepuracion.Enabled := False;
  FPrevisualizarDepuracion.OnClick := PrevisualizarDepuracionClick;

  FEstado := TcxLabel.Create(Self);
  FEstado.Parent := Self;
  FEstado.Align := alBottom;
  FEstado.AutoSize := False;
  FEstado.Height := 38;
  FEstado.ShowHint := True;
  FEstado.Properties.WordWrap := True;

  FDetalleGenerico := AScriptBase = '';
  FConfig.AlGenerar := CompletarScriptListado(FConfig.AlGenerar,
    AScriptBase, AFuentes);
  if (Trim(FConfig.AlGenerar) = '') and (Trim(FConfig.Macro) = '') then
  begin
    if not FConfig.Activa then
      FConfig.ConservarOriginal := True;
    if AScriptBase = '' then
      FConfig.AlGenerar := ComentarioFuentesExcel(AFuentes) + ScriptBaseExcel
    else
      FConfig.AlGenerar := AScriptBase + sLineBreak + sLineBreak +
        ComentarioFuentesExcel(AFuentes);
  end;

  FPestanasDiseno := TcxPageControl.Create(Self);
  FPestanasDiseno.Parent := Self;
  FPestanasDiseno.Align := alClient;
  FPestanaGenerar := AgregarPestana(FPestanasDiseno, 'Código');
  oCampos := AgregarPestana(FPestanasDiseno, 'Campos');
  oReferencia := AgregarPestana(FPestanasDiseno, 'Referencia Pascal');
  PrepararCampos(oCampos);

  FAlGenerar := AgregarEditor(Self, FPestanaGenerar, FConfig.AlGenerar);
  FVariables := TVentanaVariablesScripter.Crear(Self, Self, DepurarTecla);
  FAlGenerar.OnProcessCommand := FVariables.IntentarEditar;
  oBanda := FAlGenerar.Gutter.Bands.Add as TSynGutterBand;
  oBanda.Kind := gbkCustom;
  oBanda.Width := 26;
  oBanda.Visible := True;
  oBanda.Index := FAlGenerar.Gutter.Band[gbkLineNumbers].Index;
  oBanda.OnPaintLines := PintarMargenDepuracion;
  FAlGenerar.OnSpecialLineColors := ColorearError;
  FAlGenerar.OnGutterClick := PulsarMargen;
  FAlGenerar.OnChange := EditarCodigo;
  oPropuesta := TSynCompletionProposal.Create(FAlGenerar);
  oPropuesta.Options := [scoLimitToMatchedText, scoUseInsertList,
    scoUseBuiltInTimer, scoCompleteWithTab, scoCompleteWithEnter];
  oPropuesta.TriggerChars := '.';
  oPropuesta.TimerInterval := 200;
  oPropuesta.Width := ScaleValue(480);
  oPropuesta.OnExecute := CompletarExcel;
  FFirmasExcel := TStringList.Create;
  FNombresExcel := TStringList.Create;
  FMotorSugerencias := PrepararSugerenciasExcel(FAlGenerar,
    FFirmasExcel, FNombresExcel);
  oPropuesta.Editor := FAlGenerar;

  PrepararReferencia(oReferencia);
  if ContainsText(FConfig.AlGenerar, 'ColumnaInforme') then
    FOpciones := OpcionesColumnasExcel(AFuentes);
  if Length(FOpciones) > 0 then
  begin
    oColumnas := TPanel.Create(Self);
    oColumnas.Parent := FPestanaGenerar;
    oColumnas.Align := alLeft;
    oColumnas.BevelOuter := bvNone;
    oColumnas.Width := ScaleValue(320);
    oSeparador := TSplitter.Create(Self);
    oSeparador.Parent := FPestanaGenerar;
    oSeparador.Left := oColumnas.Width;
    oSeparador.Width := ScaleValue(6);
    oSeparador.MinSize := ScaleValue(160);
    AgregarNota(oColumnas, 'Columnas del informe. Cada casilla cambia el ' +
      'código. Pulsa F9 para previsualizar.');
    if FConfig.AlGenerar.Contains('procedure ElegirColumnas;') then
    begin
      oSecciones := TcxComboBox.Create(Self);
      oSecciones.Parent := oColumnas;
      oSecciones.Top := oColumnas.Height;
      oSecciones.Align := alTop;
      oSecciones.Properties.DropDownListStyle := lsFixedList;
      oSecciones.Properties.Items.Add(TextoConsultoria('Ir al código…'));
      oSecciones.Properties.Items.Add(TextoConsultoria('Columnas y fotos'));
      oSecciones.Properties.Items.Add(TextoConsultoria('Cabecera y filtros'));
      oSecciones.Properties.Items.Add(TextoConsultoria('Títulos de columna'));
      oSecciones.Properties.Items.Add(TextoConsultoria('Formato de campos'));
      oSecciones.Properties.Items.Add(
        TextoConsultoria('Recorrido del detalle'));
      oSecciones.Properties.Items.Add(TextoConsultoria('Impuestos'));
      oSecciones.Properties.Items.Add(TextoConsultoria('Subtotales'));
      oSecciones.Properties.Items.Add(TextoConsultoria('Totales'));
      oSecciones.Properties.Items.Add(TextoConsultoria('Valores y fórmulas'));
      oSecciones.ItemIndex := 0;
      oSecciones.Properties.OnChange := IrASeccion;
    end;
    // Solo se editan llamadas sencillas con valores literales. Si el
    // usuario pasa expresiones, el script conserva el control.
    FPatronColumna := TRegEx.Create(
      '^\s*Excel\s*\.\s*ColumnaInforme\s*\(\s*(''(?:[^'']|'''')*'')\s*,' +
      '\s*(''(?:[^'']|'''')*'')\s*,\s*(True|False)\s*\)\s*;',
      [roIgnoreCase]);
    FColumnas := TcxCheckListBox.Create(Self);
    FColumnas.Parent := oColumnas;
    FColumnas.Align := alClient;
    FColumnas.ScrollWidth := ScaleValue(520);
    FColumnas.EditValueFormat := cvfIndices;
    FColumnas.IntegralHeight := False;
    FColumnas.AllowGrayed := False;
    MostrarColumnas;
  end;
  FPestanasDiseno.ActivePage := FPestanaGenerar;
  ActiveControl := FAlGenerar;
end;

destructor TfrmPersonalizarExcel.Destroy;
begin
  FFirmasExcel.Free;
  FNombresExcel.Free;
  FPuntos.Free;
  FReferenciasCampos.Free;
  inherited;
end;

procedure TfrmPersonalizarExcel.CompletarExcel(ATipo: SynCompletionType;
  Sender: TObject; var ATexto: string; var AX, AY: Integer;
  var AMostrar: Boolean);
var
  oPropuesta: TSynCompletionProposal;
  iPunto, iInicio, iTipo, iInicioToken, iPosicion: Integer;
  sLinea, sToken, sCodigo: string;
  oAtributo: TSynHighlighterAttributes;
begin
  AMostrar := False;
  oPropuesta := TSynCompletionProposal(Sender);
  iPunto := FAlGenerar.CaretX - Length(ATexto) - 1;
  sLinea := FAlGenerar.LineText;
  if not FAlGenerar.ReadOnly and (iPunto > 1) and
    (iPunto <= Length(sLinea)) and (sLinea[iPunto] = '.') and
    FAlGenerar.GetHighlighterAttriAtRowColEx(
      BufferCoord(iPunto, FAlGenerar.CaretY), sToken, iTipo, iInicioToken,
      oAtributo) and (sToken = '.') and
    (oAtributo = TSynPasSyn(FAlGenerar.Highlighter).SymbolAttri) then
  begin
    iInicio := iPunto - Length(ObjetoExcelPascal);
    if (iInicio > 0) and FAlGenerar.GetHighlighterAttriAtRowColEx(
      BufferCoord(iInicio, FAlGenerar.CaretY), sToken, iTipo, iInicioToken,
      oAtributo) and SameText(sToken, ObjetoExcelPascal) then
    begin
      oPropuesta.ItemList.Assign(FFirmasExcel);
      oPropuesta.InsertList.Assign(FNombresExcel);
    end
    else
    begin
      // SynEdit filtra por el prefijo escrito al pulsar Ctrl+Espacio.
      sCodigo := FAlGenerar.Lines.Text;
      iPosicion := FAlGenerar.RowColToCharIndex(
        BufferCoord(iPunto + 1, FAlGenerar.CaretY)) + 1;
      Delete(sCodigo, iPosicion, Length(ATexto));
      CargarSugerenciasScripter(FMotorSugerencias.CurrentScript, sCodigo,
        iPosicion, oPropuesta.ItemList, oPropuesta.InsertList);
    end;
    AMostrar := oPropuesta.ItemList.Count > 0;
  end;
end;

procedure TfrmPersonalizarExcel.PrepararReferencia(APestana: TcxTabSheet);
const
  MargenTexto = 8;
  Ejemplos: array[0..33] of record
    Codigo: string;
    Descripcion: string;
  end = (
    (Codigo: 'begin' + sLineBreak +
       '  Excel.NuevaHoja(''Prueba'');' + sLineBreak +
       '  Excel.EscribirEn(''B2'', 2);' + sLineBreak +
       '  Excel.EscribirEn(''C2'', 15);' + sLineBreak +
       '  Excel.FormulaEn(''D2'', ''=B2*C2'');' + sLineBreak +
       'end.';
     Descripcion: 'Selecciona todo en Código antes de insertar este ejemplo. ' +
       'Al pulsar Previsualizar, D2 de la hoja Prueba dará 30.'),
    (Codigo: 'Excel.ColumnaInforme(''Ventas'', ''FOTO'', False);';
     Descripcion: 'Oculta la foto de Ventas. En un listado, usa el nombre ' +
       'de la hoja y del campo. True añade el campo si no estaba incluido.'),
    (Codigo: 'Excel.UsarHoja(''Datos'');';
     Descripcion: 'Activa la hoja Datos para las instrucciones siguientes.'),
    (Codigo: 'Excel.NuevaHoja(''Resumen'');';
     Descripcion: 'Crea la hoja Resumen o la activa si ya existe.'),
    (Codigo: 'Excel.UltimaFila;';
     Descripcion: 'Devuelve el número de la última fila usada.'),
    (Codigo: 'Excel.UltimaColumna;';
     Descripcion: 'Devuelve el número de la última columna usada. A vale 1.'),
    (Codigo: 'Excel.LeerEn(''B14'');';
     Descripcion: 'Lee el valor de B14 en la hoja activa.'),
    (Codigo: 'Excel.EscribirEn(Coordenadas(''B14''), 2);';
     Descripcion: 'Escribe el número 2 en B14.'),
    (Codigo: 'Excel.NumeroRegistrosOrigen(''Lineas'');';
     Descripcion: 'Devuelve cuántos registros hay en la fuente Lineas. ' +
       'Úsalo como límite del bucle.'),
    (Codigo: 'Excel.CampoOrigen(''Lineas'', ''CANTIDAD_FACLIN'', 1);';
     Descripcion: 'Devuelve la cantidad del primer registro de la fuente Lineas.'),
    (Codigo: 'Excel.TextoCampoOrigen(''Factura'', ''NUMERO_FAC'', 1);';
     Descripcion: 'Lee el número de factura como texto y conserva los ceros iniciales.'),
    (Codigo: 'Excel.BuscarEn(''fza_proveedores'', ''CODIGO_PRV_PRV'',' +
       sLineBreak + '  Codigo, ''RAZON_SOCIAL_PRV'');';
     Descripcion: 'Lee un campo de una tabla o vista buscando por clave. ' +
       'Devuelve Null si no hay coincidencia.'),
    (Codigo: 'Excel.EscribirValor(Fila, 14, Excel.BuscarEnFiltrado(' +
       sLineBreak + '  ''vi_articulos_proveedores'', ''CODIGO_ART_ART'',' +
       sLineBreak + '  Excel.TextoCampoOrigen(''Lineas'',' +
       ' ''CODIGO_ART_INVLIN'', Registro),' + sLineBreak +
       '  ''RAZON_SOCIAL_PRV'', ''ESPROVEEDORPRINCIPAL'', ''S''));';
     Descripcion: 'En el detalle de inventario, escribe en N el proveedor ' +
       'principal del artículo de la fila.'),
    (Codigo: 'Proveedor := Excel.EnlazarRegistro(' + sLineBreak +
       '  ''fza_proveedores'', ''CODIGO_PRV_PRV'', Codigo);';
     Descripcion: 'Enlaza un registro por su clave. Declara Proveedor como ' +
       'Variant y usa CampoEnlazado para leer sus campos.'),
    (Codigo: 'Excel.EscribirValor(Fila, 14,' + sLineBreak +
       '  Excel.CampoEnlazado(Proveedor, ''RAZON_SOCIAL_PRV''));';
     Descripcion: 'Lee un campo de un registro ya enlazado sin hacer otra ' +
       'consulta. Devuelve Null si no hubo coincidencia.'),
    (Codigo: 'Proveedor := Excel.EnlazarRegistroFiltrado(' + sLineBreak +
       '  ''vi_articulos_proveedores'', ''CODIGO_ART_ART'',' + sLineBreak +
       '  Excel.TextoCampoOrigen(''Lineas'', ''CODIGO_ART_INVLIN'', Registro),' +
       sLineBreak + '  ''ESPROVEEDORPRINCIPAL'', ''S'');' + sLineBreak +
       'Excel.EscribirValor(Fila, 16,' + sLineBreak +
       '  Excel.CampoEnlazado(Proveedor, ''CODIGO_PRV_PRV''));' + sLineBreak +
       'Excel.EscribirValor(Fila, 14,' + sLineBreak +
       '  Excel.CampoEnlazado(Proveedor, ''RAZON_SOCIAL_PRV''));';
     Descripcion: 'Declara Proveedor como Variant en EscribirArticulo. ' +
       'Enlaza una vez y lee el código y el nombre del mismo proveedor. ' +
       'Usa EnlazarRegistro si basta con la clave.'),
    (Codigo: 'Excel.EscribirValor(Fila, 15, Excel.BuscarEn(' +
       sLineBreak + '  ''vi_articulos'', ''CODIGO_ART_ART'',' +
       sLineBreak + '  Excel.TextoCampoOrigen(''Lineas'',' +
       ' ''CODIGO_ART_INVLIN'', Registro),' + sLineBreak +
       '  ''DESCRIPCION_FAM''));';
     Descripcion: 'En el detalle de inventario, escribe en O la familia ' +
       'del artículo de la fila.'),
    (Codigo: 'Excel.FormulaEn(''E14'', ''=B14*C14'');';
     Descripcion: 'Pone en E14 una fórmula que multiplica B14 por C14.'),
    (Codigo: 'Excel.FormatoEn(''E14'', ''#,##0.00" €"'');';
     Descripcion: 'Muestra E14 en euros con dos decimales y conserva su valor.'),
    (Codigo: 'Excel.NegritaEn(''A2'', True);';
     Descripcion: 'Aplica negrita a A2. Usa False para quitarla.'),
    (Codigo: 'Excel.TamanoFuenteEn(''A2'', 18);';
     Descripcion: 'Fija el tamaño de letra de A2 en 18 puntos.'),
    (Codigo: 'Excel.ColorTextoEn(''E14'', clRed);';
     Descripcion: 'Pone en rojo el texto de E14. También admite $000000FF.'),
    (Codigo: 'Excel.FondoEn(''A2'', clBlue);';
     Descripcion: 'Pone el fondo de A2 en azul. También admite $00FF0000.'),
    (Codigo: 'Excel.AlinearEn(''E14'', ''derecha'');';
     Descripcion: 'Alinea E14 a la derecha y centra el contenido en vertical.'),
    (Codigo: 'Excel.AlinearHorizontalEn(''A2'', ''centro'');';
     Descripcion: 'Centra A2 en horizontal y conserva su alineación vertical.'),
    (Codigo: 'Excel.AjustarTextoEn(''A14'', True);';
     Descripcion: 'Permite que el texto de A14 ocupe varias líneas dentro de la celda.'),
    (Codigo: 'Excel.BordeInferiorEn(''A12'', 6);';
     Descripcion: 'Aplica un borde inferior fino a A12. El 6 indica el estilo.'),
    (Codigo: 'Excel.CombinarEn(''A6'', 1, 3);';
     Descripcion: 'Combina una fila y tres columnas desde A6, es decir, A6:C6.'),
    (Codigo: 'Excel.AnchoColumna(''A'', 280);';
     Descripcion: 'Fija el ancho de la columna A en 280 píxeles.'),
    (Codigo: 'Excel.ColumnaVisibleEn(''F'', False);';
     Descripcion: 'Oculta la columna F. Usa True para mostrarla.'),
    (Codigo: 'Excel.Alto(2, 30);';
     Descripcion: 'Fija la altura de la fila 2 en 30 píxeles.'),
    (Codigo: 'Excel.InsertarImagenEn(''A2'', ''imagen.png'', 120, 80);';
     Descripcion: 'Inserta una imagen desde un archivo, anclada en A2.'),
    (Codigo: 'Excel.IncluirFoto300(''A1'', ''B2'');';
     Descripcion: 'Ajusta la foto de 300 px del artículo al rango indicado.'),
    (Codigo: 'Excel.IncluirFoto300De(''Lineas'', 2, ''A1'', ''B2'');';
     Descripcion: 'Ajusta la foto del artículo del registro indicado.'));
var
  oLista: TScrollBox;
  oFila: TPanel;
  oBoton: TcxButton;
  oCodigo, oDescripcion: TcxLabel;
  oLienzo: TControlCanvas;
  oLineas: TStringList;
  i, iAltoCodigo, iAltoDescripcion, iTop: Integer;
begin
  oLista := TScrollBox.Create(Self);
  oLista.Parent := APestana;
  oLista.Align := alClient;
  oLista.BorderStyle := bsNone;
  oLienzo := TControlCanvas.Create;
  oLineas := TStringList.Create;
  oLista.DisableAlign;
  try
    oLienzo.Control := oLista;
    iTop := 0;
    for i := Low(Ejemplos) to High(Ejemplos) do
    begin
      oFila := TPanel.Create(oLista);
      oFila.Parent := oLista;
      oFila.Top := iTop;
      oFila.Align := alTop;
      oFila.BevelOuter := bvNone;
      oBoton := AgregarBoton(oFila, 'Insertar', 8, 92);
      oBoton.Top := 13;
      oBoton.Height := 28;
      oBoton.Hint := Ejemplos[i].Codigo;
      oBoton.OnClick := InsertarReferencia;
      oCodigo := TcxLabel.Create(oFila);
      oCodigo.Parent := oFila;
      oCodigo.AutoSize := False;
      oCodigo.Properties.WordWrap := True;
      oCodigo.Style.Font.Name := 'Consolas';
      oCodigo.Style.Font.Size := 11;
      oCodigo.Caption := Ejemplos[i].Codigo;
      oLienzo.Font.Assign(oCodigo.Style.Font);
      oLineas.Text := oCodigo.Caption;
      iAltoCodigo := oLineas.Count * (oLienzo.TextHeight('Ag') + 2) +
        MargenTexto;
      oCodigo.SetBounds(116, 5, Max(1, oFila.ClientWidth - 128), iAltoCodigo);
      oCodigo.Anchors := [akLeft, akTop, akRight];
      oDescripcion := TcxLabel.Create(oFila);
      oDescripcion.Parent := oFila;
      oDescripcion.AutoSize := False;
      oDescripcion.Properties.WordWrap := True;
      oDescripcion.Caption := TextoConsultoria(Ejemplos[i].Descripcion);
      oLienzo.Font.Assign(oDescripcion.Style.Font);
      iAltoDescripcion := 2 * oLienzo.TextHeight('Ag') + MargenTexto;
      oDescripcion.SetBounds(116, oCodigo.Top + oCodigo.Height,
        Max(1, oFila.ClientWidth - 128), iAltoDescripcion);
      oDescripcion.Anchors := [akLeft, akTop, akRight];
      oFila.Height := oDescripcion.Top + oDescripcion.Height;
      Inc(iTop, oFila.Height);
    end;
  finally
    oLista.EnableAlign;
    oLineas.Free;
    oLienzo.Free;
  end;
end;

procedure TfrmPersonalizarExcel.InsertarReferencia(Sender: TObject);
begin
  InsertarEnCodigo(TcxButton(Sender).Hint);
end;

procedure TfrmPersonalizarExcel.InsertarEnCodigo(const ATexto: string);
begin
  if not FAlGenerar.ReadOnly then
  begin
    FPestanasDiseno.ActivePage := FPestanaGenerar;
    FAlGenerar.SelText := ATexto;
    FAlGenerar.SetFocus;
    FAlGenerar.EnsureCursorPosVisible;
  end;
end;

procedure TfrmPersonalizarExcel.MostrarColumnas;
var
  oOpcion: TOpcionColumnaExcel;
  oItem: TcxCheckListBoxItem;
  oLineas: TDictionary<string, Integer>;
  i, iLinea: Integer;
  oLlamada: TMatch;
  sClave: string;
begin
  oLineas := TDictionary<string, Integer>.Create;
  FColumnas.OnClickCheck := nil;
  FColumnas.Items.BeginUpdate;
  try
    for i := 0 to FAlGenerar.Lines.Count - 1 do
    begin
      oLlamada := FPatronColumna.Match(FAlGenerar.Lines[i]);
      if oLlamada.Success then
      begin
        sClave := UpperCase(oLlamada.Groups[1].Value + ',' +
          oLlamada.Groups[2].Value);
        if oLineas.ContainsKey(sClave) then
          oLineas[sClave] := -1
        else
          oLineas.Add(sClave, i);
      end;
    end;
    for i := 0 to High(FOpciones) do
    begin
      oOpcion := FOpciones[i];
      if i >= FColumnas.Items.Count then
      begin
        oItem := FColumnas.Items.Add;
        oItem.Text := oOpcion.Hoja + ' · ' + oOpcion.Titulo;
        if not SameText(oOpcion.Titulo, oOpcion.Campo) then
          oItem.Text := oItem.Text + ' (' + oOpcion.Campo + ')';
      end
      else
        oItem := FColumnas.Items[i];
      sClave := UpperCase(QuotedStr(oOpcion.Hoja) + ',' +
        QuotedStr(oOpcion.Campo));
      oItem.Enabled := oLineas.TryGetValue(sClave, iLinea) and (iLinea >= 0);
      if oItem.Enabled then
      begin
        oItem.Tag := iLinea;
        oLlamada := FPatronColumna.Match(FAlGenerar.Lines[iLinea]);
        oItem.Checked := SameText(oLlamada.Groups[3].Value, 'True');
      end
      else
        oItem.Checked := False;
    end;
  finally
    FColumnas.Items.EndUpdate;
    FColumnas.OnClickCheck := CambiarColumna;
    oLineas.Free;
  end;
end;

procedure TfrmPersonalizarExcel.CambiarColumna(Sender: TObject;
  AIndex: Integer; APrevState, ANewState: TcxCheckBoxState);
var
  iLinea: Integer;
  oLlamada: TMatch;
  oValor: TGroup;
begin
  // Cambiar solo el booleano conserva la edición manual y permite deshacer.
  iLinea := FColumnas.Items[AIndex].Tag;
  oLlamada := FPatronColumna.Match(FAlGenerar.Lines[iLinea]);
  if oLlamada.Success and not FAlGenerar.ReadOnly then
  begin
    oValor := oLlamada.Groups[3];
    FAlGenerar.BlockBegin := BufferCoord(oValor.Index, iLinea + 1);
    FAlGenerar.BlockEnd := BufferCoord(oValor.Index + oValor.Length,
      iLinea + 1);
    FAlGenerar.SelText := BoolToStr(ANewState = cbsChecked, True);
    FAlGenerar.EnsureCursorPosVisible;
  end;
end;

procedure TfrmPersonalizarExcel.PrepararCampos(APestana: TcxTabSheet);
begin
  AgregarNota(APestana, 'Doble clic para insertar el campo en Código.');
  FBusquedaCampos := TcxButtonEdit.Create(Self);
  FBusquedaCampos.Parent := APestana;
  FBusquedaCampos.Top := 57;
  FBusquedaCampos.Align := alTop;
  FBusquedaCampos.TextHint :=
    TextoConsultoria('Buscar por nombre de campo');
  FBusquedaCampos.Properties.Buttons[0].Kind := bkText;
  FBusquedaCampos.Properties.Buttons[0].Caption := '×';
  FBusquedaCampos.Properties.OnButtonClick := LimpiarBusquedaCampos;

  FCampos := TcxListBox.Create(Self);
  FCampos.Parent := APestana;
  FCampos.Align := alClient;
  FCampos.OnDblClick := InsertarCampo;
  FReferenciasCampos := TStringList.Create;
  MostrarCampos;
  FBusquedaCampos.Properties.OnChange := FiltrarCampos;
end;

procedure TfrmPersonalizarExcel.MostrarCampos;
var
  oFuente: TFuenteExcelPersonalizado;
  oColumna: TColumnaInformeTabular;
  sBusqueda: string;
begin
  sBusqueda := Trim(FBusquedaCampos.Text);
  FCampos.Items.BeginUpdate;
  try
    FCampos.Items.Clear;
    FReferenciasCampos.Clear;
    for oFuente in FFuentes do
      for oColumna in oFuente.Columnas do
        if (oColumna.Campo <> '') and ((sBusqueda = '') or
          ContainsText(oColumna.Campo, sBusqueda) or
          ContainsText(oColumna.Titulo, sBusqueda)) then
        begin
          FCampos.Items.Add(oFuente.Hoja + ' · ' + oColumna.Titulo +
            ' (' + oColumna.Campo + ')');
          if (oFuente.HojaExportada <> '') or
            (Assigned(oFuente.Listado) and
             MatchText(oColumna.Campo, oFuente.Listado.Campos)) then
            FReferenciasCampos.Add('Excel.DatoListadoOrigen(Fila, ' +
              QuotedStr(oColumna.Campo) + ')')
          else
            FReferenciasCampos.Add('Excel.CampoOrigen(' +
              QuotedStr(oFuente.Hoja) + ', ' + QuotedStr(oColumna.Campo) +
              ', 1)');
        end;
  finally
    FCampos.Items.EndUpdate;
  end;
end;

procedure TfrmPersonalizarExcel.FiltrarCampos(Sender: TObject);
begin
  MostrarCampos;
end;

procedure TfrmPersonalizarExcel.LimpiarBusquedaCampos(Sender: TObject;
  AButtonIndex: Integer);
begin
  FBusquedaCampos.Clear;
  FBusquedaCampos.SetFocus;
end;

procedure TfrmPersonalizarExcel.InsertarCampo(Sender: TObject);
var
  iCampo: Integer;
begin
  iCampo := FCampos.InnerListBox.ItemAtPos(
    FCampos.InnerListBox.ScreenToClient(Mouse.CursorPos), True);
  if (iCampo >= 0) and (iCampo < FReferenciasCampos.Count) then
    InsertarEnCodigo(FReferenciasCampos[iCampo]);
end;

procedure TfrmPersonalizarExcel.RecogerConfiguracion;
begin
  FConfig.AlGenerar := FAlGenerar.Lines.Text;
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

procedure TfrmPersonalizarExcel.MostrarLibro(const ATitulo: string;
  ACargar: TProc<TdxSpreadSheet>);
var
  oVentana: TForm;
  oBarra: TPanel;
  oBoton: TcxButton;
  oLibro: TdxSpreadSheet;
  iHoja: Integer;
begin
  oVentana := TForm.CreateNew(Self);
  try
    oVentana.Caption := TextoConsultoria(ATitulo);
    oVentana.PopupMode := pmExplicit;
    oVentana.PopupParent := Self;
    oVentana.Position := poOwnerFormCenter;
    oVentana.WindowState := wsMaximized;
    oBarra := TPanel.Create(oVentana);
    oBarra.Parent := oVentana;
    oBarra.Align := alTop;
    oBarra.Height := 44;
    oBarra.BevelOuter := bvNone;
    oBoton := AgregarBoton(oBarra, 'Cerrar', 8, 100);
    oBoton.ModalResult := mrCancel;
    oBoton.Cancel := True;
    oLibro := AgregarVisor(oVentana);
    ACargar(oLibro);
    // Proteger también frente a reemplazos mediante el atajo de la hoja.
    oLibro.OptionsBehavior.Protected := True;
    for iHoja := 0 to oLibro.SheetCount - 1 do
      if oLibro.Sheets[iHoja] is TdxSpreadSheetTableView then
        TdxSpreadSheetTableView(oLibro.Sheets[iHoja]).
          OptionsProtection.Protected := True;
    AgregarBarraConsultaExcel(oLibro);
    oVentana.ActiveControl := oLibro;
    oVentana.ShowModal;
  finally
    oVentana.Free;
  end;
end;

procedure TfrmPersonalizarExcel.IrASeccion(Sender: TObject);
const
  Rutinas: array[1..9] of string = (
    'ElegirColumnas;', 'FormatearCabecera(', 'EscribirTitulosListado(',
    'EscribirArticulo(', 'EscribirLineas;', 'EscribirImpuestos(',
    'EscribirSubtotal(', 'EscribirTotales(', 'EscribirFila(');
var
  oLista: TcxComboBox;
  i, iSeccion: Integer;
  sRutina: string;
begin
  oLista := TcxComboBox(Sender);
  iSeccion := oLista.ItemIndex;
  if (iSeccion >= Low(Rutinas)) and (iSeccion <= High(Rutinas)) then
  begin
    oLista.ItemIndex := 0;
    sRutina := Rutinas[iSeccion];
    if (iSeccion = 4) and
      FAlGenerar.Lines.Text.Contains('procedure FormatearCampo(') then
      sRutina := 'FormatearCampo(';
    for i := 0 to FAlGenerar.Lines.Count - 1 do
      if StartsText('procedure ' + sRutina,
        Trim(FAlGenerar.Lines[i])) then
      begin
        FAlGenerar.CaretXY := BufferCoord(1, i + 1);
        FAlGenerar.TopLine := i + 1;
        if FAlGenerar.CanFocus then
          FAlGenerar.SetFocus;
        Break;
      end;
  end;
end;

procedure TfrmPersonalizarExcel.IrAlDetalleClick(Sender: TObject);
const
  RutinasDetalle: array[0..6] of string = (
    'procedure EscribirOperacion(', 'procedure EscribirArticulo(',
    'Excel.ColumnaInforme(',
    'procedure EscribirLineasImpuestosYTotales;', 'procedure EscribirDetalle',
    'procedure EscribirLineas;', 'procedure EscribirFila(');
var
  iLinea, iPosicion, iRutina, iPreferencia, iElegida: Integer;
  sLinea: string;
begin
  FPestanasDiseno.ActivePage := FPestanaGenerar;
  iElegida := High(RutinasDetalle) + 1;
  iPosicion := 1;
  for iLinea := 0 to FAlGenerar.Lines.Count - 1 do
  begin
    sLinea := Trim(FAlGenerar.Lines[iLinea]);
    for iRutina := 0 to High(RutinasDetalle) do
      if StartsText(RutinasDetalle[iRutina], sLinea) then
      begin
        iPreferencia := iRutina;
        if FDetalleGenerico and (iPreferencia = High(RutinasDetalle)) then
          iPreferencia := -1;
        if iPreferencia < iElegida then
        begin
          iElegida := iPreferencia;
          iPosicion := iLinea + 1;
        end;
        Break;
      end;
  end;
  FAlGenerar.CaretXY := BufferCoord(1, iPosicion);
  FAlGenerar.TopLine := iPosicion;
  if FAlGenerar.CanFocus then
    FAlGenerar.SetFocus;
end;

procedure TfrmPersonalizarExcel.OriginalClick(Sender: TObject);
begin
  MostrarLibro('Original',
    procedure(ALibro: TdxSpreadSheet)
    begin
      FOriginal.Position := 0;
      ALibro.LoadFromStream(FOriginal);
    end);
end;

procedure TfrmPersonalizarExcel.ProbarClick(Sender: TObject);
begin
  GenerarVistaPrevia(False);
end;

procedure TfrmPersonalizarExcel.DepurarClick(Sender: TObject);
begin
  if Trim(FAlGenerar.Text) <> '' then
    GenerarVistaPrevia(True);
end;

procedure TfrmPersonalizarExcel.GenerarVistaPrevia(ADepurar: Boolean);
var
  Configurar: TProc<TatPascalScripter, TdxSpreadSheet>;
  Revisar: TNotifyEvent;
begin
  LimpiarError;
  RecogerConfiguracion;
  FDetenido := False;
  Configurar := nil;
  Revisar := nil;
  if ADepurar then
  begin
    Configurar := ConfigurarDepuracion;
    Revisar := RevisarPunto;
    FPestanasDiseno.ActivePage := FPestanaGenerar;
    FAlGenerar.SetFocus;
  end;
  try
    MostrarLibro('Vista previa',
      procedure(ALibro: TdxSpreadSheet)
      begin
        try
          GenerarExcelPersonalizado(ALibro, FOriginal, FFuentes, FConfig,
            procedure
            begin
              if FDetenido then
                Abort;
            end, mepProbar, Configurar, Revisar, FotosArticulos, FBuscador);
        finally
          FVariables.Finalizar;
          FMotorDepuracion := nil;
          FLibroDepuracion := nil;
          FPrevisualizarDepuracion.Enabled := False;
          FLineaEjecucion := 0;
          FAlGenerar.ReadOnly := False;
          if Assigned(FColumnas) then
            FColumnas.Enabled := True;
          FAlGenerar.Invalidate;
          FBarraDepuracion.Visible := False;
          FBarraPrincipal.Enabled := True;
        end;
        FEstado.Caption := TextoConsultoria(
          'Vista previa actualizada. Los cambios siguen sin guardar.');
      end);
  except
    on E: Exception do
      if FDetenido then
        FEstado.Caption := TextoConsultoria('Depuración detenida.')
      else
        MostrarError(E);
  end;
end;

procedure TfrmPersonalizarExcel.PrevisualizarDepuracionClick(Sender: TObject);
begin
  if Assigned(FLibroDepuracion) and Assigned(FMotorDepuracion) and
    FMotorDepuracion.Paused then
    try
      MostrarLibro('Vista previa',
        procedure(ALibro: TdxSpreadSheet)
        begin
          CopiarLibro(FLibroDepuracion, ALibro);
        end);
    except
      on E: Exception do
        MostrarError(E);
    end;
end;

procedure TfrmPersonalizarExcel.ConfigurarDepuracion(AMotor: TatPascalScripter;
  ALibro: TdxSpreadSheet);
begin
  FUltimaLinea := 0;
  FMotorDepuracion := AMotor;
  FLibroDepuracion := ALibro;
  FMotorDepuracion.OnDebugHook := AtenderPausa;
  FMotorDepuracion.OnSingleDebugHook := MostrarPausa;
  FBarraPrincipal.Enabled := False;
  FBarraDepuracion.Visible := True;
  FAlGenerar.ReadOnly := True;
  if Assigned(FColumnas) then
    FColumnas.Enabled := False;
  FMotorDepuracion.Paused := True;
end;

procedure TfrmPersonalizarExcel.AtenderPausa(Sender: TObject);
begin
  if not Application.Terminated then
    Application.HandleMessage;
  if FDetenido or Application.Terminated then
  begin
    FDetenido := True;
    Abort;
  end;
end;

procedure TfrmPersonalizarExcel.RevisarPunto(Sender: TObject);
var
  iLinea: Integer;
begin
  iLinea := FMotorDepuracion.DebugExecutionLine;
  if iLinea <> FUltimaLinea then
  begin
    FUltimaLinea := iLinea;
    // Pausar antes de la instrucción y conservar el código compilado intacto.
    if FPuntos.IndexOf(iLinea) >= 0 then
    begin
      FMotorDepuracion.Paused := True;
      while FMotorDepuracion.Paused do
        AtenderPausa(Sender);
    end;
  end;
end;

procedure TfrmPersonalizarExcel.MostrarPausa(Sender: TObject);
begin
  FVariables.Actualizar(FMotorDepuracion);
  FPrevisualizarDepuracion.Enabled := FMotorDepuracion.Paused;
  FLineaEjecucion := 0;
  if FMotorDepuracion.Paused then
  begin
    FLineaEjecucion := FMotorDepuracion.DebugExecutionLine;
    FUltimaLinea := FLineaEjecucion;
    if (FLineaEjecucion >= 1) and
      (FLineaEjecucion <= FAlGenerar.Lines.Count) then
    begin
      FPestanasDiseno.ActivePage := FPestanaGenerar;
      FAlGenerar.CaretXY := BufferCoord(1, FLineaEjecucion);
      FAlGenerar.EnsureCursorPosVisible;
      FEstado.Caption := Format(TextoConsultoria('Depuración en la línea %d'),
        [FLineaEjecucion]);
    end;
  end;
  FAlGenerar.Invalidate;
end;

procedure TfrmPersonalizarExcel.AccionDepuracion(Sender: TObject);
begin
  DepurarTecla(TcxButton(Sender).Tag);
end;

procedure TfrmPersonalizarExcel.DepurarTecla(ATecla: Word);
begin
  if Assigned(FMotorDepuracion) then
    case ATecla of
      VK_F7: FMotorDepuracion.DebugTraceIntoLine;
      VK_F8: FMotorDepuracion.DebugStepOverLine;
      VK_F9: FMotorDepuracion.Paused := False;
      VK_ESCAPE: FDetenido := True;
    end;
end;

procedure TfrmPersonalizarExcel.AlternarPunto(ALinea: Integer);
begin
  if (ALinea >= 1) and (ALinea <= FAlGenerar.Lines.Count) then
  begin
    if Assigned(FMotorDepuracion) and
      (FMotorDepuracion.InstructionByLine(ALinea) = nil) then
      FEstado.Caption := TextoConsultoria('La línea no es ejecutable.')
    else
    begin
      if FPuntos.IndexOf(ALinea) < 0 then
        FPuntos.Add(ALinea)
      else
        FPuntos.Remove(ALinea);
      FAlGenerar.Invalidate;
    end;
  end;
end;

procedure TfrmPersonalizarExcel.PulsarMargen(Sender: TObject;
  ABoton: TMouseButton; AX, AY, ALinea: Integer; AMarca: TSynEditMark);
begin
  if ABoton = mbLeft then
    AlternarPunto(ALinea);
end;

procedure TfrmPersonalizarExcel.EditarCodigo(Sender: TObject);
begin
  if Assigned(FColumnas) then
    MostrarColumnas;
  if FPuntos.Count > 0 then
  begin
    FPuntos.Clear;
    FAlGenerar.Invalidate;
  end;
  if FLineaError > 0 then
    LimpiarError;
end;

procedure TfrmPersonalizarExcel.ConsultarCierre(Sender: TObject;
  var APuedeCerrar: Boolean);
begin
  APuedeCerrar := not Assigned(FMotorDepuracion);
  if not APuedeCerrar then
    DepurarTecla(VK_ESCAPE);
end;

procedure TfrmPersonalizarExcel.TeclaDiseno(Sender: TObject; var ATecla: Word;
  AModificadores: TShiftState);
begin
  if AModificadores = [] then
    if (ATecla = VK_F5) and (FPestanasDiseno.ActivePage = FPestanaGenerar) then
    begin
      ATecla := 0;
      AlternarPunto(FAlGenerar.CaretY);
    end
    else if Assigned(FMotorDepuracion) and
      (ATecla in [VK_F7, VK_F8, VK_F9, VK_ESCAPE]) then
    begin
      DepurarTecla(ATecla);
      ATecla := 0;
    end
    else if ATecla = VK_F9 then
    begin
      ATecla := 0;
      ProbarClick(Sender);
    end
    else if ATecla in [VK_F7, VK_F8] then
    begin
      ATecla := 0;
      DepurarClick(Sender);
    end;
end;

procedure TfrmPersonalizarExcel.LimpiarError;
begin
  FLineaError := 0;
  FAlGenerar.Invalidate;
  FEstado.Hint := '';
  FEstado.Caption := '';
  FEstado.Style.TextColor := clWindowText;
end;

procedure TfrmPersonalizarExcel.MostrarError(AError: Exception);
var
  oError: EErrorPascalExcel;
  iColumna: Integer;
begin
  FEstado.Style.TextColor := clMaroon;
  FEstado.Caption := AError.Message;
  if AError is EErrorPascalExcel then
  begin
    oError := EErrorPascalExcel(AError);
    if oError.Tipo = tseAlGenerar then
    begin
      FPestanasDiseno.ActivePage := FPestanaGenerar;
      if (oError.Linea > 0) and (FAlGenerar.Lines.Count > 0) then
      begin
        FLineaError := Min(oError.Linea, FAlGenerar.Lines.Count);
        iColumna := EnsureRange(oError.Columna, 1,
          Length(FAlGenerar.Lines[FLineaError - 1]) + 1);
        FAlGenerar.CaretXY := BufferCoord(iColumna, FLineaError);
        FAlGenerar.EnsureCursorPosVisible;
        FAlGenerar.Invalidate;
        FEstado.Caption := Format(TextoConsultoria('%s, línea %d: %s'),
          [FPestanaGenerar.Caption, oError.Linea, AError.Message]);
      end;
      if FAlGenerar.CanFocus then
        FAlGenerar.SetFocus;
    end;
  end;
  FEstado.Hint := FEstado.Caption;
end;

procedure TfrmPersonalizarExcel.PintarMargenDepuracion(
  ADestino: ID2D1RenderTarget; ARect: TRect;
  const APrimeraFila, AUltimaFila: Integer;
  var APintarPredeterminado: Boolean);
var
  iLinea, iFila: Integer;
  cCentro, cInicio, cPunta, cAltura: Single;
  oCirculo: TD2D1Ellipse;
  oPincel, oPincelPunto: ID2D1SolidColorBrush;
begin
  APintarPredeterminado := False;
  oCirculo.Point.X := ARect.Left + ARect.Width * 0.22;
  oCirculo.RadiusX := Min(ARect.Width * 0.15, FAlGenerar.LineHeight * 0.22);
  oCirculo.RadiusY := oCirculo.RadiusX;
  for iLinea in FPuntos do
    if (iLinea > 0) and (iLinea <= FAlGenerar.Lines.Count) then
    begin
      iFila := FAlGenerar.LineToRow(iLinea);
      if (iFila >= APrimeraFila) and (iFila <= AUltimaFila) then
      begin
        if not Assigned(oPincelPunto) then
          oPincelPunto := TSynDWrite.SolidBrush(AsegurarContraste(clRed,
            FAlGenerar.Gutter.Color, 4.5));
        oCirculo.Point.Y := (iFila - FAlGenerar.TopLine + 0.5) *
          FAlGenerar.LineHeight;
        ADestino.FillEllipse(oCirculo, oPincelPunto);
      end;
    end;

  if (FLineaEjecucion > 0) and (FLineaEjecucion <= FAlGenerar.Lines.Count) then
  begin
    iFila := FAlGenerar.LineToRow(FLineaEjecucion);
    if (iFila >= APrimeraFila) and (iFila <= AUltimaFila) then
    begin
      cCentro := (iFila - FAlGenerar.TopLine + 0.5) * FAlGenerar.LineHeight;
      cInicio := ARect.Left + ARect.Width * 0.48;
      cPunta := ARect.Left + ARect.Width * 0.92;
      cAltura := (cPunta - cInicio) / 2;
      oPincel := TSynDWrite.SolidBrush(AsegurarContraste(clGreen,
        FAlGenerar.Gutter.Color, 4.5));
      ADestino.DrawLine(D2D1PointF(cInicio, cCentro),
        D2D1PointF(cPunta, cCentro), oPincel, 2);
      ADestino.DrawLine(D2D1PointF(cPunta - cAltura, cCentro - cAltura),
        D2D1PointF(cPunta, cCentro), oPincel, 2);
      ADestino.DrawLine(D2D1PointF(cPunta - cAltura, cCentro + cAltura),
        D2D1PointF(cPunta, cCentro), oPincel, 2);
    end;
  end;
end;

procedure TfrmPersonalizarExcel.ColorearError(Sender: TObject; ALinea: Integer;
  var AEspecial: Boolean; var ATexto, AFondo: TColor);
begin
  if ALinea = FLineaEjecucion then
  begin
    AEspecial := True;
    ATexto := clBlack;
    AFondo := RGB(137, 219, 167);
  end
  else if ALinea = FLineaError then
  begin
    AEspecial := True;
    ATexto := clBlack;
    AFondo := RGB(255, 215, 215);
  end
  else if FPuntos.IndexOf(ALinea) >= 0 then
  begin
    AEspecial := True;
    ATexto := clWhite;
    AFondo := clMaroon;
  end;
end;

procedure TfrmPersonalizarExcel.AyudaClick(Sender: TObject);
begin
  AbrirAyudaConsultoria(Handle, Self, 'personalizar-excel');
end;

procedure EditarPersonalizacionExcel(AOwner: TComponent;
  AOriginal: TStream;
  const AFuentes: TFuentesExcelPersonalizado;
  const AConfig: TPersonalizacionExcel;
  AAlAplicar: TAplicarPersonalizacionExcel;
  const AScriptBase: string; const ABuscador: TBuscadorEnlaceExcel);
var
  oVentana: TfrmPersonalizarExcel;
begin
  oVentana := TfrmPersonalizarExcel.CreateNew(AOwner);
  try
    oVentana.FAlAplicar := AAlAplicar;
    oVentana.FBuscador := ABuscador;
    oVentana.Preparar(AOriginal, AFuentes, AConfig, AScriptBase);
    oVentana.ShowModal;
  finally
    oVentana.Free;
  end;
end;

end.
