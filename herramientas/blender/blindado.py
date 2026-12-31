"""Blindado ligero de ocho ruedas del Litoral: casco, torreta y una rueda que el juego repite."""
import math

from comun import TELA, TELA_CLARA, TELA_OSCURA, exportar, girar, limpiar, marca, mover
from guerra import (En, antena, bidon, bulto, cable, caja_estiba, costales, escotilla, faro, franjas, franjas_de_techo, guardabarros, ladrillos, malla_soldada, placa, red,
                    reja, sitio)
from ligeros import BAJOS, FARO, LONA, METAL, NEGRO, ROJO, VERDE, VERDES, VIDRIO, nueva, rueda

CASCO = TELA
CLARO = TELA_CLARA
OSCURO = TELA_OSCURA

TORRETA = (0, 1.66, 0.25)
RADIO_RUEDA = 0.44
EJES = (-1.42, -0.47, 0.48, 1.43)


def contorno(bajo, medio, alto, y0, y1, y2):
    return [(-bajo, y0), (bajo, y0), (medio, y1), (alto, y2), (-alto, y2), (-medio, y1)]


def casco():
    m = nueva(2.2)
    m.tramos([(-1.75, contorno(0.55, 0.75, 0.7, 0.62, 0.8, 0.95)),
              (-1.3, contorno(0.72, 0.8, 0.78, 0.38, 0.8, 1.0)),
              (1.85, contorno(0.72, 0.8, 0.78, 0.38, 0.8, 1.0))], BAJOS)
    # Proa en cuña: de un vistazo se sabe hacia dónde mira.
    m.tramos([(-2.12, contorno(0.62, 0.86, 0.8, 0.8, 0.92, 1.0)),
              (-1.35, contorno(0.95, 1.2, 0.92, 0.86, 1.08, 1.5)),
              (-0.95, contorno(1.0, 1.22, 0.92, 0.86, 1.12, 1.6)),
              (1.75, contorno(1.0, 1.22, 0.95, 0.86, 1.12, 1.62)),
              (1.98, contorno(0.9, 1.1, 0.88, 0.9, 1.12, 1.5))], CASCO, 0.02)
    m.caja((1.72, 0.06, 2.5), (0, 1.62, 0.45), CLARO, 0.02)
    for lado in (-1, 1):
        # Guardabarros con hueco oscuro sobre cada par de ruedas.
        m.caja((0.36, 0.05, 3.55), (1.06 * lado, 0.94, 0.0), OSCURO, 0.015)
        for z in EJES:
            guardabarros(m, 1.03 * lado, z, 0.44, 0.3, OSCURO)
        # Losetas de blindaje atornilladas al costado, y la marca en una limpia.
        with En(m, placa(1.09 * lado, 1.3, 0.1, math.pi / 2 * lado, 0.5)):
            ladrillos(m, 6, 1, (0.46, 0.34), (0.42, 0.33, 0.05), ((3 if lado > 0 else 1, 0),), CASCO, 50 + lado)
        with En(m, placa(1.225 * lado, 1.03, -0.02, math.pi / 2 * lado, -0.2)):
            franjas(m, 0.6, 0.15)
        with En(m, sitio(1.02 * lado, 1.5, 1.42, 0, 0, 0.3 * lado)):
            caja_estiba(m, (0.26, 0.24, 0.72), OSCURO)
        # Faros con su defensa.
        m.caja((0.2, 0.13, 0.1), (0.62 * lado, 1.12, -1.92), METAL, 0.015)
        m.caja((0.14, 0.09, 0.05), (0.62 * lado, 1.12, -1.98), FARO)
        m.tubo((0.42 * lado, 0.86, -2.05), (0.42 * lado, 0.86, -2.2), 0.05, 0.05, METAL, 6)
        # Escape y luces traseras.
        m.tubo((1.02 * lado, 1.5, 0.95), (1.02 * lado, 1.5, 1.95), 0.07, 0.07, METAL)
        m.caja((0.14, 0.1, 0.05), (0.78 * lado, 1.36, 1.93), ROJO)
    # Visores del conductor y rompeolas.
    m.caja((0.95, 0.13, 0.06), (0, 1.46, -1.37), VIDRIO, 0.012, girar(x=-0.95))
    m.caja((1.35, 0.05, 0.22), (0, 1.17, -1.86), OSCURO, 0.01, girar(x=0.35))
    m.anillos([(1.6, 0.24, 0.24), (1.67, 0.21, 0.21)], (-0.42, 0, -0.78), OSCURO)
    m.caja((0.3, 0.09, 0.12), (-0.42, 1.68, -1.0), VIDRIO, 0.01)
    # Motor atrás: rejilla oscura. Es su punto débil y se ve distinto.
    m.caja((1.5, 0.5, 0.08), (0, 1.18, 1.97), NEGRO, 0.01)
    for i in range(5):
        m.caja((1.4, 0.045, 0.1), (0, 0.99 + i * 0.095, 2.0), CLARO, 0, girar(x=0.5))
    m.caja((0.8, 0.07, 0.5), (0.3, 1.66, 1.4), NEGRO, 0.01)
    for i in range(4):
        m.caja((0.76, 0.04, 0.05), (0.3, 1.7, 1.22 + i * 0.12), CLARO)
    # Lona enrollada, bidones, cable de remolque y red recogida.
    with En(m, sitio(0, 1.74, 1.74, 0, 0.02)):
        bulto(m, 1.5, 0.11, LONA, 3)
    for i in range(2):
        with En(m, sitio(-0.72 + 0.2 * i, 1.64, 1.32, 0, math.pi / 2)):
            bidon(m, VERDE)
    cable(m, [(-0.5, 1.02, -2.1), (-0.8, 1.2, -1.7), (-0.86, 1.6, -0.95), (-0.88, 1.66, 0.4), (-0.86, 1.66, 1.1)])
    with En(m, sitio(0.44, 1.7, -0.62)):
        red(m, 0.8, 0.9, 0.5, 0.12, 0.0, 43, VERDES)
    return m


