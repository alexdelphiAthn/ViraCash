{******************************************************************************}
{                                                                              }
{  Modulo:       UniDataFacturacionAlbaranesCompraRepositorio                 }
{    Tipo:       Adaptador UniDAC                                              }
{ Version:       1.0.0                                                         }
{   Fecha:       02/08/2026                                                    }
{                                                                              }
{  Descripcion:                                                                }
{    Persistencia UniDAC para agrupar albaranes en facturas de compra.        }
{******************************************************************************}
unit UniDataFacturacionAlbaranesCompraRepositorio;

interface

uses
  Uni, inLibFacturacionAlbaranesCompraPersistenciaIntf,
  inLibOpcionesDocumentoIntf;

function CrearRepositorioFacturacionAlbaranesCompraUniDAC(
  AConexion: TUniConnection): IRepositorioFacturacionAlbaranesCompra;

implementation

uses
  System.SysUtils, System.DateUtils, Data.DB, DBAccess, UniDataProveedoresTexto,
  UniDataPedidosCompraAlbaranComun, inLibErroresBBDD,
  UniDataComprasAgricultores, inLibMsgCompras, inLibLibrosIva;

const
  SQL_ALBARANES_PENDIENTES =
    'SELECT NUMERO_ALBC, SERIE_ALBC, FECHA_ALBC, REF_PROVEEDOR_ALBC, ' +
    'RAZON_SOCIAL_PRV_ALBC, TOTAL_LIQUIDO_ALBC, ESTADO_ALBC, ' +
    'CODIGO_ALM_ALBC, FORMA_PAGO_ALBC ' +
    'FROM fza_albaranes_compra WHERE CODIGO_EMP_ALBC = :EMP ' +
    'AND MODALIDAD_ALBC = :MODALIDAD AND ' +
    'CASE WHEN MODALIDAD_ALBC = ''REAGP'' THEN CODIGO_CLI_ALBC ' +
    'ELSE CODIGO_PRV_ALBC END = :PRV AND COALESCE(ESTADO_ALBC, '''') ' +
    'NOT IN (''FACTURADO'', ''CANCELADO'') ' +
    'ORDER BY FECHA_ALBC DESC, SERIE_ALBC, NUMERO_ALBC DESC';
  SQL_EMPRESAS =
    'SELECT * FROM fza_empresas ORDER BY RAZON_SOCIAL_EMP';
  SQL_PROVEEDORES =
    'SELECT * FROM fza_proveedores ORDER BY ' +
    SQL_NOMBRE_MOSTRADO_PRV + ', CODIGO_PRV_PRV';
  SQL_NOMBRE_PROVEEDOR =
    'SELECT ' + SQL_COLUMNA_NOMBRE_MOSTRADO_PRV +
    ' FROM fza_proveedores WHERE CODIGO_PRV_PRV = :PRV';
  SQL_FORMA_PAGO_PROVEEDOR =
    'SELECT CODIGO_FP_PRV FROM fza_proveedores ' +
    ' WHERE CODIGO_PRV_PRV = :PRV';
  SQL_FACTURAS_ABIERTAS =
    'SELECT SERIE_FACC, NUMERO_FACC, FECHA_FACC ' +
    'FROM fza_facturas_compra WHERE CODIGO_EMP_FACC = :EMP ' +
    'AND MODALIDAD_FACC = :MODALIDAD AND ' +
    'CASE WHEN MODALIDAD_FACC = ''REAGP'' THEN CODIGO_CLI_FACC ' +
    'ELSE CODIGO_PRV_FACC END = :PRV AND COALESCE(ESTADO_FACC, '''') ' +
    'IN (''ABIERTA'', ''CERRADA'') ' +
    'ORDER BY FECHA_FACC DESC, NUMERO_FACC DESC';

