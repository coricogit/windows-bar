"""Las llamadas a Windows que necesita la barra (solo ctypes)."""
import ctypes
import os
import re
import uuid
from ctypes import wintypes as w

user32 = ctypes.WinDLL("user32", use_last_error=True)
kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
dwmapi = ctypes.WinDLL("dwmapi")
shell32 = ctypes.WinDLL("shell32")
ole32 = ctypes.WinDLL("ole32")
gdi32 = ctypes.WinDLL("gdi32")

ENUMPROC = ctypes.WINFUNCTYPE(w.BOOL, w.HWND, w.LPARAM)
EVENTPROC = ctypes.WINFUNCTYPE(None, w.HANDLE, w.DWORD, w.HWND, w.LONG, w.LONG, w.DWORD, w.DWORD)
SHELL_CLASSES = {"Progman", "WorkerW", "Shell_TrayWnd", "Shell_SecondaryTrayWnd", "ForegroundStaging",
                 "XamlExplorerHostIslandWindow", "MultitaskingViewFrame", "Windows.UI.Core.CoreWindow",
                 "LockScreenBackstopFrame",
                 # La búsqueda (Win+S), Inicio y los paneles de Windows 11 recientes: ShellHost los dibuja en una
                 # ventana sin marco del tamaño de la pantalla. No es un juego a pantalla completa.
                 "ShellUXFrameWindowClass"}
# Los procesos del shell: lo que abren nunca es «pantalla completa», sea cual sea su clase.
SHELL_EXES = {"shellhost.exe", "searchhost.exe", "searchapp.exe", "startmenuexperiencehost.exe",
              "shellexperiencehost.exe"}


class MONITORINFO(ctypes.Structure):
    _fields_ = [("cbSize", w.DWORD), ("rcMonitor", w.RECT), ("rcWork", w.RECT), ("dwFlags", w.DWORD)]


def _sig(lib, name, res, *args):
    f = getattr(lib, name)
    f.restype, f.argtypes = res, args


_sig(user32, "OpenInputDesktop", w.HANDLE, w.DWORD, w.BOOL, w.DWORD)
_sig(user32, "GetUserObjectInformationW", w.BOOL, w.HANDLE, ctypes.c_int, ctypes.c_void_p, w.DWORD, ctypes.POINTER(w.DWORD))
_sig(user32, "CloseDesktop", w.BOOL, w.HANDLE)


_P = ctypes.POINTER
_sig(user32, "EnumWindows", w.BOOL, ENUMPROC, w.LPARAM)
_sig(user32, "FindWindowExW", w.HWND, w.HWND, w.HWND, w.LPCWSTR, w.LPCWSTR)
_sig(user32, "GetWindowThreadProcessId", w.DWORD, w.HWND, _P(w.DWORD))
_sig(user32, "GetClassNameW", ctypes.c_int, w.HWND, w.LPWSTR, ctypes.c_int)
_sig(user32, "GetWindowTextW", ctypes.c_int, w.HWND, w.LPWSTR, ctypes.c_int)
_sig(user32, "GetWindowLongPtrW", ctypes.c_ssize_t, w.HWND, ctypes.c_int)
_sig(user32, "SetWindowLongPtrW", ctypes.c_ssize_t, w.HWND, ctypes.c_int, ctypes.c_ssize_t)
_sig(user32, "GetClassLongPtrW", ctypes.c_size_t, w.HWND, ctypes.c_int)
_sig(user32, "GetWindow", w.HWND, w.HWND, w.UINT)
_sig(user32, "GetForegroundWindow", w.HWND)
_sig(user32, "SetForegroundWindow", w.BOOL, w.HWND)
_sig(user32, "IsWindowVisible", w.BOOL, w.HWND)
_sig(user32, "IsWindow", w.BOOL, w.HWND)
_sig(user32, "MonitorFromPoint", w.HMONITOR, w.POINT, w.DWORD)
_sig(user32, "UnhookWinEvent", w.BOOL, w.HANDLE)
_sig(user32, "IsIconic", w.BOOL, w.HWND)
_sig(user32, "ShowWindowAsync", w.BOOL, w.HWND, ctypes.c_int)
_sig(user32, "PostMessageW", w.BOOL, w.HWND, w.UINT, w.WPARAM, w.LPARAM)
_sig(user32, "SendMessageTimeoutW", ctypes.c_ssize_t, w.HWND, w.UINT, w.WPARAM, w.LPARAM, w.UINT, w.UINT,
     _P(ctypes.c_size_t))
