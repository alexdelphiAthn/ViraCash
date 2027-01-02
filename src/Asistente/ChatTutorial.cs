using System;
using System.Collections.Generic;
using System.IO;
using System.Reflection;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Threading;
using Mapa = System.Collections.Generic.Dictionary<string,object>;

namespace ViraCash.Asistente
{
    internal sealed partial class Chat
    {
        private readonly DispatcherTimer relojTutorial = new DispatcherTimer {
            Interval = TimeSpan.FromMilliseconds(1100)
        };
        private readonly Dictionary<string,string[]> parametrosTutorial =
            new Dictionary<string,string[]>(StringComparer.OrdinalIgnoreCase);
        private readonly List<Leccion> temas = new List<Leccion>();
        private bool leyendoGuia, cargandoTemas, cerrandoGuia;
        private int nivel, indicePaso, versionGuia;
        private string firmaGuia, contextoGuia;
        private Leccion leccion;

        private sealed class Leccion
        {
            public string Titulo, Nota, Menu, Accion;
            public string[] Pasos;
            public bool Parametro;
            public Leccion(string titulo, params string[] pasos)
            {
                Titulo = titulo;
                Pasos = pasos;
            }
        }

        private async void EjecutarFichaGuia()
        {
            if (leccion == null || leccion.Menu == null || nivel == 0 || !listo ||
                ocupado || responder != null || cliente.Detenido || cliente.Pausado || falloPuesto) return;
            var destino = leccion;
            ocupado = true;
            Actualizar();
            try
            {
                string resultado = await cliente.FichaVisible(destino.Menu,destino.Accion);
                if (!salir && !cerrandoGuia) Mensaje(resultado,false);
            }
            catch (Exception e)
            {
                if (!(e is IOException || e is InvalidDataException || e is InvalidOperationException ||
                    e is OperationCanceledException)) throw;
                if (!salir && !cerrandoGuia)
                    Mensaje("Comprueba la ficha en ViraCash antes de volver a intentarlo.",false);
            }
            finally
            {
                ocupado = false;
                if (!salir && !cerrandoGuia)
                {
                    Actualizar();
                    ActivarSeguimiento();
                }
            }
        }

        private void ConfigurarTutorial()
        {
            using (var lector = new StreamReader(Assembly.GetExecutingAssembly()
                .GetManifestResourceStream("GuiaParametros.tsv")))
            {
                string linea;
                while ((linea = lector.ReadLine()) != null)
                {
                    var campos = linea.Split('\t');
                    if (campos.Length == 4) parametrosTutorial.Add(campos[0], campos);
                }
            }
            Elemento<StackPanel>("BarraTutorial").Visibility = Visibility.Visible;
            Elemento<Button>("AccionGuia").Click += delegate { EjecutarFichaGuia(); };
            var modo = Elemento<ComboBox>("ModoTutorial");
            Elemento<Button>("AlcanceGuia").Click += delegate {
                if (leccion == null || !leccion.Parametro) return;
                indicePaso = indicePaso == 2 ? 0 : 2;
                DibujarPaso();
            };
            Elemento<Button>("RetrocederGuia").Click += delegate {
                if (indicePaso > 0) { indicePaso--; DibujarPaso(); }
            };
            Elemento<Button>("AvanzarGuia").Click += delegate {
                if (leccion == null) return;
                indicePaso = leccion.Parametro ? (indicePaso == 1 ? 0 : 1) :
                    (indicePaso + 1) % leccion.Pasos.Length;
                DibujarPaso();
            };
            Elemento<ComboBox>("TemasTutorial").SelectionChanged += delegate {
                if (!cargandoTemas) SeleccionarTema();
            };
            relojTutorial.Tick += delegate { LeerGuia(); };
            ventana.IsVisibleChanged += delegate { ActivarSeguimiento(); };
            ventana.SizeChanged += delegate {
                Elemento<ScrollViewer>("ScrollGuia").MaxHeight =
                    Math.Max(86, Math.Min(210, ventana.ActualHeight - 405));
            };
            cliente.TutorialSolicitado += delegate {
                ventana.Dispatcher.BeginInvoke((Action)delegate {
                    if (salir || cerrandoGuia) return;
                    Mostrar();
                    if (nivel == 0) modo.SelectedIndex = 1;
                    else ActivarSeguimiento();
                });
            };
            try
            {
                string ruta = perfil.ArchivoTutorial;
                if (ruta != null && File.Exists(ruta))
                {
                    string valor = File.ReadAllText(ruta);
                    if (valor == "1" || valor == "2") modo.SelectedIndex = valor == "1" ? 1 : 2;
                }
            }
            catch (Exception e)
            {
                if (!(e is IOException || e is UnauthorizedAccessException)) throw;
                modo.ToolTip = "No se pudo leer la preferencia del tutorial.";
            }
            modo.SelectionChanged += delegate {
                CambiarTutorial(modo.SelectedIndex);
                try
                {
                    string ruta = perfil.ArchivoTutorial;
                    if (ruta == null) return;
                    Directory.CreateDirectory(Path.GetDirectoryName(ruta));
                    File.WriteAllText(ruta, nivel.ToString());
                }
                catch (Exception e)
                {
                    if (!(e is IOException || e is UnauthorizedAccessException)) throw;
                    Mensaje("El nivel del tutorial solo se aplicará a esta sesión.", false);
                }
            };
            CambiarTutorial(modo.SelectedIndex);
        }

