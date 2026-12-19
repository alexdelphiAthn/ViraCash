unit inLibTrufaClasificacion;

interface

uses
  System.SysUtils;

const
  PARAMETRO_PATRON_AGRUPACION = 'appPatronAgrupacionRecogidas';
  PATRON_AGRUPACION_DEFECTO = '{PAIS}-{AAAAMMDD}';
  MAX_ENVASES_POR_ALTA = 10000;

type
  EValidacionRecogida = class(Exception);
  TEstadoClasificacion = (ecBorrador, ecConfirmada, ecAnulada);
  TPesosTrufa = array[1..8] of Int64;
  TClasificacionTrufa = record
    Estado: TEstadoClasificacion;
    Entrada: Int64;
    Pesos: TPesosTrufa;
    Motivo: string;
    function Util: Int64;
    function Diferencia: Int64;
    function CosteKg(AImporte: Extended): Extended;
    function PuedeConfirmar: Boolean;
    function MotivoBloqueoConfirmacion: string;
    function MotivoRegistrado: string;
  end;

  TAporteTrufa = record
    Lote, Clave, Sku, Agrupacion: string;
    IdGrupo: Int64;
    Gramos: Int64;
  end;
  TAportesTrufa = TArray<TAporteTrufa>;
  TRepartoTrufa = TArray<TClasificacionTrufa>;
  TPlanEnvasesTrufa = record
    Neto, Unidades, UnidadesConGramoExtra, Sobrante: Int64;
  end;

function MismaAgrupacion(const ARecogidas: TAportesTrufa): Boolean;
function Repartir(const AModelo: TClasificacionTrufa;
  const AOrigen: TAportesTrufa): TRepartoTrufa;
function Gramos(AKg: Double): Int64;
function PlanificarEnvases(ASaldo, AUnidades, ANeto: Int64): TPlanEnvasesTrufa;
function TrufaActiva(AYeti, ATrufa, ACategoria: Boolean): Boolean;

