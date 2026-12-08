{******************************************************************************}
{                                                                              }
{  Módulo:       EscPosScript                                                  }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{                                                                              }
{  Descripción:                                                                }
{    Compilador de pseudocódigo a comandos ESC/POS. Permite describir un       }
{    ticket en texto plano (un comando por línea, en español) y obtener el     }
{    flujo de bytes ESC/POS listo para el visor o para una impresora real.     }
{******************************************************************************}
{ Adaptado de https://github.com/alexdelphiAthn/escposviewer para ViraCash.

MIT License

Copyright (c) 2026 Alejandro Laorden Hidalgo

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
}
unit EscPosScript;

interface

uses
  inLibFTicket;

type
  TComandoEscPos = record
    Nombre: string;
    Ejemplo: string;
  end;

const
  cComandosEscPos: array[0..14] of TComandoEscPos = (
    (Nombre: 'LINEA'; Ejemplo: 'LINEA Gracias por su visita'),
    (Nombre: 'TEXTO'; Ejemplo: 'TEXTO Referencia '),
    (Nombre: 'ALINEAR'; Ejemplo: 'ALINEAR CENTRO'),
    (Nombre: 'FUENTE'; Ejemplo: 'FUENTE B'),
    (Nombre: 'NEGRITA'; Ejemplo: 'NEGRITA ON'),
    (Nombre: 'SUBRAYADO'; Ejemplo: 'SUBRAYADO ON'),
    (Nombre: 'INVERSO'; Ejemplo: 'INVERSO ON'),
    (Nombre: 'TAMANO'; Ejemplo: 'TAMANO 2 2'),
    (Nombre: 'SALTAR'; Ejemplo: 'SALTAR 2'),
    (Nombre: 'SEPARADOR'; Ejemplo: 'SEPARADOR ='),
    (Nombre: 'COLUMNAS'; Ejemplo: 'COLUMNAS Caja 01 | Copia | 32'),
    (Nombre: 'COLUMNAS_ARTICULO';
      Ejemplo: 'COLUMNAS_ARTICULO [CODIGO] | [CANTIDAD] | [IMPORTE]'),
    (Nombre: 'COLUMNAS_FIJAS';
      Ejemplo: 'COLUMNAS_FIJAS [CODIGO] | [CANTIDAD] | [STOCK_ORIGEN] | 41 7 6'),
    (Nombre: 'QR'; Ejemplo: 'QR DEMO-CAJA-01 | 4 | M'),
    (Nombre: 'EAN13'; Ejemplo: 'EAN13 5901234123457')
  );

function CompilarComandoEscPos(ATicket: TTicketTermico; const AComando,
  AValor: string; var APendiente: Boolean): Boolean;

implementation

uses
  System.SysUtils;

function ComandoQR(ATicket: TTicketTermico; const AValor: string): Boolean;
var
  aPartes: TArray<string>;
  sTexto, sNivel: string;
  iModulo, iNivel: Integer;
begin
  aPartes := AValor.Split(['|']);
  sTexto := AValor;
  iModulo := 4;
  iNivel := 1;
  Result := True;
  if Length(aPartes) >= 2 then
  begin
    if TryStrToInt(Trim(aPartes[1]), iModulo) then
    begin
      sTexto := Trim(aPartes[0]);
      Result := (Length(aPartes) <= 3) and (iModulo in [1..16]);
      if Result and (Length(aPartes) = 3) then
      begin
        sNivel := UpperCase(Trim(aPartes[2]));
        iNivel := Pos(sNivel, 'LMQH');
        Result := (Length(sNivel) = 1) and (iNivel > 0);
      end;
    end
    else
    begin
      // Conserva los QR antiguos con barras verticales en el contenido.
      iModulo := 4;
      Result := Pos(' | ', AValor) = 0;
    end;
  end;
  Result := Result and (sTexto <> '') and (Length(sTexto) <= 180);
  if Result then
    ATicket.ImprimirQRNativo(sTexto, iModulo, 47 + iNivel);
end;

function CompilarComandoEscPos(ATicket: TTicketTermico; const AComando,
  AValor: string; var APendiente: Boolean): Boolean;
var
  sOpcion, sCantidad, sImporte, sColumna: string;
  Partes, Anchuras: TArray<string>;
  iAncho, iAlto, iTercera: Integer;
  bActivar: Boolean;
  cSeparador, cDigito: Char;
