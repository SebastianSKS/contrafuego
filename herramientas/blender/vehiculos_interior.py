"""Los vehículos del Mando Interior: viejos, soldados en un patio y con lo que hubo a la mano.

Llevan los mismos nombres de pieza que los del Litoral y ocupan lo mismo, pero ninguno comparte silueta con ellos.
"""
import math

from mathutils import Matrix

from comun import (BANDO, BANDO_OSCURO, INTERIOR, TELA, TELA_CLARA, TELA_OSCURA, Malla, color, de_vehiculo, exportar, girar, limpiar, marca,
                   mover, tono)
from ligeros import carga_de_redilas, guardabarros
from vestuario import CUERO, GABAN, MANTA, PALMA, PIELES

BAJOS = color("2e2a26")
GOMA = color("2a2826")
METAL = color("35322f")
OXIDO = color("7a4a30")
OXIDO_CLARO = color("9a6640")
LAMINA = color("8b8a80")
VIDRIO = color("1c2a2e")
FARO = color("e8dcae")
ROJO = color("a03a2a")
MADERA = color("7f5632")
MADERA_OSCURA = color("5b432b")
LONA = color("8a7a55")
COSTAL = color("a48f68")
CREMA = color("c9b88f")
LATON = color("b8913f")
ESCALA_CAMION = 0.86


def nueva(camuflaje=2.2):
    m = de_vehiculo(INTERIOR, camuflaje)
    m.de_metal(METAL, LAMINA, LATON)
    m.de_vidrio(VIDRIO, FARO)
    return m


def rueda(radio, ancho, rin=CREMA):
    m = nueva()
    m.rincones = 0.0
    m.polvo = (-radio, radio * 2.5, 0.45)
    m.tubo((-ancho / 2, 0, 0), (ancho / 2, 0, 0), radio, radio, GOMA, 16)
    for lado in (-1, 1):
        a = ancho / 2 * lado
        m.tubo((a * 0.95, 0, 0), (a + 0.02 * lado, 0, 0), radio * 0.62, radio * 0.58, rin, 12)
        m.tubo((a + 0.015 * lado, 0, 0), (a + 0.05 * lado, 0, 0), radio * 0.24, radio * 0.16, OXIDO, 8)
        for i in range(5):
            b = i * math.tau / 5
            m.caja((0.012, 0.055, 0.055), (a + 0.022 * lado, math.sin(b) * radio * 0.42, math.cos(b) * radio * 0.42), METAL)
    for i in range(14):
        b = i * math.tau / 14
        m.caja((ancho + 0.008, 0.035, 0.06), (0, math.sin(b) * radio, math.cos(b) * radio), tono(GOMA, 0.7), 0, girar(x=math.pi / 2 - b))
    return m


def costales(m, x, y, z, cuantos, paso, giro=0.0, largo=0.46):
    for i in range(cuantos):
        m.caja((0.24, 0.15, largo) if not giro else (largo, 0.15, 0.24), (x + (paso * i if giro else 0), y, z + (0 if giro else paso * i)),
               tono(COSTAL, 0.86 + 0.07 * (i % 3)), 0.055, girar(y=0.09 * (i % 3 - 1)))


def reja(m, x, y0, y1, z0, z1, barras=5, poste=0.7):
    """Barrotes contra cohetes: puro fierro soldado."""
    for i in range(barras):
        y = y0 + (y1 - y0) * i / (barras - 1)
        m.tubo((x, y, z0), (x, y, z1), 0.016, 0.016, OXIDO, 5)
    n = max(int((z1 - z0) / poste), 1)
    for i in range(n + 1):
        z = z0 + (z1 - z0) * i / n
        m.caja((0.03, y1 - y0 + 0.06, 0.03), (x, (y0 + y1) / 2, z), METAL)


def lamina(m, ancho, largo, centro, tinte=LAMINA, giro=None, ondas=9):
    """Lámina acanalada de techo."""
    guardado = m.marco
    m.marco = guardado @ mover(*centro) @ (giro or Matrix())
    for i in range(ondas):
        x = -ancho / 2 + ancho * (i + 0.5) / ondas
        m.caja((ancho / ondas * 1.02, 0.018, largo), (x, 0.02 * (i % 2), 0), tono(tinte, 1.0 if i % 2 else 0.78))
    m.marco = guardado


def miliciano(m, x, y, z, sentado=False, cabeza=0):
    """Quien maneja el arma: pañuelo o sombrero, chaleco y mangas arremangadas."""
    piel = PIELES[cabeza % len(PIELES)]
    pantalon = color("44566b") if cabeza % 2 else color("7d6442")
    for lado in (-1, 1):
        if sentado:
            m.tubo((x + 0.1 * lado, y - 0.42, z - 0.02), (x + 0.13 * lado, y - 0.42, z - 0.4), 0.088, 0.075, pantalon, 10)
            m.tubo((x + 0.13 * lado, y - 0.4, z - 0.39), (x + 0.13 * lado, y - 0.76, z - 0.42), 0.072, 0.058, pantalon, 10)
        else:
            m.tubo((x + 0.11 * lado, y - 0.93, z), (x + 0.1 * lado, y - 0.36, z), 0.075, 0.1, pantalon, 10)
            m.caja((0.12, 0.11, 0.26), (x + 0.11 * lado, y - 0.92, z - 0.04), CUERO, 0.03)
        m.tubo((x + 0.21 * lado, y + 0.17, z), (x + 0.25 * lado, y - 0.02, z - 0.17), 0.068, 0.055, TELA, 10)
        m.tubo((x + 0.25 * lado, y - 0.02, z - 0.17), (x + 0.08 * lado, y + 0.16, z - 0.3), 0.05, 0.04, piel, 10)
        m.caja((0.07, 0.07, 0.09), (x + 0.075 * lado, y + 0.17, z - 0.31), piel, 0.02)
    m.anillos([(y - 0.42, 0.15, 0.11), (y - 0.25, 0.155, 0.115), (y + 0.1, 0.19, 0.125), (y + 0.2, 0.17, 0.1), (y + 0.25, 0.08, 0.075)], (x, 0, z), TELA)
    m.anillos([(y - 0.3, 0.165, 0.125), (y - 0.08, 0.182, 0.135)], (x, 0, z), LONA)
    m.anillos([(y + 0.18, 0.115, 0.1), (y + 0.27, 0.075, 0.08)], (x, 0, z), BANDO)
    m.anillos([(y + 0.24, 0.05, 0.055), (y + 0.3, 0.05, 0.066), (y + 0.4, 0.077, 0.098), (y + 0.5, 0.07, 0.09), (y + 0.54, 0.03, 0.05)], (x, 0, z - 0.02), piel)
    if cabeza % 2:
        m.anillos([(y + 0.445, 0.24, 0.26), (y + 0.457, 0.245, 0.265), (y + 0.465, 0.1, 0.12)], (x, 0, z - 0.01), PALMA)
        m.anillos([(y + 0.45, 0.095, 0.115), (y + 0.56, 0.075, 0.095), (y + 0.585, 0.04, 0.06)], (x, 0, z - 0.01), PALMA)
        m.anillos([(y + 0.462, 0.1, 0.12), (y + 0.495, 0.097, 0.117)], (x, 0, z - 0.01), BANDO)
    else:
        m.anillos([(y + 0.44, 0.083, 0.105), (y + 0.48, 0.088, 0.11), (y + 0.54, 0.06, 0.075), (y + 0.56, 0.015, 0.02)], (x, 0, z - 0.015), BANDO)
        m.caja((0.05, 0.13, 0.015), (x + 0.02, y + 0.39, z + 0.1), BANDO_OSCURO, 0.004, girar(z=0.2, x=0.2))


