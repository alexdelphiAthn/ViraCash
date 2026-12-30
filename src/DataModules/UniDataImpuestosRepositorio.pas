{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataImpuestosRepositorio                                  }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       04/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Adaptador UniDAC para las lecturas fiscales de documentos.                }
{******************************************************************************}
unit UniDataImpuestosRepositorio;

interface

uses
  Uni, Datasnap.DBClient, inLibImpuestosLecturasIntf;

const
  // Las tarifas de artículos no dependen de una empresa. Se aplica el
  // grupo de IVA predeterminado vigente, tanto en el margen como al copiar.
  SQL_PORCENTAJES_IVA_DEFECTO =
    'SELECT I.PORCENTAJE_NORMAL_IVA AS IVAN, ' +
    'I.PORCENTAJE_REDUCIDO_IVA AS IVAR, ' +
    'I.PORCENTAJE_SUPERREDUCIDO_IVA AS IVAS, ' +
    'I.PORCENTAJE_EXENTO_IVA AS IVAE ' +
    'FROM fza_ivas I ' +
    'JOIN fza_ivas_grupos G ON G.IVA_IVAGRP = I.IVA_IVAGRP ' +
    'WHERE G.ESDEFAULT_IVA_IVAGRP = ''S'' ' +
    'AND I.FECHA_DESDE_IVA <= CURDATE() ' +
    'AND (I.FECHA_HASTA_IVA IS NULL OR I.FECHA_HASTA_IVA >= CURDATE()) ' +
    'ORDER BY I.FECHA_DESDE_IVA DESC LIMIT 1';

  // Factor que convierte un precio de compra sin impuestos en coste para
  // una empresa (FZ-ISSUE-381): 1 + (IVA + recargo) / 100 si la empresa
  // está en recargo de equivalencia, porque no los deduce; 1 en otro caso.
  // Porcentajes vigentes hoy en el grupo de IVA de la empresa, como
  // LeerPorEmpresa. Se compone así:
  //   precio * INI + <artículo> + MED + <empresa> + FIN
  SQL_FACTOR_COSTE_COMPRA_EMPRESA_INI =
    'COALESCE((SELECT CASE ' +
    'WHEN IFNULL(EF.ESIVA_RECARGO_COMPRAS_EMP, ''N'') = ''S'' ' +
    'THEN 1 + (CASE IFNULL(AF.TIPO_IVA_ART, ''N'') ' +
    'WHEN ''N'' THEN IFNULL(VF.PORCENTAJE_NORMAL_IVA, 0) + ' +
    'IFNULL(VF.PORCENTAJE_NORMAL_RE_IVA, 0) ' +
    'WHEN ''R'' THEN IFNULL(VF.PORCENTAJE_REDUCIDO_IVA, 0) + ' +
    'IFNULL(VF.PORCENTAJE_REDUCIDO_RE_IVA, 0) ' +
    'WHEN ''S'' THEN IFNULL(VF.PORCENTAJE_SUPERREDUCIDO_IVA, 0) + ' +
    'IFNULL(VF.PORCENTAJE_SUPERREDUCIDO_RE_IVA, 0) ' +
    'WHEN ''E'' THEN IFNULL(VF.PORCENTAJE_EXENTO_IVA, 0) + ' +
    'IFNULL(VF.PORCENTAJE_EXENTO_RE_IVA, 0) ' +
    'ELSE 0 END) / 100 ELSE 1 END ' +
    'FROM fza_empresas EF ' +
    'LEFT JOIN fza_articulos AF ON AF.CODIGO_ART_ART = ';
  SQL_FACTOR_COSTE_COMPRA_EMPRESA_MED =
    ' LEFT JOIN fza_ivas VF ON VF.CODIGO_IVA = ' +
    '(SELECT VE.CODIGO_IVA FROM vi_ivas_empresa VE ' +
    'WHERE VE.CODIGO_EMP_EMP = EF.CODIGO_EMP_EMP ' +
    'AND (VE.FECHA_DESDE_IVA IS NULL ' +
    'OR VE.FECHA_DESDE_IVA <= CURRENT_DATE) ' +
    'AND (VE.FECHA_HASTA_IVA IS NULL ' +
    'OR VE.FECHA_HASTA_IVA >= CURRENT_DATE) ' +
    'ORDER BY COALESCE(VE.FECHA_DESDE_IVA, ''1000-01-01'') DESC, ' +
    'VE.CODIGO_IVA DESC LIMIT 1) ' +
    'WHERE EF.CODIGO_EMP_EMP = ';
  SQL_FACTOR_COSTE_COMPRA_EMPRESA_FIN =
    ' LIMIT 1), 1)';
  // Código del tipo de IVA de una compra (FZ-ISSUE-2279), con la regla del
  // alta manual: el de la zona de la empresa vigente en la fecha y, si la
  // zona es agraria, el general por defecto. Devuelve uno como mucho, para
  // que una zona con varios periodos no repita filas. Se compone así:
  //   INI + <empresa> + MED + <fecha> + FIN
  SQL_CODIGO_IVA_COMPRA_INI =
    '(SELECT IC.CODIGO_IVA FROM fza_empresas EC ' +
    'JOIN fza_ivas_grupos ZC ON ZC.IVA_IVAGRP = EC.GRUPO_ZONA_IVA_EMP ' +
    'JOIN fza_ivas_grupos GC ' +
    'ON IFNULL(GC.ESIVAAGRICOLA_IVA_IVAGRP, ''N'') <> ''S'' ' +
    'AND (GC.IVA_IVAGRP = ZC.IVA_IVAGRP ' +
    'OR (IFNULL(ZC.ESIVAAGRICOLA_IVA_IVAGRP, ''N'') = ''S'' ' +
    'AND GC.ESDEFAULT_IVA_IVAGRP = ''S'')) ' +
    'JOIN fza_ivas IC ON IC.IVA_IVAGRP = GC.IVA_IVAGRP ' +
    'WHERE EC.CODIGO_EMP_EMP = ';
  SQL_CODIGO_IVA_COMPRA_MED =
    ' AND DATE(';
  SQL_CODIGO_IVA_COMPRA_FIN =
    ') BETWEEN IC.FECHA_DESDE_IVA ' +
    'AND IFNULL(IC.FECHA_HASTA_IVA, ''9999-12-31'') ' +
    'ORDER BY IC.FECHA_DESDE_IVA DESC, IC.CODIGO_IVA DESC LIMIT 1) ';

