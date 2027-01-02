{******************************************************************************}
{                                                                              }
{  Módulo:       inLibAppParam                                                 }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Parámetros de aplicación configurables.                                   }
{    Definición, carga desde BBDD y acceso tipado a opciones del programa.     }
{******************************************************************************}
unit inLibAppParam;

interface

uses
  System.SyncObjs,
  inLibParametrosIntf, inLibParametrosBase, inLibPerfilesUsuarioIntf,
  inLibAppParamPersistenciaIntf,
  inLibLicenciaAplicacion, inLibLogIntf, inLibDeteccionImpresora;

const
  RUTA_TICKETS = '$(LOCALAPPDATA)\ViraCash\tickets';
  PARAMETRO_MAXIMIZAR_MANTENIMIENTOS = 'appMaximizarMantenimientos';
  PARAMETRO_EDITOR_TAMANO_FUENTE = 'appConsultoriaEditorTamanoFuente';
  PARAMETRO_EDITOR_TABULACION = 'appConsultoriaEditorTabulacion';
  PARAMETRO_EDITOR_GUIA = 'appConsultoriaEditorGuia';
  PARAMETRO_EDITOR_NUMEROS_LINEA = 'appConsultoriaEditorNumerosLinea';
  PARAMETRO_EDITOR_SANGRIA = 'appConsultoriaEditorSangria';
  PARAMETRO_EDITOR_AJUSTAR_LINEAS = 'appConsultoriaEditorAjustarLineas';
  EDITOR_TAMANO_FUENTE_DEFECTO = 14;
  EDITOR_TAMANO_FUENTE_MINIMO = 8;
  EDITOR_TAMANO_FUENTE_MAXIMO = 32;
  EDITOR_TABULACION_DEFECTO = 4;
  EDITOR_TABULACION_MINIMA = 1;
  EDITOR_TABULACION_MAXIMA = 8;
  EDITOR_GUIA_DEFECTO = 80;
  EDITOR_GUIA_MAXIMA = 1000;
  PRESTASHOP_SEGUNDOS_CICLO_MINIMO = 60;
  PRESTASHOP_SEGUNDOS_CICLO_MAXIMO = 120;

type
  TParametrosAplicacion = class(
    TParametrosBase,
    IParametrosAplicacion,
    IGestorLicenciaAplicacion
  )
  private
    FBloqueoLicencia: TCriticalSection;
    FDetectorImpresora: IDetectorImpresora;
    FRegistroLog: IRegistroLog;
    FResultadoLicencia: TResultadoLicenciaAplicacion;
    function SegundosEsperaDeteccionImpresora: Integer;
    procedure PrepararDeteccionImpresora;
    procedure InicializarParametrosImpresion;
    procedure InicializarParametrosPrestaShop;
    procedure InicializarParametrosVerifactu;
    procedure InicializarParametrosTrazabilidad;
    procedure InicializarParametrosApp(
      const AUsuario, AGrupo: string);
  protected
    procedure DespuesDeRecargar; override;
  public
    constructor Create(
      const APerfilesLectura: ILectorPerfilesUsuario;
      const ACachePerfiles: ICachePerfilesUsuario;
      const ARegistroLog: IRegistroLog);
    destructor Destroy; override;
    procedure EstablecerLicencia(
      const AResultado: TResultadoLicenciaAplicacion);
    function GetPath(const ANombre: string): string;
    function ImpresoraDocumentos: string;
    function Licencia: TResultadoLicenciaAplicacion;
  end;

function CrearParametrosAplicacion(
  const APerfilesLectura: ILectorPerfilesUsuario;
  const ACachePerfiles: ICachePerfilesUsuario;
  const ARegistroLog: IRegistroLog;
  const AUsuario, AGrupo: string
): TServiciosParametrosAplicacion;

function RutaHistoricoCaja(const ARuta: string): string;

// Intervalo que admite un parámetro entero, el mismo que anuncia su rótulo
// y que aplica quien lo consume. False si el parámetro no tiene límites.
function IntervaloParametroAplicacion(const ANombre: string;
  out AMinimo, AMaximo: Integer): Boolean;
function ErrorTextoParametroAplicacion(
  const AValores: TValoresPerfilAppParam;
  const ARepositorio: IRepositorioAppParam): string;

implementation

uses
  inLibTrufaClasificacion,
  System.SysUtils, System.StrUtils, inLibPathTokens, inLibMargenVinculadas,
  inLibBuscarImpresora, inLibMsgConfiguracion,
  inLibComprasSesionesCodigoArticulo, inLibMotorBaseDatos,
  inLibEstadoColasIntf, inLibTrazabilidad, inLibMargenTarifa;

{ TParametrosAplicacion }

constructor TParametrosAplicacion.Create(
  const APerfilesLectura: ILectorPerfilesUsuario;
  const ACachePerfiles: ICachePerfilesUsuario;
  const ARegistroLog: IRegistroLog);
