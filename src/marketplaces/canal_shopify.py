"""Adaptador de Shopify Admin GraphQL."""

import json
from decimal import Decimal
from hashlib import sha256
from html import escape
from pathlib import PurePosixPath
from urllib.parse import urlsplit
from uuid import NAMESPACE_URL, uuid5

from canal_api import CanalAPI, Reintentar, dinero, fotos_url, normalizar_pedido

PRODUCTO = """query Producto($handle:String!) {
  shop{currencyCode taxesIncluded}
  productByIdentifier(identifier:{handle:$handle}) {
    id variants(first:250){nodes{id sku} pageInfo{hasNextPage}}
  }
}"""
GUARDAR = """mutation Ficha($ident:ProductSetIdentifiers!, $input:ProductSetInput!) {
  productSet(identifier:$ident,input:$input,synchronous:true){product{id} userErrors{code message}}
}"""
PEDIDO = """query Pedido($id:ID!,$after:String) {
  order(id:$id){id createdAt currencyCode taxesIncluded cancelledAt email
    billingAddress{name address1 city zip} shippingAddress{name address1 city zip}
    totalPriceSet{shopMoney{amount currencyCode}}
    shippingLines(first:20){nodes{discountedPriceSet{shopMoney{amount currencyCode}}
      taxLines{priceSet{shopMoney{amount currencyCode}}}} pageInfo{hasNextPage}}
    lineItems(first:100,after:$after){nodes{sku name quantity originalTotalSet{shopMoney{amount currencyCode}}
      discountAllocations{allocatedAmountSet{shopMoney{amount currencyCode}}}
      taxLines{priceSet{shopMoney{amount currencyCode}}}} pageInfo{hasNextPage endCursor}}
  }
}"""


