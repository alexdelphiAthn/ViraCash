unit inMtoIdiomasProyecto;

interface

uses
  System.Classes, System.JSON, UniDataPaginasExtension,
  inLibLiteralesProyecto;

type
  TCargarTraducciones = procedure(const Idioma, Grupo: string;
    Memoria: TMemoriaTraduccion) of object;

function EditarIdiomasProyecto(AOwner: TComponent; Archivos: TJSONObject;
  Cargar: TCargarTraducciones;
  const Paginas: TArray<TPaginaExtension>): Boolean;

implementation

uses
  System.SysUtils, System.Variants, Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls,
  Vcl.Dialogs, cxButtons, cxGrid, cxGridLevel, cxGridTableView, cxLabel,
  cxDropDownEdit, cxCheckBox, cxMemo, inMtoFrmBase, inLibIdiomaConsultoria,
  inLibTraduccionesIntf;

const
  Idiomas: array[0..3] of string = (IDIOMA_CATALAN, IDIOMA_INGLES,
    IDIOMA_CHINO_SIMPLIFICADO, IDIOMA_ITALIANO);
  Titulos: array[0..3] of string = ('Catalán', 'Inglés',
    'Chino simplificado', 'Italiano');

type
  TEditorIdiomasProyecto = class(TfrmBase)
  private
    FVista: TcxGridTableView;
    FMostrar: TcxCheckBox;
    FResumen: TcxLabel;
    FIdioma: string;
    FCatalogo: TJSONObject;
    FFilas: TStringList;
    FGuardadas: TMemoriaTraduccion;
    FSugerencias: TMemoriaTraduccion;
    procedure AnadirFila(Sender: TObject);
    procedure CargarFilas(Sender: TObject);
    procedure RecogerFilas;
    procedure PrepararMemoria(Cargar: TCargarTraducciones;
      const Grupo: string);
  public
    destructor Destroy; override;
    procedure Preparar(Archivos: TJSONObject; Cargar: TCargarTraducciones;
      const Paginas: TArray<TPaginaExtension>; Indice: Integer);
    function Aplicar(Archivos: TJSONObject): Boolean;
  end;

function ElegirIdioma(AOwner: TComponent; out Indice: Integer): Boolean;
var
  F: TfrmBase;
  Lista: TcxComboBox;
  Boton: TcxButton;
  Titulo: string;
begin
  F := TfrmBase.Create(AOwner);
  try
    F.Caption := TextoConsultoria('Idioma de destino');
    F.Position := poOwnerFormCenter;
    F.BorderStyle := bsDialog;
    F.ClientWidth := F.ScaleValue(360);
    F.ClientHeight := F.ScaleValue(110);
    Lista := TcxComboBox.Create(F);
    Lista.Parent := F;
    Lista.SetBounds(F.ScaleValue(12), F.ScaleValue(12),
      F.ScaleValue(336), F.ScaleValue(28));
    Lista.Properties.DropDownListStyle := lsFixedList;
    for Titulo in Titulos do
      Lista.Properties.Items.Add(TextoConsultoria(Titulo));
    Lista.ItemIndex := 0;
    Boton := TcxButton.Create(F);
    Boton.Parent := F;
    Boton.SetBounds(F.ScaleValue(76), F.ScaleValue(62),
      F.ScaleValue(132), F.ScaleValue(34));
    Boton.Caption := TextoConsultoria('Seleccionar');
    Boton.Default := True;
    Boton.ModalResult := mrOk;
    Boton := TcxButton.Create(F);
    Boton.Parent := F;
    Boton.SetBounds(F.ScaleValue(216), F.ScaleValue(62),
      F.ScaleValue(132), F.ScaleValue(34));
    Boton.Caption := TextoConsultoria('Cancelar');
    Boton.Cancel := True;
    Boton.ModalResult := mrCancel;
    Result := F.ShowModal = mrOk;
    Indice := Lista.ItemIndex;
  finally
    F.Free;
  end;
end;

procedure Inventariar(Catalogo, Archivos: TJSONObject;
  const Paginas: TArray<TPaginaExtension>);
var
  Par: TJSONPair;
  P: TPaginaExtension;
  R: TReferenciaPagina;
  D: TDetallePagina;
  Rotulos: TStringList;
  I: Integer;
begin
  for Par in Archivos do
    if Par.JsonValue is TJSONString then
      ProcesarLiterales(Catalogo, Par.JsonString.Value,
        Par.JsonValue.Value, '');
  Rotulos := TStringList.Create;
  try
    for P in Paginas do
    begin
      AnotarLiteral(Catalogo, P.Nombre);
      AnotarLiteral(Catalogo, P.TituloPantalla);
      Rotulos.Text := P.RotulosLista + sLineBreak + P.RotulosFicha;
      for I := 0 to Rotulos.Count - 1 do
        AnotarLiteral(Catalogo, Rotulos.ValueFromIndex[I]);
      for R in P.Referencias do
        AnotarLiteral(Catalogo, R.Etiqueta);
      for D in P.Detalles do
        AnotarLiteral(Catalogo, D.Titulo);
    end;
  finally
    Rotulos.Free;
  end;
