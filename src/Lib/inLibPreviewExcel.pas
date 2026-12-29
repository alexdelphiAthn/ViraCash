{******************************************************************************}
{                                                                              }
{  Módulo:       inLibPreviewExcel                                             }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       27/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Contrato neutral para preparar y mostrar una hoja de cálculo.             }
{    La implementación visual se recibe desde la raíz de composición.          }
{******************************************************************************}
unit inLibPreviewExcel;

interface

uses
  System.Classes, Vcl.Forms, dxSpreadSheet, cxGridCustomTableView;

type
  // Referencia calculada de una celda vacía, con su formato nativo.
  TReferenciaExcel = function(ARegistro: TcxCustomGridRecord;
    const ACampo: string; out AValor: Double): Boolean of object;

  IAutorizacionExcelMto = interface
    ['{9E90F8E8-A21D-4F24-A1A3-B2E572BC9609}']
    function PuedeExportar: Boolean;
    function PuedeEditarExcel: Boolean;
    function ClaveExportacionExcel: string;
  end;

  TSesionPreviewExcel = class
  public
    function HojaCalculo: TdxSpreadSheet; virtual; abstract;
    procedure AsignarPopupParent(APadre: TCustomForm); virtual; abstract;
    procedure AsignarNombreArchivo(const ANombre: string); virtual; abstract;
    procedure AsignarInforme(const AIdentificador: string); virtual;
    procedure Mostrar; virtual; abstract;
  end;

  IProveedorPreviewExcel = interface
    ['{B6B9601C-1F3E-465A-8E1A-6265F1E944F4}']
    function Crear(AOwner: TComponent): TSesionPreviewExcel;
  end;
  IContenedorProveedorPreviewExcel = interface
    ['{EB1C2E9E-C719-49FF-AB7F-D6224C283837}']
    function GetProveedorPreviewExcel: IProveedorPreviewExcel;
    property ProveedorPreviewExcel: IProveedorPreviewExcel
      read GetProveedorPreviewExcel;
  end;

function AutorizacionExcelOrigen(AComponente: TComponent):
  IAutorizacionExcelMto;

implementation

uses
  System.SysUtils;

function AutorizacionExcelOrigen(AComponente: TComponent):
  IAutorizacionExcelMto;

  function Buscar(APropietario: TComponent): IAutorizacionExcelMto;
  begin
    Result := nil;
    while Assigned(APropietario) and
      not Supports(APropietario, IAutorizacionExcelMto, Result) do
      APropietario := APropietario.Owner;
  end;

begin
  Result := Buscar(AComponente);
  while not Assigned(Result) and Assigned(AComponente) do
  begin
    if AComponente is TCustomForm then
      Result := Buscar(TCustomForm(AComponente).PopupParent);
    AComponente := AComponente.Owner;
  end;
end;

procedure TSesionPreviewExcel.AsignarInforme(const AIdentificador: string);
begin
end;

end.
