"""Los soldados: una malla con esqueleto por tipo y sus animaciones.

Cada animación es una función del tiempo que dice dónde van cadera, torso, pies y arma;
brazos y piernas se resuelven solos para que manos y pies lleguen a su sitio.
"""
import math

import bpy
from mathutils import Matrix, Vector

from comun import A_BLENDER, INTERIOR, LITORAL, color, exportar, girar, limpiar, mover
from vestuario import (ACERO, ANTEBRAZO, BRAZO, CADERA_X, COHETE, HOMBRO_X, HOMBRO_Y, LENTE, LONA, MADERA, METAL, OXIDO, PLACA, POLIMERO,
                       CAJA_MUNICION, HIERBA, cartuchos, cuerpo, malla_de_soldado)

CUADROS = 30
PELVIS = Vector((0, 0.9, 0))
CINTURA = Vector((0, 0.95, 0))
CUELLO = Vector((0, 1.44, 0))
MUSLO, CANILLA = 0.40, 0.38
TOBILLO = 0.12
# Lo más que una postura puede meter en el suelo.
HUNDIDO = 0.01
# Donde queda la empuñadura del arma al construirla. Luego cada animación la mueve.
ARMA = Vector((0, 1.2, -0.4))
# Metros por ciclo de carrera. El juego usa el mismo número para no patinar.
ZANCADA = 1.9
PASO_AGAZAPADO = 1.45
PASO_ARRASTRE = 0.9
PASO_PRESO = 1.3


# --- Armas, con la empuñadura en el origen. Las del Interior van en ARMAS_INTERIOR ---

def fusil(m):
    """Corto y moderno: riel, mira de punto y empuñadura al frente."""
    m.tubo((0, 0.075, 0.2), (0, 0.075, 0.04), 0.016, 0.016, METAL, 8)
    m.caja((0.036, 0.11, 0.11), (0, 0.045, 0.235), POLIMERO, 0.012)
    m.caja((0.04, 0.03, 0.12), (0, 0.092, 0.2), POLIMERO, 0.008)
    m.caja((0.05, 0.065, 0.25), (0, 0.082, -0.08), METAL, 0.01)
    m.caja((0.045, 0.06, 0.19), (0, 0.035, -0.07), POLIMERO, 0.01)
    m.caja((0.036, 0.11, 0.045), (0, -0.03, 0.012), POLIMERO, 0.012, girar(x=-0.25))
    m.caja((0.03, 0.17, 0.06), (0, -0.06, -0.13), METAL, 0.008, girar(x=0.16))
    m.caja((0.052, 0.062, 0.27), (0, 0.078, -0.34), POLIMERO, 0.012)
    m.caja((0.03, 0.012, 0.46), (0, 0.118, -0.24), METAL, 0.003)
    m.caja((0.028, 0.08, 0.034), (0, 0.01, -0.36), POLIMERO, 0.01)
    m.tubo((0, 0.078, -0.46), (0, 0.078, -0.66), 0.013, 0.013, METAL, 8)
    m.tubo((0, 0.078, -0.64), (0, 0.078, -0.75), 0.022, 0.022, METAL, 8)
    m.caja((0.04, 0.05, 0.07), (0, 0.15, -0.1), POLIMERO, 0.01)
    m.caja((0.028, 0.03, 0.004), (0, 0.155, -0.137), LENTE)
    m.tubo((0.034, 0.085, -0.4), (0.034, 0.085, -0.49), 0.013, 0.016, POLIMERO, 6)


