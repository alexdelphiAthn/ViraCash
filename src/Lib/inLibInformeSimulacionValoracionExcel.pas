{******************************************************************************}
{                                                                              }
{  Módulo:       inLibInformeSimulacionValoracionExcel                         }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/09/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Vuelca el listado de una simulación de valoración en una hoja de cálculo }
{    a través del puerto IEscritorHojaCalculo (sin dependencia de DevExpress). }
{******************************************************************************}
unit inLibInformeSimulacionValoracionExcel;

interface

uses
  inLibHojaCalculoIntf,
  inLibInformeSimulacionValoracion;

const
  FILA_CABECERA_VALORACION = 5;

procedure ExportarInformeSimulacionValoracionExcel(
  const AEscritor: IEscritorHojaCalculo;
  const AFormateador: IFormateadorHojaCalculo;
  const ADatos: TDatosInformeSimulacionValoracion);

implementation

uses
  System.SysUtils,
  inLibMsgArticulos;

const
  COL_LINEA = 0;
  COL_ARTICULO = 1;
  COL_SKU = 2;
  COL_LOTE = 3;
  COL_DESCRIPCION = 4;
  COL_ANTERIORES = 5;
  COL_UNIDADES = 6;
  COL_ULTIMA_COMPRA = 7;
  COL_PRECIO_MEDIO = 8;
  COL_PRECIO_SIMULADO = 9;
  COL_SIMULADA = 10;
  ANCHOS_COLUMNAS: array[COL_LINEA..COL_SIMULADA] of Integer = (
    60, 110, 150, 150, 300, 95, 95, 110, 110, 110, 70);
  FILA_TITULO = 0;
  FILA_IDENTIFICACION = 1;
  FILA_OPERACION = 2;
  FILA_FECHA = 3;
  FILA_CABECERA = FILA_CABECERA_VALORACION;
  FILA_PRIMERA_LINEA = FILA_CABECERA + 1;
  FORMATO_UNIDADES = '#,##0.####';
  FORMATO_PRECIO = '#,##0.0000';
  FORMATO_IMPORTE = '#,##0.00 €';
  FORMATO_ENTERO = '0';
  COLOR_CABECERA = $00EEEEEE;

procedure ExportarInformeSimulacionValoracionExcel(
  const AEscritor: IEscritorHojaCalculo;
  const AFormateador: IFormateadorHojaCalculo;
  const ADatos: TDatosInformeSimulacionValoracion);
var
  iFila: Integer;
  iLinea: Integer;
  Columnas: array[COL_LINEA..COL_SIMULADA] of Integer;

  procedure EscribirCabecera(
    AColumna: Integer;
    const ATexto: string;
    AAlineacion: TAlineacionCelda);
  var
    iColumna: Integer;
  begin
    iColumna := Columnas[AColumna];
    AEscritor.Escribir(FILA_CABECERA, iColumna, ATexto);
    AFormateador.Negrita(FILA_CABECERA, iColumna);
    AFormateador.FondoCelda(FILA_CABECERA, iColumna, COLOR_CABECERA);
    AFormateador.Alinear(FILA_CABECERA, iColumna, AAlineacion);
    AFormateador.AnchoColumna(iColumna, ANCHOS_COLUMNAS[AColumna]);
  end;

  procedure EscribirNumero(
    AFila, AColumna: Integer;
    const AValor: Currency;
    const AFormato: string);
  begin
    AEscritor.Escribir(AFila, AColumna, AValor);
    AFormateador.AplicarFormato(AFila, AColumna, AFormato);
    AFormateador.Alinear(AFila, AColumna, acDerecha);
  end;

  procedure EscribirResumen(
    AFila: Integer;
    const AEtiqueta: string;
    const AValor: Currency;
    const AFormato: string);
  begin
    AEscritor.Escribir(AFila, Columnas[COL_PRECIO_MEDIO], AEtiqueta);
    AFormateador.Negrita(AFila, Columnas[COL_PRECIO_MEDIO]);
    AFormateador.Alinear(AFila, Columnas[COL_PRECIO_MEDIO], acDerecha);
    EscribirNumero(AFila, Columnas[COL_PRECIO_SIMULADO], AValor, AFormato);
    AFormateador.Negrita(AFila, Columnas[COL_PRECIO_SIMULADO]);
  end;

