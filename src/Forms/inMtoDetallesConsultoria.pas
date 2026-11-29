{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoDetallesConsultoria                                      }
{    Tipo:       Formulario (diálogo)                                          }
{ Versión:       1.0.0                                                         }
{   Fecha:       29/11/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Diálogo del diseñador de consultoría para los detalles de un elemento:    }
{    las tablas hijas cuyas líneas se editan en la ficha del mantenimiento     }
{    completo. Se construye en código, como el diálogo de selectores.          }
{******************************************************************************}
unit inMtoDetallesConsultoria;

interface

uses
  System.Classes, UniDataPaginasExtension;

// Edita los detalles de un elemento cuya tabla principal es AOrigen.
// True si se aceptó; ADetalles trae entonces la lista nueva.
function EditarDetallesPagina(AOwner: TComponent; ARepo: TRepositorioPaginas;
  const AOrigen: string; var ADetalles: TArray<TDetallePagina>): Boolean;

implementation

uses
  System.SysUtils, System.UITypes, Vcl.Controls, Vcl.Forms, cxButtons,
  cxCheckListBox, cxDropDownEdit, cxLabel, cxListBox, cxTextEdit,
  inMtoFrmBase, inLibIdiomaConsultoria, inLibMensajesVcl;

type
  TEditorDetalles = class(TComponent)
  private
    FRepo: TRepositorioPaginas;
    FVentana: TfrmBase;
    FDetalles: TArray<TDetallePagina>;
    FLista: TcxListBox;
    FTitulo: TcxTextEdit;
    FOrigen, FEnlace, FClave: TcxComboBox;
    FCampos: TcxCheckListBox;
    FQuitar: TcxButton;
    FActual, FLinea: Integer;
    FCargando: Boolean;
    function Rotulo(const ATexto: string): TcxLabel;
    function Desplegable: TcxComboBox;
    function Boton(const ATexto: string; AIzquierda, AArriba: Integer;
      AResultado: TModalResult): TcxButton;
    procedure CargarColumnas;
    procedure Mostrar;
    procedure Recoger;
    procedure CambiarOrigen(Sender: TObject);
    procedure CambiarTitulo(Sender: TObject);
    procedure ElegirDetalle(Sender: TObject);
    procedure Anadir(Sender: TObject);
    procedure Quitar(Sender: TObject);
    procedure Aceptar(Sender: TObject);
  public
    constructor Crear(AVentana: TfrmBase; ARepo: TRepositorioPaginas;
      const AOrigen: string; const ADetalles: TArray<TDetallePagina>);
    property Detalles: TArray<TDetallePagina> read FDetalles;
  end;

const
  MARGEN = 14;
  ANCHO_LISTA = 190;
  ALTO_LISTA = 250;
  IZQUIERDA_DATOS = MARGEN + ANCHO_LISTA + 18;
  ANCHO_ROTULO = 220;
  ANCHO_EDITOR = 290;
  ALTO_EDITOR = 26;
  PASO = 38;
  ALTO_CAMPOS = 150;
  ANCHO_BOTON = 130;
  ANCHO_BOTON_LISTA = 91;
  ALTO_BOTON = 32;

function TEditorDetalles.Rotulo(const ATexto: string): TcxLabel;
begin
  Result := TcxLabel.Create(FVentana);
  Result.Parent := FVentana;
  Result.Caption := TextoConsultoria(ATexto);
  Result.Transparent := True;
  Result.Left := FVentana.ScaleValue(IZQUIERDA_DATOS);
  Result.Top := FVentana.ScaleValue(FLinea + 3);
end;

function TEditorDetalles.Desplegable: TcxComboBox;
begin
  Result := TcxComboBox.Create(FVentana);
  Result.Parent := FVentana;
  Result.Properties.DropDownListStyle := lsFixedList;
  Result.SetBounds(FVentana.ScaleValue(IZQUIERDA_DATOS + ANCHO_ROTULO),
    FVentana.ScaleValue(FLinea), FVentana.ScaleValue(ANCHO_EDITOR),
    FVentana.ScaleValue(ALTO_EDITOR));
  Inc(FLinea, PASO);
end;

function TEditorDetalles.Boton(const ATexto: string; AIzquierda,
  AArriba: Integer; AResultado: TModalResult): TcxButton;
begin
  Result := TcxButton.Create(FVentana);
  Result.Parent := FVentana;
  Result.Caption := TextoConsultoria(ATexto);
  Result.ModalResult := AResultado;
  Result.SetBounds(FVentana.ScaleValue(AIzquierda),
    FVentana.ScaleValue(AArriba), FVentana.ScaleValue(ANCHO_BOTON),
    FVentana.ScaleValue(ALTO_BOTON));
end;

constructor TEditorDetalles.Crear(AVentana: TfrmBase;
  ARepo: TRepositorioPaginas; const AOrigen: string;
  const ADetalles: TArray<TDetallePagina>);
var
  oBoton: TcxButton;
  oDetalle: TDetallePagina;
  iPie: Integer;
