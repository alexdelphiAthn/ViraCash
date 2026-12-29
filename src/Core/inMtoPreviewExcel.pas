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
  System.SysUtils, System.Types, System.Variants, System.UITypes,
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
  inMtoModalGenImpEle, cxGrid, Data.DB,
  UniDataPaginasExtension;

type
  TfrmMtoPreviewExcel = class(TfrmBase, IEliminadorFormatoImpresion)
    dxSpreadSheet1: TdxSpreadSheet;
    Panel1: TPanel;
    btnGuardar: TcxButton;
    btnCerrar: TcxButton;
    btnPersonalizar: TcxButton;
    btnEjecutarMacro: TcxButton;
    btnFormatos: TcxButton;
    DialogoGuardar: TdxSaveFileDialog;
    ActionList1: TActionList;
    actSalir: TAction;
    procedure btnGuardarClick(Sender: TObject);
    procedure btnCerrarClick(Sender: TObject);
    procedure actSalirExecute(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure PersonalizarClick(Sender: TObject);
    procedure EjecutarMacroClick(Sender: TObject);
    procedure FormatosClick(Sender: TObject);
  private type
    TProteccionHojaExcel = record
      Hoja: TdxSpreadSheetTableView;
      Protegida: Boolean;
      FormatearCeldas: Boolean;
      RedimensionarColumnas: Boolean;
      RedimensionarFilas: Boolean;
    end;
  private
    FBarraConsulta: TdxSpreadSheetFormulaBar;
    FInformeExcel: string;
    FOrigenNombreFormato: string;
    FContextoFormatos: TContextoFormatosImpresion;
    FRepositorioFormatos: IRepositorioFormatosImpresion;
    FRepositorioEnlaces: TRepositorioPaginas;
    FFormatosExcel: TFormatosImpresion;
    FFormatoActual: TFormatoImpresion;
    FFuentesExcel: TFuentesExcelPersonalizado;
    FOriginalExcel: TMemoryStream;
    FPersonalizacionExcel: TPersonalizacionExcel;
    FScriptBaseExcel: string;
    FProteccionAplicada: Boolean;
    FProteccionOriginal: Boolean;
    FEstructuraEditableOriginal: Boolean;
    FProteccionHojas: TArray<TProteccionHojaExcel>;
    function MantenimientoOrigen: IAutorizacionExcelMto;
    function PuedeGenerarExcel: Boolean;
    function PuedeEditarExcel: Boolean;
    procedure AplicarPermisosExcel;
    procedure RestaurarProteccionExcel;
    function BuscadorEnlacesExcel: TBuscadorEnlaceExcel;
    function AplicarPersonalizacion(const AConfig: TPersonalizacionExcel):
      Boolean;
    function ContextoDelAmbito(const AAmbito: string):
      TContextoFormatosImpresion;
    function PuedeModificarFormato(const AAmbito: string): Boolean;
    function SugerirNombreFormato: string;
    procedure CargarFormatos;
    procedure ActualizarSelector(ASelector: TfrmMtoModalGenImpEle);
    function SeleccionarFormato: Boolean;
    function UsarFormato(const AFormato: TFormatoImpresion): Boolean;
    procedure EliminarFormatoImpresion(const ANombre: string;
      ASelector: TObject);
    procedure AjustarAlAreaDeTrabajo;
  public
    function EscribirDesdeAsistente(const ACelda, ATipo,
      AValor: string): string;
    destructor Destroy; override;
    function ShowModal: Integer; override;
    // Guarda la hoja en ARuta. Si no se puede escribir ahí, avisa y
    // devuelve False.
    function GuardarExcelEn(const ARuta: string): Boolean;
    procedure HabilitarPersonalizacion(const AInforme: string;
      const AFuentes: TFuentesExcelPersonalizado;
      const AOrigenNombreFormato: string = '';
      const AScriptBase: string = '');
    property ScriptBaseExcelInforme: string write FScriptBaseExcel;
  end;

  IConfiguradorExcelInforme = interface
    ['{DF00B120-BB14-4E4C-99EB-B2AFA5D378DA}']
    procedure ConfigurarExcelPersonalizable(AVisor: TfrmMtoPreviewExcel);
  end;

function CrearProveedorPreviewExcelMto: IProveedorPreviewExcel;
procedure MostrarExcelDeRejilla(AOwner: TfrmBase; ARejilla: TcxGrid;
  const AInforme, ANombreArchivo: string;
  ADatos: TDataSet; AFormatoNativo: Boolean = True;
  AReferencia: TReferenciaExcel = nil);

implementation

uses
  inLibFormatoExcel, inLibMsgComun, inMtoPersonalizarExcel, inLibPuestoIA,
  inLibIdiomaConsultoria, inLibMensajesVcl, inLibGlobalVar, System.Hash,
  System.Character, cxDropDownEdit, inMtoModalGenImpSave,
  UniDataImpresionRepositorio, inLibPosicionFormulario, cxGridExportLink,
  cxGridCustomTableView, cxGridTableView, cxDataStorage,
  cxGridDBDataDefinitions, inLibDevExp, inLibInformeTabular,
  inLibHojaCalculoDevEx, inLibHojaCalculoUtil, System.RegularExpressions;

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
    procedure AsignarInforme(const AIdentificador: string); override;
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

procedure TSesionPreviewExcelMto.AsignarInforme(const AIdentificador: string);
begin
  FFormulario.HabilitarPersonalizacion(AIdentificador, nil);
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
  bPendiente: Boolean;
  oDialogo: TFileSaveDialog;
  oTipoFichero: TFileTypeItem;
begin
  inherited;
  if not PuedeGenerarExcel then
    Abort;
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
    // Creado aquí nace sin opciones y reemplazaba sin preguntar
    // (FZ-ISSUE-2576).
    oDialogo.Options := oDialogo.Options + [fdoOverWritePrompt];
    oTipoFichero := oDialogo.FileTypes.Add;
    oTipoFichero.DisplayName :=
      Format(SCaptionFiltroArchivo, [sExt]);
    oTipoFichero.FileMask := '*.' + sExt;
    oDialogo.FileName := DialogoGuardar.FileName;
    if SameText(ExtractFileExt(oDialogo.FileName), '.xlsx') or
       SameText(ExtractFileExt(oDialogo.FileName), '.xls') then
      oDialogo.FileName := ChangeFileExt(oDialogo.FileName, '.' + sExt);
    bPendiente := True;
    while bPendiente and oDialogo.Execute(Self.Handle) and
          PuedeGenerarExcel do
    begin
      bPendiente := not GuardarExcelEn(oDialogo.FileName);
      if bPendiente then
      begin
        // Vuelve a preguntar en la misma carpeta y con el mismo nombre.
        oDialogo.DefaultFolder := ExtractFileDir(oDialogo.FileName);
        oDialogo.FileName := ExtractFileName(oDialogo.FileName);
      end;
    end;
  finally
    FreeAndNil(oDialogo);
  end;
end;

// FZ-ISSUE-2567: con el Excel anterior abierto en otro programa salía la
// ventana de error técnico. False si hay que elegir otro nombre.
function TfrmMtoPreviewExcel.GuardarExcelEn(const ARuta: string): Boolean;
begin
  Result := True;
  RestaurarProteccionExcel;
  try
    try
      dxSpreadSheet1.SaveToFile(ARuta);
    except
      on EFileStreamError do
        Result := False;
    end;
  finally
    AplicarPermisosExcel;
  end;
  if not Result then
    ShowMessage_fza(Format(SErrorGuardarExcelOcupado, [ARuta]));
end;

procedure TfrmMtoPreviewExcel.FormCreate(Sender: TObject);
begin
  inherited;
  FBarraConsulta := AgregarBarraConsultaExcel(dxSpreadSheet1);
end;

destructor TfrmMtoPreviewExcel.Destroy;
begin
  FOriginalExcel.Free;
  inherited;
end;

procedure TfrmMtoPreviewExcel.HabilitarPersonalizacion(const AInforme: string;
  const AFuentes: TFuentesExcelPersonalizado;
  const AOrigenNombreFormato, AScriptBase: string);
begin
  if Assigned(ContextoSesion) and Assigned(ConexionPrincipal) and
    (AInforme <> '') and (IdentidadSesion.Usuario <> '') then
  begin
    FInformeExcel := AInforme;
    FOrigenNombreFormato := AOrigenNombreFormato;
    if FOrigenNombreFormato = '' then
      FOrigenNombreFormato := Copy(AInforme, LastDelimiter('/', AInforme) + 1,
        Length(AInforme));
    FContextoFormatos.Informe := 'FormatoExcel/' +
      THashSHA2.GetHashString(AInforme);
    FContextoFormatos.Usuario := IdentidadSesion.Usuario;
    FContextoFormatos.Grupo := IdentidadSesion.Grupo;
    FContextoFormatos.Todos := oAll;
    FRepositorioFormatos :=
      CrearServiciosPersistenciaImpresionUniDAC(ConexionPrincipal).Formatos;
    if not Assigned(FRepositorioEnlaces) then
      FRepositorioEnlaces := TRepositorioPaginas.Create(ConexionPrincipal,
        Permisos, IdentidadSesion.Usuario, Self);
    FFuentesExcel := Copy(AFuentes);
    if AScriptBase <> '' then
      FScriptBaseExcel := AScriptBase
    else if FScriptBaseExcel = '' then
    begin
      IncorporarListadosExcel(dxSpreadSheet1, FFuentesExcel);
      FScriptBaseExcel := ScriptBaseListadoExcel(dxSpreadSheet1, FFuentesExcel);
    end;
    FreeAndNil(FOriginalExcel);
    FOriginalExcel := TMemoryStream.Create;
    dxSpreadSheet1.SaveToStream(FOriginalExcel);
    btnPersonalizar.Visible := PuedeEditarExcel;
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
  Result := PuedeEditarExcel and ((AAmbito = '') or
    (AAmbito = FContextoFormatos.Usuario) or
    ((AAmbito <> oAll) and (AAmbito = FContextoFormatos.Grupo)) or
    ((AAmbito = oAll) and (IdentidadSesion.GrupoRaiz = 'S')));
end;

function TfrmMtoPreviewExcel.SugerirNombreFormato: string;
var
  c: Char;
  sOrigen, sBorrador: string;
  oNombres: TStringList;
  oFormato: TFormatoImpresion;
  i: Integer;
begin
  sOrigen := '';
  for c in FOrigenNombreFormato do
    if c.IsLetterOrDigit then
      sOrigen := sOrigen + c;
  sOrigen := Copy(sOrigen, 1, 170);
  sBorrador := TextoConsultoria('Borrador');
  oNombres := TStringList.Create;
  try
    for oFormato in FRepositorioFormatos.Listar(FContextoFormatos) do
      oNombres.Add(oFormato.Descripcion);
    i := 1;
    repeat
      Result := 'Excel' + IntToStr(i) + sBorrador + sOrigen;
      Inc(i);
    until oNombres.IndexOf(Result) < 0;
  finally
    oNombres.Free;
  end;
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
    ASelector.btnDeleteFormato.Enabled := (iSeleccion >= 0) and
      PuedeModificarFormato(FFormatosExcel[iSeleccion].Propietario);
end;

function TfrmMtoPreviewExcel.MantenimientoOrigen: IAutorizacionExcelMto;
begin
  Result := AutorizacionExcelOrigen(Self);
end;

function TfrmMtoPreviewExcel.PuedeGenerarExcel: Boolean;
var
  oMantenimiento: IAutorizacionExcelMto;
begin
  oMantenimiento := MantenimientoOrigen;
  Result := not Assigned(oMantenimiento) or oMantenimiento.PuedeExportar;
end;

function TfrmMtoPreviewExcel.EscribirDesdeAsistente(
  const ACelda, ATipo, AValor: string): string;
var
  Tabla: TdxSpreadSheetTableView;
  Celda: TdxSpreadSheetCell;
  Coincide: TMatch;
  Fila, Columna: Integer;
  Letra: Char;
  Numero: Double;
  EsNumero: Boolean;

  function Editable: Boolean;
  begin
    Result := Assigned(Tabla) and PuedeEditarExcel and
      not FProteccionAplicada and
      not dxSpreadSheet1.OptionsBehavior.Protected and
      not dxSpreadSheet1.OptionsProtection.Protected and
      not Tabla.OptionsProtection.Protected;
  end;

begin
  Tabla := dxSpreadSheet1.ActiveSheetAsTable;
  Coincide := TRegEx.Match(UpperCase(ACelda),
    '^([A-Z]{1,3})([1-9][0-9]{0,6})$');
  EsNumero := SameText(ATipo, 'numero');
  Result := 'Revisa la celda, el valor y los permisos de edición de Excel.';
  if Coincide.Success and Editable and (AValor <> '') and
    ((EsNumero and TRegEx.IsMatch(AValor, '^-?[0-9]+([.,][0-9]+)?$') and
      TryStrToFloat(AValor.Replace(',', '.'), Numero,
        TFormatSettings.Invariant)) or
    (SameText(ATipo, 'texto') and not TRegEx.IsMatch(AValor,
      '^\s*[=+@-]'))) then
  begin
    Fila := StrToInt(Coincide.Groups[2].Value);
    Columna := 0;
    for Letra in Coincide.Groups[1].Value do
      Columna := Columna * 26 + Ord(Letra) - Ord('A') + 1;
    if (Fila <= 1048576) and (Columna <= 16384) then
    begin
      Result := 'Cambio de celda cancelado.';
      var Pregunta := Format('¿Sustituir el contenido de %s ' +
        'en la hoja activa por «%s» (%s)?', [ACelda, AValor, ATipo]);
      var Aceptado: Boolean;
      if EsPuestoIA then
        Aceptado := ConsultarEnChatIA(Pregunta)
      else
        Aceptado := MessageDlg_fza(Self, Pregunta, mtConfirmation,
          [mbYes, mbNo], 0, mbNo) = mrYes;
      if Aceptado and
        (Tabla = dxSpreadSheet1.ActiveSheetAsTable) and Editable then
      begin
        Celda := Tabla.CreateCell(Fila - 1, Columna - 1);
        if EsNumero then
          Celda.AsFloat := Numero
        else
          Celda.AsString := AValor;
        Result := 'Celda modificada en la vista previa. Guarda el Excel ' +
          'desde ViraCash para conservar los cambios.';
      end;
    end;
  end;
end;

function TfrmMtoPreviewExcel.PuedeEditarExcel: Boolean;
var
  oMantenimiento: IAutorizacionExcelMto;
begin
  oMantenimiento := MantenimientoOrigen;
  Result := not Assigned(oMantenimiento) or oMantenimiento.PuedeEditarExcel;
end;

procedure TfrmMtoPreviewExcel.RestaurarProteccionExcel;
var
  oEstado: TProteccionHojaExcel;
begin
  if FProteccionAplicada then
  begin
    FProteccionAplicada := False;
    dxSpreadSheet1.OptionsProtection.AllowChangeStructure :=
      FEstructuraEditableOriginal;
    dxSpreadSheet1.OptionsProtection.Protected := FProteccionOriginal;
    for oEstado in FProteccionHojas do
    begin
      oEstado.Hoja.OptionsProtection.AllowFormatCells :=
        oEstado.FormatearCeldas;
      oEstado.Hoja.OptionsProtection.AllowResizeColumns :=
        oEstado.RedimensionarColumnas;
      oEstado.Hoja.OptionsProtection.AllowResizeRows :=
        oEstado.RedimensionarFilas;
      oEstado.Hoja.OptionsProtection.Protected := oEstado.Protegida;
    end;
    FProteccionHojas := nil;
  end;
end;

procedure TfrmMtoPreviewExcel.AplicarPermisosExcel;
var
  bEditar: Boolean;
  iHoja: Integer;
  oEstado: TProteccionHojaExcel;
begin
  bEditar := PuedeEditarExcel;
  if not bEditar and not FProteccionAplicada then
  begin
    FProteccionOriginal := dxSpreadSheet1.OptionsProtection.Protected;
    FEstructuraEditableOriginal :=
      dxSpreadSheet1.OptionsProtection.AllowChangeStructure;
    dxSpreadSheet1.OptionsBehavior.Protected := True;
    FProteccionAplicada := True;
    for iHoja := 0 to dxSpreadSheet1.SheetCount - 1 do
      if dxSpreadSheet1.Sheets[iHoja] is TdxSpreadSheetTableView then
      begin
        oEstado.Hoja := TdxSpreadSheetTableView(dxSpreadSheet1.Sheets[iHoja]);
        oEstado.Protegida := oEstado.Hoja.OptionsProtection.Protected;
        oEstado.FormatearCeldas :=
          oEstado.Hoja.OptionsProtection.AllowFormatCells;
        oEstado.RedimensionarColumnas :=
          oEstado.Hoja.OptionsProtection.AllowResizeColumns;
        oEstado.RedimensionarFilas :=
          oEstado.Hoja.OptionsProtection.AllowResizeRows;
        FProteccionHojas := FProteccionHojas + [oEstado];
        oEstado.Hoja.OptionsProtection.AllowFormatCells := False;
        oEstado.Hoja.OptionsProtection.AllowResizeColumns := False;
        oEstado.Hoja.OptionsProtection.AllowResizeRows := False;
        oEstado.Hoja.OptionsProtection.Protected := True;
      end;
  end
  else if bEditar then
    RestaurarProteccionExcel;
  dxSpreadSheet1.OptionsBehavior.Editing := bEditar;
  dxSpreadSheet1.OptionsBehavior.Formatting := bEditar;
  FBarraConsulta.FullRefresh;
  btnPersonalizar.Visible := bEditar and Assigned(FOriginalExcel);
  btnEjecutarMacro.Visible := bEditar and
    (Trim(FPersonalizacionExcel.Macro) <> '');
end;

function TfrmMtoPreviewExcel.ShowModal: Integer;
var
  oInforme: IConfiguradorExcelInforme;
  oMantenimiento: IAutorizacionExcelMto;
begin
  Result := mrCancel;
  if not PuedeGenerarExcel then
    Exit;
  oMantenimiento := MantenimientoOrigen;
  if (FInformeExcel = '') and Supports(Owner, IConfiguradorExcelInforme,
    oInforme) then
    oInforme.ConfigurarExcelPersonalizable(Self);
  if Assigned(oMantenimiento) then
  begin
    if (FInformeExcel = '') and Assigned(Owner) then
      HabilitarPersonalizacion(oMantenimiento.ClaveExportacionExcel + '/' +
        Owner.ClassName, nil, Caption);
    if Assigned(FRepositorioFormatos) then
      CargarFormatos;
    btnFormatos.Visible := Length(FFormatosExcel) > 0;
    AplicarPermisosExcel;
    Result := inherited ShowModal;
  end
  else if not Assigned(FRepositorioFormatos) or SeleccionarFormato then
    Result := inherited ShowModal;
end;

procedure MostrarExcelDeRejilla(AOwner: TfrmBase; ARejilla: TcxGrid;
  const AInforme, ANombreArchivo: string;
  ADatos: TDataSet; AFormatoNativo: Boolean;
  AReferencia: TReferenciaExcel);
var
  oVisor: TfrmMtoPreviewExcel;
  oFlujo: TMemoryStream;
  oVista: TcxCustomGridTableView;
  oColumna: TcxCustomGridTableItem;
  oControlador: TcxGridDBDataController;
  aColumnas: TColumnasInformeTabular;
  oMantenimiento: IAutorizacionExcelMto;
  oFuente: TFuenteExcelPersonalizado;
  i: Integer;

  // FZ-ISSUE-1853: el formato nativo exporta el valor guardado. Las columnas
  // de texto que la pantalla explica («TA (entre empresas)») llevan al Excel
  // lo que se ve. Con grupos, las filas de la hoja no se corresponden.
  procedure EscribirValoresVisibles(AHoja: TdxSpreadSheetTableView;
    APrimeraFila: Integer);
  var
    oCelda: TdxSpreadSheetCell;
    oRegistro: TcxCustomGridRecord;
    iHoja, iItem, iRegistro: Integer;
    sGuardado, sVisible, sCampo: string;
    dReferencia: Double;
    bTexto: Boolean;
  begin
    iHoja := 0;
    for iItem := 0 to oVista.VisibleItemCount - 1 do
    begin
      oColumna := oVista.VisibleItems[iItem];
      if oColumna.ActuallyVisible then
      begin
        bTexto := oColumna.DataBinding.ValueTypeClass = TcxStringValueType;
        if Assigned(oColumna.OnGetDisplayText) and
           (bTexto or Assigned(AReferencia)) then
        begin
          sCampo := GetItemFieldName(oColumna);
          for iRegistro := 0 to oVista.ViewData.RecordCount - 1 do
          begin
            oRegistro := oVista.ViewData.Records[iRegistro];
            oCelda := AHoja.Cells[APrimeraFila + iRegistro, iHoja];
            if oRegistro.IsData and Assigned(oCelda) then
            begin
              if bTexto then
              begin
                sGuardado := VarToStr(oRegistro.Values[oColumna.Index]);
                if oCelda.AsString = sGuardado then
                begin
                  sVisible := oRegistro.DisplayTexts[oColumna.Index];
                  oColumna.OnGetDisplayText(oColumna, oRegistro, sVisible);
                  if sVisible <> sGuardado then
                    oCelda.AsString := sVisible;
                end;
              end
              else if oCelda.IsEmpty and Assigned(AReferencia) and
                 AReferencia(oRegistro, sCampo, dReferencia) then
                oCelda.AsFloat := dReferencia;
            end;
          end;
        end;
        Inc(iHoja);
      end;
    end;
  end;

  procedure MarcarTitulosRejilla(AHoja: TdxSpreadSheetTableView);
  var
    oCelda: TdxSpreadSheetCell;
    iFila, iColumna, FilaDato: Integer;
  begin
    if Assigned(AHoja) and SameText(AInforme, 'Informes/LotesCaducidades') then
      AHoja.Caption := 'Lotes';
    if Assigned(AHoja) and (Length(aColumnas) > 0) then
    begin
      iFila := AHoja.Dimensions.Top;
      while (iFila >= 0) and (iFila <= AHoja.Dimensions.Bottom) do
      begin
        iColumna := 0;
        while iColumna < Length(aColumnas) do
        begin
          oCelda := AHoja.Cells[iFila, iColumna];
          if not Assigned(oCelda) or oCelda.IsEmpty or
            not SameText(oCelda.AsString, aColumnas[iColumna].Titulo) then
            Break;
          Inc(iColumna);
        end;
        if iColumna = Length(aColumnas) then
        begin
          if AFormatoNativo and (oVista is TcxGridTableView) and
             (TcxGridTableView(oVista).GroupedColumnCount = 0) then
            EscribirValoresVisibles(AHoja, iFila + 1);
          MarcarSeccionDocumentoExcel(AHoja, sdeTitulosListado, iFila, iFila);
          MarcarSeccionDocumentoExcel(AHoja, sdeDetalleListado,
            iFila + 1, AHoja.Dimensions.Bottom);
          if SameText(AInforme, 'Informes/LotesCaducidades') then
            for iColumna := 0 to High(aColumnas) do
              if SameText(aColumnas[iColumna].Campo, 'CANTIDAD_STK') then
                for FilaDato := iFila + 1 to AHoja.Dimensions.Bottom do
                begin
                  oCelda := AHoja.Cells[FilaDato, iColumna];
                  if Assigned(oCelda) and not oCelda.IsEmpty then
                    oCelda.Style.DataFormat.FormatCode := 'General';
                end;
          oFuente.HojaExportada := AHoja.Caption;
          Break;
        end;
        Inc(iFila);
      end;
    end;
  end;

  // FZ-ISSUE-2380: la hoja exportada se llama «stream» y «#,##0.##» enseña
  // la coma de los decimales aunque no los haya («2,»).
  procedure AcabarHoja(AHoja: TdxSpreadSheetTableView);
  var
    oCelda: TdxSpreadSheetCell;
    iFila, iColumna: Integer;
    sFormato, sNombre: string;
  begin
    if Assigned(AHoja) then
    begin
      sNombre := Trim(TRegEx.Replace(AOwner.Caption, '[\[\]:*?/\\'']+', ' '));
      if sNombre <> '' then
        AHoja.Caption := Trim(Copy(sNombre, 1, 31));
      for iFila := 0 to AHoja.Dimensions.Bottom do
        for iColumna := 0 to AHoja.Dimensions.Right do
        begin
          oCelda := AHoja.Cells[iFila, iColumna];
          if Assigned(oCelda) and oCelda.IsNumericValue then
          begin
            sFormato := FormatoSinComaSuelta(
              oCelda.Style.DataFormat.FormatCode, oCelda.AsFloat);
            if sFormato <> oCelda.Style.DataFormat.FormatCode then
              oCelda.Style.DataFormat.FormatCode := sFormato;
          end;
        end;
    end;
  end;

begin
  oMantenimiento := AutorizacionExcelOrigen(AOwner);
  if Assigned(oMantenimiento) and not oMantenimiento.PuedeExportar then
    Exit;
  aColumnas := nil;
  oVista := nil;
  if ARejilla.FocusedView is TcxCustomGridTableView then
  begin
    oVista := TcxCustomGridTableView(ARejilla.FocusedView);
    if not Assigned(ADatos) then
    begin
      oControlador := GetDBDataController(oVista);
      if Assigned(oControlador) and Assigned(oControlador.DataSource) then
        ADatos := oControlador.DataSource.DataSet;
    end;
    for i := 0 to oVista.VisibleItemCount - 1 do
    begin
      oColumna := oVista.VisibleItems[i];
      if oColumna.ActuallyVisible then
        aColumnas := aColumnas + [ColumnaInforme(GetItemFieldName(oColumna),
          oColumna.Caption, 1)];
    end;
  end;
  oVisor := TfrmMtoPreviewExcel.Create(AOwner);
  try
    oVisor.PopupParent := AOwner;
    oVisor.DialogoGuardar.FileName := ANombreArchivo;
    oFlujo := TMemoryStream.Create;
    try
      ExportGridToXLSXStream(oFlujo, ARejilla, True, True, AFormatoNativo);
      oFlujo.Position := 0;
      oVisor.dxSpreadSheet1.LoadFromStream(oFlujo);
    finally
      oFlujo.Free;
    end;
    AcabarHoja(oVisor.dxSpreadSheet1.ActiveSheetAsTable);
    oFuente := FuenteExcel('Datos', ADatos, aColumnas);
    MarcarTitulosRejilla(oVisor.dxSpreadSheet1.ActiveSheetAsTable);
    if oFuente.HojaExportada <> '' then
      oFuente.Columnas := Copy(aColumnas);
    oVisor.HabilitarPersonalizacion(AInforme,
      [oFuente], AOwner.Caption);
    oVisor.ShowModal;
  finally
    oVisor.Free;
  end;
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
      if Showing then
        oSelector.PopupParent := Self
      else
        oSelector.PopupParent := PopupParent;
      oSelector.Caption := TextoConsultoria('Formatos de Excel');
      oSelector.btnUsarOriginal.Caption := TextoConsultoria('Usar &Original');
      oSelector.btnSelectFormato.Caption := TextoConsultoria('Usar &Formato Elegido');
      oSelector.btnDeleteFormato.Caption := TextoConsultoria('&Borrar Formato Elegido');
      oSelector.btnDeleteFormato.Visible := PuedeEditarExcel;
      oSelector.btnSalir.Caption := TextoConsultoria('&Volver');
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

    RestaurarProteccionExcel;
    if oConfig.Activa then
      GenerarExcelPersonalizado(dxSpreadSheet1, FOriginalExcel,
        FFuentesExcel, oConfig, nil, mepAplicar, nil, nil, FotosArticulos,
        BuscadorEnlacesExcel())
    else
    begin
      FOriginalExcel.Position := 0;
      dxSpreadSheet1.LoadFromStream(FOriginalExcel);
    end;
    FFormatoActual := AFormato;
    FPersonalizacionExcel := oConfig;
    Result := True;
  except
    on E: Exception do
      ShowMessage_fza(TextoConsultoria(
        'No se pudo aplicar la personalización de Excel.') + sLineBreak +
        E.Message);
  end;
  AplicarPermisosExcel;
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

function TfrmMtoPreviewExcel.BuscadorEnlacesExcel: TBuscadorEnlaceExcel;
begin
  Result := nil;
  if Assigned(FRepositorioEnlaces) then
    Result := FRepositorioEnlaces.BuscarValorEnOrigen;
end;

procedure TfrmMtoPreviewExcel.PersonalizarClick(Sender: TObject);
begin
  if Assigned(FOriginalExcel) and PuedeEditarExcel then
    EditarPersonalizacionExcel(Self, FOriginalExcel,
      FFuentesExcel, FPersonalizacionExcel, AplicarPersonalizacion,
      FScriptBaseExcel, BuscadorEnlacesExcel());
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
  if not PuedeEditarExcel then
    Exit;
  oSolicitud := Default(TSolicitudGuardarFormato);
  oSolicitud.Contexto := FContextoFormatos;
  oDialogo := TfrmModalGenImpSave.Create(Self);
  try
    oDialogo.Caption := TextoConsultoria('Guardar formato de Excel');
    oDialogo.lbl1.Caption := TextoConsultoria('Nombre origen');
    oDialogo.lbl2.Caption := TextoConsultoria('Nombre del objeto');
    oDialogo.lbl3.Caption := TextoConsultoria('Permiso');
    oDialogo.btnGuardar.Caption := TextoConsultoria('&Guardar');
    oDialogo.btnCancelar.Caption := TextoConsultoria('&Cancelar');
    oDialogo.edtNombreOrigen.Text := FInformeExcel;
    if FFormatoActual.Propietario <> '' then
      oDialogo.edtDescripcion.Text := FFormatoActual.Descripcion
    else
      oDialogo.edtDescripcion.Text := SugerirNombreFormato;
    oDialogo.edtDescripcion.Properties.MaxLength := 200;
    oDialogo.cbbPermisos.Properties.DropDownListStyle := lsFixedList;
    oDialogo.cbbPermisos.Properties.Items.Clear;
    oDialogo.cbbPermisos.Properties.Items.Add(FContextoFormatos.Usuario);
    oAmbitos := [FContextoFormatos.Usuario];
    if (FContextoFormatos.Grupo <> '') and (FContextoFormatos.Grupo <> oAll) and
      (FContextoFormatos.Grupo <> FContextoFormatos.Usuario) then
    begin
      oDialogo.cbbPermisos.Properties.Items.Add(FContextoFormatos.Grupo);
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

  if (oSolicitud.UsuarioGrupo <> '') and PuedeEditarExcel then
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
            if not PuedeEditarExcel then
              Abort;
            FRepositorioFormatos.Guardar(oSolicitud, oDatos);
          end, mepAplicar, nil, nil, FotosArticulos, BuscadorEnlacesExcel());
      finally
        oDatos.Free;
      end;
      FFormatoActual.Descripcion := oSolicitud.Descripcion;
      FFormatoActual.Propietario := oSolicitud.UsuarioGrupo;
      FPersonalizacionExcel := AConfig;
      btnFormatos.Visible := Assigned(MantenimientoOrigen());
      AplicarPermisosExcel;
      Result := True;
    end;
  end;