function CrearLecturasImpuestos(
  AConexion: TUniConnection): ILecturasImpuestos;

procedure PrevisualizarTotalesCompra(ADestino: TClientDataSet;
  ACabecera, ALineas: TUniQuery; const ASufijo: string);

implementation

uses
  System.SysUtils, Data.DB, inLibComprasImpuestos, UniDataComprasDirectas;

type
  TLecturasImpuestos = class(TInterfacedObject, ILecturasImpuestos)
  private
    FConexion: TUniConnection;
    function CrearConsulta: TUniQuery;
    procedure CargarPorcentajes(AConsulta: TUniQuery;
      out APorcentajes: TPorcentajesImpuestos);
  public
    constructor Create(AConexion: TUniConnection);
    function LeerPorCodigo(const ACodigoIva: string;
      out APorcentajes: TPorcentajesImpuestos): Boolean;
    function LeerPorEmpresa(const ACodigoEmpresa: string;
      out APorcentajes: TPorcentajesImpuestos): Boolean;
    function LeerPorEmpresaEnFecha(const ACodigoEmpresa: string;
      AFecha: TDateTime;
      out APorcentajes: TPorcentajesImpuestos): Boolean;
    function LeerAplicaRecargoZona(const ACodigoIva: string): Boolean;
    function LeerTipoIvaArticulo(
      const ACodigoArticulo: string): string;
    function LeerRecargoComprasEmpresa(
      const ACodigoEmpresa: string): Boolean;
    function LeerExentoIntracomunitarioProveedor(
      const ACodigoProveedor: string): Boolean;
    function LeerRetencionEmpresa(const ACodigoEmpresa: string;
      AFecha: TDateTime): Double;
  end;

function CrearLecturasImpuestos(
  AConexion: TUniConnection): ILecturasImpuestos;
