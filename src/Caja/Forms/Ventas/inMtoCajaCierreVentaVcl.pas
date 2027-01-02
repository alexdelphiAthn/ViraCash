{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoCajaCierreVentaVcl                                       }
{    Tipo:       Adaptador VCL                                                 }
{ Versión:       1.0.0                                                         }
{   Fecha:       01/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Coordina el diálogo VCL de cobro y entrega la solicitud al caso de uso.   }
{******************************************************************************}
unit inMtoCajaCierreVentaVcl;

interface

uses
  System.Classes, System.SysUtils, Data.DB, Uni,
  inLibFacturas, inLibFacturasLecturasIntf,
  inLibLogIntf, inLibCarnetCliente,
  inLibCajaTipos, inLibCajaVentaIntf,
  inLibCajaPantallaInyeccion, inLibCajaSubsanacionIntf,
  inMtoCajaFaseCobro, inLibPermisosIntf, inLibArqueoPersistencia;

type
  TConfirmarMotivoDevolucionCaja = function: Boolean of object;
  TLeerMotivoDevolucionCaja = reference to function: string;
  TActualizarRelojCierreCaja = procedure of object;
  TValidarEmpleadoCierreCaja = function: Boolean of object;
  TEnfocarAtributoCierreCaja = procedure(AOrden: Integer) of object;
  TLeerFechaCierreCaja = reference to function: TDateTime;
  TPresentarResultadoCierreCaja = procedure(
    const AResultado: TResultadoCierreVenta;
    AEnviarEmail: Boolean;
    const AEmailEnvio: string) of object;
  TContextoCierreVentaCajaVcl = record
    PresupuestoEmpresa: string;
    PresupuestoSerie: string;
    PresupuestoNumero: string;
    Propietario: TComponent;
    Conexion: TUniConnection;
    Permisos: IPermisosAplicacion;
    RepositorioFacturas: IRepositorioLecturasFactura;
    Cabecera: TDataSet;
    Lineas: TDataSet;
    RepartidorDescuento: IRepartidorDescuento;
    CasoUso: ICasoUsoCierreVentaCaja;
    RegistroLog: IRegistroLog;
    CodigoEmpresa: string;
    CodigoAlmacen: string;
    CodigoCaja: string;
    ClienteCarnet: string;
    TipoRectificativa: TTipoRectificativaCaja;
    TratamientoMovimientos: TTratamientoMovimientosRectificativa;
    SerieRectificada: string;
    NumeroRectificado: string;
    LeerMotivoDevolucion: TLeerMotivoDevolucionCaja;
    SerieOrigenDevolucion: string;
    NumeroOrigenDevolucion: string;
    EmpresaOrigenDevolucion: string;
    AlmacenOrigenDevolucion: string;
    ConfirmarMotivoDevolucion: TConfirmarMotivoDevolucionCaja;
    EnfocarAtributoPendiente: TEnfocarAtributoCierreCaja;
    ActualizarReloj: TActualizarRelojCierreCaja;
    LeerFecha: TLeerFechaCierreCaja;
    PresentarResultado: TPresentarResultadoCierreCaja;
    // Vuelve a pintar el total de la venta que queda detrás del cobro.
    RefrescarTotal: TProc;
    ValidarEmpleado: TValidarEmpleadoCierreCaja;
    ValidarLotes: TProc;
    ConfirmarLotesDevolucion: TProc;
    MarcarCobroIncierto: TProc;
    ValidarDevolucionPendiente: TProc;
    ExigirOrigenDevolucion: Boolean;
    ValidarStock: TProc;
    DependenciasFaseCobro: TDependenciasFaseCobro;
  end;
  TCoordinadorCierreVentaCajaVcl = class
  private
    class function PedirContactoReparacion(
      const AContexto: TContextoCierreVentaCajaVcl;
      AFormulario: TfrmMtoCajaFaseCobro): Boolean; static;
    class function GrabarVenta(
      const AContexto: TContextoCierreVentaCajaVcl;
      const ASolicitud: TSolicitudCierreVenta;
      out AResultado: TResultadoCierreVenta): Boolean; static;
    class procedure ConfigurarFaseCobro(
      const AContexto: TContextoCierreVentaCajaVcl;
      AFormulario: TfrmMtoCajaFaseCobro;
      ATotales: TFacturaTotales); static;
    class procedure AplicarDescuento(
      const AContexto: TContextoCierreVentaCajaVcl;
      AFormulario: TfrmMtoCajaFaseCobro;
      ATotales: TFacturaTotales); static;
    class function PrepararFaseCobro(
      const AContexto: TContextoCierreVentaCajaVcl;
      out AFormulario: TfrmMtoCajaFaseCobro;
      out ATotales: TFacturaTotales;
      const AAplicarPromocion: TFunc<TDatosCarnetCaja>;
      const AOrigenDescuento: TFunc<string>;
      const AImporteOrigenDescuento: TFunc<Currency>;
      AAlPedirVale: TNotifyEvent): Boolean; static;
    class function ConstruirSolicitud(
      const AContexto: TContextoCierreVentaCajaVcl;
      AFormulario: TfrmMtoCajaFaseCobro
    ): TSolicitudCierreVenta; static;
  public
    // Devuelve el resultado del cierre e indica si se canceló el diálogo.
    class function Ejecutar(const AContexto: TContextoCierreVentaCajaVcl;
      out ACobroCancelado: Boolean): Boolean; static;
    // Devuelve las formas de pago corregidas sin emitir documento.
    // AImprimirTicket es False si el usuario subsana con F11 (sin ticket).
    class function EjecutarCobroSubsanacion(
      const AContexto: TContextoCierreVentaCajaVcl;
      const APagos: TPagosSubsanacionCaja;
      AHayLineasFijas: Boolean;
      out APagosNuevos: TPagosSubsanacionCaja;
      out AImprimirTicket: Boolean): Boolean; static;
  end;
  TOrigenDevolucionCajaVcl = record
    Serie: string;
    Numero: string;
    Empresa: string;
    Almacen: string;
    Lote: string;
    Caducidad: TDateTime;
  end;

function PedirMotivoDevolucionCajaVcl(
  AOwner: TComponent;
  ALineas: TDataSet;
  var AMotivo: string): Boolean;
