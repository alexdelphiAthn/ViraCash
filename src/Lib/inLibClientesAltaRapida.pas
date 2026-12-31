{******************************************************************************}
{                                                                              }
{  Módulo:       inLibClientesAltaRapida                                       }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       28/09/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Validación de los datos básicos del alta rápida de clientes.             }
{******************************************************************************}
unit inLibClientesAltaRapida;

interface

uses
  inLibClientesPersistenciaIntf, inLibFacturacionTicketPersistenciaIntf,
  inLibPermisosIntf, inLibParametrosIntf;

function TarifaPropiaClienteNuevo(const AApp: IParametrosAplicacion;
  const ATarifaCaja: string): string;

function ErrorDatosAltaRapidaCliente(
  const ADatos: TDatosAltaRapidaCliente): string;
function ErrorNifCliente(const ANif, ACodigoPais, ANombrePais,
  APrefijoIVA: string; AExigirNifIVA: Boolean): string;
function ProponerTipoIdentificacionCliente(
  const ANif, ACodigoPais, ANombrePais, AIso2, ATipoActual: string;
  AEsUE: Boolean): string;
function PuedeAltaRapidaCliente(
  const APermisos: IPermisosAplicacion): Boolean;
function ErrorClienteFacturarTicket(
  const ACliente: TClienteFacturacionTicket): string;

implementation

uses
  System.SysUtils, System.StrUtils, System.RegularExpressions, inLibDocumentoFiscal,
  inLibMsgVentas, inLibMsgFacturas;

resourcestring
  SErrorNifIvaClienteFormato = 'Introduzca un NIF-IVA válido con prefijo %s.';

function TarifaPropiaClienteNuevo(const AApp: IParametrosAplicacion;
  const ATarifaCaja: string): string;
begin
  // No convertir la tarifa de caja en un pacto con el cliente.
  // Sin tarifa propia, la venta aplicará la mayorista vigente.
  Result := ATarifaCaja;
  if Assigned(AApp) and
    (Trim(AApp.GetString(PARAMETRO_TARIFA_VENTA_MAYOR)) <> '') then
    Result := '';
end;

function FormatoNifIva(const APrefijo: string): string;
begin
  Result := '';
  case IndexStr(APrefijo, [
    'AT','BE','BG','CY','CZ','DE','DK','EE','EL','FI','FR','HR','HU',
    'IE','IT','LT','LU','LV','MT','NL','PL','PT','RO','SE','SI','SK','XI'
  ]) of
    0: Result := 'U[0-9]{8}';
    1: Result := '[01][0-9]{9}';
    2: Result := '[0-9]{9,10}';
    3: Result := '[0-9]{8}[A-Z]';
    4: Result := '[0-9]{8,10}';
    5, 7, 8, 21: Result := '[0-9]{9}';
    6, 9, 12, 16, 18, 24: Result := '[0-9]{8}';
    10: Result := '[0-9A-HJ-NP-Z]{2}[0-9]{9}';
    11, 14, 17: Result := '[0-9]{11}';
    13: Result := '([0-9]{7}[A-Z]{1,2}|[0-9][A-Z+*][0-9]{5}[A-Z])';
    15: Result := '([0-9]{9}|[0-9]{12})';
    19: Result := '[0-9]{9}B[0-9]{2}';
    20, 25: Result := '[0-9]{10}';
    22: Result := '[0-9]{2,10}';
    23: Result := '[0-9]{12}';
    26: Result := '([0-9]{9}|[0-9]{12}|(GD|HA)[0-9]{3})';
  end;
end;

function NifIvaClienteValido(const ANif, APrefijo: string): Boolean;
var
  Documento, Formato, Numero: string;
  ClaveFrancesa: Integer;
begin
  Documento := LimpiarDocumentoFiscal(ANif);
  Formato := FormatoNifIva(APrefijo);
  Result := (Formato <> '') and
    TRegEx.IsMatch(Documento, '^' + APrefijo + Formato + '$');
  if Result and (APrefijo = 'FR') and
     TryStrToInt(Copy(Documento, 3, 2), ClaveFrancesa) then
  begin
    Numero := Copy(Documento, 5, 9);
    Result := ClaveFrancesa = (12 + 3 * (StrToInt(Numero) mod 97)) mod 97;
  end;