begin
  if not Assigned(ARegistroLog) then
    raise EArgumentNilException.Create('ARegistroLog');
  inherited Create(
    APerfilesLectura,
    ACachePerfiles,
    'frmMtoAppParam',
    TArray<string>.Create(
      'WindowState',
      'Left',
      'Top',
      'Width',
      'Height',
      'Divider',
      'appVerifactuIdInstalacion',
      'appVerifactuInstalacionUrl',
      // Retirado: TEMPORADA se determina por artículo, no por este perfil.
      'appTrazabilidadTemporada'
    )
  );
  FBloqueoLicencia := TCriticalSection.Create;
  FRegistroLog := ARegistroLog;
  FResultadoLicencia :=
    TResultadoLicenciaAplicacion.CrearNoComprobada;
  FDetectorImpresora := CrearDetectorImpresora(
    'DetectorImpresoraDocumentos');
end;

destructor TParametrosAplicacion.Destroy;
begin
  if Assigned(FDetectorImpresora) then
    FDetectorImpresora.Cancelar;
  FDetectorImpresora := nil;
  FRegistroLog := nil;
  FreeAndNil(FBloqueoLicencia);
  inherited;
end;

procedure TParametrosAplicacion.EstablecerLicencia(
  const AResultado: TResultadoLicenciaAplicacion);
begin
  FBloqueoLicencia.Acquire;
  try
    FResultadoLicencia := AResultado;
  finally
    FBloqueoLicencia.Release;
  end;
end;

function TParametrosAplicacion.Licencia:
  TResultadoLicenciaAplicacion;
begin
  FBloqueoLicencia.Acquire;
  try
    Result := FResultadoLicencia;
  finally
    FBloqueoLicencia.Release;
  end;
end;

procedure TParametrosAplicacion.InicializarParametrosVerifactu;
begin
  // Subsistema Verifactu (AEAT). Los consumen el QR del ticket
  // (inLibVerifactu) y el hilo de la cola (inLibVerifactuCola); se leen
  // en caliente, así que puede activarse sin reiniciar la aplicación.
  RegistrarParametro('Verifactu', 'appVerifactuModo',
    'Modo fiscal: SIN, VERIFACTU, NO_VERIFACTU o SII',
    tpString, 'SIN');
  RegistrarParametro('Verifactu', 'appVerifactuActivo',
    'Activar SIF (False fuerza modo SIN y no imprime QR)',
    tpBoolean, 'False');
  RegistrarParametro('Verifactu', 'appVerifactuFirmaCertificado',
    'Firmar registros y eventos con certificado de empresa',
    tpBoolean, 'False');
  RegistrarParametro('Verifactu', 'appVerifactuNtpServidores',
    'Servidores NTP para validar el reloj fiscal NO VERI*FACTU',
    tpString, 'time.google.com,time.windows.com,pool.ntp.org');
  RegistrarParametro('Verifactu', 'appVerifactuNtpTimeoutMs',
    'Timeout por servidor NTP para control del reloj fiscal',
    tpInteger, '1500');
  RegistrarParametro('Verifactu', 'appVerifactuNtpMargenSegundos',
    'Margen máximo admitido del reloj fiscal en segundos',
    tpInteger, '60');
  RegistrarParametro('Verifactu', 'appVerifactuEntorno',
    'Entorno AEAT: PRE (pruebas) o PRO (producción)', tpString, 'PRE');
  RegistrarParametro('Verifactu', 'appVerifactuUrlQRPre',
    'URL de cotejo del QR en preproducción', tpString,
    'https://prewww2.aeat.es/wlpl/TIKE-CONT/ValidarQR');
  RegistrarParametro('Verifactu', 'appVerifactuUrlQRPro',
    'URL de cotejo del QR en producción', tpString,
    'https://www2.agenciatributaria.gob.es/wlpl/TIKE-CONT/ValidarQR');
  RegistrarParametro('Verifactu', 'appNoVerifactuUrlQRPre',
    'URL de remisión del QR NO VERI*FACTU en preproducción', tpString,
    'https://prewww2.aeat.es/wlpl/TIKE-CONT/ValidarQRNoVerifactu');
  RegistrarParametro('Verifactu', 'appNoVerifactuUrlQRPro',
    'URL de remisión del QR NO VERI*FACTU en producción', tpString,
    'https://www2.agenciatributaria.gob.es/wlpl/TIKE-CONT/' +
    'ValidarQRNoVerifactu');
  RegistrarParametro('Verifactu', 'appVerifactuSegundosCiclo',
    'Segundos entre ciclos del hilo de la cola Verifactu',
    tpInteger, '60');
  RegistrarParametro('Verifactu', 'appVerifactuMaxIntentos',
    'Reintentos de envío antes de marcar ERROR definitivo',
    tpInteger, '10');
  // Endpoints SOAP del envío de registros. Con certificado de sello
  // electrónico usar www10/prewww10 en lugar de www1/prewww1.
  RegistrarParametro('Verifactu', 'appVerifactuUrlEnvioPre',
    'URL del servicio SOAP de envío en preproducción', tpString,
    'https://prewww1.aeat.es/wlpl/TIKE-CONT/ws/SistemaFacturacion/' +
    'VerifactuSOAP');
  RegistrarParametro('Verifactu', 'appVerifactuUrlEnvioPro',
    'URL del servicio SOAP de envío en producción', tpString,
    'https://www1.agenciatributaria.gob.es/wlpl/TIKE-CONT/ws/' +
    'SistemaFacturacion/VerifactuSOAP');
  // SII (Suministro Inmediato de Información). El entorno PRE/PRO es
  // el de appVerifactuEntorno. URLs del WSDL oficial v1.1
  // (SuministroFactEmitidas): pruebas www7, también con certificado de
  // sello; producción www1, o www10 con certificado de sello.
  RegistrarParametro('Verifactu', 'appSiiUrlEnvioPre',
    'URL del servicio SOAP del SII en preproducción',
    tpString,
    'https://prewww1.aeat.es/wlpl/SSII-FACT/ws/fe/' +
    'SiiFactFEV1SOAP');
  RegistrarParametro('Verifactu', 'appSiiUrlEnvioPro',
    'URL del servicio SOAP del SII en producción',
    tpString,
    'https://www1.agenciatributaria.gob.es/wlpl/SSII-FACT/ws/fe/' +
    'SiiFactFEV1SOAP');
  // El esquema lo fija el generador del XML. Conservar la clave histórica.
  RegistrarParametro('', 'appSiiVersion',
    'Versión del esquema del SII (IDVersionSii)',
    tpString, '1.1');
  RegistrarParametro('Verifactu', 'appSiiTipoOperacionDefecto',
    'Tipo de operación del SII por defecto: Entrega o PrestacionServicios',
    tpString, 'Entrega');
  RegistrarParametro('Verifactu', 'appSiiDiasAvisoPlazo',
    'Antigüedad en días naturales a partir de la que se avisa',
    tpInteger, '3');
  // Bloque SistemaInformatico del registro (datos del productor del SIF)
  RegistrarParametro('Verifactu', 'appVerifactuSifNombreRazon',
    'Productor del software (SistemaInformatico.NombreRazon)', tpString,
    'Alejandro Laorden Hidalgo');
  RegistrarParametro('Verifactu', 'appVerifactuSifNif',
    'NIF del productor del software (SistemaInformatico.NIF)', tpString,
    '');
  // La declaración de la versión se distribuye ya suscrita. Estos datos
  // históricos no se editan ni se interpolan en el fichero del productor.
  RegistrarParametro('', 'appVerifactuSifDireccion',
    'Dirección postal del productor del software', tpString,
    '');
  RegistrarParametro('', 'appVerifactuDeclaracionLugar',
    'Lugar de suscripción de la declaración responsable', tpString, '');
  RegistrarParametro('', 'appVerifactuDeclaracionFecha',
    'Fecha de suscripción de la declaración responsable', tpString, '');
  RegistrarParametro('Verifactu', 'appVerifactuDescripcionOpe',
    'Texto de DescripcionOperacion del registro de alta', tpString,
    'Venta');
