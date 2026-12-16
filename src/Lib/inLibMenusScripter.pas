unit inLibMenusScripter;

interface

uses
  fIDEEditor;

type
  TMenusScripter = class
  private
    class procedure Compilar(Sender: TObject);
    class procedure AbrirOpciones(Sender: TObject);
    class procedure ActualizarHistorial(Sender: TObject);
  public
    class procedure AlCrearEditor(Sender: TObject);
    class procedure VincularAccionesEditor(AEditor: TIDEEditorForm);
  end;

implementation

uses
  Winapi.Windows, Winapi.Messages, Vcl.Controls, Vcl.ExtCtrls, System.UITypes,
  System.SysUtils, System.StrUtils, Vcl.Dialogs, Vcl.Menus, Vcl.ActnList,
  System.Classes, System.Math, Vcl.Graphics, ScrMemo, ScrMps, dIDEActions,
  Vcl.Forms, Vcl.ComCtrls, Vcl.ImgList, Winapi.CommCtrl, dxSVGImage,
  Vcl.CategoryButtons, IDEMain, fToolPalette, fWatches, inLibFuenteInterfaz,
  DesignerOptionsDialog, inLibMsgScripter, inLibIdiomaConsultoria;

type
  TListaExpresiones = class(TIDEWatchListView);
  TControlAccionScripter = class(TControl);
  TBarraScripter = class(TControlBar);

  TPieEditor = class(TComponent)
  private
    FEditor: TIDEEditorForm;
    FExpresiones: TfmWatches;
    FVisibleAntesDeEjecutar: Boolean;
    FMinimizado: Boolean;
    FProcVentanaAnterior: TWndMethod;
    FAlCambiarArchivo, FAlCambiarVista: TNotifyEvent;
    FAlEjecutar: TRunningChangeEvent;
    procedure ProcesarVentana(var AMensaje: TMessage);
    procedure ReajustarBarra;
    procedure TraducirPestanas;
    procedure CambiarArchivo(Sender: TObject);
    procedure CambiarVista(Sender: TObject);
    procedure CambiarEjecucion(Sender: TObject; ARunning: Boolean);
  public
    constructor Crear(AEditor: TIDEEditorForm);
    destructor Destroy; override;
  end;

const
  ColorComentariosPascal = clSilver;
  WM_REAJUSTAR_BARRA_SCRIPTER = WM_APP + $38A;

procedure ColoresDelEditor(Memo: TIDEMemo);
begin
  AplicarFuenteCodigo(Memo.Font);
  Memo.Gutter.Font.Assign(Memo.Font);
  Memo.BkColor := clNavy;
  Memo.Font.Color := clWhite;
  Memo.Gutter.GutterColor := clNavy;
  Memo.Gutter.GutterColorTo := clNavy;
  Memo.Gutter.BorderColor := clGray;
  Memo.Gutter.Font.Color := ColorComentariosPascal;
  Memo.Gutter.LineNumberTextColor := ColorComentariosPascal;
  Memo.RightMargin := ColumnaGuiaCodigo;
  Memo.ShowRightMargin := True;
  Memo.RightMarginColor := clGray;
  Memo.SelColor := clNavy;
  Memo.SelBkColor := clSilver;
  Memo.UrlStyle.TextColor := clAqua;
  Memo.UrlStyle.BkColor := clNone;
end;

procedure AplicarSintaxisPascal(Editor: TIDEEditorForm);
const
  GrupoTipos = 'ViraCash Pascal types';
var
  Memo: TIDEMemo;
  Pascal: TScrPascalMemoStyler;
  Estilo, Tipos: TElementStyle;
  I, Indice: Integer;

  procedure AnadirTipo(const Nombre: string);
  begin
    if (Nombre <> '') and (Tipos.KeyWords.IndexOf(Nombre) < 0) then
      Tipos.KeyWords.Add(UpperCase(Nombre));
  end;

