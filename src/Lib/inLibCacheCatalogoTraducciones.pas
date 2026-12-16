unit inLibCacheCatalogoTraducciones;

interface

uses
  inLibTraduccionesPersistenciaIntf;

function RutaCacheCatalogoTraducciones(
  const AIdioma, AIdiomaBase: string): string;
function LeerCacheCatalogoTraducciones(const ARuta, AHuella: string;
  out ACatalogo: TCatalogoTraducciones): Boolean;
procedure GuardarCacheCatalogoTraducciones(const ARuta, AHuella: string;
  const ACatalogo: TCatalogoTraducciones);

implementation

uses
  Winapi.Windows, System.SysUtils, System.IOUtils, System.JSON, System.Hash,
  System.Generics.Collections;

const
  VERSION_CACHE = '1';
  MAX_BYTES_CACHE = 32 * 1024 * 1024;

function RutaCacheCatalogoTraducciones(
  const AIdioma, AIdiomaBase: string): string;
var
  sLocal: string;
begin
  Result := '';
  sLocal := GetEnvironmentVariable('LOCALAPPDATA');
  if sLocal <> '' then
    Result := TPath.Combine(TPath.Combine(sLocal,
      'viracash\cache-traducciones'), THashSHA2.GetHashString(
      LowerCase(AIdioma) + #0 + LowerCase(AIdiomaBase)) + '.json');
end;

function LeerPar(ALista: TJSONArray; AIndice: Integer;
  out APrimero, ASegundo: string): Boolean;
var
  oPar: TJSONArray;
begin
  Result := False;
  if ALista.Items[AIndice] is TJSONArray then
  begin
    oPar := TJSONArray(ALista.Items[AIndice]);
    if (oPar.Count = 2) and (oPar.Items[0] is TJSONString) and
       (oPar.Items[1] is TJSONString) then
    begin
      APrimero := oPar.Items[0].Value;
      ASegundo := oPar.Items[1].Value;
      Result := True;
    end;
  end;
end;

function LeerCatalogo(AObjeto: TJSONObject;
  out ACatalogo: TCatalogoTraducciones): Boolean;
var
  oTextos, oInformes: TJSONArray;
  i: Integer;
begin
  Result := AObjeto.TryGetValue<TJSONArray>('textos', oTextos) and
    AObjeto.TryGetValue<TJSONArray>('informes', oInformes);
  if Result then
  begin
    SetLength(ACatalogo.Textos, oTextos.Count);
    SetLength(ACatalogo.TextosInforme, oInformes.Count);
    i := 0;
    while Result and (i < oTextos.Count) do
    begin
      Result := LeerPar(oTextos, i, ACatalogo.Textos[i].Clave,
        ACatalogo.Textos[i].Texto);
      Inc(i);
    end;
    i := 0;
    while Result and (i < oInformes.Count) do
    begin
      Result := LeerPar(oInformes, i, ACatalogo.TextosInforme[i].TextoBase,
        ACatalogo.TextosInforme[i].TextoIdioma);
      Inc(i);
    end;
  end;
end;

function LeerCacheCatalogoTraducciones(const ARuta, AHuella: string;
  out ACatalogo: TCatalogoTraducciones): Boolean;
var
  oRaiz: TJSONValue;
  oCatalogo: TJSONObject;
  sVersion, sHuella, sIntegridad: string;
begin
  Result := False;
  ACatalogo := Default(TCatalogoTraducciones);
  if (ARuta <> '') and (AHuella <> '') and TFile.Exists(ARuta) and
     (TFile.GetSize(ARuta) <= MAX_BYTES_CACHE) then
  begin
    oRaiz := TJSONObject.ParseJSONValue(
      TFile.ReadAllText(ARuta, TEncoding.UTF8));
    try
      if (oRaiz is TJSONObject) and
         oRaiz.TryGetValue<string>('version', sVersion) and
         (sVersion = VERSION_CACHE) and
         oRaiz.TryGetValue<string>('huella', sHuella) and
         (sHuella = AHuella) and
         oRaiz.TryGetValue<TJSONObject>('catalogo', oCatalogo) and
         oRaiz.TryGetValue<string>('integridad', sIntegridad) and
         (THashSHA2.GetHashString(oCatalogo.ToJSON) = sIntegridad) then
        Result := LeerCatalogo(oCatalogo, ACatalogo);
    finally
      oRaiz.Free;
    end;
  end;
  if not Result then
    ACatalogo := Default(TCatalogoTraducciones);
end;

procedure AgregarPar(ALista: TJSONArray; const APrimero, ASegundo: string);
var
  oPar: TJSONArray;
begin
  oPar := TJSONArray.Create;
  ALista.AddElement(oPar);
  oPar.Add(APrimero);
  oPar.Add(ASegundo);
end;

procedure GuardarCacheCatalogoTraducciones(const ARuta, AHuella: string;
  const ACatalogo: TCatalogoTraducciones);
var
  oRaiz, oCatalogo: TJSONObject;
  oTextos, oInformes: TJSONArray;
  oTexto: TEntradaCatalogoTraduccion;
  oInforme: TEntradaInformeTraduccion;
  sCarpeta, sTemporal: string;
begin
  if (ARuta <> '') and (AHuella <> '') then
  begin
    sCarpeta := ExtractFileDir(ARuta);
    TDirectory.CreateDirectory(sCarpeta);
    sTemporal := TPath.Combine(sCarpeta, TPath.GetRandomFileName);
    oRaiz := TJSONObject.Create;
    try
      oRaiz.AddPair('version', VERSION_CACHE);
      oRaiz.AddPair('huella', AHuella);
      oCatalogo := TJSONObject.Create;
      oRaiz.AddPair('catalogo', oCatalogo);
      oTextos := TJSONArray.Create;
      oCatalogo.AddPair('textos', oTextos);
      for oTexto in ACatalogo.Textos do
        AgregarPar(oTextos, oTexto.Clave, oTexto.Texto);
      oInformes := TJSONArray.Create;
      oCatalogo.AddPair('informes', oInformes);
      for oInforme in ACatalogo.TextosInforme do
        AgregarPar(oInformes, oInforme.TextoBase, oInforme.TextoIdioma);
      oRaiz.AddPair('integridad', THashSHA2.GetHashString(oCatalogo.ToJSON));
      TFile.WriteAllText(sTemporal, oRaiz.ToJSON, TEncoding.UTF8);
      if not MoveFileEx(PChar(sTemporal), PChar(ARuta),
        MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
        RaiseLastOSError;
    finally
      oRaiz.Free;
      if TFile.Exists(sTemporal) then
        TFile.Delete(sTemporal);
    end;
  end;
end;

end.
