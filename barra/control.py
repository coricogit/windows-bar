"""Lo que maneja el panel de control (qml/Control.qml), hablando con Windows sin inyectar nada:

- el sonido: las salidas y entradas, cuál es la predeterminada (IPolicyConfig, la interfaz que
  usan EarTrumpet y SoundSwitch), el volumen y el silencio de cada una (IAudioEndpointVolume);
- el Wi-Fi: las redes a la vista y conectar a una guardada (API WLAN);
- las radios (Wi-Fi, Bluetooth; modo avión = todas apagadas), con la API de radios de Windows
  a través de PowerShell: tarda un segundo, así que va en un hilo;
- el brillo de las pantallas por DDC/CI (las que lo admiten), también en un hilo.

Las funciones de sonido y Wi-Fi se llaman desde el hilo de la interfaz (COM ya iniciado).
"""
import ctypes
import os
import subprocess
from ctypes import wintypes as w

from . import red
from .win import GUID, method, ole32

SIN_CONSOLA = 0x08000000
CLSID_ENUMERADOR = "bcde0395-e52f-467c-8e3d-c4579291692e"
IID_ENUMERADOR = "a95664d2-9614-4f35-a746-de8db63617e6"
IID_VOLUMEN = "5cdf2c82-841e-4546-9722-0cf74078229a"
CLSID_POLITICA = "870af99c-171d-4f9e-af0d-e63df40c2bc9"
IID_POLITICA = "f8679f50-850a-41cf-9c72-430f290290c8"
PKEY_NOMBRE = ("a45c254e-df1c-4efd-8020-67d146a850e0", 14)
SALIDA, ENTRADA = 0, 1

ole32.CoTaskMemFree.argtypes = (ctypes.c_void_p,)
ole32.PropVariantClear.argtypes = (ctypes.c_void_p,)


class PROPERTYKEY(ctypes.Structure):
    _fields_ = [("fmtid", GUID), ("pid", w.DWORD)]


class PROPVARIANT(ctypes.Structure):
    _fields_ = [("vt", ctypes.c_ushort), ("r1", ctypes.c_ushort), ("r2", ctypes.c_ushort), ("r3", ctypes.c_ushort),
                ("p", ctypes.c_void_p), ("p2", ctypes.c_void_p)]


def _soltar(*objs):
    for o in objs:
        if o and o.value:
            method(o, 2)()


def _enumerador():
    e = ctypes.c_void_p()
    if ole32.CoCreateInstance(ctypes.byref(GUID(CLSID_ENUMERADOR)), None, 23, ctypes.byref(GUID(IID_ENUMERADOR)),
                              ctypes.byref(e)) < 0:
        return None
    return e


def _id(dev):
    p = ctypes.c_void_p()
    if method(dev, 5, ctypes.c_void_p)(ctypes.byref(p)) < 0 or not p.value:
        return ""
    try:
        return ctypes.wstring_at(p.value)
    finally:
        ole32.CoTaskMemFree(p)


def _nombre(dev):
    tienda = ctypes.c_void_p()
    if method(dev, 4, w.DWORD, ctypes.c_void_p)(0, ctypes.byref(tienda)) < 0:
        return ""
    try:
        clave = PROPERTYKEY(GUID(PKEY_NOMBRE[0]), PKEY_NOMBRE[1])
        v = PROPVARIANT()
        if method(tienda, 5, ctypes.c_void_p, ctypes.c_void_p)(ctypes.byref(clave), ctypes.byref(v)) < 0:
            return ""
        try:
            return ctypes.wstring_at(v.p) if v.vt == 31 and v.p else ""          # VT_LPWSTR
        finally:
            ole32.PropVariantClear(ctypes.byref(v))
    finally:
        _soltar(tienda)


