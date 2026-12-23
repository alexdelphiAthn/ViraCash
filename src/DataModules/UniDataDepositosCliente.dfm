inherited dmDepositosCliente: TdmDepositosCliente
  inherited unqryTablaG: TUniQuery
    ReadOnly = True
    SQLRecCount.Strings = (
      'SELECT COUNT(*) FROM fza_depositos_cliente'
      'WHERE CODIGO_EMP_DEP = :EMPRESA'
      'AND CODIGO_ALM_DEP = :ALMACEN'
      'AND CODIGO_CAJA_DEP = :CAJA')
    Connection = dmConn.conUni
    SQL.Strings = (
      'SELECT D.*, C.RAZON_SOCIAL_CLI AS NOMBRE_CLIENTE,'
      ' CONCAT_WS('' - '', D.CODIGO_ALM_DEP, A.NOMBRE_ALM_ALM) AS TIENDA,'
      ' CASE WHEN D.ESTADO_DEP = ''PENDIENTE'' THEN GREATEST(0,'
      ' COALESCE(D.PRECIO_VENTA_DEP, 0) *'
      ' COALESCE(D.CANTIDAD_PENDIENTE_DEP, 1) -'
      ' COALESCE(D.IMPORTE_ANTICIPO_DEP, 0)) ELSE 0 END AS PENDIENTE'
      'FROM fza_depositos_cliente D'
      'LEFT JOIN fza_clientes C ON C.CODIGO_CLI_CLI = D.CODIGO_CLI_DEP'
      'LEFT JOIN fza_almacenes A ON A.CODIGO_ALM_ALM = D.CODIGO_ALM_DEP'
      'WHERE CODIGO_EMP_DEP = :EMPRESA'
      'AND CODIGO_ALM_DEP = :ALMACEN'
      'AND CODIGO_CAJA_DEP = :CAJA'
      'ORDER BY FECHA_CREACION_DEP DESC'
      '')
    Active = False
    BeforeOpen = unqryTablaGBeforeOpen
    Left = 24
  end
end