class Shopify(CanalAPI):
    @staticmethod
    def handle(articulo):
        return "viracash-" + sha256(articulo.encode()).hexdigest()[:32]

    def graphql(self, consulta, **variables):
        resultado = self.solicitar(
            "POST",
            headers={"X-Shopify-Access-Token": self.token},
            json={"query": consulta, "variables": variables},
        )
        errores = resultado.get("errors", [])
        if errores:
            if any(
                e.get("extensions", {}).get("code") in ("THROTTLED", "INTERNAL_SERVER_ERROR")
                for e in errores
            ):
                raise Reintentar("SHOPIFY_OCUPADO")
            raise ValueError("SHOPIFY_GRAPHQL")
        return resultado["data"]

    def mutar(self, consulta, campo, **variables):
        resultado = self.graphql(consulta, **variables)[campo]
        if resultado["userErrors"]:
            codigo = resultado["userErrors"][0].get("code") or "VALIDACION"
            if codigo == "CHANGE_FROM_QUANTITY_STALE":
                raise Reintentar("SHOPIFY_STOCK_MODIFICADO")
            raise ValueError("SHOPIFY_" + codigo)
        return resultado

    def enviar(self, operacion, clave, datos, identificador, version):
        if operacion == "STOCK":
            literal = clave.replace("\\", "\\\\").replace('"', '\\"')
            ubicacion = self.perfil["ubicacion"]
            variantes = self.graphql(
                """query BuscarSKU($q:String!,$ubicacion:ID!){
                productVariants(first:2,query:$q){nodes{sku product{handle}
                  inventoryItem{id inventoryLevel(locationId:$ubicacion){quantities(names:["available"]){quantity}}}}}}""",
                q=f'sku:"{literal}"',
                ubicacion=ubicacion,
            )["productVariants"]["nodes"]
            items = [
                v["inventoryItem"]
                for v in variantes
                if v["sku"] == clave and v["product"]["handle"] == self.handle(datos["articulo"])
            ]
            if not items:
                raise Reintentar("SHOPIFY_SKU_PENDIENTE")
            if len(items) != 1:
                raise ValueError("SHOPIFY_SKU_AMBIGUO")
            item = items[0]
            nivel = item["inventoryLevel"]
            if not nivel:
                activado = self.mutar(
                    """mutation Activar($item:ID!,$ubicacion:ID!,$key:String!){
                    inventoryActivate(inventoryItemId:$item,locationId:$ubicacion) @idempotent(key:$key){
                    inventoryLevel{quantities(names:["available"]){quantity}} userErrors{message}}}""",
                    "inventoryActivate",
                    item=item["id"],
                    ubicacion=ubicacion,
                    key=str(uuid5(NAMESPACE_URL, identificador + "-activar")),
                )
                nivel = activado["inventoryLevel"]
            anterior = nivel["quantities"][0]["quantity"]
            ajuste = {
                "inventoryItemId": item["id"],
                "locationId": ubicacion,
                "quantity": datos["cantidad"],
                "changeFromQuantity": anterior,
            }
            self.mutar(
                """mutation Stock($input:InventorySetQuantitiesInput!,$key:String!){
                inventorySetQuantities(input:$input) @idempotent(key:$key){userErrors{code message}}}""",
                "inventorySetQuantities",
                input={"name": "available", "reason": "correction", "quantities": [ajuste]},
                key=str(uuid5(NAMESPACE_URL, f"{identificador}-{anterior}-{datos['cantidad']}")),
            )
            return
        handle = self.handle(clave)
        consulta = self.graphql(PRODUCTO, handle=handle)
        producto = consulta["productByIdentifier"]
        if operacion == "FOTOS":
            if not producto:
                raise Reintentar("SHOPIFY_ARTICULO_PENDIENTE")
            archivos = []
            for foto, url in zip(datos["fotos"], fotos_url(datos["fotos"])):
                huella = sha256(
                    json.dumps([clave, foto["sku"], foto["nombre"]]).encode()
                ).hexdigest()
                extension = PurePosixPath(urlsplit(url).path).suffix
                archivos.append(
                    {
                        "originalSource": url,
                        "contentType": "IMAGE",
                        "alt": foto["nombre"],
                        "filename": huella + extension,
                        "duplicateResolutionMode": "REPLACE",
                    }
                )
            self.mutar(
                GUARDAR, "productSet", ident={"id": producto["id"]}, input={"files": archivos}
            )
            return
        if (
            consulta["shop"]["currencyCode"] != self.perfil["moneda"]
            or consulta["shop"]["taxesIncluded"] != datos["impuestos_incluidos"]
        ):
            raise ValueError("SHOPIFY_TARIFA_INCOMPATIBLE")
        if producto and producto["variants"]["pageInfo"]["hasNextPage"]:
            raise ValueError("SHOPIFY_DEMASIADAS_VARIANTES")
        actuales = {v["sku"]: v["id"] for v in producto["variants"]["nodes"]} if producto else {}
        opciones, variantes = {}, []
        for origen in datos["variantes"]:
            valores = origen["opciones"] or {"Title": "Default Title"}
            for nombre, valor in valores.items():
                opciones.setdefault(nombre, set()).add(valor)
            variante = {
                "sku": origen["sku"],
                "price": origen["precio"],
                "inventoryItem": {"tracked": True},
                "optionValues": [{"optionName": k, "name": v} for k, v in valores.items()],
            }
            if origen["sku"] in actuales:
                variante["id"] = actuales[origen["sku"]]
            variantes.append(variante)
        textos = {t["idioma"]: t for t in datos["textos"]}
        idioma = self.perfil["idioma"]
        principal = textos.get(idioma, {})
        ficha = {
            "handle": handle,
            "title": principal.get("titulo") or datos["nombre"],
            "descriptionHtml": escape(principal.get("descripcion") or ""),
            "productType": datos["familia"],
            "status": "ACTIVE" if datos["activo"] else "DRAFT",
            "productOptions": [
                {"name": k, "values": [{"name": v} for v in sorted(vs)]}
                for k, vs in opciones.items()
            ],
            "variants": variantes,
        }
        if datos.get("categoria_canal"):
            ficha["category"] = datos["categoria_canal"]
        campos = datos.get("campos_canal", {})
        caracteristicas = [dict(p, nombre=campos.get(p["nombre"], p["nombre"])) for p in datos["caracteristicas"]]
        ficha["metafields"] = [
            {
                "namespace": "viracash",
                "key": "caracteristicas",
                "type": "json",
                "value": json.dumps(caracteristicas, ensure_ascii=False),
            }
        ]
        guardado = self.mutar(GUARDAR, "productSet", ident={"handle": handle}, input=ficha)[
            "product"
        ]["id"]
        if textos.keys() - {idioma}:
            recurso = self.graphql(
                """query Digests($id:ID!){translatableResource(resourceId:$id){
                translatableContent{key digest}}}""",
                id=guardado,
            )["translatableResource"]
            digests = {f["key"]: f["digest"] for f in recurso["translatableContent"]}
            traducciones = []
            for locale in textos.keys() - {idioma}:
                for campo, valor in (
                    ("title", textos[locale]["titulo"]),
                    ("body_html", escape(textos[locale]["descripcion"])),
                ):
                    traducciones.append(
                        {
                            "locale": self.mapa.get("idiomas", {}).get(locale, locale),
                            "key": campo,
                            "value": valor,
                            "translatableContentDigest": digests[campo],
                        }
                    )
            self.mutar(
                """mutation Traducir($id:ID!,$t:[TranslationInput!]!){
                translationsRegister(resourceId:$id,translations:$t){userErrors{message}}}""",
                "translationsRegister",
                id=guardado,
                t=traducciones,
            )
        if datos["activo"] and self.perfil.get("publicacion"):
            self.mutar(
                """mutation Publicar($id:ID!,$p:ID!){publishablePublish(id:$id,
                input:[{publicationId:$p}]){userErrors{message}}}""",
                "publishablePublish",
                id=guardado,
                p=self.perfil["publicacion"],
            )

    def recibir(self, desde):
        estado = self.ventana(desde)
        q = f"updated_at:>='{estado['inicio']}' updated_at:<='{estado['fin']}' financial_status:paid"
        pagina = self.graphql(
            """query Pedidos($q:String!,$after:String){
            orders(first:10,sortKey:UPDATED_AT,query:$q,after:$after){nodes{id}
              pageInfo{hasNextPage endCursor}}}""",
            q=q,
            after=estado["pagina"],
        )["orders"]
        pedidos = []
        for nodo in pagina["nodes"]:
            p = self.graphql(PEDIDO, id=nodo["id"], after=None)["order"]
            if not p or p["cancelledAt"]:
                continue
            info = p["lineItems"]["pageInfo"]
            while info["hasNextPage"]:
                extra = self.graphql(PEDIDO, id=nodo["id"], after=info["endCursor"])["order"][
                    "lineItems"
                ]
                p["lineItems"]["nodes"].extend(extra["nodes"])
                info = extra["pageInfo"]
            pedidos.append(normalizar_pedido(p["id"], p, self.convertir))
        info = pagina["pageInfo"]
        return self.pagina(estado, info["endCursor"] if info["hasNextPage"] else None, pedidos)

    def convertir(self, p):
        def monto(campo):
            return dinero(campo["shopMoney"], p["currencyCode"])

        def importes(valor, tasas):
            iva = sum(monto(t["priceSet"]) for t in tasas)
            return (
                {"base": valor - iva, "total": valor}
                if p["taxesIncluded"]
                else {"base": valor, "total": valor + iva}
            )

        def direccion(a):
            return {
                "nombre": a.get("name") or "Shopify",
                "direccion": a.get("address1"),
                "poblacion": a.get("city"),
                "cp": a.get("zip"),
            }

        lineas = []
        for l in p["lineItems"]["nodes"]:
            precio = monto(l["originalTotalSet"]) - sum(
                monto(d["allocatedAmountSet"]) for d in l["discountAllocations"]
            )
            lineas.append(
                dict(
                    sku=l["sku"],
                    descripcion=l["name"],
                    cantidad=l["quantity"],
                    **importes(precio, l["taxLines"]),
                )
            )
        if p["shippingLines"]["pageInfo"]["hasNextPage"]:
            raise ValueError("SHOPIFY_DEMASIADOS_PORTES")
        portes = {"base": Decimal(0), "total": Decimal(0)}
        for s in p["shippingLines"]["nodes"]:
            for k, v in importes(monto(s["discountedPriceSet"]), s["taxLines"]).items():
                portes[k] += v
        cliente = direccion(p["billingAddress"] or p["shippingAddress"] or {})
        return {
            "moneda": p["currencyCode"],
            "fecha": p["createdAt"],
            "cliente": dict(cliente, email=p["email"]),
            "envio": direccion(p["shippingAddress"]) if p["shippingAddress"] else cliente,
            "lineas": lineas,
            "portes": portes,
            "base": sum(l["base"] for l in lineas) + portes["base"],
            "total": monto(p["totalPriceSet"]),
        }
