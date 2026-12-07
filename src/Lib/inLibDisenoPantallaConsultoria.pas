{ Diseño visual de un mantenimiento completo de Consultoría. }
unit inLibDisenoPantallaConsultoria;

interface

uses
  System.Classes, System.JSON, Vcl.Forms, Vcl.ScriptForm, cxButtons,
  cxGridDBTableView,
  cxPC, UniDataPaginasExtension;

type
  TDisenoPantallaConsultoria = class(TComponent)
  private
    FFormulario: TScriptForm;
    function Vista(const ANombre: string): TcxGridDBTableView;
  public
    constructor Crear(AOwner: TComponent; const ATexto: string);
    procedure Generar(const APagina: TPaginaExtension;
      ARepo: TRepositorioPaginas; AOrdenLista: Boolean);
    function Guardar: string;
    procedure LeerLista(var APagina: TPaginaExtension);
    procedure Validar;
    procedure AplicarVista(AVista: TcxGridDBTableView; APPI: Integer);
    procedure AplicarPestana(APestana: TcxTabSheet; AObligatoria: Boolean);
    procedure AplicarBoton(ABoton: TcxButton; AObligatorio: Boolean);
    function RequiereFormularioDeScript: Boolean;
    class function BotonesLaterales(AFormulario: TCustomForm):
      TArray<TcxButton>; static;
    function AltoDetalle(APPI: Integer): Integer;
  end;

function ArchivoPantalla(AArchivos: TJSONObject;
  const AUnidad: string): string;

implementation

uses
  System.SysUtils, System.StrUtils, System.Math, System.Hash, Winapi.Windows,
  System.Variants, System.Generics.Collections, System.Generics.Defaults,
  Vcl.Controls, Vcl.ExtCtrls, Vcl.Graphics,
  cxGrid, cxGridLevel, cxLabel, cxSplitter, cxGridCustomTableView,
  cxStyles, cxEdit, cxTextEdit, cxDBNavigator, System.TypInfo,
  inLibIdiomaConsultoria, inLibErroresBBDD;

type
  TColorFilasConsultoria = class(TComponent)
  private
    FCampo: string;
    FColorSinValor, FColorConValor: TColor;
    FColoresPorValor: TStrings;
    FColumna: TcxGridDBColumn;
    FVista: TcxGridDBTableView;
    FEstiloSinValor, FEstiloConValor: TcxStyle;
    FEstiloAnterior: TcxGridGetCellStyleEvent;
    FEstilosPorValor: TDictionary<string, TcxStyle>;
    procedure FijarColoresPorValor(AValor: TStrings);
    function LeerColoresPorValor: TDictionary<string, TColor>;
    function CrearEstilo(AColor: TColor): TcxStyle;
    procedure ObtenerEstilo(Sender: TcxCustomGridTableView;
      ARegistro: TcxCustomGridRecord; AItem: TcxCustomGridTableItem;
      var AEstilo: TcxStyle);
  protected
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Aplicar(AVista: TcxGridDBTableView);
  published
    property Campo: string read FCampo write FCampo;
    property ColorSinValor: TColor read FColorSinValor
      write FColorSinValor default clNone;
    property ColorConValor: TColor read FColorConValor
      write FColorConValor default clNone;
    property ColoresPorValor: TStrings read FColoresPorValor
      write FijarColoresPorValor;
  end;

const
  PPI_DISENO = 96;
  ANCHO_PANTALLA = 1000;
  ALTO_PANTALLA = 610;
  ANCHO_BOTONES = 170;
  PREFIJO_COLOR_FILAS = 'colorFilas';

constructor TColorFilasConsultoria.Create(AOwner: TComponent);
begin
  inherited;
  FColorSinValor := clNone;
  FColorConValor := clNone;
  FColoresPorValor := TStringList.Create;
end;

destructor TColorFilasConsultoria.Destroy;
begin
  if Assigned(FVista) and not (csDestroying in FVista.ComponentState) then
    FVista.Styles.OnGetContentStyle := FEstiloAnterior;
  FEstilosPorValor.Free;
  FColoresPorValor.Free;
  inherited;
end;

