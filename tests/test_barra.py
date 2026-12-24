"""py -m unittest discover -s tests   (no toca la barra de Windows)"""
import ctypes
import json
import os
import shutil
import struct
import sys
import tempfile
import time
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from barra import firma, registro  # noqa: E402
from barra import actividades, paneles, reposo, actualizar, ajustes, apps, arranque, audio, encaje, atajos, atencion, buscador, iconos, tiempo, bandeja, cielo, instalado, isla, programas, red, saltos, sistema, sitio, temas, vidrio, vigilante, vista, win  # noqa: E402


def menu_ajustes_aplicar(a, cambios):
    from barra import menu
    return menu.aplicar(a, cambios)


def aviso(msg, hwnd=0x1234, uid=7, flags=7, tip="Hola", version=0, estado=0, mascara=0):
    d = bytearray(964)
    struct.pack_into("<8I", d, 0, bandeja.SIGNATURE, msg, 956, hwnd, uid, flags, 0x401, 0x99)
    d[32:32 + len(tip) * 2] = tip.encode("utf-16-le")
    struct.pack_into("<II", d, 288, estado, mascara)
    struct.pack_into("<I", d, 808, version)
    return bytes(d)


class Bandeja(unittest.TestCase):
    def test_lee_el_mensaje(self):
        n = bandeja.parse(aviso(0, tip="Ñandú"))
        self.assertEqual((n["hwnd"], n["uid"], n["callback"], n["tip"]), (0x1234, 7, 0x401, "Ñandú"))

    def test_ignora_lo_que_no_es(self):
        self.assertIsNone(bandeja.parse(b""))
        self.assertIsNone(bandeja.parse(b"\0" * 964))

    def test_ciclo(self):
        ic = bandeja.Icons()
        k = ic.apply(bandeja.parse(aviso(0)))
        ic.apply(bandeja.parse(aviso(4, version=4)))
        self.assertEqual(ic.items[k]["version"], 4)
        ic.apply(bandeja.parse(aviso(1, flags=4, tip="Nuevo")))
        self.assertEqual((ic.items[k]["tip"], ic.items[k]["callback"]), ("Nuevo", 0x401))
        ic.apply(bandeja.parse(aviso(1, flags=8, estado=1, mascara=1)))
        self.assertTrue(ic.items[k]["hidden"])
        self.assertEqual(ic.apply(bandeja.parse(aviso(2))), k)
        self.assertEqual(ic.items, {})

    def test_progreso(self):
        p, V, E = bandeja.Progreso(), bandeja.PROGRESO_VALOR, bandeja.PROGRESO_ESTADO
        self.assertIsNone(p.aviso(E, 7, 0))                     # quitar lo que no había: nada
        self.assertEqual(p.aviso(E, 7, 2), {"op": "progreso", "hwnd": 7, "estado": "normal", "valor": 0})
        self.assertEqual(p.aviso(V, 7, 19660)["valor"], 30)     # 30 de 100, como llega de Windows
        self.assertIsNone(p.aviso(V, 7, 19661))                 # mismo tanto por ciento: no se repite
        self.assertEqual(p.aviso(V, 7, 65535)["valor"], 100)
        self.assertEqual(p.aviso(E, 7, 8)["estado"], "pausa")
        self.assertEqual(p.aviso(E, 7, 4)["estado"], "error")
        self.assertEqual(p.aviso(V, 9, 32767)["estado"], "normal")   # valor sin estado: normal
        self.assertEqual(p.aviso(E, 7, 0), {"op": "progreso", "hwnd": 7, "estado": "", "valor": 0})
        self.assertNotIn(7, p.ventanas)
        self.assertEqual(p.olvidar(lambda h: False), [{"op": "progreso", "hwnd": 9, "estado": "", "valor": 0}])
        self.assertEqual(p.ventanas, {})

    def test_marcas(self):
        m = bandeja.Marcas()
        self.assertIsNone(m.aviso(7, ""))                       # quitar lo que no había: nada
        self.assertEqual(m.aviso(7, "AAAA"), {"op": "marca", "hwnd": 7, "pixels": "AAAA"})
        self.assertIsNone(m.aviso(7, "AAAA"))                   # la misma: no se repite
        self.assertEqual(m.aviso(7, "BBBB")["pixels"], "BBBB")
        self.assertEqual(m.aviso(7, ""), {"op": "marca", "hwnd": 7, "pixels": ""})
        m.aviso(9, "CCCC")
        self.assertEqual(m.olvidar(lambda h: False), [{"op": "marca", "hwnd": 9, "pixels": ""}])
        self.assertEqual(m.ventanas, {})
        self.assertEqual(bandeja.SUPERPUESTO, 0x400 + 79)

    def test_mensajes_de_clic(self):
        self.assertEqual(win.tray_messages(True, 4), [0x204, 0x205, 0x7B])
        self.assertEqual(win.tray_messages(False, 0), [0x201, 0x202])


class Temas(unittest.TestCase):
    def test_los_que_hay(self):
        ts = list(temas.cargar((temas.RAIZ,)))
        self.assertEqual(sorted(ts), ["aurora", "bosque", "catppuccin", "gruvbox", "minimo", "nord", "original", "pixel", "sakura", "tokyo"])

    def test_caben_y_tienen_colores(self):
        for ident, t in temas.cargar().items():
            self.assertLessEqual(t["alto"] + t["margen"], 48, ident)
            for c in temas.BASE["colores"]:
                self.assertIn(c, t["colores"], ident)
            self.assertTrue(not t["fondo"] or t["fondoUrl"], ident)

    def test_formatos(self):
        # Un solo formato, el dock: una pieza flotante, iconos grandes con lupa.
        self.assertEqual(list(temas.FORMATOS), ["dock"])
        for ident, t in temas.cargar().items():
            n = temas.con_formato(t)
            self.assertEqual((n["forma"], n["unica"], n["dock"], n["compacto"]), ("islas", True, True, False), ident)
            self.assertLessEqual(n["alto"] + n["margen"], temas.alto_total(n), ident)
            self.assertNotIn(n["indicador"], ("linea", "relleno"), ident)
        self.assertEqual(temas.alto_total(temas.con_formato(temas.cargar()["original"])), 60)

    def test_compacta_y_logo_de_windows(self):
        # Compacta (2.2): el dock de 52 px ocupa 60, en todos los temas; el logo, el de siempre.
        for ident, t in temas.cargar().items():
            n = temas.con_compacta(temas.con_formato(t), True)
            self.assertEqual(temas.alto_total(n), 60, ident)
            self.assertLess(n["icono"], n["alto"], ident)
            self.assertEqual(temas.con_compacta(temas.con_formato(t), False)["alto"], 54, ident)
            self.assertEqual(temas.con_logo_windows(t, True)["logo"]["colores"], temas.LOGO_WINDOWS["colores"], ident)
            self.assertEqual(temas.con_logo_windows(t, False)["logo"], t["logo"], ident)

    def test_maqueta(self):
        # 2.2: igual que la maqueta en todos los temas: una píldora (2.3.2: 56 px en total, algo más que los 48 de
        # la barra de Windows, con lo de dentro más pequeño que ella), Inicio y programas, la isla,
        # el chip de Wi-Fi y sonido y la hora; sin tiempo, medidores ni Vista de tareas.
        for ident, t in temas.cargar().items():
            n = temas.con_maqueta(temas.con_alineacion(temas.con_formato(t), True))
            self.assertTrue(n["maqueta"], ident)
            self.assertEqual(temas.alto_total(n), 56, ident)
            self.assertLess(n["botonMq"], n["alto"], ident)
            self.assertLess(n["icono"], n["botonMq"], ident)
            self.assertLessEqual(n["botonMq"], n["pasoMq"], ident)
            self.assertLess(n["circuloMq"], n["chipMq"], ident)
            self.assertEqual(n["modulos"]["centro"], [["inicio", "tareas"]], ident)
            self.assertEqual(n["modulos"]["derecha"][0], ["isla"], ident)
            self.assertEqual(n["modulos"]["derecha"][-1], ["reloj"], ident)
            todos = {x for grupos in n["modulos"].values() for g in grupos for x in g}
            self.assertFalse({"widgets", "sistema", "vista", "buscar"} & todos, ident)
            self.assertEqual(n["radioBoton"], round(n["radio"] * 0.7), ident)
            self.assertEqual(temas.con_maqueta({**n, "vertical": True, "maqueta": False})["maqueta"], False, ident)

    def test_miniaturas_del_dock(self):
        # El principio del dock, 6 veces más ancho que alto (PROPORCION_TEMA en barra.pyw).
        from PySide6.QtGui import QImage
        for ident, t in temas.cargar().items():
            img = QImage(os.path.join(t["carpeta"], "miniatura.png"))
            self.assertFalse(img.isNull(), ident)
            self.assertEqual(img.width(), 6 * img.height(), ident)

    def test_formatos_antiguos(self):
        t = temas.cargar()["original"]
        for viejo, nuevo in temas.ANTIGUOS.items():
            self.assertNotIn(viejo, temas.FORMATOS)
            self.assertEqual(nuevo, "dock")
            self.assertEqual(temas.con_formato(t, viejo), temas.con_formato(t))
        a = ajustes.normalizar({"formatos": {"tokyo": "burbujas", "bosque": "dock_mini"}, "formato": "pestana"},
                               temas.cargar(), temas.FORMATOS)
        self.assertEqual(a["formatos"], {})          # ya no decide nada

    def test_barra_unica(self):
        t = temas.cargar()
        viejo = {"tema": "tokyo", "auto": True, "opacidades": {"tokyo": 40}, "formatos": {"tokyo": "dock"},
                 "medidores_mini": False, "disenos": {"hora": "pastilla"}, "variantes": {"tokyo": "storm"}}
        a = ajustes.normalizar(viejo, t, temas.FORMATOS)
        self.assertEqual((a["tema"], a["auto"], a["opacidad"], a["formatos"], a["medidores_mini"], a["disenos"], a["variantes"]),
                         ("tokyo", False, 40, {}, True, {}, {}))          # el tema se queda
        # una sola vez: lo que elijas después se queda
        b = ajustes.normalizar({**a, "medidores_mini": False, "opacidad": 90}, t, temas.FORMATOS)
        self.assertEqual((b["medidores_mini"], b["opacidad"]), (False, 90))

    def test_estilo_del_dock(self):
        # Una vez: cápsulas y rayas entre grupos. Después, lo que elijas se queda.
        t = temas.cargar()
        a = ajustes.normalizar({"tema": "tokyo", "barra_unica": True, "capsulas": False, "separar": False}, t, temas.FORMATOS)
        self.assertEqual((a["capsulas"], a["separar"], a["dock_estilo"]), (True, True, True))
        b = ajustes.normalizar({**a, "capsulas": False}, t, temas.FORMATOS)
        self.assertFalse(b["capsulas"])

    def test_pildora_otra_vez(self):
        # 2.3: una vez, vuelve la píldora (aunque tuvieras las islas) y un solo panel y calendario;
        # después, si eliges las islas, se quedan.
        t = temas.cargar()
        a = ajustes.normalizar({"tema": "tokyo", "dock_islas": True, "panel": "lista", "calendario": "hoy"}, t, temas.FORMATOS)
        self.assertEqual((a["dock_islas"], a["pildora_2_3"], a["panel"], a["calendario"]), (False, True, "tarjetas", "tarjeta"))
        b = ajustes.normalizar({**a, "dock_islas": True}, t, temas.FORMATOS)
        self.assertTrue(b["dock_islas"])

    def test_paleta(self):
        p = temas.paleta([(200, 30, 30)] * 50 + [(20, 20, 20)] * 50)
        r, g, b = (int(p["acento"][i:i + 2], 16) for i in (3, 5, 7))
        self.assertTrue(r > g and r > b)
        self.assertEqual(temas.paleta([]), {})
        self.assertIn("acento", temas.paleta([(90, 90, 90)] * 10))


def _rgb(c):
    c = c.lstrip("#")
    return [int(c[-6:][i:i + 2], 16) / 255 for i in (0, 2, 4)]


def _alfa(c):
    return int(c[1:3], 16) / 255 if len(c) == 9 else 1


def _lum(rgb):
    v = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb]
    return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]


def contraste(a, b):
    x, y = sorted((_lum(a) + 0.05, _lum(b) + 0.05))
    return y / x


class Contraste(unittest.TestCase):
    def revisar(self, col, fondos, nombre, con_tenue=True):
        for f in fondos:
            for detras in (0, 1):          # escritorio negro o blanco
                base = [x * _alfa(f) + detras * (1 - _alfa(f)) for x in _rgb(f)]
                self.assertGreaterEqual(contraste(_rgb(col["texto"]), base), 4.5, (nombre, f, detras))
                if con_tenue:
                    self.assertGreaterEqual(contraste(_rgb(col["tenue"]), base), 4.2, (nombre, "tenue", f, detras))

    def test_temas_y_momentos(self):
        for ident, t in temas.cargar().items():
            if t["vidrio"] or t["adapta"] or t["dinamico"]:
                continue
            for m in cielo.MOMENTOS:
                c = temas.con_momento(t, m)["colores"]
                self.revisar(c, [c["isla"]] if t["forma"] == "islas" else [c["fondo"], c["fondo2"]], (ident, m))

    def test_camaleon(self):
        import random
        azar = random.Random(3)
        casos = [[tuple(azar.randrange(256) for _ in range(3)) for _ in range(60)] for _ in range(40)]
        casos += [[(255, 255, 255)] * 9, [(0, 0, 0)] * 9, [(250, 240, 20)] * 9, [(20, 20, 250)] * 9]
        for pix in casos:
            c = temas.paleta(pix)
            self.revisar(c, [c["isla"], c["fondo"]], "camaleon")
            self.assertGreater(contraste(_rgb(c["acento"]), _rgb(c["isla"])), 4)


class Opacidad(unittest.TestCase):
    def test_solo_los_translucidos(self):
        t = temas.cargar()["original"]
        self.assertIs(temas.con_opacidad(t, 100, 0.5), t)

    def test_baja_sin_llegar_a_cero(self):
        for f in temas.FORMATOS:
            t = temas.con_formato(temas.cargar()["original"], f)
            for k in ("fondo", "isla"):
                v = [temas.rgb(temas.con_opacidad(t, n, 0.3)["colores"][k])[3] for n in sorted(temas.OPACIDADES)]
                if v[-1]:
                    self.assertEqual(v, sorted(v))
                    self.assertGreater(v[0], 0)          # con 0, Windows dejaría pasar los clics

    def test_se_lee_sobre_cualquier_fondo(self):
        for f in ("dock",):
            t = temas.con_formato(temas.cargar()["original"], f)
            for n in temas.OPACIDADES:
                for i in range(101):
                    d = temas.con_opacidad(t, n, i / 100)
                    c = {**d["colores"], **(d["coloresClaros"] if d["clara"] else {})}
                    a = temas.alfa_de(n)
                    gris = [0x1C / 255 * a + i / 100 * (1 - a)] * 3
                    self.assertGreater(contraste(_rgb(c["texto"]), gris), 3.8, (f, n, i))
                    self.assertGreater(contraste(_rgb(c["tenue"]), gris), 3, (f, n, i))

    def test_brillo_de_lado(self):
        pix = [(255, 255, 255) if y >= 36 else (0, 0, 0) for x in range(40) for y in range(40)]
        b = temas.brillo_de_lado
        self.assertAlmostEqual(b(pix, "abajo"), 1)
        self.assertAlmostEqual(b(pix, "arriba"), 0)
        self.assertAlmostEqual(b(pix, "izquierda"), 0.1)
        self.assertEqual(b([], "abajo"), 0.3)

    def test_ajuste(self):
        for v, sale in ((50, 50), (-3, 0), (900, 100), ("x", 70), (None, 70)):
            self.assertEqual(ajustes.normalizar({"opacidad": v}, {"tokyo": 1}, temas.FORMATOS)["opacidad"], sale)


class ComoWindows(unittest.TestCase):
    T = temas.cargar((temas.RAIZ,))["original"]
    ACENTOS = ("#EC968E", "#FF0000", "#000000", "#FFFFFF", "#FFFF00", "#0000FF", "#808080")

    def test_lee(self):
        claro, a, b = temas.apariencia_windows()
        self.assertIn(claro, (True, False))
        for c in (a, b):
            self.assertTrue(c == "" or len(c) == 7)

    def test_solo_original(self):
        for ident, t in temas.cargar((temas.RAIZ,)).items():
            self.assertEqual(temas.con_windows(t, (True, "#FF0000", "#FF0000")) is t, ident not in ("original", "minimo"))

    def test_cualquier_acento_destaca(self):
        for claro in (True, False):
            for a in self.ACENTOS:
                c = temas.con_windows(self.T, (claro, a, a))["colores"]
                self.assertGreaterEqual(temas.contraste(temas.rgb(c["acento"]), temas.rgb(c["fondo"])), 3, (claro, a))
                Contraste.revisar(self, c, [c["fondo"]], (claro, a))
        self.assertEqual(temas.con_windows(self.T, (False, "", ""))["colores"]["acento"], self.T["colores"]["acento"])

    def test_se_lee_con_cualquier_opacidad(self):
        for claro in (True, False):
            for f in ("dock",):
                for n in temas.OPACIDADES:
                    for i in range(0, 101, 4):
                        x = temas.con_windows_y_opacidad(self.T, (claro, "#EC968E", "#BB2D2D"), f, n, i / 100)
                        c = {**x["colores"], **(x["coloresClaros"] if x["clara"] else {})}
                        fondo = temas.rgb(c["isla"])
                        visto = [a * temas.alfa_de(n) + i / 100 * (1 - temas.alfa_de(n)) for a in fondo[:3]]
                        self.assertGreater(contraste(_rgb(c["texto"]), visto), 3.8, (claro, f, n, i))


class Icono(unittest.TestCase):
    def test_destaca_en_todos(self):
        for ident, t in temas.cargar().items():
            for m in cielo.MOMENTOS:
                for f in temas.FORMATOS:
                    n = temas.con_icono(temas.con_formato(temas.con_momento(t, m), f), None)
                    if not (n["vidrio"] or n["adapta"] or n["dinamico"]):
                        for c in n["logo"]["colores"]:
                            self.assertGreaterEqual(temas.contraste(temas.rgb(c), temas.base_de(n)), 3, (ident, m, f))

    def test_cualquier_color(self):
        for i in range(24):
            for base in ((0.02, 0.02, 0.03), (0.95, 0.95, 0.9), (0.45, 0.7, 0.9), (0.4, 0.2, 0.4)):
                for tono in ((i / 24, 1), None):
                    c = temas.tonos_icono(tono, base)
                    self.assertEqual(len(c), 4)
                    self.assertGreaterEqual(min(temas.contraste(temas.rgb(x), base) for x in c), 3, (i, base))

class Arranque(unittest.TestCase):
    def test_orden(self):
        self.assertIn("barra.pyw", arranque.orden())
        self.assertTrue(os.path.exists(arranque.BARRA))
        self.assertIn(arranque.activo(), (True, False))

    def test_desactivada(self):
        self.assertTrue(arranque.desactivada(bytes([3] + [0] * 11)))
        self.assertFalse(arranque.desactivada(bytes([2] + [0] * 11)))
        self.assertFalse(arranque.desactivada(None))

    def test_vuelve_si_la_borran(self):
        self.assertEqual(arranque.decidir("si", None, "x", False), ("si", True))
        self.assertEqual(arranque.decidir("no", None, "x", False), ("no", False))

    def test_respeta_al_usuario(self):
        # Apagada en el Administrador de tareas: se deja así y se recuerda.
        self.assertEqual(arranque.decidir("si", "x", "x", True), ("no", False))
        # La entrada es de otra copia (la instalada): no se toca.
        self.assertEqual(arranque.decidir("si", "otra", "x", False), ("si", False))

    def test_aprende_la_primera_vez(self):
        self.assertEqual(arranque.decidir("", "x", "x", False), ("si", False))
        self.assertEqual(arranque.decidir("", None, "x", False), ("no", False))
        self.assertEqual(arranque.decidir("", "x", "x", True), ("no", False))


class Reposo(unittest.TestCase):
    def test_corriente(self):
        self.assertEqual(reposo.corriente(None), reposo.ENCHUFE)
        self.assertEqual(reposo.corriente((True, False)), reposo.ENCHUFE)
        self.assertEqual(reposo.corriente((False, False)), reposo.BATERIA)
        self.assertEqual(reposo.corriente((False, True)), reposo.AHORRO)

    def test_quieta_si_nadie_la_ve(self):
        self.assertTrue(reposo.mover(True, "suaves", False, False, reposo.ENCHUFE))
        self.assertFalse(reposo.mover(True, "suaves", False, True, reposo.ENCHUFE))
        self.assertFalse(reposo.mover(True, "suaves", False, False, reposo.AHORRO))

    def test_con_bateria_mas_despacio(self):
        self.assertEqual(reposo.ritmo("suaves", reposo.BATERIA), 2 * reposo.ritmo("suaves", reposo.ENCHUFE))

    def test_bloqueo_responde(self):
        self.assertIn(win.pantalla_bloqueada(), (True, False))


class Escritorios(unittest.TestCase):
    def test_filtra_si_windows_lo_pide(self):
        e = win.Escritorios()
        e.en_este = lambda h: h != 2
        e.solo_este = lambda: True
        self.assertEqual(e.filtrar([1, 2, 3]), [1, 3])
        e.solo_este = lambda: False
        self.assertEqual(e.filtrar([1, 2, 3]), [1, 2, 3])

    def test_ventanas_de_verdad(self):
        win.ole32.CoInitializeEx(None, 2)
        hs = win.windows()
        self.assertTrue(set(win.Escritorios().filtrar(hs)) <= set(hs))


