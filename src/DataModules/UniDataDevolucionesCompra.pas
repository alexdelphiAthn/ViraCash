{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataDevolucionesCompra                                     }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       22/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de DEVOLUCIONES A PROVEEDOR (devoluciones de compra).         }
{    Espejo de UniDataAlbaranesCompra: misma cabecera + lineas sobre           }
{    proveedor y precio de compra. Sincroniza movimientos de salida DC         }
{    desde la cabecera y lineas actuales del documento.                        }
{******************************************************************************}
unit UniDataDevolucionesCompra;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, System.Variants,
  System.Generics.Collections,
  Vcl.ComCtrls, cxListView,
  Data.DB, MemDS, DBAccess, Uni,
  frxClass, frxDBSet,
  UniDataGen, UniDataArticulos, inLibUser, inLibLotesLineaDocumento,
  inLibDevolucionesCompraStock;

type
  TdmDevolucionesCompra = class(TdmBase)
    unqryDevolucionesCompraLineas: TUniQuery;
    dsDevolucionesCompraLineas:    TDataSource;
    unqryEmpDataDevc:           TUniQuery;
    unqryPrvDataDevc:           TUniQuery;
    dsPrvDataDevc:              TDataSource;
    unqryArtDataLinDevc:        TUniQuery;
    unqrySkusDevc:              TUniQuery;
    unqryAlmacenesDevc:         TUniQuery;
    dsAlmacenesDevc:            TDataSource;
    unqryFormasPago: TUniQuery;
    dsFormasPago: TDataSource;
    unqryMovimientosProveedor:  TUniQuery;
    dsMovimientosProveedor:     TDataSource;
    unstrdprcGetContadorDevc:   TUniStoredProc;
    // Definicion de atributos del articulo padre (para columnas
    // dinamicas ATTR1..ATTR5 en modo "atributo por columna").
    unqryDefArticuloDevc:       TUniQuery;
    // Datasets para impresion del devolucion via FastReport. Mismo patron
    // que TdmComprasSesiones (unqry*Print -> ds*Print -> fxds*). El
    // .fr3 embebido en el modal inMtoModalImpDevCompra.dfm los
    // referencia por UserName ('Devolucion', 'LineasDevolucion').
    unqryCabDevcPrint:          TUniQuery;
    dsCabDevcPrint:             TDataSource;
    fxdsCabDevc:                TfrxDBDataset;
    unqryLinDevcPrint:          TUniQuery;
    dsLinDevcPrint:             TDataSource;
    fxdsLinDevc:                TfrxDBDataset;
    unqryGuiasDevcPrint:        TUniQuery;
    dsGuiasDevcPrint:           TDataSource;
    fxdsGuiasDevc:              TfrxDBDataset;
    // Lineas "planas" (una fila por SKU sin pivotar por talla) para el
    // formato vertical estilo factura.
    unqryLinDevcSkuPrint:       TUniQuery;
    dsLinDevcSkuPrint:          TDataSource;
    fxdsLinDevcSku:             TfrxDBDataset;
    procedure DataModuleCreate(Sender: TObject);
    procedure DataModuleDestroy(Sender: TObject);
    procedure unqryTablaGAfterInsert(DataSet: TDataSet);
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
    procedure unqryTablaGAfterPost(DataSet: TDataSet);
    procedure unqryTablaGBeforeDelete(DataSet: TDataSet);
    procedure unqryDevolucionesCompraLineasAfterInsert(DataSet: TDataSet);
    procedure unqryDevolucionesCompraLineasBeforePost(DataSet: TDataSet);
    procedure unqryDevolucionesCompraLineasAfterPost(DataSet: TDataSet);
    procedure unqryDevolucionesCompraLineasAfterDelete(DataSet: TDataSet);
  private
    // True mientras DesempaquetarAtributosLineas postea lineas: cambio
    // puramente descriptivo que NO debe disparar la logica fiscal ni
    // la sincronizacion de movimientos (cascada por linea al navegar).
    FDesempaquetandoAtributos: Boolean;
    // F-LOTEC-013: lote de las líneas (nil = como siempre).
    FLotesLineas: TLotesLineasDocumento;
    FEntradaPorTallas: Boolean;
    FTransaccionLineaPropia: Boolean;
    FNivelPostLinea: Integer;
    FBorrandoLinea: Boolean;
    // Un borrado de varias tallas pregunta una vez por abono.
    FAvisoAbonoUnico: Boolean;
    FAbonoConfirmado: string;
    // Devolución y abono para los que ya se ha aceptado añadir líneas.
    FAltaAbonoConfirmada: string;
    // Empresa para la que se propuso la serie del alta.
    FEmpresaSerieAlta: string;
    function SerieAlta(const AEmpresa, AAlmacen: string): string;
    procedure CambioImporteLinea(Sender: TObject; Campo: TField);
    procedure IniciarTransaccionLinea;
    procedure ConfirmarTransaccionLinea;
    procedure CancelarTransaccionLinea;
    procedure ErrorPostLinea(DataSet: TDataSet; E: EDatabaseError;
      var Action: TDataAction);
    procedure CancelarLineaVaciaDiferida;
    procedure AsignarNumeroLineaDevolucionCompra(DataSet: TDataSet);
    function CampoVistaCabeceraPrintExiste(const ACampo: string): Boolean;
    function HayLineasMovimiento(const ASerie, ANumero: string): Boolean;
    procedure PrepararSQLCabeceraPrint;
    function ObtenerSkusDevolucionCsv(const ASerie, ANumero: string): string;
    procedure RefrescarMovimientosProveedor;
    procedure ValidarAltaLinea(DataSet: TDataSet);
    procedure ConfirmarStockLinea(ALinea: TDataSet);
    function AbonoLinea(ALinea: TDataSet): string;
    function ClaveAltaAbonada: string;
    procedure ConfirmarLineaAbonada(ALinea: TDataSet;
      const APregunta: string);
    procedure IniciarBorradoLinea(DataSet: TDataSet);
    function LineaTieneCeldasPivote(DataSet: TDataSet): Boolean;
  protected
    procedure DespuesConfirmarGuardadoDocumento(ADatos: TDataSet); override;
  public
    OnConfirmarStock: TFunc<string, Boolean>;
    OnConfirmarAbono: TFunc<string, Boolean>;
    destructor Destroy; override;
    procedure ValidarCabeceraDevolucion;
    // FZ-ISSUE-3065. Avisa si la línea ya está abonada. Lanza
    // EStockNoConfirmado, que no enseña nada, si no se confirma.
    procedure ValidarBorradoLinea(DataSet: TDataSet);
    procedure AgruparAvisosAbono(AAgrupar: Boolean);
    // FZ-ISSUE-3067. Avisa de que lo que se añade no está en el abono.
    // Pregunta una vez por devolución mientras se trabaja en ella, para
    // no cortar una tanda de lecturas. ALinea = nil fuera de un Post.
    procedure ConfirmarAltaAbonada(ALinea: TDataSet);
    procedure OlvidarAltaAbonada;
    procedure AgregarLineaDesdeAlbaran(AOrigen: TDataSet; ACantidad: Double;
      const APrepararCabecera: TProc);
    procedure ConfigurarLotesLineas(
      const AConfig: TConfiguracionLotesLineas);
    property EntradaPorTallas: Boolean read FEntradaPorTallas
      write FEntradaPorTallas;
    // Documento actual para el lote de las líneas (tipo DC).
    function DocumentoLotes: TDocumentoLineaLote;
    procedure GetCodigoAutoDevolucionCompra;
    procedure CalcularTotalesDevolucionCompra;
    function AplicarStock(
      const APersistencia: IPersistenciaStockDevolucionCompra;
      const AParametros: TParametrosStockDevolucionCompra;
      out ALineas: Integer): TEstadoStockDevolucionCompra;
    function DevolverStockCompleto(
      const APersistencia: IPersistenciaStockDevolucionCompra;
      AModo: TModoStockDevolucionCompra; const AArticulo, ALote: string;
      out ALineas: Integer): TEstadoStockDevolucionCompra;
    // Numero total de prendas (suma CANTIDAD_DEVCLIN de todas las lineas).
    // Se muestra en la pestana Totales; no se persiste en BBDD.
    function TotalPrendasDevolucion: Double;
    // Contrato ColumnSKUcxGrid: desglosa el SKU ART/COLOR/TALLA en las
    // columnas reales ATTR1..5_VALOR_DEVCLIN + NUM_ATRIBUTOS_DEVCLIN
    // (idempotente por comparacion, mismo criterio que albaranes compra).
    procedure DesempaquetarAtributosLineas;
    procedure SincronizarMovimientos;
    // Abre unqryCabDevcPrint y unqryLinDevcPrint con los parametros
    // del devolucion a imprimir. Mismo nombre/firma que en sesiones.
    procedure PrepararPrint(const ASerie, ANumero: string);
    // Version SKU (lineas planas, sin pivote talla) para el modal
    // vertical estilo factura.
    procedure PrepararPrintSku(const ASerie, ANumero: string);
    // Carga en el listview los almacenes distintos que aparecen en las
    // lineas del devolucion (usado por el modal de pegatinas).
    procedure CargarAlmacenesDelDevolucion(const ASerie, ANumero: string;
                                         ALV: TObject);
    // Crea el dataset cdsEtiquetasArt del DM articulos filtrado a los
    // SKUs del devolucion. Reutiliza la query base de etiquetas anyadiendo
    // un WHERE por SKU IN (SELECT ... FROM devoluciones_compra_lineas).
    procedure CrearDataSetEtiquetasAlb(ADmArt: TObject;
                                        const ASerie, ANumero,
                                              ACodTarifa, AAlmacenesCsv: string;
                                        AFecha: TDateTime);
    procedure OpenTables;
    procedure RefrescarAlmacenes(const ACodigoEmpresa: string);
    // En un alta, la serie sigue a la empresa (FZ-ISSUE-2593).
    procedure ProponerSerieAlElegirEmpresa;
    function TieneLineasOrigenRecepcion: Boolean;
    // Override: abre las queries detalle tras unqryTablaG. Llamada
    // desde TfrmMtoGen.AbrirTablaPrincipalAsync.
    // El form empuja su dsTablaG; el DM ya no usa GetOwnerForm.
    procedure AsignarMaestroCabecera(ADataSource: TDataSource); override;
    procedure AbrirDetalles; override;
  private
    // Conexion por la que salen la transaccion, los bloqueos y las
    // lecturas de la operacion: la misma que usan los datasets.
    function ConexionEscritura: TUniConnection;
  end;

