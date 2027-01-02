unit inMtoAsistenteVcl;

interface

uses
  System.JSON, System.Classes, System.SysUtils, Vcl.Forms, Vcl.Menus,
  frxClass,
  UniDataPaginasExtension,
  inLibAnalisisArticuloIA, inLibConexionesIntf;

type
  TPermiteMenuIa = function(AItem: TMenuItem;
    AConsultarVigencia: Boolean): Boolean of object;

  TFiltroChatIA = class(TComponent)
  private
    FId, FAmbito, FTexto, FCodigo, FResumen: string;
    FDesde, FHasta: TDateTime;
    FFicha: TForm;
    FAnterior, FAplicado: TBytes;
    FBusqueda: string;
    FActivo, FRevertir: Boolean;
    procedure Vincular(F: TForm);
  protected
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
  public
    function Proponer(F: TForm; const AAmbito, ATexto, ACodigo,
      ANombre: string; AArgs: TJSONObject): string;
    function Vigente(const AAmbito, AId: string; ADeshacer: Boolean):
      Boolean;
    function Aplicar(F: TForm; const AAmbito, AId: string;
      ADeshacer: Boolean): string;
    function EsAlbaranes: Boolean;
  end;

function FiltroChatIA(AOwner: TComponent): TFiltroChatIA;
function PrepararTutorialIA(ARaiz: TMenuItem; APermite: TPermiteMenuIa;
  AForm: TForm; ADatos: TJSONObject): string;

function TextoPaginaIA(APagina: TfrxReportPage): string;
function EsMenuInformeIA(AItem: TMenuItem): Boolean;
function EsVentanaInformeIA(AForm: TForm): Boolean;
function OperarAvisoIA(AForm: TForm; const AOrden: string;
  AArgs: TJSONObject): string;
function OperarMenuIa(ARaiz: TMenuItem; APermite: TPermiteMenuIa;
  const AOrden: string; AArgs: TJSONObject): string;
function OperarVentanaIa(AForm: TForm; const AOrden: string;
  AArgs: TJSONObject): string;
function OperarConsultoriaIa(AOwner: TForm; ARepo: TRepositorioPaginas;
  const AOrden: string; AArgs: TJSONObject): string;

function MenuListadoIA(AOwner: TForm; const AListado: string): TMenuItem;
function PrepararListadoIA(AOwner: TForm; AMenu: TMenuItem;
  const AConexiones: IServicioConexiones; const AEmpresa: string;
  AArgs: TJSONObject; out AResumen: string): TForm;
function OperarProgramaIA(ARaiz: TMenuItem; APermite: TPermiteMenuIa;
  AForm: TForm; const AOrden: string; AArgs: TJSONObject): string;
function ProponerCatalogoIA(AOwner: TForm;
  const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroCatalogoIA; out ALote: TCatalogoIA): string;
function RevisarLoteIA(AOwner: TForm;
  const AConexiones: IServicioConexiones; const ALote: TCatalogoIA): Boolean;
function ActivarLoteIA(ARepo: TRepositorioPaginas;
  const ALote: TCatalogoIA): string;
procedure PeriodoFiltroIA(const ATexto: string; out Desde, Hasta: TDateTime);

implementation

uses
  Winapi.Windows, Winapi.Messages, Vcl.Dialogs, inLibPuestoIA,
  System.StrUtils, System.Variants, cxFilter,
  cxGridDBTableView,
  cxGrid, cxGridTableView, cxGridCustomTableView, inMtoGen, JvInspector,
  System.UITypes, System.RegularExpressions, Vcl.Controls, Vcl.StdCtrls,
  Vcl.Buttons, cxTextEdit, cxButtons, cxDBEdit, frxPreview, frxDesgn,
  System.Generics.Collections, System.Generics.Defaults, System.Math,
  inMtoModalAsistentePromocion, inMtoProyectoConsultoria, inMtoPreviewExcel,
  Vcl.ExtCtrls, cxDataStorage, cxCustomData, cxLabel, cxMemo,
  UniDataArticulos, inMtoArticulos, inLibMensajesVcl, inMtoModalGenImp,
  cxCalendar, cxRadioGroup, cxCheckBox, cxPC, Data.DB, cxSpinEdit,
  cxCurrencyEdit, cxDropDownEdit, cxMaskEdit, System.DateUtils,
  inMtoModalImpMultiFiltro, inMtoModalImpDocsProveedor,
  inMtoModalImpEfectosPago, inMtoModalImpLibrosIva,
  inMtoModalImpMovVentasArt, inMtoModalImpComparativaVentas,
  inMtoModalImpBalanceTallas, inMtoModalImpBalanceSinTallas,
  UniDataProveedoresIA, inLibAnalisisProveedoresIA;

type
  TfrmCatalogoIA = class(TForm)
  private
    FEstado, FAviso: TcxLabel;
    FVista: TcxGridTableView;
    FResumen: TcxMemo;
    FCompartir: TcxButton;
    FConsulta: TThread;
    FEspera: TTimer;
    FResultado, FAnterior: TCatalogoIA;
    FActivar: Boolean;
    FConexiones: IServicioConexiones;
    FFiltro: TFiltroCatalogoIA;
    procedure Preparar(const AConexiones: IServicioConexiones;
      const AFiltro: TFiltroCatalogoIA);
    procedure Consultar;
    procedure Completar(Sender: TObject);
    procedure MostrarFilas;
  public
    destructor Destroy; override;
  end;

procedure TfrmCatalogoIA.Preparar(
  const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroCatalogoIA);
var
  Rejilla: TcxGrid;
  Superior, Inferior: TPanel;
  Cerrar: TcxButton;
  Ambito: string;

  procedure Columna(const ARotulo: string; AAncho: Integer;
    ANumerica: Boolean = False);
  var
    C: TcxGridColumn;
  begin
    C := FVista.CreateColumn;
    C.Caption := ARotulo;
    C.Width := ScaleValue(AAncho);
    if ANumerica then
      C.DataBinding.ValueTypeClass := TcxFloatValueType
    else
      C.DataBinding.ValueTypeClass := TcxStringValueType;
  end;

begin
  FConexiones := AConexiones;
  FFiltro := AFiltro;
  Ambito := 'Empresa ' + AFiltro.Empresa;
  if AFiltro.Almacen <> '' then
    Ambito := Ambito + ' · Almacén ' + AFiltro.Almacen;
  if AFiltro.Caja <> '' then
    Ambito := Ambito + ' · Caja ' + AFiltro.Caja;
  Caption := 'Propuestas de promoción · ' + Ambito;
  Position := poScreenCenter;
  Font.Name := 'Segoe UI';
  Font.Size := 10;
  ClientWidth := ScaleValue(1160);
  ClientHeight := ScaleValue(720);
  Constraints.MinWidth := ScaleValue(720);
  Constraints.MinHeight := ScaleValue(520);
  Superior := TPanel.Create(Self);
  Superior.Parent := Self;
  Superior.Align := alTop;
  Superior.Height := ScaleValue(86);
  Superior.BevelOuter := bvNone;
  FEstado := TcxLabel.Create(Self);
  FEstado.Parent := Superior;
  FEstado.AutoSize := False;
  FEstado.Properties.WordWrap := True;
  FEstado.SetBounds(ScaleValue(14), ScaleValue(8),
    Superior.Width - ScaleValue(28), ScaleValue(74));
  FEstado.Anchors := [akLeft, akTop, akRight];
  FEstado.Caption := 'Analizando el catálogo…' + sLineBreak +
    AFiltro.Criterio + sLineBreak + AFiltro.Periodos;
  Inferior := TPanel.Create(Self);
  Inferior.Parent := Self;
  Inferior.Align := alBottom;
  Inferior.Height := ScaleValue(220);
  Inferior.BevelOuter := bvNone;
  FAviso := TcxLabel.Create(Self);
  FAviso.Parent := Inferior;
  FAviso.AutoSize := False;
  FAviso.Properties.WordWrap := True;
  FAviso.SetBounds(ScaleValue(12), ScaleValue(4),
    Inferior.Width - ScaleValue(24), ScaleValue(45));
  FAviso.Anchors := [akLeft, akTop, akRight];
  FAviso.Caption := 'Solo se compartirá el resumen de abajo. En lenguaje ' +
    'natural se envía al proveedor conectado. El filtro de la tabla ' +
    'solo cambia la vista. No se crea ninguna promoción.';
  FResumen := TcxMemo.Create(Self);
  FResumen.Parent := Inferior;
  FResumen.Properties.ReadOnly := True;
  FResumen.Properties.ScrollBars := ssVertical;
  FResumen.SetBounds(ScaleValue(14), ScaleValue(50),
    Inferior.Width - ScaleValue(28), ScaleValue(118));
  FResumen.Anchors := [akLeft, akTop, akRight];
  Cerrar := TcxButton.Create(Self);
  Cerrar.Parent := Inferior;
  Cerrar.SetBounds(Inferior.Width - ScaleValue(370), ScaleValue(178),
    ScaleValue(160), ScaleValue(32));
  Cerrar.Anchors := [akTop, akRight];
  Cerrar.Cancel := True;
  Cerrar.Caption := 'Cerrar sin compartir';
  Cerrar.ModalResult := mrCancel;
  FCompartir := TcxButton.Create(Self);
  FCompartir.Parent := Inferior;
  FCompartir.SetBounds(Inferior.Width - ScaleValue(200), ScaleValue(178),
    ScaleValue(186), ScaleValue(32));
  FCompartir.Anchors := [akTop, akRight];
  FCompartir.Caption := 'Enviar resumen al chat';
  FCompartir.Enabled := False;
  FCompartir.ModalResult := mrOk;
  if FActivar then
  begin
    Caption := 'Confirmar publicación en el TPV · ' + Ambito;
    Cerrar.Caption := 'Cancelar';
    FCompartir.Caption := 'Crear y activar todas';
    FAviso.Caption := 'Se aplicarán a todas las referencias de esta ' +
      'lista, incluso si filtras la vista. Comprueba el margen y otras ' +
      'ofertas vigentes. No se modificarán las tarifas.';
  end;
  Rejilla := TcxGrid.Create(Self);
  Rejilla.Parent := Self;
  Rejilla.Align := alClient;
  FVista := Rejilla.CreateView(TcxGridTableView) as TcxGridTableView;
  Rejilla.Levels.Add.GridView := FVista;
  FVista.OptionsData.Editing := False;
  FVista.OptionsData.Inserting := False;
  FVista.OptionsData.Deleting := False;
  FVista.OptionsView.GroupByBox := True;
  FVista.OptionsView.CellAutoHeight := True;
  Columna('Artículo', 110);
  Columna('Descripción', 210);
  Columna('Unidad', 68);
  Columna('Stock', 75, True);
  Columna('Vendidas', 80, True);
  Columna('Anteriores', 88, True);
  Columna('Devueltas', 84, True);
  Columna('Propuesta para 7 días', 385);
  FEspera := TTimer.Create(Self);
  FEspera.Enabled := False;
  FEspera.Interval := 150;
  FEspera.OnTimer := Completar;
  FConsulta := TThread.CreateAnonymousThread(
    procedure
    begin
      Consultar;
    end);
  FConsulta.FreeOnTerminate := False;
  FConsulta.Start;
  FEspera.Enabled := True;
end;

procedure TfrmCatalogoIA.Consultar;
begin
  FResultado := ConsultarCatalogoIA(FConexiones, FFiltro);
end;

procedure TfrmCatalogoIA.MostrarFilas;
var
  I: Integer;
  Fila: TCandidatoIA;
begin
  FVista.BeginUpdate;
  try
    FVista.DataController.RecordCount := Length(FResultado.Filas);
    for I := 0 to High(FResultado.Filas) do
    begin
      Fila := FResultado.Filas[I];
      FVista.DataController.Values[I, 0] := Fila.Codigo;
      FVista.DataController.Values[I, 1] := Fila.Nombre;
      FVista.DataController.Values[I, 2] := Fila.Unidad;
      FVista.DataController.Values[I, 3] := Fila.Stock;
      FVista.DataController.Values[I, 4] := Fila.Vendido;
      FVista.DataController.Values[I, 5] := Fila.Anterior;
      FVista.DataController.Values[I, 6] := Fila.Devuelto;
      FVista.DataController.Values[I, 7] :=
        OfertaCatalogoIA(Fila.Grupo(FFiltro));
    end;
  finally
    FVista.EndUpdate;
  end;
  FEstado.Caption := Format('%d artículos coinciden · %s',
    [Length(FResultado.Filas), FFiltro.Criterio]) + sLineBreak +
    FFiltro.Periodos + sLineBreak +
    'Arrastra la columna Propuesta al área de agrupación para ver ' +
    'las campañas. Revisa las variantes y el margen antes de descontar.';
  if FActivar then
  begin
    FEstado.Caption := 'Revisa las promociones antes de activarlas. ' +
      'Solo se incluyen descuentos de segunda unidad.' + sLineBreak +
      'Empresa ' + FFiltro.Empresa + ' · Almacenes aprobados en el ' +
      'análisis. No se incluyen las acciones de exposición y venta cruzada.';
    FResumen.Text := FResultado.ResumenLote;
    if FFiltro.Almacen <> '' then
      FResumen.Lines.Add('Solo almacén ' + FFiltro.Almacen)
    else
      FResumen.Lines.Add('Todos los almacenes de la empresa ' +
        FFiltro.Empresa);
  end
  else
    FResumen.Text := FResultado.Resumen;
  FCompartir.Enabled := True;
