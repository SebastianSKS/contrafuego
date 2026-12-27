"""Lo que se le compra a un edificio: una pieza de poco más de un metro para cada cosa.

Van a su lado, en las esquinas, y de ellas sale también su retrato."""
import math

from comun import BANDO, BANDO_OSCURO, Malla, color, exportar, girar, limpiar, mover, tono
from edificios import (AVISO, BLOCK, CREMA, GOMA, HUECO, LAMINA, LAMINA_OSCURA, LONA, MADERA, MADERA_OSCURA, METAL,
                       OXIDO, RED, SACO, VIDRIO, bandera, por_lado, saco)

ROJO = color("a5322b")
PARQUE = color("4d5a40")
CINCO = [i * math.tau / 5 for i in range(5)]


def tarima(m, x, z, ancho=1.1, fondo=0.9):
    for i in range(5):
        m.caja((ancho, 0.03, fondo / 6), (x, 0.13, z - fondo / 2 + (i + 0.5) * fondo / 5), tono(MADERA, 0.85 + 0.05 * (i % 3)))
    for d in (-0.42, 0.0, 0.42):
        m.caja((0.09, 0.11, fondo), (x + d * ancho, 0.06, z), MADERA_OSCURA)


def carga(m):
    """Tarima con cajas y dos tambos: aquí descarga el segundo camión."""
    tarima(m, 0, 0.05)
    m.caja((0.5, 0.36, 0.42), (-0.26, 0.33, -0.12), PARQUE, 0.02)
    m.caja((0.5, 0.3, 0.42), (-0.24, 0.66, -0.1), tono(PARQUE, 1.2), 0.02, girar(y=0.12))
    m.caja((0.46, 0.05, 0.05), (-0.26, 0.4, -0.35), AVISO)
    for x, z, t in ((0.3, -0.1, BANDO_OSCURO), (0.28, 0.42, OXIDO)):
        m.tubo((x, 0.15, z), (x, 0.8, z), 0.22, 0.22, t, 12)
        for h in (0.33, 0.58):
            m.tubo((x, h, z), (x, h + 0.03, z), 0.235, 0.235, tono(METAL, 1.3), 12)
    m.caja((0.6, 0.26, 0.34), (-0.25, 0.28, 0.36), MADERA, 0.02)


def antena(m):
    """Mástil con parábola, varillas y su caja de aparatos."""
    m.caja((0.8, 0.1, 0.8), (0, 0.05, 0), BLOCK, 0.02)
    m.tubo((0, 0.1, 0), (0, 3.6, 0), 0.06, 0.035, LAMINA, 8)
    for h in (0.9, 1.6, 2.3):
        m.tubo((0, h, 0), (0, h + 0.05, 0), 0.085, 0.085, METAL, 8)
    for a in (0.5, 2.6, 4.7):
        m.tubo((0.02 * math.cos(a), 2.4, 0.02 * math.sin(a)), (0.62 * math.cos(a), 0.1, 0.62 * math.sin(a)), 0.012, 0.012, METAL, 4)
    for h, largo in ((3.0, 0.7), (3.2, 0.55), (3.4, 0.4)):
        m.tubo((-largo, h, 0), (largo, h, 0), 0.016, 0.016, LAMINA, 5)
    m.marco = mover(0.0, 1.95, -0.14) @ girar(x=0.35)
    for r0, r1, z0, z1 in ((0.05, 0.26, 0.0, -0.05), (0.26, 0.42, -0.05, -0.17)):
        m.tubo((0, 0, z0), (0, 0, z1), r0, r1, CREMA, 14)
    m.tubo((0, 0, -0.1), (0, 0, -0.42), 0.02, 0.03, METAL, 6)
    m.marco = mover(0, 0, 0)
    m.caja((0.42, 0.5, 0.34), (0.28, 0.35, 0.3), LAMINA_OSCURA, 0.02)
    m.caja((0.3, 0.12, 0.02), (0.28, 0.46, 0.12), BANDO)


