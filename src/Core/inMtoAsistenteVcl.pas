unit inMtoAsistenteVcl;

interface

uses
  System.JSON, Vcl.Forms, Vcl.Menus, UniDataPaginasExtension,
  inLibAnalisisArticuloIA, inLibConexionesIntf;

type
  TPermiteMenuIa = function(AItem: TMenuItem;
    AConsultarVigencia: Boolean): Boolean of object;

function OperarAvisoIA(AForm: TForm; const AOrden: string;
  AArgs: TJSONObject): string;
function OperarMenuIa(ARaiz: TMenuItem; APermite: TPermiteMenuIa;
  const AOrden: string; AArgs: TJSONObject): string;
function OperarVentanaIa(AForm: TForm; const AOrden: string;
  AArgs: TJSONObject): string;
function OperarConsultoriaIa(AOwner: TForm; ARepo: TRepositorioPaginas;
  const AOrden: string; AArgs: TJSONObject): string;

function ProponerCatalogoIA(AOwner: TForm;
  const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroCatalogoIA; out ALote: TCatalogoIA): string;
function RevisarLoteIA(AOwner: TForm;
  const AConexiones: IServicioConexiones; const ALote: TCatalogoIA): Boolean;
function ActivarLoteIA(ARepo: TRepositorioPaginas;
  const ALote: TCatalogoIA): string;

implementation

uses
  Winapi.Windows, Winapi.Messages, Vcl.Dialogs, inLibPuestoIA,
  System.SysUtils, System.Classes, System.StrUtils, System.Variants,
  cxGrid, cxGridTableView, cxGridCustomTableView, inMtoGen,
  System.UITypes, System.RegularExpressions, Vcl.Controls, Vcl.StdCtrls,
  Vcl.Buttons, cxTextEdit, cxButtons, cxDBEdit, frxClass, frxDesgn,
  inMtoModalAsistentePromocion, inMtoProyectoConsultoria, inMtoPreviewExcel,
  Vcl.ExtCtrls, cxDataStorage, cxCustomData, cxLabel, cxMemo,
  UniDataArticulos, inMtoArticulos, inLibMensajesVcl;

type
  TfrmCatalogoIA = class(TForm)
  private
    FEstado, FAviso: TcxLabel;
    FVista: TcxGridTableView;
    FResumen: TcxMemo;
    FCompartir: TcxButton;
    FConsulta: TThread;
    FEspera: TTimer;
    FResultado, FAnterior: TCatalogoIA;
    FActivar: Boolean;
    FConexiones: IServicioConexiones;
    FFiltro: TFiltroCatalogoIA;
    procedure Preparar(const AConexiones: IServicioConexiones;
      const AFiltro: TFiltroCatalogoIA);
    procedure Consultar;
    procedure Completar(Sender: TObject);
    procedure MostrarFilas;
  public
    destructor Destroy; override;
  end;

procedure TfrmCatalogoIA.Preparar(
  const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroCatalogoIA);
var
  Rejilla: TcxGrid;
  Superior, Inferior: TPanel;
  Cerrar: TcxButton;
  Ambito: string;

  procedure Columna(const ARotulo: string; AAncho: Integer;
    ANumerica: Boolean = False);
  var
    C: TcxGridColumn;
  begin
    C := FVista.CreateColumn;
    C.Caption := ARotulo;
    C.Width := ScaleValue(AAncho);
    if ANumerica then
      C.DataBinding.ValueTypeClass := TcxFloatValueType
    else
      C.DataBinding.ValueTypeClass := TcxStringValueType;
  end;

