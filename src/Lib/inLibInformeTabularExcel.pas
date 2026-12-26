{******************************************************************************}
{  Módulo:       inLibInformeTabularExcel                                       }
{    Tipo:       Librería                                                      }
{   Fecha:       07/11/2026                                                     }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  Exporta datos tabulares directamente a un libro Excel editable.             }
{******************************************************************************}
unit inLibInformeTabularExcel;

interface

uses
  System.Classes, System.Generics.Collections, Data.DB, dxSpreadSheet,
  inLibInformeTabular, inLibHojaCalculoDevEx,
  inLibUnidadesMedida, inLibHojaCalculoIntf;

type
  // Vive con el visor original. Los índices son de base cero y cada
  // registro tiene su propia fila, o -1 si se omitió en el listado.
  TListadoExcel = class(TComponent)
  private
    FDatos: TDataSet;
  protected
    procedure Notification(AComponent: TComponent;
      Operation: TOperation); override;
  public
    Hoja: string;
    Campos: TArray<string>;
    // Campos cuyo título se obtiene de los registros de cada grupo.
    TitulosVariables: TArray<string>;
    ColumnasIndependientes: Boolean;
    Titulos: TList<Integer>;
    Filas: TList<Integer>;
    Subtotales: TList<Integer>;
    Totales: TList<Integer>;
    constructor Create(ALibro: TdxSpreadSheet; ADatos: TDataSet;
      const ACampos: TArray<string>); reintroduce;
    destructor Destroy; override;
    property Datos: TDataSet read FDatos;
  end;

function RegistrarListadoTabularExcel(ALibro: TdxSpreadSheet;
  ADatos: TDataSet; const AColumnas: TColumnasInformeTabular;
  ATitulo, APrimera, AUltima: Integer; AIndependientes: Boolean = False):
  TListadoExcel;
procedure EscribirValorInformeExcel(const AServicios: TServiciosHojaCalculo;
  AFila, AColumna: Integer; ACampo: TField;
  const ADefinicion: TColumnaInformeTabular; AUnidades: TUnidadesMedida);

procedure ExportarInformeTabularExcel(AControl: TdxSpreadSheet;
  ADatos: TDataSet; const ATitulo: string;
  const AColumnas: TColumnasInformeTabular;
  const AResumen: TArray<string>; ATotalGeneral: Boolean = False;
  AUnaHoja: Boolean = False; AMarcarArticulos: Boolean = False);

procedure VolcarCamposInformeExcel(AControl: TdxSpreadSheet; ADatos: TDataSet;
  const AHoja: string; const AColumnas: TColumnasInformeTabular;
  ASoloActual: Boolean);

procedure AnadirHojaInformeTabularExcel(AControl: TdxSpreadSheet;
  ADatos: TDataSet; const ANombre: string;
  const AColumnas: TColumnasInformeTabular;
  ATotalGeneral: Boolean = False;
  const ATituloCabecera: string = '';
  const AResumenCabecera: TArray<string> = nil; AUnaHoja: Boolean = False;
  AMarcarArticulos: Boolean = False;
  ASeccion: TSeccionDocumentoExcel = sdeSinMarcar;
  AUnidades: TUnidadesMedida = nil; ARegistrarListado: Boolean = False);

// Las columnas de texto agrupan; solo se suman las columnas numéricas.
// ACampoIncluir permite excluir filas del resumen sin filtrar el detalle.
procedure AnadirResumenInformeTabularExcel(AControl: TdxSpreadSheet;
  ADatos: TDataSet; const ANombre: string;
  const AColumnas: TColumnasInformeTabular;
  const ACampoIncluir: string = ''; ATotalGeneral: Boolean = True;
  const AResumenCabecera: TArray<string> = nil; AUnaHoja: Boolean = False);

procedure AnadirSeleccionInformeExcel(AControl: TdxSpreadSheet;
  const ATitulo: string; const AResumen: TArray<string>);

implementation

uses
  System.SysUtils, System.Variants, System.Math,
  Datasnap.DBClient, dxSpreadSheetCore,
  inLibMsgInformesCliente, inLibResumenSeleccionesHoja;

