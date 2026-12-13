unit inLibPromocionConsultoria;

interface

uses
  System.Classes;

const
  UnidadPromocionTpv = 'PromocionTPV';

type
  TLineaPromocionTpv = record
    Articulo, Familia: string;
    Cantidad, Precio: Currency;
  end;

  TRestriccionValePromocion = record
    Familia, Articulos: string;
  end;

  TPromocionConsultoria = class(TComponent)
  private
    FLineas: TArray<TLineaPromocionTpv>;
    FElegibles: TArray<Boolean>;
    FDescuentos, FUnidades: TArray<Currency>;
    FImportesSinRedondear: TArray<Extended>;
    FEmpresa, FAlmacen: string;
    FFecha: TDateTime;
    FEsVale, FReevaluandoVale: Boolean;
    FVales: TArray<TRestriccionValePromocion>;
    FInstruccionesRestantes: Integer;
    procedure ComprobarLimite(Sender: TObject);
    function Linea(AIndice: Integer): TLineaPromocionTpv;
    procedure Emitir(const ARestriccion: TRestriccionValePromocion;
      ACantidad: Integer);
  public
    procedure Cargar(const ALineas: TArray<TLineaPromocionTpv>;
      const AEmpresa, AAlmacen: string; AFecha: TDateTime;
      const AAsignados: string = ''; ALimitarArticulos: Boolean = False;
      AEsVale: Boolean = False; AReevaluandoVale: Boolean = False);
    function Total: Currency;
    property Descuentos: TArray<Currency> read FDescuentos;
    property Vales: TArray<TRestriccionValePromocion> read FVales;
  published
    function NumeroLineas: Integer;
    function EsElegible(AIndice: Integer): Boolean;
    function Articulo(AIndice: Integer): string;
    function Familia(AIndice: Integer): string;
    function Cantidad(AIndice: Integer): Currency;
    function Precio(AIndice: Integer): Currency;
    procedure Descontar(AIndice: Integer; AUnidades, APorcentaje: Currency);
    procedure Grupos(AUnidadesGrupo, AUnidadesBonificadas: Integer;
      APorcentaje: Currency; const AArticulos: string; AMasCaro: Boolean);
    procedure Parejas(APorcentaje: Currency; const AArticulos: string;
      AMasCaro: Boolean);
    procedure EmitirVales(const AFamilia: string; ACantidad: Integer);
    procedure EmitirValesArticulos(const AArticulos: string;
      ACantidad: Integer);
    property EsVale: Boolean read FEsVale;
    property Empresa: string read FEmpresa;
    property Almacen: string read FAlmacen;
    property Fecha: TDateTime read FFecha;
  end;

procedure ProcesarPromocionConsultoria(const AProyecto: string;
  APromocion: TPromocionConsultoria; AEjecutar: Boolean);

implementation

uses
  inLibColeccionesScripter,
  System.SysUtils, System.JSON, System.Math, System.Generics.Collections,
  System.Generics.Defaults, System.TypInfo, atScript, atPascal,
  Vcl.ScripterInit,
  inLibErroresBBDD, inLibIdiomaConsultoria, inLibRedondeo;

const
  MaxInstruccionesPromocion = 1000000;

procedure TPromocionConsultoria.ComprobarLimite(Sender: TObject);
begin
  Dec(FInstruccionesRestantes);
  if FInstruccionesRestantes <= 0 then
    raise EValidacionBBDD.Create(TextoConsultoria(
      'La regla de promoción del TPV ha superado el límite de ejecución.'));
end;

procedure TPromocionConsultoria.Cargar(
  const ALineas: TArray<TLineaPromocionTpv>;
  const AEmpresa, AAlmacen: string; AFecha: TDateTime;
  const AAsignados: string;
  ALimitarArticulos, AEsVale, AReevaluandoVale: Boolean);
var
  oAsignados: TStringList;
  i: Integer;
begin
  FLineas := ALineas;
  FEsVale := AEsVale;
  FReevaluandoVale := AReevaluandoVale;
  FVales := nil;
  SetLength(FElegibles, Length(FLineas));
  oAsignados := TStringList.Create;
  try
    oAsignados.StrictDelimiter := True;
    oAsignados.CommaText := AAsignados;
    oAsignados.Sorted := True;
    for i := 0 to High(FLineas) do
      FElegibles[i] := (FLineas[i].Articulo <> '') and
        (FLineas[i].Cantidad > 0) and (FLineas[i].Precio > 0) and
        ((not ALimitarArticulos) or
        (oAsignados.IndexOf(FLineas[i].Articulo) >= 0));
  finally
    oAsignados.Free;
  end;
  FDescuentos := nil;
  FUnidades := nil;
  FImportesSinRedondear := nil;
  SetLength(FDescuentos, Length(ALineas));
  SetLength(FUnidades, Length(ALineas));
  SetLength(FImportesSinRedondear, Length(ALineas));
  FEmpresa := AEmpresa;
  FAlmacen := AAlmacen;
  FFecha := AFecha;