def dispositivos(flujo=SALIDA):
    """[{"id", "nombre", "predeterminado"}] de las salidas (o entradas) activas."""
    e = _enumerador()
    if not e:
        return []
    out, col, pred = [], ctypes.c_void_p(), ctypes.c_void_p()
    try:
        defecto = ""
        if method(e, 4, ctypes.c_int, ctypes.c_int, ctypes.c_void_p)(flujo, 0, ctypes.byref(pred)) >= 0:
            defecto = _id(pred)
        if method(e, 3, ctypes.c_int, w.DWORD, ctypes.c_void_p)(flujo, 1, ctypes.byref(col)) < 0:
            return []
        n = w.UINT()
        method(col, 3, ctypes.c_void_p)(ctypes.byref(n))
        for i in range(n.value):
            dev = ctypes.c_void_p()
            if method(col, 4, w.UINT, ctypes.c_void_p)(i, ctypes.byref(dev)) < 0:
                continue
            try:
                ident = _id(dev)
                out.append({"id": ident, "nombre": _nombre(dev) or "Dispositivo de audio", "predeterminado": ident == defecto})
            finally:
                _soltar(dev)
    finally:
        _soltar(col, pred, e)
    out.sort(key=lambda d: (not d["predeterminado"], d["nombre"].lower()))
    return out


def poner_predeterminado(ident):
    """Ese dispositivo pasa a ser el predeterminado (para todo: consola, multimedia y llamadas)."""
    p = ctypes.c_void_p()
    if ole32.CoCreateInstance(ctypes.byref(GUID(CLSID_POLITICA)), None, 23, ctypes.byref(GUID(IID_POLITICA)),
                              ctypes.byref(p)) < 0:
        return False
    try:
        ok = True
        for rol in (0, 1, 2):
            ok = method(p, 13, ctypes.c_wchar_p, ctypes.c_int)(ident, rol) >= 0 and ok
        return ok
    finally:
        _soltar(p)


def _con_volumen(flujo, hacer):
    e = _enumerador()
    if not e:
        return None
    dev, vol = ctypes.c_void_p(), ctypes.c_void_p()
    try:
        if method(e, 4, ctypes.c_int, ctypes.c_int, ctypes.c_void_p)(flujo, 0, ctypes.byref(dev)) < 0:
            return None
        if method(dev, 3, ctypes.c_void_p, w.DWORD, ctypes.c_void_p, ctypes.c_void_p)(
                ctypes.byref(GUID(IID_VOLUMEN)), 23, None, ctypes.byref(vol)) < 0:
            return None
        return hacer(vol)
    finally:
        _soltar(vol, dev, e)


def nivel(flujo=SALIDA):
    """(volumen 0-100, silenciado) del dispositivo predeterminado, o None."""
    def leer(vol):
        n, m = ctypes.c_float(), w.BOOL()
        method(vol, 9, ctypes.c_void_p)(ctypes.byref(n))
        method(vol, 15, ctypes.c_void_p)(ctypes.byref(m))
        return round(n.value * 100), bool(m.value)
    return _con_volumen(flujo, leer)


def poner_nivel(n, flujo=SALIDA):
    n = max(0, min(100, round(n)))

    def poner(vol):
        method(vol, 7, ctypes.c_float, ctypes.c_void_p)(n / 100, None)
        if n > 0:
            method(vol, 14, w.BOOL, ctypes.c_void_p)(False, None)
        return n
    return _con_volumen(flujo, poner)


def silenciar(si, flujo=SALIDA):
    return _con_volumen(flujo, lambda vol: method(vol, 14, w.BOOL, ctypes.c_void_p)(bool(si), None) >= 0)


# ----- Wi-Fi -----
class WLAN_AVAILABLE_NETWORK(ctypes.Structure):
    _fields_ = [("perfil", ctypes.c_wchar * 256), ("ssid", red.DOT11_SSID), ("tipo", w.DWORD), ("bssids", w.ULONG),
                ("conectable", w.BOOL), ("motivo", w.DWORD), ("nphy", w.ULONG), ("phy", w.DWORD * 8),
                ("masphy", w.BOOL), ("senal", w.ULONG), ("segura", w.BOOL), ("auth", w.DWORD), ("cifrado", w.DWORD),
                ("flags", w.DWORD), ("reservado", w.DWORD)]


class WLAN_CONNECTION_PARAMETERS(ctypes.Structure):
    _fields_ = [("modo", w.DWORD), ("perfil", ctypes.c_wchar_p), ("ssid", ctypes.c_void_p), ("bssids", ctypes.c_void_p),
                ("tipo", w.DWORD), ("flags", w.DWORD)]


