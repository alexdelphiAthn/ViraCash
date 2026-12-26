{******************************************************************************}
{                                                                              }
{  Módulo:       inMtoFacturasNormal                                           }
{    Tipo:       Formulario (Mto) descendiente                                 }
{ Versión:       1.0.0                                                         }
{   Fecha:       17/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Pantalla de facturas NORMALES (venta mayor).                              }
{    Descendiente de TfrmMtoFacturasBase: cambia el filtro TIPO_FAC y deja     }
{    elegir, opcionalmente, el vendedor que cobra la comisión.                 }
{    Las customizaciones de vista (columnas, anchos, orden) van en el .dfm     }
{    propio o en fza_usuarios_perfiles bajo la clave 'frmMtoFacturasNormal'.   }
{******************************************************************************}
unit inMtoFacturasNormal;

interface

uses
  inLibRegistroPantallas,
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  inMtoFacturasBase, cxGraphics, cxControls, cxLookAndFeels,
  cxLookAndFeelPainters, cxStyles, Data.DB, cxDBData, cxCalendar,
  cxCurrencyEdit, cxTextEdit, cxCheckBox, cxSpinEdit, cxButtonEdit,
  cxDropDownEdit, cxMemo, cxDBLookupComboBox, cxBlobEdit, cxContainer, cxEdit,
  Vcl.Menus, JvBaseDlg, JvCalc, Vcl.ExtCtrls, dxShellDialogs, System.Actions,
  Vcl.ActnList, JvComponentBase, JvEnterTab, cxLocalization, Vcl.StdCtrls,
  cxRadioGroup, cxNavigator, cxDBNavigator, cxSplitter, cxGroupBox, cxDBLabel,
  cxDBEdit, cxImage, Vcl.Buttons, cxLookupEdit, cxDBLookupEdit, cxMaskEdit,
  cxLabel, cxButtons, cxGridBandedTableView, cxGridDBBandedTableView,
  cxGridLevel, cxGridCustomTableView, cxGridTableView, cxGridDBTableView,
  cxClasses, cxGridCustomView, cxGrid, cxPC, cxScrollBox;

type
  TfrmMtoFacturasNormal = class(TfrmMtoFacturasBase)
    btnEmitirEDoc: TcxButton;
    tsParametrosEDoc: TcxTabSheet;
    cxgrpbxParametrosEDoc: TcxGroupBox;
    lblCodigoOficinaContable: TcxLabel;
    txtCODIGO_OFICINA_CONTABLE_FACTURA: TcxDBTextEdit;
    lblCodigoOrganoGestor: TcxLabel;
    txtCODIGO_ORGANO_GESTOR_FACTURA: TcxDBTextEdit;
    lblCodigoUnidadTramitadora: TcxLabel;
    txtCODIGO_UNIDAD_TRAMITADORA_FACTURA: TcxDBTextEdit;
    lblNombrePersonaCliente: TcxLabel;
    txtNOMBRE_PERSONA_CLIENTE_FACTURA: TcxDBTextEdit;
    lblApellidosPersonaCliente: TcxLabel;
    txtAPELLIDOS_PERSONA_CLIENTE_FACTURA: TcxDBTextEdit;
    cbbVendedorFactura: TcxDBLookupComboBox;
    procedure btnEmitirEDocClick(Sender: TObject);
  private
    function CompletarPersonaFisica(AEsEmisor: Boolean; const ANif: string;
      var ANombre, AApellidos: string): Boolean;
  protected
    procedure AplicarEdicionCabecera(AEditable, ASubsanando: Boolean); override;
  public
    procedure CrearTablaPrincipal; override;
    function NombreVistaListado: string; override;
    function TipoFacturaFiltro: string; override;
  end;

implementation

uses
  inLibMensajesVcl,
  inLibFacturae, inLibMsgFacturas, UniDataFacturas,
  UniDataFacturaeRepositorio;

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

function TfrmMtoFacturasNormal.CompletarPersonaFisica(
  AEsEmisor: Boolean; const ANif: string; var ANombre, AApellidos: string):
  Boolean;
