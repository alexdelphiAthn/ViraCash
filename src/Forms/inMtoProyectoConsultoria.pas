{ Proyectos TMS editables. Los ejemplos residen en la plantilla. }
unit inMtoProyectoConsultoria;

interface

uses
  System.Classes, System.Variants, Data.DB, Winapi.Messages,
  Vcl.Controls, Vcl.Forms, IDEMain,
  UniDataPaginasExtension;

function PlantillaPromocionAsistente: string;
function EditarConsultoriaTMS(AOwner: TComponent;
  Repo: TRepositorioPaginas): Boolean;
function MontarConsultoriaTMS(Contenedor: TWinControl; Repo: TRepositorioPaginas;
  const P: TPaginaExtension; EnFicha: Boolean; const Clave: Variant;
  Parametros: TStrings): TComponent;
// Crea dentro de Contenedor el formulario Ficha diseñado en el proyecto.
// Devuelve la sesión que lo mantiene vivo, o nil si el proyecto no trae
// ese formulario.
function MontarFichaTMS(Contenedor: TWinControl; Repo: TRepositorioPaginas;
  const P: TPaginaExtension; ADatos: TDataSet;
  out Ficha: TCustomForm; AMostrar: Boolean = True;
  AOrigenDepuracion: TIDEEngine = nil): TComponent;
procedure MontarPantallaTMS(Contenedor: TWinControl;
  Repo: TRepositorioPaginas; const P: TPaginaExtension; ADatos: TDataSet;
  AOrigenDepuracion: TIDEEngine = nil);
function AtajoAccionFicha(ASesion: TComponent; var AMensaje: TWMKey): Boolean;
function AltoControlesFicha(AFicha: TWinControl): Integer;
procedure ValidarAtajoPublicacion(const APagina: TPaginaExtension;
  ARepo: TRepositorioPaginas);

implementation

uses
  inLibColeccionesScripter,
  Winapi.Windows, System.SysUtils, System.JSON, System.Rtti,
  System.TypInfo,
  System.Generics.Collections,
  System.UITypes, System.Math, System.Actions, Vcl.Menus, Vcl.ExtCtrls,
  Vcl.Dialogs, Vcl.ActnList, Vcl.AppEvnts, Vcl.ComCtrls,
  cxButtons, cxDropDownEdit, cxEdit, cxGridDBTableView, cxLabel,
  cxListBox,
  fIDEEditor, atScript, atScripter, atPascal,
  inMtoConsultoriaLlamadas, inMtoDisenadorPaginas, inMtoPaginaExtension,
  inMtoFrmBase, inLibMensajesVcl, inLibIdiomaConsultoria, inLibMsgCaja,
  inLibTextosProyecto, inMtoIdiomasProyecto, inLibFichaConsultoria,
  inLibLiteralesProyecto,
  inMtoConsultoriaMto, inLibErroresBBDD,
  FormDesigner, inLibDisenoPantallaConsultoria, inLibPromocionConsultoria,
  inMtoModalArticulosPromocion, inMtoModalAsistentePromocion,
  inLibAyudaConsultoria,
  inMtoEditorColumnasConsultoria, inLibEditorCodigoConsultoria,
  inLibMenusScripter, inLibEnlacesConsultoria, inLibFotos, inMtoGen;

{$R 'Consultoria\Plantilla\Plantilla.res'}

type
  TAccesoFichaConsultoria = class(TCustomForm);

  TAccionFicha = record
    Accion: TAction;
    Ejecutar: TNotifyEvent;
    Atajo: TShortCut;
  end;

  {$M+}
  TConfiguracionPagina = class
  public
    Campos: TStrings;
    Referencias: TArray<TReferenciaPagina>;
  published
    function TieneCampo(const Nombre: string): Boolean;
    procedure Selector(const Campo, Etiqueta, Origen, Clave, Texto,
      Filtro, Valor: string);
  end;

  TConsultoriaTMS = class(TComponent)
  private
    FRepo: TRepositorioPaginas;
    FPagina: TPaginaExtension;
    FProyecto: TProyectoScripter;
    FVentanaEditor: TIDEEditorForm;
    FVentanaDepuracion: TIDEEditorForm;
    FVentanasBloqueadas: TTaskWindowList;
    FVentanaAnterior: HWND;
    FDepuracionVisible: Boolean;
    FEliminarOriginal, FAlCambiarArchivo: TNotifyEvent;
    FAlConsultarCierre: TCloseQueryEvent;
    FRespuestasCierre: TDictionary<TIDEProjectFile, TIDEConfirmSaveType>;
    FContenedor: TWinControl;
    FFormulario: TCustomForm;
    FPropietario: TComponent;
    FParametros: TStrings;
    FOriginales, FUnidadesFoto, FPrevias: TArray<string>;
    FClave: Variant;
    FEnFicha, FEditor, FCambioPublicado, FRegenerar: Boolean;
    FProyectoEliminado: Boolean;
    FMostrarDatosAlAbrir: Boolean;
    FUltimoGuardado, FGrupo: string;
    // Unidades del proyecto la última vez que se recogió el código.
    FUnidades: string;
    FElementos: TArray<TPaginaExtension>;
    FIndice, FVersionProyecto: Integer;
    FDatosAcciones: TDataSet;
    FRegistro: TRegistroExtension;
    FAcciones: TArray<TAccionFicha>;
    FEnAccion: Boolean;
    FModoPestanasCompleto: Boolean;
    procedure PrepararAcciones(AFicha: TCustomForm);
    procedure EjecutarAccion(Sender: TObject);
    function EjecutarAtajo(AAtajo: TShortCut): Boolean;
    procedure RegistrarRegistro(AMotor: TProyectoScripter);
    procedure Elementos(Sender: TObject);
    procedure IdiomasProyecto(Sender: TObject);
    procedure NuevoElemento(Sender: TObject);
    procedure GenerarCampos(Sender: TObject);
    procedure DisenarPantalla(Sender: TObject);
    procedure ProgramarPromocion(Sender: TObject);
    procedure AyudaProgramacion(Sender: TObject);
    procedure AyudaEnlaces(Sender: TObject);
    procedure AsignarArticulosPromocion(Sender: TObject);
    procedure ActualizarDisenoPantalla(AOrdenLista: Boolean);
    procedure AbrirUnidadPantalla;
    procedure AbrirFichaDisenada(Sender: TObject);
    procedure ActualizarPestanasMantenimiento;
    procedure CambiarArchivo(Sender: TObject);
    procedure ActivarEntrada(Proyecto: TProyectoScripter; const P: TPaginaExtension);
    procedure GuardarConjunto;
    procedure ConsultarCierreEditor(Sender: TObject; var PuedeCerrar: Boolean);
    function PreguntarGuardado(const Nombre: string): TIDEConfirmSaveType;
    procedure ConfirmarGuardado(Sender: TObject; Tipo: TIDEFileType;
      Nombre: string; Archivo: TIDEProjectFile;
      var Accion: TIDEConfirmSaveType; var Atendido: Boolean);
    function EstadoEdicion: string;
    function UnidadesProyecto: string;
    function HayCambiosSinGuardar: Boolean;
    procedure CrearMenu(Sender: TObject);
    procedure MostrarDatosIniciales(Sender: TObject);
    procedure NuevoFormulario(Sender: TObject);
    procedure CamposDeRejilla(AVista: TcxGridDBTableView; ACampos: TStrings);
    procedure EjecutarProyecto(Sender: TObject);
    procedure EjecutarPaso(Sender: TObject);
    procedure MostrarVistaPrevia;
    procedure PrepararDepuracion(AOrigen: TIDEEngine);
    procedure PausaVistaPrevia(Sender: TObject);
    procedure OrdenDepuracion(Sender: TObject);
    procedure CerrarDepuracion(Sender: TObject; var APuedeCerrar: Boolean);
    procedure CambioEjecucionDepuracion(Sender: TObject);
    procedure OcultarDepuracion;
    procedure EliminarDelDiseno(Sender: TObject);
    function QuitarAccionSeleccionada: Boolean;
    procedure TeclaEliminarDelDiseno(var AMensaje: TMsg;
      var ATratado: Boolean);
    procedure ActualizarTitulo;
    function NombresElementos(AExcepto: Integer): TArray<string>;
    function ConfigurarElemento: Boolean;
    procedure Datos(Sender: TObject);
    procedure Guardar(Sender: TObject);
    procedure CambiarEstado(Sender: TObject);
    procedure EliminarPublicacion(Sender: TObject);
    procedure RecogerCodigo;
    procedure ValidarProyecto(var P: TPaginaExtension);
    procedure AbrirMotor(Editar: Boolean);
  public
    destructor Destroy; override;
  published
    function ClaveMaestra: string;
    function TextoMaestro(const ACampo: string): string;
    function CargarFotos: Integer;
    function FotoOriginal(AIndice: Integer): string;
    function UnidadFoto(AIndice: Integer): string;
    function MiniaturaFoto(AIndice: Integer): string;
    function ProveedorPrincipal: string;
    procedure Mostrar(Ventana: TObject);
    procedure Lista(Contenedor, Ficha: TObject);
    procedure HistorialLlamadas(Contenedor: TObject);
    procedure AbrirMantenimiento(const ADestino, AClave: string);
  end;
  {$M-}

  TEditorListaAcciones = class(TIDEComponentEditor)
  protected
    procedure ExecuteVerb(Index: Integer); override;
    function GetVerb(Index: Integer): string; override;
    function GetVerbCount: Integer; override;
  end;

  TEditorAccionConsultoria = class(TIDEComponentEditor)
  protected
    procedure ExecuteVerb(Index: Integer); override;
    function GetVerb(Index: Integer): string; override;
    function GetVerbCount: Integer; override;
  end;

  TEditorAccionIrMantenimiento = class(TEditorAccionConsultoria)
  protected
    procedure Edit; override;
    procedure ExecuteVerb(Index: Integer); override;
    function GetVerb(Index: Integer): string; override;
    function GetVerbCount: Integer; override;
  public
    function HasEditor: Boolean; override;
  end;

function TEditorListaAcciones.GetVerb(Index: Integer): string;
begin
  if Index = 0 then
    Result := TextoConsultoria('Añadir acción de script')
  else
    Result := TextoConsultoria('Añadir acción para ir a mantenimiento');
end;

function TEditorListaAcciones.GetVerbCount: Integer;
begin
  Result := 2;
end;

procedure TEditorListaAcciones.ExecuteVerb(Index: Integer);
var
  oLista: TActionList;
  oDisenador: TAdvCustomFormDesigner;
  oComponente: TComponent;
begin
  oLista := GetComponent as TActionList;
  oDisenador := GetDesigner;
  if Index = 0 then
    oDisenador.PlaceComponentClass(TAction)
  else
    oDisenador.PlaceComponentClass(TAccionIrMantenimiento);
  oDisenador.AutoPlaceComponent;
  oComponente := oDisenador.Component;
  if oComponente is TAction then
  begin
    TAction(oComponente).ActionList := oLista;
    if (oDisenador is TIDEFormDesigner) and
       Assigned(TIDEFormDesigner(oDisenador).CurrentEngine) then
      TIDEFormDesigner(oDisenador).CurrentEngine.NotifyDesignerChange(
        'ActionList');
  end;
end;

function TEditorAccionIrMantenimiento.HasEditor: Boolean;
begin
  Result := True;
end;

procedure QuitarAccionDisenada(ADisenador: TIDEFormDesigner;
  AAccion: TAction);
begin
  // Desvincula el inspector antes de liberar el componente seleccionado.
  ADisenador.UnselectAll;
  AAccion.Free;
  ADisenador.Update;
  if Assigned(ADisenador.CurrentEngine) then
    ADisenador.CurrentEngine.NotifyDesignerChange('Delete');
end;

procedure TEditorAccionConsultoria.ExecuteVerb(Index: Integer);
begin
  QuitarAccionDisenada(GetDesigner as TIDEFormDesigner,
    GetComponent as TAction);
end;

function TEditorAccionConsultoria.GetVerb(Index: Integer): string;
begin
  Result := TextoConsultoria('Quitar acción');
end;

function TEditorAccionConsultoria.GetVerbCount: Integer;
begin
  Result := 1;
end;

procedure TEditorAccionIrMantenimiento.ExecuteVerb(Index: Integer);
begin
  if Index = 0 then
    Edit
  else
    inherited ExecuteVerb(Index - 1);
end;

function TEditorAccionIrMantenimiento.GetVerb(Index: Integer): string;
begin
  if Index = 0 then
    Result := TextoConsultoria('Ir a mantenimiento')
  else
    Result := inherited GetVerb(Index - 1);
end;

function TEditorAccionIrMantenimiento.GetVerbCount: Integer;
begin
  Result := 2;
end;

procedure TEditorAccionIrMantenimiento.Edit;
var
  oSesion: TConsultoriaTMS;
  oAccion: TAccionIrMantenimiento;
  oMotor: TIDEEngine;
  oVentana: TfrmBase;
  oDestinos, oCampos, oSeries: TcxComboBox;
  oBoton: TcxButton;
  oClaves: TStringList;
  oAtajo: THotKey;
  oRotuloAtajo: TcxLabel;
  oPagina: TPaginaExtension;
  i: Integer;

  function CrearLista(const ARotulo: string; AY: Integer): TcxComboBox;
  var
    oRotulo: TcxLabel;
  begin
    oRotulo := TcxLabel.Create(oVentana);
    oRotulo.Parent := oVentana;
    oRotulo.Caption := ARotulo;
    oRotulo.Left := oVentana.ScaleValue(12);
    oRotulo.Top := oVentana.ScaleValue(AY);
    Result := TcxComboBox.Create(oVentana);
    Result.Parent := oVentana;
    Result.Properties.DropDownListStyle := lsFixedList;
    Result.SetBounds(oVentana.ScaleValue(12), oVentana.ScaleValue(AY + 22),
      oVentana.ScaleValue(390), oVentana.ScaleValue(26));
  end;

