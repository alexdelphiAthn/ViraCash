{******************************************************************************}
{                                                                              }
{  Módulo:       inLibGestorPerfilesMto                                       }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       28/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Gestiona los perfiles de pantalla de los mantenimientos genéricos.        }
{******************************************************************************}
unit inLibGestorPerfilesMto;

interface

uses
  System.Classes, Vcl.Forms, Data.DB, cxLabel, cxGridCustomTableView,
  cxGridDBTableView,
  inLibPerfilesUsuarioIntf, inLibPerfilesMtoPersistenciaIntf,
  inLibConfigCamposIntf, inLibLogIntf;

type
  TSolicitarDestinoPerfilMto = function(
    const AExplicacion: string;
    ARestablecer: Boolean;
    out APermisos: string
  ): Boolean of object;

  TRecogerPerfilesParticularesMto = procedure(
    var APerfiles: TPerfilList;
    const APermisos: string
  ) of object;

  TResetearGridPerfilMto = procedure(
    const ANombreGrid, ANombreFormulario, APermisos: string
  ) of object;

  TBorrarGuiasPerfilMto = procedure of object;
  TClaveAspectoPerfilMto = function: string of object;

  TGestorPerfilesMto = class
  private
    FFormulario: TCustomForm;
    FDatos: TDataSource;
    FEtiquetaTabla: TcxLabel;
    FServicioLectura: ILectorPerfilesUsuario;
    FServicioEscritura: IEscritorPerfilesUsuario;
    FPersistencia: IPersistenciaPerfilesMto;
    FConfiguracionCampos: IConfiguracionCampos;
    FRegistroLog: IRegistroLog;
    FSolicitarDestino: TSolicitarDestinoPerfilMto;
    FRecogerParticulares: TRecogerPerfilesParticularesMto;
    FResetearGrid: TResetearGridPerfilMto;
    FBorrarGuias: TBorrarGuiasPerfilMto;
    FObtenerClaveAspecto: TClaveAspectoPerfilMto;
    FPerfil: TProfileDicc;
    FUsuario: string;
    FGrupo: string;
    procedure AnadirPerfil(
      APerfiles: TPerfilList;
      const APermisos, ASubclave, AValor: string);
    function ClaveAspecto: string;
    function DebeAplicarDisenoGuardado(
      AVista: TcxCustomGridTableView): Boolean;
    procedure AnadirPerfilesSeparadores(
      APerfiles: TPerfilList;
      const APermisos: string);
  public
    constructor Create(
      AFormulario: TCustomForm;
      ADatos: TDataSource;
      AEtiquetaTabla: TcxLabel;
      const AServicioLectura: ILectorPerfilesUsuario;
      const AServicioEscritura: IEscritorPerfilesUsuario;
      const AConfiguracionCampos: IConfiguracionCampos;
      const ARegistroLog: IRegistroLog;
      ASolicitarDestino: TSolicitarDestinoPerfilMto;
      ARecogerParticulares: TRecogerPerfilesParticularesMto;
      AResetearGrid: TResetearGridPerfilMto;
      ABorrarGuias: TBorrarGuiasPerfilMto;
      AObtenerClaveAspecto: TClaveAspectoPerfilMto = nil);
    destructor Destroy; override;
    procedure AsignarPersistencia(
      const APersistencia: IPersistenciaPerfilesMto);
    procedure CargarPerfil(
      const AUsuario, AGrupo: string);
    function Valor(
      const ASubclave, AValorPredeterminado: string): string;
    procedure RestaurarColumnasDinamicas(AVista: TcxGridDBTableView;
      const ACampoModo: string);
    procedure AplicarEtiquetas;
    procedure AplicarEtiquetasTrasAbrir(AHayColumnasGuia: Boolean);
    procedure RestaurarSeparadores;
    procedure CargarPerfilesComunes(
      const AUsuarioGrupo: string = PERFIL_TODOS);
    procedure CargarCaptions;
    procedure CargarColumnas;
    procedure ConstruirPerfilesLayout(
      const APermisos: string;
      APerfiles: TPerfilList);
    function GrabarLayout(const ADescripcion: string): Boolean;
    function ResetearLayout(const ADescripcion: string): Boolean;
    procedure AbrirPerfiles(
      AVisible: Boolean;
      const ANombreDataModule: string);
    procedure RestaurarFoco(AVista: TcxCustomGridTableView);
    procedure ActualizarVisibilidadColumnas(
      AVista: TcxCustomGridTableView;
      ACampos, AVisibles: TStrings);
    property Perfil: TProfileDicc read FPerfil;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, Uni,
  Vcl.Controls, cxSplitter, inLibDevExp, inLibUser,
  inLibDatasets, inLibMsgComun, inLibMsgConfiguracion;

