{ Reparto en líneas de las etiquetas largas (FZ-ISSUE-2483). }
unit inLibLineasEtiquetasVcl;

interface

uses
  Vcl.Controls;

// Con Windows en UTF-8, DevExpress toma las letras con tilde por caracteres
// orientales y parte la línea detrás de ellas («m / ás»). Se ponen los
// saltos entre palabras, también al cambiar después el texto o el tamaño.
procedure PartirLineasEtiquetas(AControl: TWinControl);

implementation

uses
  Winapi.Windows, Winapi.Messages, System.Classes, Vcl.Graphics, cxLabel,
  inLibMensajesVcl;

type
  // Lo crea y lo libera la propia etiqueta.
  TRepartoLineasEtiqueta = class(TComponent)
  private
    FEtiqueta: TcxLabel;
    FAnterior: TWndMethod;
    FRepartiendo: Boolean;
    FTexto: string;
    procedure ProcesarMensaje(var AMensaje: TMessage);
    procedure Repartir;
  public
    constructor Create(AEtiqueta: TcxLabel); reintroduce;
    destructor Destroy; override;
  end;

constructor TRepartoLineasEtiqueta.Create(AEtiqueta: TcxLabel);
begin
  inherited Create(AEtiqueta);
  FEtiqueta := AEtiqueta;
  FTexto := AEtiqueta.Caption;
  FAnterior := FEtiqueta.WindowProc;
  FEtiqueta.WindowProc := ProcesarMensaje;
  Repartir;
end;

destructor TRepartoLineasEtiqueta.Destroy;
begin
  FEtiqueta.WindowProc := FAnterior;
  inherited;
end;

procedure TRepartoLineasEtiqueta.ProcesarMensaje(var AMensaje: TMessage);
begin
  FAnterior(AMensaje);
  if not FRepartiendo then
  begin
    if AMensaje.Msg = CM_TEXTCHANGED then
      FTexto := FEtiqueta.Caption;
    if (AMensaje.Msg = CM_TEXTCHANGED) or (AMensaje.Msg = WM_SIZE) then
      Repartir;
  end;
end;

procedure TRepartoLineasEtiqueta.Repartir;
const
  MARGEN = 8;
var
  oLienzo: TBitmap;
begin
  // Con tamaño automático, la etiqueta crece con el texto.
  if FEtiqueta.Properties.WordWrap and not FEtiqueta.AutoSize then
  begin
    FRepartiendo := True;
    oLienzo := TBitmap.Create;
    try
      oLienzo.Canvas.Font.Assign(FEtiqueta.Style.GetVisibleFont);
      FEtiqueta.Caption := PartirTextoPorEspacios(oLienzo.Canvas, FTexto,
        FEtiqueta.ClientWidth - FEtiqueta.ScaleValue(MARGEN));
    finally
      oLienzo.Free;
      FRepartiendo := False;
    end;
  end;
end;

function TieneReparto(AEtiqueta: TcxLabel): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 0 to AEtiqueta.ComponentCount - 1 do
    Result := Result or
      (AEtiqueta.Components[i] is TRepartoLineasEtiqueta);
end;

procedure PartirLineasEtiquetas(AControl: TWinControl);
var
  i: Integer;
  oHijo: TControl;
begin
  if GetACP = CP_UTF8 then
    for i := 0 to AControl.ControlCount - 1 do
    begin
      oHijo := AControl.Controls[i];
      if oHijo is TcxLabel then
      begin
        if TcxLabel(oHijo).Properties.WordWrap and
           not TieneReparto(TcxLabel(oHijo)) then
          TRepartoLineasEtiqueta.Create(TcxLabel(oHijo));
      end
      else if oHijo is TWinControl then
        PartirLineasEtiquetas(TWinControl(oHijo));
    end;
end;

end.
