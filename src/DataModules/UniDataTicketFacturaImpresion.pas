{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataTicketFacturaImpresion                                 }
{    Tipo:       Adaptador UniDAC                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       03/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Datos de caja que un ticket (factura simplificada) muestra además de la   }
{    factura: datasets FastReport 'Ticket' (vendedor, tienda, pie de ticket    }
{    de la empresa, entregado y cambio) y 'Pagos Ticket' (líneas de pago).     }
{    Se crean dentro del data module de impresión de facturas para que         }
{    RebindReportDataSetsByDataModule los publique junto a 'Facturas' y        }
{    'Lineas Facturas', también en el diseñador.                               }
{    El enlace con la operación usa las columnas de caja de la factura, que    }
{    están indexadas (IDX_AGRUPACION_OPCAJA y PK de fza_caja_pagos).           }
{******************************************************************************}
unit UniDataTicketFacturaImpresion;

interface

uses
  System.Classes, Uni, frxDBSet;

const
  // El reembolso se enlaza a la rectificativa por documento; su caja
  // y su contador pertenecen a la empresa que devuelve el dinero.
  SQL_PAGO_DEVOLUCION_INTEREMPRESA =
    'f.CODIGO_CAJA_FAC = ''99'' AND f.TIPO_FAC = ''RECTIFICATIVA'' ' +
    'AND p.SERIE_OPERACION_PAGO = f.SERIE_FAC ' +
    'AND EXISTS (SELECT 1 FROM fza_caja_operaciones D ' +
    ' WHERE D.SERIE_FAC_OPCAJA = f.SERIE_FAC ' +
    ' AND D.NUMERO_FAC_OPCAJA = f.NUMERO_FAC ' +
    ' AND D.TIPO_OPERACION_OPCAJA = ''DV'' ' +
    ' AND D.CODIGO_EMP_OPCAJA <> f.CODIGO_EMP_FAC ' +
    ' AND D.CODIGO_EMP_OPCAJA = p.CODIGO_EMP_PAGO ' +
    ' AND D.CODIGO_ALM_OPCAJA = p.CODIGO_ALM_PAGO ' +
    ' AND D.CODIGO_CAJA_OPCAJA = p.CODIGO_CAJA_PAGO ' +
    ' AND D.NUMERO_OPERACION_OPCAJA = p.NUMERO_OPERACION_PAGO) ';

// Crea una sola vez los datasets del ticket dentro de ADataModule.
procedure AsegurarDatosTicketImpresion(ADataModule: TComponent;
  AConexion: TUniConnection);

// Abre los datasets del ticket para la factura indicada.
procedure AbrirDatosTicketImpresion(ADataModule: TComponent;
  const ASerie, ANumero: string);

procedure CargarMuestraTicketImpresion(AOwner, AModulo: TComponent;
  ACabecera, ALineas: TfrxDBDataset);

implementation

uses
  System.SysUtils, Data.DB, Datasnap.DBClient;

