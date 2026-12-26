{******************************************************************************}
{                                                                              }
{  Modulo:       inMtoPermisosArbol                                            }
{    Tipo:       Formulario (Mto)                                              }
{ Version:       1.0.0                                                         }
{   Fecha:       02/06/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripcion:                                                                }
{    Gestion profesional de permisos en forma de arbol.                        }
{    Pinta el menu de la aplicacion como un arbol (mas las categorias de       }
{    acciones, caja y arqueo) y permite conceder/denegar/heredar permisos      }
{    por sujeto (Todos, grupo o usuario), asi como transferir permisos de      }
{    un sujeto a otro. Hereda de TfrmMtoGen pero no usa data module: el        }
{    arbol y las consultas se gestionan en codigo contra inLibPermisosAdmin.   }
{******************************************************************************}
unit inMtoPermisosArbol;

interface

uses
  inLibRegistroPantallas,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, System.Generics.Collections, System.UITypes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.ExtCtrls,
  Vcl.Menus, Data.DB, DBAccess, Uni,
  cxGraphics, cxControls, cxLookAndFeels, cxLookAndFeelPainters, cxStyles,
  cxCustomData, cxFilter, cxData, cxDataStorage, cxEdit, cxClasses,
  cxLocalization, cxContainer, cxLabel, cxTextEdit, cxButtons, cxCheckBox,
  cxRadioGroup, cxDropDownEdit, cxPC, cxInplaceContainer, cxTL, cxTLData,
  dxSkinsCore, dxSkinsDefaultPainters, dxSkinsForm, dxScrollbarAnnotations,
  dxCore, dxDateRanges,
  inMtoGen, inLibUnitForm, inLibPermisosAdmin, inLibAnfitrionMtoIntf,
  inLibPermisosIntf;

type
  TfrmMtoPermisosArbol = class(TfrmMtoGen)
    tsGestion: TcxTabSheet;
    pnlSujeto: TPanel;
    lblSujeto: TcxLabel;
    cbbSujeto: TcxComboBox;
    lblAvisoAdmin: TcxLabel;
    btnRecargar: TcxButton;
    pnlHerramientas: TPanel;
    btnExpandir: TcxButton;
    btnContraer: TcxButton;
    btnPermitirRama: TcxButton;
    btnDenegarRama: TcxButton;
    btnHeredarRama: TcxButton;
    lblFiltro: TcxLabel;
    edtFiltro: TcxTextEdit;
    pnlArbol: TPanel;
    pnlTransfer: TPanel;
    lblTransfer: TcxLabel;
    lblDe: TcxLabel;
    cbbOrigen: TcxComboBox;
    lblA: TcxLabel;
    cbbDestino: TcxComboBox;
    rgModo: TcxRadioGroup;
    chkSoloMenu: TcxCheckBox;
    btnCopiar: TcxButton;
  private
    FtlPermisos   : TcxTreeList;
    FColNombre    : TcxTreeListColumn;
    FColPermitido : TcxTreeListColumn;
    FColEstado    : TcxTreeListColumn;
    FColCodigo    : TcxTreeListColumn;
    FSujetos      : TArray<TPermisoSujeto>;
    FCatalogo     : TArray<TPermisoCodigo>;
    FSujetoActual : TPermisoSujeto;
    FExpSujeto    : TDictionary<string, string>;
    FExpGrupo     : TDictionary<string, string>;
    FExpTodos     : TDictionary<string, string>;
    FColocados    : TDictionary<string, Boolean>;
    FInicializando: Boolean;
    FRepositoriosPermisos: TRepositoriosPermisosAdmin;
    // Proveedor del menu/registro (el principal). Descubierto UNA vez
    // en CrearTablaPrincipal; sin el, esta pantalla no tiene sentido.
    FProveedorMenu: IProveedorMenuPantallas;
    procedure ConstruirInterfaz;
    procedure ConstruirArbol;
    procedure AgregarNodosMenu(AParent: TcxTreeListNode; AItem: TMenuItem;
                               AWinf: TfzaWinF);
    procedure AgregarPantallaSubmenu(AParent: TcxTreeListNode;
      AItem: TMenuItem; AWinf: TfzaWinF);
    procedure AgregarExcelSinMenu(ARegistro: TfzaWinF);
    procedure AnadirPermisosExcel(AParent: TcxTreeListNode;
      const ACall: string);
    procedure AgregarCategorias;
    procedure AgregarConsultoria;
    procedure AnadirAccionesPantalla(AParent: TcxTreeListNode;
                                     const ACall: string);
    function  NuevoNodo(AParent: TcxTreeListNode;
                        const ANombre, ACodigo: string): TcxTreeListNode;
    function  TituloCategoria(const ACodigo: string): string;
    procedure PoblarCombos;
    function  DescripcionSujeto(const ASujeto: TPermisoSujeto): string;
    function  IndiceSujeto(const ANombre: string): Integer;
    procedure CargarValoresSujeto;
    procedure RefrescarValores;
    function  ResolverEfectivo(const ACodigo: string;
                               out AOrigen: string): Boolean;
    function  PermitidoPorDefecto(const ACodigo: string): Boolean;
    function  PuedeEditarPermisos: Boolean;
    procedure CambiarReglas(ANodo: TcxTreeListNode; const AValor: string;
      ARama: Boolean);
    procedure AlternarHoja(ANode: TcxTreeListNode);
    procedure AplicarFiltro(const ATexto: string);
    procedure cbbSujetoChange(Sender: TObject);
    procedure edtFiltroChange(Sender: TObject);
    procedure btnRecargarClick(Sender: TObject);
    procedure btnExpandirClick(Sender: TObject);
    procedure btnContraerClick(Sender: TObject);
    procedure btnPermitirRamaClick(Sender: TObject);
    procedure btnDenegarRamaClick(Sender: TObject);
    procedure btnHeredarRamaClick(Sender: TObject);
    procedure btnCopiarClick(Sender: TObject);
    procedure tlPermisosMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure tlPermisosKeyDown(Sender: TObject; var Key: Word;
                                Shift: TShiftState);
  public
    class function EsPantallaMto(const AUnitForm: string): Boolean; static;
    procedure CrearTablaPrincipal; override;
    procedure ResetForm; override;
    destructor Destroy; override;
  end;

