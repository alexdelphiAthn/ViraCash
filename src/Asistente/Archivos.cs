using System;
using System.IO;
using System.IO.Compression;
using System.Text;
using System.Text.RegularExpressions;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Security;
using System.Web.Script.Serialization;

namespace ViraCash.Asistente
{
    internal static class Archivos
    {
        public static string Nombre(string etiqueta, string formato)
        {
            string s = Regex.Replace(etiqueta ?? "", @"[^\p{L}\p{N} _()-]", "_").Trim();
            if (s.Length > 75) s=s.Substring(0,75);
            if (s=="" || Regex.IsMatch(s, @"^(CON|AUX|NUL|PRN|COM\d|LPT\d)$", RegexOptions.IgnoreCase))
                s="ViraCash";
            return s + "." + formato;
        }

        public static Adjunto Comprimir(IList<Adjunto> adjuntos)
        {
            using (var memoria = new MemoryStream())
            {
                using (var zip = new ZipArchive(memoria,ZipArchiveMode.Create,true))
                {
                    int i=0;
                    foreach (var a in adjuntos)
                    {
                        using (var destino = zip.CreateEntry(++i+"_"+a.Nombre).Open())
                            destino.Write(a.Datos,0,a.Datos.Length);
                    }
                }
                return new Adjunto("Adjuntos.zip",memoria.ToArray());
            }
        }

        private static byte[] Word(string titulo, string contenido)
        {
            using (var memoria = new MemoryStream())
            {
                using (var zip = new ZipArchive(memoria,ZipArchiveMode.Create,true))
                {
                    LibroExcel.Parte(zip,"[Content_Types].xml",
                        "<Types xmlns='http://schemas.openxmlformats.org/package/2006/content-types'>" +
                        "<Default Extension='rels' ContentType='application/vnd.openxmlformats-package.relationships+xml'/>" +
                        "<Override PartName='/word/document.xml' ContentType='application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml'/></Types>");
                    LibroExcel.Parte(zip,"_rels/.rels",
                        "<Relationships xmlns='http://schemas.openxmlformats.org/package/2006/relationships'>" +
                        "<Relationship Id='rId1' Type='http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument' Target='word/document.xml'/></Relationships>");
                    var texto = new StringBuilder("<w:document xmlns:w='http://schemas.openxmlformats.org/wordprocessingml/2006/main'><w:body>");
                    texto.Append("<w:p><w:r><w:rPr><w:b/><w:color w:val='086C54'/><w:sz w:val='34'/></w:rPr><w:t>" +
                        SecurityElement.Escape(titulo) + "</w:t></w:r></w:p>");
                    foreach (string linea in contenido.Replace("\r","").Split('\n'))
                        texto.Append("<w:p><w:r><w:t xml:space='preserve'>" +
                            SecurityElement.Escape(LibroExcel.Limpiar(linea)) + "</w:t></w:r></w:p>");
                    LibroExcel.Parte(zip,"word/document.xml",texto.Append("</w:body></w:document>").ToString());
                }
                return memoria.ToArray();
            }
        }

        // Las fórmulas procedentes de texto externo se conservan como texto.
        private static string Csv(string s)
        {
            if (Regex.IsMatch(s,@"^\s*[=+@-]") && !Regex.IsMatch(s,@"^-?\d+([.,]\d+)?$")) s="'"+s;
            return "\"" + s.Replace("\"","\"\"") + "\"";
        }

