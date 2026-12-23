inherited dmAlbaranesCompra: TdmAlbaranesCompra
  Height = 480
  Width = 626
  PixelsPerInch = 120
  inherited unqryTablaG: TUniQuery
    Connection = dmConn.conUni
    SQLDelete.Strings = (
      'DELETE FROM fza_albaranes_compra'
      'WHERE'
      '  NUMERO_ALBC = :Old_NUMERO_ALBC'
      '  AND SERIE_ALBC = :Old_SERIE_ALBC')
    SQL.Strings = (
      'SELECT V.*'
      '  FROM vi_albaranes_compra V'
      ' ORDER BY V.INSTANTE_MOVIMIENTO_ALBC DESC, V.NUMERO_ALBC DESC')
    AfterOpen = unqryTablaGAfterOpen
    AfterInsert = unqryTablaGAfterInsert
    BeforePost = unqryTablaGBeforePost
    AfterPost = unqryTablaGAfterPost
    BeforeDelete = unqryTablaGBeforeDelete
    Left = 48
    Top = 24
  end
  object unqryAlbaranesCompraLineas: TUniQuery
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT * FROM fza_albaranes_compra_lineas'
      ' WHERE NUMERO_ALBC_ALBCLIN = :NUMERO_ALBC'
      '   AND SERIE_ALBC_ALBCLIN  = :SERIE_ALBC'
      ' ORDER BY LINEA_ALBCLIN')
    MasterFields = 'NUMERO_ALBC;SERIE_ALBC'
    DetailFields = 'NUMERO_ALBC_ALBCLIN;SERIE_ALBC_ALBCLIN'
    AfterOpen = unqryAlbaranesCompraLineasAfterOpen
    AfterInsert = unqryAlbaranesCompraLineasAfterInsert
    BeforePost = unqryAlbaranesCompraLineasBeforePost
    AfterPost = unqryAlbaranesCompraLineasAfterPost
    AfterDelete = unqryAlbaranesCompraLineasAfterDelete
    Left = 520
    Top = 8
    ParamData = <
      item
        DataType = ftWideString
        Name = 'NUMERO_ALBC'
        ParamType = ptInput
        Value = nil
      end
      item
        DataType = ftWideString
        Name = 'SERIE_ALBC'
        ParamType = ptInput
        Value = nil
      end>
  end
  object dsAlbaranesCompraLineas: TDataSource
    DataSet = unqryAlbaranesCompraLineas
    Left = 520
    Top = 72
  end
  object unqryMovimientosProveedor: TUniQuery
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT M.NUMERO_MOV, M.FECHA_MOV, M.LINEA_MOV, '
      '       M.CODIGO_ALM_MOV, '
      '       A.NOMBRE_ALM_ALM AS NOMBRE_ALMACEN_ORIGEN, '
      '       M.CODIGO_ART_MOV, M.CODIGO_UNIDAD_MOV, '
      '       LEFT(COALESCE(M.DESCRIPCION_ARTICULO_MOV, '
      '                     ART.DESCRIPCION_ART), 100) '
      '         AS DESCRIPCION_ARTICULO_MOV, '
      '       M.TIPO_MOV, M.CANTIDAD_MOV, '
      '       M.PRECIO_COSTE_UNITARIO_MOV, '
      '       M.PRECIO_MEDIO_MOV, M.TOTAL_COSTE_MOV '
      '  FROM fza_movimientos_almacen M '
      '  LEFT JOIN fza_almacenes A '
      '    ON A.CODIGO_ALM_ALM = M.CODIGO_ALM_MOV '
      '  LEFT JOIN fza_articulos ART '
      '    ON ART.CODIGO_ART_ART = M.CODIGO_ART_MOV '
      ' WHERE M.SERIE_DOC_MOV = :SERIE_ALBC '
      '   AND M.NUMERO_DOC_MOV = :NUMERO_ALBC '
      '   AND M.TIPO_DOC_MOV = '#39'AC'#39' '
      ' ORDER BY M.LINEA_MOV')
    MasterFields = 'NUMERO_ALBC;SERIE_ALBC'
    ReadOnly = True
    Left = 520
    Top = 136
    ParamData = <
      item
        DataType = ftString
        Name = 'NUMERO_ALBC'
        ParamType = ptInput
        Value = nil
      end
      item
        DataType = ftString
        Name = 'SERIE_ALBC'
        ParamType = ptInput
        Value = nil
      end>
  end
  object dsMovimientosProveedor: TDataSource
    DataSet = unqryMovimientosProveedor
    Left = 520
    Top = 200
  end
  object unqryAgricultoresAlbc: TUniQuery
    Left = 392
    Top = 192
  end
  object dsAgricultoresAlbc: TDataSource
    DataSet = unqryAgricultoresAlbc
    Left = 392
    Top = 248
  end
  object unqryCanalesIvaAlbc: TUniQuery
    SQL.Strings = (
      'SELECT I.CODIGO_IVA, G.DESCRIPCION_IVA_IVAGRP'
      'FROM fza_ivas I JOIN vi_ivas_grupos G ON G.IVA_IVAGRP = I.IVA_IVAGRP'
      'WHERE COALESCE(G.ESIVAAGRICOLA_IVA_IVAGRP, ''N'') <> ''S'''
      'ORDER BY G.DESCRIPCION_IVA_IVAGRP, I.CODIGO_IVA')
    Left = 320
    Top = 192
  end
  object dsCanalesIvaAlbc: TDataSource
    DataSet = unqryCanalesIvaAlbc
    Left = 320
    Top = 248
  end
  object unqryEmpDataAlbc: TUniQuery
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT * FROM fza_empresas')
    Left = 48
    Top = 192
  end
  object unqryPrvDataAlbc: TUniQuery
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT * FROM fza_proveedores ORDER BY CODIGO_PRV_PRV')
    Left = 48
    Top = 248
  end
  object dsPrvDataAlbc: TDataSource
    DataSet = unqryPrvDataAlbc
    Left = 112
    Top = 248
  end
  object unqryArtDataLinAlbc: TUniQuery
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT * FROM fza_articulos')
    Left = 48
    Top = 304
  end
  object unqrySkusAlbc: TUniQuery
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT CODIGO_UNIDAD_SKU, CODIGO_ART_SKU '
      '  FROM fza_articulos_skus '
      ' WHERE CODIGO_UNIDAD_SKU = :pSKU')
    Left = 48
    Top = 360
    ParamData = <
      item
        DataType = ftString
        Name = 'pSKU'
        ParamType = ptInput
        Value = nil
      end>
  end
  object unstrdprcGetContadorAlbc: TUniStoredProc
    StoredProcName = 'PRC_GET_NEXT_CONT_FACT_SERIE'
    Connection = dmConn.conUni
    Left = 256
    Top = 24
  end
  object unqryDefArticuloAlbc: TUniQuery
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT DISTINCT NOMBRE_ATRIBUTO, ORDEN_VISUAL_ATRIBUTO '
      '  FROM vi_atributos_nombres '
      ' WHERE CODIGO_ART_PADRE_ARTVIN = :ARTICULO '
      ' ORDER BY ORDEN_VISUAL_ATRIBUTO')
    Left = 256
    Top = 96
    ParamData = <
      item
        DataType = ftString
        Name = 'ARTICULO'
        ParamType = ptInput
        Value = nil
      end>
  end
  object unqryTemporadasAlbc: TUniQuery
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT ID_PV_ARTPROP, PV'
      '  FROM fza_propiedades_valores'
      ' WHERE ID_PROP_PV = '#39'TEMPORADA'#39
      '   AND ESACTIVO_PV = '#39'S'#39
      ' ORDER BY ORDEN_PV IS NULL, ORDEN_PV, PV, ID_PV_ARTPROP')
    Left = 256
    Top = 160
  end
  object dsTemporadasAlbc: TDataSource
    DataSet = unqryTemporadasAlbc
    Left = 256
    Top = 216
  end
  object unqryCabAlbcPrint: TUniQuery
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT V.*,'
      '       A.MODALIDAD_ALBC, A.PORCENTAJE_COMPENSACION_ALBC,'
      '       A.TOTAL_COMPENSACION_ALBC,'
      '       A.FECHA_RECOGIDA_ALBC AS FECHA_RECOGIDA_DOC,'
      '       COALESCE(TRIM(A.LOTE_CAMPO_ALBC), '#39#39') AS LOTE_CAMPO_DOC,'
      '       COALESCE((SELECT PAI.NOMBRE FROM vi_paises PAI'
      '         WHERE PAI.COD_ALPHA2_PAI = TRIM(A.PAIS_ORIGEN_ALBC)'
      '         ORDER BY PAI.CODIGO LIMIT 1),'
      '         TRIM(A.PAIS_ORIGEN_ALBC), '#39#39') AS PAIS_ORIGEN_DOC,'
      '       CASE WHEN A.MODALIDAD_ALBC = '#39'REAGP'#39' THEN'
      '         A.RAZON_SOCIAL_PRV_ALBC ELSE V.RAZON_SOCIAL_PRV END AS RAZON_SOCIAL_DOC,'
      '       CASE WHEN A.MODALIDAD_ALBC = '#39'REAGP'#39' THEN'
      '         A.DIRECCION1_PRV_ALBC ELSE V.DIRECCION1_PRV END AS DIRECCION1_DOC,'
      '       CASE WHEN A.MODALIDAD_ALBC = '#39'REAGP'#39' THEN'
      '         A.CODIGO_POSTAL_PRV_ALBC ELSE V.CODIGO_POSTAL_PRV END AS CODIGO_POSTAL_DOC,'
      '       CASE WHEN A.MODALIDAD_ALBC = '#39'REAGP'#39' THEN'
      '         A.POBLACION_PRV_ALBC ELSE V.POBLACION_PRV END AS POBLACION_DOC,'
      '       CASE WHEN A.MODALIDAD_ALBC = '#39'REAGP'#39' THEN'
      '         A.PROVINCIA_PRV_ALBC ELSE V.PROVINCIA_PRV END AS PROVINCIA_DOC,'
      '       CASE WHEN A.MODALIDAD_ALBC = '#39'REAGP'#39' THEN'
      '         A.NIF_PRV_ALBC ELSE V.CIF_PRV END AS CIF_DOC,'
      '       CASE WHEN A.MODALIDAD_ALBC = '#39'REAGP'#39' THEN'
      '         A.MOVIL_PRV_ALBC ELSE V.TELEFONO1_PRV END AS TELEFONO1_DOC,'
      '       COALESCE(NULLIF(TRIM(P.DESCRIPCION_FORMA_PAGO_FP), '#39#39'),'
      '         A.FORMA_PAGO_ALBC) AS FORMA_PAGO_IMPRESION,'
      '       COALESCE(TRIM(A.LOTE_REPOSICION_ALBC), '#39#39') AS LOTE_REPOSICION_ALBC,'
      '       A.TOTAL_BRUTO_ALBC AS TOTAL_BRUTO_ALBC_PRINT,'
      '       A.PORCENTAJE_DTO_COMERCIAL_ALBC AS PORCENTAJE_DTO_COMERCIAL_ALBC_PRINT,'
      '       A.TOTAL_DTO_COMERCIAL_ALBC AS TOTAL_DTO_COMERCIAL_ALBC_PRINT,'
      '       A.PORCENTAJE_DTO_FINANCIERO_ALBC AS PORCENTAJE_DTO_FINANCIERO_ALBC_PRINT,'
      '       A.TOTAL_DTO_FINANCIERO_ALBC AS TOTAL_DTO_FINANCIERO_ALBC_PRINT'
      '  FROM vi_albaranes_compra_cab_print V'
      '  LEFT JOIN fza_albaranes_compra A'
      '    ON A.SERIE_ALBC = V.SERIE_ALBC'
      '   AND A.NUMERO_ALBC = V.NUMERO_ALBC'
      '  LEFT JOIN fza_formas_pago P ON P.CODIGO_FP_FP = A.FORMA_PAGO_ALBC'
      ' WHERE V.SERIE_ALBC = :SERIE_ALBC'
      '   AND V.NUMERO_ALBC = :NUMERO_ALBC')
    Left = 360
    Top = 24
    ParamData = <
      item
        DataType = ftUnknown
        Name = 'SERIE_ALBC'
        Value = nil
      end
      item
        DataType = ftUnknown
        Name = 'NUMERO_ALBC'
        Value = nil
      end>
  end
  object dsCabAlbcPrint: TDataSource
    DataSet = unqryCabAlbcPrint
    Left = 360
    Top = 64
  end
  object fxdsCabAlbc: TfrxDBDataset
    UserName = 'Albaran'
    CloseDataSource = False
    DataSource = dsCabAlbcPrint
    BCDToCurrency = False
    DataSetOptions = []
    Left = 360
    Top = 104
  end
  object unqryLinAlbcPrint: TUniQuery
    Connection = dmConn.conUni
    ReadOnly = True
    Left = 456
    Top = 24
  end
  object dsLinAlbcPrint: TDataSource
    DataSet = unqryLinAlbcPrint
    Left = 456
    Top = 64
  end
  object fxdsLinAlbc: TfrxDBDataset
    UserName = 'LineasAlbaran'
    CloseDataSource = False
    DataSource = dsLinAlbcPrint
    BCDToCurrency = False
    DataSetOptions = []
    Left = 456
    Top = 104
  end
  object unqryGuiasAlbcPrint: TUniQuery
    Connection = dmConn.conUni
    ReadOnly = True
    Left = 552
    Top = 24
  end
  object dsGuiasAlbcPrint: TDataSource
    DataSet = unqryGuiasAlbcPrint
    Left = 552
    Top = 64
  end
  object fxdsGuiasAlbc: TfrxDBDataset
    UserName = 'GuiasTallas'
    CloseDataSource = False
    DataSource = dsGuiasAlbcPrint
    BCDToCurrency = False
    DataSetOptions = []
    Left = 552
    Top = 104
  end
  object unqryLinAlbcSkuPrint: TUniQuery
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT L.*'
      '  FROM fza_albaranes_compra_lineas L'
      ' WHERE L.SERIE_ALBC_ALBCLIN = :SERIE_ALBC'
      '   AND L.NUMERO_ALBC_ALBCLIN = :NUMERO_ALBC'
      ' ORDER BY L.LINEA_ALBCLIN')
    Left = 648
    Top = 24
    ParamData = <
      item
        DataType = ftUnknown
        Name = 'SERIE_ALBC'
        Value = nil
      end
      item
        DataType = ftUnknown
        Name = 'NUMERO_ALBC'
        Value = nil
      end>
  end
  object dsLinAlbcSkuPrint: TDataSource
    DataSet = unqryLinAlbcSkuPrint
    Left = 648
    Top = 64
  end
  object fxdsLinAlbcSku: TfrxDBDataset
    UserName = 'LineasAlbaranSku'
    CloseDataSource = False
    DataSource = dsLinAlbcSkuPrint
    BCDToCurrency = False
    DataSetOptions = []
    Left = 648
    Top = 104
  end
  object unqryFormasPago: TUniQuery
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT * FROM vi_formapago')
    ReadOnly = True
    Left = 648
    Top = 160
  end
  object dsFormasPago: TDataSource
    DataSet = unqryFormasPago
    Left = 648
    Top = 216
  end
  object unqryAlmacenesAlbc: TUniQuery
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT CODIGO_ALM_ALM, NOMBRE_ALM_ALM, CODIGO_EMP_ALM'
      '  FROM fza_almacenes'
      ' WHERE ESACTIVO_ALM = '#39'S'#39
      '   AND COALESCE(TIPO_USO_ALM, '#39#39') NOT IN ('#39'TR'#193'NSITO'#39', '#39'TRANSITO'#39')'
      '   AND (CODIGO_EMP_ALM = :EMPRESA OR ESCOMPARTIDO_ALM = '#39'S'#39')'
      ' ORDER BY COALESCE(ORDEN_ALM, 2147483647), CODIGO_ALM_ALM')
    ReadOnly = True
    Left = 648
    Top = 280
    ParamData = <
      item
        DataType = ftString
        Name = 'EMPRESA'
        ParamType = ptInput
        Value = nil
      end>
  end
  object dsAlmacenesAlbc: TDataSource
    DataSet = unqryAlmacenesAlbc
    Left = 648
    Top = 336
  end
end