end;

procedure TfrmMtoPreviewExcel.EjecutarMacroClick(Sender: TObject);
begin
  if PuedeEditarExcel then
    EjecutarMacroExcel(dxSpreadSheet1, FPersonalizacionExcel.Macro,
      FFuentesExcel, FotosArticulos, BuscadorEnlacesExcel());
end;

procedure TfrmMtoPreviewExcel.FormatosClick(Sender: TObject);
begin
  if Assigned(FRepositorioFormatos) and PuedeGenerarExcel then
  begin
    SeleccionarFormato;
    btnFormatos.Visible := Length(FFormatosExcel) > 0;
  end;
end;

procedure TfrmMtoPreviewExcel.FormShow(Sender: TObject);
begin
  inherited;
  if Caption = 'Previsualización Excel' then
    Caption := TextoConsultoria('Previsualización Excel');
  btnCerrar.Caption := TextoConsultoria('Cerrar (ESC)');
  if btnGuardar.Caption = 'Guardar Excel' then
    btnGuardar.Caption := TextoConsultoria('Guardar Excel');
  btnPersonalizar.Caption := TextoConsultoria('Personalizar Excel');
  btnEjecutarMacro.Caption := TextoConsultoria('Ejecutar macro');
  btnFormatos.Caption := TextoConsultoria('Formatos de Excel');
  AjustarAlAreaDeTrabajo;
end;

procedure TfrmMtoPreviewExcel.AjustarAlAreaDeTrabajo;
var
  oMonitor: TMonitor;
  rArea: TRect;
begin
  if Assigned(PopupParent) then
    oMonitor := PopupParent.Monitor
  else if Owner is TCustomForm then
    oMonitor := TCustomForm(Owner).Monitor
  else
    oMonitor := Monitor;
  if not Assigned(oMonitor) then
    oMonitor := Screen.PrimaryMonitor;

  rArea := oMonitor.WorkareaRect;
  FijarPosicionFormulario(Self, poDesigned);
  WindowState := wsNormal;
  SetBounds(rArea.Left, rArea.Top, rArea.Width, rArea.Height);
end;

end.
