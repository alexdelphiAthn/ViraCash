{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoCajaArqueosHist                                          }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       26/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Histórico de arqueos de caja.                                             }
{    Consulta de los arqueos grabados (cierres Z) con detalle de recuento,     }
{    posibilidad de imprimir informe (y exportarlo a Excel desde el modal).   }
{******************************************************************************}
unit inMtoCajaArqueosHist;

interface

uses
  inLibRegistroPantallas,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, inMtoGen, dxSkinsCore,
  dxSkinsDefaultPainters, cxGraphics, cxControls,
  cxLookAndFeels, cxLookAndFeelPainters, cxStyles, cxCustomData, cxFilter,
  cxData, cxDataStorage, cxEdit, cxNavigator, dxDateRanges, Data.DB, cxDBData,
  cxContainer, Vcl.Menus, dxSkinsForm, cxClasses, cxLocalization, Vcl.StdCtrls,
  cxButtons, cxDBNavigator, Vcl.Buttons, dxBevel, cxLabel, cxTextEdit,
  cxGridLevel, cxGridCustomView, cxGridCustomTableView, cxGridTableView,
  cxGridDBTableView, cxGrid, cxPC, Vcl.ExtCtrls, UniDataCajaArqueosHist,
  cxCheckBox, cxSpinEdit, cxBlobEdit, dxScrollbarAnnotations, dxCore,
  cxRadioGroup, Vcl.AppEvnts, JvComponentBase, JvEnterTab,
  dxShellDialogs, cxCurrencyEdit, cxGridExportLink,
  inLibArqueoIntf, inLibArqueoTicketIntf,
  inLibPermisosIntf, inLibCajaPantallaInyeccion, inLibArqueoBitacora;

type
  TfrmMtoCajaArqueosHist = class(TfrmMtoGen)
    cxGrdDBTabPrinCODIGO_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinCODIGO_EMP_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinCODIGO_ALM_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinCODIGO_CAJA_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinFECHA_DESDE_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinFECHA_HASTA_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinFASE_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinCANTIDAD_VENTAS_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinTOTAL_NETO_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinTOTAL_VENTAS_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinTOTAL_EFECTIVO_CAJA_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinTOTAL_OTROS_INGRESOS_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinTOTAL_SALDO_RECONTAR_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinTOTAL_RECUENTO_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinDIFERENCIA_TOTAL_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinOBSERVACIONES_ARQ: TcxGridDBColumn;
    cxGrdDBTabPrinINSTANTE_ALTA: TcxGridDBColumn;
    cxGrdDBTabPrinUSUARIO_ALTA: TcxGridDBColumn;
    cxGrdDBTabPrinMETEOROLOGIA: TcxGridDBColumn;
    cxGrdDBTabPrinBITACORA: TcxGridDBColumn;
    btnImprimirInforme: TcxButton;
    btnDuplicadoResumen: TcxButton;
    btnDuplicadoCierre: TcxButton;
    memCierre: TMemo;
    cxgrdRecuento: TcxGrid;
    tvRecuento: TcxGridDBTableView;
    tvRecuentoCodigo: TcxGridDBColumn;
    tvRecuentoDescripcion: TcxGridDBColumn;
    tvRecuentoEsCajon: TcxGridDBColumn;
    tvRecuentoSistema: TcxGridDBColumn;
    tvRecuentoImporte: TcxGridDBColumn;
    tvRecuentoDiferencia: TcxGridDBColumn;
    lvRecuento: TcxGridLevel;
    procedure DuplicarCierre(Sender: TObject);
    procedure btnImprimirInformeClick(Sender: TObject);
    procedure FaseGetDisplayText(Sender: TcxCustomGridTableItem;
      ARecord: TcxCustomGridRecord; var AText: string);
    // Meteorología y cuaderno de bitácora de los días de cada arqueo.
    procedure BitacoraGetDisplayText(Sender: TcxCustomGridTableItem;
      ARecord: TcxCustomGridRecord; var AText: string);
  private
    dmmCajaArqueosHist: TdmCajaArqueosHist;
    FDependenciasInforme: TDependenciasInformeCaja;
    FArqueo: IRepositorioArqueoCaja;
    FTicket: IRepositorioArqueoTicket;
    FCabecera: TDataSource;
    FIndiceBitacora: TIndiceBitacoraArqueo;
    procedure MostrarCierre(Sender: TObject; Campo: TField);
    // Se lee una vez por carga de la pantalla, al pintar la primera fila.
    function IndiceBitacora: TIndiceBitacoraArqueo;
    procedure RotularColumnasBitacora;
  public
    constructor Create(
      AOwner: TComponent;
      const AContexto: TContextoAutorizacionPantalla;
      const ADependencias: TDependenciasInformeCaja;
      const AArqueo: IRepositorioArqueoCaja;
      const ATicket: IRepositorioArqueoTicket); reintroduce;
      overload;
    destructor Destroy; override;
    procedure AplicarTraduccionActual; override;
    function PuedeAccionMto(AAccion: TAccionPermisoMto): Boolean; override;
    procedure CrearTablaPrincipal; override;
    // Restricción de la precarga a la empresa/almacén/caja del usuario
    function SqlRestriccionUsuario: string; override;
    function TextoConfirmacionBorrado: string; override;
    procedure ResetForm; override;
  end;

