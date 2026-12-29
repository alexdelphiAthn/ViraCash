using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Text;
using System.Text.RegularExpressions;
using Microsoft.Win32.SafeHandles;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using Mapa = System.Collections.Generic.Dictionary<string, object>;

namespace ViraCash.Asistente
{
    // El canal de sesión es privado del padre. En modo independiente se
    // utiliza el servidor stdio, que no ofrece operaciones de escritura.
    internal sealed class ClienteMcp : IDisposable
    {
        private readonly JavaScriptSerializer json = new JavaScriptSerializer();
        private readonly StreamWriter enviar;
        private readonly StreamReader recibir;
        private readonly Process servidor;
        private readonly ClienteMcp puesto;
        private readonly bool trabajador;
        public bool Aislado { get { return puesto != null; } }
        public Action<string, Action<bool>> Confirmar;
        public event Action PuestoCerrado;
        public event Action MostrarSolicitado;
        public event Action ActividadSolicitada;
        public event Action<string> Operacion;
        public event Action<string> Apertura;
        private TaskCompletionSource<bool> pausa;
        public bool Pausado { get { return pausa != null; } }
        public bool Detenido { get; private set; }

        // Las órdenes y las decisiones de la persona usan el hilo de la interfaz.
        // Una operación ya entregada a la aplicación puede terminar.
        public void Pausar(bool valor)
        {
            if (valor && !Pausado && !Detenido)
                pausa = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
            else if (!valor && Pausado)
            {
                var espera = pausa;
                pausa = null;
                espera.TrySetResult(true);
            }
        }

        public void Detener()
        {
            Detenido = true;
            Pausar(false);
        }

        public async Task AntesDePaso(string accion)
        {
            while (Pausado) await pausa.Task;
            if (Detenido) throw new OperationCanceledException();
            var notificar = Operacion;
            if (notificar != null) notificar(accion);
        }
        private readonly object bloqueo = new object();
        private TaskCompletionSource<Mapa> pendiente;
        private readonly Dictionary<string,Mapa> catalogo = new Dictionary<string,Mapa>(
            StringComparer.OrdinalIgnoreCase);
        private Mapa respuestaLocal;
        private string ultimaExploracion;
        public string Comandos(string filtro)
        {
            var texto = new StringBuilder();
            var lista = new List<Mapa>();
            foreach (var t in catalogo.Values)
            {
                string nombre = (string)t["name"], uso = (string)t["description"];
                if (!string.IsNullOrEmpty(filtro) &&
                    (nombre + " " + uso).IndexOf(filtro,StringComparison.OrdinalIgnoreCase)<0)
                    continue;
                lista.Add(t);
                texto.Append("/api ").Append(nombre).Append(" ");
                var esquema = (Mapa)t["inputSchema"];
                object campos;
                var ejemplo = new Mapa();
                if (esquema.TryGetValue("properties",out campos) && campos is Mapa)
                    foreach (var campo in (Mapa)campos)
                    {
                        var tipo = (Mapa)campo.Value;
                        ejemplo[campo.Key] = (string)tipo["type"]=="number" ? (object)0 : "";
                    }
                texto.AppendLine(json.Serialize(ejemplo));
                if (filtro.Length>0) texto.AppendLine(uso);
            }
            if (lista.Count==0) return "No hay comandos para este filtro. Prueba /comandos.";
            Archivo = new Adjunto("Comandos.json",Encoding.UTF8.GetBytes(json.Serialize(lista)));
            return lista.Count + " herramientas de esta sesión. Rellena los parámetros antes de usar la plantilla. " +
                "El archivo contiene la descripción de cada una.\n\n" + texto;
        }

        public async Task<string> InvocarJson(string nombre, string entrada)
        {
            Mapa herramienta;
            if (!catalogo.TryGetValue(nombre,out herramienta))
                return "Herramienta desconocida. Busca con /comandos.";
            Mapa argumentos;
            try
            {
                argumentos = json.Deserialize<Mapa>(entrada);
                if (argumentos==null) return "Escribe un objeto JSON.";
            }
            catch (Exception e)
            {
                Trace.TraceWarning("Parámetros JSON: " + e.GetType().Name);
                return "Revisa las comillas y los parámetros del JSON con /comandos " + nombre;
            }
            respuestaLocal = null;
            var mensaje = await Invocar((string)herramienta["name"], argumentos);
            if (respuestaLocal!=null && Archivo==null && JsonConsulta==null)
                Archivo = new Adjunto(nombre + ".json",Encoding.UTF8.GetBytes(json.Serialize(respuestaLocal)));
            return mensaje;
        }

