unit inLibVariablesScripter;

interface

uses
  System.Classes, System.Generics.Collections, Vcl.Forms, Vcl.ExtCtrls,
  Vcl.Controls, Vcl.ComCtrls, cxListView, atScript, SynEdit, SynEditTypes,
  SynEditKeyCmds;

type
  TOrdenDepuracion = procedure(ATecla: Word) of object;

  TVentanaVariablesScripter = class(TForm)
  private
    FLista: TcxListView;
    FBarra: TPanel;
    FOrden: TOrdenDepuracion;
    FAnterior: TDictionary<string, string>;
    FLocal, FGlobal, FParametro, FVariables, FRutina: string;
    FEnPausa, FColocada: Boolean;
    FEditor: TSynEdit;
    FComando: TSynEditorCommand;
    FTecla: WideChar;
    FInicio, FFin, FCursor: TBufferCoord;
    FCodigo: string;
    FRetardo: TTimer;
    procedure AgregarVariables(AVariables: TatVariablesInfo);
    procedure PintarValor(Sender: TCustomListView; AFila: TListItem;
      AColumna: Integer; AEstado: TCustomDrawState;
      var APredeterminado: Boolean);
    procedure Pulsar(Sender: TObject);
    procedure Tecla(Sender: TObject; var ATecla: Word; AEstado: TShiftState);
    procedure TrasPausa(Sender: TObject);
    procedure Abrir;
  protected
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
  public
    constructor Crear(AOwner: TComponent; AVentana: TCustomForm;
      AOrden: TOrdenDepuracion);
    destructor Destroy; override;
    procedure Actualizar(AMotor: TatCustomScripter);
    procedure Finalizar;
    procedure IntentarEditar(Sender: TObject; var AComando: TSynEditorCommand;
      var ACaracter: WideChar; ADatos: Pointer);
  end;

implementation

uses
  System.UITypes, System.SysUtils, System.Variants, System.Math,
  System.RegularExpressions, inLibColeccionesScripter,
  Winapi.Windows, Vcl.Graphics, Vcl.Dialogs, cxButtons, inLibIdiomaConsultoria;

function TipoLegible(const ATipo: string): string;
begin
  Result := TRegEx.Replace(ATipo, '^(TLista|TArray)_(\w+)_$',
    '$1<$2>', [roIgnoreCase]);
  Result := TRegEx.Replace(Result, '^TDictionary_([^_]+)_(\w+)_$',
    'TDictionary<$1, $2>', [roIgnoreCase]);
  if Result = '' then
    Result := 'Variant';
end;