function ConfirmarCambioArqueoVentaVcl(AConexion: TUniConnection;
  const APermisos: IPermisosAplicacion;
  const ASerie, ANumero: string; ANuevoTotal: Currency;
  AModo: TModoCambioArqueoVenta;
  out AConfirmados: TArray<string>): Boolean;
function SeleccionarTicketDevolucionCajaVcl(
  AOwner: TComponent;
  const ARepositorio: IRepositorioConsultasCaja;
  const AEmpresa, AAlmacen, ACaja: string;
  out ASeleccion: TOrigenDevolucionCajaVcl;
  const AEsApartado: TFunc<string, string, Boolean> = nil;
  const AAlCapturarVentaApp: TProc = nil): Boolean;
function SeleccionarVentaOrigenCajaVcl(
  AOwner: TComponent;
  const ARepositorio: IRepositorioConsultasCaja;
  const ASku, AEmpresa, AAlmacen: string;
  out ASeleccion: TOrigenDevolucionCajaVcl): Boolean;

implementation

uses
  Datasnap.DBClient, UniDataModeloPreparacionVentaTpv,
  UniDataArticulosAtributosRepositorio,
  UniDataPromocionConsultoriaTpv,
  inLibTpvMvcIntf, inLibControladorVentaTpv,
  UniDataReparacionesVentaTpv, inLibMsgReparaciones,
  inMtoCajaPrendasReparacionVcl,
  inLibCorreoValidacion,
  inLibFormatoDocumento, UniDataFormatoDocumentoRepositorio,
  inLibMsgComun,
  System.UITypes, System.Generics.Collections, Vcl.Dialogs,
  inLibIdiomaConsultoria, inLibFaseCobro, inLibPromocionTicket,
  inLibCajaLotes,
  inLibErroresBBDD, inLibMensajesVcl, inLibMsgCaja,
  inLibMsgPresupuestos,
  inLibCajaVentaOperacion, inLibCajaDescuentos,
  inMtoModalMotivoDevolucion, inMtoModalDevolucionTicket,
  inMtoModalSeleccionVentaOrigen, UniDataArqueoPersistencia,
  UniDataFaseCobroRepositorio, UniDataCajaConsultasRepositorio,
  UniDataCarnetCliente, System.StrUtils;

type
  // Adaptador de la sesión visual: posee el diálogo y los totales.
  // El controlador recibe operaciones mínimas, nunca el formulario.
  TSesionCierreVentaCajaVcl = class
  private
    FContexto: TContextoCierreVentaCajaVcl;
    FFormulario: TfrmMtoCajaFaseCobro;
    FTotales: TFacturaTotales;
    FSolicitud: TSolicitudCierreVenta;
    FResultado: TResultadoCierreVenta;
    FPromocionAplicada: Boolean;
    FCodigoCanje: string;
    FCanje: TValePromocional;
    FCarnet: TDatosCarnetCaja;
    FVales: TArray<TValePromocional>;
    FReglaDescuentoPromocion: string;
    // Lo que rebaja la promoción o el vale, sin la tarifa (FZ-ISSUE-3066).
    FImportePromocion: Currency;
    FRespaldoPromocion: TRespaldoDatosVentaCaja;
    function AdmitePromocion: Boolean;
    procedure PedirVale(Sender: TObject);
    function CalcularPromocion: TDatosCarnetCaja;
    function OrigenDescuento: string;
    function ImporteOrigenDescuento: Currency;
    procedure RestaurarPromocion;
    procedure EnfocarAtributo(AOrden: Integer);
    function ConfirmarDevolucionConValeCanjeado: Boolean;
    function PrepararCobro: Boolean;
    procedure AplicarCobro;
    function ConfirmarArqueo: Boolean;
    function Grabar: TResultadoGrabacionTpv;
    procedure PresentarResultado;
  public
    constructor Create(const AContexto: TContextoCierreVentaCajaVcl);
    destructor Destroy; override;
    function Ejecutar: Boolean;
  end;

constructor TSesionCierreVentaCajaVcl.Create(
  const AContexto: TContextoCierreVentaCajaVcl);
begin
  inherited Create;
  FContexto := AContexto;
end;

destructor TSesionCierreVentaCajaVcl.Destroy;
begin
  FreeAndNil(FFormulario);
  FreeAndNil(FTotales);
  inherited;
end;

procedure TSesionCierreVentaCajaVcl.EnfocarAtributo(AOrden: Integer);
begin
  if Assigned(FContexto.EnfocarAtributoPendiente) then
    FContexto.EnfocarAtributoPendiente(AOrden);
end;

// Solo se anuncia el saldo que vuelve a cada partida de almacén.
function UnidadesDevueltasRectificativaCaja(ALineas: TDataSet): string;
var
  Marca: TBookmark;
  Sku, Lote, Clave: string;
  Saldos: TDictionary<string, Double>;
  Saldo: Double;
begin
  Result := '';
  if Assigned(ALineas) and ALineas.Active and not ALineas.IsEmpty then
  begin
    Saldos := TDictionary<string, Double>.Create;
    ALineas.DisableControls;
    Marca := ALineas.GetBookmark;
    try
      ALineas.First;
      while not ALineas.Eof do
      begin
        if EsLineaStockRectificativaCaja(ALineas) then
        begin
          Sku := Trim(ALineas.FieldByName(CAMPO_SKU_CAJA).AsString);
          if Sku = '' then
            Sku := Trim(ALineas.FieldByName(CAMPO_ARTICULO_CAJA).AsString);
          if (Sku <> '') and not SameText(Sku, 'ACUENTA') and
             not SameText(Sku, 'ANTICIPO') then
          begin
            Lote := Trim(ALineas.FieldByName(CAMPO_LOTE_CAJA).AsString);
            Clave := UpperCase(Sku);
            if Lote <> '' then
              Clave := Clave + ' [' + UpperCase(Lote) + ']';
            Saldos.TryGetValue(Clave, Saldo);
            Saldos.AddOrSetValue(Clave,
              Saldo + ALineas.FieldByName(CAMPO_CANTIDAD_CAJA).AsFloat);
          end;
        end;
        ALineas.Next;
      end;
      for Clave in Saldos.Keys do
        if Saldos[Clave] < -0.000001 then
          Result := Result + '  - ' + Clave + ' x' +
            FormatFloat('0.##', -Saldos[Clave]) + sLineBreak;
    finally
      if ALineas.BookmarkValid(Marca) then
        ALineas.GotoBookmark(Marca);
      ALineas.FreeBookmark(Marca);
      ALineas.EnableControls;
      Saldos.Free;
    end;
  end;
  Result := TrimRight(Result);