constructor TGestorPerfilesMto.Create(
  AFormulario: TCustomForm;
  ADatos: TDataSource;
  AEtiquetaTabla: TcxLabel;
  const AServicioLectura: ILectorPerfilesUsuario;
  const AServicioEscritura: IEscritorPerfilesUsuario;
  const AConfiguracionCampos: IConfiguracionCampos;
  const ARegistroLog: IRegistroLog;
  ASolicitarDestino: TSolicitarDestinoPerfilMto;
  ARecogerParticulares: TRecogerPerfilesParticularesMto;
  AResetearGrid: TResetearGridPerfilMto;
  ABorrarGuias: TBorrarGuiasPerfilMto;
  AObtenerClaveAspecto: TClaveAspectoPerfilMto);
begin
  inherited Create;
  FFormulario := AFormulario;
  FDatos := ADatos;
  FEtiquetaTabla := AEtiquetaTabla;
  FServicioLectura := AServicioLectura;
  FServicioEscritura := AServicioEscritura;
  FPersistencia := nil;
  FConfiguracionCampos := AConfiguracionCampos;
  FRegistroLog := ARegistroLog;
  FSolicitarDestino := ASolicitarDestino;
  FRecogerParticulares := ARecogerParticulares;
  FResetearGrid := AResetearGrid;
  FBorrarGuias := ABorrarGuias;
  FObtenerClaveAspecto := AObtenerClaveAspecto;
  FPerfil := nil;
  FUsuario := '';
end;

destructor TGestorPerfilesMto.Destroy;
begin
  FreeAndNil(FPerfil);
  FServicioLectura := nil;
  FServicioEscritura := nil;
  FPersistencia := nil;
  FConfiguracionCampos := nil;
  FRegistroLog := nil;
  inherited;
end;

procedure TGestorPerfilesMto.AsignarPersistencia(
  const APersistencia: IPersistenciaPerfilesMto);
begin
  FPersistencia := APersistencia;
end;

function TGestorPerfilesMto.ClaveAspecto: string;
begin
  if Assigned(FObtenerClaveAspecto) then
    Result := FObtenerClaveAspecto()
  else
    Result := FFormulario.Name;
end;

procedure TGestorPerfilesMto.CargarPerfil(
  const AUsuario, AGrupo: string);
begin
  if not Assigned(FServicioLectura) then
    raise Exception.Create(SErrorServicioPerfilesUsuarioNoConfigurado);
  FreeAndNil(FPerfil);
  FUsuario := AUsuario;
  FGrupo := AGrupo;
  FServicioLectura.CargarPerfilFormulario(
    ClaveAspecto, AUsuario, AGrupo, FPerfil);
  if not Assigned(FPerfil) then
    FPerfil := TProfileDicc.Create;
end;

function TGestorPerfilesMto.Valor(
  const ASubclave, AValorPredeterminado: string): string;
begin
  Result := AValorPredeterminado;
  if Assigned(FPerfil) then
    Result := GetPerfilValueDef(
      FPerfil, ASubclave, AValorPredeterminado);
