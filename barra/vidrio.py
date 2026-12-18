"""Lectura del fondo de escritorio y el acrílico de los temas translúcidos.

`Fondo` pide a Windows la imagen de la capa del fondo (también la de Wallpaper
Engine), nunca de las ventanas, y guarda solo la franja que hay tras la barra.
`Acrilico` la pinta muy difuminada, con el color de la barra encima.
"""
import ctypes
import os
import threading
import time
from ctypes import wintypes as w

from PySide6.QtCore import Property, QObject, QPointF, QRect, QRectF, Qt, QTimer, Signal
from PySide6.QtGui import (QBrush, QColor, QImage, QPainter, QPainterPath,
                           QTransform)
from PySide6.QtQml import qmlRegisterType
from PySide6.QtQuick import QQuickPaintedItem

from . import registro, temas, win
from .bandeja import BITMAPINFOHEADER, gdi32, user32

user32.PrintWindow.argtypes = (w.HWND, w.HDC, w.UINT)
CADA = 1.2           # segundos entre lecturas del fondo
ACRILICO = 40        # el acrílico: el fondo reducido tantas veces y vuelto a ampliar
EXTRA = 70           # píxeles de más por arriba, para la lente
# (velo oscuro, difuminado): de más claro a más tintado.
NIVELES = {"muy_claro": (0.02, 5), "claro": (0.10, 7), "normal": (0.20, 9), "tintado": (0.36, 11),
           "muy_tintado": (0.56, 13)}
NOMBRES = {"muy_claro": "Muy claro", "claro": "Claro", "normal": "Predeterminado", "tintado": "Tintado",
           "muy_tintado": "Muy tintado"}


