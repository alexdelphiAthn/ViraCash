unit inLibEscritorioSuite;

interface

function OpcionesSuite(const APrograma, AFiltro, AId: string): string;

implementation

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.StrUtils;

type
  TBusqueda = record
    Programa, Filtro, Id, Lista, Opcion, Instancia: string;
    Ventana, Boton: HWND;
    Comando: UINT;
    Encontrada: Boolean;
  end;
  PBusqueda = ^TBusqueda;

function RutaProceso(AProceso: THandle; AFlags: DWORD; ANombre: PChar;
  var ATamano: DWORD): BOOL; stdcall;
  external 'kernel32.dll' name 'QueryFullProcessImageNameW';

function Clase(AVentana: HWND): string;
var
  S: array[0..127] of Char;
begin
  SetString(Result, S, GetClassName(AVentana, S, Length(S)));
end;

function EsPrograma(AVentana: HWND; const APrograma: string;
  out APid: DWORD): Boolean;
var
  Proceso: THandle;
  Tamano: DWORD;
  Ruta: array[0..4095] of Char;
begin
  Result := False;
  GetWindowThreadProcessId(AVentana, APid);
  Proceso := OpenProcess($1000, False, APid);
  if Proceso <> 0 then
  try
    Tamano := Length(Ruta);
    Result := RutaProceso(Proceso, 0, Ruta, Tamano) and
      SameText(ExtractFileName(Ruta), APrograma + '.exe');
  finally
    CloseHandle(Proceso);
  end;
end;

procedure Anotar(var B: TBusqueda; const AClave, ANombre: string;
  AComando: UINT; ABoton: HWND);
var
  Id, Nombre: string;