implementation

uses
  UniDataArticulosAtributosRepositorio,
  UniDataProveedoresTexto,
  UniDataCodigosBarrasLote,
  inLibLineaSku,
  inLibValoresAutomaticos, UniDataValoresAutomaticosRepositorio,
  System.Diagnostics, System.UITypes,
  UniDataAperturaConsultas,
  inLibDevolucionesCompraMovimientos,
  UniDataDevolucionesCompraMovimientos,
  inLibContadorLineas, inLibDatasets,
  UniDataSeriesEmpresaRepositorio,
  UniDataContadorLineasRepositorio,
  inLibComprasImpuestos, UniDataImpuestosRepositorio,
  inLibData, UniDataAlmacenesEmpresaRepositorio,
  inLibArticulosValidadorIntf,
  UniDataArticulosValidadorRepositorio,
  inLibMsgCompras, inLibErroresBBDD, inLibDocumento, inLibDocumentoIntf,
  UniDataDatosProveedorDocumento, UniDataInformeDocumento,
  UniDataDevolucionesCompraRepositorio, inLibFiltroUsuario,
  UniDataReposicionAutomatica, inLibPrestaShopColaSenal,
  UniDataNumeracionDocumentos;

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

function TdmDevolucionesCompra.ConexionEscritura: TUniConnection;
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

const
  SQL_CABECERA_DEVOLUCION =
    'SELECT D.*, COALESCE(R.TOTAL_PRENDAS_DEVC, 0) AS TOTAL_PRENDAS_DEVC ' +
    'FROM fza_devoluciones_compra D ' +
    'LEFT JOIN (SELECT L.SERIE_DEVC_DEVCLIN, L.NUMERO_DEVC_DEVCLIN, ' +
    'SUM(CASE WHEN COALESCE(U.DECIMALES_UNIMED, 0) = 0 ' +
    'THEN COALESCE(L.TOTAL_UNIDADES_DEVCLIN, L.CANTIDAD_DEVCLIN, 0) ' +
    'ELSE 0 END) AS TOTAL_PRENDAS_DEVC ' +
    'FROM fza_devoluciones_compra_lineas L LEFT JOIN fza_unidades_medida U ' +
    'ON U.CODIGO_UNIMED = L.TIPO_CANTIDAD_ARTICULO_DEVCLIN ' +
    'GROUP BY L.SERIE_DEVC_DEVCLIN, L.NUMERO_DEVC_DEVCLIN) R ' +
    'ON R.SERIE_DEVC_DEVCLIN = D.SERIE_DEVC ' +
    'AND R.NUMERO_DEVC_DEVCLIN = D.NUMERO_DEVC';

procedure TdmDevolucionesCompra.DespuesConfirmarGuardadoDocumento(
  ADatos: TDataSet);
begin
  inherited;
  if (ADatos = unqryDevolucionesCompraLineas) and
     not FDesempaquetandoAtributos then
  begin
    AnotarGuardadoInmediatoLinea;
    SolicitarProcesadoPrestaShop;
  end;
end;

procedure TdmDevolucionesCompra.CambioImporteLinea(Sender: TObject;
  Campo: TField);
begin
  ActualizarImporteLineaCompra(Campo, 'DEVCLIN');
end;

procedure TdmDevolucionesCompra.DataModuleCreate(Sender: TObject);
begin
  inherited;
  unqryTablaG.SQL.Text := SQL_CABECERA_DEVOLUCION +
    ' ORDER BY D.INSTANTE_MOVIMIENTO_DEVC DESC, D.NUMERO_DEVC DESC';
  unqryTablaG.SQLRefresh.Text := SQL_CABECERA_DEVOLUCION +
    ' WHERE D.SERIE_DEVC = :SERIE_DEVC AND D.NUMERO_DEVC = :NUMERO_DEVC';
  ConfigurarCabeceraDocumento('fza_devoluciones_compra',
    'SERIE_DEVC;NUMERO_DEVC', True);
  ConfigurarDetalleDocumento(unqryDevolucionesCompraLineas,
    'fza_devoluciones_compra_lineas',
    'SERIE_DEVC_DEVCLIN;NUMERO_DEVC_DEVCLIN;LINEA_DEVCLIN', True);
  // FZ-ISSUE-154: el borrado de la cabecera, todo o nada.
  unqryTablaG.AfterDelete := ConfirmarBorradoTransaccional;
  unqryTablaG.OnDeleteError := ErrorBorradoTransaccional;
  unqryTablaG.Connection                := ConexionPrincipal;
  unqryDevolucionesCompraLineas.Connection := ConexionPrincipal;
  dsDevolucionesCompraLineas.OnDataChange := CambioImporteLinea;
  unqryDevolucionesCompraLineas.BeforeInsert := ValidarAltaLinea;
  unqryDevolucionesCompraLineas.BeforeDelete := IniciarBorradoLinea;
  unqryDevolucionesCompraLineas.KeyFields :=
    'SERIE_DEVC_DEVCLIN;NUMERO_DEVC_DEVCLIN;LINEA_DEVCLIN';
  unqryDevolucionesCompraLineas.OnPostError := ErrorPostLinea;
  unqryDevolucionesCompraLineas.OnDeleteError := ErrorPostLinea;
  unqryDevolucionesCompraLineas.SQLDelete.Text :=
    'DELETE FROM fza_devoluciones_compra_lineas ' +
    ' WHERE SERIE_DEVC_DEVCLIN = :Old_SERIE_DEVC_DEVCLIN ' +
    '   AND NUMERO_DEVC_DEVCLIN = :Old_NUMERO_DEVC_DEVCLIN ' +
    '   AND LINEA_DEVCLIN = :Old_LINEA_DEVCLIN';
  unqryEmpDataDevc.Connection           := ConexionPrincipal;
  unqryPrvDataDevc.Connection           := ConexionPrincipal;
  // Lookup completo de proveedores (NOMBRE_PRV + RAZON_SOCIAL_PRV) para
  // el rotulo resuelto de la cabecera y para el combo de busqueda
  // incremental por codigo (cbbCODIGO_PRV_DEVC). Se abre una vez y se
  // recorre con Locate; no depende del proveedor de la devolucion en
  // pantalla.
  unqryPrvDataDevc.SQL.Text := SqlLookupProveedores;
  unqryPrvDataDevc.Open;
  unqryArtDataLinDevc.Connection        := ConexionPrincipal;
  unqrySkusDevc.Connection              := ConexionPrincipal;
  unqryAlmacenesDevc.Connection         := ConexionPrincipal;
  unqryFormasPago.Connection := ConexionPrincipal;
  unqryMovimientosProveedor.Connection  := ConexionPrincipal;
  unstrdprcGetContadorDevc.Connection   := ConexionPrincipal;
  unqryDefArticuloDevc.Connection       := ConexionPrincipal;
  // Master-detail server-side: el WHERE del SQL toma los valores de
  // dsTablaG (master), evitando descargar fza_devoluciones_compra_lineas
  // entera y filtrar en cliente.
  VigilarTotalMaximoLinea(unqryDevolucionesCompraLineas, 'TOTAL_DEVCLIN');
end;

procedure TdmDevolucionesCompra.AsignarMaestroCabecera(
  ADataSource: TDataSource);
begin
  inherited;
  unqryDevolucionesCompraLineas.MasterSource := ADataSource;
  unqryMovimientosProveedor.MasterSource := ADataSource;
end;

procedure TdmDevolucionesCompra.DataModuleDestroy(Sender: TObject);
begin
  TThread.RemoveQueuedEvents(CancelarLineaVaciaDiferida);
  if Assigned(unqryDevolucionesCompraLineas) and
     unqryDevolucionesCompraLineas.Active then
    unqryDevolucionesCompraLineas.Close;
  if Assigned(unqryMovimientosProveedor) and
     unqryMovimientosProveedor.Active then
    unqryMovimientosProveedor.Close;
  inherited;
end;

procedure TdmDevolucionesCompra.CancelarLineaVaciaDiferida;
var
  oArticulo, oSku: TField;
begin
  if not (csDestroying in ComponentState) and
     Assigned(unqryDevolucionesCompraLineas) and
     unqryDevolucionesCompraLineas.Active and
     (unqryDevolucionesCompraLineas.State in dsEditModes) then
  begin
    oArticulo := unqryDevolucionesCompraLineas.FindField(
      'CODIGO_ART_DEVCLIN');
    oSku := unqryDevolucionesCompraLineas.FindField(
      'CODIGO_UNIDAD_DEVCLIN');
    if (oArticulo <> nil) and (oSku <> nil) and
       (Trim(oArticulo.AsString) = '') and
       (Trim(oSku.AsString) = '') then
      unqryDevolucionesCompraLineas.Cancel;
  end;
end;

procedure TdmDevolucionesCompra.OpenTables;
begin
  // Delegamos en AbrirDetalles para unificar logging y cronometro.
  AbrirDetalles;
end;

procedure TdmDevolucionesCompra.AbrirDetalles;
const
  TAG = 'DevolucionesCompra.AbrirDetalles';
var
  sw: TStopwatch;