# --- Camioneta: de rancho, con rollbar, faros de más y costales ---

def camioneta():
    m = nueva(2.0)
    m.caja((1.0, 0.18, 4.1), (0, 0.5, 0.1), BAJOS, 0.02)
    m.perfil([(-2.12, 0.52), (-2.18, 0.72), (-2.16, 0.98), (-2.02, 1.06), (-0.88, 1.12), (0.42, 1.12), (0.42, 0.52)], -0.84, 0.84, TELA, 'x', 0.04)
    # Cofre de otro carro: nunca lo pintaron.
    m.perfil([(-2.05, 1.05), (-1.9, 1.12), (-0.92, 1.17), (-0.92, 1.05)], -0.7, 0.7, CREMA, 'x', 0.03)
    m.perfil([(-0.92, 1.1), (-0.42, 1.68), (-0.3, 1.72), (0.28, 1.72), (0.36, 1.66), (0.42, 1.1)], -0.76, 0.76, TELA, 'x', 0.04)
    m.caja((1.34, 0.5, 0.03), (0, 1.38, -0.7), VIDRIO, 0.01, girar(x=0.72))
    m.caja((1.16, 0.34, 0.03), (0, 1.44, 0.4), VIDRIO, 0.01, girar(x=-0.12))
    # Visera de lámina soldada sobre el parabrisas.
    m.caja((1.42, 0.16, 0.025), (0, 1.63, -0.55), OXIDO, 0.006, girar(x=0.95))
    for lado in (-1, 1):
        m.perfil([(-0.74, 1.17), (-0.36, 1.6), (0.24, 1.62), (0.3, 1.17)], 0.752 * lado, 0.772 * lado, VIDRIO, 'x')
        m.caja((0.025, 0.46, 0.05), (0.782 * lado, 1.39, -0.12), TELA_OSCURA)
        m.caja((0.03, 0.5, 0.95), (0.855 * lado, 0.84, -0.2), OXIDO if lado > 0 else TELA_CLARA, 0.012)
        m.caja((0.03, 0.2, 0.7), (0.875 * lado, 0.86, -0.2), BANDO, 0.01)
        m.caja((0.035, 0.03, 0.12), (0.885 * lado, 1.03, 0.14), METAL)
        m.caja((0.16, 0.12, 0.05), (0.93 * lado, 1.22, -0.72), METAL, 0.02)
        guardabarros(m, 0.82 * lado, -1.35, 0.4, 0.17)
        guardabarros(m, 0.82 * lado, 1.3, 0.4, 0.17)
        m.tubo((0.62 * lado, 0.88, -2.15), (0.62 * lado, 0.88, -2.2), 0.1, 0.1, METAL, 12)
        m.tubo((0.62 * lado, 0.88, -2.19), (0.62 * lado, 0.88, -2.215), 0.082, 0.075, FARO, 12)
        m.caja((0.1, 0.2, 0.05), (0.78 * lado, 0.84, 2.17), ROJO)
        m.caja((0.07, 0.46, 1.72), (0.82 * lado, 0.87, 1.29), TELA, 0.015)
        # Placas de fierro atornilladas a la caja.
        for i in range(3):
            m.caja((0.025, 0.5, 0.5), (0.87 * lado, 0.96 + 0.03 * (i % 2), 0.72 + 0.56 * i), OXIDO if (i + (lado > 0)) % 2 else OXIDO_CLARO, 0.006)
        costales(m, 0.8 * lado, 1.2, 0.72, 3, 0.52)
        # Rollbar.
        m.tubo((0.72 * lado, 0.8, 0.5), (0.7 * lado, 1.86, 0.5), 0.035, 0.035, METAL, 8)
        m.tubo((0.7 * lado, 1.84, 0.5), (0.74 * lado, 1.12, 1.05), 0.028, 0.028, METAL, 8)
    m.tubo((-0.7, 1.86, 0.5), (0.7, 1.86, 0.5), 0.035, 0.035, METAL, 8)
    for x in (-0.45, -0.15, 0.15, 0.45):
        m.tubo((x, 1.96, 0.5), (x, 1.96, 0.42), 0.08, 0.085, METAL, 10)
        m.tubo((x, 1.96, 0.42), (x, 1.96, 0.41), 0.07, 0.07, FARO, 10)
    m.caja((1.62, 0.07, 1.74), (0, 0.72, 1.29), MADERA_OSCURA)
    m.caja((1.7, 0.44, 0.07), (0, 0.86, 2.14), CREMA, 0.015)
    m.caja((0.86, 0.24, 0.05), (0, 0.86, -2.17), METAL, 0.01)
    for i in range(4):
        m.caja((0.8, 0.02, 0.02), (0, 0.78 + 0.05 * i, -2.2), LAMINA)
    # Tumbaburros de tubo.
    for y in (0.62, 0.84, 1.06):
        m.tubo((-0.55, y, -2.34), (0.55, y, -2.34), 0.035, 0.035, OXIDO, 8)
    for x in (-0.55, 0.55):
        m.tubo((x, 0.5, -2.2), (x, 1.08, -2.34), 0.035, 0.035, OXIDO, 8)
    m.caja((1.7, 0.12, 0.12), (0, 0.6, 2.24), METAL, 0.02)
    m.caja((0.86, 0.025, 0.4), (0, 1.735, -0.03), BANDO, 0.008)
    # Garrafones y cobija atrás.
    m.tubo((0.48, 0.76, 0.62), (0.48, 1.12, 0.62), 0.13, 0.13, color("5f87a0"), 12)
    m.tubo((-0.55, 1.08, 1.95), (0.55, 1.08, 1.95), 0.09, 0.09, GABAN, 10)
    return m