def _interfaz(h):
    """El GUID de la primera interfaz Wi-Fi, o None."""
    lista = ctypes.c_void_p()
    if red._wlan.WlanEnumInterfaces(h, None, ctypes.byref(lista)) != 0:
        return None
    try:
        n = ctypes.cast(lista, ctypes.POINTER(w.DWORD))[0]
        if not n:
            return None
        info = ctypes.cast(ctypes.c_void_p(lista.value + 8), ctypes.POINTER(red.WLAN_INTERFACE_INFO * n)).contents
        g = GUID("00000000-0000-0000-0000-000000000000")
        ctypes.memmove(ctypes.byref(g), ctypes.byref(info[0].guid), ctypes.sizeof(GUID))
        return g
    finally:
        red._wlan.WlanFreeMemory(lista)


if red._wlan:
    red._wlan.WlanScan.argtypes = (w.HANDLE, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p)
    red._wlan.WlanGetAvailableNetworkList.argtypes = (w.HANDLE, ctypes.c_void_p, w.DWORD, ctypes.c_void_p,
                                                      ctypes.POINTER(ctypes.c_void_p))
    red._wlan.WlanConnect.argtypes = (w.HANDLE, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p)
    red._wlan.WlanDisconnect.argtypes = (w.HANDLE, ctypes.c_void_p, ctypes.c_void_p)


class Wifi:
    def __init__(self):
        self._h = w.HANDLE()
        if red._wlan:
            v = w.DWORD()
            if red._wlan.WlanOpenHandle(2, None, ctypes.byref(v), ctypes.byref(self._h)) != 0:
                self._h = w.HANDLE()

    def buscar(self):
        """Pide a la tarjeta que mire qué redes hay (la lista llega unos segundos después)."""
        g = _interfaz(self._h) if self._h else None
        if g is not None:
            red._wlan.WlanScan(self._h, ctypes.byref(g), None, None, None)

    def redes(self):
        """[{"ssid", "perfil", "senal", "segura", "conectada", "guardada"}], una por nombre, la mejor primero."""
        g = _interfaz(self._h) if self._h else None
        if g is None:
            return []
        lista = ctypes.c_void_p()
        if red._wlan.WlanGetAvailableNetworkList(self._h, ctypes.byref(g), 0, None, ctypes.byref(lista)) != 0:
            return []
        try:
            n = ctypes.cast(lista, ctypes.POINTER(w.DWORD))[0]
            filas = ctypes.cast(ctypes.c_void_p(lista.value + 8), ctypes.POINTER(WLAN_AVAILABLE_NETWORK * n)).contents
            vistas = {}
            for x in filas:
                ssid = bytes(x.ssid.ssid[:min(x.ssid.largo, 32)]).decode("utf-8", "replace")
                if not ssid:
                    continue
                r = {"ssid": ssid, "perfil": x.perfil, "senal": int(x.senal), "segura": bool(x.segura),
                     "conectada": bool(x.flags & 1), "guardada": bool(x.flags & 2)}
                antes = vistas.get(ssid)
                if antes is None or (r["conectada"], r["guardada"], r["senal"]) > (antes["conectada"], antes["guardada"], antes["senal"]):
                    vistas[ssid] = r
        finally:
            red._wlan.WlanFreeMemory(lista)
        return sorted(vistas.values(), key=lambda r: (not r["conectada"], not r["guardada"], -r["senal"]))[:12]

    def conectar(self, perfil):
        """Conecta con una red guardada (su perfil). Devuelve si Windows aceptó la petición."""
        g = _interfaz(self._h) if self._h else None
        if g is None or not perfil:
            return False
        p = WLAN_CONNECTION_PARAMETERS(0, perfil, None, None, 3, 0)          # con perfil; cualquier tipo de red
        return red._wlan.WlanConnect(self._h, ctypes.byref(g), ctypes.byref(p), None) == 0

    def desconectar(self):
        g = _interfaz(self._h) if self._h else None
        return g is not None and red._wlan.WlanDisconnect(self._h, ctypes.byref(g), None) == 0


