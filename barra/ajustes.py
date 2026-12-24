"""Los ajustes guardados: valores por defecto y paso de versiones anteriores."""
import copy
import json
import os

from . import tiempo
from .win import sin_version

DEFECTO = {"tema": "original", "formatos": {}, "auto": False, "tema_dia": "original", "tema_noche": "original",
           "dia": 8, "noche": 19, "por_programa": {}, "modo_juego": True,
           "fijados": [], "quitados": [], "alineacion": "windows", "vidrio": "normal", "animaciones": "suaves", "icono": "tema", "agrupar": True,
           "orden": [], "posicion": "abajo", "opacidad": 70, "ocultos": [],
           "actualizar": True, "intentos": "", "atajos": True, "widgets": True, "ciudad": {},
           "iconos": "originales", "fondo_omarchy": "transparente", "esconder": False, "isla": True,
           "buscador": True, "barra_busqueda": True, "pomodoro": [25, 5], "variantes": {}, "lanzados": {}, "arranque": "",
           "pantallas": "suya", "vista_tareas": True, "integrado": False,
           "sistema": True, "medidores": ["cpu", "ram", "gpu"], "medidores_mini": True, "concentrar_pomodoro": True, "isla_duracion": "normal", "disenos": {},
           "menus": "barra", "acrilico": True, "separar": True,
           "progreso": True, "anillo_reloj": True, "acento_fondo": False, "pilas": True,
           "marca_desliza": True, "marcas": True,
           # 2.2: el dock en tres islas que se juntan al acercar el ratón (Barra → Más).
           "dock_islas": False,
    # El dock compacto, de 40 px (2.2): ocupa menos pantalla.
    "compacta": True,
    # El icono de Windows de siempre en el botón de Inicio, en vez del dibujado por el tema.
    "logo_windows": True,
           # 1.1: Prisma (el color de cada icono en el dock), la hora que cuenta los avisos («Reloj vivo»),
           # el estante para dejar archivos y los espacios (programas que se abren juntos).
           "prisma": True, "reloj_vivo": True, "estante": True, "espacios": [],
           # Desde la 1.1 todo lo de Funciones viene encendido; los ajustes de antes (que lo guardaban
           # apagado) se encienden una vez (normalizar) y luego manda lo que elijas.
           "funciones_1_1": True,
           # El panel de control (clic en el volumen o la red): "tarjetas", "lista" o "windows" (el de Windows);
           # el calendario: "tarjeta", "hoy" o "hora"; y el botón Inicio (y la tecla Windows sola): "barra" (el menú
           # propio) o "windows".
           "panel": "tarjetas", "calendario": "tarjeta", "inicio": "barra",
           # Bandeja como Windows 11: todo icono va tras la flecha salvo los de «visibles» (si no, al revés: «ocultos»).
           "bandeja_windows": True, "visibles": [],
           "opacidades": {},
           "siempre_dia": [],         # temas que se quedan con sus colores de día también de noche         # por tema; sin ella, la general («opacidad») en los translúcidos y opaca en los demás
           # Modos, Turbo y alerta de temperatura (barra/modos.py normaliza lo de dentro).
           "modos": {},
           # Barra única: sin temas. Cápsulas opcionales, opaca sola con una ventana maximizada
           # (transparencia «Automática») y el paso único desde las versiones con temas.
           "capsulas": True, "transparencia_auto": False, "vidrio_2_3": True, "pildora_2_3": True, "barra_unica": True, "dock_estilo": True, "lupa": "normal",
           # 3.0: diseño dual (Split Studio por defecto), Smart Dodge del dock e Isla Dinámica en reposo.
           "disposicion": "dual", "dock_dodge": False, "isla_reposo": True, "v3_migrado": True}


RETIRADOS = ("claudito",)
MAX_ESPACIOS = 12
# Lo de Funciones que se enciende al pasar a la 1.1.
FUNCIONES_1_1 = ("anillo_reloj", "pilas", "marca_desliza", "prisma", "reloj_vivo", "estante",
                 "progreso", "marcas", "buscador", "concentrar_pomodoro")


def espacio_valido(e):
    """Un espacio guardado: {"nombre", "tema" ("" = el de siempre), "concentrar", "programas": [{"exe", "ruta",
    "nombre", "sitio"}]}; `sitio` es [x, y, ancho, alto, estado] o []."""
    if not (isinstance(e, dict) and isinstance(e.get("nombre"), str) and e["nombre"].strip()
            and isinstance(e.get("programas"), list) and isinstance(e.get("tema", ""), str)):
        return False
    for p in e["programas"]:
        if not (isinstance(p, dict) and isinstance(p.get("exe"), str) and isinstance(p.get("ruta", ""), str)
                and isinstance(p.get("sitio", []), list)):
            return False
    return True


