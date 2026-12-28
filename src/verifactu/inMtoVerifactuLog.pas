{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoVerifactuLog                                             }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.1.0                                                         }
{   Fecha:       13/06/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Log Verifactu.                                                            }
{    Consulta del registro de eventos del subsistema Verifactu                 }
{    (fza_verifactu_eventos): envíos, errores y cadena de hashes.              }
{******************************************************************************}
unit inMtoVerifactuLog;

interface

uses
  inLibRegistroPantallas,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, System.UITypes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, inMtoGen, dxSkinsCore,
  dxSkinsDefaultPainters, cxGraphics, cxControls,
  cxLookAndFeels, cxLookAndFeelPainters, cxStyles, cxCustomData, cxFilter,
  cxData, cxDataStorage, cxEdit, cxNavigator, dxDateRanges, Data.DB, cxDBData,
  cxContainer, Vcl.Menus, dxSkinsForm, cxClasses, cxLocalization, Vcl.StdCtrls,
  cxButtons, cxDBNavigator, Vcl.Buttons, dxBevel, cxLabel, cxTextEdit,
  cxGridLevel, cxGridCustomView, cxGridCustomTableView, cxGridTableView,
  cxGridDBTableView, cxGrid, cxPC, Vcl.ExtCtrls, UniDataVerifactuLog,
  cxCheckBox, cxSpinEdit, cxBlobEdit, dxScrollbarAnnotations, dxCore,
  cxRadioGroup, Vcl.AppEvnts, JvComponentBase, JvEnterTab,
  dxShellDialogs, System.Actions, Vcl.ActnList, System.IOUtils;

type
  TfrmMtoVerifactuLog = class(TfrmMtoGen)
    cxGrdDBTabPrinID_LOG: TcxGridDBColumn;
    cxGrdDBTabPrinTIMESTAMP_LOG: TcxGridDBColumn;
    cxGrdDBTabPrinTIPO_EVENTO_LOG: TcxGridDBColumn;
    cxGrdDBTabPrinDESCRIPCION_LOG: TcxGridDBColumn;
    cxGrdDBTabPrinDATOS_ADICIONALES_LOG: TcxGridDBColumn;
    cxGrdDBTabPrinSERIE_FAC_LOG: TcxGridDBColumn;
    cxGrdDBTabPrinNUMERO_FAC_LOG: TcxGridDBColumn;
    cxGrdDBTabPrinUSUARIO_LOG: TcxGridDBColumn;
    cxGrdDBTabPrinVERSION_LOG: TcxGridDBColumn;
    cxGrdDBTabPrinHASH_ANTERIOR_LOG: TcxGridDBColumn;
    cxGrdDBTabPrinHASH_PROPIO_LOG: TcxGridDBColumn;
    cxGrdDBTabPrinFIRMA_DIGITAL_LOG: TcxGridDBColumn;
    btnIrADocumento: TcxButton;
    btnExportarNoVerifactu: TcxButton;
    btnVerificarNoVerifactu: TcxButton;
    // Salta a la factura de la fila activa (lo dispara el botón lateral y los
    // atajos Ctrl+Alt+F / Ctrl+Mayús+F). ResolverCallFactura mira el TIPO_FAC
    // en fza_facturas y abre Facturas o FacturasSimplif según corresponda, así
    // se llega a la correcta sin saber el tipo de antemano.
    procedure btnIrADocumentoClick(Sender: TObject);
    procedure btnExportarNoVerifactuClick(Sender: TObject);
    procedure btnVerificarNoVerifactuClick(Sender: TObject);
  private
    dmmVerifactuLog: TdmVerifactuLog;
    procedure AlCambiarFiltro(Sender: TObject);
    procedure MostrarFiltroFecha(Sender: TcxCustomGridTableView;
      AItem: TcxCustomGridTableItem; var ADone: Boolean);
    procedure NombrarTiposEvento;
  public
    procedure CrearTablaPrincipal; override;
    procedure ResetForm; override;
  end;

implementation

uses
  inLibMensajesVcl, cxCalendar, cxFilterDialog, System.Math,
  dxCoreGraphics, dxLayoutContainer,
  inLibWin, inLibShowMto, UniDataDestinoFacturaRepositorio,
  inLibMsgVerifactu, inLibVerifactuNoVerifactuExport,
  inLibVerifactuNoVerifactuVerify,
  UniDataVerifactuNoVerifactuExport, inLibVerifactu, cxImageComboBox;

