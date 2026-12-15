{******************************************************************************}
{                                                                              }
{  Módulo:       UniDataPaises                                                 }
{    Tipo:       Data Module                                                   }
{ Versión:       1.0.0                                                         }
{   Fecha:       11/05/2026                                                    }
{   Autor:       Alejandro Laorden Hidalgo                                     }
{                                                                              }
{  Copyright (c) Alejandro Laorden Hidalgo. Todos los derechos reservados.     }
{                                                                              }
{  Descripción:                                                                }
{    Data module de países.                                                    }
{    Mantenimiento de fza_paises para los datos fiscales y geográficos.        }
{******************************************************************************}
unit UniDataPaises;

interface

uses
  inLibRegistroPantallas,
  System.SysUtils, System.Classes, UniDataGen, Data.DB, MemDS, DBAccess, Uni,
  inLibUser, UniDataConn;

const
  CAMPO_CODIGO_PAIS_ORIGEN = 'COD_ALPHA2_PAI';
  CAMPO_BUSQUEDA_PAIS_ORIGEN = 'PAIS_BUSQUEDA';
  SQL_PAISES_ORIGEN =
    'SELECT UPPER(TRIM(COD_ALPHA2_PAI)) AS COD_ALPHA2_PAI, NOMBRE ' +
    'FROM vi_paises WHERE CHAR_LENGTH(TRIM(COD_ALPHA2_PAI)) = 2';
  SQL_BUSQUEDA_PAISES_ORIGEN =
    SQL_PAISES_ORIGEN + ' ORDER BY NOMBRE, COD_ALPHA2_PAI';

type
  TdmPaises = class(TdmBase)
  private
    { Private declarations }
  public
    { Public declarations }
  end;

function ConsultarPaisesOrigen(AConexion: TUniConnection;
  AOwner: TComponent): TDataSet;

implementation

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

function ConsultarPaisesOrigen(AConexion: TUniConnection;
  AOwner: TComponent): TDataSet;
begin
  Result := CrearConsultaBusquedaMtoGenUniDAC(AOwner, AConexion,
    'SELECT COD_ALPHA2_PAI, NOMBRE, ' +
    'CONCAT(COD_ALPHA2_PAI, '' - '', COALESCE(NOMBRE, '''')) AS ' +
    CAMPO_BUSQUEDA_PAIS_ORIGEN + ' FROM (' + SQL_PAISES_ORIGEN + ') P ' +
    'ORDER BY NOMBRE, COD_ALPHA2_PAI');
  Result.Open;
end;

procedure ForceReferenceToClass(C: TClass); begin end;

initialization
  RegistrarDataModule(TdmPaises);
  ForceReferenceToClass(TdmPaises);
end.
