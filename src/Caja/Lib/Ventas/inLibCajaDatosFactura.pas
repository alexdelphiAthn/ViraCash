{******************************************************************************}
{                                                                              }
{  Módulo:       inLibCajaDatosFactura                                         }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       29/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Datos de factura compartidos por caja, impresión y persistencia.          }
{******************************************************************************}
unit inLibCajaDatosFactura;

interface

uses
  Data.DB;

type
  TCampoClienteImpresion = (ciNombre, ciDireccion1, ciDireccion2,
    ciCodigoPostal, ciPoblacion, ciProvincia, ciNif);
  TCamposClienteImpresion = set of TCampoClienteImpresion;

  TDatosClienteImpresion = record
    Codigo: string;
    Valores: array[TCampoClienteImpresion] of string;
    function Asignado: Boolean;
  end;

  TDatosCabeceraFactura = record
    Fecha: TDateTime;
    TipoFactura: string;
    CodigoCliente: string;
    RazonSocialEmp: string;
    NifEmp: string;
    MovilEmp: string;
    EmailEmp: string;
    Direccion1Emp: string;
    Direccion2Emp: string;
    PoblacionEmp: string;
    ProvinciaEmp: string;
    CPostalEmp: string;
    CodigoPaisEmp: string;
    NombrePaisEmp: string;
    EsRetencionesEmp: string;
    GrupoZonaIvaEmp: string;
    RazonSocialCli: string;
    NifCli: string;
    MovilCli: string;
    EmailCli: string;
    Direccion1Cli: string;
    Direccion2Cli: string;
    PoblacionCli: string;
    ProvinciaCli: string;
    CPostalCli: string;
    CodigoPaisCli: string;
    NombrePaisCli: string;
    CodigoOficinaContable: string;
    CodigoOrganoGestor: string;
    CodigoUnidadTramitadora: string;
    CodigoIva: string;
    Tarifa: string;
    EsIvaRecargo: string;
    EsIvaExento: string;
    EsImpInclTarifa: string;
    PorcIvaN: Currency;
    TotalIvaN: Currency;
    PorcReN: Currency;
    TotalReN: Currency;
    BaseIN: Currency;
    PorcIvaR: Currency;
    TotalIvaR: Currency;
    PorcReR: Currency;
    TotalReR: Currency;
    BaseIR: Currency;
    PorcIvaS: Currency;
    TotalIvaS: Currency;
    PorcReS: Currency;
    TotalReS: Currency;
    BaseIS: Currency;
    PorcIvaE: Currency;
    TotalIvaE: Currency;
    PorcReE: Currency;
    TotalReE: Currency;
    BaseIE: Currency;
    TotalBases: Currency;
    TotalImpuestos: Currency;
    TotalRetencion: Currency;
    PorcRetencion: Currency;
    TotalLiquido: Currency;
    FormaPago: string;
    Comentarios: string;
  end;

  TReferenciaAdicionalTicket = record
    Serie: string;
    Numero: string;
    Fecha: TDateTime;
  end;

  // FZ-ISSUE-200: factura a la que se refiere una rectificativa o
  // sustitutiva de caja, con el motivo anotado en la devolucion.
  TReferenciaRectificacionTicket = record
    Encontrada: Boolean;
    TipoRelacion: string;
    Serie: string;
    Numero: string;
    Fecha: TDateTime;
    Motivo: string;
    Adicionales: TArray<TReferenciaAdicionalTicket>;
  end;

const
  CAMPOS_CLIENTE_IMPRESION: array[TCampoClienteImpresion] of string = (
    'RAZON_SOCIAL_CLIENTE', 'DIRECCION1_CLIENTE', 'DIRECCION2_CLIENTE',
    'CODIGO_POSTAL_CLIENTE', 'POBLACION_CLIENTE', 'PROVINCIA_CLIENTE',
    'NIF_CLIENTE');

function LeerClienteImpresion(ADataSet: TDataSet;
  const ASufijo: string): TDatosClienteImpresion;

function LineasClienteTicket(const ACliente: TDatosClienteImpresion;
  AAnchoLinea: Integer; ACamposOmitidos: TCamposClienteImpresion = []):
  TArray<string>;

// Las condiciones que lleva la factura, sin modificar la cesta de cobro.
function CampoLineaTicket(ALinea: TDataSet; const ANombre: string): TField;

// Importe con IVA anterior al descuento, redondeado por linea.
function ImporteBrutoLineaTicket(ALinea: TDataSet): Currency;

