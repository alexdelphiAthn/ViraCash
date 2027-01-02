{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataFacturasCompra                                        }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       22/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de facturas de compra. La factura genera asiento, pero no     }
{    mueve stock: la entrada ya se produjo al cerrar el albaran de compra.     }
{    Su codigo de contador y serie se obtiene de la configuracion documental.  }
{******************************************************************************}
unit UniDataFacturasCompra;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, System.Variants,
  System.Generics.Collections,
  Vcl.ComCtrls, cxListView,
  Data.DB, MemDS, DBAccess, Uni,
  frxClass, frxDBSet,
  UniDataGen, UniDataArticulos, inLibUser, inLibLotesLineaDocumento;

type
  TAdjuntoFacturaCompra = record
    Id: string;
    Nombre: string;
  end;

const
  FILTRO_ADJUNTOS_COMPRA = 'PDF e imágenes|*.pdf;*.png;*.jpg;*.jpeg;' +
    '*.tif;*.tiff;*.bmp';

type
  // FZ-ISSUE-168: otra factura del mismo proveedor con el mismo documento.
  TFacturaCompraRepetida = record
    Serie: string;
    Numero: string;
    Fecha: TDateTime;
  end;
  TDecisionFacturaCompraRepetida = (dfrRegistrar, dfrAbrirExistente,
    dfrCancelar);
  // La pantalla decide; sin manejador (procesos sin interfaz) se registra.
  TConfirmarFacturaCompraRepetida = reference to function(
    const ADocumento, AProveedor: string;
    const AExistente: TFacturaCompraRepetida): TDecisionFacturaCompraRepetida;

  TdmFacturasCompra = class(TdmBase)
    unqryFacturasCompraLineas: TUniQuery;
    dsFacturasCompraLineas:    TDataSource;
    unqryEfectos:              TUniQuery;
    dsEfectos:                 TDataSource;
    unqryEmpDataFacc:           TUniQuery;
    unqryPrvDataFacc:           TUniQuery;
    dsPrvDataFacc:              TDataSource;
    unqryArtDataLinFacc:        TUniQuery;
    unqrySkusFacc:              TUniQuery;
    unqryFormasPago:            TUniQuery;
    dsFormasPago:               TDataSource;
    unqryAlmacenesFacc:         TUniQuery;
    dsAlmacenesFacc:            TDataSource;
    unstrdprcGetContadorFacc:   TUniStoredProc;
    // Definicion de atributos del articulo padre (para columnas
    // dinamicas ATTR1..ATTR5 en modo "atributo por columna").
    unqryDefArticuloFacc:       TUniQuery;
    // Datasets para impresion del factura via FastReport. Mismo patron
    // que TdmComprasSesiones (unqry*Print -> ds*Print -> fxds*). El
    // .fr3 embebido en el modal inMtoModalImpFacCompra.dfm los
    // referencia por UserName ('Factura', 'LineasFactura').
    unqryCabFaccPrint:          TUniQuery;
    dsCabFaccPrint:             TDataSource;
    fxdsCabFacc:                TfrxDBDataset;
    unqryLinFaccPrint:          TUniQuery;
    dsLinFaccPrint:             TDataSource;
    fxdsLinFacc:                TfrxDBDataset;
    unqryGuiasFaccPrint:        TUniQuery;
    dsGuiasFaccPrint:           TDataSource;
    fxdsGuiasFacc:              TfrxDBDataset;
    // Lineas "planas" (una fila por SKU sin pivotar por talla) para el
    // formato vertical estilo factura.
    unqryLinFaccSkuPrint:       TUniQuery;
    dsLinFaccSkuPrint:          TDataSource;
    fxdsLinFaccSku:             TfrxDBDataset;
    procedure DataModuleCreate(Sender: TObject);
    procedure DataModuleDestroy(Sender: TObject);
    procedure unqryTablaGAfterInsert(DataSet: TDataSet);
    procedure ComprobarEdicionCabecera(DataSet: TDataSet);
    procedure ComprobarEdicionLineas(DataSet: TDataSet);
    procedure TrasBorrarLinea(DataSet: TDataSet);
    procedure ValidarBorradoLinea(DataSet: TDataSet);
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
    procedure unqryTablaGAfterPost(DataSet: TDataSet);
    procedure unqryTablaGBeforeDelete(DataSet: TDataSet);
    procedure unqryFacturasCompraLineasAfterInsert(DataSet: TDataSet);
    procedure unqryFacturasCompraLineasBeforePost(DataSet: TDataSet);
    procedure unqryFacturasCompraLineasBeforeDelete(DataSet: TDataSet);
    procedure unqryFacturasCompraLineasAfterPost(DataSet: TDataSet);
  private
    // Transicion de estado detectada en BeforePost. La aplicamos en
    // AfterPost para que la cabecera ya este guardada en BBDD cuando
    // generamos/revertimos los movimientos. Valores: 'CERRAR' (mov.
    // salida nueva), 'ABRIR' (revertir mov. existentes) o ''.
    FTransicionEstadoFacc: string;
    FEsCompraDirecta: Boolean;
    // Empresa para la que se propuso la serie del alta.
    FEmpresaSerieAlta: string;
    FProveedoresDirectosBusqueda: TUniQuery;
    // True mientras DesempaquetarAtributosLineas postea lineas: cambio
    // puramente descriptivo que NO debe disparar la logica fiscal ni
    // la sincronizacion de movimientos (cascada por linea al navegar).
    FDesempaquetandoAtributos: Boolean;
    FReabriendo: Boolean;
    // True mientras se graba la cabecera tras grabar una línea.
    FGrabandoTotalesTrasLinea: Boolean;
    // F-LOTEC-013: lote de las líneas (nil = como siempre).
    FLotesLineas: TLotesLineasDocumento;
    FEntradaPorTallas: Boolean;
    // FZ-ISSUE-752: pestaña «Movimientos» (se crea al pedirla).
    FCabeceraMaestra: TDataSource;
    FMovimientosFacc: TUniQuery;
    FDsMovimientosFacc: TDataSource;
    procedure AsignarCompraDirecta(AValor: Boolean);
    function SerieAlta(const AEmpresa: string): string;
    function MueveStockAlCerrar(DataSet: TDataSet): Boolean;
    procedure ValidarCierreConStock(DataSet: TDataSet);
    procedure AplicarTransicionStock(DataSet: TDataSet);
    procedure CancelarLineaVaciaDiferida;
    procedure AsignarNumeroLineaFacturaCompra(DataSet: TDataSet);
    function ObtenerSkusFacturaCsv(const ASerie, ANumero: string): string;
    procedure BloquearEmisorParaComprobarDuplicado(const AEmisor: TField);
    function BuscarDuplicadoEnConexion(AConexion: TUniConnection;
      const ACampoEmisor, AProveedor, ADocumento, ASerie, ANumero: string;
      out AExistente: TFacturaCompraRepetida): Boolean;
    procedure ComprobarDocumentoExternoRepetido(DataSet: TDataSet);
    procedure LineasDataChangeTotal(Sender: TObject; Field: TField);
    procedure GrabarTotalesCabeceraTrasLinea;
    procedure ExigirProveedorFactura(DataSet: TDataSet);
    procedure ValidarIdentidadFacturaCompra(ADataSet: TDataSet);
    procedure ExigirFacturaCompraAbiertaParaCambios(DataSet: TDataSet);
  protected
    function CabeceraBloqueadaPorEscrituraDetalle: Boolean; override;
    procedure DespuesConfirmarGuardadoDocumento(ADatos: TDataSet); override;
  public
    // FZ-ISSUE-168: la pantalla pregunta si la factura del proveedor ya
    // estaba registrada. Si decide abrir la existente, el Post se aborta y
    // FacturaRepetidaAAbrir indica cuál.
    OnConfirmarStock: TFunc<string, Boolean>;
    OnFacturaRepetida: TConfirmarFacturaCompraRepetida;
    FacturaRepetidaAAbrir: TFacturaCompraRepetida;
    destructor Destroy; override;
    procedure ConfigurarLotesLineas(
      const AConfig: TConfiguracionLotesLineas);
    property EntradaPorTallas: Boolean read FEntradaPorTallas
      write FEntradaPorTallas;
    property GrabandoTotalesTrasLinea: Boolean read FGrabandoTotalesTrasLinea;
    // Documento actual para el lote de las líneas (tipo FP).
    function DocumentoLotes: TDocumentoLineaLote;
    function BuscarFacturaCompraRepetida(
      const AProveedor, ADocumento, ASerieExcluida, ANumeroExcluido: string;
      out AExistente: TFacturaCompraRepetida): Boolean;
    function DatosBusquedaProveedoresDirectos: TDataSet;
    procedure ActualizarDatosEmisor;
    procedure CargarSeriesCompra(AElementos: TStrings);
    procedure ActualizarModalidadCompra;
    // FZ-ISSUE-745: en compras directas, la serie del proveedor se ve
    // desde que se elige, no solo al grabar.
    procedure ProponerSerieAlElegirProveedor;
    // En un alta, la serie sigue a la empresa (FZ-ISSUE-2593).
    procedure ProponerSerieAlElegirEmpresa;
    // Rótulo de un proveedor que existe pero no tiene facturación directa
    // (la lista de la pantalla solo trae los que sí); '' en otro caso.
    function TextoProveedorSinFacturacionDirecta(
      const ACodigo: string): string;
    property EsCompraDirecta: Boolean read FEsCompraDirecta
      write AsignarCompraDirecta;
    procedure GetCodigoAutoFacturaCompra;
    procedure CalcularTotalesFacturaCompra;
    procedure ValidarDescarteLineaSinArticulo(ALinea: TDataSet);
    procedure RefrescarAlmacenes(const ACodigoEmpresa: string);
    // Cierra (CERRADA) o reabre (ABIERTA) la factura enfocada, que no debe
    // estar en edición. Las validaciones del cierre están en BeforePost
    // (FZ-ISSUE-733).
    function FacturaActualSinEfectos: Boolean;
    function FacturaActualTieneNifImpresion: Boolean;
    // Con la factura abierta y sin cambios, prepara el NIF que le faltaba
    // si la ficha del proveedor ya lo tiene (FZ-ISSUE-2477).
    procedure CompletarNifProveedor;
    function PuedeCompletarNifProveedor: Boolean;
    function FacturaActualTieneEfectosBloqueados: Boolean;
    procedure CambiarEstadoFactura(ACerrar: Boolean);
    function FacturaGuardadaParaAdjuntos: Boolean;
    function ListarAdjuntos: TArray<TAdjuntoFacturaCompra>;
    procedure ArchivarAdjunto(const ARuta: string);
    procedure LeerAdjunto(const AId: string; ADestino: TStream);
    // FZ-ISSUE-752: movimientos FP de la factura enfocada, abiertos.
    function FuenteMovimientosFactura: TDataSource;
    procedure RefrescarMovimientosFactura;
    function CantidadTotalFactura: Double;
    // Contrato ColumnSKUcxGrid: desglosa el SKU ART/COLOR/TALLA en las
    // columnas reales ATTR1..5_VALOR_FACCLIN + NUM_ATRIBUTOS_FACCLIN
    // (idempotente por comparacion, mismo criterio que albaranes compra).
    procedure DesempaquetarAtributosLineas;
    function TieneTipoEfectoPagoActivo: Boolean;
    function NotaStockFactura: string;
    // Genera los efectos de pago de la factura activa segun su forma de pago
    // (PRC_EFEC_GENERAR_DESDE_FACTURA) y refresca la rejilla. Devuelve nº de
    // efectos generados, 0 si nada, -1 sin factura activa / error. Si se pasa
    // ACodEmpban estampa la cuenta de la empresa (cargo) en los efectos.
    function GenerarEfectos(const ACodEmpban: string = '';
                            const AIbanEmp: string = ''): Integer;
    // Cuenta de la empresa (cargo) por defecto del proveedor
    // (CODIGO_EMPBAN_PRV)
    // para pre-seleccionarla en el modal de seleccion de banco. '' si no tiene.
    function GetBancoDefectoProveedor(const ACodigoPrv: string): string;
    // Forma de pago por defecto del proveedor (CODIGO_FP_PRV). '' si no tiene.
    function GetFormaPagoDefectoProveedor(const ACodigoPrv: string): string;
    // Carga en la cabecera (FORMA_PAGO_FACC) la forma de pago del proveedor.
    // Se llama al cargar/cambiar el proveedor en la factura.
    procedure CargarFormaPagoProveedor(const ACodigoPrv: string);
    // Concilia un pago sobre un efecto y refresca la rejilla. Si es parcial,
    // la BBDD divide el efecto en pagado y pendiente.
    function RegistrarPagoEfecto(ANumEfecto: Integer; AFecha: TDateTime;
      AImporte: Double; const ATipo, AReferencia: string): Integer;
    // Abre unqryCabFaccPrint y unqryLinFaccPrint con los parametros
    // del factura a imprimir. Mismo nombre/firma que en sesiones.
    procedure PrepararPrint(const ASerie, ANumero: string);
    // Version SKU (lineas planas, sin pivote talla) para el modal
    // vertical estilo factura.
    procedure PrepararPrintSku(const ASerie, ANumero: string);
    // Carga en el listview los almacenes distintos que aparecen en las
    // lineas del factura (usado por el modal de pegatinas).
    procedure CargarAlmacenesDelFactura(const ASerie, ANumero: string;
                                         ALV: TObject);
    // Crea el dataset cdsEtiquetasArt del DM articulos filtrado a los
    // SKUs del factura. Reutiliza la query base de etiquetas anyadiendo
    // un WHERE por SKU IN (SELECT ... FROM facturas_compra_lineas).
    procedure CrearDataSetEtiquetasAlb(ADmArt: TObject;
                                        const ASerie, ANumero,
                                              ACodTarifa, AAlmacenesCsv: string;
                                        AFecha: TDateTime);
    procedure OpenTables;
    // Override: abre las queries detalle tras unqryTablaG. Llamada
    // desde TfrmMtoGen.AbrirTablaPrincipalAsync.
    // El form empuja su dsTablaG; el DM ya no usa GetOwnerForm.
    procedure AsignarMaestroCabecera(ADataSource: TDataSource); override;
    procedure AbrirDetalles; override;
  private
    // Conexion por la que salen la transaccion, los bloqueos y las
    // lecturas de la operacion: la misma que usan los datasets.
    function ConexionEscritura: TUniConnection;
    procedure AsignarClaveAdjunto(AConsulta: TUniQuery);
    procedure BloquearFacturaParaAdjuntos(const ASerie, ANumero: string);
  end;

implementation

