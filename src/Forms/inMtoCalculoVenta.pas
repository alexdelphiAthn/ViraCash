unit inMtoCalculoVenta;

interface

uses
  System.Classes, Vcl.Forms, Uni, UniDataCalculoVenta, inLibCalculoVenta;

type
  TGuardarEnSesion = function(const Plan: TPlanVenta;
    const Articulos: TArticulosVenta; Aplicar: Boolean): Boolean of object;

function CrearVentanaCalculoVenta(Propietario: TComponent;
  Conexion: TUniConnection; const Catalogo: TCatalogoVenta;
  Rebajas, PuedeExportar: Boolean; Enviar: TGuardarEnSesion): TForm;

implementation

uses
  System.SysUtils, System.UITypes, System.Math, System.StrUtils,
  System.Variants, Data.DB,
  Winapi.Windows, Vcl.Graphics, Vcl.Controls, Vcl.StdCtrls, Vcl.ExtCtrls,
  Vcl.Dialogs, cxControls, cxStyles, cxGraphics, cxLabel,
  cxEdit, cxContainer, cxTextEdit, cxMemo, cxMaskEdit, cxDropDownEdit,
  cxCurrencyEdit, cxCalendar, cxButtons, cxCheckBox, cxClasses,
  cxData, cxCustomData, cxDataStorage, cxGrid, cxGridLevel,
  cxGridCustomView, cxGridCustomTableView, cxGridTableView,
  inMtoFrmBase, inLibMsgArticulos, inLibFamiliasArbolVcl,
  inMtoModalCargarSesionTarifa, UniDataCargaMasivaArticulosRepositorio,
  UniDataSeleccionFamiliaRepositorio, inLibPropuestaVentaExcel;

const
  AnchoBase = 1140;

type
  TControlesEtapa = record
    Activa: TcxCheckBox;
    Valor: TcxCurrencyEdit;
    Desde, Hasta: TcxDateEdit;
  end;

  // Los mismos filtros y vista previa que en Sesiones de tarifas.
  // Al aceptar se devuelven códigos al cálculo, sin grabar una sesión.
  TSelectorArticulosVenta = class(TfrmModalCargarSesionTarifa)
  private
    FCargados: TStringList;
    FNuevos: TArray<string>;
    procedure FiltrarCargados(DataSet: TDataSet; var Aceptar: Boolean);
    procedure TextoCargado(Sender: TField; var Texto: string;
      Mostrar: Boolean);
  protected
    procedure ConfigurarPreviewExtra; override;
    function ContarPendientesPreview(out Aviso: string): Integer; override;
    function TextoConfirmacion(Cantidad: Integer): string; override;
    function TextoExito(Cantidad: Integer): string; override;
    function TextoExcluirYaCargados: string; override;
    function EjecutarInsercion(out Cantidad: Integer;
      out Codigos: TArray<string>): Boolean; override;
  public
    function Seleccionar(const Origen, Destino: string;
      Cargados: TStringList): TArray<string>;
  end;

  TPaginaVenta = class(TPanel)
  private
    FConexion: TUniConnection;
    FCatalogo: TCatalogoVenta;
    FPlan: TPlanVenta;
    FArticulos: TArticulosVenta;
    FCodigos: TArray<string>;
    FCargar, FVaciar: TcxButton;
    FFilas: TArray<Integer>;
    FRebajas, FCargando, FCambios, FManual: Boolean;
    FOrigen, FDestino, FBase, FModo, FObjetivo: TcxComboBox;
    FAjuste, FMenos: TcxCurrencyEdit;
    FArriba, FStock: TcxCheckBox;
    FBuscar: TcxTextEdit;
    FEtapas: array[1..MaxEtapas] of TControlesEtapa;
    FVista, FActivas: TcxGridTableView;
    FArticuloActual: string;
    FConfirmar: TcxButton;
    FFinalizada: Boolean;
    FArticulo, FColor, FTalla, FDescripcion, FExistencias: TcxGridColumn;
    FEntradas, FSalidas: TcxGridColumn;
    FCoste, FNormal, FActual: TcxGridColumn;
    FDesglose: array[1..MaxEtapas] of TcxLabel;
    FDato, FReferencia: TcxLabel;

    FMarca, FCalculado, FMargen, FDiferencia: TcxGridColumn;
    FPrecios: array[1..MaxEtapas] of TcxGridColumn;
    FResumen, FSeleccion, FInfo, FImporte: TcxLabel;
    FLblProveedor, FLblTemporada, FLblFamilia: TcxLabel;
    FProveedor, FTemporada: TcxTextEdit;
    FFamilia: TcxMemo;
    FCodigoFamilia: string;
    FGuardar, FEditar, FRestaurar: TcxButton;
    FCalcular, FSesion, FRestaurarTodo: TcxButton;
    FEnviar: TGuardarEnSesion;
    FPuedeExportar: Boolean;
    FEstiloSinStock, FEstiloStockSinExistencias: TcxStyle;
    procedure EstiloExistencias(Sender: TcxCustomGridTableView;
      ARecord: TcxCustomGridRecord; AItem: TcxCustomGridTableItem;
      var AStyle: TcxStyle);
    procedure Acciones(Panel: TPanel);
    procedure DatosArticulo;
    procedure AjustarDatosArticulo(Sender: TObject);
    procedure CrearTarifasActivas;
    procedure VerTarifas(const Articulo: string);
    procedure CargarArticulos(Sender: TObject);
    procedure CambiarTarifa(Sender: TObject);
    procedure VaciarLista(Sender: TObject);
    procedure MostrarArticulos(const Lineas: TArticulosVenta;
      Agregar: Boolean);
    procedure Parametros(Panel: TPanel);
    procedure Periodos(Panel: TPanel);
    procedure Herramientas(Panel: TPanel);
    procedure Rejilla;
    procedure AjustarRejilla(Sender: TObject);
    procedure Pie(Panel: TPanel);
    procedure LlenarTarifas(Combo: TcxComboBox; Indice: Integer);
    procedure Cambiar(Sender: TObject);
    procedure Filtrar(Sender: TObject);
    procedure Calcular(Sender: TObject);
    procedure Marcar(Sender: TObject);
    procedure Editar(Sender: TObject);
    procedure Restaurar(Sender: TObject);
    function Seleccion: TArticulosVenta;
    procedure GuardarSesion(Sender: TObject);
    procedure Guardar(Sender: TObject);
    procedure Pulsar(Sender: TcxCustomGridTableView;
      Celda: TcxGridTableDataCellViewInfo; Boton: TMouseButton;
      Teclas: TShiftState; var Gestionado: Boolean);
    procedure Enfocar(Sender: TcxCustomGridTableView;
      Anterior, Actual: TcxCustomGridRecord; Nuevo: Boolean);
    procedure Tecla(Sender: TObject; var Key: Word; Shift: TShiftState);
    function LeerPlan: TPlanVenta;
    function FilaActual: Integer;
    function PrimeraEtapa: Integer;
    procedure EscribirFila(Fila: Integer);
    procedure Actualizar;
    procedure Detalle;
    procedure Resumen;
  public
    constructor CrearPagina(Padre: TWinControl; Conexion: TUniConnection;
      const Catalogo: TCatalogoVenta; Rebajas, Exportar: Boolean;
      Enviar: TGuardarEnSesion);
    property HayEdiciones: Boolean read FManual;
  end;

  TCalculosVenta = class(TfrmBase)
  private
    FPagina: TPaginaVenta;
    procedure Liberar(Sender: TObject; var Accion: TCloseAction);
    procedure Salir(Sender: TObject);
    procedure Cerrar(Sender: TObject; var PuedeCerrar: Boolean);
  public
    procedure ResolverArtSkuStock(out ACodArt, ACodSku: string); override;
    procedure Preparar(Conexion: TUniConnection;
      const Catalogo: TCatalogoVenta; Rebajas, Exportar: Boolean;
      Enviar: TGuardarEnSesion);
  end;

function TSelectorArticulosVenta.Seleccionar(const Origen, Destino: string;
  Cargados: TStringList): TArray<string>;
begin
  Result := nil;
  FCargados := Cargados;
  FCodigoTarOrig := Origen;
  FCodigoTarDest := Destino;
  Caption := SCaptionCargarArticulos;
  Inicializar;
  chkExcluirYaCargados.Properties.OnEditValueChanged := CodigosCambiados;
  if ShowModal = mrOk then
    Result := BaseResultado.ArticulosCodigos;