function LeerCabeceraFactura(
  ADataSet: TDataSet): TDatosCabeceraFactura;

function FormatearTituloFacturaCaja(const ATipo, ADocumento: string): string;

// FZ-ISSUE-2460: el título en una línea o, si no cabe, con el número del
// documento en la siguiente.
function LineasTituloTicket(const ATitulo: string;
  AAnchoLinea: Integer): TArray<string>;

// Lineas del ticket (maximo AAnchoLinea caracteres) que identifican la
// factura rectificada o sustituida. Vacio si no hay referencia.
function LineasReferenciaRectificacion(
  const AReferencia: TReferenciaRectificacionTicket;
  const AFormatoDocumento: string;
  AAnchoLinea: Integer): TArray<string>;

// FZ-ISSUE-369: las líneas de caja suman el total con IVA; la factura
// completa a un cliente en recargo o con retención cobra además el recargo
// y descuenta la retención. La diferencia pasa a la venta (AVentas) o, si
// no hay venta, a la devolución (ADevoluciones, en positivo), para que el
// importe de la operación sea el líquido cobrado.
procedure RepartirAjusteRecargoRetencion(
  const ACabecera: TDatosCabeceraFactura;
  var AVentas, ADevoluciones: Currency);

implementation

uses
  System.SysUtils, System.Math, inLibMsgTickets, inLibFormatoDocumento,
  inLibFacturas;

procedure AnadirTextoPartido(var ALineas: TArray<string>;
  const ATexto: string; AAnchoLinea: Integer);
var
  sResto: string;
begin
  sResto := Trim(ATexto);
  while sResto <> '' do
  begin
    ALineas := ALineas + [Copy(sResto, 1, AAnchoLinea)];
    sResto := Trim(Copy(sResto, AAnchoLinea + 1, MaxInt));
  end;
end;

function TDatosClienteImpresion.Asignado: Boolean;
begin
  Result := (Trim(Codigo) <> '') and (Trim(Codigo) <> '0');
end;

function LeerClienteImpresion(ADataSet: TDataSet;
  const ASufijo: string): TDatosClienteImpresion;
var
  Campo: TCampoClienteImpresion;
begin
  Result := Default(TDatosClienteImpresion);
  if (ADataSet <> nil) and ADataSet.Active and not ADataSet.IsEmpty then
  begin
    Result.Codigo := ADataSet.FieldByName('CODIGO_CLI_FAC').AsString;
    if Result.Asignado then
      for Campo := Low(Campo) to High(Campo) do
        Result.Valores[Campo] := Trim(ADataSet.FieldByName(
          CAMPOS_CLIENTE_IMPRESION[Campo] + ASufijo).AsString);
  end;
end;

function LineasClienteTicket(const ACliente: TDatosClienteImpresion;
  AAnchoLinea: Integer; ACamposOmitidos: TCamposClienteImpresion):
  TArray<string>;
var
  Localidad: string;

  function Valor(ACampo: TCampoClienteImpresion): string;
  begin
    Result := '';
    if not (ACampo in ACamposOmitidos) then
      Result := ACliente.Valores[ACampo];
  end;

begin
  Result := nil;
  if ACliente.Asignado and (AAnchoLinea > 0) then
  begin
    AnadirTextoPartido(Result, Valor(ciNombre), AAnchoLinea);
    AnadirTextoPartido(Result, Valor(ciDireccion1), AAnchoLinea);
    AnadirTextoPartido(Result, Valor(ciDireccion2), AAnchoLinea);
    Localidad := Trim(Valor(ciCodigoPostal) + ' ' + Valor(ciPoblacion));
    AnadirTextoPartido(Result, Localidad, AAnchoLinea);
    AnadirTextoPartido(Result, Valor(ciProvincia), AAnchoLinea);
    if Valor(ciNif) <> '' then
      AnadirTextoPartido(Result, Format(STicketCifNif, [Valor(ciNif)]),
        AAnchoLinea);
    if Length(Result) > 0 then
      Result := [STicketCliente] + Result;
  end;
end;

function LineasReferenciaRectificacion(
  const AReferencia: TReferenciaRectificacionTicket;
  const AFormatoDocumento: string;
  AAnchoLinea: Integer): TArray<string>;