uses
  UniDataArticulosAtributosRepositorio,
  UniDataProveedoresTexto,
  UniDataReposicionAutomatica, UniDataCodigosBarrasLote,
  inLibLineaSku,
  inLibValoresAutomaticos, UniDataValoresAutomaticosRepositorio,
  inLibContadorLineas, inLibDatasets,
  UniDataContadorLineasRepositorio,
  System.Diagnostics, System.UITypes,
  UniDataAperturaConsultas,
  inLibComprasImpuestos, UniDataImpuestosRepositorio,
  inLibData, UniDataAlmacenesEmpresaRepositorio,
  inLibArticulosValidadorIntf,
  UniDataArticulosValidadorRepositorio,
  inLibMsgCompras, inLibDocumento, inLibDocumentoIntf,
  UniDataDatosProveedorDocumento, UniDataComprasDirectas,
  UniDataComprasAgricultores,
  inLibComprasDirectas, UniDataComprasDirectasFiscal, inLibErroresBBDD,
  inLibRedondeo, inLibVerifactu, inLibTrazabilidad,
  UniDataEfectosCompraGeneracion,
  UniDataFacturasCompraMovimientos, UniDataPedidosCompraPendientes,
  UniDataInformeDocumento, inLibConexionesIntf, inLibFiltroUsuario,
  System.StrUtils;

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

function TdmFacturasCompra.ConexionEscritura: TUniConnection;
begin
  // Cada ventana de mantenimiento crea su propia conexion y reasigna a
  // ella los datasets (TdmBase.ReasignarConexion). La transaccion, los
  // SELECT ... FOR UPDATE y las lecturas de la operacion tienen que ir
  // por esa misma conexion: si salen por la conexion compartida, el
  // UPDATE del dataset acaba esperando un bloqueo que retiene el propio
  // programa desde otra conexion (MariaDB 1205, lock wait timeout).
  Result := nil;
  if Assigned(unqryTablaG) then
    Result := unqryTablaG.Connection;
  if not Assigned(Result) then
    Result := ConexionPrincipal;
end;

procedure TdmFacturasCompra.DespuesConfirmarGuardadoDocumento(
  ADatos: TDataSet);
begin
  inherited;
  if (ADatos = unqryFacturasCompraLineas) and
     not FDesempaquetandoAtributos then
    AnotarGuardadoInmediatoLinea;
end;

procedure TdmFacturasCompra.DataModuleCreate(Sender: TObject);
begin
  inherited;
  ConfigurarCabeceraDocumento('fza_facturas_compra',
    'SERIE_FACC;NUMERO_FACC', True, True);
  ConfigurarDetalleDocumento(unqryFacturasCompraLineas,
    'fza_facturas_compra_lineas',
    'SERIE_FACC_FACCLIN;NUMERO_FACC_FACCLIN;LINEA_FACCLIN', True);
  // FZ-ISSUE-154: el borrado de la cabecera, todo o nada.
  unqryTablaG.AfterDelete := ConfirmarBorradoTransaccional;
  unqryTablaG.OnDeleteError := ErrorBorradoTransaccional;
  unqryTablaG.Connection                := ConexionPrincipal;
  unqryTablaG.KeyFields                 := 'NUMERO_FACC;SERIE_FACC';
  unqryTablaG.SQLDelete.Text            :=
    'DELETE FROM fza_facturas_compra ' + sLineBreak +
    'WHERE NUMERO_FACC = :Old_NUMERO_FACC ' + sLineBreak +
    '  AND SERIE_FACC = :Old_SERIE_FACC';
  // La consulta de cabecera incluye alias que no existen en la tabla base.
  unqryTablaG.SQLRefresh.Text := InyectarFiltroSql(unqryTablaG.SQL.Text,
    ' AND F.SERIE_FACC = :SERIE_FACC AND F.NUMERO_FACC = :NUMERO_FACC');
  unqryFacturasCompraLineas.Connection := ConexionPrincipal;
  unqryEmpDataFacc.Connection           := ConexionPrincipal;
  unqryPrvDataFacc.Connection           := ConexionPrincipal;
  // Lookup completo de proveedores (NOMBRE_PRV + RAZON_SOCIAL_PRV) para
  // el rotulo resuelto de la cabecera y para el combo de busqueda
  // incremental por codigo (cbbCODIGO_PRV_FACC). Se abre una vez y se
  // recorre con Locate; no depende del proveedor de la factura en
  // pantalla.
  unqryPrvDataFacc.SQL.Text := SqlLookupProveedores;
  unqryPrvDataFacc.Open;
  unqryArtDataLinFacc.Connection        := ConexionPrincipal;
  unqrySkusFacc.Connection              := ConexionPrincipal;
  unqryFormasPago.Connection            := ConexionPrincipal;
  unqryAlmacenesFacc.Connection         := ConexionPrincipal;
  unstrdprcGetContadorFacc.Connection   := ConexionPrincipal;
  unqryDefArticuloFacc.Connection       := ConexionPrincipal;
  unqryEfectos.Connection := ConexionPrincipal;
  unqryFacturasCompraLineas.BeforeDelete :=
    unqryFacturasCompraLineasBeforeDelete;
  VigilarTotalMaximoLinea(unqryFacturasCompraLineas, 'TOTAL_FACCLIN');
  dsFacturasCompraLineas.OnDataChange := LineasDataChangeTotal;
end;

// FZ-ISSUE-745: el total de la línea se ve al cambiar cantidad o precio,
// no solo al grabarla. El BeforePost lo vuelve a calcular igual.
procedure TdmFacturasCompra.LineasDataChangeTotal(Sender: TObject;
  Field: TField);
begin
  ActualizarImporteLineaCompra(Field, 'FACCLIN');
end;

// Master-detail server-side: el WHERE del SQL toma los valores de
// dsTablaG (master), evitando descargar fza_facturas_compra_lineas
// entera y filtrar en cliente.
procedure TdmFacturasCompra.AsignarMaestroCabecera(
  ADataSource: TDataSource);
begin
  inherited;
  unqryFacturasCompraLineas.MasterSource := ADataSource;
  unqryEfectos.MasterSource := ADataSource;
  FCabeceraMaestra := ADataSource;
  if Assigned(FMovimientosFacc) then
    FMovimientosFacc.MasterSource := ADataSource;
end;

function TdmFacturasCompra.FuenteMovimientosFactura: TDataSource;
begin
  if not Assigned(FMovimientosFacc) then
  begin
    FMovimientosFacc := TUniQuery.Create(Self);
    FMovimientosFacc.ReadOnly := True;
    FMovimientosFacc.SQL.Text := SqlMovimientosFacturaCompra;
    // Parámetros con el nombre de los campos de la cabecera: UniDAC los
    // rellena desde el maestro al cambiar de factura. Sin DetailFields:
    // UniDAC los busca como campos del detalle («campo desconocido»).
    FMovimientosFacc.MasterFields := 'SERIE_FACC;NUMERO_FACC';
    FDsMovimientosFacc := TDataSource.Create(Self);
    FDsMovimientosFacc.DataSet := FMovimientosFacc;
  end;
  FMovimientosFacc.Connection := ConexionEscritura;
  FMovimientosFacc.MasterSource := FCabeceraMaestra;
  if not FMovimientosFacc.Active then
    FMovimientosFacc.Open;
  Result := FDsMovimientosFacc;
end;

procedure TdmFacturasCompra.RefrescarMovimientosFactura;
begin
  if Assigned(FMovimientosFacc) and FMovimientosFacc.Active then
  begin
    FMovimientosFacc.Close;
    FMovimientosFacc.Open;
  end;
end;

procedure TdmFacturasCompra.DataModuleDestroy(Sender: TObject);
begin
  TThread.RemoveQueuedEvents(CancelarLineaVaciaDiferida);
  if Assigned(unqryFacturasCompraLineas) and
     unqryFacturasCompraLineas.Active then
    unqryFacturasCompraLineas.Close;
  if Assigned(unqryFormasPago) and unqryFormasPago.Active then
    unqryFormasPago.Close;
  if Assigned(unqryAlmacenesFacc) and unqryAlmacenesFacc.Active then
    unqryAlmacenesFacc.Close;
  inherited;
end;

function LineaFacturaCompraConDatos(Linea: TDataSet): Boolean;
begin
  // Las filas nuevas se inicializan con una unidad.
  Result := (Linea.State = dsEdit) or
    (Trim(Linea.FieldByName('DESCRIPCION_ARTICULO_FACCLIN').AsString)
      <> '') or
    (Linea.FieldByName('PRECIO_COMPRA_SIVA_ARTICULO_FACCLIN').AsFloat
      <> 0) or
    (Linea.FieldByName('CANTIDAD_FACCLIN').AsFloat <> 1);
end;

procedure TdmFacturasCompra.ValidarDescarteLineaSinArticulo(
  ALinea: TDataSet);
begin
  // El pivote de tallas usa un dataset auxiliar, no una línea FACCLIN.
  if ALinea = unqryFacturasCompraLineas then
  begin
    TThread.RemoveQueuedEvents(CancelarLineaVaciaDiferida);
    if LineaFacturaCompraConDatos(ALinea) then
      raise ECampoObligatorioBBDD.Create('CODIGO_ART_FACCLIN',
        SArticuloNecesarioFacturaCompra);
  end;
end;

procedure TdmFacturasCompra.CancelarLineaVaciaDiferida;
var
  oArticulo, oSku: TField;
begin
  if not (csDestroying in ComponentState) and
     Assigned(unqryFacturasCompraLineas) and
     unqryFacturasCompraLineas.Active and
     (unqryFacturasCompraLineas.State in dsEditModes) then
  begin
    oArticulo := unqryFacturasCompraLineas.FindField(
      'CODIGO_ART_FACCLIN');
    oSku := unqryFacturasCompraLineas.FindField(
      'CODIGO_UNIDAD_FACCLIN');
    if (oArticulo <> nil) and (oSku <> nil) and
       (Trim(oArticulo.AsString) = '') and
       (Trim(oSku.AsString) = '') and
       not LineaFacturaCompraConDatos(unqryFacturasCompraLineas) then
      unqryFacturasCompraLineas.Cancel;
  end;
end;

procedure TdmFacturasCompra.OpenTables;
begin
  // Delegamos en AbrirDetalles para unificar logging y cronometro.
  AbrirDetalles;
end;

procedure TdmFacturasCompra.AbrirDetalles;
const
  TAG = 'FacturasCompra.AbrirDetalles';
var
  sw: TStopwatch;
begin
  inherited;
  sw := TStopwatch.StartNew;
  RefrescarAlmacenes('');
  AbrirConsultaConTiempo(
    unqryFacturasCompraLineas, TAG, 'unqryFacturasCompraLineas',
    RegistroLog);
  AbrirConsultaConTiempo(
    unqryEfectos, TAG, 'unqryEfectos', RegistroLog);
  AbrirConsultaConTiempo(
    unqryFormasPago, TAG, 'unqryFormasPago', RegistroLog);
  RegistroLog.RegistrarRendimiento(TAG, 'TOTAL', sw.ElapsedMilliseconds);
end;

procedure TdmFacturasCompra.RefrescarAlmacenes(
  const ACodigoEmpresa: string);
var
  sEmpresa: string;
begin
  sEmpresa := Trim(ACodigoEmpresa);
  if (sEmpresa = '') and unqryTablaG.Active and
     (not unqryTablaG.IsEmpty) then
    sEmpresa := Trim(unqryTablaG.FieldByName('CODIGO_EMP_FACC').AsString);
  if sEmpresa = '' then
    sEmpresa := Trim(UbicacionSesion.Empresa);
  if (not unqryAlmacenesFacc.Active) or
     (not SameText(unqryAlmacenesFacc.ParamByName('EMPRESA').AsString,
                   sEmpresa)) then
  begin
    unqryAlmacenesFacc.Close;
    unqryAlmacenesFacc.ParamByName('EMPRESA').AsString := sEmpresa;
    unqryAlmacenesFacc.Open;
  end;
  if unqryTablaG.Active and
     (unqryTablaG.State in [dsInsert, dsEdit]) then
    AjustarEmpresaAlmacenDataSet(unqryTablaG.Connection, unqryTablaG,
      'CODIGO_EMP_FACC', 'CODIGO_ALM_FACC');
end;

function TdmFacturasCompra.NotaStockFactura: string;
var
  Consulta: TUniQuery;
  Origenes: string;
begin
  Result := '';
  if unqryTablaG.Active and not unqryTablaG.IsEmpty and
     not MueveStockAlCerrar(unqryTablaG) then
  begin
    Result := SNotaCompraSinStock;
    if unqryTablaG.State <> dsInsert then
    begin
      Consulta := TUniQuery.Create(nil);
      try
        Consulta.Connection := ConexionEscritura;
        Consulta.SQL.Text :=
          'SELECT GROUP_CONCAT(DISTINCT CONCAT(SERIE_ALBC_FACCLIN, ' +
          '''/'', NUMERO_ALBC_FACCLIN) SEPARATOR '', '') ' +
          'FROM fza_facturas_compra_lineas ' +
          'WHERE SERIE_FACC_FACCLIN = :S AND NUMERO_FACC_FACCLIN = :N ' +
          'AND NUMERO_ALBC_FACCLIN NOT IN ('''', ''0'')';
        Consulta.ParamByName('S').AsString :=
          unqryTablaG.FieldByName('SERIE_FACC').AsString;
        Consulta.ParamByName('N').AsString :=
          unqryTablaG.FieldByName('NUMERO_FACC').AsString;
        Consulta.Open;
        Origenes := Consulta.Fields[0].AsString;
        if Origenes <> '' then
          Result := Result + sLineBreak + Format(SAlbaranesDeFactura,
            [Origenes]);
      finally
        Consulta.Free;
      end;
    end;
  end;
end;

