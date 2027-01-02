{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoBusquedaDatos                                            }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       18/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Búsqueda avanzada de artículos y SKU por campos, talla, color, stock,     }
{    proveedor y propiedades. Reutiliza filtros y perfiles de ViraCash.        }
{******************************************************************************}
unit inMtoBusquedaDatos;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes,
  System.Diagnostics,
  System.Variants, System.UITypes, Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls,
  Vcl.Graphics, Data.DB, System.Generics.Collections, System.Math,
  cxControls, cxContainer, cxEdit, cxGroupBox, cxLabel, cxMemo, cxTextEdit,
  cxCheckBox,
  cxButtons, cxMaskEdit, cxDropDownEdit, cxButtonEdit, cxGridDBTableView,
  inMtoGenSearch, cxGraphics, cxLookAndFeels, cxLookAndFeelPainters, cxStyles,
  cxDBData, Vcl.Menus, cxBlobEdit, System.Actions,
  Vcl.ActnList, Vcl.Dialogs, dxShellDialogs, JvComponentBase, JvEnterTab,
  cxLocalization, Vcl.StdCtrls, cxRadioGroup, cxNavigator, cxDBNavigator,
  Vcl.Buttons, cxGridCustomTableView, cxGridTableView, cxGridLevel, cxClasses,
  cxGridCustomView, cxGrid, cxPC, cxLookupEdit, cxDBLookupEdit,
  cxDBLookupComboBox, inLibDocumentosTrabajo, inLibFamiliasArbol,
  inLibArticulosResolverIntf, inLibBusquedaDatosPersistenciaIntf,
  inLibLectorScanner,
  inLibFotoMiniaturaMtoVcl, inLibFotosMiniaturasGridVcl, inLibPermisosIntf;

type
  // Lo que se buscaba al abrir la ficha de un artículo, para repetirlo al
  // volver. Vive en la ventana desde la que se busca (FZ-ISSUE-2301).
  TUltimaBusquedaDatos = class(TComponent)
  public
    Pendiente: Boolean;
    Campo: Integer;
    Coincidencia: Integer;
    Estado: Integer;
    Stock: Integer;
    Limite: Integer;
    DistinguirMayusculas: Boolean;
    Valor: string;
    Familias: string;
    Proveedor: Variant;
    Temporada: string;
    Unidad: string;
  end;

  TDependenciasBusquedaDatos = record
    Repositorio: IRepositorioBusquedaDatos;
    Documentos: TRepositoriosDocumentosTrabajo;
    ResolverArticulos: IArticulosResolver;
    procedure Validar;
  end;

  TfrmMtoBusquedaDatos = class(TfrmMtoSearch)
    pnlCriterios: TPanel;
    lblCampo: TcxLabel;
    cbbCampo: TcxComboBox;
    lblValor: TcxLabel;
    edtValor: TcxButtonEdit;
    lblCoincidencia: TcxLabel;
    cbbCoincidencia: TcxComboBox;
    chkDistinguirMayusculas: TcxCheckBox;
    lblEstado: TcxLabel;
    cbbEstado: TcxComboBox;
    lblStock: TcxLabel;
    cbbStock: TcxComboBox;
    lblLimite: TcxLabel;
    cbbLimite: TcxComboBox;
    lblAyuda: TcxLabel;
    btnBuscar: TcxButton;
    btnLimpiar: TcxButton;
    lblResultados: TcxLabel;
    btnOcultar: TcxButton;
    btnPerfiles: TcxButton;
    lblFamilia: TcxLabel;
    edtFamilias: TcxButtonEdit;
    lblProveedor: TcxLabel;
    cbbProveedor: TcxLookupComboBox;
    lblTemporada: TcxLabel;
    cbbTemporada: TcxComboBox;
    pnlDatosArticulo: TcxGroupBox;
    lblProveedorArticulo: TcxLabel;
    edtProveedorArticulo: TcxTextEdit;
    lblTemporadaArticulo: TcxLabel;
    edtTemporadaArticulo: TcxTextEdit;
    lblFamiliaArticulo: TcxLabel;
    memFamiliaArticulo: TcxMemo;
    dsProveedoresBusqueda: TDataSource;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure btnBuscarClick(Sender: TObject);
    procedure btnLimpiarClick(Sender: TObject);
    procedure btnPerfilesClick(Sender: TObject);
    procedure btnOcultarClick(Sender: TObject);
    procedure pnlDatosArticuloResize(Sender: TObject);
    procedure edtValorKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure cbbCampoPropertiesChange(Sender: TObject);
    procedure cbbProveedorKeyPress(Sender: TObject; var Key: Char);
    procedure edtValorPropertiesButtonClick(Sender: TObject;
      AButtonIndex: Integer);
    procedure edtFamiliasPropertiesButtonClick(Sender: TObject;
      AButtonIndex: Integer);
    procedure cxGrdDBTabPrinColorCustomDrawCell(
      Sender: TcxCustomGridTableView; ACanvas: TcxCanvas;
      AViewInfo: TcxGridTableDataCellViewInfo; var ADone: Boolean);
  private
    FColumnasCreadas: Boolean;
    FAltoCriterios: Integer;
    FPopupGrid: TPopupMenu;
    FPopupGridOriginal: TNotifyEvent;
    FTimerPrecarga: TTimer;
    FCronometroApertura: TStopwatch;
    FBusquedaProveedor: string;
    FInstanteBusquedaProveedor: UInt64;
    FFamiliasCsv: string;
    FCodigoArticuloElegido: string;
    FFamiliasArbol: TFamiliasArbol;
    FRepositorioPersistencia: IRepositorioBusquedaDatos;
    FResultadoBusqueda: IResultadoBusquedaDatos;
    FResultadoProveedores: IResultadoBusquedaDatos;
    FRepositoriosDocumentos: TRepositoriosDocumentosTrabajo;
    FResolverArticulos: IArticulosResolver;
    FFotoLateral: TMiniaturaFotoMto;
    FFotosRejilla: TTiraMiniaturasFotosGrid;
    FRutasFamilia: TDictionary<string, string>;
    FLector: TLectorScanner;
    FBuscando: Boolean;
    FUltimaBusqueda: TUltimaBusquedaDatos;
    procedure CodigoLeido(Sender: TObject; const ACodigo: string);
    procedure BuscarTexto;
    procedure InicializarListas;
    procedure CargarFiltrosPrecarga;
    procedure CargarCombo(
      ACombo: TcxComboBox;
      const AOpciones: TOpcionesBusquedaDatos);
    procedure SeleccionarProveedorPorInicio;
    procedure AbrirSelectorFamilias;
    function RutaFamilia(const ACodigo: string): string;
    procedure ActualizarResumenFamilias;
    procedure FamiliasDblClick(Sender: TObject);
    procedure ActualizarInterfazCampo;
    procedure ActualizarColumnasColor;
    procedure CrearColumnaFotos;
    procedure ActualizarArticuloEnFoco(Sender: TcxCustomGridTableView;
      APrevFocusedRecord, AFocusedRecord: TcxCustomGridRecord;
      ANewItemRecordFocusingChanged: Boolean);
    procedure ActualizarDatosArticulo(ARegistro: TcxCustomGridRecord);
    procedure ConfigurarMenuContextual;
    procedure PopupGridPopup(Sender: TObject);
    procedure MenuAgregarDocumentoClick(Sender: TObject);
    procedure Buscar;
    function PrepararConsulta(
      out AConsulta: IConsultaBusquedaDatos): Boolean;
    function AbrirConsulta(
      const AConsulta: IConsultaBusquedaDatos): Boolean;
    procedure RecordarBusqueda;
    procedure RepetirBusqueda;
    procedure ActualizarContador;
    procedure ConfigurarColumna(const ACampo, ATitulo: string;
      AAncho: Integer; AVisible: Boolean);
    function ObtenerLimite: Integer;
    function NormalizarHexColor(const AValor: string; out AHex: string;
      out ARojo, AVerde, AAzul: Integer): Boolean;
    function ResolverColorObjetivo(const AValor: string; out AHex: string;
      out ARojo, AVerde, AAzul: Integer): Boolean;
    function ResolverLineaDocumentoTrabajo(
      out ALinea: TDocTrabajoLineaOrigen;
      out AMensaje: string): Boolean;
    function CodigoCombo(ACombo: TcxComboBox): string;
    function CodigoProveedor: string;
    procedure TimerPrecargaTimer(Sender: TObject);
    procedure ValidarDependencias;
  protected
    function PuedeAccionMto(AAccion: TAccionPermisoMto): Boolean; override;
    function DebeAjustarColumnasAutomaticamente: Boolean; override;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
  public
    procedure AvisarSinFila; override;
    function CloseQuery: Boolean; override;
    function IsShortCut(var Message: TWMKey): Boolean; override;
    constructor Create(
      AOwner: TComponent;
      const ADependencias: TDependenciasBusquedaDatos); reintroduce;
      overload;
    destructor Destroy; override;
    class procedure Ejecutar(AOwner: TComponent;
      AParentForm: TCustomForm = nil); overload;
    class procedure Ejecutar(
      AOwner: TComponent;
      const ADependencias: TDependenciasBusquedaDatos;
      AParentForm: TCustomForm = nil); overload;
    procedure CrearTablaPrincipal; override;
    procedure AplicarEtiquetas; override;
    procedure AplicarTraduccionActual; override;
    procedure ResolverArtSkuActivo(out ACodArt, ACodSku: string); override;
    /// Articulo de la fila aceptada. Se toma al cerrar, porque el
    /// formulario base suelta el conjunto de datos de la rejilla en su
    /// OnClose y despues ya no hay de donde leerlo.
    property CodigoArticuloElegido: string read FCodigoArticuloElegido;
  end;