begin
  Memo := Editor.IDEMemo1;
  if Assigned(Memo.MemoSource) and
     (Memo.MemoSource.SyntaxStyler is TScrPascalMemoStyler) then
  begin
    Pascal := TScrPascalMemoStyler(Memo.MemoSource.SyntaxStyler);
    Tipos := nil;
    for I := 0 to Pascal.AllStyles.Count - 1 do
      if Pascal.AllStyles[I].Info = GrupoTipos then
        Tipos := Pascal.AllStyles[I];
    if Tipos = nil then
    begin
      Pascal.CommentStyle.TextColor := ColorComentariosPascal;
      Pascal.NumberStyle.TextColor := clFuchsia;
      for I := 0 to Pascal.AllStyles.Count - 1 do
      begin
        Estilo := Pascal.AllStyles[I];
        case Estilo.StyleType of
          stKeyword:
            begin
              Estilo.Font.Color := clYellow;
              Indice := Estilo.KeyWords.IndexOf('STRING');
              if Indice >= 0 then
                Estilo.KeyWords.Delete(Indice);
            end;
          stBracket: Estilo.Font.Color := clAqua;
          stSymbol: Estilo.Font.Color := clLime;
          stComment: Estilo.Font.Color := ColorComentariosPascal;
        end;
      end;
      Tipos := Pascal.AllStyles.Add;
      Tipos.Info := GrupoTipos;
      Tipos.BGColor := clNone;
      Tipos.Font.Color := clAqua;
      Tipos.Font.Style := [fsBold];
      Tipos.KeyWords.CommaText :=
        'BOOLEAN,BYTE,CHAR,WORD,SMALLINT,INTEGER,CARDINAL,LONGINT,INT64,' +
        'SINGLE,DOUBLE,EXTENDED,REAL,CURRENCY,STRING,ANSISTRING,' +
        'UNICODESTRING,VARIANT,POINTER,TOBJECT,TCOMPONENT,TFORM,TDATE,' +
        'TTIME,TDATETIME';
      for I := 0 to Editor.Engine.RegisteredComps.Count - 1 do
        AnadirTipo(Editor.Engine.RegisteredComps[I].CompClass.ClassName);
    end;
    for I := 0 to Editor.Engine.Files.Count - 1 do
      if Assigned(Editor.Engine.Files[I].Form) then
        AnadirTipo('T' + Editor.Engine.Files[I].Form.Name);
    Memo.Invalidate;
  end;
end;

// TMS fija el tamaño del marco que rodea el formulario en diseño y solo
// después lo mete en su contenedor. Con la pantalla escalada, la VCL lo
// escala al entrar y el marco queda desplazado y más grande que el
// formulario. Si entra ahora, vacío y oculto, ya trae la escala del
// contenedor cuando TMS le da el tamaño, y no vuelve a cambiar.
procedure AdoptarMarcoDiseno(AContenedor: TIDEFormDesignControl);
var
  oMarco: TControlDesignerFrame;
  i: Integer;
begin
  for i := 0 to AContenedor.ComponentCount - 1 do
    if AContenedor.Components[i] is TControlDesignerFrame then
    begin
      oMarco := TControlDesignerFrame(AContenedor.Components[i]);
      oMarco.Visible := False;
      oMarco.Parent := AContenedor;
    end;
end;

constructor TPieEditor.Crear(AEditor: TIDEEditorForm);
var
  I: Integer;
begin
  inherited Create(AEditor);
  FEditor := AEditor;
  ColoresDelEditor(AEditor.IDEMemo1);
  for I := 0 to AEditor.ComponentCount - 1 do
    if AEditor.Components[I] is TfmWatches then
      FExpresiones := TfmWatches(AEditor.Components[I]);
  FExpresiones.Caption := SExpresiones;
  TListaExpresiones(FExpresiones.IDEWatchListView).Columns[0].Caption := SExpresionPie;
  TListaExpresiones(FExpresiones.IDEWatchListView).Columns[1].Caption := SValorPie;
  FEditor.ShowWatches(True, False);
  FVisibleAntesDeEjecutar := True;
  // TMS reconstruye las pestañas cuando cambia el archivo o la vista.
  FAlCambiarArchivo := FEditor.Engine.OnActiveFileChanged;
  FAlCambiarVista := FEditor.Engine.OnViewModeChanged;
  FAlEjecutar := FEditor.Engine.OnRunningChanged;
  FEditor.Engine.OnActiveFileChanged := CambiarArchivo;
  FEditor.Engine.OnViewModeChanged := CambiarVista;
  FEditor.Engine.OnRunningChanged := CambiarEjecucion;
  FProcVentanaAnterior := FEditor.WindowProc;
  FEditor.WindowProc := ProcesarVentana;
  TraducirPestanas;
