unit inMtoTrufaRecogidas;

interface

uses
  System.Classes, Vcl.Forms, Vcl.ExtCtrls, Data.DB, Datasnap.DBClient, Uni,
  cxGrid, cxGridDBTableView, cxCalendar, cxTextEdit, cxButtons, cxLabel, cxPC,
  Vcl.Menus,
  inMtoFrmBase, inLibTrufaClasificacion, inLibControladorTrufa,
  UniDataTrufaClasificacion;

type
  TfrmTrufaRecogidas = class(TfrmBase)
  private type
    TAcciones = set of 1..18;
  private
    FDatos: TDatosTrufa;
    FControl: TControladorTrufa;
    Q: TDataSet;
    FConsulta: TUniQuery;
    FResumenTraza: TClientDataSet;
    FFuente: TDataSource;
    FGrid: TcxGrid;
    FVista: TcxGridDBTableView;
    FPestanas: TcxTabControl;
    FBarra: TPanel;
    FFecha: TcxDateEdit;
    FFiltro: TcxTextEdit;
    FInfo: TcxLabel;
    FTipo: TConsultasTrufa;
    FEmpresa, FAjustes: string;
    FFiltroRecogidas, FFiltroLotesDia: string;
    FAnfitrion: TComponent;
    FBotones: array[1..18] of TcxButton;
    FMenuAcciones: TPopupMenu;
    FMasAcciones: TcxButton;
    procedure Preparar;
    procedure RefrescarEnvasesAlActivar(Sender: TObject);
    procedure ValidarMotivoRetencion(Sender: TObject; var CanClose: Boolean);
    procedure Mostrar(ATipo: TConsultasTrufa; const AFiltro: string);
    procedure OrganizarAcciones(AActivas: TAcciones;
      const APrincipales: array of Integer);
    procedure LocalizarColumnas;
    procedure ActualizarPestana;
    procedure CambiarPestana(Sender: TObject);
    procedure Pulsar(Sender: TObject);
    procedure Etiqueta(AEnvase: Boolean);
    procedure Imprimir;
    procedure Bloqueo;
    function Seleccion(AClasificar: Boolean): TAportesTrufa;
    function Campo(const ANombre: string): string;
    function Lote: string;
    function LoteCampo: string;
  protected
    procedure DoClose(var AAction: TCloseAction); override;
  public
    destructor Destroy; override;
    procedure AplicarTraduccionActual; override;
    class procedure Abrir(AOwner: TComponent;
      const AEmpresa, AUsuario, ATemporada, APatron, ALote: string;
      const APermisos: TPermisosTrufa);
  end;

implementation

uses
  System.SysUtils, System.Variants, System.UITypes, Vcl.Controls,
  Vcl.Dialogs, Vcl.StdCtrls, System.Generics.Collections, cxGridLevel, cxGridTableView, cxGridCustomTableView,
  cxGridExportLink, inMtoTrufaClasificacion, inLibTrufaImpresion,
  inLibShowMto, inLibReagpVcl, inLibMensajesVcl, inLibConexionesIntf,
  inLibErroresBBDD, frxClass;

{$R *.dfm}

const
  PESTANA_RECOGIDAS = 0;
  PESTANA_LOTES_DIA = 1;

  Acciones: array[1..18] of string = (
    'Abrir compra', 'Clasificar', 'Reenvasar', 'Envases',
    'Trazabilidad', 'Márgenes', 'Ajustes Yeti', 'Etiqueta caja',
    'Etiqueta envase', 'Baja envase', 'Retener / liberar', 'Ficha / imprimir',
    'Excel', 'Historial', 'Empresas', 'Artículos', 'Consultar',
    'Patrón del lote agrupado');

function TfrmTrufaRecogidas.Campo(const ANombre: string): string;
begin
  if Q.IsEmpty or not Assigned(Q.FindField(ANombre)) then
    raise EValidacionRecogida.Create(SErrorTrufaSeleccionarFila);
  Result := Q.FieldByName(ANombre).AsString;
end;

function TfrmTrufaRecogidas.Lote: string;
begin
  Result := Campo('LOTE');
  if (Result = '') or (Result = 'TOTAL') then
    raise EValidacionRecogida.Create(SErrorTrufaSeleccionarRecogida);
end;

function TfrmTrufaRecogidas.LoteCampo: string;
begin
  Result := Lote;
  if Assigned(Q.FindField('LOTE_CAMPO')) and (Campo('LOTE_CAMPO') <> '') then
    Result := Campo('LOTE_CAMPO');
end;

procedure TfrmTrufaRecogidas.RefrescarEnvasesAlActivar(Sender: TObject);
var
  Id: string;
begin
  if (FTipo = ctEnvases) and Assigned(Q) and Q.Active and not Q.IsEmpty then
  begin
    Id := Campo('ID_ORIGEN');
    Mostrar(ctEnvases, FFiltro.Text);
    Q.Locate('ID_ORIGEN', Id, []);
  end;
end;

function TfrmTrufaRecogidas.Seleccion(AClasificar: Boolean): TAportesTrufa;
var
  I: Integer;
  R: TcxCustomGridRecord;
  Articulo, Almacen: string;
  IdGrupo: Int64;
  Aporte: TAporteTrufa;
  Incluidos: TDictionary<Int64, Byte>;

  function Valor(const AClave: string): Variant;
  begin
    Result := R.Values[FVista.GetColumnByFieldName(AClave).Index];
  end;

