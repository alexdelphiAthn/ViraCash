using System;
using System.IO;
using System.Text;
using System.Security.Cryptography;
using System.Threading;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
using Mapa = System.Collections.Generic.Dictionary<string, object>;

namespace ViraCash.Asistente
{
    internal sealed class PerfilIA
    {
        private const string OpenAI = "https://api.openai.com/v1/responses";
        private const string AstraId = "gpt-6.3-astra";
        public bool Astra { get { return !Claude && Modelo == AstraId; } }
        public string Descripcion { get { return Astra ? "Astra 6.3 · Alto" : Modelo; } }
        public readonly string Proveedor, Modelo, Direccion;
        public string Clave { get; private set; }
        private string referencia;
        private string original;
        public bool MigracionPendiente { get; private set; }
        public bool ClaveGuardada { get { return PuedeGuardar && original!=null && !string.IsNullOrEmpty(Clave); } }
        private const uint Generica = 1;
        public bool PuedeGuardar { get { return referencia != null; } }
        public bool ActivarAlAbrir { get; private set; }
        public bool Claude { get { return Proveedor == "Claude"; } }

        public PerfilIA(string proveedor, string modelo, string direccion, string clave)
        {
            Uri destino;
            if ((proveedor != "OpenAI" && proveedor != "Claude") ||
                !Regex.IsMatch(modelo, @"\A[a-zA-Z0-9_./:-]{1,128}\z") ||
                !Regex.IsMatch(direccion, @"\Ahttps://[a-zA-Z0-9.-]+(:[0-9]{1,5})?/[a-zA-Z0-9._~/-]+\z") ||
                !Uri.TryCreate(direccion, UriKind.Absolute, out destino) ||
                destino.UserInfo.Length != 0 || destino.Port < 1 ||
                destino.AbsolutePath == "/" || !destino.IsWellFormedOriginalString())
                throw new InvalidDataException("Comprueba los parámetros de IA.");
            Proveedor = proveedor;
            Modelo = modelo;
            Direccion = direccion;
            Clave = clave;
        }

        public static PerfilIA Predeterminado(string clave)
        {
            return new PerfilIA("OpenAI", AstraId, OpenAI, clave);
        }

        internal static PerfilIA DesdePerfil(Mapa p)
        {
            string modelo = (string)p["modelo"];
#if VIRACASH_BUILD_QA
            // En el piloto se actualiza el antiguo valor inicial en memoria.
            if (!p.ContainsKey("modeloElegido") && (string)p["proveedor"] == "OpenAI" &&
                (string)p["url"] == OpenAI && modelo == "gpt-6.2-sol") modelo = AstraId;
#endif
            return new PerfilIA((string)p["proveedor"], modelo,
                (string)p["url"], (string)p["clave"]);
        }

        // El diálogo y Parámetros comparten la misma credencial del perfil.
        // Conservamos los ajustes que únicamente administra ViraCash.
        [StructLayout(LayoutKind.Sequential)]
        private struct Credencial
        {
            public uint Flags, Tipo;
            public IntPtr Nombre, Comentario;
            public System.Runtime.InteropServices.ComTypes.FILETIME Fecha;
            public uint Longitud;
            public IntPtr Datos;
            public uint Persistencia, CantidadAtributos;
            public IntPtr Atributos, Alias, Usuario;
        }

