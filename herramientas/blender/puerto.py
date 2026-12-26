"""Piezas del puerto. Van en el mismo archivo que el resto del entorno.

Lo blanco toma el color que dé el juego. Los barcos van con la línea de flotación en y = 0
y la proa hacia -Z.
"""
import math
import random

from comun import Malla, color, girar, mover, tono

BLANCO = (1.0, 1.0, 1.0)
ACERO = color("6d7377")
OXIDO = color("7d4a30")
OSCURO = color("2a2d2e")
GRUA = color("b58a2e")
CONCRETO = color("8c887d")
CASCO = color("39424a")
MINIO = color("7a3a2e")
CUBIERTA = color("6a5c48")
CABINA = color("cfcabb")
VIDRIO = color("22323a")
MADERA = color("7d6647")
TRONCO = color("75634a")
PALMA = color("6c7a40")
RED = color("4d6a5c")


def contenedor():
    """6 x 2.4 x 2 m, a lo largo de X. Lámina acanalada, y puertas en una punta."""
    m = Malla()
    m.sombra = (0.0, 0.8, 0.75)
    m.caja((5.9, 2.3, 1.84), (0, 1.25, 0), BLANCO)
    for i in range(14):
        for lado in (-1, 1):
            m.caja((0.2, 2.02, 0.06), (-2.6 + i * 0.4, 1.25, 0.93 * lado), tono(BLANCO, 0.84))
    for x in (-2.93, 2.93):
        for z in (-0.92, 0.92):
            m.caja((0.12, 2.4, 0.12), (x, 1.2, z), tono(BLANCO, 0.68))
        for y in (0.08, 2.4):
            m.caja((0.12, 0.14, 1.9), (x, y, 0), tono(BLANCO, 0.68))
    for z in (-0.92, 0.92):
        for y in (0.08, 2.4):
            m.caja((5.9, 0.14, 0.12), (0, y, z), tono(BLANCO, 0.68))
    for z in (-0.62, -0.25, 0.25, 0.62):
        m.tubo((2.99, 0.2, z), (2.99, 2.3, z), 0.025, 0.025, ACERO, 5)
    m.caja((0.04, 2.1, 0.03), (2.97, 1.25, 0), OSCURO)
    azar = random.Random(3)
    for _ in range(7):
        m.caja((azar.uniform(0.2, 0.7), azar.uniform(0.15, 0.5), 0.02),
               (azar.uniform(-2.5, 2.5), azar.uniform(0.3, 2.2), azar.choice((-0.965, 0.965))), OXIDO)
    m.objeto("contenedor")


def bodega():
    """Lámina de 2 m de ancho y 1 de alto (se estira), portón y ventanas altas. Miran hacia +Z."""
    m = Malla()
    m.sombra = (0.0, 0.3, 0.75)
    for i in range(6):
        m.caja((0.17, 1.0, 0.07), (-0.83 + i * 0.333, 0.5, 0.03), tono(BLANCO, 0.9))
    m.objeto("bodega_lamina")
    m = Malla()
    m.caja((3.7, 4.0, 0.16), (0, 2.0, 0.06), ACERO)
    for i in range(11):
        m.caja((3.4, 0.27, 0.1), (0, 0.22 + i * 0.34, 0.11), tono(ACERO, 1.35 if i % 2 else 1.2))
    m.caja((3.4, 0.1, 0.14), (0, 0.05, 0.13), color("b99a35"))
    m.caja((4.3, 0.1, 1.2), (0, 4.25, 0.55), OXIDO, 0, girar(x=0.12))
    m.objeto("bodega_porton")
    m = Malla()
    m.caja((1.7, 0.75, 0.12), (0, 0, 0.06), ACERO)
    for i in range(4):
        m.caja((0.36, 0.6, 0.14), (-0.6 + i * 0.4, 0, 0.07), OSCURO if i == 1 else VIDRIO)
    m.objeto("bodega_ventana")
    m = Malla()
    # Techo de dos aguas de lámina: mide 1 x 1 x 1, con la cumbre a lo largo de X.
    for lado in (-1, 1):
        m.perfil([(0.5 * lado, -0.03), (0.5 * lado, 0.05), (0, 1.05), (0, 0.94)], -0.5, 0.5, BLANCO, 'x')
        for i in range(16):
            x = -0.47 + i * 0.94 / 15
            m.perfil([(0.5 * lado, 0.04), (0.5 * lado, 0.1), (0, 1.1), (0, 1.0)], x - 0.007, x + 0.007, tono(BLANCO, 0.85), 'x')
        for x, z in ((-0.3, 0.3), (0.22, 0.2)):
            y = 1.0 - 2 * z
            m.perfil([((z + 0.12) * lado, y - 0.17), ((z + 0.12) * lado, y - 0.12), ((z - 0.1) * lado, y + 0.32), ((z - 0.1) * lado, y + 0.25)],
                     x - 0.05, x + 0.05, OXIDO, 'x')
    m.objeto("bodega_techo")


