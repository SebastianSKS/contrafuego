"""Los vehículos sin blindaje pesado de la Guardia del Litoral: el todoterreno artillado, el antiaéreo y el camión.

Los del Mando Interior están en vehiculos_interior.py.
"""
import math

from mathutils import Matrix

from comun import (BANDO, BANDO_OSCURO, LITORAL, TELA, TELA_CLARA, TELA_OSCURA, color, de_vehiculo, exportar, girar, limpiar, marca, tono)

BAJOS = color("2c3130")
GOMA = color("232628")
METAL = color("2f3538")
RIN = color("56605c")
VIDRIO = color("16252c")
FARO = color("b0aea2")
ROJO = color("6e2c23")
NEGRO = color("14181a")
LONA = color("4a524b")
MADERA = color("5f4530")
COSTAL = color("776a50")
VERDE = color("3c4440")
AMARILLO = color("8a7038")

TORRETA_CAMIONETA = (0, 1.68, 0.3)
TORRETA_ANTIAEREO = (0, 1.0, 1.05)
# Más corto que uno real: en fila, dos no deben encimarse.
ESCALA_CAMION = 0.86


def nueva(camuflaje=2.2):
    # Cuadros más grandes que los de la ropa: chicos, de lejos se vuelven ruido.
    m = de_vehiculo(LITORAL, camuflaje * 1.8)
    m.de_metal(METAL)
    m.de_vidrio(VIDRIO, FARO)
    return m


def rueda(radio, ancho):
    m = nueva()
    m.rincones = 0.0
    m.polvo = (-radio, radio * 2.5, 0.35)
    m.tubo((-ancho / 2, 0, 0), (ancho / 2, 0, 0), radio, radio, GOMA, 18)
    for lado in (-1, 1):
        a = ancho / 2 * lado
        m.tubo((a * 0.97, 0, 0), (a + 0.012 * lado, 0, 0), radio * 0.9, radio * 0.84, tono(GOMA, 1.2), 18)
        m.tubo((a, 0, 0), (a + 0.025 * lado, 0, 0), radio * 0.6, radio * 0.54, RIN, 14)
        m.tubo((a + 0.02 * lado, 0, 0), (a + 0.055 * lado, 0, 0), radio * 0.24, radio * 0.18, METAL, 8)
        for i in range(8):
            b = i * math.tau / 8
            m.caja((0.012, 0.035, 0.035), (a + 0.026 * lado, math.sin(b) * radio * 0.41, math.cos(b) * radio * 0.41), METAL)
    # Tacos en dos hileras: sin ellos no se nota que gira.
    for i in range(18):
        b = i * math.tau / 18
        m.caja((ancho * 0.52, 0.045, 0.07), (ancho * 0.25 * (1 if i % 2 else -1), math.sin(b) * radio, math.cos(b) * radio), tono(GOMA, 0.7), 0,
               girar(x=math.pi / 2 - b))
    return m


def guardabarros(m, x, z, radio, ancho, tinte=TELA_OSCURA):
    """Arco oscuro sobre la rueda: sin él parece que flota."""
    for i in range(5):
        a = math.pi * (0.1 + 0.2 * i)
        m.caja((ancho, 0.05, radio * 0.76), (x, radio + math.sin(a) * radio * 1.13, z + math.cos(a) * radio * 1.13), tinte, 0.01,
               girar(x=math.pi / 2 - a))


