unit inLibInspectorSkin;

{
  Painter para TJvInspector que sigue al skin de DevExpress.

  TJvInspectorDotNETPainter pinta con colores de sistema (clWindow,
  clBtnFace, clHighlight...) y el editor en linea que crea cada item
  lleva Color := clWindow fijo: con un skin oscuro las filas salen en
  blanco. Aqui se sustituyen, sin tocar JVCL:

  - los colores de fondo, categoria, divisor y seleccion, reescribiendo
    los getters virtuales, que se consultan en cada pintado;
  - el color del texto, tras ApplyNameFont/ApplyValueFont;
  - las lineas de separacion y los botones +/- que DoPaint y el
    constructor dibujan con clBtnFace/clBtnShadow/clWhite/clBlack;
  - el color del editor en linea y de su lista desplegable, que se
    ajustan al pintar el item seleccionado (InitEdit los recrea).

  Los colores se leen del painter del RootLookAndFeel en cada pintado,
  asi que un cambio de skin se refleja sin recrear nada.

  Uso, en el OnCreate del formulario:

    AplicarPintorSkin(JvInspector1, JvInspectorDotNETPainter1);
}

interface

uses
  System.Classes, System.SysUtils, Vcl.Graphics, Vcl.ExtCtrls,
  Vcl.StdCtrls, JvInspector,
  inLibAppParamPersistenciaIntf;

type
  TJvInspectorSkinPainter = class(TJvInspectorDotNETPainter)
  private
    FImagenContraer: Vcl.Graphics.TBitmap;
    FImagenExpandir: Vcl.Graphics.TBitmap;
    FColorImagenes: TColor;
    FColorLineaImagenes: TColor;
    procedure PrepararImagenes;
    procedure AjustarEditor;
  protected
    procedure ApplyNameFont; override;
    procedure ApplyValueFont; override;
    procedure DoPaint; override;
    function GetBackgroundColor: TColor; override;
    function GetCategoryColor: TColor; override;
    function GetCollapseImage: Vcl.Graphics.TBitmap; override;
    function GetDividerColor: TColor; override;
    function GetExpandImage: Vcl.Graphics.TBitmap; override;
    function GetHideSelectColor: TColor; override;
    function GetSelectedColor: TColor; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

/// Sustituye el painter del inspector por uno que sigue al skin,
/// copiando las fuentes del painter del DFM.
procedure AplicarPintorSkin(AInspector: TJvInspector;
  APlantilla: TJvInspectorPainter);

procedure AplicarTemaCabeceraParametros(APanel: TPanel);

// Identidad y orden independientes del rótulo traducido.
function ObtenerCategoriaInspector(AInspector: TJvInspector;
  const AClave, ATexto: string): TJvInspectorCustomCategoryItem;

function PrepararAmbitos(AItems: TStrings; const AUsuario, AGrupo,
  ATodos: string; const AOtrasOpciones: TAmbitosAppParam): TAmbitosAppParam;
type
  TOrigenInspector = (oiNinguno, oiPropio, oiGrupo, oiTodos, oiInicial);

procedure CrearMenuHerencia(AInspector: TJvInspector;
  const AAmbito: TFunc<string>; ARestablecer: TNotifyEvent);
function PuedeHeredar(AInspector: TJvInspector): Boolean;
function NombreSinOrigen(const ANombre: string): string;
// La marca que lleva un nombre, para volver a ponerla en otro idioma.
function OrigenMostrado(const ANombre: string): TOrigenInspector;
procedure PonerOrigen(AItem: TJvCustomInspectorItem;
  AOrigen: TOrigenInspector);
procedure MostrarOrigen(AItem: TJvCustomInspectorItem;
  const AOrigen, AAmbito: string);
procedure FiltrarInspector(AGrid: TJvInspector; const ATexto: string;
  ARespetarOcultos: Boolean; ABuscarCategoria: Boolean = False);

implementation

uses
  System.StrUtils, Vcl.Menus,
  Winapi.Windows, Winapi.Messages, Vcl.Controls,
  cxLookAndFeels, cxLookAndFeelPainters, inLibMsgComun,
  inLibMsgConfiguracion;