implementation

uses
  inLibMensajesVcl,
  System.StrUtils, System.Rtti, System.Types, inLibMsgConfiguracion,
  UniDataPermisosAdminRepositorio, UniDataPaginasExtension,
  inLibIdiomaConsultoria, inLibFichaConsultoria;

{$R *.dfm}

// Indices de columna del arbol (orden de creacion).
const
  cIdxNombre    = 0;
  cIdxPermitido = 1;
  cIdxEstado    = 2;
  cIdxCodigo    = 3;

procedure ForceReferenceToClass(C: TClass); begin end;

{ TfrmMtoPermisosArbol }

// ===========================================================================
//   Construccion de la interfaz (arbol en codigo)
// ===========================================================================

procedure TfrmMtoPermisosArbol.ConstruirInterfaz;
var
  itm: TcxRadioGroupItem;
begin
  // Ocultar elementos heredados de TfrmMtoGen que no aplican aqui: la
  // barra de busqueda/exportacion y los botones Grabar/Cancelar (el alta
  // de permisos es inmediata). Se conserva el boton Salir.
  pnlTopPage.Visible  := False;
  btnGrabar.Visible   := False;
  btnCancelar.Visible := False;
  pnlDataSetName.Visible := False;
  pnStateDataSet.Visible := False;
  btnPermitirRama.Hint := SHintPermitirRama;
  btnDenegarRama.Hint := SHintDenegarRama;
  btnHeredarRama.Hint := SHintHeredarRama;
  btnPermitirRama.ShowHint := True;
  btnDenegarRama.ShowHint := True;
  btnHeredarRama.ShowHint := True;
  FtlPermisos := TcxTreeList.Create(Self);
  FtlPermisos.Parent := pnlArbol;
  FtlPermisos.Align  := alClient;
  FtlPermisos.OptionsBehavior.Sorting    := False;
  FtlPermisos.OptionsData.Editing        := False;
  FtlPermisos.OptionsData.Deleting       := False;
  FtlPermisos.OptionsData.Inserting      := False;
  FtlPermisos.OptionsSelection.MultiSelect := False;
  FtlPermisos.OptionsView.Buttons        := True;
  FtlPermisos.OptionsView.Headers        := True;
  FtlPermisos.OptionsView.ShowRoot       := True;
  if FtlPermisos.Bands.Count = 0 then
    FtlPermisos.Bands.Add;
  FColNombre := FtlPermisos.CreateColumn;
  FColNombre.Position.BandIndex := 0;
  FColNombre.Caption.Text       := SColPermisoMenuPermisos;
  FColNombre.Width              := 360;
  FColNombre.Options.Editing    := False;
  FColPermitido := FtlPermisos.CreateColumn;
  FColPermitido.Position.BandIndex := 0;
  FColPermitido.Caption.Text       := SColPermitidoPermisos;
  FColPermitido.Width := MulDiv(110, CurrentPPI, 96);
  FColPermitido.DataBinding.ValueType := 'Boolean';
  FColPermitido.PropertiesClass    := TcxCheckBoxProperties;
  FColPermitido.Options.Editing    := False;
  FColEstado := FtlPermisos.CreateColumn;
  FColEstado.Position.BandIndex := 0;
  FColEstado.Caption.Text       := SColEstadoPermisos;
  FColEstado.Width := MulDiv(340, CurrentPPI, 96);
  FColEstado.Options.Editing    := False;
  FColCodigo := FtlPermisos.CreateColumn;
  FColCodigo.Position.BandIndex := 0;
  FColCodigo.Caption.Text       := SColCodigoPermisos;
  FColCodigo.Width              := 220;
  FColCodigo.Options.Editing    := False;
  FtlPermisos.OptionsBehavior.ExpandOnDblClick := False;
  FtlPermisos.OnMouseUp := tlPermisosMouseUp;
  FtlPermisos.OnKeyDown  := tlPermisosKeyDown;
  // Modo de copia del bloque de transferencia.
  rgModo.Properties.Items.Clear;
  itm := rgModo.Properties.Items.Add;
  itm.Caption := SCaptionModoCombinarPermisos;
  itm := rgModo.Properties.Items.Add;
  itm.Caption := SCaptionModoReemplazarPermisos;
  rgModo.ItemIndex := 0;
  // Eventos de los controles del .dfm (asignados en codigo).
  cbbSujeto.Properties.OnChange := cbbSujetoChange;
  edtFiltro.Properties.OnChange := edtFiltroChange;
  btnRecargar.OnClick     := btnRecargarClick;
  btnExpandir.OnClick     := btnExpandirClick;
  btnContraer.OnClick     := btnContraerClick;
  btnPermitirRama.OnClick := btnPermitirRamaClick;
  btnDenegarRama.OnClick  := btnDenegarRamaClick;
  btnHeredarRama.OnClick  := btnHeredarRamaClick;
  btnCopiar.OnClick       := btnCopiarClick;
  FColocados := TDictionary<string, Boolean>.Create;