_sig(user32, "AllowSetForegroundWindow", w.BOOL, w.DWORD)
_sig(user32, "MonitorFromWindow", w.HANDLE, w.HWND, w.DWORD)
_sig(user32, "GetMonitorInfoW", w.BOOL, w.HANDLE, _P(MONITORINFO))
_sig(user32, "GetWindowRect", w.BOOL, w.HWND, _P(w.RECT))
_sig(user32, "GetSysColor", w.DWORD, ctypes.c_int)
_sig(user32, "GetAsyncKeyState", ctypes.c_short, ctypes.c_int)
_sig(user32, "SystemParametersInfoW", w.BOOL, w.UINT, w.UINT, ctypes.c_void_p, w.UINT)
_sig(user32, "IsZoomed", w.BOOL, w.HWND)
_sig(user32, "GetAncestor", w.HWND, w.HWND, w.UINT)
_sig(user32, "GetWindowPlacement", w.BOOL, w.HWND, ctypes.c_void_p)
_sig(user32, "SetWindowPlacement", w.BOOL, w.HWND, ctypes.c_void_p)
_sig(user32, "SetWindowPos", w.BOOL, w.HWND, w.HWND, *[ctypes.c_int] * 4, w.UINT)
_sig(user32, "GetCursorPos", w.BOOL, _P(w.POINT))
_sig(user32, "keybd_event", None, w.BYTE, w.BYTE, w.DWORD, ctypes.c_size_t)
_sig(user32, "SetWinEventHook", w.HANDLE, w.DWORD, w.DWORD, w.HMODULE, EVENTPROC, w.DWORD, w.DWORD, w.DWORD)
_sig(kernel32, "GetTickCount", w.DWORD)
_sig(kernel32, "OpenProcess", w.HANDLE, w.DWORD, w.BOOL, w.DWORD)
_sig(kernel32, "CloseHandle", w.BOOL, w.HANDLE)
_sig(kernel32, "TerminateProcess", w.BOOL, w.HANDLE, w.UINT)
_sig(kernel32, "WaitForSingleObject", w.DWORD, w.HANDLE, w.DWORD)
_sig(kernel32, "GetExitCodeProcess", w.BOOL, w.HANDLE, _P(w.DWORD))
_sig(kernel32, "GetApplicationUserModelId", w.LONG, w.HANDLE, _P(w.UINT), w.LPWSTR)
_sig(kernel32, "QueryFullProcessImageNameW", w.BOOL, w.HANDLE, w.DWORD, w.LPWSTR, _P(w.DWORD))
_sig(dwmapi, "DwmGetWindowAttribute", ctypes.c_long, w.HWND, w.DWORD, ctypes.c_void_p, w.DWORD)
_sig(gdi32, "DeleteObject", w.BOOL, w.HGDIOBJ)


# ----- procesos y ventanas --------------------------------------------------

def pid_of(hwnd):
    pid = w.DWORD()
    user32.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
    return pid.value


def exe_of(pid):
    h = kernel32.OpenProcess(0x1000, False, pid)   # QUERY_LIMITED_INFORMATION
    if not h:
        return ""
    try:
        buf, n = ctypes.create_unicode_buffer(1024), w.DWORD(1024)
        return buf.value if kernel32.QueryFullProcessImageNameW(h, 0, buf, ctypes.byref(n)) else ""
    finally:
        kernel32.CloseHandle(h)


def terminate(pid):
    h = kernel32.OpenProcess(1, False, pid)
    if not h:
        return False
    try:
        return bool(kernel32.TerminateProcess(h, 1))
    finally:
        kernel32.CloseHandle(h)


def class_name(hwnd):
    buf = ctypes.create_unicode_buffer(128)
    user32.GetClassNameW(hwnd, buf, 128)
    return buf.value


def title(hwnd):
    buf = ctypes.create_unicode_buffer(512)
    user32.GetWindowTextW(hwnd, buf, 512)
    return buf.value


def cloaked(hwnd):
    v = w.DWORD()
    dwmapi.DwmGetWindowAttribute(hwnd, 14, ctypes.byref(v), 4)
    return v.value != 0


def in_taskbar(hwnd):
    """¿La mostraría la barra de Windows?"""
    if not user32.IsWindowVisible(hwnd):
        return False
    ex = user32.GetWindowLongPtrW(hwnd, -20)
    if ex & 0x80 and not ex & 0x40000:                      # TOOLWINDOW sin APPWINDOW
        return False
    if ex & 0x08000000 and not ex & 0x40000:                # NOACTIVATE
        return False
    if user32.GetWindow(hwnd, 4) and not ex & 0x40000:      # tiene dueña
        return False
    return not cloaked(hwnd) and class_name(hwnd) not in SHELL_CLASSES and bool(title(hwnd))


def app_exe(hwnd):
    """El programa de la ventana; el de verdad si es una app de la Tienda."""
    pid = pid_of(hwnd)
    if class_name(hwnd) == "ApplicationFrameWindow":
        child = None
        while True:
            child = user32.FindWindowExW(hwnd, child, "Windows.UI.Core.CoreWindow", None)
            if not child:
                break
            if pid_of(child) != pid:
                return exe_of(pid_of(child))
    return exe_of(pid)


_VERSION_SQUIRREL = re.compile(r"\\app-\d+(?:\.\d+)*\\")


def sin_version(ruta):
    """Quita la carpeta de versión de las apps que se actualizan con Squirrel."""
    return _VERSION_SQUIRREL.sub(lambda _: "\\", ruta)


def clave_exe(exe):
    """Identifica un programa. Las apps de la Tienda cambian de carpeta al
    actualizarse: de ellas solo cuenta el nombre. Las que se actualizan con
    Squirrel (Discord, Slack...) llevan la versión en la ruta
    (...\\app-1.0.9270\\discord.exe): se quita."""
    exe = exe.lower()
    if "\\windowsapps\\" in exe:
        return "tienda:" + os.path.basename(exe)
    return sin_version(exe)


def de_la_tienda(hwnd, exe):
    return class_name(hwnd) == "ApplicationFrameWindow" or "\\windowsapps\\" in exe.lower()


def maximize(hwnd):
    user32.ShowWindowAsync(hwnd, 3)


def restore(hwnd):
    user32.ShowWindowAsync(hwnd, 9)


def windows():
    """Las ventanas de la barra, de la más reciente a la más antigua."""
    out, own = [], os.getpid()

    def each(hwnd, _):
        if pid_of(hwnd) != own and in_taskbar(hwnd):
            out.append(hwnd)
        return True
    user32.EnumWindows(ENUMPROC(each), 0)
    return out


def activate(hwnd):
    if user32.IsIconic(hwnd):
        user32.ShowWindowAsync(hwnd, 9)      # SW_RESTORE
    if not user32.SetForegroundWindow(hwnd):
        # Windows no deja quitar el primer plano sin una tecla de por medio.
        user32.keybd_event(0x12, 0, 0, 0)
        user32.keybd_event(0x12, 0, 2, 0)
        user32.SetForegroundWindow(hwnd)