begin
  Result := nil;
  if Assigned(AConexion) then
    Result := TLecturasImpuestos.Create(AConexion);
end;

constructor TLecturasImpuestos.Create(AConexion: TUniConnection);
begin
  inherited Create;
  if not Assigned(AConexion) then
    raise EArgumentNilException.Create('AConexion');
  FConexion := AConexion;
end;

function TLecturasImpuestos.CrearConsulta: TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  Result.Connection := FConexion;
end;

procedure TLecturasImpuestos.CargarPorcentajes(
  AConsulta: TUniQuery;
  out APorcentajes: TPorcentajesImpuestos);
begin
  APorcentajes := Default(TPorcentajesImpuestos);
  APorcentajes.CodigoIva :=
    AConsulta.FieldByName('CODIGO_IVA').AsString;
  APorcentajes.IvaNormal := AConsulta.FieldByName('IVAN').AsFloat;
  APorcentajes.IvaReducido := AConsulta.FieldByName('IVAR').AsFloat;
  APorcentajes.IvaSuperReducido :=
    AConsulta.FieldByName('IVAS').AsFloat;
  APorcentajes.IvaExento := AConsulta.FieldByName('IVAE').AsFloat;
  APorcentajes.RecargoNormal := AConsulta.FieldByName('REN').AsFloat;
  APorcentajes.RecargoReducido :=
    AConsulta.FieldByName('RER').AsFloat;
  APorcentajes.RecargoSuperReducido :=
    AConsulta.FieldByName('RES').AsFloat;
  APorcentajes.RecargoExento := AConsulta.FieldByName('REE').AsFloat;
end;

function TLecturasImpuestos.LeerPorCodigo(
  const ACodigoIva: string;
  out APorcentajes: TPorcentajesImpuestos): Boolean;
var
  oConsulta: TUniQuery;
begin
  Result := False;
  APorcentajes := Default(TPorcentajesImpuestos);
  if (Trim(ACodigoIva) <> '') and (Trim(ACodigoIva) <> '0') then
  begin
    oConsulta := CrearConsulta;
    try
      oConsulta.SQL.Text :=
        'SELECT CODIGO_IVA, ' +
        '       IFNULL(PORCENTAJE_NORMAL_IVA, 0) AS IVAN, ' +
        '       IFNULL(PORCENTAJE_REDUCIDO_IVA, 0) AS IVAR, ' +
        '       IFNULL(PORCENTAJE_SUPERREDUCIDO_IVA, 0) AS IVAS, ' +
        '       IFNULL(PORCENTAJE_EXENTO_IVA, 0) AS IVAE, ' +
        '       IFNULL(PORCENTAJE_NORMAL_RE_IVA, 0) AS REN, ' +
        '       IFNULL(PORCENTAJE_REDUCIDO_RE_IVA, 0) AS RER, ' +
        '       IFNULL(PORCENTAJE_SUPERREDUCIDO_RE_IVA, 0) AS RES, ' +
        '       IFNULL(PORCENTAJE_EXENTO_RE_IVA, 0) AS REE ' +
        '  FROM fza_ivas ' +
        ' WHERE CODIGO_IVA = :IVA';
      oConsulta.ParamByName('IVA').AsString := ACodigoIva;
      oConsulta.Open;
      Result := not oConsulta.Eof;
      if Result then
        CargarPorcentajes(oConsulta, APorcentajes);
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

function TLecturasImpuestos.LeerPorEmpresa(
  const ACodigoEmpresa: string;
  out APorcentajes: TPorcentajesImpuestos): Boolean;
begin
  Result := LeerPorEmpresaEnFecha(
    ACodigoEmpresa, Date, APorcentajes);
end;

function TLecturasImpuestos.LeerPorEmpresaEnFecha(
  const ACodigoEmpresa: string;
  AFecha: TDateTime;
  out APorcentajes: TPorcentajesImpuestos): Boolean;
var
  oConsulta: TUniQuery;
