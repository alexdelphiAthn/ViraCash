unit inLibTrufaImpresion;

interface

uses
  Data.DB, frxClass, UniDataTrufaClasificacion;

function TextoFichaTrufa(ADatos: TDataSet): string;
function CrearFichaTrazabilidadTrufa(ADatos: TDataSet; const ALote: string;
  AIncluirCostes: Boolean; out ADetalle: string): TfrxReport;
procedure ImprimirTrufa(const ATitulo, ATexto: string;
  const ACodigo: string = '');
procedure ImprimirEtiquetasEnvase(ADatos: TDatosTrufa;
  const ACodigos: array of string);

implementation

uses
  System.Classes, System.SysUtils, System.StrUtils, System.Math,
  System.Generics.Collections, System.Generics.Defaults, Vcl.Graphics,
  frBaseGraphicsTypes, frxBarcod, frxBarcode, inLibEtiquetasImpresion;

type
  TEtiquetaTrufa = record
    Titulo, Texto, Codigo, LoteCampo: string;
  end;

function TextoFichaTrufa(ADatos: TDataSet): string;
var
  Marca: TBookmark;
  F: TField;
  Lineas: TStringList;
  Texto: string;
begin
  Lineas := TStringList.Create;
  ADatos.DisableControls;
  Marca := ADatos.GetBookmark;
  try
    ADatos.First;
    while not ADatos.Eof do
    begin
      Texto := '';
      for F in ADatos.Fields do
        if F.Visible and not F.IsNull and (F.AsString <> '') then
          Texto := Texto + F.FieldName + '  ' + F.AsString + '    ';
      Lineas.Add(WrapText(Trim(Texto), sLineBreak, [' '], 84));
      Lineas.Add('');
      ADatos.Next;
    end;
    Result := Lineas.Text;
  finally
    if ADatos.BookmarkValid(Marca) then
      ADatos.GotoBookmark(Marca);
    ADatos.FreeBookmark(Marca);
    ADatos.EnableControls;
    Lineas.Free;
  end;
end;

function CrearBanda(AInforme: TfrxReport; AAncho, AAlto: Double): TfrxReportTitle;
var
  Pagina: TfrxReportPage;
begin
  Pagina := TfrxReportPage.Create(AInforme);
  Pagina.CreateUniqueName;
  Pagina.SetDefaults;
  Pagina.LeftMargin := 8;
  Pagina.RightMargin := 8;
  Pagina.TopMargin := 6;
  Pagina.BottomMargin := 6;
  Pagina.PaperWidth := AAncho;
  Pagina.PaperHeight := AAlto;
  Result := TfrxReportTitle.Create(Pagina);
  Result.CreateUniqueName;
end;

procedure AgregarMemo(ABanda: TfrxReportTitle; const ATexto: string;
  AAncho, AY, AAlto, ATamano: Integer);
var
  Memo: TfrxMemoView;
begin
  Memo := TfrxMemoView.Create(ABanda);
  Memo.CreateUniqueName;
  Memo.AllowExpressions := False;
  Memo.SetBounds(0, AY, (AAncho - 16) * fr01cm, AAlto);
  Memo.Font.Name := 'Segoe UI';
  Memo.Font.Size := ATamano;
  Memo.Text := ATexto;
end;

function CrearFichaTrazabilidadTrufa(ADatos: TDataSet; const ALote: string;
  AIncluirCostes: Boolean; out ADetalle: string): TfrxReport;
const
  Ancho = 194;
  OrdenClasificacion: array[0..7] of string = ('Primera', 'Segunda',
    'Tercera', 'Trozos', 'Industria', 'Pérdida de peso', 'Desperdicio',
    'Otra merma');