def ametralladora():
    """Pedestal de tubo, escudo de lámina recortada y quien la maneja."""
    m = nueva(1.6)
    m.tubo((0, -0.18, -0.05), (0, -0.12, -0.05), 0.2, 0.18, OXIDO, 12)
    m.tubo((0, -0.14, -0.05), (0, 0.86, -0.05), 0.055, 0.045, METAL, 10)
    for i in range(3):
        a = i * math.tau / 3
        m.tubo((0, 0.25, -0.05), (0.24 * math.cos(a), -0.16, -0.05 + 0.24 * math.sin(a)), 0.02, 0.02, OXIDO, 6)
    m.caja((0.12, 0.16, 0.62), (0, 0.98, -0.1), METAL, 0.02)
    m.tubo((0, 1.0, -0.4), (0, 1.0, -0.78), 0.05, 0.05, METAL, 10)
    m.tubo((0, 1.0, -0.76), (0, 1.0, -1.28), 0.026, 0.024, METAL, 10)
    m.tubo((0, 1.0, -1.24), (0, 1.0, -1.38), 0.046, 0.05, METAL, 10)
    m.caja((0.2, 0.2, 0.28), (0.18, 0.93, -0.12), color("5f6146"), 0.02)
    for lado in (-1, 1):
        m.pieza([(x * lado, y, z) for z in (-0.43, -0.4) for x, y in ((0.06, 0.72), (0.5, 0.78), (0.46, 1.16), (0.3, 1.3), (0.06, 1.24))],
                [(0, 1, 2, 3, 4), (5, 6, 7, 8, 9)] + [(i, (i + 1) % 5, (i + 1) % 5 + 5, i + 5) for i in range(5)], OXIDO if lado > 0 else OXIDO_CLARO)
        m.tubo((0.05 * lado, 0.99, 0.2), (0.07 * lado, 1.04, 0.28), 0.02, 0.02, METAL, 8)
    miliciano(m, 0, 0.85, 0.56)
    return m


def doble_canon():
    """Dos tubos largos en una cuna, apuntando algo hacia arriba, y quien los maneja sentado."""
    m = nueva(1.8)
    m.tubo((0, -0.18, 0), (0, -0.08, 0), 0.32, 0.26, OXIDO, 14)
    m.tubo((0, -0.1, 0), (0, 0.42, 0), 0.12, 0.1, METAL, 12)
    m.caja((0.62, 0.08, 0.95), (0, 0.36, 0.14), TELA_OSCURA, 0.02)
    for lado in (-1, 1):
        m.perfil([(-0.3, 0.38), (0.3, 0.38), (0.18, 0.92), (-0.1, 0.98)], 0.28 * lado, 0.31 * lado, TELA, 'x', 0.01)
        m.caja((0.13, 0.17, 0.72), (0.14 * lado, 0.86, 0.05), METAL, 0.02, girar(x=0.35))
        m.tubo((0.14 * lado, 0.97, -0.25), (0.14 * lado, 1.2, -0.86), 0.045, 0.045, METAL, 10)
        m.tubo((0.14 * lado, 1.18, -0.8), (0.14 * lado, 1.52, -1.7), 0.027, 0.024, METAL, 10)
        m.tubo((0.14 * lado, 1.48, -1.6), (0.14 * lado, 1.55, -1.78), 0.04, 0.062, METAL, 10)
        m.caja((0.24, 0.32, 0.44), (0.46 * lado, 0.72, 0.1), color("5f6146"), 0.02)
        m.caja((0.25, 0.08, 0.45), (0.46 * lado, 0.9, 0.1), BANDO, 0.01)
        # Manivela: aquí todo se mueve a mano.
        m.tubo((0.34 * lado, 0.62, 0.36), (0.42 * lado, 0.62, 0.36), 0.09, 0.09, LAMINA, 10)
    m.caja((0.4, 0.06, 0.36), (0, 0.44, 0.66), OXIDO, 0.02)
    m.caja((0.36, 0.42, 0.05), (0, 0.64, 0.88), OXIDO, 0.02)
    miliciano(m, 0, 0.93, 0.68, sentado=True, cabeza=1)
    # Mira de aro.
    m.tubo((0, 1.12, -0.16), (0, 1.12, -0.17), 0.09, 0.09, METAL, 12)
    m.tubo((0, 0.9, -0.16), (0, 1.05, -0.16), 0.012, 0.012, METAL, 6)
    return m


# --- Camiones de trompa ---

def trompa(m, ancho=0.86, sucio=TELA):
    """Cofre redondo, salpicaderas y cabina chica: camión de carga de hace sesenta años. Mide de z -2.7 a -0.95."""
    m.perfil([(-2.62, 0.72), (-2.66, 1.28), (-2.5, 1.48), (-1.7, 1.58), (-1.7, 0.72)], -0.46, 0.46, sucio, 'x', 0.08)
    m.perfil([(-1.78, 0.72), (-1.78, 1.56), (-1.62, 2.16), (-1.48, 2.24), (-1.02, 2.24), (-0.95, 2.16), (-0.95, 0.72)], -ancho, ancho, sucio, 'x', 0.07)
    for x in (-0.4, 0.4):
        m.caja((0.7, 0.42, 0.04), (x, 1.88, -1.72), VIDRIO, 0.03, girar(x=0.26))
    m.caja((1.72, 0.05, 0.26), (0, 2.16, -1.76), OXIDO, 0.015, girar(x=-0.2))
    # Parrilla parada, con su marco claro.
    m.caja((0.74, 0.66, 0.05), (0, 1.02, -2.67), CREMA, 0.03)
    m.caja((0.6, 0.54, 0.05), (0, 1.02, -2.69), METAL, 0.01)
    for i in range(6):
        m.caja((0.03, 0.52, 0.03), (-0.25 + 0.1 * i, 1.02, -2.715), LAMINA)
    for lado in (-1, 1):
        # Salpicadera que cae hacia el estribo.
        puntos = [(-2.62, 0.74), (-2.6, 0.98), (-2.42, 1.16), (-2.12, 1.22), (-1.85, 1.14), (-1.62, 0.9), (-1.45, 0.72), (-1.52, 0.68), (-1.7, 0.84),
                  (-1.9, 1.04), (-2.12, 1.1), (-2.38, 1.04), (-2.5, 0.92), (-2.52, 0.74)]
        for (z0, y0), (z1, y1) in zip(puntos[:7], puntos[1:7]):
            m.caja((0.42, 0.05, math.hypot(z1 - z0, y1 - y0) + 0.03), (0.68 * lado, (y0 + y1) / 2, (z0 + z1) / 2), sucio, 0.012,
                   girar(x=-math.atan2(y1 - y0, z1 - z0)))
        m.tubo((0.62 * lado, 1.22, -2.5), (0.62 * lado, 1.22, -2.6), 0.13, 0.15, sucio, 14)
        m.tubo((0.62 * lado, 1.22, -2.6), (0.62 * lado, 1.22, -2.615), 0.125, 0.12, FARO, 14)
        m.caja((0.03, 0.36, 0.6), ((ancho + 0.005) * lado, 1.84, -1.36), VIDRIO, 0.012)
        m.caja((0.03, 0.34, 0.66), ((ancho + 0.01) * lado, 1.3, -1.36), BANDO, 0.012)
        m.caja((0.3, 0.05, 0.75), (0.8 * lado, 0.68, -1.3), MADERA_OSCURA, 0.01)
        m.tubo(((ancho + 0.02) * lado, 1.95, -1.66), ((ancho + 0.22) * lado, 1.98, -1.7), 0.012, 0.012, METAL, 6)
        m.caja((0.04, 0.26, 0.14), ((ancho + 0.24) * lado, 1.92, -1.7), METAL, 0.02)
    m.caja((1.86, 0.18, 0.1), (0, 0.72, -2.76), OXIDO, 0.02)
    m.caja((1.0, 0.025, 0.44), (0, 2.25, -1.25), BANDO, 0.008)
    m.tubo((0.62, 0.9, -0.86), (0.62, 2.55, -0.86), 0.06, 0.06, OXIDO, 10)
    m.tubo((0.62, 2.5, -0.86), (0.62, 2.62, -0.8), 0.062, 0.05, METAL, 10)


