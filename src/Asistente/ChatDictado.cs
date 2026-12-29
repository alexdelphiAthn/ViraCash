using System;
using System.IO;
using System.Linq;
using System.Speech.Recognition;
using System.Speech.Synthesis;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Threading;

namespace ViraCash.Asistente
{
    internal sealed partial class Chat
    {
        private SpeechRecognitionEngine micro;
        private readonly DispatcherTimer limiteVoz = new DispatcherTimer();
        private bool terminandoVoz, hayTextoVoz, sinEspacioVoz;

        private SpeechSynthesizer altavoz;
        private string ultimaRespuesta;

        private void CambiarLectura(bool activar, Stream audio)
        {
            var boton = Elemento<Button>("Altavoz");
            if (altavoz!=null)
            {
                var anterior = altavoz;
                altavoz = null;
                anterior.SpeakAsyncCancelAll();
                anterior.Dispose();
            }
            if (activar && ventana.IsVisible && micro==null && !salir)
            {
                try
                {
                    var sintetizador = new SpeechSynthesizer();
                    altavoz = sintetizador;
                    var voz = sintetizador.GetInstalledVoices().FirstOrDefault(v =>
                        v.Enabled && v.VoiceInfo.Culture.TwoLetterISOLanguageName=="es");
                    if (voz==null) throw new InvalidOperationException();
                    sintetizador.SelectVoice(voz.VoiceInfo.Name);
                    if (audio==null) sintetizador.SetOutputToDefaultAudioDevice();
                    else sintetizador.SetOutputToWaveStream(audio);
                    LeerRespuesta();
                }
                catch (Exception ex)
                {
                    System.Diagnostics.Trace.TraceWarning("Altavoz: " + ex.GetType().Name);
                    if (altavoz!=null) altavoz.Dispose();
                    altavoz = null;
                    MostrarAvisoVoz("Revisa la salida de audio y las voces en español de Windows.");
                }
            }
            string nombre = altavoz==null ? "Leer respuestas en voz alta" : "Detener y silenciar respuestas";
            boton.ToolTip = nombre;
            System.Windows.Automation.AutomationProperties.SetName(boton,nombre);
            boton.Background = new SolidColorBrush(altavoz==null ?
                Color.FromRgb(21,82,71) : Color.FromRgb(8,132,95));
            Elemento<System.Windows.Shapes.Path>("Sonido").Visibility =
                altavoz==null ? Visibility.Collapsed : Visibility.Visible;
            Elemento<System.Windows.Shapes.Path>("Silencio").Visibility =
                altavoz==null ? Visibility.Visible : Visibility.Collapsed;
        }

        private void LeerRespuesta()
        {
            if (altavoz==null || !ventana.IsVisible || salir || micro!=null ||
                string.IsNullOrWhiteSpace(ultimaRespuesta)) return;
            try
            {
                altavoz.SpeakAsyncCancelAll();
                altavoz.SpeakAsync(ultimaRespuesta);
            }
            catch (Exception ex)
            {
                System.Diagnostics.Trace.TraceWarning("Lectura: " + ex.GetType().Name);
                CambiarLectura(false,null);
                MostrarAvisoVoz("No se pudo leer la respuesta. Revisa la salida de audio.");
            }
        }

        private void PrepararVoz()
        {
            Elemento<Button>("Altavoz").Click += delegate { CambiarLectura(altavoz==null,null); };
            limiteVoz.Tick += delegate { DetenerDictado(); };
            Elemento<Button>("Micro").Click += delegate {
                if (micro == null) IniciarDictado(null);
                else DetenerDictado();
            };
            ventana.IsVisibleChanged += delegate {
                if (!ventana.IsVisible)
                {
                    LiberarDictado("");
                    CambiarLectura(false,null);
                }
            };
            ventana.Deactivated += delegate { LiberarDictado(""); };
        }

        private void MostrarAvisoVoz(string texto)
        {
            var aviso = Elemento<TextBlock>("AvisoVoz");
            aviso.Text = texto;
            aviso.Visibility = texto.Length == 0 ? Visibility.Collapsed : Visibility.Visible;
        }

        private void ActualizarMicro()
        {
            var boton = Elemento<Button>("Micro");
            bool activo = micro != null;
            Elemento<Button>("Altavoz").IsEnabled = !activo;
            boton.IsEnabled = !terminandoVoz && (activo || (listo && !ocupado && !falloPuesto
                && !cliente.Pausado && !cliente.Detenido && !salir));
            string nombre = activo ? "Detener dictado" : "Dictar mensaje";
            System.Windows.Automation.AutomationProperties.SetName(boton,nombre);
            boton.ToolTip = activo ? nombre : "Dictar en español con Windows. Revisa antes de enviar.";
            boton.Background = activo ? new SolidColorBrush(Color.FromRgb(180,45,38)) : Brushes.White;
            Elemento<System.Windows.Shapes.Path>("IconoVoz").Visibility =
                activo ? Visibility.Collapsed : Visibility.Visible;
            Elemento<Border>("PararVoz").Visibility = activo ? Visibility.Visible : Visibility.Collapsed;
        }

