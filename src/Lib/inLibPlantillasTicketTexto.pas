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

  TDisenoTicketTexto = record
    Cabecera, Pie, Articulo: string;
    CabeceraArticulos, PieVenta: string;
    Separado: Boolean;
    Secciones: array[TSeccionVentaTicket] of string;
  end;

function CompilarDisenoTicketTexto(ATipo: TTipoTicketTexto;
  const ATexto: string; out ADiseno: TDisenoTicketTexto;
  out AError: string): Boolean;
function TieneDetalleArticuloTicket(ATipo: TTipoTicketTexto): Boolean;
function EjemploDisenoTicketTexto(ATipo: TTipoTicketTexto): string;
function RenderizarDisenoTicketTexto(ATicket: TTicketTermico;
  const AComandos: string; const ADiseno: TDisenoTicketTexto;
  ATipo: TTipoTicketTexto = ttSinPlantilla;
  const APaginaPromocion: string = ''): string;
function PerfilGrupoTicket(const AGrupo: string): string;
function MotorTicketHeredado(const ATipo, AImpresora, AFormato: string): string;
function PlantillaTicketTextoOriginal(ATipo: TTipoTicketTexto): string;
function NombreTicketTexto(ATipo: TTipoTicketTexto): string;
function LineasDetalleMuestraTicket(ATipo: TTipoTicketTexto): TArray<string>;
function ComandosMuestraTicketTexto(ATipo: TTipoTicketTexto;
  const APaginaPromocion: string; const ADiseno: TDisenoTicketTexto): string;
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
  EscPosScript;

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

function ComandosMuestraTicketTexto(ATipo: TTipoTicketTexto;
  const APaginaPromocion: string; const ADiseno: TDisenoTicketTexto): string;
var
  oTicket: TTicketTermico;
  iInicio: Integer;
  sLinea: string;

  procedure ArticuloVenta(const ACodigo, ADescripcion, ACantidad, AImporte,
    ANeto, APrecio: string);
  begin
    iInicio := oTicket.PosicionTexto;
    oTicket.EscribirLinea(ADescripcion);
    if ATipo = ttRegalo then
    begin
      oTicket.TextoColumnas(ACodigo, ACantidad);
      oTicket.RegistrarArticulo(iInicio, ACodigo, ADescripcion, ACantidad,
        '', '', '');
    end
    else
    begin
      oTicket.TextoColumnas(ACodigo + ' x ' + ACantidad, AImporte);
      oTicket.RegistrarArticulo(iInicio, ACodigo, ADescripcion, ACantidad,
        AImporte, ANeto, APrecio);
    end;
  end;

