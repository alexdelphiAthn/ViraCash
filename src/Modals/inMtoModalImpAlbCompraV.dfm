inherited frmPrintAlbCompraV: TfrmPrintAlbCompraV
  Caption = 'Imprimir Albarán de Compra (Vertical)'
  ClientHeight = 220
  ClientWidth = 460
  StyleElements = [seFont, seClient, seBorder]
  ExplicitWidth = 476
  ExplicitHeight = 259
  TextHeight = 19
  inherited pnl1: TPanel
    Left = 320
    Height = 220
    StyleElements = [seFont, seClient, seBorder]
    ExplicitLeft = 320
    ExplicitHeight = 220
    inherited btnSalir: TcxButton
      Top = 194
      ExplicitTop = 194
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
    EngineOptions.DoublePass = True
    ScriptText.Strings = (
      'procedure CabeceraCompraAntesDeImprimir(Sender: TfrxComponent);'
      'var Recogida: Boolean;'
      'begin'
      '  Recogida := (<Albaran."MODALIDAD_ALBC"> = ''REAGP'') and'
      '    ((<Albaran."FECHA_RECOGIDA_DOC"> > 0) or'
      '     (<Albaran."PAIS_ORIGEN_DOC"> <> '''') or (<Albaran."LOTE_CAMPO_' +
        'DOC"> <> ''''));'
      '  FondoRecogida.Visible := Recogida;'
      '  EtiquetaRecogida.Visible := Recogida and (<Albaran."FECHA_RECOGI' +
        'DA_DOC"> > 0);'
      '  FechaRecogida.Visible := EtiquetaRecogida.Visible;'
      '  EtiquetaOrigen.Visible := Recogida and (<Albaran."PAIS_ORIGEN_DO' +
        'C"> <> '''');'
      '  PaisOrigen.Visible := EtiquetaOrigen.Visible;'
      '  EtiquetaLoteCampo.Visible := Recogida and (<Albaran."LOTE_CAMPO_' +
        'DOC"> <> '''');'
      '  LoteCampo.Visible := EtiquetaLoteCampo.Visible;'
      '  if Recogida then'
      '    PageHeader1.Height := 279'
      '  else if <Albaran."REF_PROVEEDOR_ALBC"> <> '''' then'
      '    PageHeader1.Height := 229'
      '  else'
      '    PageHeader1.Height := 209;'
      'end;'
      ''
      'procedure TotalesCompraAntesDeImprimir(Sender: TfrxComponent);'
      'var Reagp: Boolean; Y: Integer;'
      'begin'
      '  Reagp := <Albaran."MODALIDAD_ALBC"> = ''REAGP'';'
      '  MemoTotalesFiscales.Visible := not Reagp;'
      '  MemoTotalesAgrarios.Visible := Reagp or (<Albaran."TOTAL_RETENCI' +
        'ON_ALBC"> <> 0);'
      '  MemoImporteRetencion.Visible := MemoTotalesAgrarios.Visible;'
      '  MemoDescuento.Visible := <Albaran."TOTAL_DTO_FINANCIERO_ALBC_PRI' +
        'NT"> <> 0;'
      '  MemoImporteDescuento.Visible := MemoDescuento.Visible;'
      '  Y := 68;'
      '  MemoTotalesAgrarios.Top := Y;'
      '  MemoImporteRetencion.Top := Y;'
      '  if MemoTotalesAgrarios.Visible then Y := Y + 24;'
      '  MemoDescuento.Top := Y;'
      '  MemoImporteDescuento.Top := Y;'
      '  if MemoDescuento.Visible then Y := Y + 24;'
      '  FondoTotal.Top := Y + 9;'
      '  EtiquetaTotal.Top := Y + 9;'
      '  MemoTotLiqV.Top := Y + 9;'
      '  Y := Y + 56;'
      '  if (not Reagp) and (Y < 150) then Y := 150;'
      '  ReportSummaryTotalesFiscales.Height := Y;'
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
        DataSet = dmAlbaranesCompra.fxdsLinAlbcSku
        DataSetName = 'LineasAlbaranSku'
      end>
    Variables = <>
    Style = <>
    inherited Page1: TfrxReportPage
      Orientation = poPortrait
      PaperWidth = 210.000000
      PaperHeight = 297.000000
      PaperSize = 9
      LeftMargin = 14.000000
      RightMargin = 14.000000
      TopMargin = 14.000000
      BottomMargin = 14.000000
      Frame.Typ = []
      MirrorMode = []
      object PageHeader1: TfrxPageHeader
        Frame.Typ = []
        Top = 16.000000
        Height = 279.000000
        Width = 686.000000
        OnBeforePrint = 'CabeceraCompraAntesDeImprimir'
        object AcentoCabecera: TfrxMemoView
          AllowVectorExport = True
          Left = 0.000000
          Top = 0.000000
          Width = 686.000000
          Height = 3.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 4205588
          Frame.Typ = []
          AllowExpressions = False
        end
        object MemoTituloV: TfrxMemoView
          AllowVectorExport = True
          Left = 0.000000
          Top = 13.000000
          Width = 420.000000
          Height = 42.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -30
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            'Albar'#225'n de compra')
        end
        object MemoNumeroV: TfrxMemoView
          AllowVectorExport = True
          Left = 435.000000
          Top = 14.000000
          Width = 251.000000
          Height = 30.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -22
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haRight
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."DOCUMENTO_FORMATO"]')
        end
        object MemoFechaV: TfrxMemoView
          AllowVectorExport = True
          Left = 427.000000
          Top = 45.000000
          Width = 259.000000
          Height = 19.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 7363911
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haRight
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            'Fecha  [FormatDateTime(''dd/mm/yyyy'', <Albaran."FECHA_ALBC">)]')
        end
        object FondoAlmacen: TfrxMemoView
          AllowVectorExport = True
          Left = 0.000000
          Top = 74.000000
          Width = 334.000000
          Height = 131.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 16316147
          Frame.Typ = []
          AllowExpressions = False
        end
        object FondoProveedor: TfrxMemoView
          AllowVectorExport = True
          Left = 352.000000
          Top = 74.000000
          Width = 334.000000
          Height = 131.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 16316147
          Frame.Typ = []
          AllowExpressions = False
        end
        object EtiquetaAlmacen: TfrxMemoView
          AllowVectorExport = True
          Left = 12.000000
          Top = 81.000000
          Width = 310.000000
          Height = 18.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 7363911
          Font.Height = -10
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            'ALMAC'#201'N DESTINO')
        end
        object MemoPrvLblV: TfrxMemoView
          AllowVectorExport = True
          Left = 364.000000
          Top = 81.000000
          Width = 310.000000
          Height = 18.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 7363911
          Font.Height = -10
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[IIF(<Albaran."MODALIDAD_ALBC"> = ''REAGP'', ''AGRICULTOR'', ''PROVEEDO' +
              'R'')]')
        end
        object MemoEmpRazonV: TfrxMemoView
          AllowVectorExport = True
          Left = 12.000000
          Top = 101.000000
          Width = 310.000000
          Height = 38.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -14
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaTop
          GapX = 0
          GapY = 2
          WordWrap = True
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."NOMBRE_ALM_ALBC"]')
        end
        object MemoPrvRazonV: TfrxMemoView
          AllowVectorExport = True
          Left = 364.000000
          Top = 101.000000
          Width = 310.000000
          Height = 38.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -14
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaTop
          GapX = 0
          GapY = 2
          WordWrap = True
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."RAZON_SOCIAL_DOC"]')
        end
        object MemoEmpDirV: TfrxMemoView
          AllowVectorExport = True
          Left = 12.000000
          Top = 139.000000
          Width = 310.000000
          Height = 31.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaTop
          GapX = 0
          GapY = 2
          WordWrap = True
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."DIRECCION_ALM_ALBC"]')
        end
        object MemoPrvDirV: TfrxMemoView
          AllowVectorExport = True
          Left = 364.000000
          Top = 139.000000
          Width = 310.000000
          Height = 31.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaTop
          GapX = 0
          GapY = 2
          WordWrap = True
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."DIRECCION1_DOC"]')
        end
        object MemoEmpCpPobV: TfrxMemoView
          AllowVectorExport = True
          Left = 12.000000
          Top = 170.000000
          Width = 310.000000
          Height = 16.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaTop
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."CODIGO_POSTAL_ALM_ALBC"] [Albaran."POBLACION_ALM_ALBC"]')
        end
        object MemoPrvPobV: TfrxMemoView
          AllowVectorExport = True
          Left = 364.000000
          Top = 170.000000
          Width = 310.000000
          Height = 16.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaTop
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."CODIGO_POSTAL_DOC"] [Albaran."POBLACION_DOC"]')
        end
        object MemoEmpCifV: TfrxMemoView
          AllowVectorExport = True
          Left = 12.000000
          Top = 186.000000
          Width = 310.000000
          Height = 16.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaTop
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[IIF(<Albaran."TELEFONO_ALM_ALBC"> <> '''', ''Tel. '' + <Albaran."TELE' +
              'FONO_ALM_ALBC">, '''')]')
        end
        object MemoPrvCifV: TfrxMemoView
          AllowVectorExport = True
          Left = 364.000000
          Top = 186.000000
          Width = 310.000000
          Height = 16.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaTop
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[IIF(<Albaran."CIF_DOC"> <> '''', ''NIF '' + <Albaran."CIF_DOC">, '''')]')
        end
        object MemoRefPrvV: TfrxMemoView
          AllowVectorExport = True
          Left = 0.000000
          Top = 209.000000
          Width = 686.000000
          Height = 17.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 7363911
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[IIF(<Albaran."REF_PROVEEDOR_ALBC"> <> '''', ''Referencia del proveed' +
              'or  '' + <Albaran."REF_PROVEEDOR_ALBC">, '''')]')
        end
        object FondoRecogida: TfrxMemoView
          AllowVectorExport = True
          Left = 0.000000
          Top = 230.000000
          Width = 686.000000
          Height = 42.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 16316147
          Frame.Typ = [ftTop]
          Frame.Color = 14669515
          AllowExpressions = False
        end
        object EtiquetaRecogida: TfrxMemoView
          AllowVectorExport = True
          Left = 12.000000
          Top = 232.000000
          Width = 155.000000
          Height = 16.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 7363911
          Font.Height = -10
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            'FECHA DE RECOGIDA')
        end
        object FechaRecogida: TfrxMemoView
          AllowVectorExport = True
          Left = 12.000000
          Top = 250.000000
          Width = 155.000000
          Height = 18.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[IIF(<Albaran."FECHA_RECOGIDA_DOC"> > 0, FormatDateTime(''dd/mm/yyy' +
              'y'', <Albaran."FECHA_RECOGIDA_DOC">), '''')]')
        end
        object EtiquetaOrigen: TfrxMemoView
          AllowVectorExport = True
          Left = 176.000000
          Top = 232.000000
          Width = 150.000000
          Height = 16.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 7363911
          Font.Height = -10
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            'PA'#205'S DEL PRODUCTO')
        end
        object PaisOrigen: TfrxMemoView
          AllowVectorExport = True
          Left = 176.000000
          Top = 250.000000
          Width = 150.000000
          Height = 18.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."PAIS_ORIGEN_DOC"]')
        end
        object EtiquetaLoteCampo: TfrxMemoView
          AllowVectorExport = True
          Left = 335.000000
          Top = 232.000000
          Width = 339.000000
          Height = 16.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 7363911
          Font.Height = -10
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            'LOTE DE CAMPO')
        end
        object LoteCampo: TfrxMemoView
          AllowVectorExport = True
          Left = 335.000000
          Top = 250.000000
          Width = 339.000000
          Height = 18.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[Albaran."LOTE_CAMPO_DOC"]')
        end
      end
      object HeaderLineasV: TfrxHeader
        Frame.Typ = []
        Top = 313.000000
        Height = 28.000000
        Width = 686.000000
        ReprintOnNewPage = True
        object HdrLineaV: TfrxMemoView
          AllowVectorExport = True
          Left = 0.000000
          Top = 0.000000
          Width = 38.000000
          Height = 28.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haCenter
          VAlign = vaCenter
          GapX = 6
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 16052200
          Frame.Typ = [ftBottom]
          Frame.Color = 14669515
          Memo.UTF8W = (
            'L'#237'nea')
        end
        object HdrArtV: TfrxMemoView
          AllowVectorExport = True
          Left = 38.000000
          Top = 0.000000
          Width = 67.000000
          Height = 28.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 6
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 16052200
          Frame.Typ = [ftBottom]
          Frame.Color = 14669515
          Memo.UTF8W = (
            'Art'#237'culo')
        end
        object HdrSkuV: TfrxMemoView
          AllowVectorExport = True
          Left = 105.000000
          Top = 0.000000
          Width = 112.000000
          Height = 28.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 6
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 16052200
          Frame.Typ = [ftBottom]
          Frame.Color = 14669515
          Memo.UTF8W = (
            'SKU')
        end
        object HdrRefV: TfrxMemoView
          AllowVectorExport = True
          Left = 217.000000
          Top = 0.000000
          Width = 68.000000
          Height = 28.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 6
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 16052200
          Frame.Typ = [ftBottom]
          Frame.Color = 14669515
          Memo.UTF8W = (
            'Ref. prov.')
        end
        object HdrDescV: TfrxMemoView
          AllowVectorExport = True
          Left = 285.000000
          Top = 0.000000
          Width = 180.000000
          Height = 28.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 6
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 16052200
          Frame.Typ = [ftBottom]
          Frame.Color = 14669515
          Memo.UTF8W = (
            'Descripci'#243'n')
        end
        object HdrCantV: TfrxMemoView
          AllowVectorExport = True
          Left = 465.000000
          Top = 0.000000
          Width = 68.000000
          Height = 28.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haRight
          VAlign = vaCenter
          GapX = 6
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 16052200
          Frame.Typ = [ftBottom]
          Frame.Color = 14669515
          Memo.UTF8W = (
            'Cantidad')
        end
        object HdrPrecV: TfrxMemoView
          AllowVectorExport = True
          Left = 533.000000
          Top = 0.000000
          Width = 70.000000
          Height = 28.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haRight
          VAlign = vaCenter
          GapX = 6
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 16052200
          Frame.Typ = [ftBottom]
          Frame.Color = 14669515
          Memo.UTF8W = (
            'Precio ('#8364')')
        end
        object HdrTotV: TfrxMemoView
          AllowVectorExport = True
          Left = 603.000000
          Top = 0.000000
          Width = 83.000000
          Height = 28.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haRight
          VAlign = vaCenter
          GapX = 6
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 16052200
          Frame.Typ = [ftBottom]
          Frame.Color = 14669515
          Memo.UTF8W = (
            'Importe ('#8364')')
        end
      end
      object DataBandLineasV: TfrxMasterData
        Frame.Typ = [ftBottom]
        Frame.Color = 14669515
        Top = 361.000000
        Height = 31.000000
        Width = 686.000000
        DataSet = dmAlbaranesCompra.fxdsLinAlbcSku
        DataSetName = 'LineasAlbaranSku'
        RowCount = 0
        Stretched = True
        object LinLineaV: TfrxMemoView
          AllowVectorExport = True
          Left = 0.000000
          Top = 0.000000
          Width = 38.000000
          Height = 31.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haCenter
          VAlign = vaTop
          GapX = 6
          GapY = 7
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          StretchMode = smMaxHeight
          Memo.UTF8W = (
            '[LineasAlbaranSku."LINEA_ALBCLIN"]')
        end
        object LinArtV: TfrxMemoView
          AllowVectorExport = True
          Left = 38.000000
          Top = 0.000000
          Width = 67.000000
          Height = 31.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaTop
          GapX = 6
          GapY = 7
          WordWrap = True
          ParentFont = False
          Frame.Typ = []
          StretchMode = smActualHeight
          Memo.UTF8W = (
            '[LineasAlbaranSku."CODIGO_ART_ALBCLIN"]')
        end
        object LinSkuV: TfrxMemoView
          AllowVectorExport = True
          Left = 105.000000
          Top = 0.000000
          Width = 112.000000
          Height = 31.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaTop
          GapX = 6
          GapY = 7
          WordWrap = True
          ParentFont = False
          Frame.Typ = []
          StretchMode = smActualHeight
          Memo.UTF8W = (
            '[LineasAlbaranSku."CODIGO_UNIDAD_ALBCLIN"]')
        end
        object LinRefV: TfrxMemoView
          AllowVectorExport = True
          Left = 217.000000
          Top = 0.000000
          Width = 68.000000
          Height = 31.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaTop
          GapX = 6
          GapY = 7
          WordWrap = True
          ParentFont = False
          Frame.Typ = []
          StretchMode = smActualHeight
          Memo.UTF8W = (
            '[LineasAlbaranSku."REF_PRV_ALBCLIN"]')
        end
        object LinDescV: TfrxMemoView
          AllowVectorExport = True
          Left = 285.000000
          Top = 0.000000
          Width = 180.000000
          Height = 31.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaTop
          GapX = 6
          GapY = 7
          WordWrap = True
          ParentFont = False
          Frame.Typ = []
          StretchMode = smActualHeight
          Memo.UTF8W = (
            '[LineasAlbaranSku."DESCRIPCION_ARTICULO_ALBCLIN"][IIF((<LineasAlba' +
              'ranSku."LOTE_ALBCLIN"> <> '''') and ((<Albaran."MODALIDAD_ALBC"> <> ' +
              '''REAGP'') or (<LineasAlbaranSku."LOTE_ALBCLIN"> <> <Albaran."LOTE_C' +
              'AMPO_DOC">)), Chr(13) + Chr(10) + ''Lote  '' + <LineasAlbaranSku."LO' +
              'TE_ALBCLIN">, '''')][IIF(<LineasAlbaranSku."FECHA_CADUCIDAD_ALBCLIN"' +
              '> > 0, Chr(13) + Chr(10) + ''Caducidad  '' + FormatDateTime(''dd/mm/y' +
              'yyy'', <LineasAlbaranSku."FECHA_CADUCIDAD_ALBCLIN">), '''')]')
        end
        object LinCantV: TfrxMemoView
          AllowVectorExport = True
          Left = 465.000000
          Top = 0.000000
          Width = 68.000000
          Height = 31.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haRight
          VAlign = vaTop
          GapX = 6
          GapY = 7
          WordWrap = True
          ParentFont = False
          Frame.Typ = []
          StretchMode = smActualHeight
          Memo.UTF8W = (
            '[FormatFloat(''0.######'', <LineasAlbaranSku."CANTIDAD_ALBCLIN">)] [' +
              'LineasAlbaranSku."TIPO_CANTIDAD_ARTICULO_ALBCLIN"]')
        end
        object LinPrecV: TfrxMemoView
          AllowVectorExport = True
          Left = 533.000000
          Top = 0.000000
          Width = 70.000000
          Height = 31.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haRight
          VAlign = vaTop
          GapX = 6
          GapY = 7
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          StretchMode = smMaxHeight
          Memo.UTF8W = (
            '[FormatFloat(''#,##0.00'', <LineasAlbaranSku."PRECIO_COMPRA_SIVA_ART' +
              'ICULO_ALBCLIN">)]')
        end
        object LinTotV: TfrxMemoView
          AllowVectorExport = True
          Left = 603.000000
          Top = 0.000000
          Width = 83.000000
          Height = 31.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -11
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haRight
          VAlign = vaTop
          GapX = 6
          GapY = 7
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          StretchMode = smMaxHeight
          Memo.UTF8W = (
            '[FormatFloat(''#,##0.00'', <LineasAlbaranSku."TOTAL_ALBCLIN">)]')
        end
      end
      object ReportSummaryTotalesFiscales: TfrxReportSummary
        Frame.Typ = []
        Top = 400.000000
        Height = 162.000000
        Width = 686.000000
        OnBeforePrint = 'TotalesCompraAntesDeImprimir'
        object MemoFormaPagoDocumento: TfrxMemoView
          AllowVectorExport = True
          Left = 0.000000
          Top = 16.000000
          Width = 318.000000
          Height = 32.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 8
          GapY = 2
          WordWrap = True
          ParentFont = False
          Fill.BackColor = 16316147
          Frame.Typ = []
          AllowExpressions = False
        end
        object MemoTotalesFiscales: TfrxMemoView
          AllowVectorExport = True
          Left = 0.000000
          Top = 52.000000
          Width = 318.000000
          Height = 98.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 7363911
          Font.Height = -10
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaTop
          GapX = 0
          GapY = 2
          WordWrap = True
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            'DESGLOSE DE IVA Y RECARGO[IIF((<Albaran."TOTAL_BASEI_IVAN_ALBC"> <' +
              '> 0) or (<Albaran."TOTAL_IVAN_ALBC"> <> 0) or (<Albaran."TOTAL_REN' +
              '_ALBC"> <> 0), Chr(13) + Chr(10) + ''General '' + FormatFloat(''0.##''' +
              ', <Albaran."PORCENTAJE_IVAN_ALBC">) + '' %   Base '' + FormatFloat(''' +
              '#,##0.00'', <Albaran."TOTAL_BASEI_IVAN_ALBC">) + '' '#8364'   IVA '' + Form' +
              'atFloat(''#,##0.00'', <Albaran."TOTAL_IVAN_ALBC">) + '' '#8364''' + IIF(<Alb' +
              'aran."TOTAL_REN_ALBC"> <> 0, ''   RE '' + FormatFloat(''0.##'', <Albar' +
              'an."PORCENTAJE_REN_ALBC">) + '' %  '' + FormatFloat(''#,##0.00'', <Alb' +
              'aran."TOTAL_REN_ALBC">) + '' '#8364''', ''''), '''')][IIF((<Albaran."TOTAL_BAS' +
              'EI_IVAR_ALBC"> <> 0) or (<Albaran."TOTAL_IVAR_ALBC"> <> 0) or (<Al' +
              'baran."TOTAL_RER_ALBC"> <> 0), Chr(13) + Chr(10) + ''Reducido '' + F' +
              'ormatFloat(''0.##'', <Albaran."PORCENTAJE_IVAR_ALBC">) + '' %   Base ' +
              ''' + FormatFloat(''#,##0.00'', <Albaran."TOTAL_BASEI_IVAR_ALBC">) + ''' +
              ' '#8364'   IVA '' + FormatFloat(''#,##0.00'', <Albaran."TOTAL_IVAR_ALBC">) ' +
              '+ '' '#8364''' + IIF(<Albaran."TOTAL_RER_ALBC"> <> 0, ''   RE '' + FormatFlo' +
              'at(''0.##'', <Albaran."PORCENTAJE_RER_ALBC">) + '' %  '' + FormatFloat' +
              '(''#,##0.00'', <Albaran."TOTAL_RER_ALBC">) + '' '#8364''', ''''), '''')][IIF((<A' +
              'lbaran."TOTAL_BASEI_IVAS_ALBC"> <> 0) or (<Albaran."TOTAL_IVAS_ALB' +
              'C"> <> 0) or (<Albaran."TOTAL_RES_ALBC"> <> 0), Chr(13) + Chr(10) ' +
              '+ ''Superreducido '' + FormatFloat(''0.##'', <Albaran."PORCENTAJE_IVAS' +
              '_ALBC">) + '' %   Base '' + FormatFloat(''#,##0.00'', <Albaran."TOTAL_' +
              'BASEI_IVAS_ALBC">) + '' '#8364'   IVA '' + FormatFloat(''#,##0.00'', <Albara' +
              'n."TOTAL_IVAS_ALBC">) + '' '#8364''' + IIF(<Albaran."TOTAL_RES_ALBC"> <> 0' +
              ', ''   RE '' + FormatFloat(''0.##'', <Albaran."PORCENTAJE_RES_ALBC">) ' +
              '+ '' %  '' + FormatFloat(''#,##0.00'', <Albaran."TOTAL_RES_ALBC">) + ''' +
              ' '#8364''', ''''), '''')][IIF((<Albaran."TOTAL_BASEI_IVAE_ALBC"> <> 0) or (<A' +
              'lbaran."TOTAL_IVAE_ALBC"> <> 0) or (<Albaran."TOTAL_REE_ALBC"> <> ' +
              '0), Chr(13) + Chr(10) + ''Exento '' + FormatFloat(''0.##'', <Albaran."' +
              'PORCENTAJE_IVAE_ALBC">) + '' %   Base '' + FormatFloat(''#,##0.00'', <' +
              'Albaran."TOTAL_BASEI_IVAE_ALBC">) + '' '#8364'   IVA '' + FormatFloat(''#,#' +
              '#0.00'', <Albaran."TOTAL_IVAE_ALBC">) + '' '#8364''' + IIF(<Albaran."TOTAL_' +
              'REE_ALBC"> <> 0, ''   RE '' + FormatFloat(''0.##'', <Albaran."PORCENTA' +
              'JE_REE_ALBC">) + '' %  '' + FormatFloat(''#,##0.00'', <Albaran."TOTAL_' +
              'REE_ALBC">) + '' '#8364''', ''''), '''')]')
        end
        object MemoTotBaseLblV: TfrxMemoView
          AllowVectorExport = True
          Left = 349.000000
          Top = 20.000000
          Width = 222.000000
          Height = 24.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            'Base imponible')
        end
        object MemoTotBaseV: TfrxMemoView
          AllowVectorExport = True
          Left = 571.000000
          Top = 20.000000
          Width = 115.000000
          Height = 24.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haRight
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[FormatFloat(''#,##0.00'', <Albaran."TOTAL_BASES_ALBC">)] '#8364)
        end
        object MemoTotIvaLblV: TfrxMemoView
          AllowVectorExport = True
          Left = 349.000000
          Top = 44.000000
          Width = 222.000000
          Height = 24.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[IIF(<Albaran."MODALIDAD_ALBC"> = ''REAGP'', ''Compensaci'#243'n REAGP  '' ' +
              '+ FormatFloat(''0.##'', <Albaran."PORCENTAJE_COMPENSACION_ALBC">) + ' +
              ''' %'', ''Total impuestos'')]')
        end
        object MemoTotIvaV: TfrxMemoView
          AllowVectorExport = True
          Left = 571.000000
          Top = 44.000000
          Width = 115.000000
          Height = 24.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haRight
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[FormatFloat(''#,##0.00'', IIF(<Albaran."MODALIDAD_ALBC"> = ''REAGP'',' +
              ' <Albaran."TOTAL_COMPENSACION_ALBC">, <Albaran."TOTAL_IMPUESTOS_AL' +
              'BC">))] '#8364)
        end
        object MemoTotalesAgrarios: TfrxMemoView
          AllowVectorExport = True
          Left = 349.000000
          Top = 68.000000
          Width = 222.000000
          Height = 24.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 6
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 16316147
          Frame.Typ = []
          Memo.UTF8W = (
            'Retenci'#243'n IRPF  [FormatFloat(''0.##'', <Albaran."PORCENTAJE_RETENCIO' +
              'N_ALBC">)] %')
        end
        object MemoImporteRetencion: TfrxMemoView
          AllowVectorExport = True
          Left = 571.000000
          Top = 68.000000
          Width = 115.000000
          Height = 24.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haRight
          VAlign = vaCenter
          GapX = 6
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 16316147
          Frame.Typ = []
          Memo.UTF8W = (
            '[FormatFloat(''#,##0.00'', -<Albaran."TOTAL_RETENCION_ALBC">)] '#8364)
        end
        object MemoDescuento: TfrxMemoView
          AllowVectorExport = True
          Left = 349.000000
          Top = 92.000000
          Width = 222.000000
          Height = 24.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Visible = False
          Memo.UTF8W = (
            'Descuento financiero')
        end
        object MemoImporteDescuento: TfrxMemoView
          AllowVectorExport = True
          Left = 571.000000
          Top = 92.000000
          Width = 115.000000
          Height = 24.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haRight
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Visible = False
          Memo.UTF8W = (
            '[FormatFloat(''#,##0.00'', -<Albaran."TOTAL_DTO_FINANCIERO_ALBC_PRIN' +
              'T">)] '#8364)
        end
        object FondoTotal: TfrxMemoView
          AllowVectorExport = True
          Left = 349.000000
          Top = 101.000000
          Width = 337.000000
          Height = 38.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Fill.BackColor = 16052200
          Frame.Typ = [ftTop]
          Frame.Color = 14669515
          AllowExpressions = False
        end
        object EtiquetaTotal: TfrxMemoView
          AllowVectorExport = True
          Left = 361.000000
          Top = 101.000000
          Width = 142.000000
          Height = 38.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -12
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haLeft
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            'TOTAL A PAGAR')
        end
        object MemoTotLiqV: TfrxMemoView
          AllowVectorExport = True
          Left = 503.000000
          Top = 101.000000
          Width = 173.000000
          Height = 38.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 4205588
          Font.Height = -23
          Font.Name = 'Segoe UI'
          Font.Style = [fsBold]
          HAlign = haRight
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = []
          Memo.UTF8W = (
            '[FormatFloat(''#,##0.00'', <Albaran."TOTAL_LIQUIDO_ALBC">)] '#8364)
        end
      end
      object PageFooter1: TfrxPageFooter
        Frame.Typ = []
        Top = 1100.000000
        Height = 23.000000
        Width = 686.000000
        object MemoPaginaV: TfrxMemoView
          AllowVectorExport = True
          Left = 0.000000
          Top = 2.000000
          Width = 686.000000
          Height = 21.000000
          Font.Charset = DEFAULT_CHARSET
          Font.Color = 7363911
          Font.Height = -10
          Font.Name = 'Segoe UI'
          Font.Style = []
          HAlign = haRight
          VAlign = vaCenter
          GapX = 0
          GapY = 2
          WordWrap = False
          ParentFont = False
          Frame.Typ = [ftTop]
          Frame.Color = 14669515
          Memo.UTF8W = (
            'P'#225'gina [Page#] de [TotalPages#]')
        end
      end
    end
  end
end
