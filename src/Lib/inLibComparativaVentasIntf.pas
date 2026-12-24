{******************************************************************************}
{                                                                              }
{  Módulo: inLibComparativaVentasIntf                                          }
{    Tipo: Informe de gestión                                                  }
{   Fecha: 07/11/2026                                                          }
{   Autor: Alejandro Laorden Hidalgo                                           }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{                                                                              }
{******************************************************************************}
unit inLibComparativaVentasIntf;

interface

type
  TCriterioComparativaVentas = (ccvFacturadoSinImpuestos,
    ccvFacturadoConImpuestos, ccvIngresosCaja);

  TPeriodoComparativaVentas = (pcvPrimero, pcvSegundo);

  TFiltroComparativaVentas = record
    Desde: TDateTime;
    Hasta: TDateTime;
    DesdeAnterior: TDateTime;
    HastaAnterior: TDateTime;
    // Una empresa o varias separadas por comas (FZ-ISSUE-2236).
    Empresa: string;
    Almacenes: string;
    Familias: string;
    Articulos: string;
    Proveedores: string;
    Temporadas: string;
    TemporadasAnteriores: string;
    Criterio: TCriterioComparativaVentas;
  end;

  TVentaDiariaComparativa = record
    Fecha: TDateTime;
    Venta: Currency;
    Unidades: Double;
  end;
  TVentasDiariasComparativa = TArray<TVentaDiariaComparativa>;

  TFilaComparativaVentas = record
    Fecha: TDateTime;
    FechaAnterior: TDateTime;
    TieneFecha: Boolean;
    TieneFechaAnterior: Boolean;
    Venta: Currency;
    VentaAnterior: Currency;
    Acumulado: Currency;
    AcumuladoAnterior: Currency;
    Unidades: Double;
    UnidadesAnterior: Double;
    UnidadesAcumuladas: Double;
    UnidadesAcumuladasAnterior: Double;
  end;
  TFilasComparativaVentas = TArray<TFilaComparativaVentas>;

  IRepositorioComparativaVentas = interface
    ['{45002B4C-F710-4E4E-9681-A8B291DF88A6}']
    function Consultar(const AFiltro: TFiltroComparativaVentas;
      ADesde, AHasta: TDateTime;
      APeriodo: TPeriodoComparativaVentas = pcvPrimero):
      TVentasDiariasComparativa;
    procedure Cancelar;
  end;

implementation

end.
