{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataUsuarios                                               }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de usuarios.                                                  }
{    Mantenimiento de fza_usuarios y sus grupos y empresas asignadas.          }
{******************************************************************************}
unit UniDataUsuarios;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, UniDataGen, Data.DB, MemDS, DBAccess, Uni,
  inLibUser, UniDataConn;

type
  TdmUsuarios = class(TdmBase)
    unqryGrupos: TUniQuery;
    dsGrupos: TDataSource;
    unqryEmpresas: TUniQuery;
    dsEmpresas: TDataSource;
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
    procedure unqryTablaGAfterInsert(DataSet: TDataSet);
    procedure unqryTablaGAfterPost(DataSet: TDataSet);
    procedure DataModuleCreate(Sender: TObject);
  private
    procedure ValidarUbicacionDefecto(ADataSet: TDataSet);
    function UsuarioEsGrupo(sUsuario:string):boolean;
  public
    // El form empuja su dsTablaG; el DM ya no usa GetOwnerForm.
    procedure AsignarMaestroCabecera(ADataSource: TDataSource); override;
    // FZ-ISSUE-1023: la razón social viene del JOIN de vi_usuarios y no se
    // graba (SQLUpdate solo toca fza_usuarios); se alinea con la empresa.
    procedure ActualizarRazonSocialEmpresa;
  end;

implementation

uses
  System.Variants, inLibCadenas, inLibMsgConfiguracion,
  inLibContextoSesionIntf, UniDataUbicacionSesion;

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

function TdmUsuarios.UsuarioEsGrupo(sUsuario: string): boolean;
var
  unqrySol:TUniQuery;
begin
  unqrySol := TUniQuery.Create(Self);
  unqrySol.Connection := ConexionPrincipal;
  unqrySol.SQL.Text := 'SELECT * ' +
    '  FROM fza_usuarios_grupos ' +
    ' WHERE GRUPO_USUGRP = :grupo ';
  unqrySol.ParamByName('grupo').AsString := sUsuario;
  unqrySol.Open;
  Result := unqrySol.RecordCount > 0;
  FreeAndNil(unqrySol);
end;

procedure TdmUsuarios.DataModuleCreate(Sender: TObject);
begin
  inherited;
  unqryEmpresas.Connection := ConexionPrincipal;
  unqryGrupos.Connection := ConexionPrincipal;
end;

procedure TdmUsuarios.AsignarMaestroCabecera(ADataSource: TDataSource);
begin
  inherited;
  unqryEmpresas.MasterSource := ADataSource;
end;

procedure TdmUsuarios.ActualizarRazonSocialEmpresa;
var
  fldEmpresa: TField;
  fldRazon: TField;
  vRazon: Variant;
  bSoloLectura: Boolean;
begin
  fldEmpresa := unqryTablaG.FindField('EMPRESA_DEFECTO_USU');
  fldRazon := unqryTablaG.FindField('RAZON_SOCIAL_EMP');
  if (fldEmpresa <> nil) and (fldRazon <> nil) and
     (unqryTablaG.State in dsEditModes) and unqryEmpresas.Active then
  begin
    vRazon := unqryEmpresas.Lookup('CODIGO_EMP_EMP',
      Trim(fldEmpresa.AsString), 'RAZON_SOCIAL_EMP');
    bSoloLectura := fldRazon.ReadOnly;
    fldRazon.ReadOnly := False;
    try
      if VarIsNull(vRazon) or VarIsEmpty(vRazon) then
        fldRazon.Clear
      else
        fldRazon.AsString := VarToStr(vRazon);
    finally
      fldRazon.ReadOnly := bSoloLectura;
    end;
  end;
end;

procedure TdmUsuarios.unqryTablaGAfterInsert(DataSet: TDataSet);
var
  fld: TField;
