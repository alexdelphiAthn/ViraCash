{******************************************************************************}
{                                                                              }
{  Módulo:       inLibMsgFacturas                                              }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       29/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Mensajes de facturación, borradores, rectificación y tickets.             }
{******************************************************************************}
unit inLibMsgFacturas;

interface

function TituloColumnaProforma(const ACampo: string): string;
function EsCampoValorDocumento(const ACampo: string): Boolean;
function TextoTipoTraspaso(const ATipo: string): string;
function TextoValorDocumento(const ACampo, AValor: string): string;

resourcestring
  SAvisoErrorVencimientosAlConsolidar =
    'No se pudieron generar los vencimientos. Revise la forma de pago ' +
    'y vuelva a intentarlo en Efectos. %s';
  SAvisoAbonoTotalDevolucion =
    'La factura original tiene cobros por %.2f EUR. Se ha creado un efecto ' +
    'de devolución pendiente por ese importe.';
  SAvisoAbonoTotalCobroBloqueado =
    'La factura está abonada en su totalidad. No se puede registrar este ' +
    'cobro.';
  SPreguntaConsolidarSinEfectos =
    'La factura no tiene vencimientos y no quedará nada pendiente de ' +
    'cobro. Se crean con «Generar efectos», en la pestaña Efectos.' +
    #13#10 +
    '¿Consolidar sin vencimientos?';
  SAvisoFacturaConsolidadaSinEfectos =
    'La factura se ha consolidado sin vencimientos. Use «Generar ' +
    'efectos», en la pestaña Efectos, para crearlos.';
  SAvisoAbonoTotalCarteraResuelta =
    'Los efectos de esta factura se gestionan con el abono total. ' +
    'No se pueden volver a generar los vencimientos.';
  SEstadoDocumentoFacturada = 'Facturada';
  SProformaDesde =
    'Desde';
  SProformaHasta =
    'Hasta';
  SProformaEmpresaOrigen =
    'Empresa emisora';
  SProformaEmpresaDestino =
    'Empresa destino';
  SProformaModalidad =
    ' Modalidad ';
  SProformaModoVentas =
    'Ventas (VE): venta al contado sin cliente';
  SProformaModoTraspasos =
    'Traspasos (TA): borrador fiscal de Venta mayor';
  SProformaModoVendidos =
    'Traspasados y vendidos (TV): borrador fiscal de Venta mayor con lo ' +
    'vendido en destino';
  SProformaCargarVales =
    'Cargar vales: con TV, añade una propuesta no fiscal con los vales ' +
    'que emitió una empresa y canjeó la otra';
  SProformaGenerar =
    'Generar documentos';
  SProformaRefrescar =
    'Refrescar historial';
  SProformaImprimir =
    'Imprimir selección';
  SProformaConvertir =
    'Pasar a factura normal';
  SProformaAyuda =
    'Cada operación conserva su fecha e identificador. Las ventas ' +
    'rectificadas se incorporan como ajustes posteriores; en TV el ' +
    'periodo acota las ventas de la tienda, no los traspasos.';
  SProformaEmpresaA =
    'Empresa A';
  SProformaEmpresaB =
    'Empresa B';
  SProformaAyudaVales =
    'TV crea borradores fiscales con lo vendido en destino. «Cargar ' +
    'vales» crea además una propuesta no fiscal: la empresa que emitió ' +
    'los vales debe su importe a la empresa que los canjeó.';
  SProformaColTipo =
    'Tipo';
  SProformaColIdPeriodo =
    'Id. periodo';
  SProformaColEstadoPeriodo =
    'Estado periodo';
  SProformaColSerie =
    'Serie';
  SProformaColNumero =
    'Número';
  SProformaColFecha =
    'Fecha';
  SProformaColDesde =
    'Periodo desde';
  SProformaColHasta =
    'Periodo hasta';
  SProformaColEstado =
    'Estado';
  SProformaColOperaciones =
    'Operaciones';
  SProformaColAjustes =
    'Ajustes';
  SProformaColBase =
    'Base';
  SProformaColImpuestos =
    'Impuestos';
  SProformaColTotal =
    'Total';
  SEstadoDocumentoAbierta = 'ABIERTA';
  SEstadoDocumentoAbierto = 'ABIERTO';
  SEstadoDocumentoAplicado = 'APLICADO';
  SEstadoDocumentoBorrador = 'BORRADOR';
  SEstadoDocumentoRecibido = 'RECIBIDO';
  SEstadoDocumentoEntregado = 'ENTREGADO';
  SEstadoDocumentoConvertido = 'CONVERTIDO';
  SEstadoDocumentoCerrado = 'CERRADO';
  SEstadoPeriodoGenerado = 'GENERADO';
  SEstadoDocumentoCerrada = 'CERRADA';
  SEstadoDocumentoPendiente = 'PENDIENTE';
  SEstadoDocumentoRemesado = 'REMESADO';
  SEstadoDocumentoPagado = 'PAGADO';
  SEstadoDocumentoCobrado = 'COBRADO';
  SEstadoDocumentoConciliado = 'COMPENSADO';
  SEstadoDocumentoDevuelto = 'DEVUELTO';
  SEstadoDocumentoAnulado = 'ANULADO';
  SEstadoDocumentoEnviada = 'ENVIADA';
  SEstadoDocumentoCargada = 'CARGADA';
  SEstadoDocumentoParcial = 'PARCIAL';
  SEstadoValeRedimido = 'REDIMIDO';
  SEstadoValeCaducado = 'CADUCADO';
  SFaseFacturaSinVerifactu = 'Sin VERI*FACTU';
  SFaseFacturaVerifactuAceptada = 'VERI*FACTU aceptado';
  STipoFacturaNormal = 'NORMAL';
  STipoFacturaSimplificada = 'SIMPLIFICADA';
  STipoEfectoRecibo = 'Recibo domiciliado';
  STipoEfectoContado = 'Pago al contado';
  STipoEfectoTransferencia = 'Transferencia bancaria';
  STipoEfectoPagare = 'Pagaré';
  STipoEfectoConfirming = 'Confirming';
  // FZ-ISSUE-242: recalculo de la factura creada desde albaranes.
  SErrorRecalculoFacturaDesdeAlbaran =
    'No se pudieron recalcular los importes de la factura %s/%s ' +
    'creada desde el albarán: %s';
  SBotonAvisosReferenciasFactura = '&Avisos';
  SHintAvisosReferenciasFactura =
    'Ver los datos de referencia que ya no existen';
  STituloAvisosReferenciasFactura = 'Avisos de referencias - %s / %s';
  SErrorConsultarReferenciasFactura =
    'No se pudieron comprobar las referencias de la factura: %s';
  SAvisoReferenciasFacturaAusentes =
    'Datos de referencia que ya no existen. ' +
    'Se conservan los datos de la factura:';
  SReferenciaFacturaCliente = 'Cliente';
  SReferenciaFacturaFormaPago = 'Forma de pago';
  SReferenciaFacturaAlmacen = 'Almacén';
  SReferenciaFacturaArticulo = 'Artículo';
  SReferenciaFacturaSku = 'SKU';
  SReferenciaFacturaLinea = ' (línea %s)';
  SCaptionPaisClienteBorrador = 'País del cliente';
  SErrorLecturasFacturasNoRegistradas =
    'No se ha registrado el repositorio de lecturas de facturas.';
  SErrorRepositorioFacturaeNoRegistrado =
    'No se ha registrado el repositorio de Facturae.';
  SCliToTbl = 'Cliente: %s pasado correctamente a la tabla de ' +
                     'clientes';
  SEmpToTbl = 'Empresa: %s pasada correctamente a la tabla de '+
                     'empresas';
  SErrorEnviarTicketImpresora =
    'No se pudo enviar el ticket a la impresora "%s".' + sLineBreak +
    '%s' + sLineBreak + 'Se abrirá la vista previa.';
  SInfoTicketEnviadoImpresora =
    'Ticket enviado correctamente a: %s';
  SAvisoAlbaranFacturado =
    'No se puede borrar el albarán: ya está facturado. ' +
    'Borra o deshaz primero la factura vinculada.';
  SPreguntaBorrarClienteConFacturas =
    'El cliente tiene facturas emitidas,  ¿Desea realmente borrar el ' +
    'registro?';
  SPreguntaBorrarEmpresaConFacturas =
    'La empresa tiene facturas emitidas,  ¿Desea realmente borrar el ' +
    'registro?';
  SErrorOperacionSinIvaConCuota =
    'La operación no repercute IVA (intracomunitaria, ISP o exportación), ' +
    'pero la factura tiene IVA (%s). Revise el IVA o el tipo de operación.';
  SErrorCalcularBorradorDetalle =
    'Error al calcular borrador: %s';
  SErrorCalculoBorrador =
    'Error en cálculo de borrador: %s';
  SErrorTipoIvaFactura = 'Tipo de Iva incorrecto';
  SErrorBorrarBorradorFase =
    'El borrador está en fase %s: ya se ha lanzado a Verifactu y no puede ' +
    'borrarse. Use Anular registro fiscal o emita una rectificativa.';
  SPreguntaBorrarFactura =
    '¿Borrar el borrador %s / %s?' + sLineBreak +
    'Se eliminarán sus líneas, recibos/efectos y movimientos de stock.';
  SErrorBorrarBorradorEfectosCobrados =
    'El borrador tiene efectos de cobro cobrados, compensados o remesados. ' +
    'No puede borrarse.';
  SErrorInsertarLineasCabeceraFactura =
    'No se puede insertar líneas sin grabar primero la cabecera: %s';
  SErrorBorradorSinGrabarParaLineas =
    'Debe grabar primero el borrador antes de añadir líneas';
  SErrorSerieAlbaranOtraEmpresa =
    'La serie «%s» ya la usa otra empresa. Elija otra serie de factura.';
  SErrorSerieFacturaOtraEmpresa =
    'Esta serie es usada por otra empresa. Debe cambiar la serie ';
  SErrorRazonSocialEmpresaBorrador =
    'Debe escribir la razón social de la empresa del borrador';
  SErrorSerieBorradorObligatoria =
    'Debe seleccionar una serie del borrador';
  SErrorFechaBorradorObligatoria =
    'Debe indicar la fecha del borrador.';
  SErrorNifClienteFactura =
    'El NIF/CIF/NIE del cliente no es válido: %s';
  SErrorNifEmpresaFactura =
    'El NIF/CIF/NIE de la empresa no es válido: %s';
  SErrorFechaFacturaAnteriorSerie =
    'La fecha %s es anterior al ultimo borrador de la serie (%s). La ' +
    'numeración debe seguir orden cronologico.';
  SAvisoFechaBorradorFutura =
    'Aviso: la fecha del borrador es posterior a hoy.';
  SErrorFechaFacturarTicketAnteriorMinima =
    'La fecha de la factura no puede ser anterior al %s (primer dia del ' +
    'mismo trimestre del ejercicio anterior).';
  SErrorFechaFacturarTicketFutura =
    'La fecha de la factura no puede ser posterior a hoy.';
  SErrorFechaFacturarTicketAnteriorTicket =
    'La fecha de la factura no puede ser anterior a la del ticket (%s).';
  SErrorAsignarNumeroFactura =
    'No se ha podido asignar número a la factura (serie %s). Revise el ' +
    'contador de la serie.';
  SAvisoHuecoNumeracionFactura =
    'Aviso: hay un salto en la numeración de la serie %s. La ley exige ' +
    'numeración correlativa: el número o números que falten deben cubrirse.';
  SErrorCodigoFacturaeFormaPago =
    '%s no es un código Facturae válido para el campo Código Facturae de ' +
    'Formas de Pago. Use 01..19.';
  SErrorFacturaeFaltaCampo = '- Falta %s.';
  STextoNifParteFacturae = 'NIF de %s';
  STextoRazonSocialParteFacturae = 'razón social de %s';
  STextoDireccionParteFacturae = 'direccion de %s';
  STextoCodigoPostalParteFacturae = 'código postal de %s';
  STextoPoblacionParteFacturae = 'poblacion de %s';
  STextoProvinciaParteFacturae = 'provincia de %s';
  SErrorDocumentoFiscalParteFacturae = '- %s (%s).';
  SErrorFaltaCodigoDir3Facturae =
    '- Falta el código DIR3 de %s.';
  SErrorCodigoDir3LargoFacturae =
    '- El código DIR3 de %s supera 10 caracteres.';
  STextoEmpresaEmisoraFacturae = 'empresa emisora';
  STextoClienteFacturae = 'cliente';
  STextoOficinaContableFacturae = 'la oficina contable';
  STextoOrganoGestorFacturae = 'el organo gestor';
  STextoUnidadTramitadoraFacturae = 'la unidad tramitadora';
  SErrorNombrePersonaFisicaFacturae =
    '- Falta el nombre del cliente para emitir su eDoc.';
  SErrorApellidosPersonaFisicaFacturae =
    '- Faltan los apellidos del cliente para emitir su eDoc.';
  SErrorDatosEmisorPersonaFisicaFacturae =
    '- Falta el nombre o el primer apellido del emisor de la factura (%s).';
  STituloDatosEmisorFacturae = 'Datos del emisor de la factura';
  STextoPrimerApellidoEmisorFacturae = 'Primer apellido del emisor';
  SErrorCodigoPagoFacturaeInvalido =
    '- El código Facturae de la forma de pago debe estar entre 01 y 19.';
  SErrorFacturaeNoExiste =
    '- No existe la factura seleccionada.';
  SErrorFacturaeTipoVentaInvalido =
    '- El eDoc solo se emite desde venta mayor NORMAL.';
  SErrorFacturaeNoConsolidada =
    '- La factura debe estar consolidada antes de emitir eDoc.';
  SErrorFacturaeFechaOficialFaltante =
    '- Falta la fecha oficial de la factura.';
  SErrorLineaFacturaeSinDescripcion =
    '- La línea %s no tiene descripción.';
  SErrorLineaFacturaeCantidadCero =
    '- La línea %s tiene cantidad cero.';
  SErrorFacturaeSinLineas = '- La factura no tiene líneas.';
  SErrorBasesFacturaeNoCuadran =
    '- La suma de bases de líneas no cuadra con cabecera.';
  SErrorTotalesFacturaeNoCuadran =
    '- Los totales de cabecera no cuadran.';
  SErrorEmitirFacturae =
    'No se puede emitir eDoc Facturae:' + sLineBreak + '%s';
  SErrorCertificadoFacturaeNoConfigurado =
    'La empresa de la factura no tiene certificado configurado para firmar ' +
    'eDoc Facturae.';
  SErrorConexionFacturaeNoDisponible =
    'No hay conexión de base de datos para emitir eDoc.';
  SErrorFicheroSalidaFacturaeNoIndicado =
    'No se ha indicado el fichero de salida eDoc.';
  SErrorPorcentajeIvaFueraRango =
    'El porcentaje de IVA debe estar entre 0 y 100';
  SErrorPrecioFacturaNegativo =
    'Los precios no pueden ser negativos';
  SErrorAbrirImpresoraTicket =
    'No se pudo abrir la impresora: %s';
  SErrorIniciarDocumentoImpresora =
    'Error al iniciar documento';
  SErrorEscribirImpresora =
    'Error al escribir en impresora';
  SErrorLimiteDemoFacturas =
    'Límite DEMO.' + sLineBreak + sLineBreak +
    'Ya se han emitido %d facturas el día %s.' + sLineBreak +
    'El límite de la copia DEMO es %d facturas al día.' + sLineBreak +
    'Para activar el programa, pida la licencia a su distribuidor o al ' +
    'soporte de ViraCash.';
  SErrorPreviewTicketNoRegistrado =
    'No se ha registrado el previsualizador de tickets.';
  SErrorRecalcularTotalesFactura =
    'Error al recalcular totales de la factura: %s';
  SErrorFacturaWebserviceNoExiste =
    'No existe la factura %s\%s para enviarla al webservice.';
  SErrorFirmaFacturaRaizIncorrecta =
    '%s: la firma debe envolver RegistroAlta o RegistroAnulacion.';
  STextoRegistroFacturaIndice = 'registro %d';
  SFormatoEtiquetaFactura = 'Factura %s';
  SAvisoFacturaSinPeticionCompletaXml =
    'Factura %s: no incluye PeticionCompletaXml.';
  SErrorFacturaHashPeticionNoCoincide =
    'Factura %s: HashPeticionBase64 no coincide.';
  SErrorFacturaSinRegistroXmlFirmado =
    'Factura %s: falta RegistroXmlFirmado.';
  SErrorFacturaHashRegistroNoCoincide =
    'Factura %s: HashRegistroXmlBase64 no coincide.';
  SErrorFacturaGuardadaSinFirmaXml =
    'Factura %s: hay firma guardada pero el XML no firma.';
  SErrorFacturaSignatureValueNoCoincide =
    'Factura %s: SignatureValue no coincide.';
  STextoFacturacion = 'Facturacion';
  SErrorFicheroFacturacionNoExiste =
    'No existe el fichero de facturacion: %s';
  SErrorFicheroFacturacionRaizIncorrecta =
    'El fichero de facturacion no tiene la raiz esperada.';
  SErrorFicheroFacturacionVacio =
    'El fichero de facturacion no contiene registros.';
  SErrorVerificarFacturacion =
    'No se pudo verificar facturacion: %s';
  SErrorFacturaRequisitosFiscalesNoExiste =
    'No existe la factura %s\%s para validar sus requisitos fiscales.';
  SErrorColumnasFirmaFacturacionNoDisponibles =
    'Faltan columnas de firma en fza_facturas_consolidaciones. Aplique ' +
    'el script DESARROLLOS EN CURSO\verifactu_registros_firmados.sql.';
  SErrorFacturaExtranjeraSinNifIva =
    'La factura %s %s\%s a cliente extranjero requiere el NIF-IVA del ' +
    'destinatario.';
  SErrorFacturaSinNifClienteValido =
    'La factura %s %s\%s requiere un NIF de cliente válido y tiene "%s"';
  SInfoBorradorFacturaCreado =
    'Borrador creado: %s / %s';
  SErrorCrearBorradorFactura =
    'No se pudo crear el borrador.';
  SPreguntaBorrarMovimientosTicketAnulado =
    '¿Desea borrar también los movimientos de almacén asociados al ticket ' +
    '%s\%s?' + sLineBreak +
    'Se revertirá el stock de sus líneas.';
  SPreguntaMovimientosRectificativaSustitutiva =
    '¿Qué desea hacer con los movimientos de almacén de la factura ' +
    'original %s\%s?' + sLineBreak + sLineBreak +
    'Eliminar originales: se revierte su stock y se generan los ' +
    'movimientos de la nueva rectificativa.' + sLineBreak +
    'Mantener originales: se conserva el stock actual y la nueva ' +
    'rectificativa no genera movimientos adicionales.';
  SErrorFacturarTicketRequiereSimplificado =
    'Solo se crea un borrador normal desde un borrador SIMPLIFICADO ' +
    '(ticket).';
  SErrorOrigenCanjeNoDisponible =
    'El documento no está disponible para el canje. Seleccione un ticket ' +
    'o una rectificativa simplificada (R5) consolidada y pendiente de canje.';
  SErrorRetirarOrigenConCanje =
    'Primero cancele la factura de canje %s. Después podrá borrar o anular ' +
    'el documento de origen.';
  SInfoBorradorSustitucionTicketCreado =
    'Creado el borrador %s\%s en sustitución del ticket %s\%s en modo ' +
    'fiscal %s (F3).';
  SErrorRectificarRectificativa =
    'No se puede rectificar una rectificativa.';
  // Rectificativas de venta mayor (por diferencias / por sustitución)
  SNombreTipoVerifactuR1 =
    'R1 - Error fundado en derecho y art. 80 Uno, Dos y Seis LIVA';
  SNombreTipoVerifactuR2 =
    'R2 - Art. 80 Tres LIVA (concurso de acreedores)';
  SNombreTipoVerifactuR3 =
    'R3 - Art. 80 Cuatro LIVA (crédito incobrable)';
  SNombreTipoVerifactuR4 =
    'R4 - Resto de causas';
  SNombreTipoVerifactuR5 =
    'R5 - Rectificativa de factura simplificada';
  SErrorRectificarFaseNoEmitida =
    'La factura %s\%s no está emitida fiscalmente (fase %s): no se ' +
    'puede rectificar.';
  SErrorRectificativaPendienteExistente =
    'La factura %s\%s ya tiene una rectificativa en BORRADOR: ' +
    'consolídela o bórrela antes de crear otra.';
  SErrorRectificativaSerieObligatoria =
    'Indique la serie del nuevo documento.';
  SErrorRectificativaFechaObligatoria =
    'Indique la fecha del nuevo documento.';
  SErrorRectificativaMotivoObligatorio =
    'Indique el motivo de la rectificación.';
  SErrorRectificativaTipoVerifactuInvalido =
    'El tipo VERI*FACTU "%s" no es válido para rectificar la factura ' +
    '%s\%s.';
  SInfoRectificativaCreadaEmitida =
    'Rectificativa %s\%s creada y emitida en modo fiscal %s.';
  SInfoRectificativaCreadaBorrador =
    'Rectificativa %s\%s creada en BORRADOR. Revise cabecera y líneas ' +
    'y pulse Consolidar para emitirla; la original quedará RECTIFICADA ' +
    'en ese momento.';
  SInfoDuplicadoCreadoEmitido =
    'Borrador %s\%s creado y emitido en modo fiscal %s.';
  // Subsanación del registro fiscal de venta mayor (fase SUBSANACION)
  SCaptionSubsanarRegistro = 'Subsanar registro';
  SCaptionRegistrarSubsanacion = 'Registrar subsanación';
  SErrorSubsanacionSinVerifactu =
    'En modo SIN VERIFACTU la factura se corrige directamente: no hay ' +
    'registro fiscal que subsanar.';
  SErrorSubsanacionSoloVentaMayor =
    'La subsanación del registro sólo está disponible para facturas de ' +
    'venta mayor.';
  SErrorSubsanacionYaIniciada =
    'La factura %s\%s ya está en subsanación: regístrela o cancélela.';
  SErrorSubsanacionFaseNoAdmitida =
    'La factura %s\%s está en fase %s: sólo se subsana una factura con ' +
    'registro fiscal aceptado (VERIFACTU_OK o NOVERIFACTU_OK).';
  SErrorSubsanacionRegistroNoAceptado =
    'La factura %s\%s no tiene un registro fiscal aceptado y ' +
    'encadenado (estado %s).';
  SErrorSubsanacionFacturaColaActiva =
    'La factura %s\%s tiene un envío fiscal en estado %s. Espere a que ' +
    'termine o resuélvalo antes de subsanar.';
  SErrorSubsanacionConRectificativa =
    'La factura %s\%s ya está rectificada por %s\%s: corrija la ' +
    'rectificativa o emita otra.';
  SErrorSubsanacionNoIniciada =
    'La factura %s\%s no está en subsanación.';
  SErrorSubsanacionMotivoObligatorio =
    'Indique el motivo de la subsanación.';
  SErrorSubsanacionEstructuraLineas =
    'En subsanación no se añaden ni borran líneas: sólo se corrigen ' +
    'cantidades y precios. Para otros cambios emita una rectificativa.';
  SErrorSubsanacionLineaCampoFijo =
    'El campo %s está bloqueado durante la subsanación. Si la línea ' +
    'de la factura emitida es incorrecta, emita una rectificativa.';
  SErrorCancelarSubsanacionConCambios =
    'La factura %s\%s ya no coincide con el registro aceptado por la ' +
    'AEAT (%s).' + sLineBreak + sLineBreak +
    'No se puede cancelar la subsanación: regístrela, o deje la factura ' +
    'como estaba y vuelva a cancelar.';
  SDetalleSubsanacionImporte = 'importe %s; registrado %s';
  SAvisoUsoSubsanacion =
    'Use «Subsanar» solo si el error está en el registro fiscal.' +
    sLineBreak + sLineBreak +
    'Si solo se equivocó en la forma de pago, corrija el cobro. ' +
    'Ese cambio no se comunica por VERI*FACTU.' + sLineBreak + sLineBreak +
    'Si la factura o el ticket emitido tiene un error en el precio, ' +
    'las cantidades, el descuento, el IVA o los datos fiscales del cliente, ' +
    'emita una factura rectificativa.';
  SPreguntaAbrirCorreccionCobro =
    '¿Abrir la operación para corregir la forma de pago?';
  SPreguntaCorregirImportesRegistro =
    'La factura y el registro fiscal tienen importes distintos.' +
    sLineBreak + '%s' + sLineBreak + sLineBreak +
    'Si la factura emitida es correcta, pulse Sí para corregir solo el ' +
    'registro fiscal con los datos de esa factura.' + sLineBreak +
    'Si los importes están mal en la factura emitida, cancele y emita ' +
    'una factura rectificativa. Pulse No para ver las demás opciones.';
  SErrorCorreccionImportesRegistroCambio =
    'La diferencia de importes ha cambiado. Vuelva a revisar la factura.';
  SErrorCorreccionImportesOperacionPendiente =
    'Finalice la operación pendiente antes de corregir el registro fiscal.';
  SDetalleSubsanacionCuota = 'cuota %s; registrada %s';
  SDetalleSubsanacionDestinatario = 'destinatario %s; registrado %s';
  SErrorFacturaSinAlmacenStock =
    'La factura %s/%s mueve stock pero la línea %s no tiene almacén ' +
    'y la cabecera tampoco. Indique el almacén en la cabecera y ' +
    'vuelva a consolidar.';
  SErrorSubsanacionCabeceraSoloCliente =
    'En subsanación sólo se corrigen los datos del cliente de la ' +
    'cabecera; el campo %s no se puede cambiar.';
  SErrorAccionFiscalEnSubsanacion =
    'La factura %s\%s está en subsanación: regístrela o cancélela ' +
    'antes de %s.';
  SPreguntaIniciarSubsanacionFactura =
    '¿Abrir la factura %s\%s para subsanar su registro fiscal?' +
    sLineBreak + sLineBreak +
    'Revise los datos del cliente contra la factura original. Las líneas ' +
    'y los importes quedan bloqueados.';
  SInfoSubsanacionFacturaIniciada =
    'Factura %s\%s en subsanación. Corrija los datos, grabe y pulse ' +
    '"Registrar subsanación".';
  STituloMotivoSubsanacionFactura = 'Registrar subsanación';
  SCaptionMotivoSubsanacionFactura = 'Motivo de la subsanación';
  SInfoSubsanacionFacturaEncolada =
    'Subsanación de %s\%s encolada: el hilo Verifactu enviará el ' +
    'registro corregido en el próximo ciclo.';
  SInfoSubsanacionFacturaNoVerifactu =
    'Subsanación de %s\%s registrada y firmada en NO VERI*FACTU.';
  SPreguntaCancelarSubsanacionFactura =
    '¿Cancelar la subsanación de %s\%s sin registrarla? La factura ' +
    'vuelve a su fase de registro.';
  SPreguntaCancelarSubsanacionConCambios =
    'Hay cambios grabados en %s\%s desde que se inició la ' +
    'subsanación. Si cancela, la factura quedará distinta del registro ' +
    'enviado a la AEAT; lo correcto es registrar la subsanación.' +
    sLineBreak + '¿Cancelar de todas formas?';
  SErrorOperacionSinTicket =
    'Esta operación no tiene ticket asociado.';
  SAvisoLimiteRegistrosFacturaSimplificada =
    'La selección cargaría %s registros, demasiados para mostrarlos de una ' +
    'vez.' + sLineBreak +
    'Acota los filtros (años / almacenes) y vuelve a intentarlo.';
  SErrorBorradorVentaMayorNoSeleccionado =
    'Seleccione un borrador de venta mayor.';
  SErrorGuardarAntesEmitirEdoc =
    'Guarde los cambios antes de emitir el eDoc.';
  SErrorPersonaFisicaEdocSinDatos =
    'El cliente tiene NIF/NIE de persona física.' + sLineBreak +
    'Rellene nombre y apellidos en Parámetros eDoc antes de emitir.';
  SInfoEdocEmitido =
    'eDoc emitido correctamente:' + sLineBreak + '%s';
  SPreguntaReemplazarCobros =
    'Hay %s creados, ¿desea reemplazarlos?';
  STituloMensajeAdvertencia = 'Mensaje Advertencia';
  SInfoGeneracionCobrosCancelada =
    'Generación de %s cancelada.';
  SInfoEfectosCobroGenerados =
    'Generados %d efecto(s) de cobro.';
  SAvisoEfectosCobroNoGenerados =
    'No se generaron efectos. Revisa que el borrador tenga forma de pago y ' +
    'total, y que no tenga efectos cobrados o remesados.';
  SErrorGenerarEfectosCobroSinBorrador =
    'No hay borrador activo o no se pudieron generar efectos.';
  SInfoVerifactuUrlNoDisponible =
    'Esta factura todavía no tiene la dirección de validación de '
    + 'Verifactu.';
  SAvisoSinPagosCajaFactura =
    'Este borrador no tiene pagos de caja registrados.';
  SAvisoBorradorPendienteImpresionFiscal =
    'El borrador está pendiente: use el botón Consolidar antes de ' +
    'imprimirlo en este modo fiscal.';
  SErrorGuardarFacturaAntesImprimir =
    'No se pudo guardar la factura antes de imprimir: %s';
  SErrorFacturasFiltradasVacias =
    'No hay facturas en el resultado filtrado.';
  SErrorCambiosPendientesProcesarFiltradas =
    'Guarde o cancele los cambios de la factura antes de procesar ' +
    'el resultado filtrado.';
  SErrorServicioLoteImpresionFacturas =
    'No está disponible el servicio de impresión por lotes.';
  SErrorLoteImpresionFacturas =
    'La impresión por lotes se detuvo tras enviar %d de %d facturas.' +
    sLineBreak + '%s';
  SInfoLoteImpresionFacturas =
    'Impresión por lotes finalizada.' + sLineBreak +
    'Facturas enviadas: %d.' + sLineBreak +
    'Omitidas por no estar consolidadas: %d.';
  SErrorGuardarTrabajoLote =
    'No se pudo generar trabajo_lote.txt: %s';
  SInfoTrabajoLoteGuardado =
    'Resultado guardado en:' + sLineBreak + '%s';
  SInfoEfectoMarcadoDevuelto =
    'Efecto marcado como devuelto.';
  SErrorMarcarEfectoDevuelto =
    'No se pudo marcar el efecto como devuelto.';
  SInfoEfectoMarcadoPendiente =
    'Efecto marcado como pendiente.';
  SErrorMarcarEfectoPendiente =
    'No se pudo marcar el efecto como pendiente.';
  SErrorEfectoSinImportePendiente =
    'El efecto seleccionado no tiene importe pendiente.';
  SErrorBorradorListaNoSeleccionado =
    'Seleccione un borrador en la lista.';
  SErrorBorradorNoCerradoAccionFiscal =
    'El borrador %s\%s aún no está cerrado fiscalmente: no se puede %s.';
  SPreguntaAccionFiscalBorrador =
    '¿%s fiscalmente el borrador %s\%s?';
  SErrorBorradorYaLanzadoFiscalmente =
    'El borrador %s\%s ya se lanzó fiscalmente (fase %s).';
  SErrorBorradorSinLineasLanzar =
    'El borrador no tiene líneas: no se puede lanzar.';
  SErrorBorradorNormalSinNif =
    'Un borrador NORMAL necesita el NIF del cliente para el registro ' +
    'fiscal. Complete los datos del cliente.';
  SPreguntaLanzarBorradorFiscal =
    '¿Lanzar fiscalmente el borrador %s\%s? Dejará de estar en borrador y ' +
    'de ser editable.';
  SErrorBorradorConsolidadoNoReabrible =
    'El borrador %s\%s ya está consolidado en la AEAT: no puede volver a ' +
    'borrador. Use Anular fiscal o emita una rectificativa.';
  SInfoBorradorYaEnBorrador =
    'El borrador ya está en BORRADOR.';
  SPreguntaDevolverBorrador =
    '¿Devolver a BORRADOR el documento %s\%s y anular su envío pendiente ' +
    'a la AEAT?';
  SErrorAltaAeatAceptadaNoReabrible =
    'El alta ya fue aceptada por la AEAT: no se puede volver a borrador. ' +
    'Use Anular fiscal o emita una rectificativa.';
  SErrorBorradorEnProcesoNoReabrible =
    'El hilo Verifactu está enviando este borrador ahora mismo. Espere unos ' +
    'segundos y vuelva a intentarlo.';
  SInfoBorradorReabierto =
    'Borrador %s\%s de nuevo en BORRADOR. Corrija los datos (si el error ' +
    'es de la empresa, arréglelo en Empresas y use "Dar de Alta o ' +
    'Actualizar Empresa" en la pestaña Datos Empresa Emisora para ' +
    'refrescar la copia del borrador) y pulse Consolidar para relanzarla.';
  SPreguntaGrabarFacturaVentaSinSku =
    'Las líneas %s tienen artículos con variaciones sin SKU asignado. ' +
    '¿Grabar de todas formas?';
  SErrorCompletarDatosBorrador =
    'Debe completar los datos del borrador: %s';
  SErrorEmpresaProveedorFacturacionNoIndicados =
    'Indica empresa y proveedor.';
  SPreguntaFacturarTodosAlbaranesListados =
    'No has marcado albaranes (Ctrl/Mayus+clic para elegir).' + sLineBreak +
    'Crear borrador con TODOS los listados?';
  STipoSimplificadaAlbaran =
    'Factura simplificada (hasta 3.000 EUR)';
  SErrorEfectivoFacturaAlbaran =
    'Las operaciones de 1.000 EUR o mas no admiten pago en efectivo. ' +
    'Seleccione una forma de pago distinta.';
  SErrorImporteSimplificadaAlbaran =
    'La factura simplificada debe tener un importe entre 0 y %s EUR.';
  SErrorSerieSimplificadaAlbaran =
    'Seleccione una serie de facturas simplificadas de la empresa.';
  SErrorAlbaranSinPendientesFacturacion =
    'El albarán no tiene líneas pendientes o no admite facturación.';
  SErrorAlbaranEnBorrador =
    'El albarán %s/%s ya está incluido en el borrador %s/%s.';
  SEstadoAlbaranEnBorrador = 'EN BORRADOR';
  SInfoBorradoresGenerados =
    'Proceso finalizado. Borradores generados: %d.';
  SErrorAlbaranYaFacturadoEn =
    'El albarán %s/%s ya está facturado en %s/%s.';
  SErrorAlbaranNoDisponibleFacturacion =
    'El albarán %s/%s ya no está disponible para facturar.';
  SInfoLoteAlbaranesSinBorradores =
    'No se ha generado ningún borrador de esta selección.';
  SErrorClienteFacturarTicketNoExiste =
    'El cliente seleccionado no existe.';
  SErrorFacturaNoEditable =
    'La factura está cerrada y no admite cambios.';
  SErrorRazonSocialFacturarTicketObligatoria =
    'La F3 necesita la razón social del cliente.';
  SErrorDocumentoFiscalFacturarTicketNoValido =
    'El NIF/CIF/NIE del cliente no es válido: ';
  SErrorCrearBorradorFacturarTicket =
    'No se pudo crear el borrador: ticket o cliente no encontrados.';
  SErrorFechaTicketSerieNoValida =
    'No se puede grabar el ticket en la serie "%s".' + sLineBreak +
    'El último ticket de esa serie tiene fecha %s, posterior a la fecha de ' +
    'caja %s.' + sLineBreak +
    'Cambie la serie para emitir un ticket con esta fecha.';
  // R03 - Diálogos de rectificativa en consulta de operaciones
  STituloTipoRectificativa = 'Tipo de rectificativa';
  SCaptionPorDiferencias = 'Por diferencias';
  SCaptionSustitutiva = 'Sustitutiva';
  STituloMovimientosAlmacen = 'Movimientos de almacén';
  SCaptionEliminarOriginales = 'Eliminar originales';
  SCaptionMantenerOriginales = 'Mantener originales';
  // R05 - Terminología efectos/recibos y pestañas de borrador
  SCaptionTabEfectos = '&3_Efectos';
  SCaptionGenerarEfectos = 'Generar efectos';
  SCaptionImprimirEfecto = 'Imprimir &recibo';
  // FZ-ISSUE-102.14: recibo impreso de los efectos de venta mayor.
  SCaptionEfectoReciboEfectos = 'Borrador y efectos';
  SCaptionEfectosSeleccionadosReciboEfectos =
    'Imprimir los efectos seleccionados (un recibo por página)';
  SCaptionTodosEfectosReciboEfectos =
    'Imprimir todos los efectos de este borrador';
  SCaptionEfectoPendiente = '&Pendiente';
  SCaptionEfectoCobrado = '&Cobrado';
  SCaptionEfectoDevuelto = '&Devuelto';
  SCaptionColNroBorradorEfecto = 'Nro Borrador Efecto';
  SCaptionColSerieBorradorEfecto = 'Serie Borrador Efecto';
  SCaptionColEfecto = 'Efecto';
  SCaptionColTotalEfecto = 'Total efecto';
  SCaptionColEstadoEfecto = 'Estado efecto';
  SCaptionColFechaEmisionEfecto = 'Fecha emisión efecto';
  SCaptionColFechaCobroEfecto = 'Fecha cobro';
  SCaptionColReferenciaEfecto = 'Referencia';
  SCaptionTabRecibos = '&3_Recibos';
  SCaptionGenerarRecibos = 'Generar &Recibo/s';
  SCaptionImprimirRecibo = 'Imprimir &Recibo';
  SCaptionReciboEmitido = '&Emitido';
  SCaptionReciboPagado = '&Pagado';
  SCaptionReciboDevuelto = '&Devuelto';
  SCaptionColNroBorradorRecibo = 'Nro Borrador Recibo';
  SCaptionColSerieBorradorRecibo = 'Serie Borrador Recibo';
  SCaptionColNroPlazo = 'Nro Plazo';
  SCaptionColTotalRecibo = 'Total Recibo';
  SCaptionColEstadoRecibo = 'Estado Recibo';
  SCaptionColFechaExpedicionRecibo = 'Fecha Expedición Recibo';
  SCaptionColFechaPagoRecibo = 'Fecha Pago Recibo';
  SCaptionColLocalidadExpedicionRecibo = 'Localidad Expedición';
  SCaptionEfectosCobroPlural = 'efectos de cobro';
  SCaptionRecibosPlural = 'recibos';
  SCaptionTabLineasBorradorSku = '&1_Lineas de Borrador [SKU]';
  SCaptionTabLineasBorradorDesglose =
    '&1_Lineas de Borrador [Desglose]';
  SCaptionTabLineasBorradorTallasHoriz =
    '&1_Lineas de Borrador [Tallas horiz.]';
  STituloEmitirEDoc = 'Emitir eDoc';
  SCaptionFiltroFacturae =
    'Facturae firmado (*.xsig)|*.xsig|XML (*.xml)|*.xml';
  SCaptionCargandoBorradores = 'Cargando borradores...';
  SCaptionCargandoBorradoresProgreso = 'Cargando borradores: %s / %s';
  // R09 - Facturación de albaranes por fechas
  SCaptionCreandoBorradoresAlbaranes =
    'Creando borradores de %d albaranes...';
  SCaptionGeneradosBorradores = 'Generados %d borradores';
  // R10 - Informe de efectos de pago
  SCaptionGrupoFecha = ' Fecha ';
  SCaptionFechaDocumento = 'Documento';
  SCaptionFechaValor = 'Valor';
  SCaptionFechaVencimiento = 'Vencimiento';
  SCaptionGrupoSituacion = ' Situación ';
  SCaptionSituacionPagados = 'Pagados';
  SCaptionSituacionImpagados = 'Impagados';
  SCaptionSituacionPendientes = 'Pendientes';
  SCaptionSituacionTodos = 'Todos';
  SCaptionNumEfectoDesde = 'Nº efecto desde:';
  SCaptionNumEfectoHasta = 'Nº efecto hasta:';
  SCaptionMostrarSoloTotales = 'Mostrar sólo totales';
  // R11 - Selección de banco de empresa
  SCaptionCuentaEmpresaPagoEfectos =
    'Cuenta de la empresa para el PAGO (cargo) de los efectos:';
  SCaptionCuentaEmpresaCobroRecibos =
    'Cuenta de la empresa para el COBRO (ingreso) de los recibos:';
  // R15 - Exportación de factura a Excel
  SCaptionHojaFactura = 'Factura %s';
  // Fase 2 - Persistencia de operaciones de facturas tras contrato
  SErrorPersistenciaFacturasNoRegistrada =
    'La persistencia de operaciones de facturas no está registrada.';
  // FZ-ISSUE-358
  SErrorContadorRecibidaInterna =
    'No se pudo obtener número para la factura recibida (serie %s, ' +
    'empresa %s).';
  SErrorConfiguracionRecibidaInterna =
    'No se puede consolidar: la empresa destino %s necesita una serie ' +
    'de factura de compra y un contador FP activo (serie: %s). ' +
    'Revise Empresas > Series y Contadores antes de emitir.';
  SCaptionRegistrarRecibidasPendientes = 'Registrar recibidas pendientes';
  SInfoRecibidaInternaRegistrada =
    'Factura recibida registrada en la empresa %s: %s/%s.';
  SInfoRecibidaInternaYaExistia =
    'La factura recibida ya estaba registrada en la empresa %s: %s/%s.';
  SComentarioRecibidaInterna =
    'Factura interna recibida de la empresa %s (%s).';
  SComentarioCosteRecibidaInterna =
    'Género facturado por %s € y recibido en el traspaso a un coste de ' +
    '%s €. La diferencia, %s €, no cambia el coste ni el precio medio.';
  SInfoPagoRecibidaInterna =
    'Queda pendiente en Efectos de pago.';
  SAvisoPagoRecibidaInternaNoCreado =
    'No se pudo crear su efecto de pago: %s';
  SCabeceraCosteFacturasInternas =
    'Facturado frente al coste con el que entró el género. La factura no ' +
    'cambia ese coste ni el precio medio:';
  SLineaCosteFacturaInterna =
    '%s -> %s  %s/%s  facturado %s  coste %s  diferencia %s';
  SCaptionSaldoEmpresas =
    'Saldo entre empresas';
  SCabeceraSaldoEmpresas =
    'Lo que se deben las empresas %s y %s por los documentos del %s al %s.';
  STituloSaldoFacturas =
    'Facturas entre empresas pendientes de pago:';
  STituloSaldoVales =
    'Vales emitidos por una empresa y canjeados en la otra, sin facturar:';
  STituloSaldoEfectivo =
    'Efectivo devuelto o cobrado por cuenta de la otra empresa:';
  SLineaSaldoEmpresas =
    '%s  %s  %s debe %s € a %s';
  SInfoSaldoEmpresasNada =
    'Nada pendiente.';
  STotalSaldoEmpresa =
    'En total, %s debe %s € a %s.';
  SResultadoSaldoEmpresas =
    'Resultado: %s debe %s € a %s.';
  SResultadoSaldoEmpresasCero =
    'Resultado: ninguna empresa debe dinero a la otra.';
  STituloSaldoTraspasos =
    'Género traspasado sin facturar (no está en el saldo):';
  SLineaSaldoTraspasos =
    'De %s a %s. Operaciones: %d. Unidades: %s.';
  SNotaSaldoEfectivo =
    'Estos movimientos de efectivo no se marcan como pagados. Elija un ' +
    'periodo que no incluya los que ya se hayan liquidado.';
  SCaptionBotonCuadreFacturasInternas =
    'Cuadre facturas internas';
  STituloCuadreFacturasInternas =
    'Cuadre de facturas internas';
  SCabeceraCuadreFacturasInternas =
    'Facturas internas consolidadas del %s al %s, frente a la ' +
    'factura recibida de la empresa destino.';
  SLineaCuadreFacturaInterna =
    '%s  %s/%s  %s  emitida %s  recibida %s  %s';
  STotalCuadrePareja =
    'Total %s: emitido %s, recibido %s, diferencia %s';
  SEstadoCuadreOk =
    'OK';
  SEstadoCuadreSinRecibida =
    'SIN RECIBIDA';
  SEstadoCuadreDiferencia =
    'DIFERENCIA %s';
  SInfoCuadreSinFacturasInternas =
    'No hay facturas internas consolidadas en el periodo.';
  SResumenCuadreFacturasInternas =
    '%d facturas internas; %d sin recibida o con diferencia.';
  // FZ-ISSUE-389
  SPreguntaRegistrarRecibidasPendientes =
    'Hay %d facturas internas sin factura recibida en la empresa ' +
    'destino. ¿Registrarlas ahora?';
  STituloRecibidasRegistradas =
    'Facturas recibidas registradas';
  SAvisoRecibidaInternaNoRegistrada =
    'La factura se ha consolidado, pero no se pudo registrar la ' +
    'factura recibida en la empresa destino:' + sLineBreak + '%s' +
    sLineBreak + 'Revise la configuración y use Registrar recibidas ' +
    'pendientes en el cuadre de facturas internas.';
