"""Los soldados: una malla con esqueleto por tipo y sus animaciones.

Cada animación es una función del tiempo que dice dónde van cadera, torso, pies y arma;
brazos y piernas se resuelven solos para que manos y pies lleguen a su sitio.
"""
import math

import bpy
from mathutils import Matrix, Vector

from comun import (A_BLENDER, BANDO, BANDO_OSCURO, TELA, TELA_CLARA, TELA_OSCURA, Malla, color, exportar,
                   girar, limpiar, mover, tono)

UNIFORME = TELA
UNIFORME_OSCURO = TELA_OSCURA
CHALECO = color("4b4a3a")
CORREA = color("33342b")
PIEL = color("b08262")
METAL = color("26292d")
POLIMERO = color("3a3d3b")
BOTA = color("38322c")
LENTE = color("1c2a33")
COHETE = color("8a5a33")
CAJA_MUNICION = color("5c6142")
BLANCO = color("e4e0d2")
HIERBA = color("6d6a3a")
HIERBA_SECA = color("93824f")
PANTALLA = color("4f8f98")
MANGO = color("9a7a4c")
ACERO = color("8a9094")
AMARILLO = color("d2a63a")

# El Mando Interior: ropa de civil, pechera de lona y cartuchos a la vista.
MEZCLILLA = color("4a5560")
GAMUZA = color("6e5a41")
CUERO = color("4a3423")
MADERA = color("7b4f2c")
LATON = color("b08d45")

CUADROS = 30
PELVIS = Vector((0, 0.9, 0))
CINTURA = Vector((0, 0.95, 0))
CUELLO = Vector((0, 1.44, 0))
HOMBRO_X, HOMBRO_Y = 0.225, 1.38
BRAZO, ANTEBRAZO = 0.30, 0.36
CADERA_X = 0.1
MUSLO, CANILLA = 0.40, 0.38
TOBILLO = 0.12
# Donde queda la empuñadura del arma al construirla. Luego cada animación la mueve.
ARMA = Vector((0, 1.2, -0.4))
# Metros por ciclo de carrera. El juego usa el mismo número para no patinar.
ZANCADA = 1.9
PASO_ARRASTRE = 0.9
PASO_PRESO = 1.3


# --- Armas, con la empuñadura en el origen ---

def fusil(m):
    m.caja((0.05, 0.13, 0.2), (0, 0.04, 0.21), POLIMERO, 0.01)
    m.caja((0.045, 0.05, 0.12), (0, 0.075, 0.07), METAL)
    m.caja((0.06, 0.12, 0.27), (0, 0.065, -0.08), METAL, 0.01)
    m.caja((0.045, 0.12, 0.05), (0, -0.03, 0), POLIMERO)
    m.caja((0.04, 0.2, 0.075), (0, -0.06, -0.13), METAL, 0, girar(x=0.2))
    m.caja((0.07, 0.09, 0.28), (0, 0.07, -0.34), POLIMERO, 0.012)
    m.tubo((0, 0.075, -0.45), (0, 0.075, -0.68), 0.017, 0.017, METAL, 6)
    m.tubo((0, 0.075, -0.66), (0, 0.075, -0.75), 0.028, 0.028, METAL, 6)
    m.tubo((0, 0.16, -0.02), (0, 0.16, -0.16), 0.03, 0.034, POLIMERO)


def fusil_viejo(m):
    """Madera y cargador curvo. Mide lo mismo que el otro."""
    m.caja((0.045, 0.12, 0.24), (0, 0.025, 0.2), MADERA, 0.012, girar(x=0.12))
    m.caja((0.055, 0.1, 0.32), (0, 0.065, -0.05), METAL, 0.01)
    m.caja((0.04, 0.12, 0.05), (0, -0.03, 0.02), MADERA)
    m.caja((0.04, 0.13, 0.075), (0, -0.04, -0.12), METAL, 0, girar(x=-0.15))
    m.caja((0.04, 0.11, 0.07), (0, -0.13, -0.155), METAL, 0, girar(x=-0.45))
    m.caja((0.06, 0.075, 0.22), (0, 0.07, -0.32), MADERA, 0.012)
    m.tubo((0, 0.075, -0.42), (0, 0.075, -0.75), 0.016, 0.016, METAL, 6)
    m.tubo((0, 0.115, -0.24), (0, 0.115, -0.46), 0.014, 0.014, METAL, 6)
    m.caja((0.015, 0.06, 0.02), (0, 0.12, -0.68), METAL)


def ametralladora(m):
    m.caja((0.07, 0.16, 0.26), (0, 0.03, 0.24), POLIMERO, 0.015)
    m.caja((0.11, 0.17, 0.42), (0, 0.06, -0.08), METAL, 0.012)
    m.caja((0.05, 0.12, 0.06), (0, -0.06, 0.02), POLIMERO)
    m.caja((0.13, 0.05, 0.24), (0, 0.17, -0.1), POLIMERO, 0.01)
    m.caja((0.2, 0.22, 0.2), (-0.12, -0.1, -0.14), CAJA_MUNICION, 0.015)
    m.caja((0.1, 0.11, 0.26), (0, 0.06, -0.42), POLIMERO, 0.012)
    m.tubo((0, 0.08, -0.54), (0, 0.08, -1.0), 0.03, 0.026, METAL)
    m.tubo((0, 0.08, -0.98), (0, 0.08, -1.1), 0.042, 0.042, METAL)
    for lado in (-1, 1):
        m.tubo((0.02 * lado, 0.04, -0.8), (0.1 * lado, -0.2, -0.88), 0.014, 0.014, METAL, 5)


def lanzacohetes(m):
    m.tubo((0, 0.2, 0.5), (0, 0.2, -0.62), 0.078, 0.078, CHALECO)
    m.tubo((0, 0.2, 0.46), (0, 0.2, 0.66), 0.078, 0.13, METAL)
    m.tubo((0, 0.2, -0.56), (0, 0.2, -0.66), 0.095, 0.095, METAL)
    m.tubo((0, 0.2, -0.64), (0, 0.2, -0.78), 0.088, 0.075, COHETE)
    m.tubo((0, 0.2, -0.78), (0, 0.2, -0.94), 0.075, 0.015, COHETE)
    for z in (0.22, -0.3):
        m.tubo((0, 0.2, z), (0, 0.2, z - 0.05), 0.09, 0.09, POLIMERO)
    for z in (0.0, -0.19):
        m.caja((0.05, 0.16, 0.06), (0, 0.06, z), POLIMERO, 0.01)
    m.caja((0.07, 0.12, 0.17), (-0.12, 0.26, -0.16), POLIMERO, 0.015)


def pistola(m):
    m.caja((0.035, 0.12, 0.05), (0, -0.03, 0.01), POLIMERO, 0.006, girar(x=-0.15))
    m.caja((0.035, 0.045, 0.2), (0, 0.055, -0.05), METAL, 0.006)
    m.tubo((0, 0.06, -0.14), (0, 0.06, -0.17), 0.011, 0.011, METAL, 6)