class WINDOWPLACEMENT(ctypes.Structure):
    _fields_ = [("length", w.UINT), ("flags", w.UINT), ("showCmd", w.UINT), ("ptMinPosition", w.POINT),
                ("ptMaxPosition", w.POINT), ("rcNormalPosition", w.RECT)]


def colocacion(hwnd):
    """Dónde está la ventana para volver a ponerla ahí: [izquierda, arriba, derecha, abajo, estado], con el
    rectángulo de cuando no está maximizada ni minimizada y el estado de ShowWindow (3: maximizada);
    [] si no se puede leer."""
    p = WINDOWPLACEMENT(length=ctypes.sizeof(WINDOWPLACEMENT))
    if not user32.GetWindowPlacement(hwnd, ctypes.byref(p)):
        return []
    r = p.rcNormalPosition
    estado = 3 if p.showCmd == 3 else 1          # minimizada: al abrir el espacio, a la vista
    return [r.left, r.top, r.right, r.bottom, estado]


def poner_colocacion(hwnd, sitio):
    """Lo contrario de colocacion(); no hace nada con un sitio vacío o raro."""
    if not (isinstance(sitio, list) and len(sitio) == 5 and all(isinstance(v, int) for v in sitio)):
        return False
    l, t, r, b, estado = sitio
    if r - l < 50 or b - t < 50:
        return False
    p = WINDOWPLACEMENT(length=ctypes.sizeof(WINDOWPLACEMENT), showCmd=3 if estado == 3 else 1)
    p.rcNormalPosition = w.RECT(l, t, r, b)
    return bool(user32.SetWindowPlacement(hwnd, ctypes.byref(p)))


def encima(hwnd):
    """¿La ventana está «siempre encima» (WS_EX_TOPMOST)?"""
    return bool(user32.GetWindowLongPtrW(hwnd, -20) & 0x8)


def poner_encima(hwnd, si):
    """Fija la ventana de otro programa por encima de las demás, o la suelta. Es lo mismo que
    hacen PowerToys y los propios programas: SetWindowPos, sin tocar nada dentro de ella."""
    user32.SetWindowPos(hwnd, -1 if si else -2, 0, 0, 0, 0, 0x13)     # TOPMOST / NOTOPMOST; NOSIZE|NOMOVE|NOACTIVATE
    return encima(hwnd)


def minimize(hwnd):
    # Como su propio botón: así Windows activa la siguiente ventana. Con
    # ShowWindowAsync la minimizada seguía siendo la activa.
    if user32.GetWindowLongPtrW(hwnd, -16) & 0x20000 and user32.PostMessageW(hwnd, 0x112, 0xF020, 0):
        return                  # WS_MINIMIZEBOX; WM_SYSCOMMAND, SC_MINIMIZE
    user32.ShowWindowAsync(hwnd, 6)


def close(hwnd):
    user32.PostMessageW(hwnd, 0x112, 0xF060, 0)   # WM_SYSCOMMAND, SC_CLOSE


# Lo que cambia la lista de botones: ventana activa, minimizar y restaurar, ocultar en otro escritorio
# (cloak), y que una ventana principal aparezca, desaparezca o cambie de título.
CAMBIOS_SIEMPRE = ((0x3, 0x3), (0x16, 0x17), (0x8017, 0x8018))
CAMBIOS_DE_VENTANA = ((0x8002, 0x8003), (0x800C, 0x800C))     # SHOW, HIDE; NAMECHANGE


def es_cambio_de_ventana(evento, hwnd, objeto, hijo, raiz):
    """¿Un SHOW, HIDE o NAMECHANGE de una ventana principal? Llegan también los de cada botón,
    texto o ventanita de todos los programas; solo cuentan los de la ventana entera (OBJID_WINDOW,
    CHILDID_SELF) que no está dentro de otra. `raiz(hwnd)` es GetAncestor(hwnd, GA_ROOT)."""
    return objeto == 0 and hijo == 0 and bool(hwnd) and raiz(hwnd) == hwnd


def watch(callback):
    """Llama a `callback()` cuando cambia algo de la lista de ventanas. Devuelve un testigo
    que hay que conservar vivo y pasar a `unwatch()` al salir."""
    proc = EVENTPROC(lambda *a: callback())

    def filtrar(gancho, evento, hwnd, objeto, hijo, hilo, hora):
        if es_cambio_de_ventana(evento, hwnd, objeto, hijo, lambda h: user32.GetAncestor(h, 2)):
            callback()
    proc_ventana = EVENTPROC(filtrar)
    ganchos = []
    for (lo, hi), p in [(x, proc) for x in CAMBIOS_SIEMPRE] + [(x, proc_ventana) for x in CAMBIOS_DE_VENTANA]:
        h = user32.SetWinEventHook(lo, hi, None, p, 0, 0, 2)   # OUTOFCONTEXT | SKIPOWNPROCESS
        if h:
            ganchos.append(h)
    return ganchos, proc, proc_ventana


def unwatch(testigo):
    """Suelta los ganchos WinEvent creados por `watch()`."""
    if not testigo:
        return
    ganchos = testigo[0] if isinstance(testigo, tuple) and len(testigo) == 3 else ()
    for h in ganchos:
        try:
            user32.UnhookWinEvent(h)
        except Exception:
            pass


# ----- la barra de Windows --------------------------------------------------

