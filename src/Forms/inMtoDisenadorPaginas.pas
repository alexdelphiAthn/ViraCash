{ IDE de páginas de datos y publicación en los mantenimientos. }
unit inMtoDisenadorPaginas;

interface

uses
  System.Classes, Vcl.Controls, cxPC, cxButtons, cxLabel, cxTextEdit,
  cxDropDownEdit, cxCheckListBox, cxCheckBox, inMtoFrmBase,
  UniDataPaginasExtension;

type
  TfrmDisenadorPaginas = class(TfrmBase)
    cmbTipo, cmbOrigen, cmbDestino, cmbEnlace: TcxComboBox;
    cmbClase, cmbEntrada, cmbEvento, cmbSelector: TcxComboBox;
    cmbMotor, cmbPresentacion: TcxComboBox;
    edtNombre, edtGrupo: TcxTextEdit;
    lblAvisoNombre, lblAvisoGrupo: TcxLabel;
    lstCampos: TcxCheckListBox;
    chkMenu: TcxCheckBox;
    lblMaestro, lblCampos: TcxLabel;
    pcEditor: TcxPageControl;
    tsDatos, tsPublicar: TcxTabSheet;
    btnPublicar, btnCerrar, btnMarcarTodo, btnDesmarcarTodo: TcxButton;
    btnRotulos, btnSubir, btnBajar, btnAncho, btnSelector: TcxButton;
    btnDetalles, btnPantallaPropia: TcxButton;
    procedure EditarDetalles(Sender: TObject);
    procedure EditarPantallaPropia(Sender: TObject);
    procedure CambiarClase(Sender: TObject);
    procedure EditarRotulos(Sender: TObject);
    procedure EditarAncho(Sender: TObject);
    procedure EditarSelector(Sender: TObject);
    procedure MoverCampo(Sender: TObject);
    procedure CambiarNombrePagina(Sender: TObject);
    procedure CambiarNombreProyecto(Sender: TObject);
    procedure MarcarCampos(Sender: TObject);
    procedure ElegirPagina(Sender: TObject);
    procedure ElegirTipo(Sender: TObject);
    procedure ElegirOrigen(Sender: TObject);
    procedure ElegirDestino(Sender: TObject);
    procedure Publicar(Sender: TObject);
  private
    FRepo: TRepositorioPaginas;
    FPagina: TPaginaExtension;
    FAnfitriones, FClaves: TStringList;
    FCargando: Boolean;
    FSugerirNombreProyecto: Boolean;
    FProyectoGuardado: Boolean;
    FVersion: Integer;
    FOcupados: TArray<string>;
    procedure ValidarNombre(const ANombre: string);
    procedure Preparar;
    procedure CargarOrigenes;
    procedure CargarCampos;
    procedure AnadirDestino(const Titulo, Clase, Clave: string);
    procedure ActualizarPresentacion;
  public
    // AOcupados: nombres de los demás elementos del proyecto.
    class function Ejecutar(AOwner: TComponent;
      Repo: TRepositorioPaginas; var Pagina: TPaginaExtension;
      const AOcupados: TArray<string> = nil;
      AProyectoGuardado: Boolean = False): Boolean; static;
  end;

function EditarPaginasExtension(Anfitrion: TfrmBase): Boolean;
procedure ActualizarPestanasExtension(AFormulario: TfrmBase);

implementation

uses
  System.SysUtils, System.StrUtils, System.JSON, Vcl.Dialogs, Vcl.Forms, inMtoGen, inMtoPaginaExtension, inMtoProyectoConsultoria,
  inLibRegistroPantallas, inLibIdiomaConsultoria, inMtoSelectorConsultoria,
  inMtoDetallesConsultoria, Vcl.Menus, System.UITypes, cxSpinEdit,
  inLibMensajesVcl, inLibErroresBBDD, inLibMenuIconos, Winapi.Windows,
  inLibMsgConfiguracion;

{$R *.dfm}

const
  ClasesPagina: array[0..5] of string = ('Pantalla', 'Listado', 'Modal',
    'Análisis', 'Funcionalidad', 'Origen de datos');
  TiposOrigen: array[0..2] of string = (Tabla, Vista, Procedimiento);

function CodigoElegido(Indice: Integer; const Codigos: array of string): string;
begin
  Result := '';
  if (Indice >= 0) and (Indice <= High(Codigos)) then
    Result := Codigos[Indice];
end;

class function TfrmDisenadorPaginas.Ejecutar(AOwner: TComponent;
  Repo: TRepositorioPaginas; var Pagina: TPaginaExtension;
  const AOcupados: TArray<string>; AProyectoGuardado: Boolean): Boolean;
