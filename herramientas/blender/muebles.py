"""Lo que hay dentro de las casas y bodegas: se ve al abrirlas.

Van en el mismo archivo que el resto del entorno. El frente mira hacia +Z y la
espalda, que va contra el muro, queda en z = 0.
"""
import math
import random

from comun import Malla, color, tono

MADERA = color("6b4a30")
MADERA_CLARA = color("9a7650")
CARTON = color("a5825a")
BLANCO = color("cfcabd")
METAL = color("7c8386")
OSCURO = color("26282a")
TELA_ROJA = color("8b3a34")
TELA_AZUL = color("40596e")
TELA_CREMA = color("c9b48c")
COLCHON = color("b9b2a2")
ROSA = color("b3486a")
CERA = color("e2c987")
CONCRETO = color("8a867c")


def pisos():
    # Mosaico de pasta: dos tonos en damero, con alguna pieza rota.
    for nombre, a, b, rota in (("piso_mosaico", color("b7a78a"), color("8a5546"), 2), ("piso_mosaico_verde", color("b4b19c"), color("5d7264"), 1)):
        m = Malla()
        for i in range(2):
            for k in range(2):
                tinte = a if (i + k) % 2 == 0 else b
                hundido = 0.02 if i * 2 + k == rota else 0.0
                m.caja((0.485, 0.1, 0.485), (-0.25 + i * 0.5, 0.05 - hundido, -0.25 + k * 0.5), tono(tinte, 0.85 if hundido else 1.0))
        m.objeto(nombre)


def sala():
    m = Malla()
    m.caja((1.9, 0.4, 0.85), (0, 0.24, 0.45), tono(TELA_ROJA, 0.8), 0.05)
    m.caja((1.9, 0.55, 0.24), (0, 0.62, 0.14), TELA_ROJA, 0.06)
    for x in (-0.86, 0.86):
        m.caja((0.2, 0.62, 0.85), (x, 0.36, 0.45), TELA_ROJA, 0.05)
    for x in (-0.38, 0.38):
        m.caja((0.72, 0.16, 0.62), (x, 0.5, 0.54), tono(TELA_ROJA, 1.15), 0.05)
    m.caja((0.4, 0.38, 0.14), (0.5, 0.72, 0.34), TELA_CREMA, 0.05)
    m.objeto("mueble_sillon")

    m = Malla()
    m.caja((1.3, 0.5, 0.42), (0, 0.27, 0.22), MADERA, 0.02)
    m.caja((0.74, 0.52, 0.42), (0, 0.79, 0.22), OSCURO, 0.03)
    m.caja((0.56, 0.38, 0.03), (-0.04, 0.8, 0.44), color("4d6068"))
    m.tubo((0.05, 1.05, 0.2), (0.3, 1.5, 0.2), 0.012, 0.008, METAL, 4)
    m.tubo((-0.05, 1.05, 0.2), (-0.28, 1.45, 0.2), 0.012, 0.008, METAL, 4)
    m.objeto("mueble_tele")

    # Repisa con veladoras y flores.
    m = Malla()
    m.caja((0.9, 0.72, 0.4), (0, 0.38, 0.2), MADERA_CLARA, 0.02)
    m.caja((1.0, 0.03, 0.46), (0, 0.76, 0.21), BLANCO)
    m.caja((0.42, 0.55, 0.05), (0, 1.06, 0.06), color("b08a3a"), 0.02)
    m.caja((0.32, 0.44, 0.03), (0, 1.06, 0.1), color("5a7f86"))
    for x in (-0.36, -0.24, 0.24, 0.36):
        m.tubo((x, 0.78, 0.28), (x, 0.92, 0.28), 0.035, 0.035, TELA_ROJA if x < 0 else CERA, 6)
    azar = random.Random(5)
    for x in (-0.33, 0.33):
        for _ in range(7):
            m.caja((0.07, 0.07, 0.07), (x + azar.uniform(-0.1, 0.1), 1.0 + azar.uniform(0, 0.16), 0.14 + azar.uniform(-0.05, 0.05)), ROSA if azar.random() < 0.6 else CERA)
    m.objeto("mueble_altar")