def torreta():
    m = nueva(2.2)
    m.anillos([(-0.02, 0.6, 0.6), (0.06, 0.6, 0.6)], (0, 0, 0), METAL)
    m.tramos([(-0.78, contorno(0.36, 0.42, 0.3, 0.08, 0.2, 0.36)),
              (-0.3, contorno(0.6, 0.68, 0.5, 0.06, 0.22, 0.5)),
              (0.5, contorno(0.6, 0.68, 0.5, 0.06, 0.22, 0.5)),
              (0.82, contorno(0.42, 0.5, 0.4, 0.1, 0.22, 0.44))], CASCO, 0.018)
    # Panel de identificación en el techo, del color del bando, para que se vea desde el aire.
    franjas_de_techo(m, -0.12, 0.505, 0.34, 0.5, 0.24)
    escotilla(m, 0.24, 0.5, 0.06, 0.18, OSCURO)
    m.caja((0.14, 0.14, 0.14), (-0.24, 0.6, -0.1), METAL, 0.015)
    m.caja((0.1, 0.07, 0.02), (-0.24, 0.61, -0.18), VIDRIO)
    m.caja((0.42, 0.28, 0.26), (0, 0.26, -0.84), OSCURO, 0.03)
    m.tubo((0, 0.27, -0.9), (0, 0.27, -1.2), 0.085, 0.075, METAL)
    m.tubo((0, 0.27, -1.18), (0, 0.27, -1.9), 0.045, 0.04, METAL)
    m.tubo((0, 0.27, -1.86), (0, 0.27, -2.06), 0.07, 0.07, METAL)
    for lado in (-1, 1):
        for i in range(3):
            # Lanzadores de humo.
            m.tubo((0.62 * lado, 0.3 + i * 0.02, -0.3 + i * 0.13),
                   (0.76 * lado, 0.4 + i * 0.02, -0.42 + i * 0.13), 0.045, 0.045, METAL, 6)
    # Canastilla atrás y techo de malla contra drones: aquí sí lo soldó un taller.
    with En(m, sitio(0, 0.14, 0.94)):
        malla_soldada(m, 1.0, 0.36, 0.12)
        with En(m, sitio(-0.2, 0.1, 0, 0, 0.05)):
            bulto(m, 0.62, 0.1, LONA, 6)
        with En(m, sitio(0.34, 0.02, 0)):
            caja_estiba(m, (0.3, 0.2, 0.26), VERDE)
    for x in (-0.56, 0.56):
        for z in (-0.5, 0.86):
            m.tubo((x * 0.9, 0.3, z * 0.8), (x, 1.02, z), 0.018, 0.018, METAL, 6)
        m.tubo((x, 1.02, -0.56), (x, 1.02, 0.92), 0.02, 0.02, METAL, 6)
    for z in (-0.56, 0.92):
        m.tubo((-0.56, 1.02, z), (0.56, 1.02, z), 0.02, 0.02, METAL, 6)
    with En(m, mover(0, 1.03, 0.18)):
        malla_soldada(m, 1.12, 1.48, 0.11, METAL, 0.01)
        with En(m, mover(0, 0.03, 0.34)):
            red(m, 1.1, 0.8, 0.45, 0.12, 0.02, 44, VERDES)
    antena(m, 0.44, 0.42, 0.7, 1.4, 0.08, trapo=False)
    return m


def crear():
    limpiar()
    casco().objeto("casco")
    nodo = torreta().objeto("torreta", lugar=TORRETA)
    marca("boca", (0, 0.27, -2.06), nodo)
    rueda(RADIO_RUEDA, 0.32).objeto("rueda")
    exportar("unidades/blindado.glb", camuflaje=True)
