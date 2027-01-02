{******************************************************************************}
{                                                                              }
{  Modulo:       UniDataAppParamRepositorio                                    }
{    Tipo:       Adaptador UniDAC                                              }
{ Version:       1.0.0                                                         }
{   Fecha:       02/08/2026                                                    }
{   Autor:       ViraCash                                                      }
{                                                                              }
{  Descripcion:                                                                }
{    Persistencia UniDAC del editor de parametros de aplicacion.               }
{******************************************************************************}
unit UniDataAppParamRepositorio;

interface

uses
  Uni, inLibAppParamPersistenciaIntf;

function CrearRepositorioAppParamUniDAC(
  AConexion: TUniConnection
): IRepositorioAppParam;
function LeerTemporadaDefectoUniDAC(AConexion: TUniConnection;
  const AUsuario, AGrupo: string): string;

implementation

uses
  Data.DB, System.SysUtils;

type
  TRepositorioAppParamUniDAC = class(
    TInterfacedObject,
    IRepositorioAppParam)
  private
    FConexion: TUniConnection;
    function ExisteCodigo(const ASql, ACodigo: string): Boolean;
    function ListarConsulta(
      const ASql, ACampo: string
    ): TCadenasAppParam;
  public
    constructor Create(AConexion: TUniConnection);
    function ListarIdiomas: TCadenasAppParam;
    function ListarTemporadas: TCadenasAppParam;
    function ListarNifsEmpresas: TCadenasAppParam;
    function EmpresaActiva(const ACodigo: string): Boolean;
    function EmpleadoActivo(const ACodigo: string): Boolean;
    function ListarTarifas(ASoloCaja: Boolean = False): TCadenasAppParam;
    function ListarAmbitos: TAmbitosAppParam;
    function ListarFormatosInforme(
      const AInforme, APrefijo: string
    ): TCadenasAppParam;
    function CargarValores(
      const AUsuario, AGrupo, AFormulario: string
    ): TValoresPerfilAppParam;
    procedure GuardarValores(
      const AUsuarioGrupo, AFormulario: string;
      const AValores: TValoresPerfilAppParam);
    function PantallaRegistrada(const ALlamada: string): Boolean;
  end;

constructor TRepositorioAppParamUniDAC.Create(AConexion: TUniConnection);
begin
  inherited Create;
  FConexion := AConexion;
end;

function TRepositorioAppParamUniDAC.PantallaRegistrada(
  const ALlamada: string): Boolean;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'SELECT CALL_WINF FROM fza_winforms WHERE CALL_WINF = :LLAMADA';
    oConsulta.ParamByName('LLAMADA').AsString := ALlamada;
    oConsulta.Open;
    Result := not oConsulta.IsEmpty;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioAppParamUniDAC.ListarConsulta(
  const ASql, ACampo: string
): TCadenasAppParam;
var
  oConsulta: TUniQuery;
  iValor: Integer;
begin
  SetLength(Result, 0);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text := ASql;
    oConsulta.Open;
    SetLength(Result, oConsulta.RecordCount);
    iValor := 0;
    while not oConsulta.Eof do
    begin
      Result[iValor] := oConsulta.FieldByName(ACampo).AsString;
      Inc(iValor);
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioAppParamUniDAC.ListarIdiomas: TCadenasAppParam;
begin
  Result := ListarConsulta(
    'SELECT DISTINCT IDIOMA_TRAD ' +
    '  FROM fza_traducciones ' +
    ' WHERE ESACTIVO_TRAD = ''S'' ' +
    ' ORDER BY IDIOMA_TRAD',
    'IDIOMA_TRAD');
end;

function TRepositorioAppParamUniDAC.ListarTemporadas: TCadenasAppParam;
begin
  Result := ListarConsulta(
    'SELECT PV ' +
    '  FROM fza_propiedades_valores ' +
    ' WHERE ID_PROP_PV = ''TEMPORADA'' ' +
    '   AND ESACTIVO_PV = ''S'' ' +
    ' ORDER BY ORDEN_PV IS NULL, ORDEN_PV, PV, ID_PV_ARTPROP',
    'PV');