def fusil_largo(m):
    """Cañón largo con mira grande: la silueta más larga de todas."""
    m.caja((0.05, 0.14, 0.26), (0, 0.02, 0.24), CHALECO, 0.012)
    m.caja((0.045, 0.05, 0.2), (0, 0.1, 0.2), POLIMERO, 0.008)
    m.caja((0.055, 0.1, 0.36), (0, 0.06, -0.08), CHALECO, 0.012)
    m.caja((0.045, 0.12, 0.05), (0, -0.03, 0.02), POLIMERO)
    m.caja((0.04, 0.1, 0.09), (0, -0.02, -0.12), METAL)
    m.caja((0.06, 0.07, 0.34), (0, 0.055, -0.42), CHALECO, 0.012)
    m.tubo((0, 0.085, -0.4), (0, 0.085, -1.12), 0.02, 0.016, METAL, 6)
    m.tubo((0, 0.085, -1.1), (0, 0.085, -1.24), 0.032, 0.032, METAL, 6)
    m.tubo((0, 0.175, 0.06), (0, 0.175, -0.22), 0.028, 0.03, METAL)
    m.tubo((0, 0.175, -0.2), (0, 0.175, -0.32), 0.032, 0.048, METAL)
    m.tubo((0, 0.175, 0.05), (0, 0.175, 0.13), 0.032, 0.04, METAL)
    for lado in (-1, 1):
        m.tubo((0.02 * lado, 0.03, -0.56), (0.035 * lado, 0.02, -0.3), 0.012, 0.012, METAL, 5)
    for z in (-0.5, -0.72, -0.9):
        m.caja((0.07, 0.07, 0.05), (0, 0.08, z), HIERBA, 0.01, girar(z=z * 5))


def carabina(m):
    """Corta y de culata plegada: el ingeniero la lleva a la espalda casi siempre."""
    m.caja((0.04, 0.05, 0.2), (0, 0.06, 0.13), METAL, 0.008)
    m.caja((0.055, 0.11, 0.24), (0, 0.06, -0.07), METAL, 0.01)
    m.caja((0.045, 0.12, 0.05), (0, -0.03, 0), POLIMERO)
    m.caja((0.038, 0.17, 0.07), (0, -0.05, -0.12), METAL, 0, girar(x=0.2))
    m.caja((0.065, 0.085, 0.18), (0, 0.065, -0.27), POLIMERO, 0.012)
    m.tubo((0, 0.07, -0.34), (0, 0.07, -0.5), 0.017, 0.017, METAL, 6)


# El mortero se arma acostado: la base en +Z y la boca en -Z. Plantado se levanta esto.
ALZA = math.radians(62)
BASE_MORTERO, BOCA_MORTERO = 0.85, -0.3


def mortero(m):
    """Tubo, placa y dos patas que tocan el suelo cuando está plantado."""
    m.tubo((0, 0, BASE_MORTERO - 0.04), (0, 0, BOCA_MORTERO), 0.062, 0.055, CHALECO, 10)
    m.tubo((0, 0, BOCA_MORTERO + 0.05), (0, 0, BOCA_MORTERO), 0.072, 0.072, METAL, 10)
    m.tubo((0, 0, BASE_MORTERO - 0.02), (0, 0, BASE_MORTERO - 0.2), 0.075, 0.075, METAL, 10)
    # La placa queda plana en el suelo.
    m.caja((0.36, 0.035, 0.36), (0, 0, BASE_MORTERO), METAL, 0.012, girar(x=-ALZA))
    m.tubo((0, 0, 0.13), (0, 0, 0.07), 0.08, 0.08, ACERO, 10)
    pie = 0.65
    for lado in (-1, 1):
        m.tubo((0.03 * lado, -0.06, 0.1),
               (0.27 * lado, -pie * math.sin(ALZA), BASE_MORTERO - pie * math.cos(ALZA)), 0.018, 0.018, METAL, 6)
    m.caja((0.07, 0.1, 0.09), (-0.1, 0.03, 0.08), POLIMERO, 0.012)


TIPOS = {
    "morterista": dict(arma=mortero, boca=(0, 0, BOCA_MORTERO), izquierda=(0, 0, -0.2)),
    "ingeniero": dict(arma=carabina, boca=(0, 0.07, -0.5), izquierda=(0, 0.01, -0.24)),
    "fusilero": dict(arma=fusil, boca=(0, 0.075, -0.75), izquierda=(0, 0.02, -0.28)),
    "ametrallador": dict(arma=ametralladora, boca=(0, 0.08, -1.1), izquierda=(0, -0.02, -0.2)),
    "antiblindaje": dict(arma=lanzacohetes, boca=(0, 0.2, -0.94), izquierda=(0, 0.0, -0.19)),
    "medico": dict(arma=pistola, boca=(0, 0.06, -0.19), izquierda=(-0.03, -0.03, 0.02)),
    "tirador": dict(arma=fusil_largo, boca=(0, 0.085, -1.24), izquierda=(0, 0.01, -0.26)),
    "operador_dron": dict(arma=pistola, boca=(0, 0.06, -0.19), izquierda=(-0.03, -0.03, 0.02)),
}


# --- Cuerpo, de pie con los brazos colgando ---

def cuerpo(m, tipo, interior=False):
    """Proporción de adulto: la cabeza con casco cabe siete veces en la altura."""
    pesado = tipo == "ametrallador"
    # Cada tipo con su pantalón: no son uniformes.
    pantalon = (MEZCLILLA if len(tipo) % 2 else GAMUZA) if interior else UNIFORME_OSCURO
    for lado, s in ((1, "d"), (-1, "i")):
        x = CADERA_X * lado
        m.hueso = "muslo_" + s
        m.tubo((x, 0.94, 0), (x, 0.5, 0), 0.108, 0.078, pantalon)
        m.caja((0.05, 0.16, 0.11), (x + 0.1 * lado, 0.74, -0.01), UNIFORME, 0.01)
        m.hueso = "canilla_" + s
        m.tubo((x, 0.54, 0), (x, 0.16, 0.01), 0.078, 0.062, pantalon)
        m.caja((0.115, 0.14, 0.06), (x, 0.5, -0.066), CORREA, 0.015)
        m.anillos([(0.1, 0.068, 0.074), (0.27, 0.07, 0.076)], (x, 0, 0.01), BOTA)
        m.hueso = "pie_" + s
        m.anillos([(0, 0.064, 0.145), (0.06, 0.064, 0.145), (0.13, 0.054, 0.085)], (x, 0, -0.045), BOTA)

    m.hueso = "pelvis"
    m.anillos([(0.8, 0.15, 0.108), (0.92, 0.165, 0.116), (1.0, 0.152, 0.108)], (0, 0, 0), pantalon)
    m.anillos([(0.91, 0.174, 0.127), (0.965, 0.174, 0.127)], (0, 0, 0), CORREA)
    m.caja((0.055, 0.17, 0.1), (0.185, 0.85, 0.0), CORREA, 0.012)

    m.hueso = "torso"
    ancho = 1.1 if pesado else 1.0
    m.anillos([(0.94, 0.15, 0.106), (1.2, 0.17 * ancho, 0.115), (1.39, 0.2 * ancho, 0.115), (1.47, 0.1, 0.08)],
              (0, 0, 0), UNIFORME)
    if interior:
        pechera(m, ancho)
    else:
        m.anillos([(1.02, 0.166 * ancho, 0.134), (1.14, 0.176 * ancho, 0.145), (1.33, 0.172 * ancho, 0.145),
                   (1.43, 0.125, 0.105)], (0, 0, 0), CHALECO)
        for x in (-0.105, 0.0, 0.105):
            m.caja((0.085, 0.14, 0.05), (x, 1.11, -0.16), CORREA, 0.01)
            m.caja((0.088, 0.035, 0.058), (x, 1.175, -0.161), tono(CHALECO, 1.2))
        m.caja((0.07, 0.1, 0.04), (0.1, 1.31, -0.145), POLIMERO, 0.01)
    m.anillos([(1.42, 0.056, 0.058), (1.55, 0.054, 0.056)], (0, 0, 0), PIEL)
    if tipo == "fusilero":
        mochila_ligera(m)
    elif pesado:
        mochila_municion(m)
    elif tipo == "medico":
        mochila_medica(m)
    elif tipo == "tirador":
        capa(m)
    elif tipo == "operador_dron":
        mochila_antena(m)
        mando(m)
    elif tipo == "ingeniero":
        mochila_zapador(m)
    elif tipo == "morterista":
        mochila_granadas(m)
    else:
        mochila_cohetes(m)

    m.hueso = "cabeza"
    cabeza(m, tipo, interior)

    for lado, s in ((1, "d"), (-1, "i")):
        x = HOMBRO_X * lado
        m.hueso = "brazo_" + s
        a = 0.084 if pesado else 0.074
        m.anillos([(1.31, a * 0.95, a), (1.4, a * 0.95, a), (1.45, a * 0.5, a * 0.6)], (x, 0, 0), UNIFORME)
        m.tubo((x, 1.38, 0), (x, HOMBRO_Y - BRAZO, 0), 0.07, 0.055, UNIFORME)
        # Brazalete del bando: en la guerra moderna es lo que separa a unos de otros.
        m.tubo((x, 1.3, 0), (x, 1.19, 0), 0.08, 0.076, BANDO)
        m.hueso = "antebrazo_" + s
        m.tubo((x, HOMBRO_Y - BRAZO + 0.03, 0), (x, HOMBRO_Y - BRAZO - ANTEBRAZO + 0.05, 0), 0.057, 0.042, UNIFORME)
        m.caja((0.07, 0.1, 0.075), (x, HOMBRO_Y - BRAZO - ANTEBRAZO, 0), CORREA, 0.015)