resourcestring
  SCaptionColumnaFacturaNumero =
    'Nro Línea';
  SCaptionColumnaFacturaVendedor =
    'Vendedor';
  SCaptionColumnaFacturaCodigo =
    'Código';
  SCaptionColumnaFacturaVariacion =
    'Variación';
  SCaptionColumnaFacturaCodigoFamilia =
    'Código Familia';
  SCaptionColumnaFacturaNombreFamilia =
    'Nombre Familia';
  SCaptionColumnaFacturaProveedorPrincipal =
    'Proveedor Principal';
  SCaptionColumnaFacturaCodigoProveedor =
    'Código Proveedor';
  SCaptionColumnaFacturaNombreProveedor =
    'Razón Social Proveedor';
  SCaptionColumnaFacturaCoste =
    'Precio Coste';
  SCaptionColumnaFacturaDescripcion =
    'Descripción';
  SCaptionColumnaFacturaCantidad =
    'Cantidad';
  SCaptionColumnaFacturaPrecioSalida =
    'Precio Salida';
  SCaptionColumnaFacturaPorcentajeDto =
    '% Dto';
  SCaptionColumnaFacturaImporteDto =
    'Menos Dto';
  SCaptionColumnaFacturaPrecioSinIva =
    'Precio Ud. sin IVA';
  SCaptionColumnaFacturaImpuestosIncluidos =
    'ImpIncl';
  SCaptionColumnaFacturaTipoIva =
    'Tipo de IVA';
  SCaptionColumnaFacturaPorcentajeIva =
    '% IVA';
  SCaptionColumnaFacturaPrecioConIva =
    'Precio Ud. con IVA';
  SCaptionColumnaFacturaTotalConIva =
    'Total con IVA';
  SCaptionColumnaFacturaTotalSinIva =
    'Total Sin IVA';
  SCaptionColumnaFacturaFechaEntrega =
    'Fecha Entrega';

  STipoDocumentoTrabajoGeneral = 'General';
  SDireccionDocumentoEnviada = 'Enviada';
  SDireccionDocumentoRecibida = 'Recibida';
  STipoSolicitudManual = 'Manual';
  SEstadoDocumentoCreado = 'Creado';
  SEstadoDocumentoEnviado = 'Enviado';
  SEstadoDocumentoArchivado = 'Archivado';
  SEstadoDocumentoImportado = 'Importado';

