{******************************************************************************}
{                                                                              }
{  Módulo:       inLibCajaRectificacion                                        }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       29/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Carga una factura origen como rectificativa o devolución de caja.         }
{******************************************************************************}
unit inLibCajaRectificacion;

interface

uses
  System.Generics.Collections,
  Data.DB, inLibCajaTipos, inLibCajaVentaIntf, inLibArticulosAtributosIntf;

type
  TServicioRectificacionCaja = class(
    TInterfacedObject,
    IServicioRectificacionCaja)
  private
    FRepositorio: IRepositorioConsultasCaja;
    FAtributos: IArticulosAtributosLookup;
    function ResolverDocumentoOrigen(var ASerie, ANumero: string): Currency;
    procedure CopiarTipoFacturaCompleta(AOrigen, ADestino: TDataSet);
    procedure CopiarRetencionOrigen(AOrigen, ADestino: TDataSet);
    procedure CopiarCliente(
      AOrigen, ADestino: TDataSet);
    function ImportePendienteLinea(AOrigen: TDataSet;
      ADevuelto: TDictionary<string, Currency>): Currency;
    procedure CopiarLinea(
      AOrigen, ACabeceraOrigen, ADestino: TDataSet;
      ASigno, ACantidad: Double; AImportePendiente: Currency);
    procedure CopiarLineas(
      AOrigen, ACabeceraOrigen, ADestino, ACabecera: TDataSet;
      ASigno: Double; AReintegrado: Currency);
    procedure CopiarAtributos(AOrigen, ADestino: TDataSet);
    procedure CopiarIvaOrigen(AOrigen, ADestino: TDataSet;
      APorcentaje: Currency);
    procedure AplicarOrigenALineaDevolucion(AOrigen, ADestino: TDataSet;
      const ASerie, ANumero: string);
    procedure CopiarCampoAtributo(AOrigen, ADestino: TDataSet;
      const ANombre: string);
    // Devuelve el líquido de la factura de origen.
    function CargarOrigen(
      const ASerie, ANumero: string;
      ASigno: Double; AReintegrado: Currency;
      ACabecera, ALineas: TDataSet): Currency;
  public
    constructor Create(
      const ARepositorio: IRepositorioConsultasCaja;
      const AAtributos: IArticulosAtributosLookup = nil);
    procedure CargarDevolucion(
      const ASerie, ANumero: string;
      ACabecera, ALineas: TDataSet);
    procedure AplicarOrigenALineasDevolucion(
      const ASerie, ANumero: string; ALineas: TDataSet);
    function Cargar(
      const ASerie, ANumero: string;
      ATipo: TTipoRectificativaCaja;
      ATratamientoMovimientos:
        TTratamientoMovimientosRectificativa;
      ACabecera, ALineas: TDataSet
    ): TResultadoRectificacionCaja;
  end;

const
  CAMPO_LINEA_ORIGEN_DEVOLUCION = 'LINEA_ORIGEN_DEVOLUCION';

function QuedaAlgoPorDevolver(AOrigen: TDataSet): Boolean;
function ResumenUnidadesDevolucion(AOrigen: TDataSet;
  out ADevueltas, APendientes: Double): Boolean;

function AvisoCantidadDevolucionLineaCaja(ALinea: TDataSet;
  ACantidad: Double): string;

procedure ConservarLineasDevolucionCaja(ALineas: TDataSet;
  const ASeleccion: TArray<string>);

implementation

uses
  inLibLineaSku, inLibRedondeo,
  inLibFormatoDocumento, inLibFormatoDocumentoLecturasIntf,
  System.SysUtils, System.StrUtils, inLibMsgCaja, inLibErroresBBDD,
  inLibMsgReparaciones, inLibFacturas, inLibCajaVentaOperacion;

const
  TIPO_FACTURA_COMPLETA_RECTIFICACION = 'NORMAL';

function AvisoCantidadDevolucionLineaCaja(ALinea: TDataSet;
  ACantidad: Double): string;
var
  oOrigen, oMaximo: TField;
begin
  Result := '';
  oOrigen := ALinea.FindField(CAMPO_LINEA_ORIGEN_DEVOLUCION);
  oMaximo := ALinea.FindField(CAMPO_MAXIMO_DEVOLUCION);
  if Assigned(oOrigen) and Assigned(oMaximo) and not oOrigen.IsNull and
    (-ACantidad > oMaximo.AsFloat + 0.000001) then
    Result := Format(SErrorDevolucionCajaLineaSuperaPendiente,
      [oOrigen.AsString, FormatFloat('0.######', oMaximo.AsFloat),
       FormatFloat('0.######', -ACantidad)]);
end;

procedure ConservarLineasDevolucionCaja(ALineas: TDataSet;
  const ASeleccion: TArray<string>);
var
  iConservadas: Integer;
