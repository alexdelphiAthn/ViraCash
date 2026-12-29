using System;
using System.Collections.Generic;
using System.Globalization;
using System.Net;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Text;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using Mapa = System.Collections.Generic.Dictionary<string, object>;

namespace ViraCash.Asistente
{
    internal sealed class Conversacion : IDisposable
    {
        private readonly ClienteMcp mcp;
        private readonly JavaScriptSerializer json = new JavaScriptSerializer();
        private readonly List<object> historial = new List<object>();
        private readonly HttpClient http;
        private string clave;
        private readonly PerfilIA perfil;
        public void UsarClave(string temporal) { clave = temporal; }
        public void Desconectar() { clave = perfil.Clave; Limpiar(); }
        public bool Configurado { get { return !string.IsNullOrWhiteSpace(clave); } }

        public Conversacion(ClienteMcp cliente, HttpMessageHandler transporte,
            PerfilIA configuracion)
        {
            mcp = cliente;
            perfil = configuracion;
            clave = perfil.Clave;
            http = new HttpClient(transporte);
            http.Timeout = TimeSpan.FromSeconds(75);
        }

        public void Limpiar() { historial.Clear(); mcp.OlvidarLote(); }
        public void Dispose() { http.Dispose(); }

        public string Ayuda()
        {
            return (mcp.Aislado ? "Segunda instancia · /pantalla muestra la ficha o " +
                "los botones de un aviso. /pulsar id permite revisarlo aquí. " +
                "Tu escritorio se mantiene separado.\n\n" : "") +
                "Ejemplos de cálculo local\n\n" +
                "/margen 60 121 21\nCoste neto, PVP e IVA en %.\n\n" +
                "/precio 60 40 21\nCoste neto, margen deseado e IVA en %.\n\n" +
                "/descuento 150 10\nPrecio y descuento en %." +
                "\n\n/contazam diario\n/nominazam mantenimientos" +
                (mcp.Aislado ? "" : "\n/activar programa id") +
                (mcp.Integrado ? "\n\n/promociones 10 3 30\nCatálogo completo. Mínimo 10 de stock, " +
                "máximo 3 vendidos en 30 días. Puedes cambiar las tres cifras." +
                "\n/activar_promociones  ·  Revisa y activa juntas las campañas del último análisis." +
                "\n\n/articulo  ·  Stock, precio y ventas de la variante seleccionada" +
                "\n/menu filtro  ·  /abrir id\n/pantalla filtro  ·  /pulsar id" +
                "\n/columnas filtro  ·  /resumen id\n/escribir id texto\n/consultoria filtro\n/rotulo id campo zona texto" +
                "\n/informe filtro  ·  /titulo id texto\n/excel B2 numero 125,50" +
                (mcp.Aislado ? "" : "\n/promocion 3 2 100 Rebajas de enero") +
                "\n\n/seleccion\nCuenta las líneas marcadas.\n\n" +
                "/proponer 5\nPropone un 5 % en la selección de tarifas. " +
                (mcp.Aislado ? "Requiere confirmación en el chat." :
                "Requiere confirmación en ViraCash.") :
                "\n\nAbre el chat desde ViraCash para usar la selección de tarifas.");
        }

        private static readonly Dictionary<string,string> Ordenes =
            new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase) {
                {"/articulo","analizar_articulo"}, {"/artículo","analizar_articulo"},
                {"/menu","buscar_menu filtro"}, {"/abrir","abrir_menu id"},
                {"/columnas","columnas_visibles filtro"}, {"/resumen","resumir_columna id"},
                {"/pantalla","ver_pantalla filtro"}, {"/pulsar","pulsar_control id"},
                {"/escribir","escribir_campo id texto"},
                {"/consultoria","ver_consultoria filtro"},
                {"/rotulo","rotulo_consultoria id campo zona texto"},
                {"/informe","ver_informe filtro"}, {"/titulo","editar_informe id texto"},
                {"/excel","editar_excel celda tipo valor"},
                {"/promocion","nueva_promocion lleva paga porcentaje nombre"},
                {"/contazam","opciones_suite filtro"}, {"/nominazam","opciones_suite filtro"},
                {"/activar","accion_suite programa id"}
            };

