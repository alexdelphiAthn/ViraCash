{******************************************************************************}
{  Módulo:       inLibPromocionTicket                                          }
{    Tipo:       Librería                                                      }
{   Fecha:       24/12/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Texto del ticket con la promoción que rebaja una línea y su importe.      }
{    Lee la regla guardada con la venta: sirve al imprimir y al reimprimir.    }
{******************************************************************************}
unit inLibPromocionTicket;

interface

// Línea de AAncho caracteres con el nombre de la promoción y el descuento
// de la línea ALinea. Vacía si la promoción no rebaja esa línea.
function TextoPromocionLineaTicket(const ARegla, ALinea: string;
  AAncho: Integer): string;
// Nombre de la promoción guardado en la regla de la venta.
function NombrePromocionRegla(const ARegla: string): string;

implementation

uses
  System.SysUtils, System.JSON, inLibMsgTickets;

function ComponerTextoPromocion(const ANombre: string; ADescuento: Double;
  AAncho: Integer): string;
var
  sImporte, sNombre: string;
begin
  sImporte := FormatFloat('#,##0.00', -ADescuento) + ' €';
  sNombre := Trim(STicketPromocionLinea + ' ' + Trim(ANombre));
  sNombre := Copy(sNombre, 1, AAncho - Length(sImporte) - 1);
  Result := sNombre.PadRight(AAncho - Length(sImporte)) + sImporte;
end;

function NombrePromocionRegla(const ARegla: string): string;
var
  oRegla: TJSONValue;
begin
  Result := '';
  if Trim(ARegla) <> '' then
  begin
    oRegla := TJSONObject.ParseJSONValue(ARegla);
    try
      if oRegla is TJSONObject then
        Result := Trim(oRegla.GetValue<string>('nombre', ''));
    finally
      oRegla.Free;
    end;
  end;
end;

function TextoPromocionLineaTicket(const ARegla, ALinea: string;
  AAncho: Integer): string;
var
  oRegla, oLinea: TJSONValue;
  oLineas: TJSONArray;
  sNombre: string;
  nDescuento: Double;
begin
  Result := '';
  if (Trim(ARegla) <> '') and (Trim(ALinea) <> '') then
  begin
    oRegla := TJSONObject.ParseJSONValue(ARegla);
    try
      if (oRegla is TJSONObject) and
         oRegla.TryGetValue<TJSONArray>('lineas', oLineas) then
      begin
        // Las ventas anteriores a FZ-ISSUE-2123 no guardaban el nombre.
        sNombre := oRegla.GetValue<string>('nombre', '');
        for oLinea in oLineas do
          if SameText(oLinea.GetValue<string>('id', ''), Trim(ALinea)) then
          begin
            nDescuento := oLinea.GetValue<Double>('descuento', 0);
            if nDescuento > 0 then
              Result := ComponerTextoPromocion(sNombre, nDescuento, AAncho);
          end;
      end;
    finally
      oRegla.Free;
    end;
  end;
end;

end.
