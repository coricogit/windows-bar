"""Vista previa al pasar el ratón: una miniatura en vivo por cada ventana del
grupo. Las dibuja el propio Windows (DWM), así que aquí no se captura nada.

Debajo de cada miniatura, una fila con el volumen del programa (si tiene sonido
abierto) y «Fijar arriba» (la ventana siempre visible). Si el programa es el que pone
la música de Windows (Spotify, el navegador...), otra con la canción y anterior,
pausa o seguir y siguiente.

2.1.3: a juego con los menús: esquinas redondeadas de Windows 11, borde suave con un filo
de luz arriba, el icono del programa junto al título, tarjetas en cápsula al pasar el
ratón y la X y la chincheta en su círculo.

2.3, como la maqueta: cada ventana en su tarjeta (8 px), arriba el icono, el título y la X; la miniatura
sobre un fondo suave de 4 px; y la música, en una pastilla con anterior, pausa y siguiente en el centro."""
import ctypes
from ctypes import wintypes as w

from PySide6.QtCore import QEasingCurve, QPoint, QPointF, QPropertyAnimation, QRect, QRectF, Qt, QTimer
from PySide6.QtGui import QColor, QFont, QFontMetrics, QPainter, QPen, QPolygonF
from PySide6.QtWidgets import QWidget

from . import registro, temas, win

dwm = win.dwmapi
ANCHO, ALTO, MARGEN, CABEZA, HUECO = 224, 128, 8, 38, 8          # tarjetas de 240 (224 + 2 × 8)
MIN_ANCHO, LISTA_ANCHO = 150, 320
ACCIONES = 30          # la fila de debajo de cada miniatura
BORDE = 6              # aire entre las tarjetas y el borde de la ventanita
MUSICA = 44            # la fila de la música: su pastilla (36) y el aire de abajo
PASTILLA = 36
BOTON_MUSICA = 32
X_ANCHO, X_ALTO = 24, 22   # la X de cerrar
GLIFOS = {"anterior": "\uE892", "pausa": "\uE769", "seguir": "\uE768", "siguiente": "\uE893"}
ICONO = 16             # el icono del programa, junto al título
BOTON = 22             # «Fijar arriba»


class PROPS(ctypes.Structure):
    _pack_ = 1
    _fields_ = [("dwFlags", w.DWORD), ("rcDestination", w.RECT), ("rcSource", w.RECT),
                ("opacity", ctypes.c_ubyte), ("fVisible", w.BOOL), ("fSourceClientAreaOnly", w.BOOL)]


dwm.DwmRegisterThumbnail.argtypes = (w.HWND, w.HWND, ctypes.POINTER(ctypes.c_void_p))
dwm.DwmUnregisterThumbnail.argtypes = (ctypes.c_void_p,)
dwm.DwmQueryThumbnailSourceSize.argtypes = (ctypes.c_void_p, ctypes.POINTER(w.SIZE))
dwm.DwmUpdateThumbnailProperties.argtypes = (ctypes.c_void_p, ctypes.POINTER(PROPS))


def encajar(ancho, alto, max_ancho=ANCHO, max_alto=ALTO):
    """Tamaño de la miniatura, con la misma proporción y sin agrandar."""
    if ancho <= 0 or alto <= 0:
        return 0, 0
    k = min(max_ancho / ancho, max_alto / alto, 1)
    return max(1, round(ancho * k)), max(1, round(alto * k))