end;

function TRepositorioAppParamUniDAC.ListarNifsEmpresas: TCadenasAppParam;
begin
  Result := ListarConsulta(
    'SELECT DISTINCT NIF_EMP ' +
    '  FROM fza_empresas ' +
    ' WHERE IFNULL(NIF_EMP, '''') <> '''' ' +
    ' ORDER BY NIF_EMP',
    'NIF_EMP');
end;

function TRepositorioAppParamUniDAC.ExisteCodigo(
  const ASql, ACodigo: string): Boolean;
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := FConexion;
    Consulta.SQL.Text := ASql;
    Consulta.ParamByName('CODIGO').AsString := ACodigo;
    Consulta.Open;
    Result := not Consulta.IsEmpty;
  finally
    Consulta.Free;
  end;
end;

function TRepositorioAppParamUniDAC.EmpresaActiva(
  const ACodigo: string): Boolean;
begin
  Result := ExisteCodigo(
    'SELECT 1 FROM fza_empresas WHERE CODIGO_EMP_EMP = :CODIGO ' +
    'AND ESACTIVO_EMP = ''S''', ACodigo);
end;

function TRepositorioAppParamUniDAC.EmpleadoActivo(
  const ACodigo: string): Boolean;
begin
  Result := ExisteCodigo(
    'SELECT 1 FROM fza_empleados WHERE CODIGO_EMPL = :CODIGO ' +
    'AND ESACTIVO_EMPL = ''S''', ACodigo);
end;

function TRepositorioAppParamUniDAC.ListarTarifas(
  ASoloCaja: Boolean): TCadenasAppParam;
var
  Filtro: string;
begin
  Filtro := '';
  if ASoloCaja then
    Filtro := ' AND ESIMP_INCL_TAR = ''S'' ';
  Result := ListarConsulta(
    'SELECT CODIGO_TAR_ARTTAR ' +
    '  FROM fza_tarifas ' +
    ' WHERE ESACTIVO_ARTTAR = ''S'' ' + Filtro +
    ' ORDER BY ORDEN_TAR',
    'CODIGO_TAR_ARTTAR');
end;

function TRepositorioAppParamUniDAC.ListarAmbitos: TAmbitosAppParam;
var
  Consulta: TUniQuery;
  I: Integer;
begin
  Result := nil;
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := FConexion;
    Consulta.SQL.Text :=
      'SELECT GRUPO_USUGRP AS NOMBRE, GRUPO_USUGRP AS GRUPO, ' +
      '0 AS ES_USUARIO, ESGRUPOADMINISTRADOR_USUGRP AS ADMIN ' +
      'FROM fza_usuarios_grupos ' +
      'UNION ALL SELECT u.USUARIO_USU, u.GRUPO_USU, 1, ' +
      'g.ESGRUPOADMINISTRADOR_USUGRP FROM fza_usuarios u ' +
      'LEFT JOIN fza_usuarios_grupos g ON g.GRUPO_USUGRP = u.GRUPO_USU ' +
      'ORDER BY ES_USUARIO DESC, NOMBRE';
    Consulta.Open;
    SetLength(Result, Consulta.RecordCount);
    I := 0;
    while not Consulta.Eof do
    begin
      Result[I].Nombre := Consulta.FieldByName('NOMBRE').AsString;
      Result[I].Grupo := Consulta.FieldByName('GRUPO').AsString;
      Result[I].EsUsuario := Consulta.FieldByName('ES_USUARIO').AsInteger <> 0;
      Result[I].EsAdministrador :=
        SameText(Consulta.FieldByName('ADMIN').AsString, 'S');
      Inc(I);
      Consulta.Next;
    end;
  finally
    Consulta.Free;
  end;
end;

