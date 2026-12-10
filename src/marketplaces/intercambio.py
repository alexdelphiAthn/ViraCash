"""Entrega de trabajos y recepción de pedidos por conexión."""

import argparse
import base64
import configparser
from decimal import Decimal
import hashlib
from importlib.metadata import entry_points
import json
import logging
import os
from pathlib import Path
import time
from urllib.parse import quote, urlsplit
from uuid import uuid4

import pymysql
import requests
from canal_api import Reintentar
from configuracion_canal import ajustes, completar_acceso, equivalencias, publicacion, configuracion_publicacion

from pedidos_canal import importar
from productor_catalogo import CONSULTA_FOTOS, CONSULTA_STOCK, CONSULTA_TEXTOS, encolar


class Servicio:
    def __init__(self, perfil):
        self.url = perfil["url"].rstrip("/")
        partes = urlsplit(self.url)
        if partes.scheme != "https" and not (
            partes.scheme == "http" and partes.hostname in ("127.0.0.1", "::1", "localhost")
        ):
            raise ValueError("URL_DE_CANAL_INVALIDA")
        self.cabeceras = {}
        if perfil.get("token_env"):
            self.cabeceras["Authorization"] = "Bearer " + os.environ[perfil["token_env"]]

    def solicitar(self, metodo, ruta, **opciones):
        cabeceras = {**self.cabeceras, **opciones.pop("headers", {})}
        respuesta = requests.request(metodo, self.url + ruta, headers=cabeceras,
                                     timeout=(5, 25), allow_redirects=False, **opciones)
        if not 200 <= respuesta.status_code < 300:
            raise requests.HTTPError(response=respuesta)
        datos = respuesta.json(parse_float=Decimal)
        if not isinstance(datos, dict):
            raise ValueError("RESPUESTA_INVALIDA")
        return datos

    def enviar(self, operacion, clave, datos, identificador, version):
        ruta = "/" + {"ARTICULO": "articulos", "FOTOS": "fotos", "STOCK": "stock"}[operacion]
        respuesta = self.solicitar("PUT", ruta + "/" + quote(clave, safe=""),
                                   headers={"Idempotency-Key": identificador},
                                   json={"version": version, "datos": datos})
        if respuesta.get("aceptado") is not True:
            raise ValueError("ENVIO_NO_CONFIRMADO")

    def recibir(self, desde):
        return self.solicitar("GET", "/pedidos", params={"cursor": desde})


def abrir_servicio(perfil):
    nombre = perfil.get("adaptador", "webservice")
    if nombre == "webservice":
        return Servicio(perfil)
    if nombre == "shopify":
        from canal_shopify import Shopify
        return Shopify(perfil)
    if nombre == "amazon":
        from canal_amazon import Amazon
        return Amazon(perfil)
    if nombre == "aliexpress":
        from canal_aliexpress import AliExpress
        return AliExpress(perfil)
    instalados = list(entry_points(group="viracash.marketplaces", name=nombre))
    if len(instalados) != 1:
        raise ValueError("ADAPTADOR_NO_DISPONIBLE")
    return instalados[0].load()(perfil)