def muelle():
    """La orilla: un metro de concreto a lo largo de X, con el agua hacia +Z."""
    m = Malla()
    m.caja((1.02, 0.34, 0.6), (0, 0.0, 0.1), CONCRETO, 0.03)
    m.caja((1.02, 0.05, 0.1), (0, 0.18, 0.32), color("a88f3a"))
    m.objeto("muelle")
    m = Malla()
    m.anillos([(0.15, 0.2, 0.2), (0.22, 0.14, 0.14), (0.5, 0.12, 0.12), (0.56, 0.24, 0.18), (0.66, 0.2, 0.15)], (0, 0, 0), OSCURO)
    m.objeto("bita")


def grua():
    """De pórtico: cuatro patas a 8 x 7 m, y la pluma sobre el agua hacia -X."""
    m = Malla()
    for x in (-3.5, 3.5):
        for z in (-3, 3):
            m.caja((0.55, 11.0, 0.55), (x, 5.5, z), GRUA)
            m.caja((0.9, 0.7, 0.9), (x, 0.35, z), OSCURO, 0.05)
        m.caja((0.5, 0.6, 6.5), (x, 10.8, 0), GRUA)
        m.caja((0.4, 0.45, 6.5), (x, 5.2, 0), tono(GRUA, 0.85))
        for lado in (-1, 1):
            m.tubo((x, 5.3, -3 * lado), (x, 10.6, 0), 0.12, 0.12, tono(GRUA, 0.85), 5)
    for z in (-3, 3):
        m.caja((7.2, 0.6, 0.5), (0, 10.8, z), GRUA)
    # La pluma: dos vigas en celosía.
    for z in (-0.8, 0.8):
        for y in (11.4, 12.7):
            m.caja((22.0, 0.22, 0.22), (-5.5, y, z), GRUA)
        for i in range(11):
            x = -16.4 + i * 2.0
            m.tubo((x, 11.4, z), (x + 1.0, 12.7, z), 0.06, 0.06, tono(GRUA, 0.85), 4)
            m.tubo((x + 1.0, 12.7, z), (x + 2.0, 11.4, z), 0.06, 0.06, tono(GRUA, 0.85), 4)
    for i in range(12):
        m.caja((0.14, 0.14, 1.6), (-16.4 + i * 2.0, 11.4, 0), tono(GRUA, 0.8))
    for z in (-0.8, 0.8):
        m.caja((0.4, 4.6, 0.4), (0, 13.6, z), GRUA)
        m.tubo((0, 15.8, z), (-15.5, 12.8, z), 0.05, 0.05, OSCURO, 4)
        m.tubo((0, 15.8, z), (5.2, 12.8, z), 0.05, 0.05, OSCURO, 4)
    m.caja((2.4, 1.9, 2.2), (4.2, 12.5, 0), CABINA, 0.05)
    m.caja((1.3, 1.5, 1.5), (-5.0, 10.5, 0), CABINA, 0.05)
    m.caja((0.1, 0.8, 1.3), (-5.66, 10.6, 0), VIDRIO)
    for z in (-0.5, 0.5):
        m.tubo((-8.5, 11.3, z), (-8.5, 6.4, z), 0.03, 0.03, OSCURO, 4)
    m.caja((2.4, 0.3, 5.6), (-8.5, 6.2, 0), color("a33f2c"))
    m.objeto("grua")


def casco(m, largo, ancho, alto, tinte, bajo, asiento=0.0):
    """La proa afilada hacia -Z y la popa recta."""
    puntos = [(0.5, 0.42), (0.28, 0.5), (-0.1, 0.5), (-0.33, 0.34), (-0.5, 0.03)]
    for desde, hasta, t, abre in ((-0.3, alto * 0.3, bajo, 0.9), (alto * 0.3, alto, tinte, 1.0)):
        niveles = []
        for y, k in ((desde, abre), (hasta, 1.0)):
            contorno = [(ancho * a * k, y, largo * z) for z, a in puntos]
            contorno += [(-ancho * a * k, y, largo * z) for z, a in reversed(puntos)]
            niveles.append(contorno)
        m._unir(niveles, t)