var
  F: TfrmDisenadorPaginas;
begin
  if not Repo.PuedeDisenar then
    raise EInvalidOpException.Create(TextoConsultoria('Falta el permiso de diseño.'));
  F := TfrmDisenadorPaginas.Create(AOwner);
  try
    F.FRepo := Repo;
    F.FPagina := Pagina;
    // FZ-ISSUE-2710. La página puede ser nueva en un proyecto ya guardado.
    F.FProyectoGuardado := AProyectoGuardado or
      ((Pagina.Version > 0) and (Pagina.Grupo <> ''));
    F.FOcupados := AOcupados;
    F.FAnfitriones := TStringList.Create;
    F.FClaves := TStringList.Create;
    try
      TraducirDatosPublicacion(F);
      // FormCreate de TfrmBase traduce el Caption por la jerarquía de
      // clases y, sin clave propia, deja 'frmBase' (FZ-ISSUE-2088).
      if (Trim(Pagina.Nombre) = '') and
        (AProyectoGuardado or (Length(AOcupados) > 0)) then
      begin
        F.Caption := TextoConsultoria('Añadir elemento…').TrimRight(['…', '.']);
        if Trim(Pagina.Grupo) <> '' then
          F.Caption := F.Caption + ' · ' + Pagina.Grupo;
      end
      else if Trim(Pagina.Nombre) = '' then
        F.Caption := TextoConsultoria('Nueva consultoría') + ' · ' +
          TextoConsultoria('Datos y publicación')
      else
        F.Caption := TextoConsultoria('Datos y publicación');
      F.btnPantallaPropia.Caption := TextoConsultoria('Menú e icono…');
      F.Preparar;
      Result := F.ShowModal = mrOk;
      if Result then
        Pagina := F.FPagina;
    finally
      F.FClaves.Free;
      F.FAnfitriones.Free;
    end;
  finally
    F.Free;
  end;
end;

procedure TfrmDisenadorPaginas.AnadirDestino(const Titulo, Clase, Clave: string);
begin
  if FAnfitriones.IndexOf(Clase) < 0 then
  begin
    FAnfitriones.Add(Clase);
    FClaves.Add(Clave);
    cmbDestino.Properties.Items.Add(Titulo);
  end;
end;

procedure TfrmDisenadorPaginas.Preparar;
var
  Archivo: TJSONValue;
  Par: TJSONPair;
  Destino: TDestinoPestana;
  Nombre: string;
  M: TfrmMtoGen;
  i: Integer;
begin
  FCargando := True;
  try
    AnadirDestino(TextoConsultoria('(Sin pestaña)'),'','');
    for Destino in DestinosPestana do
      AnadirDestino(Destino.Titulo, Destino.Clase.ClassName, Destino.CampoClave);
    for i := 0 to Screen.FormCount-1 do
      if Screen.Forms[i] is TfrmMtoGen then
      begin
        M := TfrmMtoGen(Screen.Forms[i]);
        // Las páginas en mantenimiento completo comparten clase: una
        // pestaña publicada ahí aparecería en todas.
        if not M.EsInstanciaBusqueda and (M.pkFieldName <> '') and
          not SameText(M.ClassName, 'TfrmMtoConsultoria') and
          Assigned(M.dsTablaG.DataSet) and
          Assigned(M.dsTablaG.DataSet.FindField(M.pkFieldName)) then
          AnadirDestino(M.Caption,M.ClassName,M.pkFieldName);
      end;
    for Nombre in ClasesPagina do
      cmbClase.Properties.Items.Add(TextoConsultoria(Nombre));
    cmbEvento.Properties.Items.Add('');
    cmbSelector.Properties.Items.Add('');
    Archivo := TJSONObject.ParseJSONValue(FPagina.Proyecto);
    try
      if Archivo is TJSONObject then
        for Par in TJSONObject(Archivo) do
          if SameText(ExtractFileExt(Par.JsonString.Value),'.psc') then
          begin
            Nombre := ChangeFileExt(Par.JsonString.Value,'');
            cmbEntrada.Properties.Items.Add(Nombre);
            cmbEvento.Properties.Items.Add(Nombre);
            cmbSelector.Properties.Items.Add(Nombre);
          end;
    finally
      Archivo.Free;
    end;
    for Nombre in TiposOrigen do
      cmbTipo.Properties.Items.Add(TextoConsultoria(Nombre));
    cmbPresentacion.Properties.Items.Add(
      TextoConsultoria('Ventana simple (modal)'));
    cmbPresentacion.Properties.Items.Add(
      TextoConsultoria('Mantenimiento completo'));
  finally
    FCargando := False;
  end;
  ElegirPagina(nil);
end;

