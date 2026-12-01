"""Firma el .zip de un release, en el equipo de quien publica.

    py installer\\firmar.py                 firma el borrador de la versión de installer\\version.txt
    py installer\\firmar.py v1.2.3          firma ese release
    py installer\\firmar.py --nueva-clave   crea la clave (una sola vez) y dice la pública

Descarga el .zip con `gh`, comprueba que es el que anuncia GitHub, lo firma y sube
Windows-Bar-<versión>.zip.firma al mismo release. Hazlo antes de publicar el borrador:
las copias instaladas no se actualizan a un release sin firma.

La clave privada está en %USERPROFILE%\\.windows-bar\\firma-privada.txt (o donde diga
WINDOWS_BAR_CLAVE). No va nunca a GitHub. Guarda una copia aparte: sin ella no se
puede publicar ninguna actualización que las copias instaladas acepten.
"""
import hashlib
import json
import os
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, RAIZ)
from barra import actualizar, firma  # noqa: E402

CLAVE = os.environ.get("WINDOWS_BAR_CLAVE") or os.path.join(os.path.expanduser("~"), ".windows-bar", "firma-privada.txt")


def gh(*args):
    return subprocess.run(["gh", *args], check=True, capture_output=True, text=True, cwd=RAIZ).stdout


def leer_clave():
    try:
        with open(CLAVE, encoding="ascii") as f:
            semilla = bytes.fromhex(f.read().strip())
    except (OSError, ValueError) as e:
        sys.exit(f"No se pudo leer la clave en {CLAVE}: {e}")
    if len(semilla) != 32:
        sys.exit(f"La clave en {CLAVE} no tiene 32 bytes.")
    publica = firma.publica(semilla).hex()
    if publica not in firma.CLAVES:
        sys.exit(f"Esa clave no está en barra/firma.py (CLAVES). Su pública: {publica}")
    return semilla


def nueva_clave():
    if os.path.exists(CLAVE):
        sys.exit(f"Ya hay una clave en {CLAVE}; no se toca.")
    os.makedirs(os.path.dirname(CLAVE), exist_ok=True)
    semilla = os.urandom(32)
    with open(CLAVE, "x", encoding="ascii") as f:
        f.write(semilla.hex() + "\n")
    print(f"Clave privada en {CLAVE}. Guarda una copia aparte.")
    print(f"Pública (va en barra/firma.py, CLAVES): {firma.publica(semilla).hex()}")


def firmar_release(tag):
    semilla = leer_clave()
    version = tag[1:]
    nombre = actualizar.archivo(version)
    assets = {a["name"]: a for a in json.loads(gh("release", "view", tag, "--json", "assets"))["assets"]}
    if nombre not in assets or not str(assets[nombre].get("digest", "")).startswith("sha256:"):
        sys.exit(f"{tag} no trae {nombre} con su SHA-256.")
    anunciado = assets[nombre]["digest"][len("sha256:"):]
    with tempfile.TemporaryDirectory() as d:
        gh("release", "download", tag, "--pattern", nombre, "--dir", d)
        with open(os.path.join(d, nombre), "rb") as f:
            suma = hashlib.sha256(f.read()).hexdigest()
        if suma != anunciado:
            sys.exit(f"El {nombre} descargado no coincide con el que anuncia GitHub.")
        texto = firma.firmar(semilla, firma.mensaje(version, suma)).hex()
        if not firma.comprobar(version, suma, texto):
            sys.exit("La firma recién hecha no se comprueba: no se sube.")
        ruta = os.path.join(d, nombre + ".firma")
        with open(ruta, "w", encoding="ascii", newline="\n") as f:
            f.write(texto + "\n")
        gh("release", "upload", tag, ruta, "--clobber")
    print(f"{tag}: {nombre}.firma subido. Ya se puede publicar.")


def main():
    if sys.argv[1:] == ["--nueva-clave"]:
        return nueva_clave()
    if len(sys.argv) > 2:
        sys.exit(__doc__)
    if len(sys.argv) == 2:
        tag = sys.argv[1]
    else:
        with open(os.path.join(RAIZ, "installer", "version.txt"), encoding="ascii") as f:
            tag = "v" + f.read().strip()
    if not actualizar.numeros(tag[1:]) or not tag.startswith("v"):
        sys.exit(f"Etiqueta rara: {tag}")
    firmar_release(tag)


if __name__ == "__main__":
    main()