function TdmFacturasCompra.TieneTipoEfectoPagoActivo: Boolean;
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := ConexionEscritura;
    Consulta.SQL.Text :=
      'SELECT 1 FROM fza_formas_pago FP ' +
      'JOIN fza_tipos_efecto TE ON TE.CODIGO_TEFE = CASE ' +
      'WHEN FP.ESCONTADO_FORMA_PAGO_FP = ''S'' THEN ''CONTADO'' ' +
      'ELSE NULLIF(TRIM(FP.CODIGO_TEFE_FP), '''') END ' +
      'AND TE.ESACTIVO_TEFE = ''S'' ' +
      'WHERE FP.CODIGO_FP_FP = :FORMA_PAGO';
    Consulta.ParamByName('FORMA_PAGO').AsString :=
      unqryTablaG.FieldByName('FORMA_PAGO_FACC').AsString;
    Consulta.Open;
    Result := not Consulta.IsEmpty;
  finally
    FreeAndNil(Consulta);
  end;
end;

function TdmFacturasCompra.GenerarEfectos(const ACodEmpban: string = '';
                                          const AIbanEmp: string = ''): Integer;
var
  sSerie, sNumero: string;
begin
  Result := -1;
  if (unqryTablaG <> nil) and unqryTablaG.Active and
     (not unqryTablaG.IsEmpty) then
  begin
    // El SP lee de BBDD: aseguramos la cabecera grabada antes de generar.
    if unqryTablaG.State in [dsEdit, dsInsert] then
    begin
      CalcularTotalesFacturaCompra;
      unqryTablaG.Post;
    end;
    sSerie  := unqryTablaG.FieldByName('SERIE_FACC').AsString;
    sNumero := unqryTablaG.FieldByName('NUMERO_FACC').AsString;
    Result := GenerarEfectosFacturaCompraUniDAC(ConexionEscritura, sSerie,
      sNumero, IdentidadSesion.Usuario, ACodEmpban, AIbanEmp);
    // Refrescar la rejilla de efectos.
    if Assigned(unqryEfectos) then
    begin
      unqryEfectos.Close;
      unqryEfectos.Open;
    end;
  end;
end;

function TdmFacturasCompra.GetBancoDefectoProveedor(
  const ACodigoPrv: string): string;
var
  q: TUniQuery;
begin
  Result := '';
  if ACodigoPrv <> '' then
  begin
    q := TUniQuery.Create(nil);
    try
      q.Connection := ConexionEscritura;
      if CampoEmisorCompra(unqryTablaG) = 'CODIGO_CLI_FACC' then
        q.SQL.Text := 'SELECT CODIGO_EMPBAN_CLI AS CODIGO_EMPBAN_PRV ' +
          'FROM fza_clientes WHERE CODIGO_CLI_CLI=:prv'
      else
        q.SQL.Text := 'SELECT CODIGO_EMPBAN_PRV ' +
          'FROM fza_proveedores WHERE CODIGO_PRV_PRV=:prv';
      q.ParamByName('prv').AsString := ACodigoPrv;
      q.Open;
      if not q.IsEmpty then
        Result := q.FieldByName('CODIGO_EMPBAN_PRV').AsString;
    finally
      FreeAndNil(q);
    end;
  end;
end;

function TdmFacturasCompra.GetFormaPagoDefectoProveedor(
  const ACodigoPrv: string): string;
var
  q: TUniQuery;
begin
  Result := '';
  if (ACodigoPrv <> '') and (ACodigoPrv <> '0') then
  begin
    q := TUniQuery.Create(nil);
    try
      q.Connection := ConexionEscritura;
      if CampoEmisorCompra(unqryTablaG) = 'CODIGO_CLI_FACC' then
        q.SQL.Text := 'SELECT CODIGO_FP_CLI AS CODIGO_FP_PRV ' +
          'FROM fza_clientes WHERE CODIGO_CLI_CLI=:prv'
      else
        q.SQL.Text := 'SELECT CODIGO_FP_PRV ' +
          'FROM fza_proveedores WHERE CODIGO_PRV_PRV=:prv';
      q.ParamByName('prv').AsString := ACodigoPrv;
      q.Open;
      if not q.IsEmpty then
        Result := q.FieldByName('CODIGO_FP_PRV').AsString;
    finally
      FreeAndNil(q);
    end;
  end;
end;

procedure TdmFacturasCompra.CargarFormaPagoProveedor(
  const ACodigoPrv: string);
var
  sFp: string;
  CodigoAnterior: string;
begin
  if unqryTablaG.State in [dsEdit, dsInsert] then
  begin
    if EsReciboAgricola(unqryTablaG) then
      unqryTablaG.FieldByName(
        'ESIVA_EXENTO_INTRACOMUNITARIO_FACC').AsString := 'N'
    else if unqryTablaG.FindField(
      'ESIVA_EXENTO_INTRACOMUNITARIO_FACC') <> nil then
      unqryTablaG.FieldByName('ESIVA_EXENTO_INTRACOMUNITARIO_FACC').AsString :=
        ObtenerIvaExentoIntracomunitarioProveedor(
          CrearLecturasImpuestos(ConexionEscritura), ACodigoPrv);
    if (ACodigoPrv <> '') and (ACodigoPrv <> '0') then
    begin
      sFp := GetFormaPagoDefectoProveedor(ACodigoPrv);
      if sFp <> '' then
        unqryTablaG.FieldByName('FORMA_PAGO_FACC').AsString := sFp;
    end;
    CodigoAnterior := VarToStr(
      unqryTablaG.FieldByName(CampoEmisorCompra(unqryTablaG)).OldValue);
    if (CampoEmisorCompra(unqryTablaG) = 'CODIGO_PRV_FACC') and
       not SameText(ACodigoPrv, CodigoAnterior) then
      unqryTablaG.FieldByName('PORCENTAJE_RETENCION_FACC').AsCurrency :=
        RetencionDefectoProveedor(ConexionEscritura, ACodigoPrv);
    CalcularTotalesFacturaCompra;
  end;
end;

function TdmFacturasCompra.RegistrarPagoEfecto(ANumEfecto: Integer;
  AFecha: TDateTime; AImporte: Double;
  const ATipo, AReferencia: string): Integer;
var
  sp: TUniStoredProc;
  sSerie, sNumero: string;
begin
  Result := -1;
  if (unqryTablaG <> nil) and unqryTablaG.Active and
     (not unqryTablaG.IsEmpty) then
  begin
    sSerie  := unqryTablaG.FieldByName('SERIE_FACC').AsString;
    sNumero := unqryTablaG.FieldByName('NUMERO_FACC').AsString;
    sp := TUniStoredProc.Create(nil);
    try
      sp.Connection     := ConexionEscritura;
      sp.StoredProcName := 'PRC_EFEC_CONCILIAR_PAGO';
      sp.Params.Clear;
      sp.Params.CreateParam(ftString,  'p_SERIE',      ptInput);
      sp.Params.CreateParam(ftString,  'p_NUMERO',     ptInput);
      sp.Params.CreateParam(ftInteger, 'p_NUM_EFEC',   ptInput);
      sp.Params.CreateParam(ftDate,    'p_FECHA',      ptInput);
      sp.Params.CreateParam(ftFloat,   'p_IMPORTE',    ptInput);
      sp.Params.CreateParam(ftString,  'p_TIPO',       ptInput);
      sp.Params.CreateParam(ftString,  'p_REFERENCIA', ptInput);
      sp.Params.CreateParam(ftString,  'p_ENTIDAD',    ptInput);
      sp.Params.CreateParam(ftString,  'p_USUARIO',    ptInput);
      sp.Params.CreateParam(ftInteger, 'p_RESULTADO',  ptOutput);
      sp.ParamByName('p_SERIE').AsString      := sSerie;
      sp.ParamByName('p_NUMERO').AsString     := sNumero;
      sp.ParamByName('p_NUM_EFEC').AsInteger  := ANumEfecto;
      sp.ParamByName('p_FECHA').AsDateTime    := AFecha;
      sp.ParamByName('p_IMPORTE').AsFloat     := AImporte;
      sp.ParamByName('p_TIPO').AsString       := ATipo;
      sp.ParamByName('p_REFERENCIA').AsString := AReferencia;
      sp.ParamByName('p_ENTIDAD').AsString    := '';
      sp.ParamByName('p_USUARIO').AsString    := IdentidadSesion.Usuario;
      sp.ExecProc;
      Result := sp.ParamByName('p_RESULTADO').AsInteger;
    finally
      FreeAndNil(sp);
    end;
    if Assigned(unqryEfectos) then
    begin
      unqryEfectos.Close;
      unqryEfectos.Open;
    end;
  end;
end;

function TdmFacturasCompra.SerieAlta(const AEmpresa: string): string;
begin
  // Serie por defecto: buscar en fza_empresas_series para TIPO_DOC='FP'
  Result := ObtenerSerieDefecto(ConexionEscritura, AEmpresa,
    CrearConfiguracionDocumento(tdFactura, sdCompra).TipoContador);
  if Result = '' then
    Result := 'C1';
end;

procedure TdmFacturasCompra.ProponerSerieAlElegirEmpresa;
var
  oSeries: TStringList;
  sEmpresa: string;
begin
  if unqryTablaG.Active and (unqryTablaG.State = dsInsert) and
     (ModalidadCompra(unqryTablaG.FieldByName(
        'MODALIDAD_FACC').AsString) = mcdOrdinaria) then
  begin
    sEmpresa := Trim(unqryTablaG.FieldByName('CODIGO_EMP_FACC').AsString);
    if not SameText(sEmpresa, FEmpresaSerieAlta) then
    begin
      oSeries := TStringList.Create;
      try
        // La que ya sea de la empresa nueva se respeta.
        CargarSeriesCompra(oSeries);
        if oSeries.IndexOf(Trim(unqryTablaG.FieldByName(
             'SERIE_FACC').AsString)) < 0 then
          unqryTablaG.FieldByName('SERIE_FACC').AsString :=
            SerieAlta(sEmpresa);
      finally
        FreeAndNil(oSeries);
      end;
      FEmpresaSerieAlta := sEmpresa;
    end;
  end;
end;

procedure TdmFacturasCompra.unqryTablaGAfterInsert(DataSet: TDataSet);
  function FieldByName(const ANombre: string): TField;
  begin
    Result := unqryTablaG.FieldByName(ANombre);
  end;
  function FindField(const ANombre: string): TField;
  begin
    Result := unqryTablaG.FindField(ANombre);
  end;
begin
  inherited;
  DataSet.FieldByName('ESREPOSICION_AUTO_FACC').AsString := 'N';
  FieldByName('ESREPRESENTACION_FISCAL_FACC').AsString := 'N';
  // FZ-ISSUE-745: la fecha de registro contable solo la pide el SII.
  if SiiActivo(ParametrosApp) then
    FieldByName('FECHA_REGISTRO_CONTABLE_FACC').AsDateTime := Date;
  FieldByName('MODALIDAD_FACC').AsString := 'ORDINARIA';
  FieldByName('PORCENTAJE_COMPENSACION_FACC').AsCurrency := 0;
  FieldByName('TOTAL_COMPENSACION_FACC').AsCurrency := 0;
  FieldByName('ESACUERDO_AUTOFAC_FACC').AsString := 'N';
  // FZ-ISSUE-752: opcional; la ordinaria entra en stock por el albarán.
  if FindField('ESMUEVE_STOCK_FACC') <> nil then
    FieldByName('ESMUEVE_STOCK_FACC').AsString := 'N';
  if FEsCompraDirecta then
    FieldByName('MODALIDAD_FACC').AsString := 'AUTOFAC';
  FieldByName('NUMERO_FACC').AsString := '0';
    FEmpresaSerieAlta := Trim(UbicacionSesion.Empresa);
    FieldByName('SERIE_FACC').AsString := SerieAlta(FEmpresaSerieAlta);
    FieldByName('FECHA_FACC').AsDateTime := Date;
    if FindField('ESTADO_FACC') <> nil then
      FieldByName('ESTADO_FACC').AsString := 'ABIERTA';
    if Trim(UbicacionSesion.Empresa) <> '' then
      FieldByName('CODIGO_EMP_FACC').AsString := UbicacionSesion.Empresa
    else
      FieldByName('CODIGO_EMP_FACC').AsString := '0';
    FieldByName('CODIGO_PRV_FACC').AsString := '0';
    // FZ-ISSUE-745: el almacén de la ubicación, como los albaranes de
    // compra; sin él se tomaba el primero de la empresa (el de depósitos).
    if FindField('CODIGO_ALM_FACC') <> nil then
      FieldByName('CODIGO_ALM_FACC').AsString := AlmacenAltaDocumento;
    if FindField('ESPIVOTE_HORIZONTAL_FACC') <> nil then
      FieldByName('ESPIVOTE_HORIZONTAL_FACC').AsString := 'N';
    if FindField('ESIVA_EXENTO_INTRACOMUNITARIO_FACC') <> nil then
      FieldByName('ESIVA_EXENTO_INTRACOMUNITARIO_FACC').AsString := 'N';
    AplicarRecargoComprasEmpresa(
      CrearLecturasImpuestos(ConexionEscritura), unqryTablaG,
      'CODIGO_EMP_FACC', 'ESIVA_RECARGO_COMPRAS_FACC');
    AplicarPorcentajesIvaCompra(
      CrearLecturasImpuestos(ConexionEscritura), unqryTablaG,
      'FACC');
  if FEsCompraDirecta then
    ProponerSerieCompraDirecta(ConexionEscritura, unqryTablaG,
      IdentidadSesion.Usuario);
  RefrescarAlmacenes(FieldByName('CODIGO_EMP_FACC').AsString);
  FTransicionEstadoFacc := '';
end;

procedure TdmFacturasCompra.ProponerSerieAlElegirProveedor;
var
  sProveedor: string;
begin
  sProveedor := Trim(unqryTablaG.FieldByName(
    CampoEmisorCompra(unqryTablaG)).AsString);
  // Solo proveedores con facturación directa: la lista de la pantalla
  // directa viene filtrada. A otro no se le crea serie.
  if FEsCompraDirecta and
     (unqryTablaG.State in dsEditModes) and
     (sProveedor <> '') and (sProveedor <> '0') and
     unqryPrvDataFacc.Active and
     unqryPrvDataFacc.Locate('CODIGO_PRV_PRV', sProveedor, []) then
    ProponerSerieCompraDirecta(ConexionEscritura, unqryTablaG,
      IdentidadSesion.Usuario);
end;

function TdmFacturasCompra.TextoProveedorSinFacturacionDirecta(
  const ACodigo: string): string;
var
  oConsulta: TUniQuery;
begin
  Result := '';
  if FEsCompraDirecta and (Trim(ACodigo) <> '') and
     (Trim(ACodigo) <> '0') then
  begin
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := ConexionEscritura;
      oConsulta.SQL.Text :=
        'SELECT RAZON_SOCIAL_PRV FROM fza_proveedores ' +
        'WHERE CODIGO_PRV_PRV = :PROVEEDOR ' +
        'AND COALESCE(ESFACTURACION_DIRECTA_PRV, ''N'') <> ''S''';
      oConsulta.ParamByName('PROVEEDOR').AsString := Trim(ACodigo);
      oConsulta.Open;
      if not oConsulta.IsEmpty then
        Result := Format(SProveedorSinFacturacionDirecta,
          [Trim(ACodigo),
           oConsulta.FieldByName('RAZON_SOCIAL_PRV').AsString]);
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

procedure TdmFacturasCompra.ExigirProveedorFactura(DataSet: TDataSet);
var
  Proveedor: TField;
begin
  // Los recibos de agricultor identifican al emisor con CODIGO_CLI.
  if CampoEmisorCompra(DataSet) = 'CODIGO_PRV_FACC' then
  begin
    Proveedor := DataSet.FieldByName('CODIGO_PRV_FACC');
    if (Trim(Proveedor.AsString) = '') or
       (Trim(Proveedor.AsString) = '0') then
    begin
      Proveedor.FocusControl;
      raise ECampoObligatorioBBDD.Create(Proveedor.FieldName,
        SErrorFacturaCompraSinProveedor);
    end;
  end;
end;

procedure TdmFacturasCompra.ComprobarEdicionCabecera(DataSet: TDataSet);
begin
  if not FReabriendo and
     SameText(Trim(DataSet.FieldByName('ESTADO_FACC').AsString),
       'CERRADA') then
    raise EValidacionBBDD.Create(SErrorFacturaCompraCerradaModificada);
end;

procedure TdmFacturasCompra.ComprobarEdicionLineas(DataSet: TDataSet);
begin
  ComprobarEdicionCabecera(unqryTablaG);
end;

procedure TdmFacturasCompra.unqryTablaGBeforePost(DataSet: TDataSet);
var
  fCompensacion, fEstado: TField;
  oContador: TField;
  sEstadoNuevo, sEstadoAnterior: string;
  qChk: TUniQuery;