procedure TColorFilasConsultoria.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FVista) then
    FVista := nil;
end;

procedure TColorFilasConsultoria.FijarColoresPorValor(AValor: TStrings);
begin
  FColoresPorValor.Assign(AValor);
end;

function TColorFilasConsultoria.LeerColoresPorValor:
  TDictionary<string, TColor>;
var
  i: Integer;
  sValor, sColor: string;
  iColor: TColor;
begin
  Result := TDictionary<string, TColor>.Create(
    TIStringComparer.Ordinal);
  try
    for i := 0 to FColoresPorValor.Count - 1 do
      if Trim(FColoresPorValor[i]) <> '' then
      begin
        sValor := Trim(FColoresPorValor.Names[i]);
        sColor := Trim(FColoresPorValor.ValueFromIndex[i]);
        if (sValor = '') or not TryStringToColor(sColor, iColor) then
          raise EValidacionBBDD.CreateFmt(TextoConsultoria(
            'La regla de color «%s» debe tener el formato valor=color.'),
            [FColoresPorValor[i]]);
        if not Result.TryAdd(sValor, iColor) then
          raise EValidacionBBDD.CreateFmt(TextoConsultoria(
            'El color del valor «%s» está repetido.'), [sValor]);
      end;
  except
    Result.Free;
    raise;
  end;
end;

function TColorFilasConsultoria.CrearEstilo(AColor: TColor): TcxStyle;
begin
  Result := nil;
  if AColor <> clNone then
  begin
    Result := TcxStyle.Create(Self);
    Result.Color := AColor;
  end;
end;

procedure TColorFilasConsultoria.Aplicar(AVista: TcxGridDBTableView);
var
  oColores: TDictionary<string, TColor>;
  oRegla: TPair<string, TColor>;
begin
  if Campo <> '' then
    FColumna := AVista.GetColumnByFieldName(Campo);
  if Assigned(FColumna) and ((ColorSinValor <> clNone) or
    (ColorConValor <> clNone) or (ColoresPorValor.Count > 0)) then
  begin
    FEstiloSinValor := CrearEstilo(ColorSinValor);
    FEstiloConValor := CrearEstilo(ColorConValor);
    if ColoresPorValor.Count > 0 then
    begin
      oColores := LeerColoresPorValor;
      try
        FEstilosPorValor := TDictionary<string, TcxStyle>.Create(
          TIStringComparer.Ordinal);
        for oRegla in oColores do
          FEstilosPorValor.Add(oRegla.Key, CrearEstilo(oRegla.Value));
      finally
        oColores.Free;
      end;
    end;
    FVista := AVista;
    AVista.FreeNotification(Self);
    FEstiloAnterior := AVista.Styles.OnGetContentStyle;
    AVista.Styles.OnGetContentStyle := ObtenerEstilo;
  end;
end;

procedure TColorFilasConsultoria.ObtenerEstilo(Sender: TcxCustomGridTableView;
  ARegistro: TcxCustomGridRecord; AItem: TcxCustomGridTableItem;
  var AEstilo: TcxStyle);
var
  vEstado: Variant;
  oEstilo, oEstiloValor: TcxStyle;
begin
  AEstilo := nil;
  if Assigned(FEstiloAnterior) then
    FEstiloAnterior(Sender, ARegistro, AItem, AEstilo);
  if Assigned(ARegistro) and ARegistro.IsData then
  begin
    vEstado := ARegistro.Values[FColumna.Index];
    if VarIsEmpty(vEstado) or VarIsNull(vEstado) or
      (VarIsStr(vEstado) and (Trim(VarToStr(vEstado)) = '')) then
      oEstilo := FEstiloSinValor
    else
    begin
      oEstilo := FEstiloConValor;
      if Assigned(FEstilosPorValor) and
        FEstilosPorValor.TryGetValue(Trim(VarToStr(vEstado)),
          oEstiloValor) then
        oEstilo := oEstiloValor;
    end;
    if Assigned(oEstilo) then
      AEstilo := oEstilo;
  end;
end;

function ArchivoPantalla(AArchivos: TJSONObject;
  const AUnidad: string): string;
var
  oArchivo: TJSONValue;
