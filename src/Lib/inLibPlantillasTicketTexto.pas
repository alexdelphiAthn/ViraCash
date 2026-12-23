unit inLibPlantillasTicketTexto;

interface

uses
  inLibFTicket, inLibPerfilesUsuarioIntf;

const
  cPerfilPlantillasTicketTexto = 'PlantillasTicketTexto';
  cPlantillaTicketTextoBase = 'BLOQUE DATOS';
  cPerfilGruposTicket = 'GruposEdicionTicket';
  cGrupoEdicionTicketActual = 'Actual';
  cParametroGrupoEdicionTicket = 'vgerGrupoEdicionTicket';
  cParametroMotorTicket = 'vgerMotorTicket';
  cMotorTicketDebug = 'DEBUG';
  cMotorTicketEscPos = 'ESCPOS';
  cMotorTicketFastReports = 'FASTREPORTS';

type
  TTicketPromocionDiseno = record
    Id, Codigo, Nombre: string;
  end;

  TReglaContenidoTicket = record
    Concepto: Boolean;
    Rotulo, Formato: string;
  end;

  TDisenoTicketTexto = record
    Cabecera, Pie, Articulo: string;
    CabeceraArticulos, PieVenta: string;
    CodigoCabeceraArticulos, CodigoPieVenta: string;
    Separado, TieneContenido: Boolean;
    Secciones: array[TSeccionVentaTicket] of string;
    Contenido: array[TCampoFormatoTicket] of string;
    ReglasContenido: TArray<TReglaContenidoTicket>;
  end;

  TDatosDisenoTicketTexto = record
    Marcas: TArray<TMarcaTicketTexto>;
    Articulos: TArray<TArticuloFormatoTicket>;
    Lineas: TArray<TLineaFormatoTicket>;
    Secciones: TPosicionesVentaTicket;
    FinCabeceraArticulos, FinPieTexto: Integer;
  end;

  TLineaCodigoTicket = record
    Bloque, Cierre, Comando: string;
    LineaPlantilla: Integer;
  end;
  TLineasCodigoTicket = TArray<TLineaCodigoTicket>;

function CompilarDisenoTicketTexto(ATipo: TTipoTicketTexto;
  const ATexto: string; out ADiseno: TDisenoTicketTexto;
  out AError: string): Boolean;
function TieneDetalleArticuloTicket(ATipo: TTipoTicketTexto): Boolean;
function EjemploDisenoTicketTexto(ATipo: TTipoTicketTexto): string;
function CapturarDatosDisenoTicketTexto(
  ATicket: TTicketTermico): TDatosDisenoTicketTexto;
function RenderizarDisenoTicketTexto(ATicket: TTicketTermico;
  const AComandos: string; const ADiseno: TDisenoTicketTexto;
  ATipo: TTipoTicketTexto = ttSinPlantilla;
  const APaginaPromocion: string = ''): string; overload;
function RenderizarDisenoTicketTexto(const ADatos: TDatosDisenoTicketTexto;
  const AComandos: string; const ADiseno: TDisenoTicketTexto;
  ATipo: TTipoTicketTexto; const APaginaPromocion: string): string; overload;
function PerfilGrupoTicket(const AGrupo: string): string;
function MotorTicketHeredado(const ATipo, AImpresora, AFormato: string): string;
function PlantillaTicketTextoOriginal(ATipo: TTipoTicketTexto): string;
function DesglosarPlantillaTicketTexto(ATipo: TTipoTicketTexto;
  const ATexto: string): string;
function NombreTicketTexto(ATipo: TTipoTicketTexto): string;
function LineasDetalleMuestraTicket(ATipo: TTipoTicketTexto): TArray<string>;
function ComandosMuestraTicketTexto(ATipo: TTipoTicketTexto;
  const APaginaPromocion: string; const ADiseno: TDisenoTicketTexto): string;
procedure GenerarMuestraTicketTexto(ATipo: TTipoTicketTexto;
  const APaginaPromocion: string; out ADatos: TDatosDisenoTicketTexto;
  out AComandos: string);
function GenerarCodigoTicketTexto(ATipo: TTipoTicketTexto;
  const APagina: string; const ADatos: TDatosDisenoTicketTexto;
  const APlantilla: string; out ALineas: TLineasCodigoTicket): string;
function AplicarCodigoTicketTexto(const ACodigo, APlantilla: string;
  const ALineas: TLineasCodigoTicket; out AResultado, AError: string): Boolean;
function ClaveTicketTexto(ATipo: TTipoTicketTexto;
  const APaginaPromocion: string = ''): string;
function CompilarPlantillaTicketTexto(const ATexto: string;
  out ACabecera, APie, AError: string): Boolean;
function CargarPlantillaTicketTexto(const ALectura: ILectorPerfilesUsuario;
  ATipo: TTipoTicketTexto; const AUsuario, AGrupo: string;
  const APerfilPlantilla: string = cPerfilPlantillasTicketTexto;
  const APaginaPromocion: string = ''): string;
function AplicarPlantillasTicketTexto(ATicket: TTicketTermico;
  const AComandos: string; const ALectura: ILectorPerfilesUsuario;
  const AGrupo: string = ''): string;

implementation

uses
  System.Classes, System.SysUtils, System.StrUtils, System.Character,
  System.TypInfo,
  System.Generics.Collections, System.Generics.Defaults,
  EscPosScript, inLibMsgTickets, inLibTicketDesgloseIva, inLibIdiomaConsultoria,
  inLibTraspasoTicket, inLibTraspasoTicketIntf;

type
  TBloqueEditableTicket = (beNinguno, beArticulo,
    beCabeceraArticulos, bePie);
  TEdicionTicketTexto = record
    Inicio, Fin, Orden: Integer;
    Comandos: string;
  end;

const
  cBloquesEditables: array[TBloqueEditableTicket] of string = (
    '', 'ARTICULO', 'CABECERA ARTICULOS', 'PIE');
  cBloquesVenta: array[TSeccionVentaTicket] of string = (
    'BLOQUE CABECERA', 'BLOQUE ARTICULOS', 'BLOQUE COBRO', 'BLOQUE VALES',
    'BLOQUE IVA', 'BLOQUE PIE', '');
  cCamposContenido: array[TCampoFormatoTicket] of string = (
    '', 'LINEAS', 'COLUMNAS', 'DOCUMENTO', 'EMPRESA', 'DIRECCION',
    'LOCALIDAD', 'NIF', 'TELEFONO', 'OPERACION', 'FECHA_CAJA', 'CLIENTE',
    'TOTAL', 'PAGO', 'CAMBIO', 'IVA', 'DESPEDIDA', 'EMPLEADO',
    'PIE_EMPRESA_1', 'PIE_EMPRESA_2', 'PIE_EMPRESA_3', 'PIE_EMPRESA_4',
    'TEXTO_LEGAL_EMPRESA', 'BASE_IMPONIBLE', 'CUOTA_IVA',
    'RECARGO_EQUIVALENCIA', 'TOTAL_BRUTO', 'DESCUENTO', 'PROVEEDOR_REPOSICION',
    'SEPARADOR_PROVEEDOR', 'STOCK_ORIGEN_SOLICITUD', 'STOCK_DESTINO_SOLICITUD');
  cCamposDesgloseIva = [cfBaseImponible, cfCuotaIva, cfRecargoEquivalencia];
  cContenidoColumnas = 'COLUMNAS [IZQUIERDA] | [DERECHA] | [ANCHO]';
  cContenidoLinea = 'LINEA [TEXTO]';
  cInicioContenido = 'CONTENIDO ';
  cFinContenido = 'FIN CONTENIDO';
  cSelectorConcepto = 'CONCEPTO ';
  cSelectorTexto = 'TEXTO ';
  cMaximoDisenoTicket = 8000;
  cNombres: array[TTipoTicketTexto] of string = (
    '', 'Venta', 'Devolución', 'Ticket regalo', 'Entrada de cambio',
    'Gasto de caja', 'Retirada de caja',
    'Solicitud de traspaso', 'Reposición', 'Traspaso', 'Pérdida en tránsito',
    'Arqueo', 'Recuento de caja', 'Tira de caja', 'Resguardo de depósito',
    'Copia para la prenda', 'Recordatorio de cliente', 'Resguardo de garantía',
    'Recepción de reparación', 'Envío al fabricante', 'Entrega de reparación',
    'Albarán de reparación', 'Retirada de lotes', 'Hoja de reparaciones',
    'Vale de saldo', 'Vale promocional');

function LineasDetalleMuestraTicket(ATipo: TTipoTicketTexto): TArray<string>;
const
  cSeparador = '------------------------------------------';
begin
  case ATipo of
    ttVenta:
      Result := ['Artículo                  Cant.    Importe',
        'DEMO-01                       2     24,20 €',
        'DEMO-02                       1      5,50 €',
        'TOTAL                               29,70 €',
        'IVA incluido                         4,70 €',
        'Tarjeta                             20,00 €',
        'Efectivo                             9,70 €'];
    ttDevolucion:
      Result := ['Ticket original: DEMO/000042', cSeparador,
        'Artículo                  Cant.    Importe',
        'ART-001                      -1    -30,00 €',
        'TOTAL A DEVOLVER                   30,00 €',
        'Forma de pago: Efectivo'];
    ttRegalo:
      Result := ['Ticket de origen: DEMO/000042', cSeparador,
        'Artículo                         Cantidad',
        'ART-001 · Artículo DEMO               1 ud'];
    ttEntradaCaja, ttGastoCaja, ttRetiradaCaja:
      Result := ['Concepto: movimiento de efectivo', 'Empleado: DEMO',
        cSeparador, 'Importe                            50,00 €',
        'Forma de pago: Efectivo'];
    ttSolicitud, ttReposicion, ttTraspaso, ttPerdidaTransito:
      Result := ['Almacén origen: Principal', 'Almacén destino: Tienda 2',
        cSeparador, 'Artículo                         Cantidad',
        'ART-001                                 2',
        'ART-002                                 3',
        'TOTAL UNIDADES                          5'];
    ttArqueo, ttRecuento, ttTiraCaja:
      Result := ['Desde 09:00 hasta 20:00', 'Empleado: DEMO', cSeparador,
        'Efectivo                          120,00 €',
        'Tarjeta                            80,00 €',
        'TOTAL                             200,00 €'];
    ttDeposito, ttCopiaPrenda:
      Result := ['Cliente: CLIENTE DEMO', 'Artículo: ART-001',
        cSeparador, 'Importe a cuenta                   20,00 €',
        'Pendiente                          30,00 €'];
    ttRecordatorio:
      Result := ['Cliente: CLIENTE DEMO', cSeparador,
        'Artículo reservado: ART-001', 'Fecha prevista de recogida: 15/01'];
    ttGarantia:
      Result := ['Cliente: CLIENTE DEMO', cSeparador,
        'Artículo: ART-001', 'Documento de compra: DEMO/000042'];
    ttRecepcionReparacion, ttEnvioReparacion, ttEntregaReparacion,
    ttAlbaranReparacion, ttHojaReparacion:
      Result := ['Reparación: REP-000123', 'Cliente: CLIENTE DEMO',
        cSeparador, 'Artículo: ART-001', 'Descripción: Ajuste de cierre'];
    ttRetiradaLotes:
      Result := ['Motivo: retirada de mercancía', cSeparador,
        'Artículo                 Lote      Unidades',
        'ART-001                  L001             2',
        'Caducidad: 31/01/2027'];
    ttValeSaldo:
      Result := ['Código del vale: DEMO-000123', cSeparador,
        'Saldo disponible                   15,00 €'];
  else
    Result := ['Código del vale: DEMO-000123', cSeparador,
      'Canjeable por 1 unidad de CALZADO'];
  end;
