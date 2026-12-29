{ Asistente de promociones del TPV: «lleva N, paga M» sin escribir código. }
unit inMtoModalAsistentePromocion;

interface

uses
  System.Classes, UniDataPaginasExtension, inLibAnalisisArticuloIA,
  UniDataAltasIA;

type
  TReglaPromocion = record
    UnidadesGrupo, UnidadesPagadas: Integer;
    // Descuento de las unidades que no se pagan enteras.
    Porcentaje: Double;
    // 0: sin límite. El último día cuenta entero.
    Desde, Hasta: TDateTime;
    Empresa, Almacen, FamiliaCanje: string;
  end;

// La regla que ejecuta la caja, tal como se ve después en el diseñador.
function CodigoReglaPromocion(const ARegla: TReglaPromocion): string;
// Pide los datos, guarda la promoción en un proyecto nuevo hecho a partir de
// APlantilla y pregunta si se publica. False si se cancela.
function CrearPromocionConAsistente(AOwner: TComponent;
  ARepositorio: TRepositorioPaginas; const APlantilla: string;
  const ANombre: string = ''; ALleva: Integer = 3; APaga: Integer = 2;
  ADescuento: Double = 100): Boolean;

// Fechas de una promoción y si se aplica en AHoy. Vacío, sin fechas.
function VigenciaPromocion(const AProyecto: string; AHoy: TDateTime): string;

function PublicarLoteAsistente(ARepositorio: TRepositorioPaginas;
  const APlantilla: string; const ALote: TCatalogoIA): string;

function PublicarCampanaIA(Repo: TRepositorioPaginas;
  const Plantilla: string; const A: TCampanaIA): string;

implementation

uses
  System.SysUtils, System.Variants, System.JSON, System.UITypes,
  System.RegularExpressions, System.StrUtils, Vcl.Forms,
  Vcl.Controls, Vcl.Dialogs, cxButtons, cxCalendar, cxControls, cxLabel,
  cxSpinEdit, cxTextEdit, inMtoFrmBase, inMtoModalArticulosPromocion,
  inLibIdiomaConsultoria, inLibMensajesVcl, inLibMsgCaja,
  inLibPromocionConsultoria;

type
  TfrmAsistentePromocion = class(TfrmBase)
  private
    FRepositorio: TRepositorioPaginas;
    FNombre: TcxTextEdit;
    FUnidades, FPagadas, FPorcentaje: TcxSpinEdit;
    FDesde, FHasta: TcxDateEdit;
    FSiguiente: TcxButton;
    procedure Preparar;
    procedure Aceptar(Sender: TObject);
    function Regla: TReglaPromocion;
    function DatosCorrectos: Boolean;
  end;

function CodigoReglaPromocion(const ARegla: TReglaPromocion): string;
var
  sCondicion, sLlamada: string;

  function Dia(AFecha: TDateTime): string;
  var
    iAnyo, iMes, iDia: Word;
  begin
    DecodeDate(AFecha, iAnyo, iMes, iDia);
    Result := Format('EncodeDate(%d, %d, %d)', [iAnyo, iMes, iDia]);
  end;