class Programas(unittest.TestCase):
    def test_elegir(self):
        e = programas.elegir
        self.assertEqual(e("Windows Terminal Host", "Windows Terminal", "WindowsTerminal.exe"), "Windows Terminal")
        self.assertEqual(e("Bloc de notas", "Sistema operativo Microsoft® Windows®", "notepad.exe"), "Bloc de notas")
        self.assertEqual(e("Microsoft PowerPoint", "Microsoft Office", "POWERPNT.EXE"), "Microsoft PowerPoint")
        self.assertEqual(e("", "", "juego.exe"), "Juego")
        self.assertEqual(e("x" * 80, "", "raro.exe"), "Raro")

    def test_nombre_real(self):
        self.assertNotIn(programas.nombre(os.path.join(os.environ["WINDIR"], "explorer.exe")).lower(), ("", "explorer"))
        self.assertEqual(programas.nombre("C:\\no\\existe.exe"), "Existe")
        self.assertEqual(programas.principal("C:\\a\\b.exe"), "C:\\a\\b.exe")

    def test_programa_con_su_python(self):
        # RGB, Mini pantalla...: llevan su Python en <programa>\\python y su .ico al lado; no se llaman «Python»
        d = tempfile.mkdtemp()
        try:
            app = os.path.join(d, "Mi App")
            os.makedirs(os.path.join(app, "python"))
            open(os.path.join(app, "MiApp.ico"), "wb").close()
            exe = os.path.join(app, "python", "pythonw.exe")
            self.assertEqual(programas.app_con_python(exe), ("Mi App", os.path.join(app, "MiApp.ico")))
            self.assertEqual(programas.nombre(exe), "Mi App")
            sin_ico = os.path.join(d, "Otra", "python", "python.exe")
            self.assertEqual(programas.app_con_python(sin_ico), ("Otra", ""))
        finally:
            shutil.rmtree(d, ignore_errors=True)
        self.assertIsNone(programas.app_con_python("C:\\Python313\\pythonw.exe"))       # un Python suelto
        self.assertIsNone(programas.app_con_python("C:\\App\\python\\app.exe"))
        self.assertIsNone(programas.app_con_python(""))

    @staticmethod
    def v(h, clave, z=0, **k):
        return {"hwnd": h, "clave": clave, "nombre": clave.title(), "titulo": f"t{h}", "icono": "", "activa": False,
                "minimizada": False, "exe": clave, "z": z, **k}

    def test_agrupar(self):
        v, orden = self.v, {}
        info = [v(30, "zen", 0, activa=True), v(10, "disc", 1), v(20, "zen", 2, minimizada=True)]
        f = programas.agrupar(info, [], True, orden)
        self.assertEqual([(x["key"], x["cuenta"], x["titulo"]) for x in f], [("g:disc", 1, "t10"), ("g:zen", 2, "Zen")])
        self.assertEqual((f[1]["ventanas"], f[1]["hwnd"], f[1]["activa"], f[1]["minimizada"]), ([20, 30], "30", True, False))
        # no se mueven al cambiar de ventana activa ni al cerrarse una
        info = [v(10, "disc", 0), v(20, "zen", 1), v(5, "nota", 2)]
        self.assertEqual([x["key"] for x in programas.agrupar(info, [], True, orden)], ["g:disc", "g:zen", "g:nota"])
        # sin agrupar, una por ventana
        info = [v(30, "zen"), v(20, "zen")]
        self.assertEqual([x["key"] for x in programas.agrupar(info, [], False, {})], ["20", "30"])

    def test_anclados(self):
        fijo = {"clave": "zen", "exe": "zen.exe", "nombre": "Zen", "ruta": "r", "icono": ""}
        f = programas.agrupar([self.v(1, "disc")], [fijo], True, {})
        self.assertEqual([(x["key"], x["abierta"], x["cuenta"]) for x in f], [("g:zen", False, 0), ("g:disc", True, 1)])
        f = programas.agrupar([self.v(1, "disc"), self.v(2, "zen")], [fijo], True, {})
        self.assertEqual([x["key"] for x in f], ["g:zen", "g:disc"])       # misma clave: el botón no salta

    def test_progreso_en_el_boton(self):
        j = programas.juntar_progreso
        self.assertIsNone(j([None, None]))
        self.assertIsNone(j([]))
        # manda el más urgente; entre iguales, el que menos lleva
        self.assertEqual(j([{"estado": "normal", "valor": 80}, {"estado": "error", "valor": 90}])["estado"], "error")
        self.assertEqual(j([{"estado": "normal", "valor": 80}, {"estado": "normal", "valor": 20}])["valor"], 20)
        self.assertEqual(j([{"estado": "indeterminado", "valor": 0}, {"estado": "pausa", "valor": 5}])["estado"], "pausa")
        p = {"estado": "normal", "valor": 40}
        info = [self.v(1, "zen", progreso=p), self.v(2, "zen"), self.v(3, "disc")]
        f = {x["key"]: x["progreso"] for x in programas.agrupar(info, [], True, {})}
        self.assertEqual(f, {"g:zen": p, "g:disc": None})
        f = {x["key"]: x["progreso"] for x in programas.agrupar(info, [], False, {})}
        self.assertEqual(f, {"1": p, "2": None, "3": None})
        fijo = {"clave": "nota", "exe": "nota.exe", "nombre": "Nota", "ruta": "r", "icono": ""}
        self.assertIsNone(programas.agrupar([], [fijo], True, {})[0]["progreso"])

    def test_marca_en_el_boton(self):
        # con varias ventanas, la de la más reciente que tenga marca
        info = [self.v(1, "zen", z=2, marca="vieja"), self.v(2, "zen", z=0), self.v(3, "zen", z=1, marca="nueva"), self.v(4, "disc")]
        f = {x["key"]: x["marca"] for x in programas.agrupar(info, [], True, {})}
        self.assertEqual(f, {"g:zen": "nueva", "g:disc": ""})
        fijo = {"clave": "nota", "exe": "nota.exe", "nombre": "Nota", "ruta": "r", "icono": ""}
        self.assertEqual(programas.agrupar([], [fijo], True, {})[0]["marca"], "")


