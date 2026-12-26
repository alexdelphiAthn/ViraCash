unit inMtoModalCarnetCliente;

interface

uses
  Uni;

procedure ConfigurarCarnetConsultoria(AConexion: TUniConnection;
  const AEmpresa: string);
procedure AsociarCarnetConsultoria(AConexion: TUniConnection);
procedure EmitirValeCarnetConsultoria(AConexion: TUniConnection;
  const AEmpresa: string; APedirCodigoCarnet: Boolean = False);

implementation

uses
  System.Classes, System.SysUtils, System.StrUtils, System.UITypes,
  Data.DB, Vcl.Controls, Vcl.Dialogs, Vcl.Forms, Vcl.Graphics,
  cxButtons, cxCheckBox, cxDropDownEdit, cxLabel, cxTextEdit,
  inLibCarnetCliente, inLibErroresBBDD, inLibFamiliasArbol,
  inLibMensajesVcl, inLibMsgCaja, inLibFTicket, inMtoFrmBase, inMtoGenSearch,
  inMtoModalSelFamiliasArbol, inMtoPreviewTicket, UniDataCarnetCliente,
  UniDataBusquedaDatosRepositorio, inLibMsgComun;

const
  MODOS_EMISION: array[0..3] of string = ('I', 'M', 'D', 'P');

type
  TDialogoCarnet = class(TfrmBase)
  protected
    FConexion: TUniConnection;
    function Etiqueta(const ATexto: string; AX, AY: Integer): TcxLabel;
    function Editor(AX, AY, AAncho: Integer;
      const ATexto: string): TcxTextEdit;
    function Boton(const ATexto: string; AX, AY, AAncho: Integer;
      AAccion: TNotifyEvent): TcxButton;
    procedure Botonera(const ATexto: string; AGuardar: TNotifyEvent);
  public
    constructor Create(AConexion: TUniConnection; const ATitulo: string;
      AAlto: Integer); reintroduce;
  end;

  TDialogoReglaCarnet = class(TDialogoCarnet)
  private
    FEmpresa: string;
    FRegla: TReglaCarnetCliente;
    FActiva: TcxCheckBox;
    FPuntos, FMinimo, FEuros, FPlazo: TcxTextEdit;
    FModo: TcxComboBox;
    FUnidadPlazo, FResumenCompra, FResumenCanje: TcxLabel;
    procedure ActualizarModo(Sender: TObject);
    procedure ActualizarFamilias;
    procedure ElegirFamilias(Sender: TObject);
    procedure CopiarFamilias(Sender: TObject);
    procedure Guardar(Sender: TObject);
  public
    constructor Create(AConexion: TUniConnection;
      const AEmpresa: string); reintroduce;
  end;

  TDialogoAsignarCarnet = class(TDialogoCarnet)
  private
    FCliente, FNombre, FCarnetActual: string;
    FCodigo: TcxTextEdit;
    function CambioConfirmado: Boolean;
    procedure Retirar(Sender: TObject);
    procedure Guardar(Sender: TObject);
  public
    constructor Create(AConexion: TUniConnection;
      const ACliente, ANombre: string); reintroduce;
  end;

constructor TDialogoCarnet.Create(AConexion: TUniConnection;
  const ATitulo: string; AAlto: Integer);
begin
  inherited CreateNew(nil);
  FConexion := AConexion;
  Caption := ATitulo;
  BorderStyle := bsDialog;
  Position := poScreenCenter;
  ClientWidth := 560;
  ClientHeight := AAlto;
end;

function TDialogoCarnet.Etiqueta(const ATexto: string;
  AX, AY: Integer): TcxLabel;
begin
  Result := TcxLabel.Create(Self);
  Result.Parent := Self;
  Result.SetBounds(AX, AY, 0, 0);
  Result.Caption := ATexto;
end;

function TDialogoCarnet.Editor(AX, AY, AAncho: Integer;
  const ATexto: string): TcxTextEdit;
