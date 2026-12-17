"""El estante: un sitio en la barra donde dejar archivos un rato (Funciones → Estante).

Se arrastra un archivo (o un texto) a la barra y se queda aquí mientras cambias de carpeta o de
programa; luego se arrastra desde el estante a donde haga falta. Los archivos no se copian ni
se mueven: se guarda su ruta. Un texto suelto se guarda en un .txt propio, que se borra al
quitarlo. Abajo, lo último que llegó a Descargas, para sacarlo sin abrir el Explorador.
"""
import json
import os
import time

from PySide6.QtCore import QFileInfo, QMimeData, QPoint, QRect, QSize, Qt, QTimer, QUrl
from PySide6.QtGui import QColor, QDrag, QFont, QFontMetrics, QPainter, QPen
from PySide6.QtWidgets import QFileIconProvider, QWidget

from . import registro, temas

MAX = 24                       # cosas en el estante
A_MEDIAS = (".crdownload", ".part", ".partial", ".tmp", ".download", ".opdownload")
DIAS_DESCARGAS = 7
ANCHO, MARGEN, CABEZA = 340, 12, 34
BALDOSA, ALTO_BALDOSA, FILA = 98, 82, 30


def carpeta_descargas():
    """La carpeta de Descargas de verdad (puede estar movida a otro disco)."""
    try:
        import winreg
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER,
                            r"Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders") as k:
            ruta, _ = winreg.QueryValueEx(k, "{374DE290-123F-4565-9164-39C4925E467B}")
            return os.path.expandvars(ruta)
    except OSError:
        return os.path.join(os.path.expanduser("~"), "Downloads")


def descargas_recientes(carpeta, n=3, ahora=None):
    """Las `n` últimas descargas terminadas de la última semana, la más nueva primero."""
    ahora = time.time() if ahora is None else ahora
    try:
        entradas = list(os.scandir(carpeta))
    except OSError:
        return []
    out = []
    for e in entradas:
        nombre = e.name.lower()
        if nombre.startswith((".", "~$")) or nombre.endswith(A_MEDIAS) or nombre == "desktop.ini":
            continue
        try:
            if not e.is_file():
                continue
            m = e.stat().st_mtime
        except OSError:
            continue
        if ahora - m <= DIAS_DESCARGAS * 86400:
            out.append((m, e.path))
    out.sort(reverse=True)
    return [r for _, r in out[:n]]


