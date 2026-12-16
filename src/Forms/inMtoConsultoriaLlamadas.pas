{ IDE integrado y proyecto inicial del mantenimiento de llamadas. }
unit inMtoConsultoriaLlamadas;

interface

uses
  System.Classes, System.JSON, System.Types, Vcl.Graphics, Vcl.Controls,
  Vcl.ActnList,
  Uni, IDEMain, inLibPermisosIntf;

const
  DestinoFacturaVentaConsultoria = 'FacturaVenta';

type
  TAccionIrMantenimiento = class(TAction)
  private
    FDestino: string;
    FCampoClave, FCampoSerie: string;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Destino: string read FDestino write FDestino;
    property CampoClave: string read FCampoClave write FCampoClave;
    property CampoSerie: string read FCampoSerie write FCampoSerie;
  end;

  TProyectoScripter = class(TComponent)
  private
    FNombreProyecto, FTituloEditor: string;
    FAlCrear: TNotifyEvent;
    FArchivos: TJSONObject;
    FMotor: TIDEScripter;
    FIde: TIDEEngine;
    FCambios: Boolean;
    FEnDisenador: Boolean;
    FPosicionSuelta: TPoint;
    FHayPosicionSuelta: Boolean;
    procedure Existe(Sender: TObject; ATipo: TIDEFileType;
      ANombre: string; var AExiste: Boolean);
    procedure Leer(Sender: TObject; ATipo: TIDEFileType; ANombre: string;
      var ATexto: string; AUnidad: TIDEProjectFile; var ATratado: Boolean);
    procedure Guardar(Sender: TObject; ATipo: TIDEFileType; ANombre: string;
      ATexto: string; AUnidad: TIDEProjectFile; var ATratado: Boolean);
    procedure ElegirUnidad(Sender: TObject; ATipo: TIDEFileType;
      var ANombre: string; AUnidad: TIDEProjectFile;
      var AAceptado, ATratado: Boolean);
    procedure BuscarUnidad(Sender: TObject; ATipo: TIDEFileType;
      var ANombre: string; var AAceptado, ATratado: Boolean);
    procedure IconoPaleta(Sender: TObject; Registro: TIDERegisteredComp;
      Imagen: Vcl.Graphics.TBitmap; var Tratado: Boolean);
    procedure RegistrarPaleta;
    procedure CrearEditor(Sender: TObject);
    procedure CapturarPosicionSuelta(Sender: TObject; var ARecuadro: TRect);
    procedure PrepararComponenteColocado(Sender: TObject;
      AComponente: TComponent);
    procedure PrepararAccionDiseno(AComponente: TComponent);

  public
    constructor Crear(AOwner: TComponent; const ATexto: string;
      AAcciones: TObject; AEditar: Boolean = False;
      const ANombre: string = 'Llamadas.ssproj';
      const AObjeto: string = 'Llamadas');
    destructor Destroy; override;
    procedure Ejecutar(AEditar: Boolean);
    property TituloEditor: string read FTituloEditor write FTituloEditor;
    property Archivos: TJSONObject read FArchivos;
    property Motor: TIDEScripter read FMotor;
    property IDE: TIDEEngine read FIde;
    property AlCrearEditor: TNotifyEvent read FAlCrear write FAlCrear;
  end;


procedure AbrirLlamadas(AOwner: TComponent; AConexion: TUniConnection;
  const APermisos: IPermisosAplicacion; const AUsuario, ACliente: string;
  AEditar: Boolean);

function IntegrarHistorial(AContenedor: TWinControl; AConexion: TUniConnection;
  const APermisos: IPermisosAplicacion; const AUsuario, ACliente: string):
  TComponent;

implementation

uses
  inLibColeccionesScripter,
  Winapi.Windows, System.SysUtils, System.Rtti, System.TypInfo,
  System.IOUtils, System.Math, System.UITypes, Vcl.Dialogs, Vcl.ExtCtrls,
  Vcl.Forms,
  cxGrid, cxButtons, cxLookAndFeels, cxLabel, cxTextEdit, cxMemo, cxCheckBox,
  cxDropDownEdit, cxCalendar, cxSpinEdit, cxCurrencyEdit, cxGroupBox, cxPC,
  cxButtonEdit, cxDBEdit, cxDBLabel, cxDBLookupComboBox, dxPanel,
  cxImage, cxListBox, dxShellDialogs,
  atScript, IDEDialog, Vcl.ScripterInit, Vcl.ScriptForm, dxSkinsForm,
  ap_Classes, ap_SysUtils, ap_Controls, ap_Forms, ap_Graphics, ap_Dialogs,
  ap_ExtCtrls, ap_StdCtrls, inLibMensajesVcl, UniDataLlamadasCliente,
  inMtoLlamadasAccionesVcl, inLibMenusScripter, inLibMsgScripter,
  inLibFichaConsultoria, inLibIdiomaConsultoria, inLibLiteralesProyecto,
  inLibTextosProyecto;

