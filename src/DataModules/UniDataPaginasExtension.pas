{ Catálogo y persistencia de las páginas de consultoría de la base activa. }
unit UniDataPaginasExtension;

interface

uses
  System.Classes, System.SysUtils, System.Variants, Data.DB, Uni,
  inLibPermisosIntf, inLibCargaMasivaArticulosPersistenciaIntf,
  inLibLiteralesProyecto;

type
  EValidacionPagina = class(EArgumentException);

  TReferenciaPagina = record
    Campo, Etiqueta, Origen, Clave, Texto, Filtro, Valor: string;
    // Además del desplegable, botón para buscar el valor en una ventana.
    Busqueda: Boolean;
    // Declarado en la unidad de selectores del proyecto, no en el
    // diseñador: se vuelve a calcular cada vez que se ejecuta esa unidad.
    DeScript: Boolean;
  end;

  // Tabla hija cuyas líneas se editan en la ficha del mantenimiento
  // completo y se graban con el registro principal.
  TDetallePagina = record
    // Enlace es el campo de la hija que guarda el valor de Clave, campo
    // del registro principal. Campos vacío muestra todas las columnas.
    Titulo, Origen, Enlace, Clave, Campos: string;
  end;

  TPaginaExtension = record
    Id, Nombre, Tipo, Origen, Campos, Script: string;
    RotulosLista, RotulosFicha, AnchosLista, UnidadPantalla: string;
    MotorImpresion: string;
    // Vacío o 'Simple': ventana modal. 'Mantenimiento': pantalla completa.
    Presentacion: string;
    Clase, Entrada, AntesGuardar, Selectores: string;
    Mantenimiento, Maestro, Detalle, Proyecto, Grupo: string;
    TituloPantalla, MenuPadre, MenuNuevo, IconoPantalla: string;
    AtajoPantalla: Word;
    PosicionMenu: Integer;
    ArticulosPromocion, CodigoTicketPromocion: string;
    // La lista que espera mientras la promoción vale para todos.
    ArticulosPromocionGuardados: string;
    LimitarArticulosPromocion, EmitirValePromocion: Boolean;
    // Un selector por campo; puede haber varios campos con selector.
    Referencias: TArray<TReferenciaPagina>;
    Detalles: TArray<TDetallePagina>;
    Menu, Publicada, SoloOrigen: Boolean;
    Version: Integer;
    function ReferenciaDe(const ACampo: string;
      out AReferencia: TReferenciaPagina): Boolean;
    // Campos con selector, separados por comas.
    function CamposConSelector: string;
    // Añade el selector o sustituye el que ya tenía ese campo.
    procedure FijarReferencia(const AReferencia: TReferenciaPagina);
    procedure QuitarReferencia(const ACampo: string);
    procedure QuitarReferenciasDeScript;
    function Serializar: string;
    function UsaFastReport: Boolean;
    function EsMantenimientoCompleto: Boolean;
    function EsPromocionTpv: Boolean;
    // Publicada así no actúa sobre ningún artículo.
    function PromocionSinArticulos: Boolean;
    function ClavePermiso: string;
    function TieneConfiguracionMenu: Boolean;
    function TienePantallaPropia: Boolean;
    function RotuloPantalla: string;
    function LlamadaPantalla: string;
    function ComponenteMenuPantalla: string;
    class function Leer(const ANombre, ATexto: string;
      AVersion: Integer): TPaginaExtension; static;
  end;

  TRepositorioPaginas = class(TComponent)
  private
    FConexion: TUniConnection;
    FPermisos: IPermisosAplicacion;
    FUsuario: string;
    function Consulta(const ASql: string): TUniQuery;
    function Listar(Borrador, SoloDisponibles: Boolean;
      AFiltrarPermisos: Boolean = True): TArray<TPaginaExtension>;
    procedure TrasladarPermisos(const AAnterior, ANuevo: string);
    procedure GuardarEstado(var APagina: TPaginaExtension; Modo: Integer);
    procedure EscribirProyecto(const Nombre, Archivo: string;
      Version: Integer);
    procedure BloquearRegistroPantallas;
    procedure RetirarRegistroPantalla(const APagina: TPaginaExtension);
    procedure InsertarRegistroPantalla(const APagina: TPaginaExtension);
  public
    constructor Create(AConexion: TUniConnection;
      const APermisos: IPermisosAplicacion; const AUsuario: string;
      AOwner: TComponent = nil); reintroduce;
    function AmbitoProyecto(const AGrupo: string): string;
    function ProveedorPrincipal(const AArticulo: string): string;
    function PuedeDisenar: Boolean;
    function BuscarValorEnOrigen(const AOrigen, ACampoClave, ACampoResultado,
      ACampoFiltro: string; const AClave, AFiltro: Variant): Variant;
    function Puede(const ANombre, AAccion: string): Boolean;
    function PuedeEjecutarAccion(const APagina: TPaginaExtension;
      const AAccion: string): Boolean;
    function BuscarDestinoPublicado(const ANombre: string;
      out APagina: TPaginaExtension): Boolean;
    procedure ValidarAtajoPantalla(const APagina: TPaginaExtension);
    function VersionProyecto(const Nombre: string): Integer;
    procedure GuardarProyecto(const Nombre, Archivo: string;
      var Version: Integer; var Elementos: TArray<TPaginaExtension>);
    procedure PublicarPromocionesNuevas(
      const APaginas: TArray<TPaginaExtension>; const AValidar: TProc;
      AEsVale: Boolean = False);
    function Publicaciones: TArray<TPaginaExtension>;
    function PromocionesTpvConTicket: TArray<TPaginaExtension>;
    function PromocionesTpvPublicadas: TArray<TPaginaExtension>;
    function ServiciosCargaPromocion: TServiciosCargaMasivaArticulos;
    procedure TemporadasPromocion(ADestino: TStrings);
    function Activas: TArray<TPaginaExtension>;
    function Borradores: TArray<TPaginaExtension>;
    procedure LeerTraducciones(const AIdioma, AGrupo: string;
      AMemoria: TMemoriaTraduccion);
    procedure GuardarBorrador(var Pagina: TPaginaExtension);
    procedure CambiarPublicacion(var Paginas: TArray<TPaginaExtension>;
      Activar: Boolean);
    procedure Eliminar(const ANombreProyecto: string; AVersionProyecto: Integer;
      const AElementos: TArray<TPaginaExtension>; ABorrarProyecto: Boolean);
    procedure Origenes(const ATipo: string; ALista: TStrings;
      const ANombre: string = '');
    procedure Columnas(const ATipo, AOrigen: string; ALista: TStrings);
    // Pares columna=tipo de datos del servidor de una tabla o vista.
    procedure TiposColumnas(const AOrigen: string; ATipos: TStrings);
    procedure ColumnasDetalleDiseno(const ADetalle: TDetallePagina;
      ALista: TStrings);
    function PestanaAsistente(const ADestino, ATitulo, ACampos,
      AFormato: string; APublicar: Boolean): string;
    procedure Publicar(var APagina: TPaginaExtension);
    // Configura la consulta de la página sin abrirla: SQL, claves, tabla de
    // actualización y columnas que el servidor rellena.
    procedure PrepararConsulta(const P: TPaginaExtension;
      AEnFicha: Boolean; const AClave: Variant; AParametros: TStrings;
      Q: TUniQuery; AClaves, AProtegidos: TStrings;
      AMantenimientoCompleto: Boolean = False; AVistaPrevia: Boolean = False);
    procedure ProtegerCampos(ADatos: TDataSet; AProtegidos: TStrings);
    // Configura, sin abrirla, la consulta de las líneas de un detalle:
    // filtra por :maestro y deja los cambios en caché hasta aplicarlos.
    procedure PrepararDetalle(const P: TPaginaExtension;
      const D: TDetallePagina; Q: TUniQuery; AProtegidos: TStrings);
    // Usa la conexión que se le pasa para borrar dentro de su transacción.
    procedure BorrarLineasDetalle(AConexion: TUniConnection;
      const D: TDetallePagina; const AClave: Variant);
    // Rellena usuario e instante de alta si la tabla los tiene.
    procedure IniciarAuditoria(DataSet: TDataSet);
    function Abrir(const P: TPaginaExtension; AEnFicha: Boolean;
      const AClave: Variant; AParametros: TStrings): TUniQuery;
    // Con ACompleta trae, además de clave y texto, todos los campos del
    // origen: la ventana de búsqueda deja elegir cuáles se ven.
    function Opciones(Propietario: TComponent; const R: TReferenciaPagina;
      Filtrar: Boolean; const Actual: Variant;
      ACompleta: Boolean = False): TUniQuery;
    procedure ExigirReferencia(const R: TReferenciaPagina; const Valor: Variant);
    procedure Validar(const P: TPaginaExtension; AVistaPrevia: Boolean = False);
    procedure ExigirVigente(const P: TPaginaExtension);
  end;

const
  LongitudNombreConsultoria = 53;
  AnchoColumnaConsultoria = 150;
  AnchoMaximoColumnaConsultoria = 10000;
  Tabla = 'Tabla';
  Vista = 'Vista';
  Procedimiento = 'Procedimiento';
  PresentacionSimple = 'Simple';
  PresentacionMantenimiento = 'Mantenimiento';

implementation

uses
  Winapi.Windows, System.RegularExpressions,
  inLibPromocionConsultoria, UniDataCargaMasivaArticulosRepositorio,
  System.JSON, System.StrUtils, System.Hash, Vcl.Menus, DBAccess,
  inLibMsgPaginasExtension, inLibIdiomaConsultoria, inLibErroresBBDD,
  inLibRegistroPantallas, inLibTraduccionesIntf;

const
  Prefijo = 'Pagina/';

function TPaginaExtension.ClavePermiso: string;
begin
  if Grupo = '' then Result := Nombre else Result := Grupo + '.' + Nombre;
end;

function TPaginaExtension.TienePantallaPropia: Boolean;
begin
  Result := EsMantenimientoCompleto and TieneConfiguracionMenu;
end;

function TPaginaExtension.TieneConfiguracionMenu: Boolean;
begin
  Result := (TituloPantalla <> '') or (AtajoPantalla <> 0) or
    (MenuPadre <> '') or (MenuNuevo <> '') or (IconoPantalla <> '') or
    (PosicionMenu > 0);
end;

function TPaginaExtension.RotuloPantalla: string;
begin
  Result := TituloPantalla;
  if Result = '' then
    Result := Nombre;
end;

