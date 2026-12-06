{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoPreviewExcel                                             }
{    Tipo:       Formulario (Core)                                             }
{ Versión:       1.0.0                                                         }
{   Fecha:       06/02/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Esta unidad proporciona la lógica necesaria para presentar la pantalla    }
{    de previsualización de hoja de cálculo. Sus textos se resuelven mediante  }
{    el catálogo central de traducciones.                                      }
{******************************************************************************}
unit inMtoPreviewExcel;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, inMtoFrmBase, cxGraphics, cxControls,
  cxLookAndFeels, cxLookAndFeelPainters, dxCore, dxCoreClasses, dxHashUtils,
  dxSpreadSheetCore, dxSpreadSheetCoreFormulas, dxSpreadSheetCoreHistory,
  dxSpreadSheetCoreStyles, dxSpreadSheetCoreStrs,
  dxSpreadSheetConditionalFormatting, dxSpreadSheetConditionalFormattingRules,
  dxSpreadSheetClasses, dxSpreadSheetContainers, dxSpreadSheetFormulas,
  dxSpreadSheetHyperlinks, dxSpreadSheetFunctions, dxSpreadSheetStyles,
  dxSpreadSheetGraphics, dxSpreadSheetPrinting, dxSpreadSheetTypes,
  dxSpreadSheetUtils, dxSpreadSheetFormattedTextUtils,
  Vcl.Menus, Vcl.StdCtrls, cxButtons, Vcl.ExtCtrls, dxSpreadSheet,
  JvComponentBase, JvEnterTab, cxClasses, cxLocalization, dxShellDialogs,
  dxSpreadSheetFormulaBar, dxSpreadSheetFunctionsStatistical,
  dxSpreadSheetFunctionsMath, System.Actions, Vcl.ActnList,
  inLibPreviewExcel, inLibPersonalizarExcel, inLibImpresionPersistenciaIntf,
  inMtoModalGenImpEle;

