{******************************************************************************}
{                                                                              }
{  Módulo:       inLibMsgIntegraciones                                         }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       29/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Mensajes de servicios externos, nube y ventas web.                        }
{******************************************************************************}
unit inLibMsgIntegraciones;

interface

resourcestring
  STituloCierreColaPrestaShop =
    'PrestaShop está enviando un artículo';
  STextoCierreColaPrestaShop =
    'Esta instancia está procesando un artículo de la cola de PrestaShop. ' +
    'Elija cómo desea cerrar ViraCash.';
  SBotonEsperarCierrePrestaShop = 'Esperar';
  SPistaEsperarCierrePrestaShop =
    'Finaliza únicamente el artículo actual y después cierra.';
  SBotonForzarCierrePrestaShop = 'Cerrar de todos modos';
  SPistaForzarCierrePrestaShop =
    'Espera la petición HTTP actual, reencola el artículo y después cierra.';
  SBotonCancelarCierrePrestaShop = 'Cancelar cierre';
  SPistaCancelarCierrePrestaShop =
    'Mantiene ViraCash abierto y reanuda el consumo de la cola.';
  SErrorPendientesOtraBase =
    'Los scripts guardados pertenecen a otra base de datos o no tienen ' +
    'identificado su destino. Use Comprobar actualizaciones para ' +
    'calcular lo que necesita la base abierta.';
  SColaEsperandoPrimerCiclo = 'Cola activada. Esperando el primer ciclo.';
  SColaSinIncidencias =
    'Comprobación terminada sin incidencias en las últimas %d horas.';
  SColaIncidenciaGuardada = '%s - Registro %s: %s';
  SColaWsSinConfiguracion =
    'Falta URL, API key o referencia de instalación.';
  SColaEnviandoRegistro = 'Enviando registro %d.';
  SColaRegistroEnviado = 'Registro %d enviado correctamente.';
  SColaErrorRegistro = 'Registro %d: %s';
  SColaHaciendaNoDisponible =
    'El cliente de envío a la AEAT no está disponible.';
  SColaHaciendaAceptada = 'Registro %d aceptado por la AEAT (%s).';
  SColaHintEstado = '%s (últimas %d horas): %s';
  SColaHintUltimoEvento = 'Último evento (%s): %s';
  SColaHintIncidencia = 'Incidencia pendiente: %s';
  SColaHintAbrir = 'Doble clic para abrir la cola.';
  SColaEstadoCorrecto = 'Todo va bien';
  SColaEstadoOcupado = 'Ocupado';
  SColaEstadoIncidencia = 'Errores o incidencias';
  SColaNombreWs = 'wsWeb';
  SColaNombreHacienda = 'Hacienda (AEAT)';
  SColaNombrePrestaShop = 'PrestaShop';
  // FZ-ISSUE-310: botón «Enviar ya» de las pantallas de cola
  SConfirmarEnviarYaCola =
    'Se enviarán ahora %d filas pendientes o con error. Las filas con ' +
    'error vuelven a pendientes y las enviadas o en proceso no se ' +
    'tocan. ¿Continuar?';
  SAvisoColaPrestaShopParada =
    'No se ha enviado nada. Active «Sincronizar stock y precios» en ' +
    'Parámetros del entorno > PrestaShop.';
  SInfoEnviarYaColaSinFilas =
    'No hay filas pendientes ni con error que enviar.';
  SErrorDivisaNoEncontrada =
    'Divisa "%s" no encontrada en el resultado';
  SErrorHttpDivisas = 'HTTP %d: %s';
  SErrorRedDivisas = 'Error de red: %s';
  SErrorJsonDivisas = 'Respuesta JSON inválida';
  SErrorPruebaPilaJcl =
    'Prueba forzada con /teststack [%s]: JCL stack trace activo';
  SErrorHttpCripto = 'HTTP %d: %s';
  SErrorRedCripto = 'Error de red: %s';
  SErrorJsonCripto = 'Respuesta JSON inválida';
  SErrorRespuestaHttpViraCashApi = 'Respuesta HTTP %d';
  SErrorViraCashApiNoConfigurada =
    'La API de ViraCash no está configurada.';
  SErrorEnvioViraCashApiCancelado =
    'Envío cancelado antes de recibir la respuesta del servidor.';
  SInfoEventoViraCashApiRecibido =
    'Evento recibido correctamente.';
  SInfoConsultaViraCashApiRealizada =
    'Consulta realizada correctamente.';
  SInfoDocumentoViraCashApiGuardado =
    'Documento guardado en %s';
  SInfoDocumentoViraCashApiDescargado =
    'Documento descargado.';
  SErrorRespuestaAjenaViraCashApi =
    'Respuesta HTTP %d no reconocida como de la API de ViraCash ' +
    '(redirección, servicio saturado o cuerpo no válido).';
  SErrorDescargaTraduccion =
    'No se pudo descargar la traducción: %s';
  SErrorPaqueteTraduccionInvalido =
    'El paquete de traducción no es válido: %s';
  SErrorConexionTraduccionNoDisponible =
    'No está disponible la conexión para instalar la traducción.';
  SErrorTraduccionTransaccionActiva =
    'No se puede instalar la traducción mientras hay una transacción activa.';
  SErrorTraduccionSinFilas =
    'El paquete no ha instalado ninguna traducción para %s.';
  SProgresoTraduccionPreparando =
    'Preparando la descarga de %s...';
  SProgresoTraduccionDescargando =
    'Descargando el paquete de traducción...';
  SProgresoTraduccionValidando =
    'Validando el manifiesto y las huellas SHA-256...';
  SProgresoTraduccionEjecutando =
    'Ejecutando %s (%d de %d)...';
  SProgresoTraduccionComprobando =
    'Comprobando el catálogo instalado...';
  SProgresoTraduccionDisponible =
    'La traducción ya está descargada y disponible.';
  SProgresoTraduccionAplicando =
    'Aplicando la traducción a la interfaz...';
  SProgresoTraduccionCompletada =
    'Traducción descargada y aplicada correctamente.';
  SErrorRespuestaFormateadorSqlVacia =
    'Respuesta vacía del servicio de formateo SQL';
  SErrorRespuestaFormateadorSqlInesperada =
    'Respuesta JSON inesperada del formateador SQL';
  SErrorEncolarVentaWebservice =
    'No se pudo encolar la venta %s\%s para el webservice.';
  SErrorVentasWsJsonNoRegistrado =
    'El serializador JSON de ventas no está registrado.';
  SErrorVentasWsColaNoRegistrada =
    'La persistencia de la cola de ventas no está registrada.';
  SErrorApiKeyInstalacionFaltante =
    'Falta la API key de la instalación.';
  SErrorDeclaracionWebserviceOtraVersion =
    'El webservice devolvió una declaración de otra versión.';
  // R10 - Importación de pedidos PrestaShop
  SCaptionConectandoPrestaShop = 'Conectando con PrestaShop...';
  SCaptionRecuperadosPedidos = 'Recuperados %d pedidos';
  SCaptionNoRecuperadosPedidos = 'No se pudieron recuperar pedidos';
  SCaptionImportandoPedido = 'Importando %s...';
  SCaptionErrorImportandoPedido = 'Error en %s: %s';
  SCaptionSinPedidosNuevosPrestaShop =
    'No hay pedidos nuevos desde la última importación';
  SErrorPrestaShopHttp = 'PrestaShop respondió HTTP %d a %s';
  // R11 - Actualizacion de la aplicacion
  SErrorActualizacionesNoConfiguradas =
    'El servicio de actualizaciones no está configurado.';
  SErrorRespuestaActualizacionNoValida =
    'El servicio de actualizaciones devolvió una respuesta no válida.';
  SErrorServidorActualizacionHttp =
    'El servidor de actualizaciones respondió HTTP %d.';
  SErrorTamanoActualizacionNoCoincide =
    'El tamaño de la descarga no coincide con el publicado.';
  SErrorHuellaActualizacionNoCoincide =
    'La huella SHA-256 de la descarga no coincide con la publicada.';
  SErrorEntradaActualizacionNoDeclarada =
    'La versión publicada no declara ese fichero.';
  SErrorEntradaZipActualizacionAusente =
    'El paquete comprimido no contiene %s.';
  SErrorZipActualizacionConVariasEntradas =
    'El paquete comprimido contiene más de un fichero.';
  SErrorArchivoActualizacionNoEjecutable =
    'El archivo descargado no es un ejecutable válido.';
  SErrorArquitecturaActualizacionNoCoincide =
    'La actualización no corresponde a la arquitectura instalada.';
  SErrorEjecutableNuevoAusente =
    'No se encuentra el ejecutable descargado: %s';
  SErrorEjecutableAnteriorAusente =
    'No se conserva ningún ejecutable anterior de %s.';
  SErrorSitioEjecutableAnteriorOcupado =
    'No se pudo apartar el ejecutable actual: los nombres conservados ' +
    'están ocupados.';
  SErrorRenombrarEjecutableActual =
    'No se pudo renombrar el ejecutable actual: %s';
  SErrorCopiarEjecutableNuevo =
    'No se pudo copiar el nuevo ejecutable: %s';
  SErrorRestaurarEjecutableAnterior =
    'No se pudo devolver a su sitio el ejecutable anterior. Se conserva ' +
    'en: %s';
  SErrorConexionActualizacionNoDisponible =
    'No hay conexión con la base de datos para aplicar los scripts.';
  SErrorComprobacionScriptsVacia =
    'No se ha descargado la comprobación de scripts aplicados.';
  SErrorScriptActualizacionAusente =
    'No se encuentra el script descargado: %s';
  SErrorScriptActualizacionVacio =
    'El script descargado está vacío: %s';
  SErrorHuellaScriptActualizacionNoCoincide =
    'La huella SHA-256 del script no coincide con la publicada.';
  SInfoConsultandoActualizaciones =
    'Consultando si hay una versión nueva...';
  SInfoDescargandoActualizacion =
    'Descargando %s...';
  SInfoDescomprimiendoActualizacion =
    'Descomprimiendo %s...';
  SInfoComprobandoScriptsAplicados =
    'Comprobando qué scripts faltan en esta base de datos...';
  SInfoSinVersionesPublicadas =
    'El servicio todavía no ha publicado ninguna versión.';
  SAvisoVersionInstaladaSuperior =
    'La versión instalada (%s) es superior a la publicada en el ' +
    'webservice (%s). No hay una versión más reciente del programa ' +
    'para instalar.';
  SInfoVersionInstaladaAlDia =
    'La versión instalada (%s) ya es la última publicada.';
  SInfoVersionAlDiaSinScripts =
    'La versión instalada (%s) ya es la última publicada y esta base de ' +
    'datos tiene aplicados todos sus scripts.';
  SInfoScriptsActualizacionAplazados =
    'Quedan %d scripts sin aplicar. Se ofrecerán en el siguiente ' +
    'arranque o desde Comprobar actualizaciones.';
  SInfoActualizacionSinCopiaPrevia =
    'No se ha realizado la copia de seguridad previa. ' +
    'No se ha aplicado ninguna actualización a la base de datos.';
  SInfoScriptsActualizacionCancelados =
    'Se ha cancelado la aplicación de scripts: quedan %d sin aplicar, ' +
    'que se ofrecerán en el siguiente arranque.';
  SInfoActualizacionInstalada =
    'La versión %s queda instalada y entrará en el siguiente arranque.';
  SInfoAplicandoScriptActualizacion =
    'Aplicando %s (%d de %d)...';
  SInfoRevirtiendoScriptActualizacion =
    'Revirtiendo %s...';
  SInfoSinScriptsPendientes =
    'No hay scripts pendientes de aplicar.';
  SInfoScriptsPendientesAplicados =
    'Los scripts pendientes se han aplicado correctamente.';
  SInfoActualizacionRevertida =
    'Se ha vuelto a la versión %s.';
  SErrorScriptFaltanteNoPublicado =
    'La base necesita %s, que la versión %s no publica.';
  SErrorAplicarScriptActualizacion =
    'No se pudo aplicar %s: %s';
  SErrorRevertirScriptActualizacion =
    'No se pudo revertir %s: %s';
  SErrorSinActualizacionRevertible =
    'No hay ninguna actualización que se pueda revertir.';
  STituloComprobarActualizaciones = 'Comprobar actualizaciones';
  STituloRevertirActualizacion = 'Revertir actualización';
  SDetalleActualizacionDisponible =
    'Hay una versión nueva de ViraCash.' + sLineBreak + sLineBreak +
    'Versión instalada: %s' + sLineBreak +
    'Versión disponible: %s' + sLineBreak +
    'Publicada: %s' + sLineBreak +
    'Tamaño del programa: %s bytes' + sLineBreak +
    'Se descargarán: %s bytes' + sLineBreak +
    'Programas auxiliares: %d' + sLineBreak + sLineBreak +
    'Novedades:' + sLineBreak + '%s';
  SPreguntaInstalarActualizacionArranque =
    '¿Descargar e instalar la versión %s?' + sLineBreak + sLineBreak +
    'ViraCash se cerrará al terminar. Vuelva a abrirlo para usar la ' +
    'versión nueva y actualizar la base de datos antes de entrar.';
  SPreguntaInstalarActualizacion =
    '¿Descargar e instalar la versión %s?' + sLineBreak + sLineBreak +
    'El programa en curso seguirá funcionando; la versión nueva entrará ' +
    'la próxima vez que se abra ViraCash. El ejecutable actual se ' +
    'conserva con un guion bajo delante por si hay que volver atrás.';
  SDetalleScriptsFaltantes =
    'Esta base de datos necesita los siguientes cambios de esquema, en ' +
    'este orden:';
  SLineaScriptFaltante = '  %d  %s  (%s)';
  SPreguntaAplicarScriptsAhora =
    'Faltan %d scripts por aplicar en la base de datos.' +
    sLineBreak + sLineBreak +
    'Aplicarlos ahora puede llevar bastante tiempo y, al terminar, hay ' +
    'que salir obligatoriamente del programa y volver a abrirlo con la ' +
    'versión nueva.' + sLineBreak + sLineBreak +
    '¿Aplicarlos ahora? Si responde No quedarán guardados y se ' +
    'ofrecerán en el siguiente arranque.';
  SPreguntaAplicarScriptsAhoraMismaVersion =
    'Faltan %d scripts por aplicar en la base de datos.' +
    sLineBreak + sLineBreak +
    'No hay ninguna versión nueva del programa que instalar: es la base ' +
    'de datos la que se pone al día, y hacerlo puede llevar bastante ' +
    'tiempo.' + sLineBreak + sLineBreak +
    '¿Aplicarlos ahora? Si responde No quedarán guardados y se ' +
    'ofrecerán en el siguiente arranque.';
  STituloProcesoScriptsActualizacion =
    'Scripts de la base de datos';
  SFaseAplicandoScriptsActualizacion =
    'Aplicando los scripts que faltan en la base de datos...';
  SPreguntaModoActualizacionBBDD =
    'Faltan %d scripts por aplicar en la base de datos. Hay dos formas ' +
    'de ponerla al día:' + sLineBreak + sLineBreak +
    '- Por scripts: se aplican los que faltan, uno detrás de otro, ' +
    'respetando lo que cada uno necesita que esté antes.' + sLineBreak +
    '- Por comparación: DBComparer compara la base con el modelo de la ' +
    'versión %s y genera un único script con los cambios de tablas, ' +
    'vistas y procedimientos, en el dialecto de este servidor. Después ' +
    'se aplican los scripts que sigan faltando (los de datos).' +
    sLineBreak + sLineBreak +
    'Las dos pueden llevar bastante tiempo.%s';
  SAvisoSalirTrasScripts =
    ' Al terminar hay que salir del programa y volver a abrirlo con la ' +
    'versión nueva.';
  SBotonActualizarPorScripts = 'Por scripts';
  SBotonActualizarPorComparacion = 'Por comparación';
  SBotonActualizarMasTarde = 'Más tarde';
  SFaseDescargandoComparacion =
    'Descargando el modelo de la versión y el comparador...';
  SFaseGenerandoComparacion =
    'Comparando la base de datos con el modelo de la versión...';
  SErrorComparacionNoPublicada =
    'La versión %s no trae modelo para actualizar por comparación.';
  SErrorComparadorActualizacion =
    'DBComparer no ha podido generar el script (código %d).' +
    sLineBreak + sLineBreak + '%s';
  SErrorComparadorActualizacionNoArranca =
    'No se ha podido ejecutar el comparador %s: %s';
  SErrorConversionScriptActualizacion =
    'DBComparer no ha podido convertir el script %s al motor de la base ' +
    'de datos (código %d).' + sLineBreak + sLineBreak + '%s';
  SErrorConversionSinComparador =
    'La base de datos es %s y los scripts de la versión %s están escritos ' +
    'para MariaDB 12.13: hay que convertirlos con DBComparer, pero la ' +
    'versión no lo trae.';
  SFaseConvirtiendoScriptsActualizacion =
    'Convirtiendo los scripts a %s...';
  SAvisoMotorDistintoServidor =
    'El parámetro «Motor de la base de datos» dice %s, pero el servidor ' +
    'responde «%s», que es %s.' + sLineBreak + sLineBreak +
    'Los scripts de la actualización se convierten según ese parámetro: ' +
    'con el motor equivocado pueden fallar o dejar la base a medias.';
  SPreguntaCambiarMotorServidor =
    '¿Cambiar el parámetro a %s para todos los usuarios y seguir con la ' +
    'actualización?';
  SPreguntaMotorSoloAdministrador =
    'Solo un administrador puede cambiar el parámetro. ¿Seguir con %s de ' +
    'todas formas?';
  SAvisoMotorNoAdmitido =
    'El servidor responde «%s», que no es ninguno de los motores ' +
    'admitidos (MariaDB 12.13, MariaDB 10.14 o MySQL 8.0.41).' +
    sLineBreak + sLineBreak +
    'La actualización se hará con el parámetro «Motor de la base de ' +
    'datos», que dice %s. ¿Seguir?';
  SAvisoMotorValorPropioUsuario =
    'El parámetro se ha guardado para todos, pero su usuario o su grupo ' +
    'tiene un valor propio que manda sobre ése (%s). Revíselo en ' +
    'Parámetros. Esta actualización se hará con %s.';
  SBotonCambiarMotorBaseDatos = 'Cambiar a %s';
  SBotonSeguirConMotorBaseDatos = 'Seguir con %s';
  SBotonCancelarActualizacionMotor = 'Cancelar';
  SInfoActualizacionCanceladaMotor =
    'Actualización cancelada. Revise el parámetro «Motor de la base de ' +
    'datos» (Base de datos) antes de volver a intentarlo.';
  SDetalleScriptComparacion =
    'Script generado por comparación con el modelo de la versión %s.' +
    sLineBreak + sLineBreak + '%s' + sLineBreak + sLineBreak +
    '----------------------------------------' + sLineBreak + '%s';
  SPreguntaAplicarScriptComparacion =
    '¿Aplicar a la base de datos el script generado por comparación?';
  SPreguntaAplicarScriptComparacionConAvisos =
    'DBComparer ha dejado avisos: hay construcciones sin equivalente en ' +
    'este servidor y conviene revisarlas.' + sLineBreak + sLineBreak +
    '¿Aplicar el script igualmente?';
  SInfoComparacionNoAplicada =
    'No se ha aplicado el script de comparación. Los scripts que faltan ' +
    'siguen pendientes.';
  SAvisoTextoScriptRecortado =
    '[...] El script sigue: aquí solo se ve el principio.';
  SFaseDescargandoVersionActualizacion =
    'Descargando la versión nueva...';
  SFaseDescargandoScriptsActualizacion =
    'Descargando los scripts que faltan...';
  SInfoComprobacionScriptsCancelada =
    'Se ha cancelado la comprobación de los scripts de la base de datos. ' +
    'No se ha cambiado nada.';
  SAvisoCopiaPreviaObligatoria =
    'Antes de tocar la base de datos se hace una copia de seguridad. ' +
    'Elija dónde guardarla: es lo que permitirá revertir los cambios ' +
    'que no tengan script de reversión.';
  SErrorAnfitrionCopiaPreviaNoDisponible =
    'No está disponible el servicio de copias de seguridad.';
  SDetalleReversionActualizacion =
    'Se va a deshacer la actualización.' + sLineBreak + sLineBreak +
    'Versión instalada: %s' + sLineBreak +
    'Se volverá a: %s' + sLineBreak +
    'Aplicada el: %s' + sLineBreak +
    'Ejecutables sustituidos: %d' + sLineBreak +
    'Scripts aplicados: %d';
  SLineaScriptRevertible = '  %s  [%s]  %s';
  SLineaCopiaPreviaReversion = 'Copia previa: %s';
  SPreguntaRevertirActualizacion =
    '¿Volver a la versión %s?' + sLineBreak + sLineBreak +
    'Se revertirán los scripts que tengan reversión y se devolverá el ' +
    'ejecutable anterior a su sitio. Al terminar hay que salir del ' +
    'programa.';
  SDetalleScriptsSinRollback =
    'Estos scripts se aplicaron y no traen script de reversión, así que ' +
    'sus cambios siguen en la base de datos:';
  SPreguntaRestaurarCopiaPrevia =
    '¿Restaurar la copia de seguridad previa?' + sLineBreak + sLineBreak +
    '%s' + sLineBreak + sLineBreak +
    'Se perderá todo lo introducido desde que se hizo esa copia.';
  SAvisoSinCopiaPreviaParaRevertir =
    'No se conserva la copia previa, así que esos cambios no se pueden ' +
    'deshacer automáticamente.';
  SInfoProcesoActualizacionTerminado = 'Proceso terminado.';
  SErrorActualizacionDetenida =
    'La actualización se ha detenido por un error. Puede consultar ' +
    'el detalle o cerrar esta ventana.';
  SBotonReintentarActualizacion = 'Reintentar';
  SBotonCompararModeloActualizacion = 'Comparar con modelo';
  STituloComparacionLocal = 'Comparar con el modelo local';
  SErrorModeloLocalNoDisponible =
    'No se encuentra el modelo local %s.';
  SErrorComparadorLocalNoDisponible =
    'No se encuentra el comparador local %s.';
  SErrorFirmaComparadorLocal =
    'No se ha podido verificar la firma del comparador local %s.';
  SErrorComparadorSinReferenciaLocal =
    'El DBComparer instalado no admite la comparación con una base _ref.';
  SPreguntaReemplazarReferenciaLocal =
    'Ya existe la base de referencia %s en %s:%d. ' +
    '¿Desea borrarla y volver a cargar en ella el modelo local?';
  SBotonDetalleActualizacion = 'Ver detalle';
  SBotonCerrarActualizacion = 'Cerrar';
  SErrorIntegridadEjecutableActualizado =
    'La huella SHA-256 de %s no coincide con la que publicó la versión ' +
    '%s. El archivo puede estar dañado o haber sido manipulado: ' +
    'conviene revertir la actualización o reinstalar el programa.';
  SErrorPlanSustitucionNoValido =
    'El plan de sustitución de ejecutables no es válido.';
  SErrorPlanSustitucionNoAdmisible =
    'El plan de sustitución apunta fuera de la carpeta del programa.';
  SErrorSustitucionElevadaRechazada =
    'Hace falta permiso de administrador de Windows para sustituir el ' +
    'programa, y no se ha concedido.';
  SErrorSustitucionElevadaSinRespuesta =
    'La instancia con permisos de administrador no ha devuelto el ' +
    'resultado de la sustitución.';
  SAvisoSustitucionNecesitaElevacion =
    'ViraCash está instalado en una carpeta protegida, así que Windows ' +
    'pedirá permiso de administrador para sustituir el programa.';
  SErrorInteraccionActualizacionIncompleta =
    'La pantalla de actualizacion no ha facilitado todas las respuestas ' +
    'que el proceso necesita.';
  SErrorComprobacionDatosNoDisponible =
    'El comprobador necesita verificar datos y no dispone del servicio ' +
    'para hacerlo. Actualice el programa antes de continuar.';
  SPreguntaAplicarScriptsPendientesArranque =
    'La última actualización dejó %d scripts pendientes de aplicar en ' +
    'la base de datos.' + sLineBreak + sLineBreak +
    'Aplicarlos puede llevar bastante tiempo y, al terminar, hay que ' +
    'salir del programa. ¿Aplicarlos ahora?';
  SAvisoElegirCopiaPreviaActualizacion =
    'ViraCash se reiniciará para restaurar la copia. Cuando lo pida, ' +
    'elija este archivo:' + sLineBreak + '%s';
  SAvisoSalirTrasActualizacion =
    'ViraCash se va a cerrar. Vuelva a abrirlo para seguir trabajando ' +
    'con la versión correcta.';

  // Textos de interfaz y validación revisados en noviembre de 2026.
  STextoNoEstaConfiguradaLaCarpetaDeFotosIntegraciones =
    'No está configurada la carpeta de fotos appDirFotos.';
  STextoNoExisteElArticuloLocalSIntegraciones =
    'No existe el artículo local "%s".';
  STextoElArticuloLocalSNoEstaActivoIntegraciones =
    'El artículo local "%s" no está activo.';
  STextoElArticuloLocalSNoEstaMarcadoIntegraciones =
    'El artículo local "%s" no está marcado para web.';
  STextoLaEmpresaSNoExisteONoIntegraciones =
    'La empresa "%s" no existe o no está activa.';
  STextoLaTarifaWebSNoExisteOIntegraciones =
    'La tarifa web "%s" no existe o no está activa.';
  STextoNoSePuedeResolverElIvaSIntegraciones =
    'No se puede resolver el IVA %s del artículo "%s" para la ' +
    'empresa "%s".';
  STextoElArticuloSNoTienePrecioVigenteIntegraciones =
    'El artículo "%s" no tiene precio vigente en la tarifa "%s".';
  STextoElArticuloSNoTieneFamiliaIntegraciones =
    'El artículo "%s" no tiene familia.';
  STextoLaFamiliaDelArticuloSSuperaDIntegraciones =
    'La familia del artículo "%s" supera %d niveles.';
  STextoLaJerarquiaDeFamiliasContieneUnCicloIntegraciones =
    'La jerarquía de familias contiene un ciclo en "%s".';
  STextoNoExisteLaFamiliaLocalSIntegraciones =
    'No existe la familia local "%s".';
  STextoLaFamiliaLocalSNoEstaActivaIntegraciones =
    'La familia local "%s" no está activa.';
  STextoLaVariacionSDelSkuSNoIntegraciones =
    'La variación "%s" del SKU "%s" no define atributos.';
  STextoElSkuSContieneUnAtributoAjenoIntegraciones =
    'El SKU "%s" contiene un atributo ajeno a la variación "%s".';
  STextoElSkuSUsaUnValorDeIntegraciones =
    'El SKU "%s" usa un valor de atributo inactivo.';
  STextoElSkuSUsaUnAtributoBasicoIntegraciones =
    'El SKU "%s" usa un atributo básico inactivo.';
  STextoElSkuSTieneMasDeUnIntegraciones =
    'El SKU "%s" tiene más de un valor para el atributo "%s".';
  STextoElSkuSTieneDAtributosYIntegraciones =
    'El SKU "%s" tiene %d atributos y su variación exige %d.';
  STextoElStockDeSNoCabeEnIntegraciones =
    'El stock de "%s" no cabe en un entero válido.';
  STextoElArticuloVariableSNoTieneTipoIntegraciones =
    'El artículo variable "%s" no tiene tipo de variación.';
  STextoElArticuloVariableSContieneUnSkuIntegraciones =
    'El artículo variable "%s" contiene un SKU base sin atributos.';
  STextoElSkuSNoPerteneceALaIntegraciones =
    'El SKU "%s" no pertenece a la variación "%s".';
  STextoElSkuSNoTienePrecioVigenteIntegraciones =
    'El SKU "%s" no tiene precio vigente en la tarifa "%s".';
  STextoElArticuloVariableSNoTieneSkuIntegraciones =
    'El artículo variable "%s" no tiene SKU activos.';
  STextoNoExisteLaFotoRealSIntegraciones =
    'No existe la foto real "%s".';
  STextoLaCopiaRealDeLaFotoNoIntegraciones =
    'La copia real de la foto no es PNG: "%s".';
  STextoLaFotoRealSNoEsLegibleIntegraciones =
    'La foto real "%s" no es legible: %s';
  STextoLaFotoRealSNoTieneDimensionesIntegraciones =
    'La foto real "%s" no tiene dimensiones válidas.';
  STextoLaClaveDeFotoSNoPerteneceIntegraciones =
    'La clave de foto "%s" no pertenece al artículo "%s".';
  STextoNoSeEncuentraLaCopiaRealDeIntegraciones =
    'No se encuentra la copia real de la foto "%s".';
  STextoLaRutaDeFotoRealEstaDuplicadaIntegraciones =
    'La ruta de foto real está duplicada: "%s".';
  STextoElArticuloSTieneMasDeUnaIntegraciones =
    'El artículo "%s" tiene más de una foto general.';
  STextoElArticuloSNoTieneUnaFotoIntegraciones =
    'El artículo "%s" no tiene una foto general real.';
  STextoSNoPuedeEstarVacioIntegraciones =
    '%s no puede estar vacío.';
  STextoSSuperaLosDCaracteresPermitidosIntegraciones =
    '%s supera los %d caracteres permitidos.';
  STextoSNoPuedeSerInfinitoNiNanIntegraciones =
    '%s no puede ser infinito ni NaN.';
  STextoSNoPuedeSerNegativoIntegraciones =
    '%s no puede ser negativo.';
  STextoReferenciaDelProductoIntegraciones =
    'Referencia del producto';
  STextoNombreDelProductoIntegraciones =
    'Nombre del producto';
  STextoEnlaceDelProductoIntegraciones =
    'Enlace del producto';
  STextoLaDescripcionCortaSuperaLosDCaracteresIntegraciones =
    'La descripción corta supera los %d caracteres permitidos.';
  STextoLaDescripcionSuperaLosDCaracteresPermitidosIntegraciones =
    'La descripción supera los %d caracteres permitidos.';
  STextoElProductoDebeTenerAlMenosUnaIntegraciones =
    'El producto debe tener al menos una familia local.';
  STextoCodigoDeFamiliaIntegraciones =
    'Código de familia';
  STextoNombreDeFamiliaIntegraciones =
    'Nombre de familia';
  STextoEnlaceDeFamiliaIntegraciones =
    'Enlace de familia';
  STextoLaFamiliaSEstaDuplicadaIntegraciones =
    'La familia "%s" está duplicada.';
  STextoLaPrimeraFamiliaDeLaRutaNoIntegraciones =
    'La primera familia de la ruta no es una raíz local.';
  STextoLaRutaJerarquicaDeFamiliasNoEsIntegraciones =
    'La ruta jerárquica de familias no es continua.';
  STextoCodigoDeGrupoIntegraciones =
    'Código de grupo';
  STextoNombreDeGrupoIntegraciones =
    'Nombre de grupo';
  STextoNombrePublicoDeGrupoIntegraciones =
    'Nombre público de grupo';
  STextoCodigoDeValorIntegraciones =
    'Código de valor';
  STextoNombreDeValorIntegraciones =
    'Nombre de valor';
  STextoElGrupoSTieneUnTipoNoIntegraciones =
    'El grupo "%s" tiene un tipo no válido.';
  STextoElGrupoDeAtributoSTieneDatosIntegraciones =
    'El grupo de atributo "%s" tiene datos contradictorios.';
  STextoElValorDeAtributoSTieneDatosIntegraciones =
    'El valor de atributo "%s" tiene datos contradictorios.';
  STextoReferenciaDeCombinacionIntegraciones =
    'Referencia de combinación';
  STextoPrecioDeCombinacionSinIvaIntegraciones =
    'Precio de combinación sin IVA';
  STextoImpactoDePrecioIntegraciones =
    'Impacto de precio';
  STextoElStockDelSkuSNoPuedeIntegraciones =
    'El stock del SKU "%s" no puede ser negativo.';
  STextoElSkuSEstaDuplicadoIntegraciones =
    'El SKU "%s" está duplicado.';
  STextoElSkuSNoTieneAtributosIntegraciones =
    'El SKU "%s" no tiene atributos.';
  STextoElProductoVariableDebeTenerCombinacionesActivasIntegraciones =
    'El producto variable debe tener combinaciones activas.';
  STextoElProductoSimpleNoDebeCrearCombinacionesIntegraciones =
    'El producto simple no debe crear combinaciones.';
  STextoElProductoDebeTenerUnaFotoGeneralIntegraciones =
    'El producto debe tener una foto general real.';
  STextoNombreDeFotoIntegraciones =
    'Nombre de foto';
  STextoRutaRealDeFotoIntegraciones =
    'Ruta real de foto';
  STextoElTipoDeIvaSNoSeIntegraciones =
    'El tipo de IVA "%s" no se puede publicar.';
  STextoPorcentajeDeIvaIntegraciones =
    'Porcentaje de IVA';
  STextoPrecioBaseSinIvaIntegraciones =
    'Precio base sin IVA';
  STextoLaCantidadTotalNoPuedeSerNegativaIntegraciones =
    'La cantidad total no puede ser negativa.';
  STextoElCodigoDeArticuloNoPuedeEstarIntegraciones =
    'El código de artículo no puede estar vacío.';
  STextoElUsuarioDelPerfilNoPuedeEstarIntegraciones =
    'El usuario del perfil no puede estar vacío.';
  STextoLaEmpresaWebNoPuedeEstarVaciaIntegraciones =
    'La empresa web no puede estar vacía.';
  STextoLaTarifaWebNoPuedeEstarVaciaIntegraciones =
    'La tarifa web no puede estar vacía.';
  STextoLaEmpresaSNoTieneAlmacenesWebIntegraciones =
    'La empresa "%s" no tiene almacenes web activos, físicos y ' +
    'estándar.';
  STextoElCambioPrestashopNoIdentificaArticuloNiIntegraciones =
    'El cambio PrestaShop no identifica artículo ni unidad';
  STextoLaVisibilidadPrestashopNoIdentificaElArticuloIntegraciones =
    'La visibilidad PrestaShop no identifica el artículo';
  STextoElArticuloSNoTieneUnPrecioIntegraciones =
    'El artículo %s no tiene un precio web válido';
  STextoElArticuloSNoTieneUnTipoIntegraciones =
    'El artículo %s no tiene un tipo de IVA válido';
  STextoLaEmpresaSNoTieneAlmacenesWebIntegraciones2 =
    'La empresa %s no tiene almacenes web activos, físicos y ' +
    'estándar';
  STextoElArticuloVariableSNoTieneSkuIntegraciones2 =
    'El artículo variable %s no tiene SKU diferenciados válidos';
  STextoElArticuloSNoTieneUnidadesValidasIntegraciones =
    'El artículo %s no tiene unidades válidas para sincronizar ' +
    'stock';
  STextoEstadoDeReintentoPrestashopNoValidoIntegraciones =
    'Estado de reintento PrestaShop no válido';
  STextoNoSeCompletoElGuardadoDelArticuloIntegraciones =
    'No se completo el guardado del articulo';
  STextoLaPublicacionAplazadaDePrestashopNoEsIntegraciones =
    'La publicacion aplazada de PrestaShop no es valida';
  STextoNoSePudoRegistrarLaPublicacionAplazadaIntegraciones =
    'No se pudo registrar la publicacion aplazada de PrestaShop';
  STextoUnaPublicacionAplazadaNoPuedeDesactivarElIntegraciones =
    'Una publicacion aplazada no puede desactivar el articulo';
  STextoFaltanUrlOTiendaParaAplazarLaIntegraciones =
    'Faltan URL o tienda para aplazar la publicacion PrestaShop';
  STextoElSqlNoContieneElMarcadorDeIntegraciones =
    'El SQL no contiene el marcador de precio de PrestaShop';
  STextoNoSePudoConstruirElPrecioCondicionalIntegraciones =
    'No se pudo construir el precio condicional de PrestaShop';
  STextoNoExisteElCierreDeCajaSIntegraciones =
    'No existe el cierre de caja %s de la empresa %s.';
  STextoCierreSolicitadoTrasLaOperacionRemotaActualIntegraciones =
    'Cierre solicitado tras la operación remota actual';
  STextoNoSeResolvioUnAtributoDeLaIntegraciones =
    'No se resolvió un atributo de la combinación PrestaShop';
  STextoElArticuloNoTieneUnaFotoRealIntegraciones =
    'El artículo no tiene una foto real válida para publicar';
  STextoElClienteDeAltasPrestashopNoEstaIntegraciones =
    'El cliente de altas PrestaShop no está asignado';
  STextoLaConfiguracionPrestashopCambioAntesDelAltaIntegraciones =
    'La configuración PrestaShop cambió antes del alta';
  STextoLaConfiguracionPrestashopCambioDuranteElAltaIntegraciones =
    'La configuración PrestaShop cambió durante el alta';
  STextoLaConfiguracionPrestashopCambioDuranteElEnvioIntegraciones =
    'La configuración PrestaShop cambió durante el envío';
  STextoElContextoDelHistorialPrestashopNoEsIntegraciones =
    'El contexto del historial PrestaShop no es válido';
  STextoLaFabricaNoCreoLaSesionVentaswsIntegraciones =
    'La fábrica no creó la sesión VentasWs';
  STextoLaSesionVentaswsNoTieneRepositorioIntegraciones =
    'La sesión VentasWs no tiene repositorio';
  STextoLaSesionVentaswsNoTieneSerializadorIntegraciones =
    'La sesión VentasWs no tiene serializador';
  SConfirmarEnviarYaColaUna =
    'Se enviará ahora 1 fila pendiente o con error. Si tiene error, ' +
    'vuelve a pendientes. ¿Continuar?';
  SErrorSinConexionViraCashApi =
    'No se pudo conectar con el servicio web de ViraCash. Se volverá a ' +
    'intentar automáticamente. Detalle: %s';
  SAvisoSinConexionActualizaciones =
    'No hay conexión con el servicio de actualizaciones. Versión ' +
    'instalada: %s. El programa funciona con normalidad; pulse ' +
    '«Reintentar» cuando vuelva la conexión.';
  SErrorVentasWsDesactivado =
    'El envío de ventas está desactivado y no saldrá nada de ' +
    'la cola.' + sLineBreak +
    'Active «Enviar ventas completas al webservice de respaldo» en ' +
    'Parámetros de Caja, apartado «Servicios web».';
  SErrorVentasWsSinToken =
    'Falta la clave del servicio web y no saldrá nada de la ' +
    'cola.' + sLineBreak +
    'Rellene «API key / token de la instalación» en Parámetros del ' +
    'entorno, apartado «Servicios web».';
  SErrorVentasWsSinReferencia =
    'Falta la referencia de la instalación y no saldrá nada ' +
    'de la cola.' + sLineBreak +
    'Rellene «Referencia global de la instalación» en Parámetros del ' +
    'entorno, apartado «Servicios web».';
  SErrorVentasWsSinTokenNiReferencia =
    'Faltan la clave del servicio web y la referencia de la ' +
    'instalación, y no saldrá nada de la cola.' + sLineBreak +
    'Rellene «API key / token de la instalación» y «Referencia global ' +
    'de la instalación» en Parámetros del entorno, apartado «Servicios ' +
    'web».';
  SUrlApiPrestaVacia =
    'La URL de la API de PrestaShop no puede estar vacía.';
  SUrlApiPrestaInvalida =
    'La URL de la API de PrestaShop no es válida.';
  SUrlApiPrestaNoSegura =
    'La API de PrestaShop debe usar HTTPS.';
  SUrlApiPrestaConCredenciales =
    'La URL de la API de PrestaShop no puede contener credenciales.';
  SUrlApiPrestaConConsulta =
    'La URL de la API de PrestaShop no puede contener consulta ni ancla.';
  SClaveApiPrestaVacia =
    'La clave de la API de PrestaShop no puede estar vacía.';
  STransportePrestaNoAsignado =
    'El transporte de PrestaShop no está asignado.';
  SErrorTransportePresta =
    'No se pudo ejecutar %s sobre %s: %s.';
  SValorPrestaPositivo =
    '%s debe ser mayor que cero.';
  SValorPrestaNoNegativo =
    '%s no puede ser negativo.';
  SReferenciaPrestaVacia =
    'La referencia de PrestaShop no puede estar vacía.';
  SDecimalPrestaInvalido =
    '%s no contiene un decimal válido.';
  SCampoPrestaAusente =
    'falta el campo %s';
  SEnteroPrestaInvalido =
    'el campo %s no contiene un entero válido';
  SPrecioPrestaInvalido =
    'El precio de producto no puede ser negativo, infinito ni NaN.';
  SImpactoPrestaInvalido =
    'El impacto de precio no puede ser infinito ni NaN.';
  SXmlPrestaVacio =
    'el documento XML está vacío';
  SXmlPrestaNoValido =
    'el documento XML no se pudo interpretar';
  SNodoPrestaAusente =
    'falta el nodo %s';
  SRespuestaStockIncoherente =
    'el stock no corresponde al producto y atributo solicitados';
  SRespuestaCombinacionIncoherente =
    'la combinación no corresponde al producto solicitado';
  SRespuestaStockTiendaIncoherente =
    'el stock no corresponde al producto y tienda solicitados';
  SIdentificadorPrestaInvalido =
    'el campo %s debe contener un identificador válido';
  SEstadoActivoPrestaInvalido =
    'el campo active no contiene 0 ni 1';
  SEstadoActivoProductoNoVerificado =
    'PrestaShop no confirmó el estado activo del producto %d.';
  SRespuestaPrestaAjena =
    'Respuesta HTTP %d a %s sobre %s no reconocida como de PrestaShop ' +
    '(redirección, servicio saturado o cuerpo no XML).';
  STransporteAltaPrestaNoAsignado =
    'El transporte de alta de PrestaShop no está asignado.';
  SDatoAltaPrestaVacio =
    '%s no puede estar vacío.';
  SDatoAltaPrestaLargo =
    '%s supera los %d caracteres permitidos por PrestaShop.';
  SIdAltaPrestaPositivo =
    '%s debe ser mayor que cero.';
  SIdAltaPrestaNoNegativo =
    '%s no puede ser negativo.';
  SPrecioAltaPrestaInvalido =
    '%s no puede ser infinito ni NaN.';
  SPrecioProductoAltaPrestaInvalido =
    'El precio de producto no puede ser negativo.';
  STipoGrupoAltaPrestaInvalido =
    'El tipo de grupo debe ser select, radio o color.';
  SValorAtributoAltaPrestaAusente =
    'La combinación debe tener al menos un valor de atributo.';
  SImagenAltaPrestaAusente =
    'No existe la imagen que se quiere publicar: %s.';
  SImagenAltaPrestaTipoInvalido =
    'La imagen debe tener formato JPG, JPEG, PNG o GIF.';
  SXmlAltaPrestaVacio =
    'el documento XML está vacío';
  SXmlAltaPrestaNoValido =
    'el documento XML no se pudo interpretar';
  SNodoAltaPrestaAusente =
    'falta el nodo %s';
  SIdAltaPrestaInvalido =
    'el identificador devuelto no es válido';
  SValidacionAltaPresta =
    'PrestaShop rechazó el alta (HTTP 400 al ejecutar POST sobre %s): ' +
    '%s. Revise los datos del artículo; la cola no lo reintentará.';
  SValidacionAltaPrestaSinDetalle =
    'sin detalle del error';
  SConfiguracionColaPrestaShopIncompleta =
    'Cola PrestaShop pendiente: faltan URL, API key, empresa, tarifa o ' +
    'identificador de tienda en la configuración efectiva de la sesión.';
  SDestinoPrestaShopEnConflicto =
    'Cola PrestaShop detenida: otro perfil activo usa la misma URL y ' +
    'tienda con empresa, tarifa o permisos de sincronización distintos.';
  SSesionPrestaShopNoCreada =
    'La fábrica no creó la sesión de cola PrestaShop.';
  SRepositorioPrestaShopNoCreado =
    'La sesión de cola PrestaShop no tiene repositorio.';
  SRepositorioAltaPrestaShopNoCreado =
    'La sesión de cola PrestaShop no tiene repositorio para altas.';
  STrabajoPrestaShopNoReclamado =
    'No se pudo leer el artículo reclamado de la cola PrestaShop.';
  SLeasePrestaShopPerdido =
    'La reclamación del artículo PrestaShop dejó de estar vigente.';
  SPrecioProductoPrestaShopAusente =
    'El artículo %s no tiene precio base vigente.';
  SPrecioProductoNoVerificado =
    'PrestaShop no confirmó el precio del producto %d.';
  SPrecioCombinacionNoVerificado =
    'PrestaShop no confirmó el impacto de precio de la combinación %d.';
  SStockPrestaShopNoVerificado =
    'PrestaShop no confirmó el stock %d.';
  SProductoPrestaShopNoEncontradoSinAlta =
    'No existe en PrestaShop un producto único con reference="%s". ' +
    'La creación de artículos está desactivada; no se envió ningún cambio.';
  SProductoPrestaShopNoEncontradoTrasAlta =
    'El alta no dejó un producto único con reference="%s". ' +
    'No se envió ningún cambio posterior.';
  SConfiguracionFiscalPrestaShopInvalida =
    'No existe una regla fiscal PrestaShop válida para el tipo de IVA %s.';
  SRecursoPrestaShopNoEncontrado =
    'No existe en PrestaShop la correspondencia %s del artículo con ' +
    'reference="%s". Se detuvo el envío; revise la correspondencia antes ' +
    'de reintentar.';
  SProductoPrestaShopAmbiguo =
    'PrestaShop devolvió %d productos para reference="%s". La referencia ' +
    'debe identificar un único producto; no se envió ningún cambio.';
  SRecursoPrestaShopAmbiguo =
    'PrestaShop devolvió %d correspondencias %s para el artículo con ' +
    'reference="%s". Se detuvo el envío; revise la correspondencia antes ' +
    'de reintentar.';
  SErrorCrearServicioGastosTransporte =
    'No se pudo crear el servicio GASTOS_T.';
  SErrorArticuloGastosTransporteInactivo =
    'El artículo GASTOS_T existe, pero está inactivo.';
  SErrorCodigoGastosTransporteNoServicio =
    'El código GASTOS_T ya existe y no es un servicio.';
  SErrorServicioGastosTransporteIvaNoNormal =
    'El servicio GASTOS_T debe tener IVA normal (tipo N).';
  SErrorServicioGastosTransporteConVariaciones =
    'El servicio GASTOS_T no puede tener variaciones.';
  SErrorServicioGastosTransporteTrazable =
    'El servicio GASTOS_T no puede ser trazable.';
  SErrorCrearSkuGastosTransporte =
    'No se pudo crear el SKU GASTOS_T.';
  SErrorSkuGastosTransporteOtroArticulo =
    'El SKU GASTOS_T ya está asociado a otro artículo.';
  SErrorSkuGastosTransporteConVariacion =
    'El SKU GASTOS_T debe ser un SKU simple, sin variación.';
  SErrorSkuGastosTransporteInactivo =
    'El SKU GASTOS_T existe, pero está inactivo.';
  SErrorConfiguracionIvaPedidoPrestaShopNoEncontrada =
    'No se encontró una configuración de IVA vigente para la empresa ' +
    'en la fecha del pedido de PrestaShop.';
  SDetalleScriptsNoReversibles =
    'NO SE PUEDEN DESHACER: %d. No traen script de reversión y sus ' +
    'cambios se quedarán en la base de datos:';
  SAvisoScriptsNoReversibles =
    'Scripts que no se pueden deshacer: %d. Sus cambios se quedarán en ' +
    'la base de datos; están en el detalle anterior.';
  SAvisoConfiguracionPrestaShopCambiada =
    'La configuración de PrestaShop ha cambiado. Pulse «Conectar y ' +
    'listar» antes de importar.';
  SAvisoConfiguracionPrestaShopIncompleta =
    'Configure la URL y la clave de PrestaShop en Parámetros del ' +
    'entorno.';
  SAvisoPrestaShopNoConectado =
    'Pulse «Conectar y listar» antes de importar pedidos.';

implementation

end.
