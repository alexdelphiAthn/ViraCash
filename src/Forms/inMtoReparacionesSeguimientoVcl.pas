{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoReparacionesSeguimientoVcl                               }
{    Tipo:       Formulario (Mto)                                              }
{ Versión:       1.0.0                                                         }
{   Fecha:       30/10/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Seguimiento de reparaciones y conservación de evidencias.                 }
{******************************************************************************}
unit inMtoReparacionesSeguimientoVcl;

interface

uses
  System.Classes, Vcl.Controls, Vcl.ExtCtrls, cxGridDBTableView,
  cxDropDownEdit, cxListBox, cxLabel, cxMemo, cxTextEdit,
  inLibReparacionesEvidencias,
  inMtoGarantiasReparacionesVcl, UniDataReparacionesPantalla,
  inLibParametrosIntf;

type
  TPanelMovimientosReparacion = class(TPanelReparaciones)
  private
    FVista: TcxGridDBTableView;
    procedure EtiquetaFabricanteClick(Sender: TObject);
    procedure EtiquetaClienteClick(Sender: TObject);
    procedure ImprimirEtiqueta(AFabricante: Boolean);
    procedure NuevoClick(Sender: TObject);
    procedure SeguimientoClick(Sender: TObject);
    procedure ReintentarClick(Sender: TObject);
    procedure Anadir(ARelacionado, AReintento: Boolean);
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl;
      ADatos: TDatosPantallaReparaciones;
      const AEnlaces: TEnlacesReparaciones); override;
  end;

  TPanelFotosReparacion = class(TPanelReparaciones)
  private
    FEvidencias: TArray<TEvidenciaReparacion>;
    FIndices: TArray<Integer>;
    FComentario: TcxMemo;
    FParametros: IParametrosAplicacion;
    FReparacion: Int64;
    FReferencia: string;
    FCarpetaCargada: string;
    FLista: TcxListBox;
    FImagen: TImage;
    FFase: TcxComboBox;
    FRotulo: TcxLabel;
    FRutaAnterior: TcxTextEdit;
    function RutaReparacion(const AInstalacion: string): string;
    function Carpeta: string;
    procedure MostrarAvisoAnterior;
    procedure ComprobarCarpeta;
    procedure DescargarClick(Sender: TObject);
    procedure AnadirClick(Sender: TObject);
    procedure AnadirEvidencia;
    procedure EditarClick(Sender: TObject);
    procedure EditarEvidencia;
    procedure QuitarClick(Sender: TObject);
    procedure QuitarEvidencia;
    procedure RefrescarClick(Sender: TObject);
    procedure SeleccionarClick(Sender: TObject);
    procedure RecibirFotos;
    procedure RefrescarFotos;
    procedure CargarFases;
    procedure MostrarEvidencias;
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl;
      ADatos: TDatosPantallaReparaciones;
      const AEnlaces: TEnlacesReparaciones); override;
    procedure Configurar(const AParametros: IParametrosAplicacion);
    procedure MostrarReparacion(AReparacion: Int64;
      const AReferencia: string);
  end;

implementation

uses
  System.SysUtils, System.IOUtils, System.Hash, Vcl.Imaging.pngimage,
  Vcl.StdCtrls, Vcl.Dialogs, System.UITypes,
  inLibReparacionesMovimientos, inMtoModalMovimientoReparacion,
  inLibMsgReparaciones, inLibMensajesVcl, inLibFotosNube,
  inLibViraCashApi, inMtoModalEvidenciaReparacion;

constructor TPanelMovimientosReparacion.CreatePanel(AOwner: TComponent;
  AParent: TWinControl; ADatos: TDatosPantallaReparaciones;
  const AEnlaces: TEnlacesReparaciones);