begin
  inherited;
  sw := TStopwatch.StartNew;
  RefrescarAlmacenes(UbicacionSesion.Empresa);
  AbrirConsultaConTiempo(
    unqryFormasPago, TAG, 'unqryFormasPago', RegistroLog);
  AbrirConsultaConTiempo(
    unqryDevolucionesCompraLineas, TAG,
    'unqryDevolucionesCompraLineas', RegistroLog);
  AbrirConsultaConTiempo(
    unqryMovimientosProveedor, TAG, 'unqryMovimientosProveedor',
    RegistroLog);
  RegistroLog.RegistrarRendimiento(TAG, 'TOTAL', sw.ElapsedMilliseconds);
end;

procedure TdmDevolucionesCompra.RefrescarAlmacenes(
                                                const ACodigoEmpresa: string);
var
  sEmpresa: string;
begin
  sEmpresa := Trim(ACodigoEmpresa);
  if sEmpresa = '' then
    sEmpresa := Trim(UbicacionSesion.Empresa);
  if (not unqryAlmacenesDevc.Active) or
     (not SameText(unqryAlmacenesDevc.ParamByName('EMPRESA').AsString,
                   sEmpresa)) then
  begin
    unqryAlmacenesDevc.Close;
    unqryAlmacenesDevc.ParamByName('EMPRESA').AsString := sEmpresa;
    unqryAlmacenesDevc.Open;
  end;
  if unqryTablaG.Active and
     (unqryTablaG.State in [dsInsert, dsEdit]) then
  begin
    AjustarEmpresaAlmacenDataSet(unqryTablaG.Connection, unqryTablaG,
      'CODIGO_EMP_DEVC', 'CODIGO_ALM_DEVC');
    if not unqryAlmacenesDevc.Locate('CODIGO_ALM_ALM',
       unqryTablaG.FieldByName('CODIGO_ALM_DEVC').AsString, []) then
    begin
      unqryAlmacenesDevc.First;
      if unqryAlmacenesDevc.IsEmpty then
        unqryTablaG.FieldByName('CODIGO_ALM_DEVC').Clear
      else
        unqryTablaG.FieldByName('CODIGO_ALM_DEVC').AsString :=
          unqryAlmacenesDevc.FieldByName('CODIGO_ALM_ALM').AsString;
    end;
  end;
end;

procedure TdmDevolucionesCompra.ValidarCabeceraDevolucion;
begin
  ExigirProveedorDevolucionCompra(
    unqryTablaG.FieldByName('CODIGO_PRV_DEVC').AsString);
  ExigirAlmacenSalidaDevolucionCompra(ConexionEscritura,
    unqryTablaG.FieldByName('CODIGO_EMP_DEVC').AsString,
    unqryTablaG.FieldByName('CODIGO_ALM_DEVC').AsString);
end;

procedure TdmDevolucionesCompra.ValidarAltaLinea(DataSet: TDataSet);
begin
  ValidarCabeceraDevolucion;
end;

// FZ-ISSUE-1003: con el almacen de salida, como el albaran de compra; sin
// el se proponia la primera serie DC de la empresa, aunque fuera de otra
// tienda.
function TdmDevolucionesCompra.SerieAlta(
  const AEmpresa, AAlmacen: string): string;
var
  TipoContador: string;
  Series: TStringList;
begin
  TipoContador := CrearConfiguracionDocumento(tdDevolucion, sdCompra)
    .TipoContador;
  Result := ObtenerSerieDefecto(ConexionEscritura, AEmpresa,
    TipoContador, AAlmacen);
  Series := TStringList.Create;
  try
    CargarSeriesEmpresa(ConexionEscritura, AEmpresa, TipoContador, Series);
    if Series.IndexOf(Result) < 0 then
    begin
      Result := '';
      if Series.Count > 0 then
        Result := Series[0];
    end;
  finally
    Series.Free;
  end;
  if Result = '-' then
    Result := '';
end;

procedure TdmDevolucionesCompra.ProponerSerieAlElegirEmpresa;
var
  sEmpresa: string;
begin
  if unqryTablaG.Active and (unqryTablaG.State = dsInsert) then
  begin
    sEmpresa := Trim(unqryTablaG.FieldByName('CODIGO_EMP_DEVC').AsString);
    if not SameText(sEmpresa, FEmpresaSerieAlta) then
    begin
      unqryTablaG.FieldByName('SERIE_DEVC').AsString := SerieAlta(sEmpresa,
        unqryTablaG.FieldByName('CODIGO_ALM_DEVC').AsString);
      FEmpresaSerieAlta := sEmpresa;
    end;
  end;
end;

procedure TdmDevolucionesCompra.unqryTablaGAfterInsert(DataSet: TDataSet);
var
  sAlmacenAlta: string;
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
  FieldByName('NUMERO_DEVC').AsString := '0';
  FEmpresaSerieAlta := Trim(UbicacionSesion.Empresa);
  sAlmacenAlta := AlmacenAltaDocumento;
  FieldByName('SERIE_DEVC').AsString := SerieAlta(FEmpresaSerieAlta,
    sAlmacenAlta);
    FieldByName('INSTANTE_MOVIMIENTO_DEVC').AsDateTime := Now;
    FieldByName('FECHA_DEVC').AsDateTime :=
      Trunc(FieldByName('INSTANTE_MOVIMIENTO_DEVC').AsDateTime);
    if FindField('ESTADO_DEVC') <> nil then
      FieldByName('ESTADO_DEVC').AsString := 'ABIERTO';
    if Trim(UbicacionSesion.Empresa) <> '' then
      FieldByName('CODIGO_EMP_DEVC').AsString := UbicacionSesion.Empresa
    else
      FieldByName('CODIGO_EMP_DEVC').AsString := '0';
    // El género sale del almacén visible, como propone el pedido de
    // compra; vacío, el ajuste de empresa ponía el primero (FZ-ISSUE-447).
    if (FindField('CODIGO_ALM_DEVC') <> nil) and
       (sAlmacenAlta <> '') then
      FieldByName('CODIGO_ALM_DEVC').AsString := sAlmacenAlta;
    FieldByName('CODIGO_PRV_DEVC').AsString := '0';
    if FindField('ESIVA_EXENTO_INTRACOMUNITARIO_DEVC') <> nil then
      FieldByName('ESIVA_EXENTO_INTRACOMUNITARIO_DEVC').AsString := 'N';
    if FindField('ESPIVOTE_HORIZONTAL_DEVC') <> nil then
      FieldByName('ESPIVOTE_HORIZONTAL_DEVC').AsString := 'N';
    AplicarRecargoComprasEmpresa(
      CrearLecturasImpuestos(ConexionEscritura), unqryTablaG,
      'CODIGO_EMP_DEVC', 'ESIVA_RECARGO_COMPRAS_DEVC');
  AplicarPorcentajesIvaCompra(
    CrearLecturasImpuestos(ConexionEscritura), unqryTablaG,
    'DEVC');
  RefrescarAlmacenes(
    DataSet.FieldByName('CODIGO_EMP_DEVC').AsString);
end;

procedure TdmDevolucionesCompra.unqryTablaGBeforePost(DataSet: TDataSet);
var
  oContador: TField;
begin
  // El repositorio de numeracion es el unico escritor del contador.
  // Excluirlo del DML automatico impide que un Post de cabecera lo rebaje.
  oContador := DataSet.FindField('CONTADOR_LINEAS_DEVC');
  if oContador <> nil then
  begin
    oContador.Required := False;
    oContador.ProviderFlags := [];
  end;
  inherited;
  if (DataSet.State = dsEdit) and
     ((VarToStr(DataSet.FieldByName('CODIGO_PRV_DEVC').OldValue) <>
       DataSet.FieldByName('CODIGO_PRV_DEVC').AsString) or
      (VarToStr(DataSet.FieldByName('CODIGO_EMP_DEVC').OldValue) <>
       DataSet.FieldByName('CODIGO_EMP_DEVC').AsString)) and
     TieneLineasOrigenRecepcion then
    raise Exception.Create(SErrorOrigenRecepcionNoDisponible);
  SincronizarInstanteMovimientoDocumento(
    DataSet, 'FECHA_DEVC', 'INSTANTE_MOVIMIENTO_DEVC');
  // Poder retirar la última salida de una devolución antigua inválida.
  if not FBorrandoLinea or HayLineasMovimiento(
    DataSet.FieldByName('SERIE_DEVC').AsString,
    DataSet.FieldByName('NUMERO_DEVC').AsString) then
    ValidarCabeceraDevolucion;
  if (DataSet.FindField('ESPIVOTE_HORIZONTAL_DEVC') <> nil) and
     (Trim(DataSet.FieldByName('ESPIVOTE_HORIZONTAL_DEVC').AsString) = '')
  then
    DataSet.FieldByName('ESPIVOTE_HORIZONTAL_DEVC').AsString := 'N';
  // FZ-ISSUE-249: datos del proveedor en la cabecera, como los de empresa.
  CopiarDatosProveedorDocumento(DataSet, 'DEVC');
  if (unqryTablaG.FieldByName('NUMERO_DEVC').AsString = '0') or
     (unqryTablaG.FieldByName('NUMERO_DEVC').AsString = '') then
    GetCodigoAutoDevolucionCompra;
  AplicarPorcentajesIvaCompra(
    CrearLecturasImpuestos(ConexionEscritura), unqryTablaG,
    'DEVC');
  CalcularTotalesDevolucionCompra;
end;

// Tras persistir la cabecera, reconstruimos los movimientos DC desde el
// documento actual. Cualquier excepcion se propaga al usuario (el Post
// original ya quedo aplicado, por lo que debe revisar y reintentar).
procedure TdmDevolucionesCompra.unqryTablaGAfterPost(DataSet: TDataSet);
begin
  inherited;
  SincronizarMovimientos;
end;

procedure TdmDevolucionesCompra.unqryTablaGBeforeDelete(DataSet: TDataSet);
var
  q: TUniQuery;
  sNumero: string;
  sSerie: string;
  iBloqueos: Integer;

  procedure AsignarDocumento;
  begin
    q.ParamByName('s').AsString := sSerie;
    q.ParamByName('n').AsString := sNumero;
  end;