def mochila_ligera(m):
    m.anillos([(1.03, 0.115, 0.06), (1.08, 0.135, 0.08), (1.34, 0.13, 0.075), (1.41, 0.095, 0.045)],
              (0, 0, 0.2), UNIFORME_OSCURO)
    m.caja((0.17, 0.12, 0.05), (0, 1.14, 0.29), CHALECO, 0.012)
    m.caja((0.16, 0.07, 0.02), (0, 1.29, 0.278), BANDO)
    m.tubo((-0.15, 1.44, 0.18), (0.15, 1.44, 0.18), 0.042, 0.042, tono(CHALECO, 1.3))
    m.tubo((-0.1, 1.38, 0.24), (-0.14, 1.85, 0.28), 0.007, 0.004, METAL, 4)


def mochila_municion(m):
    """Un cajón grande y cuadrado: su silueta es la más ancha de los tres."""
    m.caja((0.37, 0.42, 0.2), (0, 1.17, 0.25), CAJA_MUNICION, 0.025)
    for y in (1.28, 1.07):
        m.caja((0.385, 0.04, 0.215), (0, y, 0.25), CORREA, 0.008)
    m.caja((0.29, 0.04, 0.15), (0, 1.39, 0.25), tono(CAJA_MUNICION, 1.25), 0.01)
    m.caja((0.2, 0.09, 0.02), (0, 1.175, 0.355), BANDO)
    # Cuello alto del chaleco pesado.
    m.anillos([(1.39, 0.14, 0.12), (1.51, 0.115, 0.11)], (0, 0, 0.015), CHALECO)


def cruz(m, centro, lado, frente):
    """Cruz blanca sobre un cuadro del bando. "frente" es el eje hacia donde mira: 1 arriba, 2 atrás.
    La roja sobre blanco es un emblema protegido y no se usa."""
    x, y, z = centro
    if frente == 1:
        m.caja((lado, 0.02, lado), centro, BANDO)
        m.caja((lado * 0.72, 0.02, lado * 0.24), (x, y + 0.008, z), BLANCO)
        m.caja((lado * 0.24, 0.022, lado * 0.72), (x, y + 0.008, z), BLANCO)
    else:
        m.caja((lado, lado, 0.02), centro, BANDO)
        m.caja((lado * 0.72, lado * 0.24, 0.02), (x, y, z + 0.008), BLANCO)
        m.caja((lado * 0.24, lado * 0.72, 0.022), (x, y, z + 0.008), BLANCO)


def mochila_medica(m):
    """Alta y abultada, con la cruz atrás y arriba para que se vea desde la cámara."""
    m.caja((0.34, 0.46, 0.19), (0, 1.2, 0.235), UNIFORME_OSCURO, 0.04)
    for lado in (-1, 1):
        m.caja((0.07, 0.26, 0.15), (0.2 * lado, 1.12, 0.235), CHALECO, 0.02)
    m.tubo((-0.17, 1.47, 0.22), (0.17, 1.47, 0.22), 0.055, 0.055, tono(BLANCO, 0.8))
    cruz(m, (0, 1.21, 0.335), 0.22, 2)


def capa(m):
    """Capa con hierba cosida: rompe la silueta y desde arriba parece un matorral."""
    m.anillos([(0.86, 0.25, 0.19), (1.1, 0.245, 0.18), (1.36, 0.225, 0.155), (1.46, 0.13, 0.11)],
              (0, 0, 0.055), TELA_CLARA)
    for i in range(16):
        a = i * 2.4
        alto = 0.92 + 0.033 * i
        x, z = 0.235 * math.sin(a), 0.055 + 0.17 * math.cos(a)
        if z < -0.05:
            continue
        m.caja((0.06, 0.17, 0.05), (x, alto, z), HIERBA if i % 3 else HIERBA_SECA, 0.0,
               girar(x=0.5 * math.cos(a), z=-0.5 * math.sin(a)))
    m.caja((0.16, 0.08, 0.02), (0, 1.27, 0.235), BANDO)


def mochila_antena(m):
    """Un equipo de radio con dos antenas y las hélices de repuesto."""
    m.caja((0.32, 0.4, 0.17), (0, 1.19, 0.225), POLIMERO, 0.025)
    m.caja((0.26, 0.16, 0.05), (0, 1.1, 0.33), UNIFORME_OSCURO, 0.015)
    m.caja((0.2, 0.07, 0.02), (0, 1.3, 0.315), BANDO)
    for lado in (-1, 1):
        m.tubo((0.12 * lado, 1.38, 0.24), (0.15 * lado, 1.92, 0.27), 0.014, 0.01, METAL, 5)
        m.caja((0.05, 0.14, 0.025), (0.155 * lado, 1.96, 0.273), CORREA, 0.006)
    for i in range(2):
        m.caja((0.4, 0.02, 0.05), (0, 1.425, 0.2 + 0.07 * i), METAL, 0, girar(y=0.25 - 0.5 * i))


def mando(m):
    """El control del dron, colgado al pecho. Al pilotar pone ahí las manos."""
    m.caja((0.3, 0.05, 0.17), (0, 1.13, -0.27), POLIMERO, 0.014, girar(x=0.35))
    m.caja((0.17, 0.012, 0.1), (0, 1.162, -0.268), PANTALLA, 0, girar(x=0.35))
    for lado in (-1, 1):
        m.tubo((0.115 * lado, 1.15, -0.27), (0.115 * lado, 1.2, -0.285), 0.012, 0.012, METAL, 5)
        m.caja((0.025, 0.3, 0.012), (0.11 * lado, 1.29, -0.165), CORREA, 0, girar(x=-0.25))


def mochila_zapador(m):
    """Pala, marro y un rollo de alambre: se lee como herramienta desde arriba."""
    m.caja((0.31, 0.38, 0.16), (0, 1.17, 0.22), CHALECO, 0.03)
    m.caja((0.2, 0.08, 0.02), (0, 1.12, 0.31), BANDO)
    m.tubo((-0.13, 0.86, 0.33), (-0.13, 1.6, 0.33), 0.017, 0.017, MANGO, 6)
    m.perfil([(-0.22, 1.58), (-0.04, 1.58), (-0.04, 1.76), (-0.13, 1.86), (-0.22, 1.76)], 0.32, 0.345, ACERO)
    m.tubo((0.13, 0.9, 0.33), (0.13, 1.62, 0.33), 0.017, 0.017, MANGO, 6)
    m.caja((0.2, 0.09, 0.09), (0.13, 1.62, 0.33), ACERO, 0.012)
    for radio in (0.13, 0.1):
        puntos = [(radio * math.cos(i * math.tau / 10), 1.28 + radio * math.sin(i * math.tau / 10)) for i in range(10)]
        for (x0, y0), (x1, y1) in zip(puntos, puntos[1:] + puntos[:1]):
            m.tubo((x0, y0, 0.35 + radio * 0.3), (x1, y1, 0.35 + radio * 0.3), 0.014, 0.014, ACERO, 4)


