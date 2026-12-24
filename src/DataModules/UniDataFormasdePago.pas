{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataFormasdePago                                           }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de formas de pago.                                            }
{    Mantenimiento de fza_formas_pago y consulta de facturas/líneas que las    }
{    usan.                                                                     }
{******************************************************************************}
unit UniDataFormasdePago;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, UniDataGen, Data.DB, MemDS, DBAccess,
  Uni, inLibUser, UniDataConn;

type
  TdmFormasdePago = class(TdmBase)
    unstrdprcContador: TUniStoredProc;
    unqryFacturasLineas: TUniQuery;
    unqryFacturas: TUniQuery;
    unqryTiposEfecto: TUniQuery;
    dsTiposEfecto: TDataSource;
    dsFacturas: TDataSource;
    dsFacturasLineas: TDataSource;
    procedure unqryTablaGBeforeDelete(DataSet: TDataSet);
    procedure unqryTablaGAfterInsert(DataSet: TDataSet);
    procedure DataModuleCreate(Sender: TObject);
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
  private
    procedure ValidarPlazos(ADatos: TDataSet);
  public
    procedure GetCodigoAutoFormasdePago;
    //procedure GetCodigoAutoRetencion;
    // El form empuja su dsTablaG; el DM ya no usa GetOwnerForm.
    procedure AsignarMaestroCabecera(ADataSource: TDataSource); override;
    procedure AbrirDetalles; override;
    procedure AbrirVentas;
    procedure CerrarVentas;
  end;

implementation

uses
  System.Diagnostics, UniDataAperturaConsultas,
  inLibErroresBBDD, inLibMsgComun, inLibMsgConfiguracion, inLibMsgFacturas;

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

procedure TdmFormasdePago.unqryTablaGAfterInsert(DataSet: TDataSet);
var
  oCampo: TField;
begin
  inherited;
  unqryTablaG.FieldByName('CODIGO_FP_FP').Clear;
  unqryTablaG.FindField('ORDEN_FORMA_PAGO_FP').AsString := '0';
  unqryTablaG.FindField('PORCENTAJE_ANTICIPO_FORMA_PAGO_FP').AsString := '0';
  DataSet.FieldByName('ESACTIVO_FORMA_PAGO_FP').AsString := 'S';
  DataSet.FieldByName('ESVERBANCOEMPRESA_FORMA_PAGO_FP').AsString := 'N';
  DataSet.FieldByName('ESCONTADO_FORMA_PAGO_FP').AsString := 'N';
  // UniDAC exige ambos valores antes de que pueda actuar el DEFAULT.
  DataSet.FieldByName('ESVTO_DESDE_ENTREGA_FP').AsString := 'N';
  DataSet.FieldByName('ESEVITAR_FIN_SEMANA_FP').AsString := 'N';
  oCampo := unqryTablaG.FindField('CODIGO_FACTURAE_FP');
  if oCampo <> nil then
    oCampo.AsString := '01';
end;

procedure TdmFormasdePago.DataModuleCreate(Sender: TObject);
begin
  inherited;
  // Solo Connection + MasterSource. Los .Open se han movido a AbrirDetalles.
  unqryTiposEfecto.Connection := ConexionPrincipal;
  unqryTiposEfecto.ParamByName('PAGARE').AsString := STipoEfectoPagare;
  unstrdprcContador.Connection := ConexionPrincipal;
  unqryFacturas.Connection := ConexionPrincipal;
  unqryFacturasLineas.Connection := ConexionPrincipal;
end;

procedure TdmFormasdePago.AsignarMaestroCabecera(ADataSource: TDataSource);
begin
  inherited;
  unqryFacturas.MasterSource := ADataSource;
  unqryFacturasLineas.MasterSource := ADataSource;
end;

procedure TdmFormasdePago.AbrirDetalles;
const
  TAG = 'FormasdePago.AbrirDetalles';
var sw: TStopwatch;
begin
  inherited;
  sw := TStopwatch.StartNew;
  AbrirConsultaConTiempo(
    unqryTiposEfecto, TAG, 'unqryTiposEfecto', RegistroLog);
  RegistroLog.RegistrarRendimiento(TAG, 'TOTAL', sw.ElapsedMilliseconds);
end;

procedure TdmFormasdePago.AbrirVentas;
begin
  unqryFacturas.Open;
  try
    unqryFacturasLineas.Open;
  except
    unqryFacturas.Close;
    raise;
  end;
end;

procedure TdmFormasdePago.CerrarVentas;
begin
  unqryFacturasLineas.Close;
  unqryFacturas.Close;
end;