begin
  inherited;
  sSerie := DataSet.FieldByName('SERIE_DEVC').AsString;
  sNumero := DataSet.FieldByName('NUMERO_DEVC').AsString;
  if (sSerie = '') or (sNumero = '') then
  begin
    Abort;
  end;
  q := TUniQuery.Create(nil);
  try
    q.Connection := unqryTablaG.Connection;
    q.SQL.Text :=
      'SELECT COUNT(*) AS N ' +
      '  FROM fza_devoluciones_compra ' +
      ' WHERE SERIE_DEVC  = :s ' +
      '   AND NUMERO_DEVC = :n ' +
      '   AND (COALESCE(NUMERO_FAC_DEVC, '''') <> '''' ' +
      '    OR COALESCE(SERIE_FAC_DEVC, '''') <> '''')';
    AsignarDocumento;
    q.Open;
    iBloqueos := q.FieldByName('N').AsInteger;
    q.Close;
    if iBloqueos = 0 then
    begin
      q.SQL.Text :=
        'SELECT COUNT(*) AS N ' +
        '  FROM fza_devoluciones_compra_lineas ' +
        ' WHERE SERIE_DEVC_DEVCLIN  = :s ' +
        '   AND NUMERO_DEVC_DEVCLIN = :n ' +
        '   AND (COALESCE(ESFACTURADA_DEVCLIN, ''N'') = ''S'' ' +
        '    OR COALESCE(NUMERO_FAC_DEVCLIN, '''') <> '''' ' +
        '    OR COALESCE(SERIE_FAC_DEVCLIN, '''') <> '''')';
      AsignarDocumento;
      q.Open;
      iBloqueos := q.FieldByName('N').AsInteger;
      q.Close;
    end;
    if iBloqueos > 0 then
    begin
      NotificarAdvertencia(SAvisoDevolucionCompraFacturada);
      Abort;
    end;
    if not SolicitarConfirmacion(
      Format(SPreguntaBorrarDevolucionCompra,
        [sSerie, sNumero])) then
    begin
      Abort;
    end;
    IniciarBorradoTransaccional;
    try
      inLibDevolucionesCompraMovimientos.
        RevertirMovimientosDesdeDevolucionCompra(
          CrearMovimientosDevolucionCompraUniDAC(unqryTablaG.Connection),
          sSerie, sNumero, IdentidadSesion.Usuario);
      q.SQL.Text :=
        'DELETE FROM fza_devoluciones_compra_celdas ' +
        ' WHERE SERIE_DEVC_DEVCCEL  = :s ' +
        '   AND NUMERO_DEVC_DEVCCEL = :n';
      AsignarDocumento;
      q.ExecSQL;
      q.SQL.Text :=
        'DELETE FROM fza_devoluciones_compra_lineas ' +
        ' WHERE SERIE_DEVC_DEVCLIN  = :s ' +
        '   AND NUMERO_DEVC_DEVCLIN = :n';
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

procedure TdmDevolucionesCompra.unqryDevolucionesCompraLineasAfterInsert(
                                                       DataSet: TDataSet);
  function FieldByName(const ANombre: string): TField;
  begin
    Result := unqryDevolucionesCompraLineas.FieldByName(ANombre);
  end;
  function FindField(const ANombre: string): TField;
  begin
    Result := unqryDevolucionesCompraLineas.FindField(ANombre);
  end;
begin
  inherited;
  FieldByName('NUMERO_DEVC_DEVCLIN').AsString :=
      unqryTablaG.FieldByName('NUMERO_DEVC').AsString;
    FieldByName('SERIE_DEVC_DEVCLIN').AsString :=
      unqryTablaG.FieldByName('SERIE_DEVC').AsString;
    // Sin numero hasta grabar: el BeforePost asigna el definitivo con
    // el contador de lineas. Un 0000 parecia un error (FZ-ISSUE-224).
    FieldByName('LINEA_DEVCLIN').Clear;
    FieldByName('CANTIDAD_DEVCLIN').AsFloat := 1;
    if FindField('ESFACTURADA_DEVCLIN') <> nil then
      FieldByName('ESFACTURADA_DEVCLIN').AsString := 'N';
    // Auditoria estandar: las 4 columnas del libro de estilo bbdd §3.7
    // son NOT NULL sin default; hay que rellenarlas en alta. En BeforePost
    // tambien sobrescribimos USUARIO_MODIF para que refleje la ultima edicion.
    FieldByName('USUARIO_ALTA').AsString    := IdentidadSesion.Usuario;
    FieldByName('INSTANTE_ALTA').AsDateTime := Now;
  FieldByName('USUARIO_MODIF').AsString := IdentidadSesion.Usuario;
  FieldByName('INSTANTE_MODIF').AsDateTime := Now;
end;

procedure TdmDevolucionesCompra.ConfirmarStockLinea(ALinea: TDataSet);
var
  Aviso, Confirmado, Almacen: string;
  Releer: Boolean;
begin
  Confirmado := '';
  repeat
    Releer := False;
    if TieneOrigenRecepcionDevolucion(ALinea) then
      ValidarOrigenRecepcionDevolucion(ConexionEscritura, unqryTablaG,
        ALinea, AlmacenRestringido(ContextoSesion, ParametrosApp));
    Almacen := Trim(ALinea.FieldByName('CODIGO_ALMACEN_DEVCLIN').AsString);
    if Almacen = '' then
      Almacen := Trim(unqryTablaG.FieldByName('CODIGO_ALM_DEVC').AsString);
    Aviso := AvisoStockSalidaDevolucionCompra(ConexionEscritura,
      Trim(ALinea.FieldByName('CODIGO_UNIDAD_DEVCLIN').AsString), Almacen,
      Trim(ALinea.FieldByName('LOTE_DEVCLIN').AsString),
      ALinea.FieldByName('CANTIDAD_DEVCLIN').AsFloat, ALinea);
    if (Aviso <> '') and (Aviso <> Confirmado) then
    begin
      if not Assigned(OnConfirmarStock) then
        raise EValidacionBBDD.Create(Aviso);
      // Soltar la transacción propia durante la pregunta. Al recuperar
      // el bloqueo se revisan de nuevo el pendiente y el saldo.
      Releer := ConsultarSinBloquearDetalle(ALinea,
        procedure
        begin
          if not OnConfirmarStock(Aviso) then
            raise EStockNoConfirmado.Create(Aviso);
        end);
      Confirmado := Aviso;
    end;
  until not Releer;
end;

function TdmDevolucionesCompra.AbonoLinea(ALinea: TDataSet): string;
var
  Serie, Numero: string;
begin
  Result := '';
  Serie := Trim(ALinea.FieldByName('SERIE_FAC_DEVCLIN').AsString);
  Numero := Trim(ALinea.FieldByName('NUMERO_FAC_DEVCLIN').AsString);
  if (Numero = '') and
     SameText(ALinea.FieldByName('ESFACTURADA_DEVCLIN').AsString, 'S') then
  begin
    Serie := Trim(unqryTablaG.FieldByName('SERIE_FAC_DEVC').AsString);
    Numero := Trim(unqryTablaG.FieldByName('NUMERO_FAC_DEVC').AsString);
  end;
  if Numero <> '' then
    Result := Serie + '/' + Numero;
end;

procedure TdmDevolucionesCompra.AgruparAvisosAbono(AAgrupar: Boolean);
begin
  FAvisoAbonoUnico := AAgrupar;
  FAbonoConfirmado := '';
end;

procedure TdmDevolucionesCompra.ConfirmarLineaAbonada(ALinea: TDataSet;
  const APregunta: string);
var
  Abono: string;
begin
  Abono := AbonoLinea(ALinea);
  if (Abono <> '') and (Abono <> FAbonoConfirmado) and
     Assigned(OnConfirmarAbono) then
  begin
    // Igual que con el stock, no dejar la línea bloqueada mientras el
    // usuario contesta.
    ConsultarSinBloquearDetalle(ALinea,
      procedure
      begin
        if not OnConfirmarAbono(Format(APregunta, [Abono])) then
          raise EStockNoConfirmado.Create(Format(APregunta, [Abono]));
      end);
    if FAvisoAbonoUnico then
      FAbonoConfirmado := Abono;
  end;
end;

function TdmDevolucionesCompra.ClaveAltaAbonada: string;
begin
  Result := '';
  if unqryTablaG.Active and
     (Trim(unqryTablaG.FieldByName('NUMERO_FAC_DEVC').AsString) <> '') then
    Result := unqryTablaG.FieldByName('SERIE_DEVC').AsString + '|' +
      unqryTablaG.FieldByName('NUMERO_DEVC').AsString + '|' +
      unqryTablaG.FieldByName('SERIE_FAC_DEVC').AsString + '|' +
      unqryTablaG.FieldByName('NUMERO_FAC_DEVC').AsString;
end;

procedure TdmDevolucionesCompra.OlvidarAltaAbonada;
begin
  if FAltaAbonoConfirmada <> ClaveAltaAbonada then
    FAltaAbonoConfirmada := '';
end;

procedure TdmDevolucionesCompra.ConfirmarAltaAbonada(ALinea: TDataSet);
var
  Clave, Aviso: string;
  Preguntar: TProc;
begin
  Clave := ClaveAltaAbonada;
  if (Clave <> '') and (Clave <> FAltaAbonoConfirmada) and
     Assigned(OnConfirmarAbono) then
  begin
    Aviso := Format(SPreguntaAnadirLineaDevolucionAbonada,
      [Trim(unqryTablaG.FieldByName('SERIE_FAC_DEVC').AsString) + '/' +
       Trim(unqryTablaG.FieldByName('NUMERO_FAC_DEVC').AsString)]);
    Preguntar :=
      procedure
      begin
        if not OnConfirmarAbono(Aviso) then
          raise EStockNoConfirmado.Create(Aviso);
      end;
    if Assigned(ALinea) then
      ConsultarSinBloquearDetalle(ALinea, Preguntar)
    else
      Preguntar();
    FAltaAbonoConfirmada := Clave;
  end;
