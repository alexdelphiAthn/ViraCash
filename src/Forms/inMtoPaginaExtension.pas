{ Lista, ficha y evento Antes de guardar de una página publicada. }
unit inMtoPaginaExtension;

interface

uses
  System.SysUtils, System.Classes, Data.DB, Uni, Vcl.Controls, Vcl.ExtCtrls, Vcl.Forms,
  cxPC, cxLabel, cxButtons, cxGrid, cxGridDBTableView, cxDBLookupComboBox,
  UniDataPaginasExtension;

type
  TRegistroExtension = class(TComponent)
  private
    FDatos: TDataSet;
    FBloqueado: string;
  public
    constructor Crear(AOwner: TComponent; ADatos: TDataSet;
      const ABloqueado: string = '');
  published
    function Campo(const Nombre: string): Variant;
    function Texto(const Nombre: string): string;
    function TieneCampo(const Nombre: string): Boolean;
    procedure Asignar(const Nombre: string; const Valor: Variant);
  end;

  TPestanaVinculada = class(TcxTabSheet)
  private
    FEnlace: TDataLink;
    FPanel: TComponent;
    FAviso: TcxLabel;
    FClave: Variant;
    FCampoMaestro, FMensajeSeleccion: string;
    FOcupada: Boolean;
    procedure Sincronizar(Sender: TObject);
  protected
    function Montar(const AClave: Variant): TComponent; virtual; abstract;
    // True si el contenido ya montado pasa a mostrar otro registro maestro
    // sin reconstruirse.
    function CambiarClave(const AClave: Variant): Boolean; virtual;
  public
    procedure Vincular(PC: TcxPageControl; DS: TDataSource;
      const ACampo, ATitulo, AMensajeSeleccion: string);
    destructor Destroy; override;
  end;

  // Listas de valores de los campos con selector de una página y la
  // configuración de sus columnas y editores.
  TSelectoresPagina = class(TComponent)
  private
    FRepo: TRepositorioPaginas;
    FPagina: TPaginaExtension;
    FCampos: TStringList;
    procedure BotonEditor(Sender: TObject; AButtonIndex: Integer);
  public
    constructor Crear(AOwner: TComponent; ARepo: TRepositorioPaginas;
      const APagina: TPaginaExtension);
    destructor Destroy; override;
    function TieneSelector(const ACampo: string): Boolean;
    // Lista completa de valores del campo; nil si no tiene selector.
    function Origen(const ACampo: string): TDataSource;
    procedure Refrescar;
    procedure ConfigurarColumna(AColumna: TcxGridDBColumn);
    // AOrigen sustituye a la lista completa, por ejemplo por una filtrada.
    procedure ConfigurarEditor(AEditor: TcxDBLookupComboBox;
      AOrigen: TDataSource = nil);
  end;

  TPanelPagina = class(TPanel)
  private
    FRepo: TRepositorioPaginas;
    FPagina: TPaginaExtension;
    FFormularioFicha: TCustomForm;
    FEnFicha: Boolean;
    FClave: Variant;
    FDatos: TUniQuery;
    FOrigen: TDataSource;
    FSelectores: TSelectoresPagina;
    FVista: TcxGridDBTableView;
    FNueva, FFicha: TcxButton;
    FParametros: TStringList;
    procedure Recargar(Sender: TObject);
    procedure MostrarFicha(Sender: TObject);
    procedure Guardar(Sender: TObject);
    procedure Imprimir(Sender: TObject);
    procedure AntesPost(DataSet: TDataSet);
  public
    class function Montar(AContenedor: TWinControl; ARepo: TRepositorioPaginas;
      const P: TPaginaExtension; AEnFicha: Boolean; const AClave: Variant;
      AParametros: TStrings = nil): TPanelPagina;
    procedure CambiarClave(const AClave: Variant);
    property FormularioFicha: TCustomForm read FFormularioFicha write FFormularioFicha;
    destructor Destroy; override;
  end;

procedure ComprobarScript(const Codigo: string; ARepo: TRepositorioPaginas);
// Ejecuta la unidad «antes de guardar» sobre el registro en edición.
procedure ProcesarScript(const Codigo: string; Datos: TDataSet;
  const Bloqueado, Proyecto: string; ARepo: TRepositorioPaginas);
procedure ConfigurarSelector(Propiedades: TcxLookupComboBoxProperties;
  Origen: TDataSource; const Etiqueta: string);