def todoterreno(m, plataforma=False):
    """Blindado ligero de cuatro ruedas: panza alta, costados inclinados y ventanas gruesas."""
    m.caja((0.9, 0.2, 4.0), (0, 0.52, 0.05), BAJOS, 0.03)
    fin = 0.42 if plataforma else 1.98

    def corte(bajo, medio, alto, y0, y1, y2):
        return [(-bajo, y0), (bajo, y0), (medio, y1), (alto, y2), (-alto, y2), (-medio, y1)]
    # Cofre corto y chato.
    m.tramos([(-2.16, corte(0.66, 0.8, 0.7, 0.62, 0.88, 1.06)), (-1.95, corte(0.7, 0.86, 0.72, 0.56, 0.9, 1.2)), (-0.92, corte(0.72, 0.9, 0.74, 0.56, 0.94, 1.3))], TELA, 0.02)
    # Cabina facetada.
    m.tramos([(-1.0, corte(0.74, 0.92, 0.8, 0.56, 1.0, 1.24)), (-0.52, corte(0.74, 0.94, 0.68, 0.56, 1.02, 1.74)), (fin - 0.18, corte(0.74, 0.94, 0.7, 0.56, 1.02, 1.78)),
              (fin, corte(0.72, 0.9, 0.66, 0.6, 1.02, 1.6))], TELA, 0.02)
    for x in (-0.36, 0.36):
        m.caja((0.6, 0.44, 0.05), (x, 1.5, -0.78), VIDRIO, 0.015, girar(x=0.76))
    m.caja((0.08, 0.5, 0.06), (0, 1.5, -0.79), TELA_OSCURA, 0.01, girar(x=0.76))
    puertas = 1 if plataforma else 2
    for lado in (-1, 1):
        inclina = girar(z=0.33 * lado)
        for i in range(puertas):
            z = -0.14 + i * 0.86
            m.caja((0.05, 0.3, 0.56), (0.835 * lado, 1.4, z), VIDRIO, 0.015, inclina)
            m.caja((0.04, 0.4, 0.68), (0.822 * lado, 1.4, z), TELA_OSCURA, 0.012, inclina)
            m.caja((0.04, 0.36, 0.72), (0.875 * lado, 0.84, z), TELA_CLARA, 0.015, girar(z=-0.36 * lado))
            m.caja((0.03, 0.04, 0.14), (0.93 * lado, 1.0, z + 0.24), METAL, 0.008)
        m.caja((0.03, 0.13, 0.62), (0.9 * lado, 0.86, -0.14), BANDO, 0.008, girar(z=-0.36 * lado))
        guardabarros(m, 0.82 * lado, -1.35, 0.42, 0.24)
        guardabarros(m, 0.82 * lado, 1.3, 0.42, 0.24)
        m.caja((0.2, 0.07, 0.9), (0.86 * lado, 0.5, 0.0), METAL, 0.015)
        m.caja((0.24, 0.1, 0.06), (0.56 * lado, 0.96, -2.12), METAL, 0.02)
        m.caja((0.2, 0.06, 0.03), (0.56 * lado, 0.96, -2.155), FARO, 0.01)
        m.caja((0.1, 0.26, 0.04), (1.02 * lado, 1.34, -0.86), METAL, 0.02)
        m.tubo((0.86 * lado, 1.24, -0.84), (1.02 * lado, 1.3, -0.86), 0.014, 0.014, METAL, 6)
        m.tubo((0.36 * lado, 0.66, -2.14), (0.36 * lado, 0.66, -2.3), 0.045, 0.045, METAL, 8)
    # Defensa, parrilla y toma de aire con tubo alto.
    m.caja((1.6, 0.2, 0.14), (0, 0.66, -2.2), METAL, 0.035)
    m.caja((0.62, 0.16, 0.04), (0, 0.97, -2.12), NEGRO, 0.01)
    for i in range(5):
        m.caja((0.03, 0.15, 0.03), (-0.24 + 0.12 * i, 0.97, -2.145), TELA_OSCURA)
    m.caja((0.7, 0.03, 0.4), (0, 1.27, -1.5), NEGRO, 0.008, girar(x=-0.1))
    for i in range(4):
        m.caja((0.66, 0.025, 0.05), (0, 1.262 + 0.01 * i, -1.62 + 0.09 * i), TELA_OSCURA)
    m.tubo((0.78, 1.1, -1.0), (0.74, 1.86, -0.62), 0.045, 0.045, METAL, 10)
    m.caja((0.13, 0.13, 0.12), (0.74, 1.92, -0.62), METAL, 0.025)
    m.caja((1.5, 0.16, 0.12), (0, 0.62, 2.12 if not plataforma else 2.2), METAL, 0.03)


