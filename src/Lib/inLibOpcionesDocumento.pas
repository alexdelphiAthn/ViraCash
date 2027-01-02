{******************************************************************************}
{                                                                              }
{  Módulo:       inLibOpcionesDocumento                                        }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       28/09/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Reglas del diálogo común de creación de documentos: qué serie se          }
{    propone al elegir almacén, cuándo es obligatorio el almacén y la          }
{    validación de las opciones antes de aceptar.                              }
{******************************************************************************}
unit inLibOpcionesDocumento;

interface

uses
  inLibOpcionesDocumentoIntf;

type
  // Una propuesta por alta. Al cambiar de cliente se puede recuperar la
  // serie previa sin perder una elección posterior hecha a mano.
  TPropuestaSerieCliente = record
  private
    FCliente, FAplicada, FAnterior: string;
  public
    function CambiaCliente(const ACodigo: string): Boolean;
    function Seleccionar(const ACodigo, AActual, APropia: string): string;
  end;

function BuscarTipoOpcionesDocumento(
  const ATipos: TTiposOpcionesDocumento; const ACodigo: string;
  out ATipo: TTipoOpcionesDocumento): Boolean;
function ProponerSerieOpcionesDocumento(const ASeries: TArray<string>;
  const ASerieAlmacen: string;
  const ASerieGeneralFactura: string = ''; AEjercicio: Word = 0): string;
function SeriesPedidoDelEjercicio(const ASeries: TArray<string>;
  AEjercicio: Word): TArray<string>;
function AlmacenObligatorioOpcionesDocumento(
  const ATipo: TTipoOpcionesDocumento; AMueveStock: Boolean): Boolean;
function MueveStockOpcionesDocumento(const ATipo: TTipoOpcionesDocumento;
  AMueveStockElegido: Boolean): Boolean;
function CamposDeshabilitadosOpcionesDocumento(
  const AOpciones: TOpcionesDocumento): TCamposOpcionesDocumento;
function AdicionalesDelTipoOpcionesDocumento(
  const AAdicionales: TCamposAdicionalesOpcionesDocumento;
  const ATipo: string): TCamposAdicionalesOpcionesDocumento;
function ValidarOpcionesDocumento(
  const AConfiguracion: TConfiguracionOpcionesDocumento;
  const AOpciones: TOpcionesDocumento; ANumeroAutomatico: Boolean):
  TResultadoValidacionOpcionesDocumento;

implementation

uses
  System.SysUtils, System.StrUtils,
  inLibMsgOpcionesDocumento;

function TPropuestaSerieCliente.CambiaCliente(
  const ACodigo: string): Boolean;
begin
  Result := not SameText(FCliente, ACodigo);
end;

function TPropuestaSerieCliente.Seleccionar(
  const ACodigo, AActual, APropia: string): string;
begin
  Result := AActual;
  if CambiaCliente(ACodigo) or
     ((FAplicada <> '') and SameText(AActual, FAplicada)) or
     ((FAplicada = '') and SameText(AActual, FAnterior)) then
  begin
    if (FAplicada <> '') and SameText(AActual, FAplicada) then
      Result := FAnterior;
    FAnterior := Result;
    FCliente := ACodigo;
    FAplicada := APropia;
    if FAplicada <> '' then
      Result := FAplicada;
  end;
end;

function BuscarTipoOpcionesDocumento(
  const ATipos: TTiposOpcionesDocumento; const ACodigo: string;
  out ATipo: TTipoOpcionesDocumento): Boolean;
var
  iIndice: Integer;
begin
  Result := False;
  ATipo := Default(TTipoOpcionesDocumento);
  iIndice := 0;
  while (not Result) and (iIndice < Length(ATipos)) do
  begin
    if SameText(ATipos[iIndice].Codigo, ACodigo) then
    begin
      ATipo := ATipos[iIndice];
      Result := True;
    end;
    Inc(iIndice);
  end;
end;

// Se reconoce el año completo al principio o al final. Los códigos
// fijos como 2016X no identifican un ejercicio.
function EjercicioDeSerie(const ASerie: string): Integer;
var
  N: Integer;