end;

function TfrmMtoPermisosArbol.NuevoNodo(AParent: TcxTreeListNode;
  const ANombre, ACodigo: string): TcxTreeListNode;
begin
  if AParent = nil then
    Result := FtlPermisos.Root.AddChild
  else
    Result := AParent.AddChild;
  Result.Texts[cIdxNombre]     := ANombre;
  Result.Texts[cIdxCodigo]     := ACodigo;
  Result.Texts[cIdxEstado]     := '';
  Result.Values[cIdxPermitido] := Null;
  if ACodigo <> '' then
    FColocados.AddOrSetValue(ACodigo, True);
end;

// FZ-ISSUE-2618: «Facturación entre empresas» de Ventas Mayor abre la misma
// opción que la del TPV y se rige por el permiso de esta.
function CodigoPropioMenu(AItem: TMenuItem): TMenuItem;
var
  oDestino: TComponent;
begin
  Result := AItem;
  if SameText(AItem.Name, 'mnuFacturacionEmpresasMayor') and
     Assigned(AItem.Owner) then
  begin
    oDestino := AItem.Owner.FindComponent('mnuFacturasProforma');
    if oDestino is TMenuItem then
      Result := TMenuItem(oDestino);
  end;
end;

procedure TfrmMtoPermisosArbol.AgregarNodosMenu(AParent: TcxTreeListNode;
  AItem: TMenuItem; AWinf: TfzaWinF);
var
  nombre, code, sCall: string;
  node: TcxTreeListNode;
  ofza: TfzaForm;
  i: Integer;
begin
  sCall := '';
  if (AItem.Count = 0) and Assigned(AWinf) then
    sCall := AWinf.CallRegistrado(AItem);
  // La página conserva su rama y sus concesiones de Consultoría.
  if (AItem.Caption <> '-') and not EsLlamadaConsultoria(sCall) then
  begin
    nombre := Trim(StringReplace(AItem.Caption, '&', '', [rfReplaceAll]));
    if (AParent = nil) and (AItem.Count > 0) then
      nombre := Format(SMenuPrincipalPermisos, [nombre]);
    code := '';
    // Solo las hojas (sin submenu) son permisos editables. Para cada hoja
    // el codigo lo da CodigoMenu: 'menu.<CALL>' si el item esta en
    // fza_winforms, o 'menu.<Name>' si no (items abiertos directamente,
    // p.ej. Parametros de Caja, Compras, copias de seguridad...).
    if (AItem.Count = 0) and Assigned(AWinf) then
      code := AWinf.CodigoMenu(CodigoPropioMenu(AItem));
    node := NuevoNodo(AParent, nombre, code);
    // Los permisos de accion por pantalla (consultar / insertar / ...)
    // solo aplican a las pantallas que derivan de TfrmMtoGen. Las de caja
    // y demas (que NO son Mtos) solo tienen sus permisos especiales
    // (caja.*, arqueo.*...), que aparecen en las categorias.
    if (AItem.Count = 0) and Assigned(AWinf) then
    begin
      if sCall <> '' then
      begin
        ofza := AWinf.GetElement(sCall);
        if (ofza <> nil) and EsPantallaMto(ofza.UnitForm) then
          AnadirAccionesPantalla(node, sCall);
      end;
    end;
    AgregarPantallaSubmenu(node, AItem, AWinf);
    for i := 0 to AItem.Count - 1 do
      AgregarNodosMenu(node, AItem.Items[i], AWinf);
  end;
end;

// FZ-ISSUE-2496: «Compras > Sesiones» es un submenú y también la pantalla que
// abre su opción. Su permiso va en la rama, no en «Menús no visibles».
procedure TfrmMtoPermisosArbol.AgregarPantallaSubmenu(
  AParent: TcxTreeListNode; AItem: TMenuItem; AWinf: TfzaWinF);
var
  oPantalla: TfzaForm;
  iCodigo: Integer;
  sCall, sCodigo, sNombre: string;
begin
  oPantalla := nil;
  sCall := '';
  if (AItem.Count > 0) and Assigned(AWinf) then
    sCall := AWinf.CallRegistrado(AItem);
  if sCall <> '' then
    oPantalla := AWinf.GetElement(sCall);
  if Assigned(oPantalla) and EsPantallaMto(oPantalla.UnitForm) then
  begin
    sCodigo := AWinf.CodigoMenu(AItem);
    sNombre := oPantalla.Caption;
    for iCodigo := 0 to High(FCatalogo) do
      if SameText(FCatalogo[iCodigo].Codigo, sCodigo) and
         (FCatalogo[iCodigo].Descripcion <> '') then
        sNombre := FCatalogo[iCodigo].Descripcion;
    AnadirAccionesPantalla(NuevoNodo(AParent, sNombre, sCodigo), sCall);
  end;
end;

// Una rama por página publicada de consultoría. El mantenimiento completo
// añade alta, borrado, exportación e impresión.
procedure TfrmMtoPermisosArbol.AgregarConsultoria;
const
  PREFIJO = 'consultoria.';
var
  oRepo: TRepositorioPaginas;
  oPagina: TPaginaExtension;
  oAccion: TAccionDisenada;
  oRaiz, oNodo: TcxTreeListNode;
  sBase, sTitulo: string;