var
  sPlantilla: string;
  Otra: TReferenciaAdicionalTicket;

  procedure AnadirReferencia(const ASerie, ANumero: string;
    AFecha: TDateTime);
  var
    sDocumento: string;
  begin
    sDocumento := FormatearDocumento(AFormatoDocumento, ASerie, ANumero);
    AnadirTextoPartido(
      Result, Format(sPlantilla, [sDocumento]), AAnchoLinea);
    if AFecha <> 0 then
      AnadirTextoPartido(Result, Format(STicketFechaFacturaOriginal,
        [FormatDateTime('dd/mm/yyyy', AFecha)]), AAnchoLinea);
  end;

begin
  Result := nil;
  if AReferencia.Encontrada and (Trim(AReferencia.Serie) <> '') and
     (Trim(AReferencia.Numero) <> '') then
  begin
    sPlantilla := STicketRectificaA;
    if SameText(Trim(AReferencia.TipoRelacion), 'SUSTITUYE') then
      sPlantilla := STicketSustituyeA;
    AnadirReferencia(AReferencia.Serie, AReferencia.Numero, AReferencia.Fecha);
    for Otra in AReferencia.Adicionales do
      AnadirReferencia(Otra.Serie, Otra.Numero, Otra.Fecha);
  end;
end;

procedure RepartirAjusteRecargoRetencion(
  const ACabecera: TDatosCabeceraFactura;
  var AVentas, ADevoluciones: Currency);
var
  cAjuste: Currency;
begin
  cAjuste := ACabecera.TotalReN + ACabecera.TotalReR + ACabecera.TotalReS +
    ACabecera.TotalReE - ACabecera.TotalRetencion;
  if AVentas > 0 then
    AVentas := AVentas + cAjuste
  else if ADevoluciones > 0 then
    ADevoluciones := ADevoluciones - cAjuste;
end;

function FormatearTituloFacturaCaja(const ATipo, ADocumento: string): string;
var
  Plantilla: string;
begin
  Plantilla := STicketFacturaSimplificadaNumero;
  if SameText(Trim(ATipo), 'RECTIFICATIVA') then
    Plantilla := STicketFacturaRectificativaNumero
  else if SameText(Trim(ATipo), 'NORMAL') then
    Plantilla := STicketFacturaNumero;
  Result := Format(Plantilla, [ADocumento]);
end;

function LineasTituloTicket(const ATitulo: string;
  AAnchoLinea: Integer): TArray<string>;
var
  iCorte: Integer;
  sTitulo: string;
begin
  Result := nil;
  sTitulo := Trim(ATitulo);
  iCorte := 0;
  if Length(sTitulo) > AAnchoLinea then
    iCorte := LastDelimiter(' ', sTitulo);
  if iCorte > 0 then
    AnadirTextoPartido(Result, Copy(sTitulo, 1, iCorte - 1), AAnchoLinea);
  AnadirTextoPartido(Result, Copy(sTitulo, iCorte + 1, MaxInt), AAnchoLinea);
end;

function CampoLineaTicket(ALinea: TDataSet; const ANombre: string): TField;
var
  Precio, Campo: TField;
begin
  Result := ALinea.FindField(ANombre);
  // En la recogida se cobra el neto ya pactado. Al imprimir se recuperan
  // las mismas condiciones que al grabar la factura. Los anticipos y las
  // devoluciones conservan sus propios importes.
  if (ANombre = 'PRECIO_SALIDA_FACLIN') or
     (ANombre = 'PORCENTAJE_DTO_FACLIN') or
     (ANombre = 'PRECIO_DTO_FACLIN') or (ANombre = 'CODIGO_TAR_FACLIN') then
  begin
    Precio := ALinea.FindField('PRECIO_SALIDA_DEP');
    if Assigned(Precio) and not Precio.IsNull and
       (ALinea.FieldByName('VIENE_DE_DEPOSITO').AsString = 'S') and
       (ALinea.FieldByName('ACCION_DEPOSITO').AsString = 'COBRAR') then
    begin
      Campo := ALinea.FindField(ANombre.Replace('_FACLIN', '_DEP'));
      if Assigned(Campo) then
        Result := Campo;
    end;
  end;
end;

function ImporteBrutoLineaTicket(ALinea: TDataSet): Currency;
var
  cBruto: Currency;
  Precio, Descuento: TField;