def catalogo(cursor, seleccion, articulo, tarifa):
    cursor.execute("SELECT DESCRIPCION_ART,CODIGO_FAM_ART,ESACTIVO_ART,ESVARIACION_ART FROM fza_articulos "
                   "WHERE CODIGO_ART_ART=%s", (articulo,))
    fila = cursor.fetchone()
    if not fila:
        raise ValueError("ARTICULO_NO_DISPONIBLE")
    nombre, familia, activo, es_variacion = fila
    cursor.execute(CONSULTA_TEXTOS, (seleccion,))
    textos = [dict(idioma=i, titulo=t, descripcion=d) for i, t, d in cursor.fetchall()]
    cursor.execute("""
        SELECT pr.NOMBRE_PROP_PROP,COALESCE(NULLIF(p.VALOR_LIBRE_ARTPROP,''),v.PV),
               p.CODIGO_UNIDAD_ARTPROP FROM fza_articulos_propiedades p
        JOIN fza_propiedades pr ON pr.CODIGO_PROP_ARTPROP=p.CODIGO_PROP_ARTPROP
        LEFT JOIN fza_propiedades_valores v ON v.ID_PV_ARTPROP=p.ID_PV_ARTPROP
        WHERE p.CODIGO_ART_ART=%s ORDER BY 1,2,3
    """, (articulo,))
    atributos = [dict(nombre=n, valor=v, sku=s) for n, v, s in cursor.fetchall()]
    cursor.execute("""
        SELECT s.CODIGO_UNIDAD_SKU,s.ESACTIVO_SKU,av.ID_VA_AV,av.AV
        FROM fza_articulos_skus s LEFT JOIN fza_atributos_sku sa
          ON sa.CODIGO_UNIDAD_SKU_SA=s.CODIGO_UNIDAD_SKU
        LEFT JOIN fza_atributos_valores av ON av.ID_AV=sa.ID_AV_SA
        WHERE s.CODIGO_ART_SKU=%s ORDER BY 1,3,4
    """, (articulo,))
    variantes = {}
    for sku, estado, opcion, valor in cursor.fetchall():
        variante = variantes.setdefault(sku, dict(sku=sku, activa=estado == "S", opciones={}))
        if opcion:
            variante["opciones"][opcion] = valor
    cursor.execute("""
        SELECT CODIGO_UNIDAD_ARTTAR,PRECIO_FINAL_ARTTAR FROM fza_articulos_tarifas
        WHERE CODIGO_ART_ARTTAR=%s AND CODIGO_TAR_ARTTAR=%s AND ESACTIVO_ARTTAR='S'
          AND (FECHA_DESDE_ARTTAR IS NULL OR FECHA_DESDE_ARTTAR<=CURRENT_DATE)
          AND (FECHA_HASTA_ARTTAR IS NULL OR FECHA_HASTA_ARTTAR>=CURRENT_DATE)
        ORDER BY INSTANTE_MODIF DESC,CODIGO_UNICO_ARTTAR DESC
    """, (articulo, tarifa))
    precios = {}
    for sku, precio in cursor.fetchall():
        precios.setdefault(sku or "", precio)
    if not variantes:
        if es_variacion != "N":
            raise ValueError("ARTICULO_SIN_SKU")
        variantes[articulo] = dict(sku=articulo, activa=activo == "S", opciones={})
    for sku, variante in variantes.items():
        precio = precios.get(sku, precios.get(""))
        if precio is None:
            raise ValueError("PRECIO_NO_DISPONIBLE")
        variante["precio"] = str(precio)
    cursor.execute("SELECT ESIMP_INCL_TAR FROM fza_tarifas WHERE CODIGO_TAR_ARTTAR=%s",
                   (tarifa,))
    return dict(articulo=articulo, nombre=nombre, activo=activo == "S", familia=familia,
                tarifa=tarifa, impuestos_incluidos=cursor.fetchone()[0] == "S", textos=textos,
                caracteristicas=atributos, variantes=list(variantes.values()))


def contenido_foto(directorio, nombre):
    base = Path(directorio).resolve()
    ruta = (base / (nombre + ".png")).resolve()
    if ruta.parent != base or Path(nombre).name != nombre or ":" in nombre:
        raise ValueError("NOMBRE_FOTO_INVALIDO")
    try:
        with ruta.open("rb") as archivo:
            datos = archivo.read(20 * 1024 * 1024 + 1)
    except OSError as error:
        raise ValueError("FOTO_NO_DISPONIBLE") from error
    if len(datos) > 20 * 1024 * 1024 or not datos.startswith(b"\x89PNG\r\n\x1a\n"):
        raise ValueError("FOTO_PNG_INVALIDA")
    return dict(mime="image/png", contenido_base64=base64.b64encode(datos).decode("ascii"))


