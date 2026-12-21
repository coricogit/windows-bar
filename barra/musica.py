"""Lo que suena ahora (Spotify, navegador...), por la sesión multimedia de Windows.

Habla con Windows directamente (WinRT con ctypes), sin librerías: así todo lo que
se instala va firmado por su autor y Smart App Control no tiene qué bloquear.
"""
import ctypes
import queue
import threading
import time

from . import registro
from .win import GUID, method

combase = ctypes.WinDLL("combase")
shcore = ctypes.WinDLL("shcore")
GESTOR = "Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager"
IID_GESTOR = "2050c4ee-11a0-57de-aed7-c97c70338245"        # ...SessionManagerStatics
IID_ASYNC = "00000036-0000-0000-c000-000000000046"         # IAsyncInfo
SONANDO = 4
ORDENES = {"pausa": 20, "siguiente": 16, "anterior": 17}   # su sitio en la interfaz de la sesión
NADA = {"titulo": "", "artista": "", "sonando": False, "app": "", "posicion": 0.0, "duracion": 0.0, "leido": 0.0}
IID_ISTREAM = "0000000c-0000-0000-c000-000000000046"
MAX_PORTADA = 4 * 1024 * 1024      # una carátula no pesa más; si sí, algo va mal

combase.WindowsGetStringRawBuffer.restype = ctypes.c_void_p
combase.WindowsGetStringRawBuffer.argtypes = (ctypes.c_void_p, ctypes.c_void_p)
combase.WindowsDeleteString.argtypes = (ctypes.c_void_p,)
combase.WindowsCreateString.argtypes = (ctypes.c_wchar_p, ctypes.c_uint32, ctypes.c_void_p)
combase.RoGetActivationFactory.argtypes = (ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p)
shcore.CreateStreamOverRandomAccessStream.argtypes = (ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p)


def _bien(hr):
    if hr < 0:
        raise OSError(f"multimedia: {hr & 0xFFFFFFFF:#x}")


class Objeto:
    """Una interfaz COM que se suelta de forma determinista con `with` (en el mismo hilo MTA)."""

    def __init__(self, p):
        self.p = p

    def __bool__(self):
        return bool(self.p)

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.cerrar()

    def cerrar(self):
        if self.p:
            method(self.p, 2)()
            self.p = None

    def __del__(self):
        self.cerrar()

    def pedir(self, indice):
        """El objeto que devuelve ese método sin argumentos."""
        out = ctypes.c_void_p()
        _bien(method(self.p, indice, ctypes.c_void_p)(ctypes.byref(out)))
        return Objeto(out)

    def entero(self, indice):
        out = ctypes.c_int()
        _bien(method(self.p, indice, ctypes.c_void_p)(ctypes.byref(out)))
        return out.value

    def largo(self, indice):
        """Un TimeSpan (intervalos de 100 ns), en segundos."""
        out = ctypes.c_int64()
        _bien(method(self.p, indice, ctypes.c_void_p)(ctypes.byref(out)))
        return out.value / 1e7

    def texto(self, indice):
        h = ctypes.c_void_p()
        _bien(method(self.p, indice, ctypes.c_void_p)(ctypes.byref(h)))
        if not h:
            return ""
        try:
            return ctypes.wstring_at(combase.WindowsGetStringRawBuffer(h, None))
        finally:
            combase.WindowsDeleteString(h)

    def esperar(self, limite=3):
        """Espera a esta operación asíncrona."""
        info, iid = ctypes.c_void_p(), GUID(IID_ASYNC)
        _bien(method(self.p, 0, ctypes.c_void_p, ctypes.c_void_p)(ctypes.byref(iid), ctypes.byref(info)))
        with Objeto(info) as obj_info:
            fin = time.monotonic() + limite
            while True:
                estado = obj_info.entero(7)
                if estado == 1:
                    return self
                if estado != 0 or time.monotonic() > fin:
                    raise OSError("multimedia: sin respuesta")
                time.sleep(0.01)

    def resultado(self):
        return self.esperar().pedir(8)


def abrir_gestor():
    h, f, iid = ctypes.c_void_p(), ctypes.c_void_p(), GUID(IID_GESTOR)
    _bien(combase.WindowsCreateString(GESTOR, len(GESTOR), ctypes.byref(h)))
    try:
        _bien(combase.RoGetActivationFactory(h, ctypes.byref(iid), ctypes.byref(f)))
    finally:
        combase.WindowsDeleteString(h)
    with Objeto(f) as fab:
        with fab.pedir(6) as op:
            return op.resultado()          # RequestAsync


def leer(gestor):
    with gestor.pedir(6) as s:                            # GetCurrentSession
        if not s:
            return dict(NADA)
        with s.pedir(7) as op_p:
            with op_p.resultado() as p:                     # TryGetMediaPropertiesAsync
                if not p:
                    return dict(NADA)
                with s.pedir(9) as info_rep:
                    sonando = info_rep.entero(7) == SONANDO
                datos = {"titulo": p.texto(6), "artista": p.texto(9), "sonando": sonando,
                         "app": "", "posicion": 0.0, "duracion": 0.0, "leido": time.time()}
        try:
            datos["app"] = s.texto(6)                       # SourceAppUserModelId: «Spotify.exe» o el de la Tienda
            with s.pedir(8) as t:                           # GetTimelineProperties
                inicio, fin, pos = t.largo(6), t.largo(7), t.largo(10)
                if fin > inicio:
                    datos["duracion"], datos["posicion"] = fin - inicio, max(0.0, min(fin, pos) - inicio)
        except OSError:                                     # hay reproductores que no la dan
            pass
        return datos


