{******************************************************************************}
{  Módulo: inLibDireccionesCliente. Tipo: Librería. Fecha: 24/12/2026          }
{  Autor: Alejandro Laorden Hidalgo                                            }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción: Dirección de envío de un cliente y sus comprobaciones.         }
{******************************************************************************}
unit inLibDireccionesCliente;

interface

type
  TCampoDireccion = (cdNombre, cdDestinatario, cdMovil, cdDireccion1,
    cdDireccion2, cdCodigoPostal, cdPoblacion, cdProvincia, cdPais);

  TDireccionCliente = record
    // Cero en el domicilio fiscal y en las que aún no se han guardado.
    Id: Int64;
    Nombre, Destinatario, Movil, Direccion1, Direccion2: string;
    CodigoPostal, Poblacion, Provincia, CodigoPais, Pais: string;
    Preferente: Boolean;
    function ComoTextos: TArray<string>;
    procedure DesdeTextos(const ATextos: TArray<string>);
    // Vacío si es válida. ACampo dice cuál hay que corregir.
    function Error(out ACampo: TCampoDireccion): string;
  end;

const
  // Longitud de cada columna de fza_clientes_direcciones.
  LONGITUDES_DIRECCION: array[0..8] of Integer =
    (100, 200, 40, 200, 200, 15, 200, 200, 150);

implementation

uses
  System.SysUtils, inLibMsgVentas;

function TDireccionCliente.ComoTextos: TArray<string>;
begin
  Result := [Nombre, Destinatario, Movil, Direccion1, Direccion2,
    CodigoPostal, Poblacion, Provincia, Pais];
end;

procedure TDireccionCliente.DesdeTextos(const ATextos: TArray<string>);
begin
  Nombre := Trim(ATextos[Ord(cdNombre)]);
  Destinatario := Trim(ATextos[Ord(cdDestinatario)]);
  Movil := Trim(ATextos[Ord(cdMovil)]);
  Direccion1 := Trim(ATextos[Ord(cdDireccion1)]);
  Direccion2 := Trim(ATextos[Ord(cdDireccion2)]);
  CodigoPostal := Trim(ATextos[Ord(cdCodigoPostal)]);
  Poblacion := Trim(ATextos[Ord(cdPoblacion)]);
  Provincia := Trim(ATextos[Ord(cdProvincia)]);
  Pais := Trim(ATextos[Ord(cdPais)]);
end;

function TDireccionCliente.Error(out ACampo: TCampoDireccion): string;
begin
  Result := '';
  ACampo := cdNombre;
  if Nombre = '' then
    Result := SErrorDireccionSinNombre
  else if Direccion1 = '' then
  begin
    ACampo := cdDireccion1;
    Result := SErrorDireccionSinCalle;
  end
  else if Poblacion = '' then
  begin
    ACampo := cdPoblacion;
    Result := SErrorDireccionSinPoblacion;
  end;
end;

end.
