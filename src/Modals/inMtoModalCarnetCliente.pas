unit inMtoModalCarnetCliente;

interface

uses
  Uni;

procedure ConfigurarCarnetConsultoria(AConexion: TUniConnection;
  const AEmpresa: string);
procedure AsociarCarnetConsultoria(AConexion: TUniConnection);
procedure EmitirValeCarnetConsultoria(AConexion: TUniConnection;
  const AEmpresa: string; APedirCodigoCarnet: Boolean = False);

implementation

uses
  System.SysUtils, System.StrUtils, inLibCarnetCliente,
  UniDataCarnetCliente, inLibMensajesVcl, inLibFTicket, inMtoPreviewTicket;

procedure ConfigurarCarnetConsultoria(AConexion: TUniConnection;
  const AEmpresa: string);
var
  rRegla: TReglaCarnetCliente;
  aValores: array[0..7] of string;
begin
  rRegla := LeerReglaCarnet(AConexion, AEmpresa);
  aValores[0] := IfThen(rRegla.Activa, 'S', 'N');
  if rRegla.Modo = '' then
  begin
    rRegla.Modo := 'M';
    rRegla.Plazo := 1;
    rRegla.PuntosPorEuro := 1;
    rRegla.Umbral := 100;
    rRegla.EurosPorPunto := 0.05;
  end;
  aValores[1] := CurrToStr(rRegla.PuntosPorEuro);
  aValores[2] := CurrToStr(rRegla.Umbral);
  aValores[3] := FloatToStr(rRegla.EurosPorPunto);
  aValores[4] := rRegla.FamiliasCompra;
  aValores[5] := rRegla.FamiliasCanje;
  aValores[6] := rRegla.Modo;
  aValores[7] := IntToStr(rRegla.Plazo);
  if InputQuery_fza('Regla del carnet de cliente', ['Activar (S/N)',
    'Puntos por euro', 'Puntos mínimos', 'Euros por punto',
    'Códigos de familias que suman puntos, separados por comas',
    'Códigos de familias de canje, separados por comas',
    'Emisión (I inmediata, M mes natural, D días, P meses)',
    'Plazo para D o P'], aValores, nil) then
  begin
    rRegla.Activa := SameText(Trim(aValores[0]), 'S');
    rRegla.PuntosPorEuro := StrToCurr(Trim(aValores[1]));
    rRegla.Umbral := StrToCurr(Trim(aValores[2]));
    rRegla.EurosPorPunto := StrToFloat(Trim(aValores[3]));
    rRegla.FamiliasCompra := Trim(aValores[4]);
    rRegla.FamiliasCanje := Trim(aValores[5]);
    rRegla.Modo := UpperCase(Trim(aValores[6]));
    rRegla.Plazo := StrToIntDef(Trim(aValores[7]), 0);
    GuardarReglaCarnet(AConexion, AEmpresa, rRegla);
  end;
end;

procedure AsociarCarnetConsultoria(AConexion: TUniConnection);
var
  sCliente, sCodigo: string;
begin
  sCliente := '';
  if InputQuery_fza('Asociar carnet', 'Código del cliente', sCliente) then
  begin
    sCliente := Trim(sCliente);
    sCodigo := CarnetDeCliente(AConexion, sCliente);
    if sCodigo = '' then
      sCodigo := 'VC-C-' + TGUID.NewGuid.ToString.Replace('-', '').
        Replace('{', '').Replace('}', '');
    if InputQuery_fza('Asociar carnet',
      'Código de barras del carnet (prefijo VC-C-)', sCodigo) then
      GuardarCarnetCliente(AConexion, sCliente, sCodigo);
  end;
end;

procedure EmitirValeCarnetConsultoria(AConexion: TUniConnection;
  const AEmpresa: string; APedirCodigoCarnet: Boolean);
var
  sCliente, sPregunta: string;
  rResumen: TResumenCarnetTicket;
  oTicket: TTicketTermico;
begin
  sCliente := '';
  sPregunta := 'Código del cliente';
  if APedirCodigoCarnet then
    sPregunta := 'Escanea el carnet o escribe su código de barras';
  if InputQuery_fza('Emitir vale del carnet', sPregunta, sCliente) then
  begin
    if APedirCodigoCarnet then
    begin
      sCliente := BuscarClienteCarnet(AConexion, sCliente);
      if sCliente = '' then
      begin
        ShowMessage_fza('El carnet no está asociado a un cliente activo.');
        Exit;
      end;
    end;
    rResumen := Default(TResumenCarnetTicket);
    rResumen.Emitido := SolicitarValeCarnet(AConexion, AEmpresa,
      Trim(sCliente));
    if rResumen.Emitido.Codigo = '' then
      ShowMessage_fza('El cliente no tiene un vale disponible ni puntos ' +
        'suficientes cuyo plazo de emisión haya vencido.')
    else
    begin
      oTicket := TTicketTermico.Create('DEBUG');
      try
        oTicket.Inicializar;
        oTicket.EscribirCarnetCliente(rResumen);
        if rResumen.Emitido.Saldo <> rResumen.Emitido.Importe then
          oTicket.TextoColumnas('Saldo disponible',
            FormatCurr('0.00', rResumen.Emitido.Saldo) + ' EUR');
        oTicket.AvanzarYCortarPapel(4);
        VisualizarTicket(oTicket.ObtenerComandos);
      finally
        oTicket.Free;
      end;
    end;
  end;
end;

end.