        public static Adjunto Generar(string nombre, string formato, string contenido)
        {
            if (string.IsNullOrWhiteSpace(contenido) || contenido.Length>500000)
                throw new InvalidDataException("Contenido vacío o demasiado largo.");
            string fichero = Nombre(nombre,formato);
            string titulo = Path.GetFileNameWithoutExtension(fichero);
            byte[] datos;
            switch (formato)
            {
                case "xlsx":
                case "csv":
                case "tsv":
                    var filas = new JavaScriptSerializer().Deserialize<object[][]>(contenido);
                    if (filas==null || filas.Length<1 || filas.Length>25000 || filas[0]==null ||
                        filas[0].Length==0 || filas[0].Length>256 ||
                        filas.Any(f => f==null || f.Length!=filas[0].Length ||
                            f.Any(c => c!=null && !(c is string) && !(c is bool) &&
                                !(c is decimal) && !(c is double) && !(c is int) && !(c is long))))
                        throw new InvalidDataException("La tabla no es rectangular.");
                    if (formato=="xlsx")
                    {
                        var hoja=new LibroExcel.Hoja("Datos",titulo,
                            filas[0].Select(c=>Convert.ToString(c)).ToArray());
                        hoja.Filas.AddRange(filas.Skip(1));
                        datos=LibroExcel.Crear(hoja);
                    }
                    else
                    {
                        string sep=formato=="csv" ? ";" : "\t";
                        string texto=string.Join("\r\n",filas.Select(f => string.Join(sep,
                            f.Select(c=> Csv(Convert.ToString(c,CultureInfo.GetCultureInfo("es-ES")))))));
                        datos=Encoding.UTF8.GetBytes("\uFEFF"+texto+"\r\n");
                    }
                    break;
                case "docx": datos=Word(titulo,contenido); break;
                case "json":
                    new JavaScriptSerializer().DeserializeObject(contenido);
                    datos=Encoding.UTF8.GetBytes(contenido); break;
                case "txt": case "md": case "xml":
                    datos=Encoding.UTF8.GetBytes(contenido); break;
                default: throw new InvalidDataException("Formato no disponible.");
            }
            return new Adjunto(fichero,datos);
        }

        public static Adjunto DesdeTabla(Dictionary<string,object> tabla)
        {
            var filas=(System.Collections.IList)tabla["filas"];
            if (filas.Count==0) return null;
            bool parcial=(bool)tabla["parcial"] || (bool)tabla["celdasRecortadas"];
            var columnas=((System.Collections.IList)tabla["columnas"]).Cast<string>().ToArray();
            var hoja=new LibroExcel.Hoja("Consulta",
                (parcial ? "Extracto parcial · " : "")+(string)tabla["alcance"],columnas);
            foreach (System.Collections.IList fila in filas)
            {
                if (fila.Count!=columnas.Length) throw new InvalidDataException("Columnas incorrectas.");
                hoja.Filas.Add(fila.Cast<object>().ToArray());
            }
            return new Adjunto(parcial ? "Consulta-parcial.xlsx" : "Consulta.xlsx",LibroExcel.Crear(hoja));
        }

        public static Adjunto DesdeSql(string texto)
        {
            string[] filas=texto.Replace("\r","").Split('\n');
            if (filas.Length < 3 || filas[2]=="Sin filas.") return null;
            bool parcial=filas.Last().StartsWith("Resultado parcial");
            var hoja=new LibroExcel.Hoja("Consulta",parcial ? "Extracto parcial · "+filas[0] : filas[0],
                filas[1].Split(new[]{" | "},StringSplitOptions.None));
            foreach(string fila in filas.Skip(2).Take(filas.Length-(parcial ? 3 : 2)))
            {
                var c=fila.Split(new[]{" | "},StringSplitOptions.None);
                if(c.Length!=hoja.Filas[0].Length) return null;
                hoja.Filas.Add(c.Select(v=>{
                    decimal n;
                    if (Regex.IsMatch(v,@"^-?(0|[1-9][0-9]*)\.\d+$") &&
                        decimal.TryParse(v,NumberStyles.Float,CultureInfo.InvariantCulture,out n)) return (object)n;
                    return v;
                }).ToArray());
            }
            return new Adjunto(parcial ? "Consulta-parcial.xlsx" : "Consulta.xlsx",LibroExcel.Crear(hoja));
        }
    }
}
