"""Barra de tareas con temas para Windows 11.

    pythonw barra.pyw                  reemplaza la barra de Windows
    py barra.pyw --vista CARPETA       guarda una imagen de cada tema, sin tocar nada
    py barra.pyw --segundos 20         se cierra sola (para pruebas)

Solo oculta la barra de Explorer; barra/vigilante.py la devuelve si esto se
cierra o se cuelga. Salida de emergencia: Ctrl+Alt+Mayús+B.
"""
import argparse
import base64
import copy
import json
import math
import os
import random
import subprocess
import sys
import threading
import time
import zlib

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from PySide6.QtCore import (Property, QAbstractListModel, QByteArray, QEvent, QFileInfo, QLockFile, QModelIndex,  # noqa: E402
                            QObject, QPoint, QPointF, QRect, QRectF, QSize, QStandardPaths, Qt, QTimer, QUrl, Signal, Slot)
from PySide6.QtGui import QAction, QColor, QCursor, QFont, QGuiApplication, QImage, QPainter, QPainterPath  # noqa: E402
from PySide6.QtQml import QQmlComponent, QQmlContext, QQmlEngine  # noqa: E402
from PySide6.QtQuick import QQuickImageProvider, QQuickView, QQuickWindow, QSGRendererInterface  # noqa: E402
from PySide6.QtQuickControls2 import QQuickStyle  # noqa: E402
from PySide6.QtWidgets import QApplication, QFileDialog, QFileIconProvider, QInputDialog, QMenu, QMessageBox, QWidget  # noqa: E402

from barra import (actividades, avisos, control, cristal, controles, emergente, modos, inicio as menu_inicio, estante, reposo, actualizar, registro, ajustes as cfg, apps as apps_inicio, arranque, audio, atencion, buscador, encaje, bandeja, cielo, iconos, isla, menu as menu_ajustes, musica, paneles, programas, red, saltos, sistema, sitio, temas, tiempo,  # noqa: E402
                   vidrio, vista as previa, win)

DATOS = os.path.join(os.environ["LOCALAPPDATA"], "barra-temas")
ALTO = temas.NORMAL
PROPORCION_TEMA = 6         # ancho / alto de la miniatura de cada tema en el menú
SIN_CONSOLA = 0x08000000
INACTIVO = 90      # segundos sin teclado ni ratón
REVISION_MS = 3000       # la lista de ventanas, por si un gancho no avisa (antes, cada 1,2 s)
SUELTA_MENU_MS = 120_000     # el menú de ajustes, tanto rato cerrado, se suelta (Barra._soltar_menu)
TIENDA = "shell:AppsFolder\\"
ANCLADOS = os.path.join(os.environ["APPDATA"], "Microsoft", "Internet Explorer", "Quick Launch",
                        "User Pinned", "TaskBar")
RUTA_AJUSTES = os.path.join(DATOS, "ajustes.json")


def registrar(que):
    import traceback
    try:
        ruta = os.path.join(DATOS, "barra.log")
        modo = "w" if os.path.exists(ruta) and os.path.getsize(ruta) > 200_000 else "a"
        with open(ruta, modo, encoding="utf-8") as f:
            f.write(time.strftime("%Y-%m-%d %H:%M:%S ") + que + "\n")
            if sys.exc_info()[0]:
                f.write(traceback.format_exc())
    except OSError:
        pass


_vistos = {}


def anotar_errores():
    """Con pythonw no hay consola: los errores de Python van a barra.log (cada uno, como mucho una vez
    por minuto) y, si el proceso cae de golpe, faulthandler deja dónde estaba en barra-fallo.log."""
    import faulthandler
    import traceback

    def anotar(tipo, valor, tb, donde=""):
        texto = "".join(traceback.format_exception(tipo, valor, tb))
        ahora = time.monotonic()
        if ahora - _vistos.get(texto, -1e9) < 60:
            return
        if len(_vistos) > 100:
            _vistos.clear()
        _vistos[texto] = ahora
        try:
            with open(os.path.join(DATOS, "barra.log"), "a", encoding="utf-8") as f:
                f.write(time.strftime("%Y-%m-%d %H:%M:%S ") + "error" + donde + "\n" + texto)
        except OSError:
            pass

    sys.excepthook = anotar
    threading.excepthook = lambda a: anotar(a.exc_type, a.exc_value, a.exc_traceback, f" en el hilo {a.thread.name if a.thread else '?'}")
    try:
        anotar_errores.fallo = open(os.path.join(DATOS, "barra-fallo.log"), "w", encoding="utf-8")
        faulthandler.enable(anotar_errores.fallo, all_threads=True)
    except OSError:
        pass



def portada_disco(img):
    """La carátula recortada en redondo (fuera, transparente) con un agujerito en medio: el disco que
    gira en la isla (2.2). El dibujo por software no recorta en redondo, así que se hace aquí."""
    lado = min(img.width(), img.height())
    out = QImage(lado, lado, QImage.Format.Format_ARGB32_Premultiplied)
    out.fill(Qt.GlobalColor.transparent)
    p = QPainter(out)
    p.setRenderHint(QPainter.RenderHint.Antialiasing)
    p.setRenderHint(QPainter.RenderHint.SmoothPixmapTransform)
    camino = QPainterPath()
    camino.addEllipse(QRectF(0, 0, lado, lado))
    p.setClipPath(camino)
    p.drawImage(QRectF(0, 0, lado, lado), img, QRectF((img.width() - lado) / 2, (img.height() - lado) / 2, lado, lado))
    p.setClipping(False)
    p.setCompositionMode(QPainter.CompositionMode.CompositionMode_Clear)
    p.setPen(Qt.PenStyle.NoPen)
    p.setBrush(QColor(0, 0, 0))
    p.drawEllipse(QPointF(lado / 2, lado / 2), lado * 0.09, lado * 0.09)
    p.end()
    return out


def icono_aclarado(b64):
    """Un icono casi negro y sin color (los monocromos pensados para una bandeja clara) no se ve en una barra
    oscura: Windows los pinta claros. Devuelve sus píxeles en claro (base64) o "" si no hace falta."""
    try:
        raw = bytearray(base64.b64decode(b64 or ""))
    except (ValueError, TypeError):
        return ""
    vistos = [(raw[i], raw[i + 1], raw[i + 2]) for i in range(0, len(raw) - 3, 4) if raw[i + 3] > 24]
    if len(vistos) < 4:
        return ""
    luz = sum(0.0722 * b + 0.7152 * g + 0.2126 * r for b, g, r in vistos) / len(vistos) / 255
    color = sum(max(p) - min(p) for p in vistos) / len(vistos) / 255
    if luz > 0.22 or color > 0.12:
        return ""
    for i in range(0, len(raw) - 3, 4):
        if raw[i + 3]:
            raw[i] = raw[i + 1] = raw[i + 2] = 240
    return base64.b64encode(bytes(raw)).decode()


def icono_vacio(b64):
    """Si los píxeles BGRA en base64 de un icono no dejan ver casi nada (menos de 4 puntos con algo de opacidad)."""
    try:
        raw = base64.b64decode(b64 or "")
    except (ValueError, TypeError):
        return False
    if not raw:
        return True
    return sum(1 for a in raw[3::4] if a > 24) < 4

class Lista(QAbstractListModel):
    """Lista de diccionarios con clave "key"; solo avisa de lo que cambia."""

    def __init__(self, roles, parent=None):
        super().__init__(parent)
        self._roles = {Qt.ItemDataRole.UserRole + i: r for i, r in enumerate(roles)}
        self.filas = []

    def roleNames(self):
        return {k: QByteArray(v.encode()) for k, v in self._roles.items()}

    def rowCount(self, parent=QModelIndex()):
        return 0 if parent.isValid() else len(self.filas)

    def data(self, index, role):
        if 0 <= index.row() < len(self.filas):
            return self.filas[index.row()].get(self._roles.get(role))
        return None

    @Slot(int, int)
    def mover(self, de, a):
        """Cambia una fila de sitio (arrastrando)."""
        n = len(self.filas)
        if de == a or not (0 <= de < n and 0 <= a < n):
            return
        self.beginMoveRows(QModelIndex(), de, de, QModelIndex(), a + 1 if a > de else a)
        self.filas.insert(a, self.filas.pop(de))
        self.endMoveRows()

    def poner(self, nuevas):
        claves = {f["key"] for f in nuevas}
        for i in range(len(self.filas) - 1, -1, -1):
            if self.filas[i]["key"] not in claves:
                self.beginRemoveRows(QModelIndex(), i, i)
                del self.filas[i]
                self.endRemoveRows()
        for i, f in enumerate(nuevas):
            j = next((j for j in range(i, len(self.filas)) if self.filas[j]["key"] == f["key"]), None)
            if j is None:
                self.beginInsertRows(QModelIndex(), i, i)
                self.filas.insert(i, f)
                self.endInsertRows()
                continue
            if j != i:
                self.beginMoveRows(QModelIndex(), j, j, QModelIndex(), i)
                self.filas.insert(i, self.filas.pop(j))
                self.endMoveRows()
            if self.filas[i] != f:
                self.filas[i] = f
                self.dataChanged.emit(self.index(i), self.index(i))


class Iconos(QQuickImageProvider):
    """Los iconos para QML: image://iconos/<nombre>/<revisión>."""

    def __init__(self, almacen):
        super().__init__(QQuickImageProvider.ImageType.Image)
        self.almacen = almacen
        self._hechos = {}            # (icono, lado): reducidos

    def requestImage(self, ident, size, requested):
        nombre, _, _ = ident.rpartition("/")
        img = self.almacen.get(nombre)
        if img is None or img.isNull():
            img = QImage(32, 32, QImage.Format.Format_ARGB32)
            img.fill(Qt.GlobalColor.transparent)
            return img
        # Se guardan a 128 px: se reducen al tamaño al que se dibujan, con buen filtro.
        lado = max(requested.width(), requested.height()) if requested.isValid() else 0
        if not 0 < lado < max(img.width(), img.height()):
            return img
        clave = (ident, lado)
        if clave not in self._hechos:
            if len(self._hechos) > 400:
                self._hechos.clear()
            self._hechos[clave] = img.scaled(lado, lado, Qt.AspectRatioMode.KeepAspectRatio,
                                             Qt.TransformationMode.SmoothTransformation)
        return self._hechos[clave]


def imagen_de_hbitmap(bmp):
    """QImage de un HBITMAP de icono, derecha y con su transparencia (ver win.pixeles_dib)."""
    px = win.pixeles_dib(bmp)
    if px is None:
        return QImage.fromHBITMAP(bmp)
    an, al, datos = px
    # Sin ningún alfa es un mapa de bits opaco: con alfa 0 se vería vacío. Con alfa,
    # Windows lo da unas veces premultiplicado y otras no: si algún color pasa de su
    # alfa, no lo está (y tratarlo como si lo estuviera deja puntos de colores en el borde).
    alfa = datos[3::4]
    if not any(alfa):
        formato = QImage.Format.Format_RGB32
    elif any(max(datos[i:i + 3]) > alfa[i >> 2] for i in range(0, len(datos), 4)):
        formato = QImage.Format.Format_ARGB32
    else:
        formato = QImage.Format.Format_ARGB32_Premultiplied
    return QImage(datos, an, al, an * 4, formato).copy()


TAM_ICONO = 128           # se guardan a 128 px; QML pide cada uno al tamaño al que lo dibuja (por la escala
                          # de la pantalla: con la lupa a 150 %, unos 71 px; a 64 se estiraban)
# Programas que hacen de anfitrión de otros (o que ponen a cada ventana su icono,
# como las aplicaciones web de los navegadores): ahí manda el icono de la ventana.
ANFITRIONES = {"python.exe", "pythonw.exe", "py.exe", "pyw.exe", "java.exe", "javaw.exe", "rundll32.exe",
               "dllhost.exe", "mmc.exe", "applicationframehost.exe", "chrome.exe", "msedge.exe", "brave.exe",
               "vivaldi.exe", "opera.exe", "cmd.exe", "conhost.exe", "powershell.exe", "pwsh.exe"}


