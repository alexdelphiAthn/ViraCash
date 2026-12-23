{******************************************************************************}
{                                                                              }
{  Módulo:       inLibPresentacionDocumento                                   }
{    Tipo:       Librería                                                      }
{ Versión:       1.0.0                                                         }
{   Fecha:       27/07/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Textos comunes de presentación para documentos de compra y venta.         }
{******************************************************************************}
unit inLibPresentacionDocumento;

interface

uses
  Data.DB, Vcl.Controls, cxLabel, cxEdit, cxDBLookupComboBox;

type
  TObtenerTotalDocumento = function: Double of object;

procedure VincularAlmacenCabecera(AAlmacen: TcxDBLookupComboBox;
  AEmpresa: TcxCustomEdit; ALista: TDataSource);

procedure VincularEmpresaDocumento(AEmpresa: TcxDBLookupComboBox;
  ALista: TDataSource);
procedure VincularEmpresaCompra(AEmpresa: TcxDBLookupComboBox;
  ATitulo: TcxLabel; ALista: TDataSource);

function TextoProveedorDocumento(
  ACabecera, AProveedores: TDataSet;
  const ACampoCodigoProveedor: string): string;
function TextoTotalPrendasDocumento(
  ACabecera: TDataSet;
  AObtenerTotal: TObtenerTotalDocumento;
  const AFormato: string = '#,##0'): string;

// Los controles se reciben como pares porcentaje/importe tras los títulos.
procedure MostrarRecargoDocumento(ADatos: TDataSet;
  const ASufijo: string; const AControles: array of TControl);

implementation

uses
  inLibMsgFacturas, inLibMsgCompras, inLibComboProveedorDocumentoVcl,
  Winapi.Windows, cxPC, cxDropDownEdit, cxLookupEdit, cxTextEdit,
  System.SysUtils, System.Math, System.Variants, System.Classes;

type
  TEnlaceAlmacenCabecera = class(TComponent)
  private
    FEmpresa: TcxCustomEdit;
    FActualizando: Boolean;
    procedure AlCambiarAlmacen(Sender: TObject);
  end;

procedure VincularAlmacenCabecera(AAlmacen: TcxDBLookupComboBox;
  AEmpresa: TcxCustomEdit; ALista: TDataSource);
var
  Enlace: TEnlaceAlmacenCabecera;
begin
  Enlace := TEnlaceAlmacenCabecera.Create(AAlmacen);
  Enlace.FEmpresa := AEmpresa;
  AAlmacen.Properties.ListSource := ALista;
  AAlmacen.Properties.OnEditValueChanged := Enlace.AlCambiarAlmacen;
end;

procedure TEnlaceAlmacenCabecera.AlCambiarAlmacen(Sender: TObject);
var
  Selector: TcxDBLookupComboBox;
  Datos, Lista: TDataSet;
  Almacen, Empresa: string;
begin
  Selector := TcxDBLookupComboBox(Sender);
  // Navegar, cancelar o cargar el almacén por defecto al cambiar de
  // empresa no equivale a elegir otro almacén en el desplegable.
  if not FActualizando and not (csDestroying in Selector.ComponentState) and
     Selector.Focused and Assigned(Selector.DataBinding.DataSource) and
     Assigned(Selector.Properties.ListSource) then
  begin
    Datos := Selector.DataBinding.DataSource.DataSet;
    Lista := Selector.Properties.ListSource.DataSet;
    Almacen := Trim(VarToStr(Selector.EditingValue));
    if Assigned(Datos) and (Datos.State in dsEditModes) and
       Assigned(Lista) and Lista.Active and (Almacen <> '') and
       FEmpresa.Enabled and not FEmpresa.ActiveProperties.ReadOnly and
       not SameText(Almacen, Datos.FieldByName(
         Selector.DataBinding.DataField).AsString) then
    begin
      Empresa := Trim(VarToStr(Lista.Lookup('CODIGO_ALM_ALM', Almacen,
        'CODIGO_EMP_ALM')));
      if (Empresa <> '') and (Empresa <> '0') and
         not SameText(Empresa, Trim(VarToStr(FEmpresa.EditValue))) then
      begin
        FActualizando := True;
        try
          // Fijar primero el almacén para que el ajuste de empresa lo
          // conserve. Usar el editor activa la copia de los datos fiscales.
          Selector.PostEditValue;
          FEmpresa.EditValue := Empresa;
          FEmpresa.PostEditValue;
        finally
          FActualizando := False;
        end;
      end;
    end;
  end;
end;

type
  TAjusteEmpresaCompra = class(TComponent)
  private
    FEmpresa: TcxDBLookupComboBox;
    FTitulo: TcxLabel;
    procedure AjustarFila(Sender: TObject);
  end;

procedure VincularEmpresaDocumento(AEmpresa: TcxDBLookupComboBox;
  ALista: TDataSource);
