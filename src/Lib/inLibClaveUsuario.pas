{******************************************************************************}
{                                                                              }
{  Módulo:       inLibClaveUsuario                                             }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       25/12/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Cómo se guarda y se comprueba la clave de los usuarios del programa       }
{    (FZ-ISSUE-2537). El valor guardado lleva una sal propia de cada usuario   }
{    y un cálculo lento (PBKDF2-HMAC-SHA256), con este formato:                }
{      VC1$<iteraciones>$<sal en Base64>$<resumen en Base64>                   }
{    El cálculo parte del resumen MD5 que se guardaba antes, no de la clave:   }
{    así se protegen de una vez las claves que ya había, sin esperar a que     }
{    cada usuario vuelva a entrar. El servidor de Control U hace la misma      }
{    cuenta en servidor_php\privado\autenticacion.php: si cambia aquí, tiene   }
{    que cambiar allí.                                                         }
{******************************************************************************}
unit inLibClaveUsuario;

interface

uses
  System.SysUtils;

const
  PREFIJO_CLAVE_USUARIO = 'VC1$';
  ITERACIONES_CLAVE_USUARIO = 600000;

type
  EClaveUsuario = class(Exception);

// Resumen que se guardaba antes (MD5 en hexadecimal). Cambiaba por «?» lo
// que no es ASCII: «Árbol» y «Órbol» daban el mismo. Solo sirve para
// reconocer las claves que ya estaban guardadas así.
function ResumenAntiguoClaveUsuario(const AClave: string): string;
// True si AGuardada es uno de esos resúmenes antiguos.
function EsResumenAntiguoClaveUsuario(const AGuardada: string): Boolean;
// True si AGuardada ya lleva sal y cálculo lento.
function EsClaveUsuarioProtegida(const AGuardada: string): Boolean;
// Valor que se guarda para una clave: sal nueva y cálculo lento.
function ProtegerClaveUsuario(const AClave: string): string;
// Lo mismo cuando solo se tiene el resumen antiguo que había guardado.
function ProtegerResumenAntiguo(const AResumen: string): string;
// True si AClave es la de AGuardada, esté protegida o sea antigua. Una clave
// vacía no coincide con nada.
function ClaveUsuarioCoincide(const AClave, AGuardada: string): Boolean;
// Igual, cuando de la clave solo se conoce su resumen antiguo.
function ResumenAntiguoCoincide(const AResumen, AGuardada: string): Boolean;
// True si conviene volver a guardarla: es antigua o se calculó con menos
// iteraciones que las actuales.
function ClaveUsuarioDebeRenovarse(const AGuardada: string): Boolean;
// Valor renovado de una clave que coincide con AGuardada. Conserva el resumen
// con el que coincide: si la guardada no distinguía tildes, quien la teclee
// con otra tilde no la cambia sin querer.
function ClaveUsuarioRenovada(const AClave, AGuardada: string): string;

implementation

uses
  Winapi.Windows, System.Hash, System.NetEncoding, inLibWin, inLibMsgConfiguracion;

const
  LONGITUD_SAL = 16;
  LONGITUD_RESUMEN = 32;
  LONGITUD_RESUMEN_ANTIGUO = 32;
  ITERACIONES_MINIMAS = 10000;
  ITERACIONES_MAXIMAS = 10000000;
  ALGORITMO_SHA256 = 'SHA256';
  CON_HMAC = $00000008;
  GENERADOR_DEL_SISTEMA = $00000002;

type
  TPartesClave = record
    Iteraciones: Integer;
    Sal: TBytes;
    Resumen: TBytes;
  end;

function BCryptOpenAlgorithmProvider(out AAlgoritmo: Pointer;
  AId, AImplementacion: PWideChar; AOpciones: ULONG): Integer; stdcall;
  external 'bcrypt.dll';
function BCryptCloseAlgorithmProvider(AAlgoritmo: Pointer;
  AOpciones: ULONG): Integer; stdcall; external 'bcrypt.dll';
