{******************************************************************************}
{                                                                              }
{  Módulo:       inLibTraduccionesFastReport                                   }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       31/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Adapta las etiquetas de idioma de ViraCash a los recursos de FastReport.  }
{******************************************************************************}
unit inLibTraduccionesFastReport;

interface

procedure AplicarIdiomaFastReport(const AIdioma: string);
function ResolverIdiomaFastReport(const AIdioma: string): string;

implementation

uses
  System.SysUtils, frResources, frLanguageCatalon, frLanguageEnglish,
  frLanguageSpanish, frLanguageChinese, frLanguageItalian, inLibMsgComun;

// Los paquetes de FastReport dejan en inglés casi todo lo de firmar el PDF
// (FZ-ISSUE-2484).
procedure CompletarTextosFirma;

  procedure Poner(const AClave, ATexto: string);
  begin
    frStringResources.AddOrSet(AClave, ATexto);
  end;

begin
  frStringResources.BeginUpdate;
  try
    Poner('8716', SPdfFirmaTitulo);
    Poner('8717', SPdfFirmaDigital);
    Poner('8718', SPdfFirmaDocumento);
    Poner('8719', SPdfFirmaLugar);
    Poner('8720', SPdfFirmaMotivo);
    Poner('8721', SPdfFirmaContacto);
    Poner('8722', SPdfFirmaCertificado);
    Poner('8723', SPdfFirmaArchivo);
    Poner('8724', SPdfFirmaContrasena);
    Poner('8725', SPdfFirmaGuardarContrasena);
    Poner('8726', SPdfFirmaAvisoContrasena);
    Poner('8727', SPdfFirmaInformacion);
    Poner('8728', SPdfFirmaDescripcion);
    Poner('8729', SPdfFirmaRellenar);
    Poner('8731', SPdfFirmaBotonPropiedades);
    Poner('8732', SPdfFirmaBotonCertificado);
    Poner('8740', SPdfFirmaPropiedades);
    Poner('8741', SPdfFirmaFormato);
    Poner('8742', SPdfFirmaMetodo);
    Poner('8743', SPdfFirmaSeparada);
    Poner('8744', SPdfFirmaCadena);
    Poner('8750', SPdfFirmaElegir);
    Poner('8751', SPdfFirmaAlmacen);
    Poner('8752', SPdfFirmaArchivoPfx);
    Poner('8753', SPdfFirmaContrasena);
    Poner('8754', SPdfFirmaSinMayusculas);
    Poner('8755', SPdfFirmaTitular);
    Poner('8756', SPdfFirmaEmisor);
    Poner('8757', SPdfFirmaCaducados);
    Poner('8758', SPdfFirmaSoloGost);
    Poner('8760', SPdfFirmaVentana);
    Poner('8761', SPdfFirmaMetodoFirma);
    Poner('8762', SPdfFirmaSelloTiempo);
    Poner('8763', SPdfFirmaBotonVentana);
    Poner('sdSignature', SPdfFirmaApartadoFirma);
    Poner('sdCertificate', SPdfFirmaApartadoCertificado);
    Poner('sdFormat', SPdfFirmaFormato);
    Poner('sdMethod', SPdfFirmaMetodo);
    Poner('sdDetached', SPdfFirmaSeparada);
    Poner('sdAttached', SPdfFirmaIncluida);
    Poner('sdChain', SPdfFirmaCadena);
    Poner('cdCertificateNotAssigned', SPdfFirmaSinCertificado);
    Poner('cdCertificatesFound', SPdfFirmaEncontrados);
    Poner('cdSelfSigned', SPdfFirmaAutofirmado);
    Poner('cdValidity', SPdfFirmaValidez);
    Poner('Input', SPdfFirmaAnadir);
    Poner('SignatureObjectName', SPdfFirmaNombreObjeto);
    Poner('10100', SPdfFirmaErrorVentana);
    Poner('10101', SPdfFirmaGuardarRegistro);
    Poner('10102', SPdfFirmaIgnorarCertificado);
    Poner('ssCertificateNotAssigned', SPdfFirmaErrorSinCertificado);
    Poner('ssCertificateFileNotFound', SPdfFirmaErrorArchivoNoExiste);
    Poner('ssCertificateFileNotSpecified', SPdfFirmaErrorArchivoSinIndicar);
    Poner('ssCertificateNotFound', SPdfFirmaErrorCertificadoNoExiste);
    Poner('ssPFXFileNotFound', SPdfFirmaErrorPfxNoExiste);
    Poner('ssPFXFileNotSpecified', SPdfFirmaErrorPfxSinIndicar);
    Poner('ssWrongPassword', SPdfFirmaErrorContrasena);
    Poner('ssWrongTSAURL', SPdfFirmaErrorTsa);
    Poner('ssCantParseCertificate', SPdfFirmaErrorLeerCertificado);
    Poner('ssInvalidASN1File', SPdfFirmaErrorArchivoNoValido);
    Poner('ssPrepareSignError', SPdfFirmaErrorPreparar);
    Poner('ssSignDigestError', SPdfFirmaErrorCalcular);
    Poner('ssNotUnique', SPdfFirmaErrorVarios);
    Poner('ssCryptSignMessageFailed', SPdfFirmaErrorFirmar);
    Poner('ssFastReportEngineRequireCADES_BES', SPdfFirmaErrorFormato);
    Poner('ssFastReportEngineRequireCertInPFX', SPdfFirmaErrorMetodoPfx);
  finally
    frStringResources.EndUpdate;
  end;
end;

function CodigoBaseIdioma(const AIdioma: string): string;
var
  PosicionGuion: Integer;
begin
  Result := LowerCase(Trim(AIdioma));
  Result := StringReplace(Result, '_', '-', [rfReplaceAll]);
  PosicionGuion := Pos('-', Result);
  if PosicionGuion > 0 then
    Result := Copy(Result, 1, PosicionGuion - 1);
end;

function ResolverIdiomaFastReport(const AIdioma: string): string;
var
  CodigoIdioma: string;
begin
  CodigoIdioma := CodigoBaseIdioma(AIdioma);
  Result := 'Spanish';
  // FastReport denomina internamente "Catalon" al paquete catalán.
  if CodigoIdioma = 'ca' then
    Result := 'Catalon'
  else if CodigoIdioma = 'en' then
    Result := 'English'
  else if CodigoIdioma = 'zh' then
    Result := 'Chinese'
  else if CodigoIdioma = 'it' then
    Result := 'Italian';
end;

procedure AplicarIdiomaFastReport(const AIdioma: string);
var
  IdiomaFastReport: string;
begin
  IdiomaFastReport := ResolverIdiomaFastReport(AIdioma);
  // Evita conservar literales del usuario anterior si cambia el idioma.
  if not SameText(frStringResources.Language, 'English') then
    frStringResources.Language := 'English';
  frStringResources.Language := IdiomaFastReport;
  if not SameText(IdiomaFastReport, 'English') then
    CompletarTextosFirma;
end;

end.