end;

procedure TParametrosAplicacion.InicializarParametrosTrazabilidad;
begin
  // F-LOTEC: todo apagado por defecto. Con los interruptores en False la
  // aplicación es idéntica a la de antes; los parámetros dependientes solo
  // se muestran con su interruptor (TActivacionTrazabilidad).
  RegistrarParametro('Trazabilidad', 'appTrazabilidadLotes',
    'Activar lotes y fecha de caducidad', tpBoolean, 'False');
  RegistrarParametro('Trazabilidad', PARAMETRO_RECOGIDAS,
    'Activar recogidas de materias primas (requiere REAGP)',
    tpBoolean, 'False');
  RegistrarParametro('Trazabilidad', 'appGenerarCodigoBarrasLote',
    'Generar código de barras por lote o serie', tpBoolean, 'False');
  RegistrarParametro('Trazabilidad', PARAMETRO_PATRON_LOTE_RECEPCION,
    'Patrón del lote automático de recepción', tpString,
    PATRON_LOTE_RECEPCION_DEFECTO);
  RegistrarParametro('Trazabilidad', 'appTrazabilidadSeries',
    'Activar números de serie por unidad', tpBoolean, 'False');
  RegistrarParametro('Trazabilidad', 'appGarantias',
    'Activar garantías y reclamaciones por número de serie',
    tpBoolean, 'False');
  RegistrarParametro('Trazabilidad', 'appReparaciones',
    'Activar reparaciones, arreglos y taller (Reparaciones y garantías)',
    tpBoolean, 'False');
  RegistrarParametro('Trazabilidad', 'appCaducidadDiasAviso',
    'Días antes de la caducidad para avisar',
    tpInteger, IntToStr(CADUCIDAD_DIAS_AVISO_DEFECTO));
  RegistrarParametro('Trazabilidad', 'appCaducidadAvisoArranque',
    'Avisar al arrancar de lo caducado o próximo a caducar',
    tpBoolean, 'False');
end;

procedure TParametrosAplicacion.InicializarParametrosImpresion;
begin
  // Mismo tratamiento que la impresora de tickets (vgerDefPrinter):
  // nombre exacto de una impresora instalada, o patrón con subcadenas
  // separadas por ';' que se busca entre las impresoras locales y las
  // redirigidas por Terminal Server. La impresora resuelta pasa a ser
  // la predeterminada de los informes (inLibDeteccionImpresora).
  RegistrarParametro('Impresión', cParametroImpresoraDocumentos,
    'Impresora para informes', tpString, '');
  RegistrarParametro('Impresión',
    cParametroEsperaDeteccionImpresoraDocumentos,
    'Espera de impresora de informes al arrancar (0-300 s). ' +
    'Con 0 solo se usa la detección inicial',
    tpInteger, '5');
