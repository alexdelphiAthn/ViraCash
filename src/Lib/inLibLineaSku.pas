{******************************************************************************}
{                                                                              }
{  Módulo:       inLibLineaSku                                                 }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       31/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Sincroniza el SKU y sus atributos en las líneas de documentos.           }
{******************************************************************************}
unit inLibLineaSku;

interface

uses
  Data.DB, inLibArticulosAtributosIntf, inLibColumnasSkuIntf;

// Los códigos pueden normalizar signos: «35» no es el rótulo «3,5».
// Se leen los valores enlazados por ID; sin catálogo se conserva el código.
function ValoresLegiblesLineaSku(const AArticulo, ASku: string;
  const ALookup: IArticulosAtributosLookup): TArray<string>;

// Devuelve una posición por columna del artículo, aunque el SKU omita
// algún atributo. Sin una asignación de catálogo devuelve nil.
function AtributosSkuPorColumna(const AArticulo, ASku: string;
  const ALookup: IArticulosAtributosLookup): TArray<string>;

procedure SincronizarCamposLineaSku(
  ADataSet: TDataSet;
  const ACampos: TCamposColumnasSku;
  const ACodigoArticulo, ACodigoSku: string;
  const ALookup: IArticulosAtributosLookup);

// Actualiza solo las líneas cuyos atributos difieren del SKU.
// El llamador controla permisos de edición y efectos de los eventos Post.
procedure DesempaquetarAtributosLineasSku(
  ADataSet: TDataSet; const ASufijo: string;
  const ALookup: IArticulosAtributosLookup = nil);

implementation

uses
  System.StrUtils, System.SysUtils;

function ColocarAtributosSku(
  const AAtributos: TArray<TArticuloAtributo>;
  const AValores: TArray<TArticuloAtributoValor>): TArray<string>; forward;

function ValoresLegiblesLineaSku(const AArticulo, ASku: string;
  const ALookup: IArticulosAtributosLookup): TArray<string>;
var
  aValores: TArray<TArticuloAtributoValor>;
  rValor: TArticuloAtributoValor;
begin
  Result := nil;
  aValores := nil;
  if Assigned(ALookup) and (Trim(ASku) <> '') then
    aValores := ALookup.ObtenerAtributosDeSku(ASku);
  if Length(aValores) > 0 then
  begin
    if (AArticulo <> '') and not SameText(AArticulo, ASku) then
      Result := ColocarAtributosSku(ALookup.ObtenerAtributos(AArticulo),
        aValores);
    if Length(Result) > 0 then
      Exit;
    for rValor in aValores do
      Result := Result + [rValor.Valor];
  end
  else if (AArticulo <> '') and StartsText(AArticulo + '/', ASku) then
    Result := Copy(ASku, Length(AArticulo) + 2, MaxInt).Split(['/']);
end;

function ColocarAtributosSku(
  const AAtributos: TArray<TArticuloAtributo>;
  const AValores: TArray<TArticuloAtributoValor>): TArray<string>;
var
  Valor: TArticuloAtributoValor;
  Columna: Integer;
begin
  Result := nil;
  if (Length(AAtributos) > 0) and (Length(AValores) > 0) then
  begin
    SetLength(Result, Length(AAtributos));
    for Valor in AValores do
    begin
      Columna := 0;
      while (Columna < Length(AAtributos)) and
        (((Valor.IdAtributo <> '') and
          not SameText(AAtributos[Columna].IdAtributo, Valor.IdAtributo)) or
         ((Valor.IdAtributo = '') and
          (AAtributos[Columna].OrdenAtributo <> Valor.Orden))) do
        Inc(Columna);
      if (Columna = Length(AAtributos)) or (Result[Columna] <> '') then
        Exit(nil);
      Result[Columna] := Valor.Valor;
    end;
  end;
end;

function AtributosSkuPorColumna(const AArticulo, ASku: string;
  const ALookup: IArticulosAtributosLookup): TArray<string>;
var
  Valores: TArray<TArticuloAtributoValor>;
begin
  Result := nil;
  if Assigned(ALookup) and (AArticulo <> '') and (ASku <> '') and
     not SameText(AArticulo, ASku) then
  begin
    Valores := ALookup.ObtenerAtributosDeSku(ASku);
    if Length(Valores) > 0 then
      Result := ColocarAtributosSku(ALookup.ObtenerAtributos(AArticulo),
        Valores);
  end;
end;

procedure PonerTexto(ADataSet: TDataSet; const ACampo,
  AValor: string);
var
  oCampo: TField;
begin
  if (ADataSet <> nil) and (ACampo <> '') then
  begin
    oCampo := ADataSet.FindField(ACampo);
    if (oCampo <> nil) and (not oCampo.ReadOnly) then
      oCampo.AsString := AValor;
  end;
end;

procedure PonerEntero(ADataSet: TDataSet; const ACampo: string;
  AValor: Integer);
var
  oCampo: TField;
