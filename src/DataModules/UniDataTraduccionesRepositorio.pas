{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataTraduccionesRepositorio                               }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       04/08/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Adaptadores UniDAC de lectura para las traducciones.                      }
{******************************************************************************}
unit UniDataTraduccionesRepositorio;

interface

uses
  Uni,
  inLibConexionesIntf,
  inLibLogIntf,
  inLibTraduccionesPersistenciaIntf;

type
  TLectorCatalogoTraduccionesUniDAC = class(
    TInterfacedObject,
    ILectorCatalogoTraducciones)
  private
    FConexion: TUniConnection;
    FConexiones: IServicioConexiones;
    FRegistroLog: IRegistroLog;
    function ObtenerConexion(out AEsPropia: Boolean): TUniConnection;
    function CargarDirecto(AConexion: TUniConnection;
      const AIdioma, AIdiomaBase: string): TCatalogoTraducciones;
    function CargarConCache(AConexion: TUniConnection;
      const AIdioma, AIdiomaBase, ARuta, ASqlHuella: string):
      TCatalogoTraducciones;
  public
    constructor Create(AConexion: TUniConnection;
      const ARegistroLog: IRegistroLog = nil); overload;
    constructor Create(
      const AConexiones: IServicioConexiones;
      const ARegistroLog: IRegistroLog = nil); overload;
    function Cargar(
      const AIdioma, AIdiomaBase: string): TCatalogoTraducciones;
  end;

  TLectorIdiomaConfiguradoUniDAC = class(
    TInterfacedObject,
    ILectorIdiomaConfigurado)
  private
    FConexion: TUniConnection;
  public
    constructor Create(AConexion: TUniConnection);
    function Leer(const AUsuario: string): string;
  end;

implementation

uses
  System.SysUtils, System.Diagnostics, System.Generics.Collections,
  inLibCacheCatalogoTraducciones, inLibRegistroLogNulo,
  inLibTraduccionesIntf;