end;

procedure TParametrosAplicacion.InicializarParametrosPrestaShop;
begin
  RegistrarParametro('PrestaShop',
    'appPrestaShopSincronizarStockPrecios',
    'Sincronizar stock y precios',
    tpBoolean, 'False');
  RegistrarParametro('PrestaShop', 'appPrestaShopCrearArticulos',
    'Crear artículos en PrestaShop al darlos de alta',
    tpBoolean, 'False');
  RegistrarParametro('PrestaShop',
    'appPrestaShopActivarArticulosAlMarcarWeb',
    'Activar artículos en PrestaShop al marcar En web',
    tpBoolean, 'False');
  // Claves históricas ocultas. Se conservan sin convertirlas en la nueva
  // autorización conjunta, para no activar el stock de forma implícita.
  RegistrarParametro('', 'appPrestaShopActivo',
    'Activación histórica de la cola PrestaShop', tpBoolean, 'False');
  RegistrarParametro('', 'appPrestaShopStockActivo',
    'Activación histórica del stock PrestaShop', tpBoolean, 'False');
  RegistrarParametro('PrestaShop', 'appPrestaShopUrl',
    'URL base de la API REST de PrestaShop', tpString, '');
  RegistrarParametro('PrestaShop', 'appPrestaShopApiKey',
    'Clave de acceso a la API de PrestaShop', tpString, '');
  // Listas de regalos (31/10/2026): sin el interruptor, el menú se oculta.
  RegistrarParametro('PrestaShop', 'appListasRegalos',
    'Activar listas de regalos (Ventas Mayor)', tpBoolean, 'False');
  RegistrarParametro('PrestaShop', 'appPrestaShopClaveListasRegalos',
    'Clave de la API del módulo de listas de regalos de PrestaShop',
    tpString, '');
  RegistrarParametro('PrestaShop', 'appPrestaShopTarifa',
    'Código de la tarifa que se sincroniza con PrestaShop',
    tpString, 'PVP');
  RegistrarParametro('PrestaShop',
    'appPrestaShopReglaIvaNormal',
    'Id. regla fiscal PrestaShop para IVA normal',
    tpInteger, '1');
  RegistrarParametro('PrestaShop',
    'appPrestaShopReglaIvaReducido',
    'Id. regla fiscal PrestaShop para IVA reducido',
    tpInteger, '2');
  RegistrarParametro('PrestaShop',
    'appPrestaShopReglaIvaSuperreducido',
    'Id. regla fiscal PrestaShop para IVA superreducido',
    tpInteger, '3');
  RegistrarParametro('PrestaShop',
    'appPrestaShopReglaIvaExento',
    'Id. regla fiscal PrestaShop para artículos exentos',
    tpInteger, '0');
  RegistrarParametro('PrestaShop', 'appPrestaShopEmpresa',
    'Empresa de ViraCash usada para calcular el IVA del precio web',
    tpString, '1');
  RegistrarParametro('PrestaShop', 'appPrestaShopIdTienda',
    'Identificador de tienda de PrestaShop', tpInteger, '1');
  RegistrarParametro('PrestaShop', 'appPrestaShopIdIdioma',
    'Identificador del idioma usado al crear el catálogo',
    tpInteger, '1');
  RegistrarParametro('PrestaShop', 'appPrestaShopIdCategoriaRaiz',
    'Identificador de la categoría raíz para crear familias',
    tpInteger, '2');
  RegistrarParametro('PrestaShop',
    'appPrestaShopNivelesFamiliaAlta',
    'Niveles de familia a crear (0 = todos)',
    tpInteger, '0');
  RegistrarParametro('PrestaShop', 'appPrestaShopSegundosCiclo',
    'Intervalo de recuperación de la cola (60 a 120 segundos)',
    tpInteger, '60');
  RegistrarParametro('PrestaShop',
    'appPrestaShopHacerBarridoPeriodico',
    'Hacer barrido periódicamente',
    tpBoolean, 'False');
  RegistrarParametro('PrestaShop', 'appPrestaShopHorasBarrido',
    'Horas entre barridos completos de respaldo del catálogo web',
    tpInteger, '24');
  RegistrarParametro('PrestaShop', 'appPrestaShopMaxIntentos',
    'Reintentos antes de marcar un envío como error definitivo',
    tpInteger, '10');
end;

procedure TParametrosAplicacion.InicializarParametrosApp(
  const AUsuario, AGrupo: string);
