"""Piezas del mapa: el juego las repite y estira según las celdas.

Las de casa y muro miran hacia +Z con la pared en z = 0. Las que miden 1 x 1 x 1
se estiran al tamaño de cada construcción. Lo blanco toma el color que dé el juego.
"""
import math
import random

from comun import BANDO, Malla, color, exportar, girar, limpiar, mover, tono
import gente
import marcas
import muebles
import puerto
import salitre
from edificios import saco, tinaco, varillas

BLANCO = (1.0, 1.0, 1.0)
PIEDRA = color("8b8678")
PIEDRA_OSCURA = color("6d6a60")
MARCO = color("e0d8c4")
VIDRIO = color("2b3f49")
PUERTA = color("5d4630")
TEJA = color("8f5a45")
TRONCO = color("564636")
PINO = color("4c5a3a")
HOJA = color("6f7443")
METAL = color("4b5053")
OXIDO = color("8a5236")
HUECO = color("191b1c")
HOLLIN = color("2f2b28")
LADRILLO = color("8a5746")
BLOCK = color("a19d92")
JACARANDA = color("84749c")
MADERA = color("8a7146")

# Marcas inventadas: las de la costa son del bando 0 y las de tierra adentro, del 1.
# (nombre de la pieza, letrero, fondo, letra, emblema). La diagonal parte el renglón.
MARCAS = (
    ("litoral_1", "BRISA 24", "2b6c8f", "f4f1e6", "e6c14c"),
    ("litoral_2", "FARMACIA/CORAL", "d9707a", "fbf3e8", "2f7f86"),
    ("litoral_3", "MARISCOS/EL ANCLA", "f0e4c2", "28496b", "c94f45"),
    ("litoral_4", "ABARROTES/LA MAREA", "3f8f7c", "f6efd6", "28496b"),
    ("interior_1", "PRONTO 24", "9c2f2a", "f7e7b8", "e0a830"),
    ("interior_2", "FARMACIA/SIERRA", "4f7a3f", "f4f1e6", "9c2f2a"),
    ("interior_3", "TORTILLERÍA/LA MILPA", "e0b64a", "6e2a22", "4f7a3f"),
    ("interior_4", "CARNES/EL MEZQUITE", "6b4a32", "f3dfb0", "b8322f"),
)


def muro_casa():
    m = Malla()
    m.sombra = (0.0, 0.45, 0.8)
    m.pared = True
    m.tramos([(z, [(-0.5, 0), (0.5, 0), (0.5, 0.45), (0.5, 1), (-0.5, 1), (-0.5, 0.45)]) for z in (-0.5, 0.5)], BLANCO)
    m.objeto("casa_muro")


def techo_casa():
    """Dos aguas: cumbre a lo largo de X. Mide 1 x 1 x 1 con aleros."""
    m = Malla()
    filas = 6
    for lado in (-1, 1):
        for i in range(filas):
            # Cada hilera de tejas monta sobre la de abajo.
            z0, z1 = 0.5 - i * 0.5 / filas, 0.5 - (i + 1.25) * 0.5 / filas
            y0, y1 = i / filas, min((i + 1.25) / filas, 1.0)
            z1 = max(z1, 0.0)
            t = tono(TEJA, 0.94 + 0.12 * (i % 2))
            m.perfil([(z0 * lado, y0 - 0.02), (z0 * lado, y0 + 0.12), (z1 * lado, y1 + 0.02), (z1 * lado, y1 - 0.06)],
                     -0.5, 0.5, t, 'x')
    m.caja((1.0, 0.12, 0.05), (0, 1.02, 0), tono(TEJA, 0.8))
    m.objeto("casa_techo")
    f = Malla()
    f.pared = True
    # El hastial es pared: toma el color de la fachada.
    f.perfil([(-0.46, 0.0), (0.46, 0.0), (0.0, 0.94)], -0.47, 0.47, BLANCO, 'x')
    f.objeto("casa_hastial")


def piezas_casa():
    m = Malla()
    m.caja((1.06, 1.26, 0.1), (0, 0, 0.02), MARCO)
    m.caja((0.86, 1.06, 0.12), (0, 0, 0.03), VIDRIO)
    m.caja((0.06, 1.06, 0.14), (0, 0, 0.03), MARCO)
    m.caja((0.86, 0.06, 0.14), (0, 0.12, 0.03), MARCO)
    m.caja((1.2, 0.09, 0.24), (0, -0.66, 0.08), MARCO)
    m.objeto("casa_ventana")
    m = Malla()
    for lado in (-1, 1):
        m.caja((0.42, 1.24, 0.07), (0.75 * lado, 0, 0.05), BLANCO)
        for i in range(5):
            m.caja((0.32, 0.05, 0.1), (0.75 * lado, -0.44 + i * 0.22, 0.05), tono(BLANCO, 0.7))
    m.objeto("casa_postigos")
    m = Malla()
    m.caja((1.3, 2.2, 0.12), (0, 1.1, 0.02), MARCO)
    m.caja((1.06, 2.04, 0.14), (0, 1.02, 0.03), PUERTA)
    for y in (0.55, 1.4):
        m.caja((0.74, 0.62, 0.17), (0, y, 0.03), tono(PUERTA, 1.25))
    m.caja((0.08, 0.08, 0.24), (0.4, 1.0, 0.03), METAL)
    m.caja((1.7, 0.1, 0.62), (0, 2.36, 0.26), TEJA, 0, girar(x=0.25))
    m.objeto("casa_puerta")
    m = Malla()
    m.caja((0.7, 1.5, 0.7), (0, 0.75, 0), color("a08a78"), 0.03)
    m.caja((0.84, 0.16, 0.84), (0, 1.5, 0), PIEDRA_OSCURA, 0.03)
    for x in (-0.16, 0.16):
        m.tubo((x, 1.55, 0), (x, 1.82, 0), 0.11, 0.09, TEJA)
    m.objeto("casa_chimenea")
    m = Malla()
    m.sombra = (0.0, 0.5, 0.75)
    m.pared = True
    m.caja((1.0, 1.0, 1.0), (0, 0.5, 0), BLANCO)
    m.objeto("casa_zocalo")


