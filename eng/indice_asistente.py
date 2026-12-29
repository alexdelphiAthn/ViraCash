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
            if campos or metodos:
                filas.append("\t".join((ruta, " | ".join(campos), " ".join(metodos))))
    if not filas:
        raise RuntimeError("Índice de ViraCash vacío")
    Path(destino).write_text("\n".join([revision, *filas]), encoding="utf-8")
    print(f"Índice de ViraCash {revision[:10]} con {len(filas)} unidades")


if __name__ == "__main__":
    generar(sys.argv[1])
