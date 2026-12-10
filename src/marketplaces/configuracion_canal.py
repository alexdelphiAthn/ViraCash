"""Lectura de los ajustes publicados por Consultoría, con ámbito de conexión."""

import json
import re
from decimal import Decimal
from pathlib import Path


def disponible(c):
    c.execute("""SELECT 1 FROM information_schema.tables WHERE table_schema=DATABASE()
                 AND table_name='fzu_marketplaces_iva'""")
    return c.fetchone() is not None


def ajustes(c, conexion, perfil):
    nuevo = dict(perfil)
    if not disponible(c):
        return nuevo
    c.execute(
        """SELECT CLIENTE_MPCON,SERIE_MPCON,MONEDA_MPCON,IDIOMA_MPCON,
                 PEDIDOS_DESDE_MPCON,SKU_PORTES_MPCON FROM fzu_marketplaces_conexiones
                 WHERE ID_MPCON=%s""",
        (conexion,),
    )

    def aplicar(claves, valores):
        if valores:
            nuevo.update(
                {k: v for k, v in zip(claves.split(), valores) if v is not None and v != ""}
            )

    aplicar("cliente serie moneda idioma pedidos_desde sku_portes", c.fetchone())
    nombre = nuevo.get("adaptador", nuevo["canal"])
    fila = None
    if nombre == "shopify":
        c.execute(
            """SELECT UBICACION_MPSH,PUBLICACION_MPSH,TIENDA_MPSH FROM fzu_marketplaces_shopify
                     WHERE ID_MPCON_MPSH=%s""",
            (conexion,),
        )
        fila = c.fetchone()
        aplicar("ubicacion publicacion tienda", fila)
    elif nombre == "amazon":
        c.execute(
            """SELECT VENDEDOR_MPAZ,MERCADO_MPAZ,TIPO_PRODUCTO_MPAZ,REGION_MPAZ,CLIENT_ID_MPAZ
                     FROM fzu_marketplaces_amazon WHERE ID_MPCON_MPAZ=%s""",
            (conexion,),
        )
        fila = c.fetchone()
        aplicar("vendedor mercado tipo_producto region client_id", fila)
    elif nombre == "aliexpress":
        c.execute(
            """SELECT FLETE_MPAE,SERVICIO_MPAE,PREPARACION_MPAE,DEDUCCION_MPAE,APP_KEY_MPAE
                     FROM fzu_marketplaces_aliexpress WHERE ID_MPCON_MPAE=%s""",
            (conexion,),
        )
        fila = c.fetchone()
        if fila:
            aplicar("app_key", fila[-1:])
            nuevo["logistica"] = dict(
                zip(
                    (
                        "freight_template_id",
                        "service_policy_id",
                        "shipping_lead_time",
                        "inventory_deduction_strategy",
                    ),
                    fila,
                )
            )
    if fila and nombre in ("shopify", "amazon", "aliexpress"):
        nuevo["adaptador"] = nombre
    c.execute(
        """SELECT SKU_MPIVA,PORCENTAJE_MPIVA,TIPO_MPIVA FROM fzu_marketplaces_iva
                 WHERE ID_MPCON_MPIVA=%s""",
        (conexion,),
    )
    nuevo["iva_configurado"] = {sku: (Decimal(p), tipo) for sku, p, tipo in c.fetchall()}
    return nuevo


def completar_acceso(perfil, conexion, archivo):
    """Solo direcciones oficiales y nombres de secretos de esta conexión en modo de escritorio."""
    adaptador = perfil.get("adaptador")
    prefijo = f"VIRACASH_CANAL_{conexion}_"
    if adaptador == "shopify" and "url" not in perfil:
        tienda = perfil.get("tienda", "")
        if not re.fullmatch(r"[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?", tienda):
            raise ValueError("TIENDA_SHOPIFY_INVALIDA")
        perfil["url"] = f"https://{tienda}.myshopify.com/admin/api/2026-04/graphql.json"
    elif adaptador == "amazon":
        if "url" not in perfil:
            region = perfil["region"]
            if region not in ("eu", "na", "fe"):
                raise ValueError("REGION_AMAZON_INVALIDA")
            perfil["url"] = f"https://sellingpartnerapi-{region}.amazon.com"
        if perfil.get("client_id") and not perfil.get("token_env"):
            perfil.setdefault("refresh_token_env", prefijo + "REFRESH_TOKEN")
            perfil.setdefault("client_secret_env", prefijo + "CLIENT_SECRET")
    elif adaptador == "aliexpress":
        perfil.setdefault("url", "https://eco.taobao.com/router/rest")
        perfil.setdefault("secret_env", prefijo + "SECRET")
        ini = Path(archivo).resolve()
        perfil.setdefault(
            "registro", str(ini.with_name(f"{ini.stem}-aliexpress-{conexion}.sqlite"))
        )
    if adaptador in ("shopify", "amazon", "aliexpress") and not perfil.get("refresh_token_env"):
        perfil.setdefault("token_env", prefijo + "TOKEN")