def camion():
    m = nueva(2.5)
    m.marco = Matrix.Scale(ESCALA_CAMION, 4)
    for lado in (-1, 1):
        m.caja((0.14, 0.2, 5.3), (0.36 * lado, 0.72, 0.15), BAJOS)
        guardabarros(m, 0.96 * lado, 0.76, 0.5, 0.26, OXIDO)
        guardabarros(m, 0.96 * lado, 1.85, 0.5, 0.26, OXIDO)
        m.caja((0.16, 0.1, 0.05), (0.8 * lado, 0.86, 2.86), ROJO)
        for i, alto in enumerate((1.4, 1.62, 1.84, 2.06)):
            m.caja((0.045, 0.16, 3.62), (1.05 * lado, alto, 0.98), [MADERA, color("9c4a35"), MADERA, color("3f6a72")][i], 0.008)
        for z in (-0.78, 0.1, 0.98, 1.86, 2.74):
            m.caja((0.07, 0.94, 0.07), (1.09 * lado, 1.64, z), OXIDO)
    m.tubo((-0.66, 0.68, -0.8), (-0.66, 0.68, -0.1), 0.2, 0.2, METAL, 12)
    trompa(m, 0.92)
    m.caja((2.16, 0.12, 3.75), (0, 1.22, 0.98), MADERA_OSCURA, 0.015)
    for i in range(7):
        m.caja((0.27, 0.02, 3.7), (-0.93 + 0.31 * i, 1.285, 0.98), tono(MADERA_OSCURA, 1.15 if i % 2 else 0.95))
    m.caja((2.0, 0.1, 0.12), (0, 0.76, 2.86), METAL, 0.02)
    for i, alto in enumerate((1.4, 1.62, 1.84, 2.06)):
        for z in (2.8, -0.84):
            m.caja((2.05, 0.16, 0.045), (0, alto, z), [MADERA, color("9c4a35"), MADERA, color("3f6a72")][i], 0.008)
    # Copete: las tablas suben sobre la cabina.
    m.caja((2.05, 0.3, 0.05), (0, 2.3, -0.86), TELA, 0.01)
    # Llanta de repuesto colgada y lona enrollada.
    m.tubo((0, 0.72, 2.95), (0, 0.72, 3.0), 0.2, 0.2, OXIDO, 10)
    m.tubo((-0.95, 2.24, -0.72), (0.95, 2.24, -0.72), 0.1, 0.1, LONA, 10)
    return m


# --- Obús: un cañón de museo encadenado a la plataforma ---

ALZA = math.radians(38)
LARGO = 3.3


def obus():
    m = nueva(2.4)
    guardado = m.marco
    m.marco = Matrix.Scale(ESCALA_CAMION, 4)
    trompa(m, 0.9)
    m.marco = guardado
    for lado in (-1, 1):
        m.caja((0.13, 0.2, 4.6), (0.34 * lado, 0.66, 0.05), BAJOS)
        for z in (0.75, 1.7):
            guardabarros(m, 0.86 * lado, z, 0.44, 0.22, OXIDO)
        m.caja((0.36, 0.4, 0.7), (0.78 * lado, 0.86, -0.38), MADERA, 0.012)
        m.caja((0.38, 0.05, 0.06), (0.78 * lado, 0.96, -0.6), OXIDO)
        m.caja((0.38, 0.05, 0.06), (0.78 * lado, 0.96, -0.16), OXIDO)
        m.tubo((0.55 * lado, 0.9, 2.2), (0.86 * lado, 0.16, 2.42), 0.06, 0.06, OXIDO, 8)
        m.caja((0.36, 0.08, 0.34), (0.88 * lado, 0.12, 2.42), MADERA_OSCURA, 0.015)
        m.caja((0.14, 0.1, 0.05), (0.7 * lado, 0.8, 2.27), ROJO)
        m.caja((0.03, 0.16, 1.6), (0.88 * lado, 1.0, 1.2), BANDO, 0.008)
        costales(m, 0.76 * lado, 1.2, 0.1, 2, 0.46)
    m.caja((1.74, 0.1, 3.1), (0, 1.07, 0.72), MADERA_OSCURA, 0.015)
    for i in range(6):
        m.caja((0.26, 0.02, 3.05), (-0.71 + 0.285 * i, 1.125, 0.72), tono(MADERA_OSCURA, 1.2 if i % 2 else 0.95))
    m.caja((1.72, 0.16, 0.12), (0, 0.74, 2.3), METAL, 0.02)
    for i in range(6):
        # Granadas sueltas, unas sin pintar.
        x = -0.42 + i * 0.17
        m.tubo((x, 1.12, -0.6), (x, 1.5, -0.6), 0.065, 0.065, OXIDO if i % 2 else color("5f6146"), 10)
        m.tubo((x, 1.5, -0.6), (x, 1.68, -0.6), 0.065, 0.012, LATON if i % 3 == 0 else METAL, 10)
    return m


