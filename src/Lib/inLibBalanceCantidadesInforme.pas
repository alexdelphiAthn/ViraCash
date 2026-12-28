{******************************************************************************}
{                                                                              }
{  Módulo:       inLibBalanceCantidadesInforme                                 }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       16/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Visibilidad de cantidades agregadas en FastReport.                        }
{******************************************************************************}
unit inLibBalanceCantidadesInforme;

interface

uses
  Data.DB, frxClass, inLibBalanceCantidades;

function PrepararIndiceCantidadesBalance(ADatos: TDataSet;
  const AUnidadArticulo: TUnidadArticuloBalance): TIndiceCantidadesBalance;
procedure AplicarCantidadBalance(AComponente: TfrxReportComponent;
  ADatos: TDataSet; AIndice: TIndiceCantidadesBalance);

// El título de un grupo no se queda solo al pie de la página: va con los
// que lleva dentro, la cabecera del artículo y su primera fila. Se decide al
// acabar el grupo anterior, porque FastReport mira StartNewPage antes de
// OnBeforePrint (FZ-ISSUE-2383).
procedure UnirTitulosBalance(AInforme: TfrxReport;
  AComponente: TfrxReportComponent; ADatos: TDataSet);
// La banda de familia no se imprime nunca, pero al cambiar tapaba el salto
// de la cabecera del artículo: FastReport solo mira el del grupo más externo
// de los que cambian. Pasa a cambiar solo con el nivel que la contiene.
procedure AnularGrupoFamiliaBalance(AInforme: TfrxReport);
procedure FormatearVentasBalance(AInforme: TfrxReport);

function EtiquetaBandaBalance(const ACodigo, APredeterminado: string): string;
// En el balance por tallas el nombre de la fila solo tiene 80 píxeles.
function EtiquetaCortaBandaBalance(
  const ACodigo, APredeterminado: string): string;
function RotuloEjeBalanceTraducido(const ARotulo: string): string;
// Reduce la letra hasta que el nombre de la fila cabe en una línea. False
// si ni con la más pequeña cabe.
function AjustarLetraBanda(AMemo: TfrxMemoView; AEsAviso: Boolean;
  var AAltoOriginal: Integer): Boolean;

implementation

uses
  System.Classes, System.SysUtils, System.Math, Vcl.Graphics, cxGraphics,
  dxCoreGraphics, inLibMsgArticulos;

function AjustarLetraBanda(AMemo: TfrxMemoView; AEsAviso: Boolean;
  var AAltoOriginal: Integer): Boolean;
const
  // Con menos no se lee (FZ-ISSUE-2229).
  ALTO_MINIMO = 9;

  procedure PonerAlto(AAlto: Integer);
  var
    i: Integer;
  begin
    AMemo.Font.Height := -AAlto;
    // Las filas de aviso toman la letra de su formato en rojo.
    for i := 0 to AMemo.Highlights.Count - 1 do
      AMemo.Highlights[i].Font.Height := -AAlto;
  end;

  function Ancho: Integer;
  var
    i: Integer;
  begin
    Result := cxTextWidth(AMemo.Font, AMemo.Text);
    if AEsAviso then
      for i := 0 to AMemo.Highlights.Count - 1 do
        Result := Max(Result,
          cxTextWidth(AMemo.Highlights[i].Font, AMemo.Text));
  end;

var
  iAlto: Integer;
begin
  if AAltoOriginal = 0 then
    AAltoOriginal := Abs(AMemo.Font.Height);
  iAlto := AAltoOriginal;
  PonerAlto(iAlto);
  while (iAlto > ALTO_MINIMO) and
        (Ancho > AMemo.Width - 2 * AMemo.GapX) do
  begin
    Dec(iAlto);
    PonerAlto(iAlto);
  end;
  Result := Ancho <= AMemo.Width - 2 * AMemo.GapX;
end;

function EtiquetaBandaBalance(
  const ACodigo, APredeterminado: string): string;
begin
  Result := APredeterminado;
  if SameText(ACodigo, 'EXIINI') then
    Result := SCaptionExistenciasInicialesBalanceTallas;
  if SameText(ACodigo, 'EXIFIN') then
    Result := SCaptionExistenciasFinalesBalanceTallas;
  if SameText(ACodigo, 'ENT') then
    Result := SCaptionEntradasBalanceTallas;
  if SameText(ACodigo, 'VEN') then
    Result := SCaptionVentasBalanceTallas;
  if SameText(ACodigo, 'ENTCMP') then
    Result := SCaptionEntradaCompraBalanceTallas;
  if SameText(ACodigo, 'ENTALB') then
    Result := SCaptionAlbaranEntradaBalanceTallas;
  if SameText(ACodigo, 'ENTTRA') then
    Result := SCaptionTraspasosBalanceTallas;
  if SameText(ACodigo, 'ENTDEP') then
    Result := SCaptionDepositosBalanceTallas;
  if SameText(ACodigo, 'ENTREG') then
    Result := SCaptionRegularizacionesBalanceTallas;
  if SameText(ACodigo, 'ENTDEV') then
    Result := SCaptionDevolucionProveedorBalanceTallas;
  if SameText(ACodigo, 'ENTOTR') then
    Result := SCaptionOtrosMovimientosBalanceTallas;
  if SameText(ACodigo, 'SALALB') then
    Result := SCaptionAlbaranVentaBalanceTallas;
  // FZ-ISSUE-2229: el mismo nombre en los dos balances y en su leyenda.
  if SameText(ACodigo, 'AVIFAC') then
    Result := SCaptionDiferenciaFacturadoBalance;
  if SameText(ACodigo, 'SINMOV') then
    Result := SCaptionStockSinMovimientosBalance;
end;

