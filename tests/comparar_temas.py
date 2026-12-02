"""Comprueba que ningún tema cambia sin querer.

    py tests\\comparar_temas.py                  compara con la rama main
    py tests\\comparar_temas.py --base v1.0.15   o con otra versión (desde la que tiene la hora fija)
    py tests\\comparar_temas.py --dos-veces      la copia de ahora contra sí misma (para ver el ruido)

Saca con `barra.pyw --vista` una imagen de cada tema, formato, posición y momento,
en la versión de base (en una copia aparte con `git worktree`) y en la de ahora, a
la vez, y las compara píxel a píxel. Lo que cambia queda en una carpeta, con cada
pareja y una imagen de diferencias en rojo, y una página para verlo todo.

Las funciones nuevas que cambian cómo se ve la barra deben ir apagadas o sin tocar
nada mientras un tema no las pida: con eso, aquí no sale ninguna diferencia.
Las versiones de antes de la hora fija salen distintas en el reloj.

Sale con 0 si todo es igual, 1 si algo cambia y 2 si no se pudo comparar.
"""
import argparse
import html
import os
import shutil
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UMBRAL = 24             # diferencia por canal (0-255) que se cuenta como cambio: menos es ruido del suavizado
TOLERANCIA = 0.0005     # fracción de píxeles distintos que se deja pasar por imagen (0,05 %)


def git(*args, cwd=RAIZ):
    return subprocess.run(["git", *args], cwd=cwd, check=True, capture_output=True, text=True).stdout.strip()


def vista(raiz, carpeta):
    """Lanza la vista de esa copia; devuelve el proceso."""
    os.makedirs(carpeta, exist_ok=True)
    return subprocess.Popen([sys.executable, os.path.join(raiz, "barra.pyw"), "--vista", carpeta], cwd=raiz,
                            stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)


def esperar(p, quien):
    _, err = p.communicate(timeout=1800)
    if p.returncode:
        sys.exit(f"La vista de {quien} falló ({p.returncode}):\n{err[-2000:]}")


def comparar(a, b, salida_dif):
    """(fracción de píxeles distintos, guardó imagen de diferencias)."""
    from PySide6.QtGui import QColor, QImage
    ia, ib = QImage(a), QImage(b)
    if ia.isNull() or ib.isNull() or ia.size() != ib.size():
        return 1.0, False
    ia = ia.convertToFormat(QImage.Format.Format_RGB32)
    ib = ib.convertToFormat(QImage.Format.Format_RGB32)
    an, al = ia.width(), ia.height()
    ba, bb = bytes(ia.constBits()), bytes(ib.constBits())
    if ba == bb:
        return 0.0, False
    dif = QImage(an, al, QImage.Format.Format_RGB32)
    dif.fill(QColor("#202020"))
    rojo = QColor("#FF3030").rgb()
    malos = 0
    paso = ia.bytesPerLine()
    for y in range(al):
        fila = y * paso
        if ba[fila:fila + an * 4] == bb[fila:fila + an * 4]:
            continue
        for x in range(an):
            i = fila + x * 4
            if (abs(ba[i] - bb[i]) > UMBRAL or abs(ba[i + 1] - bb[i + 1]) > UMBRAL
                    or abs(ba[i + 2] - bb[i + 2]) > UMBRAL):
                malos += 1
                dif.setPixel(x, y, rojo)
    frac = malos / (an * al)
    if malos:
        dif.save(salida_dif)
    return frac, bool(malos)


def pagina(salida, filas):
    trozos = ["<!doctype html><meta charset='utf-8'><title>Temas: diferencias</title>",
              "<style>body{font:14px system-ui;background:#111;color:#eee;margin:24px}img{max-width:100%;display:block;"
              "margin:4px 0}section{margin-bottom:32px}h2{font-size:15px}</style>",
              f"<h1>{len(filas)} imágenes cambian</h1>"]
    for nombre, frac in filas:
        n = html.escape(nombre)
        trozos.append(f"<section><h2>{n} · {frac:.3%}</h2><div>base</div><img src='base/{n}'>"
                      f"<div>ahora</div><img src='ahora/{n}'><div>diferencias</div><img src='dif/{n}'></section>")
    with open(os.path.join(salida, "index.html"), "w", encoding="utf-8") as f:
        f.write("\n".join(trozos))


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--base", default="main")
    ap.add_argument("--dos-veces", action="store_true")
    ap.add_argument("--salida", default=os.path.join(tempfile.gettempdir(), "windows-bar-temas"))
    args = ap.parse_args()

    from PySide6.QtGui import QGuiApplication
    app = QGuiApplication.instance() or QGuiApplication(sys.argv[:1])     # noqa: F841 - para QImage

    salida = os.path.abspath(args.salida)
    shutil.rmtree(salida, ignore_errors=True)
    base_dir, ahora_dir, dif_dir = (os.path.join(salida, n) for n in ("base", "ahora", "dif"))
    os.makedirs(dif_dir)
    copia = None
    try:
        if args.dos_veces:
            raiz_base = RAIZ
        else:
            copia = tempfile.mkdtemp(prefix="windows-bar-base-")
            shutil.rmtree(copia)
            git("worktree", "add", "--detach", copia, args.base)
            raiz_base = copia
        print(f"Sacando las imágenes de {args.base if copia else 'ahora'} y de ahora (unos minutos)…")
        pb, pa = vista(raiz_base, base_dir), vista(RAIZ, ahora_dir)
        esperar(pb, "la base")
        esperar(pa, "ahora")
    finally:
        if copia:
            subprocess.run(["git", "worktree", "remove", "--force", copia], cwd=RAIZ, capture_output=True)

    nombres_b, nombres_a = set(os.listdir(base_dir)), set(os.listdir(ahora_dir))
    if not nombres_b or not nombres_a:
        print("No salió ninguna imagen.")
        return 2
    filas = []
    for n in sorted(nombres_b | nombres_a):
        if n not in nombres_b or n not in nombres_a:
            filas.append((n, 1.0))
            continue
        frac, _ = comparar(os.path.join(base_dir, n), os.path.join(ahora_dir, n), os.path.join(dif_dir, n))
        if frac > TOLERANCIA:
            filas.append((n, frac))
    total = len(nombres_b | nombres_a)
    if not filas:
        print(f"Iguales: {total} imágenes, ningún tema cambia.")
        return 0
    pagina(salida, filas)
    print(f"Cambian {len(filas)} de {total} imágenes. Míralas en {os.path.join(salida, 'index.html')}")
    for n, frac in filas[:20]:
        print(f"  {n}  {frac:.3%}")
    return 1


if __name__ == "__main__":
    sys.exit(main())