begin
  Result := nil;
  Articulo := Campo('ARTICULO');
  Almacen := Campo('ALMACEN');
  if FVista.Controller.SelectedRowCount = 0 then
    raise EValidacionRecogida.Create(SErrorTrufaSeleccionarRecogidas);
  Incluidos := TDictionary<Int64, Byte>.Create;
  try
    for I := 0 to FVista.Controller.SelectedRowCount - 1 do
    begin
      R := FVista.Controller.SelectedRows[I];
      if not R.IsData or (VarToStr(Valor('ARTICULO')) <> Articulo) or
        (VarToStr(Valor('ALMACEN')) <> Almacen) then
        raise EValidacionRecogida.Create(SErrorTrufaMismaEspecieAlmacen);
      if VarToStr(Valor('ESTADO')) = 'INMOVILIZADA' then
        raise EValidacionRecogida.Create(SErrorTrufaSeleccionRetenida);
      IdGrupo := StrToInt64Def(VarToStr(Valor('ID_GRUPO')), 0);
      if AClasificar and (IdGrupo > 0) and
         (VarToStr(Valor('ESTADO')) <> 'CLASIFICADA') then
      begin
        if Incluidos.TryAdd(IdGrupo, 0) then
          Result := Result + FDatos.OrigenesAgrupacion(IdGrupo);
      end
      else
      begin
        Aporte := Default(TAporteTrufa);
        Aporte.Lote := VarToStr(Valor('LOTE'));
        Aporte.Gramos := Gramos(Valor('NETO'));
        Aporte.Clave := TGUID.NewGuid.ToString;
        Aporte.IdGrupo := IdGrupo;
        Aporte.Agrupacion := VarToStr(Valor('AGRUPACION'));
        Result := Result + [Aporte];
      end;
    end;
  finally
    Incluidos.Free;
  end;
end;

procedure TfrmTrufaRecogidas.Preparar;
var
  I: Integer;
begin
  Caption := Format(STituloMateriaPrimaRecogida, [FEmpresa]);
  FConsulta := TUniQuery.Create(Self);
  FResumenTraza := TClientDataSet.Create(Self);
  Q := FConsulta;
  FFuente := TDataSource.Create(Self);
  FFuente.DataSet := Q;
  FPestanas := TcxTabControl.Create(Self);
  FPestanas.Parent := Self;
  FPestanas.Align := alClient;
  FPestanas.Tabs.Add('Recogidas');
  FPestanas.Tabs.Add('Lotes del día');
  FBarra := TPanel.Create(Self);
  FBarra.Parent := FPestanas;
  FBarra.Align := alTop;
  FBarra.Height := ScaleValue(172);
  FBarra.BevelOuter := bvNone;
  FFecha := TcxDateEdit.Create(Self);
  FFecha.Parent := FBarra;
  FFecha.Properties.InputKind := ikStandard;
  FFecha.Properties.AutoSelect := True;
  FFecha.Properties.SaveTime := False;
  FFecha.Date := Date;
  FFecha.SetBounds(ScaleValue(14), ScaleValue(12), ScaleValue(144),
    ScaleValue(26));
  FFiltro := TEditorTrufaSeleccionCompleta.Create(Self);
  FFiltro.Parent := FBarra;
  FFiltro.Properties.AutoSelect := True;
  FFiltro.Properties.MaxLength := 150;
  FFiltro.SetBounds(ScaleValue(170), ScaleValue(12), ScaleValue(390),
    ScaleValue(26));
  FInfo := TcxLabel.Create(Self);
  FInfo.Parent := FBarra;
  FInfo.AutoSize := False;
  FInfo.Properties.WordWrap := True;
  FInfo.SetBounds(ScaleValue(14), ScaleValue(86), ScaleValue(1090),
    ScaleValue(44));
  for I := Low(FBotones) to High(FBotones) do
  begin
    FBotones[I] := TcxButton.Create(Self);
    FBotones[I].Parent := FBarra;
    FBotones[I].Caption := Acciones[I];
    FBotones[I].Tag := I;
    FBotones[I].OnClick := Pulsar;
  end;
  FMenuAcciones := TPopupMenu.Create(Self);
  FMasAcciones := TcxButton.Create(Self);
  FMasAcciones.Parent := FBarra;
  FMasAcciones.Caption := SCaptionTrufaMasAcciones;
  FMasAcciones.Kind := cxbkDropDown;
  FMasAcciones.DropDownMenu := FMenuAcciones;
  FGrid := TcxGrid.Create(Self);
  FGrid.Parent := FPestanas;
  FGrid.Align := alClient;
  FVista := FGrid.CreateView(TcxGridDBTableView) as TcxGridDBTableView;
  FGrid.Levels.Add.GridView := FVista;
  FVista.DataController.DataSource := FFuente;
  FVista.OptionsData.Editing := False;
  FVista.OptionsData.Inserting := False;
  FVista.OptionsData.Deleting := False;
  FVista.OptionsView.GroupByBox := False;
  FVista.OptionsSelection.CellSelect := False;
end;

procedure TfrmTrufaRecogidas.Mostrar(ATipo: TConsultasTrufa;
  const AFiltro: string);
var
  I: Integer;
  Columna: TcxGridDBColumn;
  Activos: TAcciones;
  Principales: TArray<Integer>;

  procedure Rotular(const ACampo, ARotulo: string; AAncho: Integer = 122);
  var
    CampoDatos: TField;
    ColumnaDatos: TcxGridDBColumn;
  begin
    CampoDatos := Q.FindField(ACampo);
    if Assigned(CampoDatos) then
    begin
      CampoDatos.DisplayLabel := ARotulo;
      ColumnaDatos := FVista.GetColumnByFieldName(ACampo);
      if Assigned(ColumnaDatos) then
        ColumnaDatos.Width := ScaleValue(AAncho);
    end;
  end;

  procedure FormatearPesos(const ACampos: array of string);
  var
    Nombre: string;
    CampoPeso: TField;
  begin
    // Las consultas de recogidas expresan el peso en kg, al gramo.
    for Nombre in ACampos do
    begin
      CampoPeso := Q.FindField(Nombre);
      if CampoPeso is TNumericField then
        TNumericField(CampoPeso).DisplayFormat := '#,##0.000';
    end;
  end;

