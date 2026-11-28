{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataMtoConsultoria                                         }
{    Tipo:       Data module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       28/11/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Datos de una página de consultoría presentada como mantenimiento          }
{    completo. Configura unqryTablaG con la definición publicada y aplica      }
{    sus comprobaciones antes de guardar. No tiene DFM propio: hereda los      }
{    componentes de TdmBase.                                                   }
{******************************************************************************}
unit UniDataMtoConsultoria;

interface

uses
  System.Classes, System.SysUtils, System.Variants, Data.DB, Uni,
  UniDataGen, UniDataPaginasExtension, inLibPermisosIntf;

type
  TValidarRegistroPagina = procedure(ADatos: TDataSet) of object;

  TdmMtoConsultoria = class(TdmBase)
  private
    FPagina: TPaginaExtension;
    FRepo: TRepositorioPaginas;
    FClaves: TStringList;
    FProtegidos: TStringList;
    FOnValidarRegistro: TValidarRegistroPagina;
    procedure AntesGuardarRegistro(DataSet: TDataSet);
    procedure ComprobarReferencia(DataSet: TDataSet);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    // Deja unqryTablaG preparada, sin abrir, para la página indicada.
    procedure Configurar(const APagina: TPaginaExtension;
      const APermisos: IPermisosAplicacion);
    procedure AbrirDetalles; override;
    // Campo de la clave primaria; vacío si no hay o es compuesta.
    function ClavePrincipal: string;
    function SoloLectura: Boolean;
    function Puede(const AAccion: string): Boolean;
    function PuedeDisenar: Boolean;
    // Lista de valores del selector de la página; nil si no tiene.
    function CrearOpciones(APropietario: TComponent): TDataSet;
    property Pagina: TPaginaExtension read FPagina;
    property OnValidarRegistro: TValidarRegistroPagina
      read FOnValidarRegistro write FOnValidarRegistro;
  end;

implementation

uses
  inLibIdiomaConsultoria;

constructor TdmMtoConsultoria.Create(AOwner: TComponent);
begin
  FClaves := TStringList.Create;
  FProtegidos := TStringList.Create;
  inherited Create(AOwner);
end;

destructor TdmMtoConsultoria.Destroy;
begin
  inherited;
  FProtegidos.Free;
  FClaves.Free;
end;

procedure TdmMtoConsultoria.Configurar(const APagina: TPaginaExtension;
  const APermisos: IPermisosAplicacion);
begin
  FPagina := APagina;
  // El repositorio vive lo que el data module: la pantalla no es modal.
  FRepo := TRepositorioPaginas.Create(ConexionPrincipal, APermisos,
    IdentidadSesion.Usuario, Self);
  FRepo.PrepararConsulta(FPagina, False, Null, nil, unqryTablaG, FClaves,
    FProtegidos);
  unqryTablaG.BeforePost := AntesGuardarRegistro;
end;

procedure TdmMtoConsultoria.AbrirDetalles;
begin
  inherited;
  FRepo.ProtegerCampos(unqryTablaG, FProtegidos);
end;

function TdmMtoConsultoria.ClavePrincipal: string;
begin
  Result := '';
  if FClaves.Count = 1 then
    Result := FClaves[0];
end;

function TdmMtoConsultoria.SoloLectura: Boolean;
begin
  Result := unqryTablaG.ReadOnly;
end;

function TdmMtoConsultoria.Puede(const AAccion: string): Boolean;
begin
  Result := Assigned(FRepo) and FRepo.Puede(FPagina.ClavePermiso, AAccion);
end;

function TdmMtoConsultoria.PuedeDisenar: Boolean;
begin
  Result := Assigned(FRepo) and FRepo.PuedeDisenar;
end;

function TdmMtoConsultoria.CrearOpciones(APropietario: TComponent): TDataSet;
begin
  Result := nil;
  if FPagina.Referencia.Campo <> '' then
    Result := FRepo.Opciones(APropietario, FPagina.Referencia, False, Null);
end;

procedure TdmMtoConsultoria.ComprobarReferencia(DataSet: TDataSet);
var
  oCampo: TField;
begin
  if FPagina.Referencia.Campo <> '' then
  begin
    oCampo := DataSet.FieldByName(FPagina.Referencia.Campo);
    if (DataSet.State = dsInsert) or (Trim(oCampo.AsString) = '') or
       not VarSameValue(oCampo.Value, oCampo.OldValue) then
      FRepo.ExigirReferencia(FPagina.Referencia, oCampo.Value);
  end;
end;

procedure TdmMtoConsultoria.AntesGuardarRegistro(DataSet: TDataSet);
begin
  FRepo.ExigirVigente(FPagina);
  if not FRepo.Puede(FPagina.ClavePermiso, 'editar') then
    raise EDatabaseError.Create(
      TextoConsultoria('Falta el permiso de edición de la página.'));
  if Assigned(FOnValidarRegistro) then
    FOnValidarRegistro(DataSet);
  ComprobarReferencia(DataSet);
  unqryTablaGBeforePost(DataSet);
end;

end.