type
  TInspectorAcceso = class(TJvCustomInspector);
  TMenuHerencia = class(TPopupMenu)
  private
    FInspector: TJvInspector;
    FAmbito: TFunc<string>;
    procedure ElegirFila(Sender: TObject; MousePos: TPoint;
      var Handled: Boolean);
    procedure Actualizar(Sender: TObject);
  end;
  TItemAcceso = class(TJvCustomInspectorItem);
  TEditAcceso = class(TCustomEdit);
  TDesplazamientoInspectorSkin = class(TComponent)
  private
    FInspector: TJvInspector;
    FAnterior: TWndMethod;
    procedure ProcesarMensaje(var AMensaje: TMessage);
  public
    constructor Create(AInspector: TJvInspector); reintroduce;
    destructor Destroy; override;
  end;

function PuedeHeredar(AInspector: TJvInspector): Boolean;
var
  Item: TJvCustomInspectorItem;
begin
  Item := AInspector.Selected;
  Result := not AInspector.ReadOnly and Assigned(Item) and
    Assigned(Item.Data) and (Item.Name <> '') and not Item.ReadOnly and
    (OrigenMostrado(Item.DisplayName) = oiPropio);
end;

procedure TMenuHerencia.ElegirFila(Sender: TObject; MousePos: TPoint;
  var Handled: Boolean);
var
  Fila: Integer;
  Zona: TRect;
begin
  // Con la tecla de menú se conserva la selección. Con el botón derecho
  // se toma la fila pulsada, aunque estuviese seleccionada otra.
  if MousePos.Y >= 0 then
  begin
    Fila := TInspectorAcceso(FInspector).CalcItemIndex(
      MousePos.X, MousePos.Y, Zona);
    Handled := (Fila < 0) or (Fila >= FInspector.VisibleCount);
    if not Handled then
      FInspector.SelectedIndex := Fila;
  end;
end;

procedure TMenuHerencia.Actualizar(Sender: TObject);
begin
  if SameText(FAmbito(), 'Todos') then
    Items[0].Caption := SRestablecerParametro
  else
    Items[0].Caption := SHeredarParametro;
  Items[0].Enabled := PuedeHeredar(FInspector);
end;

procedure CrearMenuHerencia(AInspector: TJvInspector;
  const AAmbito: TFunc<string>; ARestablecer: TNotifyEvent);
var
  Menu: TMenuHerencia;
  Opcion: TMenuItem;
begin
  Menu := TMenuHerencia.Create(AInspector);
  Menu.FInspector := AInspector;
  Menu.FAmbito := AAmbito;
  Opcion := TMenuItem.Create(Menu);
  Opcion.Caption := SHeredarParametro;
  Opcion.OnClick := ARestablecer;
  Menu.Items.Add(Opcion);
  Menu.OnPopup := Menu.Actualizar;
  AInspector.OnContextPopup := Menu.ElegirFila;
  AInspector.PopupMenu := Menu;
end;

constructor TDesplazamientoInspectorSkin.Create(AInspector: TJvInspector);
begin
  inherited Create(AInspector);
  FInspector := AInspector;
  FAnterior := FInspector.WindowProc;
  FInspector.WindowProc := ProcesarMensaje;
end;

destructor TDesplazamientoInspectorSkin.Destroy;
begin
  if not (csDestroying in FInspector.ComponentState) then
    FInspector.WindowProc := FAnterior;
  inherited;
end;

procedure TDesplazamientoInspectorSkin.ProcesarMensaje(
  var AMensaje: TMessage);
var
  Info: TScrollInfo;
  Codigo, Limite: Integer;
  Fondo: Boolean;
begin
  Fondo := False;
  if AMensaje.Msg = WM_VSCROLL then
  begin
    Codigo := LoWord(AMensaje.WParam);
    Fondo := Codigo = SB_BOTTOM;
    if Codigo in [SB_THUMBPOSITION, SB_THUMBTRACK] then
    begin
      Info := Default(TScrollInfo);
      Info.cbSize := SizeOf(Info);
      Info.fMask := SIF_RANGE or SIF_PAGE or SIF_TRACKPOS;
      if GetScrollInfo(FInspector.Handle, SB_VERT, Info) then
      begin
        Limite := Info.nMax - Integer(Info.nPage) + 1;
        Fondo := (Limite > Info.nMin) and
          ((Info.nTrackPos >= Limite) or
           (HiWord(AMensaje.WParam) >= Limite));
      end;
    end;
  end;
  FAnterior(AMensaje);
  if Fondo then
  begin
    // JVCL convierte el píxel final al índice inferior; SetTopIndex usa
    // el superior como límite. Pedir ese límite deja completa la última fila.
    TInspectorAcceso(FInspector).TopIndex := MaxInt;
    // El scroll del skin aún puede tener su canvas bloqueado. El repintado
    // se atiende al volver al bucle de mensajes, evitando un Paint anidado.
    FInspector.Invalidate;
  end;
