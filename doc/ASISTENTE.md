# Piloto de escritorio de ViraCash

## Aprender a usar ViraCash

En **Ayuda → Modo tutorial de la IA** se abre el chat con la guía
activada. Si el chat ya está abierto, elige el nivel en **Tutorial**.

- **Paso a paso** explica qué hacer, con **Anterior** y **Siguiente**.
- **Consejos** ofrece una pista breve al cambiar de pantalla.
- **Desactivado** cierra la guía. El chat sigue disponible.

Pulsa la **chincheta** junto al altavoz para mantener el chat sobre las
demás ventanas. Se pone amarilla cuando está fijado. Vuelve a pulsarla
para soltarlo. Funciona incluso con el tutorial desactivado.

En el menú principal, elige una tarea en el desplegable para ver su ruta.
Cuando aparezca **Abrir ficha**, podrás abrirla en tu ventana de ViraCash.
Si tienes permiso para insertar y el botón está habilitado, **+ Nuevo**
inicia el alta. También puedes escribir «Abre la ficha de proveedores y
dale al +». Completa y guarda el registro o cancela el alta. Si hay una
edición pendiente, termínala antes de iniciar otra.

### Consultar un pedido y comprobar existencias

- Escribe «Dime del último pedido de Fluchos qué pares se pidieron» o
  `/ultimo-pedido Fluchos`. Verás fecha, estado, cantidades originales,
  variantes y un Excel. Pulsa el enlace `PC/empresa/serie/número` para
  consultar el pedido en tu ventana. Si hay varios proveedores con ese
  nombre, responde con el código que corresponda.
- En **Ctrl+E**, selecciona una fila con talla y pregunta «¿Cuántos
  zapatos de esta talla hay de estilo esport?». También puedes escribir
  «¿Cuántos zapatos sport hay de la talla 42?» y después «¿Y de la 39?».
  El chat cuenta pares y referencias distintas en la empresa activa,
  dentro de los almacenes permitidos. Busca el estilo en las familias
  de zapatos, incluidas las abreviadas como «ZAP.». Para «esport» busca
  «SPORT». Suma el stock físico por variante activa y cuenta únicamente
  saldos positivos. No descuenta reservas. Si falta la talla, escríbela.

### Probar la guía de parámetros sin cambiar nada

1. Abre **Otros → Parámetros del entorno** y busca «stock».
2. Pulsa el nombre de la opción que oculta las líneas a cero.
   Verás qué efecto tiene en la consulta. Pulsa **Ver ejemplo** y
   **¿A quién afecta?** para entender la prioridad de los ajustes.
3. En los parámetros de caja, compara buscar solo artículos con stock,
   mostrar un aviso y permitir vender solo con existencias. Son tres
   opciones distintas. También puedes escribir «dame un ejemplo».
4. Para salir de la prueba, cierra la pantalla sin modificar valores.

Antes de guardar un cambio real revisa **Guardar cambios solo para**.
Si una persona tiene un valor propio, prevalece sobre el de su grupo.
Después se aplica el de Todos y finalmente el inicial. Algunos ajustes
son de toda la instalación. Una opción de solo lectura no se puede editar
en el ámbito actual.

La explicación local utiliza el identificador de la fila seleccionada.
No lee el contenido de la casilla ni hace una consulta a Internet al
cambiar de fila. Si escribes una pregunta al proveedor de IA, puede
recibir la explicación del catálogo como contexto. Nunca pegues claves
en el chat. La selección de nivel se guarda por perfil en este equipo.

También puedes escribir `/tutorial`, `/tutorial consejos` o
`/tutorial off`. El asistente integrado debe estar habilitado.
La guía por sí sola no requiere una clave de un proveedor.

## Comparar inviernos o veranos

Prueba «Quiero comparar el otoño invierno 2026 con el otoño invierno 2025».
Con permisos para consultar costes y movimientos, verás las dos temporadas
hasta el mismo día y mes de cada año, sus ventas, compras y Margen2.
El Excel adjunto contiene los totales y la variación por proveedor. Una
celda vacía indica que falta una base de cálculo o una de las temporadas
de ese proveedor. Las unidades de entrada y salida se calculan con los
criterios del informe de movimientos. Su diferencia no prueba el stock físico.

Para consultar por separado el acumulado de una temporada hasta hoy,
usa `/margen2` seguido de su código. Esa cifra puede incluir ventas y
compras de años posteriores al de la temporada.

## Los más vendidos por familia y proveedor

Escribe «Dame los más vendidos de los últimos 3 meses por familia y proveedor».
Para la empresa activa, el asistente consulta los almacenes autorizados y
ordena los artículos por unidades netas en cada combinación. El Excel
incluye las hojas **Artículos** y **Combinaciones**. Ambas conservan los
códigos y nombres de familia y proveedor, incluso si falta una asignación.

Pulsa **Abrir listado en mi ViraCash** para revisar el mismo periodo y los
tres niveles en Movimientos de ventas por artículos y fechas. Si pides
«por proveedor y familia», el asistente invierte los dos primeros niveles.
Si no hay ventas netas, verás el aviso en el chat. A partir de 20.001 filas,
el archivo del chat se marca como parcial y puedes obtener el listado
completo desde tu ventana.

## Cuándo se pide autorización

Con la IA conectada, **Enviar** permite que el proveedor configurado reciba
la consulta y los datos necesarios para responder. El chat solo pide
**Autorizar envío** si detecta posibles datos personales, bancarios,
fiscales, de nóminas o claves en lo que va a enviar fuera del equipo.
El aviso indica el tipo de dato y el destino. **Cancelar** bloquea ese
envío. Si vuelves a incluir información sensible de un turno anterior,
el chat vuelve a comprobarla.

Por ejemplo, una consulta de stock, un margen, una foto del catálogo o un
Excel de referencias y precios pueden enviarse directamente. Un teléfono,
un NIF, un IBAN, una nómina o una contraseña pueden provocar un aviso.
La clave configurada para conectar con la API se usa para autenticar la
conexión. Evita pegar contraseñas y claves en el chat.

La revisión busca patrones en el texto y usa el reconocimiento local de
Windows para imágenes y PDF. Puede equivocarse u omitir datos, en especial
en fotos, escaneos y formatos antiguos. Si no reconoce datos sensibles,
el envío continúa incluso cuando no se ha podido leer la imagen. Revisa
los adjuntos antes de enviarlos y quita lo que no quieras compartir.

Las lecturas y los cambios internos se hacen con los permisos de la sesión.
Una orden de guardar o publicar puede surtir efecto en cuanto la envíes.
Para revisar usa primero una propuesta.

## Margen2 por temporada

«Dame el Margen2 por proveedor de la temporada actual» y `/margen2` usan la
temporada de **Parámetros → Valores por defecto → Temporada por defecto**.
Con `/margen2 todas` se incluyen todas las empresas autorizadas. Para elegir
otra temporada indica su nombre o su código, por ejemplo `/margen2 12`.
Puedes volver a la configurada escribiendo «temporada actual» en el mismo chat.
Si falta la temporada, el chat ofrece las opciones.
Recibirás el desglose por proveedor y un Excel local de hasta 50 proveedores.
Se usa Movimientos de ventas por artículos y fechas desde el inicio hasta hoy
con el filtro de temporada del artículo.

Margen1 mide el beneficio sobre el coste de lo vendido. Margen2 descuenta
todas las compras a las ventas del régimen fiscal del informe. Si compras por
1.000 € y vendes por 800 €, el resultado es −200 € y el Margen2 es −20 %.
El género sin vender sigue computando como gasto en esta comparación.

El [manual de la IA](MANUAL_IA.md) se incorpora a ViraCashIA.exe como
recurso. El cliente lo envía al modelo configurado con cada petición. Después de
cambiar el manual hay que volver a compilar el asistente.

## Pruebas desde el chat integrado

**Familias en la sesión de compra.** Adjunta un PDF y marca
**Asignar familias en la sesión de compra con IA**. Si el mensaje estaba
vacío, basta con pulsar **Enviar**. También puedes escribir
`/sesion-pdf familias` o «Crea una sesión de compra y asigna las familias».
Usa `/sesion-pdf ia familias` para repetir la lectura con el proveedor de
IA cuando el OCR no haya identificado bien el pedido.

Para clasificar, el chat envía al proveedor de IA el árbol activo, el
modelo, la descripción, el color y las fotos disponibles en el OCR.
La revisión de datos sensibles se hace por separado para el PDF y para
la clasificación.
Al confirmar la sesión, la IA rellena **Familia** en las líneas nuevas.
Los artículos reutilizados conservan su familia. Las dudas quedan en
blanco para resolverlas con **F3** en la línea.

