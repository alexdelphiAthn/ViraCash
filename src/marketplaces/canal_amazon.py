"""Amazon Selling Partner API, listings por SKU y pedidos v2026-01-01."""

import os
from decimal import Decimal
from urllib.parse import quote

import requests
from canal_api import CanalAPI, Reintentar, dinero, fotos_url, normalizar_pedido


class Amazon(CanalAPI):
    def api(self, metodo, ruta, **opciones):
        if not self.token:
            r = requests.post(
                "https://api.amazon.com/auth/o2/token",
                data={
                    "grant_type": "refresh_token",
                    "client_id": self.perfil["client_id"],
                    "client_secret": os.environ[self.perfil["client_secret_env"]],
                    "refresh_token": os.environ[self.perfil["refresh_token_env"]],
                },
                timeout=(5, 25),
                allow_redirects=False,
            )
            r.raise_for_status()
            self.token = r.json()["access_token"]
        return self.solicitar(metodo, ruta, headers={"x-amz-access-token": self.token}, **opciones)

    def ruta_sku(self, sku):
        return (
            "/listings/2021-08-01/items/"
            + quote(self.perfil["vendedor"], safe="")
            + "/"
            + quote(sku, safe="")
        )

    def enviar(self, operacion, clave, datos, identificador, version):
        mercado = self.perfil["mercado"]
        params = {"marketplaceIds": mercado}
        configuracion = datos.get("publicacion_canal", self.mapa.get("articulos", {}).get(datos.get("articulo", clave), {}))
        tipo = datos.get("categoria_canal") or configuracion.get("tipo", self.perfil.get("tipo_producto", "PRODUCT"))
        if operacion == "ARTICULO":
            if not datos["activo"]:
                raise ValueError("AMAZON_BAJA_REQUIERE_RETIRADA")
            if not datos["impuestos_incluidos"]:
                raise ValueError("AMAZON_REQUIERE_TARIFA_CON_IMPUESTOS")
            textos = {t["idioma"]: t for t in datos["textos"]}
            idioma = self.perfil["idioma"]
            principal = textos.get(idioma, {})

            def texto(valor):
                return [
                    {
                        "value": valor,
                        "language_tag": idioma.replace("-", "_"),
                        "marketplace_id": mercado,
                    }
                ]

            for v in datos["variantes"]:
                atributos = {
                    **configuracion.get("atributos", {}),
                    **configuracion.get("por_sku", {}).get(v["sku"], {}),
                }
                atributos["item_name"] = texto(principal.get("titulo") or datos["nombre"])
                if principal.get("descripcion"):
                    atributos["product_description"] = texto(principal["descripcion"])
                for nombre, destino in (configuracion.get("campos", {}) | datos.get("campos_canal", {})).items():
                    valores = [
                        p["valor"]
                        for p in datos["caracteristicas"]
                        if p["nombre"] == nombre and p["sku"] in ("", v["sku"])
                    ]
                    if nombre in v["opciones"]:
                        valores = [v["opciones"][nombre]]
                    if valores:
                        atributos[destino] = texto(valores[-1])
                atributos["purchasable_offer"] = [
                    {
                        "currency": self.perfil["moneda"],
                        "marketplace_id": mercado,
                        "our_price": [{"schedule": [{"value_with_tax": float(v["precio"])}]}],
                    }
                ]
                ruta = self.ruta_sku(v["sku"])
                try:
                    self.api("GET", ruta, params=params)
                except requests.HTTPError as error:
                    if error.response.status_code != 404:
                        raise
                    respuesta = self.api(
                        "PUT",
                        ruta,
                        params=params,
                        json={
                            "productType": tipo,
                            "requirements": "LISTING",
                            "attributes": atributos,
                        },
                    )
                else:
                    respuesta = self.parche(ruta, tipo, atributos)
                self.confirmar(respuesta)
        elif operacion == "STOCK":
            self.confirmar(
                self.parche(
                    self.ruta_sku(clave),
                    tipo,
                    {
                        "fulfillment_availability": [
                            {
                                "fulfillment_channel_code": "DEFAULT",
                                "marketplace_id": mercado,
                                "quantity": datos["cantidad"],
                            }
                        ]
                    },
                )
            )
        else:
            for sku in datos["skus"]:
                urls = fotos_url([f for f in datos["fotos"] if f["sku"] in ("", sku)])
                if len(urls) > 9:
                    raise ValueError("AMAZON_DEMASIADAS_FOTOS")
                campos = ["main_product_image_locator"] + [
                    f"other_product_image_locator_{i}" for i in range(1, 9)
                ]
                ruta = self.ruta_sku(sku)
                try:
                    actual = self.api("GET", ruta, params=dict(params, includedData="attributes"))
                except requests.HTTPError as error:
                    if error.response.status_code == 404:
                        raise Reintentar("AMAZON_SKU_PENDIENTE") from error
                    raise
                atributos = {
                    campo: [{"media_location": url, "marketplace_id": mercado}]
                    for campo, url in zip(campos, urls)
                }
                borrar = [
                    campo
                    for campo in campos[len(urls) :]
                    if any(
                        x.get("marketplace_id") == mercado
                        for x in actual.get("attributes", {}).get(campo, [])
                    )
                ]
                if atributos or borrar:
                    self.confirmar(self.parche(ruta, tipo, atributos, borrar))

    def parche(self, ruta, tipo, atributos, borrar=()):
        mercado = self.perfil["mercado"]
        cambios = [
            {
                "op": "merge" if k == "fulfillment_availability" else "replace",
                "path": "/attributes/" + k,
                "value": v,
            }
            for k, v in atributos.items()
        ]
        cambios.extend(
            {"op": "delete", "path": "/attributes/" + k, "value": [{"marketplace_id": mercado}]}
            for k in borrar
        )
        try:
            return self.api(
                "PATCH",
                ruta,
                params={"marketplaceIds": mercado},
                json={"productType": tipo, "patches": cambios},
            )
        except requests.HTTPError as error:
            if error.response.status_code == 404:
                raise Reintentar("AMAZON_SKU_PENDIENTE") from error
            raise

    @staticmethod
    def confirmar(respuesta):
        if respuesta.get("status") != "ACCEPTED" or any(
            i["severity"] == "ERROR" for i in respuesta.get("issues", [])
        ):
            raise ValueError("AMAZON_LISTING_RECHAZADO")

    def recibir(self, desde):
        estado = self.ventana(desde)
        params = {
            "lastUpdatedAfter": estado["inicio"],
            "lastUpdatedBefore": estado["fin"],
            "marketplaceIds": self.perfil["mercado"],
            "includedData": "PROCEEDS,BUYER,RECIPIENT,FULFILLMENT",
            "maxResultsPerPage": 20,
        }
        if estado["pagina"]:
            params["paginationToken"] = estado["pagina"]
        r = self.api("GET", "/orders/2026-01-01/orders", params=params)
        pedidos = [
            normalizar_pedido(p["orderId"], p, self.convertir)
            for p in r["orders"]
            if p["fulfillment"]["fulfillmentStatus"]
            in ("UNSHIPPED", "PARTIALLY_SHIPPED", "SHIPPED")
        ]
        return self.pagina(estado, (r.get("pagination") or {}).get("nextToken"), pedidos)

    def convertir(self, p):
        gran_total = p["proceeds"]["grandTotal"]
        moneda = gran_total["currencyCode"]
        portes = {"base": Decimal(0), "total": Decimal(0)}
        lineas = []
        for item in p["orderItems"]:
            base, iva, transporte, iva_transporte = (Decimal(0),) * 4
            desgloses = item["proceeds"]["breakdowns"]
            hay_portes = any(
                b["type"] == "SHIPPING" and dinero(b["subtotal"], moneda) for b in desgloses
            )
            for b in desgloses:
                valor = dinero(b["subtotal"], moneda)
                tipo = b["type"]
                if tipo == "ITEM":
                    base += valor
                elif tipo == "SHIPPING":
                    transporte += valor
                elif tipo in ("TAX", "DISCOUNT"):
                    detalles = b.get("detailedBreakdowns", [])
                    parte_envio = sum(
                        dinero(d["value"], moneda) for d in detalles if d["subtype"] == "SHIPPING"
                    )
                    if not detalles and hay_portes and valor:
                        raise ValueError("AMAZON_DESGLOSE_INSUFICIENTE")
                    if tipo == "TAX":
                        iva_transporte += parte_envio
                        iva += valor - parte_envio
                    else:
                        transporte -= abs(parte_envio)
                        base -= abs(valor) - abs(parte_envio)
                elif valor:
                    raise ValueError("AMAZON_CONCEPTO_NO_MAPEADO")
            bruto = base + iva
            if bruto + transporte + iva_transporte != dinero(
                item["proceeds"]["proceedsTotal"], moneda
            ):
                raise ValueError("AMAZON_DESGLOSE_NO_CUADRA")
            portes["base"] += transporte
            portes["total"] += transporte + iva_transporte
            lineas.append(
                {
                    "sku": item["product"]["sellerSku"],
                    "descripcion": item["product"]["title"],
                    "cantidad": item["quantityOrdered"],
                    "base": base,
                    "total": bruto,
                }
            )
        a = (p.get("recipient") or {}).get("deliveryAddress") or {}
        comprador = p.get("buyer") or {}
        cliente = {
            "nombre": comprador.get("buyerName") or a.get("name") or "Amazon",
            "email": comprador.get("buyerEmail"),
        }
        return {
            "moneda": moneda,
            "fecha": p["createdTime"],
            "cliente": cliente,
            "envio": {
                "nombre": a.get("name") or cliente["nombre"],
                "direccion": a.get("addressLine1"),
                "poblacion": a.get("city"),
                "cp": a.get("postalCode"),
            },
            "portes": portes,
            "lineas": lineas,
            "base": sum(l["base"] for l in lineas) + portes["base"],
            "total": dinero(gran_total, moneda),
        }
