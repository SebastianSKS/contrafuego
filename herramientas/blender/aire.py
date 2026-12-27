"""Lo que vuela tripulado: el avión de ataque y el helicóptero.

Miran hacia -Z, como los vehículos. Las hélices van aparte para que giren.
"""
import math

from comun import BANDO, BANDO_OSCURO, TELA, TELA_CLARA, TELA_OSCURA, Malla, color, exportar, girar, limpiar

METAL = color("2c3033")
VIDRIO = color("33474d")
FUEGO = color("d9a35a")
BOMBA = color("6b6f45")
PALA = color("26292a")
BLANCO = color("cfcabb")


def avion():
    """Avión de ataque de ala recta y dos motores, con las bombas bajo las alas."""
    m = Malla()
    m.camuflaje = 4.0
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
    m = Malla()
    m.camuflaje = 2.6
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
    m = Malla()
    m.anillos([(-0.06, 0.2, 0.2), (0.1, 0.14, 0.14)], (0, 0, 0), METAL)
    for i in range(palas):
        m.marco = girar(y=i * math.tau / palas)
        m.caja((largo, 0.04, ancho), (largo / 2 + 0.1, 0.03, 0), PALA, 0, girar(x=0.1))
        m.caja((largo * 0.1, 0.045, ancho), (largo * 0.95 + 0.1, 0.03, 0), BLANCO, 0, girar(x=0.1))
    return m


def crear():
    limpiar()
    avion().objeto("cuerpo")
    exportar("unidades/avion.glb", camuflaje=True)
    limpiar()
    helicoptero().objeto("cuerpo")
    rotor(4.4, 0.3, 5).objeto("rotor")
    rotor(0.85, 0.14, 4).objeto("rotor_cola")
    exportar("unidades/helicoptero.glb", camuflaje=True)