begin
  inherited;
  CrearBoton(SImpresoEtiquetaFabricante, 150, EtiquetaFabricanteClick);
  CrearBoton(SImpresoEtiquetaCliente, 140, EtiquetaClienteClick);
  CrearBoton(SMovimientoNuevo, 130, NuevoClick);
  CrearBoton(SMovimientoContinuar, 155, SeguimientoClick);
  CrearBoton(SMovimientoReintentar, 150, ReintentarClick);
  FVista := CrearVista(alClient, 0, FDatos.Movimientos.Origen);
  CrearColumna(FVista, 'ID_GARMOV', 'Nº', 65);
  CrearColumna(FVista, 'INSTANTE_GARMOV', SMovimientoFecha, 135);
  CrearColumna(FVista, 'ORIGEN_GARMOV', SMovimientoOrigen, 130);
  CrearColumna(FVista, 'DESTINO_GARMOV', SMovimientoDestino, 130);
  CrearColumna(FVista, 'OBJETO_GARMOV', SMovimientoObjeto, 180);
  CrearColumna(FVista, 'ESTADO_GARMOV', SMovimientoEstado, 105);
  CrearColumna(FVista, 'AGENCIA_GARMOV', SMovimientoAgencia, 100);
  CrearColumna(FVista, 'TRACKING_GARMOV', SMovimientoTracking, 150);
  CrearColumna(FVista, 'INCIDENCIA_GARMOV', SMovimientoIncidencia, 280);
  CrearColumna(FVista, 'ID_ANTERIOR_GARMOV', SMovimientoAnterior, 110);
  CrearColumna(FVista, 'USUARIO_ALTA', SMovimientoUsuario, 100);
end;

procedure TPanelMovimientosReparacion.ImprimirEtiqueta(
  AFabricante: Boolean);
var
  iMovimiento: Int64;
begin
  Accion(
    procedure
    begin
      iMovimiento := FDatos.Movimientos.Actual.Anterior;
      if iMovimiento = 0 then
        raise EArgumentException.Create(SMovimientoSeleccionar);
      FEnlaces.Etiqueta(AFabricante, iMovimiento);
    end);
end;

procedure TPanelMovimientosReparacion.EtiquetaFabricanteClick(
  Sender: TObject);
begin
  ImprimirEtiqueta(True);
end;

procedure TPanelMovimientosReparacion.EtiquetaClienteClick(Sender: TObject);
begin
  ImprimirEtiqueta(False);
end;

procedure TPanelMovimientosReparacion.Anadir(ARelacionado,
  AReintento: Boolean);
var
  rMovimiento: TMovimientoReparacion;
begin
  rMovimiento := Default(TMovimientoReparacion);
  if ARelacionado then
    rMovimiento := FDatos.Movimientos.Actual;
  if ARelacionado and (rMovimiento.Anterior = 0) then
    raise EArgumentException.Create(SMovimientoSeleccionar);
  rMovimiento.Reparacion := FEnlaces.ReparacionActual();
  if rMovimiento.Reparacion <= 0 then
    raise EArgumentException.Create(SInfoSinReparacion);
  rMovimiento.Usuario := FEnlaces.Usuario;
  if AReintento then
    rMovimiento.Seguimiento := '';
  if TfrmModalMovimientoReparacion.Ejecutar(Self, rMovimiento) then
    FDatos.Movimientos.Registrar(rMovimiento);
end;

procedure TPanelMovimientosReparacion.NuevoClick(Sender: TObject);
begin
  Accion(
    procedure
    begin
      Anadir(False, False);
    end);
end;

procedure TPanelMovimientosReparacion.SeguimientoClick(Sender: TObject);
begin
  Accion(
    procedure
    begin
      Anadir(True, False);
    end);
end;

procedure TPanelMovimientosReparacion.ReintentarClick(Sender: TObject);
begin
  Accion(
    procedure
    begin
      Anadir(True, True);
    end);
end;

constructor TPanelFotosReparacion.CreatePanel(AOwner: TComponent;
  AParent: TWinControl; ADatos: TDatosPantallaReparaciones;
  const AEnlaces: TEnlacesReparaciones);