procedure TfrmDisenadorPaginas.ElegirPagina(Sender: TObject);
var
  P: TPaginaExtension;
  Elegidos: TStringList;
  i, Posicion: Integer;
begin
  if not FCargando then
  begin
    FCargando := True;
    try
      P := FPagina;
      if P.Tipo = '' then
        P.Tipo := Tabla;
      FVersion := P.Version;
      edtNombre.Text := P.Nombre;
      FSugerirNombreProyecto := not FProyectoGuardado and
        (P.Version = 0) and (Trim(P.Grupo) = '');
      if FSugerirNombreProyecto then
        edtGrupo.Text := P.Nombre
      else
        edtGrupo.Text := P.Grupo;
      // FZ-ISSUE-2412: lo que no se puede cambiar sale apagado y con el
      // motivo debajo. Solo antes de guardar se puede cambiar de nombre.
      edtGrupo.Enabled := not FProyectoGuardado;
      lblAvisoGrupo.Caption := SAvisoNombreProyectoGuardado;
      lblAvisoGrupo.Visible := not edtGrupo.Enabled;
      edtNombre.Enabled := not P.Publicada;
      lblAvisoNombre.Caption := SAvisoNombrePaginaPublicada;
      lblAvisoNombre.Visible := P.Publicada;
      cmbClase.ItemIndex := IndexText(P.Clase, ClasesPagina);
      CambiarClase(nil);
      if P.UsaFastReport then
        cmbMotor.ItemIndex := 0
      else
        cmbMotor.ItemIndex := 1;
      cmbEntrada.ItemIndex := cmbEntrada.Properties.Items.IndexOf(P.Entrada);
      cmbEvento.ItemIndex := cmbEvento.Properties.Items.IndexOf(P.AntesGuardar);
      cmbSelector.ItemIndex := cmbSelector.Properties.Items.IndexOf(P.Selectores);
      cmbTipo.ItemIndex := IndexText(P.Tipo, TiposOrigen);
      CargarOrigenes;
      cmbOrigen.ItemIndex := cmbOrigen.Properties.Items.IndexOf(P.Origen);
      CargarCampos;
      Elegidos := TStringList.Create;
      try
        Elegidos.CommaText := P.Campos;
        for i := 0 to lstCampos.Items.Count-1 do
          lstCampos.Items[i].Checked :=
            Elegidos.IndexOf(lstCampos.Items[i].Text)>=0;
        for i := Elegidos.Count - 1 downto 0 do
        begin
          Posicion := lstCampos.Items.IndexOf(Elegidos[i]);
          if Posicion > 0 then
            lstCampos.Items[Posicion].Index := 0;
        end;
        if lstCampos.Items.Count > 0 then
          lstCampos.ItemIndex := 0;
      finally
        Elegidos.Free;
      end;
      chkMenu.Checked := P.Menu;
      AnadirDestino(P.Mantenimiento,P.Mantenimiento,P.Maestro);
      cmbDestino.ItemIndex := FAnfitriones.IndexOf(P.Mantenimiento);
      ElegirDestino(nil);
      cmbEnlace.ItemIndex := cmbEnlace.Properties.Items.IndexOf(P.Detalle);
      cmbPresentacion.ItemIndex := Ord(SameText(P.Presentacion,
        PresentacionMantenimiento));
      ActualizarPresentacion;
    finally
      FCargando := False;
    end;
  end;
end;

procedure TfrmDisenadorPaginas.CambiarNombrePagina(Sender: TObject);
begin
  if FSugerirNombreProyecto and not FCargando then
  begin
    FCargando := True;
    try
      edtGrupo.Text := edtNombre.Text;
    finally
      FCargando := False;
    end;
  end;
end;

procedure TfrmDisenadorPaginas.CambiarClase(Sender: TObject);
begin
  cmbMotor.Enabled := (CodigoElegido(cmbClase.ItemIndex, ClasesPagina) <> 'Origen de datos') and
    (CodigoElegido(cmbClase.ItemIndex, ClasesPagina) <> 'Funcionalidad');
  ActualizarPresentacion;
end;

// El mantenimiento completo solo se ofrece para lo que tiene lista: una
// pantalla, un listado o un análisis sobre tabla o vista.
procedure TfrmDisenadorPaginas.ActualizarPresentacion;
var
  sClase: string;
begin
  sClase := CodigoElegido(cmbClase.ItemIndex, ClasesPagina);
  cmbPresentacion.Enabled :=
    ((sClase = 'Pantalla') or (sClase = 'Listado') or
     (sClase = 'Análisis')) and
    (CodigoElegido(cmbTipo.ItemIndex, TiposOrigen) <> Procedimiento);
  if not cmbPresentacion.Enabled then
    cmbPresentacion.ItemIndex := 0;
  btnPantallaPropia.Enabled := (sClase <> 'Origen de datos') and
    not FPagina.EsPromocionTpv;
