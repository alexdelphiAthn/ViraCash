inherited dmEfectosCompra: TdmEfectosCompra
  PixelsPerInch = 120
  inherited unqryTablaG: TUniQuery
    SQLDelete.Strings = (
      'DELETE FROM `fza_efectos_compra`'
      'WHERE'
      '  `SERIE_FACC_EFEC` = :`Old_SERIE_FACC_EFEC`'
      '  AND `NUMERO_FACC_EFEC` = :`Old_NUMERO_FACC_EFEC`'
      '  AND `NUMERO_EFEC` = :`Old_NUMERO_EFEC`')
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT F.*, CONCAT_WS('' - '', F.CODIGO_EMP_EFEC,'
      '  NULLIF(TRIM(E.RAZON_SOCIAL_EMP), '''')) AS EMPRESA_EFEC'
      'FROM vi_efectos_compra F'
      'LEFT JOIN fza_empresas E ON E.CODIGO_EMP_EMP = F.CODIGO_EMP_EFEC'
      'ORDER BY FECHA_VENCIMIENTO_EFEC, SERIE_FACC_EFEC,'
      '         NUMERO_FACC_EFEC, NUMERO_EFEC')
    BeforeDelete = unqryTablaGBeforeDelete
    Left = 24
  end
end
