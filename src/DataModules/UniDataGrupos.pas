{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataGrupos                                                 }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de grupos de usuarios.                                        }
{    Mantenimiento de fza_usuarios_grupos y consulta de usuarios asociados al  }
{    grupo.                                                                    }
{******************************************************************************}
unit UniDataGrupos;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, UniDataGen, Data.DB, MemDS, DBAccess, Uni,
  inLibUser;

type
  TdmGrupos = class(TdmBase)
    unqryUsuariosGrupo: TUniQuery;
    dsUsuariosGrupo: TDataSource;
    procedure DataModuleCreate(Sender: TObject);
    procedure InicializarGrupo(DataSet: TDataSet);
  private
    procedure ComprobarGrupoSinUsuarios(DataSet: TDataSet);
    procedure ValidarMiembro(DataSet: TDataSet);
    procedure ConfirmarSalidaMiembro(DataSet: TDataSet);
    procedure RefrescarMiembro(DataSet: TDataSet);
  public
    { Public declarations }
    procedure AbrirDetalles; override;
  end;

implementation

{%CLASSGROUP 'Vcl.Controls.TControl'}

uses
  System.Diagnostics, inLibErroresBBDD, inLibMsgConfiguracion;

const
  // Usuarios que se nombran en el aviso de un grupo que no se puede borrar.
  MAXIMO_USUARIOS_AVISO = 10;
  // Añadir y Borrar en la rejilla de miembros solo cambian el grupo: las
  // cuentas se crean y se eliminan en Usuarios (FZ-ISSUE-2201 y 2202).
  SQL_ANADIR_MIEMBRO =
    'UPDATE fza_usuarios ' +
    '   SET GRUPO_USU = :GRUPO_USU, USUARIO_MODIF = :USUARIO_MODIF ' +
    ' WHERE USUARIO_USU = :USUARIO_USU';
  SQL_SACAR_MIEMBRO =
    'UPDATE fza_usuarios ' +
    '   SET GRUPO_USU = NULL ' +
    ' WHERE USUARIO_USU = :Old_USUARIO_USU';

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

procedure TdmGrupos.DataModuleCreate(Sender: TObject);
begin
  inherited;
  unqryUsuariosGrupo.Connection := ConexionPrincipal;
  unqryTablaG.Connection := ConexionPrincipal;
  unqryTablaG.BeforeDelete := ComprobarGrupoSinUsuarios;
  unqryUsuariosGrupo.SQLInsert.Text := SQL_ANADIR_MIEMBRO;
  unqryUsuariosGrupo.SQLDelete.Text := SQL_SACAR_MIEMBRO;
  unqryUsuariosGrupo.BeforePost := ValidarMiembro;
  unqryUsuariosGrupo.AfterPost := RefrescarMiembro;
  unqryUsuariosGrupo.BeforeDelete := ConfirmarSalidaMiembro;
  // unqryUsuariosGrupo.Open movido a AbrirDetalles.
end;

// Un grupo borrado con usuarios dejaba cuentas activas fuera de la lista
// de Usuarios (FZ-ISSUE-2200).
procedure TdmGrupos.ComprobarGrupoSinUsuarios(DataSet: TDataSet);
var
  oConsulta: TUniQuery;
  sGrupo: string;
  sUsuarios: string;
  iUsuarios: Integer;
begin
  sGrupo := DataSet.FieldByName('GRUPO_USUGRP').AsString;
  sUsuarios := '';
  iUsuarios := 0;
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    oConsulta.SQL.Text :=
      'SELECT USUARIO_USU ' +
      '  FROM fza_usuarios ' +
      ' WHERE GRUPO_USU = :GRUPO ' +
      ' ORDER BY USUARIO_USU';
    oConsulta.ParamByName('GRUPO').AsString := sGrupo;
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      Inc(iUsuarios);
      if iUsuarios <= MAXIMO_USUARIOS_AVISO then
      begin
        if sUsuarios <> '' then
          sUsuarios := sUsuarios + ', ';
        sUsuarios := sUsuarios +
          oConsulta.FieldByName('USUARIO_USU').AsString;
      end;
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
  if iUsuarios > MAXIMO_USUARIOS_AVISO then
    sUsuarios := sUsuarios + '...';
  if iUsuarios > 0 then
    raise EValidacionBBDD.CreateFmt(SErrorBorrarGrupoConUsuarios,
      [sGrupo, sUsuarios]);
