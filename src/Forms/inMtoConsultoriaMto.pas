{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoConsultoriaMto                                           }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       28/11/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Página de consultoría presentada como mantenimiento completo. Hereda      }
{    de TfrmMtoGen y construye en ejecución las columnas de la lista y los     }
{    editores de la ficha a partir de la definición publicada. No tiene DFM    }
{    propio: usa el de TfrmMtoGen.                                             }
{******************************************************************************}
unit inMtoConsultoriaMto;

interface

uses
  System.Classes, System.SysUtils, System.Variants, Data.DB,
  Vcl.Controls, Vcl.Forms, cxButtons, cxScrollBox, inMtoGen,
  inLibPermisosIntf,
  UniDataPaginasExtension, UniDataMtoConsultoria;

type
  TfrmMtoConsultoria = class(TfrmMtoGen)
  private
    FPagina: TPaginaExtension;
    FDatos: TdmMtoConsultoria;
    FOpciones: TDataSource;
    FPanelFicha: TcxScrollBox;
    FBotonImprimir: TcxButton;
    function PermisoSecundario(const AAccion: string): Boolean;
    procedure CrearColumnas;
    procedure CrearFicha;
    procedure CrearBotonImprimir;
    function CrearEditor(ACampo: TField): TWinControl;
    procedure ImprimirListado(Sender: TObject);
    procedure ValidarRegistro(ADatos: TDataSet);
  protected
    function CallPantalla: string; override;
    function CrearDataModulePropio: TObject; override;
    function PuedeAccionMto(AAccion: TAccionPermisoMto): Boolean; override;
  public
    constructor CrearParaPagina(AOwner: TComponent;
      const AContexto: TContextoAutorizacionPantalla;
      const APagina: TPaginaExtension);
    procedure CrearTablaPrincipal; override;
    procedure TrasPrecargaAsync; override;
  end;

// Abre la página como pantalla no modal, o activa la que ya esté abierta.
procedure AbrirMantenimientoConsultoria(AOwner: TComponent;
  ARepo: TRepositorioPaginas; const APagina: TPaginaExtension);

implementation

uses
  System.Hash, System.UITypes, Vcl.Dialogs, cxControls, cxEdit, cxLabel,
  cxDBEdit,
  cxTextEdit, cxCalendar, cxMemo, cxDBLookupComboBox, cxGridDBTableView,
  inMtoFrmBase, inLibShowMto, inLibFormManager, inLibVentanaEmbebidaIntf,
  inLibMensajesVcl, inLibIdiomaConsultoria, inLibMsgPaginasExtension,
  inMtoPaginaExtension, inMtoModalImpConsultoria;

const
  PREFIJO_PERMISO = 'consultoria.';
  PREFIJO_CLAVE_VENTANA = 'Consultoria/';
  // Distinto del prefijo del diálogo de impresión, que también guarda perfil.
  PREFIJO_NOMBRE = 'frmMtoCons';

function NombreFormularioPagina(const AId: string): string;
begin
  Result := PREFIJO_NOMBRE + Copy(THashSHA2.GetHashString(AId), 1, 24);
end;

constructor TfrmMtoConsultoria.CrearParaPagina(AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const APagina: TPaginaExtension);
begin
  FPagina := APagina;
  inherited Create(AOwner, AContexto);
  // El perfil de rejilla, los filtros y las guías se guardan por Name y
  // OnCreate aún no ha corrido: cada página conserva así su propio aspecto.
  Name := NombreFormularioPagina(FPagina.Id);
  Caption := FPagina.Nombre;
end;

function TfrmMtoConsultoria.CallPantalla: string;
begin
  Result := PREFIJO_PERMISO + FPagina.ClavePermiso;
end;

function TfrmMtoConsultoria.CrearDataModulePropio: TObject;
begin
  FDatos := TdmMtoConsultoria.Create(Self);
  FDatos.Configurar(FPagina, Permisos);
  FDatos.OnValidarRegistro := ValidarRegistro;
  Result := FDatos;