        public async Task<string> Explorar(string zona, string filtro, string pagina)
        {
            var texto = await Invocar("explorar_programa",new Mapa {
                {"zona",zona},{"filtro",filtro},{"pagina",pagina}});
            if (ultimaExploracion!=null)
                Archivo = new Adjunto(zona + ".json",Encoding.UTF8.GetBytes(ultimaExploracion));
            return texto;
        }

        private readonly HashSet<string> consultas = new HashSet<string>();
        public bool HuboAccion;
        public bool LotePendiente {get; private set;}
        private bool loteAnterior;

        public bool SoloInterpretar { get; set; }
        public Mapa Familia { get; set; }
        public string JsonConsulta { get; private set; }
        public string ParaModelo(string nombre, string texto)
        {
            if (nombre=="explorar_programa" && ultimaExploracion!=null) return ultimaExploracion;
            return nombre=="consulta_sql" && JsonConsulta!=null ? JsonConsulta : texto;
        }
        public bool ConsultaFamilia { get; private set; }
        public Adjunto Archivo { get; internal set; }
        public System.Collections.IList Fotos { get; private set; }
        public string FiltroFotos { get; private set; }
        public int PaginaFotos { get; private set; }
        public string AmbitoPedidos { get; private set; }
        public object CrearArchivo, CrearArchivoClaude;

        public void LimpiarResultados()
        {
            Archivo = null;
            Fotos = null;
            Familia = null;
            JsonConsulta = ultimaExploracion = PropuestaFiltro = null;
            FiltroAplicado = false;
            respuestaLocal = null;
            ConsultaFamilia = false;
            FiltroFotos = AmbitoPedidos = null;
            PaginaFotos = 0;
        }
        public void IniciarTurno()
        {
            LimpiarResultados();
            HuboAccion = false;
            SoloInterpretar = false;
            loteAnterior = LotePendiente;
        }

        public void OlvidarLote()
        {
            LotePendiente = false;
            loteAnterior = false;
        }
        // Reconocer solo referencias internas completas. Ningún enlace web
        // o contenido del modelo puede ejecutar órdenes en la ventana visible.
        internal static readonly Regex EnlacesDocumento = new Regex(
            @"(?<![\p{L}\d_./:\\-])(?:FC|FP|PE|PC|AV|AB|AC|DC|SE|PV|IN)/[a-z0-9_-]{1,20}/" +
            @"[a-z0-9_-][a-z0-9_.-]{0,39}/[0-9]{1,20}(?![\p{L}\d_/\\-]|\.\w)",
            RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);

        public async Task<string> PedidoPdf(string idTrabajo, string origen,
            string modo="", string firma=null, int[] familias=null)
        {
            await AntesDePaso(modo=="analizar" ? "familias_sesion" : "importar_pedido_pdf");
            var datos=new Mapa {{"id",idTrabajo},{"origen",origen}};
            if (modo!="") datos.Add("modo",modo);
            if (modo=="asignar")
            {
                datos.Add("firma",firma);
                datos.Add("familias",familias);
            }
            var r=await Pedir("viracash/pedidoPdf",datos);
            return (string)r["mensaje"];
        }

        public async Task<string> AbrirDocumento(string referencia)
        {
            var referenciaValida = EnlacesDocumento.Match(referencia);
            if (!Integrado || !referenciaValida.Success || referenciaValida.Length != referencia.Length)
                return "Referencia no válida. Usa /ver FC/1/A1/00009 en el chat de ViraCash.";
            await AntesDePaso("enlace_documento_local");
            var r = await Pedir("viracash/abrirDocumento",new {referencia});
            return (string)r["mensaje"];
        }

        public string PropuestaFiltro { get; private set; }
        public bool FiltroAplicado { get; private set; }

        public async Task<string> CambiarFiltro(string idFiltro, bool restaurar)
        {
            await AntesDePaso(restaurar ? "restaurar_filtro_local" : "aplicar_filtro_local");
            var r = await Pedir(restaurar ? "viracash/restaurarFiltro" : "viracash/aplicarFiltro",
                new {id=idFiltro});
            return (string)r["mensaje"];
        }

        public bool EsConsulta(string nombre) { return consultas.Contains(nombre); }
        private bool cerrado;
        private int id;
        public readonly List<object> Funciones = new List<object>();
        public readonly List<object> FuncionesClaude = new List<object>();
        public readonly bool Integrado;
        public event Action Desconectado;

