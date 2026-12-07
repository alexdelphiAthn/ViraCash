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

function CapturarOriginalTicket(const AVista: TVistaPreviaOriginalTicket;
  ATipo: TTipoTicketTexto): string;

implementation

uses
  Winapi.Windows, System.Classes, System.Math, System.SysUtils, System.UITypes,
  Vcl.Forms, Vcl.Graphics, Vcl.StdCtrls, Vcl.ComCtrls,
  Vcl.ExtCtrls, Vcl.Dialogs, cxButtons, cxMemo, cxDropDownEdit, cxPC,
  EscPosScript, inLibMensajesVcl,
  inMtoPreviewTicket;

type
  TCapturaTicketEditor = class(TInterfacedObject, IPreviewTicket,
    ICapturaMuestraTicketCaja)
  public
    Tipo: TTipoTicketTexto;
    PaginaPromocion: string;
    Datos: TDatosDisenoTicketTexto;
    Comandos: string;
    SoloBloque: Boolean;
    procedure Ejecutar(ATicket: TTicketTermico;
      const AComandos, ARutaPDF, ANombreImpresora: string; ASoloPDF: Boolean);
    procedure CapturarMuestra(const AMuestra: TMuestraTicketCaja);
  end;

  TModoVistaTicket = (mvEdicion, mvOriginal, mvDemo);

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
    FPestanas: TcxPageControl;
    FPestanaCodigo: TcxTabSheet;
    FCampos: TListView;
    FComandos: TListView;
    FEstadoVista: TLabel;
    FErrorVista: TLabel;
    FDesplazamiento: TScrollBox;
    FImagen: TImage;
    FVisualizador: TFormVisualizador;
    FTemporizador: TTimer;
    FModoVista: TModoVistaTicket;
    FOrigenConsultado: Boolean;
    FComandosCaja, FErrorCaja: string;
    FDatosCaja: TDatosDisenoTicketTexto;
    FPlantillaBase: string;
    FLineasCodigo: TLineasCodigoTicket;
    FTextoCargado: string;
    FTipoCargado: Integer;
    function PaginaPromocion: string;
    function Tipo: TTipoTicketTexto;
    procedure Cargar(Sender: TObject);
    procedure CargarCodigo(const APlantilla: string);
    procedure PrepararCampos;
    procedure InsertarCampo(Sender: TObject);
    procedure InsertarComando(Sender: TObject);
    procedure ComprobarCierre(Sender: TObject; var ASePuedeCerrar: Boolean);
    function ConfirmarDescartar: Boolean;
    procedure Guardar(Sender: TObject);
    procedure Heredar(Sender: TObject);
    procedure VistaPreviaDemo(Sender: TObject);
    procedure VistaPrevia(Sender: TObject);
    procedure VerOriginal(Sender: TObject);
    procedure CargarOriginal(Sender: TObject);
    procedure CrearPanelVista;
    procedure MostrarEditor(Sender: TObject);
    procedure AjustarImagen(Sender: TObject);
    procedure ProgramarVista(Sender: TObject);
    procedure ActualizarVista(Sender: TObject);
    function InterpretarVista(out AError: string): Boolean;
    procedure CargarTicketCaja;
    function CompilarCodigo(out APlantilla: string;
      out ADiseno: TDisenoTicketTexto; out AError: string): Boolean;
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
  rMuestra: TMuestraTicketCaja;
begin
  if Comandos = '' then
  begin
    rMuestra.Comandos := AComandos;
    rMuestra.Datos := CapturarDatosDisenoTicketTexto(ATicket);
    CapturarMuestra(rMuestra);
  end;
end;

procedure TCapturaTicketEditor.CapturarMuestra(
  const AMuestra: TMuestraTicketCaja);
var
  rMarca: TMarcaTicketTexto;
  iInicio: Integer;
begin
  iInicio := -1;
  if Comandos = '' then
    for rMarca in AMuestra.Datos.Marcas do
      if (rMarca.Tipo = Tipo) and ((PaginaPromocion = '') or
        (rMarca.PaginaPromocion = PaginaPromocion)) then
      begin
        if not SoloBloque then
        begin
          Datos := AMuestra.Datos;
          Comandos := AMuestra.Comandos;
          Break;
        end;
        if rMarca.EsCabecera then
          iInicio := rMarca.Posicion
        else if iInicio >= 0 then
        begin
          Comandos := Copy(AMuestra.Comandos, iInicio + 1,
            rMarca.Posicion - iInicio);
          Break;
        end;
      end;
end;

