{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoModalAltaRapidaCliente                                   }
{    Tipo:       Formulario (Modal)                                            }
{ Versión:       1.0.0                                                         }
{   Fecha:       28/09/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo.                                    }
{  SPDX-License-Identifier: MPL-2.0                                            }
{  Descripción:                                                                }
{    Alta de un cliente con sus datos básicos para convertir un ticket.       }
{******************************************************************************}
unit inMtoModalAltaRapidaCliente;

interface

uses
  System.Classes, Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls,
  cxControls, cxContainer, cxEdit, cxTextEdit, cxMaskEdit,
  cxDropDownEdit, cxLabel, cxButtons, cxImageComboBox,
  inMtoFrmBase, inLibClientesPersistenciaIntf, inLibVerificacionNifIntf;

type
  TResultadoAltaRapidaCliente = record
    Aceptado: Boolean;
    Codigo: string;
    RazonSocial: string;
  end;

  TfrmModalAltaRapidaCliente = class(TfrmBase)
    lblRazonSocial: TcxLabel;
    edtRazonSocial: TcxTextEdit;
    lblNif: TcxLabel;
    edtNif: TcxTextEdit;
    btnValidarAeat: TcxButton;
    lblDireccion: TcxLabel;
    edtDireccion: TcxTextEdit;
    lblCodigoPostal: TcxLabel;
    edtCodigoPostal: TcxTextEdit;
    lblPoblacion: TcxLabel;
    edtPoblacion: TcxTextEdit;
    lblProvincia: TcxLabel;
    edtProvincia: TcxTextEdit;
    lblPais: TcxLabel;
    cbbPais: TcxComboBox;
    lblTipoIdentificacion: TcxLabel;
    cbbTipoIdentificacion: TcxImageComboBox;
    pnlBotones: TPanel;
    btnGuardar: TcxButton;
    btnCancelar: TcxButton;
    procedure btnValidarAeatClick(Sender: TObject);
    procedure btnGuardarClick(Sender: TObject);
    procedure PaisCambiado(Sender: TObject);
  private
    FResultado: TResultadoAltaRapidaCliente;
    FServicio: IAltaRapidaClientes;
    FVerificacion: IServicioVerificacionNif;
    FEmpresa: string;
    FUrlVies: string;
    FPaises: TArray<TPaisAltaRapidaCliente>;
    procedure Configurar;
    function LeerDatos: TDatosAltaRapidaCliente;
    function PaisSeleccionado: TPaisAltaRapidaCliente;
  public
    class function Ejecutar(AOwner: TComponent;
      const AServicio: IAltaRapidaClientes;
      const AVerificacion: IServicioVerificacionNif;
      const AEmpresa, AUrlVies: string): TResultadoAltaRapidaCliente;
  end;

implementation

uses
  System.SysUtils, System.Variants, System.UITypes, Vcl.Dialogs,
  inLibClientesAltaRapida,
  inLibDocumentoFiscal, inLibVerificacionNifRoi,
  inLibMsgVentas, inLibMsgComun, inLibMensajesVcl,
  inLibMsgVerificacionNif, inMtoVerificacionNifVcl;

{$R *.dfm}

class function TfrmModalAltaRapidaCliente.Ejecutar(AOwner: TComponent;
  const AServicio: IAltaRapidaClientes;
      const AVerificacion: IServicioVerificacionNif;
      const AEmpresa, AUrlVies: string): TResultadoAltaRapidaCliente;
var
  oFormulario: TfrmModalAltaRapidaCliente;
begin
  oFormulario := TfrmModalAltaRapidaCliente.Create(AOwner);
  try
    oFormulario.FServicio := AServicio;
    oFormulario.FEmpresa := AEmpresa;
    oFormulario.FVerificacion := AVerificacion;
    oFormulario.FUrlVies := AUrlVies;
    oFormulario.Configurar;
    oFormulario.ShowModal;
    Result := oFormulario.FResultado;
  finally
    FreeAndNil(oFormulario);
  end;
end;

procedure TfrmModalAltaRapidaCliente.Configurar;
var
  i: Integer;
begin
  Caption := STituloAltaRapidaCliente;
  lblRazonSocial.Caption := SCaptionRazonSocialAltaRapida;
  lblNif.Caption := SCaptionNifAltaRapida;
  btnValidarAeat.Caption := SValidarAeatAltaRapida;
  btnValidarAeat.Hint := SHintBotonVerificarNif;
  lblDireccion.Caption := SCaptionDireccionAltaRapida;
  lblCodigoPostal.Caption := SCaptionCodigoPostalAltaRapida;
  lblPoblacion.Caption := SCaptionPoblacionAltaRapida;
  lblProvincia.Caption := SCaptionProvinciaAltaRapida;
  lblPais.Caption := SCaptionPaisAltaRapida;
  btnGuardar.Caption := SCaptionGuardarAltaRapidaCliente;
  btnCancelar.Caption := SCaptionCancelarEsc;
  btnGuardar.Enabled := PuedeAltaRapidaCliente(Permisos);
  FPaises := FServicio.ConsultarPaises;
  for i := 0 to High(FPaises) do
  begin
    cbbPais.Properties.Items.Add(FPaises[i].Nombre);
    if PaisEsEspana(FPaises[i].Codigo, FPaises[i].Nombre) then
      cbbPais.ItemIndex := i;
  end;
  cbbPais.Properties.OnChange := PaisCambiado;
  PaisCambiado(nil);