end;

procedure TfrmCatalogoIA.Completar(Sender: TObject);
var
  Revisado: TCatalogoIA;
begin
  if WaitForSingleObject(FConsulta.Handle, 0) = WAIT_OBJECT_0 then
  begin
    FEspera.Enabled := False;
    if Assigned(FConsulta.FatalException) then
      FEstado.Caption := 'No se pudo consultar el catálogo. Comprueba ' +
        'la conexión y los permisos. No se han enviado datos.'
    else if FActivar then
    begin
      Revisado := FResultado.Activables;
      FResultado := Revisado;
      if FAnterior.MismoLote(FResultado) and (Date = FFiltro.Hoy) then
        MostrarFilas
      else
        FEstado.Caption := 'Han cambiado las referencias, las cifras o ' +
          'el día del análisis. Vuelve a solicitar las propuestas.';
    end
    else
      MostrarFilas;
  end;
end;

destructor TfrmCatalogoIA.Destroy;
begin
  if Assigned(FEspera) then
    FEspera.Enabled := False;
  FConsulta.Free;
  inherited;
end;

// Los datos permanecen en el canal de sesión. El cliente pide permiso
// antes de incluir un resultado en una petición al proveedor de IA.

function ProponerCatalogoIA(AOwner: TForm;
  const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroCatalogoIA; out ALote: TCatalogoIA): string;
var
  Catalogo: TCatalogoIA;
  Ventana: TfrmCatalogoIA;
begin
  ALote := Default(TCatalogoIA);
  Result := 'Consulta cerrada sin compartir datos. No hagas cambios.';
  if EsPuestoIA then
  begin
    Catalogo := ConsultarCatalogoIA(AConexiones, AFiltro);
    Result := Catalogo.Resumen;
    ALote := Catalogo;
  end
  else
  begin
    Ventana := TfrmCatalogoIA.CreateNew(AOwner);
    try
      Ventana.Preparar(AConexiones, AFiltro);
      if (Ventana.ShowModal = mrOk) and Ventana.FCompartir.Enabled then
      begin
        Result := Ventana.FResultado.Resumen;
        ALote := Ventana.FResultado;
      end;
    finally
      Ventana.Free;
    end;
  end;
end;

function RevisarLoteIA(AOwner: TForm;
  const AConexiones: IServicioConexiones; const ALote: TCatalogoIA): Boolean;
var
  Ventana: TfrmCatalogoIA;
  Revisado: TCatalogoIA;
begin
  if EsPuestoIA then
  begin
    Revisado := ConsultarCatalogoIA(AConexiones, ALote.Filtro).Activables;
    Result := ALote.MismoLote(Revisado);
  end
  else
  begin
    Ventana := TfrmCatalogoIA.CreateNew(AOwner);
    try
      Ventana.FActivar := True;
      Ventana.FAnterior := ALote;
      Ventana.Preparar(AConexiones, ALote.Filtro);
      Result := (Ventana.ShowModal = mrOk) and Ventana.FCompartir.Enabled
        and ALote.MismoLote(Ventana.FResultado);
    finally
      Ventana.Free;
    end;
  end;
end;

function ActivarLoteIA(ARepo: TRepositorioPaginas;
  const ALote: TCatalogoIA): string;
begin
  Result := PublicarLoteAsistente(ARepo, PlantillaPromocionAsistente, ALote);
end;

function Dato(AArgs: TJSONObject; const AClave: string): string;
var
  V: TJSONValue;
begin
  V := AArgs.GetValue(AClave);
  Result := '';
  if V is TJSONString then
    Result := Trim(V.Value);
end;

procedure Agregar(var ASalida: string; const ALinea, AFiltro: string);
begin
  if (Length(ASalida) < 2000) and
    ((AFiltro = '') or ContainsText(ALinea, AFiltro)) then
    ASalida := ASalida + Copy(ALinea, 1, 320) + sLineBreak;
end;

function EsMenuInformeIA(AItem: TMenuItem): Boolean;
begin
  Result := Assigned(AItem) and Assigned(AItem.Parent) and
    (MatchText(AItem.Parent.Name, ['mnuAlmacenInformes', 'mnuTPVListados',
      'mnuComprasListados', 'Listados1']) or
    MatchText(AItem.Name, ['mnuListadoLibrosIva',
      'mnuInformesPersonalizadosTickets']));
end;

function EsVentanaInformeIA(AForm: TForm): Boolean;
begin
  Result := Assigned(AForm) and ((AForm is TfrmPrint) or
    (AForm is TfrxDesignerForm) or (AForm is TfrmMtoPreviewExcel) or
    (AForm is TfrxPreviewForm) or
    MatchText(AForm.ClassName, ['TfrmModalListadoVentas',
      'TInformesPersonalizadosTickets', 'TSelectorInformeTicket',
      'TfrmMtoModalGenImpEle']));
end;

function PrepararTutorialIA(ARaiz: TMenuItem; APermite: TPermiteMenuIa;
  AForm: TForm; ADatos: TJSONObject): string;
var
  Rutas, Acciones: TJSONObject;
  Estado: string;

  procedure AgregarRutas(Padre: TMenuItem; const Prefijo: string);
  var
    I: Integer;
    Item: TMenuItem;
    Ruta: string;
  begin
    for I := 0 to Padre.Count - 1 do
    begin
      Item := Padre.Items[I];
      if Item.Visible and Item.Enabled then
      begin
        Ruta := Prefijo + Trim(StripHotkey(Item.Caption));
        if Item.Count > 0 then
          AgregarRutas(Item, Ruta + ' → ')
        else if MatchStr(Item.Name, ['mnuArticulos', 'mnuClientes',
          'mnuProveedores', 'mnuInventarios', 'mnuConsultaStocks',
          'Pedidos1', 'Albaranes1', 'Sesiones1', 'mnuPedidosVenta',
          'mnuAlbaranesVenta', 'mnuMenuCaja', 'mnuCajaOperacionesHist',
          'mnuMovVentasArt', 'mnuTarifasEspecialesRebajas',
          'mnuSesionesCambioTarifa', 'mnuParmetrosdeEntorno',
          'mnuCajaParam', 'mnuFamilias']) and APermite(Item, False) then
          Rutas.AddPair(Item.Name, Ruta);
      end;
    end;
  end;

  procedure Parametros;
  var
    Componente: TComponent;
    Inspector: TJvInspector;
    Item: TJvCustomInspectorItem;
  begin
    Estado := 'parametros';
    Componente := AForm.FindComponent('JvInspector1');
    if Componente is TJvInspector then
    begin
      Inspector := TJvInspector(Componente);
      Item := Inspector.Selected;
      if Inspector.Showing and Assigned(Item) and
        not (Item is TJvInspectorCustomCategoryItem) and
        (StartsText('app', Item.Name) or StartsText('vger', Item.Name)) then
      begin
        ADatos.AddPair('parametro', Item.Name);
        if Inspector.ReadOnly or Item.ReadOnly or not Inspector.Enabled then
          Acciones.AddPair('lectura', '1');
      end;
    end;
  end;

  procedure Mantenimiento(M: TfrmMtoGen);
  begin
    Estado := 'consulta';
    if M.dsTablaG.State in [dsInsert, dsEdit] then
    begin
      if M.dsTablaG.State = dsInsert then
        Estado := 'alta'
      else
        Estado := 'edicion';
      if M.actGrabarRegistro.Enabled and M.actGrabarRegistro.Visible then
        Acciones.AddPair('guardar',
          ShortCutToText(M.actGrabarRegistro.ShortCut));
      if M.btnCancelar.Showing and M.btnCancelar.Enabled then
        Acciones.AddPair('cancelar', 'Cancelar');
    end
    else if M.dsTablaG.State = dsBrowse then
    begin
      if M.pcPantalla.ActivePage = M.tsLista then
        Estado := 'lista'
      else if M.pcPantalla.ActivePage = M.tsFicha then
        Estado := 'ficha';
      if M.tsLista.TabVisible and M.tsLista.Enabled then
        Acciones.AddPair('lista', 'Lista');
      if M.tsFicha.TabVisible and M.tsFicha.Enabled then
        Acciones.AddPair('ficha', 'Ficha');
      if M.edtBusqGlobal.Showing and M.edtBusqGlobal.Enabled then
        Acciones.AddPair('buscar', 'Texto a buscar');
      if M.actInsertarRegistro.Enabled and M.actInsertarRegistro.Visible then
        Acciones.AddPair('alta',
          ShortCutToText(M.actInsertarRegistro.ShortCut));
      if M.actEditarRegistro.Enabled and M.actEditarRegistro.Visible then
        Acciones.AddPair('editar',
          ShortCutToText(M.actEditarRegistro.ShortCut));
    end;
  end;

begin
  // Sólo metadatos de interfaz. No leer títulos, campos ni filas.
  Rutas := TJSONObject.Create;
  ADatos.AddPair('rutas', Rutas);
  Acciones := TJSONObject.Create;
  ADatos.AddPair('acciones', Acciones);
  Estado := 'inicio';
  if Assigned(AForm) then
  begin
    ADatos.AddPair('clase', AForm.ClassName);
    Estado := 'ventana';
    if MatchStr(AForm.ClassName, ['TfrmMtoAppParam', 'TfrmMtoCajaParam']) then
      Parametros
    else if AForm.ClassName = 'TfrmAjustesIA' then
    begin
      Estado := 'parametros';
      if Assigned(AForm.ActiveControl) then
        ADatos.AddPair('parametro', AForm.ActiveControl.Name);
    end
    else if AForm is TfrmMtoGen then
      Mantenimiento(TfrmMtoGen(AForm))
    else if AForm is TfrmPrint then
      Estado := 'informe'
    else if EsVentanaInformeIA(AForm) then
      Estado := 'vista'
    else if Application.ModalLevel > 0 then
      Estado := 'dialogo';
  end;
  if (Application.ModalLevel = 0) and
    not MatchStr(Estado, ['alta', 'edicion']) then
    AgregarRutas(ARaiz, '');
  ADatos.AddPair('estado', Estado);
  Result := 'OK';
end;

function NormalizarIA(const S: string): string;
begin
  Result := LowerCase(Trim(StripHotkey(S)));
  Result := Result.Replace('á', 'a').Replace('é', 'e').Replace('í', 'i');
  Result := Result.Replace('ó', 'o').Replace('ú', 'u').Replace('ü', 'u');
  Result := Result.Replace('>', '/').Replace(' /', '/').Replace('/ ', '/');
end;

function EsEnvioExternoIA(const S: string): Boolean;
begin
  Result := TRegEx.IsMatch(NormalizarIA(S),
    'enviar|envio|correo|e.?mail|whatsapp|subir|sincronizar|telema');
end;

function SensibleIA(const S: string): Boolean;
begin
  Result := TRegEx.IsMatch(NormalizarIA(S), 'clave|password|token|' +
    'secreto|contrasena|contraseña|credencial|logon|permisos|iban|' +
    'banco|bancari|apikey|api.key|cvv|certificado|pinpad|tarjeta|' +
    'ejecutarscript|conexion|cadena_con|perfil|firma.digital');
end;

type
  TReglaFiltroIA = record
    Campo, Rotulo, Texto: string;
    Operador: TcxFilterOperatorKind;
    Valor: Variant;
  end;

function FiltroChatIA(AOwner: TComponent): TFiltroChatIA;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to AOwner.ComponentCount - 1 do
    if AOwner.Components[I] is TFiltroChatIA then
      Result := TFiltroChatIA(AOwner.Components[I]);
  if not Assigned(Result) then
    Result := TFiltroChatIA.Create(AOwner);
end;

procedure TFiltroChatIA.Vincular(F: TForm);
begin
  if Assigned(FFicha) then
    FFicha.RemoveFreeNotification(Self);
  FFicha := F;
  if Assigned(F) then
    F.FreeNotification(Self);
end;

procedure TFiltroChatIA.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FFicha) then
  begin
    FFicha := nil;
    FId := '';
    FAnterior := nil;
    FAplicado := nil;
  end;