end;


function ObtenerCategoriaInspector(AInspector: TJvInspector;
  const AClave, ATexto: string): TJvInspectorCustomCategoryItem;
var
  I: Integer;
  Item: TJvCustomInspectorItem;
begin
  AInspector.Root.SortKind := iskNone;
  Result := nil;
  for I := 0 to AInspector.Root.Count - 1 do
  begin
    Item := AInspector.Root.Items[I];
    if (Item is TJvInspectorCustomCategoryItem) and
       (Item.Name = AClave) then
      Result := TJvInspectorCustomCategoryItem(Item);
  end;
  if Result = nil then
  begin
    Result := TJvInspectorCustomCategoryItem.Create(AInspector.Root, nil);
    Result.Name := AClave;
    Result.SortKind := iskNone;
    Result.Expanded := True;
  end;
  Result.DisplayName := ATexto;
end;

function PrepararAmbitos(AItems: TStrings; const AUsuario, AGrupo,
  ATodos: string; const AOtrasOpciones: TAmbitosAppParam): TAmbitosAppParam;
var
  Opciones: TAmbitosAppParam;
  Opcion: TAmbitoAppParam;

  procedure Agregar(const ANombre, AGrupoOpcion, ARotulo: string;
    AEsUsuario: Boolean; AEsAdministrador: Boolean = False);
  var
    I: Integer;
  begin
    I := AItems.Add(ARotulo);
    Opciones[I].EsAdministrador := AEsAdministrador;
    Opciones[I].Nombre := ANombre;
    Opciones[I].Grupo := AGrupoOpcion;
    Opciones[I].EsUsuario := AEsUsuario;
  end;

begin
  AItems.BeginUpdate;
  try
    AItems.Clear;
    SetLength(Opciones, Length(AOtrasOpciones) + 3);
    Agregar(AUsuario, AGrupo, SUsuarioPerfil + AUsuario, True);
    Agregar(AGrupo, AGrupo, SGrupoPerfil + AGrupo, False);
    Agregar(ATodos, ATodos, SPermisoFormatoTodos, False);
    for Opcion in AOtrasOpciones do
      if not SameText(Opcion.Nombre, ATodos) then
      begin
        if Opcion.EsUsuario then
        begin
          if not SameText(Opcion.Nombre, AUsuario) then
            Agregar(Opcion.Nombre, Opcion.Grupo,
              SUsuarioPerfil + Opcion.Nombre, True, Opcion.EsAdministrador);
        end
        else if not SameText(Opcion.Nombre, AGrupo) then
          Agregar(Opcion.Nombre, Opcion.Grupo,
            SGrupoPerfil + Opcion.Nombre, False);
      end;
    SetLength(Opciones, AItems.Count);
    Result := Opciones;
  finally
    AItems.EndUpdate;
  end;
end;

function MarcaOrigen(AOrigen: TOrigenInspector): string;
begin
  case AOrigen of
    oiPropio:
      Result := SPerfilPropio;
    oiGrupo:
      Result := SPerfilGrupo;
    oiTodos:
      Result := SPerfilTodos;
    oiInicial:
      Result := SPerfilInicial;
  else
    Result := '';
  end;
end;

function OrigenMostrado(const ANombre: string): TOrigenInspector;
var
  Origen: TOrigenInspector;
begin
  Result := oiNinguno;
  for Origen := oiPropio to oiInicial do
    if ANombre.StartsWith(MarcaOrigen(Origen)) then
      Result := Origen;
end;

function NombreSinOrigen(const ANombre: string): string;
begin
  Result := Copy(ANombre,
    Length(MarcaOrigen(OrigenMostrado(ANombre))) + 1);
end;

procedure PonerOrigen(AItem: TJvCustomInspectorItem;
  AOrigen: TOrigenInspector);
begin
  AItem.DisplayName := MarcaOrigen(AOrigen) +
    NombreSinOrigen(AItem.DisplayName);
end;

procedure MostrarOrigen(AItem: TJvCustomInspectorItem;
  const AOrigen, AAmbito: string);
var
  Origen: TOrigenInspector;
begin
  if Assigned(AItem) then
  begin
    if AOrigen = '' then
      Origen := oiInicial
    else if SameText(AOrigen, AAmbito) then
      Origen := oiPropio
    else if SameText(AOrigen, 'Todos') then
      Origen := oiTodos
    else
      Origen := oiGrupo;
    PonerOrigen(AItem, Origen);
  end;
