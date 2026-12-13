  // Orden por nombre interno para la búsqueda binaria de TextoFuncionExcel.
  FuncionesExcel: array[0..260] of TTextoFuncionExcel = (
    (Funcion: 'ABS'; Nombre: 'ABS';
     Descripcion: 'Devuelve el valor absoluto de un número.'),
    (Funcion: 'ACOS'; Nombre: 'ACOS';
     Descripcion: 'Calcula el arcocoseno en radianes.'),
    (Funcion: 'ACOSH'; Nombre: 'ACOSH';
     Descripcion: 'Calcula el coseno hiperbólico inverso.'),
    (Funcion: 'ACOT'; Nombre: 'ACOT';
     Descripcion: 'Calcula la arcocotangente en radianes.'),
    (Funcion: 'ACOTH'; Nombre: 'ACOTH';
     Descripcion: 'Calcula la cotangente hiperbólica inversa.'),
    (Funcion: 'ADDRESS'; Nombre: 'DIRECCION';
     Descripcion: 'Construye una referencia de celda a partir de su fila y ' +
       'columna.'),
    (Funcion: 'AND'; Nombre: 'Y';
     Descripcion: 'Devuelve VERDADERO si se cumplen todas las condiciones.'),
    (Funcion: 'AREAS'; Nombre: 'AREAS';
     Descripcion: 'Cuenta las áreas de una referencia.'),
    (Funcion: 'ASIN'; Nombre: 'ASENO';
     Descripcion: 'Calcula el arcoseno en radianes.'),
    (Funcion: 'ASINH'; Nombre: 'ASENOH';
     Descripcion: 'Calcula el seno hiperbólico inverso.'),
    (Funcion: 'ATAN'; Nombre: 'ATAN';
     Descripcion: 'Calcula la arcotangente en radianes.'),
    (Funcion: 'ATAN2'; Nombre: 'ATAN2';
     Descripcion: 'Calcula el ángulo en radianes a partir de las ' +
       'coordenadas X e Y.'),
    (Funcion: 'ATANH'; Nombre: 'ATANH';
     Descripcion: 'Calcula la tangente hiperbólica inversa.'),
    (Funcion: 'AVEDEV'; Nombre: 'DESVPROM';
     Descripcion: 'Calcula la media de las desviaciones absolutas respecto ' +
       'a la media.'),
    (Funcion: 'AVERAGE'; Nombre: 'PROMEDIO';
     Descripcion: 'Calcula la media aritmética de los números.'),
    (Funcion: 'AVERAGEA'; Nombre: 'PROMEDIOA';
     Descripcion: 'Calcula la media incluyendo texto y valores lógicos.'),
    (Funcion: 'AVERAGEIF'; Nombre: 'PROMEDIO.SI';
     Descripcion: 'Calcula el promedio de los valores que cumplen una ' +
       'condición.'),
    (Funcion: 'AVERAGEIFS'; Nombre: 'PROMEDIO.SI.CONJUNTO';
     Descripcion: 'Calcula el promedio de los valores que cumplen todos los ' +
       'criterios.'),
    (Funcion: 'BASE'; Nombre: 'BASE';
     Descripcion: 'Expresa un número como texto en la base indicada.'),
    (Funcion: 'BETA.DIST'; Nombre: 'DISTR.BETA.N';
     Descripcion: 'Calcula la distribución beta.'),
    (Funcion: 'BETA.INV'; Nombre: 'INV.BETA.N';
     Descripcion: 'Devuelve el cuantil de la distribución beta.'),
    (Funcion: 'BETADIST'; Nombre: 'DISTR.BETA';
     Descripcion: 'Calcula la distribución beta.'),
    (Funcion: 'BETAINV'; Nombre: 'DISTR.BETA.INV';
     Descripcion: 'Devuelve el cuantil de la distribución beta.'),
    (Funcion: 'BINOM.DIST'; Nombre: 'DISTR.BINOM.N';
     Descripcion: 'Calcula la probabilidad de una distribución binomial.'),
    (Funcion: 'BINOM.DIST.RANGE'; Nombre: 'DISTR.BINOM.SERIE';
     Descripcion: 'Calcula la probabilidad de un intervalo de éxitos en una ' +
       'distribución binomial.'),
    (Funcion: 'BINOMDIST'; Nombre: 'DISTR.BINOM';
     Descripcion: 'Calcula la probabilidad de una distribución binomial.'),
    (Funcion: 'CEILING'; Nombre: 'MULTIPLO.SUPERIOR';
     Descripcion: 'Redondea al múltiplo superior indicado.'),
    (Funcion: 'CEILING.MATH'; Nombre: 'MULTIPLO.SUPERIOR.MAT';
     Descripcion: 'Redondea hacia arriba al entero o múltiplo indicado.'),
    (Funcion: 'CEILING.PRECISE'; Nombre: 'MULTIPLO.SUPERIOR.EXACTO';
     Descripcion: 'Redondea hacia arriba al entero o múltiplo indicado.'),
    (Funcion: 'CHAR'; Nombre: 'CARACTER';
     Descripcion: 'Devuelve el carácter que corresponde a un código ' +
       'numérico.'),
    (Funcion: 'CHIDIST'; Nombre: 'DISTR.CHI';
     Descripcion: 'Calcula la probabilidad de la cola derecha de chi ' +
       'cuadrado.'),
    (Funcion: 'CHIINV'; Nombre: 'PRUEBA.CHI.INV';
     Descripcion: 'Calcula el inverso de la cola derecha de chi cuadrado.'),
    (Funcion: 'CHISQ.DIST'; Nombre: 'DISTR.CHICUAD';
     Descripcion: 'Calcula la distribución de chi cuadrado.'),
    (Funcion: 'CHISQ.DIST.RT'; Nombre: 'DISTR.CHICUAD.CD';
     Descripcion: 'Calcula la probabilidad de la cola derecha de chi ' +
       'cuadrado.'),
    (Funcion: 'CHISQ.INV'; Nombre: 'INV.CHICUAD';
     Descripcion: 'Calcula el inverso de la distribución de chi cuadrado.'),
    (Funcion: 'CHISQ.INV.RT'; Nombre: 'INV.CHICUAD.CD';
     Descripcion: 'Calcula el inverso de la cola derecha de chi cuadrado.'),
    (Funcion: 'CHOOSE'; Nombre: 'ELEGIR';
     Descripcion: 'Elige un valor de una lista según su posición.'),
    (Funcion: 'CLEAN'; Nombre: 'LIMPIAR';
     Descripcion: 'Elimina los caracteres no imprimibles de un texto.'),
    (Funcion: 'CODE'; Nombre: 'CODIGO';
     Descripcion: 'Devuelve el código del primer carácter del texto.'),
    (Funcion: 'COLUMN'; Nombre: 'COLUMNA';
     Descripcion: 'Devuelve el número de columna de una referencia.'),
    (Funcion: 'COLUMNS'; Nombre: 'COLUMNAS';
     Descripcion: 'Cuenta las columnas de un rango o matriz.'),
    (Funcion: 'COMBIN'; Nombre: 'COMBINAT';
     Descripcion: 'Cuenta las combinaciones posibles sin repetición.'),
    (Funcion: 'COMBINA'; Nombre: 'COMBINA';
     Descripcion: 'Cuenta las combinaciones posibles con repetición.'),
    (Funcion: 'CONCATENATE'; Nombre: 'CONCATENAR';
     Descripcion: 'Une varios textos en uno solo.'),
    (Funcion: 'CORREL'; Nombre: 'COEF.DE.CORREL';
     Descripcion: 'Calcula el coeficiente de correlación de dos series de ' +
       'datos.'),
    (Funcion: 'COS'; Nombre: 'COS';
     Descripcion: 'Calcula el coseno de un ángulo en radianes.'),
    (Funcion: 'COSH'; Nombre: 'COSH';
     Descripcion: 'Calcula el coseno hiperbólico.'),
    (Funcion: 'COT'; Nombre: 'COT';
     Descripcion: 'Calcula la cotangente de un ángulo en radianes.'),
    (Funcion: 'COTH'; Nombre: 'COTH';
     Descripcion: 'Calcula la cotangente hiperbólica.'),
    (Funcion: 'COUNT'; Nombre: 'CONTAR';
     Descripcion: 'Cuenta las celdas que contienen números.'),
    (Funcion: 'COUNTA'; Nombre: 'CONTARA';
     Descripcion: 'Cuenta las celdas que no están vacías.'),
    (Funcion: 'COUNTBLANK'; Nombre: 'CONTAR.BLANCO';
     Descripcion: 'Cuenta las celdas vacías de un rango.'),
    (Funcion: 'COUNTIF'; Nombre: 'CONTAR.SI';
     Descripcion: 'Cuenta las celdas que cumplen una condición.'),
    (Funcion: 'COUNTIFS'; Nombre: 'CONTAR.SI.CONJUNTO';
     Descripcion: 'Cuenta las filas que cumplen todos los criterios ' +
       'indicados.'),
    (Funcion: 'COVAR'; Nombre: 'COVAR';
     Descripcion: 'Calcula la covarianza de dos series de datos de una ' +
       'población.'),
    (Funcion: 'COVARIANCE.P'; Nombre: 'COVARIANCE.P';
     Descripcion: 'Calcula la covarianza de dos series de datos de una ' +
       'población.'),
    (Funcion: 'COVARIANCE.S'; Nombre: 'COVARIANZA.M';
     Descripcion: 'Estima la covarianza de dos series a partir de una ' +
       'muestra.'),
    (Funcion: 'CSC'; Nombre: 'CSC';
     Descripcion: 'Calcula la cosecante de un ángulo en radianes.'),
    (Funcion: 'CSCH'; Nombre: 'CSCH';
     Descripcion: 'Calcula la cosecante hiperbólica.'),
    (Funcion: 'DATE'; Nombre: 'FECHA';
     Descripcion: 'Crea una fecha a partir del año, el mes y el día.'),
    (Funcion: 'DATEVALUE'; Nombre: 'FECHANUMERO';
     Descripcion: 'Convierte una fecha escrita como texto en un número de ' +
       'serie.'),
    (Funcion: 'DAY'; Nombre: 'DIA';
     Descripcion: 'Devuelve el día del mes de una fecha.'),
    (Funcion: 'DAYS'; Nombre: 'DIAS';
     Descripcion: 'Calcula el número de días entre dos fechas.'),
    (Funcion: 'DAYS360'; Nombre: 'DIAS360';
     Descripcion: 'Calcula los días entre dos fechas usando años de 360 ' +
       'días.'),
    (Funcion: 'DECIMAL'; Nombre: 'CONV.DECIMAL';
     Descripcion: 'Convierte un número escrito en otra base a un número ' +
       'decimal.'),
    (Funcion: 'DEGREES'; Nombre: 'GRADOS';
     Descripcion: 'Convierte radianes en grados.'),
    (Funcion: 'DEVSQ'; Nombre: 'DESVIA2';
     Descripcion: 'Suma los cuadrados de las desviaciones respecto a la ' +
       'media.'),
    (Funcion: 'DOLLAR'; Nombre: 'MONEDA';
     Descripcion: 'Convierte un número en texto con formato de moneda.'),
    (Funcion: 'EDATE'; Nombre: 'FECHA.MES';
     Descripcion: 'Desplaza una fecha el número de meses indicado.'),
    (Funcion: 'EOMONTH'; Nombre: 'FIN.MES';
     Descripcion: 'Devuelve el último día del mes tras el desplazamiento ' +
       'indicado.'),
    (Funcion: 'EVEN'; Nombre: 'REDONDEA.PAR';
     Descripcion: 'Redondea al entero par más próximo alejándose de cero.'),
    (Funcion: 'EXACT'; Nombre: 'IGUAL';
     Descripcion: 'Compara dos textos y distingue mayúsculas de minúsculas.'),
    (Funcion: 'EXP'; Nombre: 'EXP';
     Descripcion: 'Eleva la constante e a la potencia indicada.'),
    (Funcion: 'EXPON.DIST'; Nombre: 'DISTR.EXP.N';
     Descripcion: 'Calcula la distribución exponencial.'),
    (Funcion: 'EXPONDIST'; Nombre: 'DISTR.EXP';
     Descripcion: 'Calcula la distribución exponencial.'),
    (Funcion: 'FACT'; Nombre: 'FACT';
     Descripcion: 'Calcula el factorial de un número.'),
    (Funcion: 'FACTDOUBLE'; Nombre: 'FACT.DOBLE';
     Descripcion: 'Calcula el factorial doble de un número.'),
    (Funcion: 'FALSE'; Nombre: 'FALSO';
     Descripcion: 'Devuelve el valor lógico FALSO.'),
    (Funcion: 'FIND'; Nombre: 'ENCONTRAR';
     Descripcion: 'Localiza un texto dentro de otro y distingue mayúsculas ' +
       'de minúsculas.'),
    (Funcion: 'FIXED'; Nombre: 'DECIMAL';
     Descripcion: 'Redondea un número y lo convierte en texto con decimales ' +
       'fijos.'),
    (Funcion: 'FLOOR'; Nombre: 'MULTIPLO.INFERIOR';
     Descripcion: 'Redondea al múltiplo inferior indicado.'),
    (Funcion: 'FLOOR.MATH'; Nombre: 'MULTIPLO.INFERIOR.MAT';
     Descripcion: 'Redondea hacia abajo al entero o múltiplo indicado.'),
    (Funcion: 'FLOOR.PRECISE'; Nombre: 'MULTIPLO.INFERIOR.EXACTO';
     Descripcion: 'Redondea hacia abajo al entero o múltiplo indicado.'),
    (Funcion: 'FORECAST'; Nombre: 'PRONOSTICO';
     Descripcion: 'Estima un valor futuro mediante una regresión lineal.'),
    (Funcion: 'FORMULATEXT'; Nombre: 'FORMULATEXTO';
     Descripcion: 'Muestra como texto la fórmula de una celda.'),
    (Funcion: 'FV'; Nombre: 'VF';
     Descripcion: 'Calcula el valor futuro de una inversión con interés ' +
       'constante.'),
    (Funcion: 'GAMMA'; Nombre: 'GAMMA';
     Descripcion: 'Calcula el valor de la función gamma.'),
    (Funcion: 'GAMMA.DIST'; Nombre: 'DISTR.GAMMA.N';
     Descripcion: 'Calcula la distribución gamma.'),
    (Funcion: 'GAMMA.INV'; Nombre: 'INV.GAMMA';
     Descripcion: 'Calcula el inverso de la distribución gamma.'),
    (Funcion: 'GAMMADIST'; Nombre: 'DISTR.GAMMA';
     Descripcion: 'Calcula la distribución gamma.'),
    (Funcion: 'GAMMAINV'; Nombre: 'DISTR.GAMMA.INV';
     Descripcion: 'Calcula el inverso de la distribución gamma.'),
    (Funcion: 'GAMMALN'; Nombre: 'GAMMA.LN';
     Descripcion: 'Calcula el logaritmo natural de la función gamma.'),
    (Funcion: 'GAMMALN.PRECISE'; Nombre: 'GAMMA.LN.EXACTO';
     Descripcion: 'Calcula el logaritmo natural de la función gamma.'),
    (Funcion: 'GAUSS'; Nombre: 'GAUSS';
     Descripcion: 'Calcula la probabilidad entre la media y un valor de la ' +
       'normal estándar.'),
    (Funcion: 'GEOMEAN'; Nombre: 'MEDIA.GEOM';
     Descripcion: 'Calcula la media geométrica.'),
    (Funcion: 'HLOOKUP'; Nombre: 'BUSCARH';
     Descripcion: 'Busca en la primera fila y devuelve un valor de la misma ' +
       'columna.'),
    (Funcion: 'HOUR'; Nombre: 'HORA';
     Descripcion: 'Extrae la hora de un valor de fecha y hora.'),
    (Funcion: 'HYPGEOM.DIST'; Nombre: 'DISTR.HIPERGEOM.N';
     Descripcion: 'Calcula la distribución hipergeométrica.'),
    (Funcion: 'HYPGEOMDIST'; Nombre: 'DISTR.HIPERGEOM';
     Descripcion: 'Calcula la distribución hipergeométrica.'),
    (Funcion: 'IF'; Nombre: 'SI';
     Descripcion: 'Devuelve un valor si se cumple la condición y otro si no ' +
       'se cumple.'),
    (Funcion: 'IFERROR'; Nombre: 'SI.ERROR';
     Descripcion: 'Devuelve un valor alternativo cuando la fórmula produce ' +
       'un error.'),
    (Funcion: 'IFNA'; Nombre: 'SI.ND';
     Descripcion: 'Devuelve un valor alternativo si el resultado es el ' +
       'error de dato no disponible.'),
    (Funcion: 'INDEX'; Nombre: 'INDICE';
     Descripcion: 'Devuelve el valor o referencia de una posición de un ' +
       'rango.'),
    (Funcion: 'INDIRECT'; Nombre: 'INDIRECTO';
     Descripcion: 'Convierte un texto en una referencia.'),
    (Funcion: 'INT'; Nombre: 'ENTERO';
     Descripcion: 'Redondea hacia abajo al entero más próximo.'),
    (Funcion: 'INTERCEPT'; Nombre: 'INTERSECCION.EJE';
     Descripcion: 'Calcula dónde corta la recta de regresión al eje ' +
       'vertical.'),
    (Funcion: 'IPMT'; Nombre: 'PAGOINT';
     Descripcion: 'Calcula los intereses de una cuota en un periodo ' +
       'concreto.'),
    (Funcion: 'ISBLANK'; Nombre: 'ESBLANCO';
     Descripcion: 'Comprueba si una celda está vacía.'),
    (Funcion: 'ISERR'; Nombre: 'ESERR';
     Descripcion: 'Detecta cualquier error excepto el de dato no disponible.'),
    (Funcion: 'ISERROR'; Nombre: 'ESERROR';
     Descripcion: 'Comprueba si un valor es un error.'),
    (Funcion: 'ISEVEN'; Nombre: 'ES.PAR';
     Descripcion: 'Comprueba si un número es par.'),
    (Funcion: 'ISLOGICAL'; Nombre: 'ESLOGICO';
     Descripcion: 'Comprueba si un valor es lógico.'),
    (Funcion: 'ISNA'; Nombre: 'ESNOD';
     Descripcion: 'Comprueba si el resultado es el error de dato no ' +
       'disponible.'),
    (Funcion: 'ISNONTEXT'; Nombre: 'ESNOTEXTO';
     Descripcion: 'Comprueba si un valor es distinto de un texto.'),
    (Funcion: 'ISNUMBER'; Nombre: 'ESNUMERO';
     Descripcion: 'Comprueba si un valor es numérico.'),
    (Funcion: 'ISO.CEILING'; Nombre: 'MULTIPLO.SUPERIOR.ISO';
     Descripcion: 'Redondea hacia arriba al entero o múltiplo indicado.'),
    (Funcion: 'ISODD'; Nombre: 'ES.IMPAR';
     Descripcion: 'Comprueba si un número es impar.'),
    (Funcion: 'ISOWEEKNUM'; Nombre: 'ISO.NUM.DE.SEMANA';
     Descripcion: 'Devuelve el número de semana según la norma ISO 8601.'),
    (Funcion: 'ISREF'; Nombre: 'ESREF';
     Descripcion: 'Comprueba si un valor es una referencia.'),
    (Funcion: 'ISTEXT'; Nombre: 'ESTEXTO';
     Descripcion: 'Comprueba si un valor es texto.'),
    (Funcion: 'LARGE'; Nombre: 'K.ESIMO.MAYOR';
     Descripcion: 'Devuelve el valor que ocupa la posición indicada de ' +
       'mayor a menor.'),
    (Funcion: 'LEFT'; Nombre: 'IZQUIERDA';
     Descripcion: 'Extrae caracteres del inicio de un texto.'),
    (Funcion: 'LEN'; Nombre: 'LARGO';
     Descripcion: 'Cuenta los caracteres de un texto, incluidos los ' +
       'espacios.'),
    (Funcion: 'LN'; Nombre: 'LN';
     Descripcion: 'Calcula el logaritmo natural de un número.'),
    (Funcion: 'LOG'; Nombre: 'LOG';
     Descripcion: 'Calcula el logaritmo en la base indicada.'),
    (Funcion: 'LOG10'; Nombre: 'LOG10';
     Descripcion: 'Calcula el logaritmo en base diez.'),
    (Funcion: 'LOOKUP'; Nombre: 'BUSCAR';
     Descripcion: 'Busca un valor en un rango y devuelve el dato ' +
       'correspondiente.'),
    (Funcion: 'LOWER'; Nombre: 'MINUSC';
     Descripcion: 'Convierte un texto a minúsculas.'),
    (Funcion: 'MATCH'; Nombre: 'COINCIDIR';
     Descripcion: 'Devuelve la posición relativa de un valor en un rango.'),
    (Funcion: 'MAX'; Nombre: 'MAX';
     Descripcion: 'Devuelve el número más alto de un conjunto.'),
    (Funcion: 'MAXA'; Nombre: 'MAXA';
     Descripcion: 'Devuelve el máximo incluyendo texto y valores lógicos.'),
    (Funcion: 'MEDIAN'; Nombre: 'MEDIANA';
     Descripcion: 'Devuelve el valor central de los datos ordenados.'),
    (Funcion: 'MID'; Nombre: 'EXTRAE';
     Descripcion: 'Extrae caracteres desde una posición de un texto.'),
    (Funcion: 'MIN'; Nombre: 'MIN';
     Descripcion: 'Devuelve el número más bajo de un conjunto.'),
    (Funcion: 'MINA'; Nombre: 'MINA';
     Descripcion: 'Devuelve el mínimo incluyendo texto y valores lógicos.'),
    (Funcion: 'MINUTE'; Nombre: 'MINUTO';
     Descripcion: 'Extrae los minutos de una hora.'),
    (Funcion: 'MMULT'; Nombre: 'MMULT';
     Descripcion: 'Calcula el producto de dos matrices.'),
    (Funcion: 'MOD'; Nombre: 'RESIDUO';
     Descripcion: 'Devuelve el resto de una división.'),
    (Funcion: 'MODE.MULT'; Nombre: 'MODA.VARIOS';
     Descripcion: 'Devuelve los valores que más se repiten.'),
    (Funcion: 'MODE.SNGL'; Nombre: 'MODA.UNO';
     Descripcion: 'Devuelve el valor que más se repite.'),
    (Funcion: 'MONTH'; Nombre: 'MES';
     Descripcion: 'Devuelve el número de mes de una fecha.'),
    (Funcion: 'MROUND'; Nombre: 'REDOND.MULT';
     Descripcion: 'Redondea al múltiplo más cercano.'),
    (Funcion: 'N'; Nombre: 'N';
     Descripcion: 'Convierte un valor en número.'),
    (Funcion: 'NA'; Nombre: 'NOD';
     Descripcion: 'Devuelve el error de dato no disponible.'),
    (Funcion: 'NETWORKDAYS'; Nombre: 'DIAS.LAB';
     Descripcion: 'Cuenta los días laborables entre dos fechas, excluidos ' +
       'los festivos.'),
    (Funcion: 'NETWORKDAYS.INTL'; Nombre: 'DIAS.LAB.INTL';
     Descripcion: 'Cuenta días laborables con fines de semana y festivos ' +
       'configurables.'),
    (Funcion: 'NORM.DIST'; Nombre: 'DISTR.NORM.N';
     Descripcion: 'Calcula la distribución normal para una media y ' +
       'desviación dadas.'),
    (Funcion: 'NORM.INV'; Nombre: 'INV.NORM';
     Descripcion: 'Calcula el inverso de la distribución normal acumulada.'),
    (Funcion: 'NORM.S.DIST'; Nombre: 'DISTR.NORM.ESTAND.N';
     Descripcion: 'Calcula la distribución normal estándar.'),
    (Funcion: 'NORM.S.INV'; Nombre: 'INV.NORM.ESTAND';
     Descripcion: 'Calcula el inverso de la distribución normal estándar ' +
       'acumulada.'),
    (Funcion: 'NORMDIST'; Nombre: 'DISTR.NORM';
     Descripcion: 'Calcula la distribución normal para una media y ' +
       'desviación dadas.'),
    (Funcion: 'NORMINV'; Nombre: 'DISTR.NORM.INV';
     Descripcion: 'Calcula el inverso de la distribución normal acumulada.'),
    (Funcion: 'NORMSDIST'; Nombre: 'DISTR.NORM.ESTAND';
     Descripcion: 'Calcula la distribución normal estándar.'),
    (Funcion: 'NORMSINV'; Nombre: 'DISTR.NORM.ESTAND.INV';
     Descripcion: 'Calcula el inverso de la distribución normal estándar ' +
       'acumulada.'),
    (Funcion: 'NOT'; Nombre: 'NO';
     Descripcion: 'Invierte el valor lógico de una expresión.'),
    (Funcion: 'NOW'; Nombre: 'AHORA';
     Descripcion: 'Devuelve la fecha y la hora actuales.'),
    (Funcion: 'NPER'; Nombre: 'NPER';
     Descripcion: 'Calcula el número de periodos de una inversión o ' +
       'préstamo.'),
    (Funcion: 'NPV'; Nombre: 'VNA';
     Descripcion: 'Calcula el valor neto actual de una serie de flujos de ' +
       'caja.'),
    (Funcion: 'ODD'; Nombre: 'REDONDEA.IMPAR';
     Descripcion: 'Redondea al entero impar más próximo alejándose de cero.'),
    (Funcion: 'OFFSET'; Nombre: 'DESREF';
     Descripcion: 'Desplaza una referencia el número de filas y columnas ' +
       'indicado.'),
    (Funcion: 'OR'; Nombre: 'O';
     Descripcion: 'Devuelve VERDADERO si se cumple al menos una condición.'),
    (Funcion: 'PEARSON'; Nombre: 'PEARSON';
     Descripcion: 'Calcula el coeficiente de correlación de dos series de ' +
       'datos.'),
    (Funcion: 'PERCENTILE'; Nombre: 'PERCENTIL';
     Descripcion: 'Devuelve el percentil indicado, incluidos los extremos.'),
    (Funcion: 'PERCENTILE.EXC'; Nombre: 'PERCENTIL.EXC';
     Descripcion: 'Devuelve el percentil indicado, excluidos los extremos.'),
    (Funcion: 'PERCENTILE.INC'; Nombre: 'PERCENTIL.INC';
     Descripcion: 'Devuelve el percentil indicado, incluidos los extremos.'),
    (Funcion: 'PERMUT'; Nombre: 'PERMUTACIONES';
     Descripcion: 'Cuenta las maneras de ordenar una selección de elementos.'),
    (Funcion: 'PI'; Nombre: 'PI';
     Descripcion: 'Devuelve el valor de la constante pi.'),
    (Funcion: 'PMT'; Nombre: 'PAGO';
     Descripcion: 'Calcula la cuota periódica de un préstamo a interés ' +
       'constante.'),
    (Funcion: 'POISSON'; Nombre: 'POISSON';
     Descripcion: 'Calcula la distribución de Poisson.'),
    (Funcion: 'POISSON.DIST'; Nombre: 'POISSON.DIST';
     Descripcion: 'Calcula la distribución de Poisson.'),
    (Funcion: 'POWER'; Nombre: 'POTENCIA';
     Descripcion: 'Eleva un número a una potencia.'),
    (Funcion: 'PPMT'; Nombre: 'PAGOPRIN';
     Descripcion: 'Calcula el capital amortizado en una cuota de un ' +
       'préstamo.'),
    (Funcion: 'PRODUCT'; Nombre: 'PRODUCTO';
     Descripcion: 'Multiplica los números indicados.'),
    (Funcion: 'PROPER'; Nombre: 'NOMPROPIO';
     Descripcion: 'Convierte la primera letra de cada palabra a mayúscula.'),
    (Funcion: 'PV'; Nombre: 'VA';
     Descripcion: 'Calcula el valor actual de una inversión o préstamo.'),
    (Funcion: 'QUARTILE'; Nombre: 'CUARTIL';
     Descripcion: 'Devuelve el cuartil indicado, incluidos los extremos.'),
    (Funcion: 'QUARTILE.EXC'; Nombre: 'CUARTIL.EXC';
     Descripcion: 'Devuelve el cuartil indicado, excluidos los extremos.'),
    (Funcion: 'QUARTILE.INC'; Nombre: 'CUARTIL.INC';
     Descripcion: 'Devuelve el cuartil indicado, incluidos los extremos.'),
    (Funcion: 'QUOTIENT'; Nombre: 'COCIENTE';
     Descripcion: 'Devuelve la parte entera de una división.'),
    (Funcion: 'RADIANS'; Nombre: 'RADIANES';
     Descripcion: 'Convierte grados en radianes.'),
    (Funcion: 'RAND'; Nombre: 'ALEATORIO';
     Descripcion: 'Devuelve un número aleatorio entre cero y uno, sin ' +
       'incluir el uno.'),
    (Funcion: 'RANDBETWEEN'; Nombre: 'ALEATORIO.ENTRE';
     Descripcion: 'Devuelve un entero aleatorio entre dos límites incluidos.'),
    (Funcion: 'RANK'; Nombre: 'JERARQUIA';
     Descripcion: 'Devuelve la posición de un número en una lista ordenada.'),
    (Funcion: 'RANK.AVG'; Nombre: 'JERARQUIA.MEDIA';
     Descripcion: 'Calcula la posición media si varios valores están ' +
       'empatados.'),
    (Funcion: 'RANK.EQ'; Nombre: 'JERARQUIA.EQV';
     Descripcion: 'Devuelve la posición de un número en una lista ordenada.'),
    (Funcion: 'REPLACE'; Nombre: 'REEMPLAZAR';
     Descripcion: 'Reemplaza parte de un texto a partir de una posición.'),
    (Funcion: 'REPT'; Nombre: 'REPETIR';
     Descripcion: 'Repite un texto el número de veces indicado.'),
    (Funcion: 'RIGHT'; Nombre: 'DERECHA';
     Descripcion: 'Extrae caracteres del final de un texto.'),
    (Funcion: 'ROUND'; Nombre: 'REDONDEAR';
     Descripcion: 'Redondea un número a la cantidad indicada de decimales.'),
    (Funcion: 'ROUNDDOWN'; Nombre: 'REDONDEAR.MENOS';
     Descripcion: 'Redondea hacia cero con la precisión indicada.'),
    (Funcion: 'ROUNDUP'; Nombre: 'REDONDEAR.MAS';
     Descripcion: 'Redondea alejándose de cero con la precisión indicada.'),
    (Funcion: 'ROW'; Nombre: 'FILA';
     Descripcion: 'Devuelve el número de fila de una referencia.'),
    (Funcion: 'ROWS'; Nombre: 'FILAS';
     Descripcion: 'Cuenta las filas de un rango o matriz.'),
    (Funcion: 'RSQ'; Nombre: 'COEFICIENTE.R2';
     Descripcion: 'Devuelve el cuadrado del coeficiente de correlación de ' +
       'Pearson.'),
    (Funcion: 'SEARCH'; Nombre: 'HALLAR';
     Descripcion: 'Localiza un texto dentro de otro sin distinguir ' +
       'mayúsculas de minúsculas.'),
    (Funcion: 'SEC'; Nombre: 'SEC';
     Descripcion: 'Calcula la secante de un ángulo en radianes.'),
    (Funcion: 'SECH'; Nombre: 'SECH';
     Descripcion: 'Calcula la secante hiperbólica.'),
    (Funcion: 'SECOND'; Nombre: 'SEGUNDO';
     Descripcion: 'Extrae los segundos de una hora.'),
    (Funcion: 'SIGN'; Nombre: 'SIGNO';
     Descripcion: 'Devuelve 1, 0 o −1 según el signo del número.'),
    (Funcion: 'SIN'; Nombre: 'SENO';
     Descripcion: 'Calcula el seno de un ángulo en radianes.'),
    (Funcion: 'SINH'; Nombre: 'SENOH';
     Descripcion: 'Calcula el seno hiperbólico.'),
    (Funcion: 'SKEW'; Nombre: 'COEFICIENTE.ASIMETRIA';
     Descripcion: 'Calcula la asimetría de una muestra.'),
    (Funcion: 'SKEW.P'; Nombre: 'COEFICIENTE.ASIMETRIA.P';
     Descripcion: 'Calcula la asimetría de una población.'),
    (Funcion: 'SLOPE'; Nombre: 'PENDIENTE';
     Descripcion: 'Calcula la pendiente de la recta de regresión lineal.'),
    (Funcion: 'SMALL'; Nombre: 'K.ESIMO.MENOR';
     Descripcion: 'Devuelve el valor que ocupa la posición indicada de ' +
       'menor a mayor.'),
    (Funcion: 'SQRT'; Nombre: 'RAIZ';
     Descripcion: 'Calcula la raíz cuadrada de un número.'),
    (Funcion: 'SQRTPI'; Nombre: 'RAIZ2PI';
     Descripcion: 'Calcula la raíz cuadrada del producto de un número por ' +
       'pi.'),
    (Funcion: 'STANDARDIZE'; Nombre: 'NORMALIZACION';
     Descripcion: 'Normaliza un valor según la media y la desviación ' +
       'estándar.'),
    (Funcion: 'STDEV'; Nombre: 'DESVEST';
     Descripcion: 'Estima la desviación estándar de una muestra.'),
    (Funcion: 'STDEV.P'; Nombre: 'DESVEST.P';
     Descripcion: 'Calcula la desviación estándar de una población.'),
    (Funcion: 'STDEV.S'; Nombre: 'DESVEST.M';
     Descripcion: 'Estima la desviación estándar de una muestra.'),
    (Funcion: 'STDEVA'; Nombre: 'DESVESTA';
     Descripcion: 'Estima la desviación estándar muestral incluyendo texto ' +
       'y valores lógicos.'),
    (Funcion: 'STDEVP'; Nombre: 'DESVESTP';
     Descripcion: 'Calcula la desviación estándar de una población.'),
    (Funcion: 'STDEVPA'; Nombre: 'DESVESTPA';
     Descripcion: 'Calcula la desviación estándar poblacional incluyendo ' +
       'texto y valores lógicos.'),
    (Funcion: 'STEYX'; Nombre: 'ERROR.TIPICO.XY';
     Descripcion: 'Calcula el error estándar de los valores estimados por ' +
       'regresión lineal.'),
    (Funcion: 'SUBSTITUTE'; Nombre: 'SUSTITUIR';
     Descripcion: 'Sustituye un texto por otro dentro de una cadena.'),
    (Funcion: 'SUBTOTAL'; Nombre: 'SUBTOTALES';
     Descripcion: 'Calcula un subtotal en un rango e ignora las filas ' +
       'filtradas.'),
    (Funcion: 'SUM'; Nombre: 'SUMA';
     Descripcion: 'Suma los números de una o varias celdas o rangos.'),
    (Funcion: 'SUMIF'; Nombre: 'SUMAR.SI';
     Descripcion: 'Suma los valores que cumplen una condición.'),
    (Funcion: 'SUMIFS'; Nombre: 'SUMAR.SI.CONJUNTO';
     Descripcion: 'Suma los valores que cumplen todos los criterios.'),
    (Funcion: 'SUMPRODUCT'; Nombre: 'SUMAPRODUCTO';
     Descripcion: 'Multiplica los valores correspondientes de varios rangos ' +
       'y suma los productos.'),
    (Funcion: 'SUMSQ'; Nombre: 'SUMA.CUADRADOS';
     Descripcion: 'Suma los cuadrados de los números indicados.'),
    (Funcion: 'SUMX2MY2'; Nombre: 'SUMAX2MENOSY2';
     Descripcion: 'Suma las diferencias de los cuadrados de dos series de ' +
       'valores.'),
    (Funcion: 'SUMX2PY2'; Nombre: 'SUMAX2MASY2';
     Descripcion: 'Suma los cuadrados de los valores de dos series.'),
    (Funcion: 'SUMXMY2'; Nombre: 'SUMAXMENOSY2';
     Descripcion: 'Suma los cuadrados de las diferencias entre dos series ' +
       'de valores.'),
    (Funcion: 'T'; Nombre: 'T';
     Descripcion: 'Devuelve el texto del argumento o una cadena vacía si no ' +
       'es texto.'),
    (Funcion: 'T.DIST'; Nombre: 'DISTR.T.N';
     Descripcion: 'Calcula la distribución t de Student.'),
    (Funcion: 'T.DIST.2T'; Nombre: 'DISTR.T.2C';
     Descripcion: 'Calcula la probabilidad de las dos colas de la ' +
       'distribución t de Student.'),
    (Funcion: 'T.DIST.RT'; Nombre: 'DISTR.T.CD';
     Descripcion: 'Calcula la probabilidad de la cola derecha de la ' +
       'distribución t de Student.'),
    (Funcion: 'T.INV'; Nombre: 'INV.T';
     Descripcion: 'Calcula el inverso de la distribución t de Student.'),
    (Funcion: 'T.INV.2T'; Nombre: 'INV.T.2C';
     Descripcion: 'Calcula el inverso de la distribución t de Student de ' +
       'dos colas.'),
    (Funcion: 'TAN'; Nombre: 'TAN';
     Descripcion: 'Calcula la tangente de un ángulo en radianes.'),
    (Funcion: 'TANH'; Nombre: 'TANH';
     Descripcion: 'Calcula la tangente hiperbólica.'),
    (Funcion: 'TDIST'; Nombre: 'DISTR.T';
     Descripcion: 'Calcula la probabilidad de una o dos colas de la ' +
       'distribución t de Student.'),
    (Funcion: 'TEXT'; Nombre: 'TEXTO';
     Descripcion: 'Convierte un valor en texto aplicando el formato ' +
       'indicado.'),
    (Funcion: 'TIME'; Nombre: 'NSHORA';
     Descripcion: 'Crea una hora a partir de horas, minutos y segundos.'),
    (Funcion: 'TIMEVALUE'; Nombre: 'HORANUMERO';
     Descripcion: 'Convierte una hora escrita como texto en una fracción de ' +
       'día.'),
    (Funcion: 'TINV'; Nombre: 'DISTR.T.INV';
     Descripcion: 'Calcula el inverso de la distribución t de Student de ' +
       'dos colas.'),
    (Funcion: 'TODAY'; Nombre: 'HOY';
     Descripcion: 'Devuelve la fecha actual.'),
    (Funcion: 'TRANSPOSE'; Nombre: 'TRANSPONER';
     Descripcion: 'Intercambia las filas y columnas de una matriz.'),
    (Funcion: 'TRIM'; Nombre: 'ESPACIOS';
     Descripcion: 'Quita los espacios sobrantes y deja uno entre palabras.'),
    (Funcion: 'TRUE'; Nombre: 'VERDADERO';
     Descripcion: 'Devuelve el valor lógico VERDADERO.'),
    (Funcion: 'TRUNC'; Nombre: 'TRUNCAR';
     Descripcion: 'Elimina los decimales sobrantes sin redondear.'),
    (Funcion: 'UPPER'; Nombre: 'MAYUSC';
     Descripcion: 'Convierte un texto a mayúsculas.'),
    (Funcion: 'VALUE'; Nombre: 'VALOR';
     Descripcion: 'Convierte un texto que representa un número en un valor ' +
       'numérico.'),
    (Funcion: 'VAR'; Nombre: 'VAR';
     Descripcion: 'Estima la varianza de una muestra.'),
    (Funcion: 'VAR.P'; Nombre: 'VAR.P';
     Descripcion: 'Calcula la varianza de una población.'),
    (Funcion: 'VAR.S'; Nombre: 'VAR.S';
     Descripcion: 'Estima la varianza de una muestra.'),
    (Funcion: 'VARA'; Nombre: 'VARA';
     Descripcion: 'Estima la varianza muestral incluyendo texto y valores ' +
       'lógicos.'),
    (Funcion: 'VARP'; Nombre: 'VARP';
     Descripcion: 'Calcula la varianza de una población.'),
    (Funcion: 'VARPA'; Nombre: 'VARPA';
     Descripcion: 'Calcula la varianza poblacional incluyendo texto y ' +
       'valores lógicos.'),
    (Funcion: 'VLOOKUP'; Nombre: 'BUSCARV';
     Descripcion: 'Busca en la primera columna y devuelve un valor de la ' +
       'misma fila.'),
    (Funcion: 'WEEKDAY'; Nombre: 'DIASEM';
     Descripcion: 'Devuelve el número del día de la semana de una fecha.'),
    (Funcion: 'WEEKNUM'; Nombre: 'NUM.DE.SEMANA';
     Descripcion: 'Devuelve el número de semana del año.'),
    (Funcion: 'WEIBULL'; Nombre: 'DIST.WEIBULL';
     Descripcion: 'Calcula la distribución de Weibull.'),
    (Funcion: 'WEIBULL.DIST'; Nombre: 'DISTR.WEIBULL';
     Descripcion: 'Calcula la distribución de Weibull.'),
    (Funcion: 'WORKDAY'; Nombre: 'DIA.LAB';
     Descripcion: 'Calcula una fecha sumando o restando días laborables.'),
    (Funcion: 'WORKDAY.INTL'; Nombre: 'DIA.LAB.INTL';
     Descripcion: 'Desplaza una fecha por días laborables con fines de ' +
       'semana configurables.'),
    (Funcion: 'XOR'; Nombre: 'XO';
     Descripcion: 'Devuelve VERDADERO si se cumple un número impar de ' +
       'condiciones.'),
    (Funcion: 'YEAR'; Nombre: 'AÑO';
     Descripcion: 'Devuelve el año de una fecha.'),
    (Funcion: 'YEARFRAC'; Nombre: 'FRAC.AÑO';
     Descripcion: 'Calcula la fracción de año que transcurre entre dos ' +
       'fechas.')
  );