Si hay familias o códigos pendientes, abre el enlace **SE**, completa las
líneas y pulsa **Crear**. Si están completas, ViraCash te ofrece crear el
pedido pendiente de recibir. Elige **No** para revisar la sesión más tarde.
El enlace **PC** confirma la creación del pedido. La recepción de la
mercancía se registra por separado. Con `/sesion-pdf` sin marcar la casilla
se guarda únicamente la sesión sin clasificar.

**Pedido de compra desde un PDF.** Adjunta un solo PDF de hasta 10 MB
y escribe `/pedido-pdf` o «Créame el pedido de compra de este PDF».
El lector ExtraerPedidoAlbionTesseract.exe se ejecuta en el equipo.
Si no puede verificar el pedido, el chat envía ese PDF a la IA configurada
con la revisión de datos sensibles. Si detectas tú el error, cancela antes de guardar, vuelve
a adjuntar el PDF y escribe `/pedido-pdf ia` para pedir una segunda
lectura aunque el OCR cuadre. Rechazar el envío detiene el proceso.
La segunda lectura
necesita razón social, referencia, tallas, costes unitarios en euros y
total de unidades impreso que cuadre con las líneas. Una transcripción
puede contener errores aunque coincida la suma. Revisa precios y tallas.

ViraCash comprueba la ficha del proveedor y busca la referencia en
pedidos y sesiones de la empresa. Si no encuentra proveedor, muestra
la propuesta de alta antes de guardar. Comprueba especialmente los
proveedores sin NIF y con nombres comerciales distintos. El alta se
mantiene aunque se cancele la creación final. La importación usa la
sesión de compra y el diálogo habitual de creación de artículos y
pedido. El enlace SE abre la sesión y PC identifica el pedido creado.
Si solo queda SE, corrige la sesión abierta antes de volver a intentarlo.
Sin imágenes del OCR conserva el PDF original fuera del programa.

**Cambio de precios.** Pide «Prepara un descuento del 20 % del proveedor
000 para Primavera/Verano 2026, solo con stock y terminación 0,95».
Revisa el resumen en la ventana principal. La orden guarda las
líneas con su precio final en una sesión pendiente de activar. Prueba
estas órdenes con los códigos y las fechas de tu instalación.

- `/tarifas 20 stock 95 | 000 | Primavera/Verano 2026`
- `/especiales 20 stock 95 | 000 | Primavera/Verano 2026 | 2027-01`

El primer filtro toma el proveedor principal. El segundo toma la
temporada exacta. Cada filtro que dejes vacío se omite. Usa `stock`
para existencias positivas en el conjunto de almacenes o `todos`
para incluir también artículos sin existencias. Con `95` se ajusta
al euro más próximo y se restan cinco céntimos. Con `libre` se respeta
el cálculo a céntimos. El porcentaje real puede cambiar por el ajuste.
No se incluyen aumentos de precio ni descuentos sin efecto.

**Cobros del TPV por forma de pago**

Prueba «Me dices los totales de ventas de los últimos tres meses en efectivo
y tarjeta» o `/pagos-tpv 2026-12`. El chat calcula los cobros netos de ventas
y devoluciones de la caja activa. Indica empresa, almacén, caja, fechas
y cada forma de pago. Descuenta el cambio entregado. Si puedes exportar,
adjunta un Excel con los totales y el desglose diario de hasta 25.000 filas.
Si se supera ese límite, incluye solo los totales y te avisa.

Con permiso de impresión puedes abrir el histórico de pagos en tu ventana
desde la respuesta. El histórico incluye todas las operaciones de caja.
Para comparar varias tiendas, indica cuáles y el periodo. La consulta SQL
de lectura admite agrupaciones por empresa, almacén, caja y fecha.

    /sql actual SELECT substr(fecha,1,7) AS mes, forma, nombre, ROUND(SUM(neto),2) AS cobrado FROM pagos_tpv GROUP BY mes, forma, nombre ORDER BY mes DESC, forma

**Ventas de hoy.** Escribe `/ventas-hoy 2` o «Quiero ver las ventas
de hoy del almacén 2». Elige **Buscar / Modificar** o **Preparar listado**.

**Entregas de venta mayor.** En la segunda instancia usa `/ver-entregas todos`
para consultar el lote o `/servir todos` para crear los albaranes.
También puedes pedir `/servir PE/012/A1/000003 articulo=101 1` para servir
una unidad concreta. Puedes sustituir articulo por sku o linea. La parte
sin stock queda pendiente. Comprueba las referencias AV devueltas.

**Agenda y campos adicionales.** En la segunda instancia, con permiso
de Consultoría, prueba `/agenda-proveedores` o
`/pestaña-nueva articulos una Origen|País de origen`. Después,
vuelve a abrir la ficha para ver la pestaña. Admite de uno a ocho
campos de texto y una o varias filas por ficha.

**Leer las respuestas.** El altavoz lee la última respuesta y las
siguientes en español. Pulsa de nuevo para detenerlo. Se silencia
al ocultar el chat, comenzar un nuevo chat o dictar.

## Dictar una pregunta

Pulsa el micrófono que hay junto a **Adjuntar**. Habla en español y
pulsa el cuadrado para terminar. El texto queda en el borrador. Revisa
nombres, importes, teléfonos y códigos, y pulsa **Enviar** cuando quieras.
Si apartas el foco del chat, lo ocultas o lo cierras, se corta la escucha.
La captura se limita a 45 segundos por pulsación más el cierre del dictado.

El reconocimiento de voz en español de Windows trabaja en el equipo.
ViraCash no guarda grabaciones ni envía el audio al proveedor de IA.
Se necesitan el idioma de voz instalado, un micrófono predeterminado
y permiso de Windows para que lo usen aplicaciones de escritorio.

## Preparar un listado

Después de abrir los albaranes del proveedor, escribe «Prepárame un
listado con estos filtros». La IA recomienda el listado de documentos
de proveedor, marca el tipo albarán y lo deja abierto con tus fechas y
proveedor. Tú eliges vista preliminar, impresión o exportación.

| Comando | Resultado |
| --- | --- |
| `/listado documentos_proveedor 2026-06 tipo=ALB;proveedor=000` | Albaranes de compra de junio |
| `/listado ventas_proveedores 2026-01-01..2026-06-30` | Ventas agrupadas por proveedor |
| «Refresca mis permisos» o `/permisos` | Vuelve a leer los permisos de ViraCash, indica si han cambiado tus opciones y muestra los límites de la sesión y las fuentes de consulta disponibles sin enviar la pregunta a Internet. |
| «¿Cuántos artículos hay sin familia?» o `/sin-familia` | Cuenta todos los artículos, incluso inactivos y sin stock. Si hay coincidencias, abre Artículos con el filtro aplicado y verifica el total. Si no hay, deja tu ventana intacta. |
| `/recuento GEN BOLSOS` | Adjunta directamente el Excel de la familia y sus subfamilias en GEN, sin abrir la pantalla ni guardar un inventario. |
| «Quiero hacer un inventario de bolsos en el almacén GEN» | Abre la vista previa en Inventarios y adjunta el Excel si tienes permiso de exportación. |
| «Dame el Excel del recuento» | Vuelve a adjuntar la hoja del último recuento de este chat. |
| `/inventario-negativos GEN` | Abre Inventarios con la vista previa de los negativos de GEN. Confirmar crea el inventario con cantidad física cero. Sólo «Regularizar» cambia existencias. |
| `/listado balance_tallas 2026-06 almacen=GEN` | Existencias por tallas |
| `/listado comparativa 2026-06 comparar=2025-06` | Ventas de dos periodos |
| `/listado cobros 2026-06-30` | Efectos de cobro a una fecha |

También hay listados de ventas por artículo o familia, balance sin tallas,
pagos, libros de IVA y facturas expedidas. Consulta los filtros de cada
uno en el [manual del asistente](MANUAL_IA.md). Se respetan los permisos
del menú y las opciones de la sesión. No se generan archivos al prepararlos.

## Filtros en la ventana donde trabajas

Pide «Quiero ver los albaranes de compra de los últimos 6 meses del
proveedor Confecciones Norte». La IA abre **Compras → Albaranes** en
tu ventana y sustituye la búsqueda y el filtro de la lista. Si el
mantenimiento ya está activo, filtra directamente. También entiende
«los albaranes de enero de este año del proveedor Confecciones Norte».

Si dices «los albaranes de los últimos 6 meses a Confecciones Norte»,
basta responder «como proveedor» cuando pregunte si son compras o ventas.
El periodo empieza el mismo día de seis meses atrás, o el último de ese
mes si el día no existe, e incluye todo el día de hoy. Se usa la fecha
del albarán. Si hay varios proveedores con ese nombre, indica el código.
Termina las ediciones pendientes antes de cambiar de lista.

