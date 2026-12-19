"""Los avisos de la barra que ya pasaron: para no perderlos (Reloj vivo: un número junto a la hora
con los que no viste) y para el calendario («Hoy»). Se guardan en tu equipo una semana como mucho
(sin imágenes); lo que hace cada botón solo vale mientras la barra sigue abierta."""
import datetime
import json
import os
import time

from PySide6.QtCore import Property, QObject, Signal, Slot

from . import registro

MAX, DIAS = 60, 7
NO_SE_GUARDAN = ("musica",)            # una canción nueva no es un aviso que haya que recuperar


def dia(hora):
    return datetime.date.fromtimestamp(hora).isoformat()


class Historial(QObject):
    """Lo que ve QML como `avisos`."""
    cambio = Signal()

    def __init__(self, ruta, guardar=True):
        super().__init__()
        self.ruta, self._guardar_disco = ruta, guardar
        self.lista, self._hacer, self._n = [], {}, 0
        try:
            with open(ruta, encoding="utf-8") as f:
                datos = json.load(f)
            self.lista = [a for a in datos if isinstance(a, dict) and isinstance(a.get("titulo"), str)
                          and isinstance(a.get("hora"), (int, float))]
        except (OSError, ValueError):
            pass
        self._n = max([a.get("id", 0) for a in self.lista if isinstance(a.get("id"), int)], default=0)
        self._podar()

    def _podar(self, ahora=None):
        ahora = time.time() if ahora is None else ahora
        self.lista = [a for a in self.lista if ahora - a["hora"] <= DIAS * 86400][-MAX:]

    def _guardar(self):
        if not self._guardar_disco:
            return
        try:
            tmp = self.ruta + ".tmp"
            with open(tmp, "w", encoding="utf-8") as f:
                json.dump(self.lista, f, ensure_ascii=False)
            os.replace(tmp, self.ruta)
        except OSError:
            registro.fallo("avisos: guardar")

    def poner(self, aviso, visto=False, imagen="", ahora=None):
        """Apunta un aviso (el dict de Barra._avisar). Devuelve su id (0 si no se guarda)."""
        if aviso.get("tipo") in NO_SE_GUARDAN or not aviso.get("titulo"):
            return 0
        self._n += 1
        a = {"id": self._n, "hora": time.time() if ahora is None else ahora, "titulo": aviso["titulo"][:120],
             "detalle": (aviso.get("detalle") or "")[:160], "tipo": aviso.get("tipo", "info"), "icono": aviso.get("icono", ""),
             "visto": bool(visto), "acciones": [t for t, _ in aviso.get("acciones") or []][:2],
             "app": (aviso.get("app") or "")[:40]}
        self.lista.append(a)
        self._hacer[self._n] = (aviso.get("hacer"), [f for _, f in aviso.get("acciones") or []][:2], imagen)
        self._podar(a["hora"])
        self._hacer = {k: v for k, v in self._hacer.items() if any(x["id"] == k for x in self.lista)}
        self._guardar()
        self.cambio.emit()
        return self._n

    def marcar(self, ident):
        for a in self.lista:
            if a["id"] == ident and not a["visto"]:
                a["visto"] = True
                self._guardar()
                self.cambio.emit()

    @Slot()
    def ver_todos(self):
        if any(not a["visto"] for a in self.lista):
            for a in self.lista:
                a["visto"] = True
            self._guardar()
            self.cambio.emit()

    @Slot(int)
    def quitar(self, ident):
        self.lista = [a for a in self.lista if a["id"] != ident]
        self._hacer.pop(ident, None)
        self._guardar()
        self.cambio.emit()

    @Slot(str)
    def vaciar(self, fecha=""):
        """Todos, o los de ese día ("AAAA-MM-DD")."""
        self.lista = [a for a in self.lista if fecha and dia(a["hora"]) != fecha]
        self._hacer = {k: v for k, v in self._hacer.items() if any(x["id"] == k for x in self.lista)}
        self._guardar()
        self.cambio.emit()

    @Slot(int, int)
    def pulsar(self, ident, i):
        """Un clic en un aviso guardado: -1 lo que hace el aviso; si no, ese botón. Solo mientras la barra
        sigue abierta (las funciones no se guardan)."""
        hacer, acciones, _ = self._hacer.get(ident, (None, [], ""))
        f = hacer if i < 0 else acciones[i] if 0 <= i < len(acciones) else None
        self.marcar(ident)
        if f:
            try:
                f()
            except Exception:
                registro.fallo("avisos: pulsar")

    def _para_qml(self, a):
        hacer, acciones, imagen = self._hacer.get(a["id"], (None, [], ""))
        return {**a, "hora_texto": time.strftime("%H:%M", time.localtime(a["hora"])), "dia": dia(a["hora"]),
                "pulsable": hacer is not None, "acciones": a["acciones"] if acciones else [], "imagen": imagen}

    # Los de hoy y los no vistos, para QML; lo más nuevo primero.
    todos = Property("QVariantList", lambda self: [self._para_qml(a) for a in reversed(self.lista)], notify=cambio)
    sinVer = Property(int, lambda self: sum(1 for a in self.lista if not a["visto"]), notify=cambio)

    @Slot(str, result="QVariantList")
    def del_dia(self, fecha):
        return [self._para_qml(a) for a in reversed(self.lista) if dia(a["hora"]) == fecha]

    @Slot(result="QVariantList")
    def dias_con_pomodoro(self):
        return sorted({dia(a["hora"]) for a in self.lista if a["titulo"].startswith(("Pomodoro hecho", "Descanso terminado"))})
