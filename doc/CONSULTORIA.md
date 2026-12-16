# Consultoría de ViraCash · relevo técnico

Revisión del 28 de noviembre de 2026 sobre ViraCash `876c765` y ViraCash_web `7748000`. Ambos repositorios están en carpetas hermanas. El [capítulo 23 del manual](../../ViraCash_web/manual/23-consultoria-llamadas.md) es el recorrido para el operario. Este documento identifica el código que ejecuta cada paso, los datos que persisten y las pruebas que permiten retomar el desarrollo.

## Ayuda de programación

En el diseñador de consultoría, **Proyecto → Ayuda de programación…** abre
el CHM local. Las páginas están en español, catalán, inglés y chino
simplificado.

La ayuda se edita en [ayuda-consultoria](ayuda-consultoria/). Para regenerarla,
ejecuta `chmcmd Consultoria.hhp` desde esa carpeta. El proyecto Delphi copia
`Consultoria.chm` junto a `vcash.exe` y el instalador lo incluye como archivo
independiente.

## Del diseñador a la ficha de Clientes

1. **Consultoría ▸ Diseñador de consultoría…** abre la biblioteca. Se puede partir de **Nueva consultoría**, de una plantilla o de un borrador guardado en la base conectada. Al elegir **Nueva consultoría**, el diseñador abre **Datos y publicación…** para configurar el primer elemento. Si cancelas, el diseñador sigue abierto. Un proyecto agrupa elementos con nombre propio. Los tipos disponibles son pantalla, listado, modal, análisis, funcionalidad y origen de datos.
2. En **Proyecto ▸ Datos y publicación…** se eligen el origen, los campos, su orden, el ancho y los rótulos independientes de la lista y de la ficha. El origen puede ser una tabla o vista accesible de la base actual, o un procedimiento declarado de lectura con parámetros de entrada. La edición de filas requiere una pantalla sobre tabla con clave primaria y el permiso correspondiente. Las vistas y los procedimientos se consultan en modo lectura.
3. Cada elemento elige una unidad de entrada. La plantilla llama a `Consultoria.Mostrar(TLista.Create(Propietario))`. En el menú abre una ventana y en la ficha monta el formulario dentro de la pestaña. Para un destino en Clientes se selecciona el mantenimiento y se indica qué campo del detalle coincide con la clave maestra. Clientes es un destino registrado y puede elegirse con su ficha cerrada.
4. **Guardar borrador** permite cerrar y volver a abrir el proyecto. **Publicar elemento…** entrega sólo el seleccionado. **Publicar proyecto completo…** presenta el conjunto para confirmarlo. El usuario final ejecuta la versión publicada sin recompilar ViraCash. Despublicar retira el acceso y conserva borradores, tablas y registros. Publicar un origen activa el uso de un objeto que ya existe en la base.

### Dónde intervenir

| Si cambia… | Punto de entrada |
| --- | --- |
| Biblioteca, selección de elemento, guardado o publicación | [inMtoProyectoConsultoria.pas](../src/Forms/inMtoProyectoConsultoria.pas). Seguir `GuardarConjunto`, `CambiarEstado` y `MontarConsultoriaTMS`. |
| Selector de orígenes y campos, destinos, unidades o motor de impresión | [inMtoDisenadorPaginas.pas](../src/Forms/inMtoDisenadorPaginas.pas) y su DFM. El formulario recoge las opciones y el repositorio valida los metadatos al usarlos. |
| SQL, permisos, concurrencia o formato de almacenamiento | [UniDataPaginasExtension.pas](../src/DataModules/UniDataPaginasExtension.pas). Seguir `Origenes`, `Validar`, `GuardarProyecto`, `CambiarPublicacion` y `Abrir`. |
| Lista y ficha en ejecución, filtro, selector o cambio de cliente | [inMtoPaginaExtension.pas](../src/Forms/inMtoPaginaExtension.pas). `TPanelPagina` construye el contenido y `TPestanaVinculada.Sincronizar` sigue al registro maestro. El [formulario principal](../src/Core/inMtoPrincipal.pas) incorpora al menú las publicaciones autorizadas. |
| Unidad de script, formulario o ejemplo entregado de fábrica | [Plantilla](../src/Forms/Consultoria/Plantilla). Los `.psc` contienen Pascal Script, los `.sfm` contienen formularios y los `.ssproj` enumeran unidades. [Clientes.json](../src/Forms/Consultoria/Plantilla/Clientes.json) define los dos elementos del ejemplo. `Plantilla.rc` los incorpora al ejecutable mediante el objetivo `CompilarPlantillaConsultoria` de [vcash.dproj](../vcash.dproj). Una plantilla modificada se prueba abriendo un proyecto nuevo. Los borradores guardados contienen su propia copia. |
| Motor, paleta y apariencia | [inMtoConsultoriaLlamadas.pas](../src/Forms/inMtoConsultoriaLlamadas.pas) aloja el motor y registra los controles. [inLibMenusScripter.pas](../src/Lib/inLibMenusScripter.pas) configura el editor, las opciones y el pie de expresiones. |
| Impresión de un listado y salida a Excel | [inMtoModalImpConsultoria.pas](../src/Modals/inMtoModalImpConsultoria.pas). El diseñador elige FastReport por defecto o DevExpress por elemento. El diálogo prepara el A4 según las columnas, identifica los diseños FastReport guardados por elemento y genera la hoja DevExpress con tipos y formatos de celda. |

## Contrato de los proyectos guardados

La tabla de aplicación es `fza_consultoria_proyectos`. En `CODIGO_CPROY`, la clave histórica `TMS/<nombre del proyecto>` guarda el conjunto de archivos del IDE. Cada `Pagina/<identificador>` guarda en `CONTENIDO_CPROY` el borrador, la instantánea publicada y el origen retirado cuando procede. `VERSION_CPROY` permite detectar ediciones concurrentes. Al cambiar la serialización conviene probar la apertura de un proyecto anterior y una segunda edición concurrente. Los identificadores históricos forman parte del formato persistido aunque la interfaz use el nombre **Consultoría**.

El permiso de diseño es `menu.mnuEditorPaginas`. Los permisos de uso se consultan como `consultoria.<grupo>.<elemento>.<acción>` o por nombre de elemento cuando falta el grupo. Para comprobar lo que realmente ve un operario hay que usar un perfil sin permiso de diseño, porque el diseñador también tiene acceso de uso.

El script trabaja con los objetos que ViraCash registra para cada unidad. En **AntesGuardar**, `Registro.Campo`, `Registro.Texto` y `Registro.Asignar` leen o cambian el registro y `Error` permite detener el guardado con un mensaje. [ValidarMagnitud.psc](../src/Forms/Consultoria/Plantilla/ValidarMagnitud.psc) muestra valores por defecto, campos obligatorios, límites y traducción del error. **Selectores** configura el desplegable con tabla, clave y texto visible. La implementación actual conserva una referencia de selector por elemento. Para añadir una segunda, revisar tanto la serialización como ficha, validación y compatibilidad.

## Qué lleva la DEMO de medidas

La **Plantilla de Clientes** ofrece *Llamadas de clientes* y *Catálogo de medidas*. La **DEMO de medidas** toma de ella únicamente *Catálogo de medidas*, publicado como opción de menú del proyecto *Medidas de clientes*. La pestaña **Clientes ▸ Ficha ▸ Medidas del cliente** sigue siendo la entrada integrada para las sesiones, sus correcciones y las copias vinculadas a arreglos. El catálogo del consultor define las magnitudes disponibles. Hay que conservar los códigos existentes de ropa al añadir los de calzado.

| Pieza | Fuente y comprobación |
| --- | --- |
| Preparación del volcado | [incluir_medidas_demo.py](../../ViraCash_web/scripts/incluir_medidas_demo.py) toma dos rutas, origen y copia de destino. Añade el proyecto, la publicación, las magnitudes, la sesión de muestra y los catálogos de idiomas. Para inspeccionar la definición en memoria sirven `contenido_proyecto()` y `sql_ejemplo()`. |
| Cliente y resultados conocidos | [medicion_cliente_demo.sql](../../ViraCash_web/empaquetador/medicion_cliente_demo.sql) enlaza a **MODAS ALAMEDA DEMO SL**. La sesión contiene, en orden longitud/ancho/empeine, **254/96/240 mm** para el pie izquierdo y **257/98/243 mm** para el derecho. También incluye medidas de traje y cadera. |
| Sesiones e informes | [UniDataMedidasCliente.pas](../src/DataModules/UniDataMedidasCliente.pas), [impresión de medidas](../src/Modals/inMtoModalImpMedidasCliente.pas) y [dibujos](../src/Lib/inLibDibujoMedidas.pas). Hay cuatro fichas ilustradas de taller y una impresión general de la sesión. Las [muestras PDF y SQL de prácticas](../../ViraCash_web/manual/ejemplos/consultoria/) acompañan al manual en los cuatro idiomas para medidas. |
| Llamadas | La pestaña de la plantilla enlaza `CODIGO_CLI_CLI` con `CODIGO_CLI_CLLAM` de `fza_clientes_llamadas`. Esta última es opcional y se excluye en el [generador de huella](../eng/huella/regenerar_huella.py). El ejercicio independiente [agenda-llamadas.sql](../../ViraCash_web/manual/ejemplos/consultoria/agenda-llamadas.sql) crea una tabla y una vista propias, `demo_consultoria_llamadas` y `demo_consultoria_llamadas_pendientes`. |

## Idiomas y tema del diseñador

Los textos de la interfaz pasan por [inLibIdiomaConsultoria.pas](../src/Lib/inLibIdiomaConsultoria.pas) y el [catálogo integrado](../src/Lib/inLibTextosConsultoria.inc). Una fila de `fza_traducciones` puede prevalecer sobre el texto integrado. Para los dos avisos de permiso de diseño se alinearon las traducciones en [el SQL de idiomas](../../ViraCash_web/DESARROLLOS%20EN%20CURSO/20261127_consultoria_idiomas_textos.sql) y [el de mensajes de páginas](../../ViraCash_web/DESARROLLOS%20EN%20CURSO/20261127_consultoria_paginas_mensajes_textos.sql). El segundo corrige la redacción anterior cuando coincide exactamente. La prueba previa cubrió base nueva, base con la redacción antigua y fila personalizada.

En el diseñador, **Proyecto ▸ Diseño ▸ Editor de idiomas…** trabaja con el
proyecto abierto. Elige el idioma de destino para ver los textos pendientes.
La rejilla reúne rótulos, mensajes literales y claves de `Idiomas.Texto`.
Las sugerencias se basan en coincidencias exactas del español. Tienen
prioridad las traducciones del proyecto. Si hay varias traducciones
distintas del mismo texto en la misma fuente, la celda se deja en blanco.