end;

// Avisos previos al cobro de una rectificativa; sin cambiar lo que se graba.
// FZ-ISSUE-1020: «F10 > Rectificar > Por diferencias» (sin ticket de
// devolución) con unidades en negativo: confirma que vuelven al stock.
// FZ-ISSUE-1021: sustitutiva: recuerda lo ya cobrado en el ticket original.
function ConfirmarRectificativaCajaVcl(
  const AContexto: TContextoCierreVentaCajaVcl): Boolean;
var
  sUnidades: string;
  sCobros: string;
  sTicket: string;
  cTotal: Currency;
begin
  Result := True;
  if Trim(AContexto.NumeroRectificado) <> '' then
  begin
    if (AContexto.TipoRectificativa = trcDiferencias) and
       (Trim(AContexto.SerieOrigenDevolucion) = '') then
    begin
      sUnidades := UnidadesDevueltasRectificativaCaja(AContexto.Lineas);
      if sUnidades <> '' then
        Result := MessageDlg_fza(
          Format(SPreguntaRectificativaDevuelveStockCaja, [sUnidades]),
          mtWarning, [mbYes, mbNo], 0, mbNo) = mrYes;
    end
    else if AContexto.TipoRectificativa = trcSustitutiva then
    begin
      sTicket := FormatearReferenciaFactura(AContexto.Conexion,
        AContexto.SerieRectificada, AContexto.NumeroRectificado);
      if TieneRectificativaDiferenciasVigenteCaja(AContexto.Conexion,
        AContexto.SerieRectificada, AContexto.NumeroRectificado) then
        Result := MessageDlg_fza(
          Format(SPreguntaSustitutivaConDiferenciasCaja, [sTicket]),
          mtWarning, [mbYes, mbNo], 0, mbNo) = mrYes
      else
      begin
        sCobros := ResumenCobrosTicketCaja(AContexto.Conexion,
          AContexto.SerieRectificada, AContexto.NumeroRectificado, cTotal);
        if sCobros <> '' then
          ShowMessage_fza(Format(SAvisoSustitutivaTicketCobradoCaja,
            [sTicket, FormatCurr('#,##0.00', cTotal), sCobros]));
      end;
    end;
  end;
end;

function TSesionCierreVentaCajaVcl.AdmitePromocion: Boolean;
begin
  Result := (FContexto.TipoRectificativa = trcNinguna) and
    (Trim(FContexto.NumeroRectificado) = '') and
    (Trim(FContexto.NumeroOrigenDevolucion) = '') and
    (FContexto.Lineas is TClientDataSet) and
    (FContexto.Cabecera is TClientDataSet);
end;

procedure TSesionCierreVentaCajaVcl.PedirVale(Sender: TObject);
begin
  if FFormulario.DatosCobro.ImporteEntregado <> 0 then
    AvisarConLector_fza(TextoConsultoria(
      'Introduzca el vale antes de registrar un pago.'),
      SReleerTrasPrecioPresupuesto)
  else
    FFormulario.ModalResult := mrRetry;
end;

function TSesionCierreVentaCajaVcl.CalcularPromocion: TDatosCarnetCaja;
var
  aDescuentos: TArray<Currency>;
  oLineas: TClientDataSet;
  sEmpresa, sSerie, sNumero, sAvisoCarnet: string;
  bCarnetTitular: Boolean;
  eCanjeCarnet: TResultadoCanjeCarnet;
  eCanjePromocion: TResultadoCanjePromocion;

begin
  FCarnet := Default(TDatosCarnetCaja);
  FReglaDescuentoPromocion := '';
  FImportePromocion := 0;
  if AdmitePromocion then
  begin
    oLineas := TClientDataSet(FContexto.Lineas);
    FCanje := Default(TValePromocional);
    FVales := nil;
    bCarnetTitular := (FContexto.ClienteCarnet <> '') and
      SameText(FContexto.ClienteCarnet,
        FContexto.Cabecera.FieldByName(fcodcli).AsString);
    if bCarnetTitular and HayCompraCarnet(oLineas) and
       (EsCodigoValeCarnet(FCodigoCanje) or
        LeerReglaCarnet(FContexto.Conexion, FContexto.CodigoEmpresa).Activa) then
      FCarnet.Cliente := FContexto.ClienteCarnet;
    if EsCodigoValeCarnet(FCodigoCanje) then
    begin
      FRespaldoPromocion.Capturar(TClientDataSet(FContexto.Cabecera), oLineas);
      FPromocionAplicada := True;
      sAvisoCarnet := '';
      if not bCarnetTitular then
        sAvisoCarnet := 'Pasa el carnet del titular del vale.'
      else
      begin
        eCanjeCarnet := PrepararCanjeCarnet(FContexto.Conexion, oLineas,
          FContexto.CodigoEmpresa, FContexto.ClienteCarnet, FCodigoCanje,
          FCarnet.ImporteCanje);
        case eCanjeCarnet of
          rccValeNoDisponible, rccValeAnulado, rccValeCanjeado:
            sAvisoCarnet := AvisoEstadoValeCarnet(eCanjeCarnet);
          rccSinFamilias:
            sAvisoCarnet := 'El ticket no contiene artículos de las ' +
              'familias de canje del vale.';
          rccSinImporte:
            sAvisoCarnet := 'Los artículos de las familias de canje ' +
              'del vale no tienen importe disponible.';
          rccAplicado:
            FCarnet.ValeCanje := FCodigoCanje;
        end;
      end;
      if sAvisoCarnet <> '' then
      begin
        AvisarConLector_fza(TextoConsultoria(sAvisoCarnet),
          SReleerTrasPrecioPresupuesto);
        FCodigoCanje := '';
        RestaurarPromocion;
      end;
    end
    else if FCodigoCanje <> '' then
    begin
      eCanjePromocion := PrepararCanjePromocion(FContexto.Conexion, oLineas,
        FContexto.CodigoEmpresa, FCodigoCanje, FCanje, aDescuentos);
      if eCanjePromocion <> rcpAplicado then
      begin
        // FZ-ISSUE-3091. El Intro del lector no acepta el rechazo.
        AvisarConLector_fza(AvisoCanjePromocion(eCanjePromocion),
          SReleerTrasPrecioPresupuesto);
        FCodigoCanje := '';
      end;
    end;
    if FCodigoCanje = '' then
      aDescuentos := CalcularPromocionTpv(FContexto.Conexion, oLineas,
        FContexto.CodigoEmpresa, FContexto.CodigoAlmacen,
        FContexto.LeerFecha(), FVales, FReglaDescuentoPromocion);
    if Length(aDescuentos) > 0 then
    begin
      FRespaldoPromocion.Capturar(TClientDataSet(FContexto.Cabecera), oLineas);
      FPromocionAplicada := True;
      FImportePromocion := -DescuentoLineasVenta(oLineas);
      AplicarPromocionTpv(oLineas, aDescuentos);
      FImportePromocion := FImportePromocion + DescuentoLineasVenta(oLineas);
      if Assigned(FContexto.RefrescarTotal) then
        FContexto.RefrescarTotal();
    end;
  end
  else if (FContexto.Lineas is TClientDataSet) and
     (FContexto.Cabecera is TClientDataSet) and
     (FContexto.TipoRectificativa <> trcSustitutiva) then
  begin
    sEmpresa := FContexto.EmpresaOrigenDevolucion;
    if sEmpresa = '' then
      sEmpresa := FContexto.CodigoEmpresa;
    sSerie := FContexto.SerieOrigenDevolucion;
    sNumero := FContexto.NumeroOrigenDevolucion;
    if sNumero = '' then
    begin
      sSerie := FContexto.SerieRectificada;
      sNumero := FContexto.NumeroRectificado;
    end;
    if sNumero <> '' then
    begin
      oLineas := TClientDataSet(FContexto.Lineas);
      FRespaldoPromocion.Capturar(TClientDataSet(FContexto.Cabecera), oLineas);
      FPromocionAplicada := True;
      FCarnet.Ajustes := PrepararDevolucionCarnet(FContexto.Conexion, oLineas,
        sEmpresa, sSerie, sNumero);
      AplicarAjustesPromocionDevolucion(oLineas,
        CalcularAjustesPromocionDevolucion(FContexto.Conexion, oLineas,
          sEmpresa, sSerie, sNumero));
    end;
  end;
  Result := FCarnet;