        private async Task<string> Comando(string[] partes)
        {
            string orden;
            if (Ordenes.TryGetValue(partes[0], out orden))
            {
                string[] campos = orden.Split(' ');
                if (campos.Length == 1 && partes.Length != 1)
                    return "Selecciona la variante en Artículos y usa /articulo sin argumentos.";
                var datos = new Mapa();
                if (campos[0] == "opciones_suite") datos.Add("programa", partes[0].Substring(1));
                for (int i = 1; i < campos.Length; i++)
                {
                    if (i >= partes.Length && campos[i] != "filtro")
                        return "Uso: " + partes[0] + " " + string.Join(" ", campos, 1, campos.Length-1);
                    string valor = i == campos.Length-1 ?
                        string.Join(" ", partes, i, partes.Length-i) : partes[i];
                    datos.Add(campos[i], valor);
                }
                return await mcp.Invocar(campos[0], datos);
            }
            string nombre;
            string[] claves;
            switch (partes[0].ToLowerInvariant())
            {
                case "/margen":
                    nombre = "calcular_margen";
                    claves = new [] {"coste","precio","iva"}; break;
                case "/precio":
                    nombre = "precio_objetivo";
                    claves = new [] {"coste","margen","iva"}; break;
                case "/descuento":
                    nombre = "simular_descuento";
                    claves = new [] {"precio","porcentaje"}; break;
                case "/activar_promociones":
                    nombre = "activar_promociones";
                    claves = new string[0]; break;
                case "/promociones":
                    nombre = "analizar_catalogo";
                    claves = new [] {"stock_minimo","ventas_maximas","dias"};
                    if (partes.Length == 1) partes = new [] {partes[0],"10","3","30"};
                    if (partes.Length != 4)
                        return "Uso: /promociones stock_mínimo ventas_máximas días";
                    break;
                case "/seleccion":
                case "/selección":
                    nombre = "consultar_seleccion";
                    claves = new string[0]; break;
                case "/proponer":
                    nombre = "proponer_descuento";
                    claves = new [] {"porcentaje"}; break;
                default: return Ayuda();
            }
            if (partes.Length != claves.Length + 1) return Ayuda();
            var argumentos = new Mapa();
            for (int i = 0; i < claves.Length; i++)
            {
                decimal n;
                string dato = partes[i+1].TrimEnd('%').Replace(',', '.');
                if (!decimal.TryParse(dato, NumberStyles.AllowDecimalPoint,
                    CultureInfo.InvariantCulture, out n)) return Ayuda();
                argumentos.Add(claves[i], n);
            }
            return await mcp.Invocar(nombre, argumentos);
        }

        public async Task<string> Responder(string texto, bool usarIA)
        {
            mcp.IniciarTurno();
            if (texto.StartsWith("/", StringComparison.Ordinal))
                return await Comando(texto.Split((char[])null,
                    StringSplitOptions.RemoveEmptyEntries));
            if (!usarIA || !Configurado)
                return "Para hablar en lenguaje natural activa " + perfil.Proveedor + ". " +
                    "En modo local puedes usar /ayuda o probar /margen 60 121 21.";
            var entrada = new List<object>(historial);
            entrada.Add(new {role="user",content=texto});
            string respuesta;
            try
            {
                respuesta = perfil.Claude ? await ConsultarClaude(entrada)
                    : await Consultar(entrada);
            }
            catch (HttpRequestException fallo)
            {
                return ErrorDeConexion(fallo);
            }
            historial.Add(new {role="user",content=texto});
            historial.Add(new {role="assistant",content=mcp.HuboAccion ?
                "Se solicitó una acción local. Verifica el resultado con el usuario." : respuesta});
            if (historial.Count > 8) historial.RemoveRange(0, 2);
            return respuesta;
        }

        private static string Manual()
        {
            var ensamblado = typeof(Conversacion).Assembly;
            using (var lector = new System.IO.StreamReader(
                ensamblado.GetManifestResourceStream("MANUAL_IA.md"), Encoding.UTF8))
                return lector.ReadToEnd();
        }

        private readonly string manual = Manual();
        private string Instrucciones
        {
            get
            {
                return manual + (mcp.Aislado ?
                    "\nModo actual: segunda instancia aislada. Tus herramientas de ViraCash " +
                    "solo ven tus propias fichas. El usuario está en otro escritorio. " +
                    "Las confirmaciones se revisan en el chat. Las acciones de otras " +
                    "aplicaciones y el alta manual de promociones están desactivadas." :
                    "\nModo actual: escritorio habitual.") + (mcp.LotePendiente ?
                    "\nHay una propuesta local de segunda unidad pendiente de confirmación." :
                    "\nSin lote pendiente de confirmación.");
            }
        }