def filas_equivalencias(c, conexion, articulo):
    c.execute(
        """SELECT d.CODIGO_MPDES FROM fzu_marketplaces_categorias m
        JOIN fzu_marketplaces_destinos d ON d.ID_MPDES=m.ID_MPDES_MPCAT
        JOIN fza_articulos a ON a.CODIGO_FAM_ART=m.CODIGO_FAM_MPCAT
        WHERE d.ID_MPCON_MPDES=%s AND a.CODIGO_ART_ART=%s AND d.TIPO_MPDES='CATEGORIA'
        ORDER BY d.ID_MPDES""",
        (conexion, articulo),
    )
    categorias = c.fetchall()
    c.execute(
        """SELECT DISTINCT p.NOMBRE_PROP_PROP,d.CODIGO_MPDES FROM fzu_marketplaces_caracteristicas m
        JOIN fzu_marketplaces_destinos d ON d.ID_MPDES=m.ID_MPDES_MPCAR
        JOIN fza_propiedades p ON p.CODIGO_PROP_ARTPROP=m.CODIGO_PROP_MPCAR
        JOIN fza_articulos_propiedades a ON a.CODIGO_PROP_ARTPROP=p.CODIGO_PROP_ARTPROP
        WHERE d.ID_MPCON_MPDES=%s AND a.CODIGO_ART_ART=%s AND d.TIPO_MPDES='CARACTERISTICA'
        ORDER BY p.NOMBRE_PROP_PROP,d.CODIGO_MPDES""",
        (conexion, articulo),
    )
    propiedades = c.fetchall()
    return categorias, propiedades


def equivalencias(c, conexion, articulo):
    categorias, propiedades = filas_equivalencias(c, conexion, articulo)
    campos = dict(propiedades)
    if (
        len(categorias) > 1
        or len(campos) != len(propiedades)
        or len(set(campos.values())) != len(campos)
    ):
        raise ValueError("EQUIVALENCIA_AMBIGUA")
    return (categorias[0][0] if categorias else None), campos


def publicacion(c, conexion, articulo):
    c.execute(
        """SELECT EXTERNO_MPPUB,PESO_MPPUB,LARGO_MPPUB,ALTO_MPPUB,ANCHO_MPPUB,ATRIBUTOS_MPPUB
        FROM fzu_marketplaces_publicacion JOIN fzu_marketplaces_seleccion ON ID_MPSEL=ID_MPSEL_MPPUB
        WHERE ID_MPCON_MPSEL=%s AND CODIGO_ART_MPSEL=%s""",
        (conexion, articulo),
    )
    return c.fetchone()


def configuracion_publicacion(perfil, fila, anterior):
    if not fila:
        return anterior
    config = dict(anterior)
    externo, peso, largo, alto, ancho, atributos = fila
    if externo:
        config["id"] = externo
    if atributos:
        nuevos = json.loads(atributos)
        if not isinstance(nuevos, dict):
            raise ValueError("ATRIBUTOS_DE_PUBLICACION_INVALIDOS")
        config["atributos"] = config.get("atributos", {}) | nuevos
    if perfil.get("adaptador") == "aliexpress":
        campos = dict(config.get("campos", {}))
        campos.setdefault("language", perfil["idioma"].split("-")[0])
        campos.update(
            {
                k: v
                for k, v in zip(
                    ("weight", "package_length", "package_height", "package_width"),
                    (str(peso) if peso else None, largo, alto, ancho),
                )
                if v is not None
            }
        )
        config["campos"] = campos
    return config