begin
  sLlamada := Format('Promocion.Grupos(%d, %d, %s, '''', False);',
    [ARegla.UnidadesGrupo, ARegla.UnidadesGrupo - ARegla.UnidadesPagadas,
     FormatFloat('0.##', ARegla.Porcentaje, TFormatSettings.Invariant)]);
  if ARegla.FamiliaCanje <> '' then
  begin
    if not TRegEx.IsMatch(ARegla.FamiliaCanje, '^[\w .-]{1,20}$') then
      raise EArgumentException.Create('Código de familia no válido.');
    sLlamada := 'Promocion.ValeDescuento(' +
      QuotedStr(ARegla.FamiliaCanje) + ', ' +
      FormatFloat('0.##', ARegla.Porcentaje, TFormatSettings.Invariant) +
      ');';
  end;
  sCondicion := '';
  if ARegla.Desde > 0 then
    sCondicion := '(Promocion.Fecha >= ' + Dia(ARegla.Desde) + ')';
  if ARegla.Hasta > 0 then
  begin
    if sCondicion <> '' then
      sCondicion := sCondicion + ' and' + sLineBreak + '     ';
    sCondicion := sCondicion + '(Promocion.Fecha < ' +
      Dia(ARegla.Hasta + 1) + ')';
  end;
  if ARegla.Empresa <> '' then
  begin
    if not TRegEx.IsMatch(ARegla.Empresa, '^[\w .-]+$') or
      not TRegEx.IsMatch(ARegla.Almacen, '^[\w .-]*$') or
      (sCondicion = '') then
      raise EArgumentException.Create('Ámbito de campaña no válido.');
    sCondicion := sCondicion + ' and (Promocion.Empresa = ' +
      QuotedStr(ARegla.Empresa) + ')';
    if ARegla.Almacen <> '' then
      sCondicion := sCondicion + ' and (Promocion.Almacen = ' +
        QuotedStr(ARegla.Almacen) + ')';
  end;
  if sCondicion <> '' then
    sLlamada := 'if ' + sCondicion + ' then' + sLineBreak + '    ' +
      sLlamada;
  Result := 'begin' + sLineBreak + '  ' + sLlamada + sLineBreak + 'end.' +
    sLineBreak;
end;

// Lee la regla que escribió el asistente. Si el código se ha cambiado a
// mano devuelve False: sus fechas pueden significar otra cosa.
function LeerReglaPromocion(const ACodigo: string;
  out ARegla: TReglaPromocion): Boolean;

  function SinEspacios(const ATexto: string): string;
  begin
    Result := TRegEx.Replace(ATexto, '\s+', '');
  end;

  function Ambito(const ACampo: string): string;
  var
    Coincidencia: TMatch;
  begin
    Result := '';
    Coincidencia := TRegEx.Match(ACodigo, 'Promocion\.' + ACampo +
      ' = ''([\w .-]+)''');
    if Coincidencia.Success then
      Result := Coincidencia.Groups[1].Value;
  end;

  function Fecha(const AComparacion: string): TDateTime;
  var
    oFecha: TMatch;
  begin
    Result := 0;
    oFecha := TRegEx.Match(ACodigo, 'Promocion\.Fecha\s*' + AComparacion +
      '\s*EncodeDate\((\d+),\s*(\d+),\s*(\d+)\)');
    if oFecha.Success then
      Result := EncodeDate(StrToInt(oFecha.Groups[1].Value),
        StrToInt(oFecha.Groups[2].Value), StrToInt(oFecha.Groups[3].Value));
  end;

var
  oGrupos: TMatch;
begin
  ARegla := Default(TReglaPromocion);
  oGrupos := TRegEx.Match(ACodigo,
    'Promocion\.Grupos\((\d+),\s*(\d+),\s*([\d.]+),');
  if oGrupos.Success then
  begin
    ARegla.UnidadesGrupo := StrToInt(oGrupos.Groups[1].Value);
    ARegla.UnidadesPagadas := ARegla.UnidadesGrupo -
      StrToInt(oGrupos.Groups[2].Value);
    ARegla.Porcentaje := StrToFloat(oGrupos.Groups[3].Value,
      TFormatSettings.Invariant);
  end
  else
  begin
    oGrupos := TRegEx.Match(ACodigo,
      'Promocion\.ValeDescuento\(''([\w .-]+)'',\s*([\d.]+)\)');
    if oGrupos.Success then
    begin
      ARegla.FamiliaCanje := oGrupos.Groups[1].Value;
      ARegla.Porcentaje := StrToFloat(oGrupos.Groups[2].Value,
        TFormatSettings.Invariant);
    end;
  end;
  Result := oGrupos.Success;
  if Result then
  begin
    ARegla.Empresa := Ambito('Empresa');
    ARegla.Almacen := Ambito('Almacen');
    ARegla.Desde := Fecha('>=');
    ARegla.Hasta := Fecha('<');
    if ARegla.Hasta > 0 then
      ARegla.Hasta := ARegla.Hasta - 1;
    Result := ((ARegla.Empresa = '') or (ARegla.Desde > 0)) and
      (SinEspacios(CodigoReglaPromocion(ARegla)) = SinEspacios(ACodigo));
  end;
