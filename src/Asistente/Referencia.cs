using System;
using System.IO;
using System.Linq;
using System.Net.Http;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Globalization;
using System.Collections.Generic;

namespace ViraCash.Asistente
{
    // Búsqueda local. A GitHub solo se solicita un archivo público de la
    // revisión indexada, nunca el texto de la pregunta ni datos de sesión.
    internal static class Referencia
    {
        private static string Normalizar(string s)
        {
            return Regex.Replace(s.ToLowerInvariant().Normalize(NormalizationForm.FormD),
                @"\p{Mn}", "");
        }

        private sealed class Coincidencia
        {
            public string Ruta, Rotulos, Metodos, Llamadas;
            public int Puntos;
        }

        private static int Puntos(string s, string[] palabras)
        {
            string normal = Normalizar(s);
            return palabras.Count(p => normal.Contains(p));
        }

        private static string Mejores(string campo, char sep, string[] claves)
        {
            return string.Join(", ", campo.Split(sep).Select(s => s.Trim())
                .Where(s => s.Length > 0).OrderByDescending(s => Puntos(s, claves))
                .Take(6));
        }

        // Preguntas sobre el origen de un filtro. No interceptar consultas de
        // importes, cambios, pedidos o solicitudes de abrir un listado.
        internal static string CampoInforme(string pregunta)
        {
            string t=Normalizar(pregunta);
            if (t.TrimStart().StartsWith("/") ||
                !Regex.IsMatch(t,@"\b(informe[s]?|listado[s]?|balance[s]?|movimientos? de ventas?|margen ?2|yeti)\b") ||
                !Regex.IsMatch(t,@"\b(lote[s]?|partida[s]?|primera compra|ficha|de donde|que (?:dato|temporada|proveedor|familia)|se basa|toma|utiliza|tiene en cuenta|como filtra)\b") ||
                Regex.IsMatch(t,@"\b(abre|abrir|quiero ver|prepara|preparame|genera|hazme|crea|crear|cambia|modifica|actualiza|dame|cuant[oa]s?|importe|total|excel|pdf|recomiendame)\b"))
                return null;
            var campos=new[]{"temporada","proveedor","familia"}.Where(c=>
                Regex.IsMatch(t,@"\b"+c+(c=="proveedor" ? "(?:es)?" : "s?")+@"\b")).ToArray();
            return campos.Length==1 ? campos[0] : null;
        }

        private static string Rastro(string llamadas, string[] claves)
        {
            var salida=new List<string>();
            foreach (string enlace in llamadas.Split('|').Select(s=>s.Trim()).Where(s=>s.Length>0)
                .OrderByDescending(s=>Puntos(s,claves)).Take(3))
            {
                int fin=enlace.IndexOf(' ',enlace.IndexOf(" -> ",StringComparison.Ordinal)+4);
                if (!enlace.Contains(" -> ") || fin<0)
                {
                    salida.Add(enlace);
                    continue;
                }
                var nombres=enlace.Substring(fin+1).Split(' ').Where(s=>s.Contains("@"))
                    .OrderByDescending(s=>Puntos(s.Split('@')[0],claves)).ToList();
                var parametros=nombres.Where(s=>s.StartsWith("P_")).Take(12);
                var tablas=nombres.Where(s=>s.StartsWith("FZA_") || s.StartsWith("VI_")).Take(8);
                var campos=nombres.Where(s=>!s.StartsWith("P_") && !s.StartsWith("FZA_") &&
                    !s.StartsWith("VI_")).Take(10);
                salida.Add(enlace.Substring(0,fin)+"\nIdentificadores @ línea · "+
                    string.Join(", ",parametros.Concat(tablas).Concat(campos)));
            }
            return string.Join("\n",salida);
        }