// Conecta con AOrigen los editores de datos colocados en el diseño de la
// ficha (los que tienen DataBinding.DataField) y devuelve cuántos son.
function EnlazarFichaDisenada(AFicha: TComponent; AOrigen: TDataSource;
  ASelectores: TSelectoresPagina): Integer;
procedure AbrirPaginaMenu(AOwner: TComponent; Repo: TRepositorioPaginas;
  const P: TPaginaExtension);
procedure MontarPestana(PC: TcxPageControl; DS: TDataSource;
  Repo: TRepositorioPaginas; const P: TPaginaExtension);
procedure RetirarPestanas(PC: TcxPageControl);

implementation

uses
  inLibColeccionesScripter,
  inLibIdiomaConsultoria, inLibTextosProyecto, inLibEnlacesConsultoria,
  inLibLiteralesProyecto,
  System.JSON, System.StrUtils,
  System.Variants, System.Rtti, System.TypInfo, System.UITypes, Vcl.Dialogs,
  inMtoModalImpConsultoria, cxGridLevel, cxDBEdit, cxTextEdit, cxCalendar, cxMemo,
  cxDropDownEdit, dxFilterPopupWindow, cxGridCustomTableView,
  inMtoFrmBase, inLibMensajesVcl, Vcl.ScripterInit, atScript, atPascal, inMtoProyectoConsultoria,
  System.Hash, cxEdit, inLibGenBusq, inMtoGenSearch, inLibErroresBBDD;

constructor TRegistroExtension.Crear(AOwner: TComponent; ADatos: TDataSet;
  const ABloqueado: string);
begin
  inherited Create(AOwner);
  FDatos := ADatos;
  FBloqueado := ABloqueado;
end;

function TRegistroExtension.Campo(const Nombre: string): Variant;
begin
  Result := FDatos.FieldByName(Nombre).Value;
end;

function TRegistroExtension.TieneCampo(const Nombre: string): Boolean;
begin
  Result := Assigned(FDatos) and Assigned(FDatos.FindField(Nombre));
end;

function TRegistroExtension.Texto(const Nombre: string): string;
begin
  Result := Trim(FDatos.FieldByName(Nombre).AsString);
end;

procedure TRegistroExtension.Asignar(const Nombre: string; const Valor: Variant);
begin
  if SameText(Nombre, FBloqueado) then
    raise EDatabaseError.Create(TextoConsultoria('El registro pertenece al mantenimiento activo.'));
  FDatos.FieldByName(Nombre).Value := Valor;
end;

procedure ProcesarScript(const Codigo: string; Datos: TDataSet;
  const Bloqueado, Proyecto: string; ARepo: TRepositorioPaginas);
var
  Motor: TatPascalScripter;
  Registro: TRegistroExtension;
  Error: string;
  Archivos: TJSONObject;
begin
  if Trim(Codigo) <> '' then
  begin
    Motor := TMotorPascalViraCash.Create(nil);
    Archivos := nil;
    Registro := TRegistroExtension.Crear(nil, Datos, Bloqueado);
    try
      if Proyecto <> '' then
        Archivos := TJSONObject.ParseJSONValue(Proyecto) as TJSONObject;
      TTextosProyecto.Crear(Motor, Archivos);
      TEnlacesConsultoria.Crear(Motor, ARepo.BuscarValorEnOrigen);
      Motor.LibOptions.UseScriptFiles := False;
      Motor.DefineClassByRTTI(TRegistroExtension, '', [mvPublished]);
      Motor.AddObject('Registro',Registro);
      Error := '';
      Motor.AddVariable('Error',Error);
      Motor.SourceCode.Text := ProcesarLiterales(CatalogoProyecto(Archivos),
        'AntesGuardar.psc', Codigo, IdiomaProyecto);
      Motor.Compile;
      if Assigned(Datos) then
      begin
        Motor.Execute;
        if Error <> '' then
          raise EValidacionBBDD.Create(Error);
      end;
    finally
      Motor.Free;
      Archivos.Free;
      Registro.Free;
    end;
  end;
end;

procedure ComprobarScript(const Codigo: string; ARepo: TRepositorioPaginas);
begin
  ProcesarScript(Codigo, nil, '', '', ARepo);
end;

function Boton(Padre: TWinControl; const Texto: string; X: Integer;
  AlPulsar: TNotifyEvent): TcxButton;
begin
  Result := TcxButton.Create(Padre);
  Result.Parent := Padre;
  Result.SetBounds(Padre.ScaleValue(X),Padre.ScaleValue(4),
    Padre.ScaleValue(110),Padre.ScaleValue(30));
  Result.Caption := TextoConsultoria(Texto);
  Result.OnClick := AlPulsar;
