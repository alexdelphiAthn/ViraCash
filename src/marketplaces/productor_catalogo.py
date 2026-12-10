"""Reconciliación del catálogo de ViraCash con la cola de canales de venta."""

import argparse
import hashlib
import json
import logging
from pathlib import Path
import time

import pymysql
from configuracion_canal import disponible, filas_equivalencias, publicacion


CONSULTAS_FICHA = (
    "SELECT * FROM fza_articulos WHERE CODIGO_ART_ART=%s",
    """SELECT f.CODIGO_FAM_FAM,f.NOMBRE_FAM_FAM,f.CODIGO_PADRE_FAM,
              f.DESCRIPCION_FAM,f.ESACTIVO_FAM FROM fza_articulos a
       JOIN fza_articulos_familias f ON f.CODIGO_FAM_FAM=a.CODIGO_FAM_ART
       WHERE a.CODIGO_ART_ART=%s""",
    "SELECT * FROM fza_articulos_skus WHERE CODIGO_ART_SKU=%s",
    """SELECT b.* FROM fza_codigos_barras b JOIN fza_articulos_skus s
       ON s.CODIGO_UNIDAD_SKU=b.CODIGO_UNIDAD_CB WHERE s.CODIGO_ART_SKU=%s""",
    """SELECT p.*, v.PV, v.DESCRIPCION_PV, pr.NOMBRE_PROP_PROP
       FROM fza_articulos_propiedades p
       LEFT JOIN fza_propiedades pr ON pr.CODIGO_PROP_ARTPROP=p.CODIGO_PROP_ARTPROP
       LEFT JOIN fza_propiedades_valores v ON v.ID_PV_ARTPROP=p.ID_PV_ARTPROP
       WHERE p.CODIGO_ART_ART=%s""",
    """SELECT s.CODIGO_UNIDAD_SKU, v.*, b.NOMBRE_ATB, b.HEX_ATB,
              g.NOMBRE_VA, g.ORDEN_VA
       FROM fza_articulos_skus s JOIN fza_atributos_sku sa
         ON sa.CODIGO_UNIDAD_SKU_SA=s.CODIGO_UNIDAD_SKU
       JOIN fza_atributos_valores v ON v.ID_AV=sa.ID_AV_SA
       LEFT JOIN fza_articulos_atributos_basicos a
         ON a.CODIGO_ART_AAB=s.CODIGO_ART_SKU AND a.ID_AV_AAB=v.ID_AV
       LEFT JOIN fza_atributos_basicos b ON b.ID_ATB=COALESCE(a.ID_ATB_AAB,v.ID_ATB_AV)
       LEFT JOIN fza_variaciones_atributos g
         ON g.ID_VAR_VA=s.CODIGO_VAR_SKU AND g.ID_ATB_VA=v.ID_VA_AV
       WHERE s.CODIGO_ART_SKU=%s""",
)

CONSULTA_PRECIOS = """
    SELECT t.* FROM fza_articulos_tarifas t
    WHERE t.CODIGO_ART_ARTTAR=%s AND t.CODIGO_TAR_ARTTAR=%s
      AND t.ESACTIVO_ARTTAR='S'
      AND (t.FECHA_DESDE_ARTTAR IS NULL OR t.FECHA_DESDE_ARTTAR<=CURRENT_DATE)
      AND (t.FECHA_HASTA_ARTTAR IS NULL OR t.FECHA_HASTA_ARTTAR>=CURRENT_DATE)
"""

CONSULTA_STOCK = """
    SELECT COALESCE(s.CODIGO_UNIDAD_SKU,a.CODIGO_ART_ART), CASE
      WHEN a.ESACTIVO_ART='S' AND COALESCE(s.ESACTIVO_SKU,'S')='S'
      THEN FLOOR(GREATEST(COALESCE(SUM(st.CANTIDAD_STK),0),0)) ELSE 0 END
    FROM fza_articulos a LEFT JOIN fza_articulos_skus s ON s.CODIGO_ART_SKU=a.CODIGO_ART_ART
    LEFT JOIN fza_articulos_stockactual st
      ON st.CODIGO_UNIDAD_STK=COALESCE(s.CODIGO_UNIDAD_SKU,a.CODIGO_ART_ART)
      AND st.CODIGO_ALM_STK=%s
    WHERE a.CODIGO_ART_ART=%s
      AND (s.CODIGO_UNIDAD_SKU IS NOT NULL OR a.ESVARIACION_ART='N')
    GROUP BY a.CODIGO_ART_ART,s.CODIGO_UNIDAD_SKU,a.ESACTIVO_ART,s.ESACTIVO_SKU
"""