resourcestring
  SFacturacionSimplificadosTitulo =
    'Facturación de borradores simplificados';
  SFacturacionSimplificadosAviso =
    'Seleccione empresa, cliente y período cerrado. Antes de emitir ' +
    'podrá revisar todos los tickets y su desglose.';
  SFacturacionSimplificadosPeriodicidad =
    'Periodicidad';
  SFacturacionSimplificadosMensual =
    'Mensual';
  SFacturacionSimplificadosTrimestral =
    'Trimestral';
  SFacturacionSimplificadosMes =
    'Mes del período';
  SFacturacionSimplificadosAnyo =
    'Año';
  SFacturacionSimplificadosPeriodoInvalido =
    'Indica un mes y un año válidos.';
  SFacturacionSimplificadosPeriodoAbierto =
    'Selecciona un período ya cerrado.';
  SFacturacionSimplificadosFechaInvalida =
    'La fecha de factura debe estar entre el cierre del período y hoy.';
  SFacturacionSimplificadosSinTickets =
    'El cliente no tiene tickets pendientes de facturar en este período ' +
    'para la empresa seleccionada.';
  SFacturacionSimplificadosRevision =
    'Revisión de borradores simplificados';
  SFacturacionSimplificadosEmitir =
    'Emitir factura';
  SFacturacionSimplificadosCancelar =
    'Cancelar';
  SFacturacionSimplificadosCliente =
    'Cliente:';
  SFacturacionSimplificadosPeriodo =
    'Período: %s - %s';
  SFacturacionSimplificadosFecha =
    'Fecha de factura:';
  SFacturacionSimplificadosTicket =
    'Ticket %s/%s - %s';
  SFacturacionSimplificadosTotalTicket =
    'Ticket %s/%s    %s    Total: %s';
  SFacturacionSimplificadosTotal =
    '%d tickets. Total factura: %s';
  SErrorTicketPeriodo =
    'El ticket %s/%s ha cambiado o ya no se puede facturar. Vuelve a ' +
    'revisar el período.';
  SErrorTicketsIncompatibles =
    'Los tickets tienen condiciones fiscales diferentes. Deben ' +
    'facturarse por separado.';
  SErrorEsquemaFacturacionSimplificados =
    'La facturación agrupada necesita actualizar la base de datos. No ' +
    'se ha emitido ninguna factura.';
  SErrorLineasFacturacionSimplificados =
    'El desglose supera las 9999 líneas. Selecciona un período menor.';
  SDesgloseCobrosTicketFactura = 'Desglose de cobros del ticket (%s)';
  SSinCobrosRegistradosTicketFactura = 'Sin cobros registrados';
  SComentarioFacturacionSimplificados =
    'Factura en sustitución de %d tickets. Período: %s - %s.';
  SEventoFacturacionSimplificados =
    'Facturación de borradores simplificados: %d tickets, período %s - ' +
    '%s';