end;

class function TPanelPagina.Montar(AContenedor: TWinControl;
  ARepo: TRepositorioPaginas; const P: TPaginaExtension; AEnFicha: Boolean;
  const AClave: Variant; AParametros: TStrings): TPanelPagina;
var
  Barra: TPanel;
  Grid: TcxGrid;
begin
  Result := TPanelPagina.Create(AContenedor);
  try
    Result.Parent := AContenedor;
    Result.Align := alClient;
    Result.BevelOuter := bvNone;
    Result.ShowCaption := False;
    Result.FPagina := P;
    Result.FRepo := ARepo;
    Result.FEnFicha := AEnFicha;
    Result.FClave := AClave;
    Result.FParametros := TStringList.Create;
    if Assigned(AParametros) then
      Result.FParametros.Assign(AParametros);
    Result.FOrigen := TDataSource.Create(Result);
    Result.FOrigen.AutoEdit := False;
    if Length(P.Referencias) > 0 then
      Result.FSelectores := TSelectoresPagina.Crear(Result, ARepo, P);
    Barra := TPanel.Create(Result);
    Barra.Parent := Result;
    Barra.Align := alTop;
    Barra.Height := Barra.ScaleValue(39);
    Barra.BevelOuter := bvNone;
    Result.FNueva := Boton(Barra,'Nueva',6,Result.MostrarFicha);
    Result.FFicha := Boton(Barra,'Ficha',122,Result.MostrarFicha);
    Boton(Barra,'Actualizar',238,Result.Recargar);
    Boton(Barra,'Imprimir',354,Result.Imprimir);
    Grid := TcxGrid.Create(Result);
    Grid.Parent := Result;
    Grid.Align := alClient;
    Result.FVista := Grid.CreateView(TcxGridDBTableView) as TcxGridDBTableView;
    Grid.Levels.Add.GridView := Result.FVista;
    Result.FVista.OptionsData.Editing := False;
    Result.FVista.Filtering.ColumnPopupMode := fpmExcel;
    Result.FVista.OptionsView.ShowColumnFilterButtons := sfbAlways;
    Result.FVista.DateTimeHandling.IgnoreTimeForFiltering := True;
    Result.FVista.OptionsView.GroupByBox := P.Clase = 'Análisis';
    Result.FVista.DataController.DataSource := Result.FOrigen;
    Result.Recargar(nil);
  except
    Result.Free;
    raise;
  end;
end;

destructor TPanelPagina.Destroy;
begin
  FParametros.Free;
  FDatos.Free;
  inherited;
end;

constructor TSelectoresPagina.Crear(AOwner: TComponent;
  ARepo: TRepositorioPaginas; const APagina: TPaginaExtension);
var
  R: TReferenciaPagina;
  oOrigen: TDataSource;
  I: Integer;
begin
  inherited Create(AOwner);
  FRepo := ARepo;
  FPagina := APagina;
  FPagina.Referencias := Copy(APagina.Referencias);
  for I := 0 to High(FPagina.Referencias) do
    FPagina.Referencias[I].Etiqueta := RotuloProyecto(APagina.Proyecto,
      APagina.Referencias[I].Etiqueta);
  FCampos := TStringList.Create;
  FCampos.CaseSensitive := False;
  for R in FPagina.Referencias do
  begin
    oOrigen := TDataSource.Create(Self);
    oOrigen.DataSet := FRepo.Opciones(oOrigen, R, False, Null);
    FCampos.AddObject(R.Campo, oOrigen);
  end;
end;

destructor TSelectoresPagina.Destroy;
begin
  FCampos.Free;
  inherited;
end;

function TSelectoresPagina.Origen(const ACampo: string): TDataSource;
var
  iCampo: Integer;
begin
  Result := nil;
  iCampo := FCampos.IndexOf(ACampo);
  if iCampo >= 0 then
    Result := TDataSource(FCampos.Objects[iCampo]);
end;

function TSelectoresPagina.TieneSelector(const ACampo: string): Boolean;
begin
  Result := FCampos.IndexOf(ACampo) >= 0;
end;

procedure TSelectoresPagina.Refrescar;
var
  i: Integer;
begin
  for i := 0 to FCampos.Count - 1 do
    TDataSource(FCampos.Objects[i]).DataSet.Refresh;
end;

procedure TSelectoresPagina.ConfigurarColumna(AColumna: TcxGridDBColumn);
var
  R: TReferenciaPagina;