end;

function TSelectorArticulosVenta.TextoExcluirYaCargados: string;
begin
  Result := 'Excluir artículos ya cargados';
end;

procedure TSelectorArticulosVenta.FiltrarCargados(DataSet: TDataSet;
  var Aceptar: Boolean);
begin
  Aceptar := FCargados.IndexOf(
    DataSet.FieldByName('CODIGO_ART_ART').AsString) < 0;
end;

procedure TSelectorArticulosVenta.TextoCargado(Sender: TField;
  var Texto: string; Mostrar: Boolean);
var
  Pendiente: Boolean;
begin
  FiltrarCargados(Sender.DataSet, Pendiente);
  Texto := IfThen(Pendiente, 'N', 'S');
end;

procedure TSelectorArticulosVenta.ConfigurarPreviewExtra;
begin
  inherited;
  tvPreview.GetColumnByFieldName('CODIGO_UNIDAD_SKU').Width :=
    ScaleValue(240);
  colPrevYaCargado.Width := ScaleValue(108);
  colPrevYaCargado.PropertiesClass := TcxTextEditProperties;
  TcxTextEditProperties(colPrevYaCargado.Properties).Alignment.Horz :=
    taCenter;
  DatosPreview.FieldByName('YA_CARGADO').OnGetText := TextoCargado;
  if chkExcluirYaCargados.Checked and (FCargados.Count > 0) then
  begin
    DatosPreview.OnFilterRecord := FiltrarCargados;
    DatosPreview.Filtered := True;
  end;
end;

function TSelectorArticulosVenta.ContarPendientesPreview(
  out Aviso: string): Integer;
var
  Lista: TStringList;
  Codigo: string;
begin
  Aviso := 'Los artículos de la selección ya están cargados.';
  Lista := TStringList.Create;
  try
    Lista.Sorted := True;
    Lista.Duplicates := dupIgnore;
    DatosPreview.DisableControls;
    try
      DatosPreview.First;
      while not DatosPreview.Eof do
      begin
        Codigo := DatosPreview.FieldByName('CODIGO_ART_ART').AsString;
        if FCargados.IndexOf(Codigo) < 0 then
          Lista.Add(Codigo);
        DatosPreview.Next;
      end;
    finally
      DatosPreview.First;
      DatosPreview.EnableControls;
    end;
    FNuevos := Lista.ToStringArray;
    Result := Lista.Count;
  finally
    Lista.Free;
  end;
end;

function TSelectorArticulosVenta.TextoConfirmacion(
  Cantidad: Integer): string;
begin
  if Cantidad = 1 then
    Result := '¿Añadir un artículo al cálculo?'
  else
    Result := Format('¿Añadir %d artículos al cálculo?', [Cantidad]);
end;

function TSelectorArticulosVenta.TextoExito(Cantidad: Integer): string;
begin
  Result := '';
end;

function TSelectorArticulosVenta.EjecutarInsercion(out Cantidad: Integer;
  out Codigos: TArray<string>): Boolean;
begin
  Codigos := FNuevos;
  Cantidad := Length(Codigos);
  Result := Cantidad > 0;
end;

function Px(C: TControl; N: Integer): Integer;
begin
  Result := MulDiv(N, C.CurrentPPI, 96);
end;

procedure Situar(C: TControl; X, Y, W, H: Integer);
begin
  C.SetBounds(Px(C, X), Px(C, Y), Px(C, W), Px(C, H));
end;

function Banda(Padre: TWinControl; Alto: Integer;
  Alineacion: TAlign = alTop): TPanel;
begin
  Result := TPanel.Create(Padre);
  Result.Parent := Padre;
  Result.BevelOuter := bvNone;
  Result.ParentBackground := False;
  Result.Color := clWhite;
  Result.Height := Px(Padre, Alto);
  Result.Top := Padre.ClientHeight + 1;
  Result.Align := Alineacion;
  Result.ShowCaption := False;
end;

function Texto(Padre: TWinControl; const T: string; X, Y, Ancho: Integer):
  TcxLabel;
begin
  Result := TcxLabel.Create(Padre);
  Result.Parent := Padre;
  Result.Transparent := True;
  Result.Properties.ShowAccelChar := False;
  Result.Caption := T;
  Result.AutoSize := False;
  Situar(Result, X, Y, Ancho, 23);
end;

function Boton(Padre: TWinControl; const T: string; X, Y, W: Integer;
  Accion: TNotifyEvent; Codigo: Integer = 0): TcxButton;
begin
  Result := TcxButton.Create(Padre);
  Result.Parent := Padre;
  Result.Caption := T;
  Result.Tag := Codigo;
  Result.OnClick := Accion;
  Situar(Result, X, Y, W, 28);
end;

function Lista(Padre: TWinControl; const T: string; X, Y, Campo, W: Integer;
  const Opciones: array of string): TcxComboBox;
var
  Opcion: string;
begin
  Texto(Padre, T, X, Y + 2, Campo - X - 6);
  Result := TcxComboBox.Create(Padre);
  Result.Parent := Padre;
  Result.Properties.DropDownListStyle := lsFixedList;
  Result.Properties.DropDownRows := 12;
  Result.Properties.DropDownWidth := Px(Padre, Max(W, 215));
  for Opcion in Opciones do
    Result.Properties.Items.Add(Opcion);
  if Length(Opciones) > 0 then
    Result.ItemIndex := 0;
  Situar(Result, Campo, Y, W, 26);
end;

function Numero(Padre: TWinControl; X, Y, W: Integer;
  Valor: Currency): TcxCurrencyEdit;
begin
  Result := TcxCurrencyEdit.Create(Padre);
  Result.Parent := Padre;
  Result.Properties.DecimalPlaces := 2;
  Result.Properties.DisplayFormat := '0.00;-0.00;0.00';
  Result.Properties.UseDisplayFormatWhenEditing := True;
  Result.Value := Valor;
  Situar(Result, X, Y, W, 26);
end;

function Casilla(Padre: TWinControl; const T: string; X, Y, W: Integer;
  Activa: Boolean): TcxCheckBox;
begin
  Result := TcxCheckBox.Create(Padre);
  Result.Parent := Padre;
  Result.Transparent := True;
  Result.Caption := T;
  Result.Checked := Activa;
  Situar(Result, X, Y, W, 26);
end;

function Euros(Valor: Currency): string;
begin
  Result := FormatFloat('#,##0.00', Valor) + ' €';
end;

procedure TPaginaVenta.LlenarTarifas(Combo: TcxComboBox; Indice: Integer);
var
  T: TTarifaVenta;
begin
  for T in FCatalogo.Tarifas do
    Combo.Properties.Items.Add(T.Texto);
  Combo.ItemIndex := Indice;
  Combo.Properties.OnEditValueChanged := CambiarTarifa;
end;

procedure TPaginaVenta.Parametros(Panel: TPanel);
var
  Y: Integer;
begin
  FOrigen := Lista(Panel, 'Tarifa origen', 12, 8, 124, 224, []);
  LlenarTarifas(FOrigen, FCatalogo.Normal);
  FDestino := Lista(Panel, 'Tarifa destino', 380, 8, 492, 224, []);
  if FRebajas then
  begin
    LlenarTarifas(FDestino, FCatalogo.Especial);
    FModo := Lista(Panel, 'Aplicar', 748, 8, 840, 284, [
      'Descuento lineal sobre PVP', 'Descuento porcentual sobre PVP',
      'Incremento lineal sobre coste', 'Margen sobre coste',
      'Asignar precio único', 'Descuento lineal sobre rebaja',
      'Descuento porcentual sobre rebaja', 'Incremento sobre rebaja',
      'Modificar solo las fechas']);
  end
  else
  begin
    LlenarTarifas(FDestino, FCatalogo.Normal);
    FBase := Lista(Panel, 'A partir de', 748, 8, 840, 284,
      ['PVP de origen', 'Final de origen', 'Coste de compra',
       'Final de destino']);
    FBase.Properties.OnEditValueChanged := Cambiar;
    FModo := Lista(Panel, 'Aplicar', 12, 44, 124, 224, [
      'Incremento lineal', 'Incremento porcentual', 'Precio fijo',
      'Copiar sin modificar', 'Margen sobre venta']);
    FImporte := Texto(Panel, 'Valor', 380, 46, 104);
    FEtapas[1].Valor := Numero(Panel, 492, 44, 100, 10);
    FEtapas[1].Valor.Properties.OnEditValueChanged := Cambiar;
    FObjetivo := Lista(Panel, 'Modificar', 748, 44, 840, 284,
      ['PVP y precio final', 'Solo precio final']);
    FObjetivo.Properties.OnEditValueChanged := Cambiar;
  end;
  Y := IfThen(FRebajas, 44, 80);
  Texto(Panel, 'Redondeo', 12, Y + 2, 104);
  FAjuste := Numero(Panel, 124, Y, 100, 0);
  Texto(Panel, 'Menos', 380, Y + 2, 104);
  FMenos := Numero(Panel, 492, Y, 100, 0);
  FArriba := Casilla(Panel, 'Redondear hacia arriba', 748, Y, 240, False);
  FModo.ItemIndex := 1;
  FModo.Properties.OnEditValueChanged := Cambiar;
  FAjuste.Properties.OnEditValueChanged := Cambiar;
  FMenos.Properties.OnEditValueChanged := Cambiar;
  FArriba.Properties.OnEditValueChanged := Cambiar;