end;

function TFiltroChatIA.EsAlbaranes: Boolean;
begin
  Result := FCodigo <> '';
end;

function TFiltroChatIA.Vigente(const AAmbito, AId: string;
  ADeshacer: Boolean): Boolean;
begin
  Result := (FId <> '') and (AId = FId) and (FAmbito = AAmbito) and
    (FRevertir = ADeshacer);
end;

function TipoFiltroIA(C: TcxGridDBColumn): string;
var
  Campo: TField;
begin
  Result := '';
  Campo := C.DataBinding.Field;
  if C.Visible and Assigned(Campo) and (C.Caption <> '') and
    not SensibleIA(C.Caption + ' ' + C.DataBinding.FieldName) then
    case Campo.DataType of
      ftString, ftWideString, ftFixedChar, ftFixedWideChar:
        Result := 'texto';
      ftCurrency, ftBCD, ftFMTBcd, ftInteger, ftSmallint, ftWord,
        ftLargeint, ftFloat, ftSingle, ftExtended, ftLongWord,
        ftShortint, ftByte, ftAutoInc:
        Result := 'numero';
      ftDate, ftDateTime, ftTimeStamp: Result := 'fecha';
    end;
end;

function FechaFiltroIA(const S: string): TDateTime;
var
  Fecha: TDateTime;
begin
  if not TRegEx.IsMatch(S, '^\d{4}-\d\d-\d\d$') or
    not TryEncodeDate(StrToInt(Copy(S, 1, 4)), StrToInt(Copy(S, 6, 2)),
    StrToInt(Copy(S, 9, 2)), Fecha) then
    raise EArgumentException.Create('Usa una fecha válida AAAA-MM-DD.');
  Result := Fecha;
end;

procedure PeriodoFiltroIA(const ATexto: string; out Desde, Hasta: TDateTime);
begin
  // El límite superior excluye la medianoche del día siguiente.
  if TRegEx.IsMatch(ATexto, '^\d{4}-\d\d$') then
  begin
    Desde := FechaFiltroIA(ATexto + '-01');
    if ATexto = '9999-12' then
      raise EArgumentException.Create('Mes fuera de rango.');
    Hasta := IncMonth(Desde, 1);
  end
  else if (Length(ATexto) = 22) and (Copy(ATexto, 11, 2) = '..') then
  begin
    Desde := FechaFiltroIA(Copy(ATexto, 1, 10));
    Hasta := FechaFiltroIA(Copy(ATexto, 13, 10));
    if (Hasta < Desde) or (Hasta >= EncodeDate(9999, 12, 31)) then
      raise EArgumentException.Create('Revisa el intervalo de fechas.');
    Hasta := Hasta + 1;
  end
  else
    raise EArgumentException.Create('Indica el mes AAAA-MM o el ' +
      'intervalo AAAA-MM-DD..AAAA-MM-DD.');
end;

type
  TClaseListadoIA = class of TfrmPrintMultiFiltro;
  TListadoIA = record
    Clave, Menu: string;
    Clase: TClaseListadoIA;
  end;

const
  ListadosIA: array[0..12] of TListadoIA = (
    (Clave: 'documentos_proveedor'; Menu: 'mnuListadoDocsProveedor';
      Clase: TfrmPrintDocsProveedor),
    (Clave: 'pagos'; Menu: 'mnuListadoEfectosPago';
      Clase: TfrmPrintEfectosPago),
    (Clave: 'cobros'; Menu: 'mnuListadoEfectosCobro';
      Clase: TfrmPrintEfectosPago),
    (Clave: 'iva'; Menu: 'mnuListadoLibrosIva';
      Clase: TfrmPrintLibrosIva),
    (Clave: 'expedidas'; Menu: 'mnuLibroFacturasExpedidas';
      Clase: TfrmPrintLibrosIva),
    (Clave: 'ventas_articulos'; Menu: 'mnuMovVentasArt';
      Clase: TfrmPrintMovVentasArt),
    (Clave: 'ventas_proveedores'; Menu: 'mnuMovVentasArt';
      Clase: TfrmPrintMovVentasArt),
    (Clave: 'ventas_familias'; Menu: 'mnuMovVentasArt';
      Clase: TfrmPrintMovVentasArt),
    (Clave: 'ventas_familia_proveedor'; Menu: 'mnuMovVentasArt';
      Clase: TfrmPrintMovVentasArt),
    (Clave: 'ventas_proveedor_familia'; Menu: 'mnuMovVentasArt';
      Clase: TfrmPrintMovVentasArt),
    (Clave: 'balance_tallas'; Menu: 'mnuBalanceAlmacenHorizontal';
      Clase: TfrmPrintBalanceTallas),
    (Clave: 'balance'; Menu: 'mnuBalanceAlmacenSinTallas';
      Clase: TfrmPrintBalanceSinTallas),
    (Clave: 'comparativa'; Menu: 'mnuComparativaVentas';
      Clase: TfrmPrintComparativaVentas));

function DefinicionListadoIA(const AListado: string): TListadoIA;
var
  Opcion: TListadoIA;
begin
  Result := Default(TListadoIA);
  for Opcion in ListadosIA do
    if Opcion.Clave = AListado then
      Result := Opcion;
  if not Assigned(Result.Clase) then
    raise EArgumentException.Create('Listado no disponible para preparar.');
end;

function MenuListadoIA(AOwner: TForm; const AListado: string): TMenuItem;
begin
  Result := AOwner.FindComponent(DefinicionListadoIA(AListado).Menu)
    as TMenuItem;
end;

function PrepararListadoIA(AOwner: TForm; AMenu: TMenuItem;
  const AConexiones: IServicioConexiones; const AEmpresa: string;
  AArgs: TJSONObject; out AResumen: string): TForm;
var
  Opcion: TListadoIA;
  Informe: TfrmPrintMultiFiltro;
  Campos: TStringList;
  Texto, Parte, Clave, Valor, Proveedor, Nombre, Empresa, Periodo: string;
  I: Integer;
  Desde, Hasta, Inicio, Fin: TDateTime;
  Documentos, Comparativa, Almacen: Boolean;
begin
  Opcion := DefinicionListadoIA(AArgs.GetValue<string>('listado'));
  if not Assigned(AMenu) or (AMenu.Name <> Opcion.Menu) or
    (AEmpresa = '') then
    raise EArgumentException.Create('Revisa el listado y la empresa.');
  Documentos := Opcion.Clase = TfrmPrintDocsProveedor;
  Comparativa := Opcion.Clase = TfrmPrintComparativaVentas;
  Almacen := Comparativa or (Opcion.Clase = TfrmPrintMovVentasArt) or
    (Opcion.Clase = TfrmPrintBalanceTallas) or
    (Opcion.Clase = TfrmPrintBalanceSinTallas);
  Periodo := Trim(AArgs.GetValue<string>('periodo'));
  if Opcion.Clave = 'cobros' then
  begin
    Desde := FechaFiltroIA(Periodo);
    Hasta := Desde;
  end
  else
  begin
    PeriodoFiltroIA(Periodo, Desde, Hasta);
    Hasta := Hasta - 1;
  end;
  Texto := Trim(AArgs.GetValue<string>('filtros'));
  Campos := TStringList.Create;
  try
    if Texto <> '' then
      for Parte in Texto.Split([';']) do
      begin
        I := Pos('=', Parte);
        Clave := LowerCase(Trim(Copy(Parte, 1, I - 1)));
        Valor := Trim(Copy(Parte, I + 1, MaxInt));
        if (I <= 1) or (Valor = '') or (Campos.IndexOfName(Clave) >= 0)
          or not (MatchStr(Clave, ['almacen', 'proveedor']) or
          (Documentos and MatchStr(Clave, ['tipo', 'serie'])) or
          ((Documentos or (Almacen and not Comparativa)) and
           (Clave = 'temporada')) or
          (Almacen and MatchStr(Clave, ['familia', 'articulo', 'empresa']))
          or (Comparativa and (Clave = 'comparar'))) then
          raise EArgumentException.Create('Filtro no válido o repetido ' +
            'para este listado. Revisa las condiciones.');
        Campos.Values[Clave] := Valor;
      end;
    Empresa := AEmpresa;
    if Campos.Values['empresa'] <> '' then
    begin
      if Campos.Values['empresa'] <> 'todas' then
        raise EArgumentException.Create('Usa la empresa activa o todas.');
      Empresa := '';
    end;
    Proveedor := Campos.Values['proveedor'];
    if Proveedor <> '' then
      Proveedor := ProveedorFiltroIA(AConexiones,
        Campos.Values['proveedor'], Nombre);
    Informe := Opcion.Clase.Create(AOwner);
    try
      Informe.NombreIconoMenu := Opcion.Menu;
      if Opcion.Clave = 'cobros' then
        TfrmPrintEfectosPago(Informe).ConfigurarCobros
      else if Opcion.Clave = 'expedidas' then
        TfrmPrintLibrosIva(Informe).ConfigurarExpedidas;
      Informe.PrepararSeleccion(Desde, Hasta, Empresa,
        Campos.Values['almacen'], Proveedor, Campos.Values['temporada'],
        Campos.Values['articulo'], Campos.Values['familia']);
      AResumen := 'Te recomiendo «' + StripHotkey(AMenu.Caption) +
        '».' + sLineBreak;
      if Documentos then
        TfrmPrintDocsProveedor(Informe).SeleccionarDocumentos(
          Campos.Values['tipo'], Campos.Values['serie'])
      else if Comparativa then
      begin
        if Campos.Values['comparar'] = '' then
        begin
          Inicio := IncYear(Desde, -1);
          Fin := IncYear(Hasta, -1);
        end
        else
        begin
          PeriodoFiltroIA(Campos.Values['comparar'], Inicio, Fin);
          Fin := Fin - 1;
        end;
        TfrmPrintComparativaVentas(Informe).SeleccionarComparacion(
          Inicio, Fin);
        AResumen := AResumen + 'Comparado con ' +
          DateToStr(Inicio) + ' a ' + DateToStr(Fin) + sLineBreak;
      end
      else if MatchStr(Opcion.Clave, ['ventas_familia_proveedor',
        'ventas_proveedor_familia']) then
      begin
        var Niveles := TNivelesRankingIA.Desde(Copy(Opcion.Clave, 8, MaxInt));
        TfrmPrintMovVentasArt(Informe).AgruparRankingArticulos(
          Niveles.Primero, Niveles.Segundo);
        AResumen := AResumen + Niveles.Titulo + sLineBreak +
          'Por unidades netas, de mayor a menor.' + sLineBreak;
      end
      else if MatchStr(Opcion.Clave, ['ventas_proveedores',
        'ventas_familias']) then
      begin
        TfrmPrintMovVentasArt(Informe).AgruparRanking(
          Opcion.Clave = 'ventas_proveedores');
        AResumen := AResumen + 'Agrupado por ' +
          Copy(Opcion.Clave, 8, MaxInt) + sLineBreak;
      end;
      if Opcion.Clave = 'cobros' then
        AResumen := AResumen + 'Corte a ' + DateToStr(Hasta)
      else
        AResumen := AResumen + 'Del ' + DateToStr(Desde) +
          ' al ' + DateToStr(Hasta);
      if Empresa <> '' then
        AResumen := AResumen + ' · Empresa ' + Empresa;
      if Texto <> '' then
        AResumen := AResumen + sLineBreak + Texto;
      AResumen := AResumen + sLineBreak + 'Filtros preparados. Revisa ' +
        'el listado en tu ventana y elige la salida. No se ha generado ' +
        'ni enviado el informe.';
      Result := Informe;
    except
      Informe.Free;
      raise;
    end;
  finally
    Campos.Free;
  end;
end;

function ReglasFiltroIA(V: TcxGridDBTableView; const S: string;
  out AResumen: string): TArray<TReglaFiltroIA>;
var
  Partes: TArray<string>;
  Parte, Clave, Signo, Tipo: string;
  I, Encontradas: Integer;
  M: TMatch;
  C: TcxGridDBColumn;
  R: TReglaFiltroIA;
  Numero: Double;