Si solo quieres una propuesta, pide «Propón un filtro para los albaranes
de enero del proveedor Confecciones Norte». En este caso puedes revisarlo
antes de pulsar **Aplicar filtro**.

| Entrada directa | Uso |
| --- | --- |
| `/albaranes 2026-01 Confecciones Norte` | Albaranes de enero de 2026 por nombre |
| `/albaranes 2026-06 000` | Albaranes de junio de 2026 por código |
| `/albaranes 2026-06-29..2026-12-29 000` | Abrir y filtrar por fechas, ambas incluidas |
| `/filtro` | Ver columnas compatibles del mantenimiento abierto en tu ventana |
| `/filtro Estado=ABIERTO` | Proponer un filtro para la ficha actual |
| `/filtro Descripción~botas;Precio>=50` | Combinar texto y precio si ambas columnas están visibles |

Puedes usar hasta ocho condiciones unidas por punto y coma. Todas deben
cumplirse. Se admiten `=`, `<>`, `!=`, `>`, `>=`, `<`, `<=` y `~` (contiene).
Usa fechas AAAA-MM-DD. Los códigos de texto conservan los ceros iniciales.

El botón **Restaurar filtro anterior** recupera el filtro y la búsqueda
anteriores mientras sigan vigentes la última propuesta, la sesión y la
misma ficha. Si modificas el filtro después, el chat respeta tu cambio.
El resultado se limita a registros ya accesibles en la lista. Siguen
vigentes la empresa, los permisos, la precarga y las restricciones de
almacén. No guarda documentos ni elimina filtros guardados del menú.

## Abrir documentos desde el chat

Pulsa `ART/DEPORTIVO004` para abrir la ficha del artículo en tu ventana.
Funciona también en las propuestas, las fotos y las líneas fuera del lote.
Puedes escribir `/ver ART/DEPORTIVO004`. Si el código lleva espacios o
barras, usa corchetes como en `/ver ART/[REF AZUL]`. El enlace usa el
código del artículo, aunque el texto muestre además la talla o el SKU.
El chat comprueba la referencia y tus permisos. Si hay una edición
pendiente, termínala antes de volver a pulsar el enlace.

Pulsa una referencia como `FC/1/A1/00009` en cualquier mensaje. También
puedes escribir `/ver FC/1/A1/00009`. La orden es local y abre la ficha
en la ventana de ViraCash desde la que iniciaste el chat. La IA no puede
activar el enlace por su cuenta. Una referencia enviada sola queda como
enlace seleccionable y no consume créditos.

El formato es `tipo/empresa/serie/número`. El número es el interno.
Usa los códigos de la empresa y la serie completos, incluidos los puntos
de la serie. Se aceptan ceros iniciales diferentes en números y empresas
numéricas si identifican un único documento. Se comprueba la empresa
activa, el almacén permitido y el permiso del menú. Si hay una edición
pendiente, termínala antes de volver a pulsar. Si la empresa es otra,
cambia a esa empresa por el procedimiento habitual y abre allí el chat.
Una referencia ambigua no abre el primer registro.

| Tipo | Destino |
| --- | --- |
| FC | Factura de venta, incluida la simplificada |
| FP | Factura de compra |
| PE / PC | Pedido de venta / de compra |
| AV / AB | Albarán de venta / de compra (también AC para compra) |
| PV | Presupuesto de venta |
| DC | Devolución de compra |
| SE | Sesión de compra |
| IN | Inventario con referencia única en el ámbito permitido |

## Comandos para trabajar en la segunda instancia

En **Ayuda → Ver asistente AI**, el botón **Comandos** incluye accesos
directos. Los comandos locales funcionan sin conectar un modelo. Los
siguientes ejemplos se ejecutan de uno en uno. Tras una apertura o cambio
revisa la ficha devuelta y los posibles avisos.

| Comando | Resultado |
| --- | --- |
| `/programa`, `/programa 2`, `/programa compras` | Menú permitido por página o por palabras |
| `/informes`, `/informes 2` | Informes y listados permitidos |
| `/ir Artículos`, `/ir Compras / Pedidos` | Abrir por nombre, ruta o id |
| `/acciones`, `/botones`, `/campos`, `/pestañas` | Identificadores y nombres que admite la ventana activa |
| `/buscar botas` | Aplicar el buscador general de la lista |
| `/filas 1`, `/filas 2 precio` | Leer filas de la rejilla principal o filtrar las columnas por título |
| `/primero`, `/siguiente`, `/anterior`, `/último` | Navegar en el mantenimiento |
| `/pestaña Ficha`, `/datos` | Abrir la pestaña y consultar los valores visibles compatibles |
| `/nuevo`, `/editar` | Iniciar el alta o la edición |
| `/poner Nombre=Botas altas` | Escribir en un editor por nombre exacto o id |
| `/hacer Buscar` | Pulsar un botón u opción por nombre exacto o id |
| `/guardar`, `/cancelar` | Solicitar guardado o cancelación de la edición |

Ante una coincidencia ambigua usa el id devuelto. Las listas de opciones
tienen 15 elementos por página. Las filas requieren permiso de Excel.
Cada página contiene hasta ocho registros y doce columnas visibles.
Los textos largos aparecen recortados. Las órdenes locales quedan en el
equipo. Al consultar al modelo pueden enviarse valores al proveedor.

`/comandos` descarga las herramientas MCP de la sesión con sus parámetros
en `Comandos.json`. Usa por ejemplo `/comandos ventas`. Las plantillas
requieren completar los argumentos. Para llamar a una herramienta escribe
`/api`, su nombre y un objeto JSON en una sola línea.

```text
/api explorar_programa {"zona":"menu","filtro":"inventario","pagina":"1"}
/api accion_programa {"accion":"abrir","destino":"Artículos","valor":""}
```

La API emplea el canal local autenticado de ViraCash. El catálogo describe
capacidades generales. Los permisos y el estado de la ficha se comprueban
en cada operación. La cobertura de controles
depende de la pantalla. Los diálogos especiales, caja en vivo, scripts,
credenciales y administración de permisos quedan fuera de estos comandos.
Para documentos, sesiones, promociones e informes con una herramienta
propia, utiliza primero esa herramienta.

## Primera prueba

1. Ejecuta el vcash.exe del piloto con un perfil de pruebas. Inicia sesión
   y pulsa **Ayuda → Ver asistente AI**, debajo de **Manual web**. También
   puedes abrir el chat desde el icono de ViraCash junto al reloj, que
   Windows puede guardar en el menú de iconos ocultos. Comprueba que la
   cabecera diga **Segunda instancia**.
2. Prueba «/margen 60 121 21». Un margen sobre venta de 40 % confirma que
   la conversación está conectada al motor Delphi local.
3. En **Otros → Parámetros del entorno → Asistente IA** marca «Activar
   modo IA», elige proveedor y revisa modelo, dirección web completa y
   clave API. Deja marcada **Usar una segunda instancia en un escritorio
   separado**. Al guardar se reinicia el chat y se solicita la contraseña
   de ViraCash en el propio programa. Si cancelas, puedes volver a intentarlo
   desde **Ayuda → Ver asistente AI**. Con clave guardada, la IA arranca
   activa por defecto. Revisa el proveedor y el destino. Si falta la clave,
   marca «Usar OpenAI» o «Usar Claude» e introdúcela en el
   cuadro protegido. Nunca pegues claves en un mensaje.
4. Prueba «Busca el menú de presupuestos». Antes de modificar registros,
   revisa que el perfil y la empresa activos sean los previstos.
5. Esc, minimizar y cerrar ocultan la ventana. **Ayuda → Ver asistente AI**
   recupera la conversación en curso. El botón derecho en el icono permite
   abrir el chat, empezar otro o salir del asistente. Si has salido, la
   opción de Ayuda inicia un chat nuevo y, en modo aislado, pide la
   contraseña de ViraCash. Bloquear o cerrar ViraCash cierra su asistente.

### Si falla la conexión

Prueba «Responde solo OK» con el proveedor activado. El chat usa la
configuración TLS de Windows a través de .NET Framework 4.8. Ante un error
de conexión segura, revisa las actualizaciones de Windows, la fecha y el
proxy. Si aparece HTTP 401 revisa la clave del proyecto. Ante HTTP 429 el
mensaje indica si debes revisar la cuota o esperar antes de reintentar.

### Conectar después de escribir una pregunta

Si ya escribiste una pregunta en modo local, marca **Usar OpenAI** o
**Usar Claude**. Revisa la pregunta pendiente y pulsa **Conectar y enviar**.
Solo se recupera la última pregunta escrita en lenguaje natural durante el
chat actual. Si cancelas se conserva sin enviarla. Los comandos con barra
se ejecutan aparte. Un borrador distinto en la caja de texto no se envía.