begin
  Result := TcxTextEdit.Create(Self);
  Result.Parent := Self;
  Result.SetBounds(AX, AY, AAncho, 24);
  Result.Text := ATexto;
end;

function TDialogoCarnet.Boton(const ATexto: string;
  AX, AY, AAncho: Integer; AAccion: TNotifyEvent): TcxButton;
begin
  Result := TcxButton.Create(Self);
  Result.Parent := Self;
  Result.SetBounds(AX, AY, AAncho, 28);
  Result.Caption := ATexto;
  Result.OnClick := AAccion;
end;

procedure TDialogoCarnet.Botonera(const ATexto: string;
  AGuardar: TNotifyEvent);
var
  oCancelar: TcxButton;
begin
  Boton(ATexto, 288, ClientHeight - 44, 148, AGuardar).Default := True;
  oCancelar := Boton('Cancelar', 444, ClientHeight - 44, 100, nil);
  oCancelar.Cancel := True;
  oCancelar.ModalResult := mrCancel;
end;

constructor TDialogoReglaCarnet.Create(AConexion: TUniConnection;
  const AEmpresa: string);
begin
  inherited Create(AConexion, 'Puntos y canje del carnet', 420);
  FEmpresa := AEmpresa;
  FRegla := LeerReglaCarnet(AConexion, AEmpresa);
  if FRegla.Modo = '' then
  begin
    FRegla.Modo := 'M';
    FRegla.Plazo := 1;
    FRegla.PuntosPorEuro := 1;
    FRegla.Umbral := 100;
    FRegla.EurosPorPunto := 0.05;
  end;

  FActiva := TcxCheckBox.Create(Self);
  FActiva.Parent := Self;
  FActiva.SetBounds(12, 12, 382, 24);
  FActiva.Caption := 'Activar el programa de puntos en esta empresa';
  FActiva.Checked := FRegla.Activa;

  Etiqueta('Acumulación', 16, 51).Style.TextStyle := [fsBold];
  Etiqueta('Puntos por cada euro de compra (IVA incluido)', 16, 81);
  FPuntos := Editor(368, 78, 105, CurrToStr(FRegla.PuntosPorEuro));
  FResumenCompra := Etiqueta('', 16, 115);
  Boton('Elegir familias', 368, 109, 176, ElegirFamilias);

  Etiqueta('Emisión del vale', 16, 157).Style.TextStyle := [fsBold];
  Etiqueta('Puntos mínimos para emitir un vale', 16, 187);
  FMinimo := Editor(368, 184, 105, CurrToStr(FRegla.Umbral));
  Etiqueta('Cuándo se pueden convertir los puntos', 16, 219);
  FModo := TcxComboBox.Create(Self);
  FModo.Parent := Self;
  FModo.SetBounds(280, 216, 264, 24);
  FModo.Properties.DropDownListStyle := lsFixedList;
  FModo.Properties.Items.Add('En cuanto se alcance el mínimo');
  FModo.Properties.Items.Add('Desde el mes siguiente');
  FModo.Properties.Items.Add('Tras unos días desde cada compra');
  FModo.Properties.Items.Add('Tras unos meses desde cada compra');
  FModo.ItemIndex := IndexText(FRegla.Modo, MODOS_EMISION);
  FPlazo := Editor(368, 248, 64, IntToStr(FRegla.Plazo));
  FUnidadPlazo := Etiqueta('', 437, 251);
  FModo.Properties.OnChange := ActualizarModo;
  ActualizarModo(nil);

  Etiqueta('Canje del vale', 16, 280).Style.TextStyle := [fsBold];
  Etiqueta('Valor de cada punto en euros', 16, 310);
  FEuros := Editor(368, 307, 105, FloatToStr(FRegla.EurosPorPunto));
  FResumenCanje := Etiqueta('', 16, 344);
  Boton('Elegir familias', 269, 338, 110, ElegirFamilias).Tag := 1;
  Boton('Usar las de acumulación', 384, 338, 160, CopiarFamilias);
  ActualizarFamilias;
  Botonera('Guardar cambios', Guardar);
