{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataFacturasRectificativa                                  }
{    Tipo:       Adaptador UniDAC                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       02/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Persistencia de las rectificativas de venta mayor: datos de la factura    }
{    original y copia del borrador con los SP de abono y duplicado.            }
{******************************************************************************}
unit UniDataFacturasRectificativa;

interface

uses
  inLibFormatoDocumentoLecturasIntf,
  Uni,
  inLibFacturasRectificativaIntf;

function CrearRepositorioRectificativaFacturaUniDAC(
  AConexion: TUniConnection): IRepositorioRectificativaFactura;

implementation

uses
  UniDataFormatoDocumentoRepositorio, UniDataFacturasRecalculoTotales,
  UniDataRectificativasSql,
  System.SysUtils,
  Data.DB,
  inLibMsgFacturas;

type
  TRepositorioRectificativaFacturaUniDAC = class(
    TInterfacedObject,
    IRepositorioRectificativaFactura,
    IFormatoDocumentoLecturas)
  private
    FConexion: TUniConnection;
    procedure BloquearFactura(const ASerie, ANumero: string);
    function LeerOrigen(const ASerie, ANumero: string;
      ABloqueada: Boolean): TDatosOrigenRectificativa;
    function AbrirSaldoAbono(const ASerieOrigen, ANumeroOrigen,
      ASerie, ANumero: string): TUniQuery;
    procedure AjustarBorradorAbono(const ASerieOrigen, ANumeroOrigen,
      ASerie, ANumero: string);
    function NombreProcedimiento(
      AOperacion: TOperacionRectificativaFactura): string;
    procedure AplicarFormaPago(
      const ASerie, ANumero, AFormaPago: string);
  public
    function LeerFormatoEmpresa(const ACodigoEmpresa: string): string;
    function LeerFormatoFactura(const ASerie, ANumero: string): string;
    constructor Create(AConexion: TUniConnection);
    function CargarOrigen(
      const ASerie, ANumero: string): TDatosOrigenRectificativa;
    function CargarOrigenBloqueado(
      const ASerie, ANumero: string): TDatosOrigenRectificativa;
    procedure ValidarSaldoAntesDeEmitir(const ASerie, ANumero: string);
    function CrearBorrador(
      const ASolicitud: TSolicitudRectificativaFactura;
      const AUsuario, ACodigoEmpresa: string): string;
  end;

function CrearRepositorioRectificativaFacturaUniDAC(
  AConexion: TUniConnection): IRepositorioRectificativaFactura;
begin
  Result := TRepositorioRectificativaFacturaUniDAC.Create(AConexion);
end;

function TRepositorioRectificativaFacturaUniDAC.LeerFormatoEmpresa(
  const ACodigoEmpresa: string): string;
begin
  Result := CrearFormatoDocumentoLecturas(FConexion)
    .LeerFormatoEmpresa(ACodigoEmpresa);
end;

function TRepositorioRectificativaFacturaUniDAC.LeerFormatoFactura(
  const ASerie, ANumero: string): string;
begin
  Result := CrearFormatoDocumentoLecturas(FConexion)
    .LeerFormatoFactura(ASerie, ANumero);
end;

constructor TRepositorioRectificativaFacturaUniDAC.Create(
  AConexion: TUniConnection);
begin
  if not Assigned(AConexion) then
    raise EArgumentNilException.Create('AConexion');
  inherited Create;
  FConexion := AConexion;
end;

procedure TRepositorioRectificativaFacturaUniDAC.BloquearFactura(
  const ASerie, ANumero: string);
var
  Qry: TUniQuery;
begin
  if not FConexion.InTransaction then
    raise EInvalidOpException.Create('Falta la transacción de la rectificación.');
  Qry := TUniQuery.Create(nil);
  try
    Qry.Connection := FConexion;
    Qry.SQL.Text := 'SELECT SERIE_FAC FROM fza_facturas ' +
      'WHERE SERIE_FAC=:SERIE AND NUMERO_FAC=:NUMERO FOR UPDATE';
    Qry.ParamByName('SERIE').AsString := ASerie;
    Qry.ParamByName('NUMERO').AsString := ANumero;
    Qry.Open;
  finally
    Qry.Free;
  end;
