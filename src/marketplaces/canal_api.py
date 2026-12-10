"""Utilidades compartidas por los adaptadores de APIs de vendedores."""

import json
import os
from datetime import datetime, timedelta, timezone
from decimal import Decimal
from pathlib import Path
from urllib.parse import urlsplit

import requests


class Reintentar(Exception):
    """Incidencia temporal comunicada dentro de una respuesta HTTP correcta."""


class CanalAPI:
    def __init__(self, perfil):
        self.perfil = perfil
        self.url = perfil["url"].rstrip("/")
        partes = urlsplit(self.url)
        if (
            not partes.hostname
            or partes.username
            or partes.password
            or partes.query
            or partes.fragment
        ):
            raise ValueError("URL_DE_CANAL_INVALIDA")
        if partes.scheme != "https" and not (
            partes.scheme == "http" and partes.hostname in ("127.0.0.1", "::1", "localhost")
        ):
            raise ValueError("URL_DE_CANAL_INVALIDA")
        self.token = os.environ[perfil["token_env"]] if perfil.get("token_env") else None
        if not self.token and not (
            perfil["adaptador"] == "amazon" and perfil.get("refresh_token_env")
        ):
            raise ValueError("TOKEN_NO_CONFIGURADO")
        self.mapa = {}
        if perfil.get("mapa"):
            self.mapa = json.loads(Path(perfil["mapa"]).read_text(encoding="utf-8-sig"))

    def solicitar(self, metodo, ruta="", **opciones):
        r = requests.request(
            metodo, self.url + ruta, timeout=(5, 25), allow_redirects=False, **opciones
        )
        if not 200 <= r.status_code < 300:
            raise requests.HTTPError(response=r)
        return r.json(parse_float=Decimal)

    def ventana(self, cursor):
        if cursor:
            estado = json.loads(cursor)
            if estado.get("fin"):
                return estado
            inicio = estado["inicio"]
        else:
            inicio = self.perfil["pedidos_desde"]
        inicio_dt = datetime.fromisoformat(inicio)
        if inicio_dt.tzinfo is None:
            raise ValueError("FECHA_INICIAL_SIN_ZONA")
        # Este módulo también se importa desde el webservice compatible con Python 3.10.
        limite = datetime.now(timezone.utc) - timedelta(minutes=3)  # noqa: UP017
        fin = min(inicio_dt + timedelta(days=1), limite)
        return {"inicio": inicio, "fin": max(inicio_dt, fin).isoformat(), "pagina": None}

    @staticmethod
    def pagina(estado, siguiente, pedidos):
        nuevo = dict(estado, pagina=siguiente) if siguiente else {"inicio": estado["fin"]}
        return {"pedidos": pedidos, "siguiente": json.dumps(nuevo, separators=(",", ":"))}


def dinero(objeto, moneda, campo="currencyCode"):
    if objeto[campo] != moneda:
        raise ValueError("MONEDA_DISTINTA")
    valor = Decimal(str(objeto["amount"]))
    if not valor.is_finite():
        raise ValueError("IMPORTE_INVALIDO")
    return valor


def fotos_url(fotos):
    urls = []
    for foto in fotos:
        if not foto.get("url") or urlsplit(foto["url"]).scheme != "https":
            raise ValueError("CANAL_REQUIERE_URL_HTTPS")
        urls.append(foto["url"])
    return urls


def normalizar_pedido(identificador, original, convertir):
    try:
        pedido = convertir(original)
    except (ValueError, KeyError, TypeError, ArithmeticError) as error:
        motivo = (
            str(error)
            if isinstance(error, ValueError) and str(error).isidentifier()
            else "PEDIDO_INCOMPLETO"
        )
        pedido = {"incidencia": motivo, "origen": original}
    return dict(pedido, id=str(identificador), origen=original)
