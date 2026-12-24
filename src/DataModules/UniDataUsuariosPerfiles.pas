{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataUsuariosPerfiles                                       }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de perfiles por usuario.                                      }
{    Contenedor de consultas sobre fza_perfiles filtradas por usuario y grupo. }
{******************************************************************************}
unit UniDataUsuariosPerfiles;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, UniDataGen, Data.DB, MemDS, DBAccess, Uni,
  inLibUser, UniDataConn;

type
  TdmUsuariosPerfiles = class(TdmBase)
  private
    FDestinatarioAnterior: string;
    FPantallaAnterior: string;
    FAjusteAnterior: string;
    procedure ComprobarEditable(DataSet: TDataSet);
    procedure AntesDeEditar(DataSet: TDataSet);
    procedure ValidarPerfil(DataSet: TDataSet);
  protected
    procedure DoCreate; override;
  public
    function EsConsultaInterna: Boolean;
  end;

implementation

{%CLASSGROUP 'Vcl.Controls.TControl'}

uses
  System.StrUtils, inLibErroresBBDD;

resourcestring
  SConsultaInterna = 'Las consultas internas son de solo lectura.';
  SFaltaDestinatario = 'Indica un usuario, un grupo o Todos.';
  SFaltaPantalla = 'Indica la pantalla del perfil.';
  SFaltaAjuste = 'Indica el ajuste del perfil.';
  SDestinatarioInexistente = 'No existe un usuario o grupo llamado «%s».';
  SPerfilDuplicado = 'Ya existe ese ajuste para la pantalla y el ' +
    'destinatario indicados.';

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

procedure TdmUsuariosPerfiles.DoCreate;
begin
  inherited;
  unqryTablaG.BeforeEdit := AntesDeEditar;
  unqryTablaG.BeforeDelete := ComprobarEditable;
  unqryTablaG.BeforePost := ValidarPerfil;
end;

// Incluye las consultas de los módulos de datos y el catálogo SQL.
function TdmUsuariosPerfiles.EsConsultaInterna: Boolean;
var
  Pantalla, Ajuste: string;
begin
  Pantalla := Trim(unqryTablaG.FieldByName('KEY_USUPER').AsString);
  Ajuste := Trim(unqryTablaG.FieldByName('SUBKEY_USUPER').AsString);
  Result := StartsText('SQL_REPOSITORIOS', Pantalla) or
    StartsText('SQL__', Ajuste) or SameText('oGetSQLFromDB', Ajuste) or
    ContainsText(Ajuste, 'unqry') or ContainsText(Ajuste, 'unstrdprc');
end;

procedure TdmUsuariosPerfiles.ComprobarEditable(DataSet: TDataSet);
begin
  if EsConsultaInterna then
    raise EValidacionBBDD.Create(SConsultaInterna);
end;

procedure TdmUsuariosPerfiles.AntesDeEditar(DataSet: TDataSet);
begin
  ComprobarEditable(DataSet);
  FDestinatarioAnterior := DataSet.FieldByName('USUARIO_GRUPO_USUPER').AsString;
  FPantallaAnterior := DataSet.FieldByName('KEY_USUPER').AsString;
  FAjusteAnterior := DataSet.FieldByName('SUBKEY_USUPER').AsString;
end;

procedure TdmUsuariosPerfiles.ValidarPerfil(DataSet: TDataSet);
const
  SQL_BUSCAR =
    'SELECT 1 FROM fza_usuarios_perfiles WHERE USUARIO_GRUPO_USUPER = :D ' +
    'AND KEY_USUPER = :P AND SUBKEY_USUPER = :A';
  SQL_EXCLUIR_ORIGINAL =
    ' AND NOT (USUARIO_GRUPO_USUPER = :D0 AND KEY_USUPER = :P0 ' +
    'AND SUBKEY_USUPER = :A0)';
var
  Destinatario, Pantalla, Ajuste: string;
  Duplicado: Boolean;
begin
  ComprobarEditable(DataSet);
  Destinatario := Trim(DataSet.FieldByName('USUARIO_GRUPO_USUPER').AsString);
  Pantalla := Trim(DataSet.FieldByName('KEY_USUPER').AsString);
  Ajuste := Trim(DataSet.FieldByName('SUBKEY_USUPER').AsString);
  if Destinatario = '' then
    raise EValidacionBBDD.Create(SFaltaDestinatario);
  if Pantalla = '' then
    raise EValidacionBBDD.Create(SFaltaPantalla);
  if Ajuste = '' then
    raise EValidacionBBDD.Create(SFaltaAjuste);
  if SameText(Destinatario, 'Todos') then
    Destinatario := 'Todos'
  else if not ExisteFila('SELECT 1 FROM fza_usuarios WHERE USUARIO_USU = :U',
    [Destinatario]) and not ExisteFila('SELECT 1 FROM fza_usuarios_grupos ' +
    'WHERE GRUPO_USUGRP = :G', [Destinatario]) then
    raise EValidacionBBDD.CreateFmt(SDestinatarioInexistente, [Destinatario]);
  if DataSet.State = dsInsert then
    Duplicado := ExisteFila(SQL_BUSCAR, [Destinatario, Pantalla, Ajuste])
  else
    Duplicado := ExisteFila(SQL_BUSCAR + SQL_EXCLUIR_ORIGINAL,
      [Destinatario, Pantalla, Ajuste, FDestinatarioAnterior,
       FPantallaAnterior, FAjusteAnterior]);
  if Duplicado then
    raise EValidacionBBDD.Create(SPerfilDuplicado);
  DataSet.FieldByName('USUARIO_GRUPO_USUPER').AsString := Destinatario;
  DataSet.FieldByName('KEY_USUPER').AsString := Pantalla;
  DataSet.FieldByName('SUBKEY_USUPER').AsString := Ajuste;
  unqryTablaGBeforePost(DataSet);
end;

initialization
  RegistrarDataModule(TdmUsuariosPerfiles);
  ForceReferenceToClass(TdmUsuariosPerfiles);
end.