begin
  Result := nil;
  AResumen := '';
  Partes := S.Split([';']);
  if (Length(Partes) < 1) or (Length(Partes) > 8) then
    raise EArgumentException.Create('Usa de una a ocho condiciones.');
  for Parte in Partes do
  begin
    M := TRegEx.Match(Trim(Parte),
      '^([^=<>~!]+?)\s*(>=|<=|<>|!=|=|>|<|~)\s*(.+)$');
    if not M.Success then
      raise EArgumentException.Create('Ejemplo /filtro Estado=ABIERTO');
    Clave := NormalizarIA(M.Groups[1].Value);
    Signo := M.Groups[2].Value;
    R := Default(TReglaFiltroIA);
    R.Texto := Trim(M.Groups[3].Value);
    if (R.Texto = '') or (Clave = '') then
      raise EArgumentException.Create('Revisa el campo y el valor.');
    Encontradas := 0;
    for I := 0 to V.VisibleColumnCount - 1 do
    begin
      C := V.VisibleColumns[I] as TcxGridDBColumn;
      if ((Clave = NormalizarIA(C.Caption)) or
        (Clave = NormalizarIA(C.DataBinding.FieldName))) and
        (TipoFiltroIA(C) <> '') then
      begin
        Inc(Encontradas);
        R.Campo := C.DataBinding.FieldName;
        R.Rotulo := C.Caption;
        Tipo := TipoFiltroIA(C);
      end;
    end;
    if Encontradas <> 1 then
      raise EArgumentException.Create('Columna no disponible o ambigua «' +
        Clave + '». Consulta /filtro para ver las columnas visibles.');
    case IndexStr(Signo, ['=', '!=', '<>', '>', '>=', '<', '<=', '~']) of
      0: R.Operador := foEqual;
      1, 2: R.Operador := foNotEqual;
      3: R.Operador := foGreater;
      4: R.Operador := foGreaterEqual;
      5: R.Operador := foLess;
      6: R.Operador := foLessEqual;
      7: R.Operador := foContains;
    end;
    if (Signo = '~') and (Tipo <> 'texto') then
      raise EArgumentException.Create('Usa ~ solo en columnas de texto.');
    if Tipo = 'fecha' then
      R.Valor := VarFromDateTime(FechaFiltroIA(R.Texto))
    else if Tipo = 'numero' then
    begin
      if not TRegEx.IsMatch(R.Texto, '^-?\d+([.,]\d+)?$') or
        not TryStrToFloat(R.Texto.Replace(',', '.'), Numero,
          TFormatSettings.Invariant) then
        raise EArgumentException.Create('Revisa la cifra de ' + R.Rotulo);
      R.Valor := Numero;
    end
    else
      R.Valor := R.Texto;
    AResumen := AResumen + sLineBreak + R.Rotulo + ' ' +
      IfThen(Signo = '~', 'contiene', Signo) + ' ' + R.Texto;
    Result := Result + [R];
  end;
end;

function TFiltroChatIA.Proponer(F: TForm; const AAmbito, ATexto, ACodigo,
  ANombre: string; AArgs: TJSONObject): string;
var
  V: TcxGridDBTableView;
  C: TcxGridDBColumn;
  I: Integer;
  Resumen, Tipo: string;
  Desde, Hasta: TDateTime;
begin
  Desde := 0;
  Hasta := 0;
  if ACodigo <> '' then
  begin
    PeriodoFiltroIA(ATexto, Desde, Hasta);
    Resumen := 'Compras / Albaranes' + sLineBreak +
      'Proveedor ' + ACodigo + ' · ' + ANombre + sLineBreak +
      'Fecha del albarán del ' + FormatDateTime('dd/mm/yyyy', Desde) +
      ' al ' + FormatDateTime('dd/mm/yyyy', Hasta - 1);
  end
  else
  begin
    if not (F is TfrmMtoGen) then
      raise EArgumentException.Create('Abre un mantenimiento en tu ventana.');
    V := TfrmMtoGen(F).cxGrdDBTabPrin;
    if (ATexto = '') then
    begin
      Result := 'Columnas de ' + F.ClassName;
      for I := 0 to V.VisibleColumnCount - 1 do
      begin
        C := V.VisibleColumns[I] as TcxGridDBColumn;
        Tipo := TipoFiltroIA(C);
        if Tipo <> '' then
          Result := Result + sLineBreak + C.Caption + ' · ' +
            C.DataBinding.FieldName + ' · ' + Tipo;
      end;
    end
    else
    begin
      ReglasFiltroIA(V, ATexto, Resumen);
      Resumen := StripHotkey(F.Caption) + Resumen;
    end;
  end;
  if ATexto <> '' then
  begin
    FId := TGUID.NewGuid.ToString;
    FAmbito := AAmbito;
    FTexto := ATexto;
    FCodigo := ACodigo;
    FResumen := Resumen;
    if EsAlbaranes then
    begin
      FDesde := Desde;
      FHasta := Hasta;
      Vincular(nil);
    end
    else
      Vincular(F);
    FRevertir := False;
    AArgs.AddPair('_filtro', FId);
    Result := 'Filtro propuesto en tu ventana' + sLineBreak + Resumen +
      sLineBreak + 'Al aplicarlo se sustituirán el filtro y la búsqueda ' +
      'actuales de la lista. No se modificarán documentos.';
  end;
end;

function TFiltroChatIA.Aplicar(F: TForm; const AAmbito, AId: string;
  ADeshacer: Boolean): string;
var
  M: TfrmMtoGen;
  V: TcxGridDBTableView;
  Reglas: TArray<TReglaFiltroIA>;
  Resumen, Busqueda: string;
  Antes, Ahora: TBytes;
  Activo: Boolean;
  Fecha, Proveedor: TcxGridDBColumn;

  function Guardar: TBytes;
  var
    Flujo: TMemoryStream;
  begin
    Flujo := TMemoryStream.Create;
    try
      V.DataController.Filter.SaveToStream(Flujo);
      SetLength(Result, Flujo.Size);
      if Flujo.Size > 0 then
        Move(Flujo.Memory^, Result[0], Flujo.Size);
    finally
      Flujo.Free;
    end;
  end;

  procedure Buscar(const Texto: string);
  begin
    M.tmrBusqGlobal.Enabled := False;
    M.edtBusqGlobal.Text := Texto;
    M.tmrBusqGlobal.Enabled := False;
  end;

  procedure Restaurar(const Datos: TBytes; const Texto: string;
    AActivo: Boolean);
  var
    Flujo: TBytesStream;
  begin
    Buscar(Texto);
    Flujo := TBytesStream.Create(Datos);
    try
      V.DataController.Filter.LoadFromStream(Flujo);
      V.DataController.Filter.Active := AActivo;
    finally
      Flujo.Free;
    end;
  end;

  procedure Cambiar;
  var
    R: TReglaFiltroIA;
  begin
    Buscar('');
    V.DataController.Filter.BeginUpdate;
    try
      V.DataController.Filter.Root.Clear;
      V.DataController.Filter.Root.BoolOperatorKind := fboAnd;
      if EsAlbaranes then
      begin
        V.DataController.Filter.Root.AddItem(Fecha, foGreaterEqual,
          VarFromDateTime(FDesde), FormatDateTime('dd/mm/yyyy', FDesde));
        V.DataController.Filter.Root.AddItem(Fecha, foLess,
          VarFromDateTime(FHasta), FormatDateTime('dd/mm/yyyy', FHasta));
        V.DataController.Filter.Root.AddItem(Proveedor, foEqual,
          FCodigo, FCodigo);
      end
      else
        for R in Reglas do
          V.DataController.Filter.Root.AddItem(
            V.GetColumnByFieldName(R.Campo), R.Operador, R.Valor, R.Texto);
    finally
      V.DataController.Filter.EndUpdate;
    end;
    V.DataController.Filter.Active := True;
  end;

begin
  if not Vigente(AAmbito, AId, ADeshacer) or not (F is TfrmMtoGen) or
    (Assigned(FFicha) and (F <> FFicha)) then
    raise EArgumentException.Create('Ya no es la misma ficha o propuesta.');
  M := TfrmMtoGen(F);
  V := M.cxGrdDBTabPrin;
  if not M.tsLista.TabVisible or (M.dsTablaG.State <> dsBrowse) or
    M.tmrBusqGlobal.Enabled or not M.Enabled then
    raise EArgumentException.Create('Termina la edición o espera a que ' +
      'la lista termine de cargar.');
  if not ADeshacer then
  begin
    if EsAlbaranes then
    begin
      if (M.ClassName <> 'TfrmMtoAlbaranesCompra') or
        not Assigned(M.dsTablaG.DataSet.FindField('FECHA_ALBC')) then
        raise EArgumentException.Create('No es la lista de albaranes.');
      Proveedor := V.GetColumnByFieldName('CODIGO_PRV_ALBC');
      if not Assigned(Proveedor) then
        raise EArgumentException.Create('Falta la columna Proveedor.');
      Fecha := V.GetColumnByFieldName('FECHA_ALBC');
      if not Assigned(Fecha) then
      begin
        // La fecha de movimiento de stock puede ser distinta.
        Fecha := V.CreateColumn as TcxGridDBColumn;
        Fecha.Visible := False;
        Fecha.VisibleForCustomization := False;
        Fecha.Caption := 'Fecha del albarán';
        Fecha.DataBinding.FieldName := 'FECHA_ALBC';
      end;
    end
    else
    begin
      Reglas := ReglasFiltroIA(V, FTexto, Resumen);
      if FResumen <> StripHotkey(F.Caption) + Resumen then
        raise EArgumentException.Create('Han cambiado las columnas.');
    end;
  end;
  M.pcPantalla.ActivePage := M.tsLista;
  if (M.pcPantalla.ActivePage <> M.tsLista) or
    (M.dsTablaG.State <> dsBrowse) then
    raise EArgumentException.Create('Revisa la pestaña Lista.');
  Antes := Guardar;
  Activo := V.DataController.Filter.Active;
  Busqueda := M.edtBusqGlobal.Text;
  if ADeshacer and ((Length(Antes) <> Length(FAplicado)) or
    (Length(Antes) = 0) or not CompareMem(@Antes[0], @FAplicado[0],
    Length(Antes)) or not Activo or (Busqueda <> '')) then
    raise EArgumentException.Create('El filtro ya cambió. No lo he tocado.');
  try
    if ADeshacer then
      Restaurar(FAnterior, FBusqueda, FActivo)
    else
    begin
      Cambiar;
      if V.DataController.FilteredRecordCount = 0 then
      begin
        FId := '';
        raise EArgumentException.Create('No hay coincidencias entre los ' +
          'registros cargados. Se conserva el filtro anterior.');
      end;
      Ahora := Guardar;
    end;
  except
    Restaurar(Antes, Busqueda, Activo);
    raise;
  end;
  if ADeshacer then
  begin
    FId := '';
    Result := 'Filtro y búsqueda anteriores restaurados.';
  end
  else
  begin
    FAnterior := Antes;
    FActivo := Activo;
    FBusqueda := Busqueda;
    FAplicado := Ahora;
    FRevertir := True;
    Vincular(F);
    Result := 'Filtro aplicado en tu lista. Registros que cumplen el ' +
      'filtro entre los cargados: ' +
      IntToStr(V.DataController.FilteredRecordCount) + '.' +
      sLineBreak + FResumen;
  end;
end;

type
  TListaProgramaIA = record
    Opciones: TJSONArray;
    Filtro, Zona, Accion, Estado: string;
    Pagina, Prioridad, Total: Integer;
    Elegido: string;
    procedure AgregarOpcion(const ATipo, AId, ANombre: string;
      const AAlias: string = '');
    function Resumen(AArgs: TJSONObject): string;
  end;

procedure TListaProgramaIA.AgregarOpcion(const ATipo, AId, ANombre,
  AAlias: string);
const
  TAM_PAGINA = 15;
var
  N: Integer;
  Texto, Parte: string;
begin
  Texto := NormalizarIA(ANombre + ' ' + AId + ' ' + AAlias);
  N := 1;
  for Parte in Filtro.Split([' '], TStringSplitOptions.ExcludeEmpty) do
    if not Texto.Contains(Parte) then
      N := 0;
  if (Accion <> '') and (Filtro <> '') then
  begin
    if Filtro = NormalizarIA(AId) then
      N := 4
    else if Filtro = NormalizarIA(ANombre) then
      N := 3
    else if Filtro = NormalizarIA(AAlias) then
      N := 2;
  end;
  if (N > 0) and (N >= Prioridad) then
  begin
    if N > Prioridad then
    begin
      Prioridad := N;
      Total := 0;
      while Opciones.Count > 0 do
        Opciones.Remove(Opciones.Count - 1).Free;
    end;
    Inc(Total);
    Elegido := AId;
    if (Total - 1) div TAM_PAGINA = Pagina - 1 then
      Opciones.AddElement(TJSONObject.Create.AddPair('id', AId)
        .AddPair('tipo', ATipo).AddPair('nombre', Copy(ANombre, 1, 240)));
  end;
end;

function TListaProgramaIA.Resumen(AArgs: TJSONObject): string;
var
  Paginas: Integer;
  Datos: TJSONObject;
  Item: TJSONValue;