end;

function TfrmMtoConsultoria.PermisoSecundario(const AAccion: string): Boolean;
var
  sCodigo: string;
begin
  sCodigo := CallPantalla + '.' + AAccion;
  Result := FDatos.PuedeDisenar or (Assigned(Permisos) and
    Permisos.TienePermiso(sCodigo, PermisoAusenteCodigo(sCodigo)));
end;

function TfrmMtoConsultoria.PuedeAccionMto(
  AAccion: TAccionPermisoMto): Boolean;
var
  bEditable: Boolean;
begin
  Result := False;
  if Assigned(FDatos) then
  begin
    bEditable := (not FDatos.SoloLectura) and FDatos.Puede('editar');
    case AAccion of
      apmConsultar:
        Result := FDatos.Puede('abrir');
      apmModificar:
        Result := bEditable;
      apmInsertar:
        Result := bEditable and PermisoSecundario('insertar');
      apmBorrar:
        Result := bEditable and PermisoSecundario('borrar');
      apmExcel:
        Result := PermisoSecundario('excel');
      apmImprimir:
        Result := PermisoSecundario('imprimir');
    end;
  end;
end;

procedure TfrmMtoConsultoria.CrearTablaPrincipal;
begin
  inherited;
  pkFieldName := FDatos.ClavePrincipal;
  CrearColumnas;
  // Listados, análisis y vistas son de consulta: se quedan en la lista.
  tsFicha.TabVisible := (FPagina.Clase = 'Pantalla') and
    not FDatos.SoloLectura;
  CrearBotonImprimir;
end;

procedure TfrmMtoConsultoria.CrearColumnas;
var
  oNombres, oRotulos, oAnchos: TStringList;
  oColumna: TcxGridDBColumn;
  oLista: TDataSet;
  sCampo: string;
begin
  oNombres := TStringList.Create;
  oRotulos := TStringList.Create;
  oAnchos := TStringList.Create;
  cxGrdDBTabPrin.BeginUpdate;
  try
    oNombres.CommaText := FPagina.Campos;
    oRotulos.Text := FPagina.RotulosLista;
    oAnchos.Text := FPagina.AnchosLista;
    oLista := FDatos.CrearOpciones(Self);
    if Assigned(oLista) then
    begin
      FOpciones := TDataSource.Create(Self);
      FOpciones.DataSet := oLista;
    end;
    for sCampo in oNombres do
    begin
      oColumna := cxGrdDBTabPrin.CreateColumn;
      oColumna.DataBinding.FieldName := sCampo;
      oColumna.Caption := sCampo;
      oColumna.Width := ScaleValue(StrToIntDef(oAnchos.Values[sCampo],
        AnchoColumnaConsultoria));
      if Assigned(FOpciones) and
         SameText(sCampo, FPagina.Referencia.Campo) then
      begin
        oColumna.Caption := FPagina.Referencia.Etiqueta;
        oColumna.PropertiesClass := TcxLookupComboBoxProperties;
        ConfigurarSelector(
          TcxLookupComboBoxProperties(oColumna.Properties), FOpciones,
          FPagina.Referencia.Etiqueta);
      end;
      if oRotulos.Values[sCampo] <> '' then
        oColumna.Caption := oRotulos.Values[sCampo];
    end;
  finally
    cxGrdDBTabPrin.EndUpdate;
    oAnchos.Free;
    oRotulos.Free;
    oNombres.Free;
  end;
end;

function TfrmMtoConsultoria.CrearEditor(ACampo: TField): TWinControl;
var
  oFecha: TcxDBDateEdit;
  oMemo: TcxDBMemo;
  oSelector: TcxDBLookupComboBox;
  oTexto: TcxDBTextEdit;
