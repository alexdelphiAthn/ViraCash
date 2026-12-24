{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataConsultaCancelable                                     }
{    Tipo:       Módulo de datos                                               }
{ Versión:       1.0.0                                                         }
{   Fecha:       24/12/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Consulta que se abre en segundo plano, con su propia conexión, y se       }
{    puede cancelar sin tocar la sesión principal.                             }
{******************************************************************************}
unit UniDataConsultaCancelable;

interface

uses
  System.Classes, Data.DB, Uni, DBAccess, MemData;

type
  TConsultaCancelableUniDAC = class(TInterfacedObject)
  private
    FConexion: TUniConnection;
    FConsulta: TUniQuery;
    FEnCurso: TUniQuery;
    FCancelada: Integer;
    FAbriendo: Integer;
    FUltimoCorte: UInt64;
    FAntesDeConectar: TNotifyEvent;
    FAlPerderConexion: TConnectionLostEvent;
    procedure AntesDeConectar(Sender: TObject);
    procedure ConexionPerdida(Sender: TObject; Component: TComponent;
      ConnLostCause: TConnLostCause; var RetryMode: TRetryMode);
  protected
    // Dentro de Abrir y ya conectada: para pasos previos a la consulta.
    procedure Preparar; virtual;
    // Abre una consulta que Cancelar puede cortar. No hace nada si ya se
    // ha cancelado.
    procedure AbrirCancelable(AConsulta: TUniQuery);
    property Conexion: TUniConnection read FConexion;
    property Consulta: TUniQuery read FConsulta;
  public
    // Se queda con los dos objetos y los libera.
    constructor Create(AConexion: TUniConnection; AConsulta: TUniQuery);
    destructor Destroy; override;
    procedure Abrir;
    procedure Cancelar;
    function DataSet: TDataSet;
  end;

implementation

constructor TConsultaCancelableUniDAC.Create(AConexion: TUniConnection;
  AConsulta: TUniQuery);
begin
  inherited Create;
  FConexion := AConexion;
  FAntesDeConectar := FConexion.BeforeConnect;
  FConexion.BeforeConnect := AntesDeConectar;
  FConsulta := AConsulta;
end;

destructor TConsultaCancelableUniDAC.Destroy;
begin
  FConsulta.Free;
  FConexion.Free;
  inherited;
end;

// La configuración de la conexión se repite en cada BeforeConnect, con su
// propio manejador de conexión perdida.
procedure TConsultaCancelableUniDAC.AntesDeConectar(Sender: TObject);
begin
  if Assigned(FAntesDeConectar) then
    FAntesDeConectar(Sender);
  FAlPerderConexion := FConexion.OnConnectionLost;
  FConexion.OnConnectionLost := ConexionPerdida;
end;

// Cancelar corta la conexión: sin esto, la reconexión automática repetiría
// la consulta cancelada durante quince segundos.
procedure TConsultaCancelableUniDAC.ConexionPerdida(Sender: TObject;
  Component: TComponent; ConnLostCause: TConnLostCause;
  var RetryMode: TRetryMode);
begin
  if AtomicCmpExchange(FCancelada, 0, 0) <> 0 then
    RetryMode := rmRaise
  else if Assigned(FAlPerderConexion) then
    FAlPerderConexion(Sender, Component, ConnLostCause, RetryMode);
end;

procedure TConsultaCancelableUniDAC.Preparar;
begin
end;

procedure TConsultaCancelableUniDAC.AbrirCancelable(AConsulta: TUniQuery);
begin
  FEnCurso := AConsulta;
  AtomicExchange(FAbriendo, 1);
  try
    if AtomicCmpExchange(FCancelada, 0, 0) = 0 then
    begin
      AConsulta.Open;
      if not AConsulta.UniDirectional then
      begin
        AConsulta.Last;
        AConsulta.First;
      end;
    end;
  finally
    AtomicExchange(FAbriendo, 0);
  end;
end;

procedure TConsultaCancelableUniDAC.Abrir;
begin
  if AtomicCmpExchange(FCancelada, 0, 0) = 0 then
  begin
    FConexion.Connect;
    Preparar;
    AbrirCancelable(FConsulta);
  end;
end;

procedure TConsultaCancelableUniDAC.Cancelar;
var
  iAhora: UInt64;
begin
  AtomicExchange(FCancelada, 1);
  iAhora := TThread.GetTickCount64;
  if (AtomicCmpExchange(FAbriendo, 0, 0) <> 0) and
     ((FUltimoCorte = 0) or (iAhora - FUltimoCorte >= 1000)) then
  begin
    FUltimoCorte := iAhora;
    FEnCurso.BreakExec;
  end;
end;

function TConsultaCancelableUniDAC.DataSet: TDataSet;
begin
  Result := FConsulta;
end;

end.
