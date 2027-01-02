unit inLibEditorCodigoConsultoria;

interface

uses
  fIDEEditor, inLibParametrosIntf;

procedure InstalarEditorCodigoConsultoria(AEditor: TIDEEditorForm;
  const AParametros: IParametros = nil; ASoloLectura: Boolean = False);

implementation

uses
  System.Classes, System.Generics.Collections, System.Math, System.Types,
  System.SysUtils,
  Winapi.Windows, Winapi.D2D1,
  Vcl.ActnList, Vcl.AppEvnts, Vcl.Controls, Vcl.Graphics,
  atScript, IDEMain, SynEdit, SynEditTypes, SynHighlighterPas,
  SynEditMiscClasses, SynDWrite, SynCompletionProposal,
  inLibVariablesScripter, inLibColeccionesScripter, inLibAppParam,
  inLibEditorCodigoSkin, inLibFuenteInterfaz;

type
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
    FPropuesta: TSynCompletionProposal;
  public
    destructor Destroy; override;
  end;

  TEditorCodigoConsultoria = class(TComponent, IEditoresEstiloPascal)
  private
    FEditor: TIDEEditorForm;
    FIDE: TIDEEngine;
    FMemo: TIDEMemo;
    FMotor: TIDEScripter;
    FVariables: TVentanaVariablesScripter;
    FSoloLectura: Boolean;
    FEditores: TDictionary<TIDEProjectFile, TSynEdit>;
    FArchivo: TIDEProjectFile;
    FCodigo: TSynEdit;
    FAjustes: TAjustesEditorConsultoria;
    FSincronizando: Boolean;
    FLineaActiva: Integer;
    FAlCambiarArchivo, FAlCambiarVista, FAlCambiarTexto: TNotifyEvent;
    FAlDetenerse: TNotifyEvent;
    FAlMostrarCodigo: TIDEShowSourceEditorEvent;
    FAlCambiarEjecucion: TRunningChangeEvent;
    FAlDeshacer, FAlRehacer, FAlSeleccionarTodo: TNotifyEvent;
    FAlActualizarDeshacer, FAlActualizarRehacer, FAlAlternarPunto: TNotifyEvent;
    function EnCodigo: Boolean;
    function CrearEditor: TSynEdit;
    procedure ActualizarVista;
    procedure ActualizarTexto;
    procedure ActualizarPuntos;
    function PosicionEnMemo(const APosicion: TBufferCoord): TBufferCoord;
    procedure ActualizarCursor;
    procedure GuardarCursor;
    procedure CambiarArchivo(Sender: TObject);
    procedure CambiarVista(Sender: TObject);
    procedure MostrarCodigo(Sender: TObject; Columna, Fila: Integer);
    procedure CambiarEjecucion(Sender: TObject; AEjecutando: Boolean);
    procedure Detenerse(Sender: TObject);
    procedure OrdenVariables(ATecla: Word);
    procedure CambiarTextoTMS(Sender: TObject);
    procedure CambiarTextoSynEdit(Sender: TObject);
    procedure CambiarEstadoSynEdit(Sender: TObject;
      ACambios: TSynStatusChanges);
    procedure CompletarCodigo(ATipo: SynCompletionType; Sender: TObject;
      var ATexto: string; var AX, AY: Integer; var AMostrar: Boolean);
    procedure PintarPuntos(ADestino: ID2D1RenderTarget; ARect: TRect;
      const APrimeraFila, AUltimaFila: Integer;
      var APintarPredeterminado: Boolean);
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
    constructor Crear(AEditor: TIDEEditorForm; const AParametros: IParametros;
      ASoloLectura: Boolean);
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
      PARAMETRO_EDITOR_TAMANO_FUENTE, Result.TamanoFuente),
      EDITOR_TAMANO_FUENTE_MINIMO, EDITOR_TAMANO_FUENTE_MAXIMO);
    Result.Tabulacion := EnsureRange(AParametros.GetInt(
      PARAMETRO_EDITOR_TABULACION, Result.Tabulacion),
      EDITOR_TABULACION_MINIMA, EDITOR_TABULACION_MAXIMA);
    Result.Guia := EnsureRange(AParametros.GetInt(PARAMETRO_EDITOR_GUIA,
      Result.Guia), 0, EDITOR_GUIA_MAXIMA);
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
  FPropuesta.Free;
  FLineas.Free;
  inherited;
end;

constructor TEditorCodigoConsultoria.Crear(AEditor: TIDEEditorForm;
  const AParametros: IParametros; ASoloLectura: Boolean);
var
  oEventos: TApplicationEvents;
