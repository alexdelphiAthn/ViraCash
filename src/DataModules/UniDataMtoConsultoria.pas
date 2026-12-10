{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataMtoConsultoria                                         }
{    Tipo:       Data module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       28/11/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Datos de una página de consultoría presentada como mantenimiento          }
{    completo. Configura unqryTablaG con la definición publicada y aplica      }
{    sus comprobaciones antes de guardar. No tiene DFM propio: hereda los      }
{    componentes de TdmBase.                                                   }
{******************************************************************************}
unit UniDataMtoConsultoria;

interface

uses
  System.Classes, System.SysUtils, System.Variants,
  System.Generics.Collections, Data.DB, Uni,
  UniDataGen, UniDataPaginasExtension, inLibPermisosIntf;

type
  TValidarRegistroPagina = procedure(ADatos: TDataSet) of object;

  TdmMtoConsultoria = class(TdmBase)
  private
    FPagina: TPaginaExtension;
    FRepo: TRepositorioPaginas;
    FClaves: TStringList;
    FProtegidos: TStringList;
    FOnValidarRegistro: TValidarRegistroPagina;
    // Una consulta, un origen y una clave cargada por cada detalle.
    FLineas: TArray<TUniQuery>;
    FOrigenesLineas: TArray<TDataSource>;
    FClavesCargadas: TArray<Variant>;
    FProtegidosLineas: TObjectList<TStringList>;
    FEnlaceCabecera: TDataLink;
    FDetallesAbiertos: Boolean;
    FDetallesALaVista: Boolean;
    FAplicandoLineas: Boolean;
    procedure AntesInsertarRegistro(DataSet: TDataSet);
    procedure AntesEditarRegistro(DataSet: TDataSet);
    procedure AntesGuardarRegistro(DataSet: TDataSet);
    procedure ExigirPermisoCambio(const AAccion, AMensaje: string);
    procedure ComprobarReferencias(DataSet: TDataSet);
    procedure CrearLineas;
    procedure CargarLineas(AIndice: Integer; const AClave: Variant);
    function ClaveDeLineas(AIndice: Integer): Variant;
    procedure FijarEnlaceLineas(AIndice: Integer);
    procedure FijarDetallesALaVista(AValor: Boolean);
    procedure AntesCambiarLinea(DataSet: TDataSet);
    procedure NuevaLinea(DataSet: TDataSet);
    procedure AntesGuardarLinea(DataSet: TDataSet);
    procedure DespuesCancelarRegistro(DataSet: TDataSet);
    procedure AntesBorrarRegistro(DataSet: TDataSet);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    // Deja unqryTablaG preparada, sin abrir, para la página indicada.
    procedure Configurar(const APagina: TPaginaExtension;
      const APermisos: IPermisosAplicacion; AVistaPrevia: Boolean = False);
    procedure AbrirDetalles; override;
    procedure AsignarMaestroCabecera(ADataSource: TDataSource); override;
    function UsaCambiosDiferidos: Boolean; override;
    procedure AplicarCambiosDiferidos; override;
    procedure ConfirmarCambiosDiferidos; override;
    procedure RestaurarCambiosDiferidos; override;
    // Trae las líneas del registro actual si las cargadas son de otro.
    // No hace nada mientras haya líneas sin grabar.
    procedure SincronizarLineas;
    function HayLineasPendientes: Boolean;
    function NumeroDetalles: Integer;
    function OrigenLineas(AIndice: Integer): TDataSource;
    // True si el campo es clave de la línea y su valor lo pone el servidor.
    function ClaveAutomaticaLinea(AIndice: Integer;
      const ACampo: string): Boolean;
    // Líneas guardadas del registro actual, entre todos los detalles.
    function ContarLineas: Integer;
    // Las líneas solo se consultan mientras la ficha está a la vista.
    property DetallesALaVista: Boolean read FDetallesALaVista
      write FijarDetallesALaVista;
    // Campo de la clave primaria; vacío si no hay o es compuesta.
    function ClavePrincipal: string;
    function TieneFicha: Boolean;
    function SoloLectura: Boolean;
    function Puede(const AAccion: string): Boolean;
    function PuedeDisenar: Boolean;
    function PuedeReintentarTrabajo: Boolean;
    function ReintentarTrabajo: Boolean;
    property Pagina: TPaginaExtension read FPagina;
    property Repositorio: TRepositorioPaginas read FRepo;
    property OnValidarRegistro: TValidarRegistroPagina
      read FOnValidarRegistro write FOnValidarRegistro;
  end;