def fusil_viejo(m):
    """Madera y cargador curvo. Mide lo mismo que el otro."""
    m.caja((0.036, 0.1, 0.24), (0, 0.02, 0.2), MADERA, 0.014, girar(x=0.14))
    m.caja((0.04, 0.115, 0.02), (0, -0.0, 0.32), METAL, 0.004, girar(x=0.14))
    m.caja((0.046, 0.075, 0.3), (0, 0.06, -0.05), METAL, 0.01)
    m.tubo((0, 0.095, 0.08), (0, 0.095, -0.17), 0.022, 0.022, METAL, 8)
    m.caja((0.032, 0.11, 0.042), (0, -0.03, 0.03), MADERA, 0.012, girar(x=-0.3))
    for i in range(4):
        m.caja((0.028, 0.065, 0.07), (0, 0.0 - i * 0.052, -0.125 - 0.012 * i * i), OXIDO, 0.006, girar(x=-0.12 - 0.17 * i))
    m.caja((0.048, 0.052, 0.21), (0, 0.055, -0.31), MADERA, 0.014)
    m.caja((0.04, 0.03, 0.18), (0, 0.105, -0.3), MADERA, 0.012)
    m.tubo((0, 0.07, -0.41), (0, 0.07, -0.75), 0.012, 0.012, METAL, 8)
    m.tubo((0, 0.108, -0.38), (0, 0.108, -0.5), 0.01, 0.01, METAL, 6)
    m.caja((0.012, 0.06, 0.016), (0, 0.105, -0.68), METAL, 0.003)
    m.caja((0.026, 0.03, 0.03), (0, 0.125, -0.19), METAL, 0.004)


def ametralladora(m, interior=False):
    culata, guarda = (MADERA, MADERA) if interior else (POLIMERO, POLIMERO)
    m.caja((0.05, 0.13, 0.24), (0, 0.02, 0.25), culata, 0.02, girar(x=0.08))
    m.caja((0.085, 0.13, 0.4), (0, 0.06, -0.08), METAL, 0.014)
    m.caja((0.095, 0.03, 0.26), (0, 0.14, -0.1), METAL, 0.01)
    m.caja((0.036, 0.11, 0.05), (0, -0.055, 0.04), culata, 0.012, girar(x=-0.25))
    m.caja((0.07, 0.075, 0.24), (0, 0.045, -0.41), guarda, 0.016)
    m.tubo((0, 0.08, -0.5), (0, 0.08, -1.0), 0.024, 0.02, METAL, 10)
    m.tubo((0, 0.035, -0.5), (0, 0.035, -0.84), 0.013, 0.013, METAL, 6)
    m.tubo((0, 0.08, -0.98), (0, 0.08, -1.1), 0.034, 0.038, METAL, 10)
    for lado in (-1, 1):
        m.tubo((0.02 * lado, 0.04, -0.8), (0.1 * lado, -0.2, -0.88), 0.011, 0.011, METAL, 6)
        m.caja((0.035, 0.012, 0.03), (0.1 * lado, -0.2, -0.88), METAL)
    if interior:
        # Cinta suelta, sin caja.
        cartuchos(m, [((-0.05 - 0.008 * i, 0.09 - 0.034 * i, -0.1 + 0.02 * math.sin(i)), 0.2) for i in range(10)], 0.07)
        m.tubo((0, 0.08, -0.52), (0, 0.08, -0.92), 0.036, 0.036, METAL, 10)
    else:
        m.caja((0.15, 0.18, 0.18), (-0.1, -0.06, -0.12), CAJA_MUNICION, 0.02)
        m.caja((0.045, 0.06, 0.12), (0, 0.19, -0.1), POLIMERO, 0.012)
        m.caja((0.03, 0.035, 0.004), (0, 0.195, -0.162), LENTE)


def lanzacohetes(m):
    """Tubo grueso desechable con topes cuadrados y mira electrónica."""
    m.tubo((0, 0.2, 0.52), (0, 0.2, -0.8), 0.07, 0.07, PLACA, 14)
    for z0, z1 in ((0.6, 0.44), (-0.76, -0.94)):
        m.tubo((0, 0.2, z0), (0, 0.2, z1), 0.105, 0.105, POLIMERO, 8)
    m.tubo((0, 0.2, -0.935), (0, 0.2, -0.945), 0.07, 0.07, color("191c1d"), 12)
    m.tubo((0, 0.2, 0.1), (0, 0.2, 0.06), 0.075, 0.075, color("cf9f35"), 14)
    for z in (0.0, -0.19):
        m.caja((0.04, 0.14, 0.05), (0, 0.055, z), POLIMERO, 0.012)
    m.caja((0.09, 0.12, 0.2), (-0.12, 0.25, -0.18), POLIMERO, 0.02)
    m.tubo((-0.12, 0.27, -0.27), (-0.12, 0.27, -0.33), 0.034, 0.04, METAL, 10)
    m.tubo((-0.12, 0.27, -0.329), (-0.12, 0.27, -0.334), 0.034, 0.034, LENTE, 10)