end;

function TGestorPerfilesMto.DebeAplicarDisenoGuardado(
  AVista: TcxCustomGridTableView): Boolean;
var
  iItem: Integer;
  sCampo: string;
begin
  Result := SameText(
    Trim(Valor(AVista.Name + '__oApplyWidth', 'False')), 'True');
  if Result then
  begin
    // Un diseño marcado para aplicarse pero sin columnas guardadas no
    // describe nada: restaurarlo pondría visibles todas las columnas
    // ocultas del DFM, que es lo que pasaba con los grabados antiguos de
    // pestañas con la consulta cerrada.
    Result := False;
    iItem := 0;
    while (not Result) and (iItem < AVista.ItemCount) do
    begin
      sCampo := GetItemFieldName(AVista.Items[iItem]);
      Result := (sCampo <> '') and
        (Valor(AVista.Name + '_' + sCampo + '_Visible', '') <> '');
      Inc(iItem);
    end;
    if (not Result) and Assigned(FRegistroLog) then
      FRegistroLog.RegistrarAviso(Format(
        'Perfil de %s.%s sin columnas guardadas: se conserva el diseño',
        [ClaveAspecto, AVista.Name]));
  end;
end;

procedure TGestorPerfilesMto.RestaurarColumnasDinamicas(
  AVista: TcxGridDBTableView; const ACampoModo: string);
var
  i, Ancho: Integer;
  Campo: string;
  Columna: TcxGridDBColumn;
begin
  // La ficha reconstruye las columnas después de cargar el perfil.
  // El campo distintivo evita mezclar Desglose con SKU o tallas.
  if Assigned(AVista) and (ACampoModo <> '') and
     SameText(Trim(Valor('oApplyWidth', 'False')), 'True') and
     Assigned(AVista.GetColumnByFieldName(ACampoModo)) and
     (Valor(AVista.Name + '_' + ACampoModo + '_Width', '') <> '') and
     DebeAplicarDisenoGuardado(AVista) then
  begin
    // Mantener títulos, visibilidad, filtros y foco propios del documento.
    AVista.BeginUpdate;
    try
      for i := 0 to AVista.ColumnCount - 1 do
      begin
        Columna := AVista.Columns[i];
        Campo := GetItemFieldName(Columna);
        if Campo <> '' then
        begin
          Ancho := StrToIntDef(Valor(
            AVista.Name + '_' + Campo + '_Width', ''), 0);
          if (Ancho > 0) and (Ancho >= Columna.MinWidth) then
            Columna.Width := Ancho;
        end;
      end;
      RestaurarIndicesColumnas(AVista, AVista.Name, FPerfil, FRegistroLog);
    finally
      AVista.EndUpdate;
    end;
  end;
end;

procedure TGestorPerfilesMto.AplicarEtiquetas;
var
  i: Integer;
  oGrid: TcxCustomGridTableView;
  oGrids: TList<TcxCustomGridTableView>;
begin
  if Assigned(FEtiquetaTabla) and
     Assigned(FDatos) and
     Assigned(FDatos.DataSet) then
  begin
    FEtiquetaTabla.Caption := '';
    FEtiquetaTabla.Visible := False;
  end;
  oGrids := TList<TcxCustomGridTableView>.Create;
  try
    for i := 0 to FFormulario.ComponentCount - 1 do
    begin
      if FFormulario.Components[i] is TcxCustomGridTableView then
        oGrids.Add(
          TcxCustomGridTableView(FFormulario.Components[i]));
    end;
    if SameText(
      Trim(Valor('oCreateItems', 'False')), 'True') then
    begin
      for oGrid in oGrids do
      begin
        if SameText(
          Trim(Valor(
            oGrid.Name + '__oCreateItems', 'False')),
          'True') then
        begin
          oGrid.BeginUpdate;
          try
            CrearItemsFaltantes(oGrid, FRegistroLog);
          finally
            oGrid.EndUpdate;
          end;
        end;
      end;
    end;
    if SameText(
      Trim(Valor('oApplyWidth', 'False')), 'True') then
    begin
      for oGrid in oGrids do
      begin
        if DebeAplicarDisenoGuardado(oGrid) then
        begin
          PonerAnchosTitulos(
            oGrid,
            ClaveAspecto,
            FPerfil,
            FConfiguracionCampos,
            FRegistroLog);
          RestaurarFocoGrid(oGrid, FPerfil, FRegistroLog);
        end;
      end;
    end;
  finally
    FreeAndNil(oGrids);
  end;
  // Los perfiles ya no sustituyen textos. La traducción usará su catálogo.
