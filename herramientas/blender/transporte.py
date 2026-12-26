"""Transporte blindado de tropas: caja alta con rampa atrás y una ametralladora pequeña."""
from blindado import BAJOS, CLARO, FARO, LONA, METAL, OSCURO, ROJO, VIDRIO, CASCO, contorno, rueda
from comun import BANDO, BANDO_OSCURO, Malla, exportar, girar, limpiar, marca, tono

TORRETA = (0.3, 1.98, -0.55)


def casco():
    m = Malla()
    m.camuflaje = 2.2
    m.sombra = (0.35, 1.3, 0.78)
    m.tramos([(-1.75, contorno(0.55, 0.75, 0.7, 0.62, 0.8, 0.95)),
              (-1.3, contorno(0.72, 0.8, 0.78, 0.38, 0.8, 1.0)),
              (1.95, contorno(0.72, 0.8, 0.78, 0.38, 0.8, 1.0))], BAJOS)
    # Proa corta y caja alta y larga: se distingue del blindado de combate.
    m.tramos([(-2.15, contorno(0.7, 0.9, 0.82, 0.78, 0.94, 1.08)),
              (-1.5, contorno(0.96, 1.2, 1.0, 0.86, 1.1, 1.62)),
              (-1.05, contorno(1.0, 1.22, 1.02, 0.86, 1.14, 1.94)),
              (2.02, contorno(1.0, 1.22, 1.04, 0.86, 1.14, 1.96))], CASCO, 0.02)
    # Parabrisas partido, con sus rejillas.
    for lado in (-1, 1):
        m.caja((0.72, 0.26, 0.05), (0.42 * lado, 1.72, -1.33), VIDRIO, 0.012, girar(x=-0.95))
        m.caja((0.36, 0.05, 3.7), (1.06 * lado, 0.94, 0.05), OSCURO, 0.015)
        m.caja((0.05, 0.22, 1.5), (1.14 * lado, 1.36, 0.75), BANDO, 0.012, girar(z=0.22 * lado))
        for i in range(3):
            # Mirillas de la tropa.
            m.caja((0.05, 0.12, 0.26), (1.085 * lado, 1.68, -0.1 + i * 0.72), VIDRIO, 0.01, girar(z=0.22 * lado))
        m.caja((0.13, 0.2, 0.62), (1.13 * lado, 1.3, -0.55), LONA, 0.025)
        m.caja((0.2, 0.13, 0.1), (0.64 * lado, 1.14, -1.98), METAL, 0.015)
        m.caja((0.14, 0.09, 0.05), (0.64 * lado, 1.14, -2.04), FARO)
        m.caja((0.14, 0.1, 0.05), (0.86 * lado, 1.5, 2.04), ROJO)
        # Bancas de costales y mochilas sobre el techo.
        m.caja((0.36, 0.18, 0.9), (0.72 * lado, 2.05, 1.15), LONA, 0.05)
        m.tubo((0.98 * lado, 2.02, 0.3), (0.98 * lado, 2.02, 1.9), 0.025, 0.025, METAL, 5)
    m.caja((1.4, 0.05, 0.22), (0, 1.17, -1.92), OSCURO, 0.01, girar(x=0.35))
    m.tubo((-1.02, 1.5, -1.0), (-1.02, 2.2, -1.0), 0.06, 0.06, METAL)
    # Rampa trasera por donde baja la tropa.
    m.caja((1.42, 1.0, 0.07), (0, 1.3, 2.05), CLARO, 0.02)
    m.caja((1.22, 0.8, 0.05), (0, 1.3, 2.08), OSCURO, 0.015)
    m.caja((0.5, 0.62, 0.05), (0.22, 1.28, 2.105), CLARO, 0.012)
    for x in (-0.6, 0.6):
        m.caja((0.1, 0.16, 0.1), (x, 0.86, 2.07), METAL, 0.01)
    # Escotillas de techo y panel del bando.
    for x in (-0.42, 0.42):
        m.caja((0.62, 0.05, 0.8), (x * 0.86, 1.985, 1.2), OSCURO, 0.015)
    m.caja((1.3, 0.03, 0.42), (0, 1.985, 0.35), BANDO, 0.01)
    m.anillos([(1.95, 0.25, 0.25), (2.03, 0.22, 0.22)], (-0.48, 0, -0.62), OSCURO)
    return m


def torreta():
    m = Malla()
    m.camuflaje = 2.2
    m.anillos([(0.0, 0.36, 0.36), (0.09, 0.33, 0.33)], (0, 0, 0), METAL)
    # Escudo abierto alrededor de la ametralladora.
    m.caja((0.68, 0.34, 0.05), (0, 0.3, -0.36), CASCO, 0.015, girar(x=-0.2))
    for lado in (-1, 1):
        m.caja((0.05, 0.3, 0.44), (0.35 * lado, 0.27, -0.14), CASCO, 0.015)
    m.caja((0.4, 0.03, 0.18), (0, 0.12, 0.2), BANDO_OSCURO, 0.01)
    m.caja((0.13, 0.15, 0.46), (0, 0.33, -0.22), tono(METAL, 1.25), 0.015)
    m.caja((0.14, 0.16, 0.2), (0.17, 0.27, -0.14), LONA, 0.015)
    m.tubo((0, 0.35, -0.42), (0, 0.35, -1.05), 0.032, 0.028, METAL, 6)
    m.tubo((0, 0.35, -1.0), (0, 0.35, -1.12), 0.045, 0.045, METAL, 6)
    m.tubo((-0.3, 0.05, 0.25), (-0.33, 1.3, 0.32), 0.013, 0.006, METAL, 4)
    return m


def crear():
    limpiar()
    casco().objeto("casco")
    nodo = torreta().objeto("torreta", lugar=TORRETA)
    marca("boca", (0, 0.35, -1.12), nodo)
    rueda().objeto("rueda")
    exportar("unidades/transporte.glb", camuflaje=True)