{$R *.dfm}

resourcestring
  SFiltroArchivoXmlNoVerifactu =
    'Archivo XML|*.xml';
  SFiltroArchivosXmlNoVerifactu =
    'Archivos XML|*.xml|Todos los archivos|*.*';
  SNombreArchivoExportacionNoVerifactu =
    'NoVerifactu_%s.xml';

procedure ForceReferenceToClass(C: TClass); begin end;

{ TfrmMtoVerifactuLog }

// FZ-ISSUE-2748. El diálogo simple no reserva espacio para los
// segundos ni para los operadores traducidos. Medir ambas filas con
// la fuente del diálogo y respetar el editor de filtros avanzados.
procedure TfrmMtoVerifactuLog.MostrarFiltroFecha(
  Sender: TcxCustomGridTableView; AItem: TcxCustomGridTableItem;
  var ADone: Boolean);
var
  Dialogo: TcxFilterDialog;
  I, Margen, AnchoOperador, AnchoFecha: Integer;
  Editor: TcxDateEdit;

  procedure Ajustar(Elemento: TdxLayoutItem; Ancho: Integer);
  begin
    Elemento.ControlOptions.MinWidth := Ancho;
    Elemento.ControlOptions.OriginalWidth := Ancho;
  end;

begin
  if (AItem = cxGrdDBTabPrinTIMESTAMP_LOG) and
    not IsFilterControlDialogNeeded(Sender.DataController.Filter) then
  begin
    ADone := True;
    Dialogo := cxFilterDialogClass.Create(Sender.DataController.Filter,
      AItem, AItem.GetProperties,
      TcxCustomGridTableItemAccess.GetFilterCaption(AItem),
      AItem.DataBinding.ValueTypeClass, cxGrdPrincipal.LookAndFeel,
      cxGrdPrincipal.Font);
    try
      Dialogo.BiDiMode := cxGrdPrincipal.BiDiMode;
      Margen := MulDiv(36, Dialogo.CurrentPPI, 96);
      AnchoOperador := 0;
      for I := 0 to Dialogo.cbOperator1.Properties.Items.Count - 1 do
        AnchoOperador := Max(AnchoOperador, cxTextWidth(
          Dialogo.cbOperator1.Style.GetVisibleFont,
          Dialogo.cbOperator1.Properties.Items[I]) + Margen);
      Editor := Dialogo.lblEdit1PlaceHolder.Control as TcxDateEdit;
      AnchoFecha := cxTextWidth(Editor.Style.GetVisibleFont,
        '31/12/2026 23:59:59') + Margen;
      Dialogo.dxLayoutControl1.BeginUpdate;
      try
        Ajustar(Dialogo.dxLayoutItem2, AnchoOperador);
        Ajustar(Dialogo.dxLayoutItem5, AnchoOperador);
        Ajustar(Dialogo.lblEdit1PlaceHolder, AnchoFecha);
        Ajustar(Dialogo.lblEdit2PlaceHolder, AnchoFecha);
      finally
        Dialogo.dxLayoutControl1.EndUpdate;
      end;
      if Dialogo.ShowModal = mrOk then
      begin
        Dialogo.ApplyChanges;
        Sender.DataController.Filter.Active := True;
        cxGrdDBTabPrin.Filtering.AddFilterToMRUItems;
      end;
    finally
      Dialogo.Free;
    end;
  end;
end;

// FZ-ISSUE-2708. Un umbral con hora compara instantes. Si se indica
// únicamente el día se conserva el filtro de días completos de la 2540.
procedure TfrmMtoVerifactuLog.AlCambiarFiltro(Sender: TObject);
  function TieneHora(Lista: TcxFilterCriteriaItemList): Boolean;
  var
    I: Integer;
    Criterio: TcxFilterCriteriaItem;
  begin
    I := 0;
    Result := False;
    while (I < Lista.Count) and not Result do
    begin
      if Lista[I] is TcxFilterCriteriaItemList then
        Result := TieneHora(TcxFilterCriteriaItemList(Lista[I]))
      else if Lista[I] is TcxFilterCriteriaItem then
      begin
        Criterio := TcxFilterCriteriaItem(Lista[I]);
        Result := (Criterio.ItemLink = cxGrdDBTabPrinTIMESTAMP_LOG) and
          (VarIsType(Criterio.Value, varDate) or
           VarIsNumeric(Criterio.Value)) and
          (Frac(VarToDateTime(Criterio.Value)) <> 0);
      end;
      Inc(I);
    end;
  end;
