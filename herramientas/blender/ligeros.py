"""Vehículos sin blindaje: la camioneta artillada y el camión de suministros."""
import math

from mathutils import Matrix

from comun import BANDO, BANDO_OSCURO, TELA, TELA_CLARA, TELA_OSCURA, Malla, color, exportar, girar, limpiar, marca, tono

BAJOS = color("2f312c")
GOMA = color("25272b")
METAL = color("2c3033")
VIDRIO = color("1b2a30")
FARO = color("e8dcae")
ROJO = color("a03a2a")
LONA = color("6b5f45")
MADERA = color("7f5632")
MADERA_OSCURA = color("5b432b")
PIEL = color("a97c5b")
COSTAL = color("9a8660")

TORRETA = (0, 0.92, 0.95)
# Más corto que uno real: en fila, dos no deben encimarse.
ESCALA_CAMION = 0.86


def rueda(radio, ancho):
    m = Malla()
    m.tubo((-ancho / 2, 0, 0), (ancho / 2, 0, 0), radio, radio, GOMA, 14)
    for lado in (-1, 1):
        a = ancho / 2 * lado
        m.tubo((a * 0.95, 0, 0), (a + 0.03 * lado, 0, 0), radio * 0.62, radio * 0.54, color("6a6655"), 10)
        m.tubo((a + 0.02 * lado, 0, 0), (a + 0.06 * lado, 0, 0), radio * 0.22, radio * 0.18, METAL, 6)
    for i in range(12):
        a = i * math.tau / 12
        m.caja((ancho + 0.01, 0.05, 0.08), (0, math.sin(a) * radio, math.cos(a) * radio), tono(GOMA, 0.75), 0,
               girar(x=math.pi / 2 - a))
    return m


def guardabarros(m, x, z, radio, ancho):
    """Arco oscuro sobre la rueda: sin él parece que flota."""
    for i in range(5):
        a = math.pi * (0.1 + 0.2 * i)
        m.caja((ancho, 0.05, radio * 0.72), (x, radio + math.sin(a) * radio * 1.13, z + math.cos(a) * radio * 1.13),
               TELA_OSCURA, 0.01, girar(x=math.pi / 2 - a))


