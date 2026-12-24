"""Las ventanitas de QML que salen de la barra (panel de control, calendario, avisos, Inicio).

Cada una: sin marco, transparente por fuera (dibuja su propia forma con la del tema), pegada a
la barra donde diga `poner(ancho, alto)`, se cierra al pulsar fuera o con Esc, y si lleva un rato
cerrada se suelta entera (ventana y QML) para no ocupar memoria; al volver a abrirla se crea de
nuevo en un momento.
"""
import time

from PySide6.QtCore import (QEasingCurve, QObject, QParallelAnimationGroup, QPointF, QPropertyAnimation,
                            QSequentialAnimationGroup, Qt, QTimer, QUrl, Signal, Slot)
from PySide6.QtGui import QColor, QGuiApplication, QPainter, QRasterWindow
from PySide6.QtQml import QQmlComponent, QQmlContext
from PySide6.QtQuick import QQuickView

from . import registro, win

SUELTA_MS = 120_000
# Al abrirse, crece desde la barra como los menús de Material: la curva «enfatizada que frena».
# 2.2: además sube desde la barra (SUBE px), y lo de dentro entra escalonado (ESCALON ms entre fila y
# fila); al cerrarse baja un poco y se desvanece con la «enfatizada que acelera» (SALE_MS).
# Fluent (Windows 11, desde 2.2.1): el menú sube deslizándose (SUBE px) con la curva «decelerate», sin crecer
# ni filas escalonadas; al cerrarse vuelve a bajar con la «accelerate».
ENTRA_MS = 320
SALE_MS = 160
SUBE = 20
ESCALON = 34
ESCALONES = 7
DIRECCION = {"abajo": (0, 1), "arriba": (0, -1), "izquierda": (-1, 0), "derecha": (1, 0)}
DESDE = {"abajo": 7, "arriba": 1, "izquierda": 3, "derecha": 5}        # Item.Bottom, Top, Left, Right


def curva_material():
    """Dank Material 3 Expressive Spring (v5.0): despliegue elástico con sobreimpulso expresivo."""
    c = QEasingCurve(QEasingCurve.Type.BezierSpline)
    c.addCubicBezierSegment(QPointF(0.22, 1.24), QPointF(0.36, 1.0), QPointF(1.0, 1.0))
    return c


def curva_fluent():
    """«decelerate» de Fluent sin sobreimpulso (para animación «Suaves»)."""
    c = QEasingCurve(QEasingCurve.Type.BezierSpline)
    c.addCubicBezierSegment(QPointF(0.0, 0.0), QPointF(0.0, 1.0), QPointF(1.0, 1.0))
    return c


def curva_sale():
    """«accelerate» de Fluent."""
    c = QEasingCurve(QEasingCurve.Type.BezierSpline)
    c.addCubicBezierSegment(QPointF(0.4, 0.0), QPointF(1.0, 1.0), QPointF(1.0, 1.0))
    return c


def _filas(o):
    """Lo de dentro que entra escalonado: los hijos visibles del objeto «escalon» (si el menú lo marca)."""
    try:
        from PySide6.QtQuick import QQuickItem
        col = o.findChild(QQuickItem, "escalon")
        if col is None:
            return []
        return [h for h in col.childItems() if h.isVisible() and h.height() > 0][:ESCALONES]
    except Exception:
        return []


class Velo(QRasterWindow):
    """Lo que oscurece la pantalla detrás del menú y de la búsqueda de Omarchy: su color de fondo, a la mitad.
    No coge el foco; un clic en él cierra el menú."""

    def __init__(self, al_pulsar):
        super().__init__()
        self.setFlags(Qt.WindowType.FramelessWindowHint | Qt.WindowType.Tool | Qt.WindowType.WindowStaysOnTopHint
                      | Qt.WindowType.NoDropShadowWindowHint | Qt.WindowType.WindowDoesNotAcceptFocus)
        self.setTitle("Windows Bar Velo")
        self._al_pulsar, self._color = al_pulsar, QColor(0, 0, 0)
        self.setOpacity(0.5)

    def cubrir(self, zona, color):
        self._color = QColor(color)
        self.setGeometry(zona)
        self.show()
        self.update()

    def paintEvent(self, _):
        p = QPainter(self)
        p.fillRect(0, 0, self.width(), self.height(), self._color)
        p.end()

    def mousePressEvent(self, _):
        self._al_pulsar()


