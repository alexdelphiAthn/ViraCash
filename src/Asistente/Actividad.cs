using System;
using System.Collections.Generic;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;

namespace ViraCash.Asistente
{
    // Canal local de una sola imagen. No se conecta a los proveedores de IA.
    internal sealed class VistaPuesto : IDisposable
    {
        private const int Cabecera = 16, AnchoMax = 1440, AltoMax = 900;
        private IntPtr mapa;
        private int numero;
        private WriteableBitmap imagen;
        private readonly Image destino;
        private readonly TextBlock aviso, hora;
        private readonly DispatcherTimer reloj = new DispatcherTimer {
            Interval = TimeSpan.FromMilliseconds(500) };
        private DateTime peticion;

        [DllImport("kernel32.dll")]
        private static extern IntPtr MapViewOfFile(IntPtr h, uint acceso, uint alto,
            uint bajo, UIntPtr bytes);
        [DllImport("kernel32.dll")]
        private static extern bool CloseHandle(IntPtr h);
        [DllImport("kernel32.dll")]
        private static extern bool UnmapViewOfFile(IntPtr direccion);

        public VistaPuesto(Window ventana, bool aislado)
        {
            destino = (Image)ventana.FindName("Imagen");
            aviso = (TextBlock)ventana.FindName("Aviso");
            hora = (TextBlock)ventana.FindName("Hora");
            if (aislado)
            {
                foreach (string arg in Environment.GetCommandLineArgs())
                {
                    long id;
                    if (!arg.StartsWith("--vista=", StringComparison.Ordinal) ||
                        !long.TryParse(arg.Substring(8), out id) || id <= 0) continue;
                    IntPtr h = new IntPtr(id);
                    try {
                        mapa = MapViewOfFile(h, 2, 0, 0,
                            new UIntPtr((uint)(Cabecera + AnchoMax * AltoMax * 4)));
                    } finally { CloseHandle(h); }
                    break;
                }
            }
            if (mapa == IntPtr.Zero)
                aviso.Text = aislado ? "Vista no disponible para esta sesión." :
                    "Estás en modo visible. Las operaciones se realizan en tu ventana de ViraCash.";
            reloj.Tick += delegate { Leer(); };
            ventana.IsVisibleChanged += delegate { Cambiar(ventana); };
            ventana.StateChanged += delegate { Cambiar(ventana); };
        }

        private void Cambiar(Window ventana)
        {
            if (mapa == IntPtr.Zero) return;
            if (ventana.IsVisible && ventana.WindowState != WindowState.Minimized)
            {
                if (!reloj.IsEnabled) { Pedir(); reloj.Start(); }
            }
            else Ocultar("Esperando la primera imagen…");
        }

        private void Pedir()
        {
            numero = numero == int.MaxValue ? 1 : numero + 1;
            peticion = DateTime.UtcNow;
            Thread.MemoryBarrier();
            Marshal.WriteInt32(mapa, 0, numero);
        }

        private void Leer()
        {
            if (mapa == IntPtr.Zero || !reloj.IsEnabled) return;
            if (Marshal.ReadInt32(mapa, 4) != numero)
            {
                if ((DateTime.UtcNow - peticion).TotalSeconds > 2.5)
                    hora.Text = imagen == null ? "Puesto ocupado" : "Última vista · puesto ocupado";
                return;
            }
            Thread.MemoryBarrier();
            int ancho = Marshal.ReadInt32(mapa, 8), alto = Marshal.ReadInt32(mapa, 12);
            if (ancho <= 0 || alto <= 0 || ancho > AnchoMax || alto > AltoMax)
            {
                destino.Source = imagen = null;
                aviso.Text = "No hay una ventana disponible para mostrar en este momento.";
                hora.Text = "";
            }
            else
            {
                if (imagen == null || imagen.PixelWidth != ancho || imagen.PixelHeight != alto)
                    imagen = new WriteableBitmap(ancho, alto, 96, 96, PixelFormats.Bgr32, null);
                imagen.WritePixels(new Int32Rect(0, 0, ancho, alto), IntPtr.Add(mapa, Cabecera),
                    ancho * alto * 4, ancho * 4);
                destino.Source = imagen;
                aviso.Text = "";
                hora.Text = "En directo · " + DateTime.Now.ToString("HH:mm:ss");
            }
            Pedir();
        }

        public void Ocultar(string mensaje)
        {
            reloj.Stop();
            if (mapa != IntPtr.Zero) Marshal.WriteInt32(mapa, 0, 0);
            destino.Source = imagen = null;
            aviso.Text = mensaje;
            hora.Text = "";
        }

        public void Dispose()
        {
            Ocultar("Puesto desconectado.");
            if (mapa != IntPtr.Zero) UnmapViewOfFile(mapa);
            mapa = IntPtr.Zero;
        }
    }