def camioneta():
    m = Malla()
    m.camuflaje = 2.0
    m.sombra = (0.3, 1.1, 0.75)
    m.caja((1.0, 0.18, 4.1), (0, 0.5, 0.1), BAJOS, 0.02)
    # Costado con la línea de una camioneta de trabajo: cofre, cabina y caja.
    m.perfil([(-2.15, 0.52), (-2.18, 0.86), (-2.05, 1.02), (-0.85, 1.1), (0.42, 1.1), (0.42, 0.52)], -0.86, 0.86,
             TELA, 'x', 0.03)
    m.perfil([(-0.92, 1.08), (-0.4, 1.66), (0.32, 1.68), (0.42, 1.08)], -0.76, 0.76, TELA, 'x', 0.03)
    m.caja((1.36, 0.42, 0.03), (0, 1.36, -0.69), VIDRIO, 0.01, girar(x=0.73))
    m.caja((1.2, 0.34, 0.03), (0, 1.42, 0.39), VIDRIO, 0.01, girar(x=-0.16))
    for lado in (-1, 1):
        m.perfil([(-0.72, 1.14), (-0.33, 1.57), (0.24, 1.58), (0.3, 1.14)], 0.755 * lado, 0.775 * lado, VIDRIO, 'x')
        m.caja((0.025, 0.42, 0.05), (0.785 * lado, 1.36, -0.12), TELA_OSCURA)
        # Puerta con el color del bando.
        m.caja((0.03, 0.26, 0.8), (0.87 * lado, 0.86, -0.18), BANDO, 0.01)
        m.caja((0.035, 0.03, 0.14), (0.88 * lado, 1.04, 0.14), METAL)
        m.caja((0.2, 0.12, 0.06), (0.92 * lado, 1.18, -0.68), METAL, 0.015)
        guardabarros(m, 0.84 * lado, -1.35, 0.4, 0.14)
        guardabarros(m, 0.84 * lado, 1.3, 0.4, 0.14)
        m.caja((0.26, 0.14, 0.06), (0.62 * lado, 0.86, -2.17), FARO, 0.015)
        m.caja((0.1, 0.22, 0.05), (0.8 * lado, 0.82, 2.16), ROJO)
        # Paredes de la caja, con costales encima.
        m.caja((0.08, 0.48, 1.72), (0.82 * lado, 0.86, 1.29), TELA, 0.015)
        for i in range(3):
            m.caja((0.24, 0.17, 0.5), (0.8 * lado, 1.17, 0.72 + i * 0.52), tono(COSTAL, 0.92 + 0.07 * i), 0.05,
                   girar(y=0.08 * (i - 1)))
    m.caja((1.62, 0.07, 1.74), (0, 0.72, 1.29), TELA_OSCURA)
    m.caja((1.7, 0.46, 0.07), (0, 0.86, 2.14), TELA_CLARA, 0.015)
    # Parrilla, defensa y malacate.
    m.caja((0.86, 0.22, 0.05), (0, 0.84, -2.18), METAL, 0.01)
    m.caja((1.76, 0.14, 0.16), (0, 0.58, -2.24), METAL, 0.03)
    for x in (-0.42, 0.42):
        m.tubo((x, 0.58, -2.32), (x, 1.02, -2.3), 0.03, 0.03, METAL, 6)
    m.tubo((-0.42, 1.0, -2.3), (0.42, 1.0, -2.3), 0.03, 0.03, METAL, 6)
    m.caja((1.7, 0.12, 0.12), (0, 0.6, 2.24), METAL, 0.02)
    # Panel de identificación en el techo y llanta de repuesto en el cofre.
    m.caja((0.9, 0.03, 0.42), (0, 1.69, 0.0), BANDO, 0.01)
    m.tubo((0, 1.06, -1.45), (0, 1.2, -1.45), 0.34, 0.34, GOMA, 12)
    m.tubo((0, 1.19, -1.45), (0, 1.22, -1.45), 0.17, 0.15, color("6a6655"), 8)
    m.caja((0.28, 0.3, 0.2), (0.5, 0.9, 0.6), LONA, 0.03)
    return m


def tirador():
    """Pedestal, ametralladora y quien la maneja: giran juntos sobre la caja."""
    m = Malla()
    m.anillos([(-0.18, 0.2, 0.2), (-0.12, 0.13, 0.13)], (0, 0, -0.05), METAL)
    m.tubo((0, -0.14, -0.05), (0, 0.86, -0.05), 0.055, 0.045, METAL)
    # Arma y escudo.
    m.caja((0.13, 0.17, 0.66), (0, 0.98, -0.12), METAL, 0.02)
    m.tubo((0, 1.0, -0.42), (0, 1.0, -1.28), 0.034, 0.028, METAL, 8)
    m.tubo((0, 1.0, -1.24), (0, 1.0, -1.38), 0.048, 0.048, METAL, 8)
    m.caja((0.2, 0.2, 0.28), (0.18, 0.93, -0.12), LONA, 0.02)
    for lado in (-1, 1):
        m.caja((0.36, 0.52, 0.035), (0.25 * lado, 1.0, -0.42), TELA_OSCURA, 0.012, girar(y=0.28 * lado))
        m.tubo((0.05 * lado, 0.99, 0.2), (0.07 * lado, 1.04, 0.3), 0.022, 0.022, METAL, 6)
        # Piernas y brazos.
        m.tubo((0.12 * lado, -0.16, 0.58), (0.1 * lado, 0.42, 0.55), 0.085, 0.1, TELA_OSCURA)
        m.caja((0.13, 0.12, 0.26), (0.12 * lado, -0.12, 0.54), GOMA, 0.02)
        m.tubo((0.23 * lado, 0.96, 0.53), (0.25 * lado, 0.8, 0.36), 0.065, 0.055, TELA)
        m.tubo((0.25 * lado, 0.8, 0.36), (0.08 * lado, 1.02, 0.27), 0.055, 0.045, TELA)
        m.caja((0.08, 0.08, 0.09), (0.075 * lado, 1.03, 0.27), PIEL, 0.015)
    m.caja((0.36, 0.2, 0.24), (0, 0.46, 0.55), TELA_OSCURA, 0.04)
    m.caja((0.4, 0.5, 0.26), (0, 0.77, 0.54), TELA, 0.05)
    m.caja((0.42, 0.34, 0.31), (0, 0.79, 0.54), BANDO_OSCURO, 0.04)
    m.tubo((0, 1.0, 0.53), (0, 1.1, 0.52), 0.06, 0.06, PIEL)
    m.caja((0.19, 0.22, 0.21), (0, 1.17, 0.51), PIEL, 0.05)
    m.anillos([(1.2, 0.15, 0.17), (1.29, 0.14, 0.16), (1.35, 0.07, 0.09)], (0, 0, 0.52), TELA)
    m.caja((0.1, 0.02, 0.24), (0, 1.36, 0.52), BANDO, 0)
    return m