**Mostrar también los traducidos** permite revisar los textos ya guardados.
**Aceptar** incorpora la columna de destino, incluidas las sugerencias
visibles que se hayan conservado, al `idiomas.json` del proyecto.
**Cancelar** descarta la edición de idiomas. Usa **Proyecto ▸ Guardar
borrador** para guardar en la base y publica cuando corresponda.

En script se usa `Idiomas.Texto('clave', 'Texto de respaldo')`. La búsqueda prueba idioma activo, español de la fila y texto de respaldo. El ejemplo [ValidarMagnitud.psc](../src/Forms/Consultoria/Plantilla/ValidarMagnitud.psc) permite probarlo provocando un máximo inferior al mínimo.

**Tema pendiente de decisión.** El editor de código ya aplica el aspecto Pascal clásico, con fondo azul marino, comentarios y numeración gris plata, fuente de 14 puntos y guía en la columna 80. [inLibFuenteInterfaz.pas](../src/Lib/inLibFuenteInterfaz.pas) elige la fuente. Para añadir temas elegibles, el punto de partida es `ColoresDelEditor` y `AplicarSintaxisPascal`. El formulario de script en modo diseño se excluye expresamente del skin DevExpress porque ambos intervienen en su procedimiento de ventana. Si se amplía el tema a toda la ventana, probar los cambios entre código y diseño y el cierre del IDE.

## Prueba breve para retomar el trabajo

1. En una base de prácticas con los orígenes de la agenda, seguir el capítulo 23 hasta guardar *Agenda comercial* con una pantalla y un listado. Cerrar el IDE, recuperar el borrador y comprobar nombres, orden, ancho y rótulos.
2. Publicar sólo la pantalla y comprobar el menú con un operario autorizado. Mantener el listado en borrador. Para probar la pestaña, vincular un elemento al código de cliente, publicar y alternar dos clientes con datos distintos. Despublicarlo y comprobar que desaparece el acceso y se conservan los registros.
3. En la DEMO de medidas, abrir el catálogo desde el menú y la sesión de **MODAS ALAMEDA DEMO SL** desde Clientes. Previsualizar ambas fichas de pie y cotejar los seis valores anteriores. Probar la ficha de traje y la de ropa. Para listados genéricos, verificar un filtro de fecha, la vista previa FastReport con un diseño guardado y la hoja Excel.
4. Cambiar el idioma de un usuario de pruebas y reabrir el elemento. Comprobar un rótulo de la aplicación y una validación del script. Así se ejercitan los dos catálogos.

**Resultado del 28/11/2026.** La prueba se ejecutó con `vcash.exe` 1.0.24.202611271033 (Win64) sobre una copia desechable de la DEMO de medidas con los SQL de agenda y expositores. Pasaron los pasos 1 a 3 en español: borrador recuperado con nombres, orden, ancho y rótulos; publicación de un solo elemento y del proyecto completo; cierre de DEMO-01 con una sola llamada pendiente después; pestaña en Clientes siguiendo a los clientes 293, 294 y 295; despublicación con registros conservados; y las cuatro fichas de taller con los seis valores de pie. El recorrido de la agenda y de expositores se repitió en inglés, catalán y chino con la interfaz y los rótulos del proyecto en cada idioma. Quedan sin ejercitar el menú con un operario sin permiso de diseño, el filtro de fecha, la vista previa con un diseño FastReport guardado, la hoja Excel y la traducción de una validación de script.

**Cómo repetirla.** Los scripts están en [consultoria_prueba_interactiva](../../ViraCash_web/scripts/consultoria_prueba_interactiva/). `vc.py` maneja `vcash.exe` en un escritorio de Windows que no se muestra, `agenda.ps1` y `ficha.ps1` recorren el taller e `idioma.ps1` lo repite en otro idioma con capturas. Hay que levantar antes un MariaDB propio con el volcado que genera `incluir_medidas_demo.py`, ajustar el puerto en `aux_prueba.ps1` y crear un perfil INI que apunte a él. Las órdenes de menú se localizan por posición porque sus identificadores cambian al publicar. Los diálogos de rótulo y ancho cambian de tamaño con el idioma, así que el botón de aceptar se busca entre sus controles. Conviene situar la base fuera de `ViraCash_web/tmp`: esa carpeta se limpia y los registros `prueba.log` de pruebas anteriores ya no existen.

**Corregido en esta revisión.** **Despublicar elemento…** sobre un elemento sin publicar mostraba la ventana de error de la aplicación. Ahora `CambiarEstado` avisa con un mensaje informativo, comprobado en pantalla con la compilación Win64.

**Mantenimiento completo.** Cada elemento elige su **Presentación** en *Elemento y unidades*: *Ventana simple (modal)*, que es el modelo anterior y el valor por defecto, o *Mantenimiento completo*. Se guarda en la clave `presentacion` del JSON de la página. En el segundo caso el menú Consultoría abre [inMtoConsultoriaMto.pas](../src/Forms/inMtoConsultoriaMto.pas), un descendiente de `TfrmMtoGen` sin DFM propio que crea las columnas en `CrearTablaPrincipal` y los editores de la ficha tras la primera apertura. Sus datos están en [UniDataMtoConsultoria.pas](../src/DataModules/UniDataMtoConsultoria.pas), que configura `unqryTablaG` con `TRepositorioPaginas.PrepararConsulta` y aplica antes de guardar la vigencia, el permiso, la unidad `AntesGuardar` y el selector. El formulario de script `Lista` y la unidad de entrada no intervienen en este modo; el formulario `Ficha` sí, cuando trae editores de datos. Solo se ofrece para pantallas, listados y análisis sobre tabla o vista; una pantalla editable tiene Lista y Ficha y el resto solo Lista. `TfrmMtoGen` ganó tres ganchos virtuales para admitirlo sin fila en `fza_winforms`: `CallPantalla`, `CrearDataModulePropio` y `PuedeAccionMto`. El aspecto de rejilla y los filtros se guardan por página, con el nombre `frmMtoCons` más un resumen del identificador. La pantalla de Permisos muestra una rama *Páginas de consultoría*. Abrir, editar, insertar y borrar exigen concesión expresa. Exportar a Excel e imprimir se permiten salvo denegación. Probado en una copia de la DEMO con una pantalla sobre tabla: abrir sin duplicar, convivir con Clientes, editar, alta, impresión y guardado de aspecto. Quedan sin probar un listado sobre vista, un elemento con selector y la denegación de permisos con un operario.

**Ficha diseñable.** La paleta del diseñador incluye ahora `TcxGroupBox`, `TcxPageControl`, `TcxTabSheet` y los editores enlazados a datos (`TcxDBTextEdit`, `TcxDBMemo`, `TcxDBDateEdit`, `TcxDBCheckBox`, `TcxDBSpinEdit`, `TcxDBCurrencyEdit`, `TcxDBComboBox`, `TcxDBLookupComboBox`). **Proyecto ▸ Diseño ▸ Generar campos en la ficha** añade al formulario `Ficha` un rótulo y un editor por cada campo elegido que aún no lo tiene, con su `DataBinding.DataField`; la generación trabaja sobre el texto del formulario en [inLibFichaConsultoria.pas](../src/Lib/inLibFichaConsultoria.pas) y el diseñador se cierra y se reabre para leerlo. Al abrir, `EnlazarFichaDisenada` conecta esos editores con el registro. La orden retira además el panel `pnlCampos` de la plantilla y deja los controles en el propio formulario, porque ese panel lo llena entero y en el diseñador cada clic en un hueco lo arrastraba a él; los rótulos se generan sin alto fijo para que no se corten con el escalado de pantalla. Lanzarla de nuevo sobre una ficha generada antes de este cambio la reorganiza igual. Con la pantalla escalada, el marco que TMS dibuja alrededor del formulario en diseño (`TControlDesignerFrame`) quedaba desplazado y más grande, porque fija su tamaño antes de entrar en su contenedor y la VCL lo vuelve a escalar; `AdoptarMarcoDiseno`, en [inLibMenusScripter.pas](../src/Lib/inLibMenusScripter.pas), lo mete en su contenedor al crear el editor, vacío y oculto, para que ya traiga esa escala cuando TMS le da el tamaño. Confirmado en pantalla al 125 %. Los formularios de la plantilla llevaban `Position` como propiedad real y el diseñador los centraba; ahora va en `SaveProps`, donde TMS guarda lo que solo vale al ejecutar, y `PosicionComoPropiedadGuardada` hace el mismo cambio al leer los proyectos ya guardados. El formulario aparece en la esquina del área de diseño y la ficha sigue centrándose al ejecutarse. El diseñador arranca maximizado. Regla única: si la ficha trae al menos un editor de datos, no se genera ninguno automático; sin ninguno, sigue la ficha automática en `pnlCampos`. Vale para la ventana simple y para el mantenimiento completo, que monta el formulario con `MontarFichaTMS` dentro de su pestaña Ficha. Probado en una copia de la DEMO: generar cinco campos, verlos en el diseñador, y editar y dar de alta desde la ficha diseñada en los dos modos. Sin probar: recolocar los controles a mano en el diseñador, soltar pestañas dentro de un `TcxPageControl` y editar `DataBinding.DataField` desde el inspector.

**Selectores.** Se configuran en el diseñador con **Selector…**, en *Lista y ficha*, sin escribir código: tabla o vista de referencia, campo que se guarda, campo que se muestra, rótulo, filtro opcional y casilla para añadir el botón de búsqueda en ventana. El diálogo está en [inMtoSelectorConsultoria.pas](../src/Forms/inMtoSelectorConsultoria.pas). Un elemento admite un selector por campo y varios campos con selector: `TPaginaExtension.Referencias` sustituye al antiguo `Referencia` y se guarda en la clave `referencias` del JSON; las definiciones con las claves `ref…` se siguen leyendo. La unidad de script `Selectores` continúa funcionando; sus selectores se marcan `deScript`, se recalculan al ejecutarla y no pisan un campo configurado en el diseñador. `TSelectoresPagina`, en [inMtoPaginaExtension.pas](../src/Forms/inMtoPaginaExtension.pas), mantiene una lista por campo y configura columnas y editores. En el desplegable el código va primero. Con la casilla de búsqueda, el editor lleva la flecha y un botón de tres puntos que abre `TfrmMtoSearch` con una consulta propia y devuelve la clave elegida. **Generar campos en la ficha** ejecuta antes la unidad de selectores para crear como desplegables los campos que lo son, y no duplica un rótulo que siga en la ficha. Probado en una copia de la DEMO con un selector de clientes: diálogo, ficha generada, lista con nombres, búsqueda en ventana y grabación. Sin probar: dos campos con selector a la vez y el botón de búsqueda en la ventana simple.

