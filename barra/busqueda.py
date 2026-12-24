"""La búsqueda de Alt+Espacio (qml/Buscador.qml): lo que ve QML como `busqueda`.

Los resultados son los de barra/buscador.py (programas, ventanas abiertas, Configuración, archivos recientes,
cuentas, unidades, órdenes) más tus temas y las carpetas de siempre. Todo es local. Sale con los colores del
tema y con la forma de la disposición: plana en Omarchy, redondeada en las demás (temas.colores_buscador).
"""
import os
import subprocess

from PySide6.QtCore import Property, QFileInfo, QObject, Signal, Slot

from . import buscador, inicio, registro, temas

# Cómo se llama cada resultado a la derecha de su fila, y su símbolo (qml/Simbolos.js) si no trae icono.
TIPOS = {"app": ("Programa", "apps"), "ventana": ("Ventana abierta", "ventana"), "ajuste": ("Ajuste", "ajustes"),
         "reciente": ("Archivo", "archivo"), "carpeta": ("Carpeta", "carpeta"), "cuenta": ("Cálculo", "cuenta"),
         "archivos": ("Explorador", "buscar"), "tema": ("Tema", "tema"), "temporizador": ("Temporizador", "reloj"),
         "espacio": ("Espacio", "espacio"), "guardar_espacio": ("Espacio", "guardar"), "orden": ("Orden", "rutinas"),
         "ajustes_barra": ("Ajuste", "barra"), "concentracion": ("Modo", "luna")}
# Lo que hace Intro, en los que no abren algo: debajo del nombre.
HACE = {"cuenta": "Intro copia el resultado", "temporizador": "Intro lo empieza", "orden": "Intro lo hace",
        "concentracion": "Intro lo activa o lo quita", "espacio": "Intro abre sus programas"}
MAX = 7


def con_extras(res, texto, lista_temas=()):
    """Los resultados con las carpetas y los temas que se parecen, antes de «Buscar en los archivos»."""
    consulta = buscador.normalizar(texto.strip())
    if len(consulta) < 2:
        return res[:MAX - 1] + res[-1:] if len(res) > MAX else res
    extras = [(buscador.puntuar(consulta, n, "carpeta"), {"tipo": "carpeta", "id": r, "nombre": n, "detalle": ""})
              for _, n, _, r in inicio.CARPETAS]
    extras += [(buscador.puntuar(consulta, n, "tema"), {"tipo": "tema", "id": k, "nombre": "Tema " + n, "detalle": ""})
               for k, n in lista_temas]
    extras = [r for p, r in sorted(extras, key=lambda x: -x[0]) if p >= 50]
    fin = [r for r in res if r["tipo"] == "archivos"]
    resto = [r for r in res if r["tipo"] != "archivos"]
    # Lo que ya salía conserva su sitio; si todo lo de antes se parece menos (letras sueltas), los extras primero.
    fuerte = [r for r in resto if r["tipo"] not in ("app", "ventana", "ajuste", "reciente")
              or buscador.puntuar(consulta, r["nombre"]) >= 50]
    flojo = [r for r in resto if r not in fuerte]
    return (fuerte[:MAX - 1 - min(len(extras), 2)] + extras + flojo)[:MAX - len(fin)] + fin


class Busqueda(QObject):
    cambio = Signal()
    aspectoCambio = Signal()

    def __init__(self, barra):
        super().__init__()
        self.barra = barra
        self._texto, self._res, self._filas, self._archivos = "", [], [], []
        barra.temaCambio.connect(self.aspectoCambio)

    aspecto = Property("QVariantMap", lambda self: temas.colores_buscador(self.barra._get_tema()), notify=aspectoCambio)
    filas = Property("QVariantList", lambda self: self._filas, notify=cambio)

    def leer(self):
        """Al abrirse: los archivos recientes de ahora y lo que más usas."""
        try:
            self._archivos = buscador.recientes()
        except Exception:
            registro.fallo("búsqueda: recientes")
            self._archivos = []
        self.buscar("")

    @Slot(str)
    def buscar(self, texto):
        b = self.barra
        self._texto = texto
        ventanas = [{"id": str(i["hwnd"]), "nombre": i["nombre"], "titulo": i["titulo"], "icono": i["icono"]}
                    for i in b._ventanas_info]
        try:
            res = buscador.resultados(texto, b._apps_lista, b.ajustes["lanzados"], ventanas, b.ajustes["pomodoro"],
                                      [e["nombre"] for e in b.ajustes["espacios"]], self._archivos)
            if texto.strip():
                res = con_extras(res, texto, [(k, t["nombre"]) for k, t in b.temas.items()])
            elif not res:                      # recién instalada, sin nada usado todavía: los primeros programas
                res = [{"tipo": "app", **a, "detalle": ""} for a in b._apps_lista[:6]]
            self._res = res[:MAX]
        except Exception:
            registro.fallo("búsqueda")
            self._res = []
        self._filas = [self._fila(n, r) for n, r in enumerate(self._res)]
        self.cambio.emit()

    def _fila(self, n, r):
        tipo, simbolo = TIPOS.get(r["tipo"], ("", "buscar"))
        nombre, detalle, icono = r["nombre"], HACE.get(r["tipo"], ""), ""
        if r["tipo"] == "ventana":
            icono = r.get("icono", "")
        elif r["tipo"] in ("app", "reciente"):
            try:
                img = self.barra._icono_resultado(r)
                if img is not None and not img.isNull():
                    self.barra.almacen.poner(f"busqueda-{n}", img)
                    icono = self.barra.almacen.url(f"busqueda-{n}")
            except Exception:
                registro.fallo("búsqueda: icono")
        if r["tipo"] == "reciente":            # en qué carpeta está
            detalle = os.path.basename(os.path.dirname(QFileInfo(r["id"]).symLinkTarget().replace("/", "\\")))
        elif r["tipo"] == "cuenta":
            nombre = nombre.removeprefix("= ")
        elif r["tipo"] == "tema" and r["id"] == self.barra._elegido:
            detalle = "El de ahora"
        return {"nombre": nombre, "detalle": detalle, "tipo": tipo, "simbolo": simbolo, "icono": icono}

    @Slot(int)
    def usar(self, i):
        if not 0 <= i < len(self._res):
            return
        r = self._res[i]
        if r["tipo"] == "tema":                # sin cerrar: se ve al momento
            self.barra.poner_tema(r["id"])
            self.buscar(self._texto)
            return
        self.barra.cerrar_busqueda()
        try:
            if r["tipo"] == "carpeta":
                subprocess.Popen(["explorer.exe", r["id"]], creationflags=inicio.SIN_CONSOLA)
            else:
                buscador.abrir(r)
                self.barra._usado(r)
        except OSError:
            registro.fallo("búsqueda: abrir un resultado")