begin
  // El repositorio de numeracion es el unico escritor del contador.
  // Excluirlo del DML automatico impide que un Post de cabecera lo rebaje.
  if not FReabriendo then
    ExigirProveedorFactura(DataSet);
  oContador := DataSet.FindField('CONTADOR_LINEAS_FACC');
  if oContador <> nil then
  begin
    oContador.Required := False;
    oContador.ProviderFlags := [];
  end;
  inherited;
  if DataSet.State = dsInsert then
  begin
    if DataSet.FieldByName('TIPO_FACC').IsNull then
      DataSet.FieldByName('TIPO_FACC').AsString := 'NORMAL';
    DataSet.FieldByName('ESREPOSICION_AUTO_FACC').AsString := 'N';
    if EmpresaReposicionActiva(ConexionEscritura,
        DataSet.FieldByName('CODIGO_EMP_FACC').AsString) then
      DataSet.FieldByName('ESREPOSICION_AUTO_FACC').AsString := 'S';
  end;
  ExigirCompraSinRegistroFiscal(ConexionEscritura,
    DataSet.FieldByName('SERIE_FACC').AsString,
    DataSet.FieldByName('NUMERO_FACC').AsString);
  ValidarIdentidadFacturaCompra(DataSet);
  ExigirFacturaCompraAbiertaParaCambios(DataSet);
  if EsReciboAgricola(DataSet) then
  begin
    fCompensacion := DataSet.FieldByName('PORCENTAJE_COMPENSACION_FACC');
    if (DataSet.State = dsInsert) or
       (VarToStr(DataSet.FieldByName('MODALIDAD_FACC').OldValue) <> 'REAGP') or
       (VarToStr(fCompensacion.OldValue) = '') then
      CargarCompensacionDelCanalAgricola(ConexionEscritura, DataSet, 'FACC')
    else
    begin
      if DataSet.FieldByName('CODIGO_IVA_FACC').AsString <>
         VarToStr(DataSet.FieldByName('CODIGO_IVA_FACC').OldValue) then
        raise EValidacionBBDD.Create(SCanalAgricolaReciboGuardado);
      fCompensacion.Value := fCompensacion.OldValue;
    end;
    ValidarCompensacionCompraDirecta(DataSet);
  end;
  // Antes de numerar: si se cancela no se consume el contador.
  ComprobarDocumentoExternoRepetido(DataSet);
  if (DataSet.FindField('ESPIVOTE_HORIZONTAL_FACC') <> nil) and
     (Trim(DataSet.FieldByName('ESPIVOTE_HORIZONTAL_FACC').AsString) = '')
  then
    DataSet.FieldByName('ESPIVOTE_HORIZONTAL_FACC').AsString := 'N';
  // FZ-ISSUE-249: datos del proveedor en la cabecera, como los de empresa.
  if CampoEmisorCompra(DataSet) = 'CODIGO_CLI_FACC' then
  begin
    CopiarDatosAgricultorCompra(ConexionEscritura, DataSet);
    DataSet.FieldByName('CODIGO_PRV_FACC').Clear;
  end
  else
  begin
    if not EsReciboAgricola(DataSet) then
      DataSet.FieldByName('CODIGO_CLI_FACC').Clear;
    CopiarDatosProveedorDocumento(DataSet, 'FACC');
    CompletarNifProveedorDocumento(DataSet, 'FACC');
    if (DataSet.State = dsInsert) and
       DataSet.FieldByName('PORCENTAJE_RETENCION_FACC').IsNull then
      DataSet.FieldByName('PORCENTAJE_RETENCION_FACC').AsCurrency :=
        RetencionDefectoProveedor(ConexionEscritura,
          DataSet.FieldByName('CODIGO_PRV_FACC').AsString);
  end;
  CopiarDatosEmpresaDocumento(DataSet, 'FACC');
  if FEsCompraDirecta then
    ProponerSerieCompraDirecta(ConexionEscritura, DataSet,
      IdentidadSesion.Usuario);
  ValidarCompraDirecta(ConexionEscritura, DataSet,
    UbicacionSesion.Empresa, ParametrosApp);
  if (unqryTablaG.FieldByName('NUMERO_FACC').AsString = '0') or
     (unqryTablaG.FieldByName('NUMERO_FACC').AsString = '') then
    GetCodigoAutoFacturaCompra;
  AplicarPorcentajesIvaCompra(
    CrearLecturasImpuestos(ConexionEscritura), unqryTablaG,
    'FACC');
  CalcularTotalesFacturaCompra;
  // Deteccion de transicion de ESTADO_FACC. Solo aplica en modo Edit
  // (en Insert la factura nace ABIERTA y los movimientos los genera
  // un Edit posterior). Comparamos OldValue vs
  // valor actual; UniDAC garantiza que OldValue refleja el snapshot
  // previo al Edit. Guardamos la transicion para aplicarla en
  // AfterPost cuando la cabecera ya este persistida.
  FTransicionEstadoFacc := '';
  if unqryTablaG.State = dsEdit then
  begin
    fEstado := unqryTablaG.FindField('ESTADO_FACC');
    if fEstado <> nil then
    begin
      sEstadoNuevo := UpperCase(Trim(fEstado.AsString));
      sEstadoAnterior := UpperCase(Trim(VarToStr(fEstado.OldValue)));
      if sEstadoNuevo <> sEstadoAnterior then
      begin
        if (sEstadoAnterior = 'ABIERTA') and
           (sEstadoNuevo = 'CERRADA') then
          FTransicionEstadoFacc := 'CERRAR'
        else if (sEstadoAnterior = 'CERRADA') and
                (sEstadoNuevo = 'ABIERTA') then
          FTransicionEstadoFacc := 'ABRIR';
        // El cierre exige al menos una linea con cantidad positiva, o
        // negativa que abone una devolucion (FZ-ISSUE-925).
        if FTransicionEstadoFacc = 'CERRAR' then
        begin
          qChk := TUniQuery.Create(nil);
          try
            qChk.Connection := ConexionEscritura;
            qChk.SQL.Text :=
              'SELECT COUNT(*) AS N FROM fza_facturas_compra_lineas ' +
              ' WHERE SERIE_FACC_FACCLIN  = :s ' +
              '   AND NUMERO_FACC_FACCLIN = :n ' +
              '   AND (IFNULL(CANTIDAD_FACCLIN, 0) > 0';
            if unqryFacturasCompraLineas.FindField(
                 'SERIE_DEVC_FACCLIN') <> nil then
              qChk.SQL.Text := qChk.SQL.Text +
                ' OR (IFNULL(CANTIDAD_FACCLIN, 0) < 0 ' +
                '     AND COALESCE(SERIE_DEVC_FACCLIN, '''') <> '''')';
            qChk.SQL.Text := qChk.SQL.Text + ')';
            qChk.ParamByName('s').AsString :=
              unqryTablaG.FieldByName('SERIE_FACC').AsString;
            qChk.ParamByName('n').AsString :=
              unqryTablaG.FieldByName('NUMERO_FACC').AsString;
            qChk.Open;
            if qChk.FieldByName('N').AsInteger = 0 then
              raise EValidacionBBDD.Create(
                SErrorCerrarFacturaCompraSinLineas);
            // Comparar el total recalculado antes de publicar el cierre.
            // Una factura sin efectos sigue su circuito de generación.
            qChk.Close;
            qChk.SQL.Text :=
              'SELECT ROUND(SUM(IMPORTE_EFEC), 2) AS TOTAL ' +
              'FROM fza_efectos_compra ' +
              'WHERE SERIE_FACC_EFEC = :s AND NUMERO_FACC_EFEC = :n ' +
              'FOR UPDATE';
            qChk.ParamByName('s').AsString :=
              unqryTablaG.FieldByName('SERIE_FACC').AsString;
            qChk.ParamByName('n').AsString :=
              unqryTablaG.FieldByName('NUMERO_FACC').AsString;
            qChk.Open;
            if not qChk.FieldByName('TOTAL').IsNull and
               (qChk.FieldByName('TOTAL').AsCurrency <>
                Currency(RedondearACentimos(
                  DataSet.FieldByName('TOTAL_LIQUIDO_FACC').AsCurrency))) then
              raise EValidacionBBDD.CreateFmt(SErrorImporteEfectosCompra,
                [DataSet.FieldByName('TOTAL_LIQUIDO_FACC').AsCurrency,
                 qChk.FieldByName('TOTAL').AsCurrency]);
          finally
            FreeAndNil(qChk);
          end;
          // El n.º de factura del proveedor es obligatorio en el libro
          // registro de facturas recibidas (FZ-ISSUE-733). En una compra
          // directa el documento lo emite la empresa: no lo hay (750).
          if (ModalidadCompra(unqryTablaG.FieldByName(
                'MODALIDAD_FACC').AsString) = mcdOrdinaria) and
             (Trim(unqryTablaG.FieldByName('REF_PROVEEDOR_FACC').AsString) =
              '') and
             ((unqryTablaG.FindField('DOC_EXTERNO_FACC') = nil) or
              (Trim(unqryTablaG.FieldByName('DOC_EXTERNO_FACC').AsString) =
               '')) then
            raise EValidacionBBDD.Create(
              SErrorCerrarFacturaCompraSinRefProveedor);
          ValidarCierreConStock(DataSet);
        end;
      end;
    end;
  end;
end;

const
  // FZ-ISSUE-168: número de documento del proveedor comparable.
  SQL_NORMALIZAR_DOCUMENTO_INI =
    'UPPER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(';
  SQL_NORMALIZAR_DOCUMENTO_FIN =
    ', '' '', ''''), ''-'', ''''), ''/'', ''''), ''.'', ''''), ''_'', ''''))';

function TdmFacturasCompra.BuscarFacturaCompraRepetida(
  const AProveedor, ADocumento, ASerieExcluida, ANumeroExcluido: string;
  out AExistente: TFacturaCompraRepetida): Boolean;
begin
  Result := BuscarDuplicadoEnConexion(ConexionEscritura,
    CampoEmisorCompra(unqryTablaG), AProveedor, ADocumento,
    ASerieExcluida, ANumeroExcluido, AExistente);
end;

function TdmFacturasCompra.BuscarDuplicadoEnConexion(
  AConexion: TUniConnection;
  const ACampoEmisor, AProveedor, ADocumento, ASerie, ANumero: string;
  out AExistente: TFacturaCompraRepetida): Boolean;
var
  qChk: TUniQuery;
begin
  AExistente := Default(TFacturaCompraRepetida);
  Result := False;
  if (Trim(AProveedor) = '') or (Trim(ADocumento) = '') then
    Exit;
  qChk := TUniQuery.Create(nil);
  try
    qChk.Connection := AConexion;
    // Sin distinguir mayúsculas, espacios ni separadores (- / . _):
    // «FV-2026 / 77» = «fv2026/77».
    // Documento: DOC_EXTERNO_FACC o, vacío, REF_PROVEEDOR_FACC. El filtro
    // por proveedor usa IDX_FACC_DOC_EXTERNO / IDX_FACC_PROVEEDOR_FECHA.
    qChk.SQL.Text :=
      'SELECT SERIE_FACC, NUMERO_FACC, FECHA_FACC ' +
      '  FROM fza_facturas_compra ' +
      ' WHERE ' + ACampoEmisor + ' = :prv ' +
      '   AND ' + SQL_NORMALIZAR_DOCUMENTO_INI +
      '       COALESCE(NULLIF(TRIM(DOC_EXTERNO_FACC), ''''), ' +
      '                REF_PROVEEDOR_FACC)' + SQL_NORMALIZAR_DOCUMENTO_FIN +
      '     = ' + SQL_NORMALIZAR_DOCUMENTO_INI + ':doc' +
      SQL_NORMALIZAR_DOCUMENTO_FIN +
      '   AND NOT (SERIE_FACC = :serie AND NUMERO_FACC = :numero) ' +
      ' ORDER BY FECHA_FACC ' +
      ' LIMIT 1';
    qChk.ParamByName('prv').AsString := AProveedor;
    qChk.ParamByName('doc').AsString := ADocumento;
    qChk.ParamByName('serie').AsString := ASerie;
    qChk.ParamByName('numero').AsString := ANumero;
    qChk.Open;
    Result := not qChk.IsEmpty;
    if Result then
    begin
      AExistente.Serie := qChk.FieldByName('SERIE_FACC').AsString;
      AExistente.Numero := qChk.FieldByName('NUMERO_FACC').AsString;
      AExistente.Fecha := qChk.FieldByName('FECHA_FACC').AsDateTime;
    end;
  finally
    FreeAndNil(qChk);
  end;
end;

// El documento del emisor es DOC_EXTERNO_FACC o, si está vacío,
// REF_PROVEEDOR_FACC (lo que se teclea en «Ref. proveedor»).
function DocumentoProveedorFactura(ADoc, ARef: TField): string;
begin
  Result := '';
  if ADoc <> nil then
    Result := Trim(ADoc.AsString);
  if (Result = '') and (ARef <> nil) then
    Result := Trim(ARef.AsString);
end;

function DocumentoProveedorAnterior(ADoc, ARef: TField): string;
begin
  Result := '';
  if ADoc <> nil then
    Result := Trim(VarToStr(ADoc.OldValue));
  if (Result = '') and (ARef <> nil) then
    Result := Trim(VarToStr(ARef.OldValue));
end;

procedure TdmFacturasCompra.BloquearEmisorParaComprobarDuplicado(
  const AEmisor: TField);
var
  Consulta: TUniQuery;
begin
  if not ConexionEscritura.InTransaction then
    raise EValidacionBBDD.Create(SErrorFacturaCompraDuplicadoTransaccion);
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := ConexionEscritura;
    // La fila del emisor serializa las referencias hasta COMMIT o ROLLBACK.
    if SameText(AEmisor.FieldName, 'CODIGO_CLI_FACC') then
      Consulta.SQL.Text := 'SELECT CODIGO_CLI_CLI FROM fza_clientes ' +
        'WHERE CODIGO_CLI_CLI = :CODIGO FOR UPDATE'
    else
      Consulta.SQL.Text := 'SELECT CODIGO_PRV_PRV FROM fza_proveedores ' +
        'WHERE CODIGO_PRV_PRV = :CODIGO FOR UPDATE';
    Consulta.ParamByName('CODIGO').AsString := AEmisor.AsString;
    Consulta.Open;
    if Consulta.IsEmpty then
      raise EValidacionBBDD.CreateFmt(SErrorFacturaCompraEmisorNoExiste,
        [AEmisor.AsString]);
  finally
    Consulta.Free;
  end;
end;

procedure TdmFacturasCompra.ComprobarDocumentoExternoRepetido(
  DataSet: TDataSet);
var
  fPrv, fDoc, fRef, fEstado: TField;
  sDocumento, sSerie, sNumero: string;
  oExistente: TFacturaCompraRepetida;
  eDecision: TDecisionFacturaCompraRepetida;
  ConexionLectura: TUniConnection;
  Duplicado, CierraBorrador: Boolean;