        // Nunca mostrar la excepción completa ni el cuerpo de error de una
        // API. Pueden incluir credenciales o fragmentos de la consulta.
        private string ErrorDeConexion(HttpRequestException fallo)
        {
            string inicio = "Fallo de conexión con " + perfil.Proveedor + ". ";
            for (Exception e = fallo; e != null; e = e.InnerException)
            {
                var web = e as WebException;
                if (web != null)
                {
                    switch (web.Status)
                    {
                        case WebExceptionStatus.TrustFailure:
                            return inicio + "Windows no confía en el certificado HTTPS. " +
                                "Revisa la fecha del equipo y el certificado con soporte.";
                        case WebExceptionStatus.SecureChannelFailure:
                            return inicio + "No se pudo negociar TLS. Revisa las actualizaciones " +
                                "de Windows y .NET Framework y la configuración del proxy.";
                        case WebExceptionStatus.NameResolutionFailure:
                            return inicio + "No se pudo resolver el servidor. Revisa la dirección y el DNS.";
                        case WebExceptionStatus.ProxyNameResolutionFailure:
                            return inicio + "No se pudo localizar el proxy de Windows.";
                        case WebExceptionStatus.Timeout:
                            return inicio + "Tiempo de espera agotado.";
                        case WebExceptionStatus.ConnectFailure:
                            return inicio + "Revisa la conexión a Internet, el proxy y el cortafuegos.";
                    }
                }
                if (e is System.Security.Authentication.AuthenticationException)
                    return inicio + "No se pudo validar la conexión segura TLS.";
            }
            return inicio + "Se interrumpió la comunicación. Comprueba el estado de la " +
                "operación antes de repetirla.";
        }

        private async Task<string> ErrorHttp(HttpResponseMessage r)
        {
            string inicio = perfil.Proveedor + " (HTTP " + (int)r.StatusCode + "). ";
            if (r.StatusCode == HttpStatusCode.Unauthorized)
                return inicio + "Autenticación rechazada. Revisa la clave API y el proyecto.";
            if (r.StatusCode == HttpStatusCode.Forbidden)
                return inicio + "Acceso denegado. Revisa los permisos del proyecto y del modelo.";
            if (r.StatusCode == HttpStatusCode.ProxyAuthenticationRequired)
                return inicio + "El proxy de la red requiere autenticación.";
            if (r.StatusCode == HttpStatusCode.NotFound)
                return inicio + "Comprueba la dirección de la API y el acceso al modelo " + perfil.Modelo + ".";
            if ((int)r.StatusCode == 429)
            {
                string motivo = r.Content == null ? "" : MotivoLimite(await r.Content.ReadAsStringAsync());
                if (motivo == "credit_balance_exhausted")
                    return inicio + "Se ha agotado el saldo de la API. Revisa la facturación de la cuenta del proyecto.";
                if (motivo == "insufficient_quota" || motivo == "billing_hard_limit_reached")
                    return inicio + "Cuota insuficiente. Revisa la facturación y el límite de gasto del proyecto.";
                if (motivo == "rate_limit_exceeded" || motivo == "rate_limit_error" || motivo == "slow_down")
                    return inicio + "Demasiadas solicitudes en poco tiempo. Espera antes de volver a intentarlo.";
                return inicio + "Se ha alcanzado un límite de uso. Revisa la cuota y la frecuencia de solicitudes.";
            }
            if ((int)r.StatusCode >= 500)
                return inicio + "El servicio ha devuelto un error. Comprueba la última operación antes de reintentar.";
            return inicio + "Revisa la dirección, el modelo y los parámetros de la petición.";
        }

        private string MotivoLimite(string cuerpo)
        {
            if (string.IsNullOrEmpty(cuerpo) || cuerpo.Length > 16384) return "";
            Mapa datos;
            try { datos = json.DeserializeObject(cuerpo) as Mapa; }
            catch (ArgumentException) { return ""; }
            catch (InvalidOperationException) { return ""; }
            object valor;
            if (datos == null || !datos.TryGetValue("error", out valor)) return "";
            var error = valor as Mapa;
            if (error == null) return "";
            if (error.TryGetValue("code", out valor) && valor is string)
                return (string)valor;
            return error.TryGetValue("type", out valor) ? valor as string : "";
        }