def piezas_calle():
    """Planta baja: comercios con su cortina y su letrero, y herrería."""
    for clave, frase, fondo, letra, emblema in MARCAS:
        marcas.comercio(clave, frase, fondo, letra, emblema)
    m = Malla()
    # Reja de herrería sobre la ventana.
    for i in range(6):
        m.caja((0.03, 1.2, 0.03), (-0.45 + i * 0.18, 0, 0.17), METAL)
    for y in (-0.55, 0.0, 0.55):
        m.caja((1.02, 0.035, 0.03), (0, y, 0.17), METAL)
    m.objeto("casa_reja")


def piezas_guerra():
    """Lo que dejó el combate: tablas, hollín, boquetes, azoteas reventadas y escombro."""
    azar = random.Random(7)
    m = Malla()
    m.caja((1.0, 1.2, 0.06), (0, 0, 0.02), HUECO)
    for i in range(4):
        m.caja((1.24, 0.22, 0.05), (0, -0.44 + i * 0.29, 0.08), tono(MADERA, azar.uniform(0.8, 1.15)), 0,
               girar(z=azar.uniform(-0.09, 0.09)))
    m.caja((0.14, 1.3, 0.05), (0.2, 0, 0.12), tono(MADERA, 0.8), 0, girar(z=0.5))
    m.objeto("ventana_tapiada")
    m = Malla()
    m.caja((1.06, 1.26, 0.06), (0, 0, 0.0), MARCO)
    m.caja((0.92, 1.12, 0.08), (0, 0, 0.0), HUECO)
    for x, y, g in ((-0.3, -0.45, 0.5), (0.3, -0.42, -0.4), (0.36, 0.4, 0.7)):
        m.caja((0.26, 0.2, 0.09), (x, y, 0.0), VIDRIO, 0, girar(z=g))
    # Lengua de hollín hacia arriba.
    m.perfil([(-0.5, 0.6), (0.5, 0.6), (0.62, 1.0), (0.34, 1.3), (0.1, 1.12), (-0.16, 1.42), (-0.55, 1.05)],
             -0.02, 0.015, HOLLIN)
    m.objeto("ventana_quemada")

    def mancha(radio, z, tinte, lados=9, fondo=0.05):
        puntos = []
        for k in range(lados):
            r = radio * azar.uniform(0.72, 1.12)
            puntos.append((r * math.cos(k * math.tau / lados), r * 0.95 * math.sin(k * math.tau / lados)))
        m.perfil(puntos, z - fondo, z, tinte)

    m = Malla()
    mancha(1.2, 0.012, HOLLIN, 11)
    mancha(0.92, 0.028, tono(BLOCK, 0.8), 10)
    mancha(0.76, 0.04, HUECO, 9)
    for k in range(7):
        # Ladrillos que asoman por el borde roto, más abajo que arriba.
        a = math.pi * (0.95 + 1.1 * k / 6) + azar.uniform(-0.1, 0.1)
        m.caja((0.26, 0.12, 0.13), (0.72 * math.cos(a), 0.7 * math.sin(a), 0.04), tono(LADRILLO, azar.uniform(0.75, 1.1)), 0,
               girar(z=azar.uniform(-0.2, 0.2)))
    for k in range(3):
        m.tubo((-0.3 + k * 0.3, 0.68, 0.0), (-0.35 + k * 0.32, 0.25, 0.3), 0.018, 0.018, OXIDO, 4)
    m.objeto("boquete")
    m = Malla()
    # Rociada de esquirlas.
    for k in range(13):
        x, y, r = azar.uniform(-0.9, 0.9), azar.uniform(-0.8, 0.8), azar.uniform(0.05, 0.13)
        m.marco = mover(x, y, 0)
        mancha(r, 0.012, tono(BLOCK, azar.uniform(0.6, 0.8)), 5)
    m.objeto("esquirlas")
    m = Malla()
    for k in range(16):
        a, r = azar.uniform(0, math.tau), azar.uniform(0, 1) ** 0.7
        t = azar.uniform(0.16, 0.42) * (1.15 - r * 0.6)
        m.caja((t, t * 0.6, t * 0.8), (1.1 * r * math.cos(a), t * 0.2 + 0.16 * (1 - r), 0.3 + 0.32 * r * math.sin(a)),
               tono((BLOCK, LADRILLO, BLOCK, MARCO)[k % 4], azar.uniform(0.75, 1.05)), 0,
               girar(azar.uniform(-0.6, 0.6), azar.uniform(0, 3), azar.uniform(-0.6, 0.6)))
    m.tubo((-0.5, 0.1, 0.3), (-0.8, 0.6, 0.45), 0.018, 0.018, OXIDO, 4)
    m.tubo((0.3, 0.1, 0.35), (0.55, 0.5, 0.3), 0.018, 0.018, OXIDO, 4)
    m.objeto("escombro")
    m = Malla()
    # Losa reventada: un hueco de bordes quebrados, con trozos vencidos hacia adentro.
    def losa(puntos, y, tinte):
        m.pieza([(x, h, z) for h in (y - 0.05, y) for x, z in puntos],
                [[0, 1, 2, 3, 4, 5, 6, 7, 8], [9, 10, 11, 12, 13, 14, 15, 16, 17]]
                + [[k, (k + 1) % 9, 9 + (k + 1) % 9, 9 + k] for k in range(9)], tinte)
    borde = [(-1.7, -0.9), (-0.7, -1.35), (0.2, -1.0), (1.3, -1.45), (1.75, -0.3), (1.25, 0.5), (1.5, 1.2), (0.1, 1.05), (-1.3, 1.3)]
    losa([(x * 1.22, z * 1.2) for x, z in borde], 0.015, HOLLIN)
    losa(borde, 0.03, HUECO)
    for x, z, a, f, g, inclina in ((-1.15, -0.75, 0.95, 0.7, 0.4, 0.3), (0.95, -0.95, 1.0, 0.6, -0.35, 0.28),
                                   (1.2, 0.75, 0.7, 0.8, 0.2, -0.3), (-0.75, 0.85, 1.1, 0.55, -0.15, -0.3)):
        m.caja((a, 0.12, f), (x, 0.03, z), tono(BLOCK, azar.uniform(0.75, 1.0)), 0, girar(inclina, g, 0.12))
    for x, z, dx, dz in ((-1.5, 0.1, 0.8, 0.1), (-0.2, -1.05, 0.1, 0.7), (0.2, -1.0, 0.0, 0.5), (1.5, 0.1, -0.7, 0.1),
                         (0.4, 1.0, -0.1, -0.7), (0.0, 1.0, 0.2, -0.5)):
        m.tubo((x, 0.03, z), (x + dx, azar.uniform(0.06, 0.3), z + dz), 0.02, 0.02, OXIDO, 4)
    for k in range(9):
        t = azar.uniform(0.12, 0.3)
        m.caja((t, t * 0.6, t * 0.8), (azar.uniform(-2.0, 2.0), t * 0.25, azar.uniform(-1.7, 1.7)),
               tono(BLOCK, azar.uniform(0.7, 1.05)), 0, girar(y=azar.uniform(0, 3)))
    m.objeto("azotea_reventada")


