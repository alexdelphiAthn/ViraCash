{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataIvasGrupos                                             }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de grupos de IVA.                                             }
{    Mantenimiento de fza_ivas_grupos para la clasificación fiscal por zonas.  }
{******************************************************************************}
unit UniDataIvasGrupos;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, System.Variants, UniDataGen, Data.DB,
  MemDS, DBAccess, Uni, inLibUser, inLibCadenas,
  UniDataValoresAutomaticosRepositorio;

type
  TdmIvasGrupos = class(TdmBase)
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
    procedure DataModuleCreate(Sender: TObject);
    procedure unqryTablaGAfterDelete(DataSet: TDataSet);
    procedure unqryTablaGAfterInsert(DataSet: TDataSet);
    procedure unqryTablaGAfterPost(DataSet: TDataSet);
    procedure unqryTablaGBeforeDelete(DataSet: TDataSet);
  private
    FEncolarPrecioPrestaShop: Boolean;
    function GrupoAfectaPrestaShop(
      AConexion: TUniConnection;
      const AGrupoActual, AGrupoAnterior: string): Boolean;
    function UsosZona(const AZona: string): string;
    procedure ComprobarZonaPredeterminada(const AZona: string);
  public
    procedure GetCodigoAutoIvaGrupo;
  end;

implementation

uses
  inLibMsgComun, inLibErroresBBDD, UniDataPrestaShopEncolado;

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

procedure TdmIvasGrupos.unqryTablaGAfterInsert(DataSet: TDataSet);
begin
  inherited;
  unqryTablaG.FindField('IVA_IVAGRP').AsString := '0';
  unqryTablaG.FindField('ESIRPF_IMP_INCL_IVA_IVAGRP').AsString := 'N';
  unqryTablaG.FindField('ESIVAAGRICOLA_IVA_IVAGRP').AsString := 'N';
  unqryTablaG.FindField('ESAPLICA_RE_IVA_IVAGRP').AsString := 'S';
  unqryTablaG.FindField('ESDEFAULT_IVA_IVAGRP').AsString := 'N';
  unqryTablaG.FindField('PALABRA_REPORTS_IVA_IVAGRP').AsString := 'IVA';
end;

procedure TdmIvasGrupos.unqryTablaGAfterDelete(DataSet: TDataSet);
begin
  try
    if FEncolarPrecioPrestaShop then
      EncolarTodosWebPrestaShop(
        TUniQuery(DataSet).Connection,
        True,
        False,
        IdentidadSesion.Usuario);
  finally
    FEncolarPrecioPrestaShop := False;
  end;
end;

procedure TdmIvasGrupos.unqryTablaGAfterPost(DataSet: TDataSet);
begin
  try
    if FEncolarPrecioPrestaShop then
      EncolarTodosWebPrestaShop(
        TUniQuery(DataSet).Connection,
        True,
        False,
        IdentidadSesion.Usuario);
  finally
    FEncolarPrecioPrestaShop := False;
  end;
end;

procedure TdmIvasGrupos.unqryTablaGBeforeDelete(DataSet: TDataSet);
var
  sZona: string;
  sUsos: string;
begin
  sZona := DataSet.FieldByName('IVA_IVAGRP').AsString;
  sUsos := UsosZona(sZona);
  if sUsos <> '' then
    raise EValidacionBBDD.CreateFmt(SErrorBorrarZonaIvaEnUso,
      [sZona, sUsos]);
  FEncolarPrecioPrestaShop := GrupoAfectaPrestaShop(
    TUniQuery(DataSet).Connection,
    sZona,
    '');
end;

// Empresas y tipos de IVA que usan la zona, uno por línea. Vacía si se
// puede borrar: sin zona, la empresa vendería al 0 % (FZ-ISSUE-2106).
function TdmIvasGrupos.UsosZona(const AZona: string): string;
var
  oConsulta: TUniQuery;
  sFormato: string;
begin
  Result := '';
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    oConsulta.SQL.Text :=
      'SELECT 0 AS TIPO, CODIGO_EMP_EMP AS CODIGO, ' +
      '       RAZON_SOCIAL_EMP AS NOMBRE ' +
      '  FROM fza_empresas ' +
      ' WHERE GRUPO_ZONA_IVA_EMP = :ZONA_EMPRESA ' +
      ' UNION ALL ' +
      'SELECT 1, CODIGO_IVA, DESCRIPCION_IVA_IVAGRP ' +
      '  FROM fza_ivas ' +
      ' WHERE IVA_IVAGRP = :ZONA_TIPO ' +
      ' ORDER BY TIPO, CODIGO ' +
      ' LIMIT 10';
    oConsulta.ParamByName('ZONA_EMPRESA').AsString := AZona;
    oConsulta.ParamByName('ZONA_TIPO').AsString := AZona;
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      if oConsulta.FieldByName('TIPO').AsInteger = 0 then
        sFormato := SUsoZonaIvaEmpresa
      else
        sFormato := SUsoZonaIvaTipo;
      if Result <> '' then
        Result := Result + #13#10;
      Result := Result + Format(sFormato,
        [oConsulta.FieldByName('CODIGO').AsString,
         oConsulta.FieldByName('NOMBRE').AsString]);
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

