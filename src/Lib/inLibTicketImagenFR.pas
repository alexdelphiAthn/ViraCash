{******************************************************************************}
{                                                                              }
{  Módulo:       inLibTicketImagenFR                                           }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       03/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Ticket de caja diseñado en FastReport e impreso como imagen: las páginas  }
{    preparadas se dibujan al ancho de la impresora térmica (576 puntos,       }
{    80 mm a 203 ppp), se recorta el blanco final y se envían como raster      }
{    ESC/POS (GS v 0), seguidas de corte y apertura de cajón.                  }
{                                                                              }
{    Los formatos de ticket son formatos de factura (frmPrintFac) cuyo nombre  }
{    empieza por cPrefijoFormatoTicket (inLibCajaParam).                       }
{******************************************************************************}
unit inLibTicketImagenFR;

interface

uses
  System.SysUtils, frxClass, inLibFTicket, inLibPlantillasTicketTexto,
  inLibImpresionPersistenciaIntf;

const
  cAnchoPuntosTicket = 576;

// Añade al ticket las páginas preparadas de AInforme como imagen, el avance
// con corte. El cajón es opcional para documentos ajenos a un cobro.
// False si el informe no tiene páginas.
function ComponerTicketDesdeInforme(AInforme: TfrxReport;
  ATicket: TTicketTermico; AAbrirCajon: Boolean = True;
  const ACodigoBarras: string = '';
  const ALineasCliente: TArray<string> = nil;
  const AEscribirAnexos: TProc<TTicketTermico> = nil): Boolean;

function ContextoValePromocionalFastReport(const AGrupo: string):
  TContextoFormatosImpresion;
procedure DisenarValePromocionalFastReport(
  const AFormatos: IRepositorioFormatosImpresion; const AGrupo: string;
  const APromocion: TTicketPromocionDiseno; const ATitulo, AMensaje: string);
function AnexarValePromocionalFastReport(
  const AFormatos: IRepositorioFormatosImpresion; const AGrupo: string;
  ATicket: TTicketTermico; const APagina, ACodigo, AFamilia,
  AArticulos, ATitulo, AMensaje: string): Boolean;

implementation

uses
  System.Classes, System.Types, Winapi.Windows, Vcl.Graphics, frxDesgn,
  frBaseGraphicsTypes,
  inLibMsgTickets, inLibMensajesVcl, inLibPerfilesUsuarioIntf;

type
  TValePromocionalFastReport = class(TComponent)
  private
    FInforme: TfrxReport;
    FDatos: TfrxUserDataSet;
    FFormatos: IRepositorioFormatosImpresion;
    FContexto: TContextoFormatosImpresion;
    FId, FCodigo, FRestriccion, FTitulo, FMensaje: string;
    procedure LeerCampo(const ACampo: string; var AValor: Variant);
    procedure CrearOriginal;
    function Guardar(AInforme: TfrxReport; AGuardarComo: Boolean): Boolean;
  public
    constructor Create(const AFormatos: IRepositorioFormatosImpresion;
      const AGrupo, AId, ACodigo, AFamilia, AArticulos, ATitulo,
      AMensaje: string); reintroduce;
    function Cargar: Boolean;
  end;

function ContextoValePromocionalFastReport(const AGrupo: string):
  TContextoFormatosImpresion;
begin
  Result := Default(TContextoFormatosImpresion);
  Result.Informe := 'FastReport/' + PerfilGrupoTicket(AGrupo);
  Result.Todos := PERFIL_TODOS;
end;

constructor TValePromocionalFastReport.Create(
  const AFormatos: IRepositorioFormatosImpresion; const AGrupo, AId,
  ACodigo, AFamilia, AArticulos, ATitulo, AMensaje: string);
begin
  inherited Create(nil);
  FFormatos := AFormatos;
  FContexto := ContextoValePromocionalFastReport(AGrupo);
  FId := AId;
  FCodigo := ACodigo;
  if AArticulos <> '' then
    FRestriccion := Format(STicketValePromocionalArticulos, [AArticulos])
  else
    FRestriccion := Format(STicketValePromocionalFamilia, [AFamilia]);
  FTitulo := Trim(ATitulo);
  if FTitulo = '' then
    FTitulo := STicketValePromocional;
  FMensaje := AMensaje;
  FDatos := TfrxUserDataSet.Create(Self);
  FDatos.UserName := 'Vale';
  FDatos.Fields.AddStrings(['Titulo', 'Codigo', 'Restriccion', 'Mensaje']);
  FDatos.OnGetValue := LeerCampo;
  FInforme := TfrxReport.Create(Self);
  FInforme.EngineOptions.SilentMode := True;
  FInforme.DataSets.Add(FDatos);
end;

procedure TValePromocionalFastReport.LeerCampo(const ACampo: string;
  var AValor: Variant);
begin
  if SameText(ACampo, 'Titulo') then
    AValor := FTitulo
  else if SameText(ACampo, 'Codigo') then
    AValor := FCodigo
  else if SameText(ACampo, 'Restriccion') then
    AValor := FRestriccion
  else if SameText(ACampo, 'Mensaje') then
    AValor := FMensaje;