def muros(m):
    """Gaviones en escuadra con costales encima."""
    for x, z, alto in ((-0.35, 0.35, 1.1), (0.35, 0.35, 1.1), (-0.35, -0.35, 1.1)):
        m.caja((0.68, alto, 0.68), (x, alto / 2, z), tono(SACO, 0.86 + 0.1 * (x + z)), 0.04)
        for i in range(4):
            m.caja((0.7, 0.02, 0.7), (x, 0.24 + i * 0.24, z), tono(SACO, 0.5))
    for x, z, g in ((-0.5, 0.35, 0.0), (0.0, 0.35, 0.0), (0.45, 0.35, 0.0), (-0.35, -0.1, 1.57), (-0.35, -0.5, 1.57)):
        saco(m, (x, 1.1, z), g + 1.57, 0.5)
    saco(m, (0.25, 0.0, -0.3), 0.5)
    saco(m, (0.3, 0.16, -0.25), 0.9)


def reflector(m):
    """Torre de luz con su planta: se trabaja también de noche."""
    m.caja((0.95, 0.5, 0.55), (0, 0.42, 0.15), AVISO, 0.04)
    m.caja((0.6, 0.28, 0.02), (-0.08, 0.42, -0.13), HUECO)
    for i in range(4):
        m.caja((0.56, 0.02, 0.03), (-0.08, 0.33 + i * 0.06, -0.145), METAL)
    for x in (-0.4, 0.4):
        m.tubo((x, 0.16, -0.18), (x, 0.16, 0.48), 0.16, 0.16, GOMA, 10)
    m.tubo((0.3, 0.6, 0.15), (0.3, 2.6, 0.15), 0.045, 0.03, METAL, 6)
    m.caja((1.0, 0.06, 0.06), (0.3, 2.6, 0.15), METAL)
    for x in (-0.05, 0.3, 0.65):
        m.caja((0.28, 0.26, 0.12), (x, 2.72, 0.08), METAL, 0.02, girar(x=0.35))
        m.caja((0.23, 0.2, 0.02), (x, 2.7, 0.01), color("fff2c4"), 0.0, girar(x=0.35))


def blancos(m):
    """Siluetas de tiro con balazos."""
    for x, z, g in ((-0.42, 0.15, 0.15), (0.32, -0.05, -0.2)):
        m.marco = mover(x, 0, z) @ girar(y=g)
        for d in (-0.16, 0.16):
            m.caja((0.05, 0.9, 0.05), (d, 0.45, 0.03), MADERA_OSCURA)
        m.perfil([(-0.27, 0.75), (0.27, 0.75), (0.27, 1.3), (0.12, 1.42), (0.13, 1.68), (-0.13, 1.68), (-0.12, 1.42), (-0.27, 1.3)],
                 -0.02, 0.01, CREMA)
        m.perfil([(-0.2, 0.8), (0.2, 0.8), (0.2, 1.26), (0.07, 1.38), (0.08, 1.62), (-0.08, 1.62), (-0.07, 1.38), (-0.2, 1.26)],
                 -0.03, -0.01, METAL)
        for r, t in ((0.13, CREMA), (0.085, ROJO), (0.035, CREMA)):
            m.tubo((0, 1.08, -0.03), (0, 1.08, -0.035 - (0.13 - r) * 0.1), r, r, t, 12)
        for bx, by in ((0.1, 1.2), (-0.12, 0.95), (0.03, 1.5), (0.15, 1.0)):
            m.tubo((bx, by, -0.02), (bx, by, -0.05), 0.02, 0.02, HUECO, 5)
    m.marco = mover(0, 0, 0)
    for x in (-0.5, 0.0, 0.5):
        saco(m, (x, 0.0, 0.42), 1.57, 0.5)


def chalecos(m):
    """Un perchero con chalecos y cascos."""
    for x in (-0.6, 0.6):
        m.caja((0.07, 1.6, 0.07), (x, 0.8, 0), MADERA_OSCURA)
        m.caja((0.07, 0.07, 0.6), (x, 0.04, 0), MADERA_OSCURA)
    m.caja((1.3, 0.07, 0.09), (0, 1.5, 0), MADERA)
    m.caja((1.3, 0.05, 0.36), (0, 1.62, 0), MADERA)
    for i, x in enumerate((-0.38, 0.0, 0.38)):
        m.caja((0.3, 0.52, 0.16), (x, 1.13, 0), LONA if i != 1 else BANDO_OSCURO, 0.04)
        m.caja((0.24, 0.13, 0.04), (x, 1.02, -0.1), tono(LONA, 0.7), 0.01)
        for d in (-0.1, 0.1):
            m.caja((0.07, 0.16, 0.14), (x + d, 1.42, 0), tono(LONA, 0.6), 0.01)
        m.anillos([(0.0, 0.14, 0.17), (0.08, 0.13, 0.15), (0.14, 0.08, 0.09)], (x, 1.65, 0), PARQUE if i % 2 else LONA)
    m.caja((0.7, 0.3, 0.4), (-0.05, 0.15, 0.0), MADERA, 0.02)