procedure TdmFormasdePago.GetCodigoAutoFormasdePago;
begin
  if (unqryTablaG.State = dsInsert) and
     (Trim(unqryTablaG.FieldByName('CODIGO_FP_FP').AsString) = '') then
  begin
    unstrdprcContador.Params.Clear;
    unstrdprcContador.Params.CreateParam(ftString, 'ptipodoc', ptInput);
    unstrdprcContador.Params.CreateParam(ftInteger, 'pcont', ptOutput);
    unstrdprcContador.Params.CreateParam(
      ftInteger, 'pUSUARIO_MODIF', ptInput);
    unstrdprcContador.ParamByName('pUSUARIO_MODIF').AsString :=
      IdentidadSesion.Usuario;
    unstrdprcContador.ParamByName('ptipodoc').AsString := 'PG';
    unstrdprcContador.ExecProc;
    unqryTablaG.FindField('CODIGO_FP_FP').AsString :=
      unstrdprcContador.ParamByName('pcont').AsString;
  end;
  if unqryTablaG.FindField('ORDEN_FORMA_PAGO_FP').AsString = '0' then
  begin
    unstrdprcContador.Params.Clear;
    unstrdprcContador.Params.CreateParam(ftString, 'ptipodoc', ptInput);
    unstrdprcContador.Params.CreateParam(ftInteger, 'pcont', ptOutput);
    unstrdprcContador.Params.CreateParam(
      ftInteger, 'pUSUARIO_MODIF', ptInput);
    unstrdprcContador.ParamByName('pUSUARIO_MODIF').AsString :=
      IdentidadSesion.Usuario;
    unstrdprcContador.ParamByName('ptipodoc').AsString := 'GO';
    unstrdprcContador.ExecProc;
    unqryTablaG.FindField('ORDEN_FORMA_PAGO_FP').AsString :=
      unstrdprcContador.ParamByName('pcont').AsString;
  end;
end;

function CodigoFacturaeFormaPagoValido(const AValor: string): Boolean;
var
  iCodigo: Integer;
begin
  Result := TryStrToInt(AValor, iCodigo) and
            (Length(AValor) = 2) and
            (iCodigo >= 1) and
            (iCodigo <= 19);
end;

procedure NormalizarCodigoFacturaeFormaPago(ADataSet: TDataSet);
var
  oCampo: TField;
  sCodigo: string;
begin
  oCampo := ADataSet.FindField('CODIGO_FACTURAE_FP');
  if oCampo <> nil then
  begin
    sCodigo := Trim(oCampo.AsString);
    if sCodigo = '' then
      sCodigo := '01';
    if Length(sCodigo) = 1 then
      sCodigo := '0' + sCodigo;
    if not CodigoFacturaeFormaPagoValido(sCodigo) then
      raise EValidacionBBDD.CreateFmt(SErrorCodigoFacturaeFormaPago,
        [oCampo.AsString]);
    oCampo.AsString := sCodigo;
  end;
end;

// FZ-ISSUE-2163: se guardaban plazos y días negativos, y un anticipo
// mayor de 100 se cambiaba a 100 sin decirlo.
procedure TdmFormasdePago.ValidarPlazos(ADatos: TDataSet);
var
  dAnticipo: Double;
begin
  if (ADatos.FieldByName('N_PLAZOS_FORMA_PAGO_FP').AsInteger < 0) or
     (ADatos.FieldByName(
       'N_DIAS_ENTRE_PLAZOS_FORMA_PAGO_FP').AsInteger < 0) then
    raise EValidacionBBDD.Create(SErrorFormaPagoPlazosNegativos);
  dAnticipo := ADatos.FieldByName(
    'PORCENTAJE_ANTICIPO_FORMA_PAGO_FP').AsFloat;
  if (dAnticipo < 0) or (dAnticipo > 100) then
    raise EValidacionBBDD.Create(SErrorFormaPagoAnticipo);
end;

procedure TdmFormasdePago.unqryTablaGBeforePost(DataSet: TDataSet);
begin
  inherited;
  if Trim(DataSet.FieldByName('DESCRIPCION_FORMA_PAGO_FP').AsString) = '' then
    raise ECampoObligatorioBBDD.Create('DESCRIPCION_FORMA_PAGO_FP',
      Format(SErrorBBDDCampoObligatorio, [SEtiquetaNombreFormaPago]));
  ValidarPlazos(DataSet);
  NormalizarCodigoFacturaeFormaPago(DataSet);
  GetCodigoAutoFormasdePago;
end;

procedure TdmFormasdePago.unqryTablaGBeforeDelete(DataSet: TDataSet);
begin
  if ExisteFila('SELECT 1 FROM fza_compras_sesiones ' +
    'WHERE FORMA_PAGO_SES = :C',
    [DataSet.FieldByName('CODIGO_FP_FP').AsString]) then
    raise EValidacionBBDD.Create(SFormaPagoEnSesiones);
end;

initialization
  RegistrarDataModule(TdmFormasdePago);
  ForceReferenceToClass(TdmFormasdePago);
end.
