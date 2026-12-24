{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoContadores                                               }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Mantenimiento de contadores de numeracion.                                }
{    Series y numeros para facturas, albaranes, pedidos y tickets.             }
{******************************************************************************}
unit inMtoContadores;

interface

uses
  inLibRegistroPantallas,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, inMtoGen, dxSkinsCore,
  dxSkinsDefaultPainters, cxGraphics, cxControls,
  cxLookAndFeels, cxLookAndFeelPainters, cxStyles, cxCustomData, cxFilter,
  cxData, cxDataStorage, cxEdit, cxNavigator, dxDateRanges, Data.DB, cxDBData,
  cxContainer, Vcl.Menus, dxSkinsForm, cxClasses, cxLocalization, Vcl.StdCtrls,
  cxButtons, cxDBNavigator, Vcl.Buttons, dxBevel, cxLabel, cxTextEdit,
  cxGridLevel, cxGridCustomView, cxGridCustomTableView, cxGridTableView,
  cxGridDBTableView, cxGrid, cxPC, Vcl.ExtCtrls, UniDataContadores, cxCheckBox,
  cxEditRepositoryItems, cxDBEditRepository, cxDBLookupComboBox,
  cxSpinEdit, cxBlobEdit, dxScrollbarAnnotations, dxCore, cxRadioGroup,
  Vcl.AppEvnts, JvComponentBase, JvEnterTab, dxShellDialogs,
  dxSkinBasic, dxSkinBlack, dxSkinBlue, dxSkinBlueprint, dxSkinCaramel,
  dxSkinCoffee, dxSkinDarkroom, dxSkinDarkSide, dxSkinDevExpressDarkStyle,
  dxSkinDevExpressStyle, dxSkinFoggy, dxSkinGlassOceans, dxSkinHighContrast,
  dxSkiniMaginary, dxSkinLilian, dxSkinLiquidSky, dxSkinLondonLiquidSky,
  dxSkinMcSkin, dxSkinMetropolis, dxSkinMetropolisDark, dxSkinMoneyTwins,
  dxSkinOffice2007Black, dxSkinOffice2007Blue, dxSkinOffice2007Green,
  dxSkinOffice2007Pink, dxSkinOffice2007Silver, dxSkinOffice2010Black,
  dxSkinOffice2010Blue, dxSkinOffice2010Silver, dxSkinOffice2013DarkGray,
  dxSkinOffice2013LightGray, dxSkinOffice2013White, dxSkinOffice2016Colorful,
  dxSkinOffice2016Dark, dxSkinOffice2019Black, dxSkinOffice2019Colorful,
  dxSkinOffice2019DarkGray, dxSkinOffice2019White, dxSkinPumpkin, dxSkinSeven,
  dxSkinSevenClassic, dxSkinSharp, dxSkinSharpPlus, dxSkinSilver,
  dxSkinSpringtime, dxSkinStardust, dxSkinSummer2008, dxSkinTheAsphaltWorld,
  dxSkinTheBezier, dxSkinValentine, dxSkinVisualStudio2013Blue,
  dxSkinVisualStudio2013Dark, dxSkinVisualStudio2013Light, dxSkinVS2010,
  dxSkinWhiteprint, dxSkinXmas2008Blue;

type
  TfrmMtoContadores = class(TfrmMtoGen)
    cxgrdbclmnGrdDBTabPrinTIPODOC_CONTADOR: TcxGridDBColumn;
    cxgrdbclmnGrdDBTabPrinSERIE_CONTADOR: TcxGridDBColumn;
    cxgrdbclmnGrdDBTabPrinCONTADOR_CONTADOR: TcxGridDBColumn;
    cxgrdbclmnGrdDBTabPrinDEFAULT_CONTADOR: TcxGridDBColumn;
    cxgrdbclmnGrdDBTabPrinINSTANTEMODIF: TcxGridDBColumn;
    cxgrdbclmnGrdDBTabPrinINSTANTEALTA: TcxGridDBColumn;
    cxgrdbclmnGrdDBTabPrinUSUARIOALTA: TcxGridDBColumn;
    cxgrdbclmnGrdDBTabPrinUSUARIOMODIF: TcxGridDBColumn;
    cxGrdDBTabPrinNUMDIGIT_CONTADOR: TcxGridDBColumn;
    cxGrdDBTabPrinACTIVO_CONTADOR: TcxGridDBColumn;
    cxGrdDBTabPrinEMPRESA_CONTADOR: TcxGridDBColumn;
    cxGrdDBTabPrinDESCRIPCION_TIPODOCUMENTO: TcxGridDBColumn;
    cxGrdDBTabPrinTABLAORIGEN_TIPODOCUMENTO: TcxGridDBColumn;
    procedure dsTablaGStateChange(Sender: TObject);
  private
    FListaTipos: TcxEditRepositoryLookupComboBoxItem;
    procedure CrearListaTipos;
    procedure PonerAyudas;
    procedure PropiedadesTipo(Sender: TcxCustomGridTableItem;
      ARecord: TcxCustomGridRecord; var AProperties: TcxCustomEditProperties);
  public
    dmmContadores: TdmContadores;
    procedure CrearTablaPrincipal; override;
    procedure ResetForm; override;
    procedure AplicarTraduccionActual; override;
  end;

