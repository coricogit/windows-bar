"""Las ventanitas de QML que salen de la barra (panel de control, calendario, avisos, Inicio).

Cada una: sin marco, transparente por fuera (dibuja su propia forma con la del tema), pegada a
la barra donde diga `poner(ancho, alto)`, se cierra al pulsar fuera o con Esc, y si lleva un rato
cerrada se suelta entera (ventana y QML) para no ocupar memoria; al volver a abrirla se crea de
nuevo en un momento.
"""
import time

from PySide6.QtCore import (QEasingCurve, QObject, QParallelAnimationGroup, QPointF, QPropertyAnimation, Qt, QTimer,
                            QUrl, Slot)
from PySide6.QtGui import QColor
from PySide6.QtQml import QQmlComponent, QQmlContext
from PySide6.QtQuick import QQuickView

from . import registro, win

SUELTA_MS = 120_000
# Al abrirse, crece desde la barra como los menús de Material: la curva «enfatizada que frena».
ENTRA_MS = 380
DESDE = {"abajo": 7, "arriba": 1, "izquierda": 3, "derecha": 5}        # Item.Bottom, Top, Left, Right


def curva_material():
    c = QEasingCurve(QEasingCurve.Type.BezierSpline)
    c.addCubicBezierSegment(QPointF(0.05, 0.7), QPointF(0.1, 1.0), QPointF(1.0, 1.0))
    return c


class Emergente(QObject):
    def __init__(self, motor, archivo, propiedades, titulo):
        """`propiedades`: {nombre: objeto} que ve el QML (además de `barra`, que ya está en el motor)."""
        super().__init__()
        self._motor, self._archivo, self._props, self._titulo = motor, archivo, propiedades, titulo
        self.vista, self._ctx, self._comp = None, None, None
        self._poner = None
        self.cerrado = 0.0
        self._soltar = QTimer(self, singleShot=True, interval=SUELTA_MS, timeout=self.soltar)
        self._anim = None

    def _crear(self):
        v = QQuickView(self._motor, None)
        v.setFlags(Qt.WindowType.FramelessWindowHint | Qt.WindowType.Tool | Qt.WindowType.WindowStaysOnTopHint
                   | Qt.WindowType.NoDropShadowWindowHint)
        v.setColor(QColor(0, 0, 0, 0))
        v.setTitle(self._titulo)
        ctx = QQmlContext(self._motor.rootContext())
        for k, o in {**self._props, "ventana": self}.items():       # `ventana.cerrar()` la cierra desde QML
            ctx.setContextProperty(k, o)
        comp = QQmlComponent(self._motor, QUrl.fromLocalFile(self._archivo))
        obj = comp.create(ctx)
        if obj is None:
            raise RuntimeError(self._titulo + ": " + "; ".join(e.toString() for e in comp.errors()))
        v.setContent(QUrl(), comp, obj)
        v.setResizeMode(QQuickView.ResizeMode.SizeViewToRootObject)
        v.activeChanged.connect(self._activa)
        obj.widthChanged.connect(self._recolocar)
        obj.heightChanged.connect(self._recolocar)
        self.vista, self._ctx, self._comp = v, ctx, comp

    def visible(self):
        return self.vista is not None and self.vista.isVisible()

    def raiz(self):
        return self.vista.rootObject() if self.vista is not None else None

    def alternar(self, poner):
        """Abre (o cierra, si ya estaba abierta o se acaba de cerrar con este mismo clic)."""
        if self.visible() or time.monotonic() - self.cerrado < 0.3:
            self.ocultar()
            return False
        self.mostrar(poner)
        return True

    def mostrar(self, poner):
        self._soltar.stop()
        if self.vista is None:
            self._crear()
        self._poner = poner
        self._recolocar()
        v = self.vista
        self._abierta(True)
        self._entrada()
        v.show()
        v.requestActivate()
        try:
            if not win.user32.SetForegroundWindow(int(v.winId())):
                # Abierta con el teclado (la tecla Windows): Windows no deja pasar al frente sin una tecla
                # de por medio; la misma que usa win.activate.
                win.user32.keybd_event(0x12, 0, 0, 0)
                win.user32.keybd_event(0x12, 0, 2, 0)
                win.user32.SetForegroundWindow(int(v.winId()))
            win.sin_marco(int(v.winId()))
        except Exception:
            registro.fallo(self._titulo + ": primer plano")

    def _entrada(self):
        """Crece un poco y aparece desde el lado de la barra. Sin animaciones (modo juego), de golpe."""
        o = self.raiz()
        if o is None:
            return
        if self._anim is not None:
            self._anim.stop()
        o.setProperty("opacity", 1.0)
        o.setProperty("scale", 1.0)
        barra = self._motor.rootContext().contextProperty("barra")
        try:
            animar = bool(barra.property("animar")) if barra is not None else False
            lado = barra.ajustes["posicion"] if animar else "abajo"
        except Exception:
            animar, lado = False, "abajo"
        if not animar:
            return
        o.setProperty("transformOrigin", DESDE.get(lado, 7))
        g = QParallelAnimationGroup(self)
        for prop, desde, ms in ((b"opacity", 0.0, 200), (b"scale", 0.92, ENTRA_MS)):
            a = QPropertyAnimation(o, prop, g)
            a.setStartValue(desde)
            a.setEndValue(1.0)
            a.setDuration(ms)
            a.setEasingCurve(curva_material())
            g.addAnimation(a)
        self._anim = g
        g.start()

    def _recolocar(self):
        o = self.raiz()
        if o is None or self._poner is None:
            return
        an, al = max(1, round(o.width())), max(1, round(o.height()))
        x, y = self._poner(an, al)
        self.vista.setGeometry(x, y, an, al)

    def _activa(self):
        if self.vista is not None and not self.vista.isActive() and self.vista.isVisible():
            self.ocultar()

    @Slot()
    def cerrar(self):
        self.ocultar()

    def _abierta(self, si):
        """Para el QML que lo quiera (`property bool abierta`): volver a empezar al abrirse, y no
        mover nada mientras está cerrada (la raíz sigue «visible» aunque la ventana no)."""
        o = self.raiz()
        if o is not None and o.property("abierta") is not None:
            o.setProperty("abierta", si)

    def ocultar(self):
        if self.vista is not None and self.vista.isVisible():
            self._abierta(False)
            self.vista.hide()
            self.cerrado = time.monotonic()
        self._soltar.start()

    def soltar(self):
        """Lleva un rato cerrada: fuera la ventana y su QML."""
        v = self.vista
        if v is None or v.isVisible():
            return
        self.vista = None
        try:
            v.setContent(QUrl(), None, None)
            v.deleteLater()
            for o in (self._comp, self._ctx):
                if o is not None:
                    o.deleteLater()
        except Exception:
            registro.fallo(self._titulo + ": soltar")
        self._ctx = self._comp = None
        self._motor.trimComponentCache()
