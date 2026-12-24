inherited dmTarifas: TdmTarifas
  Width = 400
  PixelsPerInch = 120
  inherited unqryTablaG: TUniQuery
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT *  '
      '  FROM vi_tarifas'
      '')
    AfterInsert = unqryTablaGAfterInsert
    AfterPost = unqryTablaGAfterPost
    BeforeDelete = unqryTablaGBeforeDelete
    AfterDelete = unqryTablaGAfterDelete
  end
  inherited unqryPerfiles: TUniQuery
    SQL.Strings = (
      'select *'
      'from fza_usuarios_perfiles'
      'where (KEY_USUPER = '#39'dmFamilias'#39' '
      'OR KEY_USUPER='#39'frmMtoFamilias'#39')')
  end
  object unstrdprcContador: TUniStoredProc
    StoredProcName = 'PRC_GET_NEXT_CONT'
    SQL.Strings = (
      
        'CALL PRC_GET_NEXT_CONT(:pTipoDoc, :pUSUARIO_MODIF, @pcont); SELE' +
        'CT CAST(@pcont AS SIGNED) AS '#39'@pcont'#39)
    Connection = dmConn.conUni
    Left = 8
    Top = 84
    ParamData = <
      item
        DataType = ftString
        Name = 'pTipoDoc'
        ParamType = ptInput
        Size = 2
        Value = nil
      end
      item
        DataType = ftString
        Name = 'pUSUARIO_MODIF'
        ParamType = ptInput
        Size = 100
        Value = nil
      end
      item
        DataType = ftInteger
        Name = 'pcont'
        ParamType = ptOutput
        Value = nil
      end>
    CommandStoredProcName = 'PRC_GET_NEXT_CONT'
  end
  object unqryArticulosTarifas: TUniQuery
    SQLInsert.Strings = (
      'INSERT INTO fza_articulos_tarifas ('
      '  CODIGO_ART_ARTTAR,'
      '  CODIGO_UNICO_ARTTAR,'
      '  CODIGO_UNIDAD_ARTTAR,'
      '  CODIGO_TAR_ARTTAR,'
      '  ESACTIVO_ARTTAR,'
      '  PRECIO_SALIDA_ARTTAR,'
      '  PRECIO_FINAL_ARTTAR,'
      '  PRECIO_DTO_ARTTAR,'
      '  PORCENTAJE_DTO_ARTTAR,'
      '  FECHA_DESDE_ARTTAR,'
      '  FECHA_HASTA_ARTTAR,'
      '  PRECIO_COSTE_ARTTAR,'
      '  FECHA_ULT_COMPRA_ARTTAR,'
      '  CODIGO_PRV_ARTTAR,'
      '  INSTANTE_MODIF,'
      '  INSTANTE_ALTA,'
      '  USUARIO_ALTA,'
      '  USUARIO_MODIF)'
      'VALUES ('
      '  :CODIGO_ART_ARTTAR,'
      '  :CODIGO_UNICO_ARTTAR,'
      '  :CODIGO_UNIDAD_ARTTAR,'
      '  :CODIGO_TAR_ARTTAR,'
      '  :ESACTIVO_ARTTAR,'
      '  :PRECIO_SALIDA_ARTTAR,'
      '  :PRECIO_FINAL_ARTTAR,'
      '  :PRECIO_DTO_ARTTAR,'
      '  :PORCENTAJE_DTO_ARTTAR,'
      '  :FECHA_DESDE_ARTTAR,'
      '  :FECHA_HASTA_ARTTAR,'
      '  :PRECIO_COSTE_ARTTAR,'
      '  :FECHA_ULT_COMPRA_ARTTAR,'
      '  :CODIGO_PRV_ARTTAR,'
      '  :INSTANTE_MODIF,'
      '  :INSTANTE_ALTA,'
      '  :USUARIO_ALTA,'
      '  :USUARIO_MODIF)')
    SQLDelete.Strings = (
      'DELETE FROM fza_articulos_tarifas'
      'WHERE'
      '  CODIGO_UNICO_ARTTAR = :Old_CODIGO_UNICO_ARTTAR')
    SQLUpdate.Strings = (
      'UPDATE fza_articulos_tarifas SET'
      '  CODIGO_ART_ARTTAR = :CODIGO_ART_ARTTAR,'
      '  CODIGO_UNICO_ARTTAR = :CODIGO_UNICO_ARTTAR,'
      '  CODIGO_UNIDAD_ARTTAR = :CODIGO_UNIDAD_ARTTAR,'
      '  CODIGO_TAR_ARTTAR = :CODIGO_TAR_ARTTAR,'
      '  ESACTIVO_ARTTAR = :ESACTIVO_ARTTAR,'
      '  PRECIO_SALIDA_ARTTAR = :PRECIO_SALIDA_ARTTAR,'
      '  PRECIO_FINAL_ARTTAR = :PRECIO_FINAL_ARTTAR,'
      '  PRECIO_DTO_ARTTAR = :PRECIO_DTO_ARTTAR,'
      '  PORCENTAJE_DTO_ARTTAR = :PORCENTAJE_DTO_ARTTAR,'
      '  FECHA_DESDE_ARTTAR = :FECHA_DESDE_ARTTAR,'
      '  FECHA_HASTA_ARTTAR = :FECHA_HASTA_ARTTAR,'
      '  PRECIO_COSTE_NETO_ARTTAR = IF(PRECIO_COSTE_ARTTAR <=> '
      '    :PRECIO_COSTE_ARTTAR, PRECIO_COSTE_NETO_ARTTAR, NULL),'
      '  PRECIO_COSTE_ARTTAR = :PRECIO_COSTE_ARTTAR,'
      '  FECHA_ULT_COMPRA_ARTTAR = :FECHA_ULT_COMPRA_ARTTAR,'
      '  CODIGO_PRV_ARTTAR = :CODIGO_PRV_ARTTAR,'
      '  INSTANTE_MODIF = :INSTANTE_MODIF,'
      '  INSTANTE_ALTA = :INSTANTE_ALTA,'
      '  USUARIO_ALTA = :USUARIO_ALTA,'
      '  USUARIO_MODIF = :USUARIO_MODIF'
      'WHERE CODIGO_UNICO_ARTTAR = :Old_CODIGO_UNICO_ARTTAR')
    SQLLock.Strings = (
      'SELECT'
      '  CODIGO_ART_ARTTAR,'
      '  CODIGO_UNICO_ARTTAR,'
      '  CODIGO_UNIDAD_ARTTAR,'
      '  CODIGO_TAR_ARTTAR,'
      '  ESACTIVO_ARTTAR,'
      '  PRECIO_SALIDA_ARTTAR,'
      '  PRECIO_FINAL_ARTTAR,'
      '  PRECIO_DTO_ARTTAR,'
      '  PORCENTAJE_DTO_ARTTAR,'
      '  FECHA_DESDE_ARTTAR,'
      '  FECHA_HASTA_ARTTAR,'
      '  PRECIO_COSTE_ARTTAR,'
      '  FECHA_ULT_COMPRA_ARTTAR,'
      '  CODIGO_PRV_ARTTAR,'
      '  INSTANTE_MODIF,'
      '  INSTANTE_ALTA,'
      '  USUARIO_ALTA,'
      '  USUARIO_MODIF'
      'FROM fza_articulos_tarifas'
      'WHERE CODIGO_UNICO_ARTTAR = :Old_CODIGO_UNICO_ARTTAR'
      'FOR UPDATE')
    SQLRefresh.Strings = (
      'SELECT'
      '  CODIGO_ART_ARTTAR,'
      '  CODIGO_UNICO_ARTTAR,'
      '  CODIGO_UNIDAD_ARTTAR,'
      '  CODIGO_TAR_ARTTAR,'
      '  ESACTIVO_ARTTAR,'
      '  PRECIO_SALIDA_ARTTAR,'
      '  PRECIO_FINAL_ARTTAR,'
      '  PRECIO_DTO_ARTTAR,'
      '  PORCENTAJE_DTO_ARTTAR,'
      '  FECHA_DESDE_ARTTAR,'
      '  FECHA_HASTA_ARTTAR,'
      '  PRECIO_COSTE_ARTTAR,'
      '  FECHA_ULT_COMPRA_ARTTAR,'
      '  CODIGO_PRV_ARTTAR,'
      '  INSTANTE_MODIF,'
      '  INSTANTE_ALTA,'
      '  USUARIO_ALTA,'
      '  USUARIO_MODIF,'
      '  NOMBRE_TAR_TAR,'
      '  CODIGO_UNICO_TARIFA_SKU,'
      '  CODIGO_UNICO_TARIFA_PADRE,'
      '  ORIGEN_PRECIO,'
      '  PORCENTAJE_MARGEN_ARTTAR,'
      '  VALOR_MULTIPLO_AJUSTE_ARTTAR,'
      '  VALOR_MENOS_AJUSTE_ARTTAR,'
      '  PORCENTAJE_MARGEN_EFECTIVO,'
      '  VALOR_MULTIPLO_AJUSTE_EFECTIVO,'
      '  VALOR_MENOS_AJUSTE_EFECTIVO,'
      '  ESIMP_INCL_TAR,'
      '  DESCRIPCION_ART,'
      '  TIPO_CANTIDAD_ART,'
      '  ESVARIACION_ART,'
      '  TIPO_IVA_ARTICULO,'
      '  TIENE_SKU,'
      '  ESACTIVO_SKU,'
      '  DESCRIPCION_SKU,'
      '  CODIGO_PRV_PRV,'
      '  RAZON_SOCIAL_PRV,'
      '  PRECIO_ULT_COMPRA,'
      '  FECHA_VALIDEZ,'
      '  CODIGO_FAM_ART,'
      '  DESCRIPCION_FAM,'
      '  NUM_ATRIBUTOS_REQ'
      'FROM vi_articulos_tarifas_mto'
      'WHERE CODIGO_UNICO_ARTTAR = :CODIGO_UNICO_ARTTAR')
    SQLRecCount.Strings = (
      'SELECT COUNT(*) FROM fza_articulos_tarifas')
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT *  '
      '  FROM vi_articulos_tarifas_mto'
      '')
    MasterSource = frmMtoTarifas.dsTablaG
    MasterFields = 'CODIGO_TAR_ARTTAR'
    DetailFields = 'CODIGO_TAR_ARTTAR'
    BeforeInsert = unqryTablaGBeforeInsert
    AfterInsert = unqryTablaGAfterInsert
    BeforePost = unqryArticulosTarifasBeforePost
    AfterPost = unqryArticulosTarifasAfterPost
    BeforeDelete = unqryArticulosTarifasBeforeDelete
    AfterDelete = unqryArticulosTarifasAfterDelete
    Left = 200
    Top = 24
    ParamData = <
      item
        DataType = ftWideString
        Name = 'CODIGO_TAR_ARTTAR'
        ParamType = ptInput
        Value = '0'
      end>
  end
  object dsArticulosTarifas: TDataSource
    DataSet = unqryArticulosTarifas
    Left = 200
    Top = 80
  end
end
