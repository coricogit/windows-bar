"""El panel de control de la barra (qml/Control.qml): lo que ve QML como `control`.

Sonido y Wi-Fi se leen al abrirlo (son rápidos); las radios y el brillo, en un hilo (tardan), y el
panel se pone al día cuando llegan. Cada acción vuelve a leer lo suyo para enseñar el estado real.
"""
import threading
import time

from PySide6.QtCore import Property, QObject, QTimer, Signal, Slot

from . import control, registro


class Controles(QObject):
    estadoCambio = Signal()
    _llegan = Signal(object)            # desde los hilos: {"radios": {...}} o {"brillo": n}

    def __init__(self, barra):
        super().__init__()
        self.barra = barra
        self._wifi = None
        self._estado = {"pagina": "", "pestana": "modos", "salidas": [], "entradas": [], "volumen": 0, "silencio": False,
                        "micro": 0, "microSilencio": False, "redes": [], "wifi": True, "bluetooth": False,
                        "avion": False, "radios": False, "brillo": -1, "conBrillo": False, "ocupado": ""}
        self._llegan.connect(self._poner)
        self._t_redes = QTimer(self, singleShot=True, interval=2500, timeout=self._leer_redes)
        self._hilos, self._radios_leidas = 0, -1e9
        self._brillo_moviendo, self._brillo_quiero = False, None

    estado = Property("QVariantMap", lambda self: self._estado, notify=estadoCambio)

    def _cambiar(self, **k):
        self._estado = {**self._estado, **k}
        self.estadoCambio.emit()

    # ----- leer -----
    def leer(self):
        """Al abrir el panel: todo al día."""
        self._leer_sonido()
        self._leer_redes()
        if self._wifi is not None:
            try:
                self._wifi.buscar()                  # la lista nueva llega en un par de segundos
                self._t_redes.start()
            except Exception:
                registro.fallo("panel: buscar redes")
        # Las radios tardan un segundo en leerse (PowerShell): no más de una vez cada 20 s.
        if time.monotonic() - self._radios_leidas > 20:
            self._radios_leidas = time.monotonic()
            self._en_hilo(lambda: {"radios": control.radios()})
        self._en_hilo(lambda: {"brillo": control.brillo()})

    def leer_rapido(self):
        """Para los accesos rápidos del buscador: el sonido, y las radios y el brillo (estos, como mucho
        cada 20 s)."""
        self._leer_sonido()
        if time.monotonic() - self._radios_leidas > 20:
            self._radios_leidas = time.monotonic()
            self._en_hilo(lambda: {"radios": control.radios()})
            if not self._brillo_moviendo:
                self._en_hilo(lambda: {"brillo": control.brillo()})

    def _leer_sonido(self):
        try:
            v, m = control.nivel(control.SALIDA) or (0, False)
            mv, mm = control.nivel(control.ENTRADA) or (0, False)
            self._cambiar(salidas=control.dispositivos(control.SALIDA), entradas=control.dispositivos(control.ENTRADA),
                          volumen=v, silencio=m, micro=mv, microSilencio=mm)
        except Exception:
            registro.fallo("panel: sonido")

    def _leer_redes(self):
        try:
            if self._wifi is None:
                self._wifi = control.Wifi()
            self._cambiar(redes=self._wifi.redes())
        except Exception:
            registro.fallo("panel: redes")

    def _en_hilo(self, hacer):
        def correr():
            try:
                self._llegan.emit(hacer())
            except Exception:
                registro.fallo("panel: hilo")
                self._llegan.emit({})
        self._hilos += 1
        threading.Thread(target=correr, daemon=True).start()

    def _poner(self, d):
        self._hilos = max(0, self._hilos - 1)
        if "radios" in d and d["radios"]:
            r = d["radios"]
            self._cambiar(radios=True, wifi=r.get("WiFi", self._estado["wifi"]), bluetooth=r.get("Bluetooth", False),
                          avion=not any(r.values()), ocupado="")
            QTimer.singleShot(1500, self._leer_redes)
        elif "radios" in d:
            self._cambiar(ocupado="")
        if "puesto" in d:
            self._brillo_moviendo = False
            if self._brillo_quiero != d["puesto"]:            # se movió más mientras tanto
                self.poner_brillo(self._brillo_quiero)
                return
        if "brillo" in d:
            b = d["brillo"]
            self._cambiar(brillo=-1 if b is None else b, conBrillo=b is not None)

    # ----- lo que pide QML -----
    @Slot()
    def cerrar(self):
        self.barra.cerrar_control()

    @Slot(str)
    def pagina(self, p):
        self._cambiar(pagina=p)

    @Slot(str)
    def pestana(self, p):
        """Modos, Foco, Dispositivos o Buscar (como el centro de mando de Núcleo Bar)."""
        if p in ("modos", "foco", "dispositivos", "buscar"):
            self._cambiar(pestana=p, pagina="")

    @Slot(int)
    def poner_volumen(self, n):
        control.poner_nivel(n, control.SALIDA)
        self._leer_sonido()
        self.barra.sistema_pronto()

    @Slot()
    def silenciar(self):
        control.silenciar(not self._estado["silencio"], control.SALIDA)
        self._leer_sonido()
        self.barra.sistema_pronto()

    @Slot()
    def silenciar_micro(self):
        control.silenciar(not self._estado["microSilencio"], control.ENTRADA)
        self._leer_sonido()

    @Slot(str)
    def poner_dispositivo(self, ident):
        if not control.poner_predeterminado(ident):
            registro.fallo("panel: no se pudo cambiar el dispositivo")
        self._leer_sonido()
        self.barra.sistema_pronto()

    def _radio(self, cuales, si, ocupado):
        self._cambiar(ocupado=ocupado)
        self._en_hilo(lambda: {"radios": control.radios(cuales, si)})

    @Slot()
    def alternar_wifi(self):
        self._radio("WiFi", not self._estado["wifi"], "wifi")

    @Slot()
    def alternar_bluetooth(self):
        self._radio("Bluetooth", not self._estado["bluetooth"], "bluetooth")

    @Slot()
    def alternar_avion(self):
        self._radio("*", self._estado["avion"], "avion")         # en modo avión, encender todo; si no, apagar

    @Slot(str)
    def conectar(self, perfil):
        if perfil and self._wifi is not None and self._wifi.conectar(perfil):
            self._cambiar(ocupado="red:" + perfil)
            QTimer.singleShot(3000, lambda: (self._leer_redes(), self._cambiar(ocupado="")))
        else:
            control.abrir("ms-settings:network-wifi")             # una red nueva: su contraseña, en Windows
            self.cerrar()

    @Slot(int)
    def poner_brillo(self, n):
        """Mientras se arrastra llegan muchos: un hilo pone el último pedido y, al acabar, se mira si
        hubo otro después (en _poner)."""
        self._brillo_quiero = n
        self._cambiar(brillo=n)
        if not self._brillo_moviendo:
            self._brillo_moviendo = True
            self._en_hilo(lambda n=n: {"brillo": control.brillo(n), "puesto": n})

    @Slot(str)
    def abrir(self, uri):
        control.abrir(uri)
        self.cerrar()

    @Slot(str)
    def musica(self, orden):
        self.barra.accion(orden)
