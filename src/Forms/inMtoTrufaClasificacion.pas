unit inMtoTrufaClasificacion;

interface

uses
  System.Classes, System.SysUtils, Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls,
  cxTextEdit, cxButtons, cxLabel, cxDropDownEdit, cxCheckBox, inMtoFrmBase,
  inLibTrufaClasificacion, inLibControladorTrufa, UniDataTrufaClasificacion;

type
  TEditorTrufaSeleccionCompleta = class(TcxTextEdit)
  private
    FUltimoDobleClic: UInt64;
  protected
    procedure DblClick; override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
  end;

  TfrmTrufaClasificacion = class(TfrmBase)
  private
    FDatos: TDatosTrufa;
    FControl: TControladorTrufa;
    FOrigen: TAportesTrufa;
    FGrupo: string;
    FModelo: TClasificacionTrufa;
    FPesos: array[1..8] of TcxTextEdit;
    FMotivo: TcxTextEdit;
    FSaldo, FEstadoClasificacion: TcxLabel;
    FConfirmar: TcxButton;
    procedure LeerClasificacion;
    procedure Actualizar(Sender: TObject);
    procedure Guardar(Sender: TObject);
    procedure Anular(Sender: TObject);
    procedure Preparar;
  public
    class procedure Abrir(AOwner: TComponent; ADatos: TDatosTrufa;
      const AControl: TControladorTrufa; const AOrigen: TAportesTrufa);
  end;

  TfrmReenvasarRecogida = class(TfrmBase)
    pnlCategoria: TPanel;
    lblCategoria: TcxLabel;
    Categoria: TcxComboBox;
    lblPlan: TcxLabel;
    chkRepartirTodo: TcxCheckBox;
    sbOrigenes: TScrollBox;
    pnlDatos: TPanel;
    lblNeto: TcxLabel;
    NetoAgrupado: TcxTextEdit;
    lblTara: TcxLabel;
    Tara: TcxTextEdit;
    lblUnidades: TcxLabel;
    Unidades: TcxTextEdit;
    lblUbicacion: TcxLabel;
    Lugar: TcxTextEdit;
    pnlBotones: TPanel;
    chkEtiquetas: TcxCheckBox;
    btnCerrar: TcxButton;
    btnCrearEnvases: TcxButton;
    procedure GuardarEnvases(Sender: TObject);
  private
    Datos: TDatosTrufa;
    Control: TControladorTrufa;
    Aportes: TAportesTrufa;
    Cajas, Pesos: TArray<TcxTextEdit>;
    Clave: string;
    Saldos: TAportesTrufa;
    SaldoSeleccionado: Int64;
    Plan: TPlanEnvasesTrufa;
    ActualizandoPlan: Boolean;
    EnvasesCreados: TArray<string>;
    procedure Preparar(ADatos: TDatosTrufa; const AControl: TControladorTrufa;
      const AOrigen: TAportesTrufa);
    procedure ActualizarEnvasado(Sender: TObject);
    procedure ActualizarEtiqueta(Sender: TObject);
  end;

function Reenvasar(AOwner: TComponent; ADatos: TDatosTrufa;
  const AControl: TControladorTrufa; const AOrigen: TAportesTrufa;
  out AEtiquetar: Boolean): TArray<string>;

function AvisarValidacionRecogida(E: Exception): Boolean;

implementation

uses
  System.UITypes, System.Math, Winapi.Windows, Vcl.Dialogs, Uni,
  Data.DB, Vcl.StdCtrls, inLibErroresBBDD,
  inLibMensajesVcl, inLibPosicionFormulario;

function AvisarValidacionRecogida(E: Exception): Boolean;
var
  Mensaje: string;
begin
  Mensaje := E.Message;
  Result := (E is EValidacionRecogida) or (E is EConvertError) or
    (E is EValidacionBBDD);
  if not Result and (E is EUniError) then
    Result := ObtenerMensajeValidacionBBDD(EUniError(E).ErrorCode,
      E.Message, Mensaje);
  if Result then
    MessageDlg_fza(Mensaje, mtWarning, [mbOK], 0);
end;

{$R *.dfm}
{$R inMtoTrufaReenvasado.dfm}

const
  TitulosPeso: array[1..8] of string = ('Primera', 'Segunda', 'Tercera',
    'Trozos', 'Industria', 'Pérdida de peso', 'Desperdicio', 'Otra merma');