begin
  // --- Directorios ---
  RegistrarParametro('Directorios', 'appDirPDF',
    'Carpeta donde se guardan los PDFs', tpString, '');
  RegistrarParametro('Directorios', 'appDirExcel',
    'Carpeta donde se guardan los Excels', tpString, '');
  RegistrarParametro('Directorios', 'appDirCopiasSeguridad',
    'Carpeta de Copias de seguridad', tpString, '');
  RegistrarParametro('Directorios', 'appDirHistoricoCaja',
    'Carpeta de Histórico de Caja', tpString, RUTA_TICKETS);
  RegistrarParametro('Directorios', 'appDirFotos',
    'Carpeta de Fotos de Artículos / SKUs', tpString,
    '$(PUBLICO)\ViraCash\fotos');
  // Numero de atributos del SKU que componen la clave de foto. Vease
  // LIBRO_DE_ESTILO_DELPHI.md 18 ("Sistema de fotos").
  //   0 = una sola foto por articulo (CODIGO_UNIDAD_FOT = '')
  //   1 = una por (articulo, primer atributo).  Ej: ART/COLOR
  //   2 = una por (articulo, primer atributo, segundo atributo)
  //   ...
  // El usuario puede seguir asignando a otro nivel desde el combo del
  // form de fotos; este parametro solo fija el DEFAULT pre-seleccionado.
  RegistrarParametro('Fotos', 'appVerMiniaturasGrids',
    'Ver miniaturas de fotos en los grids', tpBoolean, 'True');
  RegistrarParametro('Fotos', 'appNumAtributosFoto',
    'Atributos del SKU que componen la clave de foto (0 = solo artículo)',
    tpInteger, '1');
  // Claves históricas ocultas. Se siguen cargando para que las instalaciones
  // existentes mantengan sus valores hasta guardar el conjunto unificado.
  RegistrarParametro('', 'appFotosUrlDescarga',
    'URL histórica del servicio de fotos', tpString,
    'https://webservice.veryverifactu.com/api/v1/');
  RegistrarParametro('', 'appFotosApiKey',
    'API key histórica del servicio de fotos', tpString, '');
  RegistrarParametro('', 'appFotosCarpetaCliente',
    'Referencia histórica del servicio de fotos', tpString, '');
  // --- Servicios web comunes ---
  RegistrarParametro('Servicios web', cParametroColasHorasIncidencias,
    'Horas de incidencias en los indicadores de todas las colas ' +
    '(48 = 2 días; valores no positivos usan 48)',
    tpInteger, IntToStr(cHorasIncidenciasColasDefecto));
  RegistrarParametro('Servicios web', 'appApiUrl',
    'URL general del servicio web', tpString, '');
  RegistrarParametro('Servicios web', 'appApiToken',
    'API key / token de la instalación', tpString, '');
  RegistrarParametro('Servicios web', 'appApiReferencia',
    'Referencia global de la instalación', tpString, '');
  RegistrarParametro('Servicios web', 'appErroresUrl',
    'URL directa para enviar errores al desarrollador', tpString,
    'https://webservice.veryverifactu.com/error.php');
  RegistrarParametro('Servicios web', 'appVentasWsSegundosCiclo',
    'Segundos entre ciclos de la cola de ventas', tpInteger, '60');
  RegistrarParametro('Servicios web', 'appVentasWsMaxIntentos',
    'Reintentos antes de marcar un envío de venta en ERROR',
    tpInteger, '20');
  // --- PrestaShop ---
  InicializarParametrosPrestaShop;
  RegistrarParametro('', 'appRecuentoUrl',
    'URL histórica del servicio de recuentos', tpString, '');
  RegistrarParametro('', 'appRecuentoApiKey',
    'API key histórica del servicio de recuentos', tpString, '');
  RegistrarParametro('', 'appRecuentoCarpetaCliente',
    'Referencia histórica del servicio de recuentos', tpString, '');
  // --- Impresión ---
  InicializarParametrosImpresion;

  // --- Exportación ---
  RegistrarParametro('Exportación', 'appFormatoHojaCalculo',
    'Formato al guardar hojas de cálculo: xlsx o xls',
    tpString, 'xlsx');

  // --- Apariencia ---
  RegistrarParametro('Apariencia', 'appModoVentanas',
    'Modo de ventanas: MDI o SDI sin fondo (requiere reiniciar)',
    tpString, 'SDI');
  RegistrarParametro('Apariencia', PARAMETRO_MAXIMIZAR_MANTENIMIENTOS,
    'Abrir los mantenimientos maximizados', tpBoolean, 'True');
  RegistrarParametro('Apariencia', 'appTema',
    'Tema de interfaz (DevExpress)', tpString, 'Office2019Colorful');
  // Valores y dibujo en inLibResplandorBordesVcl.
  RegistrarParametro('Apariencia', 'appDegradadoBordes',
    'Degradado en los bordes de las ventanas', tpString,
    'Degradado suave');
  RegistrarParametro('Apariencia', 'appPaleta',
    'Paleta de color del tema', tpString, 'Default');
  RegistrarParametro('Apariencia', 'appIdioma',
    SDescripcionParametroIdioma, tpString, 'es-ES');

  RegistrarParametro('Editor de Consultoría', PARAMETRO_EDITOR_TAMANO_FUENTE,
    'Tamaño de letra en puntos (8 a 32)', tpInteger,
    IntToStr(EDITOR_TAMANO_FUENTE_DEFECTO));
  RegistrarParametro('Editor de Consultoría', PARAMETRO_EDITOR_TABULACION,
    'Espacios por tabulación (1 a 8)', tpInteger,
    IntToStr(EDITOR_TABULACION_DEFECTO));
  RegistrarParametro('Editor de Consultoría', PARAMETRO_EDITOR_GUIA,
    'Columna de la guía vertical (0 para ocultarla)', tpInteger,
    IntToStr(EDITOR_GUIA_DEFECTO));
  RegistrarParametro('Editor de Consultoría', PARAMETRO_EDITOR_NUMEROS_LINEA,
    'Mostrar números de línea', tpBoolean, 'True');
  RegistrarParametro('Editor de Consultoría', PARAMETRO_EDITOR_SANGRIA,
    'Sangría automática al pulsar Intro', tpBoolean, 'True');
  RegistrarParametro('Editor de Consultoría', PARAMETRO_EDITOR_AJUSTAR_LINEAS,
    'Ajustar las líneas largas al ancho del editor', tpBoolean, 'False');

  // Texto para conservar los tres dígitos de la programación del lector.
  RegistrarParametro('Lector de códigos de barras', PARAMETRO_PREFIJO_LECTOR,
    'Prefijo del lector (ASCII decimal, por defecto 002)',
    tpString, PREFIJO_LECTOR_DEFECTO);
  RegistrarParametro('Lector de códigos de barras', PARAMETRO_SUFIJO_LECTOR,
    'Sufijo del lector (ASCII decimal, por defecto 003)',
    tpString, SUFIJO_LECTOR_DEFECTO);

  // --- Consulta de Stock ---
  // Aplica a la pestaña 8_Stock de la ficha de artículo y a la consulta de
  // stock (Ctrl+U). Oculta las líneas a cero para ver sólo lo que hay en
  // stock. En la ficha de artículo, las filas de grupo '-' (almacén sin
  // desglose / duplicado de sumatorio) se ocultan siempre, independientemente
  // de este parámetro.
  RegistrarParametro('Consulta de Stock', 'appStockOcultarCeros',
    'Ocultar líneas a cero en las consultas de stock',
    tpBoolean, 'True');

  // --- Trazabilidad (F-LOTEC) ---
  InicializarParametrosTrazabilidad;

  // --- Creación de artículos ---
  RegistrarParametro('Creación de artículos',
    'appFormulaCodigoArticuloSesion',
    'Fórmula del código de artículo. Parámetros: {CodArt}, ' +
    '{CodFamilia}, {ContadorFamilia}, {ModeloProv} y {CodProv}. ' +
    '{CodArt} usa el contador AR con sus Dígitos Contador. Ejemplos: ' +
    '{CodArt}, {CodFamilia}{ContadorFamilia} o {ModeloProv}-{CodProv}. ' +
    'Con ancho, {CodProv:3} rellena con ceros a la izquierda (092)',
    tpString, FORMULA_CODIGO_ARTICULO_SESION_DEFECTO);
  // Modo variantes: encendido por defecto (el grueso de las
  // instalaciones trabaja con tallas y colores). Apagado, la ficha del
  // artículo no ofrece «Tiene Variaciones/SKU múltiple»; los artículos
  // que ya tienen variaciones la conservan para seguir manteniéndolos.
  RegistrarParametro('Creación de artículos', 'appModoVariantes',
    'Activar modo variantes (artículos con tallas, colores y SKU ' +
    'múltiple)',
    tpBoolean, 'True');

  // --- Valores por defecto ---
  // En blanco conserva el respaldo histórico de Caja.
  RegistrarParametro('Valores por defecto', PARAMETRO_TARIFA_VENTA_MAYOR,
    'Tarifa por defecto en venta mayor', tpString, '');
  // Margen minimo que se propone al facturar traspasos entre empresas
  // vinculadas (art. 18 LIS: el precio debe ser el de mercado, no el
  // coste). Se teclea al facturar; esto solo fija lo que sale propuesto.
  RegistrarParametro('Valores por defecto', 'appMargenMinimoTraspasos',
    'Margen mínimo (%) al facturar traspasos a empresas vinculadas',
    tpString, '0');
  RegistrarParametro('Valores por defecto', 'appTemporadaDefecto',
    'Temporada por defecto (ID de fza_propiedades_valores)',
    tpString, '');

  // --- Impuestos ---
  // Activa la gestión del régimen agrícola y la entrada de pesos de compra.
  RegistrarParametro('Impuestos', 'appUsarReagp',
    'Usar el régimen especial de agricultura, ganadería y pesca (REAGP)',
    tpBoolean, 'False');

  // --- Tarifas ---
  // Modo compartido por sesiones y la calculadora de tarifas.
  RegistrarParametro('Tarifas', PARAMETRO_MARGEN_TARIFAS_COEFICIENTE,
    'Cálculo del precio de venta por defecto en sesiones y tarifas',
    tpString, MODO_CALCULO_PRECIO_COEFICIENTE);

  // --- Seguridad ---
  // Restringe las consultas de documentos y operaciones (facturas,
  // albaranes, pedidos, compras, cajas...) a la empresa/almacén/caja por
  // defecto del usuario (fza_usuarios). Lo consumen inLibFiltroUsuario y
  // las precargas de los Mto; los administradores quedan exentos y solo
  // ellos pueden editarlo (véase UsuarioPuedeEditarParametro).
  RegistrarParametro('Seguridad', 'appRestringirEmpAlmCaja',
    'Restringir consultas de documentos y operaciones a la ' +
    'empresa/almacén/caja del usuario (las existencias se ven de todas)',
    tpBoolean, 'False');
  // FZ-ISSUE-2216: para el grupo o el usuario de la central.
  RegistrarParametro('Seguridad', 'appRestringirSoloEmpresa',
    'Con las consultas restringidas, ver todos los almacenes y cajas de ' +
    'la empresa del usuario (para la central)',
    tpBoolean, 'False');

  // --- Base de datos ---
  // Motor del servidor: los scripts y el modelo de las actualizaciones
  // vienen para MariaDB 12.13 y, con otro, se convierten antes de
  // aplicarlos (inLibMotorBaseDatos).
  RegistrarParametro('Base de datos', PARAMETRO_MOTOR_BASE_DATOS,
    'Motor de la base de datos: mariadb1213, mariadb1014 o mysql8041',
    tpString, MOTOR_BASE_DATOS_MARIADB1213);

  // --- Verifactu ---
  InicializarParametrosVerifactu;

  // --- Log --- (los 4 switches de depuración y traza, agrupados)
  // Modo debug general: activa LogPerf (cronómetros) y detalles MySQL en
  // el popup de error de conUniError. Implica también el modo SQL.
  RegistrarParametro('Log', 'appModoDebug',
    'Modo debug (cronómetros LogPerf + trazado SQL + detalles MySQL)',
    tpBoolean, 'False');
  // Modo debug SQL aislado: enciende UniSQLMonitor y traza cada sentencia
  // al log y al monitor en pantalla.
  RegistrarParametro('Log', 'appModoDebugSQL',
    'Modo debug SQL (traza todas las sentencias en el log)',
    tpBoolean, 'False');
  // Log SQL fino: registra cada consulta con tiempo de ejecución, filas
  // (cuando se conocen) y éxito/fallo. Los valores reales de :param se
  // incluyen porque UniSQLMonitor los entrega ya sustituidos.
  RegistrarParametro('Log', 'appLogSQL',
    'Log SQL (consultas, tiempo de ejecución, filas y parámetros)',
    tpBoolean, 'False');
  // Log avanzado: registra eventos de usuario significativos (apertura
  // / cierre de formularios, inserciones, modificaciones).
  RegistrarParametro('Log', 'appLogAvanzado',
    'Log avanzado (eventos de usuario: unidad, objeto, evento)',
    tpBoolean, 'False');

  Inicializar(AUsuario, AGrupo);
