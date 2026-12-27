"""Huellas de la gente que vivía aquí: lo que dejaron al irse.

Van en el mismo archivo que el resto del entorno. El frente mira hacia +Z.
"""
import math
import random

from comun import Malla, color, girar, mover, tono
from marcas import CHUSCAS, HOJA, escala, dibujo

ACERO = color("6d7377")
OXIDO = color("7d4a30")
OSCURO = color("2a2d2e")
VIDRIO = color("22323a")
CONCRETO = color("8c887d")
MADERA = color("7d6647")
BLANCO = color("ebe6d8")
ROJO = color("b23a2e")
AZUL = color("3d6f94")
AMARILLO = color("dcae3a")
VERDE = color("4f8a5c")
ROSA = color("d2708c")
PASTEL = (ROJO, AZUL, AMARILLO, VERDE, ROSA, BLANCO)


def _silla(m, x, z, giro, tinte, tirada=False):
    m.marco = mover(x, 0.22 if tirada else 0, z) @ girar(y=giro) @ (girar(x=-1.5) if tirada else mover(0, 0, 0))
    m.caja((0.42, 0.05, 0.42), (0, 0.45, 0), tinte)
    m.caja((0.42, 0.42, 0.05), (0, 0.72, -0.2), tinte)
    for a in (-0.18, 0.18):
        for b in (-0.18, 0.18):
            m.caja((0.04, 0.45, 0.04), (a, 0.22, b), tinte)
    m.marco = mover(0, 0, 0)


def _mesa(m, x, z, tinte):
    m.caja((0.85, 0.05, 0.85), (x, 0.74, z), tinte)
    for a in (-0.36, 0.36):
        for b in (-0.36, 0.36):
            m.caja((0.05, 0.74, 0.05), (x + a, 0.37, z + b), tono(tinte, 0.8))


def puesto_tacos():
    """El carrito, de 3 x 2 m, con su toldo."""
    m = Malla()
    m.sombra = (0.0, 0.9, 0.75)
    m.caja((2.8, 0.8, 1.1), (0, 0.75, -0.3), color("f0dfae"), 0.03)
    m.caja((2.82, 0.25, 1.12), (0, 0.6, -0.3), ROJO)
    m.caja((2.9, 0.06, 1.3), (0, 1.18, -0.25), ACERO)
    for x in (-1.0, 1.0):
        for z in (-0.86, 0.26):
            m.tubo((x, 0.32, z - 0.05), (x, 0.32, z + 0.05), 0.32, 0.32, OSCURO, 12)
    m.tubo((-0.9, 1.2, -0.4), (-0.9, 1.35, -0.4), 0.38, 0.42, OSCURO, 14)
    # El trompo.
    m.tubo((0.85, 1.2, -0.4), (0.85, 2.05, -0.4), 0.03, 0.03, ACERO, 6)
    m.tubo((0.85, 1.32, -0.4), (0.85, 1.9, -0.4), 0.13, 0.26, color("a8502e"), 12)
    m.tubo((0.85, 1.9, -0.4), (0.85, 2.02, -0.4), 0.16, 0.1, AMARILLO, 10)
    for i, c in enumerate((VERDE, ROJO, BLANCO)):
        m.tubo((-0.2 + i * 0.28, 1.2, 0.1), (-0.2 + i * 0.28, 1.36, 0.1), 0.1, 0.12, c, 8)
    for x in (-1.4, 1.4):
        for z in (-0.95, 0.95):
            m.tubo((x, 0, z), (x, 2.5 if z < 0 else 2.25, z), 0.035, 0.035, ACERO, 6)
    for i in range(8):
        m.caja((0.38, 0.05, 2.3), (-1.33 + i * 0.38, 2.42, 0), ROJO if i % 2 else BLANCO, 0, girar(x=0.12))
    # La lona arriba del toldo, por las dos caras, y el menú a un lado del carrito.
    m.caja((2.3, 1.13, 0.05), (0, 3.02, 0.75), OSCURO)
    for giro, z in ((0.0, 0.78), (math.pi, -0.70)):
        m.marco = girar(y=giro)
        m.imagen(HOJA["lona_suspiro"], 2.24, 1.1, (0, 3.02, z))
    m.marco = mover(0, 0, 0)
    m.caja((0.8, 1.06, 0.05), (1.85, 0.62, 0.75), MADERA, 0, girar(x=-0.18))
    m.marco = mover(1.85, 0.62, 0.75) @ girar(x=-0.18)
    m.imagen(HOJA["afiche_suspiro"], 0.74, 0.985, (0, 0, 0.03))
    m.marco = mover(0, 0, 0)
    m.objeto("puesto_tacos")


