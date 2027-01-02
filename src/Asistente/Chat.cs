using System;
using System.IO;
using System.Threading.Tasks;
using System.Net.Http;
using System.Reflection;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Documents;
using System.Windows.Media;
using System.Windows.Input;
using System.Windows.Markup;
using System.Windows.Interop;
using Forms = System.Windows.Forms;
using Mapa = System.Collections.Generic.Dictionary<string,object>;

// csc.exe compila sin proyecto. Indicar el destino permite que Windows
// negocie TLS con la configuración actual del sistema.
[assembly: System.Runtime.Versioning.TargetFramework(".NETFramework,Version=v4.8")]

namespace ViraCash.Asistente
{
    internal sealed partial class Chat : IDisposable
    {
        private readonly Window ventana;
        private readonly Forms.NotifyIcon icono;
        private readonly ClienteMcp cliente;
        private readonly Actividad actividad;
        private readonly Conversacion conversacion;
        private readonly PerfilIA perfil;
        private readonly TextBox entrada;
        private readonly TextBlock estado;
        private readonly CheckBox sol;
        private bool ocupado, salir, listo, falloPuesto, conectado;
        private Action<bool> responder;
        private Border opcionesProveedor;
        private readonly System.Windows.Threading.DispatcherTimer plazo =
            new System.Windows.Threading.DispatcherTimer {Interval = TimeSpan.FromMinutes(4)};

        [STAThread]
        public static void Main(string[] args)
        {
            var aplicacion = new Application { ShutdownMode = ShutdownMode.OnExplicitShutdown };
            bool integrado = Array.IndexOf(args, "--sesion") >= 0;
            try
            {
                using (var chat = new Chat(integrado))
                {
                    aplicacion.Startup += delegate {
                        chat.Arrancar(Array.IndexOf(args, "--abrir") >= 0);
                    };
                    aplicacion.Run();
                }
            }
            catch (Exception e)
            {
                if (!integrado)
                    MessageBox.Show("No se pudo abrir el asistente. Comprueba que " +
                        "ViraCashMCP.exe esté en esta carpeta.\n" + e.Message, "ViraCash");
                Environment.ExitCode = 1;
            }
        }

        private T Elemento<T>(string nombre) where T : FrameworkElement
        {
            return (T)ventana.FindName(nombre);
        }