end;

procedure TPaginaVenta.Periodos(Panel: TPanel);
var
  I, X: Integer;
  Inicio: TDateTime;

  function Fecha(Y: Integer; D: TDateTime): TcxDateEdit;
  begin
    Result := TcxDateEdit.Create(Panel);
    Result.Parent := Panel;
    Result.Date := D;
    Result.Properties.DisplayFormat := 'dd/mm/yyyy';
    Result.Properties.OnEditValueChanged := Cambiar;
    Situar(Result, X, Y, 163, 26);
  end;

begin
  Texto(Panel, 'Periodos', 16, 3, 125);
  FImporte := Texto(Panel, 'Descuento %', 16, 32, 125);
  Texto(Panel, 'Desde', 16, 61, 110);
  Texto(Panel, 'Hasta', 16, 90, 110);
  Texto(Panel, 'Dto. / Margen / Sal.', 16, 120, 139);
  for I := 1 to MaxEtapas do
  begin
    X := 158 + (I - 1) * 195;
    Inicio := Date + (I - 1) * 14;
    FEtapas[I].Activa := Casilla(Panel, 'Rebaja ' + I.ToString,
      X - 3, 2, 160, I <= 2);
    FEtapas[I].Activa.Properties.OnEditValueChanged := Cambiar;
    FEtapas[I].Valor := Numero(Panel, X, 31, 163, 10 + 10 * I);
    FEtapas[I].Valor.Properties.OnEditValueChanged := Cambiar;
    FEtapas[I].Desde := Fecha(60, Inicio);
    FEtapas[I].Hasta := Fecha(89, Inicio + 13);
    FDesglose[I] := Texto(Panel, '', X, 120, 194);
    FDesglose[I].Hint := 'Descuento, margen y unidades de salida ' +
      'del artículo seleccionado en este periodo';
    FDesglose[I].ShowHint := True;
  end;
end;

procedure TPaginaVenta.Herramientas(Panel: TPanel);
begin
  FCargar := Boton(Panel, SCaptionCargarArticulos, 12, 7, 152,
    CargarArticulos);
  FVaciar := Boton(Panel, 'Vaciar lista', 172, 7, 108, VaciarLista);
  Texto(Panel, 'Buscar', 304, 10, 54);
  FBuscar := TcxTextEdit.Create(Panel);
  FBuscar.Parent := Panel;
  FBuscar.Properties.Nullstring := 'Artículo, temporada, proveedor';
  FBuscar.Hint := 'Artículo, SKU, temporada, marca, familia o proveedor';
  FBuscar.ShowHint := True;
  FBuscar.Properties.OnEditValueChanged := Filtrar;
  Situar(FBuscar, 364, 8, 224, 26);
  FStock := Casilla(Panel, 'Solo con stock', 600, 8, 130, False);
  FStock.Properties.OnEditValueChanged := Filtrar;
  Boton(Panel, 'Marcar todo', 742, 7, 112, Marcar, 1);
  Boton(Panel, 'Desmarcar', 862, 7, 104, Marcar, 0);
  Boton(Panel, 'Marcar stock', 974, 7, 116, Marcar, 2);
end;

procedure TPaginaVenta.Acciones(Panel: TPanel);
begin
  FCalcular := Boton(Panel, 'Aplicar &cálculo', 12, 7, 136, Calcular);
  FEditar := Boton(Panel, 'Editar precio', 156, 7, 116, Editar);
  FRestaurar := Boton(Panel, 'Restaurar', 280, 7, 100, Restaurar);
  FRestaurarTodo := Boton(Panel, 'Restaurar todo', 388, 7, 134,
    Restaurar, 1);
  FSesion := Boton(Panel, 'Guardar sesión', 546, 7, 136, GuardarSesion);
  FSesion.Visible := Assigned(FEnviar);
  FSesion.Hint := 'Guardar los cambios como borrador';
  FSesion.ShowHint := True;
  FConfirmar := Boton(Panel, 'Confirmar cambios', 690, 7, 166,
    GuardarSesion, 1);
  FConfirmar.Visible := FSesion.Visible;
  FConfirmar.Hint := 'Revisar y confirmar los cambios en la sesión';
  FConfirmar.ShowHint := True;
  FGuardar := Boton(Panel, 'Excel', 880, 7, 100, Guardar);
  FGuardar.Visible := FPuedeExportar;
  Boton(Panel, 'Salir', 1004, 7, 100,
    TCalculosVenta(GetParentForm(Self)).Salir);
end;

procedure TPaginaVenta.EstiloExistencias(Sender: TcxCustomGridTableView;
  ARecord: TcxCustomGridRecord; AItem: TcxCustomGridTableItem;
  var AStyle: TcxStyle);
var
  Valor: Variant;
begin
  if Assigned(ARecord) and ARecord.IsData then
  begin
    Valor := ARecord.Values[FExistencias.Index];
    if VarIsNull(Valor) or VarIsEmpty(Valor) or (Valor <= 0) then
    begin
      if AItem = FExistencias then
        AStyle := FEstiloStockSinExistencias
      else
        AStyle := FEstiloSinStock;
    end;
  end;
end;

procedure TPaginaVenta.AjustarRejilla(Sender: TObject);
begin
  if not (csDestroying in ComponentState) then
    FVista.OptionsView.GroupByBox := (TcxGrid(Sender).Height >= Px(Self, 220))
      or (FVista.GroupedColumnCount > 0);
end;

procedure TPaginaVenta.Rejilla;
var
  Grid: TcxGrid;
  I: Integer;

  function Col(const T: string; Ancho: Integer;
    Numero: Boolean = False): TcxGridColumn;
  begin
    Result := FVista.CreateColumn;
    Result.Caption := T;
    Result.Width := Px(Self, Ancho);
    Result.Options.Filtering := False;
    if Numero then
    begin
      Result.DataBinding.ValueType := 'Currency';
      Result.PropertiesClass := TcxCurrencyEditProperties;
      TcxCurrencyEditProperties(Result.Properties).DisplayFormat :=
        '#,##0.00" €";-#,##0.00" €";0.00" €"';
      TcxCurrencyEditProperties(Result.Properties).Alignment.Horz :=
        taRightJustify;
      Result.HeaderAlignmentHorz := taRightJustify;
    end
    else
      Result.DataBinding.ValueType := 'String';
  end;

  function Cantidad(const T: string; Ancho: Integer): TcxGridColumn;
  begin
    Result := Col(T, Ancho);
    Result.DataBinding.ValueType := 'Float';
    Result.PropertiesClass := TcxTextEditProperties;
    TcxTextEditProperties(Result.Properties).Alignment.Horz := taCenter;
    Result.HeaderAlignmentHorz := taCenter;
  end;