resourcestring
  SErrorTrufaSeleccionarFila =
    'Seleccione una fila de la consulta';
  SErrorTrufaSeleccionarRecogida =
    'Seleccione una recogida';
  SErrorTrufaSeleccionarRecogidas =
    'Seleccione una o varias recogidas';
  SErrorTrufaMismaEspecieAlmacen =
    'Seleccione la misma especie y almacén';
  SErrorTrufaSeleccionRetenida =
    'La selección incluye una recogida retenida';
  SErrorTrufaVerCostes =
    'Se requiere permiso para ver costes';
  SErrorTrufaFechaValida =
    'Indique una fecha válida';
  SInfoTrufaFiltroRecogidas =
    'Filtre las recogidas del día por almacén o escriba un lote para ' +
    'abrir su trazabilidad. Clasificar incorpora el lote agrupado ' +
    'completo. Ctrl + clic permite juntar agrupaciones.';
  SInfoTrufaFiltroLotesDia =
    'Clasifique las recogidas del lote. Después, use Reenvasar para ' +
    'crear los envases y sus etiquetas.';
  SInfoTrufaFiltroTrazabilidad =
    'Busque por lote, productor, cliente, envase o documento. Las ' +
    'categorías se muestran por lote.';
  SInfoTrufaFiltroMargenes =
    'Márgenes por lote y categoría en euros. Deje el lote vacío para ' +
    'consolidar todas las recogidas.';
  SErrorTrufaSeleccionarEntradaCaja =
    'Seleccione una entrada de recogida para etiquetar su caja';
  SErrorTrufaSeleccionSinClasificacion =
    'La selección todavía no tiene clasificación';
  SPreguntaTrufaIncluirCostesOrigen =
    '¿Incluir los costes de origen para uso interno?';
  SErrorTrufaMotivoObligatorio =
    'Indique el motivo.';
  SInfoTrufaSinExpediciones =
    'No hay expediciones registradas para estos orígenes.';
  SInfoTrufaMotivoAgrupacion =
    'Motivo para toda la agrupación o mezcla afectada';
  SErrorTrufaSeleccionarLoteDia =
    'Seleccione un lote del día';
  SErrorTrufaSeleccionarLoteClasificado =
    'Seleccione un lote clasificado';
  SAvisoTrufaEnvasesCreadosEtiquetas =
    'Los envases se han creado. Puede volver a abrir las etiquetas desde ' +
    'Envases.';
  SErrorTrufaBajaSoloDisponible =
    'Solo se pueden dar de baja los envases disponibles';
  SPreguntaTrufaBajaEnvase =
    '¿Dar de baja el envase completo?';
  SAvisoTrufaSinAlmacenNiTraza =
    'No se encontró un almacén ni una trazabilidad para el texto ' +
    'introducido.';
  SAvisoTrufaSinTraza =
    'No se encontró trazabilidad para el texto indicado.';
  SErrorTrufaPatronSoloAdministrador =
    'Solo un administrador puede cambiar el patrón de la empresa';
  SPreguntaTrufaTokensPatron =
    'Incluya {PAIS} y {AAAAMMDD}. {ESPECIE} es opcional.';
  SErrorTrufaConectarRecogidas =
    'No se pudo conectar para consultar las recogidas. %s';
  SErrorTrufaConexionRecogidasPerdida =
    'Se perdió la conexión al abrir las recogidas. %s';
  SPreguntaTrufaClasificarAgrupacion =
    'La clasificación y la merma se registrarán para el lote %s, que ' +
    'reúne %d recogidas.';
  SAvisoTrufaClasificarMezcla =
    'Al clasificar juntos, el rendimiento de cada agricultor será una ' +
    'estimación. Las categorías y la merma se repartirán según los kilos ' +
    'aportados, al gramo.';
  SAvisoTrufaPesarAntesDeMezclar =
    'Pese por separado la aportación de cada lote antes de juntarlas. El ' +
    'envase llevará una etiqueta común y se venderá entero.';
  SAvisoTrufaLotesSeleccionados =
    'Ha elegido %d lotes. Antes de juntar el producto, compruebe los ' +
    'orígenes y lo acordado con el cliente.';
  SAvisoTrufaRiesgosMezcla =
    'Una vez mezclado, no podrá identificar cada pieza por agricultor. ' +
    'Una incidencia en un lote puede obligar a retirar toda la mezcla. ' +
    'Anular el registro no separa el producto.';
  SPreguntaTrufaContinuarVariosLotes =
    '¿Continuar con varios lotes?';
  SInfoTrufaCambiosMezcla =
    '¿Qué cambia al mezclar?';
  SInfoTrufaRepartoCategoriasMezcla =
    'Cada categoría y la merma se asignan según los kilos de cada ' +
    'recogida, ajustados al gramo. Es una estimación. Después de ' +
    'mezclar, no podrá saber qué pieza era de cada lote.';
  SInfoTrufaCosteOrigenMezcla =
    'El coste se conserva por origen. La merma de cada lote la absorben ' +
    'sus propios kilos útiles.';
  SInfoTrufaEnvasesMezcla =
    'Se crearán %d envases. Cada uno llevará los pesos indicados a ' +
    'continuación. Lea la etiqueta común para servir todas sus partes ' +
    'juntas.';
  SInfoTrufaRiesgoRetirada =
    'Riesgo de retirada';
  SInfoTrufaRevisionRetirada =
    'Si hay un problema con un origen, revise toda la mezcla, incluidos ' +
    'los envases, el granel y los clientes que la recibieron. Si ' +
    'necesita garantizar un origen único, vuelva atrás y trabaje cada ' +
    'lote por separado.';
  SErrorTrufaPesoValidoCategoria =
    'Indique un peso válido en «%s».';
  SInfoTrufaDiferenciaPeso =
    'Entrada %.3f kg    Útil %.3f kg    Diferencia %d g';
  SPreguntaTrufaGuardarBorrador =
    '¿Guardar el borrador de clasificación para continuar más tarde?';
  SInfoTrufaClasificacionConfirmada =
    'Clasificación confirmada. Desde Recogidas, usa Reenvasar para crear ' +
    'los envases.';
  SInfoTrufaBorradorGuardado =
    'Borrador de clasificación guardado.';
  SPreguntaTrufaAnularClasificacion =
    '¿Anular esta clasificación completa? Si es una mezcla, se anularán ' +
    'todos sus orígenes. La mercancía seguirá mezclada.';
  SErrorTrufaSeleccionarPendientes =
    'Seleccione solo recogidas pendientes';
  SErrorTrufaTodosLotesBorrador =
    'Seleccione todos los lotes del borrador';
  SErrorTrufaSeleccionNoCoincide =
    'La selección no coincide con el borrador';
  SInfoTrufaMaxEnvases =
    'Máximo de %d envases por alta.';
  SInfoTrufaQuedaGranel =
    'Quedan %.3f kg a granel.';
  SErrorTrufaPesoEnvaseSuperaSaldo =
    'El peso de un envase supera el saldo.';
  SInfoTrufaCapacidadEnvases =
    'Caben hasta %d envases de ese peso.';
  SErrorTrufaIndicarCuantosEnvases =
    'Indique cuántos envases va a crear.';
  SErrorTrufaIndicarPesoNetoEnvase =
    'Indique el peso neto por envase.';
  SErrorTrufaGramoPorEnvase =
    'Indique unidades con al menos un gramo por envase.';
  SInfoTrufaPlanDisponible =
    'Disponible %.3f kg. %s';
  SErrorTrufaAlMenosUnaUnidad =
    'Indique al menos una unidad';
  SErrorTrufaUbicacionEnvase =
    'Indique la ubicación del envase';
  SErrorTrufaLeerCajaOrigen =
    'Lea la caja del origen %s.';
  SErrorTrufaCajaLeidaDistinta =
    'En el origen %s se ha leído la caja %s.';
  SErrorTrufaPesoPositivoOrigen =
    'Indique un peso positivo por origen';
  SErrorTrufaSaldoCategoriasOrigenes =
    'No hay categorías clasificadas con saldo en todos los orígenes';
  SErrorTrufaKgPositivosTresDecimales =
    'Indique kg positivos con hasta tres decimales';
  SErrorTrufaRevisarKilosOrigen =
    'Revise los kilos de origen';
  SErrorTrufaPesosNoNegativos =
    'Indique pesos iguales o superiores a cero.';
  SErrorTrufaConfirmarSoloBorrador =
    'Solo se pueden confirmar borradores.';
  SErrorTrufaPesoCategoriaUtil =
    'Añada peso a una categoría de producto aprovechable.';
  SErrorTrufaGramosPendientes =
    'Reparta %d g más entre categorías y mermas.';
  SErrorTrufaPesoSuperaEntrada =
    'Las categorías y mermas superan la entrada en %d g.';
  SErrorTrufaSinPermisoEdicion =
    'No tiene permiso para modificar esta partida';
  SErrorTrufaBorradorSinPeso =
    'Indique algún peso antes de guardar el borrador';
  SErrorTrufaCajaAjenaRecogida =
    'La caja no pertenece a esta recogida';
  SErrorTrufaDatosLoteCampo =
    'Indique fecha, país y lote de campo válido';
  SErrorTrufaIndicarBrutoTara =
    'Indique el peso bruto y la tara en kg';
  SErrorRecogidasDesactivadas =
    'Active las recogidas de materias primas en Trazabilidad y el REAGP ' +
    'en Impuestos.';
  SErrorTrufaVarianteRecogida =
    'Reciba la especie en la variante RECOGIDA';
  SErrorTrufaTerminarEdicionAntes =
    'Termine la edición del documento antes de seguir';
  SErrorTrufaAgrupacionRetenida =
    'La agrupación incluye una recogida retenida';
  SErrorTrufaPesoYUnidades =
    'Indique el peso del envase y las unidades';
  SErrorTrufaSinSaldoAgrupacion =
    'No hay saldo a granel suficiente en la agrupación';
  SErrorTrufaTerminarEdicion =
    'Termine la edición del documento';
  SErrorTrufaIndicarPartidas =
    'Indique las partidas a envasar';
  SErrorTrufaEnvasesNoIdentificados =
    'No se pudieron identificar los envases';
  SErrorTrufaRevisarPesoUnidades =
    'Revise el peso y las unidades del envase';
  SInfoTrufaEnvasesLote =
    'Envases de %s. El neto de cada fila corresponde a la partida ' +
    'indicada.';
  SInfoTrufaPatronEmpresa =
    'Patrón del lote agrupado de esta empresa: %s';
  SInfoTrufaHistorial =
    'Historial de fichas, etiquetas y retenciones · %s';
  STituloInmovilizarTrufa =
    'Inmovilizar ';
  STituloLiberarTrufa =
    'Liberar ';
  STituloTrufaExpedicionesAfectadas =
    '%s%s · expediciones afectadas';
  SInfoTrufaMermaRegistrada =
    'Merma que se registrará: %s';
  SErrorTrufaPatronSinSufijo =
    'Use {PAIS} y {AAAAMMDD}. Puede añadir {ESPECIE}. Reserve espacio ' +
    'para el sufijo.';
  SErrorTrufaUnaLineaPorAlbaran =
    'Cada albarán de recogida admite una sola línea';
  SErrorTrufaAgrupacionCambiada =
    'La agrupación ha cambiado. Vuelva a abrirla antes de clasificar';
  SErrorTrufaSaldoCategoriaCambiado =
    'El saldo de la categoría ha cambiado. Vuelva a abrir el envasado.';
  SErrorTrufaServicioEnvaseIncompleto =
    'No se pudo servir el envase %s completo';
  SErrorTrufaEnvaseNoDisponible =
    'Envase %s no disponible en esta empresa';
  SErrorTrufaEnvaseEstadoPartida =
    'El envase %s tiene una partida %s%s.';
  SInfoTrufaPartidaEnAlbaran =
    ' en el albarán ';
  STituloTrufaRevisarOrigenesMezcla = 'Revise los orígenes antes de mezclar';
  SCaptionTrufaVolverSinMezcla = 'Volver sin mezclar';
  SCaptionTrufaConfirmarMezcla = 'Confirmar mezcla';
  STituloTrufaClasificarPorPeso = 'Clasificación por peso en kg';
  SCaptionTrufaCrearYEtiquetar = 'Crear y etiquetar';
  SCaptionTrufaCrearEnvases = 'Crear envases';
  STituloTrufaReenvasarRecogida = 'Reenvasar por recogida';
  SCaptionTrufaMotivoMerma = 'Motivo de merma (opcional)';
  SCaptionTrufaAnularClasificacion = 'Anular';
  SCaptionTrufaGuardarBorrador = 'Guardar borrador';
  SCaptionTrufaConfirmar = 'Confirmar';
  SCaptionTrufaCerrar = 'Cerrar';
  SCaptionTrufaMasAcciones = 'Más acciones';
  SCaptionTrufaFichaClasificacion = 'Ficha clasificación';
  SCaptionTrufaClasificarLote = 'Clasificar lote';
  SCaptionTrufaCancelar = 'Cancelar';
  SCaptionTrufaFechaRecogida = 'Fecha de recogida';
  SCaptionTrufaPaisProducto = 'País del producto';
  SCaptionTrufaLoteCampo = 'Lote de campo';
  SInfoTrufaDatosCabecera =
    'Indique la fecha, el país y el lote en la cabecera.';
  SCaptionTrufaRecogidasEtiquetas = 'Recogidas y etiquetas';
  SCaptionTrufaAgrupacion = 'Agrupación %s';
  SCaptionTrufaLotes = 'Lotes  %s';
  STituloTrufaReenvasarAgrupacion = 'Reenvasar agrupación %s';
  STituloTrufaImprimirClasificacion = 'Clasificación · %s';
  STituloTrufaImprimirVersion = 'Versión %s';