resourcestring
  SFacturacionSimplificadosBuscar =
    'Buscar tickets sin cliente';
  SFacturacionSimplificadosRetirar =
    'Retirar ticket';
  SFacturacionSimplificadosSinCandidatos =
    'No hay más tickets sin cliente identificado en este período.';
  SFacturacionSimplificadosOtroTrimestre =
    'La factura y todos sus tickets deben pertenecer al mismo trimestre ' +
    'y ejercicio. Mezclarlos descompensa la declaración trimestral de ' +
    'IVA. Revisa la fecha de factura y el período seleccionado.';

resourcestring
  SErrorMaxTicketsFacturaF3 =
    'Una factura F3 admite como máximo %d tickets. ' +
    'Retira tickets de la selección antes de emitir.';

resourcestring
  SFacturacionPrestamosTitulo =
    'Préstamos pendientes (se facturan aparte como venta nueva y quedan ' +
    'cobrados):';
  SFacturacionPrestamosLinea =
    'Préstamo %s    %s x %s    Total: %s';
  SFacturacionPrestamosAnticipo =
    '    Anticipo ya entregado: %s';
  SFacturacionPrestamosTotal =
    '%d préstamos. Total factura: %s';
  SFacturacionPrestamosRetirar =
    'Retirar préstamo';
  SFacturacionPrestamosSeleccion =
    'Préstamos del período';
  SFacturacionPrestamosEmitidas =
    'Facturas emitidas:%s';
  SFacturacionPrestamosFacturaTickets =
    '%s  %s/%s: tickets (sustitución F3)';
  SFacturacionPrestamosFacturaPrestamos =
    '%s  %s/%s: préstamos (venta F1, cobrada)';
  SFacturacionPrestamosErrorSegunda =
    'La factura de los tickets %s/%s se ha emitido, pero la de los ' +
    'préstamos no: %s';
  SErrorPrestamoPeriodo =
    'El préstamo %s ha cambiado o ya no está pendiente. Vuelve a ' +
    'revisar el período.';
  SErrorPrestamosSinAlmacenDeposito =
    'La empresa %s no tiene almacén de depósitos: no se pueden facturar ' +
    'sus préstamos.';
  SComentarioFacturacionPrestamos =
    'Factura de %d préstamos cobrados. Período: %s - %s.';
  SEventoFacturacionPrestamos =
    'Facturación de préstamos: %d préstamos, período %s - %s';


  // Textos de interfaz y validación revisados en noviembre de 2026.
  STextoFaltaElResolverDeArticulosFacturas =
    'Falta el resolver de artículos';
  STextoLosServiciosDeFacturaNoEstanConfiguradosFacturas =
    'Los servicios de factura no están configurados';
  STextoFaltaLaTransaccionDeBorradoFacturas =
    'Falta la transaccion de borrado.';
  STextoAlmacenFacturas =
    'Almacén';
  STextoDescripcionFacturas =
    'Descripción';
  STextoModeloFacturas =
    'Modelo';
  STextoFamiliaFacturas =
    'Familia';
  STextoProveedorFacturas =
    'Proveedor';
  STextoTemporadaFacturas =
    'Temporada';
  STextoStockFacturas =
    'Stock';
  STextoCantidadFacturas =
    'Cantidad';
  STextoOrigenFacturas =
    'Origen';
  STextoInstanteStockFacturas =
    'Instante stock';
  STextoElPresupuestoPerteneceAVentasFacturas =
    'El presupuesto pertenece a ventas.';
  STextoLaDevolucionDeVentaSeRepresentaMedianteFacturas =
    'La devolución de venta se representa mediante factura ' +
    'rectificativa.';
  STextoNifInvalidoFormatoEsperado12345678aFacturas =
    'NIF inválido. Revise los ocho dígitos y la letra de control.';
  SLetraNifIncorrecta =
    'La letra de control del NIF no corresponde al número indicado.';
  STextoNieInvalidoFormatoEsperadoX1234567aFacturas =
    'NIE inválido. Revise el número y la letra de control.';
  STextoCifInvalidoFormatoEsperadoA12345674Facturas =
    'CIF inválido. Revise el número y el carácter de control.';
  STextoNifNieOCifVacioONoFacturas =
    'NIF, NIE o CIF vacío o no reconocido: ';
  STextoSinFotoFacturas =
    'Sin foto';
  STextoDocumentoDeTrabajoFacturas =
    'DOCUMENTO DE TRABAJO';
  STextoIdFacturas =
    'ID:';
  STextoTituloFacturas =
    'Título:';
  STextoTipoFacturas =
    'Tipo:';
  STextoEstadoFacturas =
    'Estado:';
  STextoPropietarioFacturas =
    'Propietario:';
  STextoEmpresaFacturas =
    'Empresa:';
  STextoAlmacenFacturas2 =
    'Almacén:';
  STextoFechaFacturas =
    'Fecha:';
  STextoLineaFacturas =
    'Línea';
  STextoArticuloFacturas =
    'Artículo';
  STextoSkuFacturas =
    'SKU';
  STextoDescripcionArticuloFacturas =
    'Descripción artículo';
  STextoTarifaFacturas =
    'Tarifa';
  STextoPrecioTarifaFacturas =
    'Precio tarifa';
  STextoDescripcionUnidadFacturas =
    'Descripción unidad';
  STextoDocumentoDeTrabajoFacturas2 =
    'Documento de trabajo';
  STextoFacturaSimplificadaFacturas =
    'FACTURA SIMPLIFICADA';
  STextoFacturaRectificativaFacturas =
    'FACTURA RECTIFICATIVA';
  STextoFacturaProformaFacturas =
    'FACTURA PROFORMA';
  STextoNifFacturas =
    'NIF: ';
  STextoFechaFacturas2 =
    'Fecha: ';
  STextoNumeroFacturas =
    'Número: ';
  STextoPrecioFacturas =
    'Precio';
  STextoIvaFacturas =
    '% IVA';
  STextoTotalFacturas =
    'Total';
  STextoBaseImponibleFacturas =
    'Base Imponible';
  STextoTipoIvaFacturas =
    'Tipo IVA';
  STextoCuotaIvaFacturas =
    'Cuota IVA';
  STextoReFacturas =
    '% RE';
  STextoTotalReFacturas =
    'Total RE';
  STextoTotalBaseImponibleFacturas =
    'Total Base Imponible:';
  STextoTotalImpuestosIvaReFacturas =
    'Total Impuestos (IVA+RE):';
  STextoTotalAPagarFacturas =
    'TOTAL A PAGAR:';
  STextoFormaDePagoFacturas =
    'Forma de Pago:';
  STextoProveedorNoEncontradoFacturas =
    ' - (proveedor no encontrado)';
  STextoVariacionFacturas =
    'Variación';
  STextoTallasFacturas =
    'Tallas';
  STextoDetalleFacturas =
    'Detalle';
  STextoUnidadFacturas =
    'Unidad';
  STextoIvaFacturas2 =
    'IVA %';
  STextoPrecioAntesDelDescuentoFacturas =
    'Precio antes del descuento';
  STextoDescuentoFacturas =
    'Descuento %';
  STextoSerieFacturas =
    'Serie';
  STextoNumeroFacturas2 =
    'Número';
  STextoFechaFacturas3 =
    'Fecha';
  STextoEmpresaFacturas2 =
    'Empresa';
  STextoNifEmpresaFacturas =
    'NIF empresa';
  STextoDireccionEmpresaFacturas =
    'Dirección empresa';
  STextoClienteProveedorFacturas =
    'Cliente / proveedor';
  STextoNifTerceroFacturas =
    'NIF tercero';
  STextoDireccionTerceroFacturas =
    'Dirección tercero';
  STextoFormaDePagoFacturas2 =
    'Forma de pago';
  STextoValidezFacturas =
    'Validez';
  STextoBaseImponibleFacturas2 =
    'Base imponible';
  STextoIvaFacturas3 =
    'IVA';
  STextoRecargoFacturas =
    'Recargo';
  STextoRetencionFacturas =
    'Retención';
  STextoNotasFacturas =
    'Notas';
  STextoTipoDeIvaFacturas =
    'Tipo de IVA';
  STextoRecargoFacturas2 =
    'Recargo %';
  STextoCuotaRecargoFacturas =
    'Cuota recargo';
  STextoBeneficiarioDelPagoFacturas =
    'BENEFICIARIO DEL PAGO:';
  STextoRecibiElBeneficiarioFacturas =
    'RECIBÍ, EL BENEFICIARIO';
  STextoFacturaFacturas =
    'Factura';
  STextoPlazoFacturas =
    'Plazo';
  STextoEstadoFacturas2 =
    'Estado';
  STextoCodigoTerceroFacturas =
    'Código tercero';
  STextoNombreTerceroFacturas =
    'Nombre tercero';
  STextoDireccionFacturas =
    'Dirección';
  STextoCodigoPostalFacturas =
    'Código postal';
  STextoPoblacionFacturas =
    'Población';
  STextoProvinciaFacturas =
    'Provincia';
  STextoIbanFacturas =
    'IBAN';
  STextoExpedicionFacturas =
    'Expedición';
  STextoVencimientoFacturas =
    'Vencimiento';
  STextoImporteFacturas =
    'Importe';
  STextoTotalesPorTerceroFacturas =
    'Totales por tercero';
  STextoSelectDeLineasSinFromFacturas =
    'SELECT de líneas sin FROM';
  SCabeceraBorradoresInternos =
    'Facturas internas en borrador (sin emitir; no entran en el ' +
    'cuadre):';
  SLineaBorradorInterno =
    '%s -> %s  %s/%s  %s  importe %s';
  SResumenBorradoresInternos =
    'Borradores sin consolidar: %d, por un total de %s.';
  SDescripcionProformaValesDeuda =
    'Propuesta de vales %s/%s: la empresa %s debe %s € a la ' +
    'empresa %s.' + sLineBreak +
    'Vales canjeados: %d; en sentido inverso: %d.' + sLineBreak +
    'Las devoluciones pagadas en efectivo por cuenta de la otra ' +
    'empresa no se incluyen: están en «Conciliación de efectivo».';
  SValorTarifaVariacionPorcentual =
    'Variación % (− para rebaja)';
  SValorTarifaFinalMantieneSalida =
    'Final (mantiene salida)';
  STipoTraspasoMismaEmpresa =
    'TR (misma empresa)';
  STipoTraspasoEntreEmpresas =
    'TA (entre empresas)';
  SPreguntaEmitirFacturaSinVerifactu =
    '¿Emitir la factura %s\%s? Dejará de ser un borrador y ya no se ' +
    'podrá editar. En modo SIN VERIFACTU no se envía nada a la AEAT.';
  SCaptionCabeceraFacturaEmitida =
    '&Cabecera Factura ';
  SCaptionNumeroFacturaEmitida =
    'Nro Factura';
  SCaptionSerieFacturaEmitida =
    'Serie Factura';
  SCaptionTipoFacturaEmitida =
    'Tipo Factura';
  SCaptionVendedorFacturaEmitida =
    'Vendedor Factura';
  SCaptionFaseFacturaEmitida =
    'Fase Factura';
  SCaptionFacturaEstaEmitida =
    'La factura está emitida';
  SCaptionTabLineasFacturaSku =
    '&1_Lineas de Factura [SKU]';
  SCaptionTabLineasFacturaDesglose =
    '&1_Lineas de Factura [Desglose]';
  SCaptionTabLineasFacturaTallasHoriz =
    '&1_Lineas de Factura [Tallas horiz.]';
  SCaptionTabLineasFactura =
    '&1_Lineas de Factura';
  SCaptionConciliacionEfectivoCaja = 'Conciliación de efectivo';
  SConciliacionCajaSoloConsulta = 'Consulta de movimientos no facturables.';
  SConciliacionCabeceraPeriodo = 'Período del %s al %s';
  SConciliacionCabeceraEmpresas = 'Empresa origen %s · Empresa destino %s';
  SErrorConciliacionCajaEmpresas =
    'Seleccione dos empresas distintas y un periodo válido.';
  SInfoConciliacionCajaVacia =
    'No hay compensaciones de efectivo entre estas empresas en el periodo.';
  SAyudaEmisoraTraspasoVendido =
    'TV: emite la empresa de origen por lo vendido en destino. ' +
    'La propuesta de vales la emite la empresa con saldo a favor.';
  SPreguntaGenerarProformaVenta =
    'VE agrupa únicamente la venta al contado sin cliente. Los tickets ' +
    'con cliente o NIF quedan fuera de esta proforma interna. ' +
    'No declarará IVA ni VeriFactu. ¿Desea continuar?';
  SPreguntaGenerarFacturaTraspaso =
    'Se generarán borradores de facturas normales por los traspasos TA. ' +
    'El IVA y VeriFactu se declararán al consolidarlos en Venta mayor. ' +
    '¿Desea continuar?';
  SPreguntaGenerarFacturaTraspasoVendido =
    'Se generarán borradores de facturas normales sólo por las unidades ' +
    'traspasadas que la tienda destino ya ha vendido dentro del periodo. ' +
    'Lo devuelto en la tienda se resta de lo facturado. ¿Desea continuar?';
  SPreguntaGenerarProformaVales =
    'Se creará una propuesta no fiscal entre las dos empresas. Los vales ' +
    'recogidos por la empresa %0:s y emitidos por la %1:s suman; los ' +
    'recogidos por la %1:s y emitidos por la %0:s restan.';
  SPreguntaConvertirProformaVales =
    'Se creará un borrador de factura normal por el saldo neto de esta ' +
    'propuesta. Revise su tratamiento fiscal antes de consolidarlo. ' +
    '¿Desea continuar?';
  SInfoSeleccionarProformaVales =
    'Seleccione una propuesta de vales para convertirla.';
  SInfoFacturaValesGenerada =
    'Borrador de factura normal creado: %s.';
  SInfoSinOperacionesFacturacionCaja =
    'No hay operaciones ni ajustes pendientes para el periodo indicado.';
  SInfoResultadoFacturacionCaja =
    'Documentos generados: %d. Operaciones incluidas: %d. Ajustes: %d.';
  SInfoSeleccionarProformaCaja =
    'Debe seleccionar una proforma de venta para imprimirla.';
  SInfoImprimirFacturaTraspaso =
    'Las facturas de traspasos TA se imprimen desde Venta mayor.';
  SInfoPeriodoFacturacionCajaSinDocumento =
    'El registro de periodo seleccionado no tiene un documento imprimible.';
  SErrorReferenciaProformaCajaInvalida =
    'No se ha podido identificar la proforma seleccionada.';
  SErrorCargaHistorialFacturasProforma =
    'No se ha podido cargar el historial de documentos y periodos: ' +
    'la lista vacía no significa que no haya nada facturado.' +
    sLineBreak + sLineBreak + '%s';
  SErrorEsquemaFacturasProforma =
    'Falta aplicar a la base de datos, en este orden:' + sLineBreak +
    '%s' + sLineBreak + sLineBreak + 'Error de la consulta: %s';
  SAvisoPeriodoFacturacionCajaDuplicado =
    'Ya existe un registro con el mismo periodo, ámbito empresarial ' +
    'y modalidad.';
  SAvisoPeriodoFacturacionCajaSolapado =
    'El periodo indicado se solapa con otro registro de facturación.';
  SInfoIdempotenciaFacturacionCaja =
    'Las operaciones e ítems ya vinculados no volverán a facturarse.';
  SPreguntaContinuarPeriodoFacturacionCaja =
    '¿Desea revisar igualmente las operaciones pendientes y continuar?';
  STituloValoracionTraspasos =
    'Valoración de los traspasos a facturar';
  STextoValoracionTraspasos =
    'Los traspasos no pueden facturarse al precio de compra. Elija la base ' +
    '(PMP de la empresa emisora o precio de última compra), indique el ' +
    'porcentaje y simule: las líneas marcadas se facturarán al precio ' +
    'simulado y el resto a su precio base. Si cancela no se genera ' +
    'ninguna factura.';
  SCaptionGenerarConPreciosValorados =
    'Generar facturas con estos precios';
  SCaptionUnidadesValoracionTraspasos = 'Unidades';
  SCaptionPrecioBaseValoracionTraspasos = 'PMP empresa';
  SCaptionPrecioValoradoValoracionTraspasos = 'Precio valorado';
  STituloInformeValoracionTraspasos =
    'Valoración simulada de traspasos';
  SFormatoIdentificacionValoracionTraspasos =
    'Traspasos de %s a %s del %s al %s';
  SInfoValoracionTraspasosCancelada =
    'Generación cancelada: no se ha facturado ningún traspaso.';
  STituloValoracionTraspasosVendidos =
    'Valoración de lo traspasado y vendido';
  STextoValoracionTraspasosVendidos =
    'Cada línea son las unidades que la tienda destino ha vendido de un ' +
    'traspaso y que todavía no se le han facturado. Elija la base (PMP de ' +
    'la empresa emisora o precio de última compra), indique el porcentaje y ' +
    'simule: las líneas marcadas se facturarán al precio simulado y el ' +
    'resto a su precio base. Si cancela no se genera ninguna factura.';
  SCaptionUnidadesValoracionTraspasosVendidos = 'Uds. vendidas';
  STituloInformeValoracionTraspasosVendidos =
    'Valoración simulada de lo traspasado y vendido';
  SFormatoIdentificacionValoracionTraspasosVendidos =
    'Traspasado y vendido de %s en %s del %s al %s';
  SErrorEmpresaSinClienteTraspasos =
    'La empresa %s no tiene cliente de traspasos (o ya no existe). ' +
    'Elíjalo o créelo en su ficha de Empresas, pestaña Más datos, con ' +
    '"Crear cliente de traspaso entre empresas".';
  SErrorTotalesFacturaTraspaso =
    'No se pudieron calcular los totales de la factura %s/%s: %s';
  SErrorGeneracionProformaDuplicada =
    'Ya existe una generación con el mismo periodo y modalidad.';
  SErrorPeriodoGeneracionProformaSolapado =
    'El periodo se solapa con una generación anterior.';
  SErrorSerieFacturaCajaNoDisponible =
    'No existe una serie FC NORMAL activa para la empresa %s.';
  SErrorNumeroFacturaCajaExistente =
    'Ya existe la factura %s/%s.';
  SErrorCabeceraProformaCajaNoCreada =
    'No se pudo crear la cabecera de la proforma de caja.';
  SDescripcionProformaCajaGenerada =
    'Proforma %s/%s generada con %d operaciones. Ajustes incluidos %d.';
  SProformaConUnaOperacion =
    'Proforma %s/%s generada con 1 operación. Ajustes incluidos %d.';
  SProformaSinCandidatas = 'No hay ventas ni ajustes pendientes.';
  SExcluidasCliente =
    'VE solo incluye venta al contado sin cliente. ' +
    'Tickets del período excluidos por cliente o NIF (%d).';
  SErrorFacturaTaDemasiadasLineas =
    'La factura TA de %s/%s tendría %d líneas; el máximo es 9999.';
  SErrorOperacionesTaSinLineas =
    'Las operaciones TA reservadas no tienen líneas activas.';
  SErrorCantidadLineasTaNoCoincide =
    'Se esperaban %d líneas TA y se han generado %d.';
  SErrorFacturaTaNoCreada =
    'No se pudo crear la factura TA de la empresa %s.';
  SDescripcionBorradoresFacturasTaGenerados =
    '%d borradores de facturas TA con %d operaciones.';
  SErrorLineasTaSinValorar =
    'Hay %d líneas de traspasos pendientes sin valorar (traspasos nuevos o ' +
    'modificados desde la simulación). Vuelva a pulsar Generar para ' +
    'valorarlas con las cifras actuales.';
  SErrorLineasTvSinValorar =
    'Hay %d traspasos con unidades vendidas sin valorar (ventas o traspasos ' +
    'nuevos desde la simulación). Vuelva a pulsar Generar para valorarlos ' +
    'con las cifras actuales.';
  SComentarioFacturaTraspaso =
    'Factura interna TA. Periodo %s a %s';
  SComentarioFacturaTraspasoVendido =
    'Factura interna TV: traspasado y vendido en destino. Periodo %s a %s';
  SPrefijoDevolucionFacturaTraspasoVendido =
    'DEVOLUCIÓN: ';
  SDescripcionFacturasTraspasoVendidoGeneradas =
    '%d borradores de facturas TV con %d operaciones de traspaso y %d ' +
    'ajustes por devolución.';
  // FZ-ISSUE-368
  SAvisoGeneracionParcialFacturacionCaja =
    'Generación incompleta: se crearon %d facturas, pero el proceso se ' +
    'detuvo%s:' + sLineBreak + '%s' + sLineBreak + sLineBreak +
    'El periodo queda como PARCIAL. Corrija la causa y vuelva a generar ' +
    'el mismo periodo: sólo se facturará lo que falta.';
  SAlmacenGeneracionParcialFacturacionCaja = ' en el almacén %s';
  SAvisoTvNegativaNoFacturada =
    'Almacén %s: no se crea la factura TV porque en el periodo sólo hay ' +
    'devoluciones de lo ya facturado (neto %s). Amplíe el periodo para ' +
    'compensarlas con ventas posteriores o emita una rectificativa de la ' +
    'factura original.';
  SErrorProformaValesNoDisponible =
    'La propuesta de vales no existe o ya se convirtió en factura.';
  SErrorProformaValesSinSaldo =
    'El saldo neto es cero. No hay importe que pasar a factura.';
  SErrorFacturaValesDemasiadasLineas =
    'La propuesta contiene más de 9999 vales y no cabe en una factura.';
  SErrorFacturaValesSinCliente =
    'La empresa destinataria no tiene un cliente de traspasos válido.';
  SErrorFacturaValesNoCreada =
    'No se pudo crear el borrador de factura de vales.';
  SErrorFacturaValesLineas =
    'No se han podido trasladar todos los vales a la factura.';
  SErrorTotalesFacturaVales =
    'El total de las líneas no coincide con el saldo neto de los vales. ' +
    'No se ha convertido la propuesta.';
  SComentarioFacturaVales =
    'Compensación de vales entre empresas. Propuesta %s/%s.';
  SLibroIvaRepercutido = 'IVA repercutido (ventas)';
  SLibroIvaSoportado = 'IVA soportado (compras)';
  SPeriodoIvaEjercicio = 'Ejercicio completo';
  SPeriodoIvaTrimestre = '%dT - %s trimestre';
  SPeriodoIvaOrdinal1 = '1.er';
  SPeriodoIvaOrdinal2 = '2.º';
  SPeriodoIvaOrdinal3 = '3.er';
  SPeriodoIvaOrdinal4 = '4.º';
  SPeriodoIvaEnero = 'Enero';
  SPeriodoIvaFebrero = 'Febrero';
  SPeriodoIvaMarzo = 'Marzo';
  SPeriodoIvaAbril = 'Abril';
  SPeriodoIvaMayo = 'Mayo';
  SPeriodoIvaJunio = 'Junio';
  SPeriodoIvaJulio = 'Julio';
  SPeriodoIvaAgosto = 'Agosto';
  SPeriodoIvaSeptiembre = 'Septiembre';
  SPeriodoIvaOctubre = 'Octubre';
  SPeriodoIvaNoviembre = 'Noviembre';
  SPeriodoIvaDiciembre = 'Diciembre';
  SNombreHojaLibrosIva = 'Libros de IVA';
  SNombreHojaResumenLibrosIva = 'Resumen por tipo';
  STituloLibrosIva = 'LIBROS DE IVA';
  STituloResumenLibrosIva = 'LIBROS DE IVA - RESUMEN POR TIPO';
  STituloFacturasExpedidas = 'LIBRO DE FACTURAS EXPEDIDAS';
  STituloResumenFacturasExpedidas = 'RESUMEN POR TIPO DE FACTURA E IVA';
  SClienteExpedidas = 'Cliente';
  SRectificaExpedidas = 'Rectifica a';
  STotalGeneralExpedidas = 'TOTAL GENERAL';
  SEtiquetaPeriodoHojaLibrosIva = 'Periodo:';
  SEtiquetaHastaLibrosIva = 'a';
  SColFechaLibrosIva = 'Fecha';
  SColDocumentoLibrosIva = 'Factura';
  SColTipoDocLibrosIva = 'Tipo';
  SColNifLibrosIva = 'NIF';
  SColNombreLibrosIva = 'Cliente / proveedor';
  SColDocExternoLibrosIva = 'Nº factura proveedor';
  SColTipoIvaLibrosIva = 'Tramo';
  SColPorcIvaLibrosIva = '% IVA';
  SColBaseLibrosIva = 'Base imponible';
  SColCuotaIvaLibrosIva = 'Cuota IVA';
  SColPorcReLibrosIva = '% RE';
  SColCuotaReLibrosIva = 'Cuota RE';
  SColTotalLibrosIva = 'Total';
  SColBaseInversionLibrosIva = 'Base bienes de inversión';
  SColIvaInversionLibrosIva = 'IVA bienes de inversión';
  SColEmpresaLibrosIva = 'Empresa';
  SColLibroLibrosIva = 'Libro';
  SColDocumentosLibrosIva = 'Facturas';
  SSinDatosLibrosIva = 'Sin facturas en el periodo';
  SFormatoBloqueLibrosIva = '%s %s - %s';
  SFormatoTotalLibrosIva = 'TOTAL %s';
  SFormatoTotalResumenLibrosIva = 'TOTAL %s %s';
  SNombreHojaLiquidacionLibrosIva = 'Liquidación';
  STituloLiquidacionLibrosIva = 'LIBROS DE IVA - LIQUIDACIÓN';
  SColRazonSocialLibrosIva = 'Razón social';
  SColIvaRepercutidoLibrosIva = 'IVA repercutido';
  SColReRepercutidoLibrosIva = 'RE repercutido';
  SColIvaSoportadoLibrosIva = 'IVA soportado';
  SColReSoportadoLibrosIva = 'RE soportado';
  SColIvaDeducibleLibrosIva = 'IVA deducible';
  SColResultadoLibrosIva = 'Resultado';
  SColObservacionLibrosIva = 'Observaciones';
  SObservacionRecargoLibrosIva =
    'Recargo de equivalencia: sin liquidación; el IVA y el recargo ' +
    'soportados no son deducibles';
  SObservacionIngresarLibrosIva = 'A ingresar';
  SObservacionCompensarLibrosIva = 'A compensar o devolver';
  SErrorRepositorioFacturacionCajaNoDisponible =
    'No está disponible el repositorio de facturación de caja.';
  SErrorPeriodoFacturacionCajaObligatorio =
    'Debe indicar las fechas inicial y final del periodo.';
  SErrorPeriodoFacturacionCajaInvalido =
    'La fecha inicial no puede ser posterior a la fecha final.';
  SErrorEmpresaOrigenFacturacionCajaObligatoria =
    'Debe seleccionar una empresa emisora.';
  SErrorEmpresaDestinoFacturacionCajaObligatoria =
    'Debe seleccionar una empresa destino.';
  SErrorEmpresasTraspasoFacturacionCajaIguales =
    'La empresa emisora y la empresa destino deben ser distintas.';
  SErrorUsuarioFacturacionCajaObligatorio =
    'No se ha podido identificar al usuario que genera los documentos.';
  SErrorModalidadFacturacionCajaInvalida =
    'La modalidad de facturación de caja no es válida.';
  SIdProformaNoValido =
    'No se ha indicado una proforma interna válida para imprimir.';
  SFormatoNombreArchivoProforma =
    'Proforma_%s_%s_%s';
  SEstadoDocumentoEmitida =
    'EMITIDA';
  STipoFacturaRectificativa =
    'RECTIFICATIVA';
  STipoFacturaCompra =
    'COMPRA';
  STituloSaldoBorradores =
    'Borradores sin consolidar (no están en el saldo):';
  SAvisoEfectosBorradorProtegidos =
    'No se puede cambiar el cobro del borrador mientras tenga efectos ' +
    'que no se pueden reemplazar. Revise la pestaña Efectos.';
  SPreguntaRetirarEfectosBorrador =
    'Este cambio deja obsoletos los efectos de cobro pendientes. ' +
    'Si guarda, se retirarán. Puede volver a generarlos desde la ' +
    'pestaña Efectos. ¿Desea guardar el cambio?';
  STituloSeleccionarCarpetaFacturas = 'Seleccione una carpeta';
  SResumenCorreosLoteFacturas =
    'Emails enviados: %d. Sin email: %d. Errores de envío: %d.';
  SErrorPrepararCarpetaTrabajoLoteFacturas =
    'No se puede preparar la carpeta "%s".';
  STituloBuscarClientesBorradoresFactura =
    'Búsqueda de Clientes en Borradores';
  STituloBuscarEmpresasBorradoresFactura =
    'Búsqueda de Empresas en Borradores';
  SAvisoEfectoCobradoAPendiente = 'El efecto ya tiene un cobro registrado. ' +
    'Márquelo primero como Devuelto y después como Pendiente.';
  SAvisoEfectoCobroNoDisponible =
    'No se puede registrar el cobro. El efecto puede ' +
    'haberse eliminado o haber cambiado de estado. Revise la cartera ' +
    'actualizada.';
  STituloRegistrarCobroEfectoFactura =
    'Efecto %d - vto %s - pendiente %.2f';
  STituloBuscarArticulosLineasBorradoresFactura =
    'Búsqueda de Artículos en Líneas de Borradores';
  SErrorNumeroFacturaTicketExistente =
    'Ya existe la factura %s/%s.';
  SErrorTicketConIvaClienteExento =
    'El ticket %s/%s ya se emitió con IVA. No se puede canjear por una ' +
    'factura exenta con el mismo importe. Revise la venta original.';
  SAvisoCanjeTicket =
    'Se emitirá una factura en sustitución del ticket %s.';
  SConfirmarCanjeSinVencimientos =
    'La factura se emitirá sin vencimientos. Si el ticket ya está ' +
    'cobrado, elija una forma de pago al contado para evitar crear ' +
    'cobros pendientes.' + sLineBreak +
    '' + sLineBreak +
    'Si queda pendiente la factura completa, puede registrar sus ' +
    'vencimientos en Ventas Mayor > Borradores > Efectos > Generar ' +
    'efectos.' + sLineBreak +
    '' + sLineBreak +
    '';
  SInfoFacturaCanjeEmitida =
    'Se ha emitido la factura %s\%s en sustitución del ticket %s\%s en ' +
    'modo fiscal %s (F3).';
  SAvisoSinPrestamosRevision =
    'No hay préstamos que retirar de esta revisión.';
  SPreguntaEmitirFacturaCanje =
    '¿Desea emitir la factura ahora?';
  SPreguntaImprimirFacturaCanje =
    '¿Desea imprimir la factura?';
  SResumenCanjeTicket =
    'Se emitirá una factura en sustitución del ticket %s.' + sLineBreak +
    'Cliente  %s - %s' + sLineBreak +
    'NIF  %s' + sLineBreak +
    'Importe  %s' + sLineBreak +
    'Serie  %s    Fecha  %s' + sLineBreak +
    '' + sLineBreak +
    '';
  SInfoTotalUnTicket =
    '1 ticket. Total factura: %s';
  SErrorFacturaNoEnviadaCorreo =
    'No se pudo enviar la factura por correo electrónico.';
  SErrorPdfTemporalCorreoFactura =
    'No se pudo generar el PDF temporal para enviar la factura por ' +
    'correo electrónico.';
  SErrorServicioCorreoFacturaNoDisponible =
    'No está disponible el servicio de envío de facturas por correo.';
  SInfoFacturaEnviadaCorreo =
    'Factura enviada por correo electrónico a %s.';
  SEstadoDocumentoGenerada =
    'GENERADA';
  SRotuloPagaderoEnReciboCompra =
    'PAGADERO EN:';
  SCaptionCodigoFormaPagoCobros =
    'Código forma de pago';