class Almacen:
    """Guarda cada icono una vez y le da una revisión para refrescar QML."""

    def __init__(self):
        self.imagenes, self.rev, self._crudo, self._tonos = {}, {}, {}, {}

    def get(self, nombre):
        return self.imagenes.get(nombre)

    def tono(self, url):
        """El color propio del icono de esa dirección (iconos.color_propio), calculado una vez."""
        partes = (url or "").split("/")                 # image://iconos/<nombre>/<revisión>
        if len(partes) < 5:
            return ""
        clave = (partes[3], partes[4])
        if clave not in self._tonos:
            if len(self._tonos) > 300:
                self._tonos.clear()
            self._tonos[clave] = iconos.color_propio(self.imagenes.get(partes[3]))
        return self._tonos[clave]

    def url(self, nombre):
        return f"image://iconos/{nombre}/{self.rev.get(nombre, 0)}" if nombre in self.imagenes else ""

    def poner(self, nombre, img, recorte=False):
        """`recorte`: los de programas, sin su margen y cuadrados (iconos.recortar), para que todos se
        vean del mismo tamaño; los de la bandeja, no: Windows los da ya a su medida."""
        self.imagenes[nombre] = iconos.recortar(img) if recorte else img
        self.rev[nombre] = self.rev.get(nombre, 0) + 1

    def poner_pixeles(self, nombre, b64):
        if b64 and self._crudo.get(nombre) != b64:
            self._crudo[nombre] = b64
            datos = base64.b64decode(b64)
            n = math.isqrt(len(datos) // 4)            # cuadrado: los de la bandeja, a su tamaño de verdad
            if n <= 0 or n * n * 4 != len(datos):
                return
            self.poner(nombre, QImage(datos, n, n, n * 4, QImage.Format.Format_ARGB32).copy(),
                       recorte=nombre.startswith("ventana-"))

    def de_archivo(self, ruta):
        nombre = "exe-" + ruta.lower().replace("\\", "_").replace(":", "").replace("/", "_").replace(" ", "_")
        if nombre not in self.imagenes:
            bmp = win.shell_icon(ruta, TAM_ICONO)
            img = imagen_de_hbitmap(bmp) if bmp else QImage()
            if bmp:
                win.gdi32.DeleteObject(bmp)
            if img.isNull():
                pm = QFileIconProvider().icon(QFileInfo(ruta)).pixmap(QSize(TAM_ICONO, TAM_ICONO))
                if pm.isNull():
                    return ""
                img = pm.toImage()
            self.poner(nombre, img, recorte=True)
        return nombre

    def de_app(self, ident):
        """El icono de una app de la Tienda, por su identificador."""
        nombre = "app-" + "".join(ch if ch.isalnum() else "_" for ch in ident)
        if nombre not in self.imagenes:
            bmp = win.store_icon(ident, TAM_ICONO)
            img = imagen_de_hbitmap(bmp) if bmp else QImage()
            if bmp:
                win.gdi32.DeleteObject(bmp)
            if img.isNull():
                return ""
            self.poner(nombre, img, recorte=True)
        return nombre

    def de_fijo(self, f):
        return self.de_app(f["ruta"][len(TIENDA):]) if f["ruta"].startswith(TIENDA) else self.de_archivo(f["exe"])

    def de_ventana(self, hwnd, exe):
        """El icono propio de la ventana, el de la app de la Tienda o el del programa."""
        nombre = f"ventana-{hwnd}"
        if nombre in self.imagenes:
            return nombre
        if win.class_name(hwnd) == "ApplicationFrameWindow" or "\\WindowsApps\\" in exe:
            ident = win.app_id(hwnd)
            bmp = win.store_icon(ident, TAM_ICONO) if ident else None
            if bmp:
                img = imagen_de_hbitmap(bmp)
                win.gdi32.DeleteObject(bmp)
                if not img.isNull():
                    self.poner(nombre, img, recorte=True)
                    return nombre
        if exe and os.path.basename(exe).lower() not in ANFITRIONES:
            hecho = self.de_archivo(exe)         # el del .exe, a 128 px: el de la ventana suele ser de 32
            if hecho:
                return hecho
        # Lo que corre dentro de otro programa (Java, Python, las apps web de Chrome...): su identificador de
        # aplicación de Windows, si lo pone, da su icono grande; el de la ventana es de 32 px y se vería borroso.
        propio = programas.app_con_python(exe)
        if propio and propio[1]:                 # lleva su Python dentro y su .ico al lado: grande y nítido
            hecho = self.de_archivo(propio[1])
            if hecho:
                return hecho
        if exe and os.path.basename(exe).lower() in ANFITRIONES:
            ident = win.app_id(hwnd)
            bmp = win.store_icon(ident, TAM_ICONO) if ident else None
            if bmp:
                img = imagen_de_hbitmap(bmp)
                win.gdi32.DeleteObject(bmp)
                if not img.isNull():
                    self.poner(nombre, img, recorte=True)
                    return nombre
        hicon = win.window_hicon(hwnd)
        if hicon:
            self.poner_pixeles(nombre, bandeja.icon_pixels(hicon))
            if nombre in self.imagenes:
                return nombre
        return self.de_archivo(exe) if exe else ""

    def olvidar_ventanas(self, vivas):
        for n in [n for n in self.imagenes if n.startswith("ventana-") and int(n[8:]) not in vivas]:
            self.imagenes.pop(n)
            self._crudo.pop(n, None)


def anclados():
    """[{"clave", "exe", "nombre", "ruta"}] de la barra de Windows."""
    out = []
    try:
        nombres = sorted(os.listdir(ANCLADOS))
    except OSError:
        return out
    for n in nombres:
        if n.lower().endswith(".lnk"):
            ruta = os.path.join(ANCLADOS, n)
            exe = QFileInfo(ruta).symLinkTarget().replace("/", "\\")
            if not exe.lower().endswith(".exe"):       # el Explorador no apunta a ningún archivo
                exe = os.path.join(os.environ["WINDIR"], "explorer.exe")
            exe = programas.principal(exe)
            out.append({"clave": win.clave_exe(exe), "exe": exe, "nombre": programas.nombre(exe), "ruta": ruta})
    return out


# ---------------------------------------------------------------------------

class Barra(QObject):
    """Lo que ve QML como `barra`."""
    temaCambio = Signal()
    datosCambio = Signal()
    cuentaCambio = Signal()
    concentracionCambio = Signal()
    escalaCambio = Signal()
    musicaCambio = Signal()
    animarCambio = Signal()
    escritorioCambio = Signal()
    tituloCambio = Signal()
    tonoCambio = Signal()
    progresoCambio = Signal()
    estanteCambio = Signal()
    avisoRelojCambio = Signal()
    momentoCambio = Signal()
    ritmoCambio = Signal()
    bandejaCambio = Signal()
    inicioCambio = Signal()
    abiertosCambio = Signal()
    seleccionCambio = Signal()
    tiempoCambio = Signal()
    actividadesCambio = Signal()
    pidenCambio = Signal()
    _atajo = Signal(object)
    _tiempo = Signal(object)
    _ciudad = Signal(object)
    _musica = Signal(object)
    _bandeja = Signal(object)
    _apps = Signal(object)

    def __init__(self, app, vista=False):
        super().__init__()
        self.app, self.vista = app, vista
        self.almacen = Almacen()
        self.temas = temas.cargar()
        # La vista (--vista, miniaturas, el estudio del menú) empieza de fábrica: lo que tengas puesto no se
        # cuela en sus imágenes, y tests/comparar_temas.py no lo confunde con un cambio del código.
        self.ajustes = cfg.normalizar({} if vista else cfg.leer(RUTA_AJUSTES), self.temas, temas.FORMATOS)
        if not vista and cfg.reparar_fijados(self.ajustes, apps_inicio.leer):
            cfg.guardar(RUTA_AJUSTES, self.ajustes)
        self.paneles = []
        self.escritorios = win.Escritorios()
        self._escritorio = (1, 1)
        self.tray = Lista(["key", "icono", "tip", "oculto"], self)
        self._tray = {}
        self._progreso = {}          # hwnd -> {"estado", "valor"}: lo que el programa pone en su botón
        self._marcas = {}            # hwnd -> url de la marca que el programa pone sobre su icono
        self._abierta, self._ocultos = False, 0      # la flecha de la bandeja
        self._camaleon, self._camaleon_imagen, self._tono_fondo = {}, None, None
        self._pix_fondo = []
        self._pix_suave = []         # el mismo fondo, promediado por zonas como lo deja el acrílico (_detras)
        self._inactivo, self.motor, self._vueltas = False, None, 0
        self._oculto, self._luz = False, reposo.ENCHUFE      # nadie ve la barra; con qué corriente va
        self._elegido, self.novedades = None, None
        self._datos = {"cpu": 0, "ram": 0, "gpu": -1, "volumen": 0, "silencio": False}
        self._cancion = dict(musica.NADA)
        self._animar = True
        self._titulo, self._tono_activo, self._progreso_reloj = "", "", {}
        self._aviso_reloj, self._aviso_reloj_py, self._aviso_reloj_n = {}, None, 0
        # La vista (capturas, el estudio del menú) no lee ni guarda los tuyos.
        self.avisos = avisos.Historial("" if vista else os.path.join(DATOS, "avisos.json"), guardar=not vista)
        self._fin_aviso_reloj = self._queda_aviso_reloj = 0.0
        self._t_aviso_reloj = QTimer(self, singleShot=True, timeout=self.cerrar_aviso_reloj)
        self._por_colocar = {}           # espacios: clave del programa -> (sitio, ventanas de antes, hasta cuándo)
        # El estante (Funciones): lo que hay, su ventanita y si ahora mismo se arrastran archivos sobre la barra.
        self._estante = estante.Lista("" if vista else os.path.join(DATOS, "estante.json"), os.path.join(DATOS, "estante"))
        self._estante_vista, self._arrastra_archivos, self._estante_ejemplo = None, False, False
        self._t_arrastre = QTimer(self, singleShot=True, interval=500, timeout=self._fin_arrastre)
        self._control = self._controles = None          # el panel de control, al abrirlo la primera vez
        self._lista_avisos, self._donde_hora = None, None
        self._inicio = self._inicio_datos = self._donde_inicio = None
        self._bandeja_arriba = None
        self._t_colocar = QTimer(self, interval=700, timeout=self._colocar_lanzados)
        self._momento = self._que_momento()
        self._historia = {"cpu": [], "ram": [], "gpu": []}
        self._plena = {}
        self._maximizada = False         # la ventana de delante, maximizada (transparencia «Automática»)
        self.cpu, self.gpu, self.vol = sistema.Cpu(), sistema.Gpu(), sistema.Volume()
        self.red, self._red, self._vuelta_red = red.Red(), {}, 0
        self.de_windows = anclados()
        self.fijos = cfg.lista_fijos(self.ajustes, self.de_windows)
        self.previa = None
        self._calendario = None
        # Isla dinámica: lo último visto de cada cosa, para avisar solo de cambios.
        self._isla = self._ult_cancion = self._red_antes = self._bat_antes = None
        self._portada_cruda, self._aviso_cancion = b"", None
        self._concentrado, self._concentrado_por_pomodoro = False, False
        self._ajustes_vista = self._menu = self._estudio_menu = self._fabrica_menu = None
        self._ajustes_comp = self._ajustes_ctx = None
        self._tema_cache = None
        self._menu_cerrado = 0.0         # para no reabrir el menú con el mismo clic que lo cerró
        self._es_estudio = False         # la barra de mentira del menú de ajustes (barra/menu.py)
        # Lo que pide Windows en Accesibilidad (se mira cada 10 s en _revisar_tema).
        self._contraste, self._anima_windows, self._escala = win.alto_contraste(), win.animaciones_de_windows(), win.escala_texto()
        self.atencion = self.encaje = None
        # Buscador (barra/buscador.py): las apps del menú Inicio se leen en un hilo y se guardan un rato.
        self._buscador = self.atajo_buscar = None
        self._ventanas_info = []                 # las abiertas, para el buscador
        self._mic_antes = []                     # quién usaba el micrófono en la vuelta anterior
        self._mic_mudo = False                   # y si, mientras, está silenciado en Windows (nadie te oye)
        self._cuenta, self._t_cuenta = None, None    # el temporizador
        self._apps_lista, self._apps_hora, self._apps_hilo, self._iconos_apps = [], 0.0, None, {}
        self._orden = {}            # cuándo se vio cada programa
        self._arrastre = 0          # desde cuándo se arrastra un botón; 0 si no
        self._ids = {}              # ventana -> identificador de app de la Tienda
        self._centrado, self._apariencia = temas.windows_centrado(), temas.apariencia_windows()
        self.fondo = vidrio.fondo = vidrio.Fondo()
        self.temaCambio.connect(self._zonas_vidrio)
        self.temaCambio.connect(self._poner_bandeja)          # los iconos oscuros, en claro sobre barra oscura
        self.animarCambio.connect(self._zonas_vidrio)
        self._apuntado, self._previa_desde = None, 0
        self._t_previa = QTimer(self, singleShot=True, interval=380, timeout=self._mostrar_previa)
        self._seleccion = ""        # lo elegido con el teclado: "t:" y una fila, o "b:" y un icono
        self._clima, self._hilo_tiempo = dict(tiempo.NADA), None
        self._atajo.connect(self._hacer_atajo)
        self._apps.connect(self._apps_leidas)
        self._tiempo.connect(self._set_tiempo)
        self._ciudad.connect(self._set_ciudad)
        self._musica.connect(self._set_musica)
        self._bandeja.connect(self._set_bandeja)
        self.musica = None
        # Modos, Turbo, alerta de temperatura y el día de hoy (barra/modos.py), como en Núcleo Bar.
        self.modos = modos.Modos(self, os.path.join(DATOS, "hoy.json"))
        # Isla dinámica (formato Isla): lo que está pasando, ordenado (barra/actividades.py), y su panel.
        self._actividades, self._panel_isla = [], None
        # El globo de la música: si el ratón está sobre [el círculo, el globo]; se va un poco después de salir.
        self._globo, self._globo_sobre = None, [False, False]
        self._globo_cierra = QTimer(self, singleShot=True, interval=300, timeout=self._cerrar_globo)
        self._piden = False             # algún programa pide atención: la línea de acento late
        for s in (self.cuentaCambio, self.musicaCambio, self.datosCambio, self.progresoCambio, self.concentracionCambio,
                  self.temaCambio, self.modos.cambio):
            s.connect(self._recalcular_actividades)
        self._aplicar_tema(self._tema_que_toca())

    def arrancar(self):
        self.musica = musica.Musica(self._musica.emit)
        if not self.vista:
            self.modos.arrancar()
        self._t_sis = QTimer(self, interval=2000, timeout=self._sistema)
        self._t_tema = QTimer(self, interval=10000, timeout=self._revisar_tema)
        # Los cambios llegan por los ganchos (win.watch); esto es solo por si se escapa alguno.
        self._t_ven = QTimer(self, interval=REVISION_MS, timeout=self.actualizar_ventanas)
        self._t_pronto = QTimer(self, interval=60, singleShot=True, timeout=self.actualizar_ventanas)
        for t in (self._t_sis, self._t_tema, self._t_ven):
            t.start()
        if not self.vista:
            self._t_arranque = QTimer(self, interval=5 * 60 * 1000, timeout=self._vigilar_arranque)
            self._t_arranque.start()
            QTimer.singleShot(30_000, self._vigilar_arranque)
        self._t_tiempo = QTimer(self, interval=20 * 60 * 1000, timeout=self._pedir_tiempo)
        self._t_tiempo.start()
        QTimer.singleShot(3000, self._pedir_tiempo)
        self._gancho = win.watch(self.pronto)
        if not self.vista:
            try:
                self.encaje = encaje.EncajeAbajo(lambda: self._get_tema()["colores"]["acento"])
                if not self.encaje.ok:
                    registrar("sin encaje abajo en pantallas verticales (SetWinEventHook)")
                self.paneles_windows = paneles.Paneles(self._donde_panel)
                if not self.paneles_windows.ok:
                    registrar("sin paneles de Windows junto a la barra (SetWinEventHook)")
                self.atencion = atencion.Atencion(self._pide_atencion, self.pronto)
                if not self.atencion.ok:
                    registrar("sin aviso de ventanas que piden atención (RegisterShellHookWindow)")
            except Exception:
                registrar("atención")
            # 2.1: sin el buscador de Alt+Espacio (Windows ya tiene el suyo); las apps se siguen leyendo
            # para la búsqueda del menú Inicio.
            QTimer.singleShot(20_000, self._leer_apps)          # para que la primera vez ya esté
        self._t_raton = QTimer(self, interval=120, timeout=self._vigilar_raton)
        if self.ajustes["esconder"]:
            self._t_raton.start()
        self._sistema()
        self.actualizar_ventanas()

    # ----- ajustes y temas -----
    def _guardar(self):
        if not self.vista:
            cfg.guardar(RUTA_AJUSTES, self.ajustes)

    def _tema_que_toca(self):
        a = self.ajustes
        exe = os.path.basename(win.exe_of(win.pid_of(win.user32.GetForegroundWindow()))).lower()
        tema = a["por_programa"].get(exe) if isinstance(a["por_programa"], dict) else None
        modo = getattr(self, "modos", None)
        if not tema and modo is not None and modo.tema in self.temas:
            tema = modo.tema
        if not tema and a["auto"]:
            tema = a["tema_dia"] if a["dia"] <= time.localtime().tm_hour < a["noche"] else a["tema_noche"]
        tema = tema or a["tema"]
        return tema if tema in self.temas else next(iter(self.temas))

    @staticmethod
    def _que_momento():
        h = time.localtime()
        return cielo.momento(h.tm_hour + h.tm_min / 60, h.tm_mon)

    def _poner_momento(self, m):
        if m != self._momento:
            self._momento = m
            self.momentoCambio.emit()
            self.temaCambio.emit()

    # "noche", "amanecer", "dia" o "atardecer"
    # El que se dibuja (el paisaje de cada tema): el de la hora, salvo que el tema lo fije (su paleta,
    # «Siempre de día»). La hora de verdad sigue en self._momento.
    momento = Property(str, lambda self: self._momento_dibujo(), notify=momentoCambio)

    def _momento_dibujo(self, ident=None):
        ident = ident or self._elegido
        return "dia" if ident in self.ajustes["siempre_dia"] else self._momento
    # Una hora fija para el reloj ("2026-01-15T13:42:00"), solo en --vista: así las imágenes de cada
    # tema salen iguales en dos pasadas y se pueden comparar (tests/comparar_temas.py).
    horaFija = Property(str, lambda self: getattr(self, "_hora_fija", ""), constant=True)

    @Slot(result=float)
    def azar(self):
        """El Math.random() de los fondos (en QML no se puede cambiar): en --vista la serie empieza igual
        en cada imagen, y así sale igual en dos pasadas."""
        return random.random()

    def _revisar_tema(self):
        sistema_ = (win.alto_contraste(), win.animaciones_de_windows(), win.escala_texto())
        if sistema_ != (self._contraste, self._anima_windows, self._escala):
            self._contraste, self._anima_windows, self._escala = sistema_
            self.temaCambio.emit()
            self.ritmoCambio.emit()
            self.animarCambio.emit()
            self.escalaCambio.emit()
        self._poner_momento(self._que_momento())
        toca = self._tema_que_toca()
        if toca != self._elegido:
            self._aplicar_tema(toca)
        else:
            self._actualizar_camaleon()

    def _aplicar_tema(self, ident):
        self._elegido = ident
        self._actualizar_camaleon(avisar=False)
        self.temaCambio.emit()
        self.momentoCambio.emit()             # el que se dibuja puede ser otro (_momento_dibujo)

    def _necesita_fondo(self):
        t = self.temas[self._elegido]
        return (t["dinamico"] or t["vidrio"] or t["adapta"] or t["translucida"] or self.ajustes["icono"] == "fondo"
                or self.ajustes["acento_fondo"] or self._opacidad() < 100)

    def _opacidad(self, ident=None):
        """La opacidad elegida (Barra → Opacidad). Con «Automática», opaca mientras la ventana de
        delante está maximizada, y otra vez de vidrio sobre el escritorio."""
        if self.ajustes["transparencia_auto"] and self._maximizada and not self.vista:
            return 100
        return self.ajustes["opacidad"]

    def _actualizar_camaleon(self, avisar=True):
        if not self._necesita_fondo():
            return
        ruta = temas.imagen_fondo(any("wallpaper" in os.path.basename(v["exe"]).lower()
                                      for v in self._tray.values()) or self.vista)
        marca = (ruta, os.path.getmtime(ruta) if ruta else 0)
        if marca == self._camaleon_imagen:
            return
        self._camaleon_imagen = marca
        img = QImage(ruta).scaled(40, 40) if ruta else QImage()
        pix = [QColor(img.pixel(x, y)).getRgb()[:3] for x in range(img.width()) for y in range(img.height())]
        self._pix_fondo = pix
        # Reducida con suavizado: cada punto es la media de su zona. La de arriba toma un píxel suelto
        # y una línea fina del fondo sale entera; tras el acrílico, difuminada, no se ve.
        suave = QImage(ruta).scaled(40, 40, Qt.AspectRatioMode.IgnoreAspectRatio,
                                    Qt.TransformationMode.SmoothTransformation) if ruta else QImage()
        self._pix_suave = [QColor(suave.pixel(x, y)).getRgb()[:3] for x in range(suave.width()) for y in range(suave.height())]
        self._camaleon = temas.paleta(pix)
        self._tono_fondo = self._camaleon.pop("tono", None)
        if avisar:
            self.temaCambio.emit()

    def _get_tema(self):
        """El tema tal como se ve ahora. QML lo lee cientos de veces en cada cambio (una por
        enlace): se calcula una vez por cada combinación de lo que lo decide y se reutiliza."""
        a = self.ajustes
        clave = (id(self.temas), self._elegido, self._momento, self._concentrado, self._tono_fondo, self._centrado,
                 self.vista, self._es_estudio, repr(self._contraste), repr(self._apariencia), repr(self._camaleon),
                 id(self._pix_fondo), len(self._pix_fondo),
                 repr([a["variantes"].get(self._elegido), a["integrado"], a["posicion"],
                       self._opacidad(), a["disenos"], a["sistema"], a["iconos"], a["icono"],
                       a["barra_busqueda"], a["vista_tareas"], a["alineacion"], a["acrilico"], a["separar"], a["anillo_reloj"], a["acento_fondo"], a["pilas"], a["marca_desliza"], a["esconder"], a["siempre_dia"],
                       a["prisma"], a["reloj_vivo"], a["capsulas"], a["lupa"], a["dock_islas"], a["compacta"], a["logo_windows"]]))
        if self._tema_cache is not None and self._tema_cache[0] == clave:
            return self._tema_cache[1]
        t = self._calcular_tema()
        self._tema_cache = (clave, t)
        return t

    def _calcular_tema(self):
        t = self.temas[self._elegido]
        if t["dinamico"]:
            t = {**t, "colores": {**t["colores"], **self._camaleon}}
        t = temas.con_momento(t, self._momento_dibujo())
        t = temas.con_integrado(t, self.ajustes["integrado"])
        op = self._opacidad()
        if op < 100 and not t["translucida"]:      # un tema opaco con su opacidad bajada: vidrio, con su dibujo encima
            t = {**t, "translucida": True}
        detras = temas.brillo_de_lado(self._pix_fondo, self.ajustes["posicion"]) if t["translucida"] else 0
        t = temas.con_windows_y_opacidad(t, self._apariencia, "dock", op, detras)
        t = temas.con_posicion(t, self.ajustes["posicion"])
        t = temas.con_lupa(t, self.ajustes["lupa"])
        t = temas.con_compacta(t, self.ajustes["compacta"])
        t = temas.con_rediseno(t)
        # Lo elegido en Widgets manda sobre el formato y la posición.
        t = temas.con_widgets(t, self.ajustes["disenos"], self.ajustes["sistema"])
        t = temas.con_concentracion(t, self._concentrado)
        t = iconos.con_iconos(t, self.ajustes["iconos"])
        t = temas.con_icono(t, self._tono_fondo if self.ajustes["icono"] == "fondo" or t["vidrio"] or t["adapta"] else None)
        t = temas.con_logo_windows(t, self.ajustes["logo_windows"] and not self._contraste)
        # Rediseño 2.2: sin el campo «Buscar» en la barra; Inicio busca al escribir.
        t = temas.con_busqueda(t, False)
        t = temas.con_vista_tareas(t, self.ajustes["vista_tareas"])
        t = temas.con_alineacion(t, True)          # el dock, siempre en el centro
        # 2.2: igual que la maqueta (una píldora, sin medidores); 2.3: o en islas, con el tiempo en la primera.
        t = temas.con_maqueta(t, self.ajustes["dock_islas"])
        # El acento del fondo de pantalla (Funciones), si tiene algún color vivo; el contraste, justo después.
        if self.ajustes["acento_fondo"] and self._tono_fondo and not self._contraste:
            t = temas.con_acento_fondo(t, self._camaleon)
        # WCAG 2.1 AA: siempre lo último, sobre los colores finales. Con un tema de contraste
        # de Windows mandan sus colores, tal como los eligió la persona.
        t = temas.con_alto_contraste(t, self._contraste) if self._contraste else temas.con_accesible(t, self._detras(t))
        # «clara» (la barra se ve clara: colores de estado oscuros, brillos más fuertes...) solo se calculaba con
        # la barra translúcida: Original en modo claro al 100 % o Sakura quedaban como oscuras. Con texto oscuro,
        # el fondo es claro.
        if not t["clara"] and temas.luz(temas.rgb(t["colores"]["texto"])) < 0.2:
            t = {**t, "clara": True}
        return self._con_retoques(t)

    def _detras(self, t):
        """Lo que hay de verdad tras una barra translúcida (temas.fondo_detras), para medir el
        contraste contra eso y no contra negro y blanco a la vez. None (el peor caso) si no se
        sabe o si pueden pasar ventanas por detrás: escondida, solo asoma sobre lo que haya.
        Con acrílico, el fondo promediado (lo difumina); sin él se ve nítido: píxel a píxel."""
        if not t["translucida"] or self.ajustes["esconder"] or not self._pix_fondo:
            return None
        acrilico = bool(self.ajustes["acrilico"] and 0 < self._opacidad() < 100)      # como en _con_retoques
        return temas.fondo_detras(self._pix_suave if acrilico else self._pix_fondo, self.ajustes["posicion"])

    def _con_retoques(self, t):
        """Acrílico tras las barras translúcidas y rayas entre zonas del dock (pestaña Forma)."""
        a = self.ajustes
        # Translúcida: el acrílico crece con la opacidad; en «Transparente» no hay (se ve todo lo de detrás).
        op = self._opacidad() if t["translucida"] else 100
        acrilico = bool(a["acrilico"] and t["translucida"] and 0 < op < 100 and not self._contraste)
        # 2.3: fuera de la vista previa, el vidrio de verdad (barra/cristal.py) en lugar del fondo de
        # escritorio difuminado, que nunca dejaba ver las ventanas.
        vidrio_real = acrilico and not self.vista
        acrilico = acrilico and not vidrio_real
        if t.get("maqueta"):        # 2.2: la maqueta manda (una píldora con su raya, sin cápsulas ni aro en la hora)
            islas = bool(a["dock_islas"] and t["unica"])
            return {**self._con_retoques({**t, "maqueta": False}), "maqueta": True, "separar": not islas, "islasDock": islas,
                    "anilloReloj": False, "capsulas": False}
        return {**t, "acrilico": acrilico, "acrilicoFuerza": min(1.0, temas.alfa_de(op) / 0.6) if acrilico else 0.0,
                "cristal": vidrio_real,
                "separar": bool(a["separar"] and t["unica"] and not a["dock_islas"]),
                "islasDock": bool(a["dock_islas"] and t["unica"]), "anilloReloj": bool(a["anillo_reloj"]), "pilas": bool(a["pilas"]),
                "marcaDesliza": bool(a["marca_desliza"]), "prisma": bool(a["prisma"] and not self._contraste),
                "relojVivo": bool(a["reloj_vivo"]) or self._es_isla(), "capsulas": bool(a["capsulas"]),
                "islaDinamica": self._es_isla(),
                # Mica (el fondo de Windows Bar): los dos tonos vivos de tu fondo de pantalla, si se ha leído.
                "mica": [self._camaleon[k] for k in ("acento", "acento2") if self._camaleon.get(k)]}

    @Slot()
    def cristal_movido(self):
        """Una pieza de la barra se movió (o cambió): su vidrio con ella."""
        for p in self.paneles:
            p.poner_vidrio()

    def _tinte_vidrio(self):
        """El color que Windows pone sobre el difuminado: el de la barra, muy suave (la pieza, translúcida,
        pone el resto encima)."""
        col = temas.rgb(self._get_tema()["colores"].get("isla") or "#202020")
        return "#30%02X%02X%02X" % tuple(round(v * 255) for v in col[:3])

    def _set_retoque(self, k, si):
        self.ajustes[k] = si
        self._guardar()
        self.temaCambio.emit()
        self._zonas_vidrio()

    def _zonas_vidrio(self):
        """Qué trozos del fondo hacen falta: los de las barras a la vista."""
        if self.vista:
            return
        t = self._get_tema()
        activo = bool(t["vidrio"] or t["adapta"] or t.get("acrilico")) and self._animar
        zonas = [p.zona_real() for p in self.paneles] if activo else []
        self.fondo.poner(zonas, self.ajustes["vidrio"], activo and bool(zonas))

    def _set_vidrio(self, nivel):
        self.ajustes["vidrio"] = nivel
        self._guardar()
        self._zonas_vidrio()

    def _set_opacidad(self, n):
        self.ajustes["opacidad"] = n
        self._guardar()
        self._actualizar_camaleon(avisar=False)
        self.temaCambio.emit()
        self._zonas_vidrio()             # de opaca a vidrio (o al revés): el difuminado de detrás, sí o no

    tema = Property("QVariantMap", _get_tema, notify=temaCambio)

    @Slot(str)
    def elegir(self, ident):
        self.ajustes.update(tema=ident, auto=False)
        self._guardar()
        self._aplicar_tema(self._tema_que_toca())

    def sitio(self, x, y):
        """Función que coloca una ventanita junto a la barra, frente a ese punto."""
        g = (QGuiApplication.screenAt(QPoint(round(x), round(y))) or self.app.primaryScreen()).geometry().getRect()
        t = self._get_tema()
        hueco = temas.forma_menus(t, self.ajustes["menus"])[1]
        dock = None
        try:                                   # el dock de esa pantalla: el menú no sale por sus lados
            for p in self.paneles:
                if p.pantalla is not None and p.pantalla.geometry().contains(QPoint(round(x), round(y))):
                    dock = self._rect_dock(p)
                    break
        except Exception:
            dock = None
        return lambda an, al: sitio.colocar(t["lado"], (x, y), an, al, g, self.alto(), hueco, dock=dock)

    def _donde_panel(self, hwnd, rect):
        """Para barra/paneles.py: (lado, pantalla, barra) en píxeles físicos de la pantalla
        de ese panel de Windows, o None si allí la barra no está a un lado."""
        lado = self.ajustes["posicion"]
        if lado not in ("izquierda", "derecha"):
            return None
        cx, cy = (rect[0] + rect[2]) / 2, (rect[1] + rect[3]) / 2
        for p in self.paneles:
            s = p.pantalla
            f = s.devicePixelRatio()
            g = s.geometry()
            pant = (round(g.x() * f), round(g.y() * f), round((g.x() + g.width()) * f), round((g.y() + g.height()) * f))
            if pant[0] <= cx < pant[2] and pant[1] <= cy < pant[3]:
                x, y, an, al = p.zona_real()
                return lado, pant, (round(x * f), round(y * f), round((x + an) * f), round((y + al) * f))
        return None

    def esquinas_menus(self):
        return temas.forma_menus(self._get_tema(), self.ajustes["menus"])[0]

    def _set_menus(self, modo):
        self.ajustes["menus"] = modo
        self._guardar()

    def _set_posicion(self, lado):
        self.ajustes["posicion"] = lado
        self._guardar()
        self._quitar_previa()
        self.temaCambio.emit()
        v = self._ajustes_vista
        if v is not None and v.isVisible():                     # que no quede debajo de la barra
            g = v.geometry()
            x, y = self.sitio(g.center().x(), g.center().y())(g.width(), g.height())
            v.setGeometry(x, y, g.width(), g.height())

    @Slot()
    def mover_al_raton(self):
        """Se soltó la barra tras arrastrarla: al lado más cercano."""
        pos = QCursor.pos()
        g = (QGuiApplication.screenAt(pos) or self.app.primaryScreen()).geometry().getRect()
        lado = sitio.mas_cerca((pos.x(), pos.y()), g)
        if lado != self.ajustes["posicion"]:
            QTimer.singleShot(0, lambda: self._set_posicion(lado))

    def alto(self):
        return temas.alto_total(self._get_tema())

    def _sistema(self):
        if not self._animar:          # modo juego
            return
        v = self.vol.read()
        g = self.gpu.percent()
        uso = {"cpu": self.cpu.percent(), "ram": sistema.ram_percent(), "gpu": -1 if g is None else g}
        for k, n in uso.items():
            self._historia[k] = (self._historia[k] + [n])[-24:]
        if self._vuelta_red % 3 == 0:            # cada 6 s: cuesta unos 7 ms
            try:
                r, b = self.red.leer(), red.bateria()
                self._red = {"red": red.glifo_red(r), "redTexto": self._texto_red(r),
                             "bateria": red.glifo_bateria(*b) if b else "", "bateriaPct": b[0] if b else -1,
                             "cargando": bool(b and b[1])}
                self._avisos_red(r, b)
            except Exception:
                registrar("red")
        self._vuelta_red += 1
        self._set_datos({**uso, "microfono": self._microfono(), "microMudo": self._mic_mudo, "historia": dict(self._historia) if self.temas[self._elegido]["medidor"] == "onda" else {},
                         "volumen": v[0] if v else 0, "silencio": v[1] if v else True, **self._red})

    def _microfono(self):
        """Los programas que graban del micrófono, por su nombre; avisa en la isla del que empieza."""
        try:
            exes = audio.grabando()
        except Exception:
            registrar("micrófono")
            return []
        nombres = {i["exe"].lower(): i["nombre"] for i in self._ventanas_info}
        quien = []
        for e in exes:
            p = programas.principal(e)
            quien.append(nombres.get(p.lower()) or os.path.splitext(os.path.basename(p))[0])
        quien = list(dict.fromkeys(quien))
        self._mic_mudo = bool(quien) and self._micro_silenciado()
        for n in quien:
            if n not in self._mic_antes:
                if self._mic_mudo:           # empieza a grabar con el micro silenciado: no te oiría
                    self._avisar({"icono": actividades.MIC_MUDO, "tipo": "error", "importante": True,
                                  "titulo": "Micrófono silenciado", "detalle": f"{n} lo está usando, pero no te oye · Clic: activarlo",
                                  "hacer": self.activar_micro})
                else:
                    self._avisar({"icono": actividades.MIC, "tipo": "aviso", "importante": True, "titulo": "Micrófono en uso", "detalle": n,
                                  "hacer": lambda: os.startfile("ms-settings:privacy-microphone")})
        self._mic_antes = quien
        return quien

    @staticmethod
    def _micro_silenciado():
        """El micrófono predeterminado, silenciado o con el volumen a 0."""
        try:
            n = control.nivel(control.ENTRADA)
        except Exception:
            registrar("micrófono silenciado")
            return False
        return bool(n) and (n[1] or n[0] == 0)

    @Slot()
    def activar_micro(self):
        """Quita el silencio del micrófono (y, si estaba a 0, lo sube a la mitad); se ve al momento."""
        try:
            control.silenciar(False, control.ENTRADA)
            n = control.nivel(control.ENTRADA)
            if n and n[0] == 0:
                control.poner_nivel(50, control.ENTRADA)
        except Exception:
            registrar("activar el micrófono")
        self._mic_mudo = False
        self._set_datos({**self._datos, "microMudo": False})
        self._recalcular_actividades()

    @staticmethod
    def _texto_red(r):
        if r["tipo"] == "no":
            return "Sin conexión"
        nombre = r["nombre"] + (f" ({r['senal']} %)" if r["tipo"] == "wifi" else "")
        return nombre + ("" if r["internet"] else " · sin internet")

    def _set_datos(self, d):
        if d != self._datos:
            self._datos = d
            self.datosCambio.emit()

    datos = Property("QVariantMap", lambda self: self._datos, notify=datosCambio)

    # ----- temporizador (se pone desde el buscador: «10 min», «pomodoro») -----
    def _empezar_cuenta(self, segundos, pomodoro=False, fase="trabajo", descanso=0):
        if pomodoro and self.ajustes["concentrar_pomodoro"]:
            if fase == "trabajo" and not self._concentrado:
                self._concentrado_por_pomodoro = True
                self.concentrarse(True)
            elif fase != "trabajo" and self._concentrado_por_pomodoro:
                self.concentrarse(False, avisar=False)        # ya sale «Pomodoro hecho»
        self._cuenta = {"fin": time.monotonic() + segundos, "total": segundos, "pomodoro": pomodoro, "fase": fase,
                        "descanso": descanso, "hecho": 0.0}
        if self._t_cuenta is None:
            self._t_cuenta = QTimer(self)
            self._t_cuenta.setInterval(1000)
            self._t_cuenta.timeout.connect(self._tic_cuenta)
        self._t_cuenta.start()
        self._tic_cuenta()

    def _tic_cuenta(self):
        c = self._cuenta
        if not c:
            self._t_cuenta.stop()
            return
        ahora = time.monotonic()
        if c["hecho"]:                           # «¡Tiempo!» se queda un rato y se va
            if ahora - c["hecho"] > 10:
                self._cuenta = None
                self._t_cuenta.stop()
            self.cuentaCambio.emit()
            return
        if c["fin"] - ahora > 0:
            self.cuentaCambio.emit()
            return
        try:
            import winsound
            winsound.MessageBeep(0x40)
        except Exception:
            pass
        if c["pomodoro"] and c["fase"] == "trabajo":
            self.modos.pomodoro_hecho(c["total"])
        if c["pomodoro"] and c["fase"] == "trabajo" and c["descanso"]:
            self._avisar({"icono": "", "tipo": "ok", "importante": True, "titulo": "Pomodoro hecho", "detalle": buscador.duracion(c["descanso"]) + " de descanso",
                          "acciones": [("Saltar descanso", lambda t=c["total"], d=c["descanso"]: self._empezar_cuenta(t, True, descanso=d)),
                                       ("Parar", self.parar_cuenta)]})
            self._empezar_cuenta(c["descanso"], True, "descanso")
            return
        if self._concentrado_por_pomodoro:
            self.concentrarse(False, avisar=False)            # ya sale el del temporizador
        titulo = "Descanso terminado" if c["fase"] == "descanso" else "Temporizador"
        self._avisar({"icono": "", "tipo": "ok", "importante": True, "titulo": titulo, "detalle": buscador.duracion(c["total"]) + " cumplidos",
                      "acciones": [("Otro pomodoro", self._otro_pomodoro) if c["fase"] == "descanso"
                                   else ("+5 min", lambda: self._empezar_cuenta(300)),
                                   ("Parar", self.parar_cuenta)]})
        c["hecho"] = ahora
        self.cuentaCambio.emit()

    def _otro_pomodoro(self):
        trabajo, descanso = self.ajustes["pomodoro"]          # en minutos (Funciones → Pomodoro)
        self._empezar_cuenta(trabajo * 60, True, descanso=descanso * 60)

    @Slot()
    def parar_cuenta(self):
        if self._concentrado_por_pomodoro:
            self.concentrarse(False)
        self._cuenta = None
        if self._t_cuenta:
            self._t_cuenta.stop()
        self.cuentaCambio.emit()

    def _get_cuenta(self):
        c = self._cuenta
        if not c:
            return {}
        if c["hecho"]:
            return {"texto": "¡Tiempo!", "fase": c["fase"], "hecho": True, "parte": 1}
        queda = max(0, round(c["fin"] - time.monotonic()))
        h, r = divmod(queda, 3600)
        texto = f"{h}:{r // 60:02d}:{r % 60:02d}" if h else f"{r // 60}:{r % 60:02d}"
        return {"texto": texto, "fase": c["fase"], "hecho": False, "parte": 1 - queda / c["total"],
                "pomodoro": c["pomodoro"]}

    cuenta = Property("QVariantMap", _get_cuenta, notify=cuentaCambio)

    # ----- modo concentración -----
    @Slot(bool)
    def concentrarse(self, si, avisar=True):
        """Esconde lo que distrae (temas.con_concentracion) y la isla solo avisa de lo importante.
        `avisar`: False cuando ya sale otro aviso (el del pomodoro) que no hay que tapar."""
        if si == self._concentrado:
            return
        if not si:
            self._concentrado_por_pomodoro = False
        if avisar:
            self._avisar({"icono": "", "tipo": "info", "importante": True,
                          "titulo": "Concentración" if si else "Fin de la concentración",
                          "detalle": "Solo avisos importantes" if si else "Todo vuelve a la barra"})
        self._concentrado = si
        self.concentracionCambio.emit()
        self.temaCambio.emit()

    concentrado = Property(bool, lambda self: self._concentrado, notify=concentracionCambio)
    # El «Tamaño del texto» de Windows para globos, menús y avisos (WCAG 1.4.4); la barra no lo usa
    # porque su alto es fijo, como el de la de Windows.
    escala = Property(float, lambda self: self._escala, notify=escalaCambio)

    @Slot(result=bool)
    def tecla_esc(self):
        """¿Se acaba de pulsar Esc? Para cerrar los globos (WCAG 1.4.13), sin gancho de teclado."""
        return bool(win.user32.GetAsyncKeyState(0x1B) & 0x8001)

    def _set_concentrar_pomodoro(self, si):
        self.ajustes["concentrar_pomodoro"] = si
        self._guardar()

    def _set_musica(self, d):
        d = dict(d)
        crudo = d.pop("portada", b"")
        if crudo != self._portada_cruda:          # la carátula, una vez por canción
            self._portada_cruda = crudo
            img = QImage.fromData(crudo) if crudo else QImage()
            if img.isNull():
                self.almacen.imagenes.pop("portada", None)
                self.almacen.imagenes.pop("portada-disco", None)
            else:
                cuadrada = img.scaled(128, 128, Qt.AspectRatioMode.KeepAspectRatioByExpanding,
                                      Qt.TransformationMode.SmoothTransformation)
                self.almacen.poner("portada", cuadrada)
                self.almacen.poner("portada-disco", portada_disco(cuadrada))
        d["portada"] = self.almacen.url("portada")
        d["portadaDisco"] = self.almacen.url("portada-disco") if self.almacen.get("portada-disco") is not None else ""
        self._cancion = d
        self.musicaCambio.emit()
        if d.get("titulo") and d.get("sonando"):
            clave = (d["titulo"], d.get("artista", ""))
            if self._ult_cancion is not None and clave != self._ult_cancion:
                self._aviso_cancion = clave
                self._avisar(self._aviso_musica(d))
            self._ult_cancion = clave
        # Si la carátula llega después del aviso (Spotify), la isla la recoge.
        if crudo and self._isla and self._isla.isVisible() and self._aviso_cancion == (d["titulo"], d.get("artista", "")):
            self._avisar(self._aviso_musica(d))

    def _aviso_musica(self, d):
        """El de una canción: con su carátula y, al pasar el ratón, anterior, pausa y siguiente."""
        return {"icono": "", "tipo": "musica", "titulo": d["titulo"], "detalle": d.get("artista", ""),
                "imagen": self.almacen.get("portada"), "sonando": d.get("sonando", False),
                "controles": self.musica.orden}

    # ----- ventanas que piden atención (barra/atencion.py) -----
    def _pide_atencion(self, h):
        if h == win.user32.GetForegroundWindow():
            self.atencion.piden.discard(h)
            return
        exe = programas.principal(win.app_exe(h))
        nombre, titulo = self._nombre(h, exe), win.title(h)
        try:
            imagen = self.almacen.get(self.almacen.de_ventana(h, win.app_exe(h)))
        except Exception:
            registro.fallo("atención: icono")
            imagen = None
        self._avisar({"icono": "", "tipo": "aviso", "imagen": imagen, "titulo": nombre or titulo or "Un programa te llama",
                      "detalle": titulo if titulo != nombre else "", "hacer": lambda: win.activate(h)})

    # ----- buscador (barra/buscador.py) -----
    def _poner_atajo_buscar(self):
        """Desde 2.1 no hay atajo propio: Alt+Espacio queda libre para Windows y los demás programas."""

    def _set_vista_tareas(self, si):
        self.ajustes["vista_tareas"] = si
        self._guardar()
        self.temaCambio.emit()

    def _set_pantallas(self, modo):
        self.ajustes["pantallas"] = modo
        self._guardar()
        self._quitar_previa()
        self.actualizar_ventanas()

    def _set_barra_busqueda(self, si):
        self.ajustes["barra_busqueda"] = si
        self._guardar()
        self.temaCambio.emit()

    def _set_buscador(self, si):
        self.ajustes["buscador"] = si
        self._guardar()
        self._poner_atajo_buscar()

    def _leer_apps(self):
        if self._apps_hilo and self._apps_hilo.is_alive():
            return
        def leer():
            try:
                self._apps.emit(apps_inicio.leer())
            except Exception:
                registrar("apps del menú Inicio")
        self._apps_hilo = threading.Thread(target=leer, daemon=True)
        self._apps_hilo.start()

    def _apps_leidas(self, lista):
        self._apps_lista, self._apps_hora = lista, time.monotonic()
        if self._buscador:
            self._buscador.poner_apps(lista)

    def _icono_resultado(self, r):
        if r["tipo"] == "ventana":               # image://iconos/<nombre>/<revisión>
            partes = r.get("icono", "").split("/")
            return self.almacen.get(partes[3]) if len(partes) > 3 else None
        if r["tipo"] == "reciente":              # el icono del archivo (o de su programa)
            if r["id"] not in self._iconos_apps:
                nombre = self.almacen.de_archivo(r["id"])
                self._iconos_apps[r["id"]] = self.almacen.get(nombre) if nombre else None
            return self._iconos_apps[r["id"]]
        if r["tipo"] != "app":
            return None
        if r["id"] not in self._iconos_apps:
            nombre = self.almacen.de_app(r["id"])
            self._iconos_apps[r["id"]] = self.almacen.get(nombre) if nombre else None
        return self._iconos_apps[r["id"]]

    def _usado(self, r):
        if r["tipo"] == "concentracion":
            self.concentrarse(not self._concentrado)
            return
        if r["tipo"] == "ajustes_barra":
            QTimer.singleShot(150, self.menu)       # cuando el buscador ya se ha ido
            return
        if r["tipo"] == "espacio":
            QTimer.singleShot(150, lambda: self.abrir_espacio(r["id"]))
            return
        if r["tipo"] == "guardar_espacio":
            QTimer.singleShot(150, self._pedir_espacio)
            return
        if r["tipo"] == "orden":                 # «turbo 30», «juego», «vol 50»... (modos.orden)
            hecho = self.modos.ejecutar(r["id"])
            if hecho:
                self._contar(hecho, "")
            return
        if r["tipo"] == "temporizador":
            if r["pomodoro"]:                    # sus minutos se quedan para la próxima vez
                self.ajustes["pomodoro"] = [r["segundos"] // 60, r["descanso"] // 60]
                self._guardar()
            self._empezar_cuenta(r["segundos"], r["pomodoro"], descanso=r.get("descanso", 0))
            return
        if r["tipo"] != "app":
            return
        usos = self.ajustes["lanzados"]
        usos[r["id"]] = usos.get(r["id"], 0) + 1
        if len(usos) > 200:                      # solo los más usados
            self.ajustes["lanzados"] = dict(sorted(usos.items(), key=lambda x: -x[1])[:150])
        self._guardar()

    @Slot()
    def abrir_buscador(self, texto=""):
        """Desde 2.1, buscar es cosa de Windows (Win+S); con un texto, el menú Inicio de la barra, que busca
        lo mismo dentro de él."""
        if self.vista or not self.paneles:
            return
        if texto and self.ajustes["inicio"] == "barra":
            p = self._principal()
            if p:
                x, y, an, al = p.zona_real()
                self.abrir_inicio(x + an / 2, y + al / 2)
                if self._inicio is not None and self._inicio.visible():
                    raiz = self._inicio.raiz()
                    if raiz is not None:
                        raiz.setProperty("texto", texto)
                return
        win.press(0x5B, 0x53)

    def _ctrl(self):
        """Los controles de sonido y radios (barra/controles.py), compartidos por el panel y el buscador."""
        if self._controles is None:
            self._controles = controles.Controles(self)
            self._controles.estadoCambio.connect(self._rapidos_cambian)
        return self._controles

    def _rapidos(self):
        """Los accesos rápidos del buscador, con su estado (buscador.accesos)."""
        return buscador.accesos(self._ctrl()._estado, self._concentrado)

    def _leer_radios(self):
        try:
            self._ctrl().leer_rapido()
        except Exception:
            registrar("accesos rápidos: leer al arrancar")

    def _rapidos_cambian(self):
        if self._buscador is not None and self._buscador.isVisible():
            self._buscador.poner_rapidos(self._rapidos(), buscador.niveles(self._ctrl()._estado))

    def _hacer_rapido(self, ident):
        c = self._ctrl()
        if ident == "wifi":
            c.alternar_wifi()
        elif ident == "bluetooth":
            c.alternar_bluetooth()
        elif ident == "sonido":
            c.silenciar()
        elif ident == "concentracion":
            self.concentrarse(not self._concentrado)
        elif ident == "captura":            # cuando el buscador ya no sale en la foto
            QTimer.singleShot(250, lambda: os.startfile("ms-screenclip:"))
        elif ident == "ajustes":
            QTimer.singleShot(150, self.menu)
        self._rapidos_cambian()

    def _poner_nivel(self, ident, valor):
        """Un deslizador del buscador: el volumen o el brillo."""
        if ident == "volumen":
            self._ctrl().poner_volumen(valor)
        elif ident == "brillo":
            self._ctrl().poner_brillo(valor)

    def _rect_dock(self, p):
        """(x, y, ancho, alto) del dock de ese panel en la pantalla (qml/Barra.qml, «islaDock»), o None.
        Escondido, el de fuera de la pantalla: el buscador sale entonces del borde."""
        raiz = p.view.rootObject()
        it = raiz.findChild(QObject, "islaDock") if raiz is not None else None
        if it is None or p.pantalla is None or it.width() <= 0 or it.height() <= 0:
            return None
        g = it.mapToGlobal(0, 0)
        x, y, an, al = round(g.x()), round(g.y()), round(it.width()), round(it.height())
        px, py, pan, pal = p.pantalla.geometry().getRect()
        x, y = max(px, min(x, px + pan - an)), max(py, min(y, py + pal - al))
        return x, y, an, al

    # ----- isla dinámica -----
    def _apuntar_aviso(self, aviso, visto):
        """Al historial (barra/avisos.py). Solo cuenta como «sin ver» lo que pide algo (un botón, abrir
        el programa) o es importante: «Conectado» o «Concentración» no hace falta recuperarlos."""
        if self.vista:
            return 0
        pide = bool(aviso.get("hacer") or aviso.get("acciones") or aviso.get("importante"))
        imagen = ""
        img = aviso.get("imagen")
        if img is not None and not img.isNull():
            nombre = f"aviso-{self.avisos._n + 1}"
            self.almacen.poner(nombre, img)
            imagen = self.almacen.url(nombre)
            for viejo in [n for n in self.almacen.imagenes if n.startswith("aviso-")][:-30]:
                self.almacen.imagenes.pop(viejo, None)
        try:
            return self.avisos.poner(aviso, visto=visto or not pide, imagen=imagen)
        except Exception:
            registrar("avisos: apuntar")
            return 0

    def _avisar(self, aviso):
        bloqueado = (not self.ajustes["isla"] or self._plena or not self._animar or not self.paneles
                     or (self._concentrado and not aviso.get("importante")))
        al_reloj = (self.ajustes["reloj_vivo"] and self.ajustes["posicion"] not in sitio.VERTICALES) or self._es_isla()
        # Lo que no se ve (modo juego, concentración...) o va al reloj queda «sin ver» hasta que lo mires.
        ident = self._apuntar_aviso(aviso, visto=not bloqueado and not al_reloj)
        if bloqueado or self.vista:
            return
        aviso = {**aviso, "escala": self._escala, "id_historial": ident,
                 "dura": {"normal": isla.DURA, "larga": isla.DURA * 3, "fija": 0}.get(self.ajustes["isla_duracion"], isla.DURA)}
        if al_reloj:
            self._aviso_al_reloj(aviso)          # Reloj vivo: en la pastilla de la hora, no en una isla aparte
            return
        try:
            p = next((x for x in self.paneles if x.primaria), self.paneles[0])
            x, y, an, al = p.zona_real()
            if self._isla is None:
                self._isla = isla.Isla()
            self._isla.avisar(aviso, self.sitio(x + an / 2, y + al / 2), self._get_tema())
        except Exception:
            registrar("isla")

    def _set_isla(self, si):
        self.ajustes["isla"] = si
        self._guardar()
        if not si and self._isla:
            self._isla.hide()
        if not si:
            self.cerrar_aviso_reloj()

    # ----- Reloj vivo: la hora se estira para contar el aviso (Funciones → En el reloj) -----
    def _aviso_al_reloj(self, aviso):
        if self._isla is not None and self._isla.isVisible():
            self._isla.hide()
        img = aviso.get("imagen")
        if img is not None and not img.isNull():
            self.almacen.poner("aviso_reloj", img)
        self._aviso_reloj_n += 1
        self._aviso_reloj_py = aviso
        self._aviso_reloj = {"n": self._aviso_reloj_n, "titulo": aviso.get("titulo", ""), "detalle": aviso.get("detalle", ""),
                             "icono": aviso.get("icono", ""), "dura": aviso["dura"],
                             "imagen": self.almacen.url("aviso_reloj") if img is not None and not img.isNull() else "",
                             "color": isla.color_de(aviso.get("tipo", "info"), self._get_tema()["colores"]).name(),
                             "acciones": [t for t, _ in aviso.get("acciones") or []][:2],
                             "pulsable": bool(aviso.get("hacer"))}
        self._fin_aviso_reloj = time.monotonic() + aviso["dura"] / 1000
        if aviso["dura"] > 0:
            self._t_aviso_reloj.start(aviso["dura"])
        else:
            self._t_aviso_reloj.stop()
        self.avisoRelojCambio.emit()

    avisoReloj = Property("QVariantMap", lambda self: self._aviso_reloj, notify=avisoRelojCambio)

    @Slot()
    def cerrar_aviso_reloj(self):
        self._t_aviso_reloj.stop()
        if self._aviso_reloj:
            self._aviso_reloj, self._aviso_reloj_py = {}, None
            self.almacen.imagenes.pop("aviso_reloj", None)
            self.avisoRelojCambio.emit()

    @Slot(int)
    def pulsar_aviso_reloj(self, i):
        """Un clic en el aviso del reloj: -1, lo que hace el aviso (abrir el programa...); si no, esa acción."""
        a = self._aviso_reloj_py
        if not a:
            return
        acciones = a.get("acciones") or []
        hacer = a.get("hacer") if i < 0 else acciones[i][1] if i < len(acciones) else None
        if a.get("id_historial"):
            self.avisos.marcar(a["id_historial"])
        self.cerrar_aviso_reloj()
        if hacer:
            try:
                hacer()
            except Exception:
                registrar("aviso del reloj")

    @Slot(bool)
    def aviso_reloj_encima(self, si):
        """Con el ratón encima no se va (WCAG 2.2.1); al salir, le queda lo que le quedaba (al menos 1,5 s)."""
        if not self._aviso_reloj or self._aviso_reloj["dura"] <= 0:
            return
        if si:
            if self._aviso_reloj_py and self._aviso_reloj_py.get("id_historial"):
                self.avisos.marcar(self._aviso_reloj_py["id_historial"])
            self._queda_aviso_reloj = max(0.0, self._fin_aviso_reloj - time.monotonic())
            self._t_aviso_reloj.stop()
        else:
            queda = max(1.5, self._queda_aviso_reloj)
            self._fin_aviso_reloj = time.monotonic() + queda
            self._t_aviso_reloj.start(round(queda * 1000))

    def _avisos_red(self, r, b):
        antes, self._red_antes = self._red_antes, (r["tipo"], r["internet"], r["nombre"])
        if antes is not None and antes != self._red_antes:
            if r["internet"]:
                self._avisar({"icono": red.glifo_red(r), "tipo": "ok",
                              "titulo": "Conectado", "detalle": r["nombre"]})
            else:
                self._avisar({"icono": red.glifo_red(r), "tipo": "error",
                              "titulo": "Sin internet" if r["tipo"] != "no" else "Sin conexión", "detalle": r["nombre"],
                              "acciones": [("Ajustes de red", lambda: os.startfile("ms-settings:network-status"))]})
        bat, self._bat_antes = self._bat_antes, b
        if b and bat:
            if b[1] and not bat[1]:
                self._avisar({"icono": red.glifo_bateria(*b), "tipo": "ok",
                              "titulo": "Cargando", "detalle": f"{b[0]} %"})
            elif not b[1] and b[0] <= 20 < bat[0]:
                self._avisar({"icono": red.glifo_bateria(*b), "tipo": "error", "importante": True,
                              "titulo": "Batería baja", "detalle": f"Queda un {b[0]} %",
                              "acciones": [("Ahorro de batería", lambda: os.startfile("ms-settings:batterysaver"))]})

    cancion = Property("QVariantMap", lambda self: self._cancion, notify=musicaCambio)

    # ----- isla dinámica: actividades en vivo y su panel (qml/PanelIsla.qml) -----
    def _es_isla(self):
        """El dock lleva la isla (lo que está en marcha, junto a la hora) en horizontal; en una columna no cabe."""
        return self.ajustes["posicion"] not in sitio.VERTICALES

    def _recalcular_actividades(self):
        hay = []
        if self._es_isla():
            try:
                hay = actividades.juntar(microfono=self._datos.get("microfono") or (), micro_mudo=bool(self._datos.get("microMudo")),
                                         cuenta=self._get_cuenta(),
                                         concentrado=self._concentrado, progreso=self._progreso_reloj,
                                         modos=self.modos._estado(), cancion=self._cancion)
            except Exception:
                registrar("actividades")
        if hay != self._actividades:
            self._actividades = hay
            self.actividadesCambio.emit()

    actividades = Property("QVariantList", lambda self: self._actividades, notify=actividadesCambio)
    piden = Property(bool, lambda self: self._piden, notify=pidenCambio)

    @Slot(float, float)
    def abrir_isla(self, x, y):
        """Clic en la pastilla de la isla: el panel con todo lo que está en marcha."""
        self._quitar_previa()
        if self._globo is not None:
            self._globo.ocultar()
        try:
            self._emergente("_panel_isla", "PanelIsla.qml", "Isla dinámica").alternar(self.sitio(x, y))
        except Exception:
            registrar("panel de la isla")

    # ----- el globo de la música (2.3): un mini reproductor encima del círculo, sin que la barra crezca -----
    @Slot(float, float)
    def globo_musica(self, x, y):
        """El ratón lleva un momento sobre el círculo de la música: sale el globo (sin quitar el foco)."""
        self._globo_sobre[0] = True
        self._globo_cierra.stop()
        if self._hay_menu_abierto():
            return
        try:
            if self._globo is None:
                self._globo = emergente.Emergente(self.motor, os.path.join(AQUI, "qml", "Globo.qml"),
                                                  {"barra": self}, "Música", foco=False)
            if not self._globo.visible():
                self._globo.mostrar(self.sitio(x, y))
        except Exception:
            registrar("globo de la música")

    @Slot(bool)
    def musica_encima(self, si):
        """El ratón entra o sale del círculo de la música."""
        self._globo_sobre[0] = si
        self._globo_tal()

    @Slot(bool)
    def globo_encima(self, si):
        """El ratón entra o sale del globo."""
        self._globo_sobre[1] = si
        self._globo_tal()

    def _globo_tal(self):
        if any(self._globo_sobre):
            self._globo_cierra.stop()
        else:
            self._globo_cierra.start()

    def _cerrar_globo(self):
        if self._globo is not None and not any(self._globo_sobre):
            self._globo.ocultar()

    def _hay_menu_abierto(self):
        return any(e is not None and e.visible() for e in (self._panel_isla, self._calendario, self._lista_avisos))

    @Slot(str, str)
    def hacer_actividad(self, ident, que):
        """Un botón del panel de la isla: `ident` es la actividad, `que` lo que se pide."""
        if ident == "musica" and que in ("anterior", "pausa", "siguiente"):
            self.accion(que)
        elif ident == "cuenta":
            self.parar_cuenta()
        elif ident == "foco":
            self.concentrarse(False)
        elif ident == "descarga":
            self.ir_al_progreso()
        elif ident == "microfono":
            if que == "activar":
                self.activar_micro()
            else:
                os.startfile("ms-settings:privacy-microphone")
        elif ident == "turbo":
            self.modos.turbo(False)
        elif ident == "modo":
            self.modos.aplicar("")
        if self._panel_isla is not None and ident != "musica":
            self._panel_isla.ocultar()

    mes = Property(int, lambda self: time.localtime().tm_mon, notify=momentoCambio)
    def _set_animaciones(self, a):
        self.ajustes["animaciones"] = a
        self._guardar()
        self.ritmoCambio.emit()
        self.animarCambio.emit()

    # Milisegundos entre fotogramas de los fondos, y si se mueven.
    def _animaciones(self):
        """Las elegidas; ninguna si en Windows están apagados los efectos de animación (WCAG 2.3.3)."""
        return self.ajustes["animaciones"] if self._anima_windows else "ninguna"

    ritmo = Property(int, lambda self: reposo.ritmo(self._animaciones(), self._luz), notify=ritmoCambio)
    # En --vista los fondos se quedan quietos: cada foto sale igual en dos pasadas (tests/comparar_temas.py).
    mover = Property(bool, lambda self: not getattr(self, "_hora_fija", "") and reposo.mover(
        self._animar, self._animaciones(), self._inactivo, self._oculto, self._luz), notify=ritmoCambio)

    def _ver_inactividad(self):
        """Tras un rato sin tocar nada, con la pantalla bloqueada o la barra escondida, los dibujos se paran;
        con batería van más despacio."""
        estado = (win.segundos_inactivo() > INACTIVO,
                  win.pantalla_bloqueada() or bool(self.paneles) and all(p.escondida for p in self.paneles),
                  reposo.corriente(red.bateria_estado()))
        if estado != (self._inactivo, self._oculto, self._luz):
            self._inactivo, self._oculto, self._luz = estado
            self.ritmoCambio.emit()

    # El escritorio virtual en el que estás y cuántos hay.
    escritorio = Property("QVariantMap", lambda self: {"n": self._escritorio[0], "total": self._escritorio[1]},
                          notify=escritorioCambio)

    # Falso en modo juego: nada se anima ni se consulta.
    # Si se anima: no en pantalla completa (modo juego), ni con «Animaciones: ninguna» o los efectos de
    # animación apagados en Windows (antes estos dos solo paraban los fondos, no los botones ni los menús).
    animar = Property(bool, lambda self: self._animar and self._animaciones() != "ninguna", notify=animarCambio)

    titulo = Property(str, lambda self: self._titulo, notify=tituloCambio)
    # Reloj vivo: lo que se está descargando o copiando, el que va más despacio
    # ({"estado", "valor", "nombre", "icono", "mas"}, o {} si nada).
    progresoReloj = Property("QVariantMap", lambda self: self._progreso_reloj, notify=progresoCambio)

    def _poner_progreso_reloj(self, info):
        p = {}
        if self.ajustes["reloj_vivo"] or self._es_isla():
            con = [(self._progreso[i["hwnd"]], i) for i in info if i["hwnd"] in self._progreso]
            if con:
                # Primero los que tienen medida (el más lento); sin medida, solo si no hay otro.
                orden = sorted(con, key=lambda x: (x[0]["estado"] == "indeterminado", x[0]["valor"]))
                prog, i = orden[0]
                p = {"estado": prog["estado"], "valor": int(prog["valor"]), "nombre": i["nombre"], "icono": i["icono"],
                     "hwnd": str(i["hwnd"]), "mas": len(con) - 1}
        if p != self._progreso_reloj:
            self._progreso_reloj = p
            self.progresoCambio.emit()

    @Slot()
    def ir_al_progreso(self):
        h = self._progreso_reloj.get("hwnd")
        if h:
            win.activate(int(h))

    @Slot(int)
    def volumen_musica(self, paso):
        """La rueda sobre la música del Reloj vivo: el volumen del programa que suena (si se sabe cuál);
        si no, el general."""
        app = (self._cancion.get("app") or "").lower()
        if app.endswith(".exe"):
            cual = lambda exe: os.path.basename(exe).lower() == app           # noqa: E731
        elif "!" in app:                                                    # de la Tienda: «Familia_editor!App»
            familia = app.split("!")[0].split("_")[0]
            cual = lambda exe: familia in exe.lower()                         # noqa: E731
        else:
            cual = None
        try:
            if cual is None or audio.cambiar_volumen_si(cual, paso) is None:
                v = self.vol.read()
                if v:
                    control.poner_nivel(v[0] + paso)
            QTimer.singleShot(60, self._sistema)
        except Exception:
            registrar("volumen de la música")

    # Prisma: el color propio del icono del programa activo ("" si no tiene o está apagado).
    tonoActivo = Property(str, lambda self: self._tono_activo, notify=tonoCambio)
    # Los avisos que ya pasaron (barra/avisos.py): el número de «sin ver» junto a la hora, y el calendario.
    historial = Property(QObject, lambda self: self.avisos, constant=True)

    # ----- ventanas -----
    def pronto(self):
        """Algo cambió en las ventanas: la lista, en un momento. Si ya se espera, no se retrasa: con
        avisos seguidos (un título que cambia sin parar) se pondría al día solo con la revisión."""
        if not self._t_pronto.isActive():
            self._t_pronto.start()

    def actualizar_ventanas(self):
        try:
            self._actualizar_ventanas()
        except Exception:
            registrar("ventanas")

    def _actualizar_ventanas(self):
        visto = temas.windows_centrado(), temas.apariencia_windows()
        if visto != (self._centrado, self._apariencia):
            self._centrado, self._apariencia = visto
            self.temaCambio.emit()
        activa = win.user32.GetForegroundWindow()
        self._vueltas += 1
        if not self.vista:
            self._ver_inactividad()
        todas = win.windows()
        self.almacen.olvidar_ventanas(set(todas))
        piden = set()
        if self.atencion:
            self.atencion.olvidar(set(todas) - {activa})
            piden = self.atencion.piden
        hwnds = self.escritorios.filtrar(todas)       # las de otros escritorios virtuales, no
        e = win.escritorio_actual()
        if e != self._escritorio:
            self._escritorio = e
            self.escritorioCambio.emit()
        info = []
        self._ids = {h: i for h, i in self._ids.items() if h in todas}
        self._progreso = {h: p for h, p in self._progreso.items() if h in todas}
        progreso = self._progreso if self.ajustes["progreso"] else {}
        self._marcas = {h: m for h, m in self._marcas.items() if h in todas}
        marcas = self._marcas if self.ajustes["marcas"] else {}
        for z, h in enumerate(hwnds):            # de la más reciente a la más antigua
            exe = programas.principal(win.app_exe(h))
            info.append({"hwnd": h, "exe": exe, "titulo": win.title(h), "z": z,
                         "activa": h == activa and not win.user32.IsIconic(h),
                         "clave": win.clave_exe(exe), "nombre": self._nombre(h, exe),
                         "minimizada": bool(win.user32.IsIconic(h)), "pantalla": win.monitor_of(h), "atencion": h in piden,
                         "progreso": progreso.get(h), "marca": marcas.get(h, ""), "icono": self.almacen.url(self.almacen.de_ventana(h, exe))})
        self._ventanas_info = info
        piden = any(i["atencion"] for i in info)
        if piden != self._piden:
            self._piden = piden
            self.pidenCambio.emit()
        self._poner_progreso_reloj(info)
        tono = self.almacen.tono(next((i["icono"] for i in info if i["activa"]), "")) if self.ajustes["prisma"] else ""
        if tono != self._tono_activo:
            self._tono_activo = tono
            self.tonoCambio.emit()
        self._ver_maximizada(activa)
        titulo = next((i["titulo"] for i in info if i["activa"]), "")
        if titulo != self._titulo:
            self._titulo = titulo
            self.tituloCambio.emit()
        for p in self.paneles:
            p.poner_ventanas(info, self.fijos)
        if self.previa and self.previa.hwnds:
            self.previa.quitar_muertas(hwnds)
        if self.ajustes["modo_juego"] and not self.vista:
            self._modo_juego(activa)

    def _ver_maximizada(self, activa):
        """Transparencia «Automática»: ¿la ventana de delante está maximizada? En el escritorio, no; la
        barra, sus menús y el resto del shell no cuentan (al pulsarlos no debe cambiar)."""
        if not activa:
            return
        clase = win.class_name(activa)
        if clase in ("Progman", "WorkerW"):
            maxi = False
        elif clase in win.SHELL_CLASSES or clase.startswith("Qt"):
            return
        else:
            maxi = bool(win.user32.IsZoomed(activa)) and not win.is_fullscreen(activa)
        if maxi != self._maximizada:
            self._maximizada = maxi
            if self.ajustes["transparencia_auto"]:
                self.temaCambio.emit()
                self._zonas_vidrio()

    def _modo_juego(self, activa):
        """Oculta la barra en las pantallas con algo a pantalla completa."""
        if win.is_fullscreen(activa):
            self._plena[win.monitor_of(activa)] = activa
        elif activa and win.class_name(activa) not in win.SHELL_CLASSES:
            self._plena.pop(win.monitor_of(activa), None)
        for mon, h in list(self._plena.items()):
            if not win.is_fullscreen(h) or win.monitor_of(h) != mon:
                del self._plena[mon]
        for p in self.paneles:
            p.mostrar(p.pantalla_real() not in self._plena, self._vueltas % 2 == 0)
        if self._plena:
            self._quitar_previa()
        animar = not self._plena
        if animar != self._animar:
            self._animar = animar
            if self.musica:
                self.musica.pausada = not animar
            self.animarCambio.emit()
            self.ritmoCambio.emit()

    def _id_tienda(self, h, exe):
        """El identificador de app de la ventana, si es de la Tienda."""
        if h not in self._ids:
            i = ""
            if win.de_la_tienda(h, exe):      # Windows Terminal no lo pone en la ventana: el del proceso
                i = win.app_id(h) or win.app_id_proceso(win.pid_of(h))
            self._ids[h] = i if "!" in i else ""
        return self._ids[h]

    def _nombre(self, h, exe):
        i = self._id_tienda(h, exe)
        return (programas.nombre_tienda(i) if i else "") or programas.nombre(exe)

    def _fila(self, clave):
        for p in self.paneles:
            for f in p.tareas.filas:
                if f["key"] == clave:
                    return f
        return None

    @Slot(str, bool)
    def pulsar_tarea(self, clave, nueva):
        f = self._fila(clave)
        if not f:
            return
        if not f["hwnd"] or nueva:
            self._quitar_previa()
            self._abrir(f)
        elif f["cuenta"] > 1:
            # Varias: se enseñan para elegir; otro clic las esconde.
            if self.previa and self.previa.isVisible() and self.previa.clave == clave and not self._t_previa.isActive():
                if time.monotonic() - self._previa_desde > 0.6:
                    self._quitar_previa()
            elif self._apuntado:
                self._t_previa.stop()
                self._mostrar_previa()
        else:
            self._quitar_previa()
            h = int(f["hwnd"])
            if f["activa"]:
                win.minimize(h)
            else:
                win.activate(h)

    @Slot(str, int, bool, result=int)
    def rodar_tarea(self, clave, paso, ventanas):
        """La rueda sube o baja el volumen del programa (si tiene sonido abierto) y
        devuelve el nuevo, para enseñarlo; si no, o con Mayús, pasa por sus ventanas (y da -1)."""
        f = self._fila(clave)
        if f and f["exe"] and not ventanas:
            try:
                nivel = audio.cambiar_volumen(f["exe"], -5 * paso)
            except Exception:
                registrar("volumen de " + f["exe"])
                nivel = None
            if nivel is not None:
                return nivel
        if f and f["cuenta"] > 1:
            vs = f["ventanas"]
            activa = win.user32.GetForegroundWindow()
            i = (vs.index(activa) + paso) % len(vs) if activa in vs else vs.index(int(f["hwnd"]))
            win.activate(vs[i])
        return -1

    def _entrada(self, f):
        """Lo necesario para anclar o volver a abrir el programa de una fila."""
        ruta = f["ruta"]
        if not ruta and f["hwnd"]:
            i = self._id_tienda(int(f["hwnd"]), f["exe"])
            ruta = TIENDA + i if i else ""
        return {"clave": win.clave_exe(f["exe"]), "exe": f["exe"], "nombre": f["nombre"], "ruta": ruta}

    def _abrir(self, f, modo="open"):
        e = self._entrada(f)
        try:
            os.startfile(e["ruta"] or e["exe"], modo)
        except OSError:
            registrar("abrir " + str(e["exe"]))

    # ----- archivos arrastrados encima -----
    @Slot(str)
    def archivo_encima(self, clave):
        """Un archivo lleva un rato sobre el botón: su ventana pasa delante
        para poder soltarlo dentro, como en la barra de Windows."""
        f = self._fila(clave)
        if f and f["hwnd"]:
            self._quitar_previa()
            win.activate(int(f["hwnd"]))

    @Slot(str, "QVariantList")
    def soltar_archivos(self, clave, urls):
        """Soltados sobre el botón: se abren con ese programa."""
        f = self._fila(clave)
        if not f:
            return
        e = self._entrada(f)
        rutas = [os.path.normpath(QUrl(u).toLocalFile()) for u in urls if QUrl(u).isLocalFile()]
        como = programas.abrir_con(e["exe"], e["ruta"], rutas)
        try:
            if como and como[0] == "exe":
                subprocess.Popen(como[1], cwd=os.path.dirname(como[1][0]), close_fds=True)
            elif como:
                win.shell32.ShellExecuteW(None, "open", como[1], subprocess.list2cmdline(rutas), None, 1)
            elif f["hwnd"]:
                win.activate(int(f["hwnd"]))
        except OSError:
            registrar("soltar en " + str(e["exe"]))

    # ----- arrastrar botones -----
    def arrastrando(self):
        return bool(self._arrastre) and time.monotonic() - self._arrastre < 30      # por si se perdiera el final

    @Slot()
    def empezar_arrastre(self):
        self._quitar_previa()
        self._arrastre = time.monotonic()

    @Slot(QObject)
    def terminar_arrastre(self, lista):
        if not self._arrastre:
            return
        self._arrastre = 0
        claves = list(dict.fromkeys(f["clave"] for f in lista.filas))
        self.ajustes["orden"] = cfg.fusionar_orden(self.ajustes["orden"], claves)
        self._guardar()
        self.actualizar_ventanas()

    def _olvidar_orden(self):
        self.ajustes["orden"] = []
        self._guardar()
        self.actualizar_ventanas()

    # ----- menú de una ventana -----
    @Slot(str)
    def menu_tarea(self, clave):
        self._quitar_previa()
        QTimer.singleShot(0, lambda: self._menu_tarea(clave))

    def _menu_tarea(self, clave):
        f = self._fila(clave)
        if f:
            self._abrir_menu(self._crear_menu_tarea(f))

    def _crear_menu_tarea(self, f):
        m = self._nuevo_menu()
        e = self._entrada(f)
        nombre = QAction(e["nombre"], m)
        nombre.setEnabled(False)
        m.addAction(nombre)
        m.addSeparator()
        if self._poner_saltos(m, f, e):
            m.addSeparator()
        if f["cuenta"] > 1:
            for h, t in list(zip(f["ventanas"], f["titulos"]))[:12]:
                corto = t if len(t) <= 48 else t[:47] + "…"
                m.addAction(corto.replace("&", "&&"), lambda h=h: win.activate(h))
            m.addSeparator()
        m.addAction("Abrir otra ventana" if f["hwnd"] else "Abrir", lambda: self._abrir(f))
        if any(x["clave"] == e["clave"] for x in self.fijos):
            m.addAction("Desanclar de esta barra", lambda: self._anclar(e, False))
        elif e["exe"]:
            m.addAction("Anclar a esta barra", lambda: self._anclar(e, True))
        vs = list(f["ventanas"])
        if len(vs) == 1:
            h = vs[0]
            m.addSeparator()
            if win.user32.IsIconic(h) or win.user32.IsZoomed(h):
                m.addAction("Restaurar", lambda: win.restore(h))
            if not win.user32.IsIconic(h):
                m.addAction("Minimizar", lambda: win.minimize(h))
            if not win.user32.IsZoomed(h):
                m.addAction("Maximizar", lambda: win.maximize(h))
            m.addSeparator()
            m.addAction("Cerrar ventana", lambda: win.close(h))
        elif vs:
            m.addSeparator()
            m.addAction("Minimizar todas", lambda: [win.minimize(h) for h in vs])
            m.addSeparator()
            m.addAction(f"Cerrar las {len(vs)} ventanas", lambda: [win.close(h) for h in vs])
        return m

    def _poner_saltos(self, m, f, e):
        """La lista de saltos del programa: sus tareas y los recientes."""
        try:
            appid = saltos.id_de_ventana(int(f["hwnd"])) if f["hwnd"] else saltos.id_de_acceso(e["ruta"]) if e["ruta"] else ""
            grupos = saltos.tareas(appid)
            if saltos.mostrar_recientes():
                vistos = saltos.recientes(appid, 6)
                if vistos:
                    grupos.insert(0, ("Recientes", [{"reciente": r} for r in vistos]))
        except Exception:
            registrar("lista de saltos")
            return False
        for nombre, cosas in grupos:
            cabeza = QAction(nombre or "Tareas", m)
            cabeza.setEnabled(False)
            m.addAction(cabeza)
            for c in cosas[:10]:
                if "reciente" in c:
                    r = c["reciente"]
                    texto = os.path.basename(r.rstrip("\\")) or r
                    m.addAction(texto.replace("&", "&&"), lambda r=r: self._abrir_reciente(e, r))
                else:
                    m.addAction(c["titulo"].replace("&", "&&"), lambda c=c: self._lanzar_tarea(c))
        return bool(grupos)

    def _abrir_reciente(self, e, ruta):
        como = programas.abrir_con(e["exe"], e["ruta"], [ruta])
        try:
            if como and como[0] == "exe":
                subprocess.Popen(como[1], cwd=os.path.dirname(como[1][0]), close_fds=True)
            else:
                os.startfile(ruta)
        except OSError:
            registrar("abrir reciente " + ruta)

    def _lanzar_tarea(self, c):
        r = win.shell32.ShellExecuteW(None, "open", c["ruta"], c["args"] or None, c["carpeta"] or None, 1)
        if r <= 32:
            registrar(f"tarea {c['titulo']}: {r}")

    def _anclar(self, e, si):
        claves = [x["clave"] for x in self.de_windows]
        if si:
            cfg.fijar(self.ajustes, e, claves)
        else:
            cfg.soltar(self.ajustes, e["clave"], claves)
        self._guardar()
        self.fijos = cfg.lista_fijos(self.ajustes, self.de_windows)
        self.actualizar_ventanas()

    # ----- vista previa -----
    @Slot(str, float, float)
    def apuntar(self, clave, x, y):
        """El ratón entró en un botón; (x, y) es su borde de arriba, global."""
        if self._arrastre:
            return
        self._apuntado = (clave, x, y)
        self._t_previa.start(80 if self.previa and self.previa.isVisible() else 380)

    @Slot(str)
    def soltar(self, clave):
        if self._apuntado and self._apuntado[0] == clave:
            self._apuntado = None
            self._t_previa.stop()
            if self.previa:
                self.previa.pronto()

    def _mostrar_previa(self):
        if not self._apuntado:
            return
        clave, x, y = self._apuntado
        f = self._fila(clave)
        ventanas = [(h, t) for h, t in zip(f["ventanas"], f["titulos"]) if win.user32.IsWindow(h)] if f else []
        if not ventanas:
            if self.previa:
                self.previa.ocultar()
            return
        if not self.previa:
            self.previa = previa.Vista(win.activate, win.close, {"estado": audio.estado, "volumen": audio.poner_volumen,
                                                                 "encima": win.encima, "fijar": win.poner_encima,
                                                                 "musica": self._musica_de, "orden": self.accion})
        self._previa_desde = time.monotonic()
        pantalla = QGuiApplication.screenAt(QPoint(round(x), round(y))) or self.app.primaryScreen()
        ancho = pantalla.geometry().width() - 24 - (self.alto() if self._get_tema()["vertical"] else 0)
        partes = (f.get("icono") or "").split("/")           # image://iconos/<nombre>/<revisión>
        icono = self.almacen.get(partes[3]) if len(partes) >= 5 else None
        self.previa.mostrar(clave, ventanas, self.sitio(x, y), ancho, {**self._get_tema(), "animar": self._animar}, f.get("exe") or "",
                            icono, self.esquinas_menus())

    def _musica_de(self, exe):
        """Si `exe` pone la música de Windows ahora (Spotify, el navegador...): {titulo, sonando}; si no, None."""
        c = self._cancion or {}
        if c.get("titulo") and previa.es_su_musica(c.get("app"), exe):
            return {"titulo": c["titulo"] + (" · " + c["artista"] if c.get("artista") else ""), "sonando": bool(c.get("sonando"))}
        return None

    def _quitar_previa(self):
        self._apuntado = None
        self._t_previa.stop()
        if self.previa:
            self.previa.ocultar()

    # ----- atajos de teclado (barra/atajos.py) -----
    seleccion = Property(str, lambda self: self._seleccion, notify=seleccionCambio)

    def _seleccionar(self, que):
        if que != self._seleccion:
            self._seleccion = que
            self.seleccionCambio.emit()

    def _principal(self):
        return next((p for p in self.paneles if p.primaria), None)

    def _hacer_atajo(self, m):
        p = self._principal()
        if not p:
            return
        op = m.get("op")
        if op == "numero":
            self._seleccionar("")
            if m["i"] < len(p.tareas.filas):
                self._atajo_numero(p.tareas.filas[m["i"]], m)
        elif op == "mover":
            b = m["lista"] == "bandeja"
            if b:
                self.abrir_bandeja(True)
            pre, filas = ("b:", self.tray.filas) if b else ("t:", p.tareas.filas)
            claves = [pre + f["key"] for f in filas]
            if claves:
                i = claves.index(self._seleccion) + m["paso"] if self._seleccion in claves else (0 if m["paso"] > 0 else -1)
                self._seleccionar(claves[i % len(claves)])
        elif op == "inicio":                    # la tecla Windows sola (barra/atajos.py)
            self._seleccionar("")
            QTimer.singleShot(0, self._inicio_desde_tecla)
        elif op == "espacios":
            self._seleccionar("")
            x, y, an, al = p.zona_real()
            QTimer.singleShot(0, lambda: self._menu_espacios((x + an / 2, y + al / 2)))
        elif op in ("pulsar", "menu") and self._seleccion:
            clave, derecho = self._seleccion[2:], op == "menu"
            if self._seleccion.startswith("b:"):
                self.pulsar_bandeja(clave, derecho)
            elif derecho:
                self._menu_elegida(clave)
            else:
                f = self._fila(clave)
                if f:
                    self._atajo_numero(f, {})
            self._seleccionar("")
        else:
            self._seleccionar("")

    def _atajo_numero(self, f, m):
        """Como en Windows: abre, trae al frente, minimiza, o pasa por sus ventanas."""
        self._quitar_previa()
        if m.get("alt"):
            self._seleccionar("t:" + f["key"])        # así se sabe dónde está el botón
            QTimer.singleShot(60, lambda: (self._menu_elegida(f["key"]), self._seleccionar("")))
        elif m.get("mayus"):
            self._abrir(f, "runas" if m.get("ctrl") else "open")
        elif not f["hwnd"]:
            self._abrir(f)
        elif f["cuenta"] > 1 and not m.get("ctrl"):
            vs, activa = f["ventanas"], win.user32.GetForegroundWindow()
            win.activate(vs[(vs.index(activa) + 1) % len(vs)] if activa in vs else int(f["hwnd"]))
        elif f["activa"] and not m.get("ctrl"):
            win.minimize(int(f["hwnd"]))
        else:
            win.activate(int(f["hwnd"]))

    def _menu_elegida(self, clave):
        f, a = self._fila(clave), self._apuntado
        if f:
            self._quitar_previa()
            self._abrir_menu(self._crear_menu_tarea(f), a[1:] if a and a[0] == clave else None)

    # ----- widgets y tiempo -----
    widgets = Property(bool, lambda self: self.ajustes["widgets"], notify=temaCambio)
    medidores = Property("QVariantList", lambda self: self.ajustes["medidores"], notify=temaCambio)
    medidoresMini = Property(bool, lambda self: self.ajustes["medidores_mini"], notify=temaCambio)

    def _set_medidores_mini(self):
        self.ajustes["medidores_mini"] = not self.ajustes["medidores_mini"]
        self._guardar()
        self.temaCambio.emit()

    def _set_widget(self, cual, diseno):
        """Una fila de la pestaña Widgets: "no" lo apaga; si no, lo enciende con ese diseño."""
        si = diseno != "no"
        llave = {"clima": "widgets", "medidor": "sistema"}[cual]
        self.ajustes[llave] = si
        if si:
            self.ajustes["disenos"][cual] = diseno
        self._guardar()
        self.temaCambio.emit()
        self.musicaCambio.emit()
        if cual == "clima":
            self._pedir_tiempo()

    def _set_diseno(self, cual, k):
        self.ajustes["disenos"][cual] = k
        self._guardar()
        self.temaCambio.emit()

    def _set_con_oculto(self, cual, llave, k):
        self.ajustes[llave] = k != "no"
        if k != "no":
            self.ajustes["disenos"][cual] = k
        self._guardar()
        self.temaCambio.emit()

    def _set_medidor(self, m):
        a = self.ajustes["medidores"]
        quedan = [x for x in ("cpu", "ram", "gpu") if (x in a) != (x == m)]
        if quedan:                       # al menos uno; para ninguno, «Oculto»
            self.ajustes["medidores"] = quedan
            self._guardar()
            self.temaCambio.emit()

    tiempo = Property("QVariantMap", lambda self: {**self._clima, "ciudad": self.ajustes["ciudad"].get("nombre", "")},
                      notify=tiempoCambio)

    def _pedir_tiempo(self):
        c = self.ajustes["ciudad"]
        if self.vista or not c or not self.ajustes["widgets"] or not self._animar or (self._hilo_tiempo and self._hilo_tiempo.is_alive()):
            return

        def pedir():
            try:
                t = tiempo.ahora(c, DATOS)
            except (OSError, ValueError):
                return                  # se queda el último
            if t:
                self._tiempo.emit((c, t))
        self._hilo_tiempo = threading.Thread(target=pedir, daemon=True)
        self._hilo_tiempo.start()

    def _set_tiempo(self, par):
        if par[0] == self.ajustes["ciudad"]:          # no ha cambiado mientras tanto
            self._clima = par[1]
            self.tiempoCambio.emit()

    def _pedir_ciudad(self):
        d = QInputDialog()
        d.setWindowFlag(Qt.WindowType.WindowStaysOnTopHint)
        d.setWindowTitle("Ciudad del tiempo")
        d.setLabelText("Tu ciudad (vacío para no mostrar el tiempo).\nSe consulta en open-meteo.com.")
        d.setTextValue(self.ajustes["ciudad"].get("nombre", ""))
        QTimer.singleShot(0, lambda: win.user32.SetForegroundWindow(int(d.winId())))
        if not d.exec():
            return
        nombre = d.textValue().strip()[:80]
        if not nombre:
            self._set_ciudad({})
            return

        def buscar():
            try:
                self._ciudad.emit(tiempo.buscar_ciudad(nombre, DATOS) or nombre)
            except (OSError, ValueError):
                self._ciudad.emit(nombre)
        threading.Thread(target=buscar, daemon=True).start()

    def _set_ciudad(self, c):
        if isinstance(c, str):
            d = QMessageBox(QMessageBox.Icon.Information, "Ciudad del tiempo", f"No se encontró «{c}», o no hay conexión.")
            d.setWindowFlag(Qt.WindowType.WindowStaysOnTopHint)
            d.exec()
            return
        self.ajustes["ciudad"] = c
        self._guardar()
        self._clima = dict(tiempo.NADA)
        self.tiempoCambio.emit()
        self._hilo_tiempo = None
        self._pedir_tiempo()

    def _set_widgets(self, si):
        self.ajustes["widgets"] = si
        self._guardar()
        self.temaCambio.emit()
        self._pedir_tiempo()

    def _set_atajos(self, si):
        self.ajustes["atajos"] = si
        self._guardar()
        self.animarCambio.emit()

    # ----- bandeja -----
    def _set_bandeja(self, m):
        if m["op"] == "progreso":        # el de un botón (barra/bandeja.py)
            h = m["hwnd"]
            if m["estado"]:
                self._progreso[h] = {"estado": m["estado"], "valor": m["valor"]}
            else:
                antes = self._progreso.pop(h, None)
                # Llegó al final y lo quita: «Terminado» (si lo quita a medias, se canceló: nada).
                if antes and antes["estado"] == "normal" and antes["valor"] >= 95 and self.ajustes["reloj_vivo"]:
                    info = next((i for i in self._ventanas_info if i["hwnd"] == h), None)
                    if info:
                        self._avisar({"icono": "\ue73e", "tipo": "ok", "titulo": "Terminado", "detalle": info["nombre"],
                                      "imagen": self.almacen.get(info["icono"].split("/")[3]) if info["icono"].count("/") >= 4 else None,
                                      "hacer": lambda h=h: win.activate(h)})
            if self.ajustes["progreso"]:
                self.pronto()
            return
        if m["op"] == "marca":           # la que el programa pone sobre su icono (barra/bandeja.py)
            h, nombre = m["hwnd"], f"marca-{m['hwnd']}"
            if m["pixels"]:
                self.almacen.poner_pixeles(nombre, m["pixels"])
                self._marcas[h] = self.almacen.url(nombre)
            else:
                self._marcas.pop(h, None)
            if self.ajustes["marcas"]:
                self.pronto()
            return
        if m["op"] == "quitar":
            self._tray.pop(m["key"], None)
        else:
            nombre = "tray-" + m["key"]
            pix = m.pop("pixels")
            self.almacen.poner_pixeles(nombre, pix)
            claro = icono_aclarado(pix)
            if claro:
                self.almacen.poner_pixeles(nombre + "-claro", claro)
            self._tray[m["key"]] = {**m, "icono": self.almacen.url(nombre), "vacio": icono_vacio(pix),
                                    "iconoClaro": self.almacen.url(nombre + "-claro") if claro else ""}
        self._poner_bandeja()

    @staticmethod
    def _clave_bandeja(v):
        return programas.clave_bandeja(v["exe"], v["guid"], v["tip"])

    def _esta_oculto(self, clave):
        """Tras la flecha. Como Windows 11 (bandeja_windows): todos salvo los que fijaste a la vista;
        si no, solo los que escondiste."""
        if self.ajustes["bandeja_windows"]:
            return clave not in self.ajustes["visibles"]
        return clave in self.ajustes["ocultos"]

    def _en_bandeja(self):
        """[(clave del icono, sus datos, si está oculto)], los ocultos primero."""
        # Un icono que llega sin nada que ver (transparente del todo) dejaba un hueco en la barra: va tras
        # la flecha, donde se ve con el icono del programa.
        out = [(k, v, self._esta_oculto(self._clave_bandeja(v)) or bool(v.get("vacio")))
               for k, v in self._tray.items() if not v["hidden"] and v["icono"]]
        return sorted(out, key=lambda x: not x[2])

    def _poner_bandeja(self):
        todos = self._en_bandeja()
        n = sum(o for _, _, o in todos)
        abierta = self._abierta and n > 0
        oscura = not self._get_tema()["clara"]
        self.tray.poner([{"key": k, "icono": v.get("iconoClaro") if oscura and v.get("iconoClaro") else v["icono"],
                          "tip": v["tip"] or programas.nombre(v["exe"]), "oculto": o}
                         for k, v, o in todos if abierta or not o])
        if (n, abierta) != (self._ocultos, self._abierta):
            self._ocultos, self._abierta = n, abierta
        self.bandejaCambio.emit()

    ocultos = Property(int, lambda self: self._ocultos, notify=bandejaCambio)
    def _icono_programa(self, v, cuantos):
        """El icono del programa (el que le da Windows, grande y nítido, como en el dock) para la ventanita de
        iconos ocultos, o "" si ahí debe ir el que manda la app: si corre dentro de otro (Python, Java...),
        si es de Windows (sus iconos cuentan algo: red, expulsar...) o si el programa pone más de uno."""
        exe = v.get("exe") or ""
        if not exe or cuantos.get(exe.lower(), 0) > 1 or os.path.basename(exe).lower() in ANFITRIONES \
                or exe.lower().startswith(os.environ.get("WINDIR", "C:\\Windows").lower() + "\\"):
            return ""
        nombre = self.almacen.de_archivo(exe)
        return self.almacen.url(nombre) if nombre else ""

    def _bandeja_oculta(self):
        todos = self._en_bandeja()
        cuantos = {}
        for _, v, _ in todos:
            e = (v.get("exe") or "").lower()
            cuantos[e] = cuantos.get(e, 0) + 1
        oscura = not self._get_tema()["clara"]
        return [{"key": k, "icono": v.get("iconoClaro") if oscura and v.get("iconoClaro") else v["icono"],
                 "programa": self._icono_programa(v, cuantos),
                 "tip": v["tip"] or programas.nombre(v["exe"])} for k, v, o in todos if o]

    # Los iconos tras la flecha, para la ventanita que sale hacia arriba (qml/Bandeja.qml).
    bandejaOculta = Property("QVariantList", _bandeja_oculta, notify=bandejaCambio)

    @Slot(float, float)
    def abrir_bandeja_arriba(self, x, y):
        """La flecha «˄»: los iconos ocultos en una ventanita hacia arriba, como Windows 11."""
        self._quitar_previa()
        try:
            self._emergente("_bandeja_arriba", "Bandeja.qml", "Iconos ocultos").alternar(self.sitio(x, y))
        except Exception:
            registrar("bandeja: iconos ocultos")
            self.abrir_bandeja(not self._abierta)          # si falla, como antes: dentro de la barra

    @Slot(str, str)
    def pulsar_bandeja_arriba(self, clave, boton):
        """Un icono de la ventanita: se cierra y el clic llega al programa (como en Windows); el central lo
        deja a la vista en la barra."""
        if self._bandeja_arriba is not None and boton != "central":
            self._bandeja_arriba.ocultar()
        if boton == "central":
            self.ocultar_icono(clave)
        else:
            QTimer.singleShot(30, lambda: self.pulsar_bandeja(clave, boton == "derecho"))
    bandejaAbierta = Property(bool, lambda self: self._abierta, notify=bandejaCambio)

    @Slot(bool)
    def abrir_bandeja(self, si):
        self._abierta = si
        self._poner_bandeja()

    @Slot(str)
    def ocultar_icono(self, clave):
        """Clic central en un icono de la bandeja: lo guarda tras la flecha o lo saca."""
        if clave in self._tray:
            c = self._clave_bandeja(self._tray[clave])
            # Después del clic: el botón pulsado puede desaparecer de la lista.
            QTimer.singleShot(0, lambda: self._ocultar([c], not self._esta_oculto(c)))

    def _ocultar(self, claves, si):
        """`si`: tras la flecha; si no, a la vista. Como Windows se anota lo que está a la vista."""
        lista, poner = ("visibles", not si) if self.ajustes["bandeja_windows"] else ("ocultos", si)
        resto = [c for c in self.ajustes[lista] if c not in claves]
        self.ajustes[lista] = resto + list(dict.fromkeys(claves)) if poner else resto
        self._guardar()
        self._poner_bandeja()

    def _fila_bandeja(self):
        """Los iconos de la bandeja para el menú: los marcados se ven."""
        vistos, out = [], []
        for _, v, oculto in self._en_bandeja():
            c = self._clave_bandeja(v)
            if c in vistos:
                continue
            vistos.append(c)
            n = v["tip"].split("\n")[0] if c.split(":")[0] in programas.GENERICOS and v["tip"] else programas.nombre(v["exe"])
            out.append({"texto": n if len(n) <= 24 else n[:23] + "…", "elegido": not oculto,
                        "hacer": lambda c=c, o=oculto: self._ocultar([c], not o)})
        out.sort(key=lambda x: x["texto"].lower())          # que no salten al pulsarlos
        if out:
            todos = all(not x["elegido"] for x in out)
            out.append({"texto": "Mostrar todos" if todos else "Ocultar todos",
                        "hacer": lambda: self._ocultar(vistos, not todos)})
        return out

    @Slot(str, bool)
    def pulsar_bandeja(self, clave, derecho):
        if clave in self._tray:
            win.tray_click(self._tray[clave], derecho)

    # ----- botones -----
    @Slot(str)
    def accion(self, que):
        if que == "buscador":
            self.abrir_buscador()
            return
        if que == "microfono":
            os.startfile("ms-settings:privacy-microphone")
            return
        if que == "menu_inicio" and self.ajustes["espacios"]:      # con espacios, primero ellos (y Win+X al final)
            QTimer.singleShot(0, self._menu_espacios)
            return
        teclas = {"inicio": (0x5B,), "configuracion": (0x5B, 0x49), "buscar": (0x5B, 0x53), "rapidos": (0x5B, 0x41), "avisos": (0x5B, 0x4E), "widgets": (0x5B, 0x57),
                  "menu_inicio": (0x5B, 0x58), "vista": (0x5B, 0x09),
                  "escritorio_nuevo": (0x5B, 0x11, 0x44), "escritorio_sig": (0x5B, 0x11, 0x27), "escritorio_ant": (0x5B, 0x11, 0x25), "silencio": (0xAD,), "menos": (0xAE,), "mas": (0xAF,)}
        if que in teclas:
            win.press(*teclas[que])
            if que in ("silencio", "menos", "mas"):
                QTimer.singleShot(120, self._sistema)
        elif self.musica:
            self.musica.orden(que)

    # ----- calendario y avisos (qml/Calendario.qml, qml/Avisos.qml) -----
    estiloCalendario = Property(str, lambda self: self.ajustes["calendario"], notify=temaCambio)
    minutosPomodoro = Property(int, lambda self: int(self.ajustes["pomodoro"][0]), notify=temaCambio)

    def _emergente(self, atributo, archivo, titulo):
        e = getattr(self, atributo)
        if e is None:
            e = emergente.Emergente(self.motor, os.path.join(AQUI, "qml", archivo), {"barra": self}, titulo)
            e.abiertaCambio.connect(lambda si, cual=atributo.strip("_"): self._menu_abierto(cual, si))
            setattr(self, atributo, e)
        return e

    @Slot(float, float)
    def calendario(self, x, y):
        self._quitar_previa()
        self._donde_hora = (x, y)
        try:
            self._emergente("_calendario", "Calendario.qml", "Calendario").alternar(self.sitio(x, y))
        except Exception:
            registrar("calendario")

    @Slot()
    def abrir_avisos(self):
        """La lista de avisos que ya pasaron, junto a la hora; al abrirla, todos cuentan como vistos."""
        self._quitar_previa()
        x, y = self._donde_hora or (QCursor.pos().x(), QCursor.pos().y())
        try:
            if self._calendario is not None:
                self._calendario.ocultar()
            if self._emergente("_lista_avisos", "Avisos.qml", "Avisos").alternar(self.sitio(x, y)):
                self.avisos.ver_todos()
        except Exception:
            registrar("avisos")

    @Slot(float, float)
    def avisos_en(self, x, y):
        """Clic en el número de avisos sin ver, junto a la hora."""
        self._donde_hora = (x, y)
        self.abrir_avisos()

    @Slot(int, bool)
    def temporizador(self, minutos, pomodoro):
        """Desde el calendario: 5 o 15 minutos, o un pomodoro con tus minutos (Funciones → Pomodoro)."""
        if pomodoro:
            self._otro_pomodoro()
        else:
            self._empezar_cuenta(int(minutos) * 60)

    # ----- el menú Inicio de la barra (barra/inicio.py, qml/Inicio.qml) -----
    def _inicio_abierto(self, si):
        if si != self._con_inicio:
            self._con_inicio = si
            self.inicioCambio.emit()

    _con_inicio = False
    # Inicio abierto: el logo de la barra se queda algo encogido (2.2, como un botón pulsado de Material).
    inicioAbierto = Property(bool, lambda self: self._con_inicio, notify=inicioCambio)

    # 2.2: qué menú está abierto («control», «calendario»...), para que su chip de la barra se rellene.
    _abiertos = frozenset()

    def _menu_abierto(self, cual, si):
        nuevo = self._abiertos | {cual} if si else self._abiertos - {cual}
        if nuevo != self._abiertos:
            self._abiertos = nuevo
            self.abiertosCambio.emit()

    abiertos = Property("QVariantList", lambda self: sorted(self._abiertos), notify=abiertosCambio)

    @Slot(float, float)
    def abrir_inicio(self, x, y):
        """Clic en Inicio: el menú de la barra (Funciones → Botón Inicio) o el de Windows."""
        self._donde_inicio = (x, y)
        if self.ajustes["inicio"] != "barra" or self.vista:
            self.accion("inicio")
            return
        self._quitar_previa()
        try:
            if self._inicio is None:
                self._inicio_datos = menu_inicio.Inicio(self)
                self._inicio = emergente.Emergente(self.motor, os.path.join(AQUI, "qml", "Inicio.qml"),
                                                   {"barra": self, "inicio": self._inicio_datos}, "Inicio")
                self._inicio.abiertaCambio.connect(self._inicio_abierto)
            if self._inicio.visible() or time.monotonic() - self._inicio.cerrado < 0.3:
                self._inicio.ocultar()
                return
            if not self._apps_lista or time.monotonic() - self._apps_hora > 30:
                self._leer_apps()
            self._inicio_datos.leer()
            self._inicio.mostrar(self.sitio(x, y))
        except Exception:
            registrar("menú Inicio")
            self.accion("inicio")

    def _inicio_desde_tecla(self):
        """El Inicio de la barra junto a su botón (o, si no se ve, en el centro de la barra)."""
        p = self._principal()
        if not p:
            return
        m = menu_ajustes.buscar_modulo(p.view.rootObject(), "inicio") if p.view.rootObject() is not None else None
        if m is not None:
            g = m.mapToGlobal(m.width() / 2, m.height() / 2)
            x, y = g.x(), g.y()
        else:
            x, y, an, al = p.zona_real()
            x, y = x + an / 2, y + al / 2
        if self._inicio is not None and self._inicio.visible():
            self._inicio.ocultar()                 # la tecla otra vez: se cierra, como el de Windows
            return
        self.abrir_inicio(x, y)

    def cerrar_inicio(self):
        if self._inicio is not None:
            self._inicio.ocultar()

    @Slot(str)
    def control_desde_inicio(self, pagina):
        """Los controles de abajo del Inicio: el panel de control, en su página, junto al botón Inicio."""
        self.cerrar_inicio()
        x, y = self._donde_inicio or (QCursor.pos().x(), QCursor.pos().y())
        if self.ajustes["panel"] == "windows":
            self.accion("rapidos")
            return
        if pagina in ("sonido", "rapido", "modos", "foco"):        # una pestaña del panel
            self._pestana_pedida, pagina = pagina, ""
        self.abrir_control(x, y)
        if self._controles is not None and pagina:
            self._controles.pagina(pagina)

    def _set_inicio(self, k):
        self.ajustes["inicio"] = k
        self._guardar()
        self.animarCambio.emit()          # el proceso de los atajos se entera (Reemplazo._atajos)

    def _set_calendario(self, k):
        self.ajustes["calendario"] = k
        self._guardar()
        self.temaCambio.emit()

    @Slot()
    def menu(self):
        self._quitar_previa()
        if time.monotonic() - self._menu_cerrado < 0.3:
            return                  # el mismo clic que lo cerró
        QTimer.singleShot(0, self._abrir_selector)

    def _abrir_selector(self):
        """El menú de ajustes (qml/Ajustes.qml, barra/menu.py)."""
        try:
            self._abrir_ajustes()
        except Exception:
            registrar("menú de ajustes")
            self._ajustes_vista = None

    def _abrir_ajustes(self):
        if self._ajustes_vista is None:
            self._crear_menu()
        if self._ajustes_vista.isVisible():
            self._ajustes_vista.hide()
            return
        self._menu.refrescar(self._contexto_menu())
        self._poner_fondo_menu()
        self._colocar_menu()
        v = self._ajustes_vista
        v.show()
        v.requestActivate()
        win.user32.SetForegroundWindow(int(v.winId()))
        try:
            win.esquinas(int(v.winId()), self.esquinas_menus())
        except Exception:
            registro.fallo("menú: esquinas")
        self._menu.dejar()                    # la vista previa con lo de ahora

    def _crear_menu(self):
        def estudio():
            """La barra de prueba en su propio proceso: dibujar no congela el menú."""
            return subprocess.Popen([sys.executable.replace("pythonw.exe", "python.exe"), os.path.join(AQUI, "barra.pyw"), "--estudio"],
                                    cwd=AQUI, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                                    text=True, encoding="utf-8", creationflags=SIN_CONSOLA)

        def base():
            extra = {"_momento": self._momento, "_contraste": self._contraste, "_escala": 1.0, "_concentrado": False}
            return {**self.ajustes, "tema": self._elegido}, extra, self._reales_para_estudio()
        carpeta = os.path.join(DATOS, "miniaturas")
        self._estudio_menu = menu_ajustes.Estudio(estudio, base, carpeta)       # la vista previa
        self._fabrica_menu = menu_ajustes.Estudio(estudio, base, carpeta)       # las miniaturas (solo si faltan)
        self._menu = menu_ajustes.Menu(self._datos_menu, self._estudio_menu, carpeta, self.almacen, self._fabrica_menu,
                                        estado=(self._estado_ajustes, self._poner_ajustes))
        self._menu.cerrarPedido.connect(lambda: self._ajustes_vista is not None and self._ajustes_vista.hide())
        self._menu.pulsado.connect(self._menu_pulsado)
        v = QQuickView(self.motor, None)
        v.setFlags(Qt.WindowType.FramelessWindowHint | Qt.WindowType.Tool | Qt.WindowType.WindowStaysOnTopHint
                   | Qt.WindowType.NoDropShadowWindowHint)
        v.setColor(QColor(0, 0, 0, 0))
        v.setTitle("Ajustes de la barra")
        ctx = self._ajustes_ctx = QQmlContext(self.motor.rootContext())
        ctx.setContextProperty("menu", self._menu)
        comp = self._ajustes_comp = QQmlComponent(self.motor, QUrl.fromLocalFile(os.path.join(AQUI, "qml", "Ajustes.qml")))
        obj = comp.create(ctx)
        if obj is None:
            registrar("menú de ajustes: " + "; ".join(e.toString() for e in comp.errors()))
            raise RuntimeError("Ajustes.qml")
        v.setContent(QUrl(), comp, obj)
        v.setResizeMode(QQuickView.ResizeMode.SizeViewToRootObject)
        v.activeChanged.connect(self._menu_activo)
        self._ajustes_vista = v
        self._menu.datosCambio.connect(self._colocar_menu)

    def _reales_para_estudio(self):
        """Tus programas y tu bandeja para la vista previa del menú, con los iconos que ya
        tiene la barra guardados en archivos (el estudio es otro proceso)."""
        carpeta = os.path.join(DATOS, "miniaturas", "_iconos")
        os.makedirs(carpeta, exist_ok=True)

        def icono(url):
            partes = (url or "").split("/")                 # image://iconos/<nombre>/<revisión>
            if len(partes) < 5:
                return ""
            nombre, rev = partes[3], partes[4]
            ruta = os.path.join(carpeta, "%08x_%s.png" % (zlib.crc32(nombre.encode()), rev))
            if not os.path.exists(ruta):
                img = self.almacen.get(nombre)
                if img is None or img.isNull() or not img.save(ruta):
                    return ""
            return ruta
        p = self._principal()
        tareas = [{**f, "icono": icono(f.get("icono")), "hwnd": "", "ventanas": []} for f in (p.tareas.filas if p else [])][:14]
        bandeja = [{**f, "icono": icono(f.get("icono"))} for f in self.tray.filas][:10]
        return {"tareas": tareas, "bandeja": bandeja}

    def _menu_pulsado(self, o):
        """Tras pulsar una opción: cerrar (botones que llevan a otro sitio) o poner el menú al día."""
        if o.get("cierra"):
            if self._ajustes_vista is not None:
                self._ajustes_vista.hide()
            return
        QTimer.singleShot(0, lambda: self._menu.refrescar(self._contexto_menu())
                          if self._ajustes_vista is not None and self._ajustes_vista.isVisible() else None)
        QTimer.singleShot(0, lambda: self._menu.dejar() if self._menu is not None else None)

    def _menu_activo(self):
        v = self._ajustes_vista
        if v is None:
            return
        if not v.isActive() and v.isVisible():
            v.hide()
        if not v.isVisible():
            self._menu_cerrado = time.monotonic()
            for e in (self._estudio_menu, self._fabrica_menu):
                e.vaciar()
                e.soltar_luego()
            self._menu._pendientes.clear()
            self._menu.limpiar()
            QTimer.singleShot(SUELTA_MENU_MS, self._soltar_menu)

    def _soltar_menu(self):
        """Lleva un rato cerrado: fuera su ventana, su QML y sus imágenes (unos 15 MB). Volver
        a abrirlo lo crea otra vez en un momento; mientras, la barra no carga con él."""
        v = self._ajustes_vista
        if v is None or v.isVisible() or time.monotonic() - self._menu_cerrado < SUELTA_MENU_MS / 1000 - 1:
            return
        self._ajustes_vista = None
        try:
            for e in (self._estudio_menu, self._fabrica_menu):
                e.vaciar()
                e.cerrar()
            v.setContent(QUrl(), None, None)
            v.deleteLater()
            for o in (self._menu, self._estudio_menu, self._fabrica_menu, self._ajustes_comp, self._ajustes_ctx):
                o.deleteLater()
        except Exception:
            registro.fallo("menú: soltarlo")
        self._menu = self._estudio_menu = self._fabrica_menu = self._ajustes_comp = self._ajustes_ctx = None
        for n in ("menu_fondo", "menu_previa"):
            self.almacen.imagenes.pop(n, None)
        self.motor.trimComponentCache()
        import gc
        gc.collect()

    def _colocar_menu(self):
        v = self._ajustes_vista
        if v is None or v.rootObject() is None:
            return
        o = v.rootObject()
        an, al = round(o.width()), round(o.height())
        if v.isVisible():
            # Abierto: solo si cambia de tamaño, y quieto en su sitio (recolocarlo desde su
            # centro lo movía un píxel con cada clic, por el redondeo).
            g = v.geometry()
            if (g.width(), g.height()) != (an, al):
                v.setGeometry(g.x(), g.y(), an, al)
            return
        pos = QCursor.pos()
        x, y = self.sitio(pos.x(), pos.y())(an, al)
        v.setGeometry(x, y, an, al)

    def _contexto_menu(self):
        """Lo que hace distintas las miniaturas: si cambia, se hacen otra vez."""
        a = self.ajustes
        return [self._elegido, a["variantes"].get(self._elegido, "tema"),
                self._momento, a["integrado"], bool(self._contraste), a["iconos"], a["alineacion"], a["disenos"],
                [a[k] for k in ("widgets", "sistema", "barra_busqueda", "vista_tareas")], a["medidores"], 1]

    # ----- los ajustes enteros: deshacer, importar, exportar, restablecer -----
    def _estado_ajustes(self):
        """Una copia de los ajustes, para deshacer (barra/menu.py)."""
        return copy.deepcopy(self.ajustes)

    def _poner_ajustes(self, nuevos):
        """Pone unos ajustes enteros (deshacer, importar, restablecer) y hace lo que
        haría cada opción al cambiar: esconderse, atajos, posición, arranque..."""
        antes, self.ajustes = self.ajustes, copy.deepcopy(nuevos)
        self._guardar()

        def cambio(k):
            return antes.get(k) != self.ajustes.get(k)
        if cambio("esconder"):
            self._set_esconder(self.ajustes["esconder"])
        if cambio("modo_juego"):
            self._set_juego(self.ajustes["modo_juego"])
        if cambio("buscador"):
            self._poner_atajo_buscar()
        if cambio("isla") and not self.ajustes["isla"] and self._isla:
            self._isla.hide()
        if cambio("agrupar") or cambio("pantallas"):
            self._quitar_previa()
            self.actualizar_ventanas()
        if cambio("arranque") and self.ajustes["arranque"] in ("si", "no") and not self.vista:
            arranque.poner(self.ajustes["arranque"] == "si")
        if cambio("posicion"):
            self._set_posicion(self.ajustes["posicion"])
        if cambio("widgets") or cambio("ciudad"):
            self._pedir_tiempo()
        self._zonas_vidrio()
        self._aplicar_tema(self._tema_que_toca())
        for s in (self.musicaCambio, self.ritmoCambio, self.animarCambio):
            s.emit()

    # Lo que es de este equipo: al importar se queda el de aquí; al restablecer, también.
    DEL_EQUIPO = ("fijados", "quitados", "orden", "ocultos", "visibles", "lanzados", "intentos", "arranque", "espacios")
    CONSERVAR = DEL_EQUIPO + ("ciudad", "actualizar")

    def _restablecer_ajustes(self):
        nuevos = cfg.normalizar({}, self.temas, temas.FORMATOS)
        for k in self.CONSERVAR:
            nuevos[k] = copy.deepcopy(self.ajustes[k])
        self._poner_ajustes(nuevos)

    def _contar(self, titulo, detalle, error=False):
        """Cómo fue algo que se hizo fuera del menú: en la isla o, sin ella, en una ventanita."""
        if self.ajustes["isla"] and not self._concentrado and self._animar:
            self._avisar({"icono": "" if error else "", "tipo": "error" if error else "ok",
                          "importante": error, "titulo": titulo, "detalle": detalle})
            return
        d = QMessageBox(QMessageBox.Icon.Warning if error else QMessageBox.Icon.Information, titulo, detalle)
        d.setWindowFlag(Qt.WindowType.WindowStaysOnTopHint)
        d.exec()

    def _carpeta_documentos(self):
        return QStandardPaths.writableLocation(QStandardPaths.StandardLocation.DocumentsLocation) or os.path.expanduser("~")

    def _exportar_ajustes(self):
        ruta, _ = QFileDialog.getSaveFileName(None, "Exportar los ajustes de la barra",
                                              os.path.join(self._carpeta_documentos(), "windows-bar-ajustes.json"),
                                              "Ajustes de Windows Bar (*.json)")
        if not ruta:
            return
        datos = {k: v for k, v in self.ajustes.items() if k not in ("intentos", "lanzados")}
        try:
            cfg.guardar(ruta, datos)
        except OSError as e:
            self._contar("No se pudieron exportar", str(e), error=True)
            return
        self._contar("Ajustes exportados", os.path.basename(ruta))

    def _importar_ajustes(self):
        ruta, _ = QFileDialog.getOpenFileName(None, "Importar ajustes de la barra", self._carpeta_documentos(),
                                              "Ajustes de Windows Bar (*.json)")
        if not ruta:
            return
        d = cfg.leer(ruta)
        if not isinstance(d, dict) or not any(k in cfg.DEFECTO for k in d):
            self._contar("No se pudieron importar", "Ese archivo no tiene ajustes de la barra.", error=True)
            return
        try:
            cfg.guardar(os.path.join(DATOS, "ajustes.antes-importar.json"), self.ajustes)
        except OSError:
            pass
        nuevos = cfg.normalizar({**self.ajustes, **d}, self.temas, temas.FORMATOS)
        for k in self.DEL_EQUIPO:
            nuevos[k] = copy.deepcopy(self.ajustes[k])
        self._poner_ajustes(nuevos)
        self._contar("Ajustes importados", "Los de antes están en ajustes.antes-importar.json")

    # ----- versión y actualizaciones, para la pestaña General -----
    def _version_y_estado(self):
        if self.novedades:
            return self.novedades.version, self.novedades.estado()
        try:
            with open(os.path.join(AQUI, "installer", "version.txt"), encoding="ascii") as f:
                v = f.read().strip()
        except OSError:
            v = ""
        return v, "Copia del código: se actualiza con git, no sola."

    def _buscar_novedades(self):
        if not self.novedades:
            return
        self.novedades.buscar(forzar=True)
        vueltas = [0]

        def mirar():
            vueltas[0] += 1
            v = self._ajustes_vista
            if v is not None and v.isVisible():
                self._menu.refrescar(self._contexto_menu())
            if self.novedades.buscando() and vueltas[0] < 40:
                QTimer.singleShot(1000, mirar)
        QTimer.singleShot(300, mirar)

    def _poner_fondo_menu(self):
        """Tu fondo de escritorio tras la vista previa del menú: la franja de abajo de la pantalla."""
        s = QGuiApplication.screenAt(QCursor.pos()) or self.app.primaryScreen()
        g, f = s.geometry(), s.devicePixelRatio()
        an = round(g.width() * f)
        al = max(1, an // 6)
        x, y = round(g.x() * f), round((g.y() + g.height()) * f) - al
        try:
            img = vidrio.foto_escritorio(x, y, an, al)
        except Exception:
            registro.fallo("menú: foto del escritorio")
            img = QImage()
        if not img.isNull() and img.width() > 1400:
            img = img.scaledToWidth(1400, Qt.TransformationMode.SmoothTransformation)
        self._menu.poner_fondo(img)

    def _colores_menu(self, t):
        """Los del menú, opacos, con contraste WCAG: texto 4,5:1 y lo que marca (acento, foco) 3:1."""
        c = t["colores"]
        oscuro = temas.luz(temas.rgb(c["texto"])) > 0.4
        f = temas.rgb(c["fondo"])
        fondo = tuple(x * f[3] + (0.0 if oscuro else 1.0) * (1 - f[3]) for x in f[:3])
        tarjeta = tuple(x + ((1 - x) * 0.07 if oscuro else -x * 0.05) for x in fondo)
        encima = tuple(x + ((1 - x) * 0.13 if oscuro else -x * 0.10) for x in fondo)
        hueco = tuple(x * (0.75 if oscuro else 0.94) for x in fondo)
        bases = [fondo, tarjeta, encima, hueco]
        acento = temas.ajustar(c["acento"], bases, temas.TEXTO)
        ac = temas.rgb(acento)
        sobre = "#000000" if temas.contraste(ac[:3], (0, 0, 0)) >= temas.contraste(ac[:3], (1, 1, 1)) else "#FFFFFF"
        suave = tuple(x * 0.82 + y * 0.18 for x, y in zip(tarjeta, ac[:3]))
        borde = c["borde"] if temas.rgb(c["borde"])[3] > 0 else c["tenue"]
        # La barra sobre el hueco de las baldosas: el fondo de las miniaturas de un módulo.
        barra_ = tuple(x * f[3] + y * (1 - f[3]) for x, y in zip(f[:3], hueco))
        return {"fondo": temas._hex(*fondo), "barra": temas._hex(*barra_), "tarjeta": temas._hex(*tarjeta), "tarjetaEncima": temas._hex(*encima),
                "hueco": temas._hex(*hueco), "acentoSuave": temas._hex(*suave),
                "texto": temas.ajustar(c["texto"], bases + [suave], temas.TEXTO),
                "tenue": temas.ajustar(c["tenue"], bases, temas.TEXTO),
                "acento": acento, "sobreAcento": sobre,
                # Lo que borra (Restablecer): el rojo de Windows, que se lea en claro y en oscuro.
                "alerta": temas.ajustar("#FF99A4" if oscuro else "#C42B1C", bases, temas.GRAFICO),
                "foco": temas.ajustar(c["texto"], bases, temas.GRAFICO),
                "linea": temas.ajustar(temas._hex(*temas.rgb(borde)[:3]), [fondo], 1.6),
                "fuente": t["fuente"]}

    def _datos_menu(self):
        a, t = self.ajustes, self._get_tema()
        el = self._elegido
        OCULTO = ""

        def op(texto, elegido, hacer, cambios=None, recorte="", **extra):
            o = {"texto": texto, "elegido": bool(elegido), "hacer": hacer, **extra}
            if cambios is not None:
                o["cambios"], o["recorte"] = cambios, recorte
            return o

        def marca(texto, valor, poner):
            return {"texto": texto, "marcado": bool(valor), "hacer": lambda: poner(not valor)}

        def chips(opciones, actual, poner, ruta=None):
            return [op(n, k == actual, lambda k=k: poner(k), [[ruta, k]] if ruta else None) for k, n in opciones.items()]

        def disenos(cual, llave, recorte, extra=(), por_defecto="tema", con_oculto=True, poner=None):
            """Los diseños de un widget como baldosas; `llave` (widgets, sistema...) lo enciende o apaga."""
            actual = a["disenos"].get(cual, por_defecto) if (not llave or a[llave]) else "no"
            if poner is None:
                poner = (lambda k: self._set_con_oculto(cual, llave, k)) if llave else (lambda k: self._set_diseno(cual, k))
            out = []
            if con_oculto and llave:
                out.append(op("Oculto", actual == "no", lambda: poner("no"), [[llave, False]], "", glifo=OCULTO, sin_miniatura=True))
            for k, n in temas.DISENOS[cual].items():
                cambios = ([[llave, True]] if llave else []) + [["disenos." + cual, k], *[list(x) for x in extra]]
                out.append(op(n, k == actual, lambda k=k: poner(k), cambios, recorte))
            return out

        con_windows = arranque.activo()
        # 2.2: con la maqueta (barra abajo o arriba) no se ven las opciones que ella pisa: la lupa, las cápsulas,
        # la compacta, las islas, la raya, el tiempo, los medidores, la vista de tareas y el anillo de la hora.
        maqueta = bool(t.get("maqueta"))
        # Un solo diseño, el de Windows 11 (su modo claro u oscuro y su acento): aquí solo la forma y la transparencia.
        barra_ = [{"titulo": "Posición", "tipo": "posicion",
                   "opciones": [op(n, k == a["posicion"], lambda k=k: self._set_posicion(k), muestra=k) for k, n in sitio.LADOS.items()]},
                  {"titulo": "Opacidad", "tipo": "opciones",
                   "ayuda": "Cuanto más transparente, más se difumina lo que hay detrás (acrílico).",
                   "opciones": chips(temas.OPACIDADES, a["opacidad"], self._set_opacidad, "opacidad")},
                  {"titulo": "Transparencia", "tipo": "interruptores",
                   "opciones": [marca("Automática: opaca con una ventana maximizada delante", a["transparencia_auto"],
                                      lambda v: self._set_retoque("transparencia_auto", v)),
                                marca("Vidrio de Windows: lo de detrás, difuminado", a["acrilico"], lambda v: self._set_retoque("acrilico", v))]},
                  *([] if maqueta else
                    [{"titulo": "Lupa", "tipo": "opciones",
                      "ayuda": "Cuánto crecen los iconos del dock al pasar el ratón.",
                      "opciones": chips(temas.LUPAS, a["lupa"], lambda k: self._set_retoque("lupa", k))}]),
                  {"titulo": "Animaciones", "tipo": "opciones",
                   "ayuda": "" if self._anima_windows else "Windows tiene apagados los efectos de animación: la barra no anima nada.",
                   "opciones": chips(temas.ANIMACIONES, a["animaciones"], self._set_animaciones)},
                  {"titulo": "Menús", "tipo": "opciones", "opciones": chips(temas.MENUS, a["menus"], self._set_menus)},
                  {"titulo": "Esconderse", "tipo": "opciones",
                   "opciones": [op("Siempre a la vista", not a["esconder"], lambda: self._set_esconder(False)),
                                op("Se esconde sola", a["esconder"], lambda: self._set_esconder(True))]},
                  {"titulo": "Más", "tipo": "interruptores",
                   "opciones": [*([] if maqueta else
                                  [marca("Cápsulas: tiempo, bandeja y hora en píldoras", a["capsulas"],
                                         lambda v: self._set_retoque("capsulas", v)),
                                   marca("Compacta: el dock de 52 px, ocupa menos pantalla", a["compacta"],
                                         lambda v: self._set_retoque("compacta", v))]),
                                marca("Logo de Windows de siempre en Inicio", a["logo_windows"],
                                      lambda v: self._set_retoque("logo_windows", v)),
                                marca("Islas: el tiempo, tus programas y el estado en tres piezas", a["dock_islas"],
                                      lambda v: self._set_retoque("dock_islas", v)),
                                *([] if maqueta else
                                  [marca("Separar zonas con una raya (sin islas)", a["separar"],
                                         lambda v: self._set_retoque("separar", v))])]}]
        widgets = [*([] if maqueta else
                     [{"titulo": "En la barra", "tipo": "interruptores",
                       "opciones": [marca("Tiempo (clic: los widgets de Windows)", a["widgets"],
                                          lambda v: self._set_widget("clima", "tema" if v else "no")),
                                    marca("CPU, RAM y GPU", a["sistema"], lambda v: self._set_widget("medidor", "tema" if v else "no")),
                                    marca("Vista de tareas", a["vista_tareas"],
                                          lambda v: self._set_con_oculto("vista", "vista_tareas", "insignia" if v else "no"))]}]),
                   {"titulo": "Ciudad del tiempo", "tipo": "botones",
                    "opciones": [{"texto": a["ciudad"].get("nombre") or "Elegir…", "cierra": True,
                                  "hacer": lambda: QTimer.singleShot(0, self._pedir_ciudad)}]}]
        if a["sistema"] and not maqueta:
            widgets.append({"titulo": "Qué medir", "tipo": "interruptores",
                            "opciones": [marca(n, m in a["medidores"], lambda v, m=m: self._set_medidor(m))
                                         for m, n in (("cpu", "CPU"), ("ram", "RAM"), ("gpu", "GPU"))]
                            + [marca("Pequeños hasta que pasan del 75 %", a["medidores_mini"], lambda v: self._set_medidores_mini())]})
        iconos_ = [*([{"titulo": "Con varias pantallas", "tipo": "opciones", "opciones": chips(temas.PANTALLAS, a["pantallas"], self._set_pantallas)}]
                     if len(self.paneles) > 1 else []),
                   {"titulo": "Color del botón Inicio", "tipo": "opciones", "opciones": chips(temas.ICONO, a["icono"], self._set_icono, "icono")},
                   *([{"titulo": "Bandeja: iconos a la vista", "tipo": "opciones", "opciones": self._fila_bandeja()}] if self._tray else []),
                   {"titulo": "Bandeja", "tipo": "interruptores",
                    "ayuda": "Clic central en un icono de la bandeja: lo pasa a la vista o tras la flecha.",
                    "opciones": [marca("Como Windows: los iconos nuevos, escondidos tras la flecha", a["bandeja_windows"],
                                       self._set_bandeja_windows)]},
                   {"titulo": "Ventanas", "tipo": "interruptores",
                    "opciones": [marca("Agrupar ventanas del mismo programa", a["agrupar"], self._set_agrupar)]},
                   *([{"titulo": "Orden", "tipo": "botones",
                       "opciones": [{"texto": "Restablecer el orden de los botones", "hacer": self._olvidar_orden}]}] if a["orden"] else [])]
        # Lo de la columna «Rápido» (Concentración, Modo juego, Isla dinámica, Atajos) no se repite aquí.
        def visible(texto, k, poner=None):
            """Un interruptor de algo que se ve en la barra: al pasar el ratón, la vista previa lo
            prueba con un ejemplo (un pomodoro, progreso y una marca: barra/menu.py, poner_muestra)."""
            return {**marca(texto, a[k], poner or (lambda v: self._set_retoque(k, v))),
                    "cambios": [[k, not a[k]], [menu_ajustes.MUESTRA, True]]}

        # Por la parte de la barra que cambian; lo de la columna «Rápido» (Concentración, Modo juego,
        # Isla dinámica, Atajos) no se repite aquí.
        funciones = [{"titulo": "Funciones", "tipo": "interruptores",
                      "ayuda": "Concentración, modo juego, isla dinámica y atajos (Win+1…, Win+T, Win+B) están en «Rápido», "
                               "abajo a la izquierda. Buscar es el de Windows (Win+S), o escribe en el menú Inicio de la barra.",
                      "opciones": [marca("Concentrarse durante el pomodoro", a["concentrar_pomodoro"], self._set_concentrar_pomodoro)]},
                     {"titulo": "En los botones", "tipo": "interruptores",
                      "ayuda": "Pasa el ratón por cada una para verla en la barra de arriba, con un ejemplo.",
                      "opciones": [visible("Prisma: la raya de la ventana activa, del color de su icono", "prisma", self._set_prisma),
                                   visible("Progreso de descargas y copias", "progreso", self._set_progreso),
                                   visible("Marcas de los programas sobre su icono (mensajes sin leer…)", "marcas", self._set_marcas),
                                   visible("Pilas de ventanas: el icono se apila si hay varias", "pilas"),
                                   visible("La raya de la ventana activa se desliza de un botón a otro", "marca_desliza")]},
                     {"titulo": "Panel de control (clic en el volumen o la red)", "tipo": "opciones",
                      "opciones": chips({"tarjetas": "Tarjetas", "lista": "Lista", "windows": "El de Windows"}, a["panel"], self._set_panel)},
                     {"titulo": "Calendario (clic en la hora)", "tipo": "opciones",
                      "opciones": chips({"tarjeta": "Tarjeta", "hoy": "Con «Hoy» al lado", "hora": "Sale de la hora"},
                                        a["calendario"], self._set_calendario)},
                     {"titulo": "Botón Inicio", "tipo": "opciones",
                      "ayuda": "«El de la barra»: tus programas, espacios, recientes y controles; también con la tecla Windows sola "
                              "(con los atajos encendidos). «Todas» abre el de Windows.",
                      "opciones": chips({"windows": "El de Windows", "barra": "El de la barra"}, a["inicio"], self._set_inicio)},
                     {"titulo": "Junto a la bandeja", "tipo": "interruptores",
                      "ayuda": "Arrastra archivos o un texto a un hueco de la barra: se quedan en el estante hasta que "
                               "los arrastres a otro sitio. También enseña tus últimas descargas.",
                      "opciones": [visible("Estante: deja archivos en la barra para tenerlos a mano", "estante", self._set_estante)]},
                     {"titulo": "Pomodoro", "tipo": "botones",
                      "opciones": [{"texto": "Pomodoro: {} + {} min".format(*a["pomodoro"]), "cierra": True,
                                    "hacer": lambda: QTimer.singleShot(0, lambda: self.modos.ejecutar("pomodoro"))}]}]
        # Barra: primero la forma (posición, opacidad, transparencia, esconderse); lo de menos, al final.
        tema_ = [{"titulo": "Tema", "tipo": "imagenes", "columnas": 3,
                  "opciones": [op(x["nombre"], k == el, lambda k=k: self.elegir(k), [["tema", k]], proporcion=PROPORCION_TEMA,
                                  provisional=QUrl.fromLocalFile(os.path.join(x["carpeta"], "miniatura.png")).toString())
                               for k, x in self.temas.items()]}]
        forma = [x for x in barra_ if x["titulo"] in ("Posición", "Opacidad", "Transparencia", "Esconderse")]
        resto = [x for x in barra_ if x not in forma]
        es_isla = self._es_isla()
        isla_ = [{"titulo": "Avisos", "tipo": "interruptores",
                  "ayuda": "Junto a la hora del dock sale lo que está en marcha: micrófono, temporizador, descargas, Turbo, "
                           "modos y música. Clic en ella: un panel con todo. En un lado de la pantalla no cabe.",
                  "opciones": [marca("Avisar en la isla (canción nueva, red, batería, programas que te llaman…)", a["isla"],
                                     self._set_isla),
                               *([] if es_isla else
                                 [visible("En la columna: los avisos y la música, dentro de la hora", "reloj_vivo", self._set_reloj_vivo)])]},
                 {"titulo": "Cuánto duran los avisos", "tipo": "opciones",
                  "opciones": chips({"normal": "Unos segundos", "larga": "Más tiempo", "fija": "Hasta que los cierre"},
                                    a["isla_duracion"], self._set_isla_duracion)},
                 *([] if maqueta else
                   [{"titulo": "En la hora", "tipo": "interruptores",
                     "opciones": [visible("Anillo junto a la hora: el día y el temporizador", "anillo_reloj")]}])]
        espacios = [{"titulo": "Espacios", "tipo": "botones",
                     "ayuda": "Un espacio guarda los programas que tienes abiertos y dónde está cada ventana. Al abrirlo, "
                              "se abren los que falten y todo vuelve a su sitio. También con clic derecho en Inicio, "
                              "Win+Alt+Q o escribiendo su nombre en el menú Inicio.",
                     "opciones": [{"texto": "Guardar lo abierto como espacio…", "cierra": True,
                                   "hacer": lambda: QTimer.singleShot(0, self._pedir_espacio)}]}]
        for i, e in enumerate(a["espacios"]):
            n = len(e["programas"])
            espacios += [{"titulo": f"{e['nombre']} · {n} programa{'s' if n != 1 else ''}", "tipo": "botones",
                          "ayuda": ", ".join(p_["nombre"] for p_ in e["programas"]),
                          "opciones": [{"texto": "Abrir", "cierra": True, "hacer": lambda n_=e["nombre"]: self.abrir_espacio(n_)},
                                       {"texto": "Guardar lo abierto aquí…", "cierra": True,
                                        "hacer": lambda i=i: QTimer.singleShot(0, lambda: self._pedir_espacio(i))},
                                       {"texto": "Borrar", "peligro": True, "hacer": lambda i=i: self._borrar_espacio(i),
                                        "confirmar": (f"Se borra el espacio «{e['nombre']}». Tus programas no se tocan.", "Borrar")}]},
                         {"titulo": "Concentración", "tipo": "interruptores",
                          "opciones": [marca(f"Al abrir «{e['nombre']}», modo concentración", e.get("concentrar"),
                                             lambda v, i=i: self._poner_espacio(i, "concentrar", v))]}]
        version, estado = self._version_y_estado()
        general = [{"titulo": "Windows Bar " + version, "tipo": "botones", "ayuda": estado,
                    "opciones": ([{**b, "cierra": True} for b in (self.novedades.boton() if self.novedades else [])]
                                 or ([{"texto": "Buscar actualizaciones", "hacer": self._buscar_novedades}]
                                     if self.novedades and a["actualizar"] else []))},
                   {"titulo": "Al empezar", "tipo": "interruptores",
                    "opciones": [{"texto": "Arrancar con Windows", "marcado": con_windows, "hacer": lambda: self._set_arranque(not con_windows)},
                                 *(self.novedades.interruptor() if self.novedades else [])]},
                   {"titulo": "Tus ajustes", "tipo": "botones",
                    "ayuda": "Exportar los guarda en un archivo para llevarlos a otro equipo. Restablecer devuelve los de "
                             "fábrica y conserva tus programas anclados, su orden y tu ciudad.",
                    "opciones": [{"texto": "Exportar…", "cierra": True, "hacer": lambda: QTimer.singleShot(0, self._exportar_ajustes)},
                                 {"texto": "Importar…", "cierra": True, "hacer": lambda: QTimer.singleShot(0, self._importar_ajustes)},
                                 {"texto": "Restablecer", "hacer": self._restablecer_ajustes, "peligro": True,
                                  "confirmar": ("Vuelven los ajustes de fábrica: forma, transparencia, widgets y funciones. "
                                                "Se quedan tus programas anclados, su orden y tu ciudad.", "Restablecer")}]},
                   {"titulo": "Windows", "tipo": "botones",
                    "opciones": [{"texto": "Administrador de tareas", "cierra": True, "hacer": lambda: win.press(0x11, 0x10, 0x1B)},
                                 {"texto": "Configuración de Windows", "cierra": True, "hacer": lambda: win.press(0x5B, 0x49)},
                                 {"texto": "Salir y volver a la barra de Windows", "cierra": True, "hacer": self.app.quit}]}]
        g = (QGuiApplication.screenAt(QCursor.pos()) or self.app.primaryScreen()).availableGeometry()
        return {
            "colores": self._colores_menu(t), "escala": self._escala,
            "radio": {1: 0, 2: 8, 3: 4}.get(self.esquinas_menus(), 8), "maxAlto": g.height() - 24,
            # Tres secciones: la barra (forma, widgets e iconos), la isla y lo demás (espacios y lo general al final).
            "categorias": [{"titulo": "Barra", "glifo": "\uF0E2", "secciones": tema_ + forma + widgets + iconos_ + resto},
                           {"titulo": "Isla", "glifo": "\uEA8F", "secciones": isla_},
                           {"titulo": "Funciones", "glifo": "\uE945", "secciones": funciones + espacios + general}],
            "rapidos": [{"texto": "Concentración", "marcado": self._concentrado, "hacer": lambda: self.concentrarse(not self._concentrado)},
                        {"texto": "Modo juego", "marcado": a["modo_juego"], "hacer": lambda: self._set_juego(not a["modo_juego"])},
                        {"texto": "Avisos de la isla", "marcado": a["isla"], "hacer": lambda: self._set_isla(not a["isla"])},
                        {"texto": "Atajos", "marcado": a["atajos"], "hacer": lambda: self._set_atajos(not a["atajos"])}]}

    def _set_isla_duracion(self, d):
        self.ajustes["isla_duracion"] = d
        self._guardar()

    def _set_agrupar(self, si):
        self.ajustes["agrupar"] = si
        self._guardar()
        self._quitar_previa()
        self.actualizar_ventanas()

    def _set_marcas(self, si):
        self.ajustes["marcas"] = si
        self._guardar()
        self.actualizar_ventanas()

    def _set_bandeja_windows(self, si):
        self.ajustes["bandeja_windows"] = si
        self._guardar()
        self._poner_bandeja()

    def _set_reloj_vivo(self, si):
        self.ajustes["reloj_vivo"] = si
        self._guardar()
        if not si:
            self.cerrar_aviso_reloj()
        self.temaCambio.emit()

    def _set_prisma(self, si):
        self.ajustes["prisma"] = si
        self._guardar()
        self.temaCambio.emit()
        self.actualizar_ventanas()           # el color de cada icono, solo con Prisma encendido

    def _set_progreso(self, si):
        self.ajustes["progreso"] = si
        self._guardar()
        self.actualizar_ventanas()

    def _set_icono(self, i):
        self.ajustes["icono"] = i
        self._guardar()
        self._actualizar_camaleon(avisar=False)
        self.temaCambio.emit()

    def _nuevo_menu(self):
        m = QMenu()
        c = self._get_tema()["colores"]
        opaco = QColor(c["fondo"])
        opaco.setAlpha(255)
        m.setStyleSheet(f"QMenu{{background:{opaco.name()};color:{QColor(c['texto']).name()};padding:6px;"
                        f"border:1px solid {QColor(c['acento']).name()};}}"
                        f"QMenu::item{{padding:6px 26px 6px 22px;}}"
                        f"QMenu::item:selected{{background:{QColor(c['acento']).name()};color:{opaco.name()};}}"
                        f"QMenu::separator{{height:1px;background:{QColor(c['tenue']).name()};margin:5px 8px;}}"
                        f"QMenu::item:disabled{{color:{QColor(c['tenue']).name()};}}")
        return m

    def _abrir_menu(self, m, donde=None):
        QTimer.singleShot(0, lambda: win.user32.SetForegroundWindow(int(m.winId())))
        pos, t = QPoint(*map(round, donde)) if donde else QCursor.pos(), m.sizeHint()
        pos = QPoint(*self.sitio(pos.x(), pos.y())(t.width(), t.height()))
        m.exec(pos)

    def _programas_abiertos(self):
        """Lo abierto ahora, un programa por fila: {"exe", "ruta", "nombre", "sitio"} con el sitio de su
        ventana más reciente. Sin la barra ni lo que no se puede volver a abrir (sin ejecutable)."""
        vistos, out = set(), []
        for i in sorted(self._ventanas_info, key=lambda i: i["z"]):
            if not i["exe"] or i["clave"] in vistos:
                continue
            vistos.add(i["clave"])
            ident = self._id_tienda(i["hwnd"], i["exe"])
            out.append({"exe": i["exe"], "ruta": TIENDA + ident if ident else "", "nombre": i["nombre"],
                        "sitio": win.colocacion(i["hwnd"])})
        return out

    def _guardar_espacio(self, nombre, cual=None):
        """Guarda lo abierto como espacio `nombre`; con `cual` (su posición), lo pone al día y conserva su tema."""
        nombre = nombre.strip()[:40]
        programas_ = self._programas_abiertos()
        if not nombre or not programas_:
            self._contar("Espacio no guardado", "No hay programas abiertos que guardar" if nombre else "Falta el nombre",
                         error=True)
            return
        lista = self.ajustes["espacios"]
        viejo = lista[cual] if cual is not None and 0 <= cual < len(lista) else \
            next((e for e in lista if e["nombre"].lower() == nombre.lower()), None)
        nuevo = {"nombre": nombre, "tema": viejo.get("tema", "") if viejo else "",
                 "concentrar": bool(viejo.get("concentrar")) if viejo else False, "programas": programas_}
        if viejo is not None:
            lista[lista.index(viejo)] = nuevo
        elif len(lista) >= cfg.MAX_ESPACIOS:
            self._contar("Espacio no guardado", f"Caben {cfg.MAX_ESPACIOS}: borra alguno en Ajustes → Espacios", error=True)
            return
        else:
            lista.append(nuevo)
        self._guardar()
        self.temaCambio.emit()                  # los espacios del panel de control
        self._contar(f"Espacio «{nombre}» guardado", ", ".join(p["nombre"] for p in programas_[:4])
                     + (f" y {len(programas_) - 4} más" if len(programas_) > 4 else ""))

    def _pedir_espacio(self, cual=None):
        d = QInputDialog()
        d.setWindowFlag(Qt.WindowType.WindowStaysOnTopHint)
        d.setWindowTitle("Guardar espacio")
        abiertos = ", ".join(p["nombre"] for p in self._programas_abiertos()[:6]) or "ninguno"
        d.setLabelText(f"Nombre del espacio («Programar», «Jugar»...).\nGuarda lo abierto ahora: {abiertos}.")
        if cual is not None and 0 <= cual < len(self.ajustes["espacios"]):
            d.setTextValue(self.ajustes["espacios"][cual]["nombre"])
        QTimer.singleShot(0, lambda: win.user32.SetForegroundWindow(int(d.winId())))
        if d.exec():
            self._guardar_espacio(d.textValue(), cual)

    @Slot(str)
    def abrir_espacio(self, nombre):
        """Abre los programas del espacio que falten y pone cada ventana en su sitio (también las que ya
        estaban abiertas); después, su tema y la concentración si los lleva."""
        e = next((x for x in self.ajustes["espacios"] if x["nombre"] == nombre), None)
        if e is None:
            return
        abiertas = {}
        for i in sorted(self._ventanas_info, key=lambda i: i["z"]):
            abiertas.setdefault(i["clave"], i["hwnd"])
        lanzados, ya = 0, 0
        for p in e["programas"]:
            clave = win.clave_exe(p["exe"])
            if clave in abiertas:
                ya += 1
                win.poner_colocacion(abiertas[clave], p.get("sitio", []))
                continue
            try:
                os.startfile(p.get("ruta") or p["exe"])
            except OSError:
                registrar("espacio: abrir " + p["exe"])
                continue
            lanzados += 1
            if p.get("sitio"):        # su ventana, cuando aparezca (hasta 20 s): a su sitio
                self._por_colocar[clave] = (p["sitio"], set(abiertas.values()), time.monotonic() + 20)
        if self._por_colocar and not self._t_colocar.isActive():
            self._t_colocar.start()
        if e.get("tema") in self.temas and e["tema"] != self._elegido:
            self.elegir(e["tema"])
        if e.get("concentrar"):
            self.concentrarse(True, avisar=False)
        self._contar(f"Espacio «{nombre}»", (f"{lanzados} abriéndose" if lanzados else "")
                     + (", " if lanzados and ya else "") + (f"{ya} ya estaban" if ya else "")
                     + (" · concentración" if e.get("concentrar") else ""))

    def _colocar_lanzados(self):
        """Las ventanas nuevas de los programas recién abiertos por un espacio, a su sitio."""
        ahora = time.monotonic()
        for clave, (sitio_, antes, hasta) in list(self._por_colocar.items()):
            nueva = next((i["hwnd"] for i in self._ventanas_info if i["clave"] == clave and i["hwnd"] not in antes), None)
            if nueva:
                win.poner_colocacion(nueva, sitio_)
            if nueva or ahora > hasta:
                del self._por_colocar[clave]
        if not self._por_colocar:
            self._t_colocar.stop()

    def _borrar_espacio(self, cual):
        if 0 <= cual < len(self.ajustes["espacios"]):
            del self.ajustes["espacios"][cual]
            self._guardar()
            self.temaCambio.emit()

    def _poner_espacio(self, cual, k, v):
        if 0 <= cual < len(self.ajustes["espacios"]):
            self.ajustes["espacios"][cual][k] = v
            self._guardar()

    # ----- el estante (barra/estante.py) -----
    def _info_estante(self):
        n = 3 if self._estante_ejemplo else len(self._estante.cosas)
        return {"activo": bool(self.ajustes["estante"]), "visible": bool(self.ajustes["estante"] and (n or self._arrastra_archivos)), "n": n,
                "abierto": bool(self._estante_vista and self._estante_vista.isVisible())}

    estanteInfo = Property("QVariantMap", _info_estante, notify=estanteCambio)

    @Slot(bool)
    def arrastre_archivos(self, si):
        """Se arrastran archivos (o un texto) sobre la barra: con el estante encendido, su botón aparece.
        Al salir, se espera un poco: de la barra al botón llega antes el «sale» que el «entra»."""
        if si:
            self._t_arrastre.stop()
            self._fin_arrastre(True)
        else:
            self._t_arrastre.start()

    def _fin_arrastre(self, si=False):
        if si != self._arrastra_archivos:
            self._arrastra_archivos = si
            if self.ajustes["estante"]:
                self.estanteCambio.emit()

    @Slot("QVariantList", str, result=bool)
    def soltar_en_estante(self, urls, texto):
        """Soltados en un hueco de la barra o en el botón del estante: se quedan en él."""
        self._t_arrastre.stop()
        self._fin_arrastre(False)
        if not self.ajustes["estante"] or self.vista:
            return False
        rutas = [QUrl(u).toLocalFile() for u in urls if QUrl(u).isLocalFile()]
        n = self._estante.poner(rutas, "" if rutas else texto)
        self.estanteCambio.emit()
        if n:
            self._contar("En el estante", f"{n} cosa{'s' if n != 1 else ''} más · {len(self._estante.cosas)} en total")
        return bool(n)

    @Slot(float, float)
    def abrir_estante(self, x, y):
        self._quitar_previa()
        if self._estante_vista is None:
            self._estante_vista = estante.Vista(self._estante, self.estanteCambio.emit)
        elif self._estante_vista.isVisible() or time.monotonic() - self._estante_vista.cerrado < 0.3:
            self._estante_vista.hide()
            return
        self._estante_vista.mostrar(self.sitio(x, y), self._get_tema())

    def _set_estante(self, si):
        self.ajustes["estante"] = si
        self._guardar()
        self.estanteCambio.emit()

    # ----- panel de control (barra/controles.py, qml/Control.qml) -----
    estiloPanel = Property(str, lambda self: self.ajustes["panel"], notify=temaCambio)
    modoJuego = Property(bool, lambda self: self.ajustes["modo_juego"], notify=animarCambio)
    nombresEspacios = Property("QVariantList", lambda self: [e["nombre"] for e in self.ajustes["espacios"]][:6], notify=temaCambio)

    @Slot()
    def alternar_juego(self):
        self._set_juego(not self.ajustes["modo_juego"])
        self.animarCambio.emit()

    @Slot()
    def sistema_pronto(self):
        """El volumen cambió desde el panel: la barra lo enseña ya, sin esperar a su vuelta."""
        QTimer.singleShot(60, self._sistema)

    @Slot(float, float, str)
    def abrir_centro(self, x, y, pestana):
        """El centro de mando en una pestaña (las etiquetas junto al reloj lo abren en Modos)."""
        self._pestana_pedida = pestana
        self.abrir_control(x, y)

    @Slot(str)
    def buscar_texto(self, texto):
        """La pestaña Buscar del centro de mando, con lo que no era una orden: al buscador."""
        self.cerrar_control()
        self.abrir_buscador(texto)

    @Slot(float, float)
    def abrir_control(self, x, y):
        if self.ajustes["panel"] == "windows" or self.vista:
            self.accion("rapidos")
            return
        self._quitar_previa()
        try:
            if self._control is None:
                self._control = emergente.Emergente(self.motor, os.path.join(AQUI, "qml", "Control.qml"),
                                                    {"control": self._ctrl(), "barra": self, "modos": self.modos},
                                                    "Panel de control")
                self._control.abiertaCambio.connect(lambda si: self._menu_abierto("control", si))
            if self._control.visible() or time.monotonic() - self._control.cerrado < 0.3:
                self._control.ocultar()
                return
            self._controles.pagina("")
            self._controles.pestana(getattr(self, "_pestana_pedida", "") or "sonido")
            self._pestana_pedida = ""
            self._controles.leer()
            self._control.mostrar(self.sitio(x, y))
        except Exception:
            registrar("panel de control")
            self.accion("rapidos")

    def cerrar_control(self):
        if self._control is not None:
            self._control.ocultar()

    def _set_panel(self, k):
        self.ajustes["panel"] = k
        self._guardar()
        self.temaCambio.emit()

    def _menu_espacios(self, donde=None):
        """Clic derecho en Inicio (con algún espacio guardado) y Win+Alt+Q: los espacios y, al final, el
        menú de Windows (Win+X), que es lo que hace ese clic sin espacios."""
        m = self._nuevo_menu()
        cabeza = QAction("Espacios", m)
        cabeza.setEnabled(False)
        m.addAction(cabeza)
        for e in self.ajustes["espacios"]:
            n = len(e["programas"])
            m.addAction(f"{e['nombre']}  ·  {n} programa{'s' if n != 1 else ''}".replace("&", "&&"),
                        lambda nombre=e["nombre"]: self.abrir_espacio(nombre))
        m.addSeparator()
        m.addAction("Guardar lo abierto como espacio…", lambda: QTimer.singleShot(0, self._pedir_espacio))
        m.addAction("Gestionar espacios…", lambda: QTimer.singleShot(0, lambda: self._abrir_en("Funciones")))
        m.addSeparator()
        m.addAction("Menú de Windows (Win+X)", lambda: win.press(0x5B, 0x58))
        self._abrir_menu(m, donde)

    def _abrir_en(self, categoria):
        """Abre el menú de ajustes en esa categoría."""
        self._abrir_selector()
        if self._menu is not None:
            self._menu.ir_a(categoria)

    # ----- esconderse sola -----
    def _set_esconder(self, si):
        self.ajustes["esconder"] = si
        self._guardar()
        for p in self.paneles:
            p.esconder(si)
            p.fuera_desde = time.monotonic()
        if si and not self.vista:
            self._t_raton.start()
        else:
            self._t_raton.stop()
        self.temaCambio.emit()            # el área de trabajo cambia: la ajusta el reemplazo

    def _algo_abierto(self):
        """Mientras haya algo de la barra abierto, no se esconde."""
        return bool(QApplication.activePopupWidget() or self._arrastre
                    or any(x is not None and x.isVisible() for x in (self.previa, self._ajustes_vista))
                    or any(e is not None and e.visible()
                           for e in (self._calendario, self._control, self._lista_avisos, self._inicio, self._bandeja_arriba, self._panel_isla)))

    def _vigilar_raton(self):
        pos = QCursor.pos()
        punto, lado, ahora = (pos.x(), pos.y()), self.ajustes["posicion"], time.monotonic()
        for p in self.paneles:
            zona = p.zona_real()
            if p.escondida:
                if sitio.en_borde(lado, zona, punto):
                    p.esconder(False)
                    p.fuera_desde = ahora
            elif sitio.dentro(zona, punto, 10) or self._algo_abierto():
                p.fuera_desde = ahora
            elif ahora - p.fuera_desde > 0.7:
                p.esconder(True)

    def _set_arranque(self, si):
        arranque.poner(si)
        self.ajustes["arranque"] = "si" if si else "no"
        self._guardar()

    def _vigilar_arranque(self):
        """Si se quería arrancar con Windows y algo quitó la entrada, se vuelve a poner."""
        try:
            querido, puesta = arranque.revisar(self.ajustes["arranque"])
        except OSError:
            registrar("arranque")
            return
        if querido != self.ajustes["arranque"]:
            self.ajustes["arranque"] = querido
            self._guardar()
        if puesta:
            registrar("arranque: la entrada de Run había desaparecido; puesta otra vez")
            self._avisar({"icono": "", "tipo": "info", "titulo": "Arranque con Windows",
                          "detalle": "Algo lo había quitado; ya está otra vez"})

    def _set_juego(self, si):
        self.ajustes["modo_juego"] = si
        self._guardar()
        if not si:
            self._plena.clear()
            for p in self.paneles:
                p.mostrar(True)
            if not self._animar:              # se apagó con algo a pantalla completa: todo vuelve a moverse
                self._animar = True
                if self.musica:
                    self.musica.pausada = False
                self.animarCambio.emit()
                self.ritmoCambio.emit()


class Novedades(QObject):
    """Busca una versión nueva de vez en cuando y la instala en un momento
    tranquilo. Solo en la copia instalada."""
    PRIMERA, CADA = 60_000, 6 * 3600 * 1000
    MIRAR, QUIETO = 15_000, 120         # con una lista: cada cuánto mirar, y segundos sin tocar el equipo
    _lista = Signal(object)

    def __init__(self, barra, version):
        super().__init__(barra)
        self.barra, self.version = barra, version
        self.carpeta = os.path.join(DATOS, "actualizacion")
        self.lista, self._hilo = None, None        # (versión, archivo, SHA-256)
        self.mirado, self.sin_red = 0.0, False      # cuándo miró por última vez, y si no pudo
        self._lista.connect(self._poner)
        self._t_buscar = QTimer(self, interval=self.CADA, timeout=self.buscar)
        self._t_mirar = QTimer(self, interval=self.MIRAR, timeout=self._mirar)
        self._t_buscar.start()
        QTimer.singleShot(self.PRIMERA, self.buscar)

    def interruptor(self):
        si = self.barra.ajustes["actualizar"]
        return [{"texto": f"Actualizar sola ({self.version})", "marcado": si, "hacer": lambda: self._activar(not si)}]

    def boton(self):
        return [{"texto": "Actualizar a la " + self.lista[0], "hacer": self.instalar}] if self.lista else []

    def _activar(self, si):
        self.barra.ajustes["actualizar"] = si
        self.barra._guardar()
        if si:
            self.buscar()
        else:
            self.lista = None
            self._t_mirar.stop()

    def buscando(self):
        return bool(self._hilo and self._hilo.is_alive())

    def estado(self):
        """Una línea para la pestaña General."""
        if not self.barra.ajustes["actualizar"]:
            return "No se actualiza sola."
        if self.lista:
            return f"Hay una versión nueva: la {self.lista[0]}. Se instala sola cuando no uses el equipo un par de minutos."
        if self.buscando():
            return "Buscando actualizaciones…"
        if self.sin_red:
            return "No se pudo mirar si hay una versión nueva: sin conexión."
        if self.mirado:
            return "Al día (mirado a las " + time.strftime("%H:%M", time.localtime(self.mirado)) + ")."
        return "Se actualiza sola: mira cada pocas horas."

    def buscar(self, forzar=False):
        a = self.barra.ajustes
        if not (a["actualizar"] or forzar) or self.lista or self.buscando():
            return
        self._hilo = threading.Thread(target=self._descargar, args=(a["intentos"],), daemon=True)
        self._hilo.start()

    def _descargar(self, hechos):
        try:
            hay = actualizar.descargar(self.version, self.carpeta,
                                       saltar=lambda v: actualizar.intentos(hechos, v) >= actualizar.MAX_INTENTOS)
        except actualizar.SinRed:
            self.sin_red = True
            return
        except Exception:
            registrar("actualización")
            return
        self.mirado, self.sin_red = time.time(), False
        if hay:
            self._lista.emit(hay)

    def _poner(self, hay):
        if self.barra.ajustes["actualizar"]:
            self.lista = hay
            self._t_mirar.start()

    def _mirar(self):
        b = self.barra
        ocupada = not b._animar or b.arrastrando() or (b._ajustes_vista is not None and b._ajustes_vista.isVisible())
        if self.lista and not ocupada and win.segundos_inactivo() >= self.QUIETO:
            self.instalar()

    def instalar(self):
        if not self.lista:
            return
        (version, ruta, suma), self.lista = self.lista, None
        self._t_mirar.stop()
        # Se apunta antes: lo que sigue cierra la barra.
        self.barra.ajustes["intentos"] = actualizar.contar(self.barra.ajustes["intentos"], version)
        self.barra._guardar()
        try:
            actualizar.ejecutar(ruta, suma)
        except Exception:
            registrar("actualización")


class Panel:
    """La barra de una pantalla."""

    def __init__(self, barra, pantalla, primaria):
        self.barra, self.pantalla, self.primaria = barra, pantalla, primaria
        self.tareas = Lista(["key", "titulo", "icono", "activa", "minimizada", "abierta", "hwnd", "exe", "ruta", "cuenta", "atencion",
                             "progreso", "marca", "tono"])
        if barra.motor is None:              # uno para todas las pantallas: ahorra unos 15 MB
            barra.motor = QQmlEngine(barra)
            barra.motor.addImageProvider("iconos", Iconos(barra.almacen))
        v = self.view = QQuickView(barra.motor, None)
        v.setFlags(Qt.WindowType.FramelessWindowHint | Qt.WindowType.Tool | Qt.WindowType.WindowStaysOnTopHint
                   | Qt.WindowType.WindowDoesNotAcceptFocus | Qt.WindowType.NoDropShadowWindowHint)
        v.setColor(QColor(Qt.GlobalColor.transparent))
        v.setTitle("Barra de temas")
        ctx = self._ctx = QQmlContext(barra.motor.rootContext())
        for nombre, valor in (("barra", barra), ("tareas", self.tareas), ("bandeja", barra.tray), ("modos", barra.modos)):
            ctx.setContextProperty(nombre, valor)
        ctx.setContextProperty("esPrimaria", primaria)
        self.escondida, self.fuera_desde = bool(barra.ajustes["esconder"]) and not barra.vista, 0.0
        self.vidrio = cristal.Cristal()          # 2.3: el vidrio de Windows detrás de cada pieza
        ctx.setContextProperty("oculta", self.escondida)
        v.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
        if pantalla:
            v.setScreen(pantalla)
            self.colocar()
            self._al_mover = lambda *_: self.colocar()
            pantalla.geometryChanged.connect(self._al_mover)
            barra.temaCambio.connect(self.colocar)
        url = QUrl.fromLocalFile(os.path.join(AQUI, "qml", "Barra.qml"))
        comp = self._comp = QQmlComponent(barra.motor, url)
        raiz = self._raiz = comp.create(ctx)
        self.errores = [e.toString() for e in comp.errors()]
        if raiz is not None:
            v.setContent(url, comp, raiz)

    def colocar(self):
        self.view.setGeometry(QRect(*self.zona_real()))
        self.poner_vidrio()

    def poner_vidrio(self):
        """Las hojas de vidrio, donde dice la barra (qml/Barra.qml, «cristal»), justo debajo de ella."""
        raiz = self.view.rootObject()
        if self.barra.vista or raiz is None or not self.view.isVisible():
            self.vidrio.quitar()
            return
        piezas = raiz.property("cristal")
        piezas = piezas.toVariant() if hasattr(piezas, "toVariant") else (piezas or [])
        if not piezas:
            self.vidrio.quitar()
            return
        g = self.view.geometry()
        cajas = [(cristal.caja(g.x() + x, g.y() + y, an, al, r), r) for x, y, an, al, r in piezas]
        self.vidrio.poner(int(self.view.winId()), cajas, self.barra._tinte_vidrio())

    def cerrar(self):
        """Al cambiar las pantallas: la vista y su árbol de QML fuera del todo. Solo cerrada, seguía
        viva con sus temporizadores y enlaces, y cada encendido de un monitor dejaba otra más."""
        if self.pantalla:
            for senal, f in ((self.barra.temaCambio, self.colocar), (self.pantalla.geometryChanged, self._al_mover)):
                try:
                    senal.disconnect(f)
                except (RuntimeError, TypeError):      # la pantalla ya no existe: Qt lo soltó solo
                    pass
        self.vidrio.cerrar()
        desmontar([self])

    def esconder(self, si):
        if si != self.escondida:
            self.escondida = si
            self._ctx.setContextProperty("oculta", si)
            if not self.barra.vista:
                self.barra._ver_inactividad()
            if si:
                self.barra._quitar_previa()

    def pantalla_real(self):
        return win.monitor_of(int(self.view.winId()))

    def zona_real(self):
        """(x, y, ancho, alto) en píxeles, como los da Qt."""
        return sitio.franja(self.barra.ajustes["posicion"], self.pantalla.geometry().getRect(), self.barra.alto())

    def mostrar(self, si, encima=True):
        if self.view.isVisible() != si:
            self.view.setVisible(si)
            self.poner_vidrio()
        elif si and encima:          # otra ventana "siempre encima" pudo taparla
            win.user32.SetWindowPos(win.w.HWND(int(self.view.winId())), win.w.HWND(-1), 0, 0, 0, 0, 0x13)
            self.poner_vidrio()

    def poner_ventanas(self, info, fijos):
        if self.barra.arrastrando():          # no tocar la lista que se está moviendo
            return
        if self.pantalla and len(self.barra.paneles) > 1:
            info = temas.ventanas_de_pantalla(info, self.barra.ajustes["pantallas"], self.primaria, self.pantalla_real())
            if not self.primaria:          # los anclados, solo en la principal
                fijos = []
        fijos = [{**x, "icono": self.barra.almacen.url(self.barra.almacen.de_fijo(x))} for x in fijos]
        filas = programas.agrupar(info, fijos, self.barra.ajustes["agrupar"], self.barra._orden, self.barra.ajustes["orden"])
        prisma = self.barra.ajustes["prisma"]
        for f in filas:              # Prisma: el color de su icono (solo hace falta si está encendido)
            f["tono"] = self.barra.almacen.tono(f["icono"]) if prisma else ""
        self.tareas.poner(filas)


# ---------------------------------------------------------------------------

class Esquinas(QObject):
    """Cada ventanita de la barra (menú, calendario, vistas, buscador, menús de clic derecho) se
    redondea al abrirse como pide «Menús»: con la forma de la barra o como las de Windows."""

    def __init__(self, barra):
        super().__init__(barra)
        self.barra = barra

    def eventFilter(self, obj, ev):
        if ev.type() == QEvent.Type.Show and isinstance(obj, QWidget) and obj.isWindow() and not obj.property("sinMarco"):
            try:
                win.esquinas(int(obj.winId()), self.barra.esquinas_menus())
            except Exception:
                registrar("esquinas")
        return False


def lanzar(*args):
    # -I -S: sin paquetes externos, arrancan antes y ocupan menos.
    return subprocess.Popen([sys.executable.replace("pythonw.exe", "python.exe"), "-I", "-S", *args], stdin=subprocess.PIPE,
                            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, encoding="utf-8",
                            creationflags=SIN_CONSOLA)


class Reemplazo(QObject):
    """Oculta la barra de Windows mientras el vigilante esté vivo."""

    def __init__(self, barra):
        super().__init__(barra)
        self.barra = barra
        self.activo = True
        self.vigilante = self.tray = self.teclas = None
        self._fallos = self._fallos_teclas = self._fallos_bandeja = 0
        self._timer = QTimer(self, interval=1000, timeout=self.latido)

    def empezar(self):
        self._vigilar()
        self._bandeja()
        self._atajos()
        self.barra.animarCambio.connect(self._atajos)
        self._timer.start()
        self.barra.temaCambio.connect(self.ajustar)
        self.latido()

    def _vigilar(self):
        self.vigilante = lanzar(os.path.join(AQUI, "barra", "vigilante.py"), str(os.getpid()))
        linea = self.vigilante.stdout.readline()
        if '"atajo": true' not in linea:
            registrar("vigilante sin atajo: " + repr(linea))

    def _bandeja(self):
        self.tray = lanzar(os.path.join(AQUI, "barra", "bandeja.py"))

        threading.Thread(target=self._leer, args=(self.tray, self.barra._bandeja), daemon=True).start()

    def _atajos(self):
        """El proceso de los atajos: en marcha si se quieren, y quieto en modo juego."""
        if not self.activo:
            return
        quiere, vivo = self.barra.ajustes["atajos"], self.teclas is not None and self.teclas.poll() is None
        try:
            if vivo and not quiere:
                self.teclas.stdin.close()
                return
            if not vivo and quiere and self._fallos_teclas <= 2:
                if self.teclas is not None and self.teclas.returncode:
                    self._fallos_teclas += 1
                self.teclas = lanzar(os.path.join(AQUI, "barra", "atajos.py"))
                threading.Thread(target=self._leer, args=(self.teclas, self.barra._atajo), daemon=True).start()
                vivo = True
            if vivo:
                # Siempre su estado, también nada más lanzarlo: antes solo se le decía al cambiar algo, y
                # hasta entonces la tecla Windows sola abría el Inicio de Windows y no el de la barra.
                self.teclas.stdin.write(("si\n" if self.barra._animar else "no\n")
                                        + ("inicio si\n" if self.barra.ajustes["inicio"] == "barra" else "inicio no\n"))
                self.teclas.stdin.flush()
        except (OSError, ValueError):
            pass

    @staticmethod
    def _leer(proc, aviso):
        for linea in proc.stdout:
            try:
                aviso.emit(json.loads(linea))
            except (ValueError, RuntimeError):
                pass

    def latido(self):
        if not self.activo:
            return
        if self.barra.ajustes["atajos"] and self.teclas is not None and self.teclas.poll() is not None:
            self._atajos()
        if self.vigilante.poll() is not None:
            self._fallos += 1
            if self._fallos > 2:            # sin vigilante no se oculta nada
                registrar("el vigilante no aguanta: se cierra la barra")
                self.barra.app.quit()
                return
            self._vigilar()
        try:
            self.vigilante.stdin.write("latido\n")
            self.vigilante.stdin.flush()
        except OSError:
            return
        # Cada proceso con su cuenta: con una sola, dos caídas de la bandeja en días hacían que
        # el primer tropiezo del vigilante cerrara la barra.
        if self.tray.poll() is not None and self._fallos_bandeja <= 2:
            self._fallos_bandeja += 1
            self._bandeja()
        win.hide_taskbars()
        self.ajustar()

    def ajustar(self):
        """El sitio libre para las ventanas, según dónde esté la barra."""
        if self.activo:
            lado, grosor = self.barra.ajustes["posicion"], 0 if self.barra.ajustes["esconder"] else self.barra.alto()
            # Abajo y en tamaño normal, justo el hueco que ya reserva Windows.
            win.ajustar_area(None if (lado, grosor) == ("abajo", ALTO) else sitio.margenes(lado, grosor))
            win.recolocar_encajadas()

    def parar(self):
        if not self.activo:
            return                  # ya se paró
        self.activo = False
        self._timer.stop()
        for p in (self.teclas, self.tray, self.vigilante):
            try:
                if p is self.vigilante:
                    p.stdin.write("adios\n")      # cierre a propósito: que no la reabra
                    p.stdin.flush()
                p.stdin.close()
                p.wait(3)
            except (OSError, ValueError, subprocess.TimeoutExpired, AttributeError):
                pass
        win.show_taskbars()


def preparar_vista(app, todo=False):
    """Una barra con datos de ejemplo, fuera de la pantalla."""
    barra = Barra(app, vista=True)
    barra._hora_fija = "2026-01-15T13:42:00"
    barra._datos = {"cpu": 23, "ram": 58, "gpu": 41, "volumen": 64, "silencio": False,
                    "historia": {"cpu": [12, 18, 35, 22, 60, 41, 30, 23], "ram": [55, 56, 58, 57, 58],
                                 "gpu": [10, 80, 72, 35, 41]},
                    "red": red.glifo_red({"tipo": "wifi", "internet": True, "senal": 80}), "redTexto": "Wi-Fi (80 %)",
                    "bateria": red.glifo_bateria(70, False), "bateriaPct": 70, "cargando": False}
    barra._cancion = {"titulo": "Canción de ejemplo", "artista": "Artista", "sonando": True}
    barra._titulo = "Documento sin título - Bloc de notas"
    barra._clima = {"hay": True, "icono": "🌤️", "grados": "22°", "texto": "Poco nuboso", "tipo": "parcial", "noche": False}
    barra.ajustes["widgets"] = True
    barra.ajustes["bandeja_windows"] = False     # los iconos de ejemplo, a la vista: ayudan a juzgar cada tema
    barra._apariencia = (False, "", "")          # igual en todos los equipos
    exes = [os.path.join(os.environ["WINDIR"], n) for n in ("explorer.exe", "notepad.exe", "regedit.exe")]
    g = app.primaryScreen().geometry()
    barra.fondo.zonas = [(g.x(), g.y() + g.height() - ALTO, g.width(), ALTO)]
    barra.fondo.leer()
    panel = Panel(barra, None, True)
    panel.tareas.poner([{"key": str(i), "titulo": os.path.basename(e), "activa": i == 1, "minimizada": False,
                         "icono": barra.almacen.url(barra.almacen.de_archivo(e)), "abierta": i != 2, "cuenta": (3, 1, 0)[i], "clave": e, "hwnd": "",
                         "exe": e, "ruta": ""} for i, e in enumerate(exes)])
    barra.tray.poner([{"key": e, "icono": barra.almacen.url(barra.almacen.de_archivo(e)), "tip": e} for e in exes])
    panel.view.setGeometry(-6000, -6000, 1920, ALTO)
    panel.view.show()
    for e in panel.errores:
        print("QML:", e)
    casos = [(t, "dock", "centro", "dia", p) for p in ("arriba", "izquierda", "derecha") for t in barra.temas] if todo else []
    casos += [(t, "dock", "centro", m, "abajo") for t in barra.temas
              for m in (cielo.MOMENTOS if barra.temas[t]["momentos"] else ("dia",))]
    return barra, panel, casos


def hacer_vista(app, carpeta):
    """Una imagen por tema, formato, posición y momento."""
    os.makedirs(carpeta, exist_ok=True)
    barra, panel, casos = preparar_vista(app, todo=True)
    g = app.primaryScreen().geometry()

    def siguiente(i):
        if i:
            img = panel.view.grabWindow()
            vertical = casos[i - 1][4] in sitio.VERTICALES
            fondo = QImage(img.width(), img.height() + (0 if vertical else 72 - img.height()), QImage.Format.Format_RGB32)
            fondo.fill(QColor("#4A6B8A"))
            p = QPainter(fondo)
            _, f = barra.fondo.franja(g.x() + 1, g.y() + g.height() - 2)
            if f and not vertical:
                p.drawImage(QPoint(0, fondo.height() - f["nitida"].height()), f["nitida"])
            p.drawImage(QPoint(0, fondo.height() - img.height()), img)
            p.end()
            fondo.save(os.path.join(carpeta, "-".join(casos[i - 1]) + ".png"))
        if i == len(casos):
            app.quit()
            return
        barra.ajustes["alineacion"] = casos[i][2]
        barra._poner_momento(casos[i][3])
        barra.ajustes["posicion"] = casos[i][4]
        n = barra.alto()
        panel.view.setGeometry(-6000, -6000, *((n, 1080) if casos[i][4] in sitio.VERTICALES else (1920, n)))
        random.seed(1)
        barra._aplicar_tema(casos[i][0])
        QTimer.singleShot(900, lambda: siguiente(i + 1))

    siguiente(0)
    app.exec()


def hacer_miniaturas(app):
    """Guarda temas/<tema>/miniatura.png, con fondo transparente."""
    barra, panel, casos = preparar_vista(app)
    barra.tray.poner([])
    ids = list(barra.temas)

    def siguiente(i):
        if i:
            # El principio del dock (el tiempo, Inicio y los primeros programas), como recorta el menú
            # las suyas (barra/menu.py): tantas veces de ancho como de alto como pide la opción Tema.
            img = panel.view.grabWindow().convertToFormat(QImage.Format.Format_ARGB32_Premultiplied)
            r = menu_ajustes.caja_visible(img) or img.rect()
            mini = img.copy(QRect(r.x(), r.y(), min(r.width(), PROPORCION_TEMA * r.height()), r.height()))
            mini.save(os.path.join(barra.temas[ids[i - 1]]["carpeta"], "miniatura.png"))
        if i == len(ids):
            app.quit()
            return
        barra._elegido = ids[i]
        # En una píldora (sin islas): así la miniatura empieza por Inicio y los programas, como siempre.
        barra.ajustes.update(formatos={}, alineacion="centro", icono="tema", posicion="abajo", dock_islas=False)
        barra._momento = "dia"
        barra._aplicar_tema(ids[i])
        panel.view.setGeometry(-6000, -6000, 1920, barra.alto())
        QTimer.singleShot(1200, lambda: siguiente(i + 1))

    siguiente(0)
    app.exec()


def letra_de_windows(app):
    """La letra de Windows 11 tal cual. Segoe UI Variable tiene tres cortes según el tamaño, y Windows (la
    escala de Fluent) escribe el texto de 12 px, el de su barra, en «Small»: más abierta y de trazo más
    grueso que «Text», la que salía hasta ahora, pensada para 14 px o más (Modulo.qml la pone en la hora).
    Y el ajuste a la rejilla, solo vertical, como DirectWrite: cada letra cae donde la pone Windows (el
    completo de Qt la estrechaba). Todos los textos lo heredan, también los que piden otra familia de
    Segoe UI Variable; a las demás letras (iconos, emoji) no les hace nada."""
    f = QFont(temas.FUENTE_WINDOWS)
    f.setVariableAxis(QFont.Tag("opsz"), OPSZ_SMALL)
    f.setHintingPreference(QFont.HintingPreference.PreferVerticalHinting)
    app.setFont(f)


OPSZ_SMALL = 8        # el eje «opsz» de Segoe UI Variable: Small 8, Text 10,5, Display 36


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--vista")
    ap.add_argument("--segundos", type=int)
    ap.add_argument("--miniaturas", action="store_true")
    ap.add_argument("--estudio", action="store_true")
    args = ap.parse_args()
    os.makedirs(DATOS, exist_ok=True)
    # Dibuja con el procesador: son 48 px de alto y así no le quita nada a los juegos.
    QQuickWindow.setGraphicsApi(QSGRendererInterface.GraphicsApi.Software)
    QQuickStyle.setStyle("Basic")
    app = QApplication(sys.argv[:1])
    letra_de_windows(app)
    app.setQuitOnLastWindowClosed(False)
    vidrio.registrar_tipo()
    if args.miniaturas:
        hacer_miniaturas(app)
        return 0
    if args.vista:
        hacer_vista(app, args.vista)
        return 0
    if args.estudio:                 # la barra de prueba del menú de ajustes (barra/menu.py)
        b, p, _ = preparar_vista(app)
        b._es_estudio = True
        vivo = menu_ajustes.servir(b, p)          # noqa: F841 (que no se lo lleve el recolector)
        app.exec()
        return 0
    candado = QLockFile(os.path.join(DATOS, "barra.lock"))
    if not candado.tryLock(100):
        return 1
    anotar_errores()
    with open(os.path.join(DATOS, "pid.json"), "w", encoding="utf-8") as f:
        json.dump({"pid": os.getpid()}, f)
    for aviso in ("parar", "recargar"):       # eran para la anterior: si esta se cae, que se reabra
        try:
            os.remove(os.path.join(DATOS, aviso))
        except OSError:
            pass
    limite = time.monotonic() + 60
    while not win.taskbars() and time.monotonic() < limite:      # recién iniciada la sesión
        time.sleep(0.5)
    barra = Barra(app)
    esquinas = Esquinas(barra)
    app.installEventFilter(esquinas)
    for s in app.screens():
        barra.paneles.append(Panel(barra, s, s == app.primaryScreen()))
    errores = [e for p in barra.paneles for e in p.errores]
    if errores:                       # no ocultar la de Windows si la nuestra no se ve
        registrar("\n".join(errores))
        print("\n".join(errores))
        return 2

    def pantallas(*_):
        viejos = list(barra.paneles)
        barra.paneles[:] = [Panel(barra, s, s == app.primaryScreen()) for s in app.screens()]
        for p in viejos:
            p.cerrar()
        barra._zonas_vidrio()
        for p in barra.paneles:
            p.view.show()

    # Un monitor que se apaga y vuelve avisa dos veces: se rehace una sola vez, 800 ms después del último.
    espera = QTimer(app, singleShot=True, interval=800)
    espera.timeout.connect(pantallas)
    app.screenAdded.connect(lambda *_: espera.start())
    app.screenRemoved.connect(lambda *_: espera.start())
    for p in barra.paneles:
        p.view.show()
    reemplazo = Reemplazo(barra)
    app.aboutToQuit.connect(reemplazo.parar)
    app.aboutToQuit.connect(barra.modos.parar)
    barra.arrancar()
    barra._zonas_vidrio()
    reemplazo.empezar()
    version = actualizar.version_instalada()
    if version:
        barra.novedades = Novedades(barra, version)
    if args.segundos:
        QTimer.singleShot(args.segundos * 1000, app.quit)
    try:
        return app.exec()
    finally:
        reemplazo.parar()
        try:
            os.remove(os.path.join(DATOS, "pid.json"))      # ese número puede acabar siendo de otro
        except OSError:
            pass
        desmontar(barra.paneles)


def desmontar(paneles):
    """Al salir, las ventanas de QML antes que la barra: si Python suelta antes la barra, sus enlaces
    la buscan ya borrada y llenan la salida de «Cannot read property 'tema' of null»."""
    for p in paneles:
        p.view.close()
        p.view.setContent(QUrl(), None, None)        # borra también el árbol de QML
        p.view.deleteLater()
    QApplication.sendPostedEvents(None, QEvent.Type.DeferredDelete)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception:
        registrar("la barra se cerró")
        raise