implementation

uses
  System.Threading, inLibVentanaEspera, inLibGs1,
  inLibMensajesVcl, inLibFamiliasArbolVcl,
  inMtoModalSelFamiliasArbol,
  inLibShowMto, inLibAtributosPaleta, inLibMsgComun, inLibMsgArticulos, Uni,
  inLibDocumentosTrabajoPresentacion,
  inLibVentanaBarraTareas,
  UniDataColumnasDocumentoRepositorio,
  UniDataConfiguracionPantalla;

{$R *.dfm}

const
  // Identificador de aplicacion propio: boton separado en la barra de
  // tareas, con el icono de articulos similares.
  GRUPO_BARRA_TAREAS_BUSQUEDA = 'ViraCash.BusquedaDatos';
  ICONO_BUSQUEDA_DATOS = 'MNUARTICULOSSIMILARES';

function RotuloEjeBusqueda(AConexion: TUniConnection;
  const AEje, ADefecto: string): string;
begin
  Result := RotuloGlobalEje(AConexion, AEje, ADefecto);
  if SameText(Result, 'Color') then
    Result := SCaptionBusquedaColor
  else if SameText(Result, 'Talla') then
    Result := SCaptionBusquedaTalla;
end;

procedure TDependenciasBusquedaDatos.Validar;
begin
  ValidarDependenciaConfiguracion(
    Repositorio,
    'repositorio de búsqueda de datos');
  ValidarDependenciaConfiguracion(
    Documentos.Lecturas,
    'lecturas de documentos de trabajo');
  ValidarDependenciaConfiguracion(
    Documentos.Escritura,
    'escritura de documentos de trabajo');
  ValidarDependenciaConfiguracion(
    Documentos.Materializacion,
    'materialización de documentos de trabajo');
  ValidarDependenciaConfiguracion(
    ResolverArticulos,
    'resolución de artículos');
end;

constructor TfrmMtoBusquedaDatos.Create(
  AOwner: TComponent;
  const ADependencias: TDependenciasBusquedaDatos);
begin
  ADependencias.Validar;
  FRepositorioPersistencia := ADependencias.Repositorio;
  FRepositoriosDocumentos := ADependencias.Documentos;
  FResolverArticulos := ADependencias.ResolverArticulos;
  inherited Create(AOwner);
  ExigirFilaSeleccionada := True;
end;

destructor TfrmMtoBusquedaDatos.Destroy;
begin
  FreeAndNil(FLector);
  if Assigned(cxGrdDBTabPrin) then
    cxGrdDBTabPrin.OnFocusedRecordChanged := nil;
  FreeAndNil(FRutasFamilia);
  FreeAndNil(FFotosRejilla);
  inherited;
end;

class procedure TfrmMtoBusquedaDatos.Ejecutar(AOwner: TComponent;
  AParentForm: TCustomForm);
begin
  ValidarDependenciaConfiguracion(
    nil,
    'contexto de búsqueda de datos');
end;

// Ventana modal, como siempre: quien la llama espera el resultado y
// abre la ficha del articulo elegido. Lo unico que cambia es que tiene
// boton e icono propios en la barra de tareas.
class procedure TfrmMtoBusquedaDatos.Ejecutar(
  AOwner: TComponent;
  const ADependencias: TDependenciasBusquedaDatos;
  AParentForm: TCustomForm);
var
  frm: TfrmMtoBusquedaDatos;
  i: Integer;
  sCodigoArt: string;
  swApertura: TStopwatch;
begin
  swApertura := TStopwatch.StartNew;
  sCodigoArt := '';
  frm := TfrmMtoBusquedaDatos.Create(AOwner, ADependencias);
  try
    frm.FCronometroApertura := swApertura;
    if Assigned(AOwner) then
    begin
      for i := 0 to AOwner.ComponentCount - 1 do
        if AOwner.Components[i] is TUltimaBusquedaDatos then
          frm.FUltimaBusqueda :=
            TUltimaBusquedaDatos(AOwner.Components[i]);
      if frm.FUltimaBusqueda = nil then
        frm.FUltimaBusqueda := TUltimaBusquedaDatos.Create(AOwner);
    end;
    if Assigned(AParentForm) then
      frm.PopupParent := AParentForm;
    frm.ShowModal;
    if frm.sFicha = 'S' then
    begin
      sCodigoArt := frm.CodigoArticuloElegido;
      if sCodigoArt = '' then
        frm.RegistroLog.RegistrarAviso(
          'BusquedaDatos: aceptada sin fila de articulo.');
    end;
  finally
    FreeAndNil(frm);
  end;
  if sCodigoArt <> '' then
    ShowMto(AOwner, 'Articulos', sCodigoArt);
end;

// FZ-ISSUE-2419: F12 sin resultados cerraba la búsqueda sin decir nada.
procedure TfrmMtoBusquedaDatos.AvisarSinFila;
begin
  if not FBuscando then
  begin
    ShowMessage_fza(SAvisoBusquedaSinArticulo);
    if edtValor.CanFocus then
      edtValor.SetFocus;
  end;
end;

// TfrmMtoGen.FormClose pone a nil dsTablaG.DataSet, y ese OnClose corre
// dentro de ShowModal: quien abre esta ventana ya no puede leer la fila
// elegida al recuperar el control. Se guarda aqui, que es lo ultimo que
// se ejecuta con los datos aun en pie.
function TfrmMtoBusquedaDatos.CloseQuery: Boolean;
begin
  Result := not FBuscando and inherited CloseQuery;
  if Result and (sFicha = 'S') and
     Assigned(dsTablaG.DataSet) and
     dsTablaG.DataSet.Active and
     (not dsTablaG.DataSet.IsEmpty) then
  begin
    FCodigoArticuloElegido :=
      dsTablaG.DataSet.FieldByName('CODIGO_ART_ART').AsString;
    RecordarBusqueda;
  end;
end;

// Intro en el texto busca, como dice su ayuda y como hace un lector de
// códigos de barras. Sin esto pasa al campo siguiente (FZ-ISSUE-2302).
function TfrmMtoBusquedaDatos.IsShortCut(var Message: TWMKey): Boolean;
begin
  if (Message.CharCode = VK_RETURN) and
     (KeyDataToShiftState(Message.KeyData) = []) and
     edtValor.Focused then
  begin
    Result := True;
    BuscarTexto;
  end
  else
    Result := inherited IsShortCut(Message);
end;

procedure TfrmMtoBusquedaDatos.RecordarBusqueda;
begin
  if Assigned(FUltimaBusqueda) then
  begin
    FUltimaBusqueda.Pendiente := True;
    FUltimaBusqueda.Campo := cbbCampo.ItemIndex;
    FUltimaBusqueda.Coincidencia := cbbCoincidencia.ItemIndex;
    FUltimaBusqueda.Estado := cbbEstado.ItemIndex;
    FUltimaBusqueda.Stock := cbbStock.ItemIndex;
    FUltimaBusqueda.Limite := cbbLimite.ItemIndex;
    FUltimaBusqueda.DistinguirMayusculas :=
      chkDistinguirMayusculas.Checked;
    FUltimaBusqueda.Valor := edtValor.Text;
    FUltimaBusqueda.Familias := FFamiliasCsv;
    FUltimaBusqueda.Proveedor := cbbProveedor.EditValue;
    FUltimaBusqueda.Temporada := cbbTemporada.Text;
    FUltimaBusqueda.Unidad :=
      dsTablaG.DataSet.FieldByName('CODIGO_UNIDAD_SKU').AsString;
  end;