begin
  if (ATipo = ctMargenes) and not FControl.Permisos.Costes then
    raise EValidacionRecogida.Create(SErrorTrufaVerCostes);
  if (ATipo in [ctRecogidas, ctLotesDia]) and VarIsNull(FFecha.EditValue) then
    raise EValidacionRecogida.Create(SErrorTrufaFechaValida);
  FVista.BeginUpdate;
  try
    FVista.ClearItems;
    if ATipo = ctTrazabilidad then
    begin
      FDatos.AbrirTrazabilidad(FResumenTraza, AFiltro,
        FControl.Permisos.Costes);
      Q := FResumenTraza;
    end
    else
    begin
      FDatos.Abrir(FConsulta, ATipo, AFiltro, FFecha.Date,
        FControl.Permisos.Costes);
      Q := FConsulta;
    end;
    FFuente.DataSet := Q;
    case ATipo of
      ctRecogidas: FormatearPesos(['NETO', 'TOTAL_GRUPO', 'SALDO']);
      ctLotesDia: FormatearPesos(['NETO']);
      ctTrazabilidad: FormatearPesos(['NETO', 'KG', 'SALDO_CATEGORIA']);
      ctMargenes: FormatearPesos(['UTILES', 'EXISTENCIAS']);
      ctEnvases: FormatearPesos(['NETO', 'NETO_ENVASE', 'TARA']);
    end;
    FTipo := ATipo;
    FFiltro.Text := AFiltro;
    FVista.DataController.CreateAllItems;
    FVista.OptionsSelection.MultiSelect := ATipo = ctRecogidas;
    for I := 0 to FVista.ColumnCount - 1 do
      FVista.Columns[I].Width := ScaleValue(122);
    if ATipo in [ctRecogidas, ctTrazabilidad] then
    begin
      Rotular('LOTE', 'Lote', 180);
      Rotular('AGRUPACION', 'Agrupación', 215);
      Rotular('PRODUCTOR', 'Productor');
      Rotular('NOMBRE', 'Nombre del productor', 215);
      Rotular('PRODUCTOR_NOMBRE', 'Nombre del productor', 215);
      Rotular('COMPRA', 'Compra');
      Rotular('RECEPCION', 'Recepción');
      Rotular('RECOGIDA', 'Recogida');
      Rotular('ALMACEN', 'Almacén');
      Rotular('ESPECIE', 'Especie');
      Rotular('PAIS', 'País');
      Rotular('NETO', 'Neto (kg)');
      Rotular('MOTIVO', 'Motivo');
    end;
    if ATipo = ctRecogidas then
    begin
      Rotular('TOTAL_GRUPO', 'Total del grupo (kg)', 165);
      Rotular('SALDO', 'Saldo (kg)');
      Rotular('ESTADO', 'Estado');
      Rotular('SERIE', 'Serie');
      Rotular('NUMERO', 'Número');
      Rotular('SKU', 'SKU');
      Rotular('ARTICULO', 'Artículo');
    end;
    // FZ-ISSUE-2717: Rotular solo aplica los campos de la consulta activa.
    if ATipo in [ctEnvases, ctVersiones, ctMargenes, ctAjustes] then
    begin
      Rotular('LOTE', 'Lote', 180);
      Rotular('FECHA', 'Fecha', 165);
      Rotular('ESPECIE', 'Especie');
      Rotular('SKU', 'Código SKU', 180);
      Rotular('ARTICULO', 'Artículo', 160);
      Rotular('CATEGORIA', 'Categoría');
    end;
    if ATipo = ctEnvases then
    begin
      Rotular('ENVASE', 'Envase', 170);
      Rotular('ID_ORIGEN', 'Identificador de origen', 202);
      Rotular('LOTE_CAMPO', 'Lote de campo', 180);
      Rotular('AGRUPACION', 'Agrupación', 215);
      Rotular('PAIS', 'País');
      Rotular('NETO', 'Neto partida (kg)', 160);
      Rotular('TIPO_ENVASE', 'Tipo de envase', 155);
      Rotular('NETO_ENVASE', 'Neto envase (kg)', 160);
      Rotular('TARA', 'Tara (kg)');
      Rotular('UBICACION', 'Ubicación', 152);
      Rotular('ESTADO', 'Estado');
      Rotular('REIMPRESIONES', 'Reimpresiones', 155);
    end;
    if ATipo = ctVersiones then
    begin
      Rotular('VERSION', 'Versión');
      Rotular('OPERARIO', 'Operario');
      Rotular('ACCION', 'Acción');
      Rotular('DETALLE', 'Detalle', 350);
    end;
    if ATipo = ctMargenes then
    begin
      Rotular('ALMACEN', 'Almacén');
      Rotular('COMPRA', 'Coste de compra (€)', 185);
      Rotular('UTILES', 'Peso útil (kg)', 147);
      Rotular('COSTE_KG', 'Coste (€/kg)', 140);
      Rotular('INGRESOS', 'Ingresos (€)', 143);
      Rotular('COSTE_VENDIDO', 'Coste de lo vendido (€)', 210);
      Rotular('MARGEN', 'Margen (€)');
      Rotular('PORCENTAJE', 'Margen (%)');
      Rotular('EXISTENCIAS', 'Existencias (kg)', 160);
      Rotular('VALOR', 'Valor (€)');
    end;
    if ATipo = ctAjustes then
      Rotular('EMPRESA', 'Empresa');
    if ATipo = ctLotesDia then
    begin
      Columna := FVista.GetColumnByFieldName('LOTE');
      Q.FieldByName('LOTE').DisplayLabel := 'Lote del día';
      Columna.Width := ScaleValue(215);
      Q.FieldByName('RECOGIDA').DisplayLabel := 'Fecha de recogida';
      Q.FieldByName('PAIS').DisplayLabel := 'País';
      Q.FieldByName('ESPECIE').DisplayLabel := 'Especie';
      Q.FieldByName('ALMACEN').DisplayLabel := 'Almacén';
      Q.FieldByName('RECOGIDAS').DisplayLabel := 'Recogidas';
      Q.FieldByName('NETO').DisplayLabel := 'Neto total (kg)';
      Q.FieldByName('ESTADO').DisplayLabel := 'Estado';
      Columna := FVista.GetColumnByFieldName('LOTE_CAMPO');
      Columna.Visible := False;
      Columna.VisibleForCustomization := False;
    end;
    if ATipo = ctTrazabilidad then
    begin
      Rotular('BLOQUEADO', 'Bloqueado');
      Rotular('FECHA', 'Fecha');
      Rotular('TIPO', 'Tipo');
      Rotular('DOCUMENTO', 'Documento');
      Rotular('CATEGORIA', 'Categoría');
      Rotular('SENTIDO', 'Sentido');
      Rotular('KG', 'Peso (kg)');
      Rotular('CLIENTE', 'Cliente');
      Rotular('CLIENTE_NOMBRE', 'Nombre del cliente', 215);
      Rotular('FACTURA', 'Factura');
      Rotular('ENVASE', 'Envase');
      Rotular('OPERARIO', 'Operario');
      Rotular('MEZCLA', 'Mezcla');
      Rotular('VERSION', 'Versión');
      Rotular('MOTIVO_MERMA', 'Motivo de merma', 175);
      Rotular('CONCEPTO', 'Concepto');
      Rotular('SALDO_CATEGORIA', 'Saldo por categoría (kg)', 190);
      Rotular('ENVASES', 'Envases');
      Rotular('LOTE_DEVUELTO', 'Lote devuelto', 180);
      Rotular('VENTA_ORIGEN', 'Venta de origen', 155);
      Columna := FVista.GetColumnByFieldName('LOTE_CAMPO');
      if Assigned(Columna) then
      begin
        Columna.Visible := False;
        Columna.VisibleForCustomization := False;
      end;
      Columna := FVista.GetColumnByFieldName('COSTE_ORIGEN_KG');
      Q.FieldByName('COSTE_ORIGEN_KG').DisplayLabel := 'Coste de origen (€/kg)';
      Columna.Width := ScaleValue(155);
      Columna.Visible := FControl.Permisos.Costes;
      Columna.VisibleForCustomization := Columna.Visible;
      Columna := FVista.GetColumnByFieldName('COSTE_ORIGEN');
      Q.FieldByName('COSTE_ORIGEN').DisplayLabel := 'Coste de origen (€)';
      Columna.Width := ScaleValue(155);
      Columna.Visible := FControl.Permisos.Costes;
      Columna.VisibleForCustomization := Columna.Visible;
    end;
    if Assigned(FVista.GetColumnByFieldName('AGRUPACION')) then
      FVista.GetColumnByFieldName('AGRUPACION').Width := ScaleValue(215);
    if Assigned(FVista.GetColumnByFieldName('ID_GRUPO')) then
    begin
      FVista.GetColumnByFieldName('ID_GRUPO').Visible := False;
      FVista.GetColumnByFieldName('ID_GRUPO').VisibleForCustomization := False;
    end;
  finally
    FVista.EndUpdate;
  end;
  LocalizarColumnas;
  Activos := [5,7,12,13,17];
  FBotones[2].Caption := Acciones[2];
  FBotones[12].Caption := Acciones[12];
  FFecha.Visible := ATipo in [ctRecogidas, ctLotesDia];
  FInfo.Height := ScaleValue(44);
  FFiltro.Visible := ATipo in [ctRecogidas, ctLotesDia, ctTrazabilidad,
    ctMargenes];
  if not FFiltro.Visible then
    Exclude(Activos, 17);
  if FControl.Permisos.Costes then
    Include(Activos, 6);
  case ATipo of
    ctRecogidas:
      begin
        FFiltroRecogidas := AFiltro;
        Activos := Activos + [1,2,3,4,8,14];
        Principales := [2,1,3,4,5];
        FBotones[12].Caption := SCaptionTrufaFichaClasificacion;
        FFiltro.Properties.Nullstring := 'Almacén o lote';
        FInfo.Caption := SInfoTrufaFiltroRecogidas;
      end;
    ctLotesDia:
      begin
        FFiltroLotesDia := AFiltro;
        Activos := Activos + [2,3,4];
        Principales := [2,3,4,5];
        FBotones[2].Caption := SCaptionTrufaClasificarLote;
        FBotones[12].Caption := SCaptionTrufaFichaClasificacion;
        FFiltro.Properties.Nullstring := 'País o lote del día';
        FInfo.Caption := SInfoTrufaFiltroLotesDia;
      end;
    ctTrazabilidad:
      begin
        Activos := Activos + [2,4,8,11,14];
        Principales := [2,4];
        FBotones[2].Caption := SCaptionTrufaClasificarLote;
        FFiltro.Properties.Nullstring := 'Buscar en trazabilidad';
        FInfo.Caption := SInfoTrufaFiltroTrazabilidad;
      end;
    ctMargenes:
      begin
        FFiltro.Properties.Nullstring := 'Lote';
        FInfo.Caption := SInfoTrufaFiltroMargenes;
      end;
    ctEnvases:
      begin
        Activos := Activos + [9,10,14];
        Principales := [9,5];
        FInfo.Caption := Format(SInfoTrufaEnvasesLote, [AFiltro]);
      end;
    ctAjustes:
      begin
        Activos := Activos + [15,16];
        Principales := [15,16];
        if FControl.Permisos.Modificar and
           SameText(IdentidadSesion.GrupoRaiz, 'S') then
          Include(Activos, 18);
        FInfo.Height := ScaleValue(66);
        FInfo.Caption := Format(SInfoTrufaPatronEmpresa,
          [FDatos.PatronAgrupacion]) + sLineBreak + FAjustes;
      end;
    ctVersiones:
      FInfo.Caption := Format(SInfoTrufaHistorial, [AFiltro]);
  end;
  if not FControl.Permisos.Modificar then
    Activos := Activos - [2,3,10,11];
  if not FControl.Permisos.Imprimir then
    Activos := Activos - [8,9,12];
  if not FControl.Permisos.Exportar then
    Exclude(Activos, 13);
  OrganizarAcciones(Activos, Principales);
  ActualizarPestana;