    internal sealed class Actividad : IDisposable
    {
        private readonly Window ventana;
        private readonly VistaPuesto vista;
        private readonly StackPanel lista;
        private readonly ClienteMcp cliente;
        private readonly Button pausa, detener;
        private string operacion = "Conectando con ViraCash…";
        private bool saliendo;
        private readonly string[] detalles = {
            "La pausa se aplica antes de la próxima operación.",
            "Se completará el paso ya enviado. No se iniciarán nuevos pasos." };
        private static readonly Dictionary<string,string> nombres = new Dictionary<string,string> {
            {"openai","Consultando a OpenAI"}, {"claude","Consultando a Claude"},
            {"calcular_margen","Calcular el margen"}, {"precio_objetivo","Calcular el precio"},
            {"simular_descuento","Simular un descuento"}, {"consultar_seleccion","Consultar la selección"},
            {"crear_archivo","Preparar un archivo para guardar"},
            {"fotos_stock","Buscar fotos del catálogo con existencias"},
            {"fotos_vendidos","Ordenar por ventas y buscar fotos"},
            {"consultar_catalogo","Contar artículos con la API local de ViraCash"},
            {"consulta_sql","Consultar datos por SQL"},
            {"comparar_temporadas","Comparar ventas y compras al mismo día de cada temporada"},
            {"ranking_ventas","Consultar ventas por familia, proveedor y artículo"},
            {"totales_tpv","Calcular por SQL los cobros netos por forma de pago"},
            {"margen2_temporada","Calcular Margen2 de temporada por proveedor"},
            {"crear_pedidos_faltas","Calcular y revisar pedidos de compra por faltas"},
            {"pedido_por_ventas","Ventas netas por variante y pedido de compra"},
            {"explorar_programa","Consultar las opciones de ViraCash"},
            {"accion_programa","Acción en la segunda instancia"},
            {"enlace_documento_local","Abrir documento en la ventana del usuario"},
            {"enlace_articulo_local","Abrir artículo en la ventana del usuario"},
            {"proponer_filtro","Proponer filtro para tu lista"},
            {"abrir_albaranes","Abrir y filtrar Compras / Albaranes en tu ventana"},
            {"limites_sesion","Comprobar el alcance de tu sesión"},
            {"articulos_sin_familia","Contar y filtrar artículos sin familia en tu ventana"},
            {"preparar_inventario","Preparar recuento por familia y almacén"},
            {"preparar_inventario_negativos","Previsualizar negativos en tu ventana"},
            {"proponer_listado","Comprobar el listado para tu ventana"},
            {"preparar_listado","Preparar listado y filtros en tu ventana"},
            {"ocr_pedido","Leer el PDF con el OCR local de ViraCash"},
            {"importar_pedido_pdf","Verificar el pedido en tu ventana de ViraCash"},
            {"familias_sesion","Consultar las familias activas para las líneas de compra"},
            {"preparar_tarifas","Calcular precios y preparar la sesión de tarifas"},
            {"ventas_tpv_hoy","Abrir las ventas de hoy en tu ventana"},
            {"servir_pedidos","Revisar entregas de pedidos de venta mayor"},
            {"crear_pestana","Diseñar y publicar una pestaña de Consultoría"},
            {"aplicar_filtro_local","Reemplazar el filtro de tu lista"},
            {"restaurar_filtro_local","Restaurar el filtro anterior"},
            {"crear_documento","Revisar el documento y sus líneas"},
            {"crear_sesion_compra","Preparar sesión de compra en borrador"},
            {"recomendar_familia","Comparar foto y árbol de familias"},
            {"alta_talla","Comprobar talla y colección"},
            {"operar_ficha","Ejecutar una acción de la ficha"},
            {"crear_campana","Comprobar la promoción en el TPV"},
            {"stock_zapatos_talla","Contar pares por talla y familia de zapatos en Ctrl+E"},
            {"ultimo_pedido_compra","Consultar el último pedido al proveedor y sus líneas"},
            {"abrir_ficha_visible","Abrir la ficha en la ventana del usuario"},
            {"alta_ficha_visible","Iniciar un alta sin guardar en la ventana del usuario"},
            {"pedidos_pendientes","Comparar pedidos pendientes y existencias"},
            {"analizar_proveedores","Comparar ventas, margen y stock por proveedor"},
            {"consultar_codigo","Seguir las llamadas de ViraCash hasta el código SQL"},
            {"criterios_informe","Verificar filtros en los procedimientos instalados"},
            {"preparar_incidencia","Revisar el borrador para soporte"},
            {"proponer_descuento","Proponer un descuento"}, {"analizar_catalogo","Analizar el catálogo"},
            {"activar_promociones","Revisar el lote de promociones"},
            {"analizar_articulo","Analizar stock, precio y ventas"},
            {"opciones_suite","Consultar el menú de la aplicación externa"},
            {"accion_suite","Solicitar una acción en la aplicación externa"},
            {"sin_acceso_suite","Acción externa bloqueada en el modo aislado"},
            {"buscar_menu","Buscar en los menús"}, {"informes","Buscar informes y listados"},
            {"abrir_menu","Solicitar apertura de un menú"},
            {"ver_pantalla","Consultar la ventana activa"}, {"pulsar_control","Solicitar una pulsación"},
            {"escribir_campo","Solicitar la edición de un campo"}, {"columnas_visibles","Consultar columnas"},
            {"resumir_columna","Calcular el resumen de una columna"},
            {"ver_consultoria","Consultar diseños de Consultoría"},
            {"rotulo_consultoria","Revisar un rótulo de Consultoría"},
            {"ver_informe","Consultar el informe abierto"}, {"editar_informe","Editar el informe"},
            {"editar_excel","Editar una celda"}, {"nueva_promocion","Preparar una promoción"}
        };