def camioneta():
    m = nueva(2.0)
    todoterreno(m)
    # Techo: panel del bando adelante, mochilas atrás y llanta en la puerta.
    m.caja((0.9, 0.025, 0.3), (0, 1.765, -0.3), BANDO, 0.008)
    for x in (-0.4, 0.0, 0.4):
        m.caja((0.36, 0.2, 0.42), (x, 1.88, 1.34), LONA if x else VERDE, 0.06)
    for lado in (-1, 1):
        m.tubo((0.62 * lado, 1.78, 1.05), (0.62 * lado, 1.96, 1.05), 0.016, 0.016, METAL, 6)
        m.tubo((0.62 * lado, 1.76, 1.72), (0.62 * lado, 1.96, 1.72), 0.016, 0.016, METAL, 6)
        m.tubo((0.62 * lado, 1.96, 1.05), (0.62 * lado, 1.96, 1.72), 0.016, 0.016, METAL, 6)
        m.caja((0.1, 0.2, 0.04), (0.76 * lado, 1.1, 1.99), ROJO, 0.01)
    m.tubo((0.1, 1.12, 1.96), (0.1, 1.12, 2.16), 0.38, 0.38, GOMA, 16)
    m.tubo((0.1, 1.12, 2.15), (0.1, 1.12, 2.18), 0.2, 0.18, RIN, 12)
    m.caja((0.2, 0.34, 0.14), (-0.5, 1.02, 2.04), VERDE, 0.03)
    m.tubo((-0.6, 1.7, 1.86), (-0.62, 2.9, 1.96), 0.01, 0.004, METAL, 5)
    return m


def torreta_abierta():
    """Aro con placas y vidrio blindado; el tirador asoma medio cuerpo."""
    m = nueva(1.6)
    m.tubo((0, -0.02, 0), (0, 0.09, 0), 0.5, 0.5, METAL, 20)
    for a in range(-3, 4):
        if a == 0:
            continue
        b = a * 0.52
        alto = 0.42 if abs(a) < 3 else 0.34
        m.caja((0.27, alto, 0.035), (0.5 * math.sin(b), 0.08 + alto / 2, -0.5 * math.cos(b)), TELA if abs(a) != 1 else TELA_CLARA, 0.012, girar(y=-b))
        if abs(a) == 2:
            m.caja((0.17, 0.14, 0.045), (0.5 * math.sin(b), 0.36, -0.5 * math.cos(b)), VIDRIO, 0.01, girar(y=-b))
    m.caja((0.1, 0.15, 0.5), (0, 0.32, -0.28), METAL, 0.02)
    m.caja((0.06, 0.22, 0.08), (0, 0.18, -0.36), METAL, 0.01)
    m.tubo((0, 0.33, -0.5), (0, 0.33, -0.8), 0.04, 0.04, METAL, 12)
    m.tubo((0, 0.33, -0.78), (0, 0.33, -1.42), 0.024, 0.021, METAL, 10)
    m.tubo((0, 0.33, -1.36), (0, 0.33, -1.5), 0.036, 0.042, METAL, 10)
    m.caja((0.2, 0.2, 0.24), (0.17, 0.27, -0.24), VERDE, 0.02)
    m.caja((0.07, 0.08, 0.14), (0, 0.44, -0.22), METAL, 0.015)
    guardia(m, 0, 0.18, 0.1)
    return m