implementation

uses
  inLibMsgCaja,
  System.SysUtils, inLibMsgArticulos;

function EsCampoEstadoDocumento(const ACampo: string): Boolean;
begin
  Result := SameText(ACampo, 'ESTADO_FACC') or
    SameText(ACampo, 'ESTADO_PEDC') or
    SameText(ACampo, 'ESTADO_ALBC') or
    SameText(ACampo, 'ESTADO_SES') or
    SameText(ACampo, 'ESTADO_PED') or
    SameText(ACampo, 'ESTADO_ALB') or
    SameText(ACampo, 'ESTADO_VISIBLE_ALB') or
    SameText(ACampo, 'ESTADO_VISIBLE_ALBC') or
    SameText(ACampo, 'ESTADO_DTR') or
    SameText(ACampo, 'ESTADO') or
    SameText(ACampo, 'ESTADO_PRE') or
    SameText(ACampo, 'ESTADO_INV') or
    SameText(ACampo, 'ESTADO_EFV') or
    SameText(ACampo, 'ESTADO_EFEC') or
    SameText(ACampo, 'ESTADO_EFECTO') or
    SameText(ACampo, 'ESTADO_REMV') or
    SameText(ACampo, 'ESTADO_REMC') or
    SameText(ACampo, 'ESTADO_DOCUMENTO') or
    SameText(ACampo, 'ESTADO_PERIODO') or
    SameText(ACampo, 'ESTADO_DEP') or
    SameText(ACampo, 'ESTADO_VL');