        private void CambiarTutorial(int nuevo)
        {
            nivel = nuevo;
            Elemento<StackPanel>("Ejemplos").Visibility = nivel == 0 ? Visibility.Visible : Visibility.Collapsed;
            Elemento<TextBlock>("Pista").Visibility = nivel == 0 ? Visibility.Visible : Visibility.Collapsed;
            Elemento<TextBlock>("PistaTutorial").Visibility = nivel == 0 ? Visibility.Collapsed : Visibility.Visible;
            Elemento<Border>("PanelTutorial").Visibility =
                nivel == 0 ? Visibility.Collapsed : Visibility.Visible;
            contextoGuia = null;
            ActualizarInstrucciones();
            ActivarSeguimiento();
        }

        private void ActualizarInstrucciones()
        {
            // Solo vocabulario del catálogo incluido en el ejecutable.
            conversacion.GuiaTutorial = nivel == 0 ? null : "\nTutorial activo. " +
                (nivel == 1 ? "Habla para alguien que empieza. Explica las palabras técnicas, " +
                    "da una acción cada vez, dónde encontrarla y cómo comprobar el resultado. " :
                    "Da una pista práctica breve y cómo verificarla. ") +
                "Si pide aprender, explica sin ejecutar. Si pide que hagas la tarea, hazla " +
                "según sus permisos y explica el resultado. No supongas valores de configuración. " +
                "En parámetros explica el efecto, el alcance y un ejemplo con datos ficticios. " +
                contextoGuia;
        }

        private bool ComandoTutorial(string texto)
        {
            string orden = texto.Trim(' ', '¿', '?', '.', '¡', '!').ToLowerInvariant();
            int valor;
            switch (orden)
            {
                case "/tutorial": case "/tutorial paso a paso": case "activa el tutorial":
                case "modo tutorial": case "soy nuevo": case "soy nueva":
                case "no tengo experiencia": case "guíame paso a paso": valor = 1; break;
                case "/tutorial consejos": case "tengo poca experiencia":
                case "tengo muy poca experiencia": case "modo consejos": valor = 2; break;
                case "/tutorial off": case "/tutorial desactivar":
                case "desactiva el tutorial": case "salir del tutorial": valor = 0; break;
                case "dame un ejemplo": case "ponme un ejemplo": case "a quién afecta":
                case "a quién afecta este parámetro": case "qué hace este ajuste":
                case "para qué sirve este parámetro": case "qué hace este parámetro":
                case "qué hace esta opción": case "explícame este parámetro":
                    if (nivel == 0 || adjuntos.Count != 0 || leccion == null || !leccion.Parametro)
                        return false;
                    Mensaje(texto, true);
                    ExplicarParametro(orden.StartsWith("a quién afecta"));
                    return true;
                default: return false;
            }
            Elemento<ComboBox>("ModoTutorial").SelectedIndex = valor;
            return true;
        }

        private static string AlcanceParametro(string clave)
        {
            if (clave.StartsWith("ia",StringComparison.OrdinalIgnoreCase))
                return "Este ajuste pertenece al perfil del asistente. Al guardar se reinicia el chat de ese perfil.";
            if (clave == "appPrestaShopUrl" || clave == "appListasRegalos" ||
                clave == "appPrestaShopClaveListasRegalos")
                return "Es un ajuste de toda la instalación. Solo un administrador puede cambiarlo seleccionando Todos.";
            return "Revisa «Guardar cambios solo para». El valor propio de un usuario tiene prioridad sobre el de su grupo. " +
                "Después se aplica el de Todos y finalmente el inicial.";
        }

