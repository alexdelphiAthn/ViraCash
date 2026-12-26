{******************************************************************************}
{                                                                              }
{  Módulo:       inLibLineaComandos                                            }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       23/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{                                                                              }
{  Descripción:                                                                }
{    Funciones comunes para leer y normalizar la línea de comandos.            }
{******************************************************************************}
unit inLibLineaComandos;

interface

uses
  System.SysUtils;

function ObtenerParametrosLineaComandos: TArray<string>;
function NormalizarConmutador(const AParametro: string): string;
// El nombre de un perfil .ini o su ruta completa. Una ruta a medias no
// vale: dependería de la carpeta en la que arranque el proceso.
function EsParametroPerfilValido(const AParametro: string): Boolean;
function ObtenerValorConmutador(
  const AParametros: TArray<string>;
  const ANombre: string): string;

implementation

uses
  System.IOUtils;

function ObtenerParametrosLineaComandos: TArray<string>;
var
  iIndice: Integer;
begin
  SetLength(Result, ParamCount);
  for iIndice := 1 to ParamCount do
  begin
    Result[iIndice - 1] := ParamStr(iIndice);
  end;
end;

function NormalizarConmutador(const AParametro: string): string;
begin
  Result := Trim(AParametro);
  while (Result <> '') and
        CharInSet(Result[1], ['/', '-']) do
  begin
    Delete(Result, 1, 1);
  end;
end;

function EsRutaCompleta(const ARuta: string): Boolean;
begin
  Result := (Length(ARuta) > 3) and
            (ARuta.StartsWith('\\') or
             (CharInSet(ARuta[1], ['A'..'Z', 'a'..'z']) and
              (Copy(ARuta, 2, 2) = ':\')));
end;

function EsParametroPerfilValido(const AParametro: string): Boolean;
var
  sParametro: string;
begin
  sParametro := Trim(AParametro);
  Result := (sParametro <> '') and
            not CharInSet(sParametro[1], ['/', '-']) and
            TPath.HasValidPathChars(sParametro, False) and
            (SameText(ExtractFileName(sParametro), sParametro) or
             EsRutaCompleta(sParametro)) and
            SameText(ExtractFileExt(sParametro), '.ini');
end;

function ObtenerValorConmutador(
  const AParametros: TArray<string>;
  const ANombre: string): string;
var
  iIndice: Integer;
  sNombre: string;
begin
  Result := '';
  sNombre := NormalizarConmutador(ANombre);
  iIndice := 0;
  while (Result = '') and (iIndice < High(AParametros)) do
  begin
    if SameText(
         NormalizarConmutador(AParametros[iIndice]),
         sNombre) then
    begin
      Result := Trim(AParametros[iIndice + 1]);
    end;
    Inc(iIndice);
  end;
end;

end.