def mochila_granadas(m):
    """Seis granadas de mortero con las aletas para arriba."""
    m.caja((0.36, 0.26, 0.2), (0, 1.08, 0.23), CAJA_MUNICION, 0.025)
    m.caja((0.22, 0.08, 0.02), (0, 1.08, 0.335), BANDO)
    for x in (-0.11, 0.0, 0.11):
        for z in (0.18, 0.28):
            m.tubo((x, 1.18, z), (x, 1.36, z), 0.046, 0.04, CHALECO)
            m.tubo((x, 1.36, z), (x, 1.46, z), 0.035, 0.016, CHALECO, 6)
            m.caja((0.075, 0.07, 0.012), (x, 1.49, z), ACERO)
            m.caja((0.012, 0.07, 0.075), (x, 1.49, z), ACERO)


def mochila_cohetes(m):
    m.caja((0.27, 0.36, 0.12), (0, 1.17, 0.2), UNIFORME_OSCURO, 0.025)
    m.caja((0.16, 0.07, 0.02), (0, 1.07, 0.345), BANDO)
    for x, alto in ((-0.1, 0.0), (0.0, 0.06), (0.1, 0.0)):
        m.tubo((x, 1.0, 0.29), (x, 1.46 + alto, 0.29), 0.04, 0.04, CHALECO)
        m.tubo((x, 1.46 + alto, 0.29), (x, 1.57 + alto, 0.29), 0.05, 0.044, COHETE)
        m.tubo((x, 1.57 + alto, 0.29), (x, 1.68 + alto, 0.29), 0.044, 0.01, COHETE)


def pechera(m, ancho):
    """Sin placas: una pechera de lona, la canana cruzada y un paliacate al cuello."""
    m.anillos([(1.03, 0.16 * ancho, 0.122), (1.17, 0.172 * ancho, 0.13)], (0, 0, 0), GAMUZA)
    for x in (-0.12, -0.04, 0.04, 0.12):
        m.caja((0.066, 0.15, 0.045), (x, 1.1, -0.137), tono(GAMUZA, 0.85), 0.008)
    for z, giro in ((-0.128, 0.75), (0.128, -0.75)):
        m.caja((0.06, 0.52, 0.014), (0, 1.23, z), CUERO, 0, girar(z=giro))
        for i in range(-4, 5):
            d = i * 0.052
            m.caja((0.05, 0.017, 0.022), (-d * math.sin(giro), 1.23 + d * math.cos(giro), z * 1.06), LATON, 0, girar(z=giro))
    m.anillos([(1.4, 0.118, 0.108), (1.46, 0.1, 0.1), (1.5, 0.075, 0.082)], (0, 0, -0.004), BANDO)
    m.caja((0.12, 0.1, 0.02), (0, 1.38, -0.122), BANDO, 0.006, girar(z=math.pi / 4))


def gorra(m):
    """Gorra de tela con visera: la silueta baja que separa al miliciano de un soldado con casco."""
    m.anillos([(1.68, 0.106, 0.122), (1.76, 0.112, 0.128), (1.8, 0.108, 0.124), (1.815, 0.07, 0.085)], (0, 0, 0), BANDO)
    m.caja((0.15, 0.018, 0.12), (0, 1.7, -0.165), BANDO_OSCURO, 0.006, girar(x=0.15))
    m.anillos([(1.56, 0.088, 0.1), (1.68, 0.1, 0.116)], (0, 0, 0.012), CUERO)


def cabeza(m, tipo, interior=False):
    m.anillos([(1.5, 0.055, 0.062), (1.55, 0.08, 0.092), (1.7, 0.094, 0.108)], (0, 0, -0.012), PIEL)
    m.caja((0.03, 0.04, 0.03), (0, 1.605, -0.118), PIEL)
    if tipo == "ametrallador":
        # Pasamontañas.
        m.anillos([(1.5, 0.068, 0.078), (1.56, 0.088, 0.102), (1.62, 0.094, 0.11)], (0, 0, -0.014), CORREA)
    m.caja((0.165, 0.05, 0.04), (0, 1.66, -0.108), LENTE, 0.01)
    if interior and tipo in ("fusilero", "morterista"):
        gorra(m)
        return
    if interior and tipo == "ametrallador":
        # Pasamontañas completo con una cinta anudada.
        m.anillos([(1.6, 0.096, 0.112), (1.72, 0.101, 0.116), (1.8, 0.07, 0.084), (1.825, 0.02, 0.03)], (0, 0, 0.004), CORREA)
        m.caja((0.17, 0.045, 0.03), (0, 1.66, -0.12), PIEL, 0.008)
        m.anillos([(1.705, 0.11, 0.126), (1.755, 0.108, 0.124)], (0, 0, 0), BANDO)
        m.caja((0.05, 0.16, 0.02), (0.03, 1.64, 0.13), BANDO, 0, girar(z=0.2))
        return
    if interior and tipo == "medico":
        gorra(m)
        cruz(m, (0, 1.818, 0.0), 0.15, 1)
        return
    if tipo == "tirador":
        # Capucha sobre gorra, con matas de hierba.
        m.anillos([(1.44, 0.15, 0.15), (1.56, 0.135, 0.145), (1.72, 0.14, 0.155), (1.82, 0.1, 0.12), (1.855, 0.03, 0.05)],
                  (0, 0, 0.03), TELA_CLARA)
        m.caja((0.17, 0.1, 0.1), (0, 1.63, -0.085), PIEL, 0.02)
        m.caja((0.175, 0.045, 0.03), (0, 1.66, -0.135), LENTE, 0.008)
        m.caja((0.18, 0.06, 0.05), (0, 1.585, -0.12), UNIFORME_OSCURO, 0.012)
        for i in range(9):
            a = i * 2.4
            m.caja((0.05, 0.14, 0.04), (0.11 * math.sin(a), 1.74 + 0.011 * i, 0.04 + 0.1 * math.cos(a)),
                   HIERBA if i % 2 else HIERBA_SECA, 0, girar(x=0.7 * math.cos(a), z=-0.7 * math.sin(a)))
        m.caja((0.1, 0.03, 0.1), (0, 1.85, 0.03), BANDO, 0.008)
        return
    if tipo == "operador_dron":
        # Gorra, audífonos y las gafas de vuelo subidas a la frente.
        m.anillos([(1.68, 0.108, 0.122), (1.76, 0.11, 0.124), (1.815, 0.08, 0.094)], (0, 0, 0), BANDO)
        m.caja((0.15, 0.018, 0.13), (0, 1.705, -0.165), BANDO_OSCURO, 0.006, girar(x=0.12))
        m.caja((0.19, 0.085, 0.08), (0, 1.775, -0.13), POLIMERO, 0.015, girar(x=0.3))
        m.caja((0.15, 0.05, 0.01), (0, 1.785, -0.172), PANTALLA, 0, girar(x=0.3))
        for lado in (-1, 1):
            m.tubo((0.09 * lado, 1.635, 0), (0.135 * lado, 1.635, 0), 0.05, 0.045, CORREA)
        m.caja((0.23, 0.02, 0.035), (0, 1.828, 0.015), CORREA, 0.006)
        return
    if tipo == "ingeniero":
        # Casco de obra pintado, con visera corta y lámpara.
        m.anillos([(1.675, 0.17, 0.195), (1.695, 0.17, 0.195)], (0, 0, -0.012), AMARILLO)
        m.anillos([(1.69, 0.132, 0.15), (1.76, 0.13, 0.147), (1.82, 0.1, 0.115), (1.85, 0.04, 0.05)], (0, 0, 0), AMARILLO)
        m.caja((0.045, 0.03, 0.27), (0, 1.838, 0), tono(AMARILLO, 0.8), 0.008)
        m.anillos([(1.7, 0.138, 0.156), (1.735, 0.138, 0.156)], (0, 0, 0), BANDO)
        m.caja((0.06, 0.05, 0.04), (0, 1.77, -0.15), BLANCO, 0.008)
        return
    if tipo == "antiblindaje":
        # Sombrero de ala: desde arriba se distingue de los cascos al instante.
        m.anillos([(1.695, 0.215, 0.235), (1.712, 0.222, 0.242), (1.728, 0.14, 0.155)], (0, 0, 0), TELA_CLARA)
        m.anillos([(1.72, 0.128, 0.143), (1.81, 0.112, 0.127), (1.835, 0.08, 0.092)], (0, 0, 0), TELA)
        m.anillos([(1.724, 0.138, 0.153), (1.785, 0.131, 0.146)], (0, 0, 0), BANDO)
        return
    for lado in (-1, 1):
        m.caja((0.04, 0.09, 0.075), (0.112 * lado, 1.625, 0), POLIMERO, 0.012)
    # Funda de camuflaje con una banda del bando en la orilla.
    m.anillos([(1.67, 0.132, 0.148), (1.74, 0.136, 0.152), (1.8, 0.118, 0.134), (1.835, 0.075, 0.088), (1.85, 0.025, 0.03)],
              (0, 0, 0.004), TELA_CLARA)
    m.anillos([(1.69, 0.139, 0.155), (1.752, 0.141, 0.157)], (0, 0, 0.004), BANDO)
    if tipo == "medico":
        cruz(m, (0, 1.852, 0.004), 0.16, 1)
        return
    m.caja((0.06, 0.045, 0.035), (0, 1.755, -0.148), POLIMERO, 0.008)
    if tipo == "ametrallador":
        m.caja((0.2, 0.09, 0.035), (0, 1.62, 0.135), BANDO_OSCURO, 0.012)