def mesas():
    """Dos mesas con sus sillas puestas, y una tirada. No estorban."""
    m = Malla()
    for i, (x, z) in enumerate(((-1.2, 0), (1.3, 0.3))):
        _mesa(m, x, z, ROJO if i else BLANCO)
        for k in range(3):
            a = k * math.tau / 4 + i
            _silla(m, x + 0.8 * math.sin(a), z + 0.8 * math.cos(a), a + math.pi, ROJO if i else BLANCO)
        m.tubo((x + 0.1, 0.77, z), (x + 0.1, 0.99, z), 0.05, 0.03, VERDE, 7)
        m.tubo((x - 0.2, 0.77, z + 0.15), (x - 0.2, 0.79, z + 0.15), 0.13, 0.13, AZUL, 10)
    _silla(m, 0.1, 1.5, 2.2, BLANCO, True)
    m.objeto("mesas")


def porteria():
    """De fierro, 3 m, con la red rota. No estorba."""
    m = Malla()
    for x in (-1.5, 1.5):
        m.tubo((x, 0, 0), (x, 2.0, 0), 0.05, 0.05, BLANCO, 7)
        m.tubo((x, 2.0, 0), (x, 0, -1.0), 0.03, 0.03, BLANCO, 5)
    m.tubo((-1.5, 2.0, 0), (1.5, 2.0, 0), 0.05, 0.05, BLANCO, 7)
    for i in range(1, 12):
        x = -1.5 + i * 0.25
        if i not in (7, 8):
            m.tubo((x, 2.0, 0), (x, 0.02, -1.0), 0.01, 0.01, ACERO, 3)
    for i in range(1, 7):
        t = i / 7.0
        m.tubo((-1.5, 2.0 * (1 - t), -t), (0.2 if i in (2, 3, 4) else 1.5, 2.0 * (1 - t), -t), 0.01, 0.01, ACERO, 3)
    m.objeto("porteria")


def cancha():
    """Las rayas de 18 x 10 m, medio borradas."""
    azar = random.Random(4)
    m = Malla()

    def raya(x0, z0, x1, z1):
        partes = max(int(math.hypot(x1 - x0, z1 - z0)), 1)
        for i in range(partes):
            if azar.random() < 0.2:
                continue
            a, b = (i + 0.05) / partes, (i + 0.95) / partes
            ax, az, bx, bz = x0 + (x1 - x0) * a, z0 + (z1 - z0) * a, x0 + (x1 - x0) * b, z0 + (z1 - z0) * b
            m.caja((abs(bx - ax) + 0.12, 0.02, abs(bz - az) + 0.12), ((ax + bx) / 2, 0.02, (az + bz) / 2),
                   tono(BLANCO, azar.uniform(0.75, 1.0)))
    for z in (-5, 5):
        raya(-9, z, 9, z)
    for x in (-9, 0, 9):
        raya(x, -5, x, 5)
    for s in (-1, 1):
        raya(9 * s, -2.5, 6.5 * s, -2.5)
        raya(9 * s, 2.5, 6.5 * s, 2.5)
        raya(6.5 * s, -2.5, 6.5 * s, 2.5)
    for i in range(16):
        a = i * math.tau / 16
        m.caja((0.5, 0.02, 0.1), (1.6 * math.cos(a), 0.02, 1.6 * math.sin(a)), BLANCO, 0, girar(y=math.pi / 2 - a))
    m.anillos([(0, 0.08, 0.08), (0.12, 0.16, 0.16), (0.24, 0.08, 0.08)], (2.6, 0.02, 1.7), BLANCO)
    m.objeto("cancha")