end;

procedure TfrmTrufaRecogidas.LocalizarColumnas;
var
  I: Integer;
  Columna: TcxGridDBColumn;
  CampoDatos: TField;
  Clave, Rotulo: string;
begin
  if Assigned(FVista) then
  begin
    FVista.BeginUpdate;
    try
      for I := 0 to FVista.ColumnCount - 1 do
      begin
        Columna := FVista.Columns[I];
        CampoDatos := Columna.DataBinding.Field;
        if Assigned(CampoDatos) then
        begin
          Clave := UpperCase(CampoDatos.FieldName);
          case FTipo of
            ctEnvases:
              if Clave = 'NETO' then
                Clave := 'NETO_PARTIDA';
            ctLotesDia:
              if Clave = 'NETO' then
                Clave := 'NETO_TOTAL'
              else if Clave = 'LOTE' then
                Clave := 'LOTE_DIA';
            ctMargenes:
              if Clave = 'COMPRA' then
                Clave := 'COMPRA_MARGEN';
          end;
          Rotulo := CampoDatos.DisplayLabel;
          if Assigned(Traducciones) then
            Rotulo := Traducciones.Traducir(
              'inMtoTrufaRecogidas.Columna.' + Clave, Rotulo);
          Columna.Caption := Rotulo;
        end;
      end;
    finally
      FVista.EndUpdate;
    end;
  end;
