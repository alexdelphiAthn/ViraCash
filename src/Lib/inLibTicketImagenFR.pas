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
  cModeloValePromocionalComun = 'Ticket/ValePromocionalComun';

procedure DisenarModeloTicketFastReport(
  const AFormatos: IRepositorioFormatosImpresion; const AGrupo: string;
  ATipo: TTipoTicketTexto; const AComandos: string);
function ConvertirModeloTicketFastReport(
  const AFormatos: IRepositorioFormatosImpresion; const AGrupo: string;
  ATicket: TTicketTermico; const AComandos: string;
  out AComandosInforme: string): Boolean;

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
  System.Classes, System.Types, System.Generics.Collections, Winapi.Windows,
  Vcl.Graphics, frxDesgn,
  frBaseGraphicsTypes,
  inLibMsgTickets, inLibMensajesVcl, inLibPerfilesUsuarioIntf;

type
  TModeloTicketCajaFastReport = class(TComponent)
  private
    FInforme: TfrxReport;
    FDatos: TfrxUserDataSet;
    FFormatos: IRepositorioFormatosImpresion;
    FContexto: TContextoFormatosImpresion;
    FClave: string;
    FLineas: TArray<string>;
    procedure LeerCampo(const ACampo: string; var AValor: Variant);
    procedure CrearOriginal;
    function Cargar: Boolean;
    function Guardar(AInforme: TfrxReport; AGuardarComo: Boolean): Boolean;
  public
    constructor Create(const AFormatos: IRepositorioFormatosImpresion;
      const AGrupo: string; ATipo: TTipoTicketTexto;
      const ALineas: TArray<string>); reintroduce;
  end;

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
    procedure CargarConOriginal;
    function Cargar: Boolean;
  end;

function CrearPaginaTermica(AInforme: TfrxReport): TfrxReportPage;
begin
  Result := TfrxReportPage.Create(AInforme);
  Result.CreateUniqueName;
  Result.PaperSize := DMPAPER_USER;
  Result.PaperWidth := 80;
  Result.PaperHeight := 200;
  Result.EndlessHeight := True;
  Result.LeftMargin := 4;
  Result.RightMargin := 4;
  Result.TopMargin := 3;
  Result.BottomMargin := 3;
end;

procedure AbrirDisenadorTicket(AInforme: TfrxReport;
  AGuardar: TfrxSaveReportEvent);
var
  oDisenador, oDisenadorAnterior: TfrxDesigner;
begin
  oDisenadorAnterior := frxDesignerComp;
  oDisenador := TfrxDesigner.Create(nil);
  try
    oDisenador.OnSaveReport := AGuardar;
    oDisenador.Restrictions := [drDontCreateReport, drDontLoadReport,
      drDontEditReportScript, drDontEditInternalDatasets];
    AInforme.DesignReport;
  finally
    oDisenador.Free;
    frxDesignerComp := oDisenadorAnterior;
  end;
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
  oPagina := CrearPaginaTermica(FInforme);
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

procedure TValePromocionalFastReport.CargarConOriginal;
var
  sId: string;
begin
  if not Cargar then
  begin
    sId := FId;
    FId := cModeloValePromocionalComun;
    try
      if (sId = FId) or not Cargar then
        CrearOriginal;
    finally
      FId := sId;
    end;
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
  sMensajeMuestra: string;
begin
  sMensajeMuestra := AMensaje;
  if Trim(sMensajeMuestra) = '' then
    sMensajeMuestra := 'Mensaje de prueba del vale';
  oVale := TValePromocionalFastReport.Create(AFormatos, AGrupo, APromocion.Id,
    'DEMO23456789ABCDEF0123456789ABCD', 'CALZADO', '', ATitulo, sMensajeMuestra);
  try
    oVale.CargarConOriginal;
    oVale.FInforme.ReportOptions.Name := APromocion.Nombre;
    if APromocion.Codigo <> '' then
      oVale.FInforme.ReportOptions.Name := APromocion.Codigo + ' - ' +
        APromocion.Nombre;
    AbrirDisenadorTicket(oVale.FInforme, oVale.Guardar);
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

