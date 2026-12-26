unit UniDataPropuestaSesionVenta;

interface

uses
  inLibCalculoVenta, UniDataTarifasCambios;

function CrearSesionVenta(Datos: TdmTarifasCambios;
  const Plan: TPlanVenta; const Articulos: TArticulosVenta): Integer;

implementation

uses
  System.SysUtils, System.StrUtils, Data.DB, Uni, inLibTarifasCambiosExcel;

function LineasPropuesta(const Articulos: TArticulosVenta;
  const Plan: TPlanVenta; Etapa: Integer): TLineasSesionTarifaExcel;
var
  I: Integer;
  A: TArticuloVenta;
  Salida, FinalNuevo: Currency;
begin
  Result := nil;
  SetLength(Result, Length(Articulos));
  for I := 0 to High(Articulos) do
  begin
    A := Articulos[I];
    if not A.Marcado or not A.Valido(Plan) then
      raise Exception.Create('Revisa la selección antes de guardar.');
    A.ImportesPropuesta(Plan, Etapa, Salida, FinalNuevo);
    Result[I].Fila := I + 1;
    Result[I].Articulo := A.Articulo;
    Result[I].Sku := A.Unidad;
    Result[I].Aplicar := 'S';
    Result[I].TieneImporte[istOrigen] := True;
    Result[I].Importes[istOrigen] := A.Salida;
    if A.Coste > 0 then
    begin
      Result[I].TieneImporte[istCoste] := True;
      Result[I].Importes[istCoste] := A.Coste;
    end;
    if A.HayDestino then
    begin
      Result[I].TieneImporte[istSalidaActual] := True;
      Result[I].Importes[istSalidaActual] := A.SalidaDestino;
      Result[I].TieneImporte[istFinalActual] := True;
      Result[I].Importes[istFinalActual] := A.Actual;
    end;
    Result[I].TieneImporte[istSalidaNueva] := True;
    Result[I].Importes[istSalidaNueva] := Salida;
    Result[I].TieneImporte[istFinalNueva] := True;
    Result[I].Importes[istFinalNueva] := FinalNuevo;
    // La sesión calcula el importe y el porcentaje del descuento a
    // partir del precio final mediante CompletarDescuentoLineaExcel.
  end;
end;

procedure AsignarFormula(Q: TUniQuery; const Plan: TPlanVenta;
  Etapa: Integer);
var
  Origen, Modo: string;
  Valor: Double;
begin
  Origen := 'PRECIO_ORIGEN';
  if Plan.Base = bvCoste then
    Origen := 'PRECIO_COSTE'
  else if (Plan.Base = bvDestino) or (Plan.Operacion in
    [ovRestaRebaja, ovDtoRebaja, ovSumaRebaja, ovConservar]) then
    Origen := 'PRECIO_DESTINO_ACTUAL';
  Valor := Plan.Etapas[Etapa].Valor;
  Modo := 'COPIAR';
  case Plan.Operacion of
    ovSuma, ovDtoImporte, ovRestaRebaja, ovSumaRebaja:
      Modo := 'INCREMENTO_LINEAL';
    ovPorcentaje, ovDtoPorcentaje, ovDtoRebaja:
      Modo := 'INCREMENTO_PORCENTUAL';
    ovFijo, ovPrecioUnico: Modo := 'PRECIO_FIJO';
    ovSumaCoste, ovMargenCoste, ovMargenVenta:
      begin
        Origen := 'PRECIO_COSTE';
        if Plan.Operacion = ovSumaCoste then
          Modo := 'INCREMENTO_LINEAL'
        else
          Modo := 'INCREMENTO_PORCENTUAL';
        if Plan.Operacion = ovMargenVenta then
          Valor := Valor * 100 / (100 - Valor);
      end;
  end;
  if Plan.Operacion in [ovDtoImporte, ovDtoPorcentaje,
    ovRestaRebaja, ovDtoRebaja] then
    Valor := -Valor;
  Q.ParamByName('BASE').AsString := Origen;
  Q.ParamByName('OBJ').AsString := IfThen(Plan.Rebajas or Plan.SoloFinal,
    'PRECIO_FINAL', 'PRECIO_SALIDA');
  Q.ParamByName('TIPO').AsString := Modo;
  Q.ParamByName('VALOR').AsFloat := Valor;
  Q.ParamByName('AJ').AsFloat := Plan.Ajuste;
  Q.ParamByName('MENOS').AsFloat := Plan.Menos;
  Q.ParamByName('ARR').AsString := IfThen(Plan.Arriba, 'S', 'N');
