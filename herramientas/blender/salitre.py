"""Piezas de Villa Salitre: la mina de sal, el tren y la bodega de vino.

Van en el mismo archivo que el resto del entorno. Lo largo va sobre X.
"""
import math
import random

from comun import Malla, color, girar, tono

ACERO = color("6d7377")
OXIDO = color("7d4a30")
OSCURO = color("2a2d2e")
CONCRETO = color("8c887d")
SAL = color("d8d4c8")
MADERA = color("6b5238")
BALASTO = color("76706a")
VERDE = color("55693a")
UVA = color("4c2f4f")
INOXIDABLE = color("a9afb0")
TOLVA = color("8a4433")
VAGON = color("46604f")


def castillete():
    """La torre de la mina: 8 x 8 m en el suelo, 17 de alto, con dos poleas."""
    m = Malla()
    m.sombra = (0.0, 2.5, 0.7)
    for x in (-3.5, 3.5):
        for z in (-3.5, 3.5):
            m.caja((1.0, 0.7, 1.0), (x, 0.3, z), CONCRETO, 0.05)
            m.tubo((x, 0.5, z), (x * 0.36, 14.0, z * 0.36), 0.24, 0.18, ACERO, 6)
    for i, y in enumerate((3.2, 6.2, 9.2, 12.0)):
        a, b = 3.5 * (1 - 0.64 * (y - 0.5) / 13.5), 3.5 * (1 - 0.64 * (y - 3.0) / 13.5)
        for s in (-1, 1):
            m.tubo((-a, y, a * s), (a, y, a * s), 0.1, 0.1, ACERO, 5)
            m.tubo((a * s, y, -a), (a * s, y, a), 0.1, 0.1, ACERO, 5)
            m.tubo((-b, y - 2.5, b * s), (a, y, a * s), 0.06, 0.06, OXIDO, 5)
            m.tubo((a * s, y, -a), (b * s, y - 2.5, b), 0.06, 0.06, OXIDO, 5)
    m.caja((3.9, 0.25, 3.9), (0, 14.0, 0), OXIDO)
    for z in (-0.7, 0.7):
        for i in range(16):
            a, b = i * math.tau / 16, (i + 1) * math.tau / 16
            m.tubo((1.5 * math.cos(a), 15.9 + 1.5 * math.sin(a), z), (1.5 * math.cos(b), 15.9 + 1.5 * math.sin(b), z), 0.1, 0.1, OSCURO, 5)
            if i % 4 == 0:
                m.tubo((0, 15.9, z), (1.5 * math.cos(a), 15.9 + 1.5 * math.sin(a), z), 0.06, 0.06, ACERO, 5)
        m.tubo((-1.5, 15.9, z), (-1.5, 3.0, z * 0.5), 0.03, 0.03, OSCURO, 4)
    for z in (-1.3, 1.3):
        m.perfil([(-0.9, 14.1), (0.9, 14.1), (0.15, 16.1), (-0.15, 16.1)], z - 0.08, z + 0.08, ACERO)
    # La caseta por donde baja la jaula.
    m.caja((4.4, 3.4, 4.4), (0, 1.9, 0), tono(TOLVA, 0.9), 0.04)
    m.caja((4.8, 0.18, 4.8), (0, 3.7, 0), OXIDO)
    m.caja((2.0, 2.5, 0.1), (0, 1.45, 2.22), OSCURO)
    m.objeto("castillete")


def monton_sal():
    """Un cerro de sal de 9 m, comido de un lado por el cargador."""
    azar = random.Random(12)
    m = Malla()
    lados, niveles = 18, 5
    puntos = []
    for k in range(niveles):
        t = k / float(niveles)
        for i in range(lados):
            a = i * math.tau / lados
            r = 4.4 * (1 - t) ** 0.85 * azar.uniform(0.92, 1.03)
            if 0.6 < a < 1.9:
                r *= 0.72 + 0.1 * t
            puntos.append((r * math.cos(a), 3.6 * t + (azar.uniform(-0.1, 0.1) if k else -0.05), r * math.sin(a)))
    puntos.append((0.1, 3.75, -0.1))
    for k in range(niveles):
        for i in range(lados):
            j = (i + 1) % lados
            tinte = tono(SAL, azar.uniform(0.9, 1.04))
            if k == niveles - 1:
                m.pieza([puntos[k * lados + i], puntos[k * lados + j], puntos[-1]], [[2, 1, 0]], tinte)
            else:
                m.pieza([puntos[k * lados + i], puntos[k * lados + j], puntos[(k + 1) * lados + j], puntos[(k + 1) * lados + i]],
                        [[3, 2, 1, 0]], tinte)
    m.objeto("monton_sal")