function RevisarAntesDePesar(const AOrigen: TAportesTrufa;
  AClasificar: Boolean): Boolean;
var
  Aviso: string;
begin
  Result := True;
  if (Length(AOrigen) > 1) and MismaAgrupacion(AOrigen) and AClasificar then
    Exit(MessageDlg(Format(SPreguntaTrufaClasificarAgrupacion,
      [AOrigen[0].Agrupacion, Length(AOrigen)]), mtConfirmation,
      [mbYes, mbNo], 0, mbNo) = mrYes);
  if (Length(AOrigen) > 1) and not MismaAgrupacion(AOrigen) then
  begin
    if AClasificar then
      Aviso := SAvisoTrufaClasificarMezcla
    else
      Aviso := SAvisoTrufaPesarAntesDeMezclar;
    Result := MessageDlg(Format(SAvisoTrufaLotesSeleccionados,
      [Length(AOrigen)]) + sLineBreak + sLineBreak + Aviso + sLineBreak +
      sLineBreak + SAvisoTrufaRiesgosMezcla +
      sLineBreak + sLineBreak + SPreguntaTrufaContinuarVariosLotes,
      mtWarning, [mbYes, mbNo], 0, mbNo) = mrYes;
  end;
end;

function AutorizarMezcla(AOwner: TComponent; const AOrigen: TAportesTrufa;
  const AFilas: TRepartoTrufa; AUnidades: Integer): Boolean;
const
  Categoria: array[1..8] of string = ('Primera', 'Segunda', 'Tercera',
    'Trozos', 'Industria', 'Pérdida', 'Desperdicio', 'Otra merma');
var
  F: TForm;
  Texto: TMemo;
  Aceptar, Volver: TcxButton;
  I, J: Integer;
  Total: Int64;
  Linea: string;
begin
  Result := True;
  if (Length(AOrigen) > 1) and not MismaAgrupacion(AOrigen) then
  begin
    F := TForm.CreateNew(AOwner);
    try
      F.Caption := STituloTrufaRevisarOrigenesMezcla;
      F.Position := poOwnerFormCenter;
      F.ClientWidth := 750;
      F.ClientHeight := 508;
      Texto := TMemo.Create(F);
      Texto.Parent := F;
      Texto.SetBounds(18, 12, 712, 436);
      Texto.ScrollBars := ssVertical;
      Texto.ReadOnly := True;
      Texto.Font.Name := 'Segoe UI';
      Texto.Font.Size := 11;
      Texto.Lines.Add(SInfoTrufaCambiosMezcla);
      Texto.Lines.Add('');
      if Length(AFilas) > 0 then
      begin
        Texto.Lines.Add(SInfoTrufaRepartoCategoriasMezcla);
        Texto.Lines.Add(SInfoTrufaCosteOrigenMezcla);
      end
      else
        Texto.Lines.Add(Format(SInfoTrufaEnvasesMezcla, [AUnidades]));
      Texto.Lines.Add('');
      Texto.Lines.Add(SInfoTrufaRiesgoRetirada);
      Texto.Lines.Add(SInfoTrufaRevisionRetirada);
      Texto.Lines.Add('');
      Total := 0;
      for I := 0 to High(AOrigen) do
        Inc(Total, AOrigen[I].Gramos);
      for I := 0 to High(AOrigen) do
      begin
        Texto.Lines.Add(Format('%s    %.3f kg    %.2f %%',
          [AOrigen[I].Lote, AOrigen[I].Gramos / 1000,
           AOrigen[I].Gramos / Total * 100]));
        if Length(AFilas) > 0 then
        begin
          Linea := '';
          for J := 1 to 8 do
            if AFilas[I].Pesos[J] > 0 then
              Linea := Linea + Categoria[J] + ' ' +
                IntToStr(AFilas[I].Pesos[J]) + ' g    ';
          Texto.Lines.Add(Linea);
        end;
      end;
      Texto.SelStart := 0;
      Volver := TcxButton.Create(F);
      Volver.Parent := F;
      Volver.SetBounds(312, 458, 202, 36);
      Volver.Caption := SCaptionTrufaVolverSinMezcla;
      Volver.Cancel := True;
      Volver.Default := True;
      Volver.ModalResult := mrCancel;
      Aceptar := TcxButton.Create(F);
      Aceptar.Parent := F;
      Aceptar.SetBounds(526, 458, 202, 36);
      Aceptar.Caption := SCaptionTrufaConfirmarMezcla;
      Aceptar.ModalResult := mrOk;
      F.ActiveControl := Volver;
      Result := F.ShowModal = mrOk;
    finally
      F.Free;
    end;
  end;