end;

procedure TfrmDisenadorPaginas.EditarPantallaPropia(Sender: TObject);
var
  oVentana: TfrmBase;
  oTitulo, oAtajo, oNuevo: TcxTextEdit;
  oMenu, oIcono: TcxComboBox;
  oPosicion: TcxSpinEdit;
  oPadres, oIconos: TStringList;
  oPrincipal: TMainMenu;
  oBoton: TcxButton;
  oArchivo: TOpenDialog;
  P: TPaginaExtension;
  sAtajo: string;
  bTerminado: Boolean;
  iResultado, iIconoPersonal: Integer;

  procedure Colocar(AControl: TWinControl; const ARotulo: string; AY: Integer);
  var
    oRotulo: TcxLabel;
  begin
    oRotulo := TcxLabel.Create(oVentana);
    oRotulo.Parent := oVentana;
    oRotulo.Caption := TextoConsultoria(ARotulo);
    oRotulo.Left := oVentana.ScaleValue(12);
    oRotulo.Top := oVentana.ScaleValue(AY);
    AControl.Parent := oVentana;
    AControl.SetBounds(oVentana.ScaleValue(12), oVentana.ScaleValue(AY + 22),
      oVentana.ScaleValue(436), oVentana.ScaleValue(25));
  end;

  procedure AnadirMenus(AItem: TMenuItem; const ARuta: string);
  var
    sRuta: string;
    j: Integer;
  begin
    sRuta := ARuta;
    if (AItem.Caption <> '') and (AItem.Caption <> '-') then
    begin
      if sRuta <> '' then
        sRuta := sRuta + ' / ';
      sRuta := sRuta + StripHotkey(AItem.Caption);
      if (AItem.Count > 0) and (AItem.Name <> '') then
      begin
        oPadres.Add(AItem.Name);
        oMenu.Properties.Items.Add(sRuta);
      end;
    end;
    for j := 0 to AItem.Count - 1 do
      AnadirMenus(AItem.Items[j], sRuta);
  end;

  procedure SeleccionarIconoPersonal(const AValor: string);
  begin
    if iIconoPersonal < 0 then
    begin
      iIconoPersonal := oIconos.Add(AValor);
      oIcono.Properties.Items.Add(TextoConsultoria('Icono PNG personalizado'));
    end
    else
      oIconos[iIconoPersonal] := AValor;
    oIcono.ItemIndex := iIconoPersonal;
  end;

  procedure AnadirIconos(AItem: TMenuItem);
  var
    j: Integer;
  begin
    if (AItem.ImageIndex >= 0) and (AItem.Name <> '') and
       not StartsText('mnuConsPagina', AItem.Name) then
    begin
      oIconos.Add(AItem.Name);
      oIcono.Properties.Items.Add(StripHotkey(AItem.Caption));
    end;
    for j := 0 to AItem.Count - 1 do
      AnadirIconos(AItem.Items[j]);
  end;

  procedure ConfigurarBoton(AX: Integer; const ATitulo: string;
    AResultado: TModalResult);
  begin
    oBoton := TcxButton.Create(oVentana);
    oBoton.Parent := oVentana;
    oBoton.SetBounds(oVentana.ScaleValue(AX), oVentana.ScaleValue(336),
      oVentana.ScaleValue(103), oVentana.ScaleValue(30));
    oBoton.Caption := TextoConsultoria(ATitulo);
    oBoton.ModalResult := AResultado;
    oBoton.Default := AResultado = mrOk;
    oBoton.Cancel := AResultado = mrCancel;
  end;