begin
  oRaiz := nil;
  oRepo := TRepositorioPaginas.Create(ConexionPrincipal, Permisos,
    IdentidadSesion.Usuario);
  try
    for oPagina in oRepo.Publicaciones do
    begin
      if not Assigned(oRaiz) then
        oRaiz := NuevoNodo(nil,
          TextoConsultoria('Páginas de consultoría'), '');
      sTitulo := oPagina.Nombre;
      if oPagina.Grupo <> '' then
        sTitulo := oPagina.Grupo + ' · ' + oPagina.Nombre;
      sBase := PREFIJO + oPagina.ClavePermiso;
      oNodo := NuevoNodo(oRaiz, sTitulo, '');
      NuevoNodo(oNodo, SAccionConsultarPermisos, sBase + '.abrir');
      NuevoNodo(oNodo, SAccionModificarPermisos, sBase + '.editar');
      if oPagina.EsMantenimientoCompleto then
      begin
        NuevoNodo(oNodo, SAccionAltaPermisos, sBase + '.insertar');
        NuevoNodo(oNodo, SAccionBorrarPermisos, sBase + '.borrar');
        AnadirPermisosExcel(oNodo, sBase);
        NuevoNodo(oNodo, SAccionImprimirPermisos, sBase + '.imprimir');
        for oAccion in AccionesDisenadas(oPagina.Proyecto) do
          NuevoNodo(oNodo, Format(TextoConsultoria('Ejecutar %s'),
            [oAccion.Nombre]), CodigoPermisoAccionConsultoria(
            oPagina.Id, oAccion.Nombre));
      end;
    end;
  finally
    oRepo.Free;
  end;
end;

procedure TfrmMtoPermisosArbol.AgregarCategorias;
var
  catNodes: TDictionary<string, TcxTreeListNode>;
  i: Integer;
  titulo, nombre: string;
  catNode: TcxTreeListNode;
begin
  catNodes := TDictionary<string, TcxTreeListNode>.Create;
  try
    for i := 0 to High(FCatalogo) do
    begin
      if not FColocados.ContainsKey(FCatalogo[i].Codigo) and
         not EsCodigoPermisoAccionConsultoria(FCatalogo[i].Codigo) then
      begin
        titulo := TituloCategoria(FCatalogo[i].Codigo);
        if not catNodes.TryGetValue(titulo, catNode) then
        begin
          catNode := NuevoNodo(nil, titulo, '');
          catNodes.Add(titulo, catNode);
        end;
        nombre := FCatalogo[i].Descripcion;
        if nombre = '' then
          nombre := FCatalogo[i].Codigo;
        NuevoNodo(catNode, nombre, FCatalogo[i].Codigo);
      end;
    end;
  finally
    FreeAndNil(catNodes);
  end;
end;

procedure TfrmMtoPermisosArbol.AnadirPermisosExcel(AParent: TcxTreeListNode;
  const ACall: string);
begin
  NuevoNodo(AParent, SAccionExportarExcelPermisos,
    CodigoPermisoMto(ACall, apmExcel));
  NuevoNodo(AParent, SAccionEditarExcelPermisos,
    CodigoPermisoMto(ACall, apmEditarExcel));
end;

procedure TfrmMtoPermisosArbol.AgregarExcelSinMenu(ARegistro: TfzaWinF);
var
  oRaiz, oNodo: TcxTreeListNode;
  oPantalla: TfzaForm;
  iPantalla: Integer;
begin
  oRaiz := nil;
  if Assigned(ARegistro) then
    for iPantalla := 0 to ARegistro.Count - 1 do
    begin
      oPantalla := ARegistro.Item(iPantalla);
      if (oPantalla.Call <> '') and not FColocados.ContainsKey(
        CodigoPermisoMto(oPantalla.Call, apmExcel)) and
        EsPantallaMto(oPantalla.UnitForm) then
      begin
        if not Assigned(oRaiz) then
          oRaiz := NuevoNodo(nil, TextoConsultoria('Otros mantenimientos'), '');
        oNodo := NuevoNodo(oRaiz, oPantalla.Caption, '');
        AnadirPermisosExcel(oNodo, oPantalla.Call);
      end;
    end;
end;

procedure TfrmMtoPermisosArbol.AnadirAccionesPantalla(
  AParent: TcxTreeListNode; const ACall: string);
begin
  if SameText(ACall, 'PrestaShopCola') or
     SameText(ACall, 'VentasWsCola') then
  begin
    NuevoNodo(AParent, SAccionConsultarPermisos, ACall + '.consultar');
    AnadirPermisosExcel(AParent, ACall);
    NuevoNodo(
      AParent,
      SAccionVerPeticionPermisos,
      ACall + '.detalle');
  end
  else
  begin
    NuevoNodo(AParent, SAccionConsultarPermisos, ACall + '.consultar');
    NuevoNodo(AParent, SAccionAltaPermisos, ACall + '.insertar');
    NuevoNodo(AParent, SAccionModificarPermisos, ACall + '.modificar');
    NuevoNodo(AParent, SAccionBorrarPermisos, ACall + '.borrar');
    AnadirPermisosExcel(AParent, ACall);
    NuevoNodo(AParent, SAccionImprimirPermisos, ACall + '.imprimir');
    if SameText(ACall, 'Articulos') then
      NuevoNodo(
        AParent,
        SAccionActivarWebPermisos,
        PERMISO_ARTICULOS_ACTIVAR_DESACTIVAR_WEB);
  end;
