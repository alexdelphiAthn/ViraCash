using System;
using System.IO;
using System.IO.Compression;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;
using System.Xml;
using System.Xml.Linq;

namespace ViraCash.Asistente
{
    // Generación local de libros Open XML, sin automatizar Excel ni ejecutar macros.
    internal static class LibroExcel
    {
        internal sealed class Hoja
        {
            public string Nombre, Titulo;
            public int ColumnaEntrada = -1;
            public bool TieneTotales;
            public int[] ColumnasEnteras;
            public readonly List<object[]> Filas = new List<object[]>();
            public Hoja(string nombre, string titulo, params string[] columnas)
            {
                Nombre = nombre;
                Titulo = titulo;
                Filas.Add(columnas);
            }
        }

        private sealed class Calculo
        {
            public string Formula;
            public decimal? Valor;
            public Calculo(string formula, decimal? valor) { Formula = formula; Valor = valor; }
        }

        private const string NS = "http://schemas.openxmlformats.org/spreadsheetml/2006/main";
        private const string Rel = "http://schemas.openxmlformats.org/officeDocument/2006/relationships";
        private const string Tipos = "application/vnd.openxmlformats-officedocument.spreadsheetml.";
        private static readonly CultureInfo Inv = CultureInfo.InvariantCulture;
        private static readonly string Estilos =
            "<styleSheet xmlns='" + NS + "'><numFmts count='2'>" +
            "<numFmt numFmtId='164' formatCode='dd/mm/yyyy'/>" +
            "<numFmt numFmtId='165' formatCode='#,##0.00##;[Red](#,##0.00##);0'/></numFmts>" +
            "<fonts count='3'><font><sz val='10'/><color rgb='FF15362F'/><name val='Calibri'/></font>" +
            "<font><b/><sz val='10'/><color rgb='FFFFFFFF'/><name val='Calibri'/></font>" +
            "<font><b/><sz val='15'/><color rgb='FF073F35'/><name val='Calibri'/></font></fonts>" +
            "<fills count='6'><fill><patternFill patternType='none'/></fill><fill><patternFill patternType='gray125'/></fill>" +
            Relleno("FF086C54") + Relleno("FFE3F2ED") + Relleno("FFF3F8F6") + Relleno("FFFFF0BE") + "</fills>" +
            "<borders count='1'><border><left/><right/><top/><bottom/><diagonal/></border></borders>" +
            "<cellStyleXfs count='1'><xf numFmtId='0' fontId='0' fillId='0' borderId='0'/></cellStyleXfs>" +
            "<cellXfs count='10'>" + Estilo(0,0,0) + Estilo(2,3,0) + Estilo(1,2,0) +
            Estilo(0,0,0) + Estilo(0,0,164) + Estilo(0,0,165) +
            Estilo(0,4,0) + Estilo(0,4,164) + Estilo(0,4,165) +
            Estilo(0,5,165) +
            "</cellXfs><cellStyles count='1'><cellStyle name='Normal' xfId='0' builtinId='0'/></cellStyles></styleSheet>";

        private static string Relleno(string color)
        {
            return "<fill><patternFill patternType='solid'><fgColor rgb='" + color +
                "'/><bgColor indexed='64'/></patternFill></fill>";
        }
        private static string Estilo(int fuente, int fondo, int formato)
        {
            return "<xf xfId='0' fontId='" + fuente + "' fillId='" + fondo + "' borderId='0' numFmtId='" +
                formato + "' applyFont='1' applyFill='1' applyNumberFormat='1' applyAlignment='1'>" +
                "<alignment vertical='center' wrapText='1'/></xf>";
        }

        internal static void Parte(ZipArchive zip, string ruta, string texto)
        {
            using (var escritor = new StreamWriter(zip.CreateEntry(ruta).Open(), new UTF8Encoding(false)))
                escritor.Write(texto);
        }

        private static string Columna(int indice)
        {
            string letra = "";
            for (int n = indice + 1; n > 0; n = (n-1)/26)
                letra = (char)('A' + (n-1)%26) + letra;
            return letra;
        }

