"""El buscador: Alt+Espacio (o clic central en Inicio) y escribir.

Busca en las aplicaciones del menú Inicio (barra/apps.py), en páginas de
Configuración y en los archivos recientes, hace cuentas y convierte unidades.
Lo que no encuentra se puede buscar en los archivos con el Explorador. Todo es
local: no se conecta a nada.
"""
import ast
import ctypes
import math
import operator
import os
import re
import time
import unicodedata
from ctypes import wintypes as w

from PySide6.QtCore import QEasingCurve, QRect, QRectF, Qt, QVariantAnimation
from PySide6.QtGui import QColor, QFont, QFontMetrics, QGuiApplication, QImage, QPainter, QPainterPath, QPen
from PySide6.QtWidgets import QLineEdit, QWidget

from . import atencion, modos, registro, temas, win
from .temas import luz

ANCHO, CABEZA, FILA, MAX, MARGEN = 560, 56, 44, 8, 10
# Una sola rejilla para la cabecera y las filas: la lupa y los iconos en la misma
# columna, lo que se escribe y los nombres empezando en la misma x.
COL_ICONO, LADO, COL_TEXTO = 22, 24, 60
AYUDA = "Buscar aplicaciones, configuración, cuentas…"
RAPIDOS = 78          # la fila de accesos rápidos (Wi-Fi, sonido...), con el campo vacío
NIVELES = 40          # bajo ella, el volumen y el brillo
RECIENTES = 3         # archivos recientes con el campo vacío
CRECER = 160          # ms que tarda el dock en hacerse buscador (y en volver)
HUECO = 10            # lo que separa el buscador ya crecido del dock

# Páginas de Configuración: (nombre, dirección, otras palabras con las que buscarla).
AJUSTES = [
    ("Pantalla", "ms-settings:display", "resolución brillo escala monitor hdr"),
    ("Sonido", "ms-settings:sound", "volumen altavoces micrófono audio"),
    ("Bluetooth y dispositivos", "ms-settings:bluetooth", "auriculares mando emparejar"),
    ("Wi-Fi", "ms-settings:network-wifi", "red inalámbrica internet"),
    ("Red e Internet", "ms-settings:network", "ethernet conexión vpn proxy"),
    ("Fondo de escritorio", "ms-settings:personalization-background", "fondo pantalla wallpaper imagen"),
    ("Colores", "ms-settings:colors", "modo oscuro claro acento tema"),
    ("Barra de tareas", "ms-settings:taskbar", "ocultar automáticamente"),
    ("Aplicaciones instaladas", "ms-settings:appsfeatures", "desinstalar programas"),
    ("Aplicaciones de inicio", "ms-settings:startupapps", "arranque arrancar con windows"),
    ("Aplicaciones predeterminadas", "ms-settings:defaultapps", "navegador abrir con"),
    ("Windows Update", "ms-settings:windowsupdate", "actualizaciones actualizar"),
    ("Energía y batería", "ms-settings:powersleep", "suspender apagar pantalla batería"),
    ("Almacenamiento", "ms-settings:storagesense", "disco espacio liberar"),
    ("Notificaciones", "ms-settings:notifications", "avisos no molestar"),
    ("Ratón", "ms-settings:mousetouchpad", "mouse puntero velocidad"),
    ("Teclado", "ms-settings:typing", "escritura idioma distribución"),
    ("Hora e idioma", "ms-settings:dateandtime", "fecha reloj zona horaria"),
    ("Privacidad y seguridad", "ms-settings:privacy", "permisos cámara ubicación"),
    ("Seguridad de Windows", "windowsdefender:", "antivirus defender firewall"),
    ("Juegos", "ms-settings:gaming-gamebar", "game bar grabación"),
    ("Gráficos", "ms-settings:display-advancedgraphics", "gpu preferencia rendimiento"),
    ("Cuentas", "ms-settings:yourinfo", "usuario inicio de sesión contraseña"),
    ("Accesibilidad", "ms-settings:easeofaccess", "lupa contraste narrador"),
    ("Configuración", "ms-settings:", "ajustes opciones"),
]


def normalizar(texto):
    """Minúsculas y sin tildes: "Música" y "musica" son lo mismo."""
    t = unicodedata.normalize("NFD", texto.lower())
    return "".join(ch for ch in t if unicodedata.category(ch) != "Mn")


def puntuar(consulta, nombre, extra=""):
    """De 0 (nada) a 100 (igual). `consulta` ya normalizada."""
    if not consulta:
        return 0
    n = normalizar(nombre)
    if n == consulta:
        return 100
    if n.startswith(consulta):
        return 90
    palabras = n.replace("-", " ").replace(".", " ").split()
    if any(p.startswith(consulta) for p in palabras):
        return 80
    if len(consulta) >= 2 and "".join(p[0] for p in palabras if p).startswith(consulta):
        return 72                    # iniciales: "vsc" -> Visual Studio Code
    if consulta in n:
        return 60
    if extra and any(p.startswith(consulta) for p in normalizar(extra).split()):
        return 55
    i = 0
    for ch in n:                     # las letras en orden, con huecos
        if i < len(consulta) and ch == consulta[i]:
            i += 1
    return 30 if i == len(consulta) and len(consulta) >= 3 else 0


_OPS = {ast.Add: operator.add, ast.Sub: operator.sub, ast.Mult: operator.mul, ast.Div: operator.truediv,
        ast.FloorDiv: operator.floordiv, ast.Mod: operator.mod, ast.Pow: operator.pow,
        ast.USub: operator.neg, ast.UAdd: operator.pos}
_FUNCIONES = {"sqrt": math.sqrt, "raiz": math.sqrt, "sin": math.sin, "cos": math.cos, "tan": math.tan,
              "log": math.log10, "ln": math.log, "abs": abs, "round": round}
_CONSTANTES = {"pi": math.pi, "e": math.e}


_UNIDADES = {"h": 3600, "hora": 3600, "horas": 3600, "m": 60, "min": 60, "mins": 60, "minuto": 60,
             "minutos": 60, "s": 1, "seg": 1, "segs": 1, "segundo": 1, "segundos": 1}
# El menú de ajustes también con teclado (WCAG 2.1.1): Alt+Espacio y «ajustes».
_PALABRAS_AJUSTES = ("ajustes", "ajustes de la barra", "configurar la barra", "menu de la barra", "temas de la barra")
_PALABRAS_CONCENTRAR = ("concentracion", "concentrarse", "concentrar", "foco", "focus", "no molestar")
_PALABRAS_TEMPORIZADOR = ("temporizador", "timer", "alarma", "cuenta atras", "avisame en", "avisar en")


