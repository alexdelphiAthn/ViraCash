'''
  function Importe(Campo: string): Double;
  begin
    Result := 0;
    if Excel.TextoCampoOrigen('Factura', Campo, 1) <> '' then
      Result := Excel.CampoOrigen('Factura', Campo, 1);
  end;

  function EscribirImpuesto(Fila: Integer; Tipo: string;
    Recargo: Boolean): Integer;
  var
    Base, Cuota, CuotaRecargo: Double;
  begin
    Result := Fila;
    Base := Importe('TOTAL_BASEI_IVA' + Tipo + '_FAC');
    Cuota := Importe('TOTAL_IVA' + Tipo + '_FAC');
    CuotaRecargo := Importe('TOTAL_RE' + Tipo + '_FAC');
    if (Base <> 0) or (Cuota <> 0) or (CuotaRecargo <> 0) then
    begin
      Excel.Escribir(Fila, 1, Base);
      Excel.Escribir(Fila, 2,
        Importe('PORCENTAJE_IVA' + Tipo + '_FAC'));
      Excel.Escribir(Fila, 3, Cuota);
      Excel.AlinearHorizontal(Fila, 1, 'derecha');
      Excel.AlinearHorizontal(Fila, 2, 'derecha');
      Excel.AlinearHorizontal(Fila, 3, 'derecha');
      Excel.Formato(Fila, 1, '#,##0.00" €"');
      Excel.Formato(Fila, 2, '0.##"%"');
      Excel.Formato(Fila, 3, '#,##0.00" €"');
      if Recargo then
      begin
        Excel.Escribir(Fila, 4,
          Importe('PORCENTAJE_RE' + Tipo + '_FAC'));
        Excel.Escribir(Fila, 5, CuotaRecargo);
        Excel.AlinearHorizontal(Fila, 4, 'derecha');
        Excel.AlinearHorizontal(Fila, 5, 'derecha');
        Excel.Formato(Fila, 4, '0.##"%"');
        Excel.Formato(Fila, 5, '#,##0.00" €"');
      end;
      Result := Fila + 1;
    end;
  end;

  procedure EscribirLineasImpuestosYTotales;
  var
    Registro, TotalLineas, Fila: Integer;
    NumeroFila: string;
    Recargo, ImpuestosIncluidos: Boolean;
  begin
    Recargo := Excel.TextoCampoOrigen('Factura',
      'ESIVA_RECARGO_CLIENTE_FAC', 1) = 'S';
    ImpuestosIncluidos := Excel.TextoCampoOrigen('Factura',
      'ESIMP_INCL_TARIFA_CLIENTE_FAC', 1) = 'S';
    Registro := 1;
    TotalLineas := Excel.NumeroRegistrosOrigen('Lineas');
    Fila := 13;
    while Registro <= TotalLineas do
    begin
      Excel.Escribir(Fila, 1, Excel.TextoCampoOrigen('Lineas',
        'DESCRIPCION_ARTICULO_FACLIN', Registro));
      Excel.Escribir(Fila, 2, Excel.CampoOrigen('Lineas',
        'CANTIDAD_FACLIN', Registro));
      Excel.Escribir(Fila, 3, Excel.CampoOrigen('Lineas',
        'PRECIO_VENTA_SIVA_ARTICULO_FACLIN', Registro));
      Excel.Escribir(Fila, 4, Excel.CampoOrigen('Lineas',
        'PORCENTAJE_IVA_FACLIN', Registro));
      NumeroFila := IntToStr(Fila);
      Excel.Formula(Fila, 5, '=B' + NumeroFila + '*C' + NumeroFila);
      if ImpuestosIncluidos then
        Excel.Formula(Fila, 6, '=E' + NumeroFila +
          '/(1+D' + NumeroFila + '/100)')
      else
        Excel.Formula(Fila, 6, '=E' + NumeroFila);
      Excel.Escribir(Fila, 7, Excel.TextoCampoOrigen('Lineas',
        'TIPO_IVA_ARTICULO_FACLIN', Registro));
      Excel.AjustarTexto(Fila, 1, True);
      Excel.AlinearHorizontal(Fila, 1, 'izquierda');
      Excel.AlinearHorizontal(Fila, 2, 'derecha');
      Excel.AlinearHorizontal(Fila, 3, 'derecha');
      Excel.AlinearHorizontal(Fila, 4, 'derecha');
      Excel.AlinearHorizontal(Fila, 5, 'derecha');
      Excel.Formato(Fila, 2, Excel.FormatoOrigen(Fila, 2));
      Excel.Formato(Fila, 3, '#,##0.00" €"');
      Excel.Formato(Fila, 4, '0.##"%"');
      Excel.Formato(Fila, 5, '#,##0.00" €"');
      Fila := Fila + 1;
      Registro := Registro + 1;
    end;

    Fila := Fila + 2;
    Excel.Escribir(Fila, 1, 'Base Imponible');
    Excel.Escribir(Fila, 2, 'Tipo IVA');
    Excel.Escribir(Fila, 3, 'Cuota IVA');
    if Recargo then
    begin
      Excel.Escribir(Fila, 4, '% RE');
      Excel.Escribir(Fila, 5, 'Total RE');
    end;
    Excel.Negrita(Fila, 1, True);
    Excel.BordeInferior(Fila, 1, 6);
    Excel.Negrita(Fila, 2, True);
    Excel.BordeInferior(Fila, 2, 6);
    Excel.Negrita(Fila, 3, True);
    Excel.BordeInferior(Fila, 3, 6);
    Excel.Negrita(Fila, 4, True);
    Excel.BordeInferior(Fila, 4, 6);
    Excel.Negrita(Fila, 5, True);
    Excel.BordeInferior(Fila, 5, 6);
    Fila := Fila + 1;
    Fila := EscribirImpuesto(Fila, 'N', Recargo);
    Fila := EscribirImpuesto(Fila, 'R', Recargo);
    Fila := EscribirImpuesto(Fila, 'S', Recargo);
    Fila := EscribirImpuesto(Fila, 'E', Recargo);

    Fila := Fila + 1;
    Excel.Escribir(Fila, 4, 'Total Base Imponible:');
    Excel.AlinearHorizontal(Fila, 4, 'izquierda');
    Excel.Negrita(Fila, 4, True);
    Excel.Escribir(Fila, 5, Importe('TOTAL_BASES_FAC'));
    Excel.Formato(Fila, 5, '#,##0.00" €"');
    Excel.AlinearHorizontal(Fila, 5, 'derecha');
    Fila := Fila + 1;
    Excel.Escribir(Fila, 4, 'Total Impuestos (IVA+RE):');
    Excel.AlinearHorizontal(Fila, 4, 'izquierda');
    Excel.Negrita(Fila, 4, True);
    Excel.Escribir(Fila, 5, Importe('TOTAL_IMPUESTOS_FAC'));
    Excel.Formato(Fila, 5, '#,##0.00" €"');
    Excel.AlinearHorizontal(Fila, 5, 'derecha');
    Fila := Fila + 1;
    if Importe('TOTAL_RETENCION_FAC') <> 0 then
    begin
      Excel.Escribir(Fila, 4, 'Retención IRPF (' +
        Excel.TextoCampoOrigen('Factura',
          'PORCENTAJE_RETENCION_FAC', 1) + '%):');
      Excel.Escribir(Fila, 5, -Importe('TOTAL_RETENCION_FAC'));
      Excel.Formato(Fila, 5, '#,##0.00" €"');
      Excel.AlinearHorizontal(Fila, 4, 'izquierda');
      Excel.AlinearHorizontal(Fila, 5, 'derecha');
      Excel.ColorTexto(Fila, 5, clRed);
      Fila := Fila + 1;
    end;
    Excel.Escribir(Fila, 4, 'TOTAL A PAGAR:');
    Excel.AlinearHorizontal(Fila, 4, 'izquierda');
    Excel.Negrita(Fila, 4, True);
    Excel.Escribir(Fila, 5, Importe('TOTAL_LIQUIDO_FAC'));
    Excel.Formato(Fila, 5, '#,##0.00" €"');
    Excel.AlinearHorizontal(Fila, 5, 'derecha');
    Excel.Negrita(Fila, 5, True);
    Excel.TamanoFuente(Fila, 5, 14);
    Fila := Fila + 2;
    Excel.Escribir(Fila, 1, 'Forma de Pago:');
    Excel.Negrita(Fila, 1, True);
    Excel.Escribir(Fila, 2,
      Excel.TextoCampoOrigen('Factura', 'FORMA_PAGO_FAC', 1));
    Excel.Combinar(Fila, 2, 1, 4);
  end;

  procedure FormatearTitulo(Fila, Columna: Integer; Alineacion: string);
  begin
    Excel.Negrita(Fila, Columna, True);
    Excel.AlinearHorizontal(Fila, Columna, Alineacion);
    Excel.BordeInferior(Fila, Columna, 6);
  end;

  begin
    // Los valores se toman del informe que se está abriendo.
    // Factura: cabecera del documento abierto.
    // Lineas: registros de la factura, ordenados por LINEA_FACLIN.

    // Hoja 1
    if Excel.ReconstruirHojaDinamica(1, 13) then
    begin
      // Datos de la ejecución actual (fila, columna, cantidad).
      // Puedes escribir un título con Excel.EscribirEn.
      Excel.CopiarDatosOrigen(2, 1, 1);
      Excel.EscribirEn(Coordenadas('E2'),
        'Fecha: ' + Excel.TextoCampoOrigen('Factura', 'FECHA_FAC', 1));
      Excel.EscribirEn(Coordenadas('E3'),
        'Número: ' + Excel.DocumentoOrigen('Factura', 'SERIE_FAC',
          'NUMERO_FAC', '', 1));
      Excel.CopiarDatosOrigen(5, 1, 1);
      Excel.CopiarDatosOrigen(5, 4, 1);
      Excel.EscribirEn(Coordenadas('A6'),
        Excel.TextoCampoOrigen('Factura', 'RAZON_SOCIAL_EMPRESA_FAC', 1));
      Excel.EscribirEn(Coordenadas('D6'),
        Excel.TextoCampoOrigen('Factura', 'RAZON_SOCIAL_CLIENTE_FAC', 1));
      Excel.EscribirEn(Coordenadas('A7'),
        'NIF: ' + Excel.TextoCampoOrigen('Factura', 'NIF_EMPRESA_FAC', 1));
      Excel.EscribirEn(Coordenadas('D7'),
        'NIF: ' + Excel.TextoCampoOrigen('Factura', 'NIF_CLIENTE_FAC', 1));
      Excel.EscribirEn(Coordenadas('A8'),
        Excel.TextoCampoOrigen('Factura', 'DIRECCION1_EMPRESA_FAC', 1));
      Excel.EscribirEn(Coordenadas('D8'),
        Excel.TextoCampoOrigen('Factura', 'DIRECCION1_CLIENTE_FAC', 1));
      Excel.EscribirEn('A9',
        Excel.TextoCampoOrigen('Factura', 'CODIGO_POSTAL_EMPRESA_FAC', 1) +
        ' ' + Excel.TextoCampoOrigen('Factura', 'POBLACION_EMPRESA_FAC', 1));
      Excel.EscribirEn('D9',
        Excel.TextoCampoOrigen('Factura', 'CODIGO_POSTAL_CLIENTE_FAC', 1) +
        ' ' + Excel.TextoCampoOrigen('Factura', 'POBLACION_CLIENTE_FAC', 1));
      Excel.EscribirEn('A12', 'Descripción');
      Excel.EscribirEn('B12', 'Cantidad');
      Excel.EscribirEn('C12', 'Precio');
      Excel.EscribirEn('D12', '% IVA');
      Excel.EscribirEn('E12', 'Total');

      // Fórmulas

      // Columnas, filas y combinaciones
      Excel.AnchoColumna('A', 280);
      Excel.AnchoColumna('B', 60);
      Excel.AnchoColumna('C', 80);
      Excel.AnchoColumna('D', 180);
      Excel.AnchoColumna('E', 110);
      Excel.ColumnaVisibleEn('F', False);
      Excel.ColumnaVisibleEn('G', False);
      Excel.Alto(2, 30);
      Excel.CombinarEn('A6', 1, 3);
      Excel.CombinarEn('A7', 1, 3);
      Excel.CombinarEn('A8', 1, 3);
      Excel.CombinarEn('A9', 1, 3);
      Excel.CombinarEn('D6', 1, 2);
      Excel.CombinarEn('D7', 1, 2);
      Excel.CombinarEn('D8', 1, 2);
      Excel.CombinarEn('D9', 1, 2);

      // Formatos de celda
      Excel.NegritaEn('A2', True);
      Excel.TamanoFuenteEn('A2', 18);
      Excel.AlinearHorizontalEn('A2', 'izquierda');
      Excel.AlinearHorizontalEn('E2', 'derecha');
      Excel.NegritaEn('E3', True);
      Excel.AlinearHorizontalEn('E3', 'derecha');
      Excel.NegritaEn('A5', True);
      Excel.AlinearHorizontalEn('A5', 'izquierda');
      Excel.NegritaEn('D5', True);
      Excel.AlinearHorizontalEn('D5', 'izquierda');
      Excel.AlinearHorizontalEn('A6', 'izquierda');
      Excel.AlinearHorizontalEn('B6', 'izquierda');
      Excel.AlinearHorizontalEn('C6', 'izquierda');
      Excel.AlinearHorizontalEn('D6', 'izquierda');
      Excel.AlinearHorizontalEn('E6', 'izquierda');
      Excel.AlinearHorizontalEn('A7', 'izquierda');
      Excel.AlinearHorizontalEn('B7', 'izquierda');
      Excel.AlinearHorizontalEn('C7', 'izquierda');
      Excel.AlinearHorizontalEn('D7', 'izquierda');
      Excel.AlinearHorizontalEn('E7', 'izquierda');
      Excel.AlinearHorizontalEn('A8', 'izquierda');
      Excel.AlinearHorizontalEn('B8', 'izquierda');
      Excel.AlinearHorizontalEn('C8', 'izquierda');
      Excel.AlinearHorizontalEn('D8', 'izquierda');
      Excel.AlinearHorizontalEn('E8', 'izquierda');
      Excel.AlinearHorizontalEn('A9', 'izquierda');
      Excel.AlinearHorizontalEn('B9', 'izquierda');
      Excel.AlinearHorizontalEn('C9', 'izquierda');
      Excel.AlinearHorizontalEn('D9', 'izquierda');
      Excel.AlinearHorizontalEn('E9', 'izquierda');
      FormatearTitulo(12, 1, 'izquierda');
      FormatearTitulo(12, 2, 'derecha');
      FormatearTitulo(12, 3, 'derecha');
      FormatearTitulo(12, 4, 'derecha');
      FormatearTitulo(12, 5, 'derecha');
      EscribirLineasImpuestosYTotales;
    end;
    Excel.UsarHojaPorIndice(1);
  end.
  '''