        private ClienteMcp(string canales)
        {
            trabajador = true;
            Integrado = true;
            var extremos = canales.Split(',');
            if (extremos.Length != 2) throw new InvalidDataException();
            var utf8 = new UTF8Encoding(false);
            recibir = new StreamReader(new FileStream(new SafeFileHandle(
                new IntPtr(long.Parse(extremos[0])), true), FileAccess.Read), utf8);
            enviar = new StreamWriter(new FileStream(new SafeFileHandle(
                new IntPtr(long.Parse(extremos[1])), true), FileAccess.Write), utf8);
            enviar.NewLine = "\n";
            enviar.AutoFlush = true;
        }

        public ClienteMcp(bool sesion)
        {
            Integrado = sesion;
            var utf8 = new UTF8Encoding(false);
            if (sesion)
            {
                enviar = new StreamWriter(Console.OpenStandardOutput(), utf8);
                recibir = new StreamReader(Console.OpenStandardInput(), utf8);
                foreach (string a in Environment.GetCommandLineArgs())
                    if (a.StartsWith("--aislado=", StringComparison.Ordinal))
                    {
                        puesto = new ClienteMcp(a.Substring("--aislado=".Length));
                        puesto.Confirmar = (texto, responder) => {
                            if (Confirmar == null) responder(false);
                            else Confirmar(texto, responder);
                        };
                        puesto.Desconectado += delegate {
                            var avisar = PuestoCerrado;
                            if (avisar != null) avisar();
                        };
                    }
            }
            else
            {
                var ruta = Path.Combine(AppDomain.CurrentDomain.BaseDirectory,
                    "ViraCashMCP.exe");
                var opciones = new ProcessStartInfo(ruta, "--suite") {
                    CreateNoWindow = true, UseShellExecute = false,
                    RedirectStandardInput = true, RedirectStandardOutput = true,
                    StandardOutputEncoding = utf8
                };
                opciones.EnvironmentVariables.Remove("VIRACASH_OPENAI_API_KEY");
                servidor = Process.Start(opciones);
                enviar = new StreamWriter(servidor.StandardInput.BaseStream, utf8);
                recibir = servidor.StandardOutput;
            }
            enviar.AutoFlush = true;
        }

        private void Leer()
        {
            try
            {
                string linea;
                var lector = new JavaScriptSerializer {MaxJsonLength = 26000000};
                while ((linea = recibir.ReadLine()) != null)
                {
                    var r = lector.Deserialize<Mapa>(linea);
                    object metodo;
                    if (Integrado && !trabajador && r != null && !r.ContainsKey("id") &&
                        r.TryGetValue("method", out metodo))
                    {
                        Action mostrar = null;
                        if (object.Equals(metodo, "notifications/viracash/mostrar"))
                            mostrar = MostrarSolicitado;
                        if (object.Equals(metodo, "notifications/viracash/actividad"))
                            mostrar = ActividadSolicitada;
                        if (mostrar != null) mostrar();
                        continue;
                    }
                    if (trabajador && r != null && r.ContainsKey("confirmar") && !r.ContainsKey("id"))
                    {
                        var codigo = (string)r["solicitud"];
                        if (Guid.Parse(codigo).ToString("B").ToUpperInvariant() !=
                            codigo.ToUpperInvariant()) throw new InvalidDataException();
                        lock (bloqueo) if (pendiente == null) throw new InvalidDataException();
                        Confirmar((string)r["confirmar"], aceptar => {
                            lock (bloqueo)
                            {
                                if (cerrado || pendiente == null) return;
                                try { enviar.WriteLine((aceptar ? "SI " : "NO ") + codigo); }
                                catch (IOException ex) { pendiente.TrySetException(ex); }
                            }
                        });
                        continue;
                    }
                    TaskCompletionSource<Mapa> destino;
                    lock (bloqueo)
                    {
                        if (r == null || !r.ContainsKey("id") ||
                            !object.Equals(r["id"], id)) continue;
                        destino = pendiente;
                        pendiente = null;
                    }
                    if (destino != null) destino.TrySetResult(r);
                }
            }
            catch (Exception e)
            {
                Trace.TraceWarning("Lectura MCP: " + e.GetType().Name);
            }
            finally
            {
                lock (bloqueo)
                {
                    cerrado = true;
                    if (pendiente != null)
                        pendiente.TrySetException(new IOException("MCP cerrado"));
                }
                var avisar = Desconectado;
                if (avisar != null) avisar();
            }
        }

