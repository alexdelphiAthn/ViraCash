{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoEditorColumnasConsultoria                                }
{    Tipo:       Editor de componentes de TMS Scripter                         }
{                                                                              }
{******************************************************************************}
unit inMtoEditorColumnasConsultoria;

interface

uses
  System.Classes, cxGridDBTableView, fIDEEditor;

type
  TCamposRejillaConsultoria = procedure(AVista: TcxGridDBTableView;
    ACampos: TStrings) of object;

procedure HabilitarSeleccionColumnasConsultoria(AEditor: TIDEEditorForm;
  ACampos: TCamposRejillaConsultoria);

implementation

uses
  System.SysUtils, System.Types, System.UITypes, Winapi.Messages,
  Winapi.Windows, Vcl.Controls, Vcl.Forms, Vcl.Menus, cxButtons, cxGrid,
  cxGridCustomView, cxGridTableView, cxLabel, cxListBox, cxPC, FormDesigner,
  IDEMain, inMtoFrmBase, inLibIdiomaConsultoria;

type
  TSeleccionColumnasDiseno = class(TComponent)
  private
    FEnlaceMensajes: HHOOK;
    FCampos: TCamposRejillaConsultoria;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

  TOrdenColumnas = class(TComponent)
  private
    FVentana: TfrmBase;
    FLista, FDisponibles: TcxListBox;
    FAnadir, FQuitar, FSubir, FBajar, FAceptar: TcxButton;
    function Boton(const ATexto: string; AX, AAncho: Integer): TcxButton;
    function Lista(const ARotulo: string; AX: Integer): TcxListBox;
    procedure ActualizarBotones(Sender: TObject);
    procedure Anadir(Sender: TObject);
    procedure Quitar(Sender: TObject);
    procedure Mover(Sender: TObject);
    procedure Seleccionar(Sender: TObject);
  public
    constructor Crear(AVentana: TfrmBase; AVista: TcxGridDBTableView;
      ACampos: TCamposRejillaConsultoria);
    function Aplicar(AVista: TcxGridDBTableView;
      out AColumna: TcxGridDBColumn): Boolean;
  end;

  TEditorPestanasDiseno = class(TIDEComponentEditor)
  protected
    procedure ExecuteVerb(Index: Integer); override;
    function GetVerb(Index: Integer): string; override;
    function GetVerbCount: Integer; override;
  end;

  TEditorColumnasRejilla = class(TIDEComponentEditor)
  private
    function Vista: TcxGridDBTableView;
  protected
    procedure Edit; override;
    procedure ExecuteVerb(Index: Integer); override;
    function GetVerb(Index: Integer): string; override;
    function GetVerbCount: Integer; override;
  public
    function HasEditor: Boolean; override;
  end;

function EditorDeDiseno(AControl: TWinControl): TIDEEditorForm;
begin
  while Assigned(AControl) and not (AControl is TIDEEditorForm) do
    AControl := AControl.Parent;
  Result := AControl as TIDEEditorForm;
end;

function SeleccionColumnas(AEditor: TIDEEditorForm): TSeleccionColumnasDiseno;
begin
  Result := nil;
  if Assigned(AEditor) then
    Result := AEditor.FindComponent('SeleccionColumnasConsultoria') as
      TSeleccionColumnasDiseno;
end;

function SeleccionarComponentePulsado(const AMensaje: TMsg): Boolean;
var
  oControl, oPadre: TWinControl;
  oVisor: TcxGridSite;
  oEditor: TIDEEditorForm;
  oDisenador: TIDEFormDesigner;
  oZona: TcxCustomGridHitTest;
  oComponente: TComponent;
  oPunto: TPoint;
