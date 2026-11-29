{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoSelectorConsultoria                                      }
{    Tipo:       Formulario (diálogo)                                          }
{ Versión:       1.0.0                                                         }
{   Fecha:       29/11/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Diálogo del diseñador de consultoría para indicar que un campo se         }
{    elige de una lista: tabla o vista de referencia, campo que se guarda,     }
{    campo que se muestra, filtro opcional y botón de búsqueda en ventana.     }
{    Se construye en código, como el resto de diálogos del diseñador.          }
{******************************************************************************}
unit inMtoSelectorConsultoria;

interface

uses
  System.Classes, UniDataPaginasExtension;

// Edita el selector de ACampo. True si se aceptó: AQuitar indica que el
// campo deja de tener selector; si no, AReferencia trae la configuración.
function EditarSelectorCampo(AOwner: TComponent; ARepo: TRepositorioPaginas;
  const ACampo: string; var AReferencia: TReferenciaPagina;
  out AQuitar: Boolean): Boolean;

implementation

uses
  System.SysUtils, System.UITypes, Vcl.Controls, Vcl.Forms, cxButtons,
  cxCheckBox, cxDropDownEdit, cxLabel, cxTextEdit, inMtoFrmBase,
  inLibIdiomaConsultoria, inLibMensajesVcl;

const
  RESULTADO_QUITAR = mrNo;

type
  TEditorSelector = class(TComponent)
  private
    FRepo: TRepositorioPaginas;
    FVentana: TfrmBase;
    FOrigen, FClave, FTexto, FFiltro: TcxComboBox;
    FEtiqueta, FValor: TcxTextEdit;
    FBusqueda: TcxCheckBox;
    FLinea: Integer;
    function Rotulo(const ATexto: string): TcxLabel;
    function Desplegable: TcxComboBox;
    function Texto: TcxTextEdit;
    procedure CargarOrigenes;
    procedure CambiarOrigen(Sender: TObject);
    procedure Aceptar(Sender: TObject);
  public
    constructor Crear(AVentana: TfrmBase; ARepo: TRepositorioPaginas);
    procedure Mostrar(const AReferencia: TReferenciaPagina);
    procedure Recoger(var AReferencia: TReferenciaPagina);
  end;

const
  MARGEN = 14;
  ANCHO_ROTULO = 230;
  ANCHO_EDITOR = 300;
  ALTO_EDITOR = 26;
  PASO = 38;
  ANCHO_BOTON = 130;
  ALTO_BOTON = 32;

function TEditorSelector.Rotulo(const ATexto: string): TcxLabel;
begin
  Result := TcxLabel.Create(FVentana);
  Result.Parent := FVentana;
  Result.Caption := TextoConsultoria(ATexto);
  Result.Transparent := True;
  Result.Left := FVentana.ScaleValue(MARGEN);
  Result.Top := FVentana.ScaleValue(FLinea + 3);
end;

function TEditorSelector.Desplegable: TcxComboBox;
begin
  Result := TcxComboBox.Create(FVentana);
  Result.Parent := FVentana;
  Result.Properties.DropDownListStyle := lsFixedList;
  Result.SetBounds(FVentana.ScaleValue(MARGEN + ANCHO_ROTULO),
    FVentana.ScaleValue(FLinea), FVentana.ScaleValue(ANCHO_EDITOR),
    FVentana.ScaleValue(ALTO_EDITOR));
  Inc(FLinea, PASO);
end;

function TEditorSelector.Texto: TcxTextEdit;
begin
  Result := TcxTextEdit.Create(FVentana);
  Result.Parent := FVentana;
  Result.SetBounds(FVentana.ScaleValue(MARGEN + ANCHO_ROTULO),
    FVentana.ScaleValue(FLinea), FVentana.ScaleValue(ANCHO_EDITOR),
    FVentana.ScaleValue(ALTO_EDITOR));
  Inc(FLinea, PASO);
end;

constructor TEditorSelector.Crear(AVentana: TfrmBase;
  ARepo: TRepositorioPaginas);

  function Boton(const ATexto: string; AIzquierda: Integer;
    AResultado: TModalResult): TcxButton;
  begin
    Result := TcxButton.Create(FVentana);
    Result.Parent := FVentana;
    Result.Caption := TextoConsultoria(ATexto);
    Result.ModalResult := AResultado;
    Result.SetBounds(FVentana.ScaleValue(AIzquierda),
      FVentana.ScaleValue(FLinea), FVentana.ScaleValue(ANCHO_BOTON),
      FVentana.ScaleValue(ALTO_BOTON));
  end;

var
  oAceptar: TcxButton;