begin
  Id := B.Instancia + '/' + AClave;
  Nombre := Trim(ANombre.Replace('&', '').Split([#9])[0]);
  if (Nombre <> '') and (Nombre <> '-') then
  begin
    if (Length(B.Lista) < 1800) and
      ((B.Filtro = '') or ContainsText(Nombre, B.Filtro)) then
      B.Lista := B.Lista + Id + ' · ' + Copy(Nombre, 1, 150) + sLineBreak;
    if Id = B.Id then
    begin
      B.Opcion := Nombre;
      B.Boton := ABoton;
      B.Comando := AComando;
      B.Encontrada := True;
    end;
  end;
end;

procedure Menu(var B: TBusqueda; AMenu: HMENU; const APrefijo: string);
var
  I: Integer;
  Sub: HMENU;
  Texto: array[0..255] of Char;
  Codigo: UINT;
begin
  for I := 0 to GetMenuItemCount(AMenu) - 1 do
    if (GetMenuState(AMenu, I, MF_BYPOSITION) and
      (MF_DISABLED or MF_GRAYED or MF_SEPARATOR) = 0) and
      (GetMenuString(AMenu, I, Texto, Length(Texto), MF_BYPOSITION) > 0) then
    begin
      Sub := GetSubMenu(AMenu, I);
      if Sub <> 0 then
        Menu(B, Sub, APrefijo + string(Texto) + ' / ')
      else
      begin
        Codigo := GetMenuItemID(AMenu, I);
        if (Codigo > 0) and (Codigo <= 65535) then
          Anotar(B, 'm' + UIntToStr(Codigo), APrefijo + string(Texto),
            Codigo, 0);
      end;
    end;
end;

function Botones(AVentana: HWND; ADato: LPARAM): BOOL; stdcall;
var
  B: PBusqueda;
  Texto: array[0..159] of Char;
  Leidos: DWORD_PTR;
  ClaseBoton: string;
  Padre: HWND;
begin
  B := PBusqueda(ADato);
  ClaseBoton := Clase(AVentana);
  if ((ClaseBoton = 'TButton') or (ClaseBoton = 'TcxButton')) and
    IsWindowVisible(AVentana) then
  begin
    Padre := AVentana;
    while (Padre <> 0) and (Padre <> B.Ventana) and
      IsWindowEnabled(Padre) do
      Padre := GetParent(Padre);
    if (Padre = B.Ventana) and
      (SendMessageTimeout(AVentana, WM_GETTEXT, Length(Texto),
        LPARAM(@Texto[0]), SMTO_ABORTIFHUNG, 100, @Leidos) <> 0) and
      (Leidos > 0) then
      Anotar(B^, 'b' + UIntToStr(AVentana), string(Texto), 0, AVentana);
  end;
  Result := not B.Encontrada;
end;

function Buscar(AVentana: HWND; ADato: LPARAM): BOOL; stdcall;
var
  B: PBusqueda;
  Pid: DWORD;
  Tipo: string;
begin
  B := PBusqueda(ADato);
  Tipo := Clase(AVentana);
  if IsWindowVisible(AVentana) and IsWindowEnabled(AVentana) and
    (((B.Programa = 'Contazam') and (Tipo = 'TfrmMtoPrincipal')) or
    ((B.Programa = 'Nominazam') and (Tipo = 'TfrmNominazam'))) and
    EsPrograma(AVentana, B.Programa, Pid) then
  begin
    B.Ventana := AVentana;
    B.Instancia := UIntToStr(Pid) + '/' + UIntToStr(AVentana);
    Menu(B^, GetMenu(AVentana), '');
    if not B.Encontrada then
      EnumChildWindows(AVentana, @Botones, ADato);
  end;
  Result := not B.Encontrada;
end;

function OpcionesSuite(const APrograma, AFiltro, AId: string): string;
var
  B: TBusqueda;
  Anterior, Pregunta, TituloPrevio: string;
  Titulo: array[0..199] of Char;
  Enviado: Boolean;
begin
  B := Default(TBusqueda);
  if SameText(APrograma, 'Contazam') then
    B.Programa := 'Contazam'
  else if SameText(APrograma, 'Nominazam') then
    B.Programa := 'Nominazam';
  B.Filtro := AFiltro;
  B.Id := AId;
  EnumWindows(@Buscar, LPARAM(@B));
  Result := 'Sin coincidencias. Comprueba el programa, los permisos, ' +
    'la ventana principal y el filtro.';
  if (AId = '') and (B.Lista <> '') then
    Result := B.Lista
  else if B.Encontrada then
  begin
    Anterior := B.Opcion;
    GetWindowText(B.Ventana, Titulo, Length(Titulo));
    TituloPrevio := string(Titulo);
    Pregunta := B.Programa + ' · ' + TituloPrevio + sLineBreak +
      '¿Ejecutar «' + Anterior + '» en esta ventana?';
    Result := 'Solicitud cancelada.';
    if MessageBox(0, PChar(Pregunta), 'Asistente de ViraCash',
      MB_YESNO or MB_DEFBUTTON2 or MB_ICONQUESTION or
      MB_SETFOREGROUND) = IDYES then
    begin
      B.Encontrada := False;
      EnumWindows(@Buscar, LPARAM(@B));
      Result := 'La ventana o la opción ha cambiado. Revisa la sesión.';
      if B.Encontrada and (B.Opcion = Anterior) and
        (GetWindowText(B.Ventana, Titulo, Length(Titulo)) > 0) and
        (TituloPrevio = string(Titulo)) then
      begin
        if IsIconic(B.Ventana) then
          ShowWindowAsync(B.Ventana, SW_RESTORE);
        SetForegroundWindow(B.Ventana);
        if B.Boton <> 0 then
          Enviado := PostMessage(B.Boton, BM_CLICK, 0, 0)
        else
          Enviado := PostMessage(B.Ventana, WM_COMMAND, B.Comando, 0);
        if Enviado then
          Result := 'Solicitud enviada a ' + B.Programa +
            '. Verifica el resultado en esa aplicación.';
      end;
    end;
  end;
end;

end.
