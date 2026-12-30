using System;
using System.Diagnostics;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Runtime.InteropServices.WindowsRuntime;
using Windows.Data.Pdf;
using Windows.Graphics.Imaging;
using Windows.Media.Ocr;
using Windows.Storage.Streams;

namespace ViraCash.Asistente
{
    // Se inspecciona el contenido que va a salir, nunca la cabecera de
    // autenticación, el manual del modelo ni el esquema de herramientas.
    internal static class DatosSensibles
    {
        private static Regex Patron(string expresion)
        {
            return new Regex(expresion,RegexOptions.IgnoreCase | RegexOptions.CultureInvariant,
                TimeSpan.FromSeconds(2));
        }

        private static readonly Regex Claves=Patron(
            @"\b(?:sk-(?:proj-|ant-)?[a-z0-9_-]{12,}|gh[pousr]_[a-z0-9]{20,}|github_pat_[a-z0-9_]{12,}|" +
            @"bearer\s+[a-z0-9._~+/-]{8,}|eyj[\w-]{8,}\.[\w-]{5,}\.[\w-]{5,})|-----BEGIN [A-Z ]*PRIVATE KEY-----|" +
            @"\b(?:clave(?: de)?(?: api| de acceso| privada)?|api[ _-]?key|token(?: de acceso)?|" +
            @"access[ _-]?token|password|contrase[nñ]a|passwd|secret|client[ _-]?secret|pin de acceso)\b" +
            @"(?:[""']?\s*[:=]\s*[""']?|\s+es (?:la )?|\s+(?=\S{8,})(?=\S*[\d!#$%&*+./@_-]))\S{3,}");

