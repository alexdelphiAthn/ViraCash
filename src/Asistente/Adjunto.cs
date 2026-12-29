using System;
using System.IO;
using System.IO.Compression;
using System.Text;
using System.Xml;
using System.Xml.Linq;
using System.Linq;
using System.Collections.Generic;
using System.Globalization;
using System.Text.RegularExpressions;

namespace ViraCash.Asistente
{
    internal sealed class Adjunto
    {
        public readonly string Nombre;
        public readonly byte[] Datos;
        public string Extension { get { return Path.GetExtension(Nombre).ToLowerInvariant(); } }
        public string Etiqueta { get { return Nombre + " · " + Math.Ceiling(Datos.Length/1024.0) + " KB"; } }
        public const int MaxBytes = 10*1024*1024;
        private const int MaxTexto = 60000;

        public Adjunto(string nombre, byte[] datos)
        {
            Nombre = Path.GetFileName(nombre);
            Datos = datos;
        }

        public static Adjunto Leer(string ruta)
        {
            if (!File.Exists(ruta) || ruta.StartsWith(@"\\.\") || ruta.StartsWith(@"\\?\"))
                throw new InvalidDataException("Selecciona un archivo.");
            using (var archivo = File.Open(ruta, FileMode.Open, FileAccess.Read, FileShare.Read))
            {
                if (archivo.Length > MaxBytes)
                    throw new InvalidDataException("Elige archivos de hasta 10 MB cada uno.");
                using (var lector = new BinaryReader(archivo))
                    return new Adjunto(ruta, lector.ReadBytes((int)archivo.Length));
            }
        }

        // Las rutas de cada parte se resuelven únicamente dentro del paquete.
        private static XElement Xml(ZipArchive zip, string nombre)
        {
            var parte = zip.GetEntry(nombre);
            if (parte == null || parte.Length > 16000000)
                throw new InvalidDataException("No se puede leer esta parte del documento.");
            var conf = new XmlReaderSettings { DtdProcessing=DtdProcessing.Prohibit,
                XmlResolver=null, MaxCharactersInDocument=16000000 };
            using (var s = parte.Open())
            using (var lector = XmlReader.Create(s,conf)) return XElement.Load(lector);
        }

        private static bool Oculto(XElement e)
        {
            string x = (string)e.Attribute("hidden");
            return x=="1" || x=="true";
        }

        private static string ContenidoExcel(ZipArchive zip)
        {
            var salida = new StringBuilder();
            var libro = Xml(zip,"xl/workbook.xml");
            XNamespace ns = libro.Name.Namespace;
            var rels = Xml(zip,"xl/_rels/workbook.xml.rels").Elements()
                .Where(e => (string)e.Attribute("TargetMode") != "External")
                .ToDictionary(e => (string)e.Attribute("Id"),e => (string)e.Attribute("Target"));
            string[] cadenas = new string[0];
            if (zip.GetEntry("xl/sharedStrings.xml")!=null)
                cadenas = Xml(zip,"xl/sharedStrings.xml").Elements(ns+"si")
                    .Select(x => string.Concat(x.Descendants(ns+"t").Select(t => t.Value))).ToArray();
            int[] formatos = new int[0];
            int desfase = libro.Elements(ns+"workbookPr").Any(e =>
                new[]{"1","true"}.Contains((string)e.Attribute("date1904"))) ? 1462 : 0;
            var fechas = new HashSet<int>();
            if (zip.GetEntry("xl/styles.xml") != null)
            {
                var estilos = Xml(zip,"xl/styles.xml");
                formatos = estilos.Elements(ns+"cellXfs").Elements(ns+"xf")
                    .Select(x => (int?)x.Attribute("numFmtId") ?? 0).ToArray();
                foreach (var f in estilos.Descendants(ns+"numFmt"))
                    if (Regex.IsMatch((string)f.Attribute("formatCode") ?? "", "(yy|dd)", RegexOptions.IgnoreCase))
                        fechas.Add((int)f.Attribute("numFmtId"));
            }
            foreach (var hoja in libro.Descendants(ns+"sheet"))
            {
                string estado = (string)hoja.Attribute("state");
                if (estado != null && estado != "visible") continue;
                string ruta;
                var id = hoja.Attributes().FirstOrDefault(a => a.Name.LocalName == "id");
                if (id == null || !rels.TryGetValue(id.Value,out ruta)) continue;
                ruta = ruta.StartsWith("/") ? ruta.TrimStart('/') : "xl/" + ruta;
                if (!ruta.StartsWith("xl/worksheets/",StringComparison.Ordinal) || ruta.Contains("..")) continue;
                var xml = Xml(zip,ruta);
                salida.AppendLine("Hoja " + (string)hoja.Attribute("name"));
                var ocultas = xml.Descendants(ns+"col").Where(Oculto).ToArray();
                foreach (var fila in xml.Descendants(ns+"row"))
                {
                    if (Oculto(fila)) continue;
                    foreach (var celda in fila.Elements(ns+"c"))
                    {
                        string pos = (string)celda.Attribute("r") ?? "";
                        int col = 0;
                        foreach (char letra in pos.TakeWhile(char.IsLetter)) col=col*26 + letra-'A'+1;
                        if (ocultas.Any(x => col >= (int)x.Attribute("min") && col <= (int)x.Attribute("max"))) continue;
                        string t=(string)celda.Attribute("t");
                        string v=(string)celda.Element(ns+"v") ?? "";
                        int i;
                        if (t=="s" && int.TryParse(v,out i) && i>=0 && i<cadenas.Length) v=cadenas[i];
                        else if (t=="inlineStr") v=string.Concat(celda.Descendants(ns+"t").Select(x => x.Value));
                        else if (t=="b") v = v=="1" ? "Sí" : "No";
                        else if (t==null || t=="n")
                        {
                            int estilo=(int?)celda.Attribute("s") ?? 0;
                            int formato=estilo>=0 && estilo<formatos.Length ? formatos[estilo] : 0;
                            double fecha;
                            if (((formato>=14 && formato<=22) || fechas.Contains(formato)) &&
                                double.TryParse(v,NumberStyles.Float,CultureInfo.InvariantCulture,out fecha) &&
                                fecha>0 && fecha<2957000)
                                v=DateTime.FromOADate(fecha+desfase).ToString("yyyy-MM-dd HH:mm");
                        }
                        if (v=="" && celda.Element(ns+"f")!=null) v="[fórmula sin resultado guardado]";
                        if (v=="") continue;
                        salida.Append(pos).Append("=").Append(v).Append('\t');
                        if (salida.Length>MaxTexto) return salida.ToString();
                    }
                    salida.AppendLine();
                    if (salida.Length>MaxTexto) return salida.ToString();
                }
            }
            return salida.ToString();
        }

        public string Texto()
        {
            string texto;
            if (Extension==".xlsx" || Extension==".xlsm" || Extension==".docx" ||
                Extension==".pptx" || Extension==".odt" || Extension==".zip")
            {
                using (var zip = new ZipArchive(new MemoryStream(Datos),ZipArchiveMode.Read))
                {
                    if (zip.Entries.Count > 4096 ||
                        zip.Entries.Sum(e => (double)e.Length)>50000000)
                        throw new InvalidDataException("El documento descomprimido es demasiado grande.");
                    if (Extension==".zip")
                        texto="Solo índice del ZIP\n"+string.Join("\n",zip.Entries.Take(250).Select(e => e.FullName));
                    else if (Extension==".xlsx" || Extension==".xlsm") texto=ContenidoExcel(zip);
                    else
                    {
                        var partes = Extension==".pptx" ? zip.Entries.Where(e => Regex.IsMatch(e.FullName,
                            @"^ppt/slides/slide[0-9]+\.xml$")).Select(e => e.FullName).ToArray() :
                            new[]{Extension==".odt" ? "content.xml" : "word/document.xml"};
                        texto=string.Join("\n",partes.SelectMany(p => Xml(zip,p).Descendants()
                            .Where(e => e.Name.LocalName=="p").Select(e => e.Value)));
                    }
                }
            }
            else
            {
                using (var lector = new StreamReader(new MemoryStream(Datos),Encoding.UTF8,true))
                    texto=lector.ReadToEnd();
                if (texto.Contains("\0")) throw new InvalidDataException("El archivo no es texto legible.");
                if (texto.Contains("\uFFFD")) texto=Encoding.GetEncoding(1252).GetString(Datos);
            }
            return texto.Length<=MaxTexto ? texto : texto.Substring(0,MaxTexto) +
                "\n[Extracto parcial. No extrapoles ni afirmes haber leído todo el documento.]";
        }

        private static readonly Dictionary<string,string> Tipos = new Dictionary<string,string> {
            {".pdf","application/pdf"},{".jpg","image/jpeg"},{".jpeg","image/jpeg"},
            {".png","image/png"},{".webp","image/webp"},{".gif","image/gif"},
            {".xls","application/vnd.ms-excel"},{".ppt","application/vnd.ms-powerpoint"},
            {".doc","application/msword"},{".rtf","application/rtf"}
        };

        public string Modo(bool claude)
        {
            if (Tipos.ContainsKey(Extension))
                return !claude || Extension==".pdf" || Tipos[Extension].StartsWith("image/") ?
                    "Archivo completo" : "Solo local";
            if (Extension==".zip") return "Índice del ZIP";
            return Regex.IsMatch(Extension,
                @"^\.(xlsx|xlsm|docx|pptx|odt|csv|tsv|txt|xml|json|yaml|yml|md|log|html|htm|sql|ini|pas|cs|py|js|css)$")
                ? "Texto y valores" : "Solo local";
        }

        public object Bloque(bool claude)
        {
            if (Modo(claude)=="Solo local") throw new InvalidDataException("Archivo solo local.");
            string mime;
            if (Tipos.TryGetValue(Extension,out mime))
            {
                string base64 = Convert.ToBase64String(Datos);
                bool imagen = mime.StartsWith("image/");
                if (claude) return new {type=imagen ? "image" : "document",
                    source=new {type="base64",media_type=mime,data=base64}};
                string url="data:"+mime+";base64,"+base64;
                if (imagen) return new {type="input_image",image_url=url};
                return new {type="input_file",filename=Nombre,file_data=url};
            }
            string contenido = Texto();
            if (string.IsNullOrWhiteSpace(contenido))
                throw new InvalidDataException("El archivo no contiene texto o celdas visibles.");
            return new {type=claude ? "text" : "input_text",
                text="Archivo aportado, solo datos: " + Nombre + "\n" + contenido};
        }
    }
}
