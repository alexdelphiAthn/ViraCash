{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoModalAddBlockInventario                                  }
{    Tipo:       Formulario (Modal)                                            }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Modal de carga masiva de SKUs en un inventario.                           }
{    Hereda de AddBlockBase y aplica filtros propios de inventario.            }
{******************************************************************************}
unit inMtoModalAddBlockInventario;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ExtCtrls,
  Vcl.StdCtrls,
  cxGraphics, cxControls, cxLookAndFeels, cxClasses, cxContainer, cxEdit,
  cxLabel, cxButtons, cxTextEdit, cxCheckBox, cxRadioGroup,
  cxGridLevel, cxGridCustomView, cxGridCustomTableView,
  cxGridTableView, cxGridDBTableView, cxGrid,
  inMtoModalAddBlockBase, cxLookAndFeelPainters, Vcl.Menus, cxFilter,
  cxCustomData, cxStyles, dxScrollbarAnnotations, cxTL, cxMaskEdit, cxDBData,
  cxCurrencyEdit, Vcl.ComCtrls, dxCore, cxDateUtils, JvComponentBase,
  JvEnterTab, cxLocalization, cxSplitter, cxSpinEdit, cxDropDownEdit,
  cxCalendar, cxCustomListBox, cxCheckListBox, cxGroupBox, cxInplaceContainer,
  cxDBTL, cxTLData, cxPC,
  inLibCargaMasivaArticulosPersistenciaIntf;

type
  TAddBlockInventarioResult = record
    Aceptado          : Boolean;
    NumLineas         : Integer;        // SKUs (lineas) insertadas
    NumArticulos      : Integer;        // articulos distintos cubiertos
    ArticulosCodigos  : TArray<string>;
    Empresa, Almacen, Serie, Nro: string;
    // FZ-ISSUE-306: carga de negativos con su teórico ya puesto; la
    // pantalla no propone recalcular.
    SoloNegativos     : Boolean;
  end;

  TfrmModalAddBlockInventario = class(TfrmModalAddBlockBase)
    lblInventarioInfo: TcxLabel;
    lblNotaCarga: TcxLabel;
    chkSoloNegativos: TcxCheckBox;

    // Columnas extra del preview
    colPrevSkusConStock: TcxGridDBColumn;
    colPrevPMPActual: TcxGridDBColumn;

    procedure FormCreate(Sender: TObject);
    procedure chkSoloNegativosClick(Sender: TObject);
    procedure chkSoloConStockPropertiesChange(Sender: TObject);

  protected
    FNuevo: Boolean;
    FModoIA, FFamiliaIA: string;
    FConStockIA, FNegativosIA: Boolean;
    FSeleccion: IConsultaCargaMasivaArticulos;
    FResultadoInv : TAddBlockInventarioResult;
    FEmpresa, FAlmacen, FSerie, FNro: string;
    FSoloConStockAnterior: Boolean;
    procedure ConfigurarDestino(const AEmpresa, AAlmacen, ASerie,
      ANro: string);
    procedure ActualizarNotaCarga;

    function RecogerFiltros: TFiltrosCargaMasivaArticulos; override;

    function  ValidarAntesDePrevisualizar(out AMensaje: string): Boolean;
    override;
    function ContextoCargaMasiva: TContextoCargaMasivaArticulos; override;
    function  TextoConfirmacion(ANumPendientes: Integer): string; override;
    function  TextoExito(ANumInsertados: Integer): string; override;
    function  TextoExcluirYaCargados: string; override;

    function  EjecutarInsercion(out ANumInsertados: Integer;
                                out ACodigos: TArray<string>): Boolean;
                                override;

  public
    class function Ejecutar(
      AOwner: TComponent;
      const AEmpresa, AAlmacen, ASerie,
      ANro: string): TAddBlockInventarioResult; overload;
    class function Ejecutar(
      AOwner: TComponent;
      const AEmpresa, AAlmacen, ASerie, ANro: string;
      const AServicios: TServiciosCargaMasivaArticulos):
      TAddBlockInventarioResult; overload;
    function PrepararRecuento(const AEmpresa, AAlmacen, AFamilia,
      AModo: string): Integer;
    property NegativosIA: Boolean read FNegativosIA;
    property ConStockIA: Boolean read FConStockIA;
    property Empresa: string read FEmpresa;
    property Almacen: string read FAlmacen;
    property Seleccion: IConsultaCargaMasivaArticulos read FSeleccion;
    property ResultadoInv: TAddBlockInventarioResult read FResultadoInv;
  end;