begin
  oVentana := TfrmBase.Create(Self);
  oPadres := TStringList.Create;
  oIconos := TStringList.Create;
  try
    oVentana.Caption := TextoConsultoria('Menú e icono…');
    oVentana.BorderStyle := bsDialog;
    oVentana.Position := poScreenCenter;
    oVentana.ClientWidth := oVentana.ScaleValue(460);
    oVentana.ClientHeight := oVentana.ScaleValue(380);
    oTitulo := TcxTextEdit.Create(oVentana);
    Colocar(oTitulo, 'Nombre del mantenimiento', 8);
    oTitulo.Properties.MaxLength := 100;
    oTitulo.Text := FPagina.TituloPantalla;
    oAtajo := TcxTextEdit.Create(oVentana);
    Colocar(oAtajo, 'Atajo de apertura', 61);
    oAtajo.Enabled := cmbPresentacion.ItemIndex = 1;
    if oAtajo.Enabled then
      oAtajo.Text := ShortCutToText(FPagina.AtajoPantalla);
    oMenu := TcxComboBox.Create(oVentana);
    Colocar(oMenu, 'Menú existente', 114);
    oMenu.Properties.DropDownListStyle := lsFixedList;
    oPadres.Add('');
    oMenu.Properties.Items.Add(TextoConsultoria('Consultoría por defecto'));
    oNuevo := TcxTextEdit.Create(oVentana);
    Colocar(oNuevo, 'Nombre del menú nuevo', 167);
    oNuevo.Properties.MaxLength := 53;
    oNuevo.Text := FPagina.MenuNuevo;
    oPosicion := TcxSpinEdit.Create(oVentana);
    Colocar(oPosicion, 'Posición en el menú (0 al final)', 220);
    oPosicion.Properties.MinValue := 0;
    oPosicion.Properties.MaxValue := 1000;
    oPosicion.Value := FPagina.PosicionMenu;
    oIcono := TcxComboBox.Create(oVentana);
    Colocar(oIcono, 'Icono del menú', 273);
    oIcono.Properties.DropDownListStyle := lsFixedList;
    oIconos.Add('');
    oIcono.Properties.Items.Add(TextoConsultoria('Sin icono'));
    if Assigned(Application.MainForm) then
    begin
      oPrincipal := Application.MainForm.Menu;
      if Assigned(oPrincipal) then
      begin
        AnadirMenus(oPrincipal.Items, '');
        AnadirIconos(oPrincipal.Items);
      end;
    end;
    oMenu.ItemIndex := oPadres.IndexOf(FPagina.MenuPadre);
    if oMenu.ItemIndex < 0 then
      oMenu.ItemIndex := 0;
    oIcono.ItemIndex := oIconos.IndexOf(FPagina.IconoPantalla);
    if oIcono.ItemIndex < 0 then
      oIcono.ItemIndex := 0;
    iIconoPersonal := -1;
    if EsIconoMenuPNG(FPagina.IconoPantalla) then
      SeleccionarIconoPersonal(FPagina.IconoPantalla);
    ConfigurarBoton(12, 'Importar PNG…', mrRetry);
    oArchivo := TOpenDialog.Create(oVentana);
    oArchivo.Filter := 'PNG (*.png)|*.png';
    oArchivo.Options := oArchivo.Options + [ofFileMustExist];
    ConfigurarBoton(234, 'Aceptar', mrOk);
    ConfigurarBoton(345, 'Cancelar', mrCancel);
    repeat
      bTerminado := True;
      iResultado := oVentana.ShowModal;
      if iResultado = mrRetry then
      begin
        bTerminado := False;
        if oArchivo.Execute then
          try
            SeleccionarIconoPersonal(ImportarIconoMenuPNG(oArchivo.FileName));
          except
            on E: Exception do
              MessageDlg_fza(E.Message, mtWarning, [mbOK], 0);
          end;
      end
      else if iResultado = mrOk then
      begin
        P := FPagina;
        P.Nombre := Trim(edtNombre.Text);
        P.TituloPantalla := Trim(oTitulo.Text);
        sAtajo := Trim(oAtajo.Text);
        P.AtajoPantalla := TextToShortCut(sAtajo);
        P.MenuPadre := CodigoElegido(oMenu.ItemIndex, oPadres.ToStringArray);
        P.MenuNuevo := Trim(oNuevo.Text);
        P.PosicionMenu := Trunc(oPosicion.Value);
        P.IconoPantalla := CodigoElegido(oIcono.ItemIndex, oIconos.ToStringArray);
        try
          if (sAtajo <> '') and (P.AtajoPantalla = 0) then
            raise EValidacionPagina.CreateFmt(TextoConsultoria(
              'Indique un atajo válido, por ejemplo %s.'),
              [ShortCutToText(ShortCut(VK_F7, [ssCtrl, ssShift]))]);
          if (P.MenuPadre <> '') and (P.MenuNuevo <> '') then
            raise EValidacionPagina.Create(TextoConsultoria(
              'Elija un menú existente o escriba el nombre de uno nuevo.'));
          ValidarAtajoPublicacion(P, FRepo);
          FPagina := P;
          if P.TieneConfiguracionMenu then
            chkMenu.Checked := True;
        except
          on E: EValidacionPagina do
          begin
            MessageDlg_fza(E.Message, mtWarning, [mbOK], 0);
            bTerminado := False;
          end;
        end;
      end;
    until bTerminado;
  finally
    oIconos.Free;
    oPadres.Free;
    oVentana.Free;
  end;
end;

