{******************************************************************************}
{                                                                              }
{  Módulo:       inLibReagpVcl                                                 }
{    Tipo:       Librería (VCL)                                                }
{ Versión:       1.0.0                                                         }
{   Fecha:       10/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Régimen especial de agricultura, ganadería y pesca (REAGP). Con el        }
{    parámetro appUsarReagp apagado, las pantallas no enseñan nada del         }
{    régimen: casillas de la ficha y columnas de las rejillas ligadas a sus    }
{    campos (régimen agrícola de empresa y cliente, IVA agrícola, IRPF con     }
{    impuestos incluidos y activo fijo). Solo se oculta: los datos y los       }
{    cálculos no cambian.                                                      }
{******************************************************************************}
unit inLibReagpVcl;

interface

uses
  System.Classes, inLibParametrosIntf;

const
  PARAMETRO_USAR_REAGP = 'appUsarReagp';

resourcestring
  STituloMateriaPrimaRecogida =
    'Yeti · Materia prima por recogida · %s';
  SActivarRecogidaMateriasPrimas =
    'Active la operativa de recogida de materias primas en Empresas.';
  SPestanaRecogidaMateriaPrima =
    'Recogida de materia prima';
  SBotonRecogidasMateriasPrimas =
    'Recogidas de materias primas';
  SExpedicionMateriasPrimas =
    'Expedición de materias primas';
  SLeerEnvasesMateriasPrimas =
    'Leer envases de materias primas';
  SAjustesRecogidaMateriasPrimas =
    'Empresa %0:s · Temporada %1:s · Patrón Yeti %2:s · ' +
    'Cada recogida usa el lote de campo (ej. P001-20261213) · ' +
    'Etiquetas Code 128 · Edición %3:s · Costes %4:s';

// True si la instalación trabaja con el REAGP.
function ReagpEnUso(const AParametros: IParametrosAplicacion): Boolean;
// True si el campo solo tiene sentido con el REAGP.
function EsCampoReagp(const ACampo: string): Boolean;
// Oculta las casillas y columnas de AFormulario ligadas a campos del REAGP
// y las quita del selector de columnas.
procedure OcultarControlesReagp(AFormulario: TComponent);
function TextoPermisoRecogida(APermitido: Boolean): string;

implementation

uses
  System.SysUtils, cxEdit, cxDBEdit, cxGridCustomTableView,
  cxGridTableView, cxGridDBDataDefinitions, inLibResumenSeleccionesInforme;

type
  TcxCustomEditAcceso = class(TcxCustomEdit);

const
  FRAGMENTOS_CAMPO_REAGP: array[0..7] of string = (
    'REGIMENESPECIALAGRICOLA', 'IVAAGRICOLA', 'IRPF_IMP_INCL',
    'ACTIVO_FIJO', 'ESOPERATIVA_TRUFA_EMP', 'FECHA_RECOGIDA_ALBC',
    'LOTE_CAMPO_ALBC', 'PAIS_ORIGEN_ALBC');

function ReagpEnUso(const AParametros: IParametrosAplicacion): Boolean;
begin
  Result := Assigned(AParametros) and
    AParametros.GetBool(PARAMETRO_USAR_REAGP, False);
end;

function EsCampoReagp(const ACampo: string): Boolean;
var
  sFragmento: string;
  sCampo: string;
begin
  Result := False;
  sCampo := UpperCase(Trim(ACampo));
  // La ficha de artículo también se usa para bienes de inversión del
  // régimen general. El indicador de venta de activo fijo sí es REAGP.
  if sCampo <> 'ESACTIVO_FIJO_ART' then
  begin
    for sFragmento in FRAGMENTOS_CAMPO_REAGP do
      if Pos(sFragmento, sCampo) > 0 then
        Result := True;
  end;
end;

function TextoPermisoRecogida(APermitido: Boolean): string;
begin
  if APermitido then
    Result := SResumenSeleccionesSi
  else
    Result := SResumenSeleccionesNo;
end;

function CampoDeEditor(AEditor: TcxCustomEdit): string;
var
  oEnlace: TcxEditDataBinding;
begin
  Result := '';
  oEnlace := TcxCustomEditAcceso(AEditor).DataBinding;
  if oEnlace is TcxDBEditDataBinding then
    Result := TcxDBEditDataBinding(oEnlace).DataField;
end;

function CampoDeColumna(AColumna: TcxCustomGridTableItem): string;
begin
  Result := '';
  if AColumna.DataBinding is TcxGridItemDBDataBinding then
    Result := TcxGridItemDBDataBinding(AColumna.DataBinding).FieldName;
end;

procedure OcultarControlesReagp(AFormulario: TComponent);
var
  iComponente: Integer;
  oComponente: TComponent;
begin
  if Assigned(AFormulario) then
  begin
    for iComponente := 0 to AFormulario.ComponentCount - 1 do
    begin
      oComponente := AFormulario.Components[iComponente];
      if oComponente is TcxGridColumn then
      begin
        if EsCampoReagp(CampoDeColumna(TcxGridColumn(oComponente))) then
        begin
          TcxGridColumn(oComponente).Visible := False;
          TcxGridColumn(oComponente).VisibleForCustomization := False;
        end;
      end
      else if oComponente is TcxCustomEdit then
      begin
        if EsCampoReagp(CampoDeEditor(TcxCustomEdit(oComponente))) then
          TcxCustomEdit(oComponente).Visible := False;
      end;
    end;
  end;
end;

end.
