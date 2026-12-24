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
    function NombreCompartido(const AGrupo: string): Boolean;
    procedure ValidarGrupo(DataSet: TDataSet);
    procedure BorrarPermisosGrupo(DataSet: TDataSet);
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

resourcestring
  SGrupoSinNombre = 'Indica el nombre del grupo.';
  SGrupoDuplicado = 'Ya existe un grupo con ese nombre.';
  SGrupoNombreCompartido =
    'El nombre está reservado para Todos o pertenece a un usuario. ' +
    'Elige otro nombre de grupo.';
  SGrupoPermisosPrevios =
    'Hay permisos anteriores a nombre de «%s». Revísalos en ' +
    'Permisos (tabla) antes de usar ese nombre.';
  SPreguntaNuevoGrupo =
    '«%s» heredará los permisos de Todos y los accesos predeterminados. ' +
    'Revisa Permisos antes de añadir usuarios. ¿Crear el grupo?';
  SPreguntaNuevoGrupoAdministrador =
    'Los miembros de «%s» tendrán acceso de administrador. ' +
    '¿Crear el grupo?';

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
  unqryTablaG.BeforePost := ValidarGrupo;
  unqryTablaG.BeforeDelete := BorrarPermisosGrupo;
  unqryTablaG.AfterDelete := ConfirmarBorradoTransaccional;
  unqryTablaG.OnDeleteError := ErrorBorradoTransaccional;
  unqryUsuariosGrupo.SQLInsert.Text := SQL_ANADIR_MIEMBRO;
  unqryUsuariosGrupo.SQLDelete.Text := SQL_SACAR_MIEMBRO;
  unqryUsuariosGrupo.BeforePost := ValidarMiembro;
  unqryUsuariosGrupo.AfterPost := RefrescarMiembro;
  unqryUsuariosGrupo.BeforeDelete := ConfirmarSalidaMiembro;
  // unqryUsuariosGrupo.Open movido a AbrirDetalles.
end;

// Los permisos usan el mismo campo para usuarios, grupos y Todos.
function TdmGrupos.NombreCompartido(const AGrupo: string): Boolean;
begin
  Result := SameText(AGrupo, 'Todos') or
    ExisteFila('SELECT 1 FROM fza_usuarios WHERE USUARIO_USU = :N',
      [AGrupo]);
end;

procedure TdmGrupos.ValidarGrupo(DataSet: TDataSet);
var
  Grupo, Pregunta: string;
begin
  if DataSet.State = dsInsert then
  begin
    Grupo := Trim(DataSet.FieldByName('GRUPO_USUGRP').AsString);
    if Grupo = '' then
      raise EValidacionBBDD.Create(SGrupoSinNombre);
    if ExisteFila('SELECT 1 FROM fza_usuarios_grupos ' +
      'WHERE GRUPO_USUGRP = :G', [Grupo]) then
      raise EValidacionBBDD.Create(SGrupoDuplicado);
    if NombreCompartido(Grupo) then
      raise EValidacionBBDD.Create(SGrupoNombreCompartido);
    if ExisteFila('SELECT 1 FROM fza_permisos ' +
      'WHERE USUARIO_GRUPO_PERM = :G', [Grupo]) then
      raise EValidacionBBDD.CreateFmt(SGrupoPermisosPrevios, [Grupo]);
    DataSet.FieldByName('GRUPO_USUGRP').AsString := Grupo;
    if DataSet.FieldByName('ESGRUPOADMINISTRADOR_USUGRP').AsString = 'S' then
      Pregunta := SPreguntaNuevoGrupoAdministrador
    else
      Pregunta := SPreguntaNuevoGrupo;
    if not SolicitarConfirmacion(Format(Pregunta, [Grupo])) then
      Abort;
  end;
  unqryTablaGBeforePost(DataSet);
end;

procedure TdmGrupos.BorrarPermisosGrupo(DataSet: TDataSet);
var
  Grupo: string;
  Consulta: TUniQuery;
begin
  Grupo := Trim(DataSet.FieldByName('GRUPO_USUGRP').AsString);
  IniciarBorradoTransaccional;
  try
    ComprobarGrupoSinUsuarios(DataSet);
    if not NombreCompartido(Grupo) then
    begin
      Consulta := TUniQuery.Create(nil);
      try
        Consulta.Connection := unqryTablaG.Connection;
        Consulta.SQL.Text :=
          'DELETE FROM fza_permisos WHERE USUARIO_GRUPO_PERM = :G';
        Consulta.ParamByName('G').AsString := Grupo;
        Consulta.ExecSQL;
      finally
        Consulta.Free;
      end;
    end;
  except
    RevertirBorradoTransaccional;
    raise;
  end;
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
      ' ORDER BY USUARIO_USU FOR UPDATE';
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
