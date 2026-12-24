"""El menú de ajustes (qml/Ajustes.qml): la barra en grande arriba, que prueba cada
opción al pasar el ratón o el teclado por ella, y debajo las opciones con su imagen.

Las imágenes y la vista previa salen de un «estudio»: una barra de mentira, fuera de
la pantalla (barra.pyw, preparar_vista), a la que se le ponen los ajustes con el
cambio de cada opción. Así nunca se toca la barra de verdad hasta que se pulsa. Las
miniaturas se guardan en disco por tema, gama y momento, y el estudio se cierra un
rato después de cerrar el menú (ocupa unos 30 MB).

Accesible (WCAG 2.1 AA): todo con teclado (Tab, flechas, Intro/Espacio, Esc), foco
visible, nombres y estados para el lector de pantalla, sin depender solo del color
(lo elegido lleva una marca), y el tamaño del texto de Windows.
"""
import copy
import hashlib
import json
import os
import sys
import threading
import time

from PySide6.QtCore import Property, QCoreApplication, QObject, QRect, QTimer, QUrl, Signal, Slot
from PySide6.QtGui import QColor, QImage, QPainter

from . import registro

ESPERA_MS = 15                   # el estudio ya ha dibujado: grabWindow pinta en el momento
CALMA_S = 0.0                    # con su propio proceso, las miniaturas ya no estorban: sin pausa
RESPIRO_MS = 20                  # un respiro entre miniatura y miniatura
CIERRA_ESTUDIO_MS = 45_000
PLAZO_MS, PLAZO_ARRANQUE_MS = 8_000, 25_000      # sin respuesta en este tiempo: se da por colgado
MAX_MINIATURAS = 400
PROPORCION = 9                   # ancho / alto de una miniatura de barra sin recorte
DESHACER_MS = 6000               # lo que dura el aviso de «Deshacer»
VERSION_MINIATURAS = 7           # al cambiar cómo se hacen, que no valgan las guardadas


def aplicar(ajustes, cambios):
    """Una copia de `ajustes` con `cambios` [[ruta, valor], ...]; la ruta es "a" o "a.b"."""
    out = copy.deepcopy(ajustes)
    for ruta, valor in cambios:
        partes = ruta.split(".")
        d = out
        for p in partes[:-1]:
            d = d.setdefault(p, {})
        d[partes[-1]] = valor
    return out


def clave(cambios, contexto):
    """Nombre de archivo de una miniatura: cambia si cambian la opción o el tema, gama, momento..."""
    return hashlib.sha1(json.dumps([cambios, contexto], sort_keys=True, ensure_ascii=False).encode()).hexdigest()[:20]


def caja_visible(img, paso=2):
    """El rectángulo con algo dibujado (alfa > 20) de una QImage, o None."""
    img = img.convertToFormat(QImage.Format.Format_ARGB32)
    an, al = img.width(), img.height()
    xs = [x for x in range(0, an, paso) if any((img.pixel(x, y) >> 24) > 20 for y in range(0, al, 3))]
    ys = [y for y in range(al) if any((img.pixel(x, y) >> 24) > 20 for x in range(0, an, 6))]
    if not xs or not ys:
        return None
    return QRect(xs[0], ys[0], min(an, xs[-1] + paso) - xs[0], ys[-1] - ys[0] + 1)


def buscar_modulo(raiz, nombre):
    """El Modulo (qml/Modulo.qml) de ese nombre que se ve en la barra, o None."""
    pendientes = [raiz]
    while pendientes:
        it = pendientes.pop()
        if it.property("nombre") == nombre and it.width() > 0 and it.height() > 0 and it.isVisible():
            return it
        pendientes.extend(it.childItems())
    return None


MUESTRA = "_muestra"             # en los cambios de una opción: pintarla con un ejemplo de lo que hace
_MUESTRA = {"filas": None}       # en el estudio: los botones tal como estaban antes de la muestra