implementation

uses
  inLibWin, inMtoModalImpArqueos, inLibFiltroUsuario, inLibMsgCaja,
  inLibArqueoTicket, inLibMsgMeteorologiaCaja, inLibMensajesVcl;

resourcestring
  SDetalleCierre = 'Arqueo %s    Empresa %s    Tienda %s    Caja %s' +
    sLineBreak + 'Del %s al %s    Vendedor %s' +
    sLineBreak + 'Retirada %s    Fondo %s    Diferencia %s';
  STituloReapertura = 'Reabrir el último arqueo';
  SPedirMotivoCierre = 'Motivo para reabrir el cierre %s';
  SPreguntaReapertura =
    '¿Reabrir el cierre %s de la tienda %s, caja %s? ' +
    'Se liberarán las operaciones, se eliminará el recuento y se ' +
    'anulará la retirada de este cierre. Deberá volver a cerrar la caja.';

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

{ TfrmMtoCajaArqueosHist }

constructor TfrmMtoCajaArqueosHist.Create(
  AOwner: TComponent;
  const AContexto: TContextoAutorizacionPantalla;
  const ADependencias: TDependenciasInformeCaja;
  const AArqueo: IRepositorioArqueoCaja;
  const ATicket: IRepositorioArqueoTicket);
begin
  FArqueo := AArqueo;
  FTicket := ATicket;
  ADependencias.Validar;
  FDependenciasInforme := ADependencias;
  inherited Create(AOwner, AContexto);
end;

destructor TfrmMtoCajaArqueosHist.Destroy;
begin
  FreeAndNil(FIndiceBitacora);
  inherited;
end;

procedure TfrmMtoCajaArqueosHist.AplicarTraduccionActual;
begin
  inherited;
  RotularColumnasBitacora;
end;

procedure TfrmMtoCajaArqueosHist.RotularColumnasBitacora;
begin
  cxGrdDBTabPrinMETEOROLOGIA.Caption := SColMeteorologiaArqueo;
  cxGrdDBTabPrinBITACORA.Caption := SColBitacoraArqueo;
end;

function TfrmMtoCajaArqueosHist.IndiceBitacora: TIndiceBitacoraArqueo;
var
  aDias: TDiasBitacoraArqueo;
  oRepositorio: IRepositorioBitacoraArqueo;
begin
  if not Assigned(FIndiceBitacora) then
  begin
    aDias := nil;
    try
      if Supports(FDependenciasInforme.Repositorio,
        IRepositorioBitacoraArqueo, oRepositorio) then
        aDias := oRepositorio.ListarDiasBitacora(
          UbicacionSesion.Empresa, '',
          FECHA_MINIMA_BITACORA_ARQUEO, FECHA_MAXIMA_BITACORA_ARQUEO);
    except
      // Se llama al pintar la rejilla: el fallo queda en el registro y
      // las dos columnas salen vacías en vez de repetir el error por fila.
      on E: Exception do
      begin
        aDias := nil;
        RegistroLog.RegistrarError(
          'Histórico de arqueos: no se pudo leer la meteorología ni ' +
          'el cuaderno de bitácora: ' + E.Message);
      end;
    end;
    FIndiceBitacora := TIndiceBitacoraArqueo.Create(aDias);
  end;
  Result := FIndiceBitacora;
end;

procedure TfrmMtoCajaArqueosHist.BitacoraGetDisplayText(
  Sender: TcxCustomGridTableItem; ARecord: TcxCustomGridRecord;
  var AText: string);
