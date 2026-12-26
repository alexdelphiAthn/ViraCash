{******************************************************************************}
{  Módulo: inMtoModalDireccionesCliente. Tipo: Formulario. Fecha: 24/12/2026   }
{  Autor: Alejandro Laorden Hidalgo                                            }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción: Direcciones de envío en la ficha del cliente y elección de una }
{    de ellas en el pedido (FZ-ISSUE-2329).                                    }
{******************************************************************************}
unit inMtoModalDireccionesCliente;

interface

uses
  System.Classes, System.SysUtils, Vcl.Controls, Vcl.Forms, Data.DB, cxPC,
  inMtoFrmBase, inMtoModalAceptCancel, inLibDireccionesCliente;

type
  TfrmModalDireccionesCliente = class(TfrmModalAceptCancel)
  private
    FLista: TWinControl;
    procedure MostrarLista(Sender: TObject);
    procedure CerrarSinLiberar(Sender: TObject; var Action: TCloseAction);
    procedure AceptarElegida(Sender: TObject);
  public
    // Ofrece también el domicilio fiscal del cliente.
    class function Elegir(AOwner: TComponent; const ACliente: string;
      out ADireccion: TDireccionCliente): Boolean;
  end;

// APuedeEditar se consulta al mostrar cada cliente.
function CrearPestanaDirecciones(AFormulario: TfrmBase;
  APaginas: TcxPageControl; AOrigen: TDataSource;
  const ACampoCliente: string; const APuedeEditar: TFunc<Boolean>):
  TcxTabSheet;

implementation

uses
  Winapi.Windows, System.UITypes, System.Variants, Vcl.ExtCtrls, Vcl.Dialogs, Uni,
  cxButtons, cxCheckBox, cxGrid, cxGridLevel, cxGridCustomTableView,
  cxGridTableView, cxGridDBTableView,
  inLibMsgVentas, inLibMensajesVcl, UniDataDireccionesCliente,
  inMtoModalDatosOrden, inMtoPaginaExtension;

type
  TPanelDirecciones = class(TPanel)
  private
    FAnfitrion: TfrmBase;
    FRepositorio: TRepositorioDireccionesCliente;
    FCliente: string;
    FElegir: Boolean;
    FPuedeEditar: Boolean;
    FListado: TUniQuery;
    FOrigen: TDataSource;
    FRejilla: TcxGrid;
    FVista: TcxGridDBTableView;
    FModificar: TcxButton;
    FEliminar: TcxButton;
    FPreferente: TcxButton;
    procedure CrearRejilla;
    procedure CrearBotones;
    procedure Columna(const ACampo, ATitulo: string; AAncho: Integer);
    procedure Cargar(AId: Int64);
    procedure ActualizarBotones(Sender: TObject; Field: TField);
    procedure NuevaClick(Sender: TObject);
    procedure ModificarClick(Sender: TObject);
    procedure EliminarClick(Sender: TObject);
    procedure PreferenteClick(Sender: TObject);
    procedure VistaDblClick(Sender: TObject);
    procedure VistaKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure Editar(ADireccion: TDireccionCliente);
    function Validar(var ADireccion: TDireccionCliente;
      const ATextos: TArray<string>; out ACampo: Integer): Boolean;
  public
    constructor CrearEn(AAnfitrion: TfrmBase; AContenedor: TWinControl;
      const ACliente: string; AElegir, APuedeEditar: Boolean);
    destructor Destroy; override;
    function HayDireccion: Boolean;
  end;

  TPestanaDirecciones = class(TPestanaVinculada)
  private
    FAnfitrion: TfrmBase;
    FPuedeEditar: TFunc<Boolean>;
  protected
    function Montar(const AClave: Variant): TComponent; override;
  end;

function CrearPestanaDirecciones(AFormulario: TfrmBase;
  APaginas: TcxPageControl; AOrigen: TDataSource;
  const ACampoCliente: string; const APuedeEditar: TFunc<Boolean>):
  TcxTabSheet;
var
  oPestana: TPestanaDirecciones;
begin
  oPestana := TPestanaDirecciones.Create(APaginas);
  try
    oPestana.FAnfitrion := AFormulario;
    oPestana.FPuedeEditar := APuedeEditar;
    oPestana.Vincular(APaginas, AOrigen, ACampoCliente,
      STituloDireccionesCliente, SAvisoDireccionesSinCliente);
    Result := oPestana;
  except
    oPestana.Free;
    raise;
  end;
