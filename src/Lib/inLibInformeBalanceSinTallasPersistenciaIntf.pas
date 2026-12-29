unit inLibInformeBalanceSinTallasPersistenciaIntf;

interface

uses
  Data.DB;

type
  TCriteriosInformeBalanceSinTallas = record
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

  IResultadoInformeBalanceSinTallas = interface
    ['{C9076460-9657-4DC0-A3DD-6AA73F02F90B}']
    function DataSet: TDataSet;
    function UnidadArticulo(const ACodigoArticulo: string): string;
    function RotuloFila(const ACodigoArticulo: string): string;
  end;

  IRepositorioInformeBalanceSinTallas = interface
    ['{943FEE2F-4B77-4704-BEBD-E55479DC3D29}']
    function Preparar(
      const ACriterios: TCriteriosInformeBalanceSinTallas
    ): IResultadoInformeBalanceSinTallas;
  end;

implementation

end.