function BCryptDeriveKeyPBKDF2(AAlgoritmo: Pointer; AClave: PByte;
  ALongitudClave: ULONG; ASal: PByte; ALongitudSal: ULONG;
  AIteraciones: UInt64; ADestino: PByte; ALongitudDestino: ULONG;
  AOpciones: ULONG): Integer; stdcall; external 'bcrypt.dll';
function BCryptGenRandom(AAlgoritmo: Pointer; ADestino: PByte;
  ALongitud: ULONG; AOpciones: ULONG): Integer; stdcall;
  external 'bcrypt.dll';

procedure Exigir(ACodigo: Integer);
begin
  if ACodigo < 0 then
    raise EClaveUsuario.CreateFmt(SErrorCalculoClaveUsuario, [ACodigo]);
end;

function Base64: TBase64Encoding;
begin
  // Sin saltos de línea: el valor va en una sola columna.
  Result := TBase64Encoding.Create(0);
end;

function ABase64(const ADatos: TBytes): string;
var
  oBase64: TBase64Encoding;
begin
  oBase64 := Base64;
  try
    Result := oBase64.EncodeBytesToString(ADatos);
  finally
    oBase64.Free;
  end;
end;

function DeBase64(const ATexto: string): TBytes;
var
  oBase64: TBase64Encoding;
begin
  oBase64 := Base64;
  try
    Result := oBase64.DecodeStringToBytes(ATexto);
  finally
    oBase64.Free;
  end;
end;

function SalNueva: TBytes;
begin
  SetLength(Result, LONGITUD_SAL);
  Exigir(BCryptGenRandom(nil, @Result[0], LONGITUD_SAL,
    GENERADOR_DEL_SISTEMA));
end;

function CalculoLento(const AResumenAntiguo: string; const ASal: TBytes;
  AIteraciones, ALongitud: Integer): TBytes;
var
  aEntrada: TBytes;
  pAlgoritmo: Pointer;
begin
  // El resumen antiguo se guardaba en mayúsculas.
  aEntrada := TEncoding.ASCII.GetBytes(UpperCase(AResumenAntiguo));
  SetLength(Result, ALongitud);
  Exigir(BCryptOpenAlgorithmProvider(pAlgoritmo, ALGORITMO_SHA256, nil,
    CON_HMAC));
  try
    Exigir(BCryptDeriveKeyPBKDF2(pAlgoritmo, @aEntrada[0], Length(aEntrada),
      @ASal[0], Length(ASal), AIteraciones, @Result[0], ALongitud, 0));
  finally
    BCryptCloseAlgorithmProvider(pAlgoritmo, 0);
  end;
end;

function MismosBytes(const APrimero, ASegundo: TBytes): Boolean;
var
  iDiferencia: Byte;
  i: Integer;
begin
  // Recorre siempre todo: el tiempo no dice dónde está la diferencia.
  Result := Length(APrimero) = Length(ASegundo);
  if Result then
  begin
    iDiferencia := 0;
    for i := 0 to High(APrimero) do
      iDiferencia := iDiferencia or (APrimero[i] xor ASegundo[i]);
    Result := iDiferencia = 0;
  end;
end;

// False si AGuardada no tiene el formato o trae valores fuera de rango.
function LeerPartes(const AGuardada: string;
  out APartes: TPartesClave): Boolean;
var
  aTrozos: TArray<string>;
begin
  APartes := Default(TPartesClave);
  Result := False;
  if AGuardada.StartsWith(PREFIJO_CLAVE_USUARIO) then
  begin
    aTrozos := AGuardada.Substring(Length(PREFIJO_CLAVE_USUARIO)).Split(['$']);
    if (Length(aTrozos) = 3) and
       TryStrToInt(aTrozos[0], APartes.Iteraciones) and
       (APartes.Iteraciones >= ITERACIONES_MINIMAS) and
       (APartes.Iteraciones <= ITERACIONES_MAXIMAS) then
    begin
      try
        APartes.Sal := DeBase64(aTrozos[1]);
        APartes.Resumen := DeBase64(aTrozos[2]);
        Result := (Length(APartes.Sal) >= LONGITUD_SAL) and
          (Length(APartes.Resumen) = LONGITUD_RESUMEN);
      except
        // Un Base64 mal formado es un valor guardado que no vale.
        on EEncodingError do
          Result := False;
        on EConvertError do
          Result := False;
      end;
    end;
  end;
