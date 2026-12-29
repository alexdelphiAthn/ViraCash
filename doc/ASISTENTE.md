# Piloto de escritorio de ViraCash

El [manual de la IA](MANUAL_IA.md) se incorpora a ViraCashIA.exe como
recurso. El cliente lo envía al modelo configurado con cada petición. Después de
cambiar el manual hay que volver a compilar el asistente.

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
   desde **Ayuda → Ver asistente AI**. Marca «Usar OpenAI» o «Usar Claude»
   y confirma modelo y destino para esta conversación.
   Si no guardas clave, puedes introducir una temporal en el cuadro protegido.
   Nunca pegues claves en un mensaje.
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
| OpenAI | gpt-6.2-sol | https://api.openai.com/v1/responses |
| Claude | claude-sonnet-5-6 | https://api.anthropic.com/v1/messages |

La dirección debe usar HTTPS sin usuario, contraseña ni parámetros. Solo
usa un servicio de confianza compatible con la API elegida y sus herramientas.
El modelo debe estar habilitado en tu cuenta. Si cambias de proveedor o
dirección tendrás que introducir la clave correspondiente o marcar el borrado.
El chat no sigue redirecciones HTTP. El consumo se factura a la cuenta de API.

El botón requiere acceso a Parámetros del entorno. Estos ajustes se guardan
en el Administrador de credenciales de Windows para el perfil de conexión,
usuario de ViraCash y cuenta Windows actuales. El selector de grupo de la
pantalla general no los distribuye. Guarda los ajustes de IA por separado.
Usa cuentas distintas de Windows si se requiere aislamiento entre personas.
La clave guardada no se muestra en pantalla. El bloqueo no la borra.
Al desactivar el modo y guardar se cierra el chat asociado a esta instancia.
Sin perfil guardado se inicia en local y puede usar VIRACASH_OPENAI_API_KEY
solo con el destino estándar de OpenAI y confirmación de conexión.

El modo local funciona sin clave y sin peticiones a proveedores. El proceso
independiente ViraCashIA.exe necesita ViraCashMCP.exe en la misma carpeta.
No se conecta a una sesión de ViraCash ya abierta. Solo el chat lanzado por
vcash.exe recibe el canal de esa instancia. Cada instancia tiene el suyo.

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
Las devoluciones del período figuran aparte. El día de hoy queda fuera.
Los umbrales son inclusivos y se aplican en la unidad de cada artículo.
Una cifra en kilos no es directamente comparable con una en unidades.

En modo aislado revisa el detalle local en el panel de confirmación del
chat. En el modo de ventana visible tienes una tabla en ViraCash que
permite ordenar y agrupar por propuesta. Puedes cancelar sin compartir o
enviar al chat el resumen visible con los totales y hasta ocho ejemplos por
stock. Filtrar la tabla no cambia ese resumen. El comando local se queda en
el equipo. Una consulta en lenguaje natural usa el proveedor del chat.

Prueba durante siete días la exposición, la venta cruzada o una oferta de
segunda unidad según el grupo. El descuento sugerido del 10 o 20 % solo se
aplicaría a la segunda unidad. Un alta reciente, devoluciones elevadas o ventas
limitadas a una caja requieren revisión. Comprueba reservas, margen y vigencia
de otras ofertas antes de preparar una campaña. La consulta no pide precios
ni costes, no guarda cambios ni activa ofertas.

### Cómo activar todas las campañas de segunda unidad

1. Ejecuta `/promociones` y revisa el catálogo. Pulsa «Autorizar» en el
   chat o «Enviar resumen al chat» si trabajas en la ventana visible.
2. Si hay descuentos propuestos, pulsa «Revisar y activar promociones en
   ViraCash», usa `/activar_promociones` o escribe en otro mensaje «Me parecen
   bien, créalas y actívalas todas». El chat utiliza el lote completo del
   análisis compartido, incluidas las referencias que no figuran en el resumen.
3. Revisa empresa, almacenes, artículos, márgenes y fechas en ViraCash.
   La consulta se repite y la ventana muestra únicamente los descuentos
   aplicables. Un filtro visual no excluye artículos del lote.
4. Pulsa **Autorizar** en el chat o **Crear y activar todas** en modo
   visible una vez, o cancela. Se crea un proyecto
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

## Presupuesto orientativo para una empresa

El icono en espera y los comandos locales no hacen peticiones de IA.
Como referencia, 20 análisis diarios durante 22 días son 440 consultas.
Con 10.000 tokens de entrada y 1.000 de salida por consulta, sumando
todos los intercambios con herramientas, el coste estimado de GPT-6.2 Sol
sería 0,03 USD por consulta o 13,20 USD al mes. Con 50 consultas diarias
serían 33 USD al mes. Se han usado 2 USD por millón de tokens de entrada y
10 USD por millón de salida de la [tarifa estándar de OpenAI](https://developers.openai.com/api/docs/pricing/).

Son hipótesis de consumo sin descuentos por caché, impuestos ni recargos.
Los intercambios que incluyen más contexto o llamadas pueden costar más.
Comprueba el gasto real en la cuenta del proveedor. El cálculo excluye
desarrollo, soporte y despliegue. Para Claude revisa los precios del
modelo contratado antes de habilitarlo.

## Operaciones locales

Todos los comandos que empiezan por barra se procesan en el equipo, incluso
con IA activa. Los ejemplos de modificación requieren una sesión de prueba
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
Autoriza en el chat y usa `/pantalla` para comprobar dónde se encuentra.
Si aparece un aviso estándar, usa `/pulsar id` para leer el texto y decidir
si pulsar ese botón. Cancelar la revisión deja el aviso intacto. Los diálogos
especiales pueden requerir el modo visible. No repitas una operación de
guardado sin comprobar primero si tuvo efecto.

Las peticiones de autorización permanecen dentro del chat y caducan a los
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

- El chat integrado ofrece 21 herramientas en modo separado y 23 en modo
  visible. Los controles genéricos incluyen botones y ciertos campos de texto
  habilitados de la ficha activa.
  Se admiten avisos estándar y herramientas específicas de FastReport y Excel.
  El asistente no modifica el código Delphi. En modo aislado los menús se
  limitan a pantallas registradas y permitidas. Las tareas de mantenimiento,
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
  manual, el catálogo, las preguntas, hasta cuatro turnos anteriores y
  los resultados de las consultas necesarias. Para OpenAI se solicita store=false.
  Los comandos locales y el resultado de las escrituras quedan en el equipo.
  Hay un máximo de cuatro peticiones por turno y se detiene el turno al
  solicitar una acción de escritura. Nunca se reintentan cambios automáticamente.

## Compilación y pruebas

Desde la raíz de ViraCash, con Delphi 13, las dependencias del proyecto
y .NET Framework 4.8, ejecuta en PowerShell

    .\eng\compilar.ps1 -Configuracion Release -Plataforma Win64 -BuildQA -ConAsistente -CarpetaSalida .\build\piloto-ia-ayuda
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
para [GPT-6.2 Sol](https://developers.openai.com/api/docs/models/gpt-6.2-sol)
o a [herramientas de Messages](https://platform.claude.com/docs/en/agents-and-tools/tool-use/handle-tool-calls)
para [Claude](https://platform.claude.com/docs/en/models/overview).
La integración de Anthropic usa [clave de la API](https://platform.claude.com/docs/en/api/overview)
y [versión 2023-06-01](https://platform.claude.com/docs/en/api/versioning).