def normalizar(d, temas, formatos):
    """Ajustes completos y válidos a partir de lo leído del disco."""
    a = copy.deepcopy(DEFECTO)
    if isinstance(d, dict):
        a.update({k: v for k, v in d.items() if k in DEFECTO and isinstance(v, type(DEFECTO[k]))})
    for k in ("tema", "tema_dia", "tema_noche"):       # puede ser uno ya retirado
        if a[k] not in temas:
            a[k] = DEFECTO[k] if DEFECTO[k] in temas else next(iter(temas))
    # Un solo formato, el dock: lo que hubiera guardado (por tema o uno para todos) ya no decide nada.
    a["formatos"] = {}
    a["fijados"] = [f for f in a["fijados"] if isinstance(f, dict) and f.get("clave") and f.get("exe")]
    for f in a["fijados"]:
        f["clave"] = sin_version(f["clave"])
    if not tiempo.ciudad_valida(a["ciudad"]):
        a["ciudad"] = {}
    a["opacidad"] = max(0, min(100, int(a["opacidad"])))
    a["siempre_dia"] = [t for t in dict.fromkeys(a["siempre_dia"]) if t in temas]
    a["opacidades"] = {t: max(0, min(100, int(n))) for t, n in a["opacidades"].items()
                       if t in temas and isinstance(n, (int, float)) and not isinstance(n, bool)}
    a["quitados"] = list(dict.fromkeys(sin_version(q) for q in a["quitados"] if isinstance(q, str)))
    a["ocultos"] = list(dict.fromkeys(c for c in a["ocultos"] if isinstance(c, str)))[:MAX_ORDEN]
    a["visibles"] = list(dict.fromkeys(c for c in a["visibles"] if isinstance(c, str)))[:MAX_ORDEN]
    a["orden"] = list(dict.fromkeys(sin_version(c) for c in a["orden"] if isinstance(c, str)))
    a["medidores"] = [m for m in ("cpu", "ram", "gpu") if m in a["medidores"]]
    a["espacios"] = [e for e in a["espacios"] if espacio_valido(e)][:MAX_ESPACIOS]
    for k, validos in (("panel", ("tarjetas", "lista", "windows")), ("calendario", ("tarjeta", "hoy", "hora")),
                       ("inicio", ("windows", "barra")), ("lupa", ("no", "suave", "normal", "grande")),
                       ("disposicion", ("dual", "dual_islas", "dual_frame", "clasico", "omarchy")),
                       ("fondo_omarchy", ("transparente", "translucida", "solida"))):
        if a[k] not in validos:
            a[k] = DEFECTO[k]
    if isinstance(d, dict) and d and not d.get("funciones_1_1"):
        for k in FUNCIONES_1_1:
            a[k] = True
        a["funciones_1_1"] = True
    # Barra única: una vez, al venir de una versión con temas, los medidores pequeños y la opacidad
    # que tenía el tema elegido (si le habías puesto una).
    if isinstance(d, dict) and d and not d.get("barra_unica"):
        viejas = d.get("opacidades") if isinstance(d.get("opacidades"), dict) else {}
        n = viejas.get(d.get("tema"))
        if isinstance(n, (int, float)) and not isinstance(n, bool):
            a["opacidad"] = max(0, min(100, int(n)))
        a["medidores_mini"] = True
        a["barra_unica"] = True
    # El dock rediseñado: una vez, el estado y la hora en sus píldoras y rayas finas entre grupos.
    if isinstance(d, dict) and d and not d.get("dock_estilo"):
        a.update(capsulas=True, separar=True)
    a["dock_estilo"] = True
    # 2.3, vidrio de Windows: una vez, sin «Automática» (la barra se volvía opaca con cualquier ventana
    # maximizada, o sea casi siempre, y parecía que la transparencia no funcionaba) y con el vidrio puesto.
    if isinstance(d, dict) and d and not d.get("vidrio_2_3"):
        a.update(transparencia_auto=False, acrilico=True)
    a["vidrio_2_3"] = True
    # 2.3: la píldora otra vez de fábrica (las islas, en Ajustes → Barra); una vez, también para quien las tenía.
    if isinstance(d, dict) and d and not d.get("pildora_2_3"):
        a["dock_islas"] = False
    a["pildora_2_3"] = True
    # 2.3: el panel de control y el calendario, un solo diseño (el de Windows 11); ya no se eligen en Ajustes.
    a.update(panel="tarjetas", calendario="tarjeta")
    # 3.0: migración única hacia Split Studio (barra superior + dock inferior) conservando anclados, tema y orden.
    if isinstance(d, dict) and d and not d.get("v3_migrado"):
        a.update(disposicion="dual", dock_dodge=False, isla_reposo=True, v3_migrado=True)
    a["v3_migrado"] = True
    # Los temas se eligen (Barra → Tema); lo demás que era de ellos ya no: ni gamas, ni tema por hora o por
    # programa, ni opacidad por tema, ni estilos de widgets o iconos.
    a.update(auto=False, por_programa={}, variantes={}, opacidades={}, siempre_dia=[], disenos={}, iconos="originales",
             integrado=False, acento_fondo=False)
    # Sin los diseños de widgets que ya no existen (Claudito salió de la barra en la 1.0.15).
    a["disenos"] = {k: v for k, v in a["disenos"].items() if isinstance(v, str) and k not in RETIRADOS}
    return a