end;

procedure TValePromocionalFastReport.CrearOriginal;
const
  cMilimetro = 96 / 25.4;
var
  oPagina: TfrxReportPage;
  oBanda: TfrxReportTitle;
  iY: Integer;

  procedure Linea(const ANombre, ATexto: string; AAlto, AFuente: Integer;
    ANegrita: Boolean);
  var
    oTexto: TfrxMemoView;
  begin
    oTexto := TfrxMemoView.Create(oBanda);
    oTexto.CreateUniqueName;
    oTexto.Name := ANombre;
    oTexto.Top := iY;
    oTexto.Width := 72 * cMilimetro;
    oTexto.Height := AAlto;
    oTexto.Font.Name := 'Arial';
    oTexto.Font.Size := AFuente;
    if ANegrita then
      oTexto.Font.Style := [fsBold];
    oTexto.HAlign := haCenter;
    oTexto.StretchMode := smActualHeight;
    oTexto.ShiftMode := smAlways;
    oTexto.Text := ATexto;
    Inc(iY, AAlto + 3);
  end;

begin
  FInforme.ScriptLanguage := 'PascalScript';
  FInforme.ScriptText.Text := 'begin end.';
  oPagina := TfrxReportPage.Create(FInforme);
  oPagina.CreateUniqueName;
  oPagina.PaperSize := DMPAPER_USER;
  oPagina.PaperWidth := 80;
  oPagina.PaperHeight := 200;
  oPagina.EndlessHeight := True;
  oPagina.LeftMargin := 4;
  oPagina.RightMargin := 4;
  oPagina.TopMargin := 3;
  oPagina.BottomMargin := 3;
  oBanda := TfrxReportTitle.Create(oPagina);
  oBanda.CreateUniqueName;
  oBanda.Stretched := True;
  iY := 0;
  Linea('TituloVale', '[Vale."Titulo"]', 24, 13, True);
  Linea('EtiquetaCodigo', STicketValePromocionalCodigo, 18, 9, False);
  Linea('CodigoVale', '[Vale."Codigo"]', 21, 11, True);
  Linea('RestriccionVale', '[Vale."Restriccion"]', 22, 10, False);
  Linea('MensajeVale', '[Vale."Mensaje"]', 18, 9, False);
  oBanda.Height := iY;
end;

function TValePromocionalFastReport.Cargar: Boolean;
var
  oStream: TMemoryStream;
begin
  oStream := TMemoryStream.Create;
  try
    Result := FFormatos.Leer(FContexto, FId, oStream);
    if Result then
      FInforme.LoadFromStream(oStream);
  finally
    oStream.Free;
  end;
end;

function TValePromocionalFastReport.Guardar(AInforme: TfrxReport;
  AGuardarComo: Boolean): Boolean;
var
  oStream: TMemoryStream;
  rSolicitud: TSolicitudGuardarFormato;
  oObjeto: TObject;
  oMemo: TfrxMemoView;
  bCodigo, bRestriccion: Boolean;

  function UsaCampo(const ACampo: string): Boolean;
  begin
    Result := ((oMemo.DataSet = FDatos) and SameText(oMemo.DataField, ACampo))
      or (Pos('vale."' + LowerCase(ACampo) + '"', LowerCase(oMemo.Text)) > 0);
  end;
begin
  bCodigo := False;
  bRestriccion := False;
  for oObjeto in AInforme.AllObjects do
    if (oObjeto is TfrxMemoView) and TfrxMemoView(oObjeto).Visible then
    begin
      oMemo := TfrxMemoView(oObjeto);
      bCodigo := bCodigo or UsaCampo('Codigo');
      bRestriccion := bRestriccion or UsaCampo('Restriccion');
    end;
  Result := bCodigo and bRestriccion;
  if not Result then
  begin
    ShowMessage_fza('El vale debe incluir los campos Codigo y Restriccion.');
    Exit;
  end;
  oStream := TMemoryStream.Create;
  try
    rSolicitud := Default(TSolicitudGuardarFormato);
    rSolicitud.Contexto := FContexto;
    rSolicitud.UsuarioGrupo := PERFIL_TODOS;
    rSolicitud.Subclave := FId;
    rSolicitud.Descripcion := FId;
    AInforme.SaveToStream(oStream);
    oStream.Position := 0;
    FFormatos.Guardar(rSolicitud, oStream);
  finally
    oStream.Free;
  end;
end;

procedure DisenarValePromocionalFastReport(
  const AFormatos: IRepositorioFormatosImpresion; const AGrupo: string;
  const APromocion: TTicketPromocionDiseno; const ATitulo, AMensaje: string);
var
  oVale: TValePromocionalFastReport;
  oDisenador, oDisenadorAnterior: TfrxDesigner;