end;

procedure GenerarMuestraTicketTexto(ATipo: TTipoTicketTexto;
  const APaginaPromocion: string; out ADatos: TDatosDisenoTicketTexto;
  out AComandos: string);
var
  oTicket: TTicketTermico;
  iInicio: Integer;

  procedure ComponerSolicitudDemo;
  var
    rCabecera: TSolicitudTraspasoTicket;
    aLineas: TArray<TLineaSolicitudTraspasoTicket>;
  begin
    rCabecera := Default(TSolicitudTraspasoTicket);
    rCabecera.Origen := '01';
    rCabecera.Destino := '02';
    rCabecera.Empleado := 'DEMO';
    rCabecera.Estado := 'ENVIADA';
    rCabecera.Fecha := EncodeDate(2026, 1, 12) + EncodeTime(10, 30, 0, 0);
    if ATipo = ttReposicion then
    begin
      rCabecera.Tipo := 'AUTO';
      rCabecera.InstanteVentasDesde := EncodeDate(2026, 1, 10);
      rCabecera.InstanteVentasHasta := EncodeDate(2026, 1, 12);
    end;
    SetLength(aLineas, 2);
    aLineas[0].Sku := 'DEMO-01';
    aLineas[0].Descripcion := 'Cuaderno A5';
    aLineas[0].CantidadPedida := 2;
    aLineas[0].StockOrigen := 24;
    aLineas[0].StockDestino := 5;
    aLineas[0].CodigoProveedor := '01';
    aLineas[0].Proveedor := 'Proveedor DEMO 01';
    aLineas[1].Sku := 'DEMO-02';
    aLineas[1].Descripcion := 'Libro de ejemplo';
    aLineas[1].CantidadPedida := 4;
    aLineas[1].StockOrigen := 18;
    aLineas[1].StockDestino := 2;
    aLineas[1].CodigoProveedor := '02';
    aLineas[1].Proveedor := 'Proveedor DEMO 02';
    TTraspasoTicket.ComponerSolicitud(oTicket, rCabecera, aLineas, 'DEMO',
      '000123');
  end;

  procedure ArticuloVenta(const ACodigo, ADescripcion, ACantidad, AImporte,
    ANeto, APrecio: string);
  var
    sCantidad: string;
    iEspacio: Integer;
  begin
    iInicio := oTicket.PosicionTexto;
    iEspacio := Pos(' ', ACantidad);
    if iEspacio = 0 then
      iEspacio := Length(ACantidad) + 1;
    sCantidad := Format('%4s', [Copy(ACantidad, 1, iEspacio - 1)]) +
      Copy(ACantidad, iEspacio, MaxInt);
    if ATipo = ttRegalo then
    begin
      oTicket.EscribirLinea(ColumnaArticuloTicket(ACodigo, sCantidad, ''));
      oTicket.EscribirLinea(ADescripcion);
      oTicket.RegistrarArticulo(iInicio, ACodigo, ADescripcion, ACantidad,
        '', '', '');
    end
    else
    begin
      oTicket.TextoColumnas(
        ColumnaArticuloTicket(ACodigo, sCantidad, AImporte), AImporte);
      oTicket.EscribirLinea(ADescripcion);
      oTicket.RegistrarArticulo(iInicio, ACodigo, ADescripcion, ACantidad,
        AImporte, ANeto, APrecio);
    end;
  end;

  procedure ComponerDemoGeneral;
  var
    sLinea: string;
  begin
    oTicket.Inicializar;
    oTicket.MarcarSeccion(svCabecera);
    oTicket.Alinear(alCentro);
    oTicket.Negrita(True);
    oTicket.EscribirLinea('EMPRESA DEMO', cfEmpresa);
    oTicket.EscribirLinea(NombreTicketTexto(ATipo));
    oTicket.Negrita(False);
    oTicket.Alinear(alIzquierda);
    oTicket.TextoColumnas('12/01/2026 10:30', 'Sucursal DEMO · Caja 01',
      N_CHAR_LIN, cfFechaCaja);
    oTicket.EscribirLinea('Documento DEMO-000123', cfDocumento);
    if not (ATipo in [ttVenta, ttDevolucion, ttRegalo]) then
      oTicket.LineaSeparadora;
    oTicket.MarcarSeccion(svArticulos);
    case ATipo of
      ttValePromocional:
        oTicket.EscribirValePromocional(
          'DEMO23456789ABCDEF0123456789ABCD', 'CALZADO', '',
          APaginaPromocion);
      ttVenta, ttDevolucion, ttRegalo:
        begin
          oTicket.LineaSeparadora;
          oTicket.EscribirLinea(STicketCabeceraArticulos);
          oTicket.LineaSeparadora;
          oTicket.MarcarFinCabeceraArticulos;
          if ATipo = ttDevolucion then
            ArticuloVenta('DEMO-01', 'Cuaderno A5', '-2 ud', '-24,20 €',
              '-20,00 €', '12,10 €')
          else
          begin
            ArticuloVenta('DEMO-01', 'Cuaderno A5', '2 ud', '24,20 €',
              '20,00 €', '12,10 €');
            ArticuloVenta('DEMO-02', 'Libro de ejemplo', '1 ud', '5,50 €',
              '5,00 €', '5,50 €');
          end;
          oTicket.MarcarSeccion(svCobro);
          if ATipo = ttVenta then
          begin
            oTicket.TextoColumnas('Total', '29,70 €', N_CHAR_LIN, cfTotal);
            oTicket.TextoColumnas('Tarjeta', '20,00 €', N_CHAR_LIN, cfPago);
            oTicket.TextoColumnas('Efectivo', '9,70 €', N_CHAR_LIN, cfPago);
          end
          else if ATipo = ttDevolucion then
            oTicket.TextoColumnas('Devuelto en efectivo', '24,20 €',
              N_CHAR_LIN, cfTotal);
          oTicket.MarcarSeccion(svVales);
          oTicket.MarcarSeccion(svImpuestos);
          if ATipo = ttVenta then
            EscribirDesgloseIvaTicket(oTicket, TramosIvaTicket(
              ImportesIvaTicket(20, 4.20, 21), ImportesIvaTicket(5, 0.50, 10),
              Default(TImportesIvaTicket), Default(TImportesIvaTicket)))
          else if ATipo = ttDevolucion then
            EscribirDesgloseIvaTicket(oTicket, TramosIvaTicket(
              ImportesIvaTicket(-20, -4.20, 21), Default(TImportesIvaTicket),
              Default(TImportesIvaTicket), Default(TImportesIvaTicket)));
          oTicket.MarcarSeccion(svPie);
          oTicket.EscribirEmpleado('DEMO');
          oTicket.EscribirLinea('Gracias por su visita', cfDespedida);
          oTicket.MarcarFinPieTexto;
          oTicket.EscribirLineasPieEmpresa(['Línea 1 del pie de empresa',
            'Línea 2 del pie de empresa', 'Línea 3 del pie de empresa',
            'Línea 4 del pie de empresa']);
        end;
      ttTraspaso, ttPerdidaTransito:
        begin
          oTicket.EscribirLinea('Almacén origen: Principal');
          oTicket.EscribirLinea('Almacén destino: Tienda 2');
          oTicket.EscribirLinea('Artículo                         Cantidad');
          oTicket.MarcarFinCabeceraArticulos;
          iInicio := oTicket.PosicionTexto;
          oTicket.TextoColumnas('DEMO-01 · Cuaderno A5', '2 ud');
          oTicket.RegistrarArticulo(iInicio, 'DEMO-01',
            'Cuaderno A5', '2 ud', '', '', '', '10', '5');
        end;
    else
      for sLinea in LineasDetalleMuestraTicket(ATipo) do
        oTicket.EscribirLinea(sLinea);
    end;
    oTicket.MarcarSeccion(svFin);
    oTicket.AvanzarYCortarPapel(4);
  end;

begin
  oTicket := TTicketTermico.Create('DEBUG', nil, ATipo);
  try
    if ATipo in [ttSolicitud, ttReposicion] then
      ComponerSolicitudDemo
    else
      ComponerDemoGeneral;
    ADatos := CapturarDatosDisenoTicketTexto(oTicket);
    AComandos := oTicket.ObtenerComandos;
  finally
    oTicket.Free;
  end;
end;

function ComandosMuestraTicketTexto(ATipo: TTipoTicketTexto;
  const APaginaPromocion: string; const ADiseno: TDisenoTicketTexto): string;
var
  rDatos: TDatosDisenoTicketTexto;
  sComandos: string;
begin
  GenerarMuestraTicketTexto(ATipo, APaginaPromocion, rDatos, sComandos);
  Result := RenderizarDisenoTicketTexto(rDatos, sComandos, ADiseno, ATipo,
    APaginaPromocion);
end;

function PerfilGrupoTicket(const AGrupo: string): string;
begin
  if Trim(AGrupo) = '' then
    Result := 'EdicionTicket/' + LowerCase(cGrupoEdicionTicketActual)
  else
    Result := 'EdicionTicket/' + LowerCase(Trim(AGrupo));
end;

function MotorTicketHeredado(const ATipo, AImpresora, AFormato: string): string;
begin
  if (Trim(AImpresora) = '') or SameText(Trim(AImpresora), 'DEBUG') then
    Result := cMotorTicketDebug
  else if (Trim(AFormato) <> '') and not SameText(ATipo, 'EDITOR') then
    Result := cMotorTicketFastReports
  else
    Result := cMotorTicketEscPos;
end;

function PlantillaTicketTextoOriginal(ATipo: TTipoTicketTexto): string;
begin
  Result := '; ' + NombreTicketTexto(ATipo) + sLineBreak;
  if ATipo in [ttVenta, ttDevolucion, ttRegalo] then
    Result := Result +
      'BLOQUE CABECERA' + sLineBreak +
      'BLOQUE ARTICULOS' + sLineBreak +
      'BLOQUE COBRO' + sLineBreak +
      'BLOQUE VALES' + sLineBreak +
      'BLOQUE IVA' + sLineBreak +
      'BLOQUE PIE' + sLineBreak +
      '; El pie incluye las líneas de la empresa.'
  else
    Result := Result + cPlantillaTicketTextoBase;
  Result := DesglosarPlantillaTicketTexto(ATipo, Result);
end;