var
  aDias: TDiasBitacoraArqueo;
  bConFecha: Boolean;
  dDesde: TDateTime;
  dHasta: TDateTime;
  vAlmacen: Variant;
  vDesde: Variant;
  vHasta: Variant;
begin
  AText := '';
  if Assigned(ARecord) and ARecord.IsData then
  begin
    vAlmacen := ARecord.Values[cxGrdDBTabPrinCODIGO_ALM_ARQ.Index];
    vDesde := ARecord.Values[cxGrdDBTabPrinFECHA_DESDE_ARQ.Index];
    vHasta := ARecord.Values[cxGrdDBTabPrinFECHA_HASTA_ARQ.Index];
    if (not VarIsNull(vAlmacen)) and (not VarIsNull(vDesde)) then
    begin
      dDesde := VarToDateTime(vDesde);
      dHasta := dDesde;
      if not VarIsNull(vHasta) then
        dHasta := VarToDateTime(vHasta);
      aDias := IndiceBitacora.DiasDeArqueo(
        VarToStr(vAlmacen), dDesde, dHasta);
      bConFecha := ArqueoAbarcaVariosDias(dDesde, dHasta);
      if Sender = cxGrdDBTabPrinMETEOROLOGIA then
        AText := UnirLineasBitacoraArqueo(
          LineasMeteorologiaArqueo(aDias, bConFecha), ' · ')
      else
        // Los apuntes pueden traer saltos de línea; la celda es de una.
        AText := StringReplace(
          StringReplace(
            UnirLineasBitacoraArqueo(
              LineasApuntesArqueo(aDias, bConFecha), ' · '),
            #13#10, ' ', [rfReplaceAll]),
          #10, ' ', [rfReplaceAll]);
    end;
  end;
end;

function TfrmMtoCajaArqueosHist.TextoConfirmacionBorrado: string;
var
  Motivo, Codigo: string;
begin
  Codigo := dsTablaG.DataSet.FieldByName('CODIGO_ARQ').AsString;
  if not InputQuery_fza(STituloReapertura,
    Format(SPedirMotivoCierre, [Codigo]), Motivo) then
    Abort;
  dmmCajaArqueosHist.SolicitarReapertura(Motivo);
  Result := Format(SPreguntaReapertura, [Codigo,
    dsTablaG.DataSet.FieldByName('CODIGO_ALM_ARQ').AsString,
    dsTablaG.DataSet.FieldByName('CODIGO_CAJA_ARQ').AsString]);
end;

function TfrmMtoCajaArqueosHist.SqlRestriccionUsuario: string;
begin
  // La empresa es obligatoria; el parametro solo amplia la restriccion
  // a almacen y caja, tambien cuando el usuario es administrador.
  Result := ' AND CODIGO_EMP_ARQ = ' +
    QuotedStr(UbicacionSesion.Empresa) + SqlFiltroEmpAlmCaja(
      ContextoSesion, ParametrosApp, '',
      'CODIGO_ALM_ARQ', 'CODIGO_CAJA_ARQ');
end;

function TfrmMtoCajaArqueosHist.PuedeAccionMto(
  AAccion: TAccionPermisoMto): Boolean;
begin
  if AAccion = apmBorrar then
    Exit(inherited PuedeAccionMto(AAccion) and
      (IdentidadSesion.EsAdministrador or
       ((CallPantalla <> '') and Assigned(Permisos) and
        Permisos.TienePermiso(CodigoPermisoMto(CallPantalla, AAccion),
          paDenegar))));
  Result := (AAccion in [apmConsultar, apmImprimir, apmExcel]) and
    inherited PuedeAccionMto(AAccion);
end;

procedure TfrmMtoCajaArqueosHist.CrearTablaPrincipal;
begin
  inherited;
  dsTablaG.AutoEdit := False;
  cxGrdDBTabPrin.OptionsData.Editing := False;
  cxGrdDBTabPrin.OptionsData.Inserting := False;
  cxGrdDBTabPrin.OptionsData.Deleting := False;
  btnGrabar.Visible := False;
  dmmCajaArqueosHist := tdmDataModule as TdmCajaArqueosHist;
  dmmCajaArqueosHist.AplicarRestriccionUsuario(SqlRestriccionUsuario);
  pkFieldName := 'CODIGO_ARQ';
  btnDuplicadoCierre.Visible := PuedeImprimir;
  btnDuplicadoResumen.Visible := PuedeImprimir;
  FCabecera := TDataSource.Create(Self);
  FCabecera.OnDataChange := MostrarCierre;
  FCabecera.DataSet := dsTablaG.DataSet;
  cxGrdDBTabPrinFASE_ARQ.OnGetDisplayText := FaseGetDisplayText;
  cxGrdDBTabPrinMETEOROLOGIA.OnGetDisplayText := BitacoraGetDisplayText;
  cxGrdDBTabPrinBITACORA.OnGetDisplayText := BitacoraGetDisplayText;
  RotularColumnasBitacora;
end;

procedure TfrmMtoCajaArqueosHist.MostrarCierre(Sender: TObject;
  Campo: TField);
var
  D: TDataSet;

  function Importe(const Nombre: string): string;
  var
    F: TField;
  begin
    F := D.FindField(Nombre);
    if not Assigned(F) or F.IsNull then
      Exit('-');
    Result := FormatFloat('#,##0.00 €', F.AsCurrency);
  end;

begin
  if csDestroying in ComponentState then
    Exit;
  D := FCabecera.DataSet;
  if not Assigned(D) or not D.Active or D.IsEmpty then
    memCierre.Clear
  else
    memCierre.Text := Format(SDetalleCierre, [
      D.FieldByName('CODIGO_ARQ').AsString,
      D.FieldByName('CODIGO_EMP_ARQ').AsString,
      D.FieldByName('CODIGO_ALM_ARQ').AsString,
      D.FieldByName('CODIGO_CAJA_ARQ').AsString,
      D.FieldByName('FECHA_DESDE_ARQ').AsString,
      D.FieldByName('FECHA_HASTA_ARQ').AsString,
      D.FieldByName('CODIGO_EMPLEADO_ARQ').AsString,
      Importe('IMPORTE_RETIRADA_ARQ'), Importe('EFECTIVO_DEJADO_CAJA_ARQ'),
      Importe('DIFERENCIA_TOTAL_ARQ')]) +
      dmmCajaArqueosHist.TextoReaperturas(D);
end;

procedure TfrmMtoCajaArqueosHist.DuplicarCierre(Sender: TObject);
var
  D: TDataSet;
  Empresa, Almacen, Caja, Codigo: string;
begin
  D := dsTablaG.DataSet;
  if not PuedeImprimir or not D.Active or D.IsEmpty then
    Exit;
  Empresa := D.FieldByName('CODIGO_EMP_ARQ').AsString;
  Almacen := D.FieldByName('CODIGO_ALM_ARQ').AsString;
  Caja := D.FieldByName('CODIGO_CAJA_ARQ').AsString;
  Codigo := D.FieldByName('CODIGO_ARQ').AsString;
  if Sender = btnDuplicadoCierre then
    TArqueoTicket.ImprimirCierreDesdeHistorico(PreviewTicket, FTicket,
      ContextoSesion, Empresa, Almacen, Caja, Codigo,
      ParametrosCaja.ImpresoraCaja)
  else
    TArqueoTicket.ImprimirDesdeHistorico(PreviewTicket, FArqueo,
      FTicket, ParametrosCaja, Empresa, Almacen, Caja, Codigo,
      ParametrosCaja.ImpresoraCaja);
end;

procedure TfrmMtoCajaArqueosHist.FaseGetDisplayText(
  Sender: TcxCustomGridTableItem; ARecord: TcxCustomGridRecord;
  var AText: string);
begin
  if SameText(Trim(AText), 'CERRADO') then
    AText := SEstadoArqueoCerrado;
end;

procedure TfrmMtoCajaArqueosHist.ResetForm;
begin
  inherited;
  // La próxima carga vuelve a leer la meteorología y la bitácora.
  FreeAndNil(FIndiceBitacora);
end;

procedure TfrmMtoCajaArqueosHist.btnImprimirInformeClick(Sender: TObject);
var
  frm: TfrmPrintArqueos;
begin
  inherited;
  if not PuedeImprimir then
    Abort;
  // Informe A4 horizontal (FastReport). El usuario puede retocar el formato
  // con el botón Editar del propio modal y guardarlo como formato propio.
  frm := TfrmPrintArqueos.Create(
    Application,
    FDependenciasInforme);
  try
    frm.ShowModal;
  finally
    FreeAndNil(frm);
  end;
end;

initialization
  RegistrarPantalla(TfrmMtoCajaArqueosHist);
  ForceReferenceToClass(TfrmMtoCajaArqueosHist);
end.