end;

function TPromocionConsultoria.Linea(AIndice: Integer): TLineaPromocionTpv;
begin
  if (AIndice < 1) or (AIndice > Length(FLineas)) then
    raise EValidacionBBDD.Create(TextoConsultoria(
      'El número de línea de la promoción está fuera del ticket.'));
  Result := FLineas[AIndice - 1];
end;

function TPromocionConsultoria.NumeroLineas: Integer;
begin
  Result := Length(FLineas);
end;

function TPromocionConsultoria.EsElegible(AIndice: Integer): Boolean;
begin
  Linea(AIndice);
  Result := FElegibles[AIndice - 1];
end;

function TPromocionConsultoria.Articulo(AIndice: Integer): string;
begin
  Result := Linea(AIndice).Articulo;
end;

function TPromocionConsultoria.Familia(AIndice: Integer): string;
begin
  Result := Linea(AIndice).Familia;
end;

function TPromocionConsultoria.Cantidad(AIndice: Integer): Currency;
begin
  Result := Linea(AIndice).Cantidad;
end;

function TPromocionConsultoria.Precio(AIndice: Integer): Currency;
begin
  Result := Linea(AIndice).Precio;
end;

function TPromocionConsultoria.Total: Currency;
var
  n: Currency;
begin
  Result := 0;
  for n in FDescuentos do
    Result := Result + n;
end;

procedure TPromocionConsultoria.Descontar(AIndice: Integer;
  AUnidades, APorcentaje: Currency);
var
  oLinea: TLineaPromocionTpv;
  i: Integer;
begin
  oLinea := Linea(AIndice);
  i := AIndice - 1;
  if (APorcentaje <= 0) or (APorcentaje > 100) or (AUnidades <= 0) or
    (FUnidades[i] + AUnidades > oLinea.Cantidad) or (oLinea.Precio <= 0) or
    (oLinea.Articulo = '') then
    raise EValidacionBBDD.Create(TextoConsultoria(
      'Revise las unidades y el porcentaje de la promoción del TPV.'));
  if FEsVale then
    raise EValidacionBBDD.Create(TextoConsultoria(
      'Una regla de vale debe usar EmitirVales.'));
  if not FElegibles[i] then
    Exit;
  FUnidades[i] := FUnidades[i] + AUnidades;
  FImportesSinRedondear[i] := FImportesSinRedondear[i] +
    oLinea.Precio * AUnidades * APorcentaje / 100;
  FDescuentos[i] := RedondearDecimales(FImportesSinRedondear[i], 2);
end;

procedure TPromocionConsultoria.Emitir(
  const ARestriccion: TRestriccionValePromocion; ACantidad: Integer);
var
  i, iAntes: Integer;
  nUnidades: Currency;
begin
  nUnidades := 0;
  for i := 0 to High(FLineas) do
    if FElegibles[i] then
      nUnidades := nUnidades + FLineas[i].Cantidad;
  if FReevaluandoVale and (ACantidad > 0) then
  begin
    ACantidad := Min(ACantidad, Max(0, Trunc(nUnidades) - Length(FVales)));
    if ACantidad = 0 then
      Exit;
  end;
  if not FEsVale or (ACantidad <= 0) or
     (Length(FVales) + ACantidad > nUnidades) then
    raise EValidacionBBDD.Create(TextoConsultoria(
      'Revise la modalidad, la familia y la cantidad de vales.'));
  iAntes := Length(FVales);
  SetLength(FVales, iAntes + ACantidad);
  for i := iAntes to High(FVales) do
    FVales[i] := ARestriccion;
end;

procedure TPromocionConsultoria.EmitirVales(const AFamilia: string;
  ACantidad: Integer);
var
  oRestriccion: TRestriccionValePromocion;
begin
  oRestriccion.Familia := Trim(AFamilia);
  if (oRestriccion.Familia = '') or (Length(oRestriccion.Familia) > 20) then
    raise EValidacionBBDD.Create(TextoConsultoria(
      'Revise la modalidad, la familia y la cantidad de vales.'));
  Emitir(oRestriccion, ACantidad);
end;

procedure TPromocionConsultoria.EmitirValesArticulos(
  const AArticulos: string; ACantidad: Integer);
var
  oRestriccion: TRestriccionValePromocion;
  oLista: TStringList;
  i: Integer;
begin
  oLista := TStringList.Create;
  try
    oLista.StrictDelimiter := True;
    oLista.CommaText := AArticulos;
    for i := oLista.Count - 1 downto 0 do
      if Trim(oLista[i]) = '' then
        oLista.Delete(i)
      else
        oLista[i] := Trim(oLista[i]);
    if oLista.Count = 0 then
      raise EValidacionBBDD.Create(TextoConsultoria(
        'Indique los artículos por los que se podrá canjear el vale.'));
    oRestriccion.Articulos := oLista.CommaText;
    Emitir(oRestriccion, ACantidad);
  finally
    oLista.Free;
  end;