def guardia(m, x, y, z):
    """Medio cuerpo de un artillero del Litoral."""
    guante, piel, placa = color("2b3130"), color("8e6040"), color("43514f")
    m.anillos([(y - 0.1, 0.16, 0.12), (y + 0.12, 0.19, 0.13), (y + 0.22, 0.17, 0.1), (y + 0.27, 0.08, 0.07)], (x, 0, z), TELA)
    m.caja((0.28, 0.28, 0.06), (x, y + 0.05, z - 0.13), placa, 0.02)
    m.caja((0.3, 0.3, 0.06), (x, y + 0.05, z + 0.13), placa, 0.02)
    m.caja((0.16, 0.05, 0.02), (x, y + 0.1, z + 0.17), BANDO, 0.005)
    for lado in (-1, 1):
        m.tubo((x + 0.2 * lado, y + 0.18, z), (x + 0.25 * lado, y + 0.0, z - 0.14), 0.07, 0.058, TELA, 10)
        m.tubo((x + 0.25 * lado, y + 0.0, z - 0.14), (x + 0.06 * lado, y + 0.15, z - 0.18), 0.055, 0.043, TELA, 10)
        m.caja((0.07, 0.07, 0.09), (x + 0.055 * lado, y + 0.16, z - 0.19), guante, 0.02)
    m.anillos([(y + 0.25, 0.05, 0.055), (y + 0.32, 0.05, 0.066), (y + 0.42, 0.075, 0.096), (y + 0.5, 0.07, 0.09)], (x, 0, z - 0.01), piel)
    m.anillos([(y + 0.4, 0.079, 0.1), (y + 0.435, 0.082, 0.104)], (x, 0, z - 0.013), VIDRIO)
    m.anillos([(y + 0.445, 0.108, 0.128), (y + 0.51, 0.112, 0.133), (y + 0.57, 0.092, 0.11), (y + 0.61, 0.03, 0.04)], (x, 0, z), TELA_CLARA)
    m.anillos([(y + 0.462, 0.114, 0.134), (y + 0.492, 0.117, 0.137)], (x, 0, z), BANDO)
    for lado in (-1, 1):
        m.caja((0.036, 0.09, 0.075), (x + 0.09 * lado, y + 0.41, z + 0.004), METAL, 0.014)


def antiaereo():
    """El mismo todoterreno, con plataforma atrás para la torreta doble."""
    m = nueva(2.0)
    todoterreno(m, plataforma=True)
    m.caja((0.9, 0.025, 0.42), (0, 1.79, -0.18), BANDO, 0.008)
    m.caja((1.72, 0.16, 1.76), (0, 0.9, 1.3), TELA_OSCURA, 0.025)
    for lado in (-1, 1):
        m.caja((0.12, 0.2, 1.7), (0.86 * lado, 0.96, 1.3), TELA, 0.02)
        m.caja((0.02, 0.12, 0.9), (0.925 * lado, 0.97, 1.3), BANDO, 0.006)
        # Patas niveladoras.
        m.tubo((0.92 * lado, 0.42, 2.12), (0.92 * lado, 0.98, 2.12), 0.05, 0.05, METAL, 10)
        m.tubo((0.92 * lado, 0.36, 2.12), (0.92 * lado, 0.42, 2.12), 0.12, 0.09, METAL, 12)
        m.caja((0.1, 0.16, 0.04), (0.66 * lado, 0.82, 2.2), ROJO, 0.01)
    return m