def canon_viejo():
    """El obús entero, con sus ruedas de rayos y su escudo partido, amarrado a la plataforma."""
    m = nueva(2.0)
    m.tubo((0, -0.03, 0), (0, 0.05, 0), 0.6, 0.56, OXIDO, 16)
    for lado in (-1, 1):
        x = 0.62 * lado
        m.tubo((x - 0.045, 0.42, 0.12), (x + 0.045, 0.42, 0.12), 0.4, 0.4, GOMA, 16)
        m.tubo((x - 0.05, 0.42, 0.12), (x + 0.05, 0.42, 0.12), 0.32, 0.32, CREMA, 16)
        for i in range(6):
            a = i * math.pi / 6
            m.caja((0.112, 0.6, 0.035), (x, 0.42, 0.12), OXIDO, 0, girar(x=a))
        m.tubo((x - 0.075, 0.42, 0.12), (x + 0.075, 0.42, 0.12), 0.07, 0.07, METAL, 10)
        m.perfil([(-0.1, 0.35), (0.5, 0.35), (0.42, 0.72), (0.2, 0.8)], 0.22 * lado, 0.28 * lado, TELA, 'x', 0.012)
        # Escudo en dos hojas, con mella.
        m.pieza([(px * lado, py, pz) for pz in (-0.3, -0.265) for px, py in ((0.17, 0.3), (0.86, 0.34), (0.9, 0.86), (0.62, 1.12), (0.17, 1.04))],
                [(0, 1, 2, 3, 4), (5, 6, 7, 8, 9)] + [(i, (i + 1) % 5, (i + 1) % 5 + 5, i + 5) for i in range(5)], TELA)
        m.caja((0.36, 0.15, 0.02), (0.56 * lado, 0.72, -0.315), BANDO, 0.006)
        # Colas del cañón dobladas hacia atrás.
        m.tubo((0.2 * lado, 0.3, 0.3), (0.34 * lado, 0.1, 1.0), 0.05, 0.045, TELA_OSCURA, 8)
    m.tubo((-0.62, 0.42, 0.12), (0.62, 0.42, 0.12), 0.05, 0.05, METAL, 10)
    guardado = m.marco
    m.marco = mover(0, 0.62, 0.3) @ girar(x=ALZA)
    m.caja((0.32, 0.34, 0.5), (0, 0, 0.12), METAL, 0.03)
    m.caja((0.26, 0.13, 1.5), (0, -0.17, -0.6), OXIDO, 0.02)
    m.tubo((0, 0.17, 0.1), (0, 0.17, -1.05), 0.075, 0.075, TELA_OSCURA, 12)
    m.tubo((0, 0, -0.1), (0, 0, -1.1), 0.13, 0.12, TELA, 14)
    m.tubo((0, 0, -1.06), (0, 0, -LARGO + 0.2), 0.1, 0.078, TELA_OSCURA, 14)
    m.tubo((0, 0, -LARGO + 0.22), (0, 0, -LARGO), 0.1, 0.1, METAL, 14)
    # Mira trapos amarrados: rompen la línea del tubo.
    for z in (-1.7, -2.2):
        m.tubo((0, 0, z), (0, 0, z - 0.12), 0.115, 0.115, MANTA, 10)
    m.marco = guardado
    miliciano(m, -0.52, 0.92, 0.66, sentado=True, cabeza=1)
    return m


def boca_obus():
    return (0, 0.62 + math.sin(ALZA) * LARGO, 0.3 - math.cos(ALZA) * LARGO)


# --- Blindado viejo: seis ruedas, casco de barco y reja soldada ---

TORRETA_BLINDADO = (0, 1.5, 0.05)


def corte(bajo, medio, alto, y0, y1, y2):
    return [(-bajo, y0), (bajo, y0), (medio, y1), (alto, y2), (-alto, y2), (-medio, y1)]


def blindado():
    m = nueva(2.2)
    # Quilla: proa y popa en cuña, como lancha.
    m.tramos([(-2.14, corte(0.5, 0.7, 0.56, 0.78, 0.92, 1.0)), (-1.3, corte(0.72, 0.94, 0.74, 0.46, 0.98, 1.34)), (-0.75, corte(0.74, 1.0, 0.76, 0.42, 1.0, 1.5)),
              (1.15, corte(0.74, 1.0, 0.8, 0.42, 1.0, 1.5)), (2.0, corte(0.6, 0.84, 0.66, 0.62, 0.98, 1.3))], TELA, 0.02)
    for lado in (-1, 1):
        for z in (-1.38, 0.36, 1.3):
            guardabarros(m, 1.0 * lado, z, 0.44, 0.3, TELA_OSCURA)
        # Reja contra cohetes, con costales atrás.
        reja(m, 1.22 * lado, 0.86, 1.5, -0.9, 1.7, 6, 0.65)
        for z in (-0.6, 0.6, 1.6):
            m.tubo((0.86 * lado, 1.16, z), (1.22 * lado, 1.16, z), 0.018, 0.018, METAL, 6)
        costales(m, 1.03 * lado, 1.2, -0.42, 2, 0.44, largo=0.42)
        m.caja((0.02, 0.26, 0.62), (1.245 * lado, 1.2, 1.15), BANDO, 0.006)
        m.tubo((0.5 * lado, 1.16, -1.86), (0.5 * lado, 1.16, -1.95), 0.1, 0.11, METAL, 12)
        m.tubo((0.5 * lado, 1.16, -1.95), (0.5 * lado, 1.16, -1.965), 0.09, 0.09, FARO, 12)
        m.caja((0.32, 0.15, 0.05), (0.3 * lado, 1.4, -1.08), VIDRIO, 0.01, girar(x=0.85))
        m.caja((0.4, 0.03, 0.2), (0.3 * lado, 1.5, -1.0), OXIDO, 0.006, girar(x=0.3))
        m.caja((0.12, 0.09, 0.05), (0.66 * lado, 1.12, 1.98), ROJO)
        m.tubo((0.86 * lado, 1.36, 1.0), (0.86 * lado, 1.36, 1.95), 0.06, 0.06, OXIDO, 10)
    # Parches soldados y llanta de repuesto en la proa.
    m.caja((0.5, 0.02, 0.44), (-0.3, 1.24, -1.52), OXIDO, 0.006, girar(x=0.42, z=0.0))
    m.tubo((0.22, 1.2, -1.62), (0.22, 1.34, -1.68), 0.3, 0.3, GOMA, 14)
    m.tubo((0.22, 1.33, -1.68), (0.22, 1.36, -1.695), 0.17, 0.15, CREMA, 12)
    m.caja((1.1, 0.36, 0.06), (0, 1.14, 1.98), OXIDO, 0.01, girar(x=-0.3))
    for i in range(5):
        m.caja((1.0, 0.03, 0.05), (0, 1.02 + i * 0.06, 2.03 - i * 0.02), METAL)
    m.caja((0.3, 0.3, 0.18), (-0.5, 1.64, 1.25), color("5f6146"), 0.03)
    m.caja((0.3, 0.3, 0.18), (-0.16, 1.64, 1.25), OXIDO, 0.03)
    m.tubo((0.12, 1.6, 1.3), (0.72, 1.6, 1.3), 0.11, 0.11, GABAN, 10)
    return m