end;

procedure TGestorPerfilesMto.AplicarEtiquetasTrasAbrir(
  AHayColumnasGuia: Boolean);
begin
  // Las guías crean sus columnas después de cargar el perfil inicial.
  // Restaurar con todas presentes conserva también los índices normales.
  if AHayColumnasGuia or
     SameText(Trim(Valor('oCreateItems', 'False')), 'True') then
    AplicarEtiquetas;
end;

procedure TGestorPerfilesMto.CargarPerfilesComunes(
  const AUsuarioGrupo: string);
begin
  if not Assigned(FServicioEscritura) then
    raise Exception.Create(SErrorServicioPerfilesUsuarioNoConfigurado);
  FServicioEscritura.GrabarPerfil(
    AUsuarioGrupo, ClaveAspecto,
    'oRenameComponents', 'False');
  FServicioEscritura.GrabarPerfil(
    AUsuarioGrupo, ClaveAspecto,
    'oCreateItems', 'False');
  FServicioEscritura.GrabarPerfil(
    AUsuarioGrupo, ClaveAspecto,
    'oBusqGlobal', 'Grid');
  FServicioEscritura.GrabarPerfil(
    AUsuarioGrupo, ClaveAspecto,
    'oApplyWidth', 'True');
  FServicioEscritura.GrabarPerfil(
    AUsuarioGrupo, ClaveAspecto,
    'oMostrarPerfil', 'False');
  FServicioEscritura.GrabarPerfil(
    AUsuarioGrupo, ClaveAspecto,
    'oGetSQLFromDB', 'False');
end;

procedure TGestorPerfilesMto.CargarCaptions;
begin
  // Desactivado: los captions no se guardan en perfiles de usuario.
end;

procedure TGestorPerfilesMto.CargarColumnas;
var
  i: Integer;
  oGrid: TcxCustomGridTableView;
begin
  for i := 0 to FFormulario.ComponentCount - 1 do
  begin
    if FFormulario.Components[i] is TcxCustomGridTableView then
    begin
      oGrid := TcxCustomGridTableView(
        FFormulario.Components[i]);
      GetSettingsColumn(
        oGrid, ClaveAspecto, FFormulario.Owner,
        FServicioEscritura);
    end;
  end;
end;

procedure TGestorPerfilesMto.AnadirPerfil(
  APerfiles: TPerfilList;
  const APermisos, ASubclave, AValor: string);
var
  oItem: TPerfilItem;
begin
  oItem.UserGroup := APermisos;
  oItem.KeyPerfil := ClaveAspecto;
  oItem.SubKey := ASubclave;
  oItem.Value := AValor;
  APerfiles.Add(oItem);
end;

procedure TGestorPerfilesMto.ConstruirPerfilesLayout(
  const APermisos: string;
  APerfiles: TPerfilList);
var
  i: Integer;
  oGrid: TcxCustomGridTableView;
