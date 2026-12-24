{******************************************************************************}
{                                                                              }
{  Modulo:       UniDataPermisosGrupo                                          }
{    Tipo:       Data Module                                                   }
{ Version:       1.0.0                                                         }
{   Fecha:       26/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripcion:                                                                }
{    Data module para el mantenimiento de permisos por grupo.                  }
{******************************************************************************}
unit UniDataPermisosGrupo;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, Data.DB, MemDS, DBAccess, Uni,
  UniDataGen, inLibUser;

type
  TdmPermisosGrupo = class(TdmBase)
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
  private
    FCodigos: TArray<string>;
    procedure ValidarSujeto(const ASujeto: string);
    procedure ValidarPendientes;
  public
    procedure CargarOpciones(ASujetos, ACodigos: TStrings);
    function UsaCambiosDiferidos: Boolean; override;
    function HayCambiosDiferidosDocumento: Boolean; override;
    procedure AplicarCambiosDiferidos; override;
    procedure ConfirmarCambiosDiferidos; override;
    procedure RestaurarCambiosDiferidos; override;
    procedure CancelarCambiosDiferidosDocumento; override;
  end;

implementation

uses
  System.StrUtils, System.Variants, inLibPermisosAdmin,
  UniDataPermisosAdminRepositorio, inLibErroresBBDD;

{$R *.dfm}

resourcestring
  SValorPermisoInvalido = 'El valor del permiso debe ser S o N.';
  SSujetoPermisoInvalido =
    'Elige un usuario o grupo existente, o selecciona Todos.';
  SCodigoPermisoInvalido = 'Elige un código de permiso de la lista.';
  SPermisoRepetido = 'El permiso «%s» ya existe para «%s».';

function CodigoEstructurado(const ACodigo: string): Boolean;
begin
  // El catálogo histórico puede contener una clave libre mal grabada.
  // Una regla siempre identifica ámbito y acción con un punto.
  Result := (Pos('.', ACodigo) > 1) and not ACodigo.EndsWith('.') and
    (Pos('..', ACodigo) = 0) and (Trim(ACodigo) = ACodigo);
end;

procedure TdmPermisosGrupo.CargarOpciones(ASujetos, ACodigos: TStrings);
var
  Consulta: IConsultaPermisosAdmin;
  Sujeto: TPermisoSujeto;
  Permiso: TPermisoCodigo;
begin
  Consulta := CrearRepositoriosPermisosAdmin(unqryTablaG.Connection).Consulta;
  ASujetos.Clear;
  for Sujeto in TPermisosAdmin.ListarSujetos(Consulta) do
    ASujetos.Add(Sujeto.Nombre);
  // El menú aporta también los códigos que aún no tienen ninguna regla.
  for Permiso in TPermisosAdmin.CatalogoCodigos(Consulta) do
    if CodigoEstructurado(Permiso.Codigo) and
       (ACodigos.IndexOf(Permiso.Codigo) < 0) then
      ACodigos.Add(Permiso.Codigo);
  FCodigos := ACodigos.ToStringArray;
end;

procedure TdmPermisosGrupo.ValidarSujeto(const ASujeto: string);
begin
  if (ASujeto = '') or
     (not SameText(ASujeto, 'Todos') and
      not ExisteFila('SELECT 1 WHERE EXISTS (SELECT 1 FROM fza_usuarios ' +
        'WHERE USUARIO_USU = :U) OR EXISTS (SELECT 1 FROM ' +
        'fza_usuarios_grupos WHERE GRUPO_USUGRP = :G)',
        [ASujeto, ASujeto])) then
    raise EValidacionBBDD.Create(SSujetoPermisoInvalido);
end;

procedure TdmPermisosGrupo.unqryTablaGBeforePost(DataSet: TDataSet);
var
  Sujeto, Codigo, Valor: TField;
  ClaveNueva: Boolean;