end;

function Editor(AForm: TForm; const ATitulo, AValor: string;
  X, Y, Ancho: Integer; AContenedor: TWinControl = nil): TcxTextEdit;
var
  L: TcxLabel;
begin
  if AContenedor = nil then
    AContenedor := AForm;
  L := TcxLabel.Create(AForm);
  L.Parent := AContenedor;
  if AContenedor <> AForm then
    L.Transparent := True;
  L.Caption := ATitulo;
  L.SetBounds(AForm.ScaleValue(X), AForm.ScaleValue(Y),
    AForm.ScaleValue(Ancho), AForm.ScaleValue(20));
  Result := TEditorTrufaSeleccionCompleta.Create(AForm);
  Result.Parent := AContenedor;
  Result.SetBounds(AForm.ScaleValue(X), AForm.ScaleValue(Y + 23),
    AForm.ScaleValue(Ancho), AForm.ScaleValue(26));
  Result.Text := AValor;
end;

function Boton(AForm: TForm; const ATitulo: string; X, Y: Integer;
  AAccion: TNotifyEvent): TcxButton;
begin
  Result := TcxButton.Create(AForm);
  Result.Parent := AForm;
  Result.SetBounds(AForm.ScaleValue(X), AForm.ScaleValue(Y),
    AForm.ScaleValue(150), AForm.ScaleValue(34));
  Result.Caption := ATitulo;
  Result.OnClick := AAccion;
end;

procedure TEditorTrufaSeleccionCompleta.DblClick;
begin
  inherited;
  FUltimoDobleClic := GetTickCount64;
end;