def taskbars():
    out = []
    for cls in ("Shell_TrayWnd", "Shell_SecondaryTrayWnd"):
        h = None
        while True:
            h = user32.FindWindowExW(None, h, cls, None)
            if not h:
                break
            if os.path.basename(exe_of(pid_of(h))).lower() == "explorer.exe":
                out.append(h)
    return out


def hide_taskbars():
    for h in taskbars():
        if user32.IsWindowVisible(h):
            user32.ShowWindowAsync(h, 0)


def show_taskbars():
    for h in taskbars():
        user32.ShowWindowAsync(h, 8)      # SW_SHOWNA
    ajustar_area()
    recolocar_maximizadas()


def _info(hwnd):
    info = MONITORINFO(cbSize=ctypes.sizeof(MONITORINFO))
    user32.GetMonitorInfoW(user32.MonitorFromWindow(hwnd, 2), ctypes.byref(info))
    return info


def alto_reservado(barra, pantalla):
    """Lo que ocupa abajo la barra de Windows, o None si no está fija abajo.
    Ambos son (izquierda, arriba, derecha, abajo)."""
    alto = pantalla[3] - barra[1]
    fija = barra[0] == pantalla[0] and barra[2:] == pantalla[2:]
    return alto if fija and 20 <= alto <= 120 else None


def reserva_de(barra, pantalla, normal=48):
    """Cuánto reservar abajo por la barra de Windows de esa pantalla, o None si no hay que tocarla.
    Con "Ocultar automáticamente" Windows no reserva nada y su barra queda por debajo de la
    pantalla: se reserva lo que ocuparía fija, para que las ventanas no queden debajo de la nuestra."""
    alto = alto_reservado(barra, pantalla)
    if alto is not None:
        return alto
    escondida = barra[0] == pantalla[0] and barra[2] == pantalla[2] and pantalla[3] - 8 <= barra[1] <= pantalla[3]
    return normal if escondida else None


# El área de cada pantalla tal como la cree el Explorador (la de su barra): con ella
# reparte Windows las ventanas al encajarlas, porque el cambio de ajustar_area no se le avisa.
AREA_EXPLORER = {}


def ajustar_area(margenes=None):
    """Deja libres esos píxeles en los bordes de cada pantalla (izquierda,
    arriba, derecha, abajo); sin `margenes`, lo que ocupa la barra de Windows.
    `margenes` puede ser una tupla (izq, arr, der, aba) o una función
    `margenes(monitor_rect)` que devuelva la tupla en píxeles físicos para ese
    monitor (soporta monitores con DPI mixto).
    No se guarda: se pierde al cerrar sesión. No se avisa al sistema
    (SENDCHANGE) porque Explorer desharía el cambio; a cambio hay que recolocar
    aquí las ventanas maximizadas."""
    cambio = False
    for h in taskbars():
        info, r = _info(h), w.RECT()
        user32.GetWindowRect(h, ctypes.byref(r))
        m, t = info.rcMonitor, info.rcWork
        mon = (m.left, m.top, m.right, m.bottom)
        fija = alto_reservado((r.left, r.top, r.right, r.bottom), mon) or 0
        AREA_EXPLORER[mon] = (m.left, m.top, m.right, m.bottom - fija)
        suyo = reserva_de((r.left, r.top, r.right, r.bottom), mon)
        if suyo is None:
            continue
        m_mon = margenes(mon) if callable(margenes) else margenes
        izq, arr, der, aba = m_mon if m_mon is not None else (0, 0, 0, suyo)
        nueva = (m.left + izq, m.top + arr, m.right - der, m.bottom - aba)
        if (t.left, t.top, t.right, t.bottom) != nueva:
            user32.SystemParametersInfoW(0x2F, 0, ctypes.byref(w.RECT(*nueva)), 0)   # SPI_SETWORKAREA
            cambio = True
    if cambio:
        recolocar_maximizadas()


def monitor_en_punto(x, y):
    """(izquierda, arriba, derecha, abajo) en píxeles físicos del monitor que contiene el punto físico (x, y)."""
    info = MONITORINFO(cbSize=ctypes.sizeof(MONITORINFO))
    user32.GetMonitorInfoW(user32.MonitorFromPoint(w.POINT(int(x), int(y)), 2), ctypes.byref(info))
    r = info.rcMonitor
    return r.left, r.top, r.right, r.bottom


def rect_visible(hwnd):
    """(izquierda, arriba, derecha, abajo) visible de la ventana (sin bordes invisibles de DWM), en píxeles físicos."""
    f = w.RECT()
    if dwmapi.DwmGetWindowAttribute(hwnd, 9, ctypes.byref(f), ctypes.sizeof(f)) == 0:
        return f.left, f.top, f.right, f.bottom
    r = w.RECT()
    user32.GetWindowRect(hwnd, ctypes.byref(r))
    return r.left, r.top, r.right, r.bottom


def hay_ventana_tocando(zona, excluir_pid=None):
    """¿Alguna ventana normal visible (no minimizada ni del shell) toca `zona` (l, t, r, b) en píxeles físicos?
    Usado por Smart Dodge del dock inferior."""
    zl, zt, zr, zb = zona
    if zr <= zl or zb <= zt:
        return False
    propio = os.getpid() if excluir_pid is None else excluir_pid
    toca = [False]

    def each(hwnd, _):
        if pid_of(hwnd) == propio or user32.IsIconic(hwnd) or not in_taskbar(hwnd):
            return True
        vl, vt, vr, vb = rect_visible(hwnd)
        if vr > zl and vl < zr and vb > zt and vt < zb:
            toca[0] = True
            return False
        return True

    user32.EnumWindows(ENUMPROC(each), 0)
    return toca[0]