begin
  if FPagina.ReferenciaDe(AColumna.DataBinding.FieldName, R) then
  begin
    AColumna.Caption := R.Etiqueta;
    AColumna.PropertiesClass := TcxLookupComboBoxProperties;
    ConfigurarSelector(TcxLookupComboBoxProperties(AColumna.Properties),
      Origen(R.Campo), R.Etiqueta);
  end;
end;

procedure TSelectoresPagina.ConfigurarEditor(AEditor: TcxDBLookupComboBox;
  AOrigen: TDataSource);
const
  BOTON_BUSQUEDA = 1;
var
  R: TReferenciaPagina;
  oLista: TDataSource;
begin
  if FPagina.ReferenciaDe(AEditor.DataBinding.DataField, R) then
  begin
    oLista := AOrigen;
    if not Assigned(oLista) then
      oLista := Origen(R.Campo);
    ConfigurarSelector(AEditor.Properties, oLista, R.Etiqueta);
    if R.Busqueda then
    begin
      // La flecha despliega la lista; los tres puntos abren la búsqueda.
      if AEditor.Properties.Buttons.Count <= BOTON_BUSQUEDA then
        AEditor.Properties.Buttons.Add;
      AEditor.Properties.Buttons[BOTON_BUSQUEDA].Kind := bkEllipsis;
      AEditor.Properties.OnButtonClick := BotonEditor;
    end;
  end;
end;

procedure TSelectoresPagina.BotonEditor(Sender: TObject;
  AButtonIndex: Integer);
const
  BOTON_BUSQUEDA = 1;
  PREFIJO_NOMBRE = 'frmBusqCons';
var
  oEditor: TcxDBLookupComboBox;
  oDatos, oBusqueda: TDataSet;
  R: TReferenciaPagina;
  i: Integer;
begin
  if (AButtonIndex = BOTON_BUSQUEDA) and (Sender is TcxDBLookupComboBox) then
  begin
    oEditor := TcxDBLookupComboBox(Sender);
    oDatos := oEditor.DataBinding.DataSource.DataSet;
    if FPagina.ReferenciaDe(oEditor.DataBinding.DataField, R) and
       Assigned(oDatos) and oDatos.CanModify then
    begin
      // Consulta propia: la ventana de búsqueda filtra lo que recibe y la
      // lista del desplegable tiene que seguir completa.
      oBusqueda := FRepo.Opciones(nil, R, True, Null, True);
      try
        oBusqueda.FieldByName('clave').DisplayLabel :=
          TextoConsultoria('Código');
        oBusqueda.FieldByName('texto').DisplayLabel := R.Etiqueta;
        // El resto de campos del origen queda disponible en el menú de
        // columnas, sin mostrarse hasta que el usuario lo marque. Los dos
        // que ya salen como código y texto no se repiten.
        for i := 2 to oBusqueda.FieldCount - 1 do
          if SameText(oBusqueda.Fields[i].FieldName, R.Clave) or
             SameText(oBusqueda.Fields[i].FieldName, R.Texto) then
            oBusqueda.Fields[i].Visible := False
          else
            oBusqueda.Fields[i].Tag := CAMPO_OCULTO_HASTA_ELEGIRLO;
        if CrearBusquedaVisualMto.EjecutarBusquedaDataSet(R.Etiqueta,
             oBusqueda, PREFIJO_NOMBRE +
             Copy(THashSHA2.GetHashString(R.Origen + '/' + R.Clave), 1, 16),
             GetParentForm(oEditor)) and not oBusqueda.IsEmpty then
        begin
          if not (oDatos.State in dsEditModes) then
            oDatos.Edit;
          oDatos.FieldByName(R.Campo).Value :=
            oBusqueda.FieldByName('clave').Value;
        end;
      finally
        oBusqueda.Free;
      end;
    end;
  end;
end;

function EnlazarFichaDisenada(AFicha: TComponent; AOrigen: TDataSource;
  ASelectores: TSelectoresPagina): Integer;
var
  oComponente: TComponent;
  oEnlace: TObject;
  oCampo: TField;
  i: Integer;
