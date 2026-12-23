{******************************************************************************}
{                                                                              }
{  Módulo:       inLibBalanceAvisos                                            }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       01/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Bandas de aviso de los balances de almacén (con y sin tallas,            }
{    FZ-ISSUE-091): AVIFAC (uds. facturadas distintas de las vendidas) y      }
{    SINMOV (stock que no sale de ningún movimiento). Las devuelven los SP    }
{    PRC_GET_BALANCE_ALMACEN_*; aquí se reconocen y se resaltan en rojo en el }
{    informe FastReport y en la exportación a Excel.                          }
{    También el desglose por lote de las empresas en modo Yeti y las          }
{    existencias sin coste propio, en naranja (FZ-ISSUE-2073).                }
{******************************************************************************}
unit inLibBalanceAvisos;

interface

uses
  Data.DB, System.UITypes, frxClass;

const
  BANDA_AVISO_FACTURADO = 'AVIFAC';
  BANDA_STOCK_SIN_MOVIMIENTOS = 'SINMOV';
  CAMPO_LOTE_BALANCE = 'LOTE';
  CAMPO_SIN_COSTE_PROPIO = 'SIN_COSTE_PROPIO';
  // Naranja oscuro: se distingue del rojo de los avisos y se lee impreso.
  COLOR_SIN_COSTE_PROPIO = TColor($000060C0);

// True si el código de banda es un aviso del balance.
function EsBandaAvisoBalance(const ABanda: string): Boolean;

// True si la fila actual son existencias sin coste propio, valoradas al
// último precio de compra. False si la base no tiene aún esa columna.
function EsFilaSinCostePropio(ADatos: TDataSet): Boolean;

// Lote de la fila actual; vacío si el almacén no trabaja por lotes.
function LoteFilaBalance(ADatos: TDataSet): string;

// Color de la fila actual con su lote, si lo tiene.
function ColorConLoteBalance(ADatos: TDataSet): string;

// Añade el lote al color en el informe, solo si alguna fila lleva lote. Vale
// para las plantillas guardadas y no se repite si ya lo muestran.
procedure MostrarLotesBalance(AInforme: TfrxReport; ADatos: TfrxDataSet;
  ARegistros: TDataSet);

// Añade a cada memo de las bandas de detalle del dataset del balance un
// resaltado (rojo y negrita) que se activa en las filas de aviso, y otro
// (naranja) en las existencias sin coste propio.
// FastReport lo aplica y lo deshace fila a fila. No duplica el resaltado si
// el formato ya lo trae (formatos personalizados guardados después).
procedure ResaltarAvisosBalance(AInforme: TfrxReport;
  ADatos: TfrxDataSet);

// Explica los avisos en la cabecera, incluidas las plantillas guardadas.
procedure ExplicarAvisosBalance(AInforme: TfrxReport);

implementation

uses
  System.SysUtils, System.Classes, System.Math, Vcl.Graphics,
  inLibMsgArticulos, inLibMsgComun, inLibTraduccionesInforme;

const
  SEPARADOR_LOTE = ' · ';
  // En el informe, el corte de línea no separa «Lote» de su número.
  ESPACIO_SIN_CORTE = #160;

procedure ExplicarAvisosBalance(AInforme: TfrxReport);
var
  oCabecera, oExistente: TfrxComponent;
  oLeyenda: TfrxMemoView;
begin
  if AInforme <> nil then
  begin
    oCabecera := AInforme.FindObject('ReportTitle1');
    oExistente := AInforme.FindObject('LeyendaAvisosBalance');
    if oCabecera is TfrxReportTitle then
    begin
      oLeyenda := nil;
      if oExistente = nil then
      begin
        oLeyenda := TfrxMemoView.Create(oCabecera);
        oLeyenda.Name := 'LeyendaAvisosBalance';
        oLeyenda.Left := 0;
        oLeyenda.Top := TfrxReportTitle(oCabecera).Height;
        oLeyenda.Width := TfrxReportTitle(oCabecera).Width;
        oLeyenda.Height := 30;
        oLeyenda.Font.Name := 'Arial';
        oLeyenda.Font.Size := 8;
        oLeyenda.Text := SLeyendaAvisosBalance;
      end
      else if oExistente is TfrxMemoView then
        oLeyenda := TfrxMemoView(oExistente);
      if (oLeyenda <> nil) and (oLeyenda.Parent = oCabecera) then
      begin
        // También adapta leyendas ya guardadas con la fuente latina.
        AjustarFuenteTextoInforme(oLeyenda);
        oLeyenda.WordWrap := True;
        oLeyenda.StretchMode := smActualHeight;
        if oLeyenda.CalcHeight > oLeyenda.Height then
          oLeyenda.Height := oLeyenda.CalcHeight;
        TfrxReportTitle(oCabecera).Stretched := True;
        if TfrxReportTitle(oCabecera).Height <
           oLeyenda.Top + oLeyenda.Height then
          TfrxReportTitle(oCabecera).Height :=
            oLeyenda.Top + oLeyenda.Height;
      end;
    end;
  end;
