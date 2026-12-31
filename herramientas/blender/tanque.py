"""Tanque del Litoral: casco bajo, faldones, torreta en cuña y un cañón que se ve desde lejos."""
import math

from comun import TELA, TELA_CLARA, TELA_OSCURA, color, exportar, girar, limpiar, marca, mover
from guerra import (En, ametralladora_pesada, antena, banda, bidon, bulto, cable, caja_estiba, contorno_oruga, costales, dentada, escotilla, eslabones, faro, flecos,
                    franjas, franjas_de_techo, ladrillos, malla_soldada, periscopio, placa, red, rejilla, rodillo, rueda_de_oruga, sitio, tronco)
from ligeros import BAJOS, FARO, GOMA, LONA, METAL, NEGRO, ROJO, VERDE, VERDES, VIDRIO, nueva

TORRETA = (0, 1.3, 0.1)
RADIO_RUEDA = 0.33
LADO = 1.08


def casco():
    m = nueva(2.4)
    vuelta = contorno_oruga((2.06, 0.6, 0.29), (-2.04, 0.58, 0.27), (-1.62, 1.64), 0.03, 4)
    for lado in (-1, 1):
        banda(m, LADO * lado, 0.42, vuelta)
        dentada(m, LADO * lado, 0.62, 2.06, 0.29, 0.4)
        m.torno([(-0.17, 0.2), (-0.15, 0.25), (0.15, 0.25), (0.17, 0.2)], (LADO * lado, 0.6, -2.04), METAL, lados=16)
        for z in (-1.16, -0.38, 0.4, 1.18):
            rodillo(m, 1.0 * lado, 0.82, z, 0.065, 0.24)
        m.caja((0.56, 0.05, 4.36), (LADO * lado, 1.0, 0.0), TELA_OSCURA, 0.015)
        # Faldones pesados en tres placas adelante y ligeros atrás, parejos.
        for i in range(3):
            m.caja((0.09, 0.42, 0.66), (1.345 * lado, 0.82, -1.72 + 0.69 * i), TELA if i % 2 else TELA_CLARA, 0.018)
            for dz in (-0.22, 0.22):
                m.tubo((1.385 * lado, 0.93, -1.72 + 0.69 * i + dz), (1.402 * lado, 0.93, -1.72 + 0.69 * i + dz), 0.028, 0.026, METAL, 8)
        for i in range(3):
            m.caja((0.03, 0.34, 0.6), (1.345 * lado, 0.84, 0.36 + 0.62 * i), TELA_OSCURA, 0.01, girar(z=0.05 * lado * (i % 2)))
        with En(m, placa(1.392 * lado, 0.76, -1.03, math.pi / 2 * lado)):
            franjas(m, 0.46, 0.17)
        m.caja((0.52, 0.3, 0.025), (LADO * lado, 0.8, -2.24), GOMA, 0.01, girar(x=0.2))
        # Cajones de herramienta sobre la salpicadera.
        for z, largo in ((-0.7, 0.6), (0.06, 0.72), (0.9, 0.7)):
            if (z, lado) == (0.9, 1):
                continue
            with En(m, mover(1.12 * lado, 1.02, z)):
                caja_estiba(m, (0.38, 0.18, largo), TELA_OSCURA)
        faro(m, 0.66 * lado, 1.12, -1.98, 0.09, FARO)
        m.caja((0.07, 0.12, 0.14), (0.52 * lado, 0.72, -2.3), METAL, 0.02)
        m.caja((0.3, 0.12, 0.05), (0.62 * lado, 1.0, 2.26), METAL, 0.01)
        m.caja((0.12, 0.07, 0.03), (0.62 * lado, 1.0, 2.29), ROJO)
        with En(m, sitio(0.42 * lado, 1.31, 1.52)):
            rejilla(m, 0.72, 0.72, 8, METAL)
    # Lo que va suelto a la derecha: palas y un tramo de cable.
    with En(m, sitio(1.12, 1.14, 0.94, 0, math.pi / 2)):
        bulto(m, 0.8, 0.11, LONA, 8)
    cable(m, [(-0.62, 1.0, -2.06), (-0.84, 1.12, -1.7), (-0.86, 1.3, -1.1), (-0.88, 1.35, 0.2), (-0.86, 1.34, 1.2), (-0.74, 1.28, 2.0)])
    m.caja((1.72, 0.6, 3.9), (0, 0.68, 0.0), BAJOS, 0.03)
    m.perfil([(-2.32, 0.72), (-2.14, 0.98), (-1.1, 1.28), (1.4, 1.3), (2.2, 1.22), (2.26, 0.62), (-1.9, 0.42)], -0.88, 0.88, TELA, 'x', 0.025)
    # Losetas en la proa, oruga de repuesto abajo y visor de quien maneja.
    with En(m, placa(0, 1.135, -1.62, math.pi, 1.28)):
        ladrillos(m, 4, 3, (0.4, 0.28), (0.37, 0.255, 0.06), ((2, 2),), TELA_CLARA, 60)
    with En(m, placa(0, 0.56, -2.13, math.pi, -0.7)):
        for x in (-0.44, 0.44):
            with En(m, mover(x, 0.04, 0)):
                eslabones(m, 2, 0.4, 0.15)
    escotilla(m, 0, 1.27, -0.95, 0.2, TELA_OSCURA)
    for x in (-0.17, 0.0, 0.17):
        periscopio(m, x, 1.25, -1.19 + abs(x) * 0.2, -x, VIDRIO)
    # Atrás: rejilla de aire, tronco y red enrollada.
    m.caja((1.3, 0.34, 0.04), (0, 0.98, 2.25), NEGRO, 0.01)
    for i in range(5):
        m.caja((1.28, 0.03, 0.06), (0, 0.85 + i * 0.07, 2.27), TELA_OSCURA, 0, girar(x=0.5))
    with En(m, sitio(0, 1.36, 2.1, 0, 0.02)):
        bulto(m, 1.5, 0.12, VERDE, 9)
    return m