        private async void ExplicarParametro(bool alcance)
        {
            ocupado = true;
            Actualizar();
            try
            {
                var datos = await cliente.LeerTutorial();
                string[] ficha;
                if (TextoLocal(datos,"mensaje") == "OK" &&
                    parametrosTutorial.TryGetValue(TextoLocal(datos,"parametro"),out ficha))
                    Mensaje(ficha[1] + "\n" + (alcance ? AlcanceParametro(ficha[0]) :
                        ficha[2] + "\n\nEjemplo\n" + ficha[3]), false);
                else Mensaje("Selecciona la fila del parámetro que quieres consultar.", false);
            }
            catch (Exception e)
            {
                if (!(e is IOException || e is InvalidDataException ||
                e is InvalidOperationException || e is OperationCanceledException)) throw;
                if (!salir) Mensaje("No he podido comprobar la opción seleccionada.", false);
            }
            finally
            {
                ocupado = false;
                if (!salir) Actualizar();
            }
        }

        private void ActivarSeguimiento()
        {
            relojTutorial.Stop();
            versionGuia++;
            firmaGuia = null;
            if (nivel == 0 || !ventana.IsVisible || salir || cerrandoGuia) return;
            EsperandoGuia("Buscando tu pantalla de ViraCash…");
            if (!listo) return;
            relojTutorial.Start();
            LeerGuia();
        }

        private void EsperandoGuia(string texto)
        {
            contextoGuia = null;
            ActualizarInstrucciones();
            leccion = new Leccion("Tutorial", texto);
            indicePaso = 0;
            Elemento<ComboBox>("TemasTutorial").Visibility = Visibility.Collapsed;
            DibujarPaso();
        }

        private static string TextoLocal(Mapa datos, string clave)
        {
            object valor;
            return datos.TryGetValue(clave,out valor) ? (valor as string ?? "") : "";
        }

        private async void LeerGuia()
        {
            if (leyendoGuia || !listo || ocupado || salir || cerrandoGuia ||
                falloPuesto || cliente.Detenido || cliente.Pausado || responder != null ||
                nivel == 0 || !ventana.IsVisible) return;
            leyendoGuia = true;
            int version = versionGuia;
            try
            {
                var datos = await cliente.LeerTutorial();
                if (version != versionGuia || salir || cerrandoGuia || cliente.Pausado ||
                    cliente.Detenido || ocupado || responder != null) return;
                if (TextoLocal(datos,"mensaje") != "OK" || !datos.ContainsKey("estado") ||
                    !datos.ContainsKey("rutas") || !datos.ContainsKey("acciones"))
                {
                    firmaGuia = null;
                    EsperandoGuia("Abre tu sesión de ViraCash para continuar.");
                    return;
                }
                string firma = new System.Web.Script.Serialization.JavaScriptSerializer().Serialize(datos);
                if (firma == firmaGuia) return;
                firmaGuia = firma;
                PrepararGuia(datos);
            }
            catch (Exception e)
            {
                if (!(e is IOException || e is InvalidDataException ||
                e is InvalidOperationException || e is OperationCanceledException)) throw;
                if (version != versionGuia || salir || cerrandoGuia) return;
                firmaGuia = null;
                EsperandoGuia("No puedo consultar la ventana. Comprueba la conexión con ViraCash.");
            }
            finally { leyendoGuia = false; }
        }

        private static string NombrePantalla(string clase)
        {
            switch (clase)
            {
                case "TfrmMtoArticulos": return "Artículos";
                case "TfrmMtoClientes": return "Clientes";
                case "TfrmMtoProveedores": return "Proveedores";
                case "TfrmMtoInventarios": return "Inventarios";
                case "TfrmMtoComprasSesiones": return "Sesiones de compra";
                case "TfrmMtoPedidosCompra": case "TfrmMtoPedidosCompraInyectada": return "Pedidos de compra";
                case "TfrmMtoAlbaranesCompra": case "TfrmMtoAlbaranesCompraInyectada": return "Albaranes de compra";
                case "TfrmMtoPedidos": return "Pedidos de venta";
                case "TfrmMtoAlbaranes": return "Albaranes de venta";
                case "TfrmStockConsulta": return "Consulta de stock";
                case "TfrmMtoCajaOperacionesHist": return "Operaciones de venta";
                case "TfrmPrintMovVentasArt": return "Ventas por artículos y fechas";
                case "TfrmMtoMenuCaja": return "Menú de caja";
                case "TfrmMtoAppParam": return "Parámetros del entorno";
                case "TfrmMtoCajaParam": return "Parámetros de caja";
                case "TfrmAjustesIA": return "Asistente IA";
                default: return "";
            }
        }

