{******************************************************************************}
{                                                                              }
{  Módulo:       inLibFacturasConsolidacion                                    }
{    Tipo:       Librería                                                      }
{ Versión:       1.1.0                                                         }
{   Fecha:       31/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Consolida factura y coordina fiscalidad, stock y transacción.             }
{    La persistencia entra por IRepositorioConsolidacionFactura.               }
{******************************************************************************}
unit inLibFacturasConsolidacion;

interface

uses
  inLibFacturasServiciosIntf, inLibEmisionFiscalIntf,
  inLibFacturasPersistenciaIntf, inLibFacturasRectificativaIntf;

type
  TGenerarVencimientosFactura = reference to function(
    const ASerie, ANumero, AUsuario: string): Integer;

// ARectificativa cierra el vínculo de las rectificativas creadas sin
// emitir (la original pasa a RECTIFICADA al consolidar).
function CrearCasoUsoConsolidacionFactura(
  const AUnidadTrabajo: IUnidadTrabajoFacturas;
  const ARepositorio: IRepositorioConsolidacionFactura;
  const AServicioEmision: IServicioEmisionFiscal;
  const AServicioMovimientos: IServicioMovimientosFactura;
  const ARectificativa: IServicioRectificativaFactura = nil;
  const AValidadorFiscal: IValidadorFiscalFactura = nil;
  const AFacturaRecibida: IServicioFacturaRecibidaInterna = nil;
  AGenerarVencimientos: TGenerarVencimientosFactura = nil
): ICasoUsoConsolidacionFactura;

implementation

uses
  inLibFormatoDocumentoLecturasIntf, inLibVerifactuTipos,
  System.SysUtils,
  inLibMsgFacturas, inLibMsgVentas, inLibFacturasValidacionCabecera,
  inLibPrestaShopColaSenal;

type
  TCasoUsoConsolidacionFactura = class(
    TInterfacedObject,
    ICasoUsoConsolidacionFactura)
  private
    FUnidadTrabajo: IUnidadTrabajoFacturas;
    FRepositorio: IRepositorioConsolidacionFactura;
    FServicioEmision: IServicioEmisionFiscal;
    FServicioMovimientos: IServicioMovimientosFactura;
    FRectificativa: IServicioRectificativaFactura;
    FValidadorFiscal: IValidadorFiscalFactura;
    FFacturaRecibida: IServicioFacturaRecibidaInterna;
    FGenerarVencimientos: TGenerarVencimientosFactura;
    function RegistrarRecibida(
      const ASerie, ANumero, AUsuario: string): string;
    function EvaluarFiscal(
      const ADatos: TDatosFacturaConsolidacion
    ): TResultadoOperacionFactura;
    function Evaluar(
      const ASerie, ANumero: string;
      const ADatos: TDatosFacturaConsolidacion
    ): TResultadoOperacionFactura;
    function CrearSolicitudMovimientos(
      const ASerie, ANumero, AUsuario: string;
      const ADatos: TDatosFacturaConsolidacion
    ): TSolicitudMovimientosFactura;
  public
    constructor Create(
      const AUnidadTrabajo: IUnidadTrabajoFacturas;
      const ARepositorio: IRepositorioConsolidacionFactura;
      const AServicioEmision: IServicioEmisionFiscal;
      const AServicioMovimientos: IServicioMovimientosFactura;
      const ARectificativa: IServicioRectificativaFactura;
      const AValidadorFiscal: IValidadorFiscalFactura;
      const AFacturaRecibida: IServicioFacturaRecibidaInterna;
      AGenerarVencimientos: TGenerarVencimientosFactura);
    function Validar(
      const ASerie, ANumero: string
    ): TResultadoOperacionFactura;
    function Consolidar(
      const ASerie, ANumero, AUsuario: string;
      const AComprobarVersion: TComprobarVersionFactura
    ): TResultadoConsolidacionFactura;
  end;

constructor TCasoUsoConsolidacionFactura.Create(
  const AUnidadTrabajo: IUnidadTrabajoFacturas;
  const ARepositorio: IRepositorioConsolidacionFactura;
  const AServicioEmision: IServicioEmisionFiscal;
  const AServicioMovimientos: IServicioMovimientosFactura;
  const ARectificativa: IServicioRectificativaFactura;
  const AValidadorFiscal: IValidadorFiscalFactura;
  const AFacturaRecibida: IServicioFacturaRecibidaInterna;
  AGenerarVencimientos: TGenerarVencimientosFactura);