begin
  Grid := TcxGrid.Create(Self);
  Grid.Parent := Self;
  Grid.Align := alClient;
  FVista := Grid.CreateView(TcxGridTableView) as TcxGridTableView;
  Grid.Levels.Add.GridView := FVista;
  FVista.OptionsCustomize.ColumnsQuickCustomization := True;
  FVista.Navigator.Visible := True;
  FVista.Navigator.Buttons.PriorPage.Visible := False;
  FVista.Navigator.Buttons.NextPage.Visible := False;
  FVista.Navigator.Buttons.Insert.Visible := False;
  FVista.Navigator.Buttons.Append.Visible := False;
  FVista.Navigator.Buttons.Delete.Visible := False;
  FVista.Navigator.Buttons.Edit.Visible := False;
  FVista.Navigator.Buttons.Post.Visible := False;
  FVista.Navigator.Buttons.Cancel.Visible := False;
  FVista.Navigator.Buttons.Refresh.Visible := False;
  FVista.Navigator.Buttons.SaveBookmark.Visible := False;
  FVista.Navigator.Buttons.GotoBookmark.Visible := False;
  FVista.Navigator.Buttons.Filter.Visible := False;
  Grid.OnResize := AjustarRejilla;
  AjustarRejilla(Grid);
  FVista.OptionsView.ColumnAutoWidth := True;
  FVista.OptionsView.NoDataToDisplayInfoText := 'Sin líneas';
  FVista.OptionsView.CellAutoHeight := True;
  FVista.OptionsView.CellTextMaxLineCount := 3;
  FVista.OptionsView.HeaderAutoHeight := True;
  FVista.OptionsCustomize.ColumnMoving := True;
  FVista.OptionsData.Editing := False;
  FVista.OptionsData.Deleting := False;
  FVista.OptionsData.Inserting := False;
  FVista.OptionsSelection.CellSelect := False;
  FVista.OptionsSelection.HideSelection := False;

  FMarca := Col('Sel.', IfThen(FRebajas, 46, 54));
  FMarca.Options.Grouping := False;
  FMarca.DataBinding.ValueType := 'Boolean';
  FMarca.PropertiesClass := TcxCheckBoxProperties;
  FMarca.HeaderAlignmentHorz := taCenter;
  FArticulo := Col('Artículo', IfThen(FRebajas, 116, 126));
  FArticulo.PropertiesClass := TcxMemoProperties;
  FColor := Col(IfThen(FRebajas, 'Color/SKU', 'Color / SKU'),
    IfThen(FRebajas, 98, 116));
  FColor.PropertiesClass := TcxMemoProperties;
  FTalla := Col('Talla', IfThen(FRebajas, 53, 64));
  FDescripcion := Col('Descripción', IfThen(FRebajas, 122, 168));
  FDescripcion.PropertiesClass := TcxMemoProperties;
  FEntradas := Cantidad('Entradas', IfThen(FRebajas, 84, 98));
  FSalidas := Cantidad('Salidas', IfThen(FRebajas, 74, 88));
  FExistencias := Cantidad('Stock', IfThen(FRebajas, 58, 66));
  FCoste := Col('Coste', IfThen(FRebajas, 65, 84), True);
  FCoste.HeaderHint := 'Coste sin IVA';
  FNormal := Col(IfThen(FRebajas, 'P. normal', 'PVP origen'),
    IfThen(FRebajas, 90, 118), True);
  FNormal.HeaderHint := 'Precio normal de la tarifa de origen';
  FActual := Col('Actual', IfThen(FRebajas, 70, 98), True);
  FActual.HeaderHint := 'Precio final vigente en la tarifa de destino';
  if not FRebajas then
    FCalculado := Col('Calculado', 112, True);
  for I := 1 to MaxEtapas do
    if FRebajas or (I = 1) then
      FPrecios[I] := Col(IfThen(FRebajas, 'Rebaja ' + I.ToString,
        'A grabar'), IfThen(FRebajas, 78, 110), True);
  if not FRebajas then
    FDiferencia := Col('Diferencia', 116, True);
  FMargen := Col('Margen', 96);
  FMargen.Visible := not FRebajas;
  FMargen.PropertiesClass := TcxTextEditProperties;
  TcxTextEditProperties(FMargen.Properties).Alignment.Horz := taRightJustify;
  FMargen.HeaderAlignmentHorz := taRightJustify;
  // Misma indicación de existencias que en Sesiones de tarifas.
  FExistencias.Styles.Content := TcxStyle.Create(Self);
  FExistencias.Styles.Content.Font.Style := [fsBold];
  FExistencias.Styles.Header := FExistencias.Styles.Content;
  FEstiloSinStock := TcxStyle.Create(Self);
  FEstiloSinStock.AssignedValues := [cxStyles.svColor];
  FEstiloSinStock.Color := $00E0E0E0;
  FEstiloStockSinExistencias := TcxStyle.Create(Self);
  FEstiloStockSinExistencias.Color := FEstiloSinStock.Color;
  FEstiloStockSinExistencias.Font.Style := [fsBold];
  for I := 0 to FVista.ColumnCount - 1 do
    FVista.Columns[I].Styles.OnGetContentStyle := EstiloExistencias;
  FVista.OnCellClick := Pulsar;
  FVista.OnFocusedRecordChanged := Enfocar;
  FVista.OnKeyDown := Tecla;
end;

procedure TPaginaVenta.Pie(Panel: TPanel);
begin
  FSeleccion := Texto(Panel, '', 12, 3, 548);
  FResumen := Texto(Panel, '', 576, 3, 548);
  FInfo := Texto(Panel, '', 12, 26, 548);
  if FRebajas then
  begin
    FReferencia := Texto(Panel, '', 576, 26, 548);
    FDato := Texto(Panel, '', 12, 49, 1112);
  end;
  if not Assigned(FEnviar) then
    Texto(Panel, 'Consulta sin permiso de alta o modificación de sesiones.',
      12, IfThen(FRebajas, 74, 51), 720);
end;

// Las dos ventanas comparten la disposición y el visor de familia de Ctrl+U.
procedure TPaginaVenta.DatosArticulo;
var
  Panel: TPanel;

  function Etiqueta(const T: string): TcxLabel;
  begin
    Result := TcxLabel.Create(Panel);
    Result.Parent := Panel;
    Result.Transparent := True;
    Result.Caption := T;
  end;

  function Campo: TcxTextEdit;
  begin
    Result := TcxTextEdit.Create(Panel);
    Result.Parent := Panel;
    Result.Properties.ReadOnly := True;
    Result.TabStop := False;
  end;

begin
  Panel := Banda(Self, 77, alBottom);
  FLblProveedor := Etiqueta(SCaptionProveedorBusquedaStock);
  FProveedor := Campo;
  FLblTemporada := Etiqueta(SCaptionTemporadaBusquedaStock);
  FTemporada := Campo;
  FLblFamilia := Etiqueta(SCaptionFamiliaBusquedaStock);
  FFamilia := TcxMemo.Create(Panel);
  FFamilia.Parent := Panel;
  FFamilia.Top := Px(Self, 36);
  PrepararCuadroRutaFamilia(FFamilia, Panel);
  Panel.OnResize := AjustarDatosArticulo;
  AjustarDatosArticulo(Panel);
end;

procedure TPaginaVenta.AjustarDatosArticulo(Sender: TObject);
var
  Panel: TPanel;
  Margen, Separacion, Ancho, Alto: Integer;

  procedure Colocar(Etiqueta: TcxLabel; Campo: TcxTextEdit; Col: Integer);
  var
    Inicio, Fin: Integer;
  begin
    Inicio := Margen + Ancho * Col div 2;
    Fin := Margen + Ancho * (Col + 1) div 2 - Separacion;
    Etiqueta.Left := Inicio;
    Etiqueta.Top := (Alto - Etiqueta.Height) div 2;
    Campo.Left := Inicio + Etiqueta.Width + Separacion;
    Campo.Top := (Alto - Campo.Height) div 2;
    Campo.Width := Max(0, Fin - Campo.Left);
  end;

begin
  Panel := TPanel(Sender);
  Margen := Px(Self, 8);
  Separacion := Px(Self, 6);
  Ancho := Panel.ClientWidth - Margen;
  Alto := Px(Self, 36);
  Colocar(FLblProveedor, FProveedor, 0);
  Colocar(FLblTemporada, FTemporada, 1);
  FLblFamilia.Left := Margen;
  FLblFamilia.Top := Alto + Separacion;
  FFamilia.Left := FProveedor.Left;
  FFamilia.Top := Alto;
  FFamilia.Width := Max(0, Panel.ClientWidth - FFamilia.Left - Margen);
  FFamilia.Height := Max(0, Panel.ClientHeight - Alto - Separacion);
end;

