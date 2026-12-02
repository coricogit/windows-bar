"""Preajustes del menú (Tema → Preajustes): varios ajustes de una vez, y «El tuyo» para volver.

Al pasar de lo tuyo a un preajuste se guarda una copia de lo que tenías en «mi_preajuste»;
«El tuyo» la devuelve. Si después de un preajuste cambias algo a mano, eso pasa a ser lo
tuyo (ya no coincide con ningún preajuste)."""
import copy

# Lo que toca un preajuste (y lo que se guarda para volver).
CLAVES = ("tema", "auto", "formatos", "widgets", "sistema", "cava", "esconder", "animaciones", "prisma", "reloj_vivo",
          "anillo_reloj", "modo_juego")

PREAJUSTES = {
    "sereno": {"nombre": "Sereno", "detalle": "Mínimo y sin widgets",
               "tema": "minimo", "formato": "isla_compacta", "widgets": False, "sistema": False, "cava": False,
               "animaciones": "suaves", "prisma": False, "reloj_vivo": False, "anillo_reloj": False, "esconder": False},
    "productivo": {"nombre": "Productivo", "detalle": "Medidores y avisos en la hora",
                   "tema": "tokyo", "formato": "tema", "widgets": True, "sistema": True, "cava": False,
                   "animaciones": "suaves", "prisma": False, "reloj_vivo": True, "anillo_reloj": True, "esconder": False},
    "juego": {"nombre": "Juego", "detalle": "Píxel, dock y Prisma",
              "tema": "pixel", "formato": "dock", "widgets": True, "sistema": True, "cava": True,
              "animaciones": "completas", "prisma": True, "reloj_vivo": True, "anillo_reloj": False, "esconder": True,
              "modo_juego": True},
}
SIMPLES = ("widgets", "sistema", "cava", "animaciones", "prisma", "reloj_vivo", "anillo_reloj", "esconder", "modo_juego")


def cambios(k, temas):
    """Los cambios del preajuste `k` como los usa la vista previa del menú: [[ruta, valor], ...]."""
    p = PREAJUSTES[k]
    out = []
    if p["tema"] in temas:
        out += [["tema", p["tema"]], ["auto", False], ["formatos." + p["tema"], p["formato"]]]
    out += [[c, p[c]] for c in SIMPLES if c in p]
    return out


def actual(a, temas):
    """El preajuste que coincide con los ajustes `a`, o "" (lo tuyo)."""
    for k, p in PREAJUSTES.items():
        if p["tema"] in temas and a["tema"] == p["tema"] and not a["auto"] \
                and a["formatos"].get(p["tema"], "tema") == p["formato"] and all(a[c] == p[c] for c in SIMPLES if c in p):
            return k
    return ""


def foto(a):
    """Lo de `a` que toca un preajuste, para volver."""
    return {c: copy.deepcopy(a[c]) for c in CLAVES}


def aplicar(a, k, temas):
    """Los ajustes nuevos (una copia) tras elegir `k` ("tuyo" o un preajuste)."""
    n = copy.deepcopy(a)
    ahora = actual(a, temas)
    if k == "tuyo":
        if ahora and a.get("mi_preajuste"):
            n.update(copy.deepcopy({c: v for c, v in a["mi_preajuste"].items() if c in CLAVES}))
        return n
    if k not in PREAJUSTES or ahora == k:
        return n
    if not ahora:                       # se deja lo tuyo: se guarda para poder volver
        n["mi_preajuste"] = foto(a)
    for ruta, valor in cambios(k, temas):
        if ruta.startswith("formatos."):
            n["formatos"] = {**n["formatos"], ruta.split(".", 1)[1]: valor}
        else:
            n[ruta] = valor
    return n


def resumen(a, temas, formatos):
    """Una línea para «El tuyo»: «Original · Dock · Prisma»."""
    t = temas.get(a["tema"], {}).get("nombre", a["tema"])
    partes = [t, formatos.get(a["formatos"].get(a["tema"], "tema"), "")]
    if a.get("prisma"):
        partes.append("Prisma")
    return " · ".join(x for x in partes if x)