end;

{ TPestanaDirecciones }

function TPestanaDirecciones.Montar(const AClave: Variant): TComponent;
begin
  Result := TPanelDirecciones.CrearEn(FAnfitrion, Self, VarToStr(AClave),
    False, FPuedeEditar());
end;

{ TfrmModalDireccionesCliente }

// El foco va a la lista, no a Aceptar: se elige con las flechas e Intro.
procedure TfrmModalDireccionesCliente.MostrarLista(Sender: TObject);
begin
  FormShow(Sender);
  if FLista.CanFocus then
    FLista.SetFocus;
end;

procedure TfrmModalDireccionesCliente.CerrarSinLiberar(Sender: TObject;
  var Action: TCloseAction);
begin
  Action := caHide;
end;

procedure TfrmModalDireccionesCliente.AceptarElegida(Sender: TObject);
begin
  btnAceptarClick(Sender);
end;

class function TfrmModalDireccionesCliente.Elegir(AOwner: TComponent;
  const ACliente: string; out ADireccion: TDireccionCliente): Boolean;
var
  oFormulario: TfrmModalDireccionesCliente;
  oPanel: TPanelDirecciones;
begin
  ADireccion := Default(TDireccionCliente);
  oFormulario := TfrmModalDireccionesCliente.Create(AOwner);
  try
    oFormulario.Caption := STituloElegirDireccionEnvio;
    oFormulario.ClientWidth := oFormulario.ScaleValue(900);
    oFormulario.ClientHeight := oFormulario.ScaleValue(420);
    oFormulario.OnClose := oFormulario.CerrarSinLiberar;
    oFormulario.btnCancelar.Left := oFormulario.ScaleValue(12);
    oFormulario.btnAceptar.Left := oFormulario.ClientWidth -
      oFormulario.btnAceptar.Width - oFormulario.ScaleValue(12);
    oPanel := TPanelDirecciones.CrearEn(oFormulario, oFormulario.pnlBody,
      ACliente, True, False);
    oFormulario.btnAceptar.Enabled := oPanel.HayDireccion;
    oFormulario.FLista := oPanel.FRejilla;
    oFormulario.OnShow := oFormulario.MostrarLista;
    oFormulario.ShowModal;
    Result := (oFormulario.sFicha = 'S') and oPanel.HayDireccion;
    if Result then
      ADireccion := TRepositorioDireccionesCliente.Leer(oPanel.FListado);
  finally
    FreeAndNil(oFormulario);
  end;
end;

{ TPanelDirecciones }

constructor TPanelDirecciones.CrearEn(AAnfitrion: TfrmBase;
  AContenedor: TWinControl; const ACliente: string;
  AElegir, APuedeEditar: Boolean);
begin
  inherited Create(AContenedor);
  FAnfitrion := AAnfitrion;
  FCliente := ACliente;
  FElegir := AElegir;
  FPuedeEditar := APuedeEditar;
  FRepositorio := TRepositorioDireccionesCliente.Create(
    AAnfitrion.ConexionPrincipal, AAnfitrion.IdentidadSesion.Usuario);
  Parent := AContenedor;
  Align := alClient;
  BevelOuter := bvNone;
  ShowCaption := False;
  FOrigen := TDataSource.Create(Self);
  FOrigen.OnDataChange := ActualizarBotones;
  if not FElegir then
    CrearBotones;
  CrearRejilla;
  Cargar(0);
end;

destructor TPanelDirecciones.Destroy;
begin
  if Assigned(FOrigen) then
    FOrigen.OnDataChange := nil;
  FreeAndNil(FRepositorio);
  inherited;
end;

procedure TPanelDirecciones.Columna(const ACampo, ATitulo: string;
  AAncho: Integer);
var
  oColumna: TcxGridDBColumn;
begin
  oColumna := FVista.CreateColumn;
  oColumna.DataBinding.FieldName := ACampo;
  oColumna.Caption := ATitulo;
  oColumna.Width := ScaleValue(AAncho);
  if ACampo = 'ESPREFERENTE_CLDIR' then
  begin
    oColumna.PropertiesClass := TcxCheckBoxProperties;
    TcxCheckBoxProperties(oColumna.Properties).ValueChecked := 'S';
    TcxCheckBoxProperties(oColumna.Properties).ValueUnchecked := 'N';
  end;