**Maestro-detalle.** Un elemento sobre tabla en *Mantenimiento completo* puede llevar detalles: tablas hijas cuyas líneas se editan en la ficha. Se configuran en el diseñador con **Detalles…** ([inMtoDetallesConsultoria.pas](../src/Forms/inMtoDetallesConsultoria.pas)): título, tabla de las líneas, campo de la línea que enlaza, campo del registro con el que enlaza y columnas de la rejilla. Se guardan en `TPaginaExtension.Detalles`, clave `detalles` del JSON. La ventana simple los ignora.

- *Datos.* `TdmMtoConsultoria` crea una consulta por detalle con los cambios en caché y sigue el mecanismo de cambios diferidos de `TdmBase`, el mismo de Almacenes y sus cajas. Tocar una línea deja el registro en edición; **Grabar** guarda registro y líneas en una transacción y **Cancelar** descarta las dos cosas. El campo de enlace se rellena al grabar, cuando ya se conoce la clave, también la que asigna el servidor en un alta. Borrar el registro borra antes sus líneas, en la misma transacción, y la pregunta de confirmación lo avisa con el número de líneas.
- *Carga.* Las líneas se consultan al cambiar de registro y solo mientras la ficha está a la vista. Lo avisa un `TDataLink` sobre `dsTablaG`; no hay temporizadores. Con líneas sin grabar no se recarga.
- *Pantalla.* Sin ficha diseñada, las rejillas van en pestañas al pie de la ficha, con divisor. Con ficha diseñada, cada rejilla ocupa el control llamado `pnlDetalle1`, `pnlDetalle2`…; **Generar campos en la ficha** añade esos paneles para colocarlos en el diseñador. Si falta el panel, el detalle va al pie. La columna de enlace y la clave autonumérica no se muestran.
- *Rótulos y selectores de las líneas.* Si el mismo proyecto publica un elemento sobre la tabla de las líneas, la rejilla toma de él rótulos, anchos y selectores. Sin ese elemento, las columnas llevan el nombre del campo.
- *Probado* en una copia de la DEMO con una tabla hija creada para la prueba: diálogo del diseñador, carga de líneas, alta de línea en registro existente, alta de registro nuevo con línea, cancelación y borrado con líneas. *Sin probar:* dos detalles a la vez, clave del registro tecleada en lugar de autonumérica, panel `pnlDetalleN` en ficha diseñada, rótulos y selectores heredados, y un fallo a mitad de grabación. Los selectores de las líneas no se validan al grabar y no hay script «antes de guardar» por línea.

**Ajustes del 29/11 tras las pruebas del usuario.**

- *Pestañas de detalle.* El título lleva delante su número con atajo (`&1 Notas`, `&2 …`). Solo en las pestañas del pie; un panel `pnlDetalleN` conserva el título del diseño.
- *Aspecto guardado.* El guardado de aspecto de `TfrmMtoGen` recorre los componentes del formulario por nombre y se aplica al crear la pantalla. Las rejillas de detalle y su divisor se crean después, al abrir, y no tenían nombre: se grababan con clave vacía y no se restauraban. Ahora se llaman `grdDetalleN`, `tvDetalleN`, `pcDetalles` y `splDetalles`, y `CrearDetalles` llama a `TfrmMtoGen.AplicarPerfilAControlesTardios`, método protegido nuevo que vuelve a aplicar columnas y separadores. Probado en la copia de la DEMO: las claves `tvDetalle1_…` y `oSplitter__splDetalles` se graban y, cambiadas en la tabla de perfiles, la pantalla reabre con esos valores. Un aspecto guardado manda sobre los anchos de *Datos y publicación* hasta que se restablece.
- *Ficha generada.* **Generar campos en la ficha** se acerca a la ficha automática: `EnlazarFichaDisenada` deshabilita los editores de campos de solo lectura, un campo con selector y sin rótulo propio toma el rótulo del selector, y ya no genera el panel de líneas: el usuario vio que con él desaparecían las pestañas del pie y su divisor. Sin panel `pnlDetalleN` las líneas siguen al pie también con ficha diseñada; quien las quiera dentro del diseño coloca a mano un control con ese nombre. `GenerarCamposFicha` conserva el parámetro de títulos, sin uso desde el diseñador. Compilado; sin ver en pantalla.
- *Escala.* En la pantalla del usuario (125 %) la ficha generada sale con las posiciones sin escalar: editores en x≈209 y filas cada 34 px, frente a x≈261 y 42 px de la automática. Sin resolver. No se ha comprobado cómo carga el diseñador un formulario sin `PixelsPerInch`; el entorno de pruebas oculto va al 100 % y no sirve para verlo.
- *Selector.* El usuario vio el mismo cliente en todos los registros; en la base los dos tenían el mismo código. No se reprodujo asignando desde el desplegable ni desde la búsqueda, ni con un código ausente de la lista. Sin causa conocida.
- *Publicar.* El usuario vio la aplicación colgada al publicar tras **Guardar borrador**. Sin error en el registro y sin reproducir.
- *Dirección pedida por el usuario.* Editar controles con sus propiedades y eventos, al estilo de Delphi, en lugar de un diálogo a medida por función, y que el diseño se parezca al resultado final. Propuesta sin empezar: un formulario **Pantalla** en el proyecto con la rejilla, las columnas, las pestañas y los botones del mantenimiento, cuyas propiedades y eventos se aplican a los controles reales por nombre. Dudas abiertas: enganchar eventos de la rejilla de DevExpress en el motor de script y seleccionar columnas en el diseñador. El formato condicional por reglas se descartó a favor de esto.
- *Avisos de validación.* El texto que el script deja en `Error`, los avisos de selector («Seleccione un valor…», «El valor… ya no está disponible») y el de falta de permiso de edición se lanzan como `EValidacionBBDD`. Antes eran `EDatabaseError` y, en el mantenimiento completo, **Grabar** los envolvía en «Error al grabar» con la ventana de error y la pila. Probado: sale la ventana «Advertencia», la ficha sigue en edición y no se guarda.
- *Más columnas en la búsqueda del selector.* La ventana de búsqueda recibe todos los campos de la tabla o vista de referencia (`Opciones(…, ACompleta)`), además de código y texto. Salen ocultos y el usuario los activa en el menú de columnas (botón derecho sobre la rejilla); con **Alt+F12** guarda el aspecto. Para eso `TfrmMtoSearch` reconoce `TField.Tag = CAMPO_OCULTO_HASTA_ELEGIRLO`: columna creada, no visible, personalizable. Para acotar los campos basta apuntar el selector a una vista propia. El desplegable no cambia.
- *Dos cambios en código común, a raíz de lo anterior.* `TfrmMtoGen.CrearTablaPrincipal` asigna la persistencia de perfiles también a las pantallas sin data module: sin ella, Alt+F12 fallaba con «La persistencia de perfiles no está configurada» en cualquier búsqueda abierta sobre un dataset. Y `TGestorGuiasGridMto.ConstruirMenu` ya no ofrece las columnas con `VisibleForCustomization` a falso; afecta al menú de columnas de todos los mantenimientos. Probado en la búsqueda del selector: activar `TELEFONO_CLI`, guardar con Alt+F12, cerrar, reabrir y elegir un cliente. Sin probar en otras pantallas.
- *Documento del ejemplo.* `ViraCash_web\manual\ejemplos\consultoria\llamadas-con-notas.pdf`, generado desde un HTML con Edge sin interfaz; el HTML y las capturas no se han guardado fuera de la carpeta temporal de la sesión.
- *Pruebas.* `vc.py` arranca el ejecutable de `VC_EXE`; sin esa variable lanza uno antiguo por defecto. Cada orden de PowerShell es una sesión nueva: hay que fijarla en la misma orden que `Vc iniciar`.

### Permisos del mantenimiento completo · 30/11/2026

Los códigos de permiso siguen siendo `consultoria.<grupo>.<elemento>.<acción>`.
Con solo **abrir** se consultan la lista, la ficha y el detalle. **Editar**
autoriza los cambios del registro existente y de sus líneas. **Insertar**
autoriza grabar el registro nuevo y **borrar** autoriza eliminar el registro
y sus líneas en la misma transacción. El botón **Grabar** y F12 comparten
la acción que comprueba el permiso según el estado del registro.

Prueba en una copia desechable de la DEMO con `VendedorDemo`, del grupo
`Vendedores`, sin permiso de diseño. Se inició una sesión para cada
combinación y se cotejaron los datos de la tabla y de sus líneas:

| Concesiones | Resultado en ejecución |
| --- | --- |
| Ninguna | La opción de menú no apareció. Enviar el comando de menú de una sesión autorizada tampoco abrió la página. |
| Abrir | Se vieron la ficha y sus líneas. Insert, F2, F12, el botón Grabar y los intentos de modificar las líneas dejaron los datos intactos. |
| Abrir y editar | F2 habilitó la edición y el botón Grabar guardó los cambios de cabecera y de una línea existente. Insert dejó la pantalla en consulta. |
| Abrir e insertar | Insert y F12 crearon un registro. F2 dejó el registro existente en consulta. |
| Abrir y borrar | El botón del navegador pidió confirmación y eliminó el registro elegido junto con sus líneas. Insert, F2 y F12 dejaron la pantalla en consulta. |

Release compilado en Win32 y Win64. Se probó el alta en Win64 y el resto
de la matriz en Win32. Quedan pendientes el atajo de apertura de la
pantalla, Ctrl+Supr para el borrado y comprobar que la concesión se conserva
al registrar la publicación en `fza_winforms`.

### Acciones de ficha · 30/11/2026

- En **Ficha ▸ Diseño**, la paleta ofrece `TActionList`, `TAction` y
  `TAccionIrMantenimiento`. El TMS integrado admite `ShortCut` en el
  inspector y la lista ofrece **Añadir acción de script** y **Añadir acción
  para ir a mantenimiento** en su menú contextual. El inspector permite
  renombrar la acción con `Name`. Para quitarla, usa **Quitar acción** en
  el menú contextual de ese componente.