def sitio_maximizada(ventana, area, pantalla):
    """Dónde debe quedar una ventana maximizada, o None si ya está bien o no
    sigue las reglas. Sobresale lo mismo por los cuatro lados; cuánto, se ve en
    los dos bordes opuestos que llegan hasta la pantalla."""
    sobra = None
    for i in (0, 1):
        s = pantalla[i] - ventana[i]
        if 0 <= s <= 16 and ventana[i + 2] - pantalla[i + 2] == s:
            sobra = s
            break
    if sobra is None:
        return None
    nueva = (area[0] - sobra, area[1] - sobra, area[2] + sobra, area[3] + sobra)
    return nueva if nueva != tuple(ventana) else None


FRACCIONES = (0, 1 / 4, 1 / 3, 1 / 2, 2 / 3, 3 / 4, 1)


def _en_reparto(v, area, margen=2):
    """¿Cae cada borde de `v` en una línea de reparto (mitades, tercios, cuartos) de `area`?"""
    an, al = area[2] - area[0], area[3] - area[1]
    if an <= 0 or al <= 0:
        return False
    return all(any(abs(borde - (inicio + f * largo)) <= margen for f in FRACCIONES)
               for borde, inicio, largo in ((v[0], area[0], an), (v[2], area[0], an), (v[1], area[1], al), (v[3], area[1], al)))


def encaje_corregido(v, viejo, area):
    """Dónde debe ir una ventana encajada (su parte visible, `v`) que Windows repartió con el
    área `viejo` (la del Explorador) en vez de con `area` (la de verdad); None si está bien.
    Solo si encaja en el reparto viejo y no en el bueno: una ventana con otro tamaño no se toca."""
    if tuple(viejo) == tuple(area) or _en_reparto(v, area) or not _en_reparto(v, viejo):
        return None
    sx = (area[2] - area[0]) / (viejo[2] - viejo[0])
    sy = (area[3] - area[1]) / (viejo[3] - viejo[1])
    return (round(area[0] + (v[0] - viejo[0]) * sx), round(area[1] + (v[1] - viejo[1]) * sy),
            round(area[0] + (v[2] - viejo[0]) * sx), round(area[1] + (v[3] - viejo[1]) * sy))


try:
    _sig(user32, "IsWindowArranged", w.BOOL, w.HWND)
except AttributeError:          # Windows antiguo: sin «encajada» no se sabe
    pass


def recolocar_encajadas():
    """Las ventanas encajadas (Snap) con el reparto del Explorador pasan al del área de verdad."""
    if not hasattr(user32, "IsWindowArranged") or not AREA_EXPLORER:
        return

    def each(hwnd, _):
        if not user32.IsWindowVisible(hwnd) or not user32.IsWindowArranged(hwnd) or user32.IsZoomed(hwnd)                 or user32.IsIconic(hwnd) or not in_taskbar(hwnd):
            return True
        i = _info(hwnd)
        m, a = i.rcMonitor, i.rcWork
        viejo = AREA_EXPLORER.get((m.left, m.top, m.right, m.bottom))
        r, f = w.RECT(), w.RECT()
        user32.GetWindowRect(hwnd, ctypes.byref(r))
        if not viejo or dwmapi.DwmGetWindowAttribute(hwnd, 9, ctypes.byref(f), ctypes.sizeof(f)) != 0:
            return True
        n = encaje_corregido((f.left, f.top, f.right, f.bottom), viejo, (a.left, a.top, a.right, a.bottom))
        if n:
            # El borde invisible de la ventana se mantiene: se mueve lo que se ve.
            x, y = n[0] - (f.left - r.left), n[1] - (f.top - r.top)
            an = (n[2] - n[0]) + (f.left - r.left) + (r.right - f.right)
            al = (n[3] - n[1]) + (f.top - r.top) + (r.bottom - f.bottom)
            user32.SetWindowPos(hwnd, None, x, y, an, al, 0x4014)      # NOZORDER | NOACTIVATE | ASYNCWINDOWPOS
        return True
    user32.EnumWindows(ENUMPROC(each), 0)


def recolocar_maximizadas():
    def each(hwnd, _):
        if user32.IsZoomed(hwnd) and in_taskbar(hwnd) and not is_fullscreen(hwnd):
            r, i = w.RECT(), _info(hwnd)
            user32.GetWindowRect(hwnd, ctypes.byref(r))
            a, m = i.rcWork, i.rcMonitor
            n = sitio_maximizada((r.left, r.top, r.right, r.bottom), (a.left, a.top, a.right, a.bottom),
                                 (m.left, m.top, m.right, m.bottom))
            if n is not None:
                # NOZORDER | NOACTIVATE | ASYNCWINDOWPOS
                user32.SetWindowPos(hwnd, None, n[0], n[1], n[2] - n[0], n[3] - n[1], 0x4014)
        return True
    user32.EnumWindows(ENUMPROC(each), 0)


# ----- pantallas ------------------------------------------------------------

def monitor_of(hwnd):
    """(izquierda, arriba, derecha, abajo) de su pantalla, en píxeles reales."""
    info = MONITORINFO(cbSize=ctypes.sizeof(MONITORINFO))
    user32.GetMonitorInfoW(user32.MonitorFromWindow(hwnd, 2), ctypes.byref(info))
    r = info.rcMonitor
    return r.left, r.top, r.right, r.bottom


def covers(rect, monitor):
    return (rect[0] <= monitor[0] and rect[1] <= monitor[1]
            and rect[2] >= monitor[2] and rect[3] >= monitor[3])


