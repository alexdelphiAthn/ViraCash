{******************************************************************************}
{                                                                              }
{  Módulo:       inLibMsgCompras                                               }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       29/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Mensajes de proveedores y documentos del circuito de compras.             }
{******************************************************************************}
unit inLibMsgCompras;

interface

resourcestring
  SSesionConDocumentos =
    'No se puede borrar una sesión cerrada o con documentos creados. ' +
    'Revise la materialización antes de eliminarla.';
  SCantidadTallaNegativa =
    'La cantidad de la talla no puede ser negativa.';
  SCaptionDescuentoLineaCompra = 'Dto. %';
  SCaptionColorBasicoCompra = 'Color básico';
  SCaptionRecibirFilaPedidoCompra = 'Recibir fila';
  SInfoFilaPedidoCompraSinPendientes =
    'La fila seleccionada no tiene cantidades pendientes de recibir.';
  SProveedorObligatorioPedidoCompra =
    'Seleccione un proveedor antes de grabar el pedido.';
  SProveedorObligatorioAlbaranCompra =
    'Seleccione un proveedor antes de grabar el albarán.';
  SFechaPrevistaAnteriorPedido =
    'La fecha prevista no puede ser anterior a la fecha del pedido.';
  SCantidadPedidaNegativa =
    'La cantidad pedida no puede ser negativa.';
  SCantidadAlbaranCompraNegativa =
    'La cantidad recibida no puede ser negativa. Para devolver mercancía, ' +
    'use Devoluciones a proveedor.';
  SAvisoLineasAlbaranGrabadas =
    'Las líneas confirmadas ya están guardadas. Cancelar solo descarta ' +
    'los cambios pendientes. Los movimientos de stock ya realizados ' +
    'se conservan.';
  SAvisoPedidoInferiorRecibido =
    'Ya se han recibido %s unidades de esta línea. La cantidad pedida ' +
    'no puede ser menor.';
  SErrorModificarRecepcionPedido =
    'No se puede borrar la línea ni cambiar lo recibido desde el pedido. ' +
    'Revise los albaranes de compra.';
  // FZ-ISSUE-1089: «A recibir» no puede superar lo pendiente del pedido.
  SAvisoARecibirSuperaPendiente =
    'Se ha tecleado %s, pero lo pendiente de recibir en esta línea del ' +
    'pedido es %s. «A recibir» se deja en %s. Si ha llegado mercancía ' +
    'de más, regístrela aparte en el albarán.';
  SErrorDescuentoLineaCompra =
    'El descuento de la línea debe estar entre 0 y 100 %.';
  SErrorColorRepetidoSesion =
    'Este artículo ya tiene ese color y variante en la línea %d. ' +
    'Cambie el color o cancele y borre la línea nueva.';
  SRegistrarPagoAntesDeRecibo =
    'Registre primero el pago al proveedor o agricultor.';
  STituloRegistrarPagoEfectoFacturaCompra =
    'Efecto %d - vto %s - pendiente %.2f';

  STituloComprasDirectas = 'Autofacturas a terceros';
  STratamientoAgricola = 'Tratamiento a agricultores (REAGP)';
  SAcuerdoFacturacion =
    'Existe acuerdo previo de facturación por el destinatario';
  SPorcentajeCompensacion = 'Compensación agrícola (%)';
  STotalCompensacion = 'Importe de la compensación';
  SDatosFiscales = 'Tratamiento fiscal';
  SImprimirReciboPago = 'Imprimir recibo de pago';
  SRecibosPago = '&4_Recibos de pago';
  SGenerarRecibos = 'Generar recibos';
  SRegistrarPago = 'Registrar pago';
  SRepresentacionFiscal =
    'La empresa está autorizada a remitir registros por el proveedor';
  SFechaContable = 'Fecha de registro contable (SII)';
  SCuotaDeducible = 'Cuota deducible (SII)';
  SGenerarEnviarFiscal = 'Generar / enviar registro fiscal';
  SProveedorEmisor = 'Proveedor / profesional (emisor)';
  SClienteAgricultorEmisor = 'Cliente agricultor (emisor)';
  STituloBuscarAgricultores = 'Búsqueda de clientes agricultores';
  SClienteAgricultorObligatorio =
    'Seleccione un cliente activo con la casilla «Es agricultor» marcada.';
  STituloBuscarPaisProducto = 'Búsqueda del país del producto';
  SErrorPaisProductoDesconocido =
    'No se encontró el país «%s». Seleccione un país de la lista.';
  SEmpresaDestinataria = 'Empresa destinataria';

  SSerieCompraDirectaInvalida =
    'Seleccione una serie específica de tipo FP y subtipo %s en Empresas.';
  SSerieCompraCompartida =
    'La serie %s ya pertenece a otra modalidad, empresa o proveedor. ' +
    'Configure una serie independiente.';
  SEmpresaCompraDirecta =
    'El destinatario de la compra directa debe ser la empresa local.';
  SReagpNoHabilitado = 'El tratamiento agrícola requiere appUsarReagp.';
  SAcuerdoAutofactura =
    'Confirme el acuerdo previo de facturación por el destinatario.';
  SUbicacionCasillaCompraDirecta =
    'Marque la casilla «%s» de la pestaña «%s».';
  SModalidadNumerada =
    'La modalidad, la empresa, el proveedor y la serie de una compra ' +
    'directa numerada no se pueden cambiar. Cree un documento nuevo.';
  SDatosFiscalesCompra =
    'Indique el proveedor y los datos fiscales de emisor y destinatario.';
  SProveedorNoDirecto =
    'El proveedor %s no tiene marcada la opción «Facturación directa».';
  SArticuloNecesarioFacturaCompra =
    'Indique un artículo o un SKU para guardar esta línea.';
  SProveedorSinFacturacionDirecta =
    '%s - %s (sin facturación directa)';
  SCompensacionObligatoria =
    'Indique un porcentaje de compensación agrícola mayor que cero.';
  SCompensacionFueraDeRango =
    'El porcentaje de compensación agrícola no puede superar el 100 %.';

  SAsignacionFotoArticulo = 'Artículo';
  SAsignacionFotoSku = 'SKU %s';
  SCaptionVariacionLineaSesion = 'Variación';
  SCaptionSinVariacionSesion = 'Sin variación';
  SRotuloCopaVariacionSesion = 'Copa';
  SRotuloContornoVariacionSesion = 'Contorno';
  SRotuloMedidaVariacionSesion = 'Medida';
  // FZ-ISSUE-734: otros nombres de atributo habituales.
  SRotuloSaborVariacionSesion = 'Sabor';
  SRotuloAromaVariacionSesion = 'Aroma';
  SErrorSkuSesionNoEncontrado =
    'No se encuentra el SKU de %s, color %s, talla %d. '
    + 'No se ha materializado la sesión.';
  SCaptionProximoCodigoFamilia = 'Próximo código: %s';
  SAvisoFotosSesionPendientes =
    'La sesión está grabada, pero quedan fotos por migrar: %s. ' +
    'Puede reintentarlo desde Fotos provisionales.';
  SAvisoUnaFotoSesionSinSitio =
    'La sesión está grabada, pero queda 1 foto en «Fotos provisionales»: ' +
    'su artículo y su color ya tienen foto, o su línea ya no existe. ' +
    'Si no la necesita, quítela de ahí.';
  SAvisoFotosSesionSinSitio =
    'La sesión está grabada, pero quedan %d fotos en «Fotos ' +
    'provisionales»: su artículo y su color ya tienen foto, o su línea ' +
    'ya no existe. Si no las necesita, quítelas de ahí.';
  SCaptionQuitarFotoSesion = 'Quitar foto';
  SPreguntaQuitarFotoSesion = '¿Quitar la foto de la línea %d?';
  SErrorFotoSesionNoSeleccionada = 'Seleccione la foto que quiere quitar.';
  SAvisoLectorPedidosNoInstalado =
    'La lectura de pedidos en PDF no está instalada en este equipo. ' +
    'Pida al administrador que la instale. Mientras tanto, puede ' +
    'escribir las líneas a mano.';
  SCaptionReintentarFotosSesion =
    'Reintentar migración de fotos';
  SInfoFotosSesionMigradas =
    'Migración de fotos completada.';
  SAvisoSesionCerradaParaFotos =
    'La sesión debe estar cerrada para reintentar la migración de fotos.';
  SErrorFamiliaSesionSinContador =
    'La fórmula de código requiere el contador de la familia %s, ' +
    'pero no está activo. Introduzca un código manual o active ' +
    'el contador en la familia.';
  SComprasDejarDescripcionBlanco = 'Dejar descripción en blanco';
  SErrorSkuCompraNoActivo =
    'El SKU "%s" no está activo. No se puede comprar. Si quiere ' +
    'usarlo, actívelo antes en la ficha del artículo.';
  SErrorPersistenciaGridPivoteCompraNoRegistrada =
    'No se ha registrado la persistencia del pivote de compra.';
  SAvisoAlmacenDestinoAlbaranCompraObligatorio =
    'Debe seleccionar el almacén destino del albarán de compra.';
  SAvisoAlbaranCompraFacturado =
    'No se puede borrar el albarán de compra: ya está facturado. Borre o ' +
    'deshaga primero la factura de compra vinculada.';
  SAvisoSkuLineaRecogida =
    'Indique un SKU válido en la línea de recogida o descártela con Esc.';
  SAvisoNumeracionRecogidaDescartada =
    'Se ha descartado el albarán vacío %s/%s. Su número no se reutilizará.';
  SPrecioPropuestoDeOtraVariante =
    'Precio propuesto para %s según la compra de %s.';
  SInfoAltaPedidoVacioDescartado =
    'Se ha descartado el pedido vacío %s / %s. El número queda consumido.';
  SErrorAltaPedidoYaNoVacia =
    'El pedido ha cambiado o ya contiene líneas. Se ha conservado.';
  SInfoAltaAlbaranVaciaDescartada =
    'Se ha descartado el albarán vacío %s / %s. El número queda consumido.';
  SErrorAltaAlbaranYaNoVacia =
    'El albarán ya tiene líneas o movimientos de stock. Se ha conservado.';
  SPreguntaCancelarRecepcionCompra =
    'Este albarán ya tiene entradas de stock grabadas al confirmar ' +
    'sus líneas. Cancelar solo descarta la edición en curso; las ' +
    'existencias recibidas se conservan.' + sLineBreak +
    '¿Desea borrar el albarán y revertir sus movimientos de stock?' +
    sLineBreak + 'Sí: borrar. No: conservar. Cancelar: seguir editando.';
  SErrorAlbaranCompraPartidaUtilizada =
    'No se puede modificar ni borrar el albarán de compra %s / %s. ' +
    'La partida %s ya tiene movimientos de stock en otros documentos.';
  SPreguntaBorrarAlbaranCompra =
    '¿Borrar el albarán de compra %s / %s?' + sLineBreak +
    'Se eliminarán sus líneas y se revertirán los movimientos de stock.';
  SErrorContadorAlbaranCompra =
    'No se pudo obtener un número de albarán de compra válido. Revise el ' +
    'contador AB de la serie %s y empresa %s.';
  SErrorCambiarFormatoSesion =
    'No se puede cambiar el formato distribuido de una sesión ya creada. ' +
    'Cree una sesión nueva con el modo deseado.';
  SErrorCambiarProveedorSesionConFormula =
    'No se puede cambiar el proveedor porque la sesión ya tiene líneas y ' +
    'la fórmula del código usa ModeloProv o CodProv. Cree una sesión nueva ' +
    'o elimine primero sus líneas.';
  SErrorEmpresaSesionObligatoria =
    'Seleccione una empresa antes de grabar la sesión.';
  SErrorProveedorSesionObligatorio =
    'Seleccione un proveedor antes de grabar la sesión.';
  SErrorSerieSesionObligatoria =
    'Teclee una serie antes de grabar la sesión (p.ej. %s-SE-1).';
  SErrorContadorSesion =
    'No se pudo obtener el siguiente número. Revise que exista una fila ' +
    'en fza_contadores para (TIPO_DOC=SE, EMPRESA=%s, SERIE=%s) o que el ' +
    'SP PRC_GET_NEXT_CONT_FACT_SERIE esté disponible.';
  SErrorCodigoSerieEmpresa =
    'No se pudo obtener CODIGO_SERIE_EMPSER del contador ES vía ' +
    'PRC_GET_NEXT_CONT.';
  SErrorAlmacenSalidaDevolucionCompra =
    'Debe seleccionar el almacén de salida de la devolución.';
  SErrorProveedorDevolucionCompraObligatorio =
    'Seleccione un proveedor antes de grabar la devolución.';
  SErrorAlmacenDepositoDevolucionCompra =
    'El almacén %s es de depósitos de clientes y no admite devoluciones ' +
    'a proveedor.';
  SErrorLoteSalidaDevolucionCompra =
    'Seleccione el lote de salida antes de devolver existencias al proveedor.';
  SPreguntaStockDevolucionCompra =
    '%s · Almacén %s' + sLineBreak +
    'El stock registrado es de %g. Ha indicado %g.' +
    sLineBreak + 'El saldo quedará en negativo.' + sLineBreak +
    '¿Tiene esa cantidad en la tienda y quiere devolverla igualmente?';
  SAvisoDevolucionCompraFacturada =
    'No se puede borrar la devolución de compra: ya está facturada. Borre ' +
    'o deshaga primero la factura de compra vinculada.';
  SPreguntaBorrarDevolucionCompra =
    '¿Borrar la devolución de compra %s / %s?' + sLineBreak +
    'Se eliminarán sus líneas y se revertirán los movimientos de stock.';
  SErrorCabeceraDevolucionCompraSinGrabar =
    'Grabe la cabecera de la devolución antes de guardar líneas.';
  SErrorOrigenRecepcionNoDisponible =
    'La línea recibida ya no está disponible para esta devolución.';
  SErrorOrigenRecepcionCantidadPositiva = 'Indique una cantidad positiva.';
  SErrorOrigenRecepcionCantidad =
    'La cantidad supera el pendiente de la recepción. Quedan %g unidades.';
  SErrorOrigenRecepcionCabecera =
    'Seleccione la empresa y el proveedor de la devolución.';
  SErrorOrigenRecepcionPivote =
    'Las líneas vinculadas al albarán se editan en el modo por SKU.';
  SErrorOrigenRecepcionCantidadManual =
    'Edite la cantidad de la línea vinculada al albarán.';
  SSerieRecepcion = 'Serie';
  SLineaRecepcion = 'Línea';
  SAlmacenRecepcion = 'Almacén';
  SDescripcionRecepcion = 'Descripción';
  SLoteRecepcion = 'Lote';
  SCaducidadRecepcion = 'Caducidad';
  SReferenciaRecepcion = 'Ref. proveedor';
  SIvaRecepcion = 'IVA (%)';
  SValoracionDevolucion =
    'La salida de stock se valora al precio medio (PMP). ' +
    'El abono usa el precio de compra de la línea. Los importes pueden diferir.';
  STituloOrigenRecepcion = 'Líneas recibidas del proveedor';
  SPreguntaCantidadOrigenRecepcion =
    'Cantidad que desea devolver de %s (pendiente: %g):';
  SErrorSerieDevolucionCompraNoIndicada =
    'Seleccione una serie de devoluciones de compra de la empresa.';
  SErrorContadorDevolucionCompra =
    'No se pudo obtener un número de devolución de compra válido. Revise ' +
    'el contador DC de la serie %s y empresa %s.';
  SErrorBorrarEfectoCompraRemesado =
    'No se puede borrar el efecto: pertenece a una remesa. Quítelo desde ' +
    'Remesas de pago.';
  SErrorBorrarEfectoCompraPagado =
    'No se puede borrar el efecto: tiene un pago registrado.';
  SPreguntaCompensarEfectosCompra =
    '¿Procesar la selección? Si contiene abonos, se aplicarán a un ' +
    'efecto pendiente del mismo proveedor. Si todos son positivos, ' +
    'se fusionarán en un nuevo efecto.';
  SAvisoBorrarEfectoConAbonos =
    'No se puede borrar un efecto con abonos aplicados.';
  SAvisoActualizarCompensacion =
    'Actualice la base de datos con el script 926 antes de compensar ' +
    'abonos. No se ha aplicado ningún abono.';
  SAvisoCompensacionFacturaAbierta =
    'Cierre las facturas y los abonos antes de aplicar sus efectos.';
  SAvisoFusionConAbonosAplicados =
    'Este efecto ya tiene abonos aplicados. Registre el pago restante ' +
    'o seleccione otro abono para compensarlo, sin fusionarlo.';
  SAvisoCompensacionUnEfecto =
    'Seleccione un único efecto positivo y uno o varios abonos pendientes.';
  SAvisoCompensacionFracciones =
    'Los efectos a compensar deben tener importes en céntimos. ' +
    'Revise los importes con más de dos decimales.';
  SAvisoCompensacionExcesiva =
    'Los abonos superan el pendiente del efecto. Seleccione menos abonos.';
  SAvisoPagoEfectoNegativo =
    'Para aplicar un abono, selecciónelo junto con un efecto positivo ' +
    'del mismo proveedor y pulse Fusionar / compensar.';
  SAvisoTipoEfectoPagoActivo =
    'Configure un tipo de efecto activo en la forma de pago.';
  SAvisoGenerarEfectosFacturaAbierta =
    'Cierre la factura o el abono antes de generar sus efectos.';
  SErrorFusionarEfectosCompraEstado =
    'Solo se pueden fusionar efectos pendientes, sin pagos y sin remesa.';
  SErrorFusionarEfectosCompraOrigen =
    'Solo se pueden fusionar efectos de la misma empresa y proveedor.';
  SErrorFusionarEfectosCompraSinPendiente =
    'Los efectos seleccionados no tienen importe pendiente.';
  SErrorCerrarFacturaCompraSinLineas =
    'No se puede cerrar la factura: no tiene líneas con cantidad mayor que ' +
    '0. Añada líneas antes de cerrar.';
  // FZ-ISSUE-733: cierre y reapertura de borradores de compra.
  SErrorCerrarFacturaCompraSinRefProveedor =
    'No se puede cerrar la factura: falta la Ref. proveedor (el número ' +
    'de la factura del proveedor).';
  SCaptionCerrarFacturaCompra =
    'Cerrar factura';
  SNotaRecepcionCerrada =
    'CERRADO · Entrada registrada. Se permiten correcciones.';
  SNotaCompraSinStock = 'La factura no mueve existencias.';
  SAlbaranesDeFactura = 'Albaranes de origen: %s';
  SAvisoFormaSinTipoCompra =
    'La forma de pago «%s» no tiene un tipo de efecto activo. ' +
    'Para generar efectos, cámbiela o asigne un tipo en Formas de pago.';
  SCaptionReabrirFacturaCompra =
    'Reabrir';
  SAvisoCerrarCompraSinEfectos =
    'Este documento se cerrará sin vencimientos. Después de cerrarlo, ' +
    'pulse Generar efectos en la pestaña Efectos para registrarlos.';
  SAvisoCerrarCompraSinRecibos =
    'Este documento se cerrará sin vencimientos. Después de cerrarlo, ' +
    'pulse «%s» en la pestaña «%s» para registrarlos.';
  SPreguntaCerrarFacturaCompra =
    '¿Cerrar la factura? Quedará como definitiva para pagos y libros.';
  SPreguntaReabrirFacturaCompra =
    '¿Reabrir la factura? Quedará abierta y se podrá modificar.';
  // FZ-ISSUE-750: el recibo REAGP no es una factura.
  SPreguntaCerrarReciboCompra =
    '¿Cerrar el recibo? Quedará como definitivo para pagos y libros.';
  SPreguntaReabrirReciboCompra =
    '¿Reabrir el recibo? Quedará abierto y se podrá modificar.';
  // FZ-ISSUE-751: la cabecera de un documento cerrado es de solo lectura.
  SErrorFacturaCompraSinProveedor =
    'Indique el proveedor antes de guardar.';
  SErrorPrecioNegativoFacturaCompra =
    'El precio de compra no puede ser negativo. Revise el precio.';
  SErrorBorrarLineaAlbaranFacturado =
    'La línea pertenece al albarán %s. Para volver a facturarlo, ' +
    'elimine el borrador completo y vuelva a seleccionar los albaranes.';
  SErrorFacturaCompraCerradaModificada =
    'El documento está cerrado. Pulse «Reabrir» para modificarlo.';
  SErrorFacturaCompraDuplicadoTransaccion =
    'No se pudo comprobar el duplicado dentro del guardado de la factura.';
  SErrorFacturaCompraEmisorNoExiste =
    'El emisor %s de la factura ya no existe.';
  SAvisoFacturaCompraYaRegistrada =
    'La referencia %s ya está registrada en la factura %s/%s.';
  // FZ-ISSUE-168: factura del proveedor ya registrada.
  SPreguntaFacturaCompraDocExternoRepetido =
    'La factura %s del proveedor %s ya está registrada como %s/%s ' +
    'del %s.'#13#10#13#10 +
    'Sí: registrarla igualmente.'#13#10 +
    'No: abrir la factura ya registrada.'#13#10 +
    'Cancelar: seguir editando.';
  SErrorBorrarFacturaCompraEfectosPagados =
    'No se puede borrar la factura: tiene efectos pagados, remesados o ' +
    'compensados.';
  SPreguntaBorrarFacturaCompra =
    '¿Borrar la factura de compra %s / %s?' + sLineBreak +
    'Se eliminarán sus líneas y efectos, y se desmarcarán los albaranes ' +
    'vinculados.';
  SErrorCabeceraFacturaCompraSinGrabar =
    'Grabe la cabecera de la factura antes de guardar líneas.';
  SErrorContadorFacturaCompra =
    'No se pudo obtener un número de factura de compra válido. Revise el ' +
    'contador FP de la serie %s y empresa %s.';
  SAvisoAlmacenDestinoPedidoCompraObligatorio =
    'Debe seleccionar el almacén destino del pedido de compra.';
  SPreguntaBorrarPedidoCompra =
    '¿Borrar el pedido de compra %s / %s?' + sLineBreak +
    'Se eliminarán sus líneas y pendientes de recibir.';
  SErrorContadorPedidoCompra =
    'No se pudo obtener un número de pedido de compra válido. Revise el ' +
    'contador PC de la serie %s y empresa %s.';
  SErrorProveedorKitsNoSeleccionado =
    'Seleccione un proveedor antes de crear kits.';
  SErrorProveedorKitsSinGrabar =
    'Grabe el proveedor antes de crear kits.';
  SErrorCodigoKitProveedorObligatorio =
    'El kit necesita un código (p. ej. CURVA-STD).';
  SErrorNombreKitProveedorObligatorio =
    'El kit necesita un nombre.';
  SErrorRazonSocialProveedorObligatoria =
    'Introduzca la razón social del proveedor antes de grabar.';
  SErrorCoeficientePvpProveedor =
    '«Coeficiente PVP %%» admite valores entre %.4f %% y %.4f %%.' +
    sLineBreak + 'El margen sobre venta debe ser inferior al 90 %%.';
  SErrorMargenVentaProveedor =
    'El margen sobre venta debe ser inferior al 90 %.';
  SPreguntaCoeficientePvpBajoCoste =
    'Con un coeficiente PVP del %s %%, el precio de venta queda por ' +
    'debajo del coste. Para duplicar el coste, escriba 200 %%.' +
    sLineBreak + sLineBreak + '¿Quiere guardar el coeficiente indicado?';
  SErrorNifProveedorFacturacionDirecta =
    'Introduzca el NIF del proveedor: es obligatorio con «Facturación ' +
    'directa».';
  SErrorKitProveedorNoSeleccionadoParaTallas =
    'Cree o seleccione un kit antes de añadir tallas.';
  SErrorTallaDestinoKitProveedorObligatoria =
    'La fila del kit necesita la talla destino (p. ej. 38, M).';
  SErrorKitProveedorNoSeleccionado =
    'Seleccione o cree un kit primero.';
  SErrorSistemaTallasKitProveedorObligatorio =
    'El kit no tiene sistema de tallas. Asigne uno en la columna "Sistema ' +
    'tallas" para poder generar sus tallas.';
  SErrorCodigoAutomaticoProveedor =
    'No se pudo generar el código automático del proveedor.';
  SErrorOrdenAutomaticoProveedor =
    'No se pudo generar el orden automático del proveedor.';
  SErrorPrefijoEanSesionLargo =
    'PREFIJO_EAN_SES demasiado largo: %s';
  SErrorColorBasicoMaterializacionNoExiste =
    'No existe el color básico CODIGO_ATB=%s. Créelo en Mto Atributos ' +
    'Básicos antes de materializar.';
  SErrorAlmacenSesionParaAlbaranCompra =
    'Falta CODIGO_ALM_SES en la cabecera de la sesión para generar el ' +
    'albarán de compra.';
  SErrorAlmacenSesionParaPedidoCompra =
    'Falta CODIGO_ALM_SES en la cabecera de la sesión para generar el ' +
    'pedido de compra.';
  SErrorAlmacenSesionParaPendienteRecibir =
    'Falta CODIGO_ALM_SES en la cabecera de la sesión para generar el ' +
    'pedido pendiente de recibir.';
  SAvisoSelectorConjuntoFilaNoImplementado =
    'El selector de valores del conjunto fila aún no está implementado.' +
    sLineBreak + sLineBreak +
    'Mientras tanto, en la cabecera deje vacío el campo "Conjunto fila" ' +
    'para teclear los colores libremente.';
  STituloNuevaFilaCompra = 'Nueva fila';
  SSolicitudNombreFilaCompra =
    'Nombre de la fila (color del proveedor):';
  SErrorAlbaranCompraMovimientosNoEncontrado =
    'Albarán de compra %s/%s no encontrado para generar movimientos.';
  SErrorAlbaranCompraMovimientosYaGenerados =
    'El albarán %s/%s ya tiene movimientos generados. Revierte antes de ' +
    'volver a generar.';
  SErrorAlbaranCompraSinCantidadParaMovimientos =
    'El albarán %s/%s no tiene ninguna línea o celda con cantidad > 0 para ' +
    'generar movimientos.';
  SErrorMovimientosAlbaranCompraNoRegistrados =
    'La persistencia de movimientos de albaranes de compra no está ' +
    'registrada.';
  SErrorPedidosCompraNoRegistrados =
    'La persistencia de pedidos de compra no está registrada.';
  SErrorMovimientosDevolucionCompraNoRegistrados =
    'La persistencia de movimientos de devoluciones de compra no está ' +
    'registrada.';
  SErrorDevolucionCompraMovimientosNoEncontrada =
    'Devolución de compra %s/%s no encontrada para generar movimientos.';
  SErrorDevolucionCompraMovimientosYaGenerados =
    'La devolución %s/%s ya tiene movimientos generados. Revierte antes ' +
    'de volver a generar.';
  SErrorDevolucionCompraSinCantidadParaMovimientos =
    'La devolución %s/%s no tiene ninguna línea o celda con cantidad > 0 ' +
    'para generar movimientos.';
  SErrorSesionCompraNoActiva = 'No hay sesión activa.';
  SErrorLineaSesionSinNumero =
    'La línea aún no tiene número. Grabe la sesión primero.';
  SErrorSistemaTallasLineaSesionObligatorio =
    'La línea no tiene sistema de tallas. Asígnele uno en la columna ' +
    '"Sistema tallas" antes de aplicar el kit.';
  SErrorSistemaTallasTecleadoNoValido =
    'El sistema de tallas «%s» no existe o no es único. ' +
    'Escriba su código o selecciónelo en la lista.';
  SErrorKitProveedorNoExiste =
    'El kit %s no existe para el proveedor %s.';
  SErrorKitSinSistemaTallas =
    'El kit %s no tiene sistema de tallas. Asígneselo en Proveedores, ' +
    'pestaña Compras, para poder comprobar que coincide con el de la línea.';
  SErrorTallajeKitNoCoincide =
    'El tallaje del kit no coincide con el de la línea: kit = "%s", línea ' +
    '= "%s". Cambie el sistema de tallas de la línea o elija un kit de su ' +
    'mismo tallaje.';
  SErrorGestorTallasNoInicializado =
    'Gestor de tallas no inicializado.';
  SErrorKitSinTallasDefinidas =
    'El kit %s no tiene tallas definidas. Complételo en Proveedores, ' +
    'pestaña Compras.';
  SAvisoTallasKitSinCorrespondencia =
    'Tallas del kit sin correspondencia en el sistema de la línea (no ' +
    'aplicadas): %s';
  SErrorTallasKitSinCorrespondencia =
    'Ninguna talla del kit casa con el sistema de tallas de la línea.';
  SErrorSesionIncidenciasSinDetalle =
    'Hay incidencias sin detalle.';
  SErrorDataModuleSesionNoInicializado =
    'DataModule no inicializado.';
  SErrorSesionNoCerradaParaRevertir =
    'La sesión no está CERRADA, no hay nada que revertir.';
  STextoLineaIncidenciaSesion = 'Línea %d';
  STextoCabeceraIncidenciaSesion = 'Cabecera';
  SFormatoIncidenciaSesion = '[%s] %s: %s';
  SErrorSesionInactivaIncidencia =
    '[CABECERA] No hay sesión activa.';
  STipoIncidenciaCabecera = 'CABECERA';
  SErrorEmpresaSesionFaltante =
    'Falta CODIGO_EMP_SES (Empresa).';
  SErrorProveedorSesionFaltante =
    'Falta CODIGO_PRV_SES (Proveedor).';
  SErrorAlmacenSesionFaltante =
    'ESGENERA_ALBARAN=S pero no hay CODIGO_ALM_SES (Almacén).';
  SErrorSesionSinLineas = 'La sesión no tiene líneas.';
  SErrorSesionModificadaAntesDeMaterializar =
    'La sesión ha cambiado. Revise sus datos y vuelva a abrir la materialización.';
  STipoIncidenciaDuplicadoInterno = 'DUP_INTRA';
  SErrorCodigoDuplicadoInternoSesion =
    'Código %s repetido dentro de la sesión (primera vez en línea %d). ' +
    'Marque esta línea como REUSAR o cambie el código.';
  STipoIncidenciaDuplicado = 'DUPLICADO';
  // Habla de artículos, no de la tabla (FZ-ISSUE-740).
  SErrorCodigoDuplicadoSesion =
    'El artículo %s%s ya existe. Decida si reutilizarlo o cambiar el ' +
    'código.';
  SCaptionCodigoPropuestoEnLinea =
    'El código propuesto %s ya está utilizado en la línea %d';
  SCaptionCodigoPropuestoExistente =
    'El código propuesto pertenece a un artículo existente';
  SCaptionCodigoDejarPendiente = 'Dejar &pendiente (ESC)';
  SCaptionReusarArticuloSesion =
    'Reutilizar el mismo artículo de la otra línea';
  SErrorCodigoNuevoSesion = 'Introduzca un código distinto y no vacío.';
  SErrorReusoSinArticuloSesion =
    'No hay un artículo %s que reutilizar ni una línea que lo cree. ' +
    'Cambie el código o conserve una línea como artículo nuevo.';
  SErrorPvpIncompatibleArticuloSesion =
    'El artículo %s tiene PVP distintos para la misma talla o medida ' +
    'en la sesión (%s y %s). Iguale los PVP o asigne códigos ' +
    'distintos antes de materializar.';
  STipoIncidenciaCodigo = 'CODIGO';
  SErrorLineaSesionSinCodigo =
    'La línea no tiene CODIGO_ART_TENTATIVO_SESLIN.';
  SErrorFormulaCodigoArticuloLlaves =
    'La fórmula del código de artículo contiene llaves sin cerrar o ' +
    'mal colocadas.';
  SErrorFormulaCodigoArticuloParametro =
    'El parámetro "%s" no existe en la fórmula del código de artículo. ' +
    'Use CodFamilia, ContadorFamilia, ModeloProv o CodProv entre llaves.';
  SErrorFormulaCodigoArticuloAncho =
    'El ancho de "%s" no es válido en la fórmula del código de ' +
    'artículo. Tras los dos puntos va un número de 1 a %d, por ejemplo ' +
    '{CodProv:3}.';
  SErrorFormulaCodigoArticuloSinParametros =
    'La fórmula del código de artículo debe incluir al menos uno de estos ' +
    'parámetros entre llaves: CodFamilia, ContadorFamilia, ModeloProv, ' +
    'CodProv o CodArt.';
  SErrorFormulaCodigoArticuloDatos =
    'No están informados todos los datos que requiere la fórmula del ' +
    'código de artículo.';
  SErrorFormulaCodigoArticuloResultadoVacio =
    'La fórmula ha generado un código de artículo vacío.';
  SErrorFormulaCodigoArticuloLongitud =
    'La fórmula ha generado el código "%s" con %d caracteres. El máximo ' +
    'permitido es %d.';
  STipoIncidenciaDescripcion = 'DESCRIPCION';
  SErrorLineaSesionSinDescripcion =
    'Línea sin descripción (código %s).';
  STipoIncidenciaCantidades = 'CANTIDADES';
  SErrorLineaMatrizSinCantidades =
    'Línea MATRIZ sin cantidades por talla (código %s - %s).';
  STipoIncidenciaSistemaTallas = 'SISTEMA_TALLAS';
  SErrorLineaMatrizSinSistemaTallas =
    'Línea MATRIZ sin sistema de tallas (código %s).';
  SErrorColorCompraNoSeleccionado = 'Seleccione un color.';
  SErrorConexionResolverColorCompra =
    'No hay conexión para resolver el color.';
  SErrorColorBasicoCompraNoExiste =
    'No existe el color básico "%s".';
  SErrorResolverColorCompra =
    'No se pudo resolver el color "%s".';
  SErrorSistemaTallasSuperaMaximoPivote =
    '- Artículo %s: sistema "%s" con %d tallas (máximo %d).';
  SErrorActivarPivoteTallas =
    'No se puede activar el modo pivote por tallas:' +
    sLineBreak + sLineBreak + '%s' + sLineBreak +
    'Se mantiene la vista plana (línea por SKU).';
  SAvisoArticuloYaEnTallasHorizontal =
    'El artículo %s ya está en la línea %s. En «Tallas horiz.» cada ' +
    'artículo y color ocupa una sola fila: ponga ahí las unidades.';
  SErrorActivarTallasHorizontalesParaColor =
    'Active las tallas en horizontal antes de elegir color.';
  SErrorLineaActivaColorNoDisponible =
    'No hay una línea activa para cambiar el color.';
  SErrorColorCompraConCantidades =
    'El color se elige antes de introducir cantidades. Cree una línea de ' +
    'color nueva para no mezclar tallas.';
  SErrorConsultaLineasCompraNoAbierta =
    'No está abierta la consulta de líneas.';
  SErrorLineaActivaColorNoEncontrada =
    'No se encontró la línea activa para cambiar el color.';
  SErrorLineaActivaCompraSinArticulo =
    'La línea activa no tiene artículo.';
  SErrorPedidoCompraSinPendientesAlmacen =
    'No hay líneas pendientes de recibir para el almacén "%s" en el pedido ' +
    '%s/%s.';
  SErrorAlmacenPedidoCompraNoSeleccionado =
    'Debe seleccionar un almacén.';
  SPedidoCompraConRecepcionesNoBorrable =
    'No se puede borrar el pedido de compra %s / %s: tiene albaranes ' +
    'vinculados. Borre primero los albaranes correspondientes.';
  SErrorPedidoCompraSinCantidadesRecibir =
    'No hay cantidades "A recibir" tecleadas para el almacén "%s" en el ' +
    'pedido %s/%s.';
  SErrorContadorAlbaranCompraNoDisponible =
    'No se pudo obtener un número de albarán del contador "AB".';
  SErrorCrearLineasAlbaranCompra =
    'No se pudo crear ninguna línea del albarán (líneas origen no ' +
    'encontradas o sin pendiente de recibir).';
  SPdfAbrirProveedor = 'Abrir después de exportar';
  SPdfImpresionProveedor = 'Impresión optimizada';
  SPdfFormularioProveedor = 'Formularios interactivos';
  SPdfParcialProveedor = 'Incrustación parcial';
  SPdfSinEstandarProveedor = 'Ninguno';
  SInfoAlbaranCompraCreado =
    'Albarán %s/%s creado correctamente (%d líneas, %s unidades).';
  SErrorAlbaranCompraDestinoNoSeleccionado =
    'Debe seleccionar el albarán de destino.';
  SInfoLineasIncorporadasAlbaranCompra =
    'Líneas incorporadas al albarán %s/%s.';
  SErrorIncorporarLineasAlbaranCompra =
    'No se pudo incorporar ninguna línea (líneas origen no encontradas o ' +
    'sin pendiente de recibir).';
  SInfoLineasIncorporadasAlbaranCompraConCantidad =
    'Líneas incorporadas al albarán %s/%s (%d líneas).';
  SErrorArticuloSinSistemaTallasCompra =
    '- Artículo sin sistema de tallas: %s';
  SErrorActivarTallasHorizontalesCompra =
    'No se puede activar tallas en horizontal:' +
    sLineBreak + sLineBreak + '%s' + sLineBreak +
    'Asigne un sistema de tallas o elimine la línea.';
  SErrorAlbaranCompraNoAbierto =
    'No está abierto el albarán de compra.';
  SErrorArticuloNoSeleccionadoBuscarSkusAlbaranCompra =
    'Seleccione un artículo antes de buscar sus SKUs.';
  SErrorAlbaranCompraNoInicializado =
    'No está inicializado el albarán de compra.';
  STextoAlbaranCompra = 'un albarán';
  SPreguntaAbrirSeriesAlbaranCompra =
    'No hay series de albaranes de compra (tipo AB) para la empresa "%s".' +
    sLineBreak +
    'Se dan de alta en Empresas -> Series. ¿Abrir el mantenimiento de ' +
    'Empresas ahora?';
  SErrorAlbaranCompraSinImpresionActivo =
    'No hay albarán de compra activo que imprimir.';
  SErrorAlbaranCompraRevisionCambiada =
    'El albarán de compra %s / %s ha cambiado desde que lo abrió. ' +
    'Cancele los cambios pendientes y recargue el albarán.';
  SErrorAlbaranCompraNoActivo =
    'No hay albarán de compra activo.';
  SPreguntaGrabarAlbaranCompraSinSku =
    'Las líneas %s tienen artículos con variaciones sin SKU asignado. ' +
    '¿Grabar de todas formas?';
  SErrorAlbaranCompraNecesarioElegirEmpresa =
    'Cree o seleccione un albarán de compra antes de elegir la empresa.';
  SErrorAlbaranCompraNecesarioElegirProveedor =
    'Cree o seleccione un albarán de compra antes de elegir el proveedor.';
  SAvisoAlbaranCompraSinPedido =
    'Este albarán no procede de ningún pedido de compra.';
  SAvisoAlbaranCompraSinFactura =
    'Este albarán no tiene factura de compra creada.';
  // FZ-ISSUE-2084: una entrada con fecha anterior a ventas ya hechas cambia
  // su coste; al guardar se dice, con el número de ventas afectadas.
  SAvisoAlbaranCompraRecalculaVentas =
    'Datos guardados correctamente.' + sLineBreak + sLineBreak +
    'La fecha de este albarán es anterior a ventas ya hechas de sus ' +
    'artículos (%d). El coste y el margen de esas ventas se recalculan ' +
    'con el nuevo precio medio, también en días ya revisados.';
  SPreguntaEliminarLineaAlbaranCompra =
    '¿Está seguro de que desea eliminar esta línea?';
  SPreguntaBorrarPropiedadPlantillaCompra =
    '¿Borrar la propiedad?';
  SPreguntaBorrarKitPlantillaCompra = '¿Borrar el kit?';
  SErrorGrabarAltaSesionAntesContinuar =
    'Grabe la sesión nueva antes de continuar con esta operación.';
  SErrorCabeceraSesionAntesLineas =
    'Cree y grabe la cabecera de la sesión antes de añadir líneas.';
  SErrorSesionSinDocumentosCreados =
    'La sesión no tiene documentos creados.';
  SErrorMantenimientoTipoDocumentoNoDisponible =
    'No hay mantenimiento disponible para el tipo de documento "%s".';
  SPreguntaAbrirSeriesSesionCompra =
    'No hay series de sesiones de compra (tipo SE) para la empresa "%s".' +
    sLineBreak +
    'Se dan de alta en Empresas -> Series. ¿Abrir el mantenimiento de ' +
    'Empresas ahora?';
  SErrorSesionElegirProveedorNoSeleccionada =
    'Cree o seleccione una sesión antes de elegir el proveedor.';
  SErrorProveedorSesionSinKits =
    'El proveedor de la sesión no tiene kits definidos. Se crean en ' +
    'Proveedores, pestaña Compras.';
  SErrorKitProveedorDesplegableNoSeleccionado =
    'Elija un kit del proveedor en el desplegable.';
  SPreguntaBorrarLineaSesionCompra =
    '¿Borrar la línea seleccionada?';
  SPreguntaDescartarEdicionLineaSesionCompra =
    '¿Descartar los cambios pendientes de esta línea?';
  SErrorSesionYaMaterializada =
    'La sesión ya está cerrada. No se puede materializar dos veces.';
  SErrorLineasPedidoYAlbaranSesion =
    'Las líneas del pedido y del albarán de la sesión no coinciden.';
  // Un documento por almacén: almacenes sin serie propia (una línea por
  // almacén y documento: almacén, documento y serie que usará).
  SAvisoAlmacenesSinSeriePropia =
    'Estos almacenes no tienen serie propia y sus documentos se ' +
    'numerarán en la serie elegida:' + sLineBreak + sLineBreak + '%s' +
    sLineBreak + sLineBreak + '¿Crear los documentos igualmente?';
  SLineaAlmacenSinSeriePropia = '%s · %s: serie %s';
  SInfoDuplicadosSesionMarcadosReusar =
    'Se han detectado y marcado %d línea(s) como REUSAR de códigos ' +
    'repetidos dentro de esta sesión (variantes color/SKU del mismo ' +
    'artículo). La materialización crea el artículo una sola vez.';
  SInfoSesionMaterializadaSinDocumentos =
    'Sesión materializada (sin documentos).';
  SErrorSesionNoCerradaParaReversion =
    'La sesión no está CERRADA. Solo se pueden revertir sesiones ' +
    'materializadas.';
  SErrorReversionSesionMigracionPendiente =
    'No se puede revertir la sesión: falta aplicar la migración ' +
    '20261004_reversion_sesiones_bloqueos_v2.sql en la base de datos.';
  SErrorReversionSesionConIncidencias =
    'No se puede revertir la sesión porque sus documentos tienen ' +
    'dependencias:' + sLineBreak + '%s' + sLineBreak +
    'No se ha modificado ningún dato.';
  SIncidenciaReversionFacturaCompra =
    '- El albarán de compra %s está incluido en la factura de compra %s.';
  SIncidenciaReversionSalidaPosterior =
    '- El albarán de compra %s no puede revertirse por una venta, otra ' +
    'salida posterior o datos de stock no verificables: %s.';
  SIncidenciaReversionPedidoRecibido =
    '- El pedido de compra %s ya fue recibido o tiene un albarán ' +
    'dependiente: %s.';
  SIncidenciaReversionTipoDocumento =
    '- La sesión contiene un documento de tipo no soportado: %s %s.';
  SIncidenciaReversionDocumentoIncompleto =
    '- La sesión contiene una referencia %s incompleta (serie "%s", ' +
    'número "%s").';
  SIncidenciaReversionReferenciaSinMapa =
    '- La referencia %s %s de la cabecera no aparece en el mapa de ' +
    'documentos de la sesión.';
  SIncidenciaReversionDocumentoCompartido =
    '- El documento %s %s también está vinculado a la sesión %s.';
  SPreguntaRevertirSesionCompra =
    'Se borrarán los pedidos, albaranes y movimientos de almacén creados ' +
    'por esta sesión, que volverá a BORRADOR.' + sLineBreak + sLineBreak +
    'La operación se bloqueará si esos documentos están facturados, si ' +
    'el pedido ya fue recibido o si hay ventas u otras salidas ' +
    'posteriores de stock.' +
    sLineBreak + sLineBreak +
    'Los artículos, sus tallas y colores y los códigos de barras se ' +
    'conservan: al volver a crear los documentos no se duplican.' +
    sLineBreak + sLineBreak +
    '¿Continuar?';
  SInfoSesionRevertida = 'Sesión revertida. Estado: BORRADOR.';
  SErrorRevertirSesionCompra =
    'No se pudo revertir la sesión:' + sLineBreak + '%s';
  SErrorSesionActivaImprimirNoDisponible =
    'No hay sesión activa que imprimir.';
  SErrorSistemasTallasSesionNoDisponibles =
    'No hay sistemas de tallas activos en fza_atributos_conjuntos ' +
    '(ID_VA_AC=''TAL'').';
  SErrorCambiarSistemaTallasModeloExistente =
    'El sistema de tallas no se puede cambiar en un modelo que ya existe: ' +
    'queda fijado al del artículo. Solo puede añadir colores o tallas ' +
    'nuevos.';
  SAvisoArticuloSesionSinTallaje =
    'El artículo %s no tiene sistema de tallas: sus unidades van en la ' +
    'columna Uds. Para repartirlas por talla, asígnele un tallaje en su ' +
    'ficha.';
  SErrorColoresBasicosSesionNoDisponibles =
    'No hay colores básicos cargados en fza_atributos_basicos para ' +
    'ID_VA=''CO''.';
  SErrorEfectosCompraFusionInsuficientes =
    'Seleccione dos o más efectos impagados.';
  SPreguntaAbrirSeriesDevolucionCompra =
    'No hay series de devoluciones a proveedor (tipo DC) para la empresa ' +
    '"%s".' + sLineBreak +
    'Se dan de alta en Empresas -> Series. ¿Abrir el mantenimiento de ' +
    'Empresas ahora?';
  SErrorLineaColorDevolucionNoEncontrada =
    'No se ha encontrado ninguna línea de ese color.';
  SErrorDevolucionCompraSinImpresionActiva =
    'No hay devolución de compra activa que imprimir.';
  SErrorDevolucionCompraNoActiva =
    'No hay devolución de compra activa.';
  SErrorProveedorDevolucionFilaNoSeleccionado =
    'Seleccione un proveedor antes de devolver la fila.';
  SErrorAlmacenDevolucionFilaNoSeleccionado =
    'Seleccione el almacén de salida antes de devolver el stock.';
  SErrorColorDevolucionFilaNoSeleccionado =
    'Seleccione el color de la fila antes de devolver su stock.';
  SCaptionDevolverLoteCompleto = 'Devolver todo el lote';
  SCaptionDevolverArticuloCompleto = 'Todo el artículo en stock';
  SPreguntaCodigoLoteDevolucion = 'Código del lote de reposición';
  SPreguntaDevolverStockCompleto =
    '¿Añadir a la devolución todas las existencias disponibles de %s ' +
    'en el almacén %s?';
  SErrorDevolverStockCompletoSinExistencias =
    'No hay existencias disponibles de %s para esta devolución.';
  SErrorDevolverStockCompletoNoEditable =
    'La devolución ya no se puede modificar. Actualiza la ficha.';
  SErrorDevolverStockCompletoSinEspacio =
    'La devolución no admite tantas líneas. Cree otra devolución.';
  SInfoDevolverStockCompleto =
    'Se han añadido %d líneas a la devolución.';
  SPreguntaGrabarDevolucionCompraSinSku =
    'Las líneas %s tienen artículos con variaciones sin SKU asignado. ' +
    '¿Grabar de todas formas?';
  SErrorDevolucionCompraNoAbierta =
    'No está abierta la devolución de compra.';
  SErrorDevolucionCompraElegirEmpresaNoSeleccionada =
    'Cree o seleccione una devolución de compra antes de elegir la empresa.';
  SErrorDevolucionCompraElegirProveedorNoSeleccionada =
    'Cree o seleccione una devolución de compra antes de elegir el ' +
    'proveedor.';
  SPreguntaEliminarLineaDevolucionCompra =
    '¿Está seguro de que desea eliminar esta línea?';
  SPreguntaAbrirSeriesFacturaCompra =
    'No hay series de facturas de compra (tipo FP) para la empresa "%s".' +
    sLineBreak +
    'Se dan de alta en Empresas -> Series. ¿Abrir el mantenimiento de ' +
    'Empresas ahora?';
  SErrorProveedorNoSeleccionadoBuscarArticulosFacturaCompra =
    'Seleccione un proveedor antes de buscar artículos.';
  SErrorFacturaCompraNoAbierta =
    'No está abierta la factura de compra.';
  SErrorArticuloNoSeleccionadoBuscarSkusFacturaCompra =
    'Seleccione un artículo antes de buscar sus SKUs.';
  SErrorFacturaCompraSinImpresionActiva =
    'No hay factura de compra activa que imprimir.';
  SAvisoEtiquetasBorradorCompraPendientes =
    'Etiquetas de borrador de compra: pendiente (hito de informes).';
  SPreguntaGrabarFacturaCompraSinSku =
    'Las líneas %s tienen artículos con variaciones sin SKU asignado. ' +
    '¿Grabar de todas formas?';
  SErrorFacturaCompraNoInicializada =
    'No está inicializada la factura de compra.';
  SAvisoImpresionCompraSinNif =
    'El documento se imprimirá sin NIF del proveedor o emisor.';
  SErrorFacturaCompraElegirProveedorNoSeleccionada =
    'Cree o seleccione una factura de compra antes de elegir el proveedor.';
  SInfoGeneracionEfectosPagoCancelada =
    'Generación de efectos cancelada.';
  SInfoEfectosPagoGenerados =
    'Generados %d efecto(s) de pago.';
  SAvisoEfectosPagoNoGenerados =
    'No se pueden generar efectos para este documento porque ya tiene ' +
    'efectos pagados, compensados o remesados.';
  SErrorGenerarEfectosPagoSinBorrador =
    'No hay ninguna factura abierta (o hubo un error al generar).';
  SErrorEfectoCompraNoSeleccionado =
    'Seleccione un efecto en la rejilla de la pestaña Efectos.';
  SPreguntaEliminarLineaFacturaCompra =
    '¿Está seguro de que desea eliminar esta línea?';
  SErrorProveedorNoSeleccionadoBuscarArticulosPedidoCompra =
    'Seleccione un proveedor antes de buscar artículos.';
  SErrorPedidoCompraNoAbierto =
    'No está abierto el pedido de compra.';
  SErrorProveedorObligatorioLineasPedidoCompra =
    'Seleccione un proveedor antes de añadir líneas al pedido.';
  SErrorEmpresaTecleadaNoExiste =
    'No existe la empresa «%s». Elíjala de la lista.';
  SErrorProveedorTecleadoNoExiste =
    'No existe el proveedor «%s». Elíjalo de la lista o búsquelo ' +
    'con la lupa.';
  SErrorArticuloNoSeleccionadoBuscarSkusPedidoCompra =
    'Seleccione un artículo antes de buscar sus SKUs.';
  SErrorPedidoCompraNoInicializado =
    'No está inicializado el pedido de compra.';
  STextoPedidoCompra = 'un pedido';
  SErrorExpandirRecibidosNoActivo =
    'Active "Expandir recibidos" antes de usar este atajo.';
  SInfoTallasPendientesRecibirNoDisponibles =
    'No hay tallas pendientes de recibir en la fila activa.';
  SInfoPedidoCompraSinPendientesRecibir =
    'No hay nada pendiente de recibir en el pedido.';
  SAvisoPedidoCompraUnaUnidadOtroAlmacen =
    'Queda %s unidad marcada en «A recibir» para otros almacenes. ' +
    'Vuelva a pulsar «Crear albarán» y elija el almacén %s. Para ' +
    'incorporarla al mismo albarán, selecciónelo en «%s».';
  SAvisoPedidoCompraRecepcionOtrosAlmacenes =
    'Quedan %s unidades marcadas en «A recibir» para otros almacenes. ' +
    'Vuelva a pulsar «Crear albarán» y elija el almacén %s. Para ' +
    'incorporarlas al mismo albarán, selecciónelo en «%s».';
  SPreguntaGrabarPedidoCompraSinSku =
    'Las líneas %s tienen artículos con variaciones sin SKU asignado. ' +
    '¿Grabar de todas formas?';
  SErrorPedidoCompraNecesarioElegirEmpresa =
    'Cree o seleccione un pedido de compra antes de elegir la empresa.';
  SErrorPedidoCompraNecesarioElegirProveedor =
    'Cree o seleccione un pedido de compra antes de elegir el proveedor.';
  SErrorTallasHorizontalesNecesariasElegirColor =
    'Active las tallas en horizontal antes de elegir color.';
  SErrorArticuloNoSeleccionadoElegirColorPedidoCompra =
    'Seleccione un artículo antes de elegir color.';
  SErrorArticuloPedidoCompraSinColoresBasicos =
    'El artículo "%s" no tiene colores básicos activos en sus SKUs.';
  SPreguntaEliminarLineaPedidoCompra =
    '¿Está seguro de que desea eliminar esta línea?';
  SAvisoAltaCompraSinSeries =
    'No hay series vigentes de tipo %s para la empresa %s.' +
    sLineBreak + 'Puede configurarlas en Empresas > Series.';
  SPreguntaAbrirSeriesPedidoCompra =
    'No hay series de pedidos de compra (tipo PC) para la empresa "%s".' +
    sLineBreak +
    'Se dan de alta en Empresas -> Series. ¿Abrir el mantenimiento de ' +
    'Empresas ahora?';
  SErrorPedidoCompraNoActivo =
    'No hay pedido de compra activo.';
  SAvisoPedidoCompraEliminadoRecepcion =
    'Otro puesto ha borrado el pedido de compra %s/%s.';
  SAvisoPedidoCompraReducidoRecepcion =
    'El pendiente del pedido %s/%s ha cambiado. Revise las tallas afectadas.';
  SDetallePedidoCompraReducidoRecepcion =
    'Línea %s (%s): marcadas %s, disponibles %s.';
  SConfirmarRecepcionPedidoCompraReducida =
    '¿Recibir solo las cantidades disponibles? Puede registrar el exceso ' +
    'en un albarán de compra aparte o cancelar esta recepción.';
  SErrorPedidoCompraLineaCambioRecepcion =
    'La línea %s del pedido ha cambiado. Vuelva a preparar la recepción.';
  SErrorPedidoCompraNoActivoCrearAlbaran =
    'No hay un pedido seleccionado.';
  // FZ-ISSUE-1133: pedido existente sin nada que recibir.
  SErrorPedidoCompraSinPendienteCrearAlbaran =
    'El pedido ya ha sido albaranado, no hay cantidades pendientes de ' +
    'recibir.';
  SErrorAlmacenLineaPedidoCompraNoExiste =
    'Línea %s: el almacén «%s» no existe. Elíjalo de la lista.';
  SErrorCrearAlbaranDesdePedidoCompra =
    'Error al crear el albarán: %s';
  SPreguntaBorrarKitProveedor =
    '¿Borrar el kit seleccionado y todas sus tallas?';
  SErrorRemesaCompraNoSeleccionada = 'Seleccione una remesa.';
  SErrorEliminarRemesaCompraConCargo =
    'No se puede eliminar una remesa con cargo realizado.';
  SPreguntaEliminarRemesaCompra =
    '¿Eliminar la remesa seleccionada? Los efectos volverán a quedar ' +
    'pendientes de remesar.';
  SInfoRemesaCompraEliminada = 'Remesa eliminada.';
  SErrorEliminarRemesaCompra =
    'No se pudo eliminar la remesa.';
  SErrorAnadirEfectosRemesaCompraConCargo =
    'No se pueden añadir efectos a una remesa con cargo realizado.';
  SErrorEfectosRemesaCompraNoCargados =
    'No hay efectos cargados.';
  SErrorEfectoRemesaCompraNoSeleccionado =
    'Seleccione un efecto de la remesa.';
  SCaptionQuitarEfectoRemesaCompra = '&Quitar efecto';
  SCaptionRechazarEfectoRemesaCompra = 'Registrar recha&zo';
  SPreguntaRechazarEfectoRemesaCompra =
    '¿Registrar el rechazo bancario del efecto seleccionado? ' +
    'Volverá a quedar pendiente para otra remesa.';
  SInfoEfectoRemesaCompraRechazado =
    'Rechazo registrado. El efecto queda pendiente para otra remesa.';
  SErrorRechazarEfectoRemesaCompra =
    'Solo se pueden rechazar efectos sin pagos de una remesa SEPA generada.';
  SErrorQuitarEfectosRemesaCompraConCargo =
    'No se pueden quitar efectos de una remesa con cargo realizado.';
  SPreguntaQuitarEfectoRemesaCompra =
    '¿Quitar el efecto seleccionado de la remesa?';
  SInfoEfectoRemesaCompraQuitado =
    'Efecto quitado de la remesa.';
  SErrorQuitarEfectoRemesaCompra =
    'No se pudo quitar el efecto.';
  SErrorEfectoRemesaCompraSinPendiente =
    'El efecto seleccionado no tiene importe pendiente.';
  STextoEfectoPendienteRemesaCompra =
    'Efecto %d - pendiente %.2f';
  SInfoEfectoRemesaCompraConciliado = 'Pago registrado.';
  SErrorConciliarEfectoRemesaCompra =
    'No se pudo registrar el pago.';
  SErrorRemesaCompraSinImportePendiente =
    'La remesa no tiene importe pendiente.';
  STextoRemesaCompraPendiente = 'Remesa pendiente %.2f';
  SInfoEfectosRemesaCompraConciliados =
    'Pago registrado. Efectos: %d.';
  SErrorConciliarRemesaCompra =
    'No se pudo registrar el pago de la remesa.';
  SErrorBancoPagoNoSeleccionado =
    'Seleccione un banco de pago.';
  // Fichero de transferencias SEPA de remesas de pago
  // (inLibSepaRemesasCompra, UniDataSepaRemesasCompraRepositorio):
  SErrorRemesaCompraSepaSinEfectos =
    'La remesa no tiene efectos pendientes de pago.';
  SErrorRemesaCompraSepaIdMensaje =
    'Identificador de mensaje SEPA no válido: «%s».';
  SErrorRemesaCompraSepaSinOrdenante =
    'La empresa de la remesa no tiene razón social.';
  SErrorRemesaCompraSepaSinBancoPago =
    'Asigne a la remesa el banco de pago antes de generar el fichero.';
  SErrorRemesaCompraSepaSinFechaCargo =
    'Indique la fecha de cargo de la remesa (botón «Fecha cargo»).';
  SErrorRemesaCompraSepaFechaPasada =
    'La fecha de cargo %s ya ha pasado y el banco rechazaría el ' +
    'fichero. Cámbiela con «Fecha cargo»; si la remesa está generada, ' +
    'reábrala antes.';
  SErrorRemesaCompraSepaImporte =
    'El pago %s no tiene un importe positivo.';
  SErrorRemesaCompraSepaSinBeneficiario =
    'El pago %s no tiene nombre de proveedor.';
  SErrorRemesaCompraSepaSinIbanBeneficiario =
    '%s no tiene IBAN ni en el efecto ni en la ficha del proveedor.';
  SErrorRemesaCompraSepaSinIbanAgricultor =
    '%s no tiene IBAN ni en el efecto ni en la ficha del cliente agricultor.';
  SErrorRemesaCompraSepaIbanNoValido =
    'El IBAN de %s no es válido: %s.';
  SErrorRemesaCompraSepaSinArchivo =
    'No se ha indicado el archivo de salida.';
  STextoBancoPagoRemesaSepa = 'la cuenta de cargo de la remesa';
  STextoConceptoTransferenciaRemesaCompra = 'Factura %s, efecto %d';
  SAvisoRemesaCompraFinSemana =
    'La fecha de cargo cae en fin de semana.';
  SAvisoRemesaCompraSinBic =
    'El banco de pago no tiene BIC. Puede indicarlo en Empresas > Bancos.';
  SAvisoRemesaCompraSepaIbanDistinto =
    '%s (pago %s): se usará el IBAN del efecto %s, pero la ficha del ' +
    'proveedor tiene %s.';
  SAvisoRemesaCompraSepaIbanAgricultorDistinto =
    '%s (pago %s): se usará el IBAN del efecto %s, pero la ficha del ' +
    'cliente agricultor tiene %s.';
  SPreguntaRemesaCompraSepaAvisos =
    'Revise estos datos antes de continuar:%s%s%s¿Generar el fichero ' +
    'con ellos?';
  SPreguntaFormatoSepaRemesaCompra =
    'Elija la versión del fichero de transferencias. La de 2009 ' +
    '(cuaderno 34-14) la aceptan todos los bancos españoles; la de 2019 ' +
    'es la de las guías EPC actuales. Si duda, pregunte a su banco.';
  SBotonFormatoSepa2009 = 'pain.001.001.03 (2009)';
  SBotonFormatoSepa2019 = 'pain.001.001.09 (2019)';
  SPreguntaRegenerarSepaRemesaCompra =
    'Esta remesa ya generó un fichero el %s con el identificador %s:%s' +
    '%s%sSi ya lo subió al banco, no suba otro. El nuevo fichero llevará ' +
    'el mismo identificador para que el banco rechace una segunda ' +
    'presentación. ¿Generarlo de nuevo?';
  SInfoSepaRemesaCompraGenerada =
    'Fichero de transferencias generado: %d pago(s) por %s.%s' +
    'La remesa queda GENERADA. Súbalo a la banca electrónica y registre ' +
    'los pagos cuando el banco los cargue.';
  SErrorGenerarSepaRemesaCompra =
    'No se pudo generar el fichero de transferencias: %s';
  SErrorRemesaCompraSepaConcurrente =
    'Otra sesión ha generado el fichero de esta remesa con otro ' +
    'identificador. Se ha borrado el fichero recién escrito: vuelva a ' +
    'intentarlo.';
  SErrorCargoCompraPasado =
    'La fecha de cargo debe ser hoy o una fecha posterior.';
  SErrorEditarRemesaCompra =
    'Solo se pueden modificar observaciones de remesas abiertas.';
  SErrorRemesaCompraGenerada =
    'La remesa tiene generado el fichero de transferencias. Reábrala ' +
    'para cambiarla.';
  SPreguntaReabrirRemesaCompra =
    'Al reabrir la remesa, el fichero generado deja de valer y el ' +
    'siguiente llevará otro identificador. Si ya lo subió al banco, ' +
    'anúlelo allí antes. ¿Reabrir la remesa?';
  SInfoRemesaCompraReabierta = 'Remesa reabierta.';
  SErrorRemesaCompraNoGenerada =
    'Solo se puede reabrir una remesa GENERADA sin pagos registrados.';
  SFiltroArchivoSepaRemesaCompra = 'Transferencias SEPA XML (*.xml)|*.xml';
  SNombreArchivoSepaRemesaCompra = 'remesa_pago_%s_%s';
  SErrorTipoDocumentoSesionNoSeleccionado =
    'Marque al menos uno: Albarán y/o Pedido.';
  SErrorAlmacenDestinoSesionNoIndicado =
    'Indique un almacén destino.';
  SErrorFacturaCompraExportarNoPreparada =
    'No hay factura de compra preparada para exportar.';
  // R02 - Pestaña de líneas de documentos de compra
  SCaptionTabLineasCompra = '&1_Líneas';
  // Conserva el espacio final: distingue el modo sin construir
  SCaptionTabLineasCompraSinConstruir = '&1_Líneas ';
  // R03 - Sesiones de compra: foto provisional y modal de modelo
  SCaptionSeleccioneLineaSesion =
    'Seleccione una línea de la sesión.';
  SCaptionLineaFotoDetalle = 'Línea %d · %s · %s';
  SCaptionLineaSinFotoProvisional =
    'Línea %d · sin foto provisional';
  SCaptionDestinoArticulo = 'artículo';
  SCaptionDestinoSku = 'SKU %s';
  SErrorLineaSesionDescargarFotosNoSeleccionada =
    'Seleccione o cree una línea antes de descargar fotos.';
  SErrorLineaSesionSinCodigoArticulo =
    'La línea activa no tiene código de artículo.';
  SErrorDescargarFotosArticulo =
    'No se pudieron descargar las fotos del artículo %s:' + sLineBreak +
    '%s';
  SInfoFotosArticuloDescargadas =
    'Descargadas %d foto(s) del artículo %s.';
  SErrorLineaSesionAsignarFotoNoSeleccionada =
    'Seleccione o cree una línea antes de asignar foto.';
  SInfoFotoLineaSesionAsignada =
    'Foto asignada a la línea %d.';
  SErrorAsignarFotoSesion = 'No se pudo asignar la foto.';
  SErrorGuardarFotoSesion = 'Error guardando foto: %s';
  SCaptionModeloCompra = 'Modelo';
  SCaptionCodigoCompra = 'Código';
  // R05 - Pestaña de líneas de documentos de compra sin acelerador
  SCaptionTabLineasDocCompra = '&1_Líneas';
  // Conserva el espacio final: distingue el modo sin construir
  SCaptionTabLineasDocCompraSinConstruir = '&1_Líneas ';
  // R07 - Pedidos de compra
  SCaptionContextoTallaPedido =
    'Talla %s    Pedido: %.0f    Recibido: %.0f';
  SCaptionAlbaranCreadoPedidoCompra =
    'Albarán creado desde el pedido %s/%s';
  // R11 - Modales de sesiones de compra y recepción
  SPreguntaDistribucionModeloRepetido =
    'El mismo modelo está en la línea %d. ¿Aplicar a esta línea su ' +
    'misma distribución de cantidades?';
  SCaptionCrearAlbaranDesdePedidoCompra =
    'Crear albarán desde pedido %s';
  SCaptionCodigoExistente = 'Código existente: %s';
  SErrorPreferenciaPrecargaNoValida =
    'La preferencia de precarga no es válida. Revise el perfil guardado.';
  SCaptionFiltrosPrecargaCompras = 'Filtros de carga...';
  SCaptionGuardarPrecargaCompras = 'Guardar precarga...';
  SDescripcionGuardarPrecargaCompras =
    'Series de precarga de la primera lista de compras';
  SInfoPrecargaComprasGuardada = 'Preferencia de precarga guardada.';
  SInfoPrecargaComprasPendiente =
    'Carga pendiente: seleccione las series que desea consultar.';
  SInfoPrecargaComprasTodas = 'Precarga: todas las series.';
  SInfoPrecargaComprasPerfil =
    'Consulta establecida en el perfil, sin precarga automática.';
  SErrorPrecargaComprasPerfilVacio =
    'La precarga guardada está incompleta. Revise el perfil de la pantalla.';
  SInfoPrecargaComprasSerie = 'Serie precargada: %s';
  SInfoPrecargaComprasVarias = 'Precarga: %d series seleccionadas.';
  SErrorPrecargaComprasEnEdicion =
    'Guarde o cancele los cambios del documento antes de cambiar ' +
    'las series de precarga.';
  STituloPrecargaCompras = '%s - seleccionar series';
  SExplicacionPrecargaCompras =
    'Elija las series que desea cargar en %s. La lista muestra primero ' +
    'las series con documentos más recientes.';
  SOrdenSeriesCompras = 'Series por fecha del último documento';
  SMarcarAnyoCompras = 'Marcar series del año:';
  SSeleccionManualCompras = 'Selección manual';
  SSeriesSinAnyoCompras = 'Sin año reconocible';
  STodasSeriesCompras = '&Todas las series (sin filtro)';
  SSerieConFechaCompras = '%s    |    Último documento: %s';
  SSerieSinCodigoCompras = '(Sin código de serie)';
  SFechaNoDisponibleCompras = 'sin fecha';
  SResultadoPendienteCompras =
    'Se comprobará la cantidad antes de cargar los documentos.';
  SBotonCalcularCompras = '&Calcular';
  SBotonNingunaCompras = '&Ninguna';
  SBotonCargarCompras = 'Ca&rgar';
  SBotonCancelarCompras = '&Cancelar';
  SSeleccionVaciaCompras =
    'Marque al menos una serie o seleccione «Todas las series». ' +
    'Una lista sin marcas no carga todos los documentos.';
  SCantidadDocumentosCompras = 'Documentos que se cargarán: %s.';
  SCantidadExcesivaCompras = 'Se cargarán más de %s documentos.';
  SPreguntaCargaExcesivaCompras =
    'La selección supera %s documentos y la carga puede tardar. ' +
    '¿Desea cargar los documentos de la selección actual?';
  SRepositorioComprasObligatorio =
    'La selección de series requiere un repositorio de precarga.';
  SErrorDocumentoPrecargaNoAdmitido =
    'La precarga por series solo admite pedidos y albaranes de compra.';
  SErrorSqlPrecargaNoAdmitido =
    'El SQL del perfil no permite identificar de forma segura la ' +
    'cabecera de compra. No se ha cambiado la consulta.';
  SErrorPrecargaDuranteEdicion =
    'Guarde o cancele el documento antes de cambiar la precarga.';
  SErrorConsultaAuxiliarActiva =
    'La consulta auxiliar de precarga debe estar cerrada.';
  SErrorSqlPrecargaModificado =
    'La consulta ha cambiado fuera de la precarga. No se ha sustituido ' +
    'el SQL del perfil.';
  STituloBuscarEmpresaFacturarAlbaranes = 'Buscar empresa';
  STituloBuscarProveedorFacturarAlbaranes = 'Buscar proveedor';
  SAlbaranCompraEnBorrador = '%s/%s: incluido en el borrador %s/%s.';
  SAlbaranCompraOmitido = '%s/%s: omitido.';
  SAlbaranCompraOmitidoEnBorrador =
    '%s/%s: omitido, ya está en el borrador %s/%s.';
  SAlbaranCompraOmitidoEnFactura =
    '%s/%s: omitido, ya está en la factura %s/%s.';
  SAlbaranCompraFallido = '%s/%s: error: %s';
  SAlbaranCompraPendiente =
    '%s/%s: pendiente; lote detenido tras el error.';
  SAdvertenciaLoteBorradorParcial =
    'El proceso se ha detenido. Los albaranes ya incorporados al ' +
    'borrador se conservan. Revise el error antes de reintentar.';
  SResumenAlbaranesEnBorrador =
    'Albaranes incorporados al borrador: %d. Omitidos: %d. ' +
    'Fallidos: %d. Pendientes: %d.';
  SBorradorResultadoAlbaranesCompra = 'Borrador: %s / %s.';
  // FZ-ISSUE-632: el borrador no copia el n.º de factura del proveedor.
  SAvisoNumeroProveedorBorradorAlbaranesCompra =
    'Si aún no lo tiene, indique en «Ref. proveedor» del borrador el ' +
    'n.º de factura del proveedor antes de cerrarlo: es obligatorio en ' +
    'el libro de IVA soportado.';
  // Rótulos de la variación «Tallas y colores» en sesiones de compra; con
  // otro tipo de variación los sustituyen los nombres de sus atributos
  // (FZ-ISSUE-420).
  SRotuloEjeFilaVariacionSesion = 'Color';
  SRotuloEjePivoteVariacionSesion = 'Talla';
  SRotuloSistemaPivoteVariacionSesion = 'Sistema tallas';
  SRotuloOtroValorFilaVariacionSesion = 'Otro %s';
  SErrorVariacionSesionObligatoria =
    'Hay varios tipos de variación: elija el de la sesión en Datos ' +
    'cabecera antes de grabarla.';
  SErrorVariacionSesionMaterializar =
    'La sesión %s/%s no tiene tipo de variación. Elíjalo en Datos ' +
    'cabecera antes de crear los artículos.';
  // Títulos de los modales de incidencias y error al materializar una
  // sesión de compra (FZ-ISSUE-727).
  STituloIncidenciasMaterializacionSesionCompra =
    'Hay incidencias que impiden materializar la sesión:';
  STituloErrorMaterializacionSesionCompra =
    'No se pudo materializar la sesión:';
  SAvisoLineasSesionOtraVariacion =
    'La sesión tiene %d línea(s) con colecciones del tipo de variación ' +
    'anterior. Revise su «%s».';
  SCaptionPaginaPedidoOriginal = 'Página %d de %d · %.0f%%';
  SCaptionSinPaginasPedidoOriginal = 'Sin páginas TIFF importadas';
  SCaptionColumnaPedidoARecibir = 'A recibir';
  SCaptionColumnaPedidoRecibida = 'Recibida';
  SCaptionColumnaPedidoModeloProveedor = 'Modelo prov.';
  SCaptionColumnaPedidoPrecioCompra = 'Precio compra';
  SCaptionColumnaPedidoPorcentajeIva = '% IVA';
  SCaptionLineasPedidoCompra = 'Líneas';
  SCaptionColumnaCompraTotalUnidades = 'Total uds.';
  STituloEmpresasLibrosIva = 'Empresas';
  STituloLibrosLibrosIva = 'Libros';
  SCaptionEjercicioLibrosIva = 'Ejercicio';
  SCaptionPeriodoLibrosIva = 'Periodo (trimestre o mes)';
  SEtiquetaPeriodoLibrosIva = 'Periodo';
  SFormatoPeriodoLibrosIva = '%d - %s';
  SFormatoNombreArchivoLibrosIva = 'Libros_IVA_%d_%s_%s';
  // FZ-ISSUE-632: aviso no bloqueante del libro de IVA soportado.
  SAvisoSinNumeroProveedorLibrosIva =
    'Hay %d factura(s) de compra en el libro de IVA soportado sin ' +
    'n.º de factura del proveedor, dato obligatorio del libro registro. ' +
    'Indíquelo en «Ref. proveedor» de cada factura:';
  SLineaSinNumeroProveedorLibrosIva = '%s  %s/%s  %s  %s';
  SRestoSinNumeroProveedorLibrosIva = '... y %d más.';
  // FZ-ISSUE-733: borradores sin cerrar que entran en el libro.
  SAvisoFacturasAbiertasLibrosIva =
    'Hay %d factura(s) de compra ABIERTAS (borradores sin cerrar) en el ' +
    'libro de IVA soportado. Entran en el libro igualmente; revíselas y ' +
    'ciérrelas con «Cerrar factura»:';
  // Listado de documentos proveedor (FZ-ISSUE-609): los textos de la
  // ventana de filtros y los nombres de tipo que viaja en la consulta.
  STituloTiposDocumentoInformeProveedor = 'Tipos doc.';
  STituloSeriesDocumentoInformeProveedor = 'Series doc.';
  SCaptionPedidosInformeProveedor = 'Pedidos';
  SCaptionAlbaranesInformeProveedor = 'Albaranes';
  SCaptionFacturasInformeProveedor = 'Facturas';
  SCaptionDevolucionesInformeProveedor = 'Devoluciones';
  STotalComprasNetasInformeProveedor =
    'COMPRAS NETAS (facturas + albaranes y devoluciones sin facturar)';
  SNombreTipoPedidoInformeProveedor = 'Pedido';
  SNombreTipoAlbaranInformeProveedor = 'Albarán';
  SNombreTipoFacturaInformeProveedor = 'Factura';
  SNombreTipoDevolucionInformeProveedor = 'Devolución';
  // FZ-ISSUE-638: coste y PVP por talla en las sesiones de compra.
  SEtiquetaFilaGeneralPreciosTalla = 'general';
  SFilaResumenPreciosTalla = '%s %s (coste %s)';
  STituloPreciosTallaSesion = 'Coste y PVP por talla - línea %d';
  SColumnaColorPreciosTalla = 'Color';
  SColumnaTallaPreciosTalla = 'Talla';
  SColumnaCostePreciosTalla = 'Coste';
  SColumnaPvpPreciosTalla = 'PVP';
  SInfoPreciosTallaHereda =
    'Coste de la línea: %s. PVP de la línea: %s. Las tallas que ' +
    'conserven el precio de la línea, o se dejen vacías, lo heredan.';
  SInfoPreciosTallaCoeficiente =
    'Al teclear el coste se propone el PVP con el coeficiente %s %% ' +
    'de la sesión.';
  SErrorPreciosTallaSinCeldas =
    'La línea no tiene tallas. Introduzca antes las cantidades.';
  SErrorPreciosTallaNegativo =
    'El precio de %s talla %s no puede ser negativo.';
  STituloConfirmarPreciosTarifa = 'Precios de tarifa de la sesión';
  SCabeceraConfirmarPreciosTarifa =
    'Al materializar se grabarán estas filas en la tarifa %s:';
  SAvisoArticulosConTarifaVigente =
    'Ya tienen precio en la tarifa: %s. ¿Qué hacer con su precio?';
  SOpcionTarifaModificarVigente = 'Modificar las filas vigentes';
  SOpcionTarifaNuevaDesde = 'Crear una tarifa nueva vigente desde:';
  SErrorFechaTarifaNueva =
    'Indique la fecha desde la que estará vigente la tarifa nueva.';