# ----- radios (en un hilo: PowerShell tarda en torno a un segundo) -----
_RADIOS = r"""
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$t = ([System.WindowsRuntimeSystemExtensions].GetMethods() | ? { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
function A($op, [Type]$ty) { $k = $t.MakeGenericMethod($ty).Invoke($null, @($op)); $k.Wait(-1) | Out-Null; $k.Result }
[Windows.Devices.Radios.Radio,Windows.System.Devices,ContentType=WindowsRuntime] | Out-Null
$rs = A ([Windows.Devices.Radios.Radio]::GetRadiosAsync()) ([System.Collections.Generic.IReadOnlyList[Windows.Devices.Radios.Radio]])
$quiero = '%s'
foreach ($r in $rs) {
  $k = [string]$r.Kind
  if ($quiero -ne '' -and ($quiero -eq '*' -or $quiero.Split(',') -contains $k)) {
    $e = if ('%s' -eq 'On') { [Windows.Devices.Radios.RadioState]::On } else { [Windows.Devices.Radios.RadioState]::Off }
    A ($r.SetStateAsync($e)) ([Windows.Devices.Radios.RadioAccessStatus]) | Out-Null
  }
}
foreach ($r in $rs) { '{0}|{1}' -f $r.Kind, $r.State }
"""


def radios(cuales="", encender=None):
    """{"WiFi": True/False, "Bluetooth": ...}. Con `cuales` ("Bluetooth", "WiFi,Bluetooth" o "*") y
    `encender`, antes las pone así. Bloquea ~1 s: llamar desde un hilo."""
    guion = _RADIOS % (cuales if encender is not None else "", "On" if encender else "Off")
    try:
        r = subprocess.run(["powershell", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-Command", guion],
                           capture_output=True, text=True, timeout=20, creationflags=SIN_CONSOLA)
    except (OSError, subprocess.TimeoutExpired):
        return {}
    out = {}
    for linea in r.stdout.splitlines():
        tipo, _, estado = linea.strip().partition("|")
        if tipo and estado:
            out[tipo] = out.get(tipo, False) or estado == "On"
    return out


# ----- brillo por DDC/CI (en un hilo: cada pantalla tarda unos 50 ms) -----
class _FISICO(ctypes.Structure):
    _fields_ = [("h", w.HANDLE), ("desc", ctypes.c_wchar * 128)]


def _pantallas():
    u = ctypes.windll.user32
    proc = ctypes.WINFUNCTYPE(w.BOOL, w.HMONITOR, w.HDC, ctypes.POINTER(w.RECT), w.LPARAM)
    hs = []
    u.EnumDisplayMonitors(None, None, proc(lambda h, *_: hs.append(h) or True), 0)
    return hs


def brillo(nuevo=None):
    """El brillo (0-100) de las pantallas que lo dejan cambiar, el de la primera; con `nuevo`, antes lo pone
    en todas. None si ninguna lo admite (portátiles: su pantalla va por otro camino; abre Configuración)."""
    try:
        dxva = ctypes.WinDLL("dxva2")
    except OSError:
        return None
    leido = None
    for m in _pantallas():
        n = w.DWORD()
        if not dxva.GetNumberOfPhysicalMonitorsFromHMONITOR(w.HMONITOR(m), ctypes.byref(n)) or not n.value:
            continue
        fis = (_FISICO * n.value)()
        if not dxva.GetPhysicalMonitorsFromHMONITOR(w.HMONITOR(m), n, fis):
            continue
        try:
            for f in fis:
                mn, ac, mx = w.DWORD(), w.DWORD(), w.DWORD()
                if not dxva.GetMonitorBrightness(f.h, ctypes.byref(mn), ctypes.byref(ac), ctypes.byref(mx)) or mx.value <= mn.value:
                    continue
                if nuevo is not None:
                    v = mn.value + round((mx.value - mn.value) * max(0, min(100, nuevo)) / 100)
                    dxva.SetMonitorBrightness(f.h, w.DWORD(v))
                    ac = w.DWORD(v)
                if leido is None:
                    leido = round((ac.value - mn.value) * 100 / (mx.value - mn.value))
        finally:
            dxva.DestroyPhysicalMonitors(n, fis)
    return leido


def abrir(uri):
    try:
        os.startfile(uri)
    except OSError:
        pass