- En una `TAction`, enlaza `OnExecute` en la pestaña **Eventos**. Para
  navegar desde el script, usa
  `Consultoria.AbrirMantenimiento('Clientes', Registro.Texto('cliente'))`.
  Para una pantalla del registro, usa también `WinForms/<CALL>`, donde
  `CALL` identifica la fila de `fza_winforms`. Se admiten los títulos y
  las clases de los destinos anteriores y los nombres de mantenimientos
  publicados. Si coinciden varios nombres de página, usa `grupo.elemento`.
- Para hacerlo visualmente, añade `TAccionIrMantenimiento` y elige **Ir a
  mantenimiento** en su menú contextual. Selecciona el destino y el campo
  que contiene la clave, o **Sin clave** para abrirlo directamente. Para
  un documento, selecciona el número y la serie. Captura la combinación en
  **Atajo**. El catálogo toma las pantallas de `fza_winforms` y los
  mantenimientos publicados de Consultoría.
  En ambas vías, el desplegable de `Action` del `TcxButton` enlaza el mismo
  componente que usa el atajo. La acción derivada mantiene ese único
  componente para el botón, el atajo y la concesión de ejecución.
- Si el diseño no tiene editores enlazados, los campos siguen en la ficha
  automática. Se conserva la sesión TMS y los controles visibles diseñados
  ocupan la parte superior. Una ficha que solo tiene acciones conserva sus
  atajos aunque quede oculta.
- **Permisos ▸ Páginas de consultoría** ofrece **Ejecutar** seguido del
  nombre de cada acción publicada. La concesión usa el identificador de
  página y el nombre del componente, resumidos para caber en
  `CODIGO_PERM`. Cambiar `Caption` conserva la concesión. Cambiar `Name`
  crea otro código. Al despublicar o publicar la ficha sin esa acción, la
  concesión deja de ofrecerse. Quien tiene permiso de diseño puede ejecutar
  las acciones de consultoría. La apertura comprueba el acceso al destino.
- El formulario principal despacha el atajo a la página activa, desde
  cualquier control de esa página. Una acción de navegación puede usar
  el atajo de menú de su propio destino. Las demás colisiones se avisan
  al guardar el borrador o publicar.
  La navegación abre por el circuito habitual de mantenimientos y usa
  `LocalizarYEnfocar`, la localización por clave de ViraCash, sobre la
  consulta del destino. Una clave ausente o excluida por el filtro de esa
  consulta deja intacto su registro anterior. La edición del origen
  permanece abierta.

**Prueba en la DEMO.** El menú de Clientes lleva Ctrl+K, definido también
en el DFM del principal. Para comprobar los atajos de ficha se usaron
Ctrl+Mayús+K para el script y Ctrl+Mayús+M para la vía visual. Se probó con
`VendedorDemo` en una copia desechable, con las llamadas de ejemplo y una
tabla de notas. Desde la lista, un editor o el detalle se localizó el
cliente en la misma ventana de Clientes. Desde otra pestaña el atajo no
ejecutó la acción. Se probó también en modo MDI, con ambas pantallas en
pestañas. La clave inexistente mostró una advertencia y conservó el
registro anterior. La clave vacía activó Clientes en el registro que ya
mostraba. Una edición pendiente se usó para navegar y siguió pendiente
al volver. Se verificaron el botón de script, el botón y atajo visuales,
y el atajo en una ficha automática. Con el permiso de acción ausente se
deshabilitaron ambos botones y atajos. Con Clientes denegado, el botón y
el atajo mostraron la advertencia y el destino siguió cerrado.

El diseñador guardó el enlace visual a Clientes y al campo `cliente`.
Los avisos de guardado detectaron F12 y Ctrl+K. En el árbol de Permisos
apareció la nueva acción al publicar, desapareció al quitarla y volver a
publicar, y se retiró toda la rama de la página al despublicarla. En Win64
también se localizó un registro en otra página publicada por su nombre y
se comprobó el aviso ante un destino desconocido.

### Revisión de Eliminar, atajos comunes y salidas · 30/11/2026

La traza original de **Edición ▸ Eliminar** registra una
`EAccessViolation` al leer la dirección `000204AC`. El error aparece al
guardar, en `TAdvCustomFormDesigner.SaveToStream`, llamado desde
`TIDEEngine.SaveFile`. Se retiraba el componente del diseño en memoria y
fallaba su serialización. Ese paso ocurre antes de escribir el borrador
en la base. El fallo de la traza original no se reprodujo en todas las
eliminaciones con la versión anterior. Para una acción seleccionada,
**Eliminar**, Supr y
Ctrl+Supr limpian ahora la selección antes de liberar el componente,
igual que **Quitar acción**. Para selecciones múltiples, el diseñador
conserva su operación general.

En Win32 se retiró una acción con **Eliminar** y con Ctrl+Supr. Se guardó
el borrador, se comprobó la ausencia de la acción y se reabrió la ficha.
Las huellas del contenido publicado coincidieron antes y después de
guardar. También se comprobó que Supr devolvía la selección al formulario.

**Regresión de mantenimientos estándar.** En la DEMO, Ctrl+P abrió
Proveedores, F2 inició la edición y **Cancelar** devolvió la ficha a
consulta. El menú abrió Artículos. Desde su rejilla, Ctrl+N abrió
Familias en `CALV` y reutilizó la misma instancia de búsqueda para
`ROPA`. Ctrl+Tab volvió a otra ventana abierta. Se ejercitaron así la
apertura habitual, los atajos del mantenimiento y la ruta común de
apertura por clave.

**Excel e Imprimir.** Se probaron por separado con `VendedorDemo`,
con acceso a la página. Ambas salidas se permiten por defecto.

| Regla de Excel | Regla de Imprimir | Resultado en ejecución |
| --- | --- | --- |
| Ausente | Ausente | Se guardó un XLSX desde la rejilla y se abrió el diálogo con Excel, Vista preliminar e Imprimir. |
| Permitido | Denegado | Se abrió el guardado de Excel. El botón Imprimir quedó oculto y su posición no abrió el diálogo. |
| Denegado | Permitido | La exportación quedó oculta en la rejilla y en el diálogo. La vista previa FastReport abrió el informe con sus opciones de exportación deshabilitadas. |
| Denegado | Denegado | Ninguna de las dos salidas abrió un diálogo. |

Se comprobó la impresión mediante la vista previa FastReport. Quedan
sin probar el envío a la impresora y la vista previa DevExpress en esta
matriz.

**Publicación como pantalla propia.** Desde **Proyecto → Datos y publicación
→ Publicación → Pantalla propia…** se puede indicar el nombre del mantenimiento,
el atajo de apertura, un menú existente o el nombre de uno nuevo, la posición
(1 para la primera opción, 0 para el final) y el icono. La opción se aplica con
**Publicar elemento…**. Con todos los campos vacíos, se aplica la configuración
clásica y la opción de menú se añade al final de Consultoría cuando está marcada.
El icono se elige del catálogo del programa y usa las resoluciones disponibles
en `IconosMenu.res` (16, 24, 32 y 48 px) según el DPI.

El bloque `pantallaPropia` forma parte de la definición que se publica. En la
misma transacción, `fza_winforms` registra la llamada estable
`Consultoria/<id>` y el atajo como valor numérico VCL. Al despublicar o
publicar de nuevo con los campos vacíos se retira la fila de esa página.
La clase compartida crea cada mantenimiento a partir de su identificador.
Los permisos siguen usando `consultoria.<grupo>.<elemento>.<acción>` y el
perfil se carga por el `Name` específico de la página.

En una copia desechable de DEMO, se publicó con icono en un menú nuevo y
también como primera opción de **Archivo**. Se rechazó un atajo del programa
y el de otra página publicada. Despublicar y republicar dio respectivamente
cero y una fila en `fza_winforms`. Con los campos vacíos se abrió desde el
menú Consultoría. Con `VendedorDemo`, el atajo y el menú activaron la misma
ventana en SDI y la misma pestaña en MDI. Al denegar `abrir`, desapareció la
opción y el atajo dejó de abrirla. Los permisos concedidos y las anchuras guardadas en la rejilla se conservaron
al publicar como pantalla propia. Se compiló Release para Win32 y Win64
con la huella del esquema. La comprobación visual del icono se hizo al 100 %.

### Formulario Pantalla · viabilidad y editor de columnas

La prueba se hizo con **Llamadas con notas** y su detalle Notas en una copia
desechable de DEMO. Se usó un formulario de script de prueba con una rejilla
DevExpress y dos columnas enlazadas a los campos `cliente` y `motivo`.

- **Selección.** La rejilla muestra sus cabeceras en Diseño. Pulsar una
  cabecera selecciona el `TcxGrid`. El desplegable del inspector sí incluye
  los subcomponentes `TcxGridDBColumn`. Se cambió un rótulo en el inspector,
  se vio en la rejilla y se comprobó su persistencia en el borrador.
- **Editor.** Seleccionar la rejilla y abrir **Editar columnas…**
  desde su menú contextual muestra la lista. **Subir** y **Bajar** reorganizan la lista en el diálogo.
  **Editar en el inspector** aplica el orden y selecciona la columna
  elegida. Doble clic sobre una fila del diálogo hace lo mismo. Rótulo,
  ancho y demás propiedades se editan en el inspector de TMS. **Cancelar**
  descarta el orden provisional. Se verificó la selección, la cancelación
  y el orden de los componentes en el formulario guardado en Win32.
  En Win64 se reabrió el borrador y se comprobó el orden y la selección.
  Release compiló en ambas plataformas. Con `VendedorDemo` y solo
  `abrir` se comprobaron la ficha y la rejilla de Notas en Win32.
- **Aplicación a la pantalla real.** La sonda localizó `btnSalir` por
  nombre y la columna real por `DataBinding.FieldName` dentro de
  `cxGrdDBTabPrin`. Copió el rótulo y el ancho de 213 px a la columna
  existente. Un clic en el botón real invocó temporalmente el `OnClick`
  de script. Se conservaron las instancias, la fuente de datos y el
  manejador original. Se retiró la instrumentación de la sonda.
- **Evento de color.** El motor rechazó el enlace directo de
  `Styles.OnGetContentStyle` con
  `Event adapter not defined for 'OnGetContentStyle' property (TcxGridGetCellStyleEvent)`.
  La alternativa es un evento de Consultoría visible en el inspector.
  El adaptador Delphi entregaría el registro que se pinta y recogería
  color de fondo, color de texto y negrita. DevExpress seguiría resolviendo
  el estilo nativo. La evaluación por fila y el tratamiento de errores
  quedan pendientes de medir e implementar.