begin
  oAccion := GetComponent as TAccionIrMantenimiento;
  oMotor := (GetDesigner as TIDEFormDesigner).CurrentEngine;
  if Assigned(oMotor) and Assigned(oMotor.Owner) and
     (oMotor.Owner.Owner is TConsultoriaTMS) then
  begin
    oSesion := TConsultoriaTMS(oMotor.Owner.Owner);
    oVentana := TfrmBase.Create(oSesion);
    oClaves := TStringList.Create;
    try
      oVentana.BorderStyle := bsDialog;
      oVentana.Position := poScreenCenter;
      oVentana.Caption := TextoConsultoria('Ir a mantenimiento');
      oVentana.ClientWidth := oVentana.ScaleValue(414);
      oVentana.ClientHeight := oVentana.ScaleValue(274);
      oDestinos := CrearLista(TextoConsultoria('Mantenimiento destino'), 8);
      oDestinos.Properties.DropDownRows := 16;
      oCampos := CrearLista(TextoConsultoria('Campo que contiene la clave'),
        64);
      oSeries := CrearLista(TextoConsultoria('Campo de serie (opcional)'),
        120);
      oDestinos.Properties.Items.Add(TextoConsultoria('Factura de venta'));
      oClaves.Add(DestinoFacturaVentaConsultoria);
      ListarDestinosWinFormsConsultoria(Application.MainForm,
        oDestinos.Properties.Items, oClaves);
      for oPagina in oSesion.FRepo.Publicaciones do
        if oPagina.EsMantenimientoCompleto then
        begin
          oDestinos.Properties.Items.Add(oPagina.ClavePermiso);
          oClaves.Add('Consultoria/' + oPagina.Id);
        end;
      if (oAccion.Destino <> '') and
         (oClaves.IndexOf(oAccion.Destino) < 0) then
      begin
        oDestinos.Properties.Items.Add(oAccion.Destino);
        oClaves.Add(oAccion.Destino);
      end;
      oDestinos.ItemIndex := oClaves.IndexOf(oAccion.Destino);
      oCampos.Properties.Items.CommaText := oSesion.FPagina.Campos;
      if (oCampos.Properties.Items.Count = 0) and
         (oSesion.FPagina.Origen <> '') then
        oSesion.FRepo.Columnas(oSesion.FPagina.Tipo, oSesion.FPagina.Origen,
          oCampos.Properties.Items);
      oCampos.Properties.Items.Insert(0, TextoConsultoria('Sin clave'));
      oSeries.Properties.Items.Assign(oCampos.Properties.Items);
      i := oSeries.Properties.Items.IndexOf(oAccion.CampoSerie);
      oSeries.ItemIndex := Max(0, i);
      i := oCampos.Properties.Items.IndexOf(oAccion.CampoClave);
      oCampos.ItemIndex := Max(0, i);
      oRotuloAtajo := TcxLabel.Create(oVentana);
      oRotuloAtajo.Parent := oVentana;
      oRotuloAtajo.Caption := TextoConsultoria('Atajo');
      oRotuloAtajo.Left := oVentana.ScaleValue(12);
      oRotuloAtajo.Top := oVentana.ScaleValue(176);
      oAtajo := THotKey.Create(oVentana);
      oAtajo.Parent := oVentana;
      oAtajo.InvalidKeys := [];
      oAtajo.Modifiers := [];
      oAtajo.HotKey := oAccion.ShortCut;
      oAtajo.SetBounds(oVentana.ScaleValue(12), oVentana.ScaleValue(198),
        oVentana.ScaleValue(390), oVentana.ScaleValue(26));
      oBoton := TcxButton.Create(oVentana);
      oBoton.Parent := oVentana;
      oBoton.Caption := TextoConsultoria('Seleccionar');
      oBoton.ModalResult := mrOk;
      oBoton.Default := True;
      oBoton.SetBounds(oVentana.ScaleValue(290), oVentana.ScaleValue(234),
        oVentana.ScaleValue(112), oVentana.ScaleValue(30));
      if (oVentana.ShowModal = mrOk) and (oDestinos.ItemIndex >= 0) then
      begin
        oAccion.Destino := oClaves[oDestinos.ItemIndex];
        oAccion.CampoClave := '';
        if oCampos.ItemIndex > 0 then
          oAccion.CampoClave := oCampos.Text;
        oAccion.CampoSerie := '';
        if oSeries.ItemIndex > 0 then
          oAccion.CampoSerie := oSeries.Text;
        oAccion.ShortCut := oAtajo.HotKey;
        if oAccion.Caption = '' then
          oAccion.Caption := oDestinos.Text;
        oMotor.NotifyDesignerChange('Destino');
      end;
    finally
      oClaves.Free;
      oVentana.Free;
    end;
  end;
end;

function AtajoReservado(AAtajo: TShortCut;
  const AIgnorarMenu: string = ''; const ADestinoAccion: string = ''): Boolean;
var
  oOpcion: TMenuItem;
begin
  // Acciones de TfrmMtoGen y teclas reservadas por su formulario anfitrión.
  Result := (AAtajo <> 0) and
    ((AAtajo in [VK_ESCAPE, VK_INSERT, VK_PRIOR, VK_NEXT, VK_F1, VK_F2, VK_F9,
        VK_F12]) or
     (AAtajo = ShortCut(VK_DELETE, [ssCtrl])) or
     (AAtajo = ShortCut(VK_F4, [ssAlt])) or
     (AAtajo = ShortCut(VK_F4, [ssCtrl])) or
     (AAtajo = ShortCut(VK_TAB, [ssCtrl])) or
     (AAtajo = ShortCut(VK_TAB, [ssCtrl, ssShift])) or
     (AAtajo = ShortCut(VK_F5, [ssAlt])) or
     (AAtajo = ShortCut(VK_F12, [ssAlt])) or
     (AAtajo = ShortCut(VK_F12, [ssCtrl])) or
     (AAtajo = ShortCut(VK_F10, [ssCtrl])) or
     (AAtajo = ShortCut(VK_HOME, [ssCtrl])) or
     (AAtajo = ShortCut(VK_END, [ssCtrl])) or
     (AAtajo = ShortCut(VK_PRIOR, [ssCtrl])) or
     (AAtajo = ShortCut(VK_NEXT, [ssCtrl])) or
     (AAtajo = ShortCut(Ord('F'), [ssCtrl])) or
     (AAtajo = ShortCut(Ord('E'), [ssCtrl])) or
     (AAtajo = ShortCut(Ord('A'), [ssCtrl])) or
     (AAtajo = ShortCut(Ord('B'), [ssCtrl])) or
     (AAtajo = ShortCut(Ord('U'), [ssCtrl])));
  if not Result and (AAtajo <> 0) and Assigned(Application.MainForm) and
     Assigned(Application.MainForm.Menu) then
  begin
    oOpcion := Application.MainForm.Menu.FindItem(AAtajo, fkShortCut);
    Result := Assigned(oOpcion) and
      ((AIgnorarMenu = '') or not SameText(oOpcion.Name, AIgnorarMenu)) and
      not EsMenuDestinoConsultoria(Application.MainForm, oOpcion,
        ADestinoAccion);
  end;
end;

procedure ValidarAtajoPublicacion(const APagina: TPaginaExtension;
  ARepo: TRepositorioPaginas);
var
  oAccion: TAccionDisenada;
  bOcupado: Boolean;
begin
  if APagina.AtajoPantalla <> 0 then
  begin
    ARepo.ValidarAtajoPantalla(APagina);
    bOcupado := AtajoReservado(APagina.AtajoPantalla,
      APagina.ComponenteMenuPantalla);
    for oAccion in AccionesDisenadas(APagina.Proyecto) do
      bOcupado := bOcupado or (oAccion.Atajo = APagina.AtajoPantalla);
    if bOcupado then
      raise EValidacionPagina.CreateFmt(TextoConsultoria(
        'El atajo %s de «%s» ya está en uso.'),
        [ShortCutToText(APagina.AtajoPantalla), APagina.RotuloPantalla]);
  end;
end;

procedure ValidarAtajosDisenados(const AProyecto: string);
var
  oAccion: TAccionDisenada;
  oAtajos: TList<TShortCut>;
begin
  oAtajos := TList<TShortCut>.Create;
  try
    for oAccion in AccionesDisenadas(AProyecto) do
      if oAccion.Atajo <> 0 then
      begin
        if AtajoReservado(oAccion.Atajo, '', oAccion.Destino) or
           oAtajos.Contains(oAccion.Atajo) then
          raise EValidacionBBDD.CreateFmt(TextoConsultoria(
            'El atajo %s de «%s» ya está en uso.'),
            [ShortCutToText(oAccion.Atajo), oAccion.Nombre]);
        oAtajos.Add(oAccion.Atajo);
      end;
  finally
    oAtajos.Free;
  end;
end;

procedure TConsultoriaTMS.RegistrarRegistro(AMotor: TProyectoScripter);
begin
  if not Assigned(FRegistro) then
    FRegistro := TRegistroExtension.Crear(Self, FDatosAcciones);
  AMotor.Motor.DefineClassByRTTI(TRegistroExtension, '', [mvPublished]);
  AMotor.Motor.AddObject('Registro', FRegistro);
  TWebConsultoria.Crear(AMotor.Motor,
    FRepo.AmbitoProyecto(FPagina.Grupo));
end;

procedure TConsultoriaTMS.PrepararAcciones(AFicha: TCustomForm);
var
  oComponente: TComponent;
  oAccion: TAccionFicha;
  i: Integer;
begin
  for i := 0 to AFicha.ComponentCount - 1 do
  begin
    oComponente := AFicha.Components[i];
    if oComponente is TAction then
    begin
      oAccion.Accion := TAction(oComponente);
      oAccion.Ejecutar := oAccion.Accion.OnExecute;
      oAccion.Atajo := oAccion.Accion.ShortCut;
      // La ficha embebida deja el despacho a la pantalla activa.
      oAccion.Accion.ShortCut := 0;
      oAccion.Accion.SecondaryShortCuts.Clear;
      oAccion.Accion.OnExecute := EjecutarAccion;
      if not FRepo.PuedeEjecutarAccion(FPagina, oComponente.Name) then
        oAccion.Accion.Enabled := False;
      FAcciones := FAcciones + [oAccion];
    end;
  end;
end;

procedure TConsultoriaTMS.EjecutarAccion(Sender: TObject);
var
  oAccion: TAccionFicha;
  oDestino: TAccionIrMantenimiento;
  sClave, sSerie: string;
  bEnAccion: Boolean;
begin
  for oAccion in FAcciones do
    if (oAccion.Accion = Sender) and oAccion.Accion.Enabled and
       FRepo.PuedeEjecutarAccion(FPagina, oAccion.Accion.Name) then
    begin
      bEnAccion := FEnAccion;
      FEnAccion := True;
      try
        try
          // Lee el valor pendiente del editor sin hacer Post.
          if FDatosAcciones.State in dsEditModes then
            FDatosAcciones.UpdateRecord;
          if oAccion.Accion is TAccionIrMantenimiento then
          begin
            oDestino := TAccionIrMantenimiento(oAccion.Accion);
            sClave := '';
            if FRegistro.TieneCampo(oDestino.CampoClave) then
              sClave := FRegistro.Texto(oDestino.CampoClave);
            sSerie := '';
            if FRegistro.TieneCampo(oDestino.CampoSerie) then
              sSerie := Trim(FRegistro.Texto(oDestino.CampoSerie));
            if SameText(oDestino.Destino, DestinoFacturaVentaConsultoria) then
              AbrirFacturaVentaConsultoria(Application.MainForm, sClave,
                sSerie)
            else
              AbrirDestinoConsultoria(Application.MainForm, FRepo,
                Trim(oDestino.Destino), Trim(sClave), sSerie);
          end
          else if Assigned(oAccion.Ejecutar) then
            oAccion.Ejecutar(Sender);
        except
          on E: EDatabaseError do
            MessageDlg_fza(E.Message, mtWarning, [mbOK], 0);
          on E: EValidacionBBDD do
            MessageDlg_fza(E.Message, mtWarning, [mbOK], 0);
        end;
      finally
        FEnAccion := bEnAccion;
      end;
    end;
end;

procedure TConsultoriaTMS.AbrirMantenimiento(const ADestino, AClave: string);
begin
  if FEnAccion then
    try
      AbrirDestinoConsultoria(Application.MainForm, FRepo, Trim(ADestino),
        Trim(AClave));
    except
      on E: EValidacionBBDD do
        MessageDlg_fza(E.Message, mtWarning, [mbOK], 0);
    end;
end;

function TConsultoriaTMS.EjecutarAtajo(AAtajo: TShortCut): Boolean;
var
  oAccion: TAccionFicha;
  sDestino: string;
begin
  Result := False;
  if AAtajo <> 0 then
    for oAccion in FAcciones do
      if not Result and (oAccion.Atajo = AAtajo) then
      begin
        sDestino := '';
        if oAccion.Accion is TAccionIrMantenimiento then
          sDestino := TAccionIrMantenimiento(oAccion.Accion).Destino;
        if not AtajoReservado(AAtajo, '', sDestino) then
        begin
          if oAccion.Accion.Visible and oAccion.Accion.Enabled and
             FRepo.PuedeEjecutarAccion(FPagina, oAccion.Accion.Name) then
            Result := oAccion.Accion.Execute;
          // Si esta acción usa el atajo del menú, la página activa lo
          // consume aunque falte el permiso de ejecución de la acción.
          Result := Result or AtajoReservado(AAtajo);
        end;
      end;
end;

function AtajoAccionFicha(ASesion: TComponent; var AMensaje: TWMKey): Boolean;
begin
  Result := TConsultoriaTMS(ASesion).EjecutarAtajo(
    ShortCutFromMessage(AMensaje));
end;

function AltoControlesFicha(AFicha: TWinControl): Integer;
var
  oControl: TControl;
  i, iAltoPanel: Integer;
begin
  Result := 0;
  for i := 0 to AFicha.ControlCount - 1 do
  begin
    oControl := AFicha.Controls[i];
    if oControl.Visible then
      if SameText(oControl.Name, 'pnlCampos') and
         (oControl is TWinControl) then
      begin
        iAltoPanel := AltoControlesFicha(TWinControl(oControl));
        if iAltoPanel > 0 then
          Result := Max(Result, oControl.Top + iAltoPanel);
      end
      else
        Result := Max(Result, oControl.Top + oControl.Height);
  end;