{$R 'Consultoria\Llamadas.res'}

type
  TSesionHistorial = class(TComponent)
  private
    FRepositorio: TRepositorioLlamadas;
    FAcciones: TAccionesLlamadas;
    FProyecto: TProyectoScripter;
    FFormularios: TComponent;
  public
    destructor Destroy; override;
  end;

const
  ArchivosIniciales: array[0..5] of string = (
    'Llamadas.ssproj',
    'Inicio.psc',
    'Historial.psc',
    'Ficha.psc',
    'Ficha.sfm',
    'Historial.sfm'
  );

  Ejemplos: array[0..3] of string = (
    'AltaRapida', 'EditarResultado', 'InformeLlamadas', 'AgendaSeguimiento'
  );

function RecursoTexto(const ANombre: string): string;
var
  oFlujo: TResourceStream;
  oLector: TStreamReader;
begin
  oFlujo := TResourceStream.Create(HInstance, ANombre, RT_RCDATA);
  try
    oLector := TStreamReader.Create(oFlujo, TEncoding.UTF8);
    try
      Result := oLector.ReadToEnd;
    finally
      oLector.Free;
    end;
  finally
    oFlujo.Free;
  end;
end;

constructor TAccionIrMantenimiento.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  DisableIfNoHandler := False;
end;

constructor TProyectoScripter.Crear(AOwner: TComponent; const ATexto: string;
  AAcciones: TObject; AEditar: Boolean; const ANombre, AObjeto: string);
var
  i, j: Integer;
  oFormulario: TComponent;
begin
  inherited Create(AOwner);
  FNombreProyecto := ANombre;
  if AEditar then
  begin
    // TMS guarda y restaura WindowProc al cambiar de formulario.
    // Evitar que el skin enganche esa misma ventana durante el diseno.
    TdxSkinIgnoredFormList.Add(TScriptForm, False);
    FEnDisenador := True;
  end;
  if ATexto = '' then
  begin
    FArchivos := TJSONObject.Create;
    for i := Low(ArchivosIniciales) to High(ArchivosIniciales) do
      FArchivos.AddPair(LowerCase(ArchivosIniciales[i]),
        RecursoTexto('LLAMADAS_' + IntToStr(i)));
  end
  else
    FArchivos := TJSONObject.ParseJSONValue(ATexto) as TJSONObject;
  if FArchivos = nil then
    raise EConvertError.Create(SProyectoIlegible);
  FMotor := TMotorIDEViraCash.Create(Self);
  FMotor.LibOptions.UseScriptFiles := False;
  FMotor.AddEnumeration(TypeInfo(TcxLookAndFeelKind));
  FMotor.DefineClassByRTTI(TcxListBox, '', [mvPublic, mvPublished]);
  FMotor.DefineClassByRTTI(AAcciones.ClassType, '', [mvPublished]);
  FMotor.AddObject(AObjeto, AAcciones);
  FIde := TIDEEngine.Create(Self);
  FIde.Scripter := FMotor;
  FIde.OnCheckValidFile := Existe;
  FIde.OnLoadFile := Leer;
  FIde.OnSaveFile := Guardar;
  FIde.OnSaveDialog := ElegirUnidad;
  FIde.OnOpenDialog := BuscarUnidad;
  RegistrarPaleta;
  if not FIde.OpenProject(FNombreProyecto) or (FIde.MainUnit = nil) then
    raise EConvertError.Create(SFaltaInicio);
  if FEnDisenador then
  begin
    FIde.OnComponentPlaced := PrepararComponenteColocado;
    for i := 0 to FIde.Files.Count - 1 do
    begin
      oFormulario := FIde.Files[i].Form;
      if Assigned(oFormulario) then
        for j := 0 to oFormulario.ComponentCount - 1 do
          PrepararAccionDiseno(oFormulario.Components[j]);
    end;
  end;