begin
  fPrv := DataSet.FindField(CampoEmisorCompra(DataSet));
  fDoc := DataSet.FindField('DOC_EXTERNO_FACC');
  fRef := DataSet.FindField('REF_PROVEEDOR_FACC');
  sDocumento := DocumentoProveedorFactura(fDoc, fRef);
  if (fPrv = nil) or (Trim(fPrv.AsString) = '') or
     (Trim(fPrv.AsString) = '0') or (sDocumento = '') then
    Exit;
  fEstado := DataSet.FieldByName('ESTADO_FACC');
  CierraBorrador := (DataSet.State = dsEdit) and
    SameText(Trim(VarToStr(fEstado.OldValue)), 'ABIERTA') and
    SameText(Trim(fEstado.AsString), 'CERRADA');
  if (DataSet.State = dsEdit) and not CierraBorrador and
     (VarToStr(fPrv.OldValue) = fPrv.AsString) and
     (DocumentoProveedorAnterior(fDoc, fRef) = sDocumento) then
    Exit;

  BloquearEmisorParaComprobarDuplicado(fPrv);
  sSerie := DataSet.FieldByName('SERIE_FACC').AsString;
  sNumero := DataSet.FieldByName('NUMERO_FACC').AsString;
  // La consulta de escritura puede tener un snapshot anterior al bloqueo.
  // Una conexión nueva ve la confirmación del puesto que tenía el emisor
  // y evita pedir bloqueos sobre sus facturas.
  ConexionLectura := CrearConexionTrabajo(nil, uctMantenimiento);
  try
    Duplicado := BuscarDuplicadoEnConexion(ConexionLectura, fPrv.FieldName,
      fPrv.AsString, sDocumento, sSerie, sNumero, oExistente);
  finally
    ConexionLectura.Free;
  end;
  if not Duplicado then
    Exit;
  if not Assigned(OnFacturaRepetida) then
    raise EValidacionBBDD.CreateFmt(SAvisoFacturaCompraYaRegistrada,
      [sDocumento, oExistente.Serie, oExistente.Numero]);
  eDecision := OnFacturaRepetida(sDocumento, fPrv.AsString, oExistente);
  case eDecision of
    dfrAbrirExistente:
      begin
        FacturaRepetidaAAbrir := oExistente;
        Abort;
      end;
    dfrCancelar:
      Abort;
  end;
end;

// Tras persistir la cabecera, aplicamos la transicion de estado
// detectada en BeforePost: generar movimientos al cerrar o revertir
// los movimientos al reabrir. Cualquier excepcion se propaga al
// usuario (el Post original ya quedo aplicado, por lo que la factura
// guardara su nuevo estado aunque los movimientos fallen — el usuario
// debe revisar y reintentar o revertir manualmente).
// FZ-ISSUE-752: el cambio de estado y los movimientos de stock van en la
// misma transacción; si los movimientos fallan, la factura sigue como
// estaba.
function TdmFacturasCompra.FacturaActualTieneNifImpresion: Boolean;
var
  Consulta: TUniQuery;
begin
  if ModalidadCompra(unqryTablaG.FieldByName('MODALIDAD_FACC').AsString) <>
     mcdOrdinaria then
    Result := Trim(unqryTablaG.FieldByName('NIF_PRV_FACC').AsString) <> ''
  else
  begin
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := ConexionEscritura;
      Consulta.SQL.Text := 'SELECT CIF_PRV FROM vi_facturas_compra_cab_print ' +
        'WHERE SERIE_FACC = :SERIE AND NUMERO_FACC = :NUMERO';
      Consulta.ParamByName('SERIE').AsString :=
        unqryTablaG.FieldByName('SERIE_FACC').AsString;
      Consulta.ParamByName('NUMERO').AsString :=
        unqryTablaG.FieldByName('NUMERO_FACC').AsString;
      Consulta.Open;
      Result := Trim(Consulta.FieldByName('CIF_PRV').AsString) <> '';
    finally
      Consulta.Free;
    end;
  end;
end;

// La factura está sin NIF y la ficha de su proveedor ya lo tiene.
function TdmFacturasCompra.PuedeCompletarNifProveedor: Boolean;
begin
  Result := (unqryTablaG.State = dsBrowse) and (not unqryTablaG.IsEmpty) and
    (CampoEmisorCompra(unqryTablaG) = 'CODIGO_PRV_FACC') and
    (Trim(unqryTablaG.FieldByName('NIF_PRV_FACC').AsString) = '') and
    not SameText(Trim(unqryTablaG.FieldByName('ESTADO_FACC').AsString),
      'CERRADA') and
    (NifFichaProveedor(ConexionEscritura,
      unqryTablaG.FieldByName('CODIGO_PRV_FACC').AsString) <> '');
end;

procedure TdmFacturasCompra.CompletarNifProveedor;
begin
  if PuedeCompletarNifProveedor then
  begin
    unqryTablaG.Edit;
    CompletarNifProveedorDocumento(unqryTablaG, 'FACC');
  end;
end;

function TdmFacturasCompra.FacturaActualTieneEfectosBloqueados: Boolean;
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := ConexionEscritura;
    // Aplicar la misma condición que PRC_EFEC_GENERAR_DESDE_FACTURA.
    Consulta.SQL.Text :=
      'SELECT 1 FROM fza_efectos_compra E ' +
      'WHERE E.SERIE_FACC_EFEC = :SERIE AND E.NUMERO_FACC_EFEC = :NUMERO ' +
      'AND (E.ESTADO_EFEC IN (''PAGADO'', ''REMESADO'', ''CONCILIADO'') ' +
      'OR E.IMPORTE_PAGADO_EFEC > 0 OR E.ESCONCILIADO_EFEC = ''S'' ' +
      'OR E.SERIE_REMC_EFEC IS NOT NULL ' +
      'OR E.SERIE_FACC_CONCILIACION_EFEC IS NOT NULL ' +
      'OR EXISTS (SELECT 1 FROM fza_efectos_compra C ' +
      'WHERE C.SERIE_FACC_CONCILIACION_EFEC = E.SERIE_FACC_EFEC ' +
      'AND C.NUMERO_FACC_CONCILIACION_EFEC = E.NUMERO_FACC_EFEC ' +
      'AND C.TIPO_PAGO_EFEC = ''COMPENSACION'')) LIMIT 1';
    Consulta.ParamByName('SERIE').AsString :=
      unqryTablaG.FieldByName('SERIE_FACC').AsString;
    Consulta.ParamByName('NUMERO').AsString :=
      unqryTablaG.FieldByName('NUMERO_FACC').AsString;
    Consulta.Open;
    Result := not Consulta.IsEmpty;
  finally
    Consulta.Free;
  end;
end;

function TdmFacturasCompra.FacturaActualSinEfectos: Boolean;
var
  Consulta: TUniQuery;
begin
  Result := False;
  if (Trim(unqryTablaG.FieldByName('FORMA_PAGO_FACC').AsString) <> '') and
     (unqryTablaG.FieldByName('TOTAL_LIQUIDO_FACC').AsCurrency <> 0) then
  begin
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := ConexionEscritura;
      Consulta.SQL.Text := 'SELECT 1 FROM fza_efectos_compra ' +
        'WHERE SERIE_FACC_EFEC = :SERIE AND NUMERO_FACC_EFEC = :NUMERO ' +
        'LIMIT 1';
      Consulta.ParamByName('SERIE').AsString :=
        unqryTablaG.FieldByName('SERIE_FACC').AsString;
      Consulta.ParamByName('NUMERO').AsString :=
        unqryTablaG.FieldByName('NUMERO_FACC').AsString;
      Consulta.Open;
      Result := Consulta.IsEmpty;
    finally
      Consulta.Free;
    end;
  end;
end;

procedure TdmFacturasCompra.CambiarEstadoFactura(ACerrar: Boolean);
var
  oConexion: TUniConnection;
  bTransaccionPropia: Boolean;
begin
  oConexion := ConexionEscritura;
  bTransaccionPropia := not oConexion.InTransaction;
  if bTransaccionPropia then
    oConexion.StartTransaction;
  try
    FReabriendo := not ACerrar;
    try
      unqryTablaG.Edit;
      if ACerrar then
        unqryTablaG.FieldByName('ESTADO_FACC').AsString := 'CERRADA'
      else
        unqryTablaG.FieldByName('ESTADO_FACC').AsString := 'ABIERTA';
      unqryTablaG.Post;
    finally
      FReabriendo := False;
    end;
    if bTransaccionPropia then
      oConexion.Commit;
  except
    if unqryTablaG.State in dsEditModes then
      unqryTablaG.Cancel;
    if bTransaccionPropia and oConexion.InTransaction then
    begin
      oConexion.Rollback;
      unqryTablaG.RefreshRecord;
    end;
    raise;
  end;
  RefrescarMovimientosFactura;
end;

function TdmFacturasCompra.FacturaGuardadaParaAdjuntos: Boolean;
begin
  Result := (unqryTablaG.State = dsBrowse) and not unqryTablaG.IsEmpty and
    (unqryTablaG.FieldByName('SERIE_FACC').AsString <> '') and
    (unqryTablaG.FieldByName('NUMERO_FACC').AsString <> '') and
    (unqryTablaG.FieldByName('NUMERO_FACC').AsString <> '0');
end;

procedure TdmFacturasCompra.AsignarClaveAdjunto(AConsulta: TUniQuery);
begin
  AConsulta.ParamByName('SERIE').AsString :=
    unqryTablaG.FieldByName('SERIE_FACC').AsString;
  AConsulta.ParamByName('NUMERO').AsString :=
    unqryTablaG.FieldByName('NUMERO_FACC').AsString;
end;

procedure TdmFacturasCompra.BloquearFacturaParaAdjuntos(
  const ASerie, ANumero: string);
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := ConexionEscritura;
    Consulta.SQL.Text := 'SELECT NUMERO_FACC FROM fza_facturas_compra ' +
      'WHERE SERIE_FACC = :SERIE AND NUMERO_FACC = :NUMERO FOR UPDATE';
    Consulta.ParamByName('SERIE').AsString := ASerie;
    Consulta.ParamByName('NUMERO').AsString := ANumero;
    Consulta.Open;
    if Consulta.IsEmpty then
      raise EValidacionBBDD.Create(SAdjuntoCompraGuarda);
  finally
    Consulta.Free;
  end;
end;

function TdmFacturasCompra.ListarAdjuntos: TArray<TAdjuntoFacturaCompra>;
var
  Consulta: TUniQuery;
  Adjuntos: TList<TAdjuntoFacturaCompra>;
  Adjunto: TAdjuntoFacturaCompra;
begin
  Result := nil;
  if FacturaGuardadaParaAdjuntos then
  begin
    Adjuntos := TList<TAdjuntoFacturaCompra>.Create;
    try
      Consulta := TUniQuery.Create(nil);
      try
        Consulta.Connection := ConexionEscritura;
        Consulta.SQL.Text := 'SELECT ID_FACCADJ, NOMBRE_FACCADJ ' +
          'FROM fza_facturas_compra_adjuntos WHERE SERIE_FACC_FACCADJ = :SERIE ' +
          'AND NUMERO_FACC_FACCADJ = :NUMERO ' +
          'ORDER BY INSTANTE_ALTA, NOMBRE_FACCADJ, ID_FACCADJ';
        AsignarClaveAdjunto(Consulta);
        Consulta.Open;
        while not Consulta.Eof do
        begin
          Adjunto.Id := Consulta.FieldByName('ID_FACCADJ').AsString;
          Adjunto.Nombre := Consulta.FieldByName('NOMBRE_FACCADJ').AsString;
          Adjuntos.Add(Adjunto);
          Consulta.Next;
        end;
        Result := Adjuntos.ToArray;
      finally
        Consulta.Free;
      end;
    finally
      Adjuntos.Free;
    end;
  end;
end;

procedure TdmFacturasCompra.ArchivarAdjunto(const ARuta: string);
var
  Archivo: TFileStream;
  Consulta: TUniQuery;
  Conexion: TUniConnection;
  TransaccionPropia: Boolean;
begin
  if not FacturaGuardadaParaAdjuntos then
    raise EValidacionBBDD.Create(SAdjuntoCompraGuarda);
  if not MatchText(ExtractFileExt(ARuta),
    ['.pdf', '.png', '.jpg', '.jpeg', '.tif', '.tiff', '.bmp']) then
    raise EValidacionBBDD.Create(SAdjuntoCompraFormato);
  Archivo := TFileStream.Create(ARuta, fmOpenRead or fmShareDenyWrite);
  try
    if (Archivo.Size <= 0) or (Archivo.Size > 10 * 1024 * 1024) then
      raise EValidacionBBDD.Create(SAdjuntoCompraTamano);
    Conexion := ConexionEscritura;
    TransaccionPropia := not Conexion.InTransaction;
    if TransaccionPropia then
      Conexion.StartTransaction;
    try
      BloquearFacturaParaAdjuntos(
        unqryTablaG.FieldByName('SERIE_FACC').AsString,
        unqryTablaG.FieldByName('NUMERO_FACC').AsString);
      Consulta := TUniQuery.Create(nil);
      try
        Consulta.Connection := Conexion;
        Consulta.SQL.Text := 'INSERT INTO fza_facturas_compra_adjuntos ' +
          '(ID_FACCADJ, SERIE_FACC_FACCADJ, NUMERO_FACC_FACCADJ, ' +
          'NOMBRE_FACCADJ, CONTENIDO_FACCADJ, USUARIO_ALTA, USUARIO_MODIF) ' +
          'VALUES (:ID, :SERIE, :NUMERO, :NOMBRE, :CONTENIDO, :ALTA, :MODIF)';
        AsignarClaveAdjunto(Consulta);
        Consulta.ParamByName('ID').AsString := TGUID.NewGuid.ToString;
        Consulta.ParamByName('NOMBRE').AsString := ExtractFileName(ARuta);
        Consulta.ParamByName('CONTENIDO').LoadFromStream(Archivo, ftBlob);
        Consulta.ParamByName('ALTA').AsString := IdentidadSesion.Usuario;
        Consulta.ParamByName('MODIF').AsString := IdentidadSesion.Usuario;
        Consulta.ExecSQL;
      finally
        Consulta.Free;
      end;
      if TransaccionPropia then
        Conexion.Commit;
    except
      if TransaccionPropia and Conexion.InTransaction then
        Conexion.Rollback;
      raise;
    end;
  finally
    Archivo.Free;
  end;
end;

procedure TdmFacturasCompra.LeerAdjunto(const AId: string; ADestino: TStream);
var
  Consulta: TUniQuery;
begin
  if not FacturaGuardadaParaAdjuntos then
    raise EValidacionBBDD.Create(SAdjuntoCompraGuarda);
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := ConexionEscritura;
    Consulta.SQL.Text := 'SELECT CONTENIDO_FACCADJ ' +
      'FROM fza_facturas_compra_adjuntos WHERE ID_FACCADJ = :ID ' +
      'AND SERIE_FACC_FACCADJ = :SERIE AND NUMERO_FACC_FACCADJ = :NUMERO';
    AsignarClaveAdjunto(Consulta);
    Consulta.ParamByName('ID').AsString := AId;
    Consulta.Open;
    if Consulta.IsEmpty then
      raise EValidacionBBDD.Create(SAdjuntoCompraNoExiste);
    TBlobField(Consulta.FieldByName('CONTENIDO_FACCADJ')).SaveToStream(
      ADestino);
  finally
    Consulta.Free;
  end;
end;