def datos_envio(cursor, conexion, clave, operacion, almacen, tarifa, directorio_fotos=None):
    if operacion == "STOCK":
        cursor.execute("""
            SELECT s.CODIGO_ART_MPSEL FROM fzu_marketplaces_seleccion s
            JOIN fza_articulos a ON a.CODIGO_ART_ART=s.CODIGO_ART_MPSEL
            LEFT JOIN fza_articulos_skus k ON k.CODIGO_ART_SKU=s.CODIGO_ART_MPSEL
            WHERE s.ID_MPCON_MPSEL=%s AND COALESCE(k.CODIGO_UNIDAD_SKU,a.CODIGO_ART_ART)=%s
              AND (k.CODIGO_UNIDAD_SKU IS NOT NULL OR a.ESVARIACION_ART='N')
        """, (conexion, clave))
        fila = cursor.fetchone()
        if not fila:
            cursor.execute("""
                SELECT l.STOCK_MPLEC FROM fzu_marketplaces_lecturas l
                JOIN fzu_marketplaces_seleccion s ON s.ID_MPSEL=l.ID_MPSEL_MPLEC
                  AND s.ID_MPCON_MPSEL=l.ID_MPCON_MPLEC AND s.CODIGO_ART_MPSEL=l.CODIGO_ART_MPLEC
                WHERE l.ID_MPCON_MPLEC=%s
                  AND JSON_CONTAINS_PATH(l.STOCK_MPLEC,'one',CONCAT('$.',JSON_QUOTE(%s)))
            """, (conexion, clave))
            if any(json.loads(historial)[clave] is None for historial, in cursor.fetchall()):
                return dict(sku=clave, cantidad=0)
            raise ValueError("SKU_SIN_SELECCION")
        cursor.execute(CONSULTA_STOCK, (almacen, fila[0]))
        return dict(sku=clave, cantidad=int(dict(cursor.fetchall())[clave]))
    cursor.execute("SELECT ID_MPSEL FROM fzu_marketplaces_seleccion "
                   "WHERE ID_MPCON_MPSEL=%s AND CODIGO_ART_MPSEL=%s", (conexion, clave))
    fila = cursor.fetchone()
    if not fila:
        raise ValueError("ARTICULO_SIN_SELECCION")
    if operacion == "ARTICULO":
        return catalogo(cursor, fila[0], clave, tarifa)
    cursor.execute(CONSULTA_FOTOS, (clave, fila[0]))
    fotos = []
    for sku, nombre, orden, url, _ in cursor.fetchall():
        foto = dict(sku=sku, nombre=nombre, orden=orden)
        if directorio_fotos:
            foto.update(contenido_foto(directorio_fotos, nombre))
        else:
            if urlsplit(url).scheme != "https" or not urlsplit(url).hostname:
                raise ValueError("FOTO_SIN_URL_HTTPS")
            foto["url"] = url
        fotos.append(foto)
    return dict(articulo=clave, fotos=fotos)


def recibir_pagina(bd, servicio, conexion):
    with bd.cursor() as c:
        c.execute("INSERT INTO fzu_marketplaces_cursor VALUES (%s,'') "
                  "ON DUPLICATE KEY UPDATE ID_MPCON_MPCUR=ID_MPCON_MPCUR", (conexion,))
        c.execute("SELECT CURSOR_MPCUR FROM fzu_marketplaces_cursor WHERE ID_MPCON_MPCUR=%s",
                  (conexion,))
        desde = c.fetchone()[0]
        bd.commit()
        pagina = servicio.recibir(desde)
        siguiente = pagina["siguiente"]
        if not isinstance(siguiente, str) or not isinstance(pagina["pedidos"], list):
            raise ValueError("PAGINA_INVALIDA")
        c.execute("SELECT CURSOR_MPCUR FROM fzu_marketplaces_cursor "
                  "WHERE ID_MPCON_MPCUR=%s FOR UPDATE", (conexion,))
        if c.fetchone()[0] == desde:
            for pedido in pagina["pedidos"]:
                externo = pedido["id"]
                if not isinstance(externo, str) or not 1 <= len(externo.encode()) <= 512:
                    raise ValueError("ID_PEDIDO_INVALIDO")
                c.execute("""
                    INSERT INTO fzu_marketplaces_pedidos
                      (ID_MPCON_MPPED,EXTERNO_MPPED,PEDIDO_MPPED) VALUES (%s,%s,%s)
                    ON DUPLICATE KEY UPDATE EXTERNO_MPPED=EXTERNO_MPPED
                """, (conexion, externo, json.dumps(pedido, ensure_ascii=False, default=str)))
                encolar(c, conexion, "PEDIDO", externo)
            c.execute("UPDATE fzu_marketplaces_cursor SET CURSOR_MPCUR=%s "
                      "WHERE ID_MPCON_MPCUR=%s", (siguiente, conexion))
        bd.commit()