def piezas_azotea():
    m = Malla()
    m.caja((1.0, 0.1, 1.0), (0, 0.05, 0), BLANCO)
    m.objeto("azotea_piso")
    m = Malla()
    # Tramo de pretil de 1 m de largo en X, con la pared en z = 0.
    m.pared = True
    m.caja((1.0, 0.5, 0.18), (0, 0.25, -0.09), BLANCO)
    m.caja((1.0, 0.07, 0.24), (0, 0.52, -0.09), tono(BLANCO, 0.8))
    m.objeto("azotea_pretil")
    m = Malla()
    m.caja((1.0, 0.22, 0.18), (0, 0.11, -0.09), BLANCO)
    for x, y, a in ((-0.36, 0.3, 0.26), (-0.1, 0.24, 0.3), (0.33, 0.33, 0.24)):
        m.caja((a, y, 0.17), (x, 0.15 + y / 2, -0.09), LADRILLO)
    m.objeto("azotea_pretil_roto")
    m = Malla()
    tinaco(m, 0, 0, 0)
    m.objeto("azotea_tinaco")
    m = Malla()
    varillas(m, 0, 0, 0, 0.7)
    m.objeto("azotea_varillas")
    m = Malla()
    # Tendedero con ropa y tanque de gas.
    for x in (-1.1, 1.1):
        m.tubo((x, 0, 0), (x, 1.3, 0), 0.025, 0.025, METAL, 4)
    m.caja((2.2, 0.015, 0.015), (0, 1.25, 0), METAL)
    for x, alto, t in ((-0.75, 0.6, "d8d3c6"), (-0.2, 0.45, "b04a4a"), (0.25, 0.55, "5b7396"), (0.72, 0.4, "d3b65a")):
        m.caja((0.4, alto, 0.03), (x, 1.24 - alto / 2, 0), color(t), 0, girar(x=0.07))
    m.tubo((1.5, 0, 0.3), (1.5, 0.9, 0.3), 0.2, 0.2, color("c9ccc8"), 10)
    m.tubo((1.5, 0.9, 0.3), (1.5, 1.05, 0.3), 0.2, 0.08, color("c9ccc8"), 10)
    m.objeto("azotea_tendedero")


def muros():
    """Tramos de 1 m a lo largo de X, centrados en su celda."""
    m = Malla()
    for fila in range(6):
        corrido = 0.25 if fila % 2 else 0.0
        for z in (-0.17, 0.17):
            for i in range(2):
                saco(m, (-0.25 + i * 0.5 + corrido - 0.12, fila * 0.155, z * (1.0 - fila * 0.05)), math.pi / 2)
    m.objeto("sacos")
    m = Malla()
    m.sombra = (0.0, 1.2, 0.72)
    azar = random.Random(4)
    m.caja((1.0, 2.35, 0.62), (0, 1.17, 0), PIEDRA)
    for fila in range(7):
        x = -0.5
        while x < 0.499:
            ancho = min(azar.uniform(0.28, 0.5), 0.5 - x)
            if 0.5 - x - ancho < 0.15:
                ancho = 0.5 - x
            t = tono(PIEDRA, azar.uniform(0.88, 1.14))
            m.caja((ancho - 0.03, 0.3, 0.72), (x + ancho / 2, 0.17 + fila * 0.33, 0), t, 0.02)
            x += ancho
    m.caja((1.0, 0.16, 0.86), (0, 2.45, 0), PIEDRA_OSCURA, 0.03)
    m.objeto("muro")


def destrozos():
    """Lo que queda de un muro, unos costales, un árbol o un puente."""
    azar = random.Random(23)
    m = Malla()
    for k in range(26):
        t = azar.uniform(0.14, 0.44)
        x, z = azar.uniform(-0.5, 0.5), azar.gauss(0, 0.38)
        m.caja((t * 1.2, t * 0.7, t), (x, max(0.24 - abs(z) * 0.3, 0.02) * azar.uniform(0.3, 1.0) + t * 0.2, z),
               tono((PIEDRA, PIEDRA_OSCURA, PIEDRA)[k % 3], azar.uniform(0.72, 1.08)), 0.015,
               girar(azar.uniform(-0.5, 0.5), azar.uniform(0, 3), azar.uniform(-0.5, 0.5)))
    m.objeto("muro_caido")
    m = Malla()
    for k in range(7):
        saco(m, (azar.uniform(-0.4, 0.4), azar.choice((0.0, 0.0, 0.1)), azar.uniform(-0.6, 0.6)), azar.uniform(0, 3), azar.uniform(0.4, 0.52))
    for k in range(3):
        # Arena regada de los que reventaron.
        x, z, r = azar.uniform(-0.3, 0.3), azar.uniform(-0.5, 0.5), azar.uniform(0.28, 0.45)
        m.anillos([(-0.02, r, r * 0.8), (0.07, r * 0.4, r * 0.3)], (x, 0, z), tono(color("8f7b54"), azar.uniform(0.85, 1.05)))
    m.objeto("sacos_rotos")
    m = Malla()
    m.tubo((0, -0.1, 0), (0.01, 0.32, 0), 0.19, 0.16, TRONCO, 7)
    for k in range(6):
        a = k * math.tau / 6
        m.tubo((0.1 * math.cos(a), 0.28, 0.1 * math.sin(a)), (0.12 * math.cos(a), azar.uniform(0.4, 0.66), 0.12 * math.sin(a)),
               0.045, 0.008, color("a98d62"), 4)
    m.objeto("tocon")
    for n, (x, z) in enumerate(((0.3, 0.12), (-0.26, 0.2), (0.12, -0.34))):
        m = Malla()
        # Un tramo de piso hundido por una orilla: tablas parejas sobre dos vigas.
        m.marco = mover(0, 0.08, 0) @ girar(x=x, z=z)
        for k in range(6):
            largo = azar.uniform(1.5, 2.0) if azar.random() < 0.75 else azar.uniform(0.7, 1.1)
            m.caja((0.33, 0.08, largo), (-0.88 + k * 0.35, 0, (1.9 - largo) / 2 * azar.choice((-1, 1))), tono(MADERA, azar.uniform(0.5, 0.88)))
        for v in (-0.55, 0.55):
            m.caja((2.3, 0.16, 0.16), (0, -0.12, v), tono(MADERA, 0.36))
        m.marco = mover(0, 0, 0)
        a = azar.uniform(0, 6)
        m.tubo((1.1 * math.cos(a), -0.3, 1.1 * math.sin(a)), (1.2 * math.cos(a), azar.uniform(0.5, 0.95), 1.2 * math.sin(a)), 0.1, 0.07, tono(MADERA, 0.42), 6)
        m.objeto("puente_pedazo_%d" % n)
    m = Malla()
    # Un boquete de orillas astilladas en el piso.
    m.pieza([(0.42 * azar.uniform(0.7, 1.2) * math.cos(k * math.tau / 9), h, 0.42 * azar.uniform(0.7, 1.2) * math.sin(k * math.tau / 9))
             for h in (0.0, 0.02) for k in range(9)],
            [list(range(9)), list(range(9, 18))] + [[k, (k + 1) % 9, 9 + (k + 1) % 9, 9 + k] for k in range(9)], HUECO)
    for k in range(6):
        a = azar.uniform(0, math.tau)
        m.caja((0.16, 0.05, azar.uniform(0.3, 0.7)), (0.45 * math.cos(a), 0.06, 0.45 * math.sin(a)), tono(MADERA, azar.uniform(0.45, 0.8)), 0,
               girar(azar.uniform(-0.4, 0.4), azar.uniform(0, 3), azar.uniform(-0.2, 0.2)))
    m.objeto("tablas_rotas")


