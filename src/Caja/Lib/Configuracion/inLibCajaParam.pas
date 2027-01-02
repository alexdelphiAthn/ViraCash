{******************************************************************************}
{                                                                              }
{  Módulo:       inLibCajaParam                                                }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Parámetros de configuración del punto de venta.                           }
{    Definición, carga desde BBDD y acceso tipado a opciones de caja.          }
{******************************************************************************}
unit inLibCajaParam;

interface

uses
  inLibParametrosIntf, inLibParametrosBase, inLibPerfilesUsuarioIntf,
  inLibContextoSesionIntf, inLibDeteccionImpresora,
  inLibAppParamPersistenciaIntf;

const
  PARAMETRO_USAR_ALMACENES_TRANSITO = 'vgerUsarAlmacenesTransito';
  // Ticket de caja con formato FastReport (impreso como imagen): el
  // parámetro guarda el nombre de un formato de factura (frmPrintFac) que
  // empieza por cPrefijoFormatoTicket. Con FASTREPORTS, vacío usa el original.
  cParametroFormatoTicket = 'vgerFormatoTicket';
  cPrefijoFormatoTicket = 'Ticket';
  cParametroTarifaPeriodica = 'vgerTarifaPeriodicaAutomatica';
  PARAMETRO_MOSTRAR_CARNET_CLIENTE = 'vgerMostrarCarnetCliente';
  // Sin marcar, la fase de cobro oculta el botón, las cajas y las
  // etiquetas de vales (tiendas que no los usan).
  PARAMETRO_USAR_VALES_COBRO = 'vgerUsarValesCobro';
  PARAMETRO_CAJA_EXIGIR_ORIGEN_DEVOLUCION = 'vgerReqRefDevolucion';

type
  TParametrosCaja = class(
    TParametrosBase,
    IParametrosCaja
  )
  private
    FContextoSesion: IContextoSesionAplicacion;
    FPerfilesTicket: ILectorPerfilesUsuario;
    FDetectorImpresora: IDetectorImpresora;
    function SegundosEsperaDeteccionImpresora: Integer;
    procedure RegistrarControlArticulos;
    procedure RegistrarConfiguracionCaja;
    procedure RegistrarDevolucionesYVales;
    procedure RegistrarAvisosYBusquedas;
    procedure RegistrarImpresion;
    procedure RegistrarEmpleado;
    procedure RegistrarPermisosYArqueo;
    procedure RegistrarTrazabilidad;
    procedure InicializarParametrosCaja(
      const AUsuario, AGrupo: string);
  protected
    procedure DespuesDeRecargar; override;
  public
    constructor Create(
      const APerfilesLectura: ILectorPerfilesUsuario;
      const ACachePerfiles: ICachePerfilesUsuario;
      const AContextoSesion: IContextoSesionAplicacion);
    destructor Destroy; override;
    function ImpresoraCaja: string;
    function GetString(const AKey: string;
      const ADefault: string = ''): string; override;
    function NivelesFamiliaArqueo: Integer;
    function TarifaDefecto: string;
  end;

function UsarAlmacenesTransito(
  const AParametros: IParametrosCaja): Boolean;

function UsarValesCobro(
  const AParametros: IParametrosCaja): Boolean;

function CrearParametrosCaja(
  const APerfilesLectura: ILectorPerfilesUsuario;
  const ACachePerfiles: ICachePerfilesUsuario;
  const AContextoSesion: IContextoSesionAplicacion;
  const AUsuario, AGrupo: string
): TServiciosParametrosCaja;

function ErrorTextoParametroCaja(const ANombre, AValor: string;
  const ARepositorio: IRepositorioAppParam): string;

function EsLimiteGrupoCaja(const ANombre, AValor: string): Boolean;

const
  cParametroEsperaDeteccionImpresora =
    'vgerImpresoraEsperaSegundos';

implementation

uses
  System.SysUtils, System.StrUtils, inLibMsgConfiguracion,
  inLibArqueoDesglose, inLibMsgCaja, inLibFTicket,
  inLibRetiradaLotesIntf, inLibMsgRetiradaLotes, inLibPlantillasTicketTexto;

function ErrorTextoParametroCaja(const ANombre, AValor: string;
  const ARepositorio: IRepositorioAppParam): string;
var
  Valor, Parte: string;
  Importe: Currency;