begin
  inherited Create(AVentana);
  FVentana := AVentana;
  FRepo := ARepo;
  FLinea := MARGEN;
  Rotulo('Tabla o vista de referencia');
  FOrigen := Desplegable;
  Rotulo('Campo que se guarda');
  FClave := Desplegable;
  Rotulo('Campo que se muestra');
  FTexto := Desplegable;
  Rotulo('Rótulo de la lista');
  FEtiqueta := Texto;
  Rotulo('Filtrar por el campo (opcional)');
  FFiltro := Desplegable;
  Rotulo('Valor del filtro');
  FValor := Texto;
  FBusqueda := TcxCheckBox.Create(FVentana);
  FBusqueda.Parent := FVentana;
  FBusqueda.Caption := TextoConsultoria('Añadir botón de búsqueda en ventana');
  FBusqueda.Transparent := True;
  FBusqueda.SetBounds(FVentana.ScaleValue(MARGEN), FVentana.ScaleValue(FLinea),
    FVentana.ScaleValue(ANCHO_ROTULO + ANCHO_EDITOR),
    FVentana.ScaleValue(ALTO_EDITOR));
  Inc(FLinea, PASO + 6);
  // Aceptar valida antes de cerrar; por eso no lleva ModalResult.
  oAceptar := Boton('Aceptar', MARGEN, mrNone);
  oAceptar.Default := True;
  oAceptar.OnClick := Aceptar;
  Boton('Quitar selector', MARGEN + ANCHO_BOTON + 8, RESULTADO_QUITAR);
  Boton('Cancelar', MARGEN + ANCHO_ROTULO + ANCHO_EDITOR - ANCHO_BOTON,
    mrCancel).Cancel := True;
  FVentana.ClientWidth := FVentana.ScaleValue(
    2 * MARGEN + ANCHO_ROTULO + ANCHO_EDITOR);
  FVentana.ClientHeight := FVentana.ScaleValue(FLinea + ALTO_BOTON + MARGEN);
  CargarOrigenes;
  FOrigen.Properties.OnChange := CambiarOrigen;
end;

procedure TEditorSelector.CargarOrigenes;
var
  oVistas: TStringList;
begin
  oVistas := TStringList.Create;
  try
    FRepo.Origenes(Tabla, FOrigen.Properties.Items);
    FRepo.Origenes(Vista, oVistas);
    FOrigen.Properties.Items.AddStrings(oVistas);
  finally
    oVistas.Free;
  end;
end;

procedure TEditorSelector.CambiarOrigen(Sender: TObject);
var
  oColumnas: TStringList;
begin
  oColumnas := TStringList.Create;
  try
    if FOrigen.ItemIndex >= 0 then
      FRepo.Columnas(Tabla, FOrigen.Text, oColumnas);
    FClave.Properties.Items.Assign(oColumnas);
    FTexto.Properties.Items.Assign(oColumnas);
    // La primera entrada, vacía, deja la lista sin filtrar.
    oColumnas.Insert(0, '');
    FFiltro.Properties.Items.Assign(oColumnas);
    FClave.ItemIndex := -1;
    FTexto.ItemIndex := -1;
    FFiltro.ItemIndex := 0;
  finally
    oColumnas.Free;
  end;
end;

procedure TEditorSelector.Mostrar(const AReferencia: TReferenciaPagina);
begin
  FOrigen.ItemIndex := FOrigen.Properties.Items.IndexOf(AReferencia.Origen);
  CambiarOrigen(nil);
  FClave.ItemIndex := FClave.Properties.Items.IndexOf(AReferencia.Clave);
  FTexto.ItemIndex := FTexto.Properties.Items.IndexOf(AReferencia.Texto);
  if AReferencia.Filtro <> '' then
    FFiltro.ItemIndex := FFiltro.Properties.Items.IndexOf(AReferencia.Filtro);
  FEtiqueta.Text := AReferencia.Etiqueta;
  FValor.Text := AReferencia.Valor;
  FBusqueda.Checked := AReferencia.Busqueda;
end;

procedure TEditorSelector.Aceptar(Sender: TObject);
begin
  if (FOrigen.ItemIndex < 0) or (FClave.ItemIndex < 0) or
     (FTexto.ItemIndex < 0) then
    ShowMessage_fza(TextoConsultoria(
      'Elija la tabla, el campo que se guarda y el campo que se muestra.'))
  else
    FVentana.ModalResult := mrOk;
end;

procedure TEditorSelector.Recoger(var AReferencia: TReferenciaPagina);
begin
  AReferencia.Origen := FOrigen.Text;
  AReferencia.Clave := FClave.Text;
  AReferencia.Texto := FTexto.Text;
  AReferencia.Filtro := FFiltro.Text;
  AReferencia.Valor := '';
  if AReferencia.Filtro <> '' then
    AReferencia.Valor := FValor.Text;
  AReferencia.Etiqueta := Trim(FEtiqueta.Text);
  if AReferencia.Etiqueta = '' then
    AReferencia.Etiqueta := AReferencia.Campo;
  AReferencia.Busqueda := FBusqueda.Checked;
  AReferencia.DeScript := False;
end;

function EditarSelectorCampo(AOwner: TComponent; ARepo: TRepositorioPaginas;
  const ACampo: string; var AReferencia: TReferenciaPagina;
  out AQuitar: Boolean): Boolean;
var
  oVentana: TfrmBase;
  oEditor: TEditorSelector;
  eResultado: TModalResult;
begin
  AQuitar := False;
  oVentana := TfrmBase.Create(AOwner);
  try
    oVentana.Caption := Format(TextoConsultoria('Selector de %s'), [ACampo]);
    oVentana.BorderStyle := bsDialog;
    oVentana.Position := poScreenCenter;
    oEditor := TEditorSelector.Crear(oVentana, ARepo);
    AReferencia.Campo := ACampo;
    oEditor.Mostrar(AReferencia);
    eResultado := oVentana.ShowModal;
    Result := (eResultado = mrOk) or (eResultado = RESULTADO_QUITAR);
    AQuitar := eResultado = RESULTADO_QUITAR;
    if eResultado = mrOk then
      oEditor.Recoger(AReferencia);
  finally
    oVentana.Free;
  end;
end;

end.