end;

procedure TPromocionConsultoria.Grupos(AUnidadesGrupo,
  AUnidadesBonificadas: Integer; APorcentaje: Currency;
  const AArticulos: string; AMasCaro: Boolean);
var
  oArticulos: TStringList;
  oOrden: TList<Integer>;
  i: Integer;
  iTotal, iCantidad, iPremiadas, iPosicion: Int64;
  iInicioBonificado: Integer;

  function BonificadasHasta(APosicion: Int64): Int64;
  begin
    Result := (APosicion div AUnidadesGrupo) * AUnidadesBonificadas +
      EnsureRange(APosicion mod AUnidadesGrupo - iInicioBonificado,
        Int64(0), Int64(AUnidadesBonificadas));
  end;
begin
  if (AUnidadesGrupo < 1) or (AUnidadesBonificadas < 1) or
    (AUnidadesBonificadas > AUnidadesGrupo) or
    (APorcentaje <= 0) or (APorcentaje > 100) then
    raise EValidacionBBDD.Create(TextoConsultoria(
      'Revise las unidades y el porcentaje de la promoción del TPV.'));
  oArticulos := TStringList.Create;
  oOrden := TList<Integer>.Create;
  try
    oArticulos.StrictDelimiter := True;
    oArticulos.DelimitedText := AArticulos;
    for i := 0 to oArticulos.Count - 1 do
      oArticulos[i] := Trim(oArticulos[i]);
    iTotal := 0;
    for i := 0 to High(FLineas) do
      if FElegibles[i] and
        (FLineas[i].Cantidad - FUnidades[i] >= 1) and
        ((oArticulos.Count = 0) or
        (oArticulos.IndexOf(FLineas[i].Articulo) >= 0)) then
      begin
        oOrden.Add(i);
        iTotal := iTotal + Trunc(FLineas[i].Cantidad - FUnidades[i]);
      end;
    oOrden.Sort(TComparer<Integer>.Construct(
      function(const A, B: Integer): Integer
      begin
        Result := CompareValue(FLineas[B].Precio, FLineas[A].Precio);
        if Result = 0 then
          Result := A - B;
      end));
    iTotal := (iTotal div AUnidadesGrupo) * AUnidadesGrupo;
    iPosicion := 0;
    iInicioBonificado := 0;
    if not AMasCaro then
      iInicioBonificado := AUnidadesGrupo - AUnidadesBonificadas;
    for i in oOrden do
    begin
      if iPosicion = iTotal then
        Break;
      iCantidad := Min(iTotal - iPosicion,
        Trunc(FLineas[i].Cantidad - FUnidades[i]));
      iPremiadas := BonificadasHasta(iPosicion + iCantidad) -
        BonificadasHasta(iPosicion);
      if iPremiadas > 0 then
        Descontar(i + 1, iPremiadas, APorcentaje);
      FUnidades[i] := FUnidades[i] + iCantidad - iPremiadas;
      Inc(iPosicion, iCantidad);
    end;
  finally
    oOrden.Free;
    oArticulos.Free;
  end;
end;

procedure TPromocionConsultoria.Parejas(APorcentaje: Currency;
  const AArticulos: string; AMasCaro: Boolean);
begin
  Grupos(2, 1, APorcentaje, AArticulos, AMasCaro);
end;

procedure ProcesarPromocionConsultoria(const AProyecto: string;
  APromocion: TPromocionConsultoria; AEjecutar: Boolean);
var
  oProyecto, oCodigo: TJSONValue;
  oMotor: TatPascalScripter;
begin
  oProyecto := TJSONObject.ParseJSONValue(AProyecto);
  try
    oCodigo := nil;
    if oProyecto is TJSONObject then
      oCodigo := TJSONObject(oProyecto).GetValue(
        LowerCase(UnidadPromocionTpv) + '.psc');
    if not (oCodigo is TJSONString) or (Trim(oCodigo.Value) = '') then
      raise EValidacionBBDD.Create(TextoConsultoria(
        'Falta la unidad PromocionTPV en el proyecto.'));
    oMotor := TMotorPascalViraCash.Create(nil);
    try
      oMotor.LibOptions.UseScriptFiles := False;
      oMotor.DefineClassByRTTI(TPromocionConsultoria, '', [mvPublished]);
      oMotor.AddObject('Promocion', APromocion);
      oMotor.SourceCode.Text := oCodigo.Value;
      oMotor.Compile;
      if AEjecutar then
      begin
        APromocion.FInstruccionesRestantes := MaxInstruccionesPromocion;
        oMotor.CallExecHookEvent := True;
        oMotor.OnExecHook := APromocion.ComprobarLimite;
        oMotor.Execute;
      end;
    finally
      oMotor.Free;
    end;
  finally
    oProyecto.Free;
  end;
end;

end.

