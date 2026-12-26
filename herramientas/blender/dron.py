"""El dron: cuatro brazos, hélices aparte para que giren y la carga colgada abajo.

Está hecho al doble de su tamaño real: a la distancia de la cámara, uno fiel no se vería.
"""
import math

from comun import BANDO, Malla, color, exportar, girar, limpiar

CARBON = color("2b2e30")
MOTOR = color("55595b")
CARGA = color("6b6f45")
OJIVA = color("8a5a33")
LENTE = color("4f8f98")
BRAZO = 0.42


def cuerpo():
    m = Malla()
    m.caja((0.26, 0.1, 0.46), (0, 0, 0), CARBON, 0.03)
    # Batería con el color del bando: es lo que se ve desde arriba.
    m.caja((0.22, 0.09, 0.32), (0, 0.09, 0.02), BANDO, 0.02)
    m.caja((0.23, 0.02, 0.05), (0, 0.14, 0.02), CARBON)
    m.caja((0.1, 0.09, 0.08), (0, 0.0, -0.26), CARBON, 0.012)
    m.tubo((0, 0, -0.29), (0, 0, -0.32), 0.032, 0.028, LENTE)
    for x in (-1, 1):
        for z in (-1, 1):
            punta = (BRAZO * x, 0.03, BRAZO * z)
            m.tubo((0.08 * x, 0.01, 0.12 * z), punta, 0.032, 0.026, CARBON, 6)
            m.tubo((punta[0], 0, punta[2]), (punta[0], 0.09, punta[2]), 0.05, 0.045, MOTOR)
            m.tubo((punta[0], 0.0, punta[2]), (punta[0] * 1.05, -0.17, punta[2] * 1.05), 0.014, 0.01, CARBON, 4)
    m.tubo((0, -0.12, 0.22), (0, -0.12, -0.16), 0.065, 0.065, CARGA)
    m.tubo((0, -0.12, -0.16), (0, -0.12, -0.34), 0.065, 0.012, OJIVA)
    m.tubo((0.05, 0.1, 0.18), (0.07, 0.36, 0.26), 0.01, 0.007, CARBON, 4)
    return m


def helice():
    m = Malla()
    m.tubo((0, 0, 0), (0, 0.03, 0), 0.03, 0.02, MOTOR, 6)
    for giro in (0.0, math.pi):
        m.marco = girar(y=giro)
        m.caja((0.27, 0.012, 0.05), (0.14, 0.018, 0), CARBON, 0, girar(x=0.25))
    return m


def crear():
    limpiar()
    cuerpo().objeto("cuerpo")
    helice().objeto("helice")
    exportar("unidades/dron.glb")