begin
  oTicket := TTicketTermico.Create('DEBUG', nil, ATipo);
  try
    oTicket.Inicializar;
    oTicket.MarcarSeccion(svCabecera);
    oTicket.Alinear(alCentro);
    oTicket.Negrita(True);
    oTicket.EscribirLinea('EMPRESA DEMO');
    oTicket.EscribirLinea(NombreTicketTexto(ATipo));
    oTicket.Negrita(False);
    oTicket.Alinear(alIzquierda);
    oTicket.EscribirLinea('Sucursal DEMO · Caja 01');
    oTicket.EscribirLinea('Documento DEMO-000123');
    oTicket.LineaSeparadora;
    oTicket.MarcarSeccion(svArticulos);
    case ATipo of
      ttValePromocional:
        oTicket.EscribirValePromocional(
          'DEMO23456789ABCDEF0123456789ABCD', 'CALZADO', '',
          APaginaPromocion);
      ttVenta, ttDevolucion, ttRegalo:
        begin
          oTicket.EscribirLinea('Artículo                         Cantidad');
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
            oTicket.TextoColumnas('Total', '29,70 €');
            oTicket.TextoColumnas('Tarjeta', '20,00 €');
            oTicket.TextoColumnas('Efectivo', '9,70 €');
          end
          else if ATipo = ttDevolucion then
            oTicket.TextoColumnas('Devuelto en efectivo', '24,20 €');
          oTicket.MarcarSeccion(svVales);
          oTicket.MarcarSeccion(svImpuestos);
          if ATipo = ttVenta then
            oTicket.TextoColumnas('IVA incluido', '4,70 €')
          else if ATipo = ttDevolucion then
            oTicket.TextoColumnas('IVA de la devolución', '-4,20 €');
          oTicket.MarcarSeccion(svPie);
          oTicket.EscribirLinea('Gracias por su visita');
          oTicket.MarcarFinPieTexto;
        end;
      ttSolicitud, ttReposicion, ttTraspaso, ttPerdidaTransito:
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
    Result := RenderizarDisenoTicketTexto(oTicket,
      oTicket.ObtenerComandos, ADiseno);
  finally
    oTicket.Free;
  end;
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
    AError := 'La plantilla puede tener hasta 4000 caracteres.';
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
            AError := Format('Línea %d. El texto contiene un control.', [i]);
        if AError = '' then
        begin
          if SameText(sLinea, cPlantillaTicketTextoBase) then
          begin
            if bDatos then
              AError := Format('Línea %d. BLOQUE DATOS está repetido.', [i])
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
              AError := Format('Línea %d. Revisa el comando %s.',
                [i, sComando]);
          end;
        end;
      end;
    end;
    if (AError = '') and not bDatos then
      AError := 'Añade BLOQUE DATOS en el lugar del contenido del ticket.';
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
  if ATipo in [ttVenta, ttDevolucion, ttRegalo] then
  begin
    Result := 'BLOQUE CABECERA' + sLineBreak +
    'BLOQUE ARTICULOS' + sLineBreak +
    'BLOQUE COBRO' + sLineBreak +
    'BLOQUE VALES' + sLineBreak +
    'BLOQUE IVA' + sLineBreak +
    'BLOQUE PIE' + sLineBreak;
  end
  else
    Result := cPlantillaTicketTextoBase + sLineBreak;
  Result := Result + sLineBreak + 'ARTICULO' + sLineBreak +
    'LINEA [DESCRIPCION]' + sLineBreak;
  if not (ATipo in [ttVenta, ttDevolucion]) then
    Result := Result + 'LINEA [CODIGO] x [CANTIDAD]'
  else
    Result := Result + 'COLUMNAS [CODIGO] x [CANTIDAD] | [IMPORTE]';
  if ATipo = ttReposicion then
    Result := Result + sLineBreak + 'LINEA Existencias: [STOCK_ORIGEN]';
  Result := Result + sLineBreak + 'FIN ARTICULO';
  if ATipo in [ttVenta, ttDevolucion, ttRegalo] then
    Result := Result + sLineBreak +
      '; BLOQUE PIE mantiene el pie de la empresa.';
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
  else
    Result := AArticulo.Precio;
  for i := 1 to Length(Result) do
    if Result[i].IsControl or (Result[i] = '|') then
      Result[i] := ' ';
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
    if MatchText(sCampo, ['CODIGO', 'DESCRIPCION', 'CANTIDAD', 'IMPORTE',
      'NETO', 'PRECIO', 'STOCK_ORIGEN', 'STOCK_DESTINO']) then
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
  bEncontrado: Boolean;
  rEjemplo: TArticuloFormatoTicket;
begin
  ADiseno := Default(TDisenoTicketTexto);
  AError := '';
  if Length(ATexto) > 4000 then
    AError := 'La plantilla puede tener hasta 4000 caracteres.';
  eEditable := beNinguno;
  aUsados := [];
  eActual := svCabecera;
  oLineas := TStringList.Create;
  try
    oLineas.Text := ATexto;
    for sLinea in oLineas do
    begin
      sClave := UpperCase(Trim(sLinea));
      if eEditable <> beNinguno then
      begin
        if sClave = 'FIN ' + cBloquesEditables[eEditable] then
          eEditable := beNinguno
        else
          aEditables[eEditable] :=
            aEditables[eEditable] + sLinea + sLineBreak;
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
              AError := sClave + ' solo puede aparecer una vez.'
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
              AError := 'Usa una vez y en orden todos los bloques de venta.'
            else
              eActual := Succ(eActual);
            ADiseno.Separado := True;
            Break;
          end;
        if not bEncontrado then
          aSegmentos[eActual] := aSegmentos[eActual] + sLinea + sLineBreak;
      end;
      if AError <> '' then
        Break;
    end;
  finally
    oLineas.Free;
  end;
  if (AError = '') and (eEditable <> beNinguno) then
    AError := 'Falta FIN ' + cBloquesEditables[eEditable] + '.';
  if (AError = '') and
     (ADiseno.Separado or (aUsados * [bePie, beCabeceraArticulos] <> [])) and
     not (ATipo in [ttVenta, ttDevolucion, ttRegalo]) then
    AError := 'Los bloques de venta se usan en venta, devolución y regalo.';
  if (AError = '') and (beArticulo in aUsados) and
     not TieneDetalleArticuloTicket(ATipo) then
    AError := 'Este tipo de ticket no tiene una plantilla de artículos.';
  if (AError = '') and ADiseno.Separado and (eActual <> svFin) then
    AError := 'Incluye CABECERA, ARTICULOS, COBRO, VALES, IVA y PIE.';
  if (AError = '') and (beArticulo in aUsados) then
  begin
    ADiseno.Articulo := aEditables[beArticulo];
    if Trim(ADiseno.Articulo) = '' then
      AError := 'Añade comandos entre ARTICULO y FIN ARTICULO.'
    else
    begin
      rEjemplo.Codigo := 'DEMO';
      rEjemplo.Descripcion := 'Artículo de prueba';
      rEjemplo.Cantidad := '2';
      rEjemplo.StockOrigen := '10';
      rEjemplo.StockDestino := '5';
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
    CompilarPlantillaTicketTexto(cPlantillaTicketTextoBase + sLineBreak +
      aEditables[beCabeceraArticulos], sIgnorado,
      ADiseno.CabeceraArticulos, AError);
  if (AError = '') and (bePie in aUsados) then
    CompilarPlantillaTicketTexto(cPlantillaTicketTextoBase + sLineBreak +
      aEditables[bePie], sIgnorado, ADiseno.PieVenta, AError);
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
  AInicio, AFin: Integer; const AComandos: string);
