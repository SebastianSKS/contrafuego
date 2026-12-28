"""El dron: cuatro brazos, hélices aparte para que giren y la carga colgada abajo.

Está hecho al doble de su tamaño real: a la distancia de la cámara, uno fiel no se vería.
"""
import math

from comun import BANDO, INTERIOR, LITORAL, TELA_CLARA, color, de_vehiculo, exportar, girar, limpiar

CARBON = color("2b2e30")
MOTOR = color("55595b")
CARGA = color("6b6f45")
OJIVA = color("8a5a33")
LENTE = color("4f8f98")
BRAZO = 0.42
MADERA = color("9a7a4c")
TUBO = color("a5a195")
CINTA = color("8a7038")
BOTELLA = color("4b5c40")


def nueva(ejercito):
    m = de_vehiculo(ejercito, 1.0)
    m.rincones, m.polvo = 0.2, None
    m.de_metal(MOTOR)
    m.de_vidrio(LENTE)
    return m


def cuerpo():
    m = nueva(LITORAL)
    m.caja((0.26, 0.1, 0.46), (0, 0, 0), CARBON, 0.03)
    # Batería con el color del bando: es lo que se ve desde arriba.
    m.caja((0.22, 0.09, 0.32), (0, 0.09, 0.02), BANDO, 0.02)
    m.caja((0.23, 0.02, 0.05), (0, 0.14, 0.02), CARBON)
    m.caja((0.14, 0.05, 0.12), (0, 0.1, -0.2), TELA_CLARA, 0.02)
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


def helice(tinte=CARBON, ejercito=LITORAL):
    m = nueva(ejercito)
    m.tubo((0, 0, 0), (0, 0.03, 0), 0.03, 0.02, MOTOR, 6)
    for giro in (0.0, math.pi):
        m.marco = girar(y=giro)
        m.caja((0.27, 0.012, 0.05), (0.14, 0.018, 0), tinte, 0, girar(x=0.25))
    return m


def cuerpo_casero():
    """Tabla, tubo de plástico, cinta y una botella llena de pólvora."""
    m = nueva(INTERIOR)
    m.caja((0.24, 0.03, 0.5), (0, 0, 0), MADERA, 0.006)
    m.caja((0.2, 0.1, 0.28), (0, 0.08, 0.05), BANDO, 0.015)
    m.caja((0.21, 0.105, 0.05), (0, 0.08, 0.05), CINTA, 0.01)
    m.caja((0.12, 0.05, 0.12), (0, 0.045, -0.17), color("3f6a4a"), 0.006)
    m.caja((0.08, 0.08, 0.07), (0, 0.03, -0.27), CARBON, 0.012)
    m.tubo((0, 0.03, -0.3), (0, 0.03, -0.33), 0.03, 0.028, LENTE, 10)
    for x in (-1, 1):
        # Dos tubos paralelos en vez de cruz: se distingue del otro desde arriba.
        m.tubo((BRAZO * x, 0.02, -BRAZO), (BRAZO * x, 0.02, BRAZO), 0.032, 0.032, TUBO, 10)
        m.tubo((0.0, 0.02, 0.2 * x), (BRAZO, 0.02, 0.2 * x), 0.028, 0.028, TUBO, 8)
        m.tubo((0.0, 0.02, 0.2 * x), (-BRAZO, 0.02, 0.2 * x), 0.028, 0.028, TUBO, 8)
        for z in (-1, 1):
            m.tubo((BRAZO * x, 0.0, BRAZO * z), (BRAZO * x, 0.09, BRAZO * z), 0.05, 0.045, MOTOR, 10)
            m.tubo((BRAZO * x, 0.02, 0.26 * z), (BRAZO * x, 0.02, 0.32 * z), 0.037, 0.037, CINTA, 10)
        m.tubo((BRAZO * x, 0.0, 0.1), (BRAZO * x * 1.08, -0.19, 0.1), 0.014, 0.012, TUBO, 6)
    m.tubo((0, -0.11, 0.2), (0, -0.11, -0.12), 0.075, 0.075, BOTELLA, 12)
    m.tubo((0, -0.11, -0.12), (0, -0.11, -0.22), 0.075, 0.03, BOTELLA, 12)
    m.tubo((0, -0.11, -0.22), (0, -0.11, -0.3), 0.032, 0.032, OJIVA, 10)
    for z in (0.12, -0.05):
        m.tubo((0, -0.11, z), (0, -0.11, z - 0.03), 0.08, 0.08, CINTA, 12)
    m.tubo((-0.06, 0.1, 0.2), (-0.1, 0.42, 0.28), 0.008, 0.006, MOTOR, 5)
    return m


def crear():
    limpiar()
    cuerpo().objeto("cuerpo")
    helice().objeto("helice")
    exportar("unidades/dron.glb", camuflaje=True)
    limpiar()
    cuerpo_casero().objeto("cuerpo")
    helice(color("b5532f"), INTERIOR).objeto("helice")
    exportar("unidades/dron_interior.glb", camuflaje=True)
