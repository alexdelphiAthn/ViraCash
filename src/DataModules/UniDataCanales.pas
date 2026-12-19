unit UniDataCanales;

interface

uses
  System.SysUtils, System.SyncObjs, Uni, inLibConexionesIntf, inLibLogIntf,
  UniDataCanalesBase;

type
  TSesionCanales = class
  private
    FBD: TUniConnection;
    FRegistro: IRegistroLog;
    FParada: TEvent;
    FBloqueo: Boolean;
    function Procesar(const Id: string): Boolean;
    procedure Revisar(const Id, Seleccion: string);
    procedure Recibir(const Id: string);
    procedure Incidencia(const Paso: string; Error: Exception);
    function Detenido: Boolean;
  public
    constructor Create(const Conexiones: IServicioConexiones;
      const Registro: IRegistroLog; Parada: TEvent);
    destructor Destroy; override;
    function Reservar: Boolean;
    procedure Ciclo(Enviar: Boolean);
  end;

implementation

uses
  System.JSON, System.Math, System.Hash, Data.DB,
  inLibCanalesApi, UniDataCanalesCatalogo, UniDataCanalesPedidos;

const
  ClaveBloqueo = 'CONCAT(''vc.canales.'', SHA1(DATABASE()))';

constructor TSesionCanales.Create(const Conexiones: IServicioConexiones;
  const Registro: IRegistroLog; Parada: TEvent);
begin
  inherited Create;
  FRegistro := Registro;
  FParada := Parada;
  FBD := Conexiones.CrearConexion(nil, uctSegundoPlano);
end;

function TSesionCanales.Detenido: Boolean;
begin
  Result := FParada.WaitFor(0) = wrSignaled;
end;

function TSesionCanales.Reservar: Boolean;
var
  C: TConsultasCanal;
begin
  C := TConsultasCanal.Create;
  try
    C.BD := FBD;
    FBloqueo := Valor(C.Fila('SELECT GET_LOCK(' + ClaveBloqueo +
      ',0) AS RESERVADO', []), 'RESERVADO') = '1';
    Result := FBloqueo;
  finally
    C.Free;
  end;
end;

destructor TSesionCanales.Destroy;
var
  C: TConsultasCanal;
begin
  if FBloqueo and Assigned(FBD) and FBD.Connected then
  begin
    C := TConsultasCanal.Create;
    try
      C.BD := FBD;
      try
        C.Fila('SELECT RELEASE_LOCK(' + ClaveBloqueo + ') AS LIBRE', []);
      except
        on E: Exception do
          FRegistro.RegistrarAviso('Canales: error al liberar sesión');
      end;
    finally
      C.Free;
    end;
  end;
  FBD.Free;
  inherited;
end;

procedure TSesionCanales.Incidencia(const Paso: string; Error: Exception);
var
  Motivo: string;
begin
  Motivo := Error.ClassName;
  if Error is ECanal then
    Motivo := Error.Message;
  FRegistro.RegistrarError('Canales: ' + Paso + ' ' + Motivo);
end;

procedure TSesionCanales.Revisar(const Id, Seleccion: string);
var
  Catalogo: TCatalogoCanal;
begin
  Catalogo := TCatalogoCanal.Create;
  try
    Catalogo.BD := FBD;
    FBD.StartTransaction;
    try
      Catalogo.AbrirCuenta(Id);
      Catalogo.Revisar(Seleccion);
      FBD.Commit;
    except
      on E: Exception do
      begin
        FBD.Rollback;
        Incidencia('selección ' + Seleccion, E);
      end;
    end;
  finally
    Catalogo.Free;
  end;
end;

procedure TSesionCanales.Recibir(const Id: string);
var
  Pedidos: TPedidoCanal;
begin
  Pedidos := TPedidoCanal.Create;
  try
    Pedidos.BD := FBD;
    try
      Pedidos.AbrirCuenta(Id);
      Pedidos.Canal.Parada := FParada;
      Pedidos.Recibir;
    except
      on E: Exception do
        Incidencia('recepción ' + Id, E);
    end;
  finally
    Pedidos.Free;
  end;
end;

function TSesionCanales.Procesar(const Id: string): Boolean;
var
  C, Trabajo: TConsultasCanal;
  R: TJSONValue;
  Llave, Codigo, Estado, Motivo, Operacion, Version: string;
  Espera: Integer;