# --- Esqueleto ---

def esqueleto(tipo):
    boca = ARMA + Vector(TIPOS[tipo]["boca"])
    huesos = [("pelvis", PELVIS, PELVIS + Vector((0, 0.1, 0)), None),
              ("torso", CINTURA, CUELLO, "pelvis"),
              ("cabeza", CUELLO, CUELLO + Vector((0, 0.3, 0)), "torso"),
              ("arma", ARMA, ARMA + Vector((0, 0, -0.3)), "torso"),
              ("boca", boca, boca + Vector((0, 0, -0.1)), "arma")]
    for lado, s in ((1, "d"), (-1, "i")):
        hombro = Vector((HOMBRO_X * lado, HOMBRO_Y, 0))
        codo = hombro - Vector((0, BRAZO, 0))
        cadera = Vector((CADERA_X * lado, 0.9, 0))
        rodilla = cadera - Vector((0, MUSLO, 0))
        tobillo = rodilla - Vector((0, CANILLA, 0))
        huesos += [("brazo_" + s, hombro, codo, "torso"),
                   ("antebrazo_" + s, codo, codo - Vector((0, ANTEBRAZO, 0)), "brazo_" + s),
                   ("muslo_" + s, cadera, rodilla, "pelvis"),
                   ("canilla_" + s, rodilla, tobillo, "muslo_" + s),
                   ("pie_" + s, tobillo, tobillo + Vector((0, 0, -0.15)), "canilla_" + s)]
    datos = bpy.data.armatures.new("esqueleto")
    nodo = bpy.data.objects.new("esqueleto", datos)
    bpy.context.scene.collection.objects.link(nodo)
    bpy.context.view_layer.objects.active = nodo
    bpy.ops.object.mode_set(mode='EDIT')
    for nombre, desde, hasta, padre in huesos:
        hueso = datos.edit_bones.new(nombre)
        hueso.head, hueso.tail = A_BLENDER @ desde, A_BLENDER @ hasta
        if padre:
            hueso.parent = datos.edit_bones[padre]
    bpy.ops.object.mode_set(mode='OBJECT')
    for hueso in nodo.pose.bones:
        hueso.rotation_mode = 'QUATERNION'
    return nodo


# --- Posturas ---

def _marco(eje, polo):
    """Orientación cuyo Y sigue el hueso y cuyo Z mira hacia donde se dobla."""
    y = eje.normalized()
    z = (polo - y * polo.dot(y)).normalized()
    return Matrix((y.cross(z), y, z)).transposed()


def _miembro(raiz, meta, largo1, largo2, polo, raiz_base, polo_base):
    """Lleva la punta de dos huesos hasta la meta. Devuelve cómo se mueve cada uno."""
    hacia = meta - raiz
    distancia = min(max(hacia.length, 0.12), (largo1 + largo2) * 0.999)
    eje = hacia.normalized()
    avance = (largo1 ** 2 - largo2 ** 2 + distancia ** 2) / (2 * distancia)
    lado = (polo - eje * polo.dot(eje)).normalized()
    medio = raiz + eje * avance + lado * math.sqrt(max(largo1 ** 2 - avance ** 2, 0.0))
    punta = raiz + eje * distancia
    base = _marco(Vector((0, -1, 0)), polo_base).inverted()
    medio_base = raiz_base - Vector((0, largo1, 0))
    d1 = mover(*raiz) @ (_marco(medio - raiz, polo) @ base).to_4x4() @ mover(*-raiz_base)
    d2 = mover(*medio) @ (_marco(punta - medio, polo) @ base).to_4x4() @ mover(*-medio_base)
    return d1, d2, punta


class Postura:
    """Dónde va cada parte. Lo que no se diga queda de pie apuntando."""

    def __init__(self, **cambios):
        self.pelvis = (0, 0.86, 0)
        self.pelvis_giro = (0, 0, 0)
        self.torso = (-0.12, 0, 0)        # giros del mundo: inclinar, volver, ladear
        self.cabeza = (0, 0, 0)
        self.arma = (0.15, 1.33, -0.24)   # respecto al torso erguido
        self.arma_giro = (0, 0, 0)        # del mundo
        self.pies = {"d": (0.17, TOBILLO, 0.16), "i": (-0.15, TOBILLO, -0.2)}
        self.pies_giro = {"d": (0, -0.35, 0), "i": (0, 0.1, 0)}
        self.rodillas = {"d": (0.25, 0, -1), "i": (-0.15, 0, -1)}
        self.codos = {"d": (0.8, -1, 0.3), "i": (-0.5, -1, 0)}
        self.manos = {}                   # sueltas del arma, en el mundo
        self.arma_suelta = None           # (lugar, giro) cuando cae al suelo
        self.__dict__.update(cambios)

    def movimientos(self, tipo):
        d = {}
        pelvis = mover(*self.pelvis) @ girar(*self.pelvis_giro)
        d["pelvis"] = pelvis @ mover(*-PELVIS)
        d["torso"] = mover(*(d["pelvis"] @ CINTURA)) @ girar(*self.torso) @ mover(*-CINTURA)
        d["cabeza"] = mover(*(d["torso"] @ CUELLO)) @ girar(*self.cabeza) @ mover(*-CUELLO)
        if self.arma_suelta:
            lugar, giro = self.arma_suelta
            arma = mover(*lugar) @ girar(*giro)
        else:
            arma = mover(*(d["torso"] @ Vector(self.arma))) @ girar(*self.arma_giro)
        d["arma"] = arma @ mover(*-ARMA)
        d["boca"] = d["arma"]
        agarres = {"d": Vector((0, -0.01, 0.01)), "i": Vector(TIPOS[tipo]["izquierda"])}
        for lado, s in ((1, "d"), (-1, "i")):
            base = Vector((HOMBRO_X * lado, HOMBRO_Y, 0))
            meta = Vector(self.manos[s]) if s in self.manos else arma @ agarres[s]
            raiz = d["torso"] @ base
            falta = (meta - raiz).length - (BRAZO + ANTEBRAZO)
            if falta > 0.03:
                print("AVISO %s: a la mano %s le faltan %.2f m" % (tipo, s, falta))
            d["brazo_" + s], d["antebrazo_" + s], _ = _miembro(
                raiz, meta, BRAZO, ANTEBRAZO, Vector(self.codos[s]), base, Vector((0, 0, 1)))
            base = Vector((CADERA_X * lado, 0.9, 0))
            d["muslo_" + s], d["canilla_" + s], tobillo = _miembro(
                d["pelvis"] @ base, Vector(self.pies[s]), MUSLO, CANILLA, Vector(self.rodillas[s]),
                base, Vector((0, 0, -1)))
            d["pie_" + s] = mover(*tobillo) @ girar(*self.pies_giro[s]) \
                @ mover(-CADERA_X * lado, -TOBILLO, 0)
        return d