procedure TfrmDisenadorPaginas.CambiarNombreProyecto(Sender: TObject);
begin
  if not FCargando then
    FSugerirNombreProyecto := False;
end;

procedure TfrmDisenadorPaginas.CargarOrigenes;
begin
  cmbOrigen.ItemIndex := -1;
  FRepo.Origenes(CodigoElegido(cmbTipo.ItemIndex, TiposOrigen),cmbOrigen.Properties.Items);
end;

procedure TfrmDisenadorPaginas.CargarCampos;
var
  S: string;
begin
  lstCampos.Items.Clear;
  cmbEnlace.Properties.Items.Clear;
  cmbEnlace.ItemIndex := -1;
  if cmbOrigen.ItemIndex >= 0 then
    FRepo.Columnas(CodigoElegido(cmbTipo.ItemIndex, TiposOrigen),cmbOrigen.Text,cmbEnlace.Properties.Items);
  for S in cmbEnlace.Properties.Items do
  begin
    lstCampos.Items.Add.Text := S;
    lstCampos.Items[lstCampos.Items.Count-1].Checked := True;
  end;
  lstCampos.Enabled := CodigoElegido(cmbTipo.ItemIndex, TiposOrigen) <> Procedimiento;
  btnMarcarTodo.Visible := lstCampos.Enabled;
  btnDesmarcarTodo.Visible := lstCampos.Enabled;
  btnMarcarTodo.Enabled := lstCampos.Items.Count > 0;
  btnDesmarcarTodo.Enabled := btnMarcarTodo.Enabled;
  btnRotulos.Enabled := lstCampos.Enabled and btnMarcarTodo.Enabled;
  btnSubir.Enabled := btnRotulos.Enabled and (lstCampos.Items.Count > 1);
  btnBajar.Enabled := btnSubir.Enabled;
  btnAncho.Enabled := btnRotulos.Enabled;
  // Un selector guarda el código elegido: solo cabe en una tabla.
  btnSelector.Enabled := btnRotulos.Enabled and
    (CodigoElegido(cmbTipo.ItemIndex, TiposOrigen) = Tabla);
  // Las líneas de un detalle cuelgan de un registro que se pueda grabar.
  btnDetalles.Enabled := btnSelector.Enabled;
  if btnRotulos.Enabled then
    lstCampos.ItemIndex := 0;
  if lstCampos.Enabled then
    lblCampos.Caption := TextoConsultoria('Campos de la lista y de la ficha')
  else
    lblCampos.Caption := TextoConsultoria('Entradas del procedimiento. La lista mostrará el primer resultado.');
end;

procedure TfrmDisenadorPaginas.MarcarCampos(Sender: TObject);
var
  i: Integer;
begin
  lstCampos.Items.BeginUpdate;
  try
    for i := 0 to lstCampos.Items.Count-1 do
      lstCampos.Items[i].Checked := Sender = btnMarcarTodo;
  finally
    lstCampos.Items.EndUpdate;
  end;
end;

procedure TfrmDisenadorPaginas.EditarRotulos(Sender: TObject);
var
  Campo: string;
  Lista, Ficha: TStringList;
  Valores: array[0..1] of string;
begin
  if lstCampos.ItemIndex >= 0 then
  begin
    Campo := lstCampos.Items[lstCampos.ItemIndex].Text;
    Lista := TStringList.Create;
    Ficha := TStringList.Create;
    try
      Lista.Text := FPagina.RotulosLista;
      Ficha.Text := FPagina.RotulosFicha;
      Valores[0] := Lista.Values[Campo];
      Valores[1] := Ficha.Values[Campo];
      if InputQuery(Format(TextoConsultoria('Rótulos de %s'), [Campo]),
        [TextoConsultoria('Cabecera de la lista'), TextoConsultoria('Etiqueta de la ficha (vacía usa la cabecera)')],
        Valores) then
      begin
        Lista.Values[Campo] := Trim(Valores[0]);
        Ficha.Values[Campo] := Trim(Valores[1]);
        FPagina.RotulosLista := Lista.Text;
        FPagina.RotulosFicha := Ficha.Text;
      end;
    finally
      Ficha.Free;
      Lista.Free;
    end;
  end;
end;

procedure TfrmDisenadorPaginas.MoverCampo(Sender: TObject);
var
  Actual, Destino: Integer;
begin
  Actual := lstCampos.ItemIndex;
  if Sender = btnSubir then
    Destino := Actual - 1
  else
    Destino := Actual + 1;
  if (Actual >= 0) and (Destino >= 0) and (Destino < lstCampos.Items.Count) then
  begin
    lstCampos.Items[Actual].Index := Destino;
    lstCampos.ItemIndex := Destino;
  end;