end;

// FZ-ISSUE-2122: qué ha rebajado la venta al abrir el cobro.
function TSesionCierreVentaCajaVcl.OrigenDescuento: string;
begin
  Result := '';
  if FCanje.Codigo <> '' then
    Result := SCaptionDtoValePromocionalCobroCaja
  else if NombrePromocionRegla(FReglaDescuentoPromocion) <> '' then
    Result := Format(SCaptionDtoPromocionCobroCaja,
      [NombrePromocionRegla(FReglaDescuentoPromocion)]);
end;

function TSesionCierreVentaCajaVcl.ImporteOrigenDescuento: Currency;
begin
  Result := FImportePromocion;
end;

procedure TSesionCierreVentaCajaVcl.RestaurarPromocion;
begin
  if FPromocionAplicada then
  begin
    FRespaldoPromocion.Restaurar(TClientDataSet(FContexto.Cabecera),
      TClientDataSet(FContexto.Lineas));
    FPromocionAplicada := False;
    if Assigned(FContexto.RefrescarTotal) then
      FContexto.RefrescarTotal();
  end;
end;

function TSesionCierreVentaCajaVcl.ConfirmarDevolucionConValeCanjeado: Boolean;
var
  Empresa, Serie, Numero: string;
  Vales: TArray<string>;
begin
  Result := True;
  if (FContexto.TipoRectificativa <> trcSustitutiva) and
     HayLineasNegativasVenta(FContexto.Lineas) then
  begin
    Empresa := FContexto.EmpresaOrigenDevolucion;
    if Empresa = '' then
      Empresa := FContexto.CodigoEmpresa;
    Serie := FContexto.SerieOrigenDevolucion;
    Numero := FContexto.NumeroOrigenDevolucion;
    if Numero = '' then
    begin
      Serie := FContexto.SerieRectificada;
      Numero := FContexto.NumeroRectificado;
    end;
    Vales := ValesCanjeadosAfectadosDevolucion(FContexto.Conexion,
      FContexto.Lineas, Empresa, Serie, Numero);
    if Length(Vales) > 0 then
      Result := MessageDlg_fza(Format(
        SConfirmarDevolucionConValePromocionalCanjeado,
        [string.Join(sLineBreak, Vales)]), mtWarning, [mbYes, mbNo], 0,
        mbNo) = mrYes;
  end;
end;

function TSesionCierreVentaCajaVcl.PrepararCobro: Boolean;
var
  Aviso, sCodigo: string;
  bPedirVale: Boolean;
  oAlPedirVale: TNotifyEvent;
begin
  Aviso := ErrorOrigenDevolucionCaja(FContexto.Lineas,
    (FContexto.TipoRectificativa <> trcNinguna) or
      (Trim(FContexto.NumeroRectificado) <> ''),
    FContexto.ExigirOrigenDevolucion or
      (HayLineasNegativasVenta(FContexto.Lineas) and
       ExigeOrigenCarnet(FContexto.Conexion, FContexto.CodigoEmpresa)),
    FContexto.SerieRectificada,
    FContexto.NumeroRectificado,
    FContexto.SerieOrigenDevolucion, FContexto.NumeroOrigenDevolucion);
  Result := False;
  if Aviso <> '' then
    ShowMessage_fza(Aviso)
  else if FContexto.ValidarEmpleado() then
  begin
    Result := ConfirmarRectificativaCajaVcl(FContexto);
    if Result and Assigned(FContexto.ConfirmarLotesDevolucion) then
      FContexto.ConfirmarLotesDevolucion();
    if Result and Assigned(FContexto.ValidarDevolucionPendiente) then
      FContexto.ValidarDevolucionPendiente();
    if Result then
      Result := ConfirmarDevolucionConValeCanjeado;
    oAlPedirVale := nil;
    if AdmitePromocion then
      oAlPedirVale := PedirVale;
    if Result then
      repeat
        Result := TCoordinadorCierreVentaCajaVcl.PrepararFaseCobro(
          FContexto, FFormulario, FTotales, CalcularPromocion,
          OrigenDescuento, ImporteOrigenDescuento, oAlPedirVale);
        bPedirVale := Assigned(FFormulario) and
          (FFormulario.ModalResult = mrRetry);
        if bPedirVale then
        begin
          sCodigo := FCodigoCanje;
          if InputQuery_fza(TextoConsultoria('Vale promocional'),
            TextoConsultoria('Código del vale promocional'), sCodigo) then
            FCodigoCanje := Trim(sCodigo);
          FreeAndNil(FFormulario);
          FreeAndNil(FTotales);
          RestaurarPromocion;
        end;
      until not bPedirVale;
  end;