implementation

uses
  System.Math;

function MismaAgrupacion(const ARecogidas: TAportesTrufa): Boolean;
var
  Recogida: TAporteTrufa;
begin
  Result := (Length(ARecogidas) > 0) and (ARecogidas[0].IdGrupo > 0);
  if Result then
    for Recogida in ARecogidas do
      if Recogida.IdGrupo <> ARecogidas[0].IdGrupo then
        Exit(False);
end;

function TrufaActiva(AYeti, ATrufa, ACategoria: Boolean): Boolean;
begin
  Result := AYeti and ATrufa and ACategoria;
end;

function Gramos(AKg: Double): Int64;
begin
  Result := Round(AKg * 1000);
  if (AKg < 0) or (Abs(AKg * 1000 - Result) > 0.000001) then
    raise EConvertError.Create(SErrorTrufaKgPositivosTresDecimales);
end;

function PlanificarEnvases(ASaldo, AUnidades, ANeto: Int64): TPlanEnvasesTrufa;
begin
  Result := Default(TPlanEnvasesTrufa);
  if ASaldo > 0 then
    if ANeto > 0 then
    begin
      Result.Neto := ANeto;
      Result.Unidades := ASaldo div ANeto;
      if AUnidades > 0 then
        if AUnidades <= Result.Unidades then
          Result.Unidades := AUnidades
        else
          Result.Unidades := 0;
      Result.Sobrante := ASaldo - Result.Unidades * ANeto;
    end
    else if (AUnidades > 0) and (AUnidades <= ASaldo) then
    begin
      Result.Neto := ASaldo div AUnidades;
      Result.Unidades := AUnidades;
      Result.UnidadesConGramoExtra := ASaldo mod AUnidades;
    end;