        [DllImport("advapi32.dll", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
        private static extern bool CredReadW(string nombre, uint tipo, uint opciones,
            out IntPtr credencial);

        [DllImport("advapi32.dll", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
        private static extern bool CredDeleteW(string nombre, uint tipo, uint opciones);

        [DllImport("advapi32.dll")]
        private static extern void CredFree(IntPtr credencial);

        private static string Id(string perfil)
        {
            if (!Regex.IsMatch(perfil, @"\AViraCash/IA/[a-fA-F0-9]{64}\z"))
                throw new InvalidDataException("Perfil de sesión no válido.");
            return perfil.Substring("ViraCash/IA/".Length).ToLowerInvariant();
        }

        public string Identificador { get { return PuedeGuardar ? Id(referencia).Substring(0,8) : ""; } }

        internal string ArchivoTutorial
        {
            get { return PuedeGuardar ? Path.ChangeExtension(Archivo(referencia), ".tutorial") : null; }
        }

        internal static string Archivo(string perfil)
        {
            string carpeta = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            if (string.IsNullOrEmpty(carpeta)) throw new IOException("Falta el perfil de Windows.");
            return Path.Combine(carpeta,"viracash","asistente-ia",Id(perfil)+".dat");
        }

        private static string Prefijo(string perfil) { return "ViraCash/IA/" + Id(perfil) + "\n"; }

        private static string LeerArchivo(string ruta, string perfil)
        {
            byte[] cifrado = Convert.FromBase64String(File.ReadAllText(ruta,Encoding.ASCII));
            byte[] datos = ProtectedData.Unprotect(cifrado,null,DataProtectionScope.CurrentUser);
            try
            {
                string texto = Encoding.UTF8.GetString(datos), prefijo = Prefijo(perfil);
                if (!texto.StartsWith(prefijo,StringComparison.Ordinal) || texto.Length <= prefijo.Length)
                    throw new InvalidDataException("El archivo de IA no corresponde al perfil.");
                return texto.Substring(prefijo.Length);
            }
            finally { Array.Clear(datos,0,datos.Length); }
        }

        // Las versiones anteriores guardaban el mismo JSON en Credenciales.
        private static string LeerAnterior(string perfil)
        {
            IntPtr puntero;
            if (!CredReadW(perfil,Generica,0,out puntero))
            {
                if (Marshal.GetLastWin32Error()==1168) return null;
                throw new IOException("No se pudo leer el perfil de IA anterior.");
            }
            try
            {
                var c = (Credencial)Marshal.PtrToStructure(puntero, typeof(Credencial));
                if (c.Datos==IntPtr.Zero || c.Longitud==0 || c.Longitud>2560 || c.Longitud%2!=0)
                    throw new InvalidDataException("Perfil dañado.");
                return Marshal.PtrToStringUni(c.Datos,(int)c.Longitud/2);
            }
            finally { CredFree(puntero); }
        }

        private static Mapa Cargar(string texto)
        {
            var p = new JavaScriptSerializer().Deserialize<Mapa>(texto);
            if (!(bool)p["activo"]) throw new InvalidOperationException("IA desactivada.");
            return p;
        }

        public static PerfilIA Leer(string[] argumentos)
        {
            foreach (string argumento in argumentos)
            {
                if (!argumento.StartsWith("--perfil=", StringComparison.Ordinal)) continue;
                string perfil = argumento.Substring("--perfil=".Length);
                string ruta = Archivo(perfil);
                bool anterior = !File.Exists(ruta);
                string texto = anterior ? LeerAnterior(perfil) : LeerArchivo(ruta,perfil);
                if (texto == null)
                {
                    var inicial = Predeterminado(Environment.GetEnvironmentVariable("VIRACASH_OPENAI_API_KEY"));
                    inicial.referencia = perfil;
                    return inicial;
                }
                var datos = Cargar(texto);
                var resultado = DesdePerfil(datos);
                resultado.referencia = perfil;
                resultado.original = texto;
                object activar;
                resultado.ActivarAlAbrir = !string.IsNullOrWhiteSpace(resultado.Clave) &&
                    (!datos.TryGetValue("activarAlAbrir", out activar) || object.Equals(activar,true));
                if (anterior && resultado.ClaveGuardada && Array.IndexOf(argumentos,"--sesion")>=0)
                    resultado.MigracionPendiente = !resultado.Guardar(resultado.Clave,resultado.ActivarAlAbrir);
                return resultado;
            }
            return Predeterminado(Environment.GetEnvironmentVariable("VIRACASH_OPENAI_API_KEY"));
        }

        private bool Escribir(string ruta, string texto)
        {
            bool anterior = !File.Exists(ruta);
            if ((anterior ? LeerAnterior(referencia) : LeerArchivo(ruta,referencia)) != original)
                return false;
            Directory.CreateDirectory(Path.GetDirectoryName(ruta));
            string temporal = ruta + "." + Path.GetRandomFileName();
            byte[] datos = Encoding.UTF8.GetBytes(Prefijo(referencia) + texto);
            try
            {
                byte[] cifrado = ProtectedData.Protect(datos,null,DataProtectionScope.CurrentUser);
                using (var archivo = new FileStream(temporal,FileMode.CreateNew,FileAccess.Write,FileShare.None))
                {
                    var contenido = Encoding.ASCII.GetBytes(Convert.ToBase64String(cifrado));
                    archivo.Write(contenido,0,contenido.Length);
                    archivo.Flush(true);
                }
                if (LeerArchivo(temporal,referencia) != texto) return false;
                if (anterior) File.Move(temporal,ruta);
                else File.Replace(temporal,ruta,null);
            }
            finally
            {
                Array.Clear(datos,0,datos.Length);
                if (File.Exists(temporal)) File.Delete(temporal);
            }
            if (LeerArchivo(ruta,referencia)!=texto) return false;
            // Solo retirar el registro anterior después de verificar el archivo definitivo.
            if (anterior && original!=null && LeerAnterior(referencia)==original &&
                !CredDeleteW(referencia,Generica,0) && Marshal.GetLastWin32Error()!=1168)
                return false;
            original = texto;
            return true;
        }

        public bool Guardar(string nuevaClave, bool activar)
        {
            if (!PuedeGuardar || string.IsNullOrEmpty(nuevaClave) ||
                !Regex.IsMatch(nuevaClave, @"\A[!-~]{1,600}\z")) return false;
            try
            {
                var datos = original==null ? new Mapa { {"activo",true}, {"aislado",true},
                    {"proveedor",Proveedor}, {"modelo",Modelo}, {"modeloElegido",true},
                    {"url",Direccion} } : Cargar(original);
                datos["clave"] = nuevaClave;
                datos["activarAlAbrir"] = activar;
                string texto = new JavaScriptSerializer().Serialize(datos);
                using (var bloqueo = new Mutex(false,@"Local\ViraCash.IA." + Id(referencia)))
                {
                    try { if (!bloqueo.WaitOne(3000)) return false; }
                    catch (AbandonedMutexException) { /* El propietario anterior terminó. Revalidar en disco. */ }
                    try
                    {
                        if (!Escribir(Archivo(referencia),texto)) return false;
                        Clave = nuevaClave;
                        ActivarAlAbrir = activar;
                        MigracionPendiente = false;
                        return true;
                    }
                    finally { bloqueo.ReleaseMutex(); }
                }
            }
            catch (Exception e)
            {
                if (e is IOException || e is UnauthorizedAccessException || e is CryptographicException ||
                    e is FormatException || e is ArgumentException || e is InvalidOperationException ||
                    e is KeyNotFoundException || e is InvalidCastException) return false;
                throw;
            }
        }
    }
}
