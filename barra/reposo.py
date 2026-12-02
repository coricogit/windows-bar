"""Cuánto se mueve la barra según lo que pase en el equipo.

Nada de esto apaga funciones: solo frena los dibujos cuando nadie los ve
(pantalla bloqueada, barra escondida) o cuando el portátil va con batería.
"""
from .temas import RITMO

ENCHUFE, BATERIA, AHORRO = "enchufe", "bateria", "ahorro"


def corriente(estado):
    """De red.bateria_estado() a ENCHUFE, BATERIA o AHORRO."""
    if not estado:
        return ENCHUFE
    enchufado, ahorro = estado
    return AHORRO if ahorro else ENCHUFE if enchufado else BATERIA


def mover(animar, animaciones, inactivo, oculto, luz):
    """Si los fondos se mueven."""
    return animar and animaciones != "ninguna" and not inactivo and not oculto and luz != AHORRO


def ritmo(animaciones, luz):
    """Milisegundos entre fotogramas de los fondos: con batería, la mitad de fotogramas."""
    base = RITMO.get(animaciones, 200)
    return base * 2 if luz != ENCHUFE else base

