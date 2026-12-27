"""Lo que vuela tripulado: el avión de ataque y el helicóptero.

Miran hacia -Z, como los vehículos. Las hélices van aparte para que giren.
"""
import math

from comun import (BANDO, BANDO_OSCURO, INTERIOR, LITORAL, TELA, TELA_CLARA, TELA_OSCURA, color, de_vehiculo, exportar, girar, limpiar)
from vehiculos_interior import CREMA, LAMINA, OXIDO, OXIDO_CLARO, miliciano

METAL = color("2c3033")
VIDRIO = color("33474d")
FUEGO = color("d9a35a")
BOMBA = color("6b6f45")
PALA = color("26292a")
BLANCO = color("cfcabb")
AMARILLO = color("cf9f35")


def nueva(ejercito, camuflaje):
    m = de_vehiculo(ejercito, camuflaje)
    # Vuela limpio: el polvo se queda abajo.
    m.polvo = None
    m.de_metal(METAL, LAMINA)
    m.de_vidrio(VIDRIO)
    return m


def avion():
    """Avión de ataque de ala recta y dos motores, con las bombas bajo las alas."""
    m = nueva(LITORAL, 5.5)
    for desde, hasta, r0, r1, tinte in ((-5.6, -4.6, 0.22, 0.52, TELA_CLARA), (-4.6, -2.0, 0.52, 0.68, TELA),
                                        (-2.0, 2.2, 0.68, 0.62, TELA), (2.2, 5.6, 0.62, 0.24, TELA)):
        m.tubo((0, 0, desde), (0, 0, hasta), r0, r1, tinte, 10)
    m.tubo((0, -0.05, -6.3), (0, -0.05, -5.5), 0.05, 0.07, METAL, 6)
    # Cabina.
    m.perfil([(-4.3, 0.4), (-3.5, 0.98), (-2.3, 0.98), (-1.4, 0.55)], -0.32, 0.32, VIDRIO, 'x', 0.06)
    # Alas, estabilizadores y derivas: contornos vistos desde arriba.
    for lado in (-1, 1):
        for x0, x1, z0, z1, w0, w1, y in ((0.5, 5.6, -0.7, -0.25, 1.75, 1.0, -0.12), (0.2, 2.1, 4.35, 4.6, 1.0, 0.7, 0.1)):
            m.pieza([(x * lado, y + dy, z) for dy in (-0.07, 0.07)
                     for x, z in ((x0, z0), (x1, z1), (x1, z1 + w1), (x0, z0 + w0))],
                    [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], TELA)
        # Puntas con el color del bando: es lo que se distingue desde arriba.
        m.caja((0.9, 0.17, 1.02), (5.2 * lado, -0.12, 0.27), BANDO, 0.03)
        m.caja((1.0, 0.16, 0.35), (2.6 * lado, -0.11, 0.6), BANDO_OSCURO)
        m.caja((0.1, 1.25, 0.95), (2.05 * lado, 0.62, 4.85), TELA, 0.03, girar(x=-0.12))
        m.caja((0.12, 0.4, 0.8), (2.05 * lado, 1.05, 4.95), BANDO, 0.02, girar(x=-0.12))
        # Motores sobre el lomo.
        m.tubo((0.95 * lado, 0.62, 1.1), (0.95 * lado, 0.62, 1.5), 0.36, 0.45, METAL, 10)
        m.tubo((0.95 * lado, 0.62, 1.5), (0.95 * lado, 0.62, 3.3), 0.45, 0.32, TELA_OSCURA, 10)
        m.tubo((0.95 * lado, 0.62, 3.28), (0.95 * lado, 0.62, 3.36), 0.24, 0.22, FUEGO, 10)
        m.caja((0.5, 0.2, 1.3), (0.62 * lado, 0.45, 2.2), TELA_OSCURA, 0.04)
        for x in (1.7, 2.9, 4.1):
            m.tubo((x * lado, -0.42, -0.7), (x * lado, -0.42, 0.7), 0.15, 0.15, BOMBA, 8)
            m.tubo((x * lado, -0.42, -0.7), (x * lado, -0.42, -1.0), 0.15, 0.03, BOMBA, 8)
            m.caja((0.04, 0.22, 0.5), (x * lado, -0.25, 0.0), METAL)
    return m