function TdmFacturasCompra.MueveStockAlCerrar(DataSet: TDataSet): Boolean;
begin
  Result := (DataSet.FindField('ESMUEVE_STOCK_FACC') <> nil) and
    SameText(Trim(DataSet.FieldByName('ESMUEVE_STOCK_FACC').AsString),
      'S');
end;

// FZ-ISSUE-752: antes de cerrar, la mercancía tiene que poder entrar.
procedure TdmFacturasCompra.ValidarCierreConStock(DataSet: TDataSet);
var
  iLineasStock, iSinAlmacen: Integer;
begin
  if MueveStockAlCerrar(DataSet) then
  begin
    ContarLineasStockFacturaCompra(ConexionEscritura,
      DataSet.FieldByName('SERIE_FACC').AsString,
      DataSet.FieldByName('NUMERO_FACC').AsString,
      DataSet.FieldByName('CODIGO_ALM_FACC').AsString,
      iLineasStock, iSinAlmacen);
    if (iLineasStock = 0) and not FacturaCompraSoloServicios(
      ConexionEscritura, DataSet.FieldByName('SERIE_FACC').AsString,
      DataSet.FieldByName('NUMERO_FACC').AsString) then
      raise EValidacionBBDD.CreateFmt(SErrorCompraDirectaSinLineasStock,
        [DataSet.FieldByName('SERIE_FACC').AsString,
         DataSet.FieldByName('NUMERO_FACC').AsString]);
    if iSinAlmacen > 0 then
      raise EValidacionBBDD.CreateFmt(SErrorCompraDirectaLineasSinAlmacen,
        [iSinAlmacen]);
  end;
end;

// Al cerrar con la casilla, entradas de stock; al reabrir se borran las
// que hubiera, aunque la casilla se haya desmarcado después.
procedure TdmFacturasCompra.AplicarTransicionStock(DataSet: TDataSet);
var
  sSerie, sNumero: string;
begin
  sSerie := DataSet.FieldByName('SERIE_FACC').AsString;
  sNumero := DataSet.FieldByName('NUMERO_FACC').AsString;
  if (FTransicionEstadoFacc = 'CERRAR') and MueveStockAlCerrar(DataSet) then
    GenerarMovimientosFacturaCompra(ConexionEscritura, sSerie, sNumero,
      IdentidadSesion.Usuario, ActivacionVigente, OnConfirmarStock)
  else if (FTransicionEstadoFacc = 'ABRIR') and
          FacturaCompraTieneMovimientos(ConexionEscritura, sSerie,
            sNumero) then
    RevertirMovimientosFacturaCompra(ConexionEscritura, sSerie, sNumero);
end;

procedure TdmFacturasCompra.unqryTablaGAfterPost(DataSet: TDataSet);
begin
  inherited;
  // La factura ordinaria NO mueve stock (lo hizo el albarán). La compra
  // directa sí, si lo pide ESMUEVE_STOCK_FACC (FZ-ISSUE-752).
  try
    AplicarTransicionStock(DataSet);
    if FTransicionEstadoFacc <> '' then
      RecalcularPedidosFacturaCompra(ConexionEscritura,
        DataSet.FieldByName('SERIE_FACC').AsString,
        DataSet.FieldByName('NUMERO_FACC').AsString,
        IdentidadSesion.Usuario);
  finally
    FTransicionEstadoFacc := '';
  end;
end;

procedure TdmFacturasCompra.unqryTablaGBeforeDelete(DataSet: TDataSet);
var
  q: TUniQuery;
  sSerie: string;
  sNumero: string;
  iBloqueos: Integer;

  procedure AsignarDocumento;
  begin
    q.ParamByName('s').AsString := sSerie;
    q.ParamByName('n').AsString := sNumero;
  end;