begin
  Result := '';
  if AUnidad <> '' then
  begin
    oArchivo := AArchivos.GetValue(LowerCase(AUnidad) + '.sfm');
    if oArchivo is TJSONString then
      Result := oArchivo.Value;
  end;
end;

constructor TDisenoPantallaConsultoria.Crear(AOwner: TComponent;
  const ATexto: string);
var
  oTexto: TStringStream;
  oBinario: TMemoryStream;
begin
  inherited Create(AOwner);
  FFormulario := TScriptForm.CreateNew(Self);
  if ATexto <> '' then
  begin
    oTexto := TStringStream.Create(ATexto, TEncoding.UTF8);
    oBinario := TMemoryStream.Create;
    try
      ObjectTextToBinary(oTexto, oBinario);
      oBinario.Position := 0;
      oBinario.ReadComponent(FFormulario);
    finally
      oBinario.Free;
      oTexto.Free;
    end;
  end
  else
    FFormulario.ScaleForPPI(PPI_DISENO);
end;

function TDisenoPantallaConsultoria.Guardar: string;
var
  oTexto: TStringStream;
  oBinario: TMemoryStream;
begin
  oTexto := TStringStream.Create('', TEncoding.UTF8);
  oBinario := TMemoryStream.Create;
  try
    oBinario.WriteComponent(FFormulario);
    oBinario.Position := 0;
    ObjectBinaryToText(oBinario, oTexto);
    Result := oTexto.DataString;
  finally
    oBinario.Free;
    oTexto.Free;
  end;
end;

function TDisenoPantallaConsultoria.Vista(
  const ANombre: string): TcxGridDBTableView;
var
  oComponente: TComponent;
begin
  Result := nil;
  oComponente := FFormulario.FindComponent(ANombre);
  if oComponente is TcxGridDBTableView then
    Result := TcxGridDBTableView(oComponente);
end;

procedure TDisenoPantallaConsultoria.Generar(const APagina: TPaginaExtension;
  ARepo: TRepositorioPaginas; AOrdenLista: Boolean);