procedure TPaginaVenta.CrearTarifasActivas;
const
  Titulos: array[0..5] of string = ('Tarifa', 'Artículo / Color / Talla',
    'IVA incl.', 'PVP', 'Dto. %', 'Precio final');
  Anchos: array[0..5] of Integer = (196, 319, 95, 134, 116, 144);
var
  Panel: TPanel;
  Grid: TcxGrid;
  I: Integer;
  C: TcxGridColumn;
begin
  Panel := Banda(Self, 138, alBottom);
  Panel.Top := 0;
  Texto(Banda(Panel, 28), 'Tarifas activas del artículo', 12, 3, 560);
  Grid := TcxGrid.Create(Self);
  Grid.Parent := Panel;
  Grid.Align := alClient;
  FActivas := Grid.CreateView(TcxGridTableView) as TcxGridTableView;
  Grid.Levels.Add.GridView := FActivas;
  FActivas.OptionsView.GroupByBox := False;
  FActivas.OptionsView.Indicator := False;
  FActivas.OptionsView.ColumnAutoWidth := True;
  FActivas.OptionsView.NoDataToDisplayInfoText := 'Sin tarifas activas';
  FActivas.OptionsData.Editing := False;
  FActivas.OptionsData.Deleting := False;
  FActivas.OptionsData.Inserting := False;
  FActivas.OptionsSelection.CellSelect := False;
  for I := 0 to High(Titulos) do
  begin
    C := FActivas.CreateColumn;
    C.Caption := Titulos[I];
    C.Options.Filtering := False;
    C.Width := Px(Self, Anchos[I]);
    C.DataBinding.ValueType := 'String';
    if I >= 3 then
    begin
      C.PropertiesClass := TcxTextEditProperties;
      TcxTextEditProperties(C.Properties).Alignment.Horz := taRightJustify;
      C.HeaderAlignmentHorz := taRightJustify;
    end;
  end;
end;

procedure TPaginaVenta.VerTarifas(const Articulo: string);
var
  Precios: TPreciosActivos;
  I: Integer;
begin
  if Assigned(FActivas) and (FArticuloActual <> Articulo) then
  begin
    Precios := nil;
    if Articulo <> '' then
      Precios := PreciosActivos(FConexion, Articulo);
    FActivas.BeginUpdate;
    try
      FActivas.DataController.RecordCount := Length(Precios);
      for I := 0 to High(Precios) do
      begin
        FActivas.DataController.Values[I, 0] := Precios[I].Tarifa;
        FActivas.DataController.Values[I, 1] := Precios[I].Unidad;
        FActivas.DataController.Values[I, 2] := Precios[I].Iva;
        FActivas.DataController.Values[I, 3] := Euros(Precios[I].Pvp);
        FActivas.DataController.Values[I, 4] :=
          FormatFloat('0.00', Precios[I].Dto) + ' %';
        FActivas.DataController.Values[I, 5] := Euros(Precios[I].Final);
      end;
      FArticuloActual := Articulo;
    finally
      FActivas.EndUpdate;
    end;
  end;
end;

constructor TPaginaVenta.CrearPagina(Padre: TWinControl;
  Conexion: TUniConnection; const Catalogo: TCatalogoVenta;
  Rebajas, Exportar: Boolean; Enviar: TGuardarEnSesion);
begin
  inherited Create(Padre);
  FCargando := True;
  Parent := Padre;
  Align := alClient;
  BevelOuter := bvNone;
  ShowCaption := False;
  FConexion := Conexion;
  FCatalogo := Catalogo;
  FRebajas := Rebajas;
  FPuedeExportar := Exportar;
  FEnviar := Enviar;
  if Rebajas then
  begin
    Parametros(Banda(Self, 74));
    Periodos(Banda(Self, 146));
  end
  else
    Parametros(Banda(Self, 110));
  Herramientas(Banda(Self, 42));
  Acciones(Banda(Self, 42));
  Pie(Banda(Self, IfThen(Rebajas, 74, 51) +
    IfThen(Assigned(FEnviar), 0, 24), alBottom));
  DatosArticulo;
  Rejilla;
  if not Rebajas then
    CrearTarifasActivas;
  FCargando := False;
  Cambiar(nil);
  CambiarTarifa(nil);
end;

procedure TPaginaVenta.Cambiar(Sender: TObject);
var
  I: Integer;
  Activa: Boolean;
begin
  if not FCargando then
  begin
    FCambios := True;
    if FRebajas then
    begin
      FImporte.Caption := IfThen(FModo.ItemIndex in [1, 3, 6],
        'Porcentaje %', 'Importe €');
      for I := 1 to MaxEtapas do
      begin
        Activa := FEtapas[I].Activa.Checked;
        FEtapas[I].Valor.Enabled := Activa and (FModo.ItemIndex <> 8);
        FEtapas[I].Desde.Enabled := Activa;
        FEtapas[I].Hasta.Enabled := Activa;
      end;
    end
    else
    begin
      FImporte.Caption := IfThen(FModo.ItemIndex in [1, 4],
        'Valor %', 'Importe €');
      FBase.Enabled := not (FModo.ItemIndex in [2, 4]);
      FEtapas[1].Valor.Enabled := FModo.ItemIndex <> 3;
    end;
    Resumen;
  end;
end;

function TPaginaVenta.LeerPlan: TPlanVenta;
var
  I: Integer;
begin
  Result := Default(TPlanVenta);
  if (FOrigen.ItemIndex < 0) or (FDestino.ItemIndex < 0) then
    raise EArgumentException.Create('Selecciona el origen y el destino.');
  Result.Origen := FCatalogo.Tarifas[FOrigen.ItemIndex].Codigo;
  Result.Destino := FCatalogo.Tarifas[FDestino.ItemIndex].Codigo;
  Result.Rebajas := FRebajas;
  Result.Ajuste := FAjuste.Value;
  Result.Menos := FMenos.Value;
  Result.Arriba := FArriba.Checked;
  if FRebajas then
  begin
    Result.Operacion := TOperacionVenta(Ord(ovDtoImporte) + FModo.ItemIndex);
    for I := 1 to MaxEtapas do
    begin
      Result.Etapas[I].Activa := FEtapas[I].Activa.Checked;
      if Result.Etapas[I].Activa then
      begin
        Result.Etapas[I].Valor := FEtapas[I].Valor.Value;
        if not VarIsNull(FEtapas[I].Desde.EditValue) then
          Result.Etapas[I].Desde := Trunc(FEtapas[I].Desde.Date);
        if not VarIsNull(FEtapas[I].Hasta.EditValue) then
          Result.Etapas[I].Hasta := Trunc(FEtapas[I].Hasta.Date);
      end;
    end;
  end
  else
  begin
    Result.Operacion := TOperacionVenta(FModo.ItemIndex);
    Result.Base := TBaseVenta(FBase.ItemIndex);
    Result.SoloFinal := FObjetivo.ItemIndex = 1;
    Result.Etapas[1].Activa := True;
    Result.Etapas[1].Valor := FEtapas[1].Valor.Value;
  end;
  Result.Validar;
end;

procedure TPaginaVenta.MostrarArticulos(const Lineas: TArticulosVenta;
  Agregar: Boolean);
var
  I, Inicio, N: Integer;
begin
  if not Agregar then
  begin
    FArticulos := nil;
    FCodigos := nil;
    FManual := False;
    FFinalizada := False;
    FCambios := True;
    FPlan := Default(TPlanVenta);
    FPlan.Rebajas := FRebajas;
    FPlan.Origen := FCatalogo.Tarifas[FOrigen.ItemIndex].Codigo;
    FPlan.Destino := FCatalogo.Tarifas[FDestino.ItemIndex].Codigo;
    FPlan.Etapas[1].Activa := True;
    VerTarifas('');
  end;
  Inicio := Length(FArticulos);
  FArticulos := FArticulos + Lineas;
  // La consulta viene ordenada por artículo y unidad. Un código puede
  // desglosarse en varias filas de color o talla, pero solo se carga una vez.
  N := Length(FCodigos);
  SetLength(FCodigos, N + Length(Lineas));
  for I := Inicio to High(FArticulos) do
  begin
    FArticulos[I].Marcado := True;
    if (I = Inicio) or
      (FArticulos[I].Articulo <> FArticulos[I - 1].Articulo) then
    begin
      FCodigos[N] := FArticulos[I].Articulo;
      Inc(N);
    end;
  end;
  SetLength(FCodigos, N);
  FCargando := True;
  try
    if Agregar or (Length(Lineas) = 0) then
    begin
      FBuscar.Clear;
      FStock.Checked := False;
    end;
    if FRebajas and not Agregar then
      for I := 1 to MaxEtapas do
        FPrecios[I].Visible := FEtapas[I].Activa.Checked;
  finally
    FCargando := False;
  end;
  Actualizar;
  if Agregar and (Inicio < Length(FFilas)) then
    FVista.DataController.FocusedRecordIndex := Inicio;