def lanzagranadas_viejo(m):
    """Tubo delgado con forro de madera y la cabeza gorda del cohete por fuera."""
    m.tubo((0, 0.2, 0.62), (0, 0.2, 0.44), 0.085, 0.042, METAL, 12)
    m.tubo((0, 0.2, 0.46), (0, 0.2, -0.48), 0.04, 0.04, METAL, 12)
    m.tubo((0, 0.2, 0.22), (0, 0.2, -0.12), 0.056, 0.056, MADERA, 12)
    m.tubo((0, 0.2, -0.46), (0, 0.2, -0.56), 0.03, 0.03, COHETE, 10)
    m.tubo((0, 0.2, -0.56), (0, 0.2, -0.66), 0.032, 0.082, COHETE, 12)
    m.tubo((0, 0.2, -0.66), (0, 0.2, -0.72), 0.082, 0.082, OXIDO, 12)
    m.tubo((0, 0.2, -0.72), (0, 0.2, -0.94), 0.082, 0.012, COHETE, 12)
    m.caja((0.034, 0.13, 0.045), (0, 0.075, 0.0), MADERA, 0.012, girar(x=-0.2))
    m.caja((0.03, 0.12, 0.04), (0, 0.075, -0.19), MADERA, 0.012)
    m.caja((0.012, 0.09, 0.012), (0, 0.28, -0.34), METAL)
    m.caja((0.012, 0.08, 0.012), (0, 0.27, 0.02), METAL)


def pistola(m):
    m.caja((0.035, 0.12, 0.05), (0, -0.03, 0.01), POLIMERO, 0.006, girar(x=-0.15))
    m.caja((0.035, 0.045, 0.2), (0, 0.055, -0.05), METAL, 0.006)
    m.tubo((0, 0.06, -0.14), (0, 0.06, -0.17), 0.011, 0.011, METAL, 6)


def fusil_largo(m, interior=False):
    """Cañón largo con mira grande: la silueta más larga de todas."""
    caja = MADERA if interior else PLACA
    m.caja((0.04, 0.12, 0.26), (0, 0.015, 0.24), caja, 0.016, girar(x=0.06))
    if not interior:
        m.caja((0.036, 0.04, 0.16), (0, 0.098, 0.2), POLIMERO, 0.01)
        m.caja((0.034, 0.085, 0.075), (0, -0.02, -0.12), METAL, 0.008)
        m.tubo((0, 0.085, -1.06), (0, 0.085, -1.24), 0.03, 0.03, POLIMERO, 10)
    m.caja((0.046, 0.085, 0.36), (0, 0.06, -0.08), caja, 0.016)
    m.caja((0.034, 0.11, 0.042), (0, -0.03, 0.03), caja if interior else POLIMERO, 0.012, girar(x=-0.3))
    m.caja((0.048, 0.055, 0.34), (0, 0.055, -0.42), caja, 0.016)
    m.tubo((0, 0.085, -0.1), (0, 0.085, -1.24 if interior else -1.1), 0.016, 0.013, METAL, 8)
    m.tubo((0.02, 0.085, 0.03), (0.075, 0.06, 0.05), 0.007, 0.009, METAL, 6)
    m.tubo((0, 0.165, 0.08), (0, 0.165, -0.22), 0.021, 0.021, METAL, 10)
    m.tubo((0, 0.165, -0.2), (0, 0.165, -0.31), 0.023, 0.036, METAL, 10)
    m.tubo((0, 0.165, 0.06), (0, 0.165, 0.13), 0.023, 0.028, METAL, 10)
    m.tubo((0, 0.165, -0.309), (0, 0.165, -0.313), 0.031, 0.031, LENTE, 10)
    for z in (-0.02, -0.15):
        m.caja((0.026, 0.05, 0.03), (0, 0.128, z), METAL, 0.005)
    for z in (-0.5, -0.66):
        m.tubo((0, 0.08, z), (0, 0.08, z - 0.06), 0.034, 0.034, LONA if interior else HIERBA, 8)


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
    m.tubo((0, 0, BASE_MORTERO - 0.04), (0, 0, BOCA_MORTERO), 0.062, 0.055, OXIDO if m.ejercito == INTERIOR else PLACA, 10)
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


