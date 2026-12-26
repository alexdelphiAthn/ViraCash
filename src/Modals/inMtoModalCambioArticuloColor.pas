{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoModalCambioArticuloColor                                 }
{    Tipo:       Formulario (Modal)                                            }
{ Versión:       1.0.0                                                         }
{   Fecha:       21/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Permite cambiar el código de un artículo o un valor de color.             }
{******************************************************************************}
unit inMtoModalCambioArticuloColor;

interface

uses
  System.Actions, System.Classes, System.SysUtils, System.UITypes,
  Vcl.ActnList, Vcl.Controls, Vcl.Dialogs, Vcl.ExtCtrls, Vcl.Forms,
  cxButtons, cxContainer, cxControls, cxEdit, cxGraphics, cxGroupBox,
  cxLabel, cxLookAndFeelPainters, cxLookAndFeels, cxTextEdit,
  inMtoFrmBase, inLibCambioArticuloColorIntf,
  inLibCambioArticuloColorHistoricoConsultaIntf;

type
  TfrmModalCambioArticuloColor = class(TfrmBase)
    pnlPrincipal: TPanel;
    lblIntroduccion: TcxLabel;
    gbArticulo: TcxGroupBox;
    lblArticuloAntiguo: TcxLabel;
    txtArticuloAntiguo: TcxTextEdit;
    lblArticuloNuevo: TcxLabel;
    txtArticuloNuevo: TcxTextEdit;
    btnCambiarArticulo: TcxButton;
    lblFichaArticuloAntiguo: TcxLabel;
    lblFichaArticuloNuevo: TcxLabel;
    gbColor: TcxGroupBox;
    lblColorAntiguo: TcxLabel;
    txtColorAntiguo: TcxTextEdit;
    lblColorNuevo: TcxLabel;
    txtColorNuevo: TcxTextEdit;
    btnCambiarColor: TcxButton;
    lblFichaColorAntiguo: TcxLabel;
    lblFichaColorNuevo: TcxLabel;
    tmrFichas: TTimer;
    lblAdvertencia: TcxLabel;
    pnlBotones: TPanel;
    btnHistorico: TcxButton;
    btnCerrar: TcxButton;
    alAcciones: TActionList;
    actCambiarArticulo: TAction;
    actCambiarColor: TAction;
    actHistorico: TAction;
    actCerrar: TAction;
    procedure FormCreate(Sender: TObject);
    procedure actCambiarArticuloExecute(Sender: TObject);
    procedure actCambiarColorExecute(Sender: TObject);
    procedure actHistoricoExecute(Sender: TObject);
    procedure actCerrarExecute(Sender: TObject);
    procedure CodigoChange(Sender: TObject);
    procedure tmrFichasTimer(Sender: TObject);
  private
    FServicio: IServicioCambioArticuloColor;
    FConsultaHistorico: IConsultaCambioArticuloColorHistorico;
    FUsuario: string;
    function ConfirmarCambio(
      const ATipo, AOrigen, ADestino, AAvisoFusion: string): Boolean;
    function AvisoFusion(
      const ACodigo: string;
      AEsArticulo: Boolean): string;
    function ConfirmarFusionArticulo(
      const AOrigen, ADestino: string): Boolean;
    function ConfirmarFusionColor(
      const AOrigen, ADestino: string): Boolean;
    function MensajeReparo(
      AReparo: TReparoCambioArticuloColor;
      const AAnterior, ANuevo: string;
      AEsArticulo: Boolean): string;
    function EsCorrectoAntesDePreguntar(
      AReparo: TReparoCambioArticuloColor;
      AAntiguo, ANuevo: TcxTextEdit;
      AEsArticulo: Boolean): Boolean;
    function TextoFichaAntigua(
      const ACodigo: string;
      const AFicha: TFichaCodigoCambio;
      AEsArticulo: Boolean): string;
    function TextoFichaNueva(
      const ACodigo: string;
      const AFicha: TFichaCodigoCambio;
      AEsArticulo: Boolean): string;
    procedure MostrarFichas;
    function CodigoConDescripcion(const ACodigo: string): string;
    function MensajeResultado(
      const AResultado: TResultadoCambioArticuloColor): string;
    function TipoMensajeResultado(
      const AResultado: TResultadoCambioArticuloColor): TMsgDlgType;
    procedure CambiarArticulo;
    procedure CambiarColor;
    procedure MostrarErrorInesperado(const AMensaje: string);
    procedure MostrarHistorico;
    procedure MostrarResultado(
      const AResultado: TResultadoCambioArticuloColor);
  public
    class procedure Ejecutar(
      AOwner: TComponent;
      const AServicio: IServicioCambioArticuloColor;
      const AConsultaHistorico: IConsultaCambioArticuloColorHistorico;
      const AUsuario: string);
  end;

