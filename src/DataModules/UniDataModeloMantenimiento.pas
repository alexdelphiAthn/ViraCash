{******************************************************************************}
{                                                                              }
{  Módulo: UniDataModeloMantenimiento                                          }
{  Tipo: Librería                                                              }
{  Versión: 1.0.0                                                              }
{  Fecha: 14/11/2026                                                           }
{  Autor: Alejandro Laorden Hidalgo                                            }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción: Adapta datasets al modelo del mantenimiento.                   }
{                                                                              }
{******************************************************************************}

unit UniDataModeloMantenimiento;

interface

uses
  System.Classes, System.SysUtils, Data.DB,
  inLibMantenimientoMvcIntf;

type
  // No posee el DataSource ni el módulo; la vista los mantiene vivos.
  // El módulo se resuelve al usarlo: puede crearse después del formulario.
  TModeloMantenimientoDatasets = class(TInterfacedObject,
    IModeloMantenimiento)
  private
    FOrigen: TDataSource;
    FObtenerModulo: TFunc<TDataModule>;
  public
    constructor Create(AOrigen: TDataSource;
      const AObtenerModulo: TFunc<TDataModule>);
    function ConsultarEstado: TEstadoMantenimiento;
    function HayCambiosPendientes: Boolean;
    procedure Editar;
    procedure Eliminar;
    procedure Refrescar;
    procedure Cancelar;
  end;

implementation

uses
  inLibDatasets, UniDataGen;

constructor TModeloMantenimientoDatasets.Create(AOrigen: TDataSource;
  const AObtenerModulo: TFunc<TDataModule>);
begin
  inherited Create;
  if AOrigen = nil then
    raise EArgumentNilException.Create('AOrigen');
  if not Assigned(AObtenerModulo) then
    raise EArgumentNilException.Create('AObtenerModulo');
  FOrigen := AOrigen;
  FObtenerModulo := AObtenerModulo;
end;

function TModeloMantenimientoDatasets.ConsultarEstado:
  TEstadoMantenimiento;
begin
  Result := Default(TEstadoMantenimiento);
  Result.Modo := mmInactivo;
  Result.EstaVacio := True;
  if Assigned(FOrigen.DataSet) and FOrigen.DataSet.Active then
  begin
    Result.EstaVacio := FOrigen.DataSet.IsEmpty;
    case FOrigen.State of
      dsBrowse:
        Result.Modo := mmConsulta;
      dsInsert:
        Result.Modo := mmAlta;
      dsEdit:
        Result.Modo := mmModificacion;
    else
      Result.Modo := mmOtro;
    end;
  end;
end;

function TModeloMantenimientoDatasets.HayCambiosPendientes: Boolean;
var
  oModulo: TDataModule;
begin
  Result := DataSetTieneCambiosPendientes(FOrigen.DataSet);
  if not Result then
  begin
    oModulo := FObtenerModulo();
    if Assigned(oModulo) then
      Result := CheckOpenDatasets(oModulo, True) or
        ((oModulo is TdmBase) and
         TdmBase(oModulo).HayCambiosDiferidosDocumento);
  end;
end;

procedure TModeloMantenimientoDatasets.Editar;
begin
  FOrigen.DataSet.Edit;
end;

procedure TModeloMantenimientoDatasets.Eliminar;
begin
  FOrigen.DataSet.Delete;
end;

procedure TModeloMantenimientoDatasets.Refrescar;
var
  Modulo: TDataModule;
begin
  Modulo := FObtenerModulo();
  if (Modulo is TdmBase) and
     (TdmBase(Modulo).ObtenerTablaPrincipal = FOrigen.DataSet) then
    TdmBase(Modulo).RefrescarTablaPrincipal
  else
    FOrigen.DataSet.Refresh;
end;

procedure TModeloMantenimientoDatasets.Cancelar;
var
  Modulo: TDataModule;
begin
  Modulo := FObtenerModulo();
  // El módulo que mantiene un alta provisional coordina también sus
  // datasets para evitar que las vistas relean datos a medio descartar.
  if (Modulo is TdmBase) and
     TdmBase(Modulo).HayCambiosDiferidosDocumento then
    TdmBase(Modulo).CancelarCambiosDiferidosDocumento
  else
  begin
    CancelarDatasets(Modulo, FOrigen.DataSet);
    if Modulo is TdmBase then
      TdmBase(Modulo).CancelarCambiosDiferidosDocumento;
  end;
end;

end.