def puntas(malla):
    """De cada hueso, los vértices que más sobresalen: con esos basta para saber qué toca el suelo."""
    lados = [Vector((x, y, z)) for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) if x or y or z]
    por_hueso = {}
    for lugar, hueso in zip(malla.vertices, malla.huesos):
        por_hueso.setdefault(hueso, []).append(lugar)
    return {hueso: [max(lugares, key=lado.dot) for lado in lados]
            for hueso, lugares in por_hueso.items() if hueso not in ("arma", "boca")}


def asentar(movimientos, puntas):
    """Sube la postura si algo quedó bajo tierra: lo enterrado se dibujaría en silueta."""
    hondo = min((movimientos[hueso] @ p).y for hueso, lugares in puntas.items() for p in lugares)
    if hondo >= -HUNDIDO:
        return movimientos
    sube = mover(0, -HUNDIDO - hondo, 0)
    return {hueso: sube @ m for hueso, m in movimientos.items()}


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


def _zancada(t, largo=ZANCADA):
    """Un pie durante el ciclo: apoyado va hacia atrás; luego vuelve por el aire."""
    apoyo = 0.4
    medio = largo * apoyo / 2
    t %= 1.0
    if t < apoyo:
        a = t / apoyo
        z = -medio + 2 * medio * a
        return z, TOBILLO + 0.1 * max(a - 0.65, 0) / 0.35, -0.6 * max(a - 0.65, 0) / 0.35 + 0.2 * max(0.2 - a, 0) / 0.2
    a = (t - apoyo) / (1 - apoyo)
    z = medio * math.cos(a * math.pi)
    y = TOBILLO + 0.1 * (1 - a) ** 2 + 0.33 * math.sin(a * math.pi) ** 1.3 * (1.15 - 0.5 * a)
    return z, y, -0.9 * math.sin((1 - a) * math.pi / 2) * (1 - a) + 0.2 * a


def _piernas_corriendo(t, largo=ZANCADA, alza=1.0):
    pies, giros = {}, {}
    for lado, s, fase in ((1, "d", 0.0), (-1, "i", 0.5)):
        z, y, punta = _zancada(t + fase, largo)
        pies[s] = (0.1 * lado, TOBILLO + (y - TOBILLO) * alza, z)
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


def agazapado(tipo, t):
    """Corre doblado, con la cabeza abajo: le están tirando."""
    lugar, giro = PORTES[tipo]["correr"]
    vaiven = math.cos((t - 0.2) * math.tau)
    bote = math.cos((t - 0.2) * 2 * math.tau)
    baja = 0.0 if tipo in ("antiblindaje", "morterista") else 0.1
    return Postura(pelvis=(0, 0.64 - 0.025 * bote, 0.08), pelvis_giro=(-0.35, 0.12 * vaiven, 0),
                   torso=(-0.78, -0.14 * vaiven, 0.03 * vaiven), cabeza=(-0.35, 0, 0),
                   arma=(lugar[0], lugar[1] - baja, lugar[2] - 0.06),
                   arma_giro=(giro[0] - 0.25, giro[1] * 0.7, giro[2]), **_piernas_corriendo(t, PASO_AGAZAPADO, 0.6))