implementation

uses
  inLibMensajesVcl,
  inMtoModalCambioArticuloColorHistorico, inLibMsgCambioArticuloColor;

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass);
begin
end;

function TfrmModalCambioArticuloColor.ConfirmarFusionArticulo(
  const AOrigen, ADestino: string): Boolean;
begin
  Result := MessageDlg_fza(
    Format(SPreguntaFusionarArticulo, [ADestino, AOrigen]),
    mtWarning,
    [mbYes, mbNo],
    0,
    mbNo) = mrYes;
end;

function TfrmModalCambioArticuloColor.ConfirmarFusionColor(
  const AOrigen, ADestino: string): Boolean;
begin
  Result := MessageDlg_fza(
    Format(SPreguntaFusionarColor, [ADestino, AOrigen]),
    mtWarning,
    [mbYes, mbNo],
    0,
    mbNo) = mrYes;
end;

class procedure TfrmModalCambioArticuloColor.Ejecutar(
  AOwner: TComponent;
  const AServicio: IServicioCambioArticuloColor;
  const AConsultaHistorico: IConsultaCambioArticuloColorHistorico;
  const AUsuario: string);
var
  oFormulario: TfrmModalCambioArticuloColor;
begin
  if not Assigned(AServicio) then
    raise EArgumentNilException.Create('AServicio');
  if not Assigned(AConsultaHistorico) then
    raise EArgumentNilException.Create('AConsultaHistorico');
  oFormulario := TfrmModalCambioArticuloColor.Create(AOwner);
  try
    oFormulario.FServicio := AServicio;
    oFormulario.FConsultaHistorico := AConsultaHistorico;
    oFormulario.FUsuario := Trim(AUsuario);
    oFormulario.ShowModal;
  finally
    oFormulario.FConsultaHistorico := nil;
    oFormulario.FServicio := nil;
    FreeAndNil(oFormulario);
  end;
end;

procedure TfrmModalCambioArticuloColor.FormCreate(Sender: TObject);
begin
  inherited;
  KeyPreview := True;
  Position := poMainFormCenter;
end;

// Vacío si el código nuevo está libre. Uno desactivado no llega aquí.
function TfrmModalCambioArticuloColor.AvisoFusion(
  const ACodigo: string;
  AEsArticulo: Boolean): string;
begin
  Result := '';
  if AEsArticulo then
  begin
    if FServicio.ConsultarArticulo(ACodigo).EsActivo then
      Result := Format(SAvisoCambioArticuloFusiona, [ACodigo]);
  end
  else if FServicio.ConsultarColor(ACodigo).EsActivo then
    Result := Format(SAvisoCambioColorFusiona, [ACodigo]);
  if Result <> '' then
    Result := sLineBreak + sLineBreak + Result;
end;

function TfrmModalCambioArticuloColor.ConfirmarCambio(
  const ATipo, AOrigen, ADestino, AAvisoFusion: string): Boolean;
var
  sPregunta: string;
begin
  sPregunta := Format(
    SPreguntaConfirmarCambio,
    [ATipo, AOrigen, ADestino]);
  if SameText(ATipo, STipoColorCambio) then
    sPregunta := sPregunta + SAdvertenciaCambioColor;
  Result := MessageDlg_fza(
    sPregunta + AAvisoFusion,
    mtConfirmation,
    [mbYes, mbNo],
    0,
    mbNo) = mrYes;
