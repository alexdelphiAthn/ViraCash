{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoPermisos                                                 }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       01/06/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Mantenimiento de permisos.                                                }
{    Asociacion codigo-valor de permisos por usuario, grupo y Todos.           }
{    Resolucion en runtime (inLibPermisos): admin, usuario, grupo, Todos.      }
{******************************************************************************}
unit inMtoPermisos;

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
  cxGridDBTableView, cxGrid, cxPC, Vcl.ExtCtrls, UniDataPermisosGrupo,
  cxCheckBox,
  cxSpinEdit, cxDBEdit, cxCalendar, cxBlobEdit, dxScrollbarAnnotations, dxCore,
  cxRadioGroup, Vcl.AppEvnts, JvComponentBase, JvEnterTab, dxShellDialogs;

type
  TfrmMtoPermisos = class(TfrmMtoGen)
    cxGrdDBTabPrinUSUARIO_GRUPO_PERM: TcxGridDBColumn;
    cxGrdDBTabPrinCODIGO_PERM: TcxGridDBColumn;
    cxGrdDBTabPrinVALOR_PERM: TcxGridDBColumn;
    cxGrdDBTabPrinDESCRIPCION_PERM: TcxGridDBColumn;
  private
    FNavegadorOriginal: TcxNavigatorButtonClickEvent;
    procedure BotonNavegador(Sender: TObject; AButtonIndex: Integer;
      var ADone: Boolean);
    procedure CancelarPermisos(Sender: TObject);
    procedure ConfigurarListas;
  public
    dmmPermisos: TdmPermisosGrupo;
    procedure CrearTablaPrincipal; override;
    procedure ResetForm; override;
  end;

implementation

uses
  inLibWin, cxDropDownEdit, inLibUnitForm, inLibPermisosIntf,
  inMtoPermisosArbol;

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

{ TfrmMtoPermisos }

procedure TfrmMtoPermisos.CrearTablaPrincipal;
begin
  inherited;
  dmmPermisos := tdmDataModule as TdmPermisosGrupo;
  dsTablaG.DataSet := dmmPermisos.unqryTablaG;
  pkFieldName := 'USUARIO_GRUPO_PERM;CODIGO_PERM';
  ConfigurarListas;
  btnCancelar.OnClick := CancelarPermisos;
  FNavegadorOriginal := nvNavegador.Buttons.OnButtonClick;
  nvNavegador.Buttons.OnButtonClick := BotonNavegador;
end;

procedure TfrmMtoPermisos.BotonNavegador(Sender: TObject;
  AButtonIndex: Integer; var ADone: Boolean);
begin
  // Post en una tabla con caché solo cambia de fila. Los dos accesos
  // del navegador deben confirmar o descartar todo el lote.
  if AButtonIndex in [NBDI_CANCEL, NBDI_POST] then
  begin
    ADone := True;
    if AButtonIndex = NBDI_CANCEL then
      CancelarPermisos(Sender)
    else
      btnGrabarClick(Sender);
  end
  else if Assigned(FNavegadorOriginal) then
    FNavegadorOriginal(Sender, AButtonIndex, ADone);
end;

procedure TfrmMtoPermisos.CancelarPermisos(Sender: TObject);
begin
  btnCancelarClick(Sender);
  dmmPermisos.CancelarCambiosDiferidosDocumento;
end;

procedure TfrmMtoPermisos.ConfigurarListas;
var
  Registro: TfzaWinF;
  Sujetos, Codigos: TStringList;
  Casilla: TcxCheckBoxProperties;

  procedure IncluirMenu(AElemento: TMenuItem);
  var
    I: Integer;
    Codigo, Llamada: string;
    Accion: TAccionPermisoMto;
  begin
    if ((AElemento.Count = 0) or
        (Registro.CallRegistrado(AElemento) <> '')) and
       (AElemento.Caption <> '-') then
    begin
      Codigo := Registro.CodigoMenu(AElemento);
      if Codigo <> '' then
        Codigos.Add(Codigo);
      Llamada := Registro.CallRegistrado(AElemento);
      if (Llamada <> '') and Assigned(Registro.GetElement(Llamada)) and
         TfrmMtoPermisosArbol.EsPantallaMto(
           Registro.GetElement(Llamada).UnitForm) then
        for Accion := Low(TAccionPermisoMto) to High(TAccionPermisoMto) do
          Codigos.Add(CodigoPermisoMto(Llamada, Accion));
    end;
    for I := 0 to AElemento.Count - 1 do
      IncluirMenu(AElemento.Items[I]);
  end;

  procedure ConfigurarCombo(AColumna: TcxGridDBColumn; ALista: TStrings);
  var
    Combo: TcxComboBoxProperties;
  begin
    AColumna.PropertiesClass := TcxComboBoxProperties;
    Combo := TcxComboBoxProperties(AColumna.Properties);
    Combo.DropDownListStyle := lsFixedList;
    Combo.DropDownWidth := MulDiv(420, CurrentPPI, 96);
    Combo.Items.Assign(ALista);
  end;

begin
  Sujetos := TStringList.Create;
  try
    Codigos := TStringList.Create;
    try
      Codigos.Sorted := True;
      Codigos.Duplicates := dupIgnore;
      if Assigned(FProveedorMenu) and Assigned(FProveedorMenu.MenuAplicacion)
        and Assigned(FProveedorMenu.RegistroPantallas) then
      begin
        Registro := FProveedorMenu.RegistroPantallas;
        IncluirMenu(FProveedorMenu.MenuAplicacion.Items);
      end;
      dmmPermisos.CargarOpciones(Sujetos, Codigos);
      ConfigurarCombo(cxGrdDBTabPrinUSUARIO_GRUPO_PERM, Sujetos);
      ConfigurarCombo(cxGrdDBTabPrinCODIGO_PERM, Codigos);
    finally
      Codigos.Free;
    end;
  finally
    Sujetos.Free;
  end;
  cxGrdDBTabPrinVALOR_PERM.PropertiesClass := TcxCheckBoxProperties;
  Casilla := TcxCheckBoxProperties(cxGrdDBTabPrinVALOR_PERM.Properties);
  Casilla.ValueChecked := 'S';
  Casilla.ValueUnchecked := 'N';
end;

procedure TfrmMtoPermisos.ResetForm;
begin
  inherited;
end;

initialization
  RegistrarPantalla(TfrmMtoPermisos);
  ForceReferenceToClass(TfrmMtoPermisos);
end.