resourcestring
  // Tercera dimensión, fase 4. %s = valor de pestañas y artículo.
  SErrorPestanaLineaSinEjeVariacion =
    'La línea lleva el valor de pestañas %s, pero el tipo de variación ' +
    'del artículo %s no tiene ningún atributo en pestañas.';
  // Botones de la sesión con pestañas. %s = nombre del atributo en
  // pestañas, en minúsculas (copa, tipo de rosca...): sin suponer género
  // ni plural.
  SRotuloOtroValorPestanaSesion = 'Otro valor de %s';
  SRotuloTodosValoresPestanaSesion = 'Todos los valores de %s';
  SCaptionSesionVariosTiposVariacion =
    'Varios tipos de variación por línea';
  SCaptionSesionVariacionDefecto = 'Variación por defecto';
  // %s = nombre del atributo en pestañas.
  SAvisoSinValoresPestanaSesion =
    'No hay valores de %s para repetir la línea: delos de alta en la ' +
    'colección del atributo.';

resourcestring
  SCaptionPropiedadesFamiliaSesion =
    '&7. Propiedades de la familia';
  SAyudaPropiedadesSesionSinLinea =
    'Seleccione una línea para editar las propiedades de su familia.';
  SAyudaPropiedadesFamiliaSesion =
    'Línea %d · %s. Las propiedades en negrita son obligatorias.';
  SErrorGuardarPropiedadesSesion =
    'No se pudieron guardar las propiedades de la sesión: %s';
  SErrorPropiedadObligatoriaSesion =
    'Línea %d. Complete «%s» en la pestaña 7, Propiedades de la familia.';
  SFormatoDistribuidoCreacion =
    'Formato distribuido (solo al crear la sesión)';
  SFormatoDistribuidoAlta = 'Formato distribuido (por almacén)';