end;

function CodigoProyectoTPV(const AProyecto: string): string;
var
  oArchivos, oCodigo: TJSONValue;
begin
  Result := '';
  oArchivos := TJSONObject.ParseJSONValue(AProyecto);
  try
    if oArchivos is TJSONObject then
    begin
      // GetValue<string> tomaría el punto del nombre por una ruta.
      oCodigo := TJSONObject(oArchivos).Values[
        LowerCase(UnidadPromocionTpv) + '.psc'];
      if Assigned(oCodigo) then
        Result := oCodigo.Value;
    end;
  finally
    oArchivos.Free;
  end;
end;

function VigenciaPromocion(const AProyecto: string; AHoy: TDateTime): string;
var
  rRegla: TReglaPromocion;
  sCodigo: string;
begin
  Result := '';
  sCodigo := CodigoProyectoTPV(AProyecto);
  if LeerReglaPromocion(sCodigo, rRegla) then
  begin
    if (rRegla.Desde > 0) and (rRegla.Hasta > 0) then
      Result := Format(SVigenciaPromocionEntre,
        [DateToStr(rRegla.Desde), DateToStr(rRegla.Hasta)])
    else if rRegla.Desde > 0 then
      Result := Format(SVigenciaPromocionDesde, [DateToStr(rRegla.Desde)])
    else if rRegla.Hasta > 0 then
      Result := Format(SVigenciaPromocionHasta, [DateToStr(rRegla.Hasta)]);
    if rRegla.Desde > AHoy then
      Result := Format(SVigenciaPromocionFutura, [Result])
    else if (rRegla.Hasta > 0) and (rRegla.Hasta < Trunc(AHoy)) then
      Result := Format(SVigenciaPromocionTerminada, [Result]);
  end
  else if ContainsText(sCodigo, 'Promocion.Fecha') then
    Result := SVigenciaPromocionPropia;
end;

procedure TfrmAsistentePromocion.Preparar;
const
  ALTO_FILA = 34;
  ANCHO = 470;
  IZQUIERDA_EDITOR = 250;
var
  iFila: Integer;
  oAyuda: TcxLabel;
  oCancelar: TcxButton;

  procedure Colocar(AEditor: TcxControl; const ARotulo: string;
    AAncho: Integer);
  var
    oRotulo: TcxLabel;
  begin
    oRotulo := TcxLabel.Create(Self);
    oRotulo.Parent := Self;
    oRotulo.Transparent := True;
    oRotulo.Left := ScaleValue(12);
    oRotulo.Top := ScaleValue(16 + iFila * ALTO_FILA);
    oRotulo.Caption := ARotulo;
    AEditor.Parent := Self;
    AEditor.SetBounds(ScaleValue(IZQUIERDA_EDITOR),
      ScaleValue(12 + iFila * ALTO_FILA), ScaleValue(AAncho),
      ScaleValue(26));
    Inc(iFila);
  end;

  function Numero(AMinimo, AMaximo, AValor: Double): TcxSpinEdit;
  begin
    Result := TcxSpinEdit.Create(Self);
    Result.Properties.AssignedValues.MinValue := True;
    Result.Properties.MinValue := AMinimo;
    Result.Properties.MaxValue := AMaximo;
    Result.Value := AValor;
  end;