end;

procedure AjustarRotulosGenerados(AFicha: TCustomForm;
  AContenedor: TWinControl);
var
  oEditores: TList<TControl>;
  oColumnas: TDictionary<Integer, Integer>;
  oEditor: TControl;
  oComponente: TComponent;
  oRotulo: TcxLabel;
  i, iIzquierda: Integer;
begin
  oEditores := TList<TControl>.Create;
  oColumnas := TDictionary<Integer, Integer>.Create;
  try
    for i := 0 to AContenedor.ControlCount - 1 do
    begin
      oEditor := AContenedor.Controls[i];
      if (oEditor is TcxCustomEdit) and oEditor.Visible and
         (oEditor.Align = alNone) and (oEditor.Anchors = [akLeft, akTop]) and
         SameText(Copy(oEditor.Name, 1, 3), 'edt') then
      begin
        oComponente := AFicha.FindComponent('lbl' + Copy(oEditor.Name, 4));
        if oComponente is TcxLabel then
        begin
          oRotulo := TcxLabel(oComponente);
          if (oRotulo.Parent = AContenedor) and oRotulo.Visible and
             (oRotulo.Left < oEditor.Left) and
             (oRotulo.Top >= oEditor.Top) and
             (oRotulo.Top < oEditor.Top + oEditor.Height) then
          begin
            oEditores.Add(oEditor);
            if not oColumnas.TryGetValue(oEditor.Left, iIzquierda) then
              iIzquierda := oEditor.Left;
            oColumnas.AddOrSetValue(oEditor.Left, Max(iIzquierda,
              oRotulo.Left + oRotulo.Width + AFicha.ScaleValue(8)));
          end;
        end;
      end;
    end;
    for oEditor in oEditores do
      oEditor.Left := oColumnas[oEditor.Left];
  finally
    oColumnas.Free;
    oEditores.Free;
  end;
end;

function TConfiguracionPagina.TieneCampo(const Nombre: string): Boolean;
begin
  Result := Campos.IndexOf(Nombre) >= 0;
end;

procedure TConfiguracionPagina.Selector(const Campo, Etiqueta, Origen, Clave,
  Texto, Filtro, Valor: string);
var
  R: TReferenciaPagina;
begin
  R := Default(TReferenciaPagina);
  R.Campo := Campo;
  R.Etiqueta := Etiqueta;
  R.Origen := Origen;
  R.Clave := Clave;
  R.Texto := Texto;
  R.Filtro := Filtro;
  R.Valor := Valor;
  R.DeScript := True;
  Referencias := Referencias + [R];
end;

function TextoPlantilla(const Recurso: string): string;
var
  Flujo: TResourceStream;
  Lector: TStreamReader;
begin
  Flujo := TResourceStream.Create(HInstance, Recurso, RT_RCDATA);
  try
    Lector := TStreamReader.Create(Flujo, TEncoding.UTF8);
    try
      Result := Lector.ReadToEnd;
    finally
      Lector.Free;
    end;
  finally
    Flujo.Free;
  end;
end;

function Plantilla(Ejemplo: Boolean): string; forward;

function PlantillaPromocionAsistente: string;
begin
  Result := Plantilla(False);
end;

function Plantilla(Ejemplo: Boolean): string;
const
  Archivos: array[0..8] of string = ('Pagina.ssproj','Inicio.psc','Lista.psc',
    'Lista.sfm','Ficha.psc','Ficha.sfm','AntesGuardar.psc','Selectores.psc','Ayuda.psc');
var
  J: TJSONObject;
  Nombre, Recurso: string;
begin
  J := TJSONObject.Create;
  try
    for Nombre in Archivos do
    begin
      Recurso := Nombre;
      if Ejemplo and ((Nombre = 'AntesGuardar.psc') or
        (Nombre = 'Selectores.psc')) then
        Recurso := 'Ejemplo' + Nombre;
      Recurso := 'CONS_' + UpperCase(StringReplace(Recurso,'.','_',[rfReplaceAll]));
      J.AddPair(LowerCase(Nombre), TextoPlantilla(Recurso));
    end;
    // FZ-ISSUE-2573: la ayuda va en los dos y tiene que salir traducida.
    J.AddPair(ClaveIdiomasProyecto, TJSONObject.ParseJSONValue(
      TextoPlantilla('CONS_IDIOMAS_EJEMPLO')));
    Result := J.ToJSON;
  finally
    J.Free;
  end;
end;

function CodigoUnidad(Archivos: TJSONObject; const Unidad: string): string;
var
  Nodo: TJSONValue;
begin
  Result := '';
  if Unidad <> '' then
  begin
    Nodo := Archivos.GetValue(LowerCase(Unidad + '.psc'));
    if Nodo = nil then
      raise EArgumentException.CreateFmt(TextoConsultoria('Falta la unidad %s en el proyecto.'),[Unidad]);
    Result := Nodo.Value;
  end;
end;

procedure AplicarUnidades(var P: TPaginaExtension; Archivos: TJSONObject;
  ARepo: TRepositorioPaginas);
var
  Config: TConfiguracionPagina;
  Motor: TatPascalScripter;
  R, Existente: TReferenciaPagina;
begin
  P.Script := CodigoUnidad(Archivos,P.AntesGuardar);
  Config := TConfiguracionPagina.Create;
  Motor := TMotorPascalViraCash.Create(nil);
  Config.Campos := TStringList.Create;
  try
    Config.Campos.CommaText := P.Campos;
    Motor.LibOptions.UseScriptFiles := False;
    Motor.DefineClassByRTTI(TConfiguracionPagina,'',[mvPublished]);
    Motor.AddObject('Consultoria',Config);
    TTextosProyecto.Crear(Motor, Archivos);
    TEnlacesConsultoria.Crear(Motor, ARepo.BuscarValorEnOrigen);
    Motor.SourceCode.Text := CodigoUnidad(Archivos,P.Selectores);
    if Trim(Motor.SourceCode.Text) <> '' then
    begin
      Motor.Compile;
      Motor.Execute;
    end;
    // Los selectores puestos en el diseñador se conservan; los de la
    // unidad de script se vuelven a tomar de lo que acaba de declarar. Un
    // campo configurado en el diseñador no lo pisa el script.
    P.QuitarReferenciasDeScript;
    for R in Config.Referencias do
      if not P.ReferenciaDe(R.Campo, Existente) then
        P.FijarReferencia(R);
  finally
    Motor.Free;
    Config.Campos.Free;
    Config.Free;
  end;
end;

procedure TConsultoriaTMS.ActivarEntrada(Proyecto: TProyectoScripter;
  const P: TPaginaExtension);
var
  Unidad: TIDEProjectFile;
begin
  if P.Entrada <> '' then
  begin
    Unidad := Proyecto.IDE.Files.FindByUnitName(P.Entrada);
    if Unidad = nil then
      raise EArgumentException.CreateFmt(TextoConsultoria('Falta la unidad de entrada %s.'),[P.Entrada]);
    Proyecto.IDE.MainUnit := Unidad;
  end;
end;

procedure TConsultoriaTMS.ActualizarTitulo;
var
  Titulo: string;
begin
  Titulo := 'ViraCash | ' + TextoConsultoria('Diseñador de consultoría');
  if FGrupo <> '' then
    Titulo := Titulo + ' | ' + FGrupo;
  if FPagina.Nombre <> '' then
    Titulo := Titulo + ' | ' + FPagina.Nombre;
  FProyecto.TituloEditor := Titulo;
  if Assigned(FVentanaEditor) then
  begin
    FVentanaEditor.Caption := Titulo;
    ActualizarPestanasMantenimiento;
  end;
end;

procedure TConsultoriaTMS.ActualizarPestanasMantenimiento;
var
  oArchivo: TIDEProjectFile;
  sUnidad: string;
  bCompleto: Boolean;
begin
  bCompleto := FPagina.EsMantenimientoCompleto;
  if bCompleto <> FModoPestanasCompleto then
  begin
    FModoPestanasCompleto := bCompleto;
    for sUnidad in TArray<string>.Create('Inicio', 'Lista', 'Ficha') do
    begin
      oArchivo := FProyecto.IDE.Files.FindByUnitName(sUnidad);
      if Assigned(oArchivo) then
        oArchivo.Visible := not bCompleto;
    end;
  end;
end;

procedure TConsultoriaTMS.CambiarArchivo(Sender: TObject);
var
  oArchivo: TIDEProjectFile;
begin
  if Assigned(FAlCambiarArchivo) then
    FAlCambiarArchivo(Sender);
  oArchivo := FProyecto.IDE.ActiveFile;
  if FPagina.EsMantenimientoCompleto and Assigned(oArchivo) and
    SameText(oArchivo.UnitName, 'Inicio') then
    oArchivo.Visible := False;
end;

procedure TConsultoriaTMS.AbrirMotor(Editar: Boolean);
begin
  FEditor := Editar;
  FModoPestanasCompleto := False;
  FProyecto := TProyectoScripter.Crear(Self,FPagina.Proyecto,Self,Editar,
    'Pagina.ssproj','Consultoria');
  TTextosProyecto.Crear(FProyecto.Motor, FProyecto.Archivos);
  TEnlacesConsultoria.Crear(FProyecto.Motor, FRepo.BuscarValorEnOrigen);
  FPropietario := TComponent.Create(nil);
  FProyecto.Motor.AddObject('Propietario',FPropietario);
  FProyecto.Motor.DefineClassByRTTI(TPromocionConsultoria, '', [mvPublished]);
  FProyecto.Motor.AddObject('Promocion',
    TPromocionConsultoria.Create(FProyecto.Motor));
  RegistrarRegistro(FProyecto);
  ActivarEntrada(FProyecto,FPagina);
  if FEditor then
  begin
    ActualizarTitulo;
    FProyecto.AlCrearEditor := CrearMenu;
    FProyecto.IDE.OnConfirmSaveFile := ConfirmarGuardado;
    FUnidades := UnidadesProyecto;
  end;
end;

destructor TConsultoriaTMS.Destroy;
begin
  OcultarDepuracion;
  if Assigned(FVentanaDepuracion) then
  begin
    FVentanaDepuracion.DetachEngine;
    FreeAndNil(FVentanaDepuracion);
  end;
  FPropietario.Free;
  FProyecto.Free;
  FRespuestasCierre.Free;
  inherited;
end;

function TConsultoriaTMS.ClaveMaestra: string;
begin
  Result := '';
  if FEnFicha then
    Result := VarToStr(FClave);
end;

function TConsultoriaTMS.TextoMaestro(const ACampo: string): string;
var
  oAnfitrion: TComponent;
  oDatos: TDataSet;
  oCampos: TStringList;
begin
  Result := '';
  oAnfitrion := Owner;
  while Assigned(oAnfitrion) and not (oAnfitrion is TfrmMtoGen) do
    oAnfitrion := oAnfitrion.Owner;
  if (ClaveMaestra <> '') and (oAnfitrion is TfrmMtoGen) then
  begin
    oDatos := TfrmMtoGen(oAnfitrion).dsTablaG.DataSet;
    oCampos := TStringList.Create;
    try
      oCampos.CommaText := FPagina.Campos;
      if (oCampos.IndexOf(ACampo) >= 0) and
         (oDatos.FieldByName(FPagina.Maestro).AsString = ClaveMaestra) then
        Result := oDatos.FieldByName(ACampo).AsString;
    finally
      oCampos.Free;
    end;
  end;
end;

function TConsultoriaTMS.ProveedorPrincipal: string;
begin
  Result := '';
  if SameText(FPagina.Maestro, 'CODIGO_ART_ART') and
     (ClaveMaestra <> '') then
    Result := FRepo.ProveedorPrincipal(ClaveMaestra);
end;

function TConsultoriaTMS.CargarFotos: Integer;
var
  oAnfitrion: TComponent;
  oFotos: TFotosArticulos;
  rFoto: TFotoInfo;

  procedure Anadir(const AInfo: TFotoInfo);
  var
    sRuta, sPrevia: string;
  begin
    sRuta := oFotos.RutaFoto(AInfo, frReal);
    sPrevia := oFotos.RutaFoto(AInfo, frPx300);
    if not FileExists(sPrevia) then
      sPrevia := sRuta;
    FOriginales := FOriginales + [sRuta];
    FPrevias := FPrevias + [sPrevia];
    FUnidadesFoto := FUnidadesFoto + [AInfo.ClaveResuelta];
  end;

begin
  FOriginales := nil;
  FPrevias := nil;
  FUnidadesFoto := nil;
  oAnfitrion := Owner;
  while Assigned(oAnfitrion) and not (oAnfitrion is TfrmBase) do
    oAnfitrion := oAnfitrion.Owner;
  if (oAnfitrion is TfrmBase) and (ClaveMaestra <> '') and
     SameText(FPagina.Maestro, 'CODIGO_ART_ART') then
  begin
    oFotos := TfrmBase(oAnfitrion).FotosArticulos;
    if Assigned(oFotos) then
    begin
      // ResolverColeccion devuelve la primera variante si no hay
      // fotos generales. Las variantes se añaden una sola vez.
      for rFoto in oFotos.ResolverColeccion(ClaveMaestra, '') do
        if rFoto.ClaveResuelta = '' then
          Anadir(rFoto);
      for rFoto in oFotos.ResolverFotosVariaciones(ClaveMaestra) do
        Anadir(rFoto);
    end;
  end;
  Result := Length(FOriginales);
end;

function TConsultoriaTMS.FotoOriginal(AIndice: Integer): string;
begin
  Result := '';
  if (AIndice >= 0) and (AIndice < Length(FOriginales)) then
    Result := FOriginales[AIndice];
end;

function TConsultoriaTMS.UnidadFoto(AIndice: Integer): string;
begin
  Result := '';
  if (AIndice >= 0) and (AIndice < Length(FUnidadesFoto)) then
    Result := FUnidadesFoto[AIndice];
