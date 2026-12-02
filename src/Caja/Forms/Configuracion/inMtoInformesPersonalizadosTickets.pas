unit inMtoInformesPersonalizadosTickets;

interface

uses
  System.SysUtils, Vcl.Controls, inLibAppParamPersistenciaIntf,
  inLibParametrosIntf, inLibPerfilesUsuarioIntf, inMtoEditorTicketTexto,
  inLibPlantillasTicketTexto, inLibImpresionPersistenciaIntf;

procedure MostrarInformesPersonalizadosTickets(AOwner: TWinControl;
  const APerfiles: TServiciosPerfilesUsuario;
  const ARepositorio: IRepositorioAppParam;
  const AParametros: IParametrosCaja;
  const AFormatos: IRepositorioFormatosImpresion;
  const ADisenarFastReport: TProc;
  const AVistaOriginal: TVistaPreviaOriginalTicket;
  const APromociones: TArray<TTicketPromocionDiseno>);

implementation

uses
  System.Classes, System.Character, System.UITypes, Vcl.Forms, Vcl.StdCtrls,
  Vcl.Dialogs, Vcl.ExtCtrls, cxButtons, cxDropDownEdit, cxTextEdit, inLibFTicket,
  inLibCajaParam, inLibRetiradaLotesIntf, inLibTicketImagenFR,
  inLibMensajesVcl, inMtoFrmBase;

type
  TSelectorInformeTicket = class(TfrmBase)
  private
    FTipo: TcxComboBox;
    FTextos: TPanel;
    FTitulo, FMensaje: TcxTextEdit;
    FQuitar, FGuardarTextos: TcxButton;
    procedure ActualizarOpciones(Sender: TObject);
  public
    constructor Create(AOwner: TForm; const AGrupo, ATitulo, AMensaje: string;
      const APromociones: TArray<TTicketPromocionDiseno>); reintroduce;
    function Seleccion: Integer;
  end;

  TInformesPersonalizadosTickets = class(TForm)
  private
    FPerfiles: TServiciosPerfilesUsuario;
    FRepositorio: IRepositorioAppParam;
    FParametros: IParametrosCaja;
    FFormatos: IRepositorioFormatosImpresion;
    FDisenarFastReport: TProc;
    FVistaOriginal: TVistaPreviaOriginalTicket;
    FGrupo, FFastReport, FRetirada: TcxComboBox;
    FPromociones: TArray<TTicketPromocionDiseno>;
    FTituloVale, FMensajeVale: string;
    function Grupo: string;
    function Perfil: string;
    function GrupoGuardado: Boolean;
    function EditarGrupoGuardado: Boolean;
    procedure CargarGrupo(Sender: TObject);
    procedure GuardarGrupo(Sender: TObject);
    procedure CargarOriginales(Sender: TObject);
    procedure EditarTexto(Sender: TObject);
    procedure EditarFastReport(Sender: TObject);
    procedure ListarFastReport;
    procedure Etiqueta(const ATexto: string; AY: Integer);
    procedure Boton(const ATexto: string; AX, AY, AAncho: Integer;
      AEvento: TNotifyEvent; ACerrar: Boolean = False);
    procedure GrabarAjuste(const AClave, AValor: string);
  public
    constructor Create(AOwner: TWinControl;
      const APerfiles: TServiciosPerfilesUsuario;
      const ARepositorio: IRepositorioAppParam;
      const AParametros: IParametrosCaja;
      const AFormatos: IRepositorioFormatosImpresion;
      const ADisenarFastReport: TProc;
      const AVistaOriginal: TVistaPreviaOriginalTicket;
      const APromociones: TArray<TTicketPromocionDiseno>);
      reintroduce;
  end;

constructor TSelectorInformeTicket.Create(AOwner: TForm;
  const AGrupo, ATitulo, AMensaje: string;
  const APromociones: TArray<TTicketPromocionDiseno>);