begin
  Result := '';
  Valor := Trim(AValor);
  if SameText(ANombre, 'vgerDefTarifa') and
     not MatchText(Valor, ARepositorio.ListarTarifas(True)) then
    Result := SErrorTarifaCajaNoDisponible
  else if SameText(ANombre, cParametroTarifaPeriodica) and
          (Valor <> '') and
          not MatchText(Valor, ARepositorio.ListarTarifas(True)) then
    Result := SErrorTarifaPeriodicaCaja
  else if SameText(ANombre, 'vgerCodEmpleadoDefecto') and
          (Valor <> '') and not ARepositorio.EmpleadoActivo(Valor) then
    Result := SErrorEmpleadoDefectoCaja
  else if SameText(ANombre, 'vgerArqueoDenominaciones') then
  begin
    if Valor = '' then
      Result := SErrorDenominacionesCaja;
    for Parte in Valor.Split([SeparadorDenominacionesArqueo]) do
      if not AnalizarValorDenominacionArqueo(Parte, Importe) then
        Result := SErrorDenominacionesCaja;
  end;
end;

function UsarAlmacenesTransito(
  const AParametros: IParametrosCaja): Boolean;
begin
  Result := Assigned(AParametros) and
    AParametros.GetBool(PARAMETRO_USAR_ALMACENES_TRANSITO, False);
end;

function UsarValesCobro(
  const AParametros: IParametrosCaja): Boolean;
begin
  // Por defecto (sin parámetros o sin valor guardado) los vales se usan.
  Result := (not Assigned(AParametros)) or
    AParametros.GetBool(PARAMETRO_USAR_VALES_COBRO, True);
end;

{ TParametrosCaja }

constructor TParametrosCaja.Create(
  const APerfilesLectura: ILectorPerfilesUsuario;
  const ACachePerfiles: ICachePerfilesUsuario;
  const AContextoSesion: IContextoSesionAplicacion);
begin
  if not Assigned(AContextoSesion) then
    raise EArgumentNilException.Create(
      SErrorContextoImpresoraCajaNoProporcionado);
  inherited Create(
    APerfilesLectura,
    ACachePerfiles,
    'frmMtoCajaParam',
    TArray<string>.Create(
      'WindowState',
      'Left',
      'Top',
      'Width',
      'Height',
      'Divider'
    )
  );
  FContextoSesion := AContextoSesion;
  FPerfilesTicket := APerfilesLectura;
  FDetectorImpresora := CrearDetectorImpresora('DetectorImpresoraTickets');
end;

destructor TParametrosCaja.Destroy;
begin
  if Assigned(FDetectorImpresora) then
    FDetectorImpresora.Cancelar;
  FDetectorImpresora := nil;
  FContextoSesion := nil;
  inherited;
end;

// Usar la misma regla en la sesión y al consultar el perfil del vendedor.
function EsLimiteGrupoCaja(const ANombre, AValor: string): Boolean;
begin
  if SameText(AValor, 'True') or (AValor = '1') then
    Result := MatchText(ANombre,
      [PARAMETRO_CAJA_EXIGIR_ORIGEN_DEVOLUCION, 'vgerChkStockOnly',
       'vgerChkExistOnly', 'vgerSerieExigirEnVenta'])
  else
    Result := MatchText(ANombre,
      ['vgerDescuentos', 'vgerVentasCredito', 'vgerArqueoEditarCambio']);
end;

procedure TParametrosCaja.DespuesDeRecargar;
var
  sArchivoCache: string;
  sPatronImpresora: string;
begin
  if not SameText(FContextoSesion.Identidad.GrupoRaiz, 'S') then
    AplicarLimitesGrupo(FContextoSesion.Identidad.Grupo, EsLimiteGrupoCaja);
  sPatronImpresora := Trim(GetString('vgerDefPrinter', 'DEBUG'));
  if SameText(GetString(cParametroMotorTicket), cMotorTicketDebug) then
    sPatronImpresora := 'DEBUG';
  sArchivoCache := Format('Caja_%s.cache',
    [FContextoSesion.Identidad.Usuario]);
  FDetectorImpresora.Preparar(
    sPatronImpresora,
    sArchivoCache,
    SegundosEsperaDeteccionImpresora);
end;

function TParametrosCaja.SegundosEsperaDeteccionImpresora: Integer;
begin
  Result := LimitarEsperaDeteccionImpresora(
    GetInt(cParametroEsperaDeteccionImpresora, 5));
end;

function TParametrosCaja.GetString(const AKey, ADefault: string): string;
var
  sGrupo: string;
  oPerfil: TProfileDicc;
  rValor: TDictValue;