        private Chat(bool integrado)
        {
            using (var recurso = Assembly.GetExecutingAssembly().GetManifestResourceStream("Chat.xaml"))
                ventana = (Window)XamlReader.Load(recurso);
            entrada = Elemento<TextBox>("Entrada");
            estado = Elemento<TextBlock>("Estado");
            sol = Elemento<CheckBox>("Sol");
            perfil = PerfilIA.Leer(integrado ? Environment.GetCommandLineArgs() : new string[0]);
            sol.Content = "Usar " + perfil.Proveedor;
            sol.ToolTip = perfil.Descripcion + "  " + perfil.Modelo + "\n" + perfil.Direccion +
                (perfil.PuedeGuardar ? "\nPerfil de IA " + perfil.Identificador : "");
            cliente = new ClienteMcp(integrado);
            conversacion = new Conversacion(cliente,
                new HttpClientHandler {AllowAutoRedirect = false},
                perfil);
            if (integrado) ConfigurarTutorial();
            cliente.MostrarSolicitado += delegate {
                ventana.Dispatcher.BeginInvoke((Action)Mostrar);
            };
            cliente.Confirmar = (texto, resolver) => {
                ventana.Dispatcher.BeginInvoke((Action)delegate {
                    if (salir || cliente.Detenido || falloPuesto || responder != null)
                    { resolver(false); return; }
                    responder = resolver;
                    actividad.Indicar("Pendiente de autorizar el envío externo");
                    Elemento<TextBox>("Solicitud").Text = texto;
                    Elemento<TextBox>("Solicitud").ScrollToHome();
                    Elemento<Border>("Revision").Visibility = Visibility.Visible;
                    Elemento<TextBlock>("Espera").Text = "";
                    icono.Text = "ViraCash · Pendiente de tu autorización";
                    plazo.Start();
                });
            };
            plazo.Tick += delegate { Resolver(false); };
            Elemento<Button>("Autorizar").Click += delegate { Resolver(true); };
            Elemento<Button>("Cancelar").Click += delegate { Resolver(false); };
            cliente.PuestoCerrado += delegate {
                ventana.Dispatcher.BeginInvoke((Action)delegate {
                    if (salir || falloPuesto) return;
                    falloPuesto = true;
                    cliente.DetenerPuesto();
                    listo = false;
                    Resolver(false);
                    Elemento<TextBlock>("Espera").Text = "";
                    actividad.Desconectar();
                    estado.Text = "Segunda instancia detenida";
                    icono.Text = "ViraCash · Segunda instancia detenida";
                    Mensaje("Se perdió la conexión con la segunda instancia. Tu ventana queda " +
                        "fuera del control del asistente. Revisa la última operación y vuelve " +
                        "a guardar los parámetros de IA para reiniciar.", false);
                    Actualizar();
                });
            };
            cliente.Desconectado += delegate {
                ventana.Dispatcher.BeginInvoke((Action)delegate {
                    if (integrado) Salir();
                    else if (!salir)
                    {
                        listo = false;
                        estado.Text = "MCP desconectado";
                        Actualizar();
                    }
                });
            };
            icono = new Forms.NotifyIcon {
                Icon = System.Drawing.Icon.ExtractAssociatedIcon(Assembly.GetExecutingAssembly().Location),
                Text = cliente.Aislado ? "ViraCash · Iniciando segunda instancia" :
                    "ViraCash · Asistente"
            };
            ventana.Icon = Imaging.CreateBitmapSourceFromHIcon(icono.Icon.Handle,
                Int32Rect.Empty, System.Windows.Media.Imaging.BitmapSizeOptions.FromEmptyOptions());
            Elemento<Image>("Logo").Source = ventana.Icon;
            actividad = new Actividad(cliente, ventana, Mostrar, CambiarPausa, Detener);
            var menu = new Forms.ContextMenuStrip();
            menu.Items.Add("Abrir chat", null, delegate { Mostrar(); });
            if (integrado) menu.Items.Add("Ver actividad de la IA", null, delegate { actividad.Mostrar(); });
            menu.Items.Add("Nuevo chat", null, delegate { Nuevo(); Mostrar(); });
            menu.Items.Add("Salir del asistente", null, delegate { Salir(); });
            icono.ContextMenuStrip = menu;
            icono.MouseClick += delegate(object s, Forms.MouseEventArgs e) {
                if (e.Button == Forms.MouseButtons.Left) Mostrar();
            };
            icono.BalloonTipClicked += delegate { Mostrar(); };
            icono.Visible = true;
            ventana.Closing += delegate(object s, System.ComponentModel.CancelEventArgs e) {
                if (!salir) { e.Cancel = true; ventana.Hide(); }
            };
            ventana.StateChanged += delegate {
                if (ventana.WindowState == WindowState.Minimized) ventana.Hide();
            };
            ventana.PreviewKeyDown += delegate(object s, KeyEventArgs e) {
                if (e.Key == Key.Escape) { ventana.Hide(); e.Handled = true; }
            };
            PrepararVoz();
            entrada.TextChanged += delegate {
                if (micro==null) MostrarAvisoVoz("");
                Actualizar();
            };
            entrada.PreviewKeyDown += delegate(object s, KeyEventArgs e) {
                if (e.Key == Key.Enter && Keyboard.Modifiers == ModifierKeys.None)
                {
                    e.Handled = true;
                    Enviar();
                }
            };
            conectado = perfil.ActivarAlAbrir;
            sol.IsChecked = conectado;
            sol.Checked += delegate {
                string pendiente = conversacion.Pendiente;
                if (!ConfirmarConexion(pendiente))
                {
                    // Cancelar el diálogo conserva la pregunta sin transmitirla.
                    sol.IsChecked = false;
                    return;
                }
                conectado = true;
                Actualizar();
                if (pendiente != null) ProcesarPregunta(pendiente);
            };
            sol.Unchecked += delegate {
                if (conectado)
                {
                    conectado = false;
                    conversacion.Desconectar();
                    if (perfil.ActivarAlAbrir && !perfil.Guardar(perfil.Clave, false))
                        MessageBox.Show(ventana, "Desconectado en esta sesión. Windows no ha podido " +
                            "guardar el cambio. Revisa Asistente IA en Parámetros del entorno.",
                            "ViraCash", MessageBoxButton.OK, MessageBoxImage.Warning);
                }
                Actualizar();
            };
            PrepararArchivos();
            Elemento<Button>("Enviar").Click += delegate { Enviar(); };
            Elemento<Button>("Limpiar").Click += delegate { Nuevo(); };
            Elemento<Button>("ActivarLote").Click += delegate {
                if (cliente.LotePendiente && !ocupado && entrada.Text.Length == 0)
                {
                    entrada.Text = "/activar_promociones";
                    Enviar();
                }
            };
            Elemento<Button>("Ayuda").Click += delegate {
                Mensaje(conversacion.Ayuda(), false);
            };
            Elemento<TextBlock>("Pista").Text = cliente.Aislado ?
                "Trabajo en otra instancia de ViraCash. Puedes seguir usando la tuya. " +
                "Revisa aquí las consultas. Los avisos a soporte se revisan en ViraCash." : integrado ?
                "Busca oportunidades en todo el catálogo o revisa una variante desde Artículos." :
                "Calcula precios o busca una opción en las aplicaciones abiertas. Para editar ViraCash, inicia el chat desde su sesión.";
            if (integrado)
            {
                Ejemplo("Margen2 por proveedor y temporada", "/margen2 ");
                Ejemplo("Ir a un documento en mi ventana", "/ver ");
                Ejemplo("Ir a un artículo · escribe el código", "/ver ART/");
                Ejemplo("Filtrar mi lista · ver columnas", "/filtro");
                Ejemplo("Artículos sin familia", "/sin-familia");
                Ejemplo("Refrescar mis permisos", "/permisos");
                Ejemplo("Excel de recuento · almacén y familia", "/recuento GEN ");
                Ejemplo("Inventario de negativos · código de almacén", "/inventario-negativos ");
                Ejemplo("Preparar listado de albaranes · indica proveedor", "/listado documentos_proveedor " +
                    DateTime.Today.ToString("yyyy-MM",System.Globalization.CultureInfo.InvariantCulture) +
                    " tipo=ALB;proveedor=");
                Ejemplo("Albaranes de enero · indica proveedor", "/albaranes " +
                    DateTime.Today.ToString("yyyy",System.Globalization.CultureInfo.InvariantCulture) + "-01 ");
                if (cliente.Aislado)
                {
                    Ejemplo("Ventas de hoy · código de almacén", "/ventas-hoy ");
                    Ejemplo("Ver entregas según existencias", "/ver-entregas todos");
                    Ejemplo("Agenda de proveedores · crear pestaña", "/agenda-proveedores");
                    Ejemplo("Explorar el programa", "/programa");
                    Ejemplo("Abrir una pantalla por nombre", "/ir ");
                    Ejemplo("Acciones de la pantalla", "/acciones");
                }
                Ejemplo("Catálogo de comandos y API", "/comandos");
                Ejemplo("Los 10 más vendidos con foto", "/top 10");
                Ejemplo("Fotos de zapatos en stock", "/fotos zapato");
                Ejemplo("Sugerir familia por foto · escribe el código", "/familia ");
                if (cliente.Aislado) Ejemplo("Sesión de compra · almacén y proveedor", "/sesion ");
                Ejemplo("Pedidos pendientes y Excel", "/pedidos");
                if (cliente.Aislado) Ejemplo("Comprar lo que falta", "/comprar");
                if (cliente.Aislado) Ejemplo("Dos propuestas por Margen2 · 180 días", "/pedidos-margen2 180 5 actual");
                if (cliente.Aislado) Ejemplo("Pedido por ventas · indica proveedor", "/propuesta 10 historico actual login ");
                Ejemplo("Comparar proveedores · todas las empresas", "/proveedores todas");
                Ejemplo("Buscar promociones en todo el catálogo", "/promociones");
                Ejemplo("Ver informes y listados disponibles", "/informes");
                if (cliente.Aislado)
                    Ejemplo("Buscar Artículos en mi menú de IA", "/menu artículos");
                else Ejemplo("Analizar stock y precio de una variante", "/articulo");
            }
            Ejemplo("Calcular margen", "/margen 60 121 21");
            Ejemplo("Simular un descuento", "/descuento 150 10");
            if (integrado) Ejemplo("Buscar presupuestos", "/menu presupuesto");
            Ejemplo("Contazam · Diario", "/contazam diario");
            Ejemplo("Nominazam · Mantenimientos", "/nominazam mantenimientos");
            Actualizar();
        }

