"""El menú Inicio de la barra (qml/Inicio.qml; Funciones → Botón Inicio): lo que ve QML como `inicio`.

Arriba, buscar (escribir lleva al buscador de la barra); los programas anclados a la barra y los
que más abres desde el buscador; los espacios; los archivos recientes de Windows (si los tienes
encendidos en Personalización > Inicio), y abajo los controles y el botón de apagar. La tecla
Windows sigue abriendo el Inicio de Windows; «Todas las aplicaciones» también lo abre.
"""
import ctypes
import os
import subprocess
import time

from PySide6.QtCore import Property, QFileInfo, QObject, QTimer, Signal, Slot

from . import buscador, registro, saltos, win

SIN_CONSOLA = 0x08000000
TIENDA = "shell:AppsFolder\\"
MAX_APPS, MAX_RECIENTES = 12, 4          # 2.3: dos filas de seis y dos de dos, como Inicio de Windows
RECIENTES = os.path.join(os.environ.get("APPDATA", ""), "Microsoft", "Windows", "Recent")


def recientes(carpeta=RECIENTES, n=MAX_RECIENTES):
    """Los últimos archivos que abriste ([{"ruta", "nombre", "hora"}]), por los accesos de Recent; sin carpetas
    ni lo que ya no existe."""
    try:
        entradas = [e for e in os.scandir(carpeta) if e.name.lower().endswith(".lnk") and e.is_file()]
    except OSError:
        return []
    entradas.sort(key=lambda e: e.stat().st_mtime, reverse=True)
    out = []
    for e in entradas[:40]:
        destino = QFileInfo(e.path).symLinkTarget().replace("/", "\\")
        if destino and os.path.isfile(destino):
            out.append({"ruta": destino, "nombre": os.path.basename(destino), "hora": e.stat().st_mtime})
            if len(out) >= n:
                break
    return out


def hace(segundos):
    """«ahora», «hace 5 min», «hace 3 h», «ayer», «hace 4 días» o «hace 2 sem.»."""
    s = max(0, int(segundos))
    if s < 60:
        return "ahora"
    if s < 3600:
        return f"hace {s // 60} min"
    if s < 86400:
        return f"hace {s // 3600} h"
    d = s // 86400
    if d == 1:
        return "ayer"
    return f"hace {d} días" if d < 14 else f"hace {d // 7} sem."


# Las carpetas de siempre, a un clic (2.1): su nombre, su glifo de Segoe Fluent y su carpeta de shell.
CARPETAS = [("descargas", "Descargas", "\uE896", "shell:Downloads"), ("documentos", "Documentos", "\uE8A5", "shell:Personal"),
            ("imagenes", "Imágenes", "\uE91B", "shell:My Pictures"), ("musica", "Música", "\uE8D6", "shell:My Music"),
            ("videos", "Vídeos", "\uE714", "shell:My Video"), ("equipo", "Este equipo", "\uE7F8", "shell:MyComputerFolder")]


def usuario():
    """El nombre de la persona, como lo enseña Windows (el de su cuenta), o el de inicio de sesión."""
    try:
        n = ctypes.c_ulong(256)
        b = ctypes.create_unicode_buffer(256)
        if ctypes.windll.secur32.GetUserNameExW(3, b, ctypes.byref(n)) and b.value.strip():      # NameDisplay
            return b.value.strip()
    except (OSError, AttributeError):
        pass
    return os.environ.get("USERNAME", "")


def elegir_apps(fijos, apps, usos, n=MAX_APPS):
    """Las de arriba: primero las ancladas a la barra; después las que más abres (del buscador)."""
    out, vistos = [], set()
    for f in fijos:
        if f["clave"] not in vistos:
            vistos.add(f["clave"])
            out.append({"tipo": "fijo", **f})
    por_id = {a["id"]: a for a in apps}
    for ident, _ in sorted(usos.items(), key=lambda x: -x[1]):
        a = por_id.get(ident)
        if a and a["nombre"].lower() not in {x["nombre"].lower() for x in out}:
            out.append({"tipo": "app", "id": ident, "nombre": a["nombre"]})
        if len(out) >= n:
            break
    return out[:n]