function CapturarOriginalTicket(const AVista: TVistaPreviaOriginalTicket;
  ATipo: TTipoTicketTexto): string;
var
  oCaptura: TCapturaTicketEditor;
  oPreview: IPreviewTicket;
begin
  Result := '';
  if Assigned(AVista) then
  begin
    oCaptura := TCapturaTicketEditor.Create;
    oPreview := oCaptura;
    oCaptura.Tipo := ATipo;
    oCaptura.SoloBloque := ATipo = ttValeSaldo;
    if AVista(ATipo, '', oPreview) then
      Result := oCaptura.Comandos;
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
  oPanel, oVista: TPanel;
  oPestanaCampos, oPestanaFunciones: TcxTabSheet;
  oAyuda: TLabel;
  oItem: TListItem;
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
  ClientWidth := Min(ScaleValue(1160), Monitor.WorkareaRect.Width -
    ScaleValue(32));
  ClientHeight := Min(ScaleValue(650), Monitor.WorkareaRect.Height -
    ScaleValue(60));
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

  oAyuda := TLabel.Create(Self);
  oAyuda.Parent := Self;
  oAyuda.Align := alBottom;
  oAyuda.AutoSize := False;
  oAyuda.Height := ScaleValue(42);
  oAyuda.WordWrap := True;
  oAyuda.Caption :=
    'Retoca el código del ticket y conserva la referencia al final de la ' +
    'línea. Los campos entre corchetes toman sus valores de Caja.';

  CrearPanelVista;
  FPestanas := TcxPageControl.Create(Self);
  FPestanas.Parent := Self;
  FPestanas.Align := alClient;
  FPestanaCodigo := TcxTabSheet.Create(Self);
  FPestanaCodigo.PageControl := FPestanas;
  FPestanaCodigo.Caption := 'Código';
  oPestanaCampos := TcxTabSheet.Create(Self);
  oPestanaCampos.PageControl := FPestanas;
  oPestanaCampos.Caption := 'Campos';
  oPestanaFunciones := TcxTabSheet.Create(Self);
  oPestanaFunciones.PageControl := FPestanas;
  oPestanaFunciones.Caption := 'Funciones';
  FPestanas.ActivePage := FPestanaCodigo;

  FCampos := TListView.Create(Self);
  FCampos.Parent := oPestanaCampos;
  FCampos.Align := alClient;
  FCampos.ViewStyle := vsReport;
  FCampos.ReadOnly := True;
  FCampos.RowSelect := True;
  FCampos.Columns.Add.Caption := 'Campo';
  FCampos.Columns[0].Width := ScaleValue(155);
  FCampos.Columns.Add.Caption := 'Valor';
  FCampos.Columns[1].Width := ScaleValue(365);
  FCampos.Hint := 'Doble clic para insertar el campo en el código';
  FCampos.ShowHint := True;
  FCampos.OnDblClick := InsertarCampo;

  FComandos := TListView.Create(Self);
  FComandos.Parent := oPestanaFunciones;
  FComandos.Align := alClient;
  FComandos.ViewStyle := vsReport;
  FComandos.ReadOnly := True;
  FComandos.RowSelect := True;
  FComandos.Columns.Add.Caption := 'Función';
  FComandos.Columns[0].Width := ScaleValue(155);
  FComandos.Columns.Add.Caption := 'Ejemplo';
  FComandos.Columns[1].Width := ScaleValue(365);
  FComandos.Hint := 'Doble clic para insertar el ejemplo en el código';
  FComandos.ShowHint := True;
  for rComando in cComandosEscPos do
  begin
    oItem := FComandos.Items.Add;
    oItem.Caption := rComando.Nombre;
    oItem.SubItems.Add(rComando.Ejemplo);
  end;
  FComandos.OnDblClick := InsertarComando;

  FMemo := TcxMemo.Create(Self);
  FMemo.Parent := FPestanaCodigo;
  FMemo.Align := alClient;
  FMemo.Style.Font.Name := 'Consolas';
  FMemo.Properties.WordWrap := False;
  FMemo.Properties.ScrollBars := ssBoth;
  FMemo.Properties.ReadOnly := not APuedeGuardar;
  Cargar(nil);
  FMemo.Properties.OnChange := ProgramarVista;
  ActiveControl := FMemo;
  OnShow := MostrarEditor;
end;

procedure TEditorTicketTexto.InsertarComando(Sender: TObject);
var
  sTexto, sEjemplo: string;
  iInicio: Integer;