resourcestring
  SErrorPropiedadesArticuloSesionDiferentes =
    'Línea %d: las filas del mismo artículo tienen valores distintos ' +
    'para la propiedad «%s». Revise las propiedades antes de crear.';

resourcestring
  // FZ-ISSUE-752: compras directas que meten la mercancía en stock.
  // %s/%s = serie y número del documento.
  SCaptionMueveStockCompraDirecta =
    'Meter la mercancía en stock al cerrar';
  SCaptionPestanaMovimientosCompraDirecta = 'Movimientos';
  SErrorFacturaCompraMovimientosNoEncontrada =
    'No se encuentra el documento de compra %s/%s para meter su ' +
    'mercancía en stock.';
  SErrorFacturaCompraMovimientosYaGenerados =
    'La mercancía del documento %s/%s ya está en stock.';
  SErrorCompraDirectaSinLineasStock =
    'El documento %s/%s no tiene líneas con artículo y cantidad que ' +
    'meter en stock. Desmarque «Meter la mercancía en stock al cerrar» ' +
    'o revise las líneas.';
  // %d = número de líneas.
  SErrorCompraDirectaLineasSinAlmacen =
    'Hay %d líneas con artículo y sin almacén. Indique el almacén en ' +
    'la línea o en la cabecera.';
  SCaptionColMovNumeroCompraDirecta = 'Nº movimiento';
  SCaptionColMovFechaCompraDirecta = 'Fecha';
  SCaptionColMovLineaCompraDirecta = 'Línea';
  SCaptionColMovAlmacenCompraDirecta = 'Almacén';
  SCaptionColMovArticuloCompraDirecta = 'Artículo';
  SCaptionColMovSkuCompraDirecta = 'SKU';
  SCaptionColMovDescripcionCompraDirecta = 'Descripción';
  SCaptionColMovTipoCompraDirecta = 'Tipo';
  SCaptionColMovCantidadCompraDirecta = 'Cantidad';
  SCaptionColMovLoteCompraDirecta = 'Lote';
  SCaptionColMovCaducidadCompraDirecta = 'Caducidad';
  SCaptionColMovPmpCompraDirecta = 'PMP';
  SCaptionColMovCosteCompraDirecta = 'Coste total';

  // FZ-ISSUE-755: textos de compras directas que vivían fuera de inLibMsg*
  // (sin traducir). Registro fiscal (UniDataComprasDirectasFiscal):
  SCompraFiscalBloqueada =
    'El documento ya tiene un registro fiscal. No se puede modificar ' +
    'ni borrar; corresponde una rectificación.';
  SCompraFiscalCerrar = 'Cierre la compra antes de generar su registro fiscal.';
  SCompraFiscalDatos = 'Faltan datos fiscales del proveedor o de la empresa.';
  SCompraFiscalCuota =
    'Indique la fecha de registro contable y la cuota deducible del SII.';
  SCompraFiscalCuotaInvalida = 'La cuota deducible supera la cuota soportada.';
  SCompraFiscalCompensacionPendiente =
    'La compensación agrícola solo es deducible cuando se haya pagado. ' +
    'Indique cuota deducible cero si el pago está pendiente.';
  SCompraFiscalRepresentacion =
    'Confirme la autorización para remitir registros por el proveedor.';
  SCompraFiscalNoLocal = 'La compra no pertenece a la empresa local.';
  SCompraFiscalTransaccion = 'Finalice la operación anterior antes de emitir.';
  SCompraFiscalInexistente = 'No se encuentra la compra directa.';
  SCompraFiscalExcluida = 'Documento fuera de VeriFactu en el modo actual.';
  SCompraFiscalEnCurso =
    'Hay un envío en curso o de resultado incierto. Consulte su estado ' +
    'antes de volver a remitirlo.';
  SCompraFiscalSinModo =
    'Seleccione VERIFACTU o SII para remitir una compra directa.';
  // FZ-ISSUE-763
  SCompraFiscalRespuestaNoDefinitiva =
    'La AEAT no devolvió un resultado (HTTP %d). Consulte el estado del ' +
    'registro antes de volver a remitirlo.';
  SCompraFiscalSinApoderamiento =
    'El titular del certificado no puede remitir registros en nombre del ' +
    'proveedor. Hace falta su apoderamiento (o su certificado, o actuar ' +
    'como colaborador social), o que el proveedor emita su propia factura.';
  // Modalidades y textos legales (inLibComprasDirectas):
  SModalidadCompraDesconocida = 'Modalidad de compra desconocida: %s.';
  SRegimenAlbaranConLineas =
    'El régimen del albarán debe elegirse antes de añadir líneas.';
  SCompensacionAgricolaInvalida =
    'El porcentaje de compensación debe estar entre 0 y 100.';
  STextoAutofactura = 'Facturación por el destinatario';
  STextoReciboAgricola =
    'Recibo de compensación del régimen especial de agricultura, ' +
    'ganadería y pesca. Firma del productor: ____________________';
  SNombreCorreoReciboAgricola = 'recibo de compensación REAGP';
  // FZ-ISSUE-925: abono de una devolucion a proveedor.
  SCaptionGenerarAbonoDevolucionCompra =
    'Generar abono';
  SHintGenerarAbonoDevolucionCompra =
    'Crea el borrador de la factura rectificativa de compra (abono) de ' +
    'esta devolución, con las líneas en negativo.';
  STituloAbonoDevolucionCompra =
    'Borrador de abono de la devolución';
  SNombreAbonoDevolucionCompra =
    'Abono de compra (borrador)';
  SErrorAbonoDevolucionSinGrabar =
    'Grabe la devolución antes de generar su abono.';
  SErrorAbonoDevolucionYaGenerado =
    'La devolución %s/%s ya tiene abono: %s/%s.';
  // FZ-ISSUE-3065: la línea ya está en un abono.
  SPreguntaCambiarLineaDevolucionAbonada =
    'Esta línea ya está incluida en el abono %s. Si la cambia, la ' +
    'devolución dejará de coincidir con el abono.' + sLineBreak +
    '¿Desea cambiarla de todos modos?';
  SPreguntaBorrarLineaDevolucionAbonada =
    'Esta línea ya está incluida en el abono %s. Si la elimina, la ' +
    'devolución dejará de coincidir con el abono.' + sLineBreak +
    '¿Desea eliminarla de todos modos?';
  // FZ-ISSUE-3067: líneas añadidas después del abono.
  SPreguntaAnadirLineaDevolucionAbonada =
    'Esta devolución ya tiene el abono %s, que no incluye lo que añada. ' +
    'Para abonarlo, genere después otro abono.' + sLineBreak +
    '¿Desea añadirlo de todos modos?';
  SPreguntaAbonoLineasPendientes =
    'La devolución %s/%s ya tiene abono: %s/%s. Líneas sin abonar: %d.' +
    sLineBreak + '¿Desea generar otro abono solo con ellas?';
  SErrorAbonoDevolucionCancelada =
    'La devolución %s/%s está cancelada.';
  STituloFacturaOrigenAbonoCompra =
    'Factura que se rectifica';
  SEtiquetaFacturaOrigenAbonoCompra =
    'Factura del proveedor que rectifica el abono (opcional):';
  SSinFacturaOrigenAbonoCompra =
    '(Sin factura de origen)';
  SInfoAbonoDevolucionGenerado =
    'Creado el borrador de abono %s/%s. Indique el número del abono del ' +
    'proveedor antes de cerrarlo.';
  SErrorAbonoDevolucionNoGenerado =
    'No se ha generado el abono de la devolución.';


  // Textos de interfaz y validación revisados en noviembre de 2026.
  STextoLasFotosProvisionalesRequierenConfirmarLaTransaccionCompras =
    'Las fotos provisionales requieren confirmar la transacción.';
  STextoElRepositorioRequiereElContextoDeLaCompras =
    'El repositorio requiere el contexto de la sesión de compra';
  STextoElTipoNoTieneEjeDeFilasCompras =
    'El tipo no tiene eje de filas.';
  STextoFaltaLaEmpresaDeLaSesionCompras =
    'Falta la empresa de la sesion.';
  STextoPedidoImportadoDLineasDFotosYCompras =
    'Pedido importado: %d líneas, %d fotos y %d páginas TIFF.';
  STextoDLineasQuedanPendientesDeFamiliaYCompras =
    '%d líneas quedan pendientes de familia y código interno.';
  STextoNoSeEncontroLaFotoSCompras =
    'No se encontró la foto %s.';
  STextoFotosDelPedidoCompras =
    'Fotos del pedido: ';
  STextoPedidoOriginalCompras =
    'Pedido original: ';
  STextoElOcrHaCompletadoAlgunasCantidadesMedianteCompras =
    'El OCR ha completado algunas cantidades mediante inferencias ' +
    'seguras. Revise estas líneas:';
  STextoAlbaranCreadoDesdeElPedidoSSCompras =
    'Albarán creado desde el pedido %s/%s';
  STextoAlbaranCompras =
    'Albarán';
  STextoElPedidoTieneCantidadesPendientesDeRecibirCompras =
    'El pedido tiene cantidades pendientes de recibir. ¿Desea ' +
    'cancelar lo pendiente y dar por terminada la recepción? Se ' +
    'conservarán las cantidades recibidas y sus albaranes.';
  STextoNoSeEncontroElArticuloSCompras =
    'No se encontró el artículo "%s".';
  STextoDesgloseIvaReCompras =
    'DESGLOSE IVA / RE';
  STextoTipoCompras =
    'Tipo';
  STextoBaseCompras =
    'Base';
  STextoIvaCompras =
    '% IVA';
  STextoIvaCompras2 =
    'IVA';
  STextoReCompras =
    '% RE';
  STextoReCompras2 =
    'RE';
  STextoSuperReducidoCompras =
    'Super reducido';
  STextoTotalBrutoCompras =
    'Total bruto';
  STextoDtoComercialCompras =
    'Dto. comercial';
  STextoTotalBasesCompras =
    'Total bases';
  STextoImpuestosCompras =
    'Impuestos';
  STextoRetencionIrpfCompras =
    'Retención IRPF';
  SOrdenarImporteDocumentosProveedor =
    'Mayor importe primero dentro de cada proveedor';
  SLineasDocumentosProveedor = 'Líneas';
  STextoDtoFinancieroCompras =
    'Dto. financiero';
  STextoTotalLiquidoCompras =
    'TOTAL LIQUIDO';
  STextoProveedorCompras =
    'PROVEEDOR';
  STextoDocumentoCompras =
    'DOCUMENTO';
  STextoFechaCompras =
    'Fecha: ';
  STextoEstadoCompras =
    'Estado: ';
  STextoRefPrvCompras =
    'Ref. Prv.: ';
  STextoCodArtCompras =
    'Cod. Art.';
  STextoRefPrvCompras2 =
    'Ref. Prv.';
  STextoDescripcionCompras =
    'Descripcion';
  STextoColorCompras =
    'Color';
  STextoSisCompras =
    'Sis.';
  STextoUdsCompras =
    'Uds.';
  STextoImporteCompras =
    'Importe';
  STextoTotalesCompras =
    'TOTALES';
  STextoLineaCompras =
    'Linea';
  STextoArticuloCompras =
    'Articulo';
  STextoSkuCompras =
    'SKU';
  STextoCantCompras =
    'Cant.';
  STextoPrecioCompras =
    'Precio';
  STextoTotalCompras =
    'Total';
  STextoTotalBaseCompras =
    'Total Base:';
  STextoTotalUdsCompras =
    'Total Uds:';
  STextoTipoDeDocumentoCompras =
    'Tipo de documento';
  STextoProveedorCompras2 =
    'Proveedor';
  STextoNombreProveedorCompras =
    'Nombre proveedor';
  STextoDocumentoCompras2 =
    'Documento';
  STextoFechaCompras2 =
    'Fecha';
  STextoReferenciaProveedorCompras =
    'Referencia proveedor';
  STextoAlmacenCompras =
    'Almacén';
  STextoTemporadaCompras =
    'Temporada';
  STextoCantidadCompras =
    'Cantidad';
  STextoBaseImponibleCompras =
    'Base imponible';
  STextoRecargoCompras =
    'Recargo';
  STextoTotalLiquidoCompras2 =
    'Total líquido';
  STextoTotalesPorTipoYProveedorCompras =
    'Totales por tipo y proveedor';
  STextoComprasNetasCompras =
    'Compras netas';
  STextoMargen100Compras =
    'Margen >= 100';

