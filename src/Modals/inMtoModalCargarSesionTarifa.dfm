inherited frmModalCargarSesionTarifa: TfrmModalCargarSesionTarifa
  Caption = 'Cargar articulos en sesion de tarifas'
  TextHeight = 19
  inherited pnlCabeceraExtra: TPanel
    Height = 50
    object lblCodigos: TcxLabel
      Left = 12
      Top = 12
      Caption = 'C'#243'digos de art'#237'culo separados por comas'
      Transparent = True
    end
    object edCodigos: TcxTextEdit
      Left = 365
      Top = 10
      Properties.OnChange = CodigosCambiados
      TabOrder = 0
      Width = 480
    end
  end
  inherited pnlCabeceraComun: TPanel
    inherited chkSoloActivos: TcxCheckBox
      AutoSize = False
      Width = 180
    end
    inherited chkExcluirYaCargados: TcxCheckBox
      AutoSize = False
      Width = 340
    end
    inherited chkSoloConStock: TcxCheckBox
      Left = 550
      AutoSize = False
      Width = 210
    end
    inherited lblStockAviso: TcxLabel
      Left = 770
    end
  end
end