def parada():
    """Parada de camión, de 4 x 2 m: techo, banca y horario que nadie cumple."""
    m = Malla()
    m.sombra = (0.0, 0.8, 0.75)
    m.caja((4.0, 0.12, 1.9), (0, 0.05, 0), CONCRETO)
    for x in (-1.8, 0, 1.8):
        m.caja((0.09, 2.4, 0.09), (x, 1.25, -0.75), AZUL)
    m.caja((4.1, 0.1, 1.9), (0, 2.5, 0), AZUL, 0, girar(x=-0.06))
    for x in (-0.9, 0.9):
        if x < 0:
            m.caja((1.65, 1.3, 0.04), (x, 1.5, -0.75), tono(VIDRIO, 1.8))
    m.caja((3.0, 0.07, 0.4), (-0.2, 0.55, -0.45), MADERA)
    for x in (-1.4, 1.0):
        m.caja((0.07, 0.45, 0.35), (x, 0.3, -0.45), ACERO)
    m.caja((0.7, 1.1, 0.06), (1.35, 1.5, -0.68), BLANCO)
    m.texto("RUTA 13", 0.18, (1.35, 1.9, -0.64), ROJO)
    m.texto("YA MERO", 0.17, (1.35, 1.6, -0.64), AZUL)
    m.texto("LLEGA", 0.17, (1.35, 1.4, -0.64), AZUL)
    m.caja((0.5, 0.32, 0.22), (-0.9, 0.75, -0.42), OXIDO, 0.03)
    m.objeto("parada_camion")


