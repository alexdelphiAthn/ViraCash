{******************************************************************************}
{                                                                              }
{  Módulo:       inLibGlobalVar                                                }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Constantes generales de compatibilidad de la aplicación.                  }
{******************************************************************************}
unit inLibGlobalVar;

interface

const
  oAppName = 'ViraCash';
  {$IFDEF VIRACASH_BUILD_QA}
  oVersion = {$I VersionBuildQA.inc};
  {$ELSE}
  oVersion = '1.0.25.202612101956.beta';
  {$ENDIF}
  oAll = 'Todos';

implementation

end.