end;

procedure TPanelDirecciones.CrearRejilla;
begin
  FRejilla := TcxGrid.Create(Self);
  FRejilla.Parent := Self;
  FRejilla.Align := alClient;
  FVista := FRejilla.CreateView(TcxGridDBTableView) as TcxGridDBTableView;
  FVista.OptionsData.Appending := False;
  FVista.OptionsData.Deleting := False;
  FVista.OptionsData.Editing := False;
  FVista.OptionsData.Inserting := False;
  FVista.OptionsSelection.CellSelect := False;
  FVista.OptionsView.GroupByBox := False;
  FVista.OptionsView.NoDataToDisplayInfoText := SInfoSinDireccionesCliente;
  FVista.DataController.DataSource := FOrigen;
  FVista.OnDblClick := VistaDblClick;
  FVista.OnKeyDown := VistaKeyDown;
  Columna('NOMBRE_CLDIR', SCampoDireccionNombre, 150);
  Columna('ESPREFERENTE_CLDIR', SCampoDireccionPreferente, 80);
  Columna('DESTINATARIO_CLDIR', SCampoDireccionDestinatario, 150);
  Columna('DIRECCION1_CLDIR', SCampoDireccionCalle, 200);
  Columna('CODIGO_POSTAL_CLDIR', SCampoDireccionCodigoPostal, 105);
  Columna('POBLACION_CLDIR', SCampoDireccionPoblacion, 120);
  Columna('PROVINCIA_CLDIR', SCampoDireccionProvincia, 110);
  Columna('NOMBRE_PAI_CLDIR', SCampoDireccionPais, 100);
  Columna('MOVIL_CLDIR', SCampoDireccionMovil, 100);
  FRejilla.Levels.Add.GridView := FVista;
end;

procedure TPanelDirecciones.CrearBotones;
var
  oBarra: TPanel;
  iIzquierda: Integer;
  function Boton(const ATexto: string; AAncho: Integer;
    AClick: TNotifyEvent): TcxButton;
  begin
    Result := TcxButton.Create(Self);
    Result.Parent := oBarra;
    Result.Caption := ATexto;
    Result.SetBounds(iIzquierda, ScaleValue(6), ScaleValue(AAncho),
      ScaleValue(34));
    Result.OnClick := AClick;
    Result.Enabled := FPuedeEditar;
    iIzquierda := iIzquierda + Result.Width + ScaleValue(6);
  end;
begin
  oBarra := TPanel.Create(Self);
  oBarra.Parent := Self;
  oBarra.Align := alBottom;
  oBarra.BevelOuter := bvNone;
  oBarra.ShowCaption := False;
  oBarra.Height := ScaleValue(46);
  iIzquierda := ScaleValue(4);
  Boton(SBotonDireccionNueva, 150, NuevaClick);
  FModificar := Boton(SBotonDireccionModificar, 120, ModificarClick);
  FEliminar := Boton(SBotonDireccionEliminar, 120, EliminarClick);
  FPreferente := Boton(SBotonDireccionPreferente, 220, PreferenteClick);
end;

procedure TPanelDirecciones.Cargar(AId: Int64);
var
  oAnterior: TUniQuery;
  sFiscal: string;
begin
  sFiscal := '';
  if FElegir then
    sFiscal := SNombreDomicilioFiscal;
  oAnterior := FListado;
  FListado := FRepositorio.AbrirListado(Self, FCliente, sFiscal);
  FOrigen.DataSet := FListado;
  FreeAndNil(oAnterior);
  if AId > 0 then
    FListado.Locate('ID_CLDIR', AId, []);
  ActualizarBotones(nil, nil);
end;

function TPanelDirecciones.HayDireccion: Boolean;
begin
  Result := Assigned(FListado) and FListado.Active and not FListado.IsEmpty;
end;

procedure TPanelDirecciones.ActualizarBotones(Sender: TObject; Field: TField);
var
  bPermitido: Boolean;
begin
  if not FElegir then
  begin
    bPermitido := FPuedeEditar and HayDireccion;
    FModificar.Enabled := bPermitido;
    FEliminar.Enabled := bPermitido;
    FPreferente.Enabled := bPermitido and
      (FListado.FieldByName('ESPREFERENTE_CLDIR').AsString <> 'S');
  end;
