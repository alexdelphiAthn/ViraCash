{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoCajaParam                                                }
{    Tipo:       Formulario (Core)                                             }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Formulario de mantenimiento de parametros de caja.                        }
{    Editor tipo inspector con categorias para la configuracion del TPV.       }
{******************************************************************************}
unit inMtoCajaParam;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, System.Generics.Collections,
  System.Generics.Defaults,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, cxGraphics, cxControls, cxLookAndFeels,
  cxLookAndFeelPainters, cxStyles, cxFilter, dxScrollbarAnnotations, cxEdit,
  cxCheckBox, cxInplaceContainer, cxTextEdit, cxContainer,
  inLibGlobalVar, dxCoreGraphics, cxMaskEdit, cxButtonEdit, cxSpinEdit,
  Vcl.ExtCtrls, inMtoFrmBase, cxDropDownEdit, Vcl.Menus, Vcl.StdCtrls,
  cxButtons, JvComponentBase, JvInspector, JvExControls, System.Actions,
  Vcl.ActnList, Vcl.Printers, System.UITypes, inLibParametrosIntf,
  inLibAppParamPersistenciaIntf, inLibPermisosIntf,
  inLibCajaPantallaInyeccion;

type
  // Tipos de punteros necesarios para la generación dinámica en JvInspector
  PBoolean = ^Boolean;
  PInteger = ^Integer;
  PString  = ^String;

  TfrmMtoCajaParam = class(TFrmBase)
    Panel1: TPanel;
    edtBusqueda: TcxButtonEdit;
    Panel2: TPanel;
    cmbGrupoUsuario: TcxComboBox;
    lblDestino: TLabel;
    lblPrioridad: TLabel;
    btnGuardar: TcxButton;
    btnChangeId: TcxButton;
    lblEstadoAmbito: TLabel;
    JvInspector1: TJvInspector;
    JvInspectorDotNETPainter1: TJvInspectorDotNETPainter;
    ActionList1: TActionList;
    actGuardar: TAction;
    actSalir: TAction;
    actGuardarLayout: TAction;

    procedure cxButtonEdit1PropertiesButtonClick(Sender: TObject;
                                                 AButtonIndex: Integer);
    procedure edtBusquedaKeyDown(Sender: TObject;
                                 var Key: Word;
                                 Shift: TShiftState);
    procedure FormShow(Sender: TObject);
    procedure edtBusquedaChange(Sender: TObject);
    procedure cmbGrupoUsuarioPropertiesChange(Sender: TObject);
    procedure btnGuardarClick(Sender: TObject);
    procedure btnChangeIdClick(Sender: TObject);
    procedure actGuardarExecute(Sender: TObject);
    procedure actSalirExecute(Sender: TObject);
    procedure actGuardarLayoutExecute(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyDown(Sender: TObject;
                          var Key: Word;
                          Shift: TShiftState);
  private
    // Listas para gestionar la memoria dinámica de los parámetros
    FBools: TList<PBoolean>;
    FInts:  TList<PInteger>;
    FStrs:  TList<PString>;
    FAmbitos: TAmbitosAppParam;
    FPrioridadNormal: string;
    FValoresOriginales: TDictionary<string, string>;
    FParametrosEdicion: IParametrosEdicion;
    FRepositorioPersistencia: IRepositorioAppParam;
    FCargaCorrecta: Boolean;
    FIndiceAmbito: Integer;
    FValidandoNumero: Boolean;
    FNumeroInvalido: Boolean;
    procedure SeleccionarAmbitoSinEvento(AIndice: Integer);
    procedure VolverAHeredar(Sender: TObject);
    procedure CargarAmbito;
    function ConfirmarCambiosPendientes(const APregunta: string): Boolean;
    procedure ValidarNumero(Sender: TObject; Item: TJvCustomInspectorItem;
      var NewValue: string; var AllowChange: Boolean);
    procedure AjustarColumnaNombres(Sender: TObject);
    procedure CapturarValoresOriginales;
    function  HayCambiosPendientes: Boolean;
    function UsuarioPuedeEditarParametro(const ANombre: string): Boolean;
    procedure LimpiarMemoria;
    procedure ResetearADefectos;
    function  ObtenerCategoria(
      const AClave, ATexto: string): TJvInspectorCustomCategoryItem;
    function AmbitoSeleccionado: string;
    function  BuscarItemPorNombre(ItemPadre: TJvCustomInspectorItem;
                                  const Nombre: string): TJvCustomInspectorItem;
    procedure FiltrarVerticalGrid(Grid: TJvInspector; Texto: string);
    procedure CargarParametros(Grid: TJvInspector;
                               const pUsuario,
                               pGrupo: string);
    function ParametrosVisibles: TArray<TParamInfo>;
    procedure GuardarLayout;
    procedure RestaurarLayout;
    procedure GetAmbitosCanjeValeList(Sender: TJvCustomInspectorItem;
      Strings: TStrings);
    procedure GetTipoImpresionList(Sender: TJvCustomInspectorItem;
                                   Strings: TStrings);
    procedure GetImpresorasList(Sender: TJvCustomInspectorItem;
                                Strings: TStrings);
    procedure GetTarifasList(Sender: TJvCustomInspectorItem;
                             Strings: TStrings);
    procedure GetGruposEdicionTicketList(Sender: TJvCustomInspectorItem;
      Strings: TStrings);
  protected
    procedure ConstruirInspector;
  public
    function CloseQuery: Boolean; override;
    constructor Create(
      AOwner: TComponent;
      const AContexto: TContextoAutorizacionPantalla;
      const ADependencias: TDependenciasParametrosCaja); reintroduce;
      overload;
  end;

implementation

{$R *.dfm}

uses
  inLibMensajesVcl, inLibInspectorSkin, System.Math,
  inLibDesplegableRaton,
  StrUtils, inLibLayoutForm, inLibMsgCaja, inLibCajaParam, inLibPerfilesUsuarioIntf,
  inLibTrazabilidad, inLibPosicionFormulario, inLibPlantillasTicketTexto,
  inLibParametrosBase, inLibMsgConfiguracion;

function TextoParaCaja(const ANombre, AValor: string): string;
begin
  Result := AValor;
  if SameText(ANombre, cParametroMotorTicket) and
     SameText(AValor, cMotorTicketDebug) then
    Result := SMotorVistaPrevia
  else if SameText(ANombre, 'vgerAmbitoCanjeVale') then
  begin
    if SameText(AValor, 'TODOS') then
      Result := SCanjeEmpresa
    else if SameText(AValor, 'ALMACEN') then
      Result := SCanjeAlmacen
    else if SameText(AValor, 'CAJA') then
      Result := SCanjeCaja
    else if SameText(AValor, 'GRUPO') then
      Result := SCanjeGrupo;
  end;
end;

function CodigoParaCaja(AItem: TJvCustomInspectorItem): string;
begin
  Result := AItem.Data.AsString;
  if SameText(AItem.Name, cParametroMotorTicket) and
     SameText(Result, SMotorVistaPrevia) then
    Result := cMotorTicketDebug
  else if SameText(AItem.Name, 'vgerAmbitoCanjeVale') then
  begin
    if SameText(Result, SCanjeEmpresa) then
      Result := 'TODOS'
    else if SameText(Result, SCanjeAlmacen) then
      Result := 'ALMACEN'
    else if SameText(Result, SCanjeCaja) then
      Result := 'CAJA'
    else if SameText(Result, SCanjeGrupo) then
      Result := 'GRUPO';
  end;
end;

constructor TfrmMtoCajaParam.Create(
  AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const ADependencias: TDependenciasParametrosCaja);
begin
  ADependencias.Validar;
  FParametrosEdicion := ADependencias.Edicion;
  FRepositorioPersistencia := ADependencias.Persistencia;
  inherited Create(AOwner, AContexto);
end;

// ----------------------------------------------------------------------
// GESTIÓN DE MEMORIA Y CICLO DE VIDA
// ----------------------------------------------------------------------

procedure TfrmMtoCajaParam.FormCreate(Sender: TObject);
var
  Dependencias: TDependenciasParametrosCaja;
begin
  inherited;
  Dependencias.Edicion := FParametrosEdicion;
  Dependencias.Persistencia := FRepositorioPersistencia;
  Dependencias.Validar;
  if jvntrstb1 <> nil then
    jvntrstb1.EnterAsTab := False;
  FBools := TList<PBoolean>.Create;
  FInts  := TList<PInteger>.Create;
  FStrs  := TList<PString>.Create;
  FValoresOriginales := TDictionary<string, string>.Create;
  AplicarPintorSkin(JvInspector1, JvInspectorDotNETPainter1);
  CrearMenuHerencia(JvInspector1, AmbitoSeleccionado, VolverAHeredar);
  AsegurarAperturaConRaton(cmbGrupoUsuario);
  JvInspector1.OnItemValueChanging := ValidarNumero;
end;

function ErrorNumeroCaja(const ANombre, ADescripcion, ATexto: string): string;
var
  iNumero: Integer;
begin
  Result := '';
  if not TryStrToInt(Trim(ATexto), iNumero) then
    Result := Format(SNumeroCajaInvalido, [ADescripcion])
  else if SameText(ANombre, 'vgerArqueoNivelesFamilia') and
    ((iNumero < 1) or (iNumero > 9)) then
    Result := Format(SNumeroCajaIntervalo, [ADescripcion, 1, 9])
  else if SameText(ANombre, cParametroEsperaDeteccionImpresora) and
    ((iNumero < 0) or (iNumero > 300)) then
    Result := Format(SNumeroCajaIntervalo, [ADescripcion, 0, 300])
  else if (iNumero < 0) and (SameText(ANombre, 'vgerMaxOpPending') or
    SameText(ANombre, 'vgerDiasCaducidadVale')) then
    Result := Format(SNumeroCajaNegativo, [ADescripcion]);
end;

procedure TfrmMtoCajaParam.ValidarNumero(Sender: TObject;
  Item: TJvCustomInspectorItem; var NewValue: string;
  var AllowChange: Boolean);
var
  sError: string;
begin
  if Assigned(Item.Data) and (Item.Data.TypeInfo.Kind = tkInteger) then
  begin
    sError := ErrorNumeroCaja(Item.Name, Item.DisplayName, NewValue);
    AllowChange := sError = '';
    if AllowChange then
      NewValue := Trim(NewValue)
    else if not FValidandoNumero then
    begin
      FValidandoNumero := True;
      FNumeroInvalido := True;
      try
        ShowMessage_fza(sError);
      finally
        FValidandoNumero := False;
      end;
    end;
  end;
end;

// Aprovechar la anchura disponible al maximizar sin tapar la columna de
// valores ni reducir una anchura mayor que haya elegido el usuario.
procedure TfrmMtoCajaParam.AjustarColumnaNombres(Sender: TObject);
var
  i, j, iAncho, iDisponible: Integer;
  oCategoria: TJvCustomInspectorItem;
begin
  iAncho := JvInspector1.Divider;
  iDisponible := JvInspector1.ClientWidth - MulDiv(200, CurrentPPI, 96);
  Canvas.Font.Assign(JvInspectorDotNETPainter1.NameFont);
  for i := 0 to JvInspector1.Root.Count - 1 do
  begin
    oCategoria := JvInspector1.Root.Items[i];
    for j := 0 to oCategoria.Count - 1 do
      iAncho := Max(iAncho, Canvas.TextWidth(oCategoria.Items[j].DisplayName)
        + MulDiv(60, CurrentPPI, 96));
  end;
  if iDisponible > MulDiv(150, CurrentPPI, 96) then
    JvInspector1.Divider := Min(iAncho, iDisponible);
end;

procedure TfrmMtoCajaParam.FormKeyDown(Sender: TObject;
                                       var Key: Word;
                                       Shift: TShiftState);
var
  ControlActivo: TWinControl;
  EsBoton      : Boolean;
  EsInspector  : Boolean;
begin
  if (Key = VK_RETURN) and
     not cmbGrupoUsuario.DroppedDown and
     not cmbGrupoUsuario.Focused and not edtBusqueda.Focused and
     (not (ssCtrl in Shift)) and
     (not (ssAlt in Shift)) then
  begin
    ControlActivo := Screen.ActiveControl;
    EsBoton       := (ControlActivo <> nil) and
                     (ControlActivo is TcxButton);
    EsInspector   := (ControlActivo <> nil) and
                     ((ControlActivo = JvInspector1) or
                      JvInspector1.ContainsControl(ControlActivo));
    if (not EsBoton) and (not EsInspector) then
    begin
      Key := 0;
      if ActiveControl <> nil then
        SelectNext(ActiveControl, not (ssShift in Shift), True)
      else
        SelectNext(Self, True, True);
    end;
  end;
end;

procedure TfrmMtoCajaParam.FormDestroy(Sender: TObject);
begin
  Panel2.OnResize := nil;
  FParametrosEdicion := nil;
  FRepositorioPersistencia := nil;
  LimpiarMemoria;
  FreeAndNil(FBools);
  FreeAndNil(FInts);
  FreeAndNil(FStrs);
  FreeAndNil(FValoresOriginales);
  inherited;
end;

procedure TfrmMtoCajaParam.CapturarValoresOriginales;
var
  i, j: Integer;
  NodoPrincipal, ParamItem: TJvCustomInspectorItem;
  ValorExtraido: string;
begin
  FValoresOriginales.Clear;
  for i := 0 to JvInspector1.Root.Count - 1 do
  begin
    NodoPrincipal := JvInspector1.Root.Items[i];
    if NodoPrincipal is TJvInspectorCustomCategoryItem then
    begin
      for j := 0 to NodoPrincipal.Count - 1 do
      begin
        ParamItem := NodoPrincipal.Items[j];
        if ParamItem.Data <> nil then
        begin
          case ParamItem.Data.TypeInfo.Kind of
            tkEnumeration:
              if ParamItem.Data.AsOrdinal <> 0 then ValorExtraido :=
                'True' else ValorExtraido := 'False';
            tkInteger:
              ValorExtraido := IntToStr(ParamItem.Data.AsOrdinal);
            else
              ValorExtraido := CodigoParaCaja(ParamItem);
          end;
          FValoresOriginales.AddOrSetValue(ParamItem.Name, ValorExtraido);
        end;
      end;
    end;
  end;
end;

function TfrmMtoCajaParam.CloseQuery: Boolean;
begin
  Result := inherited CloseQuery;
  if Result and cmbGrupoUsuario.DroppedDown then
  begin
    cmbGrupoUsuario.DroppedDown := False;
    Result := False;
  end
  else if Result then
    Result := ConfirmarCambiosPendientes(SPreguntaGuardarAlCerrarCaja);
end;

function TfrmMtoCajaParam.ConfirmarCambiosPendientes(
  const APregunta: string): Boolean;
begin
  Result := True;
  if FCargaCorrecta and btnGuardar.Enabled then
  begin
    FNumeroInvalido := False;
    if HayCambiosPendientes and not FNumeroInvalido then
    begin
      case MessageDlg_fza(APregunta, mtConfirmation,
        [mbYes, mbNo, mbCancel], 0, mbCancel) of
        mrYes:
          begin
            btnGuardarClick(Self);
            Result := not HayCambiosPendientes;
          end;
        mrNo: Result := True;
      else
        Result := False;
      end;
    end;
    Result := Result and not FNumeroInvalido;
  end;
end;

procedure TfrmMtoCajaParam.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  inherited;
  Action := caFree;
end;

procedure TfrmMtoCajaParam.LimpiarMemoria;
var
  pB: PBoolean; pI: PInteger; pS: PString;
begin
  // Liberamos la memoria de los punteros que asignamos a JvInspector.
  // Es vital tiparlos (Dispose) para que los strings decremente su contador de
  // referencias.
  for pB in FBools do Dispose(pB);
  FBools.Clear;

  for pI in FInts do Dispose(pI);
  FInts.Clear;

  for pS in FStrs do Dispose(pS);
  FStrs.Clear;
end;

// ----------------------------------------------------------------------
// CONSTRUCCIÓN DINÁMICA DE LA INTERFAZ
// ----------------------------------------------------------------------

function TfrmMtoCajaParam.ObtenerCategoria(
  const AClave, ATexto: string): TJvInspectorCustomCategoryItem;
begin
  Result := ObtenerCategoriaInspector(JvInspector1, AClave, ATexto);
end;

function TfrmMtoCajaParam.ParametrosVisibles: TArray<TParamInfo>;
var
  Activacion: TActivacionTrazabilidad;
  Param: TParamInfo;
  bVisible: Boolean;
begin
  // F-LOTEC: los parámetros de lotes y series solo aparecen con su
  // interruptor de aplicación encendido. Al no estar en el inspector
  // tampoco se guardan, así que conservan su valor.
  Activacion := TActivacionTrazabilidad.Leer(ParametrosApp);
  Result := [];
  for Param in FParametrosEdicion.ListarDefiniciones do
  begin
    bVisible := Activacion.ParametroVisible(Param.Nombre);
    if SameText(Param.Categoria, 'Impresión') then
      bVisible := SameText(Param.Nombre, 'vgerImpresoraEsperaSegundos') or
        SameText(Param.Nombre, 'vgerDefPrinter') or
        SameText(Param.Nombre, cParametroMotorTicket) or
        SameText(Param.Nombre, cParametroGrupoEdicionTicket) or
        SameText(Param.Nombre, 'vgerImprimirLoteCaducidadTicket') or
        SameText(Param.Nombre, 'vgerImprimirCodBarrasTicket');
    if bVisible then
      Result := Result + [Param];
  end;
end;

procedure TfrmMtoCajaParam.ConstruirInspector;
var
  Parametros: TArray<TParamInfo>;
  Param: TParamInfo;
  CatItem: TJvInspectorCustomCategoryItem;
  ItemCombo: TJvCustomInspectorItem;
  DescripcionTraducida: string;
  pBool: PBoolean; pInt: PInteger; pStr: PString;
begin
  LimpiarMemoria;
  Parametros := ParametrosVisibles;
  // Orden canónico: traducir un rótulo no desplaza ni agrupa otras filas.
  TArray.Sort<TParamInfo>(Parametros, TComparer<TParamInfo>.Construct(
    function(const A, B: TParamInfo): Integer
    begin
      Result := CompareText(A.Categoria, B.Categoria);
      if Result = 0 then
        Result := CompareText(A.Descripcion, B.Descripcion);
      if Result = 0 then
        Result := CompareText(A.Nombre, B.Nombre);
    end));
  JvInspector1.BeginUpdate;
  try
    JvInspector1.Root.Clear;

    // La instantánea evita exponer el diccionario interno al editor.
    for Param in Parametros do
    begin
      CatItem := ObtenerCategoria(
        Param.Categoria,
        TraducirCategoriaParametro(
          'inMtoCajaParam',
          Param.Categoria));
      DescripcionTraducida :=
        TraducirDescripcionParametro(
          'inMtoCajaParam',
          Param);

      case Param.Tipo of
        tpBoolean:
          begin
            New(pBool);
            FBools.Add(pBool);
            pBool^ := SameText(Param.ValorPorDefecto,
                               'True') or (Param.ValorPorDefecto = '1');
            ItemCombo := TJvInspectorVarData.New(CatItem,
                                                 Param.Nombre,
                                                 TypeInfo(Boolean),
                                                 pBool);
            if ItemCombo is TJvInspectorBooleanItem then
              TJvInspectorBooleanItem(ItemCombo).ShowAsCheckBox := True;
            ItemCombo.DisplayName := DescripcionTraducida;
          end;
        tpInteger:
          begin
            New(pInt);
            FInts.Add(pInt);
            pInt^ := StrToIntDef(Param.ValorPorDefecto, 0);
            ItemCombo := TJvInspectorVarData.New(CatItem,
                                                 Param.Nombre,
                                                 TypeInfo(Integer),
                                                 pInt);
            ItemCombo.DisplayName := DescripcionTraducida;
            if SameText(Param.Nombre, 'vgerDiasCaducidadVale') then
              ItemCombo.DisplayName := SDiasVale;
          end;
        tpString:
          begin
            New(pStr);
            FStrs.Add(pStr);
            pStr^ := TextoParaCaja(Param.Nombre, Param.ValorPorDefecto);
            ItemCombo := TJvInspectorVarData.New(CatItem,
                                                 Param.Nombre,
                                                 TypeInfo(string),
                                                 pStr);
            ItemCombo.DisplayName := DescripcionTraducida;
            if SameText(Param.Nombre, 'vgerAmbitoCanjeVale') then
            begin
              ItemCombo.Flags := ItemCombo.Flags + [iifValueList];
              ItemCombo.DisplayName := SCanjeVales;
              ItemCombo.OnGetValueList := GetAmbitosCanjeValeList;
            end
            else if SameText(Param.Nombre, cParametroMotorTicket) then
            begin
              ItemCombo.Flags := ItemCombo.Flags + [iifValueList];
              ItemCombo.OnGetValueList := GetTipoImpresionList;
            end
            else if SameText(Param.Nombre, 'vgerDefPrinter') then
            begin
              ItemCombo.Flags := ItemCombo.Flags + [iifValueList,
                                                         iifAllowNonListValues];
              ItemCombo.OnGetValueList := GetImpresorasList;
            end
            else if SameText(Param.Nombre, 'vgerDefTarifa') then
            begin
              // También sirve de respaldo para venta mayor.
              ItemCombo.Flags := ItemCombo.Flags + [iifValueList] -
                [iifAllowNonListValues];
              ItemCombo.OnGetValueList := GetTarifasList;
            end
            else if SameText(Param.Nombre, cParametroGrupoEdicionTicket) then
            begin
              ItemCombo.Flags := ItemCombo.Flags + [iifValueList];
              ItemCombo.OnGetValueList := GetGruposEdicionTicketList;
            end;
          end;
      end;
    end;
  finally
    JvInspector1.EndUpdate;
  end;
end;

// ----------------------------------------------------------------------
// LAYOUT (geometría + divider del inspector)
// ----------------------------------------------------------------------

procedure TfrmMtoCajaParam.GuardarLayout;
var
  Layout: TLayoutSaver;
begin
  Layout := TLayoutSaver.Create(
    Self.Name, PerfilesEscritura, SolicitudPermisoLayout);
  try
    Layout.GuardarGeometria(Self);
    Layout.GuardarDividerInspector('Divider', JvInspector1);
    if Layout.PreguntarYGrabar(
         SDescripcionPersonalizacionParametrosCaja) then
      ShowMessage_fza(SInfoLayoutCajaGuardado);
  finally
    FreeAndNil(Layout);
  end;
end;

procedure TfrmMtoCajaParam.RestaurarLayout;
var
  Layout: TLayoutLoader;
begin
  Layout := TLayoutLoader.Create(
    Self.Name, ContextoSesion, PerfilesLectura);
  try
    if Layout.Disponible then
    begin
      Layout.RestaurarGeometria(Self);
      Layout.RestaurarDividerInspector('Divider', JvInspector1);
    end;
  finally
    FreeAndNil(Layout);
  end;
end;

procedure TfrmMtoCajaParam.actGuardarLayoutExecute(Sender: TObject);
begin
  GuardarLayout;
end;

// ----------------------------------------------------------------------
// CARGA Y GUARDADO (LÓGICA GENÉRICA)
// ----------------------------------------------------------------------

function TfrmMtoCajaParam.UsuarioPuedeEditarParametro(
  const ANombre: string): Boolean;
begin
  Result := SameText(IdentidadSesion.GrupoRaiz, 'S') or
    MatchText(ANombre, ['vgerShowCajaSelection', 'vgerStockTodosColores',
      'vgerBusqArtStockOnly', 'vgerBusqArtTarifaOnly',
      'vgerMoverLineaIdentif', 'vgerShowEmpleadoLinea',
      'vgerAgruparUnidadesIguales', 'vgerDefPrinter',
      cParametroEsperaDeteccionImpresora, 'vgerAvisoStockWarning',
      'vgerAvisoHuecosNumeracion', 'vgerImprimirCodBarrasTicket']);
end;

procedure TfrmMtoCajaParam.ResetearADefectos;
var
  Parametros: TArray<TParamInfo>;
  Param: TParamInfo;
  ItemData: TJvCustomInspectorItem;
begin
  // Fuerza a los controles visuales a mostrar el valor por defecto antes de
  // cargar de DB
  Parametros := FParametrosEdicion.ListarDefiniciones;
  for Param in Parametros do
  begin
    ItemData := BuscarItemPorNombre(JvInspector1.Root, Param.Nombre);
    if ItemData <> nil then
    begin
      ItemData.ReadOnly := not UsuarioPuedeEditarParametro(Param.Nombre);
      MostrarOrigen(ItemData, '', '');
      ItemData.DisplayValue :=
        TextoParaCaja(Param.Nombre, Param.ValorPorDefecto);
    end;
  end;
end;

procedure TfrmMtoCajaParam.CargarParametros(Grid: TJvInspector;
                                            const pUsuario,
                                            pGrupo: string);
var
  Valores, Grupo: TValoresPerfilAppParam;
  ValorPerfil: TValorPerfilAppParam;
  SubKey, ValorStr, sTipo, sImpresora, sFormato, sMotor: string;
  ItemData: TJvCustomInspectorItem;
begin
  FCargaCorrecta := False;
  Valores := FRepositorioPersistencia.CargarValores(
    pUsuario,
    pGrupo,
    'frmMtoCajaParam');
  Grupo := nil;
  if (pUsuario <> '') and
     not FAmbitos[cmbGrupoUsuario.ItemIndex].EsAdministrador then
    Grupo := FRepositorioPersistencia.CargarValores('', pGrupo,
      'frmMtoCajaParam');
  sTipo := '';
  sImpresora := '';
  sFormato := '';
  sMotor := '';
  Grid.BeginUpdate;
  try
    // SaveValues vuelve a abrir el editor con el valor del ámbito anterior.
    if Assigned(Grid.Selected) and Grid.Selected.Editing then
      Grid.Selected.DoneEdit(True);
    ResetearADefectos;
    for ValorPerfil in Valores do
    begin
      SubKey := ValorPerfil.Subclave;
      ValorStr := ValorPerfil.Valor;
      if SameText(SubKey, 'vgerTipoImpresion') then
        sTipo := ValorStr
      else if SameText(SubKey, 'vgerDefPrinter') then
        sImpresora := ValorStr
      else if SameText(SubKey, cParametroFormatoTicket) then
        sFormato := ValorStr
      else if SameText(SubKey, cParametroMotorTicket) then
        sMotor := ValorStr;
      ItemData := BuscarItemPorNombre(Grid.Root, SubKey);
      if (ItemData <> nil) and (ItemData.Data <> nil) then
      begin
        try
          if (ValorStr = '') and
             (ItemData.Data.TypeInfo.Kind in [tkInteger, tkFloat]) then
            ValorStr := '0';
          ItemData.DisplayValue := TextoParaCaja(SubKey, ValorStr);
          MostrarOrigen(ItemData, ValorPerfil.Origen, AmbitoSeleccionado);
        except
          // El resto de parametros del perfil se sigue aplicando.
          on E: Exception do
            RegistroLog.RegistrarAviso(
              'CajaParam: no se pudo aplicar el parametro "' +
              SubKey + '": ' + E.Message);
        end;
      end;
    end;
    // Aplicar antes de capturar los originales. Guardar otro ajuste no
    // debe sobrescribir el valor personal que el grupo deja sin efecto.
    lblPrioridad.Caption := FPrioridadNormal;
    for ValorPerfil in Grupo do
      if EsLimiteGrupoCaja(ValorPerfil.Subclave, ValorPerfil.Valor) then
      begin
        ItemData := BuscarItemPorNombre(Grid.Root, ValorPerfil.Subclave);
        if Assigned(ItemData) then
        begin
          ItemData.DisplayValue := ValorPerfil.Valor;
          ItemData.ReadOnly := True;
          MostrarOrigen(ItemData, ValorPerfil.Origen, pUsuario);
          lblPrioridad.Caption := SPrioridadLimitesCaja;
        end;
      end;
    if sMotor = '' then
    begin
      ItemData := BuscarItemPorNombre(Grid.Root, cParametroMotorTicket);
      if Assigned(ItemData) then
        ItemData.DisplayValue := TextoParaCaja(cParametroMotorTicket,
          MotorTicketHeredado(sTipo, sImpresora, sFormato));
    end;
  finally
    Grid.EndUpdate;
  end;
  CapturarValoresOriginales;
  Grid.RefreshValues;
  FCargaCorrecta := True;
end;

procedure TfrmMtoCajaParam.btnGuardarClick(Sender: TObject);
var
  ValoresGuardar: TValoresPerfilAppParam;
  ValorGuardado: TValorPerfilAppParam;
  sUsuarioGrupo: string;
  i, j: Integer;
  NodoPrincipal, ParamItem: TJvCustomInspectorItem;
  ValorAGuardar, sError: string;
  GuardadosCount: Integer;
  CambioReal, CambioDias, CaducidadActiva: Boolean;
begin
  if not PuedeAbrirParametrosCaja(Permisos) then
    ShowMessage_fza(SErrorPermisoParametrosCaja)
  else if not FCargaCorrecta then
    ShowMessage_fza(Format(SErrorGuardarParametrosSinCarga,
      [cmbGrupoUsuario.Text]))
  else if (cmbGrupoUsuario.ItemIndex >= 0) and btnGuardar.Enabled then
  begin
    FNumeroInvalido := False;
    JvInspector1.SaveValues;
    if FNumeroInvalido then
      Abort;
    sUsuarioGrupo := AmbitoSeleccionado;
    GuardadosCount := 0;
    CambioDias := False;
    CaducidadActiva := False;
    SetLength(ValoresGuardar, 0);
    for i := 0 to JvInspector1.Root.Count - 1 do
    begin
      NodoPrincipal := JvInspector1.Root.Items[i];
      if NodoPrincipal is TJvInspectorCustomCategoryItem then
      begin
        for j := 0 to NodoPrincipal.Count - 1 do
        begin
          ParamItem := NodoPrincipal.Items[j];
          if ParamItem.Data <> nil then
          begin
            case ParamItem.Data.TypeInfo.Kind of
              tkEnumeration:
                if ParamItem.Data.AsOrdinal <> 0 then ValorAGuardar :=
                  'True' else ValorAGuardar := 'False';
              tkInteger:
                ValorAGuardar := IntToStr(ParamItem.Data.AsOrdinal);
              else
                ValorAGuardar := CodigoParaCaja(ParamItem);
            end;
          end
          else
            ValorAGuardar := '';
          CambioReal := True;
          if FValoresOriginales.ContainsKey(ParamItem.Name) then
            CambioReal := not SameText(
              FValoresOriginales[ParamItem.Name], ValorAGuardar);
          if SameText(ParamItem.Name, 'vgerCaducidadDefVale') then
            CaducidadActiva := SameText(ValorAGuardar, 'True');
          if CambioReal then
          begin
            if ParamItem.ReadOnly or
               not UsuarioPuedeEditarParametro(ParamItem.Name) then
            begin
              ShowMessage_fza(SAvisoParametroSoloAdministrador);
              Abort;
            end;
            sError := ErrorLongitudParametroPerfil(
              NombreSinOrigen(ParamItem.DisplayName), ValorAGuardar);
            if sError = '' then
              sError := ErrorTextoParametroCaja(ParamItem.Name,
                ValorAGuardar, FRepositorioPersistencia);
            if sError <> '' then
            begin
              ShowMessage_fza(sError);
              Abort;
            end;
            if SameText(ParamItem.Name, 'vgerDiasCaducidadVale') then
              CambioDias := True;
            if Assigned(ParamItem.Data) and
              (ParamItem.Data.TypeInfo.Kind = tkInteger) then
            begin
              sError := ErrorNumeroCaja(ParamItem.Name,
                ParamItem.DisplayName, ValorAGuardar);
              if sError <> '' then
              begin
                ShowMessage_fza(sError);
                Abort;
              end;
            end;
            SetLength(ValoresGuardar, Length(ValoresGuardar) + 1);
            ValoresGuardar[High(ValoresGuardar)].Subclave :=
              ParamItem.Name;
            ValoresGuardar[High(ValoresGuardar)].Valor :=
              ValorAGuardar;
            Inc(GuardadosCount);
          end;
        end;
      end;
    end;
    if Length(ValoresGuardar) > 0 then
    begin
      FRepositorioPersistencia.GuardarValores(
        sUsuarioGrupo,
        'frmMtoCajaParam',
        ValoresGuardar);
      for ValorGuardado in ValoresGuardar do
      begin
        MostrarOrigen(BuscarItemPorNombre(JvInspector1.Root,
          ValorGuardado.Subclave), sUsuarioGrupo, sUsuarioGrupo);
        FValoresOriginales.AddOrSetValue(
          ValorGuardado.Subclave,
          ValorGuardado.Valor);
      end;
    end;
    if CambioDias and not CaducidadActiva then
      ShowMessage_fza(SCaducidadInactiva);
    if GuardadosCount > 0 then
    begin
      if GuardadosCount = 1 then
        ShowMessage_fza(Format(SInfoParametroGuardado, [sUsuarioGrupo]))
      else
        ShowMessage_fza(Format(SInfoParametrosCajaGuardados,
                           [GuardadosCount, sUsuarioGrupo]));
      if (sUsuarioGrupo = IdentidadSesion.Usuario) or
         (sUsuarioGrupo = IdentidadSesion.Grupo) or
         (sUsuarioGrupo = oAll) then
        FParametrosEdicion.Recargar(
          IdentidadSesion.Usuario,
          IdentidadSesion.Grupo
        );
    end
    else
    begin
      ShowMessage_fza(SInfoParametrosCajaSinCambios);
    end;
  end;
end;

function TfrmMtoCajaParam.AmbitoSeleccionado: string;
begin
  Result := '';
  if (cmbGrupoUsuario.ItemIndex >= 0) and
     (cmbGrupoUsuario.ItemIndex < Length(FAmbitos)) then
    Result := FAmbitos[cmbGrupoUsuario.ItemIndex].Nombre;
end;

procedure TfrmMtoCajaParam.FormShow(Sender: TObject);
var
  Opciones: TAmbitosAppParam;
begin
  AplicarTemaCabeceraParametros(Panel1);
  FPrioridadNormal := lblPrioridad.Caption;
  ConstruirInspector;
  Opciones := nil;
  if IdentidadSesion.GrupoRaiz = 'S' then
    Opciones := FRepositorioPersistencia.ListarAmbitos;
  FAmbitos := PrepararAmbitos(cmbGrupoUsuario.Properties.Items,
    IdentidadSesion.Usuario, IdentidadSesion.Grupo, oAll, Opciones);
  btnChangeId.Visible := False;
  FAmbitos[0].EsAdministrador := SameText(IdentidadSesion.GrupoRaiz, 'S');
  cmbGrupoUsuario.Visible := True;
  FIndiceAmbito := -1;
  SeleccionarAmbitoSinEvento(0);
  cmbGrupoUsuarioPropertiesChange(cmbGrupoUsuario);
  RestaurarLayout;
  EncajarFormularioAreaTrabajo(Self);
  Panel2.OnResize := AjustarColumnaNombres;
  AjustarColumnaNombres(Self);
  if edtBusqueda.CanFocus then
    edtBusqueda.SetFocus;
end;

procedure TfrmMtoCajaParam.GetImpresorasList(
  Sender: TJvCustomInspectorItem; Strings: TStrings);
var
  i: Integer;
begin
  Strings.Clear;
  Strings.Add('');  // opción vacía: "sin impresora asignada"
  Strings.Add(cMotorTicketDebug);
  for i := 0 to Printer.Printers.Count - 1 do
    Strings.Add(Printer.Printers[i]);
end;

procedure TfrmMtoCajaParam.GetTipoImpresionList(Sender: TJvCustomInspectorItem;
                                                Strings: TStrings);
begin
  Strings.Clear;
  Strings.Add(SMotorVistaPrevia);
  Strings.Add(cMotorTicketEscPos);
  Strings.Add(cMotorTicketFastReports);
end;

procedure TfrmMtoCajaParam.GetAmbitosCanjeValeList(
  Sender: TJvCustomInspectorItem; Strings: TStrings);
begin
  Strings.Clear;
  Strings.Add(SCanjeEmpresa);
  Strings.Add(SCanjeAlmacen);
  Strings.Add(SCanjeCaja);
  Strings.Add(SCanjeGrupo);
end;

procedure TfrmMtoCajaParam.GetGruposEdicionTicketList(
  Sender: TJvCustomInspectorItem; Strings: TStrings);
var
  oCatalogo: TProfileDicc;
  sGrupo: string;
begin
  Strings.Clear;
  Strings.Add(cGrupoEdicionTicketActual);
  oCatalogo := nil;
  try
    if PerfilesLectura.CargarPerfilFormulario(cPerfilGruposTicket, '', '',
      oCatalogo) and Assigned(oCatalogo) then
      for sGrupo in oCatalogo.Keys do
        if not SameText(sGrupo, cGrupoEdicionTicketActual) then
          Strings.Add(sGrupo);
  finally
    oCatalogo.Free;
  end;
end;

procedure TfrmMtoCajaParam.GetTarifasList(Sender: TJvCustomInspectorItem;
                                          Strings: TStrings);
var
  Tarifas: TCadenasAppParam;
  Tarifa: string;
begin
  Strings.Clear;
  Tarifas := FRepositorioPersistencia.ListarTarifas(True);
  for Tarifa in Tarifas do
  begin
    Strings.Add(Tarifa);
  end;
end;

function TfrmMtoCajaParam.BuscarItemPorNombre(ItemPadre: TJvCustomInspectorItem;
                                              const Nombre: string
): TJvCustomInspectorItem;
var
  i: Integer; Encontrado: TJvCustomInspectorItem;
begin
  Result := nil;
  for i := 0 to ItemPadre.Count - 1 do
  begin
    if Result = nil then
    begin
      if SameText(ItemPadre.Items[i].Name, Nombre) then
        Result := ItemPadre.Items[i]
      else if ItemPadre.Items[i] is TJvInspectorCustomCategoryItem then
      begin
        Encontrado := BuscarItemPorNombre(ItemPadre.Items[i], Nombre);
        if Encontrado <> nil then
          Result := Encontrado;
      end;
    end;
  end;
end;

procedure TfrmMtoCajaParam.VolverAHeredar(Sender: TObject);
var
  Clave, Ambito, Descripcion: string;
begin
  if FCargaCorrecta and btnGuardar.Enabled and
     PuedeAbrirParametrosCaja(Permisos) and PuedeHeredar(JvInspector1) then
  begin
    Clave := JvInspector1.Selected.Name;
    Ambito := AmbitoSeleccionado;
    Descripcion := NombreSinOrigen(JvInspector1.Selected.DisplayName);
    if (Ambito <> '') and UsuarioPuedeEditarParametro(Clave) and
       (MessageDlg_fza(Format(SPreguntaHeredarParametro,
         [Descripcion, Ambito]), mtConfirmation, [mbYes, mbNo],
         0, mbNo) = mrYes) and
       ConfirmarCambiosPendientes(SPreguntaOtrosCambios) then
    begin
      PerfilesEscritura.EliminarPerfil(Ambito, 'frmMtoCajaParam', Clave);
      FParametrosEdicion.Recargar(
        IdentidadSesion.Usuario, IdentidadSesion.Grupo);
      CargarAmbito;
    end;
  end;
end;

procedure TfrmMtoCajaParam.SeleccionarAmbitoSinEvento(AIndice: Integer);
begin
  cmbGrupoUsuario.Properties.OnChange := nil;
  try
    cmbGrupoUsuario.ItemIndex := AIndice;
  finally
    cmbGrupoUsuario.Properties.OnChange := cmbGrupoUsuarioPropertiesChange;
  end;
end;

procedure TfrmMtoCajaParam.cmbGrupoUsuarioPropertiesChange(Sender: TObject);
var
  iNuevo: Integer;
  bCargar: Boolean;
begin
  iNuevo := cmbGrupoUsuario.ItemIndex;
  if (iNuevo >= 0) and (iNuevo < Length(FAmbitos)) and
     (iNuevo <> FIndiceAmbito) then
  begin
    bCargar := True;
    if FIndiceAmbito >= 0 then
    begin
      // Guardar siempre contra el ámbito que se estaba editando.
      SeleccionarAmbitoSinEvento(FIndiceAmbito);
      bCargar := ConfirmarCambiosPendientes(Format(
        SPreguntaGuardarAlCambiarAmbito, [AmbitoSeleccionado]));
    end;
    if bCargar then
    begin
      SeleccionarAmbitoSinEvento(iNuevo);
      FIndiceAmbito := iNuevo;
      CargarAmbito;
    end;
  end;
end;

procedure TfrmMtoCajaParam.CargarAmbito;
var
  sUsuario, sGrupo: string;
  bSoloLectura: Boolean;
begin
  if (cmbGrupoUsuario.ItemIndex >= 0) and
     (cmbGrupoUsuario.ItemIndex < Length(FAmbitos)) then
  begin
    sUsuario := '';
    if FAmbitos[cmbGrupoUsuario.ItemIndex].EsUsuario then
      sUsuario := AmbitoSeleccionado;
    sGrupo := FAmbitos[cmbGrupoUsuario.ItemIndex].Grupo;
    try
      CargarParametros(JvInspector1, sUsuario, sGrupo);
    except
      on E: Exception do
      begin
        RegistroLog.RegistrarError(
          'CajaParam: no se pudieron cargar los parámetros de "' +
          cmbGrupoUsuario.Text + '": ' + E.Message);
        ShowMessage_fza(Format(SErrorCargarParametrosAmbito,
          [cmbGrupoUsuario.Text, E.Message]));
      end;
    end;
    // Un usuario normal edita lo suyo y lo de su grupo; los parametros de
    // 'Todos' (y cualquier otro sujeto) solo los ve en modo lectura. Los
    // administradores editan todo.
    bSoloLectura := not FCargaCorrecta or
                   ((IdentidadSesion.GrupoRaiz <> 'S') and
                    (not SameText(AmbitoSeleccionado,
                                  IdentidadSesion.Usuario)) and
                    (not SameText(AmbitoSeleccionado,
                                  IdentidadSesion.Grupo)));
    JvInspector1.ReadOnly := bSoloLectura;
    btnGuardar.Enabled    := not bSoloLectura;
    actGuardar.Enabled    := not bSoloLectura;
    if not FCargaCorrecta then
      lblEstadoAmbito.Caption := SAvisoParametrosCajaAmbitoSinCargar
    else if bSoloLectura then
      lblEstadoAmbito.Caption := SAvisoParametrosCajaAmbitoSoloLectura
    else
      lblEstadoAmbito.Caption := '';
    lblEstadoAmbito.Visible := bSoloLectura;
    FiltrarVerticalGrid(JvInspector1, edtBusqueda.Text);
  end;
end;

procedure TfrmMtoCajaParam.actGuardarExecute(Sender: TObject);
begin
  inherited;
  btnGuardarClick(Sender);
  Close;
end;

procedure TfrmMtoCajaParam.actSalirExecute(Sender: TObject);
begin
  inherited;
  if cmbGrupoUsuario.DroppedDown then
    cmbGrupoUsuario.DroppedDown := False
  else
    Close;
end;

function TfrmMtoCajaParam.HayCambiosPendientes: Boolean;
var
  i, j: Integer;
  NodoPrincipal, ParamItem: TJvCustomInspectorItem;
  ValorActual: string;
begin
  // Recorremos los items igual que en btnGuardarClick comparando contra los
  // valores capturados al cargar; basta un cambio para devolver True
  Result := False;
  if FValoresOriginales <> nil then
  begin
    JvInspector1.SaveValues;
    for i := 0 to JvInspector1.Root.Count - 1 do
    begin
      if not Result then
      begin
        NodoPrincipal := JvInspector1.Root.Items[i];
        if NodoPrincipal is TJvInspectorCustomCategoryItem then
        begin
          for j := 0 to NodoPrincipal.Count - 1 do
          begin
            if not Result then
            begin
              ParamItem := NodoPrincipal.Items[j];
              if ParamItem.Data <> nil then
              begin
                case ParamItem.Data.TypeInfo.Kind of
                  tkEnumeration:
                    if ParamItem.Data.AsOrdinal <> 0 then
                      ValorActual := 'True'
                    else
                      ValorActual := 'False';
                  tkInteger:
                    ValorActual := IntToStr(ParamItem.Data.AsOrdinal);
                else
                  ValorActual := CodigoParaCaja(ParamItem);
                end;
              end
              else
                ValorActual := '';
              if FValoresOriginales.ContainsKey(ParamItem.Name) then
                Result := not SameText(
                  FValoresOriginales[ParamItem.Name], ValorActual)
              else
                Result := ValorActual <> '';
            end;
          end;
        end;
      end;
    end;
  end;
end;

procedure TfrmMtoCajaParam.btnChangeIdClick(Sender: TObject);
begin
  cmbGrupoUsuario.DroppedDown := True;
end;

procedure TfrmMtoCajaParam.FiltrarVerticalGrid(Grid: TJvInspector;
  Texto: string);
begin
  FiltrarInspector(Grid, Texto, False, True);
  if Grid.VisibleCount > 0 then
    Grid.TopIndex := 0;
end;

procedure TfrmMtoCajaParam.edtBusquedaChange(Sender: TObject);
begin
  FiltrarVerticalGrid(JvInspector1, edtBusqueda.Text);
end;

procedure TfrmMtoCajaParam.cxButtonEdit1PropertiesButtonClick(Sender: TObject;
  AButtonIndex: Integer);
begin
  FiltrarVerticalGrid(JvInspector1, edtBusqueda.Text);
  if (Trim(edtBusqueda.Text) <> '') and (JvInspector1.VisibleCount = 0) then
    ShowMessage_fza(Format('No se han encontrado parámetros para «%s».',
      [Trim(edtBusqueda.Text)]));
end;

procedure TfrmMtoCajaParam.edtBusquedaKeyDown(Sender: TObject;
                                              var Key: Word;
                                              Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    Key := 0;
    cxButtonEdit1PropertiesButtonClick(Sender, 0);
  end;
end;

end.
