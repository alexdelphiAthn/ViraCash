using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using Mapa = System.Collections.Generic.Dictionary<string, object>;

namespace ViraCash.Asistente
{
    internal sealed partial class Conversacion
    {
        // Solo vive en esta conversación. Las claves de compra se toman de las
        // filas del informe, nunca de nombres ni de códigos escritos por el modelo.
        private sealed class CompraMargen
        {
            public string Ambito, Periodo, Alcance;
            public string Almacen="login", Cantidad="5";
            public readonly List<string> Codigos=new List<string>();
            public readonly List<string> Nombres=new List<string>();
            public readonly List<string> Firmas=new List<string>();
            public string Vista, Totales;
            public string Resumen
            {
                get { return Alcance + "\n" + string.Join("\n",Nombres) + "\nHasta " +
                    Cantidad + " referencias por proveedor. Reposición del 100 % de las ventas " +
                    "netas por variante, sin descontar stock ni compras pendientes. Destino " +
                    (Almacen=="login" ? "almacén de tu sesión" : Almacen) + "."; }
            }
        }

        private CompraMargen compraMargen;
        private string ultimoLote;

        internal bool LoteComprasListo
        {
            get { return compraMargen!=null && compraMargen.Firmas.Count==2; }
        }

        private static bool EsGuardarLote(string t)
        {
            return Regex.IsMatch(t,@"^(?:s[ií][, ]+)?(?:/guardar-pedidos|(?:gu[aá]rda|cr[eé]a|gen[eé]ra)(?:los| (?:ambos|los dos|los) pedidos| (?:ambos|los dos))|guardar (?:ambos|los dos|los) pedidos)$");
        }

