{******************************************************************************}
{                                                                              }
{  Módulo: inLibInformeTabular                                                 }
{    Tipo: Informe de gestión                                                  }
{   Fecha: 07/11/2026                                                          }
{   Autor: Alejandro Laorden Hidalgo                                           }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{                                                                              }
{******************************************************************************}
unit inLibInformeTabular;

interface

uses
  frxClass, frxDBSet;

type
  TColumnaInformeTabular = record
    Campo: string;
    Titulo: string;
    Peso: Double;
    Numerica: Boolean;
    Formato: string;
    FormatoExcel: string;
    CampoUnidadExcel: string;
    // Con máscara de origen se conserva la unidad en detalle y totales.
    CampoMascaraUnidadExcel: string;
  end;
  TColumnasInformeTabular = TArray<TColumnaInformeTabular>;

const
  FormatoEuroExcel = '#,##0.00" '#$20AC'"';
  FormatoPorcentajePuntosExcel = '0.00"%"';

function ColumnaInforme(const ACampo, ATitulo: string; APeso: Double;
  const AFormato: string = ''; const AFormatoExcel: string = '';
  const ACampoUnidadExcel: string = ''; const ACampoMascara: string = ''):
  TColumnaInformeTabular;
procedure CrearInformeTabular(AInforme: TfrxReport; ADatos: TfrxDBDataset;
  const ATitulo: string; const AColumnas: TColumnasInformeTabular;
  AVertical: Boolean = False; AUnidadPesoEnPixeles: Double = 0);

implementation

uses
  inLibMsgInformesCliente,
  System.SysUtils, System.Math, Vcl.Graphics, Vcl.Printers,
  System.Classes, frCoreClasses,
  frBaseGraphicsTypes;

function ColumnaInforme(const ACampo, ATitulo: string; APeso: Double;
  const AFormato, AFormatoExcel, ACampoUnidadExcel, ACampoMascara: string):
  TColumnaInformeTabular;
begin
  Result.Campo := ACampo;
  Result.Titulo := ATitulo;
  Result.Peso := APeso;
  Result.Numerica := AFormato <> '';
  Result.Formato := AFormato;
  Result.FormatoExcel := AFormatoExcel;
  Result.CampoUnidadExcel := ACampoUnidadExcel;
  Result.CampoMascaraUnidadExcel := ACampoMascara;
end;

function CrearMemo(ABanda: TfrxBand; const ANombre, ATexto: string;
  AX, AY, AAncho, AAlto: Double): TfrxMemoView;
begin
  Result := TfrxMemoView.Create(ABanda);
  Result.Name := ANombre;
  Result.SetBounds(AX, AY, AAncho, AAlto);
  Result.Text := ATexto;
  Result.Font.Name := 'Arial';
  Result.Font.Size := 8;
  Result.WordWrap := True;
end;

procedure CrearColumnasInforme(ACabecera: TfrxPageHeader;
  ADetalle: TfrxMasterData; ADatos: TfrxDBDataset; AAncho: Double;
  const AColumnas: TColumnasInformeTabular; APrimera, AUltima: Integer;
  const ASufijo: string; AAjustarCabecera: Boolean);
var
  i: Integer;
  dPesos, dX, dAncho, dAltoCabecera: Double;
  oColumna: TColumnaInformeTabular;
  oMemo: TfrxMemoView;
begin
  dPesos := 0;
  for i := APrimera to AUltima do
    dPesos := dPesos + AColumnas[i].Peso;
  dX := 0;
  dAltoCabecera := 40;
  for i := APrimera to AUltima do
  begin
    oColumna := AColumnas[i];
    dAncho := AAncho * oColumna.Peso / dPesos;
    oMemo := CrearMemo(ACabecera, 'Cabecera' + ASufijo + IntToStr(i),
      oColumna.Titulo, dX, 30, dAncho - 3, 40);
    oMemo.Font.Style := [fsBold];
    oMemo.VAlign := vaBottom;
    if oColumna.Numerica then
      oMemo.HAlign := haRight;
    if AAjustarCabecera then
      dAltoCabecera := Max(dAltoCabecera, oMemo.CalcHeight + 2);
    oMemo := CrearMemo(ADetalle, 'Dato' + ASufijo + IntToStr(i), '',
      dX, 0, dAncho - 3, 22);
    oMemo.DataSet := ADatos;
    oMemo.DataField := oColumna.Campo;
    oMemo.StretchMode := smActualHeight;
    if oColumna.Numerica then
    begin
      oMemo.HAlign := haRight;
      oMemo.DisplayFormat.Kind := fkNumeric;
      oMemo.DisplayFormat.FormatStr := oColumna.Formato;
    end;
    dX := dX + dAncho;
  end;
  if dAltoCabecera > 40 then
  begin
    for i := 1 to ACabecera.Objects.Count - 1 do
      TfrxMemoView(ACabecera.Objects[i]).Height := dAltoCabecera;
    ACabecera.Height := dAltoCabecera + 38;
    ADetalle.Top := ACabecera.Height + 2;
  end;