const
  // Marcador que también usa la vista previa de documentos de proveedor.
  UNIDAD_MIXTA = 'Varias';

type
  TUnidadInformeExcel = record
    Codigo, Mascara: string;
    procedure Incorporar(ADatos: TDataSet;
      const AColumna: TColumnaInformeTabular);
    function Formato: string;
  end;
  TFilaResumenExcel = record
    Valores: TArray<Variant>;
    Unidades: TArray<TUnidadInformeExcel>;
  end;

procedure TUnidadInformeExcel.Incorporar(ADatos: TDataSet;
  const AColumna: TColumnaInformeTabular);
var
  sNueva: string;
begin
  sNueva := Trim(ADatos.FieldByName(AColumna.CampoUnidadExcel).AsString);
  if sNueva <> '' then
  begin
    if Codigo = '' then
    begin
      Codigo := sNueva;
      Mascara := ADatos.FieldByName(AColumna.CampoMascaraUnidadExcel).AsString;
    end
    else if not SameText(Codigo, sNueva) then
      Codigo := UNIDAD_MIXTA;
  end;
end;

function TUnidadInformeExcel.Formato: string;
begin
  Result := Mascara + '" ' + StringReplace(Codigo, '"', '""',
    [rfReplaceAll]) + '"';
end;

constructor TListadoExcel.Create(ALibro: TdxSpreadSheet; ADatos: TDataSet;
  const ACampos: TArray<string>);
begin
  inherited Create(ALibro);
  Hoja := ALibro.Sheets[ALibro.SheetCount - 1].Caption;
  Campos := Copy(ACampos);
  Titulos := TList<Integer>.Create;
  Filas := TList<Integer>.Create;
  Subtotales := TList<Integer>.Create;
  Totales := TList<Integer>.Create;
  FDatos := ADatos;
  if Assigned(FDatos) then
    FDatos.FreeNotification(Self);
end;

destructor TListadoExcel.Destroy;
begin
  Totales.Free;
  Subtotales.Free;
  Filas.Free;
  Titulos.Free;
  inherited;
end;

procedure TListadoExcel.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  // Los resúmenes y algunos informes usan un dataset temporal.
  if (Operation = opRemove) and (AComponent = FDatos) then
    FDatos := nil;
end;

function RegistrarListadoTabularExcel(ALibro: TdxSpreadSheet;
  ADatos: TDataSet; const AColumnas: TColumnasInformeTabular;
  ATitulo, APrimera, AUltima: Integer; AIndependientes: Boolean): TListadoExcel;
var
  aCampos: TArray<string>;
  i: Integer;
begin
  SetLength(aCampos, Length(AColumnas));
  for i := 0 to High(aCampos) do
  begin
    aCampos[i] := AColumnas[i].Campo;
    if aCampos[i] = '' then
      aCampos[i] := AColumnas[i].Titulo;
  end;
  Result := TListadoExcel.Create(ALibro, ADatos, aCampos);
  Result.ColumnasIndependientes := AIndependientes;
  Result.Titulos.Add(ATitulo);
  for i := APrimera to AUltima do
    Result.Filas.Add(i);
end;

procedure EscribirValorInformeExcel(const AServicios: TServiciosHojaCalculo;
  AFila, AColumna: Integer; ACampo: TField;
  const ADefinicion: TColumnaInformeTabular; AUnidades: TUnidadesMedida);
var
  oFecha: TDateTime;
  oFormato: TFormatSettings;
  oUnidad: TField;
  sUnidad: string;
  rUnidad: TUnidadInformeExcel;