        private static readonly Regex Bancarios=Patron(
            @"\b[a-z]{2}\d{2}(?:[ -]?\d){11,30}\b|\b(?:gb|ie|fr|it|nl|pt|be)\d{2}(?:[ -]?[a-z0-9]){14,28}\b|" +
            @"\b(?:iban|bic|swift|cuenta bancaria|numero de cuenta|tarjeta bancaria|titular de cuenta|cvv|cvc)\b" +
            @"(?:\s*[:=]\s*\S|[\s""'\t|,;]+(?:[a-z]{0,2}\d|(?-i:[A-Z]{6}\w{2}))|[""']\s*[,:\]])|" +
            @"(?<!\d)(?:\d{4}[ -]){3}\d{4}\b|\b(?:[3456]\d{15}|3[47]\d{13}|\d{20})\b|\b\d{4}[ -]\d{4}[ -]\d{2}[ -]\d{10}\b");
        private static readonly Regex Fiscales=Patron(
            @"(?<![a-z0-9])(?:[xyz][ .-]?\d{7}[ -]?[a-z]|\d{8}[ -]?[a-z]|[abcdefghjnpqrsuvw][ -]?\d{7}[0-9a-j])(?![a-z0-9])|" +
            @"\b(?:n[. ]?i[. ]?[fe]|c[. ]?i[. ]?f|d[. ]?n[. ]?i|vat id|identificacion fiscal|pasaporte)\b" +
            @"(?:[\s.:-]*[a-z]?\d{3}|[""']\s*[,:\]]|[ \t]*[|;\t])|" +
            @"\b(?:declaracion (?:de la renta|tributaria|fiscal|de iva)|domicilio fiscal|datos fiscales)" +
            @"\s*(?:[:=|\t]|\d{4}|del? \d{4})|\bmodelo (?:111|115|130|190|303|347|349|390) (?:de|del|ejercicio) \d{4}\b");
        private static readonly Regex Nominas=Patron(
            @"\bnominas?\b(?:\s*(?:[:=|\t]|\d|[.](?:pdf|xls|doc)|del? (?:\d|\p{L}{3,}))|[""']\s*[,:\]])|" +
            @"\b(?:nominas?|sueldos?|salarios?)\b[^\r\n?]{0,35}\d+(?:[.,]\d+)?\s*(?:€|eur\b)|" +
            @"\b(?:hoja de salarios|recibo de salarios|liquido a percibir|salario (?:base|bruto|neto)|" +
            @"sueldo (?:base|bruto|neto)|base de cotizacion|numero de (?:afiliacion|la seguridad social)|" +
            @"retribucion (?:anual|mensual|bruta)|datos salariales)\b");
        private static readonly Regex Personales=Patron(
            @"(?<![\w.%+-])[\w.%+-]{1,80}@[\w.-]{1,120}\.[a-z]{2,20}\b|" +
            @"(?<![a-z0-9])(?:\+?34[ .-]?)?[6789](?:[ .-]?\d){8}(?![a-z0-9])|" +
            @"\+\d{1,3}[\s().-]?\d(?:[ ().-]?\d){6,13}\b|" +
            @"\b(?:calle|avenida|paseo|plaza|carretera|domicilio|direccion de entrega|c/)\s+[\p{L} .'-]{2,60},?\s+\d{1,5}\b|" +
            @"\b(?:mi nombre es|me llamo|nombre y apellidos|fecha de nacimiento|datos personales|historial medico)\b" +
            @"\s*(?:[:=|\t]|\d|[""']\s*[:,\]]|\s+\p{L}{2,} +\p{L}{2,})|" +
            @"\b(?:me llamo|mi nombre es)\s+\p{L}{2,}\b|" +
            @"\b(?:cliente|empleado|trabajador|paciente|titular)\s+(?:n[º°.]?\s*)?\d{1,12}\b|" +
            @"\b(?:cliente|empleado|trabajador|paciente|contacto|alumno|titular)\s+(?-i:\p{Lu}\p{Ll}{2,})\b|" +
            @"\b(?:cliente|empleado|trabajador|paciente|contacto|alumno|titular|nombre completo|nombre del? cliente)" +
            @"(?:\s*[:=]\s*|\s+)(?!(?:sin|con|que|del?|los|las|un|una|para|por|tiene|al|en|no|mas|menos|ha|he|se|es|puede|me|le|debe|como)\b)\p{L}{2,} +\p{L}{2,}\b|" +
            @"\b(?:telefono|tel|movil|email|correo(?: electronico)?|direccion|domicilio|apellidos?|empleado|trabajador|cliente|titular)\b" +
            @"(?:\s*[:=]\s*[\p{L}\d+]|[ \t]*[|;\t]|[""']\s*[,:\]]|\s+(?:\+?[\d(][\d() .-]{4,}))|" +
            @"\b(?:codigo|nombre|apellidos?|direccion|telefono|email|movil|datos) (?:del? )?(?:cliente|trabajador|empleado|contacto)\b" +
            @"(?:[""']?\s*[:=,;\t|]|\s+\d)");

        internal static string Detectar(string texto)
        {
            if (string.IsNullOrWhiteSpace(texto)) return null;
            // Acotar cada búsqueda también en ficheros grandes. El solape
            // conserva teléfonos, correos y claves entre dos bloques.
            const int paso=32768;
            for (int i=0;i<texto.Length;i+=paso)
            {
                string bloque=texto.Substring(i,Math.Min(paso+256,texto.Length-i));
                string tipo=RevisarTexto(bloque);
                if (tipo!=null) return tipo;
            }
            return null;
        }

        private static string RevisarTexto(string texto)
        {
            // Normalizar sólo para la lectura local. El original queda intacto.
            string t=texto.Replace('á','a').Replace('é','e').Replace('í','i').Replace('ó','o').Replace('ú','u')
                .Replace('Á','A').Replace('É','E').Replace('Í','I').Replace('Ó','O').Replace('Ú','U')
                .Replace('\u00a0',' ').Replace('\u200b',' ').Replace("\u00ad","");
            if (Claves.IsMatch(t)) return "claves o credenciales";
            // El guion bajo es válido incluso al principio de un correo.
            if (t.IndexOf('_')>=0 && t.IndexOf('@')>=0 && Personales.IsMatch(t)) return "datos personales";
            t=t.Replace('_',' ');
            if (Bancarios.IsMatch(t)) return "datos bancarios";
            if (Fiscales.IsMatch(t)) return "datos fiscales o de identificación";
            if (Nominas.IsMatch(t)) return "datos de nóminas";
            if (Personales.IsMatch(t)) return "datos personales";
            return null;
        }

