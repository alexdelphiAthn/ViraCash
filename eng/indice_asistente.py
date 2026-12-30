"""Índice de rótulos y operaciones de la referencia pública de ViraCash."""
import io
import re
import subprocess
import sys
import tarfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1]
RUTA = re.compile(r"src/(?:[A-Za-z0-9_]+/)*[A-Za-z0-9_]+\.(?:pas|dfm)")
METODO = re.compile(r"^(?:class )?(?:procedure|function)\s+(?:\w+\.)?(\w+)", re.I | re.M)
ROTULO = re.compile(r"^\s*(?:Caption|Hint|Properties.Caption)\s*=\s*(.+)", re.M)
EXCLUIR = re.compile(r"credencial|password|secreto|licencia|autentica|conexion|api[key_]|login|claves|certificado", re.I)


def git(*args):
    return subprocess.check_output(["git", *args], cwd=RAIZ, stderr=subprocess.PIPE)


def extraer(texto):
    for literal in ROTULO.findall(texto):
        frase = "".join(s[1:-1] if s.startswith("'") else chr(int(s[1:]))
                        for s in re.findall(r"'[^']*'|#\d{1,5}", literal))
        frase = " ".join(frase.replace("&", "").split())
        if 2 < len(frase) <= 90 and not EXCLUIR.search(frase) and not re.search(
                r"[@\\<>]|https?://|\d{6}", frase):
            yield frase


# El enlace al SQL procede del mismo commit que la llamada de Delphi.
# Se indexan identificadores y líneas, nunca SQL libre, comentarios,
# definidores, valores de parámetros ni contenidos de las tablas.
MODELO = "eng/huella/modelo_referencia.sql"
LLAMADA = re.compile(r"'\s*CALL\s+`?(PRC_[A-Z0-9_]{1,60})`?\s*\(", re.I)
RUTINA = re.compile(r"^CREATE (?:DEFINER=[^\n]*? )?PROCEDURE\s+`?(PRC_[A-Z0-9_]{1,60})`?\s*\(", re.I)
IDENTIFICADOR = re.compile(
    r"\b(?:P_|V_POR_|FZA_|VI_|ID_|CODIGO_|COD_|VALOR_|ESLOTES_|ESREPOSICION_)[A-Z0-9_]{2,60}\b", re.I)


def procedimientos(modelo):
    indice = {}
    actual = None
    for numero, linea in enumerate(modelo.splitlines(), 1):
        cab = RUTINA.match(linea)
        if cab:
            actual = {"linea": numero, "nombres": {}, "llamadas": {}}
            indice[cab[1].upper()] = actual
        if actual is None:
            continue
        if linea.rstrip().endswith(";;") or linea.startswith("DELIMITER "):
            actual = None
            continue
        limpia = re.sub(r"'(?:''|[^'])*'|--.*|#.*|/\*.*?\*/", " ", linea)
        for nombre in IDENTIFICADOR.findall(limpia.upper()):
            if not EXCLUIR.search(nombre):
                actual["nombres"].setdefault(nombre, numero)
        for nombre in re.findall(r"\bCALL\s+`?(PRC_[A-Z0-9_]{1,60})`?\s*\(", limpia.upper()):
            if not EXCLUIR.search(nombre):
                actual["llamadas"].setdefault(nombre, numero)
    return indice


def rastrear(texto, rutinas):
    vistos = set()
    for llamada in LLAMADA.finditer(texto):
        nombre = llamada[1].upper()
        if nombre in vistos or EXCLUIR.search(nombre):
            continue
        vistos.add(nombre)
        origen = texto.count("\n", 0, llamada.start()) + 1
        prefijo = f"L{origen} CALL {nombre}"
        if nombre not in rutinas:
            yield prefijo
            continue
        info = rutinas[nombre]
        tokens = [f"{clave}@{n}" for clave, n in info["nombres"].items()]
        for otra, n in info["llamadas"].items():
            tokens.append(f"{otra}@{n}")
        yield f"{prefijo} -> {MODELO}#L{info['linea']} " + " ".join(tokens[:350])


def generar(destino):
    # Sin acceso de red durante la compilación. Nunca publicar la copia local.
    try:
        remoto = git("remote", "get-url", "origin").decode().strip().lower()
        if not re.fullmatch(r"(?:git@github\.com:|https://github\.com/)alexdelphiathn/viracash(?:\.git)?", remoto):
            raise ValueError("origen distinto")
        revision = git("rev-parse", "--verify", "refs/remotes/origin/main").decode().strip()
        ref = revision
    except (ValueError, subprocess.CalledProcessError):
        revision, ref = "local", "HEAD"
    try:
        rutinas = procedimientos(git("show", f"{ref}:{MODELO}").decode("utf-8-sig", "replace"))
    except subprocess.CalledProcessError:
        rutinas = {}
    archivos = {}
    with tarfile.open(fileobj=io.BytesIO(git("archive", "--format=tar", ref, "src")),
                      mode="r:") as fuentes:
        for item in fuentes:
            if (item.isfile() and item.size < 3500000 and RUTA.fullmatch(item.name)
                    and not EXCLUIR.search(item.name)):
                archivos[item.name] = fuentes.extractfile(item).read().decode("utf-8-sig", "replace")
    filas = []
    for ruta, texto in sorted(archivos.items()):
        if ruta.endswith(".pas"):
            campos = dict.fromkeys(extraer(archivos.get(ruta[:-4] + ".dfm", "")))
            metodos = dict.fromkeys(m for m in METODO.findall(texto)
                                    if not EXCLUIR.search(m) and len(m) > 5)
            trazas = " | ".join(rastrear(texto, rutinas))
            if campos or metodos or trazas:
                filas.append("\t".join((ruta, " | ".join(campos), " ".join(metodos), trazas)))
    if not filas:
        raise RuntimeError("Índice de ViraCash vacío")
    Path(destino).write_text("\n".join([revision, *filas]), encoding="utf-8")
    print(f"Índice de ViraCash {revision[:10]} con {len(filas)} unidades")


if __name__ == "__main__":
    generar(sys.argv[1])
