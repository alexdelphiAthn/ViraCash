{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoEditorColumnasConsultoria                                }
{    Tipo:       Editor de componentes de TMS Scripter                         }
{                                                                              }
{******************************************************************************}
unit inMtoEditorColumnasConsultoria;

interface

implementation

uses
  System.Classes, System.SysUtils, System.UITypes, Vcl.Forms, cxButtons,
  Vcl.Menus, cxGrid, cxGridDBTableView, cxListBox, cxPC, FormDesigner,
  IDEMain, inMtoFrmBase,
  inLibIdiomaConsultoria;

type
  TOrdenColumnas = class(TComponent)
  private
    FVentana: TfrmBase;
    FLista: TcxListBox;
    FSubir, FBajar: TcxButton;
    function Boton(const ATexto: string; AX, AAncho: Integer): TcxButton;
    procedure ActualizarBotones(Sender: TObject);
    procedure Mover(Sender: TObject);
    procedure Seleccionar(Sender: TObject);
  public
    constructor Crear(AVentana: TfrmBase; AVista: TcxGridDBTableView);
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
  Result.SetBounds(FVentana.ScaleValue(AX), FVentana.ScaleValue(266),
    FVentana.ScaleValue(AAncho), FVentana.ScaleValue(30));
  Result.Caption := TextoConsultoria(ATexto);
end;

constructor TOrdenColumnas.Crear(AVentana: TfrmBase;
  AVista: TcxGridDBTableView);
var
  oAceptar, oCancelar: TcxButton;
  oColumna: TcxGridDBColumn;
  sRotulo: string;
  i: Integer;
begin
  inherited Create(AVentana);
  FVentana := AVentana;
  FVentana.Caption := TextoConsultoria('Columnas de la rejilla');
  FVentana.BorderStyle := bsDialog;
  FVentana.Position := poScreenCenter;
  FVentana.ClientWidth := FVentana.ScaleValue(476);
  FVentana.ClientHeight := FVentana.ScaleValue(308);
  FLista := TcxListBox.Create(FVentana);
  FLista.Parent := FVentana;
  FLista.SetBounds(FVentana.ScaleValue(12), FVentana.ScaleValue(12),
    FVentana.ScaleValue(452), FVentana.ScaleValue(242));
  for i := 0 to AVista.ColumnCount - 1 do
  begin
    oColumna := AVista.Columns[i];
    sRotulo := oColumna.Caption;
    if sRotulo = '' then
      sRotulo := oColumna.Name
    else if (oColumna.DataBinding.FieldName <> '') and
      not SameText(sRotulo, oColumna.DataBinding.FieldName) then
      sRotulo := Format('%s (%s)', [sRotulo, oColumna.DataBinding.FieldName]);
    FLista.Items.AddObject(sRotulo, oColumna);
  end;
  FSubir := Boton('Subir', 12, 78);
  FSubir.Tag := -1;
  FSubir.OnClick := Mover;
  FBajar := Boton('Bajar', 98, 78);
  FBajar.Tag := 1;
  FBajar.OnClick := Mover;
  oAceptar := Boton('Editar en el inspector', 190, 166);
  oAceptar.Default := True;
  oAceptar.OnClick := Seleccionar;
  oCancelar := Boton('Cancelar', 364, 100);
  oCancelar.ModalResult := mrCancel;
  oCancelar.Cancel := True;
  FVentana.ActiveControl := FLista;
  FLista.ItemIndex := 0;
  FLista.OnClick := ActualizarBotones;
  FLista.OnDblClick := Seleccionar;
  ActualizarBotones(nil);
end;

procedure TOrdenColumnas.ActualizarBotones(Sender: TObject);
begin
  FSubir.Enabled := FLista.ItemIndex > 0;
  FBajar.Enabled := (FLista.ItemIndex >= 0) and
    (FLista.ItemIndex < FLista.Count - 1);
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
  if FLista.ItemIndex >= 0 then
    FVentana.ModalResult := mrOk;
end;

function TOrdenColumnas.Aplicar(AVista: TcxGridDBTableView;
  out AColumna: TcxGridDBColumn): Boolean;
var
  oColumna: TcxGridDBColumn;
  i: Integer;
begin
  Result := False;
  AColumna := TcxGridDBColumn(FLista.Items.Objects[FLista.ItemIndex]);
  AVista.BeginUpdate;
  try
    for i := 0 to FLista.Count - 1 do
    begin
      oColumna := TcxGridDBColumn(FLista.Items.Objects[i]);
      if oColumna.Index <> i then
      begin
        oColumna.Index := i;
        Result := True;
      end;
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
  Result := Assigned(oVista) and (oVista.ColumnCount > 0);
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
begin
  oVista := Vista;
  if Assigned(oVista) and (oVista.ColumnCount > 0) then
  begin
    oDisenador := GetDesigner;
    oVentana := TfrmBase.Create(Screen.ActiveForm);
    try
      oOrden := TOrdenColumnas.Crear(oVentana, oVista);
      if oVentana.ShowModal = mrOk then
      begin
        if oOrden.Aplicar(oVista, oColumna) and
          (oDisenador is TIDEFormDesigner) and
          Assigned(TIDEFormDesigner(oDisenador).CurrentEngine) then
          TIDEFormDesigner(oDisenador).CurrentEngine.NotifyDesignerChange(
            TextoConsultoria('Editar columnas…'));
        oDisenador.UnselectAll;
        oDisenador.Component := oColumna;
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
