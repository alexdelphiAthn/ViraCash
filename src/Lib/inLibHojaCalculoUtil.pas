{******************************************************************************}
{                                                                              }
{  Módulo:       inLibHojaCalculoUtil                                          }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       25/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Helpers puros de hoja de cálculo, sin dependencia de DevExpress. Se       }
{    reutilizan desde los adaptadores y los exportadores. Portados de          }
{    inLibDevExcel (GetRef, ColToLetras, SepFormula).                          }
{    Fase 0 del refactor (ver desacoplar_excel_hojacalculo.md).                }
{******************************************************************************}
unit inLibHojaCalculoUtil;

interface

// Convierte un índice de columna (base 0) a letras estilo Excel (0 -> 'A').
function ColumnaALetras(ACol: Integer): string;
// Referencia A1 de una celda (base 0). AAbsoluta antepone '$'.
function ReferenciaCelda(AFila, ACol: Integer;
                         AAbsoluta: Boolean = False): string;
// Lee una referencia A1 de una celda. Devuelve fila y columna en base 1.
function LeerReferenciaA1(const AReferencia: string;
  out AFila, AColumna: Integer): Boolean;
// Separador de argumentos de fórmula según el locale (coma decimal -> ';').
function SeparadorFormula: string;
// FZ-ISSUE-2380 y 2713. Quita los decimales opcionales si el valor
// mostrado es entero. Conserva los decimales obligatorios y el valor.
function FormatoSinComaSuelta(const AFormato: string;
  AValor: Double): string;

implementation

uses
  System.SysUtils, System.Math, System.RegularExpressions;

function FormatoSinComaSuelta(const AFormato: string;
  AValor: Double): string;
var
  oDecimales: TMatch;
begin
  Result := AFormato;
  oDecimales := TRegEx.Match(AFormato, '\.(#+)(?![0#])');
  if oDecimales.Success and
     (Frac(SimpleRoundTo(AValor, -oDecimales.Groups[1].Length)) = 0) then
    Result := TRegEx.Replace(AFormato, '\.#+(?![0#])', '');
end;

function ColumnaALetras(ACol: Integer): string;
begin
  Result := '';
  repeat
    Result := Chr(Ord('A') + (ACol mod 26)) + Result;
    ACol := ACol div 26 - 1;
  until ACol < 0;
end;

function ReferenciaCelda(AFila, ACol: Integer;
                         AAbsoluta: Boolean = False): string;
var
  sColumna: string;
begin
  sColumna := ColumnaALetras(ACol);
  if AAbsoluta then
    Result := '$' + sColumna + '$' + IntToStr(AFila + 1)
  else
    Result := sColumna + IntToStr(AFila + 1);
end;

function LeerReferenciaA1(const AReferencia: string;
  out AFila, AColumna: Integer): Boolean;
var
  sReferencia: string;
  i, iInicioFila: Integer;
begin
  AFila := 0;
  AColumna := 0;
  sReferencia := UpperCase(Trim(AReferencia));
  i := 1;
  if (i <= Length(sReferencia)) and (sReferencia[i] = '$') then
    Inc(i);
  while (i <= Length(sReferencia)) and (AColumna <= 16384) and
    CharInSet(sReferencia[i], ['A'..'Z']) do
  begin
    AColumna := AColumna * 26 + Ord(sReferencia[i]) - Ord('A') + 1;
    Inc(i);
  end;
  if (i <= Length(sReferencia)) and (sReferencia[i] = '$') then
    Inc(i);
  iInicioFila := i;
  while (i <= Length(sReferencia)) and
    CharInSet(sReferencia[i], ['0'..'9']) do
    Inc(i);
  Result := (AColumna >= 1) and (AColumna <= 16384) and
    (i > iInicioFila) and (i > Length(sReferencia)) and
    TryStrToInt(Copy(sReferencia, iInicioFila, i - iInicioFila), AFila) and
    (AFila >= 1) and (AFila <= 1048576);
end;

function SeparadorFormula: string;
begin
  // Con coma decimal (España) el separador de argumentos es ';'. Emitir ','
  // haría que dxSpreadSheet interprete SUM(A1,A2) como el rango SUM(A1:A2).
  if FormatSettings.DecimalSeparator = ',' then
    Result := ';'
  else
    Result := ',';
end;

end.
