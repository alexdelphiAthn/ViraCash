"""Importación transaccional de pedidos del contrato de canales de venta."""

from datetime import datetime
from decimal import Decimal
import json


def importe(valor):
    cantidad = Decimal(str(valor))
    if not cantidad.is_finite() or cantidad < 0:
        raise ValueError("IMPORTE_INVALIDO")
    return cantidad


def importar(cursor, conexion, externo, perfil, empresa, almacen, convertir=None):
    cursor.execute("""
        SELECT PEDIDO_MPPED,NUMERO_MPPED FROM fzu_marketplaces_pedidos
        WHERE ID_MPCON_MPPED=%s AND EXTERNO_MPPED=%s FOR UPDATE
    """, (conexion, externo))
    entrada = cursor.fetchone()
    if entrada is None:
        raise ValueError("PEDIDO_NO_RECIBIDO")
    if entrada[1] is not None:
        return
    pedido = json.loads(entrada[0], parse_float=Decimal)
    if convertir and "origen" in pedido:
        pedido = dict(convertir(pedido["origen"]), id=externo, origen=pedido["origen"])
        cursor.execute("""UPDATE fzu_marketplaces_pedidos SET PEDIDO_MPPED=%s
            WHERE ID_MPCON_MPPED=%s AND EXTERNO_MPPED=%s""",
            (json.dumps(pedido, ensure_ascii=False, default=str), conexion, externo))
    elif pedido.get("incidencia"):
        raise ValueError(pedido["incidencia"])
    if pedido["moneda"] != perfil["moneda"]:
        raise ValueError("MONEDA_DISTINTA")
    fecha = datetime.fromisoformat(pedido["fecha"]).date()
    lineas = list(pedido["lineas"])
    if not lineas:
        raise ValueError("PEDIDO_SIN_LINEAS")
    portes = pedido.get("portes")
    if portes and (importe(portes["total"]) or importe(portes["base"])):
        lineas.append(dict(portes, sku=perfil["sku_portes"], cantidad=1,
                           descripcion="Gastos de envío"))
    base = importe(pedido["base"])
    total = importe(pedido["total"])
    if (sum(importe(linea["base"]) for linea in lineas) != base or
            sum(importe(linea["total"]) for linea in lineas) != total):
        raise ValueError("TOTALES_NO_CUADRAN")
    serie = perfil["serie"]
    cliente = perfil["cliente"]
    cursor.execute("SELECT 1 FROM fza_clientes WHERE CODIGO_CLI_CLI=%s", (cliente,))
    if not cursor.fetchone():
        raise ValueError("CLIENTE_NO_CONFIGURADO")
    cursor.execute("CALL PRC_GET_NEXT_CONTADOR('PE',%s,%s,'CANALES',@numero)",
                   (empresa, serie))
    cursor.execute("SELECT @numero")
    numero = cursor.fetchone()[0]
    comprador = pedido["cliente"]
    envio = pedido.get("envio", comprador)
    cursor.execute("""
        INSERT INTO fza_pedidos
          (NUMERO_PED,SERIE_PED,FECHA_PED,ESTADO_PED,CODIGO_EMP_PED,CODIGO_ALM_PED,
           CODIGO_CLI_PED,RAZON_SOCIAL_CLIENTE_FISCAL_PED,EMAIL_CLIENTE_PED,
           DIRECCION1_CLIENTE_FISCAL_PED,POBLACION_CLIENTE_FISCAL_PED,
           CODIGO_POSTAL_CLIENTE_FISCAL_PED,NOMBRE_CLI_ENVIO_PED,
           DIRECCION1_CLIENTE_ENVIO_PED,POBLACION_CLIENTE_ENVIO_PED,
           CODIGO_POSTAL_CLIENTE_ENVIO_PED,TOTAL_BASES_PED,TOTAL_IMPUESTOS_PED,
           TOTAL_LIQUIDO_PED,CONTADOR_LINEAS_PED,INSTANTE_ALTA,USUARIO_ALTA,USUARIO_MODIF)
        VALUES (%s,%s,%s,'IMPORTADO',%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,
                %s,%s,%s,%s,NOW(),'CANALES','CANALES')
    """, (numero, serie, fecha, empresa, almacen, cliente, comprador["nombre"],
          comprador.get("email"), comprador.get("direccion"), comprador.get("poblacion"),
          comprador.get("cp"), envio["nombre"], envio.get("direccion"),
          envio.get("poblacion"), envio.get("cp"), base, total-base, total,
          f"{len(lineas)*10:08d}"))
    for indice, linea in enumerate(lineas, 1):
        cantidad = importe(linea["cantidad"])
        if not cantidad:
            raise ValueError("CANTIDAD_NULA")
        cursor.execute("""
            SELECT a.CODIGO_ART_ART,a.TIPO_IVA_ART FROM fza_articulos a
            LEFT JOIN fza_articulos_skus s ON a.CODIGO_ART_ART=s.CODIGO_ART_SKU
            WHERE COALESCE(s.CODIGO_UNIDAD_SKU,a.CODIGO_ART_ART)=%s
              AND (s.CODIGO_UNIDAD_SKU IS NOT NULL OR a.ESVARIACION_ART='N')
        """, (linea["sku"],))
        articulo = cursor.fetchone()
        if not articulo:
            raise ValueError("SKU_DESCONOCIDO")
        neto, bruto = importe(linea["base"]), importe(linea["total"])
        if bruto < neto or (not neto and bruto):
            raise ValueError("IMPUESTO_INVALIDO")
        iva = (bruto-neto)*100/neto if neto else 0
        tipo_local = articulo[1]
        regla = perfil.get("iva_configurado", {}).get(linea["sku"])
        if regla:
            iva, tipo_local = regla
            if abs(neto * (1 + iva/100) - bruto) > Decimal("0.01"):
                raise ValueError("IVA_NO_COINCIDE_CON_CANAL")
        cursor.execute("""
            INSERT INTO fza_pedidos_lineas
              (NUMERO_PED_PEDLIN,SERIE_PED_PEDLIN,LINEA_PEDLIN,CODIGO_ART_PEDLIN,
               CODIGO_UNIDAD_PEDLIN,DESCRIPCION_ARTICULO_PEDLIN,CANTIDAD_PEDLIN,
               CANTIDAD_PENDIENTE_PEDLIN,ESENTREGADA_PEDLIN,CODIGO_ALMACEN_PEDLIN,
               TIPO_IVA_ARTICULO_PEDLIN,PORCENTAJE_IVA_PEDLIN,
               PRECIO_VENTA_SIVA_ARTICULO_PEDLIN,PRECIO_VENTA_CIVA_ARTICULO_PEDLIN,
               TOTAL_PEDLIN,INSTANTE_ALTA,USUARIO_ALTA,USUARIO_MODIF)
            VALUES (%s,%s,%s,%s,%s,%s,%s,%s,'N',%s,%s,%s,%s,%s,%s,NOW(),'CANALES','CANALES')
        """, (numero, serie, f"{indice*10:04d}", articulo[0], linea["sku"],
              linea["descripcion"], cantidad, cantidad, almacen, tipo_local, iva,
              neto/cantidad, bruto/cantidad, neto))
    cursor.execute("""
        UPDATE fzu_marketplaces_pedidos SET SERIE_MPPED=%s,NUMERO_MPPED=%s
        WHERE ID_MPCON_MPPED=%s AND EXTERNO_MPPED=%s
    """, (serie, numero, conexion, externo))
