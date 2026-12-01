unit inMtoEditorTicketTexto;

interface

uses
  Vcl.Controls, inLibPerfilesUsuarioIntf, inLibFTicket, inLibPreviewTicket,
  inLibPlantillasTicketTexto;

type
  TVistaPreviaOriginalTicket = reference to function(
    ATipo: TTipoTicketTexto; const APaginaPromocion: string;
    const APreview: IPreviewTicket): Boolean;

procedure EditarPlantillasTicketTexto(AOwner: TWinControl;
  const ALectura: ILectorPerfilesUsuario;
  const AEscritura: IEscritorPerfilesUsuario;
  const AAmbito, AUsuario, AGrupo: string; APuedeGuardar: Boolean;
  const APerfilPlantilla: string = 'PlantillasTicketTexto';
  const AVistaOriginal: TVistaPreviaOriginalTicket = nil;
  const APromociones: TArray<TTicketPromocionDiseno> = nil);

implementation

uses
  System.Classes, System.SysUtils, System.UITypes, Vcl.Forms, Vcl.StdCtrls,
  Vcl.ExtCtrls, Vcl.Dialogs, cxButtons, cxMemo, cxDropDownEdit,
  EscPosScript, inLibMensajesVcl,
  inMtoPreviewTicket;

type
  TCapturaTicketEditor = class(TInterfacedObject, IPreviewTicket)
  public
    Tipo: TTipoTicketTexto;
    PaginaPromocion: string;
    Diseno: TDisenoTicketTexto;
    Comandos: string;
    procedure Ejecutar(ATicket: TTicketTermico;
      const AComandos, ARutaPDF, ANombreImpresora: string; ASoloPDF: Boolean);
  end;

  TEditorTicketTexto = class(TForm)
  private
    FLectura: ILectorPerfilesUsuario;
    FEscritura: IEscritorPerfilesUsuario;
    FAmbito: string;
    FUsuario: string;
    FGrupo: string;
    FPerfilPlantilla: string;
    FPromociones: TArray<TTicketPromocionDiseno>;
    FVistaOriginal: TVistaPreviaOriginalTicket;
    FMemo: TcxMemo;
    FSelector: TcxComboBox;
    FComandos: TListBox;
    FTextoCargado: string;
    FTipoCargado: Integer;
    function PaginaPromocion: string;
    function Tipo: TTipoTicketTexto;
    procedure Cargar(Sender: TObject);
    procedure CargarEjemplo(Sender: TObject);
    procedure InsertarComando(Sender: TObject);
    procedure ComprobarCierre(Sender: TObject; var ASePuedeCerrar: Boolean);
    function ConfirmarDescartar: Boolean;
    procedure Guardar(Sender: TObject);
    procedure Heredar(Sender: TObject);
    procedure VistaPreviaDemo(Sender: TObject);
    procedure VistaPrevia(Sender: TObject);
    procedure VerOriginal(Sender: TObject);
    procedure CargarOriginal(Sender: TObject);
    procedure VerTicketCaja(AConEdicion: Boolean);
    function Validar(out ADiseno: TDisenoTicketTexto): Boolean;
    procedure Boton(APanel: TPanel; const ATitulo: string; AEvento: TNotifyEvent;
      AAncho: Integer; AHabilitado: Boolean; ACerrar: Boolean = False);
  public
    constructor Create(AOwner: TWinControl;
      const ALectura: ILectorPerfilesUsuario;
      const AEscritura: IEscritorPerfilesUsuario;
      const AAmbito, AUsuario, AGrupo: string; APuedeGuardar: Boolean;
      const APerfilPlantilla: string;
      const AVistaOriginal: TVistaPreviaOriginalTicket;
      const APromociones: TArray<TTicketPromocionDiseno>);
      reintroduce;
  end;

procedure TCapturaTicketEditor.Ejecutar(ATicket: TTicketTermico;
  const AComandos, ARutaPDF, ANombreImpresora: string; ASoloPDF: Boolean);
var
  rMarca: TMarcaTicketTexto;
begin
  if Comandos = '' then
    for rMarca in ATicket.MarcasTexto do
      if (rMarca.Tipo = Tipo) and ((PaginaPromocion = '') or
        (rMarca.PaginaPromocion = PaginaPromocion)) then
      begin
        Comandos := RenderizarDisenoTicketTexto(ATicket, AComandos, Diseno,
          Tipo, PaginaPromocion);
        Break;
      end;