def is_fullscreen(hwnd):
    if not hwnd or not user32.IsWindowVisible(hwnd) or user32.IsIconic(hwnd) or cloaked(hwnd):
        return False
    if pid_of(hwnd) == os.getpid() or class_name(hwnd) in SHELL_CLASSES:
        return False
    if os.path.basename(exe_of(pid_of(hwnd)) or "").lower() in SHELL_EXES:
        return False
    r = w.RECT()
    user32.GetWindowRect(hwnd, ctypes.byref(r))
    rect, info = (r.left, r.top, r.right, r.bottom), _info(hwnd)
    m, a = info.rcMonitor, info.rcWork
    con_titulo = user32.GetWindowLongPtrW(hwnd, -16) & 0xC00000 == 0xC00000
    return llena(rect, (m.left, m.top, m.right, m.bottom), (a.left, a.top, a.right, a.bottom), con_titulo)


def llena(rect, monitor, area, con_titulo):
    """¿Ese rectángulo es una ventana a pantalla completa? Una con título que lo cubre todo suele ser solo una
    maximizada; pero si la barra tiene sitio reservado (`area`), una maximizada no lo pisa: la que mide justo
    lo que el monitor es un reproductor a pantalla completa que conserva su título."""
    if not con_titulo:
        return covers(rect, monitor)
    return tuple(rect) == tuple(monitor) and tuple(area) != tuple(monitor)


class LASTINPUTINFO(ctypes.Structure):
    _fields_ = [("cbSize", w.UINT), ("dwTime", w.DWORD)]


def segundos_inactivo():
    i = LASTINPUTINFO(cbSize=ctypes.sizeof(LASTINPUTINFO))
    user32.GetLastInputInfo(ctypes.byref(i))
    return ((kernel32.GetTickCount() - i.dwTime) & 0xFFFFFFFF) / 1000


def pantalla_bloqueada():
    """Si el escritorio que recibe el teclado no es el del usuario (bloqueo, UAC, Ctrl+Alt+Supr)."""
    d = user32.OpenInputDesktop(0, False, 0x0001)          # DESKTOP_READOBJECTS
    if not d:
        return True
    try:
        nombre = ctypes.create_unicode_buffer(64)
        if not user32.GetUserObjectInformationW(d, 2, nombre, ctypes.sizeof(nombre), None):   # UOI_NAME
            return False
        return nombre.value.lower() != "default"
    finally:
        user32.CloseDesktop(d)


# ----- teclas y bandeja -----------------------------------------------------

def press(*keys):
    for k in keys:
        user32.keybd_event(k, 0, 0, 0)
    for k in reversed(keys):
        user32.keybd_event(k, 0, 2, 0)


def tray_click(item, right):
    """Avisa al dueño de un icono de la bandeja de que se ha pulsado."""
    hwnd, uid, cb, version = item["hwnd"], item["uid"], item["callback"], item["version"]
    if not cb:
        return
    pos = w.POINT()
    user32.GetCursorPos(ctypes.byref(pos))
    user32.AllowSetForegroundWindow(pid_of(hwnd))
    for msg in tray_messages(right, version):
        if version >= 4:
            wp = (pos.x & 0xFFFF) | (pos.y & 0xFFFF) << 16
            lp = (msg & 0xFFFF) | (uid & 0xFFFF) << 16
        else:
            wp, lp = uid, msg
        user32.PostMessageW(hwnd, cb, wp, ctypes.c_ssize_t(lp).value)


def tray_messages(right, version):
    if right:
        return [0x204, 0x205] + ([0x7B] if version >= 3 else [])      # RBUTTON, CONTEXTMENU
    return [0x201, 0x202] + ([0x400] if version >= 3 else [])         # LBUTTON, NIN_SELECT


# ----- iconos ---------------------------------------------------------------

def window_hicon(hwnd):
    for kind in (1, 2, 0):           # grande, pequeño escalado, pequeño
        res = ctypes.c_size_t()
        ok = user32.SendMessageTimeoutW(hwnd, 0x7F, kind, 0, 2, 80, ctypes.byref(res))
        if ok and res.value:
            return res.value
    return user32.GetClassLongPtrW(hwnd, -14) or user32.GetClassLongPtrW(hwnd, -34)


class GUID(ctypes.Structure):
    _fields_ = [("b", ctypes.c_ubyte * 16)]

    def __init__(self, text):
        super().__init__((ctypes.c_ubyte * 16)(*uuid.UUID(text).bytes_le))


class PROPERTYKEY(ctypes.Structure):
    _fields_ = [("fmtid", GUID), ("pid", w.DWORD)]


class PROPVARIANT(ctypes.Structure):
    _fields_ = [("vt", w.WORD), ("r", w.WORD * 3), ("p", ctypes.c_void_p), ("q", ctypes.c_void_p)]


def method(obj, index, *types):
    """El método número `index` de una interfaz COM."""
    table = ctypes.cast(obj, _P(_P(ctypes.c_void_p)))[0]
    return lambda *a: ctypes.WINFUNCTYPE(ctypes.c_long, ctypes.c_void_p, *types)(table[index])(obj, *a)


def app_id_proceso(pid):
    """El AppUserModelID de un proceso empaquetado (Tienda), o "". Sirve para
    las apps que no lo ponen en su ventana, como Windows Terminal."""
    h = kernel32.OpenProcess(0x1000, False, pid)   # QUERY_LIMITED_INFORMATION
    if not h:
        return ""
    try:
        n = w.UINT(512)
        buf = ctypes.create_unicode_buffer(n.value)
        return buf.value if kernel32.GetApplicationUserModelId(h, ctypes.byref(n), buf) == 0 else ""
    finally:
        kernel32.CloseHandle(h)