def _imagen_marca(barra):
    """Una marca de ejemplo («3» en rojo), como la que pone un programa sobre su icono."""
    nombre = "muestra_marca"
    if barra.almacen.get(nombre) is None:
        img = QImage(32, 32, QImage.Format.Format_ARGB32_Premultiplied)
        img.fill(0)
        p = QPainter(img)
        p.setRenderHint(QPainter.RenderHint.Antialiasing)
        p.setPen(QColor(0, 0, 0, 0))
        p.setBrush(QColor("#E5484D"))
        p.drawEllipse(1, 1, 30, 30)
        p.setPen(QColor("#FFFFFF"))
        f = p.font()
        f.setPixelSize(20)
        f.setBold(True)
        p.setFont(f)
        p.drawText(img.rect(), 0x84, "3")          # centrado
        p.end()
        barra.almacen.poner(nombre, img)
    return barra.almacen.url(nombre)


def poner_filas(barra, panel, filas):
    """En el estudio: los botones, con el color de su icono si Prisma está encendido (como Panel.poner_ventanas),
    y ese color del activo para el filo de la isla."""
    prisma = bool(barra.ajustes.get("prisma"))
    filas = [{**f, "tono": barra.almacen.tono(f.get("icono")) if prisma else ""} for f in filas]
    panel.tareas.poner(filas)
    tono = next((f["tono"] for f in filas if f.get("activa") and f.get("abierta")), "")
    if tono != barra._tono_activo:
        barra._tono_activo = tono
        barra.tonoCambio.emit()


def poner_muestra(barra, panel, si):
    """En el estudio: con `si`, un pomodoro en marcha y, en el primer botón, varias ventanas, progreso
    y una marca, para que al probar un interruptor de Funciones se vea lo que cambia. Sin él, todo
    como estaba (la vista previa de las demás opciones no lleva nada de esto)."""
    barra._estante_ejemplo = bool(si and barra.ajustes.get("estante"))      # el botón del estante, con tres cosas
    barra.estanteCambio.emit()
    if barra.ajustes.get("reloj_vivo") and si:          # Reloj vivo: un aviso de ejemplo dentro de la hora
        barra._aviso_reloj = {"n": 1, "titulo": "Descarga terminada", "detalle": "informe.pdf", "icono": "",
                              "dura": 0, "imagen": "", "acciones": ["Abrir"], "pulsable": True,
                              "color": barra._get_tema()["colores"].get("isla_ok") or "#3DD68C"}
    else:
        barra._aviso_reloj = {}
    barra.avisoRelojCambio.emit()
    if si:
        barra._cuenta = {"fin": time.monotonic() + 0.65 * 1500, "total": 1500, "pomodoro": True, "fase": "trabajo",
                         "hecho": False, "descanso": 300}
        if _MUESTRA["filas"] is None:
            _MUESTRA["filas"] = [dict(f) for f in panel.tareas.filas]
        filas = [dict(f) for f in _MUESTRA["filas"]]
        abiertas = [f for f in filas if f.get("abierta")]
        if abiertas:                     # el progreso y la marca, solo si están encendidos en esta vista previa
            abiertas[0].update(cuenta=max(3, abiertas[0].get("cuenta") or 0),
                               progreso={"estado": "normal", "valor": 60} if barra.ajustes.get("progreso") else None,
                               marca=_imagen_marca(barra) if barra.ajustes.get("marcas") else "")
        poner_filas(barra, panel, filas)
    else:
        barra._cuenta = None
        if _MUESTRA["filas"] is not None:
            poner_filas(barra, panel, _MUESTRA["filas"])
            _MUESTRA["filas"] = None
        else:
            poner_filas(barra, panel, [dict(f) for f in panel.tareas.filas])
    barra.cuentaCambio.emit()


