"""Modos, Turbo, la alerta de temperatura y el día de hoy: lo de Núcleo Bar (Omarchy) en Windows.

- Modos de un clic: Foco (pomodoro, concentración y plan Equilibrado), Juego (Turbo y la pantalla
  despierta), Llamada (concentración y la pantalla despierta) y Relax (Equilibrado y el tema de noche
  de la barra), más hasta 8 propios. Cada modo deshace al salir solo lo que encendió él.
- Modos automáticos: Juego con un juego abierto (Steam, Epic, Riot, Xbox, GOG, Minecraft...), Llamada
  cuando una app de llamadas usa el micrófono (nunca le quita el silencio), Relax de 22:00 a 06:00.
  Cambiar de modo a mano manda hasta que acabe lo que lo disparó.
- Turbo: el plan de energía de máximo rendimiento durante 15, 30 o 60 minutos o hasta quitarlo; al
  acabar vuelve el que tenías, también si la barra se reinició entre medias.
- Alerta de temperatura: la GPU (NVIDIA, con nvidia-smi) en el umbral o más durante 3 minutos.
- Hoy: pomodoros hechos, tiempo en foco y tiempo en cada modo (`hoy.json`).

Windows no deja poner «No molestar» ni la luz nocturna desde fuera: «No molestar» es la concentración
de la barra (la isla solo avisa de lo importante) y la calidez, su tema de noche.

Lo de arriba de `Modos` es lógica pura, con pruebas en tests/test_barra.py.
"""
import ctypes
import json
import os
import re
import subprocess
import threading
import time
from ctypes import wintypes as w

from . import registro

BASE = ("foco", "juego", "llamada", "relax")
NOMBRES = {"": "Estándar", "foco": "Foco", "juego": "Juego", "llamada": "Llamada", "relax": "Relax"}
GLIFOS = {"": "\uE80F", "foco": "\uE916", "juego": "\uE7FC", "llamada": "\uE717", "relax": "\uE708"}
# Para los modos propios (Segoe Fluent Icons): estrella, auriculares, código, libro, corazón, sol, café, bandera.
GLIFOS_PROPIOS = ("\uE734", "\uE7F6", "\uE943", "\uE82D", "\uEB51", "\uE706", "\uEC32", "\uE7C1")
PERFILES = ("rendimiento", "equilibrado", "ahorro")
NOMBRE_PERFIL = {"rendimiento": "Máximo rendimiento", "equilibrado": "Equilibrado", "ahorro": "Ahorro de energía"}
DURACIONES = (15, 30, 60, 0)          # minutos de Turbo; 0 = hasta quitarlo
UMBRALES = (80, 85, 90, 0)            # °C de la GPU; 0 = sin alerta
MAX_PROPIOS = 8
HORA_RELAX, FIN_RELAX = 22, 6
ALERTA_SEGUNDOS = 180
CARGA_CPU, CARGA_GPU = 85, 90         # % a partir del que sale la etiqueta de carga junto al reloj

JUEGOS = re.compile(r"\\steamapps\\common\\|\\epic games\\|\\riot games\\|\\xboxgames\\|\\gog galaxy\\games\\"
                    r"|\\ubisoft game launcher\\games\\|\\ea games\\|\\minecraft", re.I)
# Los lanzadores no son juegos, aunque vivan en la misma carpeta (Epic Games\Launcher, Riot Games\Riot Client...).
# En League of Legends, el cliente (el lobby) está en su carpeta y la partida en League of Legends\Game.
LANZADORES = re.compile(r"\\epic games\\launcher\\|\\riot games\\riot client\\|\\minecraft launcher\\"
                        r"|\\league of legends\\(?!game\\)", re.I)
LLAMADAS = re.compile(r"discord|zoom|teams|slack|signal|telegram|skype|whatsapp|webex|element"
                      r"|chrome|msedge|firefox|brave|opera|vivaldi|zen", re.I)

DEFECTO = {"activo": "", "fuente": "", "propios": [], "auto": {"juego": True, "llamada": True, "relax": False},
           "turbo": {"minutos": 60, "hasta": 0.0, "on": False, "previo": "", "lapso": 0},
           "temperatura": 85}


# ---------- ajustes ----------