const
  cNombreConsultaTicket = 'unqryTicketPrint';
  cNombreConsultaPagos  = 'unqryPagosTicketPrint';
  cNombreDatosTicket    = 'fxdsTicketPrint';
  cNombreDatosPagos     = 'fxdsPagosTicketPrint';

  // También admite el pago hecho en otra caja por cuenta del emisor.
  cSqlPagosDocumento =
    'p.SERIE_OPERACION_PAGO = f.SERIE_FAC ' +
    'AND ((p.CODIGO_EMP_PAGO = f.CODIGO_EMP_FAC ' +
    ' AND p.CODIGO_ALM_PAGO = f.CODIGO_ALM_FAC ' +
    ' AND p.CODIGO_CAJA_PAGO = f.CODIGO_CAJA_FAC ' +
    ' AND p.NUMERO_OPERACION_PAGO = f.NUMERO_OPERACION_FAC) ' +
    'OR (' + SQL_PAGO_DEVOLUCION_INTEREMPRESA + ')) ';

  cSqlTicket =
    'SELECT f.SERIE_FAC, f.NUMERO_FAC, ' +
    '       COALESCE(NULLIF(TRIM(empl.DIMINUTIVO_TICKET_EMPL), ''''), ' +
    '                NULLIF(TRIM(empl.NOMBRE_EMPL), ''''), ' +
    '                o.CODIGO_EMPLEADO_OPCAJA, f.CODIGO_CAJERO_FAC) ' +
    '         AS VENDEDOR_TICKET, ' +
    '       alm.NOMBRE_ALM_ALM, alm.DIRECCION_ALM, alm.POBLACION_ALM, ' +
    '       alm.CODIGO_POSTAL_ALM, alm.TELEFONO_ALM, ' +
    '       emp.TEXTO_PIE_TICKET_CAJA_1_EMP, emp.TEXTO_PIE_TICKET_CAJA_2_EMP, ' +
    '       emp.TEXTO_PIE_TICKET_CAJA_3_EMP, emp.TEXTO_PIE_TICKET_CAJA_4_EMP, ' +
    '       COALESCE((SELECT SUM(p.IMPORTE_ENTREGADO_PAGO) ' +
    '                   FROM fza_caja_pagos p ' +
    '                  WHERE ' + cSqlPagosDocumento +
    '), 0) AS ENTREGADO_TICKET, ' +
    '       COALESCE((SELECT SUM(p.IMPORTE_CAMBIO_PAGO) ' +
    '                   FROM fza_caja_pagos p ' +
    '                  WHERE ' + cSqlPagosDocumento +
    '), 0) AS CAMBIO_TICKET ' +
    '  FROM fza_facturas f ' +
    '  LEFT JOIN fza_caja_operaciones o ' +
    '    ON o.CODIGO_EMP_OPCAJA = f.CODIGO_EMP_FAC ' +
    '   AND o.CODIGO_ALM_OPCAJA = f.CODIGO_ALM_FAC ' +
    '   AND o.CODIGO_CAJA_OPCAJA = f.CODIGO_CAJA_FAC ' +
    '   AND o.NUMERO_OPERACION_OPCAJA = f.NUMERO_OPERACION_FAC ' +
    '   AND o.SERIE_FAC_OPCAJA = f.SERIE_FAC ' +
    '   AND o.NUMERO_FAC_OPCAJA = f.NUMERO_FAC ' +
    '  LEFT JOIN fza_empleados empl ' +
    '    ON empl.CODIGO_EMPL = ' +
    '       COALESCE(o.CODIGO_EMPLEADO_OPCAJA, f.CODIGO_CAJERO_FAC) ' +
    '  LEFT JOIN fza_almacenes alm ON alm.CODIGO_ALM_ALM = f.CODIGO_ALM_FAC ' +
    '  LEFT JOIN fza_empresas emp ON emp.CODIGO_EMP_EMP = f.CODIGO_EMP_FAC ' +
    ' WHERE f.SERIE_FAC = :SERIE AND f.NUMERO_FAC = :NUMERO';

  cSqlPagosTicket =
    'SELECT p.NUMERO_LINEA_PAGO, p.CODIGO_FP_CFP, ' +
    '       CASE WHEN UPPER(TRIM(fp.DESCRIPCION_FORMA_PAGO_CFP)) ' +
    '            = ''VALE TIENDA (MIGRADO)'' THEN ''VALE'' ' +
    '       ELSE COALESCE(NULLIF(TRIM(fp.DESCRIPCION_FORMA_PAGO_CFP), ' +
    '            ''''), p.CODIGO_FP_CFP) END AS DESCRIPCION_FORMA_PAGO_CFP, ' +
    '       p.IMPORTE_ENTREGADO_PAGO, p.IMPORTE_CAMBIO_PAGO, ' +
    '       p.IMPORTE_ENTREGADO_PAGO - p.IMPORTE_CAMBIO_PAGO ' +
    '         AS IMPORTE_PAGADO_PAGO ' +
    '  FROM fza_facturas f ' +
    '  JOIN fza_caja_pagos p ' +
    '    ON ' + cSqlPagosDocumento +
    '  LEFT JOIN fza_caja_formas_pago fp ' +
    '    ON fp.CODIGO_FP_CFP = p.CODIGO_FP_CFP ' +
    ' WHERE f.SERIE_FAC = :SERIE AND f.NUMERO_FAC = :NUMERO ' +
    ' ORDER BY p.NUMERO_LINEA_PAGO';

procedure CrearDatos(ADataModule: TComponent; AConexion: TUniConnection;
  const sConsulta, sDatos, sUsuario, sSql: string);
var
  oConsulta: TUniQuery;
  oDatos: TfrxDBDataset;
begin
  oConsulta := TUniQuery.Create(ADataModule);
  oConsulta.Name := sConsulta;
  oConsulta.Connection := AConexion;
  oConsulta.SQL.Text := sSql;
  oDatos := TfrxDBDataset.Create(ADataModule);
  oDatos.Name := sDatos;
  oDatos.UserName := sUsuario;
  oDatos.CloseDataSource := False;
  oDatos.DataSet := oConsulta;
end;

procedure AsegurarDatosTicketImpresion(ADataModule: TComponent;
  AConexion: TUniConnection);
begin
  if (ADataModule = nil) or
     (ADataModule.FindComponent(cNombreDatosTicket) <> nil) then
    Exit;
  CrearDatos(ADataModule, AConexion, cNombreConsultaTicket,
    cNombreDatosTicket, 'Ticket', cSqlTicket);
  CrearDatos(ADataModule, AConexion, cNombreConsultaPagos,
    cNombreDatosPagos, 'Pagos Ticket', cSqlPagosTicket);
end;

procedure AbrirConsulta(ADataModule: TComponent;
  const sNombreConsulta, sNombreDatos, ASerie, ANumero: string);
var
  oComponente: TComponent;
  oConsulta: TUniQuery;
  oDatos: TfrxDBDataset;
begin
  oComponente := ADataModule.FindComponent(sNombreConsulta);
  if oComponente is TUniQuery then
  begin
    oConsulta := TUniQuery(oComponente);
    oConsulta.Close;
    oConsulta.ParamByName('SERIE').AsString := ASerie;
    oConsulta.ParamByName('NUMERO').AsString := ANumero;
    oConsulta.Open;
    oDatos := TfrxDBDataset(ADataModule.FindComponent(sNombreDatos));
    if Assigned(oDatos) then
      oDatos.DataSet := oConsulta;
  end;
end;

procedure AbrirDatosTicketImpresion(ADataModule: TComponent;
  const ASerie, ANumero: string);
begin
  if Assigned(ADataModule) then
  begin
    AbrirConsulta(ADataModule, cNombreConsultaTicket, cNombreDatosTicket,
      ASerie, ANumero);
    AbrirConsulta(ADataModule, cNombreConsultaPagos, cNombreDatosPagos,
      ASerie, ANumero);
  end;
end;

function CrearTablaMuestra(AOwner: TComponent;
  ADatos: TfrxDBDataset): TClientDataSet;
var
  oCampo: TField;
begin
  Result := TClientDataSet.Create(AOwner);
  for oCampo in ADatos.GetDataSet.Fields do
    Result.FieldDefs.Add(oCampo.FieldName, oCampo.DataType, oCampo.Size);
  Result.CreateDataSet;
  Result.LogChanges := False;
end;

procedure AgregarRegistroMuestra(ADatos: TDataSet;
  const ACampos: array of string; const AValores: array of Variant);
var
  i: Integer;
begin
  Assert(Length(ACampos) = Length(AValores));
  ADatos.Append;
  for i := 0 to High(ACampos) do
    ADatos.FieldByName(ACampos[i]).Value := AValores[i];
  ADatos.Post;
end;

procedure CargarMuestraTicketImpresion(AOwner, AModulo: TComponent;
  ACabecera, ALineas: TfrxDBDataset);
const
  cCamposLinea: array[0..11] of string = ('SERIE_FAC_FACLIN',
    'NUMERO_FAC_FACLIN', 'LINEA_FACLIN', 'DESCRIPCION_ARTICULO_FACLIN',
    'DESCRIPCION_PRINT_FACLIN', 'CODIGO_UNIDAD_FACLIN', 'CANTIDAD_FACLIN',
    'PRECIO_VENTA_CIVA_ARTICULO_FACLIN', 'PORCENTAJE_DTO_FACLIN',
    'TOTAL_FACLIN', 'TOTAL_BRUTO_TICKET', 'ESFACTURA_TA_CAJA');
  cCamposPago: array[0..5] of string = ('NUMERO_LINEA_PAGO',
    'CODIGO_FP_CFP', 'DESCRIPCION_FORMA_PAGO_CFP', 'IMPORTE_ENTREGADO_PAGO',
    'IMPORTE_CAMBIO_PAGO', 'IMPORTE_PAGADO_PAGO');
var
  oTicket, oPagos: TfrxDBDataset;
  oCabeceraMuestra, oLineasMuestra, oTicketMuestra, oPagosMuestra: TClientDataSet;
  dFecha: TDateTime;
begin
  oTicket := TfrxDBDataset(AModulo.FindComponent(cNombreDatosTicket));
  oPagos := TfrxDBDataset(AModulo.FindComponent(cNombreDatosPagos));
  oCabeceraMuestra := CrearTablaMuestra(AOwner, ACabecera);
  oLineasMuestra := CrearTablaMuestra(AOwner, ALineas);
  oTicketMuestra := CrearTablaMuestra(AOwner, oTicket);
  oPagosMuestra := CrearTablaMuestra(AOwner, oPagos);

  dFecha := EncodeDate(2026, 1, 15);
  AgregarRegistroMuestra(oCabeceraMuestra, ['SERIE_FAC', 'NUMERO_FAC',
    'DOCUMENTO_FORMATO', 'FECHA_FAC', 'INSTANTE_ALTA', 'TIPO_FAC',
    'FASE_FAC', 'ESCONSOLIDADA_FAC', 'ES_TICKET_FACTURA',
    'RAZON_SOCIAL_EMPRESA_FAC', 'NIF_EMPRESA_FAC', 'DIRECCION1_EMPRESA_FAC',
    'CODIGO_POSTAL_EMPRESA_FAC', 'POBLACION_EMPRESA_FAC',
    'TOTAL_LIQUIDO_FAC', 'TOTAL_BASES_FAC', 'TOTAL_IMPUESTOS_FAC',
    'TOTAL_BASEI_IVAN_FAC', 'PORCENTAJE_IVAN_FAC', 'TOTAL_IVAN_FAC',
    'TOTAL_BASEI_IVAR_FAC', 'PORCENTAJE_IVAR_FAC', 'TOTAL_IVAR_FAC',
    'FORMA_PAGO_IMPRESION', 'CODIGO_CLI_FAC', 'RAZON_SOCIAL_CLIENTE_IMP',
    'NIF_CLIENTE_IMP', 'DIRECCION1_CLIENTE_IMP', 'CODIGO_POSTAL_CLIENTE_IMP',
    'POBLACION_CLIENTE_IMP', 'PROVINCIA_CLIENTE_IMP'],
    ['DEMO', '000001', 'DEMO/000001', dFecha,
    dFecha + EncodeTime(10, 30, 0, 0), 'SIMPLIFICADA', 'SIN_VERIFACTU',
    'S', 'S', 'EMPRESA DEMO', 'B00000000', 'Calle de Ejemplo, 12',
    '28001', 'Madrid', 29.70, 25.00, 4.70, 20.00, 21, 4.20,
    5.00, 10, 0.50, 'Tarjeta, efectivo', '1', 'CLIENTE DEMO',
    '00000000T', 'Calle de Muestra, 5', '49001', 'Zamora', 'Zamora']);

  AgregarRegistroMuestra(oLineasMuestra, cCamposLinea,
    ['DEMO', '000001', 1, 'Cuaderno A5', 'Cuaderno A5', 'DEMO-01',
    2, 12.10, 0, 24.20, 24.20, 'N']);
  AgregarRegistroMuestra(oLineasMuestra, cCamposLinea,
    ['DEMO', '000001', 2, 'Libro de ejemplo', 'Libro de ejemplo', 'DEMO-02',
    1, 5.50, 0, 5.50, 5.50, 'N']);

  AgregarRegistroMuestra(oTicketMuestra, ['SERIE_FAC', 'NUMERO_FAC',
    'NOMBRE_ALM_ALM', 'TELEFONO_ALM', 'VENDEDOR_TICKET', 'ENTREGADO_TICKET',
    'CAMBIO_TICKET', 'TEXTO_PIE_TICKET_CAJA_1_EMP',
    'TEXTO_PIE_TICKET_CAJA_2_EMP', 'TEXTO_PIE_TICKET_CAJA_3_EMP'],
    ['DEMO', '000001', 'Tienda de prueba', '900 000 000', 'Alex (DEMO)',
    30.00, 0.30, 'Gracias por su compra', 'Conserve su ticket',
    'Documento de prueba']);

  AgregarRegistroMuestra(oPagosMuestra, cCamposPago,
    [1, 'TAR', 'Tarjeta', 20.00, 0.00, 20.00]);
  AgregarRegistroMuestra(oPagosMuestra, cCamposPago,
    [2, 'EFE', 'Efectivo', 10.00, 0.30, 9.70]);

  oCabeceraMuestra.First;
  oLineasMuestra.First;
  oTicketMuestra.First;
  oPagosMuestra.First;

  ACabecera.DataSet := oCabeceraMuestra;
  ALineas.DataSet := oLineasMuestra;
  oTicket.DataSet := oTicketMuestra;
  oPagos.DataSet := oPagosMuestra;
end;

end.