        internal static string Limpiar(string s)
        {
            return new string(s.Where(c => XmlConvert.IsXmlChar(c) || char.IsSurrogate(c)).ToArray());
        }

        private static void Celda(XmlWriter w, string id, object valor, int estilo, bool entero=false)
        {
            var formula = valor as Calculo;
            bool fecha = valor is DateTime;
            bool numero = valor is decimal || valor is double || valor is int || valor is long || formula != null;
            w.WriteStartElement("c", NS);
            w.WriteAttributeString("r", id);
            w.WriteAttributeString("s", (estilo + (fecha ? 1 : numero && !entero ? 2 : 0)).ToString(Inv));
            if (formula != null && !formula.Valor.HasValue)
            {
                w.WriteAttributeString("t","str");
                w.WriteElementString("f", NS, formula.Formula);
                w.WriteElementString("v", NS, "");
            }
            else if (fecha || numero)
            {
                if (formula != null) w.WriteElementString("f", NS, formula.Formula);
                w.WriteElementString("v", NS, formula != null ? formula.Valor.Value.ToString(Inv) :
                    fecha ? ((DateTime)valor).ToOADate().ToString(Inv) : Convert.ToString(valor, Inv));
            }
            else if (valor != null)
            {
                string s = Limpiar(Convert.ToString(valor, Inv));
                if (s.Length > 32767) throw new InvalidDataException("Una celda supera el límite de Excel.");
                w.WriteAttributeString("t", "inlineStr");
                w.WriteStartElement("is", NS);
                w.WriteStartElement("t", NS);
                w.WriteAttributeString("xml", "space", null, "preserve");
                w.WriteString(s);
                w.WriteEndElement();
                w.WriteEndElement();
            }
            w.WriteEndElement();
        }

        private static void Escribir(ZipArchive zip, Hoja hoja, int n)
        {
            int ancho = hoja.Filas.Max(f => f.Length);
            if (ancho < 1 || ancho > 256 || hoja.Filas.Count > 100001)
                throw new InvalidDataException("Acota la tabla antes de exportarla.");
            int[] largos = Enumerable.Repeat(14, ancho).ToArray();
            foreach (var fila in hoja.Filas.Take(600))
                for (int j=0; j<fila.Length; j++)
                    if (fila[j] is string) largos[j] = Math.Max(largos[j], Math.Min(48, ((string)fila[j]).Length + 5));
            if (ancho <= 3) largos[0] = Math.Max(40, largos[0]);
            using (var salida = zip.CreateEntry("xl/worksheets/sheet" + n + ".xml").Open())
            using (var w = XmlWriter.Create(salida, new XmlWriterSettings { Encoding = new UTF8Encoding(false) }))
            {
                w.WriteStartElement("worksheet", NS);
                w.WriteRaw("<sheetViews><sheetView workbookViewId='0' showGridLines='0'>" +
                    "<pane ySplit='2' topLeftCell='A3' activePane='bottomLeft' state='frozen'/>" +
                    "</sheetView></sheetViews><cols>");
                for (int j=0; j<ancho; j++)
                    w.WriteRaw("<col min='" + (j+1) + "' max='" + (j+1) + "' width='" + largos[j] + "' customWidth='1'/>");
                w.WriteRaw("</cols><sheetData><row r='1' ht='32' customHeight='1'>");
                Celda(w, "A1", hoja.Titulo, 1);
                w.WriteRaw("</row>");
                int i = 1;
                foreach (var fila in hoja.Filas)
                {
                    i++;
                    int alto = i == 2 ? 31 : 21;
                    for (int j=0; j<fila.Length; j++)
                    {
                        var s = fila[j] as string;
                        if (s != null) alto = Math.Max(alto, Math.Min(390, 6 + 16 * (1 +
                            s.Length / Math.Max(1,largos[j]-2) + s.Count(c => c == '\n'))));
                    }
                    w.WriteRaw("<row r='" + i + "' ht='" + alto + "' customHeight='1'>");
                    for (int j=0; j<fila.Length; j++)
                        if (j == hoja.ColumnaEntrada && i > 2)
                            Celda(w, Columna(j) + i, null, 9);
                        else if (fila[j] != null)
                            Celda(w, Columna(j) + i, fila[j], i == 2 ? 2 : (i%2 == 0 ? 6 : 3),
                                hoja.ColumnasEnteras!=null && hoja.ColumnasEnteras.Contains(j));
                    w.WriteRaw("</row>");
                }
                w.WriteRaw("</sheetData>");
                string ultima = Columna(ancho - 1);
                if (i > 2 && hoja.Nombre != "Resumen")
                    w.WriteRaw("<autoFilter ref='A2:" + ultima + (hoja.TieneTotales ? i-1 : i) + "'/>");
                if (ancho > 1)
                    w.WriteRaw("<mergeCells count='1'><mergeCell ref='A1:" + ultima + "1'/></mergeCells>");
                w.WriteEndElement();
            }
        }