end;

constructor TEditorTicketTexto.Create(AOwner: TWinControl;
  const ALectura: ILectorPerfilesUsuario;
  const AEscritura: IEscritorPerfilesUsuario;
  const AAmbito, AUsuario, AGrupo: string; APuedeGuardar: Boolean;
  const APerfilPlantilla: string;
  const AVistaOriginal: TVistaPreviaOriginalTicket;
  const APromociones: TArray<TTicketPromocionDiseno>);
var
  oPanel, oPaleta, oVista: TPanel;
  oAyuda, oTitulo: TLabel;
  rComando: TComandoEscPos;
  eTipo: TTipoTicketTexto;
  rPromo: TTicketPromocionDiseno;
begin
  inherited CreateNew(AOwner);
  FLectura := ALectura;
  FEscritura := AEscritura;
  FAmbito := AAmbito;
  FUsuario := AUsuario;
  FGrupo := AGrupo;
  FPerfilPlantilla := APerfilPlantilla;
  FVistaOriginal := AVistaOriginal;
  FPromociones := APromociones;
  Caption := 'Plantillas de ticket de texto · ' + AAmbito;
  if APerfilPlantilla <> cPerfilPlantillasTicketTexto then
    Caption := 'Plantillas de ticket de texto · ' +
      Copy(APerfilPlantilla, Pos('/', APerfilPlantilla) + 1, MaxInt);
  Position := poOwnerFormCenter;
  BorderIcons := [biSystemMenu, biMaximize];
  ClientWidth := ScaleValue(780);
  ClientHeight := ScaleValue(475);
  Constraints.MinWidth := ScaleValue(740);
  Constraints.MinHeight := ScaleValue(420);

  FSelector := TcxComboBox.Create(Self);
  FSelector.Parent := Self;
  FSelector.Align := alTop;
  FSelector.Properties.DropDownListStyle := lsFixedList;
  for eTipo := Succ(Low(TTipoTicketTexto)) to High(TTipoTicketTexto) do
    FSelector.Properties.Items.Add(NombreTicketTexto(eTipo));
  for rPromo in FPromociones do
    FSelector.Properties.Items.Add(rPromo.Codigo + ' · ' + rPromo.Nombre);
  FSelector.ItemIndex := 0;
  FTipoCargado := -1;
  FSelector.Properties.OnChange := Cargar;
  OnCloseQuery := ComprobarCierre;

  if Assigned(FVistaOriginal) then
  begin
    oVista := TPanel.Create(Self);
    oVista.Parent := Self;
    oVista.Align := alTop;
    oVista.Height := ScaleValue(43);
    oVista.BevelOuter := bvNone;
    Boton(oVista, 'Vista previa con ticket real', VistaPrevia, 208, True);
    Boton(oVista, 'Ver original de Caja', VerOriginal, 177, True);
    Boton(oVista, 'Cargar formato original', CargarOriginal, 182,
      APuedeGuardar);
  end;

  oPanel := TPanel.Create(Self);
  oPanel.Parent := Self;
  oPanel.Align := alBottom;
  oPanel.Height := ScaleValue(49);
  oPanel.BevelOuter := bvNone;
  Boton(oPanel, 'Cerrar', nil, 90, True, True);
  Boton(oPanel, 'Heredar formato', Heredar, 137, APuedeGuardar);
  Boton(oPanel, 'Guardar', Guardar, 94, APuedeGuardar);
  Boton(oPanel, 'Vista previa DEMO', VistaPreviaDemo, 155, True);
  Boton(oPanel, 'Cargar ejemplo DEMO', CargarEjemplo, 165, APuedeGuardar);

  oAyuda := TLabel.Create(Self);
  oAyuda.Parent := Self;
  oAyuda.Align := alBottom;
  oAyuda.AutoSize := False;
  oAyuda.Height := ScaleValue(75);
  oAyuda.WordWrap := True;
  oAyuda.Caption :=
    'Escribe un comando por línea. En venta, devolución y regalo, ' +
    'Cargar ejemplo DEMO muestra las secciones y el bloque ARTICULO.' +
    sLineBreak + 'Campos de artículo: [CODIGO], [DESCRIPCION], [CANTIDAD], ' +
    '[PRECIO] unitario, [IMPORTE] bruto y [NETO].';

  oPaleta := TPanel.Create(Self);
  oPaleta.Parent := Self;
  oPaleta.Align := alRight;
  oPaleta.Width := ScaleValue(170);
  oPaleta.BevelOuter := bvNone;
  oTitulo := TLabel.Create(Self);
  oTitulo.Parent := oPaleta;
  oTitulo.Align := alTop;
  oTitulo.Caption := 'Comandos ESC/POS';
  FComandos := TListBox.Create(Self);
  FComandos.Parent := oPaleta;
  FComandos.Align := alClient;
  FComandos.Hint := 'Doble clic para insertar un ejemplo';
  FComandos.ShowHint := True;
  for rComando in cComandosEscPos do
    FComandos.Items.Add(rComando.Nombre);
  FComandos.OnDblClick := InsertarComando;

  FMemo := TcxMemo.Create(Self);
  FMemo.Parent := Self;
  FMemo.Align := alClient;
  FMemo.Style.Font.Name := 'Consolas';
  FMemo.Properties.WordWrap := False;
  FMemo.Properties.ScrollBars := ssBoth;
  FMemo.Properties.ReadOnly := not APuedeGuardar;
  Cargar(nil);