type
  TConsultaFacturacionAlbaranesCompraUniDAC = class(
    TInterfacedObject,
    IConsultaFacturacionAlbaranesCompra)
  private
    FConsulta: TUniQuery;
  public
    constructor Create(AConsulta: TUniQuery);
    destructor Destroy; override;
    function DataSet: TDataSet;
  end;

  TRepositorioFacturacionAlbaranesCompraUniDAC = class(
    TInterfacedObject,
    IRepositorioFacturacionAlbaranesCompra)
  private
    FConexion: TUniConnection;
    FProcedimiento: TUniStoredProc;
    FProcedimientoOpciones: TUniStoredProc;
    procedure DefinirParametrosProcedimiento;
    procedure DefinirParametrosProcedimientoOpciones;
    function NuevaConsulta: TUniQuery;
    function ValidarOrigenFacturacion(
      const ASerieAlbaran, ANumeroAlbaran, ASerieFactura,
      ANumeroFactura: string): string;
    function EjecutarFacturacion(AProcedimiento: TUniStoredProc;
      const ASerieAlbaran, ANumeroAlbaran, ASerieFactura, ANumeroFactura,
      AAlmacen: string): TResultadoFacturacionAlbaranCompra;
    procedure ValidarCanalAgrarioDestino(
      const ADestino: TResultadoFacturacionAlbaranCompra;
      const ACanal: string);
    function LeerResultadoFacturacion(AProcedimiento: TUniStoredProc;
      const ASerieAlbaran, ANumeroAlbaran: string):
      TResultadoFacturacionAlbaranCompra;
    function AbrirConsulta(
      const ASql: string): IConsultaFacturacionAlbaranesCompra;
  public
    constructor Create(AConexion: TUniConnection);
    destructor Destroy; override;
    function ConsultarAlbaranesPendientes(
      const AEmpresa, AProveedor: string; AReagp: Boolean
    ): IConsultaFacturacionAlbaranesCompra;
    function ConsultarEmpresas: IConsultaFacturacionAlbaranesCompra;
    function ConsultarProveedores(AReagp: Boolean): IConsultaFacturacionAlbaranesCompra;
    function BuscarNombreProveedor(const AProveedor: string;
      AReagp: Boolean): string;
    function ListarFacturasAbiertas(
      const AEmpresa, AProveedor: string; AReagp: Boolean): TFacturasCompraAbiertas;
    function FacturarAlbaran(
      const ASerieAlbaran, ANumeroAlbaran, ASerieFactura,
      ANumeroFactura, AUsuario: string
    ): TResultadoFacturacionAlbaranCompra;
    function FacturarAlbaranConOpciones(
      const ASerieAlbaran, ANumeroAlbaran, ASerieFactura,
      ANumeroFactura: string; const AOpciones: TOpcionesDocumento;
      const AUsuario: string
    ): TResultadoFacturacionAlbaranCompra;
    function BuscarFormaPagoProveedor(const AProveedor: string;
      AReagp: Boolean): string;
  end;

constructor TConsultaFacturacionAlbaranesCompraUniDAC.Create(
  AConsulta: TUniQuery);
begin
  inherited Create;
  FConsulta := AConsulta;
end;

destructor TConsultaFacturacionAlbaranesCompraUniDAC.Destroy;
begin
  FreeAndNil(FConsulta);
  inherited;
end;

function TConsultaFacturacionAlbaranesCompraUniDAC.DataSet: TDataSet;
begin
  Result := FConsulta;
end;

constructor TRepositorioFacturacionAlbaranesCompraUniDAC.Create(
  AConexion: TUniConnection);
begin
  inherited Create;
  if AConexion = nil then
    raise EArgumentNilException.Create('AConexion');
  FConexion := AConexion;
  FProcedimiento := TUniStoredProc.Create(nil);
  FProcedimiento.Connection := FConexion;
  FProcedimiento.StoredProcName := 'PRC_FACC_FACTURAR_ALBARAN';
  DefinirParametrosProcedimiento;
  FProcedimientoOpciones := TUniStoredProc.Create(nil);
  FProcedimientoOpciones.Connection := FConexion;
  FProcedimientoOpciones.StoredProcName :=
    'PRC_FACC_FACTURAR_ALBARAN_OPCIONES';
  DefinirParametrosProcedimientoOpciones;