resourcestring
  SCaptionPesoBrutoCompra = 'Peso bruto';
  SCaptionTaraCompra = 'Tara';
  SErrorTaraSinPesoBruto = 'Indique el peso bruto para registrar la tara.';
  SErrorPesosAlbaranInvalidos =
    'El peso bruto debe ser positivo y la tara debe ser menor que el bruto.';

resourcestring
  SAlbaranCompraSinFecha =
    'Indique la fecha de cada albarán de compra antes de facturar el lote.';
  SAlbaranReagpSinCanalAgrario =
    'Asigne un canal de IVA agrario al albarán REAGP antes de facturarlo.';
  SAlbaranOrdinarioCanalAgrario =
    'El albarán es ordinario y tiene un canal de IVA agrario. ' +
    'Corrija el canal y vuelva a grabar el albarán antes de facturarlo.';
  SErrorCanalIvaAlbaranOrdinario =
    'Seleccione un canal de IVA de régimen general para el albarán.';
  SBorradorReagpSinCanalAgrario =
    'El borrador REAGP debe conservar el canal de IVA agrario del albarán.';
  SSinSerieFacturacionAlbaranesCompra =
    'No hay una serie de factura de compra válida para esta empresa ' +
    'y modalidad. Configúrela en Empresas > Series antes de crear el borrador.';
  SIdentidadFacturaCompraConDetalle =
    'No se puede cambiar la serie ni el número de una compra que ya ' +
    'tiene líneas, albaranes o efectos vinculados.';