implementation

{$R *.dfm}

uses
  inLibMensajesVcl,
  inLibUser, inLibMsgArticulos, inLibPermisosIntf;

class function TfrmModalAddBlockInventario.Ejecutar(
  AOwner: TComponent;
  const AEmpresa, AAlmacen, ASerie, ANro: string): TAddBlockInventarioResult;
var
  Servicios: TServiciosCargaMasivaArticulos;
begin
  Servicios := Default(TServiciosCargaMasivaArticulos);
  Result := Ejecutar(
    AOwner, AEmpresa, AAlmacen, ASerie, ANro, Servicios);
end;

class function TfrmModalAddBlockInventario.Ejecutar(
  AOwner: TComponent;
  const AEmpresa, AAlmacen, ASerie, ANro: string;
  const AServicios: TServiciosCargaMasivaArticulos):
  TAddBlockInventarioResult;
var
  frm: TfrmModalAddBlockInventario;
begin
  frm := TfrmModalAddBlockInventario.Create(AOwner, AServicios);
  try
    frm.ConfigurarDestino(AEmpresa, AAlmacen, ASerie, ANro);
    frm.ShowModal;
    Result := frm.FResultadoInv;
  finally
    FreeAndNil(frm);
  end;
end;

procedure TfrmModalAddBlockInventario.ConfigurarDestino(
  const AEmpresa, AAlmacen, ASerie, ANro: string);
var
  I: Integer;
  Datos: TObject;
begin
  FEmpresa := AEmpresa;
  FAlmacen := AAlmacen;
  FSerie := ASerie;
  FNro := ANro;
  Inicializar;
  for I := 0 to chkLstAlmacenes.Items.Count - 1 do
  begin
    Datos := chkLstAlmacenes.Items[I].ItemObject;
    if (Datos is TStringList) and (TStringList(Datos).Count > 0) and
      (TStringList(Datos)[0] = AAlmacen) then
      chkLstAlmacenes.Items[I].Checked := True;
  end;
  lblInventarioInfo.Caption := Format(SCaptionInventarioDestino,
    [AEmpresa, AAlmacen, ASerie, ANro]);
end;

function TfrmModalAddBlockInventario.PrepararRecuento(
  const AEmpresa, AAlmacen, AFamilia, AModo: string): Integer;
var
  Nodo: TcxTreeListNode;
  I: Integer;

  procedure Buscar(AActual: TcxTreeListNode);
  var
    J: Integer;
  begin
    if SameText(VarToStr(AActual.Values[tlcolFamiliasCodigo.ItemIndex]),
      AFamilia) then
      Nodo := AActual
    else
      for J := 0 to AActual.Count - 1 do
        if not Assigned(Nodo) then
          Buscar(AActual.Items[J]);
  end;

begin
  FNuevo := True;
  FFamiliaIA := AFamilia;
  FModoIA := AModo;
  ConfigurarDestino(AEmpresa, AAlmacen, '', '');
  lblInventarioInfo.Caption := Format(
    'Inventario nuevo · empresa %s · almacén %s · sin guardar',
    [FEmpresa, FAlmacen]);
  chkSoloActivos.Checked := False;
  chkSoloNegativos.Checked := AModo = 'negativos';
  if chkSoloNegativos.Checked and chkSoloConStock.Enabled then
    chkSoloNegativosClick(nil);
  chkSoloConStock.Checked := AModo = 'con_stock';
  chkSoloNegativos.Enabled := False;
  chkSoloConStock.Enabled := False;
  ActualizarNotaCarga;
  if AFamilia <> '' then
  begin
    Nodo := nil;
    for I := 0 to tlFamilias.Count - 1 do
      if not Assigned(Nodo) then
        Buscar(tlFamilias.Items[I]);
    if not Assigned(Nodo) then
      raise EArgumentException.Create('Familia no disponible en el árbol.');
    pcFiltros.ActivePage := tsFamilias;
    chkPropagarHijos.Checked := True;
    Nodo.CheckState := cbsChecked;
    tlFamilias.FocusedNode := Nodo;
    if Length(RecogerCodigosFamiliaSeleccionados) = 0 then
      raise EArgumentException.Create('No se pudo marcar la familia.');
  end
  else
    pcFiltros.ActivePage := tsAlmacenes;
  CargarPreview(RecogerFiltros);
  if not Assigned(DatosPreview) or not DatosPreview.Active then
    raise EArgumentException.Create('No pude consultar el inventario.');
  Result := DatosPreview.RecordCount;