begin
  iConservadas := 0;
  ALineas.DisableControls;
  try
    ALineas.First;
    while not ALineas.Eof do
      if (IndexText(ALineas.FieldByName('LINEA_FACLIN').AsString,
          ASeleccion) >= 0) and
        (ALineas.FieldByName('CANTIDAD_FACLIN').AsFloat < 0) then
      begin
        Inc(iConservadas);
        ALineas.Next;
      end
      else
        ALineas.Delete;
  finally
    ALineas.EnableControls;
  end;
  if iConservadas = 0 then
    raise EValidacionBBDD.Create(SErrorDevolucionArregloSinLineas);
end;

constructor TServicioRectificacionCaja.Create(
  const ARepositorio: IRepositorioConsultasCaja;
  const AAtributos: IArticulosAtributosLookup);
begin
  inherited Create;
  FRepositorio := ARepositorio;
  FAtributos := AAtributos;
end;

procedure TServicioRectificacionCaja.CopiarCliente(
  AOrigen, ADestino: TDataSet);
var
  Indice: Integer;
  CampoOrigen: TField;
  CampoDestino: TField;
begin
  if not (ADestino.State in [dsEdit, dsInsert]) then
  begin
    ADestino.Edit;
  end;
  for Indice := 0 to AOrigen.FieldCount - 1 do
  begin
    CampoOrigen := AOrigen.Fields[Indice];
    CampoDestino := ADestino.FindField(
      CampoOrigen.FieldName);
    if Assigned(CampoDestino) and
       (Pos('CLIENTE', CampoOrigen.FieldName) > 0) then
    begin
      CampoDestino.Value := CampoOrigen.Value;
    end;
  end;
  ADestino.FieldByName('CODIGO_CLI_FAC').AsString :=
    AOrigen.FieldByName('CODIGO_CLI_FAC').AsString;
  ADestino.Post;
end;

procedure TServicioRectificacionCaja.CopiarCampoAtributo(
  AOrigen, ADestino: TDataSet; const ANombre: string);
var
  CampoOrigen, CampoDestino: TField;
begin
  CampoOrigen := AOrigen.FindField(ANombre + '_FACLIN');
  CampoDestino := ADestino.FindField(ANombre);
  if Assigned(CampoOrigen) and Assigned(CampoDestino) and
     not CampoOrigen.IsNull then
    CampoDestino.Value := CampoOrigen.Value;
end;

procedure TServicioRectificacionCaja.CopiarAtributos(
  AOrigen, ADestino: TDataSet);
var
  Partes, ValoresSku: TArray<string>;
  Atributos: TArray<TArticuloAtributo>;
  Campo, Articulo: TField;
  Indice, NumeroAtributos: Integer;
  Nombre: string;
begin
  // La factura guarda ATTR*_FACLIN; Caja usa ATTR* sin ese sufijo.
  // El SKU permite recuperar el desglose de tickets antiguos.
  Partes := nil;
  Campo := AOrigen.FindField('CODIGO_UNIDAD_FACLIN');
  Articulo := AOrigen.FindField('CODIGO_ART_FACLIN');
  if Assigned(Campo) then
  begin
    if Assigned(Articulo) then
      ValoresSku := AtributosSkuPorColumna(Articulo.AsString,
        Campo.AsString, FAtributos);
    if Length(ValoresSku) = 0 then
      Partes := Campo.AsString.Split(['/']);
  end;
  // Los tickets de recogida antiguos pueden guardar el SKU sin rótulos.
  if Assigned(FAtributos) and Assigned(Articulo) and
     (Length(ValoresSku) > 0) then
    Atributos := FAtributos.ObtenerAtributos(Articulo.AsString);
  NumeroAtributos := 0;
  Campo := AOrigen.FindField('NUM_ATRIBUTOS_FACLIN');
  if Assigned(Campo) then
    NumeroAtributos := Campo.AsInteger;
  for Indice := 1 to 5 do
  begin
    Nombre := 'ATTR' + IntToStr(Indice);
    CopiarCampoAtributo(AOrigen, ADestino, Nombre + '_NOMBRE');
    CopiarCampoAtributo(AOrigen, ADestino, Nombre + '_VALOR');
    Campo := ADestino.FindField(Nombre + '_NOMBRE');
    if Assigned(Campo) and (Trim(Campo.AsString) = '') and
       (Indice <= Length(Atributos)) then
      Campo.AsString := Atributos[Indice - 1].NombreAtributo;
    Campo := ADestino.FindField(Nombre + '_VALOR');
    if Assigned(Campo) then
    begin
      if Indice <= Length(ValoresSku) then
        Campo.AsString := ValoresSku[Indice - 1]
      else if (Trim(Campo.AsString) = '') and (Indice < Length(Partes)) then
        Campo.AsString := Partes[Indice];
      if (Trim(Campo.AsString) <> '') and (Indice > NumeroAtributos) then
        NumeroAtributos := Indice;
    end;
  end;
  Campo := ADestino.FindField('NUM_ATRIBUTOS_REQ_FACTURA_LINEA');
  if Assigned(Campo) then
    Campo.AsInteger := NumeroAtributos;
end;