def pecho_tierra(tipo, t):
    """Tirado boca abajo, apoyado en los codos y con el arma al frente."""
    if tipo == "morterista":
        return servir(t)
    aire = math.sin(t * math.tau)
    en_hombro = tipo == "antiblindaje"
    return Postura(pelvis=(0, 0.17, 0.42), pelvis_giro=(-1.5, 0, 0), torso=(-1.27 - 0.01 * aire, 0, 0),
                   cabeza=(-0.12, 0.05 * aire, 0),
                   arma_suelta=((0.24 if en_hombro else 0.12, 0.42 if en_hombro else 0.34, -0.3), (0.02, 0, 0)),
                   codos={"d": (1, -0.5, 0.2), "i": (-0.8, -0.8, 0.1)},
                   pies={"d": (0.27, 0.13, 1.13), "i": (-0.2, 0.13, 1.16)},
                   pies_giro={"d": (-2.6, -0.4, 0), "i": (-2.7, 0.3, 0)},
                   rodillas={"d": (0.5, -1, 0), "i": (-0.4, -1, 0)})


def brincar(tipo):
    """Pasa un muro de 95 cm con una mano encima. Avanza 2 m: eso lo hace el juego."""
    lugar, giro = PORTES[tipo]["correr"]
    arma = dict(arma=lugar, arma_giro=giro)
    return [
        (0.0, correr(tipo, 0.85)),
        (0.16, Postura(pelvis=(0.02, 0.84, -0.04), pelvis_giro=(-0.15, 0, 0), torso=(-0.5, -0.12, 0.06),
                       cabeza=(-0.1, 0, 0), manos={"i": (-0.24, 1.0, -0.5)},
                       pies={"d": (0.15, 0.5, -0.26), "i": (-0.1, TOBILLO, 0.24)},
                       pies_giro={"d": (0.2, 0, 0), "i": (-0.5, 0, 0)}, **arma)),
        (0.32, Postura(pelvis=(0.07, 1.17, -0.02), pelvis_giro=(-0.1, 0.15, -0.3), torso=(-0.62, -0.1, -0.22),
                       cabeza=(-0.15, 0, 0), manos={"i": (-0.26, 1.0, -0.16)},
                       pies={"d": (0.32, 1.12, -0.42), "i": (0.02, 0.66, 0.38)},
                       pies_giro={"d": (0.3, 0, 0), "i": (-0.9, 0, 0)},
                       rodillas={"d": (0.5, 0.6, -1), "i": (0, 0.1, -1)}, **arma)),
        (0.46, Postura(pelvis=(0.06, 1.1, -0.04), pelvis_giro=(0, 0.1, -0.2), torso=(-0.45, -0.1, -0.1),
                       cabeza=(-0.2, 0, 0), manos={"i": (-0.32, 1.0, 0.14)},
                       pies={"d": (0.22, 0.58, -0.42), "i": (0.0, 1.13, 0.16)},
                       pies_giro={"d": (0.2, 0, 0), "i": (-0.4, 0, 0)},
                       rodillas={"d": (0.2, 0.2, -1), "i": (-0.2, 0.8, -1)}, **arma)),
        (0.62, Postura(pelvis=(0.02, 0.68, 0.0), pelvis_giro=(-0.2, 0, 0), torso=(-0.55, 0, 0),
                       cabeza=(-0.15, 0, 0), pies={"d": (0.13, TOBILLO, -0.2), "i": (-0.1, 0.5, 0.06)},
                       pies_giro={"d": (0, 0, 0), "i": (-0.4, 0, 0)}, **arma)),
        (0.8, correr(tipo, 0.22)),
    ]


def lanzar(tipo):
    """Una granada por encima del hombro. Sale de la mano a los 0.36 s."""
    suya = dict(arma=(-0.04, 1.06, -0.26), arma_giro=(-0.55, 0.6, 0.25))
    if tipo in ("antiblindaje", "morterista"):
        suya = dict(arma=(-0.2, 1.3, -0.2), arma_giro=(0.3, 0.2, 0))
    firmes = dict(pies={"d": (0.19, TOBILLO, 0.32), "i": (-0.16, TOBILLO, -0.3)})
    return [
        (0.0, quieto(tipo, 0)),
        (0.2, Postura(pelvis=(0.02, 0.8, 0.09), pelvis_giro=(0, -0.35, 0), torso=(0.14, -0.75, 0.08),
                      cabeza=(0.12, -0.1, 0), manos={"d": (0.5, 1.56, 0.36)},
                      codos={"d": (1, 0.1, 0.4), "i": (-0.6, -1, 0)}, **suya, **firmes)),
        (0.36, Postura(pelvis=(0, 0.83, -0.08), pelvis_giro=(-0.05, 0.1, 0), torso=(-0.24, 0.25, 0),
                       cabeza=(0.05, 0, 0), manos={"d": (0.24, 1.86, -0.3)},
                       codos={"d": (1, 0.2, 0), "i": (-0.6, -1, 0)}, **suya, **firmes)),
        (0.5, Postura(pelvis=(0, 0.77, -0.13), pelvis_giro=(-0.1, 0.3, 0), torso=(-0.52, 0.45, 0),
                      cabeza=(-0.05, 0, 0), manos={"d": (-0.02, 1.0, -0.66)},
                      codos={"d": (1, -0.3, 0), "i": (-0.6, -1, 0)}, **suya, **firmes)),
        (0.8, quieto(tipo, 0)),
    ]


