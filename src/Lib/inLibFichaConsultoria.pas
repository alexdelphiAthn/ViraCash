{******************************************************************************}
{                                                                              }
{  Módulo:       inLibFichaConsultoria                                         }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       29/11/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Añade al formulario de script de una ficha de consultoría un rótulo y     }
{    un editor de datos por cada campo que aún no tiene editor. Trabaja        }
{    sobre el texto del formulario; no depende de la VCL ni del diseñador.     }
{******************************************************************************}
unit inLibFichaConsultoria;

interface

uses
  System.Classes;

type
  TAccionDisenada = record
    Nombre, Destino: string;
    Atajo: Word;
  end;

function LiteralDfm(const ATexto: string): string;
function AccionesDisenadas(const AProyecto: string): TArray<TAccionDisenada>;

// Devuelve el texto del formulario con los campos que faltaban. ATipos
// trae pares columna=tipo de datos del servidor. AAnadidos cuenta los
// campos incorporados. AReorganizado indica que se retiró el panel de
// relleno o se corrigieron rótulos de una generación anterior. Sin
// ninguna de las dos cosas, el texto vuelve igual. ATitulosDetalle, si se
// pasa, trae un título por detalle: por cada uno que aún no tenga su
// panel pnlDetalleN se añade uno, donde irá la rejilla de sus líneas.
function GenerarCamposFicha(const AFormulario, ACampos, ARotulosFicha,
  ARotulosLista, ACamposSelector: string; ATipos: TStrings;
  out AAnadidos: Integer; out AReorganizado: Boolean;
  ATitulosDetalle: TStrings = nil): string;

// El diseñador de script guarda aparte, en SaveProps, las propiedades del
// formulario que solo valen al ejecutar. Un formulario con Position
// escrita como propiedad real se centra de verdad dentro del diseñador.
// Devuelve el texto con esa posición pasada a SaveProps.
function PosicionComoPropiedadGuardada(const AFormulario: string): string;

implementation

uses
  System.SysUtils, System.StrUtils, System.Math, System.JSON;

function AccionesDisenadas(const AProyecto: string): TArray<TAccionDisenada>;
var
  oProyecto, oFicha: TJSONValue;
  sTexto, sLinea, sClase: string;
  oLineas: TStringList;
  oAccion: TAccionDisenada;
  iSeparador: Integer;