begin
  FConexiones := AConexiones;
  FFiltro := AFiltro;
  Ambito := 'Empresa ' + AFiltro.Empresa;
  if AFiltro.Almacen <> '' then
    Ambito := Ambito + ' · Almacén ' + AFiltro.Almacen;
  if AFiltro.Caja <> '' then
    Ambito := Ambito + ' · Caja ' + AFiltro.Caja;
  Caption := 'Propuestas de promoción · ' + Ambito;
  Position := poScreenCenter;
  Font.Name := 'Segoe UI';
  Font.Size := 10;
  ClientWidth := ScaleValue(1160);
  ClientHeight := ScaleValue(720);
  Constraints.MinWidth := ScaleValue(720);
  Constraints.MinHeight := ScaleValue(520);
  Superior := TPanel.Create(Self);
  Superior.Parent := Self;
  Superior.Align := alTop;
  Superior.Height := ScaleValue(86);
  Superior.BevelOuter := bvNone;
  FEstado := TcxLabel.Create(Self);
  FEstado.Parent := Superior;
  FEstado.AutoSize := False;
  FEstado.Properties.WordWrap := True;
  FEstado.SetBounds(ScaleValue(14), ScaleValue(8),
    Superior.Width - ScaleValue(28), ScaleValue(74));
  FEstado.Anchors := [akLeft, akTop, akRight];
  FEstado.Caption := 'Analizando el catálogo…' + sLineBreak +
    AFiltro.Criterio + sLineBreak + AFiltro.Periodos;
  Inferior := TPanel.Create(Self);
  Inferior.Parent := Self;
  Inferior.Align := alBottom;
  Inferior.Height := ScaleValue(220);
  Inferior.BevelOuter := bvNone;
  FAviso := TcxLabel.Create(Self);
  FAviso.Parent := Inferior;
  FAviso.AutoSize := False;
  FAviso.Properties.WordWrap := True;
  FAviso.SetBounds(ScaleValue(12), ScaleValue(4),
    Inferior.Width - ScaleValue(24), ScaleValue(45));
  FAviso.Anchors := [akLeft, akTop, akRight];
  FAviso.Caption := 'Solo se compartirá el resumen de abajo. En lenguaje ' +
    'natural se envía al proveedor conectado. El filtro de la tabla ' +
    'solo cambia la vista. No se crea ninguna promoción.';
  FResumen := TcxMemo.Create(Self);
  FResumen.Parent := Inferior;
  FResumen.Properties.ReadOnly := True;
  FResumen.Properties.ScrollBars := ssVertical;
  FResumen.SetBounds(ScaleValue(14), ScaleValue(50),
    Inferior.Width - ScaleValue(28), ScaleValue(118));
  FResumen.Anchors := [akLeft, akTop, akRight];
  Cerrar := TcxButton.Create(Self);
  Cerrar.Parent := Inferior;
  Cerrar.SetBounds(Inferior.Width - ScaleValue(370), ScaleValue(178),
    ScaleValue(160), ScaleValue(32));
  Cerrar.Anchors := [akTop, akRight];
  Cerrar.Cancel := True;
  Cerrar.Caption := 'Cerrar sin compartir';
  Cerrar.ModalResult := mrCancel;
  FCompartir := TcxButton.Create(Self);
  FCompartir.Parent := Inferior;
  FCompartir.SetBounds(Inferior.Width - ScaleValue(200), ScaleValue(178),
    ScaleValue(186), ScaleValue(32));
  FCompartir.Anchors := [akTop, akRight];
  FCompartir.Caption := 'Enviar resumen al chat';
  FCompartir.Enabled := False;
  FCompartir.ModalResult := mrOk;
  if FActivar then
  begin
    Caption := 'Confirmar publicación en el TPV · ' + Ambito;
    Cerrar.Caption := 'Cancelar';
    FCompartir.Caption := 'Crear y activar todas';
    FAviso.Caption := 'Se aplicarán a todas las referencias de esta ' +
      'lista, incluso si filtras la vista. Comprueba el margen y otras ' +
      'ofertas vigentes. No se modificarán las tarifas.';
  end;
  Rejilla := TcxGrid.Create(Self);
  Rejilla.Parent := Self;
  Rejilla.Align := alClient;
  FVista := Rejilla.CreateView(TcxGridTableView) as TcxGridTableView;
  Rejilla.Levels.Add.GridView := FVista;
  FVista.OptionsData.Editing := False;
  FVista.OptionsData.Inserting := False;
  FVista.OptionsData.Deleting := False;
  FVista.OptionsView.GroupByBox := True;
  FVista.OptionsView.CellAutoHeight := True;
  Columna('Artículo', 110);
  Columna('Descripción', 210);
  Columna('Unidad', 68);
  Columna('Stock', 75, True);
  Columna('Vendidas', 80, True);
  Columna('Anteriores', 88, True);
  Columna('Devueltas', 84, True);
  Columna('Propuesta para 7 días', 385);
  FEspera := TTimer.Create(Self);
  FEspera.Enabled := False;
  FEspera.Interval := 150;
  FEspera.OnTimer := Completar;
  FConsulta := TThread.CreateAnonymousThread(
    procedure
    begin
      Consultar;
    end);
  FConsulta.FreeOnTerminate := False;
  FConsulta.Start;
  FEspera.Enabled := True;
end;

procedure TfrmCatalogoIA.Consultar;
begin
  FResultado := ConsultarCatalogoIA(FConexiones, FFiltro);
end;

procedure TfrmCatalogoIA.MostrarFilas;
var
  I: Integer;
  Fila: TCandidatoIA;