begin
  Caption := STituloAsistentePromocion;
  BorderStyle := bsDialog;
  Position := poScreenCenter;
  ClientWidth := ScaleValue(ANCHO);
  ClientHeight := ScaleValue(380);
  iFila := 0;
  FNombre := TcxTextEdit.Create(Self);
  FNombre.Properties.MaxLength := LongitudNombreConsultoria;
  Colocar(FNombre, SEtiquetaNombrePromocion, 208);
  FUnidades := Numero(1, 999, 3);
  Colocar(FUnidades, SEtiquetaUnidadesPromocion, 90);
  FPagadas := Numero(0, 998, 2);
  Colocar(FPagadas, SEtiquetaPagadasPromocion, 90);
  FPorcentaje := Numero(0, 100, 100);
  FPorcentaje.Properties.ValueType := vtFloat;
  Colocar(FPorcentaje, SEtiquetaPorcentajePromocion, 90);
  FDesde := TcxDateEdit.Create(Self);
  Colocar(FDesde, SEtiquetaDesdePromocion, 130);
  FHasta := TcxDateEdit.Create(Self);
  Colocar(FHasta, SEtiquetaHastaPromocion, 130);
  oAyuda := TcxLabel.Create(Self);
  oAyuda.Parent := Self;
  oAyuda.Transparent := True;
  oAyuda.AutoSize := False;
  oAyuda.Properties.WordWrap := True;
  oAyuda.SetBounds(ScaleValue(12), ScaleValue(18 + iFila * ALTO_FILA),
    ScaleValue(ANCHO - 24), ScaleValue(108));
  oAyuda.Caption := SAyudaAsistentePromocion;
  FSiguiente := TcxButton.Create(Self);
  FSiguiente.Parent := Self;
  FSiguiente.SetBounds(ScaleValue(168), ScaleValue(336), ScaleValue(170),
    ScaleValue(33));
  FSiguiente.Caption := SBotonArticulosAsistentePromocion;
  FSiguiente.Default := True;
  FSiguiente.OnClick := Aceptar;
  oCancelar := TcxButton.Create(Self);
  oCancelar.Parent := Self;
  oCancelar.SetBounds(ScaleValue(346), ScaleValue(336), ScaleValue(112),
    ScaleValue(33));
  oCancelar.Caption := TextoConsultoria('Cancelar');
  oCancelar.Cancel := True;
  oCancelar.ModalResult := mrCancel;
  ActiveControl := FNombre;
end;

function TfrmAsistentePromocion.Regla: TReglaPromocion;

  function Dia(AEditor: TcxDateEdit): TDateTime;
  begin
    Result := 0;
    if not VarIsNull(AEditor.EditValue) then
      Result := Trunc(AEditor.Date);
  end;

begin
  Result := Default(TReglaPromocion);
  Result.UnidadesGrupo := FUnidades.Value;
  Result.UnidadesPagadas := FPagadas.Value;
  Result.Porcentaje := FPorcentaje.Value;
  Result.Desde := Dia(FDesde);
  Result.Hasta := Dia(FHasta);
end;

function TfrmAsistentePromocion.DatosCorrectos: Boolean;
var
  oFoco: TWinControl;
  rRegla: TReglaPromocion;
  sError, sNombre: string;
begin
  rRegla := Regla;
  sNombre := Trim(FNombre.Text);
  sError := '';
  oFoco := FNombre;
  if sNombre = '' then
    sError := SErrorNombrePromocionVacio
  else if FRepositorio.VersionProyecto(sNombre) <> 0 then
    sError := Format(SErrorNombrePromocionRepetido, [sNombre])
  else if rRegla.UnidadesPagadas >= rRegla.UnidadesGrupo then
  begin
    sError := SErrorUnidadesPromocion;
    oFoco := FPagadas;
  end
  else if (rRegla.Porcentaje <= 0) or (rRegla.Porcentaje > 100) then
  begin
    sError := SErrorPorcentajePromocion;
    oFoco := FPorcentaje;
  end
  else if (rRegla.Desde > 0) and (rRegla.Hasta > 0) and
    (rRegla.Hasta < rRegla.Desde) then
  begin
    sError := SErrorFechasPromocion;
    oFoco := FHasta;
  end;
  Result := sError = '';
  if not Result then
  begin
    ShowMessage_fza(sError);
    if oFoco.CanFocus then
      oFoco.SetFocus;
  end;
end;

procedure TfrmAsistentePromocion.Aceptar(Sender: TObject);
begin
  // Con Intro el foco sigue en el editor y su valor aún no está aceptado.
  if FSiguiente.CanFocus then
    FSiguiente.SetFocus;
  if DatosCorrectos then
    ModalResult := mrOk;
end;

