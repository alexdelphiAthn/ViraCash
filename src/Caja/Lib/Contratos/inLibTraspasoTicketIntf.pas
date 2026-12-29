{******************************************************************************}
{                                                                              }
{  Módulo:       inLibTraspasoTicketIntf                                      }
{    Tipo:       Contrato                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       30/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Contrato de lectura para imprimir solicitudes y traspasos de caja.        }
{******************************************************************************}
unit inLibTraspasoTicketIntf;

interface

type
  // FZ-ISSUE-324: unidad de medida de una línea del ticket
  TUnidadLineaTicketTraspaso = record
    Codigo: string;
    // Decimales de la unidad; negativo si no se conoce ('0.###')
    Decimales: Integer;
    // Magnitud UNIDAD (Uds): se rotula «Unidades» y no se pone sufijo
    EsUnidades: Boolean;
  end;

  TSolicitudTraspasoTicket = record
    Existe: Boolean;
    Tipo: string;
    Origen: string;
    Destino: string;
    NombreOrigen, NombreDestino: string;
    Empleado: string;
    Estado: string;
    Fecha: TDateTime;
    InstanteVentasDesde: TDateTime;
    InstanteVentasHasta: TDateTime;
  end;

  TLineaSolicitudTraspasoTicket = record
    Unidad: TUnidadLineaTicketTraspaso;
    Sku: string;
    Lote: string;
    Descripcion: string;
    CantidadPedida, CantidadServida: Double;
    Motivo: string;
    Atendida: Boolean;
    StockOrigen: Double;
    StockDestino: Double;
    CodigoProveedor: string;
    Proveedor: string;
  end;

  TTraspasoTicketHistorico = record
    Existe: Boolean;
    Fecha: TDateTime;
    TipoOperacion: string;
    Serie: string;
    NumeroDocumento: string;
    FormatoDocumento: string;
    EmpresaOrigen, EmpresaDestino: string;
    Origen: string;
    Destino: string;
    Empleado: string;
  end;

  TLineaTraspasoTicket = record
    Unidad: TUnidadLineaTicketTraspaso;
    Sku: string;
    Descripcion: string;
    Cantidad: Double;
    // FZ-ISSUE-1007: lote o serie del movimiento ('' sin trazabilidad) y
    // su caducidad (0 si no tiene).
    Lote: string;
    Caducidad: TDateTime;
  end;

  // Carga a un almacén de tránsito (FZ-ISSUE-717): adónde va y de qué
  // empresa a qué empresa pasa la mercancía.
  TCargaTransitoTicket = record
    Existe: Boolean;
    DestinoFinal: string;
    NombreDestinoFinal: string;
    EmpresaOrigen: string;
    NombreEmpresaOrigen: string;
    EmpresaDestino: string;
    NombreEmpresaDestino: string;
  end;

  IRepositorioTraspasoTicket = interface
    ['{35DBDBA6-9E9D-4201-8131-CCB08A95BA01}']
    function ObtenerSolicitud(
      const ANumero, ASerie: string):
      TSolicitudTraspasoTicket;
    function ListarLineasSolicitud(
      const ANumero, ASerie, AOrigen, ADestino: string):
      TArray<TLineaSolicitudTraspasoTicket>;
    function ObtenerStock(
      const AAlmacen, ASku: string; const ALote: string = ''): Double;
    function ObtenerTraspasoHistorico(
      const AEmpresa, AAlmacen, ACaja,
      ANumeroOperacion: string):
      TTraspasoTicketHistorico;
    function ListarLineasTraspaso(
      const AEmpresa, AAlmacen, ACaja,
      ANumeroOperacion: string):
      TArray<TLineaTraspasoTicket>;
    function ObtenerCargaTransito(
      const AEmpresa, AAlmacen, ACaja,
      ANumeroOperacion: string):
      TCargaTransitoTicket;
  end;

implementation

end.