implementation

uses
  inLibIdiomaConsultoria, inLibErroresBBDD;

type
  // Avisa al data module de cada cambio de registro o de estado de la
  // cabecera, para que traiga las líneas que le corresponden.
  TEnlaceCabecera = class(TDataLink)
  private
    FDatos: TdmMtoConsultoria;
  protected
    procedure ActiveChanged; override;
    procedure DataSetChanged; override;
    procedure EditingChanged; override;
  end;

procedure TEnlaceCabecera.ActiveChanged;
begin
  FDatos.SincronizarLineas;
end;

procedure TEnlaceCabecera.DataSetChanged;
begin
  FDatos.SincronizarLineas;
end;

procedure TEnlaceCabecera.EditingChanged;
begin
  FDatos.SincronizarLineas;
end;

constructor TdmMtoConsultoria.Create(AOwner: TComponent);
begin
  FClaves := TStringList.Create;
  FProtegidos := TStringList.Create;
  FProtegidosLineas := TObjectList<TStringList>.Create(True);
  FEnlaceCabecera := TEnlaceCabecera.Create;
  TEnlaceCabecera(FEnlaceCabecera).FDatos := Self;
  inherited Create(AOwner);
end;

destructor TdmMtoConsultoria.Destroy;
begin
  FDetallesAbiertos := False;
  FEnlaceCabecera.DataSource := nil;
  inherited;
  FEnlaceCabecera.Free;
  FProtegidosLineas.Free;
  FProtegidos.Free;
  FClaves.Free;
end;

procedure TdmMtoConsultoria.Configurar(const APagina: TPaginaExtension;
  const APermisos: IPermisosAplicacion; AVistaPrevia: Boolean);
begin
  FPagina := APagina;
  // El repositorio vive lo que el data module: la pantalla no es modal.
  FRepo := TRepositorioPaginas.Create(ConexionPrincipal, APermisos,
    IdentidadSesion.Usuario, Self);
  FRepo.PrepararConsulta(FPagina, False, Null, nil, unqryTablaG, FClaves,
    FProtegidos, True, AVistaPrevia);
  unqryTablaG.BeforeInsert := AntesInsertarRegistro;
  unqryTablaG.BeforeEdit := AntesEditarRegistro;
  unqryTablaG.BeforePost := AntesGuardarRegistro;
  unqryTablaG.BeforeDelete := AntesBorrarRegistro;
  CrearLineas;
end;

procedure TdmMtoConsultoria.CrearLineas;
var
  i: Integer;
  oProtegidos: TStringList;
begin
  SetLength(FLineas, Length(FPagina.Detalles));
  SetLength(FOrigenesLineas, Length(FPagina.Detalles));
  SetLength(FClavesCargadas, Length(FPagina.Detalles));
  for i := 0 to High(FLineas) do
  begin
    oProtegidos := TStringList.Create;
    FProtegidosLineas.Add(oProtegidos);
    // Componentes del data module: Grabar y Cancelar los recorren y
    // reciben la conexión propia de la pantalla, como unqryTablaG.
    FLineas[i] := TUniQuery.Create(Self);
    FLineas[i].Connection := unqryTablaG.Connection;
    FRepo.PrepararDetalle(FPagina, FPagina.Detalles[i], FLineas[i],
      oProtegidos);
    if unqryTablaG.ReadOnly then
      FLineas[i].ReadOnly := True;
    FLineas[i].BeforeInsert := AntesCambiarLinea;
    FLineas[i].BeforeEdit := AntesCambiarLinea;
    FLineas[i].BeforeDelete := AntesCambiarLinea;
    FLineas[i].OnNewRecord := NuevaLinea;
    FLineas[i].BeforePost := AntesGuardarLinea;
    FOrigenesLineas[i] := TDataSource.Create(Self);
    FOrigenesLineas[i].DataSet := FLineas[i];
    FClavesCargadas[i] := Null;
  end;
  if Length(FLineas) > 0 then
  begin
    unqryTablaG.AfterCancel := DespuesCancelarRegistro;
    // El registro y sus líneas se borran juntos o no se borra nada.
    unqryTablaG.AfterDelete := ConfirmarBorradoTransaccional;
    unqryTablaG.OnDeleteError := ErrorBorradoTransaccional;
  end;
