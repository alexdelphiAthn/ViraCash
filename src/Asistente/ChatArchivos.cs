using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using Microsoft.Win32;
using Mapa = System.Collections.Generic.Dictionary<string, object>;

namespace ViraCash.Asistente
{
    internal sealed partial class Chat
    {
        private readonly List<Adjunto> adjuntos = new List<Adjunto>();

        private void ActualizarOpcionFamilias()
        {
            var opcion=Elemento<CheckBox>("FamiliasPdf");
            opcion.IsChecked=false;
            opcion.Visibility=cliente.Integrado && adjuntos.Count==1 &&
                adjuntos[0].Extension==".pdf" ? Visibility.Visible : Visibility.Collapsed;
        }

        private void PrepararArchivos()
        {
            Elemento<CheckBox>("FamiliasPdf").Checked += delegate {
                if (string.IsNullOrWhiteSpace(entrada.Text)) entrada.Text="/sesion-pdf";
            };
            Elemento<Button>("Adjuntar").Click += delegate {
                var dlg = new OpenFileDialog {Multiselect=true,Title="Adjuntar al mensaje",
                    Filter="Todos los archivos|*.*|Excel y datos|*.xlsx;*.xlsm;*.xls;*.csv;*.tsv"};
                if (dlg.ShowDialog(ventana)==true) AnadirArchivos(dlg.FileNames);
            };
            ventana.AllowDrop = true;
            ventana.PreviewDragOver += (s,e) => {
                if (!e.Data.GetDataPresent(DataFormats.FileDrop)) return;
                e.Effects = sol.IsEnabled ? DragDropEffects.Copy : DragDropEffects.None;
                e.Handled = true;
            };
            ventana.PreviewDrop += (s,e) => {
                var rutas=e.Data.GetData(DataFormats.FileDrop) as string[];
                if (rutas==null) return;
                e.Handled=true;
                if (sol.IsEnabled) AnadirArchivos(rutas);
            };
        }

        private void Aviso(string texto)
        {
            MessageBox.Show(ventana,texto,"Archivos · ViraCash",MessageBoxButton.OK,
                MessageBoxImage.Information);
        }

        private void AnadirArchivos(string[] rutas)
        {
            foreach (string ruta in rutas)
            {
                if (adjuntos.Count>=5) { Aviso("Puedes adjuntar hasta cinco archivos."); break; }
                try { AnadirAdjunto(Adjunto.Leer(ruta)); }
                catch (InvalidDataException e) { Aviso(e.Message); }
                catch (Exception e)
                {
                    System.Diagnostics.Trace.TraceWarning("Adjuntar: "+e.GetType().Name);
                    Aviso("No se pudo leer el archivo. Comprueba los permisos y que no esté bloqueado.");
                }
            }
            entrada.Focus();
        }

        private static Button Boton(string texto)
        {
            return new Button {Content=texto,FontSize=12,Padding=new Thickness(7,4,7,4),
                Margin=new Thickness(5,0,0,0),VerticalAlignment=VerticalAlignment.Center};
        }

        private void AnadirAdjunto(Adjunto a)
        {
            if (!sol.IsEnabled) return;
            if (adjuntos.Count>=5 || a.Datos.Length>Adjunto.MaxBytes ||
                adjuntos.Sum(x=>x.Datos.Length)+a.Datos.Length>20*1024*1024)
            {
                Aviso("Hasta 5 archivos, 10 MB por archivo y 20 MB en total.");
                return;
            }
            adjuntos.Add(a);
            ActualizarOpcionFamilias();
            var fila=new DockPanel {Margin=new Thickness(0,0,0,6)};
            var quitar=Boton("×");
            quitar.ToolTip="Quitar del mensaje";
            quitar.Click += delegate {
                adjuntos.Remove(a);
                ActualizarOpcionFamilias();
                Elemento<StackPanel>("Adjuntos").Children.Remove(fila);
            };
            var copiar=Boton("Copia");
            copiar.ToolTip="Guardar una copia local";
            copiar.Click += delegate { GuardarArchivo(a); };
            DockPanel.SetDock(quitar,Dock.Right);
            DockPanel.SetDock(copiar,Dock.Right);
            fila.Children.Add(quitar);
            fila.Children.Add(copiar);
            fila.Children.Add(new TextBlock {Text=a.Nombre+"\n"+a.Modo(perfil.Claude),
                TextTrimming=TextTrimming.CharacterEllipsis,FontSize=12, ToolTip=a.Etiqueta});
            Elemento<StackPanel>("Adjuntos").Children.Add(fila);
        }

        private void QuitarAdjuntos()
        {
            adjuntos.Clear();
            ActualizarOpcionFamilias();
            Elemento<StackPanel>("Adjuntos").Children.Clear();
        }

        private bool ConfirmarAdjuntos(string pregunta)
        {
            if (adjuntos.Count==0 || pregunta.Equals("/zip",StringComparison.OrdinalIgnoreCase)) return true;
            if (Conversacion.EsPedidoPdf(pregunta,adjuntos.ToArray())) return true;
            if (adjuntos.Any(a=>a.Modo(perfil.Claude)=="Solo local"))
            {
                Aviso("Hay archivos de uso local. Puedes guardar una copia o reunirlos con /zip. " +
                    "Quita los marcados como «Solo local» para consultar los demás.");
                return false;
            }
            if (!conectado || pregunta.StartsWith("/"))
            {
                Aviso("Para analizar los archivos marca «Usar "+perfil.Proveedor+
                    "» y escribe una pregunta. También puedes usar /zip sin conexión.");
                return false;
            }
            return MessageBox.Show(ventana,"¿Enviar este mensaje y los datos indicados a "+
                perfil.Proveedor+"?\n"+perfil.Direccion+"\n\n"+
                string.Join("\n",adjuntos.Select(a=>a.Etiqueta+" · "+a.Modo(perfil.Claude)))+
                "\n\nRevisa los datos privados. El texto se limita a 60 000 caracteres por archivo. "+
                "Solo podrás recibir una respuesta o un archivo en este turno.",
                "Confirmar envío",MessageBoxButton.YesNo,MessageBoxImage.Question,
                MessageBoxResult.No)==MessageBoxResult.Yes;
        }