        private async Task<Mapa> Pedir(string metodo, object parametros)
        {
            var espera = new TaskCompletionSource<Mapa>(
                TaskCreationOptions.RunContinuationsAsynchronously);
            lock (bloqueo)
            {
                if (cerrado || pendiente != null)
                    throw new IOException("Canal MCP no disponible");
                pendiente = espera;
                id++;
            }
            enviar.WriteLine(json.Serialize(new { jsonrpc = "2.0", id,
                method = metodo, @params = parametros }));
            if (trabajador)
            {
                var plazo = Task.Delay(metodo == "tools/call" ? 360000 : 90000);
                if (await Task.WhenAny(espera.Task, plazo) != espera.Task)
                {
                    lock (bloqueo) cerrado = true;
                    enviar.Dispose();
                    var aviso = Desconectado;
                    if (aviso != null) aviso();
                    throw new TimeoutException("La segunda instancia no responde.");
                }
            }
            var mensaje = await espera.Task;
            if (!mensaje.ContainsKey("result"))
                throw new InvalidDataException("Respuesta MCP no válida.");
            return (Mapa)mensaje["result"];
        }

        public async Task Iniciar()
        {
            new System.Threading.Thread(Leer) {IsBackground = true}.Start();
            var inicio = await Pedir("initialize", new {
                protocolVersion = "2025-11-25", capabilities = new {},
                clientInfo = new { name = "viracash-chat", version = "1.0.0" }
            });
            if ((string)inicio["protocolVersion"] != "2025-11-25")
                throw new InvalidDataException("Versión MCP incompatible.");
            enviar.WriteLine(json.Serialize(new { jsonrpc = "2.0",
                method = "notifications/initialized" }));
            var lista = await Pedir("tools/list", new {});
            foreach (Mapa t in (System.Collections.IList)lista["tools"])
            {
                if ((Aislado && (string)t["name"] != "opciones_suite" &&
                    (string)t["name"] != "preparar_incidencia" &&
                    (string)t["name"] != "proponer_filtro" &&
                    (string)t["name"] != "preparar_tarifas" &&
                    (string)t["name"] != "ventas_tpv_hoy" &&
                    (string)t["name"] != "preparar_listado" &&
                    (string)t["name"] != "abrir_albaranes") ||
                    (!trabajador && ((string)t["name"]=="servir_pedidos" ||
                    (string)t["name"]=="crear_pestana")) ||
                    (trabajador && (string)t["name"] == "nueva_promocion")) continue;
                if (!trabajador && ((string)t["name"]=="explorar_programa" ||
                    (string)t["name"]=="accion_programa")) continue;
                catalogo[(string)t["name"]] = t;
                var anotaciones = (Mapa)t["annotations"];
                if ((bool)anotaciones["readOnlyHint"]) consultas.Add((string)t["name"]);
                FuncionesClaude.Add(new {name = t["name"], description = t["description"],
                    input_schema = t["inputSchema"]});
                Funciones.Add(new { type = "function", name = t["name"],
                    description = t["description"], parameters = t["inputSchema"],
                    strict = true });
            }
            if (Aislado)
            {
                await puesto.Iniciar();
                Funciones.AddRange(puesto.Funciones);
                FuncionesClaude.AddRange(puesto.FuncionesClaude);
                consultas.UnionWith(puesto.consultas);
                foreach (var t in puesto.catalogo) catalogo[t.Key] = t.Value;
            }
            if (!trabajador && Integrado)
            {
                const string nombre = "consultar_codigo";
                const string uso = "Si falta conocimiento, contrasta una opción con la " +
                    "referencia pública de ViraCash. Filtro breve con términos funcionales.";
                var esquema = new {type="object", properties=new {filtro=new {type="string",
                    maxLength=135}}, required=new[]{"filtro"}, additionalProperties=false};
                Funciones.Add(new {type="function", name=nombre, description=uso,
                    parameters=esquema, strict=true});
                FuncionesClaude.Add(new {name=nombre, description=uso, input_schema=esquema});
                consultas.Add(nombre);
            }
            if (!trabajador)
            {
                const string nombre = "crear_archivo";
                const string uso = "Entrega un archivo nuevo al usuario. Nombre sin extensión. " +
                    "En xlsx, csv o tsv, contenido es una cadena JSON con matriz rectangular " +
                    "de filas, encabezados primero, códigos como texto, cantidades numéricas. " +
                    "En los demás formatos usa texto. Sin macros, rutas ni comandos.";
                var esquema = new {type="object",properties=new {nombre=new {type="string"},
                    formato=new {type="string",@enum=new[]{"xlsx","csv","tsv","docx","txt","md","json","xml"}},
                    contenido=new {type="string"}},required=new[]{"nombre","formato","contenido"},
                    additionalProperties=false};
                CrearArchivo = new {type="function",name=nombre,description=uso,
                    parameters=esquema,strict=true};
                CrearArchivoClaude = new {name=nombre,description=uso,input_schema=esquema};
                Funciones.Add(CrearArchivo);
                FuncionesClaude.Add(CrearArchivoClaude);
            }
        }