end;

class function TfrmMtoPermisosArbol.EsPantallaMto(
  const AUnitForm: string): Boolean;
var
  ctx: TRttiContext;
  lType: TRttiType;
begin
  // Resuelve la clase del formulario por RTTI y comprueba si hereda de
  // TfrmMtoGen. Asi solo los mantenimientos reciben los permisos de
  // accion; las pantallas de caja, menus y demas quedan fuera.
  Result := False;
  if AUnitForm <> '' then
  begin
    ctx := TRttiContext.Create;
    try
      lType := ctx.FindType(AUnitForm);
      if (lType <> nil) and (lType.IsInstance) then
        Result := lType.AsInstance.MetaclassType.InheritsFrom(TfrmMtoGen);
    finally
      ctx.Free;
    end;
  end;
end;

function TfrmMtoPermisosArbol.TituloCategoria(const ACodigo: string): string;
var
  p: Integer;
  pref: string;
begin
  p := Pos('.', ACodigo);
  if p > 0 then
    pref := Copy(ACodigo, 1, p - 1)
  else
    pref := ACodigo;
  if StartsText('caja.buscar.', ACodigo) then
    Result := SCategoriaCajaBuscarPermisos
  else if SameText(pref, 'caja') then
    Result := SCategoriaCajaPermisos
  else if SameText(pref, 'arqueo') then
    Result := SCategoriaArqueoPermisos
  else if SameText(pref, 'menu') then
    Result := SCategoriaMenusOcultosPermisos
  else
    Result := SCategoriaOtrosPermisos;
end;

procedure TfrmMtoPermisosArbol.ConstruirArbol;
var
  oMenu: TMainMenu;
  oRegistro: TfzaWinF;
  i: Integer;
begin
  FtlPermisos.Clear;
  FColocados.Clear;
  // FProveedorMenu se exige en CrearTablaPrincipal: aqui ya esta.
  oMenu := FProveedorMenu.MenuAplicacion;
  oRegistro := FProveedorMenu.RegistroPantallas;
  FtlPermisos.BeginUpdate;
  try
    if (oMenu <> nil) and (oRegistro <> nil) then
      for i := 0 to oMenu.Items.Count - 1 do
        AgregarNodosMenu(nil, oMenu.Items[i], oRegistro);
    AgregarConsultoria;
    AgregarExcelSinMenu(oRegistro);
    AgregarCategorias;
  finally
    FtlPermisos.EndUpdate;
  end;
end;

// ===========================================================================
//   Sujetos y combos
// ===========================================================================

function TfrmMtoPermisosArbol.DescripcionSujeto(
  const ASujeto: TPermisoSujeto): string;
begin
  case ASujeto.Tipo of
    tsTodos:
      Result := SSujetoTodosPermisos;
    tsGrupo:
      if ASujeto.EsAdmin then
        Result := Format(SSujetoGrupoAdminPermisos, [ASujeto.Nombre])
      else
        Result := Format(SSujetoGrupoPermisos, [ASujeto.Nombre]);
    tsUsuario:
      Result := Format(SSujetoUsuarioPermisos,
        [ASujeto.Nombre, ASujeto.Grupo]);
  else
    Result := ASujeto.Nombre;
  end;
end;

procedure TfrmMtoPermisosArbol.PoblarCombos;
var
  i: Integer;
  s: string;
begin
  cbbSujeto.Properties.Items.Clear;
  cbbOrigen.Properties.Items.Clear;
  cbbDestino.Properties.Items.Clear;
  for i := 0 to High(FSujetos) do
  begin
    s := DescripcionSujeto(FSujetos[i]);
    cbbSujeto.Properties.Items.Add(s);
    cbbOrigen.Properties.Items.Add(s);
    cbbDestino.Properties.Items.Add(s);
  end;
  if Length(FSujetos) > 0 then
  begin
    cbbSujeto.ItemIndex := 0;
    cbbOrigen.ItemIndex := 0;
    cbbDestino.ItemIndex := -1;
  end;
end;

function TfrmMtoPermisosArbol.IndiceSujeto(const ANombre: string): Integer;
var
  i: Integer;
begin
  Result := -1;
  for i := 0 to High(FSujetos) do
    if (Result < 0) and SameText(FSujetos[i].Nombre, ANombre) then
      Result := i;
end;

procedure TfrmMtoPermisosArbol.CargarValoresSujeto;
begin
  FreeAndNil(FExpSujeto);
  FreeAndNil(FExpGrupo);
  FreeAndNil(FExpTodos);
  FExpSujeto := TPermisosAdmin.CargarExplicitos(
    FRepositoriosPermisos.Consulta,
    FSujetoActual.Nombre);
  FExpTodos := TPermisosAdmin.CargarExplicitos(
    FRepositoriosPermisos.Consulta,
    'Todos');
  if (FSujetoActual.Tipo = tsUsuario) and (FSujetoActual.Grupo <> '') then
    FExpGrupo := TPermisosAdmin.CargarExplicitos(
      FRepositoriosPermisos.Consulta,
      FSujetoActual.Grupo)
  else
    FExpGrupo := nil;
  if FSujetoActual.EsAdmin then
    lblAvisoAdmin.Caption := SCaptionAvisoSujetoAdministrador
  else
    lblAvisoAdmin.Caption := SAyudaCambiarPermiso;
  RefrescarValores;
end;

// ===========================================================================
//   Resolucion y refresco de valores
// ===========================================================================

