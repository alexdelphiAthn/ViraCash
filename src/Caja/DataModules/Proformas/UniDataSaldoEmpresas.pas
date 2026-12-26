{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataSaldoEmpresas                                          }
{    Tipo:       Repositorio UniDAC                                            }
{ Versión:       1.0.0                                                         }
{   Fecha:       25/12/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    FZ-ISSUE-2254. Lo que se deben dos empresas por los documentos de un      }
{    periodo: facturas internas pendientes, vales canjeados en la otra,        }
{    efectivo movido por cuenta de la otra y el neto. Solo consulta.           }
{******************************************************************************}
unit UniDataSaldoEmpresas;

interface

uses
  Uni,
  inLibFacturasProformaIntf;

type
  // cseBorrador: factura sin consolidar. Se enseña, pero no suma.
  TConceptoSaldoEmpresas = (cseFactura, cseVale, cseEfectivo, cseBorrador);

  // La empresa deudora debe el importe a la acreedora.
  TLineaSaldoEmpresas = record
    Concepto : TConceptoSaldoEmpresas;
    Deudora  : string;
    Acreedora: string;
    Documento: string;
    Fecha    : TDateTime;
    Importe  : Currency;
  end;

  // Género traspasado de una empresa a otra que nadie ha facturado.
  TTraspasosSinFacturar = record
    Origen     : string;
    Destino    : string;
    Operaciones: Integer;
    Unidades   : Double;
  end;

  TSaldoEmpresas = record
    EmpresaA  : string;
    EmpresaB  : string;
    Desde     : TDateTime;
    Hasta     : TDateTime;
    Lineas    : TArray<TLineaSaldoEmpresas>;
    Traspasos : TArray<TTraspasosSinFacturar>;
    // Lo que una debe a la otra, sin compensar.
    function Debe(const ADeudora: string): Currency;
  end;

function CargarSaldoEmpresas(
  AConexion: TUniConnection;
  const ASolicitud: TSolicitudFacturacionCaja): TSaldoEmpresas;

function TextoSaldoEmpresas(const ASaldo: TSaldoEmpresas): string;

implementation

uses
  System.SysUtils,
  System.Classes,
  Data.DB,
  inLibMsgFacturas,
  UniDataRectificativasSql,
  UniDataFacturasProformaRepositorio;