procedure LeerLineasTicket(const AComandos: string;
  out ALineas: TArray<string>; out ACorte: string; out ACompleto: Boolean);
var
  oLineas: TList<string>;
  oTexto: TStringBuilder;
  i, iLongitud, iTotal, j: Integer;
  iImagen: Int64;
  cComando: Char;
  bCerrado: Boolean;

  procedure AgregarLinea(AIncluirVacia: Boolean);
  begin
    if AIncluirVacia or (oTexto.Length > 0) then
      oLineas.Add(oTexto.ToString);
    oTexto.Clear;
  end;

begin
  ACorte := '';
  ACompleto := True;
  bCerrado := False;
  oLineas := TList<string>.Create;
  oTexto := TStringBuilder.Create;
  try
    i := 1;
    iTotal := Length(AComandos);
    while i <= iTotal do
    begin
      if CharInSet(AComandos[i], [#27, #29]) and (i < iTotal) then
      begin
        cComando := AComandos[i + 1];
        iLongitud := 2;
        if AComandos[i] = #27 then
          case cComando of
            '@': ;
            'a', 'E', '-', 'M', 't', 'R': iLongitud := 3;
            'd':
              if i + 2 <= iTotal then
              begin
                iLongitud := 3;
                AgregarLinea(False);
                for j := 1 to Ord(AComandos[i + 2]) do
                  oLineas.Add('');
              end;
            'i', 'm':
              begin
                ACompleto := ACompleto and not bCerrado;
                bCerrado := True;
                ACorte := ACorte + Copy(AComandos, i, 2);
              end;
            'p':
              begin
                iLongitud := 5;
                ACorte := ACorte + Copy(AComandos, i, 5);
              end;
            '*':
              begin
                ACompleto := False;
                iLongitud := iTotal + 1;
                if i + 4 <= iTotal then
                begin
                  iImagen := Ord(AComandos[i + 3]) +
                    256 * Ord(AComandos[i + 4]);
                  if Ord(AComandos[i + 2]) >= 32 then
                    iImagen := iImagen * 3;
                  if iImagen <= iTotal - i - 4 then
                    iLongitud := 5 + Integer(iImagen);
                end;
              end;
          else
            ACompleto := False;
            iLongitud := iTotal + 1;
          end
        else
          case cComando of
            '!', 'B', 'h', 'w', 'H', 'f': iLongitud := 3;
            '(':
              begin
                ACompleto := False;
                iLongitud := iTotal + 1;
                if i + 4 <= iTotal then
                  iLongitud := 5 + Ord(AComandos[i + 3]) +
                    256 * Ord(AComandos[i + 4]);
              end;
            'k':
              begin
                ACompleto := False;
                iLongitud := iTotal + 1;
                if (i + 3 <= iTotal) and (Ord(AComandos[i + 2]) > 6) then
                  iLongitud := 4 + Ord(AComandos[i + 3]);
              end;
            'v':
              begin
                ACompleto := False;
                iLongitud := iTotal + 1;
                if i + 7 <= iTotal then
                begin
                  iImagen := (Ord(AComandos[i + 4]) +
                    256 * Ord(AComandos[i + 5])) *
                    Int64(Ord(AComandos[i + 6]) +
                    256 * Ord(AComandos[i + 7]));
                  if (iImagen >= 0) and (iImagen <= iTotal - i - 7) then
                    iLongitud := 8 + Integer(iImagen);
                end;
              end;
          else
            ACompleto := False;
            iLongitud := iTotal + 1;
          end;
        Inc(i, iLongitud);
      end
      else
      begin
        case AComandos[i] of
          #10: AgregarLinea(True);
          #9: oTexto.Append('    ');
          #13: ;
        else
          if AComandos[i] >= ' ' then
          begin
            ACompleto := ACompleto and not bCerrado;
            oTexto.Append(AComandos[i]);
          end;
        end;
        Inc(i);
      end;
    end;
    AgregarLinea(False);
    while (oLineas.Count > 0) and (Trim(oLineas.Last) = '') do
      oLineas.Delete(oLineas.Count - 1);
    ALineas := oLineas.ToArray;
  finally
    oTexto.Free;
    oLineas.Free;
  end;
end;

constructor TModeloTicketCajaFastReport.Create(
  const AFormatos: IRepositorioFormatosImpresion; const AGrupo: string;
  ATipo: TTipoTicketTexto; const ALineas: TArray<string>);
begin
  inherited Create(nil);
  FFormatos := AFormatos;
  FContexto := ContextoValePromocionalFastReport(AGrupo);
  FClave := 'Ticket/' + ClaveTicketTexto(ATipo);
  FLineas := ALineas;
  FDatos := TfrxUserDataSet.Create(Self);
  FDatos.Name := 'DatosLineasTicket';
  FDatos.UserName := 'LineasTicket';
  FDatos.Fields.Add('Texto');
  FDatos.RangeEnd := reCount;
  FDatos.RangeEndCount := Length(FLineas);
  FDatos.OnGetValue := LeerCampo;
  FInforme := TfrxReport.Create(Self);
  FInforme.EngineOptions.UseGlobalDataSetList := False;
  FInforme.EngineOptions.SilentMode := True;
  FInforme.EnabledDataSets.Add(FDatos);
  FInforme.DataSets.Add(FDatos);
  FInforme.ReportOptions.Name := NombreTicketTexto(ATipo);
end;

procedure TModeloTicketCajaFastReport.LeerCampo(const ACampo: string;
  var AValor: Variant);
begin
  if (FDatos.RecNo >= 0) and (FDatos.RecNo < Length(FLineas)) then
    AValor := FLineas[FDatos.RecNo]
  else
    AValor := '';
end;

procedure TModeloTicketCajaFastReport.CrearOriginal;
const
  cAncho = 72 * 96 / 25.4;
var
  oPagina: TfrxReportPage;
  oCabecera: TfrxReportTitle;
  oDetalle: TfrxMasterData;
  oTexto: TfrxMemoView;
  oSeparador: TfrxLineView;
begin
  FInforme.ScriptLanguage := 'PascalScript';
  FInforme.ScriptText.Text := 'begin end.';
  oPagina := CrearPaginaTermica(FInforme);

  oCabecera := TfrxReportTitle.Create(oPagina);
  oCabecera.Name := 'CabeceraTicket';
  oCabecera.Height := 28;
  oTexto := TfrxMemoView.Create(oCabecera);
  oTexto.Name := 'TituloTicket';
  oTexto.SetBounds(0, 0, cAncho, 23);
  oTexto.Font.Name := 'Tahoma';
  oTexto.Font.Size := 12;
  oTexto.Font.Style := [fsBold];
  oTexto.HAlign := haCenter;
  oTexto.Text := UpperCase(FInforme.ReportOptions.Name);
  oSeparador := TfrxLineView.Create(oCabecera);
  oSeparador.Name := 'SeparadorTicket';
  oSeparador.SetBounds(0, 24, cAncho, 0);

  oDetalle := TfrxMasterData.Create(oPagina);
  oDetalle.Name := 'DetalleTicket';
  oDetalle.DataSet := FDatos;
  oDetalle.Height := 15;
  oDetalle.Stretched := True;
  oTexto := TfrxMemoView.Create(oDetalle);
  oTexto.Name := 'TextoDetalle';
  oTexto.SetBounds(0, 0, cAncho, 15);
  oTexto.Font.Name := 'Consolas';
  oTexto.Font.Size := 8;
  oTexto.WordWrap := True;
  oTexto.StretchMode := smActualHeight;
  oTexto.DataSet := FDatos;
  oTexto.DataField := 'Texto';
end;

function TModeloTicketCajaFastReport.Cargar: Boolean;
var
  oStream: TMemoryStream;
begin
  oStream := TMemoryStream.Create;
  try
    Result := Assigned(FFormatos) and
      FFormatos.Leer(FContexto, FClave, oStream);
    if Result then
    begin
      oStream.Position := 0;
      FInforme.LoadFromStream(oStream);
      FInforme.EngineOptions.SilentMode := True;
    end;
  finally
    oStream.Free;
  end;
end;

function TModeloTicketCajaFastReport.Guardar(AInforme: TfrxReport;
  AGuardarComo: Boolean): Boolean;
var
  rSolicitud: TSolicitudGuardarFormato;
  oStream: TMemoryStream;
begin
  oStream := TMemoryStream.Create;
  try
    rSolicitud := Default(TSolicitudGuardarFormato);
    rSolicitud.Contexto := FContexto;
    rSolicitud.UsuarioGrupo := PERFIL_TODOS;
    rSolicitud.Subclave := FClave;
    rSolicitud.Descripcion := FClave;
    AInforme.SaveToStream(oStream);
    oStream.Position := 0;
    FFormatos.Guardar(rSolicitud, oStream);
    Result := True;
  finally
    oStream.Free;
  end;
end;

procedure DisenarModeloTicketFastReport(
  const AFormatos: IRepositorioFormatosImpresion; const AGrupo: string;
  ATipo: TTipoTicketTexto; const AComandos: string);
var
  oModelo: TModeloTicketCajaFastReport;
  aLineas: TArray<string>;
  sCorte: string;
  bCompleto: Boolean;
begin
  LeerLineasTicket(AComandos, aLineas, sCorte, bCompleto);
  if Length(aLineas) = 0 then
    aLineas := ['EMPRESA DEMO', 'Sucursal DEMO · Caja 01',
      'Documento DEMO-000123', '------------------------------------------'] +
      LineasDetalleMuestraTicket(ATipo);
  oModelo := TModeloTicketCajaFastReport.Create(AFormatos, AGrupo, ATipo,
    aLineas);
  try
    if not oModelo.Cargar then
      oModelo.CrearOriginal;
    AbrirDisenadorTicket(oModelo.FInforme, oModelo.Guardar);
  finally
    oModelo.Free;
  end;
end;

function ConvertirModeloTicketFastReport(
  const AFormatos: IRepositorioFormatosImpresion; const AGrupo: string;
  ATicket: TTicketTermico; const AComandos: string;
  out AComandosInforme: string): Boolean;
var
  aMarcas: TArray<TMarcaTicketTexto>;
  aLineas: TArray<string>;
  sCorte: string;
  bCompleto: Boolean;
  oModelo: TModeloTicketCajaFastReport;
  oSalida: TTicketTermico;
begin
  Result := False;
  AComandosInforme := '';
  if Assigned(ATicket) and Assigned(AFormatos) then
  begin
    aMarcas := ATicket.MarcasTexto;
    if (Length(aMarcas) = 2) and aMarcas[0].EsCabecera and
       (aMarcas[0].Tipo = aMarcas[1].Tipo) and
       not (aMarcas[0].Tipo in [ttVenta, ttValePromocional]) then
    begin
      LeerLineasTicket(AComandos, aLineas, sCorte, bCompleto);
      if bCompleto and (Length(aLineas) > 0) then
      begin
        oModelo := TModeloTicketCajaFastReport.Create(AFormatos, AGrupo,
          aMarcas[0].Tipo, aLineas);
        try
          if not oModelo.Cargar then
            oModelo.CrearOriginal;
          if oModelo.FInforme.PrepareReport then
          begin
            oSalida := TTicketTermico.Create('');
            try
              oSalida.Inicializar;
              Result := AnexarPaginasFastReport(oModelo.FInforme, oSalida);
              if Result then
              begin
                if sCorte <> '' then
                  oSalida.SaltarLineas(4);
                AComandosInforme := oSalida.ObtenerComandos + sCorte;
              end;
            finally
              oSalida.Free;
            end;
          end;
        finally
          oModelo.Free;
        end;
      end;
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
  sModelo: string;
begin
  Result := False;
  sModelo := APagina;
  if sModelo = '' then
    sModelo := cModeloValePromocionalComun;
  oVale := nil;
  oAnexo := nil;
  try
    try
      oVale := TValePromocionalFastReport.Create(AFormatos, AGrupo, sModelo,
        ACodigo, AFamilia, AArticulos, ATitulo, AMensaje);
      oVale.CargarConOriginal;
      if oVale.FInforme.PrepareReport then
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