end;

// Redondear el acumulado evita perder gramos al asignar categorías.
// Cada fila se descuenta de los pesos pendientes. La última recibe el resto.
function Repartir(const AModelo: TClasificacionTrufa;
  const AOrigen: TAportesTrufa): TRepartoTrufa;
var
  I, J: Integer;
  Pendiente: TPesosTrufa;
  Total, Antes, Acumulado, Asignado: Int64;
begin
  Total := 0;
  for I := 0 to High(AOrigen) do
    Inc(Total, AOrigen[I].Gramos);
  if (Total <= 0) or (Total <> AModelo.Entrada) then
    raise EValidacionRecogida.Create(SErrorTrufaRevisarKilosOrigen);
  Result := nil;
  SetLength(Result, Length(AOrigen));
  Pendiente := AModelo.Pesos;
  for I := 0 to High(AOrigen) do
  begin
    Result[I] := AModelo;
    Result[I].Entrada := AOrigen[I].Gramos;
    Acumulado := 0;
    Asignado := 0;
    for J := 1 to 8 do
    begin
      Inc(Acumulado, Pendiente[J]);
      Antes := Asignado;
      Asignado := Round(Acumulado / Total * AOrigen[I].Gramos);
      Result[I].Pesos[J] := Asignado - Antes;
      Dec(Pendiente[J], Result[I].Pesos[J]);
    end;
    Dec(Total, AOrigen[I].Gramos);
  end;
