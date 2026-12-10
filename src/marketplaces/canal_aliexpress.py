"""AliExpress Overseas Solution a través del protocolo TOP 2.0."""

import hmac
import json
import os
import sqlite3
from contextlib import closing
from datetime import datetime, timedelta, timezone
from decimal import ROUND_HALF_UP, Decimal
from html import escape
from zoneinfo import ZoneInfo

from canal_api import CanalAPI, Reintentar, dinero, fotos_url, normalizar_pedido


class AliExpress(CanalAPI):
    def api(self, metodo, parametro, valor):
        nombre = "aliexpress.solution." + metodo
        ahora = datetime.now(timezone(timedelta(hours=8)))
        campos = {
            "method": nombre,
            "app_key": self.perfil["app_key"],
            "session": self.token,
            "v": "2.0",
            "format": "json",
            "sign_method": "hmac",
            "timestamp": ahora.strftime("%Y-%m-%d %H:%M:%S"),
        }
        campos[parametro] = json.dumps(valor, ensure_ascii=False, separators=(",", ":"))
        texto = "".join(k + campos[k] for k in sorted(campos))
        campos["sign"] = (
            hmac.new(os.environ[self.perfil["secret_env"]].encode(), texto.encode(), "md5")
            .hexdigest()
            .upper()
        )
        r = self.solicitar("POST", data=campos)
        if "error_response" in r:
            error = r["error_response"]
            if str(error.get("code")) in ("7", "15") or "limit" in error.get("sub_code", ""):
                raise Reintentar("ALIEXPRESS_OCUPADO")
            raise ValueError("ALIEXPRESS_API_" + str(error.get("code", "ERROR")))
        return r[nombre.replace(".", "_") + "_response"]

    def ficha(self, datos, config):
        if not datos["activo"]:
            raise ValueError("ALIEXPRESS_BAJA_REQUIERE_RETIRADA")
        if not datos["impuestos_incluidos"]:
            raise ValueError("ALIEXPRESS_REQUIERE_TARIFA_CON_IMPUESTOS")
        urls = fotos_url(datos["fotos"])
        if not 1 <= len(urls) <= 6:
            raise ValueError("ALIEXPRESS_REQUIERE_ENTRE_UNA_Y_SEIS_FOTOS")
        campos = dict(config.get("campos", {}))
        campos.update(self.perfil.get("logistica", {}))
        campos["main_image_urls_list"] = urls
        if datos.get("categoria_canal"):
            campos["aliexpress_category_id"] = int(datos["categoria_canal"])
        titulos, descripciones = [], []
        textos = datos["textos"] or [
            {"idioma": self.perfil["idioma"], "titulo": datos["nombre"], "descripcion": ""}
        ]
        for t in textos:
            idioma = self.mapa.get("idiomas", {}).get(t["idioma"], t["idioma"].split("-")[0])
            if any(x["language"] == idioma for x in titulos):
                raise ValueError("ALIEXPRESS_IDIOMA_DUPLICADO")
            titulos.append({"language": idioma, "subject": t["titulo"]})
            detalle = {
                "moduleList": [{"type": "html", "html": {"content": escape(t["descripcion"])}}],
                "version": "2.0.0",
            }
            descripciones.append(
                {"language": idioma, "web_detail": json.dumps(detalle, ensure_ascii=False)}
            )
        campos.update(
            multi_language_subject_list=titulos, multi_language_description_list=descripciones
        )
        campos["attribute_list"] = [
            dict(
                attribute_name=a["nombre"],
                attribute_value=a["valor"],
                **config.get("caracteristicas", {}).get(a["nombre"], {}),
            )
            for a in datos["caracteristicas"]
            if not a["sku"]
        ]
        for atributo in campos["attribute_list"]:
            codigo = datos.get("campos_canal", {}).get(atributo["attribute_name"])
            if codigo:
                atributo["aliexpress_attribute_name_id"] = int(codigo)
        variantes = []
        for v in datos["variantes"]:
            opciones = []
            for k, valor in v["opciones"].items():
                m = config.get("opciones", {}).get(k, {})
                opciones.append(
                    dict(
                        sku_attribute_name=m.get("nombre", k),
                        sku_attribute_value=valor,
                        **m.get("valores", {}).get(valor, {}),
                    )
                )
            variantes.append(
                {
                    "sku_code": v["sku"],
                    "price": v["precio"],
                    "inventory": datos["stock"][v["sku"]],
                    "sku_attributes_list": opciones,
                }
            )
        return dict(campos, sku_info_list=variantes)

    def enviar(self, operacion, clave, datos, identificador, version):
        try:
            self.enviar_con_registro(operacion, clave, datos)
        except sqlite3.OperationalError as error:
            raise Reintentar("ALIEXPRESS_REGISTRO_INACCESIBLE") from error

    def enviar_con_registro(self, operacion, clave, datos):
        articulo = datos["articulo"]
        config = datos.get("publicacion_canal", self.mapa.get("articulos", {}).get(articulo, {}))
        # El fichero pertenece a una única cuenta y se comparte entre sus trabajadores.
        with closing(sqlite3.connect(self.perfil["registro"])) as db:
            db.execute(
                "CREATE TABLE IF NOT EXISTS productos (articulo TEXT PRIMARY KEY, remoto TEXT)"
            )
            fila = db.execute(
                "SELECT remoto FROM productos WHERE articulo=?", (articulo,)
            ).fetchone()
            remoto = config.get("id") or (fila[0] if fila else None)
            if not remoto and operacion != "ARTICULO":
                raise Reintentar("ALIEXPRESS_ARTICULO_PENDIENTE")
            if operacion == "STOCK":
                cargas = [
                    {
                        "product_id": remoto,
                        "multiple_sku_update_list": [
                            {"sku_code": clave, "inventory": datos["cantidad"]}
                        ],
                    }
                ]
                r = self.api(
                    "batch.product.inventory.update", "mutiple_product_update_list", cargas
                )
                if r.get("update_success") is not True or (r.get("update_failed_list") or {}).get(
                    "synchronize_product_response_dto"
                ):
                    raise ValueError("ALIEXPRESS_STOCK_RECHAZADO")
                return
            if operacion == "FOTOS":
                urls = fotos_url(datos["fotos"])
                if not 1 <= len(urls) <= 6:
                    raise ValueError("ALIEXPRESS_REQUIERE_ENTRE_UNA_Y_SEIS_FOTOS")
                ficha = {"main_image_urls_list": urls}
            else:
                ficha = self.ficha(datos, config)
            if remoto:
                r = self.api("product.edit", "edit_product_request", dict(ficha, product_id=remoto))
                if str(r["result"]["product_id"]) != str(remoto):
                    raise ValueError("ALIEXPRESS_PRODUCTO_NO_CONFIRMADO")
                return
            obligatorios = (
                "aliexpress_category_id",
                "language",
                "weight",
                "package_length",
                "package_height",
                "package_width",
                "shipping_lead_time",
                "service_policy_id",
                "freight_template_id",
                "inventory_deduction_strategy",
            )
            if any(k not in ficha for k in obligatorios):
                raise ValueError("ALIEXPRESS_FALTA_CONFIGURACION_ALTA")
            with db:
                reserva = db.execute(
                    "INSERT OR IGNORE INTO productos VALUES (?,NULL)", (articulo,)
                ).rowcount
            if not reserva:
                raise ValueError("ALIEXPRESS_ALTA_POR_CONCILIAR")
            # Un timeout tras el POST deja la reserva. El ID confirmado puede
            # indicarse en el mapa para retomar la edición sin duplicar la ficha.
            r = self.api("product.post", "post_product_request", ficha)
            remoto = r["result"]["product_id"]
            if not remoto:
                raise ValueError("ALIEXPRESS_ALTA_POR_CONCILIAR")
            with db:
                db.execute(
                    "UPDATE productos SET remoto=? WHERE articulo=?", (str(remoto), articulo)
                )

    def recibir(self, desde):
        estado = self.ventana(desde)
        zona = ZoneInfo("America/Los_Angeles")

        def pacifico(fecha):
            return datetime.fromisoformat(fecha).astimezone(zona).strftime("%Y-%m-%d %H:%M:%S")

        pagina = estado["pagina"] or 1
        r = self.api(
            "order.get",
            "param0",
            {
                "current_page": pagina,
                "page_size": 20,
                "modified_date_start": pacifico(estado["inicio"]),
                "modified_date_end": pacifico(estado["fin"]),
            },
        )["result"]
        if r["success"] is not True:
            raise ValueError("ALIEXPRESS_CONSULTA_RECHAZADA")
        pedidos = []
        for p in (r.get("target_list") or {}).get("order_dto", []):
            if p["order_status"] not in (
                "WAIT_SELLER_SEND_GOODS",
                "SELLER_PART_SEND_GOODS",
                "WAIT_BUYER_ACCEPT_GOODS",
                "FINISH",
            ):
                continue
            detalle = self.api("order.info.get", "param1", {"order_id": p["order_id"]})["result"]
            if detalle.get("error_code") or not isinstance(detalle.get("data"), dict):
                raise ValueError("ALIEXPRESS_DETALLE_RECHAZADO")
            p = dict(p, direccion=(detalle.get("data") or {}).get("receipt_address") or {})
            pedidos.append(normalizar_pedido(p["order_id"], p, self.convertir))
        return self.pagina(estado, pagina + 1 if pagina < int(r["total_page"]) else None, pedidos)

    def convertir(self, p):
        moneda = p["pay_amount"]["currency_code"]
        tipos = dict(self.mapa.get("iva_por_sku", {}))
        tipos.update({sku:regla[0] for sku,regla in self.perfil.get("iva_configurado", {}).items()})

        def base(bruto, sku):
            if not bruto:
                return Decimal(0)
            if sku not in tipos:
                raise ValueError("ALIEXPRESS_FALTA_IVA_SKU")
            return (bruto / (1 + Decimal(str(tipos[sku])) / 100)).quantize(
                Decimal("0.01"), rounding=ROUND_HALF_UP
            )

        lineas, transporte = [], Decimal(0)
        for l in p["product_list"]["order_product_dto"]:
            sku = l["sku_code"]
            total = dinero(l["total_product_amount"], moneda, "currency_code")
            if l.get("logistics_amount"):
                transporte += dinero(l["logistics_amount"], moneda, "currency_code")
            lineas.append(
                {
                    "sku": sku,
                    "cantidad": l["product_count"],
                    "descripcion": l["product_name"],
                    "base": base(total, sku),
                    "total": total,
                }
            )
        portes = {"total": transporte, "base": base(transporte, self.perfil.get("sku_portes"))}
        a = p["direccion"]
        cliente = {
            "nombre": p.get("buyer_signer_fullname") or p.get("buyer_login_id") or "AliExpress"
        }
        return {
            "fecha": p["gmt_create"],
            "moneda": moneda,
            "cliente": cliente,
            "envio": {
                "nombre": a.get("contact_person") or cliente["nombre"],
                "direccion": a.get("detail_address"),
                "poblacion": a.get("city"),
                "cp": a.get("zip"),
            },
            "lineas": lineas,
            "portes": portes,
            "base": sum(l["base"] for l in lineas) + portes["base"],
            "total": dinero(p["pay_amount"], moneda, "currency_code"),
        }