end;

destructor TPieEditor.Destroy;
begin
  if not (csDestroying in FEditor.ComponentState) then
    FEditor.WindowProc := FProcVentanaAnterior;
  inherited;
end;

procedure TPieEditor.ProcesarVentana(var AMensaje: TMessage);
begin
  FProcVentanaAnterior(AMensaje);
  case AMensaje.Msg of
    WM_SIZE:
      if AMensaje.WParam = SIZE_MINIMIZED then
        FMinimizado := True
      else if FMinimizado then
      begin
        FMinimizado := False;
        // Deja que Windows termine de restaurar los límites del diseñador.
        PostMessage(FEditor.Handle, WM_REAJUSTAR_BARRA_SCRIPTER, 0, 0);
      end;
    WM_REAJUSTAR_BARRA_SCRIPTER:
      if not IsIconic(FEditor.Handle) then
        ReajustarBarra;
  end;
end;

procedure TPieEditor.ReajustarBarra;
var
  oBarra: TBarraScripter;
begin
  oBarra := TBarraScripter(FEditor.ControlBar1);
  if oBarra.Visible and oBarra.AutoSize then
  begin
    FEditor.DisableAlign;
    try
      oBarra.Realign;
      oBarra.AdjustSize;
    finally
      FEditor.EnableAlign;
    end;
    FEditor.Realign;
  end;
end;

procedure TPieEditor.TraducirPestanas;
begin
  AplicarSintaxisPascal(FEditor);
  if FEditor.TabSet1.Tabs.Count > 0 then
    FEditor.TabSet1.Tabs[0] := SCodigoPie;
  if FEditor.TabSet1.Tabs.Count > 1 then
    FEditor.TabSet1.Tabs[1] := SDisenoPie;
end;

procedure TPieEditor.CambiarArchivo(Sender: TObject);
begin
  FAlCambiarArchivo(Sender);
  TraducirPestanas;
end;

procedure TPieEditor.CambiarVista(Sender: TObject);
begin
  FAlCambiarVista(Sender);
  TraducirPestanas;
end;

procedure TPieEditor.CambiarEjecucion(Sender: TObject; ARunning: Boolean);
begin
  if ARunning then
    FVisibleAntesDeEjecutar := FExpresiones.Visible;
  FAlEjecutar(Sender, ARunning);
  if not ARunning then
    FEditor.ShowWatches(FVisibleAntesDeEjecutar, False);
end;


procedure Traducir(Opcion: TMenuItem; const Texto: string);
var
  Accion: TAction;
begin
  if Opcion.Action is TAction then
  begin
    Accion := TAction(Opcion.Action);
    Accion.Caption := Texto;
    if Accion.Hint <> '' then
      Accion.Hint := StripHotkey(Texto);
  end;
  Opcion.Caption := Texto;
end;

function TextoOperacion(const Nombre: string): string;
const
  Originales: array[0..7] of string = ('Cut', 'Paste', 'Align', 'Tab Order',
    'Size', 'Insert', 'Move', 'Move/Resize');
  Traducciones: array[0..7] of PResStringRec = (@SCorte, @SPegado,
    @SAlineacion, @STabulacion, @SCambioTamano, @SInsercion,
    @SMovimiento, @SMoverTamano);
var
  i: Integer;
begin
  i := IndexText(Nombre, Originales);
  if i >= 0 then
    Exit(LoadResString(Traducciones[i]));
  if EndsText(' Property', Nombre) then
    Exit(Format(SCambioPropiedad, [Copy(Nombre, 1, Length(Nombre) - 9)]));
  Result := Nombre;
end;

class procedure TMenusScripter.ActualizarHistorial(Sender: TObject);
var
  Accion: TAction;
  Acciones: TdmIDEActions;
  Verbo, Plantilla, Operacion: string;
