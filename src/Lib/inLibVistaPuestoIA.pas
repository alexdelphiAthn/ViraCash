unit inLibVistaPuestoIA;

interface

uses
  Winapi.Windows, System.SysUtils, Vcl.Forms, Vcl.Graphics;

type
  TVentanaPuestoIA = function: TForm of object;

  // Memoria anónima heredada solo por el puesto y su chat. El visor pide
  // un fotograma y no pide el siguiente hasta copiar el anterior.
  TVistaPuestoIA = class
  private
    FMemoria: Pointer;
    FVentana: TVentanaPuestoIA;
    procedure Pintar(AForm: TForm);
  public
    constructor Create(AVentana: TVentanaPuestoIA);
    destructor Destroy; override;
    procedure Actualizar;
  end;

function CrearMemoriaVistaIA: THandle;

implementation

uses
  System.Classes, System.Types, System.Math, System.SyncObjs, Vcl.Controls,
  Vcl.StdCtrls, inLibPuestoIA;

const
  ANCHO_MAX = 1440;
  ALTO_MAX = 900;

type
  // Misma disposición en Actividad.cs, tanto en Win32 como en Win64.
  PFotograma = ^TFotograma;
  TFotograma = record
    Peticion, Publicado, Ancho, Alto: Integer;
    Pixeles: array[0..ANCHO_MAX * ALTO_MAX - 1] of Cardinal;
  end;

function ImprimirVentana(AVentana: HWND; ADC: HDC;
  AOpciones: UINT): BOOL; stdcall;
  external 'user32.dll' name 'PrintWindow';

function CrearMemoriaVistaIA: THandle;
var
  Seguridad: TSecurityAttributes;
begin
  Seguridad := Default(TSecurityAttributes);
  Seguridad.nLength := SizeOf(Seguridad);
  Seguridad.bInheritHandle := True;
  Result := CreateFileMapping(INVALID_HANDLE_VALUE, @Seguridad,
    PAGE_READWRITE, 0, SizeOf(TFotograma), nil);
  if Result = 0 then
    RaiseLastOSError;
end;

constructor TVistaPuestoIA.Create(AVentana: TVentanaPuestoIA);
var
  Mapa: THandle;
begin
  inherited Create;
  FVentana := AVentana;
  if EsPuestoIA and ParamStr(3).StartsWith('--vista=') then
  begin
    Mapa := THandle(StrToUInt64Def(Copy(ParamStr(3), 9, MaxInt), 0));
    if Mapa <> 0 then
    try
      FMemoria := MapViewOfFile(Mapa, FILE_MAP_WRITE, 0, 0,
        SizeOf(TFotograma));
    finally
      CloseHandle(Mapa);
    end;
  end;
end;

destructor TVistaPuestoIA.Destroy;
begin
  if FMemoria <> nil then
    UnmapViewOfFile(FMemoria);
  inherited;
end;

function Protegido(AControl: TWinControl): Boolean;
var
  I: Integer;
  Nombre: string;
begin
  Nombre := LowerCase(AControl.Name + ' ' + AControl.ClassName);
  Result := Nombre.Contains('logon') or Nombre.Contains('password') or
    Nombre.Contains('credencial') or Nombre.Contains('clave') or
    Nombre.Contains('contras') or Nombre.Contains('ajustesia') or
    Nombre.Contains('apikey') or Nombre.Contains('token') or
    ((AControl is TEdit) and (TEdit(AControl).PasswordChar <> #0));
  I := 0;
  while not Result and (I < AControl.ControlCount) do
  begin
    if (AControl.Controls[I] is TWinControl) and
      AControl.Controls[I].Visible then
      Result := Protegido(TWinControl(AControl.Controls[I]));
    Inc(I);
  end;
end;

procedure TVistaPuestoIA.Pintar(AForm: TForm);
var
  Original, Reducida, Fuente: TBitmap;
  Escala: Double;
  I, Ancho, Alto: Integer;
  F: PFotograma;
begin
  F := FMemoria;
  Ancho := AForm.Width;
  Alto := AForm.Height;
  if (Ancho > 0) and (Alto > 0) and (Ancho <= 8192) and (Alto <= 8192)
    and (Ancho * Int64(Alto) <= 18000000) and not Protegido(AForm) then
  begin
    Original := TBitmap.Create;
    Reducida := nil;
    try
      Original.PixelFormat := pf32bit;
      Original.SetSize(Ancho, Alto);
      // Solo se pinta el formulario VCL de este proceso, nunca la pantalla.
      if not ImprimirVentana(AForm.Handle, Original.Canvas.Handle, 2) then
        AForm.PaintTo(Original.Canvas, 0, 0);
      Fuente := Original;
      Escala := Min(ANCHO_MAX / Ancho, ALTO_MAX / Alto);
      if Escala < 1 then
      begin
        Reducida := TBitmap.Create;
        Reducida.PixelFormat := pf32bit;
        Reducida.SetSize(Max(1, Round(Ancho * Escala)),
          Max(1, Round(Alto * Escala)));
        Reducida.Canvas.StretchDraw(Rect(0, 0, Reducida.Width,
          Reducida.Height), Original);
        Fuente := Reducida;
      end;
      for I := 0 to Fuente.Height - 1 do
        Move(Fuente.ScanLine[I]^, F.Pixeles[I * Fuente.Width],
          Fuente.Width * 4);
      F.Ancho := Fuente.Width;
      F.Alto := Fuente.Height;
    finally
      Reducida.Free;
      Original.Free;
    end;
  end;
end;

procedure TVistaPuestoIA.Actualizar;
var
  F: PFotograma;
  Numero: Integer;
  Ventana: TForm;
begin
  F := FMemoria;
  if F <> nil then
  begin
    Numero := TInterlocked.CompareExchange(F.Peticion, 0, 0);
    if Numero <> F.Publicado then
    begin
      F.Ancho := 0;
      F.Alto := 0;
      if Numero = 0 then
        FillChar(F.Pixeles, SizeOf(F.Pixeles), 0)
      else
      try
        Ventana := FVentana();
        if Assigned(Ventana) and Ventana.Showing and
          not (csDestroying in Ventana.ComponentState) and
          (Ventana.WindowState <> wsMinimized) then
          Pintar(Ventana);
      except
        // Una vista no disponible no debe interrumpir operaciones del puesto.
        on E: Exception do
          F.Ancho := -1;
      end;
      TInterlocked.Exchange(F.Publicado, Numero);
    end;
  end;
end;

end.
