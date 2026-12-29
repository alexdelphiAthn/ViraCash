unit inLibInformeBalanceTallasPersistenciaIntf;

interface

uses
  Data.DB;

type
  TCriteriosInformeBalanceTallas = record
    Modo: string;
    FechaDesde: TDateTime;
    FechaHasta: TDateTime;
    Almacenes: string;
    Familias: string;
    Proveedores: string;
    Temporadas: string;
    Articulos: string;
    Tarifa: string;
    Desglosado: string;
    Bandas: string;
    Nivel1: string;
    Nivel2: string;
    Nivel3: string;
    NivelFamilia: Integer;
    VerCostes: Boolean;
  end;

  IResultadoInformeBalanceTallas = interface
    ['{4A31C55C-405D-426B-997B-795D7862A58A}']
    function DataSet: TDataSet;
    function UnidadArticulo(const ACodigoArticulo: string): string;
    function RotuloFila(const ACodigoArticulo: string): string;
  end;

  IRepositorioInformeBalanceTallas = interface
    ['{BE52F173-A6B7-4165-BE42-708A2A9CC46A}']
    function Preparar(
      const ACriterios: TCriteriosInformeBalanceTallas
    ): IResultadoInformeBalanceTallas;
  end;

implementation

end.
