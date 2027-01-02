unit UniDataGenerarTicketRepositorio;

interface

uses
  Uni,
  inLibCajaDatosFactura,
  inLibGenerarTicketIntf, inLibVerifactuTipos;

const
  // La última consolidación es la misma que lee ObtenerUrlQRFactura.
  // El enlace por ID preserva una sola fila por operación de caja.
  SQL_CAMPOS_QR_TICKET =
    'f.FASE_FAC, qr.ESTADO_FACCON, qr.VERIFACTU_URL_FACCON, ';
  SQL_JOIN_QR_TICKET =
    'LEFT JOIN fza_facturas_consolidaciones qr ON qr.ID_FACCON = (' +
    'SELECT t.ID_FACCON FROM fza_facturas_consolidaciones t ' +
    'WHERE t.SERIE_FAC_FACCON = f.SERIE_FAC ' +
    'AND t.NUMERO_FAC_FACCON = f.NUMERO_FAC ' +
    'ORDER BY t.ID_FACCON DESC LIMIT 1) ';
  // f es la cabecera de factura. El cliente actual completa los campos
  // ausentes en tickets antiguos que solo guardaron el codigo.
  SQL_JOIN_CLIENTE_IMPRESION =
    'LEFT JOIN fza_clientes C ON C.CODIGO_CLI_CLI = f.CODIGO_CLI_FAC ' +
    'AND f.CODIGO_CLI_FAC <> ''0'' ';
  SQL_CAMPOS_CLIENTE_IMPRESION =
    'COALESCE(NULLIF(TRIM(f.RAZON_SOCIAL_CLIENTE_FAC), ''''), ' +
    'NULLIF(TRIM(C.RAZON_SOCIAL_CLI), ''''), C.NOMBRE_PERSONA_CLIENTE_CLI) ' +
    'AS RAZON_SOCIAL_CLIENTE_IMP, ' +
    'COALESCE(NULLIF(TRIM(f.DIRECCION1_CLIENTE_FAC), ''''), ' +
    'C.DIRECCION1_CLI) AS DIRECCION1_CLIENTE_IMP, ' +
    'COALESCE(NULLIF(TRIM(f.DIRECCION2_CLIENTE_FAC), ''''), ' +
    'C.DIRECCION2_CLI) AS DIRECCION2_CLIENTE_IMP, ' +
    'COALESCE(NULLIF(TRIM(f.CODIGO_POSTAL_CLIENTE_FAC), ''''), ' +
    'C.CODIGO_POSTAL_CLI) AS CODIGO_POSTAL_CLIENTE_IMP, ' +
    'COALESCE(NULLIF(TRIM(f.POBLACION_CLIENTE_FAC), ''''), ' +
    'C.POBLACION_CLI) AS POBLACION_CLIENTE_IMP, ' +
    'COALESCE(NULLIF(TRIM(f.PROVINCIA_CLIENTE_FAC), ''''), ' +
    'C.PROVINCIA_CLI) AS PROVINCIA_CLIENTE_IMP, ' +
    'COALESCE(NULLIF(TRIM(f.NIF_CLIENTE_FAC), ''''), ' +
    'C.NIF_CLI) AS NIF_CLIENTE_IMP ';

function CrearLecturasImpresionTicket(
  AConexion: TUniConnection): ILecturasImpresionTicket;

function LeerOrigenQrTicket(AConsulta: TUniQuery;
  const ASerie, ANumero: string): TOrigenQrFactura;

// FZ-ISSUE-200: factura que rectifica o sustituye ASerie/ANumero
// (fza_facturas_relaciones) y motivo anotado en su operacion de caja.
// Compartida por la impresion inmediata y la reimpresion.
function LeerReferenciaRectificacionTicket(
  AConexion: TUniConnection;
  const ASerie, ANumero: string): TReferenciaRectificacionTicket;

implementation

uses
  System.SysUtils, Data.DB, DBAccess,
  inLibGenerarTicketCajaPersistenciaIntf,
  UniDataGenerarTicketCajaRepositorio, UniDataVerifactuColaRepositorio,
  inLibVerifactu;

const
  CAMPOS_PIE_TICKET_CAJA: array[0..3] of string = (
    'TEXTO_PIE_TICKET_CAJA_1_EMP',
    'TEXTO_PIE_TICKET_CAJA_2_EMP',
    'TEXTO_PIE_TICKET_CAJA_3_EMP',
    'TEXTO_PIE_TICKET_CAJA_4_EMP');