end;

procedure TdmMtoConsultoria.AbrirDetalles;
var
  i: Integer;
begin
  inherited;
  FRepo.ProtegerCampos(unqryTablaG, FProtegidos);
  // Primera apertura sin registro: vacía, pero deja conocer los campos
  // de las líneas para montar sus rejillas.
  for i := 0 to High(FLineas) do
    if not FLineas[i].Active then
      CargarLineas(i, Null);
  FDetallesAbiertos := True;
  SincronizarLineas;
end;

procedure TdmMtoConsultoria.AsignarMaestroCabecera(ADataSource: TDataSource);
begin
  inherited;
  FEnlaceCabecera.DataSource := ADataSource;
end;

function TdmMtoConsultoria.NumeroDetalles: Integer;
begin
  Result := Length(FLineas);
end;

function TdmMtoConsultoria.OrigenLineas(AIndice: Integer): TDataSource;
begin
  Result := FOrigenesLineas[AIndice];
end;

function TdmMtoConsultoria.ClaveAutomaticaLinea(AIndice: Integer;
  const ACampo: string): Boolean;
var
  oClaves: TStringList;
begin
  oClaves := TStringList.Create;
  try
    oClaves.Delimiter := ';';
    oClaves.StrictDelimiter := True;
    oClaves.DelimitedText := FLineas[AIndice].KeyFields;
    Result := (oClaves.IndexOf(ACampo) >= 0) and
      (FProtegidosLineas[AIndice].IndexOf(ACampo) >= 0);
  finally
    oClaves.Free;
  end;
end;

procedure TdmMtoConsultoria.FijarDetallesALaVista(AValor: Boolean);
begin
  FDetallesALaVista := AValor;
  SincronizarLineas;
end;

function TdmMtoConsultoria.HayLineasPendientes: Boolean;
var
  oLineas: TUniQuery;
begin
  Result := False;
  for oLineas in FLineas do
    if oLineas.Active and ((oLineas.State in dsEditModes) or
       oLineas.UpdatesPending) then
      Result := True;
end;

// Valor del campo del registro actual por el que se buscan las líneas.
// Nulo si no hay registro o aún no se ha guardado.
function TdmMtoConsultoria.ClaveDeLineas(AIndice: Integer): Variant;
begin
  Result := Null;
  if unqryTablaG.Active and (unqryTablaG.State = dsBrowse) and
     not unqryTablaG.IsEmpty then
    Result := unqryTablaG.FieldByName(
      FPagina.Detalles[AIndice].Clave).Value;
end;

procedure TdmMtoConsultoria.CargarLineas(AIndice: Integer;
  const AClave: Variant);
var
  oLineas: TUniQuery;
  oParametro: TParam;
  oEnlace: TField;
begin
  oLineas := FLineas[AIndice];
  oLineas.Close;
  oParametro := oLineas.ParamByName('maestro');
  // El parámetro toma el tipo del campo del registro. Con la clave nula,
  // sin registro guardado, la consulta vuelve vacía.
  oParametro.AssignFieldValue(unqryTablaG.FieldByName(
    FPagina.Detalles[AIndice].Clave), AClave);
  oLineas.Open;
  FRepo.ProtegerCampos(oLineas, FProtegidosLineas[AIndice]);
  // El enlace de una línea nueva se rellena al grabar el registro.
  oEnlace := oLineas.FieldByName(FPagina.Detalles[AIndice].Enlace);
  oEnlace.Required := False;
  FClavesCargadas[AIndice] := AClave;
end;

procedure TdmMtoConsultoria.SincronizarLineas;
var
  i: Integer;
  vClave: Variant;
begin
  if FDetallesAbiertos and FDetallesALaVista and
     not (csDestroying in ComponentState) and unqryTablaG.Active and
     (unqryTablaG.State in [dsBrowse, dsInsert]) and
     not HayLineasPendientes then
    for i := 0 to High(FLineas) do
    begin
      vClave := ClaveDeLineas(i);
      if (not FLineas[i].Active) or
         not VarSameValue(vClave, FClavesCargadas[i]) then
        CargarLineas(i, vClave);
    end;
end;

function TdmMtoConsultoria.ContarLineas: Integer;
var
  i: Integer;
  vClave: Variant;
