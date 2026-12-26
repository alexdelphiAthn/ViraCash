{******************************************************************************}
{  Módulo: UniDataDireccionesCliente. Tipo: Repositorio. Fecha: 24/12/2026     }
{  Autor: Alejandro Laorden Hidalgo                                            }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción: Direcciones de envío de los clientes (FZ-ISSUE-2329).          }
{******************************************************************************}
unit UniDataDireccionesCliente;

interface

uses
  System.Classes, Data.DB, Uni, inLibDireccionesCliente;

type
  TRepositorioDireccionesCliente = class
  private
    FConexion: TUniConnection;
    FUsuario: string;
    function Consulta(const ASql: string): TUniQuery;
    procedure Ejecutar(const ASql, ACliente: string; AId: Int64);
    procedure AsignarDatos(AConsulta: TUniQuery;
      const ADireccion: TDireccionCliente);
  public
    constructor Create(AConexion: TUniConnection; const AUsuario: string);
    // AFiscal: nombre de la fila del domicilio fiscal; vacío, sin ella.
    function AbrirListado(AOwner: TComponent;
      const ACliente, AFiscal: string): TUniQuery;
    class function Leer(ADatos: TDataSet): TDireccionCliente; static;
    function Preferente(const ACliente: string;
      out ADireccion: TDireccionCliente): Boolean;
    // Admite el nombre, el código de dos letras o el numérico.
    function BuscarPais(const ATexto: string;
      out ACodigo, ANombre: string): Boolean;
    function PaisCliente(const ACliente: string): string;
    function ExisteNombre(const ACliente, ANombre: string;
      AExcepto: Int64): Boolean;
    // La primera dirección de un cliente queda como preferente.
    procedure Guardar(const ACliente: string;
      var ADireccion: TDireccionCliente);
    procedure Eliminar(const ACliente: string; AId: Int64);
    procedure EliminarTodas(const ACliente: string);
    procedure MarcarPreferente(const ACliente: string; AId: Int64);
  end;

implementation

uses
  System.SysUtils;

const
  CAMPOS_DIRECCION = 'ID_CLDIR, NOMBRE_CLDIR, DESTINATARIO_CLDIR, ' +
    'MOVIL_CLDIR, DIRECCION1_CLDIR, DIRECCION2_CLDIR, CODIGO_POSTAL_CLDIR, ' +
    'POBLACION_CLDIR, PROVINCIA_CLDIR, CODIGO_PAI_CLDIR, NOMBRE_PAI_CLDIR, ' +
    'ESPREFERENTE_CLDIR';

constructor TRepositorioDireccionesCliente.Create(AConexion: TUniConnection;
  const AUsuario: string);
begin
  inherited Create;
  if AConexion = nil then
    raise EArgumentNilException.Create('AConexion');
  FConexion := AConexion;
  FUsuario := AUsuario;
end;

function TRepositorioDireccionesCliente.Consulta(
  const ASql: string): TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  Result.Connection := FConexion;
  Result.SQL.Text := ASql;
end;

procedure TRepositorioDireccionesCliente.Ejecutar(const ASql,
  ACliente: string; AId: Int64);
var
  oConsulta: TUniQuery;
begin
  oConsulta := Consulta(ASql);
  try
    oConsulta.ParamByName('CLI').AsString := ACliente;
    if oConsulta.Params.FindParam('ID') <> nil then
      oConsulta.ParamByName('ID').AsLargeInt := AId;
    if oConsulta.Params.FindParam('USUARIO') <> nil then
      oConsulta.ParamByName('USUARIO').AsString := FUsuario;
    oConsulta.ExecSQL;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioDireccionesCliente.AbrirListado(AOwner: TComponent;
  const ACliente, AFiscal: string): TUniQuery;
var
  sSql: string;