function TfrmMtoPermisosArbol.ResolverEfectivo(const ACodigo: string;
  out AOrigen: string): Boolean;
var
  bExigeConcesion: Boolean;
  v: string;
begin
  // Los permisos con concesión expresa solo cuentan para usuario y grupo.
  bExigeConcesion := PermisoAusenteCodigo(ACodigo) = paExigirConcesion;
  Result := PermitidoPorDefecto(ACodigo);
  if Result and EsMenuLimitadoPorTienda(ACodigo) then
    AOrigen := SOrigenDefectoSalvoTiendaPermisos
  else if Result then
    AOrigen := SOrigenDefectoPermitidoPermisos
  else
    AOrigen := SOrigenDefectoDenegadoPermisos;
  if (FSujetoActual.Tipo <> tsTodos) and not bExigeConcesion and
     (FExpTodos <> nil) and
     FExpTodos.TryGetValue(ACodigo, v) then
  begin
    Result  := (v = 'S');
    AOrigen := SOrigenHeredadoTodosPermisos;
  end;
  if (FSujetoActual.Tipo = tsUsuario) and (FExpGrupo <> nil) and
     FExpGrupo.TryGetValue(ACodigo, v) then
  begin
    Result  := (v = 'S');
    AOrigen := Format(SOrigenHeredadoGrupoPermisos,
      [FSujetoActual.Grupo]);
  end;
  if bExigeConcesion and (FSujetoActual.Tipo = tsTodos) then
    AOrigen := SOrigenExigeConcesionPermisos
  else if (FExpSujeto <> nil) and FExpSujeto.TryGetValue(ACodigo, v) then
  begin
    Result  := (v = 'S');
    AOrigen := SOrigenPropioPermisos;
  end;
  // Con reglas o sin ellas, solo la ve un grupo administrador.
  if EsMenuReservadoAdministrador(ACodigo) then
  begin
    Result := FSujetoActual.EsAdmin;
    AOrigen := SOrigenReservadoAdministradorPermisos;
  end;
end;

function TfrmMtoPermisosArbol.PermitidoPorDefecto(
  const ACodigo: string): Boolean;
begin
  Result := (not SameText(
               ACodigo,
               PERMISO_ARTICULOS_ACTIVAR_DESACTIVAR_WEB)) and
            (PermisoAusenteCodigo(ACodigo) = paPermitir);
end;

procedure TfrmMtoPermisosArbol.RefrescarValores;
var
  i: Integer;
  procedure Contar(N: TcxTreeListNode; var APermit, ATotal: Integer);
  var
    j: Integer;
    code, o: string;
  begin
    code := N.Texts[cIdxCodigo];
    if code <> '' then
    begin
      Inc(ATotal);
      if ResolverEfectivo(code, o) then
        Inc(APermit);
    end;
    for j := 0 to N.Count - 1 do
      Contar(N.Items[j], APermit, ATotal);
  end;
  procedure Walk(N: TcxTreeListNode);
  var
    j, p, t: Integer;
    code, o: string;
    efec: Boolean;
  begin
    code := N.Texts[cIdxCodigo];
    if code <> '' then
    begin
      efec := ResolverEfectivo(code, o);
      N.Values[cIdxPermitido] := efec;
      if efec then
        N.Texts[cIdxEstado] := Format(SEstadoPermitidoPermisos, [o])
      else
        N.Texts[cIdxEstado] := Format(SEstadoDenegadoPermisos, [o]);
    end
    else
    begin
      p := 0;
      t := 0;
      Contar(N, p, t);
      // FZ-ISSUE-2508: a medias solo si es una parte de la rama.
      if (p > 0) and (p < t) then
        N.Values[cIdxPermitido] := Null
      else
        N.Values[cIdxPermitido] := p > 0;
      if t > 0 then
        N.Texts[cIdxEstado] := Format(SEstadoResumenPermisos, [p, t])
      else
        N.Texts[cIdxEstado] := '';
    end;
    for j := 0 to N.Count - 1 do
      Walk(N.Items[j]);
  end;
begin
  FtlPermisos.BeginUpdate;
  try
    for i := 0 to FtlPermisos.Root.Count - 1 do
      Walk(FtlPermisos.Root.Items[i]);
  finally
    FtlPermisos.EndUpdate;
  end;
end;

// ===========================================================================
//   Edicion de permisos
// ===========================================================================

// Abrir la pantalla (menu.Permisos) no autoriza a cambiar permisos: hace
// falta Permisos.modificar, que exige concesión expresa (FZ-ISSUE-028).
function TfrmMtoPermisosArbol.PuedeEditarPermisos: Boolean;
begin
  Result := PuedeAccionMtoVigente(apmModificar);
  if not Result then
    ShowMessage_fza(SErrorPermisoModificarRegistro);
end;

procedure TfrmMtoPermisosArbol.CambiarReglas(ANodo: TcxTreeListNode;
  const AValor: string; ARama: Boolean);
var
  Cambios: TDictionary<string, TPermisoCodigo>;
  Accion, Pregunta: string;

  procedure Recoger(Nodo: TcxTreeListNode);
  var
    I: Integer;
    Regla: TPermisoCodigo;
    Actual: string;
  begin
    Regla.Codigo := Nodo.Texts[cIdxCodigo];
    if (Regla.Codigo <> '') and
       ((AValor = '') or not EsMenuReservadoAdministrador(Regla.Codigo)) and
       ((AValor = '') or (FSujetoActual.Tipo <> tsTodos) or
        (PermisoAusenteCodigo(Regla.Codigo) <> paExigirConcesion)) then
    begin
      if not FExpSujeto.TryGetValue(Regla.Codigo, Actual) then
        Actual := '';
      if Actual <> AValor then
      begin
        Regla.Descripcion := Nodo.Texts[cIdxNombre];
        Cambios.AddOrSetValue(LowerCase(Regla.Codigo), Regla);
      end;
    end;
    if ARama then
      for I := 0 to Nodo.Count - 1 do
        Recoger(Nodo.Items[I]);
  end;

