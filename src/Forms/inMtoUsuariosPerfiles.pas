{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoUsuariosPerfiles                                         }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Mantenimiento de perfiles de usuario.                                     }
{    Asociacion clave-valor de preferencias por usuario y grupo.               }
{******************************************************************************}
unit inMtoUsuariosPerfiles;

interface

uses
  inLibRegistroPantallas,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, inmtoprincipal,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, inMtoGen, dxSkinsCore,
  dxSkinsDefaultPainters, cxGraphics, cxControls,
  cxLookAndFeels, cxLookAndFeelPainters, cxStyles, cxCustomData, cxFilter,
  cxData, cxDataStorage, cxEdit, cxNavigator, dxDateRanges, Data.DB, cxDBData,
  cxContainer, Vcl.Menus, dxSkinsForm, cxClasses, cxLocalization, Vcl.StdCtrls,
  cxButtons, cxDBNavigator, Vcl.Buttons, dxBevel, cxLabel, cxTextEdit,
  cxGridLevel, cxGridCustomView, cxGridCustomTableView, cxGridTableView,
  cxGridDBTableView, cxGrid, cxPC, Vcl.ExtCtrls, UniDataUsuariosPerfiles,
  cxCheckBox,
  cxSpinEdit, cxDBEdit, cxCalendar, cxBlobEdit, dxScrollbarAnnotations, dxCore,
  cxRadioGroup, Vcl.AppEvnts, JvComponentBase, JvEnterTab, dxShellDialogs;

const
  // FZ-ISSUE-2210: fuera del rango de DevExpress, que con tema se quedaba
  // el mensaje.
  WM_RECOLOCAR_PERFILES = WM_APP + 677;

type
  TfrmMtoUsuariosPerfiles = class(TfrmMtoGen)
    cxGrdDBTabPrinUSUARIO_GRUPO_PERFILES: TcxGridDBColumn;
    cxGrdDBTabPrinKEY_PERFILES: TcxGridDBColumn;
    cxGrdDBTabPrinSUBKEY_PERFILES: TcxGridDBColumn;
    cxGrdDBTabPrinVALUE_PERFILES: TcxGridDBColumn;
    cxGrdDBTabPrinVALUE_TEXT_PERFILES: TcxGridDBColumn;
    cxGrdDBTabPrinTYPE_BLOB_PERFILES: TcxGridDBColumn;
    cxGrdDBTabPrinVALUE_BLOB_PERFILES: TcxGridDBColumn;
  private
    procedure AlEditarPerfil(Sender: TcxCustomGridTableView;
      AItem: TcxCustomGridTableItem; var AAllow: Boolean);
    procedure DespuesDeBorrar(DataSet: TDataSet);
    procedure RecolocarPerfiles(var Mensaje: TMessage);
      message WM_RECOLOCAR_PERFILES;
  public
    dmmUsuariosPerfiles: TdmUsuariosPerfiles;
    procedure CrearTablaPrincipal; override;
    procedure ResetForm; override;
  end;

implementation

uses
  inLibWin;

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

{ TfrmMtoUsuariosPerfiles }

procedure TfrmMtoUsuariosPerfiles.CrearTablaPrincipal;
begin
  inherited;
  dmmUsuariosPerfiles := tdmDataModule as TdmUsuariosPerfiles;
  dsTablaG.DataSet := dmmUsuariosPerfiles.unqryTablaG;
  pkFieldName := 'USUARIO_GRUPO_USUPER;KEY_USUPER;SUBKEY_USUPER';
  cxGrdDBTabPrin.OnEditing := AlEditarPerfil;
  dsTablaG.DataSet.AfterDelete := DespuesDeBorrar;
end;

procedure TfrmMtoUsuariosPerfiles.AlEditarPerfil(
  Sender: TcxCustomGridTableView; AItem: TcxCustomGridTableItem;
  var AAllow: Boolean);
begin
  if dsTablaG.State = dsBrowse then
    AAllow := AAllow and not dmmUsuariosPerfiles.EsConsultaInterna;
end;

procedure TfrmMtoUsuariosPerfiles.DespuesDeBorrar(DataSet: TDataSet);
begin
  // Esperar a que la rejilla haya recalculado las filas del filtro.
  if HandleAllocated then
    PostMessage(Handle, WM_RECOLOCAR_PERFILES, 0, 0);
end;

procedure TfrmMtoUsuariosPerfiles.RecolocarPerfiles(var Mensaje: TMessage);
var
  Filas: TcxGridRowsViewInfo;
  Alto: Integer;
begin
  if (dsTablaG.State = dsBrowse) and
     (cxGrdDBTabPrin.Controller.TopRecordIndex > 0) then
  begin
    Filas := cxGrdDBTabPrin.ViewInfo.RecordsViewInfo;
    Alto := Filas.CommonDataRowHeight;
    if (Alto > 0) and (cxGrdDBTabPrin.ViewData.RowCount <=
       (Filas.Bounds.Bottom - Filas.Bounds.Top) div Alto) then
      cxGrdDBTabPrin.Controller.TopRecordIndex := 0;
  end;
end;

procedure TfrmMtoUsuariosPerfiles.ResetForm;
begin
  inherited;
end;

initialization
  RegistrarPantalla(TfrmMtoUsuariosPerfiles);
  ForceReferenceToClass(TfrmMtoUsuariosPerfiles);
end.