def hace(segundos):
    """«ahora», «hace 5 min», «hace 3 h», «ayer», «hace 4 días»."""
    if segundos < 60:
        return "ahora"
    if segundos < 3600:
        return f"hace {int(segundos // 60)} min"
    if segundos < 86400:
        return f"hace {int(segundos // 3600)} h"
    dias = int(segundos // 86400)
    return "ayer" if dias == 1 else f"hace {dias} días"


class Lista:
    """Lo que hay en el estante, guardado en `ruta` (JSON): [{"ruta", "propio"}]; `propio`: un .txt
    que creó el estante (y que borra al quitarlo)."""

    def __init__(self, ruta, carpeta):
        self.ruta, self.carpeta = ruta, carpeta
        try:
            with open(ruta, encoding="utf-8") as f:
                datos = json.load(f)
        except (OSError, ValueError):
            datos = []
        self.cosas = [c for c in datos if isinstance(c, dict) and isinstance(c.get("ruta"), str)][:MAX]
        self.limpiar()

    def _guardar(self):
        if not self.ruta:                # la vista de la barra (capturas): no guarda nada
            return
        try:
            os.makedirs(os.path.dirname(self.ruta), exist_ok=True)
            tmp = self.ruta + ".tmp"
            with open(tmp, "w", encoding="utf-8") as f:
                json.dump(self.cosas, f, ensure_ascii=False)
            os.replace(tmp, self.ruta)
        except OSError:
            registro.fallo("estante: guardar")

    def limpiar(self):
        """Fuera lo que ya no existe (se borró o se movió)."""
        antes = len(self.cosas)
        self.cosas = [c for c in self.cosas if os.path.exists(c["ruta"])]
        if len(self.cosas) != antes:
            self._guardar()

    def poner(self, rutas=(), texto=""):
        """Añade archivos (rutas) o un texto suelto. Devuelve cuántas cosas entraron."""
        nuevas = []
        for r in rutas:
            r = os.path.normpath(r)
            if os.path.exists(r) and all(os.path.normcase(c["ruta"]) != os.path.normcase(r) for c in self.cosas + nuevas):
                nuevas.append({"ruta": r, "propio": False})
        if texto.strip():
            os.makedirs(self.carpeta, exist_ok=True)
            ruta = os.path.join(self.carpeta, time.strftime("texto-%Y%m%d-%H%M%S.txt"))
            n = 1
            while os.path.exists(ruta):
                n += 1
                ruta = os.path.join(self.carpeta, time.strftime("texto-%Y%m%d-%H%M%S") + f"-{n}.txt")
            try:
                with open(ruta, "w", encoding="utf-8") as f:
                    f.write(texto)
                nuevas.append({"ruta": ruta, "propio": True})
            except OSError:
                registro.fallo("estante: guardar un texto")
        if not nuevas:
            return 0
        self.cosas = (nuevas + self.cosas)[:MAX]
        self._guardar()
        return len(nuevas)

    def quitar(self, i):
        if 0 <= i < len(self.cosas):
            c = self.cosas.pop(i)
            if c.get("propio"):
                try:
                    os.remove(c["ruta"])
                except OSError:
                    pass
            self._guardar()

    def vaciar(self):
        while self.cosas:
            self.quitar(0)


class Vista(QWidget):
    """La ventanita del estante: arrastrar sale con el archivo; clic, lo abre; la X, lo quita."""

    def __init__(self, lista, al_cambiar):
        super().__init__(None, Qt.WindowType.Popup | Qt.WindowType.FramelessWindowHint | Qt.WindowType.NoDropShadowWindowHint)
        self.lista, self.al_cambiar = lista, al_cambiar
        self.setMouseTracking(True)
        self.setAcceptDrops(True)
        self._col, self._fuente, self._poner = {}, "Segoe UI", None
        self._descargas, self._zonas, self._encima, self._pulsado = [], [], -1, None
        self._iconos = QFileIconProvider()
        self.cerrado = 0.0
        self.setAccessibleName("Estante")

    def mostrar(self, poner, tema):
        self._col, self._fuente, self._poner = tema["colores"], tema["fuente"], poner
        self.lista.limpiar()
        self._descargas = descargas_recientes(carpeta_descargas())
        self._colocar()
        self.show()
        self.raise_()
        self.activateWindow()

    def hideEvent(self, e):
        self.cerrado = time.monotonic()
        super().hideEvent(e)

    def _colocar(self):
        """Las zonas de cada cosa: [(rect, ruta, si es del estante (no de Descargas), índice)] y el tamaño de la ventana."""
        self._zonas = []
        y = CABEZA
        cols = max(1, (ANCHO - 2 * MARGEN) // BALDOSA)
        for i, c in enumerate(self.lista.cosas):
            f, k = divmod(i, cols)
            self._zonas.append((QRect(MARGEN + k * BALDOSA, y + f * ALTO_BALDOSA, BALDOSA - 6, ALTO_BALDOSA - 6), c["ruta"], True, i))
        if self.lista.cosas:
            y += ((len(self.lista.cosas) - 1) // cols + 1) * ALTO_BALDOSA
        else:
            y += 44                       # «Arrastra aquí...»
        self._y_descargas = y
        if self._descargas:
            y += 26
            for j, r in enumerate(self._descargas):
                self._zonas.append((QRect(MARGEN, y + j * FILA, ANCHO - 2 * MARGEN, FILA - 2), r, False, j))
            y += len(self._descargas) * FILA
        alto = y + MARGEN
        if self._poner:
            x, yy = self._poner(ANCHO, alto)
            self.setGeometry(QRect(x, yy, ANCHO, alto))
        self.update()

    def _vaciar_rect(self):
        return QRect(ANCHO - MARGEN - 60, 6, 60, CABEZA - 12)

    def _x_rect(self, r):
        return QRect(r.right() - 18, r.top() + 2, 16, 16)

    def _en(self, pos):
        return next((n for n, (r, *_) in enumerate(self._zonas) if r.contains(pos)), -1)

    # ----- ratón -----
    def mouseMoveEvent(self, e):
        pos = e.position().toPoint()
        if self._pulsado is not None and (pos - self._pulsado[0]).manhattanLength() > 8:
            n = self._pulsado[1]
            self._pulsado = None
            if 0 <= n < len(self._zonas):
                self._arrastrar(self._zonas[n][1])
            return
        n = self._en(pos)
        if n != self._encima:
            self._encima = n
            self.update()

    def leaveEvent(self, e):
        self._encima = -1
        self.update()

    def mousePressEvent(self, e):
        pos = e.position().toPoint()
        if e.button() != Qt.MouseButton.LeftButton:
            return
        if self.lista.cosas and self._vaciar_rect().contains(pos):
            self.lista.vaciar()
            self.al_cambiar()
            self._colocar()
            return
        n = self._en(pos)
        if n < 0:
            return
        r, ruta, del_estante, i = self._zonas[n]
        if del_estante and self._x_rect(r).contains(pos):
            self.lista.quitar(i)
            self.al_cambiar()
            self._colocar()
            return
        self._pulsado = (pos, n)

    def mouseReleaseEvent(self, e):
        if self._pulsado is None:
            return
        n = self._pulsado[1]
        self._pulsado = None
        if 0 <= n < len(self._zonas):
            self.hide()
            try:
                os.startfile(self._zonas[n][1])
            except OSError:
                registro.fallo("estante: abrir")

    def _arrastrar(self, ruta):
        d = QDrag(self)
        m = QMimeData()
        m.setUrls([QUrl.fromLocalFile(ruta)])
        d.setMimeData(m)
        d.setPixmap(self._iconos.icon(QFileInfo(ruta)).pixmap(QSize(32, 32)))
        d.setHotSpot(QPoint(16, 16))
        self.hide()                    # que no tape el sitio donde se suelta
        d.exec(Qt.DropAction.CopyAction | Qt.DropAction.MoveAction | Qt.DropAction.LinkAction, Qt.DropAction.CopyAction)

    # ----- soltar encima del estante abierto -----
    def dragEnterEvent(self, e):
        if e.mimeData().hasUrls() or e.mimeData().hasText():
            e.acceptProposedAction()

    def dropEvent(self, e):
        m = e.mimeData()
        rutas = [u.toLocalFile() for u in m.urls() if u.isLocalFile()] if m.hasUrls() else []
        if self.lista.poner(rutas, "" if rutas else m.text()):
            self.al_cambiar()
            QTimer.singleShot(0, self._colocar)
        e.acceptProposedAction()

    # ----- dibujo -----
    def _f(self, px, negrita=False):
        f = QFont(self._fuente)
        f.setPixelSize(px)
        f.setBold(negrita)
        temas.letra_windows(f)
        return f

    def paintEvent(self, e):
        p = QPainter(self)
        c = {k: QColor(v) for k, v in self._col.items() if isinstance(v, str) and v}
        fondo = QColor(c.get("fondo", QColor("#202020")))
        fondo.setAlpha(255)
        texto, tenue = c.get("texto", QColor("#FFFFFF")), c.get("tenue", QColor("#A0A0A0"))
        acento = c.get("acento", QColor("#4CC2FF"))
        p.fillRect(self.rect(), fondo)
        p.setPen(tenue)
        p.setFont(self._f(11, True))
        p.drawText(QRect(MARGEN, 0, 200, CABEZA), Qt.AlignmentFlag.AlignVCenter, "ESTANTE")
        if self.lista.cosas:
            p.setPen(acento)
            p.setFont(self._f(12))
            p.drawText(self._vaciar_rect(), Qt.AlignmentFlag.AlignVCenter | Qt.AlignmentFlag.AlignRight, "Vaciar")
        else:
            p.setPen(tenue)
            p.setFont(self._f(12))
            p.drawText(QRect(MARGEN, CABEZA, ANCHO - 2 * MARGEN, 40), Qt.AlignmentFlag.AlignVCenter | Qt.TextFlag.TextWordWrap,
                       "Arrastra aquí archivos o textos para tenerlos a mano.")
        if self._descargas:
            p.setPen(tenue)
            p.setFont(self._f(11, True))
            p.drawText(QRect(MARGEN, self._y_descargas, 200, 26), Qt.AlignmentFlag.AlignVCenter, "DESCARGAS")
        ahora = time.time()
        p.setRenderHint(QPainter.RenderHint.Antialiasing)
        for n, (r, ruta, del_estante, _) in enumerate(self._zonas):
            encima = n == self._encima
            if encima or del_estante:
                caja = QColor(texto)
                caja.setAlphaF(0.12 if encima else 0.06)
                p.setPen(Qt.PenStyle.NoPen)
                p.setBrush(caja)
                p.drawRoundedRect(r, 8, 8)
            icono = self._iconos.icon(QFileInfo(ruta))
            nombre = os.path.basename(ruta.rstrip("\\/")) or ruta
            if del_estante:
                pm = icono.pixmap(QSize(32, 32))
                p.drawPixmap(r.center().x() - 16, r.top() + 10, pm)
                p.setPen(texto)
                p.setFont(self._f(11))
                p.drawText(QRect(r.left() + 4, r.top() + 48, r.width() - 8, 24), Qt.AlignmentFlag.AlignHCenter | Qt.AlignmentFlag.AlignVCenter,
                           QFontMetrics(self._f(11)).elidedText(nombre, Qt.TextElideMode.ElideMiddle, r.width() - 8))
                if encima:
                    x = self._x_rect(r)
                    p.setPen(QPen(tenue, 1.4))
                    p.drawLine(x.left() + 4, x.top() + 4, x.right() - 4, x.bottom() - 4)
                    p.drawLine(x.right() - 4, x.top() + 4, x.left() + 4, x.bottom() - 4)
            else:
                pm = icono.pixmap(QSize(16, 16))
                p.drawPixmap(r.left() + 6, r.center().y() - 8, pm)
                try:
                    cuando = hace(ahora - os.path.getmtime(ruta))
                except OSError:
                    cuando = ""
                p.setFont(self._f(11))
                p.setPen(tenue)
                p.drawText(QRect(r.right() - 90, r.top(), 84, r.height()), Qt.AlignmentFlag.AlignVCenter | Qt.AlignmentFlag.AlignRight, cuando)
                p.setFont(self._f(12))
                p.setPen(texto)
                p.drawText(QRect(r.left() + 30, r.top(), r.width() - 126, r.height()), Qt.AlignmentFlag.AlignVCenter,
                           QFontMetrics(self._f(12)).elidedText(nombre, Qt.TextElideMode.ElideMiddle, r.width() - 126))
        p.setRenderHint(QPainter.RenderHint.Antialiasing, False)
        p.setPen(QPen(acento))
        p.setBrush(Qt.BrushStyle.NoBrush)
        p.drawRect(self.rect().adjusted(0, 0, -1, -1))
        p.end()
