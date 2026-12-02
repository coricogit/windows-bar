"""El menú Inicio de la barra (qml/Inicio.qml; Funciones → Botón Inicio): lo que ve QML como `inicio`.

Arriba, buscar (escribir lleva al buscador de la barra); los programas anclados a la barra y los
que más abres desde el buscador; los espacios; los archivos recientes de Windows (si los tienes
encendidos en Personalización > Inicio), y abajo los controles y el botón de apagar. La tecla
Windows sigue abriendo el Inicio de Windows; «Todas las aplicaciones» también lo abre.
"""
import os
import subprocess

from PySide6.QtCore import Property, QFileInfo, QObject, Signal, Slot

from . import registro, saltos, win

SIN_CONSOLA = 0x08000000
TIENDA = "shell:AppsFolder\\"
MAX_APPS, MAX_RECIENTES = 18, 5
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

    def __init__(self, barra):
        super().__init__()
        self.barra = barra
        self._apps, self._recientes = [], []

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
        self.cambio.emit()

    apps = Property("QVariantList", lambda self: [{"nombre": a["nombre"], "icono": a.get("icono", "")} for a in self._apps], notify=cambio)
    archivos = Property("QVariantList", lambda self: self._recientes, notify=cambio)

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

    @Slot(str)
    def buscar(self, texto):
        self.barra.cerrar_inicio()
        self.barra.abrir_buscador(texto)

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