def ramas(m, azar, cuantas, desde, largo, tinte):
    """Tronco torcido y ramas que se abren. Devuelve las puntas."""
    codo = (azar.uniform(-0.12, 0.12), desde, azar.uniform(-0.12, 0.12))
    m.tubo((0, -0.1, 0), codo, 0.17, 0.11, tinte, 6)
    puntas = []
    for k in range(cuantas):
        a = (k + azar.uniform(-0.3, 0.3)) * math.tau / cuantas
        alza = azar.uniform(0.55, 1.1)
        medio = (codo[0] + largo * 0.5 * math.cos(a), desde + largo * alza * 0.5, codo[2] + largo * 0.5 * math.sin(a))
        punta = (medio[0] + largo * 0.45 * math.cos(a + 0.4), medio[1] + largo * alza * 0.5, medio[2] + largo * 0.45 * math.sin(a + 0.4))
        m.tubo((codo[0], desde - 0.08, codo[2]), medio, 0.08, 0.05, tinte, 5)
        m.tubo(medio, punta, 0.05, 0.015, tinte, 4)
        puntas += [medio, punta]
    return puntas


def follaje(m, azar, x, y, z, radio, cuantas, tinte, alto=0.8, hoja=0.15):
    """Una copa de hojas sueltas: claras por fuera y arriba, oscuras por dentro."""
    for _ in range(cuantas):
        a, h = azar.uniform(0, math.tau), azar.uniform(-0.75, 1.0)
        r = radio * azar.uniform(0.45, 1.0) ** 0.5 * azar.uniform(0.85, 1.12)
        ancho = math.sqrt(max(1.0 - h * h, 0.0))
        t = hoja * azar.uniform(0.6, 1.25)
        m.marco = mover(x + r * ancho * math.cos(a), y + r * h * alto, z + r * ancho * math.sin(a)) \
            @ girar(azar.uniform(0, 6.3), azar.uniform(0, 6.3), azar.uniform(0, 6.3))
        claro = 0.62 + 0.3 * (h + 0.75) / 1.75 + 0.22 * (r / radio - 0.6) + azar.uniform(-0.12, 0.12)
        # Un ramito: dos triángulos doblados. El juego los pinta por ambos lados.
        m.pieza([(-t, 0, 0), (0, 0.1 * t, -t * 0.7), (t, 0, 0), (0, 0.1 * t, t * 0.7)],
                [[0, 1, 2], [0, 2, 3]], tono(tinte, claro))
    m.marco = mover(0, 0, 0)