end;

function TConsultoriaTMS.MiniaturaFoto(AIndice: Integer): string;
begin
  Result := '';
  if (AIndice >= 0) and (AIndice < Length(FPrevias)) then
    Result := FPrevias[AIndice];
end;

procedure TConsultoriaTMS.Mostrar(Ventana: TObject);
var
  F: TCustomForm;
begin
  F := Ventana as TCustomForm;
  if FEditor and FPagina.EsMantenimientoCompleto then
    try
      MostrarVistaPrevia;
    finally
      F.Free;
    end
  else if Assigned(FContenedor) then
  begin
    if F.Owner <> FPropietario then
      FPropietario.InsertComponent(F);
    FFormulario := F;
  end
  else
    try
      F.ShowModal;
    finally
      F.Free;
    end;
end;

procedure TConsultoriaTMS.HistorialLlamadas(Contenedor: TObject);
var
  Panel: TWinControl;
  Anfitrion: TComponent;
  Aviso: TcxLabel;
begin
  Panel := Contenedor as TWinControl;
  if Panel.ControlCount = 0 then
    if FEnFicha and not VarIsNull(FClave) then
    begin
      Anfitrion := Owner;
      while Assigned(Anfitrion) and not (Anfitrion is TfrmBase) do
        Anfitrion := Anfitrion.Owner;
      if not Assigned(Anfitrion) then
        raise EInvalidOpException.Create(TextoConsultoria('Abra el historial desde Clientes.'));
      IntegrarHistorial(Panel, TfrmBase(Anfitrion).ConexionPrincipal,
        TfrmBase(Anfitrion).Permisos, TfrmBase(Anfitrion).IdentidadSesion.Usuario,
        VarToStr(FClave));
    end
    else
    begin
      Aviso := TcxLabel.Create(Panel);
      Aviso.Parent := Panel;
      Aviso.Align := alTop;
      Aviso.Caption := TextoConsultoria('Abra esta pestaña en la ficha de un cliente guardado.');
    end;
end;

procedure TConsultoriaTMS.Lista(Contenedor, Ficha: TObject);
var
  P: TPaginaExtension;
  Panel: TPanelPagina;
  Padre: TWinControl;
  i: Integer;
  Aviso: TcxLabel;
  Entradas, Valores: TStringList;
  Nombre, Valor: string;
begin
  Padre := Contenedor as TWinControl;
  if not (Ficha is TCustomForm) then
    raise EArgumentException.Create(TextoConsultoria('La ficha debe ser un formulario del proyecto.'));
  for i := 0 to Padre.ControlCount-1 do
    if Padre.Controls[i] is TPanelPagina then
    begin
      Ficha.Free;
      Exit;
    end;
  P := FPagina;
  if FEditor then
  begin
    P.Version := 0;
    P.Proyecto := FProyecto.Archivos.ToJSON;
    AplicarUnidades(P, FProyecto.Archivos, FRepo);
  end;
  if FEditor and (P.Origen = '') then
  begin
    Aviso := TcxLabel.Create(Padre);
    Aviso.Parent := Padre;
    Aviso.Align := alTop;
    Aviso.Caption := TextoConsultoria('Elija el origen desde Proyecto > Datos y publicación.');
    Exit;
  end;
  if FEditor and (P.Nombre = '') then
    P.Nombre := TextoConsultoria('Prueba');
  Entradas := TStringList.Create;
  Valores := TStringList.Create;
  try
    if Assigned(FParametros) then
      Valores.Assign(FParametros)
    else if FEditor and (P.Tipo = Procedimiento) then
    begin
      FRepo.Columnas(P.Tipo,P.Origen,Entradas);
      for Nombre in Entradas do
      begin
        Valor := '';
        if not InputQuery(P.Nombre,Nombre,Valor) then
          Exit;
        Valores.Add(Valor);
      end;
    end;
    Panel := TPanelPagina.Montar(Padre,FRepo,P,FEnFicha,FClave,Valores);
    Panel.FormularioFicha := TCustomForm(Ficha);
  finally
    Valores.Free;
    Entradas.Free;
  end;
end;

// Nombres de los elementos del proyecto, menos el indicado.
function TConsultoriaTMS.NombresElementos(AExcepto: Integer): TArray<string>;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to High(FElementos) do
    if i <> AExcepto then
      Result := Result + [Trim(FElementos[i].Nombre)];
end;

function TConsultoriaTMS.ConfigurarElemento: Boolean;
begin
  Result := TfrmDisenadorPaginas.Ejecutar(Self, FRepo, FPagina,
    NombresElementos(FIndice), FVersionProyecto > 0);
  if Result then
  begin
    if Length(FElementos) = 0 then
      FElementos := [FPagina];
    if FVersionProyecto > 0 then
      FPagina.Grupo := FGrupo;
    FGrupo := FPagina.Grupo;
    ActivarEntrada(FProyecto,FPagina);
    ActualizarTitulo;
  end;
end;

procedure LeerListaDisenada(var APagina: TPaginaExtension;
  AArchivos: TJSONObject);
var
  oDiseno: TDisenoPantallaConsultoria;
  sTexto: string;
begin
  sTexto := ArchivoPantalla(AArchivos, APagina.UnidadPantalla);
  if APagina.EsMantenimientoCompleto and (sTexto <> '') then
  begin
    oDiseno := TDisenoPantallaConsultoria.Crear(nil, sTexto);
    try
      oDiseno.Validar;
      oDiseno.LeerLista(APagina);
    finally
      oDiseno.Free;
    end;
  end;
end;

procedure TConsultoriaTMS.MostrarDatosIniciales(Sender: TObject);
begin
  FVentanaEditor.OnActivate := nil;
  ConfigurarElemento;
end;

procedure TConsultoriaTMS.Datos(Sender: TObject);
var
  oOriginal, oAnterior: TPaginaExtension;
begin
  RecogerCodigo;
  // FZ-ISSUE-2520: al cancelar no queda ni lo leído del diseño.
  oOriginal := FPagina;
  LeerListaDisenada(FPagina, FProyecto.Archivos);
  oAnterior := FPagina;
  if not ConfigurarElemento then
    FPagina := oOriginal
  else if FPagina.EsMantenimientoCompleto and
    (FPagina.UnidadPantalla <> '') then
    if (FPagina.Campos <> oAnterior.Campos) or
      (FPagina.RotulosLista <> oAnterior.RotulosLista) or
      (FPagina.AnchosLista <> oAnterior.AnchosLista) or
      (FPagina.Serializar <> oAnterior.Serializar) then
      ActualizarDisenoPantalla(True);
end;

procedure TConsultoriaTMS.IdiomasProyecto(Sender: TObject);
var
  Paginas: TArray<TPaginaExtension>;
begin
  RecogerCodigo;
  Paginas := Copy(FElementos);
  if Length(Paginas) > 0 then
    Paginas[FIndice] := FPagina
  else
    Paginas := [FPagina];
  Paginas[0].Grupo := FGrupo;
  if EditarIdiomasProyecto(FVentanaEditor, FProyecto.Archivos,
    FRepo.LeerTraducciones, Paginas) then
    FPagina.Proyecto := FProyecto.Archivos.ToJSON;
end;

function TConsultoriaTMS.UnidadesProyecto: string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to FProyecto.IDE.Files.Count - 1 do
    Result := Result + FProyecto.IDE.Files[i].UnitName + ';';
end;

function TConsultoriaTMS.PreguntarGuardado(
  const Nombre: string): TIDEConfirmSaveType;
begin
  // FZ-ISSUE-2727. TMS pregunta por cada archivo antes de ofrecer
  // guardar el proyecto como borrador en la base.
  case MessageDlg_fza(Format(TextoConsultoria('¿Guardar los cambios en %s?'),
    [Nombre]), mtConfirmation, [mbYes, mbNo, mbCancel], 0) of
    mrYes: Result := cstSave;
    mrNo: Result := cstDontSave;
  else
    Result := cstCancel;
  end;
end;

procedure TConsultoriaTMS.ConsultarCierreEditor(Sender: TObject;
  var PuedeCerrar: Boolean);
var
  I: Integer;
  Archivo: TIDEProjectFile;
  Accion: TIDEConfirmSaveType;
begin
  FRespuestasCierre.Clear;
  if not PuedeCerrar then
    Exit;

  // FZ-ISSUE-2730. DlgCloseAll cierra cada pestaña antes de consultar
  // la siguiente. Preguntar con el editor abierto permite cancelar sin
  // perder pestañas, selección ni historial de deshacer.
  for I := 0 to FProyecto.IDE.VisibleFileCount - 1 do
  begin
    Archivo := FProyecto.IDE.VisibleFiles[I];
    if not Archivo.Modified then
      Continue;
    Accion := PreguntarGuardado(Archivo.UnitName);
    if Accion = cstCancel then
    begin
      PuedeCerrar := False;
      FRespuestasCierre.Clear;
      Exit;
    end;
    FRespuestasCierre.Add(Archivo, Accion);
  end;
  // El cierre original de TMS desactiva la unidad actual (UpdateIDE(nil)).
  if Assigned(FAlConsultarCierre) then
    FAlConsultarCierre(Sender, PuedeCerrar);
  if not PuedeCerrar then
    FRespuestasCierre.Clear;
end;

procedure TConsultoriaTMS.ConfirmarGuardado(Sender: TObject;
  Tipo: TIDEFileType; Nombre: string; Archivo: TIDEProjectFile;
  var Accion: TIDEConfirmSaveType; var Atendido: Boolean);
begin
  if (Tipo = iftScript) and Assigned(FRespuestasCierre) and
    FRespuestasCierre.TryGetValue(Archivo, Accion) then
    FRespuestasCierre.Remove(Archivo)
  else
    Accion := PreguntarGuardado(Nombre);
  Atendido := True;
end;

function TConsultoriaTMS.HayCambiosSinGuardar: Boolean;
var
  i: Integer;
begin
  Result := (FProyecto.Archivos.ToJSON <> FPagina.Proyecto) or
    (EstadoEdicion <> FUltimoGuardado) or (UnidadesProyecto <> FUnidades);
  for i := 0 to FProyecto.IDE.Files.Count - 1 do
    Result := Result or FProyecto.IDE.Files[i].Modified;
end;

procedure TConsultoriaTMS.RecogerCodigo;
var
  bCambios: Boolean;
begin
  bCambios := HayCambiosSinGuardar;
  if not FProyecto.IDE.DlgSaveAll then
    Abort;
  FPagina.Proyecto := FProyecto.Archivos.ToJSON;
  FUnidades := UnidadesProyecto;
  // FZ-ISSUE-2520: el editor reescribe con su formato los archivos que
  // nadie ha tocado. Eso solo no es un cambio que haya que guardar.
  if not bCambios then
    FUltimoGuardado := EstadoEdicion;
end;

function TConsultoriaTMS.EstadoEdicion: string;
var
  i: Integer;
  P: TPaginaExtension;
  Datos: TJSONArray;
begin
  Datos := TJSONArray.Create;
  try
    Datos.Add(FPagina.Proyecto);
    for i := 0 to High(FElementos) do
    begin
      if i = FIndice then P := FPagina else P := FElementos[i];
      P.Proyecto := '';
      Datos.Add(P.Serializar);
    end;
    Result := Datos.ToJSON;
  finally
    Datos.Free;
  end;
end;

procedure CompletarNombre(var Nombre: string; const Etiqueta: string;
  Ocupados: TStrings);
var
  Motivo: string;
begin
  repeat
    Nombre := Trim(Nombre);
    Motivo := '';
    if Nombre = '' then
      Motivo := TextoConsultoria('Falta el nombre.')
    else if Length(Nombre) > LongitudNombreConsultoria then
      Motivo := TextoConsultoria('El nombre admite hasta 53 caracteres.')
    else if Assigned(Ocupados) and (Ocupados.IndexOf(Nombre) >= 0) then
      Motivo := TextoConsultoria('Ese nombre ya pertenece a otro elemento del proyecto.');
    if Motivo <> '' then
      if not InputQuery(TextoConsultoria('Guardar borrador'), Etiqueta + '. ' + Motivo, Nombre) then
        Abort;
  until Motivo = '';
end;

procedure TConsultoriaTMS.GuardarConjunto;
var
  i: Integer;
  Copia: TArray<TPaginaExtension>;
  Nombres: TStringList;
begin
  if Length(FElementos) = 0 then
    if not ConfigurarElemento then
      Abort;
  CompletarNombre(FGrupo,TextoConsultoria('Nombre del proyecto'),nil);
  Copia := Copy(FElementos);
  Copia[FIndice] := FPagina;
  Nombres := TStringList.Create;
  try
    for i := 0 to High(Copia) do
      Nombres.Add(Trim(Copia[i].Nombre));
    for i := 0 to High(Copia) do
      if not Copia[i].Publicada then
      begin
        Nombres.Delete(Nombres.IndexOf(Trim(Copia[i].Nombre)));
        CompletarNombre(Copia[i].Nombre,Format(TextoConsultoria('Nombre del elemento %d (%s)'),
          [i+1,TextoConsultoria(Copia[i].Clase)]),Nombres);
        Nombres.Add(Copia[i].Nombre);
      end;
  finally
    Nombres.Free;
  end;
  for i := 0 to High(Copia) do
    LeerListaDisenada(Copia[i], FProyecto.Archivos);
  FRepo.GuardarProyecto(FGrupo,FPagina.Proyecto,FVersionProyecto,Copia);
  FElementos := Copia;
  FPagina := FElementos[FIndice];
  FUltimoGuardado := EstadoEdicion;
end;

procedure TConsultoriaTMS.Guardar(Sender: TObject);
begin
  RecogerCodigo;
  ValidarAtajosDisenados(FPagina.Proyecto);
  GuardarConjunto;
  ActualizarTitulo;
  if Assigned(Sender) then
    ShowMessage_fza(TextoConsultoria('Proyecto guardado como borrador.'));
end;

procedure TConsultoriaTMS.NuevoElemento(Sender: TObject);
var
  P: TPaginaExtension;