        // Las filas llegan en el orden de Movimientos. Mantener ambos códigos
        // como texto preserva los ceros iniciales y los grupos sin asignar.
        public static byte[] RankingVentas(Dictionary<string,object> datos)
        {
            var campos=((System.Collections.IList)datos["columnas"]).Cast<string>().ToArray();
            if (campos.Length!=8) throw new InvalidDataException("Columnas de ventas incompletas.");
            string alcance=(true.Equals(datos["parcial"]) ? "PARCIAL · " : "")+(string)datos["alcance"];
            var detalle=new Hoja("Artículos","Más vendidos · "+alcance,
                campos.Take(4).Concat(new[]{"Puesto"}).Concat(campos.Skip(4)).ToArray());
            var totales=new Hoja("Combinaciones",campos[1]+" / "+campos[3]+" · "+alcance,
                campos[0],campos[1],campos[2],campos[3],"Artículos",campos[6],campos[7]);
            object[] grupo=null;
            foreach (System.Collections.IList f in (System.Collections.IList)datos["filas"])
            {
                if (f.Count!=8 || f[6]==null || f[7]==null)
                    throw new InvalidDataException("Venta incompleta.");
                if (grupo==null || !Equals(grupo[0],f[0]) || !Equals(grupo[2],f[2]))
                {
                    grupo=new object[]{f[0],f[1],f[2],f[3],0,0m,0m};
                    totales.Filas.Add(grupo);
                }
                decimal uds=Convert.ToDecimal(f[6],Inv), importe=Convert.ToDecimal(f[7],Inv);
                grupo[4]=(int)grupo[4]+1;
                grupo[5]=(decimal)grupo[5]+uds;
                grupo[6]=(decimal)grupo[6]+importe;
                detalle.Filas.Add(new object[]{f[0],f[1],f[2],f[3],grupo[4],f[4],f[5],uds,importe});
            }
            if (grupo==null) throw new InvalidDataException("Sin ventas.");
            var total=new object[]{"Total visible",null,null,null,null,null,null};
            for (int j=4;j<=6;j++)
            {
                string col=Columna(j);
                total[j]=new Calculo("SUBTOTAL(109,"+col+"3:"+col+(totales.Filas.Count+1)+")",
                    totales.Filas.Skip(1).Sum(f=>Convert.ToDecimal(f[j],Inv)));
            }
            detalle.ColumnasEnteras=new[]{4,7};
            totales.ColumnasEnteras=new[]{4,5};
            totales.TieneTotales=true;
            totales.Filas.Add(total);
            return Crear(detalle,totales);
        }