const
  SQL_ACTIVAS = 'WITH activas AS (' +
    ' SELECT IDIOMA_TRAD, CLAVE_TRAD, TEXTO_TRAD FROM fza_traducciones ' +
    ' WHERE ESACTIVO_TRAD = ''S'' AND IDIOMA_TRAD IN (:IDIOMA, :BASE)) ';
  // El español del programa es el original. Las filas es-ES de la tabla
  // (descargadas, sembradas por scripts o sincronizadas con utlTraduc) son
  // una copia que queda anticuada en cuanto una versión corrige un texto:
  // nunca lo tapan (FZ-ISSUE-1846). Solo sirven de base para emparejar los
  // textos de los informes en otros idiomas.
  SQL_SIN_ESPANOL = ' IDIOMA_TRAD <> ''' + IDIOMA_ESPANOL + ''' ';

function SqlHuellaCatalogo(const AProveedor: string): string;
begin
  Result := '';
  if SameText(AProveedor, 'MySQL') then
    // Cuatro sumas de fragmentos SHA-256 evitan el límite de GROUP_CONCAT.
    Result :=
      'SELECT CASE WHEN COUNT(*) = COUNT(firma) THEN ' +
      ' SHA2(CONCAT_WS('':'', COUNT(*), ' +
      ' SUM(CAST(CONV(SUBSTRING(firma, 1,16),16,10) AS DECIMAL(20,0))), ' +
      ' SUM(CAST(CONV(SUBSTRING(firma,17,16),16,10) AS DECIMAL(20,0))), ' +
      ' SUM(CAST(CONV(SUBSTRING(firma,33,16),16,10) AS DECIMAL(20,0))), ' +
      ' SUM(CAST(CONV(SUBSTRING(firma,49,16),16,10) AS DECIMAL(20,0)))),' +
      ' 256) END AS huella ' +
      ' FROM (SELECT SHA2(JSON_ARRAY(IDIOMA_TRAD, CLAVE_TRAD, TEXTO_TRAD),' +
      ' 256) AS firma FROM activas) huellas'
  else if SameText(AProveedor, 'PostgreSQL') then
    Result :=
      'SELECT encode(sha256(convert_to(' +
      ' COALESCE(string_agg(firma, '''' ORDER BY firma), ''''), ''UTF8'')),' +
      ' ''hex'') AS huella FROM (' +
      ' SELECT encode(sha256(convert_to(CAST(json_build_array(' +
      ' IDIOMA_TRAD, CLAVE_TRAD, TEXTO_TRAD) AS text), ''UTF8'')), ''hex'')' +
      ' AS firma FROM activas) huellas';
end;

procedure AbrirConsultaCatalogo(AConsulta: TUniQuery;
  const ASql, AIdioma, AIdiomaBase: string);
begin
  AConsulta.Close;
  AConsulta.SQL.Text := SQL_ACTIVAS + ASql;
  AConsulta.ParamByName('IDIOMA').AsString := AIdioma;
  AConsulta.ParamByName('BASE').AsString := AIdiomaBase;
  AConsulta.Open;
end;

procedure AgregarTexto(
  var ACatalogo: TCatalogoTraducciones;
  const AClave, ATexto: string);
var
  iPosicion: Integer;
begin
  iPosicion := Length(ACatalogo.Textos);
  SetLength(ACatalogo.Textos, iPosicion + 1);
  ACatalogo.Textos[iPosicion].Clave := AClave;
  ACatalogo.Textos[iPosicion].Texto := ATexto;
end;

procedure AgregarTextoInforme(
  var ACatalogo: TCatalogoTraducciones;
  const ATextoBase, ATextoIdioma: string);
var
  iPosicion: Integer;
begin
  iPosicion := Length(ACatalogo.TextosInforme);
  SetLength(ACatalogo.TextosInforme, iPosicion + 1);
  ACatalogo.TextosInforme[iPosicion].TextoBase := ATextoBase;
  ACatalogo.TextosInforme[iPosicion].TextoIdioma := ATextoIdioma;
end;

constructor TLectorCatalogoTraduccionesUniDAC.Create(
  AConexion: TUniConnection; const ARegistroLog: IRegistroLog);
begin
  inherited Create;
  FConexion := AConexion;
  FConexiones := nil;
  FRegistroLog := ARegistroLog;
  if not Assigned(FRegistroLog) then
    FRegistroLog := CrearRegistroLogNulo;
end;

constructor TLectorCatalogoTraduccionesUniDAC.Create(
  const AConexiones: IServicioConexiones; const ARegistroLog: IRegistroLog);
begin
  inherited Create;
  FConexion := nil;
  FConexiones := AConexiones;
  FRegistroLog := ARegistroLog;
  if not Assigned(FRegistroLog) then
    FRegistroLog := CrearRegistroLogNulo;
end;

function TLectorCatalogoTraduccionesUniDAC.ObtenerConexion(
  out AEsPropia: Boolean): TUniConnection;
begin
  AEsPropia := False;
  Result := FConexion;
  if not Assigned(Result) and
     Assigned(FConexiones) and
     FConexiones.Disponible then
  begin
    Result := FConexiones.CrearConexion(nil, uctPrecarga);
    AEsPropia := True;
  end;
end;

function TLectorCatalogoTraduccionesUniDAC.Cargar(
  const AIdioma, AIdiomaBase: string): TCatalogoTraducciones;
var
  bConexionPropia: Boolean;
  oConexion: TUniConnection;
  sRuta, sSqlHuella: string;
  bCargado: Boolean;
begin
  Result := Default(TCatalogoTraducciones);
  // En español no hay nada que leer: los textos son los del programa.
  if not SameText(AIdioma, IDIOMA_ESPANOL) then
  begin
    oConexion := ObtenerConexion(bConexionPropia);
    try
      if Assigned(oConexion) then
      begin
        sRuta := RutaCacheCatalogoTraducciones(AIdioma, AIdiomaBase);
        sSqlHuella := SqlHuellaCatalogo(oConexion.ProviderName);
        bCargado := False;
        if (sRuta <> '') and (sSqlHuella <> '') then
          try
            Result := CargarConCache(oConexion, AIdioma, AIdiomaBase,
              sRuta, sSqlHuella);
            bCargado := True;
          except
            on E: Exception do
              FRegistroLog.RegistrarAviso(
                'No se pudo comprobar la huella de traducciones: ' +
                E.Message);
          end;
        if not bCargado then
          Result := CargarDirecto(oConexion, AIdioma, AIdiomaBase);
      end;
    finally
      if bConexionPropia then
        oConexion.Free;
    end;
  end;
end;

function TLectorCatalogoTraduccionesUniDAC.CargarConCache(
  AConexion: TUniConnection;
  const AIdioma, AIdiomaBase, ARuta, ASqlHuella: string): TCatalogoTraducciones;
const
  SQL_TEXTOS =
    ' UNION ALL SELECT 1, CASE WHEN IDIOMA_TRAD = :BASE THEN 1 ELSE 2 END,' +
    ' CLAVE_TRAD, TEXTO_TRAD, '''' FROM activas WHERE' + SQL_SIN_ESPANOL;
  SQL_INFORMES =
    ' UNION ALL SELECT 2, 0, B.CLAVE_TRAD, B.TEXTO_TRAD, T.TEXTO_TRAD ' +
    ' FROM activas B JOIN activas T ON T.CLAVE_TRAD = B.CLAVE_TRAD ' +
    ' WHERE B.IDIOMA_TRAD = :BASE AND T.IDIOMA_TRAD = :IDIOMA ' +
    ' AND B.CLAVE_TRAD LIKE ''FastReport.%'' ';