begin
  FVista.BeginUpdate;
  try
    FVista.DataController.RecordCount := Length(FResultado.Filas);
    for I := 0 to High(FResultado.Filas) do
    begin
      Fila := FResultado.Filas[I];
      FVista.DataController.Values[I, 0] := Fila.Codigo;
      FVista.DataController.Values[I, 1] := Fila.Nombre;
      FVista.DataController.Values[I, 2] := Fila.Unidad;
      FVista.DataController.Values[I, 3] := Fila.Stock;
      FVista.DataController.Values[I, 4] := Fila.Vendido;
      FVista.DataController.Values[I, 5] := Fila.Anterior;
      FVista.DataController.Values[I, 6] := Fila.Devuelto;
      FVista.DataController.Values[I, 7] :=
        OfertaCatalogoIA(Fila.Grupo(FFiltro));
    end;
  finally
    FVista.EndUpdate;
  end;
  FEstado.Caption := Format('%d artículos coinciden · %s',
    [Length(FResultado.Filas), FFiltro.Criterio]) + sLineBreak +
    FFiltro.Periodos + sLineBreak +
    'Arrastra la columna Propuesta al área de agrupación para ver ' +
    'las campañas. Revisa las variantes y el margen antes de descontar.';
  if FActivar then
  begin
    FEstado.Caption := 'Revisa las promociones antes de activarlas. ' +
      'Solo se incluyen descuentos de segunda unidad.' + sLineBreak +
      'Empresa ' + FFiltro.Empresa + ' · Almacenes aprobados en el ' +
      'análisis. No se incluyen las acciones de exposición y venta cruzada.';
    FResumen.Text := FResultado.ResumenLote;
    if FFiltro.Almacen <> '' then
      FResumen.Lines.Add('Solo almacén ' + FFiltro.Almacen)
    else
      FResumen.Lines.Add('Todos los almacenes de la empresa ' +
        FFiltro.Empresa);
  end
  else
    FResumen.Text := FResultado.Resumen;
  FCompartir.Enabled := True;
end;

procedure TfrmCatalogoIA.Completar(Sender: TObject);
var
  Revisado: TCatalogoIA;
begin
  if WaitForSingleObject(FConsulta.Handle, 0) = WAIT_OBJECT_0 then
  begin
    FEspera.Enabled := False;
    if Assigned(FConsulta.FatalException) then
      FEstado.Caption := 'No se pudo consultar el catálogo. Comprueba ' +
        'la conexión y los permisos. No se han enviado datos.'
    else if FActivar then
    begin
      Revisado := FResultado.Activables;
      FResultado := Revisado;
      if FAnterior.MismoLote(FResultado) and (Date = FFiltro.Hoy) then
        MostrarFilas
      else
        FEstado.Caption := 'Han cambiado las referencias, las cifras o ' +
          'el día del análisis. Vuelve a solicitar las propuestas.';
    end
    else
      MostrarFilas;
  end;
end;

destructor TfrmCatalogoIA.Destroy;
begin
  if Assigned(FEspera) then
    FEspera.Enabled := False;
  FConsulta.Free;
  inherited;
end;

function RevisarEnChat(const ALista: TCatalogoIA;
  AActivar: Boolean): Boolean;
var
  Texto: TStringBuilder;
  Fila: TCandidatoIA;
  Datos, Almacen: string;
begin
  Almacen := ALista.Filtro.Almacen;
  if Almacen = '' then
    Almacen := 'todos los autorizados';
  Texto := TStringBuilder.Create;
  try
    if AActivar then
    begin
      Texto.AppendLine('¿Crear y activar todas estas promociones en TPV?');
      Texto.AppendLine(ALista.ResumenLote);
    end
    else
    begin
      Texto.AppendLine('¿Compartir el resumen con el chat? Si usas IA, ' +
        'también lo recibirá el proveedor.');
      Texto.AppendLine(ALista.Resumen);
    end;
    Texto.AppendLine('Empresa ' + ALista.Filtro.Empresa +
      ' · Almacenes ' + Almacen);
    Texto.AppendLine('Detalle local · código, nombre, stock, ventas ' +
      'y descuento en la segunda unidad');
    for Fila in ALista.Filas do
    begin
      Datos := Format('%s · %s · %g · %g · %d %%',
        [Fila.Codigo, Fila.Nombre, Fila.Stock, Fila.Vendido,
        Fila.Descuento(ALista.Filtro)]);
      Texto.AppendLine(Datos);
    end;
    Result := ConsultarEnChatIA(Texto.ToString);
  finally
    Texto.Free;
  end;