var
  rEdicion: TEdicionTicketTexto;
begin
  if AComandos <> '' then
  begin
    rEdicion.Inicio := AInicio;
    rEdicion.Fin := AFin;
    rEdicion.Orden := AEdiciones.Count;
    rEdicion.Comandos := AComandos;
    AEdiciones.Add(rEdicion);
  end;
end;

procedure AgregarDiseno(ATicket: TTicketTermico;
  const ADiseno: TDisenoTicketTexto;
  AEdiciones: TList<TEdicionTicketTexto>);
var
  eSeccion: TSeccionVentaTicket;
  aPosiciones: TPosicionesVentaTicket;
  rArticulo: TArticuloFormatoTicket;
  sComandos, sError: string;
begin
  aPosiciones := ATicket.SeccionesVenta;
  if ADiseno.Separado and (aPosiciones[svFin] > 0) then
    for eSeccion := Low(TSeccionVentaTicket) to High(TSeccionVentaTicket) do
      AgregarEdicion(AEdiciones, aPosiciones[eSeccion],
        aPosiciones[eSeccion], ADiseno.Secciones[eSeccion]);
  if ATicket.FinCabeceraArticulos > aPosiciones[svArticulos] then
    AgregarEdicion(AEdiciones, aPosiciones[svArticulos],
      ATicket.FinCabeceraArticulos, ADiseno.CabeceraArticulos);
  if ATicket.FinPieTexto > aPosiciones[svPie] then
    AgregarEdicion(AEdiciones, aPosiciones[svPie],
      ATicket.FinPieTexto, ADiseno.PieVenta);
  if ADiseno.Articulo <> '' then
    for rArticulo in ATicket.ArticulosFormato do
      if CompilarArticulo(ADiseno.Articulo, rArticulo, sComandos, sError) then
        AgregarEdicion(AEdiciones, rArticulo.Inicio, rArticulo.Fin, sComandos);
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
var
  oEdiciones: TList<TEdicionTicketTexto>;
  rMarca: TMarcaTicketTexto;
begin
  oEdiciones := TList<TEdicionTicketTexto>.Create;
  try
    for rMarca in ATicket.MarcasTexto do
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
    AgregarDiseno(ATicket, ADiseno, oEdiciones);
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
begin
  Result := PlantillaTicketTextoOriginal(ATipo);
  oPerfil := nil;
  try
    if ALectura.CargarPerfilFormulario(APerfilPlantilla,
      AUsuario, AGrupo, oPerfil) and Assigned(oPerfil) and
      (oPerfil.TryGetValue(ClaveTicketTexto(ATipo, APaginaPromocion), rValor)
       or oPerfil.TryGetValue(ClaveTicketTexto(ATipo), rValor)) then
      Result := rValor.sValueText;
  finally
    oPerfil.Free;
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
  aMarcas: TArray<TMarcaTicketTexto>;
  rMarca: TMarcaTicketTexto;
  rValor: TDictValue;
  aFragmentos: TFragmentosTicket;
  rDiseno: TDisenoTicketTexto;
  sError, sFragmento: string;
begin
  Result := AComandos;
  if Assigned(ATicket) and Assigned(ALectura) then
  begin
    aMarcas := ATicket.MarcasTexto;
    if Length(aMarcas) > 0 then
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
          for rMarca in aMarcas do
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
                AgregarDiseno(ATicket, aFragmentos[rMarca.Tipo].Diseno,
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
              sFragmento := rDiseno.Cabecera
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