function TPaginaExtension.LlamadaPantalla: string;
begin
  Result := PrefijoPantallaConsultoria + Id;
end;

function TPaginaExtension.ComponenteMenuPantalla: string;
begin
  Result := 'mnuConsPagina' + Copy(THashSHA2.GetHashString(Id), 1, 24);
end;

function TPaginaExtension.UsaFastReport: Boolean;
begin
  Result := not SameText(MotorImpresion, 'DevExpress');
end;

function TPaginaExtension.PromocionSinArticulos: Boolean;
begin
  Result := EsPromocionTpv and LimitarArticulosPromocion and
    (Trim(ArticulosPromocion) = '');
end;

function TPaginaExtension.EsPromocionTpv: Boolean;
begin
  Result := SameText(Clase, 'Funcionalidad') and
    SameText(Entrada, UnidadPromocionTpv);
end;

function TPaginaExtension.EsMantenimientoCompleto: Boolean;
begin
  // Los procedimientos piden parámetros y las funcionalidades no tienen
  // lista: siguen en la ventana simple.
  Result := SameText(Presentacion, PresentacionMantenimiento) and
    (Tipo <> Procedimiento) and not SoloOrigen and
    ((Clase = 'Pantalla') or (Clase = 'Listado') or (Clase = 'Análisis'));
end;

function TPaginaExtension.ReferenciaDe(const ACampo: string;
  out AReferencia: TReferenciaPagina): Boolean;
var
  R: TReferenciaPagina;
begin
  Result := False;
  AReferencia := Default(TReferenciaPagina);
  for R in Referencias do
    if (not Result) and SameText(R.Campo, ACampo) then
    begin
      AReferencia := R;
      Result := True;
    end;
end;

procedure TPaginaExtension.FijarReferencia(
  const AReferencia: TReferenciaPagina);
var
  i: Integer;
  bSustituida: Boolean;
begin
  bSustituida := False;
  for i := 0 to High(Referencias) do
    if SameText(Referencias[i].Campo, AReferencia.Campo) then
    begin
      Referencias[i] := AReferencia;
      bSustituida := True;
    end;
  if not bSustituida then
    Referencias := Referencias + [AReferencia];
end;

procedure TPaginaExtension.QuitarReferencia(const ACampo: string);
var
  R: TReferenciaPagina;
  Resto: TArray<TReferenciaPagina>;
begin
  Resto := nil;
  for R in Referencias do
    if not SameText(R.Campo, ACampo) then
      Resto := Resto + [R];
  Referencias := Resto;
end;

procedure TPaginaExtension.QuitarReferenciasDeScript;
var
  R: TReferenciaPagina;
  Resto: TArray<TReferenciaPagina>;
begin
  Resto := nil;
  for R in Referencias do
    if not R.DeScript then
      Resto := Resto + [R];
  Referencias := Resto;
end;

function TPaginaExtension.CamposConSelector: string;
var
  R: TReferenciaPagina;
  Campos: TStringList;
begin
  Campos := TStringList.Create;
  try
    for R in Referencias do
      Campos.Add(R.Campo);
    Result := Campos.CommaText;
  finally
    Campos.Free;
  end;
end;

function TPaginaExtension.Serializar: string;
var
  J, Elemento: TJSONObject;
  Lista: TJSONArray;
  R: TReferenciaPagina;
  D: TDetallePagina;
begin
  J := TJSONObject.Create;
  try
    J.AddPair('nombre',Nombre);
    J.AddPair('clase',Clase);
    J.AddPair('entrada',Entrada);
    J.AddPair('evento',AntesGuardar);
    J.AddPair('selectores',Selectores);
    J.AddPair('grupo', Grupo);
    J.AddPair('soloOrigen', SoloOrigen);
    J.AddPair('tipo', Tipo);
    J.AddPair('origen', Origen);
    J.AddPair('campos', Campos);
    J.AddPair('rotulosLista', RotulosLista);
    J.AddPair('rotulosFicha', RotulosFicha);
    J.AddPair('anchosLista', AnchosLista);
    J.AddPair('motorImpresion', MotorImpresion);
    J.AddPair('presentacion', Presentacion);
    J.AddPair('antesGuardar', Script);
    J.AddPair('menu', Menu);
    if LimitarArticulosPromocion then
      J.AddPair('articulosPromocion', ArticulosPromocion)
    else if ArticulosPromocionGuardados <> '' then
      J.AddPair('articulosPromocionGuardados', ArticulosPromocionGuardados);
    if CodigoTicketPromocion <> '' then
      J.AddPair('codigoTicketPromocion', CodigoTicketPromocion);
    if EmitirValePromocion then
      J.AddPair('emitirValePromocion', True);
    if UnidadPantalla <> '' then
      J.AddPair('unidadPantalla', UnidadPantalla);
    if TieneConfiguracionMenu then
    begin
      Elemento := TJSONObject.Create;
      J.AddPair('pantallaPropia', Elemento);
      Elemento.AddPair('titulo', TituloPantalla);
      Elemento.AddPair('atajo', TJSONNumber.Create(AtajoPantalla));
      Elemento.AddPair('menuPadre', MenuPadre);
      Elemento.AddPair('menuNuevo', MenuNuevo);
      Elemento.AddPair('posicion', TJSONNumber.Create(PosicionMenu));
      Elemento.AddPair('icono', IconoPantalla);
    end;
    J.AddPair('mantenimiento', Mantenimiento);
    J.AddPair('maestro', Maestro);
    J.AddPair('detalle', Detalle);
    J.AddPair('proyectoTMS', Proyecto);
    Lista := TJSONArray.Create;
    J.AddPair('referencias', Lista);
    for R in Referencias do
    begin
      Elemento := TJSONObject.Create;
      Lista.AddElement(Elemento);
      Elemento.AddPair('campo', R.Campo);
      Elemento.AddPair('etiqueta', R.Etiqueta);
      Elemento.AddPair('origen', R.Origen);
      Elemento.AddPair('clave', R.Clave);
      Elemento.AddPair('texto', R.Texto);
      Elemento.AddPair('filtro', R.Filtro);
      Elemento.AddPair('valor', R.Valor);
      Elemento.AddPair('busqueda', R.Busqueda);
      Elemento.AddPair('deScript', R.DeScript);
    end;
    Lista := TJSONArray.Create;
    J.AddPair('detalles', Lista);
    for D in Detalles do
    begin
      Elemento := TJSONObject.Create;
      Lista.AddElement(Elemento);
      Elemento.AddPair('titulo', D.Titulo);
      Elemento.AddPair('origen', D.Origen);
      Elemento.AddPair('enlace', D.Enlace);
      Elemento.AddPair('clave', D.Clave);
      Elemento.AddPair('campos', D.Campos);
    end;
    Result := J.ToJSON;
  finally
    J.Free;
  end;
end;

class function TPaginaExtension.Leer(const ANombre, ATexto: string;
  AVersion: Integer): TPaginaExtension;
var
  J, Elemento: TJSONValue;
  Pantalla: TJSONObject;
  Lista: TJSONArray;
  R: TReferenciaPagina;
  D: TDetallePagina;
begin
  Result := Default(TPaginaExtension);
  J := TJSONObject.ParseJSONValue(ATexto);
  try
    if not (J is TJSONObject) then
      raise EConvertError.CreateFmt(SDefinicionIlegible, [ANombre]);
    Result.Grupo := J.GetValue<string>('grupo','');
    Result.SoloOrigen := J.GetValue<Boolean>('soloOrigen',False);
    Result.Id := ANombre;
    Result.Nombre := J.GetValue<string>('nombre',ANombre);
    Result.Clase := J.GetValue<string>('clase','Pantalla');
    Result.Entrada := J.GetValue<string>('entrada','Inicio');
    Result.AntesGuardar := J.GetValue<string>('evento','AntesGuardar');
    Result.Selectores := J.GetValue<string>('selectores','Selectores');
    Result.Version := AVersion;
    Result.Tipo := J.GetValue<string>('tipo');
    Result.Origen := J.GetValue<string>('origen');
    Result.Campos := J.GetValue<string>('campos');
    Result.RotulosLista := J.GetValue<string>('rotulosLista', '');
    Result.RotulosFicha := J.GetValue<string>('rotulosFicha', '');
    Result.AnchosLista := J.GetValue<string>('anchosLista', '');
    Result.MotorImpresion := J.GetValue<string>('motorImpresion', '');
    Result.UnidadPantalla := J.GetValue<string>('unidadPantalla', '');
    Result.Presentacion := J.GetValue<string>('presentacion', '');
    Result.Script := J.GetValue<string>('antesGuardar');
    Result.Menu := J.GetValue<Boolean>('menu');
    J.TryGetValue<string>('codigoTicketPromocion', Result.CodigoTicketPromocion);
    Result.EmitirValePromocion :=
      J.GetValue<Boolean>('emitirValePromocion', False);
    Result.LimitarArticulosPromocion :=
      J.TryGetValue<string>('articulosPromocion', Result.ArticulosPromocion);
    Result.ArticulosPromocionGuardados :=
      J.GetValue<string>('articulosPromocionGuardados', '');
    if J.TryGetValue<TJSONObject>('pantallaPropia', Pantalla) then
    begin
      Result.TituloPantalla := Pantalla.GetValue<string>('titulo', '');
      Result.AtajoPantalla := Pantalla.GetValue<Word>('atajo', 0);
      Result.MenuPadre := Pantalla.GetValue<string>('menuPadre', '');
      Result.MenuNuevo := Pantalla.GetValue<string>('menuNuevo', '');
      Result.PosicionMenu := Pantalla.GetValue<Integer>('posicion', 0);
      Result.IconoPantalla := Pantalla.GetValue<string>('icono', '');
    end;
    Result.Mantenimiento := J.GetValue<string>('mantenimiento');
    Result.Maestro := J.GetValue<string>('maestro');
    Result.Detalle := J.GetValue<string>('detalle');
    Result.Proyecto := J.GetValue<string>('proyectoTMS','');
    Result.Referencias := nil;
    if J.TryGetValue<TJSONArray>('referencias', Lista) then
    begin
      for Elemento in Lista do
      begin
        R := Default(TReferenciaPagina);
        R.Campo := Elemento.GetValue<string>('campo','');
        R.Etiqueta := Elemento.GetValue<string>('etiqueta','');
        R.Origen := Elemento.GetValue<string>('origen','');
        R.Clave := Elemento.GetValue<string>('clave','');
        R.Texto := Elemento.GetValue<string>('texto','');
        R.Filtro := Elemento.GetValue<string>('filtro','');
        R.Valor := Elemento.GetValue<string>('valor','');
        R.Busqueda := Elemento.GetValue<Boolean>('busqueda',False);
        R.DeScript := Elemento.GetValue<Boolean>('deScript',False);
        if R.Campo <> '' then
          Result.Referencias := Result.Referencias + [R];
      end;
    end
    else if J.GetValue<string>('refCampo','') <> '' then
    begin
      // Definiciones guardadas cuando solo cabía un selector.
      R := Default(TReferenciaPagina);
      R.Campo := J.GetValue<string>('refCampo','');
      R.Etiqueta := J.GetValue<string>('refEtiqueta','');
      R.Origen := J.GetValue<string>('refOrigen','');
      R.Clave := J.GetValue<string>('refClave','');
      R.Texto := J.GetValue<string>('refTexto','');
      R.Filtro := J.GetValue<string>('refFiltro','');
      R.Valor := J.GetValue<string>('refValor','');
      // Entonces solo se podían declarar en la unidad de selectores.
      R.DeScript := True;
      Result.Referencias := [R];
    end;
    Result.Detalles := nil;
    if J.TryGetValue<TJSONArray>('detalles', Lista) then
      for Elemento in Lista do
      begin
        D := Default(TDetallePagina);
        D.Titulo := Elemento.GetValue<string>('titulo','');
        D.Origen := Elemento.GetValue<string>('origen','');
        D.Enlace := Elemento.GetValue<string>('enlace','');
        D.Clave := Elemento.GetValue<string>('clave','');
        D.Campos := Elemento.GetValue<string>('campos','');
        if D.Origen <> '' then
          Result.Detalles := Result.Detalles + [D];
      end;
  finally
    J.Free;
  end;