def chapas(m):
    """Placas de acero recargadas, tanques de gas y soplete."""
    m.caja((0.08, 1.1, 1.0), (0.42, 0.55, 0.0), MADERA_OSCURA)
    for i, t in enumerate((LAMINA_OSCURA, OXIDO, LAMINA)):
        m.caja((0.05, 1.05 - i * 0.12, 0.9 - i * 0.1), (0.32 - i * 0.1, 0.52 - i * 0.05, -0.02 + i * 0.03), t, 0.0, girar(z=-0.12 - 0.05 * i))
    for z, t in ((-0.3, ROJO), (0.0, color("3f6b8a"))):
        m.tubo((-0.35, 0.05, z), (-0.35, 0.95, z), 0.12, 0.12, t, 10)
        m.tubo((-0.35, 0.95, z), (-0.35, 1.08, z), 0.12, 0.05, t, 10)
        m.tubo((-0.35, 1.08, z), (-0.35, 1.18, z), 0.03, 0.03, AVISO, 6)
    m.caja((0.5, 0.04, 0.4), (-0.3, 0.06, 0.42), LAMINA_OSCURA)
    m.caja((0.36, 0.05, 0.3), (-0.3, 0.1, 0.42), LAMINA, 0.0, girar(y=0.3))


def grua(m):
    """Pluma de taller con cadena y un motor colgado."""
    m.caja((1.1, 0.1, 0.12), (0, 0.08, 0.42), AVISO, 0.02)
    for x in (-0.48, 0.48):
        m.caja((0.1, 0.1, 1.1), (x, 0.08, 0.0), AVISO, 0.02)
    m.caja((0.14, 1.9, 0.14), (0, 1.0, 0.4), AVISO, 0.02)
    m.caja((0.12, 0.12, 1.3), (0, 1.98, -0.1), AVISO, 0.02, girar(x=0.12))
    m.tubo((0, 0.9, 0.36), (0, 1.9, -0.12), 0.05, 0.035, LAMINA, 8)
    m.tubo((0, 1.95, -0.66), (0, 1.1, -0.66), 0.015, 0.015, METAL, 5)
    m.caja((0.44, 0.34, 0.5), (0, 0.9, -0.62), LAMINA_OSCURA, 0.04)
    m.caja((0.3, 0.16, 0.4), (0, 1.1, -0.62), OXIDO, 0.03)
    for z in (-0.78, -0.62, -0.46):
        m.tubo((-0.32, 0.9, z), (0.32, 0.9, z), 0.04, 0.04, METAL, 6)


def quirofano(m):
    """Tienda blanca con cruz y su planta de oxígeno."""
    ancho, alto = 0.72, 0.95
    m.perfil([(-ancho, 0.02), (ancho, 0.02), (ancho, alto), (0, alto + 0.5), (-ancho, alto)], -0.55, 0.6, CREMA, 'z', 0.02)
    m.perfil([(-ancho - 0.06, alto - 0.05), (0, alto + 0.5), (ancho + 0.06, alto - 0.05), (ancho + 0.06, alto + 0.02), (0, alto + 0.57), (-ancho - 0.06, alto + 0.02)],
             -0.6, 0.65, tono(CREMA, 0.86))
    m.caja((0.5, 0.85, 0.02), (0.0, 0.44, -0.56), HUECO)
    m.caja((0.12, 0.85, 0.03), (0.24, 0.44, -0.57), tono(CREMA, 0.8))
    m.caja((0.1, 0.34, 0.03), (0, 1.1, -0.57), ROJO)
    m.caja((0.34, 0.1, 0.03), (0, 1.1, -0.57), ROJO)
    for x in (-0.86, 0.86):
        m.tubo((x, 0.02, -0.4), (x, 0.6, -0.4), 0.08, 0.08, color("4f7f6a"), 8)