def camion():
    m = Malla()
    m.marco = Matrix.Scale(ESCALA_CAMION, 4)
    # Con menos, la trompa caería en la orilla blanca de la textura.
    m.camuflaje = 2.5
    m.sombra = (0.3, 1.2, 0.75)
    for lado in (-1, 1):
        m.caja((0.14, 0.2, 5.3), (0.36 * lado, 0.72, 0.15), BAJOS)
    m.caja((0.5, 0.3, 0.8), (0.62, 0.68, -0.55), METAL, 0.03)
    m.tubo((-0.66, 0.68, -0.9), (-0.66, 0.68, -0.2), 0.2, 0.2, METAL, 10)
    # Cabina chata, inclinada al frente.
    m.perfil([(-2.68, 0.78), (-2.72, 1.5), (-2.5, 2.24), (-1.2, 2.3), (-1.12, 0.78)], -1.02, 1.02, TELA, 'x', 0.05)
    m.caja((1.74, 0.58, 0.04), (0, 1.86, -2.62), VIDRIO, 0.015, girar(x=0.29))
    m.caja((0.05, 0.6, 0.05), (0, 1.86, -2.64), TELA_OSCURA, 0, girar(x=0.29))
    for lado in (-1, 1):
        m.perfil([(-2.42, 1.56), (-2.3, 2.1), (-1.55, 2.12), (-1.55, 1.56)], 1.015 * lado, 1.035 * lado, VIDRIO, 'x')
        m.caja((0.03, 0.34, 0.9), (1.03 * lado, 1.24, -1.95), BANDO, 0.012)
        m.caja((0.04, 0.04, 0.16), (1.04 * lado, 1.47, -1.6), METAL)
        m.caja((0.1, 0.34, 0.06), (1.16 * lado, 1.86, -2.5), METAL, 0.015)
        m.caja((0.3, 0.18, 0.06), (0.72 * lado, 1.06, -2.72), FARO, 0.02)
        guardabarros(m, 0.96 * lado, -1.95, 0.5, 0.2)
        m.caja((0.3, 0.05, 2.3), (0.96 * lado, 1.1, 1.3), TELA_OSCURA, 0.01)
        m.caja((0.16, 0.1, 0.05), (0.8 * lado, 0.86, 2.86), ROJO)
        # Redilas de madera con postes de fierro.
        for alto in (1.42, 1.68, 1.94):
            m.caja((0.05, 0.17, 3.62), (1.05 * lado, alto, 0.98), MADERA if alto != 1.68 else tono(MADERA, 0.88), 0.01)
        for z in (-0.78, 0.4, 1.58, 2.74):
            m.caja((0.07, 0.86, 0.08), (1.09 * lado, 1.62, z), METAL)
    m.caja((1.0, 0.3, 0.05), (0, 1.2, -2.73), METAL, 0.01)
    for i in range(4):
        m.caja((0.94, 0.03, 0.03), (0, 1.1 + i * 0.07, -2.76), TELA_CLARA)
    m.caja((2.0, 0.2, 0.2), (0, 0.76, -2.76), METAL, 0.03)
    m.caja((2.16, 0.12, 3.75), (0, 1.22, 0.98), MADERA_OSCURA, 0.015)
    m.caja((2.0, 0.1, 0.12), (0, 0.76, 2.86), METAL, 0.02)
    for alto in (1.42, 1.68, 1.94):
        m.caja((2.05, 0.17, 0.05), (0, alto, 2.8), MADERA, 0.01)
        m.caja((2.05, 0.17, 0.05), (0, alto, -0.84), MADERA, 0.01)
    # Techo con el color del bando, para que se vea desde el aire.
    m.caja((1.2, 0.03, 0.62), (0, 2.3, -1.82), BANDO, 0.01)
    m.tubo((0.86, 1.3, -1.02), (0.86, 2.55, -1.02), 0.06, 0.06, METAL)
    return m