end;

// El campo elegido pasa a escogerse de una lista. El selector se guarda con
// la página; los declarados en la unidad de script se dejan como están.
procedure TfrmDisenadorPaginas.EditarSelector(Sender: TObject);
var
  sCampo: string;
  oReferencia: TReferenciaPagina;
  oRotulos: TStringList;
  bQuitar: Boolean;
begin
  if lstCampos.ItemIndex >= 0 then
  begin
    sCampo := lstCampos.Items[lstCampos.ItemIndex].Text;
    if not FPagina.ReferenciaDe(sCampo, oReferencia) then
    begin
      // Propuesta inicial: el rótulo que ya tenga el campo.
      oRotulos := TStringList.Create;
      try
        oRotulos.Text := FPagina.RotulosLista;
        oReferencia.Etiqueta := oRotulos.Values[sCampo];
      finally
        oRotulos.Free;
      end;
    end;
    if EditarSelectorCampo(Self, FRepo, sCampo, oReferencia, bQuitar) then
    begin
      if bQuitar then
        FPagina.QuitarReferencia(sCampo)
      else
        FPagina.FijarReferencia(oReferencia);
    end;
  end;
end;

// Tablas hijas que se editan en la ficha del mantenimiento completo.
procedure TfrmDisenadorPaginas.EditarDetalles(Sender: TObject);
var
  oDetalles: TArray<TDetallePagina>;
begin
  if cmbOrigen.ItemIndex >= 0 then
  begin
    oDetalles := FPagina.Detalles;
    if EditarDetallesPagina(Self, FRepo, cmbOrigen.Text, oDetalles) then
      FPagina.Detalles := oDetalles;
  end;
end;

procedure TfrmDisenadorPaginas.EditarAncho(Sender: TObject);
var
  Anchos: TStringList;
  Campo, Texto: string;
  Ancho: Integer;
begin
  if lstCampos.ItemIndex >= 0 then
  begin
    Campo := lstCampos.Items[lstCampos.ItemIndex].Text;
    Anchos := TStringList.Create;
    try
      Anchos.Text := FPagina.AnchosLista;
      Texto := Anchos.Values[Campo];
      if Texto = '' then
        Texto := IntToStr(AnchoColumnaConsultoria);
      while InputQuery(Format(TextoConsultoria('Ancho de %s'), [Campo]), TextoConsultoria('Ancho en píxeles'), Texto) do
      begin
        if TryStrToInt(Trim(Texto), Ancho) and (Ancho > 0) and
          (Ancho <= AnchoMaximoColumnaConsultoria) then
        begin
          if Ancho = AnchoColumnaConsultoria then
            Anchos.Values[Campo] := ''
          else
            Anchos.Values[Campo] := IntToStr(Ancho);
          FPagina.AnchosLista := Anchos.Text;
          Break;
        end;
        ShowMessage(Format(TextoConsultoria('Indica un ancho entre 1 y %d píxeles.'),
          [AnchoMaximoColumnaConsultoria]));
      end;
    finally
      Anchos.Free;
    end;
  end;
end;

procedure TfrmDisenadorPaginas.ElegirTipo(Sender: TObject);
begin
  if not FCargando then
  begin
    FCargando := True;
    try
      CargarOrigenes;
      CargarCampos;
      ActualizarPresentacion;
    finally
      FCargando := False;
    end;
  end;
end;

procedure TfrmDisenadorPaginas.ElegirOrigen(Sender: TObject);
begin
  if not FCargando then
    CargarCampos;
end;

procedure TfrmDisenadorPaginas.ElegirDestino(Sender: TObject);
begin
  cmbEnlace.Enabled := cmbDestino.ItemIndex > 0;
  if cmbEnlace.Enabled then
    lblMaestro.Caption := TextoConsultoria('Clave principal') + ': ' + FClaves[cmbDestino.ItemIndex]
  else
    lblMaestro.Caption := '';
end;

// FZ-ISSUE-2414: antes no se avisaba hasta guardar y, mientras, la lista
// enseñaba dos elementos iguales.
procedure TfrmDisenadorPaginas.ValidarNombre(const ANombre: string);
var
  sError: string;
begin
  sError := '';
  if ANombre = '' then
    sError := 'Falta el nombre.'
  else if MatchText(ANombre, FOcupados) then
    sError := 'Ese nombre ya pertenece a otro elemento del proyecto.';
  if sError <> '' then
  begin
    if edtNombre.CanFocus then
      edtNombre.SetFocus;
    raise EValidacionBBDD.Create(TextoConsultoria(sError));
  end;
end;

procedure TfrmDisenadorPaginas.Publicar(Sender: TObject);
var
  P: TPaginaExtension;
  Campos: TStringList;
  i: Integer;
