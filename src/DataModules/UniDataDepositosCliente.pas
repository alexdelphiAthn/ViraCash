{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataDepositosCliente                                       }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de depósitos de cliente.                                      }
{    Mantenimiento de fza_depositos_cliente y su uso en operaciones de caja.   }
{******************************************************************************}
unit UniDataDepositosCliente;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, UniDataGen, Data.DB, MemDS, DBAccess, Uni,
  inLibUser, UniDataConn, inLibContextoSesionIntf;

type
  TdmDepositosCliente = class(TdmBase)
    procedure unqryTablaGBeforeOpen(DataSet: TDataSet);
  private
    FUbicacionConsulta: TUbicacionSesion;
    FUbicacionCaja: TUbicacionSesion;
  public
    procedure AsignarUbicacionCaja(const AUbicacion: TUbicacionSesion);
    function ExisteCliente(const ACodigo: string): Boolean;
    function ConsultaEnUbicacionActual: Boolean;
  end;

implementation

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

procedure TdmDepositosCliente.unqryTablaGBeforeOpen(DataSet: TDataSet);
var
  Ubicacion: TUbicacionSesion;

  procedure AsignarParametro(const ANombre, AValor: string);
  var
    Parametro: TDAParam;
  begin
    Parametro := unqryTablaG.Params.FindParam(ANombre);
    if Assigned(Parametro) then
      Parametro.AsString := AValor;
  end;

begin
  // El perfil y la búsqueda por clave pueden reconstruir el SQL del listado.
  Ubicacion := FUbicacionCaja;
  AsignarParametro('EMPRESA', Ubicacion.Empresa);
  AsignarParametro('ALMACEN', Ubicacion.Almacen);
  AsignarParametro('CAJA', Ubicacion.Caja);
  FUbicacionConsulta := Ubicacion;
end;

procedure TdmDepositosCliente.AsignarUbicacionCaja(
  const AUbicacion: TUbicacionSesion);
begin
  FUbicacionCaja := AUbicacion;
end;

function TdmDepositosCliente.ExisteCliente(const ACodigo: string): Boolean;
var
  Q: TUniQuery;
begin
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := unqryTablaG.Connection;
    Q.SQL.Text := 'SELECT 1 FROM fza_clientes WHERE CODIGO_CLI_CLI = :CLI';
    Q.ParamByName('CLI').AsString := Trim(ACodigo);
    Q.Open;
    Result := not Q.IsEmpty;
  finally
    Q.Free;
  end;
end;

function TdmDepositosCliente.ConsultaEnUbicacionActual: Boolean;
begin
  Result := unqryTablaG.Active and
    SameText(FUbicacionConsulta.Empresa, FUbicacionCaja.Empresa) and
    SameText(FUbicacionConsulta.Almacen, FUbicacionCaja.Almacen) and
    SameText(FUbicacionConsulta.Caja, FUbicacionCaja.Caja);
end;

procedure ForceReferenceToClass(C: TClass); begin end;

initialization
  RegistrarDataModule(TdmDepositosCliente);
  ForceReferenceToClass(TdmDepositosCliente);
end.