var
  oArea, oBarra, oLateral, oMarcador: TPanel;
  oLista, oFicha, oDetalle: TcxTabSheet;
  oPagina: TPaginaExtension;
  oPestanas, oDetalles: TcxPageControl;
  oDivisor: TcxSplitter;
  oRotulo: TcxLabel;
  oBuscar: TcxTextEdit;
  oNavegador: TcxDBNavigator;
  oCampos, oRotulos, oAnchos: TStringList;
  oEstilos: TcxStyleRepository;
  oEstilo: TcxStyle;
  oPublicadas: TArray<TPaginaExtension>;
  sSufijo: string;
  i: Integer;

  function Panel(APadre: TWinControl; const ANombre: string;
    AAlign: TAlign): TPanel;
  begin
    Result := TPanel.Create(FFormulario);
    Result.Name := ANombre;
    Result.Parent := APadre;
    Result.BevelOuter := bvNone;
    Result.ShowCaption := False;
    Result.Align := AAlign;
  end;

  function Pestana(AControl: TcxPageControl; const ANombre,
    ARotulo: string): TcxTabSheet;
  var
    oComponente: TComponent;
  begin
    oComponente := FFormulario.FindComponent(ANombre);
    if oComponente is TcxTabSheet then
      Result := TcxTabSheet(oComponente)
    else
    begin
      Result := TcxTabSheet.Create(FFormulario);
      Result.Name := ANombre;
      Result.PageControl := AControl;
      Result.Caption := ARotulo;
    end;
  end;

  procedure Boton(const ANombre, ARotulo: string; AY: Integer);
  var
    oBoton: TcxButton;
  begin
    oBoton := TcxButton.Create(FFormulario);
    oBoton.Name := ANombre;
    oBoton.Parent := oLateral;
    oBoton.SetBounds(5, AY, ANCHO_BOTONES - 10, 32);
    oBoton.Caption := TextoConsultoria(ARotulo);
    if AY > 100 then
      oBoton.Anchors := [akLeft, akRight, akBottom];
  end;

  procedure Rejilla(APadre: TWinControl; const ARejilla, AVista: string;
    AReordenar, AActualizar: Boolean);
  var
    oRejilla: TcxGrid;
    oVista: TcxGridDBTableView;
    oColumna: TcxGridDBColumn;
    oColor: TColorFilasConsultoria;
    sCampo, sEstilo: string;
    j: Integer;
  begin
    oVista := Vista(AVista);
    if not Assigned(oVista) then
    begin
      FFormulario.FindComponent(ARejilla).Free;
      oRejilla := TcxGrid.Create(FFormulario);
      oRejilla.Name := ARejilla;
      oRejilla.Parent := APadre;
      oRejilla.Align := alClient;
      oVista := oRejilla.CreateView(TcxGridDBTableView) as TcxGridDBTableView;
      oVista.Name := AVista;
      oRejilla.Levels.Add.GridView := oVista;
      oVista.OptionsView.GroupByBox := False;
    end;
    if not Assigned(FFOrmulario.FindComponent(PREFIJO_COLOR_FILAS + AVista))
      then
    begin
      oColor := TColorFilasConsultoria.Create(FFOrmulario);
      oColor.Name := PREFIJO_COLOR_FILAS + AVista;
    end;
    oVista.BeginUpdate;
    try
      for j := oVista.ColumnCount - 1 downto 0 do
        if oCampos.IndexOf(oVista.Columns[j].DataBinding.FieldName) < 0 then
          oVista.Columns[j].Free;
      for j := 0 to oCampos.Count - 1 do
      begin
        sCampo := oCampos[j];
        oColumna := oVista.GetColumnByFieldName(sCampo);
        if not Assigned(oColumna) then
        begin
          oColumna := oVista.CreateColumn;
          oColumna.Name := 'col' + AVista +
            Copy(THashSHA2.GetHashString(LowerCase(sCampo)), 1, 16);
          oColumna.DataBinding.FieldName := sCampo;
          oColumna.Caption := sCampo;
          oColumna.Width := StrToIntDef(oAnchos.Values[sCampo],
            AnchoColumnaConsultoria);
          if oRotulos.Values[sCampo] <> '' then
            oColumna.Caption := oRotulos.Values[sCampo];
        end;
        if AActualizar then
        begin
          oColumna.Caption := oRotulos.Values[sCampo];
          if oColumna.Caption = '' then
            oColumna.Caption := sCampo;
          oColumna.Width := StrToIntDef(oAnchos.Values[sCampo],
            AnchoColumnaConsultoria);
        end;
        if not Assigned(oColumna.Styles.Content) then
        begin
          sEstilo := 'est' + Copy(THashSHA2.GetHashString(
            AVista + '/' + LowerCase(sCampo)), 1, 20);
          oEstilo := FFormulario.FindComponent(sEstilo) as TcxStyle;
          if not Assigned(oEstilo) then
          begin
            oEstilo := oEstilos.CreateItem(TcxStyle) as TcxStyle;
            oEstilo.Name := sEstilo;
          end;
          oColumna.Styles.Content := oEstilo;
        end;
        if AReordenar then
          oColumna.Index := j;
      end;
    finally
      oVista.EndUpdate;
    end;
  end;