def app_id(hwnd):
    """El AppUserModelID de una ventana, o ""."""
    store = ctypes.c_void_p()
    iid = GUID("886d8eeb-8cf2-4446-8d02-cdba1dbdcf99")
    if shell32.SHGetPropertyStoreForWindow(w.HWND(hwnd), ctypes.byref(iid), ctypes.byref(store)) < 0:
        return ""
    try:
        key = PROPERTYKEY(GUID("9f4c2855-9f79-4b39-a8d0-e1d42de1d5f3"), 5)
        var = PROPVARIANT()
        if method(store, 5, ctypes.c_void_p, ctypes.c_void_p)(ctypes.byref(key), ctypes.byref(var)) < 0:
            return ""
        text = ctypes.wstring_at(var.p) if var.vt == 31 and var.p else ""
        ole32.PropVariantClear(ctypes.byref(var))
        return text
    finally:
        method(store, 2)()


class _DIBSECTION(ctypes.Structure):
    _fields_ = [("bmType", w.LONG), ("bmWidth", w.LONG), ("bmHeight", w.LONG), ("bmWidthBytes", w.LONG),
                ("bmPlanes", w.WORD), ("bmBitsPixel", w.WORD), ("bmBits", ctypes.c_void_p),
                ("biSize", w.DWORD), ("biWidth", w.LONG), ("biHeight", w.LONG), ("biPlanes", w.WORD),
                ("biBitCount", w.WORD), ("biCompression", w.DWORD), ("biSizeImage", w.DWORD),
                ("biXPelsPerMeter", w.LONG), ("biYPelsPerMeter", w.LONG), ("biClrUsed", w.DWORD),
                ("biClrImportant", w.DWORD), ("dsBitfields", w.DWORD * 3), ("dshSection", w.HANDLE),
                ("dsOffset", w.DWORD)]


_sig(gdi32, "GetObjectW", ctypes.c_int, w.HANDLE, ctypes.c_int, ctypes.c_void_p)


_sig(gdi32, "GetDIBits", ctypes.c_int, w.HDC, w.HBITMAP, w.UINT, w.UINT, ctypes.c_void_p, ctypes.c_void_p, w.UINT)
_sig(user32, "GetDC", w.HDC, w.HWND)
_sig(user32, "ReleaseDC", ctypes.c_int, w.HWND, w.HDC)


def pixeles_dib(bmp):
    """(ancho, alto, bytes BGRA de arriba abajo, con alfa premultiplicado) de un HBITMAP de 32 bits, o None.

    QImage.fromHBITMAP daba los iconos de IShellItemImageFactory del revés y sin
    transparencia. Aquí se le piden a Windows las filas de arriba abajo (alto
    negativo), que las ordena bien sea cual sea el tipo del mapa de bits; con 32
    bits copia también el alfa.
    """
    ds = _DIBSECTION()
    if gdi32.GetObjectW(bmp, ctypes.sizeof(ds), ctypes.byref(ds)) < 24 or ds.bmBitsPixel != 32             or ds.bmWidth <= 0 or ds.bmHeight <= 0:
        return None
    an, al = ds.bmWidth, ds.bmHeight
    bih = (ctypes.c_byte * 40)()
    ctypes.memmove(bih, (ctypes.c_uint32 * 3)(40, an, (-al) & 0xFFFFFFFF), 12)
    ctypes.memmove(ctypes.byref(bih, 12), (ctypes.c_uint16 * 2)(1, 32), 4)      # planos, bits; BI_RGB = 0
    datos = (ctypes.c_char * (an * al * 4))()
    dc = user32.GetDC(None)
    try:
        filas = gdi32.GetDIBits(dc, bmp, 0, al, datos, bih, 0)
    finally:
        user32.ReleaseDC(None, dc)
    return (an, al, datos.raw) if filas == al else None


def store_icon(aumid, size=64):
    """HBITMAP del icono de una app de la Tienda, o None."""
    return shell_icon("shell:AppsFolder\\" + aumid, size)


def shell_icon(nombre, size=64):
    """HBITMAP del icono que el Explorador da a esa ruta o elemento, a `size` px, o None.
    Windows elige la imagen más grande del icono y la reduce: sale más nítido que
    escalar uno de 32 px."""
    item, iid = ctypes.c_void_p(), GUID("bcc18b79-ba16-442f-80c4-8a59c30c463b")
    if shell32.SHCreateItemFromParsingName(ctypes.c_wchar_p(nombre), None,
                                           ctypes.byref(iid), ctypes.byref(item)) < 0:
        return None
    try:
        bmp = w.HBITMAP()
        hr = method(item, 3, w.SIZE, ctypes.c_int, ctypes.c_void_p)(w.SIZE(size, size), 4, ctypes.byref(bmp))
        return bmp.value if hr >= 0 else None
    finally:
        method(item, 2)()


# ----- esquinas de las ventanitas -------------------------------------------

def esquinas(hwnd, pref):
    """Redondeo de DWM (DWMWA_WINDOW_CORNER_PREFERENCE): 1 nada, 2 normal, 3 poco. En Windows 10 no hace nada."""
    try:
        v = ctypes.c_int(pref)
        ctypes.windll.dwmapi.DwmSetWindowAttribute(w.HWND(hwnd), 33, ctypes.byref(v), 4)
    except OSError:
        pass


def sin_marco(hwnd):
    """Sin el borde gris ni el redondeo que Windows 11 pone a las ventanas (para las que
    dibujan su propia forma, como la isla). DWMWA_BORDER_COLOR (34) = DWMWA_COLOR_NONE."""
    esquinas(hwnd, 1)
    try:
        v = ctypes.c_uint(0xFFFFFFFE)
        ctypes.windll.dwmapi.DwmSetWindowAttribute(w.HWND(hwnd), 34, ctypes.byref(v), 4)
    except OSError:
        pass


# ----- accesibilidad de Windows ---------------------------------------------

