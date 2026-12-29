using System;
using System.IO;
using System.Threading.Tasks;
using System.Net.Http;
using System.Reflection;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Input;
using System.Windows.Markup;
using System.Windows.Interop;
using Forms = System.Windows.Forms;

// csc.exe compila sin proyecto. Indicar el destino permite que Windows
// negocie TLS con la configuración actual del sistema.
[assembly: System.Runtime.Versioning.TargetFramework(".NETFramework,Version=v4.8")]

namespace ViraCash.Asistente
{
    internal sealed class Chat : IDisposable
    {
        private readonly Window ventana;
        private readonly Forms.NotifyIcon icono;
        private readonly ClienteMcp cliente;
        private readonly Conversacion conversacion;
        private readonly PerfilIA perfil;
        private readonly TextBox entrada;
        private readonly TextBlock estado;
        private readonly CheckBox sol;
        private bool ocupado, salir, listo, falloPuesto;
        private Action<bool> responder;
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
            sol.ToolTip = perfil.Modelo + "\n" + perfil.Direccion;
            cliente = new ClienteMcp(integrado);
            conversacion = new Conversacion(cliente,
                new HttpClientHandler {AllowAutoRedirect = false},
                perfil);
            cliente.MostrarSolicitado += delegate {
                ventana.Dispatcher.BeginInvoke((Action)Mostrar);
            };
            cliente.Confirmar = (texto, resolver) => {
                ventana.Dispatcher.BeginInvoke((Action)delegate {
                    if (salir || falloPuesto || responder != null) { resolver(false); return; }
                    responder = resolver;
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
            var menu = new Forms.ContextMenuStrip();
            menu.Items.Add("Abrir chat", null, delegate { Mostrar(); });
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
            entrada.TextChanged += delegate { Actualizar(); };
            entrada.PreviewKeyDown += delegate(object s, KeyEventArgs e) {
                if (e.Key == Key.Enter && Keyboard.Modifiers == ModifierKeys.None)
                {
                    e.Handled = true;
                    Enviar();
                }
            };
            sol.Checked += delegate {
                if (!conversacion.Configurado && !SolicitarClave())
                    sol.IsChecked = false;
                else if (MessageBox.Show(ventana,
                    "Se enviarán los mensajes y resultados de consulta a\n" +
                    perfil.Direccion + "\n\nModelo " + perfil.Modelo +
                    "\n\nEvita datos personales, nóminas y credenciales. " +
                    "¿Conectar para esta conversación?", "Conectar " + perfil.Proveedor,
                    MessageBoxButton.YesNo, MessageBoxImage.Question,
                    MessageBoxResult.No) != MessageBoxResult.Yes) sol.IsChecked = false;
                Actualizar();
            };
            sol.Unchecked += delegate { conversacion.Desconectar(); Actualizar(); };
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
                "Las confirmaciones aparecerán aquí." : integrado ?
                "Busca oportunidades en todo el catálogo o revisa una variante desde Artículos." :
                "Calcula precios o busca una opción en las aplicaciones abiertas. Para editar ViraCash, inicia el chat desde su sesión.";
            if (integrado)
            {
                Ejemplo("Buscar promociones en todo el catálogo", "/promociones");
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

        private bool SolicitarClave()
        {
            var dialogo = new Window {
                Owner = ventana, Title = "Conectar " + perfil.Proveedor, Width = 345,
                WindowStartupLocation = WindowStartupLocation.CenterOwner,
                ResizeMode = ResizeMode.NoResize, SizeToContent = SizeToContent.Height
            };
            var contenido = new StackPanel {Margin = new Thickness(18)};
            var clave = new PasswordBox {Padding = new Thickness(6), MaxLength = 600};
            var boton = new Button {Content="Usar en esta sesión", Padding=new Thickness(9,6,9,6),
                HorizontalAlignment=HorizontalAlignment.Right, Margin=new Thickness(0,14,0,0),
                IsDefault = true, IsEnabled = false};
            contenido.Children.Add(new TextBlock {TextWrapping=TextWrapping.Wrap,
                Margin = new Thickness(0,0,0,12), Text="Clave API para " + perfil.Direccion + ". " +
                "Se usará solo en memoria. El consumo se factura a esa cuenta."});
            contenido.Children.Add(clave);
            contenido.Children.Add(boton);
            dialogo.Content = contenido;
            clave.PasswordChanged += delegate { boton.IsEnabled = clave.SecurePassword.Length > 0; };
            boton.Click += delegate { dialogo.DialogResult = true; };
            dialogo.Loaded += delegate { clave.Focus(); };
            if (dialogo.ShowDialog() == true)
                conversacion.UsarClave(clave.Password.Trim());
            clave.Clear();
            return conversacion.Configurado;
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

        private void Resolver(bool aceptar)
        {
            var enviar = responder;
            if (enviar == null) return;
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
            bool vacio = string.IsNullOrWhiteSpace(entrada.Text);
            Elemento<TextBlock>("Ejemplo").Visibility = vacio ? Visibility.Visible : Visibility.Hidden;
            Elemento<Button>("Enviar").IsEnabled = listo && !ocupado && !vacio;
            Elemento<Button>("Limpiar").IsEnabled = !ocupado && !falloPuesto;
            entrada.IsEnabled = !falloPuesto;
            sol.IsEnabled = listo && !ocupado;
            var lote = Elemento<Button>("ActivarLote");
            lote.Visibility = cliente.LotePendiente ? Visibility.Visible : Visibility.Collapsed;
            lote.IsEnabled = listo && !ocupado && entrada.Text.Length == 0;
            if (listo) estado.Text = (sol.IsChecked == true ? perfil.Proveedor : "Modo local") +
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
            sol.IsChecked = false;
            conversacion.Limpiar();
            Actualizar();
            Elemento<StackPanel>("Mensajes").Children.Clear();
            Elemento<StackPanel>("Bienvenida").Visibility = Visibility.Visible;
            entrada.Clear();
            entrada.Focus();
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
                Child = contenido
            };
            lista.Children.Add(caja);
            if (lista.Children.Count > 80) lista.Children.RemoveAt(0);
            Elemento<ScrollViewer>("Historial").ScrollToBottom();
        }

        private async void Enviar()
        {
            string pregunta = entrada.Text.Trim();
            if (pregunta.Length == 0 || !listo || ocupado) return;
            ocupado = true;
            Mensaje(pregunta, true);
            entrada.Clear();
            Actualizar();
            var espera = Elemento<TextBlock>("Espera");
            espera.Text = "Consultando… Revisa si hay una confirmación pendiente.";
            string respuesta;
            try { respuesta = await conversacion.Responder(pregunta, sol.IsChecked == true); }
            catch (TaskCanceledException) { respuesta = "Tiempo agotado. Comprueba el estado antes de reintentar."; }
            catch (Exception e)
            {
                respuesta = "No se pudo completar la consulta (" + e.GetType().Name +
                    "). Comprueba la conexión y revisa la aplicación antes de reintentar.";
            }
            if (salir || falloPuesto) return;
            espera.Text = "";
            Mensaje(respuesta, false);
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
                icono.Visible = false;
                Application.Current.Shutdown();
            }
        }

        public void Dispose()
        {
            icono.Visible = false;
            plazo.Stop();
            icono.Icon.Dispose();
            icono.ContextMenuStrip.Dispose();
            icono.Dispose();
            conversacion.Dispose();
            cliente.Dispose();
        }
    }
}