def actualizar_huella(huella, filas):
    # El orden físico del SELECT no define el orden comercial. El orden de
    # foto y variante forma parte de sus respectivas filas.
    representaciones = sorted(json.dumps(fila, default=str, ensure_ascii=False)
                              for fila in filas)
    huella.update(json.dumps(representaciones, ensure_ascii=False).encode())


def encolar(cursor, conexion, operacion, clave):
    cursor.execute("CALL PRU_MARKETPLACES_ENCOLAR(%s,%s,%s,5)",
                   (conexion, operacion, clave))


CONSULTA_TEXTOS = """
    SELECT IDIOMA_MPTXT,TITULO_MPTXT,DESCRIPCION_MPTXT FROM fzu_marketplaces_textos
    WHERE ID_MPSEL_MPTXT=%s ORDER BY IDIOMA_MPTXT
"""

CONSULTA_FOTOS = """
    SELECT f.SKU_MPFOT,f.NOMBRE_MPFOT,f.ORDEN_MPFOT,f.URL_MPFOT,o.INSTANTE_MODIF
    FROM fzu_marketplaces_fotos f JOIN fza_articulos_fotos o
      ON o.CODIGO_ART_FOT=%s AND COALESCE(o.CODIGO_UNIDAD_FOT,'')=f.SKU_MPFOT
      AND o.NOMBRE_FOT_FOT=f.NOMBRE_MPFOT
    WHERE f.ID_MPSEL_MPFOT=%s AND f.ENVIAR_MPFOT='S'
    ORDER BY f.ORDEN_MPFOT,f.ID_MPFOT
"""