begin
  if not FMemo.Properties.ReadOnly and Assigned(FComandos.Selected) then
  begin
    sEjemplo := FComandos.Selected.SubItems[0] + sLineBreak;
    FPestanas.ActivePage := FPestanaCodigo;
    sTexto := FMemo.Text;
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

procedure TEditorTicketTexto.InsertarCampo(Sender: TObject);
var
  sCampo: string;
begin
  if not FMemo.Properties.ReadOnly and Assigned(FCampos.Selected) then
  begin
    sCampo := FCampos.Selected.Caption;
    FPestanas.ActivePage := FPestanaCodigo;
    FMemo.SetFocus;
    FMemo.SelText := sCampo;
  end;
end;

procedure TEditorTicketTexto.PrepararCampos;
var
  rLinea: TLineaCodigoTicket;
  bArticulos: Boolean;

  procedure Agregar(const ACampo, ADescripcion: string);
  var
    oItem: TListItem;
  begin
    oItem := FCampos.Items.Add;
    oItem.Caption := '[' + ACampo + ']';
    oItem.SubItems.Add(ADescripcion);
  end;

  procedure AgregarPresente(const ACampo, ADescripcion: string);
  begin
    if Pos('[' + ACampo + ']', FMemo.Text) <> 0 then
      Agregar(ACampo, ADescripcion);
  end;

begin
  FCampos.Items.BeginUpdate;
  try
    FCampos.Items.Clear;
    AgregarPresente('DOCUMENTO', 'Tipo y número del documento');
    AgregarPresente('EMPRESA', 'Nombre de la empresa');
    AgregarPresente('DIRECCION', 'Dirección de la empresa');
    AgregarPresente('LOCALIDAD', 'Código postal y población');
    AgregarPresente('NIF', 'NIF que figura en el ticket');
    AgregarPresente('TELEFONO', 'Teléfono que figura en el ticket');
    AgregarPresente('CLIENTE', 'Línea de identificación del cliente');
    AgregarPresente('NUMERO_OPERACION', 'Número de operación de Caja');
    AgregarPresente('FECHA', 'Fecha y hora de la operación');
    AgregarPresente('CAJA', 'Empresa, tienda y número de caja');
    AgregarPresente('TOTAL', 'Importe total de la operación');
    AgregarPresente('FORMA_PAGO', 'Nombre de la forma de pago');
    AgregarPresente('IMPORTE_PAGO', 'Importe de la forma de pago');
    AgregarPresente('CAMBIO', 'Importe devuelto como cambio');
    AgregarPresente('CONCEPTO_IVA', 'Base, tipo de IVA o recargo');
    AgregarPresente('IMPORTE_IVA', 'Importe del concepto tributario');
    bArticulos := False;
    for rLinea in FLineasCodigo do
      bArticulos := bArticulos or (rLinea.Bloque = 'ARTICULO');
    if bArticulos then
    begin
      Agregar('CODIGO', 'Código del artículo');
      Agregar('DESCRIPCION', 'Descripción del artículo');
      Agregar('CANTIDAD', 'Cantidad y unidad del artículo');
      if Tipo in [ttVenta, ttDevolucion] then
      begin
        Agregar('PRECIO', 'Precio unitario del artículo');
        Agregar('IMPORTE', 'Importe bruto del artículo');
        Agregar('NETO', 'Importe neto del artículo');
      end;
      if Tipo in [ttSolicitud, ttReposicion, ttTraspaso,
        ttPerdidaTransito] then
      begin
        Agregar('STOCK_ORIGEN', 'Existencias en el origen');
        Agregar('STOCK_DESTINO', 'Existencias en el destino');
      end;
    end;
    Agregar('TEXTO', 'Texto actual de la línea');
    Agregar('IZQUIERDA', 'Contenido actual de la columna izquierda');
    Agregar('DERECHA', 'Contenido actual de la columna derecha');
    Agregar('ANCHO', 'Ancho actual de la línea en columnas');
  finally
    FCampos.Items.EndUpdate;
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
    FModoVista := mvEdicion;
    FOrigenConsultado := False;
    FComandosCaja := '';
    FErrorCaja := '';
    FDatosCaja := Default(TDatosDisenoTicketTexto);
    CargarCodigo(CargarPlantillaTicketTexto(FLectura, Tipo, FUsuario, FGrupo,
      FPerfilPlantilla, PaginaPromocion));
    FTextoCargado := FMemo.Text;
    FImagen.Picture.Assign(nil);
    FDesplazamiento.VertScrollBar.Position := 0;
    if Showing then
      ActualizarVista(nil);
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

