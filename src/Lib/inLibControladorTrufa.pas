unit inLibControladorTrufa;

interface

uses
  inLibTrufaClasificacion;

type
  TPermisosTrufa = record
    Modificar, Imprimir, Exportar, Costes: Boolean;
  end;

  TControladorTrufa = record
    Permisos: TPermisosTrufa;
    procedure ExigirEdicion;
    procedure Validar(const AModelo: TClasificacionTrufa;
      AConfirmar: Boolean);
    procedure ValidarCaja(const ALote, ALectura: string);
  end;

implementation

uses
  System.SysUtils;

procedure TControladorTrufa.ExigirEdicion;
begin
  if not Permisos.Modificar then
    raise EValidacionRecogida.Create(SErrorTrufaSinPermisoEdicion);
end;

procedure TControladorTrufa.Validar(const AModelo: TClasificacionTrufa;
  AConfirmar: Boolean);
var
  MotivoBloqueo: string;
begin
  ExigirEdicion;
  if AConfirmar then
  begin
    MotivoBloqueo := AModelo.MotivoBloqueoConfirmacion;
    if MotivoBloqueo <> '' then
      raise EValidacionRecogida.Create(MotivoBloqueo);
  end
  else if AModelo.Diferencia = AModelo.Entrada then
    raise EValidacionRecogida.Create(
      SErrorTrufaBorradorSinPeso);
end;

procedure TControladorTrufa.ValidarCaja(const ALote, ALectura: string);
begin
  ExigirEdicion;
  if (ALote = '') or (ALote <> ALectura) then
    raise EValidacionRecogida.Create(SErrorTrufaCajaAjenaRecogida);
end;

end.