end;

function ErrorNifCliente(const ANif, ACodigoPais, ANombrePais,
  APrefijoIVA: string; AExigirNifIVA: Boolean): string;
var
  Prefijo: string;
begin
  Result := '';
  if PaisEsEspana(ACodigoPais, ANombrePais) then
  begin
    if (Trim(ANif) <> '') and not DocumentoFiscalValido(ANif) then
      Result := MensajeDocumentoFiscalInvalido(ANif);
  end
  else if AExigirNifIVA then
  begin
    Prefijo := UpperCase(Trim(APrefijoIVA));
    if Prefijo = 'GR' then
      Prefijo := 'EL';
    if not NifIvaClienteValido(ANif, Prefijo) then
      Result := Format(SErrorNifIvaClienteFormato, [Prefijo]);
  end;
end;

function ErrorDatosAltaRapidaCliente(
  const ADatos: TDatosAltaRapidaCliente): string;
begin
  Result := '';
  if Trim(ADatos.RazonSocial) = '' then
    Result := SErrorRazonSocialAltaRapidaCliente
  else if (Trim(ADatos.Pais.Codigo) = '') or
          (Trim(ADatos.Pais.Nombre) = '') then
    Result := SErrorPaisAltaRapidaCliente
  else if (Trim(ADatos.Nif) = '') and
          (ADatos.Pais.EsUE or PaisEsEspana(ADatos.Pais.Codigo,
            ADatos.Pais.Nombre)) then
    Result := SErrorNifAltaRapidaCliente
  else if ADatos.ComprobarNif then
    Result := ErrorNifCliente(ADatos.Nif, ADatos.Pais.Codigo,
      ADatos.Pais.Nombre, ADatos.Pais.ISO2,
      (ADatos.TipoIdentificacion = '02') or
      (ADatos.Pais.EsUE and (ADatos.TipoIdentificacion = '') and
       (Trim(ADatos.Nif) <> '')));
end;

function ProponerTipoIdentificacionCliente(
  const ANif, ACodigoPais, ANombrePais, AIso2, ATipoActual: string;
  AEsUE: Boolean): string;
var
  Prefijo: string;
begin
  Result := Trim(ATipoActual);
  if Trim(ANif) = '' then
    Result := ''
  else if (Result = '') and not PaisEsEspana(ACodigoPais, ANombrePais) then
  begin
    Prefijo := UpperCase(Trim(AIso2));
    if Prefijo = 'GR' then
      Prefijo := 'EL';
    if AEsUE and NifIvaClienteValido(ANif, Prefijo) then
      Result := '02'
    else if SameText(Prefijo, 'US') and
       TRegEx.IsMatch(Trim(ANif), '^[0-9]{2}-[0-9]{7}$') then
      Result := '04';
  end;
end;

function PuedeAltaRapidaCliente(
  const APermisos: IPermisosAplicacion): Boolean;
begin
  Result := Assigned(APermisos);
  if Result then
    Result := APermisos.TienePermiso(
      CodigoPermisoMto('Clientes', apmInsertar), paPermitir);
end;

function ErrorClienteFacturarTicket(
  const ACliente: TClienteFacturacionTicket): string;
begin
  Result := '';
  if not ACliente.Existe then
    Result := SErrorClienteFacturarTicketNoExiste
  else if Trim(ACliente.RazonSocial) = '' then
    Result := SErrorRazonSocialFacturarTicketObligatoria
  else if PaisEsEspana(ACliente.CodigoPais, ACliente.NombrePais) then
  begin
    if not DocumentoFiscalValido(ACliente.Nif) then
      Result := SErrorDocumentoFiscalFacturarTicketNoValido +
        MensajeDocumentoFiscalInvalido(ACliente.Nif);
  end
  else if Trim(ACliente.Nif) = '' then
    Result := Format(SErrorNifIvaClienteExtranjero, [ACliente.CodigoPais])
  else
    Result := ErrorNifCliente(ACliente.Nif, ACliente.CodigoPais,
      ACliente.NombrePais, ACliente.ISO2,
      ACliente.EsIntracomunitario or (ACliente.TipoIdentificacion = '02') or
      (ACliente.EsUE and (ACliente.TipoIdentificacion = '')));
end;

end.