begin
  if not ACampo.IsNull then
  begin
    if ADefinicion.CampoMascaraUnidadExcel <> '' then
    begin
      rUnidad.Incorporar(ACampo.DataSet, ADefinicion);
      if rUnidad.Codigo = UNIDAD_MIXTA then
        AServicios.Escritor.Escribir(AFila, AColumna, UNIDAD_MIXTA)
      else if rUnidad.Codigo <> '' then
      begin
        AServicios.Escritor.Escribir(AFila, AColumna, ACampo.AsFloat);
        AServicios.Formateador.AplicarFormato(AFila, AColumna,
          rUnidad.Formato);
      end;
      AServicios.Formateador.Alinear(AFila, AColumna, acDerecha);
    end
    else if ADefinicion.CampoUnidadExcel <> '' then
    begin
      sUnidad := '';
      oUnidad := ACampo.DataSet.FindField(ADefinicion.CampoUnidadExcel);
      if Assigned(oUnidad) then
        sUnidad := oUnidad.AsString;
      AServicios.Escritor.Escribir(AFila, AColumna, ACampo.AsFloat);
      AServicios.Formateador.Alinear(AFila, AColumna, acDerecha);
      AServicios.Formateador.AplicarFormato(AFila, AColumna,
        MascaraCantidadExcel(AUnidades, sUnidad));
    end
    else if ADefinicion.FormatoExcel <> '' then
    begin
      case ACampo.DataType of
        ftDate, ftTime, ftDateTime, ftTimeStamp:
          AServicios.Escritor.Escribir(AFila, AColumna,
            VarFromDateTime(ACampo.AsDateTime));
        ftBoolean:
          AServicios.Escritor.Escribir(AFila, AColumna, ACampo.AsBoolean);
      else
        if ADefinicion.Numerica then
        begin
          AServicios.Escritor.Escribir(AFila, AColumna, ACampo.AsFloat);
          AServicios.Formateador.Alinear(AFila, AColumna, acDerecha);
        end
        else
          AServicios.Escritor.Escribir(AFila, AColumna, ACampo.AsString);
      end;
      AServicios.Formateador.AplicarFormato(AFila, AColumna,
        ADefinicion.FormatoExcel);
    end
    else if ACampo.DataType in [ftDate, ftDateTime, ftTimeStamp] then
    begin
      AServicios.Escritor.Escribir(AFila, AColumna,
        VarFromDateTime(ACampo.AsDateTime));
      AServicios.Formateador.AplicarFormato(AFila, AColumna,
        'dd/mm/yyyy');
    end
    else if ADefinicion.Numerica then
    begin
      AServicios.Escritor.Escribir(AFila, AColumna, ACampo.AsFloat);
      AServicios.Formateador.Alinear(AFila, AColumna, acDerecha);
      if ADefinicion.Formato = '%g' then
        AServicios.Formateador.AplicarFormato(AFila, AColumna, 'General')
      else
        AServicios.Formateador.AplicarFormato(AFila, AColumna, '#,##0.00');
    end
    else
    begin
      oFormato := TFormatSettings.Create;
      oFormato.ShortDateFormat := 'dd/mm/yyyy';
      oFormato.DateSeparator := '/';
      if ((ADefinicion.Campo = 'FECHA') or
          (ADefinicion.Campo = 'FECHA_ANT') or
          (ADefinicion.Campo = 'CADUCIDAD_ETI')) and
        TryStrToDate(Copy(ACampo.AsString, 1, 10), oFecha, oFormato) then
      begin
        AServicios.Escritor.Escribir(AFila, AColumna,
          VarFromDateTime(oFecha));
        AServicios.Formateador.AplicarFormato(AFila, AColumna,
          'dd/mm/yyyy ddd');
      end
      else
        AServicios.Escritor.Escribir(AFila, AColumna, ACampo.AsString);
    end;
  end;
end;

function EscribirCabeceraDatos(const AServicios: TServiciosHojaCalculo;
  const ATitulo: string; const AResumen: TArray<string>;
  ANumColumnas, AFilaInicial: Integer; AUnaHoja: Boolean): Integer;
begin
  Result := AFilaInicial;
  if (ATitulo <> '') and (AUnaHoja or (Length(AResumen) > 0)) then
  begin
    if ANumColumnas > 1 then
      AServicios.Escritor.Combinar(AFilaInicial, 0, 1, ANumColumnas);
    AServicios.Escritor.Escribir(AFilaInicial, 0, ATitulo);
    AServicios.Formateador.Negrita(AFilaInicial, 0);
    Result := EscribirResumenSeleccionesHoja(AServicios.Escritor,
      AServicios.Formateador, AFilaInicial + 2, 0, AResumen, ANumColumnas);
  end;