// Clave con la que se reparte lo ya devuelto entre las líneas de la venta:
// el SKU o, en una línea sin SKU ni artículo, su descripción (FZ-998).
// Es el mismo criterio que SQL_MISMA_LINEA_DEVUELTA. Vacía si la línea no
// se puede reconocer (anticipos y artículos sin SKU).
function ClaveLineaDevuelta(AOrigen: TDataSet): string;
var
  oDescripcion: TField;
begin
  Result := UpperCase(Trim(AOrigen.FieldByName(
    'CODIGO_UNIDAD_FACLIN').AsString));
  oDescripcion := AOrigen.FindField('DESCRIPCION_ARTICULO_FACLIN');
  if (Result = '') and Assigned(oDescripcion) and
    (Trim(AOrigen.FieldByName('CODIGO_ART_FACLIN').AsString) = '') and
    (Trim(oDescripcion.AsString) <> '') then
  begin
    Result := #1 + UpperCase(Trim(oDescripcion.AsString));
  end;
end;

// FZ-ISSUE-392: unidades de la línea que quedan por devolver. Lo ya
// devuelto del SKU (CANTIDAD_DEVUELTA_VENTA, igual en todas sus líneas) se
// descuenta de las líneas de ese SKU por orden; ADevuelto lleva lo que
// falta por descontar. Sin esa columna o sin SKU no se descuenta nada.
function CantidadPendienteLinea(
  AOrigen: TDataSet;
  ADevuelto: TDictionary<string, Double>): Double;
var
  oDevuelta, oSku: TField;
  rPorDescontar, rDescuento: Double;
  sSku: string;
begin
  Result := Abs(AOrigen.FieldByName('CANTIDAD_FACLIN').AsFloat);
  oDevuelta := AOrigen.FindField('CANTIDAD_DEVUELTA_VENTA');
  oSku := AOrigen.FindField('CODIGO_UNIDAD_FACLIN');
  sSku := ClaveLineaDevuelta(AOrigen);
  if Assigned(oDevuelta) and Assigned(oSku) and (sSku <> '') then
  begin
    if not ADevuelto.TryGetValue(sSku, rPorDescontar) then
      rPorDescontar := oDevuelta.AsFloat;
    rDescuento := rPorDescontar;
    if rDescuento > Result then
      rDescuento := Result;
    if rDescuento < 0 then
      rDescuento := 0;
    ADevuelto.AddOrSetValue(sSku, rPorDescontar - rDescuento);
    Result := Result - rDescuento;
  end;
end;

function TServicioRectificacionCaja.ImportePendienteLinea(
  AOrigen: TDataSet;
  ADevuelto: TDictionary<string, Currency>): Currency;
var
  sSku: string;
  dDevuelto, dAplicado: Currency;
begin
  Result := Abs(AOrigen.FieldByName('TOTAL_FACLIN').AsCurrency);
  sSku := ClaveLineaDevuelta(AOrigen);
  if not ADevuelto.TryGetValue(sSku, dDevuelto) then
  begin
    dDevuelto := AOrigen.FieldByName('IMPORTE_DEVUELTO_VENTA').AsCurrency;
  end;
  dAplicado := dDevuelto;
  if dAplicado > Result then
  begin
    dAplicado := Result;
  end;
  if dAplicado < 0 then
  begin
    dAplicado := 0;
  end;
  ADevuelto.AddOrSetValue(sSku, dDevuelto - dAplicado);
  Result := Result - dAplicado;
end;

function PorcentajeIvaOrigen(AOrigen, ACabecera: TDataSet): Currency;
const
  PorTipo: array[TTipoIVA] of string =
    (fporivan, fporivar, fporivas, fporivae);
var
  Campo: TField;
  Tipo: Integer;
begin
  Campo := AOrigen.FindField(fporiva);
  if ((Campo = nil) or Campo.IsNull) and Assigned(ACabecera) then
  begin
    // Los tickets antiguos pueden tener el tipo solo en la cabecera.
    Tipo := IndexStr(AOrigen.FieldByName(ftipiva).AsString,
      ['N', 'R', 'S', 'E']);
    if Tipo >= 0 then
      Campo := ACabecera.FindField(PorTipo[TTipoIVA(Tipo)]);
  end;
  if (Campo = nil) or Campo.IsNull then
    raise EValidacionBBDD.CreateFmt(SErrorDevolucionSinIvaOrigenCaja,
      [AOrigen.FieldByName(fdesart).AsString]);
  Result := Campo.AsCurrency;
end;

procedure TServicioRectificacionCaja.CopiarIvaOrigen(
  AOrigen, ADestino: TDataSet; APorcentaje: Currency);
var
  CampoDestino: TField;
begin
  CampoDestino := ADestino.FindField(CAMPO_PORCENTAJE_IVA_ORIGEN);
  if Assigned(CampoDestino) then
  begin
    CampoDestino.AsCurrency := APorcentaje;
    ADestino.FieldByName(fporiva).AsCurrency := APorcentaje;
    ADestino.FieldByName(CAMPO_TIPO_IVA_ORIGEN).AsString :=
      AOrigen.FieldByName(ftipiva).AsString;
    ADestino.FieldByName(CAMPO_SKU_IVA_ORIGEN).AsString :=
      AOrigen.FieldByName('CODIGO_UNIDAD_FACLIN').AsString;
  end;