def torreta():
    m = nueva(2.4)
    m.tubo((0, -0.06, 0), (0, 0.06, 0), 0.82, 0.82, METAL, 22)

    def corte(ancho, alto):
        return [(-ancho, 0.05), (ancho, 0.05), (ancho * 1.06, 0.22), (ancho * 0.8, alto), (-ancho * 0.8, alto), (-ancho * 1.06, 0.22)]
    # En cuña al frente y con cajón atrás.
    m.tramos([(-1.2, corte(0.3, 0.4)), (-0.6, corte(0.86, 0.54)), (0.6, corte(0.88, 0.56)), (1.25, corte(0.68, 0.5))], TELA, 0.02)
    for lado in (-1, 1):
        # Módulos en cuña a los lados del cañón, y losetas al costado.
        for i in range(3):
            m.caja((0.12, 0.3, 0.36), ((0.56 + 0.15 * i) * lado, 0.32, -1.04 + 0.27 * i), TELA_CLARA if i % 2 else TELA, 0.02, girar(y=-0.6 * lado, x=0.1))
        with En(m, placa(0.885 * lado, 0.34, 0.2, math.pi / 2 * lado, 0.38)):
            ladrillos(m, 3, 1, (0.36, 0.3), (0.33, 0.29, 0.07), (), TELA, 62 + lado)
        for i in range(4):
            m.tubo((0.84 * lado, 0.42, 0.62 + 0.11 * i), (1.0 * lado, 0.55, 0.56 + 0.11 * i), 0.042, 0.042, METAL, 8)
            m.tubo((0.994 * lado, 0.545, 0.562 + 0.11 * i), (1.003 * lado, 0.553, 0.559 + 0.11 * i), 0.03, 0.03, NEGRO, 8)
    # Canastilla de malla con mochilas, cajas y costales.
    with En(m, mover(0, 0.12, 1.52)):
        malla_soldada(m, 1.6, 0.56, 0.14)
        for x in (-0.8, 0.8):
            m.caja((0.025, 0.34, 0.56), (x, 0.17, 0), METAL)
        for y in (0.12, 0.24, 0.36):
            m.caja((1.62, 0.02, 0.02), (0, y, 0.28), METAL)
        for i, x in enumerate((-0.56, -0.12, 0.34)):
            if i == 1:
                with En(m, mover(x, 0.02, 0)):
                    caja_estiba(m, (0.4, 0.28, 0.4), VERDE)
            else:
                m.caja((0.38, 0.3, 0.38), (x, 0.17, 0), LONA if i else VERDE, 0.07)
        for i in range(2):
            with En(m, sitio(0.66, 0.02, -0.12 + 0.2 * i, 0, 0)):
                bidon(m, VERDE)
    franjas_de_techo(m, 0.02, 0.555, 0.88, 0.62, 0.26)
    # Cúpula, mira y escotillas.
    m.torno([(0.0, 0.29), (0.09, 0.28), (0.12, 0.23)], (0.36, 0.53, 0.18), TELA_OSCURA, 'y', 18)
    escotilla(m, 0.36, 0.64, 0.18, 0.19, TELA_OSCURA)
    for a in (-1.2, -0.6, 0.0, 0.6, 1.2):
        periscopio(m, 0.36 - math.sin(a) * 0.27, 0.6, 0.18 - math.cos(a) * 0.27, a, VIDRIO)
    escotilla(m, -0.4, 0.55, 0.22, 0.21, TELA_OSCURA)
    m.caja((0.26, 0.24, 0.26), (-0.36, 0.65, -0.32), TELA_OSCURA, 0.03)
    m.caja((0.17, 0.12, 0.014), (-0.36, 0.66, -0.456), VIDRIO)
    m.tubo((0.36, 0.64, -0.08), (0.36, 0.84, -0.1), 0.03, 0.026, METAL, 8)
    with En(m, sitio(0.36, 0.9, 0.12, 0.04, 0.1)):
        ametralladora_pesada(m)
    # Techo contra drones, parejo: marco de ángulo, malla fina y red solo atrás.
    alto = 1.2
    for x in (-0.86, 0.86):
        m.tubo((x, alto, -0.8), (x, alto, 1.3), 0.024, 0.024, METAL, 6)
        for z in (-0.7, 0.3, 1.2):
            m.tubo((x * 0.86, 0.4, z * 0.94), (x, alto, z), 0.02, 0.02, METAL, 6)
    for z in (-0.8, 0.25, 1.3):
        m.tubo((-0.86, alto, z), (0.86, alto, z), 0.024, 0.024, METAL, 6)
    with En(m, mover(0, alto + 0.012, 0.25)):
        malla_soldada(m, 1.72, 2.1, 0.105, METAL, 0.009)
        with En(m, mover(0, 0.03, 0.56)):
            red(m, 1.7, 0.95, 0.6, 0.13, 0.02, 45, VERDES)
    flecos(m, (-0.86, alto, 1.3), (0.86, alto, 1.3), 0.34, 15, VERDES, 5)
    # Cañón: mantelete, manga térmica, extractor y boca.
    m.caja((0.5, 0.36, 0.34), (0, 0.3, -1.18), TELA_OSCURA, 0.05)
    m.tubo((0, 0.31, -1.3), (0, 0.31, -1.44), 0.15, 0.125, METAL, 14)
    z = -1.4
    for i, (largo, radio) in enumerate(((0.4, 0.1), (0.4, 0.096), (0.38, 0.14), (0.42, 0.09), (0.36, 0.086))):
        m.tubo((0, 0.31, z), (0, 0.31, z - largo), radio, radio * 0.97, TELA if i % 2 else TELA_OSCURA, 14)
        m.tubo((0, 0.31, z - largo + 0.014), (0, 0.31, z - largo - 0.014), radio * 1.07, radio * 1.07, METAL, 14)
        z -= largo
    m.tubo((0, 0.31, z), (0, 0.31, -3.45), 0.092, 0.092, METAL, 14)
    m.tubo((0, 0.31, -3.449), (0, 0.31, -3.455), 0.06, 0.06, NEGRO, 12)
    m.caja((0.05, 0.07, 0.06), (0, 0.42, -3.38), METAL, 0.01)
    antena(m, -0.66, 0.44, 1.1, 1.5, 0.1, trapo=False)
    antena(m, 0.66, 0.44, 1.12, 1.2, 0.12, trapo=False)
    return m


def rueda():
    m = nueva()
    m.rincones = 0.0
    m.polvo = (-RADIO_RUEDA, RADIO_RUEDA * 2.5, 0.35)
    rueda_de_oruga(m, RADIO_RUEDA, 0.34, color("454c48"), 8)
    return m


def crear():
    limpiar()
    casco().objeto("casco")
    nodo = torreta().objeto("torreta", lugar=TORRETA)
    marca("boca", (0, 0.31, -3.45), nodo)
    rueda().objeto("rueda")
    exportar("unidades/tanque.glb", camuflaje=True)