def mismo(a, b):
    """¿Lo mismo para la barra? La posición cuenta solo si salta (alguien movió la canción): si no,
    la barra la calcula sola y no hace falta avisar cada vuelta."""
    if a is None or b is None:
        return a is b
    quitar = ("posicion", "leido")
    if {k: v for k, v in a.items() if k not in quitar} != {k: v for k, v in b.items() if k not in quitar}:
        return False
    esperada = a.get("posicion", 0) + ((b.get("leido", 0) - a.get("leido", 0)) if a.get("sonando") else 0)
    return abs(b.get("posicion", 0) - esperada) < 3


def portada(gestor):
    """Los bytes de la carátula de lo que suena (PNG o JPEG), o b"" si no tiene.
    Thumbnail (15) → OpenReadAsync (6) → un IStream de COM con
    CreateStreamOverRandomAccessStream, que se lee con Read (3)."""
    with gestor.pedir(6) as s:
        if not s:
            return b""
        with s.pedir(7) as op_p:
            with op_p.resultado() as p:
                if not p:
                    return b""
                with p.pedir(15) as ref:                              # get_Thumbnail
                    if not ref:
                        return b""
                    with ref.pedir(6) as op_f:
                        with op_f.resultado() as flujo_winrt:         # OpenReadAsync
                            if not flujo_winrt:
                                return b""
                            out, iid = ctypes.c_void_p(), GUID(IID_ISTREAM)
                            _bien(shcore.CreateStreamOverRandomAccessStream(flujo_winrt.p, ctypes.byref(iid), ctypes.byref(out)))
                            with Objeto(out) as flujo:
                                leer_trozo = method(flujo.p, 3, ctypes.c_void_p, ctypes.c_ulong, ctypes.c_void_p)
                                datos, trozo, n = bytearray(), ctypes.create_string_buffer(65536), ctypes.c_ulong()
                                while len(datos) < MAX_PORTADA:
                                    if leer_trozo(trozo, len(trozo), ctypes.byref(n)) < 0 or not n.value:
                                        break
                                    datos += trozo.raw[:n.value]
                                return bytes(datos) if len(datos) < MAX_PORTADA else b""


def ordenar(gestor, nombre):
    with gestor.pedir(6) as s:
        if s and nombre in ORDENES:
            with s.pedir(ORDENES[nombre]) as op:
                op.esperar()


class Musica:
    def __init__(self, avisar):
        """`avisar(dict)` se llama desde otro hilo cuando algo cambia."""
        self.avisar = avisar
        self.pausada = False         # modo juego: no consulta
        self._ultimo = None
        self._portada_de, self._portada, self._intentos = None, b"", 0
        self._parar = False
        self._cola = queue.Queue()
        threading.Thread(target=self._hilo, daemon=True).start()

    def parar(self):
        self._parar = True
        self._cola.put(None)

    def _hilo(self):
        combase.RoInitialize(1)      # en este hilo, multihilo
        gestor, fallos = None, 0
        try:
            while not self._parar:
                nombre = None
                try:
                    nombre = self._cola.get(timeout=1.5)
                except queue.Empty:
                    pass
                if self._parar:
                    break
                if self.pausada and not nombre:
                    continue
                try:
                    gestor = gestor or abrir_gestor()
                    if nombre:
                        ordenar(gestor, nombre)
                    datos = leer(gestor)
                    datos["portada"] = self._caratula(gestor, datos)
                    fallos = 0
                except Exception:        # la sesión se cerró a mitad de la consulta
                    if gestor is not None:
                        gestor.cerrar()
                    gestor, datos, fallos = None, dict(NADA), fallos + 1
                    if fallos > 5:
                        time.sleep(min(60, fallos))
                if not mismo(self._ultimo, datos):
                    self._ultimo = datos
                    self.avisar(datos)
        finally:
            if gestor is not None:
                gestor.cerrar()
            try:
                combase.RoUninitialize()
            except Exception:
                pass

    def _caratula(self, gestor, datos):
        """La de la canción de ahora; se pide al cambiar de canción y, si aún no
        estaba (Spotify la pone un poco después del título), unas veces más."""
        clave = (datos["titulo"], datos["artista"])
        if not datos["titulo"]:
            self._portada_de, self._portada = clave, b""
            return b""
        if clave != self._portada_de:
            self._portada_de, self._portada, self._intentos = clave, b"", 0
        if not self._portada and self._intentos < 4:
            self._intentos += 1
            try:
                self._portada = portada(gestor)
            except Exception:
                registro.fallo("música: carátula")
                self._portada = b""
        return self._portada

    def orden(self, nombre):
        """"pausa", "siguiente" o "anterior"."""
        self._cola.put(nombre)