begin
  inherited Create(AVentana);
  FVentana := AVentana;
  FRepo := ARepo;
  FDetalles := Copy(ADetalles);
  FActual := -1;
  FLista := TcxListBox.Create(FVentana);
  FLista.Parent := FVentana;
  FLista.SetBounds(FVentana.ScaleValue(MARGEN), FVentana.ScaleValue(MARGEN),
    FVentana.ScaleValue(ANCHO_LISTA), FVentana.ScaleValue(ALTO_LISTA));
  for oDetalle in FDetalles do
    FLista.Items.Add(oDetalle.Titulo);
  oBoton := Boton('Añadir', MARGEN, MARGEN + ALTO_LISTA + 8, mrNone);
  oBoton.Width := FVentana.ScaleValue(ANCHO_BOTON_LISTA);
  oBoton.OnClick := Anadir;
  FQuitar := Boton('Quitar', MARGEN + ANCHO_BOTON_LISTA + 8,
    MARGEN + ALTO_LISTA + 8, mrNone);
  FQuitar.Width := FVentana.ScaleValue(ANCHO_BOTON_LISTA);
  FQuitar.OnClick := Quitar;
  FLinea := MARGEN;
  Rotulo('Título de la pestaña');
  FTitulo := TcxTextEdit.Create(FVentana);
  FTitulo.Parent := FVentana;
  FTitulo.SetBounds(FVentana.ScaleValue(IZQUIERDA_DATOS + ANCHO_ROTULO),
    FVentana.ScaleValue(FLinea), FVentana.ScaleValue(ANCHO_EDITOR),
    FVentana.ScaleValue(ALTO_EDITOR));
  Inc(FLinea, PASO);
  Rotulo('Tabla de las líneas');
  FOrigen := Desplegable;
  Rotulo('Campo de la línea que enlaza');
  FEnlace := Desplegable;
  Rotulo('Con el campo del registro');
  FClave := Desplegable;
  Rotulo('Columnas de la rejilla');
  Inc(FLinea, PASO - 12);
  FCampos := TcxCheckListBox.Create(FVentana);
  FCampos.Parent := FVentana;
  FCampos.SetBounds(FVentana.ScaleValue(IZQUIERDA_DATOS),
    FVentana.ScaleValue(FLinea),
    FVentana.ScaleValue(ANCHO_ROTULO + ANCHO_EDITOR),
    FVentana.ScaleValue(ALTO_CAMPOS));
  Inc(FLinea, ALTO_CAMPOS + 14);
  iPie := FLinea;
  // Aceptar valida antes de cerrar; por eso no lleva ModalResult.
  oBoton := Boton('Aceptar', MARGEN, iPie, mrNone);
  oBoton.Default := True;
  oBoton.OnClick := Aceptar;
  Boton('Cancelar', IZQUIERDA_DATOS + ANCHO_ROTULO + ANCHO_EDITOR -
    ANCHO_BOTON, iPie, mrCancel).Cancel := True;
  FVentana.ClientWidth := FVentana.ScaleValue(
    IZQUIERDA_DATOS + ANCHO_ROTULO + ANCHO_EDITOR + MARGEN);
  FVentana.ClientHeight := FVentana.ScaleValue(iPie + ALTO_BOTON + MARGEN);
  FRepo.Origenes(Tabla, FOrigen.Properties.Items);
  FRepo.Columnas(Tabla, AOrigen, FClave.Properties.Items);
  FOrigen.Properties.OnChange := CambiarOrigen;
  FTitulo.Properties.OnChange := CambiarTitulo;
  FLista.OnClick := ElegirDetalle;
  if Length(FDetalles) > 0 then
    FActual := 0;
  Mostrar;
end;

procedure TEditorDetalles.CargarColumnas;
var
  oColumnas: TStringList;
  sColumna: string;
begin
  oColumnas := TStringList.Create;
  try
    if FOrigen.ItemIndex >= 0 then
      FRepo.Columnas(Tabla, FOrigen.Text, oColumnas);
    FEnlace.Properties.Items.Assign(oColumnas);
    FEnlace.ItemIndex := -1;
    FCampos.Items.Clear;
    for sColumna in oColumnas do
      FCampos.Items.Add.Text := sColumna;
  finally
    oColumnas.Free;
  end;
end;

procedure TEditorDetalles.CambiarOrigen(Sender: TObject);
var
  i: Integer;
begin
  if not FCargando then
  begin
    CargarColumnas;
    for i := 0 to FCampos.Items.Count - 1 do
      FCampos.Items[i].Checked := True;
  end;
end;

procedure TEditorDetalles.CambiarTitulo(Sender: TObject);
begin
  if (not FCargando) and (FActual >= 0) then
    FLista.Items[FActual] := FTitulo.Text;
end;

procedure TEditorDetalles.Mostrar;
var
  oElegidos: TStringList;
  oDetalle: TDetallePagina;
  bHay: Boolean;
  i: Integer;
