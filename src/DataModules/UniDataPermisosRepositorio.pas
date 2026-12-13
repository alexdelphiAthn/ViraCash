unit UniDataPermisosRepositorio;

interface

uses
  Uni,
  inLibContextoSesionIntf, inLibPermisosIntf, inLibPermisosPersistenciaIntf;

type
  TRepositorioPermisosUniDAC = class(
    TInterfacedObject, IRepositorioPermisos)
  private
    FConexion: TUniConnection;
  public
    constructor Create(AConexion: TUniConnection);
    function CargarReglas(const AIdentidad: TIdentidadPermisos):
      TResultadoLecturaPermisos;
  end;

  TCargadorPermisosUniDAC = class
  public
    class function Cargar(AConexion: TUniConnection;
      const AIdentidad: TIdentidadPermisos): IPermisosAplicacion;
  end;

function CrearPermisosSesion(AConexion: TUniConnection;
  const AContexto: IContextoSesionAplicacion;
  out AError: string): IPermisosAplicacion;

implementation

uses
  inLibMsgComun,
  Data.DB, System.SysUtils, System.Generics.Collections,
  inLibPermisos, inLibPermisosUniDAC;

type
  TPermisosSesionUniDAC = class(TInterfacedObject, IPermisosAplicacion,
    IActualizacionPermisosAplicacion)
  private
    FConexion: TUniConnection;
    FContexto: IContextoSesionAplicacion;
    FActuales: IPermisosAplicacion;
    FError: string;
    function PermisosActuales: IPermisosAplicacion;
    function GetDisponible: Boolean;
    function Evaluar(const ACodigo: string;
      APermisoAusente: TPermisoAusente): TResultadoPermiso;
    function TienePermiso(const ACodigo: string;
      APermisoAusente: TPermisoAusente): Boolean;
  public
    constructor Create(AConexion: TUniConnection;
      const AContexto: IContextoSesionAplicacion);
    procedure Actualizar;
  end;

function CrearPermisosSesion(AConexion: TUniConnection;
  const AContexto: IContextoSesionAplicacion;
  out AError: string): IPermisosAplicacion;
var
  Permisos: TPermisosSesionUniDAC;
begin
  Permisos := TPermisosSesionUniDAC.Create(AConexion, AContexto);
  Result := Permisos;
  Permisos.Actualizar;
  AError := Permisos.FError;
end;

constructor TPermisosSesionUniDAC.Create(AConexion: TUniConnection;
  const AContexto: IContextoSesionAplicacion);
begin
  inherited Create;
  FConexion := AConexion;
  FContexto := AContexto;
end;

procedure TPermisosSesionUniDAC.Actualizar;
var
  Consulta: TUniQuery;
  Gestor: IGestorContextoSesion;
  Actuales: IPermisosAplicacion;
  Identidad: TIdentidadPermisos;
  Regla: TReglaPermiso;
  Reglas: TList<TReglaPermiso>;
  GrupoRaiz, Error: string;
  Disponible: Boolean;
begin
  Identidad := TIdentidadPermisos.Crear(FContexto.Identidad.Usuario, '', False);
  GrupoRaiz := '';
  Disponible := False;
  Error := '';
  if (FConexion = nil) or not FConexion.Connected then
    Error := STextoLaConexionDePermisosNoEstaActivaComun
  else
  begin
    Consulta := TUniQuery.Create(nil);
    Reglas := TList<TReglaPermiso>.Create;
    try
      try
        Consulta.Connection := FConexion;
        Consulta.SQL.Text :=
          'SELECT U.GRUPO_USU, G.ESGRUPOADMINISTRADOR_USUGRP, ' +
          'P.USUARIO_GRUPO_PERM, P.CODIGO_PERM, P.VALOR_PERM ' +
          'FROM fza_usuarios U JOIN fza_usuarios_grupos G ' +
          'ON G.GRUPO_USUGRP = U.GRUPO_USU ' +
          'LEFT JOIN fza_permisos P ON P.USUARIO_GRUPO_PERM ' +
          'IN (U.USUARIO_USU, U.GRUPO_USU, ''Todos'') ' +
          'WHERE U.USUARIO_USU = :USUARIO AND U.ESACTIVO_USU = ''S''';
        Consulta.ParamByName('USUARIO').AsString := Identidad.Usuario;
        Consulta.Open;
        Disponible := not Consulta.IsEmpty;
        if Disponible then
        begin
          Identidad.Grupo := Trim(Consulta.FieldByName('GRUPO_USU').AsString);
          GrupoRaiz := Consulta.FieldByName(
            'ESGRUPOADMINISTRADOR_USUGRP').AsString;
          Identidad.EsAdministrador := SameText(GrupoRaiz, 'S');
          while not Consulta.Eof do
          begin
            if not Consulta.FieldByName('CODIGO_PERM').IsNull then
            begin
              Regla := TReglaPermiso.Crear(
                Consulta.FieldByName('USUARIO_GRUPO_PERM').AsString,
                Consulta.FieldByName('CODIGO_PERM').AsString,
                SameText(Consulta.FieldByName('VALOR_PERM').AsString, 'S'));
              Reglas.Add(Regla);
            end;
            Consulta.Next;
          end;
          Actuales := TPermisosAplicacion.Create(
            Identidad, Reglas.ToArray, True);
        end;
      except
        on E: Exception do
        begin
          Disponible := False;
          Error := E.ClassName + ': ' + E.Message;
        end;
      end;
    finally
      Reglas.Free;
      Consulta.Free;
    end;
  end;
  if not Disponible then
  begin
    Identidad.Grupo := '';
    GrupoRaiz := '';
    Actuales := TPermisosAplicacion.CrearNoDisponible(Identidad);
  end;
  TMonitor.Enter(Self);
  try
    FActuales := Actuales;
  finally
    TMonitor.Exit(Self);
  end;
  if Supports(FContexto, IGestorContextoSesion, Gestor) then
    Gestor.ActualizarGrupo(Identidad.Grupo, GrupoRaiz);
  if (Error <> '') and (Error <> FError) then
    FContexto.LogSesion(Error);
  FError := Error;