function TRepositorioAppParamUniDAC.ListarFormatosInforme(
  const AInforme, APrefijo: string
): TCadenasAppParam;
var
  oConsulta: TUniQuery;
  iValor: Integer;
begin
  SetLength(Result, 0);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    // Los formatos son filas con BLOB; '<informe>_default' guarda solo la
    // elección del predeterminado y no es un formato.
    oConsulta.SQL.Text :=
      'SELECT DISTINCT VALUE_USUPER ' +
      '  FROM fza_usuarios_perfiles ' +
      ' WHERE KEY_USUPER = :INFORME ' +
      '   AND VALUE_USUPER LIKE :PREFIJO ' +
      '   AND VALUE_BLOB_USUPER IS NOT NULL ' +
      ' ORDER BY VALUE_USUPER';
    oConsulta.ParamByName('INFORME').AsString := AInforme;
    oConsulta.ParamByName('PREFIJO').AsString := APrefijo + '%';
    oConsulta.Open;
    SetLength(Result, oConsulta.RecordCount);
    iValor := 0;
    while not oConsulta.Eof do
    begin
      Result[iValor] := oConsulta.FieldByName('VALUE_USUPER').AsString;
      Inc(iValor);
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function TRepositorioAppParamUniDAC.CargarValores(
  const AUsuario, AGrupo, AFormulario: string
): TValoresPerfilAppParam;
var
  oConsulta: TUniQuery;
  iValor: Integer;
begin
  SetLength(Result, 0);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'CALL PRC_GETPERFILFORMULARIO(' +
      ':USUARIO, :GRUPO, :FORMULARIO)';
    oConsulta.ParamByName('USUARIO').AsString := AUsuario;
    oConsulta.ParamByName('GRUPO').AsString := AGrupo;
    oConsulta.ParamByName('FORMULARIO').AsString := AFormulario;
    oConsulta.Open;
    SetLength(Result, oConsulta.RecordCount);
    iValor := 0;
    while not oConsulta.Eof do
    begin
      Result[iValor].Origen :=
        oConsulta.FieldByName('USUARIO_GRUPO_USUPER').AsString;
      Result[iValor].Subclave :=
        oConsulta.FieldByName('SUBKEY_USUPER').AsString;
      Result[iValor].Valor :=
        oConsulta.FieldByName('VALUE_USUPER').AsString;
      Inc(iValor);
      oConsulta.Next;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

procedure TRepositorioAppParamUniDAC.GuardarValores(
  const AUsuarioGrupo, AFormulario: string;
  const AValores: TValoresPerfilAppParam);
var
  oConsulta: TUniQuery;
  Valor: TValorPerfilAppParam;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := FConexion;
    oConsulta.SQL.Text :=
      'CALL PRC_SETPERFILFORMULARIO(' +
      ':USUARIO_GRUPO, :FORMULARIO, :SUBCLAVE, :VALOR)';
    for Valor in AValores do
    begin
      oConsulta.ParamByName('USUARIO_GRUPO').AsString :=
        AUsuarioGrupo;
      oConsulta.ParamByName('FORMULARIO').AsString := AFormulario;
      oConsulta.ParamByName('SUBCLAVE').AsString := Valor.Subclave;
      oConsulta.ParamByName('VALOR').AsString := Valor.Valor;
      oConsulta.Execute;
    end;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function CrearRepositorioAppParamUniDAC(
  AConexion: TUniConnection
): IRepositorioAppParam;
begin
  Result := TRepositorioAppParamUniDAC.Create(AConexion);
end;

function LeerTemporadaDefectoUniDAC(AConexion: TUniConnection;
  const AUsuario, AGrupo: string): string;
var
  Valor: TValorPerfilAppParam;
begin
  Result := '';
  for Valor in CrearRepositorioAppParamUniDAC(AConexion).CargarValores(
    AUsuario, AGrupo, 'frmMtoAppParam') do
    if SameText(Valor.Subclave, 'appTemporadaDefecto') then
      Result := Valor.Valor;
end;

end.