begin
  inherited;
  CrearBoton(SFotosDescargar, 215, DescargarClick);
  CrearBoton(SFotosRefrescar, 100, RefrescarClick);
  CrearBoton(SFotosAnadir, 165, AnadirClick);
  CrearBoton(SFotosEditar, 165, EditarClick);
  CrearBoton(SFotosQuitar, 92, QuitarClick);
  FFase := TcxComboBox.Create(Self);
  FFase.Parent := FBotonera;
  FFase.SetBounds(EscalarDpi(786), EscalarDpi(8), EscalarDpi(185), 26);
  FFase.Properties.DropDownListStyle := lsFixedList;
  FFase.Properties.Items.Add(SFotosTodasFases);
  FFase.ItemIndex := 0;
  FFase.Properties.OnChange := RefrescarClick;
  FRotulo := TcxLabel.Create(Self);
  FRotulo.Parent := Self;
  FRotulo.Align := alTop;
  FRotulo.Transparent := True;
  FRotulo.Properties.WordWrap := True;
  FRotulo.Height := EscalarDpi(48);
  FRutaAnterior := TcxTextEdit.Create(Self);
  FRutaAnterior.Visible := False;
  FRutaAnterior.Parent := Self;
  FRutaAnterior.Top := FRotulo.Top + FRotulo.Height;
  FRutaAnterior.Align := alTop;
  FRutaAnterior.Properties.ReadOnly := True;
  FRutaAnterior.ShowHint := True;
  FLista := TcxListBox.Create(Self);
  FLista.Parent := Self;
  FLista.Align := alLeft;
  FLista.Width := EscalarDpi(330);
  FLista.OnClick := SeleccionarClick;
  FLista.OnDblClick := EditarClick;
  FComentario := TcxMemo.Create(Self);
  FComentario.Parent := Self;
  FComentario.Align := alBottom;
  FComentario.Height := EscalarDpi(110);
  FComentario.Properties.ReadOnly := True;
  FComentario.Properties.ScrollBars := ssVertical;
  FImagen := TImage.Create(Self);
  FImagen.Parent := Self;
  FImagen.Align := alClient;
  FImagen.Proportional := True;
  FImagen.Stretch := True;
  FImagen.Center := True;
end;

procedure TPanelFotosReparacion.Configurar(
  const AParametros: IParametrosAplicacion);
begin
  FParametros := AParametros;
  if FReparacion > 0 then
    MostrarReparacion(FReparacion, FReferencia);
end;

function TPanelFotosReparacion.RutaReparacion(
  const AInstalacion: string): string;
var
  sBase: string;
begin
  Result := '';
  sBase := FParametros.GetPath('appDirFotos');
  if Trim(sBase) <> '' then
  begin
    Result := TPath.Combine(sBase, 'reparaciones');
    Result := TPath.Combine(Result, AInstalacion);
    Result := TPath.Combine(Result, IntToStr(FReparacion));
  end;
end;

function TPanelFotosReparacion.Carpeta: string;
var
  sReferencia, sClave: string;
begin
  Result := '';
  if Assigned(FParametros) and (FReparacion > 0) then
  begin
    sReferencia := TClienteViraCashApi.Referencia(FParametros);
    if sReferencia <> '' then
      Result := RutaReparacion(THashSHA2.GetHashString(sReferencia))
    else
    begin
      // La carpeta antigua sin referencia puede mezclar varias bases.
      sClave := FDatos.ClaveFotosLocales(FReparacion);
      if sClave <> '' then
        Result := RutaReparacion('local-' + THashSHA2.GetHashString(sClave));
    end;
  end;
end;

procedure TPanelFotosReparacion.MostrarAvisoAnterior;
var
  sRuta, Texto: string;