def pintar(barra, panel, pedido, listo):
    """En el proceso del estudio: pone en `barra` los ajustes de `pedido` y, cuando ha
    dibujado, llama a `listo(QImage)` recortada a su módulo («~inicio»: una franja)."""
    barra.ajustes = pedido["ajustes"]
    muestra = bool(barra.ajustes.pop(MUESTRA, False))
    barra.ajustes["posicion"] = "abajo"           # la vista previa, siempre en horizontal
    barra.ajustes["esconder"] = False
    barra.ajustes["animaciones"] = "ninguna"      # que la foto no pille nada a medio animar
    for k, v in pedido.get("extra", {}).items():
        setattr(barra, k, v)
    barra.animarCambio.emit()                     # sin transiciones: la foto sale enseguida
    poner_reales(barra, panel, pedido.get("reales"))
    poner_muestra(barra, panel, muestra)
    omarchy = barra.vista_omarchy = barra.ajustes.get("disposicion") == "omarchy"
    if omarchy:
        filas = [dict(f) for f in panel.tareas.filas]
        panel = barra.panel_omarchy()
        panel.tareas.poner(filas)
        barra._escritorio = (1, 5)
        barra.escritorioCambio.emit()
    panel.view.setGeometry(-6000, -6000, 1920, barra.alto())
    barra._aplicar_tema(barra.ajustes["tema"])
    recorte = pedido.get("recorte", "")

    def foto():
        img = panel.view.grabWindow()
        if recorte:
            m = buscar_modulo(panel.view.rootObject(), recorte.lstrip("~"))
            if m is not None:
                r = m.mapRectToScene(m.boundingRect()).toAlignedRect()
                if recorte.startswith("~"):              # una franja de la barra, desde un poco antes
                    al = img.height()
                    r = QRect(max(0, r.x() - int(al * 1.2)), 0, al * 9, al)
                else:
                    r = r.adjusted(-4, 0, 4, 0)
                img = img.copy(r.intersected(img.rect()))
        elif pedido.get("ajustar") and omarchy:           # va de lado a lado: su principio, que es donde se nota
            img = img.copy(QRect(0, 0, min(img.width(), img.height() * 14), img.height()))
        elif pedido.get("ajustar"):                       # la vista previa: solo lo dibujado
            r = caja_visible(img, paso=4)
            if r is not None:
                img = img.copy(r)
        listo(img)
    QTimer.singleShot(ESPERA_MS, foto)


_REALES = {}                    # en el estudio: lo último puesto, para no rehacerlo en cada foto


def poner_reales(barra, panel, reales):
    """En el estudio: tus programas y tu bandeja en vez de los de ejemplo."""
    if not reales or _REALES.get("ultimo") == reales:
        return
    _REALES["ultimo"] = reales
    _MUESTRA["filas"] = None             # filas nuevas: lo de la muestra anterior ya no vale

    def url(ruta):
        if not ruta:
            return ""
        nombre = "real_" + os.path.basename(ruta)
        if barra.almacen.get(nombre) is None:
            img = QImage(ruta)
            if img.isNull():
                return ""
            barra.almacen.poner(nombre, img)
        return barra.almacen.url(nombre)
    if reales.get("tareas"):
        poner_filas(barra, panel, [{**f, "icono": url(f.get("icono"))} for f in reales["tareas"]])
    if reales.get("bandeja") is not None:
        barra.tray.poner([{**f, "icono": url(f.get("icono"))} for f in reales["bandeja"]])


def servir(barra, panel, entrada=sys.stdin, salida=sys.stdout):
    """El proceso del estudio (barra.pyw --estudio): una petición JSON por línea en la
    entrada; por cada una, la imagen en su archivo y {"n", "ok"} en la salida. Se va al
    cerrarse la entrada. Lo devuelto hay que guardarlo mientras dure."""
    servidor = _Servidor(barra, panel, salida)
    servidor.vigilar(os.getppid())
    llega = _Llegada()
    llega.linea.connect(servidor.recibir)          # métodos de un QObject: se ejecutan en su hilo (el de Qt)
    llega.fin.connect(servidor.acabar)

    def leer():
        for linea in entrada:
            llega.linea.emit(linea)
        llega.fin.emit()
    threading.Thread(target=leer, daemon=True).start()
    return servidor, llega


class _Llegada(QObject):
    linea = Signal(str)
    fin = Signal()


class _Servidor(QObject):
    def __init__(self, barra, panel, salida):
        super().__init__()
        self.barra, self.panel, self.salida = barra, panel, salida
        self.cola, self.ocupado = [], False

    @Slot(str)
    def recibir(self, linea):
        self._ultimo = time.monotonic()
        try:
            self.cola.append(json.loads(linea))
        except ValueError:
            return
        self.siguiente()

    @Slot()
    def acabar(self):
        QCoreApplication.quit()

    def vigilar(self, padre, sin_uso_s=90):
        """Por si la barra se cierra de golpe y no llega el fin de la entrada: si el proceso
        que lo abrió ya no está, o lleva `sin_uso_s` sin pedir nada, se va."""
        import ctypes
        self._ultimo = time.monotonic()
        k = ctypes.windll.kernel32
        k.OpenProcess.restype = ctypes.c_void_p
        h = k.OpenProcess(0x00100000, False, padre)            # SYNCHRONIZE

        def mirar():
            muerto = not h or k.WaitForSingleObject(ctypes.c_void_p(h), 0) == 0
            if muerto or time.monotonic() - self._ultimo > sin_uso_s:
                QCoreApplication.quit()
        self._vigia = QTimer(self, interval=2000, timeout=mirar)
        self._vigia.start()

    def siguiente(self):
        if self.ocupado or not self.cola:
            return
        self.ocupado = True
        p = self.cola.pop(0)

        def listo(img, p=p):
            # PNG sin comprimir: deprisa y con transparencia (el BMP la perdía: salía negro).
            ok = bool(not img.isNull() and img.save(p["archivo"], "PNG", 100))
            self.salida.write(json.dumps({"n": p["n"], "ok": ok}) + "\n")
            self.salida.flush()
            self.ocupado = False
            QTimer.singleShot(0, self.siguiente)
        try:
            pintar(self.barra, self.panel, p, listo)
        except Exception:
            registro.fallo("menú: pintar la vista previa")
            listo(QImage())