end;

function TfrmModalCambioArticuloColor.MensajeReparo(
  AReparo: TReparoCambioArticuloColor;
  const AAnterior, ANuevo: string;
  AEsArticulo: Boolean): string;
begin
  case AReparo of
    rcacFaltaAntiguo:
      if AEsArticulo then
        Result := SErrorCambioArticuloFaltaAntiguo
      else
        Result := SErrorCambioColorFaltaAntiguo;
    rcacFaltaNuevo:
      if AEsArticulo then
        Result := SErrorCambioArticuloFaltaNuevo
      else
        Result := SErrorCambioColorFaltaNuevo;
    rcacIguales:
      Result := SErrorCambioCodigosIguales;
    rcacConBarra:
      Result := SErrorCambioCodigoConBarra;
    rcacAntiguoNoExiste:
      if AEsArticulo then
        Result := Format(SErrorCambioArticuloAntiguoNoExiste, [AAnterior])
      else
        Result := Format(SErrorCambioColorAntiguoNoExiste, [AAnterior]);
    rcacNuevoDesactivado:
      if AEsArticulo then
        Result := Format(SErrorCambioArticuloNuevoDesactivado, [ANuevo])
      else
        Result := Format(SErrorCambioColorNuevoDesactivado, [ANuevo]);
  else
    Result := '';
  end;
end;

// FZ-ISSUE-2404: avisa de lo que falta antes de pedir la confirmación y
// deja el cursor donde hay que corregir.
function TfrmModalCambioArticuloColor.EsCorrectoAntesDePreguntar(
  AReparo: TReparoCambioArticuloColor;
  AAntiguo, ANuevo: TcxTextEdit;
  AEsArticulo: Boolean): Boolean;
begin
  Result := AReparo = rcacNinguno;
  if not Result then
  begin
    MessageDlg_fza(
      MensajeReparo(
        AReparo,
        Trim(AAntiguo.Text),
        Trim(ANuevo.Text),
        AEsArticulo),
      mtWarning,
      [mbOK],
      0);
    if AReparo in [rcacFaltaAntiguo, rcacAntiguoNoExiste] then
      AAntiguo.SetFocus
    else
      ANuevo.SetFocus;
  end;
end;

function TfrmModalCambioArticuloColor.TextoFichaAntigua(
  const ACodigo: string;
  const AFicha: TFichaCodigoCambio;
  AEsArticulo: Boolean): string;
begin
  if ACodigo = '' then
    Result := ''
  else if not AFicha.EsActivo then
    Result := SInfoCambioCodigoNoExiste
  else if AEsArticulo then
    Result := AFicha.Descripcion
  else
    Result := Format(SInfoCambioColorVariantes, [AFicha.Variantes]);
end;

function TfrmModalCambioArticuloColor.TextoFichaNueva(
  const ACodigo: string;
  const AFicha: TFichaCodigoCambio;
  AEsArticulo: Boolean): string;
begin
  if ACodigo = '' then
    Result := ''
  else if AFicha.EsActivo and AEsArticulo then
    Result := Format(SInfoCambioArticuloSeFusiona, [AFicha.Descripcion])
  else if AFicha.EsActivo then
    Result := SInfoCambioColorSeFusiona
  else if AFicha.EsRegistrado then
    Result := SInfoCambioCodigoDesactivado
  else if AEsArticulo then
    Result := SInfoCambioCodigoLibre
  else
    Result := SInfoCambioColorLibre;
end;

procedure TfrmModalCambioArticuloColor.MostrarFichas;
var
  sAntiguo: string;
  sNuevo: string;