class IconosRecortados(unittest.TestCase):
    def dibujo(self, x, y, an, al, lado=128):
        from PySide6.QtGui import QImage, QColor
        img = QImage(lado, lado, QImage.Format.Format_ARGB32)
        img.fill(QColor(0, 0, 0, 0))
        for i in range(x, x + an):
            for j in range(y, y + al):
                img.setPixelColor(i, j, QColor(200, 30, 30))
        return img

    def test_cuadrado_y_centrado(self):
        from PySide6.QtGui import QGuiApplication
        app = QGuiApplication.instance() or QGuiApplication([])        # noqa: F841
        for caja in ((10, 30, 40, 80), (5, 50, 100, 20), (0, 0, 128, 128)):
            out = iconos.recortar(self.dibujo(*caja))
            lado = max(caja[2], caja[3])
            hueco = round(lado * iconos.AIRE)
            self.assertEqual((out.width(), out.height()), (lado + 2 * hueco,) * 2, caja)
            self.assertEqual(out.pixelColor(out.width() // 2, out.height() // 2).alpha(), 255, caja)
            self.assertEqual(out.pixelColor(0, 0).alpha(), 0, caja)          # el margen, igual para todos

    def test_sin_dibujo_tal_cual(self):
        from PySide6.QtGui import QGuiApplication
        app = QGuiApplication.instance() or QGuiApplication([])        # noqa: F841
        vacio = self.dibujo(0, 0, 0, 0)
        self.assertEqual(iconos.recortar(vacio).size(), vacio.size())
        self.assertIsNone(iconos.recortar(None))


class IconosOcultos(unittest.TestCase):
    def test_clave(self):
        c = programas.clave_bandeja
        self.assertEqual(c("C:\\x\\app-1.0\\SignalRgb.exe", "", "a"), c("C:\\x\\app-2.0\\SignalRgb.exe", "g", "b"))
        self.assertEqual(c("C:\\p\\pythonw.exe", "", "Claudito: 3 sesiones"), c("C:\\p\\pythonw.exe", "", "Claudito - 5"))
        self.assertNotEqual(c("C:\\p\\pythonw.exe", "", "Claudito"), c("C:\\p\\pythonw.exe", "", "Minipantalla"))
        self.assertNotEqual(c("C:\\w\\explorer.exe", "g1", "x"), c("C:\\w\\explorer.exe", "g2", "x"))
        self.assertEqual(c("", "", "Antivirus"), ":antivirus")

    def test_ajuste(self):
        n = ajustes.normalizar({"ocultos": ["a", 3, "a", "b"]}, {"tokyo": 1}, temas.FORMATOS)
        self.assertEqual(n["ocultos"], ["a", "b"])


class Actualizar(unittest.TestCase):
    @staticmethod
    def release(version="1.2.0", **k):
        n = actualizar.archivo(version)
        return {"tag_name": "v" + version, "draft": False, "prerelease": False, "assets": [
            {"name": n, "digest": "sha256:" + "a" * 64,
             "browser_download_url": actualizar.DESCARGAS + f"v{version}/{n}"},
            {"name": n + ".firma", "digest": "sha256:" + "b" * 64,
             "browser_download_url": actualizar.DESCARGAS + f"v{version}/{n}.firma"}], **k}

    def test_versiones(self):
        self.assertLess(actualizar.numeros("1.9.0"), actualizar.numeros("1.10"))
        for malo in ("", "1.x", "1..2", None, "1.2.3.4.5", "-1"):
            self.assertIsNone(actualizar.numeros(malo))
        self.assertEqual(actualizar.version_instalada(), "")          # esta es la copia del código

    def test_mas_nueva(self):
        def m(r, actual="1.1.0"):
            return actualizar.mas_nueva(json.dumps(r), actual)
        self.assertEqual(m(self.release())[0], "1.2.0")
        self.assertIsNone(m(self.release(), "1.2.0"))
        self.assertIsNone(m(self.release(), "2.0"))
        for k in ({"draft": True}, {"prerelease": True}, {"assets": []}, {"assets": None}, {"tag_name": "1.2.0"}, {"tag_name": 3}):
            self.assertIsNone(m(self.release(**k)), k)
        for campo, valor in (("name", "otro.exe"), ("digest", None), ("digest", "sha256:x"),
                             ("browser_download_url", "https://malo.example/Windows-Bar-Setup-1.2.0.exe")):
            r = self.release()
            r["assets"][0][campo] = valor
            self.assertIsNone(m(r), (campo, valor))
        for campo, valor in (("name", "otra.firma"), ("browser_download_url", "https://malo.example/x.zip.firma")):
            r = self.release()                    # sin firma, o de otro sitio: no se actualiza
            r["assets"][1][campo] = valor
            self.assertIsNone(m(r), (campo, valor))
        self.assertEqual(m(self.release())[3], actualizar.DESCARGAS + "v1.2.0/Windows-Bar-1.2.0.zip.firma")
        for texto in ("", "[]", "no json", "null"):
            self.assertIsNone(actualizar.mas_nueva(texto, "1.0"))

    def test_descarga_comprobada(self):
        import hashlib
        with tempfile.TemporaryDirectory() as d:
            r = self.release()
            bueno = b"instalador"
            semilla = bytes(range(32))
            clave = firma.publica(semilla).hex()
            firmas = {"texto": ""}

            def traer(que):
                def f(url, ruta):
                    with open(ruta, "wb") as s:
                        if url == actualizar.ULTIMO:
                            s.write(json.dumps(r).encode())
                        elif url.endswith(".firma"):
                            s.write(firmas["texto"].encode())
                        else:
                            s.write(que)
                return f
            suma_buena = hashlib.sha256(bueno).hexdigest()
            r["assets"][0]["digest"] = "sha256:" + suma_buena
            self.assertTrue(actualizar.archivo("1.2").endswith(".zip"))
            c = os.path.join(d, "a")
            antes = actualizar.comprobar_firma
            actualizar.comprobar_firma = lambda v, s, t: firma.comprobar(v, s, t, claves=(clave,))
            self.addCleanup(setattr, actualizar, "comprobar_firma", antes)
            for texto in ("", "zz", firma.firmar(semilla, firma.mensaje("1.1.0", suma_buena)).hex(),    # otra versión
                          firma.firmar(bytes(32), firma.mensaje("1.2.0", suma_buena)).hex()):          # otra clave
                firmas["texto"] = texto
                with self.assertRaises(ValueError):
                    actualizar.descargar("1.0", c, traer=traer(bueno))
            self.assertFalse([n for n in os.listdir(c) if n.endswith(".zip")])     # ni se descargó
            firmas["texto"] = firma.firmar(semilla, firma.mensaje("1.2.0", suma_buena)).hex() + "\n"
            with self.assertRaises(ValueError):
                actualizar.descargar("1.0", c, traer=traer(b"otra cosa"))
            self.assertFalse([n for n in os.listdir(c) if "Setup" in n])
            v, ruta, suma = actualizar.descargar("1.0", c, traer=traer(bueno))
            self.assertEqual((v, actualizar.sha256(ruta)), ("1.2.0", suma))
            with open(ruta, "ab") as f:
                f.write(b"x")
            with self.assertRaises(ValueError):          # cambiado después
                actualizar.ejecutar(ruta, suma)
            self.assertIsNone(actualizar.descargar("1.0", c, saltar=lambda v: True, traer=traer(bueno)))
            self.assertFalse(os.path.exists(c))

    def test_intentos(self):
        t = actualizar.contar("", "1.2")
        self.assertEqual(actualizar.intentos(actualizar.contar(t, "1.2"), "1.2"), 2)
        self.assertEqual(actualizar.intentos(t, "1.3"), 0)
        self.assertEqual(actualizar.intentos("1.2:5:2000-01-01", "1.2"), 0)
        for basura in (None, "x", "a:b:c", 3):
            self.assertEqual(actualizar.intentos(basura, "1.2"), 0)

    def test_zip_sospechoso(self):
        import zipfile
        with tempfile.TemporaryDirectory() as d:
            for malo in ("../fuera.txt", "a/../../b", "C:/x.txt", "/raiz.txt"):
                ruta = os.path.join(d, "x.zip")
                with zipfile.ZipFile(ruta, "w") as z:
                    z.writestr(malo, "x")
                with self.assertRaises(ValueError):
                    actualizar.preparar(ruta, actualizar.sha256(ruta))
            with zipfile.ZipFile(ruta, "w") as z:
                z.writestr("barra/x.txt", "bien")
            self.assertTrue(os.path.exists(os.path.join(actualizar.preparar(ruta, actualizar.sha256(ruta)), "barra", "x.txt")))

    @staticmethod
    def copia(carpeta, marca):
        for n in instalado.NECESARIAS:
            os.makedirs(os.path.dirname(os.path.join(carpeta, n)), exist_ok=True)
            with open(os.path.join(carpeta, n), "w") as f:
                f.write(marca)

    @staticmethod
    def leer(carpeta):
        out = {}
        for n in instalado.NECESARIAS:
            with open(os.path.join(carpeta, n)) as f:
                out[n] = f.read()
        return set(out.values())

    def test_poner(self):
        with tempfile.TemporaryDirectory() as d:
            vieja, nueva = os.path.join(d, "app"), os.path.join(d, "nueva")
            self.copia(vieja, "1")
            self.copia(nueva, "2")
            os.makedirs(os.path.join(vieja, "lib"))             # ya no existe en la nueva
            instalado.poner(nueva, vieja, 1, 0)
            self.assertEqual(self.leer(vieja), {"2"})
            self.assertFalse([n for n in os.listdir(vieja) if n.endswith(".old") or n == "lib"])
            # de cero
            instalado.poner(nueva, os.path.join(d, "otra"), 1, 0)
            self.assertEqual(self.leer(os.path.join(d, "otra")), {"2"})

    def test_poner_que_falla(self):
        with tempfile.TemporaryDirectory() as d:
            vieja, nueva = os.path.join(d, "app"), os.path.join(d, "nueva")
            self.copia(vieja, "1")
            self.copia(nueva, "2")
            with open(os.path.join(vieja, "temas", "tokyo", "tema.json")):       # en uso
                with self.assertRaises(OSError):
                    instalado.poner(nueva, vieja, 2, 0)
            self.assertEqual(self.leer(vieja), {"1"})
            copiar, veces = shutil.copytree, []

            def a_medias(*a, **k):
                veces.append(1)
                if len(veces) == 3:
                    raise OSError("disco lleno")
                return copiar(*a, **k)
            shutil.copytree = a_medias
            try:
                with self.assertRaises(OSError):
                    instalado.poner(nueva, vieja, 1, 0)
            finally:
                shutil.copytree = copiar
            self.assertEqual(self.leer(vieja), {"1"})
            self.assertFalse([n for n in os.listdir(vieja) if n.endswith(".old")])
            os.remove(os.path.join(nueva, "barra.pyw"))                          # incompleta
            with self.assertRaises(OSError):
                instalado.poner(nueva, vieja, 1, 0)
            self.assertEqual(self.leer(vieja), {"1"})

    def test_es_de(self):
        self.assertTrue(instalado.es_de("C:\\P\\Bar\\python\\pythonw.exe", "c:\\p\\bar"))
        self.assertFalse(instalado.es_de("C:\\P\\Barra2\\x.exe", "C:\\P\\Bar"))
        self.assertFalse(instalado.es_de("", "C:\\P"))

    def test_suelta_el_claudito_de_antes(self):
        nuestro = '"C:\\\\P\\\\Bar\\\\python\\\\python.exe" "C:/P/Bar/claudito/windows/claudito_hook.py"'
        otro = '"py" "C:/Users/u/src/claudito/windows/claudito_hook.py"'
        d = {"model": "opus",
             "hooks": {"Stop": [{"hooks": [{"type": "command", "command": nuestro}, {"type": "command", "command": otro}]}],
                       "PreCompact": [{"matcher": "", "hooks": [{"type": "command", "command": nuestro}]}]},
             "statusLine": {"type": "command", "command": nuestro.replace("hook", "statusline")}}
        self.assertEqual(instalado.sin_claudito_de(d, "c:\\p\\bar"),
                         {"model": "opus", "hooks": {"Stop": [{"hooks": [{"type": "command", "command": otro}]}]}})
        self.assertEqual(instalado.sin_claudito_de(d, "C:\\P\\Barra2"), d)        # el de otra carpeta no se toca
        solo = {"hooks": {"Stop": [{"hooks": [{"command": nuestro}]}]}, "statusLine": {"command": "mi-linea"}}
        self.assertEqual(instalado.sin_claudito_de(solo, "C:\\P\\Bar"), {"statusLine": {"command": "mi-linea"}})
        with tempfile.TemporaryDirectory() as t:
            antes = os.environ.get("CLAUDE_CONFIG_DIR")
            os.environ["CLAUDE_CONFIG_DIR"] = t
            try:
                self.assertFalse(instalado.soltar_claude("C:\\P\\Bar"))           # sin settings.json
                with open(os.path.join(t, "settings.json"), "w", encoding="utf-8") as f:
                    json.dump(d, f)
                self.assertTrue(instalado.soltar_claude("C:\\P\\Bar"))
                self.assertFalse(instalado.soltar_claude("C:\\P\\Bar"))           # ya no queda nada
                with open(os.path.join(t, "settings.json"), encoding="utf-8") as f:
                    self.assertNotIn("C:/P/Bar/claudito", f.read())
            finally:
                os.environ.pop("CLAUDE_CONFIG_DIR")
                if antes is not None:
                    os.environ["CLAUDE_CONFIG_DIR"] = antes

    def test_temas_propios(self):
        with tempfile.TemporaryDirectory() as d:
            os.makedirs(os.path.join(d, "mio"))
            with open(os.path.join(d, "mio", "tema.json"), "w", encoding="utf-8") as f:
                f.write('{"nombre": "Mío"}')
            t = temas.cargar((temas.RAIZ, d, os.path.join(d, "no-existe")))
            self.assertEqual((t["mio"]["carpeta"], "original" in t), (os.path.join(d, "mio"), True))


class Firma(unittest.TestCase):
    def test_rfc8032(self):
        semilla = bytes.fromhex("9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60")
        clave = firma.publica(semilla)
        self.assertEqual(clave.hex(), "d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a")
        f = firma.firmar(semilla, b"")
        self.assertEqual(f.hex(), "e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b")
        self.assertTrue(firma.valida(clave, b"", f))
        for malo in (f[:-1], f[:5] + bytes([f[5] ^ 1]) + f[6:], f[:32] + bytes(32), b""):
            self.assertFalse(firma.valida(clave, b"", malo))
        self.assertFalse(firma.valida(clave, b"x", f))

    def test_comprobar(self):
        semilla = bytes(range(32))
        claves = (firma.publica(semilla).hex(),)
        texto = firma.firmar(semilla, firma.mensaje("1.2.0", "a" * 64)).hex()
        self.assertTrue(firma.comprobar("1.2.0", "a" * 64, texto + "\n", claves))
        self.assertFalse(firma.comprobar("1.3.0", "a" * 64, texto, claves))     # otra versión
        self.assertFalse(firma.comprobar("1.2.0", "b" * 64, texto, claves))     # otro .zip
        for basura in ("", "zz", None, "00" * 64):
            self.assertFalse(firma.comprobar("1.2.0", "a" * 64, basura, claves))

    def test_clave_publicada(self):
        self.assertTrue(firma.CLAVES)
        for c in firma.CLAVES:
            self.assertEqual(len(bytes.fromhex(c)), 32)


class Registro(unittest.TestCase):
    def test_anota_una_vez_por_minuto(self):
        with tempfile.TemporaryDirectory() as d:
            antes = registro.CARPETA, dict(registro._vistos)
            registro.CARPETA = d
            registro._vistos.clear()
            try:
                for _ in range(3):
                    try:
                        raise KeyError("prueba")
                    except KeyError:
                        registro.fallo("aquí")
                try:
                    raise ValueError("otra")
                except ValueError:
                    registro.fallo("aquí")
                with open(os.path.join(d, "barra.log"), encoding="utf-8") as f:
                    texto = f.read()
            finally:
                registro.CARPETA = antes[0]
                registro._vistos.clear()
                registro._vistos.update(antes[1])
            self.assertEqual(texto.count("KeyError: 'prueba'"), 1)
            self.assertEqual(texto.count("ValueError: otra"), 1)
            self.assertIn("aquí", texto)

    def test_nunca_lanza(self):
        antes = registro.CARPETA
        registro.CARPETA = "\0no vale"
        try:
            registro.fallo("sin carpeta")          # sin error que atender y con una ruta imposible
        finally:
            registro.CARPETA = antes


class Atajos(unittest.TestCase):
    def setUp(self):
        self.l, self.t = atajos.Logica(), 0

    def pulsa(self, vk, win=False, mayus=False, ctrl=False, alt=False, suelta=True):
        vk = ord(vk) if isinstance(vk, str) else vk
        self.t += 0.1
        r = self.l.tecla(vk, True, win, mayus, ctrl, alt, self.t)
        if suelta:
            self.assertEqual(self.l.tecla(vk, False, win, mayus, ctrl, alt, self.t)[0], r[0])
        return r

    def test_numeros(self):
        self.assertEqual([self.pulsa(str(n), True)[1]["i"] for n in (1, 2, 9, 0)], [0, 1, 8, 9])
        self.assertEqual(self.pulsa("1"), (False, None))                 # sin Windows, se escribe
        a = self.pulsa("3", True, mayus=True, ctrl=True)[1]
        self.assertEqual((a["i"], a["mayus"], a["ctrl"], a["alt"]), (2, True, True, False))

    def test_mantenida_cuenta_una_vez(self):
        self.assertIsNotNone(self.pulsa("1", True, suelta=False)[1])
        self.assertEqual(self.pulsa("1", True, suelta=False), (True, None))
        self.assertEqual(self.pulsa("1", False, suelta=False)[0], True)      # soltó Windows antes que el número

    def test_lo_demas_sigue_siendo_de_windows(self):
        for k in "ADELRSVXNWI":
            self.assertEqual(self.pulsa(k, True), (False, None), k)
        for k in ({"ctrl": True}, {"alt": True}, {"mayus": True}):           # PowerToys, HDR...
            self.assertEqual(self.pulsa("T", True, **k), (False, None))
            self.assertEqual(self.pulsa("B", True, **k), (False, None))

    def test_la_tecla_windows_sola_abre_el_inicio_de_la_barra(self):
        def win_sola(otra=None):
            self.l.win_solo = True                   # lo pone el proceso al ver Windows recién pulsada
            if otra:
                self.pulsa(otra, True)
            self.t += 0.1
            return self.l.tecla(0x5B, False, False, False, False, False, self.t)
        self.assertEqual(win_sola(), (False, None))                     # sin «inicio»: la de Windows
        self.l.inicio = True
        self.assertEqual(win_sola(), (False, {"op": "inicio"}))         # se deja pasar el soltar (no se traga)
        self.assertEqual(win_sola("E"), (False, None))                  # Win+E sigue siendo de Windows
        self.assertEqual(win_sola(0x10), (False, None))                 # con Mayús tampoco
        self.assertEqual(win_sola("1"), (False, None))                  # Win+1: el atajo de la barra

    def test_espacios_con_win_alt_q(self):
        self.assertEqual(self.pulsa("Q", True, alt=True), (True, {"op": "espacios"}))
        self.assertEqual(self.pulsa("Q", True), (False, None))                    # Win+Q sigue siendo de Windows
        self.assertEqual(self.pulsa("Q", True, alt=True, ctrl=True), (False, None))

    def test_elegir_con_flechas(self):
        self.assertEqual(self.pulsa("T", True), (True, {"op": "mover", "lista": "tareas", "paso": 1}))
        self.assertEqual(self.pulsa("T", True, mayus=True)[1]["paso"], -1)
        self.assertEqual(self.pulsa(0x27)[1]["paso"], 1)
        self.assertEqual(self.pulsa(0x25)[1]["paso"], -1)
        self.assertEqual(self.pulsa(0x10), (False, None))                    # Mayús sola no corta
        self.assertEqual(self.pulsa(0x0D), (True, {"op": "pulsar", "lista": "tareas"}))
        self.assertEqual(self.pulsa(0x0D), (False, None))                    # ya terminó
        self.pulsa("B", True)
        self.assertEqual(self.pulsa(0x5D)[1], {"op": "menu", "lista": "bandeja"})
        self.pulsa("B", True)
        self.assertEqual(self.pulsa(0x1B), (True, {"op": "cancelar"}))

    def test_escribir_cancela_sin_perder_la_tecla(self):
        self.pulsa("T", True)
        self.assertEqual(self.pulsa("H"), (False, {"op": "cancelar"}))
        self.assertEqual(self.pulsa("O"), (False, None))
        self.pulsa("T", True)
        self.t += atajos.ESPERA + 1
        self.assertEqual(self.pulsa(0x27), (False, {"op": "cancelar"}))      # caducó: la flecha no se pierde


class IconosDelTema(unittest.TestCase):
    @staticmethod
    def icono(colores):
        from PySide6.QtGui import QColor, QImage
        img = QImage(32, 32, QImage.Format.Format_ARGB32)
        img.fill(0)
        for i, c in enumerate(colores):
            for y in range(4, 28):
                for x in range(4 + i * 24 // len(colores), 4 + (i + 1) * 24 // len(colores)):
                    img.setPixelColor(x, y, QColor(c))
        return img

    def test_color_propio(self):
        from PySide6.QtGui import QColor
        self.assertEqual(iconos.color_propio(self.icono(["#808080", "#FFFFFF", "#000000"])), "")     # gris: nada
        self.assertEqual(iconos.color_propio(None), "")
        verde = QColor(iconos.color_propio(self.icono(["#1DB954", "#191414"])))           # Spotify
        self.assertTrue(90 <= verde.hue() <= 160, verde.hue())
        self.assertGreater(verde.valueF(), 0.9)                 # claro, para que luzca sobre la barra
        amarillo = QColor(iconos.color_propio(self.icono(["#F2B532", "#F2B532", "#1C78D4"])))  # carpeta
        self.assertTrue(30 <= amarillo.hue() <= 70, amarillo.hue())

    def test_originales(self):
        for t in temas.cargar((temas.RAIZ,)).values():
            x = iconos.con_iconos(t, "originales")
            self.assertEqual((x["estiloIconos"], x["estiloBandeja"], x["icono"]), ("", "", t["icono"]))


class Tiempo(unittest.TestCase):
    def test_leer(self):
        def r(codigo, grados=21.6, dia=1):
            return tiempo.leer_tiempo(json.dumps({"current": {"weather_code": codigo, "temperature_2m": grados, "is_day": dia}}))
        self.assertEqual(r(0), {"hay": True, "icono": "☀️", "grados": "22°", "texto": "Despejado",
                                "tipo": "despejado", "noche": False, "horas": []})
        self.assertTrue(r(0, 5, 0)["noche"])
        self.assertEqual(r(0, -0.4, 0)["grados"], "0°")
        self.assertEqual([r(c)["texto"] for c in (3, 45, 61, 75, 95, 500)], ["Nublado", "Niebla", "Lluvia", "Nieve", "Tormenta", "Tormenta"])
        for malo in ("", "{}", "[]", "null", '{"current": {"weather_code": "x"}}'):
            self.assertIsNone(tiempo.leer_tiempo(malo))
            self.assertIsNone(tiempo.leer_ciudad(malo))
        h = tiempo.leer_tiempo(json.dumps({"current": {"weather_code": 0, "temperature_2m": 20, "is_day": 1},
                                           "hourly": {"time": ["2026-12-19T15:00", "2026-12-19T16:00"], "weather_code": [0, 61],
                                                      "temperature_2m": [21.4, 19.6], "is_day": [1, 0]}}))
        self.assertEqual(h["horas"], [{"hora": "15", "icono": "☀️", "grados": "21°"}, {"hora": "16", "icono": "🌧️", "grados": "20°"}])
        self.assertEqual(tiempo.leer_tiempo(json.dumps({"current": {"weather_code": 0, "temperature_2m": 1, "is_day": 1}}))["horas"], [])
        con_dia = tiempo.leer_tiempo(json.dumps({"current": {"weather_code": 0, "temperature_2m": 20, "is_day": 1},
                                                 "daily": {"temperature_2m_max": [25.6], "temperature_2m_min": [10.9]}}))
        self.assertEqual((con_dia["maxima"], con_dia["minima"]), ("26°", "11°"))
        self.assertNotIn("maxima", tiempo.leer_tiempo(json.dumps({"current": {"weather_code": 0, "temperature_2m": 1, "is_day": 1}})))
        c = tiempo.leer_ciudad('{"results": [{"name": "X", "latitude": 1.5, "longitude": -3}]}')
        self.assertEqual(c, {"nombre": "X", "lat": 1.5, "lon": -3.0})
        self.assertTrue(tiempo.ciudad_valida(c))

    def test_ajuste(self):
        for malo in ({"nombre": "x"}, {"nombre": "x", "lat": "1", "lon": 2}, "Lima", {"nombre": "x", "lat": 1, "lon": 999}):
            self.assertEqual(ajustes.normalizar({"ciudad": malo}, {"tokyo": 1}, temas.FORMATOS)["ciudad"], {})


class Sitio(unittest.TestCase):
    P = (1920, -468, 1200, 1920)

    def test_en_borde(self):
        z = (0, 1032, 1920, 48)
        self.assertTrue(sitio.en_borde("abajo", z, (500, 1079)))
        self.assertFalse(sitio.en_borde("abajo", z, (500, 1070)))
        self.assertFalse(sitio.en_borde("abajo", z, (2000, 1079)))            # otra pantalla
        self.assertTrue(sitio.en_borde("arriba", (0, 0, 1920, 48), (10, 0)))
        self.assertTrue(sitio.en_borde("izquierda", (0, 0, 60, 1080), (1, 500)))
        self.assertTrue(sitio.en_borde("derecha", (1860, 0, 60, 1080), (1919, 500)))
        self.assertFalse(sitio.en_borde("derecha", (1860, 0, 60, 1080), (1900, 500)))
        self.assertTrue(sitio.dentro(z, (10, 1025), 8))
        self.assertFalse(sitio.dentro(z, (10, 1020), 8))

    def test_franja_y_margenes(self):
        self.assertEqual(sitio.franja("abajo", (0, 0, 1920, 1080), 48), (0, 1032, 1920, 48))
        self.assertEqual(sitio.franja("derecha", self.P, 60), (3060, -468, 60, 1920))
        self.assertEqual(sitio.margenes("arriba", 48), (0, 48, 0, 0))
        self.assertEqual(sitio.margenes("derecha", 60), (0, 0, 60, 0))

    def test_ventanitas_dentro_y_sin_tapar_la_barra(self):
        for lado in sitio.LADOS:
            bx, by, ban, bal = sitio.franja(lado, self.P, 60)
            for ancla in ((1920, -468), (3119, 1451), (2500, 500)):
                for an, al in ((200, 100), (730, 640)):
                    x, y = sitio.colocar(lado, ancla, an, al, self.P, 60)
                    self.assertTrue(1920 <= x and x + an <= 3120 and -468 <= y and y + al <= 1452, (lado, ancla))
                    self.assertFalse(x < bx + ban and bx < x + an and y < by + bal and by < y + al, (lado, ancla))

    def test_mas_cerca(self):
        p = (0, 0, 1920, 1080)
        self.assertEqual([sitio.mas_cerca(q, p) for q in ((960, 1070), (960, 5), (4, 500), (1915, 500))],
                         ["abajo", "arriba", "izquierda", "derecha"])

    def test_temas_en_cada_lado(self):
        for t in temas.cargar().values():
            for f in temas.FORMATOS:
                for lado in sitio.LADOS:
                    n = temas.con_posicion(temas.con_formato(t, f), lado)
                    self.assertEqual(n["vertical"], lado in ("izquierda", "derecha"))
                    self.assertLessEqual(n["alto"] + n["margen"], temas.alto_total(n))
                    if n["vertical"]:
                        self.assertEqual((temas.alto_total(n), n["fondoUrl"]), (46 if n["compacto"] else 60, ""))
        self.assertEqual(temas.con_posicion(t, "raro")["lado"], "abajo")


class Orden(unittest.TestCase):
    def test_fusionar(self):
        f = ajustes.fusionar_orden
        self.assertEqual(f([], ["a", "b"]), ["a", "b"])
        self.assertEqual(f(["a", "b", "c"], ["c", "a", "b"]), ["c", "a", "b"])
        # x no se ve: sigue detrás de su vecino b
        self.assertEqual(f(["a", "b", "x", "c"], ["c", "b", "a"]), ["c", "b", "x", "a"])
        self.assertEqual(f(["x", "a"], ["b", "a"]), ["x", "b", "a"])
        self.assertEqual(f(["a"], ["a", "nuevo"]), ["a", "nuevo"])
        for n in (ajustes.MAX_ORDEN, ajustes.MAX_ORDEN + 50):
            r = f([f"v{i}" for i in range(n)], ["a", "b"])
            self.assertLessEqual(len(r), ajustes.MAX_ORDEN)
            self.assertTrue({"a", "b"} <= set(r))

    def test_manda_el_elegido(self):
        v = Programas.v
        fijo = {"clave": "zen", "exe": "zen.exe", "nombre": "Zen", "ruta": "r", "icono": ""}
        info = [v(1, "disc"), v(2, "steam"), v(3, "nota")]

        def orden(*e):
            return [x["clave"] for x in programas.agrupar(info, [fijo], True, {}, e)]
        self.assertEqual(orden(), ["zen", "disc", "steam", "nota"])
        self.assertEqual(orden("steam", "zen"), ["steam", "zen", "disc", "nota"])
        self.assertEqual(orden("cerrado", "nota"), ["nota", "zen", "disc", "steam"])
        # sin agrupar, las ventanas de un programa siguen juntas
        info.append(v(9, "disc"))
        f = programas.agrupar(info, [], False, {}, ["nota", "disc"])
        self.assertEqual([x["key"] for x in f], ["3", "1", "9", "2"])


class Reinicio(unittest.TestCase):
    def test_tope(self):
        self.assertTrue(vigilante.puede_reiniciar([], 1000))
        self.assertTrue(vigilante.puede_reiniciar([990, 995], 1000))
        self.assertFalse(vigilante.puede_reiniciar([990, 995, 999], 1000))
        self.assertTrue(vigilante.puede_reiniciar([10, 20, 30], 1000))          # ya pasó un rato
        self.assertTrue(vigilante.puede_reiniciar(["x", None, 5000], 1000))     # basura o futuro

    def test_motivo_del_cierre(self):
        self.assertEqual(vigilante.motivo(0xC0000005), "código 0xC0000005, fallo de memoria")
        self.assertEqual(vigilante.motivo(1), "código 0x1, la cerró otro programa o falló Python")
        self.assertEqual(vigilante.motivo(0x1234), "código 0x1234")
        self.assertEqual(vigilante.motivo(None), "sin código de salida")


class Estante(unittest.TestCase):
    def setUp(self):
        from barra import estante
        self.e = estante
        self.dir = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.dir, True)

    def archivo(self, nombre, edad=0):
        ruta = os.path.join(self.dir, nombre)
        with open(ruta, "w", encoding="utf-8") as f:
            f.write("x")
        t = time.time() - edad
        os.utime(ruta, (t, t))
        return ruta

    def test_poner_quitar_y_guardar(self):
        a, b = self.archivo("a.pdf"), self.archivo("b.png")
        lista = self.e.Lista(os.path.join(self.dir, "e.json"), os.path.join(self.dir, "propios"))
        self.assertEqual(lista.poner([a, b, a, os.path.join(self.dir, "no-existe.txt")]), 2)
        self.assertEqual(lista.poner([a.upper()]), 0)                      # el mismo, con otras mayúsculas
        self.assertEqual(lista.poner([], "Hola, texto copiado"), 1)
        texto = lista.cosas[0]["ruta"]
        self.assertTrue(lista.cosas[0]["propio"] and os.path.exists(texto))
        otra = self.e.Lista(os.path.join(self.dir, "e.json"), os.path.join(self.dir, "propios"))     # se guardó
        self.assertEqual([c["ruta"] for c in otra.cosas], [c["ruta"] for c in lista.cosas])
        os.remove(b)
        otra.limpiar()                                                      # lo que ya no existe, fuera
        self.assertEqual(len(otra.cosas), 2)
        otra.vaciar()
        self.assertFalse(os.path.exists(texto))                            # su .txt se borra; los tuyos no
        self.assertTrue(os.path.exists(a))
        self.assertEqual(otra.cosas, [])

    def test_descargas_recientes(self):
        self.archivo("vieja.zip", edad=30 * 86400)
        self.archivo("bajando.zip.crdownload")
        self.archivo("desktop.ini")
        nueva, antes = self.archivo("nueva.exe", edad=60), self.archivo("antes.docx", edad=7200)
        self.assertEqual(self.e.descargas_recientes(self.dir), [nueva, antes])
        self.assertEqual(self.e.descargas_recientes(os.path.join(self.dir, "no")), [])

    def test_hace(self):
        self.assertEqual([self.e.hace(s) for s in (5, 300, 7200, 90000, 4 * 86400)],
                         ["ahora", "hace 5 min", "hace 2 h", "ayer", "hace 4 días"])


class Recursos(unittest.TestCase):
    def test_gpu(self):
        g = sistema.Gpu()
        v = g.percent()
        self.assertTrue(v is None or 0 <= v <= 100)

    def test_inactividad(self):
        self.assertGreaterEqual(win.segundos_inactivo(), 0)

    def test_solo_avisan_las_ventanas_principales(self):
        raiz = {10: 10, 11: 10}.get          # 11 es un botón dentro de la ventana 10
        self.assertTrue(win.es_cambio_de_ventana(0x800C, 10, 0, 0, raiz))
        self.assertFalse(win.es_cambio_de_ventana(0x800C, 11, 0, 0, raiz))
        self.assertFalse(win.es_cambio_de_ventana(0x8002, 10, -4, 0, raiz))      # OBJID_CLIENT: una parte
        self.assertFalse(win.es_cambio_de_ventana(0x8002, 10, 0, 3, raiz))       # un elemento de dentro
        self.assertFalse(win.es_cambio_de_ventana(0x8003, 0, 0, 0, raiz))

    def test_el_fondo_no_guarda_el_escritorio_entero(self):
        f = vidrio.Fondo()
        f.zonas = [(0, 1000, 400, 60)]
        f.leer()
        self.assertFalse(hasattr(f, "_lienzo"))
        for franja in f.franjas.values():
            self.assertLessEqual(franja["nitida"].width(), 400)


class Cielo(unittest.TestCase):
    def test_momentos(self):
        for mes in range(1, 13):
            self.assertEqual([cielo.momento(h, mes) for h in (0, 3, 12, 15, 23)],
                             ["noche", "noche", "dia", "dia", "noche"])
            visto = []
            for h in range(0, 24 * 60):
                m = cielo.momento(h / 60, mes)
                if not visto or visto[-1] != m:
                    visto.append(m)
            self.assertEqual(visto, ["noche", "amanecer", "dia", "atardecer", "noche"])


class Alineacion(unittest.TestCase):
    def test_centro_e_izquierda(self):
        for ident, t in temas.cargar().items():
            todos = sorted(m for z in t["modulos"].values() for g in z for m in g)
            for centro in (True, False):
                n = temas.con_alineacion(t, centro)
                self.assertEqual(sorted(m for z in n["modulos"].values() for g in z for m in g), todos, ident)
                zona = [m for g in n["modulos"]["centro" if centro else "izquierda"] for m in g]
                self.assertEqual(zona[:2], ["inicio", "tareas"], ident)
                izq = [m for g in n["modulos"]["izquierda"] for m in g]
                for m in ("widgets", "sistema"):
                    self.assertEqual(m in izq, centro and m in todos, (ident, m))

    def test_una_isla(self):
        for ident, t in temas.cargar().items():
            for f in ("isla", "dock"):
                for centro in (True, False):
                    n = temas.con_alineacion(temas.con_formato(t, f), centro)
                    zona = [m for g in n["modulos"]["centro" if centro else "izquierda"] for m in g]
                    self.assertEqual((zona[:2], n["centrado"], n["unica"]), (["inicio", "tareas"], centro, True), ident)
                    self.assertGreater(temas.rgb(n["colores"]["isla"])[3], 0.5)

    def test_lee_windows(self):
        self.assertIn(temas.windows_centrado(), (True, False))


class Ajustes(unittest.TestCase):
    T = {"tokyo": 1, "bosque": 1, "liquid": 1}
    F = temas.FORMATOS

    def test_funciones_encendidas_desde_la_1_1(self):
        # Desde la 1.1 todo lo de Funciones viene encendido, también para quien lo tenía guardado apagado;
        # después de esa vez, manda lo que elijas.
        for k in ajustes.FUNCIONES_1_1:
            self.assertTrue(ajustes.DEFECTO[k], k)
            self.assertTrue(ajustes.normalizar({}, self.T, self.F)[k], k)
            self.assertTrue(ajustes.normalizar({"tema": "original", k: False}, self.T, self.F)[k], k)     # de antes
            self.assertFalse(ajustes.normalizar({k: False, "funciones_1_1": True}, self.T, self.F)[k], k)  # elegido
        for viejo in ("pincel", "cava"):
            self.assertNotIn(viejo, ajustes.normalizar({viejo: True}, self.T, self.F))

    def test_espacios(self):
        bueno = {"nombre": "Jugar", "tema": "", "concentrar": False,
                 "programas": [{"exe": "C:\\s\\steam.exe", "ruta": "", "nombre": "Steam", "sitio": [0, 0, 800, 600, 1]}]}
        malos = [{"nombre": "", "programas": []}, {"nombre": "X"}, {"nombre": "X", "programas": [{"ruta": ""}]},
                 {"nombre": "X", "programas": "no"}, "texto", {"nombre": "X", "programas": [], "tema": 3}]
        a = ajustes.normalizar({"espacios": [bueno, *malos]}, self.T, self.F)
        self.assertEqual(a["espacios"], [bueno])
        self.assertEqual(len(ajustes.normalizar({"espacios": [bueno] * 40}, self.T, self.F)["espacios"]), ajustes.MAX_ESPACIOS)

    def test_bandeja_como_windows(self):
        a = ajustes.normalizar({}, self.T, self.F)
        self.assertTrue(a["bandeja_windows"])
        self.assertEqual(a["visibles"], [])
        a = ajustes.normalizar({"visibles": ["discord.exe", "discord.exe", 3]}, self.T, self.F)
        self.assertEqual(a["visibles"], ["discord.exe"])

    def test_acento_del_fondo_de_pantalla(self):
        todos = temas.cargar()
        # un fondo de pantalla naranja y azul
        pal = temas.paleta([(230, 120, 30)] * 60 + [(40, 90, 220)] * 30)
        self.assertIsNotNone(pal.pop("tono"))
        for ident, t in todos.items():
            x = temas.con_acento_fondo(t, pal)
            if t["dinamico"]:
                self.assertIs(x, t, ident)
                continue
            # solo cambian los dos acentos
            self.assertEqual({k for k in t["colores"] if x["colores"][k] != t["colores"][k]} - {"acento", "acento2"}, set(), ident)
            self.assertEqual(x["colores"]["acento"], pal["acento"], ident)
            # y tras el paso de contraste se sigue leyendo sobre su fondo
            c = temas.con_accesible(x)["colores"]
            fondos = temas.fondos_reales(c, x["forma"])
            self.assertTrue(all(temas.contraste(temas.rgb(c["acento"])[:3], f) >= temas.TEXTO - 0.05 for f in fondos), ident)
        t = next(iter(todos.values()))
        self.assertIs(temas.con_acento_fondo(t, {}), t)              # sin color vivo: el del tema

    def test_pasa_el_formato_antiguo(self):
        a = ajustes.normalizar({"tema": "liquid", "formato": "compacta"}, self.T, self.F)
        self.assertEqual(a["formatos"], {})          # todo es el dock
        self.assertNotIn("formato", a)

    def test_aguanta_basura(self):
        for d in (None, [], "x", {"tema": 3, "formatos": [], "fijados": ["x", {}], "quitados": [1]},
                  {"tema": "neon", "formatos": {"neon": "islas", "tokyo": "raro"}}):
            a = ajustes.normalizar(d, self.T, self.F)
            self.assertEqual((a["tema"], a["formatos"], a["fijados"], a["quitados"]), ("tokyo", {}, [], []))

    def test_no_comparte_los_valores_por_defecto(self):
        ajustes.normalizar(None, self.T, self.F)["formatos"]["x"] = 1
        self.assertEqual(ajustes.DEFECTO["formatos"], {})

    def test_anclar_y_desanclar(self):
        a = ajustes.normalizar(None, self.T, self.F)
        w = [{"clave": "zen"}]
        ajustes.fijar(a, {"clave": "steam", "exe": "s"}, ["zen"])
        ajustes.fijar(a, {"clave": "steam", "exe": "s"}, ["zen"])
        self.assertEqual([f["clave"] for f in ajustes.lista_fijos(a, w)], ["zen", "steam"])
        ajustes.soltar(a, "zen", ["zen"])
        ajustes.soltar(a, "steam", ["zen"])
        self.assertEqual(ajustes.lista_fijos(a, w), [])
        ajustes.fijar(a, {"clave": "zen", "exe": "z"}, ["zen"])
        self.assertEqual([f["clave"] for f in ajustes.lista_fijos(a, w)], ["zen"])

    def test_clave_de_la_tienda(self):
        v = "C:\\Program Files\\WindowsApps\\Spotify_1.%d_x64\\Spotify.exe"
        self.assertEqual(win.clave_exe(v % 1), win.clave_exe(v % 2))
        self.assertEqual(win.clave_exe("C:\\A.EXE"), "c:\\a.exe")

    def test_clave_sin_version_de_squirrel(self):
        v = "C:\\Users\\x\\AppData\\Local\\Discord\\app-1.0.%d\\Discord.exe"
        self.assertEqual(win.clave_exe(v % 9269), win.clave_exe(v % 9270))
        self.assertEqual(win.clave_exe(v % 1), "c:\\users\\x\\appdata\\local\\discord\\discord.exe")
        self.assertEqual(win.clave_exe("C:\\apps\\app-store\\x.exe"), "c:\\apps\\app-store\\x.exe")
        # Las claves viejas, con versión, se juntan al leer los ajustes.
        viejo = "c:\\u\\discord\\app-1.0.%d\\discord.exe"
        a = ajustes.normalizar({"orden": ["zen", viejo % 1, viejo % 2], "quitados": [viejo % 1]}, {"tokyo": {}}, [])
        self.assertEqual(a["orden"], ["zen", "c:\\u\\discord\\discord.exe"])
        self.assertEqual(a["quitados"], ["c:\\u\\discord\\discord.exe"])

    def test_fijado_de_la_tienda_sin_identificador(self):
        exe = "C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.25.3131.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe"
        self.assertEqual(ajustes.familia_paquete(exe), "Microsoft.WindowsTerminal_8wekyb3d8bbwe")
        self.assertEqual(ajustes.familia_paquete("C:\\A.EXE"), "")
        a = {"fijados": [{"clave": "tienda:windowsterminal.exe", "exe": exe, "ruta": ""},
                         {"clave": "c:\\a.exe", "exe": "C:\\A.EXE", "ruta": ""}]}
        apps_ = [{"id": "Otra_123!App"}, {"id": "Microsoft.WindowsTerminal_8wekyb3d8bbwe!App"}]
        self.assertTrue(ajustes.reparar_fijados(a, lambda: apps_))
        self.assertEqual(a["fijados"][0]["ruta"], "shell:AppsFolder\\Microsoft.WindowsTerminal_8wekyb3d8bbwe!App")
        self.assertEqual(a["fijados"][1]["ruta"], "")
        self.assertFalse(ajustes.reparar_fijados(a, lambda: self.fail("no hacía falta leer")))


class Previa(unittest.TestCase):
    def test_encajar(self):
        self.assertEqual(vista.encajar(1920, 1080), (224, 126))
        self.assertEqual(vista.encajar(600, 1200), (64, 128))
        self.assertEqual(vista.encajar(100, 80), (100, 80))
        self.assertEqual(vista.encajar(0, 0), (0, 0))

    def test_es_su_musica(self):
        for app, exe, esp in [("Spotify.exe", r"C:\x\Spotify.exe", True),
                              ("SpotifyAB.SpotifyMusic_zpdnekdrzrea0!Spotify", r"C:\Program Files\WindowsApps\Spotify.exe", True),
                              ("Chrome", "chrome.exe", True), ("MSEdge", r"C:\e\msedge.exe", True),
                              ("Spotify.exe", "chrome.exe", False), ("", "x.exe", False), ("Chrome", "", False)]:
            self.assertEqual(vista.es_su_musica(app, exe), esp, (app, exe))
        pastilla, botones = vista.fila_musica(vista.QRect(0, 0, 240, 200))
        self.assertEqual(list(botones), ["siguiente", "pausa", "anterior"])
        self.assertTrue(all(pastilla.contains(b) for b in botones.values()))
        self.assertTrue(botones["anterior"].right() < botones["pausa"].left() < botones["pausa"].right() < botones["siguiente"].left())
        self.assertLessEqual(abs(botones["pausa"].center().x() - pastilla.center().x()), 1)          # en el centro

    def test_disponer(self):
        for n in (1, 2, 3, 5, 8, 20):
            for ancho in (1896, 1176):
                for tam in ((1920, 1080), (600, 1200), (0, 0)):
                    t, r, an, al = vista.disponer([tam] * n, ancho)
                    self.assertEqual((len(t), len(r)), (n, n))
                    self.assertLessEqual(an, ancho)
                    for i, x in enumerate(t):
                        self.assertTrue(x.right() < an and x.bottom() < al, (n, ancho, tam))
                        self.assertTrue(r[i].isEmpty() or x.contains(r[i]))
                        self.assertFalse(any(x.intersects(y) for y in t[:i]))

    def test_fila_de_acciones(self):
        t, _, an, al = vista.disponer([(1920, 1080)] * 2, 1896, vista.ACCIONES)
        sin, _, _, al_sin = vista.disponer([(1920, 1080)] * 2, 1896)
        self.assertEqual(al, al_sin + vista.ACCIONES)
        for x in t:
            altavoz, barra, fijar = vista.fila_acciones(x)
            for r in (altavoz, barra, fijar):
                self.assertTrue(x.contains(r), r)
            self.assertLess(barra.right() + 40, fijar.left())          # cabe el «100 %»
            self.assertFalse(barra.intersects(fijar) or altavoz.intersects(barra))
        _, barra, _ = vista.fila_acciones(t[0])
        self.assertEqual(vista.nivel_en(barra, barra.left() - 50), 0)
        self.assertEqual(vista.nivel_en(barra, barra.right()), 100)
        self.assertEqual(vista.nivel_en(barra, barra.right() + 50), 100)
        lista, _, _, _ = vista.disponer([(1920, 1080)] * 40, 600, vista.ACCIONES)
        self.assertEqual(lista[0].height(), vista.CABEZA)             # en la lista no hay fila

    def test_estructura_de_dwm(self):
        self.assertEqual(vista.ctypes.sizeof(vista.PROPS), 45)


class Pantalla(unittest.TestCase):
    def test_cubre(self):
        self.assertTrue(win.covers((0, 0, 1920, 1080), (0, 0, 1920, 1080)))
        self.assertFalse(win.covers((0, 0, 1920, 1032), (0, 0, 1920, 1080)))

    def test_alto_reservado(self):
        self.assertEqual(win.alto_reservado((0, 1032, 1920, 1080), (0, 0, 1920, 1080)), 48)
        self.assertIsNone(win.alto_reservado((0, 1078, 1920, 1126), (0, 0, 1920, 1080)))   # ocultación automática
        self.assertIsNone(win.alto_reservado((0, 0, 1920, 48), (0, 0, 1920, 1080)))        # arriba

    def test_buscador_puntuar(self):
        p = buscador.puntuar
        self.assertEqual(p("steam", "Steam"), 100)
        self.assertGreater(p("ste", "Steam"), p("ste", "Liberador de espacio"))
        self.assertEqual(p("estudio", "Visual Estudio"), 80)
        self.assertEqual(p("vsc", "Visual Studio Code"), 72)
        self.assertEqual(p("musica", buscador.normalizar("Música")), 100)       # sin tildes
        self.assertEqual(p("trmnl", "Terminal"), 30)                            # letras en orden
        self.assertEqual(p("zzz", "Terminal"), 0)

    def test_buscador_calcular(self):
        c = buscador.calcular
        self.assertEqual(c("2*(3+4)"), "14")
        self.assertEqual(c("7/2"), "3.5")
        self.assertEqual(c("15% de 80"), "12")
        self.assertEqual(c("2^10"), "1 024")
        self.assertEqual(c("sqrt(16)"), "4")
        self.assertEqual(c("3 x 4"), "12")
        self.assertIsNone(c("1/0"))
        self.assertIsNone(c("9**999999"))                 # no se cuelga
        self.assertIsNone(c("steam"))
        self.assertIsNone(c("2024"))                      # un número solo no es una cuenta
        self.assertIsNone(c("__import__('os')"))

    def test_pixeles_dib_derechos(self):
        """Los iconos de Windows salían del revés: la fila de arriba tiene que quedar arriba."""
        import ctypes
        from ctypes import wintypes as w
        gdi = ctypes.WinDLL("gdi32")
        gdi.CreateDIBSection.restype = w.HBITMAP
        gdi.CreateDIBSection.argtypes = [w.HDC, ctypes.c_void_p, w.UINT, ctypes.POINTER(ctypes.c_void_p), w.HANDLE, w.DWORD]
        for alto in (-2, 2):                              # de arriba abajo y de abajo arriba
            bih = (ctypes.c_byte * 40)()
            struct.pack_into("<IiiHHI", bih, 0, 40, 1, alto, 1, 32, 0)
            bits = ctypes.c_void_p()
            bmp = gdi.CreateDIBSection(None, bih, 0, ctypes.byref(bits), None, 0)
            try:
                arriba, abajo = b"\x01\x01\x01\xff", b"\x02\x02\x02\xff"
                ctypes.memmove(bits, arriba + abajo if alto < 0 else abajo + arriba, 8)
                self.assertEqual(win.pixeles_dib(bmp), (1, 2, arriba + abajo))
            finally:
                win.gdi32.DeleteObject(bmp)

    def test_encaje_con_el_area_buena(self):
        """Windows reparte al encajar con el área de su barra (48 px); la nuestra reserva otra."""
        viejo, area = (1920, -468, 3120, 1404), (1920, -468, 3120, 1396)
        self.assertEqual(win.encaje_corregido((1920, -468, 3120, 468), viejo, area), (1920, -468, 3120, 464))
        self.assertEqual(win.encaje_corregido((1920, 468, 3120, 1404), viejo, area), (1920, 464, 3120, 1396))
        self.assertIsNone(win.encaje_corregido((1920, -468, 3120, 464), viejo, area))      # ya está bien
        self.assertIsNone(win.encaje_corregido((1966, 477, 3081, 1360), viejo, area))      # puesta a mano
        self.assertIsNone(win.encaje_corregido((0, 0, 960, 1032), (0, 0, 1920, 1032), (0, 0, 1920, 1032)))
        self.assertEqual(win.encaje_corregido((0, 688, 640, 1032), (0, 0, 1920, 1032), (0, 0, 1920, 1024)),
                         (0, 683, 640, 1024))                                              # tercio de abajo

    def test_encaje_abajo_en_pantalla_vertical(self):
        vertical, area = (1920, -468, 3120, 1452), (1920, -468, 3120, 1396)
        self.assertEqual(encaje.mitad_de_abajo(area), (1920, 464, 3120, 1396))
        self.assertTrue(encaje.en_zona((2500, 1420), vertical, area))          # soltada sobre la barra
        self.assertTrue(encaje.en_zona((2500, 1451), vertical, area))          # en el mismo borde
        self.assertFalse(encaje.en_zona((2500, 1300), vertical, area))         # más arriba: nada
        self.assertFalse(encaje.en_zona((900, 1420), vertical, area))          # en otra pantalla
        self.assertFalse(encaje.en_zona((900, 1050), (0, 0, 1920, 1080), (0, 0, 1920, 1024)))   # la horizontal, no

    def test_hsl_conserva_el_alfa(self):
        self.assertEqual(temas._de_hsl(*temas._hsl("#80FF0000")), "#80FF0000")

    def test_campo_buscar_tras_inicio(self):
        t = {"modulos": {"izquierda": [["inicio", "tareas"]], "derecha": [["reloj"]]}}
        con = temas.con_busqueda(t, True)
        self.assertEqual(con["modulos"]["izquierda"], [["inicio", "buscar", "tareas"]])
        self.assertEqual(t["modulos"]["izquierda"], [["inicio", "tareas"]])          # no toca el tema guardado
        self.assertIs(temas.con_busqueda(t, False), t)
        self.assertEqual(temas.con_busqueda(con, True), con)                         # no lo pone dos veces
        solo = {"modulos": {"izquierda": [["inicio"], ["tareas"]]}}
        self.assertEqual(temas.con_busqueda(solo, True)["modulos"]["izquierda"], [["inicio", "buscar"], ["tareas"]])
        centrado = temas.con_alineacion({**con, "modulos": {**con["modulos"], "centro": []}, "unica": False}, True)
        self.assertEqual(centrado["modulos"]["centro"], [["inicio", "buscar", "tareas"]])

    def test_buscador_espacios(self):
        r = buscador.resultados("jug", [], espacios=["Jugar", "Programar"])
        self.assertEqual([x["id"] for x in r if x["tipo"] == "espacio"], ["Jugar"])
        todos = buscador.resultados("espacio", [], espacios=["Jugar", "Programar"])
        self.assertEqual({x["id"] for x in todos if x["tipo"] == "espacio"}, {"Jugar", "Programar"})
        self.assertIn("guardar_espacio", [x["tipo"] for x in todos])
        self.assertNotIn("guardar_espacio", [x["tipo"] for x in buscador.resultados("jug", [], espacios=["Jugar"])])
        self.assertTrue(buscador.abrir({"tipo": "espacio", "id": "Jugar", "nombre": "x"}))      # lo abre la barra

    def test_buscador_resultados(self):
        lista = [{"nombre": "Steam", "id": "s"}, {"nombre": "Spotify", "id": "sp"}, {"nombre": "Terminal", "id": "t"}]
        r = buscador.resultados("s", lista, {"sp": 5})
        self.assertEqual(r[0]["nombre"], "Spotify")                       # el más usado, primero
        self.assertEqual(r[-1]["tipo"], "archivos")
        self.assertIn("Sonido", [x["nombre"] for x in buscador.resultados("volumen", lista)])
        self.assertEqual(buscador.resultados("1+1", lista)[0]["valor"], "2")
        self.assertEqual([x["id"] for x in buscador.resultados("", lista, {"t": 2})], ["t"])
        self.assertEqual(buscador.resultados("", lista), [])
        self.assertLessEqual(len(buscador.resultados("a", lista * 20)), buscador.MAX)
        abiertas = [{"id": "99", "nombre": "Discord", "titulo": "#general | Amigos - Discord", "icono": ""},
                    {"id": "7", "nombre": "Bloc de notas", "titulo": "lista de la compra.txt", "icono": ""}]
        con = lista + [{"nombre": "Discord", "id": "d"}]
        r = buscador.resultados("disc", con, {}, abiertas)
        self.assertEqual((r[0]["tipo"], r[0]["id"]), ("ventana", "99"))       # ir a la abierta antes que abrir otra
        self.assertIn("d", [x["id"] for x in r if x["tipo"] == "app"])
        self.assertEqual(buscador.resultados("compra", con, {}, abiertas)[0]["id"], "7")   # también por el título
        self.assertEqual(buscador.resultados("", con, {}, abiertas), [])        # sin texto, no

    def test_temporizador(self):
        t = buscador.temporizador
        self.assertEqual(t("pomodoro"), {"segundos": 25 * 60, "pomodoro": True, "descanso": 5 * 60})
        self.assertEqual(t("pomodoro", (30, 8)), {"segundos": 30 * 60, "pomodoro": True, "descanso": 8 * 60})   # los guardados
        self.assertEqual(t("pomodoro 50/10")["descanso"], 600)
        self.assertEqual(t("pomodoro 45 min y 15"), {"segundos": 2700, "pomodoro": True, "descanso": 900})
        self.assertEqual(t("pomodoro 50", (25, 8))["descanso"], 480)       # solo cambia el trabajo
        self.assertEqual(t("pomodoro 50 0")["descanso"], 0)                 # sin descanso
        for nada in ("pomodoro 0", "pomodoro 500", "pomodorox"):
            self.assertIsNone(t(nada), nada)
        for texto, segundos in (("temporizador 10", 600), ("5 min", 300), ("1h 30m", 5400), ("90 s", 90),
                                ("alarma 2 horas", 7200), ("1,5 h", 5400), ("Avísame en 20 min", 1200),
                                ("2 min 30 s", 150)):
            self.assertEqual(t(texto), {"segundos": segundos, "pomodoro": False}, texto)
        for nada in ("10", "steam", "5 manzanas", "temporizador", "0 min", "30 horas", "2+2"):
            self.assertIsNone(t(nada), nada)
        self.assertEqual(buscador.duracion(5400), "1 h 30 min")
        self.assertEqual(buscador.duracion(90), "1 min 30 s")
        r = buscador.resultados("5 min", [])
        self.assertEqual((r[0]["tipo"], r[0]["segundos"]), ("temporizador", 300))

    def test_sesiones_de_sonido(self):
        win.ole32.CoInitializeEx(None, 2)
        self.assertIsInstance(audio.grabando(), list)
        self.assertIsNone(audio.volumen(r"C:\no\existe.exe"))
        self.assertIsNone(audio.cambiar_volumen(r"C:\no\existe.exe", 5))     # sin sonido abierto: no toca nada

    def test_apps_del_inicio(self):
        lista = apps.leer()
        self.assertTrue(lista and all(a["nombre"] and a["id"] for a in lista))

    def test_atencion(self):
        self.assertEqual(atencion.que_paso(0x8006), "pide")
        self.assertEqual(atencion.que_paso(4), "activa")
        self.assertEqual(atencion.que_paso(0x8004), "activa")
        self.assertEqual(atencion.que_paso(2), "cerrada")
        self.assertIsNone(atencion.que_paso(1))
        avisos, cambios = [], []
        a = atencion.Atencion(avisos.append, lambda: cambios.append(1))
        try:
            a.recibir("pide", 10)
            a.recibir("pide", 10)                 # parpadea varias veces: un solo aviso
            self.assertEqual((avisos, a.piden, len(cambios)), ([10], {10}, 1))
            a.recibir("activa", 10)
            self.assertEqual(a.piden, set())
            a.recibir("pide", 11)
            a.olvidar({12})                       # ya no existe
            self.assertEqual(a.piden, set())
        finally:
            a.cerrar()

    def test_agrupar_con_atencion(self):
        info = [{"hwnd": 1, "clave": "d", "nombre": "Discord", "titulo": "a", "icono": "", "activa": False,
                 "minimizada": False, "exe": "d.exe", "z": 0, "atencion": False},
                {"hwnd": 2, "clave": "d", "nombre": "Discord", "titulo": "b", "icono": "", "activa": False,
                 "minimizada": False, "exe": "d.exe", "z": 1, "atencion": True}]
        self.assertTrue(programas.agrupar(info, [], True, {})[0]["atencion"])
        self.assertEqual([f["atencion"] for f in programas.agrupar(info, [], False, {})], [False, True])

    def test_reserva_con_ocultacion_automatica(self):
        p = (0, 0, 1920, 1080)
        self.assertEqual(win.reserva_de((0, 1032, 1920, 1080), p), 48)                     # fija
        self.assertEqual(win.reserva_de((0, 1078, 1920, 1126), p), 48)                     # escondida abajo
        self.assertEqual(win.reserva_de((1920, 1450, 3120, 1498), (1920, -468, 3120, 1452)), 48)   # en vertical
        self.assertIsNone(win.reserva_de((0, 0, 1920, 48), p))                             # arriba
        self.assertIsNone(win.reserva_de((0, 500, 1920, 548), p))                          # a media pantalla

    def test_sitio_maximizada(self):
        p = (0, 0, 1920, 1080)
        areas = {"abajo": (0, 0, 1920, 1032), "arriba": (0, 48, 1920, 1080), "izquierda": (60, 0, 1920, 1080),
                 "derecha": (0, 0, 1860, 1080), "compacta": (0, 0, 1920, 1050)}
        for sobra in (0, 7, 8):
            for a in areas.values():
                antes = (a[0] - sobra, a[1] - sobra, a[2] + sobra, a[3] + sobra)
                for b in areas.values():
                    n = (b[0] - sobra, b[1] - sobra, b[2] + sobra, b[3] + sobra)
                    self.assertEqual(win.sitio_maximizada(antes, b, p), n if n != antes else None)
        self.assertIsNone(win.sitio_maximizada((100, 100, 900, 700), areas["abajo"], p))
        # segunda pantalla, con coordenadas negativas
        self.assertEqual(win.sitio_maximizada((1912, -476, 3128, 1412), (1980, -468, 3120, 1452), (1920, -468, 3120, 1452)),
                         (1972, -476, 3128, 1460))

    def test_abrir_con(self):
        d = tempfile.mkdtemp()
        try:
            exe, txt = os.path.join(d, "nota.exe"), os.path.join(d, "a.txt")
            for r in (exe, txt):
                open(r, "w").close()
            explorer = os.path.join(os.environ["WINDIR"], "explorer.exe")
            a = programas.abrir_con
            self.assertEqual(a(exe, "", [txt, ""]), ("exe", [exe, txt]))
            self.assertIsNone(a(exe, "", []))
            self.assertEqual(a(explorer, "", [txt, d]), ("exe", [explorer, d]))   # solo carpetas
            self.assertIsNone(a(explorer, "", [txt]))
            self.assertEqual(a("C:\\no\\existe.exe", "C:\\x\\Nota.lnk", [txt]), ("acceso", "C:\\x\\Nota.lnk"))
            self.assertIsNone(a("", "shell:AppsFolder\\Microsoft.Paint_8wekyb3d8bbwe!App", [txt]))
        finally:
            shutil.rmtree(d)

    def test_historial_de_avisos(self):
        from barra import avisos
        d = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, d, True)
        ruta = os.path.join(d, "avisos.json")
        h = avisos.Historial(ruta)
        hecho = []
        self.assertEqual(h.poner({"tipo": "musica", "titulo": "Canción"}), 0)        # la música no se guarda
        a = h.poner({"tipo": "aviso", "titulo": "Discord", "detalle": "Hola", "hacer": lambda: hecho.append("abrir"),
                     "acciones": [("Abrir", lambda: hecho.append("boton"))]})
        b = h.poner({"tipo": "ok", "titulo": "Pomodoro hecho", "detalle": "5 min de descanso"}, visto=True)
        self.assertEqual(h.sinVer, 1)
        self.assertEqual([x["id"] for x in h.todos], [b, a])                          # lo nuevo, arriba
        h.pulsar(a, 0)
        self.assertEqual((hecho, h.sinVer), (["boton"], 0))
        otro = avisos.Historial(ruta)                                                 # se guardó...
        self.assertEqual([x["titulo"] for x in otro.todos], ["Pomodoro hecho", "Discord"])
        self.assertEqual(otro.todos[1]["acciones"], [])                               # ...sin sus botones
        otro.pulsar(a, 0)                                                             # y pulsarlo no falla
        self.assertEqual(otro.dias_con_pomodoro(), [avisos.dia(time.time())])
        viejo = avisos.Historial(os.path.join(d, "otro.json"))
        viejo.poner({"titulo": "Hace mucho"}, ahora=time.time() - 30 * 86400)
        viejo.poner({"titulo": "Ahora"})
        self.assertEqual([x["titulo"] for x in viejo.todos], ["Ahora"])               # una semana como mucho
        for _ in range(avisos.MAX + 10):
            viejo.poner({"titulo": "x"})
        self.assertEqual(len(viejo.todos), avisos.MAX)
        viejo.vaciar("")
        self.assertEqual(viejo.todos, [])

    def test_inicio_elige_programas(self):
        from barra import inicio
        fijos = [{"clave": "a", "exe": "C:\a.exe", "nombre": "Alfa", "ruta": ""}, {"clave": "a", "exe": "C:\a.exe", "nombre": "Alfa", "ruta": ""}]
        apps_ = [{"id": "x!X", "nombre": "Equis"}, {"id": "y!Y", "nombre": "Ye"}, {"id": "z!Z", "nombre": "alfa"}]
        r = inicio.elegir_apps(fijos, apps_, {"y!Y": 9, "x!X": 2, "z!Z": 5, "no!existe": 50})
        self.assertEqual([x["nombre"] for x in r], ["Alfa", "Ye", "Equis"])      # anclados; luego lo más usado, sin repetir
        self.assertEqual(len(inicio.elegir_apps([], [{"id": str(i), "nombre": str(i)} for i in range(40)],
                                                {str(i): i for i in range(40)})), inicio.MAX_APPS)
        self.assertEqual(inicio.recientes(os.path.join(tempfile.gettempdir(), "no-existe-xyz")), [])
        self.assertEqual(set(inicio.ENERGIA), {"bloquear", "suspender", "reiniciar", "apagar", "salir"})

    def test_red_glifos(self):
        g = red.glifo_red
        self.assertEqual(g({"tipo": "wifi", "internet": True, "senal": 90}), "")
        self.assertEqual(g({"tipo": "wifi", "internet": True, "senal": 10}), "")
        self.assertEqual(g({"tipo": "wifi", "internet": False, "senal": 90}), "")
        self.assertEqual(g({"tipo": "cable", "internet": True, "senal": 100}), "")
        self.assertEqual(g({"tipo": "no", "internet": False, "senal": 0}), "")
        self.assertEqual(red.glifo_bateria(100, False), "")
        self.assertEqual(red.glifo_bateria(0, True), "")
        self.assertIn(red.bateria(), (None,) if red.bateria() is None else (red.bateria(),))

    def test_isla_ancho(self):
        medir = lambda t, b: len(t) * (8 if b else 6)
        self.assertEqual(isla.ancho_para("Hola", "", medir), isla.MIN)
        self.assertEqual(isla.ancho_para("x" * 200, "", medir), isla.MAX)
        self.assertEqual(isla.ancho_para("Canción", "y" * 30, medir), 30 * 6 + 76)

    def test_isla_acciones(self):
        medir = lambda t: len(t) * 7
        anchos, total = isla.anchos_acciones(["+5 min", "Parar"], medir)
        self.assertEqual(anchos, [6 * 7 + 2 * isla.ACCION_RELLENO, 5 * 7 + 2 * isla.ACCION_RELLENO])
        self.assertEqual(total, sum(anchos) + isla.ACCION_HUECO)
        self.assertEqual(isla.anchos_acciones([], medir), ([], 0))
        self.assertTrue(0 < isla.APAGADO < 1)

    def test_saltos_crc64(self):
        # Los nombres que usa Windows para el Explorador, Zen y Terminal.
        self.assertEqual(saltos.crc64("Microsoft.Windows.Explorer"), "f01b4d95cf55d32a")
        self.assertEqual(saltos.crc64("F0DC299D809B9700"), "8ce45f87ad8aa327")
        self.assertEqual(saltos.crc64("Microsoft.WindowsTerminal_8wekyb3d8bbwe!App"), "16f2f0042ddbe0e8")

    def test_saltos_trozos(self):
        fin = struct.pack("<I", saltos.FIN)
        lnk = lambda n: saltos.SHELLLINK + b"\x4c\x00\x00\x00" + bytes([n]) * 30
        cab = struct.pack("<III", 2, 3, 0)
        nombre = "Fijados".encode("utf-16-le")
        datos = (cab + struct.pack("<II", 1, 2) + fin
                 + struct.pack("<IH", 0, 7) + nombre + struct.pack("<I", 1) + lnk(1) + fin
                 + struct.pack("<II", 2, 2) + lnk(2) + lnk(3) + fin)
        t = saltos.trozos(datos)
        self.assertEqual([(c, len(l)) for c, l in t], [("Fijados", 1), ("", 2)])
        self.assertEqual(t[1][1][1], b"\x4c\x00\x00\x00" + bytes([3]) * 30)
        self.assertEqual(saltos.trozos(struct.pack("<III", 2, 1, 0) + struct.pack("<II", 1, 0xFFFFFFFF) + fin), [])
        self.assertEqual(saltos.trozos(b"\x05\x00"), [])
        self.assertEqual(saltos.trozos(cab + struct.pack("<II", 2, 1) + b"basura" * 5), [])

    def test_encuentra_la_barra_de_explorer(self):
        self.assertTrue(win.taskbars())



class VariasPantallas(unittest.TestCase):
    def test_cada_una_las_suyas(self):
        info = [{"hwnd": 1, "pantalla": "A"}, {"hwnd": 2, "pantalla": "B"}]
        self.assertEqual([i["hwnd"] for i in temas.ventanas_de_pantalla(info, "suya", True, "A")], [1])
        self.assertEqual([i["hwnd"] for i in temas.ventanas_de_pantalla(info, "suya", False, "B")], [2])
        self.assertEqual(len(temas.ventanas_de_pantalla(info, "principal", True, "A")), 2)
        self.assertEqual([i["hwnd"] for i in temas.ventanas_de_pantalla(info, "principal", False, "B")], [2])
        self.assertEqual(len(temas.ventanas_de_pantalla(info, "todas", False, "B")), 2)


class VistaDeTareas(unittest.TestCase):
    def test_tras_inicio_y_buscar(self):
        t = {"modulos": {"izquierda": [["inicio", "tareas"]], "derecha": [["reloj"]]}}
        self.assertEqual(temas.con_vista_tareas(t, True)["modulos"]["izquierda"][0], ["inicio", "vista", "tareas"])
        b = temas.con_busqueda(t, True)
        self.assertEqual(temas.con_vista_tareas(b, True)["modulos"]["izquierda"][0], ["inicio", "buscar", "vista", "tareas"])
        self.assertIs(temas.con_vista_tareas(t, False), t)

    def test_escritorio_actual(self):
        n, total = win.escritorio_actual()
        self.assertTrue(1 <= n <= total)


class ComoWindows2(unittest.TestCase):
    def test_conserva_el_tema(self):
        ts = temas.cargar()
        for k, t in ts.items():
            x = temas.con_integrado(t, True)
            self.assertEqual(x["fuente"], "Segoe UI Variable Text")
            self.assertEqual(x["forma"], "completa")
            self.assertEqual(x["fondoUrl"], t["fondoUrl"], k)             # el paisaje sigue, suave
            self.assertLess(x["adorno"], 1)
            self.assertGreaterEqual(temas._hsl(x["colores"]["acento"])[2], 0.6 - 1e-6, k)
            self.assertIs(temas.con_integrado(t, False), t)

    def test_se_lee_sobre_el_gris(self):
        for k, t in temas.cargar().items():
            c = temas.con_integrado(t, True)["colores"]
            self.assertLess(temas.brillo(temas.rgb(c["fondo"])), 0.25, k)
            self.assertEqual(c["texto"], "#FFFFFF")


class Concentracion(unittest.TestCase):
    def test_esconde_lo_que_distrae(self):
        t = dict(temas.BASE)
        c = temas.con_concentracion(t, True)
        todos = [m for grupos in c["modulos"].values() for g in grupos for m in g]
        for m in temas.DISTRAEN:
            self.assertNotIn(m, todos)
        self.assertIn("reloj", todos)
        self.assertTrue(all(g for grupos in c["modulos"].values() for g in grupos))     # sin grupos vacíos
        self.assertIs(temas.con_concentracion(t, False), t)

    def test_buscador(self):
        for texto in ("concentr", "foco", "no molestar", "Concentración"):
            self.assertEqual(buscador.resultados(texto, [])[0]["tipo"], "concentracion", texto)
        self.assertFalse(any(r["tipo"] == "concentracion" for r in buscador.resultados("co", [])))


class LupaDeWindows(unittest.TestCase):
    def test_lupas(self):
        d = tempfile.mkdtemp()
        try:
            self.assertEqual(temas.imagenes_lupa("windows", d), {})         # sin las imágenes: el glifo
            for n in ("SearchIconOnDark", "SearchIconOnLight"):
                open(os.path.join(d, n + ".scale-400.png"), "wb").close()
            l = temas.imagenes_lupa("windows", d)
            self.assertTrue(l["oscuro"].startswith("file:///") and l["oscuro"].endswith("SearchIconOnDark.scale-400.png"))
            self.assertEqual(temas.imagenes_lupa("windows_mono", d), {})
            self.assertEqual(temas.imagenes_lupa("lupa", d), {})
        finally:
            shutil.rmtree(d)

    def test_todos_los_iconos_tienen_glifo(self):
        for k in temas.DISENOS["icono_busqueda"]:
            self.assertIn(k, temas.GLIFOS)
        for k in temas.DISENOS["icono_vista"]:
            self.assertIn(k, temas.GLIFOS_VISTA)


class IslaColores(unittest.TestCase):
    def test_color_por_tipo(self):
        col = {"acento": "#112233", "alerta": "#FF0000"}
        self.assertEqual(isla.color_de("musica", col).name(), "#112233")
        self.assertEqual(isla.color_de("error", col).name(), "#ff0000")
        self.assertEqual(isla.color_de("ok", col).name(), isla.COLORES["ok"].lower())
        self.assertEqual(isla.color_de("raro", col).name(), "#112233")


class PanelesDeWindows(unittest.TestCase):
    PANT = (0, 0, 1920, 1080)

    def test_reconoce_los_paneles(self):
        rapidos = (1536, 0, 1920, 1032)
        self.assertTrue(paneles.es_panel(r"C:\Windows\SystemApps\ShellHost.exe", rapidos, self.PANT))
        self.assertTrue(paneles.es_panel("ShellExperienceHost.exe", (1560, 0, 1920, 1032), self.PANT))
        self.assertFalse(paneles.es_panel("notepad.exe", rapidos, self.PANT))
        self.assertFalse(paneles.es_panel("ShellHost.exe", (100, 0, 484, 1032), self.PANT))      # fuera de su esquina
        self.assertFalse(paneles.es_panel("ShellHost.exe", (1536, 900, 1920, 1032), self.PANT))  # bajito: otra cosa
        self.assertFalse(paneles.es_panel("ShellHost.exe", self.PANT, self.PANT))                # pantalla entera

    def test_destino(self):
        rect = (1536, 0, 1920, 1032)
        self.assertEqual(paneles.destino("izquierda", rect, self.PANT, (0, 0, 60, 1080)), (60, 48))
        self.assertEqual(paneles.destino("derecha", rect, self.PANT, (1860, 0, 1920, 1080)), (1860 - 384, 48))
        self.assertIsNone(paneles.destino("abajo", rect, self.PANT, (0, 1020, 1920, 1080)))
        self.assertIsNone(paneles.destino("arriba", rect, self.PANT, (0, 0, 1920, 60)))


class TodoCarga(unittest.TestCase):
    """Lo que el resto de pruebas no importa: barra.pyw (se ejecuta, no se importa) y el QML."""

    def test_barra_pyw_compila(self):
        import ast
        raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        with open(os.path.join(raiz, "barra.pyw"), encoding="utf-8") as f:
            codigo = f.read()
        ast.parse(codigo, "barra.pyw")
        compile(codigo, "barra.pyw", "exec")

    def test_qml_compila(self):
        import glob
        from PySide6.QtCore import QUrl
        from PySide6.QtGui import QGuiApplication
        from PySide6.QtQml import QQmlComponent, QQmlEngine
        from PySide6.QtQuickControls2 import QQuickStyle
        # Como en barra.pyw: sin esto, QtQuick.Controls busca el estilo nativo de Windows, que la copia
        # instalada no lleva (installer/build.py), y la prueba solo pasaba con PySide6 entero.
        QQuickStyle.setStyle("Basic")
        app = QGuiApplication.instance() or QGuiApplication([])        # noqa: F841
        vidrio.registrar_tipo()
        raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        motor = QQmlEngine()
        malos = {}
        archivos = sorted(glob.glob(os.path.join(raiz, "qml", "*.qml")))
        self.assertGreater(len(archivos), 10)
        for f in archivos:
            c = QQmlComponent(motor, QUrl.fromLocalFile(f))
            if c.isError():
                malos[os.path.basename(f)] = [e.toString() for e in c.errors()]
        self.assertEqual(malos, {})


class MenuDeAjustes(unittest.TestCase):
    def test_aplicar_no_toca_el_original(self):
        from barra import menu
        a = {"tema": "x", "disenos": {"hora": "tema"}}
        b = menu.aplicar(a, [["disenos.hora", "agujas"], ["formatos.x", "dock"], ["tema", "y"]])
        self.assertEqual(b, {"tema": "y", "disenos": {"hora": "agujas"}, "formatos": {"x": "dock"}})
        self.assertEqual(a, {"tema": "x", "disenos": {"hora": "tema"}})

    def test_clave_cambia_con_el_contexto(self):
        from barra import menu
        c = [["disenos.hora", "agujas"]]
        self.assertEqual(menu.clave(c, ["original"]), menu.clave(c, ["original"]))
        self.assertNotEqual(menu.clave(c, ["original"]), menu.clave(c, ["tokyo"]))

    def test_datos_para_qml(self):
        from barra import menu
        hechos = []

        class Estudio:
            def __init__(self):
                self.pedidos = []

            def pedir(self, cambios, recorte, listo, urgente=False, etiqueta=""):
                self.pedidos.append((cambios, recorte, etiqueta))

        def datos():
            return {"colores": {}, "categorias": [{"titulo": "Hora", "secciones": [
                {"titulo": "Hora y fecha", "tipo": "imagenes", "opciones": [
                    {"texto": "Agujas", "elegido": False, "hacer": lambda: hechos.append(1), "cambios": [["disenos.hora", "agujas"]], "recorte": "reloj"},
                    {"texto": "Oculto", "elegido": True, "hacer": lambda: None, "cambios": [["x", 0]], "recorte": "", "sin_miniatura": True}]}]}],
                "rapidos": [{"texto": "Atajos", "marcado": True, "hacer": lambda: hechos.append(2)}]}
        d = tempfile.mkdtemp()
        try:
            e = Estudio()
            m = menu.Menu(datos, e, d, None)
            m.refrescar(["ctx"])
            ops = m.datos["categorias"][0]["secciones"][0]["opciones"]
            self.assertEqual([o["id"] for o in ops], ["0.0.0", "0.0.1"])
            self.assertTrue(all("hacer" not in o and "cambios" not in o for o in ops))     # a QML, sin funciones
            self.assertEqual(len(e.pedidos), 1)                     # «Oculto» no lleva miniatura
            self.assertEqual(e.pedidos[0][1:], ("reloj", "0.0.0"))
            m.refrescar(["ctx"])
            self.assertEqual(len(e.pedidos), 1)                     # ya pedida: no se pide otra vez
            m.pulsar("0.0.0")
            m.pulsar("r.0")
            self.assertEqual(hechos, [1, 2])
        finally:
            shutil.rmtree(d)

    def test_deshacer_y_confirmar(self):
        from barra import menu
        estado = {"a": 1}
        pedidas = []

        def poner(v):
            estado.clear()
            estado.update(v)

        def datos():
            return {"colores": {}, "rapidos": [], "categorias": [{"titulo": "X", "secciones": [
                {"titulo": "Posición", "tipo": "opciones", "opciones": [
                    {"texto": "Izquierda", "hacer": lambda: estado.update(a=2)},
                    {"texto": "Nada", "hacer": lambda: None},
                    {"texto": "Borrar", "hacer": lambda: estado.update(a=9), "confirmar": ("¿Seguro?", "Borrar")}]}]}]}
        d = tempfile.mkdtemp()
        try:
            m = menu.Menu(datos, None, d, None, estado=(lambda: dict(estado), poner))
            m.confirmarPedido.connect(lambda i, t, b: pedidas.append((i, t, b)))
            m.refrescar([])
            self.assertNotIn("confirmar", m.datos["categorias"][0]["secciones"][0]["opciones"][2])   # a QML, no
            m.pulsar("0.0.1")
            self.assertFalse(m.puedeDeshacer)                     # no cambió nada: nada que deshacer
            m.pulsar("0.0.0")
            self.assertEqual((estado, m.puedeDeshacer, m.textoDeshacer), ({"a": 2}, True, "Posición: Izquierda"))
            m.deshacer()
            self.assertEqual((estado, m.puedeDeshacer), ({"a": 1}, False))
            m.pulsar("0.0.2")
            self.assertEqual((estado, pedidas), ({"a": 1}, [("0.0.2", "¿Seguro?", "Borrar")]))     # primero, preguntar
            m.confirmar("0.0.2")
            self.assertEqual(estado, {"a": 9})
        finally:
            shutil.rmtree(d)

    def test_texto_del_aviso(self):
        from barra import menu
        self.assertEqual(menu.texto_cambio({"texto": "Agrupar", "marcado": False}, {"tipo": "interruptores", "titulo": "Ventanas"}),
                         "Agrupar: sí")
        self.assertEqual(menu.texto_cambio({"texto": "Agrupar", "marcado": True}, {"tipo": "interruptores"}), "Agrupar: no")
        self.assertEqual(menu.texto_cambio({"texto": "Restablecer"}, {"tipo": "botones", "titulo": "Tus ajustes"}), "Restablecer")

    def test_miniatura_pegada_sin_recuadro(self):
        from PySide6.QtGui import QColor, QImage
        from barra import menu
        self.assertTrue(menu.pegada({"recorte": "reloj"}))
        self.assertFalse(menu.pegada({"recorte": "~inicio"}) or menu.pegada({"recorte": ""}))
        img = QImage(40, 30, QImage.Format.Format_ARGB32)
        img.fill(QColor(0, 0, 0, 0))
        out = menu.Menu._encuadre(img, {"recorte": "reloj"}, QColor("#336699"))
        self.assertEqual(out.height(), 24)                            # sin el filo de arriba y abajo
        self.assertEqual(QColor(out.pixel(5, 5)).name(), "#336699")    # lo transparente, del color de la barra
        larga = QImage(900, 20, QImage.Format.Format_ARGB32)
        larga.fill(QColor(255, 0, 0))
        self.assertEqual(menu.Menu._encuadre(larga, {"proporcion": 6}).width(), 120)

    def test_png_guarda_la_transparencia(self):
        # El estudio pasa las imágenes en PNG: en BMP lo transparente llegaba negro.
        from PySide6.QtGui import QColor, QImage
        img = QImage(4, 4, QImage.Format.Format_ARGB32)
        img.fill(QColor(0, 0, 0, 0))
        with tempfile.TemporaryDirectory() as d:
            ruta = os.path.join(d, "x.png")
            self.assertTrue(img.save(ruta, "PNG", 100))
            self.assertEqual(QImage(ruta).pixelColor(0, 0).alpha(), 0)


class WCAG(unittest.TestCase):
    """WCAG 2.1 AA en todos los temas, gamas, momentos y con «Como Windows»:
    1.4.3 texto 4,5:1 y 1.4.11 gráficos e indicadores 3:1, contra el peor fondo."""

    def test_todos_los_temas_cumplen(self):
        import itertools
        from barra.temas import rgb, contraste
        fallos = []
        for ident, t0 in temas.cargar().items():
            for mom, integ in itertools.product(cielo.MOMENTOS, (False, True)):
                var = "tema"
                t = temas.con_accesible(temas.con_integrado(temas.con_momento(t0, mom), integ))
                c, fondos = t["colores"], temas.fondos_reales(t["colores"], t["forma"])
                isla_ = [tuple(rgb(c["fondo"])[:3])]
                reglas = [("texto", temas.TEXTO, fondos), ("tenue", temas.TEXTO, fondos), ("acento", temas.TEXTO, fondos),
                          ("acento_grafico", temas.GRAFICO, fondos),
                          ("alerta", temas.GRAFICO, fondos), ("isla_texto", temas.TEXTO, isla_), ("isla_tenue", temas.TEXTO, isla_),
                          ("isla_ok", temas.GRAFICO, isla_), ("isla_aviso", temas.GRAFICO, isla_), ("isla_acento", temas.GRAFICO, isla_),
                          ("isla_alerta", temas.GRAFICO, isla_)]
                reglas += [(k, temas.GRAFICO, fondos) for k in ("medidor1", "medidor2", "medidor3") if c.get(k)]
                for k, minimo, f in reglas:
                    if k in ("texto", "tenue") and t.get("contorno"):
                        continue
                    peor = min(contraste(rgb(c[k])[:3], x) for x in f)
                    if peor < minimo:
                        fallos.append((ident, var, mom, integ, k, c[k], round(peor, 2)))
        self.assertEqual(fallos, [])

    def test_translucida_sobre_lo_que_hay_detras(self):
        from barra.temas import rgb, contraste
        import colorsys
        # Un fondo de pantalla de 40 x 40: arriba claro, la franja de abajo azul oscuro y morado.
        pix = [(240, 240, 240) if y < 36 else ((20, 30, 90) if x % 2 else (70, 20, 110)) for x in range(40) for y in range(40)]
        detras = temas.fondo_detras(pix, "abajo")
        self.assertEqual(len(detras), 2)
        self.assertTrue(all(max(c) < 0.5 for c in detras))            # solo la franja de la barra, no lo claro de arriba
        self.assertIsNone(temas.fondo_detras(pix[:10], "abajo"))
        self.assertIsNone(temas.fondo_detras(pix, "raro"))
        t = temas.con_opacidad(temas.cargar()["original"], 20, 0.1)          # tapa la mitad (#85…), como el 50 % de antes
        self.assertLess(rgb(t["colores"]["fondo"])[3], 1)
        peor_caso = temas.con_accesible(t)["colores"]
        real = temas.con_accesible(t, detras)["colores"]
        # Sin saber lo de detrás, el acento se queda casi blanco; sabiéndolo, vuelve a tener color...
        sat = lambda c: colorsys.rgb_to_hsv(*rgb(c)[:3])[1]           # noqa: E731
        self.assertLess(sat(peor_caso["acento_grafico"]), 0.2)
        self.assertGreater(sat(real["acento_grafico"]), 0.3)
        # ...y sigue cumpliendo contra todo lo que se ve de verdad tras la barra.
        fondos = temas.fondos_reales(real, t["forma"], detras)
        for k, minimo in (("texto", temas.TEXTO), ("acento", temas.TEXTO), ("acento_grafico", temas.GRAFICO),
                          ("alerta", temas.GRAFICO)):
            self.assertGreaterEqual(min(contraste(rgb(real[k])[:3], f) for f in fondos), minimo, k)

    def test_ajustar(self):
        negro = [(0.0, 0.0, 0.0)]
        self.assertEqual(temas.ajustar("#FFFFFF", negro, 4.5), "#FFFFFF")       # si ya cumple, igual
        oscuro = temas.ajustar("#333333", negro, 4.5)
        self.assertGreaterEqual(temas.contraste(temas.rgb(oscuro)[:3], negro[0]), 4.5)
        self.assertEqual(temas.ajustar("", negro, 4.5), "")


class Widgets(unittest.TestCase):
    def test_diseno_elegido(self):
        t = temas.cargar()["original"]
        x = temas.con_widgets(t, {"medidor": "anillo", "clima": "tema", "cava": "bloques"})
        self.assertEqual(x["medidor"], "anillo")
        self.assertEqual(x["clima"], t["clima"])            # «Del tema»
        self.assertEqual(x.get("cava"), t.get("cava"))       # un widget que ya no existe no cambia nada

    def test_apagados_fuera(self):
        t = temas.cargar()["original"]
        x = temas.con_widgets(t, {}, sistema=False)
        todos = [m for grupos in x["modulos"].values() for g in grupos for m in g]
        self.assertNotIn("sistema", todos)
        self.assertNotIn("claudito", todos)
        con = {**t, "modulos": {**t["modulos"], "derecha": [["claudito"]] + t["modulos"]["derecha"]}}
        self.assertNotIn("claudito", str(temas.con_widgets(con, {})["modulos"]))     # un tema propio de antes
        self.assertTrue(all(g for grupos in x["modulos"].values() for g in grupos))

    def test_diseños_existen_en_qml(self):
        raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        def leer(f):
            with open(os.path.join(raiz, "qml", f), encoding="utf-8") as h:
                return h.read()
        qml = {k: leer(f) for k, f in (("clima", "Clima.qml"), ("medidor", "Medidor.qml"))}
        for cual, d in ((k, temas.DISENOS[k]) for k in qml):
            for k in d:
                if k not in ("tema", "texto", "barras", "emoji"):       # los de por defecto no se nombran
                    self.assertIn('"%s"' % k, qml[cual], (cual, k))


class WidgetsEnTodosLosFormatos(unittest.TestCase):
    def test_lo_elegido_manda(self):
        t = temas.cargar()["original"]
        for f in temas.FORMATOS:
            x = temas.con_widgets(temas.con_formato(t, f), {"medidor": "anillo", "busqueda": "pastilla"})
            self.assertEqual((x["medidor"], x["busqueda"]), ("anillo", "pastilla"), f)


class RetoquesVisuales(unittest.TestCase):
    def test_sin_visualizador_ni_pincel(self):
        for ident, t in temas.cargar().items():
            x = temas.con_widgets(t, {})
            todos = [m for z in x["modulos"].values() for g in z for m in g]
            self.assertNotIn("musica", todos, ident)          # la música va en el Reloj vivo
            self.assertNotIn("temas", todos, ident)
            self.assertTrue(all(g for z in x["modulos"].values() for g in z), ident)

    def test_ajustes_sin_claudito(self):
        a = ajustes.normalizar({"disenos": {"claudito": "paseo", "hora": "pastilla"}}, {"tokyo": 1}, temas.FORMATOS)
        self.assertEqual(a["disenos"], {})             # sin temas ya no hay estilos que elegir
        self.assertTrue(a["acrilico"] and a["separar"])

    def test_esquinas_distintas(self):
        from PySide6.QtCore import QPointF, QRectF
        c = vidrio.camino_esquinas(QRectF(0, 0, 100, 40), [0, 20, 0, 20])
        self.assertTrue(c.contains(QPointF(1, 1)))          # arriba izquierda: recta
        self.assertFalse(c.contains(QPointF(99, 1)))        # arriba derecha: redondeada
        self.assertTrue(c.contains(QPointF(50, 20)))


class LetraSinBucles(unittest.TestCase):
    def test_el_eje_no_lee_el_tamano(self):
        # font.variableAxes que lee font.pixelSize se vuelve a pedir al cambiar (bucle de enlaces en cada texto)
        raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        for n in os.listdir(os.path.join(raiz, "qml")):
            with open(os.path.join(raiz, "qml", n), encoding="utf-8") as f:
                for i, linea in enumerate(f, 1):
                    if "font.variableAxes" in linea:
                        eje = linea.split("font.variableAxes", 1)[1].split(";")[0]
                        self.assertNotIn("font.pixelSize", eje, f"{n}:{i}")


class Modos(unittest.TestCase):
    """barra/modos.py: lo de Núcleo Bar (modos, Turbo, hoy, órdenes), sin tocar Windows."""

    def setUp(self):
        from barra import modos
        self.m = modos

    def test_normaliza_lo_guardado(self):
        a = self.m.normalizar({"activo": "nada", "turbo": {"minutos": 7, "on": 1, "previo": "x"}, "temperatura": 3,
                               "auto": {"relax": True}, "propios": [{"nombre": " Estudio "}, {"nombre": ""}, "x"]})
        self.assertEqual(a["activo"], "")
        self.assertEqual(a["turbo"]["minutos"], 60)
        self.assertTrue(a["turbo"]["on"])
        self.assertEqual(a["turbo"]["previo"], "")
        self.assertEqual(a["temperatura"], 85)
        self.assertEqual(a["auto"], {"juego": True, "llamada": True, "relax": True})
        self.assertEqual([p["nombre"] for p in a["propios"]], ["Estudio"])
        self.assertTrue(a["propios"][0]["id"].startswith("propio:"))
        self.assertEqual(self.m.normalizar(None)["auto"]["juego"], True)
        # quién puso el modo sobrevive a un reinicio, pero solo si sigue puesto ese modo
        self.assertEqual(self.m.normalizar({"activo": "juego", "fuente": "juego"})["fuente"], "juego")
        self.assertEqual(self.m.normalizar({"activo": "foco", "fuente": "juego"})["fuente"], "")

    def test_modos_propios(self):
        uno = self.m.limpiar_modo({"nombre": "Lectura", "perfil": "ahorro", "no_molestar": True, "glifo": "?"}, ahora=1)
        self.assertEqual((uno["perfil"], uno["no_molestar"], uno["glifo"]), ("ahorro", True, self.m.GLIFOS_PROPIOS[0]))
        lista = self.m.guardar_modo([], uno)
        cambiado = self.m.guardar_modo(lista, {**uno, "nombre": "Leer"})
        self.assertEqual([p["nombre"] for p in cambiado], ["Leer"])
        llena = [self.m.limpiar_modo({"nombre": f"m{i}"}, ahora=i + 10) for i in range(self.m.MAX_PROPIOS)]
        self.assertIsNone(self.m.guardar_modo(llena, {"nombre": "otro"}, ahora=99))
        self.assertIsNone(self.m.limpiar_modo({"nombre": "  "}))

    def test_automaticos_como_nucleo(self):
        d = self.m.decidir_auto
        auto = {"juego": True, "llamada": True, "relax": True}
        self.assertEqual(d(auto, True, False, False, "", "", ""), ("juego", "juego", ""))
        # el juego manda sobre la llamada y la hora de relax
        self.assertEqual(d(auto, True, True, True, "", "", "")[0], "juego")
        # se acaba el juego: vuelve a Estándar el modo que puso la regla
        self.assertEqual(d(auto, False, False, False, "juego", "juego", ""), ("", "", ""))
        # lo cambiaste a mano: la regla calla hasta que acabe lo que la disparó
        self.assertEqual(d(auto, True, False, False, "foco", "juego", ""), (None, "", "juego"))
        self.assertEqual(d(auto, True, False, False, "foco", "", "juego"), (None, "", "juego"))
        self.assertEqual(d(auto, False, False, False, "foco", "", "juego"), (None, "", ""))
        # con un modo puesto a mano, una regla nueva no lo pisa
        self.assertEqual(d(auto, False, True, False, "foco", "", ""), (None, "", ""))
        self.assertEqual(d({"juego": False, "llamada": False, "relax": False}, True, True, True, "", "", ""), (None, "", ""))

    def test_disparadores(self):
        self.assertTrue(self.m.hay_juego([r"C:\Program Files (x86)\Steam\steamapps\common\Hades\Hades.exe"]))
        self.assertTrue(self.m.hay_juego([r"D:\Riot Games\VALORANT\live\VALORANT.exe"]))
        # LoL: el lobby no es partida; la partida, sí
        self.assertFalse(self.m.hay_juego([r"F:\Riot Games\League of Legends\LeagueClientUx.exe",
                                           r"F:\Riot Games\League of Legends\LeagueClientUxRender.exe"]))
        self.assertTrue(self.m.hay_juego([r"F:\Riot Games\League of Legends\Game\League of Legends.exe"]))
        self.assertFalse(self.m.hay_juego([r"C:\Program Files\Steam\steam.exe", ""]))
        # los lanzadores viven en las mismas carpetas y no son juegos
        self.assertFalse(self.m.hay_juego([r"C:\Users\x\AppData\Local\Epic Games\Launcher\EpicGamesLauncher.exe",
                                           r"F:\Riot Games\Riot Client\RiotClientServices.exe"]))
        self.assertTrue(self.m.hay_juego([r"C:\Program Files\Epic Games\Fortnite\FortniteGame\Binaries\Win64\Fortnite.exe"]))
        self.assertTrue(self.m.hay_llamada([r"C:\Users\x\AppData\Local\Discord\app-1.0\Discord.exe"]))
        self.assertFalse(self.m.hay_llamada([r"C:\Program Files\OBS\obs64.exe"]))
        self.assertTrue(self.m.es_hora_relax(23) and self.m.es_hora_relax(3))
        self.assertFalse(self.m.es_hora_relax(6) or self.m.es_hora_relax(21))

    def test_turbo_y_hoy(self):
        t = {"on": True, "hasta": 1000.0, "lapso": 600}
        self.assertEqual(self.m.turbo_queda(t, 900), 100)
        self.assertEqual(self.m.turbo_queda(t, 2000), 0)
        self.assertIsNone(self.m.turbo_queda({**t, "hasta": 0}, 900))
        self.assertIsNone(self.m.turbo_queda({**t, "on": False}, 900))
        hoy = self.m.leer_hoy({"dia": "2026-12-12", "pomodoros": 2, "foco": 3000, "modos": {"foco": 120, "x": "y"}}, "2026-12-12")
        self.assertEqual((hoy["pomodoros"], hoy["modos"]), (2, {"foco": 120}))
        self.assertEqual(self.m.leer_hoy(hoy, "2026-12-13"), self.m.hoy_vacio("2026-12-13"))
        self.assertEqual(self.m.duracion(4500), "1 h 15 min")

    def test_ordenes(self):
        o = self.m.orden
        self.assertEqual(o("Juego"), {"modo": "juego"})
        self.assertEqual(o("modo relax"), {"modo": "relax"})
        self.assertEqual(o("estándar"), {"modo": ""})
        self.assertEqual(o("turbo"), {"turbo": 60})
        self.assertEqual(o("turbo 30"), {"turbo": 30})
        self.assertEqual(o("turbo off"), {"turbo": -1})
        self.assertEqual(o("vol 150"), {"volumen": 100})
        self.assertEqual(o("foco 45"), {"foco": 45})
        self.assertEqual(o("pomodoro"), {"foco": 0})
        self.assertEqual(o("10 min"), {"temporizador": 10})
        self.assertEqual(o("parar"), {"parar": True})
        self.assertIsNone(o("spotify"))
        self.assertIsNone(o(""))

    def test_raton_de_dareu_mouse(self):
        h = 3600.0
        muestras = [[0, 100, True]] + [[h * i, 100 - i, False] for i in range(1, 11)]
        self.assertEqual(self.m._pronostico(muestras), 90.0)
        self.assertEqual(self.m._pronostico(muestras + [[11 * h, 90, True]]), -1)


class Actividades(unittest.TestCase):
    """La isla dinámica: qué hay en marcha y en qué orden (barra/actividades.py)."""
    def test_nada(self):
        self.assertEqual(actividades.juntar(), [])
        self.assertEqual(actividades.juntar(cuenta={}, progreso={}, modos={"activo": "", "turbo": False},
                                            cancion={"titulo": "x", "sonando": False}), [])

    def test_orden(self):
        hay = actividades.juntar(microfono=["Teams"], cuenta={"texto": "18:42", "fase": "trabajo", "pomodoro": True, "parte": 0.25},
                                 concentrado=True, progreso={"estado": "normal", "valor": 64, "nombre": "Edge", "icono": "img", "mas": 0},
                                 modos={"activo": "juego", "nombre": "Juego", "glifo": "g", "turbo": True, "turboQueda": 1440, "turboParte": 0.4},
                                 cancion={"titulo": "Canción", "artista": "Artista", "sonando": True, "portada": "p"})
        self.assertEqual([a["id"] for a in hay], list(actividades.ORDEN))
        por = {a["id"]: a for a in hay}
        self.assertEqual(por["cuenta"]["texto"], "Pomodoro 18:42")
        self.assertEqual(por["descarga"]["texto"], "64 %")
        self.assertAlmostEqual(por["descarga"]["parte"], 0.64)
        self.assertEqual(por["turbo"]["texto"], "Turbo 24 min")
        self.assertEqual(por["musica"]["imagen"], "p")
        for a in hay:
            self.assertEqual(set(a), {"id", "icono", "imagen", "disco", "texto", "titulo", "detalle", "parte", "tono"})

    def test_detalles(self):
        mudo = actividades.juntar(microfono=["Discord"], micro_mudo=True)[0]
        self.assertEqual((mudo["id"], mudo["tono"], mudo["texto"]), ("microfono", "alerta", "Micro silenciado · Discord"))
        self.assertTrue(mudo["mudo"])
        self.assertEqual(actividades.juntar(micro_mudo=True), [])          # silenciado sin nadie grabando: nada
        self.assertNotIn("mudo", actividades.juntar(microfono=["Discord"])[0])
        mic = actividades.juntar(microfono=["Teams", "Discord", ""])[0]
        self.assertEqual((mic["texto"], mic["detalle"]), ("Micrófono · 2", "Teams, Discord"))
        sin = actividades.juntar(progreso={"estado": "indeterminado", "valor": 0, "nombre": "Copiar"})[0]
        self.assertEqual((sin["texto"], sin["parte"]), ("Trabajando", -1))
        self.assertEqual(actividades.juntar(progreso={"estado": "error", "valor": 10})[0]["tono"], "alerta")
        turbo = actividades.juntar(modos={"turbo": True, "turboQueda": -1})[0]
        self.assertEqual((turbo["texto"], turbo["parte"]), ("Turbo", -1))
        self.assertEqual(actividades.juntar(modos={"turbo": True, "turboQueda": 4000, "turboParte": 1})[0]["texto"], "Turbo 1 h 07 min")
        hecho = actividades.juntar(cuenta={"texto": "¡Tiempo!", "hecho": True, "parte": 1})[0]
        self.assertEqual(hecho["texto"], "¡Tiempo!")
        self.assertEqual(actividades.juntar(cuenta={"texto": "4:00", "fase": "descanso", "pomodoro": True})[0]["tono"], "acento2")



class BuscadorDesdeElDock(unittest.TestCase):
    P = (0, 0, 1920, 1080)
    DOCK = {"abajo": (660, 1017, 600, 60), "arriba": (660, 3, 600, 60),
            "izquierda": (3, 300, 60, 480), "derecha": (1857, 300, 60, 480)}

    def test_sale_del_dock_y_queda_encima(self):
        for lado, d in self.DOCK.items():
            x, y = buscador.junto_al_dock(d, 560, 400, lado, self.P)
            # Junto al dock, sin taparlo (el dock, más ancho, asomaba a los lados).
            h = buscador.HUECO
            if lado == "abajo":
                self.assertEqual((x + 280, y + 400), (960, d[1] - h))
            elif lado == "arriba":
                self.assertEqual((x + 280, y), (960, d[1] + d[3] + h))
            elif lado == "izquierda":
                self.assertEqual((x, y + 200), (d[0] + d[2] + h, 540))
            else:
                self.assertEqual((x + 560, y + 200), (d[0] - h, 540))
            dock, busc = (d[0], d[1], d[0] + d[2], d[1] + d[3]), (x, y, x + 560, y + 400)
            self.assertFalse(busc[0] < dock[2] and dock[0] < busc[2] and busc[1] < dock[3] and dock[1] < busc[3], lado)

    def test_no_se_sale_de_la_pantalla(self):
        x, y = buscador.junto_al_dock((1800, 1017, 100, 60), 560, 1200, "abajo", self.P)
        self.assertEqual((x, y), (1920 - 560, 0))
        x, y = buscador.junto_al_dock((3, 10, 60, 100), 560, 400, "izquierda", (1920, 0, 1920, 1080))
        self.assertEqual((x, y), (1920, 0))         # el dock fuera de esa pantalla: dentro de ella

    def test_radios_pendientes_hasta_saberlo(self):
        # Antes de que Windows diga cómo están, ni encendidos ni apagados: un clic los cambiaría al revés.
        r = {x["id"]: x for x in buscador.accesos({"radios": False, "wifi": True, "bluetooth": False}, False)}
        self.assertTrue(r["wifi"]["pendiente"] and r["bluetooth"]["pendiente"])
        self.assertFalse(r["wifi"]["activo"])
        r = {x["id"]: x for x in buscador.accesos({"radios": True, "wifi": False, "bluetooth": True, "silencio": True}, True)}
        self.assertEqual((r["wifi"]["activo"], r["bluetooth"]["activo"], r["sonido"]["activo"], r["concentracion"]["activo"]),
                         (False, True, False, True))
        self.assertFalse(r["bluetooth"]["pendiente"])
        r = {x["id"]: x for x in buscador.accesos({"radios": True, "bluetooth": True, "ocupado": "bluetooth"}, False)}
        self.assertTrue(r["bluetooth"]["pendiente"])          # cambiándose

    def test_el_campo_escucha_mientras_crece(self):
        # Lo que se escribe justo tras Alt+Espacio no se pierde: el campo está desde el principio,
        # aunque no se vea hasta la mitad de la animación.
        from PySide6.QtWidgets import QApplication
        from PySide6.QtCore import QEvent, Qt
        from PySide6.QtGui import QKeyEvent
        app = QApplication.instance()
        if app is not None and not isinstance(app, QApplication):
            self.skipTest("ya hay una QGuiApplication")
        app = app or QApplication([])                          # noqa: F841
        s = buscador.Buscador(lambda r: None, lambda r: None, lambda i: None)
        lejos = (-6000, -6000)
        s.mostrar(lambda an, al: lejos, temas.con_formato(temas.cargar()["original"]), [], {},
                  dock=(-6000, -6000, 400, 54), animar=True)
        try:
            self.assertTrue(s.entrada.isVisibleTo(s))
            self.assertEqual(s.entrada.placeholderText(), "")       # aún no se ve
            for ch in "calc":
                QApplication.sendEvent(s.entrada, QKeyEvent(QEvent.Type.KeyPress, ord(ch.upper()), Qt.KeyboardModifier.NoModifier, ch))
            self.assertEqual(s.entrada.text(), "calc")
            s._paso(1.0)
            self.assertIn("color: #", s.entrada.styleSheet())       # ya se ve, con el color del tema
            self.assertEqual(s.entrada.text(), "calc")
        finally:
            s._anim.stop()
            s.hide()

    def test_casilla_rapida(self):
        # 6 casillas en 560 - 24 px: unos 89 px cada una
        self.assertEqual([buscador.casilla_rapida(x, 6) for x in (0, 11, 12, 101, 102, 547, 548, 600)],
                         [-1, -1, 0, 0, 1, 5, -1, -1])
        self.assertEqual(buscador.casilla_rapida(100, 0), -1)

    def test_entre(self):
        a, b = (0, 0, 100, 50), (100, 200, 300, 450)
        self.assertEqual(buscador.entre(a, b, 0), a)
        self.assertEqual(buscador.entre(a, b, 1), b)
        self.assertEqual(buscador.entre(a, b, 0.5), (50, 100, 200, 250))


class OrdenesEnElBuscador(unittest.TestCase):
    """«turbo 30», «juego», «vol 50»... en el buscador de la barra (modos.orden y modos.describir)."""
    def primero(self, texto):
        return buscador.resultados(texto, [])[0]

    def test_ordenes(self):
        for texto, nombre in (("turbo 30", "Turbo 30 min"), ("turbo off", "Quitar Turbo"), ("juego", "Modo Juego"),
                              ("vol 50", "Volumen al 50 %"), ("foco 45", "Foco: pomodoro de 45 min"), ("normal", "Volver al modo estándar")):
            r = self.primero(texto)
            self.assertEqual((r["tipo"], r["nombre"], r["id"]), ("orden", nombre, texto))

    def test_los_temporizadores_no_se_repiten(self):
        tipos = [r["tipo"] for r in buscador.resultados("10 min", [])]
        self.assertIn("temporizador", tipos)
        self.assertNotIn("orden", tipos)
        self.assertNotIn("orden", [r["tipo"] for r in buscador.resultados("pomodoro", [])])

    def test_lo_que_no_es_orden(self):
        self.assertNotIn("orden", [r["tipo"] for r in buscador.resultados("bloc de notas", [])])
        from barra import modos
        self.assertEqual(modos.describir(None), "")


class FondosDeLosTemas(unittest.TestCase):
    """Cada temas/<tema>/Fondo.qml carga sin errores y dibuja algo en los extremos del dock
    (un error de QML deja el dock sin fondo y la barra no lo dice)."""

    def test_cargan_y_dibujan(self):
        from PySide6.QtCore import QObject, Property, QTimer, QUrl, Signal, Slot, QEventLoop
        from PySide6.QtGui import QGuiApplication
        from PySide6.QtQuick import QQuickView
        app = QGuiApplication.instance() or QGuiApplication([])        # noqa: F841

        class Barra(QObject):
            cambio = Signal()

            def __init__(self, momento):
                super().__init__()
                self._m = momento
            tema = Property("QVariant", lambda s: {"colores": {"isla": "#202020", "acento": "#4CC2FF"}, "clara": False,
                                                   "mica": ["#3D7BC4", "#8A5CC0"]}, notify=cambio)
            momento = Property(str, lambda s: s._m, notify=cambio)
            mes = Property(int, lambda s: 1, notify=cambio)
            tonoActivo = Property(str, lambda s: "", notify=cambio)
            mover = Property(bool, lambda s: False, notify=cambio)
            ritmo = Property(int, lambda s: 50, notify=cambio)

            @Slot(result=float)
            def azar(self):
                return 0.5

        raiz = os.path.join(os.path.dirname(__file__), "..", "temas")
        for clave in sorted(os.listdir(raiz)):
            ruta = os.path.join(raiz, clave, "Fondo.qml")
            if not os.path.exists(ruta):
                continue
            for momento in ("dia", "noche"):
                with self.subTest(tema=clave, momento=momento):
                    b = Barra(momento)
                    v = QQuickView()
                    v.rootContext().setContextProperty("barra", b)
                    v.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
                    v.resize(900, 54)
                    v.setSource(QUrl.fromLocalFile(os.path.abspath(ruta)))
                    self.assertEqual([e.toString() for e in v.errors()], [])
                    v.setPosition(-6000, -6000)
                    v.show()
                    espera = QEventLoop()
                    QTimer.singleShot(400, espera.quit)
                    espera.exec()
                    img = v.grabWindow()
                    v.close()
                    # Algo distinto del fondo negro de la ventana en los dos extremos (no en las esquinas).
                    for x0 in (30, 900 - 230):
                        hay = any(img.pixelColor(x, y).lightness() > 12 for x in range(x0, x0 + 200, 3) for y in range(4, 50, 3))
                        self.assertTrue(hay, (clave, momento, x0))


class FuncionesDelRediseno(unittest.TestCase):
    def test_convertir(self):
        c = buscador.convertir
        self.assertEqual(c("10 km a millas"), ("6.21371", "millas"))
        self.assertEqual(c("100 f en c"), ("37.7778", "°C"))
        self.assertEqual(c("0 c a k"), ("273.15", "K"))
        self.assertEqual(c("-40 c a f"), ("-40", "°F"))
        self.assertEqual(c("2 gb a mb"), ("2 048", "mb"))
        self.assertEqual(c("1 tb en kb"), ("1 073 741 824", "kb"))
        self.assertEqual(c("5,5 kg a lb"), ("12.1254", "lb"))
        self.assertEqual(c("1 m to cm"), ("100", "cm"))
        self.assertEqual(c("100 km/h a mph"), ("62.1371", "mph"))
        for nada in ("10 km a kg", "10 km a km", "hola", "10 km", "-500 c a f", "5 manzanas a peras"):
            self.assertIsNone(c(nada), nada)
        r = buscador.resultados("10 km a millas", [])
        self.assertEqual((r[0]["tipo"], r[0]["nombre"], r[0]["valor"]), ("cuenta", "= 6.21371 millas", "6.21371"))

    def test_numero(self):
        self.assertEqual([buscador.numero(x) for x in (0, 1048576, 0.0001234567, 2.5, 1e20)],
                         ["0", "1 048 576", "0.000123457", "2.5", "100 000 000 000 000 000 000"])

    def test_recientes(self):
        with tempfile.TemporaryDirectory() as d:
            for i, n in enumerate(("viejo.docx.lnk", "Descargas.lnk", "nuevo.pdf.lnk", "nota.txt")):
                ruta = os.path.join(d, n)
                open(ruta, "w").close()
                os.utime(ruta, (1000 + i, 1000 + i))
            r = buscador.recientes(d)
            self.assertEqual([x["nombre"] for x in r], ["nuevo.pdf", "viejo.docx"])     # sin carpetas ni otros
            self.assertTrue(r[0]["ruta"].endswith("nuevo.pdf.lnk"))
        self.assertEqual(buscador.recientes(os.path.join(tempfile.gettempdir(), "no-existe-xyz")), [])
        archivos = [{"nombre": "presupuesto.xlsx", "ruta": "C:/r/presupuesto.xlsx.lnk"}, {"nombre": "foto.png", "ruta": "C:/r/f.lnk"}]
        hay = buscador.resultados("presu", [], archivos=archivos)
        self.assertIn(("reciente", "presupuesto.xlsx"), [(x["tipo"], x["nombre"]) for x in hay])
        self.assertNotIn("foto.png", [x["nombre"] for x in hay])
        vacio = buscador.resultados("", [{"id": "a", "nombre": "App"}], {"a": 3}, archivos=archivos * 3)
        self.assertEqual([x["tipo"] for x in vacio], ["app"] + ["reciente"] * buscador.RECIENTES)

    def test_niveles(self):
        n = buscador.niveles({"volumen": 40, "silencio": False, "brillo": 70, "conBrillo": True})
        self.assertEqual([(x["id"], x["valor"]) for x in n], [("volumen", 40), ("brillo", 70)])
        n = buscador.niveles({"volumen": 40, "silencio": True, "brillo": -1, "conBrillo": False})
        self.assertEqual([x["id"] for x in n], ["volumen"])           # sin brillo en un monitor de sobremesa
        self.assertTrue(n[0]["apagado"])
        x0, x1 = buscador.pista(0, 2)
        self.assertEqual(buscador.nivel_en(x0, 2), (0, 0))
        self.assertEqual(buscador.nivel_en(x1 + 10, 2), (0, 100))
        self.assertEqual(buscador.nivel_en((x0 + x1) / 2, 2), (0, 50))
        self.assertEqual(buscador.nivel_en(buscador.pista(1, 2)[1], 2), (1, 100))
        self.assertEqual(buscador.nivel_en(3, 2), (-1, 0))

    def test_deslizador_con_teclado(self):
        from PySide6.QtWidgets import QApplication
        from PySide6.QtCore import QEvent, Qt
        from PySide6.QtGui import QKeyEvent
        app = QApplication.instance()
        if app is not None and not isinstance(app, QApplication):
            self.skipTest("ya hay una QGuiApplication")
        app = app or QApplication([])                          # noqa: F841
        puestos = []
        s = buscador.Buscador(lambda r: None, lambda r: None, lambda i: None, lambda i, v: puestos.append((i, v)))
        rapidos = buscador.accesos({"radios": True}, False)
        s.mostrar(lambda an, al: (-6000, -6000), temas.con_formato(temas.cargar()["original"]), [], {},
                  animar=False, rapidos=rapidos, niveles=buscador.niveles({"volumen": 50}))

        def tecla(k, mods=Qt.KeyboardModifier.NoModifier):
            QApplication.sendEvent(s.entrada, QKeyEvent(QEvent.Type.KeyPress, k, mods))
        try:
            self.assertEqual(s._arriba(), buscador.CABEZA + buscador.RAPIDOS + buscador.NIVELES)
            tecla(Qt.Key.Key_Left)                                 # de la primera casilla hacia atrás: el deslizador
            self.assertEqual(s._rap, len(rapidos))
            tecla(Qt.Key.Key_PageUp)
            tecla(Qt.Key.Key_Right, Qt.KeyboardModifier.ControlModifier)
            self.assertEqual(puestos, [("volumen", 60), ("volumen", 65)])
            tecla(Qt.Key.Key_Return)                               # en un deslizador, Intro no hace nada
            self.assertEqual(len(puestos), 2)
            # Lo que llega de Windows mientras se arrastra no lo mueve.
            s._arrastra = 0
            s.poner_rapidos(rapidos, buscador.niveles({"volumen": 10}))
            self.assertEqual(s.niveles[0]["valor"], 65)
            s._arrastra = -1
            s.poner_rapidos(rapidos, buscador.niveles({"volumen": 10}))
            self.assertEqual(s.niveles[0]["valor"], 10)
        finally:
            s.hide()

    def test_lupa(self):
        t = temas.con_formato(temas.cargar()["original"])
        self.assertEqual([temas.con_lupa(t, k)["lupa"] for k in temas.LUPAS], [0.0, 0.2, 0.38, 0.5])
        self.assertEqual(temas.con_lupa(t, "rara")["lupa"], 0.38)
        # «Grande» no se sale del dock
        self.assertLessEqual(t["icono"] * (1 + temas.LUPA_VALOR["grande"]), t["alto"])
        a = ajustes.normalizar({"lupa": "enorme"}, temas.cargar(), temas.FORMATOS)
        self.assertEqual(a["lupa"], "normal")


class SlotsDeQml(unittest.TestCase):
    def test_lo_que_llama_el_qml_es_slot(self):
        """QML solo puede llamar a los métodos con @Slot: en 2.2.0 el de abrir_inicio quedó encima de otra
        función y el botón Inicio dejó de abrir el menú."""
        import glob
        import re
        raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        llamados = set()
        for f in glob.glob(os.path.join(raiz, "qml", "*.qml")):
            with open(f, encoding="utf-8") as h:
                llamados |= set(re.findall(r"\bbarra\.([a-z_]\w*)\s*\(", h.read()))
        with open(os.path.join(raiz, "barra.pyw"), encoding="utf-8") as h:
            lineas = h.read().split("\n")
        con_slot, sin_slot = set(), set()
        for i, l in enumerate(lineas):
            m = re.match(r"    def (\w+)\(", l)
            if m:
                j = i - 1
                while lineas[j].strip().startswith("@") and not lineas[j].strip().startswith("@Slot"):
                    j -= 1
                (con_slot if lineas[j].strip().startswith("@Slot") else sin_slot).add(m.group(1))
        self.assertIn("abrir_inicio", llamados)
        self.assertEqual(sorted(n for n in llamados if n in sin_slot and n not in con_slot), [])


class V3RedisenioYAuditoria(unittest.TestCase):
    def test_win_usa_getwindowlongptr_64bit(self):
        raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        with open(os.path.join(raiz, "barra", "win.py"), encoding="utf-8") as f:
            src = f.read()
        self.assertNotIn("GetWindowLongW", src)
        self.assertIn("GetWindowLongPtrW", src)

    def test_margenes_duales(self):
        self.assertEqual(sitio.margenes_duales(34, 62), (0, 34, 0, 62))


class V4FluentStudio(unittest.TestCase):
    def test_todos_los_temas_son_translucidos(self):
        for ident, t in temas.cargar((temas.RAIZ,)).items():
            self.assertTrue(t["translucida"], ident)

    def test_version_5(self):
        raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        with open(os.path.join(raiz, "installer", "version.txt"), encoding="ascii") as f:
            self.assertRegex(f.read().strip(), r"^5\.\d+\.\d+$")

    def test_inicio_espacios_y_modos(self):
        from barra import inicio
        for metodo in ("abrir_espacio", "guardar_espacio", "activar_modo"):
            self.assertTrue(hasattr(inicio.Inicio, metodo), metodo)

    def test_mezclador_en_rapido(self):
        from barra import controles
        class FakeBarra:
            _control = type("C", (), {"visible": staticmethod(lambda: True)})()
        c = controles.Controles(FakeBarra())
        leido = []
        c._leer_apps = lambda: leido.append(1)
        c._estado["pestana"] = "rapido"
        c._vigilar_apps()
        c._estado["pestana"] = "sonido"
        c._vigilar_apps()
        c._estado["pestana"] = "foco"
        c._vigilar_apps()
        self.assertEqual(len(leido), 2)

    def test_unwatch_y_gpu_cero_delta(self):
        self.assertTrue(callable(win.unwatch))
        win.unwatch(None)
        g = sistema.Gpu()
        g._cuando = time.perf_counter() + 10.0
        v = g.percent()
        self.assertTrue(v is None or v == 0)

    def test_musica_parar_y_cristal_cache(self):
        from barra import cristal, musica
        self.assertTrue(hasattr(musica.Musica, "parar"))
        c = cristal.Cristal()
        c._ultimo = ("x",)
        c.quitar()
        self.assertIsNone(c._ultimo)
        self.assertEqual(sitio.margenes_duales(34, 0), (0, 34, 0, 0))
        self.assertEqual(sitio.margenes_duales(-5, 10), (0, 0, 0, 10))

    def test_audio_cache_pid_expira(self):
        from unittest import mock
        from barra import audio
        cache = {}
        with mock.patch.object(audio, "exe_of", side_effect=[r"C:\a\uno.exe", r"C:\b\dos.exe"]):
            self.assertTrue(audio._nombre_exe(1234, cache=cache, ahora=10.0).endswith("uno.exe"))
            # Dentro del TTL usa caché
            self.assertTrue(audio._nombre_exe(1234, cache=cache, ahora=20.0).endswith("uno.exe"))
            # Tras expirar vuelve a consultar el proceso (protege contra reciclaje de PID)
            self.assertTrue(audio._nombre_exe(1234, cache=cache, ahora=10.0 + audio.CACHE_PID_TTL + 1).endswith("dos.exe"))

    def test_musica_objeto_context_manager(self):
        from unittest import mock
        from barra import musica
        soltados = []
        with mock.patch.object(musica, "method", return_value=lambda: soltados.append(1)):
            with musica.Objeto(12345) as obj:
                self.assertTrue(bool(obj))
            self.assertFalse(bool(obj))
        self.assertEqual(soltados, [1])

    def test_sin_colision_lupas(self):
        self.assertIsInstance(temas.RUTA_LUPAS_WIN, str)
        self.assertIsInstance(temas.LUPAS, dict)
        self.assertIn("normal", temas.LUPAS)

    def test_dual_superior_y_dock_en_todos_los_temas(self):
        for ident, t in temas.cargar().items():
            base = temas.con_windows_y_opacidad(t, (False, "", ""), "dock", 70, 0.2)
            # Split Studio (Propuesta A)
            sup_a = temas.con_accesible(temas.con_barra_superior(base, islas=False, sistema=True, vista=True, widgets=True, isla_reposo=True))
            self.assertEqual(temas.alto_total(sup_a), temas.ALTO_SUPERIOR, ident)
            self.assertTrue(sup_a["esSuperior"] and not sup_a["islasSuperior"], ident)
            self.assertEqual(sup_a["lado"], "arriba", ident)
            self.assertTrue(sup_a["islaReposo"], ident)
            self.assertEqual(sup_a["modulos"]["izquierda"], [["inicio"], ["vista"], ["sistema"], ["widgets"]], ident)
            # Islas Duales (Propuesta B)
            sup_b = temas.con_accesible(temas.con_barra_superior(base, islas=True))
            self.assertTrue(sup_b["islasSuperior"], ident)
            self.assertEqual(temas.alto_total(sup_b), temas.ALTO_SUPERIOR_ISLAS + 2 * temas.MARGEN_SUPERIOR_ISLAS, ident)
            if t["pixelado"]:
                self.assertEqual(sup_b["radio"], 0, ident)
            # Dock dual (con Lupa recuperada)
            dock = temas.con_accesible(temas.con_dock_dual(base, lupa="grande"))
            self.assertEqual(dock["lupa"], temas.LUPA_VALOR["grande"], ident)
            self.assertEqual(dock["modulos"]["centro"], [["inicio", "tareas"]], ident)
            self.assertEqual(dock["modulos"]["izquierda"], [], ident)
            self.assertEqual(dock["modulos"]["derecha"], [], ident)
            self.assertEqual(temas.alto_total(dock), temas.ALTO_DOCK_DUAL + 2 * temas.MARGEN_DOCK_DUAL, ident)
            if t["pixelado"]:
                self.assertEqual(dock["radio"], 0, ident)

    def test_ajustes_v3_migracion(self):
        ts = temas.cargar()
        viejo = {"tema": "aurora", "lupa": "grande", "opacidad": 80, "fijados": [{"clave": "x", "exe": "x.exe"}]}
        a = ajustes.normalizar(viejo, ts, temas.FORMATOS)
        self.assertEqual(a["disposicion"], "dual")
        self.assertFalse(a["dock_dodge"])
        self.assertTrue(a["isla_reposo"])
        self.assertTrue(a["v3_migrado"])
        self.assertEqual((a["tema"], a["lupa"], a["opacidad"]), ("aurora", "grande", 80))
        # Tras migrar, las elecciones del usuario se respetan
        b = ajustes.normalizar({**a, "disposicion": "dual_islas", "dock_dodge": True, "isla_reposo": False}, ts, temas.FORMATOS)
        self.assertEqual((b["disposicion"], b["dock_dodge"], b["isla_reposo"]), ("dual_islas", True, False))
        # Valor inválido cae al defecto
        c = ajustes.normalizar({**a, "disposicion": "inventada"}, ts, temas.FORMATOS)
        self.assertEqual(c["disposicion"], "dual")


class V5DankMaterial(unittest.TestCase):
    def test_tonos_m3_en_todos_los_temas(self):
        claves = ("surface", "surfaceLow", "surfaceMed", "surfaceHigh", "surfaceHighest",
                  "outline", "outlineSubtle", "spec",
                  "primary", "onPrimary", "primaryCont", "onPrimaryCont",
                  "secondaryCont", "onSecondaryCont", "tertiary", "tertiaryCont", "onTertiaryCont",
                  "error", "onError", "errorCont", "onErrorCont")
        for ident, t in temas.cargar().items():
            acc = temas.con_accesible(t)
            self.assertIn("m3", acc, ident)
            for k in claves:
                self.assertIn(k, acc["m3"], f"{ident}.{k}")
                if k != "spec" or not t["pixelado"]:
                    self.assertTrue(acc["m3"][k].startswith("#"), f"{ident}.{k}")
            if not t["pixelado"]:
                self.assertLessEqual(temas.rgb(acc["m3"]["outline"])[3], 0.16, ident)
                self.assertLessEqual(temas.rgb(acc["m3"]["outlineSubtle"])[3], 0.10, ident)
            hc = temas.con_alto_contraste(t, {"fondo": "#000000", "texto": "#FFFFFF", "acento": "#FFFF00", "enlace": "#00FFFF"})
            self.assertIn("m3", hc, ident)

    def test_disposicion_dual_frame_y_cuatro_modos(self):
        self.assertEqual(list(temas.DISPOSICIONES.keys()), ["dual_islas", "dual_frame", "dual", "clasico", "omarchy"])
        ts = temas.cargar()
        a = ajustes.normalizar({"disposicion": "dual_frame", "v3_migrado": True}, ts, temas.FORMATOS)
        self.assertEqual(a["disposicion"], "dual_frame")
        for ident, t in ts.items():
            sup = temas.con_accesible(temas.con_barra_superior(t, islas=False, frame=True))
            self.assertTrue(sup["frameSuperior"], ident)
            self.assertFalse(sup["islasSuperior"], ident)
            self.assertEqual(temas.alto_total(sup), temas.ALTO_SUPERIOR_ISLAS + 2 * temas.MARGEN_SUPERIOR_ISLAS, ident)
            if t["pixelado"]:
                self.assertEqual(sup["radio"], 0, ident)


class Omarchy(unittest.TestCase):
    """La disposición «Omarchy»: una barra fina arriba con los programas dentro y letra monoespaciada."""

    def tema(self, t, **k):
        return temas.con_borde_omarchy(temas.con_accesible(temas.con_omarchy(t, **k)))

    def test_se_guarda(self):
        ts = temas.cargar()
        self.assertEqual(ajustes.normalizar({"disposicion": "omarchy", "v3_migrado": True}, ts, temas.FORMATOS)["disposicion"], "omarchy")

    def test_forma(self):
        for ident, base in temas.cargar().items():
            t = self.tema(base)
            self.assertEqual((t["lado"], t["radio"], t["radioBoton"], t["translucida"], t["fondoUrl"], t["fuente"]),
                             ("arriba", 0, 0, False, "", "JetBrains Mono"), ident)
            self.assertEqual(temas.alto_total(t), temas.ALTO_OMARCHY, ident)
            self.assertEqual(temas.forma_menus(t, "tema")[1], 5, ident)
            self.assertEqual(temas.rgb(t["colores"]["fondo"])[3], 1.0, ident)
            self.assertEqual(t["colores"]["borde"], t["colores"]["acento_grafico"], ident)

    def test_se_lee_en_todos_los_temas(self):
        """WCAG: el texto, el tenue, el acento y la alerta, 4,5:1 sobre el fondo y sobre la fila elegida."""
        for ident, base in temas.cargar().items():
            c = self.tema(base)["colores"]
            for fondo in ("fondo", "encima"):
                for k in ("texto", "tenue", "acento", "alerta"):
                    self.assertGreaterEqual(temas.contraste(temas.rgb(c[k])[:3], temas.rgb(c[fondo])[:3]), 4.45, (ident, k, fondo))
                self.assertGreaterEqual(temas.contraste(temas.rgb(c["borde"])[:3], temas.rgb(c[fondo])[:3]), 2.5, (ident, fondo))

    def test_la_letra_va_dentro(self):
        for n in ("JetBrainsMono-Regular.ttf", "JetBrainsMono-Bold.ttf", "OFL.txt", "WindowsBarSimbolos.ttf", "APACHE-2.0.txt"):
            self.assertTrue(os.path.isfile(os.path.join(temas.CARPETA_FUENTES, n)), n)


    FONDOS = {"claro": [(0.94, 0.94, 0.96)] * 2, "medio": [(0.5, 0.52, 0.55)] * 2, "oscuro": [(0.07, 0.09, 0.15)] * 2,
              "mixto": [(0.04, 0.05, 0.1), (0.95, 0.95, 0.97)], "sin saber": None,
              "mancha": [(0.02, 0.02, 0.03)] * 30 + [(0.85, 0.85, 0.85)] * 4 + [(0.02, 0.02, 0.03)] * 46}

    def test_transparente_se_lee_sobre_cualquier_fondo(self):
        """WCAG: 4,5:1 sobre el fondo de pantalla, con la barra transparente, translúcida o sólida."""
        from barra.temas import rgb, contraste, _mezcla
        for ident, base in temas.cargar().items():
            t0 = self.tema(base)
            for nombre, detras in self.FONDOS.items():
                for modo in temas.FONDOS_OMARCHY:
                    t = temas.con_fondo_omarchy(t0, modo, detras)
                    c, f = t["enBarra"]["colores"], rgb(t["enBarra"]["colores"]["fondo"])
                    if modo == "solida":
                        self.assertEqual(f[3], 1.0)
                    self.assertGreater(f[3], 0.004, "con cero, los clics pasan de largo")
                    zonas = detras or [(0, 0, 0), (1, 1, 1)]
                    for d, velo in zip(zonas, t["enBarra"]["velos"] or [c["fondo"]] * len(zonas)):
                        f = rgb(velo)
                        for k in ("texto", "tenue", "acento", "alerta"):
                            self.assertGreaterEqual(contraste(rgb(c[k])[:3], _mezcla(d, f[:3], f[3])), 4.4, (ident, nombre, modo, k))
                    self.assertEqual(t["colores"], t0["colores"], "los menús no cambian")

    def test_transparente_de_verdad(self):
        """Sobre un fondo liso no hace falta velo."""
        for ident, base in temas.cargar().items():
            for nombre in ("claro", "oscuro"):
                t = temas.con_fondo_omarchy(self.tema(base), "transparente", self.FONDOS[nombre])
                self.assertLess(temas.rgb(t["enBarra"]["colores"]["fondo"])[3], 0.02, (ident, nombre))

    def test_el_velo_solo_tras_la_mancha(self):
        t = temas.con_fondo_omarchy(self.tema(temas.cargar()["tokyo"]), "transparente", self.FONDOS["mancha"])
        a = [temas.rgb(v)[3] for v in t["enBarra"]["velos"]]
        self.assertGreater(min(a[30:34]), 0.3)
        self.assertLess(max(a[:26] + a[38:]), 0.02)

    def test_franja_de_detras(self):
        pix = [(255, 255, 255) if y else (0, 0, 0) for x in range(40) for y in range(40)]
        self.assertEqual(set(temas.franja_detras(pix, 26 / 1080)), {(0.0, 0.0, 0.0)})
        self.assertIn((1.0, 1.0, 1.0), temas.franja_detras(pix, 26 / 768))
        self.assertIsNone(temas.franja_detras([], 0.02))

    def test_ajuste_del_fondo(self):
        ts = temas.cargar()
        for puesto, queda in (("solida", "solida"), ("rara", "transparente")):
            self.assertEqual(ajustes.normalizar({"fondo_omarchy": puesto, "v3_migrado": True}, ts, temas.FORMATOS)["fondo_omarchy"], queda)

    def test_iconos_de_un_solo_color(self):
        from PySide6.QtGui import QColor, QImage
        img = QImage(20, 20, QImage.Format.Format_ARGB32)
        img.fill(QColor(0, 0, 0, 0))
        for x in range(2, 18):
            for y in range(2, 18):
                img.setPixelColor(x, y, QColor("#FFFFFF" if 7 <= x < 13 and 7 <= y < 13 else "#1040C0"))
        for tinta, logo_pesa in (("#C0CAF5", True), ("#3E1D2B", False)):
            r = iconos.de_un_color(img, tinta)
            vistos = [r.pixelColor(x, y) for x in range(20) for y in range(20)]
            self.assertEqual({p.name().upper() for p in vistos if p.alpha()}, {tinta})
            self.assertEqual(r.pixelColor(0, 0).alpha(), 0)
            logo, cuadro = r.pixelColor(9, 9).alpha(), r.pixelColor(3, 3).alpha()
            self.assertEqual(logo > cuadro, logo_pesa)
            self.assertGreater(min(logo, cuadro), 60)
        liso = QImage(8, 8, QImage.Format.Format_ARGB32)
        liso.fill(QColor("#123456"))
        self.assertEqual(iconos.de_un_color(liso, "#FFFFFF").pixelColor(3, 3).alpha(), 255)

    def test_escritorios_con_ventanas(self):
        self.assertIsNone(self._escritorios(False))
        self.assertEqual(self._escritorios(True), [])

    def _escritorios(self, hay):
        from unittest import mock
        e = win.Escritorios()
        with mock.patch.object(e, "_gestor", lambda: ctypes.c_void_p(1) if hay else None), \
                mock.patch.object(win, "ids_escritorios", lambda: [b"x" * 16]):
            return e.con_ventanas([])


class Busqueda(unittest.TestCase):
    """Alt+Espacio (barra/busqueda.py y qml/Buscador.qml)."""
    APPS = [{"nombre": n, "id": n} for n in ("Fotos", "Firefox", "Bloc de notas")]
    TEMAS = [("gruvbox", "Gruvbox"), ("nord", "Nord")]

    def pide(self, texto):
        from barra import busqueda
        return busqueda.con_extras(buscador.resultados(texto, self.APPS), texto, self.TEMAS)

    def test_carpetas_y_temas(self):
        self.assertIn(("tema", "gruvbox"), [(r["tipo"], r.get("id")) for r in self.pide("gruvb")])
        self.assertIn("carpeta", [r["tipo"] for r in self.pide("descargas")])
        self.assertEqual(self.pide("fotos")[0]["nombre"], "Fotos")
        self.assertEqual(self.pide("18*17")[0]["valor"], "306")

    def test_caben_y_acaban_en_los_archivos(self):
        from barra import busqueda
        for texto in ("a", "tema", "carpeta", "fo", "descargas", "zzzz"):
            r = self.pide(texto)
            self.assertLessEqual(len(r), busqueda.MAX, texto)
            self.assertEqual(r[-1]["tipo"], "archivos", texto)
            self.assertEqual(len(r), len({(x["tipo"], x.get("id"), x["nombre"]) for x in r}), texto)

    def test_cada_tipo_tiene_nombre_y_simbolo(self):
        from barra import busqueda
        raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        with open(os.path.join(raiz, "qml", "Simbolos.js"), encoding="utf-8") as f:
            js = f.read()
        for tipo, (nombre, simbolo) in busqueda.TIPOS.items():
            self.assertTrue(nombre, tipo)
            self.assertIn(f" {simbolo}: 0xF", js, tipo)

    def test_se_lee_en_todos_los_temas(self):
        from barra.temas import rgb, contraste
        for ident, base in temas.cargar().items():
            omarchy = temas.con_borde_omarchy(temas.con_accesible(temas.con_omarchy(base)))
            for t in (omarchy, temas.con_accesible(temas.con_claros(temas.con_barra_superior(base)))):
                c = temas.colores_buscador(t)
                for fondo in ("fondo", "encima"):
                    for k in ("texto", "tenue", "acento"):
                        self.assertGreaterEqual(contraste(rgb(c[k])[:3], rgb(c[fondo])[:3]), 4.45, (ident, k, fondo))
                self.assertEqual(c["radio"] == 0, bool(t["pixelado"]), ident)


class PantallaQueSeVa(unittest.TestCase):
    RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

    def test_un_monitor_desconectado_no_rompe_el_panel(self):
        """Qt destruye el QScreen antes de que se rehagan los paneles: ni colocar() ni cerrar() pueden tocarlo."""
        import ast
        import shiboken6
        from PySide6.QtCore import QObject
        with open(os.path.join(self.RAIZ, "barra.pyw"), encoding="utf-8") as f:
            clase = next(n for n in ast.parse(f.read()).body if isinstance(n, ast.ClassDef) and n.name == "Panel")
        cerrados = []
        ambito = {"shiboken6": shiboken6, "desmontar": cerrados.append}
        exec(compile(ast.Module([clase], []), "barra.pyw", "exec"), ambito)

        class Nada:
            def __getattr__(self, _):
                return self

            def __call__(self, *_):
                return self
        p = ambito["Panel"].__new__(ambito["Panel"])
        p.barra, p.vidrio, p._al_mover, p.pantalla = Nada(), Nada(), None, QObject()
        self.assertTrue(p.pantalla_viva())
        shiboken6.delete(p.pantalla)
        self.assertFalse(p.pantalla_viva())
        p.colocar()
        p.cerrar()
        self.assertEqual(cerrados, [[p]])

    def test_sin_brillo_que_siga_al_raton(self):
        """El usuario pidió quitar el reflejo («liquid glass») que seguía al cursor en la barra y en el dock."""
        for archivo in ("BarraSuperior.qml", "Dock.qml"):
            with open(os.path.join(self.RAIZ, "qml", archivo), encoding="utf-8") as f:
                self.assertNotIn("HoverHandler", f.read(), archivo)

    def test_paisaje_vale_para_cualquier_largo(self):
        """Las píldoras cortas y la barra de lado a lado: ninguna coordenada sin calcular."""
        from PySide6.QtQml import QJSEngine
        with open(os.path.join(self.RAIZ, "qml", "Paisaje.js"), encoding="utf-8") as f:
            codigo = f.read().replace(".pragma library", "")
        js = QJSEngine()
        self.assertFalse(js.evaluate(codigo).isError())
        for tema in ("original", "minimo", "aurora", "bosque", "pixel", "sakura", "tokyo"):
            for menu in ("true", "false"):
                for largo in (70, 365, 760, 3000):
                    r = js.evaluate(f"JSON.stringify(capas('{tema}', {largo}, {{momento: 'noche', mes: 12, mica: [], menu: {menu}}}))")
                    self.assertFalse(r.isError(), (tema, r.toString()))
                    self.assertNotIn("NaN", r.toString(), (tema, menu, largo))
                    self.assertNotIn("undefined", r.toString(), (tema, menu, largo))


class PantallaCompleta(unittest.TestCase):
    MON, OTRO = (0, 0, 1920, 1080), (1920, 0, 3840, 1080)
    AREA = (0, 54, 1920, 1080)

    def test_llena(self):
        self.assertTrue(win.llena(self.MON, self.MON, self.AREA, False))
        self.assertTrue(win.llena(self.MON, self.MON, self.AREA, True))                      # vídeo que conserva el título
        self.assertFalse(win.llena((-8, 46, 1928, 1088), self.MON, self.AREA, True))         # maximizada
        self.assertFalse(win.llena((-8, -8, 1928, 1088), self.MON, self.MON, True))          # maximizada, barra escondida
        self.assertFalse(win.llena(self.MON, self.MON, self.MON, True))

    def _barra(self, modo_juego):
        import ast
        from types import SimpleNamespace as N
        raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        with open(os.path.join(raiz, "barra.pyw"), encoding="utf-8") as f:
            clase = next(n for n in ast.parse(f.read()).body if isinstance(n, ast.ClassDef) and n.name == "Barra")
        metodo = next(n for n in clase.body if isinstance(n, ast.FunctionDef) and n.name == "_pantalla_completa")
        self.llenas, self.vistas = {}, {}
        falso = N(is_fullscreen=lambda h: h in self.llenas, monitor_of=lambda h: self.llenas.get(h, self.MON),
                  class_name=lambda h: "Chrome", SHELL_CLASSES=set())
        ambito = {"win": falso}
        exec(compile(ast.Module([metodo], []), "barra.pyw", "exec"), ambito)

        def panel(rol, mon):
            return N(pantalla_real=lambda: mon, mostrar=lambda si, *_: self.vistas.__setitem__((rol, mon), si))
        b = N(_plena={}, _vueltas=1, _animar=True, musica=None, ajustes={"modo_juego": modo_juego}, _quitar_previa=lambda: None,
              animarCambio=N(emit=lambda: None), ritmoCambio=N(emit=lambda: None),
              paneles=[panel(r, m) for m in (self.MON, self.OTRO) for r in ("superior", "dock")])
        return b, lambda h: ambito["_pantalla_completa"](b, h)

    def test_se_esconde_tambien_sin_modo_juego(self):
        for modo in (False, True):
            b, mirar = self._barra(modo)
            self.llenas[7] = self.MON
            mirar(7)
            self.assertEqual([self.vistas[(r, self.MON)] for r in ("superior", "dock")], [False, False], modo)
            self.assertTrue(self.vistas[("superior", self.OTRO)] and self.vistas[("dock", self.OTRO)])
            self.llenas[8] = self.OTRO
            mirar(8)
            self.assertFalse(any(self.vistas.values()))
            self.assertEqual(b._animar, not modo)          # la pausa sí es cosa del ajuste
            self.llenas.clear()
            mirar(9)
            self.assertTrue(all(self.vistas.values()) and b._animar)


class BarraTransparente(unittest.TestCase):
    """Opacidad 0 % sobre el fondo de verdad. La prueba WCAG se saltaba el texto con contorno, y la píldora
    del centro tenía letra blanca sobre blanco (1,0:1)."""
    FONDOS = {"claro": [(0.94, 0.94, 0.96)] * 2, "medio": [(0.5, 0.52, 0.55)] * 2, "oscuro": [(0.07, 0.09, 0.15)] * 2,
              "mixto": [(0.04, 0.05, 0.1), (0.95, 0.95, 0.97)]}

    def test_texto_y_marcas_en_todos_los_temas(self):
        from barra.temas import rgb, contraste, _mezcla
        for ident, t0 in temas.cargar((temas.RAIZ,)).items():
            for nombre, detras in self.FONDOS.items():
                medio = sum(temas.brillo(x) for x in detras) / 2
                base = temas.con_windows_y_opacidad(t0, (False, "", ""), "dock", 0, medio)
                for pieza in (temas.con_barra_superior(base, islas=True), temas.con_dock_dual(base)):
                    t = temas.con_velo(temas.con_accesible(temas.con_claros(pieza), detras), detras)
                    v = rgb(t["velo"])
                    fondos = [_mezcla(d, v[:3], v[3]) for d in detras]
                    # Lo que ve cada pieza: el centro usa «colores»; los lados, también «coloresClaros» (Grupo.qml).
                    for c in (t["colores"], {**t["colores"], **(t["coloresClaros"] if t["clara"] else {})}):
                        for k, minimo in (("texto", 4.5), ("tenue", 4.5), ("acento", 4.5), ("acento_grafico", 3)):
                            peor = min(contraste(rgb(c[k])[:3], f) for f in fondos)
                            self.assertGreaterEqual(peor, minimo - 0.02, (ident, nombre, k, c[k], t["velo"]))

    def test_lineas_y_nombre_del_programa_activo(self):
        from barra.temas import _mezcla, contraste, rgb
        for ident, t0 in temas.cargar((temas.RAIZ,)).items():
            for nombre, detras in self.FONDOS.items():
                base = temas.con_windows_y_opacidad(t0, (False, "", ""), "dock", 0, sum(temas.brillo(x) for x in detras) / 2)
                t = temas.con_dock_dual(base)
                t = temas.con_lineas(temas.con_velo(temas.con_accesible(temas.con_claros(t), detras), detras), detras)
                v = rgb(t["velo"])
                fondos = [_mezcla(d, v[:3], v[3]) for d in detras]
                gris = ident in ("original", "minimo") or t["pixelado"]
                texto = rgb(t["colores"]["texto"])[:3]
                tinte = texto if gris else rgb(t["colores"]["acento_grafico"])[:3]
                self.assertGreaterEqual(min(contraste(rgb(t["linea"])[:3], f) for f in fondos), 2.98, (ident, nombre))
                self.assertGreaterEqual(min(contraste(texto, _mezcla(f, tinte, t["tinteActivo"])) for f in fondos), 4.48, (ident, nombre))
                self.assertEqual(t["pie"], 1 if ident == "sakura" else temas.PIE)

    def test_el_velo_no_tapa_mas_de_la_cuenta(self):
        t0 = temas.cargar((temas.RAIZ,))["original"]
        for nombre, clara in (("claro", True), ("oscuro", False)):
            d = self.FONDOS[nombre]
            t = temas.con_windows_y_opacidad(t0, (False, "", ""), "dock", 0, temas.brillo(d[0]))
            t = temas.con_velo(temas.con_accesible(temas.con_claros(t), d), d)
            self.assertAlmostEqual(temas.rgb(t["velo"])[3], temas.VELO_MINIMO[clara], delta=0.01)

    def test_texto_sobre_insignias(self):
        from PySide6.QtQml import QQmlEngine, QQmlComponent
        from PySide6.QtCore import QUrl
        from PySide6.QtWidgets import QApplication
        app = QApplication.instance() or QApplication([])         # noqa: F841
        motor, raiz = QQmlEngine(), os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        c = QQmlComponent(motor)
        c.setData(b'import QtQuick\nimport "Tono.js" as Tono\nQtObject { property string a: Tono.sobre("#E8912D")\n'
                  b'property string b: Tono.sobre("#004E96") }', QUrl.fromLocalFile(os.path.join(raiz, "qml", "x.qml")))
        o = c.create()
        self.assertIsNotNone(o, c.errorString())
        self.assertEqual((o.property("a"), o.property("b")), ("#000000", "#FFFFFF"))

    def test_botones_con_accion_para_el_lector(self):
        raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        for archivo in ("Modulo.qml", "IslaDinamica.qml", "Tarea.qml", "Boton.qml"):
            with open(os.path.join(raiz, "qml", archivo), encoding="utf-8") as f:
                s = f.read()
            self.assertLessEqual(s.count("Accessible.Button"), s.count("Accessible.onPressAction"), archivo)


if __name__ == "__main__":
    unittest.main()