end;

function TituloColumnaProforma(const ACampo: string): string;
begin
  Result := ACampo;
  if ACampo = 'TIPO_DOCUMENTO' then
    Result := SProformaColTipo
  else if ACampo = 'ID_PERIODO' then
    Result := SProformaColIdPeriodo
  else if ACampo = 'ESTADO_PERIODO' then
    Result := SProformaColEstadoPeriodo
  else if ACampo = 'SERIE_DOCUMENTO' then
    Result := SProformaColSerie
  else if ACampo = 'NUMERO_DOCUMENTO' then
    Result := SProformaColNumero
  else if ACampo = 'FECHA_DOCUMENTO' then
    Result := SProformaColFecha
  else if ACampo = 'FECHA_DESDE' then
    Result := SProformaColDesde
  else if ACampo = 'FECHA_HASTA' then
    Result := SProformaColHasta
  else if ACampo = 'EMPRESA_ORIGEN' then
    Result := SProformaEmpresaOrigen
  else if ACampo = 'EMPRESA_DESTINO' then
    Result := SProformaEmpresaDestino
  else if ACampo = 'ESTADO_DOCUMENTO' then
    Result := SProformaColEstado
  else if ACampo = 'CANTIDAD_OPERACIONES' then
    Result := SProformaColOperaciones
  else if ACampo = 'CANTIDAD_AJUSTES' then
    Result := SProformaColAjustes
  else if ACampo = 'TOTAL_BASE' then
    Result := SProformaColBase
  else if ACampo = 'TOTAL_IMPUESTOS' then
    Result := SProformaColImpuestos
  else if ACampo = 'TOTAL_DOCUMENTO' then
    Result := SProformaColTotal;