procedure TEditorTicketTexto.CargarCodigo(const APlantilla: string);
var
  rDatos: TDatosDisenoTicketTexto;
  sComandos: string;
begin
  FPlantillaBase := APlantilla;
  if not FOrigenConsultado then
    CargarTicketCaja;
  if FComandosCaja <> '' then
    rDatos := FDatosCaja
  else
    GenerarMuestraTicketTexto(Tipo, PaginaPromocion, rDatos, sComandos);
  FMemo.Text := AdjustLineBreaks(GenerarCodigoTicketTexto(Tipo,
    PaginaPromocion, rDatos, FPlantillaBase, FLineasCodigo));
  PrepararCampos;
end;

function TEditorTicketTexto.CompilarCodigo(out APlantilla: string;
  out ADiseno: TDisenoTicketTexto; out AError: string): Boolean;
begin
  Result := AplicarCodigoTicketTexto(FMemo.Text, FPlantillaBase, FLineasCodigo,
    APlantilla, AError) and
    CompilarDisenoTicketTexto(Tipo, APlantilla, ADiseno, AError);
end;

procedure TEditorTicketTexto.Guardar(Sender: TObject);
var
  rDiseno: TDisenoTicketTexto;
  sPlantilla, sError: string;
begin
  if CompilarCodigo(sPlantilla, rDiseno, sError) then
  begin
    FEscritura.GrabarPerfil(FAmbito, FPerfilPlantilla,
      ClaveTicketTexto(Tipo, PaginaPromocion), '', sPlantilla);
    FTextoCargado := FMemo.Text;
    ShowMessage_fza('Plantilla guardada.');
  end
  else
  begin
    MessageDlg_fza(sError, mtWarning, [mbOK], 0);
    FMemo.SetFocus;
  end;
end;

