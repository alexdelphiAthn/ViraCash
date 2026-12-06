inherited frmModalTunelSsh: TfrmModalTunelSsh
  BorderIcons = [biSystemMenu]
  BorderStyle = bsDialog
  Caption = 'Túnel SSH para MySQL'
  ClientHeight = 350
  ClientWidth = 460
  Position = poOwnerFormCenter
  object chkActivar: TcxCheckBox [0]
    Left = 18
    Top = 14
    Caption = 'Usar túnel SSH'
    TabOrder = 0
    Transparent = True
  end
  object lblServidor: TcxLabel [1]
    Left = 20
    Top = 50
    Caption = 'Servidor SSH'
    Transparent = True
  end
  object lblPuerto: TcxLabel [2]
    Left = 354
    Top = 50
    Caption = 'Puerto SSH'
    Transparent = True
  end
  object edtServidor: TcxTextEdit [3]
    Left = 20
    Top = 74
    TabOrder = 3
    Width = 318
  end
  object edtPuerto: TcxTextEdit [4]
    Left = 354
    Top = 74
    TabOrder = 4
    Width = 86
  end
  object lblUsuario: TcxLabel [5]
    Left = 20
    Top = 113
    Caption = 'Usuario SSH'
    Transparent = True
  end
  object edtUsuario: TcxTextEdit [6]
    Left = 20
    Top = 137
    TabOrder = 6
    Width = 420
  end
  object lblClave: TcxLabel [7]
    Left = 20
    Top = 176
    Caption = 'Contraseña SSH'
    Transparent = True
  end
  object edtClave: TcxTextEdit [8]
    Left = 20
    Top = 200
    Properties.EchoMode = eemPassword
    Properties.PasswordChar = '*'
    TabOrder = 8
    Width = 420
  end
  object lblHuella: TcxLabel [9]
    Left = 20
    Top = 239
    Caption = 'Huella confirmada del servidor (ED25519 SHA256)'
    Transparent = True
  end
  object edtHuella: TcxTextEdit [10]
    Left = 20
    Top = 263
    TabOrder = 10
    Width = 420
  end
  object btnAceptar: TcxButton [11]
    Left = 238
    Top = 306
    Width = 96
    Height = 30
    Caption = 'Aceptar'
    Default = True
    ModalResult = 1
    TabOrder = 11
  end
  object btnCancelar: TcxButton [12]
    Left = 344
    Top = 306
    Width = 96
    Height = 30
    Cancel = True
    Caption = 'Cancelar'
    ModalResult = 2
    TabOrder = 12
  end
end