- **Escala.** En el diseñador y en ejecución al 100 %, un formulario sin
  `PixelsPerInch` y otro con valor 96 conservaron x=209 y el paso de
  34 px. Grabar 120 con esas mismas coordenadas redujo los valores a
  167 y 27 px. En la prueba por código, `ScaleForPPI(120)` llevó los
  valores de la ficha de 96 a 261 y 43 px. Se propone generar a 96 DPI
  y aplicar el factor de la ventana anfitriona una vez al incrustar.
  Queda por verificar con una pantalla real al 125 %.

Para comprobar el 125 %, iniciar ViraCash en el monitor configurado a esa
escala. Abrir como mantenimiento completo la misma página una vez con
ficha automática y otra con una ficha generada a 96 DPI. En ambas, medir
desde el borde cliente el inicio de los editores de dos campos consecutivos
y su distancia vertical. Comparar también esos puntos con la vista Diseño.
Los valores esperados para la muestra de la sonda son x≈261 y paso≈43 px.

### Diseñar Pantalla y editar la lista y los detalles

En un elemento con presentación **Mantenimiento completo**, abrir
**Proyecto → Diseño → Diseñar pantalla…**. El diseñador crea el formulario si
falta. En **Lista** está la rejilla principal. Para editar Notas,
seleccionar el control de pestañas y usar **Mostrar pestaña «Ficha»**
en su menú contextual. Los campos de la ficha se editan en el
formulario **Ficha**.

En la rejilla elegida, abrir **Editar columnas…** desde su menú
contextual. **Subir** y **Bajar** fijan el orden y **Editar en el
inspector** selecciona la columna. El diseño guarda rótulos, anchos,
orden, visibilidad, alineación y aspecto. El inspector permite
configurar estilo estático en `Styles.Content`, pie en
`OptionsView.Footer` y totales en `Summary` de cada columna.
**Publicar elemento…** aplica el diseño al volver a abrir la pantalla.

Cada elemento enlaza su unidad mediante `unidadPantalla` en el JSON.
La primera usa `Pantalla.psc` y `pantalla.sfm`. Las siguientes llevan
un sufijo numérico para separar diseños del mismo proyecto. Ambos
archivos viajan con el borrador y con la instantánea publicada.
La rejilla principal usa `cxGrdPrincipal` y `cxGrdDBTabPrin`. Las de
detalle usan `grdDetalleN` y `tvDetalleN`, numeradas desde 1. Las
pestañas son `tsLista`, `tsFicha` y `tsDetalleN`. El contenedor y el
divisor de los detalles usan `pcDetalles` y `splDetalles`. Las columnas
se emparejan por la vista y `DataBinding.FieldName`.

**Datos y publicación** muestra los rótulos, anchos y orden guardados
en Pantalla y aplica sus cambios al mismo diseño. Al añadir o retirar
campos se sincronizan las columnas. El mantenimiento conserva los
datos, los selectores y los permisos. Grabar, Cancelar, Salir y la
lista son obligatorios. Los perfiles de aspecto de usuario y grupo se
aplican al diseño para el que se guardaron. Al publicar un diseño nuevo
se ven sus rótulos, orden y anchos. Si se vuelve a publicar el mismo
diseño, se recupera el aspecto guardado para él.

Tras publicar, vuelve a abrir el elemento desde el menú o su atajo. Si
la pantalla sigue abierta, ViraCash carga la publicación nueva al abrirla
de nuevo. Si hay una edición pendiente, conserva la pestaña y avisa.

**Prueba en la copia de DEMO.** En *Llamadas con notas*, el editor
movió `motivo` al primer puesto y lo renombró a «Asunto de la llamada».
En Notas, `nota` se renombró a «Observaciones de la llamada» y se
amplió a 270 px. Ambos cambios se vieron en el mantenimiento publicado
con `VendedorDemo` y su permiso de apertura. Después se añadió
`realizada` desde Datos y publicación conservando los rótulos y el
orden anterior. La comprobación visual fue al 100 %. Quedan por
verificar el 125 %, los formatos y estilos avanzados y la
configuración de varias rejillas de detalle. Los eventos de Pantalla
siguen pendientes.

**Color de filas desde el inspector.** Al abrir **Diseñar pantalla…** se
incorpora una configuración por rejilla si falta. El componente
`colorFilascxGrdDBTabPrin` admite un campo presente en la lista y un color
para cada estado. En *Llamadas con notas* se configuró `Campo=realizada`,
`ColorSinValor=clYellow` y `ColorConValor=clMoneyGreen`. La rejilla evalúa
el valor de la fila que está dibujando. Con `VendedorDemo` se comprobaron
ambos colores y el cambio al grabar la fecha en una llamada pendiente.
La selección puede superponer los colores del tema. Release compiló para
Win32 y Win64.

Para distinguir estados concretos, selecciona en **Campo** el campo de
estado y abre **ColoresPorValor** en el inspector. Escribe una regla por
línea, por ejemplo `ERROR=clRed` y `BORRADOR=clYellow`. Se compara el
valor del campo completo, sin diferenciar mayúsculas y minúsculas y
omitiendo espacios en los extremos. Las reglas tienen prioridad sobre
**ColorConValor**, que pinta los demás valores no vacíos. Usa `clNone`
en **ColorConValor** para dejar esos valores con el aspecto de la
rejilla. **ColorSinValor** sigue controlando los valores vacíos.

**Abrir una factura desde un listado.** En el proyecto de facturas por
estado, incluye los campos de serie y número en la lista. En **Ficha ▸
Diseño**, añade una lista de acciones y elige **Añadir acción para ir a
mantenimiento**. Selecciona **Factura de venta** y configura el campo de
la clave como el número y el campo de la serie como la serie. Por
ejemplo, usa `numero` y `serie` en la vista del manual. En **Atajo**,
pulsa **Ctrl+Alt+F** o **Ctrl+Mayús+F** y publica el elemento.

Selecciona una fila de **Lista** y pulsa el atajo. ViraCash consulta el
tipo de la factura por serie y número y abre Venta Mayor o Simplificadas
según corresponda. El operario necesita el permiso **Ejecutar** de la
acción y acceso al mantenimiento de destino. En un listado de solo
lectura las acciones se configuran en **Ficha ▸ Diseño** y se ejecutan
desde **Lista**.

**Cambio de registro en una pestaña.** Cada cambio de cliente tardaba varios segundos por dos motivos. `TPestanaVinculada.Sincronizar` destruía el panel y volvía a compilar y ejecutar el proyecto de script; ahora `CambiarClave` conserva lo montado y `TPanelPagina` solo vuelve a consultar. Los proyectos que usan `Consultoria.HistorialLlamadas` se siguen reconstruyendo, porque el historial recibe la clave al montarse. Además, `TRepositorioPaginas.Origenes` validaba el origen con un `EXISTS` correlacionado sobre `information_schema` que recorría las columnas de todo el esquema (1,8 a 3,3 s en la base de desarrollo); con el nombre fijado en las dos consultas el servidor abre solo ese objeto. Medido con el registro general del servidor en una copia de la DEMO: unos 12 ms de SQL por cambio. Queda por explicar la lectura de `fza_clientes_llamadas`, que en la base de desarrollo tardó 0,7 s con la tabla indexada por cliente: UniDAC abre una conexión aparte tras cada consulta para leer las columnas generadas, y conviene medirlo allí con el LOG SQL activado.

**Observaciones abiertas.** **Nombre del proyecto** se rellena con el nombre de la página mientras está vacío y el capítulo 23 no lo menciona. En la ficha de Clientes, *Medidas del cliente* y *Otros* comparten el número 6 de pestaña. El selector de sesiones de medidas muestra el identificador interno de la sesión.

**Manual.** Las 39 capturas que faltaban del capítulo 23 en catalán, inglés y chino se hicieron con el tema `TheAsphaltWorld`, registrado como `tema_activo` en `capturas.json`, y se publicaron en viracash.net junto con las 120 páginas regeneradas. No siguen el reparto de `tema_previsto`. Al regenerar, `sincronizar_capturas_portada.py` reescribe «ViraCash» como «Factuzam» en las cuatro portadas y en su inventario: ese cambio se deshizo y no se publicó, y hay que corregir el script antes de volver a sincronizar las portadas.

**Ejecutables.** En la fecha del relevo, las copias locales de `Win32/Release/vcash.exe` y `Win64/Release/vcash.exe` coincidían por SHA-256 con sus respectivas compilaciones en `build/reproducible/bin`.

### Aceptación de la DEMO de Medidas · DEM-01-R04

El 28/11/2026 el puesto D comprobó en la aplicación instalada el catálogo, el historial y las cuatro vistas preliminares. El [comprobante de D](../../../viracash_web/bateria64/rondas/DEM-01-R04/evidencias/D/resultado_demo.txt) identifica el instalador por SHA-256 y recoge la comparación de servicios y ficheros. FZ-ISSUE-1319 quedó cerrada según el coordinador. Se verificó el puerto **elegido**, 3308. Quedó sin observar el puerto que proponía por defecto el asistente, ya que el usuario completó la instalación con elevación.

| Recorrido reproducido por D | Resultado |
| --- | --- |
| Acceso directo **ViraCash DEMO 2** → aceptar el aviso de modo DEMO | Accedió como Administrador a `127.0.0.1:3308`. La carpeta `C:\Program Files\ViraCash DEMO 2` y el servicio `MariaDBViraCashDemo2` eran propios. La instalación anterior conservó su inventario de 2.450 ficheros y el servicio de la batería siguió en 3306. |
| **Consultoría ▸ Medidas de clientes · Catálogo de medidas** | El [catálogo](../../../viracash_web/bateria64/rondas/DEM-01-R04/evidencias/D/P1_04_catalogo_medidas.jpg) ya estaba publicado y mostraba 12 magnitudes activas. |
| **Archivo ▸ Clientes ▸ 293 MODAS ALAMEDA DEMO SL ▸ Ficha ▸ 6_Medidas del cliente** | En el [historial](../../../viracash_web/bateria64/rondas/DEM-01-R04/evidencias/D/P1_07_historial_mediciones.jpg) figuraba una medición, **Modelo de taller**, con el motivo «Prueba de traje y calzado a medida». |
| **Imprimir medición ▸ ficha elegida ▸ Vista preliminar** | [Pie izquierdo](../../../viracash_web/bateria64/rondas/DEM-01-R04/evidencias/D/P1_09_ficha_pie_izquierdo.jpg) 254/96/240 mm. [Pie derecho](../../../viracash_web/bateria64/rondas/DEM-01-R04/evidencias/D/P1_10_ficha_pie_derecho.jpg) 257/98/243 mm y dibujo en espejo. [Traje](../../../viracash_web/bateria64/rondas/DEM-01-R04/evidencias/D/P1_11_ficha_traje.jpg) 42/98/87/63/73 cm. [Ropa general](../../../viracash_web/bateria64/rondas/DEM-01-R04/evidencias/D/P1_12_medidas_generales_ropa.jpg) añade 101 cm de cadera. Cada ficha ocupó una página. |