begin
  Result := 0;
  for i := 0 to AFicha.ComponentCount - 1 do
  begin
    oComponente := AFicha.Components[i];
    oEnlace := nil;
    if IsPublishedProp(oComponente, 'DataBinding') then
      oEnlace := GetObjectProp(oComponente, 'DataBinding');
    if (oEnlace is TcxDBEditDataBinding) and
       (TcxDBEditDataBinding(oEnlace).DataField <> '') then
    begin
      TcxDBEditDataBinding(oEnlace).DataSource := AOrigen;
      if (oComponente is TcxDBLookupComboBox) and Assigned(ASelectores) then
        ASelectores.ConfigurarEditor(TcxDBLookupComboBox(oComponente));
      // Como en la ficha automática: lo que rellena el servidor va en gris.
      oCampo := nil;
      if Assigned(AOrigen.DataSet) then
        oCampo := AOrigen.DataSet.FindField(
          TcxDBEditDataBinding(oEnlace).DataField);
      if Assigned(oCampo) and oCampo.ReadOnly and
         (oComponente is TControl) then
        TControl(oComponente).Enabled := False;
      Inc(Result);
    end;
  end;
end;

procedure TPanelPagina.CambiarClave(const AClave: Variant);
begin
  FClave := AClave;
  Recargar(nil);
end;

procedure ConfigurarSelector(Propiedades: TcxLookupComboBoxProperties;
  Origen: TDataSource; const Etiqueta: string);
begin
  Propiedades.ListSource := Origen;
  Propiedades.KeyFieldNames := 'clave';
  // El código va primero en la lista; en la casilla se ve el texto.
  Propiedades.ListFieldNames := 'clave;texto';
  Propiedades.ListColumns[0].Caption := TextoConsultoria('Código');
  Propiedades.ListColumns[0].Width := 80;
  Propiedades.ListColumns[1].Caption := Etiqueta;
  Propiedades.ListColumns[1].Width := 270;
  Propiedades.ListFieldIndex := 1;
  Propiedades.DropDownListStyle := lsFixedList;
  Propiedades.DropDownAutoSize := False;
end;

procedure TPanelPagina.Recargar(Sender: TObject);
var
  Q, Anterior: TUniQuery;
  Nombres, Rotulos, Anchos: TStringList;
  F: TField;
  Col: TcxGridDBColumn;
begin
  if Assigned(FSelectores) and Assigned(Sender) then
    FSelectores.Refrescar;
  Q := FRepo.Abrir(FPagina,FEnFicha,FClave,FParametros);
  Anterior := FDatos;
  FDatos := Q;
  FDatos.BeforePost := AntesPost;
  FOrigen.DataSet := Q;
  Anterior.Free;
  FNueva.Enabled := not Q.ReadOnly;
  FFicha.Enabled := not Q.IsEmpty;
  // Las tablas y vistas conservan las mismas columnas al actualizar.
  if (FVista.ColumnCount > 0) and (FPagina.Tipo <> Procedimiento) then
    Exit;
  FVista.BeginUpdate;
  Nombres := TStringList.Create;
  Rotulos := TStringList.Create;
  Anchos := TStringList.Create;
  try
    FVista.ClearItems;
    Nombres.CommaText := FPagina.Campos;
    Rotulos.Text := FPagina.RotulosLista;
    TraducirRotulos(FPagina.Proyecto, Rotulos);
    Anchos.Text := FPagina.AnchosLista;
    for F in Q.Fields do
      if (FPagina.Tipo = Procedimiento) or (Nombres.IndexOf(F.FieldName)>=0) then
      begin
        Col := FVista.CreateColumn;
        Col.DataBinding.FieldName := F.FieldName;
        Col.Width := ScaleValue(StrToIntDef(Anchos.Values[F.FieldName],
          AnchoColumnaConsultoria));
        if Assigned(FSelectores) then
          FSelectores.ConfigurarColumna(Col);
        if Rotulos.Values[F.FieldName] <> '' then
          Col.Caption := Rotulos.Values[F.FieldName];
      end;
  finally
    Anchos.Free;
    Rotulos.Free;
    Nombres.Free;
    FVista.EndUpdate;
  end;
end;

procedure TPanelPagina.AntesPost(DataSet: TDataSet);
var
  Enlace: string;
  Campo: TField;
  R: TReferenciaPagina;
begin
  FRepo.ExigirVigente(FPagina);
  if not FRepo.Puede(FPagina.ClavePermiso,'editar') then
    raise EDatabaseError.Create(TextoConsultoria('Falta el permiso de edición de la página.'));
  if FEnFicha then
  begin
    Enlace := FPagina.Detalle;
    if not VarSameValue(DataSet.FieldByName(Enlace).Value,FClave) then
      raise EDatabaseError.Create(TextoConsultoria('Ha cambiado el enlace al registro principal.'));
  end;
  ProcesarScript(FPagina.Script, DataSet, Enlace, FPagina.Proyecto, FRepo);
  for R in FPagina.Referencias do
  begin
    Campo := DataSet.FieldByName(R.Campo);
    if (DataSet.State = dsInsert) or (Trim(Campo.AsString) = '') or
      not VarSameValue(Campo.Value,Campo.OldValue) then
      FRepo.ExigirReferencia(R,Campo.Value);
  end;