        private sealed class Temporada
        {
            public readonly string Titulo;
            public readonly Dictionary<string,string> Nombres=new Dictionary<string,string>();
            public readonly Dictionary<string,decimal[]> Proveedores=new Dictionary<string,decimal[]>();
            public readonly decimal[] Total=new decimal[6];
            public Temporada(Dictionary<string,object> datos)
            {
                Titulo=datos["nombre"]+" · "+datos["corte"];
                foreach (System.Collections.IList f in (System.Collections.IList)datos["filas"])
                {
                    if (f.Count!=8) throw new InvalidDataException("Proveedor incompleto.");
                    string id=(string)f[0];
                    var valores=new decimal[6];
                    for (int i=0;i<6;i++)
                    {
                        if (f[i+2]==null) throw new InvalidDataException("Importe desconocido.");
                        valores[i]=Convert.ToDecimal(f[i+2],Inv);
                        Total[i]+=valores[i];
                    }
                    Nombres.Add(id,(string)f[1]);
                    Proveedores.Add(id,valores);
                }
            }
        }

        private static decimal?[] Indicadores(decimal[] v)
        {
            // Se dividen los totales, sin promediar porcentajes de proveedores.
            if (v==null) return new decimal?[8];
            return new decimal?[]{v[0],v[2],v[1],v[3],v[3]-v[1],
                v[4]==0 ? (decimal?)null : v[5]*100/v[4],
                v[1]==0 ? (decimal?)null : (v[3]-v[1])*100/v[1],
                v[0]==0 ? (decimal?)null : v[2]*100/v[0]};
        }

        private static string Cifra(decimal? valor,string unidad)
        {
            return valor.HasValue ? valor.Value.ToString("#,##0.00",CultureInfo.GetCultureInfo("es-ES"))+unidad :
                "sin base de cálculo";
        }

        public static byte[] CompararTemporadas(Dictionary<string,object> datos,out string resumen)
        {
            var a=new Temporada((Dictionary<string,object>)datos["temporada"]);
            var b=new Temporada((Dictionary<string,object>)datos["referencia"]);
            resumen="Comparativa · "+datos["alcance"];
            if (a.Proveedores.Count==0 || b.Proveedores.Count==0)
            {
                foreach (var t in new[]{a,b})
                    if (t.Proveedores.Count==0) resumen+="\nSin movimientos para "+t.Titulo+".";
                return null;
            }
            var x=Indicadores(a.Total);
            var y=Indicadores(b.Total);
            var cabeceras=new[]{"Unidades de entrada","Unidades vendidas","Compras (€)","Ventas (€)",
                "Ventas menos compras (€)","Margen1 (%)","Margen2 (%)","Unidades vendidas / entradas (%)"};
            var general=new Hoja("Comparación","Temporadas al mismo corte · "+datos["alcance"],
                "Indicador",a.Titulo,b.Titulo,"Diferencia · primera menos segunda (puntos en porcentajes)");
            for (int i=0;i<cabeceras.Length;i++)
                general.Filas.Add(new object[]{cabeceras[i],x[i],y[i],x[i]-y[i]});
            var detalle=new Hoja("Proveedores","Detalle por proveedor · "+datos["alcance"],
                new[]{"Proveedor","Nombre","Temporada y corte"}.Concat(cabeceras).ToArray());
            detalle.ColumnasEnteras=new[]{3,4};
            var cambios=new Hoja("Variación","Primera menos segunda · "+a.Titulo+" frente a "+b.Titulo,
                "Proveedor","Nombre","Presencia","Ventas (€)","Compras (€)","Resultado (€)","Margen2 (puntos)");
            foreach (string id in a.Proveedores.Keys.Union(b.Proveedores.Keys).OrderBy(c=>c))
            {
                decimal[] va,vb;
                bool tieneA=a.Proveedores.TryGetValue(id,out va), tieneB=b.Proveedores.TryGetValue(id,out vb);
                string nombre=tieneA ? a.Nombres[id] : b.Nombres[id];
                foreach (var t in new[]{a,b})
                {
                    decimal[] valores;
                    if (t.Proveedores.TryGetValue(id,out valores))
                        detalle.Filas.Add(new object[]{id,t.Nombres[id],t.Titulo}
                            .Concat(Indicadores(valores).Cast<object>()).ToArray());
                }
                var ia=Indicadores(va);
                var ib=Indicadores(vb);
                cambios.Filas.Add(new object[]{id,nombre,tieneA && tieneB ? "Ambas" :
                    "Solo "+(tieneA ? a.Titulo : b.Titulo),ia[3]-ib[3],ia[2]-ib[2],ia[4]-ib[4],ia[6]-ib[6]});
            }
            foreach (var t in new[]{a,b})
            {
                var v=Indicadores(t.Total);
                resumen+="\n\n"+t.Titulo+"\n"+v[1]+" unidades vendidas · "+t.Proveedores.Count+
                    " proveedores\nVentas "+Cifra(v[3]," €")+" · Compras "+Cifra(v[2]," €")+
                    "\nVentas menos compras "+Cifra(v[4]," €")+" · Margen2 "+Cifra(v[6]," %");
            }
            resumen+="\n\nDiferencia de la primera frente a la segunda\nVentas "+Cifra(x[3]-y[3]," €")+
                " · Compras "+Cifra(x[2]-y[2]," €")+"\nMargen2 "+Cifra(x[6]-y[6]," puntos")+
                "\nEl Margen2 resta la compra completa, sin valorar el stock restante.";
            return Crear(general,detalle,cambios);
        }