def recargar(tipo):
    """De rodillas: cambia el cargador, corre el cerrojo o mete otro cohete, según el arma."""
    lugar, giro = PORTES[tipo]["apuntar"]
    inicio = agachado(tipo, 0)
    if tipo == "tirador":
        def con_mano(mano, inclina=0.0):
            p = agachado(tipo, 0)
            p.manos = {"d": mano}
            p.arma_giro = (0.03 + inclina, 0, -0.12)
            return p
        return [(0.0, inicio), (0.25, con_mano((0.27, 1.06, -0.32))), (0.4, con_mano((0.29, 1.13, -0.32), 0.05)),
                (0.6, con_mano((0.29, 1.13, -0.14), 0.08)), (0.8, con_mano((0.29, 1.13, -0.32), 0.05)),
                (0.95, con_mano((0.27, 1.06, -0.32))), (1.2, inicio)]
    if tipo == "antiblindaje":
        def rodilla(**cambios):
            p = agachado(tipo, 0)
            p.arma, p.arma_giro = (0.24, 1.22, -0.2), (-0.42, 0.1, 0)
            p.torso = (-0.32, -0.1, 0)
            p.__dict__.update(cambios)
            return p
        return [(0.0, inicio), (0.35, rodilla()), (0.7, rodilla(manos={"i": (-0.34, 0.92, 0.2)}, torso=(-0.22, 0.25, 0))),
                (1.15, rodilla(manos={"i": (0.06, 0.62, -0.62)}, torso=(-0.45, -0.25, 0))),
                (1.4, rodilla(manos={"i": (0.1, 0.72, -0.5)}, torso=(-0.42, -0.25, 0))),
                (1.7, rodilla()), (2.1, inicio)]
    lento = 1.45 if tipo == "ametrallador" else 1.0

    def bajada(mano=None):
        p = agachado(tipo, 0)
        p.arma, p.arma_giro = (lugar[0], lugar[1] - 0.13, lugar[2]), (0.24, 0.12, -0.45)
        p.cabeza = (-0.4, -0.1, 0)
        if mano:
            p.manos = {"i": mano}
        return p
    return [(0.0, inicio), (0.22 * lento, bajada()), (0.5 * lento, bajada((-0.22, 0.6, 0.0))),
            (0.85 * lento, bajada((0.08, 0.62, -0.38))), (1.02 * lento, bajada((0.09, 0.7, -0.38))),
            (1.25 * lento, bajada((0.12, 0.82, -0.38))), (1.6 * lento, inicio)]