def normalizar(guardado):
    """Los ajustes de modos completos y con valores válidos."""
    g = guardado if isinstance(guardado, dict) else {}
    auto = g.get("auto") if isinstance(g.get("auto"), dict) else {}
    t = g.get("turbo") if isinstance(g.get("turbo"), dict) else {}
    propios = [m for m in (limpiar_modo(d) for d in (g.get("propios") or [])[:MAX_PROPIOS]) if m]
    activo = g.get("activo") if isinstance(g.get("activo"), str) else ""
    if activo and activo not in BASE and not any(m["id"] == activo for m in propios):
        activo = ""
    fuente = g.get("fuente") if g.get("fuente") in BASE and g.get("fuente") == activo else ""
    return {"activo": activo, "fuente": fuente, "propios": propios,
            "auto": {k: bool(auto.get(k, v)) for k, v in DEFECTO["auto"].items()},
            "turbo": {"minutos": t.get("minutos") if t.get("minutos") in DURACIONES else 60,
                      "hasta": float(t.get("hasta") or 0), "on": bool(t.get("on")),
                      "previo": t.get("previo") if t.get("previo") in PERFILES else "",
                      "lapso": max(0, int(t.get("lapso") or 0))},
            "temperatura": g.get("temperatura") if g.get("temperatura") in UMBRALES else 85}


def limpiar_modo(d, ahora=None):
    """Un modo propio válido, o None: {"id", "nombre", "glifo", "perfil", "no_molestar", "despierto", "tema"}."""
    if not isinstance(d, dict):
        return None
    nombre = re.sub(r"[\r\n\t]", " ", str(d.get("nombre") or "")).strip()[:24]
    if not nombre:
        return None
    ident = str(d.get("id") or "")
    if not ident.startswith("propio:"):
        ident = "propio:" + format(int((ahora or time.time()) * 1000), "x")
    return {"id": ident[:40], "nombre": nombre,
            "glifo": d.get("glifo") if d.get("glifo") in GLIFOS_PROPIOS else GLIFOS_PROPIOS[0],
            "perfil": d.get("perfil") if d.get("perfil") in PERFILES else "",
            "no_molestar": d.get("no_molestar") is True,
            "despierto": d.get("despierto") is True,
            "tema": str(d.get("tema") or "")[:40]}


def guardar_modo(propios, d, ahora=None):
    """La lista con el modo añadido o cambiado (por su id), o None si no vale o ya hay 8."""
    m = limpiar_modo(d, ahora)
    if not m:
        return None
    if any(p["id"] == m["id"] for p in propios):
        return [m if p["id"] == m["id"] else p for p in propios]
    if len(propios) >= MAX_PROPIOS:
        return None
    return propios + [m]


# ---------- modos automáticos ----------

def hay_juego(rutas):
    for r in rutas:
        r = (r or "").replace("/", "\\")
        if JUEGOS.search(r) and not LANZADORES.search(r):
            return True
    return False


def hay_llamada(exes):
    return any(LLAMADAS.search(os.path.basename(e or "")) for e in exes)


def es_hora_relax(hora):
    return hora >= HORA_RELAX or hora < FIN_RELAX


def decidir_auto(auto, juego, llamada, relax, activo, fuente, suprimido):
    """Lo que toca con los disparadores de ahora, como _evalAutoModes en Núcleo Bar.

    `fuente`: el modo que puso una regla automática; `suprimido`: una regla que cambiaste a mano, que
    calla hasta que acabe lo que la disparó. Devuelve (modo a poner o None para no tocar nada,
    fuente, suprimido)."""
    quiero = ("juego" if auto.get("juego") and juego else "llamada" if auto.get("llamada") and llamada
              else "relax" if auto.get("relax") and relax else "")
    if suprimido and suprimido != quiero:
        suprimido = ""
    if fuente and activo != fuente:          # lo cambiaste a mano: se respeta
        suprimido, fuente = fuente, ""
    # Solo un modo que se quiere de verdad: con "" (nada) y sin regla suprimida, también se igualarían.
    if quiero and quiero in (fuente, suprimido):
        return None, fuente, suprimido
    if not quiero:
        if fuente and activo == fuente:
            return "", "", suprimido
        return None, "", suprimido
    if activo in ("", fuente):
        return quiero, quiero, suprimido
    return None, fuente, suprimido


# ---------- Turbo ----------

def turbo_queda(turbo, ahora):
    """Segundos que le quedan; None si no tiene límite o no está puesto."""
    if not turbo["on"] or not turbo["hasta"]:
        return None
    return max(0, round(turbo["hasta"] - ahora))


# ---------- hoy ----------

def hoy_vacio(dia):
    return {"dia": dia, "pomodoros": 0, "foco": 0, "modos": {}}