procedure TEditorTicketTexto.Heredar(Sender: TObject);
begin
  if MessageDlg_fza('¿Quitar la plantilla del tipo y perfil seleccionados?',
    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    FEscritura.EliminarPerfil(FAmbito, FPerfilPlantilla,
      ClaveTicketTexto(Tipo, PaginaPromocion));
    FTextoCargado := FMemo.Text;
    Cargar(nil);
  end;
end;

procedure TEditorTicketTexto.CargarOriginal(Sender: TObject);
begin
  if ConfirmarDescartar then
    CargarCodigo(PlantillaTicketTextoOriginal(Tipo));
end;

procedure TEditorTicketTexto.VerOriginal(Sender: TObject);
begin
  FModoVista := mvOriginal;
  ActualizarVista(nil);
end;

procedure TEditorTicketTexto.VistaPrevia(Sender: TObject);
begin
  FModoVista := mvEdicion;
  FOrigenConsultado := False;
  ActualizarVista(nil);
end;

procedure TEditorTicketTexto.VistaPreviaDemo(Sender: TObject);
begin
  FModoVista := mvDemo;
  ActualizarVista(nil);
end;

procedure TEditorTicketTexto.CrearPanelVista;
var
  oPanel: TPanel;
begin
  oPanel := TPanel.Create(Self);
  oPanel.Parent := Self;
  oPanel.Align := alRight;
  oPanel.Width := ScaleValue(370);
  oPanel.BevelOuter := bvNone;
  oPanel.Padding.Left := ScaleValue(8);

  FEstadoVista := TLabel.Create(Self);
  FEstadoVista.Parent := oPanel;
  FEstadoVista.Align := alTop;
  FEstadoVista.AutoSize := False;
  FEstadoVista.Height := ScaleValue(38);
  FEstadoVista.WordWrap := True;

  FErrorVista := TLabel.Create(Self);
  FErrorVista.Parent := oPanel;
  FErrorVista.Top := FEstadoVista.Height;
  FErrorVista.Align := alTop;
  FErrorVista.AutoSize := False;
  FErrorVista.Height := ScaleValue(44);
  FErrorVista.WordWrap := True;
  FErrorVista.Font.Color := clMaroon;
  FErrorVista.Visible := False;

  FDesplazamiento := TScrollBox.Create(Self);
  FDesplazamiento.Parent := oPanel;
  FDesplazamiento.Align := alClient;
  FDesplazamiento.Color := clAppWorkSpace;
  FDesplazamiento.HorzScrollBar.Visible := False;
  FDesplazamiento.OnResize := AjustarImagen;

  FImagen := TImage.Create(Self);
  FImagen.Parent := FDesplazamiento;
  FImagen.Stretch := True;

  FTemporizador := TTimer.Create(Self);
  FTemporizador.Enabled := False;
  FTemporizador.Interval := 2000;
  FTemporizador.OnTimer := ActualizarVista;
end;

procedure TEditorTicketTexto.AjustarImagen(Sender: TObject);
var
  iAncho: Integer;
begin
  if Assigned(FImagen) and (FImagen.Picture.Width > 0) then
  begin
    iAncho := Max(1, FDesplazamiento.Width - ScaleValue(24));
    FImagen.Width := Min(iAncho, FImagen.Picture.Width);
    FImagen.Height := MulDiv(FImagen.Picture.Height, FImagen.Width,
      FImagen.Picture.Width);
    FImagen.Left := (FDesplazamiento.Width - FImagen.Width -
      ScaleValue(16)) div 2;
  end;
end;

procedure TEditorTicketTexto.MostrarEditor(Sender: TObject);
begin
  ActualizarVista(nil);
end;

procedure TEditorTicketTexto.ProgramarVista(Sender: TObject);
begin
  if FModoVista = mvOriginal then
    FModoVista := mvEdicion;
  FTemporizador.Enabled := False;
  FEstadoVista.Caption := 'Interpretando los cambios…';
  FErrorVista.Visible := False;
  FTemporizador.Enabled := True;
end;

procedure TEditorTicketTexto.CargarTicketCaja;
var
  oCaptura: TCapturaTicketEditor;
  oPreview: IPreviewTicket;
begin
  FOrigenConsultado := True;
  FComandosCaja := '';
  FErrorCaja := '';
  if Assigned(FVistaOriginal) then
  begin
    oCaptura := TCapturaTicketEditor.Create;
    oPreview := oCaptura;
    oCaptura.Tipo := Tipo;
    oCaptura.PaginaPromocion := PaginaPromocion;
    try
      if FVistaOriginal(oCaptura.Tipo, oCaptura.PaginaPromocion, oPreview) then
      begin
        FComandosCaja := oCaptura.Comandos;
        FDatosCaja := oCaptura.Datos;
      end;
    except
      on E: Exception do
        FErrorCaja := E.Message;
    end;
  end;
end;

function TEditorTicketTexto.InterpretarVista(out AError: string): Boolean;
var
  rDiseno: TDisenoTicketTexto;
  sComandos, sEstado, sPlantilla: string;
begin
  rDiseno := Default(TDisenoTicketTexto);
  AError := '';
  Result := (FModoVista = mvOriginal) or
    CompilarCodigo(sPlantilla, rDiseno, AError);
  if Result then
  begin
    if (FModoVista <> mvDemo) and not FOrigenConsultado then
      CargarTicketCaja;
    if (FModoVista <> mvDemo) and (FComandosCaja <> '') then
    begin
      if FModoVista = mvOriginal then
      begin
        sEstado := 'Original de Caja · operación real';
        sComandos := FComandosCaja;
      end
      else
      begin
        sEstado := 'Vista previa · operación real de Caja';
        sComandos := RenderizarDisenoTicketTexto(FDatosCaja, FComandosCaja,
          rDiseno, Tipo, PaginaPromocion);
      end;
    end
    else
    begin
      sEstado := 'Vista previa DEMO';
      if Assigned(FVistaOriginal) and (FModoVista <> mvDemo) then
        if FErrorCaja <> '' then
          AError := 'No se pudo leer el ticket de Caja. ' + FErrorCaja
        else
          sEstado := sEstado + ' · sin ticket de Caja disponible';
      sComandos := ComandosMuestraTicketTexto(Tipo, PaginaPromocion, rDiseno);
    end;
    if not Assigned(FVisualizador) then
      FVisualizador := TFormVisualizador.Create(Self);
    FVisualizador.RenderizarTicket(sComandos);
    FImagen.Picture.Assign(FVisualizador.Image1.Picture);
    AjustarImagen(nil);
    FEstadoVista.Caption := sEstado;
  end;
end;

procedure TEditorTicketTexto.ActualizarVista(Sender: TObject);
var
  sError: string;
  bCorrecta: Boolean;
begin
  FTemporizador.Enabled := False;
  try
    bCorrecta := InterpretarVista(sError);
  except
    on E: Exception do
    begin
      bCorrecta := False;
      sError := E.Message;
    end;
  end;
  if not bCorrecta then
    FEstadoVista.Caption := '¡ERROR!';
  FErrorVista.Caption := sError;
  FErrorVista.Hint := sError;
  FErrorVista.ShowHint := sError <> '';
  FErrorVista.Visible := sError <> '';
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