        public static byte[] PagosTpv(Dictionary<string,object> datos)
        {
            string alcance=(string)datos["alcance"];
            var resumen=new Hoja("Totales","Cobros de ventas y devoluciones   /   "+alcance,
                "Código","Forma de pago","Pagos","Entregado (€)","Cambio (€)","Neto (€)");
            var sumas=new decimal[4];
            foreach (System.Collections.IList f in (System.Collections.IList)datos["totales"])
            {
                if (f.Count!=6) throw new InvalidDataException("Total de pagos incompleto.");
                var fila=new object[]{f[0],f[1],null,null,null,null};
                for (int i=0;i<4;i++)
                {
                    decimal importe=Convert.ToDecimal(f[i+2],Inv);
                    fila[i+2]=importe;
                    sumas[i]+=importe;
                }
                resumen.Filas.Add(fila);
            }
            if (resumen.Filas.Count==1) throw new InvalidDataException("Sin pagos.");
            var total=new object[]{"","Total",null,null,null,null};
            for (int i=0;i<4;i++)
            {
                char c="CDEF"[i];
                total[i+2]=new Calculo("SUM("+c+"3:"+c+(resumen.Filas.Count+1)+")",sumas[i]);
            }
            resumen.Filas.Add(total);
            if (!datos.ContainsKey("dias")) return Crear(resumen);
            var dias=new Hoja("Por día","Detalle diario por medio de pago   /   "+alcance,
                "Fecha","Operación","Código","Forma de pago","Pagos","Entregado (€)","Cambio (€)","Neto (€)");
            decimal neto=0;
            foreach (System.Collections.IList f in (System.Collections.IList)datos["dias"])
            {
                if (f.Count!=8) throw new InvalidDataException("Desglose de pagos incompleto.");
                decimal importe=Convert.ToDecimal(f[7],Inv);
                neto+=importe;
                dias.Filas.Add(new object[]{Fecha((string)f[0]),(string)f[1]=="DV" ? "Devolución" : "Venta",
                    f[2],f[3],Convert.ToDecimal(f[4],Inv),Convert.ToDecimal(f[5],Inv),Convert.ToDecimal(f[6],Inv),importe});
            }
            if (neto!=sumas[3]) throw new InvalidDataException("El desglose no coincide con los cobros.");
            return Crear(resumen,dias);
        }