function ProyectoPromocion(const APlantilla, ACodigo: string): string;
const
  ARCHIVO_PROYECTO = 'pagina.ssproj';
var
  iArchivos: Integer;
  oArchivos: TJSONObject;
  oProyecto: TStringList;
begin
  oArchivos := TJSONObject.ParseJSONValue(APlantilla) as TJSONObject;
  oProyecto := TStringList.Create;
  try
    oArchivos.AddPair(LowerCase(UnidadPromocionTpv) + '.psc', ACodigo);
    // El diseñador solo carga las unidades que constan en el proyecto.
    oProyecto.Text := oArchivos.GetValue(ARCHIVO_PROYECTO).Value;
    iArchivos := StrToInt(oProyecto.Values['FileCount']) + 1;
    oProyecto.Values['FileCount'] := IntToStr(iArchivos);
    oProyecto.Values['MainUnit'] := UnidadPromocionTpv;
    oProyecto.Insert(oProyecto.IndexOfName('FileCount'),
      Format('File%d=%s.psc', [iArchivos, LowerCase(UnidadPromocionTpv)]));
    oArchivos.RemovePair(ARCHIVO_PROYECTO).Free;
    oArchivos.AddPair(ARCHIVO_PROYECTO, oProyecto.Text);
    Result := oArchivos.ToJSON;
  finally
    oProyecto.Free;
    oArchivos.Free;
  end;
end;

procedure ComprobarRegla(const AProyecto: string);
var
  oPromocion: TPromocionConsultoria;
begin
  oPromocion := TPromocionConsultoria.Create(nil);
  try
    ProcesarPromocionConsultoria(AProyecto, oPromocion, False);
  finally
    oPromocion.Free;
  end;
end;

procedure ComprobarSolapamiento(ARepositorio: TRepositorioPaginas;
  const Filtro: TFiltroCatalogoIA; Asignados, Codigos: TStringList;
  var Conflicto: string; Hasta: TDateTime);
var
  Previa: TPaginaExtension;
  Regla: TReglaPromocion;
  Codigo: string;
begin
  for Previa in ARepositorio.PromocionesTpvPublicadas do
    if StartsText('IA TPV ', Previa.Nombre) and
      LeerReglaPromocion(CodigoProyectoTPV(Previa.Proyecto), Regla) and
      SameText(Regla.Empresa, Filtro.Empresa) and
      ((Regla.Almacen = '') or (Filtro.Almacen = '') or
      SameText(Regla.Almacen, Filtro.Almacen)) and
      (Regla.Desde <= Hasta) and
      (Regla.Hasta >= Filtro.Hoy) then
    begin
      Codigos.CommaText := Previa.ArticulosPromocion;
      if not Previa.LimitarArticulosPromocion then
        Conflicto := Previa.Nombre;
      for Codigo in Codigos do
        if Asignados.IndexOf(Codigo) >= 0 then
          Conflicto := Previa.Nombre;
    end;
  if Conflicto <> '' then
    raise EInvalidOpException.Create('Solapamiento de promociones.');
end;

function PublicarCampanaIA(Repo: TRepositorioPaginas;
  const Plantilla: string; const A: TCampanaIA): string;
var
  Pagina: TPaginaExtension;
  Regla: TReglaPromocion;
  Filtro: TFiltroCatalogoIA;
  Asignados, Codigos: TStringList;
  Texto, Conflicto: string;
  Motor: TPromocionConsultoria;
  Linea: TLineaPromocionTpv;

  procedure Probar(const Empresa, Almacen: string; Fecha: TDateTime;
    Activa: Boolean);
  begin
    Motor.Cargar([Linea], Empresa, Almacen, Fecha, A.Codigos, True,
      Pagina.EmitirValePromocion);
    ProcesarPromocionConsultoria(Pagina.Proyecto, Motor, True);
    if not Activa then
    begin
      if (Motor.Total <> 0) or (Length(Motor.Vales) <> 0) then
        raise EArgumentException.Create('Revisa el alcance de la campaña.');
    end
    else if Pagina.EmitirValePromocion then
    begin
      if (Length(Motor.Vales) <> 1) or (Motor.Total <> 0) or
        (Motor.Vales[0].Familia <> A.Canje) or
        (Motor.Vales[0].Porcentaje <> A.Porcentaje) then
        raise EArgumentException.Create('Comprueba la regla del vale.');
    end
    else if Motor.Total <> 2 * A.Porcentaje then
      raise EArgumentException.Create('Revisa el descuento de la campaña.');
  end;

