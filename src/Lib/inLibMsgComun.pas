{******************************************************************************}
{                                                                              }
{  Módulo:       inLibMsgComun                                                 }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       29/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Mensajes compartidos por infraestructura y varios dominios.               }
{******************************************************************************}
unit inLibMsgComun;

interface

resourcestring
  SAvisoGuardadoInmediatoLinea =
    'Las líneas confirmadas ya están guardadas. Cancelar solo descarta ' +
    'los cambios pendientes y no recupera las líneas eliminadas.';
  SErrorCopiarTextoPortapapeles =
    'No se pudo copiar el texto al portapapeles: %s';
  SBotonCancelarMensajeTexto = 'Cancelar';
  SBotonEnviarMensajeTexto = 'Enviar';
  SPreguntaCambioRegistro =
    'Hay cambios pendientes. ¿Desea guardarlos antes de continuar?';
  SAyudaActivoAlmacen =
    'Activo permite elegir el almacén en las operaciones habituales.';
  SAyudaFisicoAlmacen =
    'Es físico indica que la mercancía se guarda en una ubicación ' +
    'real. Desmárquelo si solo representa stock virtual.';
  SAyudaUsoAlmacen =
    'Tipo de uso indica la función del almacén. En depósito o tránsito ' +
    'puede ser físico o virtual. Los de tránsito no admiten cajas.' +
    sLineBreak + 'Para apartados y crédito, el Código Padre del depósito ' +
    'indica la tienda. Si está vacío, sirve a toda la empresa.';
  SAlmacenEmpresaInexistente =
    'La empresa seleccionada para el almacén no existe.';
  SProveedorEnSesiones =
    'No se puede borrar el proveedor. Se usa en sesiones de compra.';
  SFormaPagoEnSesiones =
    'La forma de pago se usa en sesiones de compra.';
  SAvisoCambioTarifaConLineas =
    'La tarifa anterior es «%s» y la del cliente es «%s». ' +
    'Las líneas existentes conservan sus precios. ' +
    'Revise los importes antes de grabar.';
  STarifaPresupuestos =
    'No se puede borrar la tarifa. Se usa en presupuestos.';
  SNombreTarifaRequerido =
    'Indique el nombre de la tarifa.';
  SFamiliaNombreRequerido =
    'Indique el nombre de la familia.';
  SFamiliaCiclo =
    'El padre elegido crea un ciclo en el árbol de familias.';
  SFamiliaConHijas =
    'Esta familia tiene subfamilias. Reasígnelas antes de borrarla.';
  SFamiliaConArticulos =
    'Hay artículos asignados a esta familia.';
  SAlpha2Repetido =
    'El código Alpha2 ya pertenece a otro país.';
  SCodigoConReferencias =
    'El código está en uso. No se puede cambiar ni eliminar.';
  SPaisEnProveedores =
    'Hay proveedores asignados a este país.';
  SUnidadDecimales =
    'Los decimales no pueden ser negativos.';
  SUnidadFactor =
    'El factor de conversión debe ser mayor que cero.';
  SUnidadArticulos =
    'Esta unidad de medida se usa en artículos.';
  SPropiedadTipoFalta =
    'Seleccione el tipo de valor de la propiedad.';
  SValorPropRepetido =
    'El valor ya existe en esta propiedad.';
  SPropAsignada =
    'La propiedad tiene asignaciones. Retírelas antes de borrarla.';
  SValorPropAsignado =
    'Hay artículos con este valor de propiedad.';
  SVariacionRepetida =
    'Ya existe un tipo de variación con este código.';
  SVariacionConArticulos =
    'El tipo de variación está asignado a artículos o SKU.';
  SAtributoEnColecciones =
    'El atributo se usa en colecciones.';
  SNombreColeccionRepetido =
    'Ya existe una colección con ese nombre para el atributo.';
  SOrdenNegativo =
    'El orden no puede ser negativo.';
  SCerrarPestana = 'Cerrar pestaña';
  SDesdockarPestana = 'Desacoplar';
  SDockarPestana = 'Acoplar';
  SCerrarOtrasPestanas = 'Cerrar todas pestañas menos esta';
  SOpcionesAbiertas = 'Opciones abiertas';
  SPreguntaCerrarPantallaConCambios =
    'La pantalla «%s» tiene cambios pendientes. ¿Desea guardarlos ' +
    'antes de cerrar?' + sLineBreak + sLineBreak +
    'Sí: guardar. No: descartar. Cancelar: seguir trabajando.';
  SAvisoCerrarParaCambiarEmpresa =
    'El próximo inicio de sesión con este usuario usará la empresa %s.';
  SAvisoGuardarEnEmpresaConCodigo =
    'Si guarda el documento, se guardará en la empresa %s.';
  SErrorAbrirPantallaConexion =
    'No se ha podido abrir %s: %s';
  SErrorAbrirPantallaLimiteConexiones =
    'No se ha podido abrir %s: el servidor no admite más conexiones. ' +
    'Cierre alguna pantalla o consulte al administrador.';
  SAvisoSerieOcupada =
    'La serie %s está ocupada por otro puesto.' + #13#10 +
    'Espere unos segundos y pulse Reintentar.';
  SAvisoDatosOcupados =
    'Los datos están ocupados por otro puesto.' + #13#10 +
    'Espere unos segundos y pulse Reintentar.';
  SAvisoReabrirDocumento =
    'Lectura no incorporada. No se pudo recargar el documento. Lo ya ' +
    'confirmado sigue guardado. Cierre y vuelva a abrir la pantalla. ' +
    'Revise las líneas antes de repetir la lectura.';
  SAvisoRevisarLectura =
    'Compruebe las líneas guardadas. Vuelva a leer la etiqueta solo si ' +
    'falta el artículo.';
  SAvisoDocumentoModificado =
    'El documento ha cambiado desde que lo abrió. ' +
    'Cancele la edición y vuelva a cargarlo antes de grabar.';
  SAvisoDocumentoEliminado =
    'Otro puesto ha eliminado el documento.';
  SAvisoDocumentoEliminadoCambiosDescartados =
    'Otro puesto ha eliminado el documento. ' +
    'Se han descartado los cambios pendientes.';
  SPreguntaDescartarCambiosParaRefrescar =
    'Hay cambios pendientes. ¿Desea descartarlos y refrescar los datos?';
  SClassRttiNotFnd = 'Clase %s no encontrada en rtti. ' +
                            'Hay un error al crear el formulario';
  SLocateNotFnd = 'El dato o datos %s no se han encontrado en %s';
  SLocateSinPermiso =
    'No puede ver %s en %s: su usuario solo consulta los datos de su ' +
    'empresa, almacén y caja, y este puede ser de otra.';
  SResWinFNotFnd = '%s no encontrada en las tabla del sistema' +
                            ' fza_winforms';
  SAdvMsg = 'Mensaje Advertencia';
  SCaptionColumnaCodigoAlmacen = 'Código';
  SCaptionColumnaNombreAlmacen = 'Almacén';
  SErrorContextoSesionFormularioNoConfigurado =
    'No se ha configurado el contexto de sesión del formulario.';
  SErrorServicioAuditoriaDatosNoConfigurado =
    'No se ha configurado el servicio de auditoría de datos.';
  SAvisoSinComandosESCPOSImpresora =
    'No hay comandos ESC/POS para enviar a la impresora.';
  SErrorImprimir = 'Error al imprimir: %s';
  SAvisoSinComandosESCPOSPDF =
    'No hay comandos ESC/POS para generar el PDF.';
  SInfoPDFGuardado = 'PDF guardado en: %s';
  SInfoPNGGuardado = 'PNG guardado en: %s';
  SAvisoColacionSesion =
    'No se pudo fijar la colación de la sesión: %s';
  SAvisoTimeoutServidor =
    'No se pudo establecer el timeout del servidor: %s';
  SDetalleErrorMySQL = sLineBreak + '(MySQL %d: %s)';
  SErrorAbrirConsultaOpe =
    '[ConsultaOpe] Error abriendo %s: %s';
  SPreguntaGuardarNifEmpresa =
    'Cambiar el NIF puede invalidar la licencia y afectar a Verifactu. ' +
    'Revise los datos fiscales, los certificados y la instalación SIF.' +
    sLineBreak + sLineBreak +
    'Al guardar, ViraCash se reiniciará y le pedirá iniciar sesión ' +
    'de nuevo. ¿Desea continuar?';
  SInfoNifEmpresaGuardado =
    'Se ha guardado el nuevo NIF. Al aceptar se reiniciará ViraCash. ' +
    'Vuelva a iniciar sesión para comprobar la licencia.';
  SPreguntaCambioCriticoEmpresa =
    'Atención: %s una empresa puede anular la licencia del programa o ' +
    'invalidar el sistema Verifactu existente.' + sLineBreak + sLineBreak +
    'Revise que los datos fiscales, certificados y la instalación SIF ' +
    'siguen siendo correctos.' + sLineBreak + sLineBreak +
    '¿Desea continuar?';
  SErrorPorcentajeRetencionEmpresa =
    '%d no es un valor válido  para %% de Retención';
  SErrorRetencionesEmpresaConcurrentes =
    'No se pueden grabar dos porcentajes  activos en la misma fecha para ' +
    'la empresa %s';
  SErrorSerieEmpresaVacia =
    'Para grabar la serie se necesita la Serie base (por ejemplo A1) ' +
    'o una Serie tokenizada.';
  SErrorSerieEmpresaSimbolo =
    'La Serie base %s no puede llevar el símbolo «%s». Use letras, ' +
    'números, el punto o la barra.';
  SErrorSerieUsadaOtraEmpresa =
    'La serie %s ya la usa la empresa %s. Las facturas y los demás ' +
    'documentos se identifican por serie y número, sin la empresa: cada ' +
    'empresa necesita series propias.';
  SErrorSerieTokenizadaEmpresa =
    'La serie tokenizada %s debe contener yyyy (2026), yy (26), q, mm, ' +
    'dd o una combinación de ellos, sin repetir ningún token ni mezclar ' +
    'yyyy con yy. Ejemplos: A1.yyyy, A1.yy, yyyy.Tq.A1 y yyyy.mm.dd.';
  SErrorSerieTokenizadaCalendarioNoNatural =
    'La empresa debe tener marcado "Hacer coincidir calendario natural ' +
    'con tokens" antes de usar una serie tokenizada. ' +
    'Si no utiliza tokens, añada las series una a una con Añadir Serie.';
  SAvisoEntidadBancariaDesconocida =
    'La entidad %s del IBAN no está en el catálogo. Se conserva el banco ' +
    'seleccionado. Revise la cuenta en Empresas > Bancos.';
  SInfoCuentaEmpresaSinIban =
    'La cuenta seleccionada no tiene IBAN. Indíquelo en Empresas > Bancos.';
  SErrorIbanEmpresa =
    'IBAN no válido para el banco de la empresa: %s';
  SErrorRazonSocialEmpresa =
    '%s no es un valor de registro válido para el campo Razón Social de ' +
    'Empresa';
  SErrorCodigoEmpresa =
    '%s no es un valor de registro válido para el campo Código de Empresa';
  SErrorCabeceraBorradorSinGrabar =
    'No se ha grabado la cabecera del borrador';
  SErrorServicioConexionesDatosNoConfigurado =
    'No se ha configurado el servicio de conexiones de datos.';
  SErrorContextoSesionFiltrosNoConfigurado =
    'No se ha configurado el contexto de sesión.';
  SEtiquetaNombreFormaPago = 'Nombre';
  SErrorContextoSesionModuloDatosNoConfigurado =
    'No se ha configurado el contexto de sesión del módulo de datos.';
  SErrorCodigoIva =
    '%s no es un valor de registro válido para el campo Código de IVA';
  SErrorGrupoIvaNoExiste =
    '%s no es una zona de IVA válida o no existe';
  SErrorDescripcionGrupoIva =
    '%s no es un valor de registro válido para el campo Descripción de ' +
    'Zonas de IVA';
  SErrorCodigoGrupoIva =
    '%s no es un valor de registro válido para el campo Código de Zonas ' +
    'de IVA';
  SErrorZonaIvaSinDescripcion =
    'Falta la descripción de la zona de IVA.' + #13#10 +
    'Escríbala o pulse Cancelar. Con el código 0 se asigna el siguiente ' +
    'número libre.';
  SErrorZonaIvaPredeterminadaExistente =
    'La zona de IVA por defecto es %s - %s.' + #13#10 +
    'Desmárquela y grabe antes de marcar otra.';
  SErrorBorrarZonaIvaEnUso =
    'No se puede borrar la zona de IVA %s porque está en uso:' + #13#10 +
    '%s' + #13#10 +
    'Asigne antes otra zona a esos registros.';
  SUsoZonaIvaEmpresa = 'Empresa %s - %s';
  SUsoZonaIvaTipo = 'Tipo de IVA %s - %s';
  SErrorContextoSesionPerfilesNoConfigurado =
    'No se ha configurado el contexto de sesión.';
  SAvisoCambioAlmacenAntesDeVista =
    'El cambio de almacén está pendiente. Grábelo o cancele la ' +
    'edición antes de cambiar de vista.';
  SErrorLoteAlmacenDTR =
    'La partida %s no figura en el almacén %s. Cancele el cambio ' +
    'y cargue la partida que corresponda a ese almacén.';
  SErrorAlmacenesDistintosDTR =
    'Hay líneas de %s y de %s. Separe las líneas por almacén ' +
    'antes de enviar el documento.';
  SErrorDestinoAlmacenDTR =
    'El almacén elegido es %s y hay líneas de %s. Elija el almacén ' +
    'de las líneas o sepárelas antes de enviar el documento.';
  SErrorAlmacenLineaVacio =
    'Indique el almacén de la línea o cancele la edición para ' +
    'recuperar el anterior.';
  SErrorEnvioSinAlmacenLinea =
    'Hay líneas sin almacén. Indique su almacén antes de enviar ' +
    'el documento.';
  SErrorLineaAlmacenAjeno = 'Línea %s (%s). %s';
  SErrorAlmacenAjenoDocumento =
    'El almacén %s no pertenece a la empresa %s ni es compartido.';
  SErrorEmpresaSinAlmacenActivo =
    'La empresa %s no tiene ningún almacén activo disponible.';
  SErrorAlmacenDepositosEmpresaNoEncontrado =
    'No se ha encontrado un almacén de depósitos (TIPO_USO_ALM = ' +
    '''DEPÓSITO'') activo para la empresa %s.';
  SErrorCodigoEanMinimo7Digitos =
    'El código debe tener al menos 7 dígitos para calcular el control.';
  SErrorCodigoEanMinimo12Digitos =
    'El código debe tener al menos 12 dígitos para calcular el control.';
  SErrorEjecutorBusquedasNoRegistrado =
    'No se ha registrado el ejecutor de búsquedas genéricas.';
  SErrorHojaCalculoNoActiva =
    'No hay hoja activa: llama a NuevaHoja antes de escribir.';
  SErrorControlHojaCalculoObligatorio =
    'NuevaHoja requiere un control TdxSpreadSheet.';
  SErrorGuardarHojaCalculoControlObligatorio =
    'Guardar requiere un control TdxSpreadSheet, no una vista suelta.';
  SErrorIbanInvalido = 'IBAN Inválido';
  SErrorPaisIbanInvalido = 'País del IBAN Inválido';
  SErrorDigitoControlIbanInvalido =
    'Dígito Control del IBAN Inválido';
  SErrorLongitudCuentaBancariaInvalida =
    'Longitud de Número de Cuenta incorrecta';
  SErrorCuentaBancariaInvalida =
    'Número de Cuenta incorrecto';
  SErrorDigitoControlCuentaBancaria =
    'DC Incorrecto, es %s y debería ser %s';
  SErrorPaisIbanInvalidoTipos =
    'País del IBAN Inválido';
  SErrorDigitoControlIbanInvalidoTipos =
    'Digito Control del IBAN Inválido';
  STextoResetearLayout = 'Resetear Layout';
  SInfoLayoutReseteado =
    'Diseño restablecido.' + sLineBreak +
    'Lo verá la próxima vez que abra esta pantalla.';
  STituloGuardarDiseno = 'Guardar diseño';
  STituloRestablecerDiseno = 'Restablecer diseño';
  SCaptionRestablecerDiseno = '&Restablecer';
  SCaptionPantallaDiseno = 'Pantalla';
  SCaptionUsuarioOGrupoDiseno = 'Usuario o grupo';
  STextoGuardarDiseno =
    'Se guardarán las columnas, sus anchos y su orden.';
  STextoRestablecerDiseno =
    'Se borrará el diseño guardado de esta pantalla.';
  SErrorAccesoFicheroLog =
    'No se puede acceder a %s. Faltan permisos.';
  SErrorCrearMutexLog = 'Error al crear mutex: %s';
  SErrorPreviewExcelNoRegistrado =
    'No se ha registrado el previsualizador de hojas de cálculo.';
  SErrorGenerarContadorAutomatico =
    'Error al generar contador automático: %s';
  SErrorNumeroCuentaInvalido =
    'Número de Cuenta Inválido';
  SErrorNifNoValido = ' NIF No Válido';
  SErrorLetraDniIncorrecta =
    'Letra DNI Incorrecta. Correcta %s';
  SErrorCrearSeleccionarDocumentoAntesLineas =
    'Cree o seleccione %s antes de añadir líneas.';
  SErrorCrearSeleccionarDocumentoAntesTallas =
    'Cree o seleccione %s antes de activar tallas.';
  SDepuracionComponenteNoTcxLabel =
    '%s is not TcxLabel';
  SDepuracionComponenteNoTcxTabSheet =
    '%s is not tcxTabSheet ';
  SDepuracionComponenteNoTcxDbCheckBox =
    '%s is not TcxDBCheckBox';
  SDepuracionComponenteNoTcxButton =
    '%s is not TcxButton';
  SDepuracionComponenteNoTcxGroupBox =
    '%s is not TcxGroupBox';
  SDepuracionComponenteNoTcxDbRadioGroup =
    '%s is not TcxDBRadioGroup';
  SDepuracionComponenteNoSpeedButton =
    '%s is not TSpeedButton';
  SDepuracionComponenteNoTcxRadioButton =
    '%s is not TcxRadioButton';
  SErrorImagenNoExiste = 'La imagen no existe';
  SErrorColorPaletaBusquedaInvalido =
    'Indique un color de paleta válido por código, nombre o HEX (#RRGGBB).';
  SErrorOperacionSinBorrador =
    'La operación seleccionada no tiene borrador.';
  SErrorBorradorNoCerradoFiscalmente =
    'El borrador %s\%s aún no está cerrado fiscalmente: no se puede anular.';
  SPreguntaAnularFiscalmenteBorrador =
    '¿Anular fiscalmente el borrador %s\%s?';
  SPreguntaRectificarBorrador =
    'Seleccione cómo rectificar el borrador %s\%s.' + sLineBreak +
    'Por diferencias carga las cantidades en negativo; sustitutiva las ' +
    'carga en positivo.';
  SErrorOperacionCorreoNoEncontrada =
    'No se ha encontrado la operación seleccionada.';
  STituloEnviarDocumentacion = 'Enviar documentación';
  SSolicitudCorreoElectronico = 'Correo electrónico:';
  SErrorCorreoElectronicoObligatorio =
    'Indique una dirección de correo electrónico.';
  SErrorEnviarCorreoOperacion =
    'No se ha podido enviar el correo.' + sLineBreak + '%s';
  SInfoEfectoConciliado = 'Cobro o pago registrado.';
  SErrorConciliarEfecto = 'No se pudo registrar el cobro o el pago.';
  SErrorEfectoNoSeleccionado =
    'Seleccione un efecto en la rejilla.';
  SErrorCarteraEfectosNoAbierta =
    'No hay cartera de efectos abierta.';
  SPreguntaFusionarEfectos =
    '¿Fusionar o compensar los efectos seleccionados?';
  SInfoEfectosConciliados = 'Efectos fusionados o compensados en %s.';
  SErrorFusionarEfectos =
    'No se pudieron fusionar los efectos.';
  SErrorContadorSerieEmpresa =
    'No se pudo obtener el siguiente código del contador "ES" para la ' +
    'nueva serie.';
  SErrorEmpresaCrearSeriesNoSeleccionada =
    'Seleccione una empresa antes de crear sus series.';
  SSerieEmpresaCompraFA = 'Factura de compra (contador FP)';
  SContadorEmpresaCompraFP = 'Contador de compra (serie FA)';
  SInfoSeriesEmpresaCreadas =
    'Creadas %d series. Omitidas %d ya existentes.';
  SErrorEmpresaNoSeleccionada = 'No hay empresa seleccionada.';
  SErrorNifClienteTraspasos =
    'El NIF del cliente %s no coincide con el de la empresa %s. ' +
    'Revise ambas fichas antes de volver a enlazarlos.';
  SInfoClienteTraspasosAlGrabar =
    'El cliente de traspasos se crea solo al grabar la empresa nueva.';
  SInfoClienteTraspasosCreado =
    'Cliente de traspasos %s enlazado a la empresa. Revise en su ficha si ' +
    'se le aplican retenciones.';
  SInfoInstalacionSifEmpresaDisponible =
    'Número de instalación SIF disponible para %s:' + sLineBreak + '%s';
  SErrorContadorAutomaticoBusqueda =
    'No se pudo obtener el contador automático.';
  SInfoRegistroBusquedaCreado =
    'Registro %s creado correctamente.';
  SErrorInsertarRegistroBusqueda =
    'Error al insertar (se ha cancelado la operación): %s';
  SInfoTextoNoEncontrado = 'Texto no encontrado.';
  STituloBusquedaGlobal = 'Búsqueda Global';
  SSolicitudTextoBusquedaGlobal =
    'Introduzca el texto a buscar en todos los procesos:';
  SInfoProcesosBusquedaNoEncontrados =
    'No se encontraron procesos que contengan: %s';
  SErrorDatosCopiarNoDisponibles = 'No hay datos que copiar.';
  SPreguntaCopiarFilasPortapapeles =
    'Vas a copiar %d filas al portapapeles. ¿Continuar?';
  SErrorEjecucionProceso = 'Error en ejecución: %s';
  SErrorComandoSqlProceso = 'Error en comando SQL: %s';
  SErrorConexionTrabajoNoDisponible =
    'No está disponible la conexión de trabajo.';
  SInfoDatosGuardados = 'Datos guardados correctamente';
  SErrorGrabarDatos = 'Error al grabar: %s';
  SPreguntaGrabarCambiosPendientes =
    'Hay datos no grabados. ¿Desea grabar los cambios?';
  SPreguntaCancelarIntroduccionDatos =
    'Hay un alta sin grabar. ¿Desea cancelar la introducción de datos?';
  STituloMensajeAdvertenciaGen = 'Mensaje de Advertencia';
  SInfoCambiosGrabados = 'Cambios grabados';
  SInfoCambiosCancelados = 'Cambios revertidos/cancelados';
  SErrorConexionPrincipalNoDisponible =
    'No está disponible la conexión principal.';
  SPreguntaEliminarRegistro =
    '¿Seguro que desea eliminar este registro?';
  STituloConfirmarEliminacion = 'Confirmar eliminación';
  SPreguntaEliminarRegistroConHijos =
    'Hay %d %s vinculados a este registro.' + sLineBreak + sLineBreak +
    'No se recomienda eliminarlo: se romperá la relación con' + sLineBreak +
    'los registros hijos.' + sLineBreak + sLineBreak +
    '¿Desea eliminarlo de todas formas?';
  SAvisoDesactivarRegistroConHijos =
    'Hay %d %s vinculados a este registro.' + sLineBreak + sLineBreak +
    'No se recomienda eliminarlo. Le sugerimos DESACTIVARLO' + sLineBreak +
    'para conservar el histórico.';
  SAvisoDesactivarRegistroSinHijos =
    'Este registro puede DESACTIVARSE en lugar de eliminarse' + sLineBreak +
    'para conservar el histórico.';
  SDescripcionHijosGenerica = 'registros asociados';
  SAccionDesactivarRegistro = 'Desactivar';
  SAccionEliminarRegistro = 'Eliminar definitivamente';
  STextoOpcionesBorradoRegistro =
    sLineBreak + sLineBreak +
    'Sí       = Desactivar (recomendado)' + sLineBreak +
    'No       = Eliminar definitivamente' + sLineBreak +
    'Cancelar = No hacer nada';
  SErrorFiltroSinCondiciones =
    'El filtro seleccionado no tiene condiciones guardadas.';
  SErrorFiltroActualVacio =
    'No hay ningún filtro aplicado en la lista para guardar.';
  SPreguntaSobrescribirFiltro =
    'Ya existe un filtro propio con ese nombre. Desea sobrescribirlo?';
  STituloSobrescribirFiltro = 'Sobrescribir filtro';
  SInfoFiltroSobrescrito = 'Filtro sobrescrito correctamente.';
  SInfoFiltroGuardado = 'Filtro guardado correctamente.';
  SPreguntaLimpiarFiltrosAddBlock =
    '¿Limpiar todos los filtros?';
  SPreguntaPrevisualizarAddBlock =
    'Todavía no ha previsualizado los artículos. ¿Previsualizar ahora?';
  SPreguntaConfirmarUnArticuloAddBlock =
    'Se va a insertar 1 artículo. ¿Continuar?';
  SPreguntaConfirmarAddBlock =
    'Se van a insertar %d artículos. ¿Continuar?';
  SErrorCertificadoNoSeleccionado =
    'Seleccione un certificado.';
  SErrorEmpleadoEntradaCambioNoIndicado =
    'Introduzca el empleado que realiza la operación.';
  SErrorImporteEntradaCambioNoValido =
    'Introduzca un importe mayor que cero.';
  STituloAvisoEntradaCambio =
    'Aviso';
  SErrorDestinoEnvioIncompleto =
    'Almacén, serie y número son obligatorios.';
  SErrorSerieBorradorNoSeleccionada =
    'Seleccione la serie del borrador.';
  SErrorFechaBorradorNoIndicada =
    'Indique la fecha del borrador.';
  SPreguntaEditarCamposExtraInforme =
    '¿Desea añadir o editar campos extra del informe provenientes de otras ' +
    'tablas o vistas externas?';
  SErrorPrivilegiosBorrarFormato =
    'No tiene privilegios suficientes para borrar el formato de %s. ' +
    'Consulte con el Administrador';
  SPreguntaBorrarFormato =
    '¿Está seguro de borrar el formato?';
  SPreguntaReemplazarInforme =
    'El informe ya existe. ¿Desea reemplazar el informe?';
  STituloAdvertenciaInforme =
    'Mensaje Advertencia';
  STituloGuardarInformeFichero =
    'Guardar informe como';
  SFiltroArchivoInformeFr3 =
    'Informe FastReport (*.fr3)|*.fr3';
  SPermisoFormatoTodos =
    'Todos';
  SErrorFiltroNoSeleccionado =
    'Seleccione un filtro de la lista.';
  SErrorFiltroSinCondicionesAplicar =
    'El filtro no tiene condiciones para aplicar.';
  SErrorFiltroSinCondicionesGuardar =
    'El filtro no tiene condiciones para guardar.';
  SInfoCambiosFiltroGuardados =
    'Cambios del filtro guardados correctamente.';
  SErrorPantallaSinFiltroAplicado =
    'La pantalla no tiene ningún filtro aplicado.';
  SPreguntaReemplazarFiltro =
    'Filtro guardado actualmente:' + sLineBreak + '%s' + sLineBreak +
    sLineBreak + 'Se reemplazará por el filtro actual de la pantalla:' +
    sLineBreak + '%s' + sLineBreak + sLineBreak + '¿Desea continuar?';
  STituloReemplazarFiltro =
    'Reemplazar filtro';
  SInfoFiltroReemplazado =
    'Filtro reemplazado correctamente.';
  SErrorFiltroPropioDuplicado =
    'Ya existe un filtro propio con ese nombre. Indique un nombre diferente.';
  SInfoCopiaFiltroGuardada =
    'Copia del filtro guardada correctamente.';
  SPreguntaBorrarFiltro =
    '¿Borrar el filtro seleccionado?';
  STituloConfirmarBorradoFiltro =
    'Confirmar borrado';
  SInfoFiltroCompartidoGrupo =
    'Filtro compartido con su grupo (%s).';
  SInfoFiltroCompartidoTodos =
    'Filtro compartido con todos los usuarios.';
  SErrorNombreFiltroNoIndicado =
    'Indique un nombre para el filtro.';
  SErrorCodigoGuiaNoIndicado =
    'Escriba un código para la guía.';
  SErrorTablaExternaGuiaNoSeleccionada =
    'Seleccione una tabla externa.';
  SErrorCampoMasterGuiaNoSeleccionado =
    'Seleccione el campo master.';
  SErrorCampoDetailGuiaNoSeleccionado =
    'Seleccione el campo detail (de la tabla).';
  SInfoGuiaAnadida =
    'Guía "%s" añadida: %s.%s → %s';
  SInfoGuiasEliminarNoEncontradas =
    'No hay guías para eliminar.';
  SPreguntaEliminarGuia =
    '¿Eliminar la guía "%s"?';
  SErrorImporteConciliadoNoValido =
    'El importe debe ser mayor que 0.';
  SErrorImporteConciliadoSuperaPendiente =
    'El importe no puede superar el pendiente.';
  SErrorNombreFormatoWizardNoIndicado =
    'Indique un nombre para el formato.';
  SErrorNombreFormatoWizardNoModificado =
    'Escriba un nombre nuevo para el formato.';
  SErrorDatasetMasterWizardNoSeleccionado =
    '1) Seleccione el dataset master (cabecera o detalle) en la lista de la ' +
    'izquierda.';
  SErrorCamposMasterWizardNoSeleccionados =
    '2) Marque al menos un campo del master (Master fields).';
  SErrorTablaExternaWizardNoSeleccionada =
    '3) Seleccione la tabla o vista externa que quiere ligar.';
  SErrorCamposTablaExternaWizardNoSeleccionados =
    '4) Seleccione el campo (o campos) de la tabla externa que se cruzan con ' +
    'el master. Para seleccionar varios use Ctrl o Mayus; el orden de ' +
    'seleccion determina el pareo con los Master fields (k=1,2,...).';
  SErrorSerieDocumentoNoIndicada =
    'Introduzca la serie.';
  SErrorAlmacenSerieTokenizadaNoIndicado =
    'Seleccione el almacén de la serie tokenizada.';
  SErrorCajaSerieTokenizadaNoIndicada =
    'Seleccione la caja de la serie tokenizada.';
  SErrorFechaInicioDocumentoNoIndicada =
    'Introduzca la fecha de inicio.';
  SErrorFechaFinDocumentoNoIndicada =
    'Introduzca la fecha de fin.';
  SErrorRangoFechasDocumentoNoValido =
    'La fecha de fin no puede ser anterior al inicio.';
  SErrorFechaFiltroInformeNoValida =
    'Introduzca una fecha válida entre 01/01/1900 y 31/12/9999.';
  SInfoEmpresaSinCuentasBancarias =
    'La empresa no tiene cuentas bancarias activas. El documento se ' +
    'generará sin banco de empresa asignado.';
  // R01 - Textos de controles e indicadores en ejecución
  SCaptionCancelandoOperacion = 'Cancelando operación...';
  SCaptionPreparando = 'Preparando...';
  SCaptionEsperaConsultandoDatosInforme =
    'Consultando los datos del informe...';
  SCaptionEsperaPreparandoInforme = 'Preparando el informe...';
  SCaptionEsperaPaginaInforme = 'Página %d';
  SCaptionEsperaGenerandoHojaCalculo =
    'Generando la hoja de cálculo...';
  SCaptionEsperaSeleccionandoArticulo =
    '%s. Seleccionando artículo: %s';
  SCaptionEsperaExportandoFilas = 'Exportando fila %s de %s';
  SCaptionVersion = 'Versión %s';
  STituloGuardarExcel = 'Guardar Excel';
  SErrorGuardarExcelOcupado =
    'No se ha podido guardar «%s». Puede que esté abierto en otro programa ' +
    'o que no tenga permiso para escribir en esa carpeta. Ciérrelo o elija ' +
    'otro nombre.';
  SCaptionFiltroTodosArchivos = 'Todos los archivos';
  SCaptionFiltroArchivo = 'Archivo %s';
  // R02 - Búsqueda de datos y pestañas de líneas
  SCaptionLineasSku = 'Líneas [SKU]';
  SCaptionLineasTallasHoriz = 'Líneas [Tallas horiz.]';
  SCaptionLineasDesglose = 'Líneas [Desglose]';
  SCaptionAnadirDocumentoTrabajo = 'Añadir a Documento de Trabajo...';
  SCaptionBuscandoArticulos = 'Buscando artículos...';
  SCaptionBusquedaArticulosCancelada = 'Búsqueda cancelada';
  SCaptionSeleccioneFiltrosBuscar =
    'Seleccione los filtros y pulse Buscar';
  SCaptionColorObjetivo = 'Color objetivo';
  SCaptionColorBasico = 'Color básico';
  SCaptionTextoABuscar = 'Texto a buscar';
  SCaptionOcultarCriterios = 'Ocultar criterios';
  SCaptionMostrarCriterios = 'Mostrar criterios';
  SCaptionSkuEncontrado = '1 SKU encontrado';
  SCaptionSkuEncontrados = '%s SKU encontrados';
  SCaptionSkuEncontradosLimite =
    '%s SKU encontrados (límite alcanzado; concrete la búsqueda)';
  SCaptionColumnaFotos = 'Fotos';
  SCaptionFiltrosCargaContraido = #9654'  Filtros de carga';
  SCaptionFiltrosCargaExpandido = #9660'  Filtros de carga';
  // R03 - Botones genéricos de diálogo
  SCaptionCancelar = 'Cancelar';
  // R06 - Estado de edición y menú de editores
  SCaptionEstadoInsertando = 'Insertando';
  SCaptionEstadoEditando = 'Editando';
  SCaptionEstadoNavegando = 'Navegando';
  SCaptionEstadoGuardado = 'Guardado';
  SCaptionEstadoInactivo = 'Inactivo';
  SCaptionMenuDeshacer = '&Deshacer';
  SCaptionMenuRehacer = '&Rehacer';
  SCaptionMenuBorrarLinea = '&Borrar Línea';
  SCaptionMenuCortar = 'Cor&tar';
  SCaptionMenuCopiar = '&Copiar';
  SCaptionMenuPegar = '&Pegar';
  SCaptionCopiarDatos = 'Copiar datos';
  SCaptionSinDatosMostrar = '<No hay datos a mostrar>';
  SCaptionSinDatos = 'No hay datos';
  // R08 - Menú contextual de stock
  SCaptionAgregarDocumentoTrabajo =
    'Agregar a Documento de Trabajo...';
  // R09 - Botones y títulos genéricos de modales
  SCaptionAceptarF12 = '&Aceptar (F12)';
  SCaptionCancelarEsc = '&Cancelar (ESC)';
  SCaptionAceptar = 'Aceptar';
  SCaptionAplicar = 'Aplicar';
  SCaptionLimpiar = 'Limpiar';
  STituloBusquedaEmpleados = 'Búsqueda de Empleados';
  // R10 - Filtros de informes y listados
  SCaptionCondicionesFiltroCompartido =
    'Condiciones del filtro compartido. Puede editarlas y guardar ' +
    'una copia propia:';
  SCaptionCondicionesFiltroSeleccionado =
    'Condiciones del filtro seleccionado (puede editarlas):';
  SCaptionTabFechas = 'Fechas';
  SCaptionFechaInicio = 'Fecha inicio:';
  SCaptionFechaFin = 'Fecha fin:';
  SHintEscribaIntroFiltrar =
    'Escriba y pulse Intro para filtrar (sin marcar nada = todos)';
  SCaptionMarqueValoresIncluir =
    'Marque los valores a incluir. Si no marca ninguno, salen todos.';
  SCaptionMarqueAgrupacion =
    'Marque por qué agrupar y ordene los niveles con ' +
    'Subir/Bajar (el primero es el grupo más externo). ' +
    'Máximo 3 niveles. Sin marcar = sin agrupar.';
  SCaptionSubir = 'Subir';
  SCaptionBajar = 'Bajar';
  SCaptionNivelFamilia = 'Nivel familia:';
  SHintNivelFamilia =
    'Al agrupar por familia: 0 = familia del artículo; ' +
    '1 = familia raíz; 2, 3... niveles intermedios.';
  SCaptionTabFamilias = 'Familias';
  SAyudaFamiliasCarnet =
    'Marque al menos una familia para activar el programa de puntos. Se ' +
    'incluyen sus subfamilias.';
  SCaptionDobleClicMarcaFamilia =
    'Un clic o barra espaciadora marca/desmarca. Marcar una ' +
    'familia incluye sus subfamilias. Sin marcar = todas.';
  SHintBuscarFamilia = 'Escriba para buscar una familia';
  SCaptionExportarExcel = 'Exportar Excel';
  SCaptionSalir = 'Salir';
  SCaptionDesde = 'Desde';
  SCaptionHasta = 'Hasta';
  SCaptionFamilia = 'Familia';
  SCaptionProveedor = 'Proveedor';
  SCaptionTemporada = 'Temporada';
  SCaptionBuscar = 'Buscar';
  // R11 - Wizard de guías
  SCaptionGuiasLigadasFormato =
    'Guías ligadas al formato "%s"  (''%s'')';
  // R15 - Librerías de interfaz genérica
  SCaptionTabModoDesglose = '%s [Desglose]';
  SCaptionTabModoSku = '%s [SKU]';
  SCaptionTabModoTallasHorizBandas = '%s [Tallas horiz. bandas]';
  SCaptionTabModoTallasHoriz = '%s [Tallas horiz.]';
  STituloGuardarListadoExcel = 'Guardar listado a Excel';
  STituloErrorProducido = 'Se ha producido un error';
  SCaptionDetalleErrorCabecera =
    'Detalle completo del error. Puedes enviarlo directamente al ' +
    'desarrollador o copiarlo al portapapeles.';
  SCaptionCerrar = 'Cerrar';
  SCaptionSalirAplicacion = 'Salir de la aplicación';
  SCaptionCopiarPortapapeles = 'Copiar al portapapeles';
  SCaptionEnviarDesarrollador = 'Enviar error al soporte';
  SCaptionActivarLogCompleto = 'Activar LOG completo';
  SCaptionEnviarCopiaSeguridadError =
    'Enviar copia de seguridad protegida (ZIP)';
  STituloContrasenaCopiaError = 'Proteger copia de seguridad';
  SInfoContrasenaCopiaError =
    'La copia se cifra automáticamente. La clave de recuperación ' +
    'se incluye cifrada en el nombre del fichero.';
  SCaptionContrasenaCopiaError = 'Contraseña';
  SCaptionRepetirContrasenaCopiaError = 'Repita la contraseña';
  SErrorContrasenaCopiaErrorVacia =
    'La contraseña de la copia no puede estar vacía.';
  SErrorContrasenasCopiaErrorNoCoinciden =
    'Las contraseñas no coinciden.';
  SCaptionEmailContactoError = 'Email de contacto:';
  SCaptionTelefonoContactoError = 'Teléfono de contacto:';
  SCaptionDescripcionError = '¿Qué estaba haciendo cuando ocurrió?';
  SInfoEvidenciasError =
    'Se adjuntarán el detalle técnico y lo que esté marcado abajo. ' +
    'Puede verlo antes de enviar.';
  SAdjuntosConCopia =
    'Se enviarán el detalle técnico y la copia protegida en lugar del ' +
    'LOG. El pantallazo solo se adjuntará si está marcado.';
  SPreparacionZipSoporte =
    'Al enviar se creará el ZIP cifrado. Puede tardar varios minutos.';
  SInfoPreparandoCopiaSeguridadError =
    'Preparando la copia de seguridad protegida...';
  SErrorPrepararCopiaSeguridadError =
    'No se pudo preparar la copia de seguridad.' + sLineBreak + '%s';
  SAvisoLogErrorIncompleto =
    'Aviso: no están activas las tres trazas del LOG (SQL, rendimiento ' +
    'y avanzada). Puede enviar el error, pero diagnosticarlo será más ' +
    'costoso.';
  SPreguntaActivarLogCompleto =
    '¿Desea activar ahora las trazas SQL, rendimiento y avanzada? ' +
    'Después cierre este aviso y repita la operación que produjo el ' +
    'error.';
  SInfoLogActivadoRepetir =
    'LOG completo activado para esta sesión. Cierre este aviso y repita ' +
    'la operación que produjo el error.';
  SInfoLogErrorCompleto =
    'Las trazas SQL, rendimiento y avanzada están activas.';
  SErrorContactoEnvioErrorNoValido =
    'Indique un email válido y un teléfono de contacto válido.';
  SErrorNoSePudoEnviarError =
    'No se pudo enviar el error al desarrollador.';
  SErrorRespuestaEnvioError =
    'El servicio de errores respondió con HTTP %d.';
  SInfoErrorEnviado =
    'Error enviado correctamente. Referencia: %s';
  SInfoSeguimientoError =
    'Puede consultar la comunicación en: %s';
  SInfoEnviarContrasenaCopiaError =
    'La copia incluye la clave de recuperación cifrada en el nombre ' +
    'del fichero .crypt dentro del ZIP.';
  SCaptionSinFiltrosGuardados = '(Sin filtros guardados)';
  SCaptionGuardarFiltroActual = 'Guardar filtro actual...';
  SCaptionGestionarCompartirFiltros = 'Gestionar y compartir filtros...';
  SCaptionGuiaTabla = 'Guía: %s';
  SCaptionRenombrarColumna = 'Renombrar columna...';
  SCaptionNuevaGuia = 'Nueva guía...';
  STituloRenombrarColumnas = 'Renombrar columnas';
  SCaptionCargandoDatosEspere = 'Cargando datos, espera por favor...';
  STituloSeleccionarColumnas = 'Seleccionar columnas a incorporar';
  SErrorRestaurarListaEnEdicion =
    'Guarde o cancele los cambios antes de volver a la lista.';
  SCaptionAyudaWebAtras = 'Atrás';
  SCaptionAyudaWebAdelante = 'Adelante';
  SCaptionAyudaWebRecargar = 'Recargar';
  SInfoAyudaWebCargando = 'Abriendo ayuda...';
  SInfoAyudaWebCargandoPagina = 'Cargando…';
  SCaptionAyudaWebReintentar = 'Reintentar';
  SErrorAyudaWebCargar =
    'No se ha podido cargar la página.' + sLineBreak +
    'Compruebe la conexión a Internet y pulse «Reintentar».';
  SErrorAyudaWebIniciar =
    'No se ha podido iniciar el visor web (código %s).' + sLineBreak +
    'Compruebe que Microsoft Edge WebView2 Runtime está instalado y que ' +
    'ViraCash puede escribir en la carpeta temporal del usuario.' +
    sLineBreak +
    'Después pulse Recargar o contacte con su administrador.';
  SFirmaEjecutableSinFirma = 'El fichero %s no está firmado.';
  SFirmaEjecutableNoValida =
    'La firma de %s no es válida (código %s): el fichero puede haber sido ' +
    'modificado después de firmarlo.';
  SFirmaEjecutableOtroTitular = 'El fichero %s está firmado por «%s».';
  SFirmaEjecutableNoEV =
    'El fichero %s está firmado por «%s», pero con un certificado que no ' +
    'es de validación extendida.';
  SFirmaEjecutableNoComprobada =
    'No se ha podido comprobar la firma de %s: %s';
  SFirmaEjecutableCorrecta =
    'El fichero %s está firmado por «%s» con un certificado de validación ' +
    'extendida y no se ha modificado desde que se firmó.';
  SFirmaEjecutableDesarrollo =
    'El fichero %s no está firmado: es una compilación de desarrollo.';
  SErrorTotalLineaFueraRango =
    'El importe no cabe en el documento. Revise la cantidad y el precio. ' +
    'Si ha usado el lector, lea el código en la columna de artículo.';
  SPreguntaTotalMaximoLinea =
    'El total de la línea (%s) supera el máximo por línea de la ' +
    'empresa (%s).' + #13#10 + '¿Es correcto?';
  SErrorConfirmacionTotalLineaNoConfigurada =
    'No se ha configurado la confirmación del total máximo por línea.';
  SCasillaEnviarDocumentoEmail = 'Enviar por email';
  SParametroAplicacionCorreoFaltante =
    '  - Parámetros de la aplicación';
  SUrlServicioWebCorreoFaltante =
    '  - URL general del servicio web';
  SApiKeyInstalacionCorreoFaltante =
    '  - API key / token de la instalación';
  SReferenciaInstalacionCorreoFaltante =
    '  - Referencia global de la instalación';
  SErrorParametrosCorreoNoConfigurados =
    'Configure primero estos parámetros (Parámetros de la aplicación -> ' +
    'Servicios web):' + #13#10 + '%s';
  SAccionBorrarEmpresa = 'borrar';
  SAccionEditarEmpresa = 'editar';
  SAccionCrearEmpresa = 'crear';
  SCaptionFamiliaFiltroInforme = 'Familia';
  SCaptionIncluirFiltroInforme = 'Incluir';
  SCaptionCodigoFiltroInforme = 'Código';
  SCaptionAlmacenesFiltroInforme = 'Almacenes';
  SCaptionProveedoresFiltroInforme = 'Proveedores';
  SCaptionTemporadasFiltroInforme = 'Temporadas';
  SCaptionArticulosFiltroInforme = 'Artículos';
  SAvisoProcesoGeneradorLanzado = '-- Proceso %d lanzado.';
  // Botones sobre las rejillas de detalle (inLibBotonesDetalle).
  SBotonAnadirDetalle = 'Añadir';
  SBotonBorrarDetalle = 'Borrar';
  SHintAnadirDetalle = 'Añadir una línea';
  SHintBorrarDetalle = 'Borrar la línea seleccionada';



  // Textos de interfaz y validación revisados en noviembre de 2026.
  STextoCambioDeClienteFilaNoActualizadaComun =
    'Cambio de cliente: fila no actualizada';
  STextoLaConexionDeConfiguracionDeCamposNoComun =
    'La conexión de configuración de campos no está activa.';
  STextoLaConexionDeEstructuraNoEstaActivaComun =
    'La conexión de estructura no está activa.';
  STextoNoSeHaIndicadoLaClaseDelComun =
    'No se ha indicado la clase del data module.';
  STextoElDataModuleSNoEsDeComun =
    'El data module %s no es de la clase %s.';
  STextoElIdentificadorNoPuedeEstarVacioComun =
    'El identificador no puede estar vacío';
  STextoIdentificadorDeBaseDeDatosNoValidoComun =
    'Identificador de base de datos no válido: %s';
  STextoIdentificadorDeGuiaNoValidoSComun =
    'Identificador de guía no válido: %s';
  STextoElDatasetMasterNoEsUnaConsultaComun =
    'el dataset master no es una consulta UniDAC';
  STextoLaConsultaMasterNoContieneSqlComun =
    'la consulta master no contiene SQL';
  STextoLaGuiaNoDefineColumnasORelacionesComun =
    'la guia no define columnas o relaciones validas';
  STextoDebeIndicarLaEmpresaDeSesionComun =
    'Debe indicar la empresa de sesion';
  STextoLaConexionDeLicenciaNoEstaActivaComun =
    'La conexión de licencia no está activa.';
  STextoDebeSeleccionarAlMenosUnObjetoDeComun =
    'Debe seleccionar al menos un objeto de base de datos';
  STextoLaUnidadDeTrabajoDeMovimientosYaComun =
    'La unidad de trabajo de movimientos ya está iniciada';
  STextoLaUnidadDeTrabajoDeMovimientosNoComun =
    'La unidad de trabajo de movimientos no está iniciada';
  STextoUnMovimientoDeAlmacenNoPuedeTenerComun =
    'Un movimiento de almacén no puede tener cantidad cero';
  STextoLaConexionDePermisosNoEstaActivaComun =
    'La conexión de permisos no está activa.';
  STextoLeertotalmaximolineaempresaFaltaLaConexionComun =
    'LeerTotalMaximoLineaEmpresa: falta la conexión.';
  STextoTvigilantetotalmaximolineaFaltaElDatasetDeLineasComun =
    'TVigilanteTotalMaximoLinea: falta el dataset de líneas.';
  STextoTvigilantetotalmaximolineaFaltaElLectorDelMaximoComun =
    'TVigilanteTotalMaximoLinea: falta el lector del máximo.';
  STextoLaConexionDeValoresAutomaticosNoEstaComun =
    'La conexión de valores automáticos no está activa.';
  SCajaEnAlmacenTransito =
    'Un almacén de tránsito no puede tener cajas. Solo se usa en traspasos.';
  SPreguntaBorrarAlmacen = '¿Desea eliminar el almacén «%s»?';
  SAvisoCajaAuxiliar =
    'Al guardar la primera caja, ViraCash crea también la caja 99 ' +
    '«Caja auxiliar» para devoluciones entre empresas.';
  STextoParaUsarLaCajaNuevaEnElComun =
    'Para usar la caja nueva en el TPV, configure sus series de ' +
    'factura simplificada y rectificativa en Archivo > Empresas > ' +
    'Series, indicando este almacén y el código de caja.';
  STextoCodigoNombreHexOBotonParaElegirComun =
    'Código, nombre, HEX o botón para elegir color';
  STextoCodigoNombreOHexDelColorBasicoComun =
    'Código, nombre o HEX del color básico';
  STextoIntroduzcaElValorYPulseEntrarComun =
    'Introduzca el valor y pulse Entrar';
  STextoColumnasAlPortapapelesComun =
    ' columnas al portapapeles.';
  STextoSDRegistrosEnDMsComun =
    '%s: %d registros en %d ms';
  STextoOkFilasAfectadasDEnDMsComun =
    '-- [OK] Filas afectadas: %d en %d ms';
  STextoSDFilasAfectadasEnDMsComun =
    '%s: %d filas afectadas en %d ms';
  STextoEjecucionCanceladaPorElUsuarioComun =
    '-- Ejecución cancelada por el usuario.';
  STextoLineasAnadidasAlAlbaranDesdeElPedidoComun =
    'Líneas añadidas al albarán desde el pedido %s/%s';
  STextoAlbaranCreadoDesdeElPedidoSSComun =
    'Albarán creado desde el pedido %s/%s';
  STextoAlbaranComun =
    'Albarán';
  STextoDelimiterSinSeparadorComun =
    'DELIMITER sin separador.';
  STextoRestaurandoSqlComun =
    'Restaurando SQL';
  STextoPreparandoLaBaseDeDatosComun =
    'Preparando la base de datos';
  STextoConectandoParaRestaurarComun =
    'Conectando para restaurar';
  STextoNivelDeBalanceInvalidoComun =
    'Nivel de balance inválido';
  STextoBalanceDeAlmacenPorTallasComun =
    'BALANCE DE ALMACEN POR TALLAS';
  STextoBalanceDeAlmacenSinTallasComun =
    'BALANCE DE ALMACEN SIN TALLAS';
  STextoConceptoComun =
    'Concepto';
  STextoColorComun =
    'Color';
  STextoCdadComun =
    'Cdad.';
  STextoCantidadComun =
    'Cantidad';
  STextoPrecioComun =
    'Precio';
  STextoImporteComun =
    'Importe';
  STextoVentasComun =
    'Ventas';
  STextoTotalComun =
    'TOTAL';
  STextoTotalComun2 =
    'TOTAL ';
  STextoFamiliaComun =
    'FAMILIA  ';
  STextoArticuloComun =
    'ARTICULO  ';
  STextoTotalGeneralComun =
    'TOTAL GENERAL';
  STextoCamposDeSalidaObligatoriosAusentesSComun =
    'Campos de salida obligatorios ausentes [%s].';
  STextoElSqlEstaVacioComun =
    'El SQL está vacío.';
  STextoSoloSeAdmiteUnaSentenciaSqlComun =
    'Solo se admite una sentencia SQL.';
  STextoElSqlContieneUnaOperacionDdlNoComun =
    'El SQL contiene una operación DDL no permitida.';
  STextoSeEsperabaUnaSentenciaSComun =
    'Se esperaba una sentencia %s.';
  STextoParametrosEsperadosSEncontradosSComun =
    'Parámetros esperados [%s], encontrados [%s].';
  STextoElRepositorioDeLaDefinicionEstaVacioComun =
    'El repositorio de la definición está vacío.';
  STextoLaOperacionDeLaDefinicionEstaVaciaComun =
    'La operación de la definición está vacía.';
  STextoLaVersionDeLaDefinicionDebeSerComun =
    'La versión de la definición debe ser mayor que cero.';
  STextoUnaLecturaDebeDeclararSusCamposDeComun =
    'Una lectura debe declarar sus campos de salida obligatorios.';
  STextoLaPoliticaDeLecturaConFallbackSoloComun =
    'La política de lectura con fallback solo admite consultas o ' +
    'procedimientos que devuelvan datos.';
  STextoUnaLecturaNoPuedeUsarLaPoliticaComun =
    'Una lectura no puede usar la política de escritura ' +
    'transaccional.';
  STextoRepresentacionFnmtComun =
    'Representación FNMT';
  STextoNominalFnmtComun =
    'Nominal FNMT';
  STextoDatosDeEntradaVaciosComun =
    'Datos de entrada vacíos';
  STextoErrorAlDecodificarBase64Comun =
    'Error al decodificar Base64';
  STextoErrorDuranteLaDesencriptacionComun =
    'Error durante la desencriptación';
  STextoDescripcionComun =
    'Descripción';
  STextoStockComun =
    'Stock';
  STextoElPerfilDeArranqueDebeSerUnComun =
    'El perfil de arranque debe ser un nombre de archivo INI.';
  STextoLaRutaDelIniDeUsuarioNoComun =
    'La ruta del INI de usuario no puede estar vacía.';
  STextoPasswordenNoContieneUnaContrasenaAesValidaComun =
    'PasswordEn no contiene una contraseña AES válida.';
  STextoDeudoresPorEmpresaYTiendaComun =
    'DEUDORES POR EMPRESA Y TIENDA';
  STextoExtractoDeCuentaDelClienteComun =
    'EXTRACTO DE CUENTA DEL CLIENTE';
  STextoSituacionActualADateImportesEnComun =
    'Situación actual a %s · Importes en €';
  STextoEmpresaComun =
    'Empresa';
  STextoTiendaComun =
    'Tienda';
  STextoPendienteDesdeComun =
    'Pendiente desde';
  STextoAntiguedadDiasComun =
    'Antigüedad (días)';
  STextoPendienteComun =
    'Pendiente';
  STextoFechaComun =
    'Fecha';
  STextoDepositoComun =
    'Depósito';
  STextoEstadoComun =
    'Estado';
  STextoEntregadoComun =
    'Entregado';
  STextoPaginaPageDeTotalpagesComun =
    'Página %s de %s';
  STextoNoSeEncuentraElDocumentoParaRecuperarComun =
    'No se encuentra el documento para recuperar su edición.';
  STextoEstructuraCorrectaComun =
    'Estructura correcta.';
  STextoLaBaseDeDatosSNoExisteComun =
    'La base de datos "%s" no existe en el servidor.';
  STextoLaBaseDeDatosSExistePeroComun =
    'La base de datos "%s" existe, pero faltan los siguientes ' +
    'objetos requeridos:';
  STextoErrorDeConexionComun =
    'Error de conexión: ';
  STextoEstadoDesconocidoComun =
    'Estado desconocido.';
  STextoNoSeHaConfiguradoElLectorDeComun =
    'No se ha configurado el lector de estructura.';
  STextoLibroDeExcelXlsxXlsxComun =
    'Libro de Excel (*.xlsx)|*.xlsx';
  STextoSeNecesitanAlMenosDosEfectosParaComun =
    'Se necesitan al menos dos efectos para fusionar.';
  STextoApartadoDesconocidoSComun =
    'Apartado desconocido: %s';
  STextoFaltaElObjetoSComun =
    'Falta el objeto "%s"';
  STextoElEsquemaIdealNoEsJsonComun =
    'El esquema ideal no es JSON';
  STextoNoSeHaConfiguradoElRepositorioDeComun =
    'No se ha configurado el repositorio de licencia.';
  STextoLogNoProporcionadoComun =
    'Log no proporcionado.';
  STextoTotalArticuloComun =
    'TOTAL ARTÍCULO ';
  STextoArticuloComun2 =
    'Artículo';
  STextoAlmacenComun =
    'Almacén';
  STextoMovimientosDeVentasPorArticulosYFechasComun =
    'MOVIMIENTOS DE VENTAS POR ARTÍCULOS Y FECHAS';
  STextoElTamanoDelLoteDebeSerMayorComun =
    'El tamaño del lote debe ser mayor que cero';
  STextoNoSeHaConfiguradoElRepositorioDeComun2 =
    'No se ha configurado el repositorio de permisos.';
  STextoElServidorDeBaseDeDatosNoComun =
    'El servidor de base de datos no puede estar vacío.';
  STextoElPuertoDeBaseDeDatosNoComun =
    'El puerto de base de datos no es válido.';
  STextoLaBaseDeDatosNoPuedeEstarComun =
    'La base de datos no puede estar vacía.';
  STextoElUsuarioDeBaseDeDatosNoComun =
    'El usuario de base de datos no puede estar vacío.';
  STextoLaRutaDeLaCopiaNoPuedeComun =
    'La ruta de la copia no puede estar vacía.';
  STextoElPropietarioNoProporcionaIregistrologComun =
    'El propietario no proporciona IRegistroLog.';
  STextoNoSeHaConfiguradoElRepositorioDeComun3 =
    'No se ha configurado el repositorio de valores automáticos.';
  STextoTotalVentasDComun =
    'Total Ventas: %d';
  STextoTotalCobradoSComun =
    'Total Cobrado: %s €';
  STextoNombreDeAdjuntoNoValidoComun =
    'Nombre de adjunto no válido.';
  STextoNombreAlmacenComun =
    'Nombre almacén';
  STextoFamiliaComun2 =
    'Familia';
  STextoSkuComun =
    'SKU';
  STextoLoteComun =
    'Lote';
  STextoCaducidadComun =
    'Caducidad';
  STextoDiasParaCaducarComun =
    'Días para caducar';
  STextoValorTotalComun =
    'Valor total';
  STextoTotalesPorAlmacenComun =
    'Totales por almacén';
  STextoEfectoComun =
    'Efecto';
  STextoTipoComun =
    'Tipo';
  STextoProveedorComun =
    'Proveedor';
  STextoNombreProveedorComun =
    'Nombre proveedor';
  STextoSituacionComun =
    'Situación';
  STextoFechaSeleccionadaComun =
    'Fecha seleccionada';
  STextoVencimientoComun =
    'Vencimiento';
  STextoDiasComun =
    'Días';
  STextoFechaDocumentoComun =
    'Fecha documento';
  STextoFechaValorComun =
    'Fecha valor';
  STextoPagadoComun =
    'Pagado';
  STextoCompensadoComun =
    'Compensado';
  STextoRemesaComun =
    'Remesa';
  STextoBancoRemesaComun =
    'Banco remesa';
  STextoTotalesNivelDComun =
    'Totales nivel %d';
  STextoListaSInexistenteComun =
    'Lista %s inexistente';
  STextoFinaliceLaOperacionActualAntesDeRetirarComun =
    'Finalice la operación actual antes de retirar.';
  STextoGuardePrimeroLaTarifaComun =
    'Guarde primero la tarifa.';
  STextoInstaleLaActualizacion727Comun =
    'Instale la actualización 727.';
  STextoHayUnaTransaccionEnCursoComun =
    'Hay una transacción en curso.';
  STextoLaTarifaYaNoExisteComun =
    'La tarifa ya no existe.';
  STextoReferenciaProveedorComun =
    'Referencia proveedor';
  STextoTallaComun =
    'Talla';
  STextoPestanaComun =
    'Pestaña';
  STextoMarcaComun =
    'Marca';
  STextoTemporadaComun =
    'Temporada';
  STextoLoteSerieComun =
    'Lote / serie';
  STextoDetalleLoteComun =
    'Detalle lote';
  STextoPrecioPorUnidadComun =
    'Precio por unidad';
  STextoFechaAplicacionComun =
    'Fecha aplicación';
  STextoCopaComun =
    'Copa';
  STextoClienteComun =
    'Cliente';
  STextoNombreComun =
    'Nombre';
  STextoDireccionComun =
    'Dirección';
  STextoDireccionAdicionalComun =
    'Dirección adicional';
  STextoCodigoPostalComun =
    'Código postal';
  STextoPoblacionComun =
    'Población';
  STextoProvinciaComun =
    'Provincia';
  STextoPaisComun =
    'País';
  STextoTransitoComun =
    'Tránsito';
  STextoEmpresaOrigenComun =
    'Empresa origen';
  STextoOrigenComun =
    'Origen';
  STextoEmpresaDestinoComun =
    'Empresa destino';
  STextoDestinoComun =
    'Destino';
  STextoCargaComun =
    'Carga';
  STextoDocumentoComun =
    'Documento';
  STextoOperacionComun =
    'Operación';
  STextoFechaDeCargaComun =
    'Fecha de carga';
  STextoUnidadesComun =
    'Unidades';
  STextoParametrosDeCajaNoDisponiblesComun =
    'Parámetros de caja no disponibles.';

  SLimiteGlobalCuenta =
    'Límite global: %s';

  SSinLimiteCuenta =
    'Sin límite';

  STotalPendienteClienteCuenta =
    'Total pendiente del cliente: %s';

  STotalPendienteCuenta =
    'TOTAL PENDIENTE: %s';
  SErrorPorcentajeIvaFueraRango =
    'Los porcentajes de IVA y de recargo deben estar entre 0 y 100.';
  SErrorPeriodoIvaRepetido =
    'La zona %s ya tiene otro tipo de IVA en esas fechas.' + sLineBreak +
    'Revise «Validez Desde» y «Validez Hasta», o cierre antes el ' +
    'periodo anterior.';
  SCaptionEmpresasFiltroInforme =
    'Empresas';
  SErrorSerieEmpresaSinTipo =
    'Elija el tipo de documento de la serie %s.';
  SErrorSerieEmpresaTipoInexistente =
    'El tipo de documento %s no existe. Elíjalo en la lista.';
  SErrorSerieEmpresaAlmacenInexistente =
    'El almacén %s no existe. Elíjalo en la lista o deje la casilla ' +
    'vacía.';
  SErrorSerieEmpresaCajaInexistente =
    'La caja %s no existe en el almacén indicado. Elíjala en la lista ' +
    'o deje la casilla vacía.';
  SErrorSerieEmpresaFechas =
    'La fecha «Desde» (%s) es posterior a la fecha «Hasta» (%s).';
  SErrorSerieEmpresaRepetida =
    'La serie %s ya está dada de alta en esas fechas para el mismo ' +
    'tipo de documento, almacén y caja.';
  SErrorSerieEmpresaDosPorDefecto =
    'La serie %s ya está marcada «Por defecto» para el mismo tipo de ' +
    'documento, almacén y caja. Quítele antes la marca o póngale una ' +
    'fecha «Hasta» ya pasada.';
  SErrorProveedorConArticulos =
    'No se puede borrar el proveedor %s: lo usan %d artículos (por ' +
    'ejemplo, %s). Quítelo antes de esos artículos o, si ya no trabaja ' +
    'con él, desmarque «Activo» en su ficha.';
  SErrorProveedorConDocumentos =
    'No se puede borrar el proveedor %s porque aparece en documentos de ' +
    'compra (por ejemplo, %s). Si ya no trabaja con él, desmarque ' +
    '«Activo» en su ficha.';
  SPedidoDelProveedor = 'el pedido %s';
  SAlbaranDelProveedor = 'el albarán %s';
  SFacturaDelProveedor = 'la factura %s';
  SDevolucionDelProveedor = 'la devolución %s';
  SEfectoDelProveedor = 'el efecto de pago de la factura %s';
  SAvisoFilaSinFactura =
    'Esta línea no lleva ninguna factura: no hay documento que abrir.';
  SAvisoListaVaciaSinDocumento =
    'La lista está vacía: no hay ningún documento que abrir.';
  SAvisoListaVaciaSinArticulo =
    'La lista está vacía: no hay ningún artículo que abrir.';
  SCaptionAdjuntarPantallazoError =
    'Adjuntar el pantallazo';
  SCaptionAdjuntarLogError =
    'Adjuntar el LOG reciente';
  SCaptionVerAdjuntoError =
    'Ver';
  SErrorVerAdjuntoError =
    'No se puede abrir el archivo %s.';
  SPdfFirmaTitulo =
    'Firma';
  SPdfFirmaDigital =
    'Firma digital';
  SPdfFirmaDocumento =
    'Firmar el documento';
  SPdfFirmaLugar =
    'Lugar';
  SPdfFirmaMotivo =
    'Motivo';
  SPdfFirmaContacto =
    'Contacto';
  SPdfFirmaCertificado =
    'Certificado';
  SPdfFirmaArchivo =
    'Archivo:';
  SPdfFirmaContrasena =
    'Contraseña';
  SPdfFirmaGuardarContrasena =
    'Guardar la contraseña';
  SPdfFirmaAvisoContrasena =
    '¡Atención! Guardar la contraseña puede no ser seguro.';
  SPdfFirmaInformacion =
    'Información adicional';
  SPdfFirmaDescripcion =
    'Descripción';
  SPdfFirmaRellenar =
    'Autorrellenar';
  SPdfFirmaPropiedades =
    'Propiedades de la firma';
  SPdfFirmaBotonPropiedades =
    'Propiedades...';
  SPdfFirmaBotonCertificado =
    'Certificado...';
  SPdfFirmaFormato =
    'Formato';
  SPdfFirmaMetodo =
    'Método';
  SPdfFirmaSeparada =
    'Firma separada';
  SPdfFirmaIncluida =
    'Firma incluida';
  SPdfFirmaCadena =
    'Cadena de certificados';
  SPdfFirmaElegir =
    'Seleccionar certificado';
  SPdfFirmaAlmacen =
    'Origen del certificado';
  SPdfFirmaArchivoPfx =
    'Archivo PFX';
  SPdfFirmaSinMayusculas =
    'No distinguir mayúsculas';
  SPdfFirmaTitular =
    'Titular';
  SPdfFirmaEmisor =
    'Emisor';
  SPdfFirmaCaducados =
    'Admitir certificados caducados';
  SPdfFirmaSoloGost =
    'Solo certificados GOST';
  SPdfFirmaVentana =
    'Firma y certificado';
  SPdfFirmaMetodoFirma =
    'Método de firma';
  SPdfFirmaSelloTiempo =
    'Sello de tiempo';
  SPdfFirmaBotonVentana =
    'Propiedades y certificado...';
  SPdfFirmaApartadoFirma =
    '--- Firma ---';
  SPdfFirmaApartadoCertificado =
    '--- Certificado ---';
  SPdfFirmaSinCertificado =
    '<Sin certificado>';
  SPdfFirmaEncontrados =
    'Certificados encontrados';
  SPdfFirmaAutofirmado =
    'Autofirmado';
  SPdfFirmaValidez =
    'Validez';
  SPdfFirmaAnadir =
    'Añadir una firma';
  SPdfFirmaNombreObjeto =
    'Nombre del objeto de firma';
  SPdfFirmaPredeterminada =
    'Predeterminada';
  SPdfFirmaSinDefinir =
    'sin definir';
  SPdfFirmaInvisible =
    'invisible';
  SPdfFirmaVisible =
    'visible';
  SPdfFirmaVacia =
    'vacía';
  SPdfFirmaErrorVentana =
    'No se pudo firmar el PDF';
  SPdfFirmaGuardarRegistro =
    'Guardar el registro';
  SPdfFirmaIgnorarCertificado =
    'Ignorar el certificado';
  SPdfFirmaErrorSinCertificado =
    'No hay ningún certificado elegido';
  SPdfFirmaErrorArchivoNoExiste =
    'No se encuentra el archivo del certificado';
  SPdfFirmaErrorArchivoSinIndicar =
    'Falta indicar el archivo del certificado';
  SPdfFirmaErrorCertificadoNoExiste =
    'No se encuentra el certificado';
  SPdfFirmaErrorPfxNoExiste =
    'No se encuentra el archivo PFX';
  SPdfFirmaErrorPfxSinIndicar =
    'Falta indicar el archivo PFX';
  SPdfFirmaErrorContrasena =
    'La contraseña no es correcta';
  SPdfFirmaErrorTsa =
    'La dirección del sello de tiempo (TSA) no es correcta';
  SPdfFirmaErrorLeerCertificado =
    'No se puede leer el certificado';
  SPdfFirmaErrorArchivoNoValido =
    'El archivo de certificado no es válido';
  SPdfFirmaErrorPreparar =
    'No se pudo preparar la firma';
  SPdfFirmaErrorCalcular =
    'No se pudo calcular la firma';
  SPdfFirmaErrorVarios =
    'Hay varios certificados que coinciden con la búsqueda';
  SPdfFirmaErrorFirmar =
    'No se pudo firmar. Compruebe la contraseña.';
  SPdfFirmaErrorFormato =
    'El método Fast Report solo admite el formato CADES_BES';
  SPdfFirmaErrorMetodoPfx =
    'El método Fast Report necesita el certificado en un archivo PFX';
  SAvisoFirmaEjecutableTitular =
    'Este ejecutable de ViraCash no lleva la firma digital de %s ' +
    '(certificado de validación extendida).' + sLineBreak +
    '' + sLineBreak +
    '%s' + sLineBreak +
    '' + sLineBreak +
    'Si no lo ha instalado usted o su distribuidor, no lo use y ' +
    'póngase en contacto con el soporte.';
  SErrorDocumentoCorreoNoEncontrado =
    'No se encuentra el documento %s en la base de datos.';
  SErrorDocumentoNoEnviadoCorreo =
    'No se pudo enviar el documento (%s) por correo electrónico.';
  SErrorPdfTemporalCorreoDocumento =
    'No se pudo generar el PDF del documento (%s) para enviarlo por ' +
    'correo electrónico.';
  SInfoFiltroGrupo =
    'Grupo: %s';
  SInfoFiltroSinCondiciones =
    '(sin condiciones)';
  SInfoFiltroTodosUsuarios =
    'Todos los usuarios';
  SInfoFiltroUsuario =
    'Usuario: %s';
  STituloCompartirFiltroGrupo =
    'Compartir filtro con grupo';
  STituloCompartirFiltroUsuario =
    'Compartir filtro con usuario';
  SInfoFormularioGridGuias =
    'Formulario: %s';
  STituloGuiasGrid =
    'Guías del grid';
  SInfoSeleccionarCamposRelacionGuia =
    '  (seleccione los campos master y detail)';
  SInfoSeleccionarTablaGuia =
    'Seleccione una tabla.';
  SInfoDatasetInformeSinCampos =
    '%s  (sin campos)';
  SInfoDatasetInformeSinNombre =
    '(sin nombre)';
  SInfoInformeFormato =
    'Informe: %s   ·   Formato: %s';
  SInfoInformeFormatoGlobal =
    'Informe: %s   ·   Formato: (global)';
  SInfoReportGuiasNoDisponible =
    '(Informe no disponible)';
  STituloGuiasInforme =
    'Guías del informe';
  SItemNuevoFormatoWizard =
    '<< Nuevo formato >>';
  SSubtituloPasoFormatoWizard =
    'Elija un formato existente o cree uno nuevo. El nombre y el ' +
    'permiso quedan fijados durante toda la edición.';
  SSubtituloPasoGuiasWizard =
    'Consulte los datasets disponibles del informe y configure las ' +
    'guías auxiliares que se ligarán al formato.';
  STituloPasoFormatoWizard =
    'Paso 1 de 2 — Formato a editar';
  STituloPasoGuiasWizard =
    'Paso 2 de 2 — Guías de datos';
  SAvisoIbanCuentaObligatorio =
    'Falta el IBAN de la cuenta. Escríbalo antes de guardarla.';

implementation

end.