end;

procedure TServicioRectificacionCaja.AplicarOrigenALineaDevolucion(
  AOrigen, ADestino: TDataSet; const ASerie, ANumero: string);
var
  Sku, Lote, LineaOrigen, Campo: string;
  MarcaOrigen: TBookmark;
  Ambigua: Boolean;
  ConsultaCabecera: IResultadoConsultaCaja;
  CabeceraOrigen: TDataSet;
  Porcentaje: Currency;
begin
  Sku := ADestino.FieldByName('CODIGO_UNIDAD_FACLIN').AsString;
  Lote := Trim(ADestino.FieldByName('LOTE_FACLIN').AsString);
  LineaOrigen := ADestino.FieldByName(CAMPO_LINEA_ORIGEN_DEVOLUCION).AsString;
  Ambigua := False;
  MarcaOrigen := nil;
  AOrigen.First;
  while not AOrigen.Eof and not Ambigua do
  begin
    if SameText(AOrigen.FieldByName('CODIGO_UNIDAD_FACLIN').AsString, Sku) and
       (AOrigen.FieldByName(fcant).AsFloat > 0) and
       ((LineaOrigen = '') or
        SameText(AOrigen.FieldByName(fnrolin).AsString, LineaOrigen)) and
       ((Lote = '') or
        SameText(Trim(AOrigen.FieldByName('LOTE_FACLIN').AsString), Lote)) then
    begin
      if MarcaOrigen <> nil then
        Ambigua := True
      else
        MarcaOrigen := AOrigen.Bookmark;
    end;
    AOrigen.Next;
  end;
  if (MarcaOrigen = nil) or Ambigua then
    raise EValidacionBBDD.CreateFmt(SErrorDevolucionSinLineaIvaOrigenCaja,
      [ADestino.FieldByName(fdesart).AsString]);

  AOrigen.Bookmark := MarcaOrigen;
  CabeceraOrigen := nil;
  if AOrigen.FieldByName(fporiva).IsNull then
  begin
    ConsultaCabecera := FRepositorio.ConsultarCabeceraFactura(ASerie, ANumero);
    CabeceraOrigen := ConsultaCabecera.DataSet;
  end;
  Porcentaje := PorcentajeIvaOrigen(AOrigen, CabeceraOrigen);
  ADestino.Edit;
  for Campo in TArray<string>.Create(ftipiva, fimpcl, fpreciosal,
    fpordto, fdto, fpreciva, fpresiva) do
    ADestino.FieldByName(Campo).Value := AOrigen.FieldByName(Campo).Value;
  CopiarIvaOrigen(AOrigen, ADestino, Porcentaje);
  ADestino.Post;
end;

procedure TServicioRectificacionCaja.AplicarOrigenALineasDevolucion(
  const ASerie, ANumero: string; ALineas: TDataSet);
var
  Consulta: IResultadoConsultaCaja;
  Marca: TBookmark;
begin
  if (ASerie <> '') and (ANumero <> '') then
  begin
    ALineas.CheckBrowseMode;
    Marca := ALineas.Bookmark;
    ALineas.DisableControls;
    try
      ALineas.First;
      while not ALineas.Eof do
      begin
        if EsLineaDevolucionVentaCaja(ALineas) and
           (ALineas.FieldByName(CAMPO_PORCENTAJE_IVA_ORIGEN).IsNull or
            not SameText(
              ALineas.FieldByName(CAMPO_SKU_IVA_ORIGEN).AsString,
              ALineas.FieldByName('CODIGO_UNIDAD_FACLIN').AsString)) then
        begin
          if not Assigned(Consulta) then
            Consulta := FRepositorio.ConsultarLineasFactura(ASerie, ANumero);
          AplicarOrigenALineaDevolucion(Consulta.DataSet, ALineas,
            ASerie, ANumero);
        end;
        ALineas.Next;
      end;
    finally
      if ALineas.BookmarkValid(Marca) then
        ALineas.Bookmark := Marca;
      ALineas.EnableControls;
    end;
  end;
end;

function EsDescuentoAnticipo(AOrigen: TDataSet): Boolean;
begin
  Result := Assigned(AOrigen.FindField(fcodart)) and
    SameText(AOrigen.FieldByName(fcodart).AsString, 'ACUENTA') and
    (AOrigen.FieldByName('CANTIDAD_FACLIN').AsFloat < 0);
end;

procedure TServicioRectificacionCaja.CopiarLinea(
  AOrigen, ACabeceraOrigen, ADestino: TDataSet;
  ASigno, ACantidad: Double; AImportePendiente: Currency);
var
  Indice: Integer;
  CampoOrigen: TField;
  CampoDestino: TField;
  rProporcion: Double;
  sImporte: string;
  dPrecioConIva, dPorcentaje, dImporteOriginal: Currency;
