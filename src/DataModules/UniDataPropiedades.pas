{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataPropiedades                                            }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de propiedades de artículos.                                  }
{    Mantenimiento de fza_propiedades y sus valores y artículos asociados.     }
{******************************************************************************}
unit UniDataPropiedades;

interface

uses
  inLibMsgComun, inLibErroresBBDD,
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, UniDataGen, Data.DB, MemDS, DBAccess, Uni,
  inLibUser, UniDataConn;

type
  TdmPropiedades = class(TdmBase)
    unqryArticulos: TUniQuery;
    dsArticulos: TDataSource;
    unqryValores: TUniQuery;
    dsValores: TDataSource;
    procedure unqryTablaGAfterInsert(DataSet: TDataSet);
    procedure unqryTablaGAfterDelete(DataSet: TDataSet);
    procedure unqryTablaGAfterPost(DataSet: TDataSet);
    procedure unqryTablaGBeforeDelete(DataSet: TDataSet);
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
    procedure unqryValoresAfterDelete(DataSet: TDataSet);
    procedure unqryValoresAfterPost(DataSet: TDataSet);
    procedure unqryValoresBeforeDelete(DataSet: TDataSet);
    procedure unqryValoresBeforePost(DataSet: TDataSet);
  private
    FEncolarPreciosPropiedadPrestaShop: Boolean;
    FEncolarPreciosValorPrestaShop: Boolean;
  public
    { Public declarations }
  end;

implementation

uses
  System.Variants, UniDataPrestaShopEncolado;

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

procedure TdmPropiedades.unqryTablaGAfterDelete(DataSet: TDataSet);
begin
  try
    if FEncolarPreciosPropiedadPrestaShop then
      EncolarTodosWebPrestaShop(
        TUniQuery(DataSet).Connection,
        True,
        False,
        IdentidadSesion.Usuario);
  finally
    FEncolarPreciosPropiedadPrestaShop := False;
  end;
end;

procedure TdmPropiedades.unqryTablaGAfterPost(DataSet: TDataSet);
begin
  try
    if FEncolarPreciosPropiedadPrestaShop then
      EncolarTodosWebPrestaShop(
        TUniQuery(DataSet).Connection,
        True,
        False,
        IdentidadSesion.Usuario);
  finally
    FEncolarPreciosPropiedadPrestaShop := False;
  end;
end;

procedure TdmPropiedades.unqryTablaGBeforeDelete(DataSet: TDataSet);
begin
  if ExisteFila('SELECT 1 FROM fza_articulos_propiedades ' +
    'WHERE CODIGO_PROP_ARTPROP = :P',
    [DataSet.FieldByName('CODIGO_PROP_ARTPROP').AsString]) or
    ExisteFila('SELECT 1 FROM fza_familias_atributos ' +
    'WHERE CODIGO_PROP_ARTPROP = :P',
    [DataSet.FieldByName('CODIGO_PROP_ARTPROP').AsString]) then
    raise EValidacionBBDD.Create(SPropAsignada);
  FEncolarPreciosPropiedadPrestaShop :=
    PropiedadAfectaDescuentoPrestaShop(
      TUniQuery(DataSet).Connection,
      DataSet.FieldByName('CODIGO_PROP_ARTPROP').AsString,
      IdentidadSesion.Usuario);
end;

procedure TdmPropiedades.unqryTablaGBeforePost(DataSet: TDataSet);
var
  sCodigoAnterior: string;
begin
  if Trim(DataSet.FieldByName('TIPO_VALOR_PROP').AsString) = '' then
    raise ECampoObligatorioBBDD.Create('TIPO_VALOR_PROP',
      SPropiedadTipoFalta);
  inherited;
  FEncolarPreciosPropiedadPrestaShop :=
    PropiedadAfectaDescuentoPrestaShop(
      TUniQuery(DataSet).Connection,
      DataSet.FieldByName('CODIGO_PROP_ARTPROP').AsString,
      IdentidadSesion.Usuario);
  if (not FEncolarPreciosPropiedadPrestaShop) and
     (DataSet.State = dsEdit) then
  begin
    sCodigoAnterior := VarToStr(
      DataSet.FieldByName('CODIGO_PROP_ARTPROP').OldValue);
    FEncolarPreciosPropiedadPrestaShop :=
      PropiedadAfectaDescuentoPrestaShop(
        TUniQuery(DataSet).Connection,
        sCodigoAnterior,
        IdentidadSesion.Usuario);
  end;
