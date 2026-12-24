{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataEmpleados                                              }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       03/06/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de empleados (operarios de caja, traspasos y arqueos).        }
{    Mantenimiento de fza_empleados. Independiente de fza_usuarios.            }
{******************************************************************************}
unit UniDataEmpleados;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, UniDataGen, Data.DB, MemDS, DBAccess, Uni,
  UniDataConn;

type
  TdmEmpleados = class(TdmBase)
    procedure unqryTablaGAfterInsert(DataSet: TDataSet);
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
    procedure unqryTablaGBeforeDelete(DataSet: TDataSet);
  private
    { Private declarations }
  public
    { Public declarations }
  end;

implementation

uses
  System.Variants, inLibErroresBBDD, inLibMsgConfiguracion;

resourcestring
  SEtiquetaCodigoEmpleado = 'Código empleado';

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

procedure TdmEmpleados.unqryTablaGAfterInsert(DataSet: TDataSet);
var
  fld: TField;
begin
  inherited;
  // Empleado nuevo activo por defecto: caja, traspasos y arqueos listan solo
  // empleados con ESACTIVO_EMPL = 'S'.
  fld := unqryTablaG.FindField('ESACTIVO_EMPL');
  if (fld <> nil) then
    fld.AsString := 'S';
end;

// Sin código: aviso que nombra el campo, y la pantalla le da el foco
// (FZ-ISSUE-623).
procedure TdmEmpleados.unqryTablaGBeforePost(DataSet: TDataSet);
var
  fld: TField;
begin
  inherited;
  fld := DataSet.FieldByName('CODIGO_EMPL');
  if Trim(fld.AsString) = '' then
  begin
    fld.FocusControl;
    raise ECampoObligatorioBBDD.Create(fld.FieldName,
      Format(SErrorBBDDCampoObligatorio, [SEtiquetaCodigoEmpleado]));
  end;
  // FZ-ISSUE-2192: sin nombre no se identifica en listas ni tickets. Los
  // antiguos que no lo tengan se pueden seguir desactivando.
  fld := DataSet.FieldByName('NOMBRE_EMPL');
  if (Trim(fld.AsString) = '') and ((DataSet.State = dsInsert) or
     (Trim(VarToStr(fld.OldValue)) <> '')) then
  begin
    fld.FocusControl;
    raise ECampoObligatorioBBDD.Create(fld.FieldName,
      Format(SErrorBBDDCampoObligatorio, [SEtiquetaNombreEmpleado]));
  end;
end;

// FZ-ISSUE-2195: al borrarlo se perdía quién hizo sus ventas, y otro
// empleado con el mismo código las heredaba.
procedure TdmEmpleados.unqryTablaGBeforeDelete(DataSet: TDataSet);
const
  SQL_USOS: array[0..7] of string = (
    'SELECT 1 FROM fza_caja_operaciones WHERE CODIGO_EMPLEADO_OPCAJA = :E',
    'SELECT 1 FROM fza_caja_arqueos WHERE CODIGO_EMPLEADO_ARQ = :E',
    'SELECT 1 FROM fza_facturas_lineas WHERE CODIGO_VENDEDOR_FACLIN = :E',
    'SELECT 1 FROM fza_albaranes WHERE CODIGO_VENDEDOR_ALB = :E',
    'SELECT 1 FROM fza_pedidos WHERE CODIGO_VENDEDOR_PED = :E',
    'SELECT 1 FROM fza_traspasos_solicitudes ' +
      'WHERE CODIGO_EMPLEADO_TRSOL = :E',
    'SELECT 1 FROM fza_garantias_lineas WHERE CODIGO_EMPL_GARLIN = :E',
    'SELECT 1 FROM fza_reparaciones_tiempos WHERE CODIGO_EMPL_RCT = :E');
var
  sCodigo: string;
  sSql: string;
begin
  sCodigo := DataSet.FieldByName('CODIGO_EMPL').AsString;
  for sSql in SQL_USOS do
  begin
    if ExisteFila(sSql, [sCodigo]) then
      raise EValidacionBBDD.CreateFmt(SErrorBorrarEmpleadoConOperaciones,
        [sCodigo]);
  end;
end;

initialization
  RegistrarDataModule(TdmEmpleados);
  ForceReferenceToClass(TdmEmpleados);
end.