begin
  if ANodo = nil then
    ShowMessage_fza(SErrorNodoPermisosNoSeleccionado)
  else if Assigned(FExpSujeto) and PuedeEditarPermisos then
  begin
    Cambios := TDictionary<string, TPermisoCodigo>.Create;
    try
      Recoger(ANodo);
      if Cambios.Count = 0 then
        ShowMessage_fza(SInfoSinCambiosPermisos)
      else
      begin
        if AValor = 'S' then
          Accion := SAccionPermitirReglas
        else if AValor = 'N' then
          Accion := SAccionDenegarReglas
        else
          Accion := SAccionHeredarReglas;
        Pregunta := Format(SConfirmarCambioReglas,
          [Accion, ANodo.Texts[cIdxNombre],
           DescripcionSujeto(FSujetoActual), Cambios.Count]);
        if ARama and (ANodo.Count > 0) then
          Pregunta := SAlcanceRamaPermisos + sLineBreak + Pregunta;
        if MessageDlg_fza(Pregunta, mtConfirmation, [mbYes, mbNo],
             0, mbNo) = mrYes then
        begin
          Screen.Cursor := crHourGlass;
          try
            TPermisosAdmin.Aplicar(FRepositoriosPermisos.Edicion,
              ContextoSesion, FSujetoActual.Nombre, AValor,
              Cambios.Values.ToArray);
            CargarValoresSujeto;
          finally
            Screen.Cursor := crDefault;
          end;
        end;
      end;
    finally
      Cambios.Free;
    end;
  end;
end;

procedure TfrmMtoPermisosArbol.AlternarHoja(ANode: TcxTreeListNode);
var
  Codigo, Origen: string;
begin
  if Assigned(ANode) then
  begin
    Codigo := ANode.Texts[cIdxCodigo];
    if Codigo = '' then
      ShowMessage_fza(SInfoSoloRamaPermisos)
    else if EsMenuReservadoAdministrador(Codigo) then
      ShowMessage_fza(SInfoReservadoAdministradorPermisos)
    else if (FSujetoActual.Tipo = tsTodos) and
            (PermisoAusenteCodigo(Codigo) = paExigirConcesion) then
      ShowMessage_fza(SInfoSoloGrupoUsuario)
    else if ResolverEfectivo(Codigo, Origen) then
      CambiarReglas(ANode, 'N', False)
    else
      CambiarReglas(ANode, 'S', False);
  end;
end;

procedure TfrmMtoPermisosArbol.AplicarFiltro(const ATexto: string);
var
  lt: string;
  i: Integer;
  function Match(N: TcxTreeListNode): Boolean;
  var
    j: Integer;
    hijo, vis: Boolean;
    nom, code: string;
  begin
    hijo := False;
    for j := 0 to N.Count - 1 do
      if Match(N.Items[j]) then
        hijo := True;
    nom  := LowerCase(N.Texts[cIdxNombre]);
    code := LowerCase(N.Texts[cIdxCodigo]);
    vis := hijo or (lt = '') or (Pos(lt, nom) > 0) or (Pos(lt, code) > 0);
    N.Visible := vis;
    Result := vis;
  end;
begin
  lt := LowerCase(Trim(ATexto));
  FtlPermisos.BeginUpdate;
  try
    for i := 0 to FtlPermisos.Root.Count - 1 do
      Match(FtlPermisos.Root.Items[i]);
  finally
    FtlPermisos.EndUpdate;
  end;
  if lt <> '' then
    FtlPermisos.FullExpand;
end;

// ===========================================================================
//   Manejadores de eventos
// ===========================================================================

procedure TfrmMtoPermisosArbol.cbbSujetoChange(Sender: TObject);
var
  i: Integer;
begin
  if not FInicializando then
  begin
    i := cbbSujeto.ItemIndex;
    if (i >= 0) and (i < Length(FSujetos)) then
    begin
      FSujetoActual := FSujetos[i];
      CargarValoresSujeto;
    end;
  end;
end;

procedure TfrmMtoPermisosArbol.edtFiltroChange(Sender: TObject);
begin
  AplicarFiltro(edtFiltro.Text);
end;

procedure TfrmMtoPermisosArbol.btnRecargarClick(Sender: TObject);
var
  sNombre: string;
  idx: Integer;
begin
  FInicializando := True;
  try
    sNombre := FSujetoActual.Nombre;
    FSujetos := TPermisosAdmin.ListarSujetos(
      FRepositoriosPermisos.Consulta);
    FCatalogo := TPermisosAdmin.CatalogoCodigos(
      FRepositoriosPermisos.Consulta);
    PoblarCombos;
    ConstruirArbol;
    idx := IndiceSujeto(sNombre);
    if idx < 0 then
      idx := 0;
    cbbSujeto.ItemIndex := idx;
    if (idx >= 0) and (idx < Length(FSujetos)) then
      FSujetoActual := FSujetos[idx];
  finally
    FInicializando := False;
  end;
  CargarValoresSujeto;
  AplicarFiltro(edtFiltro.Text);