def reconciliar(cursor, seleccion):
    # Serializa la comparación entre productores. Las lecturas ordinarias
    # posteriores comparten una instantánea en REPEATABLE READ.
    cursor.execute("""
        SELECT c.ID_MPCON, s.CODIGO_ART_MPSEL, c.CODIGO_EMP_MPCON,
               c.CODIGO_ALM_MPCON, c.CODIGO_TAR_MPCON
        FROM fzu_marketplaces_seleccion s JOIN fzu_marketplaces_conexiones c
          ON c.ID_MPCON=s.ID_MPCON_MPSEL
        WHERE s.ID_MPSEL=%s AND c.ESACTIVA_MPCON='S' FOR UPDATE
    """, (seleccion,))
    destino = cursor.fetchone()
    if destino is None:
        return
    conexion, articulo, empresa, almacen, tarifa = destino
    cursor.execute("""
        SELECT 1 FROM fza_almacenes
        WHERE CODIGO_ALM_ALM=%s AND CODIGO_EMP_ALM=%s AND ESACTIVO_ALM='S'
          AND ESFISICO_ALM='S' AND TIPO_USO_ALM='ESTANDAR'
    """, (almacen, empresa))
    if not cursor.fetchone():
        raise ValueError(f"Almacén físico activo no disponible en la conexión {conexion}")
    cursor.execute("""
        SELECT ARTICULO_MPLEC,FOTOS_MPLEC,STOCK_MPLEC,ID_MPSEL_MPLEC
        FROM fzu_marketplaces_lecturas
        WHERE ID_MPCON_MPLEC=%s AND CODIGO_ART_MPLEC=%s
    """, (conexion, articulo))
    anterior = cursor.fetchone()
    nueva = anterior is None or anterior[3] != seleccion
    ficha = hashlib.sha256()
    dest_modificado = False
    if disponible(cursor):
        categorias, propiedades = filas_equivalencias(cursor, conexion, articulo)
        actualizar_huella(ficha, categorias + propiedades)
        datos_publicacion = publicacion(cursor, conexion, articulo)
        if datos_publicacion:
            actualizar_huella(ficha, [datos_publicacion])
        cursor.execute("""SELECT c.MONEDA_MPCON,c.IDIOMA_MPCON,s.PUBLICACION_MPSH,
            z.VENDEDOR_MPAZ,z.MERCADO_MPAZ,z.TIPO_PRODUCTO_MPAZ,a.FLETE_MPAE,a.SERVICIO_MPAE,
            a.PREPARACION_MPAE,a.DEDUCCION_MPAE FROM fzu_marketplaces_conexiones c
            LEFT JOIN fzu_marketplaces_shopify s ON s.ID_MPCON_MPSH=c.ID_MPCON
            LEFT JOIN fzu_marketplaces_amazon z ON z.ID_MPCON_MPAZ=c.ID_MPCON
            LEFT JOIN fzu_marketplaces_aliexpress a ON a.ID_MPCON_MPAE=c.ID_MPCON
            WHERE c.ID_MPCON=%s""", (conexion,))
        actualizar_huella(ficha, cursor.fetchall())
        cursor.execute("""SELECT c.CANAL_MPCON,c.CODIGO_ALM_MPCON,s.TIENDA_MPSH,s.UBICACION_MPSH,
            z.REGION_MPAZ,z.MERCADO_MPAZ,z.VENDEDOR_MPAZ FROM fzu_marketplaces_conexiones c
            LEFT JOIN fzu_marketplaces_shopify s ON s.ID_MPCON_MPSH=c.ID_MPCON
            LEFT JOIN fzu_marketplaces_amazon z ON z.ID_MPCON_MPAZ=c.ID_MPCON
            WHERE c.ID_MPCON=%s""", (conexion,))
        identidad = hashlib.sha256()
        actualizar_huella(identidad, cursor.fetchall())
        cursor.execute("""SELECT DESTINO_MPLEC FROM fzu_marketplaces_lecturas
            WHERE ID_MPCON_MPLEC=%s AND CODIGO_ART_MPLEC=%s""",(conexion,articulo))
        previa = cursor.fetchone()
        dest_modificado = not previa or previa[0] != identidad.digest()
        ficha.update(identidad.digest())
    for consulta in CONSULTAS_FICHA:
        cursor.execute(consulta, (articulo,))
        filas = cursor.fetchall()
        if consulta == CONSULTAS_FICHA[0] and not filas and nueva:
            raise ValueError(f"El artículo de la selección {seleccion} no existe")
        actualizar_huella(ficha, filas)
    cursor.execute("""
        SELECT t.*, (t.FECHA_DESDE_DTO_TAR IS NULL OR t.FECHA_DESDE_DTO_TAR<=CURRENT_DATE)
                AND (t.FECHA_HASTA_DTO_TAR IS NULL OR t.FECHA_HASTA_DTO_TAR>=CURRENT_DATE)
        FROM fza_tarifas t WHERE t.CODIGO_TAR_ARTTAR=%s AND t.ESACTIVO_ARTTAR='S'
    """, (tarifa,))
    tarifa_activa = cursor.fetchall()
    if not tarifa_activa:
        raise ValueError(f"Tarifa activa no disponible en la conexión {conexion}")
    actualizar_huella(ficha, tarifa_activa)
    cursor.execute("""
        SELECT e.GRUPO_ZONA_IVA_EMP, i.PORCENTAJE_NORMAL_IVA,
               i.PORCENTAJE_REDUCIDO_IVA, i.PORCENTAJE_SUPERREDUCIDO_IVA,
               i.PORCENTAJE_EXENTO_IVA FROM fza_empresas e LEFT JOIN fza_ivas i
          ON i.IVA_IVAGRP=e.GRUPO_ZONA_IVA_EMP AND i.FECHA_DESDE_IVA<=CURRENT_DATE
          AND (i.FECHA_HASTA_IVA IS NULL OR i.FECHA_HASTA_IVA>=CURRENT_DATE)
        WHERE e.CODIGO_EMP_EMP=%s ORDER BY i.FECHA_DESDE_IVA DESC,i.CODIGO_IVA DESC LIMIT 1
    """, (empresa,))
    actualizar_huella(ficha, cursor.fetchall())
    cursor.execute(CONSULTA_PRECIOS, (articulo, tarifa))
    actualizar_huella(ficha, cursor.fetchall())
    cursor.execute(CONSULTA_TEXTOS, (seleccion,))
    actualizar_huella(ficha, cursor.fetchall())
    fotos = hashlib.sha256()
    cursor.execute("""
        INSERT INTO fzu_marketplaces_fotos
          (ID_MPSEL_MPFOT,SKU_MPFOT,NOMBRE_MPFOT,ORDEN_MPFOT)
        SELECT %s,COALESCE(CODIGO_UNIDAD_FOT,''),NOMBRE_FOT_FOT,ORDEN_FOT
        FROM fza_articulos_fotos WHERE CODIGO_ART_FOT=%s
        ON DUPLICATE KEY UPDATE ID_MPFOT=ID_MPFOT
    """, (seleccion, articulo))
    cursor.execute(CONSULTA_FOTOS, (articulo, seleccion))
    actualizar_huella(fotos, cursor.fetchall())
    cursor.execute(CONSULTA_STOCK, (almacen, articulo))
    stock = {sku: int(cantidad) for sku, cantidad in cursor.fetchall()}
    anterior_stock = json.loads(anterior[2]) if anterior else {}
    # Conservar la relación de un SKU retirado permite al consumidor enviar
    # cero después de que haya desaparecido de la tabla de variantes.
    if not nueva:
        for retirado in anterior_stock.keys() - stock.keys():
            stock[retirado] = None
    if nueva or ficha.digest() != anterior[0]:
        encolar(cursor, conexion, "ARTICULO", articulo)
    if nueva or dest_modificado or fotos.digest() != anterior[1]:
        encolar(cursor, conexion, "FOTOS", articulo)
    for sku in sorted(stock.keys() | anterior_stock.keys()):
        if nueva or dest_modificado or stock.get(sku) != anterior_stock.get(sku):
            encolar(cursor, conexion, "STOCK", sku)
    if (nueva or ficha.digest() != anterior[0] or fotos.digest() != anterior[1]
            or stock != anterior_stock):
        cursor.execute("""
            INSERT INTO fzu_marketplaces_lecturas
              (ID_MPCON_MPLEC,CODIGO_ART_MPLEC,ARTICULO_MPLEC,FOTOS_MPLEC,
               STOCK_MPLEC,ID_MPSEL_MPLEC) VALUES (%s,%s,%s,%s,%s,%s)
            ON DUPLICATE KEY UPDATE ARTICULO_MPLEC=VALUES(ARTICULO_MPLEC),
              FOTOS_MPLEC=VALUES(FOTOS_MPLEC),STOCK_MPLEC=VALUES(STOCK_MPLEC),
              ID_MPSEL_MPLEC=VALUES(ID_MPSEL_MPLEC)
        """, (conexion, articulo, ficha.digest(), fotos.digest(),
              json.dumps(stock), seleccion))
    if dest_modificado:
        cursor.execute("""UPDATE fzu_marketplaces_lecturas SET DESTINO_MPLEC=%s
            WHERE ID_MPCON_MPLEC=%s AND CODIGO_ART_MPLEC=%s""",(identidad.digest(),conexion,articulo))


