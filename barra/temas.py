"""Carga de temas (una carpeta por tema) y colores del fondo para Camaleón."""
import colorsys
import json
import math
import os
import winreg

from . import sitio

RAIZ = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "temas")
# Los tuyos: ahí las actualizaciones no los tocan.
PROPIOS = os.path.join(os.environ["LOCALAPPDATA"], "barra-temas", "temas")

BASE = {
    "nombre": "", "orden": 99, "forma": "completa", "alto": 48, "margen": 0, "radio": 0, "relleno": 6,
    "separacion": 8, "fuente": "Segoe UI", "tamano": 13, "negrita": False, "borde": 0, "indicador": "linea",
    "reloj": "HH:mm", "fecha": "ddd d MMM", "fondo": "", "pixelado": False,
    "corchetes": False, "dinamico": False, "icono": 24, "estiloIconos": "", "estiloBandeja": "", "vidrio": False,
    "compacto": False, "dock": False, "lupa": 0.38, "centrado": False, "vertical": False, "lado": "abajo", "coloresClaros": {}, "adapta": False,
    "medidor": "texto", "momentos": {}, "paletas": {}, "logoClaros": [], "unica": False, "radioBoton": 0, "relojDoble": True, "sombraReloj": False, "variante": "tema", "dentro": False,
    "glifos": False, "acentoWindows": True, "fondoActiva": True, "pastillaSoloOriginales": False, "translucida": False, "opacidad": 100, "aire": 0, "clima": "emoji", "windows": False, "claro": {}, "clara": False, "contorno": False, "adorno": 1,
    "altoContraste": False, "capsulas": False,
    "busqueda": "auto", "icono_busqueda": "windows", "vista": "insignia", "icono_vista": "windows", "glifoBusqueda": "\uE721", "glifoVista": "\uE7C4",
    "hora": "tema", "lupaWindows": {},
    "logo": {"colores": ["acento"], "fuera": 0, "dentro": 0, "lados": 0, "hueco": 2, "opacidad": 1, "contorno": False,
             "filo": "", "bisel": False},
    "colores": {"fondo": "#E6202020", "fondo2": "#E6202020", "isla": "transparent", "borde": "#40FFFFFF",
                "texto": "#FFFFFF", "tenue": "#A0A0A0", "acento": "#4CC2FF", "acento2": "#4CC2FF",
                "alerta": "#FF6B6B", "encima": "#22FFFFFF", "fondoBandeja": "transparent",
                "medidor1": "", "medidor2": "", "medidor3": "", "cava1": "", "cava2": ""},
    "modulos": {"izquierda": [["inicio", "tareas"]], "centro": [["musica"]],
                "derecha": [["widgets"], ["sistema"], ["bandeja", "volumen"], ["reloj"], ["temas"]]},
}


# 2.1.5: la letra de la barra de Windows 11 en todos los temas: Segoe UI Variable, a 12 px y sin negrita
# (antes Bosque llevaba Cambria a 14, Tokyo JetBrains Mono, Sakura Yu Gothic a 14 y Píxel Consolas a 15 en
# negrita), con el tamaño óptico de Windows (barra.pyw, letra_de_windows), y el altavoz de Windows en el
# volumen (sin glifos salía «♪ 64%»). Lo del tema queda en «fuentePropia», «tamanoPropio» y «negritaPropia».
FUENTE_WINDOWS = "Segoe UI Variable"


def opsz(px):
    """El corte de Segoe UI Variable que usa Windows 11 (escala de Fluent) para ese tamaño en px: Small (8)
    hasta 12 px, Text (10,5) hasta 19 y Display (36) desde 20, para títulos. QML hace lo mismo en cada texto."""
    return 36 if px >= 20 else 10.5 if px > 12 else 8


def letra_windows(f):
    """El QFont, con el corte de Windows para su tamaño y el ajuste a la rejilla de DirectWrite (solo vertical):
    para lo que se dibuja con QPainter (buscador, estante, isla, vista previa). Devuelve el mismo QFont."""
    from PySide6.QtGui import QFont
    if f.pixelSize() > 0:
        f.setVariableAxis(QFont.Tag("opsz"), opsz(f.pixelSize()))
    f.setHintingPreference(QFont.HintingPreference.PreferVerticalHinting)
    return f
TAMANO_WINDOWS = 12


def cargar(raices=(RAIZ, PROPIOS)):
    """{id: tema}, en el orden en que se muestran. Un tema roto se salta."""
    out = {}
    for raiz, nombre in [(r, n) for r in raices if os.path.isdir(r) for n in sorted(os.listdir(r))]:
        ruta = os.path.join(raiz, nombre, "tema.json")
        if not os.path.exists(ruta):
            continue
        try:
            with open(ruta, encoding="utf-8") as f:
                d = json.load(f)
            t = {**BASE, **d, "id": nombre, "carpeta": os.path.join(raiz, nombre)}
            t["colores"] = {**BASE["colores"], **d.get("colores", {})}
            t["modulos"] = {**BASE["modulos"], **d.get("modulos", {})}
            t["logo"] = {**BASE["logo"], **d.get("logo", {})}
            t.update(fuentePropia=t["fuente"], tamanoPropio=t["tamano"], negritaPropia=t["negrita"],
                     fuente=FUENTE_WINDOWS, tamano=TAMANO_WINDOWS, negrita=False, glifos=True)
        except (OSError, ValueError, TypeError, AttributeError) as e:
            print(f"tema {nombre}: {e}")
            continue
        fondo = os.path.join(raiz, nombre, t["fondo"]) if t["fondo"] else ""
        t["fondoUrl"] = "file:///" + fondo.replace("\\", "/") if fondo and os.path.exists(fondo) else ""
        out[nombre] = t
    return dict(sorted(out.items(), key=lambda kv: (kv[1]["orden"], kv[0])))


FORMATOS = {"dock": "Dock"}
DISPOSICIONES = {"dual_islas": "Píldoras DMS (3 islas + Dock)",
                 "dual_frame": "Frame Conectado DMS + Dock",
                 "dual": "Barra Continua + Dock",
                 "clasico": "Dock clásico (una barra)",
                 "omarchy": "Omarchy (barra fina con programas)"}
OMARCHY = "omarchy"
ALTO_SUPERIOR = 40
ALTO_SUPERIOR_ISLAS = 42
MARGEN_SUPERIOR_ISLAS = 6
ALTO_DOCK_DUAL = 60
MARGEN_DOCK_DUAL = 8
UNA_ISLA = ("dock",)
# Los formatos quitados (2.0, barra única y dock): todos pasan a ser el dock.
ANTIGUOS = {f: "dock" for f in ("tema", "compacta", "isla", "completa", "flotante", "islas", "islas_compactas", "esquinas",
                                 "burbujas", "isla_compacta", "pestana", "dock_pegado", "dock_mini")}
NORMAL = 48        # lo que reserva la barra de Windows


def con_momento(t, momento):
    """El tema con los colores de ese momento del día, si los tiene."""
    extra = t["momentos"].get(momento)
    return {**t, "colores": {**t["colores"], **extra}} if extra else t


def con_formato(t, formato="dock"):
    """La barra como dock: una pieza flotante en el centro, con iconos grandes que crecen bajo el
    ratón. Es el único formato; `formato` queda por los ajustes viejos (cualquiera da el dock)."""
    t = {**t, "compacto": False}
    col = dict(t["colores"])
    if t["forma"] != "islas" or rgb(col["isla"])[3] < 0.5:
        col["isla"] = col["fondo"]
    t.update(forma="islas", unica=True, dentro=True, vidrio=False, adapta=False, dock=True, separacion=16, aire=6,
             relleno=10, borde=2 if t["pixelado"] else 1, alto=54, margen=3, icono=34, lupa=0.38)
    if t["indicador"] in ("linea", "relleno"):
        t["indicador"] = "punto"
    t["radio"] = 0 if t["pixelado"] or t["corchetes"] else max(t["radio"], 18)
    t["colores"] = col
    return t


OPACIDADES = {100: "Opaca", **{n: f"{n} %" for n in range(90, 0, -10)}, 0: "Transparente"}


def _con_alfa(c, alfa):
    """El color con su alfa multiplicado. Nunca 0: Windows dejaría pasar los clics."""
    r, g, b, a = rgb(c)
    if a == 0:
        return c
    return "#%02X%02X%02X%02X" % tuple(round(x * 255) for x in (max(a * alfa, 1 / 255), r, g, b))


def brillo(c):
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]


