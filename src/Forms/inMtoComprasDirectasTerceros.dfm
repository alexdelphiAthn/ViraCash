inherited frmMtoComprasDirectasTerceros: TfrmMtoComprasDirectasTerceros
  Caption = 'Autofacturas a terceros'
  inherited pButtonPage: TPanel
    inherited pcPantalla: TcxPageControl
      inherited tsFicha: TcxTabSheet
        inherited pnlTopFicha: TPanel
          inherited pcCab: TcxPageControl
            inherited tsCabecera: TcxTabSheet
              inherited txtNUMERO_FACC: TcxDBTextEdit
                Width = 80
              end
              inherited lblSerieFactura: TcxLabel
                Left = 96
              end
              inherited cbbSERIE_FACC: TcxDBComboBox
                Left = 96
                Width = 156
              end
              inherited lblFechaFactura: TcxLabel
                Left = 260
              end
              inherited dteFECHA_FACC: TcxDBDateEdit
                Left = 260
              end
              inherited lblEstadoFactura: TcxLabel
                Left = 378
              end
              inherited txtESTADO_FACC: TcxDBTextEdit
                Left = 378
                Width = 92
              end
              inherited btnCerrarBorrador: TcxButton
                Left = 478
                Width = 126
              end
              inherited lblFacturaRectificada: TcxLabel
                Left = 612
              end
              inherited txtSerieFacturaRectificada: TcxDBTextEdit
                Left = 612
              end
              inherited txtNumeroFacturaRectificada: TcxDBTextEdit
                Left = 714
                Width = 76
              end
              inherited btnIrFacturaRectificada: TcxButton
                Left = 798
                Width = 122
              end
              inherited cbbCODIGO_PRV_FACC: TcxDBLookupComboBox
                Width = 272
              end
              inherited lblRefProveedor: TcxLabel
                Left = 450
              end
              inherited txtREF_PROVEEDOR_FACC: TcxDBTextEdit
                Left = 450
              end
              inherited lblCodigoAlmacen: TcxLabel
                Left = 592
              end
              inherited cbbCODIGO_ALM_FACC: TcxDBLookupComboBox
                Left = 592
              end
              inherited lblFormaPago: TcxLabel
                Left = 752
              end
              inherited cbbFORMA_PAGO_FACC: TcxDBLookupComboBox
                Left = 752
                Width = 168
              end
            end
          end
        end
      end
    end
  end
end
