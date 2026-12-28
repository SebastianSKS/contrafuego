"""Quien levanta los edificios. Lleva casco y chaleco: nadie lo confunde con un soldado.

Usa el esqueleto de los soldados, pero solo sabe andar, pegar tabique y martillar. En el
hueso del arma lleva su bote de mezcla."""
import math

import bpy

from comun import INTERIOR, LITORAL, color, exportar, girar, limpiar, mover, tono
from soldado import ARMA, CUADROS, TOBILLO, Postura, _piernas_al_paso, aplicar, asentar, esqueleto, puntas
from vestuario import (ACERO, CEJA, CUERO_OSCURO, HOMBRO_X, LADOS, MADERA, MANTA, MEZCLILLA, MEZCLILLA_VIEJA, PIELES, brazos, cadera, craneo,
                       malla_de_soldado, piernas, tronco)

# Metros por ciclo al andar. El juego usa el mismo número.
PASO = 1.3
CASCO = {LITORAL: color("e8e4d6"), INTERIOR: color("e0a92e")}
CHALECO = color("d8641f")
REFLEJO = color("d9d6b0")
MEZCLA = color("8f8b82")
BOTE = color("d9d5c8")
# Cualquiera sirve: solo se usa para la mano que sostiene un arma, y aquí las dos van sueltas.
COMO = "ingeniero"


def vestir(m, ejercito):
    piel = PIELES[1 + ejercito * 2]
    camisa = MANTA if ejercito == INTERIOR else color("5f7681")
    piernas(m, MEZCLILLA_VIEJA if ejercito == INTERIOR else MEZCLILLA, CUERO_OSCURO, 0.008)
    m.hueso = "pelvis"
    cadera(m, MEZCLILLA, CUERO_OSCURO)
    m.caja((0.05, 0.2, 0.04), (0.17, 0.86, 0.02), MADERA, 0.008)
    m.hueso = "torso"
    tronco(m, camisa, 1.02, 0.045 if ejercito == INTERIOR else 0.0)
    # Chaleco abierto con franjas que brillan.
    ancho = 0.05 if ejercito == INTERIOR else 0.012
    m.anillos([(0.98, 0.158 + ancho * 0.6, 0.118 + ancho), (1.06, 0.163 + ancho * 0.7, 0.122 + ancho), (1.22, 0.182, 0.132 + ancho * 0.5),
               (1.35, 0.2, 0.134), (1.41, 0.17, 0.112)], (0, 0, 0.003), CHALECO)
    m.anillos([(1.09, 0.17 + ancho * 0.6, 0.127 + ancho), (1.13, 0.174 + ancho * 0.5, 0.13 + ancho * 0.8)], (0, 0, 0.003), REFLEJO)
    for x in (-0.1, 0.1):
        m.caja((0.035, 0.32, 0.29), (x, 1.27, 0.0), REFLEJO, 0.01)
    m.caja((0.045, 0.4, 0.05), (0, 1.2, -0.13 - ancho * 0.7), camisa, 0.01)
    m.hueso = "cabeza"
    craneo(m, piel, CEJA if ejercito == INTERIOR else None)
    m.caja((0.07, 0.022, 0.02), (0, 1.583, -0.108), CEJA, 0.006)
    casco = CASCO[ejercito]
    m.anillos([(1.672, 0.118, 0.14), (1.682, 0.12, 0.143), (1.69, 0.098, 0.12), (1.74, 0.094, 0.116), (1.79, 0.076, 0.096), (1.822, 0.045, 0.06),
               (1.832, 0.012, 0.018)], (0, 0, 0.0), casco)
    m.anillos([(1.674, 0.06, 0.05), (1.686, 0.062, 0.054)], (0, 0, -0.135), casco)
    m.caja((0.022, 0.03, 0.2), (0, 1.823, 0.0), tono(casco, 0.9), 0.008)
    brazos(m, camisa, piel, 1.0, piel)
    for lado, s in LADOS:
        m.hueso = "antebrazo_" + s
        m.anillos([(1.035, 0.06, 0.064), (1.05, 0.066, 0.07), (1.09, 0.066, 0.07), (1.1, 0.06, 0.063)], (HOMBRO_X * lado, 0, 0), tono(camisa, 0.85))
    m.hueso = "antebrazo_d"
    # La cuchara de albañil, en la mano.
    m.marco = mover(HOMBRO_X, 0.7, -0.06)
    m.caja((0.028, 0.03, 0.1), (0, 0, 0), MADERA, 0.008)
    m.perfil([(-0.05, 0.0), (-0.19, 0.0), (-0.19, 0.012), (-0.05, 0.012)], -0.045, 0.045, ACERO, 'x')
    m.hueso = "arma"
    m.marco = mover(*ARMA)
    m.tubo((0, -0.16, 0), (0, 0.16, 0), 0.115, 0.145, BOTE, 12)
    m.tubo((0, 0.13, 0), (0, 0.165, 0), 0.15, 0.15, tono(BOTE, 0.85), 12)
    m.tubo((0, 0.155, 0), (0, 0.17, 0), 0.128, 0.128, MEZCLA, 12)
    m.marco = mover(0, 0, 0)