end;

// Al volver de la ficha, la misma lista y en el mismo artículo.
procedure TfrmMtoBusquedaDatos.RepetirBusqueda;
begin
  if Assigned(FUltimaBusqueda) and FUltimaBusqueda.Pendiente then
  begin
    FUltimaBusqueda.Pendiente := False;
    cbbCampo.ItemIndex := FUltimaBusqueda.Campo;
    ActualizarInterfazCampo;
    cbbCoincidencia.ItemIndex := FUltimaBusqueda.Coincidencia;
    cbbEstado.ItemIndex := FUltimaBusqueda.Estado;
    cbbStock.ItemIndex := FUltimaBusqueda.Stock;
    cbbLimite.ItemIndex := FUltimaBusqueda.Limite;
    chkDistinguirMayusculas.Checked :=
      FUltimaBusqueda.DistinguirMayusculas;
    edtValor.Text := FUltimaBusqueda.Valor;
    FFamiliasCsv := FUltimaBusqueda.Familias;
    ActualizarResumenFamilias;
    cbbProveedor.EditValue := FUltimaBusqueda.Proveedor;
    cbbTemporada.ItemIndex :=
      cbbTemporada.Properties.Items.IndexOf(FUltimaBusqueda.Temporada);
    Buscar;
    if Assigned(dsTablaG.DataSet) and dsTablaG.DataSet.Active and
       dsTablaG.DataSet.Locate('CODIGO_UNIDAD_SKU',
         FUltimaBusqueda.Unidad, []) and cxGrdPrincipal.CanFocus then
      cxGrdPrincipal.SetFocus;
  end;
end;

// Boton e icono propios en la barra de tareas. No se toca el
// propietario que le da la VCL: es una ventana modal y debe quedarse
// sobre la que la abre.
procedure TfrmMtoBusquedaDatos.CreateParams(var Params: TCreateParams);
begin
  inherited;
  Params.ExStyle := Params.ExStyle or WS_EX_APPWINDOW;
end;

procedure TfrmMtoBusquedaDatos.CreateWnd;
var
  hIcono: HICON;
begin
  inherited;
  AsignarGrupoBarraTareas(Handle, GRUPO_BARRA_TAREAS_BUSQUEDA);
  // Tambien en la propiedad del formulario: la VCL reenvia WM_SETICON
  // con el icono del formulario cada vez que toca el marco, y sin esto
  // la ventana volveria al icono de la aplicacion.
  if Icon.Handle = 0 then
  begin
    hIcono := IconoDesdeRecursoPng(ICONO_BUSQUEDA_DATOS + '_32');
    if hIcono <> 0 then
      Icon.Handle := hIcono;
  end;
  AsignarIconoVentanaDesdePng(Handle, ICONO_BUSQUEDA_DATOS);
end;

procedure TfrmMtoBusquedaDatos.DestroyWnd;
begin
  // La propiedad debe quitarse antes de destruir la ventana.
  QuitarGrupoBarraTareas(Handle);
  LiberarIconoVentana(Handle);
  inherited;
end;

procedure TfrmMtoBusquedaDatos.FormCreate(Sender: TObject);
begin
  // La barra común descubre la foto al inicializar el mantenimiento.
  if Assigned(FotosArticulos) then
    FFotoLateral := TMiniaturaFotoMto.Create(Self, pButtonRightBar,
      pButtonBDStat, FotosArticulos, ResolverArtSkuActivo,
      DataSourcesParaFoto, actFotoArticulo);
  inherited;
  ValidarDependencias;
  dsTablaG.DataSet := nil;
  dsProveedoresBusqueda.DataSet := nil;
  FColumnasCreadas := False;
  FAltoCriterios := pnlCriterios.Height;
  FBusquedaProveedor := '';
  FInstanteBusquedaProveedor := 0;
  FFamiliasCsv := '';
  SetLength(FFamiliasArbol, 0);
  // El OnDblClick no está en el DFM: abrir el árbol también al hacer
  // doble clic en el propio cuadro, no solo en su botón.
  edtFamilias.OnDblClick := FamiliasDblClick;
  edtFamilias.ShowHint := True;
  FRutasFamilia := TDictionary<string, string>.Create;
  ActualizarResumenFamilias;
  InicializarListas;
  pnlDatosArticuloResize(pnlDatosArticulo);
  PrepararCuadroRutaFamilia(memFamiliaArticulo, pnlDatosArticulo);
  cxGrdDBTabPrin.OnFocusedRecordChanged := ActualizarArticuloEnFoco;
  ConfigurarMenuContextual;
  FTimerPrecarga := TTimer.Create(Self);
  FTimerPrecarga.Enabled := False;
  FTimerPrecarga.Interval := 1;
  FTimerPrecarga.OnTimer := TimerPrecargaTimer;
  FLector := TLectorScanner.Create(Self);
  FLector.OnCodigoLeido := CodigoLeido;
  FLector.ObservarMensajes(cxGrdPrincipal);
end;

procedure TfrmMtoBusquedaDatos.ValidarDependencias;
var
  oDependencias: TDependenciasBusquedaDatos;
begin
  oDependencias.Repositorio := FRepositorioPersistencia;
  oDependencias.Documentos := FRepositoriosDocumentos;
  oDependencias.ResolverArticulos := FResolverArticulos;
  oDependencias.Validar;
end;

procedure TfrmMtoBusquedaDatos.ConfigurarMenuContextual;
begin
  FPopupGrid := nil;
  if cxGrdPrincipal.PopupMenu is TPopupMenu then
    FPopupGrid := TPopupMenu(cxGrdPrincipal.PopupMenu);
  if Assigned(FPopupGrid) then
  begin
    FPopupGridOriginal := FPopupGrid.OnPopup;
    FPopupGrid.OnPopup := PopupGridPopup;
  end;
end;

procedure TfrmMtoBusquedaDatos.PopupGridPopup(Sender: TObject);
var
  miAgregar: TMenuItem;
  miSeparador: TMenuItem;
  linea: TDocTrabajoLineaOrigen;
  sMensaje: string;
begin
  if Assigned(FPopupGridOriginal) then
    FPopupGridOriginal(Sender);
  if Assigned(FPopupGrid) then
  begin
    miAgregar := TMenuItem.Create(FPopupGrid);
    miAgregar.Caption := SCaptionAnadirDocumentoTrabajo;
    miAgregar.Enabled := ResolverLineaDocumentoTrabajo(linea, sMensaje);
    miAgregar.OnClick := MenuAgregarDocumentoClick;
    FPopupGrid.Items.Insert(0, miAgregar);
    miSeparador := TMenuItem.Create(FPopupGrid);
    miSeparador.Caption := '-';
    FPopupGrid.Items.Insert(1, miSeparador);
  end;
end;

procedure TfrmMtoBusquedaDatos.MenuAgregarDocumentoClick(Sender: TObject);
var
  linea: TDocTrabajoLineaOrigen;
  sMensaje: string;
begin
  if ResolverLineaDocumentoTrabajo(linea, sMensaje) then
  begin
    try
      AgregarUnidadADocumentoTrabajo(Self, ConexionPrincipal,
        FRepositoriosDocumentos,
        CrearInteraccionDocumentosTrabajoVcl,
        BusquedaVisual, ContextoSesion, ParametrosCaja, linea,
        FResolverArticulos);
    except
      on E: Exception do
      begin
        MessageDlg_fza(E.Message, mtError, [mbOK], 0);
      end;
    end;
  end
  else
  begin
    MessageDlg_fza(sMensaje, mtInformation, [mbOK], 0);
  end;
end;

procedure TfrmMtoBusquedaDatos.FormShow(Sender: TObject);
begin
  inherited;
  // Antes de ejecutar la búsqueda no hay una consulta ni tabla activa.
  lblTablaOrigen.Caption := '';
  lblEditMode.Caption := SCaptionEstadoInactivo;
  dsTablaGStateChange(dsTablaG);
  lblResultados.Caption := SCaptionSeleccioneFiltrosBuscar;
  FTimerPrecarga.Enabled := True;
end;

procedure TfrmMtoBusquedaDatos.TimerPrecargaTimer(Sender: TObject);
var
  sw: TStopwatch;