begin
  Paginas := (Total + 14) div 15;
  Datos := TJSONObject.Create;
  AArgs.AddPair('_programa', Datos);
  Datos.AddPair('zona', Zona).AddPair('estado', Estado)
    .AddPair('total', TJSONNumber.Create(Total))
    .AddPair('pagina', TJSONNumber.Create(Pagina))
    .AddPair('paginas', TJSONNumber.Create(Paginas))
    .AddPair('opciones', Opciones.Clone as TJSONArray);
  Result := Estado + sLineBreak;
  if Total = 0 then
    Result := Result + 'Sin coincidencias disponibles. Revisa el filtro, ' +
      'la pestaña activa y los permisos.'
  else
  begin
    if Accion <> '' then
      Result := Result + 'No se ha ejecutado nada. Elige un id exacto.' +
        sLineBreak;
    Result := Result + Format('%d opciones · página %d de %d',
      [Total, Pagina, Paginas]);
    for Item in Opciones do
      Result := Result + sLineBreak + Item.GetValue<string>('tipo') +
        ' · ' + Item.GetValue<string>('nombre') + ' · ' +
        Item.GetValue<string>('id');
  end;
end;

procedure RecorrerMenusIA(APadre: TMenuItem; APermite: TPermiteMenuIa;
  const APrefijo: string; AVisitar: TProc<TMenuItem, string>);
var
  I: Integer;
  Item: TMenuItem;
  Texto: string;
begin
  for I := 0 to APadre.Count - 1 do
  begin
    Item := APadre.Items[I];
    if Item.Enabled and Item.Visible and (Item.Caption <> '-') then
    begin
      Texto := APrefijo + StripHotkey(Item.Caption);
      if Item.Count > 0 then
        RecorrerMenusIA(Item, APermite, Texto + ' / ', AVisitar)
      else if (Item.Name <> '') and Assigned(Item.OnClick) and
        APermite(Item, False) then
        AVisitar(Item, Texto);
    end;
  end;
end;

function OperarMenuIa(ARaiz: TMenuItem; APermite: TPermiteMenuIa;
  const AOrden: string; AArgs: TJSONObject): string;
var
  Lista, Id, Filtro, Ruta: string;
  Elegido: TMenuItem;
  SoloInformes: Boolean;

begin
  Lista := '';
  Elegido := nil;
  Id := Dato(AArgs, 'id');
  Filtro := Dato(AArgs, 'filtro');
  SoloInformes := MatchText(Filtro, ['informes', 'listados', 'informe']);
  if SoloInformes then
    Filtro := '';
  RecorrerMenusIA(ARaiz, APermite, '',
    procedure(Item: TMenuItem; Texto: string)
    begin
      if not SoloInformes or EsMenuInformeIA(Item) then
        Agregar(Lista, Item.Name + ' · ' + Texto, Filtro);
      if SameText(Item.Name, Id) then
      begin
        Elegido := Item;
        Ruta := Texto;
      end;
    end);
  Result := 'Opción no disponible. Prueba /informes o /menu con una ' +
    'palabra del nombre. Revisa los permisos.';
  if AOrden = 'buscar_menu' then
  begin
    if Lista <> '' then
      Result := Lista;
  end
  else if Assigned(Elegido) and APermite(Elegido, True) then
  begin
    Result := 'Acción cancelada.';
    if not EsEnvioExternoIA(Elegido.Name + ' ' + Elegido.Caption) and
      Elegido.Enabled and Elegido.Visible and APermite(Elegido, True) then
    begin
      // Despacho normal diferido. El menú puede cerrar la sesión.
      if PostMessage(Application.MainForm.Handle, WM_COMMAND,
        Elegido.Command, 0) then
        Result := 'Apertura solicitada de «' + Ruta + '». ' +
          'Comprueba /pantalla o Ayuda > Ver actividad de la IA.';
    end;
  end;
end;

function Informe(AVista: TfrxDesignerForm; const AOrden: string;
  AArgs: TJSONObject): string;
var
  Objeto: TObject;
  Memo: TfrxMemoView;
  Texto, Lista, Id: string;
begin
  Id := Dato(AArgs, 'id');
  Texto := Dato(AArgs, 'texto');
  Lista := '';
  Result := 'No hay rótulos fijos editables para esa búsqueda.';
  for Objeto in AVista.Report.AllObjects do
    if Objeto is TfrxMemoView then
    begin
      Memo := TfrxMemoView(Objeto);
      if (Memo.DataField = '') and (Memo.Restrictions *
        [rfDontEdit, rfDontModify, rfDontEditInPreview] = []) and
        not TRegEx.IsMatch(Memo.Text, '[\[\]<>]') then
      begin
        Agregar(Lista, Memo.Name + ' · ' + Trim(Memo.Text),
          Dato(AArgs, 'filtro'));
        if (AOrden = 'editar_informe') and SameText(Id, Memo.Name)
          and (Texto <> '') and not TRegEx.IsMatch(Texto, '[\[\]<>]') then
        begin
          Memo.Text := Texto;
          AVista.Modified := True;
          AVista.ReloadObjects;
          Result := 'Rótulo cambiado en el diseñador. Revisa y guarda.';
          Break;
        end;
      end;
    end;
  if (AOrden = 'ver_informe') and (Lista <> '') then
    Result := Lista;
end;

procedure GuardarRotulos(ARepo: TRepositorioPaginas; P: TPaginaExtension;
  const AZona, ATexto: string);
begin
  if AZona = 'lista' then
    P.RotulosLista := ATexto
  else
    P.RotulosFicha := ATexto;
  ARepo.GuardarBorrador(P);
end;

function OperarConsultoriaIa(AOwner: TForm; ARepo: TRepositorioPaginas;
  const AOrden: string; AArgs: TJSONObject): string;
var
  P: TPaginaExtension;
  Campos, Rotulos: TStringList;
  Zona, Campo, Texto, Nombre, Lista: string;
  Lleva, Paga: Integer;
  Dto: Double;
begin
  Result := 'Necesitas permiso de diseño de consultoría.';
  if ARepo.PuedeDisenar then
  begin
    if EsPuestoIA and (AOrden = 'nueva_promocion') then
      Result := 'El asistente de alta manual necesita la pantalla ' +
        'visible. Para un lote usa analizar_catalogo.'
    else if AOrden = 'nueva_promocion' then
    begin
      Nombre := Dato(AArgs, 'nombre');
      Result := 'Revisa nombre, unidades y descuento de la promoción.';
      if (Nombre <> '') and (Length(Nombre) <= LongitudNombreConsultoria)
        and TryStrToInt(Dato(AArgs, 'lleva'), Lleva) and
        TryStrToInt(Dato(AArgs, 'paga'), Paga) and
        (Lleva >= 1) and (Lleva <= 999) and (Paga >= 0) and
        (Paga < Lleva) and TryStrToFloat(Dato(AArgs, 'porcentaje')
        .Replace(',', '.'), Dto, TFormatSettings.Invariant) and
        (Dto > 0) and (Dto <= 100) then
      begin
        if CrearPromocionConAsistente(AOwner, ARepo,
          PlantillaPromocionAsistente, Nombre, Lleva, Paga, Dto) then
          Result := 'Promoción guardada. Comprueba su publicación en ' +
            'Consultoría.'
        else
          Result := 'Creación de promoción cancelada.';
      end;
    end
    else
    begin
      Campos := TStringList.Create;
      Rotulos := TStringList.Create;
      try
        Zona := LowerCase(Dato(AArgs, 'zona'));
        Campo := Dato(AArgs, 'campo');
        Texto := Dato(AArgs, 'texto');
        Lista := '';
        Result := 'No hay coincidencias. Revisa el elemento y el campo.';
        for P in ARepo.Borradores do
          if not P.SoloOrigen and not P.EsPromocionTpv then
          begin
            Agregar(Lista, P.Id + ' · ' + P.Grupo + ' / ' + P.Nombre +
              ' · ' + P.Clase + ' · ' + P.Campos, Dato(AArgs, 'filtro'));
            Campos.CommaText := P.Campos;
            if (AOrden = 'rotulo_consultoria') and
              SameText(P.Id, Dato(AArgs, 'id')) and
              (Campos.IndexOf(Campo) >= 0) and (Texto <> '') and
              ((Zona = 'ficha') or (Zona = 'lista')) then
            begin
              if Zona = 'lista' then
                Rotulos.Text := P.RotulosLista
              else
                Rotulos.Text := P.RotulosFicha;
              Result := 'Cambio de rótulo cancelado.';
              if ARepo.PuedeDisenar then
              begin
                Rotulos.Values[Campo] := Texto;
                GuardarRotulos(ARepo, P, Zona, Rotulos.Text);
                Result := 'Borrador actualizado sin publicar. Reabre el ' +
                  'proyecto para revisarlo.';
              end;
              Break;
            end;
          end;
        if (AOrden = 'ver_consultoria') and (Lista <> '') then
          Result := Lista;
      finally
        Rotulos.Free;
        Campos.Free;
      end;
    end;
  end;
end;

// El modelo solo recibe los botones. El aviso completo se revisa
// localmente y cada pulsación requiere una decisión de la persona.
function OperarAvisoIA(AForm: TForm; const AOrden: string;
  AArgs: TJSONObject): string;
var
  I: Integer;
  Boton, Elegido: TButton;
  Texto, Lista, Id: string;
begin
  Result := 'Hay un diálogo pendiente en la segunda instancia. ' +
    'No se puede manejar automáticamente. No repitas la operación.';
  if EsPuestoIA and Assigned(AForm) and AForm.Showing and
    (AForm.ClassName = 'TMessageForm') then
  begin
    Elegido := nil;
    Texto := '';
    Lista := '';
    for I := 0 to AForm.ComponentCount - 1 do
      if AForm.Components[I] is TLabel then
        Texto := Texto + TLabel(AForm.Components[I]).Caption + sLineBreak
      else if AForm.Components[I] is TButton then
      begin
        Boton := TButton(AForm.Components[I]);
        if Boton.Showing and Boton.Enabled and (Boton.ModalResult in
          [mrYes, mrNo, mrOk, mrCancel, mrAbort, mrRetry]) then
        begin
          Id := Format('Aviso/%d/%d', [AForm.Handle, I]);
          Agregar(Lista, Id + ' · ' + StripHotkey(Boton.Caption), '');
          if Id = Dato(AArgs, 'id') then
            Elegido := Boton;
        end;
      end;
    if (Lista <> '') and (AOrden = 'ver_pantalla') then
      Result := 'Aviso pendiente. Elige un botón con /pulsar y su id.' +
        sLineBreak + Texto + Lista
    else if (AOrden = 'pulsar_control') and Assigned(Elegido) and
      (Texto <> '') then
    begin
      Result := 'Aviso pendiente. No se pulsó ningún botón.';
      if not EsEnvioExternoIA(Texto) and (Screen.ActiveForm = AForm) and
        Elegido.Enabled and
        PostMessage(Elegido.Handle, BM_CLICK, 0, 0) then
        Result := 'Pulsación solicitada. Comprueba el resultado.';
    end;
  end;
end;

function Habilitado(C: TControl): Boolean;
begin
  Result := True;
  while Assigned(C) and Result do
  begin
    Result := C.Enabled and C.Visible;
    C := C.Parent;
  end;
end;

function ResumenRejilla(AForm: TForm; const AOrden: string;
  AArgs: TJSONObject): string;
var
  I, J, K, N: Integer;
  Minimo, Maximo, Suma, Actual: Double;
  Rejilla: TcxGrid;
  Vista: TcxGridTableView;
  Columna: TcxGridColumn;
  Fila: TcxCustomGridRecord;
  Valor: Variant;
  Lista, Id: string;
begin
  Result := 'Sin columnas disponibles. Comprueba el permiso de Excel.';
  Lista := '';
  if (AForm is TfrmMtoGen) and TfrmMtoGen(AForm).PuedeExportar then
    for I := 0 to AForm.ComponentCount - 1 do
      if AForm.Components[I] is TcxGrid then
      begin
        Rejilla := TcxGrid(AForm.Components[I]);
        if Rejilla.Showing and (Rejilla.Name <> '') and
          (Rejilla.FocusedView is TcxGridTableView) then
        begin
          Vista := TcxGridTableView(Rejilla.FocusedView);
          for J := 0 to Vista.VisibleColumnCount - 1 do
          begin
            Columna := Vista.VisibleColumns[J];
            Id := AForm.ClassName + '/' + Rejilla.Name + '/' +
              IntToStr(Columna.Index);
            Agregar(Lista, Id + ' · ' + Columna.Caption,
              Dato(AArgs, 'filtro'));
            if (AOrden = 'resumir_columna') and
              SameText(Id, Dato(AArgs, 'id')) then
            begin
              N := 0;
              Minimo := 0;
              Maximo := 0;
              Suma := 0;
              for K := 0 to Vista.Controller.SelectedRecordCount - 1 do
              begin
                Fila := Vista.Controller.SelectedRecords[K];
                if Fila.IsData then
                begin
                  Valor := Fila.Values[Columna.Index];
                  if VarIsNumeric(Valor) then
                  begin
                    Actual := Valor;
                    if (N = 0) or (Actual < Minimo) then
                      Minimo := Actual;
                    if (N = 0) or (Actual > Maximo) then
                      Maximo := Actual;
                    Suma := Suma + Actual;
                    Inc(N);
                  end;
                end;
              end;
              Result := 'Selecciona líneas con valores numéricos.';
              if N > 0 then
              begin
                Result := Format('%s · %d valores numéricos seleccionados. ' +
                  'Suma %.2f, media %.2f, mínimo %.2f, máximo %.2f.',
                  [Columna.Caption, N, Suma, Suma / N, Minimo, Maximo]);

              end;
            end;
          end;
        end;
      end;
  if (AOrden = 'columnas_visibles') and (Lista <> '') then
    Result := Lista;