        private bool ConfirmarConexion(string pendiente)
        {
            Window dialogo;
            using (var recurso = Assembly.GetExecutingAssembly().GetManifestResourceStream("Conexion.xaml"))
                dialogo = (Window)XamlReader.Load(recurso);
            dialogo.Owner = ventana;
            dialogo.MaxHeight = SystemParameters.WorkArea.Height;
            dialogo.Title = "Conectar " + perfil.Proveedor;
            ((TextBlock)dialogo.FindName("Modelo")).Text = perfil.Descripcion;
            ((TextBlock)dialogo.FindName("Destino")).Text = perfil.Direccion;
            var clave = (PasswordBox)dialogo.FindName("Clave");
            var guardar = (CheckBox)dialogo.FindName("Guardar");
            var recordar = (CheckBox)dialogo.FindName("Recordar");
            var boton = (Button)dialogo.FindName("Conectar");
            var error = (TextBlock)dialogo.FindName("Error");
            var estadoClave = (TextBlock)dialogo.FindName("Guardada");
            bool pedir = !conversacion.Configurado;
            if (!pedir)
            {
                ((StackPanel)dialogo.FindName("Acceso")).Visibility = Visibility.Collapsed;
                estadoClave.Text = perfil.ClaveGuardada ? "Clave guardada en este perfil." :
                    "Se utilizará la clave disponible en esta sesión.";
                if (perfil.ClaveGuardada) guardar.Visibility = Visibility.Collapsed;
                else
                {
                    // Una clave de entorno es temporal salvo elección expresa.
                    guardar.IsChecked = false;
                    recordar.IsChecked = false;
                    recordar.IsEnabled = false;
                }
            }
            if (!perfil.PuedeGuardar)
            {
                guardar.Visibility = recordar.Visibility = Visibility.Collapsed;
                if (pedir) estadoClave.Text = "La clave se usará solo en esta sesión.";
            }
            guardar.Unchecked += delegate { recordar.IsChecked = false; recordar.IsEnabled = false; };
            guardar.Checked += delegate { recordar.IsEnabled = true; recordar.IsChecked = true; };
            if (pendiente == null)
                ((StackPanel)dialogo.FindName("Pendiente")).Visibility = Visibility.Collapsed;
            else ((TextBox)dialogo.FindName("Pregunta")).Text = pendiente;
            ((TextBlock)dialogo.FindName("Aviso")).Text =
                "Tus preguntas se enviarán a " + perfil.Proveedor +
                ". Solo se pedirá permiso si se detectan posibles datos personales, bancarios, " +
                "fiscales, nóminas o claves. La detección puede fallar. El consumo se factura a esa cuenta." +
                (pendiente == null ? "" : " Al conectar se procesará la pregunta que ves arriba.");
            boton.Content = pendiente == null ? "Conectar" : "Conectar y enviar";
            boton.IsEnabled = !pedir;
            clave.PasswordChanged += delegate { boton.IsEnabled = clave.SecurePassword.Length > 0; };
            boton.Click += delegate {
                string valor = pedir ? clave.Password.Trim() : perfil.Clave;
                if (pedir && !System.Text.RegularExpressions.Regex.IsMatch(valor, @"\A[!-~]{1,600}\z"))
                {
                    error.Text = "Revisa la clave API y quita los espacios.";
                    error.Visibility = Visibility.Visible;
                    return;
                }
                bool activar = recordar.IsChecked == true;
                bool guardarPerfil = perfil.ClaveGuardada ? activar != perfil.ActivarAlAbrir :
                    guardar.IsChecked == true;
                if (perfil.PuedeGuardar && guardarPerfil && !perfil.Guardar(valor, activar))
                {
                    error.Text = "No se pudo verificar el guardado en Windows. " +
                        "Revisa Asistente IA en Parámetros del entorno antes de volver a conectar.";
                    error.Visibility = Visibility.Visible;
                    return;
                }
                if (pedir) conversacion.UsarClave(valor);
                dialogo.DialogResult = true;
            };
            dialogo.Loaded += delegate { if (pedir) clave.Focus(); };
            try { return dialogo.ShowDialog() == true; }
            finally { clave.Clear(); }
        }

