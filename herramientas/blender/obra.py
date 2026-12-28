"""Lo que comparten los edificios: el andamio y los materiales mientras se construyen, la
bandera que ondea y el radar que gira. Cada pieza tiene su origen donde el juego la apoya."""
import math
import random

from comun import BANDO, BANDO_OSCURO, Malla, color, exportar, girar, limpiar, mover, tono
from edificios import AVISO, BLOCK, CONCRETO, CREMA, HUECO, LAMINA, MADERA, METAL, OXIDO, saco

ARENA = color("c2a878")
NARANJA = color("c9601f")


def andamio():
    """Un tramo de 1.5 m de largo, 0.62 de hondo y 1.6 de alto. Se juntan y se apilan."""
    m = Malla()
    for x in (-0.73, 0.73):
        for z in (-0.29, 0.29):
            m.tubo((x, 0, z), (x, 1.6, z), 0.028, 0.028, tono(AVISO, 0.8), 6)
        for y in (0.45, 1.0, 1.5):
            m.tubo((x, y, -0.29), (x, y, 0.29), 0.018, 0.018, tono(AVISO, 0.65), 4)
    # La cruz, por fuera.
    m.tubo((-0.73, 0.15, 0.3), (0.73, 1.45, 0.3), 0.014, 0.014, METAL, 4)
    m.tubo((0.73, 0.15, 0.3), (-0.73, 1.45, 0.3), 0.014, 0.014, METAL, 4)
    for k, z in enumerate((-0.19, 0.01, 0.2)):
        m.caja((1.52, 0.045, 0.17), (0.01 * (k - 1), 1.55, z), tono(MADERA, (0.95, 0.8, 1.05)[k]))
    m.objeto("andamio")


def material():
    """Una tarima con block, un montón de arena con su pala y bultos de cemento."""
    m = Malla()
    m.caja((1.0, 0.1, 0.8), (-0.45, 0.05, -0.1), tono(MADERA, 0.7))
    for fila in range(3):
        for i in range(4 if fila < 2 else 2):
            for k in range(3):
                m.caja((0.2, 0.17, 0.23), (-0.8 + i * 0.23, 0.19 + fila * 0.18, -0.36 + k * 0.26),
                       tono(BLOCK, 0.85 + 0.08 * ((i * 3 + k + fila) % 4)))
    azar = random.Random(3)
    puntos = [(0.62 + 0.52 * math.cos(a) * azar.uniform(0.85, 1.1), 0.0, 0.1 + 0.46 * math.sin(a) * azar.uniform(0.85, 1.1))
              for a in (i * math.tau / 10 for i in range(10))]
    medio = [(0.62 + (x - 0.62) * 0.5, 0.26, 0.1 + (z - 0.1) * 0.5) for x, _, z in puntos]
    punta = [(0.62 + (x - 0.62) * 0.08, 0.4, 0.1 + (z - 0.1) * 0.08) for x, _, z in puntos]
    m._unir([puntos, medio, punta], ARENA)
    m.tubo((0.85, 0.2, 0.2), (1.02, 1.0, 0.42), 0.02, 0.02, MADERA, 5)
    m.caja((0.2, 0.26, 0.03), (0.81, 0.12, 0.16), METAL, 0, girar(x=0.2, z=-0.2))
    for i, (x, y, z) in enumerate(((-0.75, 0, 0.55), (-0.3, 0, 0.58), (-0.52, 0.15, 0.56))):
        saco(m, (x, y, z), math.pi / 2 + 0.1 * i, 0.5)
    m.objeto("material")


def trompo():
    """La revolvedora de cemento."""
    m = Malla()
    for x in (-0.32, 0.32):
        m.tubo((x, 0.0, 0.0), (x * 0.9, 0.62, 0.0), 0.03, 0.03, METAL, 5)
        m.tubo((x - 0.04, 0.17, -0.3), (x + 0.04, 0.17, -0.3), 0.17, 0.17, HUECO, 10)
    m.tubo((-0.32, 0.17, -0.3), (0.32, 0.17, -0.3), 0.02, 0.02, METAL, 4)
    m.caja((0.36, 0.32, 0.3), (0.0, 0.42, -0.36), tono(NARANJA, 0.8), 0.02)
    m.marco = mover(0, 0.72, 0.02) @ girar(x=0.75)
    for (y0, r0), (y1, r1) in zip(((-0.34, 0.2), (-0.2, 0.36), (0.1, 0.38), (0.4, 0.2)), ((-0.2, 0.36), (0.1, 0.38), (0.4, 0.2), (0.44, 0.22))):
        m.tubo((0, y0, 0), (0, y1, 0), r0, r1, NARANJA if y0 != -0.2 else tono(NARANJA, 1.15), 14)
    m.tubo((0, 0.4, 0), (0, 0.45, 0), 0.17, 0.17, HUECO, 12)
    m.marco = mover(0, 0, 0)
    m.objeto("trompo")


