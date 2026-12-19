unit inLibCanalesHilo;

interface

uses
  inLibConexionPerfilIntf, inLibConexionesIntf, inLibLogIntf;

function IniciarConsultoriaCanales(const APerfil: TPerfilConexion;
  const AConexiones: IServicioConexiones;
  const ARegistro: IRegistroLog): TObject;

implementation

uses
  System.SysUtils, System.Classes, System.SyncObjs, System.IniFiles,
  System.IOUtils, inLibDir, UniDataCanales;

type
  THiloCanales = class(TThread)
  private
    FParada: TEvent;
    FRegistro: IRegistroLog;
    FConexiones: IServicioConexiones;
    FIntervalo: Integer;
    FEnviar: Boolean;
  protected
    procedure Execute; override;
  public
    constructor Create(const AConexiones: IServicioConexiones;
      const ARegistro: IRegistroLog; AIntervalo: Integer; AEnviar: Boolean);
    destructor Destroy; override;
  end;

constructor THiloCanales.Create(const AConexiones: IServicioConexiones;
  const ARegistro: IRegistroLog; AIntervalo: Integer; AEnviar: Boolean);
begin
  inherited Create(True);
  FConexiones := AConexiones;
  FRegistro := ARegistro;
  FIntervalo := AIntervalo;
  FEnviar := AEnviar;
  FParada := TEvent.Create(nil, True, False, '');
end;

destructor THiloCanales.Destroy;
begin
  Terminate;
  if Assigned(FParada) then
    FParada.SetEvent;
  // TThread espera el fin de Execute antes de soltar el evento.
  inherited;
  FParada.Free;
end;

procedure THiloCanales.Execute;
var
  oSesion: TSesionCanales;
begin
  while not Terminated do
  begin
    try
      oSesion := TSesionCanales.Create(FConexiones, FRegistro, FParada);
      try
        if oSesion.Reservar then
        begin
          FRegistro.RegistrarInformacion('Canales: inicio de sincronización');
          while not Terminated do
          begin
            oSesion.Ciclo(FEnviar);
            FParada.WaitFor(FIntervalo * 1000);
          end;
        end
        else
          FRegistro.RegistrarInformacion('Canales: otro puesto activo');
      finally
        oSesion.Free;
      end;
    except
      on E: Exception do
        FRegistro.RegistrarError('Canales: fallo de sesión ' + E.ClassName);
    end;
    if not Terminated then
      FParada.WaitFor(FIntervalo * 1000);
  end;
  FRegistro.RegistrarInformacion('Canales: hilo detenido');
end;

function IniciarConsultoriaCanales(const APerfil: TPerfilConexion;
  const AConexiones: IServicioConexiones;
  const ARegistro: IRegistroLog): TObject;
var
  sArchivo, sModo: string;
  oIni: TMemIniFile;
  oHilo: THiloCanales;
  iIntervalo: Integer;
begin
  Result := nil;
  try
    if (APerfil.Motor = mbMariaDB) and
       TPath.HasValidFileNameChars(APerfil.Id, False) and
       (APerfil.Id <> '') then
    begin
      sArchivo := GetUserFolder + 'canales\' + APerfil.Id + '.ini';
      if FileExists(sArchivo) then
      begin
        oIni := TMemIniFile.Create(sArchivo, TEncoding.UTF8);
        try
          sModo := oIni.ReadString('canales', 'modo', '');
          iIntervalo := oIni.ReadInteger('canales', 'intervalo', 60);
          if (oIni.ReadString('canales', 'base', '') <> APerfil.BaseDatos)
            or not SameText(oIni.ReadString('canales', 'servidor', ''),
              APerfil.Servidor)
            or (oIni.ReadInteger('canales', 'puerto', 0) <> APerfil.Puerto)
            or ((sModo <> 'catalogo') and (sModo <> 'completo'))
            or (iIntervalo < 5) or (iIntervalo > 3600) then
            raise Exception.Create('Revise perfil, modo e intervalo');
        finally
          oIni.Free;
        end;
        oHilo := THiloCanales.Create(AConexiones, ARegistro, iIntervalo,
          sModo = 'completo');
        try
          oHilo.Start;
          Result := oHilo;
        except
          oHilo.Free;
          raise;
        end;
      end;
    end;
  except
    on E: Exception do
      ARegistro.RegistrarError('Canales: ' + E.Message);
  end;
end;

end.