begin
  Result := False;
  APorcentajes := Default(TPorcentajesImpuestos);
  if (Trim(ACodigoEmpresa) <> '') and
     (Trim(ACodigoEmpresa) <> '0') then
  begin
    oConsulta := CrearConsulta;
    try
      oConsulta.SQL.Text :=
        'SELECT CODIGO_IVA, ' +
        '       IFNULL(PORCENTAJE_NORMAL_IVA, 0) AS IVAN, ' +
        '       IFNULL(PORCENTAJE_REDUCIDO_IVA, 0) AS IVAR, ' +
        '       IFNULL(PORCENTAJE_SUPERREDUCIDO_IVA, 0) AS IVAS, ' +
        '       IFNULL(PORCENTAJE_EXENTO_IVA, 0) AS IVAE, ' +
        '       IFNULL(PORCENTAJE_NORMAL_RE_IVA, 0) AS REN, ' +
        '       IFNULL(PORCENTAJE_REDUCIDO_RE_IVA, 0) AS RER, ' +
        '       IFNULL(PORCENTAJE_SUPERREDUCIDO_RE_IVA, 0) AS RES, ' +
        '       IFNULL(PORCENTAJE_EXENTO_RE_IVA, 0) AS REE ' +
        '  FROM vi_ivas_empresa ' +
        ' WHERE CODIGO_EMP_EMP = :EMPRESA ' +
        '   AND (FECHA_DESDE_IVA IS NULL OR FECHA_DESDE_IVA <= :FECHA) ' +
        '   AND (FECHA_HASTA_IVA IS NULL OR FECHA_HASTA_IVA >= :FECHA) ' +
        ' ORDER BY COALESCE(FECHA_DESDE_IVA, ''1000-01-01'') DESC, ' +
        '          CODIGO_IVA DESC ' +
        ' LIMIT 1';
      oConsulta.ParamByName('EMPRESA').AsString := ACodigoEmpresa;
      if AFecha <= 0 then
        AFecha := Date;
      oConsulta.ParamByName('FECHA').AsDateTime := Trunc(AFecha);
      oConsulta.Open;
      Result := not oConsulta.Eof;
      if Result then
        CargarPorcentajes(oConsulta, APorcentajes);
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

function TLecturasImpuestos.LeerAplicaRecargoZona(
  const ACodigoIva: string): Boolean;
var
  oConsulta: TUniQuery;
begin
  oConsulta := CrearConsulta;
  try
    oConsulta.SQL.Text :=
      'SELECT G.ESAPLICA_RE_IVA_IVAGRP FROM fza_ivas I ' +
      ' JOIN fza_ivas_grupos G ON G.IVA_IVAGRP = I.IVA_IVAGRP ' +
      ' WHERE I.CODIGO_IVA = :IVA';
    oConsulta.ParamByName('IVA').AsString := ACodigoIva;
    oConsulta.Open;
    Result := oConsulta.IsEmpty or
      not SameText(oConsulta.FieldByName(
        'ESAPLICA_RE_IVA_IVAGRP').AsString, 'N');
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TLecturasImpuestos.LeerTipoIvaArticulo(
  const ACodigoArticulo: string): string;
var
  oConsulta: TUniQuery;
begin
  Result := '';
  if Trim(ACodigoArticulo) <> '' then
  begin
    oConsulta := CrearConsulta;
    try
      oConsulta.SQL.Text :=
        'SELECT TIPO_IVA_ART ' +
        '  FROM fza_articulos ' +
        ' WHERE CODIGO_ART_ART = :ARTICULO';
      oConsulta.ParamByName('ARTICULO').AsString := ACodigoArticulo;
      oConsulta.Open;
      if not oConsulta.Eof then
        Result := UpperCase(Trim(
          oConsulta.FieldByName('TIPO_IVA_ART').AsString));
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

function TLecturasImpuestos.LeerRecargoComprasEmpresa(
  const ACodigoEmpresa: string): Boolean;
var
  oConsulta: TUniQuery;