type
  TLecturasImpresionTicket = class(
    TInterfacedObject,
    ILecturasImpresionTicket)
  private
    FConexion: TUniConnection;
    FGenerarTicketCaja: IGenerarTicketCajaPersistencia;
    function NuevaConsulta: TUniQuery;
    function CamposPieDisponibles: Boolean;
  public
    constructor Create(AConexion: TUniConnection);
    function ListarPieCaja(
      const ACodigoEmpresa: string): TArray<string>;
    function ObtenerDiminutivoVendedor(
      const ACodigoEmpleado: string): string;
    function ObtenerCodigoBarras(
      const ASerie, ANumero: string): string;
    function ObtenerClienteImpresion(
      const ASerie, ANumero: string): TDatosClienteImpresion;
    function ObtenerReferenciaRectificacion(
      const ASerie, ANumero: string): TReferenciaRectificacionTicket;
    function ObtenerOperacion(
      const AClave: TClaveOperacionTicketCaja):
      TDatosOperacionTicketCaja;
  end;

function CrearLecturasImpresionTicket(
  AConexion: TUniConnection): ILecturasImpresionTicket;
begin
  Result := TLecturasImpresionTicket.Create(AConexion);
end;

function LeerOrigenQrTicket(AConsulta: TUniQuery;
  const ASerie, ANumero: string): TOrigenQrFactura;
begin
  Result.Fase := UpperCase(Trim(AConsulta.FieldByName('FASE_FAC').AsString));
  Result.Estado := UpperCase(Trim(
    AConsulta.FieldByName('ESTADO_FACCON').AsString));
  Result.Url := Trim(AConsulta.FieldByName('VERIFACTU_URL_FACCON').AsString);
  Result.SistemaAlta := '';
  // SII usa las mismas fases antes de recibir respuesta.
  if (Result.Estado = '') and (Result.Url = '') and
     ((Result.Fase = cFaseFacturaVerifactuPendiente) or
      (Result.Fase = cFaseFacturaVerifactuError) or
      (Result.Fase = cFaseFacturaVerifactuOk)) and
     ColaVerifactuTieneSistema(AConsulta.Connection) then
    Result.SistemaAlta := SistemaColaAltaFactura(AConsulta.Connection,
      ASerie, ANumero, '');
end;

function TLecturasImpresionTicket.ObtenerClienteImpresion(
  const ASerie, ANumero: string): TDatosClienteImpresion;
var
  Consulta: TUniQuery;
begin
  Consulta := NuevaConsulta;
  try
    Consulta.SQL.Text := 'SELECT f.CODIGO_CLI_FAC, ' +
      SQL_CAMPOS_CLIENTE_IMPRESION + 'FROM fza_facturas f ' +
      SQL_JOIN_CLIENTE_IMPRESION +
      'WHERE f.SERIE_FAC = :SERIE AND f.NUMERO_FAC = :NUMERO';
    Consulta.ParamByName('SERIE').AsString := ASerie;
    Consulta.ParamByName('NUMERO').AsString := ANumero;
    Consulta.Open;
    Result := LeerClienteImpresion(Consulta, '_IMP');
  finally
    Consulta.Free;
  end;
end;

function LeerReferenciaRectificacionTicket(
  AConexion: TUniConnection;
  const ASerie, ANumero: string): TReferenciaRectificacionTicket;
var
  Consulta: TUniQuery;
  Otra: TReferenciaAdicionalTicket;