end;

function EscribirDatos(const AServicios: TServiciosHojaCalculo;
  ADatos: TDataSet; const AColumnas: TColumnasInformeTabular;
  AFilaTitulos: Integer; AConservarDiseno: Boolean = False;
  ASoloActual: Boolean = False; AAjustarAncho: Boolean = True;
  AUnidades: TUnidadesMedida = nil; AListado: TListadoExcel = nil;
  const ATotales: TArray<TUnidadInformeExcel> = nil): Integer;
var
  iColumna, iFila: Integer;
  sEtiqueta: string;
  bTotal: Boolean;
  oMarca: TBookmark;
begin
  for iColumna := 0 to High(AColumnas) do
  begin
    AServicios.Escritor.Escribir(AFilaTitulos, iColumna,
      AColumnas[iColumna].Titulo);
    if not AConservarDiseno then
    begin
      if AColumnas[iColumna].Numerica or
        (AColumnas[iColumna].Campo = 'FECHA') or
        (AColumnas[iColumna].Campo = 'FECHA_ANT') then
        AServicios.Formateador.Alinear(AFilaTitulos, iColumna, acDerecha);
      AServicios.Formateador.Negrita(AFilaTitulos, iColumna);
      AServicios.Formateador.FondoCelda(AFilaTitulos, iColumna, $00EEEEEE);
      if AAjustarAncho then
        AServicios.Formateador.AnchoColumna(iColumna,
          Round(100 * AColumnas[iColumna].Peso + 40));
    end;
  end;
  oMarca := ADatos.Bookmark;
  ADatos.DisableControls;
  try
    if not ASoloActual then
      ADatos.First;
    iFila := AFilaTitulos + 1;
    while (not ADatos.Eof) or (ASoloActual and not ADatos.IsEmpty) do
    begin
      sEtiqueta := ADatos.FieldByName(AColumnas[0].Campo).AsString;
      bTotal := (sEtiqueta = SInformeTotal) or
        (sEtiqueta = SInformeTotalGeneral);
      if Assigned(AListado) then
      begin
        // Los informes pueden traer sus totales dentro del propio dataset.
        if bTotal then
        begin
          AListado.Filas.Add(-1);
          if sEtiqueta = SInformeTotalGeneral then
            AListado.Totales.Add(iFila)
          else
            AListado.Subtotales.Add(iFila);
        end
        else
          AListado.Filas.Add(iFila);
      end;
      for iColumna := 0 to High(AColumnas) do
      begin
        EscribirValorInformeExcel(AServicios, iFila, iColumna,
          ADatos.FieldByName(AColumnas[iColumna].Campo),
          AColumnas[iColumna], AUnidades);
        if (ATotales <> nil) and
           (AColumnas[iColumna].CampoMascaraUnidadExcel <> '') then
          ATotales[iColumna].Incorporar(ADatos, AColumnas[iColumna]);
        if bTotal and not AConservarDiseno then
        begin
          AServicios.Formateador.Negrita(iFila, iColumna);
          AServicios.Formateador.FondoCelda(iFila, iColumna, $00F7EBDD);
        end;
      end;
      Inc(iFila);
      if ASoloActual then
        Break;
      ADatos.Next;
    end;
  finally
    if not ASoloActual and ADatos.BookmarkValid(oMarca) then
      ADatos.Bookmark := oMarca;
    ADatos.EnableControls;
  end;
  Result := iFila;
end;

procedure VolcarCamposInformeExcel(AControl: TdxSpreadSheet; ADatos: TDataSet;
  const AHoja: string; const AColumnas: TColumnasInformeTabular;
  ASoloActual: Boolean);
var
  oHoja: TdxSpreadSheetCustomView;
  oServicios: TServiciosHojaCalculo;
  bConservarDiseno: Boolean;
begin
  oHoja := AControl.GetSheetByName(AHoja);
  bConservarDiseno := Assigned(oHoja);
  if oHoja = nil then
    oHoja := AControl.AddSheet(AHoja, TdxSpreadSheetTableView);
  oServicios := CrearServiciosHojaCalculoDevExTabla(
    oHoja as TdxSpreadSheetTableView);
  oServicios.Escritor.IniciarLote;
  try
    EscribirDatos(oServicios, ADatos, AColumnas, 0,
      bConservarDiseno, ASoloActual);
  finally
    oServicios.Escritor.FinalizarLote;
  end;