class _HIGHCONTRAST(ctypes.Structure):
    _fields_ = [("cbSize", w.UINT), ("dwFlags", w.DWORD), ("lpszDefaultScheme", w.LPWSTR)]


def alto_contraste():
    """{"fondo", "texto", "acento", "texto_acento", "enlace", "gris"} de un tema de contraste de
    Windows (Accesibilidad > Temas de contraste) si está puesto, o None."""
    hc = _HIGHCONTRAST(ctypes.sizeof(_HIGHCONTRAST), 0, None)
    if not user32.SystemParametersInfoW(0x0042, hc.cbSize, ctypes.byref(hc), 0) or not hc.dwFlags & 1:
        return None
    def color(i):
        v = user32.GetSysColor(i)
        return "#%02X%02X%02X" % (v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF)
    # COLOR_WINDOW 5, WINDOWTEXT 8, HIGHLIGHT 13, HIGHLIGHTTEXT 14, GRAYTEXT 17, HOTLIGHT 26
    return {"fondo": color(5), "texto": color(8), "acento": color(13), "texto_acento": color(14),
            "gris": color(17), "enlace": color(26)}


def animaciones_de_windows():
    """False si en Accesibilidad > Efectos visuales están apagados los «Efectos de animación»."""
    v = w.BOOL(1)
    return not user32.SystemParametersInfoW(0x1042, 0, ctypes.byref(v), 0) or bool(v.value)   # SPI_GETCLIENTAREAANIMATION


def escala_texto():
    """El «Tamaño del texto» de Accesibilidad, de 1.0 a 2.25."""
    import winreg
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Software\Microsoft\Accessibility") as k:
            return max(1.0, min(2.25, winreg.QueryValueEx(k, "TextScaleFactor")[0] / 100))
    except OSError:
        return 1.0


# ----- escritorios virtuales ------------------------------------------------

def escritorio_actual():
    """(número del escritorio en el que estás, cuántos hay), del registro de Explorer; (1, 1) si no se sabe."""
    import winreg
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Software\Microsoft\Windows\CurrentVersion\Explorer\VirtualDesktops") as k:
            ids = winreg.QueryValueEx(k, "VirtualDesktopIDs")[0]
            try:
                actual = winreg.QueryValueEx(k, "CurrentVirtualDesktop")[0]
            except OSError:
                actual = ids[:16]
    except OSError:
        return 1, 1
    todos = [bytes(ids[i:i + 16]) for i in range(0, len(ids) - 15, 16)]
    if not todos:
        return 1, 1
    return (todos.index(bytes(actual)) + 1 if bytes(actual) in todos else 1), len(todos)


def ids_escritorios():
    """El identificador de cada escritorio virtual (16 bytes), en orden; [] si no se sabe."""
    import winreg
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Software\Microsoft\Windows\CurrentVersion\Explorer\VirtualDesktops") as k:
            ids = winreg.QueryValueEx(k, "VirtualDesktopIDs")[0]
    except OSError:
        return []
    return [bytes(ids[i:i + 16]) for i in range(0, len(ids) - 15, 16)]


class Escritorios:
    """Qué ventanas son del escritorio virtual en el que estás (IVirtualDesktopManager, documentada).
    Sigue el ajuste de Windows «Mostrar en la barra las ventanas abiertas en: solo este escritorio / todos»."""
    CLSID, IID = "aa509086-5ca9-4c25-8f95-589d3c07b48a", "a5cd92ff-29be-454c-8d04-d82879fb3f1b"
    ADVANCED = r"Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"

    def __init__(self):
        self._p, self._probado = ctypes.c_void_p(), False

    def _gestor(self):
        if not self._probado:
            self._probado = True
            if ole32.CoCreateInstance(ctypes.byref(GUID(self.CLSID)), None, 23, ctypes.byref(GUID(self.IID)),
                                      ctypes.byref(self._p)) < 0:
                self._p = ctypes.c_void_p()
        return self._p if self._p.value else None

    @classmethod
    def solo_este(cls):
        """Como Windows: si falta el valor, solo las de este escritorio."""
        import winreg
        try:
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER, cls.ADVANCED) as k:
                return winreg.QueryValueEx(k, "VirtualDesktopTaskbarFilter")[0] != 0
        except OSError:
            return True

    def en_este(self, hwnd):
        """Si la ventana se ve en este escritorio; ante cualquier duda, sí."""
        g = self._gestor()
        if not g:
            return True
        si = w.BOOL(1)
        if method(g, 3, w.HWND, _P(w.BOOL))(hwnd, ctypes.byref(si)) < 0:
            return True
        return bool(si.value)

    def con_ventanas(self, hwnds):
        """Los números de los escritorios que tienen alguna de esas ventanas, o None si no se sabe."""
        g, ids = self._gestor(), ids_escritorios()
        if not g or not ids:
            return None
        out = set()
        for h in hwnds:
            cual = GUID("00000000-0000-0000-0000-000000000000")
            if method(g, 4, w.HWND, _P(GUID))(h, ctypes.byref(cual)) >= 0 and bytes(cual) in ids:
                out.add(ids.index(bytes(cual)) + 1)
        return sorted(out)

    def filtrar(self, hwnds):
        if not hwnds or not self.solo_este():
            return hwnds
        return [h for h in hwnds if self.en_este(h)]


def click_through(hwnd, si):
    """Hace que una ventana deje pasar (o vuelva a recibir) los clics de ratón (WS_EX_TRANSPARENT)."""
    if not hwnd:
        return
    ex = user32.GetWindowLongPtrW(hwnd, -20)
    nuevo = (ex | 0x20) if si else (ex & ~0x20)
    if nuevo != ex:
        user32.SetWindowLongPtrW(hwnd, -20, nuevo)