        private void Ejemplo(string etiqueta, string texto)
        {
            var b = new Button { Content = etiqueta, Tag = texto, Margin = new Thickness(0,0,0,6) };
            b.Click += delegate {
                entrada.Text = texto;
                if (sol.IsChecked == true && texto == "/articulo")
                    entrada.Text = "Analiza el stock y el precio de este artículo y recomiéndame " +
                        "una estrategia para aumentar ventas sin perder margen.";
                if (sol.IsChecked == true && texto == "/promociones")
                    entrada.Text = "Analiza todos los artículos y propón promociones para " +
                        "los que tengan mucho stock y pocas ventas. Agrupa las propuestas " +
                        "sin publicar nada.";
                entrada.CaretIndex = texto.Length;
                entrada.Focus();
            };
            Elemento<StackPanel>("Ejemplos").Children.Add(b);
        }

        private void CambiarPausa()
        {
            cliente.Pausar(!cliente.Pausado);
            Actualizar();
        }

        private void Detener()
        {
            cliente.Detener();
            conversacion.Cancelar();
            Resolver(false);
            actividad.Indicar("Parada solicitada");
            Actualizar();
            if (!ocupado) Salir();
        }

        private void Resolver(bool aceptar)
        {
            var enviar = responder;
            if (enviar == null || (aceptar && (cliente.Pausado || cliente.Detenido))) return;
            actividad.Indicar(aceptar ? "Envío autorizado" : "Solicitud cancelada");
            responder = null;
            plazo.Stop();
            Elemento<TextBox>("Solicitud").Clear();
            Elemento<Border>("Revision").Visibility = Visibility.Collapsed;
            Elemento<TextBlock>("Espera").Text = aceptar ? "Procesando…" : "Cancelando…";
            icono.Text = "ViraCash · Segunda instancia";
            enviar(aceptar);
        }

        private async void Arrancar(bool abrir)
        {
            if (abrir) Mostrar();
            try
            {
                await cliente.Iniciar();
                if (salir || falloPuesto) return;
                if (cliente.Aislado) icono.Text = "ViraCash · Segunda instancia";
                listo = true;
                ActivarSeguimiento();
                actividad.Indicar("Listo para recibir una consulta");
                Actualizar();
            }
            catch (Exception)
            {
                if (!salir && !falloPuesto)
                {
                    estado.Text = "MCP no disponible";
                    Mensaje("No se pudo conectar al servidor local. Reinicia el asistente.", false);
                }
            }
        }