var
  aValores: array[0..1] of string;
  sTitulo, sEtiquetaApellido: string;
begin
  aValores[0] := ANombre;
  aValores[1] := AApellidos;
  sTitulo := STituloEmitirEDoc;
  sEtiquetaApellido := lblApellidosPersonaCliente.Caption;
  if AEsEmisor then
  begin
    sTitulo := Format('%s (%s)', [STituloDatosEmisorFacturae, ANif]);
    sEtiquetaApellido := STextoPrimerApellidoEmisorFacturae;
  end;
  Result := InputQuery_fza(sTitulo,
    [lblNombrePersonaCliente.Caption, sEtiquetaApellido], aValores,
    function(const AValores: array of string): Boolean
    var
      sCampo: string;
    begin
      sCampo := '';
      if not NombrePersonalFacturaeInformado(AValores[0]) then
        sCampo := lblNombrePersonaCliente.Caption
      else if not NombrePersonalFacturaeInformado(AValores[1]) then
        sCampo := sEtiquetaApellido;
      Result := sCampo = '';
      if not Result then
        ShowMessage_fza(Format(SErrorFacturaeFaltaCampo, [sCampo]));
    end);
  if Result then
  begin
    ANombre := aValores[0];
    AApellidos := aValores[1];
  end;
end;

procedure TfrmMtoFacturasNormal.btnEmitirEDocClick(Sender: TObject);
var
  oDialogo: TSaveDialog;
  oResultado: TFacturaeResultado;
  sSerie: string;
  sNumero: string;
begin
  if (dsTablaG.DataSet = nil) or
     (not dsTablaG.DataSet.Active) or
     dsTablaG.DataSet.IsEmpty then
  begin
    ShowMessage_fza(SErrorBorradorVentaMayorNoSeleccionado);
    Abort;
  end;
  if (dsTablaG.DataSet.State = dsInsert) or
     (dsTablaG.DataSet.State = dsEdit) then
  begin
    ShowMessage_fza(SErrorGuardarAntesEmitirEdoc);
    Abort;
  end;
  sSerie := dsTablaG.DataSet.FieldByName('SERIE_FAC').AsString;
  sNumero := dsTablaG.DataSet.FieldByName('NUMERO_FAC').AsString;
  oDialogo := TSaveDialog.Create(Self);
  try
    oDialogo.Title := STituloEmitirEDoc;
    oDialogo.Filter := SCaptionFiltroFacturae;
    oDialogo.DefaultExt := 'xsig';
    oDialogo.Options := oDialogo.Options + [ofOverwritePrompt];
    oDialogo.FileName := NombreArchivoFacturae(sSerie, sNumero);
    if oDialogo.Execute then
    begin
      oResultado := EmitirFacturae(
        CrearRepositorioFacturaeUniDAC(ConexionPrincipal),
        ContextoSesion, sSerie, sNumero, oDialogo.FileName,
        CompletarPersonaFisica);
      dsTablaG.DataSet.Refresh;
      ShowMessage_fza(Format(SInfoEdocEmitido, [oResultado.Archivo]));
    end;
  finally
    FreeAndNil(oDialogo);
  end;
end;

procedure TfrmMtoFacturasNormal.AplicarEdicionCabecera(
  AEditable, ASubsanando: Boolean);
begin
  inherited;
  cbbVendedorFactura.Enabled := AEditable and not ASubsanando;
end;

procedure TfrmMtoFacturasNormal.CrearTablaPrincipal;
begin
  inherited;
  // El vendedor es opcional y se elige entre los empleados; sustituye al
  // código de cajero de solo lectura de la base, que queda oculto.
  cbbVendedorFactura.Properties.ListSource := dmmFacturas.dsVendedoresFac;
end;

function TfrmMtoFacturasNormal.NombreVistaListado: string;
begin
  Result := 'vi_facturas_normales';
end;

function TfrmMtoFacturasNormal.TipoFacturaFiltro: string;
begin
  Result := 'NORMAL';
end;

initialization
  RegistrarPantalla(TfrmMtoFacturasNormal);
  ForceReferenceToClass(TfrmMtoFacturasNormal);
end.