def duracion(segundos):
    """90 → "1 min 30 s"; 5400 → "1 h 30 min"."""
    h, resto = divmod(int(segundos), 3600)
    m, s = divmod(resto, 60)
    return " ".join(f"{n} {u}" for n, u in ((h, "h"), (m, "min"), (s, "s")) if n) or "0 s"


def temporizador(texto, pomodoro=(25, 5)):
    """{"segundos", "pomodoro"} (y "descanso" en un pomodoro) si `texto` pide un temporizador, o None.
    «temporizador 10» (minutos), «5 min», «1h 30m», «90 s», «alarma 2 horas»; «pomodoro» con los minutos
    de `pomodoro` (trabajo, descanso), o con otros: «pomodoro 50», «pomodoro 50/10», «pomodoro 50 10»."""
    t = normalizar(texto.strip())
    p = re.fullmatch(r"pomodoro(?:\s+(\d{1,3})\s*(?:m|min|minutos)?(?:\s*[/+y,]?\s*(\d{1,2})\s*(?:m|min|minutos)?)?)?", t)
    if p:
        trabajo = int(p.group(1)) if p.group(1) else pomodoro[0]
        descanso = int(p.group(2)) if p.group(2) else pomodoro[1]
        if not (1 <= trabajo <= 180 and 0 <= descanso <= 60):
            return None
        return {"segundos": trabajo * 60, "pomodoro": True, "descanso": descanso * 60}
    palabra = next((p for p in _PALABRAS_TEMPORIZADOR if t.startswith(p)), "")
    resto = t[len(palabra):].strip()
    if palabra and re.fullmatch(r"\d+(?:[.,]\d+)?", resto):
        resto += " min"                          # «temporizador 10»: minutos
    partes = re.findall(r"(\d+(?:[.,]\d+)?)\s*([a-z]+)", resto)
    if not partes or re.sub(r"[\d.,\sa-z]", "", resto) or "".join(n + u for n, u in partes) != resto.replace(" ", ""):
        return None
    total = 0
    for n, u in partes:
        if u not in _UNIDADES:
            return None
        total += float(n.replace(",", ".")) * _UNIDADES[u]
    total = round(total)
    return {"segundos": total, "pomodoro": False} if 0 < total <= 24 * 3600 else None


def calcular(texto):
    """El resultado de una cuenta como "2*(3+4)" o "15% de 80", o None si no lo es."""
    t = texto.strip().lower().replace(",", ".").replace("x", "*").replace("×", "*").replace("÷", "/").replace("^", "**")
    if " de " in t and t.split(" de ")[0].strip().endswith("%"):
        a, b = t.split(" de ", 1)
        t = f"({a.strip()[:-1]})/100*({b})"
    if not any(ch.isdigit() for ch in t) or not any(ch in t for ch in "+-*/%()") and not any(f in t for f in _FUNCIONES):
        return None
    try:
        arbol = ast.parse(t, mode="eval")
    except SyntaxError:
        return None

    def valor(n):
        if isinstance(n, ast.Expression):
            return valor(n.body)
        if isinstance(n, ast.Constant) and isinstance(n.value, (int, float)):
            return n.value
        if isinstance(n, ast.Name) and n.id in _CONSTANTES:
            return _CONSTANTES[n.id]
        if isinstance(n, ast.BinOp) and type(n.op) in _OPS:
            a, b = valor(n.left), valor(n.right)
            if isinstance(n.op, ast.Pow) and abs(b) > 100:
                raise ValueError("demasiado grande")
            return _OPS[type(n.op)](a, b)
        if isinstance(n, ast.UnaryOp) and type(n.op) in _OPS:
            return _OPS[type(n.op)](valor(n.operand))
        if isinstance(n, ast.Call) and isinstance(n.func, ast.Name) and n.func.id in _FUNCIONES and len(n.args) == 1:
            return _FUNCIONES[n.func.id](valor(n.args[0]))
        raise ValueError("no es una cuenta")

    try:
        r = valor(arbol)
    except (ValueError, ZeroDivisionError, OverflowError, TypeError):
        return None
    if isinstance(r, float):
        if math.isnan(r) or math.isinf(r):
            return None
        r = round(r, 10)
        if r.is_integer() and abs(r) < 1e15:
            r = int(r)
    return f"{r:,}".replace(",", " ") if isinstance(r, int) else f"{r:.10g}"


# Unidades: magnitud y cuánto vale una en la unidad base de esa magnitud (metro, gramo, byte, litro, m/s).
# Los datos van de 1024 en 1024, como los cuenta Windows. Las temperaturas, aparte.
_MEDIDAS = {}
for _nombres, _mag, _vale in (
        ("mm milimetro milimetros", "largo", 0.001), ("cm centimetro centimetros", "largo", 0.01),
        ("m metro metros", "largo", 1), ("km kilometro kilometros", "largo", 1000),
        ("in pulgada pulgadas", "largo", 0.0254), ("ft pie pies", "largo", 0.3048),
        ("yd yarda yardas", "largo", 0.9144), ("mi milla millas", "largo", 1609.344),
        ("mg miligramo miligramos", "peso", 0.001), ("g gramo gramos", "peso", 1),
        ("kg kilo kilos kilogramo kilogramos", "peso", 1000), ("t tonelada toneladas", "peso", 1e6),
        ("oz onza onzas", "peso", 28.349523125), ("lb lbs libra libras", "peso", 453.59237),
        ("b byte bytes", "datos", 1), ("kb", "datos", 1024), ("mb", "datos", 1024 ** 2),
        ("gb", "datos", 1024 ** 3), ("tb", "datos", 1024 ** 4),
        ("ml mililitro mililitros", "volumen", 0.001), ("l litro litros", "volumen", 1),
        ("gal galon galones", "volumen", 3.785411784),
        ("km/h kmh", "velocidad", 1 / 3.6), ("m/s", "velocidad", 1), ("mph", "velocidad", 0.44704)):
    for _n in _nombres.split():
        _MEDIDAS[_n] = (_mag, _vale)
_GRADOS = {"c": "c", "°c": "c", "ºc": "c", "celsius": "c", "centigrados": "c",
           "f": "f", "°f": "f", "ºf": "f", "fahrenheit": "f", "k": "k", "kelvin": "k"}