**Seguimiento de baja prioridad, FZ-ISSUE-1320.** La ficha de Clientes repite el número 6 en dos pestañas. «Persona que mide» muestra «Modelo de taller». El país del cliente de muestra es Reino Unido y su código postal corresponde a Zamora.

## Integración con canales de venta

La plantilla incluye el monitor, las conexiones y la ficha **Artículos por canal de venta**.
El productor de catálogo encola cambios y el consumidor los entrega a un webservice JSON.
El consumidor también recibe pedidos y los graba en el mantenimiento de pedidos de venta.
El protocolo común se ha probado con una tienda HTTP local y una copia de la base demo.
Shopify, Amazon y AliExpress disponen además de adaptadores incluidos en el consumidor.
La prueba de cada API usa respuestas de vendedor simuladas.

Para habilitar el monitor, instalar en la base de la consultoría primero el
[SQL de la cola](../../ViraCash_web/DESARROLLOS%20EN%20CURSO/20261210_consultoria_marketplaces_cola.sql)
y después la [vista del monitor](../../ViraCash_web/DESARROLLOS%20EN%20CURSO/20261210_consultoria_marketplaces_monitor.sql).
En **Consultoría → Diseñador de consultoría**, elegir **Plantilla de canales de
venta · monitor de cola**. Asignar un nombre al proyecto en **Datos y
publicación…**, guardar el borrador y publicar el elemento **Cola de canales
de venta**. Conceder el permiso de apertura al perfil que deba ver los
trabajos de todas las conexiones de esa base.

### Activar la producción de trabajos de catálogo

1. Aplicar también el [SQL de selección y lecturas](../../ViraCash_web/DESARROLLOS%20EN%20CURSO/20261210_consultoria_marketplaces_catalogo.sql)
   seguido del [SQL de textos, fotos y recepción](../../ViraCash_web/DESARROLLOS%20EN%20CURSO/20261210_consultoria_marketplaces_intercambio.sql)
   y del [SQL de configuración y equivalencias](../../ViraCash_web/DESARROLLOS%20EN%20CURSO/20261210_consultoria_marketplaces_configuracion.sql).
   Abrir la plantilla de fábrica y publicar **Conexiones de canales de venta**
   y **Artículos por canal de venta**. Los borradores anteriores conservan sus
   elementos. La configuración requiere permiso de edición e inserción.
2. Dar de alta una conexión por cuenta o ubicación con su empresa, almacén
   físico estándar activo y tarifa activa. Seleccionar los artículos y marcar
   la conexión activa con **S**. Una cuenta nueva debe tener su propio ID.
3. En el equipo que pueda leer MariaDB, instalar Python 3 y PyMySQL. Preparar
   un archivo privado de opciones MariaDB con sección `[client]` y los campos
   `host`, `port`, `database`, `user` y `password`. El usuario necesita leer
   catálogo y configuración, escribir las lecturas y el selector de fotos y ejecutar el procedimiento
   de encolado (SQL SECURITY INVOKER requiere también acceso a la cola).
4. Desde el repositorio de ViraCash, ejecutar
   `python src/marketplaces/productor_catalogo.py --conexion tienda.ini`.
   Para mantenerlo en marcha, añadir `--intervalo 60`. Cada ciclo comprueba
   las selecciones activas. La primera lectura encola ficha, galería y stock
   por SKU. Las siguientes encolan los grupos que hayan cambiado. El próximo
   ciclo puede recuperar una selección fallida sin repetir las ya confirmadas.

La comparación de la ficha incluye las filas del artículo, SKU, códigos de
barras, características y precios de la tarifa vigentes en la fecha del
servidor. La galería se compara por sus metadatos de ViraCash. El stock usa
la cantidad registrada en el almacén, redondeada hacia abajo y con mínimo
cero, siguiendo el criterio de PrestaShop para unidades enteras. Un SKU
inactivo tiene cantidad cero y retirar un SKU de un artículo ya leído genera
un trabajo de stock. La lectura y el encolado se confirman juntos. Quitar
una selección detiene su consulta en los ciclos siguientes. La retirada
comercial de un producto publicado corresponde al conector del canal.

El listado permite filtrar por conexión, operación y estado. Muestra la clave
del artículo, SKU o pedido, el motivo de la incidencia y el próximo intento en
UTC. Durante una reclamación, las columnas de versión permiten ver si ha
llegado un cambio posterior al que se está enviando. La vista es de lectura.

### Editar y transmitir el contenido de un artículo

En **Artículos por canal de venta**, abrir la ficha de una selección guardada.
En **Descripciones y traducciones**, activar la edición y añadir una fila por idioma
con su título comercial y descripción ampliada. Guardar la ficha.
En **Fotos para enviar**, el productor incorpora las fotos del artículo desmarcadas.
Elegir las que se publican marcando **S**, ajustar el orden y guardar. La selección
y los textos pertenecen a la combinación de artículo y conexión.

Instalar `requests` y `PyMySQL` en el entorno Python que ejecuta los dos procesos.
Crear un archivo privado `perfiles.ini`. El número de sección corresponde al ID de
la conexión. Usar un cliente de venta y una serie con contador de pedidos (tipo
`PE`) ya configurados en la empresa. Si hay portes, configurar el SKU del servicio
de transporte. El consumidor necesita permiso de lectura del catálogo, escritura en
la bandeja de entrada, cursor, cola y tablas de pedidos, y acceso a los procedimientos
de cola y numeración y sus tablas según los permisos de MariaDB.

```ini
[1]
canal=webservice
url=https://pasarela.example/tienda
token_env=VIRACASH_TOKEN_TIENDA
cliente=CLIENTE_CANAL
serie=WEB
moneda=EUR
sku_portes=TRANSPORTE
```

La URL corresponde a un servidor que implemente el protocolo de abajo. El valor
de `canal` debe coincidir con la ficha de conexión. Para enviar los PNG guardados
por ViraCash, añadir `fotos_real` con la ruta absoluta a la carpeta de copias
reales de fotos del perfil. El trabajador leerá `<nombre de galería>.png` y
enviará `mime` y `contenido_base64` para cada foto marcada. Si se omite la carpeta,
indicar la URL HTTPS pública de cada imagen marcada en el grid.

Ejecutar el consumidor desde la raíz de ViraCash, además del productor.

```shell
python src/marketplaces/intercambio.py --conexion tienda.ini --perfiles perfiles.ini --intervalo 60
```

Sin `--intervalo` se ejecuta un ciclo, que consulta una página de pedidos por
conexión y procesa hasta cien trabajos pendientes de cada conexión.

| Petición a la pasarela | Contenido |
| --- | --- |
| `PUT /articulos/{codigo}` | Ficha con familia, características, textos por idioma y variantes con opciones y precio final de tarifa. |
| `PUT /fotos/{codigo}` | Galería seleccionada completa y ordenada. Una lista vacía comunica una selección vacía. |
| `PUT /stock/{sku}` | Cantidad entera del almacén de la conexión, incluido el cero. |
| `GET /pedidos?cursor=...` | Devuelve `{"siguiente":"...","pedidos":[...]}`. La primera consulta lleva cursor vacío. La pasarela devuelve el cursor que debe usarse en la próxima lectura. |

Cada PUT recibe `{"version":1,"datos":{...}}` con cabecera `Idempotency-Key`.
La pasarela debe conservar la última versión por operación y clave, aceptar
repeticiones y responder con un 2xx y `{"aceptado":true}` tras aplicar el cambio.
Si aún falta crear el producto o el SKU, puede devolver 503 para reintentar.
Un pedido mínimo tiene este formato. Los importes de cada línea son sus totales
después de descuentos. La suma de bases y totales, incluidos los portes, debe coincidir.

```json
{"id":"EXT-101","moneda":"EUR","fecha":"2026-12-10","cliente":{"nombre":"Cliente de prueba"},
 "base":"2.00","total":"2.10","lineas":[{"sku":"LECHE-ENT","descripcion":"Leche entera",
 "cantidad":"2","base":"2.00","total":"2.10"}]}
```

Se admiten `email`, `direccion`, `poblacion` y `cp` en el cliente, una dirección
alternativa `envio` con `nombre` y los mismos datos de dirección, y un objeto
`portes` con `base` y `total`. El identificador remoto es único por conexión.
La bandeja conserva el contenido recibido y la serie y número del documento creado.

En la prueba de escritorio se guardaron dos traducciones y se eligió la foto frontal
entre dos fotos. El receptor local confirmó la selección tanto por URL como con un
PNG de prueba cuyo contenido se comparó byte a byte. El pedido repetido de dos
unidades dio lugar a un solo documento, con base de 2,00 €, IVA de 0,10 € y total
de 2,10 €. La prueba automatizada adicional utiliza un polo de la demo con cuatro
variantes y nueve características.
[Prueba reproducible sobre una copia de la demo](../../ViraCash_web/tests/marketplaces/probar_intercambio_demo.py)
· [Capturas y resultado del intercambio](../../ViraCash_web/tests/marketplaces/evidencias).

### Configurar Shopify, Amazon y AliExpress

#### Configuración desde ViraCash

En la base que vaya a utilizar esta consultoría, aplicar el
[SQL de configuración](../../ViraCash_web/DESARROLLOS%20EN%20CURSO/20261210_consultoria_marketplaces_configuracion.sql)
después de los SQL de cola, monitor, catálogo e intercambio. Desde el diseñador
abrir la plantilla actualizada de canales y publicar sus pantallas en el
proyecto. En instalaciones que ya tengan una copia personalizada, incorporar
los elementos nuevos y los campos de la ficha de conexiones a esa copia.

1. En **Conexiones de canales de venta**, crear una conexión por cuenta.
   Introducir el canal en minúsculas (`shopify`, `amazon` o `aliexpress`),
   empresa, almacén, tarifa, idioma principal, moneda, cliente de pedidos,
   serie con contador PE, fecha inicial ISO con zona horaria y SKU para los
   portes. Usar otra conexión al cambiar de cuenta para mantener su propio
   cursor, catálogo y referencias de pedidos.
