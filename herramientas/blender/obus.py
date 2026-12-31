"""Obús montado en un camión: cabina adelante y un cañón largo que apunta al cielo."""
import math

from comun import BANDO, BANDO_OSCURO, TELA, TELA_CLARA, TELA_OSCURA, color, exportar, girar, limpiar, marca, mover, tono
from guerra import En, bulto, caja_estiba, franjas, franjas_de_techo, guardabarros, placa, red, sitio
from ligeros import BAJOS, FARO, LONA, METAL, ROJO, VERDE, VERDES, VIDRIO, guardia, nueva, rueda

LATON = color("a5823f")
GRANADA = color("4f5638")
TORRETA = (0, 1.12, 1.2)
# Grados que se levanta el cañón. Desde arriba se distingue así de cualquier tanque.
ALZA = math.radians(38)
LARGO = 3.3


def casco():
    m = nueva(2.4)
    for lado in (-1, 1):
        m.caja((0.13, 0.2, 4.5), (0.34 * lado, 0.66, 0.0), BAJOS)
        guardabarros(m, 0.86 * lado, -1.6, 0.44, 0.2)
        for z in (0.75, 1.7):
            guardabarros(m, 0.86 * lado, z, 0.44, 0.2)
        # Cajones de granadas a los costados.
        m.caja((0.4, 0.46, 0.8), (0.76 * lado, 0.84, -0.42), TELA_OSCURA, 0.025)
        with En(m, placa(0.965 * lado, 0.86, -0.42, math.pi / 2 * lado)):
            franjas(m, 0.5, 0.18)
        # Patas que clava al disparar.
        m.tubo((0.55 * lado, 0.9, 2.2), (0.86 * lado, 0.16, 2.42), 0.07, 0.07, METAL, 6)
        m.caja((0.36, 0.08, 0.34), (0.88 * lado, 0.12, 2.42), METAL, 0.015)
        m.caja((0.14, 0.1, 0.05), (0.7 * lado, 0.8, 2.27), ROJO)
        m.caja((0.28, 0.16, 0.06), (0.62 * lado, 0.92, -2.33), FARO, 0.015)
        m.caja((0.09, 0.3, 0.06), (1.0 * lado, 1.55, -2.1), METAL, 0.012)
    # Cabina blindada de ventanas chicas.
    m.perfil([(-2.3, 0.66), (-2.34, 1.18), (-2.0, 1.92), (-0.98, 1.95), (-0.92, 0.66)], -0.9, 0.9, TELA, 'x', 0.04)
    for x in (-0.42, 0.42):
        m.caja((0.66, 0.4, 0.04), (x, 1.56, -2.19), VIDRIO, 0.015, girar(x=0.43))
    for lado in (-1, 1):
        m.caja((0.03, 0.34, 0.6), (0.905 * lado, 1.5, -1.5), VIDRIO, 0.01)
        m.caja((0.03, 0.44, 0.7), (0.905 * lado, 1.02, -1.5), TELA_OSCURA, 0.012)
    for i in range(4):
        m.caja((0.9, 0.035, 0.03), (0, 0.98 + i * 0.07, -2.35), TELA_CLARA)
    m.caja((1.8, 0.2, 0.16), (0, 0.66, -2.36), METAL, 0.03)
    franjas_de_techo(m, 0, 1.945, -1.62, 0.76, 0.32)
    with En(m, sitio(0, 2.04, -1.16, 0, 0.02)):
        bulto(m, 1.4, 0.1, LONA, 5)
    with En(m, sitio(0, 1.99, -1.5)):
        red(m, 1.5, 0.9, 0.18, 0.13, 0.0, 49, VERDES)
    # Plataforma.
    m.caja((1.7, 0.12, 3.1), (0, 1.06, 0.72), TELA_OSCURA, 0.02)
    m.caja((1.72, 0.16, 0.12), (0, 0.74, 2.3), METAL, 0.02)
    for i in range(4):
        m.tubo((-0.6 + i * 0.17, 1.12, -0.62), (-0.6 + i * 0.17, 1.56, -0.62), 0.07, 0.07, GRANADA, 8)
        m.tubo((-0.6 + i * 0.17, 1.56, -0.62), (-0.6 + i * 0.17, 1.74, -0.62), 0.07, 0.012, GRANADA, 8)
    for i in range(3):
        m.tubo((0.25 + i * 0.18, 1.12, -0.62), (0.25 + i * 0.18, 1.6, -0.62), 0.075, 0.075, LATON, 8)
    return m


def boca():
    """Dónde termina el cañón, respecto a la torreta."""
    return (0, 0.62 + math.sin(ALZA) * LARGO, 0.3 - math.cos(ALZA) * LARGO)


def torreta():
    m = nueva(2.4)
    m.anillos([(-0.03, 0.62, 0.62), (0.08, 0.58, 0.58)], (0, 0, 0), METAL)
    for lado in (-1, 1):
        # Muñones que sostienen el cañón.
        m.perfil([(-0.3, 0.06), (0.62, 0.06), (0.5, 0.78), (0.14, 0.86)], 0.26 * lado, 0.36 * lado, TELA, 'x', 0.015)
        m.caja((0.44, 0.56, 0.05), (0.52 * lado, 0.46, -0.3), TELA_OSCURA, 0.015, girar(y=0.25 * lado))
        m.caja((0.4, 0.14, 0.04), (0.52 * lado, 0.7, -0.33), BANDO, 0.01, girar(y=0.25 * lado))
    guardado = m.marco
    m.marco = mover(0, 0.62, 0.3) @ girar(x=ALZA)
    m.caja((0.34, 0.36, 0.7), (0, 0, 0.12), METAL, 0.03)
    m.caja((0.3, 0.16, 1.7), (0, -0.17, -0.7), TELA_OSCURA, 0.02)
    m.tubo((0, 0.17, 0.1), (0, 0.17, -1.2), 0.065, 0.065, METAL, 8)
    m.tubo((0, 0, -0.2), (0, 0, -1.5), 0.12, 0.105, TELA, 10)
    m.tubo((0, 0, -1.45), (0, 0, -LARGO + 0.3), 0.09, 0.078, TELA_OSCURA, 10)
    m.tubo((0, 0, -LARGO + 0.34), (0, 0, -LARGO), 0.14, 0.13, METAL, 8)
    m.tubo((0, 0, -LARGO + 0.24), (0, 0, -LARGO + 0.16), 0.16, 0.16, METAL, 8)
    m.marco = guardado
    # Quien lo maneja, sentado a la izquierda.
    m.caja((0.3, 0.12, 0.34), (-0.6, 0.34, 0.42), METAL, 0.02)
    guardia(m, -0.6, 0.62, 0.46)
    for dx in (-0.1, 0.1):
        m.tubo((-0.6 + dx, 0.44, 0.4), (-0.6 + dx, 0.4, 0.04), 0.09, 0.075, TELA_OSCURA, 10)
        m.tubo((-0.6 + dx, 0.4, 0.06), (-0.6 + dx, 0.06, 0.02), 0.07, 0.06, TELA_OSCURA, 10)
    m.anillos([(0.56, 0.12, 0.12), (0.59, 0.12, 0.12)], (-0.44, 0, 0.06), tono(METAL, 1.3))
    return m


def crear():
    limpiar()
    casco().objeto("casco")
    nodo = torreta().objeto("torreta", lugar=TORRETA)
    marca("boca", boca(), nodo)
    rueda(0.42, 0.28).objeto("rueda")
    exportar("unidades/obus.glb", camuflaje=True)