end;

procedure TPanelPagina.Imprimir(Sender: TObject);
begin
  TfrmPrintConsultoria.Abrir(FVista, FPagina.Nombre, FPagina.Id,
    FRepo.PuedeDisenar, FPagina.UsaFastReport);
end;

procedure TPanelPagina.Guardar(Sender: TObject);
begin
  try
    FDatos.Post;
    GetParentForm(TControl(Sender)).ModalResult := mrOk;
  except
    on E: Exception do
      ShowMessage_fza(E.Message);
  end;
end;

procedure TPanelPagina.MostrarFicha(Sender: TObject);
var
  Ventana: TCustomForm;
  Contenedor: TWinControl;
  Zona: TComponent;
  Pie: TPanel;
  Panel: TScrollBox;
  L: TcxLabel;
  E: TcxDBTextEdit;
  Selector: TcxDBLookupComboBox;
  Activos: TDataSource;
  CodigoActual: Variant;
  D: TcxDBDateEdit;
  M: TcxDBMemo;
  Control: TWinControl;
  F: TField;
  B: TcxButton;
  i, Y, Alto, Ultima: Integer;
  SoloLeer: Boolean;
  Referencia: TReferenciaPagina;
  Rotulos: TStringList;
begin
  if (Sender = FFicha) and (FVista.DataController.FilteredRecordCount = 0) then
    Exit;
  SoloLeer := FDatos.ReadOnly;
  Ventana := FFormularioFicha;
  if not Assigned(Ventana) then
    Ventana := TfrmBase.Create(GetParentForm(Self));
  Pie := nil;
  Panel := nil;
  Rotulos := TStringList.Create;
  try
    Rotulos.Text := FPagina.RotulosFicha;
    TraducirRotulos(FPagina.Proyecto, Rotulos);
    Contenedor := Ventana;
    if Assigned(FFormularioFicha) then
    begin
      Zona := Ventana.FindComponent('pnlCampos');
      if Zona is TWinControl then
        Contenedor := TWinControl(Zona);
    end
    else
    begin
      Ventana.Caption := RotuloProyecto(FPagina.Proyecto, FPagina.Nombre);
      TfrmBase(Ventana).Position := poOwnerFormCenter;
      Ventana.ClientWidth := ScaleValue(600);
      Ventana.ClientHeight := ScaleValue(440);
    end;
    Pie := TPanel.Create(Ventana);
    Pie.Parent := Contenedor;
    Pie.Align := alBottom;
    Pie.Height := ScaleValue(40);
    Pie.BevelOuter := bvNone;
    if not SoloLeer then
      Boton(Pie,'Guardar',6,Guardar);
    B := Boton(Pie,'Cerrar',122,nil);
    B.Cancel := True;
    B.ModalResult := mrCancel;
    // Si la ficha trae editores de datos colocados en el diseño, mandan
    // ellos y no se genera ninguno.
    Ultima := FVista.ColumnCount - 1;
    if Assigned(FFormularioFicha) and
       (EnlazarFichaDisenada(Ventana, FOrigen, FSelectores) > 0) then
      Ultima := -1
    else
    begin
      Panel := TScrollBox.Create(Ventana);
      Panel.Parent := Contenedor;
      Panel.Align := alClient;
    end;
    Y := 12;
    for i := 0 to Ultima do
    begin
      F := FVista.Columns[i].DataBinding.Field;
      L := TcxLabel.Create(Panel);
      L.Parent := Panel;
      L.Caption := Rotulos.Values[F.FieldName];
      if L.Caption = '' then
        L.Caption := FVista.Columns[i].Caption;
      L.SetBounds(ScaleValue(12),ScaleValue(Y),ScaleValue(190),ScaleValue(25));
      Alto := 26;
      if FPagina.ReferenciaDe(F.FieldName, Referencia) then
      begin
        CodigoActual := Null;
        if Sender <> FNueva then
          CodigoActual := F.Value;
        Activos := TDataSource.Create(Panel);
        Activos.DataSet := FRepo.Opciones(Activos,Referencia,True,CodigoActual);
        Selector := TcxDBLookupComboBox.Create(Panel);
        Selector.DataBinding.DataSource := FOrigen;
        Selector.DataBinding.DataField := F.FieldName;
        FSelectores.ConfigurarEditor(Selector, Activos);
        Control := Selector;
      end
      else if F.DataType = ftDate then
      begin
        D := TcxDBDateEdit.Create(Panel);
        D.DataBinding.DataSource := FOrigen;
        D.DataBinding.DataField := F.FieldName;
        Control := D;
      end
      else if F.DataType in [ftMemo,ftWideMemo] then
      begin
        M := TcxDBMemo.Create(Panel);
        M.DataBinding.DataSource := FOrigen;
        M.DataBinding.DataField := F.FieldName;
        Control := M;
        Alto := 70;
      end
      else
      begin
        E := TcxDBTextEdit.Create(Panel);
        E.DataBinding.DataSource := FOrigen;
        E.DataBinding.DataField := F.FieldName;
        Control := E;
      end;
      Control.Parent := Panel;
      Control.SetBounds(ScaleValue(206),ScaleValue(Y),ScaleValue(350),
        ScaleValue(Alto));
      Control.Enabled := not (SoloLeer or F.ReadOnly or
        (FEnFicha and SameText(F.FieldName,FPagina.Detalle)));
      Inc(Y,Alto+8);
    end;
    if not SoloLeer then
      if Sender = FNueva then
      begin
        FDatos.Append;
        if FEnFicha then
          FDatos.FieldByName(FPagina.Detalle).Value := FClave;
      end
      else
        FDatos.Edit;
    Ventana.ShowModal;
  finally
    Rotulos.Free;
    if FDatos.State in dsEditModes then
      FDatos.Cancel;
    FFicha.Enabled := not FDatos.IsEmpty;
    Panel.Free;
    Pie.Free;
    if not Assigned(FFormularioFicha) then
      Ventana.Free;
  end;