def doble_canon():
    """Torreta sin gente: dos cañones, caja de radar y antena que da la vuelta."""
    m = nueva(1.8)
    m.tubo((0, -0.04, 0), (0, 0.08, 0), 0.52, 0.5, METAL, 20)
    m.perfil([(-0.42, 0.08), (0.52, 0.08), (0.56, 0.42), (0.4, 0.84), (-0.16, 0.9), (-0.44, 0.5)], -0.27, 0.27, TELA, 'x', 0.03)
    m.caja((0.36, 0.2, 0.04), (0, 0.62, -0.36), VIDRIO, 0.015, girar(x=0.55))
    for lado in (-1, 1):
        # Cada cañón con su cuna y su cajón de munición, algo levantados.
        m.caja((0.17, 0.3, 0.8), (0.42 * lado, 0.72, 0.0), TELA_CLARA, 0.03, girar(x=0.36))
        m.caja((0.06, 0.34, 0.34), (0.31 * lado, 0.6, 0.06), METAL, 0.02)
        m.caja((0.22, 0.36, 0.42), (0.44 * lado, 0.4, 0.26), TELA_OSCURA, 0.025)
        m.caja((0.02, 0.12, 0.34), (0.56 * lado, 0.44, 0.26), BANDO, 0.005)
        m.tubo((0.42 * lado, 0.86, -0.34), (0.42 * lado, 1.02, -0.76), 0.06, 0.05, METAL, 12)
        m.tubo((0.42 * lado, 1.0, -0.7), (0.42 * lado, 1.4, -1.74), 0.03, 0.026, METAL, 10)
        m.tubo((0.42 * lado, 1.37, -1.66), (0.42 * lado, 1.44, -1.84), 0.042, 0.055, METAL, 10)
    # Antena plana en un mástil.
    m.tubo((0, 0.86, 0.24), (0, 1.16, 0.24), 0.045, 0.04, METAL, 10)
    m.caja((0.86, 0.24, 0.07), (0, 1.26, 0.24), TELA_CLARA, 0.025, girar(x=-0.2))
    for i in range(6):
        m.caja((0.1, 0.18, 0.02), (-0.33 + 0.132 * i, 1.268, 0.2), NEGRO, 0.004, girar(x=-0.2))
    m.caja((0.36, 0.02, 0.3), (0, 0.885, -0.02), BANDO_OSCURO, 0.006, girar(x=0.1))
    return m