begin
  Accion := Sender as TAction;
  Acciones := Accion.ActionList.Owner as TdmIDEActions;
  // TMS calcula la disponibilidad y el nombre de la operación en cada actualización.
  if Accion = Acciones.acUndo then
  begin
    Acciones.acUndoUpdate(Sender);
    Verbo := SDeshacer;
    Plantilla := SDeshacerOperacion;
  end
  else
  begin
    Acciones.acRedoUpdate(Sender);
    Verbo := SRehacer;
    Plantilla := SRehacerOperacion;
  end;
  Operacion := Copy(Accion.Caption, 6, MaxInt);
  if Operacion <> '' then
    Verbo := Format(Plantilla, [TextoOperacion(Operacion)]);
  Accion.Caption := Verbo;
end;

procedure AjustarOpciones(F: TfrmDesignerOptions);
var
  Margen, AnchoGrupo, Columna, AnchoCasillas, ColumnaNumero: Integer;
begin
  F.Canvas.Font.Assign(F.Font);
  Margen := F.grbNormalGrabs.Left;
  AnchoGrupo := Max(F.grbNormalGrabs.Width, Max(F.lblDesignerColor.Width,
    F.lblGridColor.Width));
  AnchoGrupo := Max(AnchoGrupo, Max(F.Canvas.TextWidth(F.grbNormalGrabs.Caption),
    F.Canvas.TextWidth(F.grbLockedGrabs.Caption)) + 2 * Margen);
  F.grbNormalGrabs.Width := AnchoGrupo;
  Columna := AnchoGrupo + 2 * Margen;
  F.btnGridColor.Left := Columna + F.btnDesignerColor.Left - Margen;
  F.lblGridColor.Left := Columna;
  F.pnlGridColor.Left := Columna;
  F.grbLockedGrabs.SetBounds(Columna, F.grbLockedGrabs.Top, AnchoGrupo,
    F.grbLockedGrabs.Height);

  Columna := Columna + AnchoGrupo + Margen;
  AnchoCasillas := Max(F.Canvas.TextWidth(F.chbDisplayGrid.Caption),
    F.Canvas.TextWidth(F.chbSnapToGrid.Caption)) + 3 * Margen;
  F.chbDisplayGrid.SetBounds(Columna, F.chbDisplayGrid.Top,
    AnchoCasillas, F.chbDisplayGrid.Height);
  F.chbSnapToGrid.SetBounds(Columna, F.chbSnapToGrid.Top,
    AnchoCasillas, F.chbSnapToGrid.Height);
  F.lblGrabSize.Left := Columna;
  ColumnaNumero := Columna + Max(F.lblGrabSize.Width, AnchoCasillas) + Margen;
  F.lblGridStep.Left := ColumnaNumero;
  F.edtGridStep.Left := ColumnaNumero;
  F.edtGrabSize.Left := ColumnaNumero;
  F.udnGridStep.Left := ColumnaNumero + F.edtGridStep.Width;
  F.udnGrabSize.Left := ColumnaNumero + F.edtGrabSize.Width;

  AnchoCasillas := Max(F.Canvas.TextWidth(F.chbShowHint.Caption),
    Max(F.Canvas.TextWidth(F.chbShowComponentHint.Caption),
    F.Canvas.TextWidth(F.chbShowNonVisual.Caption))) + 3 * Margen;
  F.chbShowHint.SetBounds(Columna, F.chbShowHint.Top, AnchoCasillas,
    F.chbShowHint.Height);
  F.chbShowComponentHint.SetBounds(Columna, F.chbShowComponentHint.Top,
    AnchoCasillas, F.chbShowComponentHint.Height);
  F.chbShowNonVisual.SetBounds(Columna, F.chbShowNonVisual.Top,
    AnchoCasillas, F.chbShowNonVisual.Height);
  F.ClientWidth := Max(Columna + AnchoCasillas, ColumnaNumero +
    Max(F.lblGridStep.Width, F.edtGridStep.Width + F.udnGridStep.Width)) + Margen;
  F.btnCancel.Left := F.ClientWidth - Margen - F.btnCancel.Width;
  F.btnOk.Left := F.btnCancel.Left - Margen - F.btnOk.Width;
end;

class procedure TMenusScripter.AbrirOpciones(Sender: TObject);
var
  Acciones: TdmIDEActions;
  F: TfrmDesignerOptions;