        private async Task<string> ConsultarClaude(List<object> entrada)
        {
            for (int paso = 0; paso < 4; paso++)
            {
                var datos = new { model = perfil.Modelo, max_tokens = 1800,
                    system = Instrucciones, messages = entrada, tools = mcp.FuncionesClaude,
                    tool_choice = new { type = "auto", disable_parallel_tool_use = true } };
                using (var solicitud = new HttpRequestMessage(HttpMethod.Post, perfil.Direccion))
                {
                    solicitud.Headers.Add("x-api-key", clave);
                    solicitud.Headers.Add("anthropic-version", "2023-06-01");
                    solicitud.Content = new StringContent(json.Serialize(datos),
                        Encoding.UTF8, "application/json");
                    using (var r = await http.SendAsync(solicitud))
                    {
                        if (!r.IsSuccessStatusCode) return await ErrorHttp(r);
                        var salida = json.Deserialize<Mapa>(await r.Content.ReadAsStringAsync());
                        string motivo = (string)salida["stop_reason"];
                        if (motivo != "end_turn" && motivo != "tool_use")
                            return "La respuesta quedó incompleta. Revisa la consulta.";
                        var texto = new StringBuilder();
                        Mapa llamada = null;
                        foreach (Mapa bloque in (System.Collections.IList)salida["content"])
                        {
                            if ((string)bloque["type"] == "text") texto.Append(bloque["text"]);
                            if ((string)bloque["type"] == "tool_use")
                            {
                                if (llamada != null) return "Solicita una operación cada vez.";
                                llamada = bloque;
                            }
                        }
                        if (llamada == null)
                            return texto.Length > 0 ? texto.ToString() : "Sin respuesta de Claude.";
                        if (motivo != "tool_use" || !llamada.ContainsKey("id"))
                            return "No se pudo validar la operación.";
                        string nombre = (string)llamada["name"];
                        string resultado = await mcp.Invocar(nombre, (Mapa)llamada["input"]);
                        if (!mcp.EsConsulta(nombre)) return resultado;
                        entrada.Add(new {role="assistant",content=salida["content"]});
                        entrada.Add(new {role="user",content=new[] {
                            new {type="tool_result",tool_use_id=llamada["id"],content=resultado}
                        }});
                    }
                }
            }
            return "Se alcanzó el límite de pasos de esta consulta.";
        }

        private async Task<string> Consultar(List<object> entrada)
        {
            for (int paso = 0; paso < 4; paso++)
            {
                var datos = new Mapa {
                    {"model", perfil.Modelo}, {"store", false},
                    {"instructions", Instrucciones}, {"input", entrada},
                    {"tools", mcp.Funciones}, {"parallel_tool_calls", false},
                    {"max_output_tokens", 1800}
                };
                if (perfil.Modelo == "gpt-6.2-sol")
                    datos.Add("reasoning", new {effort = "low"});
                var destino = perfil.Direccion;
                using (var solicitud = new HttpRequestMessage(HttpMethod.Post, destino))
                {
                    solicitud.Headers.Authorization =
                        new AuthenticationHeaderValue("Bearer", clave);
                    solicitud.Content = new StringContent(json.Serialize(datos),
                        Encoding.UTF8, "application/json");
                    using (var r = await http.SendAsync(solicitud))
                    {
                        if (!r.IsSuccessStatusCode) return await ErrorHttp(r);
                        var salida = json.Deserialize<Mapa>(
                            await r.Content.ReadAsStringAsync());
                        if ((string)salida["status"] != "completed")
                            return "La respuesta quedó incompleta. Prueba algo más concreto.";
                        bool llamada = false;
                        var texto = new StringBuilder();
                        foreach (Mapa item in (System.Collections.IList)salida["output"])
                        {
                            entrada.Add(item);
                            if ((string)item["type"] == "function_call")
                            {
                                string nombre = (string)item["name"];
                                var argumentos = json.Deserialize<Mapa>(
                                    (string)item["arguments"]);
                                string resultado = await mcp.Invocar(nombre, argumentos);
                                // La decisión y el resultado de escritura se quedan
                                // en ViraCash. No se repiten ni se envían a la API.
                                if (!mcp.EsConsulta(nombre)) return resultado;
                                entrada.Add(new { type = "function_call_output",
                                    call_id = item["call_id"], output = resultado });
                                llamada = true;
                            }
                            else if ((string)item["type"] == "message")
                            {
                                foreach (Mapa parte in (System.Collections.IList)item["content"])
                                {
                                    if (parte.ContainsKey("text")) texto.Append(parte["text"]);
                                    if (parte.ContainsKey("refusal")) texto.Append(parte["refusal"]);
                                }
                            }
                        }
                        if (!llamada)
                            return texto.Length > 0 ? texto.ToString() :
                                "No he podido interpretar la respuesta.";
                    }
                }
            }
            return "Se alcanzó el límite de pasos de esta consulta.";
        }
    }
}
