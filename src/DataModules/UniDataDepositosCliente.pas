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
  public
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
  Ubicacion := UbicacionSesion;
  AsignarParametro('EMPRESA', Ubicacion.Empresa);
  AsignarParametro('ALMACEN', Ubicacion.Almacen);
  AsignarParametro('CAJA', Ubicacion.Caja);
  FUbicacionConsulta := Ubicacion;
end;

function TdmDepositosCliente.ConsultaEnUbicacionActual: Boolean;
var
  Ubicacion: TUbicacionSesion;
begin
  Ubicacion := UbicacionSesion;
  Result := unqryTablaG.Active and
    SameText(FUbicacionConsulta.Empresa, Ubicacion.Empresa) and
    SameText(FUbicacionConsulta.Almacen, Ubicacion.Almacen) and
    SameText(FUbicacionConsulta.Caja, Ubicacion.Caja);
end;

procedure ForceReferenceToClass(C: TClass); begin end;

initialization
  RegistrarDataModule(TdmDepositosCliente);
  ForceReferenceToClass(TdmDepositosCliente);
end.