def procesar(bd, conexion, perfil, servicio):
    token = uuid4().bytes
    with bd.cursor() as c:
        c.execute("CALL PRU_MARKETPLACES_RECLAMAR(%s,%s,180)", (conexion, token))
        trabajo = c.fetchone()
        bd.commit()
        if not trabajo:
            return None
        id_cola, operacion, clave, version, intentos, _ = trabajo
        resultado, motivo, espera = "HECHO", "", min(3600, 10 * 2 ** min(intentos, 8))
        try:
            clave = clave.decode()
            c.execute("SELECT CODIGO_EMP_MPCON,CODIGO_ALM_MPCON,CODIGO_TAR_MPCON "
                      "FROM fzu_marketplaces_conexiones WHERE ID_MPCON=%s "
                      "AND ESACTIVA_MPCON='S' AND CANAL_MPCON=%s", (conexion, perfil["canal"]))
            destino = c.fetchone()
            if not destino:
                raise ValueError("CONEXION_INACTIVA")
            empresa, almacen, tarifa = destino
            if operacion == "PEDIDO":
                importar(c, conexion, clave, perfil, empresa, almacen, getattr(servicio, "convertir", None))
            else:
                datos = datos_envio(c, conexion, clave, operacion, almacen, tarifa, perfil.get("fotos_real"))
                if perfil.get("adaptador") in ("shopify", "amazon", "aliexpress"):
                    if perfil["adaptador"] == "aliexpress" and operacion == "ARTICULO":
                        datos["fotos"] = datos_envio(c, conexion, clave, "FOTOS", almacen, tarifa)["fotos"]
                        c.execute(CONSULTA_STOCK, (almacen, clave))
                        datos["stock"] = {sku:int(n) for sku,n in c.fetchall()}
                    if operacion == "FOTOS" and perfil["adaptador"] != "shopify":
                        c.execute(CONSULTA_STOCK, (almacen, clave))
                        datos["skus"] = [sku for sku, _ in c.fetchall()]
                    if operacion == "STOCK":
                        c.execute("""SELECT CODIGO_ART_MPLEC FROM fzu_marketplaces_lecturas
                            JOIN fzu_marketplaces_seleccion ON ID_MPSEL=ID_MPSEL_MPLEC AND
                              ID_MPCON_MPSEL=ID_MPCON_MPLEC AND CODIGO_ART_MPSEL=CODIGO_ART_MPLEC
                            WHERE ID_MPCON_MPLEC=%s AND JSON_CONTAINS_PATH(STOCK_MPLEC,'one',
                              CONCAT('$.',JSON_QUOTE(%s))) ORDER BY
                              (JSON_TYPE(JSON_EXTRACT(STOCK_MPLEC,CONCAT('$.',JSON_QUOTE(%s))))='NULL')
                            LIMIT 1""", (conexion, clave, clave))
                        propietario = c.fetchone()
                        if propietario:
                            datos["articulo"] = propietario[0]
                    if "iva_configurado" in perfil and datos.get("articulo"):
                        articulo = datos["articulo"]
                        datos["categoria_canal"], datos["campos_canal"] = equivalencias(c, conexion, articulo)
                        datos["publicacion_canal"] = configuracion_publicacion(perfil, publicacion(c, conexion, articulo),
                            servicio.mapa.get("articulos", {}).get(articulo, {}))
                bd.commit()
                identificador = hashlib.sha256(
                    json.dumps([conexion, id_cola, version]).encode()).hexdigest()
                servicio.enviar(operacion, clave, datos, identificador, version)
        except Reintentar as error:
            resultado, motivo = "REINTENTO", str(error)
        except requests.HTTPError as error:
            estado = error.response.status_code
            resultado = "REINTENTO" if estado in (408, 429) or estado >= 500 else "ERROR"
            motivo = f"HTTP_{estado}"
            reintento = error.response.headers.get("Retry-After", "")
            if reintento.isdigit():
                espera = min(86400, max(espera, int(reintento)))
        except requests.RequestException:
            resultado, motivo = "REINTENTO", "CONEXION_INTERRUMPIDA"
        except pymysql.MySQLError as error:
            codigo = error.args[0]
            transitorio = codigo in (1040, 1205, 1213, 2002, 2003, 2006, 2013)
            resultado = "REINTENTO" if transitorio else "ERROR"
            motivo = f"MARIADB_{codigo}"
        except (KeyError, ValueError, TypeError, ArithmeticError) as error:
            resultado = "ERROR"
            motivo = str(error) if isinstance(error, ValueError) and str(error).isidentifier() else "DATOS_INVALIDOS"
        if resultado != "HECHO":
            bd.rollback()
        c.execute("CALL PRU_MARKETPLACES_FINALIZAR(%s,%s,%s,%s,%s)",
                  (id_cola, token, resultado, espera, motivo))
        aceptado = c.fetchone()[0]
        if aceptado:
            bd.commit()
        else:
            bd.rollback()
        return aceptado and resultado == "HECHO"


