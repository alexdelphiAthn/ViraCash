{ Ventana «Exportar a PDF» de los informes: textos corregidos y sin cortar. }
unit inMtoDialogoPdfInforme;

interface

uses
  Winapi.Windows, System.Types, Vcl.Controls, frxExportBaseDialog,
  frxExportPDFDialog;

type
  TDialogoPdfInforme = class(TfrxPDFExportDialog)
  private
    procedure DibujarEstandar(Control: TWinControl; Index: Integer;
      Rect: TRect; State: TOwnerDrawState);
    procedure DibujarFirma(Control: TWinControl; Index: Integer;
      Rect: TRect; State: TOwnerDrawState);
  protected
    procedure InitControlsFromFilter(
      ExportFilter: TfrxBaseDialogExportFilter); override;
  end;

// FastReport escribe en inglés la firma y, entre paréntesis, cómo es:
// «Default (Unknown)» (FZ-ISSUE-2484).
function TextoFirmaPdf(const ATexto: string): string;

implementation

uses
  System.SysUtils, Vcl.StdCtrls, inLibMsgCompras, inLibMsgComun;

function TextoFirmaPdf(const ATexto: string): string;
const
  POR_DEFECTO = 'Default (';

  procedure Cambiar(const AIngles, ANuevo: string);
  begin
    if Result.EndsWith(' (' + AIngles + ')') then
      Result := Result.Substring(0,
        Result.Length - AIngles.Length - 2) + '(' + ANuevo + ')';
  end;

begin
  Result := ATexto;
  Cambiar('Unknown', SPdfFirmaSinDefinir);
  Cambiar('Invisible', SPdfFirmaInvisible);
  Cambiar('Visible', SPdfFirmaVisible);
  Cambiar('Empty', SPdfFirmaVacia);
  if Result.StartsWith(POR_DEFECTO) then
    Result := SPdfFirmaPredeterminada + ' (' +
      Result.Substring(POR_DEFECTO.Length);
end;

procedure TDialogoPdfInforme.DibujarFirma(Control: TWinControl;
  Index: Integer; Rect: TRect; State: TOwnerDrawState);
begin
  DescriptionListBox.Canvas.FillRect(Rect);
  if Index >= 0 then
    DescriptionListBox.Canvas.TextRect(Rect, Rect.Left + 2, Rect.Top,
      TextoFirmaPdf(DescriptionListBox.Items[Index]));
end;

procedure TDialogoPdfInforme.DibujarEstandar(Control: TWinControl;
  Index: Integer; Rect: TRect; State: TOwnerDrawState);
var
  Texto: string;
begin
  // El exportador necesita el nombre original al interpretar el estándar.
  if Index >= 0 then
    Texto := PDFStandardComboBox.Items[Index]
  else
    Texto := PDFStandardComboBox.Text;
  if SameText(Texto, 'None') then
    Texto := SPdfSinEstandarProveedor;
  PDFStandardComboBox.Canvas.FillRect(Rect);
  PDFStandardComboBox.Canvas.TextRect(Rect, Rect.Left + 2, Rect.Top, Texto);
end;

procedure TDialogoPdfInforme.InitControlsFromFilter(
  ExportFilter: TfrxBaseDialogExportFilter);
var
  I, Margen, InicioDerecha: Integer;
  Control: TControl;
begin
  PDFStandardComboBox.OnDrawItem := DibujarEstandar;
  PDFStandardComboBox.Style := Vcl.StdCtrls.csOwnerDrawFixed;
  DescriptionListBox.OnDrawItem := DibujarFirma;
  DescriptionListBox.Style := lbOwnerDrawFixed;
  inherited InitControlsFromFilter(ExportFilter);
  // La traducción de FastReport tiene estos dos rótulos cambiados: el del
  // fondo decía «Abrir después de exportar» (FZ-ISSUE-1818).
  BackgrCB.Caption := SPdfFondoProveedor;
  OpenCB.Caption := SPdfAbrirProveedor;
  PrintOptCB.Caption := SPdfImpresionProveedor;
  IFormsCB.Caption := SPdfFormularioProveedor;
  PartialCB.Caption := SPdfParcialProveedor;
  Margen := MulDiv(100, CurrentPPI, 96);
  InicioDerecha := PrintOptCB.Left;
  ClientWidth := ClientWidth + 2 * Margen;
  GroupQuality.Width := GroupQuality.Width + 2 * Margen;
  OpenCB.Width := OpenCB.Width + 2 * Margen;
  for I := 0 to GroupQuality.ControlCount - 1 do
  begin
    Control := GroupQuality.Controls[I];
    if Control.Left >= InicioDerecha then
      Control.Left := Control.Left + Margen;
    if Control is TCheckBox then
      Control.Width := Control.Width + Margen;
  end;
end;

end.
