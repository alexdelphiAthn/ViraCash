inherited frmModalAjusteDepositos: TfrmModalAjusteDepositos
  BorderStyle = bsDialog
  Caption = 'Cambiar almacén de depósitos abiertos'
  ClientHeight = 496
  ClientWidth = 1180
  Position = poOwnerFormCenter
  object lblDesde: TcxLabel
    Left = 16
    Top = 16
    Caption = 'Movimiento desde'
    TabOrder = 0
  end
  object dteDesde: TcxDateEdit
    Left = 16
    Top = 38
    Properties.OnEditValueChanged = FiltroCambiado
    TabOrder = 1
    Width = 162
  end
  object lblHasta: TcxLabel
    Left = 192
    Top = 16
    Caption = 'Hasta'
    TabOrder = 2
  end
  object dteHasta: TcxDateEdit
    Left = 192
    Top = 38
    Properties.OnEditValueChanged = FiltroCambiado
    TabOrder = 3
    Width = 112
  end
  object lblOrigen: TcxLabel
    Left = 318
    Top = 16
    Caption = 'Almacén de origen'
    TabOrder = 4
  end
  object cboOrigen: TcxComboBox
    Left = 318
    Top = 38
    Properties.DropDownListStyle = lsFixedList
    Properties.OnEditValueChanged = FiltroCambiado
    TabOrder = 5
    Width = 244
  end
  object lblTipo: TcxLabel
    Left = 576
    Top = 16
    Caption = 'Tipo de movimiento'
    TabOrder = 6
  end
  object cboTipo: TcxComboBox
    Left = 576
    Top = 38
    Properties.DropDownListStyle = lsFixedList
    Properties.OnEditValueChanged = FiltroCambiado
    TabOrder = 7
    Width = 300
  end
  object btnBuscar: TcxButton
    Left = 1070
    Top = 36
    Width = 94
    Height = 27
    Caption = 'Buscar'
    Enabled = False
    TabOrder = 8
    OnClick = BuscarClick
  end
  object gridDepositos: TcxGrid
    Left = 16
    Top = 76
    Width = 1148
    Height = 302
    TabOrder = 9
    object tvDepositos: TcxGridTableView
      OptionsBehavior.BestFitMaxRecordCount = 200
      OptionsBehavior.ImmediateEditor = True
      OptionsData.Inserting = False
      OptionsData.Deleting = False
      OptionsView.GroupByBox = False
      OptionsView.ColumnAutoWidth = False
      object colMarca: TcxGridColumn
        Caption = ''
        PropertiesClassName = 'TcxCheckBoxProperties'
        Properties.ImmediatePost = True
        Properties.NullStyle = nssUnchecked
        DataBinding.ValueType = 'Boolean'
        Width = 34
      end
      object colFecha: TcxGridColumn
        Caption = 'Fecha'
        PropertiesClassName = 'TcxDateEditProperties'
        Properties.ShowTime = False
        DataBinding.ValueType = 'DateTime'
        Options.Editing = False
        Width = 80
      end
      object colCliente: TcxGridColumn
        Caption = 'Cliente'
        Options.Editing = False
        Width = 62
      end
      object colNombre: TcxGridColumn
        Caption = 'Nombre'
        Options.Editing = False
        Width = 150
      end
      object colArticulo: TcxGridColumn
        Caption = 'Artículo'
        Options.Editing = False
        Width = 90
      end
      object colDescripcion: TcxGridColumn
        Caption = 'Descripción'
        Options.Editing = False
        Width = 250
      end
      object colSku: TcxGridColumn
        Caption = 'SKU'
        Options.Editing = False
        Width = 150
      end
      object colPendiente: TcxGridColumn
        Caption = 'Pendiente'
        PropertiesClassName = 'TcxTextEditProperties'
        Properties.Alignment.Horz = taRightJustify
        HeaderAlignmentHorz = taRightJustify
        Options.Editing = False
        Width = 72
      end
      object colTienda: TcxGridColumn
        Caption = 'Tienda'
        Options.Editing = False
        Width = 56
      end
      object colEntrada: TcxGridColumn
        Caption = 'Entrada'
        Options.Editing = False
        Width = 110
      end
      object colDeposito: TcxGridColumn
        Caption = 'Depósito'
        Options.Editing = False
        Width = 70
      end
    end
    object nivelDepositos: TcxGridLevel
      GridView = tvDepositos
    end
  end
  object lblResultado: TcxLabel
    Left = 16
    Top = 390
    TabOrder = 10
  end
  object btnMarcar: TcxButton
    Left = 1033
    Top = 386
    Width = 131
    Height = 27
    Caption = 'Marcar todos'
    Enabled = False
    TabOrder = 11
    OnClick = MarcarClick
  end
  object lblDestino: TcxLabel
    Left = 16
    Top = 423
    Caption = 'Almacén de destino'
    TabOrder = 12
  end
  object cboDestino: TcxComboBox
    Left = 16
    Top = 445
    Properties.DropDownListStyle = lsFixedList
    TabOrder = 13
    Width = 330
  end
  object btnTrasladar: TcxButton
    Left = 880
    Top = 442
    Width = 180
    Height = 30
    Caption = 'Trasladar los marcados'
    Enabled = False
    TabOrder = 14
    OnClick = TrasladarClick
  end
  object btnCerrar: TcxButton
    Left = 1070
    Top = 442
    Width = 94
    Height = 30
    Cancel = True
    Caption = 'Cerrar'
    ModalResult = 2
    TabOrder = 15
  end
end
