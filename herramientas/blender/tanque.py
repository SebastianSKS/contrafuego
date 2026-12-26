"""Tanque de orugas: casco bajo, faldones, torreta en cuña y un cañón que se ve desde lejos."""
import math

from comun import BANDO, BANDO_OSCURO, TELA, TELA_CLARA, TELA_OSCURA, Malla, color, exportar, girar, limpiar, marca, tono

BAJOS = color("2f312c")
GOMA = color("25272b")
METAL = color("2c3033")
ACERO = color("55584f")
VIDRIO = color("1b2a30")
FARO = color("e8dcae")
LONA = color("6b5f45")
COSTAL = color("9a8660")

TORRETA = (0, 1.34, 0.12)
RADIO_RUEDA = 0.33
LADO = 1.08


def oruga(m, lado):
    """La banda completa. Las ruedas giran delante de ella, en el hueco del faldón."""
    x = LADO * lado
    contorno = [(-2.25, 0.62), (-2.02, 0.84), (1.95, 0.86), (2.28, 0.66), (2.2, 0.4), (1.72, 0.0), (-1.62, 0.0),
                (-2.18, 0.36)]
    m.perfil(contorno, x - 0.2, x + 0.2, GOMA, 'x', 0.02)
    # Eslabones: pasan por todo el contorno.
    for i, (z, y) in enumerate(contorno):
        z2, y2 = contorno[(i + 1) % len(contorno)]
        largo = math.hypot(z2 - z, y2 - y)
        cuantos = max(int(largo / 0.24), 1)
        for k in range(cuantos):
            t = (k + 0.5) / cuantos
            m.caja((0.43, 0.05, 0.13), (x, y + (y2 - y) * t, z + (z2 - z) * t), ACERO, 0,
                   girar(x=-math.atan2(y2 - y, z2 - z)))


def casco():
    m = Malla()
    m.camuflaje = 2.4
    m.sombra = (0.1, 0.76, 0.7)
    m.caja((1.72, 0.6, 3.9), (0, 0.68, 0.0), BAJOS, 0.03)
    for lado in (-1, 1):
        oruga(m, lado)
        # Faldón en placas: tapa la mitad alta de la oruga.
        for i in range(5):
            m.caja((0.05, 0.36, 0.74), (1.32 * lado, 0.8, -1.52 + i * 0.77), TELA if i % 2 else TELA_OSCURA, 0.015)
        m.caja((0.055, 0.16, 0.6), (1.325 * lado, 0.84, 0.02), BANDO, 0.01)
        m.caja((0.5, 0.06, 4.3), (1.08 * lado, 1.0, 0.0), TELA_OSCURA, 0.015)
        m.caja((0.34, 0.2, 0.8), (1.1 * lado, 1.12, 1.2), LONA, 0.03)
        m.caja((0.3, 0.16, 0.7), (1.1 * lado, 1.1, 0.2), TELA_OSCURA, 0.02)
        m.caja((0.2, 0.14, 0.08), (0.7 * lado, 1.04, -2.08), FARO, 0.015)
        m.tubo((0.62 * lado, 0.66, -2.16), (0.62 * lado, 0.66, -2.3), 0.05, 0.05, METAL, 6)
        m.caja((0.36, 0.2, 0.08), (0.55 * lado, 0.86, 2.24), METAL, 0.01)
    # Proa muy inclinada, techo plano y motor atrás.
    m.perfil([(-2.3, 0.72), (-2.12, 0.98), (-1.1, 1.3), (1.4, 1.32), (2.2, 1.22), (2.24, 0.62), (-1.9, 0.42)], -0.9, 0.9,
             TELA, 'x', 0.025)
    for i in range(3):
        # Blindaje añadido en la proa.
        for k in range(4):
            m.caja((0.36, 0.09, 0.27), (-0.6 + k * 0.4, 1.09 + i * 0.09, -1.9 + i * 0.3), TELA_CLARA, 0.012, girar(x=0.3))
    m.caja((0.4, 0.05, 0.3), (0, 1.33, -0.98), VIDRIO, 0.01)
    for i in range(6):
        m.caja((1.3, 0.04, 0.09), (0, 1.35, 1.42 + i * 0.13), METAL)
    # Tambo de combustible atado atrás.
    m.tubo((-0.62, 1.02, 2.42), (0.62, 1.02, 2.42), 0.17, 0.17, LONA, 10)
    for x in (-0.36, 0.36):
        m.tubo((x - 0.03, 1.02, 2.42), (x + 0.03, 1.02, 2.42), 0.185, 0.185, METAL, 10)
    return m