begin
  inherited Create(AEditor);
  FSoloLectura := ASoloLectura;
  FEditor := AEditor;
  FIDE := AEditor.Engine;
  FIDE.FreeNotification(Self);
  FMemo := AEditor.IDEMemo1;
  FAjustes := TAjustesEditorConsultoria.Leer(AParametros);
  FMemo.TabSize := FAjustes.Tabulacion;
  FMemo.FreeNotification(Self);
  FEditores := TDictionary<TIDEProjectFile, TSynEdit>.Create;
  FAlCambiarTexto := FMemo.OnChange;
  FMemo.OnChange := CambiarTextoTMS;
  FAlCambiarArchivo := AEditor.Engine.OnActiveFileChanged;
  FAlCambiarVista := AEditor.Engine.OnViewModeChanged;
  AEditor.Engine.OnActiveFileChanged := CambiarArchivo;
  AEditor.Engine.OnViewModeChanged := CambiarVista;
  FAlMostrarCodigo := FIDE.OnShowSourceEditor;
  FIDE.OnShowSourceEditor := MostrarCodigo;
  FAlCambiarEjecucion := AEditor.Engine.OnRunningChanged;
  AEditor.Engine.OnRunningChanged := CambiarEjecucion;
  FMotor := AEditor.Engine.Scripter;
  FMotor.FreeNotification(Self);
  FAlDetenerse := FMotor.OnSingleDebugHook;
  FVariables := TVentanaVariablesScripter.Crear(Self, FEditor, OrdenVariables);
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
  FVariables.Actualizar(FMotor);
end;

destructor TEditorCodigoConsultoria.Destroy;
begin
  FSincronizando := True;
  if Assigned(FIDE) and (TMethod(FIDE.OnShowSourceEditor).Data = Self) then
    FIDE.OnShowSourceEditor := FAlMostrarCodigo;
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
      FMemo := nil
    else if AComponent = FIDE then
      FIDE := nil;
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
var
  oBanda: TSynGutterBand;
  oPropuesta: TSynCompletionProposal;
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
  oBanda := Result.Gutter.Bands.Add as TSynGutterBand;
  oBanda.Kind := gbkCustom;
  oBanda.Width := 26;
  oBanda.Visible := True;
  oBanda.Index := Result.Gutter.Band[gbkLineNumbers].Index;
  oBanda.OnPaintLines := PintarPuntos;
  Result.WantTabs := not FSoloLectura;
  Result.TabWidth := FAjustes.Tabulacion;
  Result.WordWrap := FAjustes.AjustarLineas;
  Result.Options := Result.Options + [eoTabsToSpaces];
  if FAjustes.Sangria then
    Result.Options := Result.Options + [eoAutoIndent]
  else
    Result.Options := Result.Options - [eoAutoIndent];
  AplicarFuenteCodigo(Result.Font);
  Result.Font.Size := FAjustes.TamanoFuente;
  Result.Gutter.Font.Size := Max(9, Result.Font.Size - 3);
  AplicarSkinSynEdit(Result);
  if not FSoloLectura then
    Result.OnProcessCommand := FVariables.IntentarEditar;
  Result.OnChange := CambiarTextoSynEdit;
  Result.OnStatusChange := CambiarEstadoSynEdit;
  Result.OnGutterClick := PulsarMargen;
  Result.OnSpecialLineColors := ColorearLinea;
  TCodigoSynEdit(Result).FLineas := TLineasCodigoConsultoria.Crear(Result,
    Self);
  oPropuesta := TSynCompletionProposal.Create(Result);
  TCodigoSynEdit(Result).FPropuesta := oPropuesta;
  oPropuesta.Options := [scoLimitToMatchedText, scoUseInsertList,
    scoUseBuiltInTimer, scoCompleteWithTab, scoCompleteWithEnter];
  oPropuesta.TriggerChars := '.';
  oPropuesta.TimerInterval := 200;
  oPropuesta.OnExecute := CompletarCodigo;
  oPropuesta.Editor := Result;
end;

procedure TEditorCodigoConsultoria.CompletarCodigo(ATipo: SynCompletionType;
  Sender: TObject; var ATexto: string; var AX, AY: Integer;
  var AMostrar: Boolean);
var
  oPropuesta: TSynCompletionProposal;
begin
  AMostrar := False;
  if EnCodigo and not FCodigo.ReadOnly and not FMotor.Running and
     (Sender = TCodigoSynEdit(FCodigo).FPropuesta) then
  begin
    oPropuesta := TSynCompletionProposal(Sender);
    CargarSugerenciasScripter(FArchivo.Script, FCodigo.Lines.Text,
      FCodigo.RowColToCharIndex(FCodigo.CaretXY) + 1,
      oPropuesta.ItemList, oPropuesta.InsertList);
    AMostrar := oPropuesta.ItemList.Count > 0;
  end;
end;

