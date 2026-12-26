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
    FResultadoInv : TAddBlockInventarioResult;
    FEmpresa, FAlmacen, FSerie, FNro: string;
    FSoloConStockAnterior: Boolean;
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
  i  : Integer;
begin
  frm := TfrmModalAddBlockInventario.Create(AOwner, AServicios);
  try
    frm.FEmpresa := AEmpresa;
    frm.FAlmacen := AAlmacen;
    frm.FSerie   := ASerie;
    frm.FNro     := ANro;
    frm.Inicializar;

    // Pre-marcar el almacen del inventario en la pestana de stock.
    // En inventario el filtro de stock se aplica SIEMPRE en el almacen
    // del propio inventario.
    for i := 0 to frm.chkLstAlmacenes.Items.Count - 1 do
      if (frm.chkLstAlmacenes.Items[i].ItemObject is TStringList) and
         (TStringList(frm.chkLstAlmacenes.Items[i].ItemObject).Count > 0) and
         (TStringList(
           frm.chkLstAlmacenes.Items[i].ItemObject)[0] = AAlmacen) then
      begin
        frm.chkLstAlmacenes.Items[i].Checked := True;
        Break;
      end;

    frm.lblInventarioInfo.Caption :=
      Format(SCaptionInventarioDestino,
             [AEmpresa, AAlmacen, ASerie, ANro]);

    frm.ShowModal;
    Result := frm.FResultadoInv;
  finally
    FreeAndNil(frm);
  end;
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
  if (FEmpresa = '') or (FAlmacen = '') or (FSerie = '') or (FNro = '') then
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
  if Result.SoloNegativos then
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
  if chkSoloNegativos.Checked then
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
  if chkSoloNegativos.Checked then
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
  if Assigned(DatosPreview) and DatosPreview.Active and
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