end;

procedure TSesionCierreVentaCajaVcl.AplicarCobro;
begin
  TCoordinadorCierreVentaCajaVcl.AplicarDescuento(
    FContexto, FFormulario, FTotales);
  FSolicitud := TCoordinadorCierreVentaCajaVcl.ConstruirSolicitud(
    FContexto, FFormulario);
  FSolicitud.Grabacion.DatosCobro.ValesPromocion := FVales;
  FSolicitud.Grabacion.DatosCobro.ReglaDescuentoPromocion :=
    FReglaDescuentoPromocion;
  FSolicitud.Grabacion.DatosCobro.CanjePromocion := FCanje;
  FSolicitud.Grabacion.DatosCobro.Carnet := FCarnet;
end;

function TSesionCierreVentaCajaVcl.ConfirmarArqueo: Boolean;
var
  oModo: TModoCambioArqueoVenta;
begin
  Result := True;
  if FContexto.NumeroRectificado <> '' then
  begin
    oModo := mcavDiferencias;
    if FContexto.TipoRectificativa = trcSustitutiva then
      oModo := mcavSustitutiva;
    Result := ConfirmarCambioArqueoVentaVcl(
      FContexto.Conexion, FContexto.Permisos,
      FContexto.SerieRectificada, FContexto.NumeroRectificado,
      FContexto.Cabecera.FieldByName('TOTAL_LIQUIDO_FAC').AsCurrency,
      oModo, FSolicitud.Grabacion.ArqueosConfirmados);
  end;
end;

function TSesionCierreVentaCajaVcl.Grabar: TResultadoGrabacionTpv;
begin
  Result.IntentoCompletado := TCoordinadorCierreVentaCajaVcl.GrabarVenta(
    FContexto, FSolicitud, FResultado);
  Result.Grabada := FResultado.Grabada;
end;

procedure TSesionCierreVentaCajaVcl.PresentarResultado;
var
  oVale: TValePromocional;
  sVales: string;
begin
  try
    FContexto.PresentarResultado(FResultado,
      FFormulario.EnviarEmail, FFormulario.EmailEnvio);
  finally
    if Length(FVales) > 0 then
    begin
      sVales := TextoConsultoria('Vales promocionales emitidos');
      for oVale in FVales do
        sVales := sVales + sLineBreak + oVale.Codigo;
      AvisarConLector_fza(sVales, SReleerTrasPrecioPresupuesto);
    end;
  end;
end;

function ReintentarVentaRechazada(const ARegistro: IRegistroLog;
  const AMensaje: string): Boolean;
begin
  ARegistro.RegistrarError(AMensaje);
  Result := MessageDlg_fza(AMensaje, mtWarning, [mbRetry, mbCancel],
    0, mbCancel) = mrRetry;
end;

function TSesionCierreVentaCajaVcl.Ejecutar: Boolean;
var
  oModelo: IModeloPreparacionVentaTpv;
  oInteraccion: TInteraccionCierreVentaTpv;
begin
  oModelo := TModeloPreparacionVentaTpv.Create(FContexto.Lineas,
    FContexto.ValidarStock, FContexto.ValidarLotes,
    function(AMensaje: string): Boolean
    begin
      Result := ReintentarVentaRechazada(FContexto.RegistroLog, AMensaje);
    end,
    procedure
    begin
      RestaurarPromocion;
    end, TRepositorioArticulosAtributos.Create(FContexto.Conexion));
  oInteraccion.EnfocarAtributo := EnfocarAtributo;
  oInteraccion.PrepararCobro := PrepararCobro;
  oInteraccion.AplicarCobro := AplicarCobro;
  oInteraccion.ConfirmarArqueo := ConfirmarArqueo;
  oInteraccion.Grabar := Grabar;
  oInteraccion.PresentarResultado := PresentarResultado;
  Result := TControladorVentaTpv.CerrarVenta(oModelo, oInteraccion);
end;

function ConfirmarCambioArqueoVentaVcl(AConexion: TUniConnection;
  const APermisos: IPermisosAplicacion;
  const ASerie, ANumero: string; ANuevoTotal: Currency;
  AModo: TModoCambioArqueoVenta;
  out AConfirmados: TArray<string>): Boolean;
begin
  AConfirmados := ConsultarArqueosCambioVenta(AConexion,
    ASerie, ANumero, ANuevoTotal, AModo);
  Result := Length(AConfirmados) = 0;
  if not Result then
  begin
    if not EsRootParaCambiarArqueo(APermisos) then
      ShowMessage_fza(SArqueoVentaRequiereRoot)
    else if AModo = mcavSustitutiva then
      Result := MessageDlg_fza(Format(SArqueoVentaSustitutivaConfirmar,
        [string.Join(', ', AConfirmados)]), mtWarning,
        [mbYes, mbNo], 0, mbNo) = mrYes
    else
      Result := MessageDlg_fza(Format(SArqueoVentaConfirmar,
        [string.Join(', ', AConfirmados)]), mtWarning,
        [mbYes, mbNo], 0, mbNo) = mrYes;
  end;
  if not Result then
    AConfirmados := nil;
end;

function SeleccionarTicketDevolucionCajaVcl(
  AOwner: TComponent;
  const ARepositorio: IRepositorioConsultasCaja;
  const AEmpresa, AAlmacen, ACaja: string;
  out ASeleccion: TOrigenDevolucionCajaVcl;
  const AEsApartado: TFunc<string, string, Boolean>;
  const AAlCapturarVentaApp: TProc): Boolean;
var
  SeleccionModal: TTicketDevolucionSeleccionado;