end;

function ProponerCatalogoIA(AOwner: TForm;
  const AConexiones: IServicioConexiones;
  const AFiltro: TFiltroCatalogoIA; out ALote: TCatalogoIA): string;
var
  Catalogo: TCatalogoIA;
  Ventana: TfrmCatalogoIA;
begin
  ALote := Default(TCatalogoIA);
  Result := 'Consulta cerrada sin compartir datos. No hagas cambios.';
  if EsPuestoIA then
  begin
    Catalogo := ConsultarCatalogoIA(AConexiones, AFiltro);
    if RevisarEnChat(Catalogo, False) then
    begin
      Result := Catalogo.Resumen;
      ALote := Catalogo.Activables;
    end;
  end
  else
  begin
    Ventana := TfrmCatalogoIA.CreateNew(AOwner);
    try
      Ventana.Preparar(AConexiones, AFiltro);
      if (Ventana.ShowModal = mrOk) and Ventana.FCompartir.Enabled then
      begin
        Result := Ventana.FResultado.Resumen;
        ALote := Ventana.FResultado.Activables;
      end;
    finally
      Ventana.Free;
    end;
  end;
end;

function RevisarLoteIA(AOwner: TForm;
  const AConexiones: IServicioConexiones; const ALote: TCatalogoIA): Boolean;
var
  Ventana: TfrmCatalogoIA;
  Revisado: TCatalogoIA;
begin
  if EsPuestoIA then
  begin
    Revisado := ConsultarCatalogoIA(AConexiones, ALote.Filtro).Activables;
    Result := ALote.MismoLote(Revisado) and RevisarEnChat(ALote, True);
    if Result then
    begin
      Revisado := ConsultarCatalogoIA(AConexiones, ALote.Filtro).Activables;
      Result := ALote.MismoLote(Revisado);
    end;
  end
  else
  begin
    Ventana := TfrmCatalogoIA.CreateNew(AOwner);
    try
      Ventana.FActivar := True;
      Ventana.FAnterior := ALote;
      Ventana.Preparar(AConexiones, ALote.Filtro);
      Result := (Ventana.ShowModal = mrOk) and Ventana.FCompartir.Enabled
        and ALote.MismoLote(Ventana.FResultado);
    finally
      Ventana.Free;
    end;
  end;
end;

function ActivarLoteIA(ARepo: TRepositorioPaginas;
  const ALote: TCatalogoIA): string;
begin
  Result := PublicarLoteAsistente(ARepo, PlantillaPromocionAsistente, ALote);
end;

function Dato(AArgs: TJSONObject; const AClave: string): string;
var
  V: TJSONValue;
begin
  V := AArgs.GetValue(AClave);
  Result := '';
  if V is TJSONString then
    Result := Trim(V.Value);
end;

