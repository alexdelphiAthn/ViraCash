{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataCajaArqueosHist                                        }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       26/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module del histórico de arqueos de caja.                             }
{    Contenedor de consultas sobre fza_caja_arqueos para el histórico.         }
{******************************************************************************}
unit UniDataCajaArqueosHist;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, UniDataGen, Data.DB, MemDS, DBAccess, Uni,
  inLibUser, UniDataConn;

type
  TdmCajaArqueosHist = class(TdmBase)
    unqryRecuento: TUniQuery;
    dsRecuento: TDataSource;
    procedure AntesDeReabrir(DataSet: TDataSet);
    procedure DespuesDeReabrir(DataSet: TDataSet);
  private
    FMotivo, FCierre: string;
    procedure GuardarReapertura(ACierre: TDataSet; const AMotivo: string);
  public
    procedure AsignarMaestroCabecera(ADataSource: TDataSource); override;
    procedure AbrirDetalles; override;
    procedure SolicitarReapertura(const AMotivo: string);
    // Últimas reaperturas de la caja del cierre, una por línea.
    function TextoReaperturas(ACierre: TDataSet): string;
  end;

implementation

uses
  inLibErroresBBDD, inLibMsgCaja, UniDataArqueoPersistencia;

const
  // Ancho de MOTIVO_ARQREA.
  LONGITUD_MOTIVO_REAPERTURA = 500;

resourcestring
  SSoloUltimoCierre =
    'Solo se puede reabrir el último cierre de esta caja. Actualice la lista.';
  SMotivoReapertura = 'Indique el motivo de la reapertura del cierre.';


