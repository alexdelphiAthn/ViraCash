{******************************************************************************}
{                                                                              }
{  Modulo:       inLibArqueoPersistencia                                       }
{    Tipo:       Libreria                                                      }
{ Version:       1.1.0                                                         }
{   Fecha:       01/08/2026                                                    }
{                                                                              }
{  Descripcion:                                                                }
{    Puerto y caso de uso para grabar un arqueo de caja completo.              }
{******************************************************************************}
unit inLibArqueoPersistencia;

interface

uses
  inLibArqueo, inLibPermisosIntf;

type
  TModoCambioArqueoVenta = (mcavSubsanacion, mcavDiferencias,
    mcavSustitutiva);
  TArqueoRecuentoLinea = record
    CodigoFP: string;
    Descripcion: string;
    EsCajon: string;
    Sistema: Currency;
    Recuento: Currency;
    Diferencia: Currency;
  end;
  IArqueoPersistencia = interface
    ['{4952397E-BE51-44AB-A25F-0C773488941B}']
    function GrabarArqueo(
      const AArqueo: TArqueoCaja;
      const ALineasRecuento: TArray<TArqueoRecuentoLinea>;
      ATotalRecuento, ADiferenciaTotal, AEfectivoDejado,
      AImporteRetirada: Currency;
      const AConceptoRetirada, ADesgloseBilletes, AObservaciones,
      ACodigoEmpleado, AUsuario: string): string;
  end;
  TArqueoPersistencia = class
  public
    class procedure GrabarArqueo(
      const APersistencia: IArqueoPersistencia;
      const AArqueo: TArqueoCaja;
      const ALineasRecuento: TArray<TArqueoRecuentoLinea>;
      ATotalRecuento, ADiferenciaTotal, AEfectivoDejado,
      AImporteRetirada: Currency;
      const AConceptoRetirada, ADesgloseBilletes, AObservaciones,
      ACodigoEmpleado, AUsuario: string);
  end;

function CambiaDineroArqueoVenta(AOriginal, ANuevo: Currency;
  AModo: TModoCambioArqueoVenta): Boolean;
function EsRootParaCambiarArqueo(
  const APermisos: IPermisosAplicacion): Boolean;

implementation

uses
  inLibMsgCaja;

function CambiaDineroArqueoVenta(AOriginal, ANuevo: Currency;
  AModo: TModoCambioArqueoVenta): Boolean;
begin
  if AModo = mcavDiferencias then
    // La diferencia pertenece a una operación nueva del turno actual.
    Result := False
  else if AModo = mcavSustitutiva then
    // FZ-ISSUE-1102: la sustitutiva anula todo el ticket original, también
    // su cobro, aunque el total no cambie (otra forma de pago, otro turno).
    // El arqueo cerrado que lo contaba deja de cuadrar.
    Result := True
  else
    Result := ANuevo <> AOriginal;
end;

function EsRootParaCambiarArqueo(
  const APermisos: IPermisosAplicacion): Boolean;
var
  rPermiso: TResultadoPermiso;
begin
  Result := False;
  if Assigned(APermisos) and APermisos.Disponible then
  begin
    rPermiso := APermisos.Evaluar(PERMISO_CAJA_BUSCAR_SUBSANAR, paDenegar);
    Result := rPermiso.Permitido and (rPermiso.Origen = opAdministrador);
  end;
end;

class procedure TArqueoPersistencia.GrabarArqueo(
  const APersistencia: IArqueoPersistencia;
  const AArqueo: TArqueoCaja;
  const ALineasRecuento: TArray<TArqueoRecuentoLinea>;
  ATotalRecuento, ADiferenciaTotal, AEfectivoDejado,
  AImporteRetirada: Currency;
  const AConceptoRetirada, ADesgloseBilletes, AObservaciones,
  ACodigoEmpleado, AUsuario: string);
begin
  if APersistencia <> nil then
    APersistencia.GrabarArqueo(
      AArqueo,
      ALineasRecuento,
      ATotalRecuento,
      ADiferenciaTotal,
      AEfectivoDejado,
      AImporteRetirada,
      AConceptoRetirada,
      ADesgloseBilletes,
      AObservaciones,
      ACodigoEmpleado,
      AUsuario);
end;

end.