end;

destructor TEditorIdiomasProyecto.Destroy;
begin
  FFilas.Free;
  FGuardadas.Free;
  FSugerencias.Free;
  FCatalogo.Free;
  inherited;
end;

procedure TEditorIdiomasProyecto.PrepararMemoria(Cargar: TCargarTraducciones;
  const Grupo: string);
var
  Local: TMemoriaTraduccion;
  Par: TJSONPair;
  Original, Valor: string;
begin
  FSugerencias := TMemoriaTraduccion.Create;
  FGuardadas := TMemoriaTraduccion.Create;
  Local := TMemoriaTraduccion.Create;
  try
    Local.Leer(FCatalogo, FIdioma);
    Cargar(FIdioma, Grupo, FSugerencias);
    for Par in FCatalogo do
    begin
      Original := TextoFila(Par.JsonValue, IDIOMA_ESPANOL);
      if Local.TryGetValue(Original, Valor) then
        FSugerencias.AddOrSetValue(Original, Valor);
      Valor := TextoFila(Par.JsonValue, FIdioma);
      if Trim(Valor) <> '' then
        FGuardadas.Add(Par.JsonString.Value, Valor);
    end;
  finally
    Local.Free;
  end;
end;

procedure TEditorIdiomasProyecto.AnadirFila(Sender: TObject);
var
  Clave, Original: string;
begin
  Clave := '';
  Original := '';
  if InputQuery(Caption, TextoConsultoria('Clave'), Clave) then
  begin
    Clave := Trim(Clave);
    if (Clave = '') or Clave.StartsWith(PrefijoLiteral) or
      Assigned(FCatalogo.GetValue(Clave)) then
      ShowMessage(TextoConsultoria('Cada fila necesita una clave única.'))
    else if InputQuery(Caption, TextoConsultoria('Español'), Original)
      and (Trim(Original) <> '') then
    begin
      AnotarLiteral(FCatalogo, Original, Clave);
      CargarFilas(Sender);
      FVista.DataController.FocusedRecordIndex := FFilas.IndexOf(Clave);
    end;
  end;
end;

procedure TEditorIdiomasProyecto.RecogerFilas;
var
  I: Integer;
  Valor: string;
  Fila: TJSONObject;
begin
  FVista.DataController.PostEditingData;
  for I := 0 to FFilas.Count - 1 do
  begin
    Fila := TJSONObject(FCatalogo.GetValue(FFilas[I]));
    Valor := VarToStr(FVista.DataController.Values[I, 1]);
    if Valor <> TextoFila(Fila, FIdioma) then
    begin
      Fila.RemovePair(FIdioma).Free;
      if Trim(Valor) <> '' then
        Fila.AddPair(FIdioma, Valor);
    end;
  end;
end;

procedure TEditorIdiomasProyecto.CargarFilas(Sender: TObject);
var
  Par: TJSONPair;
  Clave, Original, Valor, Estado: string;
  I, Pendientes: Integer;
  Guardada: Boolean;
begin
  if Assigned(Sender) then
    RecogerFilas;
  FVista.BeginUpdate;
  try
    FFilas.Clear;
    FVista.Columns[3].Visible := False;
    Pendientes := 0;
    FVista.DataController.RecordCount := FCatalogo.Count;
    for Par in FCatalogo do
      if Par.JsonValue is TJSONObject then
      begin
        Clave := Par.JsonString.Value;
        Guardada := FGuardadas.ContainsKey(Clave);
        if not Guardada then
          Inc(Pendientes);
        if not Guardada or FMostrar.Checked then
        begin
          Original := TextoFila(Par.JsonValue, IDIOMA_ESPANOL);
          Valor := TextoFila(Par.JsonValue, FIdioma);
          Estado := TextoConsultoria('Pendiente');
          if Guardada then
            Estado := TextoConsultoria('Traducido')
          else if (Sender = nil) and
            FSugerencias.TryGetValue(Original, Valor) and (Valor <> '') then
            Estado := TextoConsultoria('Sugerencia')
          else if Valor <> '' then
            Estado := TextoConsultoria('En revisión');
          I := FFilas.Add(Clave);
          FVista.DataController.Values[I, 0] := Original;
          FVista.DataController.Values[I, 1] := Valor;
          FVista.DataController.Values[I, 2] := Estado;
          if Clave.StartsWith(PrefijoLiteral) then
            Clave := ''
          else
            FVista.Columns[3].Visible := True;
          FVista.DataController.Values[I, 3] := Clave;
        end;
      end;
    FVista.DataController.RecordCount := FFilas.Count;
    FResumen.Caption := Format(TextoConsultoria('Pendientes al abrir (%d)'),
      [Pendientes]);
    FVista.Controller.FocusedItem := FVista.Columns[1];
  finally
    FVista.EndUpdate;
  end;
end;

procedure TEditorIdiomasProyecto.Preparar(Archivos: TJSONObject;
  Cargar: TCargarTraducciones; const Paginas: TArray<TPaginaExtension>;
  Indice: Integer);
