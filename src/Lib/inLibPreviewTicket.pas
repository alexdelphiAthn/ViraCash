{******************************************************************************}
{                                                                              }
{  Módulo:       inLibPreviewTicket                                            }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       27/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Contrato neutral para imprimir o previsualizar tickets.                   }
{    La implementación visual se recibe desde la raíz de composición.          }
{******************************************************************************}
unit inLibPreviewTicket;

interface

uses
  System.Classes, System.SysUtils, inLibFTicket, inLibPlantillasTicketTexto;

type
  // Envio por correo del ticket que se esta previsualizando. AExportarPdf
  // escribe el PDF del ticket en la ruta que recibe; la referencia da
  // nombre al adjunto. False si no se envio (cancelado o error ya avisado).
  IEnvioCorreoTicket = interface
    ['{5C0B7C8E-2F4A-4E0B-9E53-6B1F0D8A7C21}']
    function Enviar(AOwner: TComponent; const AReferencia: string;
      const AExportarPdf: TProc<string>): Boolean;
  end;
  IPreviewTicket = interface
    ['{29DD4A66-34B6-4AA5-92D3-F2593146D3BE}']
    procedure Ejecutar(ATicket: TTicketTermico;
                       const AComandos, ARutaPDF,
                             ANombreImpresora: string;
                       ASoloPDF: Boolean);
  end;
  IProveedorPreviewTicket = interface
    ['{6688736E-FA46-4B5D-8D9D-051114636743}']
    function GetPreviewTicket: IPreviewTicket;
    property PreviewTicket: IPreviewTicket read GetPreviewTicket;
  end;

  TMuestraTicketCaja = record
    Comandos: string;
    Datos: TDatosDisenoTicketTexto;
  end;

  IOrigenMuestraTicketCaja = interface
    ['{25012310-D115-4ABB-84EB-01FB4F30790F}']
    function ObtenerMuestra(ATipo: TTipoTicketTexto; const APagina: string;
      out AMuestra: TMuestraTicketCaja): Boolean;
  end;

  ICapturaMuestraTicketCaja = interface
    ['{95208186-3412-4E88-B477-3FC0AC2546CE}']
    procedure CapturarMuestra(const AMuestra: TMuestraTicketCaja);
  end;

procedure ImprimirOPrevisualizarTicket(const APreview: IPreviewTicket;
                                       ATicket: TTicketTermico;
                                       const AComandos, ARutaPDF,
                                             ANombreImpresora: string;
                                       ASoloPDF: Boolean = False);

function CarpetaTickets(const APreview: IPreviewTicket): string;

implementation

uses
  inLibDir, inLibParametrosIntf;

function CarpetaTickets(const APreview: IPreviewTicket): string;
var
  Proveedor: IProveedorParametros;
  Ruta: string;
begin
  Ruta := '';
  if Supports(APreview, IProveedorParametros, Proveedor) and
     Assigned(Proveedor.ParametrosApp) then
    Ruta := Proveedor.ParametrosApp.GetPath('appDirHistoricoCaja');
  Result := GetUserFolderTickets(Ruta);
end;

procedure ImprimirOPrevisualizarTicket(const APreview: IPreviewTicket;
  ATicket: TTicketTermico;
  const AComandos, ARutaPDF, ANombreImpresora: string;
  ASoloPDF: Boolean);
begin
  APreview.Ejecutar(
    ATicket, AComandos, ARutaPDF, ANombreImpresora, ASoloPDF);
end;

end.