begin
  Result := True;
  sOpcion := UpperCase(AValor);
  if AComando = 'LINEA' then
  begin
    ATicket.EscribirLinea(AValor);
    APendiente := False;
  end
  else if AComando = 'TEXTO' then
  begin
    ATicket.EscribirTexto(AValor);
    APendiente := True;
  end
  else if AComando = 'ALINEAR' then
  begin
    if (sOpcion = 'IZQUIERDA') or (sOpcion = 'IZQ') then
      ATicket.Alinear(alIzquierda)
    else if sOpcion = 'CENTRO' then
      ATicket.Alinear(alCentro)
    else if (sOpcion = 'DERECHA') or (sOpcion = 'DER') then
      ATicket.Alinear(alDerecha)
    else
      Result := False;
  end
  else if AComando = 'FUENTE' then
  begin
    if sOpcion = 'A' then
      ATicket.SeleccionarFuente(ftRasterA)
    else if sOpcion = 'B' then
      ATicket.SeleccionarFuente(ftRasterB)
    else if sOpcion = 'C' then
      ATicket.SeleccionarFuente(ftRasterC)
    else
      Result := False;
  end
  else if (AComando = 'NEGRITA') or (AComando = 'SUBRAYADO') or
          (AComando = 'INVERSO') then
  begin
    bActivar := (sOpcion = 'ON') or (sOpcion = 'SI') or
      (sOpcion = 'SÍ') or (sOpcion = '1');
    Result := bActivar or (sOpcion = 'OFF') or (sOpcion = 'NO') or
      (sOpcion = '0');
    if Result then
    begin
      if AComando = 'NEGRITA' then
        ATicket.Negrita(bActivar)
      else if AComando = 'SUBRAYADO' then
        ATicket.Subrayado(bActivar)
      else
        ATicket.Inverso(bActivar);
    end;
  end
  else if (AComando = 'TAMANO') or (AComando = 'TAMAÑO') then
  begin
    Partes := AValor.Split([' '], TStringSplitOptions.ExcludeEmpty);
    Result := (Length(Partes) = 2) and TryStrToInt(Partes[0], iAncho) and
      TryStrToInt(Partes[1], iAlto) and (iAncho in [1..8]) and
      (iAlto in [1..8]);
    if Result then
      ATicket.Tamano(iAncho, iAlto);
  end
  else if AComando = 'SALTAR' then
  begin
    Result := TryStrToInt(AValor, iAlto) and (iAlto in [0..20]);
    if Result then
      ATicket.SaltarLineas(iAlto);
  end
  else if AComando = 'SEPARADOR' then
  begin
    Result := Length(AValor) <= 1;
    if Result then
    begin
      cSeparador := '-';
      if AValor <> '' then
        cSeparador := AValor[1];
      ATicket.LineaSeparadora(cSeparador);
      APendiente := False;
    end;
  end
  else if AComando = 'COLUMNAS' then
  begin
    Partes := AValor.Split(['|']);
    iAncho := N_CHAR_LIN;
    Result := (Length(Partes) = 2) or ((Length(Partes) = 3) and
      TryStrToInt(Trim(Partes[2]), iAncho) and (iAncho in [1..N_CHAR_LIN]));
    if Result then
      Result := Length(Trim(Partes[0])) + Length(Trim(Partes[1])) < iAncho;
    if Result then
    begin
      ATicket.TextoColumnas(Trim(Partes[0]), Trim(Partes[1]), iAncho);
      APendiente := False;
    end;
  end
  else if AComando = 'COLUMNAS_ARTICULO' then
  begin
    Partes := AValor.Split(['|']);
    Result := Length(Partes) in [2, 3];
    if Result then
    begin
      sCantidad := Trim(Partes[1]);
      iAncho := Pos(' ', sCantidad);
      if iAncho = 0 then
        iAncho := Length(sCantidad) + 1;
      if iAncho < 5 then
        sCantidad := StringOfChar(' ', 5 - iAncho) + sCantidad;
      sImporte := '';
      if Length(Partes) = 3 then
        sImporte := Trim(Partes[2]);
      sColumna := ColumnaArticuloTicket(Trim(Partes[0]), sCantidad, sImporte);
      if Length(Partes) = 3 then
        ATicket.TextoColumnas(sColumna, sImporte)
      else
        ATicket.EscribirLinea(sColumna);
      APendiente := False;
    end;
  end
  else if AComando = 'COLUMNAS_FIJAS' then
  begin
    Partes := AValor.Split(['|']);
    Result := Length(Partes) = 4;
    if Result then
    begin
      Anchuras := Partes[3].Split([' '], TStringSplitOptions.ExcludeEmpty);
      Result := (Length(Anchuras) = 3) and
        TryStrToInt(Anchuras[0], iAncho) and (iAncho in [1..255]) and
        TryStrToInt(Anchuras[1], iAlto) and (iAlto in [1..255]) and
        TryStrToInt(Anchuras[2], iTercera) and (iTercera in [1..255]);
      if Result then
      begin
        ATicket.EscribirLinea(Format('%-*s %*s %*s',
          [iAncho, Copy(Trim(Partes[0]), 1, iAncho),
           iAlto, Trim(Partes[1]), iTercera, Trim(Partes[2])]));
        APendiente := False;
      end;
    end;
  end
  else if AComando = 'QR' then
  begin
    Result := ComandoQR(ATicket, AValor);
    if Result then
      APendiente := False;
  end
  else if AComando = 'EAN13' then
  begin
    Result := Length(AValor) = 13;
    for cDigito in AValor do
      Result := Result and CharInSet(cDigito, ['0'..'9']);
    if Result then
      ATicket.ImprimirEAN13Nativo(AValor);
  end
  else
    Result := False;
end;

end.