def quieto(t):
    """Se seca el sudor de cuando en cuando."""
    aire = math.sin(t * math.tau)
    seca = max(math.sin(t * math.tau - 0.6), 0.0) ** 2
    return Postura(pelvis=(0.02, 0.87 + 0.003 * aire, 0), torso=(-0.03 - 0.012 * aire, 0.05, 0), cabeza=(-0.05 - 0.12 * seca, 0.25 * aire, 0),
                   arma_suelta=((-0.42, 0.17, -0.12), (0, 0, 0)),
                   manos={"d": (0.29 - 0.17 * seca, 0.8 + 0.9 * seca, -0.06 - 0.12 * seca), "i": (-0.24, 0.98, 0.02)},
                   codos={"d": (1, -0.4, 0.2), "i": (-1, 0, 0.5)},
                   pies={"d": (0.17, TOBILLO, 0.02), "i": (-0.15, TOBILLO, -0.06)})


def cargar(t):
    """El bote lleno de mezcla, al hombro."""
    bote = math.cos(t * 2 * math.tau)
    vaiven = math.sin(t * math.tau)
    return Postura(pelvis=(0, 0.85 - 0.014 * bote, 0), pelvis_giro=(0, 0.1 * vaiven, 0), torso=(-0.1, -0.06 * vaiven, 0.07), cabeza=(0, 0, 0.12),
                   arma_suelta=((0.24, 1.6 - 0.014 * bote, 0.0), (0, 0, -0.12)),
                   manos={"d": (0.36, 1.66 - 0.014 * bote, -0.1), "i": (-0.32, 0.8, 0.02 - 0.22 * vaiven)},
                   codos={"d": (1, -0.3, -0.5), "i": (-1, -0.2, 0.6)}, **_piernas_al_paso(t, PASO))


def pegar(t):
    """De pie ante el muro: embarra la mezcla con la cuchara y asienta el tabique a golpecitos."""
    embarra = math.sin(t * math.tau)
    golpe = max(math.sin(t * math.tau * 4), 0.0) if t > 0.55 else 0.0
    alto = 1.02 + 0.05 * math.sin(t * math.tau * 0.5)
    return Postura(pelvis=(0, 0.84, 0.04), torso=(-0.32, 0.12 * embarra, 0), cabeza=(-0.22, 0.1 * embarra, 0),
                   arma_suelta=((-0.44, 0.17, -0.12), (0, 0, 0)),
                   manos={"d": (0.12 + 0.16 * embarra * (1.0 if t < 0.55 else 0.2), alto + 0.03 + 0.09 * golpe, -0.46), "i": (-0.17, alto, -0.44)},
                   codos={"d": (1, -0.5, 0.3), "i": (-1, -0.5, 0.3)},
                   pies={"d": (0.17, TOBILLO, 0.14), "i": (-0.15, TOBILLO, -0.12)})


def martillar(t):
    golpe = max(math.sin(t * math.tau), -0.35)
    return Postura(pelvis=(0, 0.46, 0.08), torso=(-0.62 + 0.12 * golpe, 0.12 * golpe, 0), cabeza=(-0.3, 0, 0),
                   arma_suelta=((-0.46, 0.17, -0.3), (0, 0, 0)),
                   manos={"d": (0.15, 0.44 + 0.3 * golpe, -0.46 + 0.08 * golpe), "i": (-0.13, 0.34, -0.42)},
                   pies={"d": (0.17, 0.15, 0.46), "i": (-0.19, TOBILLO, -0.26)},
                   pies_giro={"d": (-1.0, -0.1, 0), "i": (0, 0.1, 0)},
                   rodillas={"d": (0.2, -1, -0.8), "i": (-0.3, 0.6, -1)})


def cubrirse(t):
    """En cuclillas y con las manos en el casco: están tirando cerca."""
    tiembla = 0.008 * math.sin(t * math.tau * 5)
    return Postura(pelvis=(0, 0.36, 0.1), torso=(-0.85, tiembla, 0), cabeza=(-0.55, 0, 0),
                   arma_suelta=((-0.46, 0.17, -0.3), (0, 0, 0)),
                   manos={"d": (0.13, 0.98 + tiembla, -0.44), "i": (-0.13, 0.98 + tiembla, -0.44)},
                   codos={"d": (1, -0.7, -0.2), "i": (-1, -0.7, -0.2)},
                   pies={"d": (0.17, 0.15, 0.3), "i": (-0.17, TOBILLO, -0.2)},
                   pies_giro={"d": (-0.8, -0.1, 0), "i": (0, 0.1, 0)},
                   rodillas={"d": (0.3, 0.2, -1), "i": (-0.3, 0.6, -1)})


CICLOS = {"quieto": (quieto, 4.0, 6), "cargar": (cargar, 0.9, 3), "pegar": (pegar, 2.4, 3), "martillar": (martillar, 0.8, 3),
          "cubrirse": (cubrirse, 1.2, 3)}


def crear(ejercito):
    limpiar()
    bpy.context.scene.render.fps = CUADROS
    nodo = esqueleto(COMO)
    m = malla_de_soldado(ejercito)
    vestir(m, ejercito)
    m.objeto("figura", nodo).modifiers.new("esqueleto", 'ARMATURE').object = nodo
    nodo.animation_data_create()
    salientes = puntas(m)
    for nombre, (funcion, segundos, paso) in CICLOS.items():
        accion = bpy.data.actions.new(nombre)
        nodo.animation_data.action = accion
        total = round(segundos * CUADROS)
        for cuadro in range(0, total + 1, paso):
            aplicar(nodo, asentar(funcion(cuadro / total).movimientos(COMO), salientes), cuadro)
        pista = nodo.animation_data.nla_tracks.new()
        pista.name = nombre
        pista.strips.new(nombre, 0, accion)
        nodo.animation_data.action = None
    exportar("edificios/albanil%s.glb" % ("_interior" if ejercito == INTERIOR else ""), animado=True, camuflaje=True)


def crear_todos():
    crear(LITORAL)
    crear(INTERIOR)