end;

procedure TfrmTrufaRecogidas.AplicarTraduccionActual;
begin
  inherited;
  LocalizarColumnas;
end;

procedure TfrmTrufaRecogidas.OrganizarAcciones(AActivas: TAcciones;
  const APrincipales: array of Integer);
const
  OrdenMenu: array[0..16] of Integer =
    (1, 2, 3, 4, 8, 9, 11, 10, 5, 12, 14, 6, 13, 7, 15, 16, 18);
var
  I, N, Y: Integer;
  Opcion: TMenuItem;
begin
  for I := Low(FBotones) to High(FBotones) do
    FBotones[I].Visible := False;
  FBotones[17].Visible := 17 in AActivas;
  FBotones[17].SetBounds(ScaleValue(576), ScaleValue(8), ScaleValue(130),
    ScaleValue(30));
  if FBotones[17].Visible then
    Y := 46
  else
    Y := 12;
  N := 0;
  for I in APrincipales do
    if I in AActivas then
    begin
      FBotones[I].SetBounds(ScaleValue(14 + N * 157), ScaleValue(Y),
        ScaleValue(149), ScaleValue(31));
      FBotones[I].Visible := True;
      Exclude(AActivas, I);
      Inc(N);
    end;
  FMenuAcciones.Items.Clear;
  for I in OrdenMenu do
    if I in AActivas then
    begin
      Opcion := TMenuItem.Create(FMenuAcciones);
      Opcion.Caption := FBotones[I].Caption;
      Opcion.Tag := I;
      Opcion.OnClick := Pulsar;
      FMenuAcciones.Items.Add(Opcion);
    end;
  FMasAcciones.SetBounds(ScaleValue(14 + N * 157), ScaleValue(Y),
    ScaleValue(149), ScaleValue(31));
  FMasAcciones.Visible := FMenuAcciones.Items.Count > 0;
  FInfo.Top := ScaleValue(Y + 39);
  FBarra.Height := FInfo.Top + FInfo.Height + ScaleValue(4);
end;

procedure TfrmTrufaRecogidas.ActualizarPestana;
var
  Indice: Integer;
begin
  case FTipo of
    ctRecogidas: Indice := PESTANA_RECOGIDAS;
    ctLotesDia: Indice := PESTANA_LOTES_DIA;
  else
    Indice := -1;
  end;
  FPestanas.OnChange := nil;
  try
    FPestanas.TabIndex := Indice;
  finally
    FPestanas.OnChange := CambiarPestana;
  end;
end;

procedure TfrmTrufaRecogidas.CambiarPestana(Sender: TObject);
begin
  try
    case FPestanas.TabIndex of
      PESTANA_RECOGIDAS: Mostrar(ctRecogidas, FFiltroRecogidas);
      PESTANA_LOTES_DIA: Mostrar(ctLotesDia, FFiltroLotesDia);
    end;
  except
    on E: Exception do
    begin
      ActualizarPestana;
      if not AvisarValidacionRecogida(E) then
        raise;
    end;
  end;
end;

procedure TfrmTrufaRecogidas.Etiqueta(AEnvase: Boolean);
var
  Texto, Origen: string;
  DatosCaja: TUniQuery;
begin
  if AEnvase then
    ImprimirEtiquetasEnvase(FDatos, [Campo('ENVASE')])
  else
  begin
    Origen := LoteCampo;
    if Origen <> Lote then
      raise EValidacionRecogida.Create(
        SErrorTrufaSeleccionarEntradaCaja);
    DatosCaja := TUniQuery.Create(nil);
    try
      FDatos.Abrir(DatosCaja, ctCaja, Origen);
      Texto := DatosCaja.FieldByName('ESPECIE').AsString + sLineBreak;
      if DatosCaja.FieldByName('AGRUPACION').AsString <> '' then
        Texto := Texto + 'Agrupación ' +
          DatosCaja.FieldByName('AGRUPACION').AsString + sLineBreak;
      Texto := Texto + DatosCaja.FieldByName('PRODUCTOR').AsString + ' ' +
        DatosCaja.FieldByName('NOMBRE').AsString + sLineBreak +
        DatosCaja.FieldByName('PAIS').AsString + '  ' +
        DatosCaja.FieldByName('RECOGIDA').AsString + sLineBreak;
      Texto := Texto + Format('Neto %.3f kg',
        [DatosCaja.FieldByName('NETO').AsFloat]);
      ImprimirTrufa(Origen, Texto, Origen);
      FDatos.Registrar(Origen, 'CAJA', Origen);
    finally
      DatosCaja.Free;
    end;
  end;