end;

type
  TfrmVentanaPagina = class(TfrmBase)
  protected
    procedure DoShow; override;
  end;

procedure TfrmVentanaPagina.DoShow;
begin
  inherited;
  // El OnShow del formulario TMS puede crear controles mientras su ventana
  // padre aún está oculta. Ahora la VCL puede mostrarlos con ella.
  UpdateControlState;
end;

procedure AbrirPaginaMenu(AOwner: TComponent; Repo: TRepositorioPaginas;
  const P: TPaginaExtension);
var
  Ventana: TfrmVentanaPagina;
  Entradas, Valores: TStringList;
  Campo, Valor: string;
  Aceptado: Boolean;
begin
  Entradas := TStringList.Create;
  Valores := TStringList.Create;
  try
    Aceptado := True;
    if P.Tipo = Procedimiento then
    begin
      Repo.Validar(P);
      Repo.Columnas(P.Tipo,P.Origen,Entradas);
      for Campo in Entradas do
      begin
        Valor := '';
        if Aceptado then
          Aceptado := InputQuery(RotuloProyecto(P.Proyecto, P.Nombre),
            Campo, Valor);
        Valores.Add(Valor);
      end;
    end;
    if Aceptado then
    begin
      Ventana := TfrmVentanaPagina.Create(AOwner);
      try
        Ventana.Caption := RotuloProyecto(P.Proyecto, P.Nombre);
        Ventana.Position := poOwnerFormCenter;
        Ventana.Width := Ventana.ScaleValue(900);
        Ventana.Height := Ventana.ScaleValue(540);
        MontarConsultoriaTMS(Ventana,Repo,P,False,Null,Valores);
        if Ventana.ControlCount > 0 then
          Ventana.ShowModal;
      finally
        Ventana.Free;
      end;
    end;
  finally
    Valores.Free;
    Entradas.Free;
  end;
end;

type
  TEnlaceMaestro = class(TDataLink)
    Pestana: TPestanaVinculada;
    procedure DataSetChanged; override;
    procedure ActiveChanged; override;
    procedure EditingChanged; override;
  end;

  TPestanaExtension = class(TPestanaVinculada)
  private
    Repo: TRepositorioPaginas;
    Pagina: TPaginaExtension;
  protected
    function Montar(const AClave: Variant): TComponent; override;
    function CambiarClave(const AClave: Variant): Boolean; override;
  end;

procedure TEnlaceMaestro.DataSetChanged;
begin
  if Assigned(Pestana) then
    Pestana.Sincronizar(nil);
