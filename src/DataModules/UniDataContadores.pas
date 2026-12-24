{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataContadores                                             }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de contadores.                                                }
{    Mantenimiento de la tabla fza_contadores para numeración automática de    }
{    documentos.                                                               }
{******************************************************************************}
unit UniDataContadores;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, UniDataGen, Data.DB, MemDS, DBAccess, Uni,
  inLibUser,  UniDataConn;

type
  TdmContadores = class(TdmBase)
    procedure DataModuleCreate(Sender: TObject);
    procedure unqryTablaGAfterInsert(DataSet: TDataSet);
    procedure unqryTablaGBeforePost(DataSet: TDataSet);
  private
    FTiposDocumento: TUniQuery;
    FOrigenTiposDocumento: TDataSource;
    function DatosQueFaltan(ADataSet: TDataSet;
      out APrimerCampo: string): string;
    procedure TipoDocumentoCambiado(Sender: TField);
  public
    procedure AbrirTiposDocumento;
    property OrigenTiposDocumento: TDataSource read FOrigenTiposDocumento;
  end;

implementation

uses
  System.Variants, inLibErroresBBDD, inLibMsgConfiguracion;

const
  DIGITOS_CONTADOR_NUEVO = 6;

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

procedure ForceReferenceToClass(C: TClass); begin end;

procedure TdmContadores.DataModuleCreate(Sender: TObject);
begin
  inherited;
  ConfigurarCabeceraDocumento('fza_contadores',
    'TIPO_DOC_CON;EMPRESA_CON;SERIE_CON', True);
  FTiposDocumento := TUniQuery.Create(Self);
  FTiposDocumento.Connection := ConexionPrincipal;
  FTiposDocumento.ReadOnly := True;
  FTiposDocumento.SQL.Text :=
    'SELECT CODIGO_TIPO_DOCUMENTO_TD, DESCRIPCION_TIPO_DOCUMENTO_TD ' +
    '  FROM fza_tipos_documentos ' +
    ' ORDER BY CODIGO_TIPO_DOCUMENTO_TD';
  FOrigenTiposDocumento := TDataSource.Create(Self);
  FOrigenTiposDocumento.DataSet := FTiposDocumento;
end;

procedure TdmContadores.AbrirTiposDocumento;
begin
  if not FTiposDocumento.Active then
    FTiposDocumento.Open;
end;

// FZ-ISSUE-2146: nacía con 0 dígitos y las casillas sin definir.
procedure TdmContadores.unqryTablaGAfterInsert(DataSet: TDataSet);
begin
  inherited;
  DataSet.FieldByName('CON').AsInteger := 0;
  DataSet.FieldByName('NUM_DIGITOS_CON').AsInteger := DIGITOS_CONTADOR_NUEVO;
  DataSet.FieldByName('ESACTIVO_CON').AsString := 'S';
  DataSet.FieldByName('DEFAULT_CON').AsString := 'N';
  DataSet.FieldByName('TIPO_DOC_CON').OnChange := TipoDocumentoCambiado;
end;

// El nombre del documento viene del JOIN de vi_contadores y no se graba: se
// pone al elegir el tipo para ver a cuál corresponde antes de grabar.
procedure TdmContadores.TipoDocumentoCambiado(Sender: TField);
var
  bSoloLectura: Boolean;
  oNombre: TField;
begin
  oNombre := Sender.DataSet.FindField('DESCRIPCION_TIPO_DOCUMENTO_TD');
  if Assigned(oNombre) and (Sender.DataSet.State in dsEditModes) then
  begin
    AbrirTiposDocumento;
    bSoloLectura := oNombre.ReadOnly;
    oNombre.ReadOnly := False;
    try
      oNombre.AsString := VarToStr(FTiposDocumento.Lookup(
        'CODIGO_TIPO_DOCUMENTO_TD', Trim(Sender.AsString),
        'DESCRIPCION_TIPO_DOCUMENTO_TD'));
    finally
      oNombre.ReadOnly := bSoloLectura;
    end;
  end;
end;

function TdmContadores.DatosQueFaltan(ADataSet: TDataSet;
  out APrimerCampo: string): string;
var
  sFaltan: string;

  procedure Comprobar(const ACampo, AEtiqueta: string);
  begin
    if Trim(ADataSet.FieldByName(ACampo).AsString) = '' then
    begin
      if sFaltan = '' then
        APrimerCampo := ACampo
      else
        sFaltan := sFaltan + ', ';
      sFaltan := sFaltan + AEtiqueta;
    end;
  end;

begin
  APrimerCampo := '';
  sFaltan := '';
  Comprobar('TIPO_DOC_CON', SEtiquetaTipoDocumentoContador);
  Comprobar('EMPRESA_CON', SEtiquetaEmpresaContador);
  Comprobar('SERIE_CON', SEtiquetaSerieContador);
  Result := sFaltan;
end;

// FZ-ISSUE-2144: un número negativo dejaba la serie con una numeración
// imposible. El 0 se admite: al pedir número se empieza por el 1.
procedure TdmContadores.unqryTablaGBeforePost(DataSet: TDataSet);
var
  oContador: TField;
  oDigitos: TField;
  sFaltan: string;
  sPrimerCampo: string;
begin
  inherited;
  // FZ-ISSUE-2146: se pedían de uno en uno.
  sFaltan := DatosQueFaltan(DataSet, sPrimerCampo);
  if sFaltan <> '' then
    raise ECampoObligatorioBBDD.Create(sPrimerCampo,
      Format(SErrorContadorFaltanDatos, [sFaltan]));
  oContador := DataSet.FieldByName('CON');
  oDigitos := DataSet.FieldByName('NUM_DIGITOS_CON');
  if oContador.AsLargeInt < 0 then
  begin
    oContador.FocusControl;
    raise EValidacionBBDD.Create(SErrorContadorNegativo);
  end;
  if oDigitos.AsInteger < 1 then
  begin
    oDigitos.FocusControl;
    raise EValidacionBBDD.Create(SErrorContadorSinDigitos);
  end;
end;

initialization
  RegistrarDataModule(TdmContadores);
  ForceReferenceToClass(TdmContadores);
end.
