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
  TConfirmarUsuario = reference to function(const AUsuario: string): Boolean;

  TdmUsuarios = class(TdmBase)
    unqryGrupos: TUniQuery;
    dsGrupos: TDataSource;
    unqryEmpresas: TUniQuery;
    dsEmpresas: TDataSource;
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
    procedure unqryTablaGAfterInsert(DataSet: TDataSet);
    procedure unqryTablaGAfterPost(DataSet: TDataSet);
    procedure unqryTablaGBeforeDelete(DataSet: TDataSet);
    procedure DataModuleCreate(Sender: TObject);
  private
    FAvisarSinUbicacion: Boolean;
    FConfirmarDesactivarPropio: TConfirmarUsuario;
    function EsGrupoAdministrador(const AGrupo: string): Boolean;
    function HayOtroAdministrador(const AUsuario: string): Boolean;
    procedure ValidarPerdidaAcceso(ADataSet: TDataSet);
    procedure ValidarUbicacionDefecto(ADataSet: TDataSet);
    function UsuarioEsGrupo(sUsuario:string):boolean;
  public
    // El form empuja su dsTablaG; el DM ya no usa GetOwnerForm.
    procedure AsignarMaestroCabecera(ADataSource: TDataSource); override;
    // FZ-ISSUE-1023: la razón social viene del JOIN de vi_usuarios y no se
    // graba (SQLUpdate solo toca fza_usuarios); se alinea con la empresa.
    procedure ActualizarRazonSocialEmpresa;
    // La pantalla pregunta antes de que alguien desactive su usuario.
    property ConfirmarDesactivarPropio: TConfirmarUsuario
      read FConfirmarDesactivarPropio write FConfirmarDesactivarPropio;
  end;

implementation

uses
  System.Variants, inLibCadenas, inLibErroresBBDD, inLibMsgConfiguracion,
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
  if FAvisarSinUbicacion then
  begin
    FAvisarSinUbicacion := False;
    NotificarError(Format(SAvisoUsuarioSinUbicacion,
      [DataSet.FieldByName('USUARIO_USU').AsString]));
  end;
end;

// FZ-ISSUE-2183: al borrarlo se perdía quién hizo sus operaciones, y otro
// usuario con el mismo nombre parecía su autor.
procedure TdmUsuarios.unqryTablaGBeforeDelete(DataSet: TDataSet);
const
  SQL_USOS: array[0..5] of string = (
    'SELECT 1 FROM fza_caja_operaciones WHERE USUARIO_ALTA = :U',
    'SELECT 1 FROM fza_caja_arqueos WHERE USUARIO_ALTA = :U',
    'SELECT 1 FROM fza_facturas WHERE USUARIO_ALTA = :U',
    'SELECT 1 FROM fza_albaranes WHERE USUARIO_ALTA = :U',
    'SELECT 1 FROM fza_albaranes_compra WHERE USUARIO_ALTA = :U',
    'SELECT 1 FROM fza_facturas_compra WHERE USUARIO_ALTA = :U');
var
  sSql: string;
  sUsuario: string;
begin
  sUsuario := DataSet.FieldByName('USUARIO_USU').AsString;
  if (DataSet.FieldByName('ESACTIVO_USU').AsString = 'S') and
     EsGrupoAdministrador(DataSet.FieldByName('GRUPO_USU').AsString) and
     not HayOtroAdministrador(sUsuario) then
    raise EValidacionBBDD.CreateFmt(SErrorUnicoAdministrador, [sUsuario]);
  for sSql in SQL_USOS do
  begin
    if ExisteFila(sSql, [sUsuario]) then
      raise EValidacionBBDD.CreateFmt(SErrorBorrarUsuarioConOperaciones,
        [sUsuario]);
  end;
end;

function TdmUsuarios.EsGrupoAdministrador(const AGrupo: string): Boolean;
begin
  Result := ExisteFila('SELECT 1 FROM fza_usuarios_grupos ' +
    'WHERE GRUPO_USUGRP = :G AND ESGRUPOADMINISTRADOR_USUGRP = ''S''',
    [AGrupo]);
end;

function TdmUsuarios.HayOtroAdministrador(const AUsuario: string): Boolean;
begin
  Result := ExisteFila('SELECT 1 FROM fza_usuarios U ' +
    'JOIN fza_usuarios_grupos G ON G.GRUPO_USUGRP = U.GRUPO_USU ' +
    'WHERE U.ESACTIVO_USU = ''S'' ' +
    'AND G.ESGRUPOADMINISTRADOR_USUGRP = ''S'' ' +
    'AND U.USUARIO_USU <> :U', [AUsuario]);
end;

// FZ-ISSUE-2256: un administrador se desactivaba a sí mismo sin aviso, y con
// uno solo el programa quedaba sin nadie que lo gestionara.
procedure TdmUsuarios.ValidarPerdidaAcceso(ADataSet: TDataSet);
var
  bEraActivo: Boolean;
  bSigueActivo: Boolean;
  oGrupo: TField;
  sUsuario: string;
begin
  if ADataSet.State = dsEdit then
  begin
    sUsuario := ADataSet.FieldByName('USUARIO_USU').AsString;
    oGrupo := ADataSet.FieldByName('GRUPO_USU');
    bEraActivo :=
      VarToStr(ADataSet.FieldByName('ESACTIVO_USU').OldValue) = 'S';
    bSigueActivo := ADataSet.FieldByName('ESACTIVO_USU').AsString = 'S';
    if bEraActivo and EsGrupoAdministrador(VarToStr(oGrupo.OldValue)) and
       not (bSigueActivo and EsGrupoAdministrador(oGrupo.AsString)) and
       not HayOtroAdministrador(sUsuario) then
      raise EValidacionBBDD.CreateFmt(SErrorUnicoAdministrador, [sUsuario]);
    if bEraActivo and not bSigueActivo and
       SameText(sUsuario, IdentidadSesion.Usuario) and
       Assigned(FConfirmarDesactivarPropio) and
       not FConfirmarDesactivarPropio(sUsuario) then
      Abort;
  end;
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
  // FZ-ISSUE-2184: Grabar un alta vacía no hacía nada ni decía qué faltaba.
  if (DataSet.State = dsInsert) and
     (Trim(unqryTablaG.FindField('USUARIO_USU').AsString) = '') then
    raise ECampoObligatorioBBDD.Create('USUARIO_USU',
      Format(SErrorBBDDCampoObligatorio, [SEtiquetaNombreUsuario]));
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
    ValidarPerdidaAcceso(DataSet);
    ValidarUbicacionDefecto(DataSet);
    ActualizarRazonSocialEmpresa;
    // FZ-ISSUE-2180: sin tienda se podía preparar la venta y no cobrarla.
    FAvisarSinUbicacion := (DataSet.State = dsInsert) and
      ((Trim(DataSet.FieldByName('EMPRESA_DEFECTO_USU').AsString) = '') or
       (Trim(DataSet.FieldByName('ALMACEN_DEFECTO_USU').AsString) = '') or
       (Trim(DataSet.FieldByName('CAJA_DEFECTO_USU').AsString) = ''));
  end;
end;

initialization
  RegistrarDataModule(TdmUsuarios);
  ForceReferenceToClass(TdmUsuarios);
end.
