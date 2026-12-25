"""Los tres soldados: una malla con esqueleto por tipo y sus animaciones.

Cada animación es una función del tiempo que dice dónde van cadera, torso, pies y arma;
brazos y piernas se resuelven solos para que manos y pies lleguen a su sitio.
"""
import math

import bpy
from mathutils import Matrix, Vector

from comun import (A_BLENDER, BANDO, BANDO_OSCURO, Malla, color, exportar, girar, limpiar, mover, tono)

UNIFORME = color("7d7e5f")
UNIFORME_OSCURO = color("63644c")
CHALECO = color("4a4f40")
CORREA = color("363a31")
PIEL = color("cf9f7b")
METAL = color("26292d")
POLIMERO = color("3a3d3b")
BOTA = color("38322c")
LENTE = color("1c2a33")
COHETE = color("8a5a33")
CAJA_MUNICION = color("5c6142")

CUADROS = 30
PELVIS = Vector((0, 0.9, 0))
CINTURA = Vector((0, 0.95, 0))
CUELLO = Vector((0, 1.44, 0))
HOMBRO_X, HOMBRO_Y = 0.27, 1.36
BRAZO, ANTEBRAZO = 0.30, 0.36
CADERA_X = 0.11
MUSLO, CANILLA = 0.40, 0.38
TOBILLO = 0.12
# Donde queda la empuñadura del arma al construirla. Luego cada animación la mueve.
ARMA = Vector((0, 1.2, -0.4))
# Metros por ciclo de carrera. El juego usa el mismo número para no patinar.
ZANCADA = 1.9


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


TIPOS = {
    "fusilero": dict(arma=fusil, boca=(0, 0.075, -0.75), izquierda=(0, 0.02, -0.28)),
    "ametrallador": dict(arma=ametralladora, boca=(0, 0.08, -1.1), izquierda=(0, -0.02, -0.27)),
    "antiblindaje": dict(arma=lanzacohetes, boca=(0, 0.2, -0.94), izquierda=(0, 0.0, -0.19)),
}


# --- Cuerpo, de pie con los brazos colgando ---

def cuerpo(m, tipo):
    pesado = tipo == "ametrallador"
    for lado, s in ((1, "d"), (-1, "i")):
        x = CADERA_X * lado
        m.hueso = "muslo_" + s
        m.tubo((x, 0.94, 0), (x, 0.5, 0), 0.135, 0.1, UNIFORME_OSCURO)
        m.caja((0.07, 0.17, 0.13), (x + 0.12 * lado, 0.72, -0.01), CORREA, 0.012)
        m.hueso = "canilla_" + s
        m.tubo((x, 0.54, 0), (x, 0.14, 0.01), 0.1, 0.08, UNIFORME_OSCURO)
        m.caja((0.15, 0.16, 0.08), (x, 0.5, -0.085), CORREA, 0.015)
        m.anillos([(0.1, 0.09, 0.095), (0.26, 0.092, 0.097)], (x, 0, 0.01), BOTA)
        m.hueso = "pie_" + s
        m.anillos([(0, 0.088, 0.165), (0.07, 0.088, 0.165), (0.14, 0.072, 0.1)], (x, 0, -0.05), BOTA)

    m.hueso = "pelvis"
    m.anillos([(0.8, 0.18, 0.13), (0.92, 0.2, 0.14), (1.0, 0.19, 0.13)], (0, 0, 0), UNIFORME_OSCURO)
    m.anillos([(0.9, 0.212, 0.152), (0.97, 0.212, 0.152)], (0, 0, 0), CORREA)

    m.hueso = "torso"
    ancho = 1.1 if pesado else 1.0
    m.anillos([(0.94, 0.19, 0.13), (1.2, 0.21 * ancho, 0.14), (1.38, 0.24 * ancho, 0.14), (1.46, 0.15, 0.1)],
              (0, 0, 0), UNIFORME)
    m.anillos([(1.0, 0.215 * ancho, 0.165), (1.12, 0.225 * ancho, 0.18), (1.34, 0.225 * ancho, 0.18),
               (1.42, 0.17, 0.13)], (0, 0, 0), CHALECO)
    for x in (-0.13, 0.0, 0.13):
        m.caja((0.105, 0.17, 0.07), (x, 1.1, -0.2), CORREA, 0.012)
        m.caja((0.108, 0.045, 0.08), (x, 1.175, -0.202), CHALECO)
    for lado in (-1, 1):
        # Hombreras con el color del bando: junto al casco, es lo que más se ve desde arriba.
        a = 0.125 if pesado else 0.108
        m.anillos([(1.27, a * 0.85, a * 0.95), (1.37, a, a * 1.08), (1.45, a * 0.6, a * 0.7)],
                  (0.285 * lado * (1.06 if pesado else 1.0), 0, 0), BANDO)
    m.anillos([(1.42, 0.075, 0.075), (1.54, 0.075, 0.075)], (0, 0, 0), PIEL)
    if tipo == "fusilero":
        mochila_ligera(m)
    elif pesado:
        mochila_municion(m)
    else:
        mochila_cohetes(m)

    m.hueso = "cabeza"
    cabeza(m, tipo)

    for lado, s in ((1, "d"), (-1, "i")):
        x = HOMBRO_X * lado
        m.hueso = "brazo_" + s
        m.tubo((x, 1.4, 0), (x, HOMBRO_Y - BRAZO, 0), 0.095, 0.074, UNIFORME)
        m.hueso = "antebrazo_" + s
        m.tubo((x, HOMBRO_Y - BRAZO + 0.04, 0), (x, HOMBRO_Y - BRAZO - ANTEBRAZO + 0.04, 0), 0.075, 0.055, UNIFORME)
        m.caja((0.1, 0.11, 0.06), (x, HOMBRO_Y - BRAZO, 0.055), CORREA, 0.012)
        m.caja((0.09, 0.12, 0.1), (x, HOMBRO_Y - BRAZO - ANTEBRAZO, 0), CORREA, 0.018)