procedure TEditorCodigoConsultoria.PintarPuntos(ADestino: ID2D1RenderTarget;
  ARect: TRect; const APrimeraFila, AUltimaFila: Integer;
  var APintarPredeterminado: Boolean);
var
  oPuntos: TatScriptBreaks;
  oPincel: ID2D1SolidColorBrush;
  oCirculo: TD2D1Ellipse;
  iCentro, iPunta: Single;
  i, iLinea, iFila: Integer;
begin
  APintarPredeterminado := False;
  if EnCodigo then
  begin
    oPuntos := FArchivo.Script.Breaks;
    oCirculo.Point.X := ARect.Left + ARect.Width / 4;
    oCirculo.RadiusX := Min(ARect.Width div 2, FCodigo.LineHeight) * 0.36;
    oCirculo.RadiusY := oCirculo.RadiusX;
    for i := 0 to oPuntos.Count - 1 do
    begin
      iLinea := oPuntos[i].Line;
      if not oPuntos[i].AutoDestroy and (iLinea > 0) and
        (iLinea <= FCodigo.Lines.Count) then
      begin
        iFila := FCodigo.LineToRow(iLinea);
        if (iFila >= APrimeraFila) and (iFila <= AUltimaFila) then
        begin
          if not Assigned(oPincel) then
            oPincel := TSynDWrite.SolidBrush(clRed);
          oCirculo.Point.Y := (iFila - FCodigo.TopLine + 0.5) *
            FCodigo.LineHeight;
          ADestino.FillEllipse(oCirculo, oPincel);
        end;
      end;
    end;
    if (FLineaActiva > 0) and (FLineaActiva <= FCodigo.Lines.Count) then
    begin
      iFila := FCodigo.LineToRow(FLineaActiva);
      if (iFila >= APrimeraFila) and (iFila <= AUltimaFila) then
      begin
        oPincel := TSynDWrite.SolidBrush(clGreen);
        iCentro := (iFila - FCodigo.TopLine + 0.5) * FCodigo.LineHeight;
        iPunta := ARect.Left + ARect.Width * 0.9;
        ADestino.DrawLine(D2D1PointF(ARect.Left + ARect.Width * 0.55,
          iCentro), D2D1PointF(iPunta, iCentro), oPincel, 2);
        ADestino.DrawLine(D2D1PointF(iPunta - oCirculo.RadiusX,
          iCentro - oCirculo.RadiusY), D2D1PointF(iPunta, iCentro), oPincel, 2);
        ADestino.DrawLine(D2D1PointF(iPunta - oCirculo.RadiusX,
          iCentro + oCirculo.RadiusY), D2D1PointF(iPunta, iCentro), oPincel, 2);
      end;
    end;
  end;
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

procedure TEditorCodigoConsultoria.MostrarCodigo(Sender: TObject;
  Columna, Fila: Integer);
var
  oArchivo: TIDEProjectFile;
begin
  if Assigned(FAlMostrarCodigo) then
    FAlMostrarCodigo(Sender, Columna, Fila)
  else
  begin
    oArchivo := FIDE.ActiveFile;
    if Assigned(oArchivo) then
      oArchivo.ViewMode := vmUnit;
  end;

  // TMS pide el salto sobre su memo. El editor visible es SynEdit.
  if Assigned(FMemo) and (Columna >= 0) and (Fila >= 0) then
  begin
    FMemo.SetCursor(Columna, Fila);
    ActualizarTexto;
    ActualizarCursor;
  end;
  if EnCodigo and FCodigo.CanFocus then
    FCodigo.SetFocus;
end;

procedure TEditorCodigoConsultoria.CambiarEjecucion(Sender: TObject;
  AEjecutando: Boolean);
var
  bHecho: Boolean;
begin
  if not AEjecutando then
    FVariables.Finalizar;
  if Assigned(FAlCambiarEjecucion) then
    FAlCambiarEjecucion(Sender, AEjecutando);
  bHecho := False;
  ActualizarDepurador(Sender, bHecho);
end;

procedure TEditorCodigoConsultoria.OrdenVariables(ATecla: Word);
begin
  if Assigned(FMotor) and FMotor.Running and FMotor.Paused then
    case ATecla of
      VK_F7: FMotor.DebugTraceIntoLine;
      VK_F8: FMotor.DebugStepOverLine;
      VK_F9: FEditor.IDEActions.acRun.Execute;
      VK_ESCAPE: FIDE.DebugReset;
    end;
end;

procedure TEditorCodigoConsultoria.Detenerse(Sender: TObject);
var
  bHecho: Boolean;