{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

procedure TdmCajaArqueosHist.SolicitarReapertura(const AMotivo: string);
begin
  FMotivo := Trim(AMotivo);
  if FMotivo = '' then
    raise EValidacionBBDD.Create(SMotivoReapertura);
  FCierre := unqryTablaG.FieldByName('CODIGO_ARQ').AsString;
end;

procedure TdmCajaArqueosHist.AntesDeReabrir(DataSet: TDataSet);
var
  Consulta: TUniQuery;
  Motivo: string;
begin
  if (FMotivo = '') or
     (FCierre <> DataSet.FieldByName('CODIGO_ARQ').AsString) then
    raise EValidacionBBDD.Create(SMotivoReapertura);
  Motivo := FMotivo;
  FMotivo := '';
  IniciarBorradoTransaccional;
  try
    Consulta := TUniQuery.Create(nil);
    try
      Consulta.Connection := unqryTablaG.Connection;
      Consulta.SQL.Text :=
        'SELECT CODIGO_ARQ FROM fza_caja_arqueos ' +
        'WHERE CODIGO_EMP_ARQ = :EMP AND CODIGO_ALM_ARQ = :ALM ' +
        'AND CODIGO_CAJA_ARQ = :CAJA ORDER BY FECHA_HASTA_ARQ DESC, ' +
        'INSTANTE_ALTA DESC, CODIGO_ARQ DESC LIMIT 1 FOR UPDATE';
      Consulta.ParamByName('EMP').AsString :=
        DataSet.FieldByName('CODIGO_EMP_ARQ').AsString;
      Consulta.ParamByName('ALM').AsString :=
        DataSet.FieldByName('CODIGO_ALM_ARQ').AsString;
      Consulta.ParamByName('CAJA').AsString :=
        DataSet.FieldByName('CODIGO_CAJA_ARQ').AsString;
      Consulta.Open;
      if Consulta.IsEmpty or (Consulta.Fields[0].AsString <> FCierre) then
        raise EValidacionBBDD.Create(SSoloUltimoCierre);
    finally
      Consulta.Free;
    end;
    GuardarReapertura(DataSet, Motivo);
    DesvincularCierre(unqryTablaG.Connection, FCierre);
  except
    RevertirBorradoTransaccional;
    raise;
  end;
end;

// El rastro va en la misma transacción que la reapertura: el registro de
// la aplicación es local y suele estar apagado (FZ-ISSUE-1953).
procedure TdmCajaArqueosHist.GuardarReapertura(ACierre: TDataSet;
  const AMotivo: string);
var
  Consulta: TUniQuery;
begin
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := unqryTablaG.Connection;
    Consulta.SQL.Text :=
      'INSERT INTO fza_caja_arqueos_reaperturas (' +
      '  CODIGO_ARQ_ARQREA, CODIGO_EMP_ARQREA, CODIGO_ALM_ARQREA, ' +
      '  CODIGO_CAJA_ARQREA, DIFERENCIA_ARQREA, MOTIVO_ARQREA, ' +
      '  INSTANTE_ALTA, USUARIO_ALTA) ' +
      'VALUES (:ARQUEO, :EMPRESA, :ALMACEN, :CAJA, :DIFERENCIA, ' +
      '  :MOTIVO, NOW(), :USUARIO)';
    Consulta.ParamByName('ARQUEO').AsString := FCierre;
    Consulta.ParamByName('EMPRESA').AsString :=
      ACierre.FieldByName('CODIGO_EMP_ARQ').AsString;
    Consulta.ParamByName('ALMACEN').AsString :=
      ACierre.FieldByName('CODIGO_ALM_ARQ').AsString;
    Consulta.ParamByName('CAJA').AsString :=
      ACierre.FieldByName('CODIGO_CAJA_ARQ').AsString;
    Consulta.ParamByName('DIFERENCIA').AsCurrency :=
      ACierre.FieldByName('DIFERENCIA_TOTAL_ARQ').AsCurrency;
    Consulta.ParamByName('MOTIVO').AsString :=
      Copy(AMotivo, 1, LONGITUD_MOTIVO_REAPERTURA);
    Consulta.ParamByName('USUARIO').AsString := IdentidadSesion.Usuario;
    Consulta.ExecSQL;
  finally
    FreeAndNil(Consulta);
  end;
end;

procedure TdmCajaArqueosHist.DespuesDeReabrir(DataSet: TDataSet);
begin
  ConfirmarBorradoTransaccional(DataSet);
end;

function TdmCajaArqueosHist.TextoReaperturas(ACierre: TDataSet): string;
var
  Consulta: TUniQuery;
begin
  Result := '';
  Consulta := TUniQuery.Create(nil);
  try
    Consulta.Connection := unqryTablaG.Connection;
    Consulta.SQL.Text :=
      'SELECT CODIGO_ARQ_ARQREA, DIFERENCIA_ARQREA, MOTIVO_ARQREA, ' +
      '       INSTANTE_ALTA, USUARIO_ALTA ' +
      '  FROM fza_caja_arqueos_reaperturas ' +
      ' WHERE CODIGO_EMP_ARQREA = :EMPRESA ' +
      '   AND CODIGO_ALM_ARQREA = :ALMACEN ' +
      '   AND CODIGO_CAJA_ARQREA = :CAJA ' +
      ' ORDER BY ID_ARQREA DESC LIMIT 10';
    Consulta.ParamByName('EMPRESA').AsString :=
      ACierre.FieldByName('CODIGO_EMP_ARQ').AsString;
    Consulta.ParamByName('ALMACEN').AsString :=
      ACierre.FieldByName('CODIGO_ALM_ARQ').AsString;
    Consulta.ParamByName('CAJA').AsString :=
      ACierre.FieldByName('CODIGO_CAJA_ARQ').AsString;
    Consulta.Open;
    while not Consulta.Eof do
    begin
      Result := Result + sLineBreak + Format(SLineaReaperturaCaja, [
        Consulta.FieldByName('INSTANTE_ALTA').AsString,
        Consulta.FieldByName('USUARIO_ALTA').AsString,
        Consulta.FieldByName('CODIGO_ARQ_ARQREA').AsString,
        FormatFloat('#,##0.00 €',
          Consulta.FieldByName('DIFERENCIA_ARQREA').AsCurrency),
        Consulta.FieldByName('MOTIVO_ARQREA').AsString]);
      Consulta.Next;
    end;
  finally
    FreeAndNil(Consulta);
  end;
  if Result <> '' then
    Result := sLineBreak + SReaperturasCaja + Result;
end;

procedure TdmCajaArqueosHist.AsignarMaestroCabecera(
  ADataSource: TDataSource);
begin
  inherited;
  unqryTablaG.OnDeleteError := ErrorBorradoTransaccional;
  unqryRecuento.MasterSource := ADataSource;
end;

procedure TdmCajaArqueosHist.AbrirDetalles;
begin
  inherited;
  if not unqryRecuento.Active then
    unqryRecuento.Open;
end;

initialization
  RegistrarDataModule(TdmCajaArqueosHist);
  ForceReferenceToClass(TdmCajaArqueosHist);
end.