begin
  if (ADataSet <> nil) and (ACampo <> '') then
  begin
    oCampo := ADataSet.FindField(ACampo);
    if (oCampo <> nil) and (not oCampo.ReadOnly) then
      oCampo.AsInteger := AValor;
  end;
end;

procedure SincronizarCamposLineaSku(
  ADataSet: TDataSet;
  const ACampos: TCamposColumnasSku;
  const ACodigoArticulo, ACodigoSku: string;
  const ALookup: IArticulosAtributosLookup);
var
  aAtributos: TArray<TArticuloAtributo>;
  aPartes: TArray<string>;
  sArticulo, sNombre, sSku, sValor: string;
  i, iNumeroAtributos: Integer;
begin
  if (ADataSet <> nil) and (ADataSet.State in dsEditModes) then
  begin
    sArticulo := Trim(ACodigoArticulo);
    sSku := Trim(ACodigoSku);
    PonerTexto(ADataSet, ACampos.CodigoArt, sArticulo);
    PonerTexto(ADataSet, ACampos.CodigoUnidad, sSku);
    aAtributos := nil;
    if Assigned(ALookup) and (sArticulo <> '') then
      aAtributos := ALookup.ObtenerAtributos(sArticulo);
    aPartes := nil;
    if Assigned(ALookup) and (Length(aAtributos) > 0) and (sSku <> '') and
       not SameText(sArticulo, sSku) then
      aPartes := ColocarAtributosSku(aAtributos,
        ALookup.ObtenerAtributosDeSku(sSku));
    if Length(aPartes) = 0 then
      aPartes := ValoresLegiblesLineaSku(sArticulo, sSku, ALookup);
    iNumeroAtributos := Length(aPartes);
    if iNumeroAtributos > 5 then
      iNumeroAtributos := 5;
    PonerEntero(ADataSet, ACampos.NumAtributos, iNumeroAtributos);
    for i := 1 to 5 do
    begin
      sValor := '';
      if i <= iNumeroAtributos then
        sValor := Trim(aPartes[i - 1]);
      sNombre := '';
      if i <= Length(aAtributos) then
        sNombre := Trim(aAtributos[i - 1].NombreAtributo);
      PonerTexto(ADataSet, ACampos.AttrValor[i], sValor);
      PonerTexto(ADataSet, ACampos.AttrNombre[i], sNombre);
    end;
  end;
end;

procedure DesempaquetarAtributosLineasSku(
  ADataSet: TDataSet; const ASufijo: string;
  const ALookup: IArticulosAtributosLookup);
var
  aPartes: TArray<string>;
  oMarcador: TBookmark;
  sSku, sEsperado, sCampoNumero: string;
  aCamposValor: array[1..5] of string;
  aValores: array[1..5] of string;
  i: Integer;
  bCambia: Boolean;
begin
  if ADataSet.Active and (not ADataSet.IsEmpty) then
  begin
    sCampoNumero := 'NUM_ATRIBUTOS_' + ASufijo;
    for i := 1 to 5 do
      aCamposValor[i] := 'ATTR' + IntToStr(i) + '_VALOR_' + ASufijo;
    oMarcador := ADataSet.GetBookmark;
    ADataSet.DisableControls;
    try
      ADataSet.First;
      while not ADataSet.Eof do
      begin
        sSku := ADataSet.FieldByName('CODIGO_UNIDAD_' + ASufijo).AsString;
        aPartes := nil;
        if Assigned(ALookup) then
          aPartes := AtributosSkuPorColumna(
            ADataSet.FieldByName('CODIGO_ART_' + ASufijo).AsString,
            sSku, ALookup);
        if Length(aPartes) = 0 then
        begin
          aPartes := sSku.Split(['/']);
          aPartes := Copy(aPartes, 1, Length(aPartes) - 1);
        end;
        if Length(aPartes) > 0 then
        begin
          bCambia := ADataSet.FieldByName(sCampoNumero).AsInteger <>
            Length(aPartes);
          for i := 1 to 5 do
          begin
            if i <= Length(aPartes) then
              sEsperado := aPartes[i - 1]
            else
              sEsperado := '';
            aValores[i] := sEsperado;
            if Trim(ADataSet.FieldByName(aCamposValor[i]).AsString) <>
               sEsperado then
              bCambia := True;
          end;
          if bCambia then
          begin
            ADataSet.Edit;
            try
              ADataSet.FieldByName(sCampoNumero).AsInteger :=
                Length(aPartes);
              for i := 1 to 5 do
                ADataSet.FieldByName(aCamposValor[i]).AsString :=
                  aValores[i];
              ADataSet.Post;
            except
              // El usuario no ha tocado la línea: no se le deja a medias.
              if ADataSet.State in dsEditModes then
                ADataSet.Cancel;
              raise;
            end;
          end;
        end;
        ADataSet.Next;
      end;
      if ADataSet.BookmarkValid(oMarcador) then
        ADataSet.GotoBookmark(oMarcador);
    finally
      try
        ADataSet.EnableControls;
      finally
        ADataSet.FreeBookmark(oMarcador);
      end;
    end;
  end;
end;

end.