begin
  ComprobarEdicionCabecera(DataSet);
  inherited;
  ExigirCompraSinRegistroFiscal(ConexionEscritura,
    DataSet.FieldByName('SERIE_FACC').AsString,
    DataSet.FieldByName('NUMERO_FACC').AsString);
  sSerie  := DataSet.FieldByName('SERIE_FACC').AsString;
  sNumero := DataSet.FieldByName('NUMERO_FACC').AsString;
  if (sSerie <> '') and (sNumero <> '') then
  begin
    q := TUniQuery.Create(nil);
    try
      q.Connection := ConexionEscritura;
      q.SQL.Text :=
        'SELECT COUNT(*) AS N ' +
        '  FROM fza_efectos_compra E ' +
        ' WHERE E.SERIE_FACC_EFEC  = :s ' +
        '   AND E.NUMERO_FACC_EFEC = :n ' +
        '   AND (COALESCE(E.IMPORTE_PAGADO_EFEC, 0) <> 0 ' +
        '    OR COALESCE(E.ESCONCILIADO_EFEC, ''N'') = ''S'' ' +
        '    OR COALESCE(E.SERIE_REMC_EFEC, '''') <> '''' ' +
        '    OR COALESCE(E.NUMERO_REMC_EFEC, '''') <> '''' ' +
        '    OR COALESCE(E.ESTADO_EFEC, '''') IN ' +
        '       (''PAGADO'', ''REMESADO'', ''DEVUELTO'', ' +
        '        ''CONCILIADO''))';
      AsignarDocumento;
      q.Open;
      iBloqueos := q.FieldByName('N').AsInteger;
      q.Close;
      if iBloqueos > 0 then
        raise Exception.Create(SErrorBorrarFacturaCompraEfectosPagados);
      if not SolicitarConfirmacion(
        Format(SPreguntaBorrarFacturaCompra,
          [sSerie, sNumero])) then
      begin
        Abort;
      end;
      IniciarBorradoTransaccional;
      try
        BloquearFacturaParaAdjuntos(sSerie, sNumero);
        q.SQL.Text := 'SELECT ID_FACCADJ FROM fza_facturas_compra_adjuntos ' +
          'WHERE SERIE_FACC_FACCADJ = :s AND NUMERO_FACC_FACCADJ = :n ' +
          'LIMIT 1 FOR UPDATE';
        AsignarDocumento;
        q.Open;
        if not q.IsEmpty then
          raise EValidacionBBDD.Create(SAdjuntoCompraBorrado);
        q.Close;
        // FZ-ISSUE-752: la mercancía de una compra directa sale con ella.
        if FacturaCompraTieneMovimientos(ConexionEscritura, sSerie,
             sNumero) then
          RevertirMovimientosFacturaCompra(ConexionEscritura, sSerie,
            sNumero);
        q.SQL.Text :=
          'UPDATE fza_albaranes_compra_lineas ' +
          '   SET ESFACTURADA_ALBCLIN = ''N'', ' +
          '       NUMERO_FAC_ALBCLIN  = NULL, ' +
          '       SERIE_FAC_ALBCLIN   = NULL, ' +
          '       LINEA_FAC_ALBCLIN   = NULL, ' +
          '       USUARIO_MODIF       = :u ' +
          ' WHERE SERIE_FAC_ALBCLIN   = :s ' +
          '   AND NUMERO_FAC_ALBCLIN  = :n';
        AsignarDocumento;
        q.ParamByName('u').AsString := IdentidadSesion.Usuario;
        q.ExecSQL;
        // Las líneas de factura aún conservan el origen. El borrado
        // transaccional revierte también el estado de los pedidos.
        RecalcularPedidosFacturaCompra(ConexionEscritura, sSerie,
          sNumero, IdentidadSesion.Usuario);
        q.SQL.Text :=
          'UPDATE fza_albaranes_compra ' +
          '   SET ESTADO_ALBC     = ''CERRADO'', ' +
          '       REVISION_ALBC   = REVISION_ALBC + 1, ' +
          '       NUMERO_FAC_ALBC = NULL, ' +
          '       SERIE_FAC_ALBC  = NULL, ' +
          '       USUARIO_MODIF   = :u ' +
          ' WHERE SERIE_FAC_ALBC  = :s ' +
          '   AND NUMERO_FAC_ALBC = :n';
        AsignarDocumento;
        q.ParamByName('u').AsString := IdentidadSesion.Usuario;
        q.ExecSQL;
        // FZ-ISSUE-925: la devolucion abonada vuelve a quedar sin abono.
        q.SQL.Text :=
          'UPDATE fza_devoluciones_compra_lineas ' +
          '   SET ESFACTURADA_DEVCLIN = ''N'', ' +
          '       NUMERO_FAC_DEVCLIN  = NULL, ' +
          '       SERIE_FAC_DEVCLIN   = NULL, ' +
          '       LINEA_FAC_DEVCLIN   = NULL, ' +
          '       USUARIO_MODIF       = :u ' +
          ' WHERE SERIE_FAC_DEVCLIN   = :s ' +
          '   AND NUMERO_FAC_DEVCLIN  = :n';
        AsignarDocumento;
        q.ParamByName('u').AsString := IdentidadSesion.Usuario;
        q.ExecSQL;
        // FZ-ISSUE-3067: si tiene otro abono, la cabecera pasa a ese. Las
        // líneas de este se borran más abajo y todavía hay que excluirlas.
        q.SQL.Text :=
          'UPDATE fza_devoluciones_compra D ' +
          '  LEFT JOIN ( ' +
          '       SELECT L.SERIE_DEVC_FACCLIN AS SERIE_DEV, ' +
          '              L.NUMERO_DEVC_FACCLIN AS NUMERO_DEV, ' +
          '              F.SERIE_FACC, F.NUMERO_FACC, ' +
          '              ROW_NUMBER() OVER (PARTITION BY ' +
          '                L.SERIE_DEVC_FACCLIN, L.NUMERO_DEVC_FACCLIN ' +
          '                ORDER BY F.INSTANTE_ALTA DESC, F.SERIE_FACC DESC, ' +
          '                F.NUMERO_FACC DESC) AS ORDEN ' +
          '         FROM fza_facturas_compra_lineas B ' +
          '         JOIN fza_facturas_compra_lineas L ' +
          '           ON L.SERIE_DEVC_FACCLIN = B.SERIE_DEVC_FACCLIN ' +
          '          AND L.NUMERO_DEVC_FACCLIN = B.NUMERO_DEVC_FACCLIN ' +
          '         JOIN fza_facturas_compra F ' +
          '           ON F.SERIE_FACC = L.SERIE_FACC_FACCLIN ' +
          '          AND F.NUMERO_FACC = L.NUMERO_FACC_FACCLIN ' +
          '        WHERE B.SERIE_FACC_FACCLIN = :s ' +
          '          AND B.NUMERO_FACC_FACCLIN = :n ' +
          '          AND NOT (F.SERIE_FACC = B.SERIE_FACC_FACCLIN ' +
          '                   AND F.NUMERO_FACC = B.NUMERO_FACC_FACCLIN) ' +
          '       ) O ' +
          '    ON O.SERIE_DEV = D.SERIE_DEVC ' +
          '   AND O.NUMERO_DEV = D.NUMERO_DEVC AND O.ORDEN = 1 ' +
          '   SET D.ESTADO_DEVC = IF(O.NUMERO_FACC IS NULL, ' +
          '         ''ABIERTO'', ''FACTURADO''), ' +
          '       D.NUMERO_FAC_DEVC = O.NUMERO_FACC, ' +
          '       D.SERIE_FAC_DEVC  = O.SERIE_FACC, ' +
          '       D.USUARIO_MODIF   = :u ' +
          ' WHERE D.SERIE_FAC_DEVC  = :s ' +
          '   AND D.NUMERO_FAC_DEVC = :n';
        AsignarDocumento;
        q.ParamByName('u').AsString := IdentidadSesion.Usuario;
        q.ExecSQL;
        q.SQL.Text :=
          'DELETE FROM fza_facturas_compra_celdas ' +
          ' WHERE SERIE_FACC_FACCCEL  = :s ' +
          '   AND NUMERO_FACC_FACCCEL = :n';
        AsignarDocumento;
        q.ExecSQL;
        q.SQL.Text :=
          'DELETE FROM fza_facturas_compra_lineas ' +
          ' WHERE SERIE_FACC_FACCLIN  = :s ' +
          '   AND NUMERO_FACC_FACCLIN = :n';
        AsignarDocumento;
        q.ExecSQL;
        q.SQL.Text :=
          'DELETE FROM fza_efectos_compra ' +
          ' WHERE SERIE_FACC_EFEC  = :s ' +
          '   AND NUMERO_FACC_EFEC = :n';
        AsignarDocumento;
        q.ExecSQL;
      except
        RevertirBorradoTransaccional;
        raise;
      end;
    finally
      FreeAndNil(q);
    end;
  end;
end;

procedure TdmFacturasCompra.unqryFacturasCompraLineasAfterInsert(
                                                       DataSet: TDataSet);
  function FieldByName(const ANombre: string): TField;
  begin
    Result := unqryFacturasCompraLineas.FieldByName(ANombre);
  end;
  function FindField(const ANombre: string): TField;
  begin
    Result := unqryFacturasCompraLineas.FindField(ANombre);
  end;
begin
  inherited;
  FieldByName('NUMERO_FACC_FACCLIN').AsString :=
      unqryTablaG.FieldByName('NUMERO_FACC').AsString;
    FieldByName('SERIE_FACC_FACCLIN').AsString :=
      unqryTablaG.FieldByName('SERIE_FACC').AsString;
    // Sin numero hasta grabar: el BeforePost asigna el definitivo con
    // el contador de lineas. Un 0000 parecia un error (FZ-ISSUE-224).
    FieldByName('LINEA_FACCLIN').Clear;
    FieldByName('CANTIDAD_FACCLIN').AsFloat := 1;
    if FindField('ESFACTURADA_FACCLIN') <> nil then
      FieldByName('ESFACTURADA_FACCLIN').AsString := 'N';
    // Auditoria estandar: las 4 columnas del libro de estilo bbdd §3.7
    // son NOT NULL sin default; hay que rellenarlas en alta. En BeforePost
    // tambien sobrescribimos USUARIO_MODIF para que refleje la ultima edicion.
    FieldByName('USUARIO_ALTA').AsString    := IdentidadSesion.Usuario;
    FieldByName('INSTANTE_ALTA').AsDateTime := Now;
  FieldByName('USUARIO_MODIF').AsString := IdentidadSesion.Usuario;
  FieldByName('INSTANTE_MODIF').AsDateTime := Now;
end;

procedure TdmFacturasCompra.ValidarBorradoLinea(DataSet: TDataSet);
var
  Numero: string;
begin
  ComprobarEdicionLineas(DataSet);
  Numero := Trim(DataSet.FieldByName('NUMERO_ALBC_FACCLIN').AsString);
  if (Numero <> '') and (Numero <> '0') then
    raise EValidacionBBDD.CreateFmt(SErrorBorrarLineaAlbaranFacturado,
      [DataSet.FieldByName('SERIE_ALBC_FACCLIN').AsString + '/' + Numero]);
end;

procedure TdmFacturasCompra.unqryFacturasCompraLineasBeforeDelete(
  DataSet: TDataSet);
begin
  ValidarBorradoLinea(DataSet);
  ExigirCompraSinRegistroFiscal(ConexionEscritura,
    DataSet.FieldByName('SERIE_FACC_FACCLIN').AsString,
    DataSet.FieldByName('NUMERO_FACC_FACCLIN').AsString);
end;

procedure TdmFacturasCompra.unqryFacturasCompraLineasBeforePost(
                                                       DataSet: TDataSet);
var
  sSku, sArt: string;
  function FieldByName(const ANombre: string): TField;
  begin
    Result := unqryFacturasCompraLineas.FieldByName(ANombre);
  end;
  function FindField(const ANombre: string): TField;
  begin
    Result := unqryFacturasCompraLineas.FindField(ANombre);
  end;
begin
  ComprobarEdicionLineas(DataSet);
  inherited;
  ExigirCompraSinRegistroFiscal(ConexionEscritura,
    DataSet.FieldByName('SERIE_FACC_FACCLIN').AsString,
    DataSet.FieldByName('NUMERO_FACC_FACCLIN').AsString);
  // Desempaquetado ATTR en curso: post descriptivo, sin logica fiscal.
  if not FDesempaquetandoAtributos then
  begin
  // El grid añade una fila al navegar. Solo se puede descartar
  // automáticamente si sigue vacía.
  if (Trim(unqryFacturasCompraLineas.FieldByName(
             'CODIGO_ART_FACCLIN').AsString) = '') and
     (Trim(unqryFacturasCompraLineas.FieldByName(
             'CODIGO_UNIDAD_FACCLIN').AsString) = '') then
  begin
    ValidarDescarteLineaSinArticulo(DataSet);
    TThread.ForceQueue(nil, CancelarLineaVaciaDiferida);
    Abort;
  end;
  ValidarPreciosCompra(DataSet, 'FACCLIN');
  AsignarNumeroLineaFacturaCompra(DataSet);
  // Acepta articulo, SKU, codigo de barras o referencia de proveedor.
  NormalizarArticuloSkuEnDataSet(ConexionEscritura,
      unqryFacturasCompraLineas, 'CODIGO_ART_FACCLIN',
      'CODIGO_UNIDAD_FACCLIN');
  // FZ-ISSUE-520: un SKU dado de baja no recibe existencias.
  ExigirSkuActivoEnDataSet(ConexionEscritura, unqryFacturasCompraLineas,
    'CODIGO_ART_FACCLIN', 'CODIGO_UNIDAD_FACCLIN', SErrorSkuCompraNoActivo);
  PrepararReposicionLinea(ConexionEscritura, unqryFacturasCompraLineas,
    'FACCLIN', IdentidadSesion.Usuario, ParametrosApp, unqryTablaG);
  // F-LOTEC-013: antes de los totales (una serie deja la línea
  // en 1).
  // FZ-ISSUE-2696: al elegir el color aún no hay unidades. Validar
  // el lote de cada talla cuando se ponga cantidad.
  if Assigned(FLotesLineas) and
     not (FEntradaPorTallas and
       (FieldByName('CANTIDAD_FACCLIN').AsFloat = 0)) then
    FLotesLineas.AntesDePostLinea(unqryFacturasCompraLineas,
      DocumentoLotes, FEntradaPorTallas);
    if (FindField('CANTIDAD_FACCLIN') <> nil) and
       (FindField('PRECIO_COMPRA_SIVA_ARTICULO_FACCLIN') <> nil) and
       (FindField('TOTAL_FACCLIN') <> nil) then
      FieldByName('TOTAL_FACCLIN').AsFloat :=
        FieldByName('CANTIDAD_FACCLIN').AsFloat *
        FieldByName('PRECIO_COMPRA_SIVA_ARTICULO_FACCLIN').AsFloat;
    // Refrescamos auditoria en cada Post (edicion / alta nueva).
    if FindField('USUARIO_MODIF') <> nil then
      FieldByName('USUARIO_MODIF').AsString   := IdentidadSesion.Usuario;
    if FindField('INSTANTE_MODIF') <> nil then
      FieldByName('INSTANTE_MODIF').AsDateTime:= Now;
    // En alta (State=dsInsert) tambien los campos *_ALTA por si
    // AfterInsert no los puso (p.ej. inserciones programaticas).
    if (DataSet.State = dsInsert) then
    begin
      if (FindField('USUARIO_ALTA') <> nil) and
         (FieldByName('USUARIO_ALTA').AsString = '') then
        FieldByName('USUARIO_ALTA').AsString := IdentidadSesion.Usuario;
      if (FindField('INSTANTE_ALTA') <> nil) and
         FieldByName('INSTANTE_ALTA').IsNull then
        FieldByName('INSTANTE_ALTA').AsDateTime := Now;
    end;

    // Si el usuario tecleo un SKU pero no el articulo, lo deducimos
    // consultando fza_articulos_skus (mismo patron que en venta).
    if (FindField('CODIGO_UNIDAD_FACCLIN') <> nil) and
       (FindField('CODIGO_ART_FACCLIN') <> nil) then
    begin
      sSku := Trim(FieldByName('CODIGO_UNIDAD_FACCLIN').AsString);
      sArt := Trim(FieldByName('CODIGO_ART_FACCLIN').AsString);
      if (sSku <> '') and (sArt = '') then
      begin
        unqrySkusFacc.Close;
        unqrySkusFacc.ParamByName('pSKU').AsString := sSku;
        unqrySkusFacc.Open;
        if not unqrySkusFacc.Eof then
          FieldByName('CODIGO_ART_FACCLIN').AsString :=
            unqrySkusFacc.FieldByName('CODIGO_ART_SKU').AsString;
        unqrySkusFacc.Close;
      end;
    end;
  PrepararLineaFiscalCompra(CrearLecturasImpuestos(ConexionEscritura),
    unqryTablaG,
    unqryFacturasCompraLineas, 'FACC', 'FACCLIN', 'TOTAL_FACCLIN');
  end;
end;

procedure TdmFacturasCompra.AsignarNumeroLineaFacturaCompra(
                                                       DataSet: TDataSet);
var
  iNuevaLinea: Integer;
  sLinea: string;
  sNumero: string;
  sSerie: string;
begin
  if DataSet.FindField('LINEA_FACCLIN') <> nil then
  begin
    sLinea := Trim(DataSet.FieldByName('LINEA_FACCLIN').AsString);
    sNumero := Trim(unqryTablaG.FieldByName('NUMERO_FACC').AsString);
    sSerie  := Trim(unqryTablaG.FieldByName('SERIE_FACC').AsString);
    if (sLinea = '') or (StrToIntDef(sLinea, 0) = 0) or
       ((DataSet.State = dsInsert) and
        LineaDocExiste(CrearContadorLineasDocumento(ConexionEscritura),
          LIN_FACTURAS_COMPRA, sSerie,
          sNumero, sLinea)) then
    begin
      if (sNumero = '') or (sNumero = '0') or (sSerie = '') then
        raise Exception.Create(SErrorCabeceraFacturaCompraSinGrabar);
      if DataSet.FindField('NUMERO_FACC_FACCLIN') <> nil then
        DataSet.FieldByName('NUMERO_FACC_FACCLIN').AsString := sNumero;
      if DataSet.FindField('SERIE_FACC_FACCLIN') <> nil then
        DataSet.FieldByName('SERIE_FACC_FACCLIN').AsString := sSerie;
      iNuevaLinea := GetSiguienteLineaDocLibre(
        CrearContadorLineasDocumento(ConexionEscritura),
        CONT_FACTURAS_COMPRA, LIN_FACTURAS_COMPRA, sSerie, sNumero);
      if iNuevaLinea = 0 then
      begin
        iNuevaLinea := StrToIntDef(
          unqryTablaG.FieldByName('CONTADOR_LINEAS_FACC').AsString, 0) + 10;
      end;
      AsignarCampoTextoSiEditable(
        unqryTablaG,
        'CONTADOR_LINEAS_FACC',
        Format('%.8d', [iNuevaLinea]));
      DataSet.FieldByName('LINEA_FACCLIN').AsString :=
        Format('%.4d', [iNuevaLinea]);
    end;
  end;
end;

destructor TdmFacturasCompra.Destroy;
begin
  FreeAndNil(FLotesLineas);
  inherited;
end;

procedure TdmFacturasCompra.ConfigurarLotesLineas(
  const AConfig: TConfiguracionLotesLineas);
begin
  FreeAndNil(FLotesLineas);
  if Assigned(AConfig.Lectura) then
    FLotesLineas := TLotesLineasDocumento.Create(AConfig);
end;

function TdmFacturasCompra.DocumentoLotes: TDocumentoLineaLote;
begin
  Result := Default(TDocumentoLineaLote);
  Result.TipoDocumento := 'FP';
  Result.Serie := Trim(unqryTablaG.FieldByName('SERIE_FACC').AsString);
  Result.Numero :=
    Trim(unqryTablaG.FieldByName('NUMERO_FACC').AsString);
  Result.CodigoAlmacen :=
    Trim(unqryTablaG.FieldByName('CODIGO_ALM_FACC').AsString);
  Result.CodigoProveedor :=
    Trim(unqryTablaG.FieldByName('CODIGO_PRV_FACC').AsString);
end;

procedure TdmFacturasCompra.TrasBorrarLinea(DataSet: TDataSet);
begin
  CalcularTotalesFacturaCompra;
  GrabarTotalesCabeceraTrasLinea;
  if not FDesempaquetandoAtributos then
    AnotarGuardadoInmediatoLinea;
end;

procedure TdmFacturasCompra.unqryFacturasCompraLineasAfterPost(
                                                       DataSet: TDataSet);
begin
  inherited;
  // Antes de copiar lotes pendientes: el cursor cambiará de línea.
  GenerarCodigoLoteLinea(TUniQuery(DataSet).Connection, DataSet,
    'FACCLIN', IdentidadSesion.Usuario, ParametrosApp);
  if Assigned(FLotesLineas) then
    FLotesLineas.DespuesDePostLinea;
  CalcularTotalesFacturaCompra;
  // La reserva del lote también escribe en la cabecera. Si los totales
  // no la editaron, no habrá Post que relea la auditoría del servidor.
  // La guarda del detalle aún mantiene el bloqueo de esta factura.
  if (unqryTablaG.State = dsBrowse) and not FDesempaquetandoAtributos and
     not unqryFacturasCompraLineas.CachedUpdates and
     GrabaCabeceraEnTransaccionExterna and
     (Trim(DataSet.FieldByName('LOTE_FACCLIN').AsString) <> '') then
    unqryTablaG.RefreshRecord;
  GrabarTotalesCabeceraTrasLinea;
  if not FDesempaquetandoAtributos then
    AnotarGuardadoInmediatoLinea;
end;

// FZ-ISSUE-748: el recálculo deja la cabecera editando con los totales
// nuevos. Si ya está numerada se graba, o la lista y el recibo seguirían
// con los importes anteriores hasta otro «Grabar» desde la ficha.
// FZ-ISSUE-751: una factura o recibo CERRADO es definitivo; solo cabe
// «Reabrir». Los totales y la auditoría no cuentan como cambio: se
// recalculan solos.
procedure TdmFacturasCompra.ValidarIdentidadFacturaCompra(
  ADataSet: TDataSet);
var
  Serie, Numero: TField;
  Consulta: TUniQuery;
begin
  if ADataSet.State = dsEdit then
  begin
    Serie := ADataSet.FieldByName('SERIE_FACC');
    Numero := ADataSet.FieldByName('NUMERO_FACC');
    if (VarToStr(Serie.OldValue) <> Serie.AsString) or
       (VarToStr(Numero.OldValue) <> Numero.AsString) then
    begin
      Consulta := TUniQuery.Create(nil);
      try
        Consulta.Connection := ConexionEscritura;
        Consulta.SQL.Text :=
          'SELECT 1 WHERE EXISTS (SELECT 1 FROM fza_facturas_compra_lineas ' +
          'WHERE SERIE_FACC_FACCLIN = :SERIE AND NUMERO_FACC_FACCLIN = :NUM) ' +
          'OR EXISTS (SELECT 1 FROM fza_albaranes_compra ' +
          'WHERE SERIE_FAC_ALBC = :SERIE AND NUMERO_FAC_ALBC = :NUM) ' +
          'OR EXISTS (SELECT 1 FROM fza_efectos_compra ' +
          'WHERE SERIE_FACC_EFEC = :SERIE AND NUMERO_FACC_EFEC = :NUM)';
        Consulta.ParamByName('SERIE').AsString := VarToStr(Serie.OldValue);
        Consulta.ParamByName('NUM').AsString := VarToStr(Numero.OldValue);
        Consulta.Open;
        if not Consulta.IsEmpty then
          raise EValidacionBBDD.Create(SIdentidadFacturaCompraConDetalle);
      finally
        Consulta.Free;
      end;
    end;
  end;
end;

procedure TdmFacturasCompra.ExigirFacturaCompraAbiertaParaCambios(
  DataSet: TDataSet);
var
  oCampo: TField;
  sNombre: string;
  bCambiado: Boolean;
  iCampo: Integer;
begin
  if (DataSet.State = dsEdit) and
     SameText(Trim(VarToStr(DataSet.FieldByName('ESTADO_FACC').OldValue)),
       'CERRADA') and
     SameText(Trim(DataSet.FieldByName('ESTADO_FACC').AsString),
       'CERRADA') then
  begin
    bCambiado := False;
    for iCampo := 0 to DataSet.FieldCount - 1 do
    begin
      oCampo := DataSet.Fields[iCampo];
      sNombre := UpperCase(oCampo.FieldName);
      if (oCampo.FieldKind = fkData) and
         not sNombre.StartsWith('TOTAL_') and
         not sNombre.StartsWith('PORCENTAJE_IVA') and
         not sNombre.StartsWith('PORCENTAJE_RE') and
         not sNombre.StartsWith('INSTANTE_') and
         not sNombre.StartsWith('USUARIO_') and
         (sNombre <> 'CONTADOR_LINEAS_FACC') and
         not VarSameValue(oCampo.OldValue, oCampo.Value) then
        bCambiado := True;
    end;
    if bCambiado then
      raise EValidacionBBDD.Create(SErrorFacturaCompraCerradaModificada);
  end;
end;

function TdmFacturasCompra.CabeceraBloqueadaPorEscrituraDetalle: Boolean;
begin
  // La guarda de la línea verificó y bloqueó la cabecera antes de que
  // reservar el lote cambiara la auditoría dentro de esta transacción.
  Result := FGrabandoTotalesTrasLinea and
    GrabaCabeceraEnTransaccionExterna and
    not unqryFacturasCompraLineas.CachedUpdates;
end;

procedure TdmFacturasCompra.GrabarTotalesCabeceraTrasLinea;
begin
  if (not FGrabandoTotalesTrasLinea) and
     (unqryTablaG.State = dsEdit) and
     (Trim(unqryTablaG.FieldByName('NUMERO_FACC').AsString) <> '') and
     (Trim(unqryTablaG.FieldByName('NUMERO_FACC').AsString) <> '0') then
  begin
    FGrabandoTotalesTrasLinea := True;
    try
      unqryTablaG.Post;
    finally
      FGrabandoTotalesTrasLinea := False;
    end;
  end;
end;

procedure TdmFacturasCompra.GetCodigoAutoFacturaCompra;
var
  iNumero: Int64;
  sNumero: string;
begin
  unstrdprcGetContadorFacc.Params.Clear;
  unstrdprcGetContadorFacc.Params.CreateParam(
    ftString, 'pserie', ptInput);
  unstrdprcGetContadorFacc.Params.CreateParam(
    ftString, 'ptipodoc', ptInput);
  unstrdprcGetContadorFacc.Params.CreateParam(
    ftString, 'pEMPRESA_CONTADOR', ptInput);
  unstrdprcGetContadorFacc.Params.CreateParam(
    ftString, 'pUSUARIOMODIF', ptInput);
  unstrdprcGetContadorFacc.Params.CreateParam(
    ftString, 'pcont', ptOutput);
  unstrdprcGetContadorFacc.ParamByName('pserie').AsString :=
    unqryTablaG.FieldByName('SERIE_FACC').AsString;
  unstrdprcGetContadorFacc.ParamByName('ptipodoc').AsString :=
    CrearConfiguracionDocumento(tdFactura, sdCompra).TipoContador;
  unstrdprcGetContadorFacc.ParamByName('pUSUARIOMODIF').AsString :=
    IdentidadSesion.Usuario;
  unstrdprcGetContadorFacc.ParamByName(
    'pEMPRESA_CONTADOR').AsString :=
    unqryTablaG.FieldByName('CODIGO_EMP_FACC').AsString;
  EjecutarContadorDocumento(unstrdprcGetContadorFacc);
  sNumero := Trim(
    unstrdprcGetContadorFacc.ParamByName('pcont').AsString);
  if (sNumero = '') or (not TryStrToInt64(sNumero, iNumero)) or
     (iNumero <= 0) then
    raise Exception.Create(Format(SErrorContadorFacturaCompra,
      [unqryTablaG.FieldByName('SERIE_FACC').AsString,
       unqryTablaG.FieldByName('CODIGO_EMP_FACC').AsString]));
  unqryTablaG.FieldByName('NUMERO_FACC').AsString := sNumero;
end;

procedure TdmFacturasCompra.AsignarCompraDirecta(AValor: Boolean);
begin
  FEsCompraDirecta := AValor;
  if AValor then
  begin
    unqryPrvDataFacc.Filter := 'ESFACTURACION_DIRECTA_PRV = ''S''';
    unqryPrvDataFacc.Filtered := True;
  end;