def helicoptero():
    m = nueva(LITORAL, 4.4)
    # Fuselaje angosto, dos cabinas escalonadas y la cola.
    m.perfil([(-3.0, -0.25), (-2.9, 0.12), (-2.2, 0.5), (-1.5, 1.0), (0.2, 1.05), (1.6, 0.75), (1.9, 0.15), (0.9, -0.55),
              (-2.2, -0.6)], -0.55, 0.55, TELA, 'x', 0.1)
    m.perfil([(-2.75, 0.14), (-2.1, 0.62), (-1.85, 0.62), (-1.8, 0.2)], -0.57, 0.57, VIDRIO, 'x', 0.03)
    m.perfil([(-1.75, 0.4), (-1.4, 1.03), (-0.75, 1.06), (-0.6, 0.45)], -0.57, 0.57, VIDRIO, 'x', 0.03)
    m.tubo((0, 0.42, 1.5), (0, 0.62, 5.4), 0.42, 0.16, TELA, 10)
    m.caja((0.12, 1.5, 0.75), (0, 1.15, 5.45), TELA, 0.04, girar(x=-0.35))
    m.caja((0.14, 0.45, 0.7), (0, 1.55, 5.6), BANDO, 0.02, girar(x=-0.35))
    m.caja((2.0, 0.08, 0.5), (0, 0.6, 4.6), TELA_OSCURA, 0.02)
    m.tubo((0, 0.5, 3.0), (0, 0.55, 3.7), 0.38, 0.33, BANDO, 10)
    # Motores y mástil.
    for lado in (-1, 1):
        m.tubo((0.42 * lado, 1.1, -0.75), (0.42 * lado, 1.1, 1.3), 0.3, 0.26, TELA_OSCURA, 10)
        m.tubo((0.42 * lado, 1.1, 1.28), (0.55 * lado, 1.12, 1.55), 0.2, 0.18, METAL, 8)
        # Alas cortas con cohetes, y patines.
        m.caja((1.25, 0.1, 0.6), (1.1 * lado, 0.05, 0.0), TELA, 0.02, girar(z=-0.08 * lado))
        m.caja((0.35, 0.12, 0.62), (1.6 * lado, 0.01, 0.0), BANDO, 0.02, girar(z=-0.08 * lado))
        for x in (0.95, 1.45):
            m.tubo((x * lado, -0.2, -0.65), (x * lado, -0.2, 0.55), 0.17, 0.17, BOMBA, 8)
            m.tubo((x * lado, -0.2, -0.67), (x * lado, -0.2, -0.65), 0.12, 0.12, PALA, 8)
        m.tubo((0.5 * lado, -0.5, -1.0), (0.72 * lado, -1.0, -1.0), 0.06, 0.05, METAL, 6)
        m.tubo((0.72 * lado, -1.0, -1.12), (0.72 * lado, -1.0, -0.88), 0.2, 0.2, PALA, 10)
    m.tubo((0, 1.05, 0.0), (0, 1.62, 0.0), 0.16, 0.1, METAL)
    # Ametralladora bajo la nariz.
    m.anillos([(-0.85, 0.16, 0.18), (-0.58, 0.22, 0.24)], (0, 0, -2.3), METAL)
    m.tubo((0, -0.76, -2.4), (0, -0.8, -3.4), 0.05, 0.04, METAL, 6)
    m.caja((0.7, 0.03, 0.7), (0, 1.09, -0.15), BANDO, 0.01)
    return m