begin
  FCargando := True;
  oElegidos := TStringList.Create;
  try
    bHay := FActual >= 0;
    oDetalle := Default(TDetallePagina);
    if bHay then
      oDetalle := FDetalles[FActual];
    FLista.ItemIndex := FActual;
    FTitulo.Text := oDetalle.Titulo;
    FOrigen.ItemIndex := FOrigen.Properties.Items.IndexOf(oDetalle.Origen);
    CargarColumnas;
    FEnlace.ItemIndex := FEnlace.Properties.Items.IndexOf(oDetalle.Enlace);
    FClave.ItemIndex := FClave.Properties.Items.IndexOf(oDetalle.Clave);
    oElegidos.CommaText := oDetalle.Campos;
    // Sin lista guardada se muestran todas las columnas.
    for i := 0 to FCampos.Items.Count - 1 do
      FCampos.Items[i].Checked := (oElegidos.Count = 0) or
        (oElegidos.IndexOf(FCampos.Items[i].Text) >= 0);
    FTitulo.Enabled := bHay;
    FOrigen.Enabled := bHay;
    FEnlace.Enabled := bHay;
    FClave.Enabled := bHay;
    FCampos.Enabled := bHay;
    FQuitar.Enabled := bHay;
  finally
    oElegidos.Free;
    FCargando := False;
  end;
end;

procedure TEditorDetalles.Recoger;
var
  oElegidos: TStringList;
  i: Integer;
begin
  if FActual >= 0 then
  begin
    oElegidos := TStringList.Create;
    try
      for i := 0 to FCampos.Items.Count - 1 do
        if FCampos.Items[i].Checked then
          oElegidos.Add(FCampos.Items[i].Text);
      FDetalles[FActual].Titulo := Trim(FTitulo.Text);
      FDetalles[FActual].Origen := FOrigen.Text;
      FDetalles[FActual].Enlace := FEnlace.Text;
      FDetalles[FActual].Clave := FClave.Text;
      FDetalles[FActual].Campos := '';
      if oElegidos.Count < FCampos.Items.Count then
        FDetalles[FActual].Campos := oElegidos.CommaText;
    finally
      oElegidos.Free;
    end;
  end;
end;

procedure TEditorDetalles.ElegirDetalle(Sender: TObject);
begin
  if (not FCargando) and (FLista.ItemIndex <> FActual) then
  begin
    Recoger;
    FActual := FLista.ItemIndex;
    Mostrar;
  end;
end;

procedure TEditorDetalles.Anadir(Sender: TObject);
var
  oDetalle: TDetallePagina;
begin
  Recoger;
  oDetalle := Default(TDetallePagina);
  oDetalle.Titulo := Format(TextoConsultoria('Detalle %d'),
    [Length(FDetalles) + 1]);
  // Lo habitual es enlazar con el primer campo: la clave del registro.
  if FClave.Properties.Items.Count > 0 then
    oDetalle.Clave := FClave.Properties.Items[0];
  FDetalles := FDetalles + [oDetalle];
  FLista.Items.Add(oDetalle.Titulo);
  FActual := High(FDetalles);
  Mostrar;
  FOrigen.SetFocus;
end;

procedure TEditorDetalles.Quitar(Sender: TObject);
begin
  if FActual >= 0 then
  begin
    Delete(FDetalles, FActual, 1);
    FLista.Items.Delete(FActual);
    if FActual > High(FDetalles) then
      FActual := High(FDetalles);
    Mostrar;
  end;
end;

procedure TEditorDetalles.Aceptar(Sender: TObject);
var
  i, iIncompleto: Integer;
begin
  Recoger;
  iIncompleto := -1;
  for i := High(FDetalles) downto 0 do
    if (FDetalles[i].Titulo = '') or (FDetalles[i].Origen = '') or
       (FDetalles[i].Enlace = '') or (FDetalles[i].Clave = '') then
      iIncompleto := i;
  if iIncompleto < 0 then
    FVentana.ModalResult := mrOk
  else
  begin
    FActual := iIncompleto;
    Mostrar;
    ShowMessage_fza(TextoConsultoria(
      'Indique el título, la tabla de las líneas y los dos campos del ' +
      'enlace.'));
  end;
end;

function EditarDetallesPagina(AOwner: TComponent; ARepo: TRepositorioPaginas;
  const AOrigen: string; var ADetalles: TArray<TDetallePagina>): Boolean;
var
  oVentana: TfrmBase;
  oEditor: TEditorDetalles;
begin
  oVentana := TfrmBase.Create(AOwner);
  try
    oVentana.Caption := Format(TextoConsultoria('Detalles de %s'), [AOrigen]);
    oVentana.BorderStyle := bsDialog;
    oVentana.Position := poScreenCenter;
    oEditor := TEditorDetalles.Crear(oVentana, ARepo, AOrigen, ADetalles);
    Result := oVentana.ShowModal = mrOk;
    if Result then
      ADetalles := oEditor.Detalles;
  finally
    oVentana.Free;
  end;
end;

end.
