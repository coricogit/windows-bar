"""Los iconos de los programas: van con su dibujo original (sin temas no se adaptan a nada).

`color_propio()` saca el color que más se ve en un icono, para Prisma (la raya del programa activo).
`de_un_color()` los pasa a un solo color, para la barra de Omarchy.
`recortar()` los deja todos del mismo tamaño a la vista.
"""
from PySide6.QtCore import QPoint, Qt
from PySide6.QtGui import QColor, QImage, QPainter

AIRE = 0.06            # el margen que se deja alrededor del dibujo, igual para todos


def recortar(img, aire=AIRE):
    """El icono sin su margen transparente, cuadrado y con el dibujo centrado y un margen igual para
    todos: cada programa trae el suyo (unos ocupan todo el cuadro, otros la mitad) y así se ven del
    mismo tamaño. Cuadrado para que QML no lo deforme al dibujarlo en su hueco. Sin nada dibujado,
    tal cual."""
    if img is None or img.isNull():
        return img
    img = img.convertToFormat(QImage.Format.Format_ARGB32)
    an, al = img.width(), img.height()
    if img.bytesPerLine() != an * 4:
        return img
    alfa = bytes(img.constBits())[3::4]
    filas = [y for y in range(al) if max(alfa[y * an:(y + 1) * an]) > 24]
    if not filas:
        return img
    cols = [x for x in range(an) if max(alfa[x::an]) > 24]
    x0, y0, x1, y1 = cols[0], filas[0], cols[-1] + 1, filas[-1] + 1
    lado = max(x1 - x0, y1 - y0)
    hueco = round(lado * aire)
    total = lado + 2 * hueco
    out = QImage(total, total, QImage.Format.Format_ARGB32_Premultiplied)
    out.fill(Qt.GlobalColor.transparent)
    p = QPainter(out)
    p.drawImage(QPoint(hueco + (lado - (x1 - x0)) // 2, hueco + (lado - (y1 - y0)) // 2), img.copy(x0, y0, x1 - x0, y1 - y0))
    p.end()
    return out.convertToFormat(QImage.Format.Format_ARGB32)


def con_iconos(t, cual=""):
    """El tema con los iconos originales: sin estilo en la dirección de la imagen. `cual` queda por
    compatibilidad con los ajustes guardados (siempre «originales»)."""
    return {**t, "estiloIconos": "", "estiloBandeja": ""}


def de_un_color(img, color):
    """El icono en un solo color, como los de Omarchy: su forma y, dentro, sus tonos como más o menos tinta. Con
    tinta clara pesa lo claro del dibujo y con tinta oscura lo oscuro, así un logo blanco sobre un cuadro de
    color se sigue viendo. Un icono liso queda entero. Se llama ya reducido (unas décimas de milisegundo)."""
    tinta = QColor(color)
    if img is None or img.isNull() or not tinta.isValid():
        return img
    img = img.convertToFormat(QImage.Format.Format_ARGB32)
    an, al = img.width(), img.height()
    puntos = [img.pixel(x, y) for y in range(al) for x in range(an)]
    luces = [(0.299 * (p >> 16 & 255) + 0.587 * (p >> 8 & 255) + 0.114 * (p & 255)) / 255 for p in puntos]
    dentro = sorted(v for v, p in zip(luces, puntos) if p >> 24 >= 128)
    if not dentro:
        return img
    menos, mas = dentro[len(dentro) // 20], dentro[-1 - len(dentro) // 20]        # sin los extremos sueltos
    ancho = mas - menos
    oscura = tinta.lightnessF() < 0.5
    rgb = tinta.rgb() & 0xFFFFFF
    out = QImage(an, al, QImage.Format.Format_ARGB32)
    for i, (p, v) in enumerate(zip(puntos, luces)):
        k = 1.0
        if ancho > 0.12:
            k = max(0.0, min(1.0, (v - menos) / ancho))
            k = 0.3 + 0.7 * (1 - k if oscura else k)
        out.setPixel(i % an, i // an, round((p >> 24) * k) << 24 | rgb)
    return out


def color_propio(img):
    """El color que más se ve en un icono (Prisma: la raya del programa activo), vivo y claro para que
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
    r, g, b = colorsys.hsv_to_rgb(h, 0.55, 0.95)        # algo menos neón (antes 0.62, 0.98)
    return "#%02X%02X%02X" % (round(r * 255), round(g * 255), round(b * 255))
