unit inLibAyudaConsultoria;

interface

uses
  Winapi.Windows, System.Classes;

procedure AbrirAyudaConsultoria(AHandle: HWND; AOwner: TComponent;
  const ATema: string = '');

implementation

uses
  System.SysUtils, inLibTraducciones, inLibTraduccionesIntf,
  inLibIdiomaConsultoria, inLibMensajesVcl;

procedure AbrirAyudaConsultoria(AHandle: HWND; AOwner: TComponent;
  const ATema: string);
const
  cArchivo = 'Consultoria.chm';
var
  sArchivo, sPagina, sDestino: string;
  oTraducciones: IServicioTraducciones;
begin
  sArchivo := ExtractFilePath(ParamStr(0)) + cArchivo;
  if FileExists(sArchivo) then
  begin
    sPagina := 'es.htm';
    oTraducciones := ResolverServicioTraducciones(AOwner);
    if Assigned(oTraducciones) then
    begin
      if SameText(oTraducciones.Idioma, IDIOMA_CATALAN) then
        sPagina := 'ca.htm'
      else if SameText(oTraducciones.Idioma, IDIOMA_INGLES) then
        sPagina := 'en.htm'
      else if SameText(oTraducciones.Idioma, IDIOMA_CHINO_SIMPLIFICADO) then
        sPagina := 'zh.htm';
    end;
    sDestino := sArchivo + '::/' + sPagina;
    if ATema <> '' then
      sDestino := sDestino + '#' + ATema;
    if HtmlHelp(AHandle, PChar(sDestino), HH_DISPLAY_TOPIC, 0) = 0 then
      ShowMessage_fza(TextoConsultoria(
        'Windows no ha podido abrir la ayuda de Consultoría.'));
  end
  else
    ShowMessage_fza(TextoConsultoria(
      'Falta Consultoria.chm en la carpeta de ViraCash.'));
end;

end.
