program ViraCashMCP;

{$APPTYPE CONSOLE}

uses
  System.SysUtils, Winapi.Windows,
  inLibEscritorioSuite in '..\Lib\inLibEscritorioSuite.pas',
  inLibServidorMcp in '..\Lib\inLibServidorMcp.pas',
  inLibMargenTarifa in '..\Lib\inLibMargenTarifa.pas',
  inLibRedondeo in '..\Lib\inLibRedondeo.pas';

procedure Servir;
var
  Servidor: TServidorMcp;
  Entrada, Salida: THandle;
  Buffer: array[0..4095] of AnsiChar;
  Leidos, Escritos: DWORD;
  I: Integer;
  Linea, Respuesta: UTF8String;
  Conectado: Boolean;
begin
  Entrada := GetStdHandle(STD_INPUT_HANDLE);
  Salida := GetStdHandle(STD_OUTPUT_HANDLE);
  Servidor := TServidorMcp.Create(nil, nil, ParamStr(1) = '--suite');
  try
    Conectado := True;
    while Conectado and ReadFile(Entrada, Buffer, SizeOf(Buffer),
      Leidos, nil) and (Leidos > 0) do
    begin
      I := 0;
      while Conectado and (I < Integer(Leidos)) do
      begin
        if Buffer[I] = #10 then
        begin
          Respuesta := UTF8String(Servidor.Procesar(string(Linea)));
          Linea := '';
          if Respuesta <> '' then
          begin
            Respuesta := Respuesta + #10;
            Conectado := WriteFile(Salida, Respuesta[1], Length(Respuesta),
              Escritos, nil) and (Escritos = DWORD(Length(Respuesta)));
          end;
        end
        else if Length(Linea) >= 65536 then
          Conectado := False
        else
          Linea := Linea + Buffer[I];
        Inc(I);
      end;
    end;
  finally
    Servidor.Free;
  end;
end;

begin
  Servir;
end.