def difuminar(img, radio):
    k = max(2, radio)
    chica = img.scaled(max(1, img.width() // k), max(1, img.height() // k), Qt.AspectRatioMode.IgnoreAspectRatio,
                       Qt.TransformationMode.SmoothTransformation)
    return chica.scaled(img.width(), img.height(), Qt.AspectRatioMode.IgnoreAspectRatio,
                        Qt.TransformationMode.SmoothTransformation)


def luminosidad(img):
    if img.isNull():
        return 0.3
    c = img.scaled(1, 1, Qt.AspectRatioMode.IgnoreAspectRatio, Qt.TransformationMode.SmoothTransformation)
    q = QColor(c.pixel(0, 0))
    return 0.2126 * q.redF() + 0.7152 * q.greenF() + 0.0722 * q.blueF()


class _Lienzo:
    """Un mapa de bits del tamaño del fondo; solo existe mientras se lee."""

    def __init__(self, ancho, alto):
        self.ancho, self.alto = ancho, alto
        info = BITMAPINFOHEADER(ctypes.sizeof(BITMAPINFOHEADER), ancho, -alto, 1, 32, 0, 0, 0, 0, 0, 0)
        self.bits = ctypes.c_void_p()
        self.dc = gdi32.CreateCompatibleDC(None)
        self.bmp = gdi32.CreateDIBSection(self.dc, ctypes.byref(info), 0, ctypes.byref(self.bits), None, 0)
        self.viejo = gdi32.SelectObject(self.dc, self.bmp)

    def recorte(self, x, y, an, al):
        x, y = max(0, x), max(0, y)
        an, al = min(an, self.ancho - x), min(al, self.alto - y)
        if an <= 0 or al <= 0:
            return QImage()
        fila = self.ancho * 4
        datos = ctypes.string_at(self.bits.value + y * fila, al * fila)
        return QImage(datos, self.ancho, al, fila, QImage.Format.Format_RGB32).copy(QRect(x, 0, an, al))

    def cerrar(self):
        gdi32.SelectObject(self.dc, self.viejo)
        gdi32.DeleteObject(self.bmp)
        gdi32.DeleteDC(self.dc)


def capa_fondo():
    """La ventana que pinta el fondo de escritorio, o None."""
    progman = win.user32.FindWindowExW(None, None, "Progman", None)
    for padre in (progman, None):
        h = win.user32.FindWindowExW(padre, None, "WorkerW", None)
        while h:
            if win.user32.IsWindowVisible(h) and not win.user32.FindWindowExW(h, None, "SHELLDLL_DefView", None):
                return h
            h = win.user32.FindWindowExW(padre, h, "WorkerW", None)
    return None


def foto_escritorio(x, y, an, al):
    """Un trozo del fondo de escritorio (coordenadas físicas de la pantalla), sin ventanas
    encima; si Windows no da la capa, la parte de abajo de la imagen de fondo. Para la
    vista previa del menú: se pide una vez al abrirlo."""
    h = capa_fondo()
    img = QImage()
    if h:
        r = w.RECT()
        user32.GetWindowRect(h, ctypes.byref(r))
        ancho, alto = r.right - r.left, r.bottom - r.top
        if ancho > 0 and alto > 0:
            lienzo = _Lienzo(ancho, alto)
            try:
                if user32.PrintWindow(h, lienzo.dc, 2):
                    img = lienzo.recorte(x - r.left, y - r.top, an, al)
            finally:
                lienzo.cerrar()
    if img.isNull() or luminosidad(img) < 0.004:
        img = Fondo._de_archivo(an, al)
    return img


class Fondo(QObject):
    cambio = Signal()

    def __init__(self):
        super().__init__()
        self.franjas = {}        # (x, y, ancho, alto) global -> {"nitida", "difusa"}
        self.zonas = []
        self.nivel = "normal"
        self.activo = False      # solo con un tema de vidrio a la vista
        self._huella = {}
        self._cerrojo = threading.Lock()
        self._despierta = threading.Event()
        self._hilo = None

    def poner(self, zonas, nivel, activo):
        """`zonas`: rectángulos globales (x, y, ancho, alto) de las barras."""
        if (zonas, nivel, activo) == (self.zonas, self.nivel, self.activo):
            return
        self.zonas, self.nivel, self.activo = zonas, nivel, activo
        self._huella.clear()
        if activo and not self._hilo:
            self._hilo = threading.Thread(target=self._seguir, daemon=True)
            self._hilo.start()
        self._despierta.set()

    def _seguir(self):
        quieto = 0
        while True:
            if self.activo:
                try:
                    if self.leer():
                        self.cambio.emit()
                        quieto = 0
                    else:
                        quieto += 1
                except Exception:          # un fallo aquí solo deja el fondo anterior
                    registro.fallo("vidrio: leer el fondo")
                # Fondo quieto: cada vez se mira menos, hasta cada 6 s.
                self._despierta.wait(min(6, CADA * (1 + quieto / 2)))
            else:
                self._despierta.wait()
            self._despierta.clear()

    def leer(self):
        """Actualiza las franjas. Devuelve si algo cambió."""
        h = capa_fondo()
        r = w.RECT()
        if h:
            win.user32.GetWindowRect(h, ctypes.byref(r))
        ancho, alto = r.right - r.left, r.bottom - r.top
        # El escritorio entero (8 MB a 1920×1080) solo mientras se recortan las franjas: guardarlo
        # entre lectura y lectura ocupaba esa memoria todo el rato para usar unas pocas filas.
        recortes, zonas = {}, list(self.zonas)       # las mismas en las dos vueltas
        if ancho > 0 and alto > 0:
            lienzo = _Lienzo(ancho, alto)
            try:
                if user32.PrintWindow(h, lienzo.dc, 2):      # RENDERFULLCONTENT
                    for z in zonas:
                        x, y, an, al = z
                        recortes[z] = lienzo.recorte(x - r.left, y - EXTRA - r.top, an, al + EXTRA)
            finally:
                lienzo.cerrar()
        cambio = False
        for z in zonas:
            x, y, an, al = z
            img = recortes.get(z, QImage())
            if img.isNull() or luminosidad(img) < 0.004:
                img = self._de_archivo(an, al + EXTRA)
            if img.isNull():
                continue
            mini = img.scaled(48, 6, Qt.AspectRatioMode.IgnoreAspectRatio, Qt.TransformationMode.SmoothTransformation)
            huella = bytes(mini.constBits())
            if self._huella.get(z) == huella:
                continue
            self._huella[z] = huella
            dif = difuminar(img, NIVELES.get(self.nivel, NIVELES["normal"])[1])
            vieja = self.franjas.get(z)
            if vieja and vieja["difusa"].size() == dif.size():      # mezcla, para que no salte
                p = QPainter(dif)
                p.setOpacity(0.4)
                p.drawImage(0, 0, vieja["difusa"])
                p.end()
            # Acrílico (temas translúcidos): tan difuminado que el fondo queda en manchas de color.
            chica = img.scaled(max(1, img.width() // ACRILICO), max(1, img.height() // ACRILICO),
                               Qt.AspectRatioMode.IgnoreAspectRatio, Qt.TransformationMode.SmoothTransformation)
            acrilica = chica.scaled(img.width(), img.height(), Qt.AspectRatioMode.IgnoreAspectRatio,
                                    Qt.TransformationMode.SmoothTransformation)
            nueva = {"nitida": difuminar(img, 2), "difusa": dif, "acrilica": acrilica}
            with self._cerrojo:
                self.franjas = {**{k: v for k, v in self.franjas.items() if k in self.zonas}, z: nueva}
            cambio = True
        return cambio

    _archivo = (None, QImage())          # (ruta, fecha, ancho, alto) y su franja: sin abrir la imagen en cada vuelta

    @classmethod
    def _de_archivo(cls, an, al):
        """Si Windows no da la capa: la parte de abajo de la imagen de fondo."""
        ruta = temas.imagen_fondo(True) or ""
        try:
            clave = (ruta, os.path.getmtime(ruta), an, al) if ruta else None
        except OSError:
            clave = None
        if clave is not None and cls._archivo[0] == clave:
            return cls._archivo[1]
        img = QImage(ruta)
        if not img.isNull():
            img = img.scaledToWidth(an, Qt.TransformationMode.SmoothTransformation)
            img = img.copy(0, max(0, img.height() - al), an, al).convertToFormat(QImage.Format.Format_RGB32)
        cls._archivo = (clave, img)
        return img

    def franja(self, x, y):
        with self._cerrojo:
            for (zx, zy, an, al), f in self.franjas.items():
                if zx <= x < zx + an and zy - EXTRA <= y < zy + al:
                    return (zx, zy), f
        return None, None


fondo = None          # lo pone la barra al arrancar


def acrilico_menu(img):
    """El acrílico de un menú: el escritorio en manchas suaves de color. En dos pasos (a 1/24 y a 1/4)
    para que no se noten los cuadros al ampliar tanto."""
    if img.isNull():
        return img
    an, al = img.width(), img.height()
    t = Qt.TransformationMode.SmoothTransformation
    x = img.scaled(max(1, an // 24), max(1, al // 24), Qt.AspectRatioMode.IgnoreAspectRatio, t)
    x = x.scaled(max(1, an // 4), max(1, al // 4), Qt.AspectRatioMode.IgnoreAspectRatio, t)
    return x.scaled(an, al, Qt.AspectRatioMode.IgnoreAspectRatio, t)


class Acrilico(QQuickPaintedItem):
    """Lo que hay detrás de una barra translúcida, muy difuminado (como el acrílico de
    Windows), con el color de la barra encima. Opaco: va bajo el contenido y tapa el
    relleno de su pieza, así que pinta él mismo ese color (`tinte`).

    Con `propia` (los menús: sonido, iconos ocultos, Inicio...): no usa la franja de la barra,
    sino una foto de tu escritorio justo detrás de él, hecha al abrirse, en otro hilo."""
    cambio = Signal()
    _foto = Signal(object, object)          # (clave, imagen difuminada), desde el hilo de la foto

    def __init__(self, parent=None):
        super().__init__(parent)
        self._tinte = QColor(32, 32, 32, 180)
        self._fuerza = 1.0                           # 0: lo de detrás tal cual; 1: todo difuminado
        self._radios = [0.0, 0.0, 0.0, 0.0]          # arriba izq., arriba der., abajo der., abajo izq.
        self._medido = None
        self._propia = False
        self._img, self._clave, self._pedida = QImage(), None, None
        self._abierto = False                        # propia: el menú estaba a la vista en la última vuelta
        self._t = QTimer(self, interval=600, timeout=self._mirar)      # se mueve al crecer las vecinas
        self._t.start()
        self.setAntialiasing(True)
        self.cambio.connect(self.update)
        self._foto.connect(self._poner_foto)
        if fondo:
            fondo.cambio.connect(self.update)

    def _get_propia(self):
        return self._propia

    def _set_propia(self, v):
        v = bool(v)
        if v != self._propia:
            self._propia = v
            self._medido = None
            self._t.setInterval(150 if v else 600)     # un menú: la foto en cuanto se abre
            self.cambio.emit()
            self._mirar()

    propia = Property(bool, _get_propia, _set_propia, notify=cambio)

    def _pedir_foto(self, x, y, an, al):
        v = self.window()
        f = v.devicePixelRatio() if v is not None else 1.0
        clave = (round(x * f), round(y * f), max(1, round(an * f)), max(1, round(al * f)))
        if clave in (self._clave, self._pedida):
            return
        self._pedida = clave

        def hacer():
            try:
                img = acrilico_menu(foto_escritorio(*clave))
            except Exception:
                registro.fallo("vidrio: foto del menú")
                img = QImage()
            try:
                self._foto.emit(clave, img)
            except RuntimeError:          # el menú ya se soltó
                pass
        threading.Thread(target=hacer, daemon=True).start()

    def _poner_foto(self, clave, img):
        if clave != self._pedida:         # llegó tarde: ya se pidió otra
            return
        self._pedida = None
        self._clave, self._img = clave, img
        self.update()

    def _get_tinte(self):
        return self._tinte

    def _set_tinte(self, v):
        v = QColor(v)
        if v != self._tinte:
            self._tinte = v
            self.cambio.emit()

    tinte = Property(QColor, _get_tinte, _set_tinte, notify=cambio)

    def _get_fuerza(self):
        return self._fuerza

    def _set_fuerza(self, v):
        v = max(0.0, min(1.0, float(v)))
        if v != self._fuerza:
            self._fuerza = v
            self.cambio.emit()

    # Con poca opacidad, el difuminado se ve menos: la barra sigue pareciendo transparente.
    fuerza = Property(float, _get_fuerza, _set_fuerza, notify=cambio)

    def _get_radios(self):
        return self._radios

    def _set_radios(self, v):
        v = [float(x) for x in (list(v) + [0, 0, 0, 0])[:4]]
        if v != self._radios:
            self._radios = v
            self.cambio.emit()

    radios = Property("QVariantList", _get_radios, _set_radios, notify=cambio)

    def _posicion(self):
        if self.window() and self.window().x() < -5000:      # --vista y el estudio, fuera de la pantalla
            p = self.mapToScene(QPointF(0, 0))
            z = fondo.zonas[0] if fondo and fondo.zonas else (0, 0)
            return z[0] + p.x(), z[1] + p.y()
        p = self.mapToGlobal(QPointF(0, 0))
        return p.x(), p.y()

    def _mirar(self):
        if not self.isVisible():
            return
        if self._propia:
            abierto = self.window() is not None and self.window().isVisible()
            if abierto and not self._abierto:        # se acaba de abrir: otra foto (lo de detrás pudo cambiar)
                self._medido = self._clave = None
            self._abierto = abierto
            if not abierto:
                return
        ahora = tuple(round(x) for x in self._posicion()) + (round(self.width()), round(self.height()))
        if ahora != self._medido:
            self._medido = ahora
            if self._propia and ahora[2] > 1 and ahora[3] > 1:
                self._pedir_foto(*ahora)
            self.update()

    def paint(self, p):
        an, al = self.width(), self.height()
        if an < 2 or al < 2:
            return
        p.setRenderHint(QPainter.RenderHint.Antialiasing)
        p.setRenderHint(QPainter.RenderHint.SmoothPixmapTransform)
        p.setPen(Qt.PenStyle.NoPen)
        forma = camino_esquinas(QRectF(0, 0, an, al), self._radios)
        if self._propia:
            tinte = QColor(self._tinte)
            if self._img.isNull():            # la foto aún no ha llegado: casi opaco, nunca transparente
                tinte.setAlphaF(max(tinte.alphaF(), 0.96))
            else:
                p.save()
                p.setClipPath(forma)
                p.drawImage(QRectF(0, 0, an, al), self._img)
                p.restore()
            p.setBrush(tinte)
            p.drawPath(forma)
            return
        gx, gy = self._posicion()
        zona, f = fondo.franja(gx + an / 2, gy + al / 2) if fondo else (None, None)
        if f and "acrilica" in f:
            b = QBrush(f["acrilica"])
            t = QTransform()
            t.translate(zona[0] - gx, zona[1] - EXTRA - gy)
            b.setTransform(t)
            p.setOpacity(self._fuerza)              # lo que no tapa deja ver lo de detrás, nítido
            p.setBrush(b)
            p.drawPath(forma)
            p.setOpacity(1)
        else:                                         # aún sin fondo: solo el color de la barra
            p.setBrush(self._tinte)
            p.drawPath(forma)
            return
        p.setBrush(self._tinte)
        p.drawPath(forma)


def camino_esquinas(caja, radios):
    """Un rectángulo con un radio por esquina: arriba izq., arriba der., abajo der., abajo izq."""
    x, y, an, al = caja.x(), caja.y(), caja.width(), caja.height()
    lim = min(an, al) / 2
    a, b, c, d = (max(0.0, min(lim, r)) for r in radios)
    cam = QPainterPath()
    cam.moveTo(x + a, y)
    cam.lineTo(x + an - b, y)
    if b:
        cam.arcTo(x + an - 2 * b, y, 2 * b, 2 * b, 90, -90)
    cam.lineTo(x + an, y + al - c)
    if c:
        cam.arcTo(x + an - 2 * c, y + al - 2 * c, 2 * c, 2 * c, 0, -90)
    cam.lineTo(x + d, y + al)
    if d:
        cam.arcTo(x, y + al - 2 * d, 2 * d, 2 * d, 270, -90)
    cam.lineTo(x, y + a)
    if a:
        cam.arcTo(x, y, 2 * a, 2 * a, 180, -90)
    cam.closeSubpath()
    return cam


def registrar_tipo():
    qmlRegisterType(Acrilico, "BarraTemas", 1, 0, "Acrilico")


if __name__ == "__main__":
    t = time.perf_counter()
    print(capa_fondo(), time.perf_counter() - t)