begin
  Result := False;
  if Trim(ACodigoEmpresa) <> '' then
  begin
    oConsulta := CrearConsulta;
    try
      oConsulta.SQL.Text :=
        'SELECT IFNULL(ESIVA_RECARGO_COMPRAS_EMP, ''N'') AS RECARGO ' +
        '  FROM fza_empresas ' +
        ' WHERE CODIGO_EMP_EMP = :EMPRESA';
      oConsulta.ParamByName('EMPRESA').AsString := ACodigoEmpresa;
      oConsulta.Open;
      if not oConsulta.Eof then
        Result := oConsulta.FieldByName('RECARGO').AsString = 'S';
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

function TLecturasImpuestos.LeerExentoIntracomunitarioProveedor(
  const ACodigoProveedor: string): Boolean;
var
  oConsulta: TUniQuery;
begin
  Result := False;
  if Trim(ACodigoProveedor) <> '' then
  begin
    oConsulta := CrearConsulta;
    try
      oConsulta.SQL.Text :=
        'SELECT IFNULL(' +
        '  ESIVA_EXENTO_INTRACOMUNITARIO_PRV, ''N'') AS EXENTO ' +
        '  FROM fza_proveedores ' +
        ' WHERE CODIGO_PRV_PRV = :PROVEEDOR';
      oConsulta.ParamByName('PROVEEDOR').AsString := ACodigoProveedor;
      oConsulta.Open;
      if not oConsulta.Eof then
        Result := oConsulta.FieldByName('EXENTO').AsString = 'S';
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

function TLecturasImpuestos.LeerRetencionEmpresa(
  const ACodigoEmpresa: string; AFecha: TDateTime): Double;
var
  oConsulta: TUniQuery;
begin
  Result := 0;
  if (Trim(ACodigoEmpresa) <> '') and
     (Trim(ACodigoEmpresa) <> '0') then
  begin
    oConsulta := CrearConsulta;
    try
      oConsulta.SQL.Text :=
        'SELECT IFNULL(PORCENTAJE_EMPRET, 0) AS PORCENTAJE ' +
        '  FROM fza_empresas_retenciones ' +
        ' WHERE CODIGO_EMP_EMPRET = :EMPRESA ' +
        '   AND (FECHA_DESDE_EMPRET <= :FECHA ' +
        '        OR FECHA_DESDE_EMPRET IS NULL) ' +
        '   AND (FECHA_HASTA_EMPRET >= :FECHA ' +
        '        OR FECHA_HASTA_EMPRET IS NULL) ' +
        ' ORDER BY FECHA_DESDE_EMPRET DESC LIMIT 1';
      oConsulta.ParamByName('EMPRESA').AsString := ACodigoEmpresa;
      oConsulta.ParamByName('FECHA').AsDateTime := AFecha;
      oConsulta.Open;
      if not oConsulta.Eof then
        Result := oConsulta.FieldByName('PORCENTAJE').AsFloat;
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

procedure PrepararCabeceraPrevia(ADestino: TClientDataSet;
  ACabecera: TDataSet; const ASufijo: string);
var
  Campo: TField;
begin
  ADestino.Close;
  ADestino.FieldDefs.Clear;
  for Campo in ACabecera.Fields do
    if Campo.FieldName.StartsWith('TOTAL_') or
       Campo.FieldName.StartsWith('PORCENTAJE_') then
      ADestino.FieldDefs.Add(Campo.FieldName, ftFloat)
    else if Campo.FieldName.StartsWith('ESIVA_') or
       (Campo.FieldName = 'MODALIDAD_' + ASufijo) or
       (Campo.FieldName = 'TIPO_IVA_' + ASufijo) or
       (Campo.FieldName = 'CODIGO_EMP_' + ASufijo) or
       (Campo.FieldName = 'CODIGO_IVA_' + ASufijo) then
      ADestino.FieldDefs.Add(Campo.FieldName, ftWideString, 64);
  ADestino.CreateDataSet;
  ADestino.Append;
  for Campo in ADestino.Fields do
    Campo.Value := ACabecera.FieldByName(Campo.FieldName).Value;
end;

procedure PrevisualizarTotalesCompra(ADestino: TClientDataSet;
  ACabecera, ALineas: TUniQuery; const ASufijo: string);