        private void Actualizar()
        {
            if (micro!=null && (!listo || cliente.Pausado || cliente.Detenido || falloPuesto))
                LiberarDictado("");
            ActualizarMicro();
            bool vacio = string.IsNullOrWhiteSpace(entrada.Text);
            Elemento<TextBlock>("Ejemplo").Visibility = vacio ? Visibility.Visible : Visibility.Hidden;
            bool habilitado = listo && !cliente.Pausado && !cliente.Detenido;
            Elemento<Button>("Autorizar").IsEnabled = habilitado;
            Elemento<Button>("AccionGuia").IsEnabled = habilitado && !ocupado && responder == null;
            Elemento<Button>("Enviar").IsEnabled = habilitado && !ocupado && !vacio;
            Elemento<Button>("Limpiar").IsEnabled = !ocupado && !falloPuesto;
            entrada.IsEnabled = !falloPuesto;
            sol.IsEnabled = habilitado && !ocupado;
            var estadoClave = Elemento<TextBlock>("EstadoClave");
            estadoClave.Text = perfil.MigracionPendiente ? "Revisa el guardado en Parámetros" :
                perfil.ClaveGuardada ? "Clave guardada" : "Clave solo en esta sesión";
            estadoClave.ToolTip = perfil.PuedeGuardar ? "Perfil de IA " + perfil.Identificador +
                ". Comprueba que coincida con Parámetros del entorno." : null;
            estadoClave.Visibility = perfil.ClaveGuardada || conectado ? Visibility.Visible : Visibility.Collapsed;
            Elemento<Button>("Adjuntar").IsEnabled = sol.IsEnabled;
            var lote = Elemento<Button>("ActivarLote");
            lote.Visibility = cliente.LotePendiente ? Visibility.Visible : Visibility.Collapsed;
            lote.IsEnabled = habilitado && !ocupado && entrada.Text.Length == 0;
            if (cliente.Detenido) estado.Text = "Deteniendo…";
            else if (cliente.Pausado) estado.Text = "En pausa · Reanuda desde Ver actividad de la IA";
            else if (listo) estado.Text = (sol.IsChecked == true ? perfil.Descripcion : "Modo local") +
                (cliente.Aislado ? " · Segunda instancia" :
                 cliente.Integrado ? " · Ventana visible" : " · Independiente");
        }

        private void Mostrar()
        {
            if (salir) return;
            var zona = SystemParameters.WorkArea;
            if (!ventana.IsVisible)
            {
                ventana.MaxHeight = zona.Height;
                ventana.MaxWidth = zona.Width;
                ventana.Left = Math.Max(zona.Left, zona.Right - ventana.Width - 16);
                ventana.Top = Math.Max(zona.Top, zona.Bottom - ventana.Height - 16);
                ventana.Show();
            }
            ventana.WindowState = WindowState.Normal;
            ventana.Activate();
            entrada.Focus();
        }

        private void Nuevo()
        {
            if (ocupado) return;
            MostrarAvisoVoz("");
            ultimaRespuesta = null;
            CambiarLectura(false,null);
            conversacion.Limpiar();
            opcionesProveedor = null;
            QuitarAdjuntos();
            Actualizar();
            Elemento<StackPanel>("Mensajes").Children.Clear();
            Elemento<StackPanel>("Bienvenida").Visibility = Visibility.Visible;
            entrada.Clear();
            entrada.Focus();
        }

        private void MostrarProveedores(ClienteMcp.SeleccionProveedor seleccion)
        {
            var fila = new WrapPanel();
            for (int i=0; i<=seleccion.Codigos.Count; i++)
            {
                bool cancelar = i==seleccion.Codigos.Count;
                string respuesta = cancelar ? "cancelar" : "opción " + (i+1);
                var boton = Boton(cancelar ? "Cancelar" : "Elegir " + seleccion.Codigos[i]);
                boton.Margin = new Thickness(0,0,6,3);
                boton.Padding = new Thickness(10,6,10,6);
                boton.Click += delegate {
                    if (salir || ocupado || !listo || falloPuesto || cliente.Detenido ||
                        cliente.Pausado || cliente.Seleccion!=seleccion || !fila.IsEnabled) return;
                    // Los archivos y el borrador de la caja de texto no forman parte de la elección.
                    Mensaje(respuesta,true);
                    ProcesarPregunta(respuesta);
                };
                fila.Children.Add(boton);
            }
            opcionesProveedor = Tarjeta(fila);
            Elemento<StackPanel>("Mensajes").Children.Add(opcionesProveedor);
            Elemento<ScrollViewer>("Historial").ScrollToBottom();
        }