        private void PrepararGuia(Mapa datos)
        {
            var acciones = (Mapa)datos["acciones"];
            var rutas = (Mapa)datos["rutas"];
            string clase = TextoLocal(datos,"clase");
            string pantalla = NombrePantalla(clase);
            string estado = TextoLocal(datos,"estado");
            contextoGuia = pantalla == "" ? "" : "Pantalla visible del usuario: " + pantalla + ". ";
            temas.Clear();
            if (estado == "parametros")
            {
                string[] ficha;
                if (parametrosTutorial.TryGetValue(TextoLocal(datos,"parametro"),out ficha))
                {
                    bool lectura = acciones.ContainsKey("lectura");
                    string alcance = AlcanceParametro(ficha[0]);
                    temas.Add(new Leccion(ficha[1], ficha[2], ficha[3], alcance) {
                        Parametro = true, Nota = lectura ? "Solo lectura en este ámbito." : null
                    });
                    contextoGuia += "Explicación local de la opción seleccionada: " +
                        ficha[1] + ". " + ficha[2] + " Ejemplo ficticio: " + ficha[3] + " " + alcance;
                }
                else if (clase == "TfrmAjustesIA")
                    temas.Add(new Leccion(pantalla, "Selecciona un campo para ver su explicación. " +
                        "Puedes recorrerlos con Tab sin escribir ningún valor.",
                        "Revisa el proveedor y el modelo antes de guardar. La clave se introduce solo en su casilla."));
                else
                    temas.Add(new Leccion(pantalla, "Despliega una categoría y pulsa el nombre de una opción. " +
                        "Aquí verás qué hace y un ejemplo. No necesitas cambiar su valor.",
                        "También puedes buscar por una palabra, por ejemplo «stock», y elegir una fila.",
                        "Comprueba a quién afectaría el cambio en el selector de destino antes de guardar."));
            }
            else if (estado == "inicio")
                temas.Add(new Leccion("¿Qué quieres aprender?", rutas.Count == 0 ?
                    "Abre una de tus pantallas de ViraCash y seguiré tus pasos." :
                    "Elige una tarea para ver su ruta. Si aparece «Abrir ficha», puedes ir directamente.",
                    "Pulsa la chincheta junto al altavoz para mantener la guía a la vista."));
            else if (estado == "informe")
                temas.Add(new Leccion(pantalla == "" ? "Preparar un informe" : pantalla,
                    "Delimita el periodo y revisa qué empresa y almacén entran en la consulta.",
                    "Comprueba los filtros y la agrupación. Si quieres comparar por familia y proveedor, necesitas ambas dimensiones.",
                    "Revisa la vista preliminar antes de imprimir o exportar."));
            else if (estado == "vista")
                temas.Add(new Leccion("Revisar el informe", "Comprueba fechas, filtros y totales antes de usar el resultado.",
                    "Si falta un grupo, vuelve a los filtros y revisa la agrupación."));
            else if (estado == "dialogo")
                temas.Add(new Leccion("Ventana de diálogo", "Revisa lo que te pide la ventana antes de aceptar. " +
                    "Si tienes dudas, dime el nombre de la opción sin copiar datos privados."));
            else if (estado == "alta" || estado == "edicion")
            {
                var pasos = new List<string>();
                pasos.Add(estado == "alta" ? "Es un registro nuevo. Comprueba que no exista ya y revisa los campos obligatorios." :
                    "Estás editando un registro. Verifica que sea el correcto y revisa qué campos has cambiado.");
                if (acciones.ContainsKey("guardar"))
                    pasos.Add("Si los datos son correctos, guarda con " + TextoLocal(acciones,"guardar") +
                        ". El cambio quedará registrado en ViraCash.");
                if (acciones.ContainsKey("cancelar"))
                    pasos.Add("Si no quieres conservar los cambios pendientes, pulsa Cancelar.");
                temas.Add(new Leccion((pantalla == "" ? "Ficha" : pantalla) +
                    (estado == "alta" ? " · Alta" : " · Edición"), pasos.ToArray()));
            }
            else
            {
                var pasos = new List<string>();
                if (clase == "TfrmStockConsulta")
                    pasos.Add("Comprueba almacén, color y talla al comparar el stock de dos variantes.");
                if (clase == "TfrmMtoInventarios")
                    pasos.Add("Comprueba el almacén del recuento. Regularizar cambia existencias, hazlo solo tras revisar las diferencias.");
                if (clase == "TfrmMtoMenuCaja")
                    pasos.Add("Comprueba empresa, almacén y caja antes de comenzar a vender.");
                if (estado == "ficha")
                    pasos.Add(acciones.ContainsKey("lista") ?
                        "La ficha muestra un solo registro. Pulsa Lista para volver a los resultados." :
                        "Comprueba los datos del registro antes de modificarlo.");
                if (acciones.ContainsKey("buscar"))
                    pasos.Add("En «Texto a buscar» escribe parte del nombre o código. Borra el texto para quitar esa búsqueda.");
                if (estado == "lista" && acciones.ContainsKey("ficha"))
                    pasos.Add("Selecciona una fila y pulsa Ficha para consultar sus detalles.");
                if (acciones.ContainsKey("editar"))
                    pasos.Add("Para modificar el registro seleccionado, pulsa " + TextoLocal(acciones,"editar") +
                        ". Si solo quieres verlo, quédate en consulta.");
                if (acciones.ContainsKey("alta"))
                    pasos.Add("Para crear un registro, comprueba primero que no exista y pulsa " + TextoLocal(acciones,"alta") + ".");
                if (pasos.Count == 0) pasos.Add("Puedes preguntarme para qué sirve una opción de esta pantalla. " +
                    "Dime el nombre que ves en el botón o la pestaña.");
                temas.Add(new Leccion((pantalla == "" ? "Pantalla actual" : pantalla) +
                    (estado == "lista" ? " · Lista" : estado == "ficha" ? " · Ficha" : ""), pasos.ToArray()));
            }

            string menuAlta = TextoLocal(acciones,"menuAlta");
            if (menuAlta != "" && acciones.ContainsKey("alta"))
            {
                temas[0].Menu = menuAlta;
                temas[0].Accion = "alta";
            }
            AgregarRuta(rutas,"mnuFamilias","Consultar familias","Revisa la familia antes de añadir otra.");
            AgregarRuta(rutas,"mnuParmetrosdeEntorno","Entender los parámetros del entorno",
                "Busca «stock» y selecciona una opción. Te explicaré su efecto sin modificarla.");
            AgregarRuta(rutas,"mnuCajaParam","Entender los parámetros de caja",
                "Selecciona una opción de caja. Puedes empezar por los avisos de stock.");
            AgregarRuta(rutas,"mnuArticulos","Buscar un artículo","Localiza la referencia por una parte del nombre o el código.");
            AgregarRuta(rutas,"mnuConsultaStocks","Ver existencias","Comprueba el almacén y la variante del artículo.");
            AgregarRuta(rutas,"mnuClientes","Consultar un cliente","Localiza al cliente y revisa su ficha.");
            AgregarRuta(rutas,"mnuProveedores","Consultar un proveedor","Busca una palabra de su razón social.");
            AgregarRuta(rutas,"mnuInventarios","Preparar un inventario","Elige el almacén y revisa el recuento antes de regularizar.");
            AgregarRuta(rutas,"Sesiones1","Preparar una compra","En la sesión puedes revisar los artículos antes de crear el documento.");
            AgregarRuta(rutas,"Pedidos1","Consultar pedidos a proveedores","Un pedido indica lo solicitado, aún puede estar pendiente de recibir.");
            AgregarRuta(rutas,"Albaranes1","Revisar mercancía recibida","Comprueba proveedor y cantidades recibidas contra el pedido.");
            AgregarRuta(rutas,"mnuPedidosVenta","Revisar pedidos de clientes","Localiza el pedido y revisa qué unidades faltan por servir.");
            AgregarRuta(rutas,"mnuAlbaranesVenta","Ver entregas a clientes","Comprueba el cliente y las cantidades del albarán.");
            AgregarRuta(rutas,"mnuMenuCaja","Conocer el TPV","Comprueba en qué caja vas a trabajar.");
            AgregarRuta(rutas,"mnuCajaOperacionesHist","Buscar una venta","Acota las fechas antes de buscar el ticket.");
            AgregarRuta(rutas,"mnuMovVentasArt","Analizar ventas por artículo","Elige las fechas que quieres comparar.");
            AgregarRuta(rutas,"mnuSesionesCambioTarifa","Preparar precios","La sesión sirve para revisar precios propuestos antes de activarlos.");
            AgregarRuta(rutas,"mnuTarifasEspecialesRebajas","Conocer las tarifas especiales","Revisa vigencia y artículos incluidos en la campaña.");
            object disponibles;
            var fichas = datos.TryGetValue("fichas",out disponibles) ?
                disponibles as System.Collections.IList : null;
            foreach (var tema in temas)
                if (tema.Accion == "abrir" && (fichas == null || !fichas.Contains(tema.Menu)))
                    tema.Menu = null;
            ActualizarInstrucciones();
            var lista = Elemento<ComboBox>("TemasTutorial");
            cargandoTemas = true;
            lista.Items.Clear();
            foreach (var tema in temas) lista.Items.Add(tema.Titulo);
            lista.SelectedIndex = 0;
            lista.Visibility = temas.Count > 1 ? Visibility.Visible : Visibility.Collapsed;
            cargandoTemas = false;
            SeleccionarTema();
        }