end;

procedure AnadirHojaInformeTabularExcel(AControl: TdxSpreadSheet;
  ADatos: TDataSet; const ANombre: string;
  const AColumnas: TColumnasInformeTabular;
  ATotalGeneral: Boolean;
  const ATituloCabecera: string;
  const AResumenCabecera: TArray<string>; AUnaHoja: Boolean;
  AMarcarArticulos: Boolean; ASeccion: TSeccionDocumentoExcel;
  AUnidades: TUnidadesMedida; ARegistrarListado: Boolean);
var
  oHoja: TdxSpreadSheetTableView;
  oServicios: TServiciosHojaCalculo;
  iFila, iFilaInicial, iFilaTitulos, iColumna, iIndice: Integer;
  sColumna, sTitulo: string;
  oListado: TListadoExcel;
  aTotales: TArray<TUnidadInformeExcel>;
begin
  oListado := nil;
  iFilaInicial := 0;
  sTitulo := ATituloCabecera;
  if AUnaHoja and (AControl.SheetCount > 0) then
  begin
    oHoja := AControl.Sheets[0] as TdxSpreadSheetTableView;
    iFilaInicial := oHoja.Dimensions.Bottom + 2;
  end
  else
    oHoja := AControl.AddSheet(ANombre,
      TdxSpreadSheetTableView) as TdxSpreadSheetTableView;
  if AUnaHoja and (sTitulo = '') then
    sTitulo := ANombre;
  oServicios := CrearServiciosHojaCalculoDevExTabla(oHoja);
  oServicios.Escritor.IniciarLote;
  try
    iFilaTitulos := EscribirCabeceraDatos(oServicios, sTitulo,
      AResumenCabecera, Length(AColumnas), iFilaInicial, AUnaHoja);
    if (ASeccion = sdeSinMarcar) and (iFilaInicial = 0) and
      (Length(AColumnas) > 0) then
      oListado := RegistrarListadoTabularExcel(AControl, ADatos, AColumnas,
        iFilaTitulos, 0, -1,
        (iFilaTitulos = 0) and not ATotalGeneral and not AUnaHoja);
    if ATotalGeneral then
      SetLength(aTotales, Length(AColumnas));
    iFila := EscribirDatos(oServicios, ADatos, AColumnas, iFilaTitulos,
      False, False, not AUnaHoja, AUnidades, oListado, aTotales);
    if AMarcarArticulos then
    begin
      MarcarSeccionDocumentoExcel(oHoja, sdeTitulosLineas,
        iFilaInicial, iFilaTitulos);
      MarcarFilasArticulosExcel(oHoja, iFilaTitulos + 1, iFila - 1);
    end;
    if ARegistrarListado and (Length(AColumnas) > 0) then
    begin
      MarcarSeccionDocumentoExcel(oHoja, sdeTitulosListado,
        iFilaTitulos, iFilaTitulos);
      MarcarSeccionDocumentoExcel(oHoja, sdeDetalleListado,
        iFilaTitulos + 1, iFila - 1);
    end;
    case ASeccion of
      sdeDatosCabecera:
        MarcarSeccionDocumentoExcel(oHoja, ASeccion,
          iFilaTitulos + 1, iFila - 1);
      sdeImpuestos:
        MarcarSeccionDocumentoExcel(oHoja, sdeDatosImpuestos,
          iFilaTitulos + 1, iFila - 1);
      sdeTotales:
        MarcarSeccionDocumentoExcel(oHoja, sdeDatosTotales,
          iFilaTitulos + 1, iFila - 1);
    end;
    if ASeccion <> sdeDatosCabecera then
      MarcarSeccionDocumentoExcel(oHoja, ASeccion, iFilaInicial, iFila - 1);
    if AUnaHoja then
      for iColumna := 0 to High(AColumnas) do
        oServicios.Formateador.AnchoColumna(iColumna,
          Max(oHoja.Columns[iColumna].Size,
            Round(100 * AColumnas[iColumna].Peso + 40)));
    if ATotalGeneral then
    begin
      if Assigned(oListado) then
        oListado.Totales.Add(iFila);
      MarcarSeccionDocumentoExcel(oHoja, sdeSubtotal, iFila, iFila);
      oServicios.Escritor.Escribir(iFila, 0, SInformeTotalGeneral);
      for iColumna := 0 to High(AColumnas) do
      begin
        oServicios.Formateador.Negrita(iFila, iColumna);
        if (AColumnas[iColumna].CampoMascaraUnidadExcel <> '') and
           ((aTotales[iColumna].Codigo = UNIDAD_MIXTA) or
            (aTotales[iColumna].Codigo = '')) then
          oServicios.Escritor.Escribir(iFila, iColumna,
            aTotales[iColumna].Codigo)
        else if AColumnas[iColumna].Numerica then
        begin
          sColumna := '';
          iIndice := iColumna + 1;
          while iIndice > 0 do
          begin
            Dec(iIndice);
            sColumna := Char(Ord('A') + iIndice mod 26) + sColumna;
            iIndice := iIndice div 26;
          end;
          if iFila > iFilaTitulos + 1 then
            oServicios.Escritor.EscribirFormula(iFila, iColumna,
              Format('=SUM(%s%d:%s%d)',
                [sColumna, iFilaTitulos + 2, sColumna, iFila]))
          else
            oServicios.Escritor.Escribir(iFila, iColumna, 0);
          if AColumnas[iColumna].CampoMascaraUnidadExcel <> '' then
            oServicios.Formateador.AplicarFormato(iFila, iColumna,
              aTotales[iColumna].Formato)
          else if AColumnas[iColumna].Formato = '%g' then
            oServicios.Formateador.AplicarFormato(
              iFila, iColumna, 'General')
          else
            oServicios.Formateador.AplicarFormato(
              iFila, iColumna, '#,##0.00');
        end;
      end;
    end;
  finally
    oServicios.Escritor.FinalizarLote;
  end;