begin
  Result := False;
  oControl := FindControl(AMensaje.hwnd);
  oPadre := oControl;
  oVisor := nil;
  while Assigned(oPadre) and not (oPadre is TcxGrid) do
  begin
    if oPadre is TcxGridSite then
      oVisor := TcxGridSite(oPadre);
    oPadre := oPadre.Parent;
  end;
  if not Assigned(oPadre) then
    Exit;
  oEditor := EditorDeDiseno(oPadre);
  if not Assigned(SeleccionColumnas(oEditor)) then
    Exit;
  oDisenador := oEditor.Engine.Designer;
  if not Assigned(oDisenador) or not oDisenador.Active or
    Assigned(oDisenador.PlacedComponentClass) then
    Exit;
  oComponente := oPadre;
  if Assigned(oVisor) and (oVisor.GridView is TcxGridDBTableView) then
  begin
    oPunto := Point(SmallInt(LoWord(AMensaje.lParam)),
      SmallInt(HiWord(AMensaje.lParam)));
    oPunto := oVisor.ScreenToClient(oControl.ClientToScreen(oPunto));
    oZona := oVisor.GridView.GetHitTest(oPunto);
    if ((oZona is TcxGridColumnHeaderHitTest) or
       (oZona is TcxGridColumnHeaderFilterButtonHitTest)) and
       Assigned(TcxCustomGridColumnHitTest(oZona).Column) then
    begin
      oComponente := TcxCustomGridColumnHitTest(oZona).Column;
      Result := True;
    end;
  end;
  if not oEditor.InspectorForm.Visible then
    oEditor.ShowInspector(True);
  if (oDisenador.ControlCount <> 1) or
     (oDisenador.Component <> oComponente) then
  begin
    oDisenador.UnselectAll;
    oDisenador.Component := oComponente;
  end;
end;

function MensajesSeleccionColumnas(ACodigo: Integer; AOpcion: WPARAM;
  ADatos: LPARAM): LRESULT; stdcall;
var
  pMensaje: PMsg;
begin
  try
    if (ACodigo = HC_ACTION) and (AOpcion = PM_REMOVE) then
    begin
      pMensaje := PMsg(ADatos);
      case pMensaje.message of
        WM_LBUTTONDOWN, WM_LBUTTONDBLCLK:
          if (pMensaje.wParam and (MK_SHIFT or MK_CONTROL) = 0) and
             SeleccionarComponentePulsado(pMensaje^) then
            pMensaje.message := WM_NULL;
        WM_RBUTTONUP:
          // El diseñador conserva el menú que preparó para la rejilla.
          SeleccionarComponentePulsado(pMensaje^);
      end;
    end;
  except
    Application.HandleException(nil);
  end;
  Result := CallNextHookEx(0, ACodigo, AOpcion, ADatos);
end;

constructor TSeleccionColumnasDiseno.Create(AOwner: TComponent);
begin
  inherited;
  Name := 'SeleccionColumnasConsultoria';
  // Se recibe el clic antes de que TMS lo convierta en selección de rejilla.
  FEnlaceMensajes := SetWindowsHookEx(WH_GETMESSAGE, MensajesSeleccionColumnas,
    0, GetCurrentThreadId);
end;

destructor TSeleccionColumnasDiseno.Destroy;
begin
  if FEnlaceMensajes <> 0 then
    UnhookWindowsHookEx(FEnlaceMensajes);
  inherited;
end;

procedure HabilitarSeleccionColumnasConsultoria(AEditor: TIDEEditorForm;
  ACampos: TCamposRejillaConsultoria);
begin
  TSeleccionColumnasDiseno.Create(AEditor).FCampos := ACampos;
end;

function TEditorPestanasDiseno.GetVerbCount: Integer;
begin
  Result := (GetComponent as TcxPageControl).PageCount;
end;

function TEditorPestanasDiseno.GetVerb(Index: Integer): string;
var
  oPestana: TcxTabSheet;
begin
  oPestana := (GetComponent as TcxPageControl).Pages[Index];
  Result := Format(TextoConsultoria('Mostrar pestaña «%s»'),
    [StripHotkey(oPestana.Caption)]);
end;

procedure TEditorPestanasDiseno.ExecuteVerb(Index: Integer);
var
  oPestanas: TcxPageControl;
  oDisenador: TAdvCustomFormDesigner;