        public static byte[] Recuento(Dictionary<string,object> datos)
        {
            string modo=(string)datos["modo"];
            string titulo="Recuento de "+datos["familia"]+"   /   Almacén "+datos["almacen"]+
                "   /   Empresa "+datos["empresa"]+"   /   "+DateTime.Now.ToString("dd/MM/yyyy HH:mm",Inv);
            if (modo=="negativos") titulo+="   /   Sólo negativos";
            if (modo=="con_stock") titulo+="   /   Sólo stock positivo";
            var hoja=new Hoja("Recuento",titulo,"Artículo","Descripción","SKU","Variante",
                "Lote","Familia","Stock teórico","Cantidad contada","Diferencia");
            hoja.ColumnaEntrada=7;
            foreach (System.Collections.IList f in (System.Collections.IList)datos["filas"])
            {
                if (f.Count!=7 || f[6]==null) throw new InvalidDataException("Fila de recuento incompleta.");
                string r=(hoja.Filas.Count+2).ToString(Inv);
                hoja.Filas.Add(new object[]{f[0],f[1],f[2],f[3],f[4],f[5],Convert.ToDecimal(f[6],Inv),null,
                    new Calculo("IF(H"+r+"=\"\",\"\",H"+r+"-G"+r+")",null)});
            }
            if (hoja.Filas.Count==1) throw new InvalidDataException("El recuento está vacío.");
            return Crear(hoja);
        }

        public static byte[] Crear(params Hoja[] hojas)
        {
            using (var memoria = new MemoryStream())
            {
                using (var zip = new ZipArchive(memoria, ZipArchiveMode.Create, true))
                {
                    string tipos = "<Types xmlns='http://schemas.openxmlformats.org/package/2006/content-types'>" +
                        "<Default Extension='rels' ContentType='application/vnd.openxmlformats-package.relationships+xml'/>" +
                        "<Default Extension='xml' ContentType='application/xml'/>" +
                        "<Override PartName='/xl/workbook.xml' ContentType='" + Tipos + "sheet.main+xml'/>" +
                        "<Override PartName='/xl/styles.xml' ContentType='" + Tipos + "styles+xml'/>";
                    string libro = "<workbook xmlns='" + NS + "' xmlns:r='" + Rel + "'><sheets>";
                    const string relaciones = "<Relationships xmlns='http://schemas.openxmlformats.org/package/2006/relationships'>";
                    string vinculos = relaciones + "<Relationship Id='estilos' Type='" + Rel + "/styles' Target='styles.xml'/>";
                    Parte(zip, "_rels/.rels", relaciones + "<Relationship Id='rId1' Type='" + Rel +
                        "/officeDocument' Target='xl/workbook.xml'/></Relationships>");
                    Parte(zip, "xl/styles.xml", Estilos);
                    int n = 0;
                    foreach (var hoja in hojas)
                    {
                        n++;
                        string ruta = "worksheets/sheet" + n + ".xml";
                        tipos += "<Override PartName='/xl/" + ruta + "' ContentType='" + Tipos + "worksheet+xml'/>";
                        libro += "<sheet name='" + System.Security.SecurityElement.Escape(hoja.Nombre) +
                            "' sheetId='" + n + "' r:id='rId" + n + "'/>";
                        vinculos += "<Relationship Id='rId" + n + "' Type='" + Rel + "/worksheet' Target='" + ruta + "'/>";
                        Escribir(zip, hoja, n);
                    }
                    Parte(zip, "[Content_Types].xml", tipos + "</Types>");
                    Parte(zip, "xl/workbook.xml", libro + "</sheets><calcPr fullCalcOnLoad='1'/></workbook>");
                    Parte(zip, "xl/_rels/workbook.xml.rels", vinculos + "</Relationships>");
                }
                return memoria.ToArray();
            }
        }

        private static object Fecha(string s)
        {
            DateTime d;
            return DateTime.TryParseExact(s, "yyyy-MM-dd", Inv, DateTimeStyles.None, out d)
                ? (object)d : null;
        }