def via():
    """Seis metros de vía. No estorba: se camina por encima."""
    m = Malla()
    m.caja((6.02, 0.1, 2.9), (0, 0.03, 0), BALASTO)
    for i in range(8):
        m.caja((0.24, 0.1, 2.3), (-2.62 + i * 0.75, 0.1, 0), tono(MADERA, 0.8 + 0.1 * (i % 3)))
    for z in (-0.72, 0.72):
        m.caja((6.02, 0.13, 0.08), (0, 0.2, z), OXIDO)
        m.caja((6.02, 0.02, 0.05), (0, 0.27, z), INOXIDABLE)
    m.objeto("via")


def _rodado(m):
    m.caja((9.4, 0.22, 1.9), (0, 0.98, 0), OSCURO)
    for x in (-3.4, 3.4):
        for d in (-0.75, 0.75):
            for z in (-0.72, 0.72):
                m.tubo((x + d, 0.68, z - 0.07), (x + d, 0.68, z + 0.07), 0.42, 0.42, ACERO, 12)
        m.caja((2.2, 0.35, 1.8), (x, 0.7, 0), OSCURO)
    for x in (-4.95, 4.95):
        m.tubo((x - 0.2, 0.95, 0), (x + 0.2, 0.95, 0), 0.14, 0.14, ACERO, 6)


def vagones():
    """De 10 x 3 m: uno cerrado y una tolva con sal."""
    m = Malla()
    m.sombra = (0.0, 0.9, 0.7)
    _rodado(m)
    m.caja((9.3, 2.5, 2.7), (0, 2.34, 0), VAGON, 0.05)
    m.perfil([(-1.4, 3.58), (1.4, 3.58), (0.9, 3.95), (-0.9, 3.95)], -4.7, 4.7, tono(VAGON, 0.75), 'x')
    for z in (-1.37, 1.37):
        for i in range(8):
            m.caja((0.1, 2.4, 0.08), (-4.4 + i * 1.257, 2.34, z), tono(VAGON, 0.82))
        m.caja((2.0, 2.2, 0.1), (0.4, 2.28, z * 1.03), tono(VAGON, 1.25))
        m.caja((0.1, 1.9, 0.1), (1.2, 2.28, z * 1.06), OXIDO)
        m.caja((1.1, 0.5, 0.05), (-2.9, 1.7, z * 1.02), OXIDO)
    m.objeto("vagon_caja")
    m = Malla()
    m.sombra = (0.0, 0.9, 0.7)
    _rodado(m)
    m.perfil([(-0.7, 1.05), (0.7, 1.05), (1.4, 2.0), (1.4, 3.2), (-1.4, 3.2), (-1.4, 2.0)], -4.5, 4.5, TOLVA, 'x')
    m.perfil([(-1.25, 3.18), (1.25, 3.18), (0.4, 3.7), (-0.4, 3.7)], -4.3, 4.3, SAL, 'x')
    for z in (-1.42, 1.42):
        for i in range(7):
            m.caja((0.1, 1.25, 0.1), (-4.3 + i * 1.433, 2.6, z), tono(TOLVA, 0.8))
        m.caja((9.1, 0.12, 0.14), (0, 3.2, z), tono(TOLVA, 0.7))
    m.objeto("vagon_tolva")


def tanque_vino():
    """Tanque de acero inoxidable de 4 m, con patas y escalera."""
    m = Malla()
    m.sombra = (0.0, 1.4, 0.72)
    m.tubo((0, 0, 0), (0, 0.35, 0), 1.95, 1.95, CONCRETO, 18)
    m.tubo((0, 0.35, 0), (0, 5.6, 0), 1.75, 1.75, INOXIDABLE, 18)
    m.tubo((0, 5.6, 0), (0, 6.2, 0), 1.75, 0.35, tono(INOXIDABLE, 0.85), 18)
    for y in (0.5, 2.2, 3.9, 5.5):
        m.tubo((0, y, 0), (0, y + 0.1, 0), 1.8, 1.8, ACERO, 18)
    m.tubo((0, 6.1, 0), (0, 6.5, 0), 0.3, 0.3, OSCURO, 8)
    for z in (-0.25, 0.25):
        m.tubo((1.9, 0.3, z), (1.9, 6.0, z), 0.04, 0.04, OXIDO, 5)
    for i in range(14):
        m.tubo((1.9, 0.6 + i * 0.4, -0.25), (1.9, 0.6 + i * 0.4, 0.25), 0.03, 0.03, OXIDO, 4)
    m.objeto("tanque_vino")