begin
  Result := inherited GetString(AKey, ADefault);
  if SameText(AKey, cParametroGrupoEdicionTicket) and (Trim(Result) = '') then
    Result := cGrupoEdicionTicketActual;
  if SameText(AKey, cParametroFormatoTicket) or
     SameText(AKey, cParametroTituloValePromocional) or
     SameText(AKey, cParametroMensajeValePromocional) or
     SameText(AKey, PARAMETRO_FORMATO_RETIRADA_LOTES) then
  begin
    sGrupo := inherited GetString(cParametroGrupoEdicionTicket, '');
    if Assigned(FPerfilesTicket) then
    begin
      oPerfil := nil;
      try
        try
          if FPerfilesTicket.CargarPerfilFormulario(PerfilGrupoTicket(sGrupo),
            '', '', oPerfil) and Assigned(oPerfil) and
            oPerfil.TryGetValue(AKey, rValor) then
            Result := rValor.sValue;
        except
          on E: Exception do
            InformarFalloSecundarioEnDepurador(
              'inLibCajaParam.GetString.PerfilGrupoTicket', E);
        end;
      finally
        oPerfil.Free;
      end;
    end;
  end;
end;

function TParametrosCaja.ImpresoraCaja: string;
begin
  if SameText(GetString(cParametroMotorTicket), cMotorTicketDebug) then
    Result := 'DEBUG'
  else
    Result := FDetectorImpresora.ValorActual;
  try
    FDetectorImpresora.IniciarDeteccion;
  except
    on E: Exception do
      InformarFalloSecundarioEnDepurador(
        'inLibCajaParam.ImpresoraCaja.IniciarDeteccion', E);
  end;
end;

procedure TParametrosCaja.InicializarParametrosCaja(
  const AUsuario, AGrupo: string);
begin
  RegistrarControlArticulos;
  RegistrarConfiguracionCaja;
  RegistrarDevolucionesYVales;
  RegistrarAvisosYBusquedas;
  RegistrarImpresion;
  RegistrarEmpleado;
  RegistrarPermisosYArqueo;
  RegistrarTrazabilidad;
  Inicializar(AUsuario, AGrupo);
end;

procedure TParametrosCaja.RegistrarTrazabilidad;
begin
  // F-LOTEC: solo se muestran con su interruptor de aplicación encendido
  // (TActivacionTrazabilidad.ParametroVisible).
  RegistrarParametro('Trazabilidad',
                     'vgerLoteAsignarFefo',
                     'Asignar el lote automáticamente (primero el que ' +
                     'antes caduca)',
                     tpBoolean,
                     'True');
  RegistrarParametro('Trazabilidad',
                     'vgerSerieExigirEnVenta',
                     'Exigir el número de serie al vender',
                     tpBoolean,
                     'True');
end;

procedure TParametrosCaja.RegistrarControlArticulos;
begin
  RegistrarParametro('Control de Artículos',
                     'vgerChkExistOnly',
                     'Permitir sólo artículos que existan',
                     tpBoolean,
                     'True');
  RegistrarParametro('Control de Artículos',
                     'vgerChkStockOnly',
                     'Permitir sólo artículos con stock',
                     tpBoolean,
                     'False');
end;

procedure TParametrosCaja.RegistrarConfiguracionCaja;
begin
  RegistrarParametro('Configuración de Caja',
                     PARAMETRO_USAR_ALMACENES_TRANSITO,
                     'Usar almacenes de tránsito',
                     tpBoolean,
                     'False');
  RegistrarParametro('Configuración de Caja',
                     PARAMETRO_MOSTRAR_CARNET_CLIENTE,
                     'Mostrar opciones del carnet de cliente',
                     tpBoolean,
                     'False');
  RegistrarParametro('Configuración de Caja',
                     'vgerShowCajaSelection',
                     'Presentar selección de caja',
                     tpBoolean,
                     'False');
  RegistrarParametro('Configuración de Caja',
                     'vgerFillEmpleadoDefecto',
                     'Rellenar empleado por defecto al abrir',
                     tpBoolean,
                     'False');
  RegistrarParametro('Configuración de Caja',
                     'vgerDefTarifa',
                     'Tarifa por defecto en caja',
                     tpString,
                     'PVP');
  RegistrarParametro('Configuración de Caja',
                     cParametroTarifaPeriodica,
                     'Tarifa periódica automática (código, vacío: no usar)',
                     tpString,
                     '');
  RegistrarParametro('Configuración de Caja',
                     'vgerMaxOpPending',
                     'Número de operaciones pendientes',
                     tpInteger,
                     '5');
  RegistrarParametro('Configuración de Caja',
                     'vgerAutoLoadDepositos',
                     'Cargar depósitos automáticamente al seleccionar cliente',
                     tpBoolean,
                     'False');
  RegistrarParametro('Configuración de Caja',
                     'vgerAgruparUnidadesIguales',
                     'Agrupar unidades iguales en una sola línea',
                     tpBoolean,
                     'False');
  RegistrarParametro('Configuración de Caja',
                     'vgerAplazarRecalculoMovimientos',
                     'Aplazar recálculos de stock de caja y albaranes',
                     tpBoolean,
                     'False');
  // FZ-ISSUE-411: marcada, la reposición desde ventas (Traspasos > F5) se
  // emite como una solicitud corriente: el almacén origen la ve en «Atender
  // solicitudes», la sirve y queda como servida. Sin marcar sigue siendo
  // informativa (estado REPOSICION, FZ-ISSUE-339).
  RegistrarParametro('Configuración de Caja',
                     'vgerReposicionComoSolicitud',
                     'Emitir las reposiciones como solicitud de traspaso ' +
                     '(el almacén origen las atiende)',
                     tpBoolean,
                     'False');
  RegistrarParametro('Servicios web',
                     'vgerEnviarVentasWS',
                     'Enviar ventas completas al webservice de respaldo',
                     tpBoolean,
                     'False');