def brillo_de_lado(pixeles, lado, n=40):
    """Lo clara que es, de 0 a 1, la parte del fondo que queda tras la barra.
    `pixeles`: [(r, g, b)] de una imagen de n x n, por columnas."""
    if len(pixeles) != n * n:
        return 0.3
    b = max(1, n // 10)
    toca = {"abajo": lambda x, y: y >= n - b, "arriba": lambda x, y: y < b,
            "izquierda": lambda x, y: x < b, "derecha": lambda x, y: x >= n - b}[lado]
    v = [brillo([k / 255 for k in p]) for i, p in enumerate(pixeles) if toca(i // n, i % n)]
    return sum(v) / len(v)


def alfa_de(nivel):
    """Lo que tapa el dock con esa opacidad (Barra → Opacidad), de 0 a 1. Desde 2.1, más sólido:
    las intermedias tapan más (la de 50 %, el 70 %) para que el dock se lea como una pieza y no
    como un velo; «Transparente» sigue dejándolo ver todo."""
    if nivel >= 100:
        return 1.0
    if nivel <= 0:
        return 0.0
    return 0.4 + 0.6 * nivel / 100


def con_opacidad(t, nivel, detras):
    """El tema con su fondo más o menos transparente. `detras`: lo claro que es
    el fondo de escritorio ahí. El texto pasa a oscuro si hace falta."""
    if not t["translucida"] or nivel >= 100:
        return t
    a = alfa_de(nivel)
    col = dict(t["colores"])
    base = brillo(rgb(col["isla"] if t["forma"] == "islas" else col["fondo"]))
    for k in ("fondo", "fondo2", "isla"):
        col[k] = _con_alfa(col[k], a)
    # El filo apenas se apaga: es lo que dibuja la forma del dock sobre cualquier fondo.
    col["borde"] = _con_alfa(col["borde"], max(a, 0.9) if nivel > 0 else a)
    if a < 0.88:                    # el gris se perdería sobre una imagen
        x, y = rgb(col["texto"]), rgb(col["tenue"])
        col["tenue"] = "#%02X%02X%02X" % tuple(round((0.75 * i + 0.25 * j) * 255) for i, j in zip(x[:3], y[:3]))
    return {**t, "colores": col, "opacidad": nivel, "contorno": a < 0.6,
            "clara": base * a + detras * (1 - a) > 0.5}


def apariencia_windows():
    """(¿modo claro?, acento para fondo oscuro, acento para fondo claro), como los
    usa la barra de Windows. Los acentos, o "" si no se pueden leer."""
    claro = _valor(r"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "SystemUsesLightTheme") == 1
    p = _valor(r"Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "AccentPalette")
    if not isinstance(p, bytes) or len(p) < 32:
        return claro, "", ""
    return claro, "#%02X%02X%02X" % tuple(p[4:7]), "#%02X%02X%02X" % tuple(p[16:19])


def _legible(c, fondo, minimo=3.2):
    """El color, aclarado u oscurecido lo justo para destacar sobre `fondo`."""
    v, hacia = rgb(c)[:3], (0, 0, 0) if luz(fondo) > 0.3 else (1, 1, 1)
    for i in range(21):
        x = tuple(a + (b - a) * i / 20 for a, b in zip(v, hacia))
        if contraste(x, fondo) >= minimo:
            break
    return "#%02X%02X%02X" % tuple(round(a * 255) for a in x)


def con_windows(t, apariencia):
    """El tema con el modo y el acento elegidos en Windows."""
    if not t["windows"]:
        return t
    claro, en_oscuro, en_claro = apariencia
    col = {**t["colores"], **(t["claro"] if claro else {})}
    acento = (en_claro if claro else en_oscuro) if t["acentoWindows"] else None
    if acento:
        col["acento"] = col["acento2"] = _legible(acento, rgb(col["fondo"]))
    otros = dict(t["coloresClaros"])
    if en_claro and otros and t["acentoWindows"]:
        otros["acento"] = otros["acento2"] = en_claro
    return {**t, "colores": col, "coloresClaros": otros}


def con_windows_y_opacidad(t, apariencia, formato, nivel, detras):
    """Modo de Windows, formato y opacidad. En modo claro y casi transparente
    sobre un fondo oscuro, el texto negro no se leería: ahí va el modo oscuro."""
    x = con_opacidad(con_formato(con_windows(t, apariencia), formato), nivel, detras)
    if t["windows"] and apariencia[0] and x["opacidad"] < 100 and not x["clara"]:
        x = con_opacidad(con_formato(con_windows(t, (False, *apariencia[1:])), formato), nivel, detras)
    return x


def con_posicion(t, lado):
    """El tema en ese lado de la pantalla. En vertical `alto` es el grosor, y no
    lleva paisaje: están dibujados a lo ancho."""
    lado = lado if lado in sitio.LADOS else "abajo"
    if lado not in sitio.VERTICALES:
        return {**t, "lado": lado, "vertical": False}
    islas = t["forma"] == "islas"
    margen = (3 if t["compacto"] else 4) if islas else 0
    total = 46 if t["compacto"] else 60
    return {**t, "lado": lado, "vertical": True, "fondoUrl": "", "alto": total - 2 * margen, "margen": margen,
            "relleno": 4 if islas else 8, "separacion": min(t["separacion"], 14 if t["unica"] else 8)}


ALINEACIONES = {"windows": "Como en Windows", "izquierda": "Al principio", "centro": "En el centro"}


def windows_centrado():
    """Lo elegido en Configuración > Personalización > Barra de tareas."""
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER,
                            r"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced") as k:
            return winreg.QueryValueEx(k, "TaskbarAl")[0] != 0
    except OSError:
        return True          # el valor de fábrica de Windows 11


def con_alineacion(t, centro):
    """Inicio y ventanas en el centro o a la izquierda. En el centro, los
    widgets, el uso del sistema y lo que había allí pasan a la izquierda."""
    m = t["modulos"]
    grupos = m["izquierda"] + m["centro"]
    apps = [g for g in grupos if "inicio" in g or "tareas" in g]
    resto = [g for g in grupos if g not in apps]
    if centro:
        lado = [g for g in m["derecha"] if {"widgets", "sistema"} & set(g)]
        nuevo = {"izquierda": lado + resto, "centro": apps,
                 "derecha": [g for g in m["derecha"] if g not in lado]}
        if t["unica"]:             # repartido, para que la isla sea más corta
            nuevo.update(izquierda=lado, derecha=resto + nuevo["derecha"])
    else:
        # Con los iconos al principio, lo que no son programas (la música) no se queda suelto
        # en mitad de la barra: va al principio del lado derecho, junto al resto.
        nuevo = {"izquierda": apps, "centro": [], "derecha": resto + m["derecha"]}
    return {**t, "modulos": {**m, **nuevo}, "centrado": centro}


def con_busqueda(t, si):
    """El campo «Buscar» justo después de Inicio, en su mismo grupo."""
    if not si:
        return t
    m = {lado: [list(g) for g in grupos] for lado, grupos in t["modulos"].items()}
    for grupos in m.values():
        for g in grupos:
            if "inicio" in g and "buscar" not in g:
                g.insert(g.index("inicio") + 1, "buscar")
                return {**t, "modulos": m}
    return t


def con_vista_tareas(t, si):
    """El botón de Vista de tareas tras Inicio (y tras «Buscar», si está)."""
    if not si:
        return t
    m = {lado: [list(g) for g in grupos] for lado, grupos in t["modulos"].items()}
    for grupos in m.values():
        for g in grupos:
            if "inicio" in g and "vista" not in g:
                g.insert(g.index("buscar" if "buscar" in g else "inicio") + 1, "vista")
                return {**t, "modulos": m}
    return t


# Lo que se esconde en el modo concentración.
DISTRAEN = ("widgets", "sistema", "musica")


def con_concentracion(t, si):
    """Sin tiempo, medidores ni música."""
    if not si:
        return t
    m = {lado: [[x for x in g if x not in DISTRAEN] for g in grupos] for lado, grupos in t["modulos"].items()}
    return {**t, "modulos": {lado: [g for g in grupos if g] for lado, grupos in m.items()}}


# Qué ventanas enseña cada barra cuando hay varias pantallas.
PANTALLAS = {"suya": "Las de su pantalla", "principal": "Todas en la principal", "todas": "Todas en todas"}


def ventanas_de_pantalla(info, modo, primaria, mia):
    """Las ventanas que van en la barra de la pantalla `mia`."""
    if modo == "todas" or (modo == "principal" and primaria):
        return info
    return [i for i in info if i["pantalla"] == mia]


ICONO = {"tema": "Color del tema", "fondo": "Color del fondo"}




def _hsl(c):
    """(tono, saturación, luz, alfa) de un color del tema, o None si no es un color."""
    import colorsys
    if not isinstance(c, str) or not c.startswith("#") or len(c) not in (7, 9):
        return None
    r, g, b, a = rgb(c)
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    return h, s, l, a


def _de_hsl(h, s, l, a=1.0):
    import colorsys
    r, g, b = colorsys.hls_to_rgb(h % 1, max(0.0, min(1.0, l)), max(0.0, min(1.0, s)))
    if a >= 0.999:
        return "#%02X%02X%02X" % tuple(round(x * 255) for x in (r, g, b))
    return "#%02X%02X%02X%02X" % tuple(round(x * 255) for x in (a, r, g, b))


_VIVOS = ("acento", "acento2", "medidor1", "medidor2", "medidor3", "cava1", "cava2")


def _claro(c, luz=0.6):
    """El color con al menos esa luz, para que se vea sobre el gris de Windows."""
    x = _hsl(c)
    if x is None or x[2] >= luz:
        return c
    return _de_hsl(x[0], x[1], luz, x[3])


def con_integrado(t, si):
    """«Como Windows»: la forma, la letra y el gris de la barra de Windows. Del tema quedan
    sus colores de acento (logo, indicador, medidores, visualizador) y su paisaje, muy suave."""
    if not si:
        return t
    col = dict(t["colores"])
    r, g, b, _ = rgb(col["fondo"]) if col["fondo"].startswith("#") else (0.125, 0.125, 0.125, 1)
    k = 0.18 if brillo((r, g, b)) < 0.5 else 0.1          # los temas de fondo claro, menos tinte
    # Casi opaca, como la de Windows; en los temas con opacidad ajustable manda ese ajuste.
    fondo = ("#FF" if t["translucida"] else "#EB") + "%02X%02X%02X" % tuple(round((k * x + (1 - k) * 0.125) * 255) for x in (r, g, b))
    col.update(fondo=fondo, fondo2=fondo, isla=fondo, borde="#FF3A3A3A", texto="#FFFFFF", tenue="#A6A6A6",
               encima="#1FFFFFFF", fondoBandeja="transparent")
    for k in _VIVOS:
        if col.get(k):
            col[k] = _claro(col[k])
    logo = {**t["logo"], "colores": [c if c in col else _claro(c, 0.5) for c in t["logo"]["colores"]]}
    return {**t, "colores": col, "logo": logo, "coloresClaros": {}, "logoClaros": [], "claro": {},
            "forma": "completa", "alto": 48, "margen": 0, "radio": 0, "borde": 0, "relleno": 6, "separacion": 4,
            "radioBoton": 5, "fuente": "Segoe UI Variable Text", "tamano": 12, "negrita": False, "glifos": True,
            "medidor": "linea", "indicador": "linea", "clima": "emoji", "relojDoble": True,
            "fecha": "dd/MM/yyyy", "reloj": "HH:mm", "pixelado": False, "sombraReloj": False,
            "corchetes": False, "fondoActiva": True, "estiloIconos": "", "estiloBandeja": "",
            "adorno": 0.3, "integrado": True}


# Los diseños de cada widget: los que ya traen los temas, para cualquiera de ellos.
DISENOS = {
    "clima": {"tema": "Del tema", "emoji": "Emoji", "neon": "Neón", "flor": "Flor", "hoja": "Hoja", "pixel": "Píxel"},
    "medidor": {"tema": "Del tema", "texto": "Texto", "linea": "Línea", "pildora": "Píldora", "onda": "Onda",
                "anillo": "Anillo", "flor": "Flor", "corazones": "Corazones", "rama": "Rama"},
    "busqueda": {"auto": "Automática", "windows": "Como Windows 11", "campo": "Campo", "pastilla": "Pastilla",
                 "subrayado": "Subrayado", "lupa": "Solo el icono"},
    "icono_busqueda": {"windows": "Windows 11", "windows_mono": "Windows 11 sin color", "lupa": "Lupa",
                       "caja": "Lupa en caja", "bombilla": "Bombilla", "chispa": "Chispa", "globo": "Globo", "robot": "Robot"},
    "vista": {"insignia": "Número en insignia", "texto": "Número al lado", "puntos": "Puntos", "nada": "Sin número"},
    "icono_vista": {"windows": "Windows 11", "ventanas": "Ventanas", "cuadricula": "Cuadrícula", "mosaico": "Mosaico",
                    "copias": "Capas", "pantalla": "Pantalla", "paneles": "Paneles"},
    # La hora y la fecha (qml/Modulo.qml, componente reloj).
    "hora": {"tema": "Del tema", "windows": "Como Windows 11", "una_linea": "En una línea", "segundos": "Con segundos",
             "pastilla": "En pastilla"},
}
# Los de Segoe Fluent Icons (comprobados a ojo: se ven en Windows 11).
# Los \u00ABwindows\u00BB se dibujan (vista) o se cargan del sistema (lupa); el glifo es su reserva.
GLIFOS = {"windows": "\uE721", "windows_mono": "\uE721", "lupa": "\uE721", "caja": "\uE773", "bombilla": "\uEA80",
          "chispa": "\uEA38", "globo": "\uE774", "robot": "\uE99A", "ventanas": "\uE7C4", "cuadricula": "\uE8A9",
          "mosaico": "\uECA5", "copias": "\uE8C8", "pantalla": "\uE7F4", "paneles": "\uF246"}
GLIFOS_VISTA = {**GLIFOS, "windows": "\uE7C4"}

# Las lupas de la barra de Windows 11, tal como vienen en el sistema (no se copian).
RUTA_LUPAS_WIN = os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "SystemApps",
                              "MicrosoftWindows.Client.Core_cw5n1h2txyewy", "StartMenu", "Assets", "SearchIcons")


def imagenes_lupa(modo, carpeta=RUTA_LUPAS_WIN):
    """{"oscuro", "claro"}: URL de la lupa de Windows 11 para fondo oscuro y para claro,
    o {} si este Windows no las trae (entonces se usa el glifo).
    `modo`: "windows" (en color, la de la barra) o "windows_mono"."""
    if modo not in ("windows", "windows_mono"):
        return {}
    tono = "On" if modo == "windows" else "Off"
    out = {}
    for clave, sufijo in (("oscuro", "Dark"), ("claro", "Light")):
        ruta = os.path.join(carpeta, f"SearchIcon{tono}{sufijo}.scale-400.png")
        if not os.path.exists(ruta):
            return {}
        out[clave] = "file:///" + ruta.replace(os.sep, "/")
    return out
MENUS = {"barra": "Con la forma de la barra", "windows": "Como los de Windows"}


def forma_menus(t, modo):
    """(esquinas de DWM, separación de la barra) para las ventanitas de la barra.
    DWM: 1 sin redondear, 2 redondeadas (8 px, las de Windows 11), 3 un poco (4 px)."""
    if modo == "windows":
        return 2, 12
    if t["pixelado"] or t["radio"] <= 1:
        pref = 1
    else:
        pref = 3 if t["radio"] <= 6 else 2
    return pref, 5 if t.get("omarchy") else max(4, t["margen"])


RETIRADOS = ("claudito", "musica", "temas")


def con_widgets(t, disenos, sistema=True):
    """El diseño elegido para cada widget (si no, el del tema), y fuera los que se apagaron."""
    t = {**t, **{k: v for k, v in disenos.items() if k in DISENOS and v in DISENOS[k] and v != "tema"}}
    t["glifoBusqueda"], t["glifoVista"] = GLIFOS[t["icono_busqueda"]], GLIFOS_VISTA[t["icono_vista"]]
    t["lupaWindows"] = imagenes_lupa(t["icono_busqueda"])
    # Fuera de la barra: Claudito (1.0.15), el visualizador de música y el pincel de temas (1.1; la música
    # sigue en el Reloj vivo), también de los temas propios que los traigan.
    quitar = set(RETIRADOS) | ({"sistema"} if not sistema else set())
    t["modulos"] = {lado: [[m for m in g if m not in quitar] for g in grupos] for lado, grupos in t["modulos"].items()}
    t["modulos"] = {lado: [g for g in grupos if g] for lado, grupos in t["modulos"].items()}
    return t


ANIMACIONES = {"completas": "Completas", "suaves": "Suaves", "ninguna": "Ninguna"}
# Cuánto crecen los iconos del dock bajo el ratón (Barra → Lupa). «Grande» llega casi al alto del dock.
LUPAS = {"no": "Sin lupa", "suave": "Suave", "normal": "Normal", "grande": "Grande"}
LUPA_VALOR = {"no": 0.0, "suave": 0.2, "normal": 0.38, "grande": 0.5}


LETRA_WINDOWS = "Segoe UI Variable Text"


def con_rediseno(t):
    """El rediseño de 2.2: todos los temas con la letra de Windows (los temas cambian colores, formas y dibujo,
    no la letra), y Original con los colores de Windows 11 y sin dibujo de fondo."""
    t = {**t, "fuente": LETRA_WINDOWS}
    if t.get("id") == "original":
        t["fondoUrl"] = ""
    return t


def con_compacta(t, si):
    """El dock del rediseño (Barra → «Compacta»): 52 px de alto en vez de 54, iconos de 26 y menos aire.
    Vale para la píldora y para las islas. La lupa, más corta: no hay sitio para crecer tanto."""
    if not si or not t.get("dock") or t.get("vertical"):
        return t
    return {**t, "alto": 52, "icono": 26, "relleno": 6, "aire": 5, "separacion": 12, "margen": 4,
            "lupa": round(t["lupa"] * 0.6, 3), "compactaDock": True,
            "radio": t["radio"] if t["radio"] == 0 else min(max(t["radio"], 14), 20)}


# Rediseño 2.2, igual que la maqueta: una sola píldora flotante de 56 px con Inicio, los programas, una raya,
# la isla (música...), el chip de Wi-Fi y sonido y el de la hora. Sin tiempo, medidores ni Vista de tareas.
# El radio de la píldora de cada tema, el de la maqueta («rb»); los botones, el 70 % («rbtn»).
# 2.3.1: tan alta como la barra de Windows (48 px en total, lo que ella reserva): la píldora de 40 px, como sus
# botones, y 4 px de aire arriba y abajo.
# 2.3.2: un poco más grande: la píldora de 46 px y 5 de aire (56 en total), con iconos de 26.
ALTO_MAQUETA, MARGEN_MAQUETA, ICONO_MAQUETA = 46, 5, 26
# Lo de dentro, a juego (con 56 eran 44, 48, 40, 32 y 26; con 40, 34, 40, 34, 26 y 20): el botón y su cápsula, el
# paso de cada programa, el chip de la isla, el círculo de la música y la raya entre grupos.
MEDIDAS_MAQUETA = {"botonMq": 40, "pasoMq": 46, "chipMq": 40, "circuloMq": 30, "portadaMq": 20, "rayaMq": 24}
RADIO_MAQUETA = {"original": 24, "aurora": 28, "bosque": 28, "minimo": 12, "pixel": 0, "sakura": 28, "tokyo": 16}


def con_maqueta(t, islas=False):
    """2.2: la barra igual que la maqueta. Con `islas` (2.3), en tres piezas: el tiempo, Inicio y los
    programas, y el estado (música, bandeja, red y sonido, la hora)."""
    if not t.get("dock") or t.get("vertical"):
        return t
    tiene = {x for grupos in t["modulos"].values() for g in grupos for x in g}
    derecha = [["isla"]] + ([["bandeja", "volumen"]] if "volumen" in tiene or "bandeja" in tiene else []) + [["reloj"]]
    rb = 0 if t["pixelado"] or t.get("corchetes") else RADIO_MAQUETA.get(t.get("id"), min(max(t["radio"], 12), 28))
    izquierda = [["widgets"]] if islas else []
    return {**t, "modulos": {"izquierda": izquierda, "centro": [["inicio", "tareas"]], "derecha": derecha}, "centrado": True,
            "maqueta": True, "alto": ALTO_MAQUETA, "icono": ICONO_MAQUETA, "margen": MARGEN_MAQUETA, "relleno": 0, "aire": 0, "separacion": 6,
            "separacionZonas": 21, "lupa": 0, "compactaDock": False, "islasDock": False, "capsulas": False,
            "anilloReloj": False, "hora": "windows", "fecha": "dd/MM/yyyy", "separar": True,
            "radio": rb, "radioBoton": round(rb * 0.7), **MEDIDAS_MAQUETA}


def con_barra_superior(t, islas=False, frame=False, sistema=True, vista=True, widgets=True, isla_reposo=True):
    """5.0 Dank Material Edition: barra superior modular en 3 estilos:
    - `islas=True`: Píldoras flotantes DMS (3 cápsulas con acrílico real)
    - `frame=True`: Frame Conectado DMS (barra cápsula flotante unificada)
    - por defecto: Barra Continua superior.
    Aloja Launcher + Escritorios elásticos + CPU/RAM/GPU + Clima a la izquierda,
    Píldora Dinámica (Cava + Música + Reloj/Fecha) al centro, y Modos/Turbo + Bandeja +
    Campana de alertas + Control + Ajustes a la derecha."""
    izquierda = [["inicio"]]
    if vista:
        izquierda.append(["vista"])
    if sistema:
        izquierda.append(["sistema"])
    if widgets:
        izquierda.append(["widgets"])
    derecha = [["bandeja", "volumen"], ["reloj"]]
    flotante = bool(islas or frame)
    rb = 0 if t["pixelado"] or t.get("corchetes") else (21 if flotante else 0)
    return {
        **t,
        "lado": "arriba",
        "vertical": False,
        "forma": "islas" if flotante else "completa",
        "unica": flotante,
        "dentro": flotante,
        "dock": False,
        "compacto": True,
        "maqueta": False,
        "esSuperior": True,
        "islasSuperior": bool(islas),
        "frameSuperior": bool(frame),
        "islasDock": False,
        "islaReposo": bool(isla_reposo),
        "alto": ALTO_SUPERIOR_ISLAS if flotante else ALTO_SUPERIOR,
        "margen": MARGEN_SUPERIOR_ISLAS if flotante else 0,
        "radio": rb,
        "radioBoton": 0 if t["pixelado"] else 14,
        "borde": (2 if t["pixelado"] else 1),
        "relleno": 14 if not flotante else 10,
        "aire": 3,
        "separacion": 10 if not flotante else 12,
        "icono": 18,
        "lupa": 0.0,
        "centrado": True,
        "capsulas": False,
        "separar": False,
        "relojDoble": False,
        "hora": "una_linea",
        "anilloReloj": False,
        "modulos": {"izquierda": izquierda, "centro": [], "derecha": derecha},
    }


def con_dock_dual(t, lupa="normal"):
    """5.0 Dank Material Edition: dock flotante en píldora (24 px) con onda magnética,
    píldora activa deslizante tonal, rebote elástico y Estante."""
    rb = 0 if t["pixelado"] or t.get("corchetes") else 24
    return {
        **t,
        "lado": "abajo",
        "vertical": False,
        "forma": "islas",
        "unica": True,
        "dentro": True,
        "dock": True,
        "compacto": False,
        "maqueta": False,
        "esDockDual": True,
        "esSuperior": False,
        "islasDock": False,
        "alto": ALTO_DOCK_DUAL,
        "margen": MARGEN_DOCK_DUAL,
        "icono": 30,
        "lupa": LUPA_VALOR.get(lupa, LUPA_VALOR["normal"]),
        "relleno": 8,
        "aire": 4,
        "separacion": 6,
        "borde": 2 if t["pixelado"] else 1,
        "radio": rb,
        "radioBoton": 0 if t["pixelado"] else 14,
        "centrado": True,
        "capsulas": False,
        "separar": False,
        "modulos": {"izquierda": [], "centro": [["inicio", "tareas"]], "derecha": []},
    }


# ----- estilo Omarchy (Disposición «Omarchy») -------------------------------
# Una barra fina arriba, de lado a lado, con los programas dentro: esquinas rectas, borde de 2 px en los menús,
# letra monoespaciada (JetBrains Mono) y símbolos e iconos de un solo color. Las medidas son las de Omarchy 4.
# La dibuja qml/BarraOmarchy.qml, con los colores de «enBarra» (con_fondo_omarchy); los menús, planos, con los de
# siempre, y salen rectos porque el tema va como «pixelado», sin la sombra dura de Píxel.
FUENTE_OMARCHY = "JetBrains Mono"
CARPETA_FUENTES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fuentes")
ALTO_OMARCHY = 26
FONDOS_OMARCHY = {"transparente": "Transparente", "translucida": "Translúcida", "solida": "Sólida"}
# fondo, texto, acento, segundo acento y alerta de cada tema, planos. Los que no están (los tuyos) y Original,
# que sigue el modo claro u oscuro de Windows, usan los suyos sin transparencia.
COLORES_OMARCHY = {
    "tokyo": ("#1A1B26", "#C0CAF5", "#7AA2F7", "#BB9AF7", "#F7768E"),
    "minimo": ("#121212", "#EAEAEA", "#EAEAEA", "#A8A8A8", "#FF8A8A"),
    "aurora": ("#0D1424", "#E0ECFF", "#5EEAD4", "#A5ADFF", "#FF8FA3"),
    "bosque": ("#161F17", "#F2F0E4", "#A3D977", "#E8B86D", "#F28B66"),
    "sakura": ("#FAF0F4", "#3E1D2B", "#B52F56", "#8E52A8", "#B3261E"),
    "gruvbox": ("#282828", "#D4BE98", "#7DAEA3", "#D8A657", "#EA8A82"),
    "catppuccin": ("#1E1E2E", "#CDD6F4", "#89B4FA", "#F5C2E7", "#F38BA8"),
    "nord": ("#2E3440", "#D8DEE9", "#88C0D0", "#EBCB8B", "#E39AA1"),
    "pixel": ("#211A3D", "#FFF6DC", "#FFD23F", "#63E6BE", "#FF8FA3"),
}


def cargar_fuentes():
    """Registra la letra de la barra Omarchy (sin instalarla en Windows)."""
    from PySide6.QtGui import QFontDatabase
    for n in ("JetBrainsMono-Regular.ttf", "JetBrainsMono-Bold.ttf", "WindowsBarSimbolos.ttf"):
        QFontDatabase.addApplicationFont(os.path.join(CARPETA_FUENTES, n))


def con_omarchy(t, vista=True, sistema=True, tiempo=True):
    """El tema con la forma de la barra Omarchy. El contraste va después (con_accesible)."""
    c = dict(t["colores"])
    if t.get("clara"):
        c.update(t["coloresClaros"])
    if t.get("id") in COLORES_OMARCHY:
        c["fondo"], c["texto"], c["acento"], c["acento2"], c["alerta"] = COLORES_OMARCHY[t["id"]]
        for k in ("medidor1", "medidor2", "medidor3", "cava1", "cava2"):
            c[k] = c["acento"]
    fondo, texto = rgb(c["fondo"])[:3], rgb(c["texto"])[:3]
    plano = _hex(*fondo)
    c.update(fondo=plano, fondo2=plano, isla=plano, fondoBandeja="transparent", borde=c["acento"],
             tenue=_hex(*_mezcla(fondo, texto, 0.74)), encima=_hex(*_mezcla(fondo, texto, 0.1)))
    grupos = [["inicio"]] + ([["vista"]] if vista else []) + [["tareas"]]
    return {**t, "colores": c, "coloresClaros": {}, "logoClaros": [], "omarchy": True, "pixelado": True,
            "fuente": FUENTE_OMARCHY, "tamano": 12, "negrita": False, "clara": luz(texto) < 0.2,
            "translucida": False, "opacidad": 100, "vidrio": False, "adapta": False, "contorno": False,
            "fondoUrl": "", "dentro": False, "adorno": 0, "lado": "arriba", "vertical": False, "forma": "completa",
            "unica": False, "dock": False, "maqueta": False, "esDockDual": False, "esSuperior": True,
            "islasSuperior": False, "frameSuperior": False, "compacto": True, "centrado": False, "corchetes": False,
            "indicador": "linea", "alto": ALTO_OMARCHY, "margen": 0, "radio": 0, "radioBoton": 0, "borde": 0,
            "relleno": 6, "aire": 0, "separacion": 0, "icono": 15, "lupa": 0.0,
            "conVista": vista, "conSistema": sistema, "conTiempo": tiempo,
            "logo": {**t["logo"], "colores": ["texto"], "fuera": 0, "dentro": 0, "lados": 0, "hueco": 2.67,
                     "opacidad": 1, "contorno": False, "filo": "", "bisel": False},
            "modulos": {"izquierda": grupos, "centro": [["reloj"]], "derecha": [["bandeja", "volumen"]]}}


def con_borde_omarchy(t):
    """Tras ajustar el contraste: el borde de los menús, del acento que se ve, y los tonos con él."""
    if t.get("altoContraste"):
        return t
    c = dict(t["colores"], borde=t["colores"]["acento_grafico"])
    bases = [rgb(c["fondo"])[:3], rgb(c["encima"])[:3]]        # en los menús van también sobre la fila elegida
    for k in ("texto", "tenue", "acento", "alerta"):
        c[k] = ajustar(c[k], bases, TEXTO)
    out = {**t, "colores": c}
    out["m3"] = {**tonos_m3(out), "outlineSubtle": out["colores"]["encima"]}
    return out


def franja_detras(pixeles, alto, n=40):
    """Lo que queda tras una barra pegada arriba, columna a columna, o None si no se sabe. `alto`: la parte de la
    pantalla que ocupa, de 0 a 1; `pixeles`, como en fondo_detras."""
    if len(pixeles) != n * n:
        return None
    filas = max(1, min(n, math.ceil(alto * n - 0.05)))
    return [tuple(k / 255 for k in f(pixeles[x * n:x * n + filas], key=lambda p: luz([k / 255 for k in p[:3]]))[:3])
            for x in range(n) for f in (min, max)]


def con_fondo_omarchy(t, modo="transparente", detras=None):
    """Lo que cambia dentro de la barra («enBarra»): su fondo, según `modo` (FONDOS_OMARCHY), y sus colores, para
    que se lean sobre lo que hay `detras` (franja_detras, de izquierda a derecha). Transparente: el texto, claro u
    oscuro según el fondo de pantalla, como en Omarchy; donde aun así no llega a 4,5:1 (una mancha clara en un
    fondo oscuro), un velo fundido solo detrás de ella («velos», uno por zona). Sin saber lo de detrás (None), el
    peor caso: negro y blanco a la vez. Los iconos, del color del texto."""
    c = dict(t["colores"])
    fondo = rgb(c["fondo"])[:3]
    velos = []
    if modo in ("transparente", "translucida") and not t.get("altoContraste"):
        zonas = detras or [(0.0, 0.0, 0.0), (1.0, 1.0, 1.0)]
        minimo = 0.01 if modo == "transparente" else 0.74        # con cero, los clics pasarían a lo de debajo
        texto, alfas = c["texto"], None
        opciones = [texto]
        if modo == "transparente":
            opciones += [ajustar(texto, [d], TEXTO + 0.25) for d in (min(zonas, key=luz), max(zonas, key=luz))]
        for op in opciones:
            tinta, velo = rgb(op)[:3], rgb(t["colores"]["fondo"])[:3]
            if contraste(tinta, velo) < TEXTO + 0.3:             # el texto se dio la vuelta: el velo también
                velo = _mezcla(velo, (1.0, 1.0, 1.0) if luz(tinta) < 0.18 else (0.0, 0.0, 0.0), 0.92)
            suyas = []
            for d in zonas:
                a = minimo
                while a < 1 and contraste(tinta, _mezcla(d, velo, a)) < TEXTO + 0.1:
                    a = min(1.0, a + 0.02)
                suyas.append(a)
            if alfas is None or sum(suyas) < sum(alfas) - 0.01:
                texto, fondo, alfas = op, velo, suyas
        # Cada zona, con lo que piden ella y sus vecinas: el fundido entre dos nunca se queda corto.
        cerca = 3 if detras else len(alfas)
        alfas = [max(alfas[max(0, i - cerca):i + cerca + 1]) for i in range(len(alfas))]
        fondos = [_mezcla(d, fondo, a) for d, a in zip(zonas, alfas)]
        tx = rgb(texto)[:3]
        medio = fondos[alfas.index(min(alfas))]
        c.update(texto=texto, fondo=_hex(*fondo, max(alfas)), encima=_hex(*tx, 0.14),
                 tenue=ajustar(_hex(*_mezcla(medio, tx, 0.74)), fondos, TEXTO),
                 acento=ajustar(c["acento"], fondos, TEXTO), alerta=ajustar(c["alerta"], fondos, TEXTO),
                 acento_grafico=ajustar(c["acento_grafico"], fondos, GRAFICO))
        for k in ("tenue", "acento", "alerta"):                  # si no hay tono que llegue en todas, el del texto
            if min(contraste(rgb(c[k])[:3], f) for f in fondos) < TEXTO:
                c[k] = texto
        if max(alfas) - min(alfas) > 0.01:
            velos = [_hex(*fondo, a) for a in alfas]
    mono = "~" + _hex(*rgb(c["texto"])[:3])[1:]
    clara = luz(rgb(c["texto"])) < 0.2
    menus = "~" + _hex(*rgb(t["colores"]["texto"])[:3])[1:]
    return {**t, "estiloIconos": menus, "estiloBandeja": menus,
            "enBarra": {"colores": c, "clara": clara, "velos": velos, "estiloIconos": mono, "estiloBandeja": mono}}


def colores_buscador(t):
    """Los del buscador (qml/Buscador.qml), sobre fondo liso y con el contraste de WCAG AA también en la fila
    elegida: el de Omarchy, plano y recto; en las demás disposiciones, redondeado como sus menús."""
    c = t["colores"]
    if t.get("omarchy") or t.get("altoContraste"):
        surf, encima = rgb(c["fondo"])[:3], rgb(c["encima"])[:3]
    else:
        surf = rgb(t["m3"]["surface"])[:3]
        encima = _mezcla(surf, rgb(ajustar(c["texto"], [surf], TEXTO))[:3], 0.1)
    bases, tx = [surf, encima], None
    texto = ajustar(c["texto"], bases, TEXTO)
    tx = rgb(texto)[:3]
    recto = bool(t.get("pixelado") or t.get("altoContraste"))
    return {"fondo": _hex(*surf), "encima": _hex(*encima), "texto": texto,
            "tenue": ajustar(_hex(*_mezcla(surf, tx, 0.74)), bases, TEXTO), "acento": ajustar(c["acento"], bases, TEXTO),
            "borde": texto if t.get("omarchy") or t.get("altoContraste") else c["borde"] if recto else _hex(*_mezcla(surf, tx, 0.26)),
            "grosor": 2 if recto else 1, "radio": 0 if recto else 18, "radioFila": 0 if recto else 10,
            "velo": _hex(*rgb(c["fondo"])[:3]) if t.get("omarchy") and not t.get("altoContraste") else ""}


# El icono de Windows de siempre (Barra → «Logo de Windows»): los cuatro paneles azules, igual en todos los temas.
LOGO_WINDOWS = {"colores": ["#1A9FEC", "#1A9FEC", "#1A9FEC", "#1689D9"], "fuera": 0.1, "dentro": 0.1, "lados": 0.1,
                "hueco": 2, "opacidad": 1, "contorno": False, "filo": "", "bisel": False}


def con_logo_windows(t, si):
    if not si or t.get("altoContraste"):
        return t
    return {**t, "logo": {**t["logo"], **LOGO_WINDOWS}, "logoClaros": []}


def con_lupa(t, lupa):
    """El dock con la lupa elegida."""
    return {**t, "lupa": LUPA_VALOR.get(lupa, LUPA_VALOR["normal"])} if t.get("dock") else t
RITMO = {"completas": 100, "suaves": 200, "ninguna": 1000}       # ms entre fotogramas de los fondos


def rgb(c):
    """(r, g, b, alfa) de 0 a 1 de "#RRGGBB" o "#AARRGGBB"."""
    if not c.startswith("#"):
        return 0, 0, 0, 0
    n = [int(c[i:i + 2], 16) / 255 for i in range(1, len(c), 2)]
    return (*n, 1) if len(n) == 3 else (*n[1:], n[0])


def luz(c):
    v = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c[:3]]
    return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]


def contraste(a, b):
    x, y = sorted((luz(a) + 0.05, luz(b) + 0.05))
    return y / x


# ----- accesibilidad (WCAG 2.1 AA) -----
# 1.4.3: texto 4,5:1. 1.4.11: lo que hace falta ver de un control o un gráfico
# (indicadores, medidores, iconos de aviso) 3:1. Se mide contra el peor fondo
# posible: el de la barra sobre un escritorio negro y sobre uno blanco.
TEXTO, GRAFICO = 4.5, 3.0
ISLA_FIJOS = {"ok": "#3DD68C", "aviso": "#FFB020"}


def _hex(r, g, b, a=1.0):
    v = [max(0, min(255, round(x * 255))) for x in (r, g, b)]
    return ("#%02X%02X%02X" % tuple(v)) if a >= 1 else ("#%02X%02X%02X%02X" % (round(a * 255), *v))


def fondos_reales(c, forma, detras=None):
    """Los fondos que se pueden ver detrás del texto: el de la barra (o la isla) sobre lo que haya
    detrás. Sin saberlo, sobre negro y sobre blanco; con `detras` ([(r, g, b)] de 0 a 1, de
    fondo_detras), sobre lo más oscuro y lo más claro que hay de verdad."""
    debajo = detras or [(0.0, 0.0, 0.0), (1.0, 1.0, 1.0)]
    out = []
    for f in ([c["isla"]] if forma == "islas" else [c["fondo"], c["fondo2"]]):
        r = rgb(f)
        out += [tuple(x * r[3] + d * (1 - r[3]) for x, d in zip(r[:3], dd)) for dd in debajo]
    return out


def fondo_detras(pixeles, lado, n=40):
    """Lo más oscuro y lo más claro del fondo de pantalla que queda tras la barra, [(r, g, b)] de 0 a 1,
    o None si no se sabe. `pixeles`: [(r, g, b)] de 0 a 255 de una imagen de n x n, por columnas
    (la misma que brillo_de_lado). A ese tamaño ya va promediado, como lo deja el acrílico.
    Se mira una décima parte de la pantalla."""
    if len(pixeles) != n * n or lado not in ("abajo", "arriba", "izquierda", "derecha"):
        return None
    b = max(1, n // 10)
    toca = {"abajo": lambda x, y: y >= n - b, "arriba": lambda x, y: y < b,
            "izquierda": lambda x, y: x < b, "derecha": lambda x, y: x >= n - b}[lado]
    franja = [tuple(k / 255 for k in p[:3]) for i, p in enumerate(pixeles) if toca(i // n, i % n)]
    return [min(franja, key=luz), max(franja, key=luz)] if franja else None


def ajustar(color, fondos, minimo):
    """El mismo tono con la luz justa para llegar a `minimo` contra todos los `fondos`:
    lo que menos se aleje del original, aclarando u oscureciendo. Si no se puede
    (un fondo transparente sobre negro y blanco), el que más se acerque."""
    if not color or not color.startswith("#") or not fondos:
        return color
    r = rgb(color)
    peor = lambda c: min(contraste(c, f) for f in fondos)          # noqa: E731
    if peor(r) >= minimo:
        return color
    h, l, s = colorsys.rgb_to_hls(*r[:3])
    minimo += 0.05                      # margen: al redondear a #RRGGBB se pierde un poco
    mejor, mejor_peor = None, -1.0
    for sentido in (-1, 1):
        for paso in range(1, 101):
            nl = l + sentido * paso / 100
            if not 0 <= nl <= 1:
                break
            c = colorsys.hls_to_rgb(h, nl, s)
            p = peor(c)
            if p >= minimo:
                if mejor is None or mejor_peor < minimo or paso < mejor[1]:
                    mejor, mejor_peor = (c, paso), p
                break
            if mejor_peor < minimo and p > mejor_peor:
                mejor, mejor_peor = (c, paso), p
    return _hex(*mejor[0], r[3]) if mejor else color


# El velo de la barra «Transparente» (0 %): blanco o casi negro, y cuánto tapa como poco.
VELO_CLARO, VELO_OSCURO = (1.0, 1.0, 1.0), (0.05, 0.06, 0.09)
VELO_MINIMO, VELO_MAXIMO = {True: 0.28, False: 0.32}, 0.9
ADORNO_CLARO = 0.28       # el paisaje (siluetas oscuras) bajo iconos oscuros, en una barra transparente y clara


def con_claros(t):
    """Sobre un fondo claro, los colores oscuros del tema, para toda la barra. Antes solo los ponía
    Grupo.qml: la píldora del centro, el dock y los tonos m3 seguían con letra blanca sobre blanco."""
    if not t.get("clara") or not t["coloresClaros"]:
        return t
    return {**t, "colores": {**t["colores"], **t["coloresClaros"]}}


# Rediseño accesible (5.1): el paisaje se queda al pie de la barra, bajo el texto. Las ramas de Sakura van por las
# esquinas y necesitan todo el alto.
PIE = 0.62
PIE_ENTERO = ("sakura",)


def con_lineas(t, detras=None):
    """El borde de cada pieza y las rayas entre grupos («linea»), a 3:1 con el fondo (WCAG 1.4.11), y cuánto
    alto ocupa el paisaje («pie»)."""
    c = t["colores"]
    if t.get("altoContraste"):
        return {**t, "linea": c["texto"], "pie": 1, "tinteActivo": 0.13}
    if t.get("velo") and detras:
        v = rgb(t["velo"])
        fondos = [_mezcla(d, v[:3], v[3]) for d in detras]
    else:
        fondos = fondos_reales(c, t["forma"], detras)
    linea = ajustar(_hex(*_mezcla(fondos[0], rgb(c["texto"])[:3], 0.35)), fondos, GRAFICO)
    # El nombre del programa activo va sobre su píldora: teñida lo que se pueda sin que el texto baje de 4,5:1.
    gris = t.get("id") in ("original", "minimo") or t.get("pixelado")
    texto = rgb(c["texto"])[:3]
    tinte, k = (texto, 0.13) if gris else (rgb(c.get("acento_grafico") or c["acento"])[:3], 0.22)
    while k > 0.02 and min(contraste(texto, _mezcla(f, tinte, k)) for f in fondos) < TEXTO:
        k = round(k - 0.01, 2)
    return {**t, "linea": linea, "pie": 1 if t.get("id") in PIE_ENTERO else PIE, "tinteActivo": k}


def con_velo(t, detras=None):
    """Transparente (0 %): el velo más fino con el que el texto llega a 4,5:1 sobre lo más oscuro y lo más
    claro que hay detrás. Con un fondo liso se queda en el de siempre; solo tapa más si hace falta.
    Sin saber lo de detrás (`detras` None), el de siempre: el contorno del texto ayuda."""
    if t.get("opacidad") != 0 or t.get("altoContraste"):
        return t
    # Un tema claro de por sí (Sakura de día) sobre un fondo oscuro: su letra es oscura, así que el velo, claro.
    clara = bool(t.get("clara")) or luz(rgb(t["colores"]["texto"])) < 0.2
    base, a = VELO_CLARO if clara else VELO_OSCURO, VELO_MINIMO[clara]
    texto = rgb(t["colores"]["texto"])[:3]
    while detras and a < VELO_MAXIMO and min(contraste(texto, _mezcla(d, base, a)) for d in detras) < TEXTO + 0.1:
        a = min(VELO_MAXIMO, a + 0.02)
    c = {**t["colores"]}
    fondos = [_mezcla(d, base, a) for d in detras or []]
    if fondos:
        c["tenue"] = ajustar(c["tenue"], fondos, TEXTO)
        c["acento_grafico"] = ajustar(c["acento"], fondos, GRAFICO)
        c["acento"] = ajustar(c["acento"], fondos, TEXTO)
        for k in ("acento2", "alerta", "medidor1", "medidor2", "medidor3"):
            if c.get(k):
                c[k] = ajustar(c[k], fondos, GRAFICO)
    # Estos ya van medidos: que Grupo.qml no los cambie otra vez por los del tema.
    claros = {**t["coloresClaros"], **{k: c[k] for k in t["coloresClaros"] if k in c}} if clara else t["coloresClaros"]
    if claros.get("acento") and c.get("acento_grafico"):
        claros = {**claros, "acento_grafico": c["acento_grafico"] if clara else claros["acento"]}
    out = {**t, "colores": c, "coloresClaros": claros, "clara": clara, "velo": _hex(*base, a),
           "adorno": min(t["adorno"], ADORNO_CLARO) if clara else t["adorno"]}
    out["m3"] = tonos_m3(out)
    return out


def con_accesible(t, detras=None):
    """Los colores del tema con el contraste que pide WCAG 2.1 AA (ver arriba). El texto
    con contorno (barra casi transparente) ya se lee por su contorno: ese no se toca.
    `detras` (fondo_detras): lo que hay de verdad tras una barra translúcida. Sin él se mide
    contra negro y blanco a la vez, y ahí ningún color con tono llega: todo acababa casi blanco."""
    c = dict(t["colores"])
    fondos = fondos_reales(c, t["forma"], detras)
    if not t.get("contorno"):
        c["texto"] = ajustar(c["texto"], fondos, TEXTO)
        c["tenue"] = ajustar(c["tenue"], fondos, TEXTO)
    # Las marcas que no son texto (la raya de la activa, el anillo, el progreso) solo piden 3:1:
    # con el acento de texto, en una barra translúcida se quedaban casi blancas.
    c["acento_grafico"] = ajustar(c["acento"], fondos, GRAFICO)
    c["acento"] = ajustar(c["acento"], fondos, TEXTO)            # también va como texto (reloj digital, «+N»)
    for k in ("acento2", "alerta", "medidor1", "medidor2", "medidor3"):
        if c.get(k):
            c[k] = ajustar(c[k], fondos, GRAFICO)
    # La isla dinámica va sobre el fondo del tema, opaco.
    isla = [tuple(rgb(c["fondo"])[:3])]
    for k, v in ISLA_FIJOS.items():
        c["isla_" + k] = ajustar(v, isla, GRAFICO)
    for k in ("acento", "alerta"):
        c["isla_" + k] = ajustar(c[k], isla, GRAFICO)
    c["isla_texto"] = ajustar(c["texto"], isla, TEXTO)
    c["isla_tenue"] = ajustar(c["tenue"], isla, TEXTO)
    claros = t["coloresClaros"]
    if claros.get("acento"):            # las piezas claras (Grupo.qml) ponen su acento encima: el gráfico, igual
        claros = {**claros, "acento_grafico": claros["acento"]}
    out = {**t, "colores": c, "coloresClaros": claros}
    out["m3"] = tonos_m3(out)
    return out


def _mezcla(a, b, k):
    """Mezcla dos colores RGB (0..1): `k=0` da `a`, `k=1` da `b`."""
    return tuple(x * (1 - k) + y * k for x, y in zip(a[:3], b[:3]))


def _sobre_rgb(c):
    """Texto de mayor contraste (#0A1220 o #FFFFFF) sobre `c`."""
    return "#0A1220" if contraste(c[:3], (0.04, 0.07, 0.13)) >= contraste(c[:3], (1.0, 1.0, 1.0)) else "#FFFFFF"


def tonos_m3(t):
    """Paleta tonal Material 3 Expressive (DankMaterialShell) derivada del tema actual.
    Funciona en modo oscuro, modo claro, opacidad 0% y alto contraste."""
    c = t["colores"]
    clara = bool(t.get("clara")) or luz(rgb(c["texto"])) < 0.25
    base_raw = rgb(c["fondo"])
    # Superficie sólida tonal para contenedores (incluso cuando la barra está al 0% transparente)
    neutro = (0.96, 0.97, 0.99) if clara else (0.08, 0.09, 0.13)
    surf = _mezcla(neutro, base_raw[:3], max(0.35, base_raw[3])) if base_raw[3] < 0.85 else base_raw[:3]
    hacia_arriba = (0.0, 0.0, 0.0) if clara else (1.0, 1.0, 1.0)
    prim = rgb(c.get("acento_grafico") or c["acento"])[:3]
    sec = rgb(c.get("acento2") or c["acento"])[:3]
    ter_raw = c.get("medidor2") or ("#0F766E" if clara else "#5EEAD4")
    ter = rgb(ter_raw)[:3]
    err = rgb(c.get("alerta") or ("#C42B1C" if clara else "#FF7B93"))[:3]

    if t.get("altoContraste"):
        s_hex = _hex(*surf)
        return {
            "surface": s_hex, "surfaceLow": s_hex, "surfaceMed": s_hex, "surfaceHigh": s_hex, "surfaceHighest": s_hex,
            "primary": c["acento"], "onPrimary": _sobre_rgb(prim),
            "primaryCont": c["acento"], "onPrimaryCont": _sobre_rgb(prim),
            "secondary": c["acento2"], "secondaryCont": s_hex, "onSecondaryCont": c["texto"],
            "tertiary": c["acento"], "tertiaryCont": s_hex, "onTertiaryCont": c["texto"],
            "error": c["alerta"], "onError": _sobre_rgb(err), "errorCont": s_hex, "onErrorCont": c["alerta"],
            "onSurface": c["texto"], "onSurfaceVar": c["texto"],
            "outline": c["texto"], "outlineSubtle": c["texto"], "spec": "transparent",
        }

    # Si `primary` es casi blanco/negro acromático (ej. Mínimo Glass), reducir su mezcla para evitar grises lavados.
    prim_sat = colorsys.rgb_to_hsv(*prim)[1]
    tinte_k = 1.0 if prim_sat > 0.18 else 0.25

    s_low = _mezcla(surf, hacia_arriba, 0.042 if not clara else 0.032)
    s_med = _mezcla(surf, hacia_arriba, 0.078 if not clara else 0.058)
    s_high = _mezcla(surf, hacia_arriba, 0.125 if not clara else 0.095)
    s_highest = _mezcla(surf, hacia_arriba, 0.185 if not clara else 0.14)
    # Tinte tonal M3 sutil hacia `primary` en las elevaciones
    s_low = _mezcla(s_low, prim, 0.035 * tinte_k)
    s_med = _mezcla(s_med, prim, 0.055 * tinte_k)
    s_high = _mezcla(s_high, prim, 0.075 * tinte_k)
    s_highest = _mezcla(s_highest, prim, 0.09 * tinte_k)

    p_cont = _mezcla(s_med, prim, (0.28 if not clara else 0.24) if prim_sat > 0.18 else (0.14 if not clara else 0.12))
    sec_cont = _mezcla(s_med, sec, 0.24 if not clara else 0.20)
    ter_cont = _mezcla(s_med, ter, 0.24 if not clara else 0.20)
    err_cont = _mezcla(s_low, err, 0.26 if not clara else 0.18)

    if t.get("pixelado"):
        outline = c.get("borde") or _hex(*hacia_arriba, 0.45)
        outline_subtle = _hex(*_mezcla(surf, prim, 0.45), 0.55)
        spec = "transparent"
    else:
        # Líneas suaves estilo Dank Material: borde exterior ~11 %, tarjetas/divisores interiores ~5.5 %
        tono_borde = _mezcla(hacia_arriba, prim, 0.30 if prim_sat > 0.18 else 0.0)
        outline = _hex(*tono_borde, 0.10 if clara else 0.12)
        outline_subtle = _hex(*tono_borde, 0.055 if clara else 0.06)
        spec = "#4DFFFFFF" if clara else "#12FFFFFF"
    return {
        "surface": _hex(*surf), "surfaceLow": _hex(*s_low), "surfaceMed": _hex(*s_med),
        "surfaceHigh": _hex(*s_high), "surfaceHighest": _hex(*s_highest),
        "primary": _hex(*prim), "onPrimary": _sobre_rgb(prim),
        "primaryCont": _hex(*p_cont), "onPrimaryCont": ajustar(_hex(*prim), [p_cont], TEXTO),
        "secondary": _hex(*sec), "secondaryCont": _hex(*sec_cont),
        "onSecondaryCont": ajustar(_hex(*sec), [sec_cont], TEXTO),
        "tertiary": _hex(*ter), "tertiaryCont": _hex(*ter_cont),
        "onTertiaryCont": ajustar(_hex(*ter), [ter_cont], TEXTO),
        "error": _hex(*err), "onError": _sobre_rgb(err), "errorCont": _hex(*err_cont),
        "onErrorCont": ajustar(_hex(*err), [err_cont], TEXTO),
        "onSurface": ajustar(c["texto"], [surf, s_highest], TEXTO), "onSurfaceVar": ajustar(c["tenue"], [surf, s_highest], TEXTO),
        "outline": outline, "outlineSubtle": outline_subtle, "spec": spec,
    }


def con_alto_contraste(t, hc):
    """Con un tema de contraste de Windows puesto: sus colores, opacos, sin paisajes,
    degradados ni transparencias (los elige la persona: no se ajustan)."""
    if not hc:
        return t
    c = dict(t["colores"])
    texto, fondo, acento = hc["texto"], hc["fondo"], hc["acento"]
    for k in ("fondo", "fondo2", "fondoBandeja"):
        c[k] = fondo
    c.update({"isla": fondo if t["forma"] == "islas" else "transparent", "texto": texto, "tenue": texto, "borde": texto,
              "acento": acento, "acento_grafico": acento, "acento2": acento, "alerta": hc["enlace"], "encima": "#40" + acento[1:],
              "medidor1": acento, "medidor2": acento, "medidor3": acento, "cava1": acento, "cava2": acento,
              "isla_texto": texto, "isla_tenue": texto, "isla_ok": acento, "isla_aviso": acento, "isla_acento": acento,
              "isla_alerta": hc["enlace"]})
    out = {**t, "colores": c, "coloresClaros": c, "fondoUrl": "", "fondo": "", "adorno": 0, "translucida": False,
           "opacidad": 100, "vidrio": False, "adapta": False, "dinamico": False, "contorno": False, "sombraReloj": False,
           "altoContraste": True, "borde": max(1, t.get("borde", 0))}
    out["m3"] = tonos_m3(out)
    return out


def base_de(t):
    """El color que se ve detrás del icono."""
    c = t["colores"]
    isla = rgb(c["isla"])
    if t["forma"] == "islas":
        return isla
    a, b = rgb(c["fondo"]), rgb(c["fondo2"])
    return tuple((x + y) / 2 for x, y in zip(a, b))


def predominante(t):
    """(tono, saturación) del color que manda en el tema, o None si no tiene."""
    for c in (base_de(t), rgb(t["colores"]["acento"])):
        h, s, v = colorsys.rgb_to_hsv(*c[:3])
        if c[3] > 0.5 and s >= 0.25 and v > 0.08:
            return h, s
    return None


def tonos_icono(tono, base):
    """Cuatro tonos del mismo color que destacan sobre `base`. `tono` es
    (matiz, saturación) o None para un gris."""
    h, s = tono or (0, 0)
    color = s > 0
    if luz(base) > 0.35:
        intentos = [(0.85, v) for v in (0.72, 0.64, 0.56, 0.48, 0.40, 0.32, 0.24, 0.16, 0.08)]
        grados = (1, 0.88, 0.88, 0.76)
    else:
        tope = min(0.60, max(0.30, s + 0.12))        # tan vivo como el tema
        intentos = [(tope, 1)] + [(x, 1) for x in (0.50, 0.40, 0.30, 0.20, 0.10, 0) if x < tope]
        grados = (1, 0.92, 0.92, 0.84)
    for sat, v in intentos:
        out = [colorsys.hsv_to_rgb(h, sat if color else 0, v * g) for g in grados]
        if min(contraste(x, base) for x in out) >= 3.1:      # 3, con margen para el redondeo
            break
    return ["#%02X%02X%02X" % tuple(round(x * 255) for x in c) for c in out]


def con_icono(t, tono):
    """El tema con su icono de Windows teñido. `tono` manda si no es None."""
    if t["vidrio"] or t["adapta"] or t["opacidad"] < 100:         # cambia según lo claro que sea el fondo
        oscura, clara = (0.12, 0.14, 0.18), (0.93, 0.93, 0.93)
        if t["opacidad"] < 100:
            tono = tono or predominante({**t, "colores": {**t["colores"], "fondo": "#FF000000", "fondo2": "#FF000000",
                                                          "isla": "#FF000000"}})
    else:
        oscura = clara = base_de(t)
        tono = tono or predominante(t)
    logo = t["logo"]
    return {**t, "logo": {**logo, "colores": tonos_icono(tono, oscura)},
            "logoClaros": tonos_icono(tono, clara)}


def alto_total(t):
    """Alto de la ventana. Los normales usan todo el hueco de la barra de Windows."""
    return t["alto"] + 2 * t["margen"] if t["compacto"] or t["vertical"] or t["dock"] or t.get("esSuperior") else NORMAL


# ----- Camaleón -------------------------------------------------------------

def _valor(clave, nombre):
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, clave) as k:
            return winreg.QueryValueEx(k, nombre)[0]
    except OSError:
        return ""


def _buscar(d, clave):
    if isinstance(d, dict):
        if clave in d:
            return d[clave]
        for v in d.values():
            r = _buscar(v, clave)
            if r is not None:
                return r
    return None


def imagen_wallpaper_engine():
    """La vista previa del fondo elegido en Wallpaper Engine, o ""."""
    exe = _valor(r"Software\WallpaperEngine", "installPath")
    try:
        with open(os.path.join(os.path.dirname(exe), "config.json"), encoding="utf-8") as f:
            elegidos = _buscar(json.load(f), "selectedwallpapers") or {}
        for e in elegidos.values():
            archivo = e.get("file") if isinstance(e, dict) else None
            for p in ("preview.jpg", "preview.png", "preview.gif"):
                ruta = os.path.join(os.path.dirname(archivo or ""), p)
                if archivo and os.path.exists(ruta):
                    return ruta
    except (OSError, ValueError, AttributeError):
        pass
    return ""


def imagen_fondo(wallpaper_engine):
    if wallpaper_engine:
        ruta = imagen_wallpaper_engine()
        if ruta:
            return ruta
    ruta = _valor(r"Control Panel\Desktop", "WallPaper")
    return ruta if ruta and os.path.exists(ruta) else ""


def con_acento_fondo(t, pal):
    """Solo el acento y el segundo acento sacados del fondo de pantalla (`pal`, de paleta());
    el fondo, el texto y el dibujo del tema no cambian. El contraste lo pone después
    con_accesible. Los temas camaleón ya llevan toda la paleta."""
    if t["dinamico"] or not pal.get("acento"):
        return t
    col = {**t["colores"], "acento": pal["acento"], "acento2": pal.get("acento2") or pal["acento"]}
    claros = dict(t["coloresClaros"])
    if claros.get("acento"):          # las piezas claras: el mismo color, oscurecido lo justo para leerse
        fondo = rgb(claros.get("fondo") or "#FFFFFF")
        claros["acento"] = _legible(pal["acento"], fondo)
        if claros.get("acento2"):
            claros["acento2"] = _legible(pal.get("acento2") or pal["acento"], fondo)
    return {**t, "colores": col, "coloresClaros": claros}


def paleta(pixeles):
    """Colores del tema a partir de [(r, g, b)]: fondo muy oscuro y casi opaco
    del tono vivo más presente, para que se lea sobre cualquier imagen."""
    if not pixeles:
        return {}
    cubos = {}
    for p in pixeles:
        ph, ps, pv = colorsys.rgb_to_hsv(*(x / 255 for x in p))
        peso = ps * pv
        if peso > 0.12:
            c = cubos.setdefault(int(ph * 24) % 24, [0, 0])
            c[0] += peso
            c[1] += ph * peso
    orden = sorted(cubos.values(), key=lambda c: -c[0])
    tonos = [c[1] / c[0] for c in orden]
    uno = tonos[0] if tonos else 0
    # El segundo, el más presente que sea claramente otro color.
    dos = next((t for c, t in zip(orden, tonos) if 0.14 < abs(t - uno) < 0.86 and c[0] > orden[0][0] * 0.08),
               uno + 0.45)
    sat = 1 if tonos else 0.08              # fondo gris: casi sin color

    def color(h, s, v, alfa=255):
        return "#%02X%02X%02X%02X" % ((alfa,) + tuple(round(x * 255) for x in colorsys.hsv_to_rgb(h % 1, s * sat, v)))

    return {"fondo": color(uno, 0.50, 0.11, 242), "fondo2": color(uno, 0.50, 0.15, 242),
            "isla": color(uno, 0.48, 0.14, 236), "borde": color(uno, 0.55, 0.85, 150),
            "texto": color(uno, 0.05, 0.99), "tenue": color(uno, 0.16, 0.84),
            "acento": color(uno, 0.55, 1.0), "acento2": color(dos, 0.55, 1.0), "encima": color(uno, 0.55, 1.0, 50),
            "medidor1": color(uno, 0.55, 1.0), "medidor2": color(dos, 0.55, 1.0),
            "medidor3": color((uno + dos) / 2, 0.45, 1.0), "tono": (uno, 1) if tonos else None}