def disponer(tamanos, max_ancho, extra=0):
    """Dónde va cada ventana. `tamanos` son los de las ventanas reales ((0, 0)
    si no hay imagen). Devuelve (tarjetas, miniaturas, ancho, alto): una fila de
    miniaturas, más pequeñas si hace falta, o una lista si no caben. `extra`: alto de
    la fila de acciones bajo cada miniatura (solo en la fila, no en la lista)."""
    n = len(tamanos)
    minis = []
    if n == 1:
        escalas = [1]
    else:
        escalas = [1, 0.85, 0.7]
    for k in escalas:
        minis = [encajar(a, b, ANCHO * k, ALTO * k) for a, b in tamanos]
        anchos = [max(m[0], MIN_ANCHO) + 2 * MARGEN for m in minis]
        total = sum(anchos) + HUECO * (n - 1)
        if total <= max_ancho:
            alto_mini = max((m[1] for m in minis), default=0)
            alto = CABEZA + (alto_mini + MARGEN if alto_mini else 0) + extra
            tarjetas, rects, x = [], [], 0
            for an, (ma, mb) in zip(anchos, minis):
                tarjetas.append(QRect(x, 0, an, alto))
                rects.append(QRect(x + (an - ma) // 2, CABEZA + (alto_mini - mb) // 2, ma, mb) if mb else QRect())
                x += an + HUECO
            return tarjetas, rects, total, alto
    ancho = min(LISTA_ANCHO, max_ancho)
    return [QRect(0, i * CABEZA, ancho, CABEZA) for i in range(n)], [QRect()] * n, ancho, n * CABEZA


def es_su_musica(app, exe):
    """¿Pone `exe` la música de Windows? `app` es su SourceAppUserModelId: «Spotify.exe», «Chrome»,
    «MSEdge» o el de la Tienda («SpotifyAB.SpotifyMusic_...!Spotify»)."""
    nombre = ((exe or "").replace("/", "\\").rsplit("\\", 1)[-1]).lower()
    if nombre.endswith(".exe"):
        nombre = nombre[:-4]
    app = (app or "").lower()
    if not nombre or not app:
        return False
    if app.endswith(".exe"):
        return app[:-4].rsplit("\\", 1)[-1] == nombre
    return nombre in app.replace("!", ".").replace("_", ".").split(".") or app == nombre


def fila_musica(t, alto=MUSICA):
    """Las partes de la fila de la música, al pie de la tarjeta `t`: (pastilla, {orden: botón}). Los tres
    botones, en el centro de la pastilla (como en la maqueta)."""
    pastilla = QRect(t.left() + MARGEN, t.bottom() - alto + 1, t.width() - 2 * MARGEN, PASTILLA)
    y = pastilla.top() + (PASTILLA - 28) // 2
    hueco = 14
    x = pastilla.center().x() - (3 * BOTON_MUSICA + 2 * hueco) // 2
    botones = {}
    for i, nombre in enumerate(("anterior", "pausa", "siguiente")):
        botones[nombre] = QRect(x + i * (BOTON_MUSICA + hueco), y, BOTON_MUSICA, 28)
    return pastilla, {k: botones[k] for k in ("siguiente", "pausa", "anterior")}


def fila_acciones(t, extra=ACCIONES):
    """Las partes de la fila de acciones de la tarjeta `t`: (altavoz, barra del volumen, fijar)."""
    fila = QRect(t.left(), t.bottom() - extra + 1, t.width(), extra)
    fijar = QRect(fila.right() - MARGEN - BOTON + 1, fila.top() + (extra - BOTON) // 2, BOTON, BOTON)
    altavoz = QRect(fila.left() + MARGEN, fila.top(), 18, extra)
    barra = QRect(altavoz.right() + 7, fila.top(), max(10, fijar.left() - altavoz.right() - 7 - 46), extra)
    return altavoz, barra, fijar


def nivel_en(barra, x):
    """El volumen (0-100) que corresponde a la x del ratón sobre la barra."""
    return max(0, min(100, round((x - barra.left()) * 100 / max(1, barra.width() - 1))))


class Vista(QWidget):
    def __init__(self, al_pulsar, al_cerrar, acciones=None):
        """`acciones`: {"estado": exe -> (volumen o None, suena), "volumen": (exe, nivel) -> nivel,
        "encima": hwnd -> bool, "fijar": (hwnd, si) -> bool}; sin ellas no hay fila de acciones."""
        super().__init__(None, Qt.WindowType.Tool | Qt.WindowType.FramelessWindowHint
                         | Qt.WindowType.WindowStaysOnTopHint | Qt.WindowType.WindowDoesNotAcceptFocus)
        self.setAttribute(Qt.WidgetAttribute.WA_ShowWithoutActivating)
        self.setMouseTracking(True)
        self.al_pulsar, self.al_cerrar, self.acciones = al_pulsar, al_cerrar, acciones
        self.clave, self.hwnds = "", []
        self._minis, self._tarjetas, self._titulos = [], [], []
        self._col, self._fuente, self._sitio = {}, "Segoe UI", None
        self._encima, self._en_x, self._zona = -1, False, ""
        self._exe, self._volumen, self._suena, self._fijadas, self._fila = "", None, False, [], 0
        self._icono = None              # QImage del programa (o None)
        self._musica = None             # {"titulo", "sonando"} si este programa pone la música; si no, None
        self._mus = 0                   # el alto de su fila (0 sin ella)
        self._arrastra = -1             # la tarjeta cuyo volumen se está arrastrando
        self._esconder = QTimer(self, singleShot=True, interval=220, timeout=self.ocultar)

    # ----- mostrar y ocultar -----
    def mostrar(self, clave, ventanas, poner, max_ancho, tema, exe="", icono=None, esquinas=2):
        """`ventanas` es [(hwnd, título)]; `poner(ancho, alto)` da la esquina; `exe`, el programa;
        `icono`, su QImage; `esquinas`, el redondeo de DWM de los menús (temas.forma_menus)."""
        self._esconder.stop()
        self._soltar()
        self.clave, self._sitio = clave, (poner, max_ancho, tema, exe, icono, esquinas)
        self._icono = None
        if icono is not None and not icono.isNull():
            # Reducido una vez con buen filtro a su tamaño en pantalla: el de 128 px pintado en 16 salía dentado.
            lado = max(1, round(ICONO * self.devicePixelRatioF()))
            self._icono = icono.scaled(lado, lado, Qt.AspectRatioMode.KeepAspectRatio, Qt.TransformationMode.SmoothTransformation)
            self._icono.setDevicePixelRatio(self.devicePixelRatioF())
        self.hwnds, self._titulos = [h for h, _ in ventanas], [t for _, t in ventanas]
        self._col, self._fuente = tema["colores"], tema["fuente"]
        self._encima, self._arrastra, self._zona = -1, -1, ""
        self._exe, self._volumen, self._suena = exe, None, False
        if self.acciones and exe:
            try:
                self._volumen, self._suena = self.acciones["estado"](exe)
            except Exception:
                registro.fallo("vista previa: volumen")
        self._fijadas = [self._leer_encima(h) for h in self.hwnds]
        self._musica = None
        if self.acciones and exe and "musica" in self.acciones:
            try:
                self._musica = self.acciones["musica"](exe)
            except Exception:
                registro.fallo("vista previa: música")
        tamanos = []
        for h in self.hwnds:
            mini, tam = ctypes.c_void_p(), w.SIZE()
            if dwm.DwmRegisterThumbnail(int(self.winId()), h, ctypes.byref(mini)) == 0:
                dwm.DwmQueryThumbnailSourceSize(mini, ctypes.byref(tam))
                self._minis.append(mini)
            else:
                self._minis.append(None)
            # Las minimizadas a veces solo dan su barra de título: mejor sin imagen.
            tamanos.append((tam.cx, tam.cy) if tam.cy > 60 else (0, 0))
        mus = MUSICA if self._musica else 0
        extra = (ACCIONES if self.acciones else 0) + mus
        self._tarjetas, rects, ancho, alto = disponer(tamanos, max_ancho - 2 * BORDE, extra)
        # Un poco de aire alrededor, para que las esquinas redondeadas no corten las tarjetas.
        self._tarjetas = [t.translated(BORDE, BORDE) for t in self._tarjetas]
        rects = [q.translated(BORDE, BORDE) if not q.isEmpty() else q for q in rects]
        ancho, alto = ancho + 2 * BORDE, alto + 2 * BORDE
        # En la lista (no caben las miniaturas) no hay fila de acciones.
        con_filas = bool(self._tarjetas) and self._tarjetas[0].height() > CABEZA
        self._fila = extra - mus if con_filas else 0
        self._mus = mus if con_filas else 0
        x, y = poner(ancho, alto)
        nueva = not self.isVisible()
        self.setGeometry(QRect(x, y, ancho, alto))
        if nueva and tema.get("animar", True) is not False:
            # 2.2: al aparecer sube un poco desde la barra (las miniaturas de Windows van pegadas a la ventana).
            dx, dy = {"arriba": (0, -10), "izquierda": (-10, 0), "derecha": (10, 0)}.get(tema.get("lado"), (0, 10))
            self._entra = QPropertyAnimation(self, b"pos", self)
            self._entra.setStartValue(QPoint(x + dx, y + dy))
            self._entra.setEndValue(QPoint(x, y))
            self._entra.setDuration(250)
            curva = QEasingCurve(QEasingCurve.Type.BezierSpline)            # Fluent: «decelerate»
            curva.addCubicBezierSegment(QPointF(0.0, 0.0), QPointF(0.0, 1.0), QPointF(1.0, 1.0))
            self._entra.setEasingCurve(curva)
            self.move(x + dx, y + dy)
            self._entra.start()
        self.show()
        win.esquinas(int(self.winId()), esquinas)
        r = self.devicePixelRatioF()
        for mini, q in zip(self._minis, rects):
            if mini and not q.isEmpty():
                p = PROPS(dwFlags=1 | 8 | 16, fVisible=True, fSourceClientAreaOnly=False,
                          rcDestination=w.RECT(*(round(v * r) for v in (q.left(), q.top(), q.left() + q.width(),
                                                                        q.top() + q.height()))))
                dwm.DwmUpdateThumbnailProperties(mini, ctypes.byref(p))
        self.update()

    def _leer_encima(self, h):
        try:
            return bool(self.acciones and self.acciones["encima"](h))
        except Exception:
            return False

    def quitar_muertas(self, vivas):
        """Se cerró alguna ventana: seguir con las que quedan."""
        quedan = [(h, t) for h, t in zip(self.hwnds, self._titulos) if h in vivas]
        if len(quedan) == len(self.hwnds):
            return
        if quedan:
            self.mostrar(self.clave, quedan, *self._sitio)
        else:
            self.ocultar()

    def pronto(self):
        """Se oculta enseguida, salvo que el ratón pase a la vista (o se esté arrastrando el volumen)."""
        if self.isVisible() and self._arrastra < 0:
            self._esconder.start()

    def ocultar(self):
        self._esconder.stop()
        self._soltar()
        self.hide()
        self.clave, self.hwnds, self._arrastra = "", [], -1

    def _soltar(self):
        for m in self._minis:
            if m:
                dwm.DwmUnregisterThumbnail(m)
        self._minis = []

    # ----- ratón -----
    @staticmethod
    def _zona_x(t):
        return QRect(t.right() - MARGEN - X_ANCHO + 1, t.top() + (CABEZA - X_ALTO) // 2, X_ANCHO, X_ALTO)

    def _en(self, pos):
        return next((i for i, t in enumerate(self._tarjetas) if t.contains(pos)), -1)

    def _que(self, i, pos):
        """Qué parte de la tarjeta `i` hay bajo el ratón: "x", "volumen", "fijar", "fila" o ""."""
        t = self._tarjetas[i]
        if self._zona_x(t).contains(pos):
            return "x"
        if self._mus and pos.y() > t.bottom() - self._mus:
            _, botones = fila_musica(t, self._mus)
            return next((n for n, b in botones.items() if b.contains(pos)), "fila")
        t = self._sin_musica(t)
        if self._fila and pos.y() > t.bottom() - self._fila:
            altavoz, barra, fijar = fila_acciones(t, self._fila)
            if fijar.contains(pos):
                return "fijar"
            if self._volumen is not None and (barra.adjusted(-4, 0, 4, 0).contains(pos) or altavoz.contains(pos)):
                return "volumen"
            return "fila"
        return ""

    def _sin_musica(self, t):
        """La tarjeta sin la fila de la música (la de acciones va justo encima)."""
        return QRect(t.left(), t.top(), t.width(), t.height() - self._mus)

    def orden_musica(self, nombre):
        """Anterior, pausa o siguiente; pausa cambia el botón al momento (la música tarda en contestar)."""
        if not (self.acciones and "orden" in self.acciones):
            return
        try:
            self.acciones["orden"](nombre)
        except Exception:
            registro.fallo("vista previa: música")
        if nombre == "pausa" and self._musica:
            self._musica = {**self._musica, "sonando": not self._musica.get("sonando")}
        self.update()

    def _poner_volumen(self, i, x):
        _, barra, _ = fila_acciones(self._sin_musica(self._tarjetas[i]), self._fila)
        nivel = nivel_en(barra, x)
        if nivel == self._volumen:
            return
        try:
            puesto = self.acciones["volumen"](self._exe, nivel)
        except Exception:
            registro.fallo("vista previa: poner el volumen")
            puesto = None
        if puesto is not None:
            self._volumen = puesto
            self.update()

    def enterEvent(self, e):
        self._esconder.stop()

    def leaveEvent(self, e):
        self._encima, self._en_x, self._zona = -1, False, ""
        self.update()
        self.pronto()

    def mouseMoveEvent(self, e):
        pos = e.position().toPoint()
        if self._arrastra >= 0:
            self._poner_volumen(self._arrastra, pos.x())
            return
        i = self._en(pos)
        zona = self._que(i, pos) if i >= 0 else ""
        if (i, zona) != (self._encima, self._zona):
            self._encima, self._zona, self._en_x = i, zona, zona == "x"
            self.setToolTip({"fijar": self.titulo_fijar(i), "volumen": "Volumen de este programa", "anterior": "Anterior",
                             "pausa": "Pausa" if (self._musica or {}).get("sonando") else "Seguir",
                             "siguiente": "Siguiente"}.get(zona, ""))
            self.update()

    def mousePressEvent(self, e):
        pos = e.position().toPoint()
        i = self._en(pos)
        if i < 0 or i >= len(self.hwnds):
            return
        hwnd, zona = self.hwnds[i], self._que(i, pos)
        if zona == "x" or e.button() == Qt.MouseButton.MiddleButton:
            if len(self.hwnds) == 1:
                self.ocultar()
            self.al_cerrar(hwnd)          # si quedan más, quitar_muertas la retira
        elif e.button() != Qt.MouseButton.LeftButton:
            return
        elif zona == "volumen":
            self._arrastra = i
            self._poner_volumen(i, pos.x())
        elif zona == "fijar":
            try:
                self._fijadas[i] = bool(self.acciones["fijar"](hwnd, not self._fijadas[i]))
            except Exception:
                registro.fallo("vista previa: fijar arriba")
            self.setToolTip(self.titulo_fijar(i))
            self.update()
        elif zona in ("anterior", "pausa", "siguiente"):
            self.orden_musica(zona)
        elif zona != "fila":
            self.ocultar()
            self.al_pulsar(hwnd)

    def mouseReleaseEvent(self, e):
        if self._arrastra >= 0:
            self._arrastra = -1
            self.update()
            if not self.rect().contains(e.position().toPoint()):
                self.pronto()

    def wheelEvent(self, e):
        """La rueda sobre la vista: el volumen del programa, de 5 en 5."""
        i = self._en(e.position().toPoint())
        if i < 0 or self._volumen is None or not self._fila:
            return
        _, barra, _ = fila_acciones(self._tarjetas[i], self._fila)
        paso = 5 if e.angleDelta().y() > 0 else -5
        nivel = max(0, min(100, self._volumen + paso))
        self._poner_volumen(i, barra.left() + nivel * (barra.width() - 1) / 100)

    def titulo_fijar(self, i):
        """Lo que hará el botón de la chincheta."""
        return "Dejar de fijar arriba" if 0 <= i < len(self._fijadas) and self._fijadas[i] else "Fijar arriba: siempre visible"

    # ----- dibujo -----
    def paintEvent(self, e):
        p = QPainter(self)
        c = {k: QColor(v) for k, v in self._col.items() if v}
        fondo = QColor(c["fondo"])
        fondo.setAlpha(255)
        p.fillRect(self.rect(), fondo)
        texto = QColor(c["texto"])

        def velo(a):
            k = QColor(texto)
            k.setAlphaF(a)
            return k
        p.setRenderHint(QPainter.RenderHint.Antialiasing)
        # El borde de los menús: suave (el del tema si lo tiene) y un filo de luz arriba, como el dock.
        borde = c.get("borde")
        p.setPen(QPen(borde if borde is not None and borde.alphaF() > 0.05 else velo(0.14), 1))
        p.setBrush(Qt.BrushStyle.NoBrush)
        p.drawRect(QRectF(self.rect()).adjusted(0.5, 0.5, -0.5, -0.5))
        p.setPen(QPen(QColor(255, 255, 255, 20), 1))
        p.drawLine(QPointF(12, 1.5), QPointF(self.width() - 12, 1.5))
        f = QFont(self._fuente)
        f.setPixelSize(12)
        temas.letra_windows(f)
        p.setFont(f)
        galeria = bool(self._tarjetas) and self._tarjetas[0].height() > CABEZA
        for i, t in enumerate(self._tarjetas):
            encima = i == self._encima
            # 2.3: cada ventana, en su tarjeta (8 px, como la maqueta); bajo el ratón, un tono más clara.
            p.setPen(QPen(velo(0.1 if encima else 0.06), 1))
            p.setBrush(velo(0.08 if encima else 0.035))
            p.drawRoundedRect(QRectF(t).adjusted(0.5, 0.5, -0.5, -0.5), 8, 8)
            if galeria:                                # la miniatura, sobre un fondo suave de 4 px
                alto = t.height() - CABEZA - MARGEN - self._fila - self._mus
                p.setPen(Qt.PenStyle.NoPen)
                p.setBrush(velo(0.06))
                p.drawRoundedRect(QRectF(t.left() + MARGEN, t.top() + CABEZA, t.width() - 2 * MARGEN, alto), 4, 4)
            sonido = 18 if self._suena else 0          # un altavoz junto a la X: este programa está sonando
            izq = t.left() + MARGEN
            if self._icono is not None:                # el icono del programa, antes del título
                p.drawImage(QRectF(izq, t.top() + (CABEZA - ICONO) / 2, ICONO, ICONO), self._icono)
                izq += ICONO + 8
            zona = QRect(izq, t.top(), self._zona_x(t).left() - 4 - sonido - izq, CABEZA)
            titulo = self._titulos[i] if i < len(self._titulos) else ""
            p.setPen(texto if encima else velo(0.85))
            p.drawText(zona, Qt.AlignmentFlag.AlignVCenter | Qt.AlignmentFlag.AlignLeft,
                       QFontMetrics(f).elidedText(titulo, Qt.TextElideMode.ElideRight, zona.width()))
            z = self._zona_x(t)
            en_x = encima and self._en_x
            m = QPointF(z.center())
            if en_x:                                   # la X: roja bajo el ratón, como cerrar en Windows 11
                p.setPen(Qt.PenStyle.NoPen)
                p.setBrush(QColor("#C42B1C"))
                p.drawRoundedRect(QRectF(z), 4, 4)
            if sonido:
                self._altavoz(p, QRect(z.left() - sonido - 2, t.top(), sonido, CABEZA), c["acento"], True)
            p.setPen(QPen(QColor("#FFFFFF") if en_x else (texto if encima else c["tenue"]), 1.1, Qt.PenStyle.SolidLine,
                          Qt.PenCapStyle.RoundCap))
            p.drawLine(QPointF(m.x() - 3.5, m.y() - 3.5), QPointF(m.x() + 3.5, m.y() + 3.5))
            p.drawLine(QPointF(m.x() + 3.5, m.y() - 3.5), QPointF(m.x() - 3.5, m.y() + 3.5))
            if self._fila:
                self._dibujar_fila(p, i, self._sin_musica(t), c, fondo)
            if self._mus:
                self._dibujar_musica(p, i, t, c, velo)
        p.end()

    def _dibujar_musica(self, p, i, t, c, velo):
        pastilla, botones = fila_musica(t, self._mus)
        m = self._musica or {}
        p.setPen(Qt.PenStyle.NoPen)                    # la pastilla, con los tres botones en el centro
        p.setBrush(velo(0.07))
        p.drawRoundedRect(QRectF(pastilla), 6, 6)
        f = p.font()
        g = QFont("Segoe Fluent Icons")
        g.setPixelSize(14)
        p.setFont(g)
        for nombre, b in botones.items():
            sobre = i == self._encima and self._zona == nombre
            principal = nombre == "pausa"
            if principal or sobre:                      # pausa, lleno del acento; los otros, al pasar
                p.setPen(Qt.PenStyle.NoPen)
                p.setBrush(c["acento"].lighter(112) if principal and sobre else c["acento"] if principal else velo(0.1))
                p.drawRoundedRect(QRectF(b), 4, 4)
            glifo = GLIFOS["pausa" if m.get("sonando") else "seguir"] if principal else GLIFOS[nombre]
            p.setPen(QColor("#000000" if c["acento"].lightnessF() > 0.6 else "#FFFFFF") if principal
                     else (c["texto"] if sobre else c["tenue"]))
            p.drawText(b, Qt.AlignmentFlag.AlignCenter, glifo)
        p.setFont(f)

    @staticmethod
    def _altavoz(p, r, color, ondas):
        m = QPointF(r.center())
        p.setPen(Qt.PenStyle.NoPen)
        p.setBrush(color)
        p.drawPolygon(QPolygonF([QPointF(m.x() - 6, m.y() - 2.5), QPointF(m.x() - 3, m.y() - 2.5),
                                 QPointF(m.x() + 1, m.y() - 6), QPointF(m.x() + 1, m.y() + 6),
                                 QPointF(m.x() - 3, m.y() + 2.5), QPointF(m.x() - 6, m.y() + 2.5)]))
        p.setBrush(Qt.BrushStyle.NoBrush)
        if ondas:
            p.setPen(QPen(color, 1.4))
            p.drawArc(QRectF(m.x() - 2, m.y() - 4, 8, 8), -50 * 16, 100 * 16)

    def _dibujar_fila(self, p, i, t, c, fondo):
        altavoz, barra, fijar = fila_acciones(t, self._fila)
        encima = i == self._encima
        if self._volumen is None:
            p.setPen(c["tenue"])
            p.drawText(QRect(altavoz.left(), altavoz.top(), fijar.left() - altavoz.left(), altavoz.height()),
                       Qt.AlignmentFlag.AlignVCenter | Qt.AlignmentFlag.AlignLeft, "Sin sonido abierto")
        else:
            activo = (encima and self._zona == "volumen") or self._arrastra == i
            self._altavoz(p, altavoz, c["texto"] if activo else c["tenue"], self._volumen > 0)
            m = barra.center().y()
            pista = QColor(c["texto"])
            pista.setAlphaF(0.22)
            p.setPen(Qt.PenStyle.NoPen)
            p.setBrush(pista)
            p.drawRoundedRect(QRectF(barra.left(), m - 2, barra.width(), 4), 2, 2)       # 2.3, Fluent: pista fina
            lleno = barra.width() * self._volumen / 100
            acento = c.get("acento_grafico", c["acento"])
            p.setBrush(acento)
            p.drawRoundedRect(QRectF(barra.left(), m - 2, max(4, lleno), 4), 2, 2)
            bola = QPointF(barra.left() + lleno, m)       # la bolita: un aro del fondo con su punto del acento
            p.setPen(QPen(pista, 1))
            p.setBrush(fondo)
            p.drawEllipse(bola, 8, 8)
            p.setPen(Qt.PenStyle.NoPen)
            p.setBrush(acento)
            p.drawEllipse(bola, 5.5 if activo else 4.5, 5.5 if activo else 4.5)
            p.setPen(c["tenue"])
            p.drawText(QRect(barra.right() + 7, barra.top(), 40, barra.height()),
                       Qt.AlignmentFlag.AlignVCenter | Qt.AlignmentFlag.AlignLeft, f"{self._volumen} %")
        fijada = i < len(self._fijadas) and self._fijadas[i]
        sobre = encima and self._zona == "fijar"
        if fijada or sobre:
            caja = QColor(c["acento"] if fijada else c["texto"])
            caja.setAlphaF(1.0 if fijada else 0.12)
            p.setPen(Qt.PenStyle.NoPen)
            p.setBrush(caja)
            p.drawRoundedRect(QRectF(fijar), 4, 4)
        color = QColor(fondo) if fijada else QColor(c["texto"] if sobre else c["tenue"])
        p.setPen(QPen(color, 1.5, Qt.PenStyle.SolidLine, Qt.PenCapStyle.RoundCap))
        p.setBrush(Qt.BrushStyle.NoBrush)
        m = QPointF(fijar.center())                 # una chincheta
        p.drawLine(QPointF(m.x() - 4, m.y() - 6), QPointF(m.x() + 4, m.y() - 6))
        p.drawLine(QPointF(m.x() - 3, m.y() - 6), QPointF(m.x() - 3, m.y() - 1))
        p.drawLine(QPointF(m.x() + 3, m.y() - 6), QPointF(m.x() + 3, m.y() - 1))
        p.drawLine(QPointF(m.x() - 5, m.y() - 1), QPointF(m.x() + 5, m.y() - 1))
        p.drawLine(QPointF(m.x(), m.y() - 1), QPointF(m.x(), m.y() + 6))