begin
  FVariables.Actualizar(FMotor);
  if Assigned(FAlDetenerse) then
    FAlDetenerse(Sender);
  if Assigned(FEditor.Engine.ActiveFile) and
    (FEditor.Engine.ActiveFile.ViewMode <> vmUnit) then
    FEditor.Engine.ActiveFile.ViewMode := vmUnit;
  if EnCodigo and FMemo.ActiveLineSettings.ShowActiveLine then
    FMemo.CurY := FMemo.ActiveLine;
  bHecho := False;
  ActualizarDepurador(Sender, bHecho);
end;

procedure TEditorCodigoConsultoria.ActualizarTexto;
var
  sTexto, sCodigo: string;
begin
  if EnCodigo and not FSincronizando then
  begin
    sTexto := FMemo.Lines.Text;
    // FZ-ISSUE-2726. TMS termina la última línea escrita con CRLF.
    // Recargar SynEdit solo por ese terminador reinicia cursor y deshacer.
    sCodigo := FCodigo.Lines.Text;
    if (sCodigo <> sTexto) and (sCodigo <> '') and
       not sCodigo.EndsWith(sLineBreak) then
      sCodigo := sCodigo + sLineBreak;
    if sCodigo <> sTexto then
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
    // FZ-ISSUE-2729. Change de TMS procesa los mensajes pendientes antes
    // de que SynEdit avance el cursor. Marca el cambio sin leer otra tecla.
    FIDE.ActiveFileModified;
  end;
end;

function TEditorCodigoConsultoria.PosicionEnMemo(
  const APosicion: TBufferCoord): TBufferCoord;
var
  iLineas: Integer;
begin
  Result := APosicion;
  iLineas := FMemo.Lines.Count;
  // SynEdit puede mostrar una línea vacía adicional al final del texto.
  if iLineas = 0 then
    Result := BufferCoord(1, 1)
  else if Result.Line > iLineas then
    Result := BufferCoord(Length(FMemo.Lines[iLineas - 1]) + 1, iLineas)
  else
  begin
    Result.Line := Max(1, Result.Line);
    Result.Char := Max(1, Result.Char);
  end;
end;

procedure TEditorCodigoConsultoria.GuardarCursor;
var
  oPosicion, oInicio, oFin: TBufferCoord;
begin
  if EnCodigo and not FSincronizando then
  begin
    oPosicion := PosicionEnMemo(FCodigo.CaretXY);
    oInicio := PosicionEnMemo(FCodigo.BlockBegin);
    oFin := PosicionEnMemo(FCodigo.BlockEnd);
    FMemo.CurY := oPosicion.Line - 1;
    FMemo.CurX := oPosicion.Char - 1;
    FMemo.SelStartX := oInicio.Char - 1;
    FMemo.SelStartY := oInicio.Line - 1;
    FMemo.SelEndX := oFin.Char - 1;
    FMemo.SelEndY := oFin.Line - 1;
  end;
end;

procedure TEditorCodigoConsultoria.ActualizarCursor;
var
  oPosicion, oInicio, oFin, oInicioActual, oFinActual: TBufferCoord;
begin
  if EnCodigo and not FSincronizando then
  begin
    oPosicion := PosicionEnMemo(BufferCoord(FMemo.CurX + 1, FMemo.CurY + 1));
    oInicio := PosicionEnMemo(BufferCoord(FMemo.SelStartX + 1,
      FMemo.SelStartY + 1));
    oFin := PosicionEnMemo(BufferCoord(FMemo.SelEndX + 1, FMemo.SelEndY + 1));
    oInicioActual := PosicionEnMemo(FCodigo.BlockBegin);
    oFinActual := PosicionEnMemo(FCodigo.BlockEnd);
    FSincronizando := True;
    try
      if oInicio <> oFin then
      begin
        if (PosicionEnMemo(FCodigo.CaretXY) <> oPosicion) or
           (oInicioActual <> oInicio) or (oFinActual <> oFin) then
          FCodigo.SetCaretAndSelection(oPosicion, oInicio, oFin);
      end
      else if (PosicionEnMemo(FCodigo.CaretXY) <> oPosicion) or
        (oInicioActual <> oFinActual) then
        FCodigo.CaretXY := oPosicion;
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
      FCodigo.InvalidateGutterBand(gbkCustom);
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
  i, iLinea: Integer;
begin
  if EnCodigo then
  begin
    FMemo.ClearBreakpoints;
    oPuntos := FEditor.Engine.ActiveScript.Breaks;
    for i := 0 to oPuntos.Count - 1 do
      if not oPuntos[i].AutoDestroy then
      begin
        iLinea := oPuntos[i].Line;
        if (iLinea > 0) and (iLinea <= FCodigo.Lines.Count) then
          FMemo.BreakPoint[iLinea - 1] := True;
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
  const AParametros: IParametros; ASoloLectura: Boolean);
begin
  TEditorCodigoConsultoria.Crear(AEditor, AParametros, ASoloLectura);
end;

end.