end;

procedure TdmDevolucionesCompra.ValidarBorradoLinea(DataSet: TDataSet);
begin
  ConfirmarLineaAbonada(DataSet, SPreguntaBorrarLineaDevolucionAbonada);
end;

// Solo lo que figura en el abono. Los textos y la auditoría no cuentan.
function CambiaDatosAbonados(ALinea: TDataSet): Boolean;
const
  CAMPOS: array[0..5] of string = ('CODIGO_ART_DEVCLIN',
    'CODIGO_UNIDAD_DEVCLIN', 'CANTIDAD_DEVCLIN', 'LOTE_DEVCLIN',
    'PRECIO_COMPRA_SIVA_ARTICULO_DEVCLIN', 'TIPO_IVA_ARTICULO_DEVCLIN');
var
  Nombre: string;
  Campo: TField;
begin
  Result := False;
  if ALinea.State = dsEdit then
    for Nombre in CAMPOS do
    begin
      Campo := ALinea.FieldByName(Nombre);
      Result := Result or
        (VarToStr(Campo.Value) <> VarToStr(Campo.OldValue));
    end;
end;

procedure TdmDevolucionesCompra.unqryDevolucionesCompraLineasBeforePost(
                                                       DataSet: TDataSet);
var
  sSku, sArt, Empresa, AlmacenLinea: string;
  function FieldByName(const ANombre: string): TField;
  begin
    Result := unqryDevolucionesCompraLineas.FieldByName(ANombre);
  end;
  function FindField(const ANombre: string): TField;
  begin
    Result := unqryDevolucionesCompraLineas.FindField(ANombre);
  end;
begin
  inherited;
  // Desempaquetado ATTR en curso: post descriptivo, sin logica fiscal.
  if not FDesempaquetandoAtributos then
  begin
  // Linea vacia (sin articulo ni SKU): cancelar silenciosamente. El cxGrid
  // hace Post automatico al navegar con flechas (OptionsData.Appending); si
  // la linea es un placeholder vacio que el usuario creo sin querer, el Post
  // fallaria con 'Field LINEA_DEVCLIN must have a value'. Cancel diferido +
  // Abort la descarta sin molestar al usuario. Mismo patron que Sesiones.
  if (Trim(unqryDevolucionesCompraLineas.FieldByName(
             'CODIGO_ART_DEVCLIN').AsString) = '') and
     (Trim(unqryDevolucionesCompraLineas.FieldByName(
             'CODIGO_UNIDAD_DEVCLIN').AsString) = '') then
  begin
    TThread.RemoveQueuedEvents(CancelarLineaVaciaDiferida);
    ValidarCantidadSinArticulo(DataSet, 'DEVCLIN');
    TThread.ForceQueue(nil, CancelarLineaVaciaDiferida);
    Abort;
  end;
  ValidarCabeceraDevolucion;
  ValidarPreciosCompra(DataSet, 'DEVCLIN');
  Empresa := unqryTablaG.FieldByName('CODIGO_EMP_DEVC').AsString;
  AlmacenLinea := Trim(FieldByName('CODIGO_ALMACEN_DEVCLIN').AsString);
  if (AlmacenLinea <> '') and not SameText(AlmacenLinea,
    unqryTablaG.FieldByName('CODIGO_ALM_DEVC').AsString) then
    ExigirAlmacenSalidaDevolucionCompra(ConexionEscritura,
      Empresa, AlmacenLinea);
  // Acepta articulo, SKU, codigo de barras o referencia de proveedor.
  NormalizarArticuloSkuEnDataSet(ConexionEscritura,
      unqryDevolucionesCompraLineas, 'CODIGO_ART_DEVCLIN',
      'CODIGO_UNIDAD_DEVCLIN');
  // F-LOTEC-013: antes de los totales (una serie deja la línea
  // en 1).
  // FZ-ISSUE-2696: al elegir el color aún no hay unidades. Validar
  // el lote de cada talla cuando se ponga cantidad.
  if Assigned(FLotesLineas) and
     not TieneOrigenRecepcionDevolucion(DataSet) and
     not (FEntradaPorTallas and
       (FieldByName('CANTIDAD_DEVCLIN').AsFloat = 0)) then
    FLotesLineas.AntesDePostLinea(unqryDevolucionesCompraLineas,
      DocumentoLotes, FEntradaPorTallas);
  if (Trim(FieldByName('CODIGO_UNIDAD_DEVCLIN').AsString) <> '') and
     (FieldByName('CANTIDAD_DEVCLIN').AsFloat > 0) then
    ExigirLoteSalidaDevolucionCompra(ConexionEscritura,
      EmpresaReposicionActiva(ConexionEscritura, Empresa),
      FieldByName('CODIGO_ART_DEVCLIN').AsString,
      FieldByName('LOTE_DEVCLIN').AsString);
    // TOTAL_UNIDADES acompaña a CANTIDAD, igual que en el albarán de
    // compra: «Nº de prendas» lo prefiere y se quedaba con el valor del
    // alta al cambiar la cantidad (FZ-ISSUE-447). Solo se respeta el
    // agregado de las líneas consolidadas del pivote antiguo (con celdas).
    if (FindField('TOTAL_UNIDADES_DEVCLIN') <> nil) and
       (FindField('CANTIDAD_DEVCLIN') <> nil) then
    begin
      if (Trim(FieldByName('CODIGO_UNIDAD_DEVCLIN').AsString) <> '') or
         (not LineaTieneCeldasPivote(DataSet)) then
        FieldByName('TOTAL_UNIDADES_DEVCLIN').AsFloat :=
          FieldByName('CANTIDAD_DEVCLIN').AsFloat;
    end;
    if (Trim(FieldByName('NUMERO_DEVC_DEVCLIN').AsString) = '') or
       (Trim(FieldByName('NUMERO_DEVC_DEVCLIN').AsString) = '0') then
      raise Exception.Create(SErrorCabeceraDevolucionCompraSinGrabar);
    if (FindField('CANTIDAD_DEVCLIN') <> nil) and
       (FindField('PRECIO_COMPRA_SIVA_ARTICULO_DEVCLIN') <> nil) and
       (FindField('TOTAL_DEVCLIN') <> nil) then
      FieldByName('TOTAL_DEVCLIN').AsFloat :=
        FieldByName('CANTIDAD_DEVCLIN').AsFloat *
        FieldByName('PRECIO_COMPRA_SIVA_ARTICULO_DEVCLIN').AsFloat;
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
    if (FindField('CODIGO_UNIDAD_DEVCLIN') <> nil) and
       (FindField('CODIGO_ART_DEVCLIN') <> nil) then
    begin
      sSku := Trim(FieldByName('CODIGO_UNIDAD_DEVCLIN').AsString);
      sArt := Trim(FieldByName('CODIGO_ART_DEVCLIN').AsString);
      if (sSku <> '') and (sArt = '') then
      begin
        unqrySkusDevc.Close;
        unqrySkusDevc.ParamByName('pSKU').AsString := sSku;
        unqrySkusDevc.Open;
        if not unqrySkusDevc.Eof then
          FieldByName('CODIGO_ART_DEVCLIN').AsString :=
            unqrySkusDevc.FieldByName('CODIGO_ART_SKU').AsString;
        unqrySkusDevc.Close;
      end;
    end;
  IniciarTransaccionLinea;
  try
    if DataSet.State = dsInsert then
      ConfirmarAltaAbonada(DataSet)
    else if CambiaDatosAbonados(DataSet) then
      ConfirmarLineaAbonada(DataSet, SPreguntaCambiarLineaDevolucionAbonada);
    ConfirmarStockLinea(DataSet);
    // Un rechazo no debe adelantar el contador de la cabecera.
    AsignarNumeroLineaDevolucionCompra(DataSet);
    PrepararLineaFiscalCompra(CrearLecturasImpuestos(ConexionEscritura),
      unqryTablaG, DataSet, 'DEVC', 'DEVCLIN', 'TOTAL_DEVCLIN');
  except
    on E: Exception do
    begin
      CancelarTransaccionLinea;
      // FZ-ISSUE-3058. Recuperar la cantidad y el importe grabados.
      // El lector gestiona por separado el rechazo de un alta nueva.
      if (E is EStockNoConfirmado) and (DataSet.State = dsEdit) then
        DataSet.Cancel;
      raise;
    end;
  end;
  end;
end;

procedure TdmDevolucionesCompra.IniciarTransaccionLinea;
begin
  if not ConexionEscritura.InTransaction then
  begin
    ConexionEscritura.StartTransaction;
    FTransaccionLineaPropia := True;
  end;
  Inc(FNivelPostLinea);
end;

procedure TdmDevolucionesCompra.ConfirmarTransaccionLinea;
begin
  if FNivelPostLinea > 0 then
  begin
    Dec(FNivelPostLinea);
    if (FNivelPostLinea = 0) and FTransaccionLineaPropia then
    begin
      ConexionEscritura.Commit;
      FTransaccionLineaPropia := False;
      AnotarGuardadoInmediatoLinea;
      SolicitarProcesadoPrestaShop;
    end;
  end;
end;

procedure TdmDevolucionesCompra.CancelarTransaccionLinea;
begin
  FNivelPostLinea := 0;
  if FTransaccionLineaPropia then
  begin
    FTransaccionLineaPropia := False;
    if ConexionEscritura.InTransaction then
      ConexionEscritura.Rollback;
  end;
end;

procedure TdmDevolucionesCompra.ErrorPostLinea(DataSet: TDataSet;
  E: EDatabaseError; var Action: TDataAction);
begin
  CancelarTransaccionLinea;
  Action := daFail;
end;