begin
  if Assigned(FOpciones) and
     SameText(ACampo.FieldName, FPagina.Referencia.Campo) then
  begin
    oSelector := TcxDBLookupComboBox.Create(FPanelFicha);
    oSelector.DataBinding.DataSource := dsTablaG;
    oSelector.DataBinding.DataField := ACampo.FieldName;
    ConfigurarSelector(oSelector.Properties, FOpciones,
      FPagina.Referencia.Etiqueta);
    Result := oSelector;
  end
  else if ACampo.DataType in [ftDate, ftDateTime, ftTimeStamp] then
  begin
    oFecha := TcxDBDateEdit.Create(FPanelFicha);
    oFecha.DataBinding.DataSource := dsTablaG;
    oFecha.DataBinding.DataField := ACampo.FieldName;
    if ACampo.DataType <> ftDate then
      oFecha.Properties.Kind := ckDateTime;
    Result := oFecha;
  end
  else if ACampo.DataType in [ftMemo, ftWideMemo] then
  begin
    oMemo := TcxDBMemo.Create(FPanelFicha);
    oMemo.DataBinding.DataSource := dsTablaG;
    oMemo.DataBinding.DataField := ACampo.FieldName;
    Result := oMemo;
  end
  else
  begin
    oTexto := TcxDBTextEdit.Create(FPanelFicha);
    oTexto.DataBinding.DataSource := dsTablaG;
    oTexto.DataBinding.DataField := ACampo.FieldName;
    Result := oTexto;
  end;
end;

// Los editores dependen del tipo real de cada campo: se crean al terminar
// la primera apertura, cuando el dataset ya los conoce.
procedure TfrmMtoConsultoria.CrearFicha;
const
  MARGEN = 12;
  ANCHO_ROTULO = 190;
  ANCHO_EDITOR = 350;
  ALTO_LINEA = 26;
  ALTO_MEMO = 70;
  SEPARACION = 8;
var
  oRotulos: TStringList;
  oColumna: TcxGridDBColumn;
  oCampo: TField;
  oEtiqueta: TcxLabel;
  oEditor: TWinControl;
  i, iAlto, iY: Integer;
begin
  // El de DevExpress toma el fondo del tema, como el resto de fichas.
  FPanelFicha := TcxScrollBox.Create(Self);
  FPanelFicha.Parent := tsFicha;
  FPanelFicha.Align := alClient;
  FPanelFicha.BorderStyle := cxcbsNone;
  oRotulos := TStringList.Create;
  try
    oRotulos.Text := FPagina.RotulosFicha;
    iY := MARGEN;
    for i := 0 to cxGrdDBTabPrin.ColumnCount - 1 do
    begin
      oColumna := cxGrdDBTabPrin.Columns[i];
      oCampo := dsTablaG.DataSet.FindField(oColumna.DataBinding.FieldName);
      if Assigned(oCampo) then
      begin
        oEtiqueta := TcxLabel.Create(FPanelFicha);
        oEtiqueta.Parent := FPanelFicha;
        oEtiqueta.Transparent := True;
        oEtiqueta.Caption := oRotulos.Values[oCampo.FieldName];
        if oEtiqueta.Caption = '' then
          oEtiqueta.Caption := oColumna.Caption;
        oEtiqueta.SetBounds(ScaleValue(MARGEN), ScaleValue(iY),
          ScaleValue(ANCHO_ROTULO), ScaleValue(ALTO_LINEA));
        oEditor := CrearEditor(oCampo);
        iAlto := ALTO_LINEA;
        if oCampo.DataType in [ftMemo, ftWideMemo] then
          iAlto := ALTO_MEMO;
        oEditor.Parent := FPanelFicha;
        oEditor.SetBounds(ScaleValue(MARGEN + ANCHO_ROTULO + 4),
          ScaleValue(iY), ScaleValue(ANCHO_EDITOR), ScaleValue(iAlto));
        oEditor.Enabled := not oCampo.ReadOnly;
        Inc(iY, iAlto + SEPARACION);
      end;
    end;
  finally
    oRotulos.Free;
  end;