var
  oEtiqueta: TLabel;
  oEditar, oCancelar: TcxButton;
  eTipo: TTipoTicketTexto;
  rPromocion: TTicketPromocionDiseno;

  function CampoTexto(const ARotulo, AValor: string; AY: Integer): TcxTextEdit;
  var
    oRotulo: TLabel;
  begin
    oRotulo := TLabel.Create(FTextos);
    oRotulo.Parent := FTextos;
    oRotulo.SetBounds(0, ScaleValue(AY + 5), 0, 0);
    oRotulo.Caption := ARotulo;
    Result := TcxTextEdit.Create(FTextos);
    Result.Parent := FTextos;
    Result.SetBounds(ScaleValue(160), ScaleValue(AY), ScaleValue(408),
      ScaleValue(27));
    Result.Properties.MaxLength := 200;
    Result.Text := AValor;
    oRotulo.FocusControl := Result;
  end;

  function BotonSelector(const ATexto: string; AX, AAncho: Integer;
    AResultado: TModalResult): TcxButton;
  begin
    Result := TcxButton.Create(Self);
    Result.Parent := Self;
    Result.SetBounds(ScaleValue(AX), ScaleValue(85), ScaleValue(AAncho),
      ScaleValue(30));
    Result.Anchors := [akLeft, akBottom];
    Result.Caption := ATexto;
    Result.ModalResult := AResultado;
  end;

begin
  inherited CreateNew(AOwner);
  AsignarRegistroLog(nil);
  Caption := 'Seleccionar ticket para FastReport · ' + AGrupo;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  PopupMode := pmExplicit;
  PopupParent := AOwner;
  ClientWidth := ScaleValue(600);
  ClientHeight := ScaleValue(132);

  oEtiqueta := TLabel.Create(Self);
  oEtiqueta.Parent := Self;
  oEtiqueta.SetBounds(ScaleValue(16), ScaleValue(16), 0, 0);
  oEtiqueta.Caption := 'Tipo de ticket';

  FTipo := TcxComboBox.Create(Self);
  FTipo.Parent := Self;
  FTipo.SetBounds(ScaleValue(16), ScaleValue(40), ScaleValue(568),
    ScaleValue(27));
  FTipo.Properties.DropDownListStyle := lsFixedList;
  FTipo.Properties.DropDownRows := 12;
  oEtiqueta.FocusControl := FTipo;
  for eTipo := Succ(Low(TTipoTicketTexto)) to High(TTipoTicketTexto) do
    if eTipo = ttValePromocional then
      FTipo.Properties.Items.Add('Vale promocional · Modelo general')
    else
      FTipo.Properties.Items.Add(NombreTicketTexto(eTipo));
  for rPromocion in APromociones do
    FTipo.Properties.Items.Add('Vale promocional · ' + rPromocion.Codigo +
      ' · ' + rPromocion.Nombre);

  FTextos := TPanel.Create(Self);
  FTextos.Parent := Self;
  FTextos.BevelOuter := bvNone;
  FTextos.SetBounds(ScaleValue(16), ScaleValue(79), ScaleValue(568),
    ScaleValue(72));
  FTitulo := CampoTexto('Título del vale', ATitulo, 0);
  FMensaje := CampoTexto('Mensaje adicional', AMensaje, 35);

  FQuitar := BotonSelector('Quitar diseño', 16, 112, mrRetry);
  FGuardarTextos := BotonSelector('Guardar textos', 136, 120, mrYes);
  oEditar := BotonSelector('Editar diseño', 344, 116, mrOk);
  oEditar.Default := True;
  oCancelar := BotonSelector('Cancelar', 468, 116, mrCancel);
  oCancelar.Cancel := True;

  FTipo.Properties.OnChange := ActualizarOpciones;
  FTipo.ItemIndex := Ord(ttVenta) - 1;
  ActualizarOpciones(nil);
  ActiveControl := FTipo;
end;

function TSelectorInformeTicket.Seleccion: Integer;
begin
  Result := FTipo.ItemIndex;
end;

procedure TSelectorInformeTicket.ActualizarOpciones(Sender: TObject);
var
  bModeloGeneral: Boolean;
begin
  bModeloGeneral := Seleccion = Ord(ttValePromocional) - 1;
  FTextos.Visible := bModeloGeneral;
  FGuardarTextos.Visible := bModeloGeneral;
  FQuitar.Visible := Seleccion >= Ord(ttValePromocional) - 1;
  if bModeloGeneral then
    ClientHeight := ScaleValue(204)
  else
    ClientHeight := ScaleValue(132);
end;