var
  Informe: TfrxReport;
  Banda: TfrxReportTitle;
  Medidor: TfrxMemoView;
  Origenes, Clasificacion, Salidas, Costes: TList<TArray<string>>;
  OrigenesIncluidos: TDictionary<string, Byte>;
  Especies, Paises, Fechas, Historial: TStringList;
  Y, AltoUtil: Double;
  Tipo, Concepto, Categoria, Campo, Compra, Productor, Cliente: string;
  Referencia, Factura, LoteCampo, Cabecera: string;
  Marca: TBookmark;
  IndiceCategoria: Integer;

  function Valor(const ANombre: string): string;
  begin
    Result := ADatos.FieldByName(ANombre).AsString;
  end;

  function Peso(const ANombre: string): string;
  begin
    Result := FormatFloat('#,##0.000', ADatos.FieldByName(ANombre).AsFloat);
  end;

  procedure Incluir(ALista: TStringList; const ATexto: string);
  begin
    if (ATexto <> '') and (ALista.IndexOf(ATexto) < 0) then
      ALista.Add(ATexto);
  end;

  procedure NuevaPagina;
  var
    Meta: TfrxMemoView;
  begin
    Banda := CrearBanda(Informe, 210, 297);
    Banda.Height := AltoUtil;
    AgregarMemo(Banda, 'Ficha de trazabilidad', 210, 0, 30, 17);
    AgregarMemo(Banda, ALote, 210, 31, 32, 13);
    Meta := TfrxMemoView.Create(Banda);
    Meta.CreateUniqueName;
    Meta.AllowExpressions := False;
    Meta.SetBounds(0, 64, Ancho * fr01cm, 48);
    Meta.Font.Name := 'Segoe UI';
    Meta.Font.Size := 10;
    Meta.WordWrap := True;
    Meta.Text := Cabecera;
    Meta.Height := Max(22, Meta.CalcHeight + 4);
    Y := Meta.Top + Meta.Height + 15;
  end;

  procedure Tabla(const ATitulo: string; const ACabeceras: array of string;
    const AAnchos: array of Integer; AFilas: TList<TArray<string>>;
    const AVacio: string; AInterna: Boolean = False);
  var
    Fila: TArray<string>;
    Alto: Double;
    I: Integer;

    procedure FilaTabla(const ACeldas: array of string; AAlto: Double;
      ATitulos: Boolean);
    var
      Celda: TfrxMemoView;
      X: Double;
      Col: Integer;
    begin
      X := 0;
      for Col := Low(ACeldas) to High(ACeldas) do
      begin
        Celda := TfrxMemoView.Create(Banda);
        Celda.CreateUniqueName;
        Celda.SetBounds(X, Y, AAnchos[Col] * fr01cm, AAlto);
        Celda.AllowExpressions := False;
        Celda.WordWrap := True;
        Celda.Font.Name := Medidor.Font.Name;
        Celda.Font.Size := Medidor.Font.Size;
        Celda.GapX := Medidor.GapX;
        Celda.GapY := Medidor.GapY;
        Celda.Text := ACeldas[Col];
        if Col = High(ACeldas) then
          Celda.HAlign := haRight;
        if ATitulos then
        begin
          Celda.Color := $00EFEFEF;
          Celda.Font.Style := [fsBold];
        end;
        Celda.Frame.Typ := [ftBottom];
        Celda.Frame.Color := clSilver;
        X := X + Celda.Width;
      end;
      Y := Y + AAlto;
    end;

    procedure Titulos;
    begin
      AgregarMemo(Banda, ATitulo, 210, Round(Y), 24, 12);
      Y := Y + 27;
      if AFilas.Count > 0 then
        FilaTabla(ACabeceras, 24, True);
    end;

  begin
    if Y + 92 > AltoUtil then
      NuevaPagina;
    Titulos;
    if not AInterna then
    begin
      Historial.Add('');
      Historial.Add(ATitulo);
      if AFilas.Count > 0 then
        Historial.Add(string.Join(' · ', ACabeceras));
    end;
    if AFilas.Count = 0 then
    begin
      AgregarMemo(Banda, AVacio, 210, Round(Y), 24, 9);
      Y := Y + 24;
      if not AInterna then
        Historial.Add(AVacio);
    end;
    for Fila in AFilas do
    begin
      Alto := 23;
      for I := Low(Fila) to High(Fila) do
      begin
        Medidor.Width := AAnchos[I] * fr01cm;
        Medidor.Text := Fila[I];
        Alto := Max(Alto, Medidor.CalcHeight + 6);
      end;
      if Y + Alto > AltoUtil then
      begin
        NuevaPagina;
        Titulos;
      end;
      FilaTabla(Fila, Alto, False);
      if not AInterna then
        Historial.Add(string.Join(' · ', Fila));
    end;
    Y := Y + 17;
  end;