// Solo puede haber una zona por defecto. AZona es la que se está grabando;
// vacía en un alta.
procedure TdmIvasGrupos.ComprobarZonaPredeterminada(const AZona: string);
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    oConsulta.SQL.Text :=
      'SELECT IVA_IVAGRP, DESCRIPCION_IVA_IVAGRP ' +
      '  FROM fza_ivas_grupos ' +
      ' WHERE ESDEFAULT_IVA_IVAGRP = ''S'' ' +
      '   AND IVA_IVAGRP <> :ZONA ' +
      ' LIMIT 1';
    oConsulta.ParamByName('ZONA').AsString := AZona;
    oConsulta.Open;
    if not oConsulta.IsEmpty then
      raise EValidacionBBDD.CreateFmt(SErrorZonaIvaPredeterminadaExistente,
        [oConsulta.FieldByName('IVA_IVAGRP').AsString,
         oConsulta.FieldByName('DESCRIPCION_IVA_IVAGRP').AsString]);
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TdmIvasGrupos.GrupoAfectaPrestaShop(
  AConexion: TUniConnection;
  const AGrupoActual, AGrupoAnterior: string): Boolean;
var
  sGrupoPrestaShop: string;
begin
  sGrupoPrestaShop := LeerGrupoIvaEmpresaPrestaShop(
    AConexion,
    IdentidadSesion.Usuario);
  Result := (sGrupoPrestaShop <> '') and
    (SameText(Trim(AGrupoActual), sGrupoPrestaShop) or
     SameText(Trim(AGrupoAnterior), sGrupoPrestaShop));
end;

procedure TdmIvasGrupos.unqryTablaGBeforePost(DataSet: TDataSet);
var
  sCodigo, sCodigoAnterior, sDescripcion: string;
begin
  inherited;
  FEncolarPrecioPrestaShop := False;
  if Trim(unqryTablaG.FindField('DESCRIPCION_IVA_IVAGRP').AsString) = '' then
    raise EValidacionBBDD.Create(SErrorZonaIvaSinDescripcion);
  // Sin código, el alta toma el siguiente número libre.
  if (DataSet.State = dsInsert) and
     (Trim(unqryTablaG.FindField('IVA_IVAGRP').AsString) = '') then
    unqryTablaG.FindField('IVA_IVAGRP').AsString := '0';
  sCodigo := Trim(unqryTablaG.FindField('IVA_IVAGRP').AsString);
  sDescripcion :=
    Trim(unqryTablaG.FindField('DESCRIPCION_IVA_IVAGRP').AsString);
    if (sDescripcion = '') or
       SimbolosProhibidos(sDescripcion, PerfilesLectura) then
      raise ERangeError.CreateFmt(SErrorDescripcionGrupoIva,
                                  [sDescripcion]);
    if (sCodigo = '') or
       SimbolosProhibidos(sCodigo, PerfilesLectura) then
      raise ERangeError.CreateFmt(SErrorCodigoGrupoIva,
                                  [sCodigo]);
  sCodigoAnterior := '';
  if DataSet.State = dsEdit then
    sCodigoAnterior := VarToStr(
      DataSet.FieldByName('IVA_IVAGRP').OldValue);
  if unqryTablaG.FindField('ESDEFAULT_IVA_IVAGRP').AsString = 'S' then
    ComprobarZonaPredeterminada(sCodigoAnterior);
  GetCodigoAutoIvaGrupo;
  FEncolarPrecioPrestaShop := GrupoAfectaPrestaShop(
    TUniQuery(DataSet).Connection,
    DataSet.FieldByName('IVA_IVAGRP').AsString,
    sCodigoAnterior);
end;

procedure TdmIvasGrupos.DataModuleCreate(Sender: TObject);
begin
  inherited;
end;

procedure TdmIvasGrupos.GetCodigoAutoIvaGrupo;
begin

  if unqryTablaG.FindField('IVA_IVAGRP').AsString = '0' then
  begin
    unqryTablaG.FindField('IVA_IVAGRP').AsString :=
                          ObtenerSiguienteContador(
                                                   ConexionPrincipal,
                                                   'IG',
                                                   IdentidadSesion.Usuario);
  end;
end;

initialization
  RegistrarDataModule(TdmIvasGrupos);
  ForceReferenceToClass(TdmIvasGrupos);
end.