constructor TInformesPersonalizadosTickets.Create(AOwner: TWinControl;
  const APerfiles: TServiciosPerfilesUsuario;
  const ARepositorio: IRepositorioAppParam;
  const AParametros: IParametrosCaja;
  const AFormatos: IRepositorioFormatosImpresion;
  const ADisenarFastReport: TProc;
  const AVistaOriginal: TVistaPreviaOriginalTicket;
  const APromociones: TArray<TTicketPromocionDiseno>);
var
  oCatalogo: TProfileDicc;
  sNombre: string;
begin
  inherited CreateNew(AOwner);
  FPerfiles := APerfiles;
  FRepositorio := ARepositorio;
  FParametros := AParametros;
  FFormatos := AFormatos;
  FDisenarFastReport := ADisenarFastReport;
  FVistaOriginal := AVistaOriginal;
  FPromociones := APromociones;
  Caption := 'Informes personalizados tickets';
  Position := poOwnerFormCenter;
  BorderStyle := bsDialog;
  ClientWidth := ScaleValue(690);
  ClientHeight := ScaleValue(220);

  Etiqueta('Grupo de edición', 23);
  FGrupo := TcxComboBox.Create(Self);
  FGrupo.Parent := Self;
  FGrupo.SetBounds(ScaleValue(235), ScaleValue(18), ScaleValue(432),
    ScaleValue(27));
  FGrupo.Properties.MaxLength := 60;
  FGrupo.Properties.OnChange := CargarGrupo;
  Etiqueta('Formato FastReport de ventas', 63);
  FFastReport := TcxComboBox.Create(Self);
  FFastReport.Parent := Self;
  FFastReport.SetBounds(ScaleValue(235), ScaleValue(58), ScaleValue(432),
    ScaleValue(27));
  FFastReport.Properties.DropDownListStyle := lsFixedList;
  ListarFastReport;
  Etiqueta('Formato de retirada de lotes', 103);
  FRetirada := TcxComboBox.Create(Self);
  FRetirada.Parent := Self;
  FRetirada.SetBounds(ScaleValue(235), ScaleValue(98), ScaleValue(432),
    ScaleValue(27));
  FRetirada.Properties.DropDownListStyle := lsFixedList;
  FRetirada.Properties.Items.AddStrings(['', 'TEXTO42', 'TEXTO32']);
  Boton('Guardar grupo', 16, 145, 145, GuardarGrupo);
  Boton('Cargar originales de texto', 169, 145, 205, CargarOriginales);
  Boton('Editar plantillas de texto', 16, 182, 170, EditarTexto);
  Boton('Diseñar en FastReport', 194, 182, 174, EditarFastReport);
  Boton('Cerrar', 557, 182, 110, nil, True);

  FGrupo.Properties.Items.Add(cGrupoEdicionTicketActual);
  oCatalogo := nil;
  try
    if FPerfiles.Lectura.CargarPerfilFormulario(cPerfilGruposTicket, '', '',
      oCatalogo) and Assigned(oCatalogo) then
      for sNombre in oCatalogo.Keys do
        if not SameText(sNombre, cGrupoEdicionTicketActual) then
          FGrupo.Properties.Items.Add(sNombre);
  finally
    oCatalogo.Free;
  end;
  FGrupo.Text := cGrupoEdicionTicketActual;
  if Assigned(FParametros) then
    FGrupo.Text := FParametros.GetString(cParametroGrupoEdicionTicket,
      cGrupoEdicionTicketActual);
  CargarGrupo(nil);
end;

function TInformesPersonalizadosTickets.Grupo: string;
begin
  Result := Trim(FGrupo.Text);
end;

function TInformesPersonalizadosTickets.Perfil: string;
begin
  Result := PerfilGrupoTicket(Grupo);
end;

function TInformesPersonalizadosTickets.GrupoGuardado: Boolean;
begin
  Result := FGrupo.Properties.Items.IndexOf(Grupo) >= 0;
end;

function TInformesPersonalizadosTickets.EditarGrupoGuardado: Boolean;
begin
  Result := GrupoGuardado;
  if not Result then
    ShowMessage_fza('Guarda el grupo antes de editar sus formatos.');
end;

procedure TInformesPersonalizadosTickets.ListarFastReport;
var
  sFormato, sAnterior: string;
begin
  sAnterior := FFastReport.Text;
  FFastReport.Properties.Items.Clear;
  FFastReport.Properties.Items.Add('');
  for sFormato in FRepositorio.ListarFormatosInforme(
    'frmPrintFac', cPrefijoFormatoTicket) do
    FFastReport.Properties.Items.Add(sFormato);
  FFastReport.ItemIndex := FFastReport.Properties.Items.IndexOf(sAnterior);