end;

procedure TParametrosAplicacion.DespuesDeRecargar;
begin
  ReleerParametrosInstalacion(['appListasRegalos',
    'appPrestaShopClaveListasRegalos', 'appPrestaShopUrl']);
  // F-LOTEC-016: los movimientos de almacén solo usan el lote con los
  // interruptores encendidos.
  PublicarActivacionVigente(TActivacionTrazabilidad.Leer(Self));
  FRegistroLog.AplicarModosDepuracion(
    Self as IParametrosAplicacion);
  PrepararDeteccionImpresora;
end;

procedure TParametrosAplicacion.PrepararDeteccionImpresora;
begin
  FDetectorImpresora.Preparar(
    Trim(GetString(cParametroImpresoraDocumentos, '')),
    Format('Documentos_%s.cache', [UsuarioRecargado]),
    SegundosEsperaDeteccionImpresora);
end;

function TParametrosAplicacion.SegundosEsperaDeteccionImpresora:
  Integer;
begin
  Result := LimitarEsperaDeteccionImpresora(
    GetInt(cParametroEsperaDeteccionImpresoraDocumentos, 5));
end;

function TParametrosAplicacion.ImpresoraDocumentos: string;
begin
  Result := FDetectorImpresora.ValorActual;
  try
    FDetectorImpresora.IniciarDeteccion;
  except
    on E: Exception do
      InformarFalloSecundarioEnDepurador(
        'inLibAppParam.ImpresoraDocumentos.IniciarDeteccion', E);
  end;
