inherited frmModalBloqueoSesion: TfrmModalBloqueoSesion
  BorderIcons = []
  BorderStyle = bsDialog
  Caption = 'Sesión bloqueada'
  ClientWidth = 390
  ClientHeight = 208
  Position = poScreenCenter
  ActiveControl = edtClave
  OnShow = FormShow
  OnCloseQuery = FormCloseQuery
  object lblUsuario: TcxLabel
    Left = 24
    Top = 16
  end
  object lblClave: TcxLabel
    Left = 24
    Top = 57
    Caption = 'Contraseña'
  end
  object edtClave: TcxTextEdit
    Left = 132
    Top = 54
    Width = 234
    Properties.EchoMode = eemPassword
    Properties.PasswordChar = #9679
    TabOrder = 0
  end
  object lblEstado: TcxLabel
    Left = 24
    Top = 90
    Width = 342
    Height = 62
    AutoSize = False
    Properties.WordWrap = True
  end
  object btnDesbloquear: TcxButton
    Left = 216
    Top = 158
    Width = 150
    Height = 32
    Caption = 'Desbloquear'
    Default = True
    OnClick = btnDesbloquearClick
  end
end