begin
  dPorcentaje := 0;
  if (ASigno < 0) and (ACantidad > 0) then
    dPorcentaje := PorcentajeIvaOrigen(AOrigen, ACabeceraOrigen);
  rProporcion := 1;
  if AOrigen.FieldByName('CANTIDAD_FACLIN').AsFloat <> 0 then
    rProporcion := ACantidad /
      Abs(AOrigen.FieldByName('CANTIDAD_FACLIN').AsFloat);
  ADestino.Append;
  for Indice := 0 to AOrigen.FieldCount - 1 do
  begin
    CampoOrigen := AOrigen.Fields[Indice];
    CampoDestino := ADestino.FindField(
      CampoOrigen.FieldName);
    if Assigned(CampoDestino) and
       (not CampoOrigen.IsNull) then
    begin
      CampoDestino.Value := CampoOrigen.Value;
    end;
  end;
  // Anticipos antiguos: se guardaba el precio base con IVA incluido.
  // Corregir su indicador al cargar evita convertir el IVA en descuento.
  if SameText(AOrigen.FieldByName('CODIGO_ART_FACLIN').AsString,
       'ANTICIPO') and
     (AOrigen.FindField('ESIMP_INCL_TARIFA_FACLIN') <> nil) and
     (ADestino.FindField('ESIMP_INCL_TARIFA_FACLIN') <> nil) and
     (AOrigen.FindField('PRECIO_SALIDA_FACLIN') <> nil) and
     (AOrigen.FindField('PRECIO_VENTA_SIVA_ARTICULO_FACLIN') <> nil) and
     (AOrigen.FindField('PORCENTAJE_DTO_FACLIN') <> nil) and
     (AOrigen.FieldByName('PORCENTAJE_DTO_FACLIN').AsFloat = 0) and
     (Abs(AOrigen.FieldByName('PRECIO_SALIDA_FACLIN').AsCurrency -
       AOrigen.FieldByName(
         'PRECIO_VENTA_SIVA_ARTICULO_FACLIN').AsCurrency) < 0.0001) then
    ADestino.FieldByName('ESIMP_INCL_TARIFA_FACLIN').AsString := 'N';
  CopiarAtributos(AOrigen, ADestino);
  // La sustitutiva conserva ventas, devoluciones y líneas gratuitas.
  // Sólo diferencias y devoluciones fuerzan el signo negativo.
  if (ASigno < 0) and
     (ADestino.FindField('CANTIDAD_FACLIN') <> nil) then
    ADestino.FieldByName('CANTIDAD_FACLIN').AsFloat := ASigno * ACantidad;
  if (ASigno < 0) and (AOrigen.FieldByName('CANTIDAD_FACLIN').AsFloat > 0) and
    Assigned(ADestino.FindField(CAMPO_LINEA_ORIGEN_DEVOLUCION)) then
  begin
    ADestino.FieldByName(CAMPO_LINEA_ORIGEN_DEVOLUCION).AsString :=
      AOrigen.FieldByName('LINEA_FACLIN').AsString;
    ADestino.FieldByName(CAMPO_MAXIMO_DEVOLUCION).AsFloat := ACantidad;
  end;
  if (ASigno < 0) and (ACantidad > 0) then
    CopiarIvaOrigen(AOrigen, ADestino, dPorcentaje);
  for sImporte in TArray<string>.Create(
    'TOTAL_FACLIN', 'TOTAL_FAC_SIVA_FACLIN') do
  begin
    if (ASigno < 0) and Assigned(ADestino.FindField(sImporte)) and
       Assigned(AOrigen.FindField(sImporte)) then
      ADestino.FieldByName(sImporte).AsCurrency :=
        ASigno * rProporcion *
        Abs(AOrigen.FieldByName(sImporte).AsCurrency);
  end;
  if (ASigno < 0) and (ACantidad > 0) and
    (AOrigen.FindField('IMPORTE_DEVUELTO_VENTA') <> nil) and
    not SameText(AOrigen.FieldByName('CODIGO_ART_FACLIN').AsString,
      'ANTICIPO') and
    (AOrigen.FieldByName('CANTIDAD_FACLIN').AsFloat > 0) then
  begin
    { El total ya está redondeado. Dividirlo de nuevo por el peso
      inventaría un descuento. Solo ajustar un resto de abonos previos
      cuando el precio original no devuelve los céntimos pendientes. }
    dPrecioConIva := ADestino.FieldByName(fpreciva).AsCurrency;
    dImporteOriginal := dPrecioConIva * ACantidad;
    dImporteOriginal := RedondearACentimos(dImporteOriginal);
    if ((rProporcion <> 1) or
        (AImportePendiente <> Abs(AOrigen.FieldByName(
          'TOTAL_FACLIN').AsCurrency)) or
        ADestino.FieldByName(fpreciva).IsNull) and
       (dImporteOriginal <> AImportePendiente) then
    begin
      if (rProporcion < 1) and
        (Abs(dImporteOriginal - AImportePendiente) <= 0.01) and
        SameText(ADestino.FieldByName(fimpcl).AsString, 'S') and
        Assigned(ADestino.FindField(CAMPO_RESTO_DEVOLUCION)) then
        ADestino.FieldByName(CAMPO_RESTO_DEVOLUCION).AsCurrency :=
          -AImportePendiente
      else
      begin
        dPrecioConIva := AImportePendiente / ACantidad;
        ADestino.FieldByName(fpreciva).AsCurrency := dPrecioConIva;
        ADestino.FieldByName(fpresiva).AsCurrency :=
          dPrecioConIva / (1 + dPorcentaje / 100);
      end;
    end;
    ADestino.FieldByName('TOTAL_FACLIN').AsCurrency := -AImportePendiente;
  end;
  if (ASigno < 0) and EsDescuentoAnticipo(AOrigen) then
  begin
    // Compensar sólo lo que ya se devolvió en un ticket de anticipo.
    ADestino.FieldByName('CANTIDAD_FACLIN').AsFloat := 1;
    ADestino.FieldByName('TOTAL_FACLIN').AsCurrency := AImportePendiente;
    ADestino.FieldByName('TOTAL_FAC_SIVA_FACLIN').AsCurrency :=
      AImportePendiente / (1 + dPorcentaje / 100);
    ADestino.FieldByName('PRECIO_VENTA_CIVA_ARTICULO_FACLIN').AsCurrency :=
      AImportePendiente;
    ADestino.FieldByName('PRECIO_VENTA_SIVA_ARTICULO_FACLIN').AsCurrency :=
      ADestino.FieldByName('TOTAL_FAC_SIVA_FACLIN').AsCurrency;
  end;
  if (ASigno < 0) and (ACantidad > 0) and
     (EsDescuentoAnticipo(AOrigen) or
      SameText(AOrigen.FieldByName(fcodart).AsString, 'ANTICIPO')) and
     Assigned(ADestino.FindField('PRECIO_SALIDA_FACLIN')) and
     Assigned(ADestino.FindField('ESIMP_INCL_TARIFA_FACLIN')) and
     Assigned(ADestino.FindField('TOTAL_FACLIN')) then
  begin
    ADestino.FieldByName('ESIMP_INCL_TARIFA_FACLIN').AsString := 'S';
    ADestino.FieldByName('PRECIO_SALIDA_FACLIN').AsCurrency :=
      Abs(ADestino.FieldByName('TOTAL_FACLIN').AsCurrency / ACantidad);
  end;
  ADestino.Post;