end;

procedure TParametrosCaja.RegistrarDevolucionesYVales;
begin
  RegistrarParametro('Devoluciones y Vales',
                     PARAMETRO_USAR_VALES_COBRO,
                     'Usar vales en la fase de cobro',
                     tpBoolean,
                     'True');
  RegistrarParametro('Devoluciones y Vales',
                     PARAMETRO_CAJA_EXIGIR_ORIGEN_DEVOLUCION,
                     'Pedir referencia en devoluciones',
                     tpBoolean,
                     'False');
  RegistrarParametro('Devoluciones y Vales',
                     'vgerRecuperaValePIN',
                     'Recuperar Vale sólo con PIN',
                     tpBoolean,
                     'False');
  RegistrarParametro('Devoluciones y Vales',
                     'vgerAmbitoCanjeVale',
                     'Canjear vales de: TODOS, ALMACEN, CAJA o GRUPO',
                     tpString,
                     'TODOS');
  RegistrarParametro('Devoluciones y Vales',
                     'vgerCaducidadDefVale',
                     'Caducidad por defecto en vale',
                     tpBoolean,
                     'False');
  RegistrarParametro('Devoluciones y Vales',
                     'vgerDiasCaducidadVale',
                     'Días hasta caducidad en vale',
                     tpInteger,
                     '365');
end;

procedure TParametrosCaja.RegistrarAvisosYBusquedas;
begin
  RegistrarParametro('Avisos y Búsquedas',
                     'vgerAvisoStockWarning',
                     'Aviso en artículos sin stock',
                     tpString,
                     'Artículo sin stock. Compruebe stock en almacén.');
  RegistrarParametro('Avisos y Búsquedas',
                     'vgerAvisoHuecosNumeracion',
                     'Avisar de huecos en la numeración de ventas',
                     tpBoolean,
                     'True');
  RegistrarParametro('Avisos y Búsquedas',
                     'vgerBusqArtStockOnly',
                     'Búsqueda de artículos sólo con stock',
                     tpBoolean,
                     'False');
  RegistrarParametro('Avisos y Búsquedas',
                     'vgerBusqArtTarifaOnly',
                     'Búsqueda de artículos sólo con tarifa',
                     tpBoolean,
                     'False');
  RegistrarParametro('Avisos y Búsquedas',
                     'vgerStockTodosColores',
                     'Mostrar todos los colores por separado en el stock',
                     tpBoolean,
                     'False');
  RegistrarParametro('Avisos y Búsquedas',
                     'vgerMoverLineaIdentif',
                     'Mover linea al identificar artículo',
                     tpBoolean,
                     // FZ-ISSUE-455: apagado, la lectura siguiente de un
                     // lector caía en la descripción de la línea anterior.
                     'True');
end;