end;

procedure CrearPaginaTabular(AInforme: TfrxReport; ADatos: TfrxDBDataset;
  const ATitulo: string; const AColumnas: TColumnasInformeTabular;
  AVertical: Boolean; APrimera, AUltima: Integer; AAjustarCabecera: Boolean);
var
  oPagina: TfrxReportPage;
  oCabecera: TfrxPageHeader;
  oDetalle: TfrxMasterData;
  oPie: TfrxPageFooter;
  oMemo: TfrxMemoView;
  dAncho: Double;
  sSufijo: string;
begin
  sSufijo := '';
  if APrimera > 0 then
    sSufijo := IntToStr(APrimera) + '_';
  oPagina := TfrxReportPage.Create(AInforme);
  oPagina.Name := 'Pagina' + sSufijo;
  oPagina.SetDefaults;
  if AVertical then
  begin
    oPagina.Orientation := poPortrait;
    oPagina.PaperWidth := 210;
    oPagina.PaperHeight := 297;
  end
  else
  begin
    oPagina.Orientation := poLandscape;
    oPagina.PaperWidth := 297;
    oPagina.PaperHeight := 210;
  end;
  oPagina.LeftMargin := 10;
  oPagina.RightMargin := 10;
  oPagina.TopMargin := 10;
  oPagina.BottomMargin := 10;
  dAncho := (oPagina.PaperWidth - oPagina.LeftMargin -
    oPagina.RightMargin) * fr01cm;
  oCabecera := TfrxPageHeader.Create(oPagina);
  oCabecera.Name := 'CabeceraTabla' + sSufijo;
  oCabecera.Height := 78;
  oMemo := CrearMemo(oCabecera, 'TituloTabla' + sSufijo, ATitulo,
    0, 0, dAncho, 24);
  oMemo.Font.Size := 12;
  oMemo.Font.Style := [fsBold];
  oDetalle := TfrxMasterData.Create(oPagina);
  oDetalle.Name := 'DetalleTabla' + sSufijo;
  oDetalle.Top := 80;
  oDetalle.Height := 24;
  oDetalle.Stretched := True;
  oDetalle.DataSet := ADatos;
  CrearColumnasInforme(oCabecera, oDetalle, ADatos, dAncho, AColumnas,
    APrimera, AUltima, sSufijo, AAjustarCabecera);
  oPie := TfrxPageFooter.Create(oPagina);
  oPie.Name := 'PieTabla' + sSufijo;
  oPie.Top := Max(140, oDetalle.Top + oDetalle.Height + 4);
  oPie.Height := 20;
  CrearMemo(oPie, 'PaginaTabla' + sSufijo, SInformePaginas,
    0, 0, dAncho, 18);
end;

procedure CrearInformeTabular(AInforme: TfrxReport; ADatos: TfrxDBDataset;
  const ATitulo: string; const AColumnas: TColumnasInformeTabular;
  AVertical: Boolean; AUnidadPesoEnPixeles: Double);
const
  ANCHO_MINIMO_COLUMNA = 96;
var
  aRepartidas: TColumnasInformeTabular;
  i, iPrimera: Integer;
  dDisponible, dOcupado: Double;
begin
  AInforme.Clear;
  AInforme.EngineOptions.UseGlobalDataSetList := False;
  AInforme.EnabledDataSets.Add(ADatos);
  AInforme.DataSets.Add(ADatos);
  TfrxDataPage.Create(AInforme).Name := 'Datos';
  if AUnidadPesoEnPixeles > 0 then
  begin
    if AVertical then
      dDisponible := 190 * fr01cm
    else
      dDisponible := 277 * fr01cm;
    aRepartidas := Copy(AColumnas);
    iPrimera := 0;
    dOcupado := 0;
    for i := 0 to High(aRepartidas) do
    begin
      aRepartidas[i].Peso := EnsureRange(
        aRepartidas[i].Peso * AUnidadPesoEnPixeles, ANCHO_MINIMO_COLUMNA,
        dDisponible);
      if (i > iPrimera) and (dOcupado + aRepartidas[i].Peso > dDisponible) then
      begin
        CrearPaginaTabular(AInforme, ADatos, ATitulo, aRepartidas,
          AVertical, iPrimera, i - 1, True);
        iPrimera := i;
        dOcupado := 0;
      end;
      dOcupado := dOcupado + aRepartidas[i].Peso;
    end;
    CrearPaginaTabular(AInforme, ADatos, ATitulo, aRepartidas, AVertical,
      iPrimera, High(aRepartidas), True);
  end
  else
    CrearPaginaTabular(AInforme, ADatos, ATitulo, AColumnas, AVertical,
      0, High(AColumnas), False);
end;

end.