begin
  inherited;
  // Campos traidos por el JOIN de vi_usuarios (fza_usuarios_grupos y
  // vi_empresas): son de solo lectura y no forman parte del INSERT sobre
  // fza_usuarios. UniDAC los marca Required por ser NOT NULL en su tabla
  // origen, lo que bloquea el alta. Se desactiva la obligatoriedad.
  fld := unqryTablaG.FindField('GRUPO_USUGRP');
  if (fld <> nil) then
    fld.Required := False;
  fld := unqryTablaG.FindField('ESGRUPOADMINISTRADOR_USUGRP');
  if (fld <> nil) then
    fld.Required := False;
  fld := unqryTablaG.FindField('RAZON_SOCIAL_EMP');
  if (fld <> nil) then
    fld.Required := False;
  // Usuario nuevo activo por defecto: caja y traspasos solo listan
  // empleados con ESACTIVO_USU = 'S'.
  fld := unqryTablaG.FindField('ESACTIVO_USU');
  if (fld <> nil) then
    fld.AsString := 'S';
end;

procedure TdmUsuarios.unqryTablaGAfterPost(DataSet: TDataSet);
begin
  // La consulta de refresco relee las columnas derivadas de vi_usuarios.
  unqryTablaG.RefreshRecord;
end;

procedure TdmUsuarios.ValidarUbicacionDefecto(ADataSet: TDataSet);
var
  Empresa, Almacen, Caja: TField;
  Ubicacion: TUbicacionSesion;
  Inexistente: TUbicacionSesionInexistente;

  function CambioUbicacion(ACampo: TField): Boolean;
  begin
    Result := not SameText(Trim(ACampo.AsString),
      Trim(VarToStr(ACampo.OldValue)));
  end;

begin
  Empresa := ADataSet.FieldByName('EMPRESA_DEFECTO_USU');
  Almacen := ADataSet.FieldByName('ALMACEN_DEFECTO_USU');
  Caja := ADataSet.FieldByName('CAJA_DEFECTO_USU');
  if (ADataSet.State = dsInsert) or CambioUbicacion(Empresa) or
     CambioUbicacion(Almacen) or CambioUbicacion(Caja) then
  begin
    Ubicacion := TUbicacionSesion.Crear(Trim(Empresa.AsString),
      Trim(Almacen.AsString), Trim(Caja.AsString));
    Inexistente := ComprobarUbicacionSesion(unqryTablaG.Connection, Ubicacion);
    if (Ubicacion.Almacen = '') and (Ubicacion.Caja <> '') then
      Inexistente.Caja := True;
    if Inexistente.Alguna then
    begin
      NotificarError(Format(SErrorUsuarioUbicacionDefecto,
        [Inexistente.Detalle]));
      Abort;
    end;
  end;
end;

procedure TdmUsuarios.unqryTablaGBeforePost(DataSet: TDataSet);
var
  sUsuario:string;
  bError:Boolean;
begin
  inherited;
  // Insert vacío (accidental): cancelar sin error
  if (DataSet.State = dsInsert) and
     (Trim(unqryTablaG.FindField('USUARIO_USU').AsString) = '') then
    Abort;
  bError := False;
  sUsuario := Trim(unqryTablaG.FindField('USUARIO_USU').AsString);
  if (sUsuario = '') or
     SimbolosProhibidos(sUsuario, PerfilesLectura) then
  begin
    NotificarError(Format(SErrorNombreUsuario, [sUsuario]));
    bError := True;
  end;
  if UsuarioEsGrupo(sUsuario) then
  begin
    NotificarError(Format(
      SErrorUsuarioCoincideGrupo,
      [sUsuario]));
    bError := True;
  end;
  // FZ-ISSUE-397: la fila nueva se grababa al salir de la rejilla con
  // solo el nombre: usuario activo, sin grupo y sin contraseña.
  if (not bError) and (DataSet.State = dsInsert) then
  begin
    if Trim(unqryTablaG.FieldByName('GRUPO_USU').AsString) = '' then
    begin
      NotificarError(Format(SErrorUsuarioNuevoSinGrupo, [sUsuario]));
      bError := True;
    end
    else if Trim(
      unqryTablaG.FieldByName('PASSWORD_USU').AsString) = '' then
    begin
      NotificarError(Format(SErrorUsuarioNuevoSinContrasena, [sUsuario]));
      bError := True;
    end;
  end;
  if bError then
    Abort;
  if DataSet = unqryTablaG then
  begin
    ValidarUbicacionDefecto(DataSet);
    ActualizarRazonSocialEmpresa;
  end;
end;

initialization
  RegistrarDataModule(TdmUsuarios);
  ForceReferenceToClass(TdmUsuarios);
end.