// True si la linea tiene celdas del pivote antiguo (linea consolidada):
// su TOTAL_UNIDADES guarda el agregado por tallas.
function TdmDevolucionesCompra.LineaTieneCeldasPivote(
                                             DataSet: TDataSet): Boolean;
var
  q: TUniQuery;
begin
  q := TUniQuery.Create(nil);
  try
    q.Connection := unqryTablaG.Connection;
    q.SQL.Text :=
      'SELECT 1 ' +
      '  FROM fza_devoluciones_compra_celdas ' +
      ' WHERE SERIE_DEVC_DEVCCEL  = :s ' +
      '   AND NUMERO_DEVC_DEVCCEL = :n ' +
      '   AND LINEA_DEVC_DEVCCEL  = :l ' +
      ' LIMIT 1';
    q.ParamByName('s').AsString :=
      DataSet.FieldByName('SERIE_DEVC_DEVCLIN').AsString;
    q.ParamByName('n').AsString :=
      DataSet.FieldByName('NUMERO_DEVC_DEVCLIN').AsString;
    q.ParamByName('l').AsString :=
      DataSet.FieldByName('LINEA_DEVCLIN').AsString;
    q.Open;
    Result := not q.Eof;
  finally
    FreeAndNil(q);
  end;
end;

procedure TdmDevolucionesCompra.AsignarNumeroLineaDevolucionCompra(
                                                       DataSet: TDataSet);
var
  iNuevaLinea: Integer;
  sLinea: string;
  sNumero: string;
  sSerie: string;
begin
  if DataSet.FindField('LINEA_DEVCLIN') <> nil then
  begin
    sLinea := Trim(DataSet.FieldByName('LINEA_DEVCLIN').AsString);
    sNumero := Trim(unqryTablaG.FieldByName('NUMERO_DEVC').AsString);
    sSerie  := Trim(unqryTablaG.FieldByName('SERIE_DEVC').AsString);
    if (sLinea = '') or (StrToIntDef(sLinea, 0) = 0) or
       ((DataSet.State = dsInsert) and
        LineaDocExiste(CrearContadorLineasDocumento(ConexionEscritura),
          LIN_DEVOLUCIONES_COMPRA, sSerie,
          sNumero, sLinea)) then
    begin
      if (sNumero = '') or (sNumero = '0') or (sSerie = '') then
        raise Exception.Create(SErrorCabeceraDevolucionCompraSinGrabar);
      if DataSet.FindField('NUMERO_DEVC_DEVCLIN') <> nil then
        DataSet.FieldByName('NUMERO_DEVC_DEVCLIN').AsString := sNumero;
      if DataSet.FindField('SERIE_DEVC_DEVCLIN') <> nil then
        DataSet.FieldByName('SERIE_DEVC_DEVCLIN').AsString := sSerie;
      iNuevaLinea := GetSiguienteLineaDocLibre(
        CrearContadorLineasDocumento(ConexionEscritura),
        CONT_DEVOLUCIONES_COMPRA, LIN_DEVOLUCIONES_COMPRA, sSerie, sNumero);
      if iNuevaLinea = 0 then
      begin
        iNuevaLinea := StrToIntDef(
          unqryTablaG.FieldByName('CONTADOR_LINEAS_DEVC').AsString, 0) + 10;
      end;
      AsignarCampoTextoSiEditable(
        unqryTablaG,
        'CONTADOR_LINEAS_DEVC',
        Format('%.8d', [iNuevaLinea]));
      DataSet.FieldByName('LINEA_DEVCLIN').AsString :=
        Format('%.4d', [iNuevaLinea]);
    end;
  end;
end;

destructor TdmDevolucionesCompra.Destroy;
begin
  FreeAndNil(FLotesLineas);
  inherited;
end;

procedure TdmDevolucionesCompra.ConfigurarLotesLineas(
  const AConfig: TConfiguracionLotesLineas);
var
  rConfig: TConfiguracionLotesLineas;
begin
  FreeAndNil(FLotesLineas);
  if Assigned(AConfig.Lectura) then
  begin
    // FZ-ISSUE-1056: el resto de un reparto entre lotes se copia de la
    // línea ya grabada con su lote; por el lector volvía a pedir el lote.
    rConfig := AConfig;
    rConfig.ControlStockPropio := True;
    rConfig.CopiarLineasPendientes := True;
    FLotesLineas := TLotesLineasDocumento.Create(rConfig);
  end;
end;

function TdmDevolucionesCompra.DocumentoLotes: TDocumentoLineaLote;
begin
  Result := Default(TDocumentoLineaLote);
  Result.TipoDocumento := 'DC';
  Result.Serie := Trim(unqryTablaG.FieldByName('SERIE_DEVC').AsString);
  Result.Numero :=
    Trim(unqryTablaG.FieldByName('NUMERO_DEVC').AsString);
  Result.CodigoAlmacen :=
    Trim(unqryTablaG.FieldByName('CODIGO_ALM_DEVC').AsString);
  Result.CodigoProveedor :=
    Trim(unqryTablaG.FieldByName('CODIGO_PRV_DEVC').AsString);
end;

procedure TdmDevolucionesCompra.unqryDevolucionesCompraLineasAfterPost(
                                                       DataSet: TDataSet);
begin
  try
    inherited;
    if not TieneOrigenRecepcionDevolucion(DataSet) then
    begin
      GenerarCodigoLoteLinea(TUniQuery(DataSet).Connection, DataSet,
        'DEVCLIN', IdentidadSesion.Usuario, ParametrosApp);
      if Assigned(FLotesLineas) then
        FLotesLineas.DespuesDePostLinea;
    end;
    CalcularTotalesDevolucionCompra;
    if unqryTablaG.State in dsEditModes then
      unqryTablaG.Post
    else
      SincronizarMovimientos;
    if not FDesempaquetandoAtributos then
      ConfirmarTransaccionLinea;
  except
    CancelarTransaccionLinea;
    raise;
  end;
end;

procedure TdmDevolucionesCompra.IniciarBorradoLinea(DataSet: TDataSet);
begin
  ValidarBorradoLinea(DataSet);
  IniciarTransaccionLinea;
end;

procedure TdmDevolucionesCompra.unqryDevolucionesCompraLineasAfterDelete(
  DataSet: TDataSet);
begin
  try
    inherited;
    FBorrandoLinea := True;
    try
      CalcularTotalesDevolucionCompra;
      if unqryTablaG.State in dsEditModes then
        unqryTablaG.Post
      else
        SincronizarMovimientos;
    finally
      FBorrandoLinea := False;
    end;
    ConfirmarTransaccionLinea;
  except
    CancelarTransaccionLinea;
    raise;
  end;
end;

procedure TdmDevolucionesCompra.GetCodigoAutoDevolucionCompra;
var
  iNumero: Int64;
  sNumero, Serie: string;
begin
  Serie := Trim(unqryTablaG.FieldByName('SERIE_DEVC').AsString);
  if (Serie = '') or (Serie = '-') then
    raise EValidacionBBDD.Create(SErrorSerieDevolucionCompraNoIndicada);
  AsegurarContadoresEmpresa(ConexionEscritura,
    unqryTablaG.FieldByName('CODIGO_EMP_DEVC').AsString,
    IdentidadSesion.Usuario);
  unstrdprcGetContadorDevc.Params.Clear;
  unstrdprcGetContadorDevc.Params.CreateParam(
    ftString, 'pserie', ptInput);
  unstrdprcGetContadorDevc.Params.CreateParam(
    ftString, 'ptipodoc', ptInput);
  unstrdprcGetContadorDevc.Params.CreateParam(
    ftString, 'pEMPRESA_CONTADOR', ptInput);
  unstrdprcGetContadorDevc.Params.CreateParam(
    ftString, 'pUSUARIOMODIF', ptInput);
  unstrdprcGetContadorDevc.Params.CreateParam(
    ftString, 'pcont', ptOutput);
  unstrdprcGetContadorDevc.ParamByName('pserie').AsString :=
    unqryTablaG.FieldByName('SERIE_DEVC').AsString;
  unstrdprcGetContadorDevc.ParamByName('ptipodoc').AsString :=
    CrearConfiguracionDocumento(tdDevolucion, sdCompra).TipoContador;
  unstrdprcGetContadorDevc.ParamByName('pUSUARIOMODIF').AsString :=
    IdentidadSesion.Usuario;
  unstrdprcGetContadorDevc.ParamByName(
    'pEMPRESA_CONTADOR').AsString :=
    unqryTablaG.FieldByName('CODIGO_EMP_DEVC').AsString;
  try
    EjecutarContadorDocumento(unstrdprcGetContadorDevc);
  except
    on E: EAbort do
      raise EValidacionBBDD.CreateFmt(SErrorContadorDevolucionCompra,
        [Serie, unqryTablaG.FieldByName('CODIGO_EMP_DEVC').AsString]);
  end;
  sNumero := Trim(
    unstrdprcGetContadorDevc.ParamByName('pcont').AsString);
  if (sNumero = '') or (not TryStrToInt64(sNumero, iNumero)) or
     (iNumero <= 0) then
    raise Exception.Create(Format(SErrorContadorDevolucionCompra,
      [unqryTablaG.FieldByName('SERIE_DEVC').AsString,
       unqryTablaG.FieldByName('CODIGO_EMP_DEVC').AsString]));
  unqryTablaG.FieldByName('NUMERO_DEVC').AsString := sNumero;
end;

procedure TdmDevolucionesCompra.CalcularTotalesDevolucionCompra;
var
  oCampoPrendas: TField;
  rPrendas: Double;