begin
  cxGrdDBTabPrinTIMESTAMP_LOG.Options.IgnoreTimeForFiltering :=
    not TieneHora(cxGrdDBTabPrin.DataController.Filter.Root);
end;

procedure TfrmMtoVerifactuLog.CrearTablaPrincipal;
var
  actDoc: TAction;
  Editor: TcxDateEditProperties;
begin
  inherited;
  dmmVerifactuLog := tdmDataModule as TdmVerifactuLog;
  pkFieldName := 'ID_LOG';
  cxGrdDBTabPrinTIMESTAMP_LOG.PropertiesClass := TcxDateEditProperties;
  Editor := cxGrdDBTabPrinTIMESTAMP_LOG.Properties as TcxDateEditProperties;
  Editor.Kind := ckDateTime;
  Editor.DisplayFormat := 'dd/mm/yyyy hh:nn:ss';
  Editor.EditFormat := Editor.DisplayFormat;
  cxGrdDBTabPrin.DataController.Filter.OnChanged := AlCambiarFiltro;
  cxGrdDBTabPrin.OnFilterDialogShow := MostrarFiltroFecha;
  AlCambiarFiltro(nil);
  // El log es un registro inalterable (solo consulta): ni alta, ni edición,
  // ni borrado. Se ocultan los botones del navegador y se anulan los atajos
  // heredados Ins (insertar), F2 (editar) y Ctrl+Supr (borrar).
  nvNavegador.Buttons.Insert.Visible := False;
  nvNavegador.Buttons.Append.Visible := False;
  nvNavegador.Buttons.Edit.Visible   := False;
  nvNavegador.Buttons.Post.Visible   := False;
  nvNavegador.Buttons.Delete.Visible := False;
  actInsertarRegistro.ShortCut  := 0;
  actInsertarRegistro.OnExecute := nil;
  actEditarRegistro.ShortCut    := 0;
  actEditarRegistro.OnExecute   := nil;
  actEliminarRegistro.ShortCut  := 0;
  actEliminarRegistro.OnExecute := nil;
  // Atajos "Ir a Documento" creados en código y colgados de alMtoGen (lo
  // recorre inMtoPrincipal.IsShortCut). Dos acciones para los dos atajos:
  // Ctrl+Alt+F y Ctrl+Mayús+F. Ambas reusan el handler del botón lateral.
  actDoc := TAction.Create(Self);
  actDoc.ActionList := alMtoGen;
  actDoc.ShortCut   := ShortCut(Ord('F'), [ssCtrl, ssAlt]);
  actDoc.OnExecute  := btnIrADocumentoClick;
  actDoc := TAction.Create(Self);
  actDoc.ActionList := alMtoGen;
  actDoc.ShortCut   := ShortCut(Ord('F'), [ssCtrl, ssShift]);
  actDoc.OnExecute  := btnIrADocumentoClick;
  NombrarTiposEvento;
end;

procedure TfrmMtoVerifactuLog.NombrarTiposEvento;
var
  oTipos: TcxImageComboBoxProperties;

  procedure Tipo(AValor: Integer; const ANombre: string);
  var
    oTipo: TcxImageComboBoxItem;
  begin
    oTipo := oTipos.Items.Add;
    oTipo.Value := AValor;
    oTipo.Description := ANombre;
  end;

begin
  // FZ-ISSUE-2541: la columna enseñaba el número del tipo (2, 3, 4...).
  // Con la lista, el filtro de la columna también ofrece los nombres.
  cxGrdDBTabPrinTIPO_EVENTO_LOG.PropertiesClass :=
    TcxImageComboBoxProperties;
  oTipos := cxGrdDBTabPrinTIPO_EVENTO_LOG.Properties as
    TcxImageComboBoxProperties;
  oTipos.DefaultDescription := STipoEventoLogOtro;
  Tipo(cEventoVerifactuInfo, STipoEventoLogInformacion);
  Tipo(cEventoVerifactuEncolado, STipoEventoLogEnCola);
  Tipo(cEventoVerifactuEnvioOk, STipoEventoLogEnvioAceptado);
  Tipo(cEventoVerifactuEnvioError, STipoEventoLogEnvioError);
  Tipo(cEventoNoVerifactuInicio, STipoEventoLogInicioNoVerifactu);
  Tipo(cEventoNoVerifactuFin, STipoEventoLogFinNoVerifactu);
  Tipo(cEventoNoVerifactuCambioConfig, STipoEventoLogCambioConfiguracion);
  Tipo(cEventoNoVerifactuExportFact, STipoEventoLogExportarFacturas);
  Tipo(cEventoNoVerifactuExportEventos, STipoEventoLogExportarEventos);
  Tipo(cEventoNoVerifactuIncidenciaCert,
    STipoEventoLogIncidenciaCertificado);
  Tipo(cEventoNoVerifactuIncidenciaReloj, STipoEventoLogIncidenciaReloj);