begin
  FTimerPrecarga.Enabled := False;
  Update;
  RegistroLog.RegistrarRendimiento('BusquedaDatos.Abrir',
    'formulario visible sin consultar artículos',
    FCronometroApertura.ElapsedMilliseconds);
  sw := TStopwatch.StartNew;
  CargarFiltrosPrecarga;
  RegistroLog.RegistrarRendimiento('BusquedaDatos.Precarga',
    'catálogos de familia, proveedor y temporada',
    sw.ElapsedMilliseconds);
  if edtValor.CanFocus then
    edtValor.SetFocus;
  RepetirBusqueda;
end;

procedure TfrmMtoBusquedaDatos.InicializarListas;
begin
  cbbCampo.Properties.Items.Clear;
  cbbCampo.Properties.Items.Add(SCaptionBusquedaTodosCampos);
  cbbCampo.Properties.Items.Add(SCaptionBusquedaCodigoArticulo);
  cbbCampo.Properties.Items.Add(SCaptionBusquedaSku);
  cbbCampo.Properties.Items.Add(SCaptionBusquedaDescripcion);
  // FZ-ISSUE-439: el nombre que dan a cada eje las variaciones activas.
  cbbCampo.Properties.Items.Add(
    RotuloEjeBusqueda(ConexionPrincipal, 'P', SCaptionBusquedaTalla));
  cbbCampo.Properties.Items.Add(
    RotuloEjeBusqueda(ConexionPrincipal, 'F', SCaptionBusquedaColor));
  cbbCampo.Properties.Items.Add(SCaptionBusquedaCodigoBarras);
  cbbCampo.Properties.Items.Add(SCaptionBusquedaFamilia);
  cbbCampo.Properties.Items.Add(SCaptionBusquedaProveedor);
  cbbCampo.Properties.Items.Add(SCaptionBusquedaReferenciaProveedor);
  cbbCampo.Properties.Items.Add(SCaptionBusquedaTemporada);
  cbbCampo.Properties.Items.Add(SCaptionBusquedaAlmacen);
  cbbCampo.Properties.Items.Add(SCaptionBusquedaAtributosPropiedades);
  cbbCampo.Properties.Items.Add(SCaptionBusquedaColorBasico);
  cbbCampo.Properties.Items.Add(SCaptionBusquedaProximidadPaleta);
  cbbCampo.ItemIndex := CAMPO_TALLA;
  cbbCoincidencia.Properties.Items.Clear;
  cbbCoincidencia.Properties.Items.Add(SCaptionBusquedaContiene);
  cbbCoincidencia.Properties.Items.Add(SCaptionBusquedaEmpieza);
  cbbCoincidencia.Properties.Items.Add(SCaptionBusquedaIgual);
  cbbCoincidencia.Properties.Items.Add(SCaptionBusquedaTermina);
  cbbCoincidencia.Properties.Items.Add(SCaptionBusquedaNoContiene);
  cbbCoincidencia.ItemIndex := 0;
  cbbEstado.Properties.Items.Clear;
  cbbEstado.Properties.Items.Add(SCaptionBusquedaSoloActivos);
  cbbEstado.Properties.Items.Add(SCaptionBusquedaTodos);
  cbbEstado.Properties.Items.Add(SCaptionBusquedaSoloInactivos);
  cbbEstado.ItemIndex := 0;
  cbbStock.Properties.Items.Clear;
  cbbStock.Properties.Items.Add(SCaptionBusquedaCualquierStock);
  cbbStock.Properties.Items.Add(SCaptionBusquedaConExistencias);
  cbbStock.Properties.Items.Add(SCaptionBusquedaSinExistencias);
  cbbStock.ItemIndex := 1;
  cbbLimite.Properties.Items.Clear;
  cbbLimite.Properties.Items.Add('500');
  cbbLimite.Properties.Items.Add('2.000');
  cbbLimite.Properties.Items.Add('5.000');
  cbbLimite.ItemIndex := 0;
  ActualizarInterfazCampo;
end;

procedure TfrmMtoBusquedaDatos.CargarFiltrosPrecarga;
begin
  FFamiliasArbol := FRepositorioPersistencia.ListarFamiliasArbol;
  ActualizarResumenFamilias;
  dsProveedoresBusqueda.DataSet := nil;
  FResultadoProveedores :=
    FRepositorioPersistencia.ConsultarProveedores;
  dsProveedoresBusqueda.DataSet := FResultadoProveedores.DataSet;
  cbbProveedor.EditValue := Null;
  CargarCombo(
    cbbTemporada,
    FRepositorioPersistencia.ListarTemporadas);
end;

procedure TfrmMtoBusquedaDatos.CargarCombo(
  ACombo: TcxComboBox;
  const AOpciones: TOpcionesBusquedaDatos);
var
  oOpcion: TOpcionBusquedaDatos;
  sCodigo: string;
  sNombre: string;
begin
  ACombo.Properties.Items.BeginUpdate;
  try
    ACombo.Properties.Items.Clear;
    ACombo.Properties.Items.Add(SCaptionBusquedaTodosOpcionales);
    for oOpcion in AOpciones do
    begin
      sCodigo := oOpcion.Codigo;
      sNombre := oOpcion.Nombre;
      if (sNombre <> '') and (sNombre <> sCodigo) then
        ACombo.Properties.Items.Add(sCodigo + ' - ' + sNombre)
      else
        ACombo.Properties.Items.Add(sCodigo);
    end;
  finally
    ACombo.Properties.Items.EndUpdate;
  end;
  ACombo.ItemIndex := 0;
end;

procedure TfrmMtoBusquedaDatos.btnBuscarClick(Sender: TObject);
begin
  Buscar;
end;

procedure TfrmMtoBusquedaDatos.btnLimpiarClick(Sender: TObject);
begin
  edtValor.Clear;
  cbbCampo.ItemIndex := CAMPO_TALLA;
  ActualizarInterfazCampo;
  cbbCoincidencia.ItemIndex := 0;
  cbbEstado.ItemIndex := 0;
  cbbStock.ItemIndex := 1;
  cbbLimite.ItemIndex := 0;
  FFamiliasCsv := '';
  ActualizarResumenFamilias;
  cbbProveedor.EditValue := Null;
  FBusquedaProveedor := '';
  FInstanteBusquedaProveedor := 0;
  cbbTemporada.ItemIndex := 0;
  chkDistinguirMayusculas.Checked := False;
  edtBusqGlobal.Clear;
  cxGrdDBTabPrin.DataController.Filter.Clear;
  if Assigned(dsTablaG.DataSet) then
  begin
    dsTablaG.DataSet.Close;
  end;
  ActualizarDatosArticulo(nil);
  lblResultados.Caption := SCaptionSeleccioneFiltrosBuscar;
end;

procedure TfrmMtoBusquedaDatos.cbbCampoPropertiesChange(Sender: TObject);
begin
  ActualizarInterfazCampo;
end;

procedure TfrmMtoBusquedaDatos.cbbProveedorKeyPress(Sender: TObject;
  var Key: Char);
const
  INTERVALO_BUSQUEDA_MS = 1500;
var
  iInstanteActual: UInt64;
begin
  if Key = #8 then
  begin
    if FBusquedaProveedor <> '' then
      Delete(FBusquedaProveedor, Length(FBusquedaProveedor), 1);
    SeleccionarProveedorPorInicio;
    Key := #0;
  end
  else if Key >= #32 then
  begin
    iInstanteActual := GetTickCount64;
    if (iInstanteActual - FInstanteBusquedaProveedor) >
       INTERVALO_BUSQUEDA_MS then
      FBusquedaProveedor := '';
    FBusquedaProveedor := FBusquedaProveedor + Key;
    FInstanteBusquedaProveedor := iInstanteActual;
    SeleccionarProveedorPorInicio;
    Key := #0;
  end;
end;

procedure TfrmMtoBusquedaDatos.SeleccionarProveedorPorInicio;
var
  oProveedores: TDataSet;
  sBusqueda: string;
  sCodigo: string;
  sCodigoEncontrado: string;
  sNombre: string;