end;

function TfrmModalAltaRapidaCliente.PaisSeleccionado: TPaisAltaRapidaCliente;
begin
  Result := Default(TPaisAltaRapidaCliente);
  if (cbbPais.ItemIndex >= 0) and
     (cbbPais.ItemIndex < Length(FPaises)) then
    Result := FPaises[cbbPais.ItemIndex];
end;

procedure TfrmModalAltaRapidaCliente.PaisCambiado(Sender: TObject);
var
  Pais: TPaisAltaRapidaCliente;
  Nacional: Boolean;
begin
  Pais := PaisSeleccionado;
  Nacional := PaisEsEspana(Pais.Codigo, Pais.Nombre);
  btnValidarAeat.Enabled := Nacional or Pais.EsUE;
  lblTipoIdentificacion.Enabled := not Nacional;
  cbbTipoIdentificacion.Enabled := not Nacional;
  if Pais.EsUE and not Nacional then
  begin
    btnValidarAeat.Caption := 'VIES';
    btnValidarAeat.Hint := SHintBotonVerificarRoi;
  end
  else
  begin
    btnValidarAeat.Caption := SValidarAeatAltaRapida;
    btnValidarAeat.Hint := SHintBotonVerificarNif;
  end;
end;

procedure TfrmModalAltaRapidaCliente.btnValidarAeatClick(Sender: TObject);
var
  Solicitud: TSolicitudVerificacionNif;
  sNombre: string;
  Pais: TPaisAltaRapidaCliente;
begin
  Pais := PaisSeleccionado;
  if Pais.EsUE and not PaisEsEspana(Pais.Codigo, Pais.Nombre) then
    ConsultarNifViesVcl(
      function: TResultadoVerificacionRoi
      begin
        Result := VerificarNifRoi(edtNif.Text, Pais.ISO2, FUrlVies);
      end)
  else if PaisEsEspana(Pais.Codigo, Pais.Nombre) then
  begin
    Solicitud := Default(TSolicitudVerificacionNif);
    Solicitud.CodigoEmpresa := FEmpresa;
    Solicitud.Nif := Trim(edtNif.Text);
    Solicitud.Nombre := Trim(edtRazonSocial.Text);
    if ConsultarRazonSocialAeat(Self,
      function: TResultadoVerificacionNif
      begin
        Result := FVerificacion.Verificar(Solicitud);
      end, True, sNombre) then
      edtRazonSocial.Text := sNombre;
  end;
end;

function TfrmModalAltaRapidaCliente.LeerDatos: TDatosAltaRapidaCliente;
begin
  Result := Default(TDatosAltaRapidaCliente);
  Result.RazonSocial := Trim(edtRazonSocial.Text);
  Result.Nif := Trim(edtNif.Text);
  Result.Direccion := Trim(edtDireccion.Text);
  Result.CodigoPostal := Trim(edtCodigoPostal.Text);
  Result.Poblacion := Trim(edtPoblacion.Text);
  Result.Provincia := Trim(edtProvincia.Text);
  Result.Pais := PaisSeleccionado;
  if cbbTipoIdentificacion.Enabled then
    Result.TipoIdentificacion := VarToStr(cbbTipoIdentificacion.EditValue);
  Result.ComprobarNif := True;
end;

procedure TfrmModalAltaRapidaCliente.btnGuardarClick(Sender: TObject);
var
  oDatos: TDatosAltaRapidaCliente;
  sError, Aviso: string;
begin
  oDatos := LeerDatos;
  sError := ErrorDatosAltaRapidaCliente(oDatos);
  if sError <> '' then
    ShowMessage_fza(sError)
  else if PuedeAltaRapidaCliente(Permisos) then
  begin
    Aviso := FServicio.AvisoNifRepetido(oDatos.Nif);
    if (Aviso <> '') and (MessageDlg_fza(Aviso, mtConfirmation,
      [mbYes, mbNo], 0) <> mrYes) then
      edtNif.SetFocus
    else
    begin
      FResultado.Codigo := FServicio.CrearCliente(oDatos,
        IdentidadSesion.Usuario,
        TarifaPropiaClienteNuevo(ParametrosApp, ParametrosCaja.TarifaDefecto));
      FResultado.RazonSocial := oDatos.RazonSocial;
      FResultado.Aceptado := True;
      ModalResult := mrOk;
    end;
  end;
end;

end.