begin
  Acciones := (Sender as TAction).ActionList.Owner as TdmIDEActions;
  F := TfrmDesignerOptions.Create(nil);
  try
    F.Designer := Acciones.Engine.Designer;
    F.Caption := STituloOpciones;
    F.lblDesignerColor.Caption := SColorDisenador;
    F.lblGridColor.Caption := SColorCuadricula;
    F.chbDisplayGrid.Caption := SMostrarCuadricula;
    F.chbSnapToGrid.Caption := SAjustarCuadricula;
    F.lblGridStep.Caption := SPasoCuadricula;
    F.grbNormalGrabs.Caption := STiradoresNormales;
    F.grbLockedGrabs.Caption := STiradoresBloqueados;
    F.lblNBorder.Caption := SBordeTirador;
    F.lblLBorder.Caption := SBordeTirador;
    F.lblNFill.Caption := SRellenoTirador;
    F.lblLFill.Caption := SRellenoTirador;
    F.lblGrabSize.Caption := STamanoTirador;
    F.chbShowHint.Caption := SAyudaMovimiento;
    F.chbShowComponentHint.Caption := SAyudaComponente;
    F.chbShowNonVisual.Caption := SComponentesNoVisuales;
    F.btnOk.Caption := SAceptarOpciones;
    F.btnCancel.Caption := SCancelarOpciones;
    AjustarOpciones(F);
    F.ShowModal;
  finally
    F.Free;
  end;
end;

class procedure TMenusScripter.Compilar(Sender: TObject);
var
  Acciones: TdmIDEActions;
begin
  Acciones := (Sender as TAction).ActionList.Owner as TdmIDEActions;
  Acciones.Engine.CompileProject;
  ShowMessage(TextoConsultoria('Proyecto compilado.'));
end;

procedure PrepararBarraEditor(AEditor: TIDEEditorForm);
const
  Azul = '#3C80CD';
  Verde = '#2C9857';
  Morado = '#926FBA';
  Rojo = '#D44F41';
  Ambar = '#D78A22';
  Disco = 'M4 3H17L21 7V20Q21 21 20 21H4Q3 21 3 20V4Q3 3 4 3Z ' +
    'M7 3V10H16V3Z M7 14V19H17V14Z M12 4H14V8H12Z';
  Carpeta = 'M2 5Q2 3 4 3H10L12 5H20Q22 5 22 7V8H5L2 17Z ' +
    'M6 10H23L20 20H3Z';
  Mas = 'M16 13H19V16H22V19H19V22H16V19H13V16H16Z';
var
  oAcciones: TdmIDEActions;
  oIconos: TImageList;
  oPaleta: TfmToolPalette;
  i, iLado, iBoton, iIzquierda: Integer;

  procedure Dibujar(ALista: TCustomImageList; AIndice: Integer;
    const AColor, ATrazado: string);
  var
    oSvg: TdxSVGImage;
    oDatos: TStringStream;
    oMapa: TBitmap;
    sLado: string;
  begin
    sLado := IntToStr(ALista.Width);
    oDatos := TStringStream.Create(
      '<svg xmlns="http://www.w3.org/2000/svg" width="' + sLado +
      '" height="' + sLado + '" viewBox="0 0 24 24">' +
      '<path fill="' + AColor + '" fill-rule="evenodd" d="' +
      ATrazado + '"/></svg>', TEncoding.ASCII);
    try
      oSvg := TdxSVGImage.Create;
      try
        oSvg.LoadFromStream(oDatos);
        if ALista.ColorDepth = cd32Bit then
          oMapa := oSvg.GetAsBitmap
        else
          oMapa := TBitmap.Create;
        try
          if ALista.ColorDepth = cd32Bit then
            ALista.Replace(AIndice, oMapa, nil)
          else
          begin
            // Las listas antiguas de los menus usan mascara de color.
            oMapa.SetSize(ALista.Width, ALista.Height);
            oMapa.Canvas.Brush.Color := clMenu;
            oMapa.Canvas.FillRect(oMapa.Canvas.ClipRect);
            oMapa.Canvas.Draw(0, 0, oSvg);
            ALista.ReplaceMasked(AIndice, oMapa, clMenu);
          end;
        finally
          oMapa.Free;
        end;
      finally
        oSvg.Free;
      end;
    finally
      oDatos.Free;
    end;
  end;

  procedure Icono(AAccion: TAction; const AColor, ATrazado: string);
  begin
    Dibujar(oIconos, AAccion.ImageIndex, AColor, ATrazado);
    Dibujar(oAcciones.ImageList1, AAccion.ImageIndex, AColor, ATrazado);
  end;

  procedure Grupo(ABarra: TToolBar);
  var
    j, iAncho: Integer;
  begin
    ABarra.AutoSize := False;
    ABarra.Wrapable := False;
    ABarra.Images := oIconos;
    ABarra.ButtonWidth := iBoton;
    ABarra.ButtonHeight := iBoton;
    iAncho := 0;
    for j := 0 to ABarra.ButtonCount - 1 do
    begin
      ABarra.Buttons[j].Wrap := False;
      Inc(iAncho, ABarra.Buttons[j].Width);
    end;
    ABarra.SetBounds(iIzquierda, 2, iAncho + 2, iBoton);
    Inc(iIzquierda, ABarra.Width + 14);
  end;

