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
  Vcl.Dialogs, cxButtons, cxDropDownEdit, cxTextEdit, inLibFTicket,
  inLibCajaParam, inLibRetiradaLotesIntf, inLibTicketImagenFR,
  inLibMensajesVcl;

type
  TInformesPersonalizadosTickets = class(TForm)
  private
    FPerfiles: TServiciosPerfilesUsuario;
    FRepositorio: IRepositorioAppParam;
    FParametros: IParametrosCaja;
    FFormatos: IRepositorioFormatosImpresion;
    FDisenarFastReport: TProc;
    FVistaOriginal: TVistaPreviaOriginalTicket;
    FGrupo, FFastReport, FRetirada, FPromocion: TcxComboBox;
    FPromociones: TArray<TTicketPromocionDiseno>;
    FTitulo, FMensaje: TcxTextEdit;
    function Grupo: string;
    function Perfil: string;
    function GrupoGuardado: Boolean;
    function EditarGrupoGuardado: Boolean;
    procedure CargarGrupo(Sender: TObject);
    procedure GuardarGrupo(Sender: TObject);
    procedure CargarOriginales(Sender: TObject);
    procedure EditarTexto(Sender: TObject);
    procedure EditarFastReport(Sender: TObject);
    procedure EditarValeFastReport(Sender: TObject);
    procedure QuitarValeFastReport(Sender: TObject);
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
  rPromo: TTicketPromocionDiseno;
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
  ClientHeight := ScaleValue(407);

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
  Etiqueta('Título del vale promocional', 143);
  FTitulo := TcxTextEdit.Create(Self);
  FTitulo.Parent := Self;
  FTitulo.SetBounds(ScaleValue(235), ScaleValue(138), ScaleValue(432),
    ScaleValue(27));
  FTitulo.Properties.MaxLength := 200;
  Etiqueta('Mensaje adicional del vale', 183);
  FMensaje := TcxTextEdit.Create(Self);
  FMensaje.Parent := Self;
  FMensaje.SetBounds(ScaleValue(235), ScaleValue(178), ScaleValue(432),
    ScaleValue(27));
  FMensaje.Properties.MaxLength := 200;
  Etiqueta('Elige o crea un grupo. Los ajustes vacíos conservan el valor ' +
    'anterior.', 221);
  Boton('Guardar grupo', 16, 252, 145, GuardarGrupo);
  Boton('Cargar formatos por defecto', 169, 252, 205, CargarOriginales);
  Boton('Editar plantillas de texto', 16, 289, 170, EditarTexto);
  Boton('Diseñar en FastReport', 194, 289, 174, EditarFastReport);
  Etiqueta('Vale de promoción (FastReport)', 331);
  FPromocion := TcxComboBox.Create(Self);
  FPromocion.Parent := Self;
  FPromocion.SetBounds(ScaleValue(235), ScaleValue(326), ScaleValue(432),
    ScaleValue(27));
  FPromocion.Properties.DropDownListStyle := lsFixedList;
  for rPromo in FPromociones do
    FPromocion.Properties.Items.Add(rPromo.Codigo + ' · ' + rPromo.Nombre);
  if Length(FPromociones) > 0 then
    FPromocion.ItemIndex := 0;
  Boton('Diseñar vale', 235, 364, 132, EditarValeFastReport);
  Boton('Quitar diseño del vale', 375, 364, 174, QuitarValeFastReport);
  Boton('Cerrar', 557, 364, 110, nil, True);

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
  if Assigned(FMensaje) then
  begin
    oPerfil := nil;
    try
      if GrupoGuardado then
        FPerfiles.Lectura.CargarPerfilFormulario(Perfil, '', '', oPerfil);
      FFastReport.ItemIndex := FFastReport.Properties.Items.IndexOf(
        Valor(cParametroFormatoTicket));
      FRetirada.ItemIndex := FRetirada.Properties.Items.IndexOf(
        Valor(PARAMETRO_FORMATO_RETIRADA_LOTES));
      FTitulo.Text := Valor(cParametroTituloValePromocional);
      FMensaje.Text := Valor(cParametroMensajeValePromocional);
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
    GrabarAjuste(cParametroTituloValePromocional, FTitulo.Text);
    GrabarAjuste(cParametroMensajeValePromocional, FMensaje.Text);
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
begin
  if Assigned(FDisenarFastReport) then
  begin
    FDisenarFastReport();
    ListarFastReport;
  end;
end;

procedure TInformesPersonalizadosTickets.EditarValeFastReport(Sender: TObject);
begin
  if (FPromocion.ItemIndex >= 0) and EditarGrupoGuardado then
    DisenarValePromocionalFastReport(FFormatos, Grupo,
      FPromociones[FPromocion.ItemIndex], FTitulo.Text, FMensaje.Text)
  else if FPromocion.ItemIndex < 0 then
    ShowMessage_fza('Guarda una promoción con código de ticket en Consultoría.');
end;

procedure TInformesPersonalizadosTickets.QuitarValeFastReport(Sender: TObject);
begin
  if (FPromocion.ItemIndex >= 0) and EditarGrupoGuardado and
     (MessageDlg_fza('¿Quitar el diseño FastReport para este vale y grupo?',
       mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
    FFormatos.Eliminar(ContextoValePromocionalFastReport(Grupo).Informe,
      FPromociones[FPromocion.ItemIndex].Id);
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