end;

function TPermisosSesionUniDAC.PermisosActuales: IPermisosAplicacion;
begin
  TMonitor.Enter(Self);
  try
    Result := FActuales;
  finally
    TMonitor.Exit(Self);
  end;
end;

function TPermisosSesionUniDAC.GetDisponible: Boolean;
begin
  Result := PermisosActuales.Disponible;
end;

function TPermisosSesionUniDAC.Evaluar(const ACodigo: string;
  APermisoAusente: TPermisoAusente): TResultadoPermiso;
begin
  Result := PermisosActuales.Evaluar(ACodigo, APermisoAusente);
end;

function TPermisosSesionUniDAC.TienePermiso(const ACodigo: string;
  APermisoAusente: TPermisoAusente): Boolean;
begin
  Result := Evaluar(ACodigo, APermisoAusente).Permitido;
end;

constructor TRepositorioPermisosUniDAC.Create(
  AConexion: TUniConnection);
begin
  inherited Create;
  FConexion := AConexion;
end;

function TRepositorioPermisosUniDAC.CargarReglas(
  const AIdentidad: TIdentidadPermisos): TResultadoLecturaPermisos;
var
  oConsulta: TUniQuery;
  oRegla: TReglaPermisoPersistida;
  oReglas: TList<TReglaPermisoPersistida>;
begin
  if not Assigned(FConexion) or
     not FConexion.Connected then
  begin
    Result := TResultadoLecturaPermisos.Fallido(
      elpConexionNoDisponible,
      STextoLaConexionDePermisosNoEstaActivaComun);
  end
  else
  begin
    oReglas := TList<TReglaPermisoPersistida>.Create;
    try
      oConsulta := TUniQuery.Create(nil);
      try
        try
          oConsulta.Connection := FConexion;
          oConsulta.SQL.Text :=
            'SELECT USUARIO_GRUPO_PERM, CODIGO_PERM, VALOR_PERM ' +
            '  FROM fza_permisos ' +
            ' WHERE USUARIO_GRUPO_PERM IN (:U, :G, :A)';
          oConsulta.ParamByName('U').AsString := AIdentidad.Usuario;
          oConsulta.ParamByName('G').AsString := AIdentidad.Grupo;
          oConsulta.ParamByName('A').AsString := 'Todos';
          oConsulta.Open;
          while not oConsulta.Eof do
          begin
            oRegla.Sujeto := oConsulta.FieldByName(
              'USUARIO_GRUPO_PERM').AsString;
            oRegla.Codigo := oConsulta.FieldByName(
              'CODIGO_PERM').AsString;
            oRegla.Permitido := SameText(
              oConsulta.FieldByName('VALOR_PERM').AsString, 'S');
            oReglas.Add(oRegla);
            oConsulta.Next;
          end;
          Result := TResultadoLecturaPermisos.Correcto(
            oReglas.ToArray);
        except
          on E: Exception do
          begin
            Result := TResultadoLecturaPermisos.Fallido(
              elpConsultaFallida, E.Message);
          end;
        end;
      finally
        FreeAndNil(oConsulta);
      end;
    finally
      FreeAndNil(oReglas);
    end;
  end;
end;

class function TCargadorPermisosUniDAC.Cargar(
  AConexion: TUniConnection;
  const AIdentidad: TIdentidadPermisos): IPermisosAplicacion;
var
  oRepositorio: IRepositorioPermisos;
begin
  oRepositorio := TRepositorioPermisosUniDAC.Create(AConexion);
  Result := inLibPermisosUniDAC.TCargadorPermisosUniDAC.Cargar(
    oRepositorio, AIdentidad);
end;

end.