begin
  oAcciones := AEditor.IDEActions;
  iLado := MulDiv(22, AEditor.CurrentPPI, 96);
  iBoton := MulDiv(32, AEditor.CurrentPPI, 96);
  oIconos := TImageList.Create(AEditor);
  // Los controles comunes v6 usan el canal alfa del SVG. La barra
  // clásica necesita una máscara para que el fondo sea transparente.
  if GetComCtlVersion >= ComCtlVersionIE6 then
    oIconos.ColorDepth := cd32Bit
  else
    oIconos.ColorDepth := cd24Bit;
  oIconos.Masked := True;
  oIconos.SetSize(iLado, iLado);
  // Conservar los indices de las acciones, incluidos sus atajos y menus.
  ImageList_SetImageCount(oIconos.Handle, oAcciones.ImageList1.Count);
  Icono(oAcciones.acNewProject, Azul,
    'M2 5Q2 3 4 3H10L12 5H20Q22 5 22 7V11H11V20H4Q2 20 2 18Z ' +
    Mas);
  Icono(oAcciones.acOpenProject, Azul,
    'M2 5Q2 3 4 3H10L12 5H20Q22 5 22 7V10H13V13H10V19H4' +
    'Q2 19 2 17Z M16 11L23 16L16 22V18H12V15H16Z');
  Icono(oAcciones.acSaveAll, Verde,
    'M2 6H4V20H18V22H4Q2 22 2 20Z M6 2H18L22 6V18H6Z ' +
    'M10 2V8H17V2Z M10 12V16H18V12Z');
  Icono(oAcciones.acNewUnit, Azul,
    'M4 2H14L20 8V11H11V22H4Z M13 3V9H19Z ' + Mas);
  Icono(oAcciones.acNewForm, Azul,
    'M2 4H22V11H19V9H5V18H11V21H2Z M5 6V7H8V6Z ' + Mas);
  Icono(oAcciones.acOpenFile, Azul, Carpeta);
  Icono(oAcciones.acSaveFile, Verde, Disco);
  Icono(oAcciones.acCutClipboard, Morado,
    'M10 8L21 19Q20 21 17 20L8 11A5 5 0 1 1 10 8Z ' +
    'M8 7A2 2 0 1 0 4 7A2 2 0 1 0 8 7Z ' +
    'M11 15L10 16A5 5 0 1 1 8 13L9 12Z ' +
    'M8 17A2 2 0 1 0 4 17A2 2 0 1 0 8 17Z ' +
    'M13 9L18 4Q20 3 22 4L15 11Z');
  Icono(oAcciones.acCopyClipboard, Morado,
    'M3 2H16V5H6V16H3Z M8 7H17L21 11V22H8Z M16 8V12H20Z');
  Icono(oAcciones.acPasteClipboard, Morado,
    'M4 4H7V8H17V4H20V22H4Z M9 2H15V6H9Z ' +
    'M7 11H17V13H7Z M7 16H15V18H7Z');
  Icono(oAcciones.acRun, Verde,
    'M5 4Q5 1 8 3L21 11Q23 12 21 13L8 21Q5 23 5 20Z');
  Icono(oAcciones.acPause, Ambar, 'M5 4H10V20H5Z M14 4H19V20H14Z');
  Icono(oAcciones.acReset, Rojo,
    'M6 4H18Q20 4 20 6V18Q20 20 18 20H6Q4 20 4 18V6Q4 4 6 4Z');
  Icono(oAcciones.acTraceInto, Azul,
    'M10 2H14V10H19L12 17L5 10H10Z M4 19H20V22H4Z');
  Icono(oAcciones.acStepOver, Azul,
    'M2 14C2 4 14 1 20 9L23 6V15H14L17 12C14 6 6 8 6 14Z ' +
    'M15 19A3 3 0 1 1 9 19A3 3 0 1 1 15 19Z');
  Icono(oAcciones.acToggleBreak, Rojo,
    'M21 12A9 9 0 1 1 3 12A9 9 0 1 1 21 12Z');
  Icono(oAcciones.acAddWatch, Morado,
    'M1 10Q11 -4 23 10L21 12H17A6 6 0 1 0 11 16V18Q5 17 1 10Z ' +
    'M14 10A3 3 0 1 1 8 10A3 3 0 1 1 14 10Z ' + Mas);

  AEditor.MainMenu1.Images := oAcciones.ImageList1;
  if not Application.Icon.Empty then
    AEditor.Icon.Assign(Application.Icon);
  AEditor.ControlBar1.DisableAlign;
  try
    iIzquierda := 11;
    AEditor.ControlBar1.RowSize := iBoton + 4;
    Grupo(AEditor.ToolBar2);
    Grupo(AEditor.ToolBar4);
    Grupo(AEditor.ToolBar3);
    Grupo(AEditor.ToolBar1);
    TBarraScripter(AEditor.ControlBar1).ResetDockItems;
  finally
    AEditor.ControlBar1.EnableAlign;
  end;
  for i := 0 to AEditor.ComponentCount - 1 do
    if AEditor.Components[i] is TfmToolPalette then
    begin
      oPaleta := TfmToolPalette(AEditor.Components[i]);
      // Sin estilos, la VCL dibuja el signo +/- con el ancho y alto
      // de toda la paleta. La flecha respeta el área del encabezado.
      oPaleta.FPaletteButtons.ButtonOptions :=
        oPaleta.FPaletteButtons.ButtonOptions - [boUsePlusMinus];
      if Assigned(oPaleta.FPaletteButtons.Images) then
        oPaleta.FPaletteButtons.ButtonHeight := Max(
          oPaleta.FPaletteButtons.ButtonHeight,
          oPaleta.FPaletteButtons.Images.Height + oPaleta.ScaleValue(4));
      Dibujar(oPaleta.ToolBar1.Images, 0, Azul,
        'M3 3H10V10H3Z M14 3H21V10H14Z M3 14H10V21H3Z ' +
        'M14 14H21V21H14Z');
      Dibujar(oPaleta.ToolBar1.Images, 1, Azul,
        'M4 2L22 13H14L18 21L14 23L10 15L4 21Z');
      Dibujar(oPaleta.ToolBar1.Images, 2, Morado,
        'M2 4H22V6L14 14V20L10 22V14L2 6Z');
    end;