begin
  inherited Create;
  FFacturaRecibida := AFacturaRecibida;
  FGenerarVencimientos := AGenerarVencimientos;
  if not Assigned(AUnidadTrabajo) then
    raise EArgumentNilException.Create('AUnidadTrabajo');
  if not Assigned(ARepositorio) then
    raise EArgumentNilException.Create('ARepositorio');
  if not Assigned(AServicioEmision) then
    raise EArgumentNilException.Create('AServicioEmision');
  if not Assigned(AServicioMovimientos) then
    raise EArgumentNilException.Create('AServicioMovimientos');
  FUnidadTrabajo := AUnidadTrabajo;
  FRepositorio := ARepositorio;
  FServicioEmision := AServicioEmision;
  FServicioMovimientos := AServicioMovimientos;
  FRectificativa := ARectificativa;
  FValidadorFiscal := AValidadorFiscal;
end;

// FZ-ISSUE-322: la cuota de IVA de una operación que no lo repercute
// (exportación, intracomunitaria, ISP) solo se comprobaba al grabar la
// cabecera, y desde que se aplaza durante la edición de líneas una factura
// así llegaba a emitirse. Aquí se repite con los totales ya grabados.
function TCasoUsoConsolidacionFactura.EvaluarFiscal(
  const ADatos: TDatosFacturaConsolidacion
): TResultadoOperacionFactura;
var
  Solicitud: TSolicitudValidacionFiscalFactura;
begin
  Result := TResultadoOperacionFactura.Correcto;
  // FZ-ISSUE-859: las copias desde otros documentos pueden llegar sin
  // pasar por BeforePost. Consolidar exige el mismo pais que la edicion.
  if not EsFacturaSimplificadaFiscal(ADatos.TipoFactura, ADatos.TipoFiscal) and
     (Trim(ADatos.CodigoPaisCliente) = '') then
    Result := TResultadoOperacionFactura.Error(
      SErrorPaisClienteEmpresaBorrador)
  else if Assigned(FValidadorFiscal) then
  begin
    Solicitud.TipoOperacion := ADatos.TipoOperacion;
    Solicitud.CodigoPaisCliente := ADatos.CodigoPaisCliente;
    Solicitud.NifCliente := ADatos.NifCliente;
    Solicitud.TotalImpuestos := ADatos.TotalImpuestos;
    try
      FValidadorFiscal.Validar(Solicitud);
    except
      on E: EValidacionFactura do
        Result := TResultadoOperacionFactura.Error(E.Message);
    end;
  end;
end;

function TCasoUsoConsolidacionFactura.Evaluar(
  const ASerie, ANumero: string;
  const ADatos: TDatosFacturaConsolidacion
): TResultadoOperacionFactura;
var
  ResultadoFiscal: TResultadoOperacionFactura;
  ValidadorRecibida: IPreparacionFacturaRecibidaInterna;
begin
  if not ADatos.Encontrada then
  begin
    Result := TResultadoOperacionFactura.Error(
      SErrorBorradorListaNoSeleccionado);
  end
  else
  begin
    Result := EvaluarConsolidacionFactura(
      ASerie,
      ANumero,
      ADatos.Fase,
      ADatos.TipoFactura,
      ADatos.NifCliente,
      ADatos.NumeroLineas,
      FormatoDocumentoFacturaDelProveedor(
        FRepositorio, ASerie, ANumero));
    if Result.Exito then
    begin
      ResultadoFiscal := EvaluarFiscal(ADatos);
      if not ResultadoFiscal.Exito then
        Result := ResultadoFiscal;
      if Result.Exito and Supports(FFacturaRecibida,
           IPreparacionFacturaRecibidaInterna, ValidadorRecibida) then
      begin
        try
          ValidadorRecibida.PrepararAntesDeEmitir(ASerie, ANumero);
        except
          on E: EConsolidacionFactura do
            Result := TResultadoOperacionFactura.Error(E.Message);
        end;
      end;
    end;
  end;
end;

function TCasoUsoConsolidacionFactura.CrearSolicitudMovimientos(
  const ASerie, ANumero, AUsuario: string;
  const ADatos: TDatosFacturaConsolidacion
): TSolicitudMovimientosFactura;
begin
  Result.Serie := ASerie;
  Result.Numero := ANumero;
  Result.Empresa := ADatos.Empresa;
  Result.Cliente := ADatos.Cliente;
  Result.Caja := ADatos.Caja;
  Result.NumeroOperacion := ADatos.NumeroOperacion;
  Result.Fecha := ADatos.FechaMovimiento;
  Result.Usuario := AUsuario;
  Result.ConservarLote := False;
end;

function TCasoUsoConsolidacionFactura.Validar(
  const ASerie, ANumero: string
): TResultadoOperacionFactura;
var
  Datos: TDatosFacturaConsolidacion;
begin
  Datos := FRepositorio.CargarDatosConsolidacion(
    ASerie,
    ANumero,
    False);
  Result := Evaluar(ASerie, ANumero, Datos);
  Result.SinVerifactu := FServicioEmision.Modo = mvSinVerifactu;
end;