def aplicar(nodo, movimientos, cuadro):
    a_juego = A_BLENDER.inverted()
    puestos = {}
    for hueso in nodo.pose.bones:
        base = hueso.bone.matrix_local
        puestos[hueso.name] = A_BLENDER @ movimientos[hueso.name] @ a_juego @ base
        if hueso.parent:
            local = hueso.parent.bone.matrix_local.inverted() @ base
            hueso.matrix_basis = local.inverted() @ puestos[hueso.parent.name].inverted() @ puestos[hueso.name]
        else:
            hueso.matrix_basis = base.inverted() @ puestos[hueso.name]
        for dato in ("location", "rotation_quaternion"):
            hueso.keyframe_insert(dato, frame=cuadro)


# Cómo lleva cada tipo el arma: (lugar, giro) al apuntar, descansar y correr.
PORTES = {
    "morterista": {"quieto": ((0.24, 1.5, -0.26), (0.2, 0, math.pi)),
                   "correr": ((0.24, 1.5, -0.24), (0.1, 0, math.pi))},
    "fusilero": {"apuntar": ((0.15, 1.34, -0.24), (0, 0, 0)),
                 "quieto": ((0.17, 1.13, -0.22), (-0.55, 0.45, 0)),
                 "correr": ((0.2, 1.1, -0.2), (0.12, 0.85, 0.15))},
    "ametrallador": {"apuntar": ((0.17, 1.24, -0.2), (0, 0, 0)),
                     "quieto": ((0.23, 1.0, -0.16), (-0.2, 0.35, 0)),
                     "correr": ((0.24, 1.02, -0.14), (0.05, 0.5, 0))},
    "antiblindaje": {"apuntar": ((0.25, 1.36, -0.24), (0, 0, 0)),
                     "quieto": ((0.26, 1.33, -0.22), (0.22, 0, 0)),
                     "correr": ((0.26, 1.34, -0.22), (0.12, 0, 0))},
    "ingeniero": {"apuntar": ((0.15, 1.34, -0.26), (0, 0, 0)),
                  "quieto": ((0.17, 1.12, -0.24), (-0.55, 0.45, 0)),
                  "correr": ((0.2, 1.1, -0.22), (0.12, 0.85, 0.15))},
    "medico": {"apuntar": ((0.09, 1.37, -0.4), (0, 0, 0)),
               "quieto": ((0.14, 1.06, -0.26), (-0.9, 0.3, 0)),
               "correr": ((0.17, 1.14, -0.26), (0.2, 0.6, 0))},
    "tirador": {"apuntar": ((0.15, 1.34, -0.22), (0, 0, 0)),
                "quieto": ((0.2, 1.08, -0.2), (-0.45, 0.4, 0)),
                "correr": ((0.21, 1.08, -0.18), (0.1, 0.75, 0.1))},
    "operador_dron": {"apuntar": ((0.09, 1.37, -0.4), (0, 0, 0)),
                      "quieto": ((0.17, 1.02, -0.3), (-0.9, 0.3, 0)),
                      "correr": ((0.19, 1.1, -0.32), (0.2, 0.6, 0))},
}


def quieto(tipo, t):
    aire = math.sin(t * math.tau)
    lugar, giro = PORTES[tipo]["quieto"]
    mira = 0.28 * math.sin(t * math.tau) ** 3
    return Postura(pelvis=(0, 0.87 + 0.004 * aire, 0), torso=(-0.04 - 0.012 * aire, 0, 0),
                   cabeza=(0, mira, 0), arma=lugar, arma_giro=(giro[0] + 0.02 * aire, *giro[1:]),
                   pies={"d": (0.17, TOBILLO, 0.06), "i": (-0.16, TOBILLO, -0.06)})


def servir(t):
    """De rodillas junto al mortero plantado, con una granada lista en la boca del tubo."""
    aire = math.sin(t * math.tau)
    return Postura(pelvis=(0.14, 0.48 + 0.003 * aire, 0.06), torso=(-0.3 - 0.01 * aire, 0.25, 0), cabeza=(-0.1, 0.2, 0),
                   arma_suelta=((-0.2, 0.03 + BASE_MORTERO * math.sin(ALZA), -0.1 - BASE_MORTERO * math.cos(ALZA)),
                                (ALZA, 0, 0)),
                   manos={"d": (-0.02, 1.0 + 0.02 * aire, -0.46), "i": (-0.27, 0.66, -0.4)},
                   pies={"d": (0.3, 0.15, 0.46), "i": (0.02, TOBILLO, -0.26)},
                   pies_giro={"d": (-1.0, -0.1, 0), "i": (0, 0.1, 0)},
                   rodillas={"d": (0.3, -1, -0.8), "i": (-0.1, 0.6, -1)})


def apuntar(tipo, t):
    if tipo == "morterista":
        return servir(t)
    aire = math.sin(t * math.tau)
    lugar, giro = PORTES[tipo]["apuntar"]
    return Postura(pelvis=(0, 0.8 + 0.003 * aire, 0), torso=(-0.17 - 0.008 * aire, -0.12, 0),
                   cabeza=(-0.05, 0, -0.1), arma=lugar, arma_giro=giro,
                   pies={"d": (0.2, TOBILLO, 0.24), "i": (-0.17, TOBILLO, -0.26)})


def agachado(tipo, t):
    if tipo == "morterista":
        return servir(t)
    aire = math.sin(t * math.tau)
    lugar, giro = PORTES[tipo]["apuntar"]
    return Postura(pelvis=(0, 0.49 + 0.003 * aire, 0.04), torso=(-0.2 - 0.01 * aire, -0.15, 0),
                   cabeza=(-0.05, 0, -0.1), arma=lugar, arma_giro=giro,
                   pies={"d": (0.17, 0.15, 0.44), "i": (-0.17, TOBILLO, -0.28)},
                   pies_giro={"d": (-1.0, -0.1, 0), "i": (0, 0.1, 0)},
                   rodillas={"d": (0.2, -1, -0.8), "i": (-0.2, 0.6, -1)})


def _zancada(t):
    """Un pie durante el ciclo: apoyado va hacia atrás; luego vuelve por el aire."""
    apoyo = 0.4
    medio = ZANCADA * apoyo / 2
    t %= 1.0
    if t < apoyo:
        a = t / apoyo
        z = -medio + 2 * medio * a
        return z, TOBILLO + 0.1 * max(a - 0.65, 0) / 0.35, -0.6 * max(a - 0.65, 0) / 0.35 + 0.2 * max(0.2 - a, 0) / 0.2
    a = (t - apoyo) / (1 - apoyo)
    z = medio * math.cos(a * math.pi)
    y = TOBILLO + 0.1 * (1 - a) ** 2 + 0.33 * math.sin(a * math.pi) ** 1.3 * (1.15 - 0.5 * a)
    return z, y, -0.9 * math.sin((1 - a) * math.pi / 2) * (1 - a) + 0.2 * a