def carguero():
    """Costero de 27 m, varado y quemado de la popa."""
    m = Malla()
    m.marco = girar(z=0.05)
    casco(m, 27.0, 8.6, 3.0, CASCO, MINIO)
    m.caja((6.6, 0.12, 15.5), (0, 3.0, -1.5), CUBIERTA)
    for z in (-7.2, -2.4, 2.4):
        m.caja((5.4, 0.7, 4.0), (0, 3.35, z), OXIDO, 0.05)
        m.caja((5.0, 0.12, 3.6), (0, 3.75, z), tono(ACERO, 0.9))
    colores = (color("8a3b2f"), color("3f6273"), color("8d7a3e"), color("5b6a4b"))
    for i, (x, z, y) in enumerate(((-1.35, -7.2, 0), (1.35, -7.2, 0), (-1.35, -2.4, 0), (1.35, -2.3, 0), (-1.3, -7.1, 1), (1.3, 2.4, 0))):
        m.caja((2.3, 2.2, 4.4 if z != 2.4 else 4.0), (x, 4.95 + y * 2.25, z), colores[i % 4], 0.03)
        for k in range(8):
            m.caja((2.36, 1.9, 0.12), (x, 4.95 + y * 2.25, z - 1.8 + k * 0.5), tono(colores[i % 4], 0.8))
    for y, ancho, t in ((4.2, 7.4, CABINA), (6.4, 6.6, CABINA), (8.5, 7.8, tono(CABINA, 0.7))):
        m.caja((ancho, 2.1, 4.6), (0, y, 8.8), t, 0.05)
        for i in range(5):
            m.caja((0.7, 0.65, 0.1), (-2.4 + i * 1.2, y + 0.2, 6.47), VIDRIO)
            m.caja((0.1, 0.65, 0.6), (ancho / 2 + 0.02, y + 0.2, 7.2 + i * 0.75), VIDRIO)
            m.caja((0.1, 0.65, 0.6), (-ancho / 2 - 0.02, y + 0.2, 7.2 + i * 0.75), VIDRIO)
    m.caja((8.2, 0.15, 5.0), (0, 9.62, 8.8), color("3a3532"))
    m.anillos([(9.6, 0.9, 1.1), (12.2, 0.75, 0.95)], (0, 0, 10.2), MINIO)
    m.anillos([(12.2, 0.8, 1.0), (12.6, 0.8, 1.0)], (0, 0, 10.2), OSCURO)
    m.tubo((0, 9.6, 7.2), (0, 13.2, 7.2), 0.09, 0.05, ACERO, 5)
    m.tubo((0, 3.0, -10.6), (0, 7.6, -10.6), 0.12, 0.08, ACERO, 5)
    for lado in (-1, 1):
        m.tubo((3.9 * lado, 3.9, -4), (3.9 * lado, 3.9, 6), 0.03, 0.03, ACERO, 4)
        for i in range(6):
            m.tubo((3.9 * lado, 3.0, -4 + i * 2), (3.9 * lado, 3.9, -4 + i * 2), 0.03, 0.03, ACERO, 4)
    m.marco = mover(0, 0, 0)
    m.objeto("carguero")


def camaronero():
    m = Malla()
    casco(m, 9.5, 3.2, 1.35, color("4f7f86"), MINIO)
    m.caja((2.5, 0.1, 6.0), (0, 1.32, 0.6), CUBIERTA)
    m.caja((2.0, 1.7, 2.3), (0, 2.2, -0.9), CABINA, 0.05)
    m.caja((2.3, 0.12, 2.8), (0, 3.1, -0.9), color("a5563f"))
    for x in (-0.55, 0.55):
        m.caja((0.75, 0.6, 0.06), (x, 2.55, -2.07), VIDRIO)
    for lado in (-1, 1):
        m.caja((0.06, 0.55, 1.2), (1.01 * lado, 2.5, -0.9), VIDRIO)
        # Los tangones con la red colgando.
        m.tubo((0.3 * lado, 2.0, 0.8), (3.6 * lado, 5.2, 1.4), 0.07, 0.04, MADERA, 5)
        m.pieza([(0.5 * lado, 2.4, 0.85), (3.4 * lado, 5.0, 1.38), (2.0 * lado, 2.3, 1.5), (0.5 * lado, 2.4, 0.95), (3.4 * lado, 5.0, 1.48), (2.0 * lado, 2.3, 1.6)],
                [[0, 1, 2], [3, 4, 5], [0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5]], RED)
    m.tubo((0, 1.3, 0.7), (0, 5.6, 0.7), 0.09, 0.05, MADERA, 6)
    m.caja((1.2, 0.5, 0.9), (0, 1.6, 2.4), RED, 0.1)
    m.objeto("camaronero")
    m = Malla()
    casco(m, 5.2, 1.5, 0.65, BLANCO, tono(BLANCO, 0.6))
    m.caja((1.05, 0.06, 3.2), (0, 0.66, 0.5), OSCURO)
    for z in (-0.6, 0.6, 1.7):
        m.caja((1.3, 0.08, 0.3), (0, 0.74, z), MADERA)
    m.caja((0.35, 0.75, 0.4), (0, 0.8, 2.7), OSCURO, 0.05)
    m.objeto("lancha")