begin
  AnadirPerfil(
    APerfiles, APermisos, 'oRenameComponents',
    Valor('oRenameComponents', 'False'));
  AnadirPerfil(
    APerfiles, APermisos, 'oCreateItems',
    Valor('oCreateItems', 'False'));
  AnadirPerfil(
    APerfiles, APermisos, 'oBusqGlobal',
    Valor('oBusqGlobal', 'Grid'));
  AnadirPerfil(
    APerfiles, APermisos, 'oApplyWidth', 'True');
  AnadirPerfil(
    APerfiles, APermisos, 'oMostrarPerfil',
    Valor('oMostrarPerfil', 'False'));
  AnadirPerfil(
    APerfiles, APermisos, 'oGetSQLFromDB',
    Valor('oGetSQLFromDB', 'False'));
  for i := 0 to FFormulario.ComponentCount - 1 do
  begin
    if FFormulario.Components[i] is TcxCustomGridTableView then
    begin
      oGrid := TcxCustomGridTableView(
        FFormulario.Components[i]);
      AnadirPerfil(
        APerfiles, APermisos,
        oGrid.Name + '__oApplyWidth', 'True');
      AnadirPerfil(
        APerfiles, APermisos,
        oGrid.Name + '__oCreateItems',
        Valor(oGrid.Name + '__oCreateItems', 'False'));
      CollectSettingsColumnProfile(
        oGrid, ClaveAspecto, APermisos,
        FServicioEscritura, APerfiles, FRegistroLog);
    end;
  end;
  AnadirPerfilesSeparadores(APerfiles, APermisos);
  if Assigned(FRecogerParticulares) then
    FRecogerParticulares(APerfiles, APermisos);
end;

// Tamaño del control que redimensiona cada TcxSplitter: alto si el
// separador es horizontal y ancho si es vertical. Un separador cerrado
// no se graba para no restaurar el panel a cero.
function ClaveSeparador(ASeparador: TcxSplitter): string;
begin
  Result := 'oSplitter__' + ASeparador.Name;
end;

function EsSeparadorHorizontal(ASeparador: TcxSplitter): Boolean;
begin
  Result := ASeparador.AlignSplitter in [salTop, salBottom];
end;

procedure TGestorPerfilesMto.AnadirPerfilesSeparadores(
  APerfiles: TPerfilList;
  const APermisos: string);
var
  i: Integer;
  oSeparador: TcxSplitter;
  iTamano: Integer;
begin
  for i := 0 to FFormulario.ComponentCount - 1 do
  begin
    if FFormulario.Components[i] is TcxSplitter then
    begin
      oSeparador := TcxSplitter(FFormulario.Components[i]);
      if Assigned(oSeparador.Control) and
         (oSeparador.State = ssOpened) then
      begin
        if EsSeparadorHorizontal(oSeparador) then
          iTamano := oSeparador.Control.Height
        else
          iTamano := oSeparador.Control.Width;
        AnadirPerfil(
          APerfiles, APermisos, ClaveSeparador(oSeparador),
          IntToStr(iTamano));
      end;
    end;
  end;
end;

procedure TGestorPerfilesMto.RestaurarSeparadores;
var
  i: Integer;
  oSeparador: TcxSplitter;
  iTamano: Integer;
begin
  for i := 0 to FFormulario.ComponentCount - 1 do
  begin
    if FFormulario.Components[i] is TcxSplitter then
    begin
      oSeparador := TcxSplitter(FFormulario.Components[i]);
      iTamano := StrToIntDef(
        Valor(ClaveSeparador(oSeparador), '0'), 0);
      if Assigned(oSeparador.Control) and
         (iTamano >= oSeparador.MinSize) then
      begin
        if EsSeparadorHorizontal(oSeparador) then
          oSeparador.Control.Height := iTamano
        else
          oSeparador.Control.Width := iTamano;
      end;
    end;
  end;
end;

function TGestorPerfilesMto.GrabarLayout(
  const ADescripcion: string): Boolean;
var
  sPermisos: string;
  oPerfiles: TPerfilList;