        public async Task<string> Invocar(string nombre, Mapa argumentos)
        {
            ultimaExploracion = null;
            if (SoloInterpretar) return "Termina la respuesta con los datos ya consultados.";
            object filtro;
            string paso = nombre;
            if (nombre == "buscar_menu" && argumentos.TryGetValue("filtro", out filtro) &&
                string.Equals(filtro as string, "informes", StringComparison.OrdinalIgnoreCase))
                paso = "informes";
            if (Aislado && nombre == "accion_suite") paso = "sin_acceso_suite";
            await AntesDePaso(paso);
            if (nombre == "consultar_codigo" && Integrado)
            {
                SoloInterpretar = true;
                return await Referencia.Buscar(argumentos.TryGetValue("filtro", out filtro)
                    ? filtro as string : "");
            }
            if (nombre == "crear_archivo")
            {
                try
                {
                    Archivo = await Task.Run(() => Archivos.Generar((string)argumentos["nombre"],
                        (string)argumentos["formato"], (string)argumentos["contenido"]));
                    return "Archivo preparado. Pulsa «Guardar como…» para elegir el destino.";
                }
                catch (Exception e)
                {
                    Trace.TraceWarning("Generar archivo: " + e.GetType().Name);
                    return "No se pudo crear el archivo. Prueba con una tabla más pequeña o texto.";
                }
            }
            if (!EsConsulta(nombre)) HuboAccion = true;
            if (nombre == "analizar_catalogo") OlvidarLote();
            if (nombre == "activar_promociones")
            {
                if (!loteAnterior || !LotePendiente)
                    return "Necesitas un lote de descuentos de una consulta anterior. " +
                        "Usa /promociones y revisa las propuestas en ViraCash.";
                OlvidarLote();
            }
            if (Aislado && nombre == "accion_suite")
                return "En modo aislado las otras aplicaciones solo admiten consultas de menú.";
            // Las operaciones sobre la lista del usuario pertenecen a la sesión visible.
            var destino = Aislado && nombre != "opciones_suite" &&
                nombre != "preparar_incidencia" && nombre != "proponer_filtro" &&
                nombre != "preparar_tarifas" &&
                nombre != "ventas_tpv_hoy" && nombre != "preparar_listado" &&
                nombre != "abrir_albaranes" ? puesto : this;
            if (nombre == "recomendar_familia")
                ConsultaFamilia = SoloInterpretar = true;
            if (nombre == "analizar_proveedores" || nombre == "consulta_sql" ||
                nombre == "pedidos_pendientes")
                SoloInterpretar = true;
            var r = await destino.Pedir("tools/call", new { name = nombre,
                arguments = argumentos });
            var contenido = (Mapa)((System.Collections.IList)r["content"])[0];
            string texto = (string)contenido["text"];
            object cuerpo;
            respuestaLocal = r.TryGetValue("structuredContent",out cuerpo) ? cuerpo as Mapa : null;
            if (nombre=="explorar_programa" && !(bool)r["isError"] && respuestaLocal!=null &&
                respuestaLocal.ContainsKey("zona"))
            {
                ultimaExploracion = json.Serialize(respuestaLocal);
                string zona = respuestaLocal["zona"] as string;
                if (zona=="filas" || zona=="datos") SoloInterpretar=true;
            }
            if (!(bool)r["isError"])
            {
                object datos;
                var meta = r.TryGetValue("_meta", out datos) ? datos as Mapa : null;
                if ((nombre=="proponer_filtro" || nombre=="abrir_albaranes") &&
                    meta!=null && meta.ContainsKey("filtro"))
                {
                    PropuestaFiltro = meta["filtro"] as string;
                    FiltroAplicado = nombre=="abrir_albaranes" && PropuestaFiltro!=null;
                }
                if (nombre == "pedido_por_ventas")
                {
                    SoloInterpretar = true;
                    if (r.TryGetValue("structuredContent",out datos) && datos is Mapa)
                    {
                        var pedido = (Mapa)datos;
                        if (pedido.ContainsKey("lineas"))
                        {
                            try
                            {
                                string nombreArchivo = (string)pedido["estado"]=="guardado" ?
                                    "Pedido-guardado.json" : "Propuesta-sin-guardar.json";
                                Archivo = new Adjunto(nombreArchivo,Encoding.UTF8.GetBytes(json.Serialize(pedido)));
                            }
                            catch (Exception e)
                            {
                                Trace.TraceWarning("Adjuntar propuesta: "+e.GetType().Name);
                                texto+="\nNo se ha podido adjuntar el JSON. Comprueba el estado antes de repetir.";
                            }
                        }
                    }
                    return texto;
                }
                if (nombre == "recomendar_familia")
                {
                    if (meta != null && meta.TryGetValue("familia", out datos))
                        Familia = datos as Mapa;
                    return texto;
                }
                if (nombre == "fotos_stock" || nombre == "fotos_vendidos")
                {
                    SoloInterpretar = true;
                    if (meta != null && meta.TryGetValue("fotos", out datos))
                    {
                        Fotos = datos as System.Collections.IList;
                        if (nombre=="fotos_stock" && texto.Contains("/mas"))
                        {
                            FiltroFotos = (string)argumentos["filtro"];
                            PaginaFotos = int.Parse((string)argumentos["pagina"]);
                        }
                    }
                    return texto;
                }
                try
                {
                    if (nombre == "pedidos_pendientes" && meta != null &&
                        meta.TryGetValue("pedidos", out datos) && datos is string)
                    {
                        AmbitoPedidos = (string)argumentos["ambito"];
                        Archivo = await Task.Run(() => new Adjunto("Pedidos-pendientes.xlsx",
                            LibroExcel.Pedidos((string)datos)));
                        texto += "\nExcel disponible en el chat con códigos de cliente, líneas y existencias.";
                    }
                    if (nombre == "consulta_sql" && texto.StartsWith("SQL · "))
                    {
                        if (r.TryGetValue("structuredContent",out datos) && datos is Mapa)
                        {
                            var tabla=(Mapa)datos;
                            JsonConsulta=json.Serialize(tabla);
                            Archivo=await Task.Run(() => Archivos.DesdeTabla(tabla));
                            texto+="\nDatos de la consulta disponibles en JSON.";
                        }
                        else Archivo = await Task.Run(() => Archivos.DesdeSql(texto));
                        if (Archivo != null) texto += "\nExcel de las filas mostradas disponible en el chat.";
                    }
                }
                catch (Exception e)
                {
                    Trace.TraceWarning("Preparar Excel: " + e.GetType().Name);
                    texto += "\nNo se pudo crear el Excel. Se conserva el resumen.";
                }
            }
            const string prefijo = "Apertura solicitada de «";
            if ((nombre == "abrir_menu" || nombre=="accion_programa") && !(bool)r["isError"] &&
                texto.StartsWith(prefijo, StringComparison.Ordinal))
            {
                int fin = texto.IndexOf('»', prefijo.Length);
                var aviso = Apertura;
                if (aviso != null && fin > prefijo.Length && fin < 300)
                    aviso(texto.Substring(prefijo.Length, fin - prefijo.Length));
            }
            if (nombre == "analizar_catalogo" && Integrado && !(bool)r["isError"])
                LotePendiente = texto.Contains("\nLote TPV de ");
            return ((bool)r["isError"] ? "Error: " : "") + texto;
        }

        public void DetenerPuesto()
        {
            if (!Aislado) return;
            lock (bloqueo)
            {
                if (cerrado) return;
                try
                {
                    enviar.WriteLine("{\"jsonrpc\":\"2.0\",\"method\":\"notifications/viracash/detener\"}");
                }
                catch (IOException e) { Trace.TraceWarning(e.GetType().Name); }
            }
        }

        public void Dispose()
        {
            Desconectado = null;
            PuestoCerrado = null;
            MostrarSolicitado = null;
            ActividadSolicitada = null;
            Operacion = null;
            Apertura = null;
            Detener();
            if (puesto != null) puesto.Dispose();
            enviar.Dispose();
            if (servidor != null) servidor.Dispose();
        }
    }
}