begin
  C := TConsultasCanal.Create;
  try
    C.BD := FBD;
    Llave := TGUID.NewGuid.ToString.Substring(1, 36).Replace('-', '');
    R := C.Fila('CALL PRU_MARKETPLACES_RECLAMAR(:c,UNHEX(:t),180)',
      [Id, Llave]);
    Result := Assigned(R);
    if Result then
    begin
      Codigo := Valor(R, 'ID_MPCOLA');
      Operacion := Valor(R, 'OPERACION_MPCOLA');
      Version := Valor(R, 'VERSION_RECLAMADA_MPCOLA');
      Espera := Min(3600, 10 shl EnsureRange(
        StrToIntDef(Valor(R, 'INTENTOS_MPCOLA'), 1), 0, 8));
      if Operacion = 'PEDIDO' then
        Trabajo := TPedidoCanal.Create
      else
        Trabajo := TCatalogoCanal.Create;
      try
        Estado := 'HECHO';
        Trabajo.BD := FBD;
        try
          Trabajo.AbrirCuenta(Id);
          Trabajo.Canal.Parada := FParada;
          Trabajo.Canal.Espera := Espera;
          Trabajo.Canal.Operacion := Operacion;
          Trabajo.Canal.Clave := Valor(R, 'CLAVE_MPCOLA');
          Trabajo.Canal.Identificador := THashSHA2.GetHashString(
            Id + ':' + Codigo + ':' + Version);
          if Operacion = 'PEDIDO' then
          begin
            FBD.StartTransaction;
            TPedidoCanal(Trabajo).Importar;
          end
          else
            TCatalogoCanal(Trabajo).Publicar;
        except
          on E: Exception do
          begin
            if FBD.InTransaction then
              FBD.Rollback;
            if (E is ETemporal) or (E is EDatabaseError) then
              Estado := 'REINTENTO'
            else
              Estado := 'ERROR';
            Motivo := E.ClassName;
            if E is ECanal then
              Motivo := Copy(E.Message, 1, 80);
            if Assigned(Trabajo.Canal) then
              Espera := Max(Espera, Trabajo.Canal.Espera);
            Incidencia('trabajo ' + Codigo, E);
          end;
        end;
        // La aceptación y el documento de venta son una sola transacción.
        R := C.Fila('CALL PRU_MARKETPLACES_FINALIZAR(' +
          ':i,UNHEX(:t),:e,:s,:m)', [Codigo, Llave, Estado,
          Espera.ToString, Motivo]);
        if FBD.InTransaction then
        begin
          if Valor(R, 'ACEPTADO') = '1' then
            FBD.Commit
          else
            FBD.Rollback;
        end;
      finally
        if FBD.InTransaction then
          FBD.Rollback;
        Trabajo.Free;
      end;
    end;
  finally
    C.Free;
  end;
end;

procedure TSesionCanales.Ciclo(Enviar: Boolean);
var
  C: TConsultasCanal;
  R, S: TJSONValue;
  Id: string;
  I: Integer;
begin
  C := TConsultasCanal.Create;
  try
    C.BD := FBD;
    Exigir(Valor(C.Fila('SELECT IS_USED_LOCK(' + ClaveBloqueo +
      ')=CONNECTION_ID() AS PROPIA', []), 'PROPIA') = '1', 'SESION_PERDIDA');
    for R in C.Filas('SELECT ID_MPCON FROM fzu_marketplaces_conexiones ' +
      'WHERE ESACTIVA_MPCON=''S'' AND CANAL_MPCON IN ' +
      '(''shopify'',''amazon'',''aliexpress'') ORDER BY ID_MPCON', []) do
    begin
      if Detenido then
        Break;
      Id := Valor(R, 'ID_MPCON');
      for S in C.Filas('SELECT ID_MPSEL FROM fzu_marketplaces_seleccion ' +
        'WHERE ID_MPCON_MPSEL=:c ORDER BY ID_MPSEL', [Id]) do
      begin
        if Detenido then
          Break;
        Revisar(Id, Valor(S, 'ID_MPSEL'));
      end;
      if Enviar and not Detenido then
      begin
        Recibir(Id);
        for I := 1 to 100 do
          if Detenido or not Procesar(Id) then
            Break;
      end;
    end;
  finally
    C.Free;
  end;
end;

end.