end;

function TextoTipoTraspaso(const ATipo: string): string;
begin
  Result := ATipo;
  if SameText(Trim(ATipo), 'TR') then
    Result := STipoTraspasoMismaEmpresa
  else if SameText(Trim(ATipo), 'TA') then
    Result := STipoTraspasoEntreEmpresas;
end;

function EsCampoValorDocumento(const ACampo: string): Boolean;
begin
  Result := SameText(ACampo, 'TIPO_DTR') or
    SameText(ACampo, 'TIPO_TRSOL') or
    SameText(ACampo, 'DIRECCION_TRSOL') or
    SameText(ACampo, 'YA_CARGADO') or
    SameText(ACampo, 'ESTADO_TRSOL') or
    SameText(ACampo, 'ATENDIDA_TRSOL') or
    SameText(ACampo, 'MODO_PETICION_TRSOL') or
    EsCampoEstadoDocumento(ACampo) or
    SameText(ACampo, 'ESTADO_TARC') or
    SameText(ACampo, 'ESTADO_TARCLIN') or
    SameText(ACampo, 'ESTADO_TARCP') or
    SameText(ACampo, 'CAMPO_ORIGEN_TARC') or
    SameText(ACampo, 'CAMPO_ORIGEN_TARCP') or
    SameText(ACampo, 'CAMPO_DESTINO_TARC') or
    SameText(ACampo, 'CAMPO_DESTINO_TARCP') or
    SameText(ACampo, 'TIPO_APLICACION_TARC') or
    SameText(ACampo, 'TIPO_APLICACION_TARCP') or
    SameText(ACampo, 'ESAPLICAR_TARCLIN') or
    SameText(ACampo, 'ESCONSOLIDADA_FAC') or
    SameText(ACampo, 'FASE_FAC') or
    SameText(ACampo, 'TIPO_FAC') or
    SameText(ACampo, 'DESCRIPCION_TEFE_VIEW_EFV') or
    SameText(ACampo, 'DESCRIPCION_TEFE_VIEW_EFEC') or
    SameText(ACampo, 'CODIGO_TEFE_EFEC') or
    SameText(ACampo, 'CODIGO_TEFE_EFV');