function TCasoUsoConsolidacionFactura.Consolidar(
  const ASerie, ANumero, AUsuario: string;
  const AComprobarVersion: TComprobarVersionFactura
): TResultadoConsolidacionFactura;
var
  Datos: TDatosFacturaConsolidacion;
  ResultadoValidacion: TResultadoOperacionFactura;
  ResultadoFiscal: TResultadoEmisionFiscal;
  Resultado: TResultadoConsolidacionFactura;
  SolicitudFiscal: TSolicitudEmisionFiscal;
  SolicitudMovimientos: TSolicitudMovimientosFactura;
  AvisoCartera: string;
begin
  Resultado := Default(TResultadoConsolidacionFactura);
  FUnidadTrabajo.Ejecutar(
    procedure
    begin
      if Assigned(FRectificativa) then
      try
        FRectificativa.ValidarSaldoAntesDeEmitir(ASerie, ANumero);
      except
        on E: ERectificativaFactura do
          raise EConsolidacionFactura.Create(E.Message);
      end;
      Datos := FRepositorio.CargarDatosConsolidacion(
        ASerie,
        ANumero,
        True);
      if Assigned(AComprobarVersion) then
        AComprobarVersion(ASerie, ANumero);
      ResultadoValidacion := Evaluar(ASerie, ANumero, Datos);
      if not ResultadoValidacion.Exito then
        raise EConsolidacionFactura.Create(
          ResultadoValidacion.Mensaje);
      SolicitudFiscal := TSolicitudEmisionFiscal.ParaConsolidacion(
        ASerie,
        ANumero,
        AUsuario);
      ResultadoFiscal := FServicioEmision.Emitir(SolicitudFiscal);
      Resultado.MensajeFiscal := ResultadoFiscal.Mensaje;
      // Una rectificativa creada sin emitir cierra ahora su vínculo: la
      // original pasa a RECTIFICADA y, en sustitución con reemplazo,
      // pierde sus movimientos antes de que se generen los nuevos.
      if Assigned(FRectificativa) and
         SameText(Datos.TipoFactura, 'RECTIFICATIVA') then
      begin
        AvisoCartera := FRectificativa.CompletarEmision(
          ASerie, ANumero, AUsuario);
        if AvisoCartera <> '' then
          Resultado.MensajeFiscal := Resultado.MensajeFiscal +
            sLineBreak + sLineBreak + AvisoCartera;
      end;
      if FacturaDebeGenerarMovimientos(
           Datos.TipoFactura,
           Datos.MueveStock) then
      begin
        SolicitudMovimientos := CrearSolicitudMovimientos(
          ASerie,
          ANumero,
          AUsuario,
          Datos);
        Resultado.MovimientosGenerados :=
          FServicioMovimientos.GenerarSalidas(SolicitudMovimientos);
      end;
    end);
  if Resultado.MovimientosGenerados > 0 then
    SolicitarProcesadoPrestaShop;
  if Assigned(FGenerarVencimientos) then
  try
    FGenerarVencimientos(ASerie, ANumero, AUsuario);
  except
    on E: Exception do
      Resultado.MensajeFiscal := Resultado.MensajeFiscal + sLineBreak +
        Format(SAvisoErrorVencimientosAlConsolidar, [E.Message]);
  end;
  Resultado.MensajeRecibida := RegistrarRecibida(ASerie, ANumero, AUsuario);
  Result := Resultado;
end;

// FZ-ISSUE-358: fuera de la unidad de trabajo de la consolidación. La
// factura emitida ya es definitiva; si la recibida falla, se avisa y se
// puede registrar a mano (el cuadre de facturas internas la señala).
function TCasoUsoConsolidacionFactura.RegistrarRecibida(
  const ASerie, ANumero, AUsuario: string): string;
begin
  Result := '';
  if Assigned(FFacturaRecibida) then
  try
    Result := FFacturaRecibida.Registrar(ASerie, ANumero, AUsuario);
  except
    on E: Exception do
      Result := Format(SAvisoRecibidaInternaNoRegistrada, [E.Message]);
  end;
end;

function CrearCasoUsoConsolidacionFactura(
  const AUnidadTrabajo: IUnidadTrabajoFacturas;
  const ARepositorio: IRepositorioConsolidacionFactura;
  const AServicioEmision: IServicioEmisionFiscal;
  const AServicioMovimientos: IServicioMovimientosFactura;
  const ARectificativa: IServicioRectificativaFactura;
  const AValidadorFiscal: IValidadorFiscalFactura;
  const AFacturaRecibida: IServicioFacturaRecibidaInterna;
  AGenerarVencimientos: TGenerarVencimientosFactura
): ICasoUsoConsolidacionFactura;
begin
  Result := TCasoUsoConsolidacionFactura.Create(
    AUnidadTrabajo,
    ARepositorio,
    AServicioEmision,
    AServicioMovimientos,
    ARectificativa,
    AValidadorFiscal,
    AFacturaRecibida, AGenerarVencimientos);
end;

end.