begin
  FFormulario.Name := APagina.UnidadPantalla;
  oPestanas := FFormulario.FindComponent('pcPantalla') as TcxPageControl;
  if not Assigned(oPestanas) then
  begin
    FFormulario.Caption := APagina.Nombre;
    FFormulario.ClientWidth := ANCHO_PANTALLA;
    FFormulario.ClientHeight := ALTO_PANTALLA;
    oLateral := Panel(FFormulario, 'pnlBotones', alRight);
    oLateral.Width := ANCHO_BOTONES;
    Boton('btnImprimir', 'Imprimir', 48);
    Boton('btnGrabar', 'Grabar', ALTO_PANTALLA - 110);
    Boton('btnCancelar', 'Cancelar', ALTO_PANTALLA - 74);
    Boton('btnSalir', 'Salir', ALTO_PANTALLA - 38);
    oArea := Panel(FFormulario, 'pButtonPage', alClient);
    oBarra := Panel(oArea, 'pnlBusqueda', alTop);
    oBarra.Height := 40;
    oRotulo := TcxLabel.Create(FFormulario);
    oRotulo.Name := 'lblTextoaBuscar';
    oRotulo.Parent := oBarra;
    oRotulo.Left := 8;
    oRotulo.Top := 8;
    oRotulo.Caption := TextoConsultoria('Texto a buscar');
    oBuscar := TcxTextEdit.Create(FFormulario);
    oBuscar.Name := 'edtBusqGlobal';
    oBuscar.Parent := oBarra;
    oBuscar.SetBounds(136, 6, 194, 25);
    oNavegador := TcxDBNavigator.Create(FFormulario);
    oNavegador.Name := 'nvNavegador';
    oNavegador.Parent := oBarra;
    oNavegador.SetBounds(341, 6, 302, 28);
    oPestanas := TcxPageControl.Create(FFormulario);
    oPestanas.Name := 'pcPantalla';
    oPestanas.Parent := oArea;
    oPestanas.Align := alClient;
  end;
  oLista := Pestana(oPestanas, 'tsLista', TextoConsultoria('Lista'));
  oFicha := Pestana(oPestanas, 'tsFicha', TextoConsultoria('Ficha'));
  oFicha.TabVisible := (APagina.Clase = 'Pantalla') and
    (APagina.Tipo = Tabla);
  oMarcador := FFormulario.FindComponent('pnlFicha') as TPanel;
  if not Assigned(oMarcador) then
  begin
    oMarcador := Panel(oFicha, 'pnlFicha', alClient);
    oMarcador.ShowCaption := True;
    oMarcador.Caption := TextoConsultoria('Edite los campos en Ficha.');
  end;
  oEstilos := FFormulario.FindComponent('estilosColumnas') as
    TcxStyleRepository;
  if not Assigned(oEstilos) then
  begin
    oEstilos := TcxStyleRepository.Create(FFormulario);
    oEstilos.Name := 'estilosColumnas';
  end;
  oCampos := TStringList.Create;
  oRotulos := TStringList.Create;
  oAnchos := TStringList.Create;
  try
    oCampos.CommaText := APagina.Campos;
    oRotulos.Text := APagina.RotulosLista;
    oAnchos.Text := APagina.AnchosLista;
    Rejilla(oLista, 'cxGrdPrincipal', 'cxGrdDBTabPrin',
      AOrdenLista, AOrdenLista);
    oDetalles := FFormulario.FindComponent('pcDetalles') as TcxPageControl;
    if (Length(APagina.Detalles) > 0) and not Assigned(oDetalles) then
    begin
      oDetalles := TcxPageControl.Create(FFormulario);
      oDetalles.Name := 'pcDetalles';
      oDetalles.Parent := oFicha;
      oDetalles.Align := alBottom;
      oDetalles.Height := 220;
    end;
    oDivisor := FFormulario.FindComponent('splDetalles') as TcxSplitter;
    if Assigned(oDetalles) and not Assigned(oDivisor) then
    begin
      oDivisor := TcxSplitter.Create(FFormulario);
      oDivisor.Name := 'splDetalles';
      oDivisor.Parent := oFicha;
      oDivisor.AlignSplitter := salBottom;
      oDivisor.Control := oDetalles;
      oDivisor.Top := oDetalles.Top - oDivisor.Height;
    end;
    if Assigned(oDetalles) then
    begin
      for i := oDetalles.PageCount - 1 downto High(APagina.Detalles) + 1 do
      begin
        sSufijo := IntToStr(i + 1);
        FFormulario.FindComponent('grdDetalle' + sSufijo).Free;
        FFormulario.FindComponent(PREFIJO_COLOR_FILAS +
          'tvDetalle' + sSufijo).Free;
        oDetalles.Pages[i].Free;
      end;
      oDetalles.Visible := Length(APagina.Detalles) > 0;
      oDivisor.Visible := oDetalles.Visible;
      oPublicadas := ARepo.Publicaciones;
      for i := 0 to High(APagina.Detalles) do
      begin
        sSufijo := IntToStr(i + 1);
        oDetalle := Pestana(oDetalles, 'tsDetalle' + sSufijo,
          Format('&%d %s', [i + 1, APagina.Detalles[i].Titulo]));
        ARepo.ColumnasDetalleDiseno(APagina.Detalles[i], oCampos);
        oRotulos.Clear;
        oAnchos.Clear;
        for oPagina in oPublicadas do
          if SameText(oPagina.Grupo, APagina.Grupo) and
            (oPagina.Tipo = Tabla) and
            SameText(oPagina.Origen, APagina.Detalles[i].Origen) then
          begin
            oRotulos.Text := oPagina.RotulosLista;
            oAnchos.Text := oPagina.AnchosLista;
            Break;
          end;
        Rejilla(oDetalle, 'grdDetalle' + sSufijo, 'tvDetalle' + sSufijo,
          False, False);
      end;
    end;
  finally
    oAnchos.Free;
    oRotulos.Free;
    oCampos.Free;
  end;
  oPestanas.ActivePage := oLista;