end;

procedure TfrmTrufaRecogidas.Imprimir;
var
  DatosFicha: TUniQuery;
  TrazaFicha: TClientDataSet;
  Texto, Origen, Referencia: string;
  IdGrupo: Int64;
  Informe: TfrxReport;
  IncluirCostes: Boolean;
begin
  if FTipo in [ctRecogidas, ctLotesDia] then
  begin
    Origen := LoteCampo;
    Referencia := Origen;
    IdGrupo := Q.FieldByName('ID_GRUPO').AsLargeInt;
    DatosFicha := TUniQuery.Create(nil);
    try
      if IdGrupo > 0 then
      begin
        FDatos.AbrirClasificacionLote(DatosFicha, IdGrupo);
        if not DatosFicha.IsEmpty then
          Referencia := DatosFicha.FieldByName('LOTE').AsString;
      end
      else
        FDatos.Abrir(DatosFicha, ctClasificacion, Origen);
      if DatosFicha.IsEmpty then
        raise EValidacionRecogida.Create(
          SErrorTrufaSeleccionSinClasificacion);
      Texto := TextoFichaTrufa(DatosFicha);
      FDatos.Registrar(Origen, 'FICHA', Texto);
      ImprimirTrufa(Format(STituloTrufaImprimirClasificacion, [Referencia]),
        Texto);
    finally
      DatosFicha.Free;
    end;
  end
  else if FTipo = ctTrazabilidad then
  begin
    Origen := LoteCampo;
    Referencia := Campo('AGRUPACION');
    if Referencia = '' then
      Referencia := Lote;
    IncluirCostes := FControl.Permisos.Costes and
      (MessageDlg(SPreguntaTrufaIncluirCostesOrigen,
        mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes);
    TrazaFicha := TClientDataSet.Create(nil);
    try
      FDatos.AbrirTrazabilidad(TrazaFicha, Origen, IncluirCostes);
      Informe := CrearFichaTrazabilidadTrufa(TrazaFicha, Referencia,
        IncluirCostes, Texto);
      try
        FDatos.Registrar(Origen, 'FICHA', Texto);
        Informe.ShowReport;
      finally
        Informe.Free;
      end;
    finally
      TrazaFicha.Free;
    end;
  end
  else if FTipo = ctVersiones then
    ImprimirTrufa(Format(STituloTrufaImprimirVersion, [Campo('VERSION')]),
      Campo('DETALLE'))
  else
    ImprimirTrufa(Caption, TextoFichaTrufa(Q));
end;

procedure TfrmTrufaRecogidas.ValidarMotivoRetencion(Sender: TObject;
  var CanClose: Boolean);
var
  Dialogo: TForm;
  Entrada: TEdit;
begin
  Dialogo := TForm(Sender);
  Entrada := TEdit(Dialogo.FindComponent('MotivoRetencion'));
  CanClose := (Dialogo.ModalResult <> mrOk) or (Trim(Entrada.Text) <> '');
  if not CanClose then
  begin
    MessageDlg_fza(SErrorTrufaMotivoObligatorio, mtWarning, [mbOK], 0);
    Entrada.SetFocus;
  end;
end;

procedure TfrmTrufaRecogidas.Bloqueo;
var
  Motivo, Titulo, Origen, Documento, Factura, Envase: string;
  Retener: Boolean;
  Confirmacion: TForm;
  Expediciones: TStringList;
  Detalle: TMemo;
  EtiquetaMotivo: TLabel;
  EntradaMotivo: TEdit;
  Aceptar, Cancelar: TButton;
begin
  FControl.ExigirEdicion;
  Origen := LoteCampo;
  Retener := Campo('BLOQUEADO') <> 'S';
  Mostrar(ctTrazabilidad, Origen);
  if Retener then
    Titulo := STituloInmovilizarTrufa
  else
    Titulo := STituloLiberarTrufa;
  Expediciones := TStringList.Create;
  try
    Expediciones.Sorted := True;
    Expediciones.Duplicates := dupIgnore;
    Q.DisableControls;
    try
      Q.First;
      while not Q.Eof do
      begin
        if (Campo('SENTIDO') = 'S') and
           ((Campo('TIPO') = 'AV') or (Campo('TIPO') = 'VE') or
            (Campo('TIPO') = 'FC')) then
        begin
          Documento := Campo('TIPO') + ' ' + Campo('DOCUMENTO');
          Factura := Campo('FACTURA');
          Envase := Campo('ENVASE');
          if (Campo('TIPO') = 'AV') and (Factura <> '') and
             (Factura <> '/') then
            Documento := Documento + ' · factura ' + Factura;
          if Envase <> '' then
            Documento := Documento + ' · envase ' + Envase;
          if Campo('CLIENTE_NOMBRE') <> '' then
            Documento := Documento + ' · ' + Campo('CLIENTE_NOMBRE');
          Expediciones.Add(Documento);
        end;
        Q.Next;
      end;
    finally
      Q.First;
      Q.EnableControls;
    end;
    if Expediciones.Count = 0 then
      Expediciones.Add(SInfoTrufaSinExpediciones);
    Confirmacion := TForm.CreateNew(Self);
    try
      Confirmacion.Caption := Format(STituloTrufaExpedicionesAfectadas,
        [Titulo, Origen]);
      Confirmacion.Position := poOwnerFormCenter;
      Confirmacion.BorderStyle := bsDialog;
      Confirmacion.ClientWidth := ScaleValue(680);
      Confirmacion.ClientHeight := ScaleValue(340);
      Detalle := TMemo.Create(Confirmacion);
      Detalle.Parent := Confirmacion;
      Detalle.SetBounds(ScaleValue(16), ScaleValue(16), ScaleValue(648), ScaleValue(214));
      Detalle.ReadOnly := True;
      Detalle.ScrollBars := ssVertical;
      Detalle.Lines.Assign(Expediciones);
      EtiquetaMotivo := TLabel.Create(Confirmacion);
      EtiquetaMotivo.Parent := Confirmacion;
      EtiquetaMotivo.SetBounds(ScaleValue(16), ScaleValue(241), ScaleValue(648), ScaleValue(22));
      EtiquetaMotivo.Caption := SInfoTrufaMotivoAgrupacion;
      EntradaMotivo := TEdit.Create(Confirmacion);
      EntradaMotivo.Name := 'MotivoRetencion';
      EntradaMotivo.Text := '';
      EntradaMotivo.Parent := Confirmacion;
      EntradaMotivo.SetBounds(ScaleValue(16), ScaleValue(265), ScaleValue(648), ScaleValue(24));
      EntradaMotivo.MaxLength := 250;
      Aceptar := TButton.Create(Confirmacion);
      Aceptar.Parent := Confirmacion;
      Aceptar.Caption := Trim(Titulo);
      Aceptar.SetBounds(ScaleValue(451), ScaleValue(301), ScaleValue(100), ScaleValue(29));
      Aceptar.ModalResult := mrOk;
      Cancelar := TButton.Create(Confirmacion);
      Cancelar.Parent := Confirmacion;
      Cancelar.Caption := SCaptionTrufaCancelar;
      Cancelar.SetBounds(ScaleValue(563), ScaleValue(301), ScaleValue(101), ScaleValue(29));
      Cancelar.ModalResult := mrCancel;
      Cancelar.Cancel := True;
      Confirmacion.ActiveControl := EntradaMotivo;
      Confirmacion.OnCloseQuery := ValidarMotivoRetencion;
      if Confirmacion.ShowModal = mrOk then
      begin
        Motivo := Trim(EntradaMotivo.Text);
        FDatos.Retener(Origen, Motivo, Retener);
        Mostrar(ctTrazabilidad, Origen);
      end;
    finally
      Confirmacion.Free;
    end;
  finally
    Expediciones.Free;
  end;
end;

procedure TfrmTrufaRecogidas.Pulsar(Sender: TObject);
var
  Guardar: TSaveDialog;
  Filtro: string;
  Origen: TAportesTrufa;
  IdGrupo: Int64;
  EnvasesCreados: TArray<string>;
  Etiquetar: Boolean;
begin
  try
  case TComponent(Sender).Tag of
    1:
      begin
        ShowMto(FAnfitrion, 'AlbaranesCompra',
          Campo('SERIE') + ',' + Campo('NUMERO'));
      end;
    2:
      begin
        IdGrupo := 0;
        if FTipo = ctRecogidas then
          Origen := Seleccion(True)
        else
        begin
          IdGrupo := StrToInt64Def(Campo('ID_GRUPO'), 0);
          if IdGrupo = 0 then
            raise EValidacionRecogida.Create(SErrorTrufaSeleccionarLoteDia);
          Origen := FDatos.OrigenesAgrupacion(IdGrupo);
        end;
        TfrmTrufaClasificacion.Abrir(Self, FDatos, FControl, Origen);
        Mostrar(FTipo, FFiltro.Text);
        if IdGrupo > 0 then
          Q.Locate('ID_GRUPO', IdGrupo, []);
      end;
    3:
      begin
        IdGrupo := 0;
        Filtro := Lote;
        if FTipo = ctLotesDia then
        begin
          if Campo('ESTADO') <> 'CLASIFICADA' then
            raise EValidacionRecogida.Create(SErrorTrufaSeleccionarLoteClasificado);
          IdGrupo := Q.FieldByName('ID_GRUPO').AsLargeInt;
          Origen := FDatos.OrigenesAgrupacion(IdGrupo);
        end
        else
        begin
          Origen := Seleccion(False);
          if (Length(Origen) = 1) and (Origen[0].IdGrupo > 0) then
            Origen := FDatos.OrigenesAgrupacion(Origen[0].IdGrupo);
        end;
        EnvasesCreados := Reenvasar(Self, FDatos, FControl,
          FDatos.OrigenesEnvasado(Origen), Etiquetar);
        if Length(EnvasesCreados) > 0 then
        begin
          Mostrar(FTipo, FFiltro.Text);
          if IdGrupo > 0 then
            Q.Locate('ID_GRUPO', IdGrupo, [])
          else
            Q.Locate('LOTE', Filtro, []);
          if Etiquetar then
            try
              ImprimirEtiquetasEnvase(FDatos, EnvasesCreados);
            except
              on E: Exception do
                MessageDlg_fza(SAvisoTrufaEnvasesCreadosEtiquetas + sLineBreak + E.Message,
                  mtWarning, [mbOK], 0);
            end;
        end;
      end;
    4:
      if Assigned(Q.FindField('AGRUPACION')) and (Campo('AGRUPACION') <> '') then
        Mostrar(ctEnvases, Campo('AGRUPACION'))
      else
        Mostrar(ctEnvases, Lote);
    5,6:
      begin
        Filtro := '';
        if (FTipo in [ctRecogidas,ctEnvases,ctTrazabilidad]) and
           not Q.IsEmpty then
          Filtro := Lote;
        if (FTipo = ctLotesDia) and not Q.IsEmpty then
          Filtro := Campo('LOTE_CAMPO');
        if TComponent(Sender).Tag = 5 then
          Mostrar(ctTrazabilidad, Filtro)
        else
        begin
          if (FTipo in [ctMargenes, ctTrazabilidad]) and
             (Trim(FFiltro.Text) <> '') then
            Filtro := Trim(FFiltro.Text)
          else if not Q.IsEmpty and Assigned(Q.FindField('AGRUPACION')) and
             (Campo('AGRUPACION') <> '') then
            Filtro := Campo('AGRUPACION');
          Mostrar(ctMargenes, Filtro);
        end;
      end;
    7: Mostrar(ctAjustes, '');
    8: Etiqueta(False);
    9:
      begin
        Etiqueta(True);
        Mostrar(ctEnvases, FFiltro.Text);
      end;
    10:
      begin
        FControl.ExigirEdicion;
        if Campo('ESTADO') <> 'DISPONIBLE' then
          raise EValidacionRecogida.Create(
            SErrorTrufaBajaSoloDisponible);
        if MessageDlg(SPreguntaTrufaBajaEnvase, mtConfirmation,
            [mbYes,mbNo],0) = mrYes then
        begin
          FDatos.Baja(Campo('ID_ORIGEN'));
          Mostrar(ctEnvases, FFiltro.Text);
        end;
      end;
    11: Bloqueo;
    12: Imprimir;
    13:
      begin
        Guardar := TSaveDialog.Create(nil);
        try
          Guardar.DefaultExt := 'xlsx';
          Guardar.Filter := 'Excel|*.xlsx';
          Guardar.Options := Guardar.Options + [ofOverwritePrompt];
          if Guardar.Execute then
            ExportGridToXLSX(Guardar.FileName, FGrid, True, True, True);
        finally
          Guardar.Free;
        end;
      end;
    14:
      if (FTipo = ctEnvases) and (Campo('AGRUPACION') <> '') then
        Mostrar(ctVersiones, Campo('AGRUPACION'))
      else
        Mostrar(ctVersiones, LoteCampo);
    15,16:
      begin
        if TComponent(Sender).Tag = 15 then
          ShowMto(FAnfitrion, 'Empresas', FEmpresa)
        else
          ShowMto(FAnfitrion, 'Articulos', Campo('ARTICULO'));
      end;
    17:
      begin
        Filtro := Trim(FFiltro.Text);
        if (FTipo = ctRecogidas) and (Filtro <> '') and
           not FDatos.EsAlmacen(Filtro) then
        begin
          Mostrar(ctTrazabilidad, Filtro);
          if Q.IsEmpty then
            MessageDlg_fza(SAvisoTrufaSinAlmacenNiTraza, mtWarning, [mbOK], 0);
        end
        else
        begin
          Mostrar(FTipo, Filtro);
          if (FTipo = ctTrazabilidad) and (Filtro <> '') and Q.IsEmpty then
            MessageDlg_fza(SAvisoTrufaSinTraza,
              mtWarning, [mbOK], 0);
        end;
      end;
    18:
      begin
        FControl.ExigirEdicion;
        if not SameText(IdentidadSesion.GrupoRaiz, 'S') then
          raise EValidacionRecogida.Create(
            SErrorTrufaPatronSoloAdministrador);
        Filtro := FDatos.PatronAgrupacion;
        if InputQuery('Patrón del lote agrupado',
          SPreguntaTrufaTokensPatron, Filtro) then
        begin
          FDatos.GuardarPatronAgrupacion(Filtro);
          Mostrar(ctAjustes, '');
        end;
      end;
  end;
  except
    on E: Exception do
      if not AvisarValidacionRecogida(E) then
        raise;
  end;
end;

procedure TfrmTrufaRecogidas.DoClose(var AAction: TCloseAction);
begin
  inherited;
  AAction := caFree;
end;

destructor TfrmTrufaRecogidas.Destroy;
begin
  FreeAndNil(FDatos);
  inherited;
end;

class procedure TfrmTrufaRecogidas.Abrir(AOwner: TComponent;
  const AEmpresa, AUsuario, ATemporada, APatron, ALote: string;
  const APermisos: TPermisosTrufa);
var
  F: TfrmTrufaRecogidas;
  Conexion: TUniConnection;
begin
  F := TfrmTrufaRecogidas.Create(AOwner);
  try
    try
      Conexion := F.Conexiones.CrearConexion(F, uctMantenimiento);
    except
      on E: Exception do
      begin
        F.RegistroLog.RegistrarAviso('Conexión de recogidas: ' + E.Message);
        raise EValidacionRecogida.CreateFmt(
          SErrorTrufaConectarRecogidas, [E.Message]);
      end;
    end;
    if not EmpresaTrufa(Conexion, AEmpresa) then
      raise EValidacionRecogida.Create(SActivarRecogidaMateriasPrimas);
    F.FDatos := TDatosTrufa.Create(Conexion, AEmpresa, AUsuario);
    F.FControl.Permisos := APermisos;
    F.FEmpresa := AEmpresa;
    F.FAnfitrion := AOwner;
    if Assigned(AOwner) and not Supports(AOwner, IAnfitrionPantallas) then
      F.FAnfitrion := AOwner.Owner;
    F.FAjustes := Format(SAjustesRecogidaMateriasPrimas,
      [AEmpresa, ATemporada, APatron, TextoPermisoRecogida(APermisos.Modificar),
       TextoPermisoRecogida(APermisos.Costes)]);
    F.Preparar;
    F.OnActivate := F.RefrescarEnvasesAlActivar;
    if ALote = '' then
      F.Mostrar(ctRecogidas, '')
    else
      F.Mostrar(ctTrazabilidad, ALote);
    F.Show;
  except
    on E: EConexionPerdidaBBDD do
    begin
      F.Free;
      raise EValidacionRecogida.CreateFmt(
        SErrorTrufaConexionRecogidasPerdida, [E.Message]);
    end;
    else
    begin
      F.Free;
      raise;
    end;
  end;
end;

end.