def _piernas_corriendo(t):
    pies, giros = {}, {}
    for lado, s, fase in ((1, "d", 0.0), (-1, "i", 0.5)):
        z, y, punta = _zancada(t + fase)
        pies[s] = (0.1 * lado, y, z)
        giros[s] = (punta, 0, 0)
    return dict(pies=pies, pies_giro=giros, rodillas={"d": (0.05, 0.1, -1), "i": (-0.05, 0.1, -1)})


def correr(tipo, t):
    lugar, giro = PORTES[tipo]["correr"]
    vaiven = math.cos((t - 0.2) * math.tau)
    bote = math.cos((t - 0.2) * 2 * math.tau)
    return Postura(pelvis=(0, 0.83 - 0.03 * bote, 0), pelvis_giro=(-0.1, 0.12 * vaiven, 0),
                   torso=(-0.26, -0.16 * vaiven, 0.03 * vaiven), cabeza=(-0.04, 0, 0),
                   arma=(lugar[0] - 0.02 * vaiven, lugar[1] - 0.015 * bote, lugar[2]),
                   arma_giro=(giro[0], giro[1] - 0.1 * vaiven, giro[2]), **_piernas_corriendo(t))


def avanzar(tipo, t):
    """Corre sin dejar de apuntar."""
    if tipo == "morterista":
        return correr(tipo, t)
    lugar, giro = PORTES[tipo]["apuntar"]
    vaiven = math.cos((t - 0.2) * math.tau)
    bote = math.cos((t - 0.2) * 2 * math.tau)
    return Postura(pelvis=(0, 0.8 - 0.02 * bote, 0), pelvis_giro=(-0.05, 0.1 * vaiven, 0),
                   torso=(-0.19, -0.1, 0), cabeza=(-0.05, 0, -0.08), arma=lugar, arma_giro=giro,
                   **_piernas_corriendo(t))


def caidas(tipo):
    """Dos muertes: (segundo, postura)."""
    tubo = 0.1 if tipo == "antiblindaje" else 0.0
    suelo = 0.09 - tubo * 0.2
    de_espaldas = [
        (0.0, apuntar(tipo, 0)),
        (0.16, Postura(pelvis=(0, 0.76, 0.06), pelvis_giro=(0.2, 0, 0), torso=(0.35, 0.3, 0), cabeza=(0.5, 0, 0),
                       arma=(0.2, 1.3, -0.26), arma_giro=(0.7, 0.2, 0))),
        (0.42, Postura(pelvis=(0.02, 0.38, 0.3), pelvis_giro=(0.8, 0, 0), torso=(1.0, 0.3, 0), cabeza=(0.7, 0.2, 0),
                       arma_suelta=((0.5, 0.55, -0.2), (0.5, 0.6, 1.0)),
                       manos={"d": (0.62, 0.62, 0.35), "i": (-0.55, 0.75, 0.3)},
                       pies={"d": (0.2, 0.14, -0.2), "i": (-0.17, TOBILLO, -0.36)})),
        (0.62, Postura(pelvis=(0.03, 0.16, 0.36), pelvis_giro=(1.45, 0.1, 0), torso=(1.33, 0.2, 0),
                       cabeza=(1.2, 0.5, 0),
                       arma_suelta=((0.62, suelo, -0.15), (0, 0.7, 1.5)),
                       manos={"d": (0.78, 0.06, 0.62), "i": (-0.62, 0.06, 1.05)},
                       codos={"d": (1, 0.2, 0), "i": (-1, 0.2, 0.4)},
                       pies={"d": (0.3, 0.1, -0.36), "i": (-0.2, 0.12, -0.12)},
                       pies_giro={"d": (1.2, -0.5, 0), "i": (0.4, 0.3, 0)},
                       rodillas={"d": (0.5, 1, 0), "i": (-0.3, 1, 0)})),
    ]
    de_frente = [
        (0.0, apuntar(tipo, 0)),
        (0.2, Postura(pelvis=(0, 0.62, -0.02), pelvis_giro=(-0.1, 0, 0), torso=(-0.55, -0.3, 0.1),
                      cabeza=(-0.8, 0, 0), arma=(0.16, 1.1, -0.26), arma_giro=(-0.6, 0.3, 0))),
        (0.45, Postura(pelvis=(0, 0.36, -0.1), pelvis_giro=(-0.6, 0.1, 0), torso=(-1.05, -0.3, 0.1),
                       cabeza=(-1.1, 0, 0), arma_suelta=((0.4, 0.25, -0.6), (-0.2, 0.4, 0.7)),
                       manos={"d": (0.42, 0.3, -0.62), "i": (-0.3, 0.2, -0.72)},
                       pies={"d": (0.18, 0.14, 0.42), "i": (-0.16, 0.14, 0.3)},
                       pies_giro={"d": (-1.1, 0, 0), "i": (-1.0, 0, 0)},
                       rodillas={"d": (0.2, -1, -0.6), "i": (-0.2, -1, -0.6)})),
        (0.66, Postura(pelvis=(0, 0.15, -0.14), pelvis_giro=(-1.5, 0.1, 0), torso=(-1.5, 0.15, 0),
                       cabeza=(-1.45, 0.6, 0), arma_suelta=((0.52, suelo, -0.75), (0, 0.9, 1.5)),
                       manos={"d": (0.5, 0.06, -0.85), "i": (-0.5, 0.06, -0.5)},
                       codos={"d": (1, 0.1, 0.2), "i": (-1, 0.1, 0.3)},
                       pies={"d": (0.24, 0.12, 0.55), "i": (-0.13, 0.12, 0.62)},
                       pies_giro={"d": (-1.5, -0.4, 0), "i": (-1.5, 0.2, 0)},
                       rodillas={"d": (0.6, -1, 0), "i": (-0.2, -1, 0)})),
    ]
    return {"caer_atras": de_espaldas, "caer_adelante": de_frente}


def herido(tipo, t):
    """Boca arriba, apretándose el vientre, y de vez en cuando pide ayuda con la mano."""
    aire = math.sin(t * math.tau * 2)
    pide = max(math.sin(t * math.tau), 0.0) ** 0.7
    final = caidas(tipo)["caer_atras"][-1][1]
    final.torso = (1.33 - 0.03 * aire - 0.05 * pide, 0.2, 0)
    final.cabeza = (1.2 - 0.2 * pide, 0.5 - 0.5 * pide, 0)
    final.manos = {"d": (0.6 - 0.25 * pide, 0.12 + 0.55 * pide, 0.7), "i": (-0.02, 0.33 + 0.012 * aire, 0.62)}
    final.pies = {"d": (0.3, 0.1, -0.36 + 0.03 * aire), "i": (-0.2, 0.12, -0.12)}
    return final


def atender(tipo, t):
    """De rodillas junto al herido, con las dos manos sobre él. La pistola va en el cinto."""
    presion = math.sin(t * math.tau)
    return Postura(pelvis=(0, 0.42, 0.12), torso=(-0.62 - 0.05 * presion, 0, 0), cabeza=(-0.35, 0.1 * presion, 0),
                   arma_suelta=((0.23, 0.42, 0.1), (-1.4, 0, 0)),
                   manos={"d": (0.13, 0.32 - 0.05 * presion, -0.5), "i": (-0.1, 0.32 - 0.05 * presion, -0.52)},
                   pies={"d": (0.17, 0.15, 0.46), "i": (-0.17, 0.15, 0.44)},
                   pies_giro={"d": (-1.1, 0, 0), "i": (-1.1, 0, 0)},
                   rodillas={"d": (0.3, -1, -0.8), "i": (-0.3, -1, -0.8)})


