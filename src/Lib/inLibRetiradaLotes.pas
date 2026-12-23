{******************************************************************************}
{                                                                              }
{  Módulo:       inLibRetiradaLotes                                            }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       13/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:  Validación e identidad de órdenes de retirada de lotes.       }
{******************************************************************************}
unit inLibRetiradaLotes;

interface

uses
  inLibRetiradaLotesIntf;

function ValidarOrdenRetirada(const AOrden: TOrdenRetiradaLotes): string;
function MismaSolicitudRetirada(const A, B: TOrdenRetiradaLotes): Boolean;
function TextoMotivoRetirada(AMotivo: TMotivoRetiradaLote): string;
function CrearIdRetirada: string;
function ReferenciaRetirada(const AOrden: TOrdenRetiradaLotes): string;
function MotivoInicialRetirada(const AOrden: TOrdenRetiradaLotes):
  TMotivoRetiradaLote;

const
  MOTIVOS_BAJA_SIN_LOTE: array[0..3] of TMotivoRetiradaLote =
    (mrlMerma, mrlRotura, mrlRobo, mrlOtro);

implementation

uses
  System.SysUtils, System.Math, System.Generics.Collections,
  inLibMsgRetiradaLotes;

function ReferenciaRetirada(const AOrden: TOrdenRetiradaLotes): string;
begin
  Result := AOrden.Id;
  if not AOrden.EsBajaSinLote and (Length(AOrden.Lineas) > 0) and
     (AOrden.Lineas[0].NumeroMovimiento <> '') then
    Result := 'RL/' + AOrden.Lineas[0].NumeroMovimiento;
end;

function MotivoInicialRetirada(const AOrden: TOrdenRetiradaLotes):
  TMotivoRetiradaLote;
var
  Linea: TLineaRetiradaLote;
  Vencidos, Vigentes: Integer;
begin
  Vencidos := 0;
  Vigentes := 0;
  for Linea in AOrden.Lineas do
    if Linea.FechaCaducidad > 0 then
    begin
      if Trunc(Linea.FechaCaducidad) < Date then
        Inc(Vencidos)
      else
        Inc(Vigentes);
    end;
  Result := mrlOtro;
  if (Vencidos > 0) and (Vencidos = Length(AOrden.Lineas)) then
    Result := mrlCaducidad
  else if (Vigentes > 0) and (Vigentes = Length(AOrden.Lineas)) then
    Result := mrlProximaCaducidad;
end;

function CrearIdRetirada: string;
var
  oId: TGUID;
begin
  CreateGUID(oId);
  Result := Copy(GUIDToString(oId), 2, 36);
end;

function TextoMotivoRetirada(AMotivo: TMotivoRetiradaLote): string;
begin
  case AMotivo of
    mrlCaducidad: Result := SMotivoCaducidadRetirada;
    mrlProximaCaducidad: Result := SMotivoProximaCaducidadRetirada;
    mrlAlerta: Result := SMotivoAlertaRetirada;
    mrlMerma: Result := SMotivoMermaRetirada;
    mrlRotura: Result := SMotivoRoturaRetirada;
    mrlRobo: Result := SMotivoRoboRetirada;
  else
    Result := SMotivoOtroRetirada;
  end;
end;


function ValidarLinea(const ALinea: TLineaRetiradaLote;
  AEsBajaSinLote: Boolean): string;
begin
  Result := '';
  if (Trim(ALinea.CodigoSku) = '') or
     ((Trim(ALinea.Lote) = '') <> AEsBajaSinLote) or
     (Trim(ALinea.CodigoAlmacen) = '') or IsNan(ALinea.Cantidad) or
     IsInfinite(ALinea.Cantidad) or (ALinea.Cantidad < 0.000001) then
    if AEsBajaSinLote then
      Result := SErrorBajaSinLoteLinea
    else
      Result := SErrorRetiradaLinea;
end;

function ValidarOrdenRetirada(const AOrden: TOrdenRetiradaLotes): string;
var
  oClaves: TDictionary<string, Boolean>;
  rLinea: TLineaRetiradaLote;
  sClave: string;
begin
  Result := '';
  if (Trim(AOrden.Empresa) = '') or (Trim(AOrden.Usuario) = '') or
     (Trim(AOrden.Empleado) = '') then
    Result := SErrorRetiradaIdentidad
  else if AOrden.EsBajaSinLote then
  begin
    if (Length(AOrden.Lineas) = 0) or AOrden.EsUrgente or
       (Trim(AOrden.AlmacenDestino) <> '') then
      Result := SErrorBajaSinLoteLinea
    else if not (AOrden.Motivo in [mrlMerma, mrlRotura, mrlRobo, mrlOtro]) then
      Result := SErrorBajaSinLoteMotivo
    else if (AOrden.Motivo = mrlOtro) and
            (Trim(AOrden.Observaciones) = '') then
      Result := SFaltaDetalleBaja;
  end
  else if Length(AOrden.Lineas) = 0 then
    Result := SErrorRetiradaSinLineas;
  oClaves := TDictionary<string, Boolean>.Create;
  try
    for rLinea in AOrden.Lineas do
      if Result = '' then
      begin
        Result := ValidarLinea(rLinea, AOrden.EsBajaSinLote);
        if (Result = '') and (AOrden.Motivo = mrlCaducidad) and
           ((rLinea.FechaCaducidad <= 0) or
            (Trunc(rLinea.FechaCaducidad) >= Date)) then
          Result := Format(SErrorFechaRetirada, [rLinea.Lote]);
        sClave := UpperCase(rLinea.CodigoAlmacen + '|' +
          rLinea.CodigoSku + '|' + rLinea.Lote);
        if oClaves.ContainsKey(sClave) then
          Result := SErrorRetiradaDuplicada
        else
          oClaves.Add(sClave, True);
        if not AOrden.EsBajaSinLote and
           ((Trim(AOrden.AlmacenDestino) = '') or
            SameText(AOrden.AlmacenDestino, rLinea.CodigoAlmacen)) then
          Result := SErrorRetiradaDestino;
      end;
  finally
    FreeAndNil(oClaves);
  end;
end;

function MismaSolicitudRetirada(const A, B: TOrdenRetiradaLotes): Boolean;
var
  iLinea: Integer;
begin
  Result := SameText(A.Empresa, B.Empresa) and
    SameText(A.Usuario, B.Usuario) and
    SameText(A.Empleado, B.Empleado) and
    (A.Motivo = B.Motivo) and
    (Trim(A.Observaciones) = Trim(B.Observaciones)) and
    (A.EsUrgente = B.EsUrgente) and
    (A.EsBajaSinLote = B.EsBajaSinLote) and
    SameText(A.AlmacenDestino, B.AlmacenDestino) and
    (Length(A.Lineas) = Length(B.Lineas));
  if Result then
    for iLinea := 0 to High(A.Lineas) do
      Result := Result and
        SameText(A.Lineas[iLinea].CodigoSku, B.Lineas[iLinea].CodigoSku) and
        SameText(A.Lineas[iLinea].Lote, B.Lineas[iLinea].Lote) and
        SameText(A.Lineas[iLinea].CodigoAlmacen,
          B.Lineas[iLinea].CodigoAlmacen) and
        SameValue(A.Lineas[iLinea].Cantidad, B.Lineas[iLinea].Cantidad,
          0.0000001);
end;

end.