def tianguis():
    """Tres puestos de 3 x 2 m a medio levantar: fruta, ropa y cacharros."""
    for n, lona in enumerate((ROSA, AZUL, AMARILLO), 1):
        azar = random.Random(30 + n)
        m = Malla()
        m.sombra = (0.0, 0.9, 0.75)
        for x in (-1.45, 1.45):
            for z in (-0.95, 0.95):
                m.tubo((x, 0, z), (x, 2.3 + (0.25 if z < 0 else 0), z), 0.03, 0.03, ACERO, 5)
        # La lona cuelga de un lado: se fueron con prisa.
        m.perfil([(-1.15, 2.62), (0.0, 2.38), (1.1, 2.3), (1.1, 2.26), (0.0, 2.34), (-1.15, 2.58)], -1.6, 0.6, lona, 'x')
        m.perfil([(-1.15, 2.62), (0.0, 2.3), (0.9, 1.6), (0.9, 1.56), (0.0, 2.26), (-1.15, 2.58)], 0.6, 1.6, tono(lona, 0.88), 'x')
        m.caja((2.7, 0.06, 1.3), (0, 0.8, -0.1), MADERA)
        for x in (-1.2, 1.2):
            m.caja((0.07, 0.8, 1.1), (x, 0.4, -0.1), tono(MADERA, 0.8))
        m.caja((2.72, 0.55, 0.03), (0, 0.52, 0.56), tono(lona, 1.15))
        if n == 1:
            for i in range(4):
                m.caja((0.55, 0.16, 0.8), (-0.95 + i * 0.63, 0.9, -0.1), tono(MADERA, 1.2))
                for _ in range(9):
                    m.anillos([(-0.06, 0.04, 0.04), (0, 0.08, 0.08), (0.06, 0.04, 0.04)],
                              (-0.95 + i * 0.63 + azar.uniform(-0.2, 0.2), 1.02, -0.1 + azar.uniform(-0.32, 0.32)),
                              (color("d9822b"), VERDE, ROJO, AMARILLO)[i])
        elif n == 2:
            m.tubo((-1.4, 1.9, -0.8), (1.4, 1.9, -0.8), 0.02, 0.02, ACERO, 4)
            for i in range(7):
                m.caja((0.32, 0.6, 0.05), (-1.15 + i * 0.38, 1.57, -0.8), PASTEL[i % 6])
            for i in range(6):
                m.caja((0.36, 0.1 + 0.05 * (i % 3), 0.4), (-1.05 + i * 0.42, 0.9, -0.1), PASTEL[(i + 2) % 6])
        else:
            for i in range(9):
                x, z = -1.1 + (i % 5) * 0.52, -0.35 + (i // 5) * 0.5
                m.tubo((x, 0.83, z), (x, 0.95 + 0.06 * (i % 3), z), 0.12, 0.17, (ACERO, OXIDO, AZUL)[i % 3], 9)
        for _ in range(3):
            m.caja((0.4, 0.3, 0.35), (azar.uniform(-1.4, 1.4), 0.14, azar.uniform(0.8, 1.2)), tono(MADERA, 1.25), 0, girar(y=azar.uniform(0, 3)))
        m.objeto("tianguis_%d" % n)


def kiosco():
    """El de la plaza: ocho lados, 6 m, con barandal y techo de lámina."""
    m = Malla()
    m.sombra = (0.0, 1.2, 0.75)
    m.tubo((0, 0, 0), (0, 0.8, 0), 3.1, 3.1, color("b5a58a"), 8)
    m.tubo((0, 0.8, 0), (0, 0.92, 0), 3.2, 3.2, tono(CONCRETO, 1.2), 8)
    esquinas = [(2.8 * math.cos((i + 0.5) * math.tau / 8), 2.8 * math.sin((i + 0.5) * math.tau / 8)) for i in range(8)]
    for i, (x, z) in enumerate(esquinas):
        m.tubo((x, 0.9, z), (x, 3.7, z), 0.08, 0.07, BLANCO, 7)
        x1, z1 = esquinas[(i + 1) % 8]
        m.tubo((x, 3.6, z), (x1, 3.6, z1), 0.07, 0.07, BLANCO, 6)
        if i in (1, 5):
            continue
        for y in (1.15, 1.75):
            m.tubo((x, y, z), (x1, y, z1), 0.035, 0.035, BLANCO, 5)
        for k in range(1, 7):
            t = k / 7.0
            a, b = x + (x1 - x) * t, z + (z1 - z) * t
            m.tubo((a, 1.15, b), (a, 1.75, b), 0.018, 0.018, BLANCO, 4)
    m.tubo((0, 3.65, 0), (0, 4.9, 0), 3.4, 0.9, color("8a3f35"), 8)
    m.tubo((0, 4.9, 0), (0, 5.5, 0), 0.7, 0.55, BLANCO, 8)
    m.tubo((0, 5.5, 0), (0, 6.1, 0), 0.95, 0.05, color("8a3f35"), 8)
    m.tubo((0, 6.0, 0), (0, 6.7, 0), 0.04, 0.02, OSCURO, 5)
    for s in (0, 1):
        m.marco = girar(y=-(1 + 4 * s + 1) * math.tau / 8)
        for i in range(3):
            m.caja((0.35, 0.24 * (3 - i), 1.7), (3.05 + i * 0.32, 0.12 * (3 - i), 0), CONCRETO)
    m.marco = mover(0, 0, 0)
    # La banda dejó el tambor y dos sillas.
    m.tubo((0.6, 0.95, 0.3), (0.6, 1.4, 0.3), 0.4, 0.4, ROJO, 14)
    m.tubo((0.6, 1.4, 0.3), (0.6, 1.43, 0.3), 0.41, 0.41, BLANCO, 14)
    m.objeto("kiosco")


def juegos():
    """Columpios y resbaladilla. No estorban."""
    m = Malla()
    for x in (-2.0, 2.0):
        for z in (-0.9, 0.9):
            m.tubo((x, 0, z), (x, 2.4, 0), 0.05, 0.05, ROJO, 6)
    m.tubo((-2.0, 2.4, 0), (2.0, 2.4, 0), 0.06, 0.06, ROJO, 6)
    for i, x in enumerate((-1.2, 0.0, 1.2)):
        corrido = (0.25, -0.1, 0.0)[i]
        for d in (-0.22, 0.22):
            if i == 2 and d > 0:
                continue
            m.tubo((x + d, 2.4, 0), (x + d, 0.55, corrido), 0.012, 0.012, ACERO, 4)
        # Al tercero se le reventó una cadena.
        m.caja((0.5, 0.05, 0.22), (x, 0.55 if i < 2 else 0.36, corrido), AZUL, 0, girar(z=-0.8 if i == 2 else 0))
    m.objeto("columpios")
    m = Malla()
    for x in (-0.3, 0.3):
        m.tubo((x, 0, -1.5), (x, 1.9, -1.0), 0.04, 0.04, AZUL, 6)
        m.tubo((x, 0, -0.5), (x, 1.75, -0.75), 0.04, 0.04, AZUL, 6)
    for i in range(6):
        t = (i + 1) / 7.0
        m.tubo((-0.3, 1.9 * t, -1.5 + 0.5 * t), (0.3, 1.9 * t, -1.5 + 0.5 * t), 0.025, 0.025, AZUL, 5)
    m.perfil([(-0.95, 1.72), (1.1, 0.42), (1.7, 0.3), (1.7, 0.24), (1.08, 0.34), (-0.95, 1.64)], -0.3, 0.3, AMARILLO, 'x')
    for x in (-0.33, 0.33):
        m.perfil([(-0.95, 1.9), (1.1, 0.58), (1.7, 0.45), (1.7, 0.24), (1.08, 0.34), (-0.95, 1.64)], x - 0.03, x + 0.03, tono(AMARILLO, 0.85), 'x')
    m.tubo((0, 0, 1.3), (0, 0.34, 1.3), 0.04, 0.04, ACERO, 5)
    m.objeto("resbaladilla")


def _rueda(m, x, y, z, radio, tinte=OSCURO):
    for i in range(12):
        a, b = i * math.tau / 12, (i + 1) * math.tau / 12
        m.tubo((x + radio * math.cos(a), y + radio * math.sin(a), z), (x + radio * math.cos(b), y + radio * math.sin(b), z), 0.03, 0.03, tinte, 4)
    for i in range(4):
        a = i * math.pi / 4
        m.tubo((x - radio * math.cos(a), y - radio * math.sin(a), z), (x + radio * math.cos(a), y + radio * math.sin(a), z), 0.008, 0.008, ACERO, 3)


def bicicleta():
    """Tirada en el suelo."""
    m = Malla()
    m.marco = mover(0, 0.1, 0) @ girar(x=-1.42)
    _rueda(m, -0.52, 0.0, 0, 0.33)
    _rueda(m, 0.52, 0.0, 0, 0.33)
    for a, b in (((-0.52, 0), (-0.18, 0.48)), ((-0.52, 0), (0.02, -0.02)), ((0.02, -0.02), (-0.18, 0.48)),
                 ((0.02, -0.02), (0.4, 0.45)), ((-0.18, 0.48), (0.4, 0.45)), ((0.52, 0), (0.37, 0.62))):
        m.tubo((a[0], a[1], 0), (b[0], b[1], 0), 0.03, 0.03, ROSA, 5)
    m.caja((0.26, 0.06, 0.14), (-0.2, 0.55, 0), OSCURO)
    m.tubo((0.35, 0.64, -0.26), (0.35, 0.64, 0.26), 0.025, 0.025, ACERO, 5)
    m.marco = mover(0, 0, 0)
    m.objeto("bicicleta")


def juguetes():
    """Un triciclo, una pelota, una muñeca y cubos."""
    m = Malla()
    _rueda(m, 0.35, 0.22, 0, 0.2, ROJO)
    for z in (-0.2, 0.2):
        _rueda(m, -0.3, 0.14, z, 0.12, ROJO)
    m.tubo((0.35, 0.22, 0), (0.25, 0.62, 0), 0.03, 0.03, AZUL, 5)
    m.tubo((0.25, 0.4, 0), (-0.3, 0.2, 0), 0.03, 0.03, AZUL, 5)
    m.caja((0.24, 0.05, 0.2), (-0.12, 0.38, 0), AMARILLO)
    m.tubo((0.25, 0.62, -0.18), (0.25, 0.62, 0.18), 0.025, 0.025, BLANCO, 5)
    m.anillos([(0, 0.1, 0.1), (0.16, 0.22, 0.22), (0.32, 0.1, 0.1)], (0.9, 0.0, 0.7), AMARILLO)
    for i, (x, z) in enumerate(((-0.9, 0.6), (-0.65, 0.75), (-0.75, 0.62))):
        m.caja((0.2, 0.2, 0.2), (x, 0.1 if i < 2 else 0.3, z), PASTEL[i], 0, girar(y=i * 0.5))
    m.caja((0.16, 0.1, 0.34), (0.2, 0.06, 1.0), ROSA)
    m.anillos([(0, 0.05, 0.05), (0.08, 0.09, 0.09), (0.16, 0.05, 0.05)], (0.2, 0.0, 0.74), color("d9a679"))
    m.objeto("juguetes")


def tendedero():
    """Ropa entre dos postes: nadie la recogió. No estorba."""
    m = Malla()
    for x in (-2.4, 2.4):
        m.tubo((x, 0, 0), (x, 2.0, 0), 0.05, 0.04, MADERA, 5)
    m.tubo((-2.4, 1.92, 0), (0, 1.8, 0), 0.012, 0.012, BLANCO, 4)
    m.tubo((0, 1.8, 0), (2.4, 1.92, 0), 0.012, 0.012, BLANCO, 4)
    for x, ancho, alto, tinte in ((-1.9, 0.5, 0.65, ROJO), (-1.15, 0.85, 1.1, BLANCO), (-0.3, 0.45, 0.55, AZUL)):
        m.caja((ancho, alto, 0.03), (x, 1.83 - alto / 2, 0), tinte, 0, girar(x=0.06))
    for d in (-0.13, 0.13):
        m.caja((0.2, 0.8, 0.03), (0.4 + d, 1.4, 0.02), color("33506e"), 0, girar(x=0.05))
    m.caja((0.7, 0.55, 0.03), (1.15, 1.56, 0), AMARILLO)
    m.caja((0.22, 0.3, 0.03), (1.75, 1.7, 0), ROSA)
    m.caja((0.22, 0.3, 0.03), (2.05, 1.72, 0), ROSA)
    m.objeto("tendedero")


def maletas():
    m = Malla()
    m.caja((0.75, 0.5, 0.28), (0, 0.25, 0), color("7a4a32"), 0.03)
    m.caja((0.6, 0.24, 0.42), (0.8, 0.12, 0.2), AZUL, 0.03, girar(y=0.6))
    # Una quedó abierta.
    m.caja((0.7, 0.14, 0.5), (-0.4, 0.07, 0.8), ROSA, 0.02)
    m.caja((0.7, 0.5, 0.08), (-0.4, 0.34, 0.52), tono(ROSA, 0.8), 0.02, girar(x=-0.2))
    for i in range(5):
        m.caja((0.3, 0.05, 0.24), (-0.6 + i * 0.28, 0.15 if i < 2 else 0.03, 0.8 + 0.12 * (i % 3)), PASTEL[i], 0, girar(y=i))
    m.objeto("maletas")


def coches():
    """Tres sedanes viejos de 4 x 2 m, abandonados con la cajuela abierta. El frente mira hacia +X."""
    for n, tinte in enumerate((color("9a4a3c"), color("d8d2bf"), color("4f7890")), 1):
        m = Malla()
        m.sombra = (0.0, 0.7, 0.75)
        for z in (-0.72, 0.72):
            for x in (-1.2, 1.2):
                plana = n == 1 and x > 0 and z > 0
                m.tubo((x, 0.26 if plana else 0.31, z - 0.1), (x, 0.26 if plana else 0.31, z + 0.1), 0.31, 0.31, OSCURO, 12)
                m.tubo((x, 0.31, z * 1.13), (x, 0.31, z * 1.15), 0.17, 0.17, ACERO, 10)
        m.perfil([(-1.95, 0.35), (1.95, 0.35), (1.95, 0.72), (1.0, 0.86), (-1.05, 0.88), (-1.95, 0.82)], -0.8, 0.8, tinte)
        m.tramos([(z, [(-1.05 + d, 0.86), (0.95 - d, 0.86), (0.45 - d, 1.36), (-0.75 + d, 1.36)]) for z, d in ((-0.72, 0), (0.72, 0))], VIDRIO)
        m.caja((1.24, 0.06, 1.4), (-0.15, 1.38, 0), tinte)
        for x in (-0.95, -0.15, 0.62):
            for z in (-0.71, 0.71):
                m.caja((0.07, 0.52, 0.05), (x + (0.12 if x < -0.5 else -0.02 if x > 0.5 else 0), 1.1, z), tinte, 0, girar(z=-0.4 if x < -0.5 else 0.7 if x > 0.5 else 0))
        # La cajuela levantada, con equipaje.
        m.caja((0.8, 0.05, 1.5), (-1.3, 1.22, 0), tinte, 0, girar(z=-1.05))
        m.caja((0.75, 0.06, 1.35), (-1.5, 0.87, 0), OSCURO)
        m.caja((0.5, 0.3, 0.6), (-1.5, 0.98, 0.25), color("7a4a32"), 0.02)
        m.caja((0.4, 0.24, 0.5), (-1.55, 0.96, -0.38), PASTEL[n], 0.02)
        for x in (-1.98, 1.98):
            m.caja((0.1, 0.16, 1.5), (x, 0.42, 0), ACERO)
            for z in (-0.6, 0.6):
                m.caja((0.05, 0.14, 0.28), (x * 0.99, 0.64, z), BLANCO if x > 0 else ROJO)
        if n == 2:
            # El de la mudanza lleva el colchón en el techo.
            m.caja((1.7, 0.2, 1.3), (-0.1, 1.52, 0), color("c8cfe0"), 0.04)
            m.caja((0.05, 0.24, 1.34), (0.3, 1.53, 0), OXIDO)
        elif n == 3:
            m.perfil([(0.95, 0.88), (1.9, 0.76), (1.6, 1.3), (1.55, 1.3)], -0.7, 0.7, tono(tinte, 0.8))
        m.objeto("coche_%d" % n)


def repartidores():
    """Camiones de reparto de 7 x 3 m, con la marca en la caja. El frente mira hacia +X."""
    for n in (1, 2, 12):
        clave, _, nombre, lema, fondo, letra, emblema, cual = next(m for m in CHUSCAS if m[0] == "chusco_%d" % n)
        m = Malla()
        m.sombra = (0.0, 0.9, 0.72)
        for z in (-1.0, 1.0):
            for x in (-2.0, 2.3):
                m.tubo((x, 0.48, z - 0.15), (x, 0.48, z + 0.15), 0.48, 0.48, OSCURO, 12)
        m.caja((6.6, 0.25, 1.9), (0, 0.75, 0), OSCURO)
        m.caja((4.6, 2.3, 2.3), (-1.0, 2.0, 0), color(fondo), 0.03)
        for y in (0.88, 3.14):
            m.caja((4.66, 0.1, 2.36), (-1.0, y, 0), ACERO)
        m.caja((1.7, 0.85, 2.1), (2.45, 1.25, 0), BLANCO, 0.05)
        m.perfil([(1.6, 1.65), (3.25, 1.65), (2.85, 2.45), (1.6, 2.45)], -1.0, 1.0, VIDRIO)
        m.caja((1.3, 0.1, 2.1), (2.2, 2.5, 0), BLANCO)
        m.caja((0.12, 0.3, 2.1), (3.35, 0.8, 0), ACERO)
        tamano = min(2.7 / (len(nombre) * 0.54), 0.8)
        for giro in (0.0, math.pi):
            lado = mover(-1.0, 0, 0) @ girar(y=giro)
            m.marco = lado @ mover(-1.6, 2.0, 1.15) @ escala(0.95)
            dibujo(m, cual, color(emblema), color(letra))
            m.marco = lado
            m.texto(nombre, tamano, (0.6, 2.25, 1.17), color(letra))
            m.texto(lema, min(2.7 / (len(lema) * 0.54), 0.4), (0.6, 1.55, 1.17), color(letra))
        m.marco = mover(0, 0, 0)
        if n < 12:
            for i in range(4):
                m.caja((0.4, 0.3, 0.4), (-3.7 - 0.2 * (i % 2), 0.15 + 0.3 * (i // 3), -0.8 + 0.5 * i), color(emblema), 0.02, girar(y=i * 0.6))
        m.objeto("reparto_%d" % n)


def poste():
    """Poste de luz con carteles de la feria y del perro perdido, por las dos caras."""
    m = Malla()
    m.sombra = (0.0, 0.8, 0.75)
    m.tubo((0, 0, 0), (0, 7.2, 0), 0.17, 0.12, CONCRETO, 9)
    m.caja((1.8, 0.1, 0.12), (0, 6.6, 0), MADERA)
    for x in (-0.8, 0, 0.8):
        m.tubo((x, 6.65, 0), (x, 6.85, 0), 0.05, 0.04, BLANCO, 6)
    m.tubo((0, 5.9, 0), (0, 6.2, 1.3), 0.04, 0.04, ACERO, 5)
    m.caja((0.25, 0.1, 0.5), (0, 6.2, 1.5), ACERO)
    for giro in (0.0, math.pi):
        m.marco = girar(y=giro)
        m.caja((0.95, 1.3, 0.04), (0, 1.75, 0.19), color("f0dfae"))
        m.texto("SE BUSCA", 0.21, (0, 2.24, 0.22), ROJO)
        # El perro.
        m.caja((0.4, 0.2, 0.02), (0.03, 1.82, 0.22), MADERA)
        m.caja((0.2, 0.2, 0.02), (-0.24, 1.98, 0.22), MADERA)
        m.caja((0.07, 0.14, 0.02), (-0.3, 2.1, 0.22), OSCURO)
        for x in (-0.12, 0.18):
            m.caja((0.07, 0.18, 0.02), (x, 1.66, 0.22), MADERA)
        m.caja((0.18, 0.05, 0.02), (0.29, 1.95, 0.22), MADERA, 0, girar(z=0.7))
        m.texto("EL FIRULAIS", 0.155, (0, 1.42, 0.22), OSCURO)
        m.texto("MUERDE", 0.22, (0, 1.24, 0.22), OSCURO)
        m.caja((0.85, 1.1, 0.04), (0.02, 3.2, 0.17), ROSA, 0, girar(z=0.05))
        m.texto("GRAN", 0.28, (0, 3.52, 0.2), AMARILLO)
        m.texto("FERIA", 0.3, (0, 3.26, 0.2), BLANCO)
        m.texto("DEL PEPINO", 0.155, (0, 3.02, 0.2), BLANCO)
        m.texto("ESTE DOMINGO", 0.13, (0, 2.82, 0.2), AMARILLO)
    m.marco = mover(0, 0, 0)
    m.objeto("poste_carteles")


def crear():
    puesto_tacos()
    mesas()
    porteria()
    cancha()
    parada()
    tianguis()
    kiosco()
    juegos()
    bicicleta()
    juguetes()
    tendedero()
    maletas()
    coches()
    repartidores()
    poste()