        private void GuardarArchivo(Adjunto a)
        {
            try
            {
                var dlg=new SaveFileDialog {FileName=a.Nombre,DefaultExt=a.Extension,AddExtension=true,
                    OverwritePrompt=true,Title="Guardar una copia",Filter="Todos los archivos|*.*"};
                if (dlg.ShowDialog(ventana)==true) File.WriteAllBytes(dlg.FileName,a.Datos);
            }
            catch (Exception e)
            {
                System.Diagnostics.Trace.TraceWarning("Guardar: "+e.GetType().Name);
                Aviso("No se ha podido guardar el archivo. Elige otro destino.");
            }
        }

        private void MostrarArchivo(Adjunto a)
        {
            var caja = new StackPanel();
            caja.Children.Add(new TextBlock {Text=a.Etiqueta,TextWrapping=TextWrapping.Wrap,
                FontWeight=FontWeights.SemiBold,Margin=new Thickness(0,0,0,8)});
            var fila=new StackPanel {Orientation=Orientation.Horizontal};
            var guardar=Boton("Guardar como…");
            guardar.Margin=new Thickness(0);
            guardar.Click += delegate { GuardarArchivo(a); };
            fila.Children.Add(guardar);
            if (a.Datos.Length<=Adjunto.MaxBytes)
            {
                var adjuntar=Boton("Adjuntar al chat");
                adjuntar.Click += delegate { AnadirAdjunto(a); entrada.Focus(); };
                fila.Children.Add(adjuntar);
            }
            caja.Children.Add(fila);
            Elemento<StackPanel>("Mensajes").Children.Add(Tarjeta(caja));
            Elemento<ScrollViewer>("Historial").ScrollToBottom();
        }

        private static Border Tarjeta(UIElement contenido)
        {
            return new Border {Child=contenido,Background=Brushes.White,
                Padding=new Thickness(10),CornerRadius=new CornerRadius(10),
                Margin=new Thickness(0,0,0,8)};
        }

        private static string CampoFoto(Mapa datos, string campo)
        {
            object valor;
            return datos.TryGetValue(campo,out valor) ? valor as string ?? "" : "";
        }

        private void MostrarFotos()
        {
            var panel=new StackPanel();
            foreach (Mapa datos in cliente.Fotos)
            {
                var fila = new DockPanel();
                string codigo=CampoFoto(datos,"articulo"), sku=CampoFoto(datos,"sku");
                string origen=CampoFoto(datos,"origen"), png=CampoFoto(datos,"png");
                var zona = new Border {Width=94,Height=94,Margin=new Thickness(0,0,12,0),
                    Background=new SolidColorBrush(Color.FromRgb(244,247,246))};
                if (!string.IsNullOrEmpty(png))
                {
                    try
                    {
                        byte[] bytes=Convert.FromBase64String(png);
                        var imagen=new BitmapImage();
                        using (var flujo=new MemoryStream(bytes))
                        {
                            imagen.BeginInit();
                            imagen.CacheOption=BitmapCacheOption.OnLoad;
                            imagen.StreamSource=flujo;
                            imagen.DecodePixelWidth=240;
                            imagen.EndInit();
                            imagen.Freeze();
                        }
                        var ver=new Button {Content=new Image {Source=imagen,Stretch=Stretch.Uniform},
                            Padding=new Thickness(2),ToolTip="Guardar foto…"};
                        ver.Click += delegate { GuardarArchivo(new Adjunto(
                            Archivos.Nombre(sku=="" ? codigo : sku,"png"),bytes)); };
                        zona.Child=ver;
                    }
                    catch (Exception e)
                    {
                        System.Diagnostics.Trace.TraceWarning("Miniatura: "+e.GetType().Name);
                        origen="Imagen no disponible";
                    }
                }
                if (zona.Child==null) zona.Child=new TextBlock {Text="Sin foto",FontSize=12,
                    HorizontalAlignment=HorizontalAlignment.Center,VerticalAlignment=VerticalAlignment.Center};
                fila.Children.Add(zona);
                var detalle=new StackPanel {VerticalAlignment=VerticalAlignment.Center};
                detalle.Children.Add(new TextBlock {Text=CampoFoto(datos,"dato"),FontWeight=FontWeights.Bold,
                    Foreground=new SolidColorBrush(Color.FromRgb(8,109,84)),TextWrapping=TextWrapping.Wrap});
                detalle.Children.Add(new TextBlock {Text=CampoFoto(datos,"nombre"),TextWrapping=TextWrapping.Wrap});
                detalle.Children.Add(new TextBlock {Text="Ref. "+codigo+
                    (string.IsNullOrEmpty(sku) || sku==codigo ? "" : " · "+sku)+
                    (origen=="Sin foto" ? "" : "\n"+origen),TextWrapping=TextWrapping.Wrap,FontSize=12});
                fila.Children.Add(detalle);
                panel.Children.Add(Tarjeta(fila));
            }
            var lista=Elemento<StackPanel>("Mensajes");
            var cabecera=(FrameworkElement)lista.Children[lista.Children.Count-1];
            lista.Children.Add(panel);
            ventana.Dispatcher.BeginInvoke(System.Windows.Threading.DispatcherPriority.Loaded,
                new Action(()=>cabecera.BringIntoView()));
        }
    }
}