const
  // Pendiente de cada factura: el de sus vencimientos o, si no los tiene,
  // el total. El abono que anuló los vencimientos de su original no resta
  // otra vez.
  SQL_FACTURAS_PENDIENTES =
    'SELECT D.CODIGO_EMP_EMP AS DEUDORA, F.CODIGO_EMP_FAC AS ACREEDORA, ' +
    'CONCAT(TRIM(F.SERIE_FAC), ''/'', TRIM(F.NUMERO_FAC)) AS DOCUMENTO, ' +
    'F.FECHA_FAC AS FECHA, ' +
    'COALESCE((SELECT SUM(E.IMPORTE_PENDIENTE_EFV) ' +
    ' FROM fza_efectos_venta E ' +
    ' WHERE E.SERIE_FAC_EFV = F.SERIE_FAC ' +
    ' AND E.NUMERO_FAC_EFV = F.NUMERO_FAC), ' +
    '(SELECT 0 FROM fza_facturas_relaciones R ' +
    ' JOIN fza_facturas O ON O.SERIE_FAC = R.SERIE_FAC_ORIGEN_FACREL ' +
    ' AND O.NUMERO_FAC = R.NUMERO_FAC_ORIGEN_FACREL ' +
    ' JOIN fza_efectos_venta A ON A.SERIE_FAC_EFV = O.SERIE_FAC ' +
    ' AND A.NUMERO_FAC_EFV = O.NUMERO_FAC ' +
    ' AND A.ESTADO_EFV = ''ANULADO'' ' +
    ' WHERE R.SERIE_FAC_FACREL = F.SERIE_FAC ' +
    ' AND R.NUMERO_FAC_FACREL = F.NUMERO_FAC ' +
    ' AND R.TIPO_RELACION_FACREL = ''RECTIFICA'' ' +
    ' AND ROUND(O.TOTAL_LIQUIDO_FAC + F.TOTAL_LIQUIDO_FAC, 2) = 0 ' +
    ' LIMIT 1), ' +
    'F.TOTAL_LIQUIDO_FAC, 0) AS IMPORTE ' +
    'FROM fza_facturas F ' +
    'JOIN fza_empresas D ' +
    ' ON D.CODIGO_CLI_TRASPASOS_EMP = F.CODIGO_CLI_FAC ' +
    ' AND D.CODIGO_EMP_EMP <> F.CODIGO_EMP_FAC ' +
    'WHERE F.ESCONSOLIDADA_FAC = ''S'' ' +
    ' AND COALESCE(F.FASE_FAC, '''') <> ''CANCELADA'' ' +
    ' AND F.FECHA_FAC BETWEEN :DESDE AND :HASTA ' +
    ' AND ((F.CODIGO_EMP_FAC = :EMPRESA_A ' +
    '   AND D.CODIGO_EMP_EMP = :EMPRESA_B) ' +
    '  OR (F.CODIGO_EMP_FAC = :EMPRESA_B ' +
    '   AND D.CODIGO_EMP_EMP = :EMPRESA_A)) ';
  SQL_ORDEN_FACTURAS_PENDIENTES =
    ' ORDER BY F.FECHA_FAC, F.SERIE_FAC, F.NUMERO_FAC';
  // FZ-ISSUE-2514: lo que falta por consolidar del mismo periodo.
  SQL_BORRADORES =
    'SELECT D.CODIGO_EMP_EMP AS DEUDORA, F.CODIGO_EMP_FAC AS ACREEDORA, ' +
    'CONCAT(TRIM(F.SERIE_FAC), ''/'', TRIM(F.NUMERO_FAC)) AS DOCUMENTO, ' +
    'F.FECHA_FAC AS FECHA, ' +
    'COALESCE(F.TOTAL_LIQUIDO_FAC, 0) AS IMPORTE ' +
    'FROM fza_facturas F ' +
    'JOIN fza_empresas D ' +
    ' ON D.CODIGO_CLI_TRASPASOS_EMP = F.CODIGO_CLI_FAC ' +
    ' AND D.CODIGO_EMP_EMP <> F.CODIGO_EMP_FAC ' +
    'WHERE COALESCE(F.ESCONSOLIDADA_FAC, ''N'') <> ''S'' ' +
    ' AND COALESCE(F.FASE_FAC, '''') <> ''CANCELADA'' ' +
    ' AND F.FECHA_FAC BETWEEN :DESDE AND :HASTA ' +
    ' AND ((F.CODIGO_EMP_FAC = :EMPRESA_A ' +
    '   AND D.CODIGO_EMP_EMP = :EMPRESA_B) ' +
    '  OR (F.CODIGO_EMP_FAC = :EMPRESA_B ' +
    '   AND D.CODIGO_EMP_EMP = :EMPRESA_A)) ';
  // El vale lo debe quien lo emitió a quien lo canjeó, hasta que la
  // propuesta se convierte en factura y se emite: entonces cuenta la factura.
  SQL_VALES_PENDIENTES =
    'SELECT V.CODIGO_EMP_EMI_VL AS DEUDORA, ' +
    'V.CODIGO_EMP_RED_VL AS ACREEDORA, V.CODIGO_VL AS DOCUMENTO, ' +
    'DATE(V.FECHA_REDENCION_VL) AS FECHA, ' +
    'V.IMPORTE_REDIMIDO_VL AS IMPORTE ' +
    'FROM fza_caja_vales V ' +
    'WHERE V.ESTADO_VL = ''REDIMIDO'' ' +
    ' AND DATE(V.FECHA_REDENCION_VL) BETWEEN :DESDE AND :HASTA ' +
    ' AND V.IMPORTE_REDIMIDO_VL > 0 ' +
    ' AND ((V.CODIGO_EMP_RED_VL = :EMPRESA_A ' +
    '   AND V.CODIGO_EMP_EMI_VL = :EMPRESA_B) ' +
    '  OR (V.CODIGO_EMP_RED_VL = :EMPRESA_B ' +
    '   AND V.CODIGO_EMP_EMI_VL = :EMPRESA_A)) ' +
    ' AND NOT EXISTS (SELECT 1 FROM fza_proformas_caja_vales P ' +
    '  JOIN fza_facturas F ON F.SERIE_FAC = P.SERIE_FAC_PROCVL ' +
    '  AND F.NUMERO_FAC = P.NUMERO_FAC_PROCVL ' +
    '  WHERE P.CODIGO_VL_PROCVL = V.CODIGO_VL ' +
    '  AND F.ESCONSOLIDADA_FAC = ''S'') ' +
    'ORDER BY V.FECHA_REDENCION_VL, V.CODIGO_VL';
  SQL_TRASPASOS_SIN_FACTURAR =
    'SELECT T.ORIGEN, T.DESTINO, COUNT(DISTINCT T.OPERACION) ' +
    'AS OPERACIONES, SUM(T.UNIDADES) AS UNIDADES FROM (' +
    'SELECT O.CODIGO_EMP_OPCAJA AS ORIGEN, ' +
    'O.CODIGO_EMP_CONTRA_OPCAJA AS DESTINO, O.ID_OPCAJA AS OPERACION, ' +
    'M.CANTIDAD_MOV - COALESCE((SELECT SUM(V.CANTIDAD_FACTV) ' +
    ' FROM fza_facturas_traspasos_vendidos V ' +
    ' WHERE V.NUMERO_MOV_TA_FACTV = M.NUMERO_MOV), 0) AS UNIDADES ' +
    'FROM fza_caja_operaciones O ' +
    'JOIN fza_movimientos_almacen M ' +
    ' ON M.CODIGO_EMP_MOV = O.CODIGO_EMP_OPCAJA ' +
    ' AND M.CODIGO_ALM_DOC_MOV = O.CODIGO_ALM_OPCAJA ' +
    ' AND M.CODIGO_CAJA_DOC_MOV = O.CODIGO_CAJA_OPCAJA ' +
    ' AND M.NUMERO_OPERACION_DOC_MOV = O.NUMERO_OPERACION_OPCAJA ' +
    'WHERE O.TIPO_OPERACION_OPCAJA = ''TA'' ' +
    ' AND O.ESTRASPASO_OPCAJA = ''S'' ' +
    ' AND ((O.CODIGO_EMP_OPCAJA = :EMPRESA_A ' +
    '   AND O.CODIGO_EMP_CONTRA_OPCAJA = :EMPRESA_B) ' +
    '  OR (O.CODIGO_EMP_OPCAJA = :EMPRESA_B ' +
    '   AND O.CODIGO_EMP_CONTRA_OPCAJA = :EMPRESA_A)) ' +
    ' AND COALESCE(O.FECHA_OP_DIA_OPCAJA, ' +
    ' DATE(O.FECHA_OPERACION_OPCAJA)) BETWEEN :DESDE AND :HASTA ' +
    ' AND M.TIPO_DOC_MOV = ''TA'' AND M.TIPO_MOV = ''S'' ' +
    ' AND M.ESACTIVO_MOV = ''S'' ' +
    ' AND NOT EXISTS (SELECT 1 FROM fza_facturas_operaciones_caja X ' +
    '  WHERE X.ID_OPCAJA_FACOP = O.ID_OPCAJA)) T ' +
    'WHERE T.UNIDADES > 0 ' +
    'GROUP BY T.ORIGEN, T.DESTINO ORDER BY T.ORIGEN, T.DESTINO';