begin
  sRuta := '';
  if (FCarpetaCargada <> '') and
     (TClienteViraCashApi.Referencia(FParametros) = '') then
  begin
    sRuta := RutaReparacion(THashSHA2.GetHashString(''));
    if not HayEvidenciasReparacion(sRuta) then
      sRuta := '';
  end;
  if sRuta <> '' then
    Texto := SFotosSinAsignar
  else
    Texto := SFotosInstrucciones;
  // Los catálogos anteriores usan %d para el identificador interno.
  FRotulo.Caption := Format(StringReplace(Texto,
    '%d', '%s', [rfReplaceAll]), [FReferencia]);
  FRutaAnterior.Text := sRuta;
  FRutaAnterior.Hint := sRuta;
  FRutaAnterior.Visible := sRuta <> '';
end;

procedure TPanelFotosReparacion.ComprobarCarpeta;
begin
  if Carpeta <> FCarpetaCargada then
  begin
    RefrescarFotos;
    raise EArgumentException.Create(SFotosEdicionConflicto);
  end;
  if (FReparacion <= 0) or not Assigned(FParametros) then
    raise EArgumentException.Create(SInfoSinReparacion);
  if Trim(FParametros.GetPath('appDirFotos')) = '' then
    raise EArgumentException.Create(SFotosConfigurarCarpeta);
  if FCarpetaCargada = '' then
    raise EArgumentException.Create(SInfoSinReparacion);
end;

procedure TPanelFotosReparacion.MostrarReparacion(AReparacion: Int64;
  const AReferencia: string);
begin
  if (AReparacion <> FReparacion) or (AReferencia <> FReferencia) or
    (Carpeta <> FCarpetaCargada) then
  begin
    FReparacion := AReparacion;
    FReferencia := AReferencia;
    RefrescarFotos;
  end;
end;

procedure TPanelFotosReparacion.CargarFases;
var
  rEvidencia: TEvidenciaReparacion;
  sSeleccion: string;
begin
  sSeleccion := FFase.Text;
  FFase.Properties.OnChange := nil;
  try
    FFase.Properties.Items.Clear;
    FFase.Properties.Items.Add(SFotosTodasFases);
    for rEvidencia in FEvidencias do
      if FFase.Properties.Items.IndexOf(rEvidencia.Fase) < 0 then
        FFase.Properties.Items.Add(rEvidencia.Fase);
    FFase.ItemIndex := FFase.Properties.Items.IndexOf(sSeleccion);
    if FFase.ItemIndex < 0 then
      FFase.ItemIndex := 0;
  finally
    FFase.Properties.OnChange := RefrescarClick;
  end;
end;

procedure TPanelFotosReparacion.MostrarEvidencias;
var
  iIndice: Integer;
  rEvidencia: TEvidenciaReparacion;
begin
  FIndices := nil;
  for iIndice := 0 to High(FEvidencias) do
  begin
    rEvidencia := FEvidencias[iIndice];
    if (FFase.ItemIndex = 0) or (rEvidencia.Fase = FFase.Text) then
    begin
      SetLength(FIndices, Length(FIndices) + 1);
      FIndices[High(FIndices)] := iIndice;
      FLista.Items.Add(FechaEvidenciaReparacion(rEvidencia.Instante) +
        ' · ' + rEvidencia.Fase);
    end;
  end;
  if FLista.Items.Count > 0 then
  begin
    FLista.ItemIndex := 0;
    SeleccionarClick(nil);
  end;
end;

procedure TPanelFotosReparacion.RefrescarFotos;
begin
  FLista.Items.Clear;
  FImagen.Picture.Assign(nil);
  FComentario.Clear;
  FEvidencias := nil;
  FCarpetaCargada := Carpeta;
  MostrarAvisoAnterior;
  if FCarpetaCargada <> '' then
    FEvidencias := LeerEvidenciasReparacion(FCarpetaCargada);
  CargarFases;
  MostrarEvidencias;
end;

procedure TPanelFotosReparacion.RecibirFotos;
var
  aArchivos: TArray<string>;
  sArchivo, sCarpeta, sDestino, sError: string;