end;

function InsertarCabecera(Q: TUniQuery; const Plan: TPlanVenta;
  const Usuario: string): Integer;
var
  I: Integer;
  Nombre: string;
  Desde, Hasta: TDateTime;
begin
  Desde := 0;
  Hasta := 0;
  Nombre := 'Cálculo de tarifas';
  if Plan.Rebajas then
    Nombre := 'Tarifas especiales de rebajas';
  for I := 1 to MaxEtapas do
    if Plan.Etapas[I].Activa then
    begin
      if (Desde = 0) or (Plan.Etapas[I].Desde < Desde) then
        Desde := Plan.Etapas[I].Desde;
      if Plan.Etapas[I].Hasta > Hasta then
        Hasta := Plan.Etapas[I].Hasta;
    end;
  if Desde = 0 then
    Desde := Date;
  Q.SQL.Text :=
    'INSERT INTO fza_tarifas_cambios (NOMBRE_TARC, FECHA_TARC, ' +
    'CODIGO_TAR_ORIGEN_TARC, CODIGO_TAR_DESTINO_TARC, ' +
    'ESPOR_PERIODOS_TARC, FECHA_DESDE_TARC, FECHA_HASTA_TARC, ' +
    'ESTADO_TARC, USUARIO_ALTA, CAMPO_ORIGEN_TARC, CAMPO_DESTINO_TARC, ' +
    'TIPO_APLICACION_TARC, VALOR_APLICACION_TARC, VALOR_REDONDEO_TARC, ' +
    'VALOR_MENOS_AJUSTE_TARC, ESREDONDEAR_ARRIBA_TARC) VALUES ' +
    '(:N, CURDATE(), :O, :D, :P, :INI, :FIN, ''BORRADOR'', :U, ' +
    ':BASE, :OBJ, :TIPO, :VALOR, :AJ, :MENOS, :ARR)';
  I := 1;
  while (I < MaxEtapas) and not Plan.Etapas[I].Activa do
    Inc(I);
  AsignarFormula(Q, Plan, I);
  Q.ParamByName('N').AsString := Nombre + ' ' + Plan.Destino + ' ' +
    FormatDateTime('dd/mm/yyyy hh:nn', Now);
  Q.ParamByName('O').AsString := Plan.Origen;
  Q.ParamByName('D').AsString := Plan.Destino;
  Q.ParamByName('P').AsString := IfThen(Plan.Rebajas, 'S', 'N');
  Q.ParamByName('INI').AsDateTime := Desde;
  Q.ParamByName('FIN').DataType := ftDate;
  if Hasta > 0 then
    Q.ParamByName('FIN').AsDateTime := Hasta
  else
    Q.ParamByName('FIN').Clear;
  Q.ParamByName('U').AsString := Usuario;
  Q.Execute;
  Q.SQL.Text := 'SELECT LAST_INSERT_ID()';
  Q.Open;
  Result := Q.Fields[0].AsInteger;
  Q.Close;
end;

procedure InsertarPeriodos(Q: TUniQuery; Sesion: Integer;
  const Plan: TPlanVenta; const Usuario: string);
var
  I: Integer;