end;

function TClasificacionTrufa.Util: Int64;
var
  I: Integer;
begin
  Result := 0;
  for I := 1 to 5 do
    Inc(Result, Pesos[I]);
end;

function TClasificacionTrufa.Diferencia: Int64;
begin
  Result := Entrada - Util - Pesos[6] - Pesos[7] - Pesos[8];
end;

function TClasificacionTrufa.CosteKg(AImporte: Extended): Extended;
begin
  Result := 0;
  if Util > 0 then
    Result := SimpleRoundTo(AImporte * 1000 / Util, -6);
end;

function TClasificacionTrufa.PuedeConfirmar: Boolean;
begin
  Result := MotivoBloqueoConfirmacion = '';
end;

function TClasificacionTrufa.MotivoBloqueoConfirmacion: string;
var
  Peso: Int64;
  Pendiente: Int64;
begin
  Result := '';
  for Peso in Pesos do
    if Peso < 0 then
      Result := SErrorTrufaPesosNoNegativos;
  if Result = '' then
  begin
    Pendiente := Diferencia;
    if Estado <> ecBorrador then
      Result := SErrorTrufaConfirmarSoloBorrador
    else if Util <= 0 then
      Result := SErrorTrufaPesoCategoriaUtil
    else if Pendiente > 0 then
      Result := Format(SErrorTrufaGramosPendientes,
        [Pendiente])
    else if Pendiente < 0 then
      Result := Format(SErrorTrufaPesoSuperaEntrada,
        [-Pendiente]);
  end;
end;

function TClasificacionTrufa.MotivoRegistrado: string;
const
  Mermas: array[6..8] of string = ('Pérdida de peso', 'Desperdicio',
    'Otra merma');
var
  I: Integer;
begin
  Result := Trim(Motivo);
  if Result = '' then
    for I := Low(Mermas) to High(Mermas) do
      if Pesos[I] > 0 then
      begin
        if Result <> '' then
          Result := Result + ', ';
        Result := Result + Mermas[I];
      end;
end;

end.