begin
  oProveedores := dsProveedoresBusqueda.DataSet;
  sBusqueda := FBusquedaProveedor;
  sCodigoEncontrado := '';
  if sBusqueda = '' then
    cbbProveedor.EditValue := Null
  else if Assigned(oProveedores) and oProveedores.Active then
  begin
    oProveedores.First;
    while (not oProveedores.Eof) and
          (sCodigoEncontrado = '') do
    begin
      sCodigo := Trim(oProveedores.FieldByName(
                                           'CODIGO_PRV_PRV').AsString);
      sNombre := Trim(oProveedores.FieldByName(
                                      'NOMBRE_MOSTRADO_PRV').AsString);
      if SameText(Copy(sCodigo, 1, Length(sBusqueda)), sBusqueda) or
         SameText(Copy(sNombre, 1, Length(sBusqueda)), sBusqueda) then
        sCodigoEncontrado := sCodigo;
      oProveedores.Next;
    end;
    if sCodigoEncontrado <> '' then
    begin
      cbbProveedor.EditValue := sCodigoEncontrado;
      if not cbbProveedor.DroppedDown then
        cbbProveedor.DroppedDown := True;
    end;
  end;
end;

procedure TfrmMtoBusquedaDatos.ActualizarInterfazCampo;
var
  bColorPaleta: Boolean;
  bProximidad: Boolean;
begin
  bColorPaleta := cbbCampo.ItemIndex in
    [CAMPO_COLOR_BASICO, CAMPO_PROXIMIDAD_COLOR];
  bProximidad := cbbCampo.ItemIndex = CAMPO_PROXIMIDAD_COLOR;
  edtValor.Properties.Buttons[0].Visible := bColorPaleta;
  cbbCoincidencia.Enabled := not bProximidad;
  chkDistinguirMayusculas.Enabled := not bProximidad;
  if bProximidad then
  begin
    lblValor.Caption := SCaptionColorObjetivo;
    edtValor.Properties.Nullstring :=
      STextoCodigoNombreHexOBotonParaElegirComun;
  end
  else if cbbCampo.ItemIndex = CAMPO_COLOR_BASICO then
  begin
    lblValor.Caption := SCaptionColorBasico;
    edtValor.Properties.Nullstring :=
      STextoCodigoNombreOHexDelColorBasicoComun;
  end
  else
  begin
    lblValor.Caption := SCaptionTextoABuscar;
    edtValor.Properties.Nullstring :=
      STextoIntroduzcaElValorYPulseEntrarComun;
  end;
end;

procedure TfrmMtoBusquedaDatos.edtValorPropertiesButtonClick(
  Sender: TObject; AButtonIndex: Integer);
var
  aColores: TCadenasBusquedaDatos;
  sColor: string;
  pPopup: TPoint;
begin
  aColores := FRepositorioPersistencia.ListarColoresPaleta;
  pPopup.X := 0;
  pPopup.Y := edtValor.Height;
  pPopup := edtValor.ClientToScreen(pPopup);
  if SeleccionarAvConPaleta(
    ConexionPrincipal,
    'CO',
    aColores,
    edtValor.Text,
    sColor,
    pPopup.X,
    pPopup.Y,
    edtValor.Width) then
  begin
    edtValor.Text := sColor;
  end;
end;

// Filtrar por familias abre el mismo árbol jerárquico que los filtros
// de los informes: marcar una familia incluye sus subfamilias y se pueden
// marcar varias. Sin marcar nada = todas.
procedure TfrmMtoBusquedaDatos.AbrirSelectorFamilias;
begin
  if Length(FFamiliasArbol) = 0 then
    FFamiliasArbol := FRepositorioPersistencia.ListarFamiliasArbol;
  if SeleccionarFamiliasArbol(Self, FFamiliasArbol, FFamiliasCsv) then
    ActualizarResumenFamilias;
end;

procedure TfrmMtoBusquedaDatos.edtFamiliasPropertiesButtonClick(
  Sender: TObject; AButtonIndex: Integer);
begin
  AbrirSelectorFamilias;
end;

procedure TfrmMtoBusquedaDatos.FamiliasDblClick(Sender: TObject);
begin
  AbrirSelectorFamilias;
end;

function TfrmMtoBusquedaDatos.RutaFamilia(const ACodigo: string): string;
begin
  Result := '';
  if (ACodigo <> '') and not FRutasFamilia.TryGetValue(ACodigo, Result) then
  begin
    Result := FRepositorioPersistencia.LeerRutaFamilia(ACodigo);
    FRutasFamilia.Add(ACodigo, Result);
  end;
end;

// La selección múltiple mantiene el resumen y sus códigos en la pista.
procedure TfrmMtoBusquedaDatos.ActualizarResumenFamilias;
var
  aCodigos: TArray<string>;
  sTexto: string;
begin
  aCodigos := CodigosFamiliaDesdeCsv(FFamiliasCsv);
  if Length(aCodigos) = 0 then
  begin
    sTexto := SCaptionTodasLasFamilias;
    edtFamilias.Hint := SHintElegirFamiliasArbol;
  end
  else
  begin
    edtFamilias.Hint := FFamiliasCsv;
    if Length(aCodigos) > 1 then
    begin
      sTexto := Format(
        SCaptionVariasFamiliasElegidas,
        [Length(aCodigos)]);
    end
    else
    begin
      sTexto := RutaFamilia(aCodigos[0]);
      if sTexto = '' then
        sTexto := aCodigos[0];
      edtFamilias.Hint := sTexto;
    end;
  end;
  edtFamilias.Text := sTexto;
end;

procedure TfrmMtoBusquedaDatos.btnPerfilesClick(Sender: TObject);
begin
  sbFiltros.Click;
end;

procedure TfrmMtoBusquedaDatos.btnOcultarClick(Sender: TObject);
var
  i: Integer;
  bMostrar: Boolean;
begin
  bMostrar := pnlCriterios.Height < FAltoCriterios;
  for i := 0 to pnlCriterios.ControlCount - 1 do
  begin
    if pnlCriterios.Controls[i] <> btnOcultar then
      pnlCriterios.Controls[i].Visible := bMostrar;
  end;
  if bMostrar then
  begin
    pnlCriterios.Height := FAltoCriterios;
    btnOcultar.Caption := SCaptionOcultarCriterios;
  end
  else
  begin
    pnlCriterios.Height := 30;
    btnOcultar.Caption := SCaptionMostrarCriterios;
  end;
end;

procedure TfrmMtoBusquedaDatos.edtValorKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_RETURN) and (Shift = []) then
  begin
    Key := 0;
    BuscarTexto;
  end;
end;

// Intro sin prefijo conserva la búsqueda libre. Con el criterio inicial
// de talla un GTIN completo identifica el código de barras.
procedure TfrmMtoBusquedaDatos.BuscarTexto;
begin
  if (cbbCampo.ItemIndex in [CAMPO_TALLA, CAMPO_TODOS,
     CAMPO_CODIGO_BARRAS]) and EsGtinValido(Trim(edtValor.Text)) then
  begin
    FLector.EncolarCodigo(edtValor.Text);
    edtValor.SelectAll;
  end
  else if not FBuscando then
  begin
    Buscar;
    edtValor.SelectAll;
  end;
end;

procedure TfrmMtoBusquedaDatos.CodigoLeido(Sender: TObject;
  const ACodigo: string);
const
  COINCIDENCIA_IGUAL = 2;
begin
  // Una etiqueta temprana sustituye la búsqueda pendiente de la ficha.
  if Assigned(FUltimaBusqueda) then
    FUltimaBusqueda.Pendiente := False;
  cbbCampo.ItemIndex := CAMPO_CODIGO_BARRAS;
  cbbCoincidencia.ItemIndex := COINCIDENCIA_IGUAL;
  edtValor.Text := ACodigo;
  edtValor.SelectAll;
  Buscar;
end;

procedure TfrmMtoBusquedaDatos.Buscar;
var
  swTotal: TStopwatch;
  swTramo: TStopwatch;
  bConsultaPreparada: Boolean;
  oConsulta: IConsultaBusquedaDatos;
  msPreparar: Int64;
  msConsulta: Int64;
  msColumnas: Int64;
  msInterfaz: Int64;