def torreta_blindado():
    """Cono chico con el cañón delgado y una lámina de sombra."""
    m = nueva(1.8)
    m.tubo((0, -0.02, 0), (0, 0.06, 0), 0.62, 0.62, METAL, 18)
    m.anillos([(0.05, 0.6, 0.62), (0.16, 0.59, 0.61), (0.44, 0.38, 0.42), (0.5, 0.3, 0.34)], (0, 0, 0), TELA)
    m.caja((0.32, 0.26, 0.24), (0, 0.27, -0.56), TELA_OSCURA, 0.04)
    m.tubo((0, 0.27, -0.6), (0, 0.27, -1.05), 0.075, 0.06, METAL, 12)
    m.tubo((0, 0.27, -1.0), (0, 0.27, -1.9), 0.036, 0.032, METAL, 10)
    m.tubo((0, 0.27, -1.84), (0, 0.27, -2.06), 0.05, 0.062, METAL, 10)
    m.tubo((0.14, 0.24, -0.62), (0.14, 0.24, -1.0), 0.022, 0.022, METAL, 8)
    m.tubo((0.0, 0.49, 0.1), (0.0, 0.54, 0.1), 0.24, 0.22, BANDO, 16)
    m.caja((0.08, 0.12, 0.08), (-0.2, 0.52, -0.14), METAL, 0.015)
    for lado in (-1, 1):
        for z in (-0.36, 0.44):
            m.tubo((0.5 * lado, 0.12, z), (0.54 * lado, 0.98, z), 0.018, 0.018, OXIDO, 6)
    lamina(m, 1.24, 1.1, (0, 1.0, 0.04), OXIDO_CLARO, girar(x=0.05), 11)
    costales(m, -0.32, 0.24, 0.66, 3, 0.32, 1.0, 0.36)
    m.tubo((0.3, 0.4, 0.35), (0.34, 1.75, 0.5), 0.012, 0.005, METAL, 5)
    return m


# --- Transporte: camión de volteo forrado de placas ---

TORRETA_TRANSPORTE = (0, 2.0, -0.1)


def transporte():
    m = nueva(2.3)
    for lado in (-1, 1):
        m.caja((0.14, 0.24, 4.2), (0.42 * lado, 0.66, 0.0), BAJOS)
    # Trompa forrada con pala de empuje.
    m.tramos([(-2.0, corte(0.62, 0.66, 0.5, 0.6, 0.95, 1.24)), (-1.25, corte(0.7, 0.8, 0.6, 0.6, 1.0, 1.46))], TELA_OSCURA, 0.02)
    m.tramos([(-1.32, corte(0.86, 0.98, 0.78, 0.66, 1.16, 1.86)), (-0.85, corte(0.92, 1.04, 0.84, 0.66, 1.2, 2.0))], TELA, 0.02)
    # Pala en V.
    m.pieza([(x, y, z) for x, z in ((-0.98, -1.92), (0, -2.24), (0.98, -1.92)) for y in (0.32, 0.92)] +
            [(x, y, z + 0.06) for x, z in ((-0.98, -1.92), (0, -2.24), (0.98, -1.92)) for y in (0.32, 0.92)],
            [(0, 1, 3, 2), (2, 3, 5, 4), (6, 7, 9, 8), (8, 9, 11, 10), (0, 1, 7, 6), (4, 5, 11, 10), (1, 3, 9, 7), (3, 5, 11, 9), (0, 2, 8, 6), (2, 4, 10, 8)], OXIDO)
    for x in (-0.6, 0.6):
        m.tubo((x, 0.62, -2.06), (x * 0.8, 0.7, -1.7), 0.045, 0.045, METAL, 8)
    # Caja de placas, cada una de otro fierro.
    m.tramos([(-0.86, corte(0.94, 1.1, 0.9, 0.86, 1.3, 1.98)), (2.04, corte(0.94, 1.1, 0.9, 0.86, 1.3, 1.98))], TELA, 0.02)
    tintes = [OXIDO, TELA_CLARA, OXIDO_CLARO, TELA_OSCURA]
    for lado in (-1, 1):
        for i in range(4):
            m.caja((0.03, 0.62 + 0.05 * (i % 2), 0.68), (1.02 * lado, 1.66, -0.46 + i * 0.72), tintes[(i + (lado > 0)) % 4], 0.008, girar(z=0.287 * lado))
            m.caja((0.05, 0.08, 0.26), (1.04 * lado, 1.74, -0.46 + i * 0.72), color("171513"), 0.004, girar(z=0.287 * lado))
            for dz in (-0.28, 0.28):
                m.tubo((1.07 * lado, 1.42, -0.46 + i * 0.72 + dz), (1.1 * lado, 1.42, -0.46 + i * 0.72 + dz), 0.025, 0.02, METAL, 6)
        m.caja((0.03, 0.2, 2.5), (1.08 * lado, 1.14, 0.55), BANDO, 0.008, girar(z=-0.35 * lado))
        guardabarros(m, 1.02 * lado, -1.4, 0.46, 0.34, OXIDO)
        for z in (0.62, 1.62):
            guardabarros(m, 1.02 * lado, z, 0.46, 0.34, OXIDO)
        m.caja((0.5, 0.12, 0.05), (0.4 * lado, 1.72, -1.2), VIDRIO, 0.01, girar(x=0.5))
        m.caja((0.62, 0.05, 0.16), (0.4 * lado, 1.86, -1.26), OXIDO, 0.006, girar(x=-0.1))
        m.tubo((0.46 * lado, 1.1, -2.0), (0.46 * lado, 1.1, -2.03), 0.09, 0.09, FARO, 12)
        m.caja((0.12, 0.1, 0.05), (0.84 * lado, 1.3, 2.06), ROJO)
        m.tubo((0.88 * lado, 2.0, -0.5), (0.88 * lado, 2.2, -0.5), 0.02, 0.02, METAL, 6)
        m.tubo((0.88 * lado, 2.0, 1.9), (0.88 * lado, 2.2, 1.9), 0.02, 0.02, METAL, 6)
        m.tubo((0.88 * lado, 2.2, -0.5), (0.88 * lado, 2.2, 1.9), 0.02, 0.02, METAL, 6)
        # Escape parado.
        m.tubo((0.98 * lado, 1.3, -0.98), (0.98 * lado, 2.4, -0.98), 0.055, 0.055, OXIDO, 10)
    # Puerta de bodega atrás.
    m.caja((1.4, 0.98, 0.06), (0, 1.38, 2.06), OXIDO, 0.015)
    for x in (-0.36, 0.36):
        m.caja((0.62, 0.86, 0.04), (x, 1.38, 2.1), OXIDO_CLARO if x > 0 else TELA, 0.01)
        m.tubo((x * 0.2, 1.0, 2.14), (x * 0.2, 1.76, 2.14), 0.02, 0.02, METAL, 6)
    m.caja((1.2, 0.06, 0.3), (0, 0.66, 2.1), MADERA_OSCURA, 0.01)
    m.caja((1.1, 0.025, 0.5), (0, 1.995, 1.02), BANDO, 0.008)
    # Lo que se sube al techo: costales, cobijas, una silla y tablas.
    costales(m, -0.62, 2.06, 1.5, 4, 0.4, 1.0, 0.38)
    m.tubo((-0.3, 2.1, 0.55), (0.62, 2.1, 0.55), 0.09, 0.09, GABAN, 10)
    for i in range(3):
        m.caja((0.16, 0.04, 1.5), (-0.6 + 0.02 * i, 2.02 + 0.045 * i, 0.72), tono(MADERA, 0.85 + 0.12 * i), 0, girar(y=0.05 * i))
    return m