def mochila_ligera(m):
    m.anillos([(1.0, 0.15, 0.09), (1.06, 0.17, 0.11), (1.36, 0.16, 0.1), (1.43, 0.12, 0.06)],
              (0, 0, 0.25), UNIFORME_OSCURO)
    m.caja((0.22, 0.15, 0.07), (0, 1.13, 0.37), CHALECO, 0.015)
    m.tubo((-0.19, 1.46, 0.24), (0.19, 1.46, 0.24), 0.055, 0.055, UNIFORME)
    m.tubo((-0.13, 1.38, 0.3), (-0.17, 1.85, 0.34), 0.01, 0.006, METAL, 4)


def mochila_municion(m):
    """Un cajón grande y cuadrado: su silueta es la más ancha de los tres."""
    m.caja((0.5, 0.52, 0.27), (0, 1.17, 0.32), CAJA_MUNICION, 0.03)
    m.caja((0.52, 0.06, 0.29), (0, 1.3, 0.32), CORREA, 0.01)
    m.caja((0.52, 0.06, 0.29), (0, 1.04, 0.32), CORREA, 0.01)
    m.caja((0.4, 0.05, 0.2), (0, 1.45, 0.32), tono(CAJA_MUNICION, 1.25), 0.012)
    # Cuello alto del chaleco pesado.
    m.anillos([(1.38, 0.19, 0.16), (1.52, 0.165, 0.15)], (0, 0, 0.02), CHALECO)


def mochila_cohetes(m):
    m.caja((0.34, 0.42, 0.16), (0, 1.17, 0.26), UNIFORME_OSCURO, 0.03)
    for x, alto in ((-0.13, 0.0), (0.0, 0.07), (0.13, 0.0)):
        m.tubo((x, 0.98, 0.36), (x, 1.5 + alto, 0.36), 0.05, 0.05, CHALECO)
        m.tubo((x, 1.5 + alto, 0.36), (x, 1.62 + alto, 0.36), 0.062, 0.055, COHETE)
        m.tubo((x, 1.62 + alto, 0.36), (x, 1.74 + alto, 0.36), 0.055, 0.012, COHETE)