end;

procedure TPanelDirecciones.VistaKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (Key = VK_RETURN) and (Shift = []) then
  begin
    Key := 0;
    VistaDblClick(Sender);
  end;
end;

procedure TPanelDirecciones.VistaDblClick(Sender: TObject);
begin
  if FElegir and HayDireccion then
    TfrmModalDireccionesCliente(FAnfitrion).AceptarElegida(Sender)
  else if not FElegir and FModificar.Enabled then
    ModificarClick(Sender);
end;

procedure TPanelDirecciones.NuevaClick(Sender: TObject);
var
  rDireccion: TDireccionCliente;
begin
  rDireccion := Default(TDireccionCliente);
  rDireccion.Pais := FRepositorio.PaisCliente(FCliente);
  Editar(rDireccion);
end;

procedure TPanelDirecciones.ModificarClick(Sender: TObject);
begin
  if HayDireccion then
    Editar(TRepositorioDireccionesCliente.Leer(FListado));
end;

procedure TPanelDirecciones.EliminarClick(Sender: TObject);
var
  rDireccion: TDireccionCliente;
begin
  if HayDireccion then
  begin
    rDireccion := TRepositorioDireccionesCliente.Leer(FListado);
    if MessageDlg_fza(Format(SPreguntaEliminarDireccionCliente,
      [rDireccion.Nombre]), mtConfirmation, [mbYes, mbNo], 0,
      mbNo) = mrYes then
    begin
      FRepositorio.Eliminar(FCliente, rDireccion.Id);
      Cargar(0);
    end;
  end;
end;

procedure TPanelDirecciones.PreferenteClick(Sender: TObject);
var
  iId: Int64;
begin
  if HayDireccion then
  begin
    iId := FListado.FieldByName('ID_CLDIR').AsLargeInt;
    FRepositorio.MarcarPreferente(FCliente, iId);
    Cargar(iId);
  end;
end;

function TPanelDirecciones.Validar(var ADireccion: TDireccionCliente;
  const ATextos: TArray<string>; out ACampo: Integer): Boolean;
var
  eCampo: TCampoDireccion;
  sError, sCodigo, sNombre: string;
begin
  ADireccion.DesdeTextos(ATextos);
  sError := ADireccion.Error(eCampo);
  if (sError = '') and FRepositorio.ExisteNombre(FCliente,
    ADireccion.Nombre, ADireccion.Id) then
  begin
    eCampo := cdNombre;
    sError := Format(SErrorDireccionNombreRepetido, [ADireccion.Nombre]);
  end;
  if (sError = '') and (ADireccion.Pais <> '') then
  begin
    if FRepositorio.BuscarPais(ADireccion.Pais, sCodigo, sNombre) then
    begin
      ADireccion.CodigoPais := sCodigo;
      ADireccion.Pais := sNombre;
    end
    else
    begin
      eCampo := cdPais;
      sError := Format(SErrorDireccionPaisDesconocido, [ADireccion.Pais]);
    end;
  end
  else if ADireccion.Pais = '' then
    ADireccion.CodigoPais := '';
  Result := sError = '';
  ACampo := Ord(eCampo);
  if not Result then
    ShowMessage_fza(sError);
end;

procedure TPanelDirecciones.Editar(ADireccion: TDireccionCliente);
var
  aTextos: TArray<string>;
  rDireccion: TDireccionCliente;
begin
  rDireccion := ADireccion;
  aTextos := ADireccion.ComoTextos;
  if TfrmModalDatosOrden.Ejecutar(FAnfitrion, STituloDireccionCliente,
    [SCampoDireccionNombre, SCampoDireccionDestinatario,
     SCampoDireccionMovil, SCampoDireccionCalle, SCampoDireccionCalle2,
     SCampoDireccionCodigoPostal, SCampoDireccionPoblacion,
     SCampoDireccionProvincia, SCampoDireccionPais],
    aTextos, LONGITUDES_DIRECCION,
    function(const AValores: TArray<string>; out AIndice: Integer): Boolean
    begin
      Result := Validar(rDireccion, AValores, AIndice);
    end) then
  begin
    FRepositorio.Guardar(FCliente, rDireccion);
    Cargar(rDireccion.Id);
  end;
end;

end.