end;

procedure TInformesPersonalizadosTickets.CargarGrupo(Sender: TObject);
var
  oPerfil: TProfileDicc;
  function Valor(const AClave: string): string;
  var
    rValor: TDictValue;
  begin
    Result := '';
    if Assigned(oPerfil) and oPerfil.TryGetValue(AClave, rValor) then
      Result := rValor.sValue;
  end;
begin
  if Assigned(FRetirada) then
  begin
    oPerfil := nil;
    try
      if GrupoGuardado then
        FPerfiles.Lectura.CargarPerfilFormulario(Perfil, '', '', oPerfil);
      FFastReport.ItemIndex := FFastReport.Properties.Items.IndexOf(
        Valor(cParametroFormatoTicket));
      FRetirada.ItemIndex := FRetirada.Properties.Items.IndexOf(
        Valor(PARAMETRO_FORMATO_RETIRADA_LOTES));
      FTituloVale := Valor(cParametroTituloValePromocional);
      FMensajeVale := Valor(cParametroMensajeValePromocional);
    finally
      oPerfil.Free;
    end;
  end;
end;

procedure TInformesPersonalizadosTickets.GrabarAjuste(const AClave,
  AValor: string);
begin
  if AValor <> '' then
    FPerfiles.Escritura.GrabarPerfil(PERFIL_TODOS, Perfil, AClave, AValor)
  else
    FPerfiles.Escritura.EliminarPerfil(PERFIL_TODOS, Perfil, AClave);
end;

procedure TInformesPersonalizadosTickets.GuardarGrupo(Sender: TObject);
var
  sNombre: string;
  c: Char;
  bValido: Boolean;
