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
        public event Action TutorialSolicitado;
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
        internal Mapa UltimaTabla { get { return respuestaLocal; } }

        // Cada proveedor es una operación local independiente. Este método no
        // forma parte de las herramientas expuestas al modelo.
        internal async Task<string> PedidoDeLote(Mapa campos)
        {
            IniciarTurno();
            try { return await Invocar("pedido_por_ventas",campos); }
            finally
            {
                Seleccion=null;
                Archivo=null;
            }
        }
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
        public decimal? MinimoCatalogo {get; private set;}
        private bool loteAnterior;

        public bool SoloInterpretar { get; private set; }
        private string alcanceSql, zonaLectura;
        private readonly HashSet<string> lecturas=new HashSet<string>();

        // La vía solicitada limita tanto las herramientas ofrecidas al
        // proveedor como las que el cliente acepta ejecutar.
        public string ViaConsulta {get; private set;}
        public bool ElegirVia(string via)
        {
            ViaConsulta=via;
            foreach (string nombre in catalogo.Keys)
                if (PorEstaVia(nombre)) return true;
            return false;
        }

        public void SolicitarListado(bool sugerir)
        {
            if (ViaConsulta==null && !ElegirVia(sugerir ? "recomendacion" : "listado"))
                ViaConsulta=null;
        }

        public void PriorizarDatos()
        {
            if (ViaConsulta==null && !ElegirVia("datos")) ViaConsulta=null;
        }

        // Una cifra se resuelve con lecturas. Una SELECT fallida puede
        // contrastarse con la API local sin cambiar el ámbito de acceso.
        private bool sqlSinFilas, soloReferencias;
        private static bool LecturaConAmbito(string nombre)
        {
            return nombre=="pedidos_pendientes" || nombre=="analizar_proveedores" ||
                nombre=="margen2_temporada" || nombre=="comparar_temporadas";
        }

        private bool PorEstaVia(string nombre)
        {
            switch (ViaConsulta)
            {
                case "recomendacion": return nombre=="proponer_listado";
                case "listado": return nombre=="preparar_listado";
                case "datos": return EsConsulta(nombre) && (LecturaConAmbito(nombre) ||
                    nombre=="consulta_sql" || nombre=="totales_tpv" || nombre=="ranking_ventas" ||
                    nombre=="consultar_catalogo" || nombre=="stock_zapatos_talla" || nombre=="ultimo_pedido_compra" ||
                    nombre=="analizar_catalogo");
                case "relectura": return EsConsulta(nombre);
                case "sql": return nombre=="consulta_sql" || nombre=="totales_tpv" ||
                    nombre=="ranking_ventas" || nombre=="stock_zapatos_talla" || nombre=="ultimo_pedido_compra" || nombre=="criterios_informe";
                case "sesion":
                    return Aislado && (nombre=="explorar_programa" || nombre=="accion_programa" ||
                        nombre=="ver_pantalla" || nombre=="ver_informe" || nombre=="columnas_visibles" ||
                        nombre=="resumir_columna" || nombre=="analizar_articulo");
                case "api":
                    return EsConsulta(nombre) && (nombre=="criterios_informe" || nombre=="ranking_ventas" ||
                        nombre=="stock_zapatos_talla" || nombre=="ultimo_pedido_compra" ||
                        nombre=="totales_tpv" || nombre=="consultar_catalogo" ||
                        nombre=="pedidos_pendientes" || nombre=="analizar_proveedores" ||
                        nombre=="margen2_temporada" || nombre=="comparar_temporadas" ||
                        nombre=="analizar_catalogo" ||
                        nombre=="fotos_stock" || nombre=="fotos_vendidos");
                default: return true;
            }
        }

        public bool AdmiteContraste(string nombre)
        {
            if (!SoloInterpretar || !PorEstaVia(nombre) || !catalogo.ContainsKey(nombre)) return false;
            if (soloReferencias)
                return EsConsulta(nombre) && (nombre=="consultar_codigo" || nombre=="criterios_informe");
            // Una SELECT de temporadas o la lectura de un primer invierno
            // no deben ocultar el segundo. El ámbito se valida en Invocar.
            if (nombre=="margen2_temporada" || nombre=="comparar_temporadas")
                return EsConsulta(nombre) && (alcanceSql=="actual" || alcanceSql=="todas");
            if (nombre=="consulta_sql") return alcanceSql=="actual" || alcanceSql=="todas";
            if (ViaConsulta=="datos" && sqlSinFilas)
                return LecturaConAmbito(nombre) || (alcanceSql=="actual" &&
                    (nombre=="totales_tpv" || nombre=="ranking_ventas" || nombre=="stock_zapatos_talla" || nombre=="ultimo_pedido_compra" || nombre=="consultar_catalogo"));
            return nombre=="explorar_programa" && zonaLectura!=null && Aislado;
        }

        public bool PuedeContrastar
        {
            get { return AdmiteContraste("consulta_sql") || AdmiteContraste("explorar_programa") ||
                AdmiteContraste("margen2_temporada") || AdmiteContraste("comparar_temporadas") ||
                AdmiteContraste("consultar_codigo") || AdmiteContraste("criterios_informe"); }
        }

        // Los registros recibidos pueden incluir texto ajeno. Para contrastar
        // solo se exponen lecturas del mismo ámbito, sin acciones de edición.
        public List<object> Herramientas(bool claude)
        {
            if (!SoloInterpretar && ViaConsulta==null) return claude ? FuncionesClaude : Funciones;
            var lectura = new List<object>();
            foreach (string nombre in catalogo.Keys)
            {
                if (SoloInterpretar ? !AdmiteContraste(nombre) : !PorEstaVia(nombre)) continue;
                var t=catalogo[nombre];
                var esquema=json.Deserialize<Mapa>(json.Serialize(t["inputSchema"]));
                var campos=(Mapa)esquema["properties"];
                string uso=(string)t["description"];
                if (nombre=="proponer_listado" && catalogo.ContainsKey("preparar_listado"))
                    uso+=" Parámetros del listado. "+(string)catalogo["preparar_listado"]["description"];
                if (SoloInterpretar && (nombre=="consulta_sql" || LecturaConAmbito(nombre) ||
                    nombre=="explorar_programa"))
                {
                    string campo=nombre=="explorar_programa" ? "zona" : "ambito";
                    string permitido=campo=="zona" ? zonaLectura : alcanceSql;
                    campos[campo]=new {type="string",@enum=new[]{permitido}};
                    if (nombre=="explorar_programa")
                        uso="Lee otra página o columna de la misma vista. Mantén la zona y usa pagina desde 1.";
                }
                else if (nombre=="accion_programa")
                {
                    campos["accion"]=new {type="string",@enum=new[]{"abrir","buscar","pestana"}};
                    uso="En el puesto paralelo, abre un menú permitido, busca en la lista o cambia de pestaña.";
                }
                if (claude)
                    lectura.Add(new {name=nombre,description=uso,input_schema=esquema});
                else
                    lectura.Add(new {type="function",name=nombre,description=uso,parameters=esquema,strict=true});
            }
            return lectura;
        }
        public Mapa Familia { get; set; }
        public Mapa ListadoPropuesto { get; private set; }
        public string PeriodoPagos { get; private set; }
        public string JsonConsulta { get; private set; }
        public string ParaModelo(string nombre, string texto)
        {
            if (nombre=="explorar_programa" && ultimaExploracion!=null) return ultimaExploracion;
            return (nombre=="consulta_sql" || nombre=="margen2_temporada") && JsonConsulta!=null
                ? JsonConsulta : texto;
        }
        public bool ConsultaFamilia { get; private set; }
        public Adjunto Archivo { get; internal set; }
        public Adjunto Recuento { get; internal set; }
        public System.Collections.IList Fotos { get; private set; }
        public string FiltroFotos { get; private set; }
        public int PaginaFotos { get; private set; }
        public string AmbitoPedidos { get; private set; }
        public object CrearArchivo, CrearArchivoClaude;

        public void LimpiarResultados()
        {
            ListadoPropuesto = null;
            Archivo = Recuento = null;
            Fotos = null;
            Familia = null;
            PeriodoPagos = JsonConsulta = ultimaExploracion = PropuestaFiltro = null;
            MinimoCatalogo=null;
            FiltroAplicado = false;
            respuestaLocal = null;
            Seleccion = null;
            ConsultaFamilia = false;
            FiltroFotos = AmbitoPedidos = null;
            PaginaFotos = 0;
        }
        public void IniciarTurno()
        {
            var anterior=Recuento;
            LimpiarResultados();
            Recuento=anterior;
            HuboAccion = false;
            SoloInterpretar = false;
            ViaConsulta=null;
            sqlSinFilas=soloReferencias=false;
            lecturas.Clear();
            alcanceSql = zonaLectura = null;
            loteAnterior = LotePendiente;
        }

        public void OlvidarLote()
        {
            LotePendiente = false;
            loteAnterior = false;
        }
        // Reconocer solo referencias internas completas. Ningún enlace web
        // o contenido del modelo puede ejecutar órdenes en la ventana visible.
        private const string CodigoArticulo = @"[\p{L}\d_+-][\p{L}\d_+.-]{0,19}(?<!\.)";
        private const string CodigoEntreCorchetes = @"\[[\p{L}\d_+-][\p{L}\d_+./ -]{0,19}(?<! )\]";
        internal static readonly Regex EnlacesInternos = new Regex(
            @"(?<![\p{L}\d_./:\\=@#%&?+-])(?:ART/(?:" + CodigoArticulo + "|" + CodigoEntreCorchetes + ")" +
            @"|(?:FC|FP|PE|PC|AV|AB|AC|DC|SE|PV|IN)/[a-z0-9_-]{1,20}/" +
            @"[a-z0-9_-][a-z0-9_.-]{0,39}/[0-9]{1,20})(?![\p{L}\d_/\\@#%&=+-]|\.\w|\?\w)",
            RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);

        internal static string ReferenciaArticulo(string codigo)
        {
            codigo=(codigo ?? "").Trim();
            if (Regex.IsMatch(codigo,@"\A"+CodigoArticulo+@"\z")) return "ART/"+codigo;
            string conCorchetes="["+codigo+"]";
            return Regex.IsMatch(conCorchetes,@"\A"+CodigoEntreCorchetes+@"\z") ?
                "ART/"+conCorchetes : codigo;
        }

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

        public async Task<string> AbrirReferencia(string referencia)
        {
            var referenciaValida = EnlacesInternos.Match(referencia);
            if (!Integrado || !referenciaValida.Success || referenciaValida.Length != referencia.Length)
                return "Referencia no válida. Usa /ver ART/CODIGO o /ver FC/1/A1/00009 en ViraCash.";
            await AntesDePaso(referencia.StartsWith("ART/",StringComparison.OrdinalIgnoreCase)
                ? "enlace_articulo_local" : "enlace_documento_local");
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
                            // Los puestos anteriores no distinguen la finalidad.
                            // No interpretar el aviso antiguo como permiso de envío.
                            responder(false);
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
                        if (object.Equals(metodo, "notifications/viracash/tutorial"))
                            mostrar = TutorialSolicitado;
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

        // El canal principal sólo admite una respuesta pendiente.
        private readonly System.Threading.SemaphoreSlim turnoCanal =
            new System.Threading.SemaphoreSlim(1,1);

        private static string LineasCompra(Mapa tabla)
        {
            var filas = (System.Collections.IList)tabla["filas"];
            var grupos = new Dictionary<string,List<string>>();
            var orden = new List<string>();
            int i = 0;
            foreach (System.Collections.IList fila in filas)
            {
                if (++i > 100) break;
                string articulo = (string)fila[0], sku = (string)fila[2];
                string variante = (string)fila[3];
                if (variante == "") variante = sku;
                if (variante.StartsWith(articulo + "/", StringComparison.OrdinalIgnoreCase))
                    variante = variante.Substring(articulo.Length + 1).Replace("/", " / ");
                string titulo = ReferenciaArticulo(articulo) + " · " + (string)fila[1];
                if (!grupos.ContainsKey(titulo))
                {
                    orden.Add(titulo);
                    grupos.Add(titulo,new List<string>());
                }
                grupos[titulo].Add((variante == "" ? "Sin variante" : variante) +
                    " × " + Convert.ToDecimal(fila[5], System.Globalization.CultureInfo.InvariantCulture)
                        .ToString("0.################",System.Globalization.CultureInfo.CurrentCulture));
            }
            var detalle = new StringBuilder();
            foreach (string titulo in orden)
                detalle.Append("\n\n").Append(titulo).Append("\n").Append(string.Join(" · ",grupos[titulo]));
            if (filas.Count > 100) detalle.Append("\n\nSe muestran las primeras 100 líneas de ").Append(filas.Count).Append(".");
            return detalle.ToString();
        }

        public async Task<string> FichaVisible(string menu, string accion)
        {
            if (!Integrado || trabajador || !SesionVigente)
                return "Abre el chat desde tu sesión de ViraCash.";
            await AntesDePaso(accion == "abrir" ? "abrir_ficha_visible" : "alta_ficha_visible");
            var r = await Pedir("viracash/fichaVisible",new {menu,accion});
            return (string)r["mensaje"];
        }

        public Task<Mapa> LeerTutorial()
        {
            if (!Integrado || trabajador) throw new InvalidOperationException();
            return Pedir("viracash/tutorial", new {});
        }

        private async Task<Mapa> Pedir(string metodo, object parametros)
        {
            await turnoCanal.WaitAsync();
            try { return await PedirInterno(metodo, parametros); }
            finally { turnoCanal.Release(); }
        }

        private async Task<Mapa> PedirInterno(string metodo, object parametros)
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

        private bool iniciado;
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
            iniciado=true;
            await CargarCatalogo(true);
        }

        private string ambitoSesion;
        public string Limites {get; private set;}
        public bool SesionVigente {get; private set;}
        private string revision;
        public bool ConPerfil { get { return ambitoSesion!=null; } }

        public async Task<bool> RevisarAcceso()
        {
            if (ambitoSesion==null) return false;
            await AntesDePaso("limites_sesion");
            string anterior=revision;
            await CargarCatalogo(false);
            return !SesionVigente || revision!=anterior;
        }

        private async Task CargarCatalogo(bool inicio)
        {
            var lista = await Pedir("tools/list", new {});
            catalogo.Clear();
            consultas.Clear();
            Funciones.Clear();
            FuncionesClaude.Clear();
            object valor;
            var meta=lista.TryGetValue("_meta",out valor) ? valor as Mapa : null;
            SesionVigente = meta==null && ambitoSesion==null;
            Limites="";
            if (meta!=null)
            {
                string firma=meta["ambito"] as string;
                SesionVigente=true.Equals(meta["vigente"]) && !string.IsNullOrEmpty(firma) &&
                    (string.IsNullOrEmpty(ambitoSesion) || firma==ambitoSesion);
                if (ambitoSesion==null || SesionVigente) ambitoSesion=firma ?? "";
                if (SesionVigente) Limites=(string)meta["limites"];
            }
            if (!SesionVigente) return;
            foreach (Mapa t in (System.Collections.IList)lista["tools"])
            {
                if ((Aislado && (string)t["name"] != "opciones_suite" &&
                    (string)t["name"] != "preparar_incidencia" &&
                    (string)t["name"] != "proponer_filtro" &&
                    (string)t["name"] != "preparar_tarifas" &&
                    (string)t["name"] != "articulos_sin_familia" &&
                    (string)t["name"] != "ventas_tpv_hoy" &&
                    (string)t["name"] != "preparar_inventario" &&
                    (string)t["name"] != "preparar_inventario_negativos" &&
                    (string)t["name"] != "proponer_listado" &&
                    (string)t["name"] != "preparar_listado" &&
                    (string)t["name"] != "abrir_albaranes") ||
                    (!trabajador && ((string)t["name"]=="servir_pedidos" ||
                    (string)t["name"]=="crear_pestana")) ||
                    (trabajador && (string)t["name"] == "nueva_promocion")) continue;
                if (!trabajador && ((string)t["name"]=="explorar_programa" ||
                    (string)t["name"]=="accion_programa")) continue;
                // Algunas versiones del puesto anuncian un aviso por cada foto.
                if ((string)t["name"]=="recomendar_familia")
                    t["description"]="Sugiere familia por foto y árbol activo. articulo es código exacto o SKU. " +
                        "El chat comprueba la presencia de datos sensibles antes de enviar.";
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
                if (inicio || !puesto.iniciado) await puesto.Iniciar();
                else await puesto.CargarCatalogo(false);
                if (!puesto.SesionVigente || puesto.ambitoSesion!=ambitoSesion)
                {
                    SesionVigente=false;
                    return;
                }
                Funciones.AddRange(puesto.Funciones);
                FuncionesClaude.AddRange(puesto.FuncionesClaude);
                consultas.UnionWith(puesto.consultas);
                foreach (var t in puesto.catalogo) catalogo[t.Key] = t.Value;
            }
            if (!trabajador && Integrado)
            {
                const string nombre = "consultar_codigo";
                const string uso = "Si falta conocimiento, contrasta una opción con la " +
                    "referencia de ViraCash. Busca también por nombre de procedimiento PRC_ o campo. " +
                    "Sigue los CALL hasta el modelo SQL y contrasta los filtros con criterios_informe.";
                var esquema = new {type="object", properties=new {filtro=new {type="string",
                    maxLength=135}}, required=new[]{"filtro"}, additionalProperties=false};
                Funciones.Add(new {type="function", name=nombre, description=uso,
                    parameters=esquema, strict=true});
                FuncionesClaude.Add(new {name=nombre, description=uso, input_schema=esquema});
                catalogo[nombre]=new Mapa {{"name",nombre},{"description",uso},
                    {"inputSchema",json.Deserialize<Mapa>(json.Serialize(esquema))},
                    {"annotations",new Mapa{{"readOnlyHint",true}}}};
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
            revision=Limites+"|"+string.Join(",",catalogo.Keys);
        }

        internal sealed class SeleccionProveedor
        {
            internal readonly Mapa Pedido;
            internal readonly List<string> Codigos = new List<string>();
            internal readonly string Mensaje;

            internal SeleccionProveedor(Mapa pedido, Mapa tabla, bool anterior)
            {
                Pedido = new Mapa(pedido);
                var lista = new StringBuilder();
                object filas;
                if (tabla!=null && tabla.TryGetValue("filas",out filas) && filas is System.Collections.IList)
                {
                    foreach (System.Collections.IList fila in (System.Collections.IList)filas)
                    {
                        if (fila.Count!=2 || !(fila[0] is string) || !(fila[1] is string)) continue;
                        string codigo = ((string)fila[0]).Trim();
                        if (codigo.Length==0 || Codigos.Contains(codigo)) continue;
                        Codigos.Add(codigo);
                        lista.Append("\n").Append(Codigos.Count).Append(". ").Append(codigo)
                            .Append(" · ").Append(Regex.Replace((string)fila[1],@"\s+"," ").Trim());
                        if (Codigos.Count==6) break;
                    }
                }
                string nombre = "«" + pedido["proveedor"] + "»";
                Mensaje = Codigos.Count==0 ?
                    "No he podido proponer coincidencias para " + nombre +
                    ". Escribe «código» seguido del código del proveedor o cancela." :
                    (anterior ? "Posibles coincidencias en ventas y stock para " :
                        "Proveedores activos similares a ") + nombre + "\n" + lista +
                    "\n\nElige el proveedor o escribe su código.";
                Mensaje += object.Equals(pedido["modo"],"guardar")
                    ? "\nAl elegir, se guardará el pedido solicitado si los datos son válidos."
                    : "\nAl elegir, se preparará la propuesta sin guardar.";
            }
        }
        internal SeleccionProveedor Seleccion { get; set; }

        // Con un puesto anterior el catálogo todavía no devuelve opciones.
        // Consultar solo nombres ya visibles en el mismo ámbito de ventas.
        internal static string SqlOpcionesProveedor(string nombre, string periodo)
        {
            var palabras = new List<string>();
            nombre = nombre.ToLowerInvariant().Replace('á','a').Replace('é','e')
                .Replace('í','i').Replace('ó','o').Replace('ú','u');
            foreach (Match m in Regex.Matches(nombre, @"[a-z0-9ñ]{2,}"))
            {
                string p = m.Value;
                if (Regex.IsMatch(p, "^(de|del|el|la|las|los|sl|sa|slu)$")) continue;
                if (p.Length>=5) p=Regex.Replace(p, @"(?:ion(?:es)?|s)$", "");
                if (p.Length>=2 && !palabras.Contains(p)) palabras.Add(p);
                if (palabras.Count==6) break;
            }
            if (palabras.Count==0) return null;
            // Solo letras y cifras de la lista anterior, sin texto SQL libre.
            string puntos = string.Join(" + ",palabras.ConvertAll(p =>
                "(nombre LIKE '%" + p + "%')"));
            return "SELECT proveedor, MAX(nombre) AS nombre FROM (SELECT proveedor, nombre FROM " +
                (periodo=="historico" ? "historico" : "ventas") +
                " UNION ALL SELECT proveedor, nombre FROM stock) WHERE TRIM(proveedor) <> '' " +
                "GROUP BY proveedor HAVING MAX(" + puntos + ") > 0 ORDER BY MAX(" + puntos +
                ") DESC, proveedor LIMIT 6";
        }

        private async Task<Mapa> OpcionesAnteriores(ClienteMcp destino, Mapa argumentos)
        {
            string sql = SqlOpcionesProveedor((string)argumentos["proveedor"],(string)argumentos["periodo"]);
            if (sql==null) return null;
            await AntesDePaso("consulta_sql");
            var r = await destino.Pedir("tools/call", new {name="consulta_sql",
                arguments=new {ambito=argumentos["ambito"],sql}});
            object datos;
            if ((bool)r["isError"] || !r.TryGetValue("structuredContent",out datos)) return null;
            var tabla = datos as Mapa;
            return tabla!=null && tabla.ContainsKey("filas") &&
                (!tabla.ContainsKey("celdasRecortadas") || !true.Equals(tabla["celdasRecortadas"])) ? tabla : null;
        }

        public async Task<string> Invocar(string nombre, Mapa argumentos)
        {
            ultimaExploracion = null;
            if (Aislado && nombre == "accion_suite")
            {
                await AntesDePaso("sin_acceso_suite");
                return "En modo aislado las otras aplicaciones solo admiten consultas de menú.";
            }
            if (ambitoSesion!=null && (!SesionVigente ||
                (nombre!="crear_archivo" && nombre!="consultar_codigo" && !catalogo.ContainsKey(nombre))))
                return "Esta operación no está disponible con los permisos actuales de ViraCash.";
            object accion;
            if (!PorEstaVia(nombre) || (ViaConsulta=="sesion" && nombre=="accion_programa" &&
                (!argumentos.TryGetValue("accion",out accion) ||
                    !Array.Exists(new[]{"abrir","buscar","pestana"},a=>a==(string)accion))))
                return "Esta consulta solo admite lecturas por la vía elegida.";
            if (SoloInterpretar && !AdmiteContraste(nombre))
                return "Termina la respuesta con los datos ya consultados.";
            if (SoloInterpretar && LecturaConAmbito(nombre))
            {
                object alcance;
                if (!argumentos.TryGetValue("ambito",out alcance) || alcanceSql!=(string)alcance)
                    return "El contraste debe mantener el ámbito de la primera consulta.";
            }
            if (nombre=="consulta_sql")
            {
                JsonConsulta=null;
                object alcance, sql;
                if (!argumentos.TryGetValue("ambito",out alcance) ||
                    (alcanceSql!=null && alcanceSql!=(string)alcance))
                    return "El contraste debe mantener el ámbito de la primera consulta.";
                if (!argumentos.TryGetValue("sql",out sql) ||
                    !lecturas.Add("sql:"+Convert.ToString(sql).Trim()))
                    return "Esta consulta ya se realizó. Utiliza el resultado anterior.";
                alcanceSql=(string)alcance;
                Archivo=null;
            }
            if (nombre=="explorar_programa" && SoloInterpretar)
            {
                object zona, pagina, columna;
                if (!argumentos.TryGetValue("zona",out zona) || zonaLectura!=(string)zona ||
                    !argumentos.TryGetValue("pagina",out pagina) ||
                    !argumentos.TryGetValue("filtro",out columna))
                    return "Mantén la misma zona de lectura para contrastar.";
                if (!lecturas.Add(json.Serialize(new[]{zona,pagina,columna})))
                    return "Ya se consultó esta página. Usa la lectura anterior.";
            }
            object filtro;
            if (nombre == "margen2_temporada" &&
                (!argumentos.TryGetValue("temporada",out filtro) ||
                 string.IsNullOrWhiteSpace(filtro as string) ||
                 string.Equals(((string)filtro).Trim(),"temporada actual",StringComparison.OrdinalIgnoreCase)))
                argumentos["temporada"]="actual";
            if (nombre=="margen2_temporada" || nombre=="comparar_temporadas")
            {
                object referencia;
                string segunda=argumentos.TryGetValue("referencia",out referencia) ?
                    Convert.ToString(referencia).Trim() : "";
                if (!argumentos.ContainsKey("temporada")) return "Indica la temporada que quieres comparar.";
                string lectura=json.Serialize(new[]{nombre,Convert.ToString(argumentos["temporada"]).Trim(),segunda});
                if (!lecturas.Add(lectura.ToUpperInvariant()))
                    return "Esa temporada ya se consultó. Usa el resultado previo.";
                Archivo=null;
                JsonConsulta=null;
            }
            string paso = nombre;
            if (nombre == "buscar_menu" && argumentos.TryGetValue("filtro", out filtro) &&
                string.Equals(filtro as string, "informes", StringComparison.OrdinalIgnoreCase))
                paso = "informes";
            await AntesDePaso(paso);
            if (Integrado && (nombre=="consultar_codigo" || nombre=="criterios_informe"))
            {
                soloReferencias=SoloInterpretar=true;
                string termino=argumentos.TryGetValue(nombre=="consultar_codigo"?"filtro":"campo",out filtro)
                    ? Convert.ToString(filtro).Trim() : "";
                if (!lecturas.Add(nombre+":"+termino.ToLowerInvariant()))
                    return "Esa referencia ya se consultó. Usa el resultado previo o precisa la búsqueda.";
                if (nombre=="consultar_codigo") return await Referencia.Buscar(termino);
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
            if (nombre=="preparar_inventario" || nombre=="preparar_inventario_negativos")
                Recuento=null;
            if (!EsConsulta(nombre)) HuboAccion = true;
            if (nombre == "analizar_catalogo")
            {
                MinimoCatalogo=null;
                OlvidarLote();
            }
            if (nombre == "activar_promociones")
            {
                if (!loteAnterior || !LotePendiente)
                    return "Necesitas un lote de descuentos de una consulta anterior. " +
                        "Usa /promociones y revisa las propuestas en ViraCash.";
                OlvidarLote();
            }
            // La ventana del usuario identifica la talla. El cálculo lo hace el puesto de consulta.
            object talla;
            if (nombre=="stock_zapatos_talla" && argumentos.TryGetValue("talla",out talla) &&
                string.Equals((talla as string ?? "").Trim(),"actual",StringComparison.OrdinalIgnoreCase))
            {
                var visible = await Pedir("viracash/tallaVisible", new {});
                object seleccion;
                if (!visible.TryGetValue("talla",out seleccion) || string.IsNullOrWhiteSpace(seleccion as string))
                    return "¿Qué talla quieres consultar? Selecciona una variante en Ctrl+E o escribe la talla.";
                argumentos = new Mapa(argumentos);
                argumentos["talla"] = seleccion;
            }
            // Las operaciones sobre la lista del usuario pertenecen a la sesión visible.
            var destino = Aislado && nombre != "opciones_suite" &&
                nombre != "preparar_incidencia" && nombre != "proponer_filtro" &&
                nombre != "preparar_tarifas" && nombre != "articulos_sin_familia" &&
                nombre != "preparar_inventario" && nombre != "preparar_inventario_negativos" &&
                nombre != "ventas_tpv_hoy" && nombre != "preparar_listado" && nombre != "proponer_listado" &&
                nombre != "abrir_albaranes" ? puesto : this;
            if (nombre == "recomendar_familia")
                ConsultaFamilia = SoloInterpretar = true;
            if (LecturaConAmbito(nombre))
            {
                object alcance;
                if (argumentos.TryGetValue("ambito",out alcance)) alcanceSql=alcance as string;
                SoloInterpretar=true;
            }
            if (nombre=="consulta_sql") SoloInterpretar=true;
            if (nombre=="consultar_catalogo")
            {
                SoloInterpretar=true;
                alcanceSql="actual";
            }
            var r = await destino.Pedir("tools/call", new { name = nombre,
                arguments = argumentos });
            var contenido = (Mapa)((System.Collections.IList)r["content"])[0];
            string texto = (string)contenido["text"];
            object cuerpo;
            respuestaLocal = r.TryGetValue("structuredContent",out cuerpo) ? cuerpo as Mapa : null;
            if (ViaConsulta=="datos")
            {
                object filas;
                sqlSinFilas=nombre=="consulta_sql" && ((bool)r["isError"] || respuestaLocal==null ||
                    !respuestaLocal.TryGetValue("filas",out filas) || !(filas is System.Collections.IList) ||
                    ((System.Collections.IList)filas).Count==0);
                if (nombre!="consulta_sql" && nombre!="margen2_temporada") JsonConsulta=null;
            }
            if (nombre=="explorar_programa" && !(bool)r["isError"] && respuestaLocal!=null &&
                respuestaLocal.ContainsKey("zona"))
            {
                ultimaExploracion = json.Serialize(respuestaLocal);
                string zona = respuestaLocal["zona"] as string;
                if (zona=="filas" || zona=="datos")
                {
                    zonaLectura=zona;
                    alcanceSql="actual";
                    SoloInterpretar=true;
                    lecturas.Add(json.Serialize(new[]{argumentos["zona"],argumentos["pagina"],argumentos["filtro"]}));
                }
            }
            if (!(bool)r["isError"])
            {
                object datos;
                var meta = r.TryGetValue("_meta", out datos) ? datos as Mapa : null;
                if (nombre=="proponer_listado" && meta!=null &&
                    meta.TryGetValue("listado",out datos) && true.Equals(datos))
                    ListadoPropuesto=new Mapa(argumentos);
                if ((nombre=="proponer_filtro" || nombre=="abrir_albaranes") &&
                    meta!=null && meta.ContainsKey("filtro"))
                {
                    PropuestaFiltro = meta["filtro"] as string;
                    FiltroAplicado = nombre=="abrir_albaranes" && PropuestaFiltro!=null;
                }
                if ((nombre=="preparar_inventario" || nombre=="preparar_inventario_negativos") &&
                    meta!=null && meta.TryGetValue("recuento",out datos) && datos is Mapa)
                {
                    var recuento=(Mapa)datos;
                    string titulo="Recuento-"+recuento["almacen"]+"-"+recuento["codigo"];
                    Archivo = Recuento = await Task.Run(() => new Adjunto(
                        Archivos.Nombre(titulo.TrimEnd('-'),"xlsx"),LibroExcel.Recuento(recuento)));
                    texto+="\nTe adjunto el Excel. Rellena «Cantidad contada» en amarillo. " +
                        "Escribe 0 si no hay unidades y deja en blanco lo pendiente de contar.";
                }
                if (nombre == "pedido_por_ventas")
                {
                    SoloInterpretar = true;
                    if (r.TryGetValue("structuredContent",out datos) && datos is Mapa)
                    {
                        var pedido = (Mapa)datos;
                        bool anterior = object.Equals(pedido["estado"],"sin_propuesta") &&
                            texto.StartsWith("No hay un proveedor activo único para «",StringComparison.Ordinal);
                        if (anterior || object.Equals(pedido["estado"],"elegir_proveedor"))
                        {
                            var tabla = anterior ? await OpcionesAnteriores(destino,argumentos) : pedido;
                            Seleccion = new SeleccionProveedor(argumentos,tabla,anterior);
                            return Seleccion.Mensaje;
                        }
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
                    if (nombre=="analizar_catalogo" && meta!=null &&
                        meta.TryGetValue("catalogo",out datos) && datos is Mapa)
                    {
                        var tabla=(Mapa)datos;
                        var libro=await Task.Run(()=>Archivos.DesdeTabla(tabla));
                        if (libro!=null)
                        {
                            bool parcial=(bool)tabla["parcial"] || (bool)tabla["celdasRecortadas"];
                            Archivo=new Adjunto(parcial ? "Artículos-parcial.xlsx" : "Artículos.xlsx",libro.Datos);
                            texto+=parcial ? "\nExcel parcial en el chat. No representa todo el catálogo." :
                                "\nExcel con todas las coincidencias adjunto en el chat.";
                        }
                    }
                    if (nombre=="ultimo_pedido_compra" && respuestaLocal!=null &&
                        respuestaLocal.ContainsKey("filas"))
                    {
                        texto += LineasCompra(respuestaLocal);
                        var hoja = await Task.Run(()=>Archivos.DesdeTabla(respuestaLocal));
                        if (hoja != null)
                        {
                            Archivo = new Adjunto("Pedido-compra.xlsx",hoja.Datos);
                            texto += "\n\nTe adjunto el Excel con las líneas del pedido.";
                        }
                        return texto;
                    }
                    if (nombre=="comparar_temporadas" && meta!=null &&
                        meta.TryGetValue("temporadas",out datos) && datos is Mapa)
                    {
                        var tabla=(Mapa)datos;
                        string resumen="";
                        var libro=await Task.Run(()=>LibroExcel.CompararTemporadas(tabla,out resumen));
                        texto=resumen;
                        if (libro!=null)
                        {
                            Archivo=new Adjunto("Comparativa-temporadas.xlsx",libro);
                            texto+="\nTe adjunto el Excel con las dos temporadas y la variación por proveedor.";
                        }
                        return texto;
                    }
                    if (nombre=="ranking_ventas" && meta!=null &&
                        meta.TryGetValue("ranking",out datos) && datos is Mapa)
                    {
                        var tabla=(Mapa)datos;
                        string orden=(string)argumentos["agrupacion"];
                        ListadoPropuesto=new Mapa {{"listado","ventas_"+orden},
                            {"periodo",argumentos["periodo"]},{"filtros",""}};
                        string archivo="Mas-vendidos-"+orden.Replace('_','-')+
                            (true.Equals(tabla["parcial"]) ? "-parcial" : "")+".xlsx";
                        Archivo=await Task.Run(()=>new Adjunto(archivo,LibroExcel.RankingVentas(tabla)));
                        texto+="\nTe adjunto el Excel con el detalle y los totales por combinación.";
                    }
                    if (nombre=="totales_tpv" && meta!=null &&
                        meta.TryGetValue("pagosTpv",out datos) && datos is Mapa)
                    {
                        var pagos=(Mapa)datos;
                        if (pagos.ContainsKey("mostrar") && true.Equals(pagos["mostrar"]))
                        {
                            PeriodoPagos=(string)argumentos["periodo"];
                            ListadoPropuesto=new Mapa {{"listado","pagos_tpv"},{"periodo",PeriodoPagos},{"filtros",""}};
                        }
                        if (pagos.ContainsKey("totales"))
                        {
                            Archivo=await Task.Run(() => new Adjunto("Cobros-TPV.xlsx",LibroExcel.PagosTpv(pagos)));
                            texto+="\nTe adjunto el Excel de los cobros.";
                        }
                    }
                    if (nombre == "pedidos_pendientes" && meta != null &&
                        meta.TryGetValue("pedidos", out datos) && datos is string)
                    {
                        AmbitoPedidos = (string)argumentos["ambito"];
                        Archivo = await Task.Run(() => new Adjunto("Pedidos-pendientes.xlsx",
                            LibroExcel.Pedidos((string)datos)));
                        texto += "\nExcel disponible en el chat con códigos de cliente, líneas y existencias.";
                    }
                    if ((nombre == "consulta_sql" && texto.StartsWith("SQL · ")) ||
                        (nombre == "margen2_temporada" && texto.StartsWith("Margen2 por proveedor")))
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
            {
                LotePendiente = texto.Contains("\nLote TPV de ");
                if (Regex.IsMatch(texto,@"^\d+ artículos\b") && argumentos.ContainsKey("stock_minimo"))
                    MinimoCatalogo=Convert.ToDecimal(argumentos["stock_minimo"],System.Globalization.CultureInfo.InvariantCulture);
            }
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
            TutorialSolicitado = null;
            Operacion = null;
            Apertura = null;
            Detener();
            if (puesto != null) puesto.Dispose();
            enviar.Dispose();
            if (servidor != null) servidor.Dispose();
        }
    }
}