end;

procedure TProyectoScripter.CapturarPosicionSuelta(Sender: TObject;
  var ARecuadro: TRect);
var
  iPosicionMensaje: DWORD;
begin
  // TMS usa (-1, -1) en ambos extremos al colocar automáticamente.
  FHayPosicionSuelta := (ARecuadro.Left <> -1) or (ARecuadro.Right <> -1);
  if FHayPosicionSuelta then
  begin
    iPosicionMensaje := GetMessagePos;
    FPosicionSuelta := Point(SmallInt(LoWord(iPosicionMensaje)),
      SmallInt(HiWord(iPosicionMensaje)));
  end;
end;

procedure TProyectoScripter.PrepararComponenteColocado(Sender: TObject;
  AComponente: TComponent);
var
  oControl: TControl;
  oPadre: TWinControl;
  oPosicion: TPoint;
  bUsarPosicionSuelta: Boolean;
  iIzquierda, iSuperior, iAncho, iAlto, iMinimo, iPaso: Integer;
begin
  bUsarPosicionSuelta := FHayPosicionSuelta;
  FHayPosicionSuelta := False;
  PrepararAccionDiseno(AComponente);
  if AComponente is TControl then
  begin
    oControl := TControl(AComponente);
    oPadre := oControl.Parent;
    if Assigned(oPadre) and (oControl.Align = alNone) and
       (oPadre.ClientWidth > 0) and (oPadre.ClientHeight > 0) then
    begin
      // Un arrastre casi horizontal o vertical puede colapsar uno de los ejes.
      iMinimo := oPadre.ScaleValue(4);
      iAncho := oControl.Width;
      iAlto := oControl.Height;
      if iAncho < iMinimo then
        iAncho := oPadre.ScaleValue(120);
      if iAlto < iMinimo then
        if (oControl is TcxMemo) or (oControl is TcxDBMemo) then
          iAlto := oPadre.ScaleValue(80)
        else
          iAlto := oPadre.ScaleValue(24);

      oPosicion := Point(oControl.Left, oControl.Top);
      if bUsarPosicionSuelta then
      begin
        // El padre definitivo puede ser un panel o una pestaña anidada.
        oPosicion := oPadre.ScreenToClient(FPosicionSuelta);
        if FIde.Designer.SnapToGrid then
        begin
          iPaso := FIde.Designer.GridStep;
          oPosicion.X := (oPosicion.X + iPaso div 2) div iPaso * iPaso;
          oPosicion.Y := (oPosicion.Y + iPaso div 2) div iPaso * iPaso;
        end;
      end;
      iAncho := Min(iAncho, oPadre.ClientWidth);
      iAlto := Min(iAlto, oPadre.ClientHeight);
      iIzquierda := EnsureRange(oPosicion.X, 0, oPadre.ClientWidth - iAncho);
      iSuperior := EnsureRange(oPosicion.Y, 0, oPadre.ClientHeight - iAlto);
      if (iIzquierda <> oControl.Left) or (iSuperior <> oControl.Top) or
         (iAncho <> oControl.Width) or (iAlto <> oControl.Height) then
        oControl.SetBounds(iIzquierda, iSuperior, iAncho, iAlto);
    end;
  end;
end;

procedure TProyectoScripter.PrepararAccionDiseno(AComponente: TComponent);
begin
  // TMS guarda OnExecute aparte. En diseño VCL aún no ve el manejador.
  if AComponente is TAction then
    TAction(AComponente).DisableIfNoHandler := False;
end;

destructor TProyectoScripter.Destroy;
begin
  FIde.Free;
  FMotor.Free;
  FArchivos.Free;
  if FEnDisenador then
    TdxSkinIgnoredFormList.Remove(TScriptForm, False);
  inherited;
end;

procedure TProyectoScripter.IconoPaleta(Sender: TObject;
  Registro: TIDERegisteredComp; Imagen: Vcl.Graphics.TBitmap;
  var Tratado: Boolean);
var
  sNombre: string;
  oOriginal: Vcl.Graphics.TBitmap;
  iMargen: Integer;