function TSaldoEmpresas.Debe(const ADeudora: string): Currency;
var
  oLinea: TLineaSaldoEmpresas;
begin
  Result := 0;
  for oLinea in Lineas do
    if (oLinea.Concepto <> cseBorrador) and
       SameText(oLinea.Deudora, ADeudora) then
      Result := Result + oLinea.Importe;
end;

function AbrirConsulta(
  AConexion: TUniConnection;
  const ASql: string;
  const ASaldo: TSaldoEmpresas): TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  try
    Result.Connection := AConexion;
    Result.SQL.Text := ASql;
    Result.ParamByName('EMPRESA_A').AsString := ASaldo.EmpresaA;
    Result.ParamByName('EMPRESA_B').AsString := ASaldo.EmpresaB;
    Result.ParamByName('DESDE').AsDate := Trunc(ASaldo.Desde);
    Result.ParamByName('HASTA').AsDate := Trunc(ASaldo.Hasta);
    Result.Open;
  except
    FreeAndNil(Result);
    raise;
  end;
end;

procedure AnadirLinea(
  var ASaldo: TSaldoEmpresas;
  AConcepto: TConceptoSaldoEmpresas;
  const ADeudora, AAcreedora, ADocumento: string;
  AFecha: TDateTime;
  AImporte: Currency);
var
  oLinea: TLineaSaldoEmpresas;
begin
  // Un importe negativo es una deuda en el otro sentido.
  if AImporte <> 0 then
  begin
    oLinea.Concepto := AConcepto;
    oLinea.Documento := ADocumento;
    oLinea.Fecha := AFecha;
    oLinea.Importe := Abs(AImporte);
    oLinea.Deudora := ADeudora;
    oLinea.Acreedora := AAcreedora;
    if AImporte < 0 then
    begin
      oLinea.Deudora := AAcreedora;
      oLinea.Acreedora := ADeudora;
    end;
    ASaldo.Lineas := ASaldo.Lineas + [oLinea];
  end;
