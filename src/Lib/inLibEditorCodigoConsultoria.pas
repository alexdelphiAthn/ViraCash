unit inLibEditorCodigoConsultoria;

interface

uses
  fIDEEditor, inLibParametrosIntf;

procedure InstalarEditorCodigoConsultoria(AEditor: TIDEEditorForm;
  const AParametros: IParametros = nil);

implementation

uses
  System.Classes, System.Generics.Collections, System.Math, System.Types,
  Vcl.ActnList, Vcl.AppEvnts, Vcl.Controls, Vcl.Graphics, Vcl.ImgList,
  atScript, IDEMain, SynEdit, SynEditTypes, SynHighlighterPas,
  inLibAppParam, inLibEditorCodigoSkin, inLibFuenteInterfaz;

type
  TMemoConsultoria = class(TIDEMemo);
  TMarcaInterrupcion = class(TSynEditMark);
  TEditorCodigoConsultoria = class;

  TAjustesEditorConsultoria = record
    TamanoFuente, Tabulacion, Guia: Integer;
    NumerosLinea, Sangria, AjustarLineas: Boolean;
    class function Leer(const AParametros: IParametros):
      TAjustesEditorConsultoria; static;
  end;

  TLineasCodigoConsultoria = class(TSynEditPlugin)
  private
    FEnlace: TEditorCodigoConsultoria;
  protected
    procedure LinesInserted(FirstLine, Count: Integer); override;
    procedure LinesDeleted(FirstLine, Count: Integer); override;
  public
    constructor Crear(AEditor: TSynEdit; AEnlace: TEditorCodigoConsultoria);
  end;

  TCodigoSynEdit = class(TSynEdit)
  private
    FLineas: TLineasCodigoConsultoria;
  public
    destructor Destroy; override;
  end;

  TEditorCodigoConsultoria = class(TComponent, IEditoresEstiloPascal)
  private
    FEditor: TIDEEditorForm;
    FMemo: TIDEMemo;
    FMotor: TIDEScripter;
    FEditores: TDictionary<TIDEProjectFile, TSynEdit>;
    FArchivo: TIDEProjectFile;
    FCodigo: TSynEdit;
    FIconos: TImageList;
    FAjustes: TAjustesEditorConsultoria;
    FSincronizando: Boolean;
    FLineaActiva: Integer;
    FAlCambiarArchivo, FAlCambiarVista, FAlCambiarTexto: TNotifyEvent;
    FAlDetenerse: TNotifyEvent;
    FAlCambiarEjecucion: TRunningChangeEvent;
    FAlDeshacer, FAlRehacer, FAlSeleccionarTodo: TNotifyEvent;
    FAlActualizarDeshacer, FAlActualizarRehacer, FAlAlternarPunto: TNotifyEvent;
    function EnCodigo: Boolean;
    function CrearEditor: TSynEdit;
    procedure ActualizarVista;
    procedure ActualizarTexto;
    procedure ActualizarPuntos;
    procedure ActualizarCursor;
    procedure GuardarCursor;
    procedure CambiarArchivo(Sender: TObject);
    procedure CambiarVista(Sender: TObject);
    procedure CambiarEjecucion(Sender: TObject; AEjecutando: Boolean);
    procedure Detenerse(Sender: TObject);
    procedure CambiarTextoTMS(Sender: TObject);
    procedure CambiarTextoSynEdit(Sender: TObject);
    procedure CambiarEstadoSynEdit(Sender: TObject;
      ACambios: TSynStatusChanges);
    procedure ActualizarDepurador(Sender: TObject; var AHecho: Boolean);
    procedure MoverPuntos(AEditor: TCustomSynEdit; APrimera, ACantidad: Integer;
      AInsertar: Boolean);
    procedure AlternarPuntoDeRuptura(Sender: TObject);
    procedure PulsarMargen(Sender: TObject; ABoton: TMouseButton;
      AX, AY, ALinea: Integer; AMarca: TSynEditMark);
    procedure ColorearLinea(Sender: TObject; ALinea: Integer;
      var AEspecial: Boolean; var ATexto, AFondo: TColor);
    procedure Deshacer(Sender: TObject);
    procedure Rehacer(Sender: TObject);
    procedure SeleccionarTodo(Sender: TObject);
    procedure ActualizarDeshacer(Sender: TObject);
    procedure ActualizarRehacer(Sender: TObject);
  protected
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
  public
    constructor Crear(AEditor: TIDEEditorForm; const AParametros: IParametros);
    destructor Destroy; override;
  end;