begin
  sNombre := UpperCase(Registro.CompClass.ClassName);
  if Registro.CompClass = TdxPanel then
    sNombre := 'VC_PALETA_PANEL'
  else if FindResource(HInstance, PChar(sNombre), RT_BITMAP) = 0 then
    sNombre := 'VC_PALETA_' + sNombre;
  Tratado := (FindResource(HInstance, PChar(sNombre), RT_BITMAP) <> 0)
    and ((Screen.PixelsPerInch <= 96) or
    (FindResource(HInstance, PChar(sNombre + '32'), RT_RCDATA) = 0));
  // TMS consulta varias veces la misma imagen al recorrer los ancestros.
  if Tratado and Imagen.Empty then
  begin
    Imagen.LoadFromResourceName(HInstance, sNombre);
    // La paleta de TMS 9 solo admite 32 x 32 por encima de 96 ppp.
    // Centrar sin interpolar para conservar la mascara y el detalle.
    if (Screen.PixelsPerInch > 96) and (Imagen.Width = 24) and
      (Imagen.Height = 24) then
    begin
      oOriginal := Vcl.Graphics.TBitmap.Create;
      try
        oOriginal.Assign(Imagen);
        Imagen.SetSize(32, 32);
        Imagen.Canvas.Brush.Color := oOriginal.Canvas.Pixels[0, 23];
        Imagen.Canvas.FillRect(Rect(0, 0, 32, 32));
        iMargen := (Imagen.Width - oOriginal.Width) div 2;
        Imagen.Canvas.Draw(iMargen, iMargen, oOriginal);
      finally
        oOriginal.Free;
      end;
    end;
  end;
end;

procedure TProyectoScripter.RegistrarPaleta;

  procedure RegistrarGrupo(const ANombre: string;
    const AClases: array of TComponentClass);
  var
    oClase: TComponentClass;
    sNombre: string;
  begin
    sNombre := TextoConsultoria(ANombre);
    for oClase in AClases do
    begin
      System.Classes.RegisterClass(oClase);
      FIde.RegisterComponent(sNombre, oClase, '');
    end;
  end;

begin
  FIde.OnGetComponentImage := IconoPaleta;
  System.Classes.RegisterClass(TPanel);
  FIde.BeginRegisterComponents;
  try
    FIde.RegisteredComps.Clear;
    RegistrarGrupo('DevExpress', [TcxButton, TcxLabel, TcxTextEdit, TcxMemo,
      TcxCheckBox, TcxComboBox, TcxListBox, TcxButtonEdit, TcxDateEdit,
      TcxSpinEdit, TcxCurrencyEdit]);
    RegistrarGrupo('Contenedores', [TdxPanel, TcxGroupBox, TcxPageControl,
      TcxTabSheet]);
    RegistrarGrupo('Rejillas', [TcxGrid]);
    RegistrarGrupo('Editores de datos', [TcxDBLabel, TcxDBTextEdit, TcxDBMemo,
      TcxDBCheckBox, TcxDBComboBox, TcxDBLookupComboBox, TcxDBButtonEdit,
      TcxDBDateEdit, TcxDBSpinEdit, TcxDBCurrencyEdit]);
    RegistrarGrupo('Imágenes y formas', [TcxImage, TShape]);
    RegistrarGrupo('Diálogos de archivo', [TdxOpenFileDialog, TdxSaveFileDialog]);
    RegistrarGrupo('Acciones', [TActionList, TAction, TAccionIrMantenimiento]);
    RegistrarGrupo('Temporizadores', [TTimer]);
  finally
    FIde.EndRegisterComponents;
  end;
end;

procedure TProyectoScripter.Existe(Sender: TObject; ATipo: TIDEFileType;
  ANombre: string; var AExiste: Boolean);
begin
  AExiste := FArchivos.GetValue(LowerCase(ExtractFileName(ANombre))) <> nil;
end;

procedure TProyectoScripter.Leer(Sender: TObject; ATipo: TIDEFileType;
  ANombre: string; var ATexto: string; AUnidad: TIDEProjectFile;
  var ATratado: Boolean);
var
  oArchivo: TJSONValue;
begin
  oArchivo := FArchivos.GetValue(LowerCase(ExtractFileName(ANombre)));
  if not (oArchivo is TJSONString) then
    raise EConvertError.CreateFmt(SFaltaArchivo, [ANombre]);
  ATexto := oArchivo.Value;
  if not FEnDisenador and SameText(FNombreProyecto, 'Pagina.ssproj') and
    (ATipo in [iftScript, iftForm]) then
    ATexto := ProcesarLiterales(CatalogoProyecto(FArchivos), ANombre,
      ATexto, IdiomaProyecto);
  // Los formularios guardados antes de corregir la plantilla traen la
  // posición como propiedad real y el diseñador los centraba.
  if ATipo = iftForm then
    ATexto := PosicionComoPropiedadGuardada(ATexto);
  ATratado := True;