begin
  Regla := Default(TReglaPromocion);
  Regla.UnidadesGrupo := 1;
  Regla.Porcentaje := A.Porcentaje;
  Regla.Empresa := A.Empresa;
  Regla.Almacen := A.Almacen;
  Regla.Desde := A.Desde;
  Regla.Hasta := A.Hasta;
  Regla.FamiliaCanje := A.Canje;
  Pagina := Default(TPaginaExtension);
  Texto := ' descuento ';
  if A.Canje <> '' then
    Texto := ' vale ';
  Pagina.Nombre := 'IA TPV ' + FormatDateTime('yyyymmdd', A.Desde) +
    Texto + CurrToStr(A.Porcentaje) + ' ' + Copy(TGUID.NewGuid.ToString, 2, 8);
  Pagina.Grupo := Pagina.Nombre;
  Pagina.Tipo := Tabla;
  Pagina.Clase := 'Funcionalidad';
  Pagina.Entrada := UnidadPromocionTpv;
  Pagina.LimitarArticulosPromocion := True;
  Pagina.ArticulosPromocion := A.Codigos;
  Pagina.EmitirValePromocion := A.Canje <> '';
  Pagina.Proyecto := ProyectoPromocion(Plantilla, CodigoReglaPromocion(Regla));
  Filtro := Default(TFiltroCatalogoIA);
  Filtro.Hoy := A.Desde;
  Filtro.Empresa := A.Empresa;
  Filtro.Almacen := A.Almacen;
  Asignados := TStringList.Create;
  Codigos := TStringList.Create;
  Motor := TPromocionConsultoria.Create(nil);
  try
    Asignados.StrictDelimiter := True;
    Asignados.CommaText := A.Codigos;
    Asignados.Sorted := True;
    Codigos.StrictDelimiter := True;
    Linea := Default(TLineaPromocionTpv);
    Linea.Articulo := Asignados[0];
    Linea.Cantidad := 2;
    Linea.Precio := 100;
    Probar(A.Empresa, A.Almacen, A.Desde, True);
    Probar(A.Empresa, A.Almacen, A.Hasta + 0.99, True);
    Probar(A.Empresa, A.Almacen, A.Hasta + 1, False);
    Probar(A.Empresa + '_', A.Almacen, A.Desde, False);
    if A.Almacen <> '' then
      Probar(A.Empresa, A.Almacen + '_', A.Desde, False);
    Linea.Articulo := TGUID.NewGuid.ToString;
    Probar(A.Empresa, A.Almacen, A.Desde, False);
    Conflicto := '';
    try
      Repo.PublicarPromocionesNuevas([Pagina],
        procedure
        begin
          ComprobarSolapamiento(Repo, Filtro, Asignados, Codigos,
            Conflicto, A.Hasta);
        end, Pagina.EmitirValePromocion);
      Result := 'Campaña publicada «' + Pagina.Nombre + '».' + sLineBreak +
        Copy(A.Resumen, 1, 1500);
    except
      on E: EInvalidOpException do
        if Conflicto <> '' then
          Result := 'Cancelada por coincidencia con «' + Conflicto + '».'
        else
          raise;
    end;
  finally
    Motor.Free;
    Codigos.Free;
    Asignados.Free;
  end;
end;

// Las reglas se construyen aquí con dos porcentajes fijos. El modelo no
// aporta código, referencias, ámbitos ni fechas.
function PublicarLoteAsistente(ARepositorio: TRepositorioPaginas;
  const APlantilla: string; const ALote: TCatalogoIA): string;