begin
  if (FPagina.AtajoPantalla <> 0) and (cmbPresentacion.ItemIndex <> 1) then
    raise EValidacionBBDD.Create(TextoConsultoria(
      'La pantalla propia requiere la presentación Mantenimiento completo.'));
  P := Default(TPaginaExtension);
  P.Version := FVersion;
  P.Nombre := Trim(edtNombre.Text);
  ValidarNombre(P.Nombre);
  P.Tipo := CodigoElegido(cmbTipo.ItemIndex, TiposOrigen);
  P.Origen := cmbOrigen.Text;
  P.SoloOrigen := CodigoElegido(cmbClase.ItemIndex, ClasesPagina) = 'Origen de datos';
  P.Menu := chkMenu.Checked and not P.SoloOrigen;
  if (cmbDestino.ItemIndex > 0) and not P.SoloOrigen then
  begin
    P.Mantenimiento := FAnfitriones[cmbDestino.ItemIndex];
    P.Maestro := FClaves[cmbDestino.ItemIndex];
    P.Detalle := cmbEnlace.Text;
  end;
  Campos := TStringList.Create;
  try
    if P.Tipo <> Procedimiento then
      for i := 0 to lstCampos.Items.Count-1 do
        if lstCampos.Items[i].Checked then
          Campos.Add(lstCampos.Items[i].Text);
    P.Campos := Campos.CommaText;
  finally
    Campos.Free;
  end;

  FPagina.Clase := CodigoElegido(cmbClase.ItemIndex, ClasesPagina);
  FPagina.MotorImpresion := cmbMotor.Text;
  if cmbPresentacion.ItemIndex = 1 then
    FPagina.Presentacion := PresentacionMantenimiento
  else
    FPagina.Presentacion := PresentacionSimple;
  FPagina.Entrada := cmbEntrada.Text;
  FPagina.AntesGuardar := cmbEvento.Text;
  FPagina.Selectores := cmbSelector.Text;
  FPagina.SoloOrigen := P.SoloOrigen;
  if not FProyectoGuardado then
    FPagina.Grupo := Trim(edtGrupo.Text);
  FPagina.Nombre := P.Nombre;
  FPagina.Tipo := P.Tipo;
  FPagina.Origen := P.Origen;
  FPagina.Campos := P.Campos;
  FPagina.Mantenimiento := P.Mantenimiento;
  FPagina.Maestro := P.Maestro;
  FPagina.Detalle := P.Detalle;
  FPagina.Menu := P.Menu;
  ModalResult := mrOk;
end;

function EditarPaginasExtension(Anfitrion: TfrmBase): Boolean;
var
  Repo: TRepositorioPaginas;
  i: Integer;
begin
  Repo := TRepositorioPaginas.Create(Anfitrion.ConexionPrincipal,
    Anfitrion.Permisos,Anfitrion.IdentidadSesion.Usuario);
  try
    Result := EditarConsultoriaTMS(Anfitrion, Repo);
    if Result then
      for i := 0 to Screen.FormCount-1 do
        if Screen.Forms[i] is TfrmMtoGen then
          ActualizarPestanasExtension(TfrmMtoGen(Screen.Forms[i]));
  finally
    Repo.Free;
  end;
end;

procedure ActualizarPestanasExtension(AFormulario: TfrmBase);
var
  M: TfrmMtoGen;
  PC: TcxPageControl;
  P: TPaginaExtension;
  Repo: TRepositorioPaginas;
  Almacen: TComponent;
begin
  if AFormulario is TfrmMtoGen then
  begin
    M := TfrmMtoGen(AFormulario);
    if not M.EsInstanciaBusqueda and (M.pkFieldName <> '') and
      Assigned(M.ConexionPrincipal) and Assigned(M.Permisos) then
    begin
      Almacen := M.FindComponent('pcPestanas');
      if Almacen is TcxPageControl then
        PC := TcxPageControl(Almacen)
      else
        PC := M.pcPantalla;
      if PC = nil then
        Exit;
      RetirarPestanas(PC);
      Almacen := PC.FindComponent('RepositorioPaginasPublicadas');
      Almacen.Free;
      Repo := TRepositorioPaginas.Create(M.ConexionPrincipal,M.Permisos,
        M.IdentidadSesion.Usuario,PC);
      Repo.Name := 'RepositorioPaginasPublicadas';
      for P in Repo.Publicaciones do
        if SameText(P.Mantenimiento,M.ClassName) and
          SameText(P.Maestro,M.pkFieldName) then
          MontarPestana(PC,M.dsTablaG,Repo,P);
    end;
  end;
end;

end.