def leer(ruta):
    try:
        with open(ruta, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def guardar(ruta, a):
    with open(ruta + ".tmp", "w", encoding="utf-8") as f:
        json.dump(a, f, indent=2, ensure_ascii=False)
    os.replace(ruta + ".tmp", ruta)


def fijar(a, entrada, de_windows):
    """Ancla un programa. `de_windows`: claves ancladas en la barra de Windows."""
    clave = entrada["clave"]
    a["quitados"] = [q for q in a["quitados"] if q != clave]
    if clave not in de_windows and all(f["clave"] != clave for f in a["fijados"]):
        a["fijados"].append(entrada)


def familia_paquete(exe):
    r"""De ...\WindowsApps\Microsoft.WindowsTerminal_1.25.3131.0_x64__8wekyb3d8bbwe\x.exe
    saca "Microsoft.WindowsTerminal_8wekyb3d8bbwe" (nombre y editor, sin versión)."""
    partes = exe.replace("/", "\\").split("\\")
    for i, p in enumerate(partes[:-1]):
        if p.lower() == "windowsapps" and i + 1 < len(partes) - 1:
            trozos = partes[i + 1].split("_")
            return trozos[0] + "_" + trozos[-1] if len(trozos) >= 5 else ""
    return ""


def reparar_fijados(a, leer_apps):
    """Los anclados de la Tienda guardados sin su identificador (por ejemplo
    Windows Terminal, que no lo pone en su ventana) apuntan a una carpeta con
    versión que desaparece al actualizarse: se les busca el identificador.
    `leer_apps` da [{"id", ...}] y solo se llama si hace falta."""
    rotos = [f for f in a["fijados"] if not f.get("ruta") and familia_paquete(f["exe"])]
    if not rotos:
        return False
    ids = [x["id"] for x in leer_apps()]
    cambiado = False
    for f in rotos:
        familia = familia_paquete(f["exe"]).lower() + "!"
        candidatos = [i for i in ids if i.lower().startswith(familia)]
        if candidatos:
            f["ruta"] = "shell:AppsFolder\\" + candidatos[0]
            cambiado = True
    return cambiado


def soltar(a, clave, de_windows):
    """Lo desancla de esta barra; la de Windows no cambia."""
    a["fijados"] = [f for f in a["fijados"] if f["clave"] != clave]
    if clave in de_windows and clave not in a["quitados"]:
        a["quitados"].append(clave)


MAX_ORDEN = 200


def fusionar_orden(guardado, visibles):
    """El orden guardado, con los programas a la vista como los acaban de dejar.
    Los que ahora no se ven siguen detrás del mismo vecino."""
    detras, vecino = {}, None
    for c in guardado:
        if c in visibles:
            vecino = c
        else:
            detras.setdefault(vecino, []).append(c)
    out = list(detras.get(None, []))
    for c in visibles:
        out += [c, *detras.get(c, [])]
    sobran = len(out) - MAX_ORDEN
    if sobran > 0:                 # olvidar primero los que no se ven
        ocultos = set([c for c in out if c not in visibles][-sobran:])
        out = [c for c in out if c not in ocultos][:MAX_ORDEN]
    return out


def lista_fijos(a, de_windows):
    """Los anclados que tocan, en orden. `de_windows` es [{"clave", ...}]."""
    return [f for f in de_windows if f["clave"] not in a["quitados"]] + a["fijados"]