begin
  swTotal := TStopwatch.StartNew;
  msConsulta := 0;
  msColumnas := 0;
  msInterfaz := 0;
  Screen.Cursor := crHourGlass;
  try
    swTramo := TStopwatch.StartNew;
    bConsultaPreparada := PrepararConsulta(oConsulta);
    msPreparar := swTramo.ElapsedMilliseconds;
    if bConsultaPreparada then
    begin
      swTramo := TStopwatch.StartNew;
      bConsultaPreparada := AbrirConsulta(oConsulta);
      msConsulta := swTramo.ElapsedMilliseconds;
    end;
    if bConsultaPreparada then
    begin
      FResultadoBusqueda := oConsulta;
      dsTablaG.DataSet := FResultadoBusqueda.DataSet;
      if not FColumnasCreadas then
      begin
        swTramo := TStopwatch.StartNew;
        ProcesarPerfiles;
        msColumnas := swTramo.ElapsedMilliseconds;
        FColumnasCreadas := True;
      end;
      swTramo := TStopwatch.StartNew;
      ActualizarColumnasColor;
      ActualizarContador;
      ActualizarDatosArticulo(cxGrdDBTabPrin.Controller.FocusedRecord);
      msInterfaz := swTramo.ElapsedMilliseconds;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  if bConsultaPreparada then
  begin
    RegistroLog.RegistrarRendimiento('BusquedaDatos.Buscar',
      Format('campo=%d filas=%d preparar=%d consulta=%d columnas=%d ' +
             'interfaz=%d',
             [cbbCampo.ItemIndex, dsTablaG.DataSet.RecordCount,
              msPreparar, msConsulta, msColumnas, msInterfaz]),
      swTotal.ElapsedMilliseconds);
  end;
end;

// Fuera del hilo de la pantalla, con aviso y Cancelar si tarda
// (FZ-ISSUE-2299). False si se cancela.
function TfrmMtoBusquedaDatos.AbrirConsulta(
  const AConsulta: IConsultaBusquedaDatos): Boolean;
const
  ESPERA_SIN_AVISO_MS = 400;
var
  bAviso: Boolean;
  oTarea: ITask;
  oVentana: IVentanaEspera;
  sError: string;
  sw: TStopwatch;
begin
  sError := '';
  bAviso := False;
  oVentana := CrearVentanaProcesoSegundoPlano(
    BoundsRect, CurrentPPI, Caption);
  sw := TStopwatch.StartNew;
  // La consulta atiende mensajes del hilo de UI mientras espera.
  // Entregar las lecturas en orden al terminar la búsqueda en curso.
  FLector.PausarEntrega;
  FBuscando := True;
  try
    oTarea := TTask.Run(
      procedure
      begin
        try
          AConsulta.Abrir;
        except
          on E: Exception do
            sError := E.Message;
        end;
      end);
    EsperarTareaAtendiendoMensajes(oTarea,
      procedure
      begin
        if not bAviso and (sw.ElapsedMilliseconds > ESPERA_SIN_AVISO_MS) then
        begin
          bAviso := True;
          oVentana.Mostrar(SCaptionBuscandoArticulos);
          oVentana.PermitirCancelar(True);
        end;
        if bAviso and oVentana.Cancelado then
          AConsulta.Cancelar;
      end);
    Result := not (bAviso and oVentana.Cancelado);
  finally
    FBuscando := False;
    FLector.ReanudarEntrega;
    if bAviso then
      oVentana.Ocultar;
  end;
  if not Result then
    lblResultados.Caption := SCaptionBusquedaArticulosCancelada
  else if sError <> '' then
  begin
    RegistroLog.RegistrarError('BusquedaDatos.Buscar: ' + sError);
    raise Exception.Create(sError);
  end;
end;

function TfrmMtoBusquedaDatos.PuedeAccionMto(
  AAccion: TAccionPermisoMto): Boolean;
begin
  // Ctrl+E solo consulta. Los atajos del mantenimiento siguen activos
  // incluso con el navegador oculto y el foco en el botón Buscar.
  Result := not (AAccion in [apmInsertar, apmModificar, apmBorrar]) and
    inherited PuedeAccionMto(AAccion);
end;

function TfrmMtoBusquedaDatos.DebeAjustarColumnasAutomaticamente: Boolean;
begin
  Result := False;
end;

function TfrmMtoBusquedaDatos.PrepararConsulta(
  out AConsulta: IConsultaBusquedaDatos): Boolean;
var
  oCriterios: TCriteriosBusquedaDatos;
  sHexObjetivo: string;
  iRojo: Integer;
  iVerde: Integer;
  iAzul: Integer;
  bProximidad: Boolean;
begin
  Result := True;
  iRojo := 0;
  iVerde := 0;
  iAzul := 0;
  bProximidad := cbbCampo.ItemIndex = CAMPO_PROXIMIDAD_COLOR;
  if bProximidad then
  begin
    Result := ResolverColorObjetivo(
      Trim(edtValor.Text),
      sHexObjetivo,
      iRojo,
                                    iVerde, iAzul);
    if not Result then
    begin
      MessageDlg_fza(SErrorColorPaletaBusquedaInvalido,
        mtWarning, [mbOK], 0);
    end;
  end;
  if Result then
  begin
    if bProximidad then
    begin
      edtValor.Text := sHexObjetivo;
    end;
    oCriterios := Default(TCriteriosBusquedaDatos);
    oCriterios.Campo := cbbCampo.ItemIndex;
    oCriterios.Coincidencia := cbbCoincidencia.ItemIndex;
    oCriterios.Estado := cbbEstado.ItemIndex;
    oCriterios.Stock := cbbStock.ItemIndex;
    oCriterios.Limite := ObtenerLimite;
    oCriterios.DistinguirMayusculas :=
      chkDistinguirMayusculas.Checked;
    oCriterios.Valor := Trim(edtValor.Text);
    oCriterios.Familias := FFamiliasCsv;
    oCriterios.Proveedor := CodigoProveedor;
    oCriterios.Temporada := CodigoCombo(cbbTemporada);
    oCriterios.Almacen := UbicacionSesion.Almacen;
    oCriterios.Rojo := iRojo;
    oCriterios.Verde := iVerde;
    oCriterios.Azul := iAzul;
    dsTablaG.DataSet := nil;
    ActualizarDatosArticulo(nil);
    FRutasFamilia.Clear;
    if Assigned(FFotosRejilla) then
      FFotosRejilla.Limpiar;
    AConsulta := FRepositorioPersistencia.PrepararBusqueda(oCriterios);
  end;
end;

function TfrmMtoBusquedaDatos.NormalizarHexColor(const AValor: string;
  out AHex: string; out ARojo, AVerde, AAzul: Integer): Boolean;
var
  sHex: string;
  cColor: TColor;
begin
  sHex := Trim(AValor);
  if (sHex <> '') and (sHex[1] <> '#') then
    sHex := '#' + sHex;
  cColor := inLibAtributosPaleta.HexToColor(sHex);
  Result := cColor <> clNone;
  if Result then
  begin
    cColor := ColorToRGB(cColor);
    ARojo := GetRValue(cColor);
    AVerde := GetGValue(cColor);
    AAzul := GetBValue(cColor);
    AHex := Format('#%.2X%.2X%.2X', [ARojo, AVerde, AAzul]);
  end;
end;

function TfrmMtoBusquedaDatos.ResolverColorObjetivo(
  const AValor: string; out AHex: string;
  out ARojo, AVerde, AAzul: Integer): Boolean;
var
  sHexEncontrado: string;
begin
  Result := NormalizarHexColor(AValor, AHex, ARojo, AVerde, AAzul);
  if (not Result) and (Trim(AValor) <> '') then
  begin
    sHexEncontrado :=
      FRepositorioPersistencia.BuscarHexColor(AValor);
    if sHexEncontrado <> '' then
    begin
      Result := NormalizarHexColor(
        sHexEncontrado,
        AHex,
        ARojo,
        AVerde,
        AAzul);
    end;
  end;
end;

function TfrmMtoBusquedaDatos.ResolverLineaDocumentoTrabajo(
  out ALinea: TDocTrabajoLineaOrigen;
  out AMensaje: string): Boolean;
var
  ds: TDataSet;
  rec: TcxCustomGridRecord;
  sColor: string;
  sTalla: string;