        private void MostrarLoteCompras()
        {
            var fila=new WrapPanel();
            foreach (string orden in new[]{"Guardar los dos pedidos","Descartar"})
            {
                string respuesta=orden=="Descartar" ? "cancelar" : orden;
                var boton=Boton(orden);
                boton.Margin=new Thickness(0,0,6,3);
                boton.Padding=new Thickness(10,6,10,6);
                boton.Click+=delegate {
                    if (salir || ocupado || !listo || falloPuesto || cliente.Detenido ||
                        cliente.Pausado || !fila.IsEnabled || !conversacion.LoteComprasListo) return;
                    fila.IsEnabled=false;
                    Mensaje(respuesta,true);
                    ProcesarPregunta(respuesta);
                };
                fila.Children.Add(boton);
            }
            opcionesProveedor=Tarjeta(fila);
            Elemento<StackPanel>("Mensajes").Children.Add(opcionesProveedor);
            Elemento<ScrollViewer>("Historial").ScrollToBottom();
        }

        private void MostrarOpcionesListado(string almacen, Mapa propuesta=null)
        {
            var fila = new WrapPanel();
            var fecha = DateTime.Today;
            foreach (string destino in propuesta==null ? new[] {"buscar","listado"} : new[] {"propuesta"})
            {
                var boton = Boton(propuesta!=null ? ((string)propuesta["listado"]=="pagos_tpv" ?
                    "Abrir histórico de pagos en mi ViraCash" : "Abrir listado en mi ViraCash") :
                    destino=="buscar" ? "Buscar / Modificar" : "Preparar listado");
                boton.Padding = new Thickness(9,6,9,6);
                boton.Margin = new Thickness(0,0,6,3);
                boton.Click += async (s,e) => {
                    if (salir || ocupado || !listo || falloPuesto || cliente.Detenido || cliente.Pausado) return;
                    if (propuesta==null && DateTime.Today!=fecha)
                    {
                        Mensaje("Ha cambiado el día. Vuelve a pedir las ventas de hoy.",false);
                        return;
                    }
                    ocupado = true;
                    Actualizar();
                    var espera = Elemento<TextBlock>("Espera");
                    espera.Text = propuesta==null ? "Abriendo ventas del TPV…" : "Abriendo el listado en tu ventana…";
                    try
                    {
                        cliente.IniciarTurno();
                        if (await cliente.RevisarAcceso())
                        {
                            Mensaje("Ha cambiado la sesión o el acceso. Vuelve a pedir el listado.",false);
                            return;
                        }
                        var r = propuesta!=null ? await cliente.Invocar("preparar_listado",propuesta)
                            : await cliente.Invocar("ventas_tpv_hoy",
                            new System.Collections.Generic.Dictionary<string,object> {
                                {"almacen",almacen},{"destino",destino}});
                        if (!salir) Mensaje(r,false);
                    }
                    catch (Exception ex)
                    {
                        System.Diagnostics.Trace.TraceWarning("Abrir listado: " + ex.GetType().Name);
                        if (!salir) Mensaje("Comprueba tu ventana de ViraCash antes de repetir la consulta.",false);
                    }
                    finally
                    {
                        ocupado = false;
                        espera.Text = "";
                        Actualizar();
                    }
                };
                fila.Children.Add(boton);
            }
            Elemento<StackPanel>("Mensajes").Children.Add(Tarjeta(fila));
            Elemento<ScrollViewer>("Historial").ScrollToBottom();
        }

        private void MostrarFiltro(string id)
        {
            bool restaurar = cliente.FiltroAplicado;
            var aplicar = Boton(restaurar ? "Restaurar filtro anterior" : "Aplicar filtro");
            aplicar.Margin = new Thickness(0);
            aplicar.Name = "FiltroChat";
            aplicar.Padding = new Thickness(14,7,14,7);
            aplicar.ToolTip = restaurar ? "Recuperar la búsqueda y el filtro anteriores" :
                "Reemplazar la búsqueda y el filtro de tu lista de ViraCash";
            aplicar.Click += async (s,e) => {
                if (ocupado || salir || falloPuesto || !listo || cliente.Pausado || cliente.Detenido) return;
                ocupado = true;
                aplicar.IsEnabled = false;
                Actualizar();
                var espera = Elemento<TextBlock>("Espera");
                espera.Text = restaurar ? "Recuperando tu filtro…" : "Filtrando en tu ventana…";
                try
                {
                    string resultado = await cliente.CambiarFiltro(id, restaurar);
                    if (salir) return;
                    Mensaje(resultado,false);
                    if (!restaurar && resultado.StartsWith("Filtro aplicado en tu lista."))
                    {
                        restaurar = true;
                        aplicar.Content = "Restaurar filtro anterior";
                        aplicar.ToolTip = "Recuperar la búsqueda y el filtro anteriores";
                        aplicar.IsEnabled = true;
                    }
                    else if (resultado.StartsWith("Filtro y búsqueda anteriores"))
                        aplicar.Content = "Filtro restaurado";
                    else
                        aplicar.IsEnabled = true;
                }
                catch (Exception ex)
                {
                    System.Diagnostics.Trace.TraceWarning("Filtro: " + ex.GetType().Name);
                    if (!salir) Mensaje("Revisa la lista de ViraCash antes de volver a filtrar.",false);
                }
                finally
                {
                    ocupado = false;
                    espera.Text = "";
                    if (!salir) Actualizar();
                }
            };
            Elemento<StackPanel>("Mensajes").Children.Add(Tarjeta(aplicar));
            Elemento<ScrollViewer>("Historial").ScrollToBottom();
        }