begin
  Result := ALinea.FieldByName('TOTAL_FACLIN').AsCurrency;
  Precio := CampoLineaTicket(ALinea, 'PRECIO_SALIDA_FACLIN');
  Descuento := CampoLineaTicket(ALinea, 'PRECIO_DTO_FACLIN');
  if Assigned(Precio) and Assigned(Descuento) and
     (Descuento.AsCurrency <> 0) then
  begin
    cBruto := Precio.AsCurrency *
      ALinea.FieldByName('CANTIDAD_FACLIN').AsFloat;
    if (ALinea.FindField('ESIMP_INCL_TARIFA_FACLIN') <> nil) and
       SameText(ALinea.FieldByName(
         'ESIMP_INCL_TARIFA_FACLIN').AsString, 'N') then
      cBruto := cBruto * (1 + ALinea.FieldByName(
        'PORCENTAJE_IVA_FACLIN').AsFloat / 100);
    Result := SimpleRoundTo(cBruto, -2);
  end;
end;

function LeerCabeceraFactura(
  ADataSet: TDataSet): TDatosCabeceraFactura;
  function FieldByName(const ANombre: string): TField;
  begin
    Result := ADataSet.FieldByName(ANombre);
  end;
  function FindField(const ANombre: string): TField;
  begin
    Result := ADataSet.FindField(ANombre);
  end;

  function PorcentajeIvaAplicado(ATipo: TTipoIVA;
    const ACampoConfiguracion: string): Currency;
  var
    Campo: TField;
  begin
    Campo := FindField(CAMPOS_IVA_APLICADO[ATipo]);
    if Assigned(Campo) and not Campo.IsNull then
      Result := Campo.AsCurrency
    else
      Result := FieldByName(ACampoConfiguracion).AsCurrency;
  end;