end;

procedure TDialogoReglaCarnet.ActualizarModo(Sender: TObject);
begin
  FPlazo.Visible := FModo.ItemIndex in [2, 3];
  FUnidadPlazo.Visible := FPlazo.Visible;
  FUnidadPlazo.Caption := IfThen(FModo.ItemIndex = 2, 'días', 'meses');
end;

procedure TDialogoReglaCarnet.ActualizarFamilias;

  function Resumen(const ASeleccion: string): string;
  begin
    if ASeleccion = '' then
      Result := 'sin seleccionar'
    else
      Result := Format('%d seleccionadas', [Length(ASeleccion.Split([',']))]);
  end;

begin
  FResumenCompra.Caption := 'Familias que suman puntos · ' +
    Resumen(FRegla.FamiliasCompra);
  FResumenCanje.Caption := 'Familias para canjear · ' +
    Resumen(FRegla.FamiliasCanje);
end;

procedure TDialogoReglaCarnet.ElegirFamilias(Sender: TObject);
var
  aFamilias: TFamiliasArbol;
begin
  aFamilias := CrearRepositorioBusquedaDatosUniDAC(FConexion).
    ListarFamiliasArbol;
  if (Sender as TcxButton).Tag = 0 then
    SeleccionarFamiliasArbol(Self, aFamilias, FRegla.FamiliasCompra,
      SAyudaFamiliasCarnet)
  else
    SeleccionarFamiliasArbol(Self, aFamilias, FRegla.FamiliasCanje,
      SAyudaFamiliasCarnet);
  ActualizarFamilias;
end;

procedure TDialogoReglaCarnet.CopiarFamilias(Sender: TObject);
begin
  FRegla.FamiliasCanje := FRegla.FamiliasCompra;
  ActualizarFamilias;
end;

procedure TDialogoReglaCarnet.Guardar(Sender: TObject);
begin
  try
    FRegla.Activa := FActiva.Checked;
    if not TryStrToCurr(Trim(FPuntos.Text), FRegla.PuntosPorEuro) or
       (FRegla.PuntosPorEuro <= 0) then
      raise EValidacionBBDD.Create('Indica cuántos puntos suma cada euro.');
    if not TryStrToCurr(Trim(FMinimo.Text), FRegla.Umbral) or
       (FRegla.Umbral < 0) then
      raise EValidacionBBDD.Create('Indica el mínimo de puntos para el vale.');
    if not TryStrToFloat(Trim(FEuros.Text), FRegla.EurosPorPunto) or
       (FRegla.EurosPorPunto < 0.000001) then
      raise EValidacionBBDD.Create('Indica el valor en euros de cada punto.');
    if FModo.ItemIndex < 0 then
      raise EValidacionBBDD.Create('Elige cuándo se puede emitir el vale.');
    FRegla.Modo := MODOS_EMISION[FModo.ItemIndex];
    FRegla.Plazo := 1;
    if FPlazo.Visible and
       (not TryStrToInt(Trim(FPlazo.Text), FRegla.Plazo) or
        (FRegla.Plazo < 1) or (FRegla.Plazo > 2400)) then
      raise EValidacionBBDD.Create('Indica un plazo de 1 a 2400 ' +
        FUnidadPlazo.Caption + '.');
    if FRegla.Activa and (Trim(FRegla.FamiliasCompra) = '') then
      raise EValidacionBBDD.Create('Elige las familias que suman puntos.');
    if FRegla.Activa and (Trim(FRegla.FamiliasCanje) = '') then
      raise EValidacionBBDD.Create('Elige las familias para canjear el vale.');
    GuardarReglaCarnet(FConexion, FEmpresa, FRegla);
    ShowMessage_fza(Self, SInfoDatosGuardados);
    ModalResult := mrOk;
  except
    on E: EValidacionBBDD do
      ShowMessage_fza(Self, E.Message);
  end;