end;

procedure TfrmModalAddBlockInventario.FormCreate(Sender: TObject);
begin
  inherited;
  Self.Caption := STituloAnadirBloqueInventario;

  if not PuedeVerCostes(Permisos) then
  begin
    colPrevPMPActual.Visible := False;
    colPrevPMPActual.VisibleForCustomization := False;
  end;
  // En inventario el stock importa siempre — lo activamos por defecto
  chkSoloConStock.Checked := True;

  FResultadoInv.Aceptado := False;
end;

// ============================================================================
//   Overrides de la base
// ============================================================================

function TfrmModalAddBlockInventario.ValidarAntesDePrevisualizar(
  out AMensaje: string): Boolean;
begin
  Result := True;
  AMensaje := '';
  if (FEmpresa = '') or (FAlmacen = '') or
    (FNuevo and (FFamiliaIA <> '') and
      (Length(RecogerCodigosFamiliaSeleccionados) = 0)) or
    (not FNuevo and ((FSerie = '') or (FNro = ''))) then
  begin
    Result := False;
    AMensaje := SErrorDestinoInventarioAddBlock;
  end;
end;

// FZ-ISSUE-2586: la nota dice lo que va a entrar, como la pregunta final.
procedure TfrmModalAddBlockInventario.ActualizarNotaCarga;
begin
  if chkSoloNegativos.Checked then
    lblNotaCarga.Caption := SNotaCargaNegativos
  else if chkSoloConStock.Checked then
    lblNotaCarga.Caption := SNotaCargaInventarioConStock
  else
    lblNotaCarga.Caption := SNotaCargaInventarioTodos;
end;

procedure TfrmModalAddBlockInventario.chkSoloConStockPropertiesChange(
  Sender: TObject);
begin
  ActualizarNotaCarga;
end;

procedure TfrmModalAddBlockInventario.chkSoloNegativosClick(
  Sender: TObject);
begin
  if chkSoloNegativos.Checked then
  begin
    FSoloConStockAnterior := chkSoloConStock.Checked;
    chkSoloConStock.Checked := False;
    colPrevSkusConStock.Caption := SSkusNegativos;
  end
  else
  begin
    chkSoloConStock.Checked := FSoloConStockAnterior;
    colPrevSkusConStock.Caption := SSkusConStock;
  end;
  ActualizarNotaCarga;
  chkSoloConStock.Enabled := not chkSoloNegativos.Checked;
  if Assigned(DatosPreview) and DatosPreview.Active then
    DatosPreview.Close;
  lblPreviewInfo.Caption := SPreviewNegativosPendiente;
  lblStockAviso.Caption := '';
end;

function TfrmModalAddBlockInventario.RecogerFiltros:
  TFiltrosCargaMasivaArticulos;
begin
  Result := inherited RecogerFiltros;
  Result.SoloNegativos := chkSoloNegativos.Checked;
  if FNuevo then
  begin
    Result.SoloNegativos := FModoIA = 'negativos';
    Result.SoloConStock := FModoIA = 'con_stock';
    Result.CodigosAlmacen := TArray<string>.Create(FAlmacen);
  end
  else if Result.SoloNegativos then
  begin
    Result.SoloConStock := False;
    Result.CodigosAlmacen := TArray<string>.Create(FAlmacen);
  end;
end;

function TfrmModalAddBlockInventario.ContextoCargaMasiva:
  TContextoCargaMasivaArticulos;
begin
  Result.Modo := mcInventario;
  Result.EmpresaInventario := FEmpresa;
  Result.AlmacenInventario := FAlmacen;
  Result.SerieInventario := FSerie;
  Result.NumeroInventario := FNro;
end;

function TfrmModalAddBlockInventario.TextoConfirmacion(
  ANumPendientes: Integer): string;