begin
  Q.SQL.Text :=
    'INSERT INTO fza_tarifas_cambios_periodos (CODIGO_TARC_TARCP, ' +
    'NUMERO_TARCP, NOMBRE_TARCP, FECHA_DESDE_TARCP, FECHA_HASTA_TARCP, ' +
    'USUARIO_ALTA, CAMPO_ORIGEN_TARCP, CAMPO_DESTINO_TARCP, ' +
    'TIPO_APLICACION_TARCP, VALOR_APLICACION_TARCP, VALOR_REDONDEO_TARCP, ' +
    'VALOR_MENOS_AJUSTE_TARCP, ESREDONDEAR_ARRIBA_TARCP) VALUES ' +
    '(:ID, :NUM, :NOMBRE, :INI, :FIN, :U, ' +
    ':BASE, :OBJ, :TIPO, :VALOR, :AJ, :MENOS, :ARR)';
  for I := 1 to MaxEtapas do
    if Plan.Etapas[I].Activa then
    begin
      AsignarFormula(Q, Plan, I);
      Q.ParamByName('ID').AsInteger := Sesion;
      Q.ParamByName('NUM').AsInteger := I;
      Q.ParamByName('NOMBRE').AsString := 'Rebaja ' + I.ToString;
      Q.ParamByName('INI').AsDateTime := Plan.Etapas[I].Desde;
      Q.ParamByName('FIN').AsDateTime := Plan.Etapas[I].Hasta;
      Q.ParamByName('U').AsString := Usuario;
      Q.Execute;
    end;
end;

function CrearSesionVenta(Datos: TdmTarifasCambios;
  const Plan: TPlanVenta; const Articulos: TArticulosVenta): Integer;
var
  Q: TUniQuery;
  Conexion: TUniConnection;
  I, Nuevas, Actualizadas: Integer;
  Usuario: string;
  Borrador: TdmTarifasCambios;
begin
  Plan.Validar;
  if Length(Articulos) = 0 then
    raise Exception.Create('Selecciona artículos antes de guardar.');
  Conexion := Datos.unqryTablaG.Connection as TUniConnection;
  Usuario := Datos.IdentidadSesion.Usuario;
  if Conexion.InTransaction then
    raise Exception.Create('Termina la operación en curso.');
  // Módulo independiente para no cambiar el registro de la pantalla
  // abierta hasta tener la cabecera y todas sus líneas confirmadas.
  Borrador := TdmTarifasCambios.Create(Datos);
  try
    Borrador.AsignarContextoSesion(Datos.ContextoSesion);
    Q := TUniQuery.Create(Borrador);
    Q.Connection := Conexion;
    Conexion.StartTransaction;
    try
      Result := InsertarCabecera(Q, Plan, Usuario);
      if Plan.Rebajas then
        InsertarPeriodos(Q, Result, Plan, Usuario);
      Borrador.unqryTablaG.Connection := Conexion;
      Borrador.unqryTablaG.SQL.Text :=
        'SELECT * FROM fza_tarifas_cambios WHERE CODIGO_TARC = :ID';
      Borrador.unqryTablaG.ParamByName('ID').AsInteger := Result;
      Borrador.unqryTablaG.Open;
      if Plan.Rebajas then
      begin
        Borrador.unqryPeriodos.Connection := Conexion;
        Borrador.unqryPeriodos.SQL.Text :=
          'SELECT * FROM fza_tarifas_cambios_periodos ' +
          'WHERE CODIGO_TARC_TARCP = :ID';
        Borrador.unqryPeriodos.ParamByName('ID').AsInteger := Result;
        Borrador.unqryPeriodos.Open;
      end;
      for I := 1 to MaxEtapas do
        if Plan.Etapas[I].Activa then
        begin
          if Plan.Rebajas and not Borrador.unqryPeriodos.Locate(
            'NUMERO_TARCP', I, []) then
            raise Exception.Create('No se encuentra el periodo generado.');
          Borrador.ImportarLineasExcel(LineasPropuesta(Articulos, Plan, I),
            Nuevas, Actualizadas);
        end;
      Conexion.Commit;
    except
      if Conexion.InTransaction then
        Conexion.Rollback;
      raise;
    end;
  finally
    Borrador.Free;
  end;
end;

end.