end;

procedure TDisenoPantallaConsultoria.Validar;
const
  CONTROLES: array[0..5] of string = ('pcPantalla', 'tsLista',
    'cxGrdPrincipal', 'btnGrabar', 'btnCancelar', 'btnSalir');
var
  sNombre: string;
  oComponente: TComponent;
  i: Integer;
begin
  for sNombre in CONTROLES do
  begin
    oComponente := FFormulario.FindComponent(sNombre);
    if not (oComponente is TControl) or not TControl(oComponente).Enabled or
      ((oComponente is TcxTabSheet) and
        not TcxTabSheet(oComponente).TabVisible) or
      (not (oComponente is TcxTabSheet) and not TControl(oComponente).Visible)
      then
      raise EValidacionBBDD.CreateFmt(TextoConsultoria(
        'Restaure el control obligatorio «%s» en Pantalla.'), [sNombre]);
  end;
  if not Assigned(Vista('cxGrdDBTabPrin')) then
    raise EValidacionBBDD.CreateFmt(TextoConsultoria(
      'Restaure el control obligatorio «%s» en Pantalla.'), ['cxGrdDBTabPrin']);
  for i := 0 to FFormulario.ComponentCount - 1 do
  begin
    oComponente := FFormulario.Components[i];
    if (oComponente is TColorFilasConsultoria) and
      (TColorFilasConsultoria(oComponente).ColoresPorValor.Count > 0) then
      TColorFilasConsultoria(oComponente).LeerColoresPorValor.Free;
  end;
end;

procedure TDisenoPantallaConsultoria.LeerLista(var APagina: TPaginaExtension);
var
  oVista: TcxGridDBTableView;
  oCampos, oOrden, oRotulos, oAnchos: TStringList;
  oColumna: TcxGridDBColumn;
  sCampo: string;
  i, j: Integer;
begin
  oVista := Vista('cxGrdDBTabPrin');
  if Assigned(oVista) then
  begin
    oCampos := TStringList.Create;
    oOrden := TStringList.Create;
    oRotulos := TStringList.Create;
    oAnchos := TStringList.Create;
    try
      oCampos.CommaText := APagina.Campos;
      oRotulos.Text := APagina.RotulosLista;
      oAnchos.Text := APagina.AnchosLista;
      for i := 0 to oVista.ColumnCount - 1 do
      begin
        oColumna := oVista.Columns[i];
        sCampo := oColumna.DataBinding.FieldName;
        if (sCampo <> '') and (oOrden.IndexOf(sCampo) < 0) then
        begin
          oOrden.Add(sCampo);
          oRotulos.Values[sCampo] := oColumna.Caption;
          oAnchos.Values[sCampo] := IntToStr(MulDiv(oColumna.Width,
            PPI_DISENO, FFormulario.CurrentPPI));
        end;
      end;
      for sCampo in oCampos do
        if oOrden.IndexOf(sCampo) < 0 then
          oOrden.Add(sCampo);
      APagina.Campos := oOrden.CommaText;
      APagina.RotulosLista := oRotulos.Text;
      APagina.AnchosLista := oAnchos.Text;
    finally
      oAnchos.Free;
      oRotulos.Free;
      oOrden.Free;
      oCampos.Free;
    end;
  end;
  // Los campos añadidos al diseño del detalle también deben consultarse.
  // Una configuración vacía ya consulta todos los campos de su origen.
  if Length(APagina.Detalles) > 0 then
  begin
    APagina.Detalles := Copy(APagina.Detalles);
    oCampos := TStringList.Create;
    try
      for i := 0 to High(APagina.Detalles) do
      begin
        oVista := Vista('tvDetalle' + IntToStr(i + 1));
        if Assigned(oVista) and (APagina.Detalles[i].Campos <> '') then
        begin
          oCampos.CommaText := APagina.Detalles[i].Campos;
          for j := 0 to oVista.ColumnCount - 1 do
          begin
            sCampo := oVista.Columns[j].DataBinding.FieldName;
            if (sCampo <> '') and (oCampos.IndexOf(sCampo) < 0) then
              oCampos.Add(sCampo);
          end;
          APagina.Detalles[i].Campos := oCampos.CommaText;
        end;
      end;
    finally
      oCampos.Free;
    end;
  end;