def letrero():
    """Mira hacia +Z."""
    m = Malla()
    for x in (-0.55, 0.55):
        m.tubo((x, 0, 0), (x, 1.35, 0), 0.03, 0.03, MADERA, 5)
    m.caja((1.5, 0.78, 0.05), (0, 1.0, 0.04), CREMA)
    m.caja((1.5, 0.14, 0.02), (0, 1.32, 0.07), BANDO)
    for i in range(6):
        m.caja((0.13, 0.13, 0.02), (-0.62 + i * 0.25, 0.67, 0.07), AVISO if i % 2 else HUECO)
    m.texto("EN OBRA", 0.27, (0, 1.12, 0.072), HUECO)
    m.texto("ENTREGA: MAÑANA", 0.105, (0, 0.86, 0.072), color("a5322b"))
    m.objeto("letrero")


def varillas():
    """Un castillo sin colar: cuatro varillas y sus anillos. Un metro de alto."""
    m = Malla()
    esquinas = ((-0.07, -0.07), (0.07, -0.07), (0.07, 0.07), (-0.07, 0.07))
    for i, (x, z) in enumerate(esquinas):
        m.tubo((x, 0, z), (x * 1.25, 0.88 + 0.05 * i, z * 1.25), 0.012, 0.012, OXIDO, 4)
    for y in (0.18, 0.42, 0.66):
        for (x0, z0), (x1, z1) in zip(esquinas, esquinas[1:] + esquinas[:1]):
            m.tubo((x0, y, z0), (x1, y, z1), 0.008, 0.008, tono(OXIDO, 0.8), 3)
    m.objeto("varillas")


def tela():
    """La bandera: cuelga de x = 0, se extiende hacia -X y el juego la mece."""
    m = Malla()
    columnas, ancho, alto = 9, 1.25, 0.76
    for i in range(columnas):
        x0, x1 = -ancho * i / columnas, -ancho * (i + 1) / columnas
        for y0, y1, tinte in ((0.0, -0.27, BANDO), (-0.27, -0.49, CREMA), (-0.49, -alto, BANDO)):
            m.pieza([(x0, y1, 0), (x1, y1, 0), (x1, y0, 0), (x0, y0, 0)], [[0, 1, 2, 3]], tinte)
    m.objeto("tela")


def radar():
    """Antena de barrido, sobre un mástil corto. Gira sobre su origen."""
    m = Malla()
    m.tubo((0, 0, 0), (0, 0.22, 0), 0.09, 0.07, METAL, 8)
    m.caja((0.3, 0.12, 0.2), (0, 0.26, 0), tono(METAL, 1.3), 0.02)
    # La reja, curva hacia el frente.
    for i in range(9):
        a = (i - 4) * 0.17
        x, z = 1.5 * math.sin(a) * 0.62, 0.14 + 0.55 * (1 - math.cos(a)) * 1.6
        m.caja((0.025, 0.5, 0.025), (x, 0.58, z), LAMINA)
    for y in (0.35, 0.5, 0.66, 0.81):
        for i in range(8):
            a, b = (i - 4) * 0.17, (i - 3) * 0.17
            m.tubo((0.93 * math.sin(a), y, 0.14 + 0.88 * (1 - math.cos(a))), (0.93 * math.sin(b), y, 0.14 + 0.88 * (1 - math.cos(b))),
                   0.014, 0.014, LAMINA, 4)
    m.tubo((0, 0.34, 0.08), (0, 0.5, 0.62), 0.016, 0.016, METAL, 4)
    m.caja((0.12, 0.1, 0.1), (0, 0.52, 0.64), BANDO_OSCURO, 0.01)
    m.objeto("radar")


def crear():
    limpiar()
    andamio()
    material()
    trompo()
    letrero()
    varillas()
    tela()
    radar()
    # Un tramo del cordel con que se traza el terreno: un metro hacia +X.
    m = Malla()
    m.caja((1.0, 0.012, 0.012), (0.5, 0.0, 0.0), CREMA)
    m.objeto("cordel")
    m = Malla()
    m.caja((0.05, 0.6, 0.05), (0, 0.28, 0), MADERA)
    m.caja((0.055, 0.12, 0.055), (0, 0.5, 0), CONCRETO)
    m.objeto("estaca")
    exportar("edificios/obra.glb")