end;

function ResumenAntiguoClaveUsuario(const AClave: string): string;
begin
  Result := sMD5(AClave);
end;

// MD5 de la clave entera, en UTF-8: es la entrada del cálculo lento.
function ResumenClaveUsuario(const AClave: string): string;
begin
  Result := UpperCase(THashMD5.GetHashString(AClave));
end;

function EsResumenAntiguoClaveUsuario(const AGuardada: string): Boolean;
var
  c: Char;
begin
  Result := Length(AGuardada) = LONGITUD_RESUMEN_ANTIGUO;
  if Result then
    for c in AGuardada do
      Result := Result and CharInSet(c, ['0'..'9', 'A'..'F', 'a'..'f']);
end;

function EsClaveUsuarioProtegida(const AGuardada: string): Boolean;
var
  rPartes: TPartesClave;
begin
  Result := LeerPartes(AGuardada, rPartes);
end;

function ProtegerResumenAntiguo(const AResumen: string): string;
var
  aSal: TBytes;
begin
  if not EsResumenAntiguoClaveUsuario(AResumen) then
    raise EArgumentException.Create('AResumen');
  aSal := SalNueva;
  Result := PREFIJO_CLAVE_USUARIO +
    IntToStr(ITERACIONES_CLAVE_USUARIO) + '$' + ABase64(aSal) + '$' +
    ABase64(CalculoLento(AResumen, aSal, ITERACIONES_CLAVE_USUARIO,
      LONGITUD_RESUMEN));
end;

function ProtegerClaveUsuario(const AClave: string): string;
begin
  if AClave = '' then
    raise EArgumentException.Create('AClave');
  Result := ProtegerResumenAntiguo(ResumenClaveUsuario(AClave));
end;

function ResumenAntiguoCoincide(const AResumen, AGuardada: string): Boolean;
var
  rPartes: TPartesClave;
begin
  Result := False;
  if EsResumenAntiguoClaveUsuario(AResumen) then
  begin
    if LeerPartes(AGuardada, rPartes) then
      Result := MismosBytes(rPartes.Resumen, CalculoLento(AResumen,
        rPartes.Sal, rPartes.Iteraciones, Length(rPartes.Resumen)))
    else if EsResumenAntiguoClaveUsuario(AGuardada) then
      Result := SameText(AResumen, AGuardada);
  end;
end;

// Resumen de la clave que coincide con la guardada, o vacío si ninguno: el de
// la clave entera o, en las que se guardaron antes, el que cambia por «?».
function ResumenQueCoincide(const AClave, AGuardada: string): string;
var
  sAntiguo: string;
begin
  Result := '';
  if (AClave <> '') and (AGuardada <> '') then
  begin
    Result := ResumenClaveUsuario(AClave);
    if not ResumenAntiguoCoincide(Result, AGuardada) then
    begin
      sAntiguo := ResumenAntiguoClaveUsuario(AClave);
      if (sAntiguo <> Result) and
         ResumenAntiguoCoincide(sAntiguo, AGuardada) then
        Result := sAntiguo
      else
        Result := '';
    end;
  end;
end;

function ClaveUsuarioCoincide(const AClave, AGuardada: string): Boolean;
begin
  Result := ResumenQueCoincide(AClave, AGuardada) <> '';
end;

function ClaveUsuarioRenovada(const AClave, AGuardada: string): string;
begin
  Result := ProtegerResumenAntiguo(ResumenQueCoincide(AClave, AGuardada));
end;

function ClaveUsuarioDebeRenovarse(const AGuardada: string): Boolean;
var
  rPartes: TPartesClave;
begin
  if LeerPartes(AGuardada, rPartes) then
    Result := rPartes.Iteraciones < ITERACIONES_CLAVE_USUARIO
  else
    Result := EsResumenAntiguoClaveUsuario(AGuardada);
end;

end.