end;

constructor TDialogoAsignarCarnet.Create(AConexion: TUniConnection;
  const ACliente, ANombre: string);
var
  oCliente: TcxTextEdit;
begin
  inherited Create(AConexion, 'Asociar carnet', 195);
  FCliente := ACliente;
  FNombre := ANombre;
  FCarnetActual := CarnetDeCliente(AConexion, ACliente);
  Etiqueta('Cliente', 16, 12);
  oCliente := Editor(16, 34, 528, ANombre + ' (' + ACliente + ')');
  oCliente.Properties.ReadOnly := True;
  oCliente.TabStop := False;
  if FCarnetActual = '' then
    Etiqueta('Carnet nuevo · escanéalo o deja el campo vacío para crearlo',
      16, 74)
  else
    Etiqueta('Carnet actual · escanea otro código para sustituirlo', 16, 74);
  FCodigo := Editor(16, 98, 528, FCarnetActual);
  FCodigo.Properties.AutoSelect := True;
  Etiqueta('Los carnets físicos llevan un código que empieza por VC-C-.',
    16, 124);
  if FCarnetActual <> '' then
    Boton(SCaptionRetirarCarnet, 16, ClientHeight - 44, 148, Retirar);
  Botonera('Asociar carnet', Guardar);
  ActiveControl := FCodigo;
end;

// FZ-ISSUE-2422: el carnet actual deja de valer, así que se pregunta.
function TDialogoAsignarCarnet.CambioConfirmado: Boolean;
var
  sNuevo: string;
begin
  sNuevo := UpperCase(Trim(FCodigo.Text));
  if (FCarnetActual <> '') and (sNuevo = '') then
    raise EValidacionBBDD.Create(SAvisoCarnetVacio);
  Result := (FCarnetActual = '') or SameText(FCarnetActual, sNuevo) or
    (MessageDlg_fza(Self, Format(SPreguntaSustituirCarnet,
      [FNombre, FCarnetActual, sNuevo]), mtConfirmation, [mbYes, mbNo], 0,
      mbNo) = mrYes);
end;

procedure TDialogoAsignarCarnet.Retirar(Sender: TObject);
begin
  if MessageDlg_fza(Self, Format(SPreguntaRetirarCarnet,
    [FCarnetActual, FNombre]), mtConfirmation, [mbYes, mbNo], 0,
    mbNo) = mrYes then
  begin
    try
      RetirarCarnetCliente(FConexion, FCliente, FCarnetActual);
      ShowMessage_fza(Self, Format(SAvisoCarnetRetirado, [FNombre]));
      ModalResult := mrOk;
    except
      on E: EValidacionBBDD do
        ShowMessage_fza(Self, E.Message);
    end;
  end;
end;

procedure TDialogoAsignarCarnet.Guardar(Sender: TObject);
var
  sCodigo: string;
begin
  try
    if CambioConfirmado then
    begin
      sCodigo := GuardarCarnetCliente(FConexion, FCliente, FCodigo.Text,
        FCarnetActual);
      ShowMessage_fza(Self, Format('Carnet de %s: %s', [FNombre, sCodigo]));
      ModalResult := mrOk;
    end;
  except
    on E: EValidacionBBDD do
    begin
      ShowMessage_fza(Self, E.Message);
      FCodigo.SetFocus;
      FCodigo.SelectAll;
    end;
  end;
end;

procedure ConfigurarCarnetConsultoria(AConexion: TUniConnection;
  const AEmpresa: string);
var
  oDialogo: TDialogoReglaCarnet;
begin
  oDialogo := TDialogoReglaCarnet.Create(AConexion, AEmpresa);
  try
    oDialogo.ShowModal;
  finally
    oDialogo.Free;
  end;
end;

procedure AsociarCarnetConsultoria(AConexion: TUniConnection);
var
  oClientes: TUniQuery;
  oDialogo: TDialogoAsignarCarnet;
  sCliente, sNombre: string;
