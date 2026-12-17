"""Firma de los releases con ed25519 (RFC 8032), en Python puro.

El SHA-256 que publica GitHub solo dice que la descarga llegó entera. La firma
dice además que la hizo quien tiene la clave privada, que no está en GitHub:
se firma en el equipo de quien publica (installer/firmar.py). Así, quien entre
en la cuenta de GitHub o robe un token no puede colar una actualización.

Lo firmado es la versión junto con el SHA-256 del .zip, para que no se pueda
servir un .zip viejo (y firmado) como si fuera una versión nueva.

Sin dependencias: el Python que lleva la barra no trae `cryptography`. Va lento
para firmar muchas cosas, pero aquí se comprueba una sola firma cada vez.
"""
import hashlib

# Claves públicas que se aceptan, en hexadecimal. Más de una permite cambiar de
# clave: la nueva se añade en una versión firmada con la vieja.
# La segunda llegó en 1.2.1 sin esa firma: la privada de la primera se perdió,
# así que las copias anteriores a 1.2.1 se reinstalan a mano una vez.
# La tercera llegó en 2.1.1, también sin esa firma: la privada de la segunda no estaba en el
# equipo de publicar. Las copias anteriores a 2.1.1 se reinstalan a mano una vez (instalar.ps1).
CLAVES = (
    "26cfea1f4cc24ab7585543d5fc8cb3f20c8f0c86877e416c15ee98f30250bf95",
    "af8f705b5a656505b63d4c7a3cf465a9e71c3b398b314e33e2d18e84e9d8579e",
    "d795a251c9b0c7d46885c203297a683d14c91df8923f6923af77989219023901",
)

P = 2 ** 255 - 19
L = 2 ** 252 + 27742317777372353535851937790883648493


def _inv(x):
    return pow(x, P - 2, P)


D = -121665 * _inv(121666) % P
RAIZ_M1 = pow(2, (P - 1) // 4, P)


def _x(y, signo):
    """La x de un punto con esa y, o None si no está en la curva."""
    if y >= P:
        return None
    x2 = (y * y - 1) * _inv(D * y * y + 1) % P
    if x2 == 0:
        return None if signo else 0
    x = pow(x2, (P + 3) // 8, P)
    if (x * x - x2) % P:
        x = x * RAIZ_M1 % P
    if (x * x - x2) % P:
        return None
    if (x & 1) != signo:
        x = P - x
    return x


_GY = 4 * _inv(5) % P
_GX = _x(_GY, 0)
G = (_GX, _GY, 1, _GX * _GY % P)
NEUTRO = (0, 1, 1, 0)


def _sumar(a, b):
    x1, y1, z1, t1 = a
    x2, y2, z2, t2 = b
    e = (y1 - x1) * (y2 - x2) % P
    f = (y1 + x1) * (y2 + x2) % P
    g = t1 * 2 * D * t2 % P
    h = z1 * 2 * z2 % P
    e, f, g, h = f - e, h - g, h + g, f + e
    return e * f % P, g * h % P, f * g % P, e * h % P


def _por(n, punto):
    r = NEUTRO
    while n:
        if n & 1:
            r = _sumar(r, punto)
        punto = _sumar(punto, punto)
        n >>= 1
    return r


def _iguales(a, b):
    return (a[0] * b[2] - b[0] * a[2]) % P == 0 and (a[1] * b[2] - b[1] * a[2]) % P == 0


def _comprimir(punto):
    zi = _inv(punto[2])
    x, y = punto[0] * zi % P, punto[1] * zi % P
    return int.to_bytes(y | ((x & 1) << 255), 32, "little")


def _descomprimir(b):
    if len(b) != 32:
        return None
    y = int.from_bytes(b, "little")
    signo = y >> 255
    y &= (1 << 255) - 1
    x = _x(y, signo)
    return None if x is None else (x, y, 1, x * y % P)


def _h(*partes):
    return int.from_bytes(hashlib.sha512(b"".join(partes)).digest(), "little")


def _secreto(semilla):
    h = hashlib.sha512(semilla).digest()
    a = int.from_bytes(h[:32], "little")
    a &= (1 << 254) - 8
    a |= 1 << 254
    return a, h[32:]


def publica(semilla):
    """La clave pública (32 bytes) de una clave privada de 32 bytes."""
    return _comprimir(_por(_secreto(semilla)[0], G))


def firmar(semilla, mensaje):
    a, prefijo = _secreto(semilla)
    A = _comprimir(_por(a, G))
    r = _h(prefijo, mensaje) % L
    R = _comprimir(_por(r, G))
    s = (r + _h(R, A, mensaje) * a) % L
    return R + int.to_bytes(s, 32, "little")


def valida(clave, mensaje, firma):
    """True si `firma` (64 bytes) es de `mensaje` con la clave pública `clave` (32 bytes)."""
    if len(clave) != 32 or len(firma) != 64:
        return False
    A = _descomprimir(clave)
    R = _descomprimir(firma[:32])
    if A is None or R is None:
        return False
    s = int.from_bytes(firma[32:], "little")
    if s >= L:
        return False
    h = _h(firma[:32], clave, mensaje) % L
    return _iguales(_por(s, G), _sumar(R, _por(h, A)))


def mensaje(version, sha256):
    """Lo que se firma de cada release."""
    return f"windows-bar {version} sha256:{sha256}\n".encode("ascii")


def comprobar(version, sha256, texto, claves=CLAVES):
    """True si `texto` (la firma en hexadecimal, del archivo .firma) firma esa
    versión y ese SHA-256 con alguna de las claves aceptadas."""
    try:
        firma = bytes.fromhex(str(texto).strip())
    except ValueError:
        return False
    m = mensaje(version, sha256)
    for c in claves:
        try:
            if valida(bytes.fromhex(c), m, firma):
                return True
        except ValueError:
            continue
    return False