def caidas(tipo):
    """Cuatro muertes: (segundo, postura)."""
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
    hincado = dict(pies={"d": (0.17, 0.15, 0.46), "i": (-0.17, 0.15, 0.44)}, pies_giro={"d": (-1.1, 0, 0), "i": (-1.1, 0, 0)},
                   rodillas={"d": (0.3, -1, -0.8), "i": (-0.3, -1, -0.8)})
    # Se le doblan las rodillas, se queda hincado un momento y se va de cara.
    de_rodillas = [
        (0.0, apuntar(tipo, 0)),
        (0.3, Postura(pelvis=(0, 0.5, 0.12), torso=(-0.3, 0.12, 0.06), cabeza=(-0.5, 0.1, 0.1),
                      arma_suelta=((0.4, 0.42, -0.36), (-0.6, 0.4, 0.8)),
                      manos={"d": (0.3, 0.72, -0.24), "i": (-0.02, 0.86, -0.26)}, **hincado)),
        (0.42, Postura(pelvis=(0, 0.44, 0.14), torso=(-0.22, 0.12, 0.04), cabeza=(-0.75, 0.1, 0.1),
                       arma_suelta=((0.46, suelo, -0.46), (0, 0.7, 1.5)),
                       manos={"d": (0.1, 0.72, -0.24), "i": (-0.04, 0.8, -0.26)}, **hincado)),
        (1.2, Postura(pelvis=(0, 0.42, 0.13), torso=(-0.42, 0.16, 0.1), cabeza=(-1.0, 0.1, 0.16),
                      arma_suelta=((0.46, suelo, -0.46), (0, 0.7, 1.5)),
                      manos={"d": (0.14, 0.58, -0.3), "i": (-0.1, 0.62, -0.32)}, **hincado)),
        (1.62, Postura(pelvis=(0.03, 0.2, 0.02), pelvis_giro=(-1.2, 0.1, 0), torso=(-1.46, -0.3, 0.1), cabeza=(-1.4, -0.7, 0),
                       arma_suelta=((0.46, suelo, -0.46), (0, 0.7, 1.5)),
                       manos={"d": (0.2, 0.07, -0.62), "i": (-0.4, 0.06, 0.02)},
                       codos={"d": (1, 0.1, 0.4), "i": (-1, 0.2, 0)},
                       pies={"d": (0.13, 0.12, 0.6), "i": (-0.26, 0.12, 0.46)},
                       pies_giro={"d": (-1.5, -0.3, 0), "i": (-1.5, 0.5, 0)},
                       rodillas={"d": (0.4, -1, 0), "i": (-0.7, -1, 0)})),
    ]
    # Le pegan de lado: gira y se va hecho bolita.
    de_costado = [
        (0.0, apuntar(tipo, 0)),
        (0.18, Postura(pelvis=(0.06, 0.72, 0), pelvis_giro=(0, 0.2, -0.2), torso=(-0.3, 0.45, -0.35), cabeza=(-0.4, 0.3, -0.2),
                       arma=(0.2, 1.2, -0.26), arma_giro=(-0.4, 0.5, -0.4))),
        (0.46, Postura(pelvis=(0.16, 0.36, 0), pelvis_giro=(-0.2, 0.2, -0.9), torso=(-0.4, 0.4, -1.0), cabeza=(-0.4, 0.2, -0.9),
                       arma_suelta=((0.66, 0.3, -0.62), (0.1, 0.9, 0.9)),
                       manos={"d": (0.62, 0.22, -0.36), "i": (0.3, 0.5, -0.34)},
                       pies={"d": (-0.1, 0.13, -0.22), "i": (-0.32, 0.18, 0.1)})),
        (0.72, Postura(pelvis=(0.18, 0.19, 0.02), pelvis_giro=(-0.25, 0.15, -1.5), torso=(-0.34, 0.2, -1.5), cabeza=(-0.6, 0.2, -1.35),
                       arma_suelta=((0.86, suelo, -0.7), (0, 1.2, 1.5)),
                       manos={"d": (0.46, 0.08, -0.34), "i": (0.38, 0.16, -0.3)},
                       codos={"d": (0.4, -0.2, -1), "i": (0.2, 0.6, -1)},
                       pies={"d": (-0.18, 0.1, -0.2), "i": (-0.42, 0.16, 0.06)},
                       pies_giro={"d": (0.2, 0.2, -1.4), "i": (-0.2, 0.2, -1.4)},
                       rodillas={"d": (0.1, 0.1, -1), "i": (0.1, 0.3, -1)})),
    ]
    return {"caer_atras": de_espaldas, "caer_adelante": de_frente, "caer_de_rodillas": de_rodillas, "caer_de_lado": de_costado}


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