end;

function EsBandaAvisoBalance(const ABanda: string): Boolean;
begin
  Result := SameText(ABanda, BANDA_AVISO_FACTURADO) or
            SameText(ABanda, BANDA_STOCK_SIN_MOVIMIENTOS);
end;

function EsFilaSinCostePropio(ADatos: TDataSet): Boolean;
var
  oCampo: TField;
begin
  oCampo := ADatos.FindField(CAMPO_SIN_COSTE_PROPIO);
  Result := (oCampo <> nil) and (oCampo.AsInteger = 1);
end;

function LoteFilaBalance(ADatos: TDataSet): string;
var
  oCampo: TField;
begin
  Result := '';
  oCampo := ADatos.FindField(CAMPO_LOTE_BALANCE);
  if oCampo <> nil then
    Result := oCampo.AsString;
end;

function ColorConLoteBalance(ADatos: TDataSet): string;
var
  sLote: string;
begin
  Result := ADatos.FieldByName('COLOR').AsString;
  sLote := LoteFilaBalance(ADatos);
  if sLote <> '' then
  begin
    if Result <> '' then
      Result := Result + SEPARADOR_LOTE;
    Result := Result + STextoLoteComun + ' ' + sLote;
  end;
end;

function HayLotesBalance(ARegistros: TDataSet): Boolean;
begin
  Result := False;
  if (ARegistros <> nil) and ARegistros.Active and
     (ARegistros.FindField(CAMPO_LOTE_BALANCE) <> nil) then
  begin
    ARegistros.DisableControls;
    try
      ARegistros.First;
      while not (ARegistros.Eof or Result) do
      begin
        Result := LoteFilaBalance(ARegistros) <> '';
        ARegistros.Next;
      end;
      ARegistros.First;
    finally
      ARegistros.EnableControls;
    end;
  end;
end;