begin
  Result := Default(TReferenciaRectificacionTicket);
  if (Trim(ASerie) <> '') and (Trim(ANumero) <> '') and
     (AConexion <> nil) and AConexion.Connected then
  begin
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := AConexion;
      Consulta.SQL.Text :=
        'SELECT R.TIPO_RELACION_FACREL, ' +
        '       R.SERIE_FAC_ORIGEN_FACREL, ' +
        '       R.NUMERO_FAC_ORIGEN_FACREL, ' +
        '       F.FECHA_FAC, ' +
        '       (SELECT O.MOTIVO_DEVOLUCION_OPCAJA ' +
        '          FROM fza_caja_operaciones O ' +
        '         WHERE O.SERIE_FAC_OPCAJA = R.SERIE_FAC_FACREL ' +
        '           AND O.NUMERO_FAC_OPCAJA = R.NUMERO_FAC_FACREL ' +
        '           AND IFNULL(O.MOTIVO_DEVOLUCION_OPCAJA, '''') ' +
        '               <> '''' ' +
        '         ORDER BY O.ID_OPCAJA ' +
        '         LIMIT 1) AS MOTIVO_DEVOLUCION ' +
        '  FROM fza_facturas_relaciones R ' +
        '  LEFT JOIN fza_facturas F ' +
        '    ON F.SERIE_FAC = R.SERIE_FAC_ORIGEN_FACREL ' +
        '   AND F.NUMERO_FAC = R.NUMERO_FAC_ORIGEN_FACREL ' +
        ' WHERE R.SERIE_FAC_FACREL = :SERIE ' +
        '   AND R.NUMERO_FAC_FACREL = :NUMERO ' +
        '   AND R.TIPO_RELACION_FACREL IN (''RECTIFICA'', ''SUSTITUYE'') ' +
        ' ORDER BY R.ID_FACREL';
      Consulta.ParamByName('SERIE').AsString := ASerie;
      Consulta.ParamByName('NUMERO').AsString := ANumero;
      Consulta.Open;
      if not Consulta.IsEmpty then
      begin
        Result.Encontrada := True;
        Result.TipoRelacion :=
          Consulta.FieldByName('TIPO_RELACION_FACREL').AsString;
        Result.Serie :=
          Consulta.FieldByName('SERIE_FAC_ORIGEN_FACREL').AsString;
        Result.Numero :=
          Consulta.FieldByName('NUMERO_FAC_ORIGEN_FACREL').AsString;
        if not Consulta.FieldByName('FECHA_FAC').IsNull then
          Result.Fecha := Consulta.FieldByName('FECHA_FAC').AsDateTime;
        Result.Motivo :=
          Consulta.FieldByName('MOTIVO_DEVOLUCION').AsString;
        Consulta.Next;
        while not Consulta.Eof and (Result.TipoRelacion = 'RECTIFICA') do
        begin
          if Consulta.FieldByName('TIPO_RELACION_FACREL').AsString =
             'RECTIFICA' then
          begin
            Otra.Serie := Consulta.FieldByName(
              'SERIE_FAC_ORIGEN_FACREL').AsString;
            Otra.Numero := Consulta.FieldByName(
              'NUMERO_FAC_ORIGEN_FACREL').AsString;
            Otra.Fecha := Consulta.FieldByName('FECHA_FAC').AsDateTime;
            Result.Adicionales := Result.Adicionales + [Otra];
          end;
          Consulta.Next;
        end;
      end;
    finally
      FreeAndNil(Consulta);
    end;
  end;
end;

function TLecturasImpresionTicket.ObtenerReferenciaRectificacion(
  const ASerie, ANumero: string): TReferenciaRectificacionTicket;
begin
  Result := LeerReferenciaRectificacionTicket(FConexion, ASerie, ANumero);
end;

constructor TLecturasImpresionTicket.Create(AConexion: TUniConnection);
begin
  inherited Create;
  FConexion := AConexion;
  FGenerarTicketCaja := CrearGenerarTicketCajaRepositorio(AConexion);
end;

function TLecturasImpresionTicket.ObtenerOperacion(
  const AClave: TClaveOperacionTicketCaja):
  TDatosOperacionTicketCaja;
begin
  Result := FGenerarTicketCaja.ObtenerOperacion(AClave);
end;

function TLecturasImpresionTicket.NuevaConsulta: TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  Result.Connection := FConexion;
end;

function TLecturasImpresionTicket.CamposPieDisponibles: Boolean;
var
  Consulta: TUniQuery;
begin
  Result := False;
  if (FConexion <> nil) and FConexion.Connected then
  begin
    Consulta := NuevaConsulta;
    try
      Consulta.SQL.Text :=
        'SELECT COUNT(*) AS N ' +
        '  FROM INFORMATION_SCHEMA.COLUMNS ' +
        ' WHERE TABLE_SCHEMA = DATABASE() ' +
        '   AND TABLE_NAME = ''fza_empresas'' ' +
        '   AND COLUMN_NAME IN (''TEXTO_PIE_TICKET_CAJA_1_EMP'', ' +
        '                       ''TEXTO_PIE_TICKET_CAJA_2_EMP'', ' +
        '                       ''TEXTO_PIE_TICKET_CAJA_3_EMP'', ' +
        '                       ''TEXTO_PIE_TICKET_CAJA_4_EMP'')';
      Consulta.Open;
      Result := Consulta.FieldByName('N').AsInteger = 4;
    finally
      FreeAndNil(Consulta);
    end;
  end;