def camillas(m):
    """Camillas listas y una bandera de sanidad."""
    for i in range(3):
        y = 0.16 + i * 0.26
        for x in (-0.24, 0.24):
            m.tubo((x, y, -0.8), (x, y, 0.8), 0.025, 0.025, MADERA_OSCURA, 6)
        m.caja((0.46, 0.03, 1.25), (0, y, 0), LONA if i % 2 else tono(CREMA, 0.9))
        for z in (-0.55, 0.55):
            for x in (-0.24, 0.24):
                m.caja((0.04, 0.24, 0.04), (x, y - 0.12, z), METAL)
    m.caja((0.4, 0.14, 0.3), (0, 0.78, 0.3), CREMA, 0.03)
    m.caja((0.36, 0.3, 0.24), (0.5, 0.15, -0.3), CREMA, 0.02)
    for t in ((0.06, 0.18, 0.02), (0.18, 0.06, 0.02)):
        m.caja(t, (0.5, 0.17, -0.43), ROJO)
    m.tubo((-0.5, 0, 0.4), (-0.5, 2.1, 0.4), 0.03, 0.025, METAL, 6)
    m.caja((0.7, 0.5, 0.02), (-0.13, 1.82, 0.4), CREMA)
    for t in ((0.12, 0.38, 0.04), (0.38, 0.12, 0.04)):
        m.caja(t, (-0.13, 1.82, 0.4), ROJO)


def arma_pesada(m, y):
    """Ametralladora de tripié con escudo, apuntando a -Z."""
    for a in (0.6, 2.54, 4.71):
        m.tubo((0, y + 0.5, 0), (0.45 * math.cos(a), y, 0.45 * math.sin(a)), 0.03, 0.025, METAL, 6)
    m.caja((0.13, 0.16, 0.6), (0, y + 0.58, 0.05), METAL, 0.02)
    m.tubo((0, y + 0.6, -0.25), (0, y + 0.6, -1.0), 0.035, 0.028, tono(METAL, 0.8), 8)
    m.tubo((0, y + 0.6, -1.0), (0, y + 0.6, -1.1), 0.045, 0.045, METAL, 8)
    m.caja((0.6, 0.5, 0.03), (0, y + 0.68, -0.24), LONA, 0.02, girar(x=-0.12))
    m.caja((0.2, 0.18, 0.28), (0.2, y + 0.5, 0.05), PARQUE, 0.01)


def nido(m):
    """Media luna de costales con ametralladora pesada."""
    for fila in range(4):
        cuantos = 7 if fila % 2 else 6
        for i in range(cuantos):
            a = math.pi * (1.08 + 0.84 * (i + 0.5) / cuantos)
            if fila == 3 and abs(i - 3) < 1:
                continue
            saco(m, (0.78 * math.cos(a), fila * 0.155, 0.78 * math.sin(a)), -a, 0.46)
    m.caja((0.9, 0.05, 0.6), (0, 0.03, 0.15), MADERA)
    arma_pesada(m, 0.1)
    m.caja((0.36, 0.2, 0.22), (-0.45, 0.12, 0.45), PARQUE, 0.01)


def telescopio(m):
    """El anteojo de tijera del observador, con su mapa."""
    for a in (0.5, 2.6, 4.7):
        m.tubo((0, 1.0, 0), (0.42 * math.cos(a), 0, 0.42 * math.sin(a)), 0.03, 0.02, MADERA_OSCURA, 6)
    m.caja((0.16, 0.12, 0.14), (0, 1.02, 0), METAL, 0.02)
    for x in (-1, 1):
        m.tubo((0.04 * x, 1.05, 0), (0.2 * x, 1.62, 0), 0.05, 0.05, LONA, 8)
        m.tubo((0.2 * x, 1.6, 0.03), (0.2 * x, 1.6, -0.14), 0.06, 0.07, METAL, 8)
        m.tubo((0.2 * x, 1.6, -0.14), (0.2 * x, 1.6, -0.15), 0.055, 0.055, VIDRIO, 8)
        m.tubo((0.05 * x, 1.08, 0.05), (0.05 * x, 1.08, 0.2), 0.035, 0.03, METAL, 8)
    m.caja((0.55, 0.32, 0.4), (0.5, 0.16, 0.35), MADERA, 0.02)
    m.caja((0.44, 0.01, 0.32), (0.5, 0.33, 0.35), CREMA, 0.0, girar(y=0.2))
    m.caja((0.3, 0.34, 0.16), (-0.45, 0.17, 0.35), PARQUE, 0.02)
    m.tubo((-0.36, 0.34, 0.35), (-0.36, 1.3, 0.35), 0.01, 0.006, METAL, 4)