procedure TParametrosCaja.RegistrarImpresion;
begin
  RegistrarParametro('Impresión', 'vgerImprimirLoteCaducidadTicket',
    'Imprimir lote y caducidad en el ticket (sin marcar, agrupar lotes)',
    tpBoolean, 'False');
  RegistrarParametro('Impresión', PARAMETRO_FORMATO_RETIRADA_LOTES,
    SParametroFormatoRetirada, tpString, 'TEXTO42');
  RegistrarParametro('Impresión',
                     'vgerDefPrinter',
                     'Nombre impresora de tickets',
                     tpString,
                     '');
  RegistrarParametro('Impresión',
                     cParametroEsperaDeteccionImpresora,
                     'Espera para detectar la impresora al arrancar ' +
                     '(0-300 segundos)',
                     tpInteger,
                     '5');
  RegistrarParametro('Impresión', cParametroMotorTicket,
    'Tipo de impresora', tpString, '');
  RegistrarParametro('Impresión', cParametroGrupoEdicionTicket,
    'Grupo de edición', tpString, cGrupoEdicionTicketActual);
  RegistrarParametro('Impresión',
                     'vgerTipoImpresion',
                     'Tipo de Impresión tickets',
                     tpString,
                     'ESC POS');
  RegistrarParametro('Impresión',
                     'vgerFormatoImpPredet',
                     'Formato de impresión predeterminado',
                     tpString,
                     '');
  RegistrarParametro('Impresión',
                     'vgerImprimirCodBarrasTicket',
                     'Imprimir código de barras EAN13 del ticket',
                     tpBoolean,
                     'False');
  RegistrarParametro('Impresión', cParametroTituloValePromocional,
    'Título del vale promocional (vacío = VALE PROMOCIONAL)', tpString, '');
  RegistrarParametro('Impresión', cParametroMensajeValePromocional,
    'Mensaje adicional del vale promocional', tpString, '');
  // Formato de factura (frmPrintFac) cuyo nombre empieza por 'Ticket'.
  RegistrarParametro('Impresión',
                     cParametroFormatoTicket,
                     'Formato FastReport del ticket, impreso como imagen ' +
                     '(vacío = formato original en modo FASTREPORTS)',
                     tpString,
                     '');
end;

procedure TParametrosCaja.RegistrarEmpleado;
begin
  RegistrarParametro('Empleado',
                     'vgerCodEmpleadoDefecto',
                     'Código de empleado por defecto',
                     tpString,
                     '');
  RegistrarParametro('Empleado',
                     'vgerShowEmpleadoLinea',
                     'Mostrar empleado en linea de caja',
                     tpBoolean,
                     'True');
end;

procedure TParametrosCaja.RegistrarPermisosYArqueo;
begin
  RegistrarParametro('Permisos Extra',
                     'vgerArqueoTarjetas',
                     'Permitir Arqueo de Tarjetas',
                     tpBoolean,
                     'False');
  RegistrarParametro('Permisos Extra',
                     'vgerVentasCredito',
                     'Permitir Ventas a Crédito',
                     tpBoolean,
                     'True');
  RegistrarParametro('Permisos Extra',
                     'vgerDescuentos',
                     'Permite descuentos en ventas',
                     tpBoolean,
                     'True');
  RegistrarParametro('Arqueo',
                     'vgerArqueoNivelesFamilia',
                     'Niveles de familia en resumen por sección (1=sección)',
                     tpInteger,
                     '2');
  RegistrarParametro('Arqueo',
                     'vgerArqueoEditarCambio',
                     'Permitir editar el cambio dejado para la ' +
                     'siguiente jornada',
                     tpBoolean,
                     'False');
  RegistrarParametro('Arqueo',
                     'vgerArqueoEmitirJustificante',
                     'Emitir justificante al grabar el cierre',
                     tpBoolean,
                     'True');
  RegistrarParametro('Arqueo',
                     'vgerArqueoRecuentoDetallado',
                     'Recuento detallado de billetes y monedas',
                     tpBoolean,
                     'False');
  RegistrarParametro('Arqueo',
                     'vgerArqueoDenominaciones',
                     'Denominaciones del recuento detallado ' +
                     'separadas por punto y coma',
                     tpString,
                     DenominacionesArqueoPorDefecto);
end;

function TParametrosCaja.NivelesFamiliaArqueo: Integer;
begin
  Result := GetInt('vgerArqueoNivelesFamilia', 2);
  if Result < 1 then
    Result := 1;
  if Result > 9 then
    Result := 9;
end;

function TParametrosCaja.TarifaDefecto: string;
begin
  Result := GetString('vgerDefTarifa', 'PVP');
end;

function CrearParametrosCaja(
  const APerfilesLectura: ILectorPerfilesUsuario;
  const ACachePerfiles: ICachePerfilesUsuario;
  const AContextoSesion: IContextoSesionAplicacion;
  const AUsuario, AGrupo: string
): TServiciosParametrosCaja;
var
  Parametros: TParametrosCaja;
begin
  Parametros := TParametrosCaja.Create(
    APerfilesLectura,
    ACachePerfiles,
    AContextoSesion);
  // Los contratos gobiernan la vida del objeto antes de inicializar.
  Result.Lectura := Parametros;
  Result.Edicion := Parametros;
  Parametros.InicializarParametrosCaja(AUsuario, AGrupo);
end;

end.
