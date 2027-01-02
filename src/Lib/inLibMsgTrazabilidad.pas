{******************************************************************************}
{                                                                              }
{  Módulo:       inLibMsgTrazabilidad                                          }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       06/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Textos de la trazabilidad por lote y serie (F-LOTEC):          }
{    repositorio de lotes, elección de lote y alta de series.                  }
{******************************************************************************}
unit inLibMsgTrazabilidad;

interface

resourcestring
  SErrorLoteProveedorDistinto =
    'El lote %s ya pertenece al proveedor %s. Indique otro lote.';
  // FZ-ISSUE-1042: lote de la recepción en Modo Yeti.
  SCaptionLoteReposicion = 'Lote de la recepción';
  SPreguntaLoteReposicion =
    '%s · entrada %s. Confirme o cambie el lote:';
  SErrorLoteReposicionVacio = 'Indique el lote de la recepción.';
  SErrorLoteReposicionLargo =
    'El lote de la recepción admite como máximo %d caracteres.';
  SErrorPatronLoteRecepcionNoValido =
    'Use {COD_PROV}, {FECHA_RECEP} o {REF_PROV_ALB} en el patrón del lote. ' +
    'Añada {ASK_USER} para confirmar la propuesta al grabar.';
  SErrorDatoPatronLoteRecepcion =
    'Complete los datos que pide el patrón del lote, como la referencia ' +
    'del proveedor, o indique el lote al grabar.';
  SErrorLoteRecepcionRequiereConfirmacion =
    'Esta recepción requiere indicar el lote en ViraCash.';
  // FZ-ISSUE-1051: %s = lote.
  SErrorLoteRecepcionReservado =
    'Esta recepción ya tiene reservado el lote «%s». ' +
    'Para guardar la línea, mantenga ese lote.';
  SErrorLoteReposicionOcupado =
    'El lote %s ya pertenece a otra recepción. Indique otro lote.';
  // FZ-ISSUE-1054: %0:s = lote, %1:s = su proveedor, %2:s = el del documento.
  SErrorLoteDevolucionProveedorDistinto =
    'El lote %0:s es del proveedor %1:s; no se puede devolver al ' +
    'proveedor %2:s.';
  // FZ-ISSUE-1061: %0:s = SKU, %1:s = almacén.
  SErrorPartidasAgotadasDocumento =
    'No quedan partidas de %0:s con existencias en el almacén %1:s: ' +
    'las demás ya van en este documento.';
  SErrorRepartoLotesCaja =
    'Seleccione «Elegir lote» para repartir las unidades ' +
    'entre los lotes disponibles.';
  SCaptionSesionLotes = '&6. Lotes / Series por destino';
  SCaptionSesionArticuloPorLotes = 'Artículo nuevo por lotes';
  SCaptionSesionOtroLote = 'Otro lote (copiar línea)';
  SCaptionSesionLineaLotes = 'Línea %d · %s · %s';
  SCaptionSesionAlmacen = 'Almacén de destino';
  SCaptionSesionTalla = 'Talla / variante';
  SCaptionSesionFila = 'Fila';
  SCaptionSesionSeries = 'Series (una por línea)';
  SHintSesionLotes =
    'Asigne la familia y las cantidades. Rellene la trazabilidad de cada ' +
    'talla y almacén de destino; una serie por unidad. Para varios lotes, ' +
    'use «Otro lote» y ajuste las cantidades de cada línea.';
  SErrorSesionFaltaLote = 'Indique el lote de %s en el almacén %s.';
  SErrorSesionLoteLargo = 'El lote de %s es demasiado largo.';
  SErrorSesionFaltaCaducidad =
    'Indique la caducidad de %s en el almacén %s.';
  SErrorSesionSeriesCantidad =
    'Indique una serie válida y distinta por unidad de %s en el almacén %s.';
  SErrorSesionSerieRepetida =
    'La serie %s se repite en la sesión o entre almacenes de destino.';

  // Alta de artículos: la familia es la única fuente (FZ-ISSUE-304).
  SCaptionTrazabilidadFamilia = 'Trazabilidad de los artículos nuevos:';
  SCaptionFamiliaLote = 'Lote obligatorio';
  SCaptionFamiliaLoteCaducidad = 'Lote y caducidad obligatorios';
  SCaptionFamiliaSerie = 'Número de serie obligatorio';
  SErrorTrazabilidadFamiliaInvalida =
    'El modo de trazabilidad de la familia «%s» no es válido.';
  SErrorAltaTrazabilidadNoCoincideFamilia =
    'La trazabilidad del artículo debe coincidir con la familia «%s». ' +
    'Seleccione una familia compatible o use su modo y caducidad.';

  SErrorResultadoProcedimientoLotes =
    'El procedimiento %s ha devuelto un resultado desconocido: «%s». ' +
    'Compruebe que la base de datos está actualizada.';

  // Elegir lote o serie para una salida.
  STituloSeleccionLote = 'Elegir lote';
  STituloSeleccionLoteDevolucion = 'Elegir partidas de devolución';
  SErrorCantidadPartidasDevolucion =
    'Asigne a las partidas todas las unidades de la devolución.';
  STituloSeleccionSerie = 'Elegir números de serie';
  SCaptionColumnaLote = 'Lote';
  SCaptionColumnaSerie = 'Nº de serie';
  SCaptionColumnaCaducidad = 'Caducidad';
  SCaptionColumnaDiasCaducidad = 'Días';
  SCaptionColumnaEntrada = 'Entrada';
  SCaptionColumnaStockLote = 'Stock';
  SCaptionColumnaCantidadLote = 'Cantidad';
  SCaptionColumnaElegirSerie = 'Elegir';
  SCaptionSinLote = '(sin lote)';
  SCabeceraSeleccionLote = '%s  %s · Almacén %s · Pide %s';
  SPieSeleccionLote = 'Elegido: %s de %s';
  // FZ-ISSUE-1064: se ha elegido más de lo que pedía la línea; al aceptar
  // la línea (y sus copias por lote) suma lo elegido. %0:s = elegido,
  // %1:s = lo que pedía.
  SPieSeleccionLoteMas =
    'Elegido: %0:s (la línea pedía %1:s y pasará a %0:s)';
  SCaptionLeerSerieSeleccion = 'Leer serie:';
  SAvisoSinExistenciasLote =
    'No hay existencias de este artículo en el almacén %s.';
  SErrorCantidadLoteNegativa =
    'La cantidad del lote %s no puede ser negativa.';
  SErrorCantidadLoteSuperaStock =
    'La cantidad del lote %s (%s) supera su stock (%s).';
  SErrorSeleccionLoteVacia = 'Indique la cantidad de algún lote.';
  SErrorSeleccionSerieVacia = 'Marque o lea alguna serie.';
  SCaptionFechaCaducidadVenta =
    'Caducidad · Bloquear la venta si ha vencido';
  SCaptionFechaPreferenteVenta =
    'Consumo preferente · Si vence, autorizar en caja';
  SCaptionFechaPreferente =
    'Consumo preferente';
  SErrorCaducidadVenta =
    'El lote %s ha superado su fecha de caducidad. Elija otro lote.';
  SErrorPreferenteSoloCaja =
    'Consumo preferente superado en %s. Requiere autorización en el ' +
    'TPV.';
  SAvisoPreferenteCaja =
    'Consumo preferente superado en %s. Se pedirá autorización al ' +
    'cobrar.';
  SErrorPermisoPreferente =
    'Se requiere un responsable con permiso para autorizar la venta ' +
    'con consumo preferente superado.';
  SPreguntaConfirmarPreferente =
    '%s · Lote %s · Cantidad %s · Fecha %s. ¿Confirma que la etiqueta ' +
    'indica consumo preferente, que se han respetado las condiciones ' +
    'de conservación y que el envase y el producto están en buen ' +
    'estado?';
  SErrorRevisionPreferente =
    'La fecha o las condiciones del lote %s han cambiado. Revise la ' +
    'línea.';
  SErrorSinConfirmarPreferente =
    'Venta cancelada. No se ha autorizado el lote %s.';
  SAvisoLotesCaducadosSeleccion =
    'Hay lotes caducados en la selección (%s). Pulse Aceptar otra vez ' +
    'para usarlos igualmente.';
  SErrorSerieNoEnAlmacen = 'La serie %s no está en el almacén %s.';

  // Alta de series en una entrada de compra.
  STituloAltaSeries = 'Números de serie de la entrada';
  SCabeceraAltaSeries = '%s  %s';
  SIndicacionAltaSeries =
    'Lea con la pistola o pegue una serie por línea.';
  SContadorAltaSeries = 'Leídas: %d de %d';
  SContadorAltaSeriesLibre = 'Leídas: %d';
  SCaptionImprimirEtiquetasSeries =
    'Imprimir una etiqueta por unidad al aceptar';
  SErrorAltaSeriesVacia = 'No se ha leído ninguna serie.';
  SErrorAltaSeriesUnaUnidad =
    'Se han leído %d series y la línea tiene 1 unidad.';
  SErrorAltaSeriesUnaSerie =
    'Se ha leído 1 serie y la línea tiene %d unidades.';
  SErrorAltaSeriesCantidad =
    'Se han leído %d series y la línea tiene %d unidades.';
  SErrorAltaSeriesDuplicadas = 'Series repetidas en la lista: %s.';
  SErrorAltaSeriesInvalidas =
    'Series no válidas (más de %d caracteres o caracteres que no se ' +
    'pueden imprimir en el código de barras): %s.';
  SErrorAltaSeriesEnDocumento =
    'Series ya usadas en otra línea del documento: %s.';
  SErrorAltaSeriesOtroArticulo =
    'La serie %s ya existe en el artículo %s.';
  SErrorAltaSeriesEnStock =
    'La serie %s ya está en stock en el almacén %s.';

  // Ficha de artículo (F-LOTEC-011).
  SCaptionGrupoTrazabilidad = 'Trazabilidad';
  SCaptionModoNinguna = 'Sin trazabilidad';
  SCaptionModoLote = 'Lote y caducidad';
  SCaptionModoSerie = 'Número de serie';
  SCaptionCaducidadObligatoria = 'Exigir fecha del lote';
  SCaptionDiasAvisoCaducidad = 'Días de aviso previo';
  SHintDiasAvisoCaducidad =
    'Vacío: los días del parámetro general de caducidades.';
  SErrorCambioModoConStockLote =
    'El artículo %s tiene existencias por lote o serie: no se puede ' +
    'pasar de «%s» a «%s». Regularice antes ese stock.';
  SCaptionColumnaLoteSerie = 'Lote / Serie';
  SCaptionPestanaLotesSeries = 'Lotes / Series';
  SCaptionColumnaSku = 'SKU';
  SCaptionColumnaAlmacen = 'Almacén';
  SCaptionColumnaEstadoLote = 'Estado';
  SEstadoLoteConExistencias = 'Con existencias';
  SEstadoLoteSinExistencias = 'Sin existencias';
  SEstadoLoteInactivo = 'Inactivo';
  SCaptionBotonHistoricoLote = '&Histórico';
  SCaptionBotonAltaManualLote = '&Alta manual';
  SAvisoArticuloSinTrazabilidad =
    'El artículo no lleva lote ni serie.';
  SAvisoElijaLoteHistorico = 'Elija un lote o serie de la lista.';
  STituloAltaManualLote = 'Alta manual de lote';
  SPreguntaSkuAltaManual = 'SKU:';
  SPreguntaLoteAltaManual = 'Lote:';
  SPreguntaCaducidadAltaManual = 'Caducidad (dd/mm/aaaa):';
  SErrorSkuNoEsDelArticulo = 'El SKU %s no es de este artículo.';
  SErrorCaducidadAltaManual = 'La fecha de caducidad «%s» no es válida.';
  SErrorCaducidadObligatoriaAltaManual =
    'Este artículo exige fecha de caducidad: indíquela.';
  SPreguntaCaducidadObligatoriaAltaManual =
    'Caducidad (dd/mm/aaaa, obligatoria):';
  SErrorLoteVacioAltaManual = 'Indique el lote.';
  SErrorSerieOtroArticuloAltaManual =
    'La serie %s ya existe en otro artículo.';
  SErrorSerieEnStockAltaManual = 'La serie %s ya está en stock.';
  SResumenAltaManualLotes = 'Altas: %d. Ya existían: %d.';

  // Líneas de documentos (F-LOTEC-013 y siguientes).
  SErrorLineaFaltaLote = 'Indique el lote o la serie de %s.';
  SErrorPartidaInventarioRepetida =
    'El lote %s del SKU %s ya figura en la línea %s. ' +
    'Solo se admite una línea por partida en el inventario.';
  SErrorLineaLoteSobrante = '%s no lleva lote: quite «%s».';
  SErrorLoteCaducidadContradictoria =
    'El lote %s ya caduca el %s. Corrija la caducidad o indique otro lote.';
  SErrorLineaFaltaCaducidad =
    'Indique la fecha de caducidad del lote %s de %s.';
  SErrorLineaCantidadSerie =
    '%s lleva número de serie: cada línea es una sola unidad.';

  SAvisoAlbaranSesionLineasSinLote =
    'El albarán %s/%s tiene %d líneas de artículos con lote o serie sin ' +
    'indicar: ábralo y complételas (hasta entonces su stock va sin lote).';

  // Histórico de un lote o serie.
  STituloHistoricoLote = 'Histórico de %s';
  SOrigenEntradaHistorico = 'Origen: %s';
  SCaptionColumnaFechaMov = 'Fecha';
  SCaptionColumnaDocumentoMov = 'Documento';
  SCaptionColumnaTipoMov = 'Tipo';
  SCaptionColumnaCantidadMov = 'Cantidad';
  SCaptionColumnaTerceroMov = 'Cliente / proveedor';
  SCaptionBotonCerrarHistorico = '&Cerrar (ESC)';
  SAvisoHistoricoVacio = 'Sin movimientos de este lote o serie.';

  // Lectura de un artículo trazable (lector, caja).
  SErrorSerieRepetidaDocumento =
    'La serie %s ya está en otra línea del documento.';
  // FZ-ISSUE-327
  SConfirmarMenosUnidadesLoteLinea =
    'Has elegido %s de %s unidades de %s. La línea se quedará con %0:s ' +
    'unidades. ¿Continuar?';
  SErrorLoteLeidoInexistente =
    'El lote %s no existe para %s.';
  SErrorLoteLeidoDemasiadoLargo =
    'El lote o serie leído (%s) tiene más de %d caracteres.';
  SPreguntaIncorporarLoteSinStock =
    'La salida dejaría el saldo del lote en negativo. ¿Tiene la mercancía ' +
    'en la tienda y quiere incorporar esta cantidad al documento?';
  SAvisoLoteSinStockSuficiente =
    'El lote %s no tiene existencias suficientes en el almacén (quedan %s).';
  SAvisoLoteLeidoCaducado = 'El lote %s está caducado (%s).';
  SAvisoLoteSinCaducidad =
    'El lote %s no trae fecha de caducidad: indíquela en la línea.';

  // Envío de un documento de trabajo (F-LOTEC-016).
  SErrorEnvioLineasSinLote =
    'No se puede enviar: estas líneas no tienen el lote, la serie o la ' +
    'caducidad que piden sus artículos.';
  SErrorLineaNumeroLote = 'Línea %s: %s';
  SErrorLineaCaducidadFueraDeRango =
    'La fecha de caducidad del lote %s de %s no es válida: tiene que ' +
    'estar entre 2000 y 2199.';
  SErrorMasLineasSinLote = '... y %d líneas más.';

  // Recepción de un pedido de compra (FZ-ISSUE-434).
  SErrorRecepcionPedidoLineasSinLote =
    'No se puede dar entrada a la mercancía: estas líneas del pedido no ' +
    'tienen el lote, la serie o la caducidad que piden sus artículos.';
  STituloLoteRecepcionPedido = 'Lote de %s (%s)';
  SPreguntaLoteRecepcionPedido = 'Lote:';

  // Descripción impresa de la línea de factura (F-LOTEC-016).
  SEtiquetaImpresionLote = 'Lote:';
  SEtiquetaImpresionSerie = 'N.º de serie:';
  SEtiquetaImpresionCaducidad = 'Cad.:';
  SAvisoSinPartidasLinea =
    'No quedan partidas de %0:s con existencias en el almacén %1:s: no ' +
    'hay ningún lote que elegir.';
  SAvisoLineaSinArticuloLote =
    'Elija antes el artículo de la línea, con su talla y color si los tiene.';
  SAvisoCodigoEnCantidadLote =
    'Eso parece un código de barras, no una cantidad. Acepte o cancele ' +
    'esta ventana y vuelva a leer la etiqueta.';

implementation

end.