end;

function TLecturasImpresionTicket.ListarPieCaja(
  const ACodigoEmpresa: string): TArray<string>;
var
  Consulta: TUniQuery;
  Lineas: TArray<string>;
  Indice: Integer;
begin
  Result := nil;
  if (Trim(ACodigoEmpresa) <> '') and CamposPieDisponibles then
  begin
    Consulta := NuevaConsulta;
    try
      Consulta.SQL.Text :=
        'SELECT TEXTO_PIE_TICKET_CAJA_1_EMP, ' +
        '       TEXTO_PIE_TICKET_CAJA_2_EMP, ' +
        '       TEXTO_PIE_TICKET_CAJA_3_EMP, ' +
        '       TEXTO_PIE_TICKET_CAJA_4_EMP ' +
        '  FROM fza_empresas ' +
        ' WHERE CODIGO_EMP_EMP = :EMP';
      Consulta.ParamByName('EMP').AsString := ACodigoEmpresa;
      Consulta.Open;
      if not Consulta.IsEmpty then
      begin
        SetLength(Lineas, Length(CAMPOS_PIE_TICKET_CAJA));
        for Indice := Low(CAMPOS_PIE_TICKET_CAJA) to
          High(CAMPOS_PIE_TICKET_CAJA) do
          Lineas[Indice] := Consulta.FieldByName(
            CAMPOS_PIE_TICKET_CAJA[Indice]).AsString;
        Result := Lineas;
      end;
    finally
      FreeAndNil(Consulta);
    end;
  end;
end;

function TLecturasImpresionTicket.ObtenerDiminutivoVendedor(
  const ACodigoEmpleado: string): string;
var
  Consulta: TUniQuery;
begin
  Result := ACodigoEmpleado;
  if (Trim(ACodigoEmpleado) <> '') and (FConexion <> nil) and
     FConexion.Connected then
  begin
    Consulta := NuevaConsulta;
    try
      Consulta.SQL.Text :=
        'SELECT COALESCE(NULLIF(TRIM(DIMINUTIVO_TICKET_EMPL), ''''),' +
        '       NOMBRE_EMPL) AS DIMINUTIVO_TICKET_EMPL' +
        '  FROM fza_empleados' +
        ' WHERE CODIGO_EMPL = :COD';
      Consulta.ParamByName('COD').AsString := ACodigoEmpleado;
      Consulta.Open;
      if (not Consulta.IsEmpty) and
         (Trim(Consulta.FieldByName(
           'DIMINUTIVO_TICKET_EMPL').AsString) <> '') then
        Result := Trim(Consulta.FieldByName(
          'DIMINUTIVO_TICKET_EMPL').AsString);
    finally
      FreeAndNil(Consulta);
    end;
  end;
end;

function TLecturasImpresionTicket.ObtenerCodigoBarras(
  const ASerie, ANumero: string): string;
var
  Consulta: TUniQuery;
begin
  Result := '';
  if (Trim(ASerie) <> '') and (Trim(ANumero) <> '') and
     (FConexion <> nil) and FConexion.Connected then
  begin
    Consulta := NuevaConsulta;
    try
      Consulta.SQL.Text :=
        'SELECT COUNT(*) AS N ' +
        '  FROM INFORMATION_SCHEMA.COLUMNS ' +
        ' WHERE TABLE_SCHEMA = DATABASE() ' +
        '   AND TABLE_NAME = ''fza_facturas'' ' +
        '   AND COLUMN_NAME = ''CODIGO_BARRAS_FAC''';
      Consulta.Open;
      if Consulta.FieldByName('N').AsInteger > 0 then
      begin
        Consulta.Close;
        Consulta.SQL.Text :=
          'SELECT CODIGO_BARRAS_FAC ' +
          '  FROM fza_facturas ' +
          ' WHERE SERIE_FAC = :SERIE ' +
          '   AND NUMERO_FAC = :NUMERO';
        Consulta.ParamByName('SERIE').AsString := ASerie;
        Consulta.ParamByName('NUMERO').AsString := ANumero;
        Consulta.Open;
        if not Consulta.IsEmpty then
          Result := Trim(
            Consulta.FieldByName('CODIGO_BARRAS_FAC').AsString);
      end;
    finally
      FreeAndNil(Consulta);
    end;
  end;
end;

end.
