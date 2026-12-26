{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataEfectosCompraGeneracion                                }
{    Tipo:       Repositorio UniDAC                                            }
{ Versión:       1.0.0                                                         }
{   Fecha:       25/12/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Genera los efectos de pago de una factura de compra cerrada y les pone    }
{    los datos bancarios. Lo usan la ficha de la factura y la recibida que     }
{    deja una factura entre empresas (FZ-ISSUE-2247).                          }
{******************************************************************************}
unit UniDataEfectosCompraGeneracion;

interface

uses
  Uni;

// Devuelve los efectos creados. Lanza el error del procedimiento, por
// ejemplo si la forma de pago no tiene un tipo de efecto activo.
function GenerarEfectosFacturaCompraUniDAC(
  AConexion: TUniConnection;
  const ASerie, ANumero, AUsuario, ACodigoBanco, AIban: string): Integer;

implementation

uses
  System.SysUtils,
  Data.DB;

const
  SQL_BANCOS_EFECTOS =
    'UPDATE fza_efectos_compra E LEFT JOIN fza_proveedores P ' +
    'ON P.CODIGO_PRV_PRV = E.CODIGO_PRV_EFEC ' +
    'SET E.CODIGO_EMPBAN_EFEC = IF(:banco <> '''', :banco, ' +
    'E.CODIGO_EMPBAN_EFEC), ' +
    'E.IBAN_EMP_EFEC = IF(:banco <> '''', :iban, E.IBAN_EMP_EFEC), ' +
    'E.IBAN_EFEC = COALESCE(NULLIF(TRIM(E.IBAN_EFEC), ''''), ' +
    'NULLIF(UPPER(REPLACE(TRIM(P.IBAN_PRV), '' '', '''')), '''')) ' +
    'WHERE E.SERIE_FACC_EFEC = :serie ' +
    'AND E.NUMERO_FACC_EFEC = :numero';
  SQL_CUENTA_EFECTOS =
    'UPDATE fza_efectos_compra SET ' +
    'ENTIDAD_EFEC = SUBSTRING(IBAN_EFEC, 5, 4), ' +
    'OFICINA_EFEC = SUBSTRING(IBAN_EFEC, 9, 4), ' +
    'DIGITO_CONTROL_EFEC = SUBSTRING(IBAN_EFEC, 13, 2), ' +
    'CUENTA_EFEC = SUBSTRING(IBAN_EFEC, 15, 10) ' +
    'WHERE SERIE_FACC_EFEC = :serie AND NUMERO_FACC_EFEC = :numero ' +
    'AND IBAN_EFEC REGEXP ''^ES[0-9]{22}$''';

procedure CompletarDatosBancarios(
  AConexion: TUniConnection;
  const ASerie, ANumero, ACodigoBanco, AIban: string);
var
  oConsulta: TUniQuery;
begin
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := AConexion;
    oConsulta.SQL.Text := SQL_BANCOS_EFECTOS;
    oConsulta.ParamByName('banco').AsString := ACodigoBanco;
    oConsulta.ParamByName('iban').AsString := AIban;
    oConsulta.ParamByName('serie').AsString := ASerie;
    oConsulta.ParamByName('numero').AsString := ANumero;
    oConsulta.ExecSQL;
    oConsulta.SQL.Text := SQL_CUENTA_EFECTOS;
    oConsulta.ParamByName('serie').AsString := ASerie;
    oConsulta.ParamByName('numero').AsString := ANumero;
    oConsulta.ExecSQL;
  finally
    FreeAndNil(oConsulta);
  end;
end;

function EjecutarGeneracion(
  AConexion: TUniConnection;
  const ASerie, ANumero, AUsuario: string): Integer;
var
  oProcedimiento: TUniStoredProc;
begin
  oProcedimiento := TUniStoredProc.Create(nil);
  try
    oProcedimiento.Connection := AConexion;
    oProcedimiento.StoredProcName := 'PRC_EFEC_GENERAR_DESDE_FACTURA';
    oProcedimiento.Params.Clear;
    oProcedimiento.Params.CreateParam(ftString, 'p_SERIE', ptInput);
    oProcedimiento.Params.CreateParam(ftString, 'p_NUMERO', ptInput);
    oProcedimiento.Params.CreateParam(ftString, 'p_USUARIO', ptInput);
    oProcedimiento.Params.CreateParam(ftInteger, 'p_RESULTADO', ptOutput);
    oProcedimiento.ParamByName('p_SERIE').AsString := ASerie;
    oProcedimiento.ParamByName('p_NUMERO').AsString := ANumero;
    oProcedimiento.ParamByName('p_USUARIO').AsString := AUsuario;
    oProcedimiento.ExecProc;
    Result := oProcedimiento.ParamByName('p_RESULTADO').AsInteger;
  finally
    FreeAndNil(oProcedimiento);
  end;
end;

function GenerarEfectosFacturaCompraUniDAC(
  AConexion: TUniConnection;
  const ASerie, ANumero, AUsuario, ACodigoBanco, AIban: string): Integer;
var
  bPropia: Boolean;
begin
  bPropia := not AConexion.InTransaction;
  if bPropia then
    AConexion.StartTransaction;
  try
    Result := EjecutarGeneracion(AConexion, ASerie, ANumero, AUsuario);
    if Result > 0 then
      CompletarDatosBancarios(AConexion, ASerie, ANumero, ACodigoBanco,
        AIban);
    if bPropia then
      AConexion.Commit;
  except
    if bPropia and AConexion.InTransaction then
      AConexion.Rollback;
    raise;
  end;
end;

end.