def deposito():
    """Tanque de combustible de 6 m, con escalera y un costado quemado."""
    m = Malla()
    m.sombra = (0.0, 1.5, 0.7)
    lados = 20
    m.tubo((0, 0, 0), (0, 0.3, 0), 2.98, 2.98, CONCRETO, lados)
    m.tubo((0, 0.3, 0), (0, 5.4, 0), 2.75, 2.75, CABINA, lados)
    for y in (1.9, 3.6, 5.3):
        m.tubo((0, y, 0), (0, y + 0.12, 0), 2.82, 2.82, ACERO, lados)
    m.tubo((0, 5.4, 0), (0, 6.1, 0), 2.75, 0.3, tono(CABINA, 0.85), lados)
    m.tubo((0, 2.2, 0), (0, 3.2, 0), 2.79, 2.79, color("a33f2c"), lados)
    for i in range(16):
        a = i * 0.13 + 0.4
        m.caja((0.7, 0.07, 0.35), (3.0 * math.cos(a), 0.5 + i * 0.31, 3.0 * math.sin(a)), ACERO, 0, girar(y=-a))
    for i in range(5):
        a = 2.2 + i * 0.22
        m.caja((0.1, 3.6 - abs(i - 2) * 0.8, 0.75), (2.77 * math.cos(a), 3.4, 2.77 * math.sin(a)), OSCURO, 0, girar(y=-a))
    m.tubo((2.2, 0.35, -2.2), (4.2 - 1.4, 0.35, -2.8), 0.16, 0.16, OXIDO, 6)
    m.objeto("deposito")


def palmera():
    azar = random.Random(21)
    m = Malla()
    puntos = [(0.05 * i * i * 0.5, i * 0.72, 0.03 * i) for i in range(7)]
    for i, (a, b) in enumerate(zip(puntos, puntos[1:])):
        m.tubo((a[0], a[1] - (0.1 if i == 0 else 0), a[2]), b, 0.17 - i * 0.012, 0.13 - i * 0.012, tono(TRONCO, 1.0 if i % 2 else 0.86), 7)
    x, y, z = puntos[-1]
    for k in range(13):
        giro = k * math.tau / 13 + azar.uniform(-0.15, 0.15)
        cae = azar.uniform(0.25, 1.1)
        seca = k % 5 == 4
        antes = None
        for i in range(5):
            t = i / 4.0
            largo = 2.1 * t
            m.marco = mover(x, y, z) @ girar(y=giro)
            aqui = (largo * (1 - 0.18 * cae * t), 0.45 * math.sin(t * 2.2) - cae * 1.5 * t * t, 0.4 * math.sin(math.pi * min(t + 0.12, 1.0)) + 0.02)
            if antes:
                (x0, y0, a0), (x1, y1, a1) = antes, aqui
                tinte = color("8f7a48") if seca else tono(PALMA, 0.8 + 0.12 * i + azar.uniform(-0.08, 0.08))
                # Dos hojuelas en V a cada lado del nervio.
                m.pieza([(x0, y0, 0), (x1, y1, 0), (x1 - 0.12, y1 - a1 * 0.5, a1), (x0 - 0.12, y0 - a0 * 0.5, a0)], [[0, 1, 2, 3]], tinte)
                m.pieza([(x0, y0, 0), (x1, y1, 0), (x1 - 0.12, y1 - a1 * 0.5, -a1), (x0 - 0.12, y0 - a0 * 0.5, -a0)], [[0, 1, 2, 3]], tono(tinte, 0.85))
            antes = aqui
    m.marco = mover(0, 0, 0)
    for i in range(4):
        a = i * 1.6
        m.anillos([(-0.1, 0.05, 0.05), (0.02, 0.12, 0.12), (0.13, 0.05, 0.05)], (x + 0.18 * math.cos(a), y - 0.12, z + 0.18 * math.sin(a)), color("6b5a2f"))
    m.objeto("palmera")


def crear():
    contenedor()
    bodega()
    muelle()
    grua()
    carguero()
    camaronero()
    deposito()
    palmera()