begin
  // Sin lote, las columnas siguientes y los totales conservan su posición.
  for var iColumna := COL_LINEA to COL_SIMULADA do
  begin
    Columnas[iColumna] := iColumna;
    if not ADatos.MostrarLote and (iColumna > COL_LOTE) then
      Dec(Columnas[iColumna]);
  end;
  AEscritor.NuevaHoja(SNombreHojaInformeValoracion);
  AEscritor.IniciarLote;
  try
    AEscritor.Escribir(FILA_TITULO, COL_LINEA, ADatos.Titulo);
    AFormateador.Negrita(FILA_TITULO, COL_LINEA);
    AFormateador.TamanoFuente(FILA_TITULO, COL_LINEA, 14);
    AEscritor.Escribir(FILA_IDENTIFICACION, COL_LINEA,
      ADatos.Identificacion);
    AEscritor.Escribir(FILA_OPERACION, COL_LINEA, ADatos.Operacion);
    AEscritor.Escribir(FILA_FECHA, COL_LINEA,
      SCaptionFechaInformeValoracion + ' ' +
      FormatDateTime('dd/mm/yyyy hh:nn', ADatos.Fecha));

    EscribirCabecera(COL_LINEA,
      SCaptionColLineaInformeValoracion, acIzquierda);
    EscribirCabecera(COL_ARTICULO,
      SCaptionColArticuloInformeValoracion, acIzquierda);
    EscribirCabecera(COL_SKU,
      SCaptionColSkuInformeValoracion, acIzquierda);
    if ADatos.MostrarLote then
      EscribirCabecera(COL_LOTE, SCaptionLoteExcelInventario, acIzquierda);
    EscribirCabecera(COL_DESCRIPCION,
      SCaptionColDescripcionInformeValoracion, acIzquierda);
    EscribirCabecera(COL_ANTERIORES,
      SCaptionColUnidadesAnterioresInforme, acDerecha);
    EscribirCabecera(COL_UNIDADES,
      SCaptionColUnidadesInformeValoracion, acDerecha);
    EscribirCabecera(COL_ULTIMA_COMPRA,
      SCaptionColUltimaCompraInformeValoracion, acDerecha);
    EscribirCabecera(COL_PRECIO_MEDIO,
      ADatos.CaptionPrecioMedio, acDerecha);
    EscribirCabecera(COL_PRECIO_SIMULADO,
      SCaptionColPrecioSimuladoInformeValoracion, acDerecha);
    EscribirCabecera(COL_SIMULADA,
      SCaptionColSimuladaInformeValoracion, acCentro);

    iFila := FILA_PRIMERA_LINEA;
    for iLinea := 0 to High(ADatos.Lineas) do
    begin
      AEscritor.Escribir(iFila, COL_LINEA, ADatos.Lineas[iLinea].Linea);
      AEscritor.Escribir(iFila, COL_ARTICULO,
        ADatos.Lineas[iLinea].CodigoArticulo);
      AEscritor.Escribir(iFila, COL_SKU,
        ADatos.Lineas[iLinea].CodigoUnidad);
      if ADatos.MostrarLote then
        AEscritor.Escribir(iFila, COL_LOTE, ADatos.Lineas[iLinea].Lote);
      AEscritor.Escribir(iFila, Columnas[COL_DESCRIPCION],
        ADatos.Lineas[iLinea].Descripcion);
      EscribirNumero(iFila, Columnas[COL_ANTERIORES],
        ADatos.Lineas[iLinea].UnidadesAnteriores, FORMATO_UNIDADES);
      EscribirNumero(iFila, Columnas[COL_UNIDADES],
        ADatos.Lineas[iLinea].Unidades, FORMATO_UNIDADES);
      EscribirNumero(iFila, Columnas[COL_ULTIMA_COMPRA],
        ADatos.Lineas[iLinea].PrecioUltimaCompra, FORMATO_PRECIO);
      EscribirNumero(iFila, Columnas[COL_PRECIO_MEDIO],
        ADatos.Lineas[iLinea].PrecioMedio, FORMATO_PRECIO);
      if ADatos.Lineas[iLinea].Simulada then
      begin
        EscribirNumero(iFila, Columnas[COL_PRECIO_SIMULADO],
          ADatos.Lineas[iLinea].PrecioSimulado, FORMATO_PRECIO);
        AEscritor.Escribir(iFila, Columnas[COL_SIMULADA],
          STextoSiInformeValoracion);
        AFormateador.Alinear(iFila, Columnas[COL_SIMULADA], acCentro);
      end;
      Inc(iFila);
    end;

    Inc(iFila);
    EscribirResumen(iFila, SCaptionLineasSimuladasInformeValoracion,
      ADatos.NumeroLineasSimuladas, FORMATO_ENTERO);
    Inc(iFila);
    EscribirResumen(iFila, SCaptionValorAnteriorInformeValoracion,
      ADatos.ValorAnterior, FORMATO_IMPORTE);
    Inc(iFila);
    EscribirResumen(iFila, SCaptionValorSimuladoInformeValoracion,
      ADatos.ValorSimulado, FORMATO_IMPORTE);
    Inc(iFila);
    EscribirResumen(iFila, SCaptionDiferenciaInformeValoracion,
      ADatos.DiferenciaValor, FORMATO_IMPORTE);
  finally
    AEscritor.FinalizarLote;
  end;
end;

end.