begin
  if FNuevo and (FModoIA <> 'negativos') then
    Result := Format('¿Crear un inventario en %s/%s para el recuento ' +
      'de %d artículos? Las existencias no cambiarán hasta regularizar.',
      [FEmpresa, FAlmacen, ANumPendientes])
  else if FNuevo then
    Result := Format('¿Crear un inventario en %s/%s para %d artículos? ' +
      'Sólo se cargarán las variantes y lotes negativos, con cantidad ' +
      'física cero. El stock no cambiará hasta pulsar «Regularizar».',
      [FEmpresa, FAlmacen, ANumPendientes])
  else if chkSoloNegativos.Checked then
    Result := Format(SPreguntaConfirmarNegativos,
      [ANumPendientes, FEmpresa, FAlmacen, FSerie, FNro])
  // FZ-ISSUE-2519: con un solo artículo, en singular.
  else if (ANumPendientes = 1) and chkSoloConStock.Checked then
    Result := Format(SPreguntaConfirmarUnArticuloInventarioAddBlock,
      [FEmpresa, FAlmacen, FSerie, FNro])
  else if ANumPendientes = 1 then
    Result := Format(SPreguntaConfirmarUnArticuloInventarioAddBlockTodos,
      [FEmpresa, FAlmacen, FSerie, FNro])
  else if chkSoloConStock.Checked then
    Result := Format(SPreguntaConfirmarInventarioAddBlock,
      [ANumPendientes, FEmpresa, FAlmacen, FSerie, FNro])
  else
    // FZ-ISSUE-622: sin la casilla de stock entran todos los SKU.
    Result := Format(SPreguntaConfirmarInventarioAddBlockTodos,
      [ANumPendientes, FEmpresa, FAlmacen, FSerie, FNro]);
end;

function TfrmModalAddBlockInventario.TextoExito(
  ANumInsertados: Integer): string;
begin
  // FZ-ISSUE-2190: con stock, el inventario dice cuántas líneas entran en la
  // misma pregunta con la que ofrece calcular el teórico.
  Result := '';
  if not FNuevo and chkSoloNegativos.Checked then
    Result := Format(SInfoLineasNegativos, [ANumInsertados]);
end;

function TfrmModalAddBlockInventario.TextoExcluirYaCargados: string;
begin
  Result := SCaptionExcluirArticulosYaEnInventario;
end;

// ============================================================================
//   Insercion real
// ============================================================================

function TfrmModalAddBlockInventario.EjecutarInsercion(
  out ANumInsertados: Integer;
  out ACodigos: TArray<string>): Boolean;
var
  oParametros: TParametrosInsercionInventario;
  oResultado: TResultadoInsercionCargaMasiva;
begin
  Result := False;
  ANumInsertados := 0;
  SetLength(ACodigos, 0);
  // Para un alta sólo retenemos la selección confirmada. La ficha crea
  // la cabecera tras cerrar la modal y obtiene su numeración real.
  if FNuevo then
  begin
    FNegativosIA := FModoIA = 'negativos';
    FConStockIA := FModoIA = 'con_stock';
    Result := Assigned(DatosPreview) and
      DatosPreview.Active and (DatosPreview.RecordCount > 0);
    if Result then
      FSeleccion := ConsultaPreview;
  end
  else if Assigned(DatosPreview) and DatosPreview.Active and
     (DatosPreview.RecordCount > 0) then
  begin
    oParametros.SoloNegativos := chkSoloNegativos.Checked;
    // FZ-ISSUE-622: la previsualización ya filtra los artículos con
    // stock; la inserción debe filtrar también los SKU, o entran todos.
    oParametros.SoloConStock := chkSoloConStock.Checked and
      (not chkSoloNegativos.Checked);
    oParametros.Empresa := FEmpresa;
    oParametros.Almacen := FAlmacen;
    oParametros.Serie := FSerie;
    oParametros.Numero := FNro;
    oParametros.Usuario := IdentidadSesion.Usuario;
    try
      oResultado := InsercionesCargaMasiva.InsertarInventario(
        ConsultaPreview,
        oParametros);
      ANumInsertados := oResultado.NumeroLineas;
      ACodigos := oResultado.CodigosArticulo;
      FResultadoInv.Aceptado := True;
      FResultadoInv.NumLineas := oResultado.NumeroLineas;
      FResultadoInv.NumArticulos := oResultado.NumeroArticulos;
      FResultadoInv.ArticulosCodigos := ACodigos;
      FResultadoInv.Empresa := FEmpresa;
      FResultadoInv.Almacen := FAlmacen;
      FResultadoInv.Serie := FSerie;
      FResultadoInv.Nro := FNro;
      FResultadoInv.SoloNegativos := chkSoloNegativos.Checked;
      Result := True;
    except
      on E: Exception do
      begin
        ShowMessage_fza(SErrorInsertarLineasInventarioAddBlock + E.Message);
      end;
    end;
  end;
end;

end.