def torreta():
    m = Malla()
    m.camuflaje = 2.4
    m.anillos([(-0.04, 0.82, 0.82), (0.05, 0.82, 0.82)], (0, 0, 0), METAL)

    def corte(ancho, alto):
        return [(-ancho, 0.06), (ancho, 0.06), (ancho * 1.05, 0.24), (ancho * 0.8, alto), (-ancho * 0.8, alto), (-ancho * 1.05, 0.24)]
    # En cuña al frente y con cajón atrás.
    m.tramos([(-1.22, corte(0.34, 0.4)), (-0.6, corte(0.86, 0.56)), (0.6, corte(0.88, 0.58)), (1.25, corte(0.66, 0.5))],
             TELA, 0.02)
    for lado in (-1, 1):
        for i in range(3):
            m.caja((0.1, 0.24, 0.32), ((0.62 + 0.13 * i) * lado, 0.34, -0.98 + 0.29 * i), TELA_CLARA, 0.015,
                   girar(y=-0.62 * lado))
        for i in range(4):
            m.tubo((0.86 * lado, 0.36, 0.1 + 0.13 * i), (1.02 * lado, 0.46, 0.02 + 0.13 * i), 0.045, 0.045, METAL, 6)
        m.caja((0.05, 0.2, 1.1), (0.86 * lado, 0.36, 0.95), METAL)
    m.caja((1.55, 0.05, 0.05), (0, 0.46, 1.5), METAL)
    m.caja((1.2, 0.28, 0.36), (0, 0.3, 1.36), LONA, 0.05)
    for i in range(4):
        m.caja((0.36, 0.16, 0.3), (-0.55 + 0.37 * i, 0.5, 1.34), tono(COSTAL, 0.9 + 0.06 * (i % 2)), 0.05, girar(y=0.1 * (i % 3 - 1)))
    # Techo con el color del bando, para que se vea desde el aire.
    m.caja((1.0, 0.03, 0.42), (0, 0.595, 0.72), BANDO, 0.01)
    m.anillos([(0.56, 0.27, 0.27), (0.7, 0.24, 0.24)], (0.36, 0, 0.12), BANDO_OSCURO)
    m.anillos([(0.56, 0.22, 0.22), (0.63, 0.2, 0.2)], (-0.4, 0, 0.16), TELA_OSCURA)
    m.caja((0.22, 0.2, 0.2), (-0.36, 0.66, -0.38), METAL, 0.02)
    m.caja((0.16, 0.11, 0.02), (-0.36, 0.67, -0.49), VIDRIO)
    # Ametralladora del comandante.
    m.tubo((0.36, 0.84, 0.05), (0.36, 0.84, -0.62), 0.028, 0.022, METAL, 6)
    m.caja((0.1, 0.13, 0.36), (0.36, 0.8, 0.14), METAL, 0.012)
    # Cañón: mantelete, manga térmica, extractor y boca.
    m.caja((0.5, 0.36, 0.34), (0, 0.3, -1.2), TELA_OSCURA, 0.04)
    m.tubo((0, 0.31, -1.3), (0, 0.31, -2.2), 0.105, 0.095, TELA_OSCURA, 10)
    m.tubo((0, 0.31, -2.15), (0, 0.31, -2.55), 0.135, 0.135, TELA, 10)
    m.tubo((0, 0.31, -2.5), (0, 0.31, -3.35), 0.085, 0.075, TELA_OSCURA, 10)
    m.tubo((0, 0.31, -3.3), (0, 0.31, -3.45), 0.095, 0.095, METAL, 10)
    m.tubo((-0.62, 0.5, 1.0), (-0.66, 2.0, 1.15), 0.014, 0.006, METAL, 4)
    m.tubo((0.62, 0.5, 1.05), (0.66, 1.7, 1.2), 0.014, 0.006, METAL, 4)
    return m


def rueda():
    m = Malla()
    r = RADIO_RUEDA
    m.tubo((-0.13, 0, 0), (0.13, 0, 0), r, r, GOMA, 12)
    for lado in (-1, 1):
        m.tubo((0.12 * lado, 0, 0), (0.15 * lado, 0, 0), r * 0.8, r * 0.74, ACERO, 12)
        m.tubo((0.14 * lado, 0, 0), (0.18 * lado, 0, 0), r * 0.3, r * 0.24, METAL, 6)
        # Agujeros del disco: sin ellos no se nota que gira.
        for i in range(5):
            a = i * math.tau / 5
            m.caja((0.012, 0.09, 0.09), (0.155 * lado, math.sin(a) * r * 0.52, math.cos(a) * r * 0.52), METAL)
    return m


def crear():
    limpiar()
    casco().objeto("casco")
    nodo = torreta().objeto("torreta", lugar=TORRETA)
    marca("boca", (0, 0.31, -3.45), nodo)
    rueda().objeto("rueda")
    exportar("unidades/tanque.glb", camuflaje=True)