2. Abrir **Configurar Shopify**, **Configurar Amazon** o **Configurar AliExpress**
   y elegir la conexión. Shopify solicita el prefijo de tienda y los GID de
   ubicación y publicación; la publicación es opcional. Amazon solicita vendedor,
   mercado, región, tipo de producto predeterminado y, si se renueva el token con
   LWA, el identificador de aplicación. AliExpress solicita la app key y las
   condiciones de envío. En **Artículos por canal de venta → Datos de publicación
   y paquete** se pueden guardar el ID de un producto AliExpress existente, peso
   en kg y medidas en cm. Para Amazon se admiten atributos de categoría en JSON.
3. En **Catálogo de destinos del canal**, registrar los códigos del vendedor y
   nombres reconocibles para esa conexión. En **Equivalencias de categorías**,
   seleccionar la familia ViraCash y el destino por cuenta y nombre. El código
   de destino es el GID de taxonomía en Shopify, el `productType` en Amazon o
   el ID numérico de categoría en AliExpress. En **Equivalencias de
   características** seleccionar la propiedad local y su destino. Shopify usa
   ese nombre en el metacampo de características, Amazon el nombre del atributo
   y AliExpress el ID de atributo. Asignar un destino por familia o propiedad en
   cada conexión. El productor detecta los cambios para el siguiente envío.
4. En **Equivalencias de IVA**, seleccionar la conexión, el SKU y el tipo local e
   introducir el porcentaje del canal. Incluir el SKU de transporte si se cobran
   portes. Al importar, se conserva el total del vendedor y se comprueba el
   porcentaje antes de asignar el tipo local. Para AliExpress la equivalencia
   permite separar base e impuesto a partir del importe bruto.
5. En **Cola de canales de venta**, seleccionar la fila en **ERROR**, comprobar
   el motivo y corregir el dato. **Reintentar trabajo** devuelve esa fila a
   **PENDIENTE**. El trabajador la procesa en su ciclo siguiente. El operador
   necesita el permiso **Modificar** de la página de la cola. Un pedido ya
   importado conserva su documento. Cuando un pedido nativo nuevo necesita
   recalcularse, la bandeja permite repetir la conversión con el original del canal.

El trabajador utiliza los datos de las pantallas al ejecutar
`python src/marketplaces/intercambio.py --conexion tienda.ini --intervalo 60`.
Para la conexión 27, por ejemplo, el servicio lee el token de
`VIRACASH_CANAL_27_TOKEN`. En AliExpress lee también
`VIRACASH_CANAL_27_SECRET`. En Amazon con renovación LWA lee
`VIRACASH_CANAL_27_CLIENT_SECRET` y `VIRACASH_CANAL_27_REFRESH_TOKEN`.
Los secretos se configuran en el equipo del trabajador. Para AliExpress, el
registro de altas se guarda junto al INI de conexión, con el ID de cuenta en
el nombre. En Windows es necesario instalar `tzdata`.

La prueba del escritorio modificó la categoría y el IVA en ViraCash y reintentó
un envío rechazado y un pedido en error contra los simuladores. Se verificaron
los trabajos y los documentos en MariaDB.
[Resultado](../../ViraCash_web/tests/marketplaces/evidencias/resultado-configuracion-escritorio.json)
· [Prueba reproducible](../../ViraCash_web/tests/marketplaces/probar_configuracion.py).

#### Perfiles privados existentes

Con `--perfiles perfiles.ini` se procesan solo las secciones de ese archivo.
Se conservan los endpoints, las referencias a credenciales y los mapas privados
ya configurados. Los ajustes comerciales guardados en las pantallas tienen
prioridad sobre los valores coincidentes del perfil.

En cada sección de `perfiles.ini`, conservar los ajustes de empresa en la ficha
de conexión y los de cliente, serie, moneda y SKU de portes del perfil. Añadir
`adaptador`, `url`, `idioma` y `pedidos_desde` (fecha ISO con zona horaria,
por ejemplo `2026-12-01T00:00:00+00:00`). La primera recepción empieza en esa
fecha. El trabajador guarda un cursor por conexión, pagina por fecha de
actualización y deja tres minutos de margen antes de leer cambios recientes.
Los tres adaptadores usan URLs HTTPS de imágenes accesibles al vendedor.
Dejar `fotos_real` vacío y rellenar la URL de cada foto marcada en el grid.
El consumidor de los adaptadores requiere Python 3.11 o posterior.

| Ajuste | Shopify | Amazon | AliExpress |
|---|---|---|---|
| `adaptador` | `shopify` | `amazon` | `aliexpress` |
| `url` de ejemplo | `https://TIENDA.myshopify.com/admin/api/2026-04/graphql.json` | `https://sellingpartnerapi-eu.amazon.com` | `https://eco.taobao.com/router/rest` |
| Acceso | `token_env`, nombre de la variable que contiene el token Admin | `token_env` con un token LWA vigente, o bien `client_id`, `client_secret_env` y `refresh_token_env` | `app_key`, `secret_env` y `token_env` con la sesión TOP autorizada |
| Cuenta | `ubicacion` con el GID de Location y `publicacion` opcional con el GID de Publication | `vendedor` y `mercado` con los identificadores SP-API | `registro` con una ruta de SQLite privada, persistente y exclusiva de esa cuenta |
| `mapa` | Archivo JSON opcional que asocia los idiomas de ViraCash con los idiomas habilitados en Shopify | Archivo JSON con los requisitos de categoría, características y variantes de cada artículo | Archivo JSON con categoría, logística, opciones, IVA por SKU e identificadores de productos vinculados |