begin
  sCliente := '';
  oClientes := ConsultarClientesParaCarnet(AConexion);
  try
    if CrearBusquedaVisualMto.EjecutarBusquedaDataSet(
      'Elegir cliente para el carnet', oClientes, 'frmMtoCliSearch') and
      not oClientes.IsEmpty then
    begin
      sCliente := oClientes.FieldByName('Código').AsString;
      sNombre := oClientes.FieldByName('Razón Social').AsString;
    end;
  finally
    oClientes.Free;
  end;
  if sCliente <> '' then
  begin
    oDialogo := TDialogoAsignarCarnet.Create(AConexion, sCliente, sNombre);
    try
      oDialogo.ShowModal;
    finally
      oDialogo.Free;
    end;
  end;
end;

// FZ-ISSUE-2423: antes de convertir los puntos se dice de quién son y
// cuánto valen; un vale pendiente se enseña sin emitir otro.
function EmisionConfirmada(AConexion: TUniConnection;
  const AVale: TValeCarnetCliente; const ACliente: string): Boolean;
var
  sNombre: string;
begin
  sNombre := NombreClienteCarnet(AConexion, ACliente);
  if AVale.EsNuevo then
    Result := MessageDlg_fza(Format(SPreguntaEmitirValeCarnet,
      [sNombre, ACliente, FormatCurr('#,##0.##', AVale.Puntos),
       FormatCurr('#,##0.00', AVale.Importe)]), mtConfirmation,
      [mbYes, mbNo], 0, mbNo) = mrYes
  else
  begin
    ShowMessage_fza(Format(SAvisoValeCarnetPendiente, [sNombre, ACliente,
      FormatCurr('#,##0.00', AVale.Saldo)]));
    Result := True;
  end;
end;

procedure EmitirValeCarnetConsultoria(AConexion: TUniConnection;
  const AEmpresa: string; APedirCodigoCarnet: Boolean);
var
  sCliente, sPregunta: string;
  rResumen: TResumenCarnetTicket;
  oTicket: TTicketTermico;
begin
  sCliente := '';
  sPregunta := 'Código del cliente';
  if APedirCodigoCarnet then
    sPregunta := 'Escanea el carnet o escribe su código de barras';
  if InputQuery_fza('Emitir vale del carnet', sPregunta, sCliente) then
  begin
    if APedirCodigoCarnet then
    begin
      sCliente := BuscarClienteCarnet(AConexion, sCliente);
      if sCliente = '' then
      begin
        ShowMessage_fza('El carnet no está asociado a un cliente activo.');
        Exit;
      end;
    end;
    rResumen := Default(TResumenCarnetTicket);
    sCliente := Trim(sCliente);
    rResumen.Emitido := SolicitarValeCarnet(AConexion, AEmpresa,
      sCliente, True);
    if rResumen.Emitido.Codigo = '' then
      ShowMessage_fza('El cliente no tiene un vale disponible ni puntos ' +
        'suficientes cuyo plazo de emisión haya vencido.')
    else if EmisionConfirmada(AConexion, rResumen.Emitido, sCliente) then
    begin
      if rResumen.Emitido.EsNuevo then
        rResumen.Emitido := SolicitarValeCarnet(AConexion, AEmpresa,
          sCliente);
      oTicket := TTicketTermico.Create('DEBUG');
      try
        oTicket.Inicializar;
        oTicket.EscribirCarnetCliente(rResumen);
        if rResumen.Emitido.Saldo <> rResumen.Emitido.Importe then
          oTicket.TextoColumnas('Saldo disponible',
            FormatCurr('0.00', rResumen.Emitido.Saldo) + ' EUR');
        oTicket.AvanzarYCortarPapel(4);
        VisualizarTicket(oTicket.ObtenerComandos);
      finally
        oTicket.Free;
      end;
    end;
  end;
end;

end.