var
  oConsulta: TUniQuery;
  oTextos: TList<TEntradaCatalogoTraduccion>;
  oInformes: TList<TEntradaInformeTraduccion>;
  oTexto: TEntradaCatalogoTraduccion;
  oInforme: TEntradaInformeTraduccion;
  sHuella, sConsulta: string;
  bReutilizado: Boolean;
  oCronometro: TStopwatch;
begin
  oCronometro := TStopwatch.StartNew;
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := AConexion;
    AbrirConsultaCatalogo(oConsulta, ASqlHuella, AIdioma, AIdiomaBase);
    sHuella := oConsulta.FieldByName('huella').AsString;
    bReutilizado := False;
    try
      bReutilizado := LeerCacheCatalogoTraducciones(ARuta, sHuella, Result);
    except
      on E: Exception do
        FRegistroLog.RegistrarAviso(
          'No se pudo leer la caché de traducciones: ' + E.Message);
    end;
    if bReutilizado then
      FRegistroLog.RegistrarInformacion(Format(
        'Caché de traducciones reutilizada: idioma=%s, tiempo=%d ms',
        [AIdioma, oCronometro.ElapsedMilliseconds]))
    else
    begin
      // La huella y las dos listas se leen en la misma sentencia. Una edición
      // simultánea no puede etiquetar un catálogo nuevo con una huella vieja.
      sConsulta := 'SELECT 0 AS tipo, 0 AS prioridad, '''' AS clave, (' +
        ASqlHuella + ') AS texto, '''' AS traducido ' + SQL_TEXTOS;
      if not SameText(AIdioma, AIdiomaBase) then
        sConsulta := sConsulta + SQL_INFORMES;
      AbrirConsultaCatalogo(oConsulta,
        sConsulta + ' ORDER BY tipo, prioridad, clave', AIdioma, AIdiomaBase);
      sHuella := oConsulta.FieldByName('texto').AsString;
      oConsulta.Next;
      oTextos := TList<TEntradaCatalogoTraduccion>.Create;
      oInformes := nil;
      try
        oInformes := TList<TEntradaInformeTraduccion>.Create;
        while not oConsulta.Eof do
        begin
          if oConsulta.FieldByName('tipo').AsInteger = 1 then
          begin
            oTexto.Clave := oConsulta.FieldByName('clave').AsString;
            oTexto.Texto := oConsulta.FieldByName('texto').AsString;
            oTextos.Add(oTexto);
          end
          else
          begin
            oInforme.TextoBase := oConsulta.FieldByName('texto').AsString;
            oInforme.TextoIdioma := oConsulta.FieldByName('traducido').AsString;
            oInformes.Add(oInforme);
          end;
          oConsulta.Next;
        end;
        Result.Textos := oTextos.ToArray;
        Result.TextosInforme := oInformes.ToArray;
      finally
        oInformes.Free;
        oTextos.Free;
      end;
      try
        GuardarCacheCatalogoTraducciones(ARuta, sHuella, Result);
      except
        on E: Exception do
          FRegistroLog.RegistrarAviso(
            'No se pudo guardar la caché de traducciones: ' + E.Message);
      end;
      FRegistroLog.RegistrarInformacion(Format(
        'Catálogo de traducciones descargado: idioma=%s, tiempo=%d ms',
        [AIdioma, oCronometro.ElapsedMilliseconds]));
    end;
  finally
    oConsulta.Free;
  end;
end;

function TLectorCatalogoTraduccionesUniDAC.CargarDirecto(
  AConexion: TUniConnection;
  const AIdioma, AIdiomaBase: string): TCatalogoTraducciones;
var
  oConsulta: TUniQuery;