end;

constructor TRepositorioPaginas.Create(AConexion: TUniConnection;
  const APermisos: IPermisosAplicacion; const AUsuario: string;
  AOwner: TComponent);
begin
  inherited Create(AOwner);
  FConexion := AConexion;
  FPermisos := APermisos;
  FUsuario := AUsuario;
end;

function TRepositorioPaginas.Consulta(const ASql: string): TUniQuery;
begin
  Result := TUniQuery.Create(nil);
  Result.Connection := FConexion;
  Result.SQL.Text := ASql;
end;

function TRepositorioPaginas.AmbitoProyecto(const AGrupo: string): string;
begin
  Result := FConexion.Server + ':' + IntToStr(FConexion.Port) + '/' +
    FConexion.Database + '/' + AGrupo;
end;

function TRepositorioPaginas.ProveedorPrincipal(
  const AArticulo: string): string;
var
  oConsulta: TUniQuery;
begin
  Result := '';
  oConsulta := Consulta('SELECT CODIGO_PRV_AP FROM ' +
    'fza_articulos_proveedores WHERE CODIGO_ART_AP = :articulo ' +
    'AND ESPROVEEDORPRINCIPAL_AP = ''S'' LIMIT 2');
  try
    oConsulta.ParamByName('articulo').AsString := AArticulo;
    oConsulta.Open;
    if not oConsulta.IsEmpty then
    begin
      Result := oConsulta.Fields[0].AsString;
      oConsulta.Next;
      if not oConsulta.Eof then
        raise EValidacionPagina.Create(TextoConsultoria(
          'El artículo tiene más de un proveedor principal.'));
    end;
  finally
    oConsulta.Free;
  end;
end;

function TRepositorioPaginas.PuedeDisenar: Boolean;
begin
  Result := Assigned(FPermisos) and FPermisos.TienePermiso(
    'menu.mnuEditorPaginas', paExigirConcesion);
end;

function TRepositorioPaginas.Puede(const ANombre, AAccion: string): Boolean;
begin
  Result := PuedeDisenar or (Assigned(FPermisos) and FPermisos.TienePermiso(
    'consultoria.' + ANombre + '.' + AAccion, paExigirConcesion));
end;

function TRepositorioPaginas.PuedeEjecutarAccion(
  const APagina: TPaginaExtension; const AAccion: string): Boolean;
begin
  Result := PuedeDisenar or (Assigned(FPermisos) and FPermisos.TienePermiso(
    CodigoPermisoAccionConsultoria(APagina.Id, AAccion),
    paExigirConcesion));
end;

function TRepositorioPaginas.BuscarDestinoPublicado(const ANombre: string;
  out APagina: TPaginaExtension): Boolean;
var
  oPagina: TPaginaExtension;
  bEsLlamada, bCoincide: Boolean;
begin
  APagina := Default(TPaginaExtension);
  bEsLlamada := EsLlamadaConsultoria(ANombre);
  for oPagina in Listar(False, True, False) do
    if oPagina.EsMantenimientoCompleto then
    begin
      if bEsLlamada then
        bCoincide := SameText(ANombre, oPagina.LlamadaPantalla)
      else
        bCoincide := SameText(ANombre, oPagina.Nombre) or
          SameText(ANombre, oPagina.ClavePermiso) or
          (oPagina.TienePantallaPropia and
            SameText(ANombre, oPagina.RotuloPantalla));
      if bCoincide then
      begin
        if APagina.Id <> '' then
          raise EValidacionBBDD.CreateFmt(
            TextoConsultoria('Hay varios destinos llamados «%s».'),
            [ANombre]);
        APagina := oPagina;
      end;
    end;
  Result := APagina.Id <> '';
  if Result and not Puede(APagina.ClavePermiso, 'abrir') then
    raise EValidacionBBDD.Create(SFaltaPermisoConsulta);
end;

procedure SepararEstado(const Contenido: string; out Borrador, Publicado, Retirado: string);
var
  J: TJSONValue;
begin
  J := TJSONObject.ParseJSONValue(Contenido);
  try
    if not (J is TJSONObject) then
      raise EConvertError.Create(SProyectoGuardadoIlegible);
    Retirado := J.GetValue<string>('origenRetirado','');
    if not J.TryGetValue<string>('borrador',Borrador) then
    begin
      Borrador := Contenido;
      Publicado := Contenido;
    end
    else
      Publicado := J.GetValue<string>('publicado','');
  finally
    J.Free;
  end;
end;

function TRepositorioPaginas.Publicaciones: TArray<TPaginaExtension>;
begin
  Result := Listar(False,True);
end;

function TRepositorioPaginas.PromocionesTpvPublicadas:
  TArray<TPaginaExtension>;
var
  oPagina: TPaginaExtension;
begin
  Result := nil;
  for oPagina in Listar(False, True, False) do
    if oPagina.EsPromocionTpv then
      Result := Result + [oPagina];
end;

function TRepositorioPaginas.PromocionesTpvConTicket: TArray<TPaginaExtension>;
var
  oPagina: TPaginaExtension;
  bBorrador: Boolean;
  i: Integer;
begin
  Result := nil;
  for bBorrador := False to True do
    for oPagina in Listar(bBorrador, False, False) do
      if oPagina.EsPromocionTpv and (Trim(oPagina.CodigoTicketPromocion) <> '') then
      begin
        i := 0;
        while (i < Length(Result)) and (Result[i].Id <> oPagina.Id) do
          Inc(i);
        if i = Length(Result) then
          Result := Result + [oPagina]
        else
          Result[i] := oPagina;
      end;
end;

function TRepositorioPaginas.ServiciosCargaPromocion:
  TServiciosCargaMasivaArticulos;
begin
  Result := CrearServicioCargaMasivaArticulosUniDAC(FConexion);
end;

procedure TRepositorioPaginas.TemporadasPromocion(ADestino: TStrings);
var
  oConsulta: TUniQuery;
begin
  oConsulta := Consulta('SELECT DISTINCT TEMPORADA_ART FROM vi_articulos ' +
    'WHERE TEMPORADA_ART <> '''' ORDER BY TEMPORADA_ART');
  try
    oConsulta.Open;
    while not oConsulta.Eof do
    begin
      ADestino.Add(oConsulta.Fields[0].AsString);
      oConsulta.Next;
    end;
  finally
    oConsulta.Free;
  end;
end;

function TRepositorioPaginas.Activas: TArray<TPaginaExtension>;
begin
  if not PuedeDisenar then
    raise EInvalidOpException.Create(SFaltaPermisoDiseno);
  Result := Listar(False,False);
end;

procedure TRepositorioPaginas.LeerTraducciones(const AIdioma, AGrupo: string;
  AMemoria: TMemoriaTraduccion);
var
  Q: TUniQuery;
  P: TPaginaExtension;
  Otros: TJSONValue;
  Vistos: TStringList;
begin
  if not PuedeDisenar then
    raise EInvalidOpException.Create(SFaltaPermisoDiseno);
  Q := Consulta('SELECT B.TEXTO_TRAD, T.TEXTO_TRAD AS DESTINO ' +
    'FROM fza_traducciones B JOIN fza_traducciones T ' +
    'ON T.CLAVE_TRAD = B.CLAVE_TRAD ' +
    'WHERE B.IDIOMA_TRAD = :base AND T.IDIOMA_TRAD = :destino ' +
    'AND B.ESACTIVO_TRAD = ''S'' AND T.ESACTIVO_TRAD = ''S''');
  try
    Q.ParamByName('base').AsString := IDIOMA_ESPANOL;
    Q.ParamByName('destino').AsString := AIdioma;
    Q.Open;
    while not Q.Eof do
    begin
      AMemoria.Incorporar(Q.Fields[0].AsString, Q.Fields[1].AsString);
      Q.Next;
    end;
  finally
    Q.Free;
  end;
  Vistos := TStringList.Create;
  try
    for P in Borradores do
      if (P.Proyecto <> '') and not SameText(P.Grupo, AGrupo) and
        (Vistos.IndexOf(P.Grupo) < 0) then
      begin
        Vistos.Add(P.Grupo);
        Otros := TJSONObject.ParseJSONValue(P.Proyecto);
        try
          if Otros is TJSONObject then
            AMemoria.Leer(CatalogoProyecto(TJSONObject(Otros)), AIdioma);
        finally
          Otros.Free;
        end;
      end;
  finally
    Vistos.Free;
  end;
end;

function TRepositorioPaginas.Borradores: TArray<TPaginaExtension>;
begin
  if not PuedeDisenar then
    raise EInvalidOpException.Create(SFaltaPermisoDiseno);
  Result := Listar(True,False);
end;

// Un origen de datos retirado del proyecto deja sin servicio a las páginas
// cuyos selectores lo consultan.
function ReferenciasDisponibles(const APagina: TPaginaExtension;
  AActivos, AInactivos: TStrings): Boolean;