        private async Task<string> PedidosPorMargen(string texto)
        {
            string t=Regex.Replace(texto.Trim().TrimStart('¿','¡').TrimEnd('.','?','!'),@"\s+"," ").ToLowerInvariant();
            var comando=Regex.Match(t,@"^/pedidos-margen2(?: (\d{1,4}|historico))?(?: ([1-9]|10))?(?: (actual|todas))?$");
            bool nuevo=comando.Success || (Regex.IsMatch(t,@"\bmargen\s*2\b") &&
                Regex.IsMatch(t,@"\b(?:dos|2) (?:pedidos|(?:mejores )?proveedores)\b") &&
                Regex.IsMatch(t,@"\b(?:pedidos?|comprar|reponer)\b") &&
                Regex.IsMatch(t,@"\b(?:m[aá]s vendid[oa]s?|superventas)\b") &&
                Regex.IsMatch(t,@"\b(?:m[aá]s|mayor|mejor|mayores|mejores) margen\s*2\b") &&
                !Regex.IsMatch(t,@"\b(?:no|menos|menor|peor|excepto|solo|excluye|positiv[oa]s?|temporada anterior|invierno|verano|primavera|otoño|20\d\d|meses|semanas|desde|presupuesto|familia|empresa \d+)\b"));
            if (t.StartsWith("/pedidos-margen2") && !comando.Success)
                return "Uso: /pedidos-margen2 180 5 actual";
            if (!nuevo && compraMargen==null)
            {
                if (t=="/guardar-pedidos" || (ultimoLote!=null && EsGuardarLote(t)))
                    return ultimoLote ?? "No hay propuestas pendientes en este chat.";
                return null;
            }
            if (!nuevo && Regex.IsMatch(t,@"^(?:cancelar?|no|d[eé]jalo|olvida los pedidos|/cancelar)$"))
            {
                compraMargen=null;
                return "He descartado las propuestas. No se ha guardado ningún pedido.";
            }
            if (!nuevo && EsGuardarLote(t))
            {
                if (LoteComprasListo)
                    return await EjecutarPedidos(compraMargen,true);
                return compraMargen.Vista ?? PreguntarPeriodo(compraMargen);
            }
            var periodo=Regex.Match(t,@"\b(?:(?:[uú]ltimos )?(\d+) d[ií]as?|(?:todo el )?hist[oó]rico)\b");
            var numero=Regex.Match(t,@"\b(\d+) (?:art[ií]culos|referencias|productos|m[aá]s vendidos)\b");
            var destino=Regex.Match(texto.Trim(),@"\balmac[eé]n (?:de )?(?:c[oó]digo )?([\p{L}\d_-]{1,20})\b",RegexOptions.IgnoreCase);
            bool seguir=Regex.IsMatch(t,@"^(?:(?:s[ií]|vale)[, ]+)?(?:(?:a |para )?(?:los (?:dos|2)|ambos)(?: proveedores)?(?: que (?:me )?(?:has propuesto|propusiste|recomendaste))?|(?:quiero |vamos a )?(?:hacer|preparar|crear|ver) (?:los |ambos |los dos )?pedidos|(?:haz|prepara|crea)(?:los| los pedidos)|s[ií]|vale|me parece bien|1|100 ?%|(?:los )?(?:[uú]ltimos )?\d+(?: d[ií]as?)?|(?:todo el )?hist[oó]rico|(?:los )?\d+ (?:art[ií]culos|referencias|productos|m[aá]s vendidos)(?: por proveedor)?|almac[eé]n [\p{L}\d_-]+|temporada actual)$");
            if (!nuevo && !seguir)
            {
                // No arrastrar una orden de guardado a otro asunto.
                compraMargen=null;
                return null;
            }
            if (nuevo)
            {
                compraMargen=null;
                ultimoLote=null;
                if (Regex.IsMatch(t,@"\b(?:stock|existencias|pendientes|descontar|restar|reservas)\b|%") &&
                    !Regex.IsMatch(t,@"\bsin (?:descontar|restar)\b"))
                    return null;
                string ambito=t.Contains("todas las empresas") || comando.Groups[3].Value=="todas" ? "todas" : "actual";
                string resultado=await mcp.Invocar("margen2_temporada",
                    new Mapa {{"ambito",ambito},{"temporada","actual"}});
                var tabla=mcp.UltimaTabla;
                if (tabla==null || !tabla.ContainsKey("filas")) return resultado;
                var plan=new CompraMargen {Ambito=ambito,Alcance=Convert.ToString(tabla["alcance"])};
                foreach (IList fila in (IList)tabla["filas"])
                {
                    if (fila.Count<7 || fila[6]==null) continue;
                    string codigo=Convert.ToString(fila[0]).Trim();
                    if (codigo.Length==0 || plan.Codigos.Contains(codigo)) continue;
                    decimal porcentaje=Convert.ToDecimal(fila[6],CultureInfo.InvariantCulture);
                    plan.Codigos.Add(codigo);
                    plan.Nombres.Add(codigo+" · "+fila[1]+" · Margen2 "+
                        porcentaje.ToString("0.00",CultureInfo.GetCultureInfo("es-ES"))+" %"+
                        (porcentaje<0 ? " (aún no recupera lo comprado)" : ""));
                    if (plan.Codigos.Count==2) break;
                }
                if (plan.Codigos.Count<2)
                    return resultado+"\nNo hay dos proveedores con código y Margen2 calculable. Sin pedidos.";
                compraMargen=plan;
                Recordar(texto,plan.Resumen,true);
                Pendiente=preguntaProveedores=alcanceProveedores=null;
                compraVentas=null;
                contextoMargen=true;
                ambitoMargen=ambito;
                temporadaMargen="actual";
            }
            var lote=compraMargen;
            string dias=comando.Groups[1].Value;
            if (periodo.Success) dias=periodo.Groups[1].Success ? periodo.Groups[1].Value : "historico";
            if (!nuevo && Regex.IsMatch(t,@"^\d+$") && t!="1") dias=t;
            string cantidad=comando.Groups[2].Value;
            if (numero.Success) cantidad=numero.Groups[1].Value;
            if (dias!="" || cantidad!="" || destino.Success)
            {
                lote.Firmas.Clear();
                lote.Vista=null;
                int n;
                if (dias!="" && dias!="historico" &&
                    (!int.TryParse(dias,out n) || n<1 || n>3650 || n.ToString()!=dias))
                    return "Indica entre 1 y 3650 días o todo el histórico.";
                if (cantidad!="" && !Regex.IsMatch(cantidad,@"^(?:[1-9]|10)$"))
                    return "Indica de 1 a 10 artículos por proveedor.";
                if (dias!="") lote.Periodo=dias;
                if (cantidad!="") lote.Cantidad=cantidad;
                if (destino.Success) lote.Almacen=Regex.IsMatch(destino.Groups[1].Value,
                    @"^(?:login|sesi[oó]n|habitual)$",RegexOptions.IgnoreCase) ? "login" : destino.Groups[1].Value;
            }
            if (!nuevo && (dias!="" || cantidad!="" || destino.Success))
                Recordar(texto,"Dos proveedores ya elegidos. Ventas "+(lote.Periodo ?? "a concretar")+
                    ", "+lote.Cantidad+" referencias por proveedor. Sin guardar.",true);
            if (lote.Periodo==null) return PreguntarPeriodo(lote);
            if (lote.Vista!=null)
            {
                if (!LoteComprasListo || t.Contains("ver ")) return lote.Vista;
                return "Ya están preparadas las dos propuestas.\n"+string.Join("\n",lote.Nombres)+
                    "\n"+lote.Totales+"\nTodavía no se han guardado. Pulsa «Guardar los dos pedidos» para crearlos.";
            }
            return await EjecutarPedidos(lote,false);
        }