        private void IniciarDictado(Stream audio)
        {
            if (micro != null || !ventana.IsVisible || !listo || ocupado || salir ||
                falloPuesto || cliente.Pausado || cliente.Detenido) return;
            try
            {
                CambiarLectura(false,null);
                var idioma = SpeechRecognitionEngine.InstalledRecognizers()
                    .Where(x => x.Culture.TwoLetterISOLanguageName=="es")
                    .OrderByDescending(x => x.Culture.Name=="es-ES").FirstOrDefault();
                if (idioma==null)
                {
                    MostrarAvisoVoz("Instala el reconocimiento de voz en español en Idioma de Windows.");
                    return;
                }
                micro = new SpeechRecognitionEngine(idioma);
                var sesion = micro;
                ocupado = true;
                hayTextoVoz = sinEspacioVoz = false;
                Actualizar();
                MostrarAvisoVoz("Iniciando el dictado…");
                sesion.LoadGrammar(new DictationGrammar());
                sesion.InitialSilenceTimeout = TimeSpan.FromSeconds(8);
                sesion.SpeechRecognized += delegate(object s, SpeechRecognizedEventArgs e) {
                    if (micro != sesion || e.Result == null) return;
                    InsertarDictado(e.Result.Text);
                };
                sesion.RecognizeCompleted += delegate(object s, RecognizeCompletedEventArgs e) {
                    if (micro != sesion) return;
                    LiberarDictado(e.Error!=null ? "Revisa el micrófono y los permisos de voz de Windows." :
                        sinEspacioVoz ? "No cabe la frase completa. Acorta el mensaje." :
                        hayTextoVoz ? "" : "No he entendido la frase. Pulsa el micro para repetirla.");
                    if (ventana.IsActive && !salir) entrada.Focus();
                };
                // La única captura del micrófono empieza al pulsar el botón.
                // La prueba de escritorio utiliza un WAV en memoria.
                if (audio == null) sesion.SetInputToDefaultAudioDevice();
                else sesion.SetInputToWaveStream(audio);
                sesion.RecognizeAsync(RecognizeMode.Multiple);
                MostrarAvisoVoz("Escuchando… Pulsa ■ para terminar y revisar.");
                limiteVoz.Interval = TimeSpan.FromSeconds(45);
                limiteVoz.Start();
            }
            catch (Exception ex)
            {
                System.Diagnostics.Trace.TraceWarning("Dictado: " + ex.GetType().Name);
                const string aviso = "No se pudo iniciar el dictado. Revisa el micrófono, el permiso " +
                    "para aplicaciones de escritorio y el idioma de voz en Windows.";
                if (micro!=null) LiberarDictado(aviso);
                else MostrarAvisoVoz(aviso);
            }
        }

        private void InsertarDictado(string frase)
        {
            if (string.IsNullOrWhiteSpace(frase)) return;
            int pos = entrada.CaretIndex;
            string texto = entrada.Text;
            string nuevo = (pos>0 && !char.IsWhiteSpace(texto[pos-1]) ? " " : "") + frase.Trim();
            if (pos<texto.Length && !char.IsWhiteSpace(texto[pos]) &&
                !char.IsPunctuation(texto[pos])) nuevo += " ";
            if (texto.Length+nuevo.Length > entrada.MaxLength)
            {
                sinEspacioVoz = true;
                DetenerDictado();
                return;
            }
            entrada.Select(pos,0);
            entrada.SelectedText = nuevo;
            entrada.CaretIndex = pos+nuevo.Length;
            int linea = entrada.GetLineIndexFromCharacterIndex(entrada.CaretIndex);
            if (linea>=0) entrada.ScrollToLine(linea);
            hayTextoVoz = true;
        }

        private void DetenerDictado()
        {
            if (micro==null) return;
            limiteVoz.Stop();
            if (terminandoVoz) { LiberarDictado(""); return; }
            terminandoVoz = true;
            ActualizarMicro();
            MostrarAvisoVoz("Terminando el dictado…");
            try
            {
                limiteVoz.Interval = TimeSpan.FromSeconds(4);
                limiteVoz.Start();
                micro.RecognizeAsyncStop();
            }
            catch (InvalidOperationException) { LiberarDictado("El dictado se ha detenido."); }
        }

        private void LiberarDictado(string aviso)
        {
            var sesion = micro;
            if (sesion==null) return;
            micro = null;
            limiteVoz.Stop();
            terminandoVoz = ocupado = false;
            try { sesion.RecognizeAsyncCancel(); }
            catch (InvalidOperationException ex) { System.Diagnostics.Trace.TraceInformation(ex.GetType().Name); }
            finally { sesion.Dispose(); }
            if (!salir)
            {
                MostrarAvisoVoz(aviso);
                Actualizar();
            }
        }
    }
}