def barricas():
    """Una estiba de 4 x 2 m: tres abajo y dos arriba, por dos filas."""
    m = Malla()
    m.sombra = (0.0, 0.5, 0.75)
    for z in (-0.5, 0.5):
        for x, y in ((-1.25, 0.55), (0, 0.55), (1.25, 0.55), (-0.62, 1.5), (0.62, 1.5)):
            tinte = tono(MADERA, 1.15 if (x + z) > 0 else 1.0)
            m.tubo((x, y, z - 0.45), (x, y, z), 0.42, 0.54, tinte, 12)
            m.tubo((x, y, z), (x, y, z + 0.45), 0.54, 0.42, tinte, 12)
            for d in (-0.28, 0.28):
                m.tubo((x, y, z + d - 0.03), (x, y, z + d + 0.03), 0.51, 0.51, ACERO, 12)
    m.caja((3.8, 0.12, 1.9), (0, 0.04, 0), tono(MADERA, 0.6))
    m.objeto("barricas")


def vid():
    """Seis metros de hilera de vid. No estorba: se pasa entre las hojas."""
    azar = random.Random(5)
    m = Malla()
    for x in (-2.9, 0.0, 2.9):
        m.tubo((x, 0, 0), (x, 1.45, 0), 0.05, 0.04, MADERA, 5)
    for y in (0.75, 1.3):
        m.tubo((-3, y, 0), (3, y, 0), 0.012, 0.012, ACERO, 4)
    for i in range(6):
        x = -2.5 + i
        m.tubo((x, 0, 0), (x + 0.1, 0.7, 0), 0.06, 0.04, tono(MADERA, 0.8), 5)
        for _ in range(4):
            seca = azar.random() < 0.3
            m.anillos([(-0.2, 0.12, 0.1), (0.0, 0.33, 0.26), (0.2, 0.14, 0.12)],
                      (x + azar.uniform(-0.45, 0.45), azar.uniform(0.75, 1.3), azar.uniform(-0.14, 0.14)),
                      color("8a7a42") if seca else tono(VERDE, azar.uniform(0.8, 1.2)))
        if i % 2 == 0:
            m.anillos([(-0.18, 0.03, 0.03), (0, 0.09, 0.09), (0.1, 0.05, 0.05)], (x + 0.2, 0.62, 0.2), UVA)
    m.objeto("vid")


def fuente():
    """La de la plaza: 7 m, seca y con un costado reventado."""
    m = Malla()
    m.sombra = (0.0, 0.4, 0.75)
    lados = 16
    for i in range(lados):
        if i in (2, 3):
            continue
        a = (i + 0.5) * math.tau / lados
        m.caja((0.4, 0.75, 1.32), (3.2 * math.cos(a), 0.36, 3.2 * math.sin(a)), tono(CONCRETO, 1.1), 0.04, girar(y=-a))
        m.caja((0.6, 0.1, 1.4), (3.2 * math.cos(a), 0.77, 3.2 * math.sin(a)), tono(CONCRETO, 1.3), 0.02, girar(y=-a))
    m.tubo((0, 0.0, 0), (0, 0.12, 0), 3.05, 3.05, color("4f6a68"), lados)
    m.tubo((0, 0.1, 0), (0, 1.5, 0), 0.55, 0.35, tono(CONCRETO, 1.15), 10)
    m.tubo((0, 1.5, 0), (0, 1.8, 0), 0.4, 1.35, tono(CONCRETO, 1.25), 14)
    m.tubo((0, 1.8, 0), (0, 2.7, 0), 0.25, 0.18, tono(CONCRETO, 1.15), 10)
    m.tubo((0, 2.7, 0), (0, 2.9, 0), 0.2, 0.65, tono(CONCRETO, 1.25), 12)
    azar = random.Random(8)
    for _ in range(9):
        a, r, t = azar.uniform(0.5, 1.5), azar.uniform(2.8, 4.2), azar.uniform(0.2, 0.5)
        m.caja((t, t * 0.7, t), (r * math.cos(a), t * 0.3, r * math.sin(a)), tono(CONCRETO, azar.uniform(0.9, 1.2)), 0.03,
               girar(y=azar.uniform(0, 3)))
    m.objeto("fuente")


def banca():
    """De fierro, como las de plaza. No estorba."""
    m = Malla()
    for x in (-0.75, 0.75):
        m.caja((0.07, 0.45, 0.5), (x, 0.22, 0), OSCURO)
        m.caja((0.07, 0.55, 0.07), (x, 0.7, -0.27), OSCURO)
    for z in (-0.18, 0.0, 0.18):
        m.caja((1.7, 0.05, 0.14), (0, 0.46, z), color("4e6b58"))
    for y in (0.68, 0.88):
        m.caja((1.7, 0.13, 0.04), (0, y, -0.24), color("4e6b58"))
    m.objeto("banca")


def crear():
    fuente()
    banca()
    castillete()
    monton_sal()
    via()
    vagones()
    tanque_vino()
    barricas()
    vid()