end;

procedure TProyectoScripter.Guardar(Sender: TObject; ATipo: TIDEFileType;
  ANombre: string; ATexto: string; AUnidad: TIDEProjectFile;
  var ATratado: Boolean);
var
  sClave: string;
  oValor: TJSONValue;
begin
  sClave := LowerCase(ExtractFileName(ANombre));
  if (ATipo = iftProject) and not SameText(sClave,FNombreProyecto) then
    raise EArgumentException.Create(SNombreProyecto);
  oValor := FArchivos.GetValue(sClave);
  if (oValor = nil) or (oValor.Value <> ATexto) then
  begin
    FArchivos.RemovePair(sClave).Free;
    FArchivos.AddPair(sClave, ATexto);
    FCambios := True;
  end;
  ATratado := True;
end;

procedure TProyectoScripter.ElegirUnidad(Sender: TObject; ATipo: TIDEFileType;
  var ANombre: string; AUnidad: TIDEProjectFile;
  var AAceptado, ATratado: Boolean);
begin
  ATratado := True;
  AAceptado := True;
  if ATipo = iftProject then
    ANombre := FNombreProyecto
  else
  begin
    ANombre := ExtractFileName(ANombre);
    AAceptado := InputQuery(STituloUnidad, SNombre, ANombre);
    if AAceptado then
    begin
      ANombre := ExtractFileName(ANombre);
      if not IsValidIdent(ChangeFileExt(ANombre, '')) then
        raise EArgumentException.Create(SNombreInvalido);
    end;
  end;
end;

procedure TProyectoScripter.BuscarUnidad(Sender: TObject; ATipo: TIDEFileType;
  var ANombre: string; var AAceptado, ATratado: Boolean);
var
  sEjemplo, sBase, sCodigo, sFormulario: string;
begin
  ATratado := True;
  if ATipo = iftProject then
  begin
    ANombre := FNombreProyecto;
    AAceptado := True;
  end
  else if not SameText(FNombreProyecto,'Llamadas.ssproj') then
  begin
    AAceptado := InputQuery(SAbrirUnidad,SNombre,ANombre);
    if AAceptado then
      ANombre := TPath.Combine(FIde.BasePath,ExtractFileName(ANombre));
  end
  else
  begin
    AAceptado := InputQuery(SAbrirUnidad,
      SNombre + ' (' + string.Join(', ', Ejemplos) + ')', ANombre);
    if AAceptado then
    begin
      ANombre := ExtractFileName(Trim(ANombre));
      if ExtractFileExt(ANombre) = '' then
        ANombre := ANombre + '.psc';
      for sEjemplo in Ejemplos do
        if SameText(ANombre, sEjemplo + '.psc') then
        begin
          sBase := LowerCase(sEjemplo);
          if (FArchivos.GetValue(sBase + '.psc') = nil) and
             (FArchivos.GetValue(sBase + '.sfm') = nil) then
          begin
            sCodigo := RecursoTexto(UpperCase(sEjemplo) + '_PSC');
            sFormulario := RecursoTexto(UpperCase(sEjemplo) + '_SFM');
            FArchivos.AddPair(sBase + '.psc', sCodigo);
            FArchivos.AddPair(sBase + '.sfm', sFormulario);
          end;
        end;
      ANombre := TPath.Combine(FIde.BasePath, ANombre);
    end;
  end;
end;

procedure TProyectoScripter.CrearEditor(Sender: TObject);
begin
  FIde.Designer.OnEndPlacing := CapturarPosicionSuelta;
  TMenusScripter.AlCrearEditor(Sender);
  if Assigned(FAlCrear) then
    FAlCrear(Sender);
end;

procedure TProyectoScripter.Ejecutar(AEditar: Boolean);
var
  oDialogo: TIDEDialog;
