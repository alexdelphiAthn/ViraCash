{******************************************************************************}
{                                                                              }
{  Módulo:       inLibMsgCambioArticuloColor                                   }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       28/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Mensajes del cambio de artículos, colores y su histórico.                 }
{******************************************************************************}
unit inLibMsgCambioArticuloColor;

interface

resourcestring
  SCaptionHistoricoCambioArticuloColorVacio =
    'No hay cambios registrados.';
  SCaptionUltimoCambioArticuloColor =
    'Mostrando el último cambio.';
  SCaptionUltimosCambiosArticuloColor =
    'Mostrando los últimos %d cambios.';
  SCaptionHistoricoCambioArticulo = 'Cambio de artículo';
  SCaptionHistoricoFusionArticulo = 'Fusión de artículos';
  SCaptionHistoricoCambioColor = 'Cambio de color';
  SCaptionHistoricoFusionColor = 'Fusión de colores';
  SCaptionHistoricoReversion = 'Reversión';
  SCaptionEstadoHistoricoAplicado = 'Aplicado';
  SCaptionEstadoHistoricoRevertido = 'Revertido';
  SCaptionHistoricoCambioArticuloColorDesconocido = 'Desconocido';
  SErrorTipoOperacionHistoricoDesconocido =
    'Tipo de operación histórico desconocido: %s.';
  SPreguntaConfirmarCambio =
    '¿Confirma el cambio de %s "%s" por "%s" en todos los documentos ' +
    'relacionados?' + sLineBreak + sLineBreak +
    'Si existen ventas, la operación se cancelará por completo.' +
    sLineBreak + sLineBreak +
    'Ejecute esta utilidad sin otros usuarios trabajando y haga que ' +
    'reinicien ViraCash al terminar.';
  SAdvertenciaCambioColor =
    sLineBreak + sLineBreak + 'Se conservará el color básico y se ' +
    'reiniciarán las descripciones específicas del color.';
  STipoArticuloCambio = 'artículo';
  STipoColorCambio = 'color';
  SInfoCambioCorrecto =
    'El cambio se ha completado correctamente. Unidades afectadas: %d.';
  SErrorDatosCambioInvalidos =
    'Los datos introducidos no son válidos. Revise los valores antiguo y ' +
    'nuevo.';
  SErrorOrigenCambioNoExiste =
    'No existe el artículo o color antiguo indicado.';
  SErrorDestinoCambioYaExiste =
    'El artículo o color destino ya existe. No se ha realizado el cambio ' +
    'ni la fusión.';
  SPreguntaFusionarArticulo =
    'El artículo destino "%s" ya existe.' + sLineBreak + sLineBreak +
    '¿Desea fusionar "%s" dentro de ese artículo?' + sLineBreak +
    sLineBreak + 'El artículo y sus SKU antiguos se conservarán ' +
    'desactivados. Los documentos y movimientos pasarán al destino; el ' +
    'PMP se recalculará por empresa y almacén con todo el histórico ' +
    'combinado y prevalecerá la tarifa de venta más reciente. Si existe ' +
    'una factura o una colisión ' +
    'no conciliable, se cancelará toda la operación.';
  SPreguntaFusionarColor =
    'El color destino "%s" ya existe.' + sLineBreak + sLineBreak +
    '¿Desea fusionar el color "%s" con él?' + sLineBreak + sLineBreak +
    'Los SKU antiguos se conservarán desactivados y se perderá la ' +
    'clasificación de color básico del color fusionado. Los movimientos ' +
    'y el PMP se recalcularán históricamente por empresa y almacén. Si ' +
    'existe una factura o una colisión ' +
    'no conciliable, se cancelará toda la operación.';
  SErrorVentasImpidenCambio =
    'No se ha realizado ningún cambio porque existen ventas asociadas. ' +
    'La operación se ha cancelado por completo y no se puede forzar.';
  SErrorColisionUnidadesCambio =
    'El cambio produciría unidades o SKU duplicados, ambiguos o de más ' +
    'de 50 caracteres. No se ha modificado ningún dato.';
  SErrorDatosCambioInconsistentes =
    'Se han encontrado datos relacionados inconsistentes. La operación se ' +
    'ha cancelado por completo.';
  SErrorIntegracionExternaCambio =
    'No se ha realizado el cambio porque el artículo o color está ' +
    'publicado o pendiente de sincronización con PrestaShop.';
  SErrorCambioDesconocido =
    'No se ha podido determinar el resultado del cambio.';
  SErrorCambioInesperado =
    'No se ha podido confirmar el estado final de la operación. Compruebe ' +
    'el resultado antes de volver a intentarlo.' + sLineBreak + sLineBreak +
    '%s';

implementation

end.