**Shopify.** El adaptador crea o actualiza el producto gestionado con un
`handle` estable derivado del código de ViraCash. Actualiza el conjunto completo
de variantes y la galería. Envía las características en el metacampo JSON
`viracash.caracteristicas`. La moneda y el criterio de impuestos de la tarifa
deben coincidir con la tienda. Para un idioma de tienda que use `en` y un texto
de ViraCash `en-GB`, el mapa admite `{"idiomas":{"en-GB":"en"}}`. Al indicar
`publicacion`, los artículos activos también se publican en ese canal.
Se reciben los pedidos pagados con importes en la moneda de la tienda.
[Productos](https://shopify.dev/docs/api/admin-graphql/2026-04/mutations/productSet)
· [Inventario](https://shopify.dev/docs/api/admin-graphql/2026-04/mutations/inventorySetQuantities)
· [Pedidos](https://shopify.dev/docs/api/admin-graphql/2026-04/queries/orders).

**Amazon.** Se crea un listing por SKU o se modifican atributos del existente.
Se publica el texto de `idioma` para el mercado configurado, la tarifa con
impuestos, la galería aplicable al SKU y stock gestionado por el vendedor
(`DEFAULT`). `ACCEPTED` confirma la recepción de la solicitud por Amazon.
La publicación definitiva depende de la validación posterior del marketplace.
El mapa admite atributos de categoría ya expresados en formato SP-API en
`atributos`, valores específicos en `por_sku` y equivalencias sencillas en
`campos`. Las familias de variaciones y los identificadores comerciales que
requiera el tipo de producto deben figurar en esos atributos. Ejemplo parcial:

```json
{"articulos":{"CAMI-POLO":{"tipo":"SHIRT","campos":{"CO":"color"},
 "atributos":{"brand":[{"value":"Marca del vendedor","marketplace_id":"A1RKKUPIHCS9HS"}]},
 "por_sku":{}}}}
```

Los pedidos usan la API de 2026 con desglose de artículos, descuentos, impuestos
y transporte. Si la suma difiere del total comunicado o aparece un concepto sin
equivalencia, el pedido queda en incidencia.
[Listings](https://developer-docs.amazon.com/sp-api/docs/manage-product-listings-guide)
· [Modelo de pedidos v2026-01-01](https://github.com/amzn/selling-partner-api-models/blob/main/models/orders-api-model/orders_2026-01-01.json).

**AliExpress.** El perfil utiliza las operaciones Overseas Solution del protocolo
TOP 2.0 y requiere autorización para ellas. En Windows, instalar también
`tzdata` para interpretar la zona horaria del filtro de pedidos. El mapa
siguiente ilustra la estructura. Los identificadores y tipos impositivos de
ejemplo deben sustituirse por los que correspondan a la cuenta y a la venta.

```json
{"articulos":{"CAMI-POLO":{"campos":{"aliexpress_category_id":2000001,
 "language":"es","weight":"0.3","package_length":20,"package_width":12,"package_height":5,
 "freight_template_id":1234,"shipping_lead_time":3,"service_policy_id":0,
 "inventory_deduction_strategy":"payment_success_deduct"},
 "opciones":{"CO":{"nombre":"Color","valores":{"AZUL":{"sku_attribute_name_id":14,
 "sku_attribute_value_id":173}}}}}},
 "iva_por_sku":{"CAMI-POLO/AZUL/L":5,"TRANSPORTE":5}}
```

Para un producto ya publicado, indicar su `id` bajo el código de artículo.
En un alta, se guardan la reserva y el ID devuelto en el registro local. Si se
pierde la confirmación, `ALIEXPRESS_ALTA_POR_CONCILIAR` evita un segundo alta.
Localizar el producto en la cuenta, incorporar el ID al mapa y reintentar el
trabajo. Conservar este registro entre ejecuciones y usar un único equipo por
cuenta. El canal requiere entre una y seis fotos para el alta. El desglose de
la consulta de pedidos usa importes brutos: el perfil debe proporcionar el IVA
aplicable a cada SKU y a los portes cobrados. Esta modalidad sirve para cuentas
donde ese tipo es estable por SKU. Las anulaciones, reembolsos y cambios de IVA
por destino quedan fuera de esta importación.
[Alta y edición](https://jaq-doc.alibaba.com/docs/api.htm?apiId=39634)
· [Inventario](https://jaq-doc.alibaba.com/docs/api.htm?apiId=45135)
· [Pedidos](https://jaq-doc.alibaba.com/docs/api.htm?apiId=42270).

**Prueba reproducible.** Desde la carpeta que contiene ambos repositorios, con
las tablas de canales instaladas en una copia de la demo, ejecutar el comando
siguiente. Crea tres conexiones de prueba y usa el artículo `CAMI-POLO`, la
empresa `012` y un contador PE de prueba previamente configurado. Comprueba el
contenido de las peticiones, las respuestas paginadas, el reintento de un 429,
la protección del alta incierta y las cabeceras, líneas e importes en MariaDB.

```shell
python ViraCash_web/tests/marketplaces/probar_adaptadores.py --copia-demo cliente-demo.ini --serie MKTQA
```

### Alcance funcional previsto

La funcionalidad **Canales de venta** agrupará las conexiones, la selección de
artículos y almacenes, el monitor de cola y la importación de pedidos. Cada
conexión corresponde a una empresa de ViraCash y a una cuenta, tienda o mercado
externo. Tendrá su propia tarifa, moneda, almacenes, permisos y referencia a
las credenciales. Podrá probarse y activarse de forma independiente.

| Flujo | Datos y reglas |
| --- | --- |
| ViraCash → ficha de artículo | Código, SKU, EAN/GTIN, nombre, descripción, marca, categoría, características, opciones y variantes. Incluir el precio de cada SKU para la tarifa y moneda de la conexión, con su tratamiento de impuestos y, cuando proceda, las ofertas vigentes. Validar atributos obligatorios antes de publicar. |
| ViraCash → fotos | Imagen principal y galería en orden, con asociación a variantes cuando el canal la permita. Conservar la correspondencia con los medios remotos para que repetir un envío no duplique fotos. |
| ViraCash → stock | Cantidad disponible por SKU y ubicación asociada. Calcular con los almacenes configurados, descontando las reservas que correspondan. Una venta del TPV o un pedido importado puede cambiar el stock que se comunica a los demás canales. |
| Canal → pedidos de venta | Identificador y referencia externos, fechas, estado, cliente y direcciones autorizados, SKU, unidades, precios, descuentos, impuestos, portes y moneda. Conservar los importes del pedido. Si falta una correspondencia de SKU o un dato obligatorio, registrarlo como incidencia antes de generar el documento. |

### Añadir un canal

Una pasarela que hable el protocolo HTTP anterior solo necesita un perfil por
cuenta. Para llamar a una API distinta desde el propio consumidor, instalar un
paquete Python que registre su clase en el grupo de puntos de entrada
`viracash.marketplaces`. Por ejemplo, en el `pyproject.toml` del paquete:

```toml
[project.entry-points."viracash.marketplaces"]
mi_canal = "mi_paquete.canal:Adaptador"
```

Configurar `adaptador=mi_canal` en la sección de la cuenta. El constructor
recibe el perfil. La clase implementa dos métodos:

- `enviar(operacion, clave, datos, identificador, version)` publica ARTICULO,
  FOTOS o STOCK y retorna al obtener confirmación. Debe aplicar la clave de
  idempotencia y proteger el orden de las versiones.
- `recibir(desde)` devuelve un diccionario con `pedidos` y `siguiente` según
  el contrato anterior. Los fallos de red de Requests se reintentan; las respuestas
  HTTP 408, 429 y 5xx generan reintento de envío. Un fallo de validación puede
  señalarse con `ValueError("CODIGO_DE_INCIDENCIA")`.

1. Registrar el adaptador y configurar su código de canal, versión de API,
   cuenta, reglas de almacén y referencias de credenciales.
2. Declarar por configuración las equivalencias de categorías, características,
   precios, ubicaciones y estados. Implementar en el adaptador la autenticación
   o traducción que sea propia de la API. El adaptador solo conoce el webservice
   y los datos del contrato común.
3. Pasar las mismas pruebas de publicación, actualización, reintento e
   importación que los demás adaptadores. La cola, el monitor, las reglas de
   stock y la creación del pedido se reutilizan para todos los canales.

### Cola y recepción

El [SQL opcional](../../ViraCash_web/DESARROLLOS%20EN%20CURSO/20261210_consultoria_marketplaces_cola.sql)
implementa el encolado, la reclamación temporal, el cierre y el reintento
manual de trabajos en error. Usa los prefijos de objetos de usuario
`fzu_` y `PRU_` para que su instalación quede fuera de la huella esencial.
La clave es
conexión, operación y artículo, SKU o pedido. Las nuevas versiones de una
salida se conservan aunque ya haya un envío en curso. Los avisos repetidos de
un pedido conservan su estado. Los errores transitorios se reintentan hasta el
límite de la fila. La reclamación caducada puede recuperarse y el trabajador
anterior pierde la capacidad de confirmar.

El consumidor debe reclamar y concluir en autocommit. El trabajo remoto se
hace entre ambas llamadas. Los plazos de red deben caber dentro de la
reclamación. La confirmación del proveedor puede perderse tras aplicar una
petición. Para recuperar ese caso, construir una clave idempotente por
conexión, operación, entidad y versión, y resolver el ID remoto antes de
reintentar un alta cuando el proveedor carezca de idempotencia. Fotos y stock
esperan a que exista la correspondencia remota del producto y del SKU.
Si el canal admite escrituras condicionadas, usarlas para proteger el stock
frente a peticiones desordenadas. En los demás casos, reconciliar la cantidad
vigente tras un timeout o una reclamación caducada y de forma periódica.

La recepción periódica recorrerá todas las páginas desde un cursor por
conexión, con solape temporal y deduplicación. Podrá añadir avisos de webhooks
o notificaciones cuando el canal los proporcione. El cursor se confirma junto
con el encolado de la página. La creación del documento de venta debe
confirmar en su misma transacción una clave única por conexión e ID remoto.
Así se puede recuperar un pedido incluso si la aplicación se cierra entre
grabar el documento y finalizar la fila. La importación de PrestaShop sirve de
referencia para las escrituras, pero su cursor por ID numérico y su modelo
`TOrder` requieren una adaptación para el contrato multicanal.

### Criterios de aceptación

1. Una ficha con dos variantes, características obligatorias, precios distintos
   y varias fotos se publica y se puede reenviar sin duplicar productos ni
   imágenes. Un SKU sin correspondencia queda identificado en el monitor.
2. Cambiar stock desde el TPV mientras se está enviando el estado anterior
   acaba reflejando la última cantidad en el canal. Un límite de API programa
   el siguiente intento. Un permiso insuficiente deja un motivo visible.
3. El mismo pedido recibido por notificación, consulta periódica y reintento
   genera un único pedido de venta con sus importes, impuestos y portes.
   Dos cuentas con el mismo identificador remoto generan pedidos distintos.
4. Añadir un canal de prueba requiere solo su registro, sus equivalencias y
   el adaptador de la API. Con el mismo monitor se consulta el estado de cada
   operación y se relanzan las incidencias corregidas.

## Promociones programables del TPV

1. Crea un elemento de tipo **Funcionalidad** en **Proyecto → Datos y publicación…**. Deja vacíos el origen y el mantenimiento asociado.
2. Abre **Proyecto → Promociones → Programar promoción del TPV…**. El diseñador crea y vincula la unidad Pascal `PromocionTPV`.
3. Cambia el código de ejemplo y usa **Proyecto → Publicar elemento…**. El TPV ejecuta la regla automáticamente al abrir el cobro, con los artículos que quedan en el ticket en ese momento.

Para llevar cuatro unidades de una selección y pagar tres, indica los códigos de artículo y bonifica al 100 % la unidad más barata de cada grupo de cuatro.

```pascal
begin
  Promocion.Grupos(4, 1, 100, 'ART1,ART2,ART3', False);
end.
```

Para descontar el 70 % a la unidad más cara de cada pareja, usa `Promocion.Grupos(2, 1, 70, '', True)` o `Promocion.Parejas(70, '', True)`. Una selección vacía incluye todos los artículos elegibles. Los grupos se forman por precio descendente. Las unidades sobrantes de un grupo incompleto siguen a su precio. Con `False` se bonifican las unidades más baratas del grupo.

El script también puede recorrer las líneas de `1` a `Promocion.NumeroLineas` y leer `Articulo(i)`, `Cantidad(i)` y `Precio(i)`. El precio es unitario, con IVA y con los descuentos que ya tenga la línea. Para reglas propias usa `Descontar(i, unidades, porcentaje)`. La regla puede consultar también `Empresa`, `Almacen` y `Fecha`. Si coinciden varias promociones publicadas, el TPV aplica la que más reduce el total.



### Tres unidades de A dan derecho a una unidad de B

En **Proyecto → Promociones → Asignar artículos a la promoción…**, usa **Cargar artículos…**
para preparar la selección. Los filtros de familia, proveedor y temporada
se aplican al cargar. La selección guardada contiene códigos de artículo.
Para la modalidad inmediata asigna los artículos de **A** y **B**. Para
emitir vales basta con asignar los de **A** y marcar **Emitir un vale para
una compra posterior**. Sustituye `A` y `B` por los códigos reales.

```pascal
var
  i, compras, regalos, unidades: Integer;
begin
  compras := 0;
  for i := 1 to Promocion.NumeroLineas do
    if Promocion.EsElegible(i) and (Promocion.Familia(i) = 'A') then
      compras := compras + Trunc(Promocion.Cantidad(i));

  regalos := compras div 3;
  if regalos > 0 then
    if Promocion.EsVale then
      Promocion.EmitirVales('B', regalos)
    else
      for i := 1 to Promocion.NumeroLineas do
        if (regalos > 0) and Promocion.EsElegible(i) and
           (Promocion.Familia(i) = 'B') then
        begin
          unidades := Trunc(Promocion.Cantidad(i));
          if unidades > regalos then
            unidades := regalos;
          if unidades > 0 then
          begin
            Promocion.Descontar(i, unidades, 100);
            regalos := regalos - unidades;
          end;
        end;
end.
```

El descuento inmediato bonifica las primeras unidades elegibles de B en
el orden del ticket, sea cual sea su precio. En la modalidad de vale se
genera un código por cada grupo de tres unidades de A al confirmar la
venta. Para canjearlo, añade al ticket el artículo de B y usa **Vale
promocional…** en el cobro antes de introducir un pago. Si hay varios
artículos válidos, el TPV bonifica una unidad del de mayor precio. El
registro del vale conserva la restricción y las referencias de emisión y
canje. Para limitar un vale a códigos concretos, sustituye la llamada por
`Promocion.EmitirValesArticulos('B01,B05', regalos)`.

### Devoluciones y cambios de una promoción

Al devolver por ticket, el cálculo ordinario parte del importe neto
guardado en la línea. En un 4×3, devolver la unidad gratis de una línea
independiente da un abono de 0 €. Devolver una unidad cobrada a 25 € da
un abono de 25 €. Si las cuatro unidades de 10 € estaban agrupadas en
una línea, el total de 30 € da un precio neto de 7,50 € por unidad para
la devolución ordinaria.

Queda pendiente la regla de devolución y cambio por promoción. Para
programarla hace falta identificar el descuento que se aplicó en la venta
original y decidir con los datos del ticket y las devoluciones anteriores.
Los vales guardan el ticket de emisión y, una vez canjeados, el ticket de
canje. Una devolución ordinaria conserva el estado del vale.