end;

destructor TRepositorioFacturacionAlbaranesCompraUniDAC.Destroy;
begin
  FreeAndNil(FProcedimientoOpciones);
  FreeAndNil(FProcedimiento);
  inherited;
end;

procedure TRepositorioFacturacionAlbaranesCompraUniDAC.
  DefinirParametrosProcedimiento;
begin
  FProcedimiento.Params.Clear;
  FProcedimiento.Params.CreateParam(
    ftString, 'p_SERIE_ALB', ptInput);
  FProcedimiento.Params.CreateParam(
    ftString, 'p_NUMERO_ALB', ptInput);
  FProcedimiento.Params.CreateParam(
    ftString, 'p_SERIE_FAC', ptInput);
  FProcedimiento.Params.CreateParam(
    ftString, 'p_NUMERO_FAC', ptInput);
  FProcedimiento.Params.CreateParam(
    ftString, 'p_USUARIO', ptInput);
  FProcedimiento.Params.CreateParam(
    ftString, 'p_SERIE_FAC_OUT', ptOutput);
  FProcedimiento.Params.CreateParam(
    ftString, 'p_NUMERO_FAC_OUT', ptOutput);
  FProcedimiento.Params.CreateParam(
    ftInteger, 'p_RESULTADO', ptOutput);
end;

procedure TRepositorioFacturacionAlbaranesCompraUniDAC.
  DefinirParametrosProcedimientoOpciones;
var
  oParams: TParams;
begin
  oParams := FProcedimientoOpciones.Params;
  oParams.Clear;
  oParams.CreateParam(ftString, 'p_SERIE_ALB', ptInput);
  oParams.CreateParam(ftString, 'p_NUMERO_ALB', ptInput);
  oParams.CreateParam(ftString, 'p_SERIE_FAC', ptInput);
  oParams.CreateParam(ftString, 'p_NUMERO_FAC', ptInput);
  oParams.CreateParam(ftString, 'p_SERIE_NUEVA', ptInput);
  oParams.CreateParam(ftString, 'p_NUMERO_MANUAL', ptInput);
  oParams.CreateParam(ftDate, 'p_FECHA', ptInput);
  oParams.CreateParam(ftString, 'p_FORMA_PAGO', ptInput);
  oParams.CreateParam(ftString, 'p_ALMACEN', ptInput);
  oParams.CreateParam(ftString, 'p_USUARIO', ptInput);
  oParams.CreateParam(ftString, 'p_SERIE_FAC_OUT', ptOutput);
  oParams.CreateParam(ftString, 'p_NUMERO_FAC_OUT', ptOutput);
  oParams.CreateParam(ftInteger, 'p_RESULTADO', ptOutput);
end;

function TRepositorioFacturacionAlbaranesCompraUniDAC.NuevaConsulta:
  TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  Result.Connection := FConexion;
end;

function TRepositorioFacturacionAlbaranesCompraUniDAC.AbrirConsulta(
  const ASql: string): IConsultaFacturacionAlbaranesCompra;
var
  Consulta: TUniQuery;
begin
  Consulta := NuevaConsulta;
  try
    Consulta.SQL.Text := ASql;
    Consulta.Open;
    Result := TConsultaFacturacionAlbaranesCompraUniDAC.Create(Consulta);
  except
    FreeAndNil(Consulta);
    raise;
  end;
end;

function TRepositorioFacturacionAlbaranesCompraUniDAC.
  ConsultarAlbaranesPendientes(
  const AEmpresa, AProveedor: string; AReagp: Boolean
): IConsultaFacturacionAlbaranesCompra;
var
  Consulta: TUniQuery;