begin
  sAntiguo := Trim(txtArticuloAntiguo.Text);
  sNuevo := Trim(txtArticuloNuevo.Text);
  lblFichaArticuloAntiguo.Caption := TextoFichaAntigua(
    sAntiguo, FServicio.ConsultarArticulo(sAntiguo), True);
  lblFichaArticuloNuevo.Caption := TextoFichaNueva(
    sNuevo, FServicio.ConsultarArticulo(sNuevo), True);
  sAntiguo := Trim(txtColorAntiguo.Text);
  sNuevo := Trim(txtColorNuevo.Text);
  lblFichaColorAntiguo.Caption := TextoFichaAntigua(
    sAntiguo, FServicio.ConsultarColor(sAntiguo), False);
  lblFichaColorNuevo.Caption := TextoFichaNueva(
    sNuevo, FServicio.ConsultarColor(sNuevo), False);
end;

procedure TfrmModalCambioArticuloColor.CodigoChange(Sender: TObject);
begin
  // Espera a que se deje de escribir para no consultar en cada tecla.
  tmrFichas.Enabled := False;
  tmrFichas.Enabled := True;
end;

procedure TfrmModalCambioArticuloColor.tmrFichasTimer(Sender: TObject);
begin
  tmrFichas.Enabled := False;
  if Assigned(FServicio) then
    MostrarFichas;
end;

// «ZQ139A - Zapato de salón»: lo que se cambia, sin dudas.
function TfrmModalCambioArticuloColor.CodigoConDescripcion(
  const ACodigo: string): string;
var
  sDescripcion: string;
begin
  Result := ACodigo;
  sDescripcion := FServicio.ConsultarArticulo(ACodigo).Descripcion;
  if sDescripcion <> '' then
    Result := Result + ' - ' + sDescripcion;
end;

procedure TfrmModalCambioArticuloColor.CambiarArticulo;
var
  oResultado: TResultadoCambioArticuloColor;
  sAnterior: string;
  sNuevo: string;
begin
  sAnterior := Trim(txtArticuloAntiguo.Text);
  sNuevo := Trim(txtArticuloNuevo.Text);
  if EsCorrectoAntesDePreguntar(
       FServicio.ComprobarArticulo(sAnterior, sNuevo),
       txtArticuloAntiguo, txtArticuloNuevo, True) and
     ConfirmarCambio(STipoArticuloCambio,
       CodigoConDescripcion(sAnterior), CodigoConDescripcion(sNuevo),
       AvisoFusion(sNuevo, True)) then
  begin
    try
      Screen.Cursor := crHourGlass;
      try
        oResultado := FServicio.CambiarArticulo(
          sAnterior,
          sNuevo,
          FUsuario);
      finally
        Screen.Cursor := crDefault;
      end;
      if (oResultado.Motivo = mcacDestinoYaExiste) and
         ConfirmarFusionArticulo(sAnterior, sNuevo) then
      begin
        Screen.Cursor := crHourGlass;
        try
          oResultado := FServicio.FusionarArticulo(
            sAnterior,
            sNuevo,
            FUsuario);
        finally
          Screen.Cursor := crDefault;
        end;
      end;
      MostrarResultado(oResultado);
      if oResultado.EsCorrecto then
      begin
        txtArticuloAntiguo.Clear;
        txtArticuloNuevo.Clear;
        txtArticuloAntiguo.SetFocus;
      end;
    except
      on E: Exception do
        MostrarErrorInesperado(E.Message);
    end;
  end;
end;

procedure TfrmModalCambioArticuloColor.CambiarColor;
var
  oResultado: TResultadoCambioArticuloColor;
  sAnterior: string;
  sNuevo: string;