def rotor(largo, ancho, palas):
    m = nueva(LITORAL, 1.0)
    m.anillos([(-0.06, 0.2, 0.2), (0.1, 0.14, 0.14)], (0, 0, 0), METAL)
    for i in range(palas):
        m.marco = girar(y=i * math.tau / palas)
        m.caja((largo, 0.04, ancho), (largo / 2 + 0.1, 0.03, 0), PALA, 0, girar(x=0.1))
        m.caja((largo * 0.1, 0.045, ancho), (largo * 0.95 + 0.1, 0.03, 0), BLANCO, 0, girar(x=0.1))
    return m


def avioneta():
    """Fumigadora con bombas: motor redondo, ala baja y cabina alta. El Interior no tiene otra cosa que vuele."""
    m = nueva(INTERIOR, 4.0)
    for desde, hasta, r0, r1, tinte in ((-4.5, -4.1, 0.5, 0.66, LAMINA), (-4.1, -3.2, 0.68, 0.68, OXIDO), (-3.2, -1.2, 0.66, 0.7, TELA),
                                        (-1.2, 1.2, 0.7, 0.55, TELA), (1.2, 4.9, 0.55, 0.16, TELA_CLARA)):
        m.tubo((0, 0, desde), (0, 0, hasta), r0, r1, tinte, 14)
    for i in range(9):
        # Cilindros del motor.
        a = i * math.tau / 9
        m.tubo((0.3 * math.cos(a), 0.3 * math.sin(a), -4.42), (0.58 * math.cos(a), 0.58 * math.sin(a), -4.42), 0.09, 0.09, METAL, 8)
    m.tubo((0, 0, -4.9), (0, 0, -4.45), 0.06, 0.2, CREMA, 12)
    m.tubo((0.5, -0.5, -3.4), (0.62, -0.56, -2.6), 0.1, 0.1, OXIDO, 10)
    # Cabina alta, para ver el surco.
    m.perfil([(-1.0, 0.55), (-0.55, 1.18), (0.25, 1.2), (1.1, 0.5)], -0.34, 0.34, VIDRIO, 'x', 0.05)
    for z in (-0.5, 0.2):
        m.caja((0.72, 0.06, 0.06), (0, 1.17, z), METAL)
    for lado in (-1, 1):
        for x0, x1, z0, z1, w0, w1, y in ((0.5, 5.4, -1.9, -1.8, 1.7, 1.55, -0.38), (0.1, 1.75, 4.1, 4.25, 0.95, 0.75, 0.1)):
            m.pieza([(x * lado, y + dy + (0.05 * (x - x0)), z) for dy in (-0.09, 0.09) for x, z in ((x0, z0), (x1, z1), (x1, z1 + w1), (x0, z0 + w0))],
                    [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], TELA if x1 > 3 else TELA_OSCURA)
        m.caja((1.0, 0.21, 1.6), (4.8 * lado, -0.17, -1.03), BANDO, 0.03, girar(z=0.05 * lado))
        m.caja((0.6, 0.2, 1.62), (2.2 * lado, -0.3, -1.04), OXIDO_CLARO, 0.01, girar(z=0.05 * lado))
        # Tirante del ala, tren fijo y barra de riego.
        m.tubo((0.35 * lado, 0.55, -1.2), (2.9 * lado, -0.18, -1.2), 0.045, 0.045, METAL, 8)
        m.tubo((0.5 * lado, -0.4, -1.8), (1.05 * lado, -1.15, -1.95), 0.07, 0.055, METAL, 8)
        m.tubo((0.95 * lado, -1.15, -1.95), (1.2 * lado, -1.15, -1.95), 0.3, 0.3, PALA, 14)
        m.tubo((0.6 * lado, -0.5, -0.05), (4.9 * lado, -0.3, -0.05), 0.03, 0.03, LAMINA, 6)
        for x in (1.7, 2.8, 3.9):
            m.tubo((x * lado, -0.6 + 0.04 * x, -1.7), (x * lado, -0.6 + 0.04 * x, -0.5), 0.15, 0.15, OXIDO if x == 2.8 else BOMBA, 10)
            m.tubo((x * lado, -0.6 + 0.04 * x, -1.7), (x * lado, -0.6 + 0.04 * x, -1.95), 0.15, 0.03, AMARILLO, 10)
            m.caja((0.36, 0.03, 0.26), (x * lado, -0.6 + 0.04 * x, -0.45), METAL)
            m.caja((0.04, 0.2, 0.4), (x * lado, -0.42 + 0.04 * x, -1.1), METAL)
    m.perfil([(3.7, 0.2), (4.35, 1.45), (4.9, 1.45), (5.0, 0.1)], -0.05, 0.05, TELA, 'x', 0.02)
    m.caja((0.13, 0.42, 0.62), (0, 1.2, 4.6), BANDO, 0.02)
    m.tubo((0, -0.3, 4.6), (0, -0.4, 4.65), 0.12, 0.12, PALA, 10)
    return m