begin
  AEmpresa.Properties.DropDownListStyle := lsEditList;
  AEmpresa.Properties.DropDownRows := 15;
  AEmpresa.Properties.DropDownWidth := MulDiv(460, AEmpresa.CurrentPPI, 96);
  AEmpresa.Properties.IncrementalFiltering := True;
  AEmpresa.Properties.IncrementalFilteringOptions :=
    [ifoHighlightSearchText, ifoUseContainsOperator];
  AEmpresa.Properties.KeyFieldNames := 'CODIGO_EMP_EMP';
  AEmpresa.Properties.ListFieldNames := 'TEXTO_EMPRESA';
  AEmpresa.Properties.ListOptions.CaseInsensitive := True;
  AEmpresa.Properties.ListOptions.ShowHeader := False;
  AEmpresa.Properties.PostPopupValueOnTab := True;
  AEmpresa.Properties.ListSource := ALista;
  ConfigurarComboBusquedaPorCodigo(AEmpresa, SErrorEmpresaTecleadaNoExiste);
end;

procedure VincularEmpresaCompra(AEmpresa: TcxDBLookupComboBox;
  ATitulo: TcxLabel; ALista: TDataSource);
var
  Ajuste: TAjusteEmpresaCompra;
begin
  VincularEmpresaDocumento(AEmpresa, ALista);
  Ajuste := TAjusteEmpresaCompra.Create(AEmpresa.Parent);
  Ajuste.FEmpresa := AEmpresa;
  Ajuste.FTitulo := ATitulo;
  TcxTabSheet(AEmpresa.Parent).OnResize := Ajuste.AjustarFila;
  Ajuste.AjustarFila(AEmpresa.Parent);
end;

procedure TAjusteEmpresaCompra.AjustarFila(Sender: TObject);
var
  Fila: TWinControl;
  Control: TControl;
  Ancho, Desplazamiento, I: Integer;
begin
  Fila := TWinControl(Sender);
  if not (csDestroying in Fila.ComponentState) then
  begin
    // Las cuatro cabeceras reservan 150 de los 930 píxeles de la fila
    // para la empresa. Aprovechar el espacio libre sin tapar otros campos.
    Ancho := MulDiv(150, Fila.CurrentPPI, 96) + EnsureRange(
      Fila.ClientWidth - MulDiv(940, Fila.CurrentPPI, 96),
      0, MulDiv(180, Fila.CurrentPPI, 96));
    Desplazamiento := Ancho - FEmpresa.Width;
    if Desplazamiento <> 0 then
    begin
      FEmpresa.Width := Ancho;
      for I := 0 to Fila.ControlCount - 1 do
      begin
        Control := Fila.Controls[I];
        if (Control.Align = alNone) and (Control.Top >= FTitulo.Top) and
           (Control.Left > FEmpresa.Left) then
          Control.Left := Control.Left + Desplazamiento;
      end;
    end;
  end;
end;

function TextoProveedorDocumento(
  ACabecera, AProveedores: TDataSet;
  const ACampoCodigoProveedor: string): string;
var
  sCodigo: string;
  sNombre: string;
  sRazon: string;
begin
  Result := '';
  sCodigo := '';
  if Assigned(ACabecera) and ACabecera.Active and
     (not ACabecera.IsEmpty) then
    sCodigo := Trim(ACabecera.FieldByName(
      ACampoCodigoProveedor).AsString);
  // FZ-ISSUE-937: "0" es el valor inicial de un documento nuevo, sin
  // proveedor elegido todavia; solo se rotula si existe ese proveedor.
  if sCodigo <> '' then
  begin
    if sCodigo <> '0' then
      Result := sCodigo + STextoProveedorNoEncontradoFacturas;
    if Assigned(AProveedores) and AProveedores.Active and
       AProveedores.Locate(
         'CODIGO_PRV_PRV', sCodigo, []) then
    begin
      sRazon := AProveedores.FieldByName(
        'RAZON_SOCIAL_PRV').AsString;
      sNombre := AProveedores.FieldByName(
        'NOMBRE_PRV').AsString;
      if Trim(sNombre) = '' then
        Result := sCodigo + ' - ' + sRazon
      else if not SameText(Trim(sNombre), Trim(sRazon)) then
        Result := sCodigo + ' - ' + sNombre +
          '  (' + sRazon + ')'
      else
        Result := sCodigo + ' - ' + sNombre;
    end;
  end;
end;

function TextoTotalPrendasDocumento(
  ACabecera: TDataSet;
  AObtenerTotal: TObtenerTotalDocumento; const AFormato: string): string;
begin
  Result := '0';
  if Assigned(ACabecera) and ACabecera.Active and
     (not ACabecera.IsEmpty) and Assigned(AObtenerTotal) then
    Result := FormatFloat(AFormato, AObtenerTotal);
end;

procedure MostrarRecargoDocumento(ADatos: TDataSet;
  const ASufijo: string; const AControles: array of TControl);
const
  TIPOS = 'NRSE';
var
  iTipo: Integer;
  oCampo: TField;
  bVisible, bAlguno: Boolean;
begin
  bAlguno := False;
  for iTipo := 1 to Length(TIPOS) do
  begin
    bVisible := False;
    if Assigned(ADatos) and ADatos.Active and not ADatos.IsEmpty then
    begin
      oCampo := ADatos.FindField('TOTAL_RE' + TIPOS[iTipo] + '_' +
        ASufijo);
      bVisible := Assigned(oCampo) and not oCampo.IsNull and
        (oCampo.AsFloat <> 0);
    end;
    AControles[iTipo * 2].Visible := bVisible;
    AControles[iTipo * 2 + 1].Visible := bVisible;
    bAlguno := bAlguno or bVisible;
  end;
  AControles[0].Visible := bAlguno;
  AControles[1].Visible := bAlguno;
end;

end.