end;

procedure AnadirResumenInformeTabularExcel(AControl: TdxSpreadSheet;
  ADatos: TDataSet; const ANombre: string;
  const AColumnas: TColumnasInformeTabular;
  const ACampoIncluir: string; ATotalGeneral: Boolean;
  const AResumenCabecera: TArray<string>; AUnaHoja: Boolean);
var
  oIndice: TDictionary<string, Integer>;
  oFilas: TList<TFilaResumenExcel>;
  oResumen: TClientDataSet;
  oMarca: TBookmark;
  rFila: TFilaResumenExcel;
  sClave, sValor: string;
  i, iFila: Integer;
  bIncluir: Boolean;
begin
  oIndice := TDictionary<string, Integer>.Create;
  oFilas := TList<TFilaResumenExcel>.Create;
  oResumen := TClientDataSet.Create(nil);
  try
    for i := 0 to High(AColumnas) do
      if AColumnas[i].Numerica then
        oResumen.FieldDefs.Add(AColumnas[i].Campo, ftFloat)
      else
        oResumen.FieldDefs.Add(AColumnas[i].Campo, ftWideMemo);
    // Los metadatos de cantidad no forman parte de la clave de grupo.
    for i := 0 to High(AColumnas) do
      if AColumnas[i].CampoMascaraUnidadExcel <> '' then
      begin
        oResumen.FieldDefs.Add(AColumnas[i].CampoUnidadExcel, ftWideMemo);
        oResumen.FieldDefs.Add(AColumnas[i].CampoMascaraUnidadExcel,
          ftWideMemo);
      end;
    oResumen.CreateDataSet;
    oMarca := ADatos.Bookmark;
    ADatos.DisableControls;
    try
      ADatos.First;
      while not ADatos.Eof do
      begin
        bIncluir := True;
        if ACampoIncluir <> '' then
          bIncluir := ADatos.FieldByName(ACampoIncluir).AsInteger = 1;
        if bIncluir then
        begin
          sClave := '';
          for i := 0 to High(AColumnas) do
            if not AColumnas[i].Numerica then
            begin
              sValor := ADatos.FieldByName(AColumnas[i].Campo).AsString;
              sClave := sClave + IntToStr(Length(sValor)) + ':' + sValor;
            end;
          if oIndice.TryGetValue(sClave, iFila) then
            rFila := oFilas[iFila]
          else
          begin
            rFila := Default(TFilaResumenExcel);
            SetLength(rFila.Valores, Length(AColumnas));
            SetLength(rFila.Unidades, Length(AColumnas));
            for i := 0 to High(AColumnas) do
              if AColumnas[i].Numerica then
                rFila.Valores[i] := 0.0
              else
                rFila.Valores[i] :=
                  ADatos.FieldByName(AColumnas[i].Campo).AsString;
            oIndice.Add(sClave, oFilas.Add(rFila));
          end;
          for i := 0 to High(AColumnas) do
            if AColumnas[i].Numerica then
            begin
              if AColumnas[i].CampoMascaraUnidadExcel <> '' then
                rFila.Unidades[i].Incorporar(ADatos, AColumnas[i]);
              if rFila.Unidades[i].Codigo <> UNIDAD_MIXTA then
                rFila.Valores[i] := rFila.Valores[i] +
                  ADatos.FieldByName(AColumnas[i].Campo).AsFloat;
            end;
        end;
        ADatos.Next;
      end;
    finally
      if ADatos.BookmarkValid(oMarca) then
        ADatos.Bookmark := oMarca;
      ADatos.EnableControls;
    end;
    for rFila in oFilas do
    begin
      oResumen.Append;
      for i := 0 to High(AColumnas) do
      begin
        oResumen.Fields[i].Value := rFila.Valores[i];
        if AColumnas[i].CampoMascaraUnidadExcel <> '' then
        begin
          oResumen.FieldByName(AColumnas[i].CampoUnidadExcel).AsString :=
            rFila.Unidades[i].Codigo;
          oResumen.FieldByName(
            AColumnas[i].CampoMascaraUnidadExcel).AsString :=
              rFila.Unidades[i].Mascara;
        end;
      end;
      oResumen.Post;
    end;
    AnadirHojaInformeTabularExcel(AControl, oResumen, ANombre,
      AColumnas, ATotalGeneral, ANombre, AResumenCabecera, AUnaHoja);
  finally
    oResumen.Free;
    oFilas.Free;
    oIndice.Free;
  end;