end;

function AnalizarArticulo(AForm: TForm): string;
var
  Ficha: TfrmMtoArticulos;
  Datos: TAnalisisArticuloIA;
  ConVentas: Boolean;
begin
  Result := 'En Artículos selecciona la variante en SKU, abre Tarifas ' +
    'y selecciona una tarifa. Finaliza cualquier edición pendiente.';
  if (AForm is TfrmMtoArticulos) and (Application.ModalLevel = 0) then
  begin
    Ficha := TfrmMtoArticulos(AForm);
    if not Ficha.PuedeExportar then
      Result := 'Necesitas permiso de exportación en Artículos.'
    else if Assigned(Ficha.dmmArticulos) and Ficha.tsSKUs.TabVisible and
      Ficha.tvSkusSTOCK_TOTAL.Visible and Ficha.tsTarifas.TabVisible and
      (Ficha.pcDetail.ActivePage = Ficha.tsTarifas) and
      Ficha.dbcTarifasPRECIOFINAL.Visible then
    begin
      ConVentas := Ficha.tsLineasFactura.TabVisible and
        Ficha.cxgrdbclmnLinFacCANTIDAD_FACTURA_LINEA.Visible;
      if Ficha.dmmArticulos.AnalisisArticuloIA(ConVentas, Datos) then
        Result := Datos.Resumen + sLineBreak + Datos.Sugerencia;
    end;
  end;
end;

// Solo objetos de texto de la página ya generada. Nunca se consultan
// las tablas de origen, plantillas, scripts ni campos ocultos del informe.
function TextoPaginaIA(APagina: TfrxReportPage): string;
var
  Celdas: TList<TfrxMemoView>;
  Objeto: TObject;
  Celda: TfrxMemoView;
  Contenido: TStringBuilder;
  Fila: Integer;
  Texto: string;