begin
  Consulta := NuevaConsulta;
  try
    Consulta.SQL.Text := SQL_ALBARANES_PENDIENTES;
    Consulta.ParamByName('EMP').AsString := AEmpresa;
    Consulta.ParamByName('PRV').AsString := AProveedor;
    if AReagp then
      Consulta.ParamByName('MODALIDAD').AsString := 'REAGP'
    else
      Consulta.ParamByName('MODALIDAD').AsString := 'ORDINARIA';
    Consulta.Open;
    Result := TConsultaFacturacionAlbaranesCompraUniDAC.Create(Consulta);
  except
    FreeAndNil(Consulta);
    raise;
  end;
end;

function TRepositorioFacturacionAlbaranesCompraUniDAC.ConsultarEmpresas:
  IConsultaFacturacionAlbaranesCompra;
begin
  Result := AbrirConsulta(SQL_EMPRESAS);
end;

function TRepositorioFacturacionAlbaranesCompraUniDAC.ConsultarProveedores(
  AReagp: Boolean): IConsultaFacturacionAlbaranesCompra;
begin
  if AReagp then
    Result := AbrirConsulta(SQL_CLIENTES_AGRICULTORES)
  else
    Result := AbrirConsulta(SQL_PROVEEDORES);
end;

function TRepositorioFacturacionAlbaranesCompraUniDAC.BuscarNombreProveedor(
  const AProveedor: string; AReagp: Boolean): string;
var
  Consulta: TUniQuery;
begin
  Result := '';
  Consulta := NuevaConsulta;
  try
    if AReagp then
      Consulta.SQL.Text := 'SELECT C.RAZON_SOCIAL_CLI ' +
        'FROM fza_clientes C WHERE C.CODIGO_CLI_CLI = :PRV AND ' +
        SQL_FILTRO_CLIENTES_AGRICULTORES
    else
      Consulta.SQL.Text := SQL_NOMBRE_PROVEEDOR;
    Consulta.ParamByName('PRV').AsString := AProveedor;
    Consulta.Open;
    if not Consulta.Eof then
      Result := Consulta.Fields[0].AsString;
  finally
    FreeAndNil(Consulta);
  end;
end;

function TRepositorioFacturacionAlbaranesCompraUniDAC.ListarFacturasAbiertas(
  const AEmpresa, AProveedor: string; AReagp: Boolean): TFacturasCompraAbiertas;
var
  Consulta: TUniQuery;
  Posicion: Integer;
begin
  SetLength(Result, 0);
  Consulta := NuevaConsulta;
  try
    Consulta.SQL.Text := SQL_FACTURAS_ABIERTAS;
    Consulta.ParamByName('EMP').AsString := AEmpresa;
    Consulta.ParamByName('PRV').AsString := AProveedor;
    if AReagp then
      Consulta.ParamByName('MODALIDAD').AsString := 'REAGP'
    else
      Consulta.ParamByName('MODALIDAD').AsString := 'ORDINARIA';
    Consulta.Open;
    while not Consulta.Eof do
    begin
      Posicion := Length(Result);
      SetLength(Result, Posicion + 1);
      Result[Posicion].Serie :=
        Consulta.FieldByName('SERIE_FACC').AsString;
      Result[Posicion].Numero :=
        Consulta.FieldByName('NUMERO_FACC').AsString;
      Result[Posicion].Fecha :=
        Consulta.FieldByName('FECHA_FACC').AsDateTime;
      Consulta.Next;
    end;
  finally
    FreeAndNil(Consulta);
  end;
end;

function TRepositorioFacturacionAlbaranesCompraUniDAC.
  LeerResultadoFacturacion(AProcedimiento: TUniStoredProc;
  const ASerieAlbaran, ANumeroAlbaran: string):
  TResultadoFacturacionAlbaranCompra;
var
  Consulta: TUniQuery;