end;

function QuitarTildes(const Texto: string): string;
var i: Integer;
begin
  Result := Texto;
  for i := 1 to Length(Result) do
    case Result[i] of
      'á', 'à', 'ä', 'â': Result[i] := 'a';
      'é', 'è', 'ë', 'ê': Result[i] := 'e';
      'í', 'ì', 'ï', 'î': Result[i] := 'i';
      'ó', 'ò', 'ö', 'ô': Result[i] := 'o';
      'ú', 'ù', 'ü', 'û': Result[i] := 'u';
      'Á', 'À', 'Ä', 'Â': Result[i] := 'A';
      'É', 'È', 'Ë', 'Ê': Result[i] := 'E';
      'Í', 'Ì', 'Ï', 'Î': Result[i] := 'I';
      'Ó', 'Ò', 'Ö', 'Ô': Result[i] := 'O';
      'Ú', 'Ù', 'Ü', 'Û': Result[i] := 'U';
    end;
end;

procedure FiltrarInspector(AGrid: TJvInspector; const ATexto: string;
  ARespetarOcultos: Boolean; ABuscarCategoria: Boolean);
var
  I, J: Integer;
  Categoria, Fila: TJvCustomInspectorItem;
  Filtro: string;
  HayFilas, CoincideCategoria: Boolean;
begin
  Filtro := QuitarTildes(Trim(ATexto));
  AGrid.BeginUpdate;
  try
    AGrid.SelectedIndex := -1;
    for I := 0 to AGrid.Root.Count - 1 do
    begin
      Categoria := AGrid.Root.Items[I];
      HayFilas := False;
      CoincideCategoria := ABuscarCategoria and (Filtro <> '') and
        ContainsText(QuitarTildes(Categoria.DisplayName), Filtro);
      for J := 0 to Categoria.Count - 1 do
      begin
        Fila := Categoria.Items[J];
        Fila.Hidden := (ARespetarOcultos and Fila.Hidden) or
          ((Filtro <> '') and not CoincideCategoria and not ContainsText(
            QuitarTildes(NombreSinOrigen(Fila.DisplayName)), Filtro));
        HayFilas := HayFilas or not Fila.Hidden;
      end;
      Categoria.Hidden := not HayFilas;
      Categoria.Visible := HayFilas;
      if HayFilas and (Filtro <> '') then
        Categoria.Expanded := True;
    end;
  finally
    AGrid.EndUpdate;
  end;
  if (Filtro <> '') and (AGrid.VisibleCount > 1) then
    AGrid.SelectedIndex := 1;
end;

function PainterSkin: TcxCustomLookAndFeelPainter;
begin
  Result := RootLookAndFeel.Painter;
end;

procedure AplicarTemaCabeceraParametros(APanel: TPanel);
var
  I: Integer;
  Etiqueta: TLabel;
begin
  // El fondo heredado del formulario puede ser distinto del de los
  // controles. Aplicar siempre el par de colores del mismo pintor.
  APanel.ParentBackground := False;
  APanel.Color := PainterSkin.DefaultControlColor;
  for I := 0 to APanel.ControlCount - 1 do
    if APanel.Controls[I] is TLabel then
    begin
      Etiqueta := TLabel(APanel.Controls[I]);
      Etiqueta.Transparent := True;
      Etiqueta.Font.Color := PainterSkin.DefaultControlTextColor;
    end;
end;

procedure AplicarPintorSkin(AInspector: TJvInspector;
  APlantilla: TJvInspectorPainter);
var
  Pintor: TJvInspectorSkinPainter;
  I: Integer;
  Instalado: Boolean;
begin
  Instalado := False;
  for I := 0 to AInspector.ComponentCount - 1 do
    if AInspector.Components[I] is TDesplazamientoInspectorSkin then
      Instalado := True;
  if not Instalado then
    TDesplazamientoInspectorSkin.Create(AInspector);
  Pintor := TJvInspectorSkinPainter.Create(AInspector.Owner);
  if APlantilla <> nil then
  begin
    Pintor.CategoryFont := APlantilla.CategoryFont;
    Pintor.NameFont := APlantilla.NameFont;
    Pintor.ValueFont := APlantilla.ValueFont;
    Pintor.SelectedFont := APlantilla.SelectedFont;
    Pintor.HideSelectFont := APlantilla.HideSelectFont;
    Pintor.DrawNameEndEllipsis := APlantilla.DrawNameEndEllipsis;
  end;
  // DrawText recorta el rótulo mixto Unicode en una sola operación; la
  // ruta TextRect de JVCL puede dejar glifos vacíos con el enlace de fuentes.
  Pintor.DrawNameEndEllipsis := True;
  AInspector.Painter := Pintor;