        public static async Task<string> Buscar(string filtro, HttpMessageHandler transporte = null)
        {
            if (string.IsNullOrWhiteSpace(filtro) || filtro.Length > 135)
                return "Indica una pantalla, botón o función de ViraCash.";
            var claves = Regex.Split(Normalizar(filtro), "[^a-z0-9_]+")
                .Where(p => p.Length >= 3 && !new[]{"los","las","del","por","una","para","como",
                    "viracash","que","con","donde","hay"}.Contains(p))
                .Distinct().Take(9).ToArray();
            if (claves.Length == 0) return "Indica una función más concreta.";
            var lista = new List<Coincidencia>();
            string revision;
            using (var lector = new StreamReader(typeof(Referencia).Assembly
                .GetManifestResourceStream("IndiceViraCash.tsv"), Encoding.UTF8))
            {
                revision = lector.ReadLine();
                string fila;
                while ((fila = lector.ReadLine()) != null)
                {
                    var c = fila.Split('\t');
                    if ((c.Length != 3 && c.Length != 4) || !Regex.IsMatch(c[0],
                        @"\Asrc/(?:[A-Za-z0-9_]+/)*[A-Za-z0-9_]+\.pas\z")) continue;
                    int coincidencias = Puntos(fila, claves);
                    if (coincidencias == 0) continue;
                    string llamadas=c.Length==4 ? c[3] : "";
                    int peso = coincidencias * 10 + Puntos(c[0], claves) * 2;
                    if (llamadas.Length>0)
                        peso+=Puntos(llamadas,claves)*3+Puntos(c[0],claves)*3;
                    if (c[1].Length > 0)
                    {
                        peso += c[1].Split('|').Max(r => Puntos(r, claves)) * 4;
                        if (c[1].Length < 200) peso++;
                    }
                    lista.Add(new Coincidencia { Ruta = c[0], Puntos = peso,
                        Rotulos = c[1], Metodos = c[2], Llamadas=llamadas });
                }
            }
            if (lista.Count == 0)
                return "Sin coincidencias en el índice. Eso no prueba que falte la función.";
            var mejores = lista.OrderByDescending(c => c.Puntos).Take(4).ToList();
            var texto = new StringBuilder("Referencia de código de ViraCash · " +
                revision.Substring(0, Math.Min(10, revision.Length)) +
                ". Contrasta siempre con la sesión.\n");
            foreach (var c in mejores)
            {
                texto.AppendLine(c.Ruta);
                if (c.Rotulos.Length > 0)
                    texto.AppendLine("Controles · " + Mejores(c.Rotulos, '|', claves));
                texto.AppendLine("Operaciones · " + Mejores(c.Metodos, ' ', claves));
                if (c.Llamadas.Length>0)
                    texto.AppendLine(Rastro(c.Llamadas,claves));
            }
            if (!Regex.IsMatch(revision, @"\A[0-9a-f]{40}\z"))
                return texto.ToString() + "Solo índice local.";
            // El índice de la revisión ya enlaza el adaptador y el modelo SQL.
            // No hace falta descargar de nuevo la unidad para esas llamadas.
            if (mejores[0].Llamadas.Contains(" -> "))
                return texto.ToString()+"Índice de la revisión. Para la regla efectiva usa criterios_informe.";
            string ruta = revision + "/" + mejores[0].Ruta;
            try
            {
                using (var http = new HttpClient(transporte ?? new HttpClientHandler {
                    AllowAutoRedirect = false, UseCookies = false, UseDefaultCredentials = false }))
                {
                    http.Timeout = TimeSpan.FromSeconds(8);
                    http.MaxResponseContentBufferSize = 3500000;
                    var codigo = await http.GetStringAsync(
                        "https://raw.githubusercontent.com/AlexdelphiAthn/viracash/" + ruta);
                    texto.AppendLine("Fuente · https://github.com/AlexdelphiAthn/viracash/blob/" + ruta);
                    // Solo relaciones entre métodos, sin literales ni comentarios.
                    var hallazgos = new List<Coincidencia>();
                    string metodo = "";
                    int linea = 0;
                    foreach (var s in codigo.Split('\n'))
                    {
                        linea++;
                        var cab = Regex.Match(s, @"^(?:procedure|function)\s+([\w.]+)",
                            RegexOptions.IgnoreCase);
                        if (cab.Success) metodo = cab.Groups[1].Value;
                        else if (metodo.Length > 0)
                        {
                            var op = Regex.Match(s, @"^\s*(?:Result\s*:=\s*)?([a-zA-Z][\w.]{5,90})\s*\(");
                            if (!op.Success) continue;
                            string llamada = op.Groups[1].Value;
                            int puntos = Puntos(metodo + " " + llamada, claves);
                            if (puntos > 0) hallazgos.Add(new Coincidencia {Puntos = puntos,
                                Ruta = "L" + linea + " " + metodo + " → " + llamada});
                        }
                        if (s.TrimEnd() == "end;") metodo = "";
                    }
                    foreach (var h in hallazgos.OrderByDescending(x => x.Puntos).Take(8))
                        texto.AppendLine(h.Ruta);
                }
            }
            catch (HttpRequestException) { texto.AppendLine("GitHub no disponible. Solo índice local."); }
            catch (TaskCanceledException) { texto.AppendLine("Tiempo agotado. Solo índice local."); }
            return texto.ToString();
        }
    }
}