_CONVERTIR = re.compile(r"^\s*(-?\d+(?:[.,]\d+)?)\s*([^\s\d]+(?:\s(?:c|f))?)\s+(?:a|en|to|in|->|→)\s+(\S+(?:\s(?:c|f))?)\s*$")


def _unidad(u):
    u = normalizar(u).replace("grados ", "").replace("grado ", "")
    return u


def numero(r):
    """Un resultado de unas 6 cifras, con espacios entre los miles: 6.21371, 1 048 576."""
    if r == 0:
        return "0"
    dec = max(0, min(10, 5 - math.floor(math.log10(abs(r)))))
    r = round(r, dec)
    if float(r).is_integer() and abs(r) < 1e15:
        return f"{int(r):,}".replace(",", " ")
    texto = f"{r:,.{dec}f}"
    if "." in texto:                             # sin ceros de sobra tras el punto (y solo ahí)
        texto = texto.rstrip("0").rstrip(".")
    return texto.replace(",", " ")


def convertir(texto):
    """«10 km a millas», «100 f en c», «2 gb a mb»: (resultado, unidad), o None si no es una conversión."""
    m = _CONVERTIR.match(texto.lower())
    if not m:
        return None
    n, de, a = float(m.group(1).replace(",", ".")), _unidad(m.group(2)), _unidad(m.group(3))
    if de in _GRADOS and a in _GRADOS:
        de, a = _GRADOS[de], _GRADOS[a]
        kelvin = {"c": n + 273.15, "f": (n - 32) * 5 / 9 + 273.15, "k": n}[de]
        if kelvin < 0:
            return None
        r = {"c": kelvin - 273.15, "f": (kelvin - 273.15) * 9 / 5 + 32, "k": kelvin}[a]
        return numero(r), {"c": "°C", "f": "°F", "k": "K"}[a]
    if de in _MEDIDAS and a in _MEDIDAS and _MEDIDAS[de][0] == _MEDIDAS[a][0] and de != a:
        return numero(n * _MEDIDAS[de][1] / _MEDIDAS[a][1]), m.group(3).strip()
    return None


def recientes(carpeta=None, n=40):
    """Los archivos abiertos hace poco, según Windows: [{"nombre", "ruta"}] (la ruta es el acceso directo
    de la carpeta Reciente: abrirlo abre el archivo), lo último primero. Sin carpetas."""
    carpeta = carpeta or os.path.join(os.environ.get("APPDATA", ""), "Microsoft", "Windows", "Recent")
    try:
        con = [(e.stat().st_mtime, e) for e in os.scandir(carpeta) if e.name.lower().endswith(".lnk") and e.is_file()]
    except OSError:
        return []
    out = []
    for _, e in sorted(con, key=lambda x: -x[0]):
        nombre = e.name[:-4]
        if "." not in nombre:                    # sin extensión: casi siempre una carpeta
            continue
        out.append({"nombre": nombre, "ruta": e.path})
        if len(out) >= n:
            break
    return out


def resultados(texto, apps, usos=None, ventanas=(), pomodoro=(25, 5), espacios=(), archivos=()):
    """Lo que se enseña para `texto`: [{"tipo", "nombre", "detalle", ...}], lo mejor primero.
    `ventanas`: las abiertas, [{"id" (hwnd), "nombre" (el programa), "titulo", "icono"}];
    `espacios`: los nombres de los espacios guardados; `archivos`: los recientes (recientes())."""
    usos = usos or {}
    consulta = normalizar(texto.strip())
    out = []
    tiempo = temporizador(texto, pomodoro)
    hace = "" if tiempo else modos.describir(modos.orden(texto))      # «turbo 30», «juego», «vol 50»...
    orden = {"tipo": "orden", "id": texto.strip(), "nombre": hace, "detalle": "Intro: hacer"} if hace else None
    if orden and " " in orden["id"]:           # con algo detrás («foco 45»), lo primero
        out.append(orden)
    if tiempo:
        if tiempo["pomodoro"]:
            d = tiempo["descanso"] // 60
            nombre = f"Pomodoro: {tiempo['segundos'] // 60} min" + (f" y {d} de descanso" if d else ", sin descanso")
        else:
            nombre = "Temporizador de " + duracion(tiempo["segundos"])
        out.append({"tipo": "temporizador", **tiempo, "detalle": "Intro: empezar", "nombre": nombre})
    if len(consulta) >= 3 and any(p.startswith(consulta) or consulta.startswith(p) for p in _PALABRAS_AJUSTES):
        out.append({"tipo": "ajustes_barra", "nombre": "Ajustes de la barra", "detalle": "Intro: abrir"})
    if consulta and any(p.startswith(consulta) or consulta.startswith(p) for p in _PALABRAS_CONCENTRAR) and len(consulta) >= 3:
        out.append({"tipo": "concentracion", "nombre": "Modo concentración", "detalle": "Intro: activar o quitar"})
    if orden and " " not in orden["id"]:       # una palabra («foco», «juego»): tras la concentración
        out.append(orden)
    for nombre in espacios:                  # «jugar» abre el espacio Jugar; «espacio» los da todos
        p = puntuar(consulta, nombre, "espacio")
        if p >= 50 or (len(consulta) >= 3 and "espacio".startswith(consulta)):
            out.append({"tipo": "espacio", "id": nombre, "nombre": "Espacio: " + nombre, "detalle": "Intro: abrir sus programas"})
    if len(consulta) >= 3 and ("espacio".startswith(consulta) or consulta.startswith("guardar esp")):
        out.append({"tipo": "guardar_espacio", "nombre": "Guardar lo abierto como espacio", "detalle": "Intro: ponerle nombre"})
    cuenta = calcular(texto)
    if cuenta is not None:
        out.append({"tipo": "cuenta", "nombre": "= " + cuenta, "detalle": "Intro: copiar", "valor": cuenta.replace(" ", "")})
    cambio = convertir(texto)
    if cambio is not None:
        out.append({"tipo": "cuenta", "nombre": f"= {cambio[0]} {cambio[1]}", "detalle": "Intro: copiar",
                    "valor": cambio[0].replace(" ", "")})
    if not consulta:
        ultimos = [{"tipo": "reciente", "id": f["ruta"], "nombre": f["nombre"], "detalle": "Abierto hace poco"}
                   for f in archivos[:RECIENTES]]
        usadas = sorted((a for a in apps if usos.get(a["id"])), key=lambda a: -usos[a["id"]])[:MAX - len(ultimos)]
        return [{"tipo": "app", **a, "detalle": "Usada a menudo"} for a in usadas] + ultimos
    puestos = []
    for a in apps:
        p = puntuar(consulta, a["nombre"])
        if p:
            puestos.append((p + min(15, 3 * usos.get(a["id"], 0)), {"tipo": "app", **a, "detalle": "Aplicación"}))
    for v in ventanas:                        # ir a una abierta va antes que abrir otra
        p = max(puntuar(consulta, v["nombre"]), puntuar(consulta, v["titulo"]) - 5)
        if p:
            puestos.append((p + 8, {"tipo": "ventana", "id": v["id"], "icono": v.get("icono", ""),
                                    "nombre": v["titulo"] or v["nombre"], "detalle": "Ventana abierta"}))
    for nombre, uri, extra in AJUSTES:
        p = puntuar(consulta, nombre, extra)
        if p:
            puestos.append((p - 5, {"tipo": "ajuste", "nombre": nombre, "id": uri, "detalle": "Configuración"}))
    for f in archivos:
        p = puntuar(consulta, f["nombre"])
        if p >= 50:                              # solo los que se parecen de verdad
            puestos.append((p - 8, {"tipo": "reciente", "id": f["ruta"], "nombre": f["nombre"], "detalle": "Archivo reciente"}))
    if sum(1 for p, _ in puestos if p >= 50) >= 3:          # con bastantes de verdad, sin las de letras sueltas
        puestos = [x for x in puestos if x[0] >= 50]
    puestos.sort(key=lambda x: (-x[0], len(x[1]["nombre"]), x[1]["nombre"]))
    out = (out + [r for _, r in puestos])[:MAX - 1]
    out.append({"tipo": "archivos", "nombre": f"Buscar «{texto.strip()}» en los archivos", "detalle": "Explorador",
                "id": texto.strip()})
    return out


