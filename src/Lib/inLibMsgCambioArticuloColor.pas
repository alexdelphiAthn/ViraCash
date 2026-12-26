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
  SErrorCerrarPantallasCambioArticuloColor =
    'Antes de cambiar un artículo o color debe cerrar todas las pantallas ' +
    'de trabajo abiertas.';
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
    'El cambio se ha completado correctamente.' + sLineBreak +
    sLineBreak + 'Variantes cambiadas: %d. Existencias: %s.';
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
  SErrorCambioArticuloFaltaAntiguo =
    'Escriba el código del artículo que quiere cambiar.';
  SErrorCambioArticuloFaltaNuevo =
    'Escriba el código nuevo del artículo.';
  SErrorCambioColorFaltaAntiguo =
    'Escriba el color que quiere cambiar.';
  SErrorCambioColorFaltaNuevo =
    'Escriba el color nuevo.';
  SErrorCambioCodigosIguales =
    'El valor nuevo es igual al antiguo: no hay nada que cambiar.';
  SErrorCambioCodigoConBarra =
    'La barra "/" no se puede usar en el código ni en el color, porque ' +
    'separa las partes de cada variante.';
  SErrorCambioArticuloAntiguoNoExiste =
    'No hay ningún artículo activo con el código "%s".';
  SErrorCambioColorAntiguoNoExiste =
    'No hay ningún color activo que se llame "%s".';
  SErrorCambioArticuloNuevoDesactivado =
    'El código "%s" es de un artículo desactivado y no se puede usar. ' +
    'Elija otro.';
  SErrorCambioColorNuevoDesactivado =
    'El color "%s" está desactivado y no se puede usar. Elija otro.';
  SInfoCambioCodigoNoExiste =
    'No existe.';
  SInfoCambioCodigoLibre =
    'Código libre.';
  SInfoCambioColorLibre =
    'Color nuevo.';
  SInfoCambioCodigoDesactivado =
    'Está desactivado: no se puede usar.';
  SInfoCambioArticuloSeFusiona =
    'Ya existe: %s. Se fusionarán.';
  SInfoCambioColorSeFusiona =
    'Ya existe. Se fusionarán.';
  SInfoCambioColorVariantes =
    'Variantes con este color: %d';
  SAvisoCambioArticuloFusiona =
    'El artículo "%s" ya existe: los dos artículos se fusionarán en uno, ' +
    'y no se pueden volver a separar desde esta pantalla.';
  SAvisoCambioColorFusiona =
    'El color "%s" ya existe: los dos colores se fusionarán en uno, y no ' +
    'se pueden volver a separar desde esta pantalla.';
  SErrorIdentificadorSqlHistoricoNoPermitido =
    'Identificador SQL no permitido: %s.';
  SErrorTipoOperacionHistoricoNoPermitido =
    'Tipo de operación histórico no permitido: %s.';
  SErrorTipoObjetoHistoricoNoPermitido =
    'Tipo de objeto histórico no permitido: %s.';
  SErrorAmbitoHistoricoAlterado =
    'El histórico contiene un ámbito no persistible o alterado.';
  SErrorIdentificadorHistoricoNoGenerado =
    'No se pudo generar el identificador del histórico.';
  SErrorTablaHistoricoNoExiste =
    'La tabla %s no existe en la base de datos actual.';
  SErrorTablaHistoricoSinClavePrimaria =
    'La tabla %s no tiene una clave primaria reversible.';
  SErrorCabeceraHistoricoNoAplicada =
    'No se pudo aplicar la cabecera del histórico.';
  SErrorHistoricoFueraTransaccion =
    'El histórico debe iniciarse dentro de la transacción del cambio.';
  SErrorOperacionHistoricoEnCurso =
    'Ya hay una operación de histórico en curso.';
  SErrorUsuarioHistoricoObligatorio =
    'El usuario del histórico es obligatorio.';
  SErrorOperacionHistoricoNoPreparadaCaptura =
    'No hay una operación preparada para capturar instantáneas.';
  SErrorLineasFacturaProtegidasHistorico =
    'Las líneas de factura están protegidas y no se historizan.';
  SErrorTablaHistoricoAutocontenida =
    'La tabla del histórico no puede contenerse a sí misma.';
  SErrorTablaAmbitoHistoricoDuplicada =
    'La tabla %s ya tiene un ámbito en esta operación.';
  SErrorParametrosAmbitoHistoricoNoCoinciden =
    'Los nombres y valores de parámetros no coinciden.';
  SErrorAmbitoHistoricoConParametros =
    'El ámbito histórico debe usar literales y no parámetros.';
  SErrorAmbitoHistoricoNoPersistible =
    'El ámbito histórico no admite parámetros, variables, referencias ' +
    'temporales ni sentencias no persistibles.';
  SErrorOperacionHistoricoNoPreparadaCompletar =
    'No hay una operación preparada para completar.';
  SErrorEsquemaCambioDuranteOperacion =
    'El esquema cambió durante la operación: %s.';
  SErrorOperacionHistoricaNoExisteAplicada =
    'La operación histórica no existe o no está aplicada.';
  SErrorVersionHistoricoNoCompatible =
    'La versión del histórico no es compatible.';
  SErrorDetalleHistoricoAlterado =
    'El detalle del histórico está incompleto o alterado.';
  SErrorAmbitosFilasHistoricoIncompletos =
    'El histórico no conserva todos sus ámbitos de filas.';
  SErrorCantidadFilasHistoricoNoCoincide =
    'El número de filas del histórico no coincide con su cabecera.';
  SErrorTablaProtegidaHistorico =
    'El histórico contiene una tabla protegida.';
  SErrorEsquemaTablaHistoricoModificado =
    'El esquema de %s cambió desde la operación original.';
  SErrorClaveJsonHistoricoInvalida =
    'El histórico contiene una clave JSON no válida.';
  SErrorClavePrimariaHistoricoIncompleta =
    'El histórico no contiene toda la clave primaria.';
  SErrorAmbitoHistoricoDivergente =
    'El ámbito histórico contiene filas nuevas, retiradas o modificadas en ' +
    '%s.';
  SErrorEstadoFilaHistoricoInesperado =
    'La fila histórica ya no tiene el estado esperado en %s.';
  SErrorFilaHistoricoModificada =
    'La fila histórica fue modificada después en %s.';
  SErrorDatosJsonHistoricoInvalidos =
    'El histórico contiene datos JSON no válidos.';
  SErrorCamposHistoricoIncompletos =
    'El histórico no contiene todos los campos de %s.';
  SErrorRetiradaFilaHistoricoFallida =
    'No se pudo retirar exactamente una fila de %s.';
  SErrorRestauracionFilaHistoricoFallida =
    'No se pudo restaurar exactamente una fila de %s.';
  SErrorAccionHistoricoNoReconocida =
    'El histórico contiene una acción no reconocida.';
  SErrorReversionDeReversion =
    'Una reversión no se puede volver a revertir.';
  SErrorOperacionHistoricaYaRevertida =
    'La operación histórica ya tiene una reversión aplicada.';
  SErrorDependenciaPosteriorHistorico =
    'Hay una operación posterior que depende de las mismas filas.';
  SErrorFacturasRelacionadasHistorico =
    'Hay líneas de factura asociadas; no se puede revertir.';
  SErrorReversionSinTransaccion =
    'La reversión requiere una transacción activa.';
  SErrorOperacionReversionNoIndicada =
    'Debe indicarse la operación que se quiere revertir.';
  SErrorUsuarioReversionObligatorio =
    'El usuario de la reversión es obligatorio.';
  SErrorIdentidadArticuloOrigenDestinoCoincidente =
    'Origen y destino son la misma identidad para la base de datos.';
  SErrorArticuloDestinoFusionNoExiste =
    'El artículo destino de la fusión no existe.';
  SErrorCodigoArticuloDestinoReservadoHistorico =
    'El código de artículo destino está reservado por un histórico.';
  SErrorSkuArticuloNoComienzaCodigoAntiguo =
    'Hay SKU que no comienzan por el código de artículo antiguo.';
  SErrorUnidadesArticuloFueraMapaCambio =
    'Hay unidades del artículo antiguo fuera del mapa de cambio.';
  SErrorDatosMaestrosArticulosIncompatibles =
    'Los artículos tienen datos maestros incompatibles.';
  SErrorIdentidadColorOrigenDestinoCoincidente =
    'Origen y destino son el mismo color para la base de datos.';
  SErrorColorOrigenIdentidadesActivas =
    'El color origen tiene más de una identidad activa.';
  SErrorColorDestinoFusionNoExiste =
    'El color destino de la fusión no existe.';
  SErrorColorDestinoIdentidadesActivas =
    'El color destino tiene más de una identidad activa.';
  SErrorColorDestinoReservadoHistorico =
    'El color destino está reservado por un histórico.';
  SErrorReferenciaParcialMultiplesDestinosColor =
    'Una referencia parcial admite más de un destino de color.';
  SErrorSkuSegmentoColorFueraCatalogo =
    'Hay SKU cuyo segmento de color no coincide con el catálogo.';
  SErrorUnidadesDocumentosColorFueraMapaCambio =
    'Hay unidades o documentos de color fuera del mapa de cambio.';
  SErrorInstantaneasColorAmbiguas =
    'Hay instantáneas cuyo atributo de color es ambiguo.';
  SErrorDatosSkuColoresIncompatibles =
    'Los SKU de los colores tienen datos incompatibles.';
  SErrorProcedimientoRecalcularPmpNoDisponible =
    'No está instalado PRC_FZA_FUSION_RECALCULAR_PMP con la firma requerida.';
  SErrorTransaccionCambioArticuloColorActiva =
    'Ya existe una transacción activa en la conexión.';
  SErrorReferenciasCodigoArticuloAntiguoPersisten =
    'Persisten referencias al código de artículo antiguo.';
  SErrorReferenciasColorAntiguoPersisten =
    'Persisten referencias al color antiguo.';

implementation

end.