En el chat integrado, deja marcada **Guardar la clave en este perfil de
Windows** y pulsa **Conectar**. La primera vez se crea la credencial aunque
no hayas abierto Parámetros. El chat comprueba que Windows puede volver a
leerla y muestra **Clave guardada** debajo de la casilla del proveedor.
Para usar una clave solo durante esta sesión, desmarca la opción de guardar. Al confirmar **Mantener la IA activa al volver
a abrir este perfil**, el próximo chat arrancará conectado. Al desmarcar
**Usar OpenAI** o **Usar Claude** se desactiva el inicio conectado y se
conserva la clave guardada. Puedes borrarla en Parámetros del entorno.

**Nuevo chat** vacía la conversación y la pregunta pendiente, y conserva el
estado de conexión. Guardar en Parámetros reinicia el chat. Se conserva
la desconexión elegida para el mismo proveedor y dirección con clave.
Para conservar una pregunta pendiente
introduce la clave directamente desde el chat. La aplicación independiente
solo permite usar una clave durante la sesión.

### Quién contrata la API de OpenAI

Para una primera empresa recomendamos que un responsable de la empresa
controle su organización en la [plataforma de OpenAI](https://platform.openai.com/),
configure el pago y cree un proyecto llamado ViraCash. Si ya tiene organización
puede usarla. La [facturación de la API](https://help.openai.com/en/articles/9039756-managing-billing-for-chatgpt-and-the-api-platform)
es independiente de la de ChatGPT. No hace falta contratar ChatGPT Plus.

El cliente introduce su propia clave de proyecto. Si necesitas gestionar
el proyecto, puede invitarte con tu usuario y permisos adecuados. No le
pidas que te envíe su clave o contraseña. Si se usan varios puestos, evita
repartir una misma clave entre personas. Consulta la [gestión de proyectos](https://help.openai.com/en/articles/9186755-managing-projects-in-the-api-platform).

Si prefieres incluir la IA en la cuota de ViraCash, gestiona la clave de tu
empresa en un servidor propio que autentique al cliente, separe el uso y
aplique límites de gasto por empresa. Este servidor no forma parte del piloto
de escritorio. No distribuyas tu clave dentro del programa ni en ordenadores
de clientes. Consulta las [prácticas de protección de claves](https://help.openai.com/en/articles/5112595-best-practices-for-api-key-safety).

### Parámetros del usuario

| Proveedor | Modelo inicial editable | Dirección web inicial |
| --- | --- | --- |
| OpenAI | gpt-6.3-astra | https://api.openai.com/v1/responses |
| Claude | claude-sonnet-5-6 | https://api.anthropic.com/v1/messages |

Con Astra 6.3 el chat pide razonamiento **Alto**. La compilación de pruebas
interpreta el antiguo valor inicial de Sol 6.2 como Astra al cargar un perfil
de OpenAI que conserve la dirección original. Esto ocurre en memoria.
Para conservar otro modelo, incluido Sol, escríbelo y guarda en Parámetros.
Se respetan Claude, otros modelos y direcciones personalizadas.

La dirección debe usar HTTPS sin usuario, contraseña ni parámetros. Solo
usa un servicio de confianza compatible con la API elegida y sus herramientas.
El modelo debe estar habilitado en tu cuenta. Si cambias de proveedor o
dirección tendrás que introducir la clave correspondiente o marcar el borrado.
El chat no sigue redirecciones HTTP. El consumo se factura a la cuenta de API.

El botón requiere acceso a Parámetros del entorno. El chat y Parámetros
comparten un archivo cifrado con DPAPI de Windows en
`%LOCALAPPDATA%\viracash\asistente-ia`. Se separan por cuenta de Windows,
ruta del perfil de conexión y usuario de ViraCash. La clave no se guarda
en la empresa, en la carpeta del ejecutable ni en el archivo INI.

Al abrir el chat integrado con una clave ya guardada en el Administrador
de credenciales, el programa la traslada al archivo cifrado. Comprueba que
puede leerlo antes de retirar el registro anterior. Los ejecutables
anteriores no leen ese archivo. Usa la versión nueva en ese puesto.

Si al entrar aparece «Modo local», comprueba el perfil y usuario del
inicio de sesión. El identificador breve que aparece al dejar el ratón
sobre «Usar OpenAI» o «Usar Claude» debe coincidir con el del título de
Parámetros del entorno → Asistente IA. Si hay una clave guardada, puedes
activar el proveedor sin volver a escribirla. Si el perfil ha cambiado
mientras estaba abierto el chat, cierra y vuelve a abrir el asistente.

El selector de grupo de la pantalla general no distribuye estos ajustes.
Guarda los ajustes de IA por separado.
Usa cuentas distintas de Windows si se requiere aislamiento entre personas.
La clave guardada no se muestra en pantalla. El bloqueo no la borra.
Al desactivar el modo y guardar se cierra el chat asociado a esta instancia.
Sin perfil guardado se inicia en local y puede usar VIRACASH_OPENAI_API_KEY
solo con el destino estándar de OpenAI y confirmación de conexión. Si la
clave procede del entorno, guardarla en Windows requiere marcar expresamente
esa opción en el chat integrado.

Los cálculos locales funcionan sin clave y sin peticiones al modelo.
La búsqueda de código puede leer GitHub. El envío a soporte es opcional. El proceso
independiente ViraCashIA.exe necesita ViraCashMCP.exe en la misma carpeta.
No se conecta a una sesión de ViraCash ya abierta. Solo el chat lanzado por
vcash.exe recibe el canal de esa instancia. Cada instancia tiene el suyo.

## Ver qué está haciendo la IA

Abre **Ayuda → Ver actividad de la IA** o elige esa opción en el icono del
asistente. Puedes dejar el visor a un lado, maximizarlo o ajustar el ancho
del historial arrastrando la separación. **Abrir chat** te permite atender
una solicitud de autorización. Las consultas de catálogo se ejecutan sin
abrir fichas. Para esas consultas, mira el estado y el historial.

- La vista de solo lectura muestra el formulario del puesto auxiliar. Se
  actualiza aproximadamente dos veces por segundo mientras el visor está
  abierto. Durante una consulta o autorización puede quedar la última
  imagen. Algunas ventanas protegidas y controles especiales no se dibujan.
  En modo visible puedes seguir la propia ventana de ViraCash.
- Las imágenes se intercambian en memoria local, sin grabación ni envío a
  los proveedores. El historial conserva hasta 100 eventos de la sesión.
  Una solicitud de apertura o autorización no confirma un guardado.
- **Pausar** espera antes de la siguiente llamada a la IA o a una herramienta.
  La operación que ya recibió ViraCash puede terminar. Mientras dura la pausa
  se puede rechazar una solicitud pendiente. El plazo de cuatro minutos sigue
  corriendo. Pulsa **Reanudar** para continuar.
- **Detener** pide confirmación, cancela solicitudes pendientes y cierra el
  asistente y su puesto al terminar el paso local en curso. Los cambios ya
  guardados se conservan. Puedes iniciarlo otra vez desde Ayuda.
- Cerrar o minimizar el visor interrumpe la actualización de la imagen.
  El asistente sigue trabajando.

## Consultar informes y listados

1. Escribe `/informes` para ver las opciones de informes y listados habilitadas
   del menú. El usuario y las opciones de la instalación determinan cuáles
   aparecen. Los informes asociados a una ficha se abren desde sus controles.
2. Prueba «Propón un informe de operaciones de venta de los últimos tres
   meses». El botón **Abrir listado en mi ViraCash** carga el periodo en
   tu ventana. Con «Abre el informe de operaciones de venta de los últimos
   tres meses» se abre directamente. También puedes usar
   `/listado operaciones_tpv 2026-12 almacen=GEN` o
   `/listado ventas_articulos 2026-12`.
3. Para explorar la segunda instancia, usa `/pantalla` o `/informe` para consultar la ventana activa. Usa
   `/pulsar identificador` para abrir una pestaña, seleccionar una opción
   o solicitar la vista previa. Para una fecha, usa `/escribir identificador
   01/11/2026`. Copia los identificadores actuales del chat. Si aparece
   el selector de formato consulta
   de nuevo `/pantalla` y elige el formato.
4. En la vista previa de FastReport, `/informe 1` lee el texto de la
   primera página. Si se divide, usa `/informe 1.2` para el fragmento
   siguiente. Si necesitas mantener el texto en el equipo, usa el comando.
   Una consulta en lenguaje natural puede enviar ese texto al proveedor.
   Los comandos locales se quedan en el equipo. Las fotografías, gráficos,
   texto dibujado y plantillas de terceros pueden requerir revisión manual.
5. Con `/pantalla` encontrarás el control Cerrar para volver a la pantalla
   anterior. Cierra los diálogos antes de abrir otro informe desde el menú.

## Cómo buscar promociones en todo el catálogo

Desde el icono del chat integrado pulsa «Buscar promociones en todo el
catálogo» o escribe «Analiza todos los artículos con mucho stock y pocas
ventas y propón promociones». No necesitas abrir Artículos. Para concretar
puedes decir «Busca artículos con al menos 25 unidades en stock y 2 o menos
vendidas en los últimos 45 días». En modo local usa `/promociones 25 2 45`.
Sin cifras, `/promociones` equivale a `/promociones 10 3 30`.

La empresa activa y los permisos de consulta y exportación de Artículos
determinan el acceso. Una consulta agrupa variantes por artículo activo
estándar, excluye activos fijos y suma el stock físico de variantes activas
en almacenes propios permitidos. Las ventas positivas del artículo en todas
las tarifas se comparan con los mismos días inmediatamente anteriores.
Las devoluciones figuran aparte. Los períodos en días completos terminan ayer.
Los umbrales son inclusivos y se aplican en la unidad de cada artículo.
Una cifra en kilos no es directamente comparable con una en unidades.

Si respondes «sin ventas históricamente» después del análisis, se conserva
el stock mínimo y se vuelve a consultar el catálogo desde el 01/01/1900
hasta hoy inclusive. Una venta devuelta sigue contando como venta.
También puedes pedirlo directamente con `/promociones 1 0 0` para un stock
mínimo de una unidad. La nueva consulta descarta el lote anterior.

En modo aislado recibes el resumen del catálogo directamente en el chat.
El resumen contiene los totales y hasta ocho ejemplos. Cuando hay resultados,
el chat adjunta un Excel local con las coincidencias. Si superan las 25 000,
el archivo se marca como parcial. El modelo solo recibe el resumen si usas IA.

Prueba durante siete días la exposición, la venta cruzada o una oferta de
segunda unidad según el grupo. El descuento sugerido del 10 o 20 % solo se
aplicaría a la segunda unidad. Un alta reciente, devoluciones elevadas o ventas
limitadas a una caja requieren revisión. Comprueba reservas, margen y vigencia
de otras ofertas antes de preparar una campaña. La consulta no pide precios
ni costes, no guarda cambios ni activa ofertas.

### Cómo activar todas las campañas de segunda unidad

1. Ejecuta `/promociones` y revisa el catálogo y los descuentos.
2. Para publicar el lote completo pulsa **Activar promociones en ViraCash**
   o usa `/activar_promociones`. Incluye los artículos que no aparecen en
   el resumen. Una consulta inicial por sí sola no activa el lote.
3. ViraCash vuelve a comprobar las condiciones. Se crea un proyecto
   de Consultoría por cada porcentaje presente. Cada uno incluye todos los
   artículos de su grupo. Se guardan y publican en una única transacción.

Las campañas duran siete días naturales, incluido hoy. La oferta afecta a
todas las variantes. Se combinan artículos distintos del mismo grupo. Por cada
pareja se descuenta el 10 o 20 % de la unidad más económica. Si hay varias
promociones, el TPV aplica la que produce el mayor descuento total del ticket.
No se suman los descuentos de las dos campañas. Se conserva la tarifa base.
Las propuestas de exposición, venta cruzada y revisión quedan fuera.

Se necesitan permisos de consulta y exportación de Artículos y de diseño
de Consultoría. La campaña se limita a la empresa y, si el usuario está
restringido a un almacén, a ese almacén. Con ventas limitadas por caja no se
ofrecen descuentos automáticos. Si alguna referencia con descuento, sus cifras
o el ámbito han cambiado, repite el análisis. Una operación consume la propuesta.
No se reutiliza al empezar otro chat. Verifica los proyectos en Consultoría antes
de reintentar si se pierde la conexión. El control de coincidencias reconoce
campañas vigentes creadas por este asistente con su nombre y regla originales.
Comprueba también otras promociones y personalizaciones existentes.

## Cómo pedir una estrategia de ventas

Para analizar exactamente la ficha que estás viendo, elige el modo de
ventana visible. En el modo separado el comando usa la ficha abierta por
el asistente en su propio escritorio.

1. En Artículos elige una variante en SKU, abre Tarifas y sitúate en la
   tarifa deseada. Termina cualquier edición pendiente.
2. Escribe «Analiza el stock y el precio de este artículo y recomiéndame
   cómo vender más sin perder margen». Para un diagnóstico local usa
   **/articulo**. El chat necesita permiso de exportación en Artículos.
3. Comprueba los códigos y las cifras en el diálogo de ViraCash. Si la
   variante o la tarifa no son las deseadas, cancela y cambia la selección.
4. Si te interesa la propuesta, pide una simulación. Para crear una oferta
   da una orden aparte y revisa artículos, fechas y publicación en el TPV.

El cálculo usa el precio vigente de la variante en esa tarifa, el stock
físico en almacenes propios permitidos de la empresa y las cantidades
facturadas con signo del SKU en todas las tarifas durante dos tramos de
30 días completos hasta ayer. Excluye borradores, anulaciones, traspasos
internos y tickets sustituidos. El filtro por almacén atiende al de la línea
o, si falta, al de la factura. Puede omitir sustituciones sin almacén.
Sin líneas visibles no se deduce una caída de demanda. Si hay restricción
de caja se omite la cobertura. La cobertura estima días de stock al ritmo
reciente. No tiene en cuenta reservas ni plazos de entrega. No se envían
clientes, documentos individuales ni costes. Los umbrales de 7 y 60 días
de la recomendación local son orientativos.

El botón «Analizar stock y precio» prepara la pregunta si has conectado la
IA y escribe el comando local en caso contrario. Revisa y pulsa Enviar.

## Fotos de artículos

En el chat integrado escribe «muéstrame fotos de zapatos en stock» o
`/fotos zapato`. Busca por referencia, variante, descripción o familia.
Se muestran hasta ocho variantes con stock físico positivo por página,
sumando los almacenes activos permitidos de la empresa actual. El stock
puede incluir unidades comprometidas. Usa `/mas` para avanzar.

«Dame los 10 más vendidos con foto» o `/top 10` ordena los artículos por
unidades netas vendidas en los últimos 90 días, incluido hoy. Para el
histórico usa `/top 10 historico`. Se mantienen en su puesto los artículos
sin foto. Pulsa una imagen para guardar una copia PNG. Las fotos y los
resultados de estos comandos se quedan en el chat local. Se aplican los
permisos de Artículos y, para ventas, de Movimientos de ventas por artículos.

### Recomendar una familia por la foto

Escribe `/familia CODIGO` o «¿En qué familia pondrías el artículo
CODIGO según su foto?». Sustituye CODIGO por una referencia o SKU activo.
Se necesita IA con visión, acceso a Familias y permiso de exportación
de Artículos. También funciona con artículos sin existencias.

El chat envía al proveedor configurado una imagen
del catálogo, la descripción y las rutas activas con sus códigos. Usa la
miniatura disponible o, en su defecto, el PNG original de hasta 1 MB.
La consulta visual se hace sin historial ni herramientas de escritura.
La respuesta identifica una ruta del catálogo o explica la duda. Si no
hay foto, prueba el SKU concreto. La ficha queda intacta.

## Adjuntos y archivos nuevos

Usa **Adjuntar** o arrastra al chat hasta cinco archivos, 10 MB por archivo
y 20 MB en total. Puedes guardar una copia de cualquier tipo de archivo y
comprimirlos con `/zip` sin enviarlos al proveedor. Para analizar un archivo,
revisa el contenido, escribe una pregunta y pulsa **Enviar**.

- En XLSX y XLSM se extraen los valores visibles y los resultados guardados
  de las fórmulas. DOCX, PPTX, ODT, CSV y otros textos se leen como texto.
  Se envían hasta 60 000 caracteres por archivo. Para ZIP se lee el índice.
- Las imágenes y los PDF se envían completos. La disponibilidad
  de cada formato depende del modelo. Los marcados como «Solo local» se
  pueden copiar o comprimir. Quita esos archivos para consultar los demás.
- Salvo el flujo de pedido PDF, con adjuntos puedes responder y crear un archivo
  nuevo. Prueba «agrupa este Excel por referencia y dame un XLSX nuevo».
  También puedes pedir CSV, TSV, DOCX, TXT, Markdown, JSON o XML. La copia
  contiene los datos generados y puede tener un diseño distinto al original.
  Revisa las cifras antes de usarlas. El chat no ejecuta macros.
- Pulsa **Guardar como…** en la respuesta o **Adjuntar al chat** si quieres
  consultar el resultado. Guarda lo que necesites antes de abrir un chat
  nuevo o salir del programa.

## Pedidos que necesitan mercancía

Escribe `/pedidos` para la empresa activa o `/pedidos todas` para consultar
las empresas autorizadas. Con IA puedes preguntar «Dime qué pedidos tengo
para reservar mercancía». Se consultan directamente las líneas de pedidos
de venta abiertas o pendientes, incluidas las entregas parciales, sin
restringir las fechas al mes actual. Se excluyen anulados y cancelados.

La simulación utiliza stock por variante y almacén. Descuenta traspasos
pendientes y distribuye el resto en orden de fecha de entrega o, si falta,
del pedido. Muestra serie, número, línea, referencia, pendiente, cobertura y
faltante. Cuando faltan datos de la variante o del almacén, indica que se
deben revisar. No se reservan existencias. Se requieren permisos de consulta
y exportación de Pedidos de venta y Artículos. Una sesión restringida por
caja no puede usar esta consulta.

Con `/excel pedidos` o `/excel pedidos todas`, revisa el resultado y
pulsa **Guardar como…**. El libro incluye un resumen, las líneas con código
de cliente y descripción, y las existencias por SKU y almacén. El recuento
de clientes identificados omite vacíos y el código 0. La consulta normal de
pedidos también prepara este Excel. El detalle se queda en el equipo, salvo
que lo adjuntes y autorices su envío. Si supera los límites de tamaño,
el chat lo indicará. Puedes acotar la empresa.

## Crear pedidos de compra a partir de las faltas

Abre **Ayuda > Ver asistente AI** y comprueba que indica **Segunda
instancia**. Prueba `/comprar` o «Crea pedidos de lo que no puedo servir
a los clientes». La orden crea los pedidos directamente. Para consultar
primero las necesidades utiliza `/pedidos actual`.

El asistente calcula las faltas de todos los pedidos abiertos de la empresa
actual dentro del ámbito del usuario. Descuenta las entradas pendientes por
variante y almacén. Agrupa el resto por proveedor principal y almacén. Si
solo hay un proveedor asociado, lo usa. Aparta las líneas que requieren
revisión, por ejemplo una talla sin identificar o un proveedor sin coste.
La propuesta muestra el importe de compra estimado sin IVA. Cada pedido se
crea a partir de un documento de trabajo y queda abierto, pendiente de
recibir. El resultado identifica la serie y el número. No envía correos
ni efectúa reservas de venta. Vuelve a verificar lo pendiente antes de
repetir una petición, en especial si se cortó la conexión. Los contadores
de serie pueden avanzar si falla el guardado.

## Dos propuestas a partir del Margen2

Escribe «Prepara dos pedidos con lo más vendido a los proveedores con mayor
Margen2 esta temporada». Si respondes «los últimos 180 días», ViraCash
conserva los dos códigos y calcula las dos propuestas. También puedes usar
`/pedidos-margen2 180 5 actual` en la segunda instancia. El último argumento
puede ser `todas` si tienes permiso para consultar otras empresas.

La temporada de Parámetros determina el orden de los proveedores.
El período de ventas determina las cantidades por variante de cada proveedor,
incluidos artículos de otras temporadas. Se proponen hasta cinco referencias
por proveedor, el 100 % de las ventas netas y el almacén de tu sesión.
No se descuentan existencias ni compras pendientes. Revisa si un proveedor
tiene Margen2 negativo o pocas ventas antes de comprar.

Para cambiar el cálculo antes de guardar escribe «3 artículos por proveedor»,
«almacén GEN» o «90 días». Al pulsar **Guardar los dos pedidos** se verifica
cada propuesta y se crea un pedido por proveedor. Se guardan de uno en uno.
Si el segundo falla, comprueba los números en Compras antes de repetir.
**Descartar** o **Nuevo chat** eliminan la propuesta pendiente.

## Comprar los más vendidos de un proveedor

En el chat de la segunda instancia, prueba «¿Puedes crear un pedido con
los 10 más vendidos de Confecciones Norte?». El asistente pedirá el período,
la cantidad y el almacén. Puedes responder «Histórico, todas las ventas,
login». Hereda el ámbito de la comparación de proveedores anterior. Sin
comparación previa usa la empresa actual.

Si escribes «Confección del Norte» y el nombre de la ficha es
«CONFECCIONES NORTE DEMO SL», el chat puede mostrarte la coincidencia.
Pulsa **Elegir 000** o responde `000` u «opción 1» si es la primera.
«Dame opciones» vuelve a mostrar la lista. El chat conserva el período,
la cantidad, las empresas y el almacén. Puedes cancelar la selección.
Al elegir se mantiene la orden original, incluida la de guardar.

La búsqueda ofrece hasta seis proveedores activos por razón social o
nombre comercial. Si falta el que buscas, escribe «código» seguido de su
código exacto. ViraCash lo comprueba al preparar la propuesta.

- `/propuesta 10 historico todas login 000` solo prepara el detalle en JSON.
- `/pedido-ventas 10 historico todas login 000` recalcula la propuesta y
  graba el pedido en la empresa actual.

Sustituye 000 por el código o nombre inequívoco del proveedor. Elige entre
1 y 10 artículos, `historico` o de 1 a 3650 días, `todas` las empresas autorizadas
o la `actual` y `login` o el código de almacén. Se usa el informe de
movimientos de ventas con su atribución por lote o proveedor principal.
Cada variante lleva sus ventas netas, sin descontar existencias ni compras
ya solicitadas. Revisa las unidades pendientes para evitar duplicados.
Una referencia puede generar varias líneas. Se muestran las exclusiones.

El canal local MCP devuelve `structuredContent` en la respuesta a
`tools/call`. La solicitud para consultar sin grabar es

```json
{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{
  "name":"pedido_por_ventas","arguments":{
    "proveedor":"000","cantidad":"10","periodo":"historico",
    "ambito":"todas","almacen":"login","modo":"vista"
  }
}}
```

El objeto del pedido incluye estado, empresa, almacén, proveedor, período,
alcance, serie, número, líneas por SKU, pendientes, costes y totales.
Solo `guardado` con número acredita la creación. El JSON queda en el chat,
sin enviarse al proveedor de IA. `consulta_sql` devuelve columnas y filas
como matrices JSON, conserva valores nulos y códigos de texto, e indica
si se han recortado filas o celdas. Se comprueba si hay datos sensibles
antes de compartir los resultados. El Excel usa las mismas celdas.

## Documentos, sesiones y tallas

Usa códigos de la empresa y las variantes reales. Ejemplos ilustrativos

- `/documento PC GEN 000 10 SKU1=2;SKU2=1` crea un pedido de compra
  en GEN, proveedor 000, con un 10 % comercial sobre ese documento.
- `/documento AB GEN 000 0 SKU1=2` crea un albarán de compra.
  DC corresponde a una devolución de compra y AV a un albarán de venta.
  Para AV indica el cliente en lugar del proveedor. Los tres afectan a
  existencias. Si hay trazabilidad activa, utiliza la ficha con los lotes.
- `/documento DT GEN - 0 SKU1=1` crea un documento de trabajo.
  Con ST crea una sesión de tarifas en borrador, sin publicar precios.
- `/sesion GEN 000` crea una sesión de compra simple en borrador para el
  almacén GEN y el proveedor 000. Devuelve serie y número. Completa las
  líneas en Compras antes de generar pedidos o albaranes.
- `/talla 42 Calzado adulto` incorpora la talla a esa colección compartida.
  La generación de variantes por artículo es una operación distinta.

Los documentos se fechan hoy. Usa unidades enteras positivas y un solo
renglón por SKU. En las compras se exige proveedor activo vinculado con
coste positivo. Se comprueban los permisos de Documentos de trabajo y del
destino. Se vuelven a comprobar los
datos antes de grabar. Si la ficha de otro mantenimiento admite acciones
estándar, usa `/pantalla` y `/ficha nueva Clase`, `/ficha editar Clase`
o `/ficha guardar Clase` con la clase indicada en la primera línea.
Comprueba el estado después de cada operación con `/pantalla`.

## Descuentos y vales cruzados en el TPV

«Al comprar botas de caña, entrega un vale del 20 % para cinturones.
Emítelo durante siete días desde hoy». También puedes escribir
`/vale 20 7 CINTURONES Botas de caña`. El comando busca el texto
«Botas de caña» en las descripciones de artículos activos. CINTURONES
debe ser el código o nombre exacto de la familia de canje. En lenguaje
natural puedes elegir una familia de origen o un proveedor principal,
indicar el almacén, la fecha de inicio y la duración de la emisión.

Revisa las condiciones antes de pedir la activación. Se emite un vale por
ticket con al menos una unidad válida. El vale se aplica una sola vez, en
una compra posterior de la misma empresa, sobre una unidad de la familia de
destino de mayor precio. Un cinturón de 50 € queda en 40 €. La fecha final
limita la emisión. El vale emitido sigue siendo canjeable después.

Para descuento inmediato usa `/campana 15 7 proveedor 000`. Aplica
el 15 % a cada unidad de los artículos asociados al proveedor principal
durante siete días, sin cambiar la tarifa base. Ambos comandos comienzan
hoy y abarcan los almacenes autorizados de la empresa actual. Se fija la
lista de artículos al publicar. Los artículos nuevos requieren revisión.

**Actualiza todas las cajas antes de activar vales porcentuales.**
Las versiones anteriores desconocen la regla y pueden fallar al procesar
el ticket. El destino porcentual queda guardado en la regla original del
vale y fuera de los campos de bonificación íntegra. La publicación requiere
permiso de diseño en Consultoría. Revisa las campañas manuales que ya haya
en vigor. Se comprueba el solapamiento con otras reglas generadas por el
asistente que conservan su formato original.

## Proveedores y compras

En Ayuda → Ver asistente AI escribe `/proveedores todas`. Para limitarte a
la empresa activa usa `/proveedores actual`. La revisión muestra ventas,
margen reciente cuando hay costes, referencias a reponer y referencias a
revisar. Puedes cancelarla. El cálculo directo no consume saldo de IA.
Si prefieres que el modelo lo interprete, activa el proveedor y pregunta
«¿A qué proveedores conviene comprar más y cuáles revisar en todas las
empresas?». La IA recibirá el resumen que autorices.

Se compara el histórico disponible de artículos activos desde 1900 con
90 días hasta hoy. Se consolidan almacenes activos autorizados. Se respeta
la restricción por empresa o almacén y se bloquea el análisis si la sesión
está limitada a una caja. Se requieren los permisos del informe Movimientos
de ventas y de consulta y exportación de Artículos. El cálculo agrupa las
ventas por proveedor de lote o, si falta, principal del artículo. La cobertura
usa las ventas netas y el stock actual. Los indicios de reposición y exceso
son orientativos. No se crean pedidos ni se publican campañas.

## Consultas de lectura

El asistente puede redactar una SELECT o WITH para responder a una pregunta
y enseñar en la revisión la consulta y el resultado. También puedes probar
directamente sin API.

    /sql todas SELECT nombre, ROUND(SUM(importe),2) AS neto FROM ventas GROUP BY proveedor,nombre ORDER BY neto DESC LIMIT 10

Para comprobar el total de artículos sin familia puedes usar
`/sql actual SELECT COUNT(*) FROM catalogo WHERE COALESCE(TRIM(familia),'')=''`.
Con `/sin-familia` solo se abre la lista si hay coincidencias.

Puedes indicar una vía concreta o dejar que el asistente la elija.

| Ejemplo | Cómo se consulta |
| --- | --- |
| «Por SQL, ¿cuántos artículos hay sin familia?» | Recuento del catálogo completo con una consulta de lectura. |
| «Por la API, ¿cuántos artículos hay sin familia?» | La función local de ViraCash también devuelve el total y los que tienen familia. |
| «En la sesión paralela, busca Artículos y consulta las columnas visibles» | Abre la pantalla en la segunda instancia y consulta los campos accesibles. |

Para consultar por código o descripción sin enviar la pregunta a Internet,
prueba `/api consultar_catalogo {"texto":"bota"}`. Un texto vacío incluye
todo el catálogo. Las consultas en lenguaje natural que requieran el
modelo siguen la configuración de envío de datos del chat.

La segunda instancia consulta las pantallas permitidas sin mover tu cursor.
Puede leer más páginas y columnas y contrastar el resultado con una consulta
del mismo ámbito. Después de leer estos datos, las operaciones de escritura
quedan fuera del análisis hasta el siguiente mensaje.

El motor SQLite de Windows trabaja en memoria. Usa fuentes de la aplicación
según el ámbito elegido, sin entregar al modelo credenciales de MariaDB.

| Fuente | Contenido |
| --- | --- |
| ventas | PRC_GET_MOV_VENTAS_ART de los 90 días más recientes |
| historico | Mismo procedimiento desde 1900, incluye los 90 días |
| stock | Existencias por artículo y proveedor |
| articulos | Catálogo activo y variantes de vi_articulos_skus_etiquetas |
| catalogo | Referencias activas e inactivas con descripción, estado y código de familia |
| familias | Códigos, nombres y familias superiores, si puedes consultar Familias |
| pedidos | Líneas pendientes con cliente, referencia, variante y cobertura |
| tiendas | Stock y compromisos por almacén de las variantes pedidas |

Prueba `/sql actual SELECT DISTINCT empresa, serie, numero, cliente FROM pedidos`.
El chat prepara un Excel con las filas mostradas si la tabla lo permite.
Un resultado parcial se identifica en el nombre del archivo.

El [manual de la IA](MANUAL_IA.md) detalla las columnas. La consulta admite
hasta 1.600 caracteres en una línea. Al cargar más de 250.000 filas de origen
se cancela. El cálculo en memoria tiene límite de instrucciones y de cuatro
segundos una vez cargadas las fuentes. Se devuelven hasta 50 filas y se
indica si hay más. Para otras fechas usa los filtros del informe original.

## Consultar el programa y solicitar un cambio

Prueba «En modo Yeti, ¿el informe usa la temporada del artículo o la del
lote?» o `/criterio temporada`. El asistente revisa el filtro en los
procedimientos instalados de Movimientos de ventas y Balance de almacén
con y sin tallas, según tus permisos. También admite `/criterio proveedor`
y `/criterio familia`. Solo devuelve la explicación. Si un procedimiento
ha cambiado y no reconoce la regla, lo indica.

Para investigar una función, el chat puede consultar el índice de pantallas,
métodos y llamadas a procedimientos. Prueba `/codigo movimientos ventas
artículos temporada` o `/codigo PRC_GET_MOV_VENTAS_ART`. El índice incluye
la línea de llamada en Delphi, la ubicación de la definición en el modelo
SQL si está disponible y referencias a los campos que utiliza.
Al compilar se usa la referencia local origin/main del repositorio de
ViraCash. La lectura en GitHub se limita a un archivo público de esa revisión.
GitHub recibe la ruta solicitada. El texto de búsqueda y los datos de
ViraCash se quedan en el equipo durante esta búsqueda. Si la red falla se
usa el índice local. La versión instalada podría diferir de la publicada.

Si la función requiere desarrollo, pide que prepare una incidencia o escribe
`/incidencia En el informe de movimientos necesito agrupar por... `.
El borrador se abre en tu ViraCash visible. Revisa y corrige el mensaje,
rellena correo y teléfono y decide si quieres enviarlo. La vía de errores
incluye los datos habituales de empresa, puesto, licencia y sesión señalados
en el diálogo. Se excluyen capturas, registros, copias de seguridad y el
historial del chat. Consulta el seguimiento en Ayuda → Envío de errores.

## Consumo para una empresa

El icono en espera y los comandos con barra no llaman al modelo. Para
estimar el gasto, mide varias consultas representativas, incluyendo los
intercambios con herramientas y el razonamiento, y multiplica su coste medio
por el uso mensual. Veinte consultas por día durante 22 días son 440.
Comprueba el consumo del proyecto y la [tarifa del modelo](https://developers.openai.com/api/docs/pricing/).

## Operaciones locales

Los comandos con barra omiten la API de IA incluso con la casilla marcada. Los ejemplos de modificación requieren una sesión de prueba
y la aceptación de la operación en la ventana correspondiente.

| Objetivo | Comando |
| --- | --- |
| Consultar ejemplos | /ayuda |
| Proponer campañas para todo el catálogo | /promociones · /promociones 25 2 45 |
| Revisar la variante y la tarifa de Artículos | /articulo |
| Calcular PVP para un margen de 40 % | /precio 60 40 21 |
| Simular descuento del 10 % | /descuento 150 10 |
| Buscar y activar una opción | /menu presupuesto · /abrir id |
| Identificar y usar controles | /pantalla filtro · /pulsar id · /escribir id texto |
| Analizar importes seleccionados | /columnas importe · /resumen id |
| Revisar o proponer descuentos | /seleccion · /proponer 5 |
| Cambiar una etiqueta en Consultoría | /consultoria filtro · /rotulo id campo ficha Nombre comercial |
| Cambiar un título con FastReport abierto | /informe filtro · /titulo id Resumen mensual |
| Cambiar la hoja del visor interno | /excel B2 numero 125,50 · /excel C2 texto Pendiente |
| Preparar una oferta manual en modo visible | /promocion 3 2 100 Rebajas de enero |
| Buscar en las demás aplicaciones | /contazam diario · /nominazam mantenimientos |
| Revisar y activar el lote anterior | /activar_promociones |
| Activar una opción en otra aplicación en modo visible | /activar Contazam id · /activar Nominazam id |

Sustituye «id» por el identificador de la búsqueda actual. Cada ejemplo
separado por un punto medio es un comando distinto. Las búsquedas se acotan
por texto y las respuestas tienen un límite de tamaño. Refina el filtro si
no encuentras una opción.

## Qué controla el asistente en Windows

Con el chat integrado y el modo IA activo, la opción predeterminada abre
otro **vcash.exe** en un [escritorio separado de Windows](https://learn.microsoft.com/en-us/windows/win32/winstation/thread-connection-to-a-desktop).
La ventana principal, los formularios y las selecciones de ese proceso son
independientes. El chat envía órdenes por canales privados. ViraCash usa
WM_COMMAND para menús, BM_CLICK para botones con ventana y las propiedades
de los controles VCL compatibles para editar. No cambia de escritorio ni
necesita mover el cursor o simular pulsaciones globales.

Prueba `/menu presupuesto` y luego `/abrir id` con un identificador devuelto.
Usa `/pantalla` para comprobar dónde se encuentra. Si aparece un aviso
estándar, léelo y usa `/pulsar id` con el botón elegido. Los diálogos
especiales pueden requerir el modo visible. No repitas una operación de
guardado sin comprobar primero si tuvo efecto.

Las autorizaciones de envío al proveedor caducan a los
cuatro minutos. Puedes ocultarlo mientras trabajas. El icono indica si
tienes que revisar una operación. Usa **Salir del asistente** para detener
el proceso. Al bloquear o cerrar ViraCash se desconecta el chat y se cierra
la instancia secundaria. Los cambios guardados permanecen en la misma base.
Evita editar simultáneamente el mismo documento desde los dos puestos.

Al desmarcar la segunda instancia y guardar, la cabecera indica **Ventana
visible**. En ese modo las acciones se realizan en tus propias fichas y
pueden cambiar el foco. Contazam y Nominazam están en el escritorio habitual.
En modo separado solo se pueden consultar sus opciones. En modo visible se
pueden activar con confirmación local. Si falla la segunda instancia, el
asistente se detiene sin pasar sus órdenes a la ventana visible.

Este piloto no incluye acceso remoto desde otro equipo. Tampoco transmite
imágenes del escritorio al proveedor. Para extender la automatización local
a más controles se puede utilizar [UI Automation de Microsoft](https://learn.microsoft.com/en-us/windows/win32/winauto/entry-uiauto-win32).
Las operaciones dependen de [las acciones expuestas por cada control](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-controlpatternsoverview).
Windows también limita la [simulación de entradas entre procesos](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-sendinput).
Para tareas masivas conviene mantener operaciones internas comprobables y
reservar la interacción con ventanas para los pasos que necesitan la interfaz.

## Límites de esta entrega

- Las herramientas disponibles dependen del modo de trabajo y los permisos.
  En la segunda instancia, las altas directas se limitan a los tipos
  descritos arriba. El resto depende de las acciones y editores visibles
  de cada ficha. No se admiten todas las rejillas y diálogos especiales.
  Se admiten avisos estándar y herramientas específicas de FastReport y Excel.
  El asistente no modifica el código Delphi. En modo aislado los menús se
  limitan a pantallas registradas e informes habilitados por los permisos.
  Las tareas de mantenimiento,
  fiscales y de sincronización del arranque siguen en la instancia principal.
- Los rótulos de Consultoría quedan en el borrador. FastReport modifica
  textos fijos en el diseñador y Excel modifica valores individuales en la
  vista previa. El usuario guarda los archivos. No se manipulan hojas de
  Microsoft Excel abiertas fuera de ViraCash.
- Contazam y Nominazam deben estar abiertos en el mismo escritorio de Windows
  y con un nivel de privilegios compatible. Solo se ofrecen los menús y
  botones nativos habilitados de sus ventanas principales. Un diálogo modal
  puede bloquear la ventana principal. La acción se identifica por instancia
  y opción, y se comprueba de nuevo al confirmar. No hay acceso directo a
  salarios ni al diario, ni traspasos automáticos entre las bases.
- El análisis se solicita desde el chat. No hay un barrido programado de la
  base de datos. No hay una cuota de consumo implementada. Establece un
  presupuesto y controla el uso de API durante el piloto.
- La conversación se conserva en memoria. Al usar la IA se envían el
  manual, el catálogo, las preguntas y hasta doce turnos anteriores.
  Puedes decir «vuelve a leer mi primera consulta» para recuperar el texto
  inicial del chat en modo de lectura, incluso tras doce turnos. **Nuevo chat**
  borra esa referencia. Para continuar un análisis, el chat revisa si hay datos
  sensibles antes de enviarlo al proveedor.
  No guarda tablas, archivos ni fotos en el historial del modelo.
  Para OpenAI se solicita store=false.
  Los resultados de comandos con barra no se envían al modelo.
  Los cambios internos se ejecutan con los permisos de la sesión.
  Hay un máximo de doce peticiones por turno. En la segunda instancia el
  modelo puede continuar después de navegar o actuar sobre una ficha para
  comprobar su estado. Las altas directas y las publicaciones terminan el
  turno con el resultado local. No se reintentan automáticamente.

## Compilación y pruebas

Desde la raíz de ViraCash, con Delphi 13, las dependencias del proyecto,
.NET Framework 4.8 y Windows 10 SDK para el OCR, ejecuta en PowerShell

    .\eng\compilar.ps1 -Configuracion Release -Plataforma Win64 -BuildQA -ConAsistente -CarpetaSalida .\build\piloto-ia-actividad
    ..\ViraCash_web\tests\asistente_ia\probar.ps1
    ..\ViraCash_web\tests\asistente_ia\probar_motor.ps1

La segunda orden usa Python 3, dos ventanas VCL ficticias y un transporte
HTTP simulado. Ejecuta las consultas generadas por Delphi sobre tablas
ficticias de SQLite en memoria con adaptación de funciones de MariaDB.
También crea un escritorio de prueba, comprueba los canales con el chat y
el cierre del proceso auxiliar. No conecta a datos de clientes. La tercera
orden usa el motor de promociones compilado con el piloto, tickets ficticios
y los controles VCL del asistente en un formulario sin datos. Para recompilar únicamente
el chat y el servidor de consola usa .\eng\compilar_asistente.ps1.

Antes de entregar a un cliente, comprueba en una base desechable las
autorizaciones de dos perfiles, cancelación y aceptación de un descuento,
edición y reapertura de un borrador, celdas protegidas, promoción sin
publicar, guardado de un informe, bloqueo de sesión y cambio de empresa.
Comprueba el gasto con una cuenta de API de prueba. Estos ejecutables de
QA no sustituyen al instalador ni al proceso habitual de firma y publicación.

## Transporte e integración

Cada conexión con el chat utiliza dos tuberías anónimas con herencia
restringida. En modo separado, ViraCash lanza el mismo ejecutable con el
perfil actual en un escritorio nuevo. Le entrega los datos de acceso una
vez por su canal antes de arrancar el chat. La contraseña de ViraCash no
viaja en argumentos ni se entrega al modelo. El nuevo proceso repite la
autenticación y los controles de licencia e integridad. Comprueba perfil,
servidor, base, grupo, usuario, empresa, almacén y caja. Usa una conexión
independiente. Un [objeto de trabajo de Windows](https://learn.microsoft.com/en-us/windows/win32/procthread/job-objects)
limita el puesto auxiliar a un único proceso, impide usar el portapapeles
y vincula su duración a la sesión. La aplicación principal mantiene un
canal separado para consultar opciones de la suite.
No se abre un puerto de red. El mismo motor Delphi ofrece un servidor
independiente por entrada y salida estándar, UTF-8 y mensajes por línea.
ViraCashMCP.exe sin argumentos expone los tres cálculos. Con --suite
añade las dos herramientas de escritorio. Los cambios internos solo están
disponibles en el canal privado de la sesión iniciada por ViraCash.

El servidor negocia la revisión 2025-11-25 del
[protocolo MCP](https://modelcontextprotocol.io/specification/2025-11-25/basic/lifecycle)
y usa el [transporte stdio](https://modelcontextprotocol.io/specification/2025-11-25/basic/transports).
El cliente traduce las herramientas descubiertas a
[funciones de Responses](https://developers.openai.com/api/docs/guides/function-calling)
para [GPT-6.3 Astra](https://developers.openai.com/api/docs/models/gpt-6.3-astra)
o a [herramientas de Messages](https://platform.claude.com/docs/en/agents-and-tools/tool-use/handle-tool-calls)
para [Claude](https://platform.claude.com/docs/en/models/overview).
La integración de Anthropic usa [clave de la API](https://platform.claude.com/docs/en/api/overview)
y [versión 2023-06-01](https://platform.claude.com/docs/en/api/versioning).