function LineasArticuloOriginal(ATipo: TTipoTicketTexto): string;
begin
  if ATipo in [ttVenta, ttDevolucion] then
    Result := 'COLUMNAS_ARTICULO [CODIGO] | [CANTIDAD] | [IMPORTE]' +
      sLineBreak + 'LINEA [DESCRIPCION_CORTA]'
  else if ATipo = ttRegalo then
    Result := 'COLUMNAS_ARTICULO [CODIGO] | [CANTIDAD]' + sLineBreak +
      'LINEA [DESCRIPCION_CORTA]'
  else if ATipo = ttSolicitud then
    Result := 'NEGRITA ON' + sLineBreak + 'LINEA [CODIGO]' + sLineBreak +
      'NEGRITA OFF' + sLineBreak + 'LINEA [DESCRIPCION_CORTA]' + sLineBreak +
      'COLUMNAS ' + Trim(STicketUnidadesPedidas) + ' | [CANTIDAD]'
  else if ATipo = ttReposicion then
    Result := 'FUENTE [FUENTE_REPOSICION]' + sLineBreak +
      'COLUMNAS_FIJAS [CODIGO]  [DESCRIPCION] | [CANTIDAD] | ' +
      '[STOCK_ORIGEN] | [ANCHOS_REPOSICION]' + sLineBreak + 'FUENTE A'
  else
    Result := 'COLUMNAS [CODIGO] · [DESCRIPCION] | [CANTIDAD]';
end;

function EsArticuloOriginal(ATipo: TTipoTicketTexto;
  const ATexto: string): Boolean;
var
  sAnterior: string;
begin
  sAnterior := LineasArticuloOriginal(ATipo);
  if ATipo in [ttVenta, ttDevolucion] then
    sAnterior := 'COLUMNAS [CODIGO] [CANTIDAD] | [IMPORTE]' + sLineBreak +
      'LINEA [DESCRIPCION]'
  else if ATipo = ttRegalo then
    sAnterior := 'LINEA [CODIGO] [CANTIDAD]' + sLineBreak +
      'LINEA [DESCRIPCION]';
  if ATipo in [ttSolicitud, ttReposicion] then
    sAnterior := 'COLUMNAS [CODIGO] · [DESCRIPCION] | [CANTIDAD]';
  Result := (ATexto = LineasArticuloOriginal(ATipo)) or (ATexto = sAnterior);
end;

function LineaContenidoOriginal(ACampo: TCampoFormatoTicket): string;
begin
  if ACampo in [cfColumnas, cfOperacion, cfFechaCaja, cfTotal, cfPago,
    cfCambio, cfIva, cfTotalBruto, cfDescuento, cfStockOrigenSolicitud,
    cfStockDestinoSolicitud] + cCamposDesgloseIva then
    Result := cContenidoColumnas
  else
    Result := cContenidoLinea;
end;

function DesglosarPlantillaTicketTexto(ATipo: TTipoTicketTexto;
  const ATexto: string): string;
var
  oLineas: TStringList;
  sLinea, sDetalle: string;
  i, iDatos: Integer;
  eCampo: TCampoFormatoTicket;
  bArticulo, bDetallada: Boolean;

  procedure AgregarCampo(ACampo: TCampoFormatoTicket);
  begin
    sDetalle := sDetalle + cInicioContenido + cCamposContenido[ACampo] +
      sLineBreak + '  ' + LineaContenidoOriginal(ACampo) + sLineBreak +
      cFinContenido + sLineBreak + sLineBreak;
  end;

begin
  Result := ATexto;
  iDatos := -1;
  bArticulo := False;
  bDetallada := False;
  sDetalle := '';
  oLineas := TStringList.Create;
  try
    oLineas.Text := ATexto;
    for i := 0 to oLineas.Count - 1 do
    begin
      sLinea := Trim(oLineas[i]);
      if SameText(sLinea, cPlantillaTicketTextoBase) then
        iDatos := i;
      bArticulo := bArticulo or SameText(sLinea, 'ARTICULO');
      bDetallada := bDetallada or StartsText(cInicioContenido, sLinea);
    end;
    if not bDetallada then
    begin
      if TieneDetalleArticuloTicket(ATipo) and not bArticulo then
        sDetalle := 'ARTICULO' + sLineBreak + LineasArticuloOriginal(ATipo) +
          sLineBreak + 'FIN ARTICULO' + sLineBreak + sLineBreak;
      if ATipo in [ttVenta, ttDevolucion, ttRegalo] then
        for eCampo := cfDocumento to cfDespedida do
          if not ((ATipo = ttRegalo) and
            (eCampo in [cfCliente, cfTotal, cfPago, cfCambio, cfIva])) then
            AgregarCampo(eCampo);
      AgregarCampo(cfLineas);
      AgregarCampo(cfColumnas);
      if iDatos >= 0 then
      begin
        oLineas[iDatos] := TrimRight(sDetalle);
        Result := TrimRight(oLineas.Text);
      end
      else if Trim(ATexto) <> '' then
        Result := TrimRight(ATexto) + sLineBreak + sLineBreak +
          TrimRight(sDetalle);
    end;
  finally
    oLineas.Free;
  end;
end;

function NombreTicketTexto(ATipo: TTipoTicketTexto): string;
begin
  Result := cNombres[ATipo];
end;

function ClaveTicketTexto(ATipo: TTipoTicketTexto;
  const APaginaPromocion: string): string;
begin
  Result := Copy(GetEnumName(TypeInfo(TTipoTicketTexto), Ord(ATipo)), 3, MaxInt);
  if (ATipo = ttValePromocional) and (APaginaPromocion <> '') then
    Result := Result + '/' + APaginaPromocion;
end;

procedure RestablecerEstilo(ATicket: TTicketTermico);
begin
  ATicket.Alinear(alIzquierda);
  ATicket.SeleccionarFuente(ftRasterA);
  ATicket.Tamano(1, 1);
  ATicket.Negrita(False);
  ATicket.Subrayado(False);
  ATicket.Inverso(False);
end;

function Fragmento(ATicket: TTicketTermico; APendiente: Boolean): string;
begin
  if APendiente then
    ATicket.EscribirLinea('');
  Result := ATicket.ObtenerComandos;
  if Result <> '' then
  begin
    RestablecerEstilo(ATicket);
    Result := ATicket.ObtenerComandos;
  end;
end;

function CompilarPlantillaTicketTexto(const ATexto: string;
  out ACabecera, APie, AError: string): Boolean;
var
  oLineas: TStringList;
  oTicket: TTicketTermico;
  sLinea, sComando, sValor: string;
  c: Char;
  i, iEspacio: Integer;
  bDatos, bPendiente, bHayComandos: Boolean;