var
  R: TReferenciaPagina;
  sTipo, sClave: string;
begin
  Result := True;
  for R in APagina.Referencias do
    for sTipo in TArray<string>.Create(Tabla, Vista) do
    begin
      sClave := APagina.Grupo + '/' + sTipo + '/' + R.Origen;
      if (AInactivos.IndexOf(sClave) >= 0) and
         (AActivos.IndexOf(sClave) < 0) then
        Result := False;
    end;
end;

function TRepositorioPaginas.Listar(Borrador, SoloDisponibles: Boolean;
  AFiltrarPermisos: Boolean): TArray<TPaginaExtension>;
var
  Q: TUniQuery;
  Nombre, Texto, Publicado, Retirado: string;
  Pagina, Def: TPaginaExtension;
  Inactivos, Activos: TStringList;
  Candidatas: TArray<TPaginaExtension>;
begin
  Result := nil;
  Q := Consulta('SELECT CODIGO_CPROY, CONTENIDO_CPROY, VERSION_CPROY ' +
    'FROM fza_consultoria_proyectos WHERE CODIGO_CPROY LIKE ''Pagina/%'' ' +
    'ORDER BY CODIGO_CPROY');
  Inactivos := TStringList.Create;
  Activos := TStringList.Create;
  try
    try
      Q.Open;
    except
      on E: EUniError do
        if (E.ErrorCode <> 1146) and (E.ErrorCode <> 1142) then
          raise;
    end;
    while Q.Active and not Q.Eof do
    begin
      Nombre := Copy(Q.Fields[0].AsString, Length(Prefijo) + 1);
      SepararEstado(Q.Fields[1].AsString,Texto,Publicado,Retirado);
      if SoloDisponibles then
      begin
        if Retirado <> '' then
          Inactivos.Add(Retirado);
        if Publicado <> '' then
        begin
          Def := TPaginaExtension.Leer(Nombre,Publicado,Q.Fields[2].AsInteger);
          if Def.SoloOrigen then
            Activos.Add(Def.Grupo+'/'+Def.Tipo+'/'+Def.Origen);
        end;
      end;
      begin
        if not Borrador then
          Texto := Publicado;
        if Texto <> '' then
        begin
          Pagina := TPaginaExtension.Leer(Nombre,Texto,Q.Fields[2].AsInteger);
          Pagina.Publicada := Publicado <> '';
          if Borrador or not AFiltrarPermisos or
             Puede(Pagina.ClavePermiso, 'abrir') then
            Candidatas := Candidatas + [Pagina];
        end;
      end;
      Q.Next;
    end;
    for Pagina in Candidatas do
      if not SoloDisponibles or (not Pagina.SoloOrigen and
        ((Inactivos.IndexOf(Pagina.Grupo+'/'+Pagina.Tipo+'/'+Pagina.Origen)<0) or
         (Activos.IndexOf(Pagina.Grupo+'/'+Pagina.Tipo+'/'+Pagina.Origen)>=0)) and
        ReferenciasDisponibles(Pagina, Activos, Inactivos)) then
        Result := Result + [Pagina];
  finally
    Inactivos.Free;
    Activos.Free;
    Q.Free;
  end;
end;

procedure TRepositorioPaginas.Origenes(const ATipo: string; ALista: TStrings;
  const ANombre: string);
var
  Q: TUniQuery;
  SQL, ColumnaNombre: string;
begin
  if ATipo = Procedimiento then
  begin
    ColumnaNombre := 'r.ROUTINE_NAME';
    SQL := 'SELECT r.ROUTINE_NAME FROM information_schema.ROUTINES r ' +
      'LEFT JOIN (SELECT DISTINCT SPECIFIC_NAME ' +
      'FROM information_schema.PARAMETERS ' +
      'WHERE SPECIFIC_SCHEMA=DATABASE() AND ROUTINE_TYPE=''PROCEDURE'' ' +
      'AND PARAMETER_MODE<>''IN'') p ON p.SPECIFIC_NAME=r.ROUTINE_NAME ' +
      'WHERE r.ROUTINE_SCHEMA=DATABASE() AND r.ROUTINE_TYPE=''PROCEDURE'' ' +
      'AND r.SQL_DATA_ACCESS IN (''READS SQL DATA'',''NO SQL'') ' +
      'AND p.SPECIFIC_NAME IS NULL';
  end
  else if ANombre <> '' then
  begin
    // Con el nombre fijado en las dos consultas el servidor abre solo ese
    // objeto. Correlacionada con TABLES recorría las columnas de todo el
    // esquema y tardaba segundos en cada cambio de registro de una pestaña.
    ColumnaNombre := 't.TABLE_NAME';
    SQL := 'SELECT t.TABLE_NAME FROM information_schema.TABLES t ' +
      'WHERE t.TABLE_SCHEMA=DATABASE() AND t.TABLE_TYPE=:tipo AND EXISTS ' +
      '(SELECT 1 FROM information_schema.COLUMNS c WHERE ' +
      'c.TABLE_SCHEMA=DATABASE() AND c.TABLE_NAME=:origen_columnas ' +
      'AND FIND_IN_SET(''select'',c.PRIVILEGES)>0)';
  end
  else
  begin
    // FZ-ISSUE-2413: las columnas se leen una sola vez. Correlacionada las
    // recorría por cada tabla y el diseñador tardaba en abrirse desde 15
    // segundos hasta un minuto.
    ColumnaNombre := 't.TABLE_NAME';
    SQL := 'SELECT t.TABLE_NAME FROM information_schema.TABLES t ' +
      'INNER JOIN (SELECT DISTINCT TABLE_NAME ' +
      'FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() ' +
      'AND FIND_IN_SET(''select'',PRIVILEGES)>0) c ' +
      'ON c.TABLE_NAME=t.TABLE_NAME ' +
      'WHERE t.TABLE_SCHEMA=DATABASE() AND t.TABLE_TYPE=:tipo';
  end;
  if ANombre <> '' then
    SQL := SQL + ' AND ' + ColumnaNombre + '=:origen';
  Q := Consulta(SQL + ' ORDER BY ' + ColumnaNombre);
  try
    if ANombre <> '' then
    begin
      Q.ParamByName('origen').AsString := ANombre;
      if ATipo <> Procedimiento then
        Q.ParamByName('origen_columnas').AsString := ANombre;
    end;
    if ATipo <> Procedimiento then
      Q.ParamByName('tipo').AsString := IfThen(ATipo = Tabla, 'BASE TABLE',
        'VIEW');
    Q.Open;
    ALista.Clear;
    while not Q.Eof do
    begin
      ALista.Add(Q.Fields[0].AsString);
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

procedure TRepositorioPaginas.Columnas(const ATipo, AOrigen: string;
  ALista: TStrings);
var
  Q: TUniQuery;
begin
  if ATipo = Procedimiento then
    Q := Consulta('SELECT PARAMETER_NAME FROM information_schema.PARAMETERS ' +
      'WHERE SPECIFIC_SCHEMA=DATABASE() AND SPECIFIC_NAME=:origen ' +
      'AND ROUTINE_TYPE=''PROCEDURE'' ORDER BY ORDINAL_POSITION')
  else
    Q := Consulta('SELECT COLUMN_NAME FROM information_schema.COLUMNS ' +
      'WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME=:origen ' +
      'AND FIND_IN_SET(''select'',PRIVILEGES)>0 ORDER BY ORDINAL_POSITION');
  try
    Q.ParamByName('origen').AsString := AOrigen;
    Q.Open;
    ALista.Clear;
    while not Q.Eof do
    begin
      ALista.Add(Q.Fields[0].AsString);
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

procedure TRepositorioPaginas.TiposColumnas(const AOrigen: string;
  ATipos: TStrings);
var
  Q: TUniQuery;
begin
  Q := Consulta('SELECT COLUMN_NAME,DATA_TYPE FROM ' +
    'information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() ' +
    'AND TABLE_NAME=:origen ORDER BY ORDINAL_POSITION');
  try
    Q.ParamByName('origen').AsString := AOrigen;
    Q.Open;
    ATipos.Clear;
    while not Q.Eof do
    begin
      ATipos.Add(Q.Fields[0].AsString + '=' +
        LowerCase(Q.Fields[1].AsString));
      Q.Next;
    end;
  finally
    Q.Free;
  end;
end;

function Ident(const S: string): string;
begin
  Result := #96 + StringReplace(S, #96, #96#96, [rfReplaceAll]) + #96;
end;

function TRepositorioPaginas.BuscarValorEnOrigen(
  const AOrigen, ACampoClave, ACampoResultado, ACampoFiltro: string;
  const AClave, AFiltro: Variant): Variant;
var
  oConsulta: TUniQuery;
  sSql, sSeleccion: string;
  iCampo: Integer;
begin
  if not PuedeDisenar then
    raise EValidacionBBDD.Create(SFaltaPermisoDiseno);
  if (Trim(AOrigen) = '') or (Trim(ACampoClave) = '') then
    raise EArgumentException.Create(TextoConsultoria(
      'Indica la tabla o vista y el campo clave.'));
  if ACampoResultado = '' then
    sSeleccion := '*'
  else
    sSeleccion := Ident(ACampoResultado);
  sSql := 'SELECT ' + sSeleccion + ' FROM ' + Ident(AOrigen) +
    ' WHERE ' + Ident(ACampoClave) + ' = :clave';
  if ACampoFiltro <> '' then
    if VarIsNull(AFiltro) or VarIsEmpty(AFiltro) then
      sSql := sSql + ' AND ' + Ident(ACampoFiltro) + ' IS NULL'
    else
      sSql := sSql + ' AND ' + Ident(ACampoFiltro) + ' = :filtro';
  oConsulta := Consulta(sSql + ' LIMIT 2');
  try
    oConsulta.ReadOnly := True;
    oConsulta.ParamByName('clave').Value := AClave;
    if (ACampoFiltro <> '') and not (VarIsNull(AFiltro) or VarIsEmpty(AFiltro))
    then
      oConsulta.ParamByName('filtro').Value := AFiltro;
    oConsulta.Open;
    Result := Null;
    if not oConsulta.Eof then
    begin
      if ACampoResultado = '' then
      begin
        Result := VarArrayCreate([0, oConsulta.FieldCount * 2 - 1], varVariant);
        for iCampo := 0 to oConsulta.FieldCount - 1 do
        begin
          Result[iCampo * 2] := oConsulta.Fields[iCampo].FieldName;
          Result[iCampo * 2 + 1] := oConsulta.Fields[iCampo].Value;
        end;
      end
      else
        Result := oConsulta.Fields[0].Value;
      oConsulta.Next;
      if not oConsulta.Eof then
        raise EValidacionBBDD.CreateFmt(TextoConsultoria(
          'El enlace con %s devuelve varias filas para la clave %s. ' +
          'Usa una clave única o añade un filtro.'), [AOrigen, VarToStr(AClave)]);
    end;
  finally
    oConsulta.Free;
  end;