begin
  if AEditar then
  begin
    oDialogo := TIDEDialog.Create(nil);
    try
      oDialogo.Engine := FIde;
      oDialogo.OnCreateIDEForm := CrearEditor;
      if SameText(FNombreProyecto,'Llamadas.ssproj') then
        oDialogo.Title := 'ViraCash | ' + STituloDisenador + ' | %s'
      else
        oDialogo.Title := StringReplace(FTituloEditor,'%','%%',[rfReplaceAll]);
      oDialogo.IDECloseAction := icaNothing;
      repeat
        oDialogo.Execute;
      until FIde.DlgCloseAll;
    finally
      oDialogo.Free;
    end;
  end
  else
    FIde.RunProject;
end;

procedure AbrirLlamadas(AOwner: TComponent; AConexion: TUniConnection;
  const APermisos: IPermisosAplicacion; const AUsuario, ACliente: string;
  AEditar: Boolean);
var
  oRepositorio: TRepositorioLlamadas;
  oAcciones: TAccionesLlamadas;
  oProyecto, oValidacion: TProyectoScripter;
  iVersion: Integer;
  sContenido, sCopia: string;
begin
  oRepositorio := TRepositorioLlamadas.Create(AConexion, APermisos,
    AUsuario, ACliente);
  try
    if AEditar then
      oRepositorio.ExigirEditor;
    sContenido := oRepositorio.LeerProyecto(iVersion);
    oAcciones := TAccionesLlamadas.Create(oRepositorio);
    try
      oProyecto := TProyectoScripter.Crear(AOwner, sContenido, oAcciones,
        AEditar);
      try
        oProyecto.Ejecutar(AEditar);
        if AEditar and oProyecto.FCambios and
          (MessageDlg_fza(SPublicar,
            mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
        begin
          sContenido := oProyecto.FArchivos.ToJSON;
          try
            oValidacion := TProyectoScripter.Crear(nil, sContenido, oAcciones);
            try
              oValidacion.FIde.CompileProject;
            finally
              oValidacion.Free;
            end;
            oRepositorio.Publicar(sContenido, iVersion);
          except
            sCopia := TPath.Combine(TPath.GetDocumentsPath,
              'Llamadas-' + TGUID.NewGuid.ToString + '.json');
            TFile.WriteAllText(sCopia, sContenido, TEncoding.UTF8);
            ShowMessage_fza(Format(SCopia, [sCopia]));
            raise;
          end;
        end;
      finally
        oProyecto.Free;
      end;
    finally
      oAcciones.Free;
    end;
  finally
    oRepositorio.Free;
  end;
end;

destructor TSesionHistorial.Destroy;
begin
  // Los eventos del formulario pertenecen al motor de esta sesión.
  FFormularios.Free;
  FProyecto.Free;
  FAcciones.Free;
  FRepositorio.Free;
  inherited;
end;

function IntegrarHistorial(AContenedor: TWinControl; AConexion: TUniConnection;
  const APermisos: IPermisosAplicacion; const AUsuario, ACliente: string):
  TComponent;
var
  oSesion: TSesionHistorial;
  oHistorial: TScriptForm;
  iVersion: Integer;
  sProyecto: string;
begin
  if Trim(ACliente) = '' then
    raise EArgumentException.Create(SSeleccioneCliente);
  oSesion := TSesionHistorial.Create(AContenedor);
  try
    oSesion.FRepositorio := TRepositorioLlamadas.Create(AConexion, APermisos,
      AUsuario, ACliente);
    oSesion.FAcciones := TAccionesLlamadas.Create(oSesion.FRepositorio);
    sProyecto := oSesion.FRepositorio.LeerProyecto(iVersion);
    oSesion.FProyecto := TProyectoScripter.Crear(nil, sProyecto,
      oSesion.FAcciones);
    oSesion.FFormularios := TComponent.Create(nil);
    oSesion.FProyecto.FMotor.AddObject('PropietarioHistorial',
      oSesion.FFormularios);
    // En la ficha, la pestaña controla la vida del Historial publicado.
    // El punto de entrada modal sigue disponible desde el menú general.
    oSesion.FProyecto.FIde.MainUnit.Script.SourceCode.Text :=
      'uses Forms, Historial;' + sLineBreak +
      'begin THistorial.Create(PropietarioHistorial); end.';
    oSesion.FProyecto.Ejecutar(False);
    oHistorial := oSesion.FFormularios.Components[0] as TScriptForm;
    oHistorial.BorderStyle := bsNone;
    oHistorial.Parent := AContenedor;
    oHistorial.Align := alClient;
    oHistorial.Show;
    Result := oSesion;
  except
    oSesion.Free;
    raise;
  end;
end;

end.