begin
  N := Length(ASerie);
  Result := 0;
  if (N = 4) or ((N > 4) and CharInSet(ASerie[5], ['.', '-', '/'])) then
    Result := StrToIntDef(Copy(ASerie, 1, 4), 0);
  if ((Result < 1900) or (Result >= 3000)) and (N > 4) and
     CharInSet(ASerie[N - 4], ['.', '-', '/']) then
    Result := StrToIntDef(Copy(ASerie, N - 3, 4), 0);
  if (Result < 1900) or (Result >= 3000) then
    Result := 0;
end;

// La preferencia del emisor ya tiene en cuenta almacén y vigencia.
function ProponerSerieOpcionesDocumento(const ASeries: TArray<string>;
  const ASerieAlmacen, ASerieGeneralFactura: string;
  AEjercicio: Word): string;
var
  Indice: Integer;
begin
  Result := Trim(ASerieGeneralFactura);
  if Result = '' then
    Result := Trim(ASerieAlmacen);
  if (Result = '') and (AEjercicio > 0) then
  begin
    Indice := 0;
    while (Indice < Length(ASeries)) and (Result = '') do
    begin
      if EjercicioDeSerie(ASeries[Indice]) = AEjercicio then
        Result := ASeries[Indice];
      Inc(Indice);
    end;
  end;
  if (Result = '') and (Length(ASeries) > 0) then
    Result := ASeries[0];
end;

function SeriesPedidoDelEjercicio(const ASeries: TArray<string>;
  AEjercicio: Word): TArray<string>;
var
  Serie: string;
  EjercicioSerie: Integer;
begin
  Result := nil;
  for Serie in ASeries do
  begin
    EjercicioSerie := EjercicioDeSerie(Serie);
    if (EjercicioSerie = AEjercicio) or (EjercicioSerie = 0) then
      Result := Result + [Serie];
  end;
end;

// Una factura sin movimientos puede no llevar almacén (empresas de solo
// servicios); el resto de documentos que lo piden lo necesitan.
function AlmacenObligatorioOpcionesDocumento(
  const ATipo: TTipoOpcionesDocumento; AMueveStock: Boolean): Boolean;
begin
  Result := ATipo.AlmacenObligatorio and
    (AMueveStock or (not ATipo.MueveStockOpcional));
end;

function MueveStockOpcionesDocumento(const ATipo: TTipoOpcionesDocumento;
  AMueveStockElegido: Boolean): Boolean;
begin
  Result := AMueveStockElegido or (not ATipo.MueveStockOpcional);
end;

// Un campo propio con valor (o casilla marcada) puede dejar sin uso
// otros: p. ej. añadir a un documento existente no pide serie ni número.
function CamposDeshabilitadosOpcionesDocumento(
  const AOpciones: TOpcionesDocumento): TCamposOpcionesDocumento;
var
  oCampo: TCampoAdicionalOpcionesDocumento;
  bConValor: Boolean;
begin
  Result := [];
  for oCampo in AOpciones.Adicionales do
  begin
    if oCampo.VisibleConTipo(AOpciones.Tipo) then
    begin
      if oCampo.Clase = ccaCasilla then
        bConValor := oCampo.Valor = 'S'
      else
        bConValor := Trim(oCampo.Valor) <> '';
      if bConValor then
        Result := Result + oCampo.DeshabilitaConValor
      else
        Result := Result + oCampo.DeshabilitaSinValor;
    end;
  end;
end;

// Los campos propios que no se piden con el tipo elegido vuelven sin valor,
// para que el llamador no reciba lo que el usuario no ha visto.
function AdicionalesDelTipoOpcionesDocumento(
  const AAdicionales: TCamposAdicionalesOpcionesDocumento;
  const ATipo: string): TCamposAdicionalesOpcionesDocumento;
var
  iIndice: Integer;
begin
  Result := Copy(AAdicionales);
  for iIndice := 0 to High(Result) do
  begin
    if not Result[iIndice].VisibleConTipo(ATipo) then
    begin
      Result[iIndice].Valor := '';
      Result[iIndice].Descripcion := '';
    end;
  end;
end;

function Invalido(ACampo: TCampoOpcionesDocumento;
  const AMensaje: string): TResultadoValidacionOpcionesDocumento;
begin
  Result.EsValido := False;
  Result.Campo := ACampo;
  Result.IndiceAdicional := -1;
  Result.Mensaje := AMensaje;
end;