var
  Rejilla: TcxGrid;
  Barra: TPanel;
  Grupo: string;
  Anterior: TJSONObject;

  procedure Boton(const Rotulo: string; X, Resultado: Integer);
  var
    B: TcxButton;
  begin
    B := TcxButton.Create(Self);
    B.Parent := Barra;
    B.SetBounds(ScaleValue(X), ScaleValue(6),
      ScaleValue(164), ScaleValue(32));
    B.Caption := TextoConsultoria(Rotulo);
    B.ModalResult := Resultado;
    if Resultado = mrNone then
      B.OnClick := AnadirFila;
    B.Cancel := Resultado = mrCancel;
  end;

  procedure Columna(const Nombre: string; Ancho: Integer; Editable: Boolean);
  var
    C: TcxGridColumn;
  begin
    C := FVista.CreateColumn;
    C.Caption := TextoConsultoria(Nombre);
    C.DataBinding.ValueType := 'String';
    C.Width := ScaleValue(Ancho);
    C.Options.Editing := Editable;
    if Editable or (Nombre = 'Español') then
      C.PropertiesClass := TcxMemoProperties;
  end;

begin
  FIdioma := Idiomas[Indice];
  Anterior := CatalogoProyecto(Archivos);
  if not Assigned(Anterior) and
    Assigned(Archivos.GetValue(ClaveIdiomasProyecto)) then
    raise EConvertError.Create(TextoConsultoria('Proyecto ilegible.'));
  if Assigned(Anterior) then
    FCatalogo := Anterior.Clone as TJSONObject
  else
    FCatalogo := TJSONObject.Create;
  Inventariar(FCatalogo, Archivos, Paginas);
  Grupo := '';
  if Length(Paginas) > 0 then
    Grupo := Paginas[0].Grupo;
  PrepararMemoria(Cargar, Grupo);
  FFilas := TStringList.Create;
  FFilas.CaseSensitive := True;
  Caption := TextoConsultoria('Editor de idiomas') + ' · ' +
    TextoConsultoria(Titulos[Indice]);
  if Grupo <> '' then
    Caption := Caption + ' · ' + Grupo;
  Position := poOwnerFormCenter;
  ClientWidth := ScaleValue(960);
  ClientHeight := ScaleValue(500);
  Barra := TPanel.Create(Self);
  Barra.Parent := Self;
  Barra.Align := alTop;
  Barra.Height := ScaleValue(42);
  FResumen := TcxLabel.Create(Self);
  FResumen.Parent := Barra;
  FResumen.Left := ScaleValue(10);
  FResumen.Top := ScaleValue(10);
  FMostrar := TcxCheckBox.Create(Self);
  FMostrar.Parent := Barra;
  FMostrar.SetBounds(ScaleValue(300), ScaleValue(9),
    ScaleValue(350), ScaleValue(24));
  FMostrar.Caption := TextoConsultoria('Mostrar también los traducidos');
  FMostrar.OnClick := CargarFilas;
  Barra := TPanel.Create(Self);
  Barra.Parent := Self;
  Barra.Align := alBottom;
  Barra.Height := ScaleValue(44);
  Boton('Añadir texto', 6, mrNone);
  Boton('Aceptar', 178, mrOk);
  Boton('Cancelar', 350, mrCancel);
  Rejilla := TcxGrid.Create(Self);
  Rejilla.Parent := Self;
  Rejilla.Align := alClient;
  FVista := Rejilla.CreateView(TcxGridTableView) as TcxGridTableView;
  Rejilla.Levels.Add.GridView := FVista;
  FVista.OptionsView.GroupByBox := False;
  FVista.OptionsView.ColumnAutoWidth := True;
  FVista.OptionsView.CellAutoHeight := True;
  Columna('Español', 340, False);
  Columna(Titulos[Indice], 340, True);
  Columna('Estado', 120, False);
  Columna('Clave', 160, False);
  CargarFilas(nil);
  if FFilas.Count > 0 then
    ActiveControl := Rejilla;
end;

function TEditorIdiomasProyecto.Aplicar(Archivos: TJSONObject): Boolean;
var
  Anterior: TJSONObject;
begin
  RecogerFilas;
  Anterior := CatalogoProyecto(Archivos);
  if Assigned(Anterior) then
    Result := Anterior.ToJSON <> FCatalogo.ToJSON
  else
    Result := FCatalogo.Count > 0;
  if Result then
  begin
    Archivos.RemovePair(ClaveIdiomasProyecto).Free;
    Archivos.AddPair(ClaveIdiomasProyecto, FCatalogo);
    FCatalogo := nil;
  end;
end;

function EditarIdiomasProyecto(AOwner: TComponent; Archivos: TJSONObject;
  Cargar: TCargarTraducciones;
  const Paginas: TArray<TPaginaExtension>): Boolean;
var
  F: TEditorIdiomasProyecto;
  Indice: Integer;
begin
  Result := False;
  if ElegirIdioma(AOwner, Indice) then
  begin
    F := TEditorIdiomasProyecto.Create(AOwner);
    try
      F.Preparar(Archivos, Cargar, Paginas, Indice);
      if F.ShowModal = mrOk then
        Result := F.Aplicar(Archivos);
    finally
      F.Free;
    end;
  end;
end;

end.
