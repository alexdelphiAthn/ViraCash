unit inLibTextosProyecto;

interface

uses
  System.Classes, System.JSON, atScript;

type
  TTextosProyecto = class(TComponent)
  private
    FArchivos: TJSONObject;
  public
    constructor Crear(Motor: TatCustomScripter; Archivos: TJSONObject);
  published
    function Idioma: string;
    function Texto(const Clave, Predeterminado: string): string;
  end;

function IdiomaProyecto: string;
function RotuloProyecto(const AProyecto, ATexto: string): string;
procedure TraducirRotulos(const AProyecto: string; ARotulos: TStrings);

implementation

uses
  System.TypInfo, System.Rtti, System.SysUtils, inLibTraduccionesIntf,
  inLibTraducciones, inLibLiteralesProyecto;

function IdiomaProyecto: string;
var
  Servicio: IServicioTraducciones;
begin
  Servicio := ResolverServicioTraducciones(nil);
  Result := IDIOMA_ESPANOL;
  if Assigned(Servicio) then
    Result := Servicio.Idioma;
end;

function RotuloProyecto(const AProyecto, ATexto: string): string;
var
  Archivos: TJSONValue;
  Idioma: string;
begin
  Result := ATexto;
  Idioma := IdiomaProyecto;
  if (Idioma <> IDIOMA_ESPANOL) and AProyecto.Contains(PrefijoLiteral) then
  begin
    Archivos := TJSONObject.ParseJSONValue(AProyecto);
    try
      if Archivos is TJSONObject then
        Result := TraducirLiteral(CatalogoProyecto(TJSONObject(Archivos)),
          ATexto, Idioma);
    finally
      Archivos.Free;
    end;
  end;
end;

procedure TraducirRotulos(const AProyecto: string; ARotulos: TStrings);
var
  Archivos: TJSONValue;
  Catalogo: TJSONObject;
  Idioma: string;
  I: Integer;
begin
  Idioma := IdiomaProyecto;
  if (Idioma <> IDIOMA_ESPANOL) and AProyecto.Contains(PrefijoLiteral) then
  begin
    Archivos := TJSONObject.ParseJSONValue(AProyecto);
    try
      if Archivos is TJSONObject then
      begin
        Catalogo := CatalogoProyecto(TJSONObject(Archivos));
        for I := 0 to ARotulos.Count - 1 do
          if ARotulos.Names[I] <> '' then
            ARotulos.ValueFromIndex[I] := TraducirLiteral(Catalogo,
              ARotulos.ValueFromIndex[I], Idioma);
      end;
    finally
      Archivos.Free;
    end;
  end;
end;

constructor TTextosProyecto.Crear(Motor: TatCustomScripter;
  Archivos: TJSONObject);
begin
  inherited Create(Motor);
  FArchivos := Archivos;
  Motor.DefineClassByRTTI(TTextosProyecto, '', [mvPublished]);
  Motor.AddObject('Idiomas', Self);
end;

function TTextosProyecto.Idioma: string;
var
  Servicio: IServicioTraducciones;
begin
  Servicio := ResolverServicioTraducciones(Owner);
  Result := IDIOMA_ESPANOL;
  if Assigned(Servicio) then Result := Servicio.Idioma;
end;

function TTextosProyecto.Texto(const Clave, Predeterminado: string): string;
var
  Catalogo: TJSONObject;
  Fila: TJSONValue;
  Valor: string;
begin
  Result := Predeterminado;
  Catalogo := CatalogoProyecto(FArchivos);
  if Assigned(Catalogo) then
  begin
    Fila := Catalogo.GetValue(Clave);
    Valor := TextoFila(Fila, Idioma);
    if Valor = '' then
      Valor := TextoFila(Fila, IDIOMA_ESPANOL);
    if Valor <> '' then
      Result := Valor;
  end;
end;

end.