begin
  RecogerCodigo;
  if Length(FElementos) = 0 then
  begin
    ConfigurarElemento;
    Exit;
  end;
  P := Default(TPaginaExtension);
  P.Grupo := FGrupo;
  P.Tipo := Tabla;
  P.Clase := 'Pantalla';
  P.Entrada := 'Inicio';
  P.Menu := True;
  P.Proyecto := FProyecto.Archivos.ToJSON;
  FElementos[FIndice] := FPagina;
  if TfrmDisenadorPaginas.Ejecutar(Self, FRepo, P,
    NombresElementos(-1), FVersionProyecto > 0) then
  begin
    FElementos[FIndice] := FPagina;
    FIndice := Length(FElementos);
    if FGrupo = '' then FGrupo := P.Grupo;
    P.Grupo := FGrupo;
    FElementos := FElementos + [P];
    FPagina := P;
    ActivarEntrada(FProyecto,FPagina);
    ActualizarTitulo;
  end;
end;

procedure TConsultoriaTMS.Elementos(Sender: TObject);
var
  F: TfrmBase;
  Combo: TcxComboBox;
  Boton: TcxButton;
  P: TPaginaExtension;
begin
  if Length(FElementos) = 0 then
  begin
    ShowMessage_fza(TextoConsultoria('El proyecto todavía no tiene elementos. ' +
      'Use Proyecto > Elementos > Añadir elemento.'));
    Exit;
  end;
  FElementos[FIndice] := FPagina;
  F := TfrmBase.Create(Self);
  try
    F.Caption := TextoConsultoria('Elementos del proyecto');
    F.BorderStyle := bsDialog;
    F.Position := poScreenCenter;
    F.ClientWidth := F.ScaleValue(410);
    F.ClientHeight := F.ScaleValue(96);
    Combo := TcxComboBox.Create(F);
    Combo.Parent := F;
    Combo.SetBounds(F.ScaleValue(12),F.ScaleValue(12),F.ScaleValue(385),F.ScaleValue(26));
    Combo.Properties.DropDownListStyle := lsFixedList;
    for P in FElementos do
      if P.Publicada then
        Combo.Properties.Items.Add(TextoConsultoria(P.Clase)+' · '+P.Nombre+' ('+TextoConsultoria('Publicado')+')')
      else
        Combo.Properties.Items.Add(TextoConsultoria(P.Clase)+' · '+P.Nombre+' ('+TextoConsultoria('Borrador')+')');
    Combo.ItemIndex := FIndice;
    Boton := TcxButton.Create(F);
    Boton.Parent := F;
    Boton.SetBounds(F.ScaleValue(290),F.ScaleValue(52),F.ScaleValue(108),F.ScaleValue(30));
    Boton.Caption := TextoConsultoria('Seleccionar');
    Boton.ModalResult := mrOk;
    if F.ShowModal = mrOk then
    begin
      FIndice := Combo.ItemIndex;
      FPagina := FElementos[FIndice];
      FPagina.Grupo := FGrupo;
      FPagina.Proyecto := FProyecto.Archivos.ToJSON;
      ActivarEntrada(FProyecto,FPagina);
      FProyecto.IDE.ActiveFile := FProyecto.IDE.MainUnit;
      ActualizarTitulo;
    end;
  finally
    F.Free;
  end;
end;

procedure TConsultoriaTMS.ValidarProyecto(var P: TPaginaExtension);
var
  Proyecto: TProyectoScripter;
  oPromocion: TPromocionConsultoria;
begin
  if P.EsPromocionTpv then
  begin
    oPromocion := TPromocionConsultoria.Create(nil);
    try
      try
        ProcesarPromocionConsultoria(P.Proyecto, oPromocion, False);
      except
        on E: Exception do
          raise EValidacionPagina.Create(E.Message);
      end;
    finally
      oPromocion.Free;
    end;
  end
  else if (P.Proyecto <> '') and not P.SoloOrigen then
  begin
    Proyecto := TProyectoScripter.Crear(nil,P.Proyecto,Self,False,
      'Pagina.ssproj','Consultoria');
    try
      TTextosProyecto.Crear(Proyecto.Motor, Proyecto.Archivos);
      TEnlacesConsultoria.Crear(Proyecto.Motor, FRepo.BuscarValorEnOrigen);
      Proyecto.Motor.AddObject('Propietario',Self);
      RegistrarRegistro(Proyecto);
      ActivarEntrada(Proyecto,P);
      Proyecto.IDE.CompileProject;
      AplicarUnidades(P, Proyecto.Archivos, FRepo);
    finally
      Proyecto.Free;
    end;
  end;
  if not P.SoloOrigen and not P.EsPromocionTpv then
    ComprobarScript(P.Script, FRepo);
  ValidarAtajoPublicacion(P, FRepo);
  FRepo.Validar(P);
end;

procedure TConsultoriaTMS.CambiarEstado(Sender: TObject);
var
  Grupo, Activar: Boolean;
  P: TPaginaExtension;
  Seleccion, Candidatas: TArray<TPaginaExtension>;
  Destinos: TStringList;
  i, j: Integer;
  Accion, Texto, SinArticulos: string;
  Tipo: TMsgDlgType;
  PorDefecto: TMsgDlgBtn;
begin
  Grupo := (TMenuItem(Sender).Tag and 2) <> 0;
  Activar := (TMenuItem(Sender).Tag and 1) <> 0;
  if Grupo and (Trim(FPagina.Grupo) = '') then
    raise EArgumentException.Create(TextoConsultoria('Indique el nombre del proyecto en Datos y publicación.'));
  if Activar then
    Accion := TextoConsultoria('¿Publicar los siguientes elementos?')
  else
    Accion := TextoConsultoria('¿Despublicar los siguientes elementos?');
  if Activar then
    Guardar(nil);
  Candidatas := FRepo.Borradores;
  Destinos := TStringList.Create;
  try
    if Grupo and not Activar then
      for P in FRepo.Activas do
        if SameText(P.Grupo,FPagina.Grupo) then
          Destinos.Add(P.Id);
    for P in Candidatas do
      if (not Grupo and SameText(P.Id,FPagina.Id)) or
        (Grupo and Activar and SameText(P.Grupo,FPagina.Grupo)) or
        (Grupo and not Activar and (Destinos.IndexOf(P.Id) >= 0)) then
        if Activar or P.Publicada then
          Seleccion := Seleccion + [P];
  finally
    Destinos.Free;
  end;
  // Despublicar algo que no está publicado es una situación normal de uso:
  // se avisa sin pasar por la ventana de error de la aplicación.
  if Length(Seleccion) = 0 then
    MessageDlg_fza(
      TextoConsultoria('No hay elementos para esta operación.'),
      mtInformation, [mbOK], 0)
  else
  begin
    Texto := '';
    SinArticulos := '';
    for i := 0 to High(Seleccion) do
    begin
      if Activar then
        try
          ValidarProyecto(Seleccion[i]);
        except
          on E: EValidacionPagina do
          begin
            MessageDlg_fza(Format(TextoConsultoria('Revise el elemento «%s».'),[Seleccion[i].Nombre]) +
              sLineBreak + E.Message, mtInformation, [mbOK], 0);
            Exit;
          end;
        end;
      Texto := Texto + sLineBreak + Seleccion[i].Nombre;
      if Activar and Seleccion[i].PromocionSinArticulos then
        SinArticulos := SinArticulos + sLineBreak + sLineBreak +
          Format(SAvisoPromocionSinArticulos, [Seleccion[i].Nombre]);
    end;
    // FZ-ISSUE-2298: sin artículos asignados se publicaba sin decir nada.
    Tipo := mtConfirmation;
    PorDefecto := mbYes;
    if SinArticulos <> '' then
    begin
      Tipo := mtWarning;
      PorDefecto := mbNo;
    end;
    if MessageDlg_fza(Accion + Texto + SinArticulos,
      Tipo, [mbYes, mbNo], 0, PorDefecto) = mrYes then
    begin
      try
        FRepo.CambiarPublicacion(Seleccion, Activar);
      except
        on E: EValidacionPagina do
          raise EValidacionBBDD.Create(E.Message);
      end;
      for i := 0 to High(FElementos) do
        for j := 0 to High(Seleccion) do
          if SameText(Seleccion[j].Id,FElementos[i].Id) then
          begin
            FElementos[i].Version := Seleccion[j].Version;
            FElementos[i].Publicada := Seleccion[j].Publicada;
            if i = FIndice then
            begin
              FPagina.Version := Seleccion[j].Version;
              FPagina.Publicada := Seleccion[j].Publicada;
            end;
          end;
      FCambioPublicado := True;
      ShowMessage_fza(TextoConsultoria('Publicación actualizada.'));
    end;
  end;
end;

procedure TConsultoriaTMS.EliminarPublicacion(Sender: TObject);
var
  aElegidos: TArray<TPaginaExtension>;
  bProyecto, bSinCambios: Boolean;
  sObjetivo: string;