end;

function TRepositorioPaginas.Opciones(Propietario: TComponent;
  const R: TReferenciaPagina; Filtrar: Boolean; const Actual: Variant;
  ACompleta: Boolean): TUniQuery;
const
  ALIAS = 'o';
var
  sResto: string;
begin
  Result := TUniQuery.Create(Propietario);
  try
    Result.Connection := FConexion;
    sResto := '';
    if ACompleta then
      sResto := ', ' + ALIAS + '.*';
    Result.SQL.Text := 'SELECT ' + ALIAS + '.' + Ident(R.Clave) +
      ' AS clave, ' + ALIAS + '.' + Ident(R.Texto) + ' AS texto' + sResto +
      ' FROM ' + Ident(R.Origen) + ' ' + ALIAS;
    if Filtrar and (R.Filtro <> '') then
    begin
      Result.SQL.Add('WHERE ' + Ident(R.Filtro) + '=:valor');
      Result.ParamByName('valor').AsString := R.Valor;
      if not VarIsNull(Actual) then
      begin
        Result.SQL.Add(' OR ' + Ident(R.Clave) + '=:actual');
        Result.ParamByName('actual').Value := Actual;
      end;
    end;
    Result.SQL.Add('ORDER BY texto,clave');
    Result.ReadOnly := True;
    Result.Open;
  except
    Result.Free;
    raise;
  end;
end;

procedure TRepositorioPaginas.ExigirReferencia(const R: TReferenciaPagina;
  const Valor: Variant);
var
  Q: TUniQuery;
begin
  if Trim(VarToStr(Valor)) = '' then
    raise EValidacionBBDD.CreateFmt(SSeleccioneValor, [R.Etiqueta]);
  Q := Consulta('SELECT 1 FROM ' + Ident(R.Origen) +
    ' WHERE ' + Ident(R.Clave) + '=:clave');
  try
    Q.ParamByName('clave').Value := Valor;
    if R.Filtro <> '' then
    begin
      Q.SQL.Add('AND ' + Ident(R.Filtro) + '=:valor');
      Q.ParamByName('valor').AsString := R.Valor;
    end;
    Q.Open;
    if Q.IsEmpty then
      raise EValidacionBBDD.CreateFmt(SValorNoDisponible, [R.Etiqueta]);
  finally
    Q.Free;
  end;
end;

procedure TRepositorioPaginas.Validar(const P: TPaginaExtension;
  AVistaPrevia: Boolean);
var
  Disponibles, Elegidos: TStringList;
  S: string;
  R: TReferenciaPagina;
  D: TDetallePagina;
  bCorrecto: Boolean;
begin
  if not AVistaPrevia and ((Trim(P.Nombre) = '') or
    (Length(P.Nombre) > LongitudNombreConsultoria)) then
    raise EValidacionPagina.Create(SIndiqueNombre);
  if (P.AtajoPantalla <> 0) and not P.EsMantenimientoCompleto then
    raise EValidacionPagina.Create(TextoConsultoria(
      'La pantalla propia requiere la presentación Mantenimiento completo.'));
  if P.EsPromocionTpv and (P.Origen = '') and
    (P.Mantenimiento = '') then
    Exit;
  if not AVistaPrevia and not P.SoloOrigen and not P.Menu and
     (P.Mantenimiento = '') and
     not P.TienePantallaPropia then
    raise EValidacionPagina.Create(SElijaDestino);
  if (P.Clase = 'Funcionalidad') and (P.Origen = '') and P.Menu then
    Exit;
  if Trim(P.Origen) = '' then
    raise EValidacionPagina.Create(SElijaOrigen);
  if (P.Tipo <> Tabla) and (P.Tipo <> Vista) and (P.Tipo <> Procedimiento) then
    raise EValidacionPagina.Create(STipoOrigenDesconocido);
  Disponibles := TStringList.Create;
  Elegidos := TStringList.Create;
  try
    Origenes(P.Tipo, Disponibles, P.Origen);
    if Disponibles.IndexOf(P.Origen) < 0 then
      raise EValidacionPagina.CreateFmt(SOrigenNoDisponible, [P.Origen]);
    Columnas(P.Tipo, P.Origen, Disponibles);
    if (P.Mantenimiento <> '') and ((P.Maestro = '') or
      (Disponibles.IndexOf(P.Detalle) < 0)) then
      raise EValidacionPagina.Create(SSeleccioneCampoEnlace);
    if P.Tipo = Procedimiento then
    begin
      if (P.Mantenimiento <> '') and (Disponibles.Count <> 1) then
        raise EValidacionPagina.Create(SPestanaUnaEntrada);
    end
    else
    begin
      Elegidos.CommaText := P.Campos;
      for R in P.Referencias do
        if (P.Tipo <> Tabla) or (Elegidos.IndexOf(R.Campo) < 0) or
           SameText(P.Detalle, R.Campo) then
          raise EValidacionPagina.Create(SMarqueCampoSeleccion);
      if (Elegidos.Count = 0) and not P.SoloOrigen then
        raise EValidacionPagina.Create(SMarqueCampos);
      for S in Elegidos do
        if Disponibles.IndexOf(S) < 0 then
          raise EValidacionPagina.CreateFmt(SCampoNoDisponible, [S]);
    end;
    for R in P.Referencias do
    begin
      Columnas(Tabla, R.Origen, Disponibles);
      if (Disponibles.IndexOf(R.Clave) < 0) or
         (Disponibles.IndexOf(R.Texto) < 0) or
         ((R.Filtro <> '') and (Disponibles.IndexOf(R.Filtro) < 0)) then
        raise EValidacionPagina.Create(SReviseListaSeleccion);
    end;
    for D in P.Detalles do
    begin
      bCorrecto := P.Tipo = Tabla;
      if bCorrecto then
      begin
        Columnas(Tabla, P.Origen, Disponibles);
        bCorrecto := Disponibles.IndexOf(D.Clave) >= 0;
      end;
      if bCorrecto then
      begin
        Origenes(Tabla, Disponibles, D.Origen);
        bCorrecto := Disponibles.IndexOf(D.Origen) >= 0;
      end;
      if bCorrecto then
      begin
        Columnas(Tabla, D.Origen, Disponibles);
        Elegidos.CommaText := D.Campos;
        bCorrecto := Disponibles.IndexOf(D.Enlace) >= 0;
        for S in Elegidos do
          if Disponibles.IndexOf(S) < 0 then
            bCorrecto := False;
      end;
      if not bCorrecto then
        raise EValidacionPagina.CreateFmt(TextoConsultoria(
          'Revise la tabla y los campos del detalle «%s».'), [D.Titulo]);
    end;
  finally
    Elegidos.Free;
    Disponibles.Free;
  end;
end;

// Los permisos de uso se guardan con el nombre del elemento: al cambiarlo
// van con él (FZ-ISSUE-2412).
procedure TRepositorioPaginas.TrasladarPermisos(const AAnterior,
  ANuevo: string);
var
  Q: TUniQuery;
begin
  if not SameText(AAnterior, ANuevo) then
  begin
    Q := Consulta('UPDATE IGNORE fza_permisos SET CODIGO_PERM=' +
      'CONCAT(:nuevo,SUBSTRING(CODIGO_PERM,CHAR_LENGTH(:anterior)+1)),' +
      'INSTANTE_MODIF=NOW(),USUARIO_MODIF=:usr ' +
      'WHERE LEFT(CODIGO_PERM,CHAR_LENGTH(:anterior))=:anterior');
    try
      Q.ParamByName('anterior').AsString := 'consultoria.' + AAnterior + '.';
      Q.ParamByName('nuevo').AsString := 'consultoria.' + ANuevo + '.';
      Q.ParamByName('usr').AsString := FUsuario;
      Q.ExecSQL;
    finally
      Q.Free;
    end;
  end;
end;

procedure TRepositorioPaginas.GuardarEstado(var APagina: TPaginaExtension; Modo: Integer);
var
  Q: TUniQuery;
  J: TJSONObject;
  Borrador, Publicado, Retirado: string;
  Anterior: TPaginaExtension;
begin
  if not PuedeDisenar then
    raise EInvalidOpException.Create(SFaltaPermisoDiseno);
  if (Trim(APagina.Nombre) = '') or (Length(APagina.Nombre) > LongitudNombreConsultoria) then
    raise EArgumentException.Create(SIndiqueNombre);
  if APagina.Id = '' then
    APagina.Id := TGUID.NewGuid.ToString;
  Publicado := '';
  Retirado := '';
  if APagina.Version > 0 then
  begin
    Q := Consulta('SELECT CONTENIDO_CPROY FROM fza_consultoria_proyectos ' +
      'WHERE CODIGO_CPROY=:id AND VERSION_CPROY=:version');
    try
      Q.ParamByName('id').AsString := Prefijo + APagina.Id;
      Q.ParamByName('version').AsInteger := APagina.Version;
      Q.Open;
      if Q.IsEmpty then
        raise EInvalidOpException.Create(SOtraSesionConsultoria);
      SepararEstado(Q.Fields[0].AsString,Borrador,Publicado,Retirado);
    finally
      Q.Free;
    end;
    if Publicado = '' then
      TrasladarPermisos(TPaginaExtension.Leer(APagina.Id, Borrador,
        APagina.Version).ClavePermiso, APagina.ClavePermiso);
  end;
  Borrador := APagina.Serializar;
  case Modo of
    1: begin
      Validar(APagina);
      Publicado := Borrador;
      Retirado := '';
    end;
    2: begin
      if Publicado <> '' then
      begin
        Anterior := TPaginaExtension.Leer(APagina.Id,Publicado,APagina.Version);
        if Anterior.SoloOrigen then
          Retirado := Anterior.Grupo+'/'+Anterior.Tipo+'/'+Anterior.Origen;
      end;
      Publicado := '';
    end;
  end;
  if APagina.Version = 0 then
    Q := Consulta('INSERT INTO fza_consultoria_proyectos (CODIGO_CPROY,' +
      'CONTENIDO_CPROY,VERSION_CPROY,INSTANTE_ALTA,USUARIO_ALTA) ' +
      'VALUES (:id,:json,1,NOW(),:usr)')
  else
    Q := Consulta('UPDATE fza_consultoria_proyectos SET CONTENIDO_CPROY=:json,' +
      ' VERSION_CPROY=VERSION_CPROY+1, INSTANTE_MODIF=NOW(),USUARIO_MODIF=:usr' +
      ' WHERE CODIGO_CPROY=:id AND VERSION_CPROY=:version');
  try
    Q.ParamByName('id').AsString := Prefijo + APagina.Id;
    J := TJSONObject.Create;
    try
      J.AddPair('borrador',Borrador);
      J.AddPair('publicado',Publicado);
      J.AddPair('origenRetirado',Retirado);
      Q.ParamByName('json').AsMemo := J.ToJSON;
    finally
      J.Free;
    end;
    Q.ParamByName('usr').AsString := FUsuario;
    if APagina.Version <> 0 then
      Q.ParamByName('version').AsInteger := APagina.Version;
    try
      Q.ExecSQL;
    except
      on E: EUniError do
        if E.ErrorCode = 1062 then
          raise EInvalidOpException.Create(SPaginaYaExiste)
        else
          raise;
    end;
    if Q.RowsAffected <> 1 then
      raise EInvalidOpException.Create(SOtraSesionPagina);
    APagina.Publicada := Publicado <> '';
    Inc(APagina.Version);
  finally
    Q.Free;
  end;