class function TAjustesEditorConsultoria.Leer(const AParametros: IParametros):
  TAjustesEditorConsultoria;
begin
  Result.TamanoFuente := EDITOR_TAMANO_FUENTE_DEFECTO;
  Result.Tabulacion := EDITOR_TABULACION_DEFECTO;
  Result.Guia := EDITOR_GUIA_DEFECTO;
  Result.NumerosLinea := True;
  Result.Sangria := True;
  Result.AjustarLineas := False;
  if Assigned(AParametros) then
  begin
    Result.TamanoFuente := EnsureRange(AParametros.GetInt(
      PARAMETRO_EDITOR_TAMANO_FUENTE, Result.TamanoFuente), 8, 32);
    Result.Tabulacion := EnsureRange(AParametros.GetInt(
      PARAMETRO_EDITOR_TABULACION, Result.Tabulacion), 1, 8);
    Result.Guia := EnsureRange(AParametros.GetInt(PARAMETRO_EDITOR_GUIA,
      Result.Guia), 0, 1000);
    Result.NumerosLinea := AParametros.GetBool(PARAMETRO_EDITOR_NUMEROS_LINEA,
      Result.NumerosLinea);
    Result.Sangria := AParametros.GetBool(PARAMETRO_EDITOR_SANGRIA,
      Result.Sangria);
    Result.AjustarLineas := AParametros.GetBool(PARAMETRO_EDITOR_AJUSTAR_LINEAS,
      Result.AjustarLineas);
  end;
end;

constructor TLineasCodigoConsultoria.Crear(AEditor: TSynEdit;
  AEnlace: TEditorCodigoConsultoria);
begin
  inherited Create(AEditor, [phLinesInserted, phLinesDeleted]);
  FEnlace := AEnlace;
end;

procedure TLineasCodigoConsultoria.LinesInserted(FirstLine, Count: Integer);
begin
  FEnlace.MoverPuntos(Editor, FirstLine, Count, True);
end;

procedure TLineasCodigoConsultoria.LinesDeleted(FirstLine, Count: Integer);
begin
  FEnlace.MoverPuntos(Editor, FirstLine, Count, False);
end;

destructor TCodigoSynEdit.Destroy;
begin
  FLineas.Free;
  inherited;
end;

constructor TEditorCodigoConsultoria.Crear(AEditor: TIDEEditorForm;
  const AParametros: IParametros);
var
  oEventos: TApplicationEvents;
  oImagen: TBitmap;
begin
  inherited Create(AEditor);
  FEditor := AEditor;
  FMemo := AEditor.IDEMemo1;
  FAjustes := TAjustesEditorConsultoria.Leer(AParametros);
  FMemo.TabSize := FAjustes.Tabulacion;
  FMemo.FreeNotification(Self);
  FEditores := TDictionary<TIDEProjectFile, TSynEdit>.Create;
  FIconos := TImageList.Create(Self);
  oImagen := TBitmap.Create;
  try
    oImagen.SetSize(FIconos.Width, FIconos.Height);
    oImagen.Canvas.Brush.Color := clFuchsia;
    oImagen.Canvas.FillRect(Rect(0, 0, oImagen.Width, oImagen.Height));
    oImagen.Canvas.Brush.Color := clRed;
    oImagen.Canvas.Pen.Color := clMaroon;
    oImagen.Canvas.Ellipse(2, 2, oImagen.Width - 2, oImagen.Height - 2);
    FIconos.AddMasked(oImagen, clFuchsia);
  finally
    oImagen.Free;
  end;
  FAlCambiarTexto := FMemo.OnChange;
  FMemo.OnChange := CambiarTextoTMS;
  FAlCambiarArchivo := AEditor.Engine.OnActiveFileChanged;
  FAlCambiarVista := AEditor.Engine.OnViewModeChanged;
  AEditor.Engine.OnActiveFileChanged := CambiarArchivo;
  AEditor.Engine.OnViewModeChanged := CambiarVista;
  FAlCambiarEjecucion := AEditor.Engine.OnRunningChanged;
  AEditor.Engine.OnRunningChanged := CambiarEjecucion;
  FMotor := AEditor.Engine.Scripter;
  FMotor.FreeNotification(Self);
  FAlDetenerse := FMotor.OnSingleDebugHook;
  FMotor.OnSingleDebugHook := Detenerse;
  FAlDeshacer := AEditor.IDEActions.acUndo.OnExecute;
  FAlRehacer := AEditor.IDEActions.acRedo.OnExecute;
  FAlSeleccionarTodo := AEditor.IDEActions.acSelectAll.OnExecute;
  FAlActualizarDeshacer := AEditor.IDEActions.acUndo.OnUpdate;
  FAlActualizarRehacer := AEditor.IDEActions.acRedo.OnUpdate;
  FAlAlternarPunto := AEditor.IDEActions.acToggleBreak.OnExecute;
  AEditor.IDEActions.acUndo.OnExecute := Deshacer;
  AEditor.IDEActions.acRedo.OnExecute := Rehacer;
  AEditor.IDEActions.acSelectAll.OnExecute := SeleccionarTodo;
  AEditor.IDEActions.acUndo.OnUpdate := ActualizarDeshacer;
  AEditor.IDEActions.acRedo.OnUpdate := ActualizarRehacer;
  AEditor.IDEActions.acToggleBreak.OnExecute := AlternarPuntoDeRuptura;
  oEventos := TApplicationEvents.Create(Self);
  oEventos.OnIdle := ActualizarDepurador;
  ActualizarVista;