end;

function TRepositorioRectificativaFacturaUniDAC.CargarOrigen(
  const ASerie, ANumero: string): TDatosOrigenRectificativa;
begin
  Result := LeerOrigen(ASerie, ANumero, False);
end;

function TRepositorioRectificativaFacturaUniDAC.CargarOrigenBloqueado(
  const ASerie, ANumero: string): TDatosOrigenRectificativa;
begin
  BloquearFactura(ASerie, ANumero);
  Result := LeerOrigen(ASerie, ANumero, True);
end;

function TRepositorioRectificativaFacturaUniDAC.LeerOrigen(
  const ASerie, ANumero: string;
  ABloqueada: Boolean): TDatosOrigenRectificativa;
var
  Qry: TUniQuery;
  sBloqueo: string;
begin
  Result := Default(TDatosOrigenRectificativa);
  sBloqueo := '';
  if ABloqueada then
    sBloqueo := ' FOR UPDATE';
  Qry := TUniQuery.Create(nil);
  try
    Qry.Connection := FConexion;
    // PENDIENTES cuenta las rectificativas de esta factura que siguen
    // en BORRADOR (vínculo creado sin emitir).
    Qry.SQL.Text :=
      ' SELECT f.SERIE_FAC, f.NUMERO_FAC, f.TIPO_FAC, f.FASE_FAC, ' +
      '        f.ESCONSOLIDADA_FAC, f.CODIGO_EMP_FAC, f.CODIGO_ALM_FAC, ' +
      '        f.FORMA_PAGO_FAC, ' +
      '        f.SERIE_FAC_ABONO_FAC, f.NUMERO_FAC_ABONO_FAC, ' +
      '        (SELECT COUNT(*) ' +
      '           FROM fza_facturas_relaciones r ' +
      '           JOIN fza_facturas h ' +
      '             ON h.SERIE_FAC = r.SERIE_FAC_FACREL ' +
      '            AND h.NUMERO_FAC = r.NUMERO_FAC_FACREL ' +
      '          WHERE r.SERIE_FAC_ORIGEN_FACREL = f.SERIE_FAC ' +
      '            AND r.NUMERO_FAC_ORIGEN_FACREL = f.NUMERO_FAC ' +
      '            AND r.TIPO_RELACION_FACREL = ''RECTIFICA'' ' +
      '            AND (h.FASE_FAC IS NULL OR ' +
      '                 h.FASE_FAC IN ('''', ''BORRADOR'', ' +
      '                 ''ERROR_BORRADOR''))' + sBloqueo + ') ' +
      '          AS PENDIENTES ' +
      ' FROM fza_facturas f ' +
      ' WHERE f.SERIE_FAC = :SERIE ' +
      '   AND f.NUMERO_FAC = :NUMERO' + sBloqueo;
    Qry.ParamByName('SERIE').AsString := ASerie;
    Qry.ParamByName('NUMERO').AsString := ANumero;
    Qry.Open;
    Result.Encontrada := not Qry.IsEmpty;
    if Result.Encontrada then
    begin
      Result.Serie := Qry.FieldByName('SERIE_FAC').AsString;
      Result.Numero := Qry.FieldByName('NUMERO_FAC').AsString;
      Result.TipoFactura := Qry.FieldByName('TIPO_FAC').AsString;
      Result.Fase := Qry.FieldByName('FASE_FAC').AsString;
      Result.Consolidada := SameText(
        Qry.FieldByName('ESCONSOLIDADA_FAC').AsString, 'S');
      Result.CodigoEmpresa := Qry.FieldByName('CODIGO_EMP_FAC').AsString;
      Result.FormatoDocumento := LeerFormatoEmpresa(Result.CodigoEmpresa);
      Result.CodigoAlmacen := Qry.FieldByName('CODIGO_ALM_FAC').AsString;
      Result.FormaPago := Qry.FieldByName('FORMA_PAGO_FAC').AsString;
      Result.SerieRectificativa :=
        Qry.FieldByName('SERIE_FAC_ABONO_FAC').AsString;
      Result.NumeroRectificativa :=
        Qry.FieldByName('NUMERO_FAC_ABONO_FAC').AsString;
      Result.TieneRectificativaPendiente :=
        Qry.FieldByName('PENDIENTES').AsInteger > 0;
    end;
  finally
    FreeAndNil(Qry);
  end;
end;

function TRepositorioRectificativaFacturaUniDAC.AbrirSaldoAbono(
  const ASerieOrigen, ANumeroOrigen, ASerie, ANumero: string): TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  try
    Result.Connection := FConexion;
    // El procedimiento de abono conserva LINEA_FACLIN. Además se
    // comprueba la identidad del artículo para no mezclar líneas editadas.
    Result.SQL.Text :=
      'SELECT l.LINEA_FACLIN AS LINEA, -l.CANTIDAD_FACLIN AS SOLICITADA, ' +
      'o.LINEA_FACLIN AS LINEA_ORIGEN, ' +
      'GREATEST(0,COALESCE(o.CANTIDAD_FACLIN,0) + COALESCE((' +
      'SELECT SUM(d.CANTIDAD_FACLIN) FROM fza_facturas_relaciones r ' +
      'JOIN fza_facturas h ON h.SERIE_FAC=r.SERIE_FAC_FACREL ' +
      ' AND h.NUMERO_FAC=r.NUMERO_FAC_FACREL ' +
      'JOIN fza_facturas_lineas d ON d.SERIE_FAC_FACLIN=h.SERIE_FAC ' +
      ' AND d.NUMERO_FAC_FACLIN=h.NUMERO_FAC ' +
      'WHERE r.SERIE_FAC_ORIGEN_FACREL=o.SERIE_FAC_FACLIN ' +
      ' AND r.NUMERO_FAC_ORIGEN_FACREL=o.NUMERO_FAC_FACLIN ' +
      ' AND r.TIPO_RELACION_FACREL=''RECTIFICA'' ' +
      ' AND h.TIPO_RECTIFICATIVA_FAC=''I'' ' +
      ' AND (h.SERIE_FAC<>l.SERIE_FAC_FACLIN ' +
      ' OR h.NUMERO_FAC<>l.NUMERO_FAC_FACLIN) ' +
      ' AND d.LINEA_FACLIN=o.LINEA_FACLIN ' +
      ' AND d.CODIGO_ART_FACLIN <=> o.CODIGO_ART_FACLIN ' +
      ' AND d.CODIGO_UNIDAD_FACLIN <=> o.CODIGO_UNIDAD_FACLIN ' +
      ' AND d.CANTIDAD_FACLIN<0 ' + SQLRectificativaVigente('h') +
      ' FOR UPDATE),0)) AS PENDIENTE ' +
      'FROM fza_facturas_lineas l LEFT JOIN fza_facturas_lineas o ' +
      ' ON o.SERIE_FAC_FACLIN=:ORIGEN_SERIE ' +
      ' AND o.NUMERO_FAC_FACLIN=:ORIGEN_NUMERO ' +
      ' AND o.LINEA_FACLIN=l.LINEA_FACLIN ' +
      ' AND o.CODIGO_ART_FACLIN <=> l.CODIGO_ART_FACLIN ' +
      ' AND o.CODIGO_UNIDAD_FACLIN <=> l.CODIGO_UNIDAD_FACLIN ' +
      'WHERE l.SERIE_FAC_FACLIN=:SERIE AND l.NUMERO_FAC_FACLIN=:NUMERO ' +
      ' AND l.CANTIDAD_FACLIN<0 ORDER BY l.LINEA_FACLIN FOR UPDATE';
    Result.ParamByName('ORIGEN_SERIE').AsString := ASerieOrigen;
    Result.ParamByName('ORIGEN_NUMERO').AsString := ANumeroOrigen;
    Result.ParamByName('SERIE').AsString := ASerie;
    Result.ParamByName('NUMERO').AsString := ANumero;
    Result.Open;
  except
    Result.Free;
    raise;
  end;
end;

procedure TRepositorioRectificativaFacturaUniDAC.AjustarBorradorAbono(
  const ASerieOrigen, ANumeroOrigen, ASerie, ANumero: string);
var
  Saldo, Linea: TUniQuery;
  nPendiente: Double;
  bModificada, bHayPendientes, bHayLineasAbono: Boolean;
  sError: string;
begin
  Saldo := AbrirSaldoAbono(ASerieOrigen, ANumeroOrigen, ASerie, ANumero);
  Linea := nil;
  try
    Linea := TUniQuery.Create(nil);
    Linea.Connection := FConexion;
    bModificada := False;
    bHayLineasAbono := not Saldo.IsEmpty;
    bHayPendientes := False;
    while not Saldo.Eof do
    begin
      nPendiente := Saldo.FieldByName('PENDIENTE').AsFloat;
      bHayPendientes := bHayPendientes or (nPendiente > 0);
      if nPendiente < Saldo.FieldByName('SOLICITADA').AsFloat then
      begin
        if nPendiente = 0 then
          Linea.SQL.Text := 'DELETE FROM fza_facturas_lineas'
        else
          Linea.SQL.Text := 'UPDATE fza_facturas_lineas SET ' +
            'TOTAL_FACLIN=TOTAL_FACLIN/CANTIDAD_FACLIN*(-:PENDIENTE), ' +
            'TOTAL_FAC_SIVA_FACLIN=TOTAL_FAC_SIVA_FACLIN/' +
            'CANTIDAD_FACLIN*(-:PENDIENTE), CANTIDAD_FACLIN=-:PENDIENTE';
        Linea.SQL.Add('WHERE SERIE_FAC_FACLIN=:SERIE ' +
          'AND NUMERO_FAC_FACLIN=:NUMERO AND LINEA_FACLIN=:LINEA');
        Linea.ParamByName('SERIE').AsString := ASerie;
        Linea.ParamByName('NUMERO').AsString := ANumero;
        Linea.ParamByName('LINEA').AsString :=
          Saldo.FieldByName('LINEA').AsString;
        if nPendiente > 0 then
          Linea.ParamByName('PENDIENTE').AsFloat := nPendiente;
        Linea.Execute;
        bModificada := True;
      end;
      Saldo.Next;
    end;
    if bHayLineasAbono and not bHayPendientes then
      raise ERectificativaFactura.Create(
        'La factura original no tiene unidades pendientes de rectificar.');
    if bModificada and
       not RecalcularTotalesFacturaVenta(FConexion, ASerie, ANumero, sError) then
      raise ERectificativaFactura.Create(sError);
  finally
    Linea.Free;
    Saldo.Free;
  end;
end;

procedure TRepositorioRectificativaFacturaUniDAC.ValidarSaldoAntesDeEmitir(
  const ASerie, ANumero: string);
var
  Origen, Saldo: TUniQuery;
  sSerie, sNumero, sLinea: string;
  nPendiente: Double;
begin
  Origen := TUniQuery.Create(nil);
  try
    Origen.Connection := FConexion;
    Origen.SQL.Text :=
      'SELECT r.SERIE_FAC_ORIGEN_FACREL,r.NUMERO_FAC_ORIGEN_FACREL ' +
      'FROM fza_facturas f JOIN fza_facturas_relaciones r ' +
      'ON r.SERIE_FAC_FACREL=f.SERIE_FAC ' +
      'AND r.NUMERO_FAC_FACREL=f.NUMERO_FAC ' +
      'WHERE f.SERIE_FAC=:SERIE AND f.NUMERO_FAC=:NUMERO ' +
      'AND f.TIPO_FAC=''RECTIFICATIVA'' AND f.TIPO_RECTIFICATIVA_FAC=''I'' ' +
      'AND r.TIPO_RELACION_FACREL=''RECTIFICA'' ' +
      'ORDER BY r.ID_FACREL DESC LIMIT 1';
    Origen.ParamByName('SERIE').AsString := ASerie;
    Origen.ParamByName('NUMERO').AsString := ANumero;
    Origen.Open;
    if Origen.IsEmpty then
      Exit;
    sSerie := Origen.Fields[0].AsString;
    sNumero := Origen.Fields[1].AsString;
  finally
    Origen.Free;
  end;

  // Adquirir siempre los bloqueos en el mismo orden que en el alta.
  BloquearFactura(sSerie, sNumero);
  BloquearFactura(ASerie, ANumero);
  Saldo := AbrirSaldoAbono(sSerie, sNumero, ASerie, ANumero);
  try
    while not Saldo.Eof do
    begin
      sLinea := Saldo.FieldByName('LINEA').AsString;
      nPendiente := Saldo.FieldByName('PENDIENTE').AsFloat;
      if Saldo.FieldByName('LINEA_ORIGEN').IsNull then
        raise ERectificativaFactura.CreateFmt(
          'La línea %s del abono no corresponde a una línea de la original.',
          [sLinea]);
      if Saldo.FieldByName('SOLICITADA').AsFloat > nPendiente then
        raise ERectificativaFactura.CreateFmt(
          'La línea %s supera el saldo pendiente de rectificar. ' +
          'Quedan %s unidades en la factura original.',
          [sLinea, FormatFloat('0.######', nPendiente)]);
      Saldo.Next;
    end;
  finally
    Saldo.Free;
  end;
end;

function TRepositorioRectificativaFacturaUniDAC.NombreProcedimiento(
  AOperacion: TOperacionRectificativaFactura): string;
begin
  // El abono invierte cantidades y totales y recalcula netos; la
  // sustitución y el duplicado copian la factura tal cual.
  if AOperacion = orfDiferencias then
    Result := 'PRC_CREAR_FACTURA_ABONO'
  else
    Result := 'PRC_CREAR_FACTURA_DUPLICADA';
end;

procedure TRepositorioRectificativaFacturaUniDAC.AplicarFormaPago(
  const ASerie, ANumero, AFormaPago: string);
var
  Qry: TUniQuery;
begin
  if Trim(AFormaPago) <> '' then
  begin
    Qry := TUniQuery.Create(nil);
    try
      Qry.Connection := FConexion;
      Qry.SQL.Text :=
        ' UPDATE fza_facturas ' +
        ' SET FORMA_PAGO_FAC = :FORMAPAGO ' +
        ' WHERE SERIE_FAC = :SERIE ' +
        '   AND NUMERO_FAC = :NUMERO';
      Qry.ParamByName('FORMAPAGO').AsString := Trim(AFormaPago);
      Qry.ParamByName('SERIE').AsString := ASerie;
      Qry.ParamByName('NUMERO').AsString := ANumero;
      Qry.Execute;
    finally
      FreeAndNil(Qry);
    end;
  end;
end;

function TRepositorioRectificativaFacturaUniDAC.CrearBorrador(
  const ASolicitud: TSolicitudRectificativaFactura;
  const AUsuario, ACodigoEmpresa: string): string;
var
  oProcedimiento: TUniStoredProc;
begin
  oProcedimiento := TUniStoredProc.Create(nil);
  try
    oProcedimiento.Connection := FConexion;
    oProcedimiento.StoredProcName :=
      NombreProcedimiento(ASolicitud.Operacion);
    oProcedimiento.Prepare;
    oProcedimiento.ParamByName('pidseriefactura').AsString :=
      ASolicitud.SerieOriginal;
    oProcedimiento.ParamByName('pidnumfactura').AsString :=
      ASolicitud.NumeroOriginal;
    oProcedimiento.ParamByName('pidseriefacturaabono').AsString :=
      ASolicitud.Serie;
    oProcedimiento.ParamByName('pidcodigo_empresa').AsString :=
      ACodigoEmpresa;
    oProcedimiento.ParamByName('pfechafacturaabono').AsDate :=
      ASolicitud.Fecha;
    oProcedimiento.ParamByName('pUSUARIO').AsString := AUsuario;
    oProcedimiento.ExecProc;
    Result := Trim(oProcedimiento.ParamByName(
      'pidnumfacturaabono').AsString);
  finally
    FreeAndNil(oProcedimiento);
  end;
  if Result = '' then
    raise Exception.Create(SErrorCrearBorradorFactura);
  AplicarFormaPago(ASolicitud.Serie, Result, ASolicitud.FormaPago);
  if ASolicitud.Operacion = orfDiferencias then
    AjustarBorradorAbono(ASolicitud.SerieOriginal, ASolicitud.NumeroOriginal,
      ASolicitud.Serie, Result);
end;

end.