begin
  Result := Default(TCatalogoTraducciones);
  oConsulta := TUniQuery.Create(nil);
  try
    oConsulta.Connection := AConexion;
    oConsulta.SQL.Text :=
      'SELECT CLAVE_TRAD, TEXTO_TRAD ' +
      '  FROM fza_traducciones ' +
      ' WHERE ESACTIVO_TRAD = ''S'' ' +
      '   AND (IDIOMA_TRAD = :IDIOMA ' +
      '        OR IDIOMA_TRAD = :IDIOMA_BASE) ' +
      '   AND' + SQL_SIN_ESPANOL +
      ' ORDER BY CASE WHEN IDIOMA_TRAD = :IDIOMA_BASE ' +
      '               THEN 1 ELSE 2 END';
    oConsulta.ParamByName('IDIOMA').AsString := AIdioma;
    oConsulta.ParamByName('IDIOMA_BASE').AsString := AIdiomaBase;
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      AgregarTexto(
        Result,
        oConsulta.FieldByName('CLAVE_TRAD').AsString,
        oConsulta.FieldByName('TEXTO_TRAD').AsString);
      oConsulta.Next;
    end;
    if not SameText(AIdioma, AIdiomaBase) then
    begin
      oConsulta.Close;
      oConsulta.SQL.Text :=
        'SELECT B.TEXTO_TRAD AS TEXTO_BASE, ' +
        '       T.TEXTO_TRAD AS TEXTO_IDIOMA ' +
        '  FROM fza_traducciones B ' +
        '  JOIN fza_traducciones T ' +
        '    ON T.CLAVE_TRAD = B.CLAVE_TRAD ' +
        '   AND T.IDIOMA_TRAD = :IDIOMA ' +
        '   AND T.ESACTIVO_TRAD = ''S'' ' +
        ' WHERE B.IDIOMA_TRAD = :IDIOMA_BASE ' +
        '   AND B.ESACTIVO_TRAD = ''S'' ' +
        '   AND B.CLAVE_TRAD LIKE ''FastReport.%'' ' +
        ' ORDER BY B.CLAVE_TRAD';
      oConsulta.ParamByName('IDIOMA').AsString := AIdioma;
      oConsulta.ParamByName('IDIOMA_BASE').AsString := AIdiomaBase;
      oConsulta.Open;
      while not oConsulta.Eof do
      begin
        AgregarTextoInforme(
          Result,
          oConsulta.FieldByName('TEXTO_BASE').AsString,
          oConsulta.FieldByName('TEXTO_IDIOMA').AsString);
        oConsulta.Next;
      end;
    end;
  finally
    oConsulta.Free;
  end;
end;

constructor TLectorIdiomaConfiguradoUniDAC.Create(
  AConexion: TUniConnection);
begin
  inherited Create;
  FConexion := AConexion;
end;

function TLectorIdiomaConfiguradoUniDAC.Leer(
  const AUsuario: string): string;
var
  oConsulta: TUniQuery;
begin
  Result := '';
  if Assigned(FConexion) and FConexion.Connected then
  begin
    oConsulta := TUniQuery.Create(nil);
    try
      oConsulta.Connection := FConexion;
      oConsulta.SQL.Text :=
        'SELECT P.VALUE_USUPER ' +
        '  FROM fza_usuarios_perfiles P ' +
        '  LEFT JOIN fza_usuarios U ' +
        '    ON U.USUARIO_USU = :USUARIO ' +
        ' WHERE P.KEY_USUPER = ''frmMtoAppParam'' ' +
        '   AND P.SUBKEY_USUPER = ''appIdioma'' ' +
        '   AND P.USUARIO_GRUPO_USUPER IN ' +
        '       (:USUARIO, U.GRUPO_USU, :TODOS) ' +
        ' ORDER BY CASE P.USUARIO_GRUPO_USUPER ' +
        '            WHEN :USUARIO THEN 1 ' +
        '            WHEN U.GRUPO_USU THEN 2 ' +
        '            ELSE 3 ' +
        '          END ' +
        ' LIMIT 1';
      oConsulta.ParamByName('USUARIO').AsString := AUsuario;
      oConsulta.ParamByName('TODOS').AsString := 'Todos';
      oConsulta.Open;
      if not oConsulta.Eof then
        Result := oConsulta.FieldByName('VALUE_USUPER').AsString;
    finally
      FreeAndNil(oConsulta);
    end;
  end;
end;

end.