end;

function TextoValorDocumento(const ACampo, AValor: string): string;
begin
  Result := AValor;
  // FZ-ISSUE-755: el código del tipo de efecto (RECIBO…) se muestra con
  // su descripción traducida.
  if SameText(ACampo, 'CODIGO_TEFE_EFEC') or
     SameText(ACampo, 'CODIGO_TEFE_EFV') then
  begin
    if AValor = 'RECIBO' then Result := STipoEfectoRecibo
    else if AValor = 'CONTADO' then Result := STipoEfectoContado
    else if AValor = 'TRANSFERENCIA' then Result := STipoEfectoTransferencia
    else if AValor = 'PAGARE' then Result := STipoEfectoPagare
    else if AValor = 'CONFIRMING' then Result := STipoEfectoConfirming;
  end
  else if SameText(ACampo, 'TIPO_DTR') then
  begin
    if AValor = 'GENERAL' then Result := STipoDocumentoTrabajoGeneral;
  end
  else if SameText(ACampo, 'DIRECCION_TRSOL') then
  begin
    if SameText(AValor, 'ENVIADA') then Result := SDireccionDocumentoEnviada
    else if SameText(AValor, 'RECIBIDA') then
      Result := SDireccionDocumentoRecibida;
  end
  else if SameText(ACampo, 'ESTADO_TRSOL') or
     SameText(ACampo, 'TIPO_TRSOL') or
     SameText(ACampo, 'ATENDIDA_TRSOL') or
     SameText(ACampo, 'MODO_PETICION_TRSOL') then
  begin
    if AValor = 'COMPLETADO TOTAL' then
      Result := SEstadoSolicitudCompletadoTotal
    else if AValor = 'COMPLETADO PARCIAL' then
      Result := SEstadoSolicitudCompletadoParcial
    else if AValor = 'DENEGADO TOTAL' then
      Result := SEstadoSolicitudDenegadoTotal
    else if AValor = 'ATENDIDA TOTAL' then
      Result := SEstadoSolicitudAtendidaTotal
    else if AValor = 'ATENDIDA PARCIAL' then
      Result := SEstadoSolicitudAtendidaParcial
    else if AValor = 'NO ATENDIDA' then Result := SEstadoSolicitudNoAtendida
    else if AValor = 'NO APLICA' then Result := SEstadoSolicitudNoAplica
    else if AValor = 'PENDIENTE' then Result := SCaptionModoSolicitudPendiente
    else if AValor = 'AUTO' then Result := SCaptionModoSolicitudAuto
    else if AValor = 'MANUAL' then Result := STipoSolicitudManual
    else if AValor = 'ATENDIDA' then Result := SCaptionModoSolicitudAtendida
    else if AValor = 'RECHAZADA PARCIAL' then
      Result := SCaptionModoSolicitudRechazadaParcial
    else if AValor = 'RECHAZADA TOTAL' then
      Result := SCaptionModoSolicitudRechazadaTotal
    else if AValor = 'CANCELADA' then Result := SEstadoSolicitudCancelada
    else if AValor = 'CERRADA' then Result := SEstadoSolicitudCerrada
    else if AValor = 'REPOSICION' then Result := SEstadoSolicitudReposicion
    else if AValor = 'RECHAZADA' then Result := SEstadoSolicitudRechazada
    else if AValor = 'PARCIAL' then
      Result := SCaptionModoSolicitudRechazadaParcial;
    if Result = AnsiUpperCase(Result) then
      Result := Copy(Result, 1, 1) +
        AnsiLowerCase(Copy(Result, 2, Length(Result)));
  end
  else if SameText(ACampo, 'TIPO_FAC') then
  begin
    if AValor = 'NORMAL' then Result := STipoFacturaNormal
    else if AValor = 'SIMPLIFICADA' then Result := STipoFacturaSimplificada
    else if AValor = 'RECTIFICATIVA' then
      Result := STipoFacturaRectificativa
    else if AValor = 'COMPRA' then Result := STipoFacturaCompra;
  end
  else if SameText(ACampo, 'FASE_FAC') then
  begin
    if AValor = 'BORRADOR' then Result := SEstadoDocumentoBorrador
    else if AValor = 'SIN_VERIFACTU' then
      Result := SFaseFacturaSinVerifactu
    else if AValor = 'VERIFACTU_OK' then
      Result := SFaseFacturaVerifactuAceptada;
  end
  else if SameText(ACampo, 'ESTADO_TARC') or
          SameText(ACampo, 'ESTADO_TARCLIN') or
          SameText(ACampo, 'ESTADO_TARCP') then
  begin
    if AValor = 'APLICADA' then Result := SValorTarifaAplicada
    else if AValor = 'BORRADOR' then Result := SEstadoDocumentoBorrador
    else if AValor = 'PENDIENTE' then Result := SEstadoDocumentoPendiente
    else if AValor = 'SIN CAMBIOS' then Result := SValorTarifaSinCambios;
    // Todos escritos igual: unos venían en mayúsculas y otros no.
    if Result = AnsiUpperCase(Result) then
      Result := Copy(Result, 1, 1) +
        AnsiLowerCase(Copy(Result, 2, Length(Result)));
  end
  else if SameText(ACampo, 'ESAPLICAR_TARCLIN') or
          SameText(ACampo, 'ESCONSOLIDADA_FAC') or
          SameText(ACampo, 'YA_CARGADO') then
  begin
    if AValor = 'S' then Result := SValorTarifaSi
    else if AValor = 'N' then Result := SValorTarifaNo;
  end
  else if SameText(ACampo, 'CAMPO_ORIGEN_TARC') or
          SameText(ACampo, 'CAMPO_ORIGEN_TARCP') then
  begin
    if AValor = 'PRECIO_ORIGEN' then Result := SValorTarifaPrecioOrigen
    else if AValor = 'PRECIO_COSTE' then Result := SValorTarifaPrecioCoste
    else if AValor = 'PRECIO_DESTINO_ACTUAL' then
      Result := SValorTarifaPrecioDestinoActual
    else if AValor = 'PRECIO_FINAL_ANTERIOR' then
      Result := SCaptionCambioFinalAnterior;
  end
  else if SameText(ACampo, 'CAMPO_DESTINO_TARC') or
          SameText(ACampo, 'CAMPO_DESTINO_TARCP') then
  begin
    // En un periodo de rebajas la salida no cambia: solo el precio final.
    if SameText(ACampo, 'CAMPO_DESTINO_TARCP') then
      Result := SValorTarifaFinalMantieneSalida
    else if AValor = 'AMBOS' then Result := SValorTarifaAmbos
    else if AValor = 'PRECIO_SALIDA' then Result := SValorTarifaPrecioSalida
    else if AValor = 'PRECIO_FINAL' then Result := SValorTarifaPrecioFinal;
  end
  else if SameText(ACampo, 'TIPO_APLICACION_TARC') or
          SameText(ACampo, 'TIPO_APLICACION_TARCP') then
  begin
    if AValor = 'COPIAR' then Result := SValorTarifaCopiar
    else if AValor = 'INCREMENTO_LINEAL' then
      Result := SValorTarifaIncrementoLineal
    else if AValor = 'INCREMENTO_PORCENTUAL' then
      Result := SValorTarifaVariacionPorcentual
    else if AValor = 'PRECIO_FIJO' then Result := SValorTarifaPrecioFijo;
  end
  else if EsCampoEstadoDocumento(ACampo) then
  begin
    if AValor = 'CREADO' then Result := SEstadoDocumentoCreado
    else if AValor = 'ENVIADO' then Result := SEstadoDocumentoEnviado
    else if AValor = 'ARCHIVADO' then Result := SEstadoDocumentoArchivado
    else if AValor = 'IMPORTADO' then Result := SEstadoDocumentoImportado
    else if AValor = 'REPOSICION' then Result := SEstadoSolicitudReposicion
    else if AValor = 'SIN_VERIFACTU' then
      Result := SFaseFacturaSinVerifactu
    else if AValor = 'VERIFACTU_OK' then
      Result := SFaseFacturaVerifactuAceptada
    // El periodo se cierra al generar sus documentos, que siguen siendo
    // borradores: CERRADO se entendía como factura emitida.
    else if SameText(ACampo, 'ESTADO_PERIODO') and
            (AValor = 'CERRADO') then
      Result := SEstadoPeriodoGenerado
    else if AValor = 'ABIERTA' then Result := SEstadoDocumentoAbierta
    else if AValor = 'ABIERTO' then Result := SEstadoDocumentoAbierto
    else if AValor = 'EN BORRADOR' then Result := SEstadoAlbaranEnBorrador
    else if AValor = 'APLICADO' then
      Result := SEstadoDocumentoAplicado
    else if AValor = 'BORRADOR' then Result := SEstadoDocumentoBorrador
    else if AValor = 'RECIBIDO' then Result := SEstadoDocumentoRecibido
    else if AValor = 'ENTREGADO' then Result := SEstadoDocumentoEntregado
    else if AValor = 'CONVERTIDO' then Result := SEstadoDocumentoConvertido
    else if AValor = 'CERRADO' then Result := SEstadoDocumentoCerrado
    else if AValor = 'FACTURADA' then Result := SEstadoDocumentoFacturada
    else if AValor = 'EMITIDA' then Result := SEstadoDocumentoEmitida
    else if AValor = 'CERRADA' then Result := SEstadoDocumentoCerrada
    else if AValor = 'PENDIENTE' then Result := SEstadoDocumentoPendiente
    else if AValor = 'REMESADO' then Result := SEstadoDocumentoRemesado
    else if AValor = 'PAGADO' then Result := SEstadoDocumentoPagado
    else if AValor = 'COBRADO' then Result := SEstadoDocumentoCobrado
    else if AValor = 'CONCILIADO' then Result := SEstadoDocumentoConciliado
    else if AValor = 'DEVUELTO' then Result := SEstadoDocumentoDevuelto
    else if AValor = 'ANULADO' then Result := SEstadoDocumentoAnulado
    else if AValor = 'REDIMIDO' then Result := SEstadoValeRedimido
    else if AValor = 'CADUCADO' then Result := SEstadoValeCaducado
    else if AValor = 'ENVIADA' then Result := SEstadoDocumentoEnviada
    else if AValor = 'GENERADA' then Result := SEstadoDocumentoGenerada
    else if AValor = 'CARGADA' then Result := SEstadoDocumentoCargada
    else if AValor = 'PARCIAL' then Result := SEstadoDocumentoParcial;
  end
  else if EsCampoValorDocumento(ACampo) then
  begin
    // Solo descripciones estándar: los tipos personalizados se conservan.
    if AValor = 'Recibo domiciliado' then Result := STipoEfectoRecibo
    else if AValor = 'Pago al contado' then Result := STipoEfectoContado
    else if AValor = 'Transferencia bancaria' then
      Result := STipoEfectoTransferencia
    else if AValor = 'Pagare' then Result := STipoEfectoPagare
    else if AValor = 'Confirming' then Result := STipoEfectoConfirming;
  end;
end;

end.