begin
  Result := False;
  ALinea.Clear;
  AMensaje := '';
  ds := dsTablaG.DataSet;
  rec := cxGrdDBTabPrin.Controller.FocusedRecord;
  if (rec = nil) or (rec.RecordIndex < 0) then
  begin
    AMensaje := SErrorSeleccionarFilaSkuDocumentoTrabajo;
  end
  else if (not Assigned(ds)) or (not ds.Active) or ds.IsEmpty then
  begin
    AMensaje := SErrorSeleccionarSkuDocumentoTrabajo;
  end
  else if (ds.FindField('CODIGO_ART_ART') = nil) or
          (ds.FindField('CODIGO_UNIDAD_SKU') = nil) then
  begin
    AMensaje := SErrorIdentificarArticuloSkuDocumentoTrabajo;
  end
  else
  begin
    ALinea.CodigoArticulo :=
      ds.FieldByName('CODIGO_ART_ART').AsString;
    ALinea.CodigoSku :=
      ds.FieldByName('CODIGO_UNIDAD_SKU').AsString;
    if (Trim(ALinea.CodigoArticulo) = '') or
       (Trim(ALinea.CodigoSku) = '') then
    begin
      AMensaje := SErrorSeleccionarFilaSkuValidoDocumentoTrabajo;
    end
    else
    begin
      ALinea.CodigoAlmacen := UbicacionSesion.Almacen;
      ALinea.DescripcionArticulo :=
        ds.FieldByName('DESCRIPCION_ART').AsString;
      sColor := ds.FieldByName('ATR_CO').AsString;
      sTalla := ds.FieldByName('ATR_TAL').AsString;
      ALinea.DescripcionSku := Trim(sColor + ' ' + sTalla);
      if ALinea.DescripcionSku = '' then
        ALinea.DescripcionSku := ALinea.CodigoSku;
      ALinea.CantidadStock :=
        ds.FieldByName('CANTIDAD_STOCK_ALMACEN').AsFloat;
      ALinea.Cantidad := ALinea.CantidadStock;
      ALinea.Origen := 'CTRL_E';
      Result := True;
    end;
  end;
end;

function TfrmMtoBusquedaDatos.CodigoCombo(ACombo: TcxComboBox): string;
var
  iSeparador: Integer;
  sTexto: string;
begin
  Result := '';
  if ACombo.ItemIndex > 0 then
  begin
    sTexto := Trim(ACombo.Text);
    iSeparador := Pos(' - ', sTexto);
    if iSeparador > 0 then
      Result := Copy(sTexto, 1, iSeparador - 1)
    else
      Result := sTexto;
  end;
end;

function TfrmMtoBusquedaDatos.CodigoProveedor: string;
begin
  Result := Trim(VarToStr(cbbProveedor.EditValue));
end;

function TfrmMtoBusquedaDatos.ObtenerLimite: Integer;
begin
  case cbbLimite.ItemIndex of
    0:
      Result := 500;
    2:
      Result := 5000;
    else
      Result := 2000;
  end;
end;

procedure TfrmMtoBusquedaDatos.ActualizarContador;
var
  iFilas: Integer;
begin
  iFilas := dsTablaG.DataSet.RecordCount;
  if iFilas >= ObtenerLimite then
    lblResultados.Caption := Format(SCaptionSkuEncontradosLimite,
                                    [FormatFloat('#,##0', iFilas)])
  else
    lblResultados.Caption := Format(SCaptionSkuEncontrados,
                                    [FormatFloat('#,##0', iFilas)]);
end;

procedure TfrmMtoBusquedaDatos.CrearTablaPrincipal;
begin
  inherited;
  ConfigurarColumna('CODIGO_ART_ART', SCaptionBusquedaArticulo, 120, True);
  ConfigurarColumna('CODIGO_UNIDAD_SKU', SCaptionBusquedaSku, 190, True);
  ConfigurarColumna('DESCRIPCION_ART', SCaptionBusquedaDescripcion, 230, True);
  ConfigurarColumna('ATR_CO',
    RotuloEjeBusqueda(ConexionPrincipal, 'F', SCaptionBusquedaColor), 125, True);
  ConfigurarColumna('CODIGO_COLOR_BASICO', SCaptionBusquedaCodigoBasico, 110, False);
  ConfigurarColumna('COLOR_BASICO', SCaptionBusquedaColorBasico, 155, True);
  ConfigurarColumna('HEX_COLOR_BASICO', SCaptionBusquedaHex, 85, True);
  ConfigurarColumna('DISTANCIA_COLOR', SCaptionBusquedaDistanciaRgb, 95, False);
  ConfigurarColumna('ATR_TAL',
    RotuloEjeBusqueda(ConexionPrincipal, 'P', SCaptionBusquedaTalla), 75, True);
  ConfigurarColumna('CANTIDAD_STOCK', SCaptionBusquedaStock, 75, True);
  ConfigurarColumna('CANTIDAD_STOCK_ALMACEN', SCaptionBusquedaStockAlmacen, 95, False);
  ConfigurarColumna('ALMACENES_STOCK', SCaptionBusquedaAlmacenes, 110, True);
  ConfigurarColumna('CODIGO_BARRAS_CB', SCaptionBusquedaCodigoBarras, 135, True);
  ConfigurarColumna('CODIGO_FAM_ART', SCaptionBusquedaFamilia, 90, True);
  ConfigurarColumna('NOMBRE_FAM_FAM', SCaptionBusquedaNombreFamilia, 150, True);
  ConfigurarColumna('CODIGO_PRV_PRV', SCaptionBusquedaProveedor, 90, True);
  ConfigurarColumna('RAZON_SOCIAL_PRV', SCaptionBusquedaNombreProveedor, 180, True);
  ConfigurarColumna('REF_PROVEEDOR', SCaptionBusquedaReferenciaProveedor, 130, True);
  ConfigurarColumna('PROP_TEMPORADA', SCaptionBusquedaTemporada, 110, True);
  ConfigurarColumna('PROP_MARCA', SCaptionBusquedaMarca, 110, False);
  ConfigurarColumna('PROP_MATERIAL', SCaptionBusquedaMaterial, 120, False);
  ConfigurarColumna('PROP_GENERO', SCaptionBusquedaGenero, 90, False);
  ConfigurarColumna('ATRIBUTOS_TXT', SCaptionBusquedaAtributos, 220, False);
  ConfigurarColumna('PROPIEDADES_TXT', SCaptionBusquedaPropiedades, 260, False);
  ConfigurarColumna('ESACTIVO_ART', SCaptionBusquedaArticuloActivo, 90, False);
  ConfigurarColumna('ESACTIVO_SKU', SCaptionBusquedaSkuActivo, 80, False);
  ActualizarColumnasColor;
  CrearColumnaFotos;
end;

procedure TfrmMtoBusquedaDatos.CrearColumnaFotos;
var
  oArticulo: TcxGridDBColumn;
  oSku: TcxGridDBColumn;
begin
  if Assigned(FotosArticulos) and not Assigned(FFotosRejilla) then
  begin
    oArticulo := cxGrdDBTabPrin.GetColumnByFieldName('CODIGO_ART_ART');
    oSku := cxGrdDBTabPrin.GetColumnByFieldName('CODIGO_UNIDAD_SKU');
    if Assigned(oArticulo) and Assigned(oSku) then
    begin
      FFotosRejilla := TTiraMiniaturasFotosGrid.Create(cxGrdDBTabPrin,
        FotosArticulos, 'colBusquedaFoto', SCaptionColumnaFotos,
        function(ARegistro: TcxCustomGridRecord;
          out AClave: string): TArticulosFotoFila
        var
          sArticulo: string;
          sSku: string;
        begin
          Result := nil;
          AClave := '';
          if ARegistro.IsData then
          begin
            sArticulo := VarToStr(ARegistro.Values[oArticulo.Index]);
            sSku := VarToStr(ARegistro.Values[oSku.Index]);
            if sArticulo <> '' then
            begin
              AClave := sArticulo + '|' + sSku;
              Result := [TArticuloFotoFila.Crear(sArticulo, sSku)];
            end;
          end;
        end, nil, cLadoMiniaturaGrid, 1, True);
      FFotosRejilla.Columna.FixedKind := fkLeft;
      FFotosRejilla.Columna.Options.Moving := False;
    end;
  end;
end;

procedure TfrmMtoBusquedaDatos.ResolverArtSkuActivo(
  out ACodArt, ACodSku: string);
var
  oRegistro: TcxCustomGridRecord;
begin
  oRegistro := cxGrdDBTabPrin.Controller.FocusedRecord;
  if Assigned(oRegistro) and oRegistro.IsData then
    inherited
  else
  begin
    ACodArt := '';
    ACodSku := '';
  end;
end;

procedure TfrmMtoBusquedaDatos.ActualizarArticuloEnFoco(
  Sender: TcxCustomGridTableView;
  APrevFocusedRecord, AFocusedRecord: TcxCustomGridRecord;
  ANewItemRecordFocusingChanged: Boolean);
begin
  if Assigned(FFotoLateral) then
    FFotoLateral.Actualizar;
  ActualizarDatosArticulo(AFocusedRecord);
end;