begin
  Result := False;
  if Assigned(FSolicitarDestino) and
     FSolicitarDestino(
       ADescripcion, False, sPermisos) then
  begin
    Screen.Cursor := crHourGlass;
    oPerfiles := TPerfilList.Create;
    try
      if not Assigned(FServicioEscritura) then
        raise Exception.Create(
          SErrorServicioPerfilesUsuarioNoConfigurado);
      if not Assigned(FPersistencia) then
        raise Exception.Create(
          SErrorPersistenciaPerfilesNoConfigurada);
      FPersistencia.GuardarAtomico(
        procedure
        begin
          FServicioEscritura.EliminarPerfil(
            sPermisos, ClaveAspecto);
          ConstruirPerfilesLayout(sPermisos, oPerfiles);
          FServicioEscritura.GrabarPerfiles(oPerfiles);
        end);
      if FUsuario <> '' then
        CargarPerfil(FUsuario, FGrupo);
      Result := True;
    finally
      FreeAndNil(oPerfiles);
      Screen.Cursor := crDefault;
    end;
  end;
end;

function TGestorPerfilesMto.ResetearLayout(
  const ADescripcion: string): Boolean;
var
  sPermisos: string;
begin
  Result := False;
  if Assigned(FSolicitarDestino) and
     FSolicitarDestino(
       ADescripcion, True, sPermisos) then
  begin
    if not Assigned(FServicioEscritura) then
      raise Exception.Create(
        SErrorServicioPerfilesUsuarioNoConfigurado);

    // El layout se guarda bajo la clave del formulario, no por grid. Usar
    // el servicio evita depender del data module (los buscadores externos
    // no tienen uno) y resincroniza la cache despues del borrado.
    FServicioEscritura.EliminarPerfil(
      sPermisos, ClaveAspecto);
    if Assigned(FBorrarGuias) then
      FBorrarGuias;
    Result := True;
  end;
end;

procedure TGestorPerfilesMto.AbrirPerfiles(
  AVisible: Boolean;
  const ANombreDataModule: string);
begin
  if AVisible then
  begin
    if not Assigned(FPersistencia) then
      raise Exception.Create(
        SErrorPersistenciaPerfilesNoConfigurada);
    FPersistencia.AbrirPerfiles(
      ClaveAspecto, ANombreDataModule);
  end;
end;

procedure TGestorPerfilesMto.RestaurarFoco(
  AVista: TcxCustomGridTableView);
begin
  if Assigned(FPerfil) and Assigned(AVista) then
    RestaurarFocoGrid(AVista, FPerfil, FRegistroLog);
end;

procedure TGestorPerfilesMto.ActualizarVisibilidadColumnas(
  AVista: TcxCustomGridTableView;
  ACampos, AVisibles: TStrings);
var
  sCampo: string;
  sSubclave: string;
  rValor: TDictValue;
begin
  // FZ-ISSUE-758: al abrir, AplicarEtiquetasTrasAbrir reaplica el diseño
  // Alt+F12 y su Visible ganaba a la selección aceptada en el selector de
  // guías. Las columnas que figuran en el perfil (de cualquier nivel)
  // reciben la visibilidad elegida en el perfil del usuario, que es el de
  // mayor prioridad; las que no figuran siguen con COLUMNAS_VISIBLES.
  if Assigned(FPerfil) and Assigned(AVista) and
     Assigned(FServicioEscritura) and (FUsuario <> '') then
  begin
    for sCampo in ACampos do
    begin
      sSubclave := AVista.Name + '_' + sCampo + '_Visible';
      if FPerfil.TryGetValue(sSubclave, rValor) then
      begin
        if AVisibles.IndexOf(sCampo) >= 0 then
          rValor.sValue := 'True'
        else
          rValor.sValue := 'False';
        FServicioEscritura.GrabarPerfil(
          FUsuario, ClaveAspecto, sSubclave, rValor.sValue);
        FPerfil.AddOrSetValue(sSubclave, rValor);
      end;
    end;
  end;
end;

end.