begin
  Result := 0;
  if FDetallesAbiertos and (unqryTablaG.State = dsBrowse) and
     not HayLineasPendientes then
    for i := 0 to High(FLineas) do
    begin
      vClave := ClaveDeLineas(i);
      if (not FLineas[i].Active) or
         not VarSameValue(vClave, FClavesCargadas[i]) then
        CargarLineas(i, vClave);
      Inc(Result, FLineas[i].RecordCount);
    end;
end;

// Tocar una línea deja el registro en edición: Grabar y Cancelar de la
// pantalla abarcan así también las líneas.
procedure TdmMtoConsultoria.AntesCambiarLinea(DataSet: TDataSet);
begin
  if not FAplicandoLineas then
  begin
    AntesEditarRegistro(unqryTablaG);
    if unqryTablaG.State = dsBrowse then
      unqryTablaG.Edit;
  end;
end;

procedure TdmMtoConsultoria.NuevaLinea(DataSet: TDataSet);
var
  i: Integer;
  oClave: TField;
begin
  FRepo.IniciarAuditoria(DataSet);
  for i := 0 to High(FLineas) do
    if FLineas[i] = DataSet then
    begin
      oClave := unqryTablaG.FieldByName(FPagina.Detalles[i].Clave);
      if not oClave.IsNull then
        DataSet.FieldByName(FPagina.Detalles[i].Enlace).Value :=
          oClave.Value;
    end;
end;

procedure TdmMtoConsultoria.AntesGuardarLinea(DataSet: TDataSet);
begin
  ActualizarAuditoria(DataSet);
end;

// Con el registro ya guardado se conoce su clave, también la que asigna
// el servidor: se copia a las líneas antes de enviarlas.
procedure TdmMtoConsultoria.FijarEnlaceLineas(AIndice: Integer);
var
  oLineas: TUniQuery;
  oEnlace: TField;
  vClave: Variant;
begin
  oLineas := FLineas[AIndice];
  oEnlace := oLineas.FieldByName(FPagina.Detalles[AIndice].Enlace);
  vClave := unqryTablaG.FieldByName(
    FPagina.Detalles[AIndice].Clave).Value;
  oLineas.DisableControls;
  FAplicandoLineas := True;
  try
    oLineas.First;
    while not oLineas.Eof do
    begin
      // Solo las líneas que aún no tienen enlace: las de un alta. Una
      // línea ya enlazada conserva su registro aunque el actual sea otro.
      if oEnlace.IsNull then
      begin
        oLineas.Edit;
        oEnlace.Value := vClave;
        oLineas.Post;
      end;
      oLineas.Next;
    end;
  finally
    FAplicandoLineas := False;
    oLineas.EnableControls;
  end;
end;

function TdmMtoConsultoria.UsaCambiosDiferidos: Boolean;
begin
  Result := Length(FLineas) > 0;
end;

procedure TdmMtoConsultoria.AplicarCambiosDiferidos;
var
  i: Integer;
begin
  for i := 0 to High(FLineas) do
    if FLineas[i].Active and FLineas[i].UpdatesPending then
    begin
      FijarEnlaceLineas(i);
      FLineas[i].ApplyUpdates;
    end;
end;

procedure TdmMtoConsultoria.ConfirmarCambiosDiferidos;
var
  i: Integer;
begin
  for i := 0 to High(FLineas) do
    if FLineas[i].Active then
    begin
      FLineas[i].CommitUpdates;
      // Vuelve a leerlas: trae las claves que haya asignado el servidor.
      CargarLineas(i, ClaveDeLineas(i));
    end;
end;

procedure TdmMtoConsultoria.RestaurarCambiosDiferidos;
var
  oLineas: TUniQuery;
begin
  for oLineas in FLineas do
    if oLineas.Active then
      oLineas.RestoreUpdates;
end;

procedure TdmMtoConsultoria.DespuesCancelarRegistro(DataSet: TDataSet);
var
  oLineas: TUniQuery;
begin
  for oLineas in FLineas do
    if oLineas.Active then
    begin
      oLineas.Cancel;
      oLineas.CancelUpdates;
    end;
  SincronizarLineas;
end;

procedure TdmMtoConsultoria.AntesBorrarRegistro(DataSet: TDataSet);
var
  oDetalle: TDetallePagina;