class Estudio(QObject):
    """La barra de mentira donde se prueban las opciones, en su propio proceso
    (barra.pyw --estudio): así dibujar nunca congela el menú. `lanzar()` da el
    subprocess.Popen; `base()` da (ajustes, extra) de la barra de verdad."""
    _respuesta = Signal(str)

    def __init__(self, lanzar, base, carpeta):
        super().__init__()
        self._lanzar, self._base, self._carpeta = lanzar, base, carpeta
        self.proc = None
        self._cola, self._ocupado, self._n, self._esperando = [], False, 0, None
        self.tocado = 0.0                           # la última vez que se usó el menú (time.monotonic)
        self._respuesta.connect(self._llega)
        self._cerrar = QTimer(self, singleShot=True, interval=CIERRA_ESTUDIO_MS, timeout=self.cerrar)
        self._plazo = QTimer(self, singleShot=True, interval=8000, timeout=self._atascado)

    def pedir(self, cambios, recorte, listo, urgente=False, etiqueta=""):
        """Pinta con `cambios` y llama a `listo(QImage)`, recortado al módulo `recorte`
        («~inicio»: una franja de la barra a partir de ese módulo)."""
        self._cerrar.stop()
        if urgente:
            self._cola = [c for c in self._cola if not c[0]]        # la vista previa anterior ya no importa
            self._cola.insert(0, (True, cambios, recorte, listo, etiqueta))
        else:
            self._cola.append((False, cambios, recorte, listo, etiqueta))
        if not self._ocupado:
            self._ocupado = True
            QTimer.singleShot(0, self._siguiente)

    def antes(self, prefijo):
        """Lo de esa categoría primero (las miniaturas que se están mirando)."""
        urg = [c for c in self._cola if c[0]]
        resto = [c for c in self._cola if not c[0]]
        self._cola = urg + [c for c in resto if c[4].startswith(prefijo)] + [c for c in resto if not c[4].startswith(prefijo)]

    def vaciar(self):
        self._cola = []

    def soltar_luego(self):
        self._cerrar.start()

    def _vivo(self):
        if self.proc is None or self.proc.poll() is not None:
            self.proc = self._lanzar()
            threading.Thread(target=self._leer, args=(self.proc,), daemon=True).start()
        return self.proc

    def _leer(self, proc):
        try:
            for linea in proc.stdout:
                self._respuesta.emit(linea)
        except (OSError, ValueError):
            pass

    def _siguiente(self):
        if self._esperando is not None:
            return
        if not self._cola:
            self._ocupado = False
            return
        self._ocupado = True
        # Una miniatura (no urgente) mientras estás usando el menú: luego.
        if not self._cola[0][0] and time.monotonic() - self.tocado < CALMA_S:
            QTimer.singleShot(int(CALMA_S * 1000), self._siguiente)
            return
        urgente, cambios, recorte, listo, _ = self._cola.pop(0)
        try:
            base = self._base()
            ajustes, extra = base[0], base[1]
            reales = base[2] if len(base) > 2 else None
            self._n += 1
            # PNG sin comprimir: para ir y volver deprisa, y con la transparencia de la barra.
            archivo = os.path.join(self._carpeta, f"_estudio_{id(self)}_{self._n}.png")
            pedido = {"n": self._n, "ajustes": aplicar(ajustes, cambios), "extra": extra, "recorte": recorte,
                      "archivo": archivo, "ajustar": urgente and not recorte, "reales": reales}
            linea = json.dumps(pedido) + "\n"            # en ASCII: da igual la codificación
        except (ValueError, TypeError):                # un dato que no se puede mandar: esta no
            QTimer.singleShot(0, self._siguiente)
            return
        arranca = self.proc is None or self.proc.poll() is not None
        try:
            proc = self._vivo()
            proc.stdin.write(linea)
            proc.stdin.flush()
        except OSError:                                # el proceso se fue: otro, en un momento
            self.proc = None
            self._cola.insert(0, (urgente, cambios, recorte, listo, ""))
            QTimer.singleShot(500, self._siguiente)
            return
        self._esperando = (self._n, archivo, listo, urgente)
        # Recién abierto tarda más (Python y Qt cargando; tras encender el equipo, mucho más).
        self._plazo.start(PLAZO_ARRANQUE_MS if arranca else PLAZO_MS)

    @Slot(str)
    def _llega(self, linea):
        try:
            r = json.loads(linea)
        except ValueError:
            return
        if self._esperando is None or r.get("n") != self._esperando[0]:
            return
        self._plazo.stop()
        _, archivo, listo, urgente = self._esperando
        self._esperando = None
        img = QImage(archivo) if r.get("ok") else QImage()
        try:
            os.remove(archivo)
        except OSError:
            pass
        if not img.isNull():
            try:
                listo(img)
            except Exception:
                registro.fallo("menú: vista previa")
        siguiente_urgente = bool(self._cola) and self._cola[0][0]
        QTimer.singleShot(0 if siguiente_urgente else RESPIRO_MS, self._siguiente)

    def _atascado(self):
        """No contestó a tiempo: se cierra y la siguiente petición abre otro."""
        self._esperando = None
        self.cerrar()
        QTimer.singleShot(0, self._siguiente)

    def cerrar(self):
        if self.proc is not None:
            try:
                self.proc.stdin.close()
            except (OSError, ValueError):
                pass
            proc = self.proc
            QTimer.singleShot(3000, lambda: proc.poll() is None and proc.kill())
        self.proc = None


