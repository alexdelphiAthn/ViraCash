{******************************************************************************}
{                                                                              }
{  Módulo:       inLibMsgServiciosOffLine                                      }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       20/09/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Textos de los servicios off line (copia de seguridad y precios medios).   }
{******************************************************************************}
unit inLibMsgServiciosOffLine;

interface

resourcestring
  STituloServiciosOffLine =
    'Establecer servicios off line';
  SCaptionIntroduccionServiciosOffLine =
    'Deje programados en el servidor los procesos que conviene ejecutar ' +
    'fuera de hora. ViraCash los instala como tareas del Programador de ' +
    'tareas de Windows.';
  SCaptionGrupoCuentaServiciosOffLine =
    ' Cuenta de Windows que ejecutará las tareas ';
  SCaptionUsuarioCuentaServiciosOffLine =
    'Usuario de Windows:';
  SCaptionContrasenaServiciosOffLine =
    'Contraseña:';
  SCaptionGrupoCopiaServiciosOffLine =
    ' Copia de seguridad ';
  SCaptionGrupoPreciosServiciosOffLine =
    ' Cálculo de precios medios ';
  SCaptionInstalarCopiaServiciosOffLine =
    'Dejar programada la copia de seguridad';
  SCaptionInstalarPreciosServiciosOffLine =
    'Dejar programado el cálculo de precios medios';
  SCaptionCarpetaCopiaServiciosOffLine =
    'Carpeta de destino:';
  SCaptionNombreCopiaServiciosOffLine =
    'Nombre del fichero:';
  SCaptionHoraServiciosOffLine =
    'Hora de arranque:';
  SCaptionTokensCopiaServiciosOffLine =
    'El nombre admite DIASEMANA, DIAMES, MES y AÑO, que se sustituyen al ' +
    'crear la copia. La extensión debe ser .crypt: la copia se cifra con ' +
    'la contraseña de la conexión.';
  SCaptionPreciosServiciosOffLine =
    'Procesa la cola de recálculos de stock y precio medio pendientes ' +
    'hasta dejarla vacía.';
  SCaptionUsuarioServiciosOffLine =
    'Las tareas arrancan aunque nadie tenga la sesión iniciada. Con ' +
    'contraseña llegan también a carpetas de red (si la cambia, vuelva ' +
    'a instalarlas); sin ella, ViraCash pedirá permisos de ' +
    'administrador.';
  SCaptionInstalarServiciosOffLine =
    '&Instalar';
  SCaptionCerrarServiciosOffLine =
    '&Cerrar';
  SSolicitudCarpetaCopiaServiciosOffLine =
    'Elija la carpeta donde dejar las copias de seguridad';
  SEstadoServicioOffLineNoInstalado =
    'No instalado.';
  SEstadoServicioOffLineInstalado =
    'Instalado. Próxima ejecución: %s';
  SEstadoServicioOffLineInstaladoSinFecha =
    'Instalado.';
  SEstadoServicioOffLineDesactivado =
    'Instalado, pero desactivado en el Programador de tareas.';
  SEstadoServicioOffLineOtroEjecutable =
    'Ojo: la tarea instalada ejecuta %s';
  SEstadoServicioOffLineConSesion =
    'Ojo: la tarea instalada solo arranca con la sesión iniciada; ' +
    'vuelva a instalarla para que no haga falta.';
  SEstadoServicioOffLineError =
    'No se pudo consultar el Programador de tareas: %s';
  SErrorPerfilServiciosOffLine =
    'No se pudo determinar el perfil .ini de esta sesión.';
  SErrorEjecutableServiciosOffLine =
    'No se encontró el ejecutable de ViraCash.';
  SErrorCarpetaServiciosOffLine =
    'Indique la carpeta de destino de la copia con una ruta completa ' +
    '(unidad o recurso de red).';
  SErrorNombreServiciosOffLine =
    'Indique el nombre del fichero de la copia.';
  SErrorExtensionServiciosOffLine =
    'El nombre del fichero de la copia debe terminar en .crypt.';
  SErrorRutaServiciosOffLine =
    'La ruta de la copia no es válida: revise la carpeta y el nombre.';
  SErrorHoraServiciosOffLine =
    'La hora de arranque no es válida.';
  SErrorUsuarioServiciosOffLine =
    'Indique la cuenta de Windows con la que se ejecutarán las tareas.';
  SPreguntaQuitarServicioOffLine =
    'El servicio «%s» está instalado y lo ha desmarcado.' + sLineBreak +
    sLineBreak + '¿Desea quitarlo del Programador de tareas?';
  SAvisoSinCambiosServiciosOffLine =
    'No hay nada que instalar ni que quitar.';
  SInfoServicioOffLineInstalado =
    'Servicio «%s» instalado: arranca cada día a las %s.';
  SInfoServicioOffLineQuitado =
    'Servicio «%s» quitado del Programador de tareas.';
  SErrorInstalarServicioOffLine =
    'No se pudo instalar «%s»: %s';
  SAyudaServicioOffLineSinAcceso =
    'Escriba en esta ventana la contraseña de la cuenta %s (la contraseña, ' +
    'no el PIN) y pulse Instalar otra vez: con ella no hace falta el ' +
    'permiso de administrador.';
  SErrorQuitarServicioOffLine =
    'No se pudo quitar «%s»: %s';
  SErrorPlanServiciosOffLineNoValido =
    'La instancia con permisos de administrador no recibió un plan válido.';
  SErrorElevacionServiciosOffLineSinRespuesta =
    'La instancia con permisos de administrador no devolvió resultado.';
  SErrorElevacionServiciosOffLineRechazada =
    'Se necesitan permisos de administrador para dejar las tareas ' +
    'preparadas sin sesión iniciada.';
  SErrorElevacionServiciosOffLine =
    'No se pudieron instalar los servicios con permisos de ' +
    'administrador: %s';
  SErrorElevacionQuitarServiciosOffLine =
    'No se pudieron quitar los servicios: %s';
  SErrorElevacionCambiosServiciosOffLine =
    'No se pudieron aplicar los cambios en los servicios: %s';
  SErrorElevacionCambiosServiciosOffLineRechazada =
    'Hace falta el permiso de administrador de Windows y no se ha ' +
    'concedido.';
  SDescripcionTareaCopiaServiciosOffLine =
    'Copia de seguridad cifrada de ViraCash (perfil %s).';
  SDescripcionTareaPreciosServiciosOffLine =
    'Recálculo de stock y precios medios pendientes de ViraCash ' +
    '(perfil %s).';
  SEstadoServicioOffLineOtroPerfil =
    'Ojo: la tarea instalada trabaja con el perfil %s, no con el de ' +
    'esta sesión; vuelva a instalarla si quiere que use este.';
  SAvisoPermisoServicioOffLine =
    'Windows no deja cambiar ni quitar «%s» sin el permiso de ' +
    'administrador. Pulse Instalar otra vez y concédalo.';
  SAvisoServicioOffLineSinInicio =
    'Servicio «%s» instalado, pero Windows no lo arrancará: a la ' +
    'cuenta %s le falta el permiso «Iniciar sesión como proceso por ' +
    'lotes». Pulse Instalar otra vez y conceda el permiso de ' +
    'administrador: ViraCash se lo dará a la cuenta.';
  SAvisoServicioOffLineSinInicioDenegado =
    'Servicio «%s» instalado, pero Windows no lo arrancará: a la ' +
    'cuenta %s le falta el permiso «Iniciar sesión como proceso por ' +
    'lotes» y no se le ha podido dar. Pídaselo a quien administre el ' +
    'equipo o instale el servicio con una cuenta que sea ' +
    'administradora.';
  SInfoServicioOffLineInicioConcedido =
    'Se ha dado a la cuenta %s el permiso «Iniciar sesión como proceso ' +
    'por lotes», que Windows exige para arrancar tareas sin nadie en ' +
    'el equipo.';
  SEstadoServicioOffLineSinInicio =
    'Instalado, pero Windows no lo arrancará: a la cuenta le falta el ' +
    'permiso «Iniciar sesión como proceso por lotes». Pulse Instalar ' +
    'para dárselo.';
  SEstadoServicioOffLineSinArrancar =
    'Ojo: ya le tocaba y todavía no ha arrancado ninguna vez. Escriba ' +
    'la contraseña de la cuenta y pulse Instalar para que ViraCash lo ' +
    'compruebe.';
  SCaptionUsuarioServiciosOffLineSinAdmin =
    'Las tareas arrancan aunque nadie tenga la sesión iniciada. Esta ' +
    'cuenta de Windows no es administradora: hace falta su contraseña ' +
    '(si la cambia, vuelva a instalarlas) y, la primera vez, el ' +
    'permiso de un administrador.';
  SAvisoServicioOffLinePideContrasena =
    'No se puede instalar «%s» sin contraseña, porque esta cuenta de ' +
    'Windows no es administradora. Escriba en esta ventana la ' +
    'contraseña de la cuenta %s (la contraseña, no el PIN) y pulse ' +
    'Instalar otra vez.';

implementation

end.