begin
  ASeleccion := Default(TOrigenDevolucionCajaVcl);
  Result := TfrmModalDevolucionTicket.Ejecutar(
    AOwner,
    ARepositorio,
    AEmpresa,
    AAlmacen,
    ACaja,
    SeleccionModal,
    AEsApartado,
    AAlCapturarVentaApp);
  if Result then
  begin
    ASeleccion.Serie := SeleccionModal.Serie;
    ASeleccion.Numero := SeleccionModal.Numero;
    ASeleccion.Empresa := SeleccionModal.Empresa;
    ASeleccion.Almacen := SeleccionModal.Almacen;
  end;
end;

function SeleccionarVentaOrigenCajaVcl(
  AOwner: TComponent;
  const ARepositorio: IRepositorioConsultasCaja;
  const ASku, AEmpresa, AAlmacen: string;
  out ASeleccion: TOrigenDevolucionCajaVcl): Boolean;
var
  SeleccionModal: TVentaOrigenSeleccionada;
begin
  ASeleccion := Default(TOrigenDevolucionCajaVcl);
  Result := TfrmModalSeleccionVentaOrigen.Ejecutar(
    AOwner,
    ARepositorio,
    ASku,
    AEmpresa,
    AAlmacen,
    SeleccionModal);
  if Result then
  begin
    ASeleccion.Serie := SeleccionModal.Serie;
    ASeleccion.Numero := SeleccionModal.Numero;
    ASeleccion.Empresa := SeleccionModal.Empresa;
    ASeleccion.Almacen := SeleccionModal.Almacen;
    ASeleccion.Lote := SeleccionModal.Lote;
    ASeleccion.Caducidad := SeleccionModal.Caducidad;
  end;
end;

function PedirMotivoDevolucionCajaVcl(
  AOwner: TComponent;
  ALineas: TDataSet;
  var AMotivo: string): Boolean;
var
  Motivo: string;
begin
  Result := True;
  if HayLineasNegativasVenta(ALineas) and
     (Trim(AMotivo) = '') then
  begin
    if TfrmModalMotivoDevolucion.Ejecutar(AOwner, Motivo) then
      AMotivo := Motivo
    else
      Result := False;
  end;
end;

class procedure TCoordinadorCierreVentaCajaVcl.ConfigurarFaseCobro(
  const AContexto: TContextoCierreVentaCajaVcl;
  AFormulario: TfrmMtoCajaFaseCobro;
  ATotales: TFacturaTotales);
var
  oEntrada: TEntradaFaseCobro;
begin
  oEntrada := Default(TEntradaFaseCobro);
  oEntrada.CodigoEmpresa := AContexto.CodigoEmpresa;
  oEntrada.CodigoAlmacen := AContexto.CodigoAlmacen;
  oEntrada.CodigoCaja := AContexto.CodigoCaja;
  if (AContexto.NumeroRectificado <> '') and
     (Trim(AContexto.EmpresaOrigenDevolucion) <> '') and
     not SameText(AContexto.EmpresaOrigenDevolucion, AContexto.CodigoEmpresa)
  then
  begin
    oEntrada.EmpresaEmisora := AContexto.EmpresaOrigenDevolucion;
    oEntrada.AlmacenEmision := AContexto.AlmacenOrigenDevolucion;
    oEntrada.CajaEmision := CAJA_AUXILIAR_DEVOLUCION;
  end;
  oEntrada.Fecha := AContexto.LeerFecha();
  oEntrada.CodigoCliente :=
    AContexto.Cabecera.FieldByName('CODIGO_CLI_FAC').AsString;
  oEntrada.EmailCliente :=
    AContexto.Cabecera.FieldByName('EMAIL_CLIENTE_FAC').AsString;
  oEntrada.NifCliente :=
    AContexto.Cabecera.FieldByName('NIF_CLIENTE_FAC').AsString;
  oEntrada.CodigoPaisCliente :=
    AContexto.Cabecera.FieldByName(
      'CODIGO_PAI_CLIENTE_FAC').AsString;
  oEntrada.NombrePaisCliente :=
    AContexto.Cabecera.FieldByName(
      'NOMBRE_PAI_CLIENTE_FAC').AsString;
  oEntrada.HayLineasDeposito :=
    HayLineasDepositoVenta(AContexto.Lineas);
  if AContexto.NumeroRectificado <> '' then
    oEntrada.RectificaA :=
      FormatearReferenciaFactura(AContexto.Conexion,
      AContexto.SerieRectificada, AContexto.NumeroRectificado);
  if Trim(AContexto.NumeroOrigenDevolucion) <> '' then
  begin
    oEntrada.EmpresaOrigen := AContexto.EmpresaOrigenDevolucion;
    oEntrada.SerieOrigen := AContexto.SerieOrigenDevolucion;
    oEntrada.NumeroOrigen := AContexto.NumeroOrigenDevolucion;
  end
  else if Trim(AContexto.NumeroRectificado) <> '' then
  begin
    oEntrada.EmpresaOrigen := AContexto.CodigoEmpresa;
    oEntrada.SerieOrigen := AContexto.SerieRectificada;
    oEntrada.NumeroOrigen := AContexto.NumeroRectificado;
  end;
  if Trim(oEntrada.EmpresaOrigen) = '' then
    oEntrada.EmpresaOrigen := AContexto.CodigoEmpresa;
  AFormulario.Configurar(oEntrada);
  AFormulario.CargarDatosDesdeFactura(ATotales);
end;

class procedure TCoordinadorCierreVentaCajaVcl.AplicarDescuento(
  const AContexto: TContextoCierreVentaCajaVcl;
  AFormulario: TfrmMtoCajaFaseCobro;
  ATotales: TFacturaTotales);
begin
  if AFormulario.DatosCobro.ImporteDescuentoGlobal > 0 then
  begin
    AplicarRepartoDescuentoDataSet(
      AContexto.RepartidorDescuento,
      AContexto.Lineas,
      AFormulario.DatosCobro.ImporteDescuentoGlobal);
    ATotales.ProcesarFacturaCompleta;
  end;
end;

function ValidarContactoReparacion(const AValores: array of string): Boolean;
begin
  Result := (Trim(AValores[0]) <> '') and
    (Length(Trim(AValores[0])) <= 200) and (Trim(AValores[1]) <> '') and
    (Length(Trim(AValores[1])) <= 40);
  if not Result then
    ShowMessage_fza(SErrorContactoReparacion)
  else
  begin
    Result := (Trim(AValores[2]) = '') or
      ((Length(Trim(AValores[2])) <= 200) and
       EmailDocumentoValido(Trim(AValores[2])));
    if not Result then
      ShowMessage_fza(SErrorCorreoContactoReparacion);
  end;
