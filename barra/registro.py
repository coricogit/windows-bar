"""Anota en barra.log los errores que se recogen para que la barra siga en pie.

Muchos sitios recogen cualquier error (un gancho de Windows, un hilo que lee el
fondo…) porque dejarlo subir tiraría la barra o el proceso. Antes se perdían sin
dejar rastro; ahora quedan en barra.log con su traza, cada uno (mismo sitio y
mismo tipo de error) como mucho una vez por minuto, para no llenarlo.

Nunca lanza nada: se llama desde dentro de un `except`, a veces en el
procedimiento de una ventana, donde un error más haría daño.
"""
import os
import sys
import threading
import time
import traceback

CARPETA = os.path.join(os.environ.get("LOCALAPPDATA", ""), "barra-temas")
MAX_BYTES = 200_000       # al pasar de aquí se empieza de nuevo, como registrar() en barra.pyw
CADA = 60                 # segundos entre dos anotaciones del mismo error

_vistos = {}
_cerrojo = threading.Lock()


def fallo(que):
    """Anota el error que se está atendiendo, con `que` diciendo dónde pasó."""
    try:
        tipo, valor, tb = sys.exc_info()
        clave = (que, tipo)
        ahora = time.monotonic()
        with _cerrojo:
            if ahora - _vistos.get(clave, -1e9) < CADA:
                return
            _vistos[clave] = ahora
        ruta = os.path.join(CARPETA, "barra.log")
        os.makedirs(CARPETA, exist_ok=True)
        modo = "w" if os.path.exists(ruta) and os.path.getsize(ruta) > MAX_BYTES else "a"
        texto = time.strftime("%Y-%m-%d %H:%M:%S ") + f"[{os.getpid()}] {que}\n"
        if tipo:
            texto += "".join(traceback.format_exception(tipo, valor, tb))
        with open(ruta, modo, encoding="utf-8") as f:
            f.write(texto)
    except Exception:          # noqa: BLE001 - anotar nunca debe romper nada
        pass
