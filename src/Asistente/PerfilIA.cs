using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
using Mapa = System.Collections.Generic.Dictionary<string, object>;

namespace ViraCash.Asistente
{
    internal sealed class PerfilIA
    {
        private const string OpenAI = "https://api.openai.com/v1/responses";
        public readonly string Proveedor, Modelo, Direccion, Clave;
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
            return new PerfilIA("OpenAI", "gpt-6.2-sol", OpenAI, clave);
        }

        // Prefijo de CREDENTIALW hasta CredentialBlob. El resto lo gestiona Windows.
        [StructLayout(LayoutKind.Sequential)]
        private struct Credencial
        {
            public uint Flags, Tipo;
            public IntPtr Nombre, Comentario;
            public System.Runtime.InteropServices.ComTypes.FILETIME Fecha;
            public uint Longitud;
            public IntPtr Datos;
        }

        [DllImport("advapi32.dll", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
        private static extern bool CredReadW(string nombre, uint tipo, uint opciones,
            out IntPtr credencial);

        [DllImport("advapi32.dll")]
        private static extern void CredFree(IntPtr credencial);

        public static PerfilIA Leer(string[] argumentos)
        {
            foreach (string argumento in argumentos)
            {
                if (!argumento.StartsWith("--perfil=", StringComparison.Ordinal)) continue;
                string perfil = argumento.Substring("--perfil=".Length);
                if (!Regex.IsMatch(perfil, @"\AViraCash/IA/[a-fA-F0-9]{64}\z"))
                    throw new InvalidDataException("Perfil de sesión no válido.");
                IntPtr puntero;
                if (!CredReadW(perfil, 1, 0, out puntero))
                {
                    if (Marshal.GetLastWin32Error() == 1168) break;
                    throw new IOException("No se pudo leer el perfil de IA.");
                }
                try
                {
                    var c = (Credencial)Marshal.PtrToStructure(puntero, typeof(Credencial));
                    if (c.Longitud == 0 || c.Longitud > 2560 || c.Longitud % 2 != 0)
                        throw new InvalidDataException("Perfil dañado.");
                    string texto = Marshal.PtrToStringUni(c.Datos, (int)c.Longitud / 2);
                    var p = new JavaScriptSerializer().Deserialize<Mapa>(texto);
                    if (!(bool)p["activo"]) throw new InvalidOperationException("IA desactivada.");
                    return new PerfilIA((string)p["proveedor"], (string)p["modelo"],
                        (string)p["url"], (string)p["clave"]);
                }
                finally { CredFree(puntero); }
            }
            return Predeterminado(Environment.GetEnvironmentVariable("VIRACASH_OPENAI_API_KEY"));
        }
    }
}
