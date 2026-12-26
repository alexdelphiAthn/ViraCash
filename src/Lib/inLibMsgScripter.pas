unit inLibMsgScripter;

interface

resourcestring
  SArchivo = '&Archivo';
  SEdicion = '&Edición';
  SVer = '&Ver';
  SMenuEjecutar = 'E&jecutar';
  SProyecto = '&Proyecto';
  SHerramientas = '&Herramientas';
  SNuevaUnidad = 'Nueva unidad…';
  SNuevoFormulario = 'Nuevo formulario…';
  SNuevoProyecto = 'Nuevo proyecto…';
  SAbrirProyecto = 'Abrir proyecto…';
  SAgregarArchivo = 'Abrir y añadir al proyecto…';
  SQuitarArchivo = 'Quitar del proyecto';
  SGuardar = 'Guardar';
  SGuardarComo = 'Guardar como…';
  SGuardarProyectoComo = 'Guardar proyecto como…';
  SGuardarTodo = 'Guardar todo';
  SCerrarArchivo = 'Cerrar archivo';
  SCerrarTodo = 'Cerrar todo';
  SSalir = 'Salir';
  SDeshacer = 'Deshacer';
  SRehacer = 'Rehacer';
  SCortar = 'Cortar';
  SCopiar = 'Copiar';
  SPegar = 'Pegar';
  SEliminar = 'Eliminar';
  SSeleccionarTodo = 'Seleccionar todo';
  SBuscar = 'Buscar…';
  SReemplazar = 'Reemplazar…';
  SBuscarSiguiente = 'Buscar siguiente';
  SAlinearCuadricula = 'Alinear a la cuadrícula';
  STraerFrente = 'Traer al frente';
  SEnviarFondo = 'Enviar al fondo';
  SAlinear = 'Alinear…';
  STamano = 'Ajustar tamaño…';
  SOrdenTabulacion = 'Orden de tabulación…';
  SBloquear = 'Bloquear controles';
  SInspector = 'Inspector de objetos';
  SPaleta = 'Paleta de componentes';
  SExpresiones = 'Expresiones vigiladas';
  SBibliotecas = 'Explorador de bibliotecas';
  SAlternarVista = 'Alternar entre formulario y código';
  SEjecutar = 'Ejecutar';
  SCompilar = 'Compilar';
  SPasoSinEntrar = 'Ejecutar sin entrar';
  SPasoEntrando = 'Ejecutar paso a paso';
  SHastaCursor = 'Ejecutar hasta el cursor';
  SHastaSalir = 'Ejecutar hasta salir de la rutina';
  SPausar = 'Pausar';
  SReiniciar = 'Reiniciar el script';
  SAnadirExpresion = 'Añadir expresión vigilada…';
  SPuntoInterrupcion = 'Activar o quitar punto de interrupción';
  SUnidadPrincipal = 'Seleccionar unidad principal…';
  SOpciones = 'Opciones del diseñador…';
  STituloOpciones = 'Opciones del diseñador';
  SColorDisenador = 'Color del diseñador';
  SColorCuadricula = 'Color de la cuadrícula';
  SMostrarCuadricula = 'Mostrar cuadrícula';
  SAjustarCuadricula = 'Ajustar a la cuadrícula';
  SPasoCuadricula = 'Paso de cuadrícula';
  STiradoresNormales = 'Tiradores normales';
  STiradoresBloqueados = 'Tiradores bloqueados';
  SBordeTirador = 'Borde';
  SRellenoTirador = 'Relleno';
  STamanoTirador = 'Tamaño del tirador';
  SAyudaMovimiento = 'Mostrar posición y tamaño al arrastrar';
  SAyudaComponente = 'Mostrar ayuda del componente';
  SComponentesNoVisuales = 'Mostrar componentes no visuales';
  SAceptarOpciones = 'Aceptar';
  SCancelarOpciones = 'Cancelar';
  SCodigoPie = 'Código';
  SDisenoPie = 'Diseño';
  SExpresionPie = 'Expresión';
  SValorPie = 'Valor';
  SDeshacerOperacion = 'Deshacer %s';
  SRehacerOperacion = 'Rehacer %s';
  SCorte = 'corte';
  SPegado = 'pegado';
  SAlineacion = 'alineación';
  STabulacion = 'orden de tabulación';
  SCambioTamano = 'cambio de tamaño';
  SInsercion = 'inserción';
  SMovimiento = 'movimiento';
  SMoverTamano = 'movimiento o cambio de tamaño';
  SCambioPropiedad = 'cambio de la propiedad %s';
  STituloDisenador = 'Diseñador de llamadas';
  SLlamadasCliente = 'Llamadas de clientes';
  STituloUnidad = 'Unidad del proyecto';
  SAbrirUnidad = 'Abrir unidad del proyecto';
  SNombre = 'Nombre';
  SNombreInvalido = 'Nombre de unidad incorrecto.';
  SPublicar = '¿Publicar los cambios guardados para esta base?';
  SCopia = 'Copia de los cambios guardada en %s';
  SSeleccioneCliente = 'Seleccione un cliente guardado.';
  SProyectoIlegible = 'El proyecto de llamadas es ilegible.';
  SAyudaSeguimiento =
    'Fecha opcional (p. ej., %s)';
  SRevisarSeguimiento =
    'En «Volver a llamar el», escriba una fecha (por ejemplo, %s) o deje el campo vacío.';
  SRevisarFechaLlamada =
    'Revise la fecha y la hora de la llamada (por ejemplo, %s).';
  SFaltaInicio = 'Falta la unidad inicial de Llamadas.';
  SFaltaArchivo = 'Falta el archivo %s del proyecto.';
  SNombreProyecto = 'El proyecto debe llamarse Llamadas.';

  SVistaHistorial = 'Vista';
  SHistorialOriginal = 'Historial (original)';
  SPersonalizarVista = 'Personalizar';
  SCamposVisibles = 'Campos visibles';
  SFiltroVista = 'Filtro';
  STodasLlamadas = 'Todas las llamadas';
  SConSeguimiento = 'Con fecha de seguimiento (más próxima primero)';
  SNombreVista = 'Nombre de la nueva vista';
  SProximasLlamadas = 'Próximas llamadas';
  SMarqueCampo = 'Seleccione al menos un campo.';
  SNombreVistaInvalido = 'Indique un nombre válido para la vista.';
  SVistaYaExiste = 'Ya existe una vista con ese nombre. Elija otro.';
  SVistaIlegible = 'No se puede leer esta vista del historial.';
  SPreguntaBorrarLlamada = '¿Borrar la llamada seleccionada?';
  SErrorCambiarClienteLlamada =
    'El cliente de una llamada existente no se puede cambiar.';
  SErrorPermisoImprimirLlamadas = 'Falta el permiso de impresión de llamadas.';
  SErrorClienteLlamadaNoValido =
    'El cliente indicado no existe o pertenece a otra ficha.';
  SErrorLlamadaModificada =
    'La llamada ha cambiado. Actualice la lista y vuelva a abrirla.';
  SErrorVersionLlamadasAnterior =
    'Otro operario ha publicado una versión más reciente.';
  SErrorDatosLlamadaNoValidos =
    'Indique un cliente, una fecha y un motivo válidos.';
  SErrorFaltaPermisoLlamadas =
    'Falta el permiso %s.';

implementation

end.