end;

function TRepositorioPaginas.VersionProyecto(const Nombre: string): Integer;
var
  Q: TUniQuery;
begin
  Q := Consulta('SELECT VERSION_CPROY FROM fza_consultoria_proyectos ' +
    'WHERE CODIGO_CPROY=:id');
  try
    Q.ParamByName('id').AsString := 'TMS/' + Nombre;
    Q.Open;
    if Q.IsEmpty then Result := 0 else Result := Q.Fields[0].AsInteger;
  finally
    Q.Free;
  end;
end;

procedure TRepositorioPaginas.EscribirProyecto(const Nombre,
  Archivo: string; Version: Integer);
var
  Q: TUniQuery;
begin
  if Version = 0 then
    Q := Consulta('INSERT INTO fza_consultoria_proyectos (CODIGO_CPROY,' +
      'CONTENIDO_CPROY,VERSION_CPROY,INSTANTE_ALTA,USUARIO_ALTA) ' +
      'VALUES (:id,:archivo,1,NOW(),:usr)')
  else
    Q := Consulta('UPDATE fza_consultoria_proyectos SET ' +
      'CONTENIDO_CPROY=:archivo,' +
      ' VERSION_CPROY=VERSION_CPROY+1,INSTANTE_MODIF=NOW(),' +
      'USUARIO_MODIF=:usr' +
      ' WHERE CODIGO_CPROY=:id AND VERSION_CPROY=:ver');
  try
    Q.ParamByName('id').AsString := 'TMS/' + Nombre;
    Q.ParamByName('archivo').AsMemo := Archivo;
    Q.ParamByName('usr').AsString := FUsuario;
    if Version <> 0 then
      Q.ParamByName('ver').AsInteger := Version;
    Q.ExecSQL;
    if Q.RowsAffected <> 1 then
      raise EInvalidOpException.Create(SProyectoCambiado);
  finally
    Q.Free;
  end;
end;

// Las dos campañas y sus proyectos se guardan en la misma transacción.
// No se toca ninguna versión existente ni se confirma un lote parcial.
procedure TRepositorioPaginas.PublicarPromocionesNuevas(
  const APaginas: TArray<TPaginaExtension>; const AValidar: TProc;
  AEsVale: Boolean);
var
  Pagina, Nueva: TPaginaExtension;
begin
  if not PuedeDisenar then
    raise EInvalidOpException.Create(SFaltaPermisoDiseno);
  if FConexion.InTransaction then
    raise EInvalidOpException.Create(STermineAntesPublicar);
  if (Length(APaginas) = 0) or not Assigned(AValidar) then
    raise EArgumentException.Create('Revisa el lote de promociones.');
  FConexion.StartTransaction;
  try
    BloquearRegistroPantallas;
    AValidar();
    for Pagina in APaginas do
    begin
      if not Pagina.EsPromocionTpv or not Pagina.LimitarArticulosPromocion
        or Pagina.PromocionSinArticulos or (Pagina.Proyecto = '') or
        (Pagina.Version <> 0) or (Pagina.Id <> '') or
        (Pagina.Grupo <> Pagina.Nombre) or
        (Pagina.EmitirValePromocion <> AEsVale) then
        raise EArgumentException.Create('Promoción incompleta.');
      EscribirProyecto(Pagina.Nombre, Pagina.Proyecto, 0);
      Nueva := Pagina;
      GuardarEstado(Nueva, 1);
    end;
    FConexion.Commit;
  except
    if FConexion.InTransaction then
      FConexion.Rollback;
    raise;
  end;
end;

procedure TRepositorioPaginas.GuardarProyecto(const Nombre, Archivo: string;
  var Version: Integer; var Elementos: TArray<TPaginaExtension>);
var
  Copia: TArray<TPaginaExtension>;
  Nombres: TStringList;
  i: Integer;
begin
  if not PuedeDisenar then
    raise EInvalidOpException.Create(SFaltaPermisoDiseno);
  if (Trim(Nombre) = '') or (Length(Nombre) > LongitudNombreConsultoria) then
    raise EArgumentException.Create(SIndiqueNombreProyecto);
  if FConexion.InTransaction then
    raise EInvalidOpException.Create(STermineAntesGuardar);
  Copia := Copy(Elementos);
  Nombres := TStringList.Create;
  try
    for i := 0 to High(Copia) do
    begin
      Copia[i].Nombre := Trim(Copia[i].Nombre);
      if (Copia[i].Nombre = '') or
        (Length(Copia[i].Nombre) > LongitudNombreConsultoria) then
        raise EArgumentException.CreateFmt(SIndiqueNombreElemento,
          [i+1,Copia[i].Clase]);
      if Nombres.IndexOf(Copia[i].Nombre) >= 0 then
        raise EArgumentException.Create(SNombresDistintos);
      Nombres.Add(Copia[i].Nombre);
    end;
  finally
    Nombres.Free;
  end;
  FConexion.StartTransaction;
  try
    EscribirProyecto(Nombre, Archivo, Version);
    for i := 0 to High(Copia) do
    begin
      Copia[i].Grupo := Nombre;
      Copia[i].Proyecto := Archivo;
      GuardarEstado(Copia[i],0);
    end;
    FConexion.Commit;
  except
    FConexion.Rollback;
    raise;
  end;
  Inc(Version);
  Elementos := Copia;
end;

procedure TRepositorioPaginas.GuardarBorrador(var Pagina: TPaginaExtension);
begin
  GuardarEstado(Pagina,0);
end;

function TRepositorioPaginas.PestanaAsistente(const ADestino, ATitulo,
  ACampos, AFormato: string; APublicar: Boolean): string;
var
  P, Existente: TPaginaExtension;
  Campos, Plantilla: TArray<string>;
  Padre, Clave, Etiqueta, Columna, DDL, Lista, Codificacion: string;
  I: Integer;
  Recurso: TResourceStream;
  Datos: TBytes;
  Q: TUniQuery;

  procedure ValidarEtiqueta(const Texto: string);
  begin
    if not TRegEx.IsMatch(Texto,
      '^[\p{L}\d][\p{L}\d _().áéíóúÁÉÍÓÚñÑ-]{0,39}\z') then
      raise EValidacionPagina.Create('Revisa los nombres de la pestaña ' +
        'y los campos. Usa hasta 40 letras, números o espacios.');
  end;