end;

function IntervaloParametroAplicacion(const ANombre: string;
  out AMinimo, AMaximo: Integer): Boolean;
begin
  Result := True;
  AMinimo := 0;
  AMaximo := 0;
  if SameText(ANombre, PARAMETRO_EDITOR_TAMANO_FUENTE) then
  begin
    AMinimo := EDITOR_TAMANO_FUENTE_MINIMO;
    AMaximo := EDITOR_TAMANO_FUENTE_MAXIMO;
  end
  else if SameText(ANombre, PARAMETRO_EDITOR_TABULACION) then
  begin
    AMinimo := EDITOR_TABULACION_MINIMA;
    AMaximo := EDITOR_TABULACION_MAXIMA;
  end
  else if SameText(ANombre, PARAMETRO_EDITOR_GUIA) then
    AMaximo := EDITOR_GUIA_MAXIMA
  else if SameText(ANombre,
    cParametroEsperaDeteccionImpresoraDocumentos) then
    AMaximo := cMaximoEsperaDeteccionImpresoraSegundos
  else if SameText(ANombre, 'appPrestaShopSegundosCiclo') then
  begin
    AMinimo := PRESTASHOP_SEGUNDOS_CICLO_MINIMO;
    AMaximo := PRESTASHOP_SEGUNDOS_CICLO_MAXIMO;
  end
  else if SameText(ANombre, 'appPrestaShopHorasBarrido') then
  begin
    AMinimo := 1;
    AMaximo := 720;
  end
  else if MatchText(ANombre, [
    'appPrestaShopIdTienda', 'appPrestaShopIdIdioma',
    'appPrestaShopIdCategoriaRaiz', 'appPrestaShopMaxIntentos']) then
  begin
    AMinimo := 1;
    AMaximo := MaxInt;
  end
  else if MatchText(ANombre, [
    'appVerifactuMaxIntentos', 'appSiiDiasAvisoPlazo',
    'appCaducidadDiasAviso', 'appPrestaShopReglaIvaNormal',
    'appPrestaShopReglaIvaReducido', 'appPrestaShopReglaIvaSuperreducido',
    'appPrestaShopReglaIvaExento', 'appPrestaShopNivelesFamiliaAlta',
    'appNumAtributosFoto', 'appVentasWsMaxIntentos']) then
    AMaximo := MaxInt
  else
    Result := False;