end;

class function TCoordinadorCierreVentaCajaVcl.PedirContactoReparacion(
  const AContexto: TContextoCierreVentaCajaVcl;
  AFormulario: TfrmMtoCajaFaseCobro): Boolean;
var
  oReparaciones: TReparacionesVentaTpv;
  Valores: array[0..2] of string;
begin
  Result := True;
  if AContexto.TipoRectificativa = trcNinguna then
  begin
    oReparaciones := TReparacionesVentaTpv.Create(AContexto.Conexion);
    try
      if oReparaciones.HayServicios(AContexto.Lineas) then
      begin
        Valores[0] := AContexto.Cabecera.FieldByName(
          'RAZON_SOCIAL_CLIENTE_FAC').AsString;
        Valores[1] := AContexto.Cabecera.FieldByName(
          'MOVIL_CLIENTE_FAC').AsString;
        Valores[2] := AContexto.Cabecera.FieldByName(
          'EMAIL_CLIENTE_FAC').AsString;
        // FZ-ISSUE-787: con el cliente tecleado en la caja el nombre
        // llegaba vacío; se propone el de su ficha.
        oReparaciones.CompletarContactoCliente(
          AContexto.Cabecera.FieldByName('CODIGO_CLI_FAC').AsString,
          Valores[0], Valores[1], Valores[2]);
        Result := InputQuery_fza(STituloContactoReparacion,
          [SNombreContactoReparacion, STelefonoContactoReparacion,
           SCorreoContactoReparacion], Valores,
          function(const AValores: array of string): Boolean
          begin
            Result := ValidarContactoReparacion(AValores);
          end);
        if Result then
          Result := ElegirPrendasReparacion(AContexto.Propietario,
            AContexto.Conexion,AContexto.Lineas,AContexto.CodigoEmpresa,
            AContexto.CodigoAlmacen,
            AContexto.Cabecera.FieldByName('CODIGO_CLI_FAC').AsString,
            AFormulario.DatosCobro.PrendasReparacion);
        if Result then
        begin
          AFormulario.DatosCobro.NombreReparacion := Trim(Valores[0]);
          AFormulario.DatosCobro.TelefonoReparacion := Trim(Valores[1]);
          AFormulario.DatosCobro.EmailReparacion := Trim(Valores[2]);
        end;
      end;
    finally
      FreeAndNil(oReparaciones);
    end;
  end;
end;

class function TCoordinadorCierreVentaCajaVcl.PrepararFaseCobro(
  const AContexto: TContextoCierreVentaCajaVcl;
  out AFormulario: TfrmMtoCajaFaseCobro;
  out ATotales: TFacturaTotales;
  const AAplicarPromocion: TFunc<TDatosCarnetCaja>;
  const AOrigenDescuento: TFunc<string>;
  const AImporteOrigenDescuento: TFunc<Currency>;
  AAlPedirVale: TNotifyEvent): Boolean;
var
  Documento: TDocumentoOrigenDevolucionCaja;
  Carnet: TDatosCarnetCaja;
begin
  AFormulario := nil;
  ATotales := nil;
  AContexto.ActualizarReloj;
  EscribirFechaCabeceraVenta(AContexto.Cabecera, AContexto.LeerFecha());
  Result := True;
  if (Trim(AContexto.EmpresaOrigenDevolucion) <> '') and
     not SameText(AContexto.EmpresaOrigenDevolucion, AContexto.CodigoEmpresa)
  then
  begin
    Result := EsDevolucionExclusivaCaja(AContexto.Lineas);
    if not Result then
      ShowMessage_fza(SErrorDevolucionOtraEmpresaConVenta)
    else
    begin
      Documento := ResolverDocumentoDevolucionCajaUniDAC(AContexto.Conexion,
        AContexto.SerieRectificada, AContexto.NumeroRectificado);
      if not SameText(Documento.Empresa, AContexto.EmpresaOrigenDevolucion) or
         not SameText(Documento.Almacen, AContexto.AlmacenOrigenDevolucion) or
         (Trim(Documento.Almacen) = '') then
        raise EValidacionBBDD.Create(SErrorEmisorDevolucionCajaIncompleto);
      CopiarEmisorDevolucionCajaUniDAC(AContexto.Conexion, Documento,
        AContexto.Cabecera);
    end;
  end;
  if Result then
    Result := AContexto.ConfirmarMotivoDevolucion;
  if Result and HayLineasGratuitasCaja(AContexto.Lineas) then
  begin
    Result := MessageDlg_fza(SConfirmarLineasGratuitasCaja,
      mtWarning, [mbYes, mbNo], 0, mbNo) = mrYes;
  end;
  if Result then
  begin
    Carnet := AAplicarPromocion();
    ATotales := TFacturaTotales.Create(
      AContexto.Conexion,
      AContexto.RepositorioFacturas,
      AContexto.Cabecera,
      AContexto.Lineas,
      nil,
      AContexto.RegistroLog);
    ATotales.ProcesarFacturaCompleta;
    AFormulario := TfrmMtoCajaFaseCobro.Create(
      AContexto.Propietario,
      AContexto.DependenciasFaseCobro);
    AFormulario.DatosCobro.Carnet := Carnet;
    AFormulario.OrigenDescuento := AOrigenDescuento();
    AFormulario.ImporteOrigenDescuento := AImporteOrigenDescuento();
    ConfigurarFaseCobro(AContexto, AFormulario, ATotales);
    AFormulario.ConfigurarValePromocional(
      TextoConsultoria('Vale promocional…'), AAlPedirVale);
    Result := PedirContactoReparacion(AContexto, AFormulario);
    if Result then
      Result := AFormulario.ShowModal = mrOk;
    if not Result then
      AFormulario.DeshacerTotalesFactura;
  end;
end;

class function TCoordinadorCierreVentaCajaVcl.ConstruirSolicitud(
  const AContexto: TContextoCierreVentaCajaVcl;
  AFormulario: TfrmMtoCajaFaseCobro
): TSolicitudCierreVenta;
var
  dtFecha: TDateTime;
  oCobro: TResultadoFaseCobro;
  oDocumento: TDocumentoCierreVenta;