end;

procedure TDisenoPantallaConsultoria.AplicarVista(AVista: TcxGridDBTableView;
  APPI: Integer);
var
  oModelo: TcxGridDBTableView;
  oColumna, oReal: TcxGridDBColumn;
  oEstilo: TcxStyle;
  oOrigen, oDestino: PPropInfo;
  oComponente: TComponent;
  oColor, oRegla: TColorFilasConsultoria;
  i, iOrden: Integer;
begin
  oModelo := Vista(AVista.Name);
  if Assigned(oModelo) then
  begin
    AVista.BeginUpdate;
    try
      AVista.OptionsView.GroupByBox := oModelo.OptionsView.GroupByBox;
      AVista.OptionsView.Footer := oModelo.OptionsView.Footer;
      AVista.OptionsView.CellAutoHeight := oModelo.OptionsView.CellAutoHeight;
      AVista.OptionsView.DataRowHeight := MulDiv(
        oModelo.OptionsView.DataRowHeight, APPI, FFormulario.CurrentPPI);
      AVista.OptionsCustomize.ColumnFiltering :=
        oModelo.OptionsCustomize.ColumnFiltering;
      iOrden := 0;
      for i := 0 to oModelo.ColumnCount - 1 do
      begin
        oColumna := oModelo.Columns[i];
        oReal := AVista.GetColumnByFieldName(oColumna.DataBinding.FieldName);
        if Assigned(oReal) and (oReal.Index >= iOrden) then
        begin
          oReal.Index := iOrden;
          Inc(iOrden);
          oReal.Caption := oColumna.Caption;
          oReal.Width := MulDiv(oColumna.Width, APPI, FFormulario.CurrentPPI);
          oReal.Visible := oColumna.Visible;
          oReal.HeaderAlignmentHorz := oColumna.HeaderAlignmentHorz;
          oReal.HeaderHint := oColumna.HeaderHint;
          oReal.Summary.Assign(oColumna.Summary);
          if oColumna.GroupIndex >= 0 then
            oReal.GroupIndex := oColumna.GroupIndex;
          if oColumna.SortIndex >= 0 then
          begin
            oReal.SortIndex := oColumna.SortIndex;
            oReal.SortOrder := oColumna.SortOrder;
          end;
          oReal.Options.Editing := oReal.Options.Editing and
            oColumna.Options.Editing;
          if (oReal.Properties <> nil) and (oColumna.Properties <> nil) then
          begin
            oReal.Properties.Alignment.Assign(oColumna.Properties.Alignment);
            oOrigen := GetPropInfo(oColumna.Properties, 'DisplayFormat');
            oDestino := GetPropInfo(oReal.Properties, 'DisplayFormat');
            if Assigned(oOrigen) and Assigned(oDestino) then
              SetStrProp(oReal.Properties, oDestino,
                GetStrProp(oColumna.Properties, oOrigen));
          end;
          if Assigned(oColumna.Styles.Content) and
            (oColumna.Styles.Content.AssignedValues <> []) then
          begin
            oEstilo := TcxStyle.Create(Self);
            oEstilo.Assign(oColumna.Styles.Content);
            oReal.Styles.Content := oEstilo;
          end;
        end;
      end;
      oComponente := FFormulario.FindComponent(PREFIJO_COLOR_FILAS +
        AVista.Name);
      if oComponente is TColorFilasConsultoria then
      begin
        oRegla := TColorFilasConsultoria(oComponente);
        oColor := TColorFilasConsultoria.Create(Self);
        oColor.Campo := oRegla.Campo;
        oColor.ColorSinValor := oRegla.ColorSinValor;
        oColor.ColorConValor := oRegla.ColorConValor;
        oColor.ColoresPorValor := oRegla.ColoresPorValor;
        oColor.Aplicar(AVista);
      end;
    finally
      AVista.EndUpdate;
    end;
  end;