end;

class procedure TMenusScripter.VincularAccionesEditor(AEditor: TIDEEditorForm);
var
  oAcciones: TdmIDEActions;

  function AccionLocal(AAccion: TBasicAction): TBasicAction;
  var
    oAccion: TComponent;
  begin
    Result := AAccion;
    if Assigned(AAccion) and (AAccion.Owner is TdmIDEActions) and
      (AAccion.Owner <> oAcciones) then
    begin
      oAccion := oAcciones.FindComponent(AAccion.Name);
      if oAccion is TBasicAction then
        Result := TBasicAction(oAccion);
    end;
  end;

  procedure Vincular(AComponente: TComponent);
  var
    i: Integer;
  begin
    if AComponente is TMenuItem then
      TMenuItem(AComponente).Action := AccionLocal(TMenuItem(AComponente).Action)
    else if AComponente is TControl then
      TControlAccionScripter(AComponente).Action := AccionLocal(
        TControlAccionScripter(AComponente).Action);
    for i := 0 to AComponente.ComponentCount - 1 do
      Vincular(AComponente.Components[i]);
  end;

begin
  oAcciones := AEditor.IDEActions;
  // Con dos editores abiertos el DFM puede enlazar a las acciones del primero.
  Vincular(AEditor);
  PrepararBarraEditor(AEditor);