def mortero(m):
    """Un mortero en su foso, con las granadas a la mano."""
    por = 8
    for i in range(por):
        a = i * math.tau / por
        saco(m, (0.72 * math.cos(a), 0, 0.72 * math.sin(a)), -a, 0.5)
        if i % 4 != 1:
            saco(m, (0.72 * math.cos(a + 0.35), 0.16, 0.72 * math.sin(a + 0.35)), -a - 0.35, 0.5)
    m.tubo((0, 0.02, 0.2), (0, 0.07, 0.2), 0.24, 0.22, METAL, 12)
    m.tubo((0, 0.1, 0.2), (0, 1.2, -0.3), 0.075, 0.07, tono(LONA, 0.7), 10)
    for x in (-0.24, 0.24):
        m.tubo((0, 0.85, -0.17), (x, 0.02, -0.42), 0.02, 0.018, METAL, 5)
    for i in range(3):
        x = -0.42 + i * 0.13
        m.tubo((x, 0.0, 0.3), (x, 0.24, 0.3), 0.045, 0.045, PARQUE, 8)
        m.tubo((x, 0.24, 0.3), (x, 0.36, 0.3), 0.045, 0.01, AVISO, 8)


def botiquin(m):
    """Mesa con botiquín, sueros y un biombo con cruz."""
    m.caja((0.9, 0.05, 0.5), (0, 0.7, 0), MADERA)
    for x in (-0.4, 0.4):
        for z in (-0.2, 0.2):
            m.caja((0.05, 0.7, 0.05), (x, 0.35, z), MADERA_OSCURA)
    m.caja((0.4, 0.28, 0.26), (-0.18, 0.87, -0.05), CREMA, 0.02)
    for t in ((0.06, 0.18, 0.02), (0.18, 0.06, 0.02)):
        m.caja(t, (-0.18, 0.87, -0.19), ROJO)
    for x in (0.12, 0.22, 0.32):
        m.tubo((x, 0.73, -0.08), (x, 0.9, -0.08), 0.035, 0.035, color("8fb6b0"), 8)
    m.caja((1.1, 1.0, 0.03), (0, 1.15, 0.36), tono(CREMA, 0.92))
    for x in (-0.56, 0.56):
        m.tubo((x, 0, 0.36), (x, 1.72, 0.36), 0.025, 0.025, METAL, 6)
    for t in ((0.14, 0.46, 0.04), (0.46, 0.14, 0.04)):
        m.caja(t, (0.1, 1.35, 0.34), ROJO)


def pesada(m):
    m.caja((1.0, 0.06, 0.9), (0, 0.03, 0.05), MADERA_OSCURA)
    arma_pesada(m, 0.06)
    for x in (-0.42, 0.42):
        saco(m, (x, 0.0, -0.5), 1.57, 0.5)
        saco(m, (x, 0.16, -0.5), 1.57, 0.5)
    m.caja((0.36, 0.2, 0.22), (-0.4, 0.16, 0.3), PARQUE, 0.01)


def mira(m):
    """Fusil de precisión en su bípode, sobre costales."""
    for x in (-0.3, 0.22):
        saco(m, (x, 0.0, -0.05), 1.57, 0.5)
    saco(m, (-0.04, 0.16, -0.05), 1.57, 0.5)
    m.marco = mover(0, 0.52, 0)
    m.caja((0.07, 0.12, 0.55), (0, 0, 0.42), MADERA_OSCURA, 0.02)
    m.caja((0.06, 0.09, 0.5), (0, 0.02, 0.0), METAL, 0.01)
    m.tubo((0, 0.03, -0.2), (0, 0.03, -1.0), 0.022, 0.018, METAL, 8)
    m.tubo((0, 0.03, -1.0), (0, 0.03, -1.12), 0.035, 0.035, METAL, 8)
    m.tubo((0, 0.14, 0.18), (0, 0.14, -0.2), 0.035, 0.045, tono(METAL, 0.7), 8)
    for x in (-0.14, 0.14):
        m.tubo((0, 0, -0.35), (x, -0.2, -0.38), 0.012, 0.012, METAL, 5)
    m.marco = mover(0, 0, 0)


PIEZAS = {"carga": carga, "antena": antena, "muros": muros, "reflector": reflector, "blancos": blancos, "chalecos": chalecos,
          "chapas": chapas, "grua": grua, "quirofano": quirofano, "camillas": camillas, "nido": nido,
          "telescopio": telescopio, "mortero": mortero, "botiquin": botiquin, "pesada": pesada, "mira": mira}