        private static string PreguntarPeriodo(CompraMargen lote)
        {
            return lote.Resumen+"\n¿Qué período de ventas uso para preparar los dos pedidos? "+
                "Por ejemplo, «los últimos 180 días» o «todo el histórico». Todavía no he guardado nada.";
        }

        private async Task<string> EjecutarPedidos(CompraMargen lote,bool guardar)
        {
            var salida=new StringBuilder(lote.Resumen);
            salida.AppendLine().AppendLine(lote.Periodo=="historico" ? "Todo el histórico." :
                "Ventas de los últimos "+lote.Periodo+" días.");
            var pedidos=new List<Mapa>();
            if (guardar)
            {
                compraMargen=null;
                ultimoLote="Guardado iniciado. Comprueba los pedidos en Compras antes de repetir.";
            }
            var firmas=new List<string>();
            decimal unidades=0,importe=0;
            int correctos=0;
            for (int i=0;i<2;i++)
            {
                if (mcp.Detenido) break;
                var args=new Mapa {{"proveedor",lote.Codigos[i]},{"cantidad",lote.Cantidad},
                    {"ambito",lote.Ambito},{"periodo",lote.Periodo},{"almacen",lote.Almacen},
                    {"modo",guardar ? "guardar:"+lote.Firmas[i] : "vista"}};
                salida.AppendLine().AppendLine(lote.Nombres[i]);
                string mensaje;
                try { mensaje=await mcp.PedidoDeLote(args); }
                catch (Exception e)
                {
                    System.Diagnostics.Trace.TraceWarning("Pedido por proveedor: "+e.GetType().Name);
                    salida.AppendLine(guardar ? "No se pudo comprobar el guardado. Revisa Compras." :
                        "No se pudo completar la consulta.");
                    break;
                }
                salida.AppendLine(mensaje.Trim());
                var p=mcp.UltimaTabla;
                object estado,codigo,firma,enlace;
                if (p!=null && p.TryGetValue("proveedor",out codigo) && Equals(codigo,lote.Codigos[i]) &&
                    p.TryGetValue("estado",out estado) && p.ContainsKey("lineas"))
                {
                    pedidos.Add(p);
                    if (guardar && Equals(estado,"guardado") && p.TryGetValue("enlace",out enlace))
                    {
                        salida.AppendLine(Convert.ToString(enlace));
                        correctos++;
                    }
                    else if (!guardar && Equals(estado,"propuesta") && p.TryGetValue("firma",out firma) &&
                        Regex.IsMatch(Convert.ToString(firma),@"^[A-Fa-f0-9]{64}$"))
                    {
                        firmas.Add((string)firma);
                        unidades+=Convert.ToDecimal(p["unidades"],CultureInfo.InvariantCulture);
                        importe+=Convert.ToDecimal(p["importeSinIva"],CultureInfo.InvariantCulture);
                    }
                }
                if (guardar && correctos!=i+1) break;
            }
            if (guardar)
            {
                salida.AppendLine().Append("Pedidos confirmados por ViraCash: "+correctos+" de 2. Sin envío al proveedor.");
                if (correctos<2) salida.Append(" Revisa Compras antes de repetir. No se ha reintentado el lote.");
                ultimoLote=salida.ToString();
            }
            else
            {
                if (firmas.Count==2)
                {
                    lote.Totales=string.Format(CultureInfo.GetCultureInfo("es-ES"),
                        "{0} · {1:0.##} unidades · {2:N2} € sin IVA.",
                        lote.Periodo=="historico" ? "Histórico" : lote.Periodo+" días",unidades,importe);
                    salida.AppendLine().AppendLine(lote.Totales).Append("Dos propuestas sin guardar.");
                    lote.Firmas.AddRange(firmas);
                }
                else salida.AppendLine().Append("No hay dos propuestas listas. No se ha guardado ningún pedido.");
                lote.Vista=salida.ToString();
            }
            if (pedidos.Count>0)
            {
                try
                {
                    mcp.Archivo=new Adjunto(guardar ? "Pedidos-por-ventas.json" : "Propuestas-por-ventas.json",
                        Encoding.UTF8.GetBytes(json.Serialize(pedidos)));
                }
                catch (Exception e)
                {
                    System.Diagnostics.Trace.TraceWarning("Adjuntar lote: "+e.GetType().Name);
                    salida.AppendLine().Append("No se pudo adjuntar el JSON. Comprueba el detalle anterior.");
                }
            }
            return salida.ToString();
        }
    }
}