        private async void SeguirEnlace(string referencia)
        {
            if (!listo || ocupado || salir || falloPuesto || cliente.Detenido || cliente.Pausado)
            {
                if (!salir) Mensaje("Espera a que termine la operación y vuelve a pulsar el enlace.", false);
                return;
            }
            ocupado = true;
            Actualizar();
            var espera = Elemento<TextBlock>("Espera");
            espera.Text = "Abriendo " + referencia + " en tu ventana…";
            try
            {
                string resultado = await cliente.AbrirReferencia(referencia);
                if (!salir) Mensaje(resultado, false);
            }
            catch (Exception e)
            {
                System.Diagnostics.Trace.TraceWarning("Abrir referencia: " + e.GetType().Name);
                if (!salir) Mensaje("No se pudo abrir la ficha. Revisa tu sesión de ViraCash.", false);
            }
            finally
            {
                espera.Text = "";
                ocupado = false;
                if (!salir) Actualizar();
            }
        }

        private Hyperlink VinculoInterno(string referencia, bool mio)
        {
            var vinculo = new Hyperlink(new Run(referencia)) {
                Foreground = mio ? Brushes.White : new SolidColorBrush(Color.FromRgb(0,100,85)),
                FontWeight = FontWeights.SemiBold,
                ToolTip = "Abrir " + referencia + " en mi ventana de ViraCash",
                Cursor = Cursors.Hand
            };
            vinculo.Click += (s,e) => SeguirEnlace(referencia);
            return vinculo;
        }

        private UIElement ConEnlaces(TextBox original, bool mio)
        {
            if (!cliente.Integrado) return original;
            var texto = original.Text;
            var enlaces = ClienteMcp.EnlacesInternos.Matches(texto);
            if (enlaces.Count == 0) return original;
            var parrafo = new Paragraph {Margin=new Thickness(0)};
            int posicion=0;
            foreach (System.Text.RegularExpressions.Match enlace in enlaces)
            {
                if (enlace.Index > posicion)
                    parrafo.Inlines.Add(new Run(texto.Substring(posicion,enlace.Index-posicion)));
                parrafo.Inlines.Add(VinculoInterno(enlace.Value, mio));
                posicion = enlace.Index + enlace.Length;
            }
            parrafo.Inlines.Add(new Run(texto.Substring(posicion)));
            // Mantener la selección y copia de texto del chat, también en los enlaces.
            var documento = new FlowDocument(parrafo) {
                PagePadding = new Thickness(0), TextAlignment = TextAlignment.Left,
                FontFamily = ventana.FontFamily, FontSize = ventana.FontSize,
                Foreground = original.Foreground
            };
            return new RichTextBox(documento) {
                IsReadOnly = true, IsDocumentEnabled = true, IsReadOnlyCaretVisible = false,
                Padding = new Thickness(0), BorderThickness = new Thickness(0),
                Background = Brushes.Transparent, Foreground = original.Foreground,
                VerticalScrollBarVisibility = ScrollBarVisibility.Disabled,
                HorizontalScrollBarVisibility = ScrollBarVisibility.Disabled
            };
        }

        private void Mensaje(string texto, bool mio)
        {
            Elemento<StackPanel>("Bienvenida").Visibility = Visibility.Collapsed;
            var lista = Elemento<StackPanel>("Mensajes");
            var contenido = new TextBox {
                Text = texto.Replace(" €", "\u00a0€").Replace(" %", "\u00a0%"),
                IsReadOnly = true, IsReadOnlyCaretVisible = false,
                TextWrapping = TextWrapping.Wrap, Background = Brushes.Transparent,
                Foreground = mio ? Brushes.White : ventana.Foreground,
                BorderThickness = new Thickness(0), Padding = new Thickness(0),
                IsTabStop = false
            };
            var caja = new Border {
                CornerRadius = new CornerRadius(12), Padding = new Thickness(12,9,12,10),
                Margin = new Thickness(mio ? 37 : 0, 0, mio ? 0 : 25, 10),
                HorizontalAlignment = mio ? HorizontalAlignment.Right : HorizontalAlignment.Left,
                Background = mio ? new SolidColorBrush(Color.FromRgb(8,109,84)) : Brushes.White,
                Child = ConEnlaces(contenido, mio)
            };
            lista.Children.Add(caja);
            if (!mio)
            {
                ultimaRespuesta = texto;
                LeerRespuesta();
            }
            if (lista.Children.Count > 80) lista.Children.RemoveAt(0);
            Elemento<ScrollViewer>("Historial").ScrollToBottom();
        }

