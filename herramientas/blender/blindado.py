"""Blindado ligero de ocho ruedas: casco, torreta y una rueda que el juego repite."""
import math

from comun import BANDO, BANDO_OSCURO, Malla, color, exportar, girar, limpiar, marca, tono

CASCO = color("767759")
CLARO = color("888a6b")
OSCURO = color("5d5f49")
BAJOS = color("34372f")
GOMA = color("25272b")
METAL = color("2c3033")
VIDRIO = color("1b2a30")
FARO = color("e8dcae")
LONA = color("6b5f45")
ROJO = color("a03a2a")

TORRETA = (0, 1.66, 0.25)
RADIO_RUEDA = 0.44


def contorno(bajo, medio, alto, y0, y1, y2):
    return [(-bajo, y0), (bajo, y0), (medio, y1), (alto, y2), (-alto, y2), (-medio, y1)]


def casco():
    m = Malla()
    m.sombra = (0.35, 1.3, 0.78)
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
        m.caja((0.05, 0.2, 2.5), (1.15 * lado, 1.2, 0.35), BANDO, 0.012, girar(z=0.3 * lado))
        m.caja((0.17, 0.24, 0.8), (1.12 * lado, 1.32, 1.15), OSCURO, 0.02)
        m.caja((0.13, 0.2, 0.55), (1.13 * lado, 1.32, -0.45), LONA, 0.025)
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
    m.caja((1.5, 0.5, 0.08), (0, 1.18, 1.97), GOMA, 0.01)
    for i in range(5):
        m.caja((1.4, 0.045, 0.1), (0, 0.99 + i * 0.095, 2.0), CLARO, 0, girar(x=0.5))
    m.caja((0.8, 0.07, 0.5), (0.3, 1.66, 1.4), GOMA, 0.01)
    for i in range(4):
        m.caja((0.76, 0.04, 0.05), (0.3, 1.7, 1.22 + i * 0.12), CLARO)
    # Lona enrollada y bidón.
    m.tubo((-0.75, 1.74, 1.7), (0.75, 1.74, 1.7), 0.1, 0.1, LONA)
    m.caja((0.24, 0.34, 0.2), (-0.68, 1.8, 1.35), OSCURO, 0.03)
    return m


def torreta():
    m = Malla()
    m.anillos([(-0.02, 0.6, 0.6), (0.06, 0.6, 0.6)], (0, 0, 0), METAL)
    m.tramos([(-0.78, contorno(0.36, 0.42, 0.3, 0.08, 0.2, 0.36)),
              (-0.3, contorno(0.6, 0.68, 0.5, 0.06, 0.22, 0.5)),
              (0.5, contorno(0.6, 0.68, 0.5, 0.06, 0.22, 0.5)),
              (0.82, contorno(0.42, 0.5, 0.4, 0.1, 0.22, 0.44))], CASCO, 0.018)
    # Techo del color del bando, con la escotilla del comandante encima.
    m.tramos([(-0.28, [(-0.46, 0.49), (0.46, 0.49), (0.44, 0.545), (-0.44, 0.545)]),
              (0.55, [(-0.46, 0.49), (0.46, 0.49), (0.44, 0.545), (-0.44, 0.545)])], BANDO, 0.01)
    m.anillos([(0.53, 0.2, 0.2), (0.62, 0.17, 0.17)], (0.2, 0, 0.2), BANDO_OSCURO)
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
    m.caja((0.86, 0.2, 0.2), (0, 0.26, 0.9), LONA, 0.03)
    m.tubo((0.4, 0.45, 0.7), (0.44, 1.75, 0.82), 0.014, 0.006, METAL, 4)
    return m


def rueda():
    m = Malla()
    r = RADIO_RUEDA
    m.tubo((-0.15, 0, 0), (0.15, 0, 0), r, r, GOMA, 14)
    for lado in (-1, 1):
        m.tubo((0.14 * lado, 0, 0), (0.18 * lado, 0, 0), r * 0.84, r * 0.76, tono(GOMA, 1.25), 14)
        m.tubo((0.17 * lado, 0, 0), (0.195 * lado, 0, 0), r * 0.52, r * 0.46, OSCURO, 8)
        m.tubo((0.19 * lado, 0, 0), (0.23 * lado, 0, 0), r * 0.2, r * 0.16, METAL, 6)
    # Tacos: sin ellos no se nota que gira.
    for i in range(14):
        a = i * math.tau / 14
        m.caja((0.31, 0.05, 0.075), (0, math.sin(a) * r, math.cos(a) * r), tono(GOMA, 0.75), 0,
               girar(x=math.pi / 2 - a))
    return m


def crear():
    limpiar()
    casco().objeto("casco")
    nodo = torreta().objeto("torreta", lugar=TORRETA)
    marca("boca", (0, 0.27, -2.06), nodo)
    rueda().objeto("rueda")
    exportar("unidades/blindado.glb")