def leer_hoy(datos, dia):
    d = datos if isinstance(datos, dict) else {}
    if d.get("dia") != dia:
        return hoy_vacio(dia)
    modos = d.get("modos") if isinstance(d.get("modos"), dict) else {}
    return {"dia": dia, "pomodoros": max(0, int(d.get("pomodoros") or 0)), "foco": max(0, int(d.get("foco") or 0)),
            "modos": {str(k)[:40]: max(0, int(v)) for k, v in modos.items() if isinstance(v, (int, float))}}


def duracion(s):
    s = max(0, int(s))
    h, m = divmod(s // 60, 60)
    return f"{h} h {m:02d} min" if h else f"{m} min"


# ---------- la paleta de órdenes (pestaña Buscar) ----------

def orden(texto):
    """Lo que pide una orden escrita, o None: {"modo": id} · {"turbo": minutos | -1 (quitar)} ·
    {"volumen": n} · {"foco": minutos} · {"temporizador": minutos} · {"parar": True}."""
    t = (texto or "").strip().lower()
    if not t:
        return None
    for ident, nombre in NOMBRES.items():
        if t in (nombre.lower(), "modo " + nombre.lower()) or (ident and t == ident):
            return {"modo": ident}
    if t in ("normal", "ninguno", "sin modo"):
        return {"modo": ""}
    m = re.fullmatch(r"turbo(?:\s+(\d{1,3}|off|no|quitar|parar))?", t)
    if m:
        v = m.group(1)
        return {"turbo": -1 if v in ("off", "no", "quitar", "parar") else int(v) if v else 60}
    m = re.fullmatch(r"(?:vol|volumen)\s+(\d{1,3})", t)
    if m:
        return {"volumen": max(0, min(100, int(m.group(1))))}
    m = re.fullmatch(r"(?:foco|focus|pomodoro)(?:\s+(\d{1,3}))?", t)
    if m:
        return {"foco": int(m.group(1)) if m.group(1) else 0}
    m = re.fullmatch(r"(\d{1,3})\s*(?:m|min|minutos?)", t)
    if m:
        return {"temporizador": int(m.group(1))}
    if t in ("parar", "stop"):
        return {"parar": True}
    return None


def describir(o):
    """Lo que hará una orden (orden()), dicho para el buscador, o "" si el buscador ya la enseña por su
    cuenta (los temporizadores: buscador.temporizador)."""
    if o is None or "temporizador" in o:
        return ""
    if "modo" in o:
        return "Modo " + NOMBRES.get(o["modo"], o["modo"]) if o["modo"] else "Volver al modo estándar"
    if "turbo" in o:
        return "Quitar Turbo" if o["turbo"] < 0 else f"Turbo {o['turbo']} min" if o["turbo"] else "Turbo"
    if "volumen" in o:
        return f"Volumen al {o['volumen']} %"
    if "foco" in o:
        return f"Foco: pomodoro de {o['foco']} min" if o["foco"] else "Foco: pomodoro"
    if o.get("parar"):
        return "Parar el temporizador"
    return ""


# ---------- Windows: plan de energía, pantalla despierta, temperatura ----------

class GUID(ctypes.Structure):
    _fields_ = [("a", w.DWORD), ("b", w.WORD), ("c", w.WORD), ("d", ctypes.c_ubyte * 8)]

    @classmethod
    def de(cls, texto):
        import uuid
        u = uuid.UUID(texto)
        g = cls()
        ctypes.memmove(ctypes.byref(g), u.bytes_le, 16)
        return g

    def texto(self):
        import uuid
        return str(uuid.UUID(bytes_le=bytes(memoryview(self))))


# Planes clásicos y, en Windows 10/11 con el plan Equilibrado, el «Modo de energía» de Configuración.
PLANES = {"rendimiento": "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c", "equilibrado": "381b4222-f694-41f0-9685-ff5bb260df2e",
          "ahorro": "a1841308-3541-4fab-bc81-f71556f20b4a"}
MODOS_ENERGIA = {"rendimiento": "ded574b5-45a0-4f42-8737-46345c09c238", "equilibrado": "00000000-0000-0000-0000-000000000000",
                 "ahorro": "961cc777-2547-4f9d-8174-7d86181b8a7a"}


def _powrprof():
    try:
        return ctypes.WinDLL("powrprof")
    except OSError:
        return None


def perfil():
    """El perfil de energía de ahora: "rendimiento", "equilibrado", "ahorro" o "" (uno propio)."""
    p = _powrprof()
    if p is None:
        return ""
    puntero = ctypes.POINTER(GUID)()
    if p.PowerGetActiveScheme(None, ctypes.byref(puntero)) != 0:
        return ""
    try:
        plan = puntero.contents.texto()
    finally:
        ctypes.windll.kernel32.LocalFree(puntero)
    if plan == PLANES["equilibrado"]:
        g = GUID()
        try:
            if p.PowerGetEffectiveOverlayScheme(ctypes.byref(g)) == 0:
                return next((k for k, v in MODOS_ENERGIA.items() if v == g.texto()), "equilibrado")
        except AttributeError:
            pass
        return "equilibrado"
    return next((k for k, v in PLANES.items() if v == plan), "")


def poner_perfil(cual):
    """Pone el perfil: con el plan Equilibrado, su modo de energía (como Configuración); si no, el plan."""
    p = _powrprof()
    if p is None or cual not in PERFILES:
        return False
    puntero = ctypes.POINTER(GUID)()
    plan = ""
    if p.PowerGetActiveScheme(None, ctypes.byref(puntero)) == 0:
        try:
            plan = puntero.contents.texto()
        finally:
            ctypes.windll.kernel32.LocalFree(puntero)
    if plan == PLANES["equilibrado"]:
        try:
            if p.PowerSetActiveOverlayScheme(GUID.de(MODOS_ENERGIA[cual])) == 0:
                return True
        except AttributeError:
            pass
    return p.PowerSetActiveScheme(None, ctypes.byref(GUID.de(PLANES[cual]))) == 0


def despierto(si):
    """Que la pantalla no se apague ni el equipo se suspenda (mientras la barra siga abierta)."""
    ES_CONTINUOUS, ES_SYSTEM, ES_DISPLAY = 0x80000000, 0x00000001, 0x00000002
    ctypes.windll.kernel32.SetThreadExecutionState(ES_CONTINUOUS | ((ES_SYSTEM | ES_DISPLAY) if si else 0))


def temperatura_gpu():
    """°C de la GPU NVIDIA más caliente, o None (sin NVIDIA o sin nvidia-smi)."""
    exe = os.path.join(os.environ.get("SystemRoot", r"C:\Windows"), "System32", "nvidia-smi.exe")
    if not os.path.exists(exe):
        return None
    try:
        r = subprocess.run([exe, "--query-gpu=temperature.gpu", "--format=csv,noheader,nounits"],
                           capture_output=True, text=True, timeout=5, creationflags=0x08000000)
        valores = [int(x) for x in r.stdout.split() if x.strip().isdigit()]
        return max(valores) if valores else None
    except (OSError, subprocess.SubprocessError, ValueError):
        return None


def raton():
    """El Dareu A950 visto por la app Dareu Mouse: {"bateria", "cargando", "horas", "hace"} o None."""
    ruta = os.path.join(os.environ.get("LOCALAPPDATA", ""), "DareuMouse", "battery.json")
    try:
        with open(ruta, encoding="utf-8") as f:
            muestras = json.load(f).get("samples") or []
    except (OSError, ValueError, AttributeError):
        return None
    muestras = [s for s in muestras if isinstance(s, list) and len(s) == 3]
    if not muestras:
        return None
    t, pct, cargando = muestras[-1]
    return {"bateria": int(pct), "cargando": bool(cargando), "horas": _pronostico(muestras), "hace": time.time() - t}


def _pronostico(muestras):
    """Horas que le quedan al ritmo desde la última carga (las mismas reglas que Dareu Mouse), o -1."""
    if muestras[-1][2]:
        return -1
    tramo = []
    for s in reversed(muestras):
        if s[2] or (tramo and s[1] < tramo[-1][1]):
            break
        tramo.append(s)
    tramo.reverse()
    lapso, baja = tramo[-1][0] - tramo[0][0], tramo[0][1] - tramo[-1][1]
    if lapso < 3 * 3600 or baja < 3:
        return -1
    return round(tramo[-1][1] / (baja / (lapso / 3600)), 1)


# ---------- lo que ve QML como `modos` ----------

try:
    from PySide6.QtCore import Property, QObject, QTimer, Signal, Slot
except ImportError:          # las pruebas de la lógica no necesitan Qt
    QObject = object


if QObject is not object:
    class Modos(QObject):
        cambio = Signal()
        _temp = Signal(object)          # desde el hilo de nvidia-smi

        def __init__(self, barra, ruta_hoy):
            super().__init__()
            self.barra = barra
            self.a = normalizar(barra.ajustes.get("modos"))
            self._ruta_hoy = ruta_hoy
            self._hoy = leer_hoy(self._leer_json(ruta_hoy), time.strftime("%Y-%m-%d"))
            self._suyo = {}                 # lo que encendió el modo activo, para deshacerlo al salir
            self._antes_ahorro = ""         # el perfil de antes de pulsar Ahorro en los ajustes rápidos
            self._fuente = self._suprimido = ""
            self._perfil = ""
            self._gpu_temp, self._caliente_desde, self._avisado_temp = None, 0.0, False
            self._carga_desde, self._etiquetas = {}, []
            self._desde = time.time()
            self._temp.connect(self._poner_temp)
            self._t = QTimer(self, interval=3000, timeout=self._vuelta)
            self._t_turbo = QTimer(self, interval=1000, timeout=self._tic_turbo)
            self._t_temp = QTimer(self, interval=60_000, timeout=self._medir_temp)
            self._vueltas = 0

        def arrancar(self):
            self._perfil = perfil()
            t = self.a["turbo"]
            if t["on"]:
                if t["hasta"] and t["hasta"] <= time.time():
                    self.turbo(False)               # acabó con la barra cerrada: vuelve el plan de antes
                else:
                    self._t_turbo.start()
            # Un modo que estaba puesto al cerrar se vuelve a poner (sin avisar); si lo puso una regla
            # automática, sigue siendo suyo y se quita solo cuando acabe lo que lo disparó.
            activo, fuente, self.a["activo"] = self.a["activo"], self.a["fuente"], ""
            if activo:
                self.aplicar(activo, True)
                self._fuente = fuente
            self._t.start()
            self._t_temp.start()
            self._medir_temp()

        def parar(self):
            """Al cerrar la barra: la pantalla vuelve a poder apagarse; lo demás se queda como está."""
            self._contar_modo()
            despierto(False)

        # ----- estado para QML -----
        def _estado(self):
            t = self.a["turbo"]
            queda = turbo_queda(t, time.time())
            self._contar_modo(guardar=False)
            return {"activo": self.a["activo"], "nombre": self.nombre(self.a["activo"]), "glifo": self.glifo(self.a["activo"]),
                    "propios": self.a["propios"], "auto": self.a["auto"], "fuente": self._fuente,
                    "turbo": t["on"], "turboMinutos": t["minutos"], "turboQueda": -1 if queda is None else queda,
                    "turboParte": (queda / t["lapso"]) if queda is not None and t["lapso"] else 1.0,
                    "perfil": self._perfil, "nombrePerfil": NOMBRE_PERFIL.get(self._perfil, "Plan propio"),
                    "temperatura": self.a["temperatura"], "gpuTemp": -1 if self._gpu_temp is None else self._gpu_temp,
                    "hoy": {**self._hoy, "focoTexto": duracion(self._hoy["foco"]),
                            "lista": sorted(([self.nombre(k), duracion(v)] for k, v in self._hoy["modos"].items() if v >= 60),
                                            key=lambda x: x[0])},
                    "glifosPropios": list(GLIFOS_PROPIOS), "duraciones": list(DURACIONES), "umbrales": list(UMBRALES),
                    "temas": [[k, t2.get("nombre", k)] for k, t2 in self.barra.temas.items()]}

        estado = Property("QVariantMap", _estado, notify=cambio)
        etiquetas = Property("QVariantList", lambda self: self._etiquetas, notify=cambio)

        def nombre(self, ident):
            if ident in NOMBRES:
                return NOMBRES[ident]
            m = self._propio(ident)
            return m["nombre"] if m else NOMBRES[""]

        def glifo(self, ident):
            if ident in GLIFOS:
                return GLIFOS[ident]
            m = self._propio(ident)
            return m["glifo"] if m else GLIFOS[""]

        def _propio(self, ident):
            return next((m for m in self.a["propios"] if m["id"] == ident), None)

        @property
        def tema(self):
            """El tema que pide el modo activo, o ""."""
            ident = self.a["activo"]
            if ident == "relax":
                return self.barra.ajustes.get("tema_noche", "")
            m = self._propio(ident)
            return m["tema"] if m else ""

        def _guardar(self):
            self.a["fuente"] = self._fuente if self._fuente == self.a["activo"] else ""
            self.barra.ajustes["modos"] = self.a
            self.barra._guardar()
            self._poner_etiquetas()
            self.cambio.emit()

        def _avisar(self, glifo, titulo, detalle="", **k):
            self.barra._avisar({"icono": glifo, "tipo": "info", "titulo": titulo, "detalle": detalle, **k})

        # ----- modos -----
        @Slot(str)
        def alternar(self, ident):
            """Clic en un modo: ponerlo, o volver a Estándar si ya estaba."""
            self.aplicar("" if ident == self.a["activo"] else ident)

        @Slot(str)
        def aplicar(self, ident, callado=False):
            if ident and ident not in BASE and not self._propio(ident):
                return
            self._contar_modo()
            self._salir()
            self.a["activo"] = ident
            b = self.barra
            if ident == "foco":
                if not b._cuenta:
                    b._otro_pomodoro()
                    self._suyo["pomodoro"] = True
                self._concentrar()
                self._perfil_suyo("equilibrado")
            elif ident == "juego":
                if b._cuenta and b._cuenta.get("pomodoro"):
                    b.parar_cuenta()
                self.turbo(True, guardar=False)
                self._suyo["turbo"] = True
                self._despertar()
            elif ident == "llamada":
                self._concentrar()
                self._despertar()
            elif ident == "relax":
                if self.a["turbo"]["on"]:
                    self.turbo(False, guardar=False)
                self._perfil_suyo("equilibrado")
            elif ident:
                m = self._propio(ident)
                if m["perfil"] == "rendimiento":
                    self.turbo(True, guardar=False)
                    self._suyo["turbo"] = True
                elif m["perfil"]:
                    self._perfil_suyo(m["perfil"])
                if m["no_molestar"]:
                    self._concentrar()
                if m["despierto"]:
                    self._despertar()
            b._aplicar_tema(b._tema_que_toca())
            self._guardar()
            if not callado:
                self._avisar(self.glifo(ident), "Modo " + self.nombre(ident) if ident else "Modo estándar",
                             self._detalle(ident))

        def _detalle(self, ident):
            return {"foco": "Pomodoro, concentración y plan Equilibrado", "juego": "Turbo y la pantalla despierta",
                    "llamada": "Solo avisos importantes y la pantalla despierta",
                    "relax": "Plan Equilibrado"}.get(ident, "")

        def _concentrar(self):
            if not self.barra._concentrado:
                self.barra.concentrarse(True, avisar=False)
                self._suyo["concentrar"] = True

        def _despertar(self):
            despierto(True)
            self._suyo["despierto"] = True

        def _perfil_suyo(self, cual):
            antes = perfil()
            if self.a["turbo"]["on"]:
                self.turbo(False, guardar=False)
                antes = perfil()
            if antes != cual and poner_perfil(cual):
                self._suyo["perfil"] = antes
            self._perfil = perfil()

        def _salir(self):
            """Deshace solo lo que encendió el modo que se va."""
            s, b = self._suyo, self.barra
            if s.get("turbo") and self.a["turbo"]["on"]:
                self.turbo(False, guardar=False)
            if s.get("concentrar") and b._concentrado:
                b.concentrarse(False, avisar=False)
            if s.get("despierto"):
                despierto(False)
            if s.get("pomodoro") and b._cuenta:
                b.parar_cuenta()
            if s.get("perfil") in PERFILES:
                poner_perfil(s["perfil"])
            self._suyo = {}
            self._perfil = perfil()

        @Slot("QVariantMap", result=str)
        def guardar_propio(self, d):
            m = limpiar_modo(dict(d))
            lista = guardar_modo(self.a["propios"], m) if m else None
            if lista is None:
                return ""
            self.a["propios"] = lista
            self._guardar()
            return m["id"]

        @Slot(str)
        def borrar_propio(self, ident):
            if self.a["activo"] == ident:
                self.aplicar("", True)
            self.a["propios"] = [m for m in self.a["propios"] if m["id"] != ident]
            self._guardar()

        @Slot(str, bool)
        def poner_auto(self, clave, si):
            if clave in self.a["auto"]:
                self.a["auto"][clave] = si
                self._guardar()
                QTimer.singleShot(200, self._evaluar_auto)

        @Slot()
        def ciclar_umbral(self):
            i = UMBRALES.index(self.a["temperatura"])
            self.a["temperatura"] = UMBRALES[(i + 1) % len(UMBRALES)]
            self._avisado_temp = False
            self._guardar()

        # ----- Turbo -----
        @Slot(bool)
        def turbo(self, si, guardar=True):
            t = self.a["turbo"]
            if si:
                if not t["on"]:
                    ahora = perfil()
                    t["previo"] = ahora if ahora != "rendimiento" else ""
                t["lapso"] = t["minutos"] * 60
                t["hasta"] = time.time() + t["lapso"] if t["minutos"] else 0.0
                t["on"] = True
                poner_perfil("rendimiento")
                self._t_turbo.start()
            else:
                previo = t["previo"]
                t.update(on=False, hasta=0.0, lapso=0, previo="")
                self._t_turbo.stop()
                if previo and perfil() == "rendimiento":
                    poner_perfil(previo)
            self._perfil = perfil()
            if guardar:
                self._guardar()
            else:
                self._poner_etiquetas()
                self.cambio.emit()

        @Slot()
        def alternar_ahorro(self):
            """El botón Ahorro de los ajustes rápidos: el perfil Ahorro de energía, o volver al que había."""
            if self.a["turbo"]["on"]:
                self.turbo(False, guardar=False)
            if perfil() == "ahorro":
                poner_perfil(self._antes_ahorro if self._antes_ahorro in PERFILES and self._antes_ahorro != "ahorro" else "equilibrado")
            else:
                self._antes_ahorro = perfil()
                poner_perfil("ahorro")
            self._perfil = perfil()
            self._poner_etiquetas()
            self.cambio.emit()

        @Slot()
        def alternar_turbo(self):
            self.turbo(not self.a["turbo"]["on"])
            self._avisar("\uEC4A", "Turbo" if self.a["turbo"]["on"] else "Turbo apagado",
                         self._texto_turbo() if self.a["turbo"]["on"] else "Vuelve tu plan de energía")

        @Slot()
        def ciclar_turbo(self):
            t = self.a["turbo"]
            t["minutos"] = DURACIONES[(DURACIONES.index(t["minutos"]) + 1) % len(DURACIONES)]
            if t["on"]:
                t["lapso"] = t["minutos"] * 60
                t["hasta"] = time.time() + t["lapso"] if t["minutos"] else 0.0
            self._guardar()

        def _texto_turbo(self):
            m = self.a["turbo"]["minutos"]
            return f"{m} min de máximo rendimiento" if m else "Máximo rendimiento hasta que lo quites"

        def _tic_turbo(self):
            t = self.a["turbo"]
            queda = turbo_queda(t, time.time())
            if queda == 0:
                if self.a["activo"] == "juego" or self._suyo.get("turbo"):
                    self.aplicar("", True)
                else:
                    self.turbo(False)
                self._avisar("\uEC4A", "Turbo terminado", "Vuelve tu plan de energía")
                return
            self._poner_etiquetas()
            self.cambio.emit()

        # ----- la vuelta de cada 3 s: automáticos, etiquetas, temperatura -----
        def _vuelta(self):
            self._vueltas += 1
            if self._vueltas % 2 == 0:
                self._evaluar_auto()
            self._poner_etiquetas()
            if time.strftime("%Y-%m-%d") != self._hoy["dia"]:
                self._contar_modo()

        def _evaluar_auto(self):
            a = self.a["auto"]
            try:
                juego = a["juego"] and hay_juego(i.get("exe", "") for i in self.barra._ventanas_info)
                llamada = False
                if a["llamada"]:
                    from . import audio
                    llamada = hay_llamada(audio.grabando())
            except Exception:
                registro.fallo("modos: automáticos")
                return
            relax = a["relax"] and es_hora_relax(time.localtime().tm_hour)
            antes = self._fuente
            poner, self._fuente, self._suprimido = decidir_auto(a, juego, llamada, relax, self.a["activo"],
                                                                self._fuente, self._suprimido)
            if poner is not None:
                self.aplicar(poner, callado=poner == "")
            elif self._fuente != antes:
                self._guardar()

        def _poner_etiquetas(self):
            """Lo que va junto al reloj, después de él: el modo, el Turbo y la carga alta."""
            out = []
            ident = self.a["activo"]
            if ident:
                out.append({"tipo": "modo", "modo": ident if ident in BASE else "propio", "glifo": self.glifo(ident),
                            "texto": self.nombre(ident), "auto": ident == self._fuente})
            t = self.a["turbo"]
            if t["on"]:
                queda = turbo_queda(t, time.time())
                out.append({"tipo": "turbo", "glifo": "\uEC4A",
                            "texto": "Turbo" if queda is None else f"{queda // 60}:{queda % 60:02d}",
                            "parte": (queda / t["lapso"]) if queda is not None and t["lapso"] else 1.0})
            d = getattr(self.barra, "_datos", {}) or {}
            ahora = time.time()
            for k, umbral in (("cpu", CARGA_CPU), ("gpu", CARGA_GPU)):
                v = d.get(k, -1)
                if isinstance(v, (int, float)) and v >= umbral:
                    self._carga_desde.setdefault(k, ahora)
                else:
                    self._carga_desde.pop(k, None)
            alta = [k for k, desde in self._carga_desde.items() if ahora - desde >= 10]   # 10 s seguidos
            if alta:
                k = max(alta, key=lambda x: d.get(x, 0))
                out.append({"tipo": "carga", "glifo": "\uE9D9", "texto": f"{k.upper()} {d.get(k, 0)} %"})
            if out != self._etiquetas:
                self._etiquetas = out
                self.cambio.emit()

        def _medir_temp(self):
            control = getattr(self.barra, "_control", None)
            if self.a["temperatura"] == 0 and not (control is not None and control.visible()):
                return
            threading.Thread(target=lambda: self._temp.emit(temperatura_gpu()), daemon=True).start()

        def _poner_temp(self, c):
            self._gpu_temp = c
            umbral = self.a["temperatura"]
            ahora = time.time()
            if c is None or not umbral or c < umbral:
                self._caliente_desde = 0.0
                if c is not None and umbral and c < umbral - 5:
                    self._avisado_temp = False
            else:
                self._caliente_desde = self._caliente_desde or ahora
                if not self._avisado_temp and ahora - self._caliente_desde >= ALERTA_SEGUNDOS:
                    self._avisado_temp = True
                    self.barra._avisar({"icono": "\uE7BA", "tipo": "aviso", "importante": True, "titulo": "GPU caliente",
                                        "detalle": f"{c} °C desde hace 3 minutos",
                                        "acciones": [("Equilibrado", self._enfriar)]})
            self.cambio.emit()

        def _enfriar(self):
            if self.a["turbo"]["on"]:
                self.turbo(False)
            poner_perfil("equilibrado")
            self._perfil = perfil()
            self.cambio.emit()

        # ----- hoy -----
        def _leer_json(self, ruta):
            try:
                with open(ruta, encoding="utf-8") as f:
                    return json.load(f)
            except (OSError, ValueError):
                return {}

        def _contar_modo(self, guardar=True):
            ahora = time.time()
            dia = time.strftime("%Y-%m-%d")
            if dia != self._hoy["dia"]:
                self._hoy = hoy_vacio(dia)
                # Lo de antes de las doce era de ayer: hoy empieza a contar a medianoche.
                t = time.localtime(ahora)
                self._desde = max(self._desde, time.mktime((t.tm_year, t.tm_mon, t.tm_mday, 0, 0, 0, 0, 0, -1)))
            ident = self.a["activo"]
            if ident:
                self._hoy["modos"][ident] = self._hoy["modos"].get(ident, 0) + int(ahora - self._desde)
            self._desde = ahora
            if guardar:
                self._escribir_hoy()

        def pomodoro_hecho(self, segundos):
            """Lo llama la barra al acabar la parte de trabajo de un pomodoro."""
            self._contar_modo(guardar=False)
            self._hoy["pomodoros"] += 1
            self._hoy["foco"] += int(segundos)
            self._escribir_hoy()
            self.cambio.emit()

        def _escribir_hoy(self):
            try:
                tmp = self._ruta_hoy + ".tmp"
                with open(tmp, "w", encoding="utf-8") as f:
                    json.dump(self._hoy, f)
                os.replace(tmp, self._ruta_hoy)
            except OSError:
                registro.fallo("modos: hoy.json")

        # ----- dispositivos y órdenes -----
        @Slot(result="QVariantMap")
        def dispositivos(self):
            r = raton()
            app = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Programs", "Dareu Mouse", "DareuMouse.exe")
            return {"raton": r or {}, "app": app if os.path.exists(app) else "",
                    "gpuTemp": -1 if self._gpu_temp is None else self._gpu_temp}

        @Slot(str, result=str)
        def ejecutar(self, texto):
            """Una orden de la pestaña Buscar. Devuelve lo que hizo, o "" si no era una orden."""
            o = orden(texto)
            b = self.barra
            if o is None:
                return ""
            if "modo" in o:
                self.aplicar(o["modo"])
                return "Modo " + self.nombre(o["modo"])
            if "turbo" in o:
                if o["turbo"] < 0:
                    self.turbo(False)
                    return "Turbo apagado"
                self.a["turbo"]["minutos"] = min(DURACIONES[:-1], key=lambda m: abs(m - o["turbo"])) if o["turbo"] else 0
                self.turbo(True)
                return "Turbo · " + self._texto_turbo()
            if "volumen" in o:
                from . import control
                control.poner_nivel(o["volumen"], control.SALIDA)
                b.sistema_pronto()
                return f"Volumen al {o['volumen']} %"
            if "foco" in o:
                trabajo, descanso = b.ajustes["pomodoro"]
                minutos = o["foco"] or trabajo
                b._empezar_cuenta(minutos * 60, True, descanso=descanso * 60)
                return f"Pomodoro de {minutos} min"
            if "temporizador" in o:
                b._empezar_cuenta(o["temporizador"] * 60)
                return f"Temporizador de {o['temporizador']} min"
            if o.get("parar"):
                b.parar_cuenta()
                return "Temporizador parado"
            return ""