begin
  oPestanas := GetComponent as TcxPageControl;
  oDisenador := GetDesigner;
  oDisenador.UnselectAll;
  oPestanas.ActivePage := oPestanas.Pages[Index];
  oDisenador.Component := oPestanas.ActivePage;
end;

function TOrdenColumnas.Boton(const ATexto: string; AX,
  AAncho: Integer): TcxButton;
begin
  Result := TcxButton.Create(FVentana);
  Result.Parent := FVentana;
  Result.SetBounds(FVentana.ScaleValue(AX), FVentana.ScaleValue(293),
    FVentana.ScaleValue(AAncho), FVentana.ScaleValue(30));
  Result.Caption := TextoConsultoria(ATexto);
end;

function TOrdenColumnas.Lista(const ARotulo: string; AX: Integer): TcxListBox;
var
  oRotulo: TcxLabel;
begin
  oRotulo := TcxLabel.Create(FVentana);
  oRotulo.Parent := FVentana;
  oRotulo.Left := FVentana.ScaleValue(AX);
  oRotulo.Top := FVentana.ScaleValue(10);
  oRotulo.Caption := TextoConsultoria(ARotulo);
  Result := TcxListBox.Create(FVentana);
  Result.Parent := FVentana;
  Result.SetBounds(FVentana.ScaleValue(AX), FVentana.ScaleValue(34),
    FVentana.ScaleValue(336), FVentana.ScaleValue(246));
end;

function RotuloColumna(AColumna: TcxGridDBColumn): string;
begin
  Result := AColumna.Caption;
  if Result = '' then
    Result := AColumna.Name
  else if (AColumna.DataBinding.FieldName <> '') and
    not SameText(Result, AColumna.DataBinding.FieldName) then
    Result := Format('%s (%s)', [Result, AColumna.DataBinding.FieldName]);
end;

constructor TOrdenColumnas.Crear(AVentana: TfrmBase;
  AVista: TcxGridDBTableView; ACampos: TCamposRejillaConsultoria);
var
  oCancelar: TcxButton;
  oColumna: TcxGridDBColumn;
  oCampos: TStringList;
  sCampo: string;
  i: Integer;
begin
  inherited Create(AVentana);
  FVentana := AVentana;
  FVentana.Caption := TextoConsultoria('Columnas de la rejilla');
  FVentana.BorderStyle := bsDialog;
  FVentana.Position := poScreenCenter;
  FVentana.ClientWidth := FVentana.ScaleValue(708);
  FVentana.ClientHeight := FVentana.ScaleValue(335);
  FLista := Lista('Columnas de la rejilla', 12);
  FDisponibles := Lista('Campos disponibles', 360);
  for i := 0 to AVista.ColumnCount - 1 do
  begin
    oColumna := AVista.Columns[i];
    if oColumna.Visible then
      FLista.Items.AddObject(RotuloColumna(oColumna), oColumna)
    else
      FDisponibles.Items.AddObject(RotuloColumna(oColumna), oColumna);
  end;
  if Assigned(ACampos) then
  begin
    oCampos := TStringList.Create;
    try
      ACampos(AVista, oCampos);
      for sCampo in oCampos do
        if not Assigned(AVista.GetColumnByFieldName(sCampo)) then
          FDisponibles.Items.Add(sCampo);
    finally
      oCampos.Free;
    end;
  end;
  FDisponibles.Sorted := True;
  FSubir := Boton('Subir', 12, 78);
  FSubir.Tag := -1;
  FSubir.OnClick := Mover;
  FBajar := Boton('Bajar', 98, 78);
  FBajar.Tag := 1;
  FBajar.OnClick := Mover;
  FQuitar := Boton('Quitar', 190, 78);
  FQuitar.OnClick := Quitar;
  FAnadir := Boton('Añadir', 360, 78);
  FAnadir.OnClick := Anadir;
  FAceptar := Boton('Editar en el inspector', 444, 150);
  FAceptar.Default := True;
  FAceptar.OnClick := Seleccionar;
  oCancelar := Boton('Cancelar', 600, 96);
  oCancelar.ModalResult := mrCancel;
  oCancelar.Cancel := True;
  FVentana.ActiveControl := FLista;
  if FLista.Count > 0 then
    FLista.ItemIndex := 0;
  if FDisponibles.Count > 0 then
    FDisponibles.ItemIndex := 0;
  FLista.OnClick := ActualizarBotones;
  FLista.OnDblClick := Seleccionar;
  FDisponibles.OnClick := ActualizarBotones;
  FDisponibles.OnDblClick := Anadir;
  ActualizarBotones(nil);