end;

procedure TEditorTicketTexto.InsertarComando(Sender: TObject);
var
  sTexto, sEjemplo: string;
  iInicio: Integer;
begin
  if not FMemo.Properties.ReadOnly and (FComandos.ItemIndex >= 0) then
  begin
    sTexto := FMemo.Text;
    sEjemplo := cComandosEscPos[FComandos.ItemIndex].Ejemplo + sLineBreak;
    iInicio := FMemo.SelStart;
    if iInicio = Length(sTexto) then
    begin
      if (iInicio > 0) and (sTexto[iInicio] <> #10) then
        sEjemplo := sLineBreak + sEjemplo;
    end
    else
      while (iInicio > 0) and (sTexto[iInicio] <> #10) do
        Dec(iInicio);
    FMemo.SetFocus;
    FMemo.SelStart := iInicio;
    FMemo.SelLength := 0;
    FMemo.SelText := sEjemplo;
  end;
end;

procedure TEditorTicketTexto.Boton(APanel: TPanel; const ATitulo: string;
  AEvento: TNotifyEvent; AAncho: Integer; AHabilitado, ACerrar: Boolean);
var
  oBoton: TcxButton;
begin
  oBoton := TcxButton.Create(Self);
  oBoton.Parent := APanel;
  oBoton.Align := alRight;
  oBoton.AlignWithMargins := True;
  oBoton.Width := ScaleValue(AAncho);
  oBoton.Caption := ATitulo;
  oBoton.Enabled := AHabilitado;
  oBoton.OnClick := AEvento;
  if ACerrar then
  begin
    oBoton.Cancel := True;
    oBoton.ModalResult := mrClose;
  end;
end;

function TEditorTicketTexto.Tipo: TTipoTicketTexto;
begin
  if FSelector.ItemIndex >= Ord(High(TTipoTicketTexto)) then
    Result := ttValePromocional
  else
    Result := TTipoTicketTexto(FSelector.ItemIndex + 1);
end;

function TEditorTicketTexto.PaginaPromocion: string;
var
  i: Integer;
begin
  Result := '';
  i := FSelector.ItemIndex - Ord(High(TTipoTicketTexto));
  if (i >= 0) and (i < Length(FPromociones)) then
    Result := FPromociones[i].Id;
end;

procedure TEditorTicketTexto.Cargar(Sender: TObject);
begin
  if (FTipoCargado = FSelector.ItemIndex) or ConfirmarDescartar then
  begin
    FTipoCargado := FSelector.ItemIndex;
    FMemo.Text := AdjustLineBreaks(
      CargarPlantillaTicketTexto(FLectura, Tipo, FUsuario, FGrupo,
        FPerfilPlantilla, PaginaPromocion));
    FTextoCargado := FMemo.Text;
  end
  else
  begin
    FSelector.Properties.OnChange := nil;
    FSelector.ItemIndex := FTipoCargado;
    FSelector.Properties.OnChange := Cargar;
  end;
end;

function TEditorTicketTexto.ConfirmarDescartar: Boolean;
begin
  Result := FMemo.Properties.ReadOnly or
    (Trim(AdjustLineBreaks(FMemo.Text)) =
       Trim(AdjustLineBreaks(FTextoCargado)));
  if not Result then
    Result := MessageDlg_fza('¿Descartar los cambios sin guardar?',
      mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

procedure TEditorTicketTexto.ComprobarCierre(Sender: TObject;
  var ASePuedeCerrar: Boolean);
begin
  ASePuedeCerrar := ConfirmarDescartar;
end;

procedure TEditorTicketTexto.CargarEjemplo(Sender: TObject);
begin
  if ConfirmarDescartar then
  begin
    if TieneDetalleArticuloTicket(Tipo) then
      FMemo.Text := EjemploDisenoTicketTexto(Tipo)
    else
      FMemo.Text := 'ALINEAR CENTRO' + sLineBreak +
      'NEGRITA ON' + sLineBreak +
      'LINEA ViraCash DEMO' + sLineBreak +
      'NEGRITA OFF' + sLineBreak +
      'BLOQUE DATOS' + sLineBreak +
      'ALINEAR IZQUIERDA' + sLineBreak +
      'SEPARADOR' + sLineBreak +
        'LINEA Documento de ejemplo';
  end;
end;

function TEditorTicketTexto.Validar(out ADiseno: TDisenoTicketTexto): Boolean;
var
  sError: string;
begin
  Result := CompilarDisenoTicketTexto(Tipo, FMemo.Text, ADiseno, sError);
  if not Result then
  begin
    MessageDlg_fza(sError, mtWarning, [mbOK], 0);
    FMemo.SetFocus;
  end;
end;

procedure TEditorTicketTexto.Guardar(Sender: TObject);
var
  rDiseno: TDisenoTicketTexto;
begin
  if Validar(rDiseno) then
  begin
    FEscritura.GrabarPerfil(FAmbito, FPerfilPlantilla,
      ClaveTicketTexto(Tipo, PaginaPromocion), '', FMemo.Text);
    FTextoCargado := FMemo.Text;
    ShowMessage_fza('Plantilla guardada.');
  end;
end;

procedure TEditorTicketTexto.Heredar(Sender: TObject);
begin
  if MessageDlg_fza('¿Quitar la plantilla del tipo y perfil seleccionados?',
    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    FEscritura.EliminarPerfil(FAmbito, FPerfilPlantilla,
      ClaveTicketTexto(Tipo, PaginaPromocion));
    Cargar(nil);
  end;
end;

procedure TEditorTicketTexto.CargarOriginal(Sender: TObject);
begin
  if ConfirmarDescartar then
    FMemo.Text := PlantillaTicketTextoOriginal(Tipo);
end;

procedure TEditorTicketTexto.VerOriginal(Sender: TObject);
begin
  VerTicketCaja(False);
end;

procedure TEditorTicketTexto.VistaPrevia(Sender: TObject);
begin
  VerTicketCaja(True);
end;

procedure TEditorTicketTexto.VerTicketCaja(AConEdicion: Boolean);
var
  rDiseno: TDisenoTicketTexto;
  oCaptura: TCapturaTicketEditor;
  oPreview: IPreviewTicket;
begin
  rDiseno := Default(TDisenoTicketTexto);
  if not AConEdicion or Validar(rDiseno) then
  begin
    oCaptura := TCapturaTicketEditor.Create;
    oPreview := oCaptura;
    oCaptura.Tipo := Tipo;
    oCaptura.PaginaPromocion := PaginaPromocion;
    oCaptura.Diseno := rDiseno;
    if FVistaOriginal(Tipo, PaginaPromocion, oPreview) and (oCaptura.Comandos <> '') then
      VisualizarTicket(oCaptura.Comandos)
    else
      ShowMessage_fza('No hay un ticket de este tipo disponible en la caja ' +
        'actual. Puedes abrir el ejemplo con Vista previa DEMO.');
  end;
end;

procedure TEditorTicketTexto.VistaPreviaDemo(Sender: TObject);
var
  rDiseno: TDisenoTicketTexto;
  oTicket: TTicketTermico;
  iInicio: Integer;
  sImporte, sNeto, sPrecio: string;
begin
  if Validar(rDiseno) then
  begin
    oTicket := TTicketTermico.Create('DEBUG', nil, Tipo);
    try
      oTicket.Inicializar;
      oTicket.MarcarSeccion(svCabecera);
      oTicket.Alinear(alCentro);
      oTicket.Negrita(True);
      oTicket.EscribirLinea('EMPRESA DEMO');
      oTicket.EscribirLinea(NombreTicketTexto(Tipo));
      oTicket.Negrita(False);
      oTicket.Alinear(alIzquierda);
      oTicket.LineaSeparadora;
      oTicket.MarcarSeccion(svArticulos);
      case Tipo of
        ttValePromocional:
          oTicket.EscribirValePromocional(
            'DEMO23456789ABCDEF0123456789ABCD', 'CALZADO', '',
            PaginaPromocion);
        ttValeSaldo:
          oTicket.TextoColumnas('Vale DEMO-000123', '15,00 EUR');
        ttVenta, ttDevolucion, ttRegalo:
          begin
            oTicket.EscribirLinea('Artículo         Cantidad');
            oTicket.MarcarFinCabeceraArticulos;
            iInicio := oTicket.PosicionTexto;
            oTicket.TextoColumnas('DEMO-01', '2 ud');
            oTicket.EscribirLinea('Artículo de prueba');
            sImporte := '';
            sNeto := '';
            sPrecio := '';
            if Tipo <> ttRegalo then
            begin
              sImporte := '20,00 €';
              sNeto := '18,00 €';
              sPrecio := '10,00 €';
            end;
            oTicket.RegistrarArticulo(iInicio, 'DEMO-01',
              'Artículo de prueba', '2 ud', sImporte, sNeto, sPrecio);
            iInicio := oTicket.PosicionTexto;
            oTicket.TextoColumnas('DEMO-02', '1 ud');
            oTicket.EscribirLinea('Segundo artículo');
            oTicket.RegistrarArticulo(iInicio, 'DEMO-02',
              'Segundo artículo', '1 ud', sPrecio, sPrecio, sPrecio);
            oTicket.MarcarSeccion(svCobro);
            if Tipo <> ttRegalo then
              oTicket.TextoColumnas('Total', '28,00 €');
            oTicket.MarcarSeccion(svVales);
            oTicket.MarcarSeccion(svImpuestos);
            if Tipo <> ttRegalo then
              oTicket.TextoColumnas('IVA incluido', '4,86 €');
            oTicket.MarcarSeccion(svPie);
            oTicket.EscribirLinea('Gracias por su visita');
            oTicket.MarcarFinPieTexto;
          end;
        ttSolicitud, ttReposicion, ttTraspaso, ttPerdidaTransito:
          begin
            iInicio := oTicket.PosicionTexto;
            oTicket.TextoColumnas('DEMO-01', '2 ud');
            oTicket.RegistrarArticulo(iInicio, 'DEMO-01',
              'Artículo de prueba', '2 ud', '', '', '', '10', '5');
          end;
        ttEntradaCaja, ttGastoCaja, ttRetiradaCaja, ttArqueo, ttRecuento:
          oTicket.TextoColumnas('Caja DEMO 01', '50,00 EUR');
      else
        oTicket.TextoColumnas('Referencia DEMO-000123', '1 ud');
      end;
      oTicket.MarcarSeccion(svFin);
      oTicket.AvanzarYCortarPapel(4);
      VisualizarTicket(RenderizarDisenoTicketTexto(oTicket,
        oTicket.ObtenerComandos, rDiseno));
    finally
      oTicket.Free;
    end;
  end;
end;

procedure EditarPlantillasTicketTexto(AOwner: TWinControl;
  const ALectura: ILectorPerfilesUsuario;
  const AEscritura: IEscritorPerfilesUsuario;
  const AAmbito, AUsuario, AGrupo: string; APuedeGuardar: Boolean;
  const APerfilPlantilla: string;
  const AVistaOriginal: TVistaPreviaOriginalTicket;
  const APromociones: TArray<TTicketPromocionDiseno>);
var
  oEditor: TEditorTicketTexto;
begin
  oEditor := TEditorTicketTexto.Create(AOwner, ALectura, AEscritura,
    AAmbito, AUsuario, AGrupo, APuedeGuardar, APerfilPlantilla,
    AVistaOriginal, APromociones);
  try
    oEditor.ShowModal;
  finally
    oEditor.Free;
  end;
end;

end.