begin
  // Los posts del desempaquetado ATTR no alteran importes: saltar el
  // recalculo por linea (cascada de consultas de IVA al navegar).
  if not FDesempaquetandoAtributos then
  begin
    CalcularTotalesDocumentoCompra(
      CrearLecturasImpuestos(unqryTablaG.Connection), unqryTablaG,
      unqryDevolucionesCompraLineas, 'DEVC', 'TOTAL_DEVCLIN',
      'TIPO_IVA_ARTICULO_DEVCLIN', 'PORCENTAJE_IVA_DEVCLIN');
    // La consulta calcula las prendas al abrir; aqui se actualizan en
    // cliente para la columna de la Lista (FZ-ISSUE-447).
    oCampoPrendas := unqryTablaG.FindField('TOTAL_PRENDAS_DEVC');
    if oCampoPrendas <> nil then
    begin
      rPrendas := TotalPrendasDevolucion;
      if oCampoPrendas.IsNull or
         (Abs(oCampoPrendas.AsFloat - rPrendas) > 0.000001) then
        // El campo sale de una subconsulta: UniDAC lo trae de solo
        // lectura y sin esto el Post de la cabecera fallaba.
        AsignarCampoCalculadoEnCliente(oCampoPrendas, rPrendas);
    end;
  end;
end;

function TdmDevolucionesCompra.TotalPrendasDevolucion: Double;
begin
  Result := TotalPrendasLineasCompra(unqryDevolucionesCompraLineas,
    'TIPO_IVA_ARTICULO_DEVCLIN', 'TOTAL_UNIDADES_DEVCLIN',
    UnidadesMedida);
end;

procedure TdmDevolucionesCompra.AgregarLineaDesdeAlbaran(
  AOrigen: TDataSet; ACantidad: Double; const APrepararCabecera: TProc);
var
  Conexion: TUniConnection;
  Lineas: TUniQuery;
  Ediciones: TEdicionesDataSetsPendientes;
  Correcto: Boolean;
  GrabarLinea, RestaurarAlta: TProc;
begin
  Lineas := unqryDevolucionesCompraLineas;
  GrabarLinea :=
    procedure
    begin
      APrepararCabecera();
      if Lineas.State = dsInsert then
        Lineas.Cancel;
      Lineas.Append;
      try
        CopiarOrigenRecepcionDevolucion(AOrigen, Lineas);
        Lineas.FieldByName('CANTIDAD_DEVCLIN').AsFloat := ACantidad;
        Lineas.Post;
      except
        if Lineas.State in dsEditModes then
          Lineas.Cancel;
        raise;
      end;
    end;
  Conexion := ConexionEscritura;
  if (unqryTablaG.State = dsInsert) and not Conexion.InTransaction then
  begin
    Ediciones := CapturarEdicionesDataSets(Self);
    RestaurarAlta :=
      procedure
      begin
        RestaurarEdicionesDataSets(Ediciones);
        Lineas.Close;
        if unqryTablaG.State = dsBrowse then
          Lineas.Open;
      end;
    try
      Correcto := EjecutarConRecuperacionNumeracion(Conexion,
        procedure
        begin
          Conexion.StartTransaction;
          try
            GrabarLinea();
            Conexion.Commit;
          except
            if Conexion.InTransaction then
              Conexion.Rollback;
            raise;
          end;
        end,
        RestaurarAlta);
    except
      RestaurarAlta();
      raise;
    end;
    if not Correcto then
      raise EValidacionBBDD.CreateFmt(SErrorContadorDevolucionCompra,
        [unqryTablaG.FieldByName('SERIE_DEVC').AsString,
         unqryTablaG.FieldByName('CODIGO_EMP_DEVC').AsString]);
    SolicitarProcesadoPrestaShop;
  end
  else
    GrabarLinea();
end;

function TdmDevolucionesCompra.DevolverStockCompleto(
  const APersistencia: IPersistenciaStockDevolucionCompra;
  AModo: TModoStockDevolucionCompra; const AArticulo, ALote: string;
  out ALineas: Integer): TEstadoStockDevolucionCompra;
var
  rDocumento: TDocumentoLineaLote;
  rParametros: TParametrosStockDevolucionCompra;
begin
  rDocumento := DocumentoLotes;
  rParametros := Default(TParametrosStockDevolucionCompra);
  rParametros.Modo := AModo;
  rParametros.Serie := rDocumento.Serie;
  rParametros.Numero := rDocumento.Numero;
  rParametros.CodigoProveedor := rDocumento.CodigoProveedor;
  rParametros.CodigoAlmacen := rDocumento.CodigoAlmacen;
  rParametros.CodigoEmpresa := Trim(
    unqryTablaG.FieldByName('CODIGO_EMP_DEVC').AsString);
  rParametros.CodigoArticulo := AArticulo;
  rParametros.Lote := ALote;
  rParametros.Usuario := IdentidadSesion.Usuario;
  rParametros.IvaNormal := unqryTablaG.FieldByName(
    'PORCENTAJE_IVAN_DEVC').AsFloat;
  rParametros.IvaReducido := unqryTablaG.FieldByName(
    'PORCENTAJE_IVAR_DEVC').AsFloat;
  rParametros.IvaSuperreducido := unqryTablaG.FieldByName(
    'PORCENTAJE_IVAS_DEVC').AsFloat;
  rParametros.IvaExento := unqryTablaG.FieldByName(
    'PORCENTAJE_IVAE_DEVC').AsFloat;
  Result := AplicarStock(APersistencia, rParametros, ALineas);
end;

// La lectura del saldo y los movimientos pertenecen a la misma transacción.
function TdmDevolucionesCompra.AplicarStock(
  const APersistencia: IPersistenciaStockDevolucionCompra;
  const AParametros: TParametrosStockDevolucionCompra;
  out ALineas: Integer): TEstadoStockDevolucionCompra;
var
  oConexion: TUniConnection;
  bTransaccionPropia: Boolean;
begin
  oConexion := ConexionEscritura;
  bTransaccionPropia := not oConexion.InTransaction;
  if bTransaccionPropia then
    oConexion.StartTransaction;
  try
    if DevolverTodoStockCompra(APersistencia, AParametros,
      ALineas, Result) then
    begin
      unqryDevolucionesCompraLineas.Close;
      unqryDevolucionesCompraLineas.Open;
      CalcularTotalesDevolucionCompra;
      if unqryTablaG.State in dsEditModes then
        unqryTablaG.Post
      else
        SincronizarMovimientos;
    end;
    if bTransaccionPropia then
      oConexion.Commit;
  except
    if bTransaccionPropia and oConexion.InTransaction then
    begin
      oConexion.Rollback;
      unqryTablaG.Cancel;
      unqryTablaG.Refresh;
      unqryDevolucionesCompraLineas.Close;
      unqryDevolucionesCompraLineas.Open;
    end;
    raise;
  end;
end;

function TdmDevolucionesCompra.HayLineasMovimiento(const ASerie,
  ANumero: string): Boolean;
var
  q: TUniQuery;
begin
  q := TUniQuery.Create(nil);
  try
    q.Connection := unqryTablaG.Connection;
    q.SQL.Text :=
      'SELECT COUNT(*) AS N ' +
      '  FROM fza_devoluciones_compra_lineas ' +
      ' WHERE SERIE_DEVC_DEVCLIN  = :s ' +
      '   AND NUMERO_DEVC_DEVCLIN = :n ' +
      '   AND IFNULL(CANTIDAD_DEVCLIN, 0) > 0';
    q.ParamByName('s').AsString := ASerie;
    q.ParamByName('n').AsString := ANumero;
    q.Open;
    Result := q.FieldByName('N').AsInteger > 0;
  finally
    FreeAndNil(q);
  end;
end;

procedure TdmDevolucionesCompra.RefrescarMovimientosProveedor;
begin
  if unqryMovimientosProveedor.Active then
  begin
    unqryMovimientosProveedor.Close;
    unqryMovimientosProveedor.Open;
  end;
end;

function TdmDevolucionesCompra.TieneLineasOrigenRecepcion: Boolean;
var
  Datos: TUniQuery;
begin
  Result := False;
  if unqryTablaG.Active and (not unqryTablaG.IsEmpty) and
     (unqryDevolucionesCompraLineas.FindField('SERIE_ALBC_DEVCLIN') <> nil)
  then
  begin
    Datos := TUniQuery.Create(nil);
    try
      Datos.Connection := ConexionEscritura;
      Datos.SQL.Text :=
        'SELECT 1 FROM fza_devoluciones_compra_lineas ' +
        'WHERE SERIE_DEVC_DEVCLIN=:S AND NUMERO_DEVC_DEVCLIN=:N ' +
        'AND COALESCE(SERIE_ALBC_DEVCLIN,'''')<>'''' LIMIT 1';
      Datos.ParamByName('S').AsString :=
        unqryTablaG.FieldByName('SERIE_DEVC').AsString;
      Datos.ParamByName('N').AsString :=
        unqryTablaG.FieldByName('NUMERO_DEVC').AsString;
      Datos.Open;
      Result := not Datos.IsEmpty;
    finally
      Datos.Free;
    end;
  end;
end;

procedure TdmDevolucionesCompra.SincronizarMovimientos;
var
  sNumero: string;
  sSerie: string;
begin
  // Los posts del desempaquetado ATTR no tocan cantidades ni SKUs:
  // saltar el borrado/recreacion de movimientos y recalculo de PMP.
  if not FDesempaquetandoAtributos then
  begin
    if unqryTablaG.Active and (not unqryTablaG.IsEmpty) then
    begin
      sSerie := Trim(unqryTablaG.FieldByName('SERIE_DEVC').AsString);
      sNumero := Trim(unqryTablaG.FieldByName('NUMERO_DEVC').AsString);
      if (sSerie <> '') and (sNumero <> '') and (sNumero <> '0') then
      begin
        SincronizarMovimientosDesdeDevolucionCompra(
          CrearMovimientosDevolucionCompraUniDAC(
            unqryTablaG.Connection),
          sSerie,
          sNumero,
          IdentidadSesion.Usuario,
          HayLineasMovimiento(sSerie, sNumero));
        RefrescarMovimientosProveedor;
      end;
    end;
  end;
end;