begin
  oCobro := AFormulario.ObtenerResultado;
  oDocumento := ResolverDocumentoCierreVenta(
    oCobro.TipoImpresion = tiFactura,
    oCobro.SerieDocumento,
    oCobro.SerieFactura,
    oCobro.FechaFactura,
    AContexto.NumeroRectificado <> '');
  AContexto.ActualizarReloj;
  dtFecha := AContexto.LeerFecha();
  EscribirFechaCabeceraVenta(AContexto.Cabecera, dtFecha);
  Result := Default(TSolicitudCierreVenta);
  Result.Grabacion.PresupuestoEmpresa := AContexto.PresupuestoEmpresa;
  Result.Grabacion.PresupuestoSerie := AContexto.PresupuestoSerie;
  Result.Grabacion.PresupuestoNumero := AContexto.PresupuestoNumero;
  Result.TipoImpresion := oCobro.TipoImpresion;
  Result.Grabacion.CodigoEmpresa := AContexto.CodigoEmpresa;
  Result.Grabacion.CodigoAlmacen := AContexto.CodigoAlmacen;
  Result.Grabacion.CodigoCaja := AContexto.CodigoCaja;
  Result.Grabacion.SerieDocumento := oDocumento.Serie;
  Result.Grabacion.TipoFactura := oDocumento.TipoFactura;
  Result.Grabacion.FechaFactura := oDocumento.FechaFactura;
  Result.Grabacion.FechaOperacion := dtFecha;
  Result.Grabacion.NumeroManual := oCobro.NumeroManual;
  Result.Grabacion.TipoRectificativa :=
    AContexto.TipoRectificativa;
  Result.Grabacion.SerieRectificada := AContexto.SerieRectificada;
  Result.Grabacion.NumeroRectificado := AContexto.NumeroRectificado;
  Result.Grabacion.TratamientoMovimientos :=
    AContexto.TratamientoMovimientos;
  Result.Grabacion.MotivoDevolucion :=
    AContexto.LeerMotivoDevolucion();
  Result.Grabacion.SerieOrigenDevolucion :=
    AContexto.SerieOrigenDevolucion;
  Result.Grabacion.NumeroOrigenDevolucion :=
    AContexto.NumeroOrigenDevolucion;
  Result.Grabacion.EmpresaOrigenDevolucion :=
    AContexto.EmpresaOrigenDevolucion;
  Result.Grabacion.AlmacenOrigenDevolucion :=
    AContexto.AlmacenOrigenDevolucion;
  Result.Grabacion.DatosCobro := oCobro.DatosCobro;
end;

class function TCoordinadorCierreVentaCajaVcl.EjecutarCobroSubsanacion(
  const AContexto: TContextoCierreVentaCajaVcl;
  const APagos: TPagosSubsanacionCaja;
  AHayLineasFijas: Boolean;
  out APagosNuevos: TPagosSubsanacionCaja;
  out AImprimirTicket: Boolean): Boolean;
var
  oFormulario: TfrmMtoCajaFaseCobro;
  oTotales: TFacturaTotales;
begin
  APagosNuevos := nil;
  AImprimirTicket := True;
  oFormulario := nil;
  oTotales := TFacturaTotales.Create(
    AContexto.Conexion,
    AContexto.RepositorioFacturas,
    AContexto.Cabecera,
    AContexto.Lineas,
    nil,
    AContexto.RegistroLog);
  try
    oTotales.ProcesarFacturaCompleta;
    oFormulario := TfrmMtoCajaFaseCobro.Create(
      AContexto.Propietario,
      AContexto.DependenciasFaseCobro);
    ConfigurarFaseCobro(AContexto, oFormulario, oTotales);
    oFormulario.ConfigurarSubsanacion(APagos, AHayLineasFijas);
    Result := oFormulario.ShowModal = mrOk;
    if Result then
    begin
      APagosNuevos := oFormulario.PagosSubsanacion;
      AImprimirTicket := oFormulario.TipoImpresion <> tiSinTicket;
    end;
  finally
    FreeAndNil(oFormulario);
    FreeAndNil(oTotales);
  end;
end;

class function TCoordinadorCierreVentaCajaVcl.GrabarVenta(
  const AContexto: TContextoCierreVentaCajaVcl;
  const ASolicitud: TSolicitudCierreVenta;
  out AResultado: TResultadoCierreVenta): Boolean;
var
  bRepetir: Boolean;
  oResultado: TResultadoCierreVenta;
begin
  Result := False;
  oResultado := Default(TResultadoCierreVenta);
  repeat
    bRepetir := False;
    try
      Result := EjecutarConReintentoBloqueoBBDD(
        procedure
        begin
          if Assigned(AContexto.ValidarLotes) then
            AContexto.ValidarLotes();
          oResultado := AContexto.CasoUso.Ejecutar(ASolicitud);
        end,
        function: Boolean
        begin
          Result := MessageDlg_fza(Format(
            SAvisoSerieOcupada,
            [ASolicitud.Grabacion.SerieDocumento]),
            mtWarning, [mbRetry, mbCancel], 0, mbRetry) = mrRetry;
        end);
    except
      on E: EStockInsuficienteCaja do
        bRepetir := ReintentarVentaRechazada(AContexto.RegistroLog,
          MensajeErrorGuardarTicketCaja(E.Message));
      on E: EGrabacionVentaCaja do
        if E.PermiteReintentar then
          bRepetir := ReintentarVentaRechazada(AContexto.RegistroLog,
            E.Message)
        else
        begin
          if (E is EConfirmacionInciertaCaja) and
             Assigned(AContexto.MarcarCobroIncierto) then
            AContexto.MarcarCobroIncierto();
          AContexto.RegistroLog.RegistrarError(E.Message);
          MessageDlg_fza(E.Message, mtWarning, [mbOK], 0);
        end;
    end;
  until not bRepetir;
  AResultado := oResultado;
end;

class function TCoordinadorCierreVentaCajaVcl.Ejecutar(
  const AContexto: TContextoCierreVentaCajaVcl;
  out ACobroCancelado: Boolean): Boolean;
var
  oSesion: TSesionCierreVentaCajaVcl;
begin
  ACobroCancelado := False;
  oSesion := TSesionCierreVentaCajaVcl.Create(AContexto);
  try
    Result := oSesion.Ejecutar;
    ACobroCancelado := Assigned(oSesion.FFormulario) and
      (oSesion.FFormulario.ModalResult = mrCancel);
  finally
    FreeAndNil(oSesion);
  end;
end;

end.