var
  Paginas: TArray<TPaginaExtension>;
  Asignados, Codigos: TStringList;
  Fila: TCandidatoIA;
  Conflicto, Nombres: string;
  Filtro: TFiltroCatalogoIA;

  procedure VerificarTicket(const APagina: TPaginaExtension;
    ADescuento: Integer);
  var
    Motor: TPromocionConsultoria;
    Linea: TLineaPromocionTpv;

    procedure Probar(const AEmpresa, AAlmacen: string;
      AFecha: TDateTime; AEsperado: Currency);
    begin
      Motor.Cargar([Linea], AEmpresa, AAlmacen, AFecha,
        APagina.ArticulosPromocion, True);
      ProcesarPromocionConsultoria(APagina.Proyecto, Motor, True);
      if Motor.Total <> AEsperado then
        raise EInvalidOpException.Create('Revisa la regla de promoción.');
    end;

  begin
    Motor := TPromocionConsultoria.Create(nil);
    try
      Linea := Default(TLineaPromocionTpv);
      Linea.Articulo := Codigos[0];
      Linea.Precio := 100;
      Linea.Cantidad := 2;
      Probar(ALote.Filtro.Empresa, ALote.Filtro.Almacen,
        ALote.Filtro.Hoy, ADescuento);
      Probar(ALote.Filtro.Empresa, ALote.Filtro.Almacen,
        ALote.Filtro.Hoy + 6.9, ADescuento);
      Probar(ALote.Filtro.Empresa, ALote.Filtro.Almacen,
        ALote.Filtro.Hoy + 7, 0);
      Probar(ALote.Filtro.Empresa + '_', ALote.Filtro.Almacen,
        ALote.Filtro.Hoy, 0);
      if ALote.Filtro.Almacen <> '' then
        Probar(ALote.Filtro.Empresa, ALote.Filtro.Almacen + '_',
          ALote.Filtro.Hoy, 0);
      Linea.Articulo := TGUID.NewGuid.ToString;
      Probar(ALote.Filtro.Empresa, ALote.Filtro.Almacen,
        ALote.Filtro.Hoy, 0);
    finally
      Motor.Free;
    end;
  end;

  procedure Preparar(ADescuento: Integer);
  var
    Pagina: TPaginaExtension;
    Regla: TReglaPromocion;
    Articulo: TCandidatoIA;
  begin
    Codigos.Clear;
    for Articulo in ALote.Filas do
      if Articulo.Descuento(ALote.Filtro) = ADescuento then
        Codigos.Add(Articulo.Codigo);
    if Codigos.Count > 0 then
    begin
      Regla := Default(TReglaPromocion);
      Regla.UnidadesGrupo := 2;
      Regla.UnidadesPagadas := 1;
      Regla.Porcentaje := ADescuento;
      Regla.Desde := ALote.Filtro.Hoy;
      Regla.Hasta := Regla.Desde + 6;
      Regla.Empresa := ALote.Filtro.Empresa;
      Regla.Almacen := ALote.Filtro.Almacen;
      Pagina := Default(TPaginaExtension);
      Pagina.Nombre := 'IA TPV ' + FormatDateTime('yyyymmdd', Regla.Desde) +
        ' segunda ' + IntToStr(ADescuento) + ' ' +
        Copy(TGUID.NewGuid.ToString, 2, 8);
      Pagina.Grupo := Pagina.Nombre;
      Pagina.Tipo := Tabla;
      Pagina.Clase := 'Funcionalidad';
      Pagina.Entrada := UnidadPromocionTpv;
      Pagina.LimitarArticulosPromocion := True;
      Pagina.ArticulosPromocion := Codigos.CommaText;
      Pagina.Proyecto := ProyectoPromocion(APlantilla,
        CodigoReglaPromocion(Regla));
      VerificarTicket(Pagina, ADescuento);
      Paginas := Paginas + [Pagina];
      Nombres := Nombres + sLineBreak + Pagina.Nombre + ' · ' +
        IntToStr(Codigos.Count) + ' artículos';
    end;
  end;