begin
  Result := nil;
  if AProyecto <> '' then
  begin
    oProyecto := TJSONObject.ParseJSONValue(AProyecto);
    oLineas := TStringList.Create;
    try
      oFicha := nil;
      if oProyecto is TJSONObject then
        oFicha := TJSONObject(oProyecto).GetValue('ficha.sfm');
      if oFicha is TJSONString then
      begin
        oLineas.Text := oFicha.Value;
        oAccion := Default(TAccionDisenada);
        for sTexto in oLineas do
        begin
          sLinea := Trim(sTexto);
          if oAccion.Nombre <> '' then
          begin
            if SameText(sLinea, 'end') then
            begin
              Result := Result + [oAccion];
              oAccion := Default(TAccionDisenada);
            end
            else if StartsText('ShortCut =', sLinea) then
              oAccion.Atajo := StrToIntDef(Trim(Copy(sLinea,
                Pos('=', sLinea) + 1, MaxInt)), 0)
            else if StartsText('Destino =', sLinea) then
              oAccion.Destino := AnsiDequotedStr(Trim(Copy(sLinea,
                Pos('=', sLinea) + 1, MaxInt)), '''');
          end
          else if StartsText('object ', sLinea) then
          begin
            iSeparador := Pos(':', sLinea);
            sClase := Trim(Copy(sLinea, iSeparador + 1, MaxInt));
            if SameText(sClase, 'TAction') or
               SameText(sClase, 'TAccionIrMantenimiento') then
              oAccion.Nombre := Trim(Copy(sLinea, 8, iSeparador - 8));
          end;
        end;
      end;
    finally
      oLineas.Free;
      oProyecto.Free;
    end;
  end;
end;

const
  PANEL_CAMPOS = 'pnlCampos';
  MARGEN = 12;
  IZQUIERDA_EDITOR = 206;
  DESCENSO_ROTULO = 3;
  ANCHO_EDITOR = 350;
  ALTO_MEMO = 70;
  PASO_LINEA = 34;
  PASO_MEMO = 78;

function Sangria(const ALinea: string): Integer;
begin
  Result := 0;
  while (Result < Length(ALinea)) and (ALinea[Result + 1] = ' ') do
    Inc(Result);
end;

function AbreBloque(const ALinea: string): Boolean;
var
  sTexto: string;
begin
  sTexto := LowerCase(Trim(ALinea));
  Result := StartsStr('object ', sTexto) or StartsStr('inherited ', sTexto) or
    StartsStr('inline ', sTexto) or (sTexto = 'item');
end;

// Literal de cadena de un DFM: lo que no es ASCII imprimible va como #n.
function LiteralDfm(const ATexto: string): string;
var
  bEnComillas: Boolean;
  cCaracter: Char;
begin
  Result := '';
  bEnComillas := False;
  for cCaracter in ATexto do
    if (Ord(cCaracter) >= 32) and (Ord(cCaracter) < 127) then
    begin
      if not bEnComillas then
        Result := Result + '''';
      bEnComillas := True;
      if cCaracter = '''' then
        Result := Result + ''''''
      else
        Result := Result + cCaracter;
    end
    else
    begin
      if bEnComillas then
        Result := Result + '''';
      bEnComillas := False;
      Result := Result + '#' + IntToStr(Ord(cCaracter));
    end;
  if bEnComillas then
    Result := Result + '''';
  if Result = '' then
    Result := '''''';
end;

function IdentificadorCampo(const ACampo: string): string;
var
  cCaracter: Char;
begin
  Result := '';
  for cCaracter in ACampo do
    if CharInSet(cCaracter, ['A'..'Z', 'a'..'z', '0'..'9', '_']) then
      Result := Result + cCaracter
    else
      Result := Result + '_';
end;

function NombreLibre(const ABase: string; AOcupados: TStrings): string;
var
  iSufijo: Integer;
begin
  Result := ABase;
  iSufijo := 1;
  while AOcupados.IndexOf(LowerCase(Result)) >= 0 do
  begin
    Inc(iSufijo);
    Result := ABase + IntToStr(iSufijo);
  end;
  AOcupados.Add(LowerCase(Result));
end;

// Texto entre las comillas de «Propiedad = 'valor'»; vacío si no es eso.
function ValorEntreComillas(const ALinea: string): string;
var
  iInicio, iFin: Integer;
begin
  Result := '';
  iInicio := Pos('''', ALinea);
  iFin := LastDelimiter('''', ALinea);
  if (iInicio > 0) and (iFin > iInicio) then
    Result := Copy(ALinea, iInicio + 1, iFin - iInicio - 1);
end;

procedure LocalizarPanel(ALineas: TStrings; out AFin, ASangria: Integer);
var
  i, iInicio, iNivel: Integer;
begin
  iInicio := -1;
  for i := 0 to ALineas.Count - 1 do
    if (iInicio < 0) and StartsText('object ' + PANEL_CAMPOS + ':',
         Trim(ALineas[i])) then
      iInicio := i;
  // Sin el panel de la plantilla, los campos van al propio formulario.
  if iInicio < 0 then
    iInicio := 0;
  ASangria := Sangria(ALineas[iInicio]) + 2;
  AFin := -1;
  iNivel := 0;
  for i := iInicio to ALineas.Count - 1 do
    if AFin < 0 then
    begin
      if AbreBloque(ALineas[i]) then
        Inc(iNivel)
      else if SameText(Trim(ALineas[i]), 'end') then
      begin
        Dec(iNivel);
        if iNivel = 0 then
          AFin := i;
      end;
    end;
  if AFin < 0 then
    raise EConvertError.Create('Formulario de ficha ilegible.');
end;

function PosicionComoPropiedadGuardada(const AFormulario: string): string;
const
  SANGRIA_RAIZ = '  ';
  PROPIEDAD = 'Position = ';
  LISTA = 'SaveProps.Strings = (';
  ENTRADA = 'Position=';
var
  oLineas: TStringList;
  i, iPosicion, iLista: Integer;
  bEnRaiz, bYaGuardada: Boolean;
  sValor: string;
begin
  Result := AFormulario;
  oLineas := TStringList.Create;
  try
    oLineas.Text := AFormulario;
    iPosicion := -1;
    iLista := -1;
    bYaGuardada := False;
    bEnRaiz := True;
    // Las propiedades del formulario van antes de su primer control.
    for i := 1 to oLineas.Count - 1 do
      if bEnRaiz then
      begin
        if AbreBloque(oLineas[i]) then
          bEnRaiz := False
        else if StartsText(SANGRIA_RAIZ + PROPIEDAD, oLineas[i]) then
          iPosicion := i
        else if StartsText(SANGRIA_RAIZ + LISTA, oLineas[i]) then
          iLista := i
        else if ContainsText(oLineas[i], '''' + ENTRADA) then
          bYaGuardada := True;
      end;
    if iPosicion >= 0 then
    begin
      sValor := Trim(Copy(Trim(oLineas[iPosicion]), Length(PROPIEDAD) + 1,
        MaxInt));
      if bYaGuardada then
        oLineas.Delete(iPosicion)
      else if iLista >= 0 then
      begin
        oLineas.Insert(iLista + 1,
          SANGRIA_RAIZ + SANGRIA_RAIZ + '''' + ENTRADA + sValor + '''');
        if iPosicion > iLista then
          Inc(iPosicion);
        oLineas.Delete(iPosicion);
      end
      else
      begin
        oLineas[iPosicion] := SANGRIA_RAIZ + LISTA;
        oLineas.Insert(iPosicion + 1,
          SANGRIA_RAIZ + SANGRIA_RAIZ + '''' + ENTRADA + sValor + ''')');
      end;
      Result := oLineas.Text;
    end;
  finally
    oLineas.Free;
  end;
end;

// El panel de la plantilla llena el formulario: en el diseñador cada clic
// en un hueco lo agarra a él. Sus controles pasan al formulario, donde
// conservan la posición porque el panel empezaba en la esquina.
function RetirarPanelRelleno(ALineas: TStrings): Boolean;
var
  i, iInicio, iFin, iNivel, iPrimerHijo: Integer;
  bRelleno: Boolean;
begin
  Result := False;
  iInicio := -1;
  for i := 0 to ALineas.Count - 1 do
    if (iInicio < 0) and StartsText('object ' + PANEL_CAMPOS + ':',
         Trim(ALineas[i])) then
      iInicio := i;
  if iInicio >= 0 then
  begin
    iFin := -1;
    iNivel := 0;
    iPrimerHijo := -1;
    bRelleno := False;
    for i := iInicio to ALineas.Count - 1 do
      if iFin < 0 then
      begin
        if AbreBloque(ALineas[i]) then
        begin
          Inc(iNivel);
          if (iNivel = 2) and (iPrimerHijo < 0) then
            iPrimerHijo := i;
        end
        else if SameText(Trim(ALineas[i]), 'end') then
        begin
          Dec(iNivel);
          if iNivel = 0 then
            iFin := i;
        end
        else if (iNivel = 1) and
                SameText(Trim(ALineas[i]), 'Align = alClient') then
          bRelleno := True;
      end;
    if bRelleno and (iFin > iInicio) then
    begin
      if iPrimerHijo < 0 then
        iPrimerHijo := iFin;
      ALineas.Delete(iFin);
      for i := iPrimerHijo to iFin - 1 do
        if StartsStr('  ', ALineas[i]) then
          ALineas[i] := Copy(ALineas[i], 3, MaxInt);
      for i := iPrimerHijo - 1 downto iInicio do
        ALineas.Delete(i);
      Result := True;
    end;
  end;
end;

// Los rótulos de la primera versión tenían alto fijo y se cortaban con el
// escalado de pantalla: pasan a ajustarse solos a su texto.
function LiberarAltoRotulos(ALineas: TStrings): Boolean;
var
  i, iInicio: Integer;
  bFijo: Boolean;
  sLinea: string;
begin
  Result := False;
  iInicio := -1;
  bFijo := False;
  i := 0;
  while i < ALineas.Count do
  begin
    sLinea := Trim(ALineas[i]);
    if AbreBloque(sLinea) then
    begin
      iInicio := -1;
      if EndsText(': TcxLabel', sLinea) then
      begin
        iInicio := i;
        bFijo := False;
      end;
    end
    else if (iInicio >= 0) and SameText(sLinea, 'AutoSize = False') then
      bFijo := True
    else if (iInicio >= 0) and SameText(sLinea, 'end') then
    begin
      if bFijo then
      begin
        // De abajo arriba, para no descolocar los índices al borrar.
        Dec(i);
        while i > iInicio do
        begin
          sLinea := Trim(ALineas[i]);
          if SameText(sLinea, 'AutoSize = False') or
             StartsText('Height = ', sLinea) or
             StartsText('Width = ', sLinea) then
            ALineas.Delete(i);
          Dec(i);
        end;
        while not SameText(Trim(ALineas[i]), 'end') do
          Inc(i);
        Result := True;
      end;
      iInicio := -1;
    end;
    Inc(i);
  end;
end;

// Valor de Top del control con ese nombre; -1 si no está en el formulario.
function TopDeObjeto(ALineas: TStrings; const ANombre: string): Integer;
var
  i, iValor: Integer;
  bDentro, bSigue: Boolean;
  sLinea: string;
begin
  Result := -1;
  bDentro := False;
  bSigue := True;
  i := 0;
  while bSigue and (i < ALineas.Count) do
  begin
    sLinea := Trim(ALineas[i]);
    if bDentro then
    begin
      if StartsText('Top = ', sLinea) and
         TryStrToInt(Trim(Copy(sLinea, 7, MaxInt)), iValor) then
      begin
        Result := iValor;
        bSigue := False;
      end
      else if AbreBloque(sLinea) or SameText(sLinea, 'end') then
        bSigue := False;
    end
    else if StartsText('object ' + ANombre + ':', sLinea) then
      bDentro := True;
    Inc(i);
  end;
end;

// Valor entero de una propiedad del formulario, de las que van antes de
// su primer control; APorDefecto si no está.
function ValorDeRaiz(ALineas: TStrings; const APropiedad: string;
  APorDefecto: Integer): Integer;
var
  i, iValor: Integer;
  bEnRaiz: Boolean;
  sLinea: string;
begin
  Result := APorDefecto;
  bEnRaiz := True;
  for i := 1 to ALineas.Count - 1 do
    if bEnRaiz then
    begin
      sLinea := Trim(ALineas[i]);
      if AbreBloque(sLinea) then
        bEnRaiz := False
      else if StartsText(APropiedad + ' = ', sLinea) and
              TryStrToInt(Trim(Copy(sLinea, Length(APropiedad) + 4, MaxInt)),
                iValor) then
        Result := iValor;
    end;
end;

function GenerarCamposFicha(const AFormulario, ACampos, ARotulosFicha,
  ARotulosLista, ACamposSelector: string; ATipos: TStrings;
  out AAnadidos: Integer; out AReorganizado: Boolean;
  ATitulosDetalle: TStrings): string;
const
  PANEL_DETALLE = 'pnlDetalle';
  ALTO_DETALLE = 190;
  SEPARACION_DETALLE = 10;
var
  oLineas, oCampos, oEnlazados, oNombres, oRotulosFicha, oRotulosLista,
    oNuevas, oSelectores: TStringList;
  i, iFin, iSangria, iY, iValor, iTopRotulo, iTopEditor: Integer;
  iAltoPanel: Integer;
  sLinea, sCampo, sTipo, sRotulo, sClase, sEspacio, sId, sAnclas: string;
  bMemo, bConRotulo: Boolean;
begin
  AAnadidos := 0;
  oLineas := TStringList.Create;
  oCampos := TStringList.Create;
  oEnlazados := TStringList.Create;
  oNombres := TStringList.Create;
  oRotulosFicha := TStringList.Create;
  oRotulosLista := TStringList.Create;
  oNuevas := TStringList.Create;
  oSelectores := TStringList.Create;
  try
    oLineas.Text := AFormulario;
    oCampos.CommaText := ACampos;
    oRotulosFicha.Text := ARotulosFicha;
    oRotulosLista.Text := ARotulosLista;
    oSelectores.CaseSensitive := False;
    oSelectores.CommaText := ACamposSelector;
    AReorganizado := LiberarAltoRotulos(oLineas);
    if RetirarPanelRelleno(oLineas) then
      AReorganizado := True;
    LocalizarPanel(oLineas, iFin, iSangria);
    iY := MARGEN;
    for i := 0 to oLineas.Count - 1 do
    begin
      sLinea := Trim(oLineas[i]);
      if StartsText('DataBinding.DataField', sLinea) then
        oEnlazados.Add(LowerCase(ValorEntreComillas(sLinea)))
      else if AbreBloque(sLinea) and (Pos(':', sLinea) > 0) then
        oNombres.Add(LowerCase(Trim(Copy(sLinea, Pos(' ', sLinea) + 1,
          Pos(':', sLinea) - Pos(' ', sLinea) - 1))))
      else if StartsText('Top = ', sLinea) and (i < iFin) and
              (Sangria(oLineas[i]) > iSangria) and
              TryStrToInt(Trim(Copy(sLinea, 7, MaxInt)), iValor) then
        iY := Max(iY, iValor + PASO_LINEA);
    end;
    sEspacio := StringOfChar(' ', iSangria);
    for sCampo in oCampos do
      if oEnlazados.IndexOf(LowerCase(sCampo)) < 0 then
      begin
        sTipo := LowerCase(ATipos.Values[sCampo]);
        bMemo := ContainsStr(sTipo, 'text');
        if oSelectores.IndexOf(sCampo) >= 0 then
          sClase := 'TcxDBLookupComboBox'
        else if (sTipo = 'date') or (sTipo = 'datetime') or
                (sTipo = 'timestamp') then
          sClase := 'TcxDBDateEdit'
        else if bMemo then
          sClase := 'TcxDBMemo'
        else
          sClase := 'TcxDBTextEdit';
        sRotulo := oRotulosFicha.Values[sCampo];
        if sRotulo = '' then
          sRotulo := oRotulosLista.Values[sCampo];
        if sRotulo = '' then
          sRotulo := sCampo;
        sId := IdentificadorCampo(sCampo);
        // Si el rótulo del campo sigue en la ficha (se borró solo el
        // editor, por ejemplo para cambiarlo por un selector), el editor
        // nuevo vuelve a su lado y no se duplica el rótulo.
        iTopRotulo := TopDeObjeto(oLineas, 'lbl' + sId);
        bConRotulo := iTopRotulo >= 0;
        if bConRotulo then
          iTopEditor := Max(0, iTopRotulo - DESCENSO_ROTULO)
        else
        begin
          iTopEditor := iY;
          oNuevas.Add(sEspacio + 'object ' +
            NombreLibre('lbl' + sId, oNombres) + ': TcxLabel');
          oNuevas.Add(sEspacio + '  Left = ' + IntToStr(MARGEN));
          oNuevas.Add(sEspacio + '  Top = ' + IntToStr(iY + DESCENSO_ROTULO));
          oNuevas.Add(sEspacio + '  Caption = ' + LiteralDfm(sRotulo));
          oNuevas.Add(sEspacio + '  Transparent = True');
          oNuevas.Add(sEspacio + 'end');
        end;
        oNuevas.Add(sEspacio + 'object ' + NombreLibre('edt' + sId, oNombres) +
          ': ' + sClase);
        oNuevas.Add(sEspacio + '  Left = ' + IntToStr(IZQUIERDA_EDITOR));
        oNuevas.Add(sEspacio + '  Top = ' + IntToStr(iTopEditor));
        oNuevas.Add(sEspacio + '  DataBinding.DataField = ' +
          LiteralDfm(sCampo));
        if (sTipo = 'datetime') or (sTipo = 'timestamp') then
          oNuevas.Add(sEspacio + '  Properties.Kind = ckDateTime');
        if bMemo and (sClase = 'TcxDBMemo') then
          oNuevas.Add(sEspacio + '  Height = ' + IntToStr(ALTO_MEMO));
        oNuevas.Add(sEspacio + '  Width = ' + IntToStr(ANCHO_EDITOR));
        oNuevas.Add(sEspacio + 'end');
        if not bConRotulo then
        begin
          if bMemo and (sClase = 'TcxDBMemo') then
            Inc(iY, PASO_MEMO)
          else
            Inc(iY, PASO_LINEA);
        end;
        Inc(AAnadidos);
      end;
    if Assigned(ATitulosDetalle) then
      for i := 0 to ATitulosDetalle.Count - 1 do
      begin
        sId := PANEL_DETALLE + IntToStr(i + 1);
        if oNombres.IndexOf(LowerCase(sId)) < 0 then
        begin
          oNuevas.Add(sEspacio + 'object ' + sId + ': TcxGroupBox');
          oNuevas.Add(sEspacio + '  Left = ' + IntToStr(MARGEN));
          oNuevas.Add(sEspacio + '  Top = ' + IntToStr(iY));
          oNuevas.Add(sEspacio + '  Caption = ' +
            LiteralDfm(ATitulosDetalle[i]));
          // A todo el ancho y creciendo con la ventana, como las líneas
          // de la ficha automática. El último llega además hasta el pie.
          iAltoPanel := ALTO_DETALLE;
          sAnclas := '[akLeft, akTop, akRight]';
          iValor := ValorDeRaiz(oLineas, 'ClientHeight', 0) - iY - MARGEN;
          if (i = ATitulosDetalle.Count - 1) and (iValor >= ALTO_DETALLE) then
          begin
            iAltoPanel := iValor;
            sAnclas := '[akLeft, akTop, akRight, akBottom]';
          end;
          oNuevas.Add(sEspacio + '  Height = ' + IntToStr(iAltoPanel));
          oNuevas.Add(sEspacio + '  Width = ' + IntToStr(Max(
            IZQUIERDA_EDITOR + ANCHO_EDITOR - MARGEN,
            ValorDeRaiz(oLineas, 'ClientWidth', 0) - 2 * MARGEN)));
          oNuevas.Add(sEspacio + '  Anchors = ' + sAnclas);
          oNuevas.Add(sEspacio + 'end');
          Inc(iY, iAltoPanel + SEPARACION_DETALLE);
          AReorganizado := True;
        end;
      end;
    for i := oNuevas.Count - 1 downto 0 do
      oLineas.Insert(iFin, oNuevas[i]);
    if (AAnadidos = 0) and not AReorganizado then
      Result := AFormulario
    else
      Result := oLineas.Text;
  finally
    oSelectores.Free;
    oNuevas.Free;
    oRotulosLista.Free;
    oRotulosFicha.Free;
    oNombres.Free;
    oEnlazados.Free;
    oCampos.Free;
    oLineas.Free;
  end;
end;

end.