def helice_de_avioneta():
    m = nueva(INTERIOR, 1.0)
    for i in range(3):
        m.marco = girar(z=i * math.tau / 3)
        m.caja((0.17, 1.15, 0.05), (0, 0.65, 0), PALA, 0.02, girar(y=0.35))
        m.caja((0.175, 0.16, 0.055), (0, 1.17, 0), AMARILLO, 0.02, girar(y=0.35))
    return m


def helicoptero_viejo():
    """De carga y panzón, con las puertas abiertas y una ametralladora amarrada al frente."""
    m = nueva(INTERIOR, 3.4)
    m.tramos([(-3.0, _redondo(0.35, -0.42, 0.1)), (-2.6, _redondo(0.75, -0.62, 0.5)), (-1.7, _redondo(0.98, -0.72, 0.98)), (0.9, _redondo(1.0, -0.72, 1.0)),
              (1.7, _redondo(0.7, -0.4, 0.95)), (2.2, _redondo(0.4, 0.05, 0.9))], TELA, 0.0)
    m.tubo((0, 0.5, 1.7), (0, 0.72, 5.5), 0.36, 0.15, TELA_CLARA, 12)
    m.perfil([(4.9, 0.7), (5.55, 1.75), (5.95, 1.75), (5.75, 0.6)], -0.06, 0.06, TELA, 'x', 0.02)
    m.caja((0.15, 0.4, 0.42), (0, 1.55, 5.66), BANDO, 0.02)
    m.caja((2.1, 0.06, 0.45), (0, 0.65, 4.5), OXIDO, 0.02)
    m.tubo((0, 0.56, 2.7), (0, 0.61, 3.3), 0.36, 0.33, BANDO, 12)
    # Frente de vidrio.
    for lado in (-1, 1):
        m.caja((0.62, 0.62, 0.04), (0.36 * lado, 0.55, -2.22), VIDRIO, 0.02, girar(x=0.62))
        m.caja((0.5, 0.3, 0.04), (0.3 * lado, -0.3, -2.86), VIDRIO, 0.02, girar(x=-0.7))
        m.caja((0.04, 0.6, 0.62), (0.955 * lado, 0.4, -1.45), VIDRIO, 0.02)
        # Puerta abierta: el hueco, y la hoja corrida hacia atrás.
        m.caja((0.05, 1.05, 1.35), (0.985 * lado, 0.12, -0.2), color("17140f"), 0.02)
        m.caja((0.06, 1.1, 0.9), (1.06 * lado, 0.12, 0.98), OXIDO_CLARO if lado > 0 else TELA_OSCURA, 0.03)
        m.caja((0.03, 0.3, 0.6), (1.095 * lado, 0.2, 0.98), BANDO, 0.01)
        # Patines.
        for z in (-1.3, 0.8):
            m.tubo((0.7 * lado, -0.6, z), (1.15 * lado, -1.08, z), 0.045, 0.045, METAL, 8)
        m.tubo((1.15 * lado, -1.1, -2.1), (1.15 * lado, -1.1, 1.5), 0.05, 0.05, METAL, 8)
        m.tubo((1.15 * lado, -1.1, -2.1), (1.15 * lado, -0.92, -2.4), 0.05, 0.05, METAL, 8)
        # Cohetera de tubos soldados.
        m.tubo((0.9 * lado, -0.35, 0.05), (1.5 * lado, -0.4, 0.05), 0.04, 0.04, METAL, 8)
        for dx, dy in ((-0.09, 0.09), (0.09, 0.09), (-0.09, -0.09), (0.09, -0.09)):
            m.tubo(((1.5 + dx) * lado, -0.4 + dy, -0.7), ((1.5 + dx) * lado, -0.4 + dy, 0.6), 0.08, 0.08, OXIDO if dx > 0 else BOMBA, 10)
    miliciano(m, 0.8, 0.12, -0.2, sentado=True, cabeza=0)
    m.anillos([(1.0, 0.5, 0.95), (1.25, 0.42, 0.85), (1.42, 0.25, 0.5)], (0, 0, 0.3), TELA_OSCURA)
    m.tubo((0, 1.18, 1.0), (0, 1.22, 1.55), 0.2, 0.17, OXIDO, 12)
    m.tubo((0, 1.3, 0.0), (0, 1.66, 0.0), 0.1, 0.08, METAL, 10)
    m.caja((1.0, 0.03, 0.55), (0, 1.03, -1.1), BANDO, 0.01)
    m.tubo((0, -0.5, -2.5), (0, -0.78, -2.5), 0.05, 0.05, METAL, 8)
    m.caja((0.14, 0.16, 0.55), (0, -0.8, -2.45), METAL, 0.02)
    m.tubo((0, -0.8, -2.7), (0, -0.8, -3.4), 0.035, 0.03, METAL, 10)
    return m