begin
  sNombre := Grupo;
  bValido := (sNombre <> '') and (Length(sNombre) <= 60);
  for c in sNombre do
    if c.IsControl or CharInSet(c, ['/', '\']) then
      bValido := False;
  if bValido then
  begin
    if not GrupoGuardado then
    begin
      FPerfiles.Escritura.GrabarPerfil(PERFIL_TODOS, cPerfilGruposTicket,
        sNombre, '1');
      FGrupo.Properties.Items.Add(sNombre);
    end;
    GrabarAjuste(cParametroFormatoTicket, FFastReport.Text);
    GrabarAjuste(PARAMETRO_FORMATO_RETIRADA_LOTES, FRetirada.Text);
    ShowMessage_fza('Grupo guardado.');
  end
  else
    ShowMessage_fza('Indica un nombre de grupo de hasta 60 caracteres.');
end;

procedure TInformesPersonalizadosTickets.CargarOriginales(Sender: TObject);
var
  oPerfil: TProfileDicc;
  eTipo: TTipoTicketTexto;
  sClave, sPerfil: string;
begin
  if EditarGrupoGuardado then
  begin
    sPerfil := Perfil;
    oPerfil := nil;
    try
      FPerfiles.Lectura.CargarPerfilFormulario(sPerfil, '', '', oPerfil);
      for eTipo := Succ(Low(TTipoTicketTexto)) to High(TTipoTicketTexto) do
      begin
        sClave := ClaveTicketTexto(eTipo);
        if not Assigned(oPerfil) or not oPerfil.ContainsKey(sClave) then
          FPerfiles.Escritura.GrabarPerfil(PERFIL_TODOS, sPerfil,
            sClave, '', PlantillaTicketTextoOriginal(eTipo));
      end;
    finally
      oPerfil.Free;
    end;
    ShowMessage_fza('Formatos de texto originales cargados.');
  end;
end;

procedure TInformesPersonalizadosTickets.EditarTexto(Sender: TObject);
begin
  if EditarGrupoGuardado then
    EditarPlantillasTicketTexto(Self, FPerfiles.Lectura, FPerfiles.Escritura,
      PERFIL_TODOS, '', '', True, Perfil, FVistaOriginal, FPromociones);
end;

procedure TInformesPersonalizadosTickets.EditarFastReport(Sender: TObject);
var
  oSelector: TSelectorInformeTicket;
  iSeleccion: Integer;
  eTipo: TTipoTicketTexto;
  rVale: TTicketPromocionDiseno;
  iAccion: TModalResult;
begin
  oSelector := TSelectorInformeTicket.Create(Self, Grupo, FTituloVale,
    FMensajeVale, FPromociones);
  try
    iAccion := oSelector.ShowModal;
    iSeleccion := oSelector.Seleccion;
    if (iAccion = mrYes) and EditarGrupoGuardado then
    begin
      GrabarAjuste(cParametroTituloValePromocional, oSelector.FTitulo.Text);
      GrabarAjuste(cParametroMensajeValePromocional, oSelector.FMensaje.Text);
      FTituloVale := oSelector.FTitulo.Text;
      FMensajeVale := oSelector.FMensaje.Text;
      ShowMessage_fza('Textos del vale guardados.');
    end;
  finally
    oSelector.Free;
  end;

  if (iAccion = mrOk) and (iSeleccion = Ord(ttVenta) - 1) and
     Assigned(FDisenarFastReport) then
  begin
    FDisenarFastReport();
    ListarFastReport;
  end
  else if (iAccion in [mrOk, mrRetry]) and
     (iSeleccion > Ord(ttVenta) - 1) and EditarGrupoGuardado then
  begin
    if iSeleccion >= Ord(ttValePromocional) - 1 then
    begin
      if iSeleccion >= Ord(High(TTipoTicketTexto)) then
        rVale := FPromociones[iSeleccion - Ord(High(TTipoTicketTexto))]
      else
      begin
        rVale := Default(TTicketPromocionDiseno);
        rVale.Id := cModeloValePromocionalComun;
        rVale.Nombre := NombreTicketTexto(ttValePromocional);
      end;
      if iAccion = mrOk then
        DisenarValePromocionalFastReport(FFormatos, Grupo, rVale, FTituloVale,
          FMensajeVale)
      else if MessageDlg_fza('¿Quitar el diseño FastReport de este vale ' +
        'para el grupo seleccionado?', mtConfirmation, [mbYes, mbNo],
        0) = mrYes then
        FFormatos.Eliminar(ContextoValePromocionalFastReport(Grupo).Informe,
          rVale.Id);
    end
    else if iAccion = mrOk then
    begin
      eTipo := TTipoTicketTexto(iSeleccion + 1);
      DisenarModeloTicketFastReport(FFormatos, Grupo, eTipo,
        CapturarOriginalTicket(FVistaOriginal, eTipo));
    end;
  end;
end;

procedure TInformesPersonalizadosTickets.Etiqueta(const ATexto: string;
  AY: Integer);
var
  oEtiqueta: TLabel;
begin
  oEtiqueta := TLabel.Create(Self);
  oEtiqueta.Parent := Self;
  oEtiqueta.Left := ScaleValue(16);
  oEtiqueta.Top := ScaleValue(AY);
  oEtiqueta.Caption := ATexto;
end;

procedure TInformesPersonalizadosTickets.Boton(const ATexto: string;
  AX, AY, AAncho: Integer; AEvento: TNotifyEvent; ACerrar: Boolean);
var
  oBoton: TcxButton;
begin
  oBoton := TcxButton.Create(Self);
  oBoton.Parent := Self;
  oBoton.SetBounds(ScaleValue(AX), ScaleValue(AY), ScaleValue(AAncho),
    ScaleValue(29));
  oBoton.Caption := ATexto;
  oBoton.OnClick := AEvento;
  if ACerrar then
  begin
    oBoton.Cancel := True;
    oBoton.ModalResult := mrClose;
  end;
end;

procedure MostrarInformesPersonalizadosTickets(AOwner: TWinControl;
  const APerfiles: TServiciosPerfilesUsuario;
  const ARepositorio: IRepositorioAppParam;
  const AParametros: IParametrosCaja;
  const AFormatos: IRepositorioFormatosImpresion;
  const ADisenarFastReport: TProc;
  const AVistaOriginal: TVistaPreviaOriginalTicket;
  const APromociones: TArray<TTicketPromocionDiseno>);
var
  oPantalla: TInformesPersonalizadosTickets;
begin
  oPantalla := TInformesPersonalizadosTickets.Create(AOwner, APerfiles,
    ARepositorio, AParametros, AFormatos, ADisenarFastReport, AVistaOriginal,
    APromociones);
  try
    oPantalla.ShowModal;
  finally
    oPantalla.Free;
  end;
end;

end.