def torre():
    """Atalaya de palos y lámina, con escalera. Dos por dos metros abajo."""
    limpiar()
    b, a = Malla(), Malla()
    for x in (-1, 1):
        for z in (-1, 1):
            b.tubo((x * 0.95, 0, z * 0.95), (x * 0.72, 4.4, z * 0.72), 0.09, 0.075, MADERA_OSCURA, 6)
            saco(b, (x * 0.95, 0, z * 1.15), 1.57, 0.5)
    for k in range(3):
        y0, y1 = 0.3 + k * 1.35, 1.55 + k * 1.35
        for lado in range(4):
            b.marco = girar(y=lado * math.pi / 2)
            r0, r1 = 0.95 - 0.23 * y0 / 4.4, 0.95 - 0.23 * y1 / 4.4
            if k % 2:
                r0, r1 = -r0, -r1
            b.tubo((-r0, y0, -abs(r0)), (r1, y1, -abs(r1)), 0.035, 0.035, MADERA, 5)
            b.tubo((-abs(r1), y1, -abs(r1)), (abs(r1), y1, -abs(r1)), 0.04, 0.04, MADERA_OSCURA, 5)
    b.marco = mover(0, 0, 0)
    # Escalera por fuera.
    for x in (-0.2, 0.2):
        b.tubo((x, 0, 1.35), (x, 4.5, 0.86), 0.03, 0.03, MADERA, 5)
    for i in range(12):
        f = (i + 1) / 13.0
        b.tubo((-0.22, 4.5 * f, 1.35 - 0.49 * f), (0.22, 4.5 * f, 1.35 - 0.49 * f), 0.022, 0.022, MADERA_OSCURA, 5)
    a.caja((2.1, 0.1, 2.1), (0, 4.45, 0), MADERA, 0.02)

    def baranda(ancho, lado):
        if lado == 0:
            a.caja((0.6, 0.75, 0.05), (-0.7, 4.88, -0.05), LAMINA_OSCURA)
            a.caja((0.6, 0.75, 0.05), (0.7, 4.88, -0.05), LAMINA_OSCURA)
        else:
            for i in range(7):
                a.caja((0.27, 0.78, 0.05), (-0.86 + i * 0.287, 4.9, -0.05), tono(LAMINA if i % 3 else OXIDO, 0.85 + 0.04 * i))
        if lado == 2:
            a.caja((1.1, 0.42, 0.03), (0, 4.9, 0.0), BANDO)

    por_lado(a, (2.1, 2.1), baranda)
    for x in (-0.95, 0.95):
        for z in (-0.95, 0.95):
            a.tubo((x, 4.5, z), (x, 6.35, z), 0.045, 0.045, MADERA_OSCURA, 6)
    a.caja((2.5, 0.06, 2.5), (0, 6.42, 0), LAMINA_OSCURA, 0.0, girar(x=0.08))
    for i in range(8):
        a.caja((0.05, 0.05, 2.5), (-1.1 + i * 0.315, 6.47, 0), LAMINA, 0.0, girar(x=0.08))
    # El vigía y su reflector.
    a.caja((0.36, 0.5, 0.24), (0.25, 5.0, -0.3), LONA, 0.05)
    a.anillos([(0.0, 0.1, 0.11), (0.14, 0.12, 0.13), (0.24, 0.07, 0.08)], (0.25, 5.27, -0.3), PARQUE)
    a.caja((0.2, 0.08, 0.16), (0.25, 5.33, -0.46), METAL, 0.01)
    a.tubo((-0.55, 5.25, -0.95), (-0.55, 5.5, -0.95), 0.03, 0.03, METAL, 6)
    a.tubo((-0.55, 5.55, -0.85), (-0.55, 5.52, -1.15), 0.12, 0.17, METAL, 10)
    a.tubo((-0.55, 5.52, -1.15), (-0.55, 5.52, -1.16), 0.15, 0.15, color("fff2c4"), 10)
    bandera(a, 1.0, 6.4, 1.0, 1.5)
    b.sombra = (0.0, 1.4, 0.72)
    b.objeto("base")
    a.objeto("alto")
    exportar("edificios/torre.glb")


def crear():
    limpiar()
    for nombre, dibujar in PIEZAS.items():
        m = Malla()
        dibujar(m)
        m.sombra = (0.0, 0.7, 0.75)
        m.objeto(nombre)
    exportar("edificios/mejoras.glb")
    torre()