begin
  Celdas := TList<TfrxMemoView>.Create;
  Contenido := TStringBuilder.Create;
  try
    for Objeto in APagina.AllObjects do
      if Objeto is TfrxMemoView then
      begin
        Celda := TfrxMemoView(Objeto);
        if Celda.Visible and (Celda.Width > 0) and (Celda.Height > 0)
          and (Celda.AbsLeft >= -1) and (Celda.AbsTop >= -1) and
          (Celda.AbsLeft < APagina.PaperWidth * 3.78) and
          (Celda.AbsTop < APagina.PaperHeight * 3.78) and
          (Trim(Celda.Text) <> '') then
          Celdas.Add(Celda);
      end;
    Celdas.Sort(TComparer<TfrxMemoView>.Construct(
      function(const A, B: TfrxMemoView): Integer
      begin
        Result := CompareValue(Round(A.AbsTop), Round(B.AbsTop));
        if Result = 0 then
          Result := CompareValue(A.AbsLeft, B.AbsLeft);
      end));
    Fila := -1;
    for Celda in Celdas do
    begin
      if Contenido.Length > 0 then
        if Fila = Round(Celda.AbsTop) then
          Contenido.Append(' | ')
        else
          Contenido.AppendLine;
      Fila := Round(Celda.AbsTop);
      Texto := Trim(Celda.Text).Replace(#13, ' ').Replace(#10, ' ');
      Contenido.Append(Texto);
    end;
    Result := Contenido.ToString;
  finally
    Contenido.Free;
    Celdas.Free;
  end;
end;

function LeerVistaPreviaIA(AVista: TfrxPreviewForm;
  const AFiltro: string): string;
const
  TAM_FRAGMENTO = 1800;
var
  Partes: TArray<string>;
  Pagina, Total, Fragmento, Cantidad: Integer;
  Texto, Propuesta: string;
begin
  Total := AVista.Report.PreviewPages.Count;
  Pagina := AVista.Preview.PageNo;
  Fragmento := 1;
  if AFiltro <> '' then
  begin
    Partes := AFiltro.Split(['.']);
    Pagina := StrToIntDef(Partes[0], 0);
    if Length(Partes) = 2 then
      Fragmento := StrToIntDef(Partes[1], 0)
    else if Length(Partes) > 2 then
      Fragmento := 0;
  end;
  Result := Format('Hay %d páginas. Usa /informe 1 para la primera ' +
    'o /informe 1.2 para su segundo fragmento.', [Total]);
  if (Pagina >= 1) and (Pagina <= Total) and (Fragmento > 0) then
  begin
    Texto := TextoPaginaIA(AVista.Report.PreviewPages.Page[Pagina - 1]);
    Cantidad := (Length(Texto) + TAM_FRAGMENTO - 1) div TAM_FRAGMENTO;
    if Cantidad = 0 then
      Result := 'La página no contiene texto legible.'
    else if Fragmento <= Cantidad then
    begin
      Propuesta := Format('Página %d de %d · Fragmento %d de %d',
        [Pagina, Total, Fragmento, Cantidad]) + sLineBreak +
        Copy(Texto, (Fragmento - 1) * TAM_FRAGMENTO + 1, TAM_FRAGMENTO);
      Result := Propuesta;
    end;
  end;
end;

function ControlesInformeIA(AForm: TForm; const AOrden: string;
  AArgs: TJSONObject): string;
var
  Lista, Id, Opcion, Descripcion, Respuesta: string;
  I, J: Integer;
  C: TControl;
  Grupo: TcxRadioGroup;
  Paginas: TcxPageControl;
  Fecha: TDateTime;
  Formato: TFormatSettings;

  function Vigente: Boolean;
  begin
    // En el puesto, FormActivo también devuelve la ficha embebida en
    // la pestaña visible aunque el formulario activo sea su contenedor.
    Result := AForm.Showing and AForm.Enabled and
      ((Screen.ActiveForm = AForm) or (EsPuestoIA and
      (Application.ModalLevel = 0) and Assigned(AForm.Parent) and
      AForm.Parent.Showing));
  end;

  function Solicitar(const AId, ATexto: string): Boolean;
  begin
    Agregar(Lista, AId + ' · ' + ATexto, Dato(AArgs, 'filtro'));
    Result := (AOrden = 'pulsar_control') and SameText(Opcion, AId)
      and Vigente;
    if Result then
      Respuesta := 'Opción aplicada. Revisa /pantalla.';
  end;

begin
  Opcion := Dato(AArgs, 'id');
  Respuesta := 'Acción cancelada o control no disponible. Revisa /pantalla.';
  Lista := 'Informe abierto · ' + AForm.Caption + sLineBreak;
  Id := AForm.ClassName + '/Cerrar';
  if Solicitar(Id, 'Cerrar el informe') then
  begin
    if PostMessage(AForm.Handle, WM_CLOSE, 0, 0) then
      Respuesta := 'Cierre solicitado.'
    else
      Respuesta := 'No se pudo solicitar el cierre.';
  end
  else
    for I := 0 to AForm.ComponentCount - 1 do
      if AForm.Components[I] is TControl then
      begin
        C := TControl(AForm.Components[I]);
        Id := AForm.ClassName + '/' + C.Name;
        if C.Name = '' then
          Id := AForm.ClassName + '/Filtro' + IntToStr(I);
        if Assigned(C.Parent) and C.Parent.Showing and Habilitado(C) then
        begin
          if C is TcxPageControl then
          begin
            Paginas := TcxPageControl(C);
            for J := 0 to Paginas.PageCount - 1 do
              if Paginas.Pages[J].TabVisible and Paginas.Pages[J].Enabled and
                Solicitar(Id + '/' + IntToStr(J), 'Abrir pestaña ' +
                  StripHotkey(Paginas.Pages[J].Caption)) then
                Paginas.ActivePage := Paginas.Pages[J];
          end
          else if C is TcxRadioGroup then
          begin
            Grupo := TcxRadioGroup(C);
            for J := 0 to Grupo.Properties.Items.Count - 1 do
            begin
              Descripcion := Grupo.Properties.Items[J].Caption;
              if Grupo.ItemIndex = J then
                Descripcion := Descripcion + ' (seleccionado)';
              if not Grupo.Properties.ReadOnly and
                Assigned(Grupo.Buttons[J]) and Habilitado(Grupo.Buttons[J]) and
                Solicitar(Id + '/' + IntToStr(J), 'Elegir ' + Descripcion) then
                Grupo.ItemIndex := J;
            end;
          end
          else if C is TcxCheckBox then
          begin
            Descripcion := IfThen(TcxCheckBox(C).Checked,
              'Desmarcar ', 'Marcar ') + TcxCheckBox(C).Caption;
            if not TcxCheckBox(C).Properties.ReadOnly and
              Solicitar(Id, Descripcion) then
              TcxCheckBox(C).Checked := not TcxCheckBox(C).Checked;
          end
          else if C is TcxDateEdit then
          begin
            Descripcion := 'Fecha ' + TcxDateEdit(C).Text + ' (dd/mm/aaaa)';
            Agregar(Lista, Id + ' · ' + Descripcion, Dato(AArgs, 'filtro'));
            if (AOrden = 'escribir_campo') and SameText(Opcion, Id) and
              not TcxDateEdit(C).Properties.ReadOnly then
            begin
              Formato := TFormatSettings.Create('es-ES');
              Respuesta := 'Fecha no válida o cambio cancelado.';
              if TryStrToDate(Dato(AArgs, 'texto'), Fecha, Formato) and
                Vigente then
              begin
                TcxDateEdit(C).Date := Fecha;
                Respuesta := 'Fecha aplicada. Revisa /pantalla.';
              end;
            end;
          end;
        end;
      end;
  if (AOrden = 'ver_pantalla') or (AOrden = 'ver_informe') then
    Result := Lista
  else
    Result := Respuesta;
end;

function EstadoFichaIA(F: TfrmMtoGen): string;
var
  D: TDataSet;
  Campo: TField;
begin
  D := F.dsTablaG.DataSet;
  Result := 'Sin registros';
  if Assigned(D) and D.Active then
  begin
    case D.State of
      dsInsert: Result := 'Alta en curso, sin guardar';
      dsEdit: Result := 'En edición, sin guardar';
      dsBrowse:
        if not D.IsEmpty then
          Result := 'En consulta';
    end;
    if not D.IsEmpty or (D.State = dsInsert) then
      for Campo in D.Fields do
        if TRegEx.IsMatch(Campo.FieldName,
          '^(SERIE|NUMERO|ID|CODIGO_(ART|PRV|CLI|ALM|EMP))_[A-Z0-9]+$')
          and (Campo.AsString <> '') and (Length(Result) < 280) then
          Result := Result + ' · ' + Campo.FieldName + '=' +
            Copy(Campo.AsString, 1, 50);
  end;
end;

function OperarFichaIA(F: TfrmMtoGen; AArgs: TJSONObject): string;
var
  Estado, Clase: string;
  Accion: Integer;
  Ventana: HWND;
  Disponible: TFunc<TfrmMtoGen, Boolean>;
begin
  Disponible := function(M: TfrmMtoGen): Boolean
  begin
    Result := (M = F) and (Application.ModalLevel = 0) and M.Showing and
      M.Enabled and (M.ClassName = Clase) and
      Assigned(M.dsTablaG.DataSet) and M.dsTablaG.DataSet.Active;
    if Result then
      case Accion of
        0: Result := M.actInsertarRegistro.Enabled and
          (M.dsTablaG.State = dsBrowse);
        1: Result := M.actEditarRegistro.Enabled and
          (M.dsTablaG.State = dsBrowse) and not M.dsTablaG.DataSet.IsEmpty;
        2: Result := M.actGrabarRegistro.Enabled and
          (M.dsTablaG.State in [dsEdit, dsInsert]);
        3..6:
          begin
            Result := (M.dsTablaG.State = dsBrowse) and
              not M.dsTablaG.DataSet.IsEmpty;
            if Result then
              case Accion of
                3: Result := M.actPrimerRegistro.Enabled;
                4: Result := M.actRegistroAnterior.Enabled;
                5: Result := M.actRegistroSiguiente.Enabled;
                6: Result := M.actUltimoRegistro.Enabled;
              end;
          end;
        7: Result := M.btnCancelar.Showing and M.btnCancelar.Enabled and
          (M.dsTablaG.State in [dsEdit, dsInsert]);
      else
        Result := False;
      end;
  end;
  Result := 'Revisa la ficha activa, el estado y los permisos.';
  Accion := IndexStr(Dato(AArgs, 'accion'), ['nueva', 'editar', 'guardar',
    'primero', 'anterior', 'siguiente', 'ultimo', 'cancelar']);
  Clase := Dato(AArgs, 'ficha');
  if Disponible(F) then
  begin
    Ventana := F.Handle;
    Estado := EstadoFichaIA(F);
    Result := 'Acción cancelada o ficha cambiada.';
    if (FindControl(Ventana) = F) and Disponible(F) and
      (Estado = EstadoFichaIA(F)) then
    begin
      // El mantenimiento puede mostrar un diálogo. Liberar antes el canal.
      TThread.ForceQueue(nil,
        procedure
        begin
          if not Application.Terminated and
            (FindControl(Ventana) = F) and Disponible(F) and
            (Estado = EstadoFichaIA(F)) then
            case Accion of
              0:
                if F.actInsertarRegistro.Enabled then
                  F.actInsertarRegistro.Execute;
              1:
                if F.actEditarRegistro.Enabled then
                  F.actEditarRegistro.Execute;
              2:
                if F.actGrabarRegistro.Enabled then
                  F.actGrabarRegistro.Execute;
              3: F.actPrimerRegistro.Execute;
              4: F.actRegistroAnterior.Execute;
              5: F.actRegistroSiguiente.Execute;
              6: F.actUltimoRegistro.Execute;
              7: F.btnCancelar.Click;
            end;
        end);
      Result := 'Acción solicitada. Comprueba el estado con ver_pantalla.';
    end;
  end;
end;

function OperarVentanaIa(AForm: TForm; const AOrden: string;
  AArgs: TJSONObject): string;
var
  I: Integer;
  C: TControl;
  Descripcion, Lista, Id, Texto: string;
  Boton, Editor, EsInforme: Boolean;
  Campo: TcxCustomTextEdit;
begin
  EsInforme := EsVentanaInformeIA(AForm);
  Result := 'Abre la ventana correspondiente en ViraCash.';
  if EsPuestoIA and (AOrden = 'operar_ficha') and
    (AForm is TfrmMtoGen) then
    Result := OperarFichaIA(TfrmMtoGen(AForm), AArgs)
  else if AOrden = 'analizar_articulo' then
    Result := AnalizarArticulo(AForm)
  else if (AOrden = 'editar_excel') and (AForm is TfrmMtoPreviewExcel) then
    Result := TfrmMtoPreviewExcel(AForm).EscribirDesdeAsistente(
      Dato(AArgs, 'celda'), Dato(AArgs, 'tipo'), Dato(AArgs, 'valor'))
  else if (AOrden = 'ver_informe') and (AForm is TfrxPreviewForm) then
    Result := LeerVistaPreviaIA(TfrxPreviewForm(AForm), Dato(AArgs, 'filtro'))
  else if ((AOrden = 'ver_informe') or (AOrden = 'editar_informe'))
    and (AForm is TfrxDesignerForm) then
    Result := Informe(TfrxDesignerForm(AForm), AOrden, AArgs)
  else if ((AOrden = 'columnas_visibles') or
    (AOrden = 'resumir_columna')) and
    ((Application.ModalLevel = 0) or EsInforme) then
    Result := ResumenRejilla(AForm, AOrden, AArgs)
  else if Assigned(AForm) and ((Application.ModalLevel = 0) or EsInforme)
    and ((AOrden = 'ver_pantalla') or (AOrden = 'pulsar_control') or
    (AOrden = 'escribir_campo') or (EsInforme and
    (AOrden = 'ver_informe'))) then
  begin
    Lista := AForm.ClassName + sLineBreak;
    if EsPuestoIA and (AForm is TfrmMtoGen) then
      Lista := Lista + EstadoFichaIA(TfrmMtoGen(AForm)) + sLineBreak;
    Result := 'Control no disponible. Consulta de nuevo la pantalla.';
    if EsInforme then
    begin
      Lista := ControlesInformeIA(AForm, AOrden, AArgs);
      Result := Lista;
    end;
    for I := 0 to AForm.ComponentCount - 1 do
      if AForm.Components[I] is TControl then
      begin
        C := TControl(AForm.Components[I]);
        Id := AForm.ClassName + '/' + C.Name;
        if EsInforme and (C.Name = '') and (C is TcxButton) then
          Id := AForm.ClassName + '/Boton' + IntToStr(I);
        if ((C.Name <> '') or (EsInforme and (C is TcxButton))) and
          Habilitado(C) and Assigned(C.Parent) and C.Parent.Showing and
          not SensibleIA(Id) then
        begin
          Boton := (C is TButton) or (C is TSpeedButton) or
            (C is TcxButton);
          Editor := (C is TcxTextEdit) or (C is TcxDBTextEdit) or
            (EsPuestoIA and ((C is TcxCurrencyEdit) or
            (C is TcxSpinEdit) or (C is TcxMaskEdit) or (C is TcxMemo) or
            (C is TcxComboBox))) or
            (EsPuestoIA and (AForm is TfrmMtoGen) and
            (C is TcxCustomTextEdit) and ((C is TcxDBCurrencyEdit) or
            (C is TcxDBSpinEdit) or (C is TcxDBDateEdit) or
            (C is TcxDBComboBox) or (C is TcxDBMaskEdit) or
            (C is TcxDBMemo)));
          if EsInforme and (C is TcxDateEdit) then
            Editor := False;
          if Editor then
            Editor := TcxTextEditProperties(TcxCustomTextEdit(C)
              .ActiveProperties).EchoMode = eemNormal;
          if Boton or Editor then
          begin
            Descripcion := Id + ' · ' + C.ClassName;
            if C is TSpeedButton then
              Descripcion := Descripcion + ' · ' + TSpeedButton(C).Caption
            else if C is TcxButton then
              Descripcion := Descripcion + ' · ' + TcxButton(C).Caption
            else if C is TButton then
              Descripcion := Descripcion + ' · ' + TButton(C).Caption;
            Agregar(Lista, Descripcion, Dato(AArgs, 'filtro'));
            if SameText(Id, Dato(AArgs, 'id')) then
            begin
              Result := 'Acción cancelada o control de solo lectura.';
              if Boton and (AOrden = 'pulsar_control') and
                not EsEnvioExternoIA(Id + ' ' + Descripcion) and
                Habilitado(C) then
              begin
                if EsPuestoIA and (C is TWinControl) then
                begin
                  if PostMessage(TWinControl(C).Handle, BM_CLICK, 0, 0) then
                    Result := 'Pulsación solicitada en la segunda ' +
                      'instancia. Verifica el resultado con ver_pantalla.';
                end
                else
                begin
                  if C is TSpeedButton then
                    TSpeedButton(C).Click
                  else if C is TcxButton then
                    TcxButton(C).Click
                  else
                    TButton(C).Click;
                  Result := 'Botón pulsado. Revisa el resultado.';
                end;
              end
              else if Editor and (AOrden = 'escribir_campo') then
              begin
                Texto := Dato(AArgs, 'texto');
                Campo := TcxCustomTextEdit(C);
                if Campo.CanFocus and not Campo.ActiveProperties.ReadOnly and
                  (not (AForm is TfrmMtoGen) or
                  (TfrmMtoGen(AForm).dsTablaG.State in [dsEdit, dsInsert]) or
                  not StartsText('TcxDB', C.ClassName)) and
                  (Texto <> '') and Habilitado(C) and
                  Campo.CanFocus and not Campo.ActiveProperties.ReadOnly then
                begin
                  Campo.SetFocus;
                  Campo.SelectAll;
                  Campo.SelText := Texto;
                  Result := 'Texto introducido. Revisa el campo antes ' +
                    'de guardar.';
                end;
              end;
              Break;
            end;
          end;
        end;
      end;
    if (AOrden = 'ver_pantalla') or (AOrden = 'ver_informe') then
      Result := Lista;
  end;
end;

function DescripcionIA(C: TControl): string;
var
  Nombre: string;
  I: Integer;
  Etiqueta: TControl;
begin
  Nombre := C.Name;
  Result := '';
  if C is TSpeedButton then
    Result := TSpeedButton(C).Caption
  else if C is TcxButton then
    Result := TcxButton(C).Caption
  else if C is TButton then
    Result := TButton(C).Caption
  else if C is TcxCheckBox then
    Result := TcxCheckBox(C).Caption
  else if Assigned(C.Parent) then
    for I := 0 to C.Parent.ControlCount - 1 do
    begin
      Etiqueta := C.Parent.Controls[I];
      if Etiqueta.Visible and (Etiqueta is TLabel) and
        (TLabel(Etiqueta).FocusControl = C) then
        Result := TLabel(Etiqueta).Caption
      else if Etiqueta.Visible and (Etiqueta is TcxLabel) and
        (TcxLabel(Etiqueta).FocusControl = C) then
        Result := TcxLabel(Etiqueta).Caption;
    end;
  if (Trim(Result) = '') and (Trim(C.Hint) <> '') then
    Result := C.Hint.Split(['|'])[0];
  if Trim(Result) = '' then
    Result := TRegEx.Replace(Nombre,
      '^(?:cx|db|DB|edt|txt|btn|sb|chk|ed|cmb)+(?=[A-Z])', '');
  Result := StripHotkey(Trim(Result)).TrimRight([':']);
end;

procedure ControlesProgramaIA(F: TForm; var L: TListaProgramaIA);
var
  I, J: Integer;
  Id, Nombre: string;
  C: TControl;
  P: TcxPageControl;
  G: TcxRadioGroup;
  E: TcxCustomTextEdit;

  procedure Ofrecer(const Zona, Tipo, Codigo, Rotulo: string);
  begin
    if ((L.Zona = 'acciones') or (L.Zona = Zona)) and
      not SensibleIA(Codigo + ' ' + Rotulo) then
      L.AgregarOpcion(Tipo, Codigo, Rotulo, C.Name);
  end;

begin
  if F is TfrmMtoGen then
  begin
    var M := TfrmMtoGen(F);
    L.Estado := L.Estado + ' · ' + EstadoFichaIA(M);
    if (L.Zona = 'acciones') and (L.Accion = '') and
      (Application.ModalLevel = 0) then
    begin
      if M.dsTablaG.State = dsBrowse then
      begin
        if M.actInsertarRegistro.Enabled then
          L.AgregarOpcion('ficha', 'nuevo', 'Nueva ficha');
        if M.actEditarRegistro.Enabled then
          L.AgregarOpcion('ficha', 'editar', 'Editar ficha');
        if M.actPrimerRegistro.Enabled then
          L.AgregarOpcion('ficha', 'primero', 'Primer registro');
        if M.actRegistroAnterior.Enabled then
          L.AgregarOpcion('ficha', 'anterior', 'Registro anterior');
        if M.actRegistroSiguiente.Enabled then
          L.AgregarOpcion('ficha', 'siguiente', 'Registro siguiente');
        if M.actUltimoRegistro.Enabled then
          L.AgregarOpcion('ficha', 'ultimo', 'Último registro');
      end
      else if M.dsTablaG.State in [dsEdit, dsInsert] then
      begin
        if M.actGrabarRegistro.Enabled then
          L.AgregarOpcion('ficha', 'guardar', 'Guardar ficha');
        if M.btnCancelar.Showing and M.btnCancelar.Enabled then
          L.AgregarOpcion('ficha', 'cancelar', 'Cancelar edición');
      end;
    end;
  end;
  for I := 0 to F.ComponentCount - 1 do
    if F.Components[I] is TControl then
    begin
      C := TControl(F.Components[I]);
      Id := F.ClassName + '/' + C.Name;
      if Assigned(C.Parent) and C.Parent.Showing and Habilitado(C) and
        not SensibleIA(Id) then
      begin
        if C.Name = '' then
          Id := Id + 'Filtro' + IntToStr(I);
        if C is TcxPageControl then
        begin
          P := TcxPageControl(C);
          if Assigned(P.ActivePage) and P.ActivePage.TabVisible and
            not SensibleIA(P.ActivePage.Caption) then
            L.Estado := L.Estado + ' · ' + StripHotkey(P.ActivePage.Caption);
          for J := 0 to P.PageCount - 1 do
            if P.Pages[J].TabVisible and P.Pages[J].Enabled then
              Ofrecer('pestanas', 'pestana', Id + '/' + IntToStr(J),
                StripHotkey(P.Pages[J].Caption));
        end
        else if C is TcxRadioGroup then
        begin
          G := TcxRadioGroup(C);
          for J := 0 to G.Properties.Items.Count - 1 do
            if not G.Properties.ReadOnly and Assigned(G.Buttons[J]) and
              Habilitado(G.Buttons[J]) then
              Ofrecer('botones', 'elegir', Id + '/' + IntToStr(J),
                StripHotkey(G.Properties.Items[J].Caption));
        end
        else if (C is TcxCheckBox) and
          not TcxCheckBox(C).Properties.ReadOnly then
          Ofrecer('botones', 'casilla', Id, DescripcionIA(C))
        else if (C is TSpeedButton) or (C is TButton) or
          (C is TcxButton) then
        begin
          if (C.Name = '') and EsVentanaInformeIA(F) and
            (C is TcxButton) then
            Id := F.ClassName + '/Boton' + IntToStr(I);
          if (C.Name <> '') or Id.Contains('/Boton') then
            Ofrecer('botones', 'pulsar', Id, DescripcionIA(C));
        end
        else if (C is TcxCustomTextEdit) and
          ((C is TcxDateEdit) or ((C.Name <> '') and
          ((C is TcxTextEdit) or (C is TcxCurrencyEdit) or
          (C is TcxMemo) or (C is TcxMaskEdit) or (C is TcxSpinEdit) or
          (C is TcxComboBox) or (C is TcxDBTextEdit) or
          (C is TcxDBCurrencyEdit) or (C is TcxDBSpinEdit) or
          (C is TcxDBMaskEdit) or (C is TcxDBComboBox) or
          (C is TcxDBDateEdit) or (C is TcxDBMemo)))) then
        begin
          E := TcxCustomTextEdit(C);
          Nombre := DescripcionIA(C);
          if (E.ActiveProperties is TcxTextEditProperties) and
            (TcxTextEditProperties(E.ActiveProperties).EchoMode =
              eemNormal) and not SensibleIA(Nombre) then
          begin
            if L.Zona = 'datos' then
              L.AgregarOpcion('valor', Id, Nombre + ' = ' +
                Copy(E.Text, 1, 150))
            else if E.ActiveProperties.ReadOnly or
              (StartsText('TcxDB', C.ClassName) and
              (not (F is TfrmMtoGen) or
              not (TfrmMtoGen(F).dsTablaG.State in [dsEdit, dsInsert]))) then
            begin
              if L.Accion = '' then
                Ofrecer('campos', 'lectura', Id, Nombre);
            end
            else
              Ofrecer('campos', IfThen(C is TcxDateEdit, 'fecha', 'poner'),
                Id, Nombre);
          end;
        end;
      end;
    end;
end;

function FilasProgramaIA(F: TfrmMtoGen; Pagina: Integer;
  const Filtro: string; AArgs: TJSONObject): string;
const
  TAM = 8;
var
  I, J, Inicio, Limite, Total: Integer;
  Vista: TcxGridTableView;
  Columna: TcxGridColumn;
  Registro: TcxCustomGridRecord;
  Columnas, Filas, Fila: TJSONArray;
  Tabla: TJSONObject;
  Indices: TArray<Integer>;
  Celda, Texto: string;
begin
  Result := 'Abre la pestaña Lista de la ficha y revisa los permisos.';
  Vista := F.cxGrdDBTabPrin;
  if Assigned(Vista) and Assigned(F.cxgrdPrincipal) and
    F.cxgrdPrincipal.Showing and (F.cxgrdPrincipal.FocusedView = Vista) and
    F.PuedeExportar then
  begin
    Tabla := TJSONObject.Create;
    try
      Columnas := TJSONArray.Create;
      Filas := TJSONArray.Create;
      Total := Vista.ViewData.RecordCount;
      Inicio := (Pagina - 1) * TAM;
      Limite := Min(Inicio + TAM, Total);
      Tabla.AddPair('zona', 'filas').AddPair('ficha', F.ClassName)
        .AddPair('pagina', TJSONNumber.Create(Pagina))
        .AddPair('registrosVista', TJSONNumber.Create(Total))
        .AddPair('paginas', TJSONNumber.Create((Total + TAM - 1) div TAM))
        .AddPair('columnas', Columnas).AddPair('filas', Filas);
      Texto := Format('%s · página %d de %d', [F.ClassName, Pagina,
        (Total + TAM - 1) div TAM]) + sLineBreak;
      for J := 0 to Vista.VisibleColumnCount - 1 do
      begin
        Columna := Vista.VisibleColumns[J];
        if not SensibleIA(Columna.Name + ' ' + Columna.Caption) and
          (Columna.Caption <> '') and ((Filtro = '') or
          NormalizarIA(Columna.Caption).Contains(Filtro)) and
          not ((Columna.Properties is TcxTextEditProperties) and
          (TcxTextEditProperties(Columna.Properties).EchoMode <>
            eemNormal)) then
        begin
          Indices := Indices + [Columna.Index];
          if Columnas.Count < 12 then
          begin
            Columnas.Add(Columna.Caption);
            Texto := Texto + Columna.Caption + ' | ';
          end;
        end;
      end;
      if Length(Indices) > 12 then
        Texto := Texto + '… Filtra por columna para ver el resto.';
      Tabla.AddPair('columnasParciales',
        TJSONBool.Create(Length(Indices) > 12));
      for I := Inicio to Limite - 1 do
      begin
        Registro := Vista.ViewData.Records[I];
        if Registro.IsData then
        begin
          Fila := TJSONArray.Create;
          Filas.AddElement(Fila);
          Texto := Texto + sLineBreak;
          for J := 0 to Columnas.Count - 1 do
          begin
            Celda := Registro.DisplayTexts[Indices[J]];
            if Length(Celda) > 100 then
              Celda := Copy(Celda, 1, 99) + '…';
            Fila.Add(Celda);
            Texto := Texto + Celda + ' | ';
          end;
        end;
      end;
      Result := 'Página o columnas sin datos visibles.';
      if (Filas.Count > 0) and (Columnas.Count > 0) then
      begin
        Result := 'Consulta cancelada. No se compartieron las filas.';
        if F.PuedeExportar then
        begin
          AArgs.AddPair('_programa', Tabla);
          Tabla := nil;
          Result := Texto;
        end;
      end;
    finally
      Tabla.Free;
    end;
  end;
end;

function EjecutarProgramaIA(ARaiz: TMenuItem; APermite: TPermiteMenuIa;
  F: TForm; const L: TListaProgramaIA; const Valor: string): string;
var
  Args: TJSONObject;
  Tipo, Orden: string;
begin
  Result := 'La opción ya no está disponible.';
  Args := TJSONObject.Create;
  try
    Args.AddPair('id', L.Elegido);
    if L.Accion = 'abrir' then
      Result := OperarMenuIa(ARaiz, APermite, 'abrir_menu', Args)
    else if Assigned(F) and F.Showing then
    begin
      Tipo := L.Opciones.Items[0].GetValue<string>('tipo');
      Orden := 'pulsar_control';
      if MatchStr(L.Accion, ['poner', 'buscar']) then
      begin
        Args.AddPair('texto', Valor);
        Orden := 'escribir_campo';
      end;
      if MatchStr(Tipo, ['fecha', 'pestana', 'casilla', 'elegir']) then
        Result := ControlesInformeIA(F, Orden, Args)
      else
        Result := OperarVentanaIa(F, Orden, Args);
    end;
  finally
    Args.Free;
  end;
end;

function OperarProgramaIA(ARaiz: TMenuItem; APermite: TPermiteMenuIa;
  AForm: TForm; const AOrden: string; AArgs: TJSONObject): string;
var
  L: TListaProgramaIA;
  Valor: string;
  Lectura, Menu, Datos, Ficha: Boolean;
  Args: TJSONObject;

begin
  L := Default(TListaProgramaIA);
  Lectura := AOrden = 'explorar_programa';
  Valor := Dato(AArgs, 'valor');
  L.Pagina := 1;
  if Lectura then
  begin
    L.Zona := NormalizarIA(Dato(AArgs, 'zona'));
    L.Filtro := NormalizarIA(Dato(AArgs, 'filtro'));
    L.Pagina := StrToIntDef(Dato(AArgs, 'pagina'), 0);
  end
  else
  begin
    L.Accion := NormalizarIA(Dato(AArgs, 'accion'));
    L.Filtro := NormalizarIA(Dato(AArgs, 'destino'));
    case IndexStr(L.Accion, ['abrir', 'pulsar', 'pestana', 'poner',
      'buscar']) of
      0: L.Zona := 'menu';
      1: L.Zona := 'botones';
      2: L.Zona := 'pestanas';
      3: L.Zona := 'campos';
      4:
        begin
          L.Zona := 'campos';
          if L.Filtro = '' then
            L.Filtro := 'edtbusqglobal'
          else
            L.Zona := '';
        end;
    end;
  end;
  Menu := MatchStr(L.Zona, ['menu', 'informes']);
  Datos := MatchStr(L.Zona, ['filas', 'datos']);
  Ficha := MatchStr(L.Accion, ['nuevo', 'editar', 'guardar', 'cancelar',
    'primero', 'anterior', 'siguiente', 'ultimo']);
  if not Lectura and not EsPuestoIA then
    Result := 'Las acciones requieren la segunda instancia.'
  else if not InRange(L.Pagina, 1, 1000000) then
    Result := 'Indica la página desde 1.'
  else if not Lectura and ((Valor <> '') <>
    MatchStr(L.Accion, ['poner', 'buscar'])) then
    Result := 'Solo poner y buscar requieren un valor no vacío.'
  else if Menu and ((Application.ModalLevel <> 0) or not Assigned(ARaiz)
    or not Assigned(APermite)) then
    Result := 'Hay un diálogo pendiente. Consulta /pantalla.'
  else if not Menu and (not Assigned(AForm) or not AForm.Showing) then
    Result := 'Sin ventana activa. Busca con /programa y abre con /ir.'
  else if not Menu and (Application.ModalLevel > 0) and
    not EsVentanaInformeIA(AForm) and not MatchStr(AForm.ClassName,
    ['TfrmStockConsulta', 'TfrmMtoBusquedaDatos', 'TfrmModalBajasSinLote',
    'TfrmModalFacturarAlbaranes', 'TfrmModalFacturarAlbaranesFechas',
    'TfrmModalCargarEfectosRemesa', 'TfrmModalAjusteDepositos']) then
    Result := 'Hay un diálogo pendiente. Revisa /pantalla.'
  else if Datos and (not (AForm is TfrmMtoGen) or
    not TfrmMtoGen(AForm).PuedeExportar) then
    Result := 'Se necesita una ficha con permiso de exportación.'
  else if L.Zona = 'filas' then
    Result := FilasProgramaIA(TfrmMtoGen(AForm), L.Pagina, L.Filtro, AArgs)
  else if Ficha and (AForm is TfrmMtoGen) and (Application.ModalLevel = 0)
    and (L.Filtro = '') then
  begin
    Args := TJSONObject.Create;
    try
      if L.Accion = 'nuevo' then
        L.Accion := 'nueva';
      Args.AddPair('ficha', AForm.ClassName).AddPair('accion', L.Accion);
      Result := OperarFichaIA(TfrmMtoGen(AForm), Args);
    finally
      Args.Free;
    end;
  end
  else if not MatchStr(L.Zona, ['menu', 'informes', 'acciones',
    'campos', 'botones', 'pestanas', 'datos']) or
    (not Lectura and (L.Filtro = '')) then
    Result := 'Acción o destino no válido. Consulta /acciones.'
  else
  begin
    L.Opciones := TJSONArray.Create;
    try
      if Menu then
      begin
        L.Estado := 'ViraCash · ' + L.Zona;
        RecorrerMenusIA(ARaiz, APermite, '',
          procedure(Item: TMenuItem; Ruta: string)
          begin
            if (L.Zona = 'menu') or EsMenuInformeIA(Item) then
              L.AgregarOpcion('abrir', Item.Name, Ruta,
                StripHotkey(Item.Caption));
          end);
      end
      else
      begin
        L.Estado := AForm.ClassName;
        ControlesProgramaIA(AForm, L);
      end;
      if not Lectura and (L.Total = 1) and
        ((L.Prioridad > 1) or Menu) then
        Result := EjecutarProgramaIA(ARaiz, APermite, AForm, L, Valor)
      else
      begin
        Result := L.Resumen(AArgs);
        if Datos and (L.Total > 0) and
          not TfrmMtoGen(AForm).PuedeExportar then
        begin
          AArgs.RemovePair('_programa').Free;
          Result := 'Consulta cancelada. No se compartieron valores.';
        end;
      end;
    finally
      L.Opciones.Free;
    end;
  end;
end;

end.
