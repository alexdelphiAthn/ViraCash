{******************************************************************************}
{                                                                              }
{  Modulo:       inLibPermisosAdmin                                            }
{    Tipo:       Libreria                                                      }
{ Version:       1.1.0                                                         }
{   Fecha:       01/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripcion:                                                                }
{    Contratos y reglas de administracion de permisos. La persistencia se      }
{    resuelve mediante puertos de consulta y edicion.                          }
{******************************************************************************}
unit inLibPermisosAdmin;

interface

uses
  System.SysUtils, System.Generics.Collections,
  inLibContextoSesionIntf;

type
  TTipoSujeto = (tsTodos, tsGrupo, tsUsuario);
  TPermisoSujeto = record
    Tipo: TTipoSujeto;
    Nombre: string;
    Grupo: string;
    EsAdmin: Boolean;
  end;
  TPermisoCodigo = record
    Codigo: string;
    Descripcion: string;
  end;
  IConsultaPermisosAdmin = interface
    ['{B73FA01B-8230-4919-A75A-A389581538F9}']
    function ListarSujetos: TArray<TPermisoSujeto>;
    function CatalogoCodigos: TArray<TPermisoCodigo>;
    function CargarExplicitos(
      const ASujeto: string): TDictionary<string, string>;
  end;
  IEdicionPermisosAdmin = interface
    ['{33C1A383-C20D-4C6F-8D74-A2FBA6AB8B73}']
    procedure Aplicar(const ASujeto, AValor, AUsuario: string;
      const AReglas: TArray<TPermisoCodigo>);
    function Copiar(const AOrigen, ADestino, AUsuario: string;
      AReemplazar, ASoloMenu: Boolean): Integer;
  end;
  TRepositoriosPermisosAdmin = record
    Consulta: IConsultaPermisosAdmin;
    Edicion: IEdicionPermisosAdmin;
  end;
  TPermisosAdmin = class
  public
    class function ListarSujetos(
      const ARepositorio: IConsultaPermisosAdmin): TArray<TPermisoSujeto>;
    class function CatalogoCodigos(
      const ARepositorio: IConsultaPermisosAdmin): TArray<TPermisoCodigo>;
    class function CargarExplicitos(
      const ARepositorio: IConsultaPermisosAdmin;
      const ASujeto: string): TDictionary<string, string>;
    class procedure Aplicar(
      const ARepositorio: IEdicionPermisosAdmin;
      const AContextoSesion: IContextoSesionAplicacion;
      const ASujeto, AValor: string; const AReglas: TArray<TPermisoCodigo>);
    class function Copiar(
      const ARepositorio: IEdicionPermisosAdmin;
      const AContextoSesion: IContextoSesionAplicacion;
      const AOrigen, ADestino: string;
      AReemplazar, ASoloMenu: Boolean): Integer;
  end;

implementation

class function TPermisosAdmin.ListarSujetos(
  const ARepositorio: IConsultaPermisosAdmin): TArray<TPermisoSujeto>;
begin
  if ARepositorio = nil then
    Result := nil
  else
    Result := ARepositorio.ListarSujetos;
end;

class function TPermisosAdmin.CatalogoCodigos(
  const ARepositorio: IConsultaPermisosAdmin): TArray<TPermisoCodigo>;
begin
  if ARepositorio = nil then
    Result := nil
  else
    Result := ARepositorio.CatalogoCodigos;
end;

class function TPermisosAdmin.CargarExplicitos(
  const ARepositorio: IConsultaPermisosAdmin;
  const ASujeto: string): TDictionary<string, string>;
begin
  if ARepositorio = nil then
    Result := TDictionary<string, string>.Create
  else
    Result := ARepositorio.CargarExplicitos(ASujeto);
end;

class procedure TPermisosAdmin.Aplicar(
  const ARepositorio: IEdicionPermisosAdmin;
  const AContextoSesion: IContextoSesionAplicacion;
  const ASujeto, AValor: string; const AReglas: TArray<TPermisoCodigo>);
begin
  if (ARepositorio <> nil) and (AContextoSesion <> nil) and
     (Length(AReglas) > 0) and (ASujeto <> '') and
     ((AValor = 'S') or (AValor = 'N') or (AValor = '')) then
    ARepositorio.Aplicar(ASujeto, AValor, AContextoSesion.Identidad.Usuario,
      AReglas);
end;

class function TPermisosAdmin.Copiar(
  const ARepositorio: IEdicionPermisosAdmin;
  const AContextoSesion: IContextoSesionAplicacion;
  const AOrigen, ADestino: string;
  AReemplazar, ASoloMenu: Boolean): Integer;
begin
  Result := 0;
  if (ARepositorio <> nil) and (AContextoSesion <> nil) then
    Result := ARepositorio.Copiar(
      AOrigen,
      ADestino,
      AContextoSesion.Identidad.Usuario,
      AReemplazar,
      ASoloMenu);
end;

end.