def _ala(m, tramos, tinte):
    """Alas a los dos lados: (x0, x1, z0, z1, fondo0, fondo1, alto, sube)."""
    for lado in (-1, 1):
        for x0, x1, z0, z1, w0, w1, y, sube in tramos:
            m.pieza([(x * lado, y + dy + sube * (x - x0), z) for dy in (-0.09, 0.09) for x, z in ((x0, z0), (x1, z1), (x1, z1 + w1), (x0, z0 + w0))],
                    [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], tinte)


def carguero():
    """Bimotor de ala alta con la rampa abierta: por ahí salta la gente."""
    m = nueva(LITORAL, 6.0)
    for desde, hasta, r0, r1, tinte in ((-6.2, -5.3, 0.35, 0.85, TELA_CLARA), (-5.3, -4.0, 0.85, 1.12, TELA), (-4.0, 2.6, 1.12, 1.12, TELA)):
        m.tubo((0, 0, desde), (0, 0, hasta), r0, r1, tinte, 14)
    m.tubo((0, 0, 2.6), (0, 0.62, 7.2), 1.12, 0.3, TELA, 14)
    m.perfil([(-5.55, 0.42), (-5.05, 0.98), (-4.3, 1.12), (-4.15, 0.6)], -0.66, 0.66, VIDRIO, 'x', 0.06)
    # Rampa abajo y el hueco oscuro.
    m.caja((1.5, 0.9, 0.12), (0, -0.42, 3.3), PALA, 0, girar(x=0.9))
    m.caja((1.4, 0.08, 1.9), (0, -1.28, 3.7), TELA_OSCURA, 0.02, girar(x=0.3))
    _ala(m, ((0.4, 8.2, -2.0, -1.55, 2.0, 1.05, 1.12, 0.015), (0.2, 2.9, 6.3, 6.65, 1.25, 0.8, 0.85, 0.0)), TELA)
    for lado in (-1, 1):
        m.caja((1.3, 0.21, 1.12), (7.5 * lado, 1.23, -1.05), BANDO, 0.03)
        m.caja((1.0, 0.2, 0.4), (4.6 * lado, 1.19, -0.35), BANDO_OSCURO)
        m.tubo((2.7 * lado, 0.95, -2.25), (2.7 * lado, 0.95, -0.4), 0.42, 0.44, TELA_OSCURA, 12)
        m.tubo((2.7 * lado, 0.95, -0.4), (2.7 * lado, 0.98, 1.0), 0.44, 0.14, TELA, 12)
        # Tren recogido a los costados y ventanillas.
        m.tubo((1.02 * lado, -0.75, -0.9), (1.02 * lado, -0.75, 1.3), 0.34, 0.3, TELA_OSCURA, 10)
        for k in range(4):
            m.caja((0.08, 0.26, 0.26), (1.08 * lado, 0.28, -2.9 + k * 1.15), VIDRIO, 0.02)
    m.perfil([(5.4, 0.6), (6.5, 2.75), (7.5, 2.75), (7.45, 0.6)], -0.08, 0.08, TELA, 'x', 0.03)
    m.caja((0.19, 0.65, 0.95), (0, 2.35, 6.95), BANDO, 0.02)
    return m