def arboles():
    azar = random.Random(11)
    m = Malla()
    # Pino seco: pisos de ramas caídas y huecos por donde se ve el tronco.
    m.tubo((0, -0.1, 0), (0.05, 3.6, 0), 0.16, 0.03, TRONCO, 6)
    for i in range(8):
        r = 1.15 * (1 - i / 9.0) + 0.1
        for k in range(9):
            a = k * math.tau / 9 + i * 0.7 + azar.uniform(-0.2, 0.2)
            largo = r * azar.uniform(0.7, 1.15)
            m.marco = mover(0, 0.85 + i * 0.36, 0) @ girar(y=a) @ girar(z=azar.uniform(-0.45, -0.12))
            t = tono(PINO, azar.uniform(0.68, 1.15) + i * 0.025)
            m.pieza([(0.05, 0.06, 0), (largo * 0.6, 0, -0.24), (largo, -0.07, 0), (largo * 0.6, 0, 0.24), (largo * 0.5, 0.12, 0)],
                    [[0, 1, 2, 3], [0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]], t)
    m.marco = mover(0, 0, 0)
    m.objeto("arbol_pino")
    for nombre, tinte, hojas in (("arbol_roble", HOJA, 220), ("arbol_jacaranda", JACARANDA, 200)):
        m = Malla()
        puntas = ramas(m, azar, 5, 1.25, 1.35, TRONCO)
        for x, y, z in puntas:
            follaje(m, azar, x, y + 0.2, z, 0.58, hojas // 2, tinte)
        follaje(m, azar, 0, 2.55, 0, 0.75, hojas, tinte)
        m.objeto(nombre)
    m = Malla()
    m.tubo((0, -0.1, 0), (0.06, 3.2, 0), 0.14, 0.03, TRONCO, 6)
    for i in range(5):
        follaje(m, azar, 0, 1.3 + i * 0.58, 0, 0.6 - i * 0.07, 170, tono(HOJA, 1.05), 1.0, 0.13)
    m.objeto("arbol_alamo")
    # Quemado por la guerra: solo queda el esqueleto.
    m = Malla()
    for x, y, z in ramas(m, azar, 5, 1.5, 1.3, color("2b2724")):
        m.tubo((x, y, z), (x * 1.25 + azar.uniform(-0.2, 0.2), y + azar.uniform(0.2, 0.5), z * 1.25 + azar.uniform(-0.2, 0.2)),
               0.025, 0.006, color("332e2a"), 4)
    m.objeto("arbol_quemado")
    # Sin hojas: ramas que se vuelven a abrir hasta quedar en varas.
    m = Malla()
    vara = color("5a5048")
    puntas = ramas(m, azar, 6, 1.7, 1.7, vara)
    for x, y, z in puntas:
        for _ in range(5):
            a = math.atan2(z, x) + azar.uniform(-1.1, 1.1)
            largo = azar.uniform(0.45, 0.95)
            medio = (x + largo * 0.5 * math.cos(a), y + largo * azar.uniform(0.15, 0.5), z + largo * 0.5 * math.sin(a))
            m.tubo((x, y, z), medio, 0.026, 0.014, vara, 3)
            for lado in (-0.5, 0.45):
                m.tubo(medio, (medio[0] + largo * 0.5 * math.cos(a + lado), medio[1] + largo * azar.uniform(0.1, 0.4), medio[2] + largo * 0.5 * math.sin(a + lado)),
                       0.013, 0.004, vara, 3)
    m.objeto("arbol_seco")
    # Le quedan unas cuantas hojas cafés.
    m = Malla()
    puntas = ramas(m, azar, 5, 1.45, 1.45, TRONCO)
    for x, y, z in puntas:
        for _ in range(3):
            a = azar.uniform(0, math.tau)
            m.tubo((x, y, z), (x + 0.5 * math.cos(a), y + azar.uniform(0.15, 0.5), z + 0.5 * math.sin(a)), 0.02, 0.005, TRONCO, 3)
        follaje(m, azar, x, y + 0.25, z, 0.55, 42, color("6b5a38"), hoja=0.085)
    follaje(m, azar, 0, 2.5, 0, 0.7, 50, color("5f5234"), hoja=0.085)
    m.objeto("arbol_ralo")
    # Lo partió un proyectil: el tronco astillado y la copa tirada al lado.
    m = Malla()
    corteza, pulpa = color("4a4037"), color("a58a62")
    m.tubo((0, -0.1, 0), (0.07, 1.55, 0.03), 0.2, 0.14, corteza, 7)
    for k in range(9):
        a = k * math.tau / 9
        m.tubo((0.07 + 0.1 * math.cos(a), 1.45, 0.03 + 0.1 * math.sin(a)),
               (0.1 + 0.13 * math.cos(a) + azar.uniform(-0.06, 0.06), 1.6 + azar.uniform(0.1, 0.65), 0.03 + 0.13 * math.sin(a)), 0.045, 0.004,
               pulpa if k % 3 else corteza, 3)
    m.tubo((0.42, 0.16, -0.25), (2.35, 0.34, -1.0), 0.14, 0.07, corteza, 6)
    for k in range(9):
        desde = 0.45 + 0.06 * k
        base = (0.42 + 1.93 * desde, 0.2 + 0.18 * desde, -0.25 - 0.75 * desde)
        a = azar.uniform(-1.3, 1.3)
        m.tubo(base, (base[0] + 0.8 * math.cos(a), base[1] + azar.uniform(0.0, 0.7), base[2] - 0.3 + 0.8 * math.sin(a)), 0.045, 0.006, corteza, 4)
    m.objeto("arbol_partido")


def punto():
    m = Malla()
    m.anillos([(0, 0.34, 0.34), (0.16, 0.28, 0.28)], (0, 0, 0), PIEDRA)
    m.tubo((0, 0.1, 0), (0, 4.2, 0), 0.06, 0.045, METAL, 7)
    m.anillos([(4.18, 0.05, 0.05), (4.25, 0.09, 0.09), (4.33, 0.04, 0.04)], (0, 0, 0), color("d0b04a"))
    for i, (giro, x, z) in enumerate(((0.3, 0.62, 0.25), (1.4, -0.45, 0.5), (2.5, -0.2, -0.65))):
        m.marco = mover(x, 0, z) @ girar(y=giro)
        m.caja((0.66, 0.36, 0.46), (0, 0.18, 0), tono(MADERA, 1.0 + i * 0.08), 0.02)
        for lado in (-1, 1):
            m.caja((0.06, 0.38, 0.48), (0.22 * lado, 0.19, 0), tono(MADERA, 0.7))
        m.caja((0.68, 0.05, 0.48), (0, 0.36, 0), tono(MADERA, 1.2))
    m.marco = mover(0, 0, 0)
    m.objeto("punto_base")
    m = Malla()
    cortes = [(i * 0.26, 0.1 * math.sin(i * 1.3) * min(i, 2) / 2) for i in range(6)]
    for (x0, z0), (x1, z1) in zip(cortes, cortes[1:]):
        cara = ((x0, z0, -0.42), (x1, z1, -0.42), (x1, z1, 0.42), (x0, z0, 0.42))
        m.pieza([(x, y, z + g) for g in (0, 0.03) for x, z, y in cara],
                [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], BLANCO)
    m.objeto("punto_bandera")


def piezas_derrumbe():
    """Lo que queda de una casa: muros quebrados, montones de cascajo y losas vencidas."""
    azar = random.Random(23)
    polvo = color("9a917f")
    for n, alturas in enumerate(((0.35, 0.8, 0.62, 1.05, 0.7, 0.9), (1.1, 0.95, 0.5, 0.62, 0.3, 0.42)), 1):
        # Un metro de muro. La cara de afuera va en z = 0 y toma el color de la fachada.
        m = Malla()
        for z0, z1, tinte, baja in ((-0.03, 0.0, BLANCO, 0.0), (-0.24, -0.03, LADRILLO, 0.06)):
            pts = [(-0.5, 0.0), (0.5, 0.0)] + [(0.5 - k * 0.2, a - baja) for k, a in enumerate(alturas)]
            m.perfil(pts, z0, z1, tinte)
        for k, a in enumerate(alturas[1:5]):
            m.caja((0.17, 0.09, 0.2), (0.3 - k * 0.2, a - 0.03, -0.13), tono(LADRILLO, azar.uniform(0.75, 1.1)), 0,
                   girar(azar.uniform(-0.3, 0.3), azar.uniform(-0.5, 0.5), azar.uniform(-0.3, 0.3)))
        m.objeto("muro_roto_%d" % n)
    for n in range(1, 4):
        m = Malla()
        # Montículo de polvo y encima los pedazos.
        lados = 9
        anillos = []
        for r, h in ((1.45, -0.05), (0.95, 0.2), (0.4, 0.36)):
            anillos.append([(r * azar.uniform(0.82, 1.15) * math.cos(k * math.tau / lados), h * azar.uniform(0.8, 1.25),
                             r * azar.uniform(0.82, 1.15) * math.sin(k * math.tau / lados)) for k in range(lados)])
        for abajo, arriba, t in ((0, 1, 0.92), (1, 2, 1.0)):
            for k in range(lados):
                j = (k + 1) % lados
                a, b, c, d = anillos[abajo][k], anillos[abajo][j], anillos[arriba][j], anillos[arriba][k]
                m.pieza([a, b, c, d, (0, -0.3, 0)], [[0, 1, 2], [0, 2, 3], [0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]],
                        tono(polvo, t * azar.uniform(0.92, 1.08)))
        m.pieza(anillos[2] + [(0, 0.44, 0), (0, -0.3, 0)], [[k, (k + 1) % lados, lados + c] for k in range(lados) for c in (0, 1)], polvo)
        for k in range(20):
            a, r = azar.uniform(0, math.tau), 1.35 * azar.uniform(0, 1) ** 0.6
            t = azar.uniform(0.16, 0.46) * (1.1 - r * 0.3)
            m.caja((t, t * 0.55, t * 0.8), (r * math.cos(a), 0.4 * (1 - r / 1.45) + t * 0.12, r * math.sin(a)),
                   tono((BLOCK, LADRILLO, BLOCK, LADRILLO, MARCO)[k % 5], azar.uniform(0.7, 1.05)), 0,
                   girar(azar.uniform(-0.7, 0.7), azar.uniform(0, 3), azar.uniform(-0.7, 0.7)))
        m.objeto("cascajo_%d" % n)
    m = Malla()
    # Losa de azotea caída, apoyada en una orilla y con las varillas de fuera.
    contorno = [(-1.2, -0.8), (0.9, -0.9), (1.25, -0.2), (0.95, 0.35), (1.1, 0.8), (-0.6, 0.9), (-0.95, 0.4), (-1.3, 0.1)]
    m.marco = mover(0, 0.36, 0) @ girar(x=0.24, z=0.12) @ girar(x=math.pi / 2)
    m.perfil(contorno, -0.09, 0.09, BLOCK)
    m.perfil([(x * 0.93, y * 0.93) for x, y in contorno], -0.1, 0.1, tono(BLOCK, 0.86))
    for k in range(5):
        y = -0.7 + k * 0.3
        m.tubo((1.0, y, 0), (1.55 + azar.uniform(-0.1, 0.2), y + azar.uniform(-0.1, 0.1), azar.uniform(-0.3, 0.1)), 0.02, 0.02, OXIDO, 4)
    m.objeto("losa_caida")
    m = Malla()
    for k in range(4):
        m.caja((azar.uniform(1.6, 2.4), 0.12, 0.14), (azar.uniform(-0.3, 0.3), 0.16 + k * 0.12, azar.uniform(-0.35, 0.35)),
               tono(MADERA, azar.uniform(0.45, 0.8)), 0, girar(azar.uniform(-0.1, 0.1), azar.uniform(-0.7, 0.7), azar.uniform(-0.12, 0.12)))
    m.objeto("vigas_caidas")


def defensas():
    """Lo que levanta el ingeniero: tramos de 1 m a lo largo de X, centrados en su celda."""
    azar = random.Random(11)
    tierra = color("7a6545")
    m = Malla()
    for fila in range(5):
        corrido = 0.25 if fila % 2 else 0.0
        for z in (-0.17, 0.17) if fila < 4 else (0.0,):
            for i in range(2):
                saco(m, (-0.37 + i * 0.5 + corrido, fila * 0.155, z * (1.0 - fila * 0.08)), math.pi / 2)
    m.objeto("costales")

    m = Malla()
    # Dos rollos de concertina, uno detrás del otro, sostenidos por estacas cruzadas.
    alambre = color("8d8f8c")
    for z, fase in ((-0.2, 0.0), (0.2, 0.5)):
        puntos = []
        pasos = 28
        for i in range(pasos + 1):
            a = i * math.tau * 3.5 / pasos + fase
            puntos.append((-0.5 + i / pasos, 0.36 + 0.34 * math.sin(a), z + 0.34 * math.cos(a)))
        for i, (a, b) in enumerate(zip(puntos, puntos[1:])):
            m.tubo(a, b, 0.017, 0.017, tono(alambre, 0.8 if i % 3 else 1.15), 4)
            if i % 2:
                m.caja((0.09, 0.02, 0.02), a, tono(alambre, 1.25), 0, girar(y=i * 0.9, z=0.7))
    for lado in (-1, 1):
        m.caja((0.07, 1.15, 0.07), (0, 0.44, 0), tono(MADERA, 0.75), 0, girar(x=0.62 * lado))
    m.objeto("alambre")

    m = Malla()
    # Apenas asoma: tierra removida, el plato y una estaca con el color de quien la puso.
    m.anillos([(0.0, 0.42, 0.4), (0.05, 0.3, 0.28)], (0, 0, 0), tono(tierra, 0.85))
    m.anillos([(0.04, 0.2, 0.2), (0.12, 0.2, 0.2), (0.14, 0.17, 0.17)], (0, 0, 0), color("4d523a"))
    m.anillos([(0.13, 0.08, 0.08), (0.17, 0.07, 0.07)], (0, 0, 0), color("2b2d28"))
    m.tubo((0.3, 0, 0.28), (0.3, 0.62, 0.28), 0.014, 0.014, METAL, 5)
    m.perfil([(0.3, 0.62), (0.3, 0.42), (0.56, 0.52)], 0.27, 0.29, BANDO)
    m.objeto("mina")

    # El suelo es plano: el hueco lo sugieren el fondo oscuro y los taludes. El juego pone el
    # fondo en cada celda y un lado donde no sigue la trinchera; "trinchera" es para el retrato.
    def fondo(m):
        m.caja((1.0, 0.03, 1.0), (0, 0.02, 0), color("3b3022"))

    def lado(m, z, tablas=True):
        perfil = [(0.4 * z, 0.0), (0.46 * z, 0.5), (0.68 * z, 0.62), (0.95 * z, 0.4), (1.3 * z, 0.0)]
        m.perfil(perfil, -0.5, 0.5, tierra, 'x')
        # Tablas que contienen la tierra.
        for y in (0.13, 0.36):
            m.caja((0.98, 0.17, 0.04), (0, y, 0.4 * z), tono(MADERA, azar.uniform(0.6, 0.85)))
        m.caja((0.08, 0.6, 0.06), (0.1 * z, 0.3, 0.36 * z), tono(MADERA, 0.55))
        for k in range(5):
            t = azar.uniform(0.1, 0.22)
            m.caja((t, t * 0.7, t), (azar.uniform(-0.45, 0.45), azar.uniform(0.3, 0.52), azar.uniform(0.62, 0.95) * z),
                   tono(tierra, azar.uniform(0.75, 1.15)), 0, girar(azar.uniform(-1, 1), azar.uniform(0, 3), 0))

    m = Malla()
    fondo(m)
    lado(m, -1)
    lado(m, 1)
    m.objeto("trinchera")
    m = Malla()
    fondo(m)
    m.objeto("trinchera_fondo")
    m = Malla()
    lado(m, 1)
    m.objeto("trinchera_lado")
    m = Malla()
    # Une dos lados por fuera, hacia +X y +Z: el mismo talud, girando.
    pasos = 5
    corte = [(-0.04, 0.5), (0.18, 0.62), (0.45, 0.4), (0.8, 0.0)]
    vueltas = [[(0.5 + r * math.sin(a), y, 0.5 + r * math.cos(a)) for r, y in corte]
               for a in (k * math.pi / 2 / pasos for k in range(pasos + 1))]
    for una, otra in zip(vueltas, vueltas[1:]):
        for k in range(3):
            q = [una[k], una[k + 1], otra[k + 1], otra[k], (0.6, -0.1, 0.6)]
            m.pieza(q, [[0, 1, 2], [0, 2, 3], [0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]], tierra)
    m.caja((0.1, 0.55, 0.1), (0.44, 0.27, 0.44), tono(MADERA, 0.55))
    m.objeto("trinchera_esquina")

    # Zanja antitanque: el doble de ancha, sin tablas, con lodo al fondo y la tierra echada a
    # los lados. También se une por piezas.
    suerte = random.Random(23)
    lodo, barro = color("2b241b"), color("5e4a33")

    def lado_foso(m, z):
        # El fondo sigue fuera de su celda: el juego solo frena, no cava de verdad.
        m.caja((1.0, 0.03, 0.42), (0, 0.021, 0.69 * z), lodo)
        perfil = [(0.86 * z, 0.0), (0.92 * z, 0.34), (1.2 * z, 0.5), (1.55 * z, 0.34), (2.0 * z, 0.0)]
        m.perfil(perfil, -0.5, 0.5, barro, 'x')
        # El corte de la pala, más oscuro, y terrones.
        m.caja((1.0, 0.3, 0.03), (0, 0.16, 0.87 * z), tono(barro, 0.62), 0, girar(x=0.18 * z))
        for k in range(7):
            t = suerte.uniform(0.1, 0.24)
            d = suerte.uniform(1.0, 1.75)
            m.caja((t, t * 0.7, t), (suerte.uniform(-0.45, 0.45), 0.5 - abs(d - 1.2) * 0.62, d * z),
                   tono(barro, suerte.uniform(0.7, 1.25)), 0, girar(suerte.uniform(-1, 1), suerte.uniform(0, 3), 0))

    def fondo_foso(m):
        m.caja((1.0, 0.03, 1.0), (0, 0.02, 0), lodo)
        # Charcos.
        for k in range(2):
            r = suerte.uniform(0.14, 0.3)
            m.anillos([(0.036, r, r * 0.7), (0.042, r * 0.9, r * 0.6)], (suerte.uniform(-0.2, 0.2), 0, suerte.uniform(-0.25, 0.25)), color("4a5350"))

    m = Malla()
    fondo_foso(m)
    lado_foso(m, -1)
    lado_foso(m, 1)
    m.objeto("foso")
    m = Malla()
    fondo_foso(m)
    m.objeto("foso_fondo")
    m = Malla()
    lado_foso(m, 1)
    m.objeto("foso_lado")
    m = Malla()
    corte = [(0.36, 0.0), (0.42, 0.34), (0.7, 0.5), (1.05, 0.34), (1.5, 0.0)]
    vueltas = [[(0.5 + r * math.sin(a), y, 0.5 + r * math.cos(a)) for r, y in corte]
               for a in (k * math.pi / 2 / pasos for k in range(pasos + 1))]
    for una, otra in zip(vueltas, vueltas[1:]):
        m.pieza(una + otra, [[k, k + 1, k + 6, k + 5] for k in range(4)] + [[4, 0, 5, 9], [4, 3, 2, 1, 0], [5, 6, 7, 8, 9]], barro)
    m.pieza([(0.5, 0.0, 0.5)] + [(0.5 + 0.4 * math.sin(a), 0.036, 0.5 + 0.4 * math.cos(a)) for a in (k * math.pi / 2 / pasos for k in range(pasos + 1))]
            + [(0.5, 0.036, 0.5)], [[7, k, k + 1] for k in range(1, 6)] + [[0, k + 1, k] for k in range(1, 6)] + [[0, 1, 7], [0, 7, 6]], lodo)
    # Estaca con el color de quien la cavó.
    m.tubo((1.05, 0.3, 1.05), (1.05, 1.0, 1.05), 0.025, 0.02, tono(MADERA, 0.6), 5)
    m.caja((0.03, 0.18, 0.3), (1.05, 0.88, 1.2), BANDO)
    m.objeto("foso_esquina")

    m = Malla()
    # Erizo: tres vigas soldadas por el centro.
    for eje, giro in enumerate((girar(x=0.96, y=0.3), girar(x=0.96, y=0.3 + math.tau / 3), girar(x=0.96, y=0.3 + 2 * math.tau / 3))):
        m.marco = mover(0, 0.52, 0) @ giro
        t = (OXIDO, tono(OXIDO, 0.72), METAL)[eje]
        m.caja((0.17, 1.72, 0.035), (0, 0, 0.075), t)
        m.caja((0.17, 1.72, 0.035), (0, 0, -0.075), t)
        m.caja((0.035, 1.72, 0.15), (0, 0, 0), tono(t, 0.8))
    m.marco = mover(0, 0.52, 0)
    m.caja((0.26, 0.26, 0.26), (0, 0, 0), tono(METAL, 0.8), 0.02)
    m.objeto("erizo")

    m = Malla()
    # Red: cuerdas cruzadas y tiras de trapo. Mide 3 m de ancho y se cuelga entre postes.
    def altura(x, z):
        return 2.62 - 0.22 * math.cos(z * math.pi / 3.0) + 0.05 * math.sin(x * math.tau)
    cuerda = color("6a6a4d")
    trapos = [color(c) for c in ("6f7443", "7a6f4c", "57603a", "8b8058")]
    for k in range(7):
        z = -1.5 + k * 0.5
        m.tubo((-0.5, altura(-0.5, z), z), (0.5, altura(0.5, z), z), 0.016, 0.016, cuerda, 4)
    for x in (-0.25, 0.25):
        for k in range(6):
            z = -1.5 + k * 0.5
            m.tubo((x, altura(x, z), z), (x, altura(x, z + 0.5), z + 0.5), 0.016, 0.016, cuerda, 4)
    for k in range(30):
        x, z = azar.uniform(-0.45, 0.45), azar.uniform(-1.42, 1.42)
        m.caja((azar.uniform(0.16, 0.34), 0.02, azar.uniform(0.07, 0.15)), (x, altura(x, z) + 0.01, z), trapos[k % 4], 0,
               girar(azar.uniform(-0.3, 0.3), azar.uniform(0, 3), azar.uniform(-0.3, 0.3)))
    for z in (-1.5, 1.5):
        # Tiras que cuelgan en la orilla.
        for k in range(4):
            largo = azar.uniform(0.18, 0.42)
            m.caja((0.1, largo, 0.02), (-0.4 + k * 0.26, altura(0, z) - largo / 2, z), trapos[(k + int(z)) % 4], 0, girar(x=azar.uniform(-0.2, 0.2)))
    m.objeto("red")
    m = Malla()
    # Los dos postes del extremo +X, con su viento.
    for z in (-1.5, 1.5):
        m.tubo((0.45, 0, z), (0.45, 2.8, z), 0.055, 0.045, tono(MADERA, 0.6), 7)
        m.tubo((0.45, 2.66, z), (1.25, 0, z * 1.2), 0.012, 0.012, cuerda, 4)
    m.tubo((0.45, 2.66, -1.5), (0.45, 2.44, 0), 0.02, 0.02, cuerda, 4)
    m.tubo((0.45, 2.44, 0), (0.45, 2.66, 1.5), 0.02, 0.02, cuerda, 4)
    m.objeto("red_punta")

    m = Malla()
    # Refugio: troncos atravesados y tierra encima. Queda abierto a los lados para verlos.
    for k in range(4):
        x = -0.375 + k * 0.25
        m.tubo((x, 1.42, -0.95), (x, 1.42, 0.95), 0.12, 0.11, tono(TRONCO, azar.uniform(0.8, 1.25)), 7)
    m.perfil([(-0.8, 1.52), (-0.62, 1.72), (-0.1, 1.8), (0.45, 1.72), (0.8, 1.52)], -0.5, 0.5, tierra, 'x')
    for k in range(6):
        t = azar.uniform(0.1, 0.24)
        m.caja((t, t * 0.6, t), (azar.uniform(-0.42, 0.42), azar.uniform(1.68, 1.78), azar.uniform(-0.5, 0.5)),
               tono(tierra, azar.uniform(0.75, 1.15)), 0, girar(azar.uniform(-1, 1), azar.uniform(0, 3), 0))
    for z in (-0.86, 0.86):
        saco(m, (0, 1.5, z), math.pi / 2)
    m.objeto("refugio")
    m = Malla()
    for z in (-0.82, 0.82):
        m.tubo((0.36, 0, z), (0.36, 1.34, z), 0.09, 0.08, tono(TRONCO, 1.1), 7)
    m.tubo((0.36, 1.3, -1.0), (0.36, 1.3, 1.0), 0.09, 0.09, tono(TRONCO, 0.9), 7)
    m.objeto("refugio_punta")


def ventana_tomada():
    """Un puesto de costales asomado a una ventana. El origen es el piso, en la pared; sirve
    en la banqueta y, sobre su plataforma, en el segundo piso."""
    m = Malla()
    m.caja((1.34, 1.72, 0.1), (0, 1.36, 0.08), MARCO)
    m.caja((1.16, 1.56, 0.12), (0, 1.32, 0.09), HUECO)
    for x in (-0.42, 0.44):
        # Trapos en vez de cortina.
        m.caja((0.24, 1.3, 0.05), (x, 1.44, 0.17), color("6d6a52"), 0, girar(z=0.06 if x < 0 else -0.05))
    for i in range(4):
        m.caja((1.62, 0.07, 0.2), (0, 0.24, 0.12 + i * 0.21), tono(MADERA, 0.78 + 0.07 * (i % 3)))
    for x in (-0.6, 0.6):
        m.caja((0.09, 0.09, 0.95), (x, 0.16, 0.45), tono(MADERA, 0.6), 0, girar(x=0.12))
    for fila in range(5):
        y = 0.28 + fila * 0.155
        corrido = 0.12 if fila % 2 else -0.12
        for i in range(3):
            saco(m, (-0.5 + i * 0.5 + corrido * 0.6, y, 0.76), math.pi / 2)
        if fila < 4:
            for x in (-0.7, 0.7):
                saco(m, (x, y, 0.4 + corrido * 0.3), 0)
    m.objeto("ventana_tomada")


def crear():
    limpiar()
    muro_casa()
    techo_casa()
    piezas_casa()
    piezas_calle()
    piezas_guerra()
    piezas_derrumbe()
    piezas_azotea()
    muros()
    destrozos()
    arboles()
    punto()
    defensas()
    ventana_tomada()
    puerto.crear()
    salitre.crear()
    marcas.crear()
    gente.crear()
    muebles.crear()
    exportar("entorno/entorno.glb", camuflaje=True)