begin
  ACabecera := '';
  APie := '';
  AError := '';
  if Length(ATexto) > 4000 then
    AError := Format(TextoEditorTicket(
      'La plantilla puede tener hasta %d caracteres.'), [4000]);
  oLineas := TStringList.Create;
  oTicket := TTicketTermico.Create('');
  try
    oLineas.Text := ATexto;
    bDatos := False;
    bPendiente := False;
    bHayComandos := False;
    i := 0;
    while (AError = '') and (i < oLineas.Count) do
    begin
      sLinea := Trim(StringReplace(oLineas[i], #9, ' ', [rfReplaceAll]));
      Inc(i);
      if (sLinea <> '') and (sLinea[1] <> ';') then
      begin
        for c in sLinea do
          if c.IsControl then
            AError := Format(TextoEditorTicket(
              'Línea %d. El texto contiene un control.'), [i]);
        if AError = '' then
        begin
          if SameText(sLinea, cPlantillaTicketTextoBase) then
          begin
            if bDatos then
              AError := Format(TextoEditorTicket(
                'Línea %d. BLOQUE DATOS está repetido.'), [i])
            else
            begin
              ACabecera := Fragmento(oTicket, bPendiente);
              oTicket.Limpiar;
              bPendiente := False;
              bHayComandos := False;
              bDatos := True;
            end;
          end
          else
          begin
            if not bHayComandos then
            begin
              RestablecerEstilo(oTicket);
              bHayComandos := True;
            end;
            iEspacio := Pos(' ', sLinea);
            if iEspacio = 0 then
              iEspacio := Length(sLinea) + 1;
            sComando := UpperCase(Copy(sLinea, 1, iEspacio - 1));
            sValor := Trim(Copy(sLinea, iEspacio + 1, MaxInt));
            if not CompilarComandoEscPos(oTicket, sComando, sValor,
              bPendiente) then
              AError := Format(TextoEditorTicket(
                'Línea %d. Revisa el comando %s.'), [i, sComando]);
          end;
        end;
      end;
    end;
    if (AError = '') and not bDatos then
      AError := TextoEditorTicket(
        'Añade BLOQUE DATOS en el lugar del contenido del ticket.');
    Result := AError = '';
    if Result then
      APie := Fragmento(oTicket, bPendiente)
    else
      ACabecera := '';
  finally
    oTicket.Free;
    oLineas.Free;
  end;
end;

function TieneDetalleArticuloTicket(ATipo: TTipoTicketTexto): Boolean;
begin
  Result := ATipo in [ttVenta, ttDevolucion, ttRegalo, ttSolicitud,
    ttReposicion, ttTraspaso, ttPerdidaTransito];
end;

function EjemploDisenoTicketTexto(ATipo: TTipoTicketTexto): string;
begin
  Result := PlantillaTicketTextoOriginal(ATipo);
  if TieneDetalleArticuloTicket(ATipo) then
  begin
    if ATipo in [ttVenta, ttDevolucion] then
      Result := StringReplace(Result, LineasArticuloOriginal(ATipo),
        'LINEA [DESCRIPCION]' + sLineBreak +
        'COLUMNAS [CODIGO] x [CANTIDAD] | [IMPORTE]', [])
    else
      Result := StringReplace(Result, LineasArticuloOriginal(ATipo),
        'LINEA [DESCRIPCION]' + sLineBreak +
        'LINEA [CODIGO] x [CANTIDAD]', []);
  end
  else
    Result := 'LINEA ViraCash DEMO' + sLineBreak + Result + sLineBreak +
      'LINEA Documento de ejemplo';
  if ATipo = ttReposicion then
    Result := StringReplace(Result, 'FIN ARTICULO',
      'LINEA Existencias: [STOCK_ORIGEN]' + sLineBreak + 'FIN ARTICULO', []);
end;

function CampoArticulo(const AArticulo: TArticuloFormatoTicket;
  const ACampo: string): string;
var
  i: Integer;
begin
  if ACampo = 'CODIGO' then
    Result := AArticulo.Codigo
  else if ACampo = 'DESCRIPCION' then
    Result := AArticulo.Descripcion
  else if ACampo = 'DESCRIPCION_CORTA' then
    Result := Copy(AArticulo.Descripcion, 1, N_CHAR_LIN)
  else if ACampo = 'CANTIDAD' then
    Result := AArticulo.Cantidad
  else if ACampo = 'IMPORTE' then
    Result := AArticulo.Importe
  else if ACampo = 'NETO' then
    Result := AArticulo.Neto
  else if ACampo = 'STOCK_ORIGEN' then
    Result := AArticulo.StockOrigen
  else if ACampo = 'STOCK_DESTINO' then
    Result := AArticulo.StockDestino
  else if ACampo = 'FUENTE_REPOSICION' then
    Result := Chr(Ord('A') + Ord(AArticulo.FormatoReposicion.Fuente))
  else if ACampo = 'ANCHOS_REPOSICION' then
    Result := Format('%d %d %d', [AArticulo.FormatoReposicion.AnchoArticulo,
      AArticulo.FormatoReposicion.AnchoPedido,
      AArticulo.FormatoReposicion.AnchoStockOrigen])
  else
    Result := AArticulo.Precio;
  for i := 1 to Length(Result) do
    if Result[i].IsControl or (Result[i] = '|') then
      Result[i] := ' ';
end;

function EsCampoArticuloTicket(const ACampo: string): Boolean;
begin
  Result := MatchText(ACampo, ['CODIGO', 'DESCRIPCION',
    'DESCRIPCION_CORTA', 'CANTIDAD', 'IMPORTE', 'NETO', 'PRECIO',
    'STOCK_ORIGEN', 'STOCK_DESTINO', 'FUENTE_REPOSICION',
    'ANCHOS_REPOSICION']);
end;

function CompilarArticulo(const ATexto: string;
  const AArticulo: TArticuloFormatoTicket; out AComandos, AError: string):
  Boolean;
var
  sTexto, sIgnorado, sCampo: string;
  iOrigen, iInicio, iFin: Integer;
begin
  sTexto := '';
  iOrigen := 1;
  iInicio := Pos('[', ATexto);
  while iInicio > 0 do
  begin
    iFin := Pos(']', ATexto, iInicio + 1);
    if iFin = 0 then
      Break;
    sTexto := sTexto + Copy(ATexto, iOrigen, iInicio - iOrigen);
    sCampo := UpperCase(Copy(ATexto, iInicio + 1, iFin - iInicio - 1));
    if EsCampoArticuloTicket(sCampo) then
      sTexto := sTexto + CampoArticulo(AArticulo, sCampo)
    else
      sTexto := sTexto + Copy(ATexto, iInicio, iFin - iInicio + 1);
    iOrigen := iFin + 1;
    iInicio := Pos('[', ATexto, iOrigen);
  end;
  sTexto := sTexto + Copy(ATexto, iOrigen, MaxInt);
  Result := CompilarPlantillaTicketTexto(cPlantillaTicketTextoBase +
    sLineBreak + sTexto, sIgnorado, AComandos, AError);
end;

function SustituirCamposLinea(const AFormato: string;
  const ALinea: TLineaFormatoTicket): string;
var
  i, iFin, iOrigen: Integer;
  sCampo, sValor: string;
  j: Integer;
begin
  Result := '';
  iOrigen := 1;
  i := Pos('[', AFormato);
  while i > 0 do
  begin
    iFin := Pos(']', AFormato, i + 1);
    if iFin = 0 then
      Break;
    Result := Result + Copy(AFormato, iOrigen, i - iOrigen);
    sCampo := UpperCase(Copy(AFormato, i + 1, iFin - i - 1));
    if sCampo = 'TEXTO' then
      sValor := ALinea.Texto
    else if sCampo = 'VALOR' then
      sValor := ALinea.Valor
    else if sCampo = 'IZQUIERDA' then
      sValor := ALinea.Izquierda
    else if sCampo = 'DERECHA' then
      sValor := ALinea.Derecha
    else if sCampo = 'ANCHO' then
      if ALinea.Ancho > 0 then
        sValor := IntToStr(ALinea.Ancho)
      else
        sValor := IntToStr(N_CHAR_LIN)
    else
      sValor := Copy(AFormato, i, iFin - i + 1);
    for j := 1 to Length(sValor) do
      if sValor[j].IsControl or (sValor[j] = '|') then
        sValor[j] := ' ';
    Result := Result + sValor;
    iOrigen := iFin + 1;
    i := Pos('[', AFormato, iOrigen);
  end;
  Result := Result + Copy(AFormato, iOrigen, MaxInt);
end;

function CompilarContenidoTicket(const AFormato: string;
  const ALinea: TLineaFormatoTicket; out AComandos: string): Boolean;
var
  oTicket: TTicketTermico;
  sOrden, sComando, sValor: string;
  aColumnas: TArray<string>;
  i, iAncho: Integer;
  bPendiente, bEstilo: Boolean;
  c: Char;
begin
  Result := True;
  AComandos := '';
  if not SameText(Trim(AFormato), 'OMITIR') then
  begin
    oTicket := TTicketTermico.Create('');
    try
      bPendiente := False;
      bEstilo := False;
      for sOrden in AFormato.Split([#10]) do
      begin
        sComando := Trim(StringReplace(sOrden, #9, ' ', [rfReplaceAll]));
        if (sComando = '') or (sComando[1] = ';') then
          Continue;
        for c in sComando do
          if c.IsControl then
            Result := False;
        if not Result then
          Break;
        i := Pos(' ', sComando);
        if i = 0 then
          i := Length(sComando) + 1;
        sValor := SustituirCamposLinea(Trim(Copy(sComando, i + 1, MaxInt)),
          ALinea);
        sComando := UpperCase(Copy(sComando, 1, i - 1));
        if sComando = 'COLUMNAS' then
        begin
          aColumnas := sValor.Split(['|']);
          iAncho := N_CHAR_LIN;
          Result := (Length(aColumnas) = 2) or
            ((Length(aColumnas) = 3) and
             TryStrToInt(Trim(aColumnas[2]), iAncho) and
             (iAncho in [1..255]));
          if Result then
          begin
            oTicket.TextoColumnas(Trim(aColumnas[0]), Trim(aColumnas[1]),
              iAncho);
            bPendiente := False;
          end;
        end
        else
        begin
          bEstilo := bEstilo or MatchText(sComando, ['ALINEAR', 'FUENTE',
            'NEGRITA', 'SUBRAYADO', 'INVERSO', 'TAMANO', 'TAMAÑO']);
          Result := CompilarComandoEscPos(oTicket, sComando, sValor,
            bPendiente);
        end;
        if not Result then
          Break;
      end;
      if Result then
      begin
        if bPendiente then
          oTicket.EscribirLinea('');
        if bEstilo then
          oTicket.RestaurarEstilo(ALinea.Estilo);
        AComandos := oTicket.ObtenerComandos;
        Result := AComandos <> '';
      end;
    finally
      oTicket.Free;
    end;
  end;
end;

// En este punto los alias visibles (por ejemplo [TOTAL]) ya se han
// traducido al campo interno de su bloque. No se validan datos impresos.
function ErrorCamposTicket(const ALinea: string;
  AArticulo, AContenido: Boolean): string;
var
  I, Inicio: Integer;
  Campo: string;
begin
  Result := '';
  Inicio := 0;
  for I := 1 to Length(ALinea) do
  begin
    if ALinea[I] = '[' then
    begin
      if Inicio > 0 then
        Result := TextoEditorTicket('Revisa los corchetes de los campos.');
      Inicio := I;
    end
    else if ALinea[I] = ']' then
    begin
      if Inicio = 0 then
        Result := TextoEditorTicket('Revisa los corchetes de los campos.')
      else
      begin
        Campo := Copy(ALinea, Inicio + 1, I - Inicio - 1);
        if not ((AArticulo and EsCampoArticuloTicket(Campo)) or
          (AContenido and MatchText(Campo,
            ['TEXTO', 'VALOR', 'IZQUIERDA', 'DERECHA', 'ANCHO']))) then
          Result := Format(TextoEditorTicket(
            'El campo [%s] no existe en esta línea.'), [Campo]);
      end;
      Inicio := 0;
    end;
    if Result <> '' then
      Break;
  end;
  if (Result = '') and (Inicio > 0) then
    Result := TextoEditorTicket('Revisa los corchetes de los campos.');
end;

function CompilarDisenoTicketTexto(ATipo: TTipoTicketTexto;
  const ATexto: string; out ADiseno: TDisenoTicketTexto;
  out AError: string): Boolean;
var
  oLineas: TStringList;
  sBase, sLinea, sClave, sIgnorado: string;
  aSegmentos: array[TSeccionVentaTicket] of string;
  eSeccion, eActual: TSeccionVentaTicket;
  eEditable, eBloque: TBloqueEditableTicket;
  aEditables: array[TBloqueEditableTicket] of string;
  aUsados: set of TBloqueEditableTicket;
  aContenidoUsado: set of TCampoFormatoTicket;
  eCampo, eContenido: TCampoFormatoTicket;
  iAnclaContenido, iRegla: Integer;
  bEncontrado, bDatos: Boolean;
  rEjemplo: TArticuloFormatoTicket;
  rRegla, rExistente: TReglaContenidoTicket;

  procedure ValidarContenido(const AFormato, ANombre: string);
  var
    rEjemploLinea: TLineaFormatoTicket;
    sComandos: string;
  begin
    rEjemploLinea := Default(TLineaFormatoTicket);
    rEjemploLinea.Texto := 'Ejemplo';
    rEjemploLinea.Izquierda := 'Concepto';
    rEjemploLinea.Derecha := '10,00 €';
    rEjemploLinea.Ancho := N_CHAR_LIN;
    if CompilarContenidoTicket(AFormato, rEjemploLinea, sComandos) then
      ADiseno.TieneContenido := True
    else
      AError := Format(TextoEditorTicket('Revisa los comandos de %s.'),
        [ANombre]);
  end;

begin
  ADiseno := Default(TDisenoTicketTexto);
  AError := '';
  if Length(ATexto) > cMaximoDisenoTicket then
    AError := Format(TextoEditorTicket(
      'La plantilla puede tener hasta %d caracteres.'),
      [cMaximoDisenoTicket]);
  eEditable := beNinguno;
  aUsados := [];
  aContenidoUsado := [];
  eContenido := cfSinNombre;
  iAnclaContenido := 0;
  iRegla := -1;
  bDatos := False;
  eActual := svCabecera;
  oLineas := TStringList.Create;
  try
    oLineas.Text := ATexto;
    for sLinea in oLineas do
    begin
      sClave := UpperCase(Trim(sLinea));
      if not StartsText(';', sClave) and
         not StartsText(cInicioContenido, sClave) then
        AError := ErrorCamposTicket(sLinea, eEditable = beArticulo,
          (eContenido <> cfSinNombre) or (iRegla >= 0));
      if AError <> '' then
        Break;
      if iRegla >= 0 then
      begin
        if sClave = cFinContenido then
          iRegla := -1
        else
          ADiseno.ReglasContenido[iRegla].Formato :=
            ADiseno.ReglasContenido[iRegla].Formato + sLinea + sLineBreak;
      end
      else if eContenido <> cfSinNombre then
      begin
        if sClave = cFinContenido then
          eContenido := cfSinNombre
        else
          ADiseno.Contenido[eContenido] :=
            ADiseno.Contenido[eContenido] + sLinea + sLineBreak;
      end
      else if eEditable <> beNinguno then
      begin
        if sClave = 'FIN ' + cBloquesEditables[eEditable] then
          eEditable := beNinguno
        else
          aEditables[eEditable] :=
            aEditables[eEditable] + sLinea + sLineBreak;
      end
      else if StartsStr(cInicioContenido, sClave) then
      begin
        sClave := Trim(Copy(sClave, Length(cInicioContenido) + 1, MaxInt));
        if iAnclaContenido = 0 then
          iAnclaContenido := Length(aSegmentos[svCabecera]) + 1;
        if StartsStr(cSelectorConcepto, sClave) or
          StartsStr(cSelectorTexto, sClave) then
        begin
          rRegla := Default(TReglaContenidoTicket);
          rRegla.Concepto := StartsStr(cSelectorConcepto, sClave);
          rRegla.Rotulo := Trim(Copy(sClave, Pos(' ', sClave) + 1, MaxInt));
          for rExistente in ADiseno.ReglasContenido do
            if (rExistente.Concepto = rRegla.Concepto) and
               (rExistente.Rotulo = rRegla.Rotulo) then
              AError := Format(TextoEditorTicket(
                'El contenido %s solo puede aparecer una vez.'), [sClave]);
          ADiseno.ReglasContenido := ADiseno.ReglasContenido + [rRegla];
          iRegla := High(ADiseno.ReglasContenido);
        end
        else
        begin
          for eCampo := cfLineas to High(TCampoFormatoTicket) do
            if sClave = cCamposContenido[eCampo] then
            begin
              eContenido := eCampo;
              Break;
            end;
          if eContenido = cfSinNombre then
            AError := Format(TextoEditorTicket(
              'Campo de contenido desconocido: %s'), [sClave])
          else if eContenido in aContenidoUsado then
            AError := Format(TextoEditorTicket(
              'El contenido %s solo puede aparecer una vez.'), [sClave])
          else
            Include(aContenidoUsado, eContenido);
        end;
      end
      else
      begin
        bEncontrado := False;
        for eBloque := Succ(Low(TBloqueEditableTicket)) to
          High(TBloqueEditableTicket) do
          if sClave = cBloquesEditables[eBloque] then
          begin
            bEncontrado := True;
            if eBloque in aUsados then
              AError := Format(TextoEditorTicket(
                '%s solo puede aparecer una vez.'), [sClave])
            else
            begin
              Include(aUsados, eBloque);
              eEditable := eBloque;
            end;
            Break;
          end;
        if not bEncontrado then
          for eSeccion := Low(TSeccionVentaTicket) to svPie do
          if sClave = cBloquesVenta[eSeccion] then
          begin
            bEncontrado := True;
            if eSeccion <> eActual then
              AError := TextoEditorTicket(
                'Usa una vez y en orden todos los bloques de venta.')
            else
              eActual := Succ(eActual);
            ADiseno.Separado := True;
            Break;
          end;
        if not bEncontrado then
        begin
          bDatos := bDatos or (sClave = cPlantillaTicketTextoBase);
          aSegmentos[eActual] := aSegmentos[eActual] + sLinea + sLineBreak;
        end;
      end;
      if AError <> '' then
        Break;
    end;
  finally
    oLineas.Free;
  end;
  if (AError = '') and (eContenido <> cfSinNombre) then
    AError := Format(TextoEditorTicket('Falta FIN CONTENIDO para %s.'),
      [cCamposContenido[eContenido]]);
  if (AError = '') and (iRegla >= 0) then
    AError := TextoEditorTicket(
      'Falta FIN CONTENIDO para el rótulo seleccionado.');
  if (AError = '') and not ADiseno.Separado and not bDatos and
    (iAnclaContenido > 0) then
    Insert(cPlantillaTicketTextoBase + sLineBreak, aSegmentos[svCabecera],
      iAnclaContenido);
  if (AError = '') and (eEditable <> beNinguno) then
    AError := Format(TextoEditorTicket('Falta FIN %s.'),
      [cBloquesEditables[eEditable]]);
  if (AError = '') and (ADiseno.Separado or (bePie in aUsados)) and
    not (ATipo in [ttVenta, ttDevolucion, ttRegalo]) then
    AError := TextoEditorTicket(
      'Los bloques de venta se usan en venta, devolución y regalo.');
  if (AError = '') and (beCabeceraArticulos in aUsados) and
    not (ATipo in [ttVenta, ttDevolucion, ttRegalo, ttSolicitud, ttReposicion])
    then
    AError := TextoEditorTicket(
      'Este tipo de ticket no tiene una cabecera de artículos editable.');
  if (AError = '') and (beArticulo in aUsados) and
     not TieneDetalleArticuloTicket(ATipo) then
    AError := TextoEditorTicket(
      'Este tipo de ticket no tiene una plantilla de artículos.');
  if (AError = '') and ADiseno.Separado and (eActual <> svFin) then
    AError := TextoEditorTicket(
      'Incluye CABECERA, ARTICULOS, COBRO, VALES, IVA y PIE.');
  for eCampo := cfLineas to High(TCampoFormatoTicket) do
    if (AError = '') and (eCampo in aContenidoUsado) then
    begin
      sBase := Trim(ADiseno.Contenido[eCampo]);
      if sBase = LineaContenidoOriginal(eCampo) then
        ADiseno.Contenido[eCampo] := ''
      else
        ValidarContenido(sBase, cCamposContenido[eCampo]);
    end;
  for rRegla in ADiseno.ReglasContenido do
    if AError = '' then
      ValidarContenido(rRegla.Formato, rRegla.Rotulo);
  if (AError = '') and (beArticulo in aUsados) and
    not EsArticuloOriginal(ATipo, Trim(aEditables[beArticulo])) then
  begin
    ADiseno.Articulo := aEditables[beArticulo];
    if Trim(ADiseno.Articulo) = '' then
      AError := TextoEditorTicket(
        'Añade comandos entre ARTICULO y FIN ARTICULO.')
    else
    begin
      rEjemplo.Codigo := 'DEMO';
      rEjemplo.Descripcion := 'Artículo de prueba';
      rEjemplo.Cantidad := '2';
      rEjemplo.StockOrigen := '10';
      rEjemplo.StockDestino := '5';
      rEjemplo.FormatoReposicion.AnchoArticulo := 41;
      rEjemplo.FormatoReposicion.AnchoPedido := 7;
      rEjemplo.FormatoReposicion.AnchoStockOrigen := 6;
      rEjemplo.FormatoReposicion.Fuente := ftRasterB;
      if ATipo in [ttVenta, ttDevolucion] then
      begin
        rEjemplo.Importe := '20,00 €';
        rEjemplo.Neto := '18,00 €';
        rEjemplo.Precio := '10,00 €';
      end;
      CompilarArticulo(ADiseno.Articulo, rEjemplo, sIgnorado, AError);
    end;
  end;
  if (AError = '') and (beCabeceraArticulos in aUsados) then
  begin
    ADiseno.CodigoCabeceraArticulos := aEditables[beCabeceraArticulos];
    CompilarPlantillaTicketTexto(cPlantillaTicketTextoBase + sLineBreak +
      aEditables[beCabeceraArticulos], sIgnorado,
      ADiseno.CabeceraArticulos, AError);
  end;
  if (AError = '') and (bePie in aUsados) then
  begin
    ADiseno.CodigoPieVenta := aEditables[bePie];
    CompilarPlantillaTicketTexto(cPlantillaTicketTextoBase + sLineBreak +
      aEditables[bePie], sIgnorado, ADiseno.PieVenta, AError);
  end;
  if AError = '' then
  begin
    if ADiseno.Separado then
    begin
      for eSeccion := Low(TSeccionVentaTicket) to High(TSeccionVentaTicket) do
      begin
        sBase := cPlantillaTicketTextoBase + sLineBreak +
          aSegmentos[eSeccion];
        if not CompilarPlantillaTicketTexto(sBase, sIgnorado,
          ADiseno.Secciones[eSeccion], AError) then
          Break;
      end;
    end
    else
      CompilarPlantillaTicketTexto(aSegmentos[svCabecera],
        ADiseno.Cabecera, ADiseno.Pie, AError);
  end;
  Result := AError = '';
  if not Result then
    ADiseno := Default(TDisenoTicketTexto);
end;

procedure AgregarEdicion(AEdiciones: TList<TEdicionTicketTexto>;
  AInicio, AFin: Integer; const AComandos: string;
  APermitirVacio: Boolean = False);
var
  rEdicion: TEdicionTicketTexto;
begin
  if (AComandos <> '') or APermitirVacio then
  begin
    rEdicion.Inicio := AInicio;
    rEdicion.Fin := AFin;
    rEdicion.Orden := AEdiciones.Count;
    rEdicion.Comandos := AComandos;
    AEdiciones.Add(rEdicion);
  end;
end;

function CapturarDatosDisenoTicketTexto(
  ATicket: TTicketTermico): TDatosDisenoTicketTexto;
begin
  Result.Marcas := ATicket.MarcasTexto;
  Result.Articulos := ATicket.ArticulosFormato;
  Result.Lineas := ATicket.LineasFormato;
  Result.Secciones := ATicket.SeccionesVenta;
  Result.FinCabeceraArticulos := ATicket.FinCabeceraArticulos;
  Result.FinPieTexto := ATicket.FinPieTexto;
end;

procedure AgregarDiseno(const ADatos: TDatosDisenoTicketTexto;
  const ADiseno: TDisenoTicketTexto;
  AEdiciones: TList<TEdicionTicketTexto>);
var
  eSeccion: TSeccionVentaTicket;
  aPosiciones: TPosicionesVentaTicket;
  rArticulo: TArticuloFormatoTicket;
  sComandos, sError: string;
begin
  aPosiciones := ADatos.Secciones;
  if ADiseno.Separado and (aPosiciones[svFin] > 0) then
    for eSeccion := Low(TSeccionVentaTicket) to High(TSeccionVentaTicket) do
      AgregarEdicion(AEdiciones, aPosiciones[eSeccion],
        aPosiciones[eSeccion], ADiseno.Secciones[eSeccion]);
  if ADatos.FinCabeceraArticulos > aPosiciones[svArticulos] then
    AgregarEdicion(AEdiciones, aPosiciones[svArticulos],
      ADatos.FinCabeceraArticulos, ADiseno.CabeceraArticulos);
  if ADatos.FinPieTexto > aPosiciones[svPie] then
    AgregarEdicion(AEdiciones, aPosiciones[svPie],
      ADatos.FinPieTexto, ADiseno.PieVenta);
  if ADiseno.Articulo <> '' then
    for rArticulo in ADatos.Articulos do
      if CompilarArticulo(ADiseno.Articulo, rArticulo, sComandos, sError) then
        AgregarEdicion(AEdiciones, rArticulo.Inicio, rArticulo.Fin, sComandos);
end;

function FormatoContenidoLinea(const ADiseno: TDisenoTicketTexto;
  const ALinea: TLineaFormatoTicket; out ABloque: string): string;
var
  rRegla: TReglaContenidoTicket;
begin
  Result := ADiseno.Contenido[ALinea.Campo];
  ABloque := cInicioContenido + cCamposContenido[ALinea.Campo];
  for rRegla in ADiseno.ReglasContenido do
    if (rRegla.Concepto and (ALinea.Ancho > 0) and
        SameText(Trim(ALinea.Izquierda), rRegla.Rotulo)) or
       (not rRegla.Concepto and (ALinea.Ancho = 0) and
        SameText(Trim(ALinea.Texto), rRegla.Rotulo)) then
    begin
      if rRegla.Concepto then
        ABloque := cInicioContenido + cSelectorConcepto +
          Trim(ALinea.Izquierda)
      else
        ABloque := cInicioContenido + cSelectorTexto + Trim(ALinea.Texto);
      Result := rRegla.Formato;
      Break;
    end;
  if (Result = '') and (ALinea.Campo in cCamposDesgloseIva) then
    Result := ADiseno.Contenido[cfIva];
  if Result = '' then
    if ALinea.Ancho > 0 then
      Result := ADiseno.Contenido[cfColumnas]
    else
      Result := ADiseno.Contenido[cfLineas];
end;

procedure AgregarContenido(const ADatos: TDatosDisenoTicketTexto;
  const ADiseno: TDisenoTicketTexto; const AMarca: TMarcaTicketTexto;
  AEdiciones: TList<TEdicionTicketTexto>);
var
  rLinea: TLineaFormatoTicket;
  sFormato, sComandos, sBloque: string;
begin
  if ADiseno.TieneContenido then
    for rLinea in ADatos.Lineas do
      if (rLinea.InicioModulo = AMarca.Posicion) and
         (rLinea.Tipo = AMarca.Tipo) and
         (rLinea.PaginaPromocion = AMarca.PaginaPromocion) then
      begin
        sFormato := FormatoContenidoLinea(ADiseno, rLinea, sBloque);
        if (sFormato <> '') and
          CompilarContenidoTicket(sFormato, rLinea, sComandos) then
          AgregarEdicion(AEdiciones, rLinea.Inicio, rLinea.Fin,
            sComandos, True);
      end;
end;

function CampoVisibleCodigoTicket(const ABloque: string): string;
begin
  Result := '';
  if MatchText(ABloque, ['CONTENIDO DOCUMENTO', 'CONTENIDO EMPRESA',
    'CONTENIDO DIRECCION', 'CONTENIDO LOCALIDAD', 'CONTENIDO NIF',
    'CONTENIDO TELEFONO', 'CONTENIDO CLIENTE', 'CONTENIDO PIE_EMPRESA_1',
    'CONTENIDO PIE_EMPRESA_2', 'CONTENIDO PIE_EMPRESA_3',
    'CONTENIDO PIE_EMPRESA_4', 'CONTENIDO TEXTO_LEGAL_EMPRESA']) then
    Result := '[' + Copy(ABloque, Length(cInicioContenido) + 1, MaxInt) + ']';
end;

function TraducirCamposCodigoTicket(const ABloque, ACodigo: string;
  AHaciaEditor: Boolean): string;
var
  sCampo: string;

  procedure Traducir(const AInterno, AVisible: string);
  begin
    if AHaciaEditor then
      Result := StringReplace(Result, AInterno, AVisible,
        [rfReplaceAll, rfIgnoreCase])
    else
      Result := StringReplace(Result, AVisible, AInterno,
        [rfReplaceAll, rfIgnoreCase]);
  end;

begin
  Result := ACodigo;
  sCampo := CampoVisibleCodigoTicket(ABloque);
  if sCampo <> '' then
    Traducir('[TEXTO]', sCampo)
  else if SameText(ABloque, 'CONTENIDO EMPLEADO') then
    Traducir('[VALOR]', '[EMPLEADO]')
  else if SameText(ABloque, 'CONTENIDO PROVEEDOR_REPOSICION') then
    Traducir('[VALOR]', '[PROVEEDOR]')
  else if SameText(ABloque, 'CONTENIDO STOCK_ORIGEN_SOLICITUD') then
    Traducir('[DERECHA]', '[STOCK_ORIGEN]')
  else if SameText(ABloque, 'CONTENIDO STOCK_DESTINO_SOLICITUD') then
    Traducir('[DERECHA]', '[STOCK_DESTINO]')
  else if SameText(ABloque, 'CONTENIDO TOTAL') then
    Traducir('[DERECHA]', '[TOTAL]')
  else if SameText(ABloque, 'CONTENIDO TOTAL_BRUTO') then
    Traducir('[DERECHA]', '[TOTAL_BRUTO]')
  else if SameText(ABloque, 'CONTENIDO DESCUENTO') then
    Traducir('[DERECHA]', '[DESCUENTO]')
  else if SameText(ABloque, 'CONTENIDO PAGO') then
  begin
    Traducir('[IZQUIERDA]', '[FORMA_PAGO]');
    Traducir('[DERECHA]', '[IMPORTE_PAGO]');
  end
  else if SameText(ABloque, 'CONTENIDO IVA') then
  begin
    Traducir('[IZQUIERDA]', '[CONCEPTO_IVA]');
    Traducir('[DERECHA]', '[IMPORTE_IVA]');
  end
  else if SameText(ABloque, 'CONTENIDO BASE_IMPONIBLE') then
  begin
    Traducir('[IZQUIERDA]', '[CONCEPTO_BASE_IVA]');
    Traducir('[DERECHA]', '[BASE_IMPONIBLE]');
  end
  else if SameText(ABloque, 'CONTENIDO CUOTA_IVA') then
  begin
    Traducir('[IZQUIERDA]', '[CONCEPTO_IVA]');
    Traducir('[DERECHA]', '[CUOTA_IVA]');
    Traducir('[VALOR]', '[TIPO_IVA]');
  end
  else if SameText(ABloque, 'CONTENIDO RECARGO_EQUIVALENCIA') then
  begin
    Traducir('[IZQUIERDA]', '[CONCEPTO_RECARGO]');
    Traducir('[DERECHA]', '[RECARGO_EQUIVALENCIA]');
    Traducir('[VALOR]', '[TIPO_RECARGO]');
  end
  else if SameText(ABloque, 'CONTENIDO FECHA_CAJA') then
  begin
    Traducir('[IZQUIERDA]', '[FECHA]');
    Traducir('[DERECHA]', '[CAJA]');
  end
  else if SameText(ABloque, 'CONTENIDO OPERACION') then
    Traducir('[DERECHA]', '[NUMERO_OPERACION]')
  else if SameText(ABloque, 'CONTENIDO CAMBIO') then
    Traducir('[DERECHA]', '[CAMBIO]');
end;

function CodigoCabeceraArticulosActual(const ADatos: TDatosDisenoTicketTexto;
  const ADiseno: TDisenoTicketTexto): string;
var
  rLinea: TLineaFormatoTicket;
  sFormato, sBloque: string;
  eFuente: TFuenteTermica;
  bNegrita: Boolean;
begin
  Result := ADiseno.CodigoCabeceraArticulos;
  eFuente := ftRasterA;
  bNegrita := False;
  if ADiseno.CabeceraArticulos = '' then
    for rLinea in ADatos.Lineas do
      if (rLinea.Inicio >= ADatos.Secciones[svArticulos]) and
        (rLinea.Fin <= ADatos.FinCabeceraArticulos) then
      begin
        if eFuente <> rLinea.Estilo.Fuente then
        begin
          eFuente := rLinea.Estilo.Fuente;
          Result := Result + 'FUENTE ' + Chr(Ord('A') + Ord(eFuente)) +
            sLineBreak;
        end;
        if bNegrita <> rLinea.Estilo.Negrita then
        begin
          bNegrita := rLinea.Estilo.Negrita;
          if bNegrita then
            Result := Result + 'NEGRITA ON' + sLineBreak
          else
            Result := Result + 'NEGRITA OFF' + sLineBreak;
        end;
        sFormato := FormatoContenidoLinea(ADiseno, rLinea, sBloque);
        if sFormato = '' then
          if (Length(rLinea.Texto) = N_CHAR_LIN) and
            (rLinea.Texto = StringOfChar(rLinea.Texto[1], N_CHAR_LIN)) then
            sFormato := 'SEPARADOR ' + rLinea.Texto[1]
          else
            sFormato := 'LINEA ' + rLinea.Texto
        else
          sFormato := SustituirCamposLinea(sFormato, rLinea);
        if not SameText(Trim(sFormato), 'OMITIR') then
          Result := Result + TrimRight(sFormato) + sLineBreak;
      end;
end;

function GenerarCodigoTicketTexto(ATipo: TTipoTicketTexto;
  const APagina: string; const ADatos: TDatosDisenoTicketTexto;
  const APlantilla: string; out ALineas: TLineasCodigoTicket): string;
const
  cSecciones: array[TSeccionVentaTicket] of string = (
    'Cabecera', 'Artículos', 'Cobro', 'Vales', 'Impuestos', 'Pie', '');
var
  oCodigo, oPlantilla: TStringList;
  oReferencias: TList<TLineaCodigoTicket>;
  oIncluidos: TDictionary<string, Integer>;
  rDiseno: TDisenoTicketTexto;
  rLinea: TLineaFormatoTicket;
  rArticulo: TArticuloFormatoTicket;
  sBloque, sFormato, sError, sMuestra, sIzquierda, sCierreAnterior: string;
  bArticuloEscrito: Boolean;
  iArticulo, iLinea: Integer;
  eSeccion, eMostrada: TSeccionVentaTicket;

  procedure Agregar(const ABloque, ACierre, AComandos, AMuestra: string;
    ALineaPlantilla: Integer = -1);
  var
    rReferencia: TLineaCodigoTicket;
    sComando, sComentario, sClave: string;
    iPrimeraReferencia: Integer;
  begin
    sClave := UpperCase(ABloque);
    if not oIncluidos.TryGetValue(sClave, iPrimeraReferencia) then
    begin
      iPrimeraReferencia := oReferencias.Count + 1;
      if SameText(ABloque, 'CONTENIDO TOTAL') then
        oCodigo.Add('; ' + TextoEditorTicket(
          'Total de la operación · una sola vez'));
      if SameText(ABloque, 'CONTENIDO TOTAL_BRUTO') then
        oCodigo.Add('; ' + TextoEditorTicket(
          'Bruto y descuento · solo si se aplicó un descuento'));
      if SameText(ABloque, 'CONTENIDO SEPARADOR_PROVEEDOR') then
      begin
        oCodigo.Add('; ' + TextoEditorTicket('Separador entre proveedores'));
        iPrimeraReferencia := 0;
      end;
      if SameText(ABloque, 'CONTENIDO PROVEEDOR_REPOSICION') then
      begin
        oCodigo.Add('; ' + TextoEditorTicket('Una cabecera por proveedor'));
        iPrimeraReferencia := 0;
      end;
      if SameText(ABloque, 'CONTENIDO PAGO') then
      begin
        oCodigo.Add('; ' + TextoEditorTicket(
          'Se repite por cada línea de pago'));
        iPrimeraReferencia := 0;
      end;
      oIncluidos.Add(sClave, iPrimeraReferencia);
      sComentario := StringReplace(AMuestra, #13, ' ', [rfReplaceAll]);
      sComentario := StringReplace(sComentario, #10, ' ', [rfReplaceAll]);
      for sComando in Trim(AComandos).Split([#10]) do
        if (Trim(sComando) <> '') and not StartsText(';', Trim(sComando)) then
        begin
          rReferencia.Bloque := ABloque;
          rReferencia.Cierre := ACierre;
          rReferencia.Comando := Trim(sComando);
          rReferencia.LineaPlantilla := ALineaPlantilla;
          oReferencias.Add(rReferencia);
          oCodigo.Add(rReferencia.Comando + '  ; @' +
            IntToStr(oReferencias.Count));
        end;
      if sComentario <> '' then
        oCodigo.Add(';    ' + sComentario);
    end
    else if iPrimeraReferencia > 0 then
    begin
      oCodigo.Add('; ' + Format(TextoEditorTicket(
        'La regla @%d se aplica a todas sus filas.'), [iPrimeraReferencia]));
      oIncluidos[sClave] := 0;
    end;
  end;

  procedure AgregarImporteOpcional(ACampo: TCampoFormatoTicket;
    const ARotulo: string);
  var
    rOpcional: TLineaFormatoTicket;
    sRegla, sComandos: string;
  begin
    rOpcional := Default(TLineaFormatoTicket);
    rOpcional.Campo := ACampo;
    rOpcional.Ancho := N_CHAR_LIN;
    rOpcional.Izquierda := ARotulo;
    sComandos := FormatoContenidoLinea(rDiseno, rOpcional, sRegla);
    if not oIncluidos.ContainsKey(UpperCase(sRegla)) then
    begin
      if sComandos = '' then
        sComandos := 'COLUMNAS ' + ARotulo + ' | [DERECHA] | [ANCHO]';
      Agregar(sRegla, cFinContenido,
        TraducirCamposCodigoTicket(sRegla, sComandos, True), '');
    end;
  end;

begin
  CompilarDisenoTicketTexto(ATipo, APlantilla, rDiseno, sError);
  oCodigo := TStringList.Create;
  oPlantilla := TStringList.Create;
  oReferencias := TList<TLineaCodigoTicket>.Create;
  oIncluidos := TDictionary<string, Integer>.Create;
  try
    oCodigo.Add('; ' + TextoEditorTicket(NombreTicketTexto(ATipo)));
    bArticuloEscrito := False;
    iArticulo := 0;
    eSeccion := svCabecera;
    eMostrada := svFin;
    for rLinea in ADatos.Lineas do
      if (rLinea.Tipo = ATipo) and
        ((APagina = '') or (rLinea.PaginaPromocion = APagina)) then
      begin
        if ADatos.Secciones[svFin] > 0 then
        begin
          while (eSeccion < svPie) and
            (rLinea.Inicio >= ADatos.Secciones[Succ(eSeccion)]) do
            Inc(eSeccion);
          if eSeccion <> eMostrada then
          begin
            oCodigo.Add('');
            oCodigo.Add('; ' + TextoEditorTicket(cSecciones[eSeccion]));
            if eSeccion = svImpuestos then
              oCodigo.Add('; ' + TextoEditorTicket(
                'Se aplica a cada tramo presente en el ticket.'));
            eMostrada := eSeccion;
          end;
        end;
        while (iArticulo < Length(ADatos.Articulos)) and
          (ADatos.Articulos[iArticulo].Fin <= rLinea.Inicio) do
          Inc(iArticulo);
        rArticulo := Default(TArticuloFormatoTicket);
        if iArticulo < Length(ADatos.Articulos) then
          rArticulo := ADatos.Articulos[iArticulo];
        if (ATipo in [ttVenta, ttDevolucion, ttRegalo, ttSolicitud,
           ttReposicion]) and
           (ADatos.FinCabeceraArticulos > ADatos.Secciones[svArticulos]) and
           (rLinea.Inicio >= ADatos.Secciones[svArticulos]) and
           (rLinea.Fin <= ADatos.FinCabeceraArticulos) then
        begin
          if not oIncluidos.ContainsKey('CABECERA ARTICULOS') then
          begin
            oCodigo.Add('; ' + TextoEditorTicket(
              'Cabecera de artículos · una sola vez'));
            Agregar('CABECERA ARTICULOS', 'FIN CABECERA ARTICULOS',
              CodigoCabeceraArticulosActual(ADatos, rDiseno), '');
          end;
        end
        else if (rDiseno.PieVenta <> '') and
           (rLinea.Inicio >= ADatos.Secciones[svPie]) and
           (rLinea.Fin <= ADatos.FinPieTexto) then
          Agregar('PIE', 'FIN PIE', rDiseno.CodigoPieVenta, '')
        else if TieneDetalleArticuloTicket(ATipo) and
           (rLinea.Inicio >= rArticulo.Inicio) and
           (rLinea.Fin <= rArticulo.Fin) then
        begin
          if not bArticuloEscrito then
          begin
            oCodigo.Add('');
            oCodigo.Add('; ' + TextoEditorTicket(
              'Se repite por cada línea de artículo'));
            sFormato := rDiseno.Articulo;
            if sFormato = '' then
            begin
              sFormato := LineasArticuloOriginal(ATipo);
              if SameText(Trim(rLinea.Texto),
                Trim(Copy(rArticulo.Descripcion, 1, N_CHAR_LIN))) and
                (ATipo in [ttVenta, ttDevolucion, ttRegalo]) then
                sFormato := 'LINEA [DESCRIPCION_CORTA]' + sLineBreak +
                  Copy(sFormato, 1, Pos(sLineBreak, sFormato) - 1);
            end;
            if (ATipo in [ttVenta, ttDevolucion]) and
              not ContainsText(sFormato, '[PRECIO]') then
            begin
              oCodigo.Add('; ' + TextoEditorTicket(
                'Quita el ; para imprimir el precio unitario.'));
              oCodigo.Add('; ' + TextoEditorTicket(
                'LINEA Precio unitario: [PRECIO]'));
            end;
            Agregar('ARTICULO', 'FIN ARTICULO', sFormato, '');
            oCodigo.Add('');
            bArticuloEscrito := True;
          end;
        end
        else
        begin
          if (rLinea.Campo = cfProveedorReposicion) and
            not oIncluidos.ContainsKey('CONTENIDO SEPARADOR_PROVEEDOR') then
          begin
            sFormato := rDiseno.Contenido[cfSeparadorProveedor];
            if sFormato = '' then
              sFormato := 'SEPARADOR -';
            Agregar('CONTENIDO SEPARADOR_PROVEEDOR', cFinContenido,
              sFormato, '');
          end;
          if (rLinea.Campo = cfTotal) and (ATipo in [ttVenta, ttDevolucion])
            then
          begin
            AgregarImporteOpcional(cfTotalBruto, STicketBrutoVenta);
            AgregarImporteOpcional(cfDescuento, STicketDescuento);
          end;
          sFormato := FormatoContenidoLinea(rDiseno, rLinea, sBloque);
          sMuestra := '';
          if sBloque = cInicioContenido then
            if (rLinea.Ancho > 0) and (Trim(rLinea.Izquierda) <> '') then
              sBloque := cInicioContenido + cSelectorConcepto +
                Trim(rLinea.Izquierda)
            else
              sBloque := cInicioContenido + cSelectorTexto +
                Trim(rLinea.Texto);
          if (Trim(rLinea.Texto) <> '') and (Pos(#10, sBloque) = 0) and
             (Pos(#13, sBloque) = 0) then
          begin
            if sFormato = '' then
              if rLinea.Ancho > 0 then
              begin
                sIzquierda := '[IZQUIERDA]';
                if (rLinea.Campo in [cfTotal, cfOperacion, cfCambio,
                  cfTotalBruto, cfDescuento, cfStockOrigenSolicitud,
                  cfStockDestinoSolicitud]) and
                  (Pos('|', rLinea.Izquierda) = 0) then
                  sIzquierda := Trim(rLinea.Izquierda);
                sFormato := 'COLUMNAS ' + sIzquierda +
                  ' | [DERECHA] | [ANCHO]';
              end
              else if rLinea.Campo = cfDespedida then
                sFormato := 'LINEA ' + rLinea.Texto
              else if rLinea.Campo = cfEmpleado then
                sFormato := 'LINEA ' + Format(STicketLeAtendio, ['[VALOR]'])
              else if rLinea.Campo = cfProveedorReposicion then
                sFormato := 'LINEA ' + STicketProveedor + ' [VALOR]'
              else if (Length(rLinea.Texto) >= 3) and
                (rLinea.Texto = StringOfChar(rLinea.Texto[1],
                  Length(rLinea.Texto))) then
                sFormato := 'SEPARADOR ' + rLinea.Texto[1]
              else
                sFormato := cContenidoLinea;
            sFormato := TraducirCamposCodigoTicket(sBloque, sFormato, True);
            if (Pos('[', sFormato) > 0) and
               (rLinea.Campo in [cfSinNombre, cfTotal, cfPago, cfIva] +
                cCamposDesgloseIva) then
              sMuestra := Trim(rLinea.Texto);
            Agregar(sBloque, cFinContenido, sFormato, sMuestra);
          end;
        end;
      end;
    oPlantilla.Text := APlantilla;
    sCierreAnterior := '';
    bArticuloEscrito := False;
    for iLinea := 0 to oPlantilla.Count - 1 do
    begin
      sFormato := Trim(oPlantilla[iLinea]);
      if sCierreAnterior <> '' then
      begin
        if SameText(sFormato, sCierreAnterior) then
          sCierreAnterior := '';
      end
      else if StartsText(cInicioContenido, sFormato) then
        sCierreAnterior := cFinContenido
      else if MatchText(sFormato, ['ARTICULO', 'CABECERA ARTICULOS', 'PIE'])
        then
        sCierreAnterior := 'FIN ' + sFormato
      else if (sFormato <> '') and not StartsText(';', sFormato) and
        not StartsText('BLOQUE ', sFormato) then
      begin
        if not bArticuloEscrito then
        begin
          oCodigo.Add('');
          oCodigo.Add('; ' + TextoEditorTicket('Comandos añadidos al formato'));
          bArticuloEscrito := True;
        end;
        Agregar(IntToStr(iLinea), '', sFormato, '', iLinea);
      end;
    end;
    ALineas := oReferencias.ToArray;
    Result := TrimRight(oCodigo.Text);
  finally
    oIncluidos.Free;
    oReferencias.Free;
    oPlantilla.Free;
    oCodigo.Free;
  end;
end;

function AplicarCodigoTicketTexto(const ACodigo, APlantilla: string;
  const ALineas: TLineasCodigoTicket; out AResultado, AError: string): Boolean;
var
  oPlantilla: TStringList;
  aEditadas: TArray<string>;
  aLeidas: TArray<Boolean>;
  sLinea, sComando, sBloque, sCierre: string;
  sNuevo, sAnterior, sPendiente: string;
  i, j, k, iReferencia, iUltima: Integer;

  procedure SustituirBloque;
  var
    iInicio, iFin, iLinea: Integer;
  begin
    iInicio := oPlantilla.Count;
    iFin := iInicio;
    for iLinea := 0 to oPlantilla.Count - 1 do
      if SameText(Trim(oPlantilla[iLinea]), sBloque) then
      begin
        iInicio := iLinea;
        iFin := iInicio + 1;
        while (iFin < oPlantilla.Count) and
          not SameText(Trim(oPlantilla[iFin]), sCierre) do
          Inc(iFin);
        if iFin < oPlantilla.Count then
          Inc(iFin);
        Break;
      end;
    for iLinea := iFin - 1 downto iInicio do
      oPlantilla.Delete(iLinea);
    if Trim(sNuevo) = '' then
      sNuevo := 'OMITIR' + sLineBreak;
    oPlantilla.Insert(iInicio, sBloque + sLineBreak + sNuevo + sCierre);
  end;

begin
  AResultado := APlantilla;
  AError := '';
  SetLength(aEditadas, Length(ALineas));
  SetLength(aLeidas, Length(ALineas));
  i := 0;
  iUltima := -1;
  sPendiente := '';
  for sLinea in ACodigo.Split([#10]) do
  begin
    Inc(i);
    sComando := Trim(sLinea);
    if (sComando <> '') and not StartsText(';', sComando) then
    begin
      j := Pos('; @', sComando);
      if j = 0 then
        sPendiente := sPendiente + sComando + sLineBreak
      else if not TryStrToInt(Copy(sComando, j + 3, MaxInt), iReferencia) or
        (iReferencia < 1) or (iReferencia > Length(ALineas)) then
        AError := Format(TextoEditorTicket(
          'Línea %d. Conserva su referencia ; @n.'), [i])
      else if aLeidas[iReferencia - 1] then
        AError := Format(TextoEditorTicket(
          'Línea %d. La referencia @%d está repetida.'), [i, iReferencia])
      else
      begin
        iUltima := iReferencia - 1;
        aLeidas[iUltima] := True;
        aEditadas[iUltima] := sPendiente +
          Trim(Copy(sComando, 1, j - 1));
        sPendiente := '';
      end;
      if AError <> '' then
        Break;
    end;
  end;
  if (AError = '') and (sPendiente <> '') then
    if iUltima >= 0 then
      aEditadas[iUltima] := aEditadas[iUltima] + sLineBreak +
        TrimRight(sPendiente)
    else
      AError := TextoEditorTicket(
        'Añade los comandos junto a una línea del ticket.');
  Result := AError = '';
  if Result then
  begin
    oPlantilla := TStringList.Create;
    try
      oPlantilla.Text := APlantilla;
      for i := 0 to High(ALineas) do
        if (ALineas[i].LineaPlantilla >= 0) and
          (aEditadas[i] <> ALineas[i].Comando) then
          oPlantilla[ALineas[i].LineaPlantilla] := aEditadas[i];
      i := 0;
      while i < Length(ALineas) do
      begin
        sBloque := ALineas[i].Bloque;
        sCierre := ALineas[i].Cierre;
        sNuevo := '';
        sAnterior := '';
        k := i;
        while (k < Length(ALineas)) and (ALineas[k].Bloque = sBloque) do
        begin
          if aEditadas[k] <> '' then
            sNuevo := sNuevo + aEditadas[k] + sLineBreak;
          sAnterior := sAnterior + ALineas[k].Comando + sLineBreak;
          Inc(k);
        end;
        if (ALineas[i].LineaPlantilla < 0) and (sNuevo <> sAnterior) then
        begin
          sNuevo := TraducirCamposCodigoTicket(sBloque, sNuevo, False);
          SustituirBloque;
        end;
        i := k;
      end;
      AResultado := TrimRight(oPlantilla.Text);
    finally
      oPlantilla.Free;
    end;
  end;
end;

function ComponerEdiciones(const AComandos: string;
  AEdiciones: TList<TEdicionTicketTexto>): string;
var
  oSalida: TStringBuilder;
  rEdicion: TEdicionTicketTexto;
  iOrigen: Integer;
begin
  Result := AComandos;
  if AEdiciones.Count > 0 then
  begin
    AEdiciones.Sort(TComparer<TEdicionTicketTexto>.Construct(
      function(const A, B: TEdicionTicketTexto): Integer
      begin
        Result := A.Inicio - B.Inicio;
        if Result = 0 then
          Result := Ord(A.Inicio <> A.Fin) - Ord(B.Inicio <> B.Fin);
        if Result = 0 then
          Result := A.Orden - B.Orden;
      end));
    oSalida := TStringBuilder.Create;
    try
      iOrigen := 0;
      for rEdicion in AEdiciones do
        if rEdicion.Inicio >= iOrigen then
        begin
          oSalida.Append(Copy(AComandos, iOrigen + 1,
            rEdicion.Inicio - iOrigen));
          oSalida.Append(rEdicion.Comandos);
          iOrigen := rEdicion.Fin;
        end;
      oSalida.Append(Copy(AComandos, iOrigen + 1, MaxInt));
      Result := oSalida.ToString;
    finally
      oSalida.Free;
    end;
  end;
end;

function RenderizarDisenoTicketTexto(ATicket: TTicketTermico;
  const AComandos: string; const ADiseno: TDisenoTicketTexto;
  ATipo: TTipoTicketTexto; const APaginaPromocion: string): string;
begin
  Result := RenderizarDisenoTicketTexto(CapturarDatosDisenoTicketTexto(ATicket),
    AComandos, ADiseno, ATipo, APaginaPromocion);
end;

function RenderizarDisenoTicketTexto(const ADatos: TDatosDisenoTicketTexto;
  const AComandos: string; const ADiseno: TDisenoTicketTexto;
  ATipo: TTipoTicketTexto; const APaginaPromocion: string): string;
var
  oEdiciones: TList<TEdicionTicketTexto>;
  rMarca: TMarcaTicketTexto;
begin
  oEdiciones := TList<TEdicionTicketTexto>.Create;
  try
    for rMarca in ADatos.Marcas do
      if ((ATipo = ttSinPlantilla) or (rMarca.Tipo = ATipo)) and
         ((APaginaPromocion = '') or (rMarca.PaginaPromocion = APaginaPromocion)) then
      begin
        if rMarca.EsCabecera then
          AgregarEdicion(oEdiciones, rMarca.Posicion, rMarca.Posicion,
            ADiseno.Cabecera)
        else
          AgregarEdicion(oEdiciones, rMarca.Posicion, rMarca.Posicion,
            ADiseno.Pie);
      end;
    AgregarDiseno(ADatos, ADiseno, oEdiciones);
    if ADiseno.TieneContenido then
      for rMarca in ADatos.Marcas do
        if rMarca.EsCabecera and
          ((ATipo = ttSinPlantilla) or (rMarca.Tipo = ATipo)) and
          ((APaginaPromocion = '') or
           (rMarca.PaginaPromocion = APaginaPromocion)) then
          AgregarContenido(ADatos, ADiseno, rMarca, oEdiciones);
    Result := ComponerEdiciones(AComandos, oEdiciones);
  finally
    oEdiciones.Free;
  end;
end;

function CargarPlantillaTicketTexto(const ALectura: ILectorPerfilesUsuario;
  ATipo: TTipoTicketTexto; const AUsuario, AGrupo,
  APerfilPlantilla, APaginaPromocion: string): string;
var
  oPerfil: TProfileDicc;
  rValor: TDictValue;
  bEncontrada: Boolean;
begin
  Result := PlantillaTicketTextoOriginal(ATipo);
  oPerfil := nil;
  try
    bEncontrada := ALectura.CargarPerfilFormulario(APerfilPlantilla,
      AUsuario, AGrupo, oPerfil) and Assigned(oPerfil) and
      (oPerfil.TryGetValue(ClaveTicketTexto(ATipo, APaginaPromocion), rValor)
       or oPerfil.TryGetValue(ClaveTicketTexto(ATipo), rValor));
    if bEncontrada then
      Result := rValor.sValueText;
  finally
    oPerfil.Free;
  end;
  if not bEncontrada and StartsText('EdicionTicket/', APerfilPlantilla) then
  begin
    oPerfil := nil;
    try
      if ALectura.CargarPerfilFormulario(cPerfilPlantillasTicketTexto,
        oPerfil) and Assigned(oPerfil) and
        oPerfil.TryGetValue(ClaveTicketTexto(ATipo), rValor) then
        Result := rValor.sValueText;
    finally
      oPerfil.Free;
    end;
  end;
end;

function AplicarPlantillasTicketTexto(ATicket: TTicketTermico;
  const AComandos: string; const ALectura: ILectorPerfilesUsuario;
  const AGrupo: string): string;
type
  TFragmentos = record
    Consultado: Boolean;
    Diseno: TDisenoTicketTexto;
  end;
  TFragmentosTicket = array[TTipoTicketTexto] of TFragmentos;
var
  oPerfil, oPerfilGrupo: TProfileDicc;
  oEdiciones: TList<TEdicionTicketTexto>;
  rDatos: TDatosDisenoTicketTexto;
  rMarca: TMarcaTicketTexto;
  rValor: TDictValue;
  aFragmentos: TFragmentosTicket;
  rDiseno: TDisenoTicketTexto;
  sError, sFragmento: string;
begin
  Result := AComandos;
  if Assigned(ATicket) and Assigned(ALectura) then
  begin
    rDatos := CapturarDatosDisenoTicketTexto(ATicket);
    if Length(rDatos.Marcas) > 0 then
    begin
      oPerfil := nil;
      oPerfilGrupo := nil;
      oEdiciones := TList<TEdicionTicketTexto>.Create;
      try
        ALectura.CargarPerfilFormulario(PerfilGrupoTicket(AGrupo), '', '',
          oPerfilGrupo);
        ALectura.CargarPerfilFormulario(cPerfilPlantillasTicketTexto, oPerfil);
        if Assigned(oPerfil) or Assigned(oPerfilGrupo) then
        begin
          aFragmentos := Default(TFragmentosTicket);
          for rMarca in rDatos.Marcas do
          begin
            if not aFragmentos[rMarca.Tipo].Consultado then
            begin
              aFragmentos[rMarca.Tipo].Consultado := True;
              if (Assigned(oPerfilGrupo) and
                   oPerfilGrupo.TryGetValue(ClaveTicketTexto(rMarca.Tipo),
                     rValor)) or (Assigned(oPerfil) and
                   oPerfil.TryGetValue(ClaveTicketTexto(rMarca.Tipo),
                     rValor)) then
                CompilarDisenoTicketTexto(rMarca.Tipo, rValor.sValueText,
                  aFragmentos[rMarca.Tipo].Diseno, sError);
              if TieneDetalleArticuloTicket(rMarca.Tipo) then
                AgregarDiseno(rDatos, aFragmentos[rMarca.Tipo].Diseno,
                  oEdiciones);
            end;
            rDiseno := aFragmentos[rMarca.Tipo].Diseno;
            if (rMarca.PaginaPromocion <> '') and Assigned(oPerfilGrupo) and
               oPerfilGrupo.TryGetValue(ClaveTicketTexto(rMarca.Tipo,
                 rMarca.PaginaPromocion), rValor) then
              if not CompilarDisenoTicketTexto(rMarca.Tipo, rValor.sValueText,
                rDiseno, sError) then
                rDiseno := aFragmentos[rMarca.Tipo].Diseno;
            if rMarca.EsCabecera then
            begin
              sFragmento := rDiseno.Cabecera;
              AgregarContenido(rDatos, rDiseno, rMarca, oEdiciones);
            end
            else
              sFragmento := rDiseno.Pie;
            AgregarEdicion(oEdiciones, rMarca.Posicion, rMarca.Posicion,
              sFragmento);
          end;
          Result := ComponerEdiciones(AComandos, oEdiciones);
        end;
      finally
        oEdiciones.Free;
        oPerfilGrupo.Free;
        oPerfil.Free;
      end;
    end;
  end;
end;

end.