        private void Enviar()
        {
            string pregunta = entrada.Text.Trim();
            if (pregunta.Length == 0 || !listo || ocupado || cliente.Pausado || cliente.Detenido) return;
            if (cliente.Integrado && ComandoTutorial(pregunta))
            {
                entrada.Clear();
                return;
            }
            var archivos = adjuntos.ToArray();
            if (Elemento<CheckBox>("FamiliasPdf").IsChecked==true)
            {
                if (!Conversacion.EsPedidoPdf(pregunta,archivos))
                {
                    Aviso("Escribe /sesion-pdf para importar el pedido o desmarca la opción de familias.");
                    return;
                }
                pregunta=Conversacion.ComandoFamilias(pregunta);
            }
            if (Conversacion.EsPedidoPdf(pregunta,archivos) &&
                Conversacion.ConFamilias(pregunta) && !conectado)
            {
                Aviso("Activa «Usar "+perfil.Proveedor+"» para asignar familias. El PDF sigue adjunto.");
                return;
            }
            if (!ValidarAdjuntos(pregunta) || salir || falloPuesto || cliente.Detenido) return;
            Mensaje(pregunta + (archivos.Length==0 ? "" : "\n" +
                string.Join("\n",Array.ConvertAll(archivos,a=>a.Etiqueta))), true);
            entrada.Clear();
            QuitarAdjuntos();
            ProcesarPregunta(pregunta, archivos);
        }

        private async void ProcesarPregunta(string pregunta, params Adjunto[] archivos)
        {
            if (salir || falloPuesto || ocupado || cliente.Detenido) return;
            ocupado = true;
            Actualizar();
            if (opcionesProveedor!=null)
            {
                opcionesProveedor.IsEnabled = false;
                opcionesProveedor.Visibility = Visibility.Collapsed;
                opcionesProveedor = null;
            }
            var espera = Elemento<TextBlock>("Espera");
            espera.Text = "Consultando…";
            string respuesta;
            try { respuesta = await conversacion.Responder(pregunta, conectado, archivos); }
            catch (TaskCanceledException) { respuesta = "Tiempo agotado. Comprueba el estado antes de reintentar."; }
            catch (Exception e)
            {
                respuesta = "No se pudo completar la consulta (" + e.GetType().Name +
                    "). Comprueba la conexión y revisa la aplicación antes de reintentar.";
            }
            if (cliente.Detenido) { Salir(); return; }
            if (salir || falloPuesto) return;
            actividad.Indicar(respuesta.StartsWith("Error:") || respuesta.Contains("(HTTP ") ||
                respuesta.StartsWith("No se pudo") || respuesta.StartsWith("Fallo de conexión") ?
                "Revisa el error en el chat" : "Turno terminado · consulta el chat");
            espera.Text = "";
            Mensaje(respuesta, false);
            if (cliente.Seleccion!=null) MostrarProveedores(cliente.Seleccion);
            if (conversacion.AlmacenVentasDia!=null) MostrarOpcionesListado(conversacion.AlmacenVentasDia);
            if (cliente.ListadoPropuesto!=null) MostrarOpcionesListado(null,cliente.ListadoPropuesto);
            if (cliente.PropuestaFiltro!=null) MostrarFiltro(cliente.PropuestaFiltro);
            if (cliente.Archivo != null) MostrarArchivo(cliente.Archivo);
            if (cliente.JsonConsulta != null)
                MostrarArchivo(new Adjunto("Consulta.json",System.Text.Encoding.UTF8.GetBytes(cliente.JsonConsulta)));
            if (cliente.Fotos != null && cliente.Fotos.Count > 0) MostrarFotos();
            if (conversacion.LoteComprasListo) MostrarLoteCompras();
            ocupado = false;
            Actualizar();
            if (!ventana.IsVisible && !cliente.Aislado)
                icono.ShowBalloonTip(4500, "Asistente de ViraCash",
                    "Ya tienes una respuesta. Pulsa para verla.", Forms.ToolTipIcon.Info);
            else if (ventana.IsActive) entrada.Focus();
        }

        private void Salir()
        {
            if (!salir)
            {
                salir = true;
                LiberarDictado("");
                icono.Visible = false;
                Application.Current.Shutdown();
            }
        }

        public void Dispose()
        {
            cerrandoGuia = true;
            relojTutorial.Stop();
            icono.Visible = false;
            LiberarDictado("");
            CambiarLectura(false,null);
            plazo.Stop();
            icono.Icon.Dispose();
            icono.ContextMenuStrip.Dispose();
            icono.Dispose();
            actividad.Dispose();
            conversacion.Dispose();
            cliente.Dispose();
        }
    }
}