begin
  Result := Default(TDatosCabeceraFactura);
  if FindField('TIPO_FAC') <> nil then
    Result.TipoFactura := FieldByName('TIPO_FAC').AsString;
  Result.Fecha := FieldByName('FECHA_FAC').AsDateTime;
    Result.CodigoCliente := Trim(
      FieldByName('CODIGO_CLI_FAC').AsString);
    if Result.CodigoCliente = '' then
      Result.CodigoCliente := '0';
    Result.RazonSocialEmp :=
      FieldByName('RAZON_SOCIAL_EMPRESA_FAC').AsString;
    Result.NifEmp := FieldByName('NIF_EMPRESA_FAC').AsString;
    Result.MovilEmp := FieldByName('MOVIL_EMPRESA_FAC').AsString;
    Result.EmailEmp := FieldByName('EMAIL_EMPRESA_FAC').AsString;
    Result.Direccion1Emp :=
      FieldByName('DIRECCION1_EMPRESA_FAC').AsString;
    Result.Direccion2Emp :=
      FieldByName('DIRECCION2_EMPRESA_FAC').AsString;
    Result.PoblacionEmp :=
      FieldByName('POBLACION_EMPRESA_FAC').AsString;
    Result.ProvinciaEmp :=
      FieldByName('PROVINCIA_EMPRESA_FAC').AsString;
    Result.CPostalEmp :=
      FieldByName('CODIGO_POSTAL_EMPRESA_FAC').AsString;
    Result.CodigoPaisEmp :=
      FieldByName('CODIGO_PAI_EMPRESA_FAC').AsString;
    Result.NombrePaisEmp :=
      FieldByName('NOMBRE_PAI_EMPRESA_FAC').AsString;
    Result.EsRetencionesEmp :=
      FieldByName('ESRETENCIONES_EMPRESA_FAC').AsString;
    Result.GrupoZonaIvaEmp :=
      FieldByName('GRUPO_ZONA_IVA_EMPRESA_FAC').AsString;
    Result.RazonSocialCli :=
      FieldByName('RAZON_SOCIAL_CLIENTE_FAC').AsString;
    Result.NifCli := FieldByName('NIF_CLIENTE_FAC').AsString;
    Result.MovilCli := FieldByName('MOVIL_CLIENTE_FAC').AsString;
    Result.EmailCli := FieldByName('EMAIL_CLIENTE_FAC').AsString;
    Result.Direccion1Cli :=
      FieldByName('DIRECCION1_CLIENTE_FAC').AsString;
    Result.Direccion2Cli :=
      FieldByName('DIRECCION2_CLIENTE_FAC').AsString;
    Result.PoblacionCli :=
      FieldByName('POBLACION_CLIENTE_FAC').AsString;
    Result.ProvinciaCli :=
      FieldByName('PROVINCIA_CLIENTE_FAC').AsString;
    Result.CPostalCli :=
      FieldByName('CODIGO_POSTAL_CLIENTE_FAC').AsString;
    Result.CodigoPaisCli :=
      FieldByName('CODIGO_PAI_CLIENTE_FAC').AsString;
    Result.NombrePaisCli :=
      FieldByName('NOMBRE_PAI_CLIENTE_FAC').AsString;
    if FindField('CODIGO_OFICINA_CONTABLE_FAC') <> nil then
      Result.CodigoOficinaContable :=
        FieldByName('CODIGO_OFICINA_CONTABLE_FAC').AsString;
    if FindField('CODIGO_ORGANO_GESTOR_FAC') <> nil then
      Result.CodigoOrganoGestor :=
        FieldByName('CODIGO_ORGANO_GESTOR_FAC').AsString;
    if FindField('CODIGO_UNIDAD_TRAMITADORA_FAC') <> nil then
      Result.CodigoUnidadTramitadora :=
        FieldByName('CODIGO_UNIDAD_TRAMITADORA_FAC').AsString;
    Result.CodigoIva := FieldByName('CODIGO_IVA_FAC').AsString;
    Result.Tarifa :=
      FieldByName('TARIFA_ARTICULO_CLIENTE_FAC').AsString;
    Result.EsIvaRecargo :=
      FieldByName('ESIVA_RECARGO_CLIENTE_FAC').AsString;
    Result.EsIvaExento :=
      FieldByName('ESIVA_EXENTO_CLIENTE_FAC').AsString;
    Result.EsImpInclTarifa :=
      FieldByName('ESIMP_INCL_TARIFA_CLIENTE_FAC').AsString;
    Result.PorcIvaN :=
      PorcentajeIvaAplicado(tivaNormal, fporivan);
    Result.TotalIvaN := FieldByName('TOTAL_IVAN_FAC').AsCurrency;
    Result.PorcReN := FieldByName('PORCENTAJE_REN_FAC').AsCurrency;
    Result.TotalReN := FieldByName('TOTAL_REN_FAC').AsCurrency;
    Result.BaseIN := FieldByName('TOTAL_BASEI_IVAN_FAC').AsCurrency;
    Result.PorcIvaR :=
      PorcentajeIvaAplicado(tivaReducido, fporivar);
    Result.TotalIvaR := FieldByName('TOTAL_IVAR_FAC').AsCurrency;
    Result.PorcReR := FieldByName('PORCENTAJE_RER_FAC').AsCurrency;
    Result.TotalReR := FieldByName('TOTAL_RER_FAC').AsCurrency;
    Result.BaseIR := FieldByName('TOTAL_BASEI_IVAR_FAC').AsCurrency;
    Result.PorcIvaS :=
      PorcentajeIvaAplicado(tivaSuperReducido, fporivas);
    Result.TotalIvaS := FieldByName('TOTAL_IVAS_FAC').AsCurrency;
    Result.PorcReS := FieldByName('PORCENTAJE_RES_FAC').AsCurrency;
    Result.TotalReS := FieldByName('TOTAL_RES_FAC').AsCurrency;
    Result.BaseIS := FieldByName('TOTAL_BASEI_IVAS_FAC').AsCurrency;
    Result.PorcIvaE :=
      PorcentajeIvaAplicado(tivaExento, fporivae);
    Result.TotalIvaE := FieldByName('TOTAL_IVAE_FAC').AsCurrency;
    Result.PorcReE := FieldByName('PORCENTAJE_REE_FAC').AsCurrency;
    Result.TotalReE := FieldByName('TOTAL_REE_FAC').AsCurrency;
    Result.BaseIE := FieldByName('TOTAL_BASEI_IVAE_FAC').AsCurrency;
    Result.TotalBases := FieldByName('TOTAL_BASES_FAC').AsCurrency;
    Result.TotalImpuestos :=
      FieldByName('TOTAL_IMPUESTOS_FAC').AsCurrency;
    Result.TotalRetencion :=
      FieldByName('TOTAL_RETENCION_FAC').AsCurrency;
    Result.PorcRetencion :=
      FieldByName('PORCENTAJE_RETENCION_FAC').AsCurrency;
    Result.TotalLiquido :=
      FieldByName('TOTAL_LIQUIDO_FAC').AsCurrency;
  Result.FormaPago := FieldByName('FORMA_PAGO_FAC').AsString;
  Result.Comentarios := FieldByName('COMENTARIOS_FAC').AsString;
end;

end.