def cocina():
    m = Malla()
    m.caja((1.3, 0.05, 0.85), (0, 0.76, 0), MADERA_CLARA, 0.02)
    m.caja((1.1, 0.012, 0.6), (0, 0.79, 0), color("a8433c"))
    for x in (-0.56, 0.56):
        for z in (-0.34, 0.34):
            m.caja((0.07, 0.74, 0.07), (x, 0.37, z), MADERA)
    for x, z, s in ((-0.32, 0.72, 1), (0.34, 0.76, 1), (0.05, -0.74, -1)):
        m.caja((0.42, 0.04, 0.4), (x, 0.45, z), MADERA, 0.01)
        m.caja((0.42, 0.45, 0.04), (x, 0.7, z + 0.2 * s), MADERA, 0.01)
        for a in (-0.17, 0.17):
            for b in (-0.16, 0.16):
                m.caja((0.04, 0.44, 0.04), (x + a, 0.22, z + b), MADERA)
    m.tubo((0.15, 0.79, 0.05), (0.15, 0.93, 0.05), 0.1, 0.12, METAL, 8)
    m.objeto("mueble_mesa")

    m = Malla()
    m.caja((0.76, 0.88, 0.62), (0, 0.46, 0.32), BLANCO, 0.02)
    m.caja((0.76, 0.22, 0.05), (0, 1.0, 0.03), BLANCO)
    m.caja((0.56, 0.36, 0.02), (0, 0.4, 0.635), OSCURO)
    for x in (-0.19, 0.19):
        for z in (0.18, 0.46):
            m.tubo((x, 0.9, z), (x, 0.925, z), 0.09, 0.09, OSCURO, 8)
    m.tubo((0.19, 0.92, 0.2), (0.19, 1.12, 0.2), 0.12, 0.13, color("51707a"), 8)
    # El tanque de gas va al lado.
    m.tubo((0.62, 0.02, 0.3), (0.62, 0.95, 0.3), 0.17, 0.17, METAL, 8)
    m.tubo((0.62, 0.95, 0.3), (0.62, 1.06, 0.3), 0.1, 0.07, METAL, 8)
    m.objeto("mueble_estufa")

    m = Malla()
    m.caja((0.74, 1.62, 0.66), (0, 0.83, 0.34), BLANCO, 0.04)
    m.caja((0.76, 0.02, 0.04), (0, 1.15, 0.67), OSCURO)
    for y in (0.95, 1.32):
        m.caja((0.03, 0.24, 0.04), (-0.28, y, 0.69), METAL)
    for x, y, tinte in ((0.1, 1.42, TELA_ROJA), (0.22, 1.3, CERA), (-0.02, 0.85, TELA_AZUL)):
        m.caja((0.09, 0.07, 0.012), (x, y, 0.678), tinte)
    m.objeto("mueble_refri")


def recamara():
    m = Malla()
    m.caja((1.5, 0.26, 2.0), (0, 0.2, 1.02), MADERA, 0.02)
    m.caja((1.44, 0.2, 1.92), (0, 0.42, 1.02), COLCHON, 0.05)
    m.caja((1.52, 0.1, 1.25), (0, 0.5, 1.4), TELA_AZUL, 0.04)
    m.caja((1.5, 0.75, 0.07), (0, 0.55, 0.04), MADERA, 0.02)
    for x in (-0.36, 0.36):
        m.caja((0.56, 0.13, 0.36), (x, 0.57, 0.36), BLANCO, 0.05)
    m.objeto("mueble_cama")

    m = Malla()
    m.caja((1.4, 1.75, 0.55), (0, 0.9, 0.29), MADERA, 0.02)
    m.caja((0.62, 1.5, 0.03), (-0.34, 0.95, 0.575), MADERA_CLARA, 0.01)
    # La otra puerta quedó abierta.
    m.caja((0.62, 1.5, 0.02), (0.34, 0.95, 0.565), OSCURO)
    m.caja((0.03, 1.5, 0.58), (0.67, 0.95, 0.86), MADERA_CLARA, 0.01)
    for x, tinte in ((0.16, TELA_ROJA), (0.3, TELA_CREMA), (0.44, TELA_AZUL)):
        m.caja((0.1, 0.85, 0.02), (x, 1.15, 0.58), tinte)
    m.objeto("mueble_ropero")


def bodega():
    azar = random.Random(8)
    m = Malla()
    for z in (-0.42, 0.0, 0.42):
        m.caja((1.2, 0.05, 0.14), (0, 0.13, z), MADERA_CLARA)
        m.caja((1.2, 0.08, 0.08), (0, 0.05, z), MADERA)
    for nivel in range(3):
        for i in range(2):
            for k in range(2):
                if nivel == 2 and i + k != 1:
                    continue
                m.caja((0.55, 0.36, 0.48), (-0.29 + i * 0.58, 0.35 + nivel * 0.37, -0.25 + k * 0.5),
                       tono(CARTON, azar.uniform(0.85, 1.1)), 0.015)
    m.objeto("bodega_tarima")

    m = Malla()
    for x in (-1.45, 0.0, 1.45):
        for z in (-0.35, 0.35):
            m.caja((0.07, 1.9, 0.07), (x, 0.95, z), color("b0622d"))
    for y in (0.15, 0.95, 1.7):
        m.caja((3.0, 0.05, 0.8), (0, y, 0), METAL)
        for i in range(5):
            if azar.random() < 0.8:
                alto = azar.uniform(0.25, 0.5)
                m.caja((0.48, alto, 0.6), (-1.16 + i * 0.58, y + 0.03 + alto / 2, 0),
                       tono([CARTON, TELA_AZUL, CARTON, TELA_CREMA][azar.randrange(4)], azar.uniform(0.8, 1.05)), 0.015)
    m.objeto("bodega_anaquel")

    m = Malla()
    for x, z in ((-0.35, 0.1), (0.3, -0.2), (0.1, 0.45)):
        m.tubo((x, 0.0, z), (x, 0.88, z), 0.28, 0.28, TELA_AZUL if x < 0.2 else TELA_ROJA, 10)
        for y in (0.3, 0.6):
            m.tubo((x, y, z), (x, y + 0.03, z), 0.295, 0.295, OSCURO, 10)
    m.objeto("bodega_tambos")


def crear():
    pisos()
    sala()
    cocina()
    recamara()
    bodega()