class Emergente(QObject):
    abiertaCambio = Signal(bool)

    # Con `con_velo` (una función que da el color, o "" para nada), la pantalla se oscurece detrás.
    con_velo = None
    _velo = None

    def __init__(self, motor, archivo, propiedades, titulo, foco=True):
        """`propiedades`: {nombre: objeto} que ve el QML (además de `barra`, que ya está en el motor).
        Sin `foco` (el globo de la música), la ventana sale sin quitárselo a nadie y no se cierra sola."""
        super().__init__()
        self.foco = foco
        self._motor, self._archivo, self._props, self._titulo = motor, archivo, propiedades, titulo
        self.vista, self._ctx, self._comp = None, None, None
        self._poner = None
        self._lado = None
        self.cerrado = 0.0
        self._soltar = QTimer(self, singleShot=True, interval=SUELTA_MS, timeout=self.soltar)
        self._anim = None
        self._saliendo = False

    def _crear(self):
        v = QQuickView(self._motor, None)
        v.setFlags(Qt.WindowType.FramelessWindowHint | Qt.WindowType.Tool | Qt.WindowType.WindowStaysOnTopHint
                   | Qt.WindowType.NoDropShadowWindowHint
                   | (Qt.WindowType.Widget if self.foco else Qt.WindowType.WindowDoesNotAcceptFocus))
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
        return self.vista is not None and self.vista.isVisible() and not self._saliendo

    def raiz(self):
        return self.vista.rootObject() if self.vista is not None else None

    def alternar(self, poner, lado=None):
        """Abre (o cierra, si ya estaba abierta o se acaba de cerrar con este mismo clic)."""
        if self.visible() or time.monotonic() - self.cerrado < 0.3:
            self.ocultar()
            return False
        self.mostrar(poner, lado=lado)
        return True

    def mostrar(self, poner, lado=None):
        self._soltar.stop()
        if self._saliendo:                    # se estaba cerrando: se corta la salida y vuelve a entrar
            if self._anim is not None:
                self._anim.stop()
            self._saliendo = False
        if self.vista is None:
            self._crear()
        self._poner = poner
        self._lado = lado
        self._recolocar()
        v = self.vista
        self._poner_velo()
        self._abierta(True)
        self._entrada()
        v.show()
        if not self.foco:
            try:
                win.sin_marco(int(v.winId()))
            except Exception:
                registro.fallo(self._titulo + ": sin marco")
            return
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

    def _poner_velo(self):
        color = self.con_velo() if self.con_velo else ""
        pantalla = QGuiApplication.screenAt(self.vista.geometry().center())
        if not color or pantalla is None:
            return
        if self._velo is None:
            self._velo = Velo(self.ocultar)
        self._velo.cubrir(pantalla.geometry(), color)

    def _entrada(self):
        """Crece un poco y aparece desde el lado de la barra. Sin animaciones (modo juego), de golpe."""
        o = self.raiz()
        if o is None:
            return
        if self._anim is not None:
            self._anim.stop()
        o.setProperty("opacity", 1.0)
        o.setProperty("scale", 1.0)
        o.setProperty("x", 0.0)
        o.setProperty("y", 0.0)
        animar, lado = self._animar()
        if not animar:
            return
        o.setProperty("transformOrigin", DESDE.get(lado, 7))
        dx, dy = DIRECCION.get(lado, (0, 1))
        curva = curva_material() if self._elastica() else curva_fluent()
        g = QParallelAnimationGroup(self)
        for prop, desde, hasta, ms in ((b"opacity", 0.0, 1.0, 150), (b"scale", 0.92, 1.0, ENTRA_MS),
                                       (b"x", dx * SUBE, 0.0, ENTRA_MS), (b"y", dy * SUBE, 0.0, ENTRA_MS)):
            a = QPropertyAnimation(o, prop, g)
            a.setStartValue(desde)
            a.setEndValue(hasta)
            a.setDuration(ms)
            a.setEasingCurve(curva)
            g.addAnimation(a)
        for i, h in enumerate(_filas(o)):          # cada fila aparece escalonada en cascada
            h.setProperty("opacity", 0.0)
            s = QSequentialAnimationGroup(g)
            s.addPause(35 + i * ESCALON)
            a = QPropertyAnimation(h, b"opacity", s)
            a.setStartValue(0.0)
            a.setEndValue(1.0)
            a.setDuration(220)
            a.setEasingCurve(curva_fluent())
            s.addAnimation(a)
            g.addAnimation(s)
        self._anim = g
        g.start()

    def _elastica(self):
        barra = self._props.get("barra") or self._motor.rootContext().contextProperty("barra")
        try:
            return barra is not None and barra.ajustes.get("animaciones") == "completas"
        except Exception:
            return False

    def _animar(self):
        # La barra llega en las propiedades de cada ventanita (no está en el contexto raíz del motor:
        # buscarla allí daba None y los menús nunca se animaban).
        barra = self._props.get("barra") or self._motor.rootContext().contextProperty("barra")
        try:
            animar = bool(barra.property("animar")) if barra is not None else False
            lado = self._lado or (barra.lado() if barra is not None else "abajo")
            return animar, (lado if animar else "abajo")
        except Exception:
            return False, "abajo"

    def _recolocar(self):
        o = self.raiz()
        if o is None or self._poner is None:
            return
        an, al = max(1, round(o.width())), max(1, round(o.height()))
        x, y = self._poner(an, al)
        self.vista.setGeometry(x, y, an, al)

    def _activa(self):
        if self.foco and self.vista is not None and not self.vista.isActive() and self.vista.isVisible():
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
        self.abiertaCambio.emit(si)

    def ocultar(self):
        if self._velo is not None:
            self._velo.hide()
        if self.vista is not None and self.vista.isVisible() and not self._saliendo:
            self._abierta(False)
            self.cerrado = time.monotonic()
            o = self.raiz()
            animar, lado = self._animar()
            if o is None or not animar:
                self.vista.hide()
            else:                       # baja un poco y se desvanece; luego se esconde la ventana
                if self._anim is not None:
                    self._anim.stop()
                dx, dy = DIRECCION.get(lado, (0, 1))
                g = QParallelAnimationGroup(self)
                for prop, hasta in ((b"opacity", 0.0), (b"x", dx * SUBE), (b"y", dy * SUBE), (b"scale", 0.96)):
                    a = QPropertyAnimation(o, prop, g)
                    a.setEndValue(hasta)
                    a.setDuration(SALE_MS)
                    a.setEasingCurve(curva_sale())
                    g.addAnimation(a)
                self._saliendo = True
                g.finished.connect(self._fin_salida)
                self._anim = g
                g.start()
        self._soltar.start()

    def _fin_salida(self):
        self._saliendo = False
        if self.vista is not None and self.cerrado and time.monotonic() - self.cerrado < 2:
            if not (self.raiz() is not None and self.raiz().property("abierta")):
                self.vista.hide()

    def soltar(self):
        """Lleva un rato cerrada: fuera la ventana y su QML."""
        v = self.vista
        if v is None or v.isVisible():
            return
        self.vista = None
        if self._velo is not None:
            self._velo.deleteLater()
            self._velo = None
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