end;

procedure TDisenoPantallaConsultoria.AplicarPestana(APestana: TcxTabSheet;
  AObligatoria: Boolean);
var
  oModelo: TComponent;
begin
  oModelo := FFormulario.FindComponent(APestana.Name);
  if oModelo is TcxTabSheet then
  begin
    APestana.Caption := TcxTabSheet(oModelo).Caption;
    APestana.Hint := TcxTabSheet(oModelo).Hint;
    APestana.ShowHint := APestana.Hint <> '';
    if not AObligatoria then
    begin
      APestana.TabVisible := APestana.TabVisible and
        TcxTabSheet(oModelo).TabVisible;
      APestana.Enabled := APestana.Enabled and TcxTabSheet(oModelo).Enabled;
    end;
  end;
end;

procedure TDisenoPantallaConsultoria.AplicarBoton(ABoton: TcxButton;
  AObligatorio: Boolean);
var
  oModelo: TComponent;
begin
  if Assigned(ABoton) then
  begin
    oModelo := FFormulario.FindComponent(ABoton.Name);
    if oModelo is TcxButton then
    begin
      ABoton.Caption := TcxButton(oModelo).Caption;
      ABoton.Hint := TcxButton(oModelo).Hint;
      ABoton.ShowHint := ABoton.Hint <> '';
      if not AObligatorio then
      begin
        ABoton.Visible := ABoton.Visible and TcxButton(oModelo).Visible;
        ABoton.Enabled := ABoton.Enabled and TcxButton(oModelo).Enabled;
      end;
    end;
  end;
end;

function TDisenoPantallaConsultoria.AltoDetalle(APPI: Integer): Integer;
var
  oModelo: TComponent;
begin
  Result := 0;
  oModelo := FFormulario.FindComponent('pcDetalles');
  if oModelo is TcxPageControl then
    Result := Max(0, MulDiv(TcxPageControl(oModelo).Height, APPI,
      FFormulario.CurrentPPI));
end;

class function TDisenoPantallaConsultoria.BotonesLaterales(
  AFormulario: TCustomForm): TArray<TcxButton>;
var
  oPanel: TComponent;
  oBoton: TcxButton;
  i: Integer;
begin
  Result := nil;
  oPanel := AFormulario.FindComponent('pnlBotones');
  if not (oPanel is TPanel) then
    Exit;
  for i := 0 to AFormulario.ComponentCount - 1 do
    if AFormulario.Components[i] is TcxButton then
    begin
      oBoton := TcxButton(AFormulario.Components[i]);
      if (oBoton.Parent = oPanel) and not MatchText(oBoton.Name,
        ['btnImprimir', 'btnGrabar', 'btnCancelar', 'btnSalir']) then
        Result := Result + [oBoton];
    end;
end;

function TDisenoPantallaConsultoria.RequiereFormularioDeScript: Boolean;
begin
  Result := (FFormulario.SaveEvents.Values['Self.OnCreate'] <> '') or
    (Length(BotonesLaterales(FFormulario)) > 0);
end;

initialization
  RegisterClasses([TPanel, TcxLabel, TcxButton, TcxPageControl, TcxTabSheet,
    TcxSplitter, TcxGrid, TcxGridDBTableView, TcxGridDBColumn, TcxGridLevel,
    TcxStyleRepository, TcxStyle, TcxTextEdit, TcxDBNavigator,
    TColorFilasConsultoria]);

end.