begin
  Result := Default(TResultadoFacturacionAlbaranCompra);
  Result.Procesado := AProcedimiento.ParamByName('p_RESULTADO').AsInteger = 1;
  if Result.Procesado then
  begin
    Result.SerieFactura :=
      AProcedimiento.ParamByName('p_SERIE_FAC_OUT').AsString;
    Result.NumeroFactura :=
      AProcedimiento.ParamByName('p_NUMERO_FAC_OUT').AsString;
  end
  else
  begin
    // El procedimiento puede omitir el albarán si otro puesto acaba de
    // facturarlo. Leer el vínculo persistido, sin cambiar el destino del lote.
    Consulta := NuevaConsulta;
    try
      Consulta.SQL.Text :=
        'SELECT F.SERIE_FACC, F.NUMERO_FACC, F.ESTADO_FACC ' +
        'FROM fza_albaranes_compra A JOIN fza_facturas_compra F ' +
        'ON F.SERIE_FACC = A.SERIE_FAC_ALBC ' +
        'AND F.NUMERO_FACC = A.NUMERO_FAC_ALBC ' +
        'AND F.CODIGO_EMP_FACC = A.CODIGO_EMP_ALBC ' +
        'WHERE A.SERIE_ALBC = :SERIE AND A.NUMERO_ALBC = :NUMERO';
      Consulta.ParamByName('SERIE').AsString := ASerieAlbaran;
      Consulta.ParamByName('NUMERO').AsString := ANumeroAlbaran;
      Consulta.Open;
      if not Consulta.IsEmpty then
      begin
        Result.SerieFactura := Trim(Consulta.Fields[0].AsString);
        Result.NumeroFactura := Trim(Consulta.Fields[1].AsString);
        Result.EsBorrador := SameText(Consulta.Fields[2].AsString, 'ABIERTA');
      end;
    finally
      Consulta.Free;
    end;
  end;
end;

function TRepositorioFacturacionAlbaranesCompraUniDAC.FacturarAlbaran(
  const ASerieAlbaran, ANumeroAlbaran, ASerieFactura,
  ANumeroFactura, AUsuario: string
): TResultadoFacturacionAlbaranCompra;
begin
  FProcedimiento.ParamByName('p_SERIE_ALB').AsString := ASerieAlbaran;
  FProcedimiento.ParamByName('p_NUMERO_ALB').AsString := ANumeroAlbaran;
  FProcedimiento.ParamByName('p_SERIE_FAC').AsString := ASerieFactura;
  FProcedimiento.ParamByName('p_NUMERO_FAC').AsString := ANumeroFactura;
  FProcedimiento.ParamByName('p_USUARIO').AsString := AUsuario;
  Result := EjecutarFacturacion(FProcedimiento, ASerieAlbaran,
    ANumeroAlbaran, ASerieFactura, ANumeroFactura, '');
end;

function TRepositorioFacturacionAlbaranesCompraUniDAC.
  ValidarOrigenFacturacion(const ASerieAlbaran, ANumeroAlbaran, ASerieFactura,
  ANumeroFactura: string): string;
var
  Consulta: TUniQuery;
  Fecha: TDateTime;
  Canal: string;
  Reagp, CanalAgrario: Boolean;
