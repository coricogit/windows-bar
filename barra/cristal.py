"""Vidrio de Windows (2.3): lo de detrás de la barra, difuminado de verdad, también las ventanas.

Windows solo difumina ventanas enteras y sin capa (la barra es una ventana con capa que ocupa todo el
borde, y una región recortada no le vale al acrílico). Así que detrás de cada pieza de la barra (la
píldora o cada isla) va una ventanita propia, sin capa, con el acrílico de Windows (el de la barra de
tareas y el menú Inicio). Sus esquinas las redondea Windows (8 px), y se mete un poco hacia dentro para
no asomar por la curva de la pieza; la pieza, translúcida, se pinta encima.
"""
import ctypes
import math
from ctypes import wintypes as w

from PySide6.QtCore import QRect, Qt
from PySide6.QtGui import QGuiApplication
from PySide6.QtWidgets import QWidget

from . import registro

user32 = ctypes.windll.user32
dwm = ctypes.windll.dwmapi


class _ACCENT(ctypes.Structure):
    _fields_ = [("AccentState", ctypes.c_int), ("AccentFlags", ctypes.c_int),
                ("GradientColor", ctypes.c_uint), ("AnimationId", ctypes.c_int)]


class _WCAD(ctypes.Structure):
    _fields_ = [("Attribute", ctypes.c_int), ("Data", ctypes.c_void_p), ("SizeOfData", ctypes.c_size_t)]


user32.SetWindowCompositionAttribute.argtypes = (w.HWND, ctypes.POINTER(_WCAD))
user32.SetWindowPos.argtypes = (w.HWND, w.HWND, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int, w.UINT)

ACRILICO = 4                 # ACCENT_ENABLE_ACRYLICBLURBEHIND
WCA_ACCENT_POLICY = 19
DWMWA_WINDOW_CORNER_PREFERENCE, DWMWA_BORDER_COLOR = 33, 34
SWP = 0x0001 | 0x0002 | 0x0010          # sin mover, sin cambiar el tamaño, sin activar


def radio_windows(radio):
    """El redondeo que pone Windows (0, 4 u 8 px) y su preferencia de esquinas."""
    if radio < 2:
        return 0, 1          # DWMWCP_DONOTROUND
    if radio < 8:
        return 4, 3          # DWMWCP_ROUNDSMALL
    return 8, 2              # DWMWCP_ROUND


def hacia_dentro(radio):
    """Cuánto meter el vidrio para que su esquina (la de Windows) no asome por la curva de la pieza:
    el círculo de su esquina dentro del de la pieza."""
    r, _ = radio_windows(radio)
    return max(0, math.ceil((radio - r) * (1 - 1 / math.sqrt(2)))) + (1 if radio >= 2 else 0)


def caja(x, y, an, al, radio):
    """El rectángulo del vidrio de una pieza (en las mismas coordenadas)."""
    d = hacia_dentro(radio)
    return QRect(round(x + d), round(y + d), max(1, round(an - 2 * d)), max(1, round(al - 2 * d)))


def _color(argb):
    """#AARRGGBB (o #RRGGBB) → el AABBGGRR que quiere Windows."""
    s = argb.lstrip("#")
    if len(s) == 6:
        s = "FF" + s
    a, r, g, b = (int(s[i:i + 2], 16) for i in (0, 2, 4, 6))
    return (a << 24) | (b << 16) | (g << 8) | r


class _Hoja(QWidget):
    """Una ventanita de vidrio: no se activa, no lleva sombra ni borde, no se ve en Alt+Tab."""

    def __init__(self):
        super().__init__(None, Qt.WindowType.FramelessWindowHint | Qt.WindowType.Tool
                         | Qt.WindowType.WindowStaysOnTopHint | Qt.WindowType.NoDropShadowWindowHint
                         | Qt.WindowType.WindowDoesNotAcceptFocus)
        self.setAttribute(Qt.WidgetAttribute.WA_NoSystemBackground)
        self.setAttribute(Qt.WidgetAttribute.WA_ShowWithoutActivating)
        self.setWindowTitle("Vidrio de Windows Bar")
        self._tinte, self._esquina = None, None

    def hwnd(self):
        return w.HWND(int(self.winId()))

    def poner(self, rect, tinte, esquina):
        pant = QGuiApplication.screenAt(rect.center())
        if not self.isVisible():
            self.setGeometry(rect)
            self.show()
            if pant is not None and self.windowHandle() is not None:
                self.windowHandle().setScreen(pant)
            if self.geometry() != rect:
                self.setGeometry(rect)
        elif self.geometry() != rect:
            if pant is not None and self.windowHandle() is not None and self.windowHandle().screen() != pant:
                self.windowHandle().setScreen(pant)
            self.setGeometry(rect)
        h = self.hwnd()
        if esquina != self._esquina:
            self._esquina = esquina
            v = ctypes.c_int(esquina)
            dwm.DwmSetWindowAttribute(h, DWMWA_WINDOW_CORNER_PREFERENCE, ctypes.byref(v), 4)
            v = ctypes.c_uint(0xFFFFFFFE)                      # sin el filo gris de Windows 11
            dwm.DwmSetWindowAttribute(h, DWMWA_BORDER_COLOR, ctypes.byref(v), 4)
        if tinte != self._tinte:
            self._tinte = tinte
            a = _ACCENT(ACRILICO, 2, tinte, 0)
            d = _WCAD(WCA_ACCENT_POLICY, ctypes.cast(ctypes.pointer(a), ctypes.c_void_p), ctypes.sizeof(a))
            user32.SetWindowCompositionAttribute(h, ctypes.byref(d))


class Cristal:
    """El vidrio de una barra (un panel): una hoja por pieza, justo debajo de la ventana de la barra."""

    def __init__(self):
        self._hojas = []
        self._ultimo = None

    def poner(self, barra_hwnd, piezas, tinte):
        """`piezas`: [(QRect en coordenadas de pantalla, radio)]. Vacío: sin vidrio."""
        try:
            clave = (barra_hwnd, tuple((r.x(), r.y(), r.width(), r.height(), rad) for r, rad in piezas), tinte)
            if clave == self._ultimo and all(h.isVisible() for h in self._hojas[:len(piezas)]):
                return
            self._ultimo = clave
            while len(self._hojas) < len(piezas):
                self._hojas.append(_Hoja())
            col = _color(tinte)
            for hoja, (rect, radio) in zip(self._hojas, piezas):
                hoja.poner(rect, col, radio_windows(radio)[1])
                # Justo debajo de la barra (las dos «siempre encima»): nada se mete entre ellas.
                user32.SetWindowPos(hoja.hwnd(), w.HWND(barra_hwnd), 0, 0, 0, 0, SWP)
            for hoja in self._hojas[len(piezas):]:
                hoja.hide()
        except Exception:
            registro.fallo("vidrio de Windows")

    def quitar(self):
        self._ultimo = None
        for hoja in self._hojas:
            hoja.hide()

    def cerrar(self):
        self._ultimo = None
        for hoja in self._hojas:
            hoja.close()
            hoja.deleteLater()
        self._hojas = []