end;

procedure TPaginaVenta.CargarArticulos(Sender: TObject);
var
  Selector: TSelectorArticulosVenta;
  Cargados: TStringList;
  Nuevos: TArray<string>;
  Lineas: TArticulosVenta;
  Origen, Destino: TTarifaVenta;
begin
  Origen := FCatalogo.Tarifas[FOrigen.ItemIndex];
  Destino := FCatalogo.Tarifas[FDestino.ItemIndex];
  Cargados := TStringList.Create;
  try
    Cargados.Sorted := True;
    Cargados.Duplicates := dupIgnore;
    Cargados.AddStrings(FCodigos);
    Selector := TSelectorArticulosVenta.Create(GetParentForm(Self),
      CrearServicioCargaMasivaArticulosUniDAC(FConexion));
    try
      Nuevos := Selector.Seleccionar(Origen.Codigo, Destino.Codigo, Cargados);
    finally
      Selector.Free;
    end;
  finally
    Cargados.Free;
  end;
  if Length(Nuevos) > 0 then
  begin
    Screen.Cursor := crHourGlass;
    try
      Lineas := ConsultarVenta(FConexion, Origen, Destino, FRebajas,
        FCatalogo.Almacenes, Nuevos);
      if Length(Lineas) > 0 then
        MostrarArticulos(Lineas, True)
      else
        ShowMessage('Sin precios vigentes para esta selección.');
    finally
      Screen.Cursor := crDefault;
    end;
  end;
end;

