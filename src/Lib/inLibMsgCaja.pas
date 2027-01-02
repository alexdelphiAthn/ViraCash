{******************************************************************************}
{                                                                              }
{  Módulo:       inLibMsgCaja                                                  }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       29/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Mensajes del subsistema de caja, arqueos y traspasos.                     }
{******************************************************************************}
unit inLibMsgCaja;

interface

function MensajeErrorGuardarTicketCaja(const AMotivo: string): string;

resourcestring
  SFechaHoraArqueoNoValida =
    'Fecha no válida. Use dd/mm/aaaa hh:mm:ss.';
  SErrorImporteMaximoDevolucionCaja =
    'El importe máximo devolvible es %.2f. Se han solicitado %.2f. ' +
    'La operación no se ha registrado.';
  SErrorAnticipoConsumidoCaja =
    'El anticipo ya se descontó en %s. Para devolver las prendas, ' +
    'utilice el ticket de recogida.';
  SConfirmarLineasGratuitasCaja =
    'Hay artículos con cantidad positiva e importe cero. ' +
    '¿Confirma que desea entregarlos gratuitamente?';
  SErrorArqueoRangoNoCalculado =
    'Las fechas han cambiado. Pulse Recalcular y revise el recuento ' +
    'antes de cerrar.';
  SErrorOperacionesArqueoCambiadas =
    'Las operaciones del período han cambiado. Pulse Recalcular y revise ' +
    'el recuento antes de cerrar.';
  SErrorArqueoPendientesAnteriores =
    'Puede consultar este período, pero quedan operaciones anteriores ' +
    'sin cerrar. Amplíe la fecha de inicio y pulse Recalcular antes de cerrar.';
  SCaptionViajeHojaRuta = 'Viaje';
  SCaptionAlbaranHojaRuta = 'Albarán de entrega';
  SErrorSeleccionViajeHojaRuta =
    'Indique la referencia del viaje y marque al menos una carga.';
  SCaptionLoteHojaRuta = 'Lote';
  SCaptionHojaRutaTransito =
    'Hoja de ruta';
  STextoAyudaHojaRuta =
    'Indique el viaje, marque sus cargas y ordénelas con «Subir» y ' +
    '«Bajar». Una hoja de ruta y un albarán por origen y destino.';
  SErrorHojaRutaSinCargas =
    'No hay mercancía pendiente en este almacén de tránsito.';
  SErrorHojaRutaSinTransito =
    'Seleccione un almacén de tránsito para imprimir su hoja de ruta.';
  SCaptionEntregaHojaRuta =
    'Emisor (empresa)';
  SCaptionRecibeHojaRuta =
    'Receptor (empresa)';
  SCaptionRecibidasHojaRuta =
    'Recibidas';
  SCaptionTarasHojaRuta =
    'Taras';
  SCaptionPerdidasHojaRuta =
    'Perdidas';
  SCaptionTotalHojaRuta =
    'Total unidades cargadas';
  STextoFirmaHojaRuta =
    'Firma de quien recibe: __________________________';
  STextoFechaHojaRuta =
    'Fecha de entrega: __________________________';
  SNotaHojaRutaTransito =
    'Documento de transporte, no factura. Al cambiar de empresa, la TA' +
    ' se genera al recepcionar y se factura desde Facturación entre ' +
    'empresas.';
  SNotaCotejoHojaRuta =
    'Coteje por número de carga y SKU. En Recepcionar con incidencias ' +
    'anote las unidades recibidas, deterioradas y perdidas.';
  SErrorCreditoSinAlmacenDeposito =
    'La empresa %s no tiene un depósito activo para la tienda %s. ' +
    'En Archivo > Almacenes, elija el uso Depósito y compruebe que ' +
    'Código Padre sea el de esta tienda o esté vacío para uso común.';
  STituloBusquedaArticulosCaja = 'Búsqueda de Artículos en Caja';
  SEstadoArqueoCerrado = 'CERRADO';
  SEstadoSolicitudCompletadoTotal = 'COMPLETADO TOTAL';
  SEstadoSolicitudCompletadoParcial = 'COMPLETADO PARCIAL';
  SEstadoSolicitudDenegadoTotal = 'DENEGADO TOTAL';
  SEstadoSolicitudAtendidaTotal = 'ATENDIDA TOTAL';
  SEstadoSolicitudAtendidaParcial = 'ATENDIDA PARCIAL';
  SEstadoSolicitudNoAtendida = 'NO ATENDIDA';
  SEstadoSolicitudNoAplica = 'NO APLICA';
  SEstadoSolicitudCancelada = 'CANCELADA';
  SEstadoSolicitudCerrada = 'CERRADA';
  SEstadoSolicitudReposicion = 'REPOSICIÓN';
  SEstadoSolicitudRechazada = 'RECHAZADA';
  SCaptionModoSolicitudPendiente = 'Pendiente';
  SCaptionModoSolicitudAuto = 'Auto';
  SCaptionModoSolicitudAtendida = 'Atendida';
  SCaptionModoSolicitudRechazadaParcial = 'Completado parcial';
  SPreguntaContinuarSolicitud = '¿Desea continuar de todos modos?';
  SPreguntaServirSinStock =
    'El saldo del origen quedará en negativo. ¿Confirma que tiene ' +
    'la mercancía físicamente y quiere servir la solicitud?';
  SCaptionModoSolicitudRechazadaTotal = 'Rechazada Total';
  SConceptoEntradaCambio = 'Entrada de cambio';
  SErrorCargaHistoricoSolicitudesTraspaso =
    'No se ha podido cargar el histórico de solicitudes de traspaso: ' +
    'la lista vacía no significa que no haya solicitudes.' +
    sLineBreak + sLineBreak + '%s';

  SCaptionTodosModosSolicitudTraspaso = 'Todos';
  SEditarFormatosTicket = 'Editar formatos de ticket';
  SPulsarEditarFormatosTicket = 'Pulse ... para editar';
  STituloTarifasCaja = 'Tarifas de caja (IVA incluido)';
  SAvisoTarifaCajaInexistente =
    'La tarifa "%s" no existe o está inactiva. Se aplica "%s".';
  SAvisoTarifaCajaSinIva =
    'La tarifa "%s" no se puede usar en caja porque no incluye IVA. ' +
    'Se mantiene la tarifa "%s".';
  SErrorTarifaCajaNoDisponible =
    'Configure una tarifa de caja activa con IVA incluido.';
  SErrorPrecioTarifaCajaNoDisponible =
    'El artículo "%s" no tiene precio vigente con IVA incluido ' +
    'en la tarifa "%s". Se conserva la tarifa anterior.';
  SAvisoPrecioTarifaDefectoCaja =
    'El artículo "%s" no tiene precio en la tarifa "%s". Se cobra con ' +
    'la tarifa por defecto "%s".';
  SAvisoPreciosTarifaDefectoCaja =
    'Sin precio en la tarifa "%s": %s. Se cobran con la tarifa por ' +
    'defecto "%s".';
  SErrorArticuloCajaSinPrecio =
    'El artículo "%s" no tiene precio vigente con IVA incluido ' +
    'en la tarifa "%s". No se puede añadir a la venta.';
  SErrorParametrosCajaSinContratoEdicion =
    'Los parámetros de caja no ofrecen el contrato de edición.';
  SErrorOperacionCajaNoEncontrada =
    'No se ha encontrado la operación en la caja especificada.';
  SErrorCuentaClienteCajaCambiada =
    'La cuenta del cliente ha cambiado. Vuelva a cargarla con F2.';
  SErrorApartadoVariosCambiado =
    'El apartado de Varios ha cambiado o ya se ha recogido. ' +
    'Pulse «Cancelar» y después Esc para cancelar la operación en curso. ' +
    'Confirme el cierre y abra una venta nueva. Pulse F4 (Buscar ticket) ' +
    'e introduzca la serie y el número del ticket.';
  STituloOperacionesCajaStock = 'Operaciones de caja';
  SErrorConexionOperacionesCajaSkuNoDisponible =
    'No hay una conexión disponible para la consulta.';
  SErrorCodigoFormaPagoCajaObligatorio =
    'El Código de la Forma de Pago es obligatorio';
  SErrorDescripcionFormaPagoCajaObligatoria =
    'La Descripción de la Forma de Pago es obligatoria';
  SErrorAtajoFormaPagoCajaNoValido =
    'Seleccione una tecla disponible o deje el atajo vacío.';
  SErrorAtajoFormaPagoCajaDuplicado =
    'La tecla %s ya está asignada a la forma de pago «%s».';
  SErrorAtajoValeCajaNoPermitido =
    'Los vales se introducen mediante Buscar vale (F6). Deje vacío el atajo.';
  SErrorParametrosAplicacionCajaNoConfigurados =
    'No se han configurado los parámetros de aplicación.';
  SErrorParametrosModuloCajaNoConfigurados =
    'No se han configurado los parámetros del módulo de caja.';
  SErrorContextoSesionCajaNoConfigurado =
    'No se ha configurado el contexto de sesión del módulo de caja.';
  SErrorOperacionCajaSinLineas =
    'No se puede grabar una operación sin líneas.';
  SErrorCambioIvaSoloArticuloInmaterial =
    'Seleccione una línea de artículo inmaterial para cambiar su IVA.';
  SErrorRazonSocialClienteFacturaCajaObligatoria =
    'La factura normal necesita la razón social del cliente.';
  SErrorDocumentoFiscalClienteCajaNoValido =
    'El NIF/CIF/NIE del cliente no es válido: ';
  SErrorDocumentoFiscalEmpresaCajaNoValido =
    'El NIF/CIF/NIE de la empresa no es válido: ';
  SErrorCuadreCobroParcialCaja =
    'No se pudo cuadrar tras cobro parcial.';
  SErrorFacturaRectificativaCajaSinOriginal =
    'La rectificativa no tiene factura original asociada.';
  SErrorGuardarTicketCaja =
    'No se ha podido grabar la venta: %s.' + sLineBreak +
    'La operación no se ha registrado. No se ha cobrado nada.';
  SAvisoSerieOcupadaCaja =
    'La serie %s está ocupada por otro puesto. Espere unos ' +
    'segundos y pulse Reintentar.';
  SErrorConfirmacionVentaCaja =
    'No se ha podido confirmar el resultado de la venta.' + sLineBreak +
    'Compruebe el histórico antes de volver a cobrarla.';
  SConfirmarNuevoCobroCaja =
    'Esta venta podría estar ya cobrada.' + sLineBreak +
    'Compruebe el histórico para evitar un cobro duplicado.' + sLineBreak +
    '¿Ha comprobado que la venta no figura y desea volver a cobrarla?';
  SErrorCuadrarFacturaCaja =
    'Error al cuadrar la factura: %s';
  SAvisoImpresionTrasGrabarCaja =
    'La operación %s se ha grabado correctamente, pero algo falló ' +
    'después de grabarla:' + sLineBreak + '%s' + sLineBreak +
    'No vuelva a cobrarla: puede reimprimirla desde el histórico de ' +
    'operaciones de caja.';
  SAvisoImpresionDepositoCaja =
    'No se pudo imprimir el resguardo del depósito: %s';
  SAvisoImpresionTicketCaja =
    'No se pudo imprimir el ticket: %s';
  SAvisoLimpiezaLineasCaja =
    'No se pudieron quitar de la pantalla las líneas sin importe: %s';
  SAvisoPdfTicketCaja =
    'No se pudo guardar el PDF del ticket: %s';
  SErrorAmbitoCanjeValeNoValido =
    'El ámbito de canje de vales debe ser TODOS, ALMACEN, CAJA o GRUPO.';
  SErrorUbicacionCanjeValeNoConfigurada =
    'Configure la ubicación de la caja antes de restringir el canje de vales.';
  SCanjeValeMismoAlmacen =
    'su mismo almacén';
  SCanjeValeMismaCaja =
    'su misma caja';
  SErrorValeFueraAmbitoCaja =
    'El vale %s fue emitido en %s/%s/%s. Esta caja solo admite vales de %s.';
  SErrorValeCanjeNoDisponible =
    'El vale %s no está disponible: ya fue canjeado, está caducado o anulado.';
  SAvisoValeYaCanjeado = 'El vale %s ya se canjeó.';
  SAvisoValeAnulado = 'El vale %s está anulado.';
  SAvisoValeCaducado = 'El vale %s ha caducado.';
  SDetalleFechaCanjeVale = 'Fecha de canje: %s';
  SDetalleTiendaCanjeVale = 'Tienda: %s';
  SDetalleOperacionCanjeVale = 'Operación: %s';
  SAvisoBusquedaValesSinCoincidencias =
    'No se encontraron vales disponibles con los datos indicados.';
  SConfirmarDevolucionConValePromocionalCanjeado =
    'La devolución puede afectar a estos vales promocionales ya canjeados:' +
    sLineBreak + '%s' + sLineBreak + sLineBreak +
    'Revise las condiciones de la promoción. Puede volver para solicitar ' +
    'la devolución del artículo bonificado.' + sLineBreak + sLineBreak +
    '¿Continuar con el reembolso?';
  SErrorRedimirValeCaja =
    'No se pudo redimir el vale "%s". Filas afectadas: %d. Posibles causas: ' +
    'el vale no existe, ya fue redimido, está caducado o anulado.';
  SErrorContextoSesionTraspasoNoConfigurado =
    'No se ha configurado el contexto de sesión del módulo de traspasos.';
  SErrorSkuTraspasoIncompleto =
    'El artículo "%s" no tiene el SKU completo (elija color/talla). SKU: "%s"';
  SErrorSkuTraspasoNoDisponible =
    'El SKU "%s" del artículo "%s" no existe o está inactivo. Revise el ' +
    'catálogo o, si procede de una solicitud, deniegue la línea.';
  SErrorArticuloSkuTraspasoNoCoincide =
    'La línea del artículo "%s" no corresponde al SKU "%s" (artículo real ' +
    '"%s"). Borre la línea y vuelva a introducirlo.';
  SInfoFechaStockTraspaso = 'Disponibilidad a fecha de caja: %s';
  SErrorStockTraspasoInsuficiente =
    'No hay stock suficiente en el almacén origen (%s):' + sLineBreak + '%s';
  SErrorLineasTraspasoNoDisponibles =
    'No hay líneas que traspasar.';
  SErrorAlmacenDestinoTraspasoNoSeleccionado =
    'Seleccione el almacén destino.';
  SErrorAlmacenesTraspasoCoincidentes =
    'Origen y destino no pueden ser el mismo almacén.';
  SErrorAlmacenOrigenReposicionNoSeleccionado =
    'Seleccione el almacén origen de la reposición.';
  SErrorRangoVentasReposicionNoValido =
    'El intervalo de ventas debe tener fecha y hora válidas y el inicio ' +
    'debe ser anterior al final.';
  SErrorVentasReposicionNoCargadas =
    'Carga primero las ventas de la reposición.';
  SErrorLineasSolicitudTraspasoNoDisponibles =
    'No hay líneas que solicitar.';
  SErrorAlmacenOrigenSolicitudNoSeleccionado =
    'Seleccione el almacén al que solicita.';
  SErrorSolicitudTraspasoMismoAlmacen =
    'No puede solicitarse a sí mismo.';
  SErrorFacturaAbonarNoVigente =
    'No hay una factura vigente inequívoca para abonar esta venta. ' +
    'Compruebe la factura que sustituyó al ticket y su estado.';
  SErrorDevolucionDocumentoSustituido =
    'Esta venta tiene una factura que la sustituye. Vuelva a cargar la ' +
    'devolución para abonar la factura vigente.';
  SErrorSolicitudTraspasoNoCargada =
    'No hay solicitud cargada que denegar.';
  SErrorLineaSolicitudTraspasoNoActualizada =
    'No se ha podido actualizar la línea "%s" de la solicitud %s/%s.';
  SErrorImpresoraTicketsCajaNoConfigurada =
    'No se ha abierto el cajón: esta caja no tiene impresora de tickets. ' +
    'Se elige en Parámetros de Caja, en «Nombre impresora de tickets».';
  SErrorContextoImpresoraCajaNoProporcionado =
    'No se ha proporcionado el contexto para la impresora de caja.';
  SErrorReferenciaPagoCajaNoIndicada =
    'Debe introducir la referencia del pago.';
  SErrorFactorCambioCajaNoValido =
    'El factor de cambio debe ser mayor que cero.';
  SErrorHashBlockchainCajaNoIndicado =
    'Debe introducir el hash de la transacción blockchain.';
  SErrorValeCajaNoSeleccionado =
    'No hay ningún vale seleccionado.';
  SErrorPinValeCajaNoIndicado =
    'Introduzca el PIN de seguridad del vale para poder canjearlo.';
  SErrorPinValeCajaIncorrecto =
    'El PIN de seguridad no es correcto.' + sLineBreak +
    'Verifique el código que aparece en el vale físico.';
  SErrorProveedorParametrosCajaNoConfigurado =
    'No se ha configurado el proveedor de edición de parámetros.';
  SErrorParametrosCajaEditablesNoConfigurados =
    'No se han configurado los parámetros de caja editables.';
  SInfoLayoutCajaGuardado =
    'Layout guardado.';
  SInfoParametrosCajaGuardados =
    'Se han guardado %d parámetros para %s.';
  SInfoParametrosCajaSinCambios =
    'No se han detectado cambios para guardar.';
  SPreguntaSalirParametrosCajaSinGuardar =
    '¿Está seguro de que desea salir sin guardar?';
  SInfoUsuariosParametrosCajaNoEncontrados =
    'No hay usuarios con parámetros guardados para este formulario.';
  STituloCambiarUsuarioParametrosCaja =
    'Cambiar usuario';
  SSolicitudCambiarUsuarioParametrosCaja =
    'Usuarios disponibles:' + sLineBreak + '%s' + sLineBreak + sLineBreak +
    'Introduce el nombre de usuario:';
  SErrorUsuarioParametrosCajaNoEncontrado =
    'Usuario no encontrado: %s';
  SInfoPrecargaCajaGuardada =
    'Precarga guardada.';
  SErrorAsignarUbicacionCaja =
    'Error al asignar Empresa Almacén Caja';
  STituloHoraCaja =
    'Hora de caja';
  SSolicitudHoraCaja =
    'Hora (HH:MM)';
  SErrorHoraCajaNoValida =
    'Hora no válida. Use HH:MM.';
  SErrorUbicacionCajaBuscarOperacionesNoAsignada =
    'No hay empresa/almacén/caja asignados. Seleccione una caja antes de ' +
    'buscar operaciones.';
  SErrorUbicacionCajaArqueoNoAsignada =
    'No hay empresa/almacén/caja asignados. Seleccione una caja antes de ' +
    'hacer arqueo.';
  SErrorUbicacionCajaTraspasoNoAsignada =
    'No hay empresa/almacén/caja asignados. Seleccione una caja antes de ' +
    'hacer traspasos.';
  SErrorRectificacionCajaNoAdmiteBorrador =
    'Cierre esta rectificación con un ticket rectificativo.';
  SErrorTotalCajaNoAdmiteBorrador =
    'No se puede emitir una factura con una devolución o con total cero.';
  SErrorClienteBorradorCajaNoAsignado =
    'Asigne un cliente a la operación para emitir la factura.';
  SErrorNifClienteBorradorCajaNoIndicado =
    'Complete el NIF en la ficha del cliente para emitir la factura.';
  // FZ-ISSUE-369
  SAvisoTotalCobroCambiaTipoFactura =
    'El total a cobrar pasa de %s a %s: la factura completa lleva el ' +
    'recargo de equivalencia o la retención del cliente y el ticket no.' +
    sLineBreak + 'Revise el cobro y vuelva a pulsar el botón.';
  SErrorFechaSerieEmisionCajaNoValida =
    'No se puede emitir en la serie "%s".' + sLineBreak +
    'El último ticket de esa serie tiene fecha %s, posterior a la fecha ' +
    '%s.' + sLineBreak + 'Elija otra serie para emitir con esta fecha.';
  SPreguntaCambiarSerieFechaVenta =
    '¿Desea cambiar la serie de la venta para conservar esta fecha?';
  STituloCambiarSerieFechaVenta = 'Cambiar serie de la venta';
  SAvisoHuecosNumeracionSerieCaja =
    'La serie "%s" tiene huecos en la numeración: faltan %d números entre ' +
    'el %d y el %d.' + sLineBreak +
    'Recuerde que la numeración debe ser correlativa según la ley.';
  SErrorNumeroBorradorCajaNoValido =
    'El número de borrador indicado no es válido.';
  SErrorNumeroBorradorCajaExistente =
    'El número %d ya existe en la serie "%s".';
  SErrorNumeroBorradorCajaNoEsHueco =
    'El número %d no es un hueco de la serie "%s": los huecos están entre ' +
    'el %d y el %d.';
  STituloEnviarDocumentacionCaja =
    'Enviar documentación';
  SSolicitudCorreoDocumentacionCaja =
    'Correo electrónico:';
  SErrorCorreoDocumentacionCajaNoIndicado =
    'Indique una dirección de correo electrónico.';
  SErrorCreditoBloqueadoCaja =
    'La configuración de caja no permite vender a crédito a este usuario.';
  SPrioridadLimitesCaja =
    'Los límites del grupo prevalecen sobre los valores propios.';
  SErrorCreditoClienteCajaNoPermitido =
    'Operación denegada: Este cliente no tiene crédito permitido.';
  SErrorImporteCreditoCajaNoPendiente =
    'No hay importe pendiente para pasar a crédito.';
  SErrorEtiquetaEnCobro =
    'El importe parece un código de etiqueta. Revise el pago. Para ' +
    'añadir un artículo, vuelva a la venta y léalo de nuevo.';
  SErrorExcesoPagoSinCambio =
    'Las formas de pago que no devuelven cambio superan el total en %m.' +
    sLineBreak + 'Reduzca su importe: el exceso no se devuelve ni se ' +
    'convierte en vale.';
  SErrorEntregaSuperaTotalCreditoCaja =
    'El importe entregado (%m) supera el total (%m). ' +
    'Corrija el importe o cierre con un cobro normal.';
  SErrorAbonoSuperaPendienteDepositoCaja =
    'El abono (%m) supera el pendiente del depósito (%m). ' +
    'Corrija el importe antes de dejarlo a cuenta.';
  SErrorTotalCajaNoAdmiteCredito =
    'No se puede dejar importe a cuenta en una devolución o con total cero.';
  SErrorImporteNegativoEnVenta =
    'Los importes negativos solo se admiten en devoluciones. ' +
    'Corrija el importe de la forma de pago.';
  SPreguntaDevolucionFinanciada =
    'Se aplican %m de la devolución a la compra y quedan %m financiados. ' +
    '¿Continuar?';
  SPreguntaDevolucionFinanciadaConDescuento =
    'La devolución se aplica a la compra con el descuento de la operación ' +
    'y quedan %m financiados. ¿Continuar?';
  SAvisoLimiteOperacionesCaja =
    'La selección cargaría %s registros, demasiados para mostrarlos de una ' +
    'vez.' + sLineBreak +
    'Acote los filtros (años / almacenes) y vuelva a intentarlo.';
  SErrorOperacionCajaExportarNoSeleccionada =
    'No hay ninguna operación seleccionada para exportar.';
  SErrorSkuVentaCajaNoExiste =
    'La variante "%s" no existe. Revise las opciones del artículo.';
  SErrorSkuVentaCajaNoActivo =
    'El SKU "%s" no está activo. No se puede vender.';
  SPreguntaAceptarLecturaSinStockCaja =
    '¿Desea añadir este artículo a la venta?';
  SErrorArticuloVentaCajaSinStock =
    'Artículo sin stock. Compruebe stock en almacén.';
  SErrorVendedorCajaNoAsignado =
    'Da de alta el vendedor antes de leer artículos.';
  SErrorCodigoBarrasVentaCajaNoEncontrado =
    'Código de barras no encontrado: %s';
  SErrorArticuloCajaRequiereVariacion =
    'El artículo %s tiene tallas o colores: búsquelo con Buscar (F3) ' +
    'o lea el código de barras de la prenda.';
  SPreguntaBorrarLineaCaja =
    '¿Borrar la línea de %s de esta venta?';
  SUbicacionVentaCaja = ' · Empresa %s · Tienda %s';
  SErrorLineaDepositoCajaNoCancelable =
    'No se puede cancelar o eliminar una línea vinculada a un depósito.';
  SErrorArticuloVentaCajaNoEncontrado =
    'Artículo no encontrado';
  SPreguntaCancelarVentaCaja =
    'Hay líneas en la venta actual.' + sLineBreak +
    '¿Desea CANCELAR LA VENTA y salir?';
  SErrorLineaDepositoCajaNoEliminable =
    'No se puede eliminar una línea vinculada a un depósito.' + sLineBreak +
    'Cambie la cantidad a negativo si necesita revertirla.';
  SPreguntaBorrarVentaCaja =
    'Hay una venta en curso.' + sLineBreak +
    '¿Desea BORRAR LA VENTA y salir?';
  SInfoValeCajaEntregar =
    'Entregue el vale al cliente: %s';
  SErrorCorreoOperacionCajaNoEnviado =
    'La operación se ha guardado correctamente, pero no se ha podido enviar ' +
    'el correo.' + sLineBreak + '%s';
  SErrorTipoRectificativaCajaNoIndicado =
    'Debe indicar el tipo de rectificativa.';
  SErrorBorradorRectificarCajaNoEncontrado =
    'No se encontró el borrador %s\%s a rectificar.';
  SErrorClienteDepositosCajaNoSeleccionado =
    'Debe seleccionar un cliente para cargar sus depósitos.';
  SErrorValoresAtributoCajaNoDefinidos =
    'No hay valores definidos para este atributo.';
  SPreguntaEliminarOperacionCajaPendiente =
    'La Operación %d tiene artículos pendientes.' + sLineBreak +
    '¿Desea ELIMINARLA y cerrar?';
  SErrorArticuloCajaInactivo =
    'El artículo %s está inactivo y no se puede añadir a la venta.';
  SErrorArticuloCajaNoEncontradoDescatalogado =
    'ARTÍCULO NO ENCONTRADO O DESCATALOGADO';
  SErrorCantidadArticuloDepositoCajaNoValida =
    'En artículos de depósito solo está permitido cambiar el signo de la ' +
    'cantidad.';
  SErrorPorcentajeDtoCajaFueraDeRango =
    'El porcentaje de descuento debe estar entre 0 y 100.';
  SErrorClienteCajaInactivo =
    'El cliente está inactivo y no se puede asignar a la venta.';
  SErrorCodigoClienteCajaNoExiste =
    'El código de cliente no existe.';
  SErrorEmpleadoCajaNoEncontrado =
    'No se encontró ningún empleado válido.';
  SErrorEmpleadoVentaCajaNoIndicado =
    'Indique el empleado que atiende la venta antes de cobrar.';
  SErrorUsuarioNoVigenteCaja =
    'Su usuario está desactivado o no tiene grupo, y no puede vender ni ' +
    'cobrar.' + sLineBreak + 'Avise a un administrador.';
  SReaperturasCaja = 'Últimas reaperturas de esta caja:';
  SLineaReaperturaCaja =
    '%s    %s    Arqueo %s    Diferencia %s    Motivo: %s';
  SErrorSolicitudesTraspasoPendientesNoEncontradas =
    'No hay solicitudes pendientes de atender.';
  SErrorCargarSolicitudTraspaso =
    'No se pudo cargar la solicitud.';
  SErrorSolicitudTraspasoCerrarNoCargada =
    'Trae primero una solicitud (F7) para cerrarla.';
  SPreguntaCerrarSolicitudTraspaso =
    '¿Cerrar la solicitud dejando las líneas sin servir como no atendidas?';
  // FZ-ISSUE-786: cambiar de pestaña en Traspasos con líneas sin grabar.
  SPreguntaDescartarLineasTraspaso =
    'Hay líneas sin grabar que se perderán. ¿Cambiar de pestaña?';
  SInfoSolicitudTraspasoCerrada =
    'Solicitud cerrada.';
  SErrorDenegarSolicitudTraspasoModoNoValido =
    'Denegar solo aplica al atender una solicitud.';
  SErrorSolicitudTraspasoDenegarNoCargada =
    'Trae primero una solicitud (F7) para denegarla.';
  STituloDenegarSolicitudTraspaso =
    'Denegar petición';
  SSolicitudMotivoRechazoTraspaso =
    'Motivo del rechazo (lo verá quien la pidió):';
  SErrorMotivoDenegacionTraspasoNoIndicado =
    'Debes indicar un motivo para denegar.';
  SInfoPeticionTraspasoDenegada =
    'Petición denegada (DENEGADO TOTAL).';
  SInfoSolicitudTraspasoEnviada =
    'Solicitud %s/%s enviada.';
  SErrorEmpleadoTraspasoNoIndicado =
    'Indique el empleado responsable del traspaso.';
  SErrorEmpleadoTraspasoNoEncontrado =
    'Empleado no encontrado: %s';
  SErrorSolicitudTraspasoAtenderNoCargada =
    'Carga primero una solicitud (botón Cargar solicitud).';
  SErrorMotivoLineasTraspasoNoIndicado =
    'Indique el motivo en las líneas que no sirve enteras (a 0 o por ' +
    'debajo de lo pedido).';
  SInfoSolicitudTraspasoAtendida =
    'Solicitud atendida. Traspaso %s grabado.';
  SPreguntaDenegarPeticionTraspasoCompleta =
    'No has marcado nada para servir. ¿Denegar toda la petición?';
  SPropuestaTraspasoConfirmada =
    'Propuesta %d confirmada. Traspaso %s grabado correctamente.';
  SPreguntaTraspasoEntreEmpresas =
    'Traspaso entre empresas' + #13#10 +
    'Origen %s · Empresa %s' + #13#10 +
    'Destino %s · Empresa %s' + #13#10 +
    'El traspaso no genera factura. ¿Continuar?';
  SInfoTraspasoGrabado =
    'Traspaso %s grabado correctamente.';
  // FZ-ISSUE-215: traspasos con almacén de tránsito en dos pasos.
  SErrorDestinoFinalTransitoNoValido =
    'El destino final de la carga no puede ser el almacén de tránsito ' +
    'ni el de origen.';
  SErrorCargaTransitoNoPendiente =
    'La carga ya no está pendiente de recibir en este almacén: otra caja ' +
    'la ha recibido o se ha anulado.';
  SConceptoRecepcionTransito =
    'Recepción de %s (carga %s)';
  SCaptionRecepcionarTransito =
    'Recepcionar (%d)';
  STituloCargasTransitoPendientes =
    'Cargas en tránsito pendientes de recibir en %s';
  SInfoCargasTransitoRecibidas =
    'Cargas recibidas: %d. Operaciones: %s.';
  SErrorDestinoFinalTransitoNoElegido =
    'Elija el almacén que recibirá la carga.';
  SInfoCargaTransitoGrabada =
    'Carga %s grabada: queda en %s pendiente de recibir en %s.';
  SCaptionUsarAlmacenTransito =
    'Usar almacén de tránsito';
  SHintUsarAlmacenTransito =
    'La mercancía viaja en una furgoneta o agencia hasta el almacén ' +
    'destino. Elija en el desplegable el almacén de tránsito.';
  SErrorAlmacenTransitoNoSeleccionado =
    'Elija el almacén de tránsito en el que viaja la carga o desmarque ' +
    '«Usar almacén de tránsito».';
  SCaptionRecibirCargasTransito =
    'Recibir';
  SCaptionColFechaCargaTransito =
    'Fecha de carga';
  SCaptionColOrigenCargaTransito =
    'Origen';
  SCaptionColTransitoCargaTransito =
    'Tránsito';
  SCaptionColNombreCargaTransito =
    'Nombre';
  SCaptionColDocumentoCargaTransito =
    'Documento';
  SCaptionColUnidadesCargaTransito =
    'Unidades';
  // FZ-ISSUE-256 y 257: cargas en tránsito con problemas (recepción con
  // unidades deterioradas o perdidas y desbloqueo desde el origen).
  SErrorCargaTransitoNoDesbloqueable =
    'La carga ya no está pendiente o no salió de este almacén: no se ' +
    'puede desbloquear.';
  SErrorMotivoDesbloqueoTransitoVacio =
    'Indique el motivo del desbloqueo de la carga.';
  SErrorNuevoDestinoTransitoNoValido =
    'El nuevo destino debe ser un almacén activo de uso estándar, ' +
    'distinto del origen, del tránsito y del destino actual.';
  SErrorRepartoTransitoLineasAjenas =
    'El reparto de la recepción incluye artículos que no son de la carga.';
  SErrorRepartoTransitoNoCuadra =
    '%s: se cargaron %s y entre recibidas, deterioradas y perdidas ' +
    'suman %s.';
  SErrorAlmacenTarasTransitoNoIndicado =
    'Hay unidades deterioradas: elija el almacén de taras que las recibe.';
  SErrorAlmacenTarasTransitoNoValido =
    'El almacén %s no es un almacén de taras activo de esta empresa.';
  SErrorDesbloqueoTransitoSinPermiso =
    'No tiene permiso para desbloquear cargas en tránsito.';
  SConceptoDeterioroTransito =
    'Deterioro en transporte de %s a %s (carga %s)';
  SConceptoPerdidaTransito =
    'Pérdida en transporte de %s (carga %s)';
  SConceptoDevolucionTransito =
    'Devolución de %s (carga %s)';
  SCaptionRecibirConIncidenciasTransito =
    'Con incidencias';
  STituloRepartoCargaTransito =
    'Recepción con incidencias: carga %s de %s';
  SCaptionMostrarIncidenciasReparto =
    'Mostrar incidencias';
  SEtiquetaAlmacenTarasTransito =
    'Almacén de taras para lo deteriorado:';
  SInfoSinAlmacenTarasTransito =
    'Esta empresa no tiene ningún almacén de taras activo: no se pueden ' +
    'recibir unidades deterioradas.';
  SCaptionColSkuRepartoTransito =
    'Artículo';
  SCaptionColDescripcionRepartoTransito =
    'Descripción';
  SCaptionColCargadaRepartoTransito =
    'Cargadas';
  SCaptionColRecibidaRepartoTransito =
    'Recibidas';
  SCaptionColDeterioradaRepartoTransito =
    'Deterioradas';
  SCaptionColPerdidaRepartoTransito =
    'Perdidas';
  SCaptionColMotivoRepartoTransito =
    'Motivo / observaciones';
  SPreguntaConfirmarIncidenciasTransito =
    'Se van a anotar %s unidades deterioradas y %s perdidas. ¿Continuar?';
  SInfoCargaTransitoRecibidaIncidencias =
    'Carga %s recibida. Operaciones: %s.';
  SCaptionCargasEnviadasTransito =
    'Enviadas (%d)';
  STituloCargasEnviadasTransito =
    'Cargas en tránsito enviadas desde %s';
  SInfoSinCargasEnviadasTransito =
    'No hay cargas en tránsito enviadas desde este almacén.';
  SCaptionDevolverCargaTransito =
    'Devolver al origen';
  SCaptionCambiarDestinoCargaTransito =
    'Cambiar destino';
  SCaptionPerderCargaTransito =
    'Dar por perdida';
  SCaptionColDestinoCargaTransito =
    'Destino';
  SCaptionColDiasCargaTransito =
    'Días';
  STituloMotivoDesbloqueoTransito =
    'Desbloquear la carga %s';
  SPreguntaMotivoDevolverTransito =
    'Motivo de la devolución al origen:';
  SPreguntaMotivoPerderTransito =
    'Motivo por el que se da por perdida:';
  SPreguntaMotivoCambiarDestinoTransito =
    'Motivo del cambio de destino:';
  SPreguntaConfirmarDevolverTransito =
    'La carga %s vuelve de %s a %s. ¿Continuar?';
  SPreguntaConfirmarPerderTransito =
    'La carga %s (%s unidades) se dará por perdida: sale de %s y no ' +
    'entra en ningún almacén. ¿Continuar?';
  SInfoCargaTransitoDevuelta =
    'Carga devuelta al origen. Operación %s.';
  SInfoCargaTransitoPerdida =
    'Carga dada por perdida. Operación %s.';
  SInfoCargaTransitoAnulada =
    'La carga no tenía mercancía en el tránsito: queda anulada.';
  SInfoCargaTransitoDestinoCambiado =
    'La carga %s queda pendiente de recibir en %s.';
  STituloNuevoDestinoTransito =
    'Nuevo destino de la carga';
  SEtiquetaNuevoDestinoTransito =
    'La carga %s iba a %s. Almacén que la recibirá:';
  SCaptionIncidenciasTransito =
    'Incidencias';
  STituloIncidenciasTransito =
    'Pérdidas y deterioros en transporte de %s';
  SInfoSinIncidenciasTransito =
    'No hay pérdidas ni deterioros en transporte anotados para este ' +
    'almacén.';
  SCaptionExcelIncidenciasTransito =
    'Excel';
  SCaptionReclamacionIncidenciaTransito =
    'Reclamación';
  STituloReclamacionIncidenciaTransito =
    'Reclamación al transportista';
  SPreguntaReclamacionIncidenciaTransito =
    'Referencia de la reclamación:';
  SNombreArchivoIncidenciasTransito =
    'Incidencias_transporte_%s';
  SCaptionColFechaIncidenciaTransito =
    'Fecha';
  SCaptionColTipoIncidenciaTransito =
    'Tipo';
  SCaptionColCargaIncidenciaTransito =
    'Carga';
  SCaptionColCosteIncidenciaTransito =
    'Coste';
  SCaptionColImporteIncidenciaTransito =
    'Importe';
  SCaptionColTarasIncidenciaTransito =
    'Taras';
  SCaptionColUsuarioIncidenciaTransito =
    'Usuario';
  STituloCargasTransito =
    'Cargas en tránsito';
  SCaptionFiltroTransito =
    'Tránsito:';
  SCaptionFiltroOrigen =
    'Origen:';
  SCaptionFiltroDestino =
    'Destino:';
  SCaptionFiltroEstadoCarga =
    'Estado:';
  SCaptionTodosAlmacenesFiltro =
    '(todos)';
  SCaptionRefrescarCargasTransito =
    'Refrescar';
  STextoAyudaCargasTransito =
    'Las cargas se reciben y se desbloquean desde la caja: ' +
    '«Recepcionar (n)» en el destino y «Enviadas (n)» en el origen.';
  SCaptionEstadoCargasPendientes =
    'Pendientes';
  SCaptionEstadoCargasTodas =
    'Todas';
  SCaptionEstadoCargasRecibidas =
    'Recibidas';
  SCaptionEstadoCargasConIncidencias =
    'Recibidas con incidencias';
  SCaptionEstadoCargasDevueltas =
    'Devueltas al origen';
  SCaptionEstadoCargasPerdidas =
    'Perdidas';
  SCaptionEstadoCargasAnuladas =
    'Anuladas';
  SCaptionIncidenciasTransporte =
    'Pérdidas y deterioros en transporte';
  SCaptionColNumeroCargaTransito =
    'Nº';
  SCaptionColEstadoCargaTransito =
    'Estado';
  SCaptionColOperacionCargaTransito =
    'Operación';
  SCaptionColCierreCargaTransito =
    'Documento de cierre';
  SCaptionColFechaCierreCargaTransito =
    'Fecha de cierre';
  SCaptionColCajaCierreCargaTransito =
    'Caja';
  SCaptionColDesbloqueoCargaTransito =
    'Desbloqueo';
  SCaptionColMotivoDesbloqueoCargaTransito =
    'Motivo del desbloqueo';
  SCaptionColUsuarioDesbloqueoCargaTransito =
    'Usuario del desbloqueo';
  SCaptionColDestinoInicialCargaTransito =
    'Destino inicial';
  SCaptionColIncidenciasCargaTransito =
    'Incidencias';
  SCaptionColEmpresaCargaTransito =
    'Empresa';
  SCaptionColEstadoReclamacionIncidencia =
    'Estado reclamación';
  SCaptionColReclamadoIncidenciaTransito =
    'Reclamado';
  SCaptionColIndemnizadoIncidenciaTransito =
    'Indemnizado';
  SCaptionFiltroReferenciaReclamacion =
    'Referencia:';
  SEtiquetaEstadoReclamacionTransito =
    'Estado de la reclamación:';
  SEtiquetaImporteReclamadoTransito =
    'Importe reclamado:';
  SEtiquetaImporteIndemnizadoTransito =
    'Importe indemnizado (vacío si aún no se sabe):';
  SInfoAlcanceReclamacionTransito =
    'Se anota en %d incidencias. Los importes son el total de la ' +
    'reclamación y se reparten según el coste de cada una.';
  SPreguntaReclamacionCargaCompleta =
    'La carga %s tiene %d incidencias. ' + sLineBreak +
    '¿Anotar la reclamación en todas?';
  SEstadoReclamacionPendiente =
    'Pendiente';
  SEstadoReclamacionEnviada =
    'Enviada';
  SEstadoReclamacionAceptada =
    'Aceptada';
  SEstadoReclamacionCobrada =
    'Cobrada';
  SEstadoReclamacionRechazada =
    'Rechazada';
  SErrorEstadoReclamacionTransito =
    'Elija el estado de la reclamación.';
  SErrorImporteReclamacionTransito =
    'Los importes de la reclamación no pueden ser negativos.';
  SInfoVentasReposicionNoEncontradas =
    'No hay ventas en el intervalo indicado.';
  SInfoReposicionAutoEmitida =
    'Reposición automática %s/%s emitida.';
  // FZ-ISSUE-2081: sin «Emitir las reposiciones como solicitudes» el
  // documento es informativo y el almacén origen no lo ve para atender.
  SInfoReposicionAutoInformativa =
    'Reposición automática %s/%s registrada.' + sLineBreak +
    'Es un documento informativo: el almacén %s no la recibe como ' +
    'solicitud y no enviará la mercancía por ella.' + sLineBreak +
    'Para pedirla, envíe una solicitud de traspaso o active en ' +
    'Parámetros de Caja «Emitir las reposiciones como solicitudes».';
  SErrorEmpleadoGastoCajaNoIndicado =
    'Introduzca el empleado que realiza la operación.';
  SErrorImporteGastoCajaNoValido =
    'Introduzca un importe mayor que cero.';
  STituloAvisoCaja =
    'Aviso';
  SErrorArqueoCajaNoSeleccionado =
    'Seleccione un arqueo del listado.';
  SErrorPermisoResumenArqueoCaja =
    'No tiene permiso para consultar el resumen del arqueo.';
  SAvisoArqueoCajaSoloCambioHora =
    'No tiene permiso para cambiar el día del arqueo. Puede cambiar ' +
    'la hora, dentro del %s.';
  SAvisoArqueoCajaOperacionesSinCerrar =
    'Hay %d operaciones anteriores sin cerrar en esta caja. ' +
    'El arqueo comienza el %s para incluirlas.';
  SInfoOperacionesFacturadasArqueoCajaNoEncontradas =
    'No hay operaciones facturadas en el rango seleccionado.';
  STituloTiraCaja =
    'Tira de Caja';
  SErrorVendedorArqueoCajaNoIndicado =
    'Debe indicar el número de empleado de caja del vendedor que realiza el ' +
    'cierre.';
  STituloVendedorArqueoCajaObligatorio =
    'Vendedor obligatorio';
  SErrorVendedorArqueoCajaNoValido =
    'El número de empleado indicado no existe o no está activo.';
  STituloVendedorArqueoCajaNoValido =
    'Vendedor no válido';
  SErrorArqueoCajaDuplicado =
    'Ya existe un cierre que solapa este rango y caja. No se permite doble ' +
    'cierre.';
  STituloArqueoCajaDuplicado =
    'Arqueo duplicado';
  SErrorTurnoArqueoOcupado =
    'Hay otro arqueo en curso. Vuelva a intentar el cierre.';
  SAvisoVentasPendientesAlCambiarUsuario =
    'Hay operaciones de caja abiertas. Termínelas o ciérrelas antes ' +
    'de cambiar de usuario.';
  SErrorRecuentoArqueoCajaNoDisponible =
    'No hay datos de recuento. Pulse Recalcular primero.';
  SErrorRestanteArqueoCajaNoValido =
    'Debe usted meter el recuento válido para que el restante sea válido';
  SPreguntaGrabarArqueoCaja =
    'Se va a grabar el arqueo con los importes recontados.' + sLineBreak +
    'Periodo: %s - %s' + sLineBreak +
    'Diferencia de caja %s €' + sLineBreak +
    'Se cerrarán las operaciones pendientes del período indicado.' +
    sLineBreak +
    sLineBreak + '¿Desea continuar?';
  STituloConfirmarArqueoCaja =
    'Confirmar Arqueo';
  SPreguntaImprimirJustificanteCierreCaja =
    '¿Desea imprimir el justificante de cierre?';
  STituloJustificanteCierreCaja =
    'Justificante de cierre';
  // R03 - Título de operación de caja real
  STituloOperacionCajaReal = 'Operación - (Caja Real %s)';
  // R11 - Operaciones de caja por SKU
  SCaptionUnaOperacion = '1 operación';
  SCaptionNumOperaciones = '%d operaciones';
  // R12 - Formularios de caja en ejecución
  SCaptionPendienteDevolver = 'Pendiente de devolver';
  SCaptionValeEmitido = 'Vale emitido';
  SCaptionExcesoDevolucion = 'Exceso de devolución';
  SCaptionValeDevolucionMinimo = 'Vale emitido (mínimo %m)';
  SErrorDescuentoArticuloDeposito =
    'No se admiten descuentos en artículos en depósito. ' +
    'Para un importe negociado, añade un servicio negativo aparte.';
  SHintSinDescuentoGlobalDeposito =
    'No se puede aplicar descuento global con líneas de depósito';
  SErrorAjusteTotalNoPermitido =
    'No está permitido ajustar el total mediante un descuento.';
  SErrorTotalCobroFueraRango =
    'El total a pagar debe estar entre 0 y %m.';
  SErrorDescuentoPrecisionLinea =
    'No se puede repartir ese importe con la cantidad de esta línea.';
  SCaptionPendienteCobro = 'Pendiente de cobro';
  SCaptionEmpresaAlmacenCaja = 'Empresa %s - Almacén %s - Caja %s';
  STituloOperacionNCajaReal = 'Operación %d - (Caja Real %s)';
  STituloTraspasosAlmacenCaja = 'Traspasos - (Almacén %s · Caja %s)';
  // FZ-ISSUE-1138: cobro de un cambio con la línea devuelta con descuento.
  SCaptionDtoDevueltoCobroCaja = 'Dto. devuelto';
  // FZ-ISSUE-1137: descuadres por forma de pago que el total no refleja.
  SAvisoDescuadreFormasPagoArqueoCaja =
    'El recuento no cuadra por formas de pago, aunque el total lo ' +
    'parezca:' + sLineBreak + sLineBreak + '%s' + sLineBreak + sLineBreak +
    'Revise si ha anotado algún importe en la fila equivocada. ' +
    '¿Grabar el cierre igualmente?';
  // FZ-ISSUE-1130: tras una devolución por «Artículo defectuoso».
  SPreguntaPasarArticuloTarasCaja =
    '¿Desea pasar el artículo a almacén de Taras?';
  SCaptionVentaContado = 'VENTA CONTADO';
  SCaptionTotalCero = 'Total 0,00 €';
  SAyudaMarcarDepositos =
    'Marque las prendas que quiere cobrar. Sin marcar, se cobran todas.';
  SCaptionTotalImporte = 'Total %m';
  SCaptionRectificativaTipo = 'RECTIFICATIVA' + sLineBreak + '%s';
  STituloBusquedaEmpleadosCaja = 'Búsqueda de Empleados en Caja';
  SCaptionCargandoOperaciones = 'Cargando operaciones...';
  SCaptionCargandoOperacionesProgreso =
    'Cargando operaciones: %s / %s';
  SCaptionIrABorrador = 'Ir a borrador';
  SHintIrABorrador = 'Ir a borrador (%s)';
  SCaptionTabBorrador = 'Borrador';
  // La cotización llega ya formateada (FormatFloat, sin ceros sobrantes).
  SCaptionEquivalenciaEurDivisa = '1 EUR = %s %s';
  SCaptionEquivalenciaDivisaEur = '1 %s = %.2n EUR';
  SCaptionImporteMonedaPagoCaja = 'Importe (%s):';
  SCaptionImporteFinalEurPagoCaja = 'Importe final (EUR):';
  SErrorCotizacionNoDisponiblePagoCaja =
    'No se ha podido obtener la cotización de %s. Escríbala a mano.%s';
  SCaptionColCodigoVale = 'Código Vale';
  SCaptionColEmpresaVale = 'Empresa';
  SCaptionColAlmacenEmisorVale = 'Almacén emisor';
  SCaptionColCajaEmisoraVale = 'Caja';
  SCaptionColOperacionVale = 'Nº operación';
  SCaptionColSerieFacturaVale = 'Serie';
  SCaptionColNumeroFacturaVale = 'Nº factura';
  SCaptionColEstadoVale = 'Estado';
  SCaptionColImporteVale = 'Importe';
  SCaptionColFechaEmisionVale = 'Fecha emisión';
  SCaptionColCaducidadVale = 'Caducidad';
  SCaptionColObservacionesVale = 'Observaciones';
  // R13 - Traspasos entre almacenes
  SCaptionModoReposiciones = 'F5 Reposiciones';
  SCaptionVentasDesdeReposicion = 'VENTAS DESDE';
  SCaptionVentasHastaReposicion = 'VENTAS HASTA';
  SCaptionCargarVentasReposicion = 'Cargar ventas';
  SCaptionColDescripcionTraspaso = 'Descripción';
  SCaptionColUdsTraspaso = 'Uds';
  SCaptionColAPedirReposicion = 'A pedir';
  SCaptionColCosteTraspaso = 'Coste';
  SCaptionColStockDestinoTraspaso = 'Stock Destino';
  SCaptionColStockOrigenTraspaso = 'Stock Origen';
  SCaptionColPedidasTraspaso = 'Pedidas';
  SCaptionColMotivoRechazoTraspaso = 'Motivo rechazo';
  SCaptionColSirvoTraspaso = 'Sirvo';
  SCaptionAlmacenOrigen = 'ALMACÉN ORIGEN';
  SCaptionAlmacenDestino = 'ALMACÉN DESTINO';
  SCaptionF12ConTicket = 'F12 Grabar con ticket';
  SCaptionF12EnviarSolicitud = 'F12 Enviar solicitud';
  SCaptionF12ServirConTicket = 'F12 Servir con ticket';
  SCaptionF12EmitirReposicion = 'F12 Emitir reposición';
  SCaptionImporteTraspaso = 'Importe traspaso: %m';
  STituloSolicitudesPendientesAtender =
    'Solicitudes pendientes de atender';
  SCaptionColNumeroSolicitud = 'Número';
  SCaptionColSerieSolicitud = 'Serie';
  SCaptionColFechaSolicitud = 'Fecha / hora';
  SCaptionColPideAlmacen = 'Pide (almacén)';
  SCaptionColEstadoSolicitud = 'Estado';
  SCaptionColLineasSolicitud = 'Líneas';
  SCaptionAtender = 'Atender';
  SCaptionNoAtender = 'Denegar';
  SCaptionImprimir = 'Imprimir';
  SCaptionEmpleadoNoEncontrado = '(no encontrado)';
  SCaptionSinStock = 'Sin stock';
  // R14 - Modales de caja: arqueo, gastos y tira
  SCaptionImporteEur = '%s EUR';
  SCaptionDesgloseEfectivo =
    'Efectivo sist. = ventas (%s) + entradas (%s) ' +
    #8722' gastos (%s) + anterior (%s)';
  STituloHistoricoArqueosCaja = 'Histórico de Arqueos · Caja %s';
  SCaptionRetirarSobranteRecuento = 'Retirar sobrante del recuento';
  SCaptionTpvRestringido = 'TPV restringido:';
  STituloTiraCajaNumero = 'Tira de Caja · Caja %s';
  SCaptionModoTiraCaja = 'Modo';
  SCaptionModoTiraCajaNormal = 'Normal';
  SCaptionModoTiraCajaSoloOperaciones = 'Solo operaciones';
  SCaptionModoTiraCajaSoloArticulos = 'Solo artículos';
  SCaptionTodasLasSeries = '(todas las series)';
  SCaptionAgrupamientoPorTipoDocumento =
    'Por tipo de documento';
  SCaptionAgrupamientoPorOrdenCronologico =
    'Por orden cronológico';
  SCaptionImprimirQrNoDisponible =
    'Imprimir QR Verifactu (no disponible)';
  // R15 - Devoluciones por ticket (F4), motivo y traspaso automático
  SErrorMotivoDevolucionCajaObligatorio =
    'Indique el motivo de la devolución.';
  SErrorTicketDevolucionCajaNoEncontrado =
    'No se ha encontrado ningún ticket con esos datos.';
  SErrorTicketDevolucionCajaEsRectificativa =
    'El documento localizado es una rectificativa. ' +
    'Localice el ticket de venta original.';
  SErrorTicketDevolucionCajaDatosOperacion =
    'Indique empresa, almacén, caja y número de operación.';
  SErrorTicketDevolucionCajaDatosDocumento =
    'Indique la serie y el número del documento.';
  SErrorTicketDevolucionCajaSinSeleccion =
    'Localice primero un ticket válido.';
  SInfoTicketDevolucionCajaLocalizado =
    'Ticket %s\%s — %s — Tienda %s — Total %s €';
  SInfoVentasOrigenSkuCaja =
    'Ventas de los últimos 12 meses que contienen "%s". ' +
    'Elija el ticket de origen.';
  SErrorVentaOrigenCajaSinSeleccion =
    'Seleccione una venta de la lista o cancele.';
  SErrorDevolucionCajaSinLoteYeti =
    'Seleccione una partida de devolución para %s.';
  SErrorDevolucionCajaSinFacturaOrigen =
    'Para finalizar la devolución, seleccione la factura o el ticket ' +
    'de origen.';
  SErrorDevolucionTicketOperacionEnCurso =
    'Termine o cancele la operación en curso antes de cargar ' +
    'una devolución por ticket.';
  SErrorVentaOrigenDevolucionCajaNoActualizada =
    'No se pudo actualizar la devolución del ticket %s\%s. ' +
    'Compruebe la venta original y el importe ya devuelto.';
  SErrorDevolucionPorcentajesIvaCaja =
    'La operación contiene dos porcentajes para la misma categoría de IVA. ' +
    'Registre la devolución y la nueva venta por separado.';
  SErrorDevolucionSinLineaIvaOrigenCaja =
    'No se puede identificar la línea original de %s. Cargue el ticket con ' +
    'F4 y seleccione la línea que desea devolver.';
  SErrorDevolucionSinIvaOrigenCaja =
    'La venta original de %s no tiene un porcentaje de IVA registrado.';
  SErrorDevolucionCajaSinPendiente =
    'El ticket %s\%s ya está devuelto por completo: ' +
    'no queda ninguna unidad por devolver.';
  SErrorDevolucionCajaLineaSuperaPendiente =
    'Unidades pendientes de devolver en la línea %s: %s. ' +
    'Has indicado %s.';
  SErrorDevolucionCajaSuperaPendiente =
    'No se pueden devolver %s unidades de %s: de %s solo quedan %s ' +
    'por devolver (vendidas %s, ya devueltas %s).';
  SAvisoDevolucionTicketOtraEmpresa =
    'El ticket es de otra empresa: la rectificativa se emitirá en la ' +
    'caja 99 del almacén de origen. El reembolso se hará en esta caja.';
  SAvisoDevolucionTicketVariasPartidas =
    'El artículo se vendió en varias partidas en este ticket. Cancele ' +
    'la operación y cargue la devolución con F4 para elegir sus líneas.';
  SCajaAuxiliarCaja = 'Caja auxiliar';
  SReferenciaOperacionDevolucionOtraEmpresa =
    'Operación de caja %s/%s/%s/%s';
  SConceptoCompensacionEfectivoCaja = 'Compensación de efectivo';
  SConceptoTraspasoDevolucionCaja = 'Traspaso por devolución';
  SErrorSerieAuxiliarDevolucionCaja =
    'La caja 99 del almacén de origen necesita una serie rectificativa.';
  SErrorEmisorDevolucionCajaIncompleto =
    'La factura de origen no tiene los datos fiscales necesarios.';
  SErrorDevolucionOtraEmpresaConVenta =
    'Cierre la devolución de otra empresa sin añadir artículos de venta.';
  SCaptionDevolucionTicketDe =
    '  —  DEVOLUCIÓN de %s\%s (Tienda %s)';
  // Apartados de prendas con el cliente de Varios
  STituloApartadoCaja = 'Apartar prendas';
  SNombreContactoApartadoCaja = 'Nombre de quien aparta';
  STelefonoContactoApartadoCaja = 'Teléfono';
  SPreguntaRecogidaParcial =
    'Faltan %m. Las prendas que no se cubran con este pago seguirán ' +
    'apartadas. ¿Confirmar la entrega parcial?';
  SPreguntaApartadoSinTelefono =
    'Falta el teléfono. ¿Guardar el apartado sin teléfono?';
  SErrorNombreContactoApartadoCaja =
    'Indique el nombre de quien aparta las prendas.';
  SErrorApartadoCajaSinEntrega =
    'Para apartar prendas el cliente tiene que dejar algo a cuenta: ' +
    'anote el pago y vuelva a pulsar «A cuenta / crédito» (F7).';
  SPreguntaCompletarApartadoCaja =
    'El ticket %s\%s tiene %d prenda(s) apartada(s) por %s.' +
    sLineBreak + sLineBreak +
    '¿Cargar el apartado para cobrar el resto?' + sLineBreak +
    '(No = hacer una devolución del ticket)';
  SErrorApartadoCajaOtraCaja =
    'El apartado se hizo en el almacén %s, caja %s. ' +
    'Complételo desde esa caja.';
  SErrorApartadoCajaSinCuenta =
    'El cliente de Varios no tiene cuenta propia: los apartados se ' +
    'completan con F4 (Buscar ticket) y el número del ticket.';
  SCaptionApartadoTicketDe =
    '  —  APARTADO de %s\%s (%s)';
  SErrorEncolarCierreVentasWs =
    'No se pudo encolar el cierre de caja %s para su publicación web.';
  SErrorRepositorioVentasWsNoAsignado =
    'La publicación web está activa, pero no se asignó su repositorio.';
  // FZ-ISSUE-351: traspasos hechos con la app de recuento.
  SCaptionRecogerTraspasoApp =
    'Recoger traspaso app (%d)';
  SCaptionMisPeticionesMini =
    'Peticiones';
  SPreguntaRecogerTraspasoApp =
    'Traspaso hecho con la app (%d de %d):' + sLineBreak + sLineBreak +
    '  %s -> %s' + sLineBreak +
    '  Dispositivo: %s' + sLineBreak +
    '  Terminado: %s' + sLineBreak + sLineBreak +
    '¿Recogerlo ahora? (No = ver el siguiente)';
  SInfoSinTraspasosApp =
    'No hay traspasos de la app pendientes de recoger con origen en %s.';
  SErrorBuscarTraspasosApp =
    'No se pudieron consultar los traspasos de la app:' + sLineBreak + '%s';
  SErrorLeerTraspasoApp =
    'No se pudieron leer las lecturas del traspaso %d de la app:' +
    sLineBreak + '%s';
  SErrorDestinoTraspasoAppNoValido =
    'El traspaso %d de la app va al almacén %s, que no es un destino ' +
    'válido desde %s (inactivo, inexistente o el mismo).';
  SErrorTraspasoAppSinLineas =
    'El traspaso %d de la app no tiene ninguna lectura que se pueda ' +
    'traspasar.';
  SAvisoTraspasoAppDescartadas =
    'No se han cargado %d lecturas (código sin asignar, artículo ' +
    'inexistente o cantidad no positiva):';
  SInfoTraspasoAppCargado =
    'Traspaso %d de la app cargado con destino %s. Revise las líneas y ' +
    'grabe con F11 o F12.';
  SPreguntaTraspasoAppYaGrabado =
    'El traspaso %d de la app ya se grabó en la operación %s, pero el ' +
    'servidor no lo tiene como recogido.' + sLineBreak + sLineBreak +
    '¿Marcarlo ahora como recogido?';
  SErrorTraspasoAppYaGrabado =
    'El traspaso %d de la app ya se grabó en la operación %s. No se ' +
    'graba otra vez.';
  SAvisoMarcarTraspasoAppRecogido =
    'El traspaso se ha grabado, pero no se pudo marcar como recogido en ' +
    'el servidor:' + sLineBreak + '%s' + sLineBreak + sLineBreak +
    'Seguirá apareciendo en «Recoger traspaso app»; al elegirlo se ' +
    'reintenta el marcado sin volver a grabar.';
  SInfoTraspasoAppMarcadoRecogido =
    'Traspaso %d de la app marcado como recogido.';
  // FZ-ISSUE-352: ventas preparadas con la app (F4 ▸ Importar venta).
  SCaptionImportarVentaAppCaja = 'Importar venta de web';
  SErrorVentaAppVentaNoNueva =
    'Abra una venta nueva para importar la venta de la app.';
  SErrorVentaAppYaCargada =
    'Esta venta de la app ya está cargada en el TPV. Grábala o vacía ' +
    'las líneas para importar otra.';
  SErrorVentaAppLineasNoVacias =
    'Deja vacía la venta antes de importar una de la app.';
  SInfoVentaAppSinPendientes = 'No hay ventas de la app pendientes.';
  SErrorVentaAppSinConexion =
    'No se han podido consultar las ventas de la app. Compruebe la ' +
    'conexión a Internet y vuelva a intentarlo.' + sLineBreak +
    sLineBreak + '%s';
  SPreguntaVentaAppImportar =
    'Venta %d de %d:' + sLineBreak + '%s' + sLineBreak + sLineBreak +
    '¿Importar esta venta?';
  SInfoVentaAppYaRecogida = 'Esta venta ya se cobró en un ticket.';
  SErrorVentaAppSinLineas = 'La venta de la app no contiene líneas.';
  SErrorVentaAppNingunaLinea =
    'No se ha podido cargar ninguna línea de la venta de la app:';
  SInfoVentaAppCargada =
    'Venta de la app cargada (%d líneas). Revise las líneas y cobre: se ' +
    'dará por recogida al grabar el ticket; si no se graba, sigue ' +
    'pendiente.';
  SAvisoVentaAppLineasOmitidas =
    'No se han cargado estas líneas (código desconocido o artículo no ' +
    'permitido en venta):';
  SDetalleVentaAppLineaOmitida = '  %s × %s';
  SAvisoVentaAppNoRecogida =
    'El ticket se ha grabado, pero la venta de la app no se pudo marcar ' +
    'como recogida en el servidor:' + sLineBreak + '%s' + sLineBreak +
    'Se reintentará la próxima vez que se abra «Importar venta de web»; ' +
    'no se volverá a ofrecer.';
  SAvisoVentaAppNoLiberada =
    'No se pudo devolver a pendientes la venta de la app que estaba ' +
    'cargada sin grabar:' + sLineBreak + '%s' + sLineBreak +
    'Seguirá reservada para este TPV.';
  SDetalleStockLoteTraspasoInsuficiente =
    '  %s, lote %s: pide %s, hay %s';
  SCaptionHoyCalendarioCaja = 'Hoy';
  STituloMisPeticionesTraspaso = 'Mis peticiones';
  SCaptionAtajoMisPeticionesTraspaso = 'May+F7';
  // Atajos de los botones de Traspasos y tránsito (FZ-ISSUE-739).
  SCaptionAtajoRecogerTraspasoApp = 'May+F4';
  SCaptionAtajoCargasEnviadasTransito = 'May+F5';
  SCaptionAtajoRecepcionarTransito = 'May+F6';
  SCaptionAtajoIncidenciasTransito = 'May+F8';
  SCaptionColEmpresaSeleccionCaja = 'Empresa';
  SCaptionColNombreEmpresaSeleccionCaja = 'Nombre empresa';
  SCaptionColAlmacenSeleccionCaja = 'Almacén';
  SCaptionColNombreAlmacenSeleccionCaja = 'Nombre almacén';
  SCaptionColCajaSeleccionCaja = 'Caja';
  SCaptionColNombreCajaSeleccionCaja = 'Nombre caja';
  STituloBuscarOperacionesCaja =
    'Buscar operaciones — Empresa %s / Almacén %s / Caja %s';
  STipoBilleteDesglose = 'Billete';
  STipoMonedaDesglose = 'Moneda';
  SAyudaDesgloseEfectivo =
    'Teclee en Unidades cuántos billetes y monedas de cada ' +
    'denominación hay en el cajón. Intro baja a la siguiente fila. ' +
    'Al aceptar, el total contado pasa a la fila Efectivo del ' +
    'recuento y se imprime en el justificante de cierre.';
  SPreguntaLimpiarDesglose =
    '¿Desea poner a cero todas las unidades contadas?';

  SFormatoReferenciaOperacionTiraCajaExcel = 'Op.%s';
  STodasSeriesTiraCajaExcel = 'TODAS LAS SERIES';
  SPrefijoSeriesTiraCajaExcel = 'SERIES: ';
  SFormatoTituloTiraCajaExcel = 'TIRA DE CAJA · CAJA %s';
  SFormatoPeriodoTiraCajaExcel = 'DEL %s  AL %s';
  SOrdenCronologicoTiraCajaExcel = 'ORDEN: CRONOLOGICO';
  SOrdenTipoDocumentoTiraCajaExcel = 'ORDEN: POR TIPO DE DOCUMENTO';
  SColumnaTipoTiraCajaExcel = 'Tipo';
  SColumnaFechaTiraCajaExcel = 'Fecha';
  SColumnaDocumentoTiraCajaExcel = 'Documento';
  SColumnaClienteDestinoTiraCajaExcel = 'Cliente/Destino';
  SColumnaSkuTiraCajaExcel = 'SKU';
  SColumnaDescripcionTiraCajaExcel = 'Descripción';
  SColumnaCantidadTiraCajaExcel = 'Cantidad';
  SColumnaImporteTiraCajaExcel = 'Importe';
  SColumnaCobradoTiraCajaExcel = 'Cobrado';
  SColumnaPendienteTiraCajaExcel = 'Pendiente';
  SEstadoActualTiraCaja = 'Estado actual';
  SOperacionCierreTiraCaja = 'Op. cierre';
  SAnticipoTiraCaja = 'Anticipo';
  STipoVentaTiraCajaExcel = 'Venta';
  STipoTraspasoTiraCajaExcel = 'Traspaso';
  STipoIngresoTiraCajaExcel = 'Ingreso';
  STipoGastoTiraCajaExcel = 'Gasto';
  STipoCreditoDepositoTiraCajaExcel = 'Crédito (depósito)';
  STituloTraspasosTiraCajaExcel = 'TRASPASOS SALIENTES (ORIGEN)';
  STituloIngresosTiraCajaExcel = 'INGRESOS POR CAJA';
  STituloGastosTiraCajaExcel = 'GASTOS POR CAJA';
  STituloDepositosTiraCajaExcel = 'VENTAS A CREDITO (DEPOSITOS)';
  STituloVentasTiraCajaExcel = 'VENTAS FACTURADAS';
  SSubtotalTraspasosTiraCajaExcel = 'SUBTOTAL TRASPASOS (coste)';
  SSubtotalIngresosTiraCajaExcel = 'SUBTOTAL INGRESOS';
  SSubtotalGastosTiraCajaExcel = 'SUBTOTAL GASTOS';
  SSubtotalDepositosTiraCajaExcel = 'SUBTOTAL DEPOSITOS';
  SSubtotalVentasTiraCajaExcel = 'SUBTOTAL VENTAS';
  SSinOperacionesTiraCajaExcel = 'Sin operaciones';
  STituloResumenTiraCajaExcel = 'RESUMEN';
  SNombreHojaTiraCajaExcel = 'Tira de Caja';
  SFormatoNombreArchivoTiraCajaExcel = 'TiraCaja_%s';

  SInfoSinPeticionesTraspaso =
    'No hay peticiones realizadas para este almacén.';
  SCaptionArticulosPeticionTraspaso =
    'Artículos de la petición';
  SCaptionPeticionesRealizadasTraspaso =
    'Mis peticiones';
  SCaptionTipoPeticionTraspaso =
    'Tipo';
  SCaptionDireccionPeticionTraspaso =
    'Dirección';
  SCaptionAlmacenSolicitadoTraspaso =
    'Solicitado a (almacén)';
  SCaptionLineasPendientesTraspaso =
    'Líneas pendientes';
  SCaptionLineaPeticionTraspaso =
    'Línea';
  SCaptionServidasPeticionTraspaso =
    'Servidas';
  SCaptionNoServidasPeticionTraspaso =
    'No servidas';
  STituloBusquedaEmpleadoTraspaso =
    'Buscar empleado';

  STituloRecuentoEfectivoCaja = 'Recuento de efectivo en Caja';

  SBotonReimprimirPeticion = 'Reimprimir';
  SBotonCancelarPeticion = 'Cancelar petición';
  SPreguntaCancelarPeticion = '¿Cancelar la petición %s/%s?';
  SErrorCancelarPeticion =
    'Solo puede cancelar peticiones de su almacén que sigan pendientes ' +
    'y no se hayan servido. Actualice la lista y compruebe su estado.';
  SInfoPeticionCancelada = 'Petición cancelada.';
  SErrorSolicitudTraspasoNoPendiente =
    'La solicitud ya no está pendiente o no corresponde a estos almacenes.';

  SCabeceraPedidoReposicionTicket = 'PED';
  SCabeceraStockReposicionTicket = 'STK';

  SInfoDeudaOtraTienda =
    'Tiene %s € pendientes en %s (empresa %s).';


  // Textos de interfaz y validación revisados en noviembre de 2026.
  STextoFaltaLaTransaccionDeLaVentaCaja =
    'Falta la transacción de la venta.';
  STextoIndiqueUnaSerieDeEntre1YCaja =
    'Indique una serie de entre 1 y 12 caracteres.';
  STextoLaSerieRequiereLaTransaccionDeLaCaja =
    'La serie requiere la transacción de la venta.';
  STextoLaNumeracionDelDocumentoRequiereUnaTransaccionCaja =
    'La numeración del documento requiere una transacción activa.';
  STextoFaltaLaFacturaRectificadaCaja =
    'Falta la factura rectificada';
  STextoTipoDeFacturaDeCajaDesconocidoCaja =
    'Tipo de factura de caja desconocido';
  STextoFaltaElDataModuleDeCajaCaja =
    'Falta el data module de caja.';
  SAvisoTpvSinSerieSimplificada =
    'Caja sin serie de ticket';
  STextoNoHayUnaSerieDeFacturaDisponibleCaja =
    'No hay una serie de factura disponible para esta empresa, ' +
    'almacén y caja. Configúrela en Archivo > Empresas > Series ' +
    '(factura simplificada o rectificativa, según la venta).';
  STextoLaSerieNoPuedeSuperarLos12Caja =
    'La serie no puede superar los 12 caracteres.';
  STextoLineasCaja =
    'Líneas';
  STextoRectificaLaFacturaCaja =
    '  -  RECTIFICA la factura ';
  // FZ-ISSUE-1020: %s = lista de SKU y unidades que vuelven al stock.
  SPreguntaRectificativaDevuelveStockCaja =
    'Esta rectificativa por diferencias devolverá al stock:' + sLineBreak +
    '%s' + sLineBreak + sLineBreak +
    'Las unidades en negativo de sus líneas siempre vuelven al stock: ' +
    'la rectificación por diferencias no permite corregir solo el ' +
    'precio. ¿Desea continuar?';
  // FZ-ISSUE-1102: anula stock y cobro de un día ya cerrado.
  SErrorSustitutivaDiaAnteriorCaja =
    'Solo un administrador puede hacer la rectificativa sustitutiva de ' +
    'un ticket de un día anterior.';
  // FZ-ISSUE-1021: %0:s ticket, %1:s importe cobrado, %2:s formas de pago.
  SAvisoSustitutivaTicketCobradoCaja =
    'El ticket original %0:s ya se cobró (%1:s: %2:s).' + sLineBreak +
    'Devuelva ese cobro y cobre el nuevo total.';
  SPreguntaSustitutivaConDiferenciasCaja =
    'El ticket original %s tiene una rectificativa por diferencias vigente.' +
    sLineBreak + 'Revise las unidades y lo ya devuelto antes de calcular ' +
    'el importe a reembolsar. ¿Continuar?';
  STextoIrAArticuloCaja =
    'Ir a artículo';
  STextoIrADepositoCaja =
    'Ir a depósito';
  STextoIrAFormaDePagoCaja =
    'Ir a forma de pago';
  STextoCodigoCaja =
    'Código';
  STextoDescripcionCaja =
    'Descripción';
  STextoFamiliaCaja =
    'Familia';
  STextoTemporadaCaja =
    'Temporada';
  STextoRefProveedorCaja =
    'Ref. proveedor';
  STextoTarifaCaja =
    'Tarifa';
  STextoNombreTarifaCaja =
    'Nombre tarifa';
  STextoNombreCaja =
    'Nombre';
  STextoCtaClienteCaja =
    'Cta. Cliente';
  STextoBuscarModifCaja =
    'Buscar/Modif.';
  STextoBuscarTicketCaja =
    'Buscar ticket';
  STextoLosDatosDeLaOperacionDeCajaCaja =
    'Los datos de la operación de caja no están configurados';
  STextoRespuestaDeBandejaNoValidaCaja =
    'Respuesta de bandeja no válida.';
  STextoFaltanLosDatosDeLaBandejaCaja =
    'Faltan los datos de la bandeja.';
  STextoArqueoCaja =
    'Arqueo';
  STextoDesdeCaja =
    'Desde';
  STextoHastaCaja =
    'Hasta';
  STextoVentasCaja =
    'Ventas';
  STextoEfectivoCajaCaja =
    'Efectivo caja';
  STextoOtrosIngresosCaja =
    'Otros ingresos';
  STextoRecuentoCaja =
    'Recuento';
  STextoDiferenciaCaja =
    'Diferencia';
  STextoRetiradaCaja =
    'Retirada';
  STextoEfectivoDejadoCaja =
    'Efectivo dejado';
  STextoConceptoRetiradaCaja =
    'Concepto retirada';
  STextoBitacoraCaja =
    'Bitácora';
  STextoMeteorologiaCaja =
    'Meteorología';
  STextoOperacionCaja =
    'Operación';
  STextoLinCaja =
    'Lín.';
  STextoFechaCaja =
    'Fecha';
  STextoSerieFacCaja =
    'Serie Fac.';
  STextoNoFacturaCaja =
    'Nº Factura';
  STextoFormaPagoCaja =
    'Forma pago';
  STextoDivisaCaja =
    'Divisa';
  STextoEntregadoCaja =
    'Entregado';
  STextoCambioCaja =
    'Cambio';
  STextoReferenciaCaja =
    'Referencia';
  STextoTotalesPorFormaDePagoCaja =
    'Totales por forma de pago';
  STextoPagosCaja =
    'Pagos';
  STextoNetoCaja =
    'Neto';
  STextoDeudoresPorEmpresaYTiendaCaja =
    'Deudores por empresa y tienda';
  STextoSeleccioneUnClienteCaja =
    'Seleccione un cliente.';
  STextoExtractoDeCuentaDelClienteCaja =
    'Extracto de cuenta del cliente';
  STextoTodasLasEmpresasYTiendasCaja =
    'Todas las empresas y tiendas';
  STextoRepositorioDeCuentaNoDisponibleCaja =
    'Repositorio de cuenta no disponible.';
  STextoAmbitoCaja =
    'Ámbito';
  STextoSituacionCaja =
    'Situación';
  STextoSaldoActualNoSaldoAFechaHistoricaCaja =
    'Saldo actual, no saldo a fecha histórica';
  STextoDepositoCaja =
    'Depósito';
  STextoClienteCaja =
    'Cliente';
  STextoSkuCaja =
    'SKU';
  STextoPrecioVentaCaja =
    'Precio venta';
  STextoAnticipoCaja =
    'Anticipo';
  STextoEstadoCaja =
    'Estado';
  STextoLimiteGlobalCaja =
    'Límite global';
  STextoEmpresaCaja =
    'Empresa';
  STextoTiendaCaja =
    'Tienda';
  STextoAntiguedadDiasCaja =
    'Antigüedad (días)';
  STextoPendienteCaja =
    'Pendiente';
  STextoImporteCaja =
    'Importe';
  STextoTotalesPorClienteCaja =
    'Totales por cliente';
  STextoAlmacenCaja =
    'Almacén';
  STextoCajaCaja =
    'Caja';
  STextoDocumentoCaja =
    'Documento';
  STextoLineaCaja =
    'Línea';
  STextoArticuloCaja =
    'Artículo';
  STextoColorAromaCaja =
    'Color / Aroma';
  STextoCopaCaja =
    'Copa';
  STextoTallaMedidaCaja =
    'Talla / Medida';
  STextoProveedorCaja =
    'Proveedor';
  STextoModeloCaja =
    'Modelo';
  STextoCantidadCaja =
    'Cantidad';
  STextoBrutoCaja =
    'Bruto';
  STextoDescuentoCaja =
    '% descuento';
  STextoNetoArticuloCaja =
    'Neto artículo';
  STextoIngresosCaja =
    'Ingresos';
  STextoVendedorCaja =
    'Vendedor';
  STextoFormaDePagoCaja =
    'Forma de pago';
  STextoElInformeDeOperacionesDeVentaSigueCaja =
    'El informe de operaciones de venta sigue en curso.';
  STextoVinculoCaja =
    'Vínculo';
  STextoPrecioSinIvaCaja =
    'Precio sin IVA';
  STextoIvaCaja =
    'IVA %';
  STextoTotalCaja =
    'Total';
  STextoSerieCaja =
    'Serie';
  STextoNumeroCaja =
    'Número';
  STextoNifEmpresaCaja =
    'NIF empresa';
  STextoBaseImponibleCaja =
    'Base imponible';
  STextoImpuestosCaja =
    'Impuestos';
  STextoLaConsultaDelHistoricoDeCajaNoCaja =
    'La consulta del histórico de caja no es compatible con UniDAC.';
  STextoLaConsultaDelHistoricoDePagosDeCaja =
    'La consulta del histórico de pagos de caja no es compatible ' +
    'con UniDAC.';
  STextoExtractoDeCuentaCaja =
    'Extracto de cuenta';
  STextoCodigoDeClienteCaja =
    'Código de cliente:';
  STextoFechaHoraCaja =
    'Fecha/Hora';
  STextoTipoCaja =
    'Tipo';
  STextoConceptoCaja =
    'Concepto';
  STextoIdDepositoCaja =
    'Id depósito';
  STextoSerieRefCaja =
    'Serie ref.';
  STextoNroRefCaja =
    'Nro ref.';
  STextoMotivoDevCaja =
    'Motivo dev.';
  STextoEstDevCaja =
    'Est.Dev.';
  STextoImpDivisaCaja =
    'Imp.divisa';
  STextoRedCaja =
    'Red';
  STextoObservacionesCaja =
    'Observaciones';
  STextoRolCaja =
    'Rol';
  STextoCodValeCaja =
    'Cód. vale';
  STextoPinCaja =
    'PIN';
  STextoNominalCaja =
    'Nominal';
  STextoRedimidoCaja =
    'Redimido';
  STextoFEmisionCaja =
    'F. Emisión';
  STextoFCaducidadCaja =
    'F. Caducidad';
  STextoFRedencionCaja =
    'F. Redención';
  STextoValePadreCaja =
    'Vale padre';
  STextoNoMovCaja =
    'Nº Mov';
  STextoTipoDocCaja =
    'Tipo Doc';
  STextoContraCaja =
    'Contra';
  STextoPmpCaja =
    'PMP';
  STextoTotalCosteCaja =
    'Total coste';
  STextoRazonSocialCaja =
    'Razón social';
  STextoNifCaja =
    'NIF';
  STextoMovilCaja =
    'Móvil';
  STextoEmailCaja =
    'Email';
  STextoDireccionCaja =
    'Dirección';
  STextoPoblacionCaja =
    'Población';
  STextoProvinciaCaja =
    'Provincia';
  STextoDeudaCaja =
    'Deuda';
  STextoCantidadPdteCaja =
    'Cantidad pdte.';
  STextoIvaCaja2 =
    '% IVA';
  STextoFechaAltaCaja =
    'Fecha alta';
  STextoFechaEntregaCaja =
    'Fecha entrega';
  STextoEmpCancelCaja =
    'Emp. cancel.';
  STextoAlmCancelCaja =
    'Alm. cancel.';
  STextoCajaCancelCaja =
    'Caja cancel.';
  STextoOpCancelCaja =
    'Op. cancel.';
  STextoDepositosCaja =
    'Depósitos';
  STextoBasesCaja =
    'Bases';
  STextoLiquidoCaja =
    'Líquido';
  STextoLinCaja2 =
    'Lín';
  STextoCantCaja =
    'Cant.';
  STextoPSIvaCaja =
    'P.S.IVA';
  STextoPCIvaCaja =
    'P.C.IVA';
  STextoDtoCaja =
    '% Dto';
  STextoTIvaCaja =
    'T.IVA';
  STextoTotSIvaCaja =
    'Tot. S.IVA';
  STextoTotCIvaCaja =
    'Tot. C.IVA';
  STextoMmCaja =
    '🌧 — mm';
  STextoInteraccionDeFacturaIncompletaCaja =
    'Interacción de factura incompleta';
  STextoInteraccionDeCreditoIncompletaCaja =
    'Interacción de crédito incompleta';
  STextoInteraccionDeCierreIncompletaCaja =
    'Interacción de cierre incompleta';
  STextoInteraccionDeCobroIncompletaCaja =
    'Interacción de cobro incompleta';
  STextoInteraccionDeSalidaIncompletaCaja =
    'Interacción de salida incompleta';
  SSeleccioneEstadoSolicitud =
    'Seleccione al menos un estado para generar el listado.';
  SErrorCajaSinUbicacion =
    'Su usuario no tiene empresa, almacén y caja asignados, y no puede ' +
    'abrir la caja.' + sLineBreak +
    'Un administrador se los puede poner en Otros > Usuarios, Grupos y ' +
    'Perfiles > Usuarios, con «Almacén / Caja».';
  SInfoArqueoGrabado =
    'Arqueo %s grabado. La caja queda cerrada hasta el %s.' + sLineBreak +
    'Lo que se venda a partir de ahora entrará en el arqueo siguiente.';
  SAvisoVentaTrasArqueo =
    'La caja %s ya está arqueada hasta el %s.' + sLineBreak +
    'Las ventas que haga ahora entrarán en el arqueo siguiente: ' +
    'recuerde grabar otro al terminar.';
  SErrorPermisoImportesArqueoCaja =
    'Su usuario hace el arqueo sin ver los importes del sistema. Por ' +
    'eso no puede abrir la tira de caja ni los arqueos ' +
    'anteriores.' + sLineBreak +
    'Si los necesita, pídaselos a su encargado.';
  SInfoDesgloseEfectivoDesactivado =
    'El desglose de billetes y monedas está desactivado.' + sLineBreak +
    'Se activa en Parámetros de Caja, con «Recuento detallado de ' +
    'billetes y monedas».';
  STextoDocumentoOrigenCaja =
    'Documento de origen';
  STextoUnidadesPrestadasCaja =
    'Uds. prestadas';
  STextoValorPrestadoCaja =
    'Valor prestado';
  SSinOperacionesPeriodoCaja =
    'Sin operaciones en el periodo';
  SNotaOrigenDevolucionCaja =
    'Origen:';
  SNotaPrestadoCaja =
    'Uds. / valor:';
  SCaptionDtoPromocionCobroCaja =
    'Dto. con promo %s';
  SCaptionDtoValePromocionalCobroCaja =
    'Dto. con vale promocional';
  SAvisoPromocionSinArticulos =
    'La promoción «%s» no tiene artículos asignados: no rebajará ' +
    'ninguna venta ni emitirá vales. Asígnelos en Proyecto > ' +
    'Promociones > Asignar artículos a la promoción…';
  SAvisoReposicionYaPedida =
    'Ya hay reposiciones de las ventas de este periodo con estos ' +
    'artículos:';
  SDetalleReposicionYaPedida =
    '%s: cantidad %s en %s';
  SCaptionPromocionesPublicadas =
    'Promociones publicadas. En cada ticket se descuenta solo una: la ' +
    'que más rebaja';
  SInfoSinPromocionesPublicadas =
    'No hay ninguna promoción publicada';
  SDetallePromocionPublicada =
    '%s · proyecto %s · %s';
  SPromocionTodosArticulos =
    'todos los artículos';
  SPromocionNumeroArticulos =
    'artículos asignados: %d';
  SPromocionNingunArticulo =
    'sin artículos: no rebaja nada';
  SBotonNuevaPromocion =
    'Nueva promoción…';
  STituloAsistentePromocion =
    'Nueva promoción';
  SEtiquetaNombrePromocion =
    'Nombre de la promoción';
  SEtiquetaUnidadesPromocion =
    'Unidades que se lleva';
  SEtiquetaPagadasPromocion =
    'Unidades que paga';
  SEtiquetaPorcentajePromocion =
    'Descuento en las demás (%)';
  SEtiquetaDesdePromocion =
    'Desde (vacío: ya)';
  SEtiquetaHastaPromocion =
    'Hasta, incluido (vacío: sin fin)';
  SAyudaAsistentePromocion =
    'Lleva 3 y paga 2: 3, 2 y 100 %. Segunda unidad a mitad de precio: ' +
    '2, 1 y 50 %. Rebaja del 20 %: 1, 0 y 20 %. El descuento se aplica ' +
    'a las unidades más baratas. En cada ticket se descuenta solo una ' +
    'promoción, la que más rebaja. A continuación elegirá los artículos.';
  SBotonArticulosAsistentePromocion =
    'Elegir artículos…';
  SErrorNombrePromocionVacio =
    'Escriba un nombre para la promoción.';
  SErrorNombrePromocionRepetido =
    'Ya existe un proyecto llamado «%s». Escriba otro nombre.';
  SErrorUnidadesPromocion =
    'Las unidades que paga deben ser menos que las que se lleva.';
  SErrorPorcentajePromocion =
    'El descuento debe ser mayor que 0 y no pasar de 100.';
  SErrorFechasPromocion =
    'La fecha final no puede ser anterior a la inicial.';
  SPreguntaPublicarPromocion =
    'La promoción «%s» se ha guardado. ¿Desea publicarla para que se ' +
    'aplique en caja?';
  SAvisoClienteConCarnet =
    '%s tiene carnet de puntos. Lea el carnet para que esta compra ' +
    'sume puntos.';
  SCaptionCarnetLeido =
    'carnet leído';
  SCaptionCarnetSinLeer =
    'carnet sin leer';
  SCaptionRetirarCarnet =
    'Retirar carnet';
  SAvisoCarnetVacio =
    'El campo está vacío. Escriba el carnet nuevo o pulse «Retirar ' +
    'carnet» para quitar el actual.';
  SPreguntaSustituirCarnet =
    '%s ya tiene el carnet %s. Si sigue, pasará a usar el %s y el ' +
    'anterior dejará de valer. ¿Cambiarlo?';
  SPreguntaRetirarCarnet =
    'El carnet %s de %s dejará de valer. Los puntos y los vales se ' +
    'conservan, pero para usarlos hará falta asociar otro carnet. ' +
    '¿Retirarlo?';
  SAvisoCarnetRetirado =
    '%s ya no tiene carnet.';
  SPreguntaEmitirValeCarnet =
    'Se va a crear un vale nuevo para %s (cliente %s). Gasta %s puntos ' +
    'y vale %s €. ¿Crearlo?';
  SAvisoValeCarnetPendiente =
    '%s (cliente %s) ya tiene un vale sin gastar, con un saldo de %s ' +
    '€. No se crea otro: se muestra ese.';
  SAvisoValeCarnetSinTicket =
    'Con esta compra se ha creado un vale de %s € para %s. Como no se ' +
    'imprime el ticket, puede imprimir el vale en TPV > Emitir o ' +
    'consultar vale del carnet.';
  SCaptionBultosHojaRuta =
    'Bultos';
  SCaptionTotalViajeHojaRuta =
    'Total de unidades del viaje';
  SCaptionBultosViajeHojaRuta =
    'Bultos del viaje';
  STextoPagoCorregido =
    'corregido';
  SVigenciaPromocionDesde =
    'desde el %s';
  SVigenciaPromocionHasta =
    'hasta el %s';
  SVigenciaPromocionEntre =
    'del %s al %s';
  SVigenciaPromocionFutura =
    '%s: todavía no se aplica';
  SVigenciaPromocionTerminada =
    '%s: ya ha terminado';
  SVigenciaPromocionPropia =
    'con fechas en su código';
  SAvisoCajonVentaSinImpresora =
    'La venta ya está cobrada y guardada; no hay que ' +
    'repetirla.' + sLineBreak +
    'No se ha abierto el cajón porque esta caja no tiene impresora de ' +
    'tickets. Se elige en Parámetros de Caja, en «Nombre impresora de ' +
    'tickets».';
  SErrorLineaVentaSinDescripcion =
    'Falta la descripción del artículo %s.' + sLineBreak +
    'Escríbala o pulse Escape para deshacer los cambios de la línea.';
  SErrorTransitoDestinoTaras =
    'A un almacén de taras se traspasa directamente, sin pasar por un ' +
    'tránsito.' + sLineBreak +
    'Desmarque «Usar almacén de tránsito» o elija otro almacén destino.';
  SErrorDejarCuentaSinClienteAsignado =
    'No se puede dejar en cuenta sin cliente asignado.';
  SErrorClienteNoPermiteDejarCuenta =
    'El cliente no tiene permitido dejar cantidades en cuenta.';
  SErrorLimiteCreditoExcedido =
    'Límite de crédito excedido.' + sLineBreak +
    'Deuda actual: %m' + sLineBreak +
    'Nueva deuda: %m' + sLineBreak +
    'Límite: %m';
  SErrorImporteValeNoPositivo =
    'El importe del vale no puede ser cero o menor que cero.';
  SErrorDejarImporteCuentaSinCliente =
    'No se puede dejar importe en cuenta sin cliente.';
  SErrorClienteNoPermiteImporteCuenta =
    'El cliente no permite dejar cantidades en cuenta.';
  SErrorDevolucionIncompleta =
    'Devolución incompleta. Falta por devolver al cliente: %m';
  SErrorDevolucionExcesiva =
    'Se devuelve más de lo debido. Sobran: %m';
  SErrorDevolucionExcesivaVale =
    'Se devuelve más de lo debido. Sobran: %m' + sLineBreak +
    'Lo pagado con vale en el ticket de origen (%m) se devuelve en vale.';
  SErrorPagoNoIndicado = 'No se ha indicado ningún pago.';
  SErrorApartadoSinEntregaCuenta =
    'Para apartar prendas el cliente tiene que dejar algo a cuenta.';
  SErrorApartadoSinContacto =
    'Indique el nombre de quien aparta las prendas.';
  SAvisoCobroParcialSinCredito = 'Cobro incompleto. Pendiente: %m';
  SAdvertenciaCobroIncompleto =
    'Cobro incompleto. Pendiente: %m' + sLineBreak +
    'Para dejar el pendiente en cuenta, pulse A cuenta / crédito (F7).';
  SErrorLimitePagoEfectivo =
    'No se puede cobrar en efectivo %m.' + sLineBreak + sLineBreak +
    'La Ley 7/2012 (art. 7, en la redacción de la Ley 11/2021) prohíbe ' +
    'pagar en efectivo operaciones de %m o más cuando una de las partes ' +
    'es empresario o profesional.' + sLineBreak + sLineBreak +
    'El efectivo en euros no puede llegar a %m: cobre el resto (%m como ' +
    'mínimo) con tarjeta, transferencia u otra forma de pago.';
  SNombreHojaOperacionesCaja = 'Operaciones de caja';
  STituloListadoOperacionesCaja = 'OPERACIONES DE CAJA';
  SEtiquetaPeriodoOperacionesCaja = 'Periodo:';
  SEtiquetaHastaOperacionesCaja = 'a';
  SEtiquetaUbicacionOperacionesCaja = 'Empresa / almacén / caja:';
  SColOperacionOperacionesCaja = 'Operación';
  SColFechaOperacionesCaja = 'Fecha';
  SColTipoOperacionesCaja = 'Tipo';
  SColEmpleadoOperacionesCaja = 'Empleado';
  SColClienteOperacionesCaja = 'Cliente';
  SColSerieOperacionesCaja = 'Serie';
  SColFacturaOperacionesCaja = 'Factura';
  SColConceptoOperacionesCaja = 'Concepto';
  SColImporteOperacionesCaja = 'Importe';
  SSinOperacionesCaja = 'Sin operaciones en el periodo';
  STotalOperacionesCaja = 'TOTAL (%d operaciones)';
  SFormatoNombreArchivoOperacionCaja = 'Operacion_Caja_%s_%s_%s_%s';
  SNombreHojaExcelGenerica = 'Hoja';
  SNombreHojaResumenOperacionCaja = 'Resumen';
  STituloResumenOperacionCaja = 'OPERACIÓN DE CAJA';
  SMensajeSinOperacionCajaSeleccionada = 'Sin operación seleccionada';
  SNombreHojaDetalleOperacionCaja = 'Operación';
  STituloDetalleOperacionCaja = 'Detalle de operación';
  SNombreHojaPagosOperacionCaja = 'Pagos';
  STituloPagosOperacionCaja = 'Pagos de la operación';
  SNombreHojaValesOperacionCaja = 'Vales';
  STituloValesOperacionCaja = 'Vales de la operación';
  SNombreHojaMovimientosOperacionCaja = 'Movimientos';
  STituloMovimientosOperacionCaja = 'Movimientos de almacén';
  SNombreHojaClienteOperacionCaja = 'Cliente';
  STituloClienteOperacionCaja = 'Cliente de la operación';
  SNombreHojaDepositosOperacionCaja = 'Depósitos';
  STituloDepositosOperacionCaja = 'Depósitos de la operación';
  SNombreHojaBorradorOperacionCaja = 'Borrador';
  STituloBorradorOperacionCaja = 'Cabecera del borrador';
  SNombreHojaLineasBorradorOperacionCaja = 'Líneas borrador';
  STituloLineasBorradorOperacionCaja = 'Líneas del borrador';
  SDescripcionGuardarPrecargaOperacionesCaja = 'Guardar precarga';
  STituloValesPendientesCorte = 'Vales pendientes a fecha de corte';
  STituloCuadreValesCorte = 'Saldo de vales a fecha de corte';
  SCaptionIncluirValesCanjeados = 'Incluir también los vales ya canjeados';
  SCaptionEmpresaEmisoraVale = 'Empresa emisora';
  SCaptionImporteEmitidoVales = 'Emitido';
  SCaptionImporteCanjeadoVales = 'Canjeado';
  SCaptionLugarCanjeVale = 'Canjeado en';
  SFechaSaldoVales = 'Fecha de corte';
  SFechaSaldoValesInvalida = 'Introduzca una fecha de corte válida.';
  SEmisionDesdeSaldoVales = 'Emisión desde (opcional)';
  SEmisionHastaSaldoVales = 'Emisión hasta (opcional)';
  STodosAlmacenesSaldoVales = 'Todos los almacenes';
  SErrorFechaEmisionValesInvalida =
    'Introduzca fechas de emisión válidas (dd/mm/aaaa).';
  SErrorRangoEmisionValesInvalido =
    'La emisión desde debe ser anterior o igual a hasta.';
  SEmisionDesdeResumen = 'Emisión desde';
  SEmisionHastaResumen = 'Emisión hasta';
  SAlmacenesSaldoValesResumen = 'Almacenes emisores';
  SCaptionValeSaldoVales = 'Vale';
  SFechaEmisionVale = 'Fecha de emisión';
  SNombreHojaSaldoVales = 'Vales';
  SAlmacenSaldoVales = 'Almacén emisor';
  SImporteSaldoVales = 'Saldo pendiente';
  STotalesSaldoVales = 'Totales por almacén';
  STituloVentaPendienteCaja =
    'Venta %d pendiente';
  SCaptionFechaVentaCaja =
    'Fecha de venta';
  SPreguntaAbrirVentasOtraFecha =
    'Hoy es %s. ¿Desea abrir Ventas con fecha %s?';
  SErrorReabrirSoloUltimoArqueo =
    'Solo se puede reabrir el último cierre de esta caja. Actualice la lista.';
  SErrorMotivoReaperturaArqueo =
    'Indique el motivo de la reapertura del cierre.';
  SErrorPreparacionArqueoNoValida =
    'El arqueo no está preparado para su grabación.';
  SErrorFormaPagoCajaUsada = 'La forma de pago %s tiene cobros o arqueos. ' +
    'Puede desactivarla para conservar su historial.';
  SErrorFormaPagoCajaDuplicada =
    'Ya existe la forma de pago %s. Elija otro código.';
  SErrorComisionFormaPagoNegativa =
    'El porcentaje de comisión debe ser cero o positivo.';
  SErrorRecepcionSinUnidades =
    'Indique alguna unidad recibida, deteriorada o perdida.';
  SErrorCargaTransitoModificada =
    'El saldo de la carga ha cambiado. Vuelva a abrir la recepción.';
  SErrorCantidadLineaStockTraspaso =
    'La cantidad de %s (%s) supera el stock del origen (%s).';
  SDetalleStockTraspasoInsuficiente =
    '  %s: pide %s, hay %s'#13#10;
  // FZ-ISSUE-1022
  SErrorNumeroTraspasoOcupado =
    'No hay número libre en la serie %s para el traspaso %s: ' +
    'revise su contador.';
  SAvisoTraspasoOcupado =
    'No se ha grabado el traspaso porque coincide con otra operación. ' +
    'Vuelva a intentar la grabación.';
  SAvisoDocumentoPropuestaModificado =
    'El documento de trabajo ha cambiado. Revise el reparto antes de ' +
    'confirmar la propuesta.';
  SAvisoPropuestaDesfasadaCerrada =
    'El documento de trabajo ha cambiado. Se ha cerrado la parte pendiente ' +
    'de la propuesta y se ha liberado su reserva. Revise el reparto.';
  SErrorEdicionSolicitudTraspasoNoAutorizada =
    'Solo un administrador puede modificar una solicitud del histórico.';
  SErrorAltaSolicitudTraspasoNoPermitida =
    'El histórico no permite crear solicitudes de traspaso.';
  SErrorBorradoSolicitudTraspasoNoPermitido =
    'El histórico no permite eliminar solicitudes de traspaso.';
  SErrorCampoSolicitudTraspasoNoEditable =
    'El campo %s no se puede modificar desde el histórico.';
  SDetalleCierreArqueoHist = 'Arqueo %s    Empresa %s    Tienda %s    Caja %s' +
    sLineBreak + 'Del %s al %s    Vendedor %s' +
    sLineBreak + 'Retirada %s    Fondo %s    Diferencia %s';
  STituloReabrirArqueo = 'Reabrir el último arqueo';
  SPedirMotivoReabrirArqueo = 'Motivo para reabrir el cierre %s';
  SPreguntaReabrirArqueo =
    '¿Reabrir el cierre %s de la tienda %s, caja %s? ' +
    'Se liberarán las operaciones, se eliminará el recuento y se ' +
    'anulará la retirada de este cierre. Deberá volver a cerrar la caja.';
  SInfoPulseCargarPagosCaja =
    'Seleccione los filtros y pulse Cargar para ver los pagos.';
  SInfoSinPagosCajaFiltros = 'No hay pagos para los filtros elegidos.';
  SCargandoPagosHistoricos = 'Cargando pagos de caja...';
  SAvisoSerieGenericaTraspaso =
    'Se ha usado la serie genérica %s. Revise las series de esta tienda ' +
    'y ejercicio en Empresas.';
  SCaptionGrabarTraspasoSinTicket = 'F11 Grabar sin ticket';
  SCaptionDenegarSolicitudTraspaso = 'F4 Denegar solicitud';
  SCaptionTotalExistenciasTraspaso = 'Total';
  SPreguntaJustificanteRecepcionTransito =
    '¿Desea el justificante de cada recepción con los artículos recibidos?';
  SCaptionDejarRestoTransito = 'Dejar el resto en tránsito';
  SInfoRecepcionParcialTransito =
    'Recepción parcial de %s. Operaciones %s. El resto sigue en tránsito.';
  SAvisoPermisoDesbloquearTransito =
    'Para devolver, cambiar el destino o dar por perdida una carga ' +
    'necesita el permiso caja.transito.desbloquear.';
  SSufijoAtajosVentanaTransito = '  (atajos de esta ventana)';
  SArqueoVentaRequiereRoot =
    'Para cambiar el importe de una venta con arqueo cerrado se necesita ' +
    'permiso root (administrador).';
  SArqueoVentaSustitutivaConfirmar =
    'La sustitutiva anula el ticket original, también su cobro, y ese ' +
    'ticket pertenece a un arqueo cerrado. Se borrará el cierre actual ' +
    '(%s) al guardar. Tendrá que realizar de nuevo el cierre de caja. ' +
    '¿Desea continuar?';
  SArqueoVentaConfirmar =
    'El importe económico de la venta cambia y pertenece a un arqueo ' +
    'cerrado. Se borrará el cierre actual (%s) al guardar. Tendrá que ' +
    'realizar de nuevo el cierre de caja. ¿Desea continuar?';
  SArqueoVentaSinConfirmar =
    'El arqueo cerrado ha cambiado o falta confirmar su eliminación. ' +
    'Vuelva a guardar y confirme que tendrá que repetir el cierre.';
  SCaptionNoServidaSolicitud = 'No servida';
  SCaptionGrabarArqueoSinJustificante =
    'Grabar Arqueo (F2)';
  SPreguntaGrabarArqueoCiego =
    'Se va a grabar el arqueo con los importes recontados.' + sLineBreak +
    'Periodo del %s al %s.' + sLineBreak +
    'Se cerrarán las operaciones pendientes del período indicado.' +
    sLineBreak + sLineBreak + '¿Desea continuar?';
  SInfoTiendaVaciaDepositos = 'En blanco incluye todas las tiendas';
  SCaptionTiendaOpcionalDepositos = 'Tienda (opcional)';
  SAvisoElegirCajaListadoVentas = 'Marque al menos una caja para el listado.';
  SAvisoRangoFechasListadoVentas =
    'La fecha final debe ser igual o posterior a la inicial.';
  SColumnaHoraOperacionVentas = 'Hora';
  STituloBuscarFiltroVentas = 'Buscar %s';
  SColumnaDescripcionFiltroVentas = 'Descripción';
  SColumnaCodigoArqueoFiltroVentas = 'Código de arqueo';
  SAvisoSinOpcionesFiltroVentas =
    'No hay valores disponibles para este filtro.';
  SAvisoAtributoInformeIncompleto =
    'Indique el nombre y el valor del atributo para aplicar ese filtro.';
  SAvisoClienteDepositoNoExiste = 'No existe el cliente %s. Revise el código.';
  SErrorCargaDepositosCliente =
    'No se pudieron cargar los depósitos de clientes.';
  SCobroParcialExtractoCaja =
    'COBRO PARCIAL';
  SCierreVentaExtractoCaja =
    'CIERRE EN VENTA';

implementation

uses
  System.SysUtils;

function MensajeErrorGuardarTicketCaja(const AMotivo: string): string;
var
  Motivo: string;
begin
  Motivo := TrimRight(AMotivo);
  if Motivo.EndsWith('.') then
    Delete(Motivo, Length(Motivo), 1);
  Result := Format(SErrorGuardarTicketCaja, [Motivo]);
end;

end.