begin
  Sujeto := DataSet.FieldByName('USUARIO_GRUPO_PERM');
  Codigo := DataSet.FieldByName('CODIGO_PERM');
  Valor := DataSet.FieldByName('VALOR_PERM');
  if (Valor.AsString <> 'S') and (Valor.AsString <> 'N') then
    raise EValidacionBBDD.Create(SValorPermisoInvalido);
  ValidarSujeto(Sujeto.AsString);
  if not CodigoEstructurado(Codigo.AsString) or
     not MatchText(Codigo.AsString, FCodigos) then
    raise EValidacionBBDD.Create(SCodigoPermisoInvalido);
  ClaveNueva := (DataSet.State = dsInsert) or
    not SameText(Sujeto.AsString, VarToStr(Sujeto.OldValue)) or
    not SameText(Codigo.AsString, VarToStr(Codigo.OldValue));
  if ClaveNueva and ExisteFila('SELECT 1 FROM fza_permisos ' +
    'WHERE USUARIO_GRUPO_PERM = :S AND CODIGO_PERM = :C',
    [Sujeto.AsString, Codigo.AsString]) then
    raise EValidacionBBDD.CreateFmt(SPermisoRepetido,
      [Codigo.AsString, Sujeto.AsString]);
  inherited;
end;

function TdmPermisosGrupo.UsaCambiosDiferidos: Boolean;
begin
  Result := True;
end;

function TdmPermisosGrupo.HayCambiosDiferidosDocumento: Boolean;
begin
  Result := unqryTablaG.Active and unqryTablaG.UpdatesPending;
end;

procedure TdmPermisosGrupo.ValidarPendientes;
var
  Tipos: TUpdateRecordTypes;
  Posicion: TBookmark;
  Claves: TStringList;
  Sujeto, Codigo, Clave: string;
begin
  // Dos altas sin confirmar aún no existen en la tabla. Comprobarlas
  // juntas y volver a verificar los destinatarios antes de la escritura.
  Claves := TStringList.Create;
  try
    Claves.Sorted := True;
    Posicion := unqryTablaG.GetBookmark;
    Tipos := unqryTablaG.UpdateRecordTypes;
    unqryTablaG.DisableControls;
    try
      unqryTablaG.UpdateRecordTypes := [rtModified, rtInserted];
      unqryTablaG.First;
      while not unqryTablaG.Eof do
      begin
        Sujeto := unqryTablaG.FieldByName('USUARIO_GRUPO_PERM').AsString;
        Codigo := unqryTablaG.FieldByName('CODIGO_PERM').AsString;
        ValidarSujeto(Sujeto);
        Clave := Sujeto + #9 + Codigo;
        if Claves.IndexOf(Clave) >= 0 then
          raise EValidacionBBDD.CreateFmt(SPermisoRepetido, [Codigo, Sujeto]);
        Claves.Add(Clave);
        unqryTablaG.Next;
      end;
    finally
      try
        unqryTablaG.UpdateRecordTypes := Tipos;
        if unqryTablaG.BookmarkValid(Posicion) then
          unqryTablaG.GotoBookmark(Posicion);
      finally
        unqryTablaG.FreeBookmark(Posicion);
        unqryTablaG.EnableControls;
      end;
    end;
  finally
    Claves.Free;
  end;
end;

procedure TdmPermisosGrupo.AplicarCambiosDiferidos;
begin
  if HayCambiosDiferidosDocumento then
  begin
    ValidarPendientes;
    unqryTablaG.ApplyUpdates;
  end;
end;

procedure TdmPermisosGrupo.ConfirmarCambiosDiferidos;
begin
  if unqryTablaG.Active then
    unqryTablaG.CommitUpdates;
end;

procedure TdmPermisosGrupo.RestaurarCambiosDiferidos;
begin
  if unqryTablaG.Active then
    unqryTablaG.RestoreUpdates;
end;

procedure TdmPermisosGrupo.CancelarCambiosDiferidosDocumento;
begin
  if unqryTablaG.Active then
  begin
    if unqryTablaG.State in dsEditModes then
      unqryTablaG.Cancel;
    unqryTablaG.CancelUpdates;
  end;
end;

initialization
  RegistrarDataModule(TdmPermisosGrupo);
end.
