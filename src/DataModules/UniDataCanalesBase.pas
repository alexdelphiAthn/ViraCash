unit UniDataCanalesBase;

interface

uses
  System.JSON, Uni, inLibCanalesApi;

type
  TConsultasCanal = class(TDatosCanal)
  private
    function Consulta(const SQL: string;
      const Datos: array of string): TUniQuery;
  public
    BD: TUniConnection;
    Canal: TCanal;
    Id: string;
    function Filas(const SQL: string;
      const Datos: array of string): TJSONArray;
    function Fila(const SQL: string;
      const Datos: array of string): TJSONValue;
    function Ejecutar(const SQL: string;
      const Datos: array of string): Integer;
    procedure Encolar(const Operacion, Clave: string);
    function Cuenta(const Nombre: string): string;
    procedure AbrirCuenta(const Codigo: string);
    destructor Destroy; override;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Collections, Data.DB,
  inLibCanalShopify, inLibCanalAmazon,
  inLibCanalAliExpress;

function TConsultasCanal.Consulta(const SQL: string;
  const Datos: array of string): TUniQuery;
var
  I: Integer;
begin
  Result := TUniQuery.Create(nil);
  try
    Result.Connection := BD;
    Result.SQL.Text := SQL;
    Exigir(Result.Params.Count = Length(Datos), 'PARAMETROS_INCORRECTOS');
    for I := 0 to High(Datos) do
      Result.Params[I].AsWideString := Datos[I];
  except
    Result.Free;
    raise;
  end;
end;

function TConsultasCanal.Ejecutar(const SQL: string;
  const Datos: array of string): Integer;
var
  DatosSQL: TUniQuery;
begin
  DatosSQL := Consulta(SQL, Datos);
  try
    DatosSQL.ExecSQL;
    Result := DatosSQL.RowsAffected;
  finally
    DatosSQL.Free;
  end;
end;

function TConsultasCanal.Filas(const SQL: string;
  const Datos: array of string): TJSONArray;
var
  DatosSQL: TUniQuery;
  Registro: TJSONObject;
  F: TField;
  S: string;
begin
  Result := Guardar(TJSONArray.Create) as TJSONArray;
  DatosSQL := Consulta(SQL, Datos);
  try
    DatosSQL.Open;
    while not DatosSQL.Eof do
    begin
      Registro := TJSONObject.Create;
      Result.AddElement(Registro);
      for F in DatosSQL.Fields do
      begin
        if F.IsNull then
          S := ''
        else if F.DataType in [ftBytes, ftVarBytes, ftBlob] then
          S := TEncoding.UTF8.GetString(F.AsBytes)
        else if F.DataType in [ftFloat, ftBCD, ftFMTBcd, ftCurrency] then
          S := F.AsString.Replace(FormatSettings.DecimalSeparator, '.')
        else
          S := F.AsString;
        Registro.AddPair(F.FieldName.ToUpper, S);
      end;
      DatosSQL.Next;
    end;
  finally
    DatosSQL.Free;
  end;
end;

function TConsultasCanal.Fila(const SQL: string;
  const Datos: array of string): TJSONValue;
var
  R: TJSONArray;
begin
  R := Filas(SQL, Datos);
  Result := nil;
  if R.Count > 0 then
    Result := R.Items[0];
end;

procedure TConsultasCanal.Encolar(const Operacion, Clave: string);
begin
  Ejecutar('CALL PRU_MARKETPLACES_ENCOLAR(:c,:o,:k,5)',
    [Id, Operacion, Clave]);
end;

function TConsultasCanal.Cuenta(const Nombre: string): string;
begin
  Result := Valor(Canal.Cuenta, Nombre);
end;

procedure TConsultasCanal.AbrirCuenta(const Codigo: string);
var
  C: TJSONValue;
  Nombre: string;
begin
  Id := Codigo;
  C := Fila('SELECT c.*,s.*,z.*,a.* FROM fzu_marketplaces_conexiones c ' +
    'LEFT JOIN fzu_marketplaces_shopify s ON s.ID_MPCON_MPSH=c.ID_MPCON ' +
    'LEFT JOIN fzu_marketplaces_amazon z ON z.ID_MPCON_MPAZ=c.ID_MPCON ' +
    'LEFT JOIN fzu_marketplaces_aliexpress a ON a.ID_MPCON_MPAE=c.ID_MPCON ' +
    'WHERE c.ID_MPCON=:c AND c.ESACTIVA_MPCON=''S''', [Id]);
  Nombre := Valor(C, 'CANAL_MPCON');
  if Nombre = 'shopify' then
    Canal := TCanalShopify.Create
  else if Nombre = 'amazon' then
    Canal := TCanalAmazon.Create
  else if Nombre = 'aliexpress' then
    Canal := TCanalAliExpress.Create
  else
    raise ECanal.Create('CANAL_NO_DISPONIBLE');
  Canal.Cuenta := C;
end;

destructor TConsultasCanal.Destroy;
begin
  Canal.Free;
  inherited;
end;

end.