end;

destructor TEditorCodigoConsultoria.Destroy;
begin
  FSincronizando := True;
  if Assigned(FMemo) then
    FMemo.OnChange := FAlCambiarTexto;
  if Assigned(FMotor) then
    FMotor.OnSingleDebugHook := FAlDetenerse;
  if Assigned(FMemo) and Assigned(FEditor.Engine) and
    (FEditor.Engine.Memo = FMemo) then
  begin
    FEditor.Engine.OnActiveFileChanged := FAlCambiarArchivo;
    FEditor.Engine.OnViewModeChanged := FAlCambiarVista;
    FEditor.Engine.OnRunningChanged := FAlCambiarEjecucion;
  end;
  FEditores.Free;
  FEditores := nil;
  inherited;
end;

procedure TEditorCodigoConsultoria.Notification(AComponent: TComponent;
  Operation: TOperation);
var
  oEntrada: TPair<TIDEProjectFile, TSynEdit>;
  oArchivo: TIDEProjectFile;
begin
  inherited;
  if Operation = opRemove then
  begin
    if AComponent = FMotor then
      FMotor := nil
    else if AComponent = FMemo then
      FMemo := nil;
    if AComponent = FCodigo then
      FCodigo := nil;
    if Assigned(FEditores) and (AComponent is TSynEdit) then
    begin
      oArchivo := nil;
      for oEntrada in FEditores do
        if oEntrada.Value = AComponent then
        begin
          oArchivo := oEntrada.Key;
          Break;
        end;
      if Assigned(oArchivo) then
        FEditores.Remove(oArchivo);
    end;
  end;
end;

function TEditorCodigoConsultoria.EnCodigo: Boolean;
begin
  Result := Assigned(FEditor.Engine) and Assigned(FMemo) and
    Assigned(FMotor) and Assigned(FCodigo) and
    Assigned(FArchivo) and (FArchivo = FEditor.Engine.ActiveFile) and
    (FArchivo.ViewMode = vmUnit);
end;

function TEditorCodigoConsultoria.CrearEditor: TSynEdit;
begin
  Result := TCodigoSynEdit.Create(Self);
  Result.FreeNotification(Self);
  Result.Visible := False;
  Result.Parent := FMemo.Parent;
  Result.Align := alClient;
  Result.Highlighter := TSynPasSyn.Create(Result);
  Result.Gutter.ShowLineNumbers := FAjustes.NumerosLinea;
  Result.Gutter.AutoSize := True;
  Result.RightEdge := FAjustes.Guia;
  Result.BookMarkOptions.BookmarkImages := FIconos;
  Result.TabWidth := FAjustes.Tabulacion;
  Result.WordWrap := FAjustes.AjustarLineas;
  Result.Options := Result.Options + [eoTabsToSpaces];
  if FAjustes.Sangria then
    Result.Options := Result.Options + [eoAutoIndent]
  else
    Result.Options := Result.Options - [eoAutoIndent];
  AplicarFuenteCodigo(Result.Font);
  Result.Font.Size := FAjustes.TamanoFuente;
  AplicarSkinSynEdit(Result);
  Result.OnChange := CambiarTextoSynEdit;
  Result.OnStatusChange := CambiarEstadoSynEdit;
  Result.OnGutterClick := PulsarMargen;
  Result.OnSpecialLineColors := ColorearLinea;
  TCodigoSynEdit(Result).FLineas := TLineasCodigoConsultoria.Crear(Result,
    Self);