end;

procedure CargarLineas(
  AConexion: TUniConnection;
  const ASql: string;
  AConcepto: TConceptoSaldoEmpresas;
  var ASaldo: TSaldoEmpresas);
var
  oConsulta: TUniQuery;
begin
  oConsulta := AbrirConsulta(AConexion, ASql, ASaldo);
  try
    while not oConsulta.Eof do
    begin
      AnadirLinea(ASaldo, AConcepto,
        oConsulta.FieldByName('DEUDORA').AsString,
        oConsulta.FieldByName('ACREEDORA').AsString,
        oConsulta.FieldByName('DOCUMENTO').AsString,
        oConsulta.FieldByName('FECHA').AsDateTime,
        oConsulta.FieldByName('IMPORTE').AsCurrency);
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

// Misma consulta que «Conciliación de efectivo». Lo que la otra empresa
// cobró por cuenta de la del ticket se lo debe; lo que devolvió sale en
// negativo y se lo debe la del ticket.
procedure CargarEfectivo(
  AConexion: TUniConnection;
  const ASolicitud: TSolicitudFacturacionCaja;
  var ASaldo: TSaldoEmpresas);
var
  oDatos: TDataSet;
begin
  oDatos := ConsultarConciliacionEfectivoEmpresas(AConexion, ASolicitud);
  try
    while not oDatos.Eof do
    begin
      AnadirLinea(ASaldo, cseEfectivo,
        oDatos.FieldByName('EMPRESA_PAGO').AsString,
        oDatos.FieldByName('EMPRESA_EMISORA').AsString,
        oDatos.FieldByName('SERIE_FAC').AsString + '/' +
        oDatos.FieldByName('NUMERO_FAC').AsString,
        Trunc(oDatos.FieldByName('FECHA').AsDateTime),
        oDatos.FieldByName('EFECTIVO').AsCurrency);
      oDatos.Next;
    end;
  finally
    FreeAndNil(oDatos);
  end;
end;

procedure CargarTraspasos(
  AConexion: TUniConnection;
  var ASaldo: TSaldoEmpresas);
var
  oConsulta: TUniQuery;
  oTraspasos: TTraspasosSinFacturar;
begin
  oConsulta := AbrirConsulta(AConexion, SQL_TRASPASOS_SIN_FACTURAR, ASaldo);
  try
    while not oConsulta.Eof do
    begin
      oTraspasos.Origen := oConsulta.FieldByName('ORIGEN').AsString;
      oTraspasos.Destino := oConsulta.FieldByName('DESTINO').AsString;
      oTraspasos.Operaciones :=
        oConsulta.FieldByName('OPERACIONES').AsInteger;
      oTraspasos.Unidades := oConsulta.FieldByName('UNIDADES').AsFloat;
      ASaldo.Traspasos := ASaldo.Traspasos + [oTraspasos];
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function CargarSaldoEmpresas(
  AConexion: TUniConnection;
  const ASolicitud: TSolicitudFacturacionCaja): TSaldoEmpresas;
begin
  Result := Default(TSaldoEmpresas);
  Result.EmpresaA := ASolicitud.CodigoEmpresaOrigen;
  Result.EmpresaB := ASolicitud.CodigoEmpresaDestino;
  Result.Desde := ASolicitud.FechaDesde;
  Result.Hasta := ASolicitud.FechaHasta;
  CargarLineas(AConexion, SQL_FACTURAS_PENDIENTES +
    SQLExcluirVentaRetirada('F.CODIGO_EMP_FAC', 'F.SERIE_FAC',
      'F.NUMERO_FAC') + SQL_ORDEN_FACTURAS_PENDIENTES,
    cseFactura, Result);
  CargarLineas(AConexion, SQL_VALES_PENDIENTES, cseVale, Result);
  CargarEfectivo(AConexion, ASolicitud, Result);
  CargarTraspasos(AConexion, Result);
  CargarLineas(AConexion, SQL_BORRADORES +
    SQLExcluirVentaRetirada('F.CODIGO_EMP_FAC', 'F.SERIE_FAC',
      'F.NUMERO_FAC') + SQL_ORDEN_FACTURAS_PENDIENTES,
    cseBorrador, Result);