        private void AgregarRuta(Mapa rutas, string id, string titulo, string consejo)
        {
            string ruta = TextoLocal(rutas,id);
            if (ruta != "")
                temas.Add(new Leccion(titulo, "Abre " + ruta + ".\n" + consejo) {
                    Menu = id, Accion = "abrir", Nota = "La guía se actualizará al abrir la pantalla."
                });
        }

        private void SeleccionarTema()
        {
            int posicion = Elemento<ComboBox>("TemasTutorial").SelectedIndex;
            if (posicion < 0 || posicion >= temas.Count) return;
            leccion = temas[posicion];
            indicePaso = 0;
            DibujarPaso();
        }

        private void DibujarPaso()
        {
            bool ejemplo = leccion.Parametro && indicePaso == 1;
            var lista = Elemento<ComboBox>("TemasTutorial");
            var titulo = Elemento<TextBlock>("TituloGuia");
            bool alcance = leccion.Parametro && indicePaso == 2;
            titulo.Text = (ejemplo ? "Ejemplo · " : alcance ? "Alcance · " : "") + leccion.Titulo;
            titulo.Visibility = lista.IsVisible ? Visibility.Collapsed : Visibility.Visible;
            Elemento<TextBlock>("TextoGuia").Text = leccion.Pasos[indicePaso];
            var nota = Elemento<TextBlock>("NotaGuia");
            nota.Text = leccion.Nota;
            nota.Visibility = String.IsNullOrEmpty(nota.Text) ? Visibility.Collapsed : Visibility.Visible;
            Elemento<ScrollViewer>("ScrollGuia").ScrollToHome();
            var accion = Elemento<Button>("AccionGuia");
            accion.Visibility = leccion.Menu == null ? Visibility.Collapsed : Visibility.Visible;
            accion.Content = leccion.Accion == "alta" ? "+ Nuevo" : "Abrir ficha";
            accion.ToolTip = leccion.Accion == "alta" ?
                "Iniciar un registro nuevo sin guardarlo" : "Abrir en tu ventana de ViraCash";
            var barra = Elemento<DockPanel>("NavegarGuia");
            barra.Visibility = leccion.Pasos.Length > 1 && (nivel == 1 || leccion.Parametro) ?
                Visibility.Visible : Visibility.Collapsed;
            var botonAlcance = Elemento<Button>("AlcanceGuia");
            botonAlcance.Visibility = leccion.Parametro ? Visibility.Visible : Visibility.Collapsed;
            botonAlcance.Content = alcance ? "Ver explicación" : "¿A quién afecta?";
            Elemento<TextBlock>("PasoGuia").Text = leccion.Parametro ? "" :
                "Paso " + (indicePaso + 1) + " de " + leccion.Pasos.Length;
            Elemento<Button>("RetrocederGuia").Visibility = indicePaso > 0 && !leccion.Parametro ?
                Visibility.Visible : Visibility.Collapsed;
            Elemento<Button>("AvanzarGuia").Content = leccion.Parametro ?
                (ejemplo ? "Ver explicación" : "Ver ejemplo") :
                indicePaso + 1 == leccion.Pasos.Length ? "Volver al inicio" : "Siguiente";
        }
    }
}