def carga():
    """Cajas, costales y tambos. Solo se ve cuando el camión va lleno."""
    m = Malla()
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


def doble_canon():
    """Dos tubos largos en una cuna, apuntando algo hacia arriba, y quien los maneja sentado."""
    m = Malla()
    m.anillos([(-0.18, 0.3, 0.3), (-0.08, 0.24, 0.24)], (0, 0, 0), METAL)
    m.tubo((0, -0.1, 0), (0, 0.42, 0), 0.12, 0.1, METAL)
    m.caja((0.62, 0.1, 0.9), (0, 0.36, 0.12), TELA_OSCURA, 0.02)
    for lado in (-1, 1):
        m.caja((0.05, 0.5, 0.6), (0.3 * lado, 0.62, 0.0), TELA_OSCURA, 0.015)
        m.caja((0.15, 0.18, 0.72), (0.14 * lado, 0.86, 0.05), METAL, 0.02, girar(x=0.35))
        m.tubo((0.14 * lado, 0.97, -0.25), (0.14 * lado, 1.52, -1.7), 0.042, 0.032, METAL, 8)
        m.tubo((0.14 * lado, 1.48, -1.6), (0.14 * lado, 1.55, -1.78), 0.06, 0.07, METAL, 8)
        # Cajas de munición a los lados, con el color del bando.
        m.caja((0.24, 0.32, 0.44), (0.46 * lado, 0.72, 0.1), LONA, 0.02)
        m.caja((0.25, 0.08, 0.45), (0.46 * lado, 0.9, 0.1), BANDO, 0.01)
        m.tubo((0.11 * lado, 0.5, 0.62), (0.15 * lado, 0.48, 0.26), 0.09, 0.08, TELA_OSCURA)
        m.tubo((0.15 * lado, 0.48, 0.26), (0.15 * lado, 0.1, 0.22), 0.075, 0.06, TELA_OSCURA)
        m.tubo((0.22 * lado, 0.98, 0.62), (0.13 * lado, 0.92, 0.34), 0.06, 0.05, TELA)
    m.caja((0.4, 0.08, 0.36), (0, 0.44, 0.66), METAL, 0.02)
    m.caja((0.4, 0.5, 0.26), (0, 0.8, 0.68), TELA, 0.05)
    m.caja((0.42, 0.34, 0.31), (0, 0.82, 0.68), BANDO_OSCURO, 0.04)
    m.caja((0.19, 0.22, 0.21), (0, 1.19, 0.65), PIEL, 0.05)
    m.anillos([(1.22, 0.15, 0.17), (1.31, 0.14, 0.16), (1.37, 0.07, 0.09)], (0, 0, 0.66), TELA)
    m.tubo((0.14, 1.12, -0.12), (-0.14, 1.12, -0.12), 0.02, 0.02, METAL, 6)
    return m


def crear():
    limpiar()
    camioneta().objeto("casco")
    nodo = tirador().objeto("torreta", lugar=TORRETA)
    marca("boca", (0, 1.0, -1.38), nodo)
    rueda(0.4, 0.26).objeto("rueda")
    exportar("unidades/camioneta.glb", camuflaje=True)
    limpiar()
    camioneta().objeto("casco")
    nodo = doble_canon().objeto("torreta", lugar=TORRETA)
    marca("boca", (0, 1.55, -1.78), nodo)
    rueda(0.4, 0.26).objeto("rueda")
    exportar("unidades/antiaereo.glb", camuflaje=True)
    limpiar()
    camion().objeto("casco")
    carga().objeto("carga")
    rueda(0.43, 0.28).objeto("rueda")
    exportar("unidades/camion.glb", camuflaje=True)