procedure TEditorTrufaSeleccionCompleta.MouseUp(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if (Button = mbLeft) and not Properties.ReadOnly and
     ((Text = '0') or ((FUltimoDobleClic <> 0) and
       (GetTickCount64 - FUltimoDobleClic <= GetDoubleClickTime))) then
    SelectAll;
end;

procedure TfrmTrufaClasificacion.LeerClasificacion;
var
  I: Integer;
  PesoKg: Double;
begin
  for I := Low(FPesos) to High(FPesos) do
  begin
    if not TryStrToFloat(FPesos[I].Text, PesoKg) then
      raise EConvertError.CreateFmt(SErrorTrufaPesoValidoCategoria,
        [TitulosPeso[I]]);
    FModelo.Pesos[I] := Gramos(PesoKg);
  end;
  FModelo.Motivo := FMotivo.Text;
end;

procedure TfrmTrufaClasificacion.Actualizar(Sender: TObject);
var
  MotivoBloqueo: string;
begin
  FConfirmar.Enabled := False;
  try
    LeerClasificacion;
    FSaldo.Caption := Format(SInfoTrufaDiferenciaPeso, [FModelo.Entrada / 1000, FModelo.Util / 1000,
      FModelo.Diferencia]);
    MotivoBloqueo := FModelo.MotivoBloqueoConfirmacion;
    FEstadoClasificacion.Caption := MotivoBloqueo;
    FConfirmar.Enabled := MotivoBloqueo = '';
    if FConfirmar.Enabled and (Trim(FModelo.Motivo) = '') and
       (FModelo.Entrada > FModelo.Util) then
      FEstadoClasificacion.Caption := Format(SInfoTrufaMermaRegistrada,
        [FModelo.MotivoRegistrado]);
  except
    on E: EConvertError do
    begin
      FSaldo.Caption := '';
      FEstadoClasificacion.Caption := E.Message;
    end;
  end;
end;

procedure TfrmTrufaClasificacion.Guardar(Sender: TObject);
var
  Confirmar, GuardarCambios: Boolean;
begin
  try
    Confirmar := Sender = FConfirmar;
    LeerClasificacion;
    FControl.Validar(FModelo, Confirmar);
    if Confirmar then
      GuardarCambios := AutorizarMezcla(Self, FOrigen,
        Repartir(FModelo, FOrigen), 1)
    else
      GuardarCambios := MessageDlg_fza(
        SPreguntaTrufaGuardarBorrador,
        mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes;
    if GuardarCambios then
    begin
      FDatos.Clasificar(FModelo, FOrigen, FGrupo, Confirmar);
      if Confirmar then
        MessageDlg_fza(SInfoTrufaClasificacionConfirmada, mtInformation, [mbOK], 0)
      else
        MessageDlg_fza(SInfoTrufaBorradorGuardado,
          mtInformation, [mbOK], 0);
      ModalResult := mrOk;
    end;
  except
    on E: Exception do
      if not AvisarValidacionRecogida(E) then
        raise;
  end;
end;

procedure TfrmTrufaClasificacion.Anular(Sender: TObject);
begin
  FControl.ExigirEdicion;
  if MessageDlg(SPreguntaTrufaAnularClasificacion,
    mtConfirmation,
      [mbYes, mbNo], 0) = mrYes then
  begin
    FDatos.Anular(FOrigen[0].Clave);
    ModalResult := mrOk;
  end;
end;

procedure TfrmTrufaClasificacion.Preparar;
var
  Q: TUniQuery;
  I, J, NumBorradores, Previos: Integer;
  Lotes: string;
  Existe, Confirmada: Boolean;
  GrupoPrevio: string;
  L: TcxLabel;
  Cerrar: TcxButton;
begin
  Caption := STituloTrufaClasificarPorPeso;
  FGrupo := TGUID.NewGuid.ToString;
  Q := TUniQuery.Create(Self);
  Existe := False;
  Confirmada := False;
  Lotes := '';
  GrupoPrevio := '';
  NumBorradores := 0;
  Previos := 0;
  for I := 0 to High(FOrigen) do
  begin
    Lotes := Lotes + FOrigen[I].Lote + '  ';
    Inc(FModelo.Entrada, FOrigen[I].Gramos);
    FDatos.Abrir(Q, ctClasificacion, FOrigen[I].Lote);
    if not Q.IsEmpty then
    begin
      Existe := True;
      FOrigen[I].Clave := Q.FieldByName('CLAVE').AsString;
      Confirmada := Q.FieldByName('ESTADO').AsString = 'CONFIRMADA';
      if Confirmada and (Length(FOrigen) > 1) then
        raise EValidacionRecogida.Create(SErrorTrufaSeleccionarPendientes);
      if Q.FieldByName('GRUPO').AsString <> '' then
      begin
        if (GrupoPrevio <> '') and
           (GrupoPrevio <> Q.FieldByName('GRUPO').AsString) then
          raise EValidacionRecogida.Create(SErrorTrufaTodosLotesBorrador);
        Previos := Q.FieldByName('ORIGENES').AsInteger;
        Inc(NumBorradores);
        GrupoPrevio := Q.FieldByName('GRUPO').AsString;
        FGrupo := GrupoPrevio;
      end;
      FModelo.Motivo := Q.FieldByName('MOTIVO').AsString;
      for J := 1 to 8 do
      begin
        Inc(FModelo.Pesos[J], Gramos(Q.FieldByName('KG').AsFloat));
        Q.Next;
      end;
    end;
  end;
  if not Confirmada and (GrupoPrevio <> '') and
     ((NumBorradores <> Previos) or
      ((NumBorradores <> Length(FOrigen)) and not MismaAgrupacion(FOrigen))) then
    raise EValidacionRecogida.Create(SErrorTrufaSeleccionNoCoincide);
  if Confirmada then
    FModelo.Estado := ecConfirmada;
  L := TcxLabel.Create(Self);
  L.Parent := Self;
  L.SetBounds(ScaleValue(18), ScaleValue(12), ScaleValue(686),
    ScaleValue(25));
  if MismaAgrupacion(FOrigen) then
    L.Caption := Format(SCaptionTrufaAgrupacion, [FOrigen[0].Agrupacion])
  else
    L.Caption := Format(SCaptionTrufaLotes, [Lotes]);
  L.Hint := Lotes;
  L.ShowHint := True;
  for I := 1 to 8 do
  begin
    FPesos[I] := Editor(Self, TitulosPeso[I],
      FloatToStr(FModelo.Pesos[I] / 1000), 18 + ((I-1) mod 4)*172,
      52 + ((I-1) div 4)*65, 155);
    FPesos[I].Properties.AutoSelect := True;
    FPesos[I].Properties.ReadOnly := Confirmada;
  end;
  FMotivo := Editor(Self, SCaptionTrufaMotivoMerma, FModelo.Motivo,
    18, 184, 670);
  FMotivo.Properties.ReadOnly := Confirmada;
  FSaldo := TcxLabel.Create(Self);
  FSaldo.Parent := Self;
  FSaldo.SetBounds(ScaleValue(18), ScaleValue(242), ScaleValue(680),
    ScaleValue(24));
  FEstadoClasificacion := TcxLabel.Create(Self);
  FEstadoClasificacion.Parent := Self;
  FEstadoClasificacion.SetBounds(ScaleValue(18), ScaleValue(268),
    ScaleValue(680), ScaleValue(24));
  Boton(Self, SCaptionTrufaAnularClasificacion, 18, 302, Anular).Enabled :=
    Existe and (Length(FOrigen) = 1);
  Boton(Self, SCaptionTrufaGuardarBorrador, 358, 302, Guardar).Enabled :=
    not Confirmada;
  FConfirmar := Boton(Self, SCaptionTrufaConfirmar, 538, 302, Guardar);
  Cerrar := Boton(Self, SCaptionTrufaCerrar, 188, 302, nil);
  Cerrar.Cancel := True;
  Cerrar.ModalResult := mrCancel;
  for I := 1 to 8 do
    FPesos[I].Properties.OnChange := Actualizar;
  FMotivo.Properties.OnChange := Actualizar;
  Actualizar(Self);
end;

class procedure TfrmTrufaClasificacion.Abrir(AOwner: TComponent;
  ADatos: TDatosTrufa; const AControl: TControladorTrufa;
  const AOrigen: TAportesTrufa);
var
  F: TfrmTrufaClasificacion;
begin
  AControl.ExigirEdicion;
  F := TfrmTrufaClasificacion.Create(AOwner);
  try
    F.FDatos := ADatos;
    F.FControl := AControl;
    F.FOrigen := Copy(AOrigen);
    F.Preparar;
    if RevisarAntesDePesar(AOrigen, True) then
      F.ShowModal;
  finally
    F.Free;
  end;
end;

procedure TfrmReenvasarRecogida.ActualizarEnvasado(Sender: TObject);
var
  Saldo: TAporteTrufa;
  Cantidad, Peso: Int64;
  Kilos: Double;
  Resumen, NetoCalculado: string;
  PorPeso, ProponerUnidades, CantidadValida: Boolean;
begin
  if not ActualizandoPlan then
  begin
    ActualizandoPlan := True;
    try
      if Sender = NetoAgrupado then
        chkRepartirTodo.Checked := False;
      PorPeso := not chkRepartirTodo.Checked;
      ProponerUnidades := PorPeso and (Sender <> Unidades);
      SaldoSeleccionado := 0;
      for Saldo in Saldos do
        if SameText(Saldo.Sku, Categoria.Text) then
          Inc(SaldoSeleccionado, Saldo.Gramos);
      Cantidad := 0;
      Peso := 0;
      Plan := Default(TPlanEnvasesTrufa);
      Resumen := '';
      try
        CantidadValida := ProponerUnidades or
          (TryStrToInt64(Unidades.Text, Cantidad) and (Cantidad > 0));
        if not PorPeso then
          Peso := 0
        else if TryStrToFloat(NetoAgrupado.Text, Kilos) then
          Peso := Gramos(Kilos);
        if CantidadValida and (not PorPeso or (Peso > 0)) then
          Plan := PlanificarEnvases(SaldoSeleccionado, Cantidad, Peso);
        if ProponerUnidades then
          Unidades.Text := IntToStr(Plan.Unidades)
        else if not PorPeso then
        begin
          NetoCalculado := '';
          if Plan.Unidades > 0 then
          begin
            NetoCalculado := FormatFloat('0.000', Plan.Neto / 1000);
            if Plan.UnidadesConGramoExtra > 0 then
              NetoCalculado := NetoCalculado + ' / ' +
                FormatFloat('0.000', (Plan.Neto + 1) / 1000);
          end;
          NetoAgrupado.Text := NetoCalculado;
        end;
        if Plan.Unidades > MAX_ENVASES_POR_ALTA then
          Resumen := Format(SInfoTrufaMaxEnvases,
            [MAX_ENVASES_POR_ALTA])
        else if Plan.Unidades > 0 then
          Resumen := Format(SInfoTrufaQuedaGranel, [Plan.Sobrante / 1000])
        else if PorPeso and (Peso > SaldoSeleccionado) then
          Resumen := SErrorTrufaPesoEnvaseSuperaSaldo
        else if PorPeso and (Peso > 0) and CantidadValida then
          Resumen := Format(SInfoTrufaCapacidadEnvases,
            [SaldoSeleccionado div Peso])
        else if PorPeso and (Peso > 0) then
          Resumen := SErrorTrufaIndicarCuantosEnvases
        else if PorPeso then
          Resumen := SErrorTrufaIndicarPesoNetoEnvase
        else
          Resumen := SErrorTrufaGramoPorEnvase;
      except
        on E: EConvertError do
        begin
          Unidades.Text := '0';
          Resumen := E.Message;
        end;
      end;
      lblPlan.Caption := Format(SInfoTrufaPlanDisponible,
        [SaldoSeleccionado / 1000, Resumen]);
      btnCrearEnvases.Enabled := (Plan.Unidades > 0) and
        (Plan.Unidades <= MAX_ENVASES_POR_ALTA);
    finally
      ActualizandoPlan := False;
    end;
  end;
end;

procedure TfrmReenvasarRecogida.ActualizarEtiqueta(Sender: TObject);
begin
  if chkEtiquetas.Checked then
    btnCrearEnvases.Caption := SCaptionTrufaCrearYEtiquetar
  else
    btnCrearEnvases.Caption := SCaptionTrufaCrearEnvases;
end;

procedure TfrmReenvasarRecogida.GuardarEnvases(Sender: TObject);
var
  I, Cantidad: Integer;
  PesoTara: Double;
begin
  try
    if not TryStrToInt(Unidades.Text, Cantidad) or (Cantidad <= 0) then
      raise EValidacionRecogida.Create(SErrorTrufaAlMenosUnaUnidad);
    PesoTara := Gramos(StrToFloat(Tara.Text)) / 1000;
    if Trim(Lugar.Text) = '' then
    begin
      Lugar.SetFocus;
      raise EValidacionRecogida.Create(SErrorTrufaUbicacionEnvase);
    end;
    if NetoAgrupado.Visible then
    begin
      EnvasesCreados := Datos.EnvasarPlan(Aportes[0].IdGrupo, Categoria.Text,
        Trim(Lugar.Text), PesoTara, SaldoSeleccionado, Plan);
      ModalResult := mrOk;
    end
    else
    begin
      for I := 0 to High(Aportes) do
      begin
        Cajas[I].SetFocus;
        if Trim(Cajas[I].Text) = '' then
          raise EValidacionRecogida.CreateFmt(SErrorTrufaLeerCajaOrigen,
            [Aportes[I].Lote]);
        if not SameText(Aportes[I].Lote, Trim(Cajas[I].Text)) then
          raise EValidacionRecogida.CreateFmt(
            SErrorTrufaCajaLeidaDistinta,
            [Aportes[I].Lote, Trim(Cajas[I].Text)]);
        Control.ValidarCaja(Aportes[I].Lote, Trim(Cajas[I].Text));
        Pesos[I].SetFocus;
        Aportes[I].Sku := Categoria.Text;
        Aportes[I].Gramos := Gramos(StrToFloat(Pesos[I].Text));
        if Aportes[I].Gramos = 0 then
          raise EValidacionRecogida.Create(SErrorTrufaPesoPositivoOrigen);
      end;
      if AutorizarMezcla(Self, Aportes, nil, Cantidad) then
      begin
        EnvasesCreados := Datos.Mezclar(Aportes, Trim(Lugar.Text), Clave,
          PesoTara, Cantidad);
        ModalResult := mrOk;
      end;
    end;
  except
    on E: Exception do
      if not AvisarValidacionRecogida(E) then
        raise;
  end;
end;

procedure TfrmReenvasarRecogida.Preparar(ADatos: TDatosTrufa;
  const AControl: TControladorTrufa; const AOrigen: TAportesTrufa);
var
  Q: TUniQuery;
  I, Y: Integer;
  Agrupado: Boolean;
  Sku: string;
  Saldo: TAporteTrufa;
begin
  Datos := ADatos;
  Control := AControl;
  Aportes := Copy(AOrigen);
  Clave := TGUID.NewGuid.ToString;
  Agrupado := MismaAgrupacion(Aportes);
  if Agrupado then
    Caption := Format(STituloTrufaReenvasarAgrupacion,
      [Aportes[0].Agrupacion])
  else
    Caption := STituloTrufaReenvasarRecogida;

  if Agrupado then
  begin
    Saldos := Datos.SaldosEnvasado(Aportes[0].IdGrupo);
    for Saldo in Saldos do
      if Categoria.Properties.Items.IndexOf(Saldo.Sku) < 0 then
        Categoria.Properties.Items.Add(Saldo.Sku);
  end
  else
  begin
    Q := TUniQuery.Create(nil);
    try
      for I := 0 to High(Aportes) do
      begin
        Datos.Abrir(Q, ctCategorias, Aportes[I].Lote);
        if I = 0 then
          while not Q.Eof do
          begin
            Sku := Q.FieldByName('SKU').AsString;
            if (Q.FieldByName('GRANEL').AsFloat > 0) and
               (Categoria.Properties.Items.IndexOf(Sku) < 0) then
              Categoria.Properties.Items.Add(Sku);
            Q.Next;
          end
        else
          for Y := Categoria.Properties.Items.Count - 1 downto 0 do
            if not Q.Locate('SKU', Categoria.Properties.Items[Y], []) or
               (Q.FieldByName('GRANEL').AsFloat <= 0) then
              Categoria.Properties.Items.Delete(Y);
      end;
    finally
      Q.Free;
    end;
  end;
  if Categoria.Properties.Items.Count = 0 then
    raise EValidacionRecogida.Create(
      SErrorTrufaSaldoCategoriasOrigenes);
  Categoria.ItemIndex := 0;
  chkEtiquetas.Visible := Control.Permisos.Imprimir;
  chkEtiquetas.Checked := chkEtiquetas.Visible;
  chkEtiquetas.Properties.OnChange := ActualizarEtiqueta;
  ActualizarEtiqueta(nil);

  lblPlan.Visible := Agrupado;
  chkRepartirTodo.Visible := Agrupado;
  lblNeto.Visible := Agrupado;
  NetoAgrupado.Visible := Agrupado;
  sbOrigenes.Visible := not Agrupado;
  if Agrupado then
  begin
    Categoria.Properties.OnChange := ActualizarEnvasado;
    NetoAgrupado.Properties.OnChange := ActualizarEnvasado;
    Unidades.Properties.OnChange := ActualizarEnvasado;
    chkRepartirTodo.Properties.OnChange := ActualizarEnvasado;
    ActualizarEnvasado(nil);
  end
  else
  begin
    lblTara.Left := lblNeto.Left;
    Tara.Left := NetoAgrupado.Left;
    lblUnidades.Left := ScaleValue(192);
    Unidades.Left := lblUnidades.Left;
    ClientHeight := ClientHeight +
      ScaleValue(Min(330, 16 + 62 * Integer(Length(Aportes))));
    SetLength(Cajas, Length(Aportes));
    SetLength(Pesos, Length(Aportes));
    Y := 8;
    for I := 0 to High(Aportes) do
    begin
      Cajas[I] := Editor(Self, 'Leer caja ' + Aportes[I].Lote, '',
        20, Y, 314, sbOrigenes);
      Pesos[I] := Editor(Self, 'Neto aportado (kg)', '',
        350, Y, 155, sbOrigenes);
      Inc(Y, 62);
    end;
  end;
end;

function Reenvasar(AOwner: TComponent; ADatos: TDatosTrufa;
  const AControl: TControladorTrufa; const AOrigen: TAportesTrufa;
  out AEtiquetar: Boolean): TArray<string>;
var
  F: TfrmReenvasarRecogida;
begin
  Result := nil;
  AEtiquetar := False;
  AControl.ExigirEdicion;
  if RevisarAntesDePesar(AOrigen, False) then
  begin
    F := TfrmReenvasarRecogida.Create(AOwner);
    try
      AsociarVentanaPropietaria(F, AOwner);
      F.Preparar(ADatos, AControl, AOrigen);
      if F.ShowModal = mrOk then
      begin
        Result := F.EnvasesCreados;
        AEtiquetar := F.chkEtiquetas.Checked;
      end;
    finally
      F.Free;
    end;
  end;
end;

end.