begin
  sAnterior := Trim(txtColorAntiguo.Text);
  sNuevo := Trim(txtColorNuevo.Text);
  if EsCorrectoAntesDePreguntar(
       FServicio.ComprobarColor(sAnterior, sNuevo),
       txtColorAntiguo, txtColorNuevo, False) and
     ConfirmarCambio(STipoColorCambio, sAnterior, sNuevo,
       AvisoFusion(sNuevo, False)) then
  begin
    try
      Screen.Cursor := crHourGlass;
      try
        oResultado := FServicio.CambiarColor(
          sAnterior,
          sNuevo,
          FUsuario);
      finally
        Screen.Cursor := crDefault;
      end;
      if (oResultado.Motivo = mcacDestinoYaExiste) and
         ConfirmarFusionColor(sAnterior, sNuevo) then
      begin
        Screen.Cursor := crHourGlass;
        try
          oResultado := FServicio.FusionarColor(
            sAnterior,
            sNuevo,
            FUsuario);
        finally
          Screen.Cursor := crDefault;
        end;
      end;
      MostrarResultado(oResultado);
      if oResultado.EsCorrecto then
      begin
        txtColorAntiguo.Clear;
        txtColorNuevo.Clear;
        txtColorAntiguo.SetFocus;
      end;
    except
      on E: Exception do
        MostrarErrorInesperado(E.Message);
    end;
  end;
end;

function TfrmModalCambioArticuloColor.MensajeResultado(
  const AResultado: TResultadoCambioArticuloColor): string;
begin
  case AResultado.Motivo of
    mcacNinguno:
      Result := Format(
        SInfoCambioCorrecto,
        [AResultado.UnidadesAfectadas,
         FormatFloat('#,##0.###', AResultado.Existencias)]);
    mcacDatosInvalidos:
      Result := SErrorDatosCambioInvalidos;
    mcacOrigenNoExiste:
      Result := SErrorOrigenCambioNoExiste;
    mcacDestinoYaExiste:
      Result := SErrorDestinoCambioYaExiste;
    mcacExistenVentas:
      Result := SErrorVentasImpidenCambio;
    mcacColisionUnidades:
      Result := SErrorColisionUnidadesCambio;
    mcacDatosInconsistentes:
      Result := SErrorDatosCambioInconsistentes;
    mcacIntegracionExterna:
      Result := SErrorIntegracionExternaCambio;
    else
      Result := SErrorCambioDesconocido;
  end;
  if (not AResultado.EsCorrecto) and
     (Trim(AResultado.Detalle) <> '') then
  begin
    Result := Result + sLineBreak + sLineBreak + AResultado.Detalle;
  end;
end;

function TfrmModalCambioArticuloColor.TipoMensajeResultado(
  const AResultado: TResultadoCambioArticuloColor): TMsgDlgType;
begin
  case AResultado.Motivo of
    mcacNinguno:
      Result := mtInformation;
    mcacDatosInvalidos,
    mcacOrigenNoExiste,
    mcacDestinoYaExiste:
      Result := mtWarning;
    mcacExistenVentas,
    mcacColisionUnidades,
    mcacDatosInconsistentes,
    mcacIntegracionExterna:
      Result := mtError;
    else
      Result := mtError;
  end;
end;

procedure TfrmModalCambioArticuloColor.MostrarErrorInesperado(
  const AMensaje: string);
begin
  MessageDlg_fza(
    Format(SErrorCambioInesperado, [AMensaje]),
    mtError,
    [mbOK],
    0);
end;

procedure TfrmModalCambioArticuloColor.MostrarHistorico;
begin
  TfrmModalHistoricoArtColor.Ejecutar(
    Self,
    FConsultaHistorico);
end;

procedure TfrmModalCambioArticuloColor.MostrarResultado(
  const AResultado: TResultadoCambioArticuloColor);
begin
  MessageDlg_fza(
    MensajeResultado(AResultado),
    TipoMensajeResultado(AResultado),
    [mbOK],
    0);
end;

procedure TfrmModalCambioArticuloColor.actCambiarArticuloExecute(
  Sender: TObject);
begin
  CambiarArticulo;
end;

procedure TfrmModalCambioArticuloColor.actCambiarColorExecute(
  Sender: TObject);
begin
  CambiarColor;
end;

procedure TfrmModalCambioArticuloColor.actHistoricoExecute(
  Sender: TObject);
begin
  MostrarHistorico;
end;

procedure TfrmModalCambioArticuloColor.actCerrarExecute(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

initialization
  ForceReferenceToClass(TfrmModalCambioArticuloColor);
end.