procedure TPaginaVenta.VaciarLista(Sender: TObject);
begin
  if MessageDlg('¿Vaciar la lista y descartar los cálculos de esta ventana?',
    mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes then
    MostrarArticulos(nil, False);
end;

procedure TPaginaVenta.CambiarTarifa(Sender: TObject);
var
  Lineas: TArticulosVenta;
  Aceptar: Boolean;
  procedure RestaurarTarifas;
  begin
    FCargando := True;
    try
      FOrigen.ItemIndex := FCatalogo.Buscar(FPlan.Origen, '');
      FDestino.ItemIndex := FCatalogo.Buscar(FPlan.Destino, '');
    finally
      FCargando := False;
    end;
  end;
begin
  if not FCargando and (FOrigen.ItemIndex >= 0) and
    (FDestino.ItemIndex >= 0) then
  begin
    Aceptar := not FManual or (MessageDlg('¿Cambiar de tarifa y descartar ' +
      'los precios editados a mano?', mtConfirmation, [mbYes, mbNo], 0)
      = mrYes);
    if not Aceptar then
      RestaurarTarifas
    else
    begin
      Lineas := nil;
      if Length(FCodigos) > 0 then
      begin
        Screen.Cursor := crHourGlass;
        try
          try
            Lineas := ConsultarVenta(FConexion,
              FCatalogo.Tarifas[FOrigen.ItemIndex],
              FCatalogo.Tarifas[FDestino.ItemIndex], FRebajas,
              FCatalogo.Almacenes, FCodigos);
          except
            RestaurarTarifas;
            raise;
          end;
        finally
          Screen.Cursor := crDefault;
        end;
      end;
      MostrarArticulos(Lineas, False);
    end;
  end;
end;

procedure TPaginaVenta.Calcular(Sender: TObject);
var
  Plan: TPlanVenta;
  I, N: Integer;
begin
  Plan := LeerPlan;
  N := 0;
  for I in FFilas do
    if FArticulos[I].Marcado then
      Inc(N);
  if N = 0 then
    raise EArgumentException.Create('Marca los artículos que vas a calcular.');
  if not FManual or (MessageDlg('¿Recalcular y sustituir los precios ' +
    'editados a mano?', mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
  begin
    if FRebajas then
      SalidasPorPeriodo(FConexion, FCatalogo.Almacenes, Plan, FArticulos,
        FCodigos);
    FCambios := True;
    for I := 0 to High(FArticulos) do
      FArticulos[I].Calculado := False;
    for I in FFilas do
      if FArticulos[I].Marcado then
      begin
        FArticulos[I].Calcular(Plan);
        FArticulos[I].Calculado := True;
        if not FArticulos[I].Valido(Plan) then
          FArticulos[I].Marcado := False;
      end;
    FPlan := Plan;
    FCambios := False;
    FManual := False;
    FFinalizada := False;
    if FRebajas then
    begin
      for I := 1 to MaxEtapas do
        FPrecios[I].Visible := Plan.Etapas[I].Activa;
      FMargen.Caption := 'Marg. ' + PrimeraEtapa.ToString;
    end;
    Actualizar;
  end;
end;

function TPaginaVenta.PrimeraEtapa: Integer;
begin
  Result := 1;
  while (Result < MaxEtapas) and not FPlan.Etapas[Result].Activa do
    Inc(Result);
end;

procedure TPaginaVenta.EscribirFila(Fila: Integer);
var
  A: TArticuloVenta;
  I: Integer;
  P: TPrecioVenta;
  Variante: string;

  procedure Celda(Col: TcxGridColumn; const V: Variant);
  begin
    FVista.DataController.Values[Fila, Col.Index] := V;
  end;

begin
  A := FArticulos[FFilas[Fila]];
  Celda(FMarca, A.Marcado);
  Celda(FArticulo, A.Articulo);
  Variante := A.Unidad;
  if StartsText(A.Articulo + '/', Variante) then
    Delete(Variante, 1, Length(A.Articulo) + 1);
  if Pos('/', Variante) > 0 then
  begin
    Celda(FColor, Copy(Variante, 1, Pos('/', Variante) - 1));
    Celda(FTalla, Copy(Variante, Pos('/', Variante) + 1, MaxInt));
  end
  else
    Celda(FColor, Variante);
  Celda(FDescripcion, A.Nombre);
  Celda(FEntradas, A.Entradas);
  Celda(FSalidas, A.Salidas);
  Celda(FExistencias, A.Stock);
  if A.Coste > 0 then
    Celda(FCoste, A.Coste);
  Celda(FNormal, A.Salida);
  if A.HayDestino then
    Celda(FActual, A.Actual);
  for I := 1 to MaxEtapas do
    if A.Calculado and FPlan.Etapas[I].Activa then
    begin
      if A.Precios[I].Aviso = '' then
        Celda(FPrecios[I], A.Precios[I].Propuesto)
      else
        Celda(FPrecios[I], Null);
    end;
  P := A.Precios[PrimeraEtapa];
  if not FRebajas and A.Calculado then
  begin
    if P.Calculado > 0 then
      Celda(FCalculado, P.Calculado);
    if A.HayDestino and (P.Aviso = '') then
      Celda(FDiferencia, P.Propuesto - A.Actual)
    else
      Celda(FDiferencia, Null);
  end;
  if A.Calculado then
    Celda(FMargen, IfThen(P.Aviso = '', A.Margen(P.Propuesto), 'Revisar'));
end;
procedure TPaginaVenta.Actualizar;
var
  I, N: Integer;
  Buscar: string;
  A: TArticuloVenta;
begin
  FCargando := True;
  FVista.BeginUpdate;
  try
    N := 0;
    SetLength(FFilas, Length(FArticulos));
    Buscar := Trim(FBuscar.Text);
    for I := 0 to High(FArticulos) do
    begin
      A := FArticulos[I];
      if (not FStock.Checked or (A.Stock > 0)) and
        ((Buscar = '') or ContainsText(A.Codigo + ' ' + A.Nombre +
        ' ' + A.Familia + ' ' + A.Proveedor + ' ' + A.CodigoProveedor +
        ' ' + A.RefProveedor + ' ' + A.Marca + ' ' + A.Temporada,
        Buscar)) then
      begin
        FFilas[N] := I;
        Inc(N);
      end;
    end;
    SetLength(FFilas, N);
    FVista.DataController.RecordCount := 0;
    FVista.DataController.RecordCount := N;
    for I := 0 to N - 1 do
      EscribirFila(I);
  finally
    FVista.EndUpdate;
    FCargando := False;
  end;
  if N > 0 then
    FVista.Controller.FocusedRowIndex := 0;
  Resumen;
end;

procedure TPaginaVenta.Filtrar(Sender: TObject);
begin
  if not FCargando then
    Actualizar;
end;

function TPaginaVenta.FilaActual: Integer;
begin
  Result := FVista.DataController.FocusedRecordIndex;
  if (Result < 0) or (Result >= Length(FFilas)) then
    Result := -1;
end;

procedure TPaginaVenta.Enfocar(Sender: TcxCustomGridTableView;
  Anterior, Actual: TcxCustomGridRecord; Nuevo: Boolean);
begin
  if not FCargando and not (csDestroying in ComponentState) then
    Detalle;
end;

procedure TPaginaVenta.Detalle;
var
  A: TArticuloVenta;
  I, Fila: Integer;
  S: string;
begin
  Fila := FilaActual;
  FEditar.Enabled := (Fila >= 0) and not FCambios;
  if Fila >= 0 then
    FEditar.Enabled := FEditar.Enabled and FArticulos[FFilas[Fila]].Calculado;
  FRestaurar.Enabled := FEditar.Enabled;
  FRestaurarTodo.Enabled := not FCambios;
  FSeleccion.Caption := 'Sin artículos para esta selección';
  FInfo.Caption := '';
  if FRebajas then
  begin
    FDato.Caption := '';
    FReferencia.Caption := '';
    for I := 1 to MaxEtapas do
      FDesglose[I].Caption := '';
  end;
  if Fila >= 0 then
  begin
    A := FArticulos[FFilas[Fila]];
    VerTarifas(A.Articulo);
    FSeleccion.Caption := A.Codigo + '    ' + A.Nombre + '    IVA ' +
      FormatFloat('0.##', A.Iva) + ' %';
    FProveedor.Text := A.Proveedor;
    FTemporada.Text := A.Temporada;
    if FCodigoFamilia <> A.CodigoFamilia then
    begin
      MostrarRutaFamilia(FFamilia, LeerRutaFamiliaUniDAC(FConexion,
        A.CodigoFamilia));
      FCodigoFamilia := A.CodigoFamilia;
    end;
    if FRebajas then
    begin
      S := '';
      if A.Marca <> '' then
        S := S + 'Marca   ' + A.Marca + '      ';
      if A.CodigoProveedor <> '' then
        S := S + 'Cód. proveedor   ' + A.CodigoProveedor + '      ';
      if A.RefProveedor <> '' then
        S := S + 'Ref. proveedor   ' + A.RefProveedor + '      ';
      FDato.Caption := S + 'Almacenes   ' +
        IfThen(FCatalogo.Almacenes = '', 'todos', FCatalogo.Almacenes);
      FReferencia.Caption := 'Precio normal  ' + Euros(A.Salida) +
        '    Margen  ' + A.Margen(A.Salida) + '    Base de rebaja  ' +
        Euros(A.Referencia(FPlan));
      for I := 1 to MaxEtapas do
        if not FCambios and A.Calculado and FPlan.Etapas[I].Activa then
          if A.Precios[I].Aviso <> '' then
            FDesglose[I].Caption := 'Revisar'
          else
            FDesglose[I].Caption := FormatFloat('0.##',
              PorcentajeDto(A.Referencia(FPlan), A.Precios[I].Propuesto)) +
              ' %  /  ' + A.Margen(A.Precios[I].Propuesto) + '  /  ' +
              FormatFloat('0.###', A.SalidasEtapa[I]);
    end;
    S := '';
    for I := 1 to MaxEtapas do
      if FPlan.Etapas[I].Activa then
      begin
        if A.Precios[I].Aviso <> '' then
        begin
          S := A.Precios[I].Aviso;
          Break;
        end;
        if FRebajas then
          S := S + Format('%d. %s     ', [I, Euros(A.Precios[I].Propuesto)])
        else
          S := 'Calculado   ' + Euros(A.Precios[I].Calculado) +
            '      A grabar   ' + Euros(A.Precios[I].Propuesto);
        if A.Precios[I].Manual then
          S := S + '   Editado';
      end;
    if not A.Calculado then
      S := 'Sin calcular';
    FInfo.Caption := S;
  end;
  if Fila < 0 then
  begin
    VerTarifas('');
    FProveedor.Clear;
    FTemporada.Clear;
    MostrarRutaFamilia(FFamilia, '');
    FCodigoFamilia := '';
  end;
  if Length(FArticulos) = 0 then
    FInfo.Caption := 'Pulsa Cargar artículos para comenzar.'
  else if FCambios then
    FInfo.Caption := 'Marca los artículos y pulsa Aplicar cálculo.';
  FInfo.Hint := FInfo.Caption;
  FInfo.ShowHint := True;
end;

procedure TPaginaVenta.Resumen;
var
  N, I, Errores, Pendientes, Excluidas: Integer;
  Imp: string;
begin
  N := 0;
  Errores := 0;
  Pendientes := 0;
  Excluidas := 0;
  for I in FFilas do
  begin
    if FArticulos[I].Calculado and not FArticulos[I].Valido(FPlan) then
      Inc(Excluidas);
    if FArticulos[I].Marcado then
    begin
      Inc(N);
      if not FArticulos[I].Calculado then
        Inc(Pendientes)
      else if not FArticulos[I].Valido(FPlan) then
        Inc(Errores);
    end;
  end;
  Imp := '';
  if Length(FArticulos) > 0 then
    Imp := IfThen(FArticulos[0].ConIva, 'IVA incluido', 'Sin IVA');
  FResumen.Caption := Format('%d de %d líneas visibles   ·   ' +
    '%d marcadas   ·   %d a revisar   ·   %s',
    [Length(FFilas), Length(FArticulos), N, Excluidas, Imp]);
  FCargar.Enabled := (FOrigen.ItemIndex >= 0) and (FDestino.ItemIndex >= 0);
  FVaciar.Enabled := Length(FArticulos) > 0;
  FCalcular.Enabled := N > 0;
  FSesion.Enabled := (N > 0) and (Errores = 0) and (Pendientes = 0) and
    not FCambios and not FFinalizada;
  FConfirmar.Enabled := FSesion.Enabled;
  FGuardar.Enabled := FSesion.Enabled and FPuedeExportar;
  Detalle;
  if (Pendientes > 0) and not FCambios then
    FInfo.Caption := 'Aplica el cálculo a las nuevas líneas marcadas.';
end;

procedure TPaginaVenta.Pulsar(Sender: TcxCustomGridTableView;
  Celda: TcxGridTableDataCellViewInfo; Boton: TMouseButton;
  Teclas: TShiftState; var Gestionado: Boolean);
var
  Fila: Integer;
begin
  if (Boton = mbLeft) and (Celda.Item = FMarca) and
    Celda.GridRecord.IsData then
  begin
    Fila := Celda.GridRecord.RecordIndex;
    if (Fila >= 0) and (Fila < Length(FFilas)) then
    begin
      FVista.DataController.FocusedRecordIndex := Fila;
      Marcar(nil);
      Gestionado := True;
    end;
  end;
end;

procedure TPaginaVenta.Tecla(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  case Key of
    VK_SPACE: Marcar(nil);
    VK_F2: Editar(nil);
    VK_F5: if FCalcular.Enabled then Calcular(nil);
  end;
  if Key in [VK_SPACE, VK_F2, VK_F5] then
    Key := 0;
end;

procedure TPaginaVenta.Marcar(Sender: TObject);
var
  Fila, I, Elegida: Integer;
  Activa: Boolean;
begin
  Elegida := FilaActual;
  FVista.BeginUpdate;
  try
    for Fila := 0 to High(FFilas) do
      if Assigned(Sender) or (Elegida = Fila) then
      begin
        I := FFilas[Fila];
        if not Assigned(Sender) then
          Activa := not FArticulos[I].Marcado
        else
          Activa := (TControl(Sender).Tag = 1) or
            ((TControl(Sender).Tag = 2) and (FArticulos[I].Stock > 0));
        FArticulos[I].Marcado := Activa;
        FVista.DataController.Values[Fila, FMarca.Index] :=
          FArticulos[I].Marcado;
      end;
  finally
    FVista.EndUpdate;
  end;
  Resumen;
end;

procedure TPaginaVenta.Editar(Sender: TObject);
var
  Ventana: TForm;
  Entradas: array[1..MaxEtapas] of TcxCurrencyEdit;
  A: TArticuloVenta;
  Fila, I, Y: Integer;
  Precio: Currency;
  Error: string;
begin
  Fila := FilaActual;
  if (Fila >= 0) and FEditar.Enabled and not FCambios then
  begin
    A := FArticulos[FFilas[Fila]];
    Ventana := TfrmBase.Create(Self);
    try
      Ventana.BorderStyle := bsDialog;
      Ventana.Position := poOwnerFormCenter;
      Ventana.Font.Assign(Font);
      Ventana.Caption := 'Editar precio';
      Ventana.Color := clWhite;
      Ventana.ClientWidth := Px(Self, 436);
      Texto(Ventana, A.Codigo + '    ' + A.Nombre, 16, 10, 404);
      Texto(Ventana, 'PVP de referencia    ' + Euros(A.Referencia(FPlan)),
        16, 37, 382);
      Y := 73;
      for I := 1 to MaxEtapas do
        if FPlan.Etapas[I].Activa then
        begin
          Texto(Ventana, FPrecios[I].Caption, 16, Y, 110);
          Entradas[I] := Numero(Ventana, 132, Y, 124,
            A.Precios[I].Propuesto);
          Texto(Ventana, 'Calc. ' + Euros(A.Precios[I].Calculado),
            272, Y, 155);
          Inc(Y, 36);
        end;
      Ventana.ClientHeight := Px(Self, Y + 64);
      Boton(Ventana, 'Cancelar', 185, Y + 14, 108, nil).ModalResult :=
        mrCancel;
      Boton(Ventana, 'Aceptar', 301, Y + 14, 118, nil).ModalResult := mrOk;
      repeat
        Error := '';
        if Ventana.ShowModal = mrOk then
        begin
          for I := 1 to MaxEtapas do
            if FPlan.Etapas[I].Activa then
            begin
              Precio := Entradas[I].Value;
              A.Precios[I].Propuesto := Precio;
              A.Precios[I].Aviso := A.AvisoPrecio(FPlan, Precio);
              A.Precios[I].Manual := Precio <> A.Precios[I].Calculado;
              if A.Precios[I].Aviso <> '' then
                Error := FPrecios[I].Caption + '. ' + A.Precios[I].Aviso;
            end;
          if Error <> '' then
            MessageDlg(Error, mtWarning, [mbOK], 0)
          else
          begin
            A.Marcado := True;
            FArticulos[FFilas[Fila]] := A;
            FManual := True;
            EscribirFila(Fila);
            Resumen;
          end;
        end;
      until Error = '';
    finally
      Ventana.Free;
    end;
  end;
end;

procedure TPaginaVenta.Restaurar(Sender: TObject);
var
  Fila, I, Elegida: Integer;
begin
  Elegida := FilaActual;
  if not FCambios then
  begin
    FVista.BeginUpdate;
    try
      for Fila := 0 to High(FFilas) do
        if (TControl(Sender).Tag = 1) or (Fila = Elegida) then
        begin
          I := FFilas[Fila];
          if FArticulos[I].Calculado then
          begin
            FArticulos[I].Calcular(FPlan);
            EscribirFila(Fila);
          end;
        end;
    finally
      FVista.EndUpdate;
    end;
    Resumen;
  end;
end;

function TPaginaVenta.Seleccion: TArticulosVenta;
var
  I, N: Integer;
begin
  Result := nil;
  SetLength(Result, Length(FFilas));
  N := 0;
  for I in FFilas do
    if FArticulos[I].Marcado and FArticulos[I].Calculado and
      FArticulos[I].Valido(FPlan) then
    begin
      Result[N] := FArticulos[I];
      Inc(N);
    end;
  SetLength(Result, N);
end;

procedure TPaginaVenta.GuardarSesion(Sender: TObject);
var
  Aplicar: Boolean;
  Lineas: TArticulosVenta;
begin
  if FSesion.Enabled and not FCambios then
  begin
    Aplicar := Sender = FConfirmar;
    Lineas := Seleccion;
    if Assigned(FEnviar) and FEnviar(FPlan, Lineas, Aplicar) then
    begin
      FFinalizada := True;
      FManual := False;
      Resumen;
      FInfo.Caption := 'Sesión creada. Revisa su estado en ViraCash.';
    end;
  end;
end;

procedure TPaginaVenta.Guardar(Sender: TObject);
var
  Dialogo: TSaveDialog;
  Lineas: TArticulosVenta;
begin
  if FGuardar.Enabled and FPuedeExportar and not FCambios then
  begin
    Dialogo := TSaveDialog.Create(Self);
    try
      Dialogo.DefaultExt := 'xlsx';
      Dialogo.Filter := 'Libro de Excel (*.xlsx)|*.xlsx';
      Dialogo.Options := [ofOverwritePrompt, ofPathMustExist];
      Dialogo.FileName := IfThen(FRebajas, 'Rebajas_', 'Tarifas_') +
        FormatDateTime('yyyymmdd_hhnn', Now) + '.xlsx';
      if Dialogo.Execute then
      begin
        Lineas := Seleccion;
        GuardarPropuestaVenta(Dialogo.FileName, FPlan, Lineas);
        if Length(Lineas) = Length(FArticulos) then
          FManual := False;
        FInfo.Caption := Format('Propuesta guardada con %d líneas.',
          [Length(Lineas)]);
      end;
    finally
      Dialogo.Free;
    end;
  end;
end;

procedure TCalculosVenta.Liberar(Sender: TObject; var Accion: TCloseAction);
begin
  Accion := caFree;
end;

procedure TCalculosVenta.Salir(Sender: TObject);
begin
  Close;
end;

procedure TCalculosVenta.Cerrar(Sender: TObject; var PuedeCerrar: Boolean);
begin
  if FPagina.HayEdiciones then
    PuedeCerrar := MessageDlg('¿Salir sin guardar las ediciones manuales?',
      mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

procedure TCalculosVenta.ResolverArtSkuStock(out ACodArt, ACodSku: string);
var
  Fila: Integer;
  Articulo: TArticuloVenta;
begin
  inherited;
  if Assigned(FPagina) then
  begin
    Fila := FPagina.FilaActual;
    if Fila >= 0 then
    begin
      Articulo := FPagina.FArticulos[FPagina.FFilas[Fila]];
      ACodArt := Articulo.Articulo;
      ACodSku := Articulo.Unidad;
    end;
  end;
end;

procedure TCalculosVenta.Preparar(Conexion: TUniConnection;
  const Catalogo: TCatalogoVenta; Rebajas, Exportar: Boolean;
  Enviar: TGuardarEnSesion);
var
  Contenido: TPanel;
begin
  Caption := IfThen(Rebajas, 'Tarifas especiales de rebajas',
    'Cálculo de tarifas');
  Position := poScreenCenter;
  Color := clWhite;
  AutoScroll := True;
  ClientWidth := Min(Px(Self, 1200), Screen.WorkAreaWidth - Px(Self, 24));
  ClientHeight := Min(Px(Self, 775), Screen.WorkAreaHeight - Px(Self, 63));
  Constraints.MinWidth := Min(Px(Self, 1160), Screen.WorkAreaWidth - 8);
  Constraints.MinHeight := Min(Px(Self, 610), Screen.WorkAreaHeight - 8);
  Contenido := Banda(Self, 0, alClient);
  Contenido.Constraints.MinWidth := Px(Self, AnchoBase);
  Contenido.Constraints.MinHeight := Px(Self, 628);
  FPagina := TPaginaVenta.CrearPagina(Contenido, Conexion, Catalogo,
    Rebajas, Exportar, Enviar);
  OnCloseQuery := Cerrar;
end;

function CrearVentanaCalculoVenta(Propietario: TComponent;
  Conexion: TUniConnection; const Catalogo: TCatalogoVenta;
  Rebajas, PuedeExportar: Boolean; Enviar: TGuardarEnSesion): TForm;
var
  Ventana: TCalculosVenta;
begin
  Ventana := TCalculosVenta.Create(Propietario);
  try
    Ventana.Preparar(Conexion, Catalogo, Rebajas, PuedeExportar, Enviar);
    Ventana.OnClose := Ventana.Liberar;
    Result := Ventana;
  except
    Ventana.Free;
    raise;
  end;
end;

end.