end;

procedure TdmGrupos.ValidarMiembro(DataSet: TDataSet);
var
  oConsulta: TUniQuery;
  sUsuario: string;
  sGrupo: string;
  sGrupoActual: string;
begin
  if DataSet.State = dsInsert then
  begin
    sUsuario := Trim(DataSet.FieldByName('USUARIO_USU').AsString);
    // Fila nueva sin nombre: se descarta sin aviso.
    if sUsuario = '' then
      Abort;
    if unqryTablaG.State = dsInsert then
      raise EValidacionBBDD.Create(SErrorGrupoSinGrabarMiembros);
    sGrupo := unqryTablaG.FieldByName('GRUPO_USUGRP').AsString;
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := unqryUsuariosGrupo.Connection;
      oConsulta.SQL.Text :=
        'SELECT USUARIO_USU, GRUPO_USU ' +
        '  FROM fza_usuarios ' +
        ' WHERE USUARIO_USU = :USUARIO';
      oConsulta.ParamByName('USUARIO').AsString := sUsuario;
      oConsulta.Open;
      if oConsulta.IsEmpty then
        raise EValidacionBBDD.CreateFmt(SErrorMiembroGrupoNoExiste,
          [sUsuario]);
      // El nombre se guarda como está dado de alta, no como se teclea.
      sUsuario := oConsulta.FieldByName('USUARIO_USU').AsString;
      sGrupoActual := Trim(oConsulta.FieldByName('GRUPO_USU').AsString);
    finally
      FreeAndNil(oConsulta);
    end;
    if SameText(sGrupoActual, sGrupo) then
      raise EValidacionBBDD.CreateFmt(SErrorMiembroYaEnGrupo, [sUsuario]);
    if (sGrupoActual <> '') and
       not SolicitarConfirmacion(Format(SPreguntaCambiarUsuarioGrupo,
         [sUsuario, sGrupoActual, sGrupo])) then
      Abort;
    DataSet.FieldByName('USUARIO_USU').AsString := sUsuario;
    DataSet.FieldByName('GRUPO_USU').AsString := sGrupo;
  end;
  unqryTablaGBeforePost(DataSet);
end;

procedure TdmGrupos.ConfirmarSalidaMiembro(DataSet: TDataSet);
begin
  if not SolicitarConfirmacion(Format(SPreguntaSacarUsuarioGrupo,
       [DataSet.FieldByName('USUARIO_USU').AsString,
        unqryTablaG.FieldByName('GRUPO_USUGRP').AsString])) then
    Abort;
end;

// La fila añadida solo lleva el nombre: se lee el resto de su cuenta.
procedure TdmGrupos.RefrescarMiembro(DataSet: TDataSet);
begin
  unqryUsuariosGrupo.RefreshRecord;
end;

procedure TdmGrupos.InicializarGrupo(DataSet: TDataSet);
begin
  DataSet.FieldByName('ESGRUPOADMINISTRADOR_USUGRP').AsString := 'N';
end;

procedure TdmGrupos.AbrirDetalles;
var
  swQ: TStopwatch;
begin
  inherited;
  if not unqryUsuariosGrupo.Active then
  begin
    swQ := TStopwatch.StartNew;
    try
      unqryUsuariosGrupo.Open;
      RegistroLog.RegistrarRendimiento('Grupos.AbrirDetalles',
        'unqryUsuariosGrupo OK', swQ.ElapsedMilliseconds);
    except
      on E: Exception do
      begin
        RegistroLog.RegistrarRendimiento('Grupos.AbrirDetalles',
          'unqryUsuariosGrupo ERROR=' + E.Message,
          swQ.ElapsedMilliseconds);
        raise;
      end;
    end;
  end;
end;

initialization
  RegistrarDataModule(TdmGrupos);
  ForceReferenceToClass(TdmGrupos);
end.
