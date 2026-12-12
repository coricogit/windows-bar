"""Los iconos de los programas: van con su dibujo original (sin temas no se adaptan a nada).

`color_propio()` saca el color que más se ve en un icono, para Prisma (el halo del programa activo).
"""
from PySide6.QtCore import Qt
from PySide6.QtGui import QImage


def con_iconos(t, cual=""):
    """El tema con los iconos originales: sin estilo en la dirección de la imagen. `cual` queda por
    compatibilidad con los ajustes guardados (siempre «originales»)."""
    return {**t, "estiloIconos": "", "estiloBandeja": ""}


def color_propio(img):
    """El color que más se ve en un icono (Prisma: el halo del programa activo), vivo y claro para que
    luzca sobre la barra, o "" si el icono es gris, blanco o negro. Se mira reducido a 16 × 16: es
    una vez por icono y cuesta menos de un milisegundo."""
    import colorsys
    import math
    if img is None or img.isNull():
        return ""
    chica = img.convertToFormat(QImage.Format.Format_ARGB32).scaled(
        16, 16, Qt.AspectRatioMode.IgnoreAspectRatio, Qt.TransformationMode.SmoothTransformation)
    sx = sy = peso_total = sat = 0.0
    for y in range(chica.height()):
        for x in range(chica.width()):
            p = chica.pixel(x, y)
            a = (p >> 24) & 255
            if a < 128:
                continue
            h, s, v = colorsys.rgb_to_hsv(((p >> 16) & 255) / 255, ((p >> 8) & 255) / 255, (p & 255) / 255)
            peso = s * s * v                 # lo vivo pesa mucho más que lo apagado
            sx += math.cos(2 * math.pi * h) * peso
            sy += math.sin(2 * math.pi * h) * peso
            peso_total += peso
            sat += s * v
    opacos = sum(1 for y in range(chica.height()) for x in range(chica.width()) if (chica.pixel(x, y) >> 24) & 255 >= 128)
    if not opacos or peso_total < 0.6 or sat / opacos < 0.12:
        return ""
    h = (math.atan2(sy, sx) / (2 * math.pi)) % 1.0
    r, g, b = colorsys.hsv_to_rgb(h, 0.62, 0.98)
    return "#%02X%02X%02X" % (round(r * 255), round(g * 255), round(b * 255))