// La misma composición que ColorConLoteBalance, como expresión del informe:
// el texto del memo se evalúa en cada fila.
function ExpresionColorConLote(const ANombreDataSet: string): string;
begin
  Result := Format('[IIF(<%0:s."LOTE"> = '''', <%0:s."COLOR">, ' +
    'IIF(<%0:s."COLOR"> = '''', '''', <%0:s."COLOR"> + %1:s) + ' +
    '%2:s + <%0:s."LOTE">)]',
    [ANombreDataSet, QuotedStr(SEPARADOR_LOTE),
     QuotedStr(STextoLoteComun + ESPACIO_SIN_CORTE)]);
end;

// Ensancha el memo, como mucho al doble, si tiene hueco libre a su derecha.
procedure AprovecharHueco(ABanda: TfrxBand; AMemo: TfrxCustomMemoView);
var
  iIndice: Integer;
  dLimite: Double;
  oVecino: TfrxComponent;
begin
  dLimite := AMemo.Left + AMemo.Width * 2;
  for iIndice := 0 to ABanda.Objects.Count - 1 do
  begin
    oVecino := TfrxComponent(ABanda.Objects[iIndice]);
    if (oVecino <> AMemo) and (oVecino.Left > AMemo.Left) then
      dLimite := Min(dLimite, oVecino.Left);
  end;
  AMemo.Width := Max(AMemo.Width, dLimite - AMemo.Left);
end;

procedure MostrarLoteEnBanda(ABanda: TfrxBand;
  const ANombreDataSet: string);
var
  iIndice: Integer;
  oMemo: TfrxCustomMemoView;
  sColor: string;
  sTexto: string;
begin
  sColor := Format('[%s."COLOR"]', [ANombreDataSet]);
  for iIndice := 0 to ABanda.Objects.Count - 1 do
    if TObject(ABanda.Objects[iIndice]) is TfrxCustomMemoView then
    begin
      oMemo := TfrxCustomMemoView(ABanda.Objects[iIndice]);
      sTexto := oMemo.Text;
      if Pos(sColor, sTexto) > 0 then
      begin
        oMemo.Text := StringReplace(sTexto, sColor,
          ExpresionColorConLote(ANombreDataSet), [rfReplaceAll]);
        AprovecharHueco(ABanda, oMemo);
        // Si el color y el lote no caben en una línea, la fila crece.
        oMemo.WordWrap := True;
        oMemo.StretchMode := smActualHeight;
        ABanda.Stretched := True;
      end;
    end;
end;

procedure MostrarLotesBalance(AInforme: TfrxReport; ADatos: TfrxDataSet;
  ARegistros: TDataSet);
var
  iIndice: Integer;
  oObjeto: TObject;
begin
  if (AInforme <> nil) and (ADatos <> nil) and
     HayLotesBalance(ARegistros) then
  begin
    for iIndice := 0 to AInforme.AllObjects.Count - 1 do
    begin
      oObjeto := TObject(AInforme.AllObjects[iIndice]);
      if (oObjeto is TfrxDataBand) and
         (TfrxDataBand(oObjeto).DataSet = ADatos) then
        MostrarLoteEnBanda(TfrxBand(oObjeto), ADatos.UserName);
    end;
  end;
end;

function CondicionSinCoste(const ANombreDataSet: string): string;
begin
  Result := Format('<%s."%s"> = 1',
    [ANombreDataSet, CAMPO_SIN_COSTE_PROPIO]);
end;

function CondicionAviso(const ANombreDataSet: string): string;
begin
  Result := Format('(<%0:s."BANDA"> = ''%1:s'') or ' +
    '(<%0:s."BANDA"> = ''%2:s'')',
    [ANombreDataSet, BANDA_AVISO_FACTURADO, BANDA_STOCK_SIN_MOVIMIENTOS]);
end;

function TieneResaltado(AMemo: TfrxCustomMemoView;
  const ACondicion: string): Boolean;
var
  iIndice: Integer;
begin
  Result := False;
  for iIndice := 0 to AMemo.Highlights.Count - 1 do
    if SameText(AMemo.Highlights[iIndice].Condition, ACondicion) then
      Result := True;
end;

procedure ResaltarMemo(AMemo: TfrxCustomMemoView;
  const ACondicion: string; AColor: TColor; ANegrita: Boolean);
var
  oResaltado: TfrxHighlight;
begin
  if not TieneResaltado(AMemo, ACondicion) then
  begin
    oResaltado := TfrxHighlight(AMemo.Highlights.Add);
    oResaltado.Condition := ACondicion;
    oResaltado.Font.Assign(AMemo.Font);
    oResaltado.Font.Color := AColor;
    if ANegrita then
      oResaltado.Font.Style := oResaltado.Font.Style + [fsBold];
    oResaltado.ApplyFill := False;
  end;
end;

procedure ResaltarBanda(ABanda: TfrxBand; const ACondicion: string;
  AColor: TColor; ANegrita: Boolean);
var
  iIndice: Integer;
begin
  for iIndice := 0 to ABanda.Objects.Count - 1 do
    if TObject(ABanda.Objects[iIndice]) is TfrxCustomMemoView then
      ResaltarMemo(TfrxCustomMemoView(ABanda.Objects[iIndice]), ACondicion,
        AColor, ANegrita);
end;

procedure ResaltarAvisosBalance(AInforme: TfrxReport;
  ADatos: TfrxDataSet);
var
  iIndice: Integer;
  oObjeto: TObject;
  bConCoste: Boolean;
begin
  if (AInforme <> nil) and (ADatos <> nil) then
  begin
    // Sin el script de FZ-ISSUE-2073 la columna no existe todavía.
    bConCoste := ADatos.HasField(CAMPO_SIN_COSTE_PROPIO);
    for iIndice := 0 to AInforme.AllObjects.Count - 1 do
    begin
      oObjeto := TObject(AInforme.AllObjects[iIndice]);
      if (oObjeto is TfrxDataBand) and
         (TfrxDataBand(oObjeto).DataSet = ADatos) then
      begin
        ResaltarBanda(TfrxBand(oObjeto), CondicionAviso(ADatos.UserName),
          clRed, True);
        if bConCoste then
          ResaltarBanda(TfrxBand(oObjeto),
            CondicionSinCoste(ADatos.UserName), COLOR_SIN_COSTE_PROPIO,
            False);
      end;
    end;
  end;
end;

end.
