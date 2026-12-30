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

        private static void Celda(XmlWriter w, string id, object valor, int estilo)
        {
            var formula = valor as Calculo;
            bool fecha = valor is DateTime;
            bool numero = valor is decimal || valor is double || valor is int || valor is long || formula != null;
            w.WriteStartElement("c", NS);
            w.WriteAttributeString("r", id);
            w.WriteAttributeString("s", (estilo + (fecha ? 1 : numero ? 2 : 0)).ToString(Inv));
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
                            Celda(w, Columna(j) + i, fila[j], i == 2 ? 2 : (i%2 == 0 ? 6 : 3));
                    w.WriteRaw("</row>");
                }
                w.WriteRaw("</sheetData>");
                string ultima = Columna(ancho - 1);
                if (i > 2 && hoja.Nombre != "Resumen")
                    w.WriteRaw("<autoFilter ref='A2:" + ultima + i + "'/>");
                if (ancho > 1)
                    w.WriteRaw("<mergeCells count='1'><mergeCell ref='A1:" + ultima + "1'/></mergeCells>");
                w.WriteEndElement();
            }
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