def helice_de_carguero(tinte):
    m = nueva(LITORAL, 1.0)
    m.tubo((0, 0, -0.3), (0, 0, 0.05), 0.05, 0.2, METAL, 10)
    for i in range(4):
        m.marco = girar(z=i * math.tau / 4)
        m.caja((0.19, 1.3, 0.05), (0, 0.75, 0), PALA, 0.02, girar(y=0.35))
        m.caja((0.195, 0.16, 0.055), (0, 1.32, 0), tinte, 0.02, girar(y=0.35))
    return m


def biplano():
    """Biplano de carga remendado: dos alas, puerta al costado y un motor redondo."""
    m = nueva(INTERIOR, 4.6)
    for desde, hasta, r0, r1, tinte in ((-4.1, -3.6, 0.62, 0.86, LAMINA), (-3.6, -2.7, 0.88, 0.88, OXIDO), (-2.7, -1.7, 0.86, 1.0, TELA),
                                        (-1.7, 1.8, 1.0, 0.98, TELA), (1.8, 6.0, 0.98, 0.24, TELA_CLARA)):
        m.tubo((0, 0, desde), (0, 0, hasta), r0, r1, tinte, 14)
    for i in range(9):
        a = i * math.tau / 9
        m.tubo((0.35 * math.cos(a), 0.35 * math.sin(a), -4.05), (0.7 * math.cos(a), 0.7 * math.sin(a), -4.05), 0.11, 0.11, METAL, 8)
    m.perfil([(-2.5, 0.75), (-2.1, 1.5), (-1.2, 1.55), (-0.7, 0.9)], -0.62, 0.62, VIDRIO, 'x', 0.06)
    for z in (-2.05, -1.25):
        m.caja((1.3, 0.07, 0.07), (0, 1.5, z), METAL)
    _ala(m, ((0.2, 6.6, -1.7, -1.6, 1.75, 1.6, 1.62, 0.02), (0.2, 2.4, 4.9, 5.05, 1.05, 0.8, 0.25, 0.0)), TELA)
    _ala(m, ((0.6, 5.2, -1.5, -1.4, 1.45, 1.3, -0.62, 0.03),), TELA_OSCURA)
    for lado in (-1, 1):
        m.caja((1.1, 0.22, 1.66), (5.95 * lado, 1.74, -0.8), BANDO, 0.03)
        m.caja((0.7, 0.21, 1.68), (3.1 * lado, 1.68, -0.8), OXIDO_CLARO, 0.01)
        # Montantes entre las alas y tren fijo.
        for z in (-1.35, -0.25):
            m.tubo((4.5 * lado, -0.5, z), (4.7 * lado, 1.7, z), 0.05, 0.05, METAL, 6)
        m.tubo((1.0 * lado, -0.6, -1.3), (4.5 * lado, 1.65, -0.8), 0.02, 0.02, METAL, 4)
        m.tubo((0.6 * lado, -0.7, -1.7), (1.2 * lado, -1.45, -1.8), 0.08, 0.06, METAL, 8)
        m.tubo((1.08 * lado, -1.45, -1.8), (1.34 * lado, -1.45, -1.8), 0.36, 0.36, PALA, 14)
        for k in range(3):
            m.caja((0.08, 0.3, 0.3), (0.97 * lado, 0.25, -0.6 + k * 0.7), VIDRIO, 0.02)
    m.caja((0.1, 1.2, 0.95), (-0.93, -0.05, 1.75), PALA, 0.01)
    m.perfil([(4.3, 0.3), (5.1, 2.2), (6.0, 2.2), (6.1, 0.1)], -0.06, 0.06, TELA, 'x', 0.02)
    m.caja((0.15, 0.55, 0.8), (0, 1.85, 5.55), BANDO, 0.02)
    m.tubo((0, -0.35, 5.7), (0, -0.5, 5.75), 0.16, 0.16, PALA, 10)
    return m