begin
  Result := '';
  Consulta := NuevaConsulta;
  try
    Consulta.SQL.Text := 'SELECT FECHA_ALBC, MODALIDAD_ALBC, CODIGO_IVA_ALBC ' +
      'FROM fza_albaranes_compra WHERE SERIE_ALBC = :SERIE ' +
      'AND NUMERO_ALBC = :NUMERO AND COALESCE(ESTADO_ALBC, '''') ' +
      'NOT IN (''FACTURADO'', ''CANCELADO'') FOR UPDATE';
    Consulta.ParamByName('SERIE').AsString := ASerieAlbaran;
    Consulta.ParamByName('NUMERO').AsString := ANumeroAlbaran;
    Consulta.Open;
    if not Consulta.IsEmpty then
    begin
      Fecha := Consulta.FieldByName('FECHA_ALBC').AsDateTime;
      Canal := Consulta.FieldByName('CODIGO_IVA_ALBC').AsString;
      Reagp := SameText(Consulta.FieldByName('MODALIDAD_ALBC').AsString, 'REAGP');
      Consulta.Close;
      Consulta.SQL.Text := 'SELECT 1 FROM fza_ivas I ' +
        'JOIN vi_ivas_grupos G ON G.IVA_IVAGRP = I.IVA_IVAGRP ' +
        'WHERE I.CODIGO_IVA = :CANAL AND G.ESIVAAGRICOLA_IVA_IVAGRP = ''S''';
      Consulta.ParamByName('CANAL').AsString := Canal;
      Consulta.Open;
      CanalAgrario := not Consulta.IsEmpty;
      if Reagp and not CanalAgrario then
        raise EValidacionBBDD.Create(SAlbaranReagpSinCanalAgrario);
      if not Reagp and CanalAgrario then
        raise EValidacionBBDD.Create(SAlbaranOrdinarioCanalAgrario);
      if Reagp then
        Result := Canal;
      if ANumeroFactura <> '' then
      begin
        Consulta.Close;
        // Mismo orden de bloqueo que al incorporar la entrega.
        Consulta.SQL.Text := 'SELECT NUMERO_FACC FROM fza_facturas_compra ' +
          'WHERE SERIE_FACC = :SERIE AND NUMERO_FACC = :NUMERO FOR UPDATE';
        Consulta.ParamByName('SERIE').AsString := ASerieFactura;
        Consulta.ParamByName('NUMERO').AsString := ANumeroFactura;
        Consulta.Open;
        Consulta.Close;
        Consulta.SQL.Text := 'SELECT 1 FROM fza_albaranes_compra ' +
          'WHERE SERIE_FAC_ALBC = :SERIE AND NUMERO_FAC_ALBC = :NUMERO ' +
          'AND NOT (YEAR(FECHA_ALBC) * 4 + QUARTER(FECHA_ALBC) ' +
          '<=> :PERIODO) LIMIT 1 FOR UPDATE';
        Consulta.ParamByName('SERIE').AsString := ASerieFactura;
        Consulta.ParamByName('NUMERO').AsString := ANumeroFactura;
        Consulta.ParamByName('PERIODO').DataType := ftInteger;
        if Fecha <> 0 then
          Consulta.ParamByName('PERIODO').AsInteger := YearOf(Fecha) * 4 +
            PeriodoDeFechaLibrosIva(Fecha, True)
        else
          Consulta.ParamByName('PERIODO').Clear;
        Consulta.Open;
        if not Consulta.IsEmpty then
          raise EValidacionBBDD.Create(SAlbaranCompraOtroPeriodoQueBorrador);
      end;
    end;
  finally
    Consulta.Free;
  end;
end;

procedure TRepositorioFacturacionAlbaranesCompraUniDAC.
  ValidarCanalAgrarioDestino(
  const ADestino: TResultadoFacturacionAlbaranCompra; const ACanal: string);
var
  Consulta: TUniQuery;
begin
  Consulta := NuevaConsulta;
  try
    Consulta.SQL.Text := 'SELECT 1 FROM fza_facturas_compra ' +
      'WHERE SERIE_FACC = :SERIE AND NUMERO_FACC = :NUMERO ' +
      'AND MODALIDAD_FACC = ''REAGP'' AND CODIGO_IVA_FACC = :CANAL';
    Consulta.ParamByName('SERIE').AsString := ADestino.SerieFactura;
    Consulta.ParamByName('NUMERO').AsString := ADestino.NumeroFactura;
    Consulta.ParamByName('CANAL').AsString := ACanal;
    Consulta.Open;
    if Consulta.IsEmpty then
      raise EValidacionBBDD.Create(SBorradorReagpSinCanalAgrario);
  finally
    Consulta.Free;
  end;
end;

function TRepositorioFacturacionAlbaranesCompraUniDAC.EjecutarFacturacion(
  AProcedimiento: TUniStoredProc; const ASerieAlbaran, ANumeroAlbaran,
  ASerieFactura, ANumeroFactura, AAlmacen: string):
  TResultadoFacturacionAlbaranCompra;