implementation

uses
  inLibWin, inLibMsgConfiguracion;

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

{ TfrmMtoContadores }

procedure TfrmMtoContadores.CrearTablaPrincipal;
begin
  inherited;
  dmmContadores := tdmDataModule as TdmContadores;
  edtBusqGlobal.OnEnter := DesactivarEnterAsTabTemporal;
  edtBusqGlobal.OnExit := RestaurarEnterAsTabTemporal;
  BuscarSoloColumnasVisibles := True;
  pkFieldName := 'TIPO_DOC_CON;SERIE_CON;EMPRESA_CON';
  // FZ-ISSUE-2146: el alta se escribe en la rejilla. Sin esto, al ir a
  // Grabar descartaba la fila sin tocar y no se decía qué faltaba.
  cxGrdDBTabPrin.OptionsData.CancelOnExit := False;
  cxGrdDBTabPrin.OptionsBehavior.FocusCellOnTab := True;
  // El nombre interno de la tabla no dice nada a quien usa la pantalla.
  cxGrdDBTabPrinTABLAORIGEN_TIPODOCUMENTO.Visible := False;
  cxGrdDBTabPrinTABLAORIGEN_TIPODOCUMENTO.VisibleForCustomization := False;
  CrearListaTipos;
  PonerAyudas;
end;

procedure TfrmMtoContadores.AplicarTraduccionActual;
begin
  inherited;
  PonerAyudas;
end;

procedure TfrmMtoContadores.PonerAyudas;
begin
  cxGrdDBTabPrin.OptionsBehavior.ColumnHeaderHints := True;
  cxgrdbclmnGrdDBTabPrinDEFAULT_CONTADOR.HeaderHint :=
    SHintContadorPorDefecto;
end;

// La lista solo sale al dar de alta: un contador con un tipo que ya no está
// en la tabla se sigue viendo con su código.
procedure TfrmMtoContadores.CrearListaTipos;
var
  oLista: TcxLookupComboBoxProperties;
begin
  dmmContadores.AbrirTiposDocumento;
  FListaTipos := TcxEditRepositoryLookupComboBoxItem.Create(Self);
  oLista := FListaTipos.Properties;
  oLista.ListSource := dmmContadores.OrigenTiposDocumento;
  oLista.KeyFieldNames := 'CODIGO_TIPO_DOCUMENTO_TD';
  oLista.ListColumns.Add.FieldName := 'CODIGO_TIPO_DOCUMENTO_TD';
  oLista.ListColumns.Add.FieldName := 'DESCRIPCION_TIPO_DOCUMENTO_TD';
  oLista.ListColumns[0].Width := 60;
  oLista.ListColumns[1].Width := 320;
  oLista.ListOptions.ShowHeader := False;
  oLista.DropDownAutoSize := True;
  oLista.ImmediatePost := True;
  cxgrdbclmnGrdDBTabPrinTIPODOC_CONTADOR.OnGetPropertiesForEdit :=
    PropiedadesTipo;
end;

procedure TfrmMtoContadores.PropiedadesTipo(Sender: TcxCustomGridTableItem;
  ARecord: TcxCustomGridRecord; var AProperties: TcxCustomEditProperties);
begin
  AProperties := FListaTipos.Properties;
end;

procedure TfrmMtoContadores.ResetForm;
begin
  inherited;
end;

procedure TfrmMtoContadores.dsTablaGStateChange(Sender: TObject);
begin
  inherited;
  if dsTablaG.State = dsInsert then
    cxgrdbclmnGrdDBTabPrinTIPODOC_CONTADOR.Options.Editing := True
  else
    cxgrdbclmnGrdDBTabPrinTIPODOC_CONTADOR.Options.Editing := False;
end;

initialization
  RegistrarPantalla(TfrmMtoContadores);
  ForceReferenceToClass(TfrmMtoContadores);
end.
