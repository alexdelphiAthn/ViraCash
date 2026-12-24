{******************************************************************************}
{                                                                              }
{  Módulo:       inLibMsgRetiradaLotes                                         }
{    Tipo:       Mensajes                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       13/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:  Textos de las órdenes de retirada de lotes.                   }
{******************************************************************************}
unit inLibMsgRetiradaLotes;

interface

resourcestring
  SBotonHistoricoRetirada = 'Histórico del lote';
  SEmpresaTicketRetirada = 'Empresa: ';
  SEmpleadoTicketRetirada = 'Empleado: ';
  SAlmacenTicketRetirada = 'Almacén: ';
  SLoteTicketRetirada = 'Lote / serie: ';
  SFechaTicketRetirada = 'Fecha límite: ';
  SCantidadTicketRetirada = 'Unidades: ';
  SUbicacionTicketRetirada = 'Ubicación: ';
  SMotivoTicketRetirada = 'Motivo: ';
  SDestinoTicketRetirada = 'Destino TARAS: ';
  SMovimientoTicketRetirada = 'Movimientos: ';
  SOtrosUrgentesTicketRetirada = 'OTROS LOTES URGENTES PENDIENTES';
  SNotaUrgentesTicketRetirada =
    'Stock en origen con fecha de hoy o anterior. Pendiente de retirar.';
  SErrorFormatoTicketRetirada = 'Formato de retirada no reconocido: %s.';
  STituloOrdenRetirada = 'ORDEN DE RETIRADA';
  STituloOrdenRetiradaUrgente = 'ORDEN URGENTE DE RETIRADA';
  SBotonRetirarLotes = 'Retirar lotes';
  SBotonReimprimirRetirada = 'Reimprimir retirada';
  SMotivoCaducidadRetirada = 'Fecha superada';
  SMotivoProximaCaducidadRetirada = 'Próximo a vencer';
  SMotivoAlertaRetirada = 'Alerta de proveedor';
  SMotivoMermaRetirada = 'Merma';
  SMotivoRoturaRetirada = 'Rotura';
  SMotivoRoboRetirada = 'Robo';
  SMotivoOtroRetirada = 'Otro';
  SEtiquetaMotivoRetirada = 'Motivo';
  SEtiquetaDestinoRetirada = 'Destino';
  SEtiquetaEmpleadoRetirada = 'Empleado';
  SEtiquetaUrgenteRetirada = 'Orden urgente';
  SEtiquetaAlmacenDestinoRetirada = 'Almacén destino';
  SEtiquetaUnidadesRetirada = 'Unidades a retirar';
  SFirmaRetirada = 'Firma: ______________________________';
  SUnidadesRealesRetirada = 'Unidades retiradas: _________________';
  SErrorRetiradaSinLineas = 'Seleccione al menos un lote con existencias.';
  SErrorRetiradaIdentidad = 'Faltan empresa, empleado o usuario.';
  SErrorRetiradaLinea =
    'Lote, SKU, almacén y cantidad positiva obligatorios.';
  SErrorRetiradaDuplicada =
    'El mismo lote y almacén aparece más de una vez.';
  SErrorRetiradaDestino =
    'Seleccione un almacén de taras distinto del origen.';
  SErrorFechaRetirada =
    'El lote %s no tiene una fecha superada. Elija otro motivo.';
  STotalRetirada = 'Total de unidades';
  SErrorRetiradaStock = 'No hay existencias suficientes de %s, lote %s.';
  SErrorBajaSinLoteStock = 'No hay existencias sin lote suficientes de %s.';
  SErrorBajaSinLoteLinea =
    'Indique un SKU, un almacén y una cantidad positiva para la baja.';
  STituloBajasSinLote = 'Bajas de stock sin lote';
  SErrorBajaSinLoteMotivo = 'Seleccione un motivo válido para la baja.';
  SErrorRetiradaAlmacen =
    'El almacén no pertenece a la empresa o no está activo.';
  SErrorRetiradaSinRegistro =
    'No hay una orden de retirada para ese movimiento.';
  SErrorRetiradaConflicto =
    'El identificador ya corresponde a otra retirada.';
  SPreguntaRegistrarRetirada =
    '¿Registrar la retirada y mover las existencias seleccionadas?';
  SPreguntaImprimirRetirada = '¿Imprimir la orden de retirada %s?';
  SInfoRetiradaRegistrada = 'Retirada %s registrada.';
  SErrorRetiradaImpresion =
    'La retirada %s está registrada, pero no se pudo imprimir: %s. ' +
    'Puede reimprimirla desde el histórico del lote.';
  SParametroFormatoRetirada =
    'Formato del ticket de retirada: TEXTO42 (80 mm) o TEXTO32 (58 mm).';
  SFaltaAlmacenBajaSinLote = 'Seleccione un almacén.';
  SFaltaSkuBajaSinLote = 'Introduzca el SKU del artículo.';
  SFechasInvalidasBajaSinLote = 'Indique un intervalo de fechas válido.';
  SStockDisponibleBajaSinLote =
    '%s · Almacén %s · Sin lote %g · Con lote %g';
  SNoExisteSkuBaja = 'No existe el SKU %s en el catálogo.';
  SFaltaDetalleBaja = 'Explique el motivo «Otro» en Observaciones.';
  SElegirBajaActiva = 'Seleccione una baja sin anular en el historial.';
  SConfirmarAnularBaja =
    '¿Anular la baja %s de %s y reponer %g en el almacén %s?';
  SAnuladaBaja = 'Baja anulada mediante el movimiento de entrada %s.';
  STipoBajaMovimiento = 'Baja sin lote';
  STipoAnulacionBaja = 'Anulación de baja';
  SDetalleMovimientoBaja = 'Baja %s · %s · %s' + sLineBreak +
    'Almacén %s · %s · %g' + sLineBreak + '%s · %s';
  SConfirmarBajaSinLote = '¿Dar de baja %g de %s en %s por %s?';
  SBajaSinLoteRegistrada = 'Baja registrada. Movimiento %s.';
  SAvisoRetiradaSinAlmacenTaras =
    'Esta empresa no tiene ningún almacén de taras activo. Crea uno en ' +
    'Almacenes, con el uso «Taras», para poder retirar lotes.';

implementation

end.
