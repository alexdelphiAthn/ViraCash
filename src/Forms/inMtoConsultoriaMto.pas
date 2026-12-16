{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoConsultoriaMto                                           }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       28/11/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Página de consultoría presentada como mantenimiento completo. Hereda      }
{    de TfrmMtoGen y construye en ejecución las columnas de la lista y los     }
{    editores de la ficha a partir de la definición publicada. No tiene DFM    }
{    propio: usa el de TfrmMtoGen.                                             }
{******************************************************************************}
unit inMtoConsultoriaMto;

interface

uses
  Vcl.Menus, Vcl.ActnList,
  System.Actions, System.Classes, System.SysUtils, System.Variants,
  Data.DB, Winapi.Messages,
  Vcl.Controls, Vcl.Forms, cxButtons, cxPC, cxScrollBox, IDEMain, inMtoGen,
  inLibPermisosIntf, inLibDisenoPantallaConsultoria,
  UniDataPaginasExtension, UniDataMtoConsultoria, inMtoPaginaExtension;

type
  TfrmMtoConsultoria = class(TfrmMtoGen)
  private
    FPagina: TPaginaExtension;
    FVistaPrevia: Boolean;
    FOrigenDepuracion: TIDEEngine;
    FTextoDisenoPantalla: string;
    FClavePerfilDiseno: string;
    FDisenoPantalla: TDisenoPantallaConsultoria;
    FDatos: TdmMtoConsultoria;
    FSelectores: TSelectoresPagina;
    FPanelFicha: TcxScrollBox;
    FBotonImprimir: TcxButton;
    FSesionFicha: TComponent;
    FFichaCreada: Boolean;
    FPestanasDetalle: TcxPageControl;
    FMostrarFichaAnterior, FOcultarFichaAnterior: TNotifyEvent;
    function PermisoSecundario(const AAccion: string): Boolean;
    // Una rejilla editable por detalle: en el panel pnlDetalleN de la
    // ficha diseñada si existe; si no, en pestañas al pie de la ficha.
    procedure CrearDetalles(AFicha: TComponent);
    procedure CrearRejillaDetalle(APadre: TWinControl; AIndice: Integer;
      const APublicadas: TArray<TPaginaExtension>);
    function PestanaDetalle(const ATitulo: string; AIndice: Integer): TWinControl;
    procedure FichaALaVista(Sender: TObject);
    procedure FichaOculta(Sender: TObject);
    procedure CrearColumnas;
    procedure CargarDisenoPantalla;
    procedure CerrarParaActualizar;
    procedure CerrarVistaPrevia(Sender: TObject; var AAccion: TCloseAction);
    procedure CrearFicha;
    procedure CrearFichaAutomatica;
    procedure CrearBotonImprimir;
    procedure CrearBotonReintentar;
    procedure ActualizarReintentar(Sender: TObject);
    procedure ReintentarSeleccion(Sender: TObject);
    function CrearEditor(ACampo: TField): TWinControl;
    procedure ImprimirListado(Sender: TObject);
    procedure ValidarRegistro(ADatos: TDataSet);
  protected
    function CallPantalla: string; override;
    function ClavePerfilAspecto: string; override;
    procedure NotificarAspectoGuardado; override;
    function CrearDataModulePropio: TObject; override;
    function PuedeAccionMto(AAccion: TAccionPermisoMto): Boolean; override;
    function DebeAjustarBotonLateral(ABoton: TcxButton): Boolean; override;
  public
    constructor CrearParaPagina(AOwner: TComponent;
      const AContexto: TContextoAutorizacionPantalla;
      const APagina: TPaginaExtension; AVistaPrevia: Boolean = False;
      AOrigenDepuracion: TIDEEngine = nil);
    function TextoConfirmacionBorrado: string; override;
    procedure CrearTablaPrincipal; override;
    procedure TrasPrecargaAsync; override;
    function AtenderAtajoConsultoria(var AMensaje: TWMKey): Boolean;
  end;

// Abre la página como pantalla no modal, o activa la que ya esté abierta.
function AbrirMantenimientoConsultoria(AOwner: TComponent;
  ARepo: TRepositorioPaginas; const APagina: TPaginaExtension;
  const AClave: string = ''): TForm;
procedure PrevisualizarMantenimientoConsultoria(AOwner: TComponent;
  AEditor: TCustomForm; const APagina: TPaginaExtension;
  AOrigenDepuracion: TIDEEngine);
procedure ListarDestinosWinFormsConsultoria(AOwner: TComponent;
  ATitulos, AClaves: TStrings);
function EsMenuDestinoConsultoria(AOwner: TComponent; AMenu: TMenuItem;
  const ADestino: string): Boolean;
procedure AbrirDestinoConsultoria(AOwner: TComponent;
  ARepo: TRepositorioPaginas; const ADestino, AClave: string;
  const ASerie: string = '');
procedure AbrirFacturaVentaConsultoria(AOwner: TComponent;
  const ANumero, ASerie: string);

implementation

uses
  System.Hash, System.JSON, System.UITypes, Winapi.Windows, Vcl.Dialogs,
  cxControls, cxEdit,
  cxLabel,
  cxDBEdit,
  cxTextEdit, cxCalendar, cxMemo, cxDBLookupComboBox, cxGridDBTableView,
  cxGrid, cxGridLevel, cxGridCustomView, cxGridCustomTableView, cxSplitter,
  inMtoFrmBase, inLibShowMto, inLibFormManager, inLibVentanaEmbebidaIntf,
  inLibMensajesVcl, inLibIdiomaConsultoria, inLibMsgPaginasExtension,
  inMtoProyectoConsultoria, inMtoModalImpConsultoria, inLibErroresBBDD,
  inLibRegistroPantallas, inLibUnitForm, inLibFichaConsultoria,
  UniDataDestinoFacturaRepositorio, inMtoConsultoriaLlamadas,
  inLibMenuIconos, inLibTextosProyecto;