var
  Fuente: TDataSource;
  Enlace: TDataLink;
  Actual, I: Integer;
  Resumen: TClientDataSet;
  Lecturas: ILecturasImpuestos;
  SufijoLinea, Importe, TipoIva, Porcentaje: string;

  procedure CopiarLinea(AOrigen: TDataSet; AActual: Boolean);
  var
    Campo, Origen: TField;
  begin
    Resumen.Append;
    for Campo in Resumen.Fields do
    begin
      Origen := AOrigen.FindField(Campo.FieldName);
      if Assigned(Origen) then
        Campo.Value := Origen.Value;
    end;
    // En sesiones el importe ya incluye los precios de cada talla.
    if AActual and (ASufijo <> 'SES') then
      PrepararLineaFiscalCompra(Lecturas, ADestino, Resumen, ASufijo,
        SufijoLinea, Importe);
    Resumen.Post;
  end;

begin
  // El motor fiscal recorre el resumen, sin confirmar la edición.
  Lecturas := CrearLecturasImpuestos(ACabecera.Connection);
  PrepararCabeceraPrevia(ADestino, ACabecera, ASufijo);
  SufijoLinea := ASufijo + 'LIN';
  Porcentaje := 'PORCENTAJE_IVA_' + SufijoLinea;
  Importe := 'TOTAL_' + SufijoLinea;
  TipoIva := 'TIPO_IVA_ARTICULO_' + SufijoLinea;
  if ASufijo = 'SES' then
  begin
    Importe := 'TOTAL_LINEA_SESLIN';
    TipoIva := 'TIPO_IVA_SESLIN';
  end;
  Resumen := TClientDataSet.Create(nil);
  try
    Resumen.FieldDefs.Add(Importe, ftFloat);
    Resumen.FieldDefs.Add(TipoIva, ftWideString, 8);
    Resumen.FieldDefs.Add(Porcentaje, ftFloat);
    if ASufijo <> 'SES' then
    begin
      Resumen.FieldDefs.Add('CODIGO_ART_' + SufijoLinea, ftWideString, 64);
      Resumen.FieldDefs.Add('CANTIDAD_' + SufijoLinea, ftFloat);
      Resumen.FieldDefs.Add('PORCENTAJE_DTO_' + SufijoLinea, ftFloat);
      Resumen.FieldDefs.Add('PRECIO_COMPRA_SIVA_ARTICULO_' + SufijoLinea,
        ftFloat);
      if ASufijo = 'DEVC' then
        Resumen.FieldDefs.Add('SERIE_ALBC_DEVCLIN', ftWideString, 64);
      if ASufijo = 'FACC' then
        Resumen.FieldDefs.Add('SERIE_DEVC_FACCLIN', ftWideString, 64);
    end;
    Resumen.CreateDataSet;
    // FZ-ISSUE-2991. CloneCursor impedía que UniDAC escribiera el
    // siguiente Post. Leer los registros como una rejilla, sin navegar
    // ni perder los cambios aún pendientes de aplicar en el pedido.
    Fuente := TDataSource.Create(nil);
    try
      Fuente.DataSet := ALineas;
      Enlace := TDataLink.Create;
      try
        Enlace.BufferCount := ALineas.RecordCount + 1;
        Enlace.DataSource := Fuente;
        Actual := Enlace.ActiveRecord;
        try
          for I := 0 to Enlace.RecordCount - 1 do
            if I <> Actual then
            begin
              Enlace.ActiveRecord := I;
              CopiarLinea(ALineas, False);
            end;
        finally
          Enlace.ActiveRecord := Actual;
        end;
      finally
        Enlace.Free;
      end;
    finally
      Fuente.Free;
    end;
    CopiarLinea(ALineas, True);
    if (ASufijo = 'SES') and not SameText(
       ACabecera.FieldByName('ESVARIOS_TIPOS_IVA_SES').AsString, 'S') then
      TipoIva := '';
    CalcularTotalesDocumentoCompra(Lecturas, ADestino, Resumen, ASufijo,
      Importe, TipoIva, Porcentaje);
    if (ASufijo = 'FACC') and Assigned(ADestino.FindField('MODALIDAD_FACC'))
    then
      AplicarCompensacionCompraDirecta(ADestino);
    ADestino.Post;
  finally
    Resumen.Free;
  end;
end;

end.