def camion():
    m = nueva(2.5)
    m.marco = Matrix.Scale(ESCALA_CAMION, 4)
    for lado in (-1, 1):
        m.caja((0.14, 0.24, 5.3), (0.38 * lado, 0.74, 0.15), BAJOS)
    m.caja((0.44, 0.44, 0.9), (0.72, 0.74, -0.4), TELA_OSCURA, 0.03)
    m.tubo((-0.7, 0.72, -0.85), (-0.7, 0.72, 0.0), 0.23, 0.23, METAL, 14)

    def corte(bajo, medio, alto, y0, y1, y2):
        return [(-bajo, y0), (bajo, y0), (medio, y1), (alto, y2), (-alto, y2), (-medio, y1)]
    # Cabina blindada de caras planas, sentada sobre el motor.
    m.tramos([(-2.76, corte(0.84, 0.96, 0.92, 0.72, 0.96, 1.42)), (-2.62, corte(0.92, 1.02, 0.94, 0.66, 1.1, 1.62)), (-2.24, corte(0.94, 1.04, 0.8, 0.66, 1.4, 2.34)),
              (-1.2, corte(0.94, 1.04, 0.82, 0.66, 1.4, 2.42)), (-1.08, corte(0.9, 1.0, 0.78, 0.7, 1.4, 2.3))], TELA, 0.025)
    for x in (-0.42, 0.42):
        m.caja((0.72, 0.6, 0.05), (x, 1.98, -2.46), VIDRIO, 0.02, girar(x=0.49))
    for lado in (-1, 1):
        m.caja((0.05, 0.42, 0.66), (0.945 * lado, 1.9, -1.72), VIDRIO, 0.015, girar(z=0.24 * lado))
        m.caja((0.04, 0.54, 0.8), (0.93 * lado, 1.9, -1.72), TELA_OSCURA, 0.012, girar(z=0.24 * lado))
        m.caja((0.03, 0.2, 0.78), (1.03 * lado, 1.28, -1.72), BANDO, 0.01)
        m.caja((0.14, 0.42, 0.07), (1.2 * lado, 1.8, -2.4), METAL, 0.025)
        m.tubo((0.98 * lado, 1.9, -2.36), (1.2 * lado, 1.96, -2.4), 0.018, 0.018, METAL, 6)
        m.caja((0.34, 0.16, 0.06), (0.66 * lado, 1.06, -2.76), METAL, 0.02)
        m.caja((0.28, 0.08, 0.03), (0.66 * lado, 1.06, -2.8), FARO, 0.01)
        guardabarros(m, 0.96 * lado, -1.95, 0.52, 0.3)
        m.caja((0.32, 0.06, 2.3), (0.96 * lado, 1.1, 1.3), TELA_OSCURA, 0.01)
        m.caja((0.2, 0.1, 0.05), (0.8 * lado, 0.88, 2.86), ROJO, 0.01)
        # Costados de acero con refuerzos, y arcos para la lona.
        m.caja((0.06, 0.52, 3.62), (1.05 * lado, 1.52, 0.98), TELA, 0.015)
        for i in range(6):
            m.caja((0.05, 0.5, 0.07), (1.095 * lado, 1.52, -0.7 + i * 0.672), TELA_OSCURA, 0.01)
        for z in (-0.76, 0.4, 1.56, 2.72):
            m.tubo((1.03 * lado, 1.7, z), (1.0 * lado, 2.5, z), 0.028, 0.028, METAL, 8)
            m.tubo((1.0 * lado, 2.49, z), (0.72 * lado, 2.72, z), 0.028, 0.028, METAL, 8)
    for z in (-0.76, 0.4, 1.56, 2.72):
        m.tubo((-0.73, 2.72, z), (0.73, 2.72, z), 0.028, 0.028, METAL, 8)
    # Lona recogida hacia la cabina: deja ver si va cargado.
    m.tramos([(-0.84, [(-1.06, 1.76), (1.06, 1.76), (1.05, 2.5), (0.76, 2.78), (-0.76, 2.78), (-1.05, 2.5)]),
              (-0.3, [(-1.06, 1.76), (1.06, 1.76), (1.05, 2.5), (0.76, 2.78), (-0.76, 2.78), (-1.05, 2.5)])], LONA, 0.04)
    for z in (-0.3, -0.18, -0.06):
        m.caja((2.08, 0.1, 0.09), (0, 2.68 - (z + 0.3) * 0.2, z), tono(LONA, 0.85 + (z + 0.3)), 0.04)
    m.caja((1.1, 0.24, 0.05), (0, 1.3, -2.76), NEGRO, 0.01)
    for i in range(3):
        m.caja((1.06, 0.03, 0.04), (0, 1.22 + i * 0.08, -2.785), TELA_CLARA)
    m.caja((2.0, 0.26, 0.2), (0, 0.76, -2.8), METAL, 0.04)
    m.caja((2.16, 0.12, 3.75), (0, 1.22, 0.98), METAL, 0.015)
    m.caja((2.0, 0.12, 0.12), (0, 0.76, 2.86), METAL, 0.02)
    m.caja((2.05, 0.5, 0.06), (0, 1.52, 2.8), TELA_CLARA, 0.015)
    # Techo con el color del bando, para que se vea desde el aire.
    m.caja((1.1, 0.03, 0.6), (0, 2.42, -1.7), BANDO, 0.01)
    m.tubo((0.86, 1.3, -0.98), (0.86, 2.6, -0.98), 0.06, 0.06, METAL, 10)
    return m