        // Las imágenes y los PDF no son sensibles por su formato. Windows
        // reconoce el texto localmente, sin consultar otro servicio de red.
        private static async Task<string> LeerImagen(IRandomAccessStream imagen,OcrEngine motor)
        {
            imagen.Seek(0);
            var decoder=await BitmapDecoder.CreateAsync(imagen);
            double mayor=Math.Max(decoder.PixelWidth,decoder.PixelHeight);
            if (mayor==0) return null;
            var tamano=new BitmapTransform();
            double escala=Math.Min(1.0,Math.Min(2800,OcrEngine.MaxImageDimension)/mayor);
            tamano.ScaledWidth=(uint)Math.Max(1,decoder.PixelWidth*escala);
            tamano.ScaledHeight=(uint)Math.Max(1,decoder.PixelHeight*escala);
            using (var mapa=await decoder.GetSoftwareBitmapAsync(BitmapPixelFormat.Bgra8,
                BitmapAlphaMode.Premultiplied,tamano,ExifOrientationMode.RespectExifOrientation,
                ColorManagementMode.DoNotColorManage))
            {
                var lectura=await motor.RecognizeAsync(mapa);
                return Detectar(lectura.Text);
            }
        }

        private static async Task<string> LeerDocumento(Adjunto archivo,Func<bool> detenido)
        {
            var motor=OcrEngine.TryCreateFromUserProfileLanguages();
            if (motor==null) return null;
            using (var origen=new InMemoryRandomAccessStream())
            {
                await origen.WriteAsync(archivo.Datos.AsBuffer());
                origen.Seek(0);
                if (archivo.Extension!=".pdf") return await LeerImagen(origen,motor);
                var pdf=await PdfDocument.LoadFromStreamAsync(origen);
                for (uint i=0;i<pdf.PageCount && !detenido();i++)
                using (var pagina=pdf.GetPage(i))
                using (var imagen=new InMemoryRandomAccessStream())
                {
                    var resolucion=new PdfPageRenderOptions();
                    double escala=Math.Min(2,2800/Math.Max(pagina.Size.Width,pagina.Size.Height));
                    resolucion.DestinationWidth=(uint)Math.Max(1,pagina.Size.Width*escala);
                    resolucion.DestinationHeight=(uint)Math.Max(1,pagina.Size.Height*escala);
                    await pagina.RenderToStreamAsync(imagen,resolucion);
                    string tipo=await LeerImagen(imagen,motor);
                    if (tipo!=null) return tipo;
                }
            }
            return null;
        }

        internal static async Task<string> Revisar(Adjunto archivo,bool claude,Func<bool> detenido)
        {
            string tipo=Detectar(archivo.Nombre);
            if (tipo!=null || detenido()) return tipo;
            if (archivo.Modo(claude)=="Solo local") return null;
            if (archivo.Modo(claude)!="Archivo completo") return Detectar(archivo.Texto());
            if (Regex.IsMatch(archivo.Extension,@"^\.(pdf|jpg|jpeg|png|webp|gif)$"))
            {
                try
                {
                    tipo=await LeerDocumento(archivo,detenido);
                    if (tipo!=null || detenido()) return tipo;
                }
                catch (Exception e)
                {
                    // Conservar el comportamiento de envío para formatos sin
                    // OCR. El tipo de error no revela datos del documento.
                    Trace.TraceWarning("Reconocimiento local: "+e.GetType().Name);
                }
            }
            // Texto legible en formatos antiguos o PDF sin compresión.
            if (archivo.Extension==".doc" || archivo.Extension==".xls" ||
                archivo.Extension==".ppt" || archivo.Extension==".rtf" || archivo.Extension==".pdf")
                return Detectar(Encoding.GetEncoding(1252).GetString(archivo.Datos)) ??
                    Detectar(Encoding.Unicode.GetString(archivo.Datos));
            return null;
        }
    }
}