var
  Mensaje, CanalAgrario: string;
  TransaccionPropia: Boolean;
begin
  TransaccionPropia := not FConexion.InTransaction;
  if TransaccionPropia then
    FConexion.StartTransaction;
  try
    CanalAgrario := ValidarOrigenFacturacion(ASerieAlbaran,
      ANumeroAlbaran, ASerieFactura, ANumeroFactura);
    if not ValidarAlmacenesRecepcion(FConexion, ASerieAlbaran,
      ANumeroAlbaran, AAlmacen, drcAlbaran, Mensaje) then
      raise EValidacionBBDD.Create(Mensaje);
    AProcedimiento.ExecProc;
    Result := LeerResultadoFacturacion(AProcedimiento, ASerieAlbaran,
      ANumeroAlbaran);
    if Result.Procesado and (CanalAgrario <> '') then
      ValidarCanalAgrarioDestino(Result, CanalAgrario);
    if TransaccionPropia then
      FConexion.Commit;
  except
    if TransaccionPropia and FConexion.InTransaction then
      FConexion.Rollback;
    raise;
  end;
end;

function TRepositorioFacturacionAlbaranesCompraUniDAC.
  FacturarAlbaranConOpciones(
  const ASerieAlbaran, ANumeroAlbaran, ASerieFactura,
  ANumeroFactura: string; const AOpciones: TOpcionesDocumento;
  const AUsuario: string
): TResultadoFacturacionAlbaranCompra;
var
  oProc: TUniStoredProc;
begin
  oProc := FProcedimientoOpciones;
  oProc.ParamByName('p_SERIE_ALB').AsString := ASerieAlbaran;
  oProc.ParamByName('p_NUMERO_ALB').AsString := ANumeroAlbaran;
  oProc.ParamByName('p_SERIE_FAC').AsString := ASerieFactura;
  oProc.ParamByName('p_NUMERO_FAC').AsString := ANumeroFactura;
  oProc.ParamByName('p_SERIE_NUEVA').AsString := AOpciones.Serie;
  oProc.ParamByName('p_NUMERO_MANUAL').AsString := AOpciones.Numero;
  oProc.ParamByName('p_FECHA').AsDate := AOpciones.Fecha;
  oProc.ParamByName('p_FORMA_PAGO').AsString := AOpciones.FormaPago;
  oProc.ParamByName('p_ALMACEN').AsString := AOpciones.Almacen;
  oProc.ParamByName('p_USUARIO').AsString := AUsuario;
  Result := EjecutarFacturacion(oProc, ASerieAlbaran, ANumeroAlbaran,
    ASerieFactura, ANumeroFactura, AOpciones.Almacen);
end;

function TRepositorioFacturacionAlbaranesCompraUniDAC.
  BuscarFormaPagoProveedor(const AProveedor: string; AReagp: Boolean): string;
var
  Consulta: TUniQuery;
begin
  Result := '';
  Consulta := NuevaConsulta;
  try
    if AReagp then
      Consulta.SQL.Text := 'SELECT CODIGO_FP_CLI AS CODIGO_FP_PRV ' +
        'FROM fza_clientes WHERE CODIGO_CLI_CLI = :PRV'
    else
      Consulta.SQL.Text := SQL_FORMA_PAGO_PROVEEDOR;
    Consulta.ParamByName('PRV').AsString := AProveedor;
    Consulta.Open;
    if not Consulta.Eof then
      Result := Consulta.FieldByName('CODIGO_FP_PRV').AsString;
  finally
    FreeAndNil(Consulta);
  end;
end;

function CrearRepositorioFacturacionAlbaranesCompraUniDAC(
  AConexion: TUniConnection): IRepositorioFacturacionAlbaranesCompra;
begin
  Result := TRepositorioFacturacionAlbaranesCompraUniDAC.Create(AConexion);
end;

end.