end;

procedure AnadirSeleccionInformeExcel(AControl: TdxSpreadSheet;
  const ATitulo: string; const AResumen: TArray<string>);
var
  oHoja: TdxSpreadSheetTableView;
  oServicios: TServiciosHojaCalculo;
  i: Integer;
begin
  oHoja := AControl.AddSheet(SInformeHojaSeleccion,
    TdxSpreadSheetTableView) as TdxSpreadSheetTableView;
  oServicios := CrearServiciosHojaCalculoDevExTabla(oHoja);
  oServicios.Escritor.Escribir(0, 0, ATitulo);
  oServicios.Formateador.Negrita(0, 0);
  oServicios.Formateador.AnchoColumna(0, 1100);
  for i := 0 to High(AResumen) do
    oServicios.Escritor.Escribir(i + 2, 0, AResumen[i]);
  AControl.ActiveSheetIndex := 0;
end;

procedure ExportarInformeTabularExcel(AControl: TdxSpreadSheet;
  ADatos: TDataSet; const ATitulo: string;
  const AColumnas: TColumnasInformeTabular;
  const AResumen: TArray<string>; ATotalGeneral, AUnaHoja,
  AMarcarArticulos: Boolean);
begin
  AControl.ClearAll;
  AnadirHojaInformeTabularExcel(AControl, ADatos, SInformeHojaDatos,
    AColumnas, ATotalGeneral, ATitulo, AResumen, AUnaHoja, AMarcarArticulos,
    sdeSinMarcar, nil, True);
  if AUnaHoja then
    AControl.ActiveSheetIndex := 0
  else
    AnadirSeleccionInformeExcel(AControl, ATitulo, AResumen);
end;

end.