begin
  ComprobarCarpeta;
  sCarpeta := FCarpetaCargada;
  if not DescargarFotosArticulo(FParametros, '', aArchivos, sError,
    FReparacion) then
    raise EArgumentException.Create(sError);
  try
    ForceDirectories(sCarpeta);
    for sArchivo in aArchivos do
    begin
      sDestino := TPath.Combine(sCarpeta, ExtractFileName(sArchivo));
      if TFile.Exists(sDestino) then
      begin
        if THashSHA2.GetHashStringFromFile(sArchivo) <>
           THashSHA2.GetHashStringFromFile(sDestino) then
          raise EArgumentException.Create(Format(SFotosConflicto,
            [ExtractFileName(sArchivo)]));
      end
      else
        TFile.Copy(sArchivo, sDestino, False);
    end;
  finally
    LimpiarDescargaTemporal(aArchivos);
  end;
  RefrescarFotos;
end;

procedure TPanelFotosReparacion.EditarEvidencia;
var
  rOriginal: TEvidenciaReparacion;
  iIndice: Integer;
begin
  ComprobarCarpeta;
  if (FLista.ItemIndex < 0) or (FLista.ItemIndex >= Length(FIndices)) then
    raise EArgumentException.Create(SFotosSeleccionar);
  rOriginal := FEvidencias[FIndices[FLista.ItemIndex]];
  if TfrmModalEvidenciaReparacion.Editar(Self, rOriginal,
    FFase.Properties.Items) then
  begin
    FFase.ItemIndex := 0;
    RefrescarFotos;
    for iIndice := 0 to High(FIndices) do
      if FEvidencias[FIndices[iIndice]].Recibo = rOriginal.Recibo then
        FLista.ItemIndex := iIndice;
    SeleccionarClick(nil);
  end;
end;

procedure TPanelFotosReparacion.EditarClick(Sender: TObject);
begin
  Accion(EditarEvidencia);
end;

procedure TPanelFotosReparacion.QuitarClick(Sender: TObject);
begin
  Accion(QuitarEvidencia);
end;

procedure TPanelFotosReparacion.QuitarEvidencia;
var
  rOriginal: TEvidenciaReparacion;
begin
  ComprobarCarpeta;
  if (FLista.ItemIndex < 0) or (FLista.ItemIndex >= Length(FIndices)) then
    raise EArgumentException.Create(SFotosSeleccionarQuitar);
  rOriginal := FEvidencias[FIndices[FLista.ItemIndex]];
  if MessageDlg_fza(Format(SFotosConfirmarQuitar,
    [FechaEvidenciaReparacion(rOriginal.Instante), rOriginal.Fase]),
    mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes then
  begin
    QuitarEvidenciaReparacion(rOriginal, FEnlaces.Usuario);
    RefrescarFotos;
  end;
end;

procedure TPanelFotosReparacion.AnadirEvidencia;
begin
  ComprobarCarpeta;
  if TfrmModalEvidenciaReparacion.Ejecutar(Self, FCarpetaCargada,
    FFase.Properties.Items) then
  begin
    FFase.ItemIndex := 0;
    RefrescarFotos;
  end;
end;

procedure TPanelFotosReparacion.AnadirClick(Sender: TObject);
begin
  Accion(AnadirEvidencia);
end;

procedure TPanelFotosReparacion.DescargarClick(Sender: TObject);
begin
  Accion(RecibirFotos);
end;

procedure TPanelFotosReparacion.RefrescarClick(Sender: TObject);
begin
  RefrescarFotos;
end;

procedure TPanelFotosReparacion.SeleccionarClick(Sender: TObject);
var
  rEvidencia: TEvidenciaReparacion;
begin
  FImagen.Picture.Assign(nil);
  FComentario.Clear;
  if FLista.ItemIndex >= 0 then
  begin
    rEvidencia := FEvidencias[FIndices[FLista.ItemIndex]];
    FComentario.Text := FechaEvidenciaReparacion(rEvidencia.Instante) +
      sLineBreak +
      rEvidencia.Comentario;
    if (rEvidencia.Archivo <> '') and FileExists(rEvidencia.Archivo) then
      FImagen.Picture.LoadFromFile(rEvidencia.Archivo);
  end;
end;

end.
