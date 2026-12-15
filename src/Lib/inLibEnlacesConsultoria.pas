unit inLibEnlacesConsultoria;

interface

uses
  System.Classes, System.Net.HttpClient, System.Net.Mime, System.JSON,
  atScript;

type
  // Una sesión por motor. Las credenciales quedan vinculadas al origen
  // y nunca se devuelven al código del proyecto.
  TWebConsultoria = class(TComponent)
  private
    FCliente: THTTPClient;
    FEnvio: TMultipartFormData;
    FRespuesta: TJSONValue;
    FAmbito, FOrigen: string;
    function Referencia: string;
    function Acceso(out AClave: string): string;
    procedure Recibir(const ARespuesta: IHTTPResponse);
    function Destino(const ARuta: string): string;
  public
    constructor Crear(AMotor: TatCustomScripter; const AAmbito: string);
    destructor Destroy; override;
  published
    procedure Conectar(const AOrigen: string);
    procedure GuardarAcceso(const AUsuario, AClave: string);
    procedure OlvidarAcceso;
    function Usuario: string;
    procedure Credenciales(const ACampoUsuario, ACampoClave: string);
    procedure Preparar;
    procedure Campo(const ANombre, AValor: string);
    function HuellaArchivo(const ARuta: string): string;
    procedure Imagen(const ANombre, ARuta: string);
    procedure Leer(const ARuta: string);
    procedure Enviar(const ARuta: string);
    function Texto(const ARuta: string): string;
    function Cantidad(const ARuta: string): Integer;
  end;

  TBuscadorEnlace = reference to function(
    const AOrigen, ACampoClave, ACampoResultado, ACampoFiltro: string;
    const AClave, AFiltro: Variant): Variant;

  TEnlacesConsultoria = class(TComponent)
  private
    FBuscador: TBuscadorEnlace;
    function BuscarOrigen(const AOrigen, ACampoClave, ACampoResultado,
      ACampoFiltro: string; const AClave, AFiltro: Variant): Variant;
  public
    constructor Crear(AMotor: TatCustomScripter;
      const ABuscador: TBuscadorEnlace);
  published
    function BuscarEn(const AOrigen, ACampoClave: string; AClave: Variant;
      const ACampoResultado: string): Variant;
    function BuscarEnFiltrado(const AOrigen, ACampoClave: string;
      AClave: Variant; const ACampoResultado, ACampoFiltro: string;
      AFiltro: Variant): Variant;
    function EnlazarRegistro(const AOrigen, ACampoClave: string;
      AClave: Variant): Variant;
    function EnlazarRegistroFiltrado(const AOrigen, ACampoClave: string;
      AClave: Variant; const ACampoFiltro: string; AFiltro: Variant): Variant;
    function CampoEnlazado(ARegistro: Variant; const ACampo: string): Variant;
  end;

function LeerCampoEnlazado(const ARegistro: Variant;
  const ACampo: string): Variant;

implementation

uses
  System.SysUtils, System.Variants, System.Rtti, System.TypInfo,
  System.Net.URLClient, System.Hash, System.StrUtils,
  inLibCredencialesConexionWindows, inLibIdiomaConsultoria;

{$I inLibWebConsultoria.inc}

constructor TEnlacesConsultoria.Crear(AMotor: TatCustomScripter;
  const ABuscador: TBuscadorEnlace);
begin
  inherited Create(AMotor);
  FBuscador := ABuscador;
  AMotor.DefineClassByRTTI(TEnlacesConsultoria, '', [mvPublished]);
  AMotor.AddObject('Enlaces', Self);
end;

function TEnlacesConsultoria.BuscarOrigen(const AOrigen, ACampoClave,
  ACampoResultado, ACampoFiltro: string;
  const AClave, AFiltro: Variant): Variant;
begin
  Result := Null;
  if not (VarIsNull(AClave) or VarIsEmpty(AClave)) then
    Result := FBuscador(AOrigen, ACampoClave, ACampoResultado, ACampoFiltro,
      AClave, AFiltro);
end;

function TEnlacesConsultoria.BuscarEn(const AOrigen, ACampoClave: string;
  AClave: Variant; const ACampoResultado: string): Variant;
begin
  Result := BuscarEnFiltrado(AOrigen, ACampoClave, AClave, ACampoResultado,
    '', Null);
end;

function TEnlacesConsultoria.BuscarEnFiltrado(const AOrigen,
  ACampoClave: string; AClave: Variant; const ACampoResultado,
  ACampoFiltro: string; AFiltro: Variant): Variant;
begin
  if Trim(ACampoResultado) = '' then
    raise EArgumentException.Create(TextoConsultoria(
      'Indica el campo que quieres leer.'));
  Result := BuscarOrigen(AOrigen, ACampoClave, ACampoResultado, ACampoFiltro,
    AClave, AFiltro);
end;

function TEnlacesConsultoria.EnlazarRegistro(const AOrigen,
  ACampoClave: string; AClave: Variant): Variant;
begin
  Result := EnlazarRegistroFiltrado(AOrigen, ACampoClave, AClave, '', Null);
end;

function TEnlacesConsultoria.EnlazarRegistroFiltrado(const AOrigen,
  ACampoClave: string; AClave: Variant; const ACampoFiltro: string;
  AFiltro: Variant): Variant;
begin
  Result := BuscarOrigen(AOrigen, ACampoClave, '', ACampoFiltro, AClave,
    AFiltro);
end;

function TEnlacesConsultoria.CampoEnlazado(ARegistro: Variant;
  const ACampo: string): Variant;
begin
  Result := LeerCampoEnlazado(ARegistro, ACampo);
end;

function LeerCampoEnlazado(const ARegistro: Variant;
  const ACampo: string): Variant;
var
  iCampo, iUltimo: Integer;
begin
  Result := Null;
  if not (VarIsNull(ARegistro) or VarIsEmpty(ARegistro)) then
  begin
    if not VarIsArray(ARegistro) or (VarArrayDimCount(ARegistro) <> 1) then
      raise EArgumentException.Create(TextoConsultoria(
        'Usa un registro devuelto por EnlazarRegistro.'));
    iCampo := VarArrayLowBound(ARegistro, 1);
    iUltimo := VarArrayHighBound(ARegistro, 1);
    while (iCampo < iUltimo) and
      not SameText(VarToStr(ARegistro[iCampo]), ACampo) do
      Inc(iCampo, 2);
    if iCampo >= iUltimo then
      raise EArgumentException.CreateFmt(TextoConsultoria(
        'El campo %s no existe en el registro enlazado.'), [ACampo]);
    Result := ARegistro[iCampo + 1];
  end;
end;

end.