begin
  sSql := 'SELECT ' + CAMPOS_DIRECCION +
    ' FROM fza_clientes_direcciones WHERE CODIGO_CLI_CLDIR = :CLI';
  if AFiscal <> '' then
    sSql := 'SELECT 0 AS ID_CLDIR, :FISCAL AS NOMBRE_CLDIR,' +
      ' RAZON_SOCIAL_CLI AS DESTINATARIO_CLDIR,' +
      ' COALESCE(MOVIL_CLI, '''') AS MOVIL_CLDIR,' +
      ' COALESCE(DIRECCION1_CLI, '''') AS DIRECCION1_CLDIR,' +
      ' COALESCE(DIRECCION2_CLI, '''') AS DIRECCION2_CLDIR,' +
      ' COALESCE(CODIGO_POSTAL_CLI, '''') AS CODIGO_POSTAL_CLDIR,' +
      ' COALESCE(POBLACION_CLI, '''') AS POBLACION_CLDIR,' +
      ' COALESCE(PROVINCIA_CLI, '''') AS PROVINCIA_CLDIR,' +
      ' COALESCE(CODIGO_PAI_CLI, '''') AS CODIGO_PAI_CLDIR,' +
      ' COALESCE(NOMBRE_PAI_CLI, '''') AS NOMBRE_PAI_CLDIR,' +
      ' ''N'' AS ESPREFERENTE_CLDIR' +
      ' FROM fza_clientes WHERE CODIGO_CLI_CLI = :CLI UNION ALL ' + sSql;
  Result := TUniQuery.Create(AOwner);
  try
    Result.Connection := FConexion;
    // La preferente, primero; después, el domicilio fiscal y las demás.
    Result.SQL.Text := 'SELECT * FROM (' + sSql + ') D' +
      ' ORDER BY ESPREFERENTE_CLDIR DESC, ID_CLDIR <> 0, NOMBRE_CLDIR,' +
      ' ID_CLDIR';
    Result.ParamByName('CLI').AsString := ACliente;
    if AFiscal <> '' then
      Result.ParamByName('FISCAL').AsString := AFiscal;
    Result.ReadOnly := True;
    Result.Open;
  except
    FreeAndNil(Result);
    raise;
  end;
end;

class function TRepositorioDireccionesCliente.Leer(
  ADatos: TDataSet): TDireccionCliente;
begin
  Result := Default(TDireccionCliente);
  Result.Id := ADatos.FieldByName('ID_CLDIR').AsLargeInt;
  Result.Nombre := ADatos.FieldByName('NOMBRE_CLDIR').AsString;
  Result.Destinatario := ADatos.FieldByName('DESTINATARIO_CLDIR').AsString;
  Result.Movil := ADatos.FieldByName('MOVIL_CLDIR').AsString;
  Result.Direccion1 := ADatos.FieldByName('DIRECCION1_CLDIR').AsString;
  Result.Direccion2 := ADatos.FieldByName('DIRECCION2_CLDIR').AsString;
  Result.CodigoPostal := ADatos.FieldByName('CODIGO_POSTAL_CLDIR').AsString;
  Result.Poblacion := ADatos.FieldByName('POBLACION_CLDIR').AsString;
  Result.Provincia := ADatos.FieldByName('PROVINCIA_CLDIR').AsString;
  Result.CodigoPais := ADatos.FieldByName('CODIGO_PAI_CLDIR').AsString;
  Result.Pais := ADatos.FieldByName('NOMBRE_PAI_CLDIR').AsString;
  Result.Preferente :=
    ADatos.FieldByName('ESPREFERENTE_CLDIR').AsString = 'S';
end;

function TRepositorioDireccionesCliente.Preferente(const ACliente: string;
  out ADireccion: TDireccionCliente): Boolean;
var
  oConsulta: TUniQuery;
begin
  ADireccion := Default(TDireccionCliente);
  oConsulta := Consulta('SELECT ' + CAMPOS_DIRECCION +
    ' FROM fza_clientes_direcciones WHERE CODIGO_CLI_CLDIR = :CLI' +
    ' AND ESPREFERENTE_CLDIR = ''S'' ORDER BY ID_CLDIR LIMIT 1');
  try
    oConsulta.ParamByName('CLI').AsString := ACliente;
    oConsulta.Open;
    Result := not oConsulta.IsEmpty;
    if Result then
      ADireccion := Leer(oConsulta);
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioDireccionesCliente.BuscarPais(const ATexto: string;
  out ACodigo, ANombre: string): Boolean;