def trabajar(tipo, t):
    """Rodilla al suelo: golpea con una mano mientras sostiene con la otra. La carabina va a la espalda."""
    golpe = max(math.sin(t * math.tau), -0.35)
    return Postura(pelvis=(0, 0.46, 0.08), torso=(-0.62 + 0.12 * golpe, 0.12 * golpe, 0), cabeza=(-0.3, 0, 0),
                   arma_suelta=((-0.22, 0.95, 0.36), (1.2, 0, 0.5)),
                   manos={"d": (0.15, 0.44 + 0.3 * golpe, -0.46 + 0.08 * golpe), "i": (-0.13, 0.34, -0.42)},
                   pies={"d": (0.17, 0.15, 0.46), "i": (-0.19, TOBILLO, -0.26)},
                   pies_giro={"d": (-1.0, -0.1, 0), "i": (0, 0.1, 0)},
                   rodillas={"d": (0.2, -1, -0.8), "i": (-0.3, 0.6, -1)})


def pilotar(tipo, t):
    """Rodilla al suelo, los ojos en la pantalla y los pulgares en el mando."""
    aire = math.sin(t * math.tau)
    pulgar = math.sin(t * math.tau * 3)
    return Postura(pelvis=(0, 0.49, 0.04), torso=(-0.12 - 0.01 * aire, 0, 0),
                   cabeza=(-0.42 + 0.05 * aire, 0.06 * pulgar, 0),
                   arma_suelta=((0.24, 0.46, 0.05), (-1.4, 0, 0)),
                   manos={"d": (0.16, 0.76 + 0.008 * pulgar, -0.27), "i": (-0.16, 0.76 - 0.008 * pulgar, -0.27)},
                   pies={"d": (0.17, 0.15, 0.44), "i": (-0.17, TOBILLO, -0.28)},
                   pies_giro={"d": (-1.0, -0.1, 0), "i": (0, 0.1, 0)},
                   rodillas={"d": (0.2, -1, -0.8), "i": (-0.2, 0.6, -1)})


def _piernas_al_paso(t, largo):
    """Pasos cortos: cada pie está en el suelo más de medio ciclo. "largo" son metros por ciclo."""
    apoyo = 0.6
    medio = largo * apoyo / 2
    pies = {}
    for lado, s, fase in ((1, "d", 0.0), (-1, "i", 0.5)):
        a = (t + fase) % 1.0
        if a < apoyo:
            z, y = -medio + 2 * medio * a / apoyo, TOBILLO
        else:
            a = (a - apoyo) / (1 - apoyo)
            z, y = medio * math.cos(a * math.pi), TOBILLO + 0.1 * math.sin(a * math.pi)
        pies[s] = (0.12 * lado, y, z)
    return dict(pies=pies, rodillas={"d": (0.1, 0.1, -1), "i": (-0.1, 0.1, -1)})


def arrastrar(tipo, t):
    """Doblado y de espaldas a donde va, tira del herido por los hombros. El arma, a la espalda."""
    tiron = math.sin(t * 2 * math.tau)
    return Postura(pelvis=(0, 0.68 + 0.015 * tiron, 0.16), pelvis_giro=(-0.1, 0, 0),
                   torso=(-0.72 + 0.05 * tiron, 0, 0), cabeza=(-0.15, 0.25 * math.sin(t * math.tau), 0),
                   arma_suelta=((-0.2, 1.12, 0.3), (0.9, 0, 0.5)),
                   manos={"d": (0.15, 0.5, -0.42), "i": (-0.15, 0.5, -0.42)},
                   **_piernas_al_paso(1.0 - t, PASO_ARRASTRE))


def rendido(tipo, t):
    """De rodillas, las manos en alto y el arma tirada a un lado."""
    aire = math.sin(t * math.tau)
    return Postura(pelvis=(0, 0.48, 0.12), torso=(-0.04 - 0.02 * aire, 0, 0), cabeza=(-0.25, 0.12 * aire, 0),
                   arma_suelta=((0.7, 0.16, -0.35), (0, 0.9, 1.5)),
                   manos={"d": (0.4, 1.36 + 0.015 * aire, -0.06), "i": (-0.4, 1.36 - 0.015 * aire, -0.06)},
                   codos={"d": (1, -0.6, -0.1), "i": (-1, -0.6, -0.1)},
                   pies={"d": (0.17, 0.2, 0.46), "i": (-0.17, 0.2, 0.44)},
                   pies_giro={"d": (-1.1, 0, 0), "i": (-1.1, 0, 0)},
                   rodillas={"d": (0.3, -1, -0.8), "i": (-0.3, -1, -0.8)})


def preso(tipo, t):
    """Camina con las manos en la nuca. Su arma se quedó atrás: va bajo el suelo y el juego la encoge."""
    bote = math.cos(t * 2 * math.tau)
    return Postura(pelvis=(0, 0.85 - 0.012 * bote, 0), torso=(-0.12, 0.05 * math.sin(t * math.tau), 0),
                   cabeza=(-0.3, 0, 0), arma_suelta=((0, -3.0, 0), (0, 0, 0)),
                   manos={"d": (0.1, 1.55, 0.06), "i": (-0.1, 1.55, 0.06)},
                   codos={"d": (1, 0.1, -0.2), "i": (-1, 0.1, -0.2)}, **_piernas_al_paso(t, PASO_PRESO))


CICLOS = {"arrastrar": (arrastrar, 0.7, 1), "rendido": (rendido, 3.0, 6), "preso": (preso, 0.6, 1),
          "quieto": (quieto, 4.0, 6), "apuntar": (apuntar, 2.4, 6), "agachado": (agachado, 2.4, 6),
          "correr": (correr, 0.8, 1), "avanzar": (avanzar, 0.8, 1), "herido": (herido, 4.0, 6)}
PROPIOS = {"ingeniero": {"trabajar": (trabajar, 0.9, 3)}, "medico": {"atender": (atender, 1.2, 4)}, "operador_dron": {"pilotar": (pilotar, 3.0, 5)}}


def animar(nodo, tipo):
    nodo.animation_data_create()

    def grabar(nombre, posturas):
        accion = bpy.data.actions.new(nombre)
        nodo.animation_data.action = accion
        for cuadro, postura in posturas:
            aplicar(nodo, postura.movimientos(tipo), cuadro)
        pista = nodo.animation_data.nla_tracks.new()
        pista.name = nombre
        pista.strips.new(nombre, 0, accion)
        nodo.animation_data.action = None

    ciclos = {**CICLOS, **PROPIOS.get(tipo, {})}
    for nombre, (funcion, segundos, paso) in ciclos.items():
        total = round(segundos * CUADROS)
        grabar(nombre, [(c, funcion(tipo, c / total)) for c in range(0, total + 1, paso)])
    for nombre, claves in caidas(tipo).items():
        grabar(nombre, [(round(s * CUADROS), p) for s, p in claves])


def crear(tipo, interior=False):
    limpiar()
    bpy.context.scene.render.fps = CUADROS
    nodo = esqueleto(tipo)
    m = Malla()
    cuerpo(m, tipo, interior)
    m.hueso = "arma"
    m.marco = mover(*ARMA)
    (fusil_viejo if interior and tipo == "fusilero" else TIPOS[tipo]["arma"])(m)
    figura = m.objeto("figura", nodo)
    figura.modifiers.new("esqueleto", 'ARMATURE').object = nodo
    animar(nodo, tipo)
    exportar("unidades/%s%s.glb" % (tipo, "_interior" if interior else ""), animado=True, camuflaje=True)


def crear_todos():
    for tipo in TIPOS:
        crear(tipo)


def crear_interior():
    for tipo in TIPOS:
        crear(tipo, interior=True)