begin
  if not ARepositorio.PuedeDisenar or (ALote.Filtro.Hoy <> Date) or
    not ALote.MismoLote(ALote) then
    raise EInvalidOpException.Create('Lote caducado o sin permiso.');
  Paginas := nil;
  Nombres := '';
  Conflicto := '';
  Filtro := ALote.Filtro;
  Asignados := TStringList.Create;
  Codigos := TStringList.Create;
  try
    Asignados.Sorted := True;
    Asignados.Duplicates := dupError;
    Codigos.StrictDelimiter := True;
    for Fila in ALote.Filas do
      Asignados.Add(Fila.Codigo);
    Preparar(10);
    Preparar(20);
    try
      ARepositorio.PublicarPromocionesNuevas(Paginas,
        procedure
        begin
          ComprobarSolapamiento(ARepositorio, Filtro, Asignados,
            Codigos, Conflicto, Filtro.Hoy + 6);
        end);
      Result := Format('Publicadas %d campañas para %d artículos.',
        [Length(Paginas), Length(ALote.Filas)]) + Nombres + sLineBreak +
        ALote.ResumenLote;
    except
      on E: EInvalidOpException do
        if Conflicto <> '' then
          Result := 'Lote cancelado. Ya hay artículos en la campaña «' +
            Conflicto + '». Revisa Consultoría.'
        else
          raise;
    end;
  finally
    Codigos.Free;
    Asignados.Free;
  end;
end;

procedure GuardarYPublicar(ARepositorio: TRepositorioPaginas;
  const APagina: TPaginaExtension);
var
  aElementos: TArray<TPaginaExtension>;
  eBoton: TMsgDlgBtn;
  eTipo: TMsgDlgType;
  iVersion: Integer;
  sPregunta: string;
begin
  ComprobarRegla(APagina.Proyecto);
  aElementos := [APagina];
  iVersion := 0;
  ARepositorio.GuardarProyecto(APagina.Nombre, APagina.Proyecto, iVersion,
    aElementos);
  sPregunta := Format(SPreguntaPublicarPromocion, [APagina.Nombre]);
  eTipo := mtConfirmation;
  eBoton := mbYes;
  if APagina.PromocionSinArticulos then
  begin
    sPregunta := sPregunta + sLineBreak + sLineBreak +
      Format(SAvisoPromocionSinArticulos, [APagina.Nombre]);
    eTipo := mtWarning;
    eBoton := mbNo;
  end;
  if MessageDlg_fza(sPregunta, eTipo, [mbYes, mbNo], 0, eBoton) = mrYes then
    ARepositorio.CambiarPublicacion(aElementos, True);
end;

function CrearPromocionConAsistente(AOwner: TComponent;
  ARepositorio: TRepositorioPaginas; const APlantilla: string;
  const ANombre: string; ALleva, APaga: Integer; ADescuento: Double): Boolean;
var
  oVentana: TfrmAsistentePromocion;
  rPagina: TPaginaExtension;
begin
  oVentana := TfrmAsistentePromocion.Create(AOwner);
  try
    oVentana.FRepositorio := ARepositorio;
    oVentana.Preparar;
    if ANombre <> '' then
    begin
      oVentana.FNombre.Text := ANombre;
      oVentana.FUnidades.Value := ALleva;
      oVentana.FPagadas.Value := APaga;
      oVentana.FPorcentaje.Value := ADescuento;
    end;
    Result := oVentana.ShowModal = mrOk;
    if Result then
    begin
      rPagina := Default(TPaginaExtension);
      rPagina.Nombre := Trim(oVentana.FNombre.Text);
      rPagina.Grupo := rPagina.Nombre;
      rPagina.Tipo := Tabla;
      rPagina.Clase := 'Funcionalidad';
      rPagina.Entrada := UnidadPromocionTpv;
      rPagina.LimitarArticulosPromocion := True;
      rPagina.Proyecto := ProyectoPromocion(APlantilla,
        CodigoReglaPromocion(oVentana.Regla));
      // Un descuento no emite vales: esa casilla no se ofrece aquí.
      Result := EditarArticulosPromocion(AOwner, ARepositorio, rPagina,
        False);
    end;
  finally
    oVentana.Free;
  end;
  if Result then
    GuardarYPublicar(ARepositorio, rPagina);
end;

end.