begin
  if not PuedeDisenar then
    raise EValidacionPagina.Create(SFaltaPermisoDiseno);
  P := Default(TPaginaExtension);
  case IndexStr(ADestino, ['proveedores', 'clientes', 'articulos']) of
    0:
      begin
        P.Mantenimiento := 'TfrmMtoProveedores';
        P.Maestro := 'CODIGO_PRV_PRV';
        Padre := 'fza_proveedores';
      end;
    1:
      begin
        P.Mantenimiento := 'TfrmMtoClientes';
        P.Maestro := 'CODIGO_CLI_CLI';
        Padre := 'fza_clientes';
      end;
    2:
      begin
        P.Mantenimiento := 'TfrmMtoArticulos';
        P.Maestro := 'CODIGO_ART_ART';
        Padre := 'fza_articulos';
      end;
  else
    raise EValidacionPagina.Create('Mantenimiento no compatible.');
  end;
  ValidarEtiqueta(ATitulo);
  Campos := ACampos.Split([';']);
  if (Length(Campos) < 1) or (Length(Campos) > 8) or
    not MatchStr(AFormato, ['una', 'varias']) then
    raise EValidacionPagina.Create('Indica de 1 a 8 campos de texto ' +
      'y formato una o varias filas.');
  P.Clase := 'Mantenimiento';
  P.Tipo := Tabla;
  P.Nombre := ATitulo;
  P.Grupo := 'IA ' + ADestino;
  P.Detalle := 'CODIGO_MAESTRO';
  P.Presentacion := PresentacionSimple;
  Clave := Copy(THashSHA2.GetHashString(ADestino + '/' +
    LowerCase(ATitulo)), 1, 32);
  P.Id := 'IA' + Clave;
  P.Origen := 'fzu_ia_' + LowerCase(Clave);
  Lista := '';
  for I := 0 to High(Campos) do
  begin
    Etiqueta := Trim(Campos[I]);
    ValidarEtiqueta(Etiqueta);
    if ContainsText(';' + Lista + ';', ';' + Etiqueta + ';') then
      raise EValidacionPagina.Create('Hay campos repetidos.');
    Columna := 'DATO' + IntToStr(I + 1);
    if I > 0 then
    begin
      P.Campos := P.Campos + ',';
      Lista := Lista + ';';
    end;
    Lista := Lista + Etiqueta;
    P.Campos := P.Campos + Columna;
    P.RotulosLista := P.RotulosLista + Columna + '=' + Etiqueta + sLineBreak;
  end;
  P.RotulosFicha := P.RotulosLista;
  for Existente in Borradores do
    if SameText(P.Id, Existente.Id) or
      (SameText(P.Mantenimiento, Existente.Mantenimiento) and
      SameText(P.Nombre, Existente.Nombre)) then
      raise EValidacionPagina.Create('Ya existe una pestaña o borrador ' +
        'con ese nombre. No he sobrescrito los datos.');
  Result := 'Pestaña «' + ATitulo + '» en ' + ADestino + sLineBreak +
    'Campos de texto: ' + Lista.Replace(';', ', ') + sLineBreak +
    IfThen(AFormato = 'una', 'Una fila por ficha.', 'Varias filas por ' +
      'ficha.') + ' Se creará una tabla de Consultoría en esta base y ' +
    'se publicará la pestaña. No se conceden permisos a otros usuarios.';
  if APublicar then
  begin
    if FConexion.InTransaction then
      raise EValidacionPagina.Create(STermineAntesPublicar);
    // Solo se ejecuta la plantilla incluida en el binario. Ningún título
    // ni nombre de campo introducido por el asistente se incorpora al SQL.
    Recurso := TResourceStream.Create(HInstance, 'PESTANAIA', RT_RCDATA);
    try
      SetLength(Datos, Recurso.Size);
      Recurso.ReadBuffer(Datos[0], Length(Datos));
      Plantilla := TEncoding.UTF8.GetString(Datos).Split([';']);
    finally
      Recurso.Free;
    end;
    if Length(Plantilla) <> 3 then
      raise EValidacionPagina.Create('Falta la plantilla de Consultoría.');
    Q := Consulta(Plantilla[0].Replace('fzu_ia_plantilla', P.Origen));
    try
      Q.Open;
      if Q.Fields[0].AsInteger <> 0 then
        raise EValidacionPagina.Create('Ya existe el origen. Comprueba ' +
          'el diseño antes de publicarlo.');
      Q.Close;
      Q.SQL.Text := 'SELECT CHARACTER_SET_NAME, COLLATION_NAME ' +
        'FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() ' +
        'AND TABLE_NAME=:tabla AND COLUMN_NAME=:campo';
      Q.ParamByName('tabla').AsString := Padre;
      Q.ParamByName('campo').AsString := P.Maestro;
      Q.Open;
      Codificacion := ' CHARACTER SET ' + Q.Fields[0].AsString +
        ' COLLATE ' + Q.Fields[1].AsString;
      if not TRegEx.IsMatch(Codificacion,
        '^ CHARACTER SET [A-Za-z0-9_]+ COLLATE [A-Za-z0-9_]+$') then
        raise EValidacionPagina.Create('Revisa la clave del mantenimiento.');
      Q.Close;
      DDL := Plantilla[1].Replace('fzu_ia_plantilla', P.Origen);
      DDL := DDL.Replace('varchar(50)', 'varchar(50)' + Codificacion);
      DDL := DDL.Replace(') ENGINE=', ', FOREIGN KEY (CODIGO_MAESTRO)' +
        ' REFERENCES ' + Padre + '(' + P.Maestro + ')' +
        ' ON UPDATE CASCADE ON DELETE RESTRICT) ENGINE=');
      if AFormato = 'una' then
        DDL := DDL.Replace('KEY IDX_MAESTRO', 'UNIQUE KEY IDX_MAESTRO');
      Q.SQL.Text := DDL;
      Q.ExecSQL;
    finally
      Q.Free;
    end;
    Publicar(P);
    Result := 'Pestaña «' + ATitulo + '» publicada en ' + ADestino +
      '. Vuelve a abrir la ficha para verla. Campos: ' +
      Lista.Replace(';', ', ') + '.';
  end;
end;

procedure TRepositorioPaginas.Publicar(var APagina: TPaginaExtension);
var
  aCambios: TArray<TPaginaExtension>;
begin
  aCambios := [APagina];
  CambiarPublicacion(aCambios, True);
  APagina := aCambios[0];
end;

procedure TRepositorioPaginas.BloquearRegistroPantallas;
var
  Q: TUniQuery;
begin
  // La comprobación de atajos y el alta comparten el bloqueo y la
  // transacción con la publicación de las páginas.
  Q := Consulta('SELECT CALL_WINF FROM fza_winforms FOR UPDATE');
  try
    Q.Open;
    Q.Last;
  finally
    Q.Free;
  end;
end;

procedure TRepositorioPaginas.ValidarAtajoPantalla(
  const APagina: TPaginaExtension);
var
  Q: TUniQuery;
  sAtajo: string;
  iAtajo: Integer;
begin
  if APagina.AtajoPantalla <> 0 then
  begin
    Q := Consulta('SELECT CAPTION_WINF, SHORTCUT_WINF FROM fza_winforms ' +
      'WHERE CALL_WINF<>:propia AND SHORTCUT_WINF<>''''');
    try
      Q.ParamByName('propia').AsString := APagina.LlamadaPantalla;
      Q.Open;
      while not Q.Eof do
      begin
        sAtajo := Trim(Q.FieldByName('SHORTCUT_WINF').AsString);
        if not TryStrToInt(sAtajo, iAtajo) then
          iAtajo := TextToShortCut(sAtajo);
        if iAtajo = APagina.AtajoPantalla then
          raise EValidacionPagina.CreateFmt(TextoConsultoria(
            'El atajo %s de «%s» ya está en uso.'),
            [ShortCutToText(APagina.AtajoPantalla),
             Q.FieldByName('CAPTION_WINF').AsString]);
        Q.Next;
      end;
    finally
      Q.Free;
    end;
  end;
end;

procedure TRepositorioPaginas.RetirarRegistroPantalla(
  const APagina: TPaginaExtension);
var
  Q: TUniQuery;
begin
  if APagina.Id <> '' then
  begin
    Q := Consulta('DELETE FROM fza_winforms WHERE CALL_WINF=:llamada ' +
      'AND UNITF_WINF=:clase');
    try
      Q.ParamByName('llamada').AsString := APagina.LlamadaPantalla;
      Q.ParamByName('clase').AsString := ClasePantallaConsultoria;
      Q.ExecSQL;
    finally
      Q.Free;
    end;
  end;
end;

procedure TRepositorioPaginas.InsertarRegistroPantalla(
  const APagina: TPaginaExtension);
var
  Q: TUniQuery;
begin
  ValidarAtajoPantalla(APagina);
  Q := Consulta('INSERT INTO fza_winforms (CALL_WINF,CAPTION_WINF,' +
    'MENUITEM_WINF,UNITF_WINF,SHORTCUT_WINF,DATAMODULE_WINF,' +
    'NUM_VENTANAS_WINF) VALUES (:llamada,:rotulo,:menu,:clase,:atajo,'''',1)');
  try
    Q.ParamByName('llamada').AsString := APagina.LlamadaPantalla;
    Q.ParamByName('rotulo').AsString := APagina.RotuloPantalla;
    Q.ParamByName('menu').AsString := APagina.ComponenteMenuPantalla;
    Q.ParamByName('clase').AsString := ClasePantallaConsultoria;
    Q.ParamByName('atajo').AsString := '';
    if APagina.AtajoPantalla <> 0 then
      Q.ParamByName('atajo').AsString := IntToStr(APagina.AtajoPantalla);
    Q.ExecSQL;
  finally
    Q.Free;
  end;
end;

procedure TRepositorioPaginas.CambiarPublicacion(var Paginas: TArray<TPaginaExtension>;
  Activar: Boolean);
var
  Cambios: TArray<TPaginaExtension>;
  i: Integer;
begin
  if FConexion.InTransaction then
    raise EInvalidOpException.Create(STermineAntesPublicar);
  Cambios := Copy(Paginas);
  FConexion.StartTransaction;
  try
    BloquearRegistroPantallas;
    for i := 0 to High(Cambios) do
      RetirarRegistroPantalla(Cambios[i]);
    for i := 0 to High(Cambios) do
      if Activar then
      begin
        GuardarEstado(Cambios[i],1);
        if Cambios[i].TienePantallaPropia then
          InsertarRegistroPantalla(Cambios[i]);
      end
      else
        GuardarEstado(Cambios[i],2);
    FConexion.Commit;
  except
    FConexion.Rollback;
    raise;
  end;
  Paginas := Cambios;
end;

procedure TRepositorioPaginas.Eliminar(const ANombreProyecto: string;
  AVersionProyecto: Integer; const AElementos: TArray<TPaginaExtension>;
  ABorrarProyecto: Boolean);
var
  Q: TUniQuery;
  P: TPaginaExtension;

  procedure BorrarVersion(const AId: string; AVersion: Integer);
  begin
    Q.ParamByName('id').AsString := AId;
    Q.ParamByName('version').AsInteger := AVersion;
    Q.ExecSQL;
    if Q.RowsAffected <> 1 then
      raise EInvalidOpException.Create(SOtraSesionPagina);
  end;

begin
  if not PuedeDisenar then
    raise EInvalidOpException.Create(SFaltaPermisoDiseno);
  if FConexion.InTransaction then
    raise EInvalidOpException.Create(STermineAntesGuardar);
  FConexion.StartTransaction;
  try
    BloquearRegistroPantallas;
    Q := Consulta('DELETE FROM fza_consultoria_proyectos ' +
      'WHERE CODIGO_CPROY=:id AND VERSION_CPROY=:version');
    try
      if ABorrarProyecto and (AVersionProyecto > 0) then
        BorrarVersion('TMS/' + ANombreProyecto, AVersionProyecto);
      for P in AElementos do
        if (P.Version > 0) and (P.Id <> '') then
        begin
          BorrarVersion(Prefijo + P.Id, P.Version);
          RetirarRegistroPantalla(P);
        end;
    finally
      Q.Free;
    end;
    FConexion.Commit;
  except
    FConexion.Rollback;
    raise;
  end;
end;

procedure TRepositorioPaginas.ExigirVigente(const P: TPaginaExtension);
var
  Actual: TPaginaExtension;
begin
  if (P.Version > 0) and (P.Id <> '') then
  begin
    for Actual in Publicaciones do
      if (Actual.Id = P.Id) and (Actual.Serializar = P.Serializar) then
        Exit;
    raise EInvalidOpException.Create(SPublicacionCambiada);
  end;
end;

procedure TRepositorioPaginas.IniciarAuditoria(DataSet: TDataSet);
var
  F: TField;
begin
  F := DataSet.FindField('USUARIO_ALTA');
  if Assigned(F) and F.CanModify and F.IsNull then
    F.AsString := FUsuario;
  F := DataSet.FindField('INSTANTE_ALTA');
  if Assigned(F) and F.CanModify and F.IsNull then
    F.AsDateTime := Now;
end;