procedure TfrmMtoBusquedaDatos.ActualizarDatosArticulo(
  ARegistro: TcxCustomGridRecord);
var
  sCodigoFamilia, sRuta: string;

  function Valor(const ACampo: string): string;
  var
    oColumna: TcxGridDBColumn;
  begin
    Result := '';
    if Assigned(ARegistro) and ARegistro.IsData then
    begin
      oColumna := cxGrdDBTabPrin.GetColumnByFieldName(ACampo);
      if Assigned(oColumna) then
        Result := VarToStr(ARegistro.Values[oColumna.Index]);
    end;
  end;

begin
  edtProveedorArticulo.Text := Valor('RAZON_SOCIAL_PRV');
  edtTemporadaArticulo.Text := Valor('PROP_TEMPORADA');
  sCodigoFamilia := Valor('CODIGO_FAM_ART');
  sRuta := RutaFamilia(sCodigoFamilia);
  if sRuta = '' then
    sRuta := Valor('NOMBRE_FAM_FAM');
  MostrarRutaFamilia(memFamiliaArticulo, sRuta);
end;

procedure TfrmMtoBusquedaDatos.pnlDatosArticuloResize(Sender: TObject);
var
  iMargen, iSeparacion, iAncho, iAltoFila: Integer;

  procedure Colocar(AEtiqueta: TcxLabel; ACampo: TcxTextEdit;
    AColumna: Integer);
  var
    iInicio, iFin: Integer;
  begin
    iInicio := iMargen + iAncho * AColumna div 2;
    iFin := iMargen + iAncho * (AColumna + 1) div 2 - iSeparacion;
    AEtiqueta.Left := iInicio;
    AEtiqueta.Top := (iAltoFila - AEtiqueta.Height) div 2;
    ACampo.Left := iInicio + AEtiqueta.Width + iSeparacion;
    ACampo.Top := (iAltoFila - ACampo.Height) div 2;
    ACampo.Width := Max(0, iFin - ACampo.Left);
  end;

begin
  if Assigned(memFamiliaArticulo) then
  begin
    iMargen := MulDiv(8, CurrentPPI, USER_DEFAULT_SCREEN_DPI);
    iSeparacion := MulDiv(6, CurrentPPI, USER_DEFAULT_SCREEN_DPI);
    iAltoFila := MulDiv(36, CurrentPPI, USER_DEFAULT_SCREEN_DPI);
    iAncho := pnlDatosArticulo.ClientWidth - iMargen;
    Colocar(lblProveedorArticulo, edtProveedorArticulo, 0);
    Colocar(lblTemporadaArticulo, edtTemporadaArticulo, 1);
    lblFamiliaArticulo.Left := iMargen;
    lblFamiliaArticulo.Top := iAltoFila + iSeparacion;
    memFamiliaArticulo.Left := iMargen + lblFamiliaArticulo.Width +
      iSeparacion;
    memFamiliaArticulo.Top := iAltoFila;
    memFamiliaArticulo.Width := Max(0, iAncho - memFamiliaArticulo.Left);
    memFamiliaArticulo.Height := Max(0, pnlDatosArticulo.ClientHeight -
      iAltoFila - iSeparacion);
  end;
end;

procedure TfrmMtoBusquedaDatos.AplicarEtiquetas;
const
  CamposPanelArticulo: array[0..4] of string = (
    'CODIGO_PRV_PRV', 'RAZON_SOCIAL_PRV', 'PROP_TEMPORADA',
    'CODIGO_FAM_ART', 'NOMBRE_FAM_FAM');
var
  Campo: string;
  Columna: TcxGridDBColumn;
begin
  inherited;
  cxGrdDBTabPrin.BeginUpdate;
  try
    Columna := cxGrdDBTabPrin.GetColumnByFieldName('DESCRIPCION_ART');
    if Assigned(Columna) then
      Columna.Caption := SCaptionBusquedaDescripcion;
    if Assigned(FFotosRejilla) then
      FFotosRejilla.Columna.Index := 0;
    for Campo in CamposPanelArticulo do
    begin
      Columna := cxGrdDBTabPrin.GetColumnByFieldName(Campo);
      if Assigned(Columna) then
        Columna.Index := cxGrdDBTabPrin.ColumnCount - 1;
    end;
    cxGrdDBTabPrin.OptionsCustomize.ColumnGrouping := True;
    cxGrdDBTabPrin.OptionsView.GroupByBox := True;
  finally
    cxGrdDBTabPrin.EndUpdate;
  end;
end;

procedure TfrmMtoBusquedaDatos.AplicarTraduccionActual;
begin
  inherited;
  lblProveedorArticulo.Caption := SCaptionBusquedaProveedor;
  lblTemporadaArticulo.Caption := SCaptionBusquedaTemporada;
  lblFamiliaArticulo.Caption := SCaptionBusquedaFamilia;
  pnlDatosArticuloResize(pnlDatosArticulo);
  if Assigned(FFotosRejilla) then
    FFotosRejilla.Columna.Caption := SCaptionColumnaFotos;
end;

procedure TfrmMtoBusquedaDatos.ActualizarColumnasColor;
var
  col: TcxGridDBColumn;
  bProximidad: Boolean;
  sRotulo: string;
begin
  if FColumnasCreadas or (cxGrdDBTabPrin.ColumnCount > 0) then
  begin
    bProximidad := cbbCampo.ItemIndex = CAMPO_PROXIMIDAD_COLOR;
    col := cxGrdDBTabPrin.GetColumnByFieldName('DISTANCIA_COLOR');
    if Assigned(col) then
      col.Visible := bProximidad;
    col := cxGrdDBTabPrin.GetColumnByFieldName('COLOR_BASICO');
    if Assigned(col) then
    begin
      col.Visible := True;
      col.OnCustomDrawCell := cxGrdDBTabPrinColorCustomDrawCell;
    end;
    col := cxGrdDBTabPrin.GetColumnByFieldName('ATR_CO');
    if Assigned(col) then
    begin
      col.OnCustomDrawCell := cxGrdDBTabPrinColorCustomDrawCell;
      // FZ-ISSUE-439: las columnas se crean con la primera búsqueda, con
      // el título del campo; el de CrearTablaPrincipal no llegaba a
      // aplicarse. Solo se cambia si alguna variación nombra el eje de
      // otra forma.
      sRotulo := RotuloEjeBusqueda(ConexionPrincipal, 'F', '');
      if (sRotulo <> '') and not SameText(sRotulo, 'Color') then
        col.Caption := sRotulo;
    end;
    col := cxGrdDBTabPrin.GetColumnByFieldName('ATR_TAL');
    if Assigned(col) then
    begin
      sRotulo := RotuloEjeBusqueda(ConexionPrincipal, 'P', '');
      if (sRotulo <> '') and not SameText(sRotulo, 'Talla') then
        col.Caption := sRotulo;
    end;
  end;
end;

procedure TfrmMtoBusquedaDatos.cxGrdDBTabPrinColorCustomDrawCell(
  Sender: TcxCustomGridTableView; ACanvas: TcxCanvas;
  AViewInfo: TcxGridTableDataCellViewInfo; var ADone: Boolean);
var
  colHex: TcxGridDBColumn;
  infoColor: TInfoBasico;
  sHex: string;
  sTexto: string;
begin
  ADone := False;
  colHex := cxGrdDBTabPrin.GetColumnByFieldName('HEX_COLOR_BASICO');
  if Assigned(AViewInfo) and Assigned(AViewInfo.GridRecord) and
     Assigned(colHex) then
  begin
    sHex := VarToStr(AViewInfo.GridRecord.Values[colHex.Index]);
    infoColor := Default(TInfoBasico);
    infoColor.HexColor := sHex;
    infoColor.Color := inLibAtributosPaleta.HexToColor(sHex);
    infoColor.EsValido := infoColor.Color <> clNone;
    sTexto := AViewInfo.Text;
    if infoColor.EsValido then
    begin
      ADone := PintarCeldaConCuadradoColor(ACanvas, AViewInfo,
                                          infoColor, sTexto);
    end;
  end;
end;

procedure TfrmMtoBusquedaDatos.ConfigurarColumna(
  const ACampo, ATitulo: string; AAncho: Integer; AVisible: Boolean);
var
  col: TcxGridDBColumn;
begin
  col := cxGrdDBTabPrin.GetColumnByFieldName(ACampo);
  if Assigned(col) then
  begin
    col.Caption := ATitulo;
    col.Width := AAncho;
    col.Visible := AVisible;
  end;
end;

end.