function EtiquetaCortaBandaBalance(
  const ACodigo, APredeterminado: string): string;
begin
  Result := EtiquetaBandaBalance(ACodigo, APredeterminado);
  if SameText(ACodigo, 'EXIINI') then
    Result := SCaptionExistenciasInicialesCortoBalance;
  if SameText(ACodigo, 'EXIFIN') then
    Result := SCaptionExistenciasFinalesCortoBalance;
  if SameText(ACodigo, 'SINMOV') then
    Result := SCaptionStockSinMovimientosCortoBalance;
end;

function RotuloEjeBalanceTraducido(const ARotulo: string): string;
begin
  // El nombre configurado para un eje personalizado se conserva.
  Result := ARotulo;
  if SameText(ARotulo, 'Color') then
    Result := SCaptionColColor;
end;

function CodigosGrupo(ADatos: TDataSet): TArray<string>;
var
  i: Integer;
begin
  SetLength(Result, 3);
  for i := 1 to 3 do
    Result[i - 1] := ADatos.FieldByName(
      Format('GRUPO%d_COD', [i])).AsString;
end;

function PrepararIndiceCantidadesBalance(ADatos: TDataSet;
  const AUnidadArticulo: TUnidadArticuloBalance): TIndiceCantidadesBalance;
var
  oMarca: TBookmark;
  sUnidad: string;
begin
  Result := TIndiceCantidadesBalance.Create;
  try
    oMarca := ADatos.Bookmark;
    ADatos.DisableControls;
    try
      ADatos.First;
      while not ADatos.Eof do
      begin
        sUnidad := '';
        if Assigned(AUnidadArticulo) then
          sUnidad := AUnidadArticulo(
            ADatos.FieldByName('CODIGO_ART_ART').AsString);
        Result.Agregar(sUnidad, CodigosGrupo(ADatos));
        ADatos.Next;
      end;
    finally
      if ADatos.BookmarkValid(oMarca) then
        ADatos.Bookmark := oMarca;
      ADatos.EnableControls;
    end;
  except
    FreeAndNil(Result);
    raise;
  end;
end;

procedure AplicarCantidadBalance(AComponente: TfrxReportComponent;
  ADatos: TDataSet; AIndice: TIndiceCantidadesBalance);
var
  iNivel: Integer;
begin
  if (AComponente is TfrxMemoView) and (AIndice <> nil) then
  begin
    if SameText(AComponente.Name, 'MemoRSCdad') then
      AComponente.Visible := AIndice.TotalSumable;
    for iNivel := 1 to 3 do
      if SameText(AComponente.Name,
        Format('MemoGF%dCdad', [iNivel])) then
        AComponente.Visible := AIndice.GrupoSumable(
          CodigosGrupo(ADatos), iNivel);
  end;
end;

// Aplicar también a las plantillas guardadas con el total sin formato.
// No cambiar los otros campos ni los rótulos propios del usuario.
procedure FormatearVentasBalance(AInforme: TfrxReport);
const
  SUMA = 'SUM(<Balance."VENTAS">,MasterData1)';
  FORMATO = '[FormatFloat(''#,##0.00'', ' + SUMA + ')] €';
  NOMBRES: array[0..3] of string =
    ('MemoGF1Lbl', 'MemoGF2Lbl', 'MemoGF3Lbl', 'MemoRSLbl');
var
  Nombre: string;
  Objeto: TfrxComponent;
  Memo: TfrxMemoView;
begin
  for Nombre in NOMBRES do
  begin
    Objeto := AInforme.FindObject(Nombre);
    if Objeto is TfrxMemoView then
    begin
      Memo := TfrxMemoView(Objeto);
      Memo.Text := StringReplace(Memo.Text, '[' + SUMA + ']', FORMATO,
        [rfReplaceAll, rfIgnoreCase]);
    end;
  end;
end;

procedure AnularGrupoFamiliaBalance(AInforme: TfrxReport);
var
  oBanda: TfrxComponent;
begin
  oBanda := AInforme.FindObject('GroupHeaderFam');
  if oBanda is TfrxGroupHeader then
    TfrxGroupHeader(oBanda).Condition := 'Balance."GRUPO3_COD"';
end;

procedure UnirTitulosBalance(AInforme: TfrxReport;
  AComponente: TfrxReportComponent; ADatos: TDataSet);
const
  TITULOS: array[1..4] of string = ('GroupHeaderG1', 'GroupHeaderG2',
    'GroupHeaderG3', 'GroupHeaderArt');
var
  iTitulo: Integer;
  nNecesario: Extended;
  oBanda: TfrxComponent;
  bEnUso: Boolean;
begin
  if (AComponente is TfrxGroupHeader) or (AComponente is TfrxGroupFooter) then
  begin
    nNecesario := 0;
    // La primera fila ocupa el doble cuando el color o el lote no caben.
    oBanda := AInforme.FindObject('MasterData1');
    if oBanda is TfrxBand then
      nNecesario := 2 * TfrxBand(oBanda).Height;
    for iTitulo := High(TITULOS) downto Low(TITULOS) do
    begin
      oBanda := AInforme.FindObject(TITULOS[iTitulo]);
      bEnUso := (iTitulo = High(TITULOS)) or (ADatos.FieldByName(
        Format('GRUPO%d_ETIQ', [iTitulo])).AsString <> '');
      if (oBanda is TfrxBand) and bEnUso then
      begin
        nNecesario := nNecesario + TfrxBand(oBanda).Height;
        // Impreso el primer título, los demás siguen en su misma página.
        TfrxBand(oBanda).StartNewPage :=
          (AComponente is TfrxGroupFooter) and
          (AInforme.Engine.FreeSpace < nNecesario);
      end;
    end;
  end;
end;

end.