def cabeza(m, tipo):
    m.anillos([(1.49, 0.08, 0.085), (1.55, 0.125, 0.135), (1.7, 0.148, 0.155)], (0, 0, -0.02), PIEL)
    m.caja((0.05, 0.05, 0.05), (0, 1.61, -0.175), PIEL)
    if tipo == "ametrallador":
        m.anillos([(1.5, 0.1, 0.11), (1.56, 0.135, 0.15), (1.62, 0.14, 0.155)], (0, 0, -0.025), CORREA)
    m.caja((0.26, 0.075, 0.06), (0, 1.665, -0.155), LENTE, 0.012)
    if tipo == "antiblindaje":
        # Sombrero de ala: desde arriba se distingue de los cascos al instante.
        m.anillos([(1.7, 0.3, 0.32), (1.725, 0.31, 0.33), (1.745, 0.2, 0.215)], (0, 0, 0), BANDO)
        m.anillos([(1.735, 0.185, 0.2), (1.86, 0.165, 0.18), (1.895, 0.12, 0.135)], (0, 0, 0), BANDO)
        m.anillos([(1.745, 0.194, 0.209), (1.78, 0.19, 0.205)], (0, 0, 0), BANDO_OSCURO)
        return
    for lado in (-1, 1):
        m.caja((0.055, 0.12, 0.1), (0.16 * lado, 1.63, 0), POLIMERO, 0.012)
    m.anillos([(1.67, 0.19, 0.205), (1.72, 0.2, 0.215), (1.81, 0.18, 0.195), (1.88, 0.12, 0.13), (1.908, 0.04, 0.05)],
              (0, 0, 0.005), BANDO)
    m.anillos([(1.655, 0.196, 0.211), (1.69, 0.208, 0.223)], (0, 0, 0.005), BANDO_OSCURO)
    m.caja((0.09, 0.065, 0.05), (0, 1.76, -0.205), POLIMERO, 0.01)
    if tipo == "ametrallador":
        m.caja((0.3, 0.14, 0.05), (0, 1.6, 0.19), BANDO_OSCURO, 0.015)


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
    "fusilero": {"apuntar": ((0.15, 1.34, -0.24), (0, 0, 0)),
                 "quieto": ((0.17, 1.13, -0.22), (-0.55, 0.45, 0)),
                 "correr": ((0.2, 1.1, -0.2), (0.12, 0.85, 0.15))},
    "ametrallador": {"apuntar": ((0.17, 1.24, -0.2), (0, 0, 0)),
                     "quieto": ((0.23, 1.0, -0.16), (-0.2, 0.35, 0)),
                     "correr": ((0.24, 1.02, -0.14), (0.05, 0.5, 0))},
    "antiblindaje": {"apuntar": ((0.25, 1.36, -0.24), (0, 0, 0)),
                     "quieto": ((0.26, 1.33, -0.22), (0.22, 0, 0)),
                     "correr": ((0.26, 1.34, -0.22), (0.12, 0, 0))},
}


def quieto(tipo, t):
    aire = math.sin(t * math.tau)
    lugar, giro = PORTES[tipo]["quieto"]
    mira = 0.28 * math.sin(t * math.tau) ** 3
    return Postura(pelvis=(0, 0.87 + 0.004 * aire, 0), torso=(-0.04 - 0.012 * aire, 0, 0),
                   cabeza=(0, mira, 0), arma=lugar, arma_giro=(giro[0] + 0.02 * aire, *giro[1:]),
                   pies={"d": (0.17, TOBILLO, 0.06), "i": (-0.16, TOBILLO, -0.06)})


def apuntar(tipo, t):
    aire = math.sin(t * math.tau)
    lugar, giro = PORTES[tipo]["apuntar"]
    return Postura(pelvis=(0, 0.8 + 0.003 * aire, 0), torso=(-0.17 - 0.008 * aire, -0.12, 0),
                   cabeza=(-0.05, 0, -0.1), arma=lugar, arma_giro=giro,
                   pies={"d": (0.2, TOBILLO, 0.24), "i": (-0.17, TOBILLO, -0.26)})


def agachado(tipo, t):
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


CICLOS = {"quieto": (quieto, 4.0, 6), "apuntar": (apuntar, 2.4, 6), "agachado": (agachado, 2.4, 6),
          "correr": (correr, 0.8, 1), "avanzar": (avanzar, 0.8, 1)}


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

    for nombre, (funcion, segundos, paso) in CICLOS.items():
        total = round(segundos * CUADROS)
        grabar(nombre, [(c, funcion(tipo, c / total)) for c in range(0, total + 1, paso)])
    for nombre, claves in caidas(tipo).items():
        grabar(nombre, [(round(s * CUADROS), p) for s, p in claves])


def crear(tipo):
    limpiar()
    bpy.context.scene.render.fps = CUADROS
    nodo = esqueleto(tipo)
    m = Malla()
    cuerpo(m, tipo)
    m.hueso = "arma"
    m.marco = mover(*ARMA)
    TIPOS[tipo]["arma"](m)
    figura = m.objeto("figura", nodo)
    figura.modifiers.new("esqueleto", 'ARMATURE').object = nodo
    animar(nodo, tipo)
    exportar("unidades/%s.glb" % tipo, animado=True)


def crear_todos():
    for tipo in TIPOS:
        crear(tipo)