end;

{ TJvInspectorSkinPainter }

constructor TJvInspectorSkinPainter.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FImagenContraer := Vcl.Graphics.TBitmap.Create;
  FImagenExpandir := Vcl.Graphics.TBitmap.Create;
  FColorImagenes := clNone;
  FColorLineaImagenes := clNone;
end;

destructor TJvInspectorSkinPainter.Destroy;
begin
  FImagenContraer.Free;
  FImagenExpandir.Free;
  inherited Destroy;
end;

function TJvInspectorSkinPainter.GetBackgroundColor: TColor;
begin
  Result := PainterSkin.DefaultVGridContentColor;
end;

function TJvInspectorSkinPainter.GetCategoryColor: TColor;
begin
  Result := PainterSkin.DefaultVGridCategoryColor;
end;

function TJvInspectorSkinPainter.GetDividerColor: TColor;
begin
  Result := PainterSkin.DefaultVGridLineColor;
end;

function TJvInspectorSkinPainter.GetHideSelectColor: TColor;
begin
  Result := PainterSkin.DefaultInactiveColor;
end;

function TJvInspectorSkinPainter.GetSelectedColor: TColor;
begin
  Result := PainterSkin.DefaultSelectionColor;
end;

procedure TJvInspectorSkinPainter.ApplyNameFont;
begin
  inherited ApplyNameFont;
  if Item = nil then
    Exit;
  if (Item = TInspectorAcceso(Inspector).Selected) and
     not (Item is TJvInspectorCustomCompoundItem) then
  begin
    if Inspector.Focused then
      Canvas.Font.Color := PainterSkin.DefaultSelectionTextColor
    else
      Canvas.Font.Color := PainterSkin.DefaultInactiveTextColor;
  end
  else if TItemAcceso(Item).IsCategory then
    Canvas.Font.Color := PainterSkin.DefaultVGridCategoryTextColor
  else if Item.ReadOnly then
    Canvas.Font.Color := PainterSkin.DefaultEditorTextColor(True)
  else
    Canvas.Font.Color := PainterSkin.DefaultVGridContentTextColor;
end;

procedure TJvInspectorSkinPainter.ApplyValueFont;
begin
  inherited ApplyValueFont;
  if (Item <> nil) and TItemAcceso(Item).IsCategory then
    Canvas.Font.Color := PainterSkin.DefaultVGridCategoryTextColor
  // FZ-ISSUE-2392: lo que no se puede cambiar aquí se ve atenuado.
  else if (Item <> nil) and Item.ReadOnly then
    Canvas.Font.Color := PainterSkin.DefaultEditorTextColor(True)
  else
    Canvas.Font.Color := PainterSkin.DefaultVGridContentTextColor;
end;

procedure TJvInspectorSkinPainter.PrepararImagenes;
var
  Fondo, Linea: TColor;

  procedure Dibujar(ABitmap: Vcl.Graphics.TBitmap; AConVertical: Boolean);
  begin
    ABitmap.SetSize(9, 9);
    ABitmap.Canvas.Brush.Color := Fondo;
    ABitmap.Canvas.Pen.Color := Linea;
    ABitmap.Canvas.Rectangle(0, 0, 9, 9);
    ABitmap.Canvas.MoveTo(2, 4);
    ABitmap.Canvas.LineTo(7, 4);
    if AConVertical then
    begin
      ABitmap.Canvas.MoveTo(4, 2);
      ABitmap.Canvas.LineTo(4, 7);
    end;
  end;

begin
  Fondo := PainterSkin.DefaultVGridContentColor;
  Linea := PainterSkin.DefaultVGridContentTextColor;
  if (Fondo <> FColorImagenes) or (Linea <> FColorLineaImagenes) then
  begin
    Dibujar(FImagenContraer, False);
    Dibujar(FImagenExpandir, True);
    FColorImagenes := Fondo;
    FColorLineaImagenes := Linea;
  end;
end;

function TJvInspectorSkinPainter.GetCollapseImage: Vcl.Graphics.TBitmap;
begin
  if not TInspectorAcceso(Inspector).CollapseButton.Empty then
    Result := TInspectorAcceso(Inspector).CollapseButton
  else
  begin
    PrepararImagenes;
    Result := FImagenContraer;
  end;
