inherited frmPrintAlbCompra: TfrmPrintAlbCompra
  Caption = 'Imprimir Albarán de Compra'
  ClientHeight = 220
  ClientWidth = 460
  StyleElements = [seFont, seClient, seBorder]
  ExplicitWidth = 476
  ExplicitHeight = 259
  TextHeight = 17
  inherited pnl1: TPanel
    Left = 316
    Height = 220
    StyleElements = [seFont, seClient, seBorder]
    ExplicitLeft = 314
    ExplicitHeight = 212
    inherited btnSalir: TcxButton
      Top = 194
      ExplicitTop = 186
    end
    inherited btnExcel: TcxButton
      OnClick = btnExcelClick
    end
  end
  object lblSerie: TcxLabel [1]
    Left = 16
    Top = 16
    Caption = 'Serie'
    TabOrder = 1
    Transparent = True
  end
  object edtSerie: TcxTextEdit [2]
    Left = 16
    Top = 40
    Enabled = False
    TabOrder = 2
    Width = 121
  end
  object lblNumero: TcxLabel [3]
    Left = 152
    Top = 16
    Caption = 'Número'
    TabOrder = 3
    Transparent = True
  end
  object edtNumero: TcxTextEdit [4]
    Left = 152
    Top = 40
    Enabled = False
    TabOrder = 4
    Width = 121
  end
  inherited frxrprt1: TfrxReport
    ReportOptions.LastChange = 46196.500000000000000000
    ScriptText.Strings = (
      'function LoteEspecifico: Boolean;'
      'begin'
      '  Result := (Trim(<LineasAlbaran."LOTE">) <> '''') and'
      '    (UpperCase(Trim(<LineasAlbaran."LOTE">)) <>'
      '     UpperCase(<Albaran."LOTE_REPOSICION_ALBC">));'
      'end;'
      'procedure LineaCompraAntesDeImprimir(Sender: TfrxComponent);'
      'begin'
      '  BandaTrazabilidad.Visible :='
      '    LoteEspecifico or (<LineasAlbaran."FECHA_CADUCIDAD"> > 0);'
      'end;'
      'procedure TotalesCompraAntesDeImprimir(Sender: TfrxComponent);'
      'var Reagp: Boolean;'
      'begin'
      '  Reagp := <Albaran."MODALIDAD_ALBC"> = '#39'REAGP'#39';'
      '  MemoTotalesFiscales.Visible := not Reagp;'
      '  MemoTotalesAgrarios.Visible := Reagp;'
      'end;'
      'begin'
      'end.')
    Left = 8
    Top = 184
    Datasets = <
      item
        DataSet = dmAlbaranesCompra.fxdsCabAlbc
        DataSetName = 'Albaran'
      end
      item
        DataSet = dmAlbaranesCompra.fxdsLinAlbc
        DataSetName = 'LineasAlbaran'
      end
      item
        DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
        DataSetName = 'GuiasTallas'
      end>
    Variables = <>
    Style = <>
    inherited Page1: TfrxReportPage
      Orientation = poLandscape
      PaperWidth = 297.000000000000000000
      PaperHeight = 210.000000000000000000
      LeftMargin = 10.000000000000000000
      RightMargin = 10.000000000000000000
      TopMargin = 10.000000000000000000
      BottomMargin = 10.000000000000000000
      object PageHeader1: TfrxPageHeader
        FillType = ftBrush
        FillGap.Top = 0
        FillGap.Left = 0
        FillGap.Bottom = 0
        FillGap.Right = 0
        Frame.Typ = []
        Height = 155.401670000000000000
        Top = 18.897650000000000000
        Width = 1046.929810000000000000
        object MemoTitulo: TfrxMemoView
          AllowVectorExport = True
          Width = 1046.929500000000000000
          Height = 22.677180000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            'ALBARÁN DE COMPRA')
          ParentFont = False
        end
        object MemoEmpLbl: TfrxMemoView
          AllowVectorExport = True
          Top = 30.236240000000000000
          Width = 340.157700000000000000
          Height = 15.118120000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clGray
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            'ALMACÉN DESTINO')
          ParentFont = False
        end
        object MemoEmpRazon: TfrxMemoView
          AllowVectorExport = True
          Top = 45.354360000000000000
          Width = 340.157700000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsCabAlbc
          DataSetName = 'Albaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."NOMBRE_ALM_ALBC"]')
          ParentFont = False
        end
        object MemoEmpDir: TfrxMemoView
          AllowVectorExport = True
          Top = 64.252010000000000000
          Width = 340.157700000000000000
          Height = 15.118120000000000000
          DataSet = dmAlbaranesCompra.fxdsCabAlbc
          DataSetName = 'Albaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."DIRECCION_ALM_ALBC"]')
          ParentFont = False
        end
        object MemoEmpCpPob: TfrxMemoView
          AllowVectorExport = True
          Top = 79.370130000000000000
          Width = 340.157700000000000000
          Height = 15.118120000000000000
          DataSet = dmAlbaranesCompra.fxdsCabAlbc
          DataSetName = 'Albaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."CODIGO_POSTAL_ALM_ALBC"] [Albaran."POBLACION_ALM_A' +
              'LBC"][IIF(<Albaran."PROVINCIA_ALM_ALBC"> <> '#39#39', '#39' ('#39' + <Alba' +
              'ran."PROVINCIA_ALM_ALBC"> + '#39')'#39', '#39#39')]')
          ParentFont = False
        end
        object MemoEmpCif: TfrxMemoView
          AllowVectorExport = True
          Top = 94.488250000000000000
          Width = 340.157700000000000000
          Height = 15.118120000000000000
          DataSet = dmAlbaranesCompra.fxdsCabAlbc
          DataSetName = 'Albaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            '[IIF(<Albaran."TELEFONO_ALM_ALBC"> <> '#39#39', '#39'Tel: '#39' + <Albaran' +
              '."TELEFONO_ALM_ALBC"> + '#39'   '#39', '#39#39')][IIF(<Albaran."EMAIL_ALM_' +
              'ALBC"> <> '#39#39', '#39'Email: '#39' + <Albaran."EMAIL_ALM_ALBC">, '#39#39')]')
          ParentFont = False
        end
        object MemoPrvLbl: TfrxMemoView
          AllowVectorExport = True
          Left = 355.275820000000000000
          Top = 30.236240000000000000
          Width = 340.157700000000000000
          Height = 15.118120000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clGray
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            '[IIF(<Albaran."MODALIDAD_ALBC"> = '#39'REAGP'#39', '#39'AGRICULTOR'#39', '+
              #39'PROVEEDOR'#39')]')
          ParentFont = False
        end
        object MemoPrvRazon: TfrxMemoView
          AllowVectorExport = True
          Left = 355.275820000000000000
          Top = 45.354360000000000000
          Width = 340.157700000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsCabAlbc
          DataSetName = 'Albaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."RAZON_SOCIAL_DOC"]')
          ParentFont = False
        end
        object MemoPrvDir: TfrxMemoView
          AllowVectorExport = True
          Left = 355.275820000000000000
          Top = 64.252010000000000000
          Width = 340.157700000000000000
          Height = 15.118120000000000000
          DataSet = dmAlbaranesCompra.fxdsCabAlbc
          DataSetName = 'Albaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."DIRECCION1_DOC"]')
          ParentFont = False
        end
        object MemoPrvCpPob: TfrxMemoView
          AllowVectorExport = True
          Left = 355.275820000000000000
          Top = 79.370130000000000000
          Width = 340.157700000000000000
          Height = 15.118120000000000000
          DataSet = dmAlbaranesCompra.fxdsCabAlbc
          DataSetName = 'Albaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."CODIGO_POSTAL_DOC"] [Albaran."POBLACION_DOC"][IIF(' +
              '<Albaran."PROVINCIA_DOC"> <> '#39#39', '#39' ('#39' + <Albaran."PROVINCIA_' +
              'DOC"> + '#39')'#39', '#39#39')]')
          ParentFont = False
        end
        object MemoPrvCif: TfrxMemoView
          AllowVectorExport = True
          Left = 355.275820000000000000
          Top = 94.488250000000000000
          Width = 340.157700000000000000
          Height = 15.118120000000000000
          DataSet = dmAlbaranesCompra.fxdsCabAlbc
          DataSetName = 'Albaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            '[IIF(<Albaran."CIF_DOC"> <> '#39#39', IIF(<Albaran."MODALIDAD_ALBC"> = '#39'REAGP'#39', '#39'NIF: '#39', '#39'CIF: '#39')' +
              ' + <Albaran."CIF_DOC"' +
              '> + '#39'   '#39', '#39#39')][IIF(<Albaran."TELEFONO1_DOC"> <> '#39#39', '#39'Tel: '#39 +
              ' + <Albaran."TELEFONO1_DOC">, '#39#39')]')
          ParentFont = False
        end
        object MemoSesLbl: TfrxMemoView
          AllowVectorExport = True
          Left = 710.551640000000000000
          Top = 30.236240000000000000
          Width = 336.378170000000000000
          Height = 15.118120000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clGray
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            'ALBARÁN')
          ParentFont = False
        end
        object MemoSesNumero: TfrxMemoView
          AllowVectorExport = True
          Left = 710.551640000000000000
          Top = 45.354360000000000000
          Width = 336.378170000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsCabAlbc
          DataSetName = 'Albaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[Albaran."DOCUMENTO_FORMATO"]')
          ParentFont = False
        end
        object MemoSesFechaLbl: TfrxMemoView
          AllowVectorExport = True
          Left = 710.551640000000000000
          Top = 71.811070000000000000
          Width = 100.157700000000000000
          Height = 15.118120000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clGray
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            'Fecha')
          ParentFont = False
        end
        object MemoSesFecha: TfrxMemoView
          AllowVectorExport = True
          Left = 813.543600000000000000
          Top = 71.811070000000000000
          Width = 233.386210000000000000
          Height = 15.118120000000000000
          DataSet = dmAlbaranesCompra.fxdsCabAlbc
          DataSetName = 'Albaran'
          DisplayFormat.FormatStr = 'dd/mm/yyyy'
          DisplayFormat.Kind = fkDateTime
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."FECHA_ALBC"]')
          ParentFont = False
        end
        object MemoLoteReposicion: TfrxMemoView
          AllowVectorExport = True
          Left = 710.551640000000000000
          Top = 86.929190000000000000
          Width = 336.378170000000000000
          Height = 15.118120000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -12
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = []
          HAlign = haLeft
          Memo.UTF8W = (
            '[IIF((<Page#> = 1) and (<Albaran."LOTE_REPOSICION_ALBC"> <> ''''),'
            ' ''Lote: '' + <Albaran."LOTE_REPOSICION_ALBC">, '''')]')
          ParentFont = False
          VAlign = vaCenter
          WordWrap = False
        end
        object MemoSesEstadoLbl: TfrxMemoView
          AllowVectorExport = True
          Left = 710.551640000000000000
          Top = 102.047310000000000000
          Width = 100.157700000000000000
          Height = 15.118120000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clGray
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            'Estado')
          ParentFont = False
        end
        object MemoSesEstado: TfrxMemoView
          AllowVectorExport = True
          Left = 813.543600000000000000
          Top = 102.047310000000000000
          Width = 233.386210000000000000
          Height = 15.118120000000000000
          DataSet = dmAlbaranesCompra.fxdsCabAlbc
          DataSetName = 'Albaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."ESTADO_ALBC"]')
          ParentFont = False
        end
        object MemoSesRefPrvLbl: TfrxMemoView
          AllowVectorExport = True
          Left = 710.551640000000000000
          Top = 117.165430000000000000
          Width = 100.157700000000000000
          Height = 15.118120000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clGray
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            'Ref. Prov.')
          ParentFont = False
        end
        object MemoSesRefPrv: TfrxMemoView
          AllowVectorExport = True
          Left = 813.543600000000000000
          Top = 117.165430000000000000
          Width = 233.386210000000000000
          Height = 15.118120000000000000
          DataSet = dmAlbaranesCompra.fxdsCabAlbc
          DataSetName = 'Albaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."REF_PROVEEDOR_ALBC"]')
          ParentFont = False
        end
        object MemoGuiaTitulo: TfrxMemoView
          AllowVectorExport = True
          Top = 140.283550000000000000
          Width = 1046.929500000000000000
          Height = 15.118120000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWhite
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = []
          Fill.BackColor = 6710886
          HAlign = haCenter
          Memo.UTF8W = (
            'GUÍAS DE TALLAS')
          ParentFont = False
        end
      end
      object DataBandGuias: TfrxMasterData
        FillType = ftBrush
        FillGap.Top = 0
        FillGap.Left = 0
        FillGap.Bottom = 0
        FillGap.Right = 0
        Frame.Typ = []
        Height = 18.897650000000000000
        Top = 211.653680000000000000
        Width = 1046.929810000000000000
        DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
        DataSetName = 'GuiasTallas'
        RowCount = 0
        object GuiaSistema: TfrxMemoView
          AllowVectorExport = True
          Width = 60.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."NOMBRE_CORTO_AC"]')
          ParentFont = False
          VAlign = vaCenter
          WordWrap = False
        end
        object GuiaNombre: TfrxMemoView
          AllowVectorExport = True
          Left = 60.000000000000000000
          Width = 344.500000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          Memo.UTF8W = (
            '[GuiasTallas."NOMBRE_AC"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT01: TfrxMemoView
          AllowVectorExport = True
          Left = 404.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T01"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT02: TfrxMemoView
          AllowVectorExport = True
          Left = 427.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T02"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT03: TfrxMemoView
          AllowVectorExport = True
          Left = 450.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T03"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT04: TfrxMemoView
          AllowVectorExport = True
          Left = 473.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T04"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT05: TfrxMemoView
          AllowVectorExport = True
          Left = 496.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T05"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT06: TfrxMemoView
          AllowVectorExport = True
          Left = 519.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T06"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT07: TfrxMemoView
          AllowVectorExport = True
          Left = 542.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T07"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT08: TfrxMemoView
          AllowVectorExport = True
          Left = 565.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T08"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT09: TfrxMemoView
          AllowVectorExport = True
          Left = 588.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T09"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT10: TfrxMemoView
          AllowVectorExport = True
          Left = 611.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T10"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT11: TfrxMemoView
          AllowVectorExport = True
          Left = 634.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T11"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT12: TfrxMemoView
          AllowVectorExport = True
          Left = 657.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T12"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT13: TfrxMemoView
          AllowVectorExport = True
          Left = 680.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T13"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT14: TfrxMemoView
          AllowVectorExport = True
          Left = 703.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T14"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT15: TfrxMemoView
          AllowVectorExport = True
          Left = 726.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T15"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT16: TfrxMemoView
          AllowVectorExport = True
          Left = 749.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T16"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT17: TfrxMemoView
          AllowVectorExport = True
          Left = 772.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T17"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT18: TfrxMemoView
          AllowVectorExport = True
          Left = 795.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T18"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT19: TfrxMemoView
          AllowVectorExport = True
          Left = 818.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T19"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT20: TfrxMemoView
          AllowVectorExport = True
          Left = 841.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T20"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object GuiaT21: TfrxMemoView
          AllowVectorExport = True
          Left = 864.500000000000000000
          Width = 23.000000000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
          DataSetName = 'GuiasTallas'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[GuiasTallas."T21"]')
          ParentFont = False
          VAlign = vaCenter
        end
      end
      object HeaderLineas: TfrxHeader
        FillType = ftBrush
        FillGap.Top = 0
        FillGap.Left = 0
        FillGap.Bottom = 0
        FillGap.Right = 0
        Frame.Typ = []
        Height = 22.677180000000000000
        Top = 253.228510000000000000
        Width = 1046.929810000000000000
        object HdrCodArt: TfrxMemoView
          AllowVectorExport = True
          Width = 108.500000000000000000
          Height = 22.677180000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWhite
          Font.Height = -13
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          Fill.BackColor = 6710886
          HAlign = haCenter
          Memo.UTF8W = (
            'Cód. Art.')
          ParentFont = False
          VAlign = vaCenter
          Left = 0.000000000000000000
        end
        object HdrModelo: TfrxMemoView
          AllowVectorExport = True
          Left = 108.500000000000000000
          Width = 66.000000000000000000
          Height = 22.677180000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWhite
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          Fill.BackColor = 6710886
          HAlign = haCenter
          Memo.UTF8W = (
            'Modelo')
          ParentFont = False
          VAlign = vaCenter
        end
        object HdrDescr: TfrxMemoView
          AllowVectorExport = True
          Left = 174.500000000000000000
          Width = 96.000000000000000000
          Height = 22.677180000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWhite
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          Fill.BackColor = 6710886
          HAlign = haCenter
          Memo.UTF8W = (
            'Descripción')
          ParentFont = False
          VAlign = vaCenter
        end
        object HdrColor: TfrxMemoView
          AllowVectorExport = True
          Left = 270.500000000000000000
          Width = 88.000000000000000000
          Height = 22.677180000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWhite
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          Fill.BackColor = 6710886
          HAlign = haCenter
          Memo.UTF8W = (
            'Color')
          ParentFont = False
          VAlign = vaCenter
        end
        object HdrSistema: TfrxMemoView
          AllowVectorExport = True
          Left = 358.500000000000000000
          Width = 46.000000000000000000
          Height = 22.677180000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWhite
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          Fill.BackColor = 6710886
          HAlign = haCenter
          Memo.UTF8W = (
            'Sis.')
          ParentFont = False
          VAlign = vaCenter
          WordWrap = False
        end
        object HdrTallasBlock: TfrxMemoView
          AllowVectorExport = True
          Left = 404.500000000000000000
          Width = 483.000000000000000000
          Height = 22.677180000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWhite
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          Fill.BackColor = 6710886
          HAlign = haCenter
          Memo.UTF8W = (
            'Cantidades por talla (T01..T21 - ver guías arriba)')
          ParentFont = False
          VAlign = vaCenter
        end
        object HdrPrecio: TfrxMemoView
          AllowVectorExport = True
          Left = 887.500000000000000000
          Width = 52.500000000000000000
          Height = 22.677180000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWhite
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          Fill.BackColor = 6710886
          HAlign = haCenter
          Memo.UTF8W = (
            'Precio')
          ParentFont = False
          VAlign = vaCenter
        end
        object HdrTotal: TfrxMemoView
          AllowVectorExport = True
          Left = 940.000000000000000000
          Width = 45.000000000000000000
          Height = 22.677180000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWhite
          Font.Height = -13
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          Fill.BackColor = 6710886
          HAlign = haCenter
          Memo.UTF8W = (
            'Uds.')
          ParentFont = False
          VAlign = vaCenter
        end
        object HdrImporte: TfrxMemoView
          AllowVectorExport = True
          Left = 985.000000000000000000
          Width = 61.929500000000000000
          Height = 22.677180000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clWhite
          Font.Height = -13
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          Fill.BackColor = 6710886
          HAlign = haCenter
          Memo.UTF8W = (
            'Importe')
          ParentFont = False
          VAlign = vaCenter
        end
      end
      object DataBandLineas: TfrxMasterData
        FillType = ftBrush
        FillGap.Top = 0
        FillGap.Left = 0
        FillGap.Bottom = 0
        FillGap.Right = 0
        Frame.Typ = []
        Height = 22.677180000000000000
        Top = 298.582870000000000000
        Width = 1046.929810000000000000
        DataSet = dmAlbaranesCompra.fxdsLinAlbc
        DataSetName = 'LineasAlbaran'
        RowCount = 0
        Stretched = True
        Child = BandaTrazabilidad
        KeepChild = True
        OnBeforePrint = 'LineaCompraAntesDeImprimir'
        object LinCodArt: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Width = 108.500000000000000000
          Height = 22.677180000000000000
          ContentScaleOptions.Constraints.MaxIterationValue = 0
          ContentScaleOptions.Constraints.MinIterationValue = 0
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          Memo.UTF8W = (
            '[LineasAlbaran."CODIGO_ART"]')
          ParentFont = False
          VAlign = vaCenter
          Left = 0.000000000000000000
        end
        object LinModelo: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 108.500000000000000000
          Width = 66.000000000000000000
          Height = 22.677180000000000000
          ContentScaleOptions.Constraints.MaxIterationValue = 0
          ContentScaleOptions.Constraints.MinIterationValue = 0
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          Memo.UTF8W = (
            '[LineasAlbaran."REF_PRV"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinDescr: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smDontStretch
          Left = 174.500000000000000000
          Width = 96.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          Memo.UTF8W = (
            '[LineasAlbaran."DESCRIPCION_BASE"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinColor: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 270.500000000000000000
          Width = 88.000000000000000000
          Height = 22.677180000000000000
          ContentScaleOptions.Constraints.MaxIterationValue = 0
          ContentScaleOptions.Constraints.MinIterationValue = 0
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -11
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          Memo.UTF8W = (
            '[LineasAlbaran."COLOR_TEXTO"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinSistema: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 358.500000000000000000
          Width = 46.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -9
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (
            '[LineasAlbaran."NOMBRE_CORTO_AC"]')
          ParentFont = False
          VAlign = vaCenter
          WordWrap = False
        end
        object LinT01: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 404.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T01"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T01">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT02: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 427.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T02"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T02">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT03: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 450.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T03"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T03">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT04: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 473.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T04"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T04">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT05: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 496.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T05"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T05">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT06: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 519.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T06"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T06">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT07: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 542.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T07"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T07">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT08: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 565.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T08"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T08">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT09: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 588.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T09"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T09">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT10: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 611.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T10"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T10">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT11: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 634.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T11"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T11">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT12: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 657.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T12"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T12">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT13: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 680.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T13"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T13">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT14: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 703.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T14"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T14">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT15: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 726.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T15"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T15">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT16: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 749.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T16"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T16">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT17: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 772.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T17"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T17">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT18: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 795.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T18"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T18">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT19: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 818.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T19"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T19">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT20: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 841.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T20"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T20">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinT21: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 864.500000000000000000
          Width = 23.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haCenter
          Memo.UTF8W = (

              '[IIF(<LineasAlbaran."T21"> <> 0, FormatFloat('#39'0.######'#39', <LineasAlbaran.' +
              '"T21">), '#39#39')]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinPrecio: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 887.500000000000000000
          Width = 52.500000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haRight
          Memo.UTF8W = (
            '[FormatFloat('#39'#,##0.00####'#39', <LineasAlbaran."PRECIO_COMPRA">)]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinTotalUds: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 940.000000000000000000
          Width = 45.000000000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          DisplayFormat.FormatStr = '%2.0n'
          DisplayFormat.Kind = fkNumeric
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -13
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haRight
          Memo.UTF8W = (
            '[LineasAlbaran."TOTAL_UNIDADES"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object LinImporte: TfrxMemoView
          AllowVectorExport = True
          StretchMode = smMaxHeight
          Left = 985.000000000000000000
          Width = 61.929500000000000000
          Height = 22.677180000000000000
          DataSet = dmAlbaranesCompra.fxdsLinAlbc
          DataSetName = 'LineasAlbaran'
          DisplayFormat.FormatStr = '%2.2m'
          DisplayFormat.Kind = fkNumeric
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -13
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = [ftLeft, ftRight, ftTop, ftBottom]
          HAlign = haRight
          Memo.UTF8W = (
            '[LineasAlbaran."TOTAL_LINEA"]')
          ParentFont = False
          VAlign = vaCenter
        end
      end
      object BandaTrazabilidad: TfrxChild
        Height = 20.000000000000000000
        Top = 346.000000000000000000
        Width = 1046.929810000000000000
        object LinTrazabilidad: TfrxMemoView
          AllowVectorExport = True
          Left = 174.500000000000000000
          Top = 1.000000000000000000
          Width = 760.000000000000000000
          Height = 18.000000000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -12
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = ('[IIF(LoteEspecifico, ''Lote: '' + <LineasAlbaran."LOTE">, '''')][IIF(<LineasAlbaran."FECHA_CADUCIDAD"> > 0, ''  Caducidad: '' + FormatDateTime(''dd/mm/yyyy'', <LineasAlbaran."FECHA_CADUCIDAD">), '''')]')
          ParentFont = False
        end
      end
      object ReportSummaryTotalesFiscales: TfrxReportSummary
        FillType = ftBrush
        FillGap.Top = 0
        FillGap.Left = 0
        FillGap.Bottom = 0
        FillGap.Right = 0
        Frame.Typ = []
        Height = 120.944960000000000000
        Top = 381.732530000000000000
        Width = 1046.929810000000000000
        OnBeforePrint = 'TotalesCompraAntesDeImprimir'
        object MemoTotalesFiscales: TfrxMemoView
          AllowVectorExport = True
          Left = 0.000000000000000000
          Top = 7.559060000000000000
          Width = 1046.929500000000000000
          Height = 105.826840000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Courier New'
          Font.Style = []
          Frame.Typ = [ftTop, ftBottom]
          Memo.UTF8W = (
            'DESGLOSE IVA / RE[IIF((<Albaran."PORCENTAJE_IVAN_ALBC"> <> 0' +
              ') or (<Albaran."TOTAL_BASEI_IVAN_ALBC"> <> 0), Chr(13) + Chr' +
              '(10) + '#39'Normal       Base '#39' + FormatFloat('#39'#,##0.00'#39', <Albar' +
              'an."TOTAL_BASEI_IVAN_ALBC">) + '#39'  IVA '#39' + FormatFloat('#39'0.##'#39 +
              ', <Albaran."PORCENTAJE_IVAN_ALBC">) + '#39'% '#39' + FormatFloat('#39'#,' +
              '##0.00'#39', <Albaran."TOTAL_IVAN_ALBC">) + IIF(<Albaran."TOTAL_' +
              'REN_ALBC"> <> 0, '#39'  RE '#39' + FormatFloat('#39'0.##'#39', <Albaran."POR' +
              'CENTAJE_REN_ALBC">) + '#39'% '#39' + FormatFloat('#39'#,##0.00'#39', <Albara' +
              'n."TOTAL_REN_ALBC">), '#39#39'), '#39#39')][IIF((<Albaran."PORCENTAJE_IV' +
              'AR_ALBC"> <> 0) or (<Albaran."TOTAL_BASEI_IVAR_ALBC"> <> 0),' +
              ' Chr(13) + Chr(10) + '#39'Reducido     Base '#39' + FormatFloat('#39'#,#' +
              '#0.00'#39', <Albaran."TOTAL_BASEI_IVAR_ALBC">) + '#39'  IVA '#39' + Form' +
              'atFloat('#39'0.##'#39', <Albaran."PORCENTAJE_IVAR_ALBC">) + '#39'% '#39' + F' +
              'ormatFloat('#39'#,##0.00'#39', <Albaran."TOTAL_IVAR_ALBC">) + IIF(<A' +
              'lbaran."TOTAL_RER_ALBC"> <> 0, '#39'  RE '#39' + FormatFloat('#39'0.##'#39',' +
              ' <Albaran."PORCENTAJE_RER_ALBC">) + '#39'% '#39' + FormatFloat('#39'#,##' +
              '0.00'#39', <Albaran."TOTAL_RER_ALBC">), '#39#39'), '#39#39')][IIF((<Albaran.' +
              '"PORCENTAJE_IVAS_ALBC"> <> 0) or (<Albaran."TOTAL_BASEI_IVAS' +
              '_ALBC"> <> 0), Chr(13) + Chr(10) + '#39'Super red.   Base '#39' + Fo' +
              'rmatFloat('#39'#,##0.00'#39', <Albaran."TOTAL_BASEI_IVAS_ALBC">) + '#39 +
              '  IVA '#39' + FormatFloat('#39'0.##'#39', <Albaran."PORCENTAJE_IVAS_ALBC' +
              '">) + '#39'% '#39' + FormatFloat('#39'#,##0.00'#39', <Albaran."TOTAL_IVAS_AL' +
              'BC">) + IIF(<Albaran."TOTAL_RES_ALBC"> <> 0, '#39'  RE '#39' + Forma' +
              'tFloat('#39'0.##'#39', <Albaran."PORCENTAJE_RES_ALBC">) + '#39'% '#39' + For' +
              'matFloat('#39'#,##0.00'#39', <Albaran."TOTAL_RES_ALBC">), '#39#39'), '#39#39')]'
            'Exento       Base [FormatFloat('#39'#,##0.00'#39', <Albaran."TOTAL_B' +
              'ASEI_IVAE_ALBC">)]  IVA [FormatFloat('#39'0.##'#39', <Albaran."PORCE' +
              'NTAJE_IVAE_ALBC">)]% [FormatFloat('#39'#,##0.00'#39', <Albaran."TOTA' +
              'L_IVAE_ALBC">)][IIF(<Albaran."TOTAL_REE_ALBC"> <> 0, '#39'  RE '#39 +
              ' + FormatFloat('#39'0.##'#39', <Albaran."PORCENTAJE_REE_ALBC">) + '#39'%' +
              ' '#39' + FormatFloat('#39'#,##0.00'#39', <Albaran."TOTAL_REE_ALBC">), '#39#39 +
              ')]'
            'Base total [FormatFloat('#39'#,##0.00'#39', <Albaran."TOTAL_BASES_AL' +
              'BC">)]   Impuestos [FormatFloat('#39'#,##0.00'#39', <Albaran."TOTAL_' +
              'IMPUESTOS_ALBC">)]'
            '[IIF(<Albaran."TOTAL_RETENCION_ALBC"> <> 0, '#39'Retencion IRPF ' +
              #39' + FormatFloat('#39'0.##'#39', <Albaran."PORCENTAJE_RETENCION_ALBC"' +
              '>) + '#39'% -'#39' + FormatFloat('#39'#,##0.00'#39', <Albaran."TOTAL_RETENCI' +
              'ON_ALBC">), '#39#39')]'
            'TOTAL LIQUIDO [FormatFloat('#39'#,##0.00'#39', <Albaran."TOTAL_LIQUI' +
              'DO_ALBC">)] EUR')
          ParentFont = False
        end
        object MemoTotalesAgrarios: TfrxMemoView
          AllowVectorExport = True
          Left = 0.000000000000000000
          Top = 7.559060000000000000
          Width = 1046.929500000000000000
          Height = 105.826840000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -10
          Font.Name = 'Courier New'
          Font.Style = []
          Frame.Typ = [ftTop, ftBottom]
          Visible = False
          Memo.UTF8W = (
            'Base de compensación [FormatFloat('#39'#,##0.00'#39',' +
              ' <Albaran."TOTAL_BASES_ALBC">)] EUR'
            'Compensación REAGP [FormatFloat('#39'0.##'#39',' +
              ' <Albaran."PORCENTAJE_COMPENSACION_ALBC">)]%  ' +
              '[FormatFloat('#39'#,##0.00'#39',' +
              ' <Albaran."TOTAL_COMPENSACION_ALBC">)] EUR'
            '[IIF(<Albaran."TOTAL_RETENCION_ALBC"> <> 0, ' +
              #39'Retencion IRPF '#39' + FormatFloat('#39'0.##'#39', ' +
              '<Albaran."PORCENTAJE_RETENCION_ALBC">) + '#39'% -'#39' + ' +
              'FormatFloat('#39'#,##0.00'#39', <Albaran."TOTAL_RETENCION_ALBC">), ' +
              #39#39')]'
            'TOTAL LIQUIDO [FormatFloat('#39'#,##0.00'#39',' +
              ' <Albaran."TOTAL_LIQUIDO_ALBC">)] EUR')
          ParentFont = False
        end
      end
      object PageFooter1: TfrxPageFooter
        FillType = ftBrush
        FillGap.Top = 0
        FillGap.Left = 0
        FillGap.Bottom = 0
        FillGap.Right = 0
        Frame.Typ = []
        Height = 26.456710000000000000
        Top = 506.457020000000000000
        Width = 1046.929810000000000000
        object MemoTotalUds: TfrxMemoView
          AllowVectorExport = True
          Left = 700.000000000000000000
          Top = 3.779530000000000000
          Width = 240.000000000000000000
          Height = 18.897650000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = []
          HAlign = haRight
          Memo.UTF8W = (
            'Cantidades por unidad de medida')
          ParentFont = False
          VAlign = vaCenter
        end
        object MemoTotalImporte: TfrxMemoView
          AllowVectorExport = True
          Left = 940.000000000000000000
          Top = 3.779530000000000000
          Width = 106.929500000000000000
          Height = 18.897650000000000000
          DataSet = dmAlbaranesCompra.fxdsCabAlbc
          DataSetName = 'Albaran'
          DisplayFormat.FormatStr = '%2.2m'
          DisplayFormat.Kind = fkNumeric
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clBlack
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = [fsBold]
          Frame.Typ = [ftTop]
          HAlign = haRight
          Memo.UTF8W = (
            '[Albaran."TOTAL_LINEAS_SES"]')
          ParentFont = False
          VAlign = vaCenter
        end
        object MemoPagina: TfrxMemoView
          AllowVectorExport = True
          Top = 3.779530000000000000
          Width = 300.000000000000000000
          Height = 18.897650000000000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = clGray
          Font.Height = -14
          Font.Name = 'Arial'
          Font.Style = []
          Frame.Typ = []
          Memo.UTF8W = (
            'Pág. [Page#] / [TotalPages#] - [Date]')
          ParentFont = False
        end
      end
    end
  end
  inherited frxpdfxprtPedWeb: TfrxPDFExport
    Left = 80
    Top = 184
  end
  inherited frxlsxprtExcel: TfrxXLSXExport
    Left = 152
    Top = 184
  end
  inherited frxdsgnr1: TfrxDesigner
    DefaultOrientation = poLandscape
    Left = 288
    Top = 184
  end
  inherited frxReportOrigen: TfrxReport
    ReportOptions.Author = ''
    ReportOptions.LastChange = 46196.500000000000000000
    ScriptText.Strings = (
      'begin'
      'end.')
    Left = 376
    Top = 184
    Datasets = <
      item
        DataSet = dmAlbaranesCompra.fxdsCabAlbc
        DataSetName = 'Albaran'
      end
      item
        DataSet = dmAlbaranesCompra.fxdsLinAlbc
        DataSetName = 'LineasAlbaran'
      end
      item
        DataSet = dmAlbaranesCompra.fxdsGuiasAlbc
        DataSetName = 'GuiasTallas'
      end>
    Variables = <>
    Style = <>
    inherited Page1: TfrxReportPage
      Orientation = poLandscape
      PaperWidth = 297.000000000000000000
      PaperHeight = 210.000000000000000000
      LeftMargin = 10.000000000000000000
      RightMargin = 10.000000000000000000
      TopMargin = 10.000000000000000000
      BottomMargin = 10.000000000000000000
    end
  end
end