def abrir(r):
    """Hace lo que toca con un resultado. Devuelve True si hay que cerrar el buscador."""
    if r["tipo"] == "cuenta":
        QGuiApplication.clipboard().setText(r["valor"])
    elif r["tipo"] == "ventana":
        win.activate(int(r["id"]))
    elif r["tipo"] == "app":
        os.startfile("shell:AppsFolder\\" + r["id"])
    elif r["tipo"] in ("ajuste", "reciente"):
        os.startfile(r["id"])
    elif r["tipo"] == "archivos":
        carpeta = os.path.expanduser("~")
        consulta = r["id"].replace("&", " ").replace("%", " ")
        os.startfile(f"search-ms:query={consulta}&crumb=location:{carpeta}")
    return True


class Atajo:
    """Alt+Espacio con RegisterHotKey en una ventana invisible propia: sin ganchos de teclado."""

    def __init__(self, al_pulsar, mods=0x1 | 0x4000, tecla=0x20):        # MOD_ALT | MOD_NOREPEAT, VK_SPACE
        self._al_pulsar, self._mods, self._tecla = al_pulsar, mods, tecla
        self._proc = atencion.WNDPROC(self._wndproc)
        inst = atencion.kernel32.GetModuleHandleW(None)
        wc = atencion.WNDCLASSW(lpfnWndProc=self._proc, hInstance=inst, lpszClassName="BarraTemasBuscador")
        atencion.user32.RegisterClassW(ctypes.byref(wc))
        self.hwnd = atencion.user32.CreateWindowExW(0x80, "BarraTemasBuscador", "", 0x80000000, 0, 0, 0, 0,
                                                    None, None, inst, None)
        self.activo = False

    def poner(self, si):
        """Registra o suelta el atajo (se suelta en modo juego). Devuelve si está puesto."""
        u = atencion.user32
        if si and not self.activo and self.hwnd:
            self.activo = bool(u.RegisterHotKey(w.HWND(self.hwnd), 1, self._mods, self._tecla))
        elif not si and self.activo:
            u.UnregisterHotKey(w.HWND(self.hwnd), 1)
            self.activo = False
        return self.activo

    def _wndproc(self, hwnd, msg, wp, lp):
        if msg == 0x312:             # WM_HOTKEY
            try:
                self._al_pulsar()
            except Exception:
                registro.fallo("buscador: atajo")
            return 0
        return atencion.user32.DefWindowProcW(hwnd, msg, wp, lp)

    def cerrar(self):
        self.poner(False)
        if self.hwnd:
            atencion.user32.DestroyWindow(self.hwnd)
            self.hwnd = None


def junto_al_dock(dock, an, al, lado, pantalla):
    """(x, y) del buscador ya crecido: sale del dock y queda junto a él, del lado de dentro de la pantalla y
    a HUECO px, centrado. No lo tapa: si fuera más estrecho que el dock, este asomaría a los lados.
    `dock` y `pantalla`: (x, y, ancho, alto)."""
    dx, dy, dan, dal = dock
    px, py, pan, pal = pantalla
    if lado in ("izquierda", "derecha"):
        x = dx + dan + HUECO if lado == "izquierda" else dx - HUECO - an
        y = dy + dal / 2 - al / 2
    else:
        x = dx + dan / 2 - an / 2
        y = dy + dal + HUECO if lado == "arriba" else dy - HUECO - al
    x = max(px, min(x, px + pan - an))
    y = max(py, min(y, py + pal - al))
    return round(x), round(y)


def accesos(estado, concentrado):
    """Los accesos rápidos, con su estado. `estado`: el de barra/controles.py. Wi-Fi y Bluetooth quedan
    «pendientes» (ni encendidos ni apagados, y sin hacer nada al pulsarlos) mientras Windows no ha dicho
    cómo están, o mientras se cambian: si no, el primer clic los cambiaría al revés."""
    def radio(ident, glifo, nombre):
        pendiente = not estado.get("radios") or estado.get("ocupado") == ident
        return {"id": ident, "glifo": glifo, "nombre": nombre, "activo": bool(estado.get(ident)) and not pendiente,
                "pendiente": pendiente}
    silencio = bool(estado.get("silencio"))
    return [radio("wifi", "\uE701", "Wi-Fi"), radio("bluetooth", "\uE702", "Bluetooth"),
            {"id": "sonido", "glifo": "\uE74F" if silencio else "\uE767", "nombre": "Sonido", "activo": not silencio},
            {"id": "concentracion", "glifo": "\uE708", "nombre": "Concentración", "activo": bool(concentrado)},
            {"id": "captura", "glifo": "\uE722", "nombre": "Captura", "activo": False, "cierra": True},
            {"id": "ajustes", "glifo": "\uE713", "nombre": "Ajustes", "activo": False, "cierra": True}]