end;

procedure TOrdenColumnas.ActualizarBotones(Sender: TObject);
begin
  FSubir.Enabled := FLista.ItemIndex > 0;
  FBajar.Enabled := (FLista.ItemIndex >= 0) and
    (FLista.ItemIndex < FLista.Count - 1);
  FQuitar.Enabled := FLista.ItemIndex >= 0;
  FAnadir.Enabled := FDisponibles.ItemIndex >= 0;
  if FQuitar.Enabled then
    FAceptar.Caption := TextoConsultoria('Editar en el inspector')
  else
    FAceptar.Caption := TextoConsultoria('Aceptar');
end;

procedure TOrdenColumnas.Anadir(Sender: TObject);
var
  i: Integer;
begin
  i := FDisponibles.ItemIndex;
  if i >= 0 then
  begin
    FLista.ItemIndex := FLista.Items.AddObject(FDisponibles.Items[i],
      FDisponibles.Items.Objects[i]);
    FDisponibles.Items.Delete(i);
    if FDisponibles.Count > 0 then
      FDisponibles.ItemIndex := 0;
    ActualizarBotones(nil);
  end;
end;

procedure TOrdenColumnas.Quitar(Sender: TObject);
var
  i: Integer;
begin
  i := FLista.ItemIndex;
  if i >= 0 then
  begin
    FDisponibles.ItemIndex := FDisponibles.Items.AddObject(FLista.Items[i],
      FLista.Items.Objects[i]);
    FLista.Items.Delete(i);
    if FLista.Count > 0 then
      FLista.ItemIndex := 0;
    ActualizarBotones(nil);
  end;
end;

procedure TOrdenColumnas.Mover(Sender: TObject);
var
  iActual, iDestino: Integer;
begin
  iActual := FLista.ItemIndex;
  iDestino := iActual + TcxButton(Sender).Tag;
  if (iActual >= 0) and (iDestino >= 0) and (iDestino < FLista.Count) then
  begin
    FLista.Items.Move(iActual, iDestino);
    FLista.ItemIndex := iDestino;
    ActualizarBotones(nil);
  end;
end;

procedure TOrdenColumnas.Seleccionar(Sender: TObject);
begin
  FVentana.ModalResult := mrOk;
end;

function TOrdenColumnas.Aplicar(AVista: TcxGridDBTableView;
  out AColumna: TcxGridDBColumn): Boolean;
var
  oColumna: TcxGridDBColumn;
  i, iNombre: Integer;
  sNombre: string;
begin
  Result := False;
  AColumna := nil;
  AVista.BeginUpdate;
  try
    for i := 0 to AVista.ColumnCount - 1 do
    begin
      oColumna := AVista.Columns[i];
      if oColumna.Visible and (FLista.Items.IndexOfObject(oColumna) < 0) then
      begin
        // El campo puede seguir enlazado desde la ficha.
        oColumna.Visible := False;
        Result := True;
      end;
    end;
    iNombre := 0;
    for i := 0 to FLista.Count - 1 do
    begin
      oColumna := TcxGridDBColumn(FLista.Items.Objects[i]);
      if not Assigned(oColumna) then
      begin
        repeat
          Inc(iNombre);
          sNombre := 'columna' + IntToStr(iNombre);
        until not Assigned(AVista.Owner.FindComponent(sNombre));
        oColumna := AVista.CreateColumn;
        oColumna.Name := sNombre;
        oColumna.DataBinding.FieldName := FLista.Items[i];
        oColumna.Caption := FLista.Items[i];
        Result := True;
      end;
      if not oColumna.Visible then
      begin
        oColumna.Visible := True;
        Result := True;
      end;
      if oColumna.Index <> i then
      begin
        oColumna.Index := i;
        Result := True;
      end;
      if i = FLista.ItemIndex then
        AColumna := oColumna;
    end;
  finally
    AVista.EndUpdate;
  end;