end;

function Importe(AValor: Currency): string;
begin
  Result := FormatCurr('#,##0.00', AValor);
end;

procedure AnadirConcepto(
  const ASaldo: TSaldoEmpresas;
  AConcepto: TConceptoSaldoEmpresas;
  const ATitulo: string;
  ATexto: TStrings);
var
  oLinea: TLineaSaldoEmpresas;
  bHay: Boolean;
begin
  bHay := False;
  ATexto.Add(ATitulo);
  for oLinea in ASaldo.Lineas do
    if oLinea.Concepto = AConcepto then
    begin
      bHay := True;
      ATexto.Add('  ' + Format(SLineaSaldoEmpresas,
        [DateToStr(oLinea.Fecha), oLinea.Documento, oLinea.Deudora,
         Importe(oLinea.Importe), oLinea.Acreedora]));
    end;
  if not bHay then
    ATexto.Add('  ' + SInfoSaldoEmpresasNada);
  ATexto.Add('');
end;

function HayConcepto(
  const ASaldo: TSaldoEmpresas;
  AConcepto: TConceptoSaldoEmpresas): Boolean;
var
  oLinea: TLineaSaldoEmpresas;
begin
  Result := False;
  for oLinea in ASaldo.Lineas do
    Result := Result or (oLinea.Concepto = AConcepto);
end;

function TextoResultado(const ASaldo: TSaldoEmpresas): string;
var
  cNeto: Currency;
begin
  cNeto := ASaldo.Debe(ASaldo.EmpresaA) - ASaldo.Debe(ASaldo.EmpresaB);
  if cNeto > 0 then
    Result := Format(SResultadoSaldoEmpresas,
      [ASaldo.EmpresaA, Importe(cNeto), ASaldo.EmpresaB])
  else if cNeto < 0 then
    Result := Format(SResultadoSaldoEmpresas,
      [ASaldo.EmpresaB, Importe(-cNeto), ASaldo.EmpresaA])
  else
    Result := SResultadoSaldoEmpresasCero;
end;

function TextoSaldoEmpresas(const ASaldo: TSaldoEmpresas): string;
var
  oTexto: TStringList;
  oTraspasos: TTraspasosSinFacturar;
begin
  oTexto := TStringList.Create;
  try
    oTexto.Add(Format(SCabeceraSaldoEmpresas,
      [ASaldo.EmpresaA, ASaldo.EmpresaB, DateToStr(ASaldo.Desde),
       DateToStr(ASaldo.Hasta)]));
    oTexto.Add('');
    AnadirConcepto(ASaldo, cseFactura, STituloSaldoFacturas, oTexto);
    AnadirConcepto(ASaldo, cseVale, STituloSaldoVales, oTexto);
    AnadirConcepto(ASaldo, cseEfectivo, STituloSaldoEfectivo, oTexto);
    oTexto.Add(Format(STotalSaldoEmpresa, [ASaldo.EmpresaA,
      Importe(ASaldo.Debe(ASaldo.EmpresaA)), ASaldo.EmpresaB]));
    oTexto.Add(Format(STotalSaldoEmpresa, [ASaldo.EmpresaB,
      Importe(ASaldo.Debe(ASaldo.EmpresaB)), ASaldo.EmpresaA]));
    oTexto.Add(TextoResultado(ASaldo));
    if HayConcepto(ASaldo, cseBorrador) then
    begin
      oTexto.Add('');
      AnadirConcepto(ASaldo, cseBorrador, STituloSaldoBorradores, oTexto);
      // El hueco lo pone el apartado siguiente.
      oTexto.Delete(oTexto.Count - 1);
    end;
    if Length(ASaldo.Traspasos) > 0 then
    begin
      oTexto.Add('');
      oTexto.Add(STituloSaldoTraspasos);
      for oTraspasos in ASaldo.Traspasos do
        oTexto.Add('  ' + Format(SLineaSaldoTraspasos,
          [oTraspasos.Origen, oTraspasos.Destino, oTraspasos.Operaciones,
           FormatFloat('#,##0.##', oTraspasos.Unidades)]));
    end;
    if HayConcepto(ASaldo, cseFactura) or HayConcepto(ASaldo, cseVale) or
       HayConcepto(ASaldo, cseEfectivo) then
    begin
      oTexto.Add('');
      oTexto.Add(SNotaSaldoEfectivo);
    end;
    Result := TrimRight(oTexto.Text);
  finally
    FreeAndNil(oTexto);
  end;
end;

end.