def torreta_transporte():
    """Tambo cortado a la mitad con una ametralladora."""
    m = nueva(1.6)
    m.tubo((0, -0.02, 0), (0, 0.34, 0.0), 0.4, 0.4, OXIDO, 16)
    m.tubo((0, 0.1, 0.0), (0, 0.14, 0.0), 0.415, 0.415, METAL, 16)
    m.tubo((0, 0.22, 0.0), (0, 0.29, 0.0), 0.412, 0.412, BANDO, 16)
    m.caja((0.7, 0.4, 0.03), (0, 0.46, -0.38), OXIDO_CLARO, 0.008, girar(x=-0.15))
    m.caja((0.16, 0.12, 0.05), (0, 0.38, -0.39), color("171513"))
    m.caja((0.11, 0.14, 0.44), (0, 0.38, -0.2), METAL, 0.015)
    m.tubo((0, 0.38, -0.4), (0, 0.38, -1.05), 0.028, 0.024, METAL, 10)
    m.tubo((0, 0.38, -0.98), (0, 0.38, -1.12), 0.04, 0.044, METAL, 10)
    m.caja((0.14, 0.16, 0.2), (0.16, 0.32, -0.14), color("5f6146"), 0.015)
    miliciano(m, 0, 0.42, 0.16, cabeza=2)
    return m


# --- Tanque viejo: torreta de cazuela, ruedas grandes y un techo de lámina ---

TORRETA_TANQUE = (0, 1.24, -0.1)
RUEDA_TANQUE = 0.38


def oruga(m, lado):
    """Sin faldón: se ven la banda floja y las ruedas."""
    x = 1.06 * lado
    contorno = [(-2.22, 0.66), (-2.05, 0.84), (-1.0, 0.8), (0.0, 0.77), (1.0, 0.8), (1.95, 0.86), (2.24, 0.68), (2.14, 0.42), (1.72, 0.0), (-1.68, 0.0), (-2.14, 0.4)]
    for i, (z, y) in enumerate(contorno):
        z2, y2 = contorno[(i + 1) % len(contorno)]
        largo = math.hypot(z2 - z, y2 - y)
        giro = girar(x=-math.atan2(y2 - y, z2 - z))
        m.caja((0.4, 0.045, largo + 0.03), (x, (y + y2) / 2 + 0.02, (z + z2) / 2), GOMA, 0, giro)
        cuantos = max(int(largo / 0.17), 1)
        for k in range(cuantos):
            t = (k + 0.5) / cuantos
            m.caja((0.44, 0.06, 0.1), (x, y + (y2 - y) * t + 0.02, z + (z2 - z) * t), OXIDO if (i + k) % 5 == 0 else METAL, 0, giro)
    for z, y, r in ((-1.98, 0.6, 0.24), (2.0, 0.6, 0.26)):
        m.tubo((x - 0.15, y, z), (x + 0.15, y, z), r, r, METAL, 14)
        m.tubo((x - 0.17, y, z), (x + 0.17, y, z), r * 0.45, r * 0.45, OXIDO, 10)


def tanque():
    m = nueva(2.4)
    m.caja((1.66, 0.6, 3.9), (0, 0.68, 0.0), BAJOS, 0.03)
    for lado in (-1, 1):
        oruga(m, lado)
        # Salpicadera delgada y torcida, con cajas y tambos encima.
        m.caja((0.52, 0.035, 4.2), (1.06 * lado, 0.98, 0.0), TELA_OSCURA, 0.008, girar(z=0.02 * lado))
        m.caja((0.36, 0.2, 0.7), (1.08 * lado, 1.1, -0.55), OXIDO if lado > 0 else TELA, 0.02)
        m.tubo((1.08 * lado, 1.15, 0.05), (1.08 * lado, 1.15, 0.85), 0.16, 0.16, TELA_CLARA if lado > 0 else OXIDO_CLARO, 14)
        for z in (0.2, 0.7):
            m.tubo((1.08 * lado, 1.15, z - 0.02), (1.08 * lado, 1.15, z + 0.02), 0.17, 0.17, METAL, 14)
        m.caja((0.3, 0.17, 0.5), (1.08 * lado, 1.08, 1.25), MADERA, 0.01)
        m.tubo((0.66 * lado, 1.1, -1.98), (0.66 * lado, 1.1, -2.06), 0.1, 0.1, METAL, 12)
        m.tubo((0.66 * lado, 1.1, -2.06), (0.66 * lado, 1.1, -2.075), 0.085, 0.085, FARO, 12)
        m.caja((0.03, 0.18, 0.9), (1.325 * lado, 0.9, -0.2), BANDO, 0.008)
        # Pedazos de oruga vieja como blindaje en la proa.
        for i in range(3):
            m.caja((0.3, 0.05, 0.16), (0.24 * lado + 0.0, 1.0 + i * 0.085, -2.0 + i * 0.2), METAL, 0.008, girar(x=0.42))
    m.perfil([(-2.24, 0.7), (-2.1, 0.88), (-1.25, 1.2), (1.45, 1.22), (2.15, 1.1), (2.2, 0.62), (-1.9, 0.42)], -0.86, 0.86, TELA, 'x', 0.025)
    # Rompeolas en V.
    for lado in (-1, 1):
        m.caja((0.86, 0.13, 0.025), (0.38 * lado, 1.14, -1.56), OXIDO, 0.004, girar(y=0.35 * lado))
    m.caja((0.42, 0.05, 0.3), (-0.42, 1.22, -1.05), VIDRIO, 0.01)
    for i in range(6):
        m.caja((1.24, 0.03, 0.08), (0, 1.235, 1.02 + i * 0.13), METAL)
    # Tronco para desatascarse y dos tambos parados.
    m.tubo((-0.95, 0.86, 2.36), (0.95, 0.86, 2.36), 0.12, 0.1, MADERA, 12)
    for x in (-0.42, 0.42):
        m.tubo((x - 0.3, 1.22, 2.2), (x + 0.3, 1.22, 2.2), 0.19, 0.19, OXIDO if x > 0 else TELA_CLARA, 14)
        m.tubo((x - 0.02, 1.22, 2.2), (x + 0.02, 1.22, 2.2), 0.2, 0.2, METAL, 14)
    return m