function Escalar(const AValor: Variant): string;
begin
  if VarIsNull(AValor) then
    Result := 'Null'
  else if VarIsEmpty(AValor) then
    Result := '∅'
  else if VarIsArray(AValor) then
    Result := '[…]'
  else if VarIsStr(AValor) then
    Result := QuotedStr(VarToStr(AValor).Replace(#13, '\r')
      .Replace(#10, '\n').Replace(#9, '\t'))
  else if VarType(AValor) = varBoolean then
    Result := BoolToStr(AValor, True)
  else if VarIsNumeric(AValor) or (VarType(AValor) = varDate) then
    Result := VarToStr(AValor)
  else
    Result := VarTypeAsText(VarType(AValor));
  if Length(Result) > 512 then
    Result := Copy(Result, 1, 511) + '…';
end;

function ValorVisible(AVariable: TatVariableInfo): string;
var
  vValor: Variant;
  i, iInicio, iFin: Integer;
begin
  // Leer el marco activo sin evaluar expresiones ni invocar métodos.
  vValor := atScript.ToVariant(AVariable.Value);
  if VarIsArray(vValor) and (VarArrayDimCount(vValor) = 1) then
  begin
    iInicio := VarArrayLowBound(vValor, 1);
    iFin := VarArrayHighBound(vValor, 1);
    Result := '[';
    for i := iInicio to Min(iFin, iInicio + 7) do
    begin
      if i > iInicio then
        Result := Result + ', ';
      Result := Result + Escalar(vValor[i]);
    end;
    if iFin - iInicio >= 8 then
      Result := Result + ', …';
    Result := Result + '] (' + IntToStr(iFin - iInicio + 1) + ')';
  end
  else if Assigned(AVariable.DeclaredClass) and VarIsOrdinal(vValor) then
  begin
    // Una referencia puede sobrevivir a Free. No desreferenciarla.
    if vValor = 0 then
      Result := 'nil'
    else
    begin
      Result := ResumenColeccion(AVariable, NativeUInt(vValor));
      if Result = '' then
        Result := '$' + IntToHex(NativeUInt(vValor), SizeOf(Pointer) * 2);
    end;
  end
  else
    Result := Escalar(vValor);
end;

constructor TVentanaVariablesScripter.Crear(AOwner: TComponent;
  AVentana: TCustomForm; AOrden: TOrdenDepuracion);

  procedure Columna(const ATitulo: string; AAncho: Integer);
  var
    oColumna: TListColumn;
  begin
    oColumna := FLista.Columns.Add;
    oColumna.Caption := TextoConsultoria(ATitulo);
    oColumna.Width := ScaleValue(AAncho);
  end;

  procedure Boton(const ATitulo: string; ATecla: Word; AX, AAncho: Integer);
  var
    oBoton: TcxButton;
  begin
    oBoton := TcxButton.Create(Self);
    oBoton.Parent := FBarra;
    oBoton.SetBounds(ScaleValue(AX), ScaleValue(4), ScaleValue(AAncho),
      ScaleValue(28));
    oBoton.Caption := TextoConsultoria(ATitulo);
    oBoton.Tag := ATecla;
    oBoton.OnClick := Pulsar;
  end;

begin
  inherited CreateNew(AOwner);
  PopupMode := pmExplicit;
  PopupParent := AVentana;
  BorderStyle := bsSizeToolWin;
  BorderIcons := [biSystemMenu];
  Position := poDesigned;
  KeyPreview := True;
  OnKeyDown := Tecla;
  ClientWidth := ScaleValue(606);
  ClientHeight := ScaleValue(254);
  Constraints.MinWidth := ScaleValue(482);
  Constraints.MinHeight := ScaleValue(150);
  FOrden := AOrden;
  FAnterior := TDictionary<string, string>.Create;
  FLocal := TextoConsultoria('Local');
  FGlobal := TextoConsultoria('Global');
  FParametro := TextoConsultoria('Parámetro');
  FVariables := TextoConsultoria('Variables');
  FBarra := TPanel.Create(Self);
  FBarra.Parent := Self;
  FBarra.BevelOuter := bvNone;
  FBarra.Align := alTop;
  FBarra.Height := ScaleValue(36);
  Boton('Entrar (F7)', VK_F7, 4, 105);
  Boton('Paso (F8)', VK_F8, 113, 105);
  Boton('Continuar (F9)', VK_F9, 222, 138);
  Boton('Detener', VK_ESCAPE, 364, 98);
  FLista := TcxListView.Create(Self);
  FLista.Parent := Self;
  FLista.Align := alClient;
  FLista.ViewStyle := vsReport;
  FLista.ReadOnly := True;
  FLista.RowSelect := True;
  FLista.ColumnClick := False;
  FLista.HideSelection := False;
  FLista.OnCustomDrawSubItem := PintarValor;
  Columna('Nombre', 124);
  Columna('Valor', 208);
  Columna('Tipo', 148);
  Columna('Ámbito de variable', 98);
  FRetardo := TTimer.Create(Self);
  FRetardo.Enabled := False;
  FRetardo.Interval := 50;
  FRetardo.OnTimer := TrasPausa;
end;

destructor TVentanaVariablesScripter.Destroy;
begin
  FAnterior.Free;
  inherited;
end;

procedure TVentanaVariablesScripter.PintarValor(Sender: TCustomListView;
  AFila: TListItem; AColumna: Integer; AEstado: TCustomDrawState;
  var APredeterminado: Boolean);
begin
  if (AColumna = 1) and Assigned(AFila.Data) then
    Sender.Canvas.Font.Style := Sender.Canvas.Font.Style + [fsBold]
  else
    Sender.Canvas.Font.Style := Sender.Canvas.Font.Style - [fsBold];
end;

procedure TVentanaVariablesScripter.Pulsar(Sender: TObject);
begin
  if FEnPausa then
    FOrden(TcxButton(Sender).Tag);
end;

procedure TVentanaVariablesScripter.Tecla(Sender: TObject;
  var ATecla: Word; AEstado: TShiftState);
begin
  if FEnPausa and (AEstado = []) and (ATecla in [VK_F7, VK_F8, VK_F9]) then
  begin
    FOrden(ATecla);
    ATecla := 0;
  end
  else if (ATecla = VK_ESCAPE) and (AEstado = []) then
  begin
    ATecla := 0;
    Hide;
  end;
end;

procedure TVentanaVariablesScripter.Abrir;
var
  oArea: TRect;
  hActiva: HWND;
begin
  if not FColocada then
  begin
    oArea := PopupParent.Monitor.WorkareaRect;
    Left := Max(oArea.Left, Min(PopupParent.BoundsRect.Right, oArea.Right) -
      Width - ScaleValue(18));
    Top := Max(oArea.Top, Min(PopupParent.BoundsRect.Bottom, oArea.Bottom) -
      Height - ScaleValue(60));
    FColocada := True;
  end;
  hActiva := GetActiveWindow;
  Show;
  if hActiva = PopupParent.Handle then
    SetActiveWindow(hActiva);
end;

procedure TVentanaVariablesScripter.AgregarVariables(
  AVariables: TatVariablesInfo);
var
  i: Integer;
  oVariable: TatVariableInfo;
  oFila: TListItem;
  sValor, sAmbito, sClave, sAnterior: string;
begin
  for i := 0 to AVariables.Count - 1 do
  begin
    oVariable := AVariables[i];
    if not oVariable.Internal and (oVariable.VarName <> '') then
    begin
      if oVariable.Global then
        sAmbito := FGlobal
      else if oVariable.ArgIndex >= 0 then
        sAmbito := FParametro
      else
        sAmbito := FLocal;
      try
        sValor := ValorVisible(oVariable);
      except
        on E: Exception do
          sValor := '<' + E.Message + '>';
      end;
      oFila := FLista.Items.Add;
      sClave := sAmbito + '.' + oVariable.VarName;
      if not oVariable.Global then
        sClave := FRutina + '.' + sClave;
      if FAnterior.TryGetValue(sClave, sAnterior) and
        (sAnterior <> sValor) then
        oFila.Data := Self;
      FAnterior.AddOrSetValue(sClave, sValor);
      oFila.Caption := oVariable.VarName;
      oFila.SubItems.Add(sValor);
      oFila.SubItems.Add(TipoLegible(oVariable.TypeDecl));
      oFila.SubItems.Add(sAmbito);
    end;
  end;
end;

procedure TVentanaVariablesScripter.Actualizar(AMotor: TatCustomScripter);
var
  oUnidad: TatScript;
  oRutina: TatRoutineInfo;
  oMaquina: TatVirtualMachine;
  sTitulo: string;
begin
  FEnPausa := Assigned(AMotor) and AMotor.Running and AMotor.Paused;
  FBarra.Enabled := FEnPausa;
  FRetardo.Enabled := False;
  FRetardo.Interval := 60;
  if FEnPausa then
  begin
    oUnidad := AMotor.CurrentScript;
    oMaquina := oUnidad.VirtualMachine;
    FRutina := '';
    sTitulo := FVariables;
    FLista.Items.BeginUpdate;
    try
      FLista.Items.Clear;
      if Assigned(oMaquina.PrepareInstruction) then
      begin
        oRutina := oUnidad.ScriptInfo.RoutineByName(
          oMaquina.PrepareInstruction^.vString);
        if Assigned(oRutina) then
        begin
          FRutina := oRutina.Name;
          if not oRutina.Internal and
            (oRutina <> oUnidad.ScriptInfo.MainRoutine) then
            sTitulo := sTitulo + '  ·  ' + FRutina;
          AgregarVariables(oRutina.Variables);
        end;
        AgregarVariables(oUnidad.ScriptInfo.Globals);
      end;
    finally
      FLista.Items.EndUpdate;
    end;
    if AMotor.DebugExecutionLine > 0 then
      sTitulo := sTitulo + '  ·  ' + Format(TextoConsultoria('Línea %d'),
        [AMotor.DebugExecutionLine]);
    Caption := sTitulo;
    if not Visible then
    begin
      if PopupParent.Showing then
        Abrir
      else
        FRetardo.Enabled := True;
    end;
  end
  else if Visible then
  begin
    // Un paso suele detenerse de nuevo antes de que venza el temporizador.
    FLista.Items.Clear;
    FRetardo.Enabled := True;
  end;
end;

procedure TVentanaVariablesScripter.Finalizar;
begin
  FEnPausa := False;
  FRetardo.Enabled := False;
  Hide;
  FLista.Items.Clear;
  FAnterior.Clear;
  Caption := FVariables;
  FRetardo.Interval := 1;
  FRetardo.Enabled := Assigned(FEditor);
end;

procedure TVentanaVariablesScripter.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  if (Operation = opRemove) and (AComponent = FEditor) then
  begin
    FEditor := nil;
    FCodigo := '';
  end;
  inherited;
end;

procedure TVentanaVariablesScripter.TrasPausa(Sender: TObject);
var
  oEditor: TSynEdit;
begin
  FRetardo.Enabled := False;
  if FEnPausa then
  begin
    if PopupParent.Showing and not Visible then
      Abrir;
  end
  else
  begin
    Hide;
    oEditor := FEditor;
    FEditor := nil;
    if Assigned(oEditor) then
    begin
      oEditor.RemoveFreeNotification(Self);
      if oEditor.Showing and not oEditor.ReadOnly and
        (oEditor.Lines.Text = FCodigo) then
      begin
        oEditor.SetCaretAndSelection(FCursor, FInicio, FFin);
        oEditor.CommandProcessor(FComando, FTecla, nil);
      end;
      FCodigo := '';
    end;
  end;
end;

procedure TVentanaVariablesScripter.IntentarEditar(Sender: TObject;
  var AComando: TSynEditorCommand; var ACaracter: WideChar; ADatos: Pointer);
const
  Pregunta = '¿Detener la depuración para editar y recompilar?';
  Aviso = 'La próxima ejecución empezará desde el principio.';
var
  oEditor: TSynEdit;
  iComando: TSynEditorCommand;
begin
  oEditor := TSynEdit(Sender);
  if FEnPausa and oEditor.ReadOnly and not Assigned(FEditor) and
    (AComando >= ecEditCommandFirst) and (AComando <= ecMoveLineDown) and
    (AComando <> ecAutoCompletion) and
    ((AComando <> ecChar) or (ACaracter >= #32)) then
  begin
    iComando := AComando;
    AComando := ecNone;
    if MessageDlg(TextoConsultoria(Pregunta) + sLineBreak +
      TextoConsultoria(Aviso), mtConfirmation, [mbYes, mbNo], 0, mbNo)
      = mrYes then
    begin
      // Nunca guardar punteros temporales de SynEdit ni editar en la pausa.
      if not Assigned(ADatos) then
      begin
        FEditor := oEditor;
        FEditor.FreeNotification(Self);
        FCodigo := oEditor.Lines.Text;
        FInicio := oEditor.BlockBegin;
        FFin := oEditor.BlockEnd;
        FCursor := oEditor.CaretXY;
        FComando := iComando;
        FTecla := ACaracter;
      end;
      FOrden(VK_ESCAPE);
    end;
  end;
end;

end.