end;

procedure TEditorCodigoConsultoria.ActualizarVista;
var
  oArchivo: TIDEProjectFile;
  oCodigo: TSynEdit;
  aArchivos: TArray<TIDEProjectFile>;
  i: Integer;
  bExiste, bEnfocar: Boolean;
begin
  if not Assigned(FEditor.Engine) or not Assigned(FMemo) or
    not Assigned(FMotor) then
    Exit;
  oArchivo := FEditor.Engine.ActiveFile;
  bEnfocar := FMemo.Focused;
  if FArchivo <> oArchivo then
  begin
    if Assigned(FCodigo) then
      FCodigo.Visible := False;
    FCodigo := nil;
    FArchivo := oArchivo;
    aArchivos := FEditores.Keys.ToArray;
    for oArchivo in aArchivos do
    begin
      bExiste := False;
      for i := 0 to FEditor.Engine.Files.Count - 1 do
        if FEditor.Engine.Files[i] = oArchivo then
        begin
          bExiste := True;
          Break;
        end;
      if not bExiste and FEditores.TryGetValue(oArchivo, oCodigo) then
      begin
        FEditores.Remove(oArchivo);
        oCodigo.Free;
      end;
    end;
  end;
  if Assigned(FArchivo) and (FArchivo.ViewMode = vmUnit) then
  begin
    if not FEditores.TryGetValue(FArchivo, FCodigo) then
    begin
      FCodigo := CrearEditor;
      FEditores.Add(FArchivo, FCodigo);
    end;
    ActualizarTexto;
    ActualizarCursor;
    ActualizarPuntos;
    FCodigo.ReadOnly := FMemo.ReadOnly or FMotor.Running;
    FCodigo.Visible := True;
    FCodigo.BringToFront;
    if bEnfocar and FCodigo.CanFocus then
      FCodigo.SetFocus;
  end
  else if Assigned(FCodigo) then
    FCodigo.Visible := False;
end;

procedure TEditorCodigoConsultoria.CambiarArchivo(Sender: TObject);
begin
  if Assigned(FAlCambiarArchivo) then
    FAlCambiarArchivo(Sender);
  ActualizarVista;
end;

procedure TEditorCodigoConsultoria.CambiarVista(Sender: TObject);
begin
  if Assigned(FAlCambiarVista) then
    FAlCambiarVista(Sender);
  ActualizarVista;
end;

procedure TEditorCodigoConsultoria.CambiarEjecucion(Sender: TObject;
  AEjecutando: Boolean);
var
  bHecho: Boolean;
begin
  if Assigned(FAlCambiarEjecucion) then
    FAlCambiarEjecucion(Sender, AEjecutando);
  bHecho := False;
  ActualizarDepurador(Sender, bHecho);
end;

procedure TEditorCodigoConsultoria.Detenerse(Sender: TObject);
var
  bHecho: Boolean;
begin
  if Assigned(FAlDetenerse) then
    FAlDetenerse(Sender);
  if Assigned(FEditor.Engine.ActiveFile) and
    (FEditor.Engine.ActiveFile.ViewMode <> vmUnit) then
    FEditor.Engine.ActiveFile.ViewMode := vmUnit;
  bHecho := False;
  ActualizarDepurador(Sender, bHecho);
end;

procedure TEditorCodigoConsultoria.ActualizarTexto;
var
  sTexto: string;
begin
  if EnCodigo and not FSincronizando then
  begin
    sTexto := FMemo.Lines.Text;
    if FCodigo.Lines.Text <> sTexto then
    begin
      FSincronizando := True;
      try
        FCodigo.Lines.Text := sTexto;
      finally
        FSincronizando := False;
      end;
    end;
  end;
end;

procedure TEditorCodigoConsultoria.CambiarTextoTMS(Sender: TObject);
begin
  if Assigned(FAlCambiarTexto) then
    FAlCambiarTexto(Sender);
  ActualizarTexto;
end;