end;

procedure TfrmMtoVerifactuLog.btnIrADocumentoClick(Sender: TObject);
begin
  inherited;
  AbrirFacturaDataSet(Self.Owner,
    CrearResolutorDestinoFacturaUniDAC(ConexionPrincipal),
    dsTablaG.DataSet, 'SERIE_FAC_LOG', 'NUMERO_FAC_LOG',
    cxGrdDBTabPrin.DataController.FilteredRecordCount);
end;

procedure TfrmMtoVerifactuLog.btnExportarNoVerifactuClick(Sender: TObject);
var
  oDialogo: TSaveDialog;
  oResultado: TResultadoExportacionNoVerifactu;
begin
  inherited;
  if not PuedeExportar then
    Abort;
  oDialogo := TSaveDialog.Create(Self);
  try
    oDialogo.Title := STituloGuardarExportacionNoVerifactu;
    oDialogo.InitialDir := TPath.GetDocumentsPath;
    oDialogo.Filter := SFiltroArchivoXmlNoVerifactu;
    oDialogo.DefaultExt := 'xml';
    oDialogo.Options := oDialogo.Options + [ofOverwritePrompt];
    oDialogo.FileName := Format(
      SNombreArchivoExportacionNoVerifactu,
      [FormatDateTime('yyyymmdd_hhnnss', Now)]);
    if oDialogo.Execute then
    begin
      oResultado := ExportarRegistrosNoVerifactu(ParametrosApp,
        CrearRepositorioExportacionNoVerifactuUniDAC(ConexionPrincipal),
        ConexionPrincipal,
        IdentidadSesion.Usuario, oDialogo.FileName, RegistroLog);
      MessageDlg_fza(Format(SInfoExportacionNoVerifactuGenerada,
        [oResultado.ArchivoEventos, oResultado.ArchivoFacturacion,
         oResultado.Eventos, oResultado.RegistrosFactura]),
        mtInformation, [mbOK], 0);
    end;
  finally
    FreeAndNil(oDialogo);
  end;
end;

procedure TfrmMtoVerifactuLog.btnVerificarNoVerifactuClick(Sender: TObject);
var
  oDialogo: TOpenDialog;
  oResultado: TResultadoVerificacionNoVerifactu;
  sEventos: string;
  sFacturacion: string;
  sInforme: string;
  sResumen: string;
begin
  inherited;
  oDialogo := TOpenDialog.Create(Self);
  try
    oDialogo.Title := STituloVerificarFicherosNoVerifactu;
    oDialogo.InitialDir := TPath.GetDocumentsPath;
    oDialogo.Filter := SFiltroArchivosXmlNoVerifactu;
    if oDialogo.Execute then
    begin
      InferirFicherosNoVerifactu(oDialogo.FileName, sEventos, sFacturacion);
      oResultado := VerificarFicherosNoVerifactu(ParametrosApp, sEventos,
        sFacturacion);
      sResumen := ResumenVerificacionNoVerifactu(ParametrosApp, oResultado);
      sInforme := NombreInformeErroresNoVerifactu(oDialogo.FileName);
      TFile.WriteAllText(sInforme, sResumen + sLineBreak + sLineBreak +
        oResultado.Detalle, TEncoding.UTF8);
      if oResultado.Errores = 0 then
        MessageDlg_fza(Format(SInfoVerificacionNoVerifactuCorrecta,
          [sResumen, sInforme]), mtInformation, [mbOK], 0)
      else
        MessageDlg_fza(Format(SErrorVerificacionNoVerifactu,
          [sResumen, sInforme]), mtError, [mbOK], 0);
    end;
  finally
    FreeAndNil(oDialogo);
  end;
end;

procedure TfrmMtoVerifactuLog.ResetForm;
begin
  inherited;
end;

initialization
  RegistrarPantalla(TfrmMtoVerifactuLog);
  ForceReferenceToClass(TfrmMtoVerifactuLog);
end.