var
  oConsulta: TUniQuery;
begin
  ACodigo := '';
  ANombre := '';
  oConsulta := Consulta('SELECT CODIGO_PAI_PAI, NOMBRE_SPA_PAI' +
    ' FROM fza_paises WHERE NOMBRE_SPA_PAI = :TEXTO' +
    ' OR NOMBRE_ENG_PAI = :TEXTO OR COD_ALPHA2_PAI = :TEXTO' +
    ' OR CODIGO_PAI_PAI = :TEXTO' +
    ' ORDER BY NOMBRE_SPA_PAI = :TEXTO DESC LIMIT 1');
  try
    oConsulta.ParamByName('TEXTO').AsString := Trim(ATexto);
    oConsulta.Open;
    Result := not oConsulta.IsEmpty;
    if Result then
    begin
      ACodigo := oConsulta.Fields[0].AsString;
      ANombre := oConsulta.Fields[1].AsString;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioDireccionesCliente.PaisCliente(
  const ACliente: string): string;
var
  oConsulta: TUniQuery;
begin
  // Manda el nombre, que es lo que se ve en la ficha.
  oConsulta := Consulta('SELECT COALESCE(N.NOMBRE_SPA_PAI,' +
    ' P.NOMBRE_SPA_PAI, '''') FROM fza_clientes C' +
    ' LEFT JOIN fza_paises N ON N.NOMBRE_SPA_PAI = C.NOMBRE_PAI_CLI' +
    ' LEFT JOIN fza_paises P ON P.CODIGO_PAI_PAI = C.CODIGO_PAI_CLI' +
    ' WHERE C.CODIGO_CLI_CLI = :CLI LIMIT 1');
  try
    oConsulta.ParamByName('CLI').AsString := ACliente;
    oConsulta.Open;
    Result := oConsulta.Fields[0].AsString;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioDireccionesCliente.ExisteNombre(const ACliente,
  ANombre: string; AExcepto: Int64): Boolean;
var
  oConsulta: TUniQuery;
begin
  oConsulta := Consulta('SELECT 1 FROM fza_clientes_direcciones' +
    ' WHERE CODIGO_CLI_CLDIR = :CLI AND NOMBRE_CLDIR = :NOMBRE' +
    ' AND ID_CLDIR <> :ID LIMIT 1');
  try
    oConsulta.ParamByName('CLI').AsString := ACliente;
    oConsulta.ParamByName('NOMBRE').AsString := ANombre;
    oConsulta.ParamByName('ID').AsLargeInt := AExcepto;
    oConsulta.Open;
    Result := not oConsulta.IsEmpty;
  finally
    FreeAndNil(oConsulta);
  end;
end;

procedure TRepositorioDireccionesCliente.AsignarDatos(AConsulta: TUniQuery;
  const ADireccion: TDireccionCliente);
begin
  AConsulta.ParamByName('NOMBRE').AsString := ADireccion.Nombre;
  AConsulta.ParamByName('DESTINATARIO').AsString := ADireccion.Destinatario;
  AConsulta.ParamByName('MOVIL').AsString := ADireccion.Movil;
  AConsulta.ParamByName('DIRECCION1').AsString := ADireccion.Direccion1;
  AConsulta.ParamByName('DIRECCION2').AsString := ADireccion.Direccion2;
  AConsulta.ParamByName('POSTAL').AsString := ADireccion.CodigoPostal;
  AConsulta.ParamByName('POBLACION').AsString := ADireccion.Poblacion;
  AConsulta.ParamByName('PROVINCIA').AsString := ADireccion.Provincia;
  AConsulta.ParamByName('PAIS').AsString := ADireccion.CodigoPais;
  AConsulta.ParamByName('NOMBREPAIS').AsString := ADireccion.Pais;
  AConsulta.ParamByName('USUARIO').AsString := FUsuario;
end;

procedure TRepositorioDireccionesCliente.Guardar(const ACliente: string;
  var ADireccion: TDireccionCliente);
var
  oConsulta: TUniQuery;
  bAlta: Boolean;
begin
  bAlta := ADireccion.Id = 0;
  if bAlta then
    oConsulta := Consulta('INSERT INTO fza_clientes_direcciones' +
      ' (CODIGO_CLI_CLDIR, NOMBRE_CLDIR, DESTINATARIO_CLDIR, MOVIL_CLDIR,' +
      ' DIRECCION1_CLDIR, DIRECCION2_CLDIR, CODIGO_POSTAL_CLDIR,' +
      ' POBLACION_CLDIR, PROVINCIA_CLDIR, CODIGO_PAI_CLDIR,' +
      ' NOMBRE_PAI_CLDIR, ESPREFERENTE_CLDIR, INSTANTE_ALTA, USUARIO_ALTA)' +
      ' SELECT :CLI, :NOMBRE, :DESTINATARIO, :MOVIL, :DIRECCION1,' +
      ' :DIRECCION2, :POSTAL, :POBLACION, :PROVINCIA, :PAIS, :NOMBREPAIS,' +
      ' IF(COUNT(*) = 0, ''S'', ''N''), NOW(), :USUARIO' +
      ' FROM fza_clientes_direcciones WHERE CODIGO_CLI_CLDIR = :CLI')
  else
    oConsulta := Consulta('UPDATE fza_clientes_direcciones SET' +
      ' NOMBRE_CLDIR = :NOMBRE, DESTINATARIO_CLDIR = :DESTINATARIO,' +
      ' MOVIL_CLDIR = :MOVIL, DIRECCION1_CLDIR = :DIRECCION1,' +
      ' DIRECCION2_CLDIR = :DIRECCION2, CODIGO_POSTAL_CLDIR = :POSTAL,' +
      ' POBLACION_CLDIR = :POBLACION, PROVINCIA_CLDIR = :PROVINCIA,' +
      ' CODIGO_PAI_CLDIR = :PAIS, NOMBRE_PAI_CLDIR = :NOMBREPAIS,' +
      ' INSTANTE_MODIF = NOW(), USUARIO_MODIF = :USUARIO' +
      ' WHERE ID_CLDIR = :ID AND CODIGO_CLI_CLDIR = :CLI');
  try
    AsignarDatos(oConsulta, ADireccion);
    oConsulta.ParamByName('CLI').AsString := ACliente;
    if not bAlta then
      oConsulta.ParamByName('ID').AsLargeInt := ADireccion.Id;
    oConsulta.ExecSQL;
    if bAlta then
    begin
      oConsulta.SQL.Text := 'SELECT LAST_INSERT_ID()';
      oConsulta.Open;
      ADireccion.Id := oConsulta.Fields[0].AsLargeInt;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

procedure TRepositorioDireccionesCliente.Eliminar(const ACliente: string;
  AId: Int64);
begin
  Ejecutar('DELETE FROM fza_clientes_direcciones' +
    ' WHERE CODIGO_CLI_CLDIR = :CLI AND ID_CLDIR = :ID', ACliente, AId);
end;

procedure TRepositorioDireccionesCliente.EliminarTodas(
  const ACliente: string);
begin
  Ejecutar('DELETE FROM fza_clientes_direcciones' +
    ' WHERE CODIGO_CLI_CLDIR = :CLI', ACliente, 0);
end;

procedure TRepositorioDireccionesCliente.MarcarPreferente(
  const ACliente: string; AId: Int64);
begin
  // Una sola orden: nunca quedan dos preferentes ni ninguna a medias.
  Ejecutar('UPDATE fza_clientes_direcciones SET' +
    ' ESPREFERENTE_CLDIR = IF(ID_CLDIR = :ID, ''S'', ''N''),' +
    ' INSTANTE_MODIF = NOW(), USUARIO_MODIF = :USUARIO' +
    ' WHERE CODIGO_CLI_CLDIR = :CLI', ACliente, AId);
end;

end.