procedure TEditorCodigoConsultoria.CambiarTextoSynEdit(Sender: TObject);
begin
  if EnCodigo and (Sender = FCodigo) and not FSincronizando then
  begin
    FSincronizando := True;
    FMemo.BeginUpdate;
    try
      FMemo.Lines.Text := FCodigo.Lines.Text;
    finally
      FMemo.EndUpdate;
      FSincronizando := False;
    end;
    GuardarCursor;
    ActualizarPuntos;
    // Notifica a TMS después de actualizar su texto y la posición del cursor.
    TMemoConsultoria(FMemo).Change;
  end;
end;

procedure TEditorCodigoConsultoria.GuardarCursor;
begin
  if EnCodigo and not FSincronizando then
  begin
    FMemo.CurY := FCodigo.CaretY - 1;
    FMemo.CurX := FCodigo.CaretX - 1;
    FMemo.SelStartX := FCodigo.BlockBegin.Char - 1;
    FMemo.SelStartY := FCodigo.BlockBegin.Line - 1;
    FMemo.SelEndX := FCodigo.BlockEnd.Char - 1;
    FMemo.SelEndY := FCodigo.BlockEnd.Line - 1;
  end;
end;

procedure TEditorCodigoConsultoria.ActualizarCursor;
var
  oPosicion, oInicio, oFin: TBufferCoord;
begin
  if EnCodigo and not FSincronizando then
  begin
    oPosicion := BufferCoord(FMemo.CurX + 1, FMemo.CurY + 1);
    oInicio := BufferCoord(FMemo.SelStartX + 1, FMemo.SelStartY + 1);
    oFin := BufferCoord(FMemo.SelEndX + 1, FMemo.SelEndY + 1);
    FSincronizando := True;
    try
      if FCodigo.CaretXY <> oPosicion then
        FCodigo.CaretXY := oPosicion;
      if FMemo.SelLength > 0 then
      begin
        if FCodigo.BlockBegin <> oInicio then
          FCodigo.BlockBegin := oInicio;
        if FCodigo.BlockEnd <> oFin then
          FCodigo.BlockEnd := oFin;
      end
      else if FCodigo.SelAvail then
      begin
        FCodigo.BlockBegin := FCodigo.CaretXY;
        FCodigo.BlockEnd := FCodigo.CaretXY;
      end;
    finally
      FSincronizando := False;
    end;
  end;
end;

procedure TEditorCodigoConsultoria.CambiarEstadoSynEdit(Sender: TObject;
  ACambios: TSynStatusChanges);
begin
  if (Sender = FCodigo) and
    (ACambios * [scAll, scCaretX, scCaretY, scSelection] <> []) then
    GuardarCursor;
end;

procedure TEditorCodigoConsultoria.ActualizarDepurador(Sender: TObject;
  var AHecho: Boolean);
var
  iLinea: Integer;
begin
  if EnCodigo and not FSincronizando then
  begin
    ActualizarTexto;
    FCodigo.ReadOnly := FMemo.ReadOnly or FMotor.Running;
    ActualizarCursor;
    if FMemo.Focused and FCodigo.CanFocus then
      FCodigo.SetFocus;
    iLinea := 0;
    if FMemo.ActiveLineSettings.ShowActiveLine then
      iLinea := FMemo.ActiveLine + 1;
    if iLinea <> FLineaActiva then
    begin
      if FLineaActiva > 0 then
        FCodigo.InvalidateLine(FLineaActiva);
      FLineaActiva := iLinea;
      if FLineaActiva > 0 then
        FCodigo.InvalidateLine(FLineaActiva);
    end;
  end;
end;

procedure TEditorCodigoConsultoria.MoverPuntos(AEditor: TCustomSynEdit;
  APrimera, ACantidad: Integer; AInsertar: Boolean);
var
  oPuntos: TatScriptBreaks;
  oPunto: TatScriptBreak;
  i: Integer;
begin
  if EnCodigo and (AEditor = FCodigo) and not FSincronizando then
  begin
    oPuntos := FEditor.Engine.ActiveScript.Breaks;
    for i := oPuntos.Count - 1 downto 0 do
    begin
      oPunto := oPuntos[i];
      if not oPunto.AutoDestroy and (oPunto.Line > APrimera) then
      begin
        if AInsertar then
          oPunto.Line := oPunto.Line + ACantidad
        else if oPunto.Line > APrimera + ACantidad then
          oPunto.Line := oPunto.Line - ACantidad
        else
          oPunto.Free;
      end;
    end;
  end;