def herido_de_lado(tipo, t):
    """Hecho bolita, se mece y encoge las piernas."""
    mece = math.sin(t * math.tau * 2)
    aprieta = max(math.sin(t * math.tau), 0.0)
    final = caidas(tipo)["caer_de_lado"][-1][1]
    final.torso = (-0.34 - 0.10 * aprieta + 0.03 * mece, 0.2, -1.5)
    final.cabeza = (-0.6 - 0.35 * aprieta, 0.2, -1.35)
    final.manos = {"d": (0.46, 0.08, -0.34 + 0.02 * mece), "i": (0.38, 0.16 + 0.015 * mece, -0.3)}
    final.pies = {"d": (-0.18 + 0.07 * aprieta, 0.1, -0.2 - 0.08 * aprieta), "i": (-0.42 + 0.12 * aprieta, 0.16, 0.06 - 0.1 * aprieta)}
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
          "correr": (correr, 0.8, 1), "avanzar": (avanzar, 0.8, 1), "herido": (herido, 4.0, 6),
          "herido_de_lado": (herido_de_lado, 4.6, 6),
          "agazapado": (agazapado, 0.6, 1), "pecho_tierra": (pecho_tierra, 2.4, 6),
          "trabajar": (trabajar, 0.9, 3)}
RECARGAN = ("fusilero", "ametrallador", "antiblindaje", "tirador", "ingeniero")
PROPIOS = {"medico": {"atender": (atender, 1.2, 4)}, "operador_dron": {"pilotar": (pilotar, 3.0, 5)}}


def animar(nodo, tipo, malla):
    nodo.animation_data_create()
    salientes = puntas(malla)

    def grabar(nombre, posturas):
        accion = bpy.data.actions.new(nombre)
        nodo.animation_data.action = accion
        for cuadro, postura in posturas:
            movimientos = postura.movimientos(tipo)
            if not nombre.startswith(("caer", "herido")):
                # El que cae sí se hunde: la mochila se aplasta y ya no se dibuja en silueta.
                movimientos = asentar(movimientos, salientes)
            aplicar(nodo, movimientos, cuadro)
        pista = nodo.animation_data.nla_tracks.new()
        pista.name = nombre
        pista.strips.new(nombre, 0, accion)
        nodo.animation_data.action = None

    ciclos = {**CICLOS, **PROPIOS.get(tipo, {})}
    for nombre, (funcion, segundos, paso) in ciclos.items():
        total = round(segundos * CUADROS)
        grabar(nombre, [(c, funcion(tipo, c / total)) for c in range(0, total + 1, paso)])
    gestos = {"brincar": brincar(tipo), "lanzar": lanzar(tipo), **caidas(tipo)}
    if tipo in RECARGAN:
        gestos["recargar"] = recargar(tipo)
    for nombre, claves in gestos.items():
        grabar(nombre, [(round(s * CUADROS), p) for s, p in claves])


# Del mismo largo que las otras: la boca del arma no cambia de lugar.
ARMAS_INTERIOR = {"fusilero": fusil_viejo, "ametrallador": lambda m: ametralladora(m, True), "antiblindaje": lanzagranadas_viejo,
                  "tirador": lambda m: fusil_largo(m, True)}


def crear(tipo, ejercito=LITORAL):
    limpiar()
    bpy.context.scene.render.fps = CUADROS
    nodo = esqueleto(tipo)
    m = malla_de_soldado(ejercito)
    cuerpo(m, tipo, ejercito)
    m.hueso = "arma"
    m.marco = mover(*ARMA)
    arma = TIPOS[tipo]["arma"]
    (ARMAS_INTERIOR.get(tipo, arma) if ejercito == INTERIOR else arma)(m)
    figura = m.objeto("figura", nodo)
    figura.modifiers.new("esqueleto", 'ARMATURE').object = nodo
    animar(nodo, tipo, m)
    exportar("unidades/%s%s.glb" % (tipo, "_interior" if ejercito == INTERIOR else ""), animado=True, camuflaje=True)


def crear_todos():
    for tipo in TIPOS:
        crear(tipo)


def crear_interior():
    for tipo in TIPOS:
        crear(tipo, INTERIOR)