procedure TRepositorioPaginas.PrepararConsulta(const P: TPaginaExtension;
  AEnFicha: Boolean; const AClave: Variant; AParametros: TStrings;
  Q: TUniQuery; AClaves, AProtegidos: TStrings;
  AMantenimientoCompleto, AVistaPrevia: Boolean);
var
  Metas: TUniQuery;
  Campos: TStringList;
  S, ParametrosSQL, Proyeccion: string;
  D: TDetallePagina;
  i: Integer;
begin
  if not Puede(P.ClavePermiso, 'abrir') then
    raise EInvalidOpException.Create(SFaltaPermisoConsulta);
  Validar(P, AVistaPrevia);
  Campos := TStringList.Create;
  try
    if P.Tipo = Procedimiento then
    begin
      Columnas(P.Tipo, P.Origen, Campos);
      if not AEnFicha and (Campos.Count > 0) and
        ((AParametros = nil) or (AParametros.Count <> Campos.Count)) then
        raise EArgumentException.Create(SFaltanParametros);
      ParametrosSQL := '';
      for i := 0 to Campos.Count-1 do
      begin
        if i > 0 then
          ParametrosSQL := ParametrosSQL + ',';
        ParametrosSQL := ParametrosSQL + ':p' + IntToStr(i);
      end;
      Q.SQL.Text := 'CALL ' + Ident(P.Origen) + '(' + ParametrosSQL + ')';
      for i := 0 to Campos.Count-1 do
        if AEnFicha then
          Q.Params[i].Value := AClave
        else
          Q.Params[i].AsString := AParametros[i];
      Q.ReadOnly := True;
    end
    else
    begin
      Campos.CommaText := P.Campos;
      Metas := Consulta('SELECT COLUMN_NAME,COLUMN_KEY,EXTRA,IS_GENERATED,' +
        'PRIVILEGES,IS_NULLABLE,COLUMN_DEFAULT FROM information_schema.COLUMNS WHERE ' +
        'TABLE_SCHEMA=DATABASE() AND TABLE_NAME=:t ORDER BY ORDINAL_POSITION');
      try
        Metas.ParamByName('t').AsString := P.Origen;
        Metas.Open;
        while not Metas.Eof do
        begin
          S := Metas.Fields[0].AsString;
          if Metas.Fields[1].AsString = 'PRI' then
          begin
            AClaves.Add(S);
            if Campos.IndexOf(S) < 0 then
              Campos.Add(S);
          end;
          if ContainsText(Metas.Fields[2].AsString,'auto_increment') or
            SameText(Metas.Fields[3].AsString,'ALWAYS') then
            AProtegidos.Add(S);
          if (P.Tipo = Tabla) and (P.Clase = 'Pantalla') and
            (SameText(S, 'INSTANTE_ALTA') or SameText(S, 'USUARIO_ALTA')) and
            (Metas.Fields[5].AsString = 'NO') and Metas.Fields[6].IsNull and
            (Campos.IndexOf(S) < 0) then
            Campos.Add(S);
          Metas.Next;
        end;
      finally
        Metas.Free;
      end;
      if AEnFicha and (Campos.IndexOf(P.Detalle) < 0) then
        Campos.Add(P.Detalle);
      // Las líneas de cada detalle se buscan por este campo del registro.
      for D in P.Detalles do
        if Campos.IndexOf(D.Clave) < 0 then
          Campos.Add(D.Clave);
      Proyeccion := '';
      for S in Campos do
      begin
        if Proyeccion <> '' then
          Proyeccion := Proyeccion + ',';
        Proyeccion := Proyeccion + Ident(S);
      end;
      Q.SQL.Text := 'SELECT ' + Proyeccion + ' FROM ' + Ident(P.Origen);
      if AEnFicha then
      begin
        Q.SQL.Add('WHERE ' + Ident(P.Detalle) + '=:maestro');
        Q.ParamByName('maestro').Value := AClave;
      end;
      Q.ReadOnly := AVistaPrevia or (P.Tipo <> Tabla) or (AClaves.Count = 0) or
        (P.Clase = 'Listado') or (P.Clase = 'Análisis') or
        not (Puede(P.ClavePermiso, 'editar') or
          (AMantenimientoCompleto and (Puede(P.ClavePermiso, 'insertar') or
            Puede(P.ClavePermiso, 'borrar'))));
      if not Q.ReadOnly then
      begin
        Q.UpdatingTable := P.Origen;
        Q.KeyFields := string.Join(';',AClaves.ToStringArray);
        Q.Options.UpdateAllFields := False;
        Q.OnNewRecord := IniciarAuditoria;
      end;
    end;
  finally
    Campos.Free;
  end;
end;

procedure TRepositorioPaginas.ProtegerCampos(ADatos: TDataSet;
  AProtegidos: TStrings);
var
  S: string;
  F: TField;
begin
  for S in AProtegidos do
  begin
    F := ADatos.FindField(S);
    if Assigned(F) then
    begin
      F.Required := False;
      F.ReadOnly := True;
    end;
  end;
end;

procedure TRepositorioPaginas.ColumnasDetalleDiseno(
  const ADetalle: TDetallePagina; ALista: TStrings);
var
  Q: TUniQuery;
  oVisibles: TStringList;
  sCampo: string;
begin
  ALista.Clear;
  oVisibles := TStringList.Create;
  Q := Consulta('SELECT COLUMN_NAME,COLUMN_KEY,EXTRA,IS_GENERATED FROM ' +
    'information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND ' +
    'TABLE_NAME=:tabla ORDER BY ORDINAL_POSITION');
  try
    Q.ParamByName('tabla').AsString := ADetalle.Origen;
    Q.Open;
    while not Q.Eof do
    begin
      sCampo := Q.Fields[0].AsString;
      if not SameText(sCampo, ADetalle.Enlace) and
        not ((Q.Fields[1].AsString = 'PRI') and
          (ContainsText(Q.Fields[2].AsString, 'auto_increment') or
            SameText(Q.Fields[3].AsString, 'ALWAYS'))) then
        oVisibles.Add(sCampo);
      Q.Next;
    end;
    if ADetalle.Campos = '' then
      ALista.Assign(oVisibles)
    else
    begin
      ALista.CommaText := ADetalle.Campos;
      for var i := ALista.Count - 1 downto 0 do
        if oVisibles.IndexOf(ALista[i]) < 0 then
          ALista.Delete(i);
    end;
  finally
    Q.Free;
    oVisibles.Free;
  end;
end;

procedure TRepositorioPaginas.PrepararDetalle(const P: TPaginaExtension;
  const D: TDetallePagina; Q: TUniQuery; AProtegidos: TStrings);
var
  oMetas: TUniQuery;
  oCampos, oClaves: TStringList;
  sCampo, sProyeccion: string;
  bTodos: Boolean;
begin
  oCampos := TStringList.Create;
  oClaves := TStringList.Create;
  oMetas := Consulta('SELECT COLUMN_NAME,COLUMN_KEY,EXTRA,IS_GENERATED,' +
    'IS_NULLABLE,COLUMN_DEFAULT FROM information_schema.COLUMNS WHERE ' +
    'TABLE_SCHEMA=DATABASE() AND TABLE_NAME=:t ORDER BY ORDINAL_POSITION');
  try
    oCampos.CommaText := D.Campos;
    bTodos := oCampos.Count = 0;
    oMetas.ParamByName('t').AsString := D.Origen;
    oMetas.Open;
    while not oMetas.Eof do
    begin
      sCampo := oMetas.Fields[0].AsString;
      if oMetas.Fields[1].AsString = 'PRI' then
        oClaves.Add(sCampo);
      if ContainsText(oMetas.Fields[2].AsString, 'auto_increment') or
         SameText(oMetas.Fields[3].AsString, 'ALWAYS') then
        AProtegidos.Add(sCampo);
      // La clave, el enlace y la auditoría obligatoria viajan siempre,
      // aunque no se muestren.
      if (oCampos.IndexOf(sCampo) < 0) and (bTodos or
         (oMetas.Fields[1].AsString = 'PRI') or SameText(sCampo, D.Enlace) or
         ((SameText(sCampo, 'INSTANTE_ALTA') or
           SameText(sCampo, 'USUARIO_ALTA')) and
          (oMetas.Fields[4].AsString = 'NO') and
          oMetas.Fields[5].IsNull)) then
        oCampos.Add(sCampo);
      oMetas.Next;
    end;
    sProyeccion := '';
    for sCampo in oCampos do
    begin
      if sProyeccion <> '' then
        sProyeccion := sProyeccion + ',';
      sProyeccion := sProyeccion + Ident(sCampo);
    end;
    Q.SQL.Text := 'SELECT ' + sProyeccion + ' FROM ' + Ident(D.Origen) +
      ' WHERE ' + Ident(D.Enlace) + '=:maestro';
    Q.ParamByName('maestro').Value := Null;
    Q.CachedUpdates := True;
    Q.ReadOnly := (oClaves.Count = 0) or
      not Puede(P.ClavePermiso, 'editar');
    if not Q.ReadOnly then
    begin
      Q.UpdatingTable := D.Origen;
      Q.KeyFields := string.Join(';', oClaves.ToStringArray);
      Q.Options.UpdateAllFields := False;
    end;
  finally
    oMetas.Free;
    oClaves.Free;
    oCampos.Free;
  end;
end;

procedure TRepositorioPaginas.BorrarLineasDetalle(AConexion: TUniConnection;
  const D: TDetallePagina; const AClave: Variant);
var
  oBorrado: TUniQuery;
begin
  oBorrado := Consulta('DELETE FROM ' + Ident(D.Origen) + ' WHERE ' +
    Ident(D.Enlace) + '=:maestro');
  try
    oBorrado.Connection := AConexion;
    oBorrado.ParamByName('maestro').Value := AClave;
    oBorrado.ExecSQL;
  finally
    oBorrado.Free;
  end;
end;

function TRepositorioPaginas.Abrir(const P: TPaginaExtension;
  AEnFicha: Boolean; const AClave: Variant; AParametros: TStrings): TUniQuery;
var
  Q: TUniQuery;
  Claves, Protegidos: TStringList;
begin
  Claves := TStringList.Create;
  Protegidos := TStringList.Create;
  Q := Consulta('');
  try
    try
      PrepararConsulta(P, AEnFicha, AClave, AParametros, Q, Claves,
        Protegidos);
      Q.Open;
      ProtegerCampos(Q, Protegidos);
      Result := Q;
    except
      Q.Free;
      raise;
    end;
  finally
    Protegidos.Free;
    Claves.Free;
  end;
end;

end.