// Campos propios obligatorios vacíos, los del principio o los del final.
function ValidarAdicionales(const AOpciones: TOpcionesDocumento;
  AlPrincipio: Boolean): TResultadoValidacionOpcionesDocumento;
var
  iIndice: Integer;
  oCampo: TCampoAdicionalOpcionesDocumento;
begin
  Result := Default(TResultadoValidacionOpcionesDocumento);
  Result.EsValido := True;
  iIndice := 0;
  while Result.EsValido and (iIndice < Length(AOpciones.Adicionales)) do
  begin
    oCampo := AOpciones.Adicionales[iIndice];
    if (oCampo.AlPrincipio = AlPrincipio) and oCampo.Obligatorio and
       oCampo.VisibleConTipo(AOpciones.Tipo) and
       (oCampo.Clase <> ccaCasilla) and (Trim(oCampo.Valor) = '') then
    begin
      Result := Invalido(codAdicional, oCampo.MensajeObligatorio);
      Result.IndiceAdicional := iIndice;
      if Result.Mensaje = '' then
        Result.Mensaje := Format(SErrorCampoObligatorioOpcionesDocumento,
          [oCampo.Etiqueta.TrimRight([':', ' '])]);
    end;
    Inc(iIndice);
  end;
end;

function ValidarPrincipales(
  const AConfiguracion: TConfiguracionOpcionesDocumento;
  const AOpciones: TOpcionesDocumento; ANumeroAutomatico: Boolean;
  const APedidos: TCamposOpcionesDocumento):
  TResultadoValidacionOpcionesDocumento;
var
  oTipo: TTipoOpcionesDocumento;
  bTipoValido: Boolean;
  bAlmacenObligatorio: Boolean;
begin
  Result := Default(TResultadoValidacionOpcionesDocumento);
  Result.EsValido := True;
  bTipoValido := BuscarTipoOpcionesDocumento(AConfiguracion.Tipos,
    AOpciones.Tipo, oTipo);
  bAlmacenObligatorio := bTipoValido and (codAlmacen in APedidos) and
    AlmacenObligatorioOpcionesDocumento(oTipo, AOpciones.MueveStock);
  if not bTipoValido then
    Result := Invalido(codTipo, SErrorTipoOpcionesDocumento)
  else if bAlmacenObligatorio and (Trim(AOpciones.Almacen) = '') then
    Result := Invalido(codAlmacen, SErrorAlmacenOpcionesDocumento)
  else if (codSerie in APedidos) and
          (not AConfiguracion.SerieOpcional) and
          (Trim(AOpciones.Serie) = '') then
    Result := Invalido(codSerie, SErrorSerieOpcionesDocumento)
  else if (codNumero in APedidos) and
          AConfiguracion.PermiteNumeroManual and
          (not ANumeroAutomatico) and
          (Trim(AOpciones.Numero) = '') then
    Result := Invalido(codNumero, SErrorNumeroOpcionesDocumento)
  else if (codFecha in APedidos) and (AOpciones.Fecha <= 0) then
    Result := Invalido(codFecha, SErrorFechaOpcionesDocumento)
  else if (codFormaPago in APedidos) and
          AConfiguracion.FormaPagoObligatoria and
          (Trim(AOpciones.FormaPago) = '') then
    Result := Invalido(codFormaPago, SErrorFormaPagoOpcionesDocumento);
end;

// Mismo orden que en pantalla: empresa, campos propios del principio,
// campos principales y campos propios del final.
function ValidarOpcionesDocumento(
  const AConfiguracion: TConfiguracionOpcionesDocumento;
  const AOpciones: TOpcionesDocumento; ANumeroAutomatico: Boolean):
  TResultadoValidacionOpcionesDocumento;
var
  sPedidos: TCamposOpcionesDocumento;
begin
  sPedidos := AConfiguracion.Visibles -
    CamposDeshabilitadosOpcionesDocumento(AOpciones);
  if (codEmpresa in sPedidos) and (Trim(AOpciones.Empresa) = '') then
    Result := Invalido(codEmpresa, SErrorEmpresaOpcionesDocumento)
  else
  begin
    Result := ValidarAdicionales(AOpciones, True);
    if Result.EsValido then
      Result := ValidarPrincipales(AConfiguracion, AOpciones,
        ANumeroAutomatico, sPedidos);
    if Result.EsValido then
      Result := ValidarAdicionales(AOpciones, False);
  end;
end;

end.
