{******************************************************************************}
{                                                                              }
{  Módulo:       inLibMsgConfiguracion                                         }
{    Tipo:       Librería                                                      }
{ Versión:       1.1.0                                                         }
{   Fecha:       23/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Mensajes de configuración, seguridad, permisos y conexiones.              }
{******************************************************************************}
unit inLibMsgConfiguracion;

interface

resourcestring
  SAccesoAutomaticoSesion = 'Acceso automático';
  SErrorCalculoClaveUsuario =
    'No se ha podido calcular la protección de la contraseña (código %d).';
  SErrorAbrirCarpetaLog =
    'No se pudo abrir la carpeta de registros "%s". Código: %d.';
  SErrorPantallaNoHeredaFrmBase =
    'La pantalla registrada no hereda de TfrmBase.';
  SEncabezadoRestauracionCopiaSeguridad =
    '-- RESTAURACIÓN DE COPIA DE SEGURIDAD --';
  SCategoriaParametrosHeredados = 'Otros (Heredados de BD)';
  SDescripcionParametroHeredado = 'Parámetro sin descripción';
  SDegradadoBordesSin = 'Sin degradado';
  SDegradadoBordesSuave = 'Degradado suave';
  SDegradadoBordesIntenso = 'Degradado intenso';
  SErrorDecryptPassBBDD = 'Falló en la lectura y desencriptación' +
                                  ' de password de la Base de Datos.';
  SErrorDecryptPass = 'Falló en la lectura y desencriptación' +
                                  ' de password.';
  SErrorAuthPass = 'El usuario o la contraseña no son correctos.';
  SIndicarUsuarioLogon = 'Escriba el nombre de usuario.';
  SAvisoPerfilSoloLectura =
    'El perfil es de solo lectura. Puedes entrar, pero los cambios de ' +
    'conexión y las preferencias de acceso no se guardarán. Para ' +
    'conservarlos, usa una copia del perfil en una carpeta con permisos ' +
    'de escritura.';
  SScriptSuccess = 'El script se ejecutó exitosamente.';
  SFailLoadScriptBBDD = 'No existe script de creación de BD, ' +
                               'instalación fallida';
  SCreateSuccBBDD = 'La Base de Datos se creó exitosamente';
  SErrorCreateBBDD = 'No existe una base de datos llamada %s, '  +
                            '¿desea crearla? ';
  SBBDDUpdateTo = 'La Base de Datos se actualizó a ';
  SNotExistsUpBBDDFile = 'No existe script de actualización %s,'+
                       ' instalación fallida';
  SAdviceUpdateBBDD = 'Es necesario actualizar la BBDD' +
                            ' con nuevos cambios,' + sLineBreak +
                            ' ¿desea proceder con el procedimiento' +
                            ' de actualización?';
  SNoConnBBDD = 'No hay conexión con la bbdd';
  SConnSuccBBDD = 'La conexión se estableció exitosamente.';
  SGetPassBBDD = 'Escriba la contraseña de la base de datos';
  SConnFailBBDD = 'Conexión fallida. Usuario, password, ' +
                           'host, puerto o Nombre de la BBDD no es válido.';
  SErrorSentenciaScript =
    'Ocurrió un error ejecutando la siguiente sentencia:' + sLineBreak +
    '%s' + sLineBreak + sLineBreak +
    'Detalle del error: %s' + sLineBreak + sLineBreak +
    '¿Deseas ignorar el error y continuar con el script?';
  SScriptEjecutado = 'El script se ejecutó exitosamente';
  SScriptNoEjecutado = 'El script no fue ejecutado';
  SEstadoBBDDConectado = 'Conectado';
  SEstadoBBDDSinConexion = 'Sin conexión';
  SErrorConexionServidorBBDD =
    'No se ha podido establecer la conexión con la base de datos.';
  SErrorConexionSinContrasenaBBDD =
    'Falta la contraseña de la base de datos. Escríbala en el campo ' +
    'Contraseña de la configuración y pulse Probar Conexión.';
  SErrorAccesoBaseLogon =
    'La base de datos no existe o el usuario no tiene permiso para abrirla.';
  SErrorCredencialesLogon =
    'El servidor ha rechazado el usuario o la contraseña de la conexión.';
  SRevisarConexionLogon = 'Revise los datos de conexión en «%s».';
  SErrorConexionBBDD =
    'No se pudo conectar a la base de datos "%s":' + sLineBreak + '%s';
  SErrorInicioAutomatico =
    'No se pudo completar el inicio automático:' + sLineBreak +
    '%s' + sLineBreak + sLineBreak +
    'Introduzca sus credenciales manualmente.';
  SErrorGuardarPreferenciasInicioSesion =
    'El inicio de sesión es correcto, pero no se pudieron guardar todas las ' +
    'preferencias de acceso.' + sLineBreak + sLineBreak +
    'La sesión continuará.' + sLineBreak + sLineBreak + '%s';
  SErrorPrepararNuevoEquipo =
    'No se pudo restablecer la contraseña de acceso:' +
    sLineBreak + '%s';
  SErrorGuardarInicioTrasNuevoEquipo =
    'La contraseña ya se cambió, pero no se pudieron guardar todas las ' +
    'preferencias de inicio.' + sLineBreak + sLineBreak +
    'Puede continuar e iniciar sesión con la contraseña nueva.' +
    sLineBreak + sLineBreak + '%s';
  SErrorCompletarNuevoEquipoPendiente =
    'La contraseña ya se cambió, pero no se pudo retirar la marca de ' +
    'primera ejecución.' + sLineBreak + sLineBreak +
    'Puede continuar e iniciar sesión con la contraseña nueva.' +
    sLineBreak + sLineBreak + '%s';
  SErrorOrdenParametrosNuevoEquipo =
    'En el arranque de mantenimiento, el perfil INI debe ser el primer ' +
    'argumento de la aplicación.';
  SErrorGuardarContrasenaUsuario =
    'No se pudo guardar la contraseña con la protección de Windows.' +
    sLineBreak + sLineBreak +
    'Se desactivarán "Recordar contraseña" y el arranque automático.' +
    sLineBreak + sLineBreak + '%s';
  SErrorGuardarContrasenaUsuarioNoRetirada =
    'No se pudo guardar la contraseña exclusivamente con la protección de ' +
    'Windows ni retirar la credencial anterior.' + sLineBreak + sLineBreak +
    '"Recordar contraseña" seguirá marcado para no ocultar que aún puede ' +
    'haber una credencial almacenada; el arranque automático se ' +
    'desactivará.' + sLineBreak + sLineBreak + '%s' + sLineBreak + '%s';
  SErrorEliminarContrasenaUsuario =
    'No se pudo retirar la contraseña recordada.' +
    sLineBreak + sLineBreak +
    'La opción seguirá activada para no ocultar que la credencial aún ' +
    'puede estar almacenada.' + sLineBreak + sLineBreak + '%s';
  SLicenciaEstablecida =
    'Licencia establecida.' + sLineBreak + sLineBreak +
    'Código: %s' + sLineBreak +
    'NIF de empresa: %d' + sLineBreak +
    'INI: %s' + sLineBreak + sLineBreak + '%s';
  SLicenciaBaseDatos =
    'Base de datos: %s en %s:%d';
  SLicenciaNoEstablecidaSinNif =
    'No se ha establecido licencia.' + sLineBreak + sLineBreak +
    'No hay NIF de empresa configurado.' + sLineBreak +
    'Mientras no haya NIF de empresa, no se exigirá licencia.';
  SErrorEstablecerLicencia =
    'No se pudo establecer la licencia.' + sLineBreak + sLineBreak + '%s';
  SModoDemo = 'Modo DEMO: limitado a %d facturas al día.';
  SCancelacionSolicitada =
    'La cancelación ya está solicitada. Espere a que termine la sentencia ' +
    'actual.';
  SPreguntaCancelarOperacion =
    'Hay una operación en curso moviendo datos.' + sLineBreak +
    sLineBreak + '¿Desea abandonar la operación en curso?';
  SOperacionCancelada = 'Operación cancelada.';
  SProgresoGuardandoCopiaTextoPlano =
    'Guardando copia en texto plano';
  SProgresoComprimiendoCopiaZip =
    'Comprimiendo copia en ZIP';
  SProgresoComprimiendoCifrandoCopia =
    'Comprimiendo ZIP y cifrando copia';
  SErrorCrearCopiaSeguridad =
    'No se pudo crear la copia de seguridad.' + sLineBreak + '%s';
  SErrorConexionCopiaNoDisponible =
    'No hay una conexión disponible para la copia de seguridad.';
  SErrorFormatoCreacionCopiaNoPermitido =
    'El formato elegido para la copia de seguridad no está permitido.';
  SErrorFormatoCopiaNoCompatible =
    'El formato de la copia no es compatible.';
  SErrorSintaxisComandoCopiaSeguridad =
    'Uso: vcash.exe [perfil.ini] /copiaseguridad "<ruta>.crypt".';
  SErrorSintaxisComandoImprimirFacturas =
    'Uso: vcash.exe /imprimirfacturas ' +
    '"SERIE\NUMERO, SERIE\NUMERO" ["Formato"] "C:\destino". ' +
    'Si se omite el formato o se pasa "", se usa Predeterminado.';
  SErrorSintaxisComandoRecalculosStock =
    'Uso: vcash.exe perfil.ini /recalcular_mov.';
  SAyudaComandos =
    'ViraCash - opciones de ejecución' + sLineBreak +
    sLineBreak +
    '1. Aplicación interactiva' + sLineBreak +
    '   vcash.exe [perfil.ini]' + sLineBreak +
    '   Abre ViraCash. El nombre simple del perfil .ini es opcional.' +
    sLineBreak + sLineBreak +
    '2. Copia de seguridad cifrada' + sLineBreak +
    '   %s' + sLineBreak +
    '   Genera SQL, lo comprime en ZIP y cifra el resultado con la ' +
    'contraseña de la conexión.' + sLineBreak +
    '   La plantilla admite DIASEMANA, DIAMES, MES, AÑO, {ANO} y ' +
    'CLAVE. Sobrescribe el destino.' + sLineBreak +
    '   El nombre incluye la contraseña cifrada de forma reversible; ' +
    'si falta CLAVE, se añade como prefijo.' + sLineBreak +
    '   No se admite la contraseña como argumento.' +
    sLineBreak + sLineBreak +
    '3. Impresión de facturas en PDF' + sLineBreak +
    '   %s' + sLineBreak +
    '   Acepta una o varias referencias y un formato opcional. Solicita ' +
    'una sesión autenticada.' + sLineBreak +
    sLineBreak +
    '4. Recálculo diferido de movimientos de stock' + sLineBreak +
    '   %s' + sLineBreak +
    '   Procesa la cola pendiente en lotes pequeños hasta dejarla vacía.' +
    sLineBreak + sLineBreak +
    '5. Ayuda' + sLineBreak +
    '   vcash.exe /?' + sLineBreak +
    '   vcash.exe /help' + sLineBreak +
    '   Muestra este texto en la consola y termina con código 0.' +
    sLineBreak + sLineBreak +
    'En línea de comandos, la copia siempre se genera como ZIP cifrado ' +
    '(.crypt), igual que desde el menú y antes de las actualizaciones.';
  SErrorRutaComandoCopiaSeguridad =
    'La ruta de la copia de seguridad no es válida.';
  SErrorExtensionComandoCopiaSeguridad =
    'El destino de la copia debe tener extensión .crypt.';
  SErrorClaveComandoCopiaSeguridad =
    'La contraseña configurada para la conexión de la BBDD no es válida.';
  SErrorConexionComandoCopiaSeguridad =
    'No se pudo preparar la conexión para la copia: %s';
  SErrorInesperadoComandoCopiaSeguridad =
    'Error inesperado al preparar la copia de seguridad: %s';
  SErrorPublicarComandoCopiaSeguridad =
    'No se pudo guardar la copia en su destino: %s';
  SErrorFormatoComandoCopiaSeguridad =
    'El archivo temporal no contiene una copia cifrada válida.';
  SInfoComandoCopiaSeguridadInicio =
    'Inicio de copia de seguridad por línea de comandos.';
  SInfoComandoCopiaSeguridadParametrosValidados =
    'Parámetros de la copia validados correctamente.';
  SInfoComandoCopiaSeguridadConexion =
    'Preparando la conexión configurada para la copia.';
  SInfoComandoCopiaSeguridadConexionPreparada =
    'Conexión preparada: servidor %s; base de datos %s.';
  SInfoComandoCopiaSeguridadDestino =
    'Destino de la copia: %s';
  SInfoComandoCopiaSeguridadGeneracion =
    'Generando el SQL, comprimiéndolo en ZIP y cifrándolo.';
  SInfoComandoCopiaSeguridadPublicacion =
    'Copia cifrada generada. Publicando el archivo de destino; si ya ' +
    'existe, se reemplazará.';
  SInfoComandoCopiaSeguridadCompletado =
    'Copia de seguridad completada: %s';
  SInfoComandoCopiaSeguridadEstadisticas =
    'Actualizando las estadísticas de las tablas (ANALYZE TABLE).';
  SInfoComandoCopiaSeguridadEstadisticasCompletado =
    'Estadísticas actualizadas en %d tablas.';
  SAvisoComandoCopiaSeguridadEstadisticasTabla =
    'No se pudieron actualizar las estadísticas de la tabla %s: %s';
  SAvisoComandoCopiaSeguridadEstadisticas =
    'La copia se ha guardado, pero no se pudieron actualizar las ' +
    'estadísticas de las tablas: %s';
  SInfoComandoCopiaSeguridadOptimizacion =
    'Compactando las tablas fragmentadas (OPTIMIZE TABLE).';
  SInfoComandoCopiaSeguridadOptimizacionCompletada =
    'Tablas fragmentadas compactadas: %d.';
  SAvisoComandoCopiaSeguridadOptimizacionTabla =
    'No se pudo compactar la tabla %s: %s';
  SAvisoComandoCopiaSeguridadOptimizacion =
    'La copia se ha guardado, pero no se pudieron compactar las ' +
    'tablas fragmentadas: %s';
  SInfoComandoCopiaSeguridadComprobacion =
    'Comprobando la integridad de las tablas (CHECK TABLE).';
  SInfoComandoCopiaSeguridadComprobacionCompletada =
    'Tablas comprobadas sin errores: %d.';
  SErrorComandoCopiaSeguridadComprobacionTabla =
    'La tabla %s no ha superado la comprobación de integridad: %s';
  SAvisoComandoCopiaSeguridadComprobacion =
    'La copia se ha guardado, pero no se pudo comprobar la ' +
    'integridad de las tablas: %s';
  SErrorConexionComandoRecalculosStock =
    'No se pudo preparar la conexión para recalcular el stock: %s';
  SErrorEjecucionComandoRecalculosStock =
    'No se pudo procesar la cola de recálculos de stock: %s';
  SErrorColaIncompletaComandoRecalculosStock =
    'La cola no quedó vacía. Sin procesar: %d; pendientes: %d; ' +
    'procesando: %d; con error: %d.';
  SInfoInicioComandoRecalculosStock =
    'Inicio del recálculo de movimientos por línea de comandos.';
  SInfoConfiguracionComandoRecalculosStock =
    'Proceso interno: hasta %d grupos por lote, pausa %d ms, ' +
    'reserva %d s y reintento %d s.';
  SInfoConexionComandoRecalculosStock =
    'Conexión preparada: servidor %s; base de datos %s.';
  SInfoCompletadoComandoRecalculosStock =
    'Cola de recálculos procesada. Lotes ejecutados: %d.';
  SInfoProgresoComandoRecalculosStock =
    'Lote %d terminado: %d grupos recalculados y %d con error; ' +
    'quedan %d movimientos sin procesar.';
  SRestauracionCancelada =
    'Operación cancelada. La base de datos puede haber quedado ' +
    'parcialmente restaurada.';
  SErrorRestaurarCopiaSeguridad =
    'Hubo problemas al restaurar la copia.' + sLineBreak + '%s';
  SErrorRestauracionBaseIncompleta =
    'La base de datos ha quedado incompleta: no trabaje con ella. Vuelva a ' +
    'recuperar una copia que esté bien.';
  SErrorCopiaDatosNoLegibles =
    'El archivo tiene datos que no se pueden leer como texto. Suele pasar ' +
    'con las copias hechas con otro programa. Si se hizo con mariadb-dump ' +
    'o mysqldump, repita la copia con la opción --hex-blob.';
  SErrorContrasenaCopiaVacia =
    'La contraseña de la copia no puede estar vacía.';
  SErrorTipoRestauracionNoPermitido =
    'Los usuarios no administradores sólo pueden restaurar copias o ' +
    'scripts cifrados (*.crypt).';
  SErrorRestauracionRequiereAdministrador =
    'Sólo un administrador puede restaurar una copia desde la aplicación.';
  SAvisoCopiaConOperacionEnCurso =
    'Ya hay una copia o una restauración en curso. Espere a que termine ' +
    'antes de hacer otra copia.';
  SErrorOperacionRestauracionEnCurso =
    'Hay otra operación en curso. Espere a que termine antes de restaurar.';
  SErrorCambiarNifTransaccionActiva =
    'Termine la operación en curso antes de cambiar el NIF de la empresa.';
  SAvisoGuardarNifFueraDelCierre =
    'Guarde el cambio de NIF desde la ficha de Empresa para volver a iniciar sesión.';
  SErrorRelanzarViraCash =
    'No se pudo reiniciar ViraCash (código %d).' + sLineBreak +
    'Abra la aplicación de nuevo para continuar.';
  SPreguntaReemplazarFichero =
    '¿Desea reemplazar el fichero existente?';
  SCopiaSeguridadCancelada = 'La copia se canceló';
  SUsuarioNoExiste = 'El nombre de usuario no existe';
  SDescripcionParametroIdioma =
    'Idioma de la interfaz (qps-ploc es solo para pruebas)';
  SErrorSeleccionIdiomaNoAplicado =
    'No se pudo aplicar el idioma %s:' + sLineBreak + '%s';
  SErrorProveedorEdicionParametrosNoConfigurado =
    'No se ha configurado el proveedor de edición de parámetros.';
  SErrorParametrosAplicacionEditablesNoConfigurados =
    'No se han configurado los parámetros de aplicación editables.';
  // FZ-ISSUE-755: sin plural que dependa del número («1 parámetros»).
  SInfoParametrosGuardados =
    'Se han guardado %d parámetros para %s.';
  SAvisoReiniciarMenusTrazabilidad =
    'Reinicie ViraCash para actualizar los menús de garantías, ' +
    'lotes y números de serie.';
  SAvisoParametrosRestringidosIgnorados =
    'Se ignoraron %d parámetros restringidos. ' +
    'Solo un usuario administrador puede cambiarlos.';
  SAvisoParametrosRestringidosNoGuardados =
    'No se guardaron %d parámetros restringidos. ' +
    'Solo un usuario administrador puede cambiarlos.';
  SInfoSinCambiosParametros =
    'No se detectaron cambios para guardar.';
  SErrorCargarParametrosAmbito =
    'No se pudieron cargar los parámetros de %s:' + sLineBreak + '%s' +
    sLineBreak + sLineBreak +
    'No se pueden modificar ni guardar hasta que se carguen ' +
    'correctamente.';
  SAvisoParametrosCajaAmbitoSoloLectura =
    'Solo un administrador puede modificar este ámbito.';
  SAvisoParametrosCajaAmbitoSinCargar =
    'Ámbito sin cargar. Vuelva a seleccionarlo.';
  SErrorGuardarParametrosSinCarga =
    'No se guardó nada: los parámetros de %s no se pudieron cargar. ' +
    'Vuelva a seleccionarlo en el desplegable.';
  SInfoLayoutGuardado = 'Layout guardado.';
  SPreguntaSalirSinGuardar =
    '¿Seguro que desea salir sin guardar?';
  SAvisoSinUsuariosParametrosGuardados =
    'No hay usuarios con parámetros guardados para este formulario.';
  STituloCambiarUsuario = 'Cambiar usuario';
  SSolicitudCambiarUsuario =
    'Usuarios disponibles:' + sLineBreak + '%s' + sLineBreak +
    sLineBreak + 'Introduce el nombre de usuario:';
  SErrorUsuarioNoEncontrado = 'Usuario no encontrado: %s';
  SErrorContextoInicioSesionNoProporcionado =
    'No se ha proporcionado el contexto de inicio de sesión.';
  SErrorParametrosSinEstadoLicencia =
    'Los parámetros no admiten el estado de licencia.';
  SErrorParametrosAplicacionSinContratoEdicion =
    'Los parámetros de aplicación no ofrecen el contrato de edición.';
  SErrorServicioConexionesNoDisponible =
    'No está disponible el servicio de conexiones.';
  SCertificadoQuedaMenosUnDia = 'queda menos de 1 día';
  SCertificadoQuedaUnDia = 'queda 1 día';
  SCertificadoQuedanDias = 'quedan %d días';
  SAvisoCertificadoCaducado =
    'certificado electrónico caducado el %s.';
  SAvisoCertificadoProximoCaducar =
    'certificado electrónico caduca el %s (%s).';
  SAvisoCertificadosCaducidad =
    'Atención: hay certificados electrónicos próximos a caducar o ya ' +
    'caducados.' + sLineBreak + sLineBreak + '%s' + sLineBreak +
    'Revise la ficha de empresa y renueve el certificado.';
  SAvisoCargaPermisosRestringidos =
    'No se pudieron cargar los permisos.' + sLineBreak +
    'El acceso se ha restringido por seguridad.' + sLineBreak +
    'Revise el registro de la aplicación en:' + sLineBreak + '%s';
  SAvisoMenuSinPantallaRegistrada =
    'La opción «%s» no está disponible en esta base de datos: ' +
    'falta registrar su pantalla.' + sLineBreak +
    'Aplique los scripts de actualización pendientes o avise al ' +
    'administrador.';
  SAvisoRestauracionCancelada =
    'Operación cancelada. La base de datos puede haber quedado ' +
    'parcialmente modificada.';
  SErrorEjecutarScript =
    'Hubo problemas al ejecutar el script.' + sLineBreak + '%s';
  SPreguntaSalirAplicacion =
    '¿Quiere salir de la aplicación ViraCash?';
  SInfoScriptCancelado =
    'Operación cancelada. El script no se ejecutará.';
  SErrorAbrirDireccion =
    'No se ha podido abrir la dirección: %s';
  SErrorBBDDClaveRepetida = 'Ya existe un registro con %s.';
  SErrorBBDDDuplicado =
    'Ya existe un registro con ese valor (entrada duplicada).';
  SErrorBBDDCamposObligatorios =
    'Hay campos obligatorios sin rellenar.';
  SErrorBBDDCampoObligatorio =
    'Rellene el campo «%s»: es obligatorio para poder grabar.';
  SErrorBBDDCampoDesconocido =
    'Campo desconocido en la consulta SQL: %s';
  SErrorBBDDTablaNoExiste =
    'La tabla consultada no existe en la base de datos: %s';
  SErrorBBDDSinPermisos =
    'No tiene permisos suficientes para realizar esta acción en la base ' +
    'de datos.';
  SErrorBBDDClaveForaneaNoExiste =
    'El valor no existe en la tabla relacionada (clave foránea).';
  SErrorBBDDRegistroDependiente =
    'No se puede eliminar: existen registros que dependen de este.';
  SErrorBBDDDatoDemasiadoLargo =
    'El dato introducido es demasiado largo para el campo.';
  SErrorBBDDCredencialesIncorrectas =
    'Acceso denegado: usuario o contraseña incorrectos.';
  SErrorBBDDConexionServidor =
    'No se puede conectar al servidor MySQL. Compruebe la red y el puerto.';
  SErrorBBDDConexionPerdida =
    'La conexión con el servidor MySQL se ha perdido.';
  SErrorBBDDConexionPerdidaConsulta =
    'Se perdió la conexión durante la ejecución de la consulta.';
  SErrorBBDDTimeoutBloqueo =
    'El servidor está ocupado (Tiempo de espera de bloqueo). Inténtalo de ' +
    'nuevo.';
  SErrorBBDDDeadlock =
    'Se ha producido un bloqueo cruzado (Deadlock). Inténtalo de nuevo.';
  SErrorBBDDTablaYaExiste =
    'La tabla o vista ya existe en la base de datos %s';
  SErrorBBDDProcedimientoYaExiste =
    'El procedimiento o función ya existe en la base de datos.' +
    sLineBreak + 'Detalle del servidor: %s';
  SErrorBBDDGenerico =
    'Error en base de datos [%d]:' + sLineBreak + '%s';
  SErrorNombreUsuario =
    '%s no es un valor de registro válido para el campo usuario';
  SErrorUsuarioCoincideGrupo =
    'El usuario %s coincide con un grupo del sistema';
  // FZ-ISSUE-397: un usuario nuevo no se graba a medio dar de alta.
  SErrorUsuarioNuevoSinGrupo =
    'Elija el grupo del usuario %s antes de grabarlo.';
  SErrorUsuarioNuevoSinContrasena =
    'El usuario %s no tiene contraseña. Póngasela con ' +
    '«Cambiar Contraseña» antes de grabarlo.';
  SErrorBorrarGrupoConUsuarios =
    'No se puede borrar el grupo %s porque tiene usuarios:' + sLineBreak +
    '%s' + sLineBreak +
    'Páselos antes a otro grupo.';
  SErrorGrupoSinGrabarMiembros =
    'Grabe el grupo antes de añadirle usuarios.';
  SErrorMiembroGrupoNoExiste =
    'El usuario %s no existe.' + sLineBreak +
    'Créelo antes en Otros > Usuarios, Grupos y Perfiles > Usuarios, ' +
    'con su contraseña y su tienda.';
  SErrorMiembroYaEnGrupo =
    'El usuario %s ya está en este grupo.';
  SPreguntaCambiarUsuarioGrupo =
    'El usuario %s está en el grupo %s.' + sLineBreak +
    '¿Pasarlo al grupo %s?';
  SPreguntaBorrarCuentaEmpresa =
    '¿Borrar la cuenta bancaria «%s»?';
  SPreguntaSacarUsuarioGrupo =
    '¿Sacar a %s del grupo %s?' + sLineBreak +
    'Su cuenta no se borra, pero se queda sin permisos hasta que se le ' +
    'asigne otro grupo.';
  SErrorUsuarioUbicacionDefecto =
    'Revise la empresa, el almacén y la caja por defecto antes de grabar.' +
    sLineBreak + '%s' + sLineBreak +
    'Elija un almacén de la empresa y deje la caja vacía si no usa el TPV.';
  SErrorConexionPrincipalTrabajoNoDisponible =
    'No hay conexión principal para crear una conexión de trabajo.';
  SErrorOperacionCanceladaUsuario =
    'Operación cancelada por el usuario.';
  SErrorRestauracionEstructuraIncompleta =
    'La restauración terminó, pero la estructura mínima no está completa.' +
    sLineBreak + '%s';
  SErrorNombreBBDDDestinoVacio =
    'El nombre de la BBDD de destino está vacío.';
  SErrorFicheroCopiaNoExiste =
    'No existe el fichero de copia: %s';
  SErrorDesencriptarCopia =
    'No se pudo desencriptar la copia. Revise la contraseña o seleccione ' +
    'un fichero SQL sin cifrar.';
  SErrorLimitePeticionesCripto =
    'Rate limit alcanzado (429). Espere un momento.';
  SErrorRestauracionNoFinalizada =
    'La restauración no finalizó correctamente.';
  SErrorDialogoPermisosLayoutNoRegistrado =
    'No se ha registrado el diálogo de permisos de layout.';
  SErrorNifEmpresaLicenciaNoConfigurado =
    'No hay NIF de empresa configurado.';
  SInfoLicenciaSinNifEmpresa =
    'No hay NIF de empresa; no se exige licencia.';
  SErrorLicenciaNoEncontrada =
    'No se encontró licencia de aplicación.';
  SInfoLicenciaValida =
    'Licencia de aplicación válida.';
  SErrorLicenciaNifsNoCoinciden =
    'La licencia de aplicación no coincide con los NIF de empresa ' +
    'configurados.';
  SErrorParametrosAplicacionNoProporcionados =
    'No se han proporcionado los parámetros de aplicación.';
  SErrorServicioPerfilesNoProporcionado =
    'No se ha proporcionado el servicio de perfiles de usuario.';
  SErrorCargarPerfilParametros =
    'No se pudo cargar el perfil de parámetros "%s".';
  SErrorConexionPermisosNoDisponible =
    'No hay conexión disponible para cargar los permisos.';
  SErrorConexionBbddConExcepcion =
    '%s%s Mensaje: %s';
  SErrorServicioPerfilesUsuarioNoConfigurado =
    'No se ha configurado el servicio de perfiles de usuario.';
  SPreguntaIgnorarErrorScript =
    'Ocurrió un error ejecutando el script.' + sLineBreak +
    'Detalle del error: %s' + sLineBreak + sLineBreak +
    '¿Desea ignorar el error y continuar con el script?';
  SErrorMetadatoSinScript =
    'No hay estructura o script disponible para este metadato.';
  SPreguntaIgnorarErrorComandoScript =
    'Ocurrió un error ejecutando %s.' + sLineBreak +
    'Detalle: %s' + sLineBreak + sLineBreak +
    '¿Desea ignorar el error y continuar con el script?';
  SErrorPermisoInsertarRegistro =
    'No tiene permiso para insertar registros en esta pantalla.';
  SErrorPermisoModificarRegistro =
    'No tiene permiso para modificar registros en esta pantalla.';
  SUsuarioAdministradorSegunGrupo = 'Administrador según grupo';
  SHintUsuarioAdministradorSegunGrupo =
    'Campo de solo lectura. Se actualiza al cambiar el grupo del usuario.';
  SErrorPermisoGuardarRegistro =
    'No tiene permiso para guardar este registro.';
  SErrorPermisoBorrarRegistro =
    'No tiene permiso para borrar registros en esta pantalla.';
  SErrorPermisoAbrirPantalla =
    'No tiene permiso para abrir %s.';
  SErrorPermisoParametrosCaja =
    'No tiene permiso para abrir ni guardar los parámetros de caja.';
  SHeredarParametro = 'Volver a heredar';
  SPreguntaOtrosCambios =
    '¿Guardar los cambios pendientes antes de quitar el valor propio?';
  SRestablecerParametro = 'Volver al valor inicial';
  SPreguntaHeredarParametro =
    '¿Quitar el valor propio de «%s» en «%s»? Se aplicará el valor ' +
    'heredado o, si no lo hay, el inicial.';
  SErrorPermisoAbrirParametros =
    'No tiene permiso para abrir los parámetros del entorno.';
  SErrorPermisoGuardarParametros =
    'No tiene permiso para guardar los parámetros del entorno.';
  SErrorNodoPermisosNoSeleccionado =
    'Seleccione primero un nodo del arbol.';
  SErrorOrigenDestinoPermisosNoSeleccionados =
    'Seleccione un origen y un destino.';
  SErrorOrigenDestinoPermisosIguales =
    'El origen y el destino no pueden ser el mismo.';
  SInfoModoReemplazarPermisos =
    'Se reemplazaran todos los permisos del destino.';
  SInfoModoCombinarPermisos =
    'Se agregaran o actualizaran los permisos en el destino.';
  SInfoAlcancePermisosMenu =
    'Alcance: solo permisos de menu.';
  SInfoAlcanceTodosPermisos =
    'Alcance: todos los permisos.';
  SPreguntaCopiarPermisos =
    'Copiar permisos de "%s" a "%s"?' + sLineBreak +
    '%s' + sLineBreak + '%s';
  SInfoPermisosCopiados =
    '%d permisos copiados de "%s" a "%s".';
  SErrorContrasenasNoCoinciden =
    'Las contraseñas no coinciden';
  SErrorContrasenaUsuarioVacia =
    'La contraseña nueva no puede estar vacía.';
  SCaptionNuevaContrasenaUsuario = 'Nueva contraseña';
  SCaptionRepetirNuevaContrasenaUsuario =
    'Repita la nueva contraseña';
  SCaptionContinuarNuevaContrasena = '&Continuar';
  SInfoLogGuardado =
    'Log guardado en %s';
  SErrorPermisoAbrirCajon =
    'No tiene permiso para abrir el cajón.';
  // R01 - Diálogos de copias de seguridad y scripts
  STituloCargarScript = 'Cargar script';
  STituloGuardarCopiaSeguridad = 'Guardar copia de seguridad';
  STituloCargarCopiaSeguridad = 'Cargar copia de seguridad';
  STituloRestaurarCopiaEjecutarScript =
    'Restaurar copia o ejecutar script';
  SCaptionFiltroCopiasSqlEncriptadas =
    'Copias SQL, ZIP o encriptadas';
  SCaptionFiltroCopiasCifradas = 'Copias cifradas';
  SCaptionFiltroCopiasZip = 'Copias ZIP';
  SCaptionFiltroArchivosSql = 'Archivos SQL';
  SCaptionFiltroCopiasSqlCifradas =
    'Copias SQL, ZIP o cifradas';
  SCaptionFiltroCopiasScriptsCifrados =
    'Copias o scripts cifrados';
  SCaptionPreparandoCopiaSeguridad =
    'Preparando copia de seguridad...';
  SCaptionPreparandoRestauracion = 'Preparando restauración...';
  // R06 - Generador de procesos
  STituloAbrirScriptSql = 'Abrir Script SQL';
  SCaptionFiltroScriptsSql =
    'Scripts SQL (*.sql)|*.sql|Archivos de texto (*.txt)|*.txt|' +
    'Todos los archivos (*.*)|*.*';
  // R07 - Árbol de permisos
  SCaptionModoCombinarPermisos = 'Combinar (agregar y actualizar)';
  SCaptionModoReemplazarPermisos = 'Reemplazar todos los del destino';
  SCaptionAvisoSujetoAdministrador =
    'Aviso: este sujeto es administrador; en ejecucion tiene TODOS los ' +
    'permisos, se marque lo que se marque aquí.';
  SErrorPermisosSinProveedorMenu =
    'La pantalla de permisos requiere el proveedor de menú del ' +
    'principal (IProveedorMenuPantallas).';
  SColPermisoMenuPermisos =
    'Permiso / Menú';
  SColPermitidoPermisos =
    'Permitido';
  SColEstadoPermisos =
    'Estado';
  SColCodigoPermisos =
    'Código';
  SAccionConsultarPermisos =
    'Consultar / buscar';
  SAccionExportarExcelPermisos =
    'Generar Excel';
  SAccionEditarExcelPermisos =
    'Editar Excel';
  SAccionVerPeticionPermisos =
    'Ver petición / respuesta';
  SAccionAltaPermisos =
    'Alta de registros';
  SAccionModificarPermisos =
    'Modificar registros';
  SAccionBorrarPermisos =
    'Borrar registros';
  SAccionImprimirPermisos =
    'Imprimir informes';
  SAccionActivarWebPermisos =
    'Activar/desactivar web';
  SCategoriaCajaBuscarPermisos =
    'Caja - Buscar y modificar ventas';
  SCategoriaCajaPermisos =
    'Caja - Operaciones y acceso a datos';
  SCategoriaArqueoPermisos =
    'Arqueo';
  SCategoriaMenusOcultosPermisos =
    'Menús no visibles';
  SCategoriaOtrosPermisos =
    'Permisos adicionales';
  SMenuPrincipalPermisos = 'Menú %s';
  SAyudaCambiarPermiso =
    'Pulse la casilla Permitido o la barra espaciadora para cambiar una ' +
    'regla. Se pedirá confirmación antes de guardar.';
  SHintPermitirRama =
    'Permite la fila y todos sus niveles inferiores mediante reglas propias.';
  SHintDenegarRama =
    'Deniega la fila y todos sus niveles inferiores mediante reglas propias.';
  SHintHeredarRama =
    'Quita las reglas propias de la fila y de todos sus niveles inferiores. ' +
    'Se aplican las del grupo, las de Todos o el valor predeterminado.';
  SAccionPermitirReglas = 'Permitir';
  SAccionDenegarReglas = 'Denegar';
  SAccionHeredarReglas = 'Heredar (quitar reglas propias)';
  SConfirmarCambioReglas =
    '%s en «%s» para %s.' + sLineBreak +
    'Permisos que se modificarán: %d.' + sLineBreak +
    'Al confirmar se guardan los cambios. ¿Desea continuar?';
  SAlcanceRamaPermisos =
    'Se incluyen todos los niveles de la rama, aunque el filtro los oculte.';
  SInfoSinCambiosPermisos =
    'No hay reglas propias que cambiar con esta acción.';
  SInfoSoloRamaPermisos =
    'Esta fila agrupa permisos. Use los botones de rama para cambiarlos.';
  SInfoSoloGrupoUsuario =
    'Este permiso solo se concede directamente a un usuario o grupo.';
  SInfoReservadoAdministradorPermisos =
    'Esta opción está reservada a los grupos administradores: no se puede ' +
    'conceder ni denegar.';
  SOrigenReservadoAdministradorPermisos =
    'Reservado a los administradores';
  SOrigenDefectoSalvoTiendaPermisos =
    'Por defecto (permitido, salvo a usuarios limitados a su tienda)';
  SSujetoTodosPermisos =
    'Todos (valores por defecto)';
  SSujetoGrupoAdminPermisos =
    'Grupo: %s (administrador)';
  SSujetoGrupoPermisos =
    'Grupo: %s';
  SSujetoUsuarioPermisos =
    'Usuario: %s [grupo %s]';
  SOrigenDefectoPermitidoPermisos =
    'Por defecto (permitido)';
  SOrigenDefectoDenegadoPermisos =
    'Por defecto (denegado)';
  SOrigenHeredadoTodosPermisos =
    'Heredado de Todos';
  SOrigenHeredadoGrupoPermisos =
    'Heredado del grupo %s';
  SOrigenExigeConcesionPermisos =
    'Exige concesión a usuario o grupo';
  SOrigenPropioPermisos =
    'Propio';
  SEstadoPermitidoPermisos =
    'Permitido - %s';
  SEstadoDenegadoPermisos =
    'Denegado - %s';
  SEstadoResumenPermisos =
    '%d de %d permitidos';
  // R09 - Contraseña de copias de seguridad
  STituloProtegerCopiaSeguridad = 'Proteger copia de seguridad';
  SCaptionCopiaSeCifrara =
    'La copia se cifrará. Guarde esta contraseña: será necesaria ' +
    'para restaurarla.';
  STituloAbrirCopiaCifrada = 'Abrir copia cifrada';
  SCaptionIntroduzcaContrasenaCopia =
    'Introduzca la contraseña con la que se protegió la copia.';
  // R11 - Log de scripts
  STituloGuardarLogComo = 'Guardar log como...';
  SCaptionFiltroArchivosSqlTexto =
    'Archivos SQL (*.sql)|*.sql|Archivos de texto (*.txt)|*.txt|' +
    'Todos los archivos (*.*)|*.*';
  SCaptionFiltroArchivosTexto =
    'Archivos de texto (*.txt)|*.txt|Todos los archivos (*.*)|*.*';
  SErrorScriptCopiaIncompleto =
    'No se guardó la copia porque el SQL generado está incompleto.';
  SProgresoVerificandoIntegridad =
    'Verificando integridad de la copia';
  SProgresoIntegridadVerificada = 'Integridad verificada';
  SProgresoDescifrandoCopia = 'Descifrando la copia';
  SProgresoValidandoContenido = 'Validando el contenido de la copia';
  SErrorSqlCadenaTamanoMaximo =
    'El SQL supera el límite de 400 MiB para una sola cadena.';
  SErrorFicheroSqlCopiaNoExiste =
    'No existe el fichero SQL que se va a proteger.';
  SErrorEscribirCopiaCifradaIncompleta =
    'No se pudo escribir completa la copia cifrada.';
  SErrorExtraerScriptCopiaIncompleto =
    'No se pudo extraer completo el script de la copia.';
  SCaptionResultadoObjetoProcesosAuxiliaresBBDD =
    '&Resultado - %s (máximo 1000 filas)';
  SErrorServicioRestauracionNoDisponible =
    'El servicio de restauración no está disponible.';
  SErrorCopiaSqlDatosTrasMarcadorFinal =
    'La copia SQL contiene datos después de su marcador final';
  SErrorCopiaSqlComentarioEjecutableNoAdmitido =
    'La copia SQL contiene un comentario ejecutable no admitido';
  SErrorCopiaSqlMarcadorFinalAusente =
    'La copia SQL está incompleta: falta el marcador final';
  SErrorCopiaSqlSavepointsActivos =
    'La copia SQL termina con savepoints activos';
  SErrorCopiaSqlTransaccionSavepointsSinCerrar =
    'La copia SQL no cierra la transacción con savepoints';
  SErrorBorrarAlmacenConCajas =
    'No se puede borrar el almacén «%s» porque tiene cajas de venta.' +
    sLineBreak +
    'En «Cajas de Venta», elimine todas las cajas y pulse «Grabar».';
  SAvisoBorrarCajaConOperaciones =
    'La caja %s del almacén %s tiene %d operaciones grabadas (ventas, ' +
    'cobros, arqueos...). Si la borra, esas operaciones quedarán con una ' +
    'caja que ya no existe.' + sLineBreak + sLineBreak +
    '¿Desea borrarla de todas formas?';
  // FZ-ISSUE-717: la marca solo tiene sentido en una furgoneta o agencia.
  SErrorCompartidoSoloTransito =
    'Solo los almacenes de tránsito o taller pueden compartirse: ' +
    'desmarque «Compartido entre empresas» o cambie el tipo de uso.';
  // FZ-ISSUE-1322: elegir el perfil de conexión al arrancar.
  SErrorPerfilArranqueInexistente =
    'No existe el perfil de conexión indicado:' + sLineBreak +
    '%s' + sLineBreak + sLineBreak +
    'ViraCash se cierra sin conectar a ninguna base de datos.';
  STituloElegirPerfilArranque = 'Elegir perfil de conexión';
  SIndicacionElegirPerfilArranque =
    'Hay varios perfiles de conexión. Elija con cuál abrir ViraCash:';
  STituloPerfilPredeterminado = 'Perfil predeterminado';
  SIndicacionPerfilPredeterminado =
    'Elija el perfil que usará ViraCash al abrirse sin indicar otro:';
  SBotonAbrirPerfilArranque = '&Abrir (F12)';
  SBotonUsarPerfilPredeterminado = '&Usar por defecto (F12)';
  SPerfilArranqueEnUso = '%s - en uso';
  SPerfilArranquePredeterminado = '%s - predeterminado';
  SPerfilArranqueInstalacion = '%s - de esta instalación';
  SInfoPerfilPredeterminadoGuardado =
    'ViraCash usará el perfil %s al abrirse sin indicar otro.';
  SInfoPerfilPredeterminadoReiniciar =
    'Para trabajar ya con él, cierre ViraCash y vuelva a abrirlo.';
  SInfoPerfilPredeterminadoQuitado =
    'Ya no hay perfil predeterminado. Si hay varios perfiles, ViraCash ' +
    'preguntará con cuál abrirse.';
  SInfoSinPerfilesArranque =
    'No hay perfiles de conexión en %s.';
  SErrorContrasenaUsuarioCorta =
    'La contraseña debe tener al menos %d caracteres.';
  SAvisoUsuarioSinUbicacion =
    'El usuario %s no tiene empresa, almacén y caja por defecto, y no ' +
    'podrá vender.' + sLineBreak +
    'Si va a usar el TPV, asígneselos con «Almacén / Caja».';
  SErrorBorrarUsuarioConOperaciones =
    'No se puede borrar el usuario %s: hay ventas, arqueos o ' +
    'documentos hechos con él.' + sLineBreak +
    'Para que deje de entrar, desmarque «Activo» y grabe.';
  SErrorBorrarEmpleadoConOperaciones =
    'No se puede borrar el empleado %s: tiene ventas, arqueos o ' +
    'documentos a su nombre.' + sLineBreak +
    'Para que deje de aparecer en la caja, desmarque «Activo» y grabe.';
  SErrorContadorNegativo =
    'El contador es el próximo número que se usará: no puede ser ' +
    'negativo.';
  SErrorContadorSinDigitos =
    'Indique cuántos dígitos tendrá el número: 1 o más.';
  SErrorFormaPagoPlazosNegativos =
    'El número de plazos y los días entre plazos no pueden ser ' +
    'negativos.';
  SErrorFormaPagoAnticipo =
    'El porcentaje de anticipo debe estar entre 0 y 100.';
  SErrorPermisoCostesAbrirPantalla =
    'Para abrir %s hace falta el permiso de ver costes.';
  SEtiquetaNombreEmpleado =
    'Nombre';
  SEtiquetaNombreUsuario =
    'Nombre de usuario';
  SHintNombreUsuarioFijo =
    'El nombre solo se escribe al dar de alta. Para cambiarlo, crea ' +
    'otro usuario y desactiva este.';
  SPreguntaDesactivarUsuarioPropio =
    'Va a desactivar su propio usuario (%s). Cuando salga del ' +
    'programa no podrá volver a entrar con él.' + sLineBreak +
    '' + sLineBreak +
    '¿Continuar?';
  SErrorUnicoAdministrador =
    '%s es el único administrador activo. Si pierde el acceso, nadie ' +
    'podrá gestionar el programa.' + sLineBreak +
    'Antes, activa otro usuario de un grupo administrador.';
  SErrorContadorFaltanDatos =
    'Rellene estos datos del contador: %s.';
  SEtiquetaTipoDocumentoContador =
    'Tipo de documento';
  SEtiquetaEmpresaContador =
    'Empresa';
  SEtiquetaSerieContador =
    'Serie';
  SHintContadorPorDefecto =
    'Serie que se propone cuando la empresa no tiene una propia para ' +
    'ese documento. Las propias se ponen en la pestaña Series de ' +
    'Empresas.';
  SInfoParametroGuardado =
    'Se ha guardado 1 parámetro para %s.';
  SErrorFaltanRazonSocialNifEmpresa =
    'Faltan la razón social y el NIF de la empresa.';
  SErrorFaltaNifEmpresa =
    'Falta el NIF de la empresa.';
  SAyudaNifObligatorioEmpresa =
    'Obligatorio en las empresas españolas';
  SCaptionTiendaEmpleado =
    'Tienda';
  SAvisoParametroSoloTodos =
    'Este valor es el mismo para toda la instalación. Para cambiarlo, ' +
    'elija «Todos» en el desplegable de usuario o grupo.';
  SAvisoParametroSoloAdministrador =
    'Solo un administrador puede cambiar este valor.';
  SInfoCopiaSeguridadGuardadaEn =
    'La copia de seguridad está guardada en:' + sLineBreak +
    '%s' + sLineBreak +
    '' + sLineBreak +
    'Para recuperarla hará falta la contraseña que tiene ahora la base ' +
    'de datos.';
  SProgresoCopiaSeguridadEnCurso =
    'Haciendo la copia de seguridad: %d %%   ·   %s';
  SPreguntaCopiaAntesReemplazarBase =
    'Se va a reemplazar la base de datos «%s» del servidor «%s» con ' +
    'esta copia:' + sLineBreak +
    '' + sLineBreak +
    '%s' + sLineBreak +
    'Fecha del archivo: %s' + sLineBreak +
    '' + sLineBreak +
    'Lo que hay ahora en esa base se perderá. ¿Quiere guardar antes ' +
    'una copia de seguridad?';
  SPreguntaCopiaAntesEjecutarScript =
    'Se va a ejecutar en la base de datos «%s» del servidor «%s» este ' +
    'script:' + sLineBreak +
    '' + sLineBreak +
    '%s' + sLineBreak +
    'Fecha del archivo: %s' + sLineBreak +
    '' + sLineBreak +
    'El script cambia la estructura de la base y esos cambios no se ' +
    'pueden deshacer. ¿Quiere guardar antes una copia de seguridad?';
  SPreguntaConfirmarReemplazarBase =
    'Se va a reemplazar la base de datos «%s» del servidor «%s» con ' +
    'esta copia:' + sLineBreak +
    '' + sLineBreak +
    '%s' + sLineBreak +
    'Fecha del archivo: %s' + sLineBreak +
    '' + sLineBreak +
    'Lo que hay ahora en esa base se perderá. ¿Quiere continuar?';
  SBotonHacerCopiaYSeguir =
    'Hacer copia y seguir';
  SBotonSeguirSinCopia =
    'Seguir sin copia';
  SBotonReemplazarBase =
    'Reemplazar la base';
  SPreguntaConfirmarEjecutarScript =
    'Se va a ejecutar en la base de datos «%s» del servidor «%s» este ' +
    'script:' + sLineBreak +
    '' + sLineBreak +
    '%s' + sLineBreak +
    'Fecha del archivo: %s' + sLineBreak +
    '' + sLineBreak +
    'Los cambios que haga el script no se pueden deshacer. ¿Quiere ' +
    'continuar?';
  SBotonEjecutarScript =
    'Ejecutar el script';
  SFaltaNombreProceso =
    'Escriba el nombre del proceso.';
  SUsuarioPerfil = 'Usuario · ';
  SGrupoPerfil = 'Grupo · ';
  SPerfilPropio = '[Propio] ';
  SPerfilGrupo = '[Grupo] ';
  SPerfilTodos = '[Todos] ';
  SPerfilInicial = '[Inicial] ';
  SValorLogicoSi = 'Sí';
  SValorLogicoNo = 'No';
  SPreguntaNombreProcesoRepetido =
    'Ya hay otro proceso con ese nombre. ¿Quiere guardarlo igualmente?';
  SAvisoNombrePaginaPublicada =
    'Publicada: retire la publicación para cambiarlo.';
  SAvisoNombreProyectoGuardado =
    'No se cambia una vez guardado.';
  SPreguntaGuardarAlCerrarParametros =
    '¿Desea guardar los cambios de los parámetros antes de cerrar?';
  SPreguntaGuardarAlCambiarAmbito =
    '¿Desea guardar los cambios de los parámetros de %s antes de ' +
    'cambiar de usuario o grupo?';
  SDelimitadoresLectorInvalidos =
    'Indique dos códigos ASCII distintos de 001 a 127 para el lector. ' +
    'El prefijo no puede ser 008, 009, 010, 013 ni 027 porque se ' +
    'reservan para la edición y la navegación.';
  SErrorLongitudParametroPerfil =
    'El parámetro «%s» admite un máximo de %d caracteres.';
  SErrorDescripcionOperacionVacia =
    'Escriba una descripción de la operación, por ejemplo «Venta».';
  SErrorEntornoVerifactu =
    'En Entorno AEAT escriba PRE (pruebas) o PRO (producción).';
  SErrorOperacionSii =
    'En Tipo de operación del SII escriba Entrega o PrestacionServicios.';
  SErrorFechaDeclaracion =
    'Escriba una fecha de suscripción válida (dd/mm/aaaa) o déjela vacía.';
  SErrorTarifaPrestaShop =
    'Elija una tarifa activa para sincronizar con PrestaShop.';
  SErrorEmpresaPrestaShop =
    'Escriba el código de una empresa activa para PrestaShop.';
  SErrorFormatoHojaCalculo =
    'El formato de las hojas de cálculo debe ser xlsx o xls.';
  SErrorMargenTraspasos =
    'Indique un margen igual o superior a cero o una escala por meses ' +
    'como 0:25;6:15;12:5.';
  SErrorTarifaPeriodicaCaja =
    'Indique una tarifa de caja activa con impuestos incluidos o ' +
    'deje vacía la tarifa periódica automática.';
  SErrorEmpleadoDefectoCaja =
    'Indique el código de un empleado activo o deje vacío el empleado ' +
    'por defecto.';
  SErrorDenominacionesCaja =
    'Escriba importes positivos separados por punto y coma, por ' +
    'ejemplo 20;10;5;1;0,50.';
  SNumeroParametroMinimo =
    'En «%s» escriba un número entero igual o superior a %d.';
  SNumeroParametroInvalido =
    'Escriba un número entero en «%s». Se conserva el valor anterior.';
  SNumeroParametroIntervalo =
    '«%s» admite valores entre %d y %d. Se conserva el valor anterior.';
  SNumeroParametroFueraIntervalo =
    '«%s» vale %d y solo admite valores entre %d y %d. Corríjalo antes ' +
    'de guardar.';
  SAvisoMenusRecogida =
    'Para mostrar Recogidas de materias primas, active las recogidas ' +
    'en Trazabilidad y el régimen REAGP en Impuestos. Compruebe el ' +
    'modo Yeti y la operativa de recogidas en Empresas. Reinicie ' +
    'ViraCash para actualizar el menú.';
  SSolicitudSeleccionarCarpetaParametros =
    'Seleccione una carpeta';
  SDescripcionPersonalizacionParametrosAplicacion =
    'Personalización Parámetros Aplicación';
  SNumeroCajaInvalido =
    'Escriba un número entero válido para «%s».';
  SNumeroCajaNegativo =
    '«%s» no admite un número negativo.';
  SNumeroCajaIntervalo =
    '«%s» admite valores entre %d y %d.';
  SPreguntaGuardarAlCerrarCaja =
    '¿Desea guardar los cambios de los parámetros de Caja antes de ' +
    'cerrar?';
  SCanjeEmpresa =
    'Esta empresa (TODOS)';
  SCanjeAlmacen =
    'Este almacén (ALMACEN)';
  SCanjeCaja =
    'Esta caja (CAJA)';
  SCanjeGrupo =
    'Todas las empresas (GRUPO)';
  SCanjeVales =
    'Canjear vales de';
  SDiasVale =
    'Días de validez (si se activa la caducidad)';
  SCaducidadInactiva =
    'La caducidad por defecto está desactivada. Los días indicados ' +
    'solo se aplican si activa «Caducidad por defecto en vale».';
  SMotorVistaPrevia =
    'DEBUG (vista previa sin imprimir)';
  SDescripcionPersonalizacionParametrosCaja =
    'Personalización Parámetros Caja';
  SInfoReinicioRestauracion =
    'ViraCash se reiniciará para restaurar la copia sin conexiones ni ' +
    'procesos activos. Identifíquese de nuevo como administrador para ' +
    'continuar.';
  SInfoReinicioScript =
    'ViraCash se reiniciará para ejecutar el script sin conexiones ni ' +
    'procesos activos. Identifíquese de nuevo como administrador para ' +
    'continuar.';
  SEncabezadoEjecucionScript =
    '-- EJECUCIÓN DE SCRIPT --';
  SCaptionPreparandoScript =
    'Preparando el script...';
  STituloProgresoRecuperacionCopia =
    'Progreso de la recuperación de la copia';
  SInfoCopiaRecuperada =
    'La copia de seguridad se ha recuperado correctamente.';
  SModoPrecioMargen =
    'Margen';
  SModoPrecioCoeficiente =
    'Coeficiente';
  SInfoCopiaNoRecuperada =
    'No se ha recuperado ninguna copia.';
  SPreguntaRecuperarSinPermisos =
    'Esta cuenta de la base de datos puede recuperar la copia, pero ' +
    'después ViraCash no arrancará con ella: le falta permiso para ' +
    'comprobar los procedimientos y sus propietarios.' + sLineBreak +
    '' + sLineBreak +
    'Pida antes al administrador del servidor que ejecute:' + sLineBreak +
    '' + sLineBreak +
    '%s' + sLineBreak +
    '' + sLineBreak +
    '¿Quiere recuperar la copia de todas formas?';
  SBotonRecuperarCopia =
    'Recuperar la copia';
  SGrupoSinNombre = 'Indique el nombre del grupo.';
  SGrupoDuplicado = 'Ya existe un grupo con ese nombre.';
  SGrupoNombreCompartido =
    'El nombre está reservado para Todos o pertenece a un usuario. ' +
    'Elija otro nombre de grupo.';
  SGrupoPermisosPrevios =
    'Hay permisos anteriores a nombre de «%s». Revíselos en ' +
    'Permisos (tabla) antes de usar ese nombre.';
  SPreguntaNuevoGrupo =
    '«%s» heredará los permisos de Todos y los accesos predeterminados. ' +
    'Revise Permisos antes de añadir usuarios. ¿Crear el grupo?';
  SPreguntaNuevoGrupoAdministrador =
    'Los miembros de «%s» tendrán acceso de administrador. ' +
    '¿Crear el grupo?';
  SOperacionEdicionTablaProtegida = 'EDICIÓN';
  SFaseEjecutarProceso = 'Ejecutando el proceso...';
  STituloProcesoGenerador = 'Proceso %d';
  SNombreComandoProceso = 'Proceso %d / Command%d';
  SAvisoProcesoTerminado = '-- Proceso %d:';
  SErrorProcesoGenerador = '-- [ERROR] Proceso %d: %s';
  SAvisoMaximoProcesos = 'Ya hay %d procesos en marcha. Espere a ' +
    'que termine alguno antes de lanzar otro.';
  SAvisoProcesosEnMarcha = 'Hay procesos en marcha. Cancélelos o ' +
    'espere a que terminen antes de cerrar la pantalla.';
  SPreguntaCancelarRestauracion =
    'Se está recuperando una copia de seguridad.' + sLineBreak +
    '' + sLineBreak +
    'Si abandona ahora, la base de datos quedará incompleta y no se ' +
    'podrá trabajar con ella hasta recuperar otra vez una ' +
    'copia.' + sLineBreak +
    '' + sLineBreak +
    '¿Desea abandonar la recuperación?';
  SAvisoEstructuraBBDD =
    '%s' + sLineBreak +
    '' + sLineBreak +
    'En «%s» puede usar «%s» para crear o actualizar la base de datos, ' +
    'o «%s» para recuperar una copia de seguridad.';
  SErrorAlmacenRelacionadoNoExiste =
    '%s: el almacén %s no existe';
  SErrorAlmacenRelacionadoPropio =
    '%s no puede ser el propio almacén';
  SErrorAlmacenRelacionadoTransito =
    '%s no puede ser otro almacén de tránsito';
  SErrorAlmacenWebNoValido =
    'Solo un almacén activo, físico y de tipo ESTANDAR puede marcarse ' +
    '«En web»';
  SEtiquetaAlmacenDestinoTransito =
    'Almacén destino';
  SEtiquetaAlmacenOrigenTransito =
    'Almacén origen';
  SEtiquetaCodigoAlmacen =
    'Código almacén';
  SEtiquetaCodigoCajaAlmacen =
    'Código caja';
  SEtiquetaCodigoPadreAlmacen =
    'Código padre';
  SEtiquetaDescripcionCajaAlmacen =
    'Descripción';
  SErrorOrigenDestinoSoloTransito =
    'Almacén origen y destino solo se usan en almacenes de tránsito: ' +
    'vacíelos o cambie el tipo de uso';
  SErrorTransitoConCajas =
    'El almacén %s tiene cajas: bórrelas antes de pasarlo a tránsito';
  SEtiquetaCodigoEmpleado =
    'Código empleado';
  SErrorFormatoDocumentoConComa =
    'El formato de documentos no puede contener una coma. La coma está ' +
    'reservada para separar facturas en los procesos por lotes.';
  SEtiquetaRazonSocialEmpresa =
    'Razón Social';
  SErrorCodigoPermisoNoValido =
    'Elija un código de permiso de la lista.';
  SErrorPermisoRepetido =
    'El permiso «%s» ya existe para «%s».';
  SErrorSujetoPermisoNoValido =
    'Elija un usuario o grupo existente, o seleccione Todos.';
  SErrorValorPermisoNoValido =
    'El valor del permiso debe ser S o N.';
  SErrorConsultaInternaSoloLectura =
    'Las consultas internas son de solo lectura.';
  SErrorDestinatarioPerfilInexistente =
    'No existe un usuario o grupo llamado «%s».';
  SErrorPerfilSinAjuste =
    'Indique el ajuste del perfil.';
  SErrorPerfilSinDestinatario =
    'Indique un usuario, un grupo o Todos.';
  SErrorPerfilSinPantalla =
    'Indique la pantalla del perfil.';
  SErrorPerfilDuplicado =
    'Ya existe ese ajuste para la pantalla y el destinatario indicados.';
  STextoComprobandoArchivoCopia =
    'Comprobando el archivo';
  SInfoBaseSinCambiosCopia =
    'La base de datos sigue como estaba.';

implementation

end.