end;

procedure TServicioRectificacionCaja.CopiarLineas(
  AOrigen, ACabeceraOrigen, ADestino, ACabecera: TDataSet;
  ASigno: Double; AReintegrado: Currency);
var
  oDevuelto: TDictionary<string, Double>;
  oImportes: TDictionary<string, Currency>;
  dImporte: Currency;
  rCantidad: Double;
  bDescuenta, AjusteAplicado: Boolean;
  UltimaLinea, NumeroLinea: Integer;
  Contador: TField;
begin
  UltimaLinea := 0;
  AjusteAplicado := False;
  oDevuelto := TDictionary<string, Double>.Create;
  oImportes := TDictionary<string, Currency>.Create;
  ADestino.DisableControls;
  try
    while not AOrigen.Eof do
    begin
      rCantidad := Abs(AOrigen.FieldByName('CANTIDAD_FACLIN').AsFloat);
      // Sólo la devolución de unidades vendidas descuenta lo ya devuelto.
      bDescuenta := (ASigno < 0) and
        (AOrigen.FieldByName('CANTIDAD_FACLIN').AsFloat > 0);
      if bDescuenta then
        rCantidad := CantidadPendienteLinea(AOrigen, oDevuelto);
      dImporte := 0;
      if bDescuenta and
        (AOrigen.FindField('IMPORTE_DEVUELTO_VENTA') <> nil) then
      begin
        dImporte := ImportePendienteLinea(AOrigen, oImportes);
      end;
      // ACUENTA es un medio de pago aplicado, no otra prenda.
      if (ASigno < 0) and EsDescuentoAnticipo(AOrigen) then
      begin
        if not AjusteAplicado and
           Assigned(AOrigen.FindField('IMPORTE_DEVUELTO_VENTA')) then
        begin
          // El acumulado por SKU se repite en cada línea de anticipo.
          AReintegrado := AReintegrado +
            AOrigen.FieldByName('IMPORTE_DEVUELTO_VENTA').AsCurrency;
          AjusteAplicado := True;
        end;
        dImporte := Abs(AOrigen.FieldByName('TOTAL_FACLIN').AsCurrency);
        if dImporte > AReintegrado then
          dImporte := AReintegrado;
        AReintegrado := AReintegrado - dImporte;
        bDescuenta := True;
        rCantidad := Ord(dImporte > 0);
      end;
      if ((not bDescuenta) or (rCantidad > 0)) and
         ((ASigno > 0) or
          (AOrigen.FieldByName(fcodart).AsString <> CODIGO_AJUSTE_PROMOCION_TPV))
      then
      begin
        CopiarLinea(AOrigen, ACabeceraOrigen, ADestino, ASigno, rCantidad,
          dImporte);
        NumeroLinea := StrToIntDef(
          AOrigen.FieldByName('LINEA_FACLIN').AsString, 0);
        if NumeroLinea > UltimaLinea then
          UltimaLinea := NumeroLinea;
      end;
      AOrigen.Next;
    end;
  finally
    ADestino.EnableControls;
    FreeAndNil(oImportes);
    FreeAndNil(oDevuelto);
  end;
  // Append numera la línea de destino antes de que la copia la sustituya
  // por su número original. La siguiente alta ha de quedar después de todos.
  Contador := ACabecera.FindField('CONTADOR_LINEAS_FAC');
  if Assigned(Contador) and (UltimaLinea > Contador.AsInteger) then
  begin
    ACabecera.Edit;
    Contador.AsInteger := UltimaLinea;
  end;