end;

class procedure TMenusScripter.AlCrearEditor(Sender: TObject);
var
  Editor: TIDEEditorForm;
begin
  Editor := Sender as TIDEEditorForm;
  VincularAccionesEditor(Editor);
  Traducir(Editor.File1, SArchivo);
  Traducir(Editor.Edit1, SEdicion);
  Traducir(Editor.View1, SVer);
  Traducir(Editor.Run1, SMenuEjecutar);
  Traducir(Editor.Project1, SProyecto);
  Traducir(Editor.Tools1, SHerramientas);

  Traducir(Editor.NewUnit1, SNuevaUnidad);
  Traducir(Editor.NewForm1, SNuevoFormulario);
  Traducir(Editor.Newproject1, SNuevoProyecto);
  Traducir(Editor.Openproject1, SAbrirProyecto);
  Traducir(Editor.Open1, SAgregarArchivo);
  Traducir(Editor.Removefromproject1, SQuitarArchivo);
  Traducir(Editor.Save1, SGuardar);
  Traducir(Editor.Saveas1, SGuardarComo);
  Traducir(Editor.Saveprojectas1, SGuardarProyectoComo);
  Traducir(Editor.Saveall1, SGuardarTodo);
  Traducir(Editor.Closefile1, SCerrarArchivo);
  Traducir(Editor.Closeall1, SCerrarTodo);
  Traducir(Editor.Exit1, SSalir);

  Traducir(Editor.Undo1, SDeshacer);
  Traducir(Editor.Redo1, SRehacer);
  Traducir(Editor.Cut1, SCortar);
  Traducir(Editor.Copy1, SCopiar);
  Traducir(Editor.Paste1, SPegar);
  Traducir(Editor.Delete1, SEliminar);
  Traducir(Editor.SelectAll1, SSeleccionarTodo);
  Traducir(Editor.Find1, SBuscar);
  Traducir(Editor.Replace1, SReemplazar);
  Traducir(Editor.Searchagain1, SBuscarSiguiente);
  Traducir(Editor.AligntoGrid1, SAlinearCuadricula);
  Traducir(Editor.BringtoFront1, STraerFrente);
  Traducir(Editor.SendtoBack1, SEnviarFondo);
  Traducir(Editor.Align1, SAlinear);
  Traducir(Editor.Size1, STamano);
  Traducir(Editor.TabOrder1, SOrdenTabulacion);
  Traducir(Editor.acLock1, SBloquear);

  Traducir(Editor.ObjectInspector1, SInspector);
  Traducir(Editor.ToolPalette1, SPaleta);
  Traducir(Editor.Watches1, SExpresiones);
  Traducir(Editor.LibraryBrowser1, SBibliotecas);
  Traducir(Editor.ToggleFormUnit1, SAlternarVista);

  Traducir(Editor.Run2, SEjecutar);
  Traducir(Editor.Compile1, SCompilar);
  Traducir(Editor.Stepover1, SPasoSinEntrar);
  Traducir(Editor.Traceinto1, SPasoEntrando);
  Traducir(Editor.Runtocursor1, SHastaCursor);
  Traducir(Editor.Rununtilreturn1, SHastaSalir);
  Traducir(Editor.Pause1, SPausar);
  Traducir(Editor.Scriptreset1, SReiniciar);
  Traducir(Editor.Addwatch1, SAnadirExpresion);
  Traducir(Editor.Togglebreakpoint1, SPuntoInterrupcion);

  Traducir(Editor.SelectMainUnit1, SUnidadPrincipal);
  Traducir(Editor.DesignerOptions1, SOpciones);

  Editor.IDEActions.acDesignerOptionsDlg.OnExecute := AbrirOpciones;
  Editor.IDEActions.acCompile.OnExecute := Compilar;
  LocalizarEditorTMS(Editor);
  TPieEditor.Crear(Editor);
  AdoptarMarcoDiseno(Editor.IDEFormDesignControl1);
  Editor.FLeftPanel.Width := Editor.ScaleValue(320);
  Editor.WindowState := TWindowState.wsMaximized;
  Editor.IDEActions.acUndo.OnUpdate := ActualizarHistorial;
  Editor.IDEActions.acRedo.OnUpdate := ActualizarHistorial;
end;

end.
