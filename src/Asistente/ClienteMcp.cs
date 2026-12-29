using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Text;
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
        private readonly object bloqueo = new object();
        private TaskCompletionSource<Mapa> pendiente;
        private readonly HashSet<string> consultas = new HashSet<string>();
        public bool HuboAccion;
        public bool LotePendiente {get; private set;}
        private bool loteAnterior;

        public void IniciarTurno()
        {
            HuboAccion = false;
            loteAnterior = LotePendiente;
        }

        public void OlvidarLote()
        {
            LotePendiente = false;
            loteAnterior = false;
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
                        r.TryGetValue("method", out metodo) &&
                        object.Equals(metodo, "notifications/viracash/mostrar"))
                    {
                        var mostrar = MostrarSolicitado;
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
                if ((Aislado && (string)t["name"] != "opciones_suite") ||
                    (trabajador && (string)t["name"] == "nueva_promocion")) continue;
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
            }
        }

        public async Task<string> Invocar(string nombre, Mapa argumentos)
        {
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
            // Nunca se vuelve a intentar una orden del puesto en la sesión visible.
            var destino = Aislado && nombre != "opciones_suite" ? puesto : this;
            var r = await destino.Pedir("tools/call", new { name = nombre,
                arguments = argumentos });
            var contenido = (Mapa)((System.Collections.IList)r["content"])[0];
            string texto = (string)contenido["text"];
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
            if (puesto != null) puesto.Dispose();
            enviar.Dispose();
            if (servidor != null) servidor.Dispose();
        }
    }
}