end;

procedure TdmPropiedades.unqryValoresAfterDelete(DataSet: TDataSet);
begin
  try
    if FEncolarPreciosValorPrestaShop then
      EncolarTodosWebPrestaShop(
        TUniQuery(DataSet).Connection,
        True,
        False,
        IdentidadSesion.Usuario);
  finally
    FEncolarPreciosValorPrestaShop := False;
  end;
end;

procedure TdmPropiedades.unqryValoresAfterPost(DataSet: TDataSet);
begin
  try
    if FEncolarPreciosValorPrestaShop or
       ValorPropiedadAfectaDescuentoPrestaShop(
         TUniQuery(DataSet).Connection,
         DataSet.FieldByName('ID_PV_ARTPROP').AsInteger,
         IdentidadSesion.Usuario) then
      EncolarTodosWebPrestaShop(
        TUniQuery(DataSet).Connection,
        True,
        False,
        IdentidadSesion.Usuario);
  finally
    FEncolarPreciosValorPrestaShop := False;
  end;
end;

procedure TdmPropiedades.unqryValoresBeforePost(DataSet: TDataSet);
begin
  // Tanto el botón Añadir como el navegador pasan por este evento.
  if DataSet.State = dsInsert then
  begin
    DataSet.FieldByName('ID_PROP_PV').AsString :=
      unqryTablaG.FieldByName('CODIGO_PROP_ARTPROP').AsString;
    if DataSet.FieldByName('ESACTIVO_PV').IsNull then
      DataSet.FieldByName('ESACTIVO_PV').AsString := 'S';
  end;
  if ExisteFila('SELECT 1 FROM fza_propiedades_valores ' +
    'WHERE ID_PROP_PV = :P AND UPPER(TRIM(PV)) = UPPER(TRIM(:V)) ' +
    'AND ID_PV_ARTPROP <> :ID',
    [DataSet.FieldByName('ID_PROP_PV').AsString,
     Trim(DataSet.FieldByName('PV').AsString),
     DataSet.FieldByName('ID_PV_ARTPROP').AsInteger]) then
    raise EValidacionBBDD.Create(SValorPropRepetido);
  ActualizarAuditoria(DataSet);
  FEncolarPreciosValorPrestaShop :=
    (DataSet.State = dsEdit) and
    ValorPropiedadAfectaDescuentoPrestaShop(
      TUniQuery(DataSet).Connection,
      DataSet.FieldByName('ID_PV_ARTPROP').AsInteger,
      IdentidadSesion.Usuario);
end;

procedure TdmPropiedades.unqryValoresBeforeDelete(DataSet: TDataSet);
begin
  if ExisteFila('SELECT 1 FROM fza_articulos_propiedades ' +
    'WHERE ID_PV_ARTPROP = :V',
    [DataSet.FieldByName('ID_PV_ARTPROP').AsInteger]) then
    raise EValidacionBBDD.Create(SValorPropAsignado);
  FEncolarPreciosValorPrestaShop :=
    ValorPropiedadAfectaDescuentoPrestaShop(
      TUniQuery(DataSet).Connection,
      DataSet.FieldByName('ID_PV_ARTPROP').AsInteger,
      IdentidadSesion.Usuario);
end;

procedure TdmPropiedades.unqryTablaGAfterInsert(DataSet: TDataSet);
begin
  DataSet.FieldByName('ESACTIVO_PROP').AsString := 'S';
end;

initialization
  RegistrarDataModule(TdmPropiedades);
  ForceReferenceToClass(TdmPropiedades);
end.
