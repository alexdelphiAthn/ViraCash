inherited frmReenvasarRecogida: TfrmReenvasarRecogida
  BorderStyle = bsDialog
  Caption = 'Reenvasar'
  ClientHeight = 270
  ClientWidth = 552
  Position = poOwnerFormCenter
  PixelsPerInch = 96
  TextHeight = 18
  object pnlCategoria: TPanel [0]
    Left = 0
    Top = 0
    Width = 552
    Height = 88
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 0
    object lblCategoria: TcxLabel
      Left = 20
      Top = 12
      Caption = 'Categor'#237'a'
      TabOrder = 1
      Transparent = True
    end
    object Categoria: TcxComboBox
      Left = 20
      Top = 34
      Properties.DropDownListStyle = lsFixedList
      TabOrder = 0
      Width = 512
    end
    object lblPlan: TcxLabel
      Left = 20
      Top = 63
      TabOrder = 2
      Transparent = True
    end
    object chkRepartirTodo: TcxCheckBox
      Left = 355
      Top = 9
      Caption = 'Repartir todo el saldo'
      Checked = True
      TabOrder = 3
    end
  end
  object sbOrigenes: TScrollBox [1]
    Left = 0
    Top = 88
    Width = 552
    Height = 0
    Align = alClient
    BorderStyle = bsNone
    HorzScrollBar.Visible = False
    TabOrder = 1
    Visible = False
  end
  object pnlDatos: TPanel [2]
    Left = 0
    Top = 88
    Width = 552
    Height = 126
    Align = alBottom
    BevelOuter = bvNone
    TabOrder = 2
    object lblNeto: TcxLabel
      Left = 20
      Top = 8
      Caption = 'Neto por envase (kg)'
      TabOrder = 4
      Transparent = True
    end
    object NetoAgrupado: TcxTextEdit
      Left = 20
      Top = 30
      Properties.AutoSelect = True
      TabOrder = 0
      Width = 152
    end
    object lblTara: TcxLabel
      Left = 192
      Top = 8
      Caption = 'Tara por envase (kg)'
      TabOrder = 5
      Transparent = True
    end
    object Tara: TcxTextEdit
      Left = 192
      Top = 30
      TabOrder = 1
      Text = '0'
      Width = 152
    end
    object lblUnidades: TcxLabel
      Left = 364
      Top = 8
      Caption = 'Unidades'
      TabOrder = 6
      Transparent = True
    end
    object Unidades: TcxTextEdit
      Left = 364
      Top = 30
      Properties.AutoSelect = True
      TabOrder = 2
      Text = '1'
      Width = 168
    end
    object lblUbicacion: TcxLabel
      Left = 20
      Top = 64
      Caption = 'Ubicaci'#243'n'
      TabOrder = 7
      Transparent = True
    end
    object Lugar: TcxTextEdit
      Left = 20
      Top = 86
      TabOrder = 3
      Width = 512
    end
  end
  object pnlBotones: TPanel [3]
    Left = 0
    Top = 214
    Width = 552
    Height = 56
    Align = alBottom
    BevelOuter = bvNone
    TabOrder = 3
    object chkEtiquetas: TcxCheckBox
      Left = 20
      Top = 13
      Caption = 'Abrir etiquetas al crear'
      TabOrder = 0
    end
    object btnCerrar: TcxButton
      Left = 271
      Top = 7
      Width = 104
      Height = 34
      Cancel = True
      Caption = 'Cerrar'
      ModalResult = 2
      TabOrder = 1
    end
    object btnCrearEnvases: TcxButton
      Left = 387
      Top = 7
      Width = 145
      Height = 34
      Caption = 'Crear envases'
      Default = True
      TabOrder = 2
      OnClick = GuardarEnvases
    end
  end
end