        private T Elemento<T>(string nombre) where T : FrameworkElement
        {
            return (T)ventana.FindName(nombre);
        }

        public Actividad(ClienteMcp canal, Window chat, Action abrirChat, Action cambiarPausa,
            Action terminar)
        {
            cliente = canal;
            using (var recurso = Assembly.GetExecutingAssembly().GetManifestResourceStream("Actividad.xaml"))
                ventana = (Window)XamlReader.Load(recurso);
            ventana.Icon = chat.Icon;
            Elemento<Image>("Logo").Source = chat.Icon;
            var zona = SystemParameters.WorkArea;
            ventana.Width = Math.Min(ventana.Width, zona.Width);
            ventana.Height = Math.Min(ventana.Height, zona.Height);
            if (!cliente.Aislado) Elemento<TextBlock>("Origen").Text = "ViraCash  ·  Ventana visible";
            lista = Elemento<StackPanel>("Historial");
            vista = new VistaPuesto(ventana, canal.Aislado);
            pausa = Elemento<Button>("Pausa");
            detener = Elemento<Button>("Detener");
            Elemento<Button>("Chat").Click += delegate { abrirChat(); };
            pausa.Click += delegate {
                cambiarPausa();
                Anotar(cliente.Pausado ? "Pausa solicitada" : "Asistente reanudado");
                Actualizar();
            };
            detener.Click += delegate {
                if (MessageBox.Show(ventana, "Se cerrará el asistente al terminar el paso ya enviado. " +
                    "Los cambios guardados se conservan. Puedes iniciarlo de nuevo desde Ayuda.",
                    "¿Detener el asistente?", MessageBoxButton.YesNo, MessageBoxImage.Question,
                    MessageBoxResult.No) == MessageBoxResult.Yes) terminar();
            };
            ventana.Closing += delegate(object s, System.ComponentModel.CancelEventArgs e) {
                if (!saliendo) { e.Cancel = true; ventana.Hide(); }
            };
            ventana.PreviewKeyDown += delegate(object s, KeyEventArgs e) {
                if (e.Key == Key.Escape) { ventana.Hide(); e.Handled = true; }
            };
            canal.ActividadSolicitada += delegate {
                ventana.Dispatcher.BeginInvoke((Action)Mostrar);
            };
            canal.Apertura += delegate(string ruta) { Indicar("Apertura solicitada · " + ruta); };
            canal.Operacion += delegate(string nombre) {
                string texto;
                Indicar(nombres.TryGetValue(nombre, out texto) ? texto : "Operación local");
            };
            Indicar(operacion);
        }

        public void Mostrar()
        {
            if (saliendo) return;
            if (!ventana.IsVisible) ventana.Show();
            if (ventana.WindowState == WindowState.Minimized) ventana.WindowState = WindowState.Normal;
            ventana.Activate();
        }

        private void Anotar(string texto)
        {
            // Etiquetas locales y rutas del menú, sin contenido de consultas ni documentos.
            var fila = new DockPanel { Margin = new Thickness(0,0,6,12) };
            fila.Children.Add(new TextBlock { Text = DateTime.Now.ToString("HH:mm:ss"),
                Foreground = new SolidColorBrush(Color.FromRgb(85,109,99)),
                FontSize = 12, Width = 59, Margin = new Thickness(0,1,0,0) });
            fila.Children.Add(new TextBlock { Text = texto, TextWrapping = TextWrapping.Wrap });
            lista.Children.Insert(0, fila);
            if (lista.Children.Count > 100) lista.Children.RemoveAt(100);
        }

        public void Indicar(string texto)
        {
            operacion = texto;
            Anotar(texto);
            Actualizar();
        }

        private void Actualizar()
        {
            pausa.Content = cliente.Pausado ? "Reanudar" : "Pausar";
            detener.IsEnabled = pausa.IsEnabled = !cliente.Detenido;
            Elemento<TextBlock>("Estado").Text = cliente.Detenido ? "Deteniendo el asistente…" :
                (cliente.Pausado ? "En pausa · " : "") + operacion;
            Elemento<TextBlock>("Detalle").Text = detalles[cliente.Pausado || cliente.Detenido ? 1 : 0];
            Elemento<System.Windows.Shapes.Ellipse>("Punto").Fill =
                cliente.Pausado ? Brushes.DarkGoldenrod : Brushes.SeaGreen;
        }

        public void Desconectar()
        {
            vista.Dispose();
            Indicar("Segunda instancia desconectada");
            pausa.IsEnabled = false;
        }

        public void Dispose()
        {
            saliendo = true;
            vista.Dispose();
            ventana.Close();
        }
    }
}