begin
  if Length(FElementos) > 0 then
  begin
    bProyecto := (TMenuItem(Sender).Tag <> 0) or (Length(FElementos) = 1);
    FElementos[FIndice] := FPagina;
    if bProyecto then
    begin
      aElegidos := Copy(FElementos);
      sObjetivo := Format(TextoConsultoria('el proyecto «%s» completo'),
        [FGrupo]);
    end
    else
    begin
      aElegidos := [FPagina];
      sObjetivo := Format(TextoConsultoria('el elemento «%s»'),
        [FPagina.Nombre]);
    end;
    if MessageDlg_fza(Format(TextoConsultoria(
      '¿Eliminar definitivamente %s?'), [sObjetivo]) + sLineBreak +
      TextoConsultoria('Se retirará del menú y se borrará su diseño. ' +
        'Las tablas y sus registros se conservarán.'),
      mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes then
    begin
      if not bProyecto then
        RecogerCodigo;
      bSinCambios := EstadoEdicion = FUltimoGuardado;
      FRepo.Eliminar(FGrupo, FVersionProyecto, aElegidos, bProyecto);
      FCambioPublicado := True;
      if bProyecto then
      begin
        FProyectoEliminado := True;
        PostMessage(FVentanaEditor.Handle, WM_CLOSE, 0, 0);
      end
      else
      begin
        System.Delete(FElementos, FIndice, 1);
        FIndice := Min(FIndice, High(FElementos));
        FPagina := FElementos[FIndice];
        FPagina.Proyecto := FProyecto.Archivos.ToJSON;
        ActivarEntrada(FProyecto, FPagina);
        FProyecto.IDE.ActiveFile := FProyecto.IDE.MainUnit;
        if bSinCambios then
          FUltimoGuardado := EstadoEdicion;
        ActualizarTitulo;
      end;
    end;
  end;
end;

function TConsultoriaTMS.QuitarAccionSeleccionada: Boolean;
var
  oDisenador: TIDEFormDesigner;
begin
  oDisenador := FProyecto.IDE.Designer;
  Result := Assigned(oDisenador) and (oDisenador.ControlCount = 1) and
    (oDisenador.Component is TAction);
  if Result then
    QuitarAccionDisenada(oDisenador, TAction(oDisenador.Component));
end;

procedure TConsultoriaTMS.EliminarDelDiseno(Sender: TObject);
begin
  if not QuitarAccionSeleccionada and Assigned(FEliminarOriginal) then
    FEliminarOriginal(Sender);
end;

procedure TConsultoriaTMS.TeclaEliminarDelDiseno(var AMensaje: TMsg;
  var ATratado: Boolean);
var
  oDiseno: TIDEFormDesignControl;
begin
  if not ATratado and (AMensaje.message = WM_KEYDOWN) and
     (AMensaje.wParam = VK_DELETE) and (GetKeyState(VK_SHIFT) >= 0) and
     (GetKeyState(VK_MENU) >= 0) then
  begin
    oDiseno := FProyecto.IDE.DesignControl;
    if Assigned(oDiseno) and oDiseno.HandleAllocated and
       ((AMensaje.hwnd = oDiseno.Handle) or
        IsChild(oDiseno.Handle, AMensaje.hwnd)) then
      ATratado := QuitarAccionSeleccionada;
  end;
end;

procedure TConsultoriaTMS.CrearMenu(Sender: TObject);
var
  Editor: TIDEEditorForm;
  oEventos: TApplicationEvents;
  oElementos, oDiseno, oPublicacion, oPromociones, oAdministracion: TMenuItem;

  function Agregar(APadre: TMenuItem; const ATexto: string;
    AEvento: TNotifyEvent = nil; ATag: Integer = 0): TMenuItem;
  begin
    Result := TMenuItem.Create(Editor);
    Result.Caption := TextoConsultoria(ATexto);
    Result.Tag := ATag;
    Result.OnClick := AEvento;
    APadre.Add(Result);
  end;

begin
  Editor := Sender as TIDEEditorForm;
  FVentanaEditor := Editor;
  FreeAndNil(FRespuestasCierre);
  FRespuestasCierre := TDictionary<TIDEProjectFile, TIDEConfirmSaveType>.Create;
  FAlConsultarCierre := Editor.OnCloseQuery;
  Editor.OnCloseQuery := ConsultarCierreEditor;
  ActualizarTitulo;
  FAlCambiarArchivo := Editor.Engine.OnActiveFileChanged;
  Editor.Engine.OnActiveFileChanged := CambiarArchivo;
  HabilitarSeleccionColumnasConsultoria(Editor, CamposDeRejilla);
  InstalarEditorCodigoConsultoria(Editor, (Owner as TfrmBase).ParametrosApp);
  Editor.IDEActions.acNewForm.OnExecute := NuevoFormulario;
  Editor.IDEActions.acRun.OnExecute := EjecutarProyecto;
  Editor.IDEActions.acTraceInto.OnExecute := EjecutarPaso;
  Editor.IDEActions.acStepOver.OnExecute := EjecutarPaso;
  Editor.IDEActions.acRunTo.OnExecute := EjecutarPaso;
  oEventos := TApplicationEvents.Create(Editor);
  oEventos.OnMessage := TeclaEliminarDelDiseno;
  FEliminarOriginal := Editor.Delete1.OnClick;
  if not Assigned(FEliminarOriginal) and (Editor.Delete1.Action is TAction)
    then
    FEliminarOriginal := TAction(Editor.Delete1.Action).OnExecute;
  Editor.Delete1.OnClick := EliminarDelDiseno;
  Agregar(Editor.File1, 'Guardar borrador en la base', Guardar);
  Editor.Project1.Remove(Editor.SelectMainUnit1);

  Agregar(Editor.Project1, 'Guardar borrador', Guardar);
  Agregar(Editor.Project1, 'Datos y publicación…', Datos);

  oElementos := Agregar(Editor.Project1, 'Elementos');
  Agregar(oElementos, 'Elementos del proyecto…', Elementos);
  Agregar(oElementos, 'Añadir elemento…', NuevoElemento);

  oDiseno := Agregar(Editor.Project1, 'Diseño');
  Agregar(oDiseno, 'Diseñar pantalla…', DisenarPantalla);
  Agregar(oDiseno, 'Abrir diseño de ficha…', AbrirFichaDisenada);
  Agregar(oDiseno, 'Generar campos en la ficha', GenerarCampos);
  Agregar(oDiseno, 'Editor de idiomas…', IdiomasProyecto);
  oDiseno.Add(Editor.SelectMainUnit1);

  oPublicacion := Agregar(Editor.Project1, 'Publicación');
  Agregar(oPublicacion, 'Publicar elemento…', CambiarEstado, 1);
  Agregar(oPublicacion, 'Despublicar elemento…', CambiarEstado, 0);
  Agregar(oPublicacion, 'Publicar proyecto completo…', CambiarEstado, 3);
  Agregar(oPublicacion, 'Despublicar proyecto completo…', CambiarEstado, 2);

  oPromociones := Agregar(Editor.Project1, 'Promociones');
  Agregar(oPromociones, 'Programar promoción del TPV…', ProgramarPromocion);
  Agregar(oPromociones, 'Asignar artículos a la promoción…',
    AsignarArticulosPromocion);

  oAdministracion := Agregar(Editor.Project1, 'Administración');
  Agregar(oAdministracion, 'Eliminar elemento…', EliminarPublicacion, 0);
  Agregar(oAdministracion, 'Eliminar proyecto completo…', EliminarPublicacion, 1);

  Agregar(Editor.Project1, 'Ayuda de programación…', AyudaProgramacion);
  Agregar(Editor.Project1, 'Enlazar tablas y vistas…', AyudaEnlaces);
  if FMostrarDatosAlAbrir then
  begin
    FMostrarDatosAlAbrir := False;
    Editor.OnActivate := MostrarDatosIniciales;
  end;
end;

procedure TConsultoriaTMS.NuevoFormulario(Sender: TObject);
begin
  FProyecto.IDE.NewFormUnit(slPascal);
end;

procedure TConsultoriaTMS.CamposDeRejilla(AVista: TcxGridDBTableView;
  ACampos: TStrings);
var
  oDetalle: TDetallePagina;
  i: Integer;
begin
  if SameText(AVista.Name, 'cxGrdDBTabPrin') and (FPagina.Origen <> '') then
    FRepo.Columnas(FPagina.Tipo, FPagina.Origen, ACampos)
  else
    for i := 0 to High(FPagina.Detalles) do
      if SameText(AVista.Name, 'tvDetalle' + IntToStr(i + 1)) then
      begin
        oDetalle := FPagina.Detalles[i];
        oDetalle.Campos := '';
        FRepo.ColumnasDetalleDiseno(oDetalle, ACampos);
        Break;
      end;
end;

procedure TConsultoriaTMS.MostrarVistaPrevia;
var
  oPagina: TPaginaExtension;
begin
  oPagina := FPagina;
  LeerListaDisenada(oPagina, FProyecto.Archivos);
  AplicarUnidades(oPagina, FProyecto.Archivos, FRepo);
  PrevisualizarMantenimientoConsultoria(Owner, FVentanaEditor, oPagina,
    FProyecto.IDE);
end;

procedure TConsultoriaTMS.EjecutarProyecto(Sender: TObject);
begin
  if FPagina.EsMantenimientoCompleto and not FProyecto.Motor.Running then
  begin
    RecogerCodigo;
    MostrarVistaPrevia;
  end
  else
    FProyecto.IDE.RunProject;
end;

procedure TConsultoriaTMS.EjecutarPaso(Sender: TObject);
begin
  if FPagina.EsMantenimientoCompleto and not FProyecto.Motor.Running then
    EjecutarProyecto(Sender)
  else if Sender = FVentanaEditor.IDEActions.acTraceInto then
    FProyecto.IDE.DebugTraceInto
  else if Sender = FVentanaEditor.IDEActions.acStepOver then
    FProyecto.IDE.DebugStepOver
  else
    FProyecto.IDE.DebugRunToLine;
end;

procedure TConsultoriaTMS.AyudaProgramacion(Sender: TObject);
var
  sTema, sUnidad: string;
begin
  sUnidad := '';
  if Assigned(FProyecto.IDE.ActiveFile) then
    sUnidad := FProyecto.IDE.ActiveFile.UnitName;
  if FPagina.EsPromocionTpv or SameText(sUnidad, UnidadPromocionTpv) then
    sTema := 'promociones'
  else if (sUnidad <> '') and SameText(sUnidad, FPagina.Selectores) then
    sTema := 'selectores'
  else if (sUnidad <> '') and SameText(sUnidad, FPagina.AntesGuardar) then
    sTema := 'registro'
  else
    sTema := '';
  AbrirAyudaConsultoria(FVentanaEditor.Handle, FVentanaEditor, sTema);
end;

procedure TConsultoriaTMS.AyudaEnlaces(Sender: TObject);
begin
  AbrirAyudaConsultoria(FVentanaEditor.Handle, FVentanaEditor,
    'enlaces-consultoria');
end;

procedure TConsultoriaTMS.AsignarArticulosPromocion(Sender: TObject);
begin
  RecogerCodigo;
  if not FPagina.EsPromocionTpv then
    raise EValidacionBBDD.Create(TextoConsultoria(
      'Abra primero Programar promoción del TPV…'));
  EditarArticulosPromocion(FVentanaEditor, FRepo, FPagina);
end;

procedure TConsultoriaTMS.ProgramarPromocion(Sender: TObject);
var
  oArchivo: TIDEProjectFile;
  sArchivo: string;
begin
  RecogerCodigo;
  if (Length(FElementos) = 0) and not ConfigurarElemento then
    Exit;
  if (FPagina.Clase <> 'Funcionalidad') or (FPagina.Origen <> '') or
    (FPagina.Mantenimiento <> '') then
    raise EValidacionBBDD.Create(TextoConsultoria(
      'Elija una funcionalidad sin origen ni mantenimiento asociado.'));
  sArchivo := LowerCase(UnidadPromocionTpv) + '.psc';
  if FProyecto.Archivos.GetValue(sArchivo) = nil then
  begin
    FPagina.LimitarArticulosPromocion := True;
    FProyecto.Archivos.AddPair(sArchivo, 'begin' + sLineBreak +
      '  Promocion.Grupos(4, 1, 100, ' + QuotedStr('') +
      ', False);' + sLineBreak + 'end.' + sLineBreak);
  end;
  oArchivo := FProyecto.IDE.Files.FindByUnitName(UnidadPromocionTpv);
  if not Assigned(oArchivo) then
    oArchivo := FProyecto.IDE.OpenFile(
      IncludeTrailingPathDelimiter(FProyecto.IDE.BasePath) + sArchivo);
  if Assigned(oArchivo) then
  begin
    FPagina.Entrada := UnidadPromocionTpv;
    FProyecto.IDE.ActiveFile := oArchivo;
    RecogerCodigo;
  end;
end;

procedure TConsultoriaTMS.AbrirUnidadPantalla;
var
  oArchivo: TIDEProjectFile;
begin
  oArchivo := FProyecto.IDE.Files.FindByUnitName(FPagina.UnidadPantalla);
  if not Assigned(oArchivo) then
    oArchivo := FProyecto.IDE.OpenFile(
      IncludeTrailingPathDelimiter(FProyecto.IDE.BasePath) +
      FPagina.UnidadPantalla + '.psc');
  if Assigned(oArchivo) then
    FProyecto.IDE.ActiveFile := oArchivo;
end;

procedure TConsultoriaTMS.AbrirFichaDisenada(Sender: TObject);
var
  oArchivo: TIDEProjectFile;
begin
  oArchivo := FProyecto.IDE.Files.FindByUnitName('Ficha');
  if Assigned(oArchivo) and oArchivo.IsForm then
  begin
    oArchivo.ViewMode := vmForm;
    FProyecto.IDE.ActiveFile := oArchivo;
  end;
end;

procedure TConsultoriaTMS.ActualizarDisenoPantalla(AOrdenLista: Boolean);
var
  oDiseno: TDisenoPantallaConsultoria;
  oArchivo: TIDEProjectFile;
  oFlujo: TStringStream;
  sUnidad, sArchivo, sTexto, sAntes: string;
  iCuenta: Integer;
begin
  sUnidad := FPagina.UnidadPantalla;
  sAntes := ArchivoPantalla(FProyecto.Archivos, sUnidad);
  if sUnidad = '' then
  begin
    sUnidad := 'Pantalla';
    iCuenta := 1;
    while FProyecto.Archivos.GetValue(LowerCase(sUnidad) + '.psc') <> nil do
    begin
      Inc(iCuenta);
      sUnidad := 'Pantalla' + IntToStr(iCuenta);
    end;
    FPagina.UnidadPantalla := sUnidad;
  end;
  oDiseno := TDisenoPantallaConsultoria.Crear(nil, sAntes);
  try
    oDiseno.Generar(FPagina, FRepo, AOrdenLista);
    sTexto := oDiseno.Guardar;
  finally
    oDiseno.Free;
  end;
  sArchivo := LowerCase(sUnidad);
  if sTexto <> sAntes then
  begin
    FProyecto.Archivos.RemovePair(sArchivo + '.sfm').Free;
    FProyecto.Archivos.AddPair(sArchivo + '.sfm', sTexto);
    if FProyecto.Archivos.GetValue(sArchivo + '.psc') = nil then
      FProyecto.Archivos.AddPair(sArchivo + '.psc',
        '{$FORM T' + sUnidad + ', ' + sUnidad + '.sfm}' + sLineBreak +
        'uses Classes, Forms;' + sLineBreak + 'begin' + sLineBreak +
        'end.' + sLineBreak);
    oArchivo := FProyecto.IDE.Files.FindByUnitName(sUnidad);
    if Assigned(oArchivo) then
    begin
      FProyecto.IDE.ActiveFile := oArchivo;
      if Assigned(FProyecto.IDE.Designer) then
      begin
        FProyecto.IDE.Designer.UnselectAll;
        oFlujo := TStringStream.Create(sTexto, TEncoding.UTF8);
        try
          FProyecto.IDE.Designer.LoadFromStream(oFlujo, dfmText);
          FProyecto.IDE.NotifyDesignerChange(TextoConsultoria(
            'Diseñar pantalla…'));
        finally
          oFlujo.Free;
        end;
      end;
    end;
  end;
  AbrirUnidadPantalla;
  RecogerCodigo;
end;

procedure TConsultoriaTMS.DisenarPantalla(Sender: TObject);
begin
  RecogerCodigo;
  if not FPagina.EsMantenimientoCompleto or (FPagina.Origen = '') then
    raise EValidacionBBDD.Create(TextoConsultoria(
      'Elija un origen y la presentación Mantenimiento completo.'));
  if Pos(': TColorFilasConsultoria', ArchivoPantalla(FProyecto.Archivos,
    FPagina.UnidadPantalla)) = 0 then
    ActualizarDisenoPantalla(False)
  else
    AbrirUnidadPantalla;
end;

// Coloca en el formulario Ficha un rótulo y un editor de datos por cada
// campo elegido que aún no lo tiene. El diseñador se cierra y vuelve a
// abrirse para leer el formulario cambiado.
procedure TConsultoriaTMS.GenerarCampos(Sender: TObject);
const
  CLAVE_FICHA = 'ficha.sfm';
var
  oTipos, oRotulos: TStringList;
  oFormulario: TJSONValue;
  sNuevo: string;
  iAnadidos: Integer;
  bReorganizado: Boolean;
  oPagina: TPaginaExtension;
  oReferencia: TReferenciaPagina;
  sErrorSelector: string;
begin
  RecogerCodigo;
  oFormulario := FProyecto.Archivos.GetValue(CLAVE_FICHA);
  // El selector se declara en su unidad de script: hay que ejecutarla
  // para saber qué campo lleva desplegable. Al diseñar aún no se ha hecho.
  oPagina := FPagina;
  sErrorSelector := '';
  try
    AplicarUnidades(oPagina, FProyecto.Archivos, FRepo);
  except
    on E: Exception do
      sErrorSelector := E.Message;
  end;
  if sErrorSelector <> '' then
    ShowMessage_fza(TextoConsultoria('Revise la unidad de selectores.') +
      sLineBreak + sErrorSelector)
  else if (FPagina.Origen = '') or (FPagina.Tipo = Procedimiento) then
    ShowMessage_fza(TextoConsultoria(
      'Elija antes una tabla o vista en Proyecto > Datos y publicación.'))
  else if not (oFormulario is TJSONString) then
    ShowMessage_fza(TextoConsultoria(
      'El proyecto no tiene el formulario Ficha.'))
  else
  begin
    oTipos := TStringList.Create;
    oRotulos := TStringList.Create;
    try
      FRepo.TiposColumnas(FPagina.Origen, oTipos);
      // No se genera panel para las líneas de detalle: sin él siguen al
      // pie de la ficha, en pestañas y con su divisor. Quien las quiera
      // dentro del diseño coloca un control llamado pnlDetalleN.
      // Como en la ficha automática: un campo con selector y sin rótulo
      // propio toma el del selector.
      oRotulos.Text := FPagina.RotulosLista;
      for oReferencia in oPagina.Referencias do
        if oRotulos.Values[oReferencia.Campo] = '' then
          oRotulos.Values[oReferencia.Campo] := oReferencia.Etiqueta;
      sNuevo := GenerarCamposFicha(oFormulario.Value, FPagina.Campos,
        FPagina.RotulosFicha, oRotulos.Text,
        oPagina.CamposConSelector, oTipos, iAnadidos, bReorganizado);
    finally
      oRotulos.Free;
      oTipos.Free;
    end;
    if (iAnadidos = 0) and not bReorganizado then
      ShowMessage_fza(TextoConsultoria(
        'Todos los campos elegidos tienen ya su editor en la ficha.'))
    else
    begin
      FProyecto.Archivos.RemovePair(CLAVE_FICHA).Free;
      FProyecto.Archivos.AddPair(CLAVE_FICHA, sNuevo);
      FPagina.Proyecto := FProyecto.Archivos.ToJSON;
      FRegenerar := True;
      if iAnadidos = 0 then
        ShowMessage_fza(TextoConsultoria(
          'La ficha se ha reorganizado para editarla con comodidad. ' +
          'El diseñador se abrirá de nuevo.'))
      else
        ShowMessage_fza(Format(TextoConsultoria(
          'Se han añadido %d campos a la ficha. El diseñador se abrirá de ' +
          'nuevo. Use Proyecto > Diseño > Abrir diseño de ficha.'),
          [iAnadidos]));
      PostMessage(FVentanaEditor.Handle, WM_CLOSE, 0, 0);
    end;
  end;
end;

procedure CargarPlantillaProyecto(const Recurso: string;
  out Elementos: TArray<TPaginaExtension>);
var
  Ejemplo, Archivos: TJSONObject;
  Par: TJSONPair;
  Paginas: TJSONArray;
  Idiomas: TJSONObject;
  Proyecto: string;
  i: Integer;
begin
  Ejemplo := TJSONObject.ParseJSONValue(TextoPlantilla(Recurso))
    as TJSONObject;
  try
    Archivos := TJSONObject.ParseJSONValue(Plantilla(False)) as TJSONObject;
    try
      for Par in Ejemplo.GetValue<TJSONObject>('archivos') do
      begin
        Archivos.RemovePair(Par.JsonString.Value).Free;
        Archivos.AddPair(Par.JsonString.Value, TextoPlantilla(Par.JsonValue.Value));
      end;
      Idiomas := CatalogoProyecto(Archivos);
      for Par in Ejemplo.GetValue<TJSONObject>('idiomas') do
        Idiomas.AddPair(Par.JsonString.Value,
          Par.JsonValue.Clone as TJSONValue);
      Proyecto := Archivos.ToJSON;
    finally
      Archivos.Free;
    end;
    Paginas := Ejemplo.GetValue<TJSONArray>('elementos');
    SetLength(Elementos, Paginas.Count);
    for i := 0 to High(Elementos) do
    begin
      Elementos[i] := TPaginaExtension.Leer('', Paginas.Items[i].ToJSON, 0);
      Elementos[i].Proyecto := Proyecto;
      Elementos[i].Nombre := TextoConsultoria(Elementos[i].Nombre);
    end;
  finally
    Ejemplo.Free;
  end;
end;

// El rótulo cambia con el idioma: el botón se mide con el texto que muestra.
function AnchoBotonRotulo(F: TfrmBase; const Rotulo: string;
  Minimo: Integer): Integer;
begin
  F.Canvas.Font.Assign(F.Font);
  Result := F.Canvas.TextWidth(Rotulo) + F.ScaleValue(32);
  if Result < Minimo then
    Result := Minimo;
end;

// FZ-ISSUE-2116: qué se está aplicando en caja, sin abrir cada proyecto.
procedure ListarPromocionesPublicadas(ARepo: TRepositorioPaginas;
  ALista: TStrings);
var
  rPromocion: TPaginaExtension;
  sArticulos, sNombre, sProyecto, sVigencia: string;
begin
  for rPromocion in ARepo.PromocionesTpvPublicadas do
  begin
    if rPromocion.PromocionSinArticulos then
      sArticulos := SPromocionNingunArticulo
    else if rPromocion.LimitarArticulosPromocion then
      sArticulos := Format(SPromocionNumeroArticulos,
        [Length(rPromocion.ArticulosPromocion.Split([',']))])
    else
      sArticulos := SPromocionTodosArticulos;
    sProyecto := rPromocion.Grupo;
    if sProyecto = '' then
      sProyecto := rPromocion.Nombre;
    // FZ-ISSUE-2456: la que empieza otro día no se aplica todavía.
    sNombre := rPromocion.Nombre;
    sVigencia := VigenciaPromocion(rPromocion.Proyecto, Date);
    if sVigencia <> '' then
      sNombre := sNombre + ' (' + sVigencia + ')';
    ALista.Add(Format(SDetallePromocionPublicada,
      [sNombre, sProyecto, sArticulos]));
  end;
  if ALista.Count = 0 then
    ALista.Add(SInfoSinPromocionesPublicadas);
end;

function ElegirProyecto(AOwner: TComponent; Repo: TRepositorioPaginas;
  out P: TPaginaExtension; out Elementos: TArray<TPaginaExtension>): Boolean;
var
  F: TfrmBase;
  Lista: TcxComboBox;
  Rotulo: TcxLabel;
  Promociones: TcxListBox;
  Abrir, Cancelar, Nueva: TcxButton;
  Paginas: TArray<TPaginaExtension>;
  Ayuda: TPaginaExtension;
  Estado, RotuloAbrir, RotuloCancelar: string;
  Grupos: TStringList;
  InicioBorradores: Integer;
  i, Margen, Hueco, AnchoAbrir, AnchoCancelar, AnchoNueva: Integer;
  AnchoBotones, Respuesta: Integer;

  procedure CargarProyectos;
  var
    Borrador: TPaginaExtension;
    Nombre: string;
  begin
    Paginas := Repo.Borradores;
    Grupos.Clear;
    while Lista.Properties.Items.Count > InicioBorradores do
      Lista.Properties.Items.Delete(InicioBorradores);
    for Borrador in Paginas do
    begin
      Nombre := Borrador.Grupo;
      if Nombre = '' then
        Nombre := Borrador.Nombre;
      if Grupos.IndexOf(Nombre) < 0 then
      begin
        Grupos.Add(Nombre);
        Lista.Properties.Items.Add(Nombre);
      end;
    end;
    Lista.ItemIndex := 0;
    Promociones.Items.Clear;
    ListarPromocionesPublicadas(Repo, Promociones.Items);
  end;

begin
  F := TfrmBase.Create(AOwner);
  Grupos := TStringList.Create;
  try
    F.Caption := TextoConsultoria('Biblioteca de consultoría');
    F.BorderStyle := bsDialog;
    F.Position := poScreenCenter;
    RotuloAbrir := TextoConsultoria('Abrir en el diseñador');
    RotuloCancelar := TextoConsultoria('Cancelar');
    Margen := F.ScaleValue(12);
    Hueco := F.ScaleValue(8);
    AnchoAbrir := AnchoBotonRotulo(F, RotuloAbrir, F.ScaleValue(115));
    AnchoCancelar := AnchoBotonRotulo(F, RotuloCancelar,
      F.ScaleValue(120));
    AnchoNueva := AnchoBotonRotulo(F, SBotonNuevaPromocion,
      F.ScaleValue(115));
    AnchoBotones := AnchoNueva + 2 * Hueco + AnchoAbrir + AnchoCancelar +
      2 * Margen;
    F.ClientWidth := F.ScaleValue(640);
    if F.ClientWidth < AnchoBotones then
      F.ClientWidth := AnchoBotones;
    F.ClientHeight := F.ScaleValue(230);
    Lista := TcxComboBox.Create(F);
    Lista.Parent := F;
    Lista.SetBounds(Margen, F.ScaleValue(12), F.ClientWidth - 2 * Margen,
      F.ScaleValue(28));
    Lista.Properties.DropDownListStyle := lsFixedList;
    Lista.Properties.Items.Add(TextoConsultoria('Nueva consultoría'));
    Lista.Properties.Items.Add(TextoConsultoria('Plantilla de aprendizaje · lista, ficha y selector'));
    Lista.Properties.Items.Add(TextoConsultoria('Plantilla de Clientes · llamadas y medidas'));
    Lista.Properties.Items.Add(TextoConsultoria(
      'Plantilla de canales de venta · monitor de cola'));
    InicioBorradores := Lista.Properties.Items.Count;
    Rotulo := TcxLabel.Create(F);
    Rotulo.Parent := F;
    Rotulo.Transparent := True;
    Rotulo.Left := Margen;
    Rotulo.Top := F.ScaleValue(52);
    Rotulo.Caption := SCaptionPromocionesPublicadas;
    Promociones := TcxListBox.Create(F);
    Promociones.Parent := F;
    Promociones.SetBounds(Margen, F.ScaleValue(74),
      F.ClientWidth - 2 * Margen, F.ScaleValue(96));
    Promociones.TabStop := False;
    CargarProyectos;
    Nueva := TcxButton.Create(F);
    Nueva.Parent := F;
    Nueva.SetBounds(Margen, F.ScaleValue(182), AnchoNueva, F.ScaleValue(33));
    Nueva.Caption := SBotonNuevaPromocion;
    Nueva.ModalResult := mrRetry;
    Abrir := TcxButton.Create(F);
    Abrir.Parent := F;
    Abrir.SetBounds(
      F.ClientWidth - Margen - AnchoCancelar - Hueco - AnchoAbrir,
      F.ScaleValue(182), AnchoAbrir, F.ScaleValue(33));
    Abrir.Caption := RotuloAbrir;
    Abrir.Default := True;
    Abrir.ModalResult := mrOk;
    Cancelar := TcxButton.Create(F);
    Cancelar.Parent := F;
    Cancelar.SetBounds(F.ClientWidth - Margen - AnchoCancelar,
      F.ScaleValue(182), AnchoCancelar, F.ScaleValue(33));
    Cancelar.Caption := RotuloCancelar;
    Cancelar.Cancel := True;
    Cancelar.ModalResult := mrCancel;
    // FZ-ISSUE-2115: el asistente crea la promoción sin pasar por el
    // diseñador y vuelve aquí con la lista al día.
    repeat
      Respuesta := F.ShowModal;
      if (Respuesta = mrRetry) and
        CrearPromocionConAsistente(AOwner, Repo, Plantilla(False)) then
        CargarProyectos;
    until Respuesta <> mrRetry;
    Result := Respuesta = mrOk;
    if Result then
      if Lista.ItemIndex in [2, 3] then
      begin
        if Lista.ItemIndex = 2 then
          CargarPlantillaProyecto('CONS_CLIENTES', Elementos)
        else
          CargarPlantillaProyecto('CONS_CANALES', Elementos);
        P := Elementos[0];
      end
      else if Lista.ItemIndex >= InicioBorradores then
      begin
        Estado := Grupos[Lista.ItemIndex - InicioBorradores];
        for i := 0 to High(Paginas) do
          if SameText(Paginas[i].Grupo,Estado) or
            ((Paginas[i].Grupo='') and SameText(Paginas[i].Nombre,Estado)) then
            Elementos := Elementos + [Paginas[i]];
        P := Elementos[0];
      end
      else
      begin
        P := Default(TPaginaExtension);
        P.Tipo := Tabla;
        P.Clase := 'Pantalla';
        P.Entrada := 'Inicio';
        P.AntesGuardar := 'AntesGuardar';
        P.Selectores := 'Selectores';
        P.Menu := True;
        P.Proyecto := Plantilla(Lista.ItemIndex = 1);
        if Lista.ItemIndex = 1 then
        begin
          P.Nombre := TextoConsultoria('Pantalla de ejemplo');
          Ayuda := P;
          Ayuda.Nombre := TextoConsultoria('Ayuda del proyecto');
          Ayuda.Clase := 'Funcionalidad';
          Ayuda.Entrada := 'Ayuda';
          Ayuda.Selectores := '';
          Ayuda.AntesGuardar := '';
          Elementos := [P,Ayuda];
        end;
      end;
  finally
    Grupos.Free;
    F.Free;
  end;
end;

function EditarConsultoriaTMS(AOwner: TComponent;
  Repo: TRepositorioPaginas): Boolean;
var
  Sesion: TConsultoriaTMS;
  P: TPaginaExtension;
  Elementos: TArray<TPaginaExtension>;
  Reabrir: Boolean;
begin
  Result := False;
  if not Repo.PuedeDisenar then
    raise EInvalidOpException.Create(TextoConsultoria('Falta el permiso de diseño.'));
  if ElegirProyecto(AOwner, Repo, P, Elementos) then
  begin
    Sesion := TConsultoriaTMS.Create(AOwner);
    try
      Sesion.FRepo := Repo;
      if P.Proyecto = '' then
        P.Proyecto := Plantilla(False);
      Sesion.FPagina := P;
      Sesion.FElementos := Elementos;
      // Solo «Nueva consultoría» empieza sin elementos.
      Sesion.FMostrarDatosAlAbrir := Length(Elementos) = 0;
      Sesion.FGrupo := P.Grupo;
      Sesion.FVersionProyecto := Repo.VersionProyecto(P.Grupo);
      repeat
        Reabrir := False;
        Sesion.AbrirMotor(True);
        // FZ-ISSUE-2723. Comparar el JSON en el mismo formato que al
        // salir. Al reabrir se conservan los cambios aún sin guardar.
        if Sesion.FUltimoGuardado = '' then
        begin
          Sesion.FPagina.Proyecto := Sesion.FProyecto.Archivos.ToJSON;
          Sesion.FUltimoGuardado := Sesion.EstadoEdicion;
        end;
        Sesion.FProyecto.Ejecutar(True);
        Sesion.FVentanaEditor := nil;
        Sesion.FPagina.Proyecto := Sesion.FProyecto.Archivos.ToJSON;
        if Sesion.FRegenerar then
        begin
          // «Generar campos en la ficha» cambió el formulario guardado.
          Sesion.FRegenerar := False;
          FreeAndNil(Sesion.FPropietario);
          FreeAndNil(Sesion.FProyecto);
          Reabrir := True;
        end
        else
        if not Sesion.FProyectoEliminado and
          (Sesion.EstadoEdicion <> Sesion.FUltimoGuardado) and
          (MessageDlg_fza(TextoConsultoria('¿Guardar los cambios como borrador en la base?'),
            mtConfirmation,[mbYes,mbNo],0) = mrYes) then
          try
            Sesion.GuardarConjunto;
          except
            on E: EAbort do
            begin
              FreeAndNil(Sesion.FPropietario);
              FreeAndNil(Sesion.FProyecto);
              Reabrir := True;
            end;
          end;
      until not Reabrir;
      Result := Sesion.FCambioPublicado;
    finally
      Sesion.Free;
    end;
  end;
end;

function MontarConsultoriaTMS(Contenedor: TWinControl; Repo: TRepositorioPaginas;
  const P: TPaginaExtension; EnFicha: Boolean; const Clave: Variant;
  Parametros: TStrings): TComponent;
var
  Sesion: TConsultoriaTMS;
begin
  if P.Proyecto = '' then
    Result := TPanelPagina.Montar(Contenedor,Repo,P,EnFicha,Clave,Parametros)
  else
  begin
    Sesion := TConsultoriaTMS.Create(Contenedor);
    try
      Sesion.FRepo := Repo;
      Sesion.FPagina := P;
      Sesion.FContenedor := Contenedor;
      Sesion.FEnFicha := EnFicha;
      Sesion.FClave := Clave;
      Sesion.FParametros := Parametros;
      Sesion.AbrirMotor(False);
      Sesion.FProyecto.Ejecutar(False);
      if Assigned(Sesion.FFormulario) then
      begin
        Sesion.FFormulario.BorderStyle := bsNone;
        Sesion.FFormulario.Parent := Contenedor;
        Sesion.FFormulario.Align := alClient;
        Sesion.FFormulario.Show;
      end;
      Result := Sesion;
    except
      Sesion.Free;
      raise;
    end;
  end;
end;

procedure TConsultoriaTMS.PrepararDepuracion(AOrigen: TIDEEngine);
var
  oOrigen, oDestino: TIDEProjectFile;
  i, j: Integer;
begin
  if Assigned(AOrigen) then
  begin
    for i := 0 to AOrigen.Files.Count - 1 do
    begin
      oOrigen := AOrigen.Files[i];
      oDestino := FProyecto.IDE.Files.FindByUnitName(oOrigen.UnitName);
      // La vista previa sustituye la unidad de entrada por un lanzador.
      if Assigned(oDestino) and (oDestino <> FProyecto.IDE.MainUnit) then
        for j := 0 to oOrigen.Script.Breaks.Count - 1 do
          if not oOrigen.Script.Breaks[j].AutoDestroy then
            oDestino.Script.Breaks.Add.Line := oOrigen.Script.Breaks[j].Line;
    end;
    FProyecto.Motor.OnDebugHook := PausaVistaPrevia;
    FProyecto.Motor.OnRunningChanged := CambioEjecucionDepuracion;
  end;
end;

procedure TConsultoriaTMS.OrdenDepuracion(Sender: TObject);
begin
  if Sender = FVentanaDepuracion.IDEActions.acTraceInto then
    FProyecto.Motor.DebugTraceIntoLine
  else if Sender = FVentanaDepuracion.IDEActions.acStepOver then
    FProyecto.Motor.DebugStepOverLine
  else if Sender = FVentanaDepuracion.IDEActions.acRunTo then
    FProyecto.Motor.DebugRunToLine(FVentanaDepuracion.IDEMemo1.CurY + 1)
  else if Sender = FVentanaDepuracion.IDEActions.acReturn then
    FProyecto.Motor.DebugRunUntilReturn
  else if Sender = FVentanaDepuracion.IDEActions.acReset then
    FProyecto.Motor.Halt
  else
  begin
    OcultarDepuracion;
    FProyecto.Motor.Paused := False;
  end;
end;

procedure TConsultoriaTMS.CerrarDepuracion(Sender: TObject;
  var APuedeCerrar: Boolean);
begin
  APuedeCerrar := False;
  FProyecto.Motor.Halt;
end;

procedure TConsultoriaTMS.CambioEjecucionDepuracion(Sender: TObject);
begin
  if not FProyecto.Motor.Running then
    OcultarDepuracion;
end;

procedure TConsultoriaTMS.OcultarDepuracion;
var
  bRecuperarFoco: Boolean;
begin
  if FDepuracionVisible then
  begin
    FDepuracionVisible := False;
    bRecuperarFoco := GetActiveWindow = FVentanaDepuracion.Handle;
    try
      EnableTaskWindows(FVentanasBloqueadas);
      FVentanasBloqueadas := nil;
      FVentanaDepuracion.Hide;
      if bRecuperarFoco and IsWindow(FVentanaAnterior) then
        SetActiveWindow(FVentanaAnterior);
    finally
      Application.ModalFinished;
    end;
  end;
end;

procedure TConsultoriaTMS.PausaVistaPrevia(Sender: TObject);
var
  oArchivo: TIDEProjectFile;
  oAnfitrion: TCustomForm;
  iLinea: Integer;
begin
  oArchivo := FProyecto.IDE.Files.FindByScript(
    FProyecto.Motor.CurrentDebugScript);
  if Assigned(oArchivo) then
  begin
    if not Assigned(FVentanaDepuracion) then
    begin
      FVentanaDepuracion := TIDEEditorForm.Create(nil, True);
      FVentanaDepuracion.AttachEngine(FProyecto.IDE);
      TMenusScripter.VincularAccionesEditor(FVentanaDepuracion);
      FVentanaDepuracion.Caption := 'ViraCash | ' +
        TextoConsultoria('Depuración de la vista previa');
      FVentanaDepuracion.PopupMode := pmExplicit;
      oAnfitrion := GetParentForm(FContenedor);
      FVentanaDepuracion.PopupParent := oAnfitrion;
      FVentanaDepuracion.WindowState := wsMaximized;
      FVentanaDepuracion.OnCloseQuery := CerrarDepuracion;
      FVentanaDepuracion.File1.Visible := False;
      FVentanaDepuracion.Project1.Visible := False;
      FVentanaDepuracion.IDEActions.acCompile.Visible := False;
      FVentanaDepuracion.IDEActions.acRun.OnExecute := OrdenDepuracion;
      FVentanaDepuracion.IDEActions.acTraceInto.OnExecute := OrdenDepuracion;
      FVentanaDepuracion.IDEActions.acStepOver.OnExecute := OrdenDepuracion;
      FVentanaDepuracion.IDEActions.acRunTo.OnExecute := OrdenDepuracion;
      FVentanaDepuracion.IDEActions.acReturn.OnExecute := OrdenDepuracion;
      FVentanaDepuracion.IDEActions.acReset.OnExecute := OrdenDepuracion;
      if oAnfitrion is TfrmBase then
        InstalarEditorCodigoConsultoria(FVentanaDepuracion,
          TfrmBase(oAnfitrion).ParametrosApp, True)
      else
        InstalarEditorCodigoConsultoria(FVentanaDepuracion, nil, True);
    end;
    oArchivo.ViewMode := vmUnit;
    FProyecto.IDE.ActiveFile := oArchivo;
    iLinea := LineNumberFromInstruction(
      FProyecto.Motor.CurrentScript.VirtualMachine.NextInstruction);
    FVentanaDepuracion.IDEMemo1.ReadOnly := True;
    FVentanaDepuracion.IDEMemo1.ActiveLineSettings.ShowActiveLine := True;
    FVentanaDepuracion.IDEMemo1.ActiveLine := iLinea;
    FVentanaDepuracion.IDEMemo1.CurY := iLinea;
    if not FDepuracionVisible then
    begin
      FVentanaAnterior := GetActiveWindow;
      Application.ModalStarted;
      FDepuracionVisible := True;
      try
        FVentanasBloqueadas := DisableTaskWindows(FVentanaDepuracion.Handle);
        FVentanaDepuracion.Show;
      except
        OcultarDepuracion;
        raise;
      end;
    end;
    while FProyecto.Motor.Paused and not Application.Terminated do
      Application.HandleMessage;
    if Application.Terminated then
      FProyecto.Motor.Halt;
  end
  else
    FProyecto.Motor.Paused := False;
end;

function MontarFichaTMS(Contenedor: TWinControl; Repo: TRepositorioPaginas;
  const P: TPaginaExtension; ADatos: TDataSet;
  out Ficha: TCustomForm; AMostrar: Boolean;
  AOrigenDepuracion: TIDEEngine): TComponent;
var
  Sesion: TConsultoriaTMS;
  oPanelCampos: TComponent;
  iAlto: Integer;
begin
  Result := nil;
  Ficha := nil;
  if P.Proyecto <> '' then
  begin
    Sesion := TConsultoriaTMS.Create(Contenedor);
    try
      Sesion.FRepo := Repo;
      Sesion.FPagina := P;
      Sesion.FContenedor := Contenedor;
      Sesion.FDatosAcciones := ADatos;
      Sesion.AbrirMotor(False);
      if Sesion.FProyecto.Archivos.GetValue('ficha.sfm') = nil then
        Sesion.Free
      else
      begin
        // Solo interesa el formulario: la unidad de entrada del proyecto
        // abriría la lista, que aquí la pone el mantenimiento.
        Sesion.FProyecto.IDE.MainUnit.Script.SourceCode.Text :=
          'uses Forms, Ficha;' + sLineBreak +
          'begin TFicha.Create(Propietario); end.';
        Sesion.PrepararDepuracion(AOrigenDepuracion);
        Sesion.FProyecto.Ejecutar(False);
        Ficha := Sesion.FPropietario.Components[0] as TCustomForm;
        Sesion.PrepararAcciones(Ficha);
        Ficha.BorderStyle := bsNone;
        Ficha.Parent := Contenedor;
        Ficha.Align := alClient;
        if AMostrar then
        begin
          AjustarRotulosGenerados(Ficha, Ficha);
          oPanelCampos := Ficha.FindComponent('pnlCampos');
          if (oPanelCampos is TPanel) and
             (TPanel(oPanelCampos).Parent = Ficha) then
          begin
            AjustarRotulosGenerados(Ficha, TPanel(oPanelCampos));
            iAlto := AltoControlesFicha(TPanel(oPanelCampos));
            if (TPanel(oPanelCampos).Align = alClient) and
               (iAlto > TPanel(oPanelCampos).ClientHeight) then
            begin
              TPanel(oPanelCampos).Align := alTop;
              TPanel(oPanelCampos).ClientHeight := iAlto;
            end;
          end;
          // Cambiar BorderStyle a bsNone desactiva el scroll de la VCL.
          TAccesoFichaConsultoria(Ficha).AutoScroll := True;
          Ficha.Show;
        end
        else
          Ficha.Hide;
        Result := Sesion;
      end;
    except
      Ficha := nil;
      Sesion.Free;
      raise;
    end;
  end;
end;

procedure MontarPantallaTMS(Contenedor: TWinControl;
  Repo: TRepositorioPaginas; const P: TPaginaExtension; ADatos: TDataSet;
  AOrigenDepuracion: TIDEEngine);
var
  oSesion: TConsultoriaTMS;
  oArchivo: TIDEProjectFile;
  oPantalla: TCustomForm;
  oBoton: TcxButton;
  oPadre: TWinControl;
  aAnclajes: TAnchors;
  rBoton: TRect;
  sUnidad, sClase: string;
begin
  oSesion := TConsultoriaTMS.Create(Contenedor);
  try
    oSesion.FRepo := Repo;
    oSesion.FPagina := P;
    oSesion.FContenedor := Contenedor;
    oSesion.FDatosAcciones := ADatos;
    oSesion.AbrirMotor(False);
    sUnidad := P.UnidadPantalla;
    oArchivo := oSesion.FProyecto.IDE.Files.FindByUnitName(sUnidad);
    if not Assigned(oArchivo) or not oArchivo.IsForm then
    begin
      oSesion.Free;
      Exit;
    end;
    // El nombre VCL de la instancia puede llevar un sufijo del diseñador.
    oArchivo.Script.Compile;
    sClase := oArchivo.Script.ScriptInfo.ScriptClassName;
    oSesion.FProyecto.IDE.MainUnit.Script.SourceCode.Text :=
      'uses Forms, ' + sUnidad + ';' + sLineBreak +
      'begin ' + sClase + '.Create(Propietario); end.';
    oSesion.PrepararDepuracion(AOrigenDepuracion);
    oSesion.FProyecto.Ejecutar(False);
    oPantalla := oSesion.FPropietario.Components[0] as TCustomForm;
    oSesion.PrepararAcciones(oPantalla);
    oPantalla.ScaleForPPI(Contenedor.CurrentPPI);
    for oBoton in TDisenoPantallaConsultoria.BotonesLaterales(oPantalla) do
    begin
      oPadre := oBoton.Parent;
      aAnclajes := oBoton.Anchors;
      rBoton := oBoton.BoundsRect;
      if akRight in aAnclajes then
      begin
        Inc(rBoton.Right, Contenedor.ClientWidth - oPadre.ClientWidth);
        if not (akLeft in aAnclajes) then
          rBoton.Left := rBoton.Right - oBoton.Width;
      end;
      if akBottom in aAnclajes then
      begin
        Inc(rBoton.Bottom, Contenedor.ClientHeight - oPadre.ClientHeight);
        if not (akTop in aAnclajes) then
          rBoton.Top := rBoton.Bottom - oBoton.Height;
      end;
      // El formulario de script conserva la propiedad del botón y su evento.
      oBoton.Parent := Contenedor;
      oBoton.BoundsRect := rBoton;
    end;
  except
    oSesion.Free;
    raise;
  end;
end;

initialization
  RegisterIDEComponentEditor(TActionList, TEditorListaAcciones);
  RegisterIDEComponentEditor(TAction, TEditorAccionConsultoria);
  RegisterIDEComponentEditor(TAccionIrMantenimiento,
    TEditorAccionIrMantenimiento);

end.