type
  TfrmMtoPreviewExcel = class(TfrmBase, IEliminadorFormatoImpresion)
    dxSpreadSheet1: TdxSpreadSheet;
    Panel1: TPanel;
    btnGuardar: TcxButton;
    btnCerrar: TcxButton;
    btnPersonalizar: TcxButton;
    btnEjecutarMacro: TcxButton;
    DialogoGuardar: TdxSaveFileDialog;
    dxSpreadSheetFormulaBar1: TdxSpreadSheetFormulaBar;
    ActionList1: TActionList;
    actSalir: TAction;
    procedure btnGuardarClick(Sender: TObject);
    procedure btnCerrarClick(Sender: TObject);
    procedure actSalirExecute(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure PersonalizarClick(Sender: TObject);
    procedure EjecutarMacroClick(Sender: TObject);
  private
    FInformeExcel: string;
    FContextoFormatos: TContextoFormatosImpresion;
    FRepositorioFormatos: IRepositorioFormatosImpresion;
    FFormatosExcel: TFormatosImpresion;
    FFormatoActual: TFormatoImpresion;
    FFuentesExcel: TFuentesExcelPersonalizado;
    FOriginalExcel: TMemoryStream;
    FPersonalizacionExcel: TPersonalizacionExcel;
    function AplicarPersonalizacion(const AConfig: TPersonalizacionExcel):
      Boolean;
    function ContextoDelAmbito(const AAmbito: string):
      TContextoFormatosImpresion;
    function PuedeModificarFormato(const AAmbito: string): Boolean;
    procedure CargarFormatos;
    procedure ActualizarSelector(ASelector: TfrmMtoModalGenImpEle);
    function SeleccionarFormato: Boolean;
    function UsarFormato(const AFormato: TFormatoImpresion): Boolean;
    procedure EliminarFormatoImpresion(const ANombre: string;
      ASelector: TObject);
    procedure MaximizarVentana;
    procedure WmMaximizarPreviewExcel(var Msg: TMessage);
      message WM_USER + 120;
  public
    destructor Destroy; override;
    function ShowModal: Integer; override;
    procedure HabilitarPersonalizacion(const AInforme: string;
      const AFuentes: TFuentesExcelPersonalizado);
  end;

function CrearProveedorPreviewExcelMto: IProveedorPreviewExcel;

implementation

uses
  inLibFormatoExcel, inLibMsgComun, inMtoPersonalizarExcel,
  inLibIdiomaConsultoria, inLibMensajesVcl, inLibGlobalVar, System.Hash,
  cxDropDownEdit, inMtoModalGenImpSave, UniDataImpresionRepositorio;

type
  TSesionPreviewExcelMto = class(TSesionPreviewExcel)
  private
    FFormulario: TfrmMtoPreviewExcel;
  public
    constructor Create(AOwner: TComponent);
    destructor Destroy; override;
    function HojaCalculo: TdxSpreadSheet; override;
    procedure AsignarPopupParent(APadre: TCustomForm); override;
    procedure AsignarNombreArchivo(const ANombre: string); override;
    procedure Mostrar; override;
  end;

  TProveedorPreviewExcelMto = class(
    TInterfacedObject,
    IProveedorPreviewExcel)
  public
    function Crear(AOwner: TComponent): TSesionPreviewExcel;
  end;

{$R *.dfm}

constructor TSesionPreviewExcelMto.Create(AOwner: TComponent);
begin
  inherited Create;
  FFormulario := TfrmMtoPreviewExcel.Create(AOwner);
end;

destructor TSesionPreviewExcelMto.Destroy;
begin
  FreeAndNil(FFormulario);
  inherited;
end;

function TSesionPreviewExcelMto.HojaCalculo: TdxSpreadSheet;
begin
  Result := FFormulario.dxSpreadSheet1;
end;

procedure TSesionPreviewExcelMto.AsignarPopupParent(
  APadre: TCustomForm);
begin
  FFormulario.PopupParent := APadre;
end;

procedure TSesionPreviewExcelMto.AsignarNombreArchivo(
  const ANombre: string);
begin
  FFormulario.DialogoGuardar.FileName := ANombre;
end;

procedure TSesionPreviewExcelMto.Mostrar;
begin
  FFormulario.ShowModal;
end;

function CrearProveedorPreviewExcelMto: IProveedorPreviewExcel;
begin
  Result := TProveedorPreviewExcelMto.Create;
end;

function TProveedorPreviewExcelMto.Crear(
  AOwner: TComponent): TSesionPreviewExcel;
begin
  Result := TSesionPreviewExcelMto.Create(AOwner);
end;

procedure TfrmMtoPreviewExcel.actSalirExecute(Sender: TObject);
begin
  inherited;
  btnCerrarClick(Sender);
end;

procedure TfrmMtoPreviewExcel.btnCerrarClick(Sender: TObject);
begin
  inherited;
  Close;
end;

procedure TfrmMtoPreviewExcel.btnGuardarClick(Sender: TObject);
var
  oFormato: TFormatoExcel;
  sFormato: string;
  sExt: string;
  oDialogo: TFileSaveDialog;
  oTipoFichero: TFileTypeItem;
begin
  inherited;
  sFormato := VALOR_FORMATO_DEFECTO;
  if Assigned(ParametrosApp) then
    sFormato := ParametrosApp.GetString(CLAVE_FORMATO_EXCEL,
      VALOR_FORMATO_DEFECTO);
  oFormato := FormatoExcelDesde(sFormato);
  sExt := ExtensionFormato(oFormato);
  // Diálogo Vista nativo (TFileSaveDialog) con Execute(Self.Handle) como
  // owner: aparece bien sobre el preview modal, a diferencia del shell de
  // DevExpress. Nombre y carpeta se toman de DialogoGuardar / parámetros.
  oDialogo := TFileSaveDialog.Create(nil);
  try
    oDialogo.Title := STituloGuardarExcel;
    if DialogoGuardar.InitialDir <> '' then
      oDialogo.DefaultFolder := DialogoGuardar.InitialDir
    else if Assigned(ParametrosApp) then
      oDialogo.DefaultFolder := ParametrosApp.GetPath('appDirExcel');
    oDialogo.DefaultExtension := sExt;
    oTipoFichero := oDialogo.FileTypes.Add;
    oTipoFichero.DisplayName :=
      Format(SCaptionFiltroArchivo, [sExt]);
    oTipoFichero.FileMask := '*.' + sExt;
    oDialogo.FileName := DialogoGuardar.FileName;
    if oDialogo.Execute(Self.Handle) then
      dxSpreadSheet1.SaveToFile(oDialogo.FileName);
  finally
    FreeAndNil(oDialogo);
  end;
end;

procedure TfrmMtoPreviewExcel.FormCreate(Sender: TObject);
begin
  inherited;
end;

destructor TfrmMtoPreviewExcel.Destroy;
begin
  FOriginalExcel.Free;
  inherited;
end;

procedure TfrmMtoPreviewExcel.HabilitarPersonalizacion(const AInforme: string;
  const AFuentes: TFuentesExcelPersonalizado);
begin
  if Assigned(ContextoSesion) and Assigned(ConexionPrincipal) and
    (AInforme <> '') and (IdentidadSesion.Usuario <> '') then
  begin
    FInformeExcel := AInforme;
    FContextoFormatos.Informe := 'FormatoExcel/' +
      THashSHA2.GetHashString(AInforme);
    FContextoFormatos.Usuario := IdentidadSesion.Usuario;
    FContextoFormatos.Grupo := IdentidadSesion.Grupo;
    FContextoFormatos.Todos := oAll;
    FRepositorioFormatos :=
      CrearServiciosPersistenciaImpresionUniDAC(ConexionPrincipal).Formatos;
    FFuentesExcel := Copy(AFuentes);
    FreeAndNil(FOriginalExcel);
    FOriginalExcel := TMemoryStream.Create;
    dxSpreadSheet1.SaveToStream(FOriginalExcel);
    btnPersonalizar.Visible := True;
  end;
end;

function TfrmMtoPreviewExcel.ContextoDelAmbito(const AAmbito: string):
  TContextoFormatosImpresion;
begin
  Result := FContextoFormatos;
  Result.Usuario := AAmbito;
  Result.Grupo := AAmbito;
  Result.Todos := AAmbito;
end;

function TfrmMtoPreviewExcel.PuedeModificarFormato(
  const AAmbito: string): Boolean;
begin
  Result := (AAmbito = '') or
    (AAmbito = FContextoFormatos.Usuario) or
    ((AAmbito <> oAll) and (AAmbito = FContextoFormatos.Grupo)) or
    ((AAmbito = oAll) and (IdentidadSesion.GrupoRaiz = 'S'));
end;

procedure TfrmMtoPreviewExcel.CargarFormatos;
var
  oLocal: TFormatoImpresion;
begin
  FFormatosExcel := FRepositorioFormatos.Listar(FContextoFormatos);
  if ExistePersonalizacionExcelLocal(FContextoFormatos.Usuario,
    FInformeExcel) then
  begin
    oLocal := Default(TFormatoImpresion);
    oLocal.Descripcion := TextoConsultoria('Personalización local');
    FFormatosExcel := [oLocal] + FFormatosExcel;
  end;
end;

procedure TfrmMtoPreviewExcel.ActualizarSelector(
  ASelector: TfrmMtoModalGenImpEle);
var
  sAmbito: string;
  i, iSeleccion: Integer;
begin
  iSeleccion := -1;
  ASelector.lstFormatos.Items.BeginUpdate;
  try
    ASelector.lstFormatos.Clear;
    for i := 0 to High(FFormatosExcel) do
    begin
      sAmbito := FFormatosExcel[i].Propietario;
      if sAmbito <> '' then
      begin
        if sAmbito = oAll then
          sAmbito := SPermisoFormatoTodos
        else if sAmbito = FContextoFormatos.Usuario then
          sAmbito := TextoConsultoria('Usuario') + ' · ' + sAmbito
        else
          sAmbito := TextoConsultoria('Grupo') + ' · ' + sAmbito;
        sAmbito := ' (' + sAmbito + ')';
      end;
      ASelector.lstFormatos.Items.Add(FFormatosExcel[i].Descripcion + sAmbito);
      if (FFormatoActual.Descripcion = FFormatosExcel[i].Descripcion) and
        (FFormatoActual.Propietario = FFormatosExcel[i].Propietario) then
        iSeleccion := i;
    end;
  finally
    ASelector.lstFormatos.Items.EndUpdate;
  end;
  if (iSeleccion < 0) and (Length(FFormatosExcel) > 0) then
    iSeleccion := 0;
  ASelector.lstFormatos.ItemIndex := iSeleccion;
  ASelector.btnSelectFormato.Enabled := iSeleccion >= 0;
  ASelector.btnDeleteFormato.Enabled := iSeleccion >= 0;
end;

function TfrmMtoPreviewExcel.ShowModal: Integer;
begin
  if not Assigned(FRepositorioFormatos) or SeleccionarFormato then
    Result := inherited ShowModal
  else
    Result := mrCancel;
end;

function TfrmMtoPreviewExcel.SeleccionarFormato: Boolean;
var
  oSelector: TfrmMtoModalGenImpEle;
begin
  CargarFormatos;
  Result := Length(FFormatosExcel) = 0;
  if not Result then
  begin
    oSelector := TfrmMtoModalGenImpEle.Create(Self, Self);
    try
      oSelector.PopupParent := PopupParent;
      oSelector.Caption := TextoConsultoria('Formatos de Excel');
      oSelector.chkPredeterminado.Visible := False;
      ActualizarSelector(oSelector);
      if oSelector.ShowModal = mrOk then
      begin
        if oSelector.sFicha = 'O' then
          Result := UsarFormato(Default(TFormatoImpresion))
        else if (oSelector.sFicha = 'S') and
          (oSelector.lstFormatos.ItemIndex >= 0) then
          Result := UsarFormato(FFormatosExcel[oSelector.lstFormatos.ItemIndex]);
      end;
    finally
      oSelector.Free;
    end;
  end;
end;

function TfrmMtoPreviewExcel.UsarFormato(const AFormato: TFormatoImpresion):
  Boolean;
var
  oConfig: TPersonalizacionExcel;
  oDatos: TStringStream;
begin
  Result := False;
  try
    oConfig := Default(TPersonalizacionExcel);
    if AFormato.Propietario <> '' then
    begin
      oDatos := TStringStream.Create('', TEncoding.UTF8);
      try
        if not FRepositorioFormatos.Leer(
          ContextoDelAmbito(AFormato.Propietario), AFormato.Descripcion,
          oDatos) then
          raise EInvalidOperation.Create(TextoConsultoria(
            'El formato de Excel ya no está disponible.'));
        oConfig := DeserializarPersonalizacionExcel(oDatos.DataString);
      finally
        oDatos.Free;
      end;
    end
    else if AFormato.Descripcion <> '' then
      oConfig := LeerPersonalizacionExcel(FContextoFormatos.Usuario,
        FInformeExcel);

    if oConfig.Activa then
      GenerarExcelPersonalizado(dxSpreadSheet1, FOriginalExcel,
        FFuentesExcel, oConfig)
    else
    begin
      FOriginalExcel.Position := 0;
      dxSpreadSheet1.LoadFromStream(FOriginalExcel);
    end;
    FFormatoActual := AFormato;
    FPersonalizacionExcel := oConfig;
    btnEjecutarMacro.Visible := Trim(oConfig.Macro) <> '';
    Result := True;
  except
    on E: Exception do
      ShowMessage_fza(TextoConsultoria(
        'No se pudo aplicar la personalización de Excel.') + sLineBreak +
        E.Message);
  end;
end;

procedure TfrmMtoPreviewExcel.EliminarFormatoImpresion(const ANombre: string;
  ASelector: TObject);
var
  oSelector: TfrmMtoModalGenImpEle;
  oFormato: TFormatoImpresion;
begin
  oSelector := ASelector as TfrmMtoModalGenImpEle;
  oFormato := FFormatosExcel[oSelector.lstFormatos.ItemIndex];
  if not PuedeModificarFormato(oFormato.Propietario) then
    ShowMessageFmt_fza(SErrorPrivilegiosBorrarFormato, [oFormato.Propietario])
  else if MessageDlg_fza(SPreguntaBorrarFormato, mtCustom,
    [mbYes, mbNo], 0) = mrYes then
  begin
    if oFormato.Propietario = '' then
      EliminarPersonalizacionExcelLocal(FContextoFormatos.Usuario, FInformeExcel)
    else
      FRepositorioFormatos.EliminarEnAmbito(FContextoFormatos.Informe,
        oFormato.Descripcion, oFormato.Propietario);
    if (oFormato.Descripcion = FFormatoActual.Descripcion) and
      (oFormato.Propietario = FFormatoActual.Propietario) then
      UsarFormato(Default(TFormatoImpresion));
    CargarFormatos;
    ActualizarSelector(oSelector);
  end;
end;

procedure TfrmMtoPreviewExcel.PersonalizarClick(Sender: TObject);
begin
  EditarPersonalizacionExcel(Self, FOriginalExcel, dxSpreadSheet1,
    FFuentesExcel, FPersonalizacionExcel, AplicarPersonalizacion);
end;

function TfrmMtoPreviewExcel.AplicarPersonalizacion(
  const AConfig: TPersonalizacionExcel): Boolean;
var
  oDialogo: TfrmModalGenImpSave;
  oSolicitud: TSolicitudGuardarFormato;
  oAmbitos: TArray<string>;
  oDatos: TStringStream;
  iAmbito: Integer;
begin
  Result := False;
  oSolicitud := Default(TSolicitudGuardarFormato);
  oSolicitud.Contexto := FContextoFormatos;
  oDialogo := TfrmModalGenImpSave.Create(Self);
  try
    oDialogo.Caption := TextoConsultoria('Guardar formato de Excel');
    oDialogo.edtNombreOrigen.Text := FInformeExcel;
    if FFormatoActual.Propietario <> '' then
      oDialogo.edtDescripcion.Text := FFormatoActual.Descripcion;
    oDialogo.edtDescripcion.Properties.MaxLength := 200;
    oDialogo.cbbPermisos.Properties.DropDownListStyle := lsFixedList;
    oDialogo.cbbPermisos.Properties.Items.Clear;
    oDialogo.cbbPermisos.Properties.Items.Add(TextoConsultoria('Usuario'));
    oAmbitos := [FContextoFormatos.Usuario];
    if (FContextoFormatos.Grupo <> '') and (FContextoFormatos.Grupo <> oAll) and
      (FContextoFormatos.Grupo <> FContextoFormatos.Usuario) then
    begin
      oDialogo.cbbPermisos.Properties.Items.Add(TextoConsultoria('Grupo'));
      oAmbitos := oAmbitos + [FContextoFormatos.Grupo];
    end;
    if IdentidadSesion.GrupoRaiz = 'S' then
    begin
      oDialogo.cbbPermisos.Properties.Items.Add(SPermisoFormatoTodos);
      oAmbitos := oAmbitos + [oAll];
    end;
    oDialogo.cbbPermisos.ItemIndex := 0;
    for iAmbito := 0 to High(oAmbitos) do
      if oAmbitos[iAmbito] = FFormatoActual.Propietario then
        oDialogo.cbbPermisos.ItemIndex := iAmbito;
    oDialogo.ConservarIndicePermiso := True;
    oDialogo.ShowModal;
    if oDialogo.sFicha = 'S' then
    begin
      oSolicitud.Descripcion := Trim(oDialogo.edtDescripcion.Text);
      oSolicitud.UsuarioGrupo := oAmbitos[oDialogo.cbbPermisos.ItemIndex];
    end;
  finally
    oDialogo.Free;
  end;

  if oSolicitud.UsuarioGrupo <> '' then
  begin
    if (oSolicitud.Descripcion = '') or
      SameText(oSolicitud.Descripcion, 'Original') or
      SameText(oSolicitud.Descripcion, TextoConsultoria('Original')) then
      raise EArgumentException.Create(TextoConsultoria(
        'Escribe un nombre para el formato distinto de Original.'));
    oSolicitud.Subclave := THashSHA2.GetHashString(
      UpperCase(oSolicitud.Descripcion));
    oSolicitud.Insertar := not FRepositorioFormatos.Existe(
      ContextoDelAmbito(oSolicitud.UsuarioGrupo), oSolicitud.Descripcion);
    if oSolicitud.Insertar or
      (MessageDlg_fza(SPreguntaReemplazarInforme, mtCustom,
        [mbYes, mbNo], 0) = mrYes) then
    begin
      oDatos := TStringStream.Create(
        SerializarPersonalizacionExcel(AConfig), TEncoding.UTF8);
      try
        GenerarExcelPersonalizado(dxSpreadSheet1, FOriginalExcel,
          FFuentesExcel, AConfig,
          procedure
          begin
            FRepositorioFormatos.Guardar(oSolicitud, oDatos);
          end);
      finally
        oDatos.Free;
      end;
      FFormatoActual.Descripcion := oSolicitud.Descripcion;
      FFormatoActual.Propietario := oSolicitud.UsuarioGrupo;
      FPersonalizacionExcel := AConfig;
      btnEjecutarMacro.Visible := Trim(AConfig.Macro) <> '';
      Result := True;
    end;
  end;
end;

procedure TfrmMtoPreviewExcel.EjecutarMacroClick(Sender: TObject);
begin
  EjecutarMacroExcel(dxSpreadSheet1, FPersonalizacionExcel.Macro);
end;

procedure TfrmMtoPreviewExcel.FormShow(Sender: TObject);
begin
  inherited;
  if btnGuardar.Caption = 'Guardar Excel' then
    btnGuardar.Caption := TextoConsultoria('Guardar Excel');
  btnPersonalizar.Caption := TextoConsultoria('Personalizar Excel');
  btnEjecutarMacro.Caption := TextoConsultoria('Ejecutar macro');
  PostMessage(Handle, WM_USER + 120, 0, 0);
end;

procedure TfrmMtoPreviewExcel.MaximizarVentana;
var
  R :TRect;
begin
  WindowState := wsNormal;
  if Assigned(Monitor) then
    R := Monitor.WorkareaRect
  else
    R := Screen.PrimaryMonitor.WorkareaRect;
  SetBounds(R.Left, R.Top, R.Width, R.Height);
  // El spreadsheet recalcula la tira de hojas al recibir el resize real.
  SendMessage(Handle, WM_SYSCOMMAND, SC_MAXIMIZE, 0);
  dxSpreadSheet1.Invalidate;
end;

procedure TfrmMtoPreviewExcel.WmMaximizarPreviewExcel(var Msg: TMessage);
begin
  MaximizarVentana;
  Msg.Result := 0;
end;

end.