end;

function FechaDeclaracionValida(const ATexto: string): Boolean;
var
  Fecha: TDateTime;
  Formato: TFormatSettings;
begin
  Formato := TFormatSettings.Invariant;
  Formato.ShortDateFormat := 'dd/mm/yyyy';
  Formato.DateSeparator := '/';
  Result := (ATexto = '') or
    ((Length(ATexto.Split(['/'])) = 3) and
     TryStrToDate(ATexto, Fecha, Formato));
  if not Result then
  begin
    Formato.ShortDateFormat := 'yyyy-mm-dd';
    Formato.DateSeparator := '-';
    Result := (Length(ATexto.Split(['-'])) = 3) and
      TryStrToDate(ATexto, Fecha, Formato);
  end;
end;

function ErrorTextoParametroAplicacion(
  const AValores: TValoresPerfilAppParam;
  const ARepositorio: IRepositorioAppParam): string;
var
  Cambio: TValorPerfilAppParam;
  Nombre, Valor: string;
begin
  Result := '';
  for Cambio in AValores do
    if Result = '' then
    begin
      Nombre := Cambio.Subclave;
      Valor := Trim(Cambio.Valor);
      if SameText(Nombre, 'appVerifactuDescripcionOpe') and
         (Valor = '') then
        Result := SErrorDescripcionOperacionVacia
      else if SameText(Nombre, 'appVerifactuEntorno') and
         not MatchText(Valor, ['PRE', 'PRO']) then
        Result := SErrorEntornoVerifactu
      else if SameText(Nombre, 'appSiiTipoOperacionDefecto') and
         not MatchText(Valor, ['Entrega', 'PrestacionServicios']) then
        Result := SErrorOperacionSii
      else if SameText(Nombre, 'appVerifactuDeclaracionFecha') and
         not FechaDeclaracionValida(Valor) then
        Result := SErrorFechaDeclaracion
      else if SameText(Nombre, 'appPrestaShopTarifa') and
         not MatchText(Valor, ARepositorio.ListarTarifas) then
        Result := SErrorTarifaPrestaShop
      else if SameText(Nombre, 'appPrestaShopEmpresa') and
         not ARepositorio.EmpresaActiva(Valor) then
        Result := SErrorEmpresaPrestaShop
      else if SameText(Nombre, 'appFormatoHojaCalculo') and
         not MatchText(Valor, ['xlsx', 'xls']) then
        Result := SErrorFormatoHojaCalculo
      else if SameText(Nombre, 'appMargenMinimoTraspasos') and
         not EscalaMargenValida(Valor) then
        Result := SErrorMargenTraspasos;
    end;
end;

function RutaHistoricoCaja(const ARuta: string): string;
begin
  Result := ARuta;
  // Conservar el acceso a históricos existentes y rutas personalizadas.
  if SameText(ARuta, '$(LOCALAPPDATA)\factuzam\tickets') and
     not DirectoryExists(ExpandPathTokens(ARuta)) then
    Result := RUTA_TICKETS;
end;

function TParametrosAplicacion.GetPath(const ANombre: string): string;
begin
  Result := GetString(ANombre);
  if SameText(ANombre, 'appDirHistoricoCaja') then
    Result := RutaHistoricoCaja(Result);
  Result := ExpandPathTokens(Result);
end;

function CrearParametrosAplicacion(
  const APerfilesLectura: ILectorPerfilesUsuario;
  const ACachePerfiles: ICachePerfilesUsuario;
  const ARegistroLog: IRegistroLog;
  const AUsuario, AGrupo: string
): TServiciosParametrosAplicacion;
var
  Parametros: TParametrosAplicacion;
begin
  Parametros := TParametrosAplicacion.Create(
    APerfilesLectura,
    ACachePerfiles,
    ARegistroLog);
  // Los contratos gobiernan la vida del objeto antes de inicializar.
  Result.Lectura := Parametros;
  Result.Edicion := Parametros;
  Result.GestorLicencia := Parametros;
  Parametros.InicializarParametrosApp(AUsuario, AGrupo);
end;

end.