end;

// True si la venta no tiene líneas o alguna conserva unidades por devolver.
function QuedaAlgoPorDevolver(AOrigen: TDataSet): Boolean;
var
  Devueltas, Pendientes: Double;
begin
  Result := ResumenUnidadesDevolucion(AOrigen, Devueltas, Pendientes);
end;

function ResumenUnidadesDevolucion(AOrigen: TDataSet;
  out ADevueltas, APendientes: Double): Boolean;
var
  oDevuelto: TDictionary<string, Double>;
  Cantidad, Pendiente: Double;
begin
  ADevueltas := 0;
  APendientes := 0;
  Result := AOrigen.IsEmpty;
  oDevuelto := TDictionary<string, Double>.Create;
  try
    AOrigen.First;
    while not AOrigen.Eof do
    begin
      Cantidad := AOrigen.FieldByName('CANTIDAD_FACLIN').AsFloat;
      if Cantidad <= 0 then
        Result := Result or not EsDescuentoAnticipo(AOrigen)
      else
      begin
        Pendiente := CantidadPendienteLinea(AOrigen, oDevuelto);
        APendientes := APendientes + Pendiente;
        ADevueltas := ADevueltas + Cantidad - Pendiente;
        if Pendiente > 0 then
          Result := True;
      end;
      AOrigen.Next;
    end;
    AOrigen.First;
  finally
    FreeAndNil(oDevuelto);
  end;
end;

// FZ-ISSUE-369: la devolución o rectificación de una factura completa se
// calcula como ella (con el recargo y la retención del cliente); la caja
// deja la cabecera como SIMPLIFICADA, que no los lleva, y lo devuelto
// no cuadraba con lo cobrado.
procedure TServicioRectificacionCaja.CopiarTipoFacturaCompleta(
  AOrigen, ADestino: TDataSet);
var
  oTipoOrigen: TField;
begin
  oTipoOrigen := AOrigen.FindField('TIPO_FAC');
  if Assigned(oTipoOrigen) and
     Assigned(ADestino.FindField('TIPO_FAC')) and
     SameText(oTipoOrigen.AsString,
       TIPO_FACTURA_COMPLETA_RECTIFICACION) then
  begin
    if not (ADestino.State in [dsEdit, dsInsert]) then
      ADestino.Edit;
    ADestino.FieldByName('TIPO_FAC').AsString :=
      TIPO_FACTURA_COMPLETA_RECTIFICACION;
    ADestino.Post;
    CopiarRetencionOrigen(AOrigen, ADestino);
  end;
end;

// FZ-ISSUE-934: el abono de una factura completa lleva la retención de la
// factura que rectifica, no la vigente en la empresa. Una factura sin
// retención (por ejemplo, la creada desde un ticket con «Convertir en
// normal») se abona sin ella: con el indicador del cliente a 'N', porque
// con porcentaje 0 el cálculo tomaría el porcentaje de la empresa.
procedure TServicioRectificacionCaja.CopiarRetencionOrigen(
  AOrigen, ADestino: TDataSet);
var
  oPorcentaje: TField;
  oTotal: TField;
  bSinRetencion: Boolean;
begin
  oPorcentaje := AOrigen.FindField('PORCENTAJE_RETENCION_FAC');
  oTotal := AOrigen.FindField('TOTAL_RETENCION_FAC');
  if Assigned(oPorcentaje) and
     Assigned(ADestino.FindField('PORCENTAJE_RETENCION_FAC')) and
     Assigned(ADestino.FindField('ESRETENCIONES_CLIENTE_FAC')) then
  begin
    bSinRetencion := (oPorcentaje.AsCurrency = 0) or
      (Assigned(oTotal) and (oTotal.AsCurrency = 0));
    if not (ADestino.State in [dsEdit, dsInsert]) then
      ADestino.Edit;
    if bSinRetencion then
    begin
      ADestino.FieldByName('ESRETENCIONES_CLIENTE_FAC').AsString := 'N';
      ADestino.FieldByName('PORCENTAJE_RETENCION_FAC').AsCurrency := 0;
    end
    else
      ADestino.FieldByName('PORCENTAJE_RETENCION_FAC').AsCurrency :=
        oPorcentaje.AsCurrency;
    ADestino.Post;
  end;