class Menu(QObject):
    """Lo que ve qml/Ajustes.qml como `menu`."""
    datosCambio = Signal()
    previaCambio = Signal()
    fondoCambio = Signal()
    miniaturaCambio = Signal(str, str)          # id de la opción, url
    cerrarPedido = Signal()
    pulsado = Signal(object)                    # la opción pulsada (con sus funciones)
    confirmarPedido = Signal(str, str, str)     # id, qué va a pasar, el texto del botón
    deshacerCambio = Signal()
    irPedido = Signal(int)                      # abrir el menú en esa categoría (ir_a)

    def __init__(self, datos, estudio, carpeta, almacen, fabrica=None, estado=None):
        """`datos()` da el menú con funciones de Python (barra.pyw, _datos_menu). `estudio`
        hace la vista previa y `fabrica` las miniaturas: en dos procesos, la vista previa
        nunca espera a que acabe una miniatura. `estado` = (leer, poner): para deshacer,
        una copia de los ajustes y cómo volver a ella."""
        super().__init__()
        self._datos_py, self.estudio, self.carpeta, self.almacen = datos, estudio, carpeta, almacen
        self.fabrica = fabrica or estudio
        self._estado = estado
        self._datos, self._acciones, self._secciones, self._probando = {}, {}, {}, None
        self._previa, self._fondo, self._contexto, self._pendientes = "", "", [], set()
        self._deshacer, self._texto_deshacer = None, ""
        self.fondo_pieza = QColor("#202020")        # el de la barra, para las piezas recortadas
        self._t_deshacer = QTimer(self, singleShot=True, interval=DESHACER_MS, timeout=self.olvidar_deshacer)
        os.makedirs(carpeta, exist_ok=True)

    # ----- datos para QML -----
    def refrescar(self, contexto):
        """`contexto`: lo que cambia todas las miniaturas (tema, gama, momento...)."""
        self._contexto = contexto
        crudo = self._datos_py()
        barra = (crudo.get("colores") or {}).get("barra")
        if barra:
            self.fondo_pieza = QColor(barra)
        self._acciones, self._secciones = {}, {}
        cats = []
        for ci, cat in enumerate(crudo["categorias"]):
            secciones = []
            for si, sec in enumerate(cat["secciones"]):
                ops = []
                for oi, o in enumerate(sec["opciones"]):
                    ident = f"{ci}.{si}.{oi}"
                    self._acciones[ident] = o
                    self._secciones[ident] = sec
                    q = {k: v for k, v in o.items() if k not in OCULTAS}
                    q["id"] = ident
                    q["prueba"] = "cambios" in o
                    q["pegada"] = pegada(o)          # un trozo de la barra: la baldosa, de su color
                    if sec.get("tipo") == "imagenes" and "cambios" in o and not q.get("imagen") \
                            and not o.get("sin_miniatura"):
                        q["imagen"] = self._miniatura(ident, o) or o.get("provisional", "")
                    ops.append(q)
                secciones.append({**{k: v for k, v in sec.items() if k != "opciones"}, "opciones": ops})
            cats.append({**{k: v for k, v in cat.items() if k != "secciones"}, "secciones": secciones})
        rapidos = []
        for ri, o in enumerate(crudo["rapidos"]):
            ident = f"r.{ri}"
            self._acciones[ident] = o
            self._secciones[ident] = {"titulo": "", "tipo": "interruptores"}
            rapidos.append({**{k: v for k, v in o.items() if k != "hacer"}, "id": ident})
        self._datos = {**{k: v for k, v in crudo.items() if k not in ("categorias", "rapidos")},
                       "categorias": cats, "rapidos": rapidos}
        self.datosCambio.emit()

    datos = Property("QVariantMap", lambda self: self._datos, notify=datosCambio)
    previa = Property(str, lambda self: self._previa, notify=previaCambio)
    # Tu fondo de escritorio, tras la vista previa ("" si no se pudo leer).
    fondo = Property(str, lambda self: self._fondo, notify=fondoCambio)
    puedeDeshacer = Property(bool, lambda self: self._deshacer is not None, notify=deshacerCambio)
    textoDeshacer = Property(str, lambda self: self._texto_deshacer, notify=deshacerCambio)

    def poner_fondo(self, img):
        if img is None or img.isNull():
            self._fondo = ""
        else:
            self.almacen.poner("menu_fondo", img)
            self._fondo = self.almacen.url("menu_fondo")
        self.fondoCambio.emit()

    def _miniatura(self, ident, o):
        nombre = clave([o["cambios"], o.get("cambios_miniatura", []), o.get("recorte", ""), o.get("proporcion"),
                        self.fondo_pieza.name() if pegada(o) else "", VERSION_MINIATURAS], self._contexto) + ".png"
        ruta = os.path.join(self.carpeta, nombre)
        if os.path.exists(ruta):
            return QUrl.fromLocalFile(ruta).toString()
        if nombre in self._pendientes:
            return ""
        self._pendientes.add(nombre)

        def listo(img, ruta=ruta, ident=ident, o=o, nombre=nombre):
            self._pendientes.discard(nombre)
            img = self._encuadre(img, o, self.fondo_pieza)
            if not img.isNull() and img.save(ruta):
                self.miniaturaCambio.emit(ident, QUrl.fromLocalFile(ruta).toString() + "?" + str(int(time.time())))
        self.fabrica.pedir(o["cambios"] + o.get("cambios_miniatura", []), o.get("recorte", ""), listo, etiqueta=ident)
        return ""

    @staticmethod
    def _encuadre(img, o, fondo=None):
        """Sin recorte: lo dibujado, y de una barra larga, su principio. Un trozo de la barra
        (un módulo) va sobre el color de la barra: así no queda un recuadro dentro de la baldosa."""
        if pegada(o):
            if fondo is None:
                return img
            if img.height() > 20:                # sin el filo de la barra, arriba y abajo
                img = img.copy(QRect(0, 3, img.width(), img.height() - 6))
            out = QImage(img.size(), QImage.Format.Format_ARGB32)
            out.fill(fondo)
            p = QPainter(out)
            p.drawImage(0, 0, img)
            p.end()
            return out
        if o.get("recorte"):                     # franja: solo quitar lo transparente de arriba y abajo
            r = caja_visible(img)
            return img.copy(QRect(0, r.y(), img.width(), r.height())) if r is not None else img
        r = caja_visible(img)
        if r is None:
            return img
        an = min(r.width(), int(r.height() * (o.get("proporcion") or PROPORCION)))
        return img.copy(QRect(r.x(), r.y(), an, r.height()))

    def limpiar(self):
        """Que la carpeta no crezca sin fin: fuera las más viejas."""
        try:
            fs = sorted((os.path.getmtime(os.path.join(self.carpeta, f)), f) for f in os.listdir(self.carpeta)
                        if os.path.isfile(os.path.join(self.carpeta, f)))
            for _, f in fs[:-MAX_MINIATURAS]:
                os.remove(os.path.join(self.carpeta, f))
        except OSError:
            pass

    # ----- lo que pide QML -----
    @Slot()
    def cerrar(self):
        self.cerrarPedido.emit()

    @Slot(str)
    def pulsar(self, ident):
        o = self._acciones.get(ident)
        if not o or not o.get("hacer"):
            return
        if o.get("confirmar"):                   # lo que no se puede ver antes: se pregunta
            texto, boton = o["confirmar"]
            self.confirmarPedido.emit(ident, texto, boton)
            return
        self._hacer(ident, o)

    @Slot(str)
    def confirmar(self, ident):
        o = self._acciones.get(ident)
        if o and o.get("hacer"):
            self._hacer(ident, o)

    def _hacer(self, ident, o):
        self._probando = None
        antes = self._estado[0]() if self._estado else None
        o["hacer"]()
        if antes is not None and not o.get("cierra"):
            if self._estado[0]() != antes:
                self._recordar(antes, texto_cambio(o, self._secciones.get(ident, {})))
        self.pulsado.emit(o)

    def _recordar(self, antes, texto):
        self._deshacer, self._texto_deshacer = antes, texto
        self._t_deshacer.start()
        self.deshacerCambio.emit()

    @Slot()
    def deshacer(self):
        """Vuelve a como estaba antes del último cambio."""
        if self._deshacer is None or not self._estado:
            return
        antes, self._deshacer = self._deshacer, None
        self._texto_deshacer = ""
        self._t_deshacer.stop()
        self.deshacerCambio.emit()
        self._estado[1](antes)
        self.pulsado.emit({})

    @Slot()
    def olvidar_deshacer(self):
        if self._deshacer is not None:
            self._deshacer, self._texto_deshacer = None, ""
            self.deshacerCambio.emit()

    def ir_a(self, titulo):
        """Que el menú pase a la categoría con ese título (los espacios desde el clic derecho en Inicio)."""
        for ci, cat in enumerate(self._datos.get("categorias", [])):
            if cat.get("titulo") == titulo:
                self.irPedido.emit(ci)
                return

    @Slot(int)
    def categoria(self, ci):
        """Se está mirando esa categoría: sus miniaturas, primero."""
        self.fabrica.antes(f"{ci}.")

    @Slot(str)
    def probar(self, ident):
        """Pasar el ratón o el foco por una opción: la vista previa con ella."""
        o = self._acciones.get(ident)
        if not o or "cambios" not in o or ident == self._probando:
            return
        self._probando = ident
        self.estudio.pedir(o["cambios"], "", self._poner_previa, urgente=True)

    @Slot()
    def dejar(self):
        """Ya no hay opción a prueba: la vista previa con lo que hay."""
        if self._probando is None and self._previa:
            return
        self._probando = None
        self.estudio.pedir([], "", self._poner_previa, urgente=True)

    def _poner_previa(self, img):
        self.almacen.poner("menu_previa", img)             # ya viene recortada del estudio
        self._previa = self.almacen.url("menu_previa")
        self.previaCambio.emit()


# Lo de cada opción que se queda en Python (funciones, o lo que QML no necesita).
OCULTAS = ("hacer", "cambios", "recorte", "cambios_miniatura", "confirmar", "provisional", "proporcion")


def pegada(o):
    """¿La miniatura es un trozo de la barra (un módulo), y no la barra o una franja?"""
    r = o.get("recorte") or ""
    return bool(r) and not r.startswith("~")


def texto_cambio(o, seccion):
    """Lo que dice el aviso de «Deshacer»: «Posición: Izquierda», «Agrupar ventanas: sí»."""
    texto = o.get("texto", "")
    tipo = seccion.get("tipo")
    if tipo == "interruptores":
        return texto + (": no" if o.get("marcado") else ": sí")      # `marcado` es el de antes de pulsar
    if tipo == "botones" or not seccion.get("titulo"):
        return texto
    return f"{seccion['titulo']}: {texto}"