def ciclo(archivo, perfiles):
    correcto = True
    with pymysql.connect(read_default_file=archivo, charset="utf8mb4") as bd:
        with bd.cursor() as c:
            c.execute("SELECT ID_MPCON,CANAL_MPCON FROM fzu_marketplaces_conexiones "
                      "WHERE ESACTIVA_MPCON='S'")
            conexiones = c.fetchall()
            bd.commit()
        for conexion, canal in conexiones:
            if perfiles is not None and str(conexion) not in perfiles:
                continue
            if perfiles is None and canal not in ("shopify", "amazon", "aliexpress"):
                continue
            try:
                with bd.cursor() as c:
                    perfil = ajustes(c, conexion, perfiles[str(conexion)] if perfiles is not None else {"canal": canal, "adaptador": canal})
                    bd.commit()
                if perfil["canal"] != canal:
                    raise ValueError("Perfil asignado a otro canal")
                completar_acceso(perfil, conexion, archivo)
                servicio = abrir_servicio(perfil)
                try:
                    recibir_pagina(bd, servicio, conexion)
                except (requests.RequestException, Reintentar, ValueError, KeyError, TypeError, pymysql.MySQLError):
                    bd.rollback()
                    correcto = False
                    logging.error("No se pudo recibir la página de pedidos de %s", conexion)
                for _ in range(100):
                    entregado = procesar(bd, conexion, perfil, servicio)
                    if entregado is None:
                        break
                    correcto = correcto and bool(entregado)
            except (ValueError, KeyError, OSError, ImportError, pymysql.MySQLError):
                bd.rollback()
                correcto = False
                logging.error("No se pudo procesar la conexión %s", conexion)
    return correcto


if __name__ == "__main__":
    programa = argparse.ArgumentParser(description=__doc__)
    programa.add_argument("--conexion", required=True)
    programa.add_argument("--perfiles")
    programa.add_argument("--intervalo", type=int, default=0)
    opciones = programa.parse_args()
    perfiles = configparser.ConfigParser(interpolation=None)
    if (not Path(opciones.conexion).is_file() or (opciones.perfiles and not perfiles.read(opciones.perfiles, encoding="utf-8-sig"))
            or opciones.intervalo < 0):
        programa.error("Revise los archivos de configuración y el intervalo")
    while True:
        try:
            correcto = ciclo(opciones.conexion, perfiles if opciones.perfiles else None)
        except pymysql.OperationalError as error:
            correcto = False
            logging.error("Base de datos inaccesible (%s)", error.args[0])
        if not opciones.intervalo:
            raise SystemExit(0 if correcto else 1)
        time.sleep(opciones.intervalo)