resourcestring
  SCanalAgricolaNoVigente =
    'No hay un canal de IVA agrario vigente en la fecha del documento.';
  SSeleccioneCanalAgricola =
    'Seleccione el canal de IVA agrario correspondiente a esta entrega.';
  SCanalAgricolaReciboGuardado =
    'El canal de IVA agrario de un recibo ya guardado no se puede cambiar.';
  SCanalIvaAgrario = 'Canal de IVA agrario';
  SPorcentajeCanalAgricolaInvalido =
    'El porcentaje normal del canal de IVA agrario debe ser mayor que cero ' +
    'y no puede superar el 100 %.';
  SAbrirDocumentoCompra = 'Abrir para editar';
  SAbrirEfectoCompra = 'Abrir efecto';
  SLineasDocumentoCompra = 'Líneas del documento';
  SPagosDelEfecto = 'Pagos del efecto';
  SCaptionAgricultorAlbaran = 'Agricultor';
  SPeriodoFechasLibresLibrosIva =
    'Fechas libres';
  SSinFacturasPeriodoLibrosIva =
    'Sin facturas en el periodo';
  SAvisoSinNifProveedorLibrosIva =
    'Hay %d factura(s) de compra en el libro de IVA soportado sin NIF ' +
    'del proveedor, dato obligatorio del libro registro. Ponga el NIF en ' +
    'la ficha del proveedor y vuelva a grabar cada factura (si está ' +
    'cerrada, ábrala antes). Facturas:';
  SAvisoFacturaCompraSinNifProveedor =
    'La factura se ha grabado sin el NIF del proveedor, que es ' +
    'obligatorio en el libro de IVA soportado.' + sLineBreak +
    'Ponga el NIF en la ficha del proveedor y vuelva a grabar la ' +
    'factura. Si está cerrada, ábrala antes.';
  SErrorKitProveedorRepetido =
    'El kit %s ya existe en este proveedor. Escriba otro código.';
  SErrorTallaKitProveedorRepetida =
    'La talla %s ya está en el kit.';
  SErrorTallaKitProveedorAjena =
    'La talla %0:s no es del sistema de tallas del kit. Sus tallas ' +
    'son: %1:s.';
  SErrorCantidadKitProveedorNegativa =
    'La cantidad de la talla %s no puede ser negativa.';
  SPreguntaBorrarTallaKitProveedor =
    '¿Borrar la talla %s del kit?';
  SErrorRetencionProveedorFueraDeRango =
    'La retención del proveedor debe estar entre 0 y 100 %%. Se ha ' +
    'escrito %s.';
  STicketsSustituidosLibrosIva =
    'Tickets que no figuran en el libro porque los sustituye una ' +
    'factura';
  SPdfFondoProveedor =
    'Incluir el fondo';
  SErrorImporteEfectosCompra =
    'La factura suma %m y los efectos de pago suman %m. ' +
    'La factura sigue abierta. Revise los importes o retire los efectos ' +
    'pendientes en Efectos de pago y vuelva a generarlos tras el cierre.';
  SAvisoLineasBorradasRecalculanVentas =
    'Las líneas borradas cambian el coste y el margen de ventas ya ' +
    'hechas de sus artículos (%d). Se recalculan con el nuevo precio ' +
    'medio, también en días ya revisados.';
  SAdjuntoCompraFormato =
    'Seleccione un PDF o una imagen PNG, JPG, TIFF o BMP.';
  SAdjuntoCompraTamano =
    'El archivo debe tener contenido y un máximo de 10 MB.';
  SAdjuntoCompraGuarda =
    'Guarde el documento antes de adjuntar archivos.';
  SAdjuntoCompraNoExiste =
    'El archivo ya no está disponible en este documento.';
  SAdjuntoCompraBorrado =
    'El documento tiene archivos adjuntos y no se puede borrar.';
  SAdjuntoCompraSinVisor =
    'No se pudo abrir la copia del archivo.';
  STituloBuscarArticulosFacturaCompra =
    'Búsqueda de artículos';
  STituloBuscarSkusFacturaCompra =
    'SKUs del artículo %s';
  STituloBuscarProveedoresFacturaCompra =
    'Búsqueda de proveedores';
  STituloLibroFacturasExpedidas =
    'Libro de facturas expedidas';
  SConsultarLibroFacturasExpedidas =
    'Consultar / Excel';
  SSerieExpedidas =
    'Serie (vacío para todas)';
  SEtiquetaSerieExpedidas =
    'Serie';
  SDescuadresExpedidas =
    'Facturas cuyo importe no coincide con la suma de las bases y ' +
    'cuotas menos las retenciones (%d). Revise los datos de origen.';
  SLineaDescuadreExpedidas =
    '%s   Factura %s €   Libro %s €';
  STituloBuscarArticulosAlbaranCompra = 'Búsqueda de artículos';
  STituloBuscarSkusAlbaranCompra = 'SKUs del artículo %s';
  STituloBuscarEmpresasAlbaranCompra = 'Búsqueda de empresas';
  STituloBuscarProveedoresAlbaranCompra = 'Búsqueda de proveedores';
  SErrorImportarPedidoSesionCompra =
    'No se pudo importar el pedido: %s';
  SAvisoPedidoOriginalConservado =
    'El PDF se ha conservado en Pedido original como guía. ' +
    'Puede introducir las líneas manualmente.';
  SFiltroDocumentoPdfPedidoSesionCompra =
    'Documento PDF (*.pdf)|*.pdf';
  SErrorImportacionOcrSesionConLineas =
    'La importación OCR requiere una sesión sin líneas.';
  SErrorUsuarioSinEmpresaImportacionOcr =
    'El usuario actual no tiene empresa asignada.';
  SErrorUsuarioSinAlmacenImportacionOcr =
    'El usuario actual no tiene almacén asignado.';
  SErrorEmpresaSinSerieSesionesImportacionOcr =
    'La empresa %s no tiene una serie de sesiones configurada.';
  SErrorGuardarSesionAntesImportacionOcr =
    'No se pudo guardar la sesión antes de importar el pedido.';
  SFiltroImagenFotosSesion =
    'Imágenes (*.png;*.jpg;*.jpeg;*.webp;*.avif;*.bmp)|' +
    '*.png;*.jpg;*.jpeg;*.webp;*.avif;*.bmp';
  SErrorImportacionOcrSesionNoBorrador =
    'Solo se puede importar sobre una sesión en borrador.';
  SErrorImportacionOcrProveedorNoSeleccionado =
    'Seleccione el proveedor de la sesión antes de importar.';
  SErrorImportacionOcrDirectorioFotosNoConfigurado =
    'El parámetro appDirFotos no está configurado.';
  SErrorLineaOcrSinModelo = 'La línea OCR %d no tiene modelo.';
  SErrorTallasOcrNoEncontradas =
    'Ningún sistema de hasta %d posiciones contiene las tallas ' +
    'del modelo %s: %s.';
  SErrorReservarLineasImportacionOcr =
    'No se pudo reservar el bloque de líneas de la sesión.';
  SArticuloNoCreadoEncontrado = 'Artículo no creado/encontrado.';
  STituloBuscarProveedoresSesionCompra = 'Búsqueda de proveedores';
  SAvisoCambiarVariacionLinea =
    'Cambiar la variación borra las cantidades y los precios por talla ' +
    'de esta línea. ¿Continuar?';
  SCabeceraSistemaSelectorTallas = 'Sistema';
  SCabeceraDesdeSelectorTallas = 'Desde';
  SCabeceraHastaSelectorTallas = 'Hasta';
  STituloBuscarArticulosDevolucionCompra = 'Búsqueda de artículos';
  STituloBuscarSkusDevolucionCompra = 'SKUs del artículo %s';
  STituloBuscarEmpresasDevolucionCompra = 'Búsqueda de empresas';
  STituloBuscarProveedoresDevolucionCompra = 'Búsqueda de proveedores';
  STituloRegistrarPagoEfectoCompra = 'Efecto %d - pendiente %.2f';
  STituloEditarVencimientoEfectoCompra = 'Editar vencimiento del efecto';
  SCaptionFechaVencimientoEfectoCompra = 'Vencimiento';
  SCaptionReferenciaEfectoCompra = 'Referencia del documento';
  SAvisoReferenciaEfectoCompraLarga =
    'La referencia admite hasta %d caracteres.';
  SCaptionImporteVencimientoEfectoCompra =
    'Importe (la diferencia pasa a otro plazo pendiente)';
  SAvisoDatosVencimientoEfectoCompra =
    'Introduzca una fecha y un importe válidos.';
  SAvisoEfectoCompraNoPendiente =
    'Seleccione un efecto pendiente, sin pagos ni remesa.';
  STituloBuscarArticulosPedidoCompra = 'Búsqueda de artículos';
  STituloBuscarSkusPedidoCompra = 'SKUs del artículo %s';
  STituloBuscarEmpresasPedidoCompra = 'Búsqueda de empresas';
  STituloBuscarProveedoresPedidoCompra = 'Búsqueda de proveedores';
  SErrorSesionCompraDuplicada =
    'La sesión %s-%s ya existe: es de la empresa %s.' + sLineBreak +
    '' + sLineBreak +
    'Elija otra serie para la empresa %s (p.ej. %s-SE-1).';
  SErrorResolverAltaSesion =
    'Grabe o cancele la sesión nueva antes de cambiar de registro.';
  SErrorTransaccionAltaSesion =
    'Se ha perdido la transacción de la sesión nueva. Cancele el alta ' +
    'para volver a empezar.';
  SErrorReprogramarEfectoCompraCambiado =
    'El efecto ya cambió o no está pendiente y sin remesar. Actualice ' +
    'la lista.';
  SErrorReprogramarImporteCompra =
    'El importe debe mantener el signo y tener como máximo dos ' +
    'decimales.';
  SErrorReprogramarCompraSinPlazo =
    'El ajuste necesita otro plazo pendiente de la misma factura que ' +
    'pueda absorber la diferencia.';
  SErrorVencimientoCompraAnterior =
    'El vencimiento no puede ser anterior a la fecha de factura (%s).';
  SErrorNumeroAlbaranCompraExistente =
    'Ya existe el albarán de compra %s/%s.';
  SEtiquetaAlmacenDestinoAlbaranCompra =
    'ALMACÉN DESTINO';
  STituloPreviewAlbaranCompra =
    'ALBARÁN DE COMPRA';
  SEtiquetaAlmacenDestinoAlbaranCompraVertical =
    'ALMACÉN DESTINO';
  STituloPreviewAlbaranCompraVertical =
    'ALBARÁN DE COMPRA';
  SEtiquetaAlmacenSalidaDevolucionCompra =
    'ALMACÉN SALIDA';
  STituloPreviewDevolucionCompra =
    'DEVOLUCIÓN A PROVEEDOR';
  SEtiquetaAlmacenSalidaDevolucionCompraVertical =
    'ALMACÉN SALIDA';
  STituloPreviewDevolucionCompraVertical =
    'DEVOLUCIÓN A PROVEEDOR';
  SEtiquetaAlmacenDestinoFacturaCompra =
    'ALMACÉN DESTINO';
  STituloPreviewFacturaCompra =
    'FACTURA DE COMPRA';
  SEtiquetaAlmacenDestinoFacturaCompraVertical =
    'ALMACÉN DESTINO';
  STituloPreviewFacturaCompraVertical =
    'FACTURA DE COMPRA';
  SEtiquetaEmpresaSesionCompra =
    'EMPRESA';
  STituloPreviewSesionCompra =
    'SESIÓN DE COMPRA';
  SSerieCompraOtraEmpresa =
    'La serie %s es de la empresa %s y la factura es de la empresa %s. ' +
    'Elija en «Serie» una de esta empresa: %s.';
  SSerieCompraEmpresaSinSeries =
    'La serie %s es de la empresa %s, y la empresa %s no tiene ninguna ' +
    'otra para facturas de compra (tipo FP). Se dan de alta en ' +
    'Empresas -> Series.';

implementation

end.