end;

function TdmFacturasCompra.DatosBusquedaProveedoresDirectos: TDataSet;
begin
  if not Assigned(FProveedoresDirectosBusqueda) then
  begin
    FProveedoresDirectosBusqueda := TUniQuery.Create(Self);
    FProveedoresDirectosBusqueda.Connection := ConexionEscritura;
  end;
  FProveedoresDirectosBusqueda.Close;
  if CampoEmisorCompra(unqryTablaG) = 'CODIGO_CLI_FACC' then
    FProveedoresDirectosBusqueda.SQL.Text := SQL_CLIENTES_AGRICULTORES
  else
    FProveedoresDirectosBusqueda.SQL.Text :=
      'SELECT CODIGO_PRV_PRV, NOMBRE_PRV, RAZON_SOCIAL_PRV, NIF_PRV, ' +
      'MOVIL_PRV, EMAIL_PRV FROM fza_proveedores ' +
      'WHERE ESFACTURACION_DIRECTA_PRV = ''S'' ' +
      'AND COALESCE(ESACTIVO_PRV, ''S'') = ''S'' ' +
      'ORDER BY RAZON_SOCIAL_PRV';
  FProveedoresDirectosBusqueda.Open;
  Result := FProveedoresDirectosBusqueda;
end;

procedure TdmFacturasCompra.ActualizarDatosEmisor;
var
  sSql: string;
  bAgricola: Boolean;
begin
  bAgricola := CampoEmisorCompra(unqryTablaG) = 'CODIGO_CLI_FACC';
  if bAgricola then
    // El combo lee la misma columna de nombre que con proveedores.
    sSql := 'SELECT A.*, ' + SqlNombreMostradoProveedor('A') +
      ' AS ' + CAMPO_NOMBRE_MOSTRADO_PRV + ', ' +
      SqlColumnaBusquedaProveedor('A') +
      ' FROM (' + SQL_CLIENTES_AGRICULTORES + ') A ' +
      'ORDER BY A.CODIGO_PRV_PRV'
  else
    sSql := SqlLookupProveedores;
  if Trim(unqryPrvDataFacc.SQL.Text) <> sSql then
  begin
    unqryPrvDataFacc.Close;
    unqryPrvDataFacc.Filtered := False;
    unqryPrvDataFacc.SQL.Text := sSql;
    if FEsCompraDirecta and not bAgricola then
    begin
      unqryPrvDataFacc.Filter := 'ESFACTURACION_DIRECTA_PRV = ''S''';
      unqryPrvDataFacc.Filtered := True;
    end;
    unqryPrvDataFacc.Open;
  end;
end;

procedure TdmFacturasCompra.CargarSeriesCompra(AElementos: TStrings);
begin
  CargarSeriesModalidadCompra(ConexionEscritura,
    unqryTablaG.FieldByName('CODIGO_EMP_FACC').AsString,
    ModalidadCompra(unqryTablaG.FieldByName('MODALIDAD_FACC').AsString),
    AElementos, unqryTablaG.FieldByName('CODIGO_PRV_FACC').AsString);
end;

procedure TdmFacturasCompra.ActualizarModalidadCompra;
begin
  if unqryTablaG.State in dsEditModes then
  begin
    ProponerSerieCompraDirecta(ConexionEscritura, unqryTablaG,
      IdentidadSesion.Usuario);
    CalcularTotalesFacturaCompra;
  end;
end;

procedure TdmFacturasCompra.CalcularTotalesFacturaCompra;
begin
  // Los posts del desempaquetado ATTR no alteran importes: saltar el
  // recalculo por linea (cascada de consultas de IVA al navegar).
  if not FDesempaquetandoAtributos then
  begin
    CalcularTotalesDocumentoCompra(
      CrearLecturasImpuestos(ConexionEscritura), unqryTablaG,
      unqryFacturasCompraLineas, 'FACC', 'TOTAL_FACCLIN',
      'TIPO_IVA_ARTICULO_FACCLIN', 'PORCENTAJE_IVA_FACCLIN');
    AplicarCompensacionCompraDirecta(unqryTablaG);
  end;
end;

function TdmFacturasCompra.CantidadTotalFactura: Double;
var
  Consulta: TUniQuery;
begin
  Result := 0;
  if unqryTablaG.Active and not unqryTablaG.IsEmpty and
     (unqryTablaG.State <> dsInsert) then
  begin
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := ConexionEscritura;
      Consulta.SQL.Text := 'SELECT COALESCE(SUM(CANTIDAD_FACCLIN), 0) ' +
        'FROM fza_facturas_compra_lineas ' +
        'WHERE SERIE_FACC_FACCLIN = :SERIE AND NUMERO_FACC_FACCLIN = :NUMERO';
      Consulta.ParamByName('SERIE').AsString :=
        unqryTablaG.FieldByName('SERIE_FACC').AsString;
      Consulta.ParamByName('NUMERO').AsString :=
        unqryTablaG.FieldByName('NUMERO_FACC').AsString;
      Consulta.Open;
      Result := Consulta.Fields[0].AsFloat;
    finally
      Consulta.Free;
    end;
  end;
end;

procedure TdmFacturasCompra.PrepararPrint(const ASerie, ANumero: string);
var
  Config: TConfiguracionDocumento;
begin
  unqryCabFaccPrint.Close;
  unqryCabFaccPrint.ParamByName('SERIE_FACC').AsString  := ASerie;
  unqryCabFaccPrint.ParamByName('NUMERO_FACC').AsString := ANumero;
  unqryCabFaccPrint.Open;
  // FZ-ISSUE-1127: mismas líneas y guías que el albarán de compra. Con más
  // tallas de las que caben, cada sistema se reparte en varias guías.
  Config := CrearConfiguracionDocumento(tdFactura, sdCompra);
  unqryLinFaccPrint.Close;
  unqryLinFaccPrint.SQL.Text := SqlImpresionHorizontalCompra(Config, False);
  unqryLinFaccPrint.ParamByName('SERIE').AsString := ASerie;
  unqryLinFaccPrint.ParamByName('NUMERO').AsString := ANumero;
  unqryLinFaccPrint.Open;
  unqryGuiasFaccPrint.Close;
  unqryGuiasFaccPrint.SQL.Text := SqlImpresionHorizontalCompra(Config, True);
  unqryGuiasFaccPrint.ParamByName('SERIE').AsString := ASerie;
  unqryGuiasFaccPrint.ParamByName('NUMERO').AsString := ANumero;
  unqryGuiasFaccPrint.Open;
end;

procedure TdmFacturasCompra.CargarAlmacenesDelFactura(
                                      const ASerie, ANumero: string;
                                      ALV: TObject);
var
  oQry  : TUniQuery;
  oLv   : TcxListView;
  oItem : TListItem;
begin
  if ALV is TcxListView then
  begin
    oLv := TcxListView(ALV);
    oLv.Items.BeginUpdate;
    try
      oLv.Items.Clear;
      oQry := TUniQuery.Create(nil);
      try
        oQry.Connection := ConexionEscritura;
        oQry.SQL.Text :=
          'SELECT DISTINCT L.CODIGO_ALMACEN_FACCLIN AS COD, ' +
          '       COALESCE(A.NOMBRE_ALM_ALM, ' +
          'L.CODIGO_ALMACEN_FACCLIN) AS NOM ' +
          '  FROM fza_facturas_compra_lineas L ' +
          '  LEFT JOIN fza_almacenes A ON A.CODIGO_ALM_ALM = ' +
          'L.CODIGO_ALMACEN_FACCLIN ' +
          ' WHERE L.SERIE_FACC_FACCLIN = :s ' +
          'AND L.NUMERO_FACC_FACCLIN = :n ' +
          '   AND COALESCE(L.CODIGO_ALMACEN_FACCLIN, '''') <> '''' ' +
          ' ORDER BY COD';
        oQry.ParamByName('s').AsString := ASerie;
        oQry.ParamByName('n').AsString := ANumero;
        oQry.Open;
        while not oQry.Eof do
        begin
          oItem := oLv.Items.Add;
          oItem.Caption := oQry.FieldByName('COD').AsString;
          oItem.SubItems.Add(oQry.FieldByName('NOM').AsString);
          oItem.Checked := True;
          oQry.Next;
        end;
      finally
        FreeAndNil(oQry);
      end;
    finally
      oLv.Items.EndUpdate;
    end;
  end;
end;

procedure TdmFacturasCompra.CrearDataSetEtiquetasAlb(ADmArt: TObject;
                                  const ASerie, ANumero,
                                        ACodTarifa, AAlmacenesCsv: string;
                                  AFecha: TDateTime);
var
  oDmArt  : TdmArticulos;
  sSkus   : string;
begin
  // Reutilizamos el dataset / lookup de etiquetas del DM de articulos
  // (cdsEtiquetasArt, unqryArtPrint, fxdsEtiquetasArt) para que el
  // mismo .fr3 sirva en ambos modales. La query base filtra YA en
  // servidor por SKU IN (...) — la version anterior cargaba todos y
  // filtraba en cliente, tardaba 10 s sobre una BBDD con muchos SKUs.
  if ADmArt is TdmArticulos then
  begin
    oDmArt := TdmArticulos(ADmArt);
    sSkus  := ObtenerSkusFacturaCsv(ASerie, ANumero);
    if sSkus <> '' then
    begin
      oDmArt.CrearDataSetEtiquetasArt('', ACodTarifa, AAlmacenesCsv,
        AFecha, sSkus);
    end;
  end;
end;

function TdmFacturasCompra.ObtenerSkusFacturaCsv(
                                  const ASerie, ANumero: string): string;
var
  oQry : TUniQuery;
begin
  // Devuelve una lista de SKUs lista para inyectar en un IN (...) SQL:
  // ''SKU1'',''SKU2'',... — cada uno entrecomillado y escapado.
  Result := '';
  oQry := TUniQuery.Create(nil);
  try
    oQry.Connection := ConexionEscritura;
    oQry.SQL.Text :=
      'SELECT DISTINCT CODIGO_UNIDAD_FACCLIN ' +
      '  FROM fza_facturas_compra_lineas ' +
      ' WHERE SERIE_FACC_FACCLIN = :s AND NUMERO_FACC_FACCLIN = :n ' +
      '   AND COALESCE(CODIGO_UNIDAD_FACCLIN, '''') <> ''''';
    oQry.ParamByName('s').AsString := ASerie;
    oQry.ParamByName('n').AsString := ANumero;
    oQry.Open;
    while not oQry.Eof do
    begin
      if Result <> '' then Result := Result + ',';
      Result := Result + QuotedStr(
        oQry.FieldByName('CODIGO_UNIDAD_FACCLIN').AsString);
      oQry.Next;
    end;
  finally
    FreeAndNil(oQry);
  end;
end;

procedure TdmFacturasCompra.PrepararPrintSku(const ASerie, ANumero: string);
begin
  unqryCabFaccPrint.Close;
  unqryCabFaccPrint.ParamByName('SERIE_FACC').AsString  := ASerie;
  unqryCabFaccPrint.ParamByName('NUMERO_FACC').AsString := ANumero;
  unqryCabFaccPrint.Open;
  unqryLinFaccSkuPrint.Close;
  unqryLinFaccSkuPrint.ParamByName('SERIE_FACC').AsString  := ASerie;
  unqryLinFaccSkuPrint.ParamByName('NUMERO_FACC').AsString := ANumero;
  unqryLinFaccSkuPrint.ParamByName('ES_REAGP').AsInteger := Ord(
    ModalidadCompra(unqryCabFaccPrint.FieldByName('MODALIDAD_FACC').AsString)
      = mcdReagp);
  unqryLinFaccSkuPrint.Open;
end;

// Contrato ColumnSKUcxGrid: desglosa el SKU (ART/COLOR/TALLA) en las
// columnas reales ATTR1..5_VALOR_FACCLIN + NUM_ATRIBUTOS_FACCLIN.
// Idempotente POR COMPARACION (mismo criterio que albaranes de compra):
// solo edita la linea si algun ATTR o el numero de atributos difiere.
procedure TdmFacturasCompra.DesempaquetarAtributosLineas;
begin
  if unqryFacturasCompraLineas.Active and
     not SameText(unqryTablaG.FieldByName('ESTADO_FACC').AsString,
       'CERRADA') and
     (not unqryFacturasCompraLineas.IsEmpty) and
     (unqryFacturasCompraLineas.FindField('ATTR1_VALOR_FACCLIN') <> nil) and
     (unqryFacturasCompraLineas.FindField(
        'NUM_ATRIBUTOS_FACCLIN') <> nil) and
     (not unqryFacturasCompraLineas.ReadOnly) then
  begin
    // Evita recálculos fiscales y movimientos durante los Post descriptivos.
    FDesempaquetandoAtributos := True;
    try
      DesempaquetarAtributosLineasSku(unqryFacturasCompraLineas, 'FACCLIN',
        TRepositorioArticulosAtributos.Create(unqryFacturasCompraLineas.Connection));
    finally
      FDesempaquetandoAtributos := False;
    end;
  end;
end;

initialization
  RegistrarDataModule(TdmFacturasCompra);
end.
