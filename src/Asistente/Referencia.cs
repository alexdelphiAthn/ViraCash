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
            public string Ruta, Rotulos, Metodos;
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
                    if (c.Length != 3 || !Regex.IsMatch(c[0],
                        @"\Asrc/(?:[A-Za-z0-9_]+/)*[A-Za-z0-9_]+\.pas\z")) continue;
                    int coincidencias = Puntos(fila, claves);
                    if (coincidencias == 0) continue;
                    int peso = coincidencias * 10 + Puntos(c[0], claves) * 2;
                    if (c[1].Length > 0)
                    {
                        peso += c[1].Split('|').Max(r => Puntos(r, claves)) * 4;
                        if (c[1].Length < 200) peso++;
                    }
                    lista.Add(new Coincidencia { Ruta = c[0], Puntos = peso,
                        Rotulos = c[1], Metodos = c[2] });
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
            }
            if (!Regex.IsMatch(revision, @"\A[0-9a-f]{40}\z"))
                return texto.ToString() + "Solo índice local.";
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