end;

function TServicioRectificacionCaja.CargarOrigen(
  const ASerie, ANumero: string;
  ASigno: Double; AReintegrado: Currency;
  ACabecera, ALineas: TDataSet): Currency;
var
  ConsultaCabecera: IResultadoConsultaCaja;
  ConsultaLineas: IResultadoConsultaCaja;
begin
  if (not Assigned(ACabecera)) or
     (not Assigned(ALineas)) then
  begin
    raise Exception.Create(
      STextoLosDatosDeLaOperacionDeCajaCaja);
  end;
  ConsultaCabecera :=
    FRepositorio.ConsultarCabeceraFactura(
      ASerie,
      ANumero);
  if ConsultaCabecera.DataSet.IsEmpty then
  begin
    raise Exception.Create(
      FormatearMensajeDocumentos(
        FormatoDocumentoFacturaDelProveedor(FRepositorio, ASerie, ANumero),
        SErrorBorradorRectificarCajaNoEncontrado,
        [ASerie, ANumero]));
  end;
  ConsultaLineas :=
    FRepositorio.ConsultarLineasFactura(
      ASerie,
      ANumero);
  // FZ-ISSUE-392: antes de tocar la operación en curso. Aviso, no error.
  if (ASigno < 0) and
     (not QuedaAlgoPorDevolver(ConsultaLineas.DataSet)) then
    raise EValidacionBBDD.Create(
      FormatearMensajeDocumentos(
        FormatoDocumentoFacturaDelProveedor(FRepositorio, ASerie, ANumero),
        SErrorDevolucionCajaSinPendiente,
        [ASerie, ANumero]));
  CopiarCliente(
    ConsultaCabecera.DataSet,
    ACabecera);
  CopiarTipoFacturaCompleta(
    ConsultaCabecera.DataSet,
    ACabecera);
  Result := 0;
  if Assigned(ConsultaCabecera.DataSet.FindField('TOTAL_LIQUIDO_FAC')) then
    Result := ConsultaCabecera.DataSet.FieldByName(
      'TOTAL_LIQUIDO_FAC').AsCurrency;
  CopiarLineas(
    ConsultaLineas.DataSet,
    ConsultaCabecera.DataSet,
    ALineas, ACabecera,
    ASigno, AReintegrado);
end;

function TServicioRectificacionCaja.ResolverDocumentoOrigen(
  var ASerie, ANumero: string): Currency;
var
  Resolver: IResolverDocumentoDevolucionCaja;
  Documento: TDocumentoOrigenDevolucionCaja;
begin
  Result := 0;
  if Supports(FRepositorio, IResolverDocumentoDevolucionCaja, Resolver) then
  begin
    Documento := Resolver.ResolverDocumentoDevolucion(ASerie, ANumero);
    Result := Documento.AnticipoReintegrado;
    ASerie := Documento.Serie;
    ANumero := Documento.Numero;
  end;
end;

procedure TServicioRectificacionCaja.CargarDevolucion(
  const ASerie, ANumero: string;
  ACabecera, ALineas: TDataSet);
var
  sSerie, sNumero: string;
  Reintegrado: Currency;
begin
  sSerie := ASerie;
  sNumero := ANumero;
  Reintegrado := ResolverDocumentoOrigen(sSerie, sNumero);
  CargarOrigen(
    sSerie,
    sNumero,
    -1, Reintegrado,
    ACabecera,
    ALineas);
end;

function TServicioRectificacionCaja.Cargar(
  const ASerie, ANumero: string;
  ATipo: TTipoRectificativaCaja;
  ATratamientoMovimientos:
    TTratamientoMovimientosRectificativa;
  ACabecera, ALineas: TDataSet
): TResultadoRectificacionCaja;
var
  Signo: Double;
  Reintegrado: Currency;
  DescripcionTipo: string;
begin
  case ATipo of
    trcDiferencias:
      begin
        Signo := -1;
        DescripcionTipo := 'POR DIFERENCIAS';
      end;
    trcSustitutiva:
      begin
        Signo := 1;
        DescripcionTipo := 'SUSTITUTIVA';
      end;
  else
    begin
      raise Exception.Create(
        SErrorTipoRectificativaCajaNoIndicado);
    end;
  end;
  Result.Serie := ASerie;
  Result.Numero := ANumero;
  Reintegrado := ResolverDocumentoOrigen(Result.Serie, Result.Numero);
  Result.LiquidoOrigen := CargarOrigen(
    Result.Serie,
    Result.Numero,
    Signo, Reintegrado,
    ACabecera,
    ALineas);
  Result.Tipo := ATipo;
  Result.TratamientoMovimientos := ATratamientoMovimientos;
  if ATipo = trcSustitutiva then
    Result.TratamientoMovimientos := tmrReemplazarOriginales;
  Result.DescripcionTipo := DescripcionTipo;
end;

end.