const
  PREFIJO_PERMISO = 'consultoria.';
  PREFIJO_DESTINO_WINFORMS = 'WinForms/';
  // Distinto del prefijo del diálogo de impresión, que también guarda perfil.
  PREFIJO_NOMBRE = 'frmMtoCons';

function TextoDisenoPagina(const APagina: TPaginaExtension): string;
var
  oProyecto: TJSONValue;
begin
  Result := '';
  if (APagina.UnidadPantalla <> '') and (APagina.Proyecto <> '') then
  begin
    oProyecto := TJSONObject.ParseJSONValue(APagina.Proyecto);
    try
      if oProyecto is TJSONObject then
        Result := ArchivoPantalla(TJSONObject(oProyecto),
          APagina.UnidadPantalla);
    finally
      oProyecto.Free;
    end;
  end;
end;

constructor TfrmMtoConsultoria.CrearParaPagina(AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const APagina: TPaginaExtension; AVistaPrevia: Boolean;
  AOrigenDepuracion: TIDEEngine);
begin
  FPagina := APagina;
  FVistaPrevia := AVistaPrevia;
  FOrigenDepuracion := AOrigenDepuracion;
  FTextoDisenoPantalla := TextoDisenoPagina(FPagina);
  if FTextoDisenoPantalla <> '' then
    FClavePerfilDiseno := PREFIJO_NOMBRE + Copy(THashSHA2.GetHashString(
      FPagina.Id + #0 + FTextoDisenoPantalla), 1, 24);
  inherited Create(AOwner, AContexto);
  if FVistaPrevia then
    Name := 'frmVistaPreviaConsultoria'
  else
    Name := PREFIJO_NOMBRE + Copy(THashSHA2.GetHashString(FPagina.Id), 1, 24);
  Caption := RotuloProyecto(FPagina.Proyecto, FPagina.RotuloPantalla);
end;

function TfrmMtoConsultoria.ClavePerfilAspecto: string;
begin
  // Los perfiles de aspecto corresponden a un diseño publicado. Las
  // guías y los filtros con nombre conservan la identidad de la página.
  Result := FClavePerfilDiseno;
  if Result = '' then
    Result := inherited ClavePerfilAspecto;
end;

function TfrmMtoConsultoria.CallPantalla: string;
begin
  Result := PREFIJO_PERMISO + FPagina.ClavePermiso;
end;

function TfrmMtoConsultoria.CrearDataModulePropio: TObject;
begin
  FDatos := TdmMtoConsultoria.Create(Self);
  FDatos.Configurar(FPagina, Permisos, FVistaPrevia);
  FDatos.OnValidarRegistro := ValidarRegistro;
  Result := FDatos;
end;

function TfrmMtoConsultoria.PermisoSecundario(const AAccion: string): Boolean;
var
  sCodigo: string;
begin
  sCodigo := CallPantalla + '.' + AAccion;
  Result := FDatos.PuedeDisenar or (Assigned(Permisos) and
    Permisos.TienePermiso(sCodigo, PermisoAusenteCodigo(sCodigo)));
end;

function TfrmMtoConsultoria.PuedeAccionMto(
  AAccion: TAccionPermisoMto): Boolean;
var
  bEditable: Boolean;
begin
  Result := False;
  if Assigned(FDatos) then
  begin
    bEditable := not FDatos.SoloLectura;
    case AAccion of
      apmConsultar:
        Result := FDatos.Puede('abrir');
      apmModificar:
        Result := bEditable and FDatos.Puede('editar');
      apmInsertar:
        Result := bEditable and FDatos.Puede('insertar');
      apmBorrar:
        Result := bEditable and FDatos.Puede('borrar');
      apmExcel, apmEditarExcel:
        Result := inherited PuedeAccionMto(AAccion);
      apmImprimir:
        Result := PermisoSecundario('imprimir');
    end;
  end;
end;

function TfrmMtoConsultoria.DebeAjustarBotonLateral(
  ABoton: TcxButton): Boolean;
begin
  // Los botones diseñados conservan su propietario y sus coordenadas.
  Result := ABoton.Owner = Self;
end;

procedure TfrmMtoConsultoria.CrearTablaPrincipal;
var
  sRotuloGrabar: string;
begin
  inherited;
  CargarDisenoPantalla;
  pkFieldName := FDatos.ClavePrincipal;
  CrearColumnas;
  tsFicha.TabVisible := FDatos.TieneFicha;
  dsTablaG.AutoEdit := PuedeAccionMto(apmModificar);
  cxGrdDBTabPrin.OptionsData.Inserting := PuedeAccionMto(apmInsertar);
  cxGrdDBTabPrin.OptionsData.Deleting := PuedeAccionMto(apmBorrar);
  sRotuloGrabar := btnGrabar.Caption;
  btnGrabar.OnClick := nil;
  btnGrabar.Action := actGrabarRegistro;
  btnGrabar.Caption := sRotuloGrabar;
  CrearBotonImprimir;
  if not FVistaPrevia and SameText(FPagina.Origen, 'vu_marketplaces_cola')
    and FDatos.Puede('editar') then
    CrearBotonReintentar;
  if Assigned(FDisenoPantalla) then
  begin
    FDisenoPantalla.AplicarVista(cxGrdDBTabPrin, CurrentPPI);
    FDisenoPantalla.AplicarPestana(tsLista, True);
    FDisenoPantalla.AplicarPestana(tsFicha, True);
    FDisenoPantalla.AplicarBoton(btnGrabar, True);
    FDisenoPantalla.AplicarBoton(FindComponent('btnCancelar') as TcxButton,
      True);
    FDisenoPantalla.AplicarBoton(FindComponent('btnSalir') as TcxButton,
      True);
    FDisenoPantalla.AplicarBoton(FBotonImprimir, False);
    if FDisenoPantalla.RequiereFormularioDeScript then
      try
        MontarPantallaTMS(pButtonRightBar, FDatos.Repositorio,
          FPagina, dsTablaG.DataSet, FOrigenDepuracion);
      except
        on E: Exception do
        begin
          if FVistaPrevia then
            raise;
          RegistroLog.RegistrarError(
            '[Script de Pantalla] ' + Name + ': ' + E.Message);
        end;
      end;
  end;
end;

procedure TfrmMtoConsultoria.CerrarParaActualizar;
begin
  // El editor activo puede tener cambios aún por volcar en el campo.
  if not ((FDatos.unqryTablaG.State in dsEditModes) or
    FDatos.HayLineasPendientes) then
    Close;
end;

procedure TfrmMtoConsultoria.CerrarVistaPrevia(Sender: TObject;
  var AAccion: TCloseAction);
begin
  FormClose(Sender, AAccion);
  AAccion := caHide;
end;

procedure TfrmMtoConsultoria.CargarDisenoPantalla;
begin
  FreeAndNil(FDisenoPantalla);
  if FTextoDisenoPantalla <> '' then
    try
      FDisenoPantalla := TDisenoPantallaConsultoria.Crear(Self,
        FTextoDisenoPantalla);
    except
      on E: Exception do
        RegistroLog.RegistrarError(
          '[Pantalla diseñada] ' + Name + ': ' + E.Message);
    end;
end;

procedure TfrmMtoConsultoria.CrearColumnas;
var
  oNombres, oRotulos, oAnchos: TStringList;
  oColumna: TcxGridDBColumn;
  sCampo: string;
begin
  oNombres := TStringList.Create;
  oRotulos := TStringList.Create;
  oAnchos := TStringList.Create;
  cxGrdDBTabPrin.BeginUpdate;
  try
    oNombres.CommaText := FPagina.Campos;
    oRotulos.Text := FPagina.RotulosLista;
    TraducirRotulos(FPagina.Proyecto, oRotulos);
    oAnchos.Text := FPagina.AnchosLista;
    if Length(FPagina.Referencias) > 0 then
      FSelectores := TSelectoresPagina.Crear(Self, FDatos.Repositorio,
        FPagina);
    for sCampo in oNombres do
    begin
      oColumna := cxGrdDBTabPrin.CreateColumn;
      oColumna.DataBinding.FieldName := sCampo;
      oColumna.Caption := sCampo;
      oColumna.Width := ScaleValue(StrToIntDef(oAnchos.Values[sCampo],
        AnchoColumnaConsultoria));
      if Assigned(FSelectores) then
        FSelectores.ConfigurarColumna(oColumna);
      if oRotulos.Values[sCampo] <> '' then
        oColumna.Caption := oRotulos.Values[sCampo];
    end;
  finally
    cxGrdDBTabPrin.EndUpdate;
    oAnchos.Free;
    oRotulos.Free;
    oNombres.Free;
  end;
end;

function TfrmMtoConsultoria.CrearEditor(ACampo: TField): TWinControl;
var
  oFecha: TcxDBDateEdit;
  oMemo: TcxDBMemo;
  oSelector: TcxDBLookupComboBox;
  oTexto: TcxDBTextEdit;
begin
  if Assigned(FSelectores) and
     FSelectores.TieneSelector(ACampo.FieldName) then
  begin
    oSelector := TcxDBLookupComboBox.Create(FPanelFicha);
    oSelector.DataBinding.DataSource := dsTablaG;
    oSelector.DataBinding.DataField := ACampo.FieldName;
    FSelectores.ConfigurarEditor(oSelector);
    Result := oSelector;
  end
  else if ACampo.DataType in [ftDate, ftDateTime, ftTimeStamp] then
  begin
    oFecha := TcxDBDateEdit.Create(FPanelFicha);
    oFecha.DataBinding.DataSource := dsTablaG;
    oFecha.DataBinding.DataField := ACampo.FieldName;
    if ACampo.DataType <> ftDate then
      oFecha.Properties.Kind := ckDateTime;
    Result := oFecha;
  end
  else if ACampo.DataType in [ftMemo, ftWideMemo] then
  begin
    oMemo := TcxDBMemo.Create(FPanelFicha);
    oMemo.DataBinding.DataSource := dsTablaG;
    oMemo.DataBinding.DataField := ACampo.FieldName;
    Result := oMemo;
  end
  else
  begin
    oTexto := TcxDBTextEdit.Create(FPanelFicha);
    oTexto.DataBinding.DataSource := dsTablaG;
    oTexto.DataBinding.DataField := ACampo.FieldName;
    Result := oTexto;
  end;
end;

// Los editores dependen del tipo real de cada campo: se crean al terminar
// la primera apertura, cuando el dataset ya los conoce.
// La ficha diseñada en el proyecto manda si trae editores de datos; si
// no, se genera una con un editor por campo.
procedure TfrmMtoConsultoria.CrearFicha;
var
  oFormulario: TCustomForm;
begin
  FFichaCreada := True;
  oFormulario := nil;
  try
    FSesionFicha := MontarFichaTMS(tsFicha, FDatos.Repositorio, FPagina,
      dsTablaG.DataSet, oFormulario, True, FOrigenDepuracion);
  except
    on E: Exception do
      RegistroLog.RegistrarError(
        '[Ficha diseñada] ' + Name + ': ' + E.Message);
  end;
  if not Assigned(oFormulario) or (EnlazarFichaDisenada(oFormulario,
       dsTablaG, FSelectores) = 0) then
  begin
    CrearFichaAutomatica;
    if Assigned(oFormulario) then
    begin
      // Los botones diseñados siguen disponibles junto a los campos.
      oFormulario.Align := alTop;
      oFormulario.Height := AltoControlesFicha(oFormulario);
      oFormulario.Visible := oFormulario.Height > 0;
    end;
  end;
  if FDatos.NumeroDetalles > 0 then
    CrearDetalles(oFormulario);
end;

function TfrmMtoConsultoria.PestanaDetalle(const ATitulo: string;
  AIndice: Integer): TWinControl;
const
  ALTO_MINIMO = 220;
var
  oDivisor: TcxSplitter;
  oPestana: TcxTabSheet;
  iAlto: Integer;
begin
  if not Assigned(FPestanasDetalle) then
  begin
    FPestanasDetalle := TcxPageControl.Create(Self);
    // Con nombre: el aspecto guardado localiza así cada control.
    FPestanasDetalle.Name := 'pcDetalles';
    FPestanasDetalle.Parent := tsFicha;
    FPestanasDetalle.Align := alBottom;
    FPestanasDetalle.Height := ScaleValue(ALTO_MINIMO);
    if tsFicha.ClientHeight * 2 div 5 > FPestanasDetalle.Height then
      FPestanasDetalle.Height := tsFicha.ClientHeight * 2 div 5;
    if Assigned(FDisenoPantalla) then
    begin
      iAlto := FDisenoPantalla.AltoDetalle(CurrentPPI);
      if iAlto > 0 then
        FPestanasDetalle.Height := iAlto;
    end;
    oDivisor := TcxSplitter.Create(Self);
    oDivisor.Name := 'splDetalles';
    oDivisor.Parent := tsFicha;
    oDivisor.AlignSplitter := salBottom;
    oDivisor.Control := FPestanasDetalle;
    // Entre la ficha y las líneas, no debajo de ellas.
    oDivisor.Top := FPestanasDetalle.Top - oDivisor.Height;
  end;
  oPestana := TcxTabSheet.Create(Self);
  oPestana.PageControl := FPestanasDetalle;
  oPestana.Caption := ATitulo;
  oPestana.Name := 'tsDetalle' + IntToStr(AIndice + 1);
  if Assigned(FDisenoPantalla) then
    FDisenoPantalla.AplicarPestana(oPestana, False);
  Result := oPestana;
end;

procedure TfrmMtoConsultoria.CrearDetalles(AFicha: TComponent);
const
  PREFIJO_PANEL = 'pnlDetalle';
var
  oPublicadas: TArray<TPaginaExtension>;
  oPanel: TComponent;
  oPadre: TWinControl;
  i: Integer;
begin
  oPublicadas := FDatos.Repositorio.Publicaciones;
  for i := 0 to FDatos.NumeroDetalles - 1 do
  begin
    oPanel := nil;
    if Assigned(AFicha) then
      oPanel := AFicha.FindComponent(PREFIJO_PANEL + IntToStr(i + 1));
    if oPanel is TWinControl then
      oPadre := TWinControl(oPanel)
    else
      // El número delante da el atajo Alt+1, Alt+2… a cada pestaña.
      oPadre := PestanaDetalle(Format('&%d %s',
        [i + 1, RotuloProyecto(FPagina.Proyecto,
          FPagina.Detalles[i].Titulo)]), i);
    CrearRejillaDetalle(oPadre, i, oPublicadas);
  end;
  AplicarPerfilAControlesTardios;
  FMostrarFichaAnterior := tsFicha.OnShow;
  FOcultarFichaAnterior := tsFicha.OnHide;
  tsFicha.OnShow := FichaALaVista;
  tsFicha.OnHide := FichaOculta;
  FDatos.DetallesALaVista := pcPantalla.ActivePage = tsFicha;
end;

procedure TfrmMtoConsultoria.CrearRejillaDetalle(APadre: TWinControl;
  AIndice: Integer; const APublicadas: TArray<TPaginaExtension>);
var
  oDetalle: TDetallePagina;
  oRejilla: TcxGrid;
  oVista: TcxGridDBTableView;
  oColumna: TcxGridDBColumn;
  oLineas: TDataSet;
  oCampo: TField;
  oPagina, oEstilo: TPaginaExtension;
  oSelectores: TSelectoresPagina;
  oNombres, oRotulos, oAnchos: TStringList;
  sCampo: string;
  bEditable, bConEstilo: Boolean;
begin
  oDetalle := FPagina.Detalles[AIndice];
  oLineas := FDatos.OrigenLineas(AIndice).DataSet;
  bEditable := oLineas.CanModify;
  // Si el proyecto publica un elemento sobre la tabla de las líneas, la
  // rejilla toma de él los rótulos, los anchos y los selectores.
  bConEstilo := False;
  oEstilo := Default(TPaginaExtension);
  for oPagina in APublicadas do
    if (not bConEstilo) and SameText(oPagina.Grupo, FPagina.Grupo) and
       (oPagina.Tipo = Tabla) and SameText(oPagina.Origen, oDetalle.Origen) then
    begin
      oEstilo := oPagina;
      bConEstilo := True;
    end;
  oSelectores := nil;
  if Length(oEstilo.Referencias) > 0 then
    oSelectores := TSelectoresPagina.Crear(Self, FDatos.Repositorio, oEstilo);
  oRejilla := TcxGrid.Create(Self);
  oRejilla.Name := 'grdDetalle' + IntToStr(AIndice + 1);
  oRejilla.Parent := APadre;
  oRejilla.Align := alClient;
  oVista := oRejilla.CreateView(TcxGridDBTableView) as TcxGridDBTableView;
  // La vista pertenece al formulario: el guardado de aspecto recorre
  // sus componentes y distingue cada rejilla por este nombre.
  oVista.Name := 'tvDetalle' + IntToStr(AIndice + 1);
  oRejilla.Levels.Add.GridView := oVista;
  oNombres := TStringList.Create;
  oRotulos := TStringList.Create;
  oAnchos := TStringList.Create;
  oVista.BeginUpdate;
  try
    oVista.OptionsView.GroupByBox := False;
    oVista.OptionsView.NewItemRow := bEditable;
    oVista.OptionsData.Editing := bEditable;
    oVista.OptionsData.Inserting := bEditable;
    oVista.OptionsData.Deleting := bEditable;
    oVista.OptionsBehavior.FocusCellOnTab := True;
    oVista.OptionsBehavior.GoToNextCellOnEnter := True;
    oVista.OptionsBehavior.FocusFirstCellOnNewRecord := True;
    oVista.Navigator.Visible := bEditable;
    oVista.Navigator.Buttons.First.Visible := False;
    oVista.Navigator.Buttons.PriorPage.Visible := False;
    oVista.Navigator.Buttons.Prior.Visible := False;
    oVista.Navigator.Buttons.Next.Visible := False;
    oVista.Navigator.Buttons.NextPage.Visible := False;
    oVista.Navigator.Buttons.Last.Visible := False;
    oVista.Navigator.Buttons.Append.Visible := False;
    oVista.Navigator.Buttons.Refresh.Visible := False;
    oVista.Navigator.Buttons.SaveBookmark.Visible := False;
    oVista.Navigator.Buttons.GotoBookmark.Visible := False;
    oVista.Navigator.Buttons.Filter.Visible := False;
    oVista.DataController.DataSource := FDatos.OrigenLineas(AIndice);
    oNombres.CommaText := oDetalle.Campos;
    if oNombres.Count = 0 then
      oLineas.GetFieldNames(oNombres);
    oRotulos.Text := oEstilo.RotulosLista;
    TraducirRotulos(oEstilo.Proyecto, oRotulos);
    oAnchos.Text := oEstilo.AnchosLista;
    for sCampo in oNombres do
    begin
      oCampo := oLineas.FindField(sCampo);
      // El enlace lo rellena el programa y la clave que asigna el
      // servidor no se teclea: no ocupan columna.
      if Assigned(oCampo) and not SameText(sCampo, oDetalle.Enlace) and
         not FDatos.ClaveAutomaticaLinea(AIndice, sCampo) then
      begin
        oColumna := oVista.CreateColumn;
        oColumna.DataBinding.FieldName := sCampo;
        oColumna.Caption := sCampo;
        oColumna.Width := ScaleValue(StrToIntDef(oAnchos.Values[sCampo],
          AnchoColumnaConsultoria));
        oColumna.Options.Editing := not oCampo.ReadOnly;
        if Assigned(oSelectores) then
          oSelectores.ConfigurarColumna(oColumna);
        if oRotulos.Values[sCampo] <> '' then
          oColumna.Caption := oRotulos.Values[sCampo];
      end;
    end;
  finally
    oVista.EndUpdate;
    oAnchos.Free;
    oRotulos.Free;
    oNombres.Free;
  end;
  if Assigned(FDisenoPantalla) then
    FDisenoPantalla.AplicarVista(oVista, CurrentPPI);
end;

procedure TfrmMtoConsultoria.FichaALaVista(Sender: TObject);
begin
  if Assigned(FMostrarFichaAnterior) then
    FMostrarFichaAnterior(Sender);
  if Assigned(FDatos) and not (csDestroying in ComponentState) then
    FDatos.DetallesALaVista := True;
end;

procedure TfrmMtoConsultoria.FichaOculta(Sender: TObject);
begin
  if Assigned(FOcultarFichaAnterior) then
    FOcultarFichaAnterior(Sender);
  if Assigned(FDatos) and not (csDestroying in ComponentState) then
    FDatos.DetallesALaVista := False;
end;

// Las líneas se borran con el registro: la pregunta lo dice, en lugar
// del aviso general de registros hijos que quedarían sueltos.
function TfrmMtoConsultoria.TextoConfirmacionBorrado: string;
var
  iLineas: Integer;
begin
  Result := inherited TextoConfirmacionBorrado;
  if Assigned(FDatos) and (FDatos.NumeroDetalles > 0) then
  begin
    iLineas := FDatos.ContarLineas;
    if iLineas > 0 then
      Result := Format(TextoConsultoria(
        'El registro se borrará junto con sus líneas de detalle (%d). ' +
        '¿Desea borrarlo?'), [iLineas]);
  end;
end;

procedure TfrmMtoConsultoria.CrearFichaAutomatica;
const
  MARGEN = 12;
  ANCHO_ROTULO = 190;
  ANCHO_EDITOR = 350;
  ALTO_LINEA = 26;
  ALTO_MEMO = 70;
  SEPARACION = 8;
var
  oRotulos: TStringList;
  oColumna: TcxGridDBColumn;
  oCampo: TField;
  oEtiqueta: TcxLabel;
  oEditor: TWinControl;
  i, iAlto, iY: Integer;
begin
  // El de DevExpress toma el fondo del tema, como el resto de fichas.
  FPanelFicha := TcxScrollBox.Create(Self);
  FPanelFicha.Parent := tsFicha;
  FPanelFicha.Align := alClient;
  FPanelFicha.BorderStyle := cxcbsNone;
  oRotulos := TStringList.Create;
  try
    oRotulos.Text := FPagina.RotulosFicha;
    TraducirRotulos(FPagina.Proyecto, oRotulos);
    iY := MARGEN;
    for i := 0 to cxGrdDBTabPrin.ColumnCount - 1 do
    begin
      oColumna := cxGrdDBTabPrin.Columns[i];
      oCampo := dsTablaG.DataSet.FindField(oColumna.DataBinding.FieldName);
      if Assigned(oCampo) then
      begin
        oEtiqueta := TcxLabel.Create(FPanelFicha);
        oEtiqueta.Parent := FPanelFicha;
        oEtiqueta.Transparent := True;
        oEtiqueta.Caption := oRotulos.Values[oCampo.FieldName];
        if oEtiqueta.Caption = '' then
          oEtiqueta.Caption := oColumna.Caption;
        oEtiqueta.SetBounds(ScaleValue(MARGEN), ScaleValue(iY),
          ScaleValue(ANCHO_ROTULO), ScaleValue(ALTO_LINEA));
        oEditor := CrearEditor(oCampo);
        iAlto := ALTO_LINEA;
        if oCampo.DataType in [ftMemo, ftWideMemo] then
          iAlto := ALTO_MEMO;
        oEditor.Parent := FPanelFicha;
        oEditor.SetBounds(ScaleValue(MARGEN + ANCHO_ROTULO + 4),
          ScaleValue(iY), ScaleValue(ANCHO_EDITOR), ScaleValue(iAlto));
        oEditor.Enabled := not oCampo.ReadOnly;
        Inc(iY, iAlto + SEPARACION);
      end;
    end;
  finally
    oRotulos.Free;
  end;
end;

procedure TfrmMtoConsultoria.TrasPrecargaAsync;
var
  oFormulario: TCustomForm;
  oAccion: TAccionDisenada;
  bTieneAtajo: Boolean;
begin
  inherited;
  if not FFichaCreada and Assigned(dsTablaG.DataSet) and
    dsTablaG.DataSet.Active then
  begin
    if tsFicha.TabVisible then
      CrearFicha
    else
    begin
      FFichaCreada := True;
      bTieneAtajo := False;
      for oAccion in AccionesDisenadas(FPagina.Proyecto) do
        bTieneAtajo := bTieneAtajo or ((oAccion.Atajo <> 0) and
          FDatos.Repositorio.PuedeEjecutarAccion(FPagina, oAccion.Nombre));
      if bTieneAtajo then
        try
          FSesionFicha := MontarFichaTMS(tsFicha, FDatos.Repositorio,
            FPagina, dsTablaG.DataSet, oFormulario, False, FOrigenDepuracion);
        except
          on E: Exception do
            RegistroLog.RegistrarError(
              '[Acciones de lista] ' + Name + ': ' + E.Message);
        end;
    end;
  end;
end;

procedure TfrmMtoConsultoria.CrearBotonImprimir;
const
  MARGEN = 1;
  ALTO = 25;
  SEPARACION = 6;
begin
  FBotonImprimir := TcxButton.Create(Self);
  FBotonImprimir.Parent := pButtonRightBar;
  FBotonImprimir.SetBounds(ScaleValue(MARGEN),
    pButtonBDStat.Top + pButtonBDStat.Height + ScaleValue(SEPARACION),
    pButtonRightBar.ClientWidth - 2 * ScaleValue(MARGEN), ScaleValue(ALTO));
  FBotonImprimir.Caption := TextoConsultoria('Imprimir');
  FBotonImprimir.OnClick := ImprimirListado;
  FBotonImprimir.Visible := PuedeImprimir;
end;

procedure TfrmMtoConsultoria.CrearBotonReintentar;
var
  Accion: TAction;
  Boton: TcxButton;
begin
  Accion := TAction.Create(Self);
  Accion.ActionList := actRefrescar.ActionList;
  Accion.Caption := TextoConsultoria('Reintentar trabajo');
  Accion.OnExecute := ReintentarSeleccion;
  Accion.OnUpdate := ActualizarReintentar;
  Boton := TcxButton.Create(Self);
  Boton.Parent := pButtonRightBar;
  Boton.SetBounds(FBotonImprimir.Left, FBotonImprimir.Top +
    FBotonImprimir.Height + ScaleValue(6), FBotonImprimir.Width,
    FBotonImprimir.Height);
  Boton.Action := Accion;
end;

procedure TfrmMtoConsultoria.ActualizarReintentar(Sender: TObject);
begin
  TAction(Sender).Enabled := Assigned(FDatos) and
    FDatos.PuedeReintentarTrabajo;
end;

procedure TfrmMtoConsultoria.ReintentarSeleccion(Sender: TObject);
var
  Aceptado: Boolean;
begin
  Aceptado := FDatos.ReintentarTrabajo;
  actRefrescarExecute(Self);
  if not Aceptado then
    ShowMessage_fza(Self, TextoConsultoria(
      'El trabajo seleccionado ya no está en error.'));
end;

procedure TfrmMtoConsultoria.ImprimirListado(Sender: TObject);
begin
  if PuedeImprimir then
    TfrmPrintConsultoria.Abrir(cxGrdDBTabPrin, FPagina.Nombre, FPagina.Id,
      FDatos.PuedeDisenar and not FVistaPrevia, FPagina.UsaFastReport,
      PuedeExportar);
end;

procedure TfrmMtoConsultoria.ValidarRegistro(ADatos: TDataSet);
begin
  ProcesarScript(FPagina.Script, ADatos, '', FPagina.Proyecto,
    FDatos.Repositorio);
end;

procedure TfrmMtoConsultoria.NotificarAspectoGuardado;
begin
  ShowMessage_fza(Self, TextoConsultoria('Aspecto de la pantalla guardado.'));
end;

function TfrmMtoConsultoria.AtenderAtajoConsultoria(
  var AMensaje: TWMKey): Boolean;
begin
  Result := ShortCutFromMessage(AMensaje) = ShortCut(VK_F12, [ssAlt]);
  if Result then
    sbGrabarGridClick(sbGrabarGrid)
  else
    Result := Assigned(FSesionFicha) and
      AtajoAccionFicha(FSesionFicha, AMensaje);
end;

procedure SituarDestino(AFormulario: TForm; const AClave: string;
  const ASerie: string = '');
var
  oMto: TfrmMtoGen;
  oDatos: TDataSet;
  aCampos: TArray<string>;
  sClaveCompleta: string;
begin
  if AClave <> '' then
  begin
    if not (AFormulario is TfrmMtoGen) then
      raise EValidacionBBDD.Create(TextoConsultoria(
        'El mantenimiento de destino no admite localizar un registro.'));
    oMto := TfrmMtoGen(AFormulario);
    sClaveCompleta := AClave;
    if ASerie <> '' then
    begin
      aCampos := oMto.pkFieldName.Split([';']);
      if (Length(aCampos) = 2) and
         SameText(Copy(Trim(aCampos[0]), 1, 5), 'SERIE') then
        sClaveCompleta := ASerie + ',' + AClave
      else if (Length(aCampos) = 2) and
         SameText(Copy(Trim(aCampos[1]), 1, 5), 'SERIE') then
        sClaveCompleta := AClave + ',' + ASerie;
    end;
    oDatos := oMto.dsTablaG.DataSet;
    if Assigned(oDatos) and (oDatos.State in dsEditModes) then
      raise EValidacionBBDD.Create(TextoConsultoria(
        'El mantenimiento de destino tiene cambios pendientes.'));
    if not oMto.LocalizarYEnfocar(sClaveCompleta) then
      raise EValidacionBBDD.CreateFmt(TextoConsultoria(
        'No se encuentra el registro «%s» en «%s».'),
        [AClave, oMto.Caption]);
  end;
end;

procedure PrevisualizarMantenimientoConsultoria(AOwner: TComponent;
  AEditor: TCustomForm; const APagina: TPaginaExtension;
  AOrigenDepuracion: TIDEEngine);
var
  oPantalla: TfrmMtoConsultoria;
  sTitulo: string;
begin
  oPantalla := TfrmMtoConsultoria.CrearParaPagina(AOwner,
    TContextoAutorizacionPantalla.Crear((AOwner as TfrmBase).Permisos),
    APagina, True, AOrigenDepuracion);
  try
    sTitulo := RotuloProyecto(APagina.Proyecto, APagina.RotuloPantalla);
    if sTitulo = '' then
      sTitulo := APagina.Origen;
    oPantalla.Caption := Format(TextoConsultoria('Vista previa de %s'),
      [sTitulo]);
    oPantalla.BorderStyle := bsSizeable;
    oPantalla.PopupMode := pmExplicit;
    oPantalla.PopupParent := AEditor;
    oPantalla.WindowState := wsMaximized;
    oPantalla.OnClose := oPantalla.CerrarVistaPrevia;
    if oPantalla.PrepararPrecarga(ramPrimeraLista) then
    begin
      oPantalla.AbrirTablaPrincipal(True);
      oPantalla.TrasPrecargaAsync;
      oPantalla.ShowModal;
    end;
  finally
    oPantalla.Free;
  end;
end;

function AbrirMantenimientoConsultoria(AOwner: TComponent;
  ARepo: TRepositorioPaginas; const APagina: TPaginaExtension;
  const AClave: string): TForm;
var
  oAnfitrion: IAnfitrionPantallas;
  oGestor: TEmbeddedFormManager;
  oAbierta: TForm;
  oPantalla: TfrmMtoConsultoria;
  oRegistro: TfzaForm;
  iIcono: Integer;
  sClave, sTitulo, sAviso: string;
begin
  Result := nil;
  if not Supports(AOwner, IAnfitrionPantallas, oAnfitrion) then
    raise EInvalidOpException.Create(
      'AbrirMantenimientoConsultoria: el propietario no aloja pantallas.');
  oGestor := oAnfitrion.GestorVentanas;
  sClave := APagina.LlamadaPantalla;
  oAbierta := oGestor.FormPorClave(sClave);
  if not ARepo.Puede(APagina.ClavePermiso, 'abrir') then
    ShowMessage_fza(SFaltaPermisoConsulta)
  else if Assigned(oAbierta) and
    (not (oAbierta is TfrmMtoConsultoria) or
     (TfrmMtoConsultoria(oAbierta).FPagina.Serializar = APagina.Serializar)) then
  begin
    oGestor.ActivarFormulario(oAbierta);
    SituarDestino(oAbierta, AClave);
    Result := oAbierta;
  end
  else
  begin
    // Los avisos previsibles se dan aquí, antes de crear la pantalla.
    sAviso := '';
    try
      ARepo.Validar(APagina);
    except
      on E: EValidacionPagina do
        sAviso := E.Message;
    end;
    if (sAviso = '') and Assigned(oAbierta) then
    begin
      TfrmMtoConsultoria(oAbierta).CerrarParaActualizar;
      if oGestor.FormPorClave(sClave) = oAbierta then
      begin
        oGestor.ActivarFormulario(oAbierta);
        sAviso := TextoConsultoria('La publicación ha cambiado. ' +
          'Cancele la edición pendiente y vuelva a abrir la pantalla.');
      end
      else
        // El gestor la ha retirado y difiere su liberación con Release.
        oAbierta.Name := '';
    end;
    if sAviso <> '' then
      ShowMessage_fza(sAviso)
    else
    begin
      oAnfitrion.PrepararAperturaPantalla;
      sTitulo := RotuloProyecto(APagina.Proyecto, APagina.RotuloPantalla);
      iIcono := -1;
      if APagina.TienePantallaPropia then
      begin
        oRegistro := oAnfitrion.RegistroPantallas.GetElement(sClave);
        if Assigned(oRegistro) and Assigned(oRegistro.mnMenuItem) then
          iIcono := oRegistro.mnMenuItem.ImageIndex;
      end;
      oPantalla := TfrmMtoConsultoria.CrearParaPagina(AOwner,
        TContextoAutorizacionPantalla.Crear((AOwner as TfrmBase).Permisos),
        APagina);
      try
        oPantalla.Hide;
        oGestor.EmbedForm(oPantalla, oPantalla as IMantenimientoEmbebido,
          sTitulo, sClave, True, iIcono,
          function: string
          begin
            Result := sTitulo;
          end);
        if (APagina.IconoPantalla <> '') and
           not EsIconoMenuPNG(APagina.IconoPantalla) then
          oGestor.AsignarRecursoIcono(oPantalla, APagina.IconoPantalla);
      except
        oPantalla.Free;
        raise;
      end;
      if oPantalla.PrepararPrecarga(ramPrimeraLista) then
      begin
        oPantalla.AbrirTablaPrincipal(AClave <> '');
        if AClave <> '' then
          oPantalla.TrasPrecargaAsync;
      end;
      oGestor.ActivarFormulario(oPantalla);
      SituarDestino(oPantalla, AClave);
      Result := oPantalla;
    end;
  end;
end;

procedure ExigirAccesoDestino(AOwner: TfrmBase; ARegistro: TfzaWinF;
  const ACall: string);
var
  oPantalla: TfzaForm;
  oMenu: TMenuItem;
  oPermisos: IPermisosAplicacion;
  sPermiso: string;
  bPermitido: Boolean;
begin
  oPantalla := ARegistro.GetElement(ACall);
  if not Assigned(oPantalla) then
    raise EValidacionBBDD.CreateFmt(TextoConsultoria(
      'No existe el mantenimiento «%s».'), [ACall]);
  sPermiso := 'menu.' + ACall;
  oMenu := oPantalla.mnMenuItem;
  if Assigned(oMenu) then
    sPermiso := ARegistro.CodigoMenu(oMenu);
  oPermisos := AOwner.Permisos;
  bPermitido := Assigned(oPermisos) and
    oPermisos.TienePermiso(sPermiso, PermisoAusenteCodigo(sPermiso));
  while Assigned(oMenu) and bPermitido do
  begin
    bPermitido := oMenu.Visible and oMenu.Enabled;
    oMenu := oMenu.Parent;
  end;
  if not bPermitido then
    raise EValidacionBBDD.CreateFmt(TextoConsultoria(
      'Falta el permiso para abrir «%s».'), [oPantalla.Caption]);
end;

procedure AbrirFacturaVentaConsultoria(AOwner: TComponent;
  const ANumero, ASerie: string);
var
  oAnfitrion: IAnfitrionPantallas;
  oPrincipal: TfrmBase;
  sCall: string;
begin
  if (ANumero = '') or (ASerie = '') then
    raise EValidacionBBDD.Create(TextoConsultoria(
      'Seleccione una factura con serie y número.'));
  if Supports(AOwner, IAnfitrionPantallas, oAnfitrion) then
  begin
    oPrincipal := AOwner as TfrmBase;
    sCall := ResolverCallFactura(
      CrearResolutorDestinoFacturaUniDAC(oPrincipal.ConexionPrincipal),
      ANumero, ASerie);
    ExigirAccesoDestino(oPrincipal, oAnfitrion.RegistroPantallas, sCall);
    ShowMto(AOwner, sCall, ANumero + ',' + ASerie);
  end;
end;

function ResolverDestinoWinForms(ARegistro: TfzaWinF;
  const ADestino: string): string;
var
  oDestino: TDestinoPestana;
begin
  Result := '';
  if SameText(Copy(ADestino, 1, Length(PREFIJO_DESTINO_WINFORMS)),
    PREFIJO_DESTINO_WINFORMS) then
    Result := Copy(ADestino, Length(PREFIJO_DESTINO_WINFORMS) + 1, MaxInt)
  else
    for oDestino in DestinosPestana do
      if SameText(ADestino, oDestino.Titulo) or
         SameText(ADestino, oDestino.Clase.ClassName) or
         SameText(ADestino, oDestino.Clase.QualifiedClassName) then
        Result := ARegistro.CallDeUnit(oDestino.Clase.QualifiedClassName);
end;

procedure ListarDestinosWinFormsConsultoria(AOwner: TComponent;
  ATitulos, AClaves: TStrings);
var
  oAnfitrion: IAnfitrionPantallas;
  oRegistro: TfzaWinF;
  oPantalla: TfzaForm;
  oMenu: TMenuItem;
  sTitulo: string;
  i: Integer;
begin
  if Supports(AOwner, IAnfitrionPantallas, oAnfitrion) then
  begin
    oRegistro := oAnfitrion.RegistroPantallas;
    for i := 0 to oRegistro.Count - 1 do
    begin
      oPantalla := oRegistro.Item(i);
      if (oPantalla.Call <> '') and not EsLlamadaConsultoria(oPantalla.Call)
         and Assigned(ClasePantalla(oPantalla.UnitForm)) then
      begin
        oMenu := oPantalla.mnMenuItem;
        sTitulo := oPantalla.Caption;
        if Assigned(oMenu) then
        begin
          sTitulo := StripHotkey(oMenu.Caption);
          if Assigned(oMenu.Parent) and (oMenu.Parent.Caption <> '') then
            sTitulo := StripHotkey(oMenu.Parent.Caption) + ' / ' + sTitulo;
        end;
        ATitulos.Add(sTitulo);
        AClaves.Add(PREFIJO_DESTINO_WINFORMS + oPantalla.Call);
      end;
    end;
  end;
end;

function EsMenuDestinoConsultoria(AOwner: TComponent; AMenu: TMenuItem;
  const ADestino: string): Boolean;
var
  oAnfitrion: IAnfitrionPantallas;
  oRegistro: TfzaWinF;
  sCall, sDestino: string;
begin
  Result := False;
  if (ADestino <> '') and Assigned(AMenu) and
     Supports(AOwner, IAnfitrionPantallas, oAnfitrion) then
  begin
    oRegistro := oAnfitrion.RegistroPantallas;
    sCall := oRegistro.CallRegistrado(AMenu);
    if sCall <> '' then
    begin
      sDestino := ResolverDestinoWinForms(oRegistro, ADestino);
      Result := SameText(sCall, sDestino) or
        (EsLlamadaConsultoria(ADestino) and SameText(sCall, ADestino)) or
        (SameText(ADestino, DestinoFacturaVentaConsultoria) and
         (SameText(sCall, 'Facturas') or SameText(sCall, 'FacturasSimplif')));
    end;
  end;
end;

procedure AbrirDestinoConsultoria(AOwner: TComponent;
  ARepo: TRepositorioPaginas; const ADestino, AClave, ASerie: string);
var
  oAnfitrion: IAnfitrionPantallas;
  oRegistro: TfzaWinF;
  oPagina: TPaginaExtension;
  sCall: string;
begin
  if Supports(AOwner, IAnfitrionPantallas, oAnfitrion) then
  begin
    oRegistro := oAnfitrion.RegistroPantallas;
    sCall := ResolverDestinoWinForms(oRegistro, ADestino);
    if sCall <> '' then
    begin
      ExigirAccesoDestino(AOwner as TfrmBase, oRegistro, sCall);
      ShowMto(AOwner, sCall, '',
        procedure(AFormulario: TForm)
        begin
          SituarDestino(AFormulario, AClave, ASerie);
        end, AClave <> '');
    end
    else if ARepo.BuscarDestinoPublicado(ADestino, oPagina) then
      AbrirMantenimientoConsultoria(AOwner, ARepo, oPagina, AClave)
    else
      raise EValidacionBBDD.CreateFmt(TextoConsultoria(
        'No existe el mantenimiento «%s».'), [ADestino]);
  end;
end;

initialization
  RegistrarPantalla(TfrmMtoConsultoria);

end.