def carga_militar():
    """Contenedores plásticos, tanques de agua y cajas flejadas. Solo se ve cuando el camión va lleno."""
    m = nueva()
    m.marco = Matrix.Scale(ESCALA_CAMION, 4)
    for x, z, ancho, alto, fondo, tinte in ((-0.5, 0.2, 0.94, 0.86, 0.8, VERDE), (0.5, 0.2, 0.9, 0.62, 0.8, tono(VERDE, 1.35)),
                                            (-0.5, 1.12, 0.94, 0.62, 0.86, tono(VERDE, 1.35)), (0.5, 1.12, 0.9, 0.98, 0.86, VERDE)):
        m.caja((ancho, alto, fondo), (x, 1.28 + alto / 2, z), tinte, 0.05)
        m.caja((ancho * 0.96, 0.06, fondo * 0.96), (x, 1.28 + alto, z), tono(tinte, 0.75), 0.02)
        for dx in (-0.26, 0.26):
            m.caja((0.06, alto + 0.06, fondo + 0.03), (x + dx * ancho / 0.9, 1.3 + alto / 2, z), METAL, 0.01)
    m.caja((0.5, 0.3, 0.46), (0.5, 2.1, 0.2), AMARILLO, 0.03)
    m.caja((0.52, 0.06, 0.48), (0.5, 2.1, 0.2), METAL, 0.01)
    for x in (-0.66, -0.12):
        m.tubo((x, 1.28, 2.1), (x, 2.0, 2.1), 0.26, 0.26, color("37505a"), 16)
        m.tubo((x, 1.98, 2.1), (x, 2.02, 2.1), 0.22, 0.22, METAL, 14)
    m.caja((0.62, 0.5, 0.8), (0.56, 1.53, 2.1), MADERA, 0.015)
    for z in (1.86, 2.34):
        m.caja((0.66, 0.53, 0.06), (0.56, 1.54, z), tono(MADERA, 0.7))
    return m


def carga_de_redilas(m):
    """Cajas, costales y tambos. Solo se ve cuando el camión va lleno."""
    m.marco = Matrix.Scale(ESCALA_CAMION, 4)
    verde = color("4f5638")
    for x, z, ancho, alto, fondo, tinte in ((-0.5, -0.3, 0.9, 0.7, 0.8, MADERA), (0.5, -0.32, 0.86, 0.95, 0.78, verde),
                                            (-0.48, 0.62, 0.92, 1.05, 0.86, verde), (0.5, 0.6, 0.84, 0.62, 0.8, MADERA)):
        m.caja((ancho, alto, fondo), (x, 1.28 + alto / 2, z), tinte, 0.02)
        for lado in (-1, 1):
            m.caja((ancho + 0.03, 0.07, 0.09), (x, 1.28 + alto - 0.05, z + lado * fondo * 0.36), tono(tinte, 0.72))
    m.caja((0.6, 0.34, 0.56), (0.5, 2.07, 0.6), tono(MADERA, 1.15), 0.02, girar(y=0.3))
    for x, z in ((-0.68, 1.45), (-0.1, 1.42), (-0.4, 1.98)):
        m.tubo((x, 1.28, z), (x, 2.12, z), 0.27, 0.27, color("5d3a2c"), 12)
        m.tubo((x, 1.7, z), (x, 1.74, z), 0.285, 0.285, METAL, 12)
    for i in range(6):
        m.caja((0.56, 0.2, 0.42), (0.62 + 0.05 * (i % 2), 1.38 + 0.19 * (i // 2), 1.42 + 0.5 * (i % 2)),
               tono(COSTAL, 0.9 + 0.05 * (i % 3)), 0.06, girar(y=0.12 * (i % 3 - 1)))
    m.caja((0.5, 0.36, 0.42), (0.3, 1.46, 2.44), verde, 0.02)
    return m


def crear():
    limpiar()
    camioneta().objeto("casco")
    nodo = torreta_abierta().objeto("torreta", lugar=TORRETA_CAMIONETA)
    marca("boca", (0, 0.33, -1.5), nodo)
    rueda(0.4, 0.28).objeto("rueda")
    exportar("unidades/camioneta.glb", camuflaje=True)
    limpiar()
    antiaereo().objeto("casco")
    nodo = doble_canon().objeto("torreta", lugar=TORRETA_ANTIAEREO)
    marca("boca", (0, 1.44, -1.84), nodo)
    rueda(0.4, 0.28).objeto("rueda")
    exportar("unidades/antiaereo.glb", camuflaje=True)
    limpiar()
    camion().objeto("casco")
    carga_militar().objeto("carga")
    rueda(0.43, 0.3).objeto("rueda")
    exportar("unidades/camion.glb", camuflaje=True)