        public static byte[] Pedidos(string filas)
        {
            var lineas = new Hoja("Pedidos","Pedidos de venta · Pendientes de servir",
                "Empresa","Serie","Pedido","Línea","Fecha","Entrega","Cliente","Almacén",
                "Artículo","Descripción","Variante","Pendiente","Cubre","Falta","Estado");
            var tiendas = new Hoja("Existencias","Existencias por almacén · Antes de nuevas reservas",
                "Empresa","Artículo","Variante","Almacén","Tienda","Stock físico","Traspasos",
                "Pedidos","Saldo estimado");
            var pedidos = new HashSet<string>();
            var clientes = new HashSet<string>();
            var articulos = new HashSet<string>();
            decimal total = 0, disponible = 0, falta = 0, revisar = 0;
            foreach (string fila in filas.Split(new[]{'\n'}, StringSplitOptions.RemoveEmptyEntries))
            {
                string[] c = fila.TrimEnd('\r').Split('\t');
                if (c[0]=="P" && c.Length == 14)
                {
                    pedidos.Add(c[1] + "\t" + c[2] + "\t" + c[3]);
                    if (c[7].Length > 0 && c[7] != "0") clientes.Add(c[7]);
                    if (c[9].Length > 0) articulos.Add(c[9]);
                    int r = lineas.Filas.Count + 2;
                    decimal p = decimal.Parse(c[12], Inv);
                    bool conocido = c[13].Length > 0;
                    decimal cubre = conocido ? decimal.Parse(c[13], Inv) : 0;
                    total += p;
                    disponible += cubre;
                    if (conocido) falta += p - cubre;
                    else revisar += p;
                    lineas.Filas.Add(new object[]{c[1],c[2],c[3],c[4],Fecha(c[5]),Fecha(c[6]),
                        c[7],c[8],c[9],c[10],c[11],p,conocido ? (object)cubre : null,
                        conocido ? new Calculo("MAX(0,L" + r + "-M" + r + ")",p-cubre) : null,
                        !conocido ? "Verificar" : p==cubre ? "Completa" : cubre==0 ? "Sin stock" : "Parcial"});
                }
                else if (c[0]=="S" && c.Length == 9)
                {
                    int r = tiendas.Filas.Count + 2;
                    decimal stock = decimal.Parse(c[6], Inv), traslado = decimal.Parse(c[7], Inv),
                        reservado = decimal.Parse(c[8], Inv);
                    tiendas.Filas.Add(new object[]{c[1],c[2],c[3],c[4],c[5],stock,traslado,reservado,
                        new Calculo("F"+r+"-G"+r+"-H"+r,stock-traslado-reservado)});
                }
                else throw new InvalidDataException("Datos de pedidos incompletos.");
            }
            if (lineas.Filas.Count < 2) throw new InvalidDataException("Sin líneas.");
            var resumen = new Hoja("Resumen","ViraCash · Reservas de pedidos · " + DateTime.Today.ToString("dd/MM/yyyy"),
                "Indicador", "Resultado", "Alcance del cálculo");
            int fin = lineas.Filas.Count + 1;
            resumen.Filas.Add(new object[]{"Pedidos",pedidos.Count,"Por empresa, serie y número"});
            resumen.Filas.Add(new object[]{"Clientes identificados",clientes.Count,"Códigos distintos, salvo vacíos y 0"});
            resumen.Filas.Add(new object[]{"Referencias distintas",articulos.Count,"Por código de artículo"});
            resumen.Filas.Add(new object[]{"Cantidad pendiente",new Calculo("SUM(Pedidos!L3:L"+fin+")",total),"Pedido menos cantidad entregada"});
            resumen.Filas.Add(new object[]{"Cantidad cubierta",new Calculo("SUM(Pedidos!M3:M"+fin+")",disponible),"Simulación por fecha, variante y almacén"});
            resumen.Filas.Add(new object[]{"Cantidad que falta",new Calculo("SUM(Pedidos!N3:N"+fin+")",falta),"Solo líneas con cobertura conocida"});
            resumen.Filas.Add(new object[]{"Por verificar",new Calculo("B6-B7-B8",revisar),"Variante o almacén sin verificar"});
            resumen.Filas.Add(new object[]{"Origen","ViraCash","Pedidos de venta y stock. Sin efectuar reservas."});
            return Crear(resumen,lineas,tiendas);
        }
    }
}