function Confirmar(const ASolicitud: string): Boolean;
begin
  if EsPuestoIA then
    Result := ConsultarEnChatIA(ASolicitud)
  else
    Result := MessageDlg_fza('Asistente de ViraCash' + sLineBreak +
      ASolicitud, mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes;
end;

procedure Agregar(var ASalida: string; const ALinea, AFiltro: string);
begin
  if (Length(ASalida) < 2000) and
    ((AFiltro = '') or ContainsText(ALinea, AFiltro)) then
    ASalida := ASalida + Copy(ALinea, 1, 320) + sLineBreak;
end;

function OperarMenuIa(ARaiz: TMenuItem; APermite: TPermiteMenuIa;
  const AOrden: string; AArgs: TJSONObject): string;
var
  Lista, Id, Filtro, Ruta: string;
  Elegido: TMenuItem;

  procedure Recorrer(APadre: TMenuItem; const APrefijo: string);
  var
    I: Integer;
    Item: TMenuItem;
    Texto: string;
  begin
    for I := 0 to APadre.Count - 1 do
    begin
      Item := APadre.Items[I];
      if Item.Enabled and Item.Visible and (Item.Caption <> '-') then
      begin
        Texto := APrefijo + StripHotkey(Item.Caption);
        if Item.Count > 0 then
          Recorrer(Item, Texto + ' / ')
        else if (Item.Name <> '') and Assigned(Item.OnClick) and
          APermite(Item, False) then
        begin
          Agregar(Lista, Item.Name + ' · ' + Texto, Filtro);
          if SameText(Item.Name, Id) then
          begin
            Elegido := Item;
            Ruta := Texto;
          end;
        end;
      end;
    end;
  end;

begin
  Lista := '';
  Elegido := nil;
  Id := Dato(AArgs, 'id');
  Filtro := Dato(AArgs, 'filtro');
  Recorrer(ARaiz, '');
  Result := 'Opción no disponible. Usa buscar_menu con un filtro.';
  if AOrden = 'buscar_menu' then
  begin
    if Lista <> '' then
      Result := Lista;
  end
  else if Assigned(Elegido) and APermite(Elegido, True) then
  begin
    Result := 'Acción cancelada.';
    if Confirmar('¿Ejecutar la opción «' + Ruta + '»?') and
      Elegido.Enabled and Elegido.Visible and APermite(Elegido, True) then
    begin
      // Despacho normal diferido. El menú puede cerrar la sesión.
      if PostMessage(Application.MainForm.Handle, WM_COMMAND,
        Elegido.Command, 0) then
        Result := 'Opción solicitada. Comprueba la ventana resultante.';
    end;
  end;
end;

function Informe(AVista: TfrxDesignerForm; const AOrden: string;
  AArgs: TJSONObject): string;
var
  Objeto: TObject;
  Memo: TfrxMemoView;
  Texto, Lista, Id: string;
begin
  Id := Dato(AArgs, 'id');
  Texto := Dato(AArgs, 'texto');
  Lista := '';
  Result := 'No hay rótulos fijos editables para esa búsqueda.';
  for Objeto in AVista.Report.AllObjects do
    if Objeto is TfrxMemoView then
    begin
      Memo := TfrxMemoView(Objeto);
      if (Memo.DataField = '') and (Memo.Restrictions *
        [rfDontEdit, rfDontModify, rfDontEditInPreview] = []) and
        not TRegEx.IsMatch(Memo.Text, '[\[\]<>]') then
      begin
        Agregar(Lista, Memo.Name + ' · ' + Trim(Memo.Text),
          Dato(AArgs, 'filtro'));
        if (AOrden = 'editar_informe') and SameText(Id, Memo.Name)
          and (Texto <> '') and not TRegEx.IsMatch(Texto, '[\[\]<>]') then
        begin
          Result := 'Cambio de informe cancelado.';
          if Confirmar(Format('¿Cambiar %s de «%s» a «%s»?',
            [Memo.Name, Trim(Memo.Text), Texto])) then
          begin
            Memo.Text := Texto;
            AVista.Modified := True;
            AVista.ReloadObjects;
            Result := 'Rótulo cambiado en el diseñador. Revisa y guarda.';
          end;
          Break;
        end;
      end;
    end;
  if (AOrden = 'ver_informe') and (Lista <> '') then
    Result := Lista;
end;

procedure GuardarRotulos(ARepo: TRepositorioPaginas; P: TPaginaExtension;
  const AZona, ATexto: string);
begin
  if AZona = 'lista' then
    P.RotulosLista := ATexto
  else
    P.RotulosFicha := ATexto;
  ARepo.GuardarBorrador(P);
end;

function OperarConsultoriaIa(AOwner: TForm; ARepo: TRepositorioPaginas;
  const AOrden: string; AArgs: TJSONObject): string;
var
  P: TPaginaExtension;
  Campos, Rotulos: TStringList;
  Zona, Campo, Texto, Nombre, Lista: string;
  Lleva, Paga: Integer;
  Dto: Double;
begin
  Result := 'Necesitas permiso de diseño de consultoría.';
  if ARepo.PuedeDisenar then
  begin
    if EsPuestoIA and (AOrden = 'nueva_promocion') then
      Result := 'El asistente de alta manual necesita la pantalla ' +
        'visible. Para un lote usa analizar_catalogo.'
    else if AOrden = 'nueva_promocion' then
    begin
      Nombre := Dato(AArgs, 'nombre');
      Result := 'Revisa nombre, unidades y descuento de la promoción.';
      if (Nombre <> '') and (Length(Nombre) <= LongitudNombreConsultoria)
        and TryStrToInt(Dato(AArgs, 'lleva'), Lleva) and
        TryStrToInt(Dato(AArgs, 'paga'), Paga) and
        (Lleva >= 1) and (Lleva <= 999) and (Paga >= 0) and
        (Paga < Lleva) and TryStrToFloat(Dato(AArgs, 'porcentaje')
        .Replace(',', '.'), Dto, TFormatSettings.Invariant) and
        (Dto > 0) and (Dto <= 100) then
      begin
        if CrearPromocionConAsistente(AOwner, ARepo,
          PlantillaPromocionAsistente, Nombre, Lleva, Paga, Dto) then
          Result := 'Promoción guardada. Comprueba su publicación en ' +
            'Consultoría.'
        else
          Result := 'Creación de promoción cancelada.';
      end;
    end
    else
    begin
      Campos := TStringList.Create;
      Rotulos := TStringList.Create;
      try
        Zona := LowerCase(Dato(AArgs, 'zona'));
        Campo := Dato(AArgs, 'campo');
        Texto := Dato(AArgs, 'texto');
        Lista := '';
        Result := 'No hay coincidencias. Revisa el elemento y el campo.';
        for P in ARepo.Borradores do
          if not P.SoloOrigen and not P.EsPromocionTpv then
          begin
            Agregar(Lista, P.Id + ' · ' + P.Grupo + ' / ' + P.Nombre +
              ' · ' + P.Clase + ' · ' + P.Campos, Dato(AArgs, 'filtro'));
            Campos.CommaText := P.Campos;
            if (AOrden = 'rotulo_consultoria') and
              SameText(P.Id, Dato(AArgs, 'id')) and
              (Campos.IndexOf(Campo) >= 0) and (Texto <> '') and
              ((Zona = 'ficha') or (Zona = 'lista')) then
            begin
              if Zona = 'lista' then
                Rotulos.Text := P.RotulosLista
              else
                Rotulos.Text := P.RotulosFicha;
              Result := 'Cambio de rótulo cancelado.';
              if Confirmar(Format('¿Cambiar el rótulo de %s (%s, %s, %s) ' +
                'a «%s» en el borrador?', [Campo, P.Grupo, P.Nombre, Zona,
                Texto])) and ARepo.PuedeDisenar then
              begin
                Rotulos.Values[Campo] := Texto;
                GuardarRotulos(ARepo, P, Zona, Rotulos.Text);
                Result := 'Borrador actualizado sin publicar. Reabre el ' +
                  'proyecto para revisarlo.';
              end;
              Break;
            end;
          end;
        if (AOrden = 'ver_consultoria') and (Lista <> '') then
          Result := Lista;
      finally
        Rotulos.Free;
        Campos.Free;
      end;
    end;
  end;
end;

// El modelo solo recibe los botones. El aviso completo se revisa
// localmente y cada pulsación requiere una decisión de la persona.
function OperarAvisoIA(AForm: TForm; const AOrden: string;
  AArgs: TJSONObject): string;
var
  I: Integer;
  Boton, Elegido: TButton;
  Texto, Lista, Id: string;
begin
  Result := 'Hay un diálogo pendiente en la segunda instancia. ' +
    'No se puede manejar automáticamente. No repitas la operación.';
  if EsPuestoIA and Assigned(AForm) and AForm.Showing and
    (AForm.ClassName = 'TMessageForm') then
  begin
    Elegido := nil;
    Texto := '';
    Lista := '';
    for I := 0 to AForm.ComponentCount - 1 do
      if AForm.Components[I] is TLabel then
        Texto := Texto + TLabel(AForm.Components[I]).Caption + sLineBreak
      else if AForm.Components[I] is TButton then
      begin
        Boton := TButton(AForm.Components[I]);
        if Boton.Showing and Boton.Enabled and (Boton.ModalResult in
          [mrYes, mrNo, mrOk, mrCancel, mrAbort, mrRetry]) then
        begin
          Id := Format('Aviso/%d/%d', [AForm.Handle, I]);
          Agregar(Lista, Id + ' · ' + StripHotkey(Boton.Caption), '');
          if Id = Dato(AArgs, 'id') then
            Elegido := Boton;
        end;
      end;
    if (Lista <> '') and (AOrden = 'ver_pantalla') then
      Result := 'Aviso pendiente. Pregunta qué botón quiere revisar. ' +
        'El texto se mostrará en el chat antes de pulsarlo.' +
        sLineBreak + Lista
    else if (AOrden = 'pulsar_control') and Assigned(Elegido) and
      (Texto <> '') then
    begin
      Result := 'Aviso pendiente. No se pulsó ningún botón.';
      if Confirmar('¿Pulsar «' + StripHotkey(Elegido.Caption) + '» ' +
        'en el siguiente aviso?' + sLineBreak + sLineBreak + Texto) and
        (Screen.ActiveForm = AForm) and Elegido.Enabled and
        PostMessage(Elegido.Handle, BM_CLICK, 0, 0) then
        Result := 'Pulsación solicitada. Comprueba el resultado.';
    end;
  end;
end;

function Habilitado(C: TControl): Boolean;
begin
  Result := True;
  while Assigned(C) and Result do
  begin
    Result := C.Enabled and C.Visible;
    C := C.Parent;
  end;
end;

function ResumenRejilla(AForm: TForm; const AOrden: string;
  AArgs: TJSONObject): string;
var
  I, J, K, N: Integer;
  Minimo, Maximo, Suma, Actual: Double;
  Rejilla: TcxGrid;
  Vista: TcxGridTableView;
  Columna: TcxGridColumn;
  Fila: TcxCustomGridRecord;
  Valor: Variant;
  Lista, Id: string;
begin
  Result := 'Sin columnas disponibles. Comprueba el permiso de Excel.';
  Lista := '';
  if (AForm is TfrmMtoGen) and TfrmMtoGen(AForm).PuedeExportar then
    for I := 0 to AForm.ComponentCount - 1 do
      if AForm.Components[I] is TcxGrid then
      begin
        Rejilla := TcxGrid(AForm.Components[I]);
        if Rejilla.Showing and (Rejilla.Name <> '') and
          (Rejilla.FocusedView is TcxGridTableView) then
        begin
          Vista := TcxGridTableView(Rejilla.FocusedView);
          for J := 0 to Vista.VisibleColumnCount - 1 do
          begin
            Columna := Vista.VisibleColumns[J];
            Id := AForm.ClassName + '/' + Rejilla.Name + '/' +
              IntToStr(Columna.Index);
            Agregar(Lista, Id + ' · ' + Columna.Caption,
              Dato(AArgs, 'filtro'));
            if (AOrden = 'resumir_columna') and
              SameText(Id, Dato(AArgs, 'id')) then
            begin
              N := 0;
              Minimo := 0;
              Maximo := 0;
              Suma := 0;
              for K := 0 to Vista.Controller.SelectedRecordCount - 1 do
              begin
                Fila := Vista.Controller.SelectedRecords[K];
                if Fila.IsData then
                begin
                  Valor := Fila.Values[Columna.Index];
                  if VarIsNumeric(Valor) then
                  begin
                    Actual := Valor;
                    if (N = 0) or (Actual < Minimo) then
                      Minimo := Actual;
                    if (N = 0) or (Actual > Maximo) then
                      Maximo := Actual;
                    Suma := Suma + Actual;
                    Inc(N);
                  end;
                end;
              end;
              Result := 'Selecciona líneas con valores numéricos.';
              if N > 0 then
              begin
                Result := Format('%s · %d valores numéricos seleccionados. ' +
                  'Suma %.2f, media %.2f, mínimo %.2f, máximo %.2f.',
                  [Columna.Caption, N, Suma, Suma / N, Minimo, Maximo]);
                if not Confirmar(Result + sLineBreak +
                  '¿Compartir este resumen con el asistente?') then
                  Result := 'Consulta cancelada por el usuario.';
              end;
            end;
          end;
        end;
      end;
  if (AOrden = 'columnas_visibles') and (Lista <> '') then
    Result := Lista;
end;

function AnalizarArticulo(AForm: TForm): string;
var
  Ficha: TfrmMtoArticulos;
  Datos: TAnalisisArticuloIA;
  ConVentas: Boolean;
begin
  Result := 'En Artículos selecciona la variante en SKU, abre Tarifas ' +
    'y selecciona una tarifa. Finaliza cualquier edición pendiente.';
  if (AForm is TfrmMtoArticulos) and (Application.ModalLevel = 0) then
  begin
    Ficha := TfrmMtoArticulos(AForm);
    if not Ficha.PuedeExportar then
      Result := 'Necesitas permiso de exportación en Artículos.'
    else if Assigned(Ficha.dmmArticulos) and Ficha.tsSKUs.TabVisible and
      Ficha.tvSkusSTOCK_TOTAL.Visible and Ficha.tsTarifas.TabVisible and
      (Ficha.pcDetail.ActivePage = Ficha.tsTarifas) and
      Ficha.dbcTarifasPRECIOFINAL.Visible then
    begin
      ConVentas := Ficha.tsLineasFactura.TabVisible and
        Ficha.cxgrdbclmnLinFacCANTIDAD_FACTURA_LINEA.Visible;
      if Ficha.dmmArticulos.AnalisisArticuloIA(ConVentas, Datos) then
      begin
        Result := Datos.Resumen;
        if Confirmar(Result + sLineBreak + sLineBreak +
          '¿Compartir este resumen con el chat? Con IA conectada ' +
          'la consulta en lenguaje natural se enviará al proveedor.') then
          Result := Result + sLineBreak + Datos.Sugerencia
        else
          Result := 'Consulta cancelada. No hay datos autorizados.';
      end;
    end;
  end;
end;

function OperarVentanaIa(AForm: TForm; const AOrden: string;
  AArgs: TJSONObject): string;
var
  I: Integer;
  C: TControl;
  Descripcion, Lista, Id, Texto: string;
  Boton, Editor: Boolean;
  Campo: TcxCustomTextEdit;
begin
  Result := 'Abre la ventana correspondiente en ViraCash.';
  if AOrden = 'analizar_articulo' then
    Result := AnalizarArticulo(AForm)
  else if (AOrden = 'editar_excel') and (AForm is TfrmMtoPreviewExcel) then
    Result := TfrmMtoPreviewExcel(AForm).EscribirDesdeAsistente(
      Dato(AArgs, 'celda'), Dato(AArgs, 'tipo'), Dato(AArgs, 'valor'))
  else if ((AOrden = 'ver_informe') or (AOrden = 'editar_informe'))
    and (AForm is TfrxDesignerForm) then
    Result := Informe(TfrxDesignerForm(AForm), AOrden, AArgs)
  else if ((AOrden = 'columnas_visibles') or
    (AOrden = 'resumir_columna')) and (Application.ModalLevel = 0) then
    Result := ResumenRejilla(AForm, AOrden, AArgs)
  else if Assigned(AForm) and (Application.ModalLevel = 0) and
    ((AOrden = 'ver_pantalla') or (AOrden = 'pulsar_control') or
    (AOrden = 'escribir_campo')) then
  begin
    Lista := AForm.ClassName + sLineBreak;
    Result := 'Control no disponible. Consulta de nuevo la pantalla.';
    for I := 0 to AForm.ComponentCount - 1 do
      if AForm.Components[I] is TControl then
      begin
        C := TControl(AForm.Components[I]);
        Id := AForm.ClassName + '/' + C.Name;
        if (C.Name <> '') and Habilitado(C) and
          Assigned(C.Parent) and C.Parent.Showing and
          not TRegEx.IsMatch(Id, '(?i)clave|password|token|secreto|' +
            'contrasena|contraseña|credencial|logon|permisos') then
        begin
          Boton := (C is TButton) or (C is TSpeedButton) or
            (C is TcxButton);
          Editor := (C is TcxTextEdit) or (C is TcxDBTextEdit);
          if Editor then
            Editor := TcxTextEditProperties(TcxCustomTextEdit(C)
              .ActiveProperties).EchoMode = eemNormal;
          if Boton or Editor then
          begin
            Descripcion := Id + ' · ' + C.ClassName;
            if C is TSpeedButton then
              Descripcion := Descripcion + ' · ' + TSpeedButton(C).Caption
            else if C is TcxButton then
              Descripcion := Descripcion + ' · ' + TcxButton(C).Caption
            else if C is TButton then
              Descripcion := Descripcion + ' · ' + TButton(C).Caption;
            Agregar(Lista, Descripcion, Dato(AArgs, 'filtro'));
            if SameText(Id, Dato(AArgs, 'id')) then
            begin
              Result := 'Acción cancelada o control de solo lectura.';
              if Boton and (AOrden = 'pulsar_control') and
                Confirmar('¿Pulsar «' + Descripcion + '» en ' +
                  AForm.Caption + '?') and
                Habilitado(C) then
              begin
                if EsPuestoIA and (C is TWinControl) then
                begin
                  if PostMessage(TWinControl(C).Handle, BM_CLICK, 0, 0) then
                    Result := 'Pulsación solicitada en la segunda ' +
                      'instancia. Verifica el resultado con ver_pantalla.';
                end
                else
                begin
                  if C is TSpeedButton then
                    TSpeedButton(C).Click
                  else if C is TcxButton then
                    TcxButton(C).Click
                  else
                    TButton(C).Click;
                  Result := 'Botón pulsado. Revisa el resultado.';
                end;
              end
              else if Editor and (AOrden = 'escribir_campo') then
              begin
                Texto := Dato(AArgs, 'texto');
                Campo := TcxCustomTextEdit(C);
                if Campo.CanFocus and not Campo.ActiveProperties.ReadOnly and
                  (Texto <> '') and Confirmar(Format(
                    '¿Sustituir el contenido de %s en «%s» por «%s»?',
                    [Id, AForm.Caption, Texto])) then
                begin
                  Campo.SetFocus;
                  Campo.SelectAll;
                  Campo.SelText := Texto;
                  Result := 'Texto introducido. Revisa el campo antes ' +
                    'de guardar.';
                end;
              end;
              Break;
            end;
          end;
        end;
      end;
    if AOrden = 'ver_pantalla' then
      Result := Lista;
  end;
end;

end.
