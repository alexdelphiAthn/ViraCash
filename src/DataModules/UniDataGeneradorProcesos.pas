{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataGeneradorProcesos                                      }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module del generador de procesos.                                    }
{    Maneja fza_generador_procesos: metadatos, estructura, contenido y         }
{    ejecución de comandos.                                                    }
{******************************************************************************}
unit UniDataGeneradorProcesos;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, UniDataGen, Data.DB, MemDS, DBAccess,
  Uni, inLibUser, UniDataConn, SynEdit;

type
  TdmGeneradorProcesos = class(TdmBase)
    unstrdprcContador: TUniStoredProc;
    unqryMetadatos: TUniQuery;
    dsMetadatos: TDataSource;
    dsEstructura: TDataSource;
    unqryEstructura: TUniQuery;
    dsContenido: TDataSource;
    unqryContenido: TUniQuery;
    unstrdprcRefresh: TUniStoredProc;
    unqryVista: TUniQuery;
    dsVista: TDataSource;
    unqryCommand: TUniQuery;
    procedure unqryTablaGAfterInsert(DataSet: TDataSet);
    procedure DataModuleCreate(Sender: TObject);
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
    procedure unqryTablaGAfterScroll(DataSet: TDataSet);
  private
    FOnNuevoProceso: TNotifyEvent;
    FOnProcesoCambiado: TNotifyEvent;
  public
    // El DM avisa; el form mueve pestanias/foco y refresca el editor
    // (antes el DM tocaba la UI del Mto directamente).
    property OnNuevoProceso: TNotifyEvent
      read FOnNuevoProceso write FOnNuevoProceso;
    property OnProcesoCambiado: TNotifyEvent
      read FOnProcesoCambiado write FOnProcesoCambiado;
    procedure GetCodigoAutoGeneradorProcesos;
    function TieneNombre: Boolean;
    // Hay otro proceso guardado con el mismo nombre.
    function NombreRepetido: Boolean;
    //procedure GetCodigoAutoRetencion;
  end;

implementation

uses
  inLibErroresBBDD, inLibMsgConfiguracion;

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

procedure TdmGeneradorProcesos.unqryTablaGAfterInsert(DataSet: TDataSet);
begin
  inherited;
  unqryTablaG.FindField('CODIGO_GENERADOR_PROCESO_GP').AsString := '0';
  // Foco al editor SQL tras insertar: lo hace el form suscrito.
  if Assigned(FOnNuevoProceso) then
    FOnNuevoProceso(Self);
end;

procedure TdmGeneradorProcesos.unqryTablaGAfterScroll(DataSet: TDataSet);
begin
  inherited;
  if Assigned(FOnProcesoCambiado) then
    FOnProcesoCambiado(Self);
end;

procedure TdmGeneradorProcesos.DataModuleCreate(Sender: TObject);
begin
  inherited;
  unstrdprcContador.Connection := ConexionPrincipal;
  unqryMetadatos.Connection := ConexionPrincipal;
  unqryEstructura.Connection := ConexionPrincipal;
  unqryContenido.Connection := ConexionPrincipal;
  unstrdprcRefresh.Connection := ConexionPrincipal;
  unqryCommand.Connection := ConexionPrincipal;
end;

procedure TdmGeneradorProcesos.GetCodigoAutoGeneradorProcesos;
begin
  if unqryTablaG.FindField('CODIGO_GENERADOR_PROCESO_GP').AsString = '0' then
  begin
    unstrdprcContador.Params.Clear;
    unstrdprcContador.Params.CreateParam(ftString, 'ptipodoc', ptInput);
    unstrdprcContador.Params.CreateParam(ftInteger, 'pcont', ptOutput);
    unstrdprcContador.Params.CreateParam(
      ftInteger, 'pUSUARIO_MODIF', ptInput);
    unstrdprcContador.ParamByName('pUSUARIO_MODIF').AsString :=
      IdentidadSesion.Usuario;
    unstrdprcContador.ParamByName('ptipodoc').AsString := 'GP';
    unstrdprcContador.ExecProc;
    unqryTablaG.FindField('CODIGO_GENERADOR_PROCESO_GP').AsString :=
      unstrdprcContador.ParamByName('pcont').AsString;
  end;
end;

procedure TdmGeneradorProcesos.unqryTablaGBeforePost(DataSet: TDataSet);
begin
  inherited;
  // FZ-ISSUE-2409: sin nombre no hay forma de reconocerlo en la lista.
  if Trim(unqryTablaG.FieldByName(
       'NOMBRE_GENERADOR_PROCESO_GP').AsString) = '' then
    raise ECampoObligatorioBBDD.Create('NOMBRE_GENERADOR_PROCESO_GP',
      SFaltaNombreProceso);
  GetCodigoAutoGeneradorProcesos;
//  DataSet.FieldByName('PROCESO_GENERADOR_PROCESO_GP').AsString :=
//     (GetOwnerForm<TfrmMtoGeneradorProcesos>).SynEdit1.Text;
end;

function TdmGeneradorProcesos.TieneNombre: Boolean;
begin
  Result := Trim(unqryTablaG.FieldByName(
    'NOMBRE_GENERADOR_PROCESO_GP').AsString) <> '';
end;

function TdmGeneradorProcesos.NombreRepetido: Boolean;
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := unqryTablaG.Connection;
    oConsulta.SQL.Text :=
      'SELECT 1 FROM fza_generadorprocesos ' +
      ' WHERE TRIM(NOMBRE_GENERADOR_PROCESO_GP) = :NOMBRE ' +
      '   AND CODIGO_GENERADOR_PROCESO_GP <> :CODIGO LIMIT 1';
    oConsulta.ParamByName('NOMBRE').AsString := Trim(
      unqryTablaG.FieldByName('NOMBRE_GENERADOR_PROCESO_GP').AsString);
    oConsulta.ParamByName('CODIGO').AsString :=
      unqryTablaG.FieldByName('CODIGO_GENERADOR_PROCESO_GP').AsString;
    oConsulta.Open;
    Result := not oConsulta.IsEmpty;
  finally
    FreeAndNil(oConsulta);
  end;
end;

initialization
  RegistrarDataModule(TdmGeneradorProcesos);
  ForceReferenceToClass(TdmGeneradorProcesos);
end.
