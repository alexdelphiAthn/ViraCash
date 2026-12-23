{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataCajaFormasPago                                         }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       21/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de formas de pago de caja.                                    }
{    Mantenimiento de fza_caja_formas_pago para los botones del cobro F12.     }
{******************************************************************************}
unit UniDataCajaFormasPago;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, UniDataGen, Data.DB, MemDS, DBAccess, Uni,
  inLibUser, UniDataConn;

type
  TdmCajaFormasPago = class(TdmBase)
    procedure unqryTablaGAfterInsert(DataSet: TDataSet);
    procedure ProtegerBorrado(DataSet: TDataSet);
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
  private
    procedure ComprobarUso(const ACodigo: string);
    procedure ValidarAtajoCobro(DataSet: TDataSet);
  public
    { Public declarations }
  end;

implementation

{%CLASSGROUP 'Vcl.Controls.TControl'}

uses
  System.StrUtils, System.Variants, cxEdit, inLibMsgCaja, inLibCajaTipos,
  inLibErroresBBDD;

resourcestring
  SFormaUsada = 'La forma de pago %s tiene cobros o arqueos. ' +
    'Puede desactivarla para conservar su historial.';
  SFormaDuplicada = 'Ya existe la forma de pago %s. Elija otro código.';
  SComisionNegativa = 'El porcentaje de comisión debe ser cero o positivo.';

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

procedure TdmCajaFormasPago.unqryTablaGAfterInsert(DataSet: TDataSet);
begin
  inherited;
  DataSet.FieldByName('ESCOMISION_INCL_FORMA_PAGO_CFP').AsString := 'N';
  unqryTablaG.FindField('ESREQ_REFERENCIA_FORMA_PAGO_CFP').AsString := 'N';
  unqryTablaG.FindField('ESCRIPTO_FORMA_PAGO_CFP').AsString         := 'N';
  unqryTablaG.FindField('ESDIVISA_FORMA_PAGO_CFP').AsString         := 'N';
  unqryTablaG.FindField('ESDEVUELVE_CAMBIO_FORMA_PAGO_CFP').AsString := 'S';
  unqryTablaG.FindField('ESABRE_CAJON_FORMA_PAGO_CFP').AsString     := 'N';
  unqryTablaG.FindField('ESACTIVO_FORMA_PAGO_CFP').AsString         := 'S';
  unqryTablaG.FindField('ORDEN_VISUAL_FORMA_PAGO_CFP').AsInteger    := 99;
end;

procedure TdmCajaFormasPago.ComprobarUso(const ACodigo: string);
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := unqryTablaG.Connection;
    Consulta.SQL.Text :=
      'SELECT 1 WHERE EXISTS (SELECT 1 FROM fza_caja_pagos ' +
      'WHERE CODIGO_FP_CFP = :Pago) OR EXISTS ' +
      '(SELECT 1 FROM fza_caja_arqueos_recuento ' +
      'WHERE CODIGO_FP_CFP_ARQR = :Recuento)';
    Consulta.ParamByName('Pago').AsString := ACodigo;
    Consulta.ParamByName('Recuento').AsString := ACodigo;
    Consulta.Open;
    if not Consulta.IsEmpty then
      raise EValidacionBBDD.CreateFmt(SFormaUsada, [ACodigo]);
  finally
    Consulta.Free;
  end;
end;

procedure TdmCajaFormasPago.ProtegerBorrado(DataSet: TDataSet);
begin
  ComprobarUso(DataSet.FieldByName('CODIGO_FP_CFP').AsString);
end;

procedure TdmCajaFormasPago.unqryTablaGBeforePost(DataSet: TDataSet);
var
  Codigo, Anterior: string;
  Consulta: TUniQuery;
begin
  Codigo := Trim(DataSet.FieldByName('CODIGO_FP_CFP').AsString);
  if Codigo = '' then
    raise EValidacionBBDD.Create(SErrorCodigoFormaPagoCajaObligatorio);
  if Trim(DataSet.FieldByName('DESCRIPCION_FORMA_PAGO_CFP').AsString) = '' then
    raise EValidacionBBDD.Create(SErrorDescripcionFormaPagoCajaObligatoria);
  if DataSet.FieldByName('PORCENTAJE_COMISION_FORMA_PAGO_CFP').AsFloat < 0 then
    raise EValidacionBBDD.Create(SComisionNegativa);
  Anterior := VarToStr(DataSet.FieldByName('CODIGO_FP_CFP').OldValue);
  if (DataSet.State = dsInsert) or not SameText(Codigo, Anterior) then
  begin
    if DataSet.State = dsEdit then
      ComprobarUso(Anterior);
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := unqryTablaG.Connection;
      Consulta.SQL.Text := 'SELECT 1 FROM fza_caja_formas_pago ' +
        'WHERE CODIGO_FP_CFP = :Codigo LIMIT 1';
      Consulta.ParamByName('Codigo').AsString := Codigo;
      Consulta.Open;
      if not Consulta.IsEmpty then
        raise EValidacionBBDD.CreateFmt(SFormaDuplicada, [Codigo]);
    finally
      Consulta.Free;
    end;
    DataSet.FieldByName('CODIGO_FP_CFP').AsString := Codigo;
  end;
  ValidarAtajoCobro(DataSet);
  inherited;
end;

procedure TdmCajaFormasPago.ValidarAtajoCobro(DataSet: TDataSet);
var
  CampoAtajo: TField;
  Atajo, Codigo: string;
  Consulta: TUniQuery;
begin
  CampoAtajo := DataSet.FieldByName('ATAJO_COBRO_CFP');
  Atajo := UpperCase(Trim(CampoAtajo.AsString));
  if Atajo = '' then
    CampoAtajo.Clear
  else
  begin
    if not MatchStr(Atajo, ATAJOS_FORMAS_PAGO) then
      raise EcxEditValidationError.Create(SErrorAtajoFormaPagoCajaNoValido);
    Codigo := DataSet.FieldByName('CODIGO_FP_CFP').AsString;
    if SameText(Codigo, 'VALE') then
      raise EcxEditValidationError.Create(SErrorAtajoValeCajaNoPermitido);
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := unqryTablaG.Connection;
      Consulta.SQL.Text :=
        'SELECT DESCRIPCION_FORMA_PAGO_CFP FROM fza_caja_formas_pago ' +
        'WHERE ATAJO_COBRO_CFP = :Atajo AND CODIGO_FP_CFP <> :Codigo';
      Consulta.ParamByName('Atajo').AsString := Atajo;
      Consulta.ParamByName('Codigo').AsString := Codigo;
      Consulta.Open;
      if not Consulta.IsEmpty then
        raise EcxEditValidationError.CreateFmt(
          SErrorAtajoFormaPagoCajaDuplicado,
          [Atajo, Consulta.Fields[0].AsString]);
      CampoAtajo.AsString := Atajo;
    finally
      Consulta.Free;
    end;
  end;
end;

initialization
  RegistrarDataModule(TdmCajaFormasPago);
  ForceReferenceToClass(TdmCajaFormasPago);
end.