begin
  oVale := TValePromocionalFastReport.Create(AFormatos, AGrupo, APromocion.Id,
    'DEMO23456789ABCDEF0123456789ABCD', 'CALZADO', '', ATitulo, AMensaje);
  try
    if not oVale.Cargar then
      oVale.CrearOriginal;
    oDisenadorAnterior := frxDesignerComp;
    oDisenador := TfrxDesigner.Create(nil);
    try
      oDisenador.OnSaveReport := oVale.Guardar;
      oDisenador.Restrictions := [drDontCreateReport, drDontLoadReport,
        drDontEditReportScript, drDontEditInternalDatasets];
      oVale.FInforme.ReportOptions.Name := APromocion.Codigo + ' - ' +
        APromocion.Nombre;
      oVale.FInforme.DesignReport;
    finally
      oDisenador.Free;
      frxDesignerComp := oDisenadorAnterior;
    end;
  finally
    oVale.Free;
  end;
end;

// Última fila con algún punto oscuro; -1 si la imagen está en blanco.
function UltimaFilaConTinta(ABitmap: TBitmap): Integer;
var
  y, x: Integer;
  pFila: PByte;
begin
  Result := -1;
  for y := ABitmap.Height - 1 downto 0 do
  begin
    pFila := ABitmap.ScanLine[y];
    for x := 0 to ABitmap.Width - 1 do
    begin
      if (pFila[0] < 200) or (pFila[1] < 200) or (pFila[2] < 200) then
        Exit(y);
      Inc(pFila, 3);
    end;
  end;
end;

function AnexarPaginasFastReport(AInforme: TfrxReport;
  ATicket: TTicketTermico): Boolean;
const
  cMargenFinalPuntos = 16;
var
  oPagina: TBitmap;
  rTamano: TPoint;
  dEscala: Double;
  iPagina, iUltima: Integer;
begin
  Result := False;
  if (AInforme = nil) or (AInforme.PreviewPages.Count = 0) then
    Exit;
  for iPagina := 0 to AInforme.PreviewPages.Count - 1 do
  begin
    rTamano := AInforme.PreviewPages.PageSize[iPagina];
    if rTamano.X <= 0 then
      Continue;
    dEscala := cAnchoPuntosTicket / rTamano.X;
    oPagina := TBitmap.Create;
    try
      oPagina.PixelFormat := pf24bit;
      oPagina.SetSize(cAnchoPuntosTicket, Round(rTamano.Y * dEscala));
      oPagina.Canvas.Brush.Color := clWhite;
      oPagina.Canvas.FillRect(Rect(0, 0, oPagina.Width, oPagina.Height));
      AInforme.PreviewPages.DrawPage(iPagina, oPagina.Canvas,
        dEscala, dEscala, 0, 0);
      // El papel es continuo: fuera el blanco sobrante de la página.
      iUltima := UltimaFilaConTinta(oPagina);
      if iUltima < 0 then
        Continue;
      if iUltima + cMargenFinalPuntos < oPagina.Height then
        oPagina.Height := iUltima + cMargenFinalPuntos;
      ATicket.ImprimirImagenRaster(oPagina);
      Result := True;
    finally
      FreeAndNil(oPagina);
    end;
  end;
end;

function AnexarValePromocionalFastReport(
  const AFormatos: IRepositorioFormatosImpresion; const AGrupo: string;
  ATicket: TTicketTermico; const APagina, ACodigo, AFamilia,
  AArticulos, ATitulo, AMensaje: string): Boolean;
var
  oVale: TValePromocionalFastReport;
  oAnexo: TTicketTermico;
begin
  Result := False;
  if APagina = '' then
    Exit;
  oVale := nil;
  oAnexo := nil;
  try
    try
      oVale := TValePromocionalFastReport.Create(AFormatos, AGrupo, APagina,
        ACodigo, AFamilia, AArticulos, ATitulo, AMensaje);
      if oVale.Cargar and oVale.FInforme.PrepareReport then
      begin
        oAnexo := TTicketTermico.Create('');
        if AnexarPaginasFastReport(oVale.FInforme, oAnexo) then
        begin
          ATicket.EscribirTexto(oAnexo.ObtenerComandos);
          Result := True;
        end;
      end;
    except
      on E: Exception do
        OutputDebugString(PChar('FastReport vale promocional: ' + E.Message));
    end;
  finally
    oAnexo.Free;
    oVale.Free;
  end;
end;

function ComponerTicketDesdeInforme(AInforme: TfrxReport;
  ATicket: TTicketTermico; AAbrirCajon: Boolean;
  const ACodigoBarras: string; const ALineasCliente: TArray<string>;
  const AEscribirAnexos: TProc<TTicketTermico>): Boolean;
var
  Linea: string;
begin
  Result := (AInforme <> nil) and (AInforme.PreviewPages.Count > 0);
  if not Result then
    Exit;
  AnexarPaginasFastReport(AInforme, ATicket);
  for Linea in ALineasCliente do
    ATicket.EscribirLinea(Linea);
  if Trim(ACodigoBarras) <> '' then
  begin
    ATicket.SaltarLineas(1);
    ATicket.ImprimirEAN13Nativo(ACodigoBarras);
  end;
  if Assigned(AEscribirAnexos) then
    AEscribirAnexos(ATicket);
  ATicket.AvanzarYCortarPapel(4);
  if AAbrirCajon then
    ATicket.AbrirCajon;
end;

end.
