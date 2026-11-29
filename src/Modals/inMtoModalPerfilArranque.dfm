inherited frmModalPerfilArranque: TfrmModalPerfilArranque
  BorderIcons = [biSystemMenu]
  BorderStyle = bsDialog
  Caption = 'Elegir perfil de conexi'#243'n'
  ClientHeight = 460
  ClientWidth = 560
  Position = poScreenCenter
  OnKeyDown = FormKeyDown
  TextHeight = 18
  object lblIndicacion: TcxLabel [0]
    Left = 16
    Top = 12
    AutoSize = False
    Caption =
      'Hay varios perfiles de conexi'#243'n. Elija con cu'#225'l abrir ViraCash:'
    Properties.WordWrap = True
    TabOrder = 5
    Transparent = True
    Height = 42
    Width = 528
  end
  object lstPerfiles: TcxListBox [1]
    Left = 16
    Top = 58
    Width = 528
    Height = 312
    ItemHeight = 22
    TabOrder = 0
    OnDblClick = lstPerfilesDblClick
  end
  object chkRecordar: TcxCheckBox [2]
    Left = 16
    Top = 378
    Caption = 'Recordar como predeterminado'
    TabOrder = 1
    Transparent = True
  end
  object btnQuitarPredeterminado: TcxButton [3]
    Left = 16
    Top = 376
    Width = 220
    Height = 30
    Caption = '&Quitar predeterminado'
    TabOrder = 2
    Visible = False
    OnClick = btnQuitarPredeterminadoClick
  end
  object btnCancelar: TcxButton [4]
    Left = 16
    Top = 412
    Width = 200
    Height = 36
    Cancel = True
    Caption = '&Cancelar (Esc)'
    TabOrder = 4
    OnClick = btnCancelarClick
  end
  object btnAceptar: TcxButton [5]
    Left = 324
    Top = 412
    Width = 220
    Height = 36
    Caption = '&Abrir (F12)'
    Default = True
    TabOrder = 3
    OnClick = btnAceptarClick
  end
end