end;

function TJvInspectorSkinPainter.GetExpandImage: Vcl.Graphics.TBitmap;
begin
  if not TInspectorAcceso(Inspector).ExpandButton.Empty then
    Result := TInspectorAcceso(Inspector).ExpandButton
  else
  begin
    PrepararImagenes;
    Result := FImagenExpandir;
  end;
end;

procedure TJvInspectorSkinPainter.AjustarEditor;
var
  Acceso: TItemAcceso;
  Edit: TEditAcceso;
  Fondo, Texto: TColor;
begin
  Acceso := TItemAcceso(Item);
  if (Acceso.EditCtrl = nil) or Acceso.EditCtrlDestroying then
    Exit;
  Edit := TEditAcceso(Acceso.EditCtrl);
  // InitEdit pone clWindow a los editables y el color del canvas a los
  // de solo lectura (iifEditFixed).
  if Edit.ReadOnly then
    Fondo := PainterSkin.DefaultVGridContentColor
  else
    Fondo := PainterSkin.DefaultEditorBackgroundColor(False);
  Texto := PainterSkin.DefaultEditorTextColor(False);
  if Edit.Color <> Fondo then
    Edit.Color := Fondo;
  if Edit.Font.Color <> Texto then
    Edit.Font.Color := Texto;
  if Acceso.ListBox <> nil then
  begin
    if TListBox(Acceso.ListBox).Color <> Fondo then
      TListBox(Acceso.ListBox).Color := Fondo;
    if TListBox(Acceso.ListBox).Font.Color <> Texto then
      TListBox(Acceso.ListBox).Font.Color := Texto;
  end;
end;

procedure TJvInspectorSkinPainter.DoPaint;
var
  Insp: TInspectorAcceso;
  Categoria: TJvCustomInspectorItem;
  EndOfList, EndOfCat: Boolean;
  LeftX: Integer;
  LineaFuerte, LineaSuave: TColor;
  rValor: TRect;
  sEstado: string;
begin
  inherited DoPaint;
  if (Item is TJvInspectorBooleanItem) and
    TJvInspectorBooleanItem(Item).ShowAsCheckBox and
    Assigned(Item.Data) and Item.Data.IsAssigned then
  begin
    if Item.Data.AsOrdinal <> 0 then
      sEstado := SValorLogicoSi
    else
      sEstado := SValorLogicoNo;
    rValor := Rects[iprValue];
    Inc(rValor.Left, 22);
    ApplyValueFont;
    Winapi.Windows.DrawText(Canvas.Handle, PChar(sEstado), -1, rValor,
      DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX);
  end;

  // Repinta encima las lineas que el ancestro dibuja con clBtnShadow y
  // clBtnFace, con la misma logica de TJvInspectorDotNETPainter.DoPaint.
  Insp := TInspectorAcceso(Inspector);
  Categoria := TItemAcceso(Item).BaseCategory;
  LineaFuerte := PainterSkin.DefaultVGridBandLineColor;
  LineaSuave := PainterSkin.DefaultVGridLineColor;

  EndOfList := Succ(ItemIndex) >= Insp.VisibleCount;
  if not EndOfList then
    EndOfCat := (Categoria <> nil) and (Categoria <>
      TItemAcceso(Insp.VisibleItems[Succ(ItemIndex)]).BaseCategory)
  else
    EndOfCat := Categoria <> nil;

  if EndOfCat or (TItemAcceso(Item).IsCategory and (Item.Level = 0)) then
    Canvas.Pen.Color := LineaFuerte
  else
    Canvas.Pen.Color := LineaSuave;
  if not EndOfList and not EndOfCat then
    LeftX := Rects[iprItem].Left + RealButtonAreaWidth
  else
    LeftX := Rects[iprItem].Left;
  Canvas.MoveTo(Rects[iprItem].Right, Rects[iprItem].Bottom);
  Canvas.LineTo(Pred(LeftX), Rects[iprItem].Bottom);

  if (Categoria <> nil) and (Item <> Categoria) then
  begin
    Canvas.Pen.Color := LineaFuerte;
    Canvas.MoveTo(Rects[iprItem].Left + RealButtonAreaWidth,
      Rects[iprItem].Top);
    Canvas.LineTo(Rects[iprItem].Left + RealButtonAreaWidth,
      Succ(Rects[iprItem].Bottom));
  end;

  if Item = Insp.Selected then
    AjustarEditor;
end;

end.
