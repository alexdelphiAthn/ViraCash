unit inLibComboPais;

interface

uses
  cxEdit, cxDBLookupComboBox;

type
  TComboPaisOrigen = class(TcxDBLookupComboBox)
  public
    class function GetPropertiesClass: TcxCustomEditPropertiesClass; override;
  end;

// Presenta códigos alfa-2 antiguos sin cambiarlos en el dataset enlazado.
// El desplegable conserva exclusivamente claves numéricas para seleccionar.
procedure ConfigurarComboPaisNumerico(ACombo: TcxDBLookupComboBox);

implementation

uses
  System.SysUtils,
  System.Variants,
  Data.DB,
  cxDBLookupEdit,
  dxCoreClasses;

type
  TPropiedadesComboPais = class(TcxLookupComboBoxProperties)
  protected
    function GetDisplayLookupText(const AClave: TcxEditValue): string;
      override;
  end;

  TBusquedaComboPaisOrigen = class(TcxCustomDBLookupEditLookupData)
  protected
    function Locate(var AText, ATail: string; ANext: Boolean): Boolean;
      override;
  end;

  TPropiedadesComboPaisOrigen = class(TcxLookupComboBoxProperties)
  protected
    class function GetLookupDataClass: TcxInterfacedPersistentClass; override;
    function GetDisplayLookupText(const AClave: TcxEditValue): string;
      override;
    function IsEditValueConversionDependOnFocused: Boolean; override;
  public
    procedure PrepareDisplayValue(const AEditValue: TcxEditValue;
      var DisplayValue: TcxEditValue; AEditFocused: Boolean); override;
  end;

  TRepositorioComboPais = class(TcxEditRepositoryItem)
  protected
    class function GetEditPropertiesClass: TcxCustomEditPropertiesClass;
      override;
  end;

function TPropiedadesComboPais.GetDisplayLookupText(
  const AClave: TcxEditValue): string;
var
  Datos: TDataSet;
  Codigo: string;
  Nombre: Variant;
begin
  Result := inherited GetDisplayLookupText(AClave);
  Codigo := UpperCase(Trim(VarToStr(AClave)));
  if (Result = '') and (Length(Codigo) = 2) and Assigned(ListSource) then
  begin
    Datos := ListSource.DataSet;
    if Assigned(Datos) and Datos.Active and
      Assigned(Datos.FindField('COD_ALPHA2_PAI')) then
    begin
      Nombre := Datos.Lookup('COD_ALPHA2_PAI', Codigo, 'NOMBRE');
      Result := VarToStr(Nombre);
    end;
  end;
end;

function TBusquedaComboPaisOrigen.Locate(var AText, ATail: string;
  ANext: Boolean): Boolean;
var
  Codigo: string;
  Registro: Integer;
begin
  Codigo := UpperCase(Trim(AText));
  Result := inherited Locate(AText, ATail, ANext);
  // El filtro por nombre puede resaltar otro país antes del código exacto.
  if Result and not ANext and (Length(Codigo) = 2) then
  begin
    Registro := DataController.FindRecordIndexByKey(Codigo);
    if Registro >= 0 then
    begin
      DisableChanging;
      try
        DataController.ChangeFocusedRecordIndex(Registro);
        DoSetCurrentKey(Registro);
        DoSetKeySelection(True);
      finally
        EnableChanging;
      end;
    end;
  end;
end;

class function TPropiedadesComboPaisOrigen.GetLookupDataClass:
  TcxInterfacedPersistentClass;
begin
  Result := TBusquedaComboPaisOrigen;
end;

function TPropiedadesComboPaisOrigen.GetDisplayLookupText(
  const AClave: TcxEditValue): string;
begin
  Result := inherited GetDisplayLookupText(AClave);
  if Result = '' then
    Result := VarToStr(AClave);
end;

function TPropiedadesComboPaisOrigen.IsEditValueConversionDependOnFocused:
  Boolean;
begin
  Result := True;
end;

procedure TPropiedadesComboPaisOrigen.PrepareDisplayValue(
  const AEditValue: TcxEditValue; var DisplayValue: TcxEditValue;
  AEditFocused: Boolean);
begin
  if AEditFocused then
    inherited PrepareDisplayValue(AEditValue, DisplayValue, AEditFocused)
  else
    DisplayValue := VarToStr(AEditValue);
end;

class function TRepositorioComboPais.GetEditPropertiesClass:
  TcxCustomEditPropertiesClass;
begin
  Result := TPropiedadesComboPais;
end;

class function TComboPaisOrigen.GetPropertiesClass:
  TcxCustomEditPropertiesClass;
begin
  Result := TPropiedadesComboPaisOrigen;
end;

procedure ConfigurarComboPaisNumerico(ACombo: TcxDBLookupComboBox);
var
  Repositorio: TRepositorioComboPais;
begin
  if Assigned(ACombo) then
  begin
    if ACombo.RepositoryItem is TRepositorioComboPais then
      Repositorio := TRepositorioComboPais(ACombo.RepositoryItem)
    else
      Repositorio := TRepositorioComboPais.Create(ACombo);
    Repositorio.Properties.Assign(ACombo.Properties);
    ACombo.RepositoryItem := Repositorio;
  end;
end;

end.