def paracaidas():
    """Tela de gajos con un hueco arriba y las cuerdas hasta los hombros. El suelo está en y = 0."""
    m = nueva(LITORAL, 3.0)
    gajos = 12
    perfil = [(0.28, 5.75), (1.1, 5.6), (1.85, 5.05), (2.2, 4.3)]
    for i in range(gajos):
        a, b = i * math.tau / gajos, (i + 1) * math.tau / gajos
        tinte = BANDO if i % 3 == 0 else (TELA_CLARA if i % 3 == 1 else BLANCO)
        for (r0, y0), (r1, y1) in zip(perfil, perfil[1:]):
            q = [(r * math.cos(t), y, r * math.sin(t)) for r, y, t in ((r0, y0, a), (r0, y0, b), (r1, y1, b), (r1, y1, a))]
            m.pieza(q + [(x * 0.97, y - 0.05, z * 0.97) for x, y, z in q],
                    [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], tinte)
        m.tubo((2.18 * math.cos(a), 4.3, 2.18 * math.sin(a)), (0.2 * math.copysign(1, math.cos(a)), 1.5, 0.05), 0.012, 0.012, BLANCO, 3)
    return m


def _redondo(ancho, abajo, arriba):
    """Corte de panza redonda, con el centro a media altura."""
    medio, alto = (abajo + arriba) / 2, (arriba - abajo) / 2
    return [(ancho * math.copysign(abs(math.cos(a)) ** 0.7, math.cos(a)), medio + alto * math.copysign(abs(math.sin(a)) ** 0.7, math.sin(a)))
            for a in (math.tau * (i + 0.5) / 14 for i in range(14))]


def crear():
    limpiar()
    avion().objeto("cuerpo")
    exportar("unidades/avion.glb", camuflaje=True)
    limpiar()
    helicoptero().objeto("cuerpo")
    rotor(4.4, 0.3, 5).objeto("rotor")
    rotor(0.85, 0.14, 4).objeto("rotor_cola")
    exportar("unidades/helicoptero.glb", camuflaje=True)
    limpiar()
    avioneta().objeto("cuerpo")
    helice_de_avioneta().objeto("helice", lugar=(0, 0, -4.75))
    exportar("unidades/avion_interior.glb", camuflaje=True)
    limpiar()
    helicoptero_viejo().objeto("cuerpo")
    # Dos palas anchas: desde arriba no se confunde con el otro.
    rotor(4.8, 0.46, 2).objeto("rotor")
    rotor(0.85, 0.18, 2).objeto("rotor_cola")
    exportar("unidades/helicoptero_interior.glb", camuflaje=True)
    limpiar()
    carguero().objeto("cuerpo")
    helice_de_carguero(BLANCO).objeto("helice", lugar=(2.7, 0.95, -2.35))
    paracaidas().objeto("paracaidas", lugar=(0, 40, 0))
    exportar("unidades/carguero_aereo.glb", camuflaje=True)
    limpiar()
    biplano().objeto("cuerpo")
    helice_de_carguero(AMARILLO).objeto("helice", lugar=(0, 0, -4.35))
    exportar("unidades/carguero_aereo_interior.glb", camuflaje=True)