end;

procedure TfrmMtoConsultoria.TrasPrecargaAsync;
begin
  inherited;
  if tsFicha.TabVisible and not Assigned(FPanelFicha) and
     Assigned(dsTablaG.DataSet) and dsTablaG.DataSet.Active then
    CrearFicha;
end;

procedure TfrmMtoConsultoria.CrearBotonImprimir;
const
  MARGEN = 1;
  ALTO = 25;
  SEPARACION = 6;
begin
  FBotonImprimir := TcxButton.Create(Self);
  FBotonImprimir.Parent := pButtonRightBar;
  FBotonImprimir.SetBounds(ScaleValue(MARGEN),
    pButtonBDStat.Top + pButtonBDStat.Height + ScaleValue(SEPARACION),
    pButtonRightBar.ClientWidth - 2 * ScaleValue(MARGEN), ScaleValue(ALTO));
  FBotonImprimir.Caption := TextoConsultoria('Imprimir');
  FBotonImprimir.OnClick := ImprimirListado;
  FBotonImprimir.Visible := PuedeImprimir;
end;

procedure TfrmMtoConsultoria.ImprimirListado(Sender: TObject);
begin
  TfrmPrintConsultoria.Abrir(cxGrdDBTabPrin, FPagina.Nombre, FPagina.Id,
    FDatos.PuedeDisenar, FPagina.UsaFastReport);
end;

procedure TfrmMtoConsultoria.ValidarRegistro(ADatos: TDataSet);
begin
  ProcesarScript(FPagina.Script, ADatos, '', FPagina.Proyecto);
end;

procedure AbrirMantenimientoConsultoria(AOwner: TComponent;
  ARepo: TRepositorioPaginas; const APagina: TPaginaExtension);
var
  oAnfitrion: IAnfitrionPantallas;
  oGestor: TEmbeddedFormManager;
  oAbierta: TForm;
  oPantalla: TfrmMtoConsultoria;
  sClave, sTitulo, sAviso: string;
begin
  if not Supports(AOwner, IAnfitrionPantallas, oAnfitrion) then
    raise EInvalidOpException.Create(
      'AbrirMantenimientoConsultoria: el propietario no aloja pantallas.');
  oGestor := oAnfitrion.GestorVentanas;
  sClave := PREFIJO_CLAVE_VENTANA + APagina.Id;
  oAbierta := oGestor.FormPorClave(sClave);
  if Assigned(oAbierta) then
    oGestor.ActivarFormulario(oAbierta)
  else
  begin
    // Los avisos previsibles se dan aquí, antes de crear la pantalla.
    sAviso := '';
    if not ARepo.Puede(APagina.ClavePermiso, 'abrir') then
      sAviso := SFaltaPermisoConsulta
    else
      try
        ARepo.Validar(APagina);
      except
        on E: EValidacionPagina do
          sAviso := E.Message;
      end;
    if sAviso <> '' then
      ShowMessage_fza(sAviso)
    else
    begin
      oAnfitrion.PrepararAperturaPantalla;
      sTitulo := APagina.Nombre;
      oPantalla := TfrmMtoConsultoria.CrearParaPagina(AOwner,
        TContextoAutorizacionPantalla.Crear((AOwner as TfrmBase).Permisos),
        APagina);
      try
        oPantalla.Hide;
        oGestor.EmbedForm(oPantalla, oPantalla as IMantenimientoEmbebido,
          sTitulo, sClave, True, -1,
          function: string
          begin
            Result := sTitulo;
          end);
      except
        oPantalla.Free;
        raise;
      end;
      if oPantalla.PrepararPrecarga(ramPrimeraLista) then
        oPantalla.AbrirTablaPrincipal(False);
      oGestor.ActivarFormulario(oPantalla);
    end;
  end;
end;

end.