function TdmDevolucionesCompra.CampoVistaCabeceraPrintExiste(
  const ACampo: string): Boolean;
var
  q: TUniQuery;
begin
  q := TUniQuery.Create(nil);
  try
    q.Connection := ConexionEscritura;
    q.SQL.Text :=
      'SELECT 1 ' +
      '  FROM INFORMATION_SCHEMA.COLUMNS ' +
      ' WHERE TABLE_SCHEMA = DATABASE() ' +
      '   AND TABLE_NAME = ''vi_devoluciones_compra_cab_print'' ' +
      '   AND COLUMN_NAME = :campo ' +
      ' LIMIT 1';
    q.ParamByName('campo').AsString := ACampo;
    q.Open;
    Result := not q.IsEmpty;
  finally
    FreeAndNil(q);
  end;
end;

procedure TdmDevolucionesCompra.PrepararSQLCabeceraPrint;
var
  bDoc   : Boolean;
  bUds   : Boolean;
  bLineas: Boolean;
  sSql   : string;
begin
  bDoc := CampoVistaCabeceraPrintExiste('DOCUMENTO_FORMATO');
  bUds := CampoVistaCabeceraPrintExiste('TOTAL_UNIDADES_SES');
  bLineas := CampoVistaCabeceraPrintExiste('TOTAL_LINEAS_SES');
  sSql := 'SELECT V.*, ' +
    'COALESCE(NULLIF(TRIM(P.DESCRIPCION_FORMA_PAGO_FP), ''''), ' +
    'D.FORMA_PAGO_DEVC) AS FORMA_PAGO_IMPRESION ';
  if not bDoc then
    sSql := sSql +
      ', CASE WHEN TRIM(COALESCE(V.SERIE_DEVC, '''')) = '''' ' +
      '       THEN TRIM(COALESCE(V.NUMERO_DEVC, '''')) ' +
      '       WHEN TRIM(COALESCE(V.NUMERO_DEVC, '''')) = '''' ' +
      '       THEN TRIM(COALESCE(V.SERIE_DEVC, '''')) ' +
      '       ELSE CONCAT(TRIM(COALESCE(V.SERIE_DEVC, '''')), ''.'', ' +
      '                   TRIM(COALESCE(V.NUMERO_DEVC, ''''))) END ' +
      '       AS DOCUMENTO_FORMATO ';
  if not bUds then
    sSql := sSql +
      ', (SELECT COALESCE(SUM(L.CANTIDAD_DEVCLIN), 0) ' +
      '     FROM fza_devoluciones_compra_lineas L ' +
      '    WHERE L.SERIE_DEVC_DEVCLIN = V.SERIE_DEVC ' +
      '      AND L.NUMERO_DEVC_DEVCLIN = V.NUMERO_DEVC) ' +
      '       AS TOTAL_UNIDADES_SES ';
  if not bLineas then
    sSql := sSql +
      ', (SELECT COALESCE(SUM(L.TOTAL_DEVCLIN), 0) ' +
      '     FROM fza_devoluciones_compra_lineas L ' +
      '    WHERE L.SERIE_DEVC_DEVCLIN = V.SERIE_DEVC ' +
      '      AND L.NUMERO_DEVC_DEVCLIN = V.NUMERO_DEVC) ' +
      '       AS TOTAL_LINEAS_SES ';
  sSql := sSql +
    ' FROM vi_devoluciones_compra_cab_print V ' +
    ' LEFT JOIN fza_devoluciones_compra D ON D.SERIE_DEVC = V.SERIE_DEVC ' +
    '   AND D.NUMERO_DEVC = V.NUMERO_DEVC ' +
    ' LEFT JOIN fza_formas_pago P ON P.CODIGO_FP_FP = D.FORMA_PAGO_DEVC ' +
    ' WHERE V.SERIE_DEVC = :SERIE_DEVC ' +
    '   AND V.NUMERO_DEVC = :NUMERO_DEVC';
  unqryCabDevcPrint.SQL.Text := sSql;
end;

procedure TdmDevolucionesCompra.PrepararPrint(const ASerie, ANumero: string);
var
  Config: TConfiguracionDocumento;
begin
  unqryCabDevcPrint.Close;
  PrepararSQLCabeceraPrint;
  unqryCabDevcPrint.ParamByName('SERIE_DEVC').AsString  := ASerie;
  unqryCabDevcPrint.ParamByName('NUMERO_DEVC').AsString := ANumero;
  unqryCabDevcPrint.Open;
  // FZ-ISSUE-1127: mismas líneas y guías que el albarán de compra. Con más
  // tallas de las que caben, cada sistema se reparte en varias guías.
  Config := CrearConfiguracionDocumento(tdDevolucion, sdCompra);
  unqryLinDevcPrint.Close;
  unqryLinDevcPrint.SQL.Text := SqlImpresionHorizontalCompra(Config, False);
  unqryLinDevcPrint.ParamByName('SERIE').AsString := ASerie;
  unqryLinDevcPrint.ParamByName('NUMERO').AsString := ANumero;
  unqryLinDevcPrint.Open;
  unqryGuiasDevcPrint.Close;
  unqryGuiasDevcPrint.SQL.Text := SqlImpresionHorizontalCompra(Config, True);
  unqryGuiasDevcPrint.ParamByName('SERIE').AsString := ASerie;
  unqryGuiasDevcPrint.ParamByName('NUMERO').AsString := ANumero;
  unqryGuiasDevcPrint.Open;
end;

procedure TdmDevolucionesCompra.CargarAlmacenesDelDevolucion(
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
          'SELECT DISTINCT L.CODIGO_ALMACEN_DEVCLIN AS COD, ' +
          '       COALESCE(A.NOMBRE_ALM_ALM, ' +
          'L.CODIGO_ALMACEN_DEVCLIN) AS NOM ' +
          '  FROM fza_devoluciones_compra_lineas L ' +
          '  LEFT JOIN fza_almacenes A ON A.CODIGO_ALM_ALM = ' +
          'L.CODIGO_ALMACEN_DEVCLIN ' +
          ' WHERE L.SERIE_DEVC_DEVCLIN = :s ' +
          'AND L.NUMERO_DEVC_DEVCLIN = :n ' +
          '   AND COALESCE(L.CODIGO_ALMACEN_DEVCLIN, '''') <> '''' ' +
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

procedure TdmDevolucionesCompra.CrearDataSetEtiquetasAlb(ADmArt: TObject;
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
    sSkus  := ObtenerSkusDevolucionCsv(ASerie, ANumero);
    if sSkus <> '' then
    begin
      oDmArt.CrearDataSetEtiquetasArt('', ACodTarifa, AAlmacenesCsv,
        AFecha, sSkus);
    end;
  end;
end;

function TdmDevolucionesCompra.ObtenerSkusDevolucionCsv(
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
      'SELECT DISTINCT CODIGO_UNIDAD_DEVCLIN ' +
      '  FROM fza_devoluciones_compra_lineas ' +
      ' WHERE SERIE_DEVC_DEVCLIN = :s AND NUMERO_DEVC_DEVCLIN = :n ' +
      '   AND COALESCE(CODIGO_UNIDAD_DEVCLIN, '''') <> ''''';
    oQry.ParamByName('s').AsString := ASerie;
    oQry.ParamByName('n').AsString := ANumero;
    oQry.Open;
    while not oQry.Eof do
    begin
      if Result <> '' then Result := Result + ',';
      Result := Result + QuotedStr(
        oQry.FieldByName('CODIGO_UNIDAD_DEVCLIN').AsString);
      oQry.Next;
    end;
  finally
    FreeAndNil(oQry);
  end;
end;

procedure TdmDevolucionesCompra.PrepararPrintSku(const ASerie, ANumero: string);
begin
  unqryCabDevcPrint.Close;
  PrepararSQLCabeceraPrint;
  unqryCabDevcPrint.ParamByName('SERIE_DEVC').AsString  := ASerie;
  unqryCabDevcPrint.ParamByName('NUMERO_DEVC').AsString := ANumero;
  unqryCabDevcPrint.Open;
  unqryLinDevcSkuPrint.Close;
  unqryLinDevcSkuPrint.ParamByName('SERIE_DEVC').AsString  := ASerie;
  unqryLinDevcSkuPrint.ParamByName('NUMERO_DEVC').AsString := ANumero;
  unqryLinDevcSkuPrint.Open;
end;

// Contrato ColumnSKUcxGrid: desglosa el SKU (ART/COLOR/TALLA) en las
// columnas reales ATTR1..5_VALOR_DEVCLIN + NUM_ATRIBUTOS_DEVCLIN.
// Idempotente POR COMPARACION (mismo criterio que albaranes de compra):
// solo edita la linea si algun ATTR o el numero de atributos difiere.
// Si la BBDD aun no tiene las columnas ATTR (script en DESARROLLOS EN
// CURSO/ColumnSKUcxGrid), el FindField las detecta y no hace nada.
procedure TdmDevolucionesCompra.DesempaquetarAtributosLineas;
begin
  if unqryDevolucionesCompraLineas.Active and
     (not unqryDevolucionesCompraLineas.IsEmpty) and
     (unqryDevolucionesCompraLineas.FindField(
        'ATTR1_VALOR_DEVCLIN') <> nil) and
     (unqryDevolucionesCompraLineas.FindField(
        'NUM_ATRIBUTOS_DEVCLIN') <> nil) and
     (not unqryDevolucionesCompraLineas.ReadOnly) then
  begin
    // Evita recálculos fiscales y movimientos durante los Post descriptivos.
    FDesempaquetandoAtributos := True;
    try
      DesempaquetarAtributosLineasSku(unqryDevolucionesCompraLineas, 'DEVCLIN',
        TRepositorioArticulosAtributos.Create(unqryDevolucionesCompraLineas.Connection));
    finally
      FDesempaquetandoAtributos := False;
    end;
  end;
end;

initialization
  RegistrarDataModule(TdmDevolucionesCompra);
end.