begin
  ExigirPermisoCambio('borrar', 'Falta el permiso de borrado de la página.');
  FRepo.ExigirVigente(FPagina);
  if Length(FPagina.Detalles) > 0 then
  begin
    IniciarBorradoTransaccional;
    try
      for oDetalle in FPagina.Detalles do
        FRepo.BorrarLineasDetalle(unqryTablaG.Connection, oDetalle,
          DataSet.FieldByName(oDetalle.Clave).Value);
    except
      RevertirBorradoTransaccional;
      raise;
    end;
  end;
end;

function TdmMtoConsultoria.ClavePrincipal: string;
begin
  Result := '';
  if FClaves.Count = 1 then
    Result := FClaves[0];
end;

function TdmMtoConsultoria.TieneFicha: Boolean;
begin
  Result := (FPagina.Clase = 'Pantalla') and (FPagina.Tipo = Tabla) and
    (FClaves.Count > 0);
end;

function TdmMtoConsultoria.SoloLectura: Boolean;
begin
  Result := unqryTablaG.ReadOnly;
end;

function TdmMtoConsultoria.Puede(const AAccion: string): Boolean;
begin
  Result := Assigned(FRepo) and FRepo.Puede(FPagina.ClavePermiso, AAccion);
end;

function TdmMtoConsultoria.PuedeDisenar: Boolean;
begin
  Result := Assigned(FRepo) and FRepo.PuedeDisenar;
end;

function TdmMtoConsultoria.PuedeReintentarTrabajo: Boolean;
begin
  Result := SameText(FPagina.Origen, 'vu_marketplaces_cola') and
    unqryTablaG.Active and not unqryTablaG.IsEmpty and
    Assigned(unqryTablaG.FindField('ESTADO')) and
    Assigned(unqryTablaG.FindField('TRABAJO')) and
    Assigned(unqryTablaG.FindField('CONEXION')) and
    SameText(unqryTablaG.FieldByName('ESTADO').AsString, 'ERROR') and
    Puede('editar');
end;

function TdmMtoConsultoria.ReintentarTrabajo: Boolean;
var
  Q: TUniQuery;
begin
  Result := False;
  if PuedeReintentarTrabajo then
  begin
    Q := TUniQuery.Create(nil);
    try
      Q.Connection := unqryTablaG.Connection;
      Q.SQL.Text := 'CALL PRU_MARKETPLACES_REINTENTAR(:conexion,:trabajo)';
      Q.ParamByName('conexion').AsLargeInt :=
        unqryTablaG.FieldByName('CONEXION').AsLargeInt;
      Q.ParamByName('trabajo').AsLargeInt :=
        unqryTablaG.FieldByName('TRABAJO').AsLargeInt;
      Q.Open;
      Result := Q.FieldByName('ACEPTADO').AsInteger = 1;
    finally
      Q.Free;
    end;
  end;
end;

procedure TdmMtoConsultoria.ComprobarReferencias(DataSet: TDataSet);
var
  oCampo: TField;
  oReferencia: TReferenciaPagina;
begin
  for oReferencia in FPagina.Referencias do
  begin
    oCampo := DataSet.FieldByName(oReferencia.Campo);
    if (DataSet.State = dsInsert) or (Trim(oCampo.AsString) = '') or
       not VarSameValue(oCampo.Value, oCampo.OldValue) then
      FRepo.ExigirReferencia(oReferencia, oCampo.Value);
  end;
end;

procedure TdmMtoConsultoria.ExigirPermisoCambio(
  const AAccion, AMensaje: string);
begin
  if not Puede(AAccion) then
    raise EValidacionBBDD.Create(TextoConsultoria(AMensaje));
end;

procedure TdmMtoConsultoria.AntesInsertarRegistro(DataSet: TDataSet);
begin
  ExigirPermisoCambio('insertar', 'Falta el permiso de alta de la página.');
  unqryTablaGBeforeInsert(DataSet);
end;

procedure TdmMtoConsultoria.AntesEditarRegistro(DataSet: TDataSet);
begin
  ExigirPermisoCambio('editar', 'Falta el permiso de edición de la página.');
end;

procedure TdmMtoConsultoria.AntesGuardarRegistro(DataSet: TDataSet);
begin
  FRepo.ExigirVigente(FPagina);
  if DataSet.State = dsInsert then
    ExigirPermisoCambio('insertar', 'Falta el permiso de alta de la página.')
  else
    AntesEditarRegistro(DataSet);
  if Assigned(FOnValidarRegistro) then
    FOnValidarRegistro(DataSet);
  ComprobarReferencias(DataSet);
  unqryTablaGBeforePost(DataSet);
end;

end.