end;

procedure TEnlaceMaestro.ActiveChanged;
begin
  DataSetChanged;
end;

procedure TEnlaceMaestro.EditingChanged;
begin
  DataSetChanged;
end;

destructor TPestanaVinculada.Destroy;
begin
  if Assigned(FEnlace) then
    TEnlaceMaestro(FEnlace).Pestana := nil;
  FEnlace.Free;
  inherited;
end;

procedure TPestanaVinculada.Vincular(PC: TcxPageControl; DS: TDataSource;
  const ACampo, ATitulo, AMensajeSeleccion: string);
begin
  Caption := ATitulo;
  FCampoMaestro := ACampo;
  FMensajeSeleccion := AMensajeSeleccion;
  FAviso := TcxLabel.Create(Self);
  FAviso.Parent := Self;
  FAviso.Align := alTop;
  FEnlace := TEnlaceMaestro.Create;
  TEnlaceMaestro(FEnlace).Pestana := Self;
  FEnlace.DataSource := DS;
  OnShow := Sincronizar;
  PageControl := PC;
end;

procedure TPestanaVinculada.Sincronizar(Sender: TObject);
var
  Valor: Variant;
  Campo: TField;
begin
  if Showing and not FOcupada and not (csDestroying in ComponentState) then
  begin
    FOcupada := True;
    try
      Valor := Null;
      if FEnlace.Active and (FEnlace.DataSet.State = dsBrowse) and
        not FEnlace.DataSet.IsEmpty then
      begin
        Campo := FEnlace.DataSet.FindField(FCampoMaestro);
        if Assigned(Campo) then
          Valor := Campo.Value;
      end;
      if not Assigned(FPanel) or not VarSameValue(Valor, FClave) then
      begin
        FClave := Valor;
        try
          // Montar compila y ejecuta el proyecto de script: al cambiar de
          // registro basta con volver a consultar los datos.
          if VarIsNull(Valor) or not Assigned(FPanel) or
             not CambiarClave(Valor) then
          begin
            FreeAndNil(FPanel);
            FAviso.Visible := True;
            FAviso.Caption := FMensajeSeleccion;
            if not VarIsNull(Valor) then
            begin
              FPanel := Montar(Valor);
              FAviso.Visible := False;
            end;
          end;
        except
          on E: Exception do
          begin
            FreeAndNil(FPanel);
            FAviso.Visible := True;
            FAviso.Caption := E.Message;
          end;
        end;
      end;
    finally
      FOcupada := False;
    end;
  end;
end;

function TPestanaVinculada.CambiarClave(const AClave: Variant): Boolean;
begin
  Result := False;
end;

function RecargarPaneles(APadre: TWinControl; const AClave: Variant): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to APadre.ControlCount - 1 do
    if APadre.Controls[i] is TPanelPagina then
    begin
      TPanelPagina(APadre.Controls[i]).CambiarClave(AClave);
      Inc(Result);
    end
    else if APadre.Controls[i] is TWinControl then
      Inc(Result, RecargarPaneles(TWinControl(APadre.Controls[i]), AClave));
end;

function TPestanaExtension.CambiarClave(const AClave: Variant): Boolean;
begin
  // El historial integrado de llamadas recibe la clave al montarse y no
  // es un TPanelPagina: esos proyectos se siguen reconstruyendo.
  Result := not ContainsText(Pagina.Proyecto, 'HistorialLlamadas') and
    (RecargarPaneles(Self, AClave) > 0);
end;

function TPestanaExtension.Montar(const AClave: Variant): TComponent;
begin
  Result := MontarConsultoriaTMS(Self, Repo, Pagina, True, AClave, nil);
end;

procedure MontarPestana(PC: TcxPageControl; DS: TDataSource;
  Repo: TRepositorioPaginas; const P: TPaginaExtension);
var
  Tab: TPestanaExtension;
begin
  Tab := TPestanaExtension.Create(PC);
  try
    Tab.Repo := Repo;
    Tab.Pagina := P;
    Tab.Vincular(PC, DS, P.Maestro, RotuloProyecto(P.Proyecto, P.Nombre),
      TextoConsultoria('Seleccione un registro guardado.'));
  except
    Tab.Free;
    raise;
  end;
end;

procedure RetirarPestanas(PC: TcxPageControl);
var
  i: Integer;
begin
  for i := PC.PageCount-1 downto 0 do
    if PC.Pages[i] is TPestanaExtension then
      PC.Pages[i].Free;
end;

end.