end;

function TEditorColumnasRejilla.Vista: TcxGridDBTableView;
var
  oComponente: TComponent;
  oRejilla: TcxGrid;
begin
  Result := nil;
  oComponente := GetComponent;
  if oComponente is TcxGridDBTableView then
    Result := TcxGridDBTableView(oComponente)
  else if oComponente is TcxGrid then
  begin
    oRejilla := TcxGrid(oComponente);
    if oRejilla.ActiveView is TcxGridDBTableView then
      Result := TcxGridDBTableView(oRejilla.ActiveView)
    else if (oRejilla.ViewCount = 1) and
      (oRejilla.Views[0] is TcxGridDBTableView) then
      Result := TcxGridDBTableView(oRejilla.Views[0]);
  end;
end;

function TEditorColumnasRejilla.HasEditor: Boolean;
var
  oVista: TcxGridDBTableView;
begin
  oVista := Vista;
  Result := Assigned(oVista);
end;

function TEditorColumnasRejilla.GetVerbCount: Integer;
begin
  Result := Ord(HasEditor);
end;

function TEditorColumnasRejilla.GetVerb(Index: Integer): string;
begin
  Result := TextoConsultoria('Editar columnas…');
end;

procedure TEditorColumnasRejilla.ExecuteVerb(Index: Integer);
begin
  Edit;
end;

procedure TEditorColumnasRejilla.Edit;
var
  oVentana: TfrmBase;
  oOrden: TOrdenColumnas;
  oColumna: TcxGridDBColumn;
  oVista: TcxGridDBTableView;
  oDisenador: TAdvCustomFormDesigner;
  oEditor: TIDEEditorForm;
  oSeleccion: TSeleccionColumnasDiseno;
  oCampos: TCamposRejillaConsultoria;
begin
  oVista := Vista;
  if Assigned(oVista) then
  begin
    oDisenador := GetDesigner;
    oEditor := EditorDeDiseno(oVista.Site);
    if not Assigned(oEditor) and (oVista.Owner is TWinControl) then
      oEditor := EditorDeDiseno(TWinControl(oVista.Owner));
    oSeleccion := SeleccionColumnas(oEditor);
    oCampos := nil;
    if Assigned(oSeleccion) then
      oCampos := oSeleccion.FCampos;
    oVentana := TfrmBase.Create(Screen.ActiveForm);
    try
      oOrden := TOrdenColumnas.Crear(oVentana, oVista, oCampos);
      if oVentana.ShowModal = mrOk then
      begin
        if oOrden.Aplicar(oVista, oColumna) and
          (oDisenador is TIDEFormDesigner) and
          Assigned(TIDEFormDesigner(oDisenador).CurrentEngine) then
          TIDEFormDesigner(oDisenador).CurrentEngine.NotifyDesignerChange(
            TextoConsultoria('Editar columnas…'));
        if Assigned(oColumna) then
        begin
          if Assigned(oEditor) and not oEditor.InspectorForm.Visible then
            oEditor.ShowInspector(True);
          oDisenador.UnselectAll;
          oDisenador.Component := oColumna;
        end;
      end;
    finally
      oVentana.Free;
    end;
  end;
end;

initialization
  RegisterIDEComponentEditor(TcxGrid, TEditorColumnasRejilla);
  RegisterIDEComponentEditor(TcxGridDBTableView, TEditorColumnasRejilla);
  RegisterIDEComponentEditor(TcxPageControl, TEditorPestanasDiseno);

end.