begin
  AltoUtil := 282 * fr01cm;
  Origenes := TList<TArray<string>>.Create;
  Clasificacion := TList<TArray<string>>.Create;
  Salidas := TList<TArray<string>>.Create;
  Costes := TList<TArray<string>>.Create;
  OrigenesIncluidos := TDictionary<string, Byte>.Create;
  Especies := TStringList.Create;
  Paises := TStringList.Create;
  Fechas := TStringList.Create;
  Historial := TStringList.Create;
  Medidor := TfrxMemoView.Create(nil);
  try
    Marca := ADatos.GetBookmark;
    ADatos.DisableControls;
    try
      ADatos.First;
      while not ADatos.Eof do
      begin
        Incluir(Especies, Valor('ESPECIE'));
        Incluir(Paises, Valor('PAIS'));
        if not ADatos.FieldByName('RECOGIDA').IsNull then
          Incluir(Fechas, FormatDateTime('dd/mm/yyyy',
            ADatos.FieldByName('RECOGIDA').AsDateTime));
        Tipo := Valor('TIPO');
        Concepto := Valor('CONCEPTO');
        if (Tipo = 'AC') and (Valor('SENTIDO') = 'E') then
        begin
          LoteCampo := Valor('LOTE_CAMPO');
          Compra := Valor('COMPRA');
          if OrigenesIncluidos.TryAdd(LoteCampo + #31 + Compra, 0) then
          begin
            Productor := IfThen(Valor('PRODUCTOR_NOMBRE') <> '',
              Valor('PRODUCTOR_NOMBRE'), Valor('PRODUCTOR'));
            Origenes.Add([Productor, LoteCampo, Compra, Peso('NETO')]);
            if AIncluirCostes and
               not ADatos.FieldByName('COSTE_ORIGEN').IsNull then
              Costes.Add([Productor, LoteCampo,
                FormatFloat('#,##0.00',
                  ADatos.FieldByName('COSTE_ORIGEN_KG').AsFloat),
                FormatFloat('#,##0.00',
                  ADatos.FieldByName('COSTE_ORIGEN').AsFloat)]);
          end;
        end
        else if (Tipo = 'CL') and (Concepto <> '') then
        begin
          Categoria := Valor('CATEGORIA');
          IndiceCategoria := IndexText(Categoria, OrdenClasificacion);
          if IndiceCategoria >= 0 then
            Categoria := OrdenClasificacion[IndiceCategoria];
          Campo := 'Categoría';
          if Concepto <> 'CATEGORIA' then
          begin
            Campo := 'Merma';
            if Concepto = 'PERDIDA' then
              Categoria := 'Pérdida de peso'
            else if Concepto = 'DESPERDICIO' then
              Categoria := 'Desperdicio'
            else
              Categoria := 'Otra merma';
          end;
          Clasificacion.Add([Categoria, Campo, Peso('KG')]);
        end
        else if MatchText(Tipo, ['AV', 'FC', 'VE', 'LT']) and
          (Valor('SENTIDO') = 'S') then
        begin
          Cliente := IfThen(Valor('CLIENTE_NOMBRE') <> '',
            Valor('CLIENTE_NOMBRE'), Valor('CLIENTE'));
          Referencia := '';
          if Tipo = 'AV' then
            Referencia := Valor('DOCUMENTO');
          Factura := Valor('FACTURA');
          if (Factura = '') and (Tipo <> 'AV') then
            Factura := Valor('DOCUMENTO');
          Salidas.Add([Cliente, Referencia, Factura, Valor('ENVASE'),
            Peso('KG')]);
        end;
        ADatos.Next;
      end;
    finally
      if ADatos.BookmarkValid(Marca) then
        ADatos.GotoBookmark(Marca);
      ADatos.FreeBookmark(Marca);
      ADatos.EnableControls;
    end;

    Cabecera := 'Especie: ' + string.Join(', ', Especies.ToStringArray) +
      ' · País: ' + string.Join(', ', Paises.ToStringArray) +
      ' · Fecha de recogida: ' + string.Join(', ', Fechas.ToStringArray);
    Historial.Add('Lote ' + ALote);
    Historial.Add(Cabecera);
    Clasificacion.Sort(TComparer<TArray<string>>.Construct(
      function(const Izquierda, Derecha: TArray<string>): Integer
      begin
        Result := IndexText(Izquierda[0], OrdenClasificacion) -
          IndexText(Derecha[0], OrdenClasificacion);
        if Result = 0 then
          Result := CompareText(Izquierda[0], Derecha[0]);
      end));
    Medidor.Font.Name := 'Segoe UI';
    Medidor.Font.Size := 9;
    Medidor.WordWrap := True;
    Medidor.GapX := 4;
    Medidor.GapY := 3;
    Informe := TfrxReport.Create(nil);
    try
      Informe.Clear;
      Informe.ScriptText.Text := 'begin end.';
      NuevaPagina;
      Tabla('Orígenes', ['Productor', 'Lote de campo', 'Compra', 'kg'],
        [78, 51, 41, 24], Origenes, 'Sin orígenes registrados.');
      Tabla('Clasificación y mermas', ['Categoría o concepto', 'Tipo', 'kg'],
        [132, 38, 24], Clasificacion, 'Sin clasificación registrada.');
      Tabla('Salidas a clientes', ['Cliente', 'Albarán', 'Factura',
        'Envase', 'kg'], [56, 29, 29, 56, 24], Salidas,
        'Sin salidas a clientes registradas.');
      if AIncluirCostes then
        Tabla('Costes de origen · uso interno', ['Productor', 'Lote de campo',
          '€/kg', 'Coste (€)'], [79, 56, 29, 30], Costes,
          'Sin costes de origen registrados.', True);
      ADetalle := Historial.Text;
      Result := Informe;
    except
      Informe.Free;
      raise;
    end;
  finally
    Medidor.Free;
    Historial.Free;
    Fechas.Free;
    Paises.Free;
    Especies.Free;
    OrigenesIncluidos.Free;
    Costes.Free;
    Salidas.Free;
    Clasificacion.Free;
    Origenes.Free;
  end;
end;

procedure AgregarEtiqueta(AInforme: TfrxReport; const AEtiqueta: TEtiquetaTrufa);
var
  Banda: TfrxReportTitle;
  Barras: TfrxBarCodeView;
  Lineas, AltoTexto: Integer;
  Texto: string;
begin
  Texto := WrapText(AEtiqueta.Texto, sLineBreak, [' '], 42);
  Lineas := 1 + (Length(Texto) - Length(StringReplace(Texto, sLineBreak,
    '', [rfReplaceAll]))) div Length(sLineBreak);
  AltoTexto := 128;
  if Lineas > 6 then
    Inc(AltoTexto, (Lineas - 6) * 22);
  Banda := CrearBanda(AInforme, 120, 86 + (AltoTexto - 128) / fr01cm);
  Banda.Height := 137 + AltoTexto;
  AgregarMemo(Banda, AEtiqueta.Titulo, 120, 0, 42, 12);
  AgregarMemo(Banda, Texto, 120, 44, AltoTexto, 10);
  Barras := TfrxBarCodeView.Create(Banda);
  Barras.CreateUniqueName;
  Barras.BarType := bcCode128;
  Barras.Text := AEtiqueta.Codigo;
  Barras.SetBounds(2, 52 + AltoTexto, 370, 72);
  Barras.Zoom := 0.85;
  if Length(AEtiqueta.Codigo) > 34 then
    Barras.Zoom := 0.58;
  OcultarCodigoBarrasVacio(Barras);
end;

procedure ImprimirEtiquetas(const AEtiquetas: array of TEtiquetaTrufa);
var
  Informe: TfrxReport;
  Etiqueta: TEtiquetaTrufa;
begin
  if Length(AEtiquetas) > 0 then
  begin
    Informe := TfrxReport.Create(nil);
    try
      Informe.Clear;
      Informe.ScriptText.Text := 'begin end.';
      for Etiqueta in AEtiquetas do
        AgregarEtiqueta(Informe, Etiqueta);
      Informe.ShowReport;
    finally
      Informe.Free;
    end;
  end;
end;

procedure ImprimirEtiquetasEnvase(ADatos: TDatosTrufa;
  const ACodigos: array of string);
var
  Etiquetas: TArray<TEtiquetaTrufa>;
  Etiqueta: TEtiquetaTrufa;
  Partes: TArray<TEnvaseTrufa>;
  Parte: TEnvaseTrufa;
  I: Integer;
  Peso: Double;
begin
  SetLength(Etiquetas, Length(ACodigos));
  for I := Low(ACodigos) to High(ACodigos) do
  begin
    Partes := ADatos.Envases(ACodigos[I], False);
    Etiqueta.Titulo := ACodigos[I];
    Etiqueta.Codigo := ACodigos[I];
    Etiqueta.LoteCampo := Partes[0].LoteCampo;
    Etiqueta.Texto := Partes[0].Especie + sLineBreak + Partes[0].Sku + sLineBreak;
    Peso := 0;
    for Parte in Partes do
    begin
      Etiqueta.Texto := Etiqueta.Texto + Parte.Lote + '  ' + Parte.Pais +
        Format('  %.3f kg', [Parte.Neto]) + sLineBreak;
      Peso := Peso + Parte.Neto;
    end;
    Etiqueta.Texto := Etiqueta.Texto + Format('Neto %.3f kg', [Peso]);
    Etiquetas[I] := Etiqueta;
  end;
  ImprimirEtiquetas(Etiquetas);
  for Etiqueta in Etiquetas do
    ADatos.Registrar(Etiqueta.LoteCampo, 'ENVASE', Etiqueta.Codigo);
end;

procedure ImprimirTrufa(const ATitulo, ATexto, ACodigo: string);
var
  Etiqueta: TEtiquetaTrufa;
  Informe: TfrxReport;
  Banda: TfrxReportTitle;
  Lineas: TStringList;
  I, J: Integer;
  Texto: string;
begin
  if ACodigo <> '' then
  begin
    Etiqueta := Default(TEtiquetaTrufa);
    Etiqueta.Titulo := ATitulo;
    Etiqueta.Codigo := ACodigo;
    Etiqueta.Texto := ATexto;
    ImprimirEtiquetas([Etiqueta]);
  end
  else
  begin
    Informe := TfrxReport.Create(nil);
    Lineas := TStringList.Create;
    try
      Informe.Clear;
      Informe.ScriptText.Text := 'begin end.';
      Lineas.Text := ATexto;
      I := 0;
      repeat
        Banda := CrearBanda(Informe, 210, 297);
        Banda.Height := 1020;
        AgregarMemo(Banda, ATitulo, 210, 0, 46, 15);
        Texto := '';
        for J := 1 to 46 do
          if I < Lineas.Count then
          begin
            Texto := Texto + Lineas[I] + sLineBreak;
            Inc(I);
          end;
        AgregarMemo(Banda, Texto, 210, 52, 954, 10);
      until I >= Lineas.Count;
      Informe.ShowReport;
    finally
      Lineas.Free;
      Informe.Free;
    end;
  end;
end;

end.