def casilla_rapida(x, n, ancho=ANCHO, margen=12):
    """Qué acceso rápido hay en esa x (de 0 a n - 1), o -1. Se reparten el ancho a partes iguales."""
    if n <= 0 or not margen <= x < ancho - margen:
        return -1
    return min(n - 1, int((x - margen) // ((ancho - 2 * margen) / n)))


def niveles(estado):
    """El volumen y, si la pantalla deja, el brillo: [{"id", "glifo", "nombre", "valor"}] (0-100)."""
    silencio = bool(estado.get("silencio"))
    out = [{"id": "volumen", "glifo": "\uE74F" if silencio else "\uE767", "nombre": "Volumen",
            "valor": int(estado.get("volumen") or 0), "apagado": silencio}]
    if estado.get("conBrillo") and (estado.get("brillo") or 0) >= 0:
        out.append({"id": "brillo", "glifo": "\uE706", "nombre": "Brillo", "valor": int(estado["brillo"])})
    return out


def pista(i, n, ancho=ANCHO, margen=12):
    """Dónde va la raya del deslizador i de n: (x0, x1). Cada uno en su parte del ancho, con su glifo
    delante (30 px) y su número detrás (40 px)."""
    trozo = (ancho - 2 * margen) / max(1, n)
    x = margen + i * trozo
    return x + 36, x + trozo - 46


def nivel_en(x, n, ancho=ANCHO, margen=12):
    """(deslizador, valor de 0 a 100) en esa x, o (-1, 0) si no hay ninguno."""
    if n <= 0 or not margen <= x < ancho - margen:
        return -1, 0
    i = min(n - 1, int((x - margen) // ((ancho - 2 * margen) / n)))
    x0, x1 = pista(i, n, ancho, margen)
    return i, round(max(0.0, min(1.0, (x - x0) / (x1 - x0))) * 100)


def entre(a, b, t):
    """El rectángulo (x, y, ancho, alto) a esa altura del camino de `a` a `b` (t de 0 a 1)."""
    return tuple(round(i + (j - i) * t) for i, j in zip(a, b))


def encajar(img, lado):
    """Quita el borde transparente de `img` y la escala (sin deformar) para que quepa en lado×lado.

    Cada programa trae su icono con un margen distinto; sin esto unos se ven
    grandes, otros pequeños y otros desplazados dentro de su hueco.
    """
    img = img.convertToFormat(QImage.Format.Format_ARGB32)
    an, al, paso = img.width(), img.height(), img.bytesPerLine()
    alfa = bytes(img.constBits())[3::4] if paso == an * 4 else bytes(an * al)
    filas = [y for y in range(al) if max(alfa[y * an:(y + 1) * an]) > 24]
    if filas:
        cols = [x for x in range(an) if max(alfa[x::an]) > 24]
        img = img.copy(cols[0], filas[0], cols[-1] - cols[0] + 1, filas[-1] - filas[0] + 1)
    return img.scaled(lado, lado, Qt.AspectRatioMode.KeepAspectRatio, Qt.TransformationMode.SmoothTransformation)


class Buscador(QWidget):
    def __init__(self, icono, al_usar, al_rapido=None, al_nivel=None):
        """`icono(r)` da la QImage de un resultado (o None); `al_usar(r)` apunta lo que se abre;
        `al_rapido(id)` hace lo de un acceso rápido; `al_nivel(id, valor)` pone el volumen o el brillo."""
        super().__init__(None, Qt.WindowType.Popup | Qt.WindowType.FramelessWindowHint | Qt.WindowType.NoDropShadowWindowHint)
        self.setAttribute(Qt.WidgetAttribute.WA_TranslucentBackground)       # las esquinas redondeadas del tema
        # Crece desde el dock (y vuelve a él al cerrarse con Esc o con el atajo): _t va de 0 (el dock) a 1.
        self._t, self._dock, self._radios, self._fin = 1.0, None, (0, 0), None
        self._anim = QVariantAnimation(self)
        self._anim.setEasingCurve(QEasingCurve.Type.OutCubic)
        self._anim.valueChanged.connect(self._paso)
        self._anim.finished.connect(self._acabado)
        self._icono, self._al_usar, self._al_rapido, self._al_nivel = icono, al_usar, al_rapido, al_nivel
        self.rapidos, self._rap = [], -1          # [{"id", "glifo", "nombre", "activo", "cierra"}]; el elegido con ← →
        self.niveles, self._arrastra = [], -1     # el volumen y el brillo (niveles()); el que se arrastra
        self.archivos = []                        # los recientes (recientes())
        self.apps, self.usos, self.ventanas, self.pomodoro, self.espacios = [], {}, [], (25, 5), []
        self._res, self._sel, self._encima = [], 0, -1
        self._col, self._fuente = {}, "Segoe UI"
        self.cerrado = 0.0
        self._encajados = {}
        self.entrada = QLineEdit(self)
        self.entrada.setFrame(False)
        self.entrada.setPlaceholderText(AYUDA)
        self._listo = True                        # ¿se ve ya el campo? (mientras el dock crece, no)
        self.entrada.textChanged.connect(self._buscar)
        self.entrada.installEventFilter(self)
        self.setMouseTracking(True)

    # ----- abrir y cerrar -----
    def mostrar(self, poner, tema, apps, usos, ventanas=(), pomodoro=(25, 5), texto="", escala=1.0, espacios=(),
                dock=None, animar=True, rapidos=(), niveles=(), archivos=()):
        """`texto`: con qué empieza escrito (el menú abre «pomodoro » para cambiar sus minutos).
        `escala`: el «Tamaño del texto» de Windows; crece todo junto (WCAG 1.4.4).
        `dock`: (x, y, ancho, alto) del dock en la pantalla: el buscador sale de él, con su forma.
        Sin él, o con `poner`, va donde diga `poner(ancho, alto)`."""
        self._anim.stop()
        self._dock = dock
        self.rapidos, self._rap = list(rapidos), -1
        self.niveles, self._arrastra, self.archivos = list(niveles), -1, list(archivos)
        isla = min(tema["radio"], tema["alto"] / 2)
        self._radios = (isla, min(tema["radio"], 18))
        self._t = 0.0 if dock and animar else 1.0
        self.apps, self.usos, self.ventanas, self.pomodoro = apps, usos, list(ventanas), tuple(pomodoro)
        self.espacios = list(espacios)
        self._col, self._fuente = tema["colores"], tema["fuente"]
        self._esc = max(1.0, min(2.0, escala))
        c = self._col
        f = QFont(self._fuente)
        f.setPixelSize(round(17 * self._esc))
        temas.letra_windows(f)
        self.entrada.setFont(f)
        self._listo = None
        self._ver_campo(self._t >= 0.5)
        self._poner = poner
        self.entrada.setText(texto)              # dispara la búsqueda si cambia
        self._buscar(texto)
        self.show()
        if self._t < 1:
            self._anim.setDuration(CRECER)
            self._anim.setStartValue(0.0)
            self._anim.setEndValue(1.0)
            self._anim.start()
        self.raise_()
        atencion.user32.SetForegroundWindow(int(self.winId()))
        self.activateWindow()
        self.entrada.setFocus()

    def poner_apps(self, apps):
        """La lista llegó (o cambió) con el buscador abierto."""
        if apps == self.apps:
            return                               # igual que antes: no mover lo que ya se ha elegido
        self.apps = apps
        if self.isVisible():
            self._buscar(self.entrada.text())

    def hideEvent(self, e):
        self.cerrado = time.monotonic()
        self._anim.stop()
        super().hideEvent(e)

    def cerrar(self, animar=True):
        """Vuelve al dock y se va (sin dock o sin animaciones, se va sin más)."""
        if not (self._dock and animar and self.isVisible()):
            self.hide()
            return
        self._anim.stop()
        self._anim.setDuration(round(CRECER * 0.8))
        self._anim.setStartValue(self._t)
        self._anim.setEndValue(0.0)
        self._anim.start()

    def _paso(self, t):
        self._t = float(t)
        self._colocar()
        self._ver_campo(self._t >= 0.5)          # el campo se ve cuando ya hay sitio para él

    def _ver_campo(self, si):
        """El campo tiene el foco desde el primer momento, para que no se pierda nada de lo que escribes
        mientras el dock crece; hasta la mitad, su texto es transparente y sin la ayuda gris."""
        if si == self._listo:
            return
        self._listo = si
        c = self._col
        color = c.get("texto", "#FFFFFF") if si else "transparent"
        self.entrada.setStyleSheet(f"QLineEdit {{ background: transparent; color: {color}; "
                                   f"selection-background-color: {c.get('acento', '#4CC2FF') if si else 'transparent'}; }}")
        self.entrada.setPlaceholderText(AYUDA if si else "")

    def _acabado(self):
        if self._t <= 0.001:
            self.hide()

    def _colocar(self):
        """El rectángulo de ahora: el del dock, el final o uno entre los dos mientras crece."""
        if self._fin is None:
            return
        r = entre(self._dock, self._fin, self._t) if self._dock and self._t < 1 else self._fin
        self.setGeometry(QRect(*r))
        self.update()

    def _con_rapidos(self):
        return bool(self.rapidos) and not self.entrada.text().strip()

    def _arriba(self):
        """Donde empiezan los resultados: bajo el campo y, si se ven, los accesos rápidos."""
        return CABEZA + (RAPIDOS + (NIVELES if self.niveles else 0) if self._con_rapidos() else 0)

    def _alto(self):
        return self._arriba() + (len(self._res) * FILA + MARGEN if self._res else 0)

    def poner_rapidos(self, rapidos, niveles=None):
        """Su estado ha cambiado (el Wi-Fi tarda un momento en encenderse). Mientras se arrastra un
        deslizador, el suyo manda: lo que llega de Windows va por detrás."""
        cambia = list(rapidos) != self.rapidos
        self.rapidos = list(rapidos)
        if niveles is not None and self._arrastra < 0 and list(niveles) != self.niveles:
            antes = len(self.niveles)
            self.niveles, cambia = list(niveles), True
            if len(self.niveles) != antes and self.isVisible():
                self._buscar(self.entrada.text())       # aparece o se va el brillo: otro alto
        if cambia:
            self.update()

    def _poner_nivel(self, i, valor):
        if not (0 <= i < len(self.niveles)) or self._al_nivel is None:
            return
        valor = max(0, min(100, int(valor)))
        if self.niveles[i]["valor"] == valor:
            return
        self.niveles[i] = {**self.niveles[i], "valor": valor}
        self.update()
        try:
            self._al_nivel(self.niveles[i]["id"], valor)
        except Exception:
            registro.fallo("buscador: poner " + self.niveles[i]["id"])

    def _usar_rapido(self, i):
        if not (0 <= i < len(self.rapidos)) or self._al_rapido is None:
            return
        r = self.rapidos[i]
        if r.get("pendiente"):                   # aún no se sabe cómo está: no cambiarlo a ciegas
            return
        if r.get("cierra"):
            self.hide()
        try:
            self._al_rapido(r["id"])
        except Exception:
            registro.fallo("buscador: acceso rápido " + r["id"])

    def _buscar(self, texto):
        self._res = (resultados(texto, self.apps, self.usos, self.ventanas, self.pomodoro, self.espacios, self.archivos)
                     if (texto.strip() or self.usos or self.archivos) else [])
        if not texto.strip() and not self.apps:
            self._res = [{"tipo": "nada", "nombre": "Leyendo las aplicaciones…", "detalle": ""}]
        self._sel, self._encima, self._rap = 0, -1, -1
        esc = getattr(self, "_esc", 1.0)
        an, al = round(ANCHO * esc), round(self._alto() * esc)
        x, y = self._poner(an, al)
        self._fin = (x, y, an, al)
        self._colocar()
        # QLineEdit deja 2 px por dentro antes del texto.
        self.entrada.setGeometry(round((COL_TEXTO - 2) * esc), 0, round((ANCHO - COL_TEXTO - 16) * esc), round(CABEZA * esc))
        self.update()

    def _usar(self, i):
        if not (0 <= i < len(self._res)) or self._res[i]["tipo"] == "nada":
            return
        r = self._res[i]
        self.hide()
        try:
            abrir(r)
            self._al_usar(r)
        except OSError:
            pass

    # ----- teclado y ratón -----
    def eventFilter(self, obj, e):
        if obj is self.entrada and e.type() == e.Type.KeyPress:
            k = e.key()
            if k == Qt.Key.Key_Escape:
                self.cerrar()
                return True
            # Con el campo vacío, ← → recorren los accesos rápidos y los deslizadores; en un deslizador,
            # RePág y AvPág (o Ctrl+← →) lo mueven (WCAG 2.1.1).
            n = len(self.rapidos) + len(self.niveles)
            deslizador = self._rap - len(self.rapidos) if self._con_rapidos() and self._rap >= len(self.rapidos) else -1
            ctrl = bool(e.modifiers() & Qt.KeyboardModifier.ControlModifier)
            if deslizador >= 0 and (k in (Qt.Key.Key_PageUp, Qt.Key.Key_PageDown)
                                    or ctrl and k in (Qt.Key.Key_Left, Qt.Key.Key_Right)):
                paso = {Qt.Key.Key_PageUp: 10, Qt.Key.Key_PageDown: -10, Qt.Key.Key_Right: 5, Qt.Key.Key_Left: -5}[k]
                self._poner_nivel(deslizador, self.niveles[deslizador]["valor"] + paso)
                return True
            if k in (Qt.Key.Key_Left, Qt.Key.Key_Right) and self._con_rapidos() and n:
                paso = 1 if k == Qt.Key.Key_Right else -1
                self._rap = (self._rap + paso) % n if self._rap >= 0 else (0 if paso > 0 else n - 1)
                self.update()
                return True
            if k in (Qt.Key.Key_Down, Qt.Key.Key_Tab):
                self._rap = -1
                self._mover(1)
                return True
            if k in (Qt.Key.Key_Up, Qt.Key.Key_Backtab):
                self._rap = -1
                self._mover(-1)
                return True
            if k in (Qt.Key.Key_Return, Qt.Key.Key_Enter):
                if self._rap >= len(self.rapidos) and self._con_rapidos():
                    pass                                 # un deslizador: nada que pulsar
                elif self._rap >= 0 and self._con_rapidos():
                    self._usar_rapido(self._rap)
                else:
                    self._usar(self._sel)
                return True
        return super().eventFilter(obj, e)

    def _mover(self, paso):
        if self._res:
            self._sel = (self._sel + paso) % len(self._res)
            self.update()

    def _fila(self, pos):
        y = pos.y() / getattr(self, "_esc", 1.0) - self._arriba()
        i = int(y // FILA) if y >= 0 else -1
        return i if 0 <= i < len(self._res) else -1

    def mouseMoveEvent(self, e):
        if self._arrastra >= 0 and e.buttons() & Qt.MouseButton.LeftButton:
            esc = getattr(self, "_esc", 1.0)
            x0, x1 = pista(self._arrastra, len(self.niveles))
            x = e.position().x() / esc
            self._poner_nivel(self._arrastra, round(max(0.0, min(1.0, (x - x0) / (x1 - x0))) * 100))
            return
        i = self._fila(e.position())
        if i != self._encima:
            self._encima = i
            if i >= 0:
                self._sel = i
            self.update()

    def mousePressEvent(self, e):
        if not self.rect().contains(e.position().toPoint()):
            self.hide()
            return
        esc = getattr(self, "_esc", 1.0)
        y = e.position().y() / esc
        if self._con_rapidos() and CABEZA <= y < CABEZA + RAPIDOS and e.button() == Qt.MouseButton.LeftButton:
            self._usar_rapido(casilla_rapida(e.position().x() / esc, len(self.rapidos)))
            return
        if (self._con_rapidos() and self.niveles and CABEZA + RAPIDOS <= y < CABEZA + RAPIDOS + NIVELES
                and e.button() == Qt.MouseButton.LeftButton):
            i, valor = nivel_en(e.position().x() / esc, len(self.niveles))
            if i >= 0:
                self._arrastra = i
                self._poner_nivel(i, valor)
            return
        i = self._fila(e.position())
        if i >= 0 and e.button() == Qt.MouseButton.LeftButton:
            self._usar(i)

    def mouseReleaseEvent(self, e):
        self._arrastra = -1

    # ----- dibujo -----
    def _encajado(self, r):
        """El icono del resultado sin su margen transparente y escalado a LADO, o None."""
        clave = (r["tipo"], r.get("id") or r["nombre"])
        if clave not in self._encajados:
            img = self._icono(r)
            self._encajados[clave] = encajar(img, LADO) if isinstance(img, QImage) and not img.isNull() else None
        return self._encajados[clave]

    def paintEvent(self, e):
        p = QPainter(self)
        p.setRenderHint(QPainter.RenderHint.Antialiasing)
        c = {k: QColor(v) for k, v in self._col.items() if v}
        # La pieza: el color y la forma del dock, con las esquinas pasando de las suyas a las del buscador.
        fondo = QColor(c.get("isla") if c.get("isla") and c["isla"].alpha() > 128 else c.get("fondo", QColor("#202020")))
        fondo.setAlpha(round(255 * min(1.0, 0.35 + 1.6 * self._t)))      # los iconos del dock se funden al crecer
        r0, r1 = self._radios
        radio = r0 + (r1 - r0) * self._t
        forma = QPainterPath()
        forma.addRoundedRect(QRectF(self.rect()).adjusted(0.5, 0.5, -0.5, -0.5), radio, radio)
        p.fillPath(forma, fondo)
        de, a = c.get("borde", c["acento"]), c["acento"]          # el filo del dock se vuelve el del acento
        p.setPen(QPen(QColor.fromRgbF(*(x + (y - x) * self._t for x, y in zip(de.getRgbF(), a.getRgbF()))), 1))
        p.drawPath(forma)
        p.setClipPath(forma)
        p.setOpacity(max(0.0, (self._t - 0.4) / 0.6))       # lo de dentro aparece al final
        if p.opacity() <= 0:
            p.end()
            return
        esc = getattr(self, "_esc", 1.0)
        p.scale(esc, esc)
        # La lupa, a la izquierda de lo que se escribe.
        lupa = QFont("Segoe Fluent Icons")
        lupa.setPixelSize(16)
        p.setFont(lupa)
        p.setPen(c.get("tenue", c["texto"]))
        p.drawText(QRectF(16, 0, 26, CABEZA), Qt.AlignmentFlag.AlignCenter, "")
        if self._res or self._con_rapidos():
            p.setPen(QPen(c.get("borde", c["acento"])))
            p.drawLine(12, CABEZA - 1, ANCHO - 12, CABEZA - 1)
        f, peq = QFont(self._fuente), QFont(self._fuente)
        f.setPixelSize(14)
        peq.setPixelSize(11)
        temas.letra_windows(f), temas.letra_windows(peq)
        if self._con_rapidos():
            self._pintar_rapidos(p, c, peq)
            if self.niveles:
                self._pintar_niveles(p, c, peq)
        for i, r in enumerate(self._res):
            y = self._arriba() + i * FILA + MARGEN / 2
            caja = QRectF(6, y, ANCHO - 12, FILA - 4)
            if i == self._sel and r["tipo"] != "nada":
                encima = QColor(c.get("encima", c["acento"]))
                p.setPen(Qt.PenStyle.NoPen)
                p.setBrush(encima)
                p.drawRoundedRect(caja, 6, 6)
                p.setBrush(c["acento"])
                p.drawRoundedRect(QRectF(caja.left(), caja.top() + 10, 3, caja.height() - 20), 1.5, 1.5)
            icono = QRectF(COL_ICONO, caja.center().y() - LADO / 2, LADO, LADO)
            img = self._encajado(r)
            if img is not None:
                p.drawImage(QRectF(icono.center().x() - img.width() / 2, icono.center().y() - img.height() / 2,
                                   img.width(), img.height()), img)
            else:
                g = QFont("Segoe Fluent Icons")
                g.setPixelSize(20)
                p.setFont(g)
                p.setPen(c["acento"])
                p.drawText(icono, Qt.AlignmentFlag.AlignCenter,
                           {"temporizador": "", "orden": "", "cuenta": "", "ajuste": "", "archivos": "", "ventana": "", "reciente": ""}.get(r["tipo"], {"concentracion": "", "ajustes_barra": "", "espacio": "", "guardar_espacio": ""}.get(r["tipo"], "")))
            texto = QRectF(COL_TEXTO, caja.top(), caja.right() - 140 - COL_TEXTO, caja.height())
            p.setFont(f)
            p.setPen(c["texto"])
            p.drawText(texto, Qt.AlignmentFlag.AlignVCenter | Qt.AlignmentFlag.AlignLeft,
                       QFontMetrics(f).elidedText(r["nombre"], Qt.TextElideMode.ElideRight, int(texto.width())))
            if r.get("detalle"):
                p.setFont(peq)
                p.setPen(c.get("tenue", c["texto"]))
                p.drawText(QRectF(caja.right() - 130, caja.top(), 118, caja.height()),
                           Qt.AlignmentFlag.AlignVCenter | Qt.AlignmentFlag.AlignRight, r["detalle"])
        p.end()

    def _pintar_niveles(self, p, c, letra):
        """El volumen y el brillo: su glifo, la raya rellena hasta su valor con un tirador, y el número."""
        n, y = len(self.niveles), CABEZA + RAPIDOS
        glifo = QFont("Segoe Fluent Icons")
        glifo.setPixelSize(16)
        for i, r in enumerate(self.niveles):
            x0, x1 = pista(i, n)
            medio = y + NIVELES / 2 - 4
            elegido = self._rap == len(self.rapidos) + i
            tenue = c.get("tenue", c["texto"])
            p.setFont(glifo)
            p.setPen(tenue if r.get("apagado") else c["texto"])
            p.drawText(QRectF(x0 - 32, medio - 13, 26, 26), Qt.AlignmentFlag.AlignCenter, r["glifo"])
            p.setPen(Qt.PenStyle.NoPen)
            p.setBrush(QColor(c.get("encima", c["acento"])))
            p.drawRoundedRect(QRectF(x0, medio - 2, x1 - x0, 4), 2, 2)
            lleno = x0 + (x1 - x0) * r["valor"] / 100
            p.setBrush(tenue if r.get("apagado") else c["acento"])
            p.drawRoundedRect(QRectF(x0, medio - 2, lleno - x0, 4), 2, 2)
            p.setBrush(c["texto"] if elegido else tenue if r.get("apagado") else c["acento"])
            p.drawEllipse(QRectF(lleno - 7, medio - 7, 14, 14))
            if elegido:                              # el elegido con el teclado
                p.setBrush(Qt.BrushStyle.NoBrush)
                p.setPen(QPen(c["texto"], 2))
                p.drawRoundedRect(QRectF(x0 - 36, medio - 15, x1 - x0 + 80, 30), 7, 7)
            p.setFont(letra)
            p.setPen(tenue)
            p.drawText(QRectF(x1 + 8, medio - 10, 34, 20), Qt.AlignmentFlag.AlignVCenter | Qt.AlignmentFlag.AlignRight,
                       f"{r['valor']}")

    def _pintar_rapidos(self, p, c, letra):
        """Una fila de casillas: el glifo y su nombre; encendidas, del color del acento."""
        n = len(self.rapidos)
        ancho = (ANCHO - 24) / n
        glifo = QFont("Segoe Fluent Icons")
        glifo.setPixelSize(18)
        for i, r in enumerate(self.rapidos):
            caja = QRectF(12 + i * ancho + 3, CABEZA + 8, ancho - 6, RAPIDOS - 16)
            acento = c["acento"]
            sobre = QColor("#000000") if luz(acento.getRgbF()[:3]) > 0.18 else QColor("#FFFFFF")
            p.setPen(Qt.PenStyle.NoPen)
            if r.get("activo"):
                p.setBrush(acento)
            else:
                p.setBrush(QColor(c.get("encima", c["acento"])))
            p.drawRoundedRect(caja, 8, 8)
            if i == self._rap:                       # el elegido con el teclado
                p.setBrush(Qt.BrushStyle.NoBrush)
                p.setPen(QPen(c["texto"], 2))
                p.drawRoundedRect(caja.adjusted(1, 1, -1, -1), 7, 7)
            p.setPen(sobre if r.get("activo") else c.get("tenue", c["texto"]) if r.get("pendiente") else c["texto"])
            p.setFont(glifo)
            p.drawText(QRectF(caja.left(), caja.top() + 6, caja.width(), 26), Qt.AlignmentFlag.AlignCenter, r["glifo"])
            p.setFont(letra)
            p.drawText(QRectF(caja.left() + 2, caja.top() + 32, caja.width() - 4, 18), Qt.AlignmentFlag.AlignCenter,
                       QFontMetrics(letra).elidedText(r["nombre"], Qt.TextElideMode.ElideRight, int(caja.width() - 4)))