end;

procedure TfrmMtoPermisosArbol.btnExpandirClick(Sender: TObject);
begin
  FtlPermisos.FullExpand;
end;

procedure TfrmMtoPermisosArbol.btnContraerClick(Sender: TObject);
begin
  FtlPermisos.FullCollapse;
end;

procedure TfrmMtoPermisosArbol.btnPermitirRamaClick(Sender: TObject);
begin
  CambiarReglas(FtlPermisos.FocusedNode, 'S', True);
end;

procedure TfrmMtoPermisosArbol.btnDenegarRamaClick(Sender: TObject);
begin
  CambiarReglas(FtlPermisos.FocusedNode, 'N', True);
end;

procedure TfrmMtoPermisosArbol.btnHeredarRamaClick(Sender: TObject);
begin
  CambiarReglas(FtlPermisos.FocusedNode, '', True);
end;

procedure TfrmMtoPermisosArbol.btnCopiarClick(Sender: TObject);
var
  io, idx, n: Integer;
  org, dst: TPermisoSujeto;
  reempl: Boolean;
  msg, sModo, sFiltro: string;
begin
  io  := cbbOrigen.ItemIndex;
  idx := cbbDestino.ItemIndex;
  if (io < 0) or (idx < 0) or (io > High(FSujetos)) or
     (idx > High(FSujetos)) then
    ShowMessage_fza(SErrorOrigenDestinoPermisosNoSeleccionados)
  else
  begin
    org := FSujetos[io];
    dst := FSujetos[idx];
    if SameText(org.Nombre, dst.Nombre) then
      ShowMessage_fza(SErrorOrigenDestinoPermisosIguales)
    else if PuedeEditarPermisos then
    begin
      reempl := (rgModo.ItemIndex = 1);
      if reempl then
        sModo := SInfoModoReemplazarPermisos
      else
        sModo := SInfoModoCombinarPermisos;
      if chkSoloMenu.Checked then
        sFiltro := SInfoAlcancePermisosMenu
      else
        sFiltro := SInfoAlcanceTodosPermisos;
      msg := Format(SPreguntaCopiarPermisos,
                    [org.Nombre, dst.Nombre, sModo, sFiltro]);
      if MessageDlg_fza(msg, mtConfirmation, [mbYes, mbNo], 0,
        mbNo) = mrYes then
      begin
        Screen.Cursor := crHourGlass;
        try
          n := TPermisosAdmin.Copiar(
            FRepositoriosPermisos.Edicion,
            ContextoSesion,
            org.Nombre,
            dst.Nombre, reempl, chkSoloMenu.Checked);
        finally
          Screen.Cursor := crDefault;
        end;
        ShowMessage_fza(Format(SInfoPermisosCopiados,
                           [n, org.Nombre, dst.Nombre]));
        if SameText(dst.Nombre, FSujetoActual.Nombre) then
          CargarValoresSujeto;
      end;
    end;
  end;
end;

procedure TfrmMtoPermisosArbol.tlPermisosMouseUp(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if Button = mbLeft then
  begin
    FtlPermisos.HitTest.Recalculate(Point(X, Y));
    if (FtlPermisos.HitTest.HitColumn = FColPermitido) and
       Assigned(FtlPermisos.HitTest.HitNode) then
      AlternarHoja(FtlPermisos.HitTest.HitNode);
  end;
end;

procedure TfrmMtoPermisosArbol.tlPermisosKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  if Key = VK_SPACE then
  begin
    AlternarHoja(FtlPermisos.FocusedNode);
    Key := 0;
  end;
end;

// ===========================================================================
//   Ciclo de vida
// ===========================================================================

procedure TfrmMtoPermisosArbol.CrearTablaPrincipal;
begin
  inherited;
  // Descubrir el proveedor UNA vez (patron 5.3). Antes, sin proveedor,
  // el arbol quedaba vacio en silencio: ahora falla ruidosamente.
  if not Supports(Self.Owner, IProveedorMenuPantallas,
                  FProveedorMenu) then
    raise EServicioNoDisponible.Create(SErrorPermisosSinProveedorMenu);
  FRepositoriosPermisos := CrearRepositoriosPermisosAdmin(
    ConexionPrincipal);
  FInicializando := True;
  try
    ConstruirInterfaz;
    FSujetos := TPermisosAdmin.ListarSujetos(
      FRepositoriosPermisos.Consulta);
    FCatalogo := TPermisosAdmin.CatalogoCodigos(
      FRepositoriosPermisos.Consulta);
    PoblarCombos;
    ConstruirArbol;
    if Length(FSujetos) > 0 then
      FSujetoActual := FSujetos[0];
  finally
    FInicializando := False;
  end;
  CargarValoresSujeto;
  if (pcPantalla <> nil) and (tsGestion <> nil) then
    pcPantalla.ActivePage := tsGestion;
end;

procedure TfrmMtoPermisosArbol.ResetForm;
begin
  inherited;
  if (pcPantalla <> nil) and (tsGestion <> nil) then
    pcPantalla.ActivePage := tsGestion;
end;

destructor TfrmMtoPermisosArbol.Destroy;
begin
  FreeAndNil(FExpSujeto);
  FreeAndNil(FExpGrupo);
  FreeAndNil(FExpTodos);
  FreeAndNil(FColocados);
  inherited;
end;

initialization
  RegistrarPantalla(TfrmMtoPermisosArbol);
  ForceReferenceToClass(TfrmMtoPermisosArbol);

end.