def ciclo(archivo):
    errores = 0
    with pymysql.connect(read_default_file=archivo, charset="utf8mb4",
                         autocommit=False, connect_timeout=10,
                         init_command="SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ") as bd:
        with bd.cursor() as cursor:
            cursor.execute("""
                SELECT s.ID_MPSEL FROM fzu_marketplaces_seleccion s
                JOIN fzu_marketplaces_conexiones c ON c.ID_MPCON=s.ID_MPCON_MPSEL
                WHERE c.ESACTIVA_MPCON='S' ORDER BY s.ID_MPSEL
            """)
            selecciones = cursor.fetchall()
            bd.commit()
            for (seleccion,) in selecciones:
                try:
                    reconciliar(cursor, seleccion)
                    bd.commit()
                except (ValueError, pymysql.MySQLError):
                    bd.rollback()
                    errores += 1
                    logging.exception("Incidencia en la selección %s", seleccion)
    return errores


def principal():
    programa = argparse.ArgumentParser(description=__doc__)
    programa.add_argument("--conexion", required=True, help="Archivo MariaDB con sección [client]")
    programa.add_argument("--intervalo", type=int, default=0,
                          help="Segundos entre ciclos. Cero ejecuta un solo ciclo.")
    opciones = programa.parse_args()
    if not Path(opciones.conexion).is_file():
        programa.error("El archivo de conexión no existe")
    if opciones.intervalo < 0:
        programa.error("El intervalo debe ser mayor o igual que cero")
    while True:
        try:
            errores = ciclo(opciones.conexion)
        except pymysql.MySQLError:
            logging.exception("No se pudo completar el ciclo")
            errores = 1
        if not opciones.intervalo:
            return int(bool(errores))
        time.sleep(opciones.intervalo)


if __name__ == "__main__":
    raise SystemExit(principal())