end;

procedure TEditorCodigoConsultoria.ActualizarPuntos;
var
  oPuntos: TatScriptBreaks;
  oMarca: TMarcaInterrupcion;
  i, iLinea: Integer;
begin
  if EnCodigo then
  begin
    for i := FCodigo.Marks.Count - 1 downto 0 do
      if FCodigo.Marks[i] is TMarcaInterrupcion then
        FCodigo.Marks.Delete(i);
    FMemo.ClearBreakpoints;
    oPuntos := FEditor.Engine.ActiveScript.Breaks;
    for i := 0 to oPuntos.Count - 1 do
      if not oPuntos[i].AutoDestroy then
      begin
        iLinea := oPuntos[i].Line;
        if (iLinea > 0) and (iLinea <= FCodigo.Lines.Count) then
        begin
          FMemo.BreakPoint[iLinea - 1] := True;
          oMarca := TMarcaInterrupcion.Create(FCodigo);
          oMarca.Line := iLinea;
          oMarca.InternalImage := False;
          oMarca.ImageIndex := 0;
          oMarca.BookmarkNumber := -1;
          oMarca.Visible := True;
          FCodigo.Marks.Add(oMarca);
        end;
      end;
    FCodigo.Invalidate;
  end;
end;

procedure TEditorCodigoConsultoria.AlternarPuntoDeRuptura(Sender: TObject);
begin
  if EnCodigo then
    PulsarMargen(FCodigo, mbLeft, 0, 0, FCodigo.CaretY, nil)
  else if Assigned(FAlAlternarPunto) then
    FAlAlternarPunto(Sender);
end;

procedure TEditorCodigoConsultoria.PulsarMargen(Sender: TObject;
  ABoton: TMouseButton; AX, AY, ALinea: Integer; AMarca: TSynEditMark);
begin
  if EnCodigo and (Sender = FCodigo) and (ABoton = mbLeft) and
    (ALinea > 0) and (ALinea <= FCodigo.Lines.Count) then
  begin
    FEditor.Engine.DebugToggleBreak(ALinea);
    ActualizarPuntos;
  end;
end;

procedure TEditorCodigoConsultoria.ColorearLinea(Sender: TObject;
  ALinea: Integer; var AEspecial: Boolean; var ATexto, AFondo: TColor);
begin
  if EnCodigo and (Sender = FCodigo) and
    FMemo.ActiveLineSettings.ShowActiveLine and (ALinea = FMemo.ActiveLine + 1)
  then
  begin
    AEspecial := True;
    ATexto := FMemo.ActiveLineSettings.ActiveLineTextColor;
    AFondo := FMemo.ActiveLineSettings.ActiveLineColor;
  end;
end;

procedure TEditorCodigoConsultoria.Deshacer(Sender: TObject);
begin
  if EnCodigo then
    FCodigo.Undo
  else if Assigned(FAlDeshacer) then
    FAlDeshacer(Sender);
end;

procedure TEditorCodigoConsultoria.Rehacer(Sender: TObject);
begin
  if EnCodigo then
    FCodigo.Redo
  else if Assigned(FAlRehacer) then
    FAlRehacer(Sender);
end;

procedure TEditorCodigoConsultoria.SeleccionarTodo(Sender: TObject);
begin
  if EnCodigo then
    FCodigo.SelectAll
  else if Assigned(FAlSeleccionarTodo) then
    FAlSeleccionarTodo(Sender);
end;

procedure TEditorCodigoConsultoria.ActualizarDeshacer(Sender: TObject);
begin
  if Assigned(FAlActualizarDeshacer) then
    FAlActualizarDeshacer(Sender);
  if EnCodigo then
    TAction(Sender).Enabled := FCodigo.CanUndo;
end;

procedure TEditorCodigoConsultoria.ActualizarRehacer(Sender: TObject);
begin
  if Assigned(FAlActualizarRehacer) then
    FAlActualizarRehacer(Sender);
  if EnCodigo then
    TAction(Sender).Enabled := FCodigo.CanRedo;
end;

procedure InstalarEditorCodigoConsultoria(AEditor: TIDEEditorForm;
  const AParametros: IParametros);
begin
  TEditorCodigoConsultoria.Crear(AEditor, AParametros);
end;

end.