ENERGIA = {
    "bloquear": lambda: win.user32.LockWorkStation(),
    "suspender": lambda: subprocess.Popen(["rundll32.exe", "powrprof.dll,SetSuspendState", "0,1,0"], creationflags=SIN_CONSOLA),
    "reiniciar": lambda: subprocess.Popen(["shutdown", "/r", "/t", "0"], creationflags=SIN_CONSOLA),
    "apagar": lambda: subprocess.Popen(["shutdown", "/s", "/t", "0"], creationflags=SIN_CONSOLA),
    "salir": lambda: subprocess.Popen(["shutdown", "/l"], creationflags=SIN_CONSOLA),
}


class Inicio(QObject):
    cambio = Signal()

    resultadosCambio = Signal()

    def __init__(self, barra):
        super().__init__()
        self.barra = barra
        self._apps, self._recientes, self._res, self._res_qml = [], [], [], []

    def leer(self):
        b = self.barra
        try:
            elegidas = elegir_apps(b.fijos, b._apps_lista, b.ajustes["lanzados"])
            for a in elegidas:
                nombre = b.almacen.de_fijo(a) if a["tipo"] == "fijo" else b.almacen.de_app(a["id"])
                a["icono"] = b.almacen.url(nombre) if nombre else ""
            self._apps = elegidas
        except Exception:
            registro.fallo("inicio: programas")
        self._recientes = recientes() if saltos.mostrar_recientes() else []
        ahora = time.time()
        for r in self._recientes:            # con el icono de su programa y cuándo se abrió
            r["cuando"] = hace(ahora - r["hora"])
            try:
                nombre = b.almacen.de_archivo(r["ruta"])
                r["icono"] = b.almacen.url(nombre) if nombre else ""
            except Exception:
                r["icono"] = ""
        self._res, self._res_qml = [], []                # cada vez que se abre, sin búsqueda
        self.cambio.emit()
        self.resultadosCambio.emit()

    apps = Property("QVariantList", lambda self: [{"nombre": a["nombre"], "icono": a.get("icono", "")} for a in self._apps], notify=cambio)
    # Omarchy (qml/InicioOmarchy.qml): todos los programas; el icono de cada uno, cuando sale su fila.
    todas_apps = Property("QVariantList", lambda self: sorted(({"id": a["id"], "nombre": a["nombre"]} for a in self.barra._apps_lista),
                                                              key=lambda a: a["nombre"].lower()), notify=cambio)

    @Slot(str, result=str)
    def icono_app(self, ident):
        try:
            nombre = self.barra.almacen.de_app(ident)
            return self.barra.almacen.url(nombre) if nombre else ""
        except Exception:
            return ""

    @Slot(str)
    def abrir_app(self, ident):
        self.barra.cerrar_inicio()
        try:
            os.startfile(TIENDA + ident)
            self.barra._usado({"tipo": "app", "id": ident})
        except OSError:
            registro.fallo("inicio: abrir " + ident)

    archivos = Property("QVariantList", lambda self: self._recientes, notify=cambio)
    espacios = Property("QVariantList", lambda self: [{"nombre": e["nombre"], "n": len(e.get("programas", []))}
                                                      for e in self.barra.ajustes.get("espacios", [])][:4], notify=cambio)
    modoActivo = Property(str, lambda self: self.barra.modos._estado().get("activo", ""), notify=cambio)
    carpetas = Property("QVariantList", lambda self: [{"id": i, "nombre": n, "glifo": g} for i, n, g, _ in CARPETAS], constant=True)
    nombreUsuario = Property(str, lambda self: usuario(), constant=True)

    @Slot(str)
    def abrir_espacio(self, nombre):
        self.barra.cerrar_inicio()
        QTimer.singleShot(40, lambda: self.barra.abrir_espacio(nombre))

    @Slot()
    def guardar_espacio(self):
        self.barra.cerrar_inicio()
        QTimer.singleShot(80, self.barra._pedir_espacio)

    @Slot(str)
    def activar_modo(self, ident):
        self.barra.modos.alternar(ident)
        self.cambio.emit()

    @Slot(str)
    def abrir_carpeta(self, ident):
        ruta = next((r for i, _, _, r in CARPETAS if i == ident), None)
        if ruta:
            try:
                subprocess.Popen(["explorer.exe", ruta], creationflags=SIN_CONSOLA)
            except OSError:
                registro.fallo("inicio: abrir " + ident)
        self.barra.cerrar_inicio()

    @Slot()
    def cuenta(self):
        """Clic en tu nombre: tu cuenta en Configuración."""
        self.barra.cerrar_inicio()
        try:
            os.startfile("ms-settings:yourinfo")
        except OSError:
            registro.fallo("inicio: cuenta")

    @Slot(int)
    def abrir(self, i):
        if not 0 <= i < len(self._apps):
            return
        a = self._apps[i]
        try:
            os.startfile((a.get("ruta") or a.get("exe")) if a["tipo"] == "fijo" else TIENDA + a["id"])
        except OSError:
            registro.fallo("inicio: abrir " + a["nombre"])
        self.barra.cerrar_inicio()

    @Slot(int)
    def abrir_reciente(self, i):
        if 0 <= i < len(self._recientes):
            try:
                os.startfile(self._recientes[i]["ruta"])
            except OSError:
                registro.fallo("inicio: abrir un reciente")
        self.barra.cerrar_inicio()

    # ----- buscar, dentro del propio menú (lo mismo que el buscador de la barra: barra/buscador.py) -----
    resultados = Property("QVariantList", lambda self: self._res_qml, notify=resultadosCambio)
    @Slot(str)
    def buscar(self, texto):
        b = self.barra
        if not texto.strip():
            self._res, self._res_qml = [], []
            self.resultadosCambio.emit()
            return
        ventanas = [{"id": str(i["hwnd"]), "nombre": i["nombre"], "titulo": i["titulo"], "icono": i["icono"]}
                    for i in b._ventanas_info]
        try:
            self._res = buscador.resultados(texto, b._apps_lista, b.ajustes["lanzados"], ventanas, b.ajustes["pomodoro"],
                                            [e["nombre"] for e in b.ajustes["espacios"]])[:8]
        except Exception:
            registro.fallo("inicio: buscar")
            self._res = []
        out = []
        for n, r in enumerate(self._res):
            icono = r.get("icono", "") if r["tipo"] == "ventana" else ""
            if r["tipo"] == "app":
                try:
                    img = b._icono_resultado(r)
                except Exception:
                    img = None
                if img is not None and not img.isNull():
                    b.almacen.poner(f"inicio-{n}", img)
                    icono = b.almacen.url(f"inicio-{n}")
            out.append({"nombre": r["nombre"], "detalle": r.get("detalle", ""), "tipo": r["tipo"], "icono": icono})
        self._res_qml = out
        self.resultadosCambio.emit()

    @Slot(int)
    def usar(self, i):
        """Intro o clic en un resultado: lo mismo que en el buscador de la barra."""
        if not 0 <= i < len(self._res):
            return
        r = self._res[i]
        self.barra.cerrar_inicio()
        try:
            buscador.abrir(r)
            self.barra._usado(r)
        except OSError:
            registro.fallo("inicio: abrir un resultado")

    @Slot()
    def mas(self):
        """«Más ›» de Recomendado: la carpeta de lo reciente, en el Explorador."""
        self.barra.cerrar_inicio()
        try:
            subprocess.Popen(["explorer.exe", "shell:recent"], creationflags=SIN_CONSOLA)
        except OSError:
            registro.fallo("inicio: más recientes")

    @Slot()
    def todas(self):
        """El Inicio de Windows, con todas las aplicaciones."""
        self.barra.cerrar_inicio()
        win.press(0x5B)

    @Slot(str)
    def energia(self, que):
        self.barra.cerrar_inicio()
        hacer = ENERGIA.get(que)
        if hacer:
            try:
                hacer()
            except OSError:
                registro.fallo("inicio: " + que)