def torreta_tanque():
    m = nueva(2.0)
    m.tubo((0, -0.04, 0), (0, 0.06, 0), 0.84, 0.84, METAL, 20)
    # Cazuela: ancha abajo y redonda arriba.
    m.anillos([(0.05, 0.84, 0.92), (0.16, 0.88, 0.98), (0.32, 0.8, 0.9), (0.46, 0.62, 0.7), (0.55, 0.38, 0.44), (0.58, 0.15, 0.2)], (0, 0, 0.04), TELA)
    m.tubo((0.34, 0.46, 0.16), (0.34, 0.66, 0.16), 0.26, 0.23, TELA_OSCURA, 14)
    m.tubo((0.34, 0.655, 0.16), (0.34, 0.68, 0.16), 0.2, 0.2, BANDO_OSCURO, 14)
    m.tubo((-0.34, 0.46, 0.1), (-0.34, 0.6, 0.1), 0.22, 0.2, TELA_OSCURA, 14)
    m.tubo((-0.34, 0.595, 0.1), (-0.34, 0.615, 0.1), 0.17, 0.17, BANDO, 14)
    m.caja((0.4, 0.32, 0.3), (0, 0.3, -0.9), TELA_OSCURA, 0.07)
    # Cañón pelón, con el tubo grueso en la punta.
    m.tubo((0, 0.31, -0.98), (0, 0.31, -3.1), 0.095, 0.072, TELA, 14)
    m.tubo((0, 0.31, -2.95), (0, 0.31, -3.45), 0.115, 0.115, OXIDO, 14)
    m.tubo((0, 0.31, -3.44), (0, 0.31, -3.455), 0.07, 0.07, color("171513"), 12)
    m.tubo((0, 0.31, -1.7), (0, 0.31, -1.86), 0.115, 0.115, MANTA, 12)
    m.tubo((0.3, 0.5, -0.66), (0.3, 0.5, -0.8), 0.15, 0.17, METAL, 14)
    m.tubo((0.3, 0.5, -0.8), (0.3, 0.5, -0.815), 0.15, 0.15, FARO, 14)
    for lado in (-1, 1):
        # Costales alrededor y postes del techo.
        for i in range(4):
            a = 0.55 + i * 0.42
            m.caja((0.2, 0.15, 0.42), (0.93 * math.sin(a) * lado, 0.3, 0.06 - 1.0 * math.cos(a)), tono(COSTAL, 0.86 + 0.07 * (i % 3)), 0.055,
                   girar(y=(math.pi / 2 - a) * -lado + math.pi / 2, z=0.3 * lado))
        for z in (-0.72, 0.95):
            m.tubo((0.62 * lado, 0.3, z), (0.8 * lado, 1.22, z), 0.022, 0.022, OXIDO, 6)
        m.tubo((0.8 * lado, 1.22, -0.8), (0.8 * lado, 1.22, 1.05), 0.022, 0.022, OXIDO, 6)
        for i in range(5):
            # Cadenas que cuelgan del techo.
            m.caja((0.022, 0.3, 0.022), (0.82 * lado, 1.06, -0.6 + 0.36 * i), METAL)
    lamina(m, 1.72, 0.9, (0, 1.26, -0.33), LAMINA, girar(x=0.04), 13)
    lamina(m, 1.72, 0.92, (0, 1.24, 0.6), OXIDO_CLARO, girar(x=0.02), 13)
    m.caja((1.0, 0.02, 0.5), (0, 1.3, -0.33), BANDO, 0.004)
    m.tubo((-0.5, 0.45, 0.6), (-0.54, 2.0, 0.75), 0.013, 0.005, METAL, 5)
    m.tubo((-0.5, 0.32, 1.0), (0.5, 0.32, 1.0), 0.12, 0.12, GABAN, 12)
    return m


def crear():
    for nombre, casco, torreta, lugar, boca, llanta, extra in (
            ("camioneta", camioneta, ametralladora, (0, 0.92, 0.95), (0, 1.0, -1.38), (0.4, 0.26), None),
            ("antiaereo", camioneta, doble_canon, (0, 0.92, 0.95), (0, 1.55, -1.78), (0.4, 0.26), None),
            ("camion", camion, None, None, None, (0.43, 0.26), carga_de_redilas),
            ("obus", obus, canon_viejo, (0, 1.12, 1.2), boca_obus(), (0.42, 0.26), None),
            ("blindado", blindado, torreta_blindado, TORRETA_BLINDADO, (0, 0.27, -2.06), (0.44, 0.3), None),
            ("transporte", transporte, torreta_transporte, TORRETA_TRANSPORTE, (0, 0.38, -1.12), (0.46, 0.32), None),
            ("tanque", tanque, torreta_tanque, TORRETA_TANQUE, (0, 0.31, -3.45), (RUEDA_TANQUE, 0.28), None)):
        limpiar()
        casco().objeto("casco")
        if torreta:
            nodo = torreta().objeto("torreta", lugar=lugar)
            marca("boca", boca, nodo)
        if extra:
            extra(nueva()).objeto("carga")
        rueda(*llanta, TELA_OSCURA if nombre == "tanque" else CREMA).objeto("rueda")
        exportar("unidades/%s_interior.glb" % nombre, camuflaje=True)
