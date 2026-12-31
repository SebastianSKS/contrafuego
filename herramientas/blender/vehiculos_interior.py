"""Los vehículos del Mando Interior: viejos, soldados en un patio y con lo que hubo a la mano.

Llevan los mismos nombres de pieza que los del Litoral y ocupan lo mismo, pero ninguno comparte silueta con ellos.
"""
import math
import os
import random

from mathutils import Matrix

from comun import (BANDO, BANDO_OSCURO, INTERIOR, TELA, TELA_CLARA, TELA_OSCURA, Malla, color, de_vehiculo, exportar, girar, limpiar, marca,
                   mover, tono)
from guerra import (BLANDOS, LONA_CLARA, PULIDO, VERDE_VIEJO, En, ametralladora_pesada, antena, banda, bidon, brochazo, bulto, cable, caja_estiba, contorno_oruga, costales, dentada,
                    eslabones, escotilla, faro, flecos, guardabarros, ladrillos, llanta, malla_soldada, parche, periscopio, placa, red, reja, rejilla, rodillo, rueda_de_oruga,
                    sitio, tambo, tronco)
from ligeros import carga_de_redilas
from vestuario import CAPOTE, CAPOTE_OSCURO, CUERO, GAMUZA, MANTA, MEZCLILLA, PIELES

BAJOS = color("2e2a26")
GOMA = color("2a2826")
METAL = color("35322f")
OXIDO = color("5d3b2a")
OXIDO_CLARO = color("74503a")
LAMINA = color("66665f")
VIDRIO = color("1c2a2e")
FARO = color("a9a184")
ROJO = color("6e2c23")
MADERA = color("5f4530")
MADERA_OSCURA = color("453424")
LONA = color("625a45")
COSTAL = color("776a50")
CREMA = color("8b826a")
LATON = color("8d743f")
ESCALA_CAMION = 0.86
# Para rehacer solo unos: SOLO=tanque,camion
SOLO = [n for n in os.environ.get("SOLO", "").split(",") if n]


def nueva(camuflaje=2.2):
    m = de_vehiculo(INTERIOR, camuflaje)
    m.de_metal(METAL, LAMINA, LATON)
    m.de_vidrio(VIDRIO, FARO)
    m.de_blando(GOMA, MADERA, MADERA_OSCURA, LONA, COSTAL, CAPOTE, CAPOTE_OSCURO, CUERO, GAMUZA, MANTA, MEZCLILLA, *PIELES, *BLANDOS)
    return m


def rueda(radio, ancho, de_oruga=False):
    m = nueva()
    m.rincones = 0.0
    m.polvo = (-radio, radio * 2.5, 0.45)
    if de_oruga:
        rueda_de_oruga(m, radio, ancho)
    else:
        llanta(m, radio, ancho)
    return m


def lamina(m, ancho, largo, centro, tinte=LAMINA, giro=None, ondas=9):
    """Lámina acanalada de techo."""
    guardado = m.marco
    m.marco = guardado @ mover(*centro) @ (giro or Matrix())
    for i in range(ondas):
        x = -ancho / 2 + ancho * (i + 0.5) / ondas
        m.caja((ancho / ondas * 1.02, 0.018, largo), (x, 0.02 * (i % 2), 0), tono(tinte, 1.0 if i % 2 else 0.78))
    m.marco = guardado


def miliciano(m, x, y, z, sentado=False, cabeza=0):
    """Quien maneja el arma, con las manos en ella: chamarra gorda, cargadores al pecho y la cara tapada. "y" es la altura del pecho."""
    pantalon = [GAMUZA, CAPOTE_OSCURO, TELA_OSCURA][cabeza % 3]
    saco = [TELA, CAPOTE, TELA_OSCURA][cabeza % 3]
    with En(m, sitio(x, y, z, -0.16)):
        for lado in (-1, 1):
            if sentado:
                m.tubo((0.1 * lado, -0.42, -0.02), (0.15 * lado, -0.38, -0.42), 0.1, 0.082, pantalon, 10)
                m.tubo((0.15 * lado, -0.36, -0.4), (0.14 * lado, -0.74, -0.44), 0.078, 0.066, pantalon, 10)
                m.caja((0.11, 0.1, 0.27), (0.14 * lado, -0.78, -0.5), CUERO, 0.03)
            else:
                m.tubo((0.12 * lado, -0.92, 0.1), (0.11 * lado, -0.34, 0.0), 0.08, 0.108, pantalon, 10)
                m.caja((0.12, 0.12, 0.28), (0.12 * lado, -0.94, 0.05), CUERO, 0.03)
            # Hombro, codo y mano hasta la empuñadura.
            m.tubo((0.2 * lado, 0.17, 0.0), (0.29 * lado, -0.04, -0.12), 0.084, 0.07, saco, 10)
            m.tubo((0.29 * lado, -0.04, -0.12), (0.1 * lado, -0.02, -0.38), 0.066, 0.05, saco, 10)
            m.caja((0.075, 0.09, 0.09), (0.095 * lado, -0.01, -0.4), CUERO, 0.02)
        m.anillos([(-0.42, 0.17, 0.13), (-0.3, 0.185, 0.14), (-0.1, 0.19, 0.145), (0.08, 0.215, 0.145), (0.19, 0.2, 0.125), (0.26, 0.09, 0.09)], (0, 0, 0), saco)
        m.anillos([(-0.26, 0.195, 0.155), (-0.06, 0.2, 0.162), (0.1, 0.18, 0.15)], (0, 0, 0), LONA)
        for i in (-1, 0, 1):
            m.caja((0.09, 0.16, 0.05), (0.105 * i, -0.14, -0.165), VERDE_VIEJO, 0.012)
        # Cabeza agachada sobre la mira.
        with En(m, sitio(0, 0.3, -0.05, 0.12)):
            m.anillos([(-0.06, 0.07, 0.075), (0.02, 0.075, 0.09), (0.1, 0.088, 0.108), (0.18, 0.08, 0.1), (0.23, 0.04, 0.05)], (0, 0, 0), CAPOTE_OSCURO)
            m.caja((0.11, 0.035, 0.02), (0, 0.115, -0.1), PIELES[cabeza % len(PIELES)], 0.006)
            if cabeza % 2:
                m.anillos([(0.1, 0.122, 0.142), (0.15, 0.128, 0.15), (0.22, 0.108, 0.128), (0.265, 0.05, 0.06)], (0, 0, 0.012), TELA)
                m.anillos([(0.125, 0.131, 0.153), (0.155, 0.132, 0.154)], (0, 0, 0.012), BANDO)
            else:
                m.anillos([(0.13, 0.095, 0.115), (0.19, 0.095, 0.115), (0.245, 0.05, 0.06)], (0, 0, 0.004), CAPOTE)
                m.anillos([(0.13, 0.099, 0.119), (0.165, 0.1, 0.12)], (0, 0, 0.004), BANDO)


# --- Camioneta: de rancho, pintada a brocha, con jaula y costales ---

def cabina_de_camioneta(m):
    """Cofre, cabina y bajos: lo que comparten la artillada y la del antiaéreo."""
    m.caja((0.9, 0.16, 4.1), (0, 0.5, 0.1), BAJOS, 0.02)
    m.perfil([(-2.1, 0.56), (-2.17, 0.74), (-2.12, 0.99), (-1.98, 1.07), (-0.9, 1.13), (0.44, 1.14), (0.44, 0.54)], -0.82, 0.82, TELA, 'x', 0.035)
    # El cofre es de otra y nadie lo pintó; la tapa cierra mal.
    with En(m, sitio(0.0, 1.115, -1.46, 0.055, 0.015, 0.01)):
        m.caja((1.42, 0.05, 1.08), (0, 0, 0), OXIDO, 0.02)
        for lado in (-1, 1):
            m.caja((0.06, 0.03, 0.9), (0.42 * lado, 0.03, 0), OXIDO, 0.01)
    # Cabina con marcos: el techo y los postes por separado, para que se vea hueca.
    m.perfil([(-0.92, 1.12), (-0.42, 1.68), (-0.36, 1.68), (-0.84, 1.12)], -0.74, 0.74, TELA_OSCURA, 'x', 0.0)
    m.caja((1.44, 0.07, 0.78), (0, 1.71, -0.03), TELA, 0.03)
    m.caja((1.46, 0.56, 0.06), (0, 1.4, 0.38), TELA_OSCURA, 0.015)
    m.caja((1.0, 0.3, 0.02), (0, 1.46, 0.42), VIDRIO, 0.006)
    m.caja((1.32, 0.52, 1.0), (0, 1.36, -0.14), color("121110"), 0.02)
    for x in (-0.33, 0.33):
        with En(m, sitio(x, 1.41, -0.69, 0.725)):
            m.caja((0.6, 0.5, 0.02), (0, 0, 0), VIDRIO, 0.006)
    with En(m, sitio(0.33, 1.46, -0.665, 0.725)):
        # Lámina con rendija donde iba medio parabrisas.
        m.caja((0.62, 0.42, 0.02), (0, 0.02, 0.012), OXIDO, 0.006)
        m.caja((0.36, 0.055, 0.012), (0, 0.04, 0.028), color("0f0e0d"))
    for lado in (-1, 1):
        for z0, z1 in ((-0.38, -0.86), (0.4, 0.42)):
            m.tubo((0.72 * lado, 1.69, z0), (0.755 * lado, 1.12, z1), 0.034, 0.038, TELA, 6)
        m.caja((0.02, 0.4, 0.62), (0.742 * lado, 1.4, 0.03), VIDRIO, 0.006)
        # Puerta: una de otro color.
        m.caja((0.03, 0.5, 0.92), (0.845 * lado, 0.84, -0.2), VERDE_VIEJO if lado > 0 else TELA_OSCURA, 0.014)
        with En(m, placa(0.862 * lado, 0.9, -0.2, math.pi / 2 * lado)):
            brochazo(m, 0.72, 0.09, BANDO, 3 + lado)
            with En(m, mover(0, -0.15, 0)):
                brochazo(m, 0.62, 0.09, BANDO, 6 + lado)
        m.caja((0.03, 0.03, 0.12), (0.872 * lado, 1.05, 0.14), METAL)
        guardabarros(m, 0.82 * lado, -1.35, 0.4, 0.2, TELA_OSCURA)
        guardabarros(m, 0.82 * lado, 1.3, 0.4, 0.2, TELA_OSCURA, mella=lado > 0)
        faro(m, 0.6 * lado, 0.9, -2.12, 0.105, FARO, roto=lado > 0)
        m.caja((0.2, 0.04, 1.5), (0.86 * lado, 0.44, -0.02), METAL, 0.012)
        m.caja((0.1, 0.18, 0.04), (0.78 * lado, 0.86, 2.18), ROJO)
        m.tubo((0.8 * lado, 1.16, -0.78), (1.0 * lado, 1.28, -0.82), 0.012, 0.012, METAL, 6)
        m.caja((0.05, 0.2, 0.12), (1.02 * lado, 1.3, -0.82), METAL, 0.015)
    m.caja((0.92, 0.26, 0.04), (0, 0.88, -2.14), color("171513"), 0.01)
    for i in range(5):
        m.caja((0.9, 0.016, 0.02), (0, 0.78 + 0.05 * i, -2.17), METAL)
    # Tumbaburros con cables y malacate.
    for y in (0.56, 0.8, 1.04):
        m.tubo((-0.62, y, -2.32), (0.62, y, -2.32), 0.032, 0.032, METAL, 8)
    for x in (-0.6, -0.2, 0.2, 0.6):
        m.tubo((x, 0.46, -2.16), (x, 1.07, -2.33), 0.03, 0.03, METAL, 8)
    m.tubo((-0.22, 0.62, -2.26), (0.22, 0.62, -2.26), 0.075, 0.075, OXIDO, 10)
    m.tubo((0.74, 0.4, 1.9), (0.8, 0.42, 2.26), 0.032, 0.036, OXIDO, 8)


def camioneta():
    m = nueva(2.0)
    cabina_de_camioneta(m)
    # Caja de atrás con placas atornilladas por fuera y costales por dentro.
    m.caja((1.56, 0.05, 1.72), (0, 0.72, 1.3), MADERA_OSCURA)
    for i in range(6):
        m.caja((0.24, 0.014, 1.7), (-0.64 + 0.256 * i, 0.752, 1.3), tono(MADERA_OSCURA, 1.15 if i % 2 else 0.9))
    for lado in (-1, 1):
        m.caja((0.05, 0.46, 1.74), (0.8 * lado, 0.88, 1.3), TELA, 0.012)
        for i in range(3):
            with En(m, placa(0.835 * lado, 0.97 + 0.04 * (i % 2), 0.72 + 0.57 * i, math.pi / 2 * lado)):
                m.caja((0.53, 0.5, 0.022), (0, 0, 0.012), [OXIDO, METAL, OXIDO_CLARO][(i + (lado > 0)) % 3], 0.006, girar(z=0.04 * ((i % 3) - 1)))
        costales(m, 0.72 * lado, 1.1, 0.72, 4, 0.4, semilla=5 * lado)
    m.caja((1.62, 0.42, 0.05), (0, 0.86, 2.17), TELA_OSCURA, 0.012)
    with En(m, placa(0, 0.9, 2.2, 0.0)):
        parche(m, 0.5, 0.26, OXIDO)
        with En(m, mover(0.52, 0, 0)):
            brochazo(m, 0.36, 0.3, BANDO, 4)
    m.caja((1.6, 0.1, 0.1), (0, 0.56, 2.26), METAL, 0.02)
    # Jaula: postes desde la caja, techo de varilla sobre la cabina y red.
    for x, z in ((-0.76, 0.5), (0.76, 0.5), (-0.62, -0.42), (0.62, -0.42)):
        m.tubo((x, 1.1 if z > 0 else 1.7, z), (x * 1.05, 2.08, z), 0.024, 0.024, METAL, 7)
    for z in (-0.46, 0.5):
        m.tubo((-0.8, 2.08, z), (0.8, 2.08, z), 0.024, 0.024, OXIDO, 7)
    for x in (-0.8, 0.8):
        m.tubo((x, 2.08, -0.46), (x, 2.08, 0.5), 0.024, 0.024, OXIDO, 7)
    with En(m, mover(0, 2.09, 0.02)):
        malla_soldada(m, 1.58, 0.94, 0.135, METAL, 0.011, 0.1, 4)
        with En(m, mover(0, 0.045, 0)):
            red(m, 1.75, 1.05, 0.5, 0.12, 0.02, 21)
    flecos(m, (-0.8, 2.08, -0.46), (0.8, 2.08, -0.46), 0.2, 14, semilla=2)
    for lado in (-1, 1):
        flecos(m, (0.8 * lado, 2.08, -0.46), (0.8 * lado, 2.08, 0.5), 0.26, 9, semilla=3 + lado)
    for x in (-0.3, 0.3):
        m.tubo((x, 1.78, -0.4), (x, 1.78, -0.48), 0.07, 0.085, METAL, 10)
        m.tubo((x, 1.78, -0.478), (x, 1.78, -0.49), 0.074, 0.072, FARO, 10)
    # Lo que se lleva: bidones, cobija y llanta amarrada al costado.
    for i in range(2):
        with En(m, sitio(-0.52 + 0.2 * i, 0.76, 0.58, 0, math.pi / 2)):
            bidon(m, [VERDE_VIEJO, OXIDO][i])
    with En(m, sitio(0.3, 0.86, 2.0, 0, 0.05)):
        bulto(m, 0.7, 0.1, CAPOTE, 5)
    antena(m, 0.7, 1.7, 0.3, 1.5, 0.12)
    return m


def ametralladora():
    """Pedestal de tubo, mampara de lámina recortada y quien la maneja, encogido."""
    m = nueva(1.6)
    m.tubo((0, -0.18, -0.05), (0, -0.13, -0.05), 0.22, 0.2, OXIDO, 12)
    m.tubo((0, -0.14, -0.05), (0, 0.88, -0.05), 0.055, 0.045, METAL, 10)
    for i in range(3):
        a = i * math.tau / 3
        m.tubo((0, 0.3, -0.05), (0.27 * math.cos(a), -0.16, -0.05 + 0.27 * math.sin(a)), 0.02, 0.02, OXIDO, 6)
    with En(m, mover(0, 1.0, 0.08)):
        ametralladora_pesada(m)
    for lado in (-1, 1):
        # Escudo en dos hojas, con el corte a soplete.
        with En(m, placa(0.29 * lado, 0.98, -0.42, math.pi - 0.2 * lado, 0.12)):
            m.pieza([(x, y, z) for z in (-0.012, 0.012) for x, y in ((-0.24, -0.3), (0.24, -0.26), (0.25, 0.2), (0.1, 0.36), (-0.22, 0.32))],
                    [(4, 3, 2, 1, 0), (5, 6, 7, 8, 9)] + [(i, (i + 1) % 5, (i + 1) % 5 + 5, i + 5) for i in range(5)], OXIDO if lado > 0 else TELA_OSCURA)
            m.caja((0.16, 0.05, 0.014), (0, 0.18, 0.012), color("0f0e0d"))
            if lado < 0:
                with En(m, mover(0, -0.08, 0.014)):
                    brochazo(m, 0.36, 0.08, BANDO, 11)
        m.tubo((0.03 * lado, 0.94, -0.12), (0.26 * lado, 0.9, -0.4), 0.014, 0.014, METAL, 6)
    miliciano(m, 0, 0.93, 0.5)
    return m


def camioneta_de_plataforma():
    """La del antiaéreo: sin caja, con plataforma de tablas, gatos y vainas regadas."""
    m = nueva(2.0)
    cabina_de_camioneta(m)
    m.caja((1.78, 0.06, 1.84), (0, 0.74, 1.3), OXIDO, 0.01)
    for i in range(7):
        m.caja((0.24, 0.02, 1.86 - 0.05 * (i % 3)), (-0.76 + 0.253 * i, 0.782, 1.3), tono(MADERA_OSCURA, 0.85 + 0.2 * (i % 3)))
    for lado in (-1, 1):
        # Gatos para que no brinque al tirar.
        m.caja((0.1, 0.08, 0.3), (0.92 * lado, 0.7, 2.0), METAL, 0.012)
        m.tubo((1.02 * lado, 0.78, 2.0), (1.06 * lado, 0.12, 2.04), 0.035, 0.03, METAL, 8)
        m.torno([(0.0, 0.12), (0.03, 0.12)], (1.06 * lado, 0.06, 2.04), OXIDO, 'y', 10)
        costales(m, 0.8 * lado, 0.79, 0.62, 4, 0.42, pisos=2, semilla=9 * lado)
        # Cajas de cintas.
        with En(m, sitio(0.66 * lado, 0.79, 0.52)):
            caja_estiba(m, (0.3, 0.22, 0.2), VERDE_VIEJO)
    azar = random.Random(5)
    for i in range(26):
        x, z = azar.uniform(-0.55, 0.55), azar.uniform(0.6, 2.1)
        with En(m, sitio(x, 0.805, z, 0, azar.uniform(0, 3.1))):
            m.caja((0.022, 0.022, 0.11), (0, 0, 0), LATON)
    m.caja((1.7, 0.14, 0.05), (0, 0.74, 2.24), OXIDO, 0.01)
    with En(m, placa(0, 0.74, 2.265, 0.0)):
        brochazo(m, 1.2, 0.08, BANDO, 14)
    with En(m, sitio(0.0, 1.82, -0.02, 0, math.pi / 2)):
        bulto(m, 0.7, 0.1, LONA, 5)
    with En(m, mover(0, 1.76, -0.02)):
        red(m, 1.6, 0.9, 0.35, 0.12, 0.0, 24)
    antena(m, -0.7, 1.7, 0.3, 1.5, 0.12)
    return m


def doble_canon():
    """Dos tubos largos con apagafuego en una cuna de cremallera, y quien los maneja sentado entre cajas de cintas."""
    m = nueva(1.8)
    m.torno([(-0.16, 0.36), (-0.1, 0.34), (-0.06, 0.24)], (0, 0, 0), METAL, 'y', 18)
    for i in range(3):
        a = i * math.tau / 3 + 0.5
        m.caja((0.1, 0.05, 0.62), (math.sin(a) * 0.34, -0.12, math.cos(a) * 0.34), OXIDO, 0.012, girar(y=a))
    m.tubo((0, -0.1, 0), (0, 0.4, 0), 0.13, 0.11, METAL, 12)
    m.caja((0.7, 0.06, 0.98), (0, 0.36, 0.18), TELA_OSCURA, 0.02)
    for lado in (-1, 1):
        # Costado de la cuna, con ventana y arco dentado.
        m.perfil([(-0.34, 0.38), (0.34, 0.38), (0.2, 0.9), (-0.08, 1.0), (-0.2, 0.86)], 0.3 * lado, 0.325 * lado, TELA, 'x', 0.006)
        m.torno([(-0.012, 0.13), (0.012, 0.13)], (0.335 * lado, 0.74, 0.0), METAL, lados=14)
        with En(m, sitio(0.15 * lado, 0.88, 0.0, 0.36)):
            m.caja((0.14, 0.18, 0.78), (0, 0, 0.1), METAL, 0.02)
            m.caja((0.1, 0.06, 0.5), (0, 0.11, 0.12), tono(METAL, 1.3), 0.012)
            m.tubo((0, 0, -0.28), (0, 0, -0.72), 0.058, 0.052, METAL, 12)
            for i in range(6):
                m.tubo((0, 0, -0.34 - 0.06 * i), (0, 0, -0.355 - 0.06 * i), 0.066, 0.066, METAL, 10)
            m.tubo((0, 0, -0.7), (0, 0, -1.68), 0.028, 0.024, METAL, 10)
            m.tubo((0, 0, -1.64), (0, 0, -1.9), 0.032, 0.066, METAL, 12)
            m.tubo((0, 0, -1.895), (0, 0, -1.905), 0.05, 0.05, color("0c0b0a"), 10)
        # Tolvas con su cinta que baja a la caja.
        m.caja((0.24, 0.3, 0.42), (0.5 * lado, 0.7, 0.12), VERDE_VIEJO, 0.018)
        for i in range(5):
            m.caja((0.045, 0.045, 0.15), ((0.37 - 0.035 * i) * lado, 0.9 - 0.02 * abs(i - 2), 0.08), LATON, 0, girar(z=0.3 * i * lado))
        with En(m, placa(0.625 * lado, 0.72, 0.12, math.pi / 2 * lado)):
            brochazo(m, 0.34, 0.07, BANDO, 17 + lado)
        m.torno([(-0.014, 0.1), (0.014, 0.1)], (0.42 * lado, 0.6, 0.42), OXIDO, lados=12)
        m.tubo((0.42 * lado, 0.68, 0.42), (0.5 * lado, 0.68, 0.42), 0.014, 0.014, METAL, 6)
    m.caja((0.42, 0.05, 0.36), (0, 0.44, 0.66), OXIDO, 0.015)
    m.caja((0.38, 0.4, 0.04), (0, 0.66, 0.88), OXIDO, 0.015)
    miliciano(m, 0, 0.93, 0.68, True, 1)
    # Mira de telaraña.
    for r in (0.11, 0.055):
        for i in range(12):
            a0, a1 = i * math.tau / 12, (i + 1) * math.tau / 12
            m.tubo((math.cos(a0) * r, 1.16 + math.sin(a0) * r, -0.14), (math.cos(a1) * r, 1.16 + math.sin(a1) * r, -0.14), 0.006, 0.006, METAL, 4)
    m.tubo((0, 0.92, -0.14), (0, 1.27, -0.14), 0.007, 0.007, METAL, 4)
    return m


# --- Camiones de trompa ---

def trompa(m, ancho=0.86):
    """Cofre redondo, salpicaderas y cabina chica: camión militar de hace cincuenta años. Mide de z -2.7 a -0.95."""
    m.tramos([(-2.64, [(-0.4, 0.74), (0.4, 0.74), (0.43, 1.2), (0.36, 1.42), (0.16, 1.5), (-0.16, 1.5), (-0.36, 1.42), (-0.43, 1.2)]),
              (-1.68, [(-0.48, 0.74), (0.48, 0.74), (0.52, 1.24), (0.46, 1.5), (0.22, 1.6), (-0.22, 1.6), (-0.46, 1.5), (-0.52, 1.24)])], TELA, 0.0)
    # Cabina hueca: respaldo, techo, postes y medio parabrisas tapado con lámina.
    m.caja((ancho * 2, 0.86, 0.8), (0, 1.14, -1.36), TELA, 0.03)
    m.caja((ancho * 1.86, 0.62, 0.62), (0, 1.86, -1.33), color("121110"), 0.02)
    m.caja((ancho * 1.98, 0.09, 0.82), (0, 2.2, -1.35), TELA, 0.035)
    m.caja((ancho * 1.98, 0.7, 0.05), (0, 1.86, -0.96), TELA_OSCURA, 0.012)
    for x in (-0.4, 0.4):
        with En(m, sitio(x, 1.86, -1.71, 0.12)):
            m.caja((0.7, 0.46, 0.02), (0, 0, 0), VIDRIO, 0.012)
            for dx in (-0.36, 0.36):
                m.caja((0.045, 0.54, 0.045), (dx, 0, 0), TELA_OSCURA, 0.01)
            m.caja((0.76, 0.045, 0.045), (0, 0.25, 0), TELA_OSCURA, 0.01)
            m.caja((0.76, 0.045, 0.045), (0, -0.25, 0), TELA_OSCURA, 0.01)
            if x > 0:
                m.caja((0.66, 0.4, 0.016), (0.0, 0.01, -0.02), OXIDO, 0.005, girar(z=0.03))
                m.caja((0.4, 0.06, 0.01), (0.0, 0.05, -0.032), color("0f0e0d"))
    m.caja((0.76, 0.6, 0.04), (0, 1.06, -2.665), TELA_OSCURA, 0.02)
    for i in range(8):
        m.caja((0.035, 0.5, 0.03), (-0.28 + 0.08 * i, 1.06, -2.69), color("171513") if i % 2 else METAL)
    for lado in (-1, 1):
        # Salpicadera de una pieza que cae hacia el estribo.
        contorno = [(-2.62, 0.76), (-2.58, 1.02), (-2.4, 1.18), (-2.1, 1.22), (-1.84, 1.14), (-1.62, 0.9), (-1.46, 0.7)]
        for (z0, y0), (z1, y1) in zip(contorno, contorno[1:]):
            largo = math.hypot(z1 - z0, y1 - y0) + 0.03
            giro = girar(x=-math.atan2(y1 - y0, z1 - z0))
            m.caja((0.46, 0.035, largo), (0.68 * lado, (y0 + y1) / 2, (z0 + z1) / 2), TELA_OSCURA, 0.008, giro)
            m.caja((0.025, 0.08, largo), (0.91 * lado, (y0 + y1) / 2 - 0.02, (z0 + z1) / 2), TELA_OSCURA, 0.006, giro)
        faro(m, 0.6 * lado, 1.3, -2.46, 0.12, FARO, roto=lado > 0)
        # Costado del cofre con sus respiraderos.
        for i in range(5):
            m.caja((0.02, 0.2, 0.045), (0.5 * lado, 1.2, -2.4 + 0.14 * i), color("171513"), 0, girar(x=0.2))
        m.caja((0.02, 0.4, 0.5), ((ancho + 0.004) * lado, 1.84, -1.36), VIDRIO, 0.008)
        m.caja((0.025, 0.62, 0.62), ((ancho + 0.008) * lado, 1.2, -1.34), TELA_OSCURA if lado < 0 else VERDE_VIEJO, 0.012)
        with En(m, placa((ancho + 0.024) * lado, 1.3, -1.34, math.pi / 2 * lado)):
            brochazo(m, 0.52, 0.08, BANDO, 12 + lado)
            with En(m, mover(0, -0.13, 0)):
                brochazo(m, 0.46, 0.08, BANDO, 15 + lado)
        m.caja((0.32, 0.04, 0.72), (0.82 * lado, 0.64, -1.24), METAL, 0.01)
        m.tubo(((ancho + 0.02) * lado, 1.95, -1.66), ((ancho + 0.24) * lado, 1.98, -1.72), 0.012, 0.012, METAL, 6)
        m.caja((0.035, 0.28, 0.15), ((ancho + 0.26) * lado, 1.9, -1.72), METAL, 0.015)
    m.caja((1.9, 0.16, 0.1), (0, 0.72, -2.8), METAL, 0.025)
    for x in (-0.5, 0.5):
        m.caja((0.07, 0.1, 0.16), (x, 0.7, -2.88), OXIDO, 0.02)
    m.tubo((0.66, 0.9, -0.86), (0.66, 2.5, -0.86), 0.055, 0.055, OXIDO, 10)
    m.tubo((0.66, 1.2, -0.86), (0.66, 2.1, -0.86), 0.08, 0.08, METAL, 10)
    m.tubo((0.66, 2.48, -0.86), (0.66, 2.62, -0.78), 0.058, 0.055, OXIDO, 10)
    # Techito contra drones sobre la cabina, con red.
    for x in (-0.74, 0.74):
        for z in (-1.72, -0.98):
            m.tubo((x, 2.2, z), (x, 2.5, z), 0.018, 0.018, METAL, 6)
    with En(m, mover(0, 2.51, -1.35)):
        malla_soldada(m, 1.6, 0.9, 0.15, METAL, 0.012, 0.1, 8)
        with En(m, mover(0, 0.04, 0)):
            red(m, 1.75, 1.0, 0.55, 0.12, 0.02, 27)
    flecos(m, (-0.8, 2.5, -1.8), (0.8, 2.5, -1.8), 0.2, 14, semilla=6)


def camion():
    m = nueva(2.5)
    m.marco = Matrix.Scale(ESCALA_CAMION, 4)
    for lado in (-1, 1):
        m.caja((0.12, 0.2, 5.3), (0.36 * lado, 0.72, 0.15), BAJOS)
        for z in (0.76, 1.85):
            guardabarros(m, 0.98 * lado, z, 0.5, 0.28, GOMA)
        m.caja((0.16, 0.1, 0.05), (0.8 * lado, 0.86, 2.88), ROJO)
        # Redilas de tabla, unas quebradas y con hueco.
        for i, alto in enumerate((1.4, 1.6, 1.8, 2.0)):
            corta = 2.5 if (i, lado) == (2, 1) else 3.62
            m.caja((0.035, 0.15, corta), (1.05 * lado, alto, 0.98 - (3.62 - corta) / 2), tono(MADERA, [0.9, 0.72, 1.0, 0.62][i]), 0.006, girar(x=0.006 * (i - 1)))
        for z in (-0.78, 0.1, 0.98, 1.86, 2.74):
            m.caja((0.06, 0.94, 0.07), (1.085 * lado, 1.62, z), METAL)
        with En(m, placa(1.08 * lado, 1.6, 2.3, math.pi / 2 * lado)):
            brochazo(m, 0.62, 0.12, BANDO, 21 + lado)
        with En(m, sitio(0.92 * lado, 0.8, -0.44)):
            caja_estiba(m, (0.3, 0.32, 0.56), TELA_OSCURA)
    m.tubo((-0.72, 0.68, 0.0), (-0.72, 0.68, 0.36), 0.2, 0.2, METAL, 12)
    trompa(m, 0.9)
    m.caja((2.16, 0.1, 3.75), (0, 1.22, 0.98), OXIDO, 0.012)
    for i in range(7):
        m.caja((0.27, 0.02, 3.7), (-0.93 + 0.31 * i, 1.28, 0.98), tono(MADERA_OSCURA, 1.15 if i % 2 else 0.9))
    m.caja((2.0, 0.1, 0.12), (0, 0.76, 2.88), METAL, 0.02)
    for i, alto in enumerate((1.4, 1.6, 1.8, 2.0)):
        for z in (2.8, -0.84):
            m.caja((2.05, 0.15, 0.035), (0, alto, z), tono(MADERA, [0.7, 0.95, 0.65, 0.85][i]), 0.006)
    with En(m, placa(0, 1.62, 2.83, 0.0)):
        parche(m, 0.7, 0.34, OXIDO)
        with En(m, mover(-0.72, 0, 0)):
            brochazo(m, 0.4, 0.36, BANDO, 25)
    # Arcos de la lona, que ya casi no tiene lona.
    for z in (-0.78, 0.4, 1.58, 2.74):
        for lado in (-1, 1):
            m.tubo((1.05 * lado, 2.08, z), (0.86 * lado, 2.62, z), 0.02, 0.02, METAL, 6)
        m.tubo((-0.86, 2.62, z), (0.86, 2.62, z), 0.02, 0.02, METAL, 6)
    for i, (z0, z1) in enumerate(((-0.8, -0.32), (-0.3, 0.06))):
        m.pieza([(x, y - abs(x) * 0.02 - 0.05 * i, z) for z in (z0, z1) for x, y in ((-1.06, 1.96 + 0.2 * i), (-0.88, 2.64), (0.0, 2.66), (0.88, 2.64), (1.06, 2.0 + 0.3 * i), (0.9, 2.61), (0.0, 2.63), (-0.9, 2.61))],
                [(7, 6, 5, 4, 3, 2, 1, 0), (8, 9, 10, 11, 12, 13, 14, 15)] + [(k, (k + 1) % 8, (k + 1) % 8 + 8, k + 8) for k in range(8)], [LONA, LONA_CLARA][i])
    with En(m, sitio(0, 0.78, 2.98, 0, math.pi / 2)):
        llanta(m, 0.34, 0.2)
    return m


# --- Obús: un cañón de museo encadenado a la plataforma ---

ALZA = math.radians(38)
LARGO = 3.3


def obus():
    m = nueva(2.4)
    guardado = m.marco
    m.marco = Matrix.Scale(ESCALA_CAMION, 4)
    trompa(m, 0.88)
    m.marco = guardado
    for lado in (-1, 1):
        m.caja((0.12, 0.2, 4.6), (0.34 * lado, 0.66, 0.05), BAJOS)
        for z in (0.75, 1.7):
            guardabarros(m, 0.88 * lado, z, 0.44, 0.24, GOMA)
        with En(m, sitio(0.8 * lado, 0.68, -0.4)):
            caja_estiba(m, (0.34, 0.36, 0.62), MADERA if lado > 0 else VERDE_VIEJO)
        # Espolones que se clavan antes de tirar.
        m.tubo((0.55 * lado, 0.86, 2.18), (0.92 * lado, 0.14, 2.5), 0.055, 0.05, METAL, 8)
        m.caja((0.4, 0.05, 0.36), (0.94 * lado, 0.1, 2.52), OXIDO, 0.012, girar(x=0.1))
        m.caja((0.14, 0.1, 0.05), (0.7 * lado, 0.8, 2.28), ROJO)
        with En(m, placa(0.905 * lado, 1.06, 1.2, math.pi / 2 * lado)):
            brochazo(m, 1.3, 0.09, BANDO, 31 + lado)
        costales(m, 0.76 * lado, 1.14, 0.02, 3, 0.4, semilla=12 * lado)
    m.caja((1.8, 0.09, 3.1), (0, 1.07, 0.72), OXIDO, 0.012)
    for i in range(6):
        m.caja((0.27, 0.02, 3.05), (-0.74 + 0.296 * i, 1.125, 0.72), tono(MADERA_OSCURA, 1.15 if i % 2 else 0.9))
    m.caja((1.72, 0.16, 0.12), (0, 0.74, 2.3), METAL, 0.02)
    for i in range(6):
        # Granadas paradas entre costales, unas sin pintar.
        x = -0.42 + i * 0.17
        m.tubo((x, 1.12, -0.6), (x, 1.46, -0.6), 0.064, 0.064, OXIDO if i % 2 else VERDE_VIEJO, 10)
        m.tubo((x, 1.3, -0.6), (x, 1.33, -0.6), 0.067, 0.067, LATON, 10)
        m.tubo((x, 1.46, -0.6), (x, 1.66, -0.6), 0.064, 0.012, LATON if i % 3 == 0 else METAL, 10)
    # Vainas ya usadas y cadenas que amarran el cañón.
    for x, z, g in ((0.62, 2.0, 0.4), (0.44, 2.1, 0.9), (-0.6, 2.06, 0.2), (-0.36, 2.12, 1.3)):
        with En(m, sitio(x, 1.2, z, 0, g)):
            m.tubo((0, 0, -0.17), (0, 0, 0.17), 0.066, 0.066, LATON, 10)
            m.tubo((0, 0, 0.165), (0, 0, 0.175), 0.056, 0.056, color("171513"), 10)
    cable(m, [(-0.82, 1.14, 0.7), (-0.5, 1.3, 0.96), (-0.3, 1.3, 1.1)], 0.02, METAL)
    cable(m, [(0.82, 1.14, 0.7), (0.5, 1.3, 0.96), (0.3, 1.3, 1.1)], 0.02, METAL)
    return m


def canon_viejo():
    """El obús entero, con sus ruedas y su escudo partido, sobre un plato que gira."""
    m = nueva(2.0)
    m.torno([(-0.03, 0.62), (0.04, 0.6), (0.06, 0.5)], (0, 0, 0), METAL, 'y', 20)
    for lado in (-1, 1):
        x = 0.62 * lado
        with En(m, mover(x, 0.42, 0.12)):
            llanta(m, 0.38, 0.17, OXIDO, 14)
        m.perfil([(-0.12, 0.34), (0.5, 0.34), (0.44, 0.7), (0.2, 0.82), (0.0, 0.7)], 0.22 * lado, 0.27 * lado, TELA, 'x', 0.01)
        m.torno([(-0.02, 0.17), (0.02, 0.17)], (0.3 * lado, 0.62, 0.3), METAL, lados=16)
        # Escudo en dos hojas, con mella y agujeros.
        with En(m, placa(0.0, 0.0, -0.3, math.pi)):
            m.pieza([(-px * lado, py, pz) for pz in (-0.012, 0.012) for px, py in ((0.17, 0.3), (0.86, 0.34), (0.9, 0.82), (0.74, 0.9), (0.62, 1.14), (0.17, 1.06))],
                    [(5, 4, 3, 2, 1, 0) if lado < 0 else (0, 1, 2, 3, 4, 5), (6, 7, 8, 9, 10, 11)] + [(i, (i + 1) % 6, (i + 1) % 6 + 6, i + 6) for i in range(6)], TELA if lado > 0 else TELA_OSCURA)
            with En(m, mover(-0.54 * lado, 0.68, 0.014)):
                brochazo(m, 0.46, 0.09, BANDO, 35 + lado)
                with En(m, mover(0, -0.16, 0)):
                    brochazo(m, 0.4, 0.09, BANDO, 38 + lado)
            for px, py in ((0.36, 0.46), (0.72, 0.52)):
                m.tubo((-px * lado, py, 0.008), (-px * lado, py, 0.018), 0.022, 0.02, color("0c0b0a"), 7)
        m.tubo((0.2 * lado, 0.3, 0.3), (0.36 * lado, 0.1, 1.05), 0.055, 0.05, TELA_OSCURA, 8)
    m.tubo((-0.62, 0.42, 0.12), (0.62, 0.42, 0.12), 0.05, 0.05, METAL, 10)
    guardado = m.marco
    m.marco = mover(0, 0.62, 0.3) @ girar(x=ALZA)
    m.caja((0.32, 0.34, 0.46), (0, 0, 0.12), METAL, 0.03)
    m.caja((0.1, 0.08, 0.16), (0.2, 0.06, 0.3), PULIDO, 0.015)
    m.caja((0.27, 0.12, 1.5), (0, -0.17, -0.6), OXIDO, 0.02)
    for x in (-0.09, 0.09):
        m.tubo((x, 0.18, 0.1), (x, 0.18, -1.05), 0.062, 0.062, TELA_OSCURA, 12)
        m.tubo((x, 0.18, -1.04), (x, 0.18, -1.07), 0.068, 0.068, METAL, 12)
    m.tubo((0, 0, -0.1), (0, 0, -1.1), 0.13, 0.12, TELA, 14)
    m.tubo((0, 0, -1.06), (0, 0, -LARGO + 0.3), 0.098, 0.076, TELA_OSCURA, 14)
    for z in (-2.3, -2.44):
        m.tubo((0, 0, z), (0, 0, z - 0.075), 0.092, 0.092, BANDO, 12)
    # Freno de boca con sus ventanas.
    m.torno([(0.0, 0.082), (-0.03, 0.125), (-0.12, 0.13), (-0.14, 0.1), (-0.17, 0.1), (-0.19, 0.13), (-0.28, 0.125), (-0.3, 0.1)], (0, 0, -LARGO + 0.3), METAL, 'z', 14)
    m.tubo((0, 0, -LARGO + 0.004), (0, 0, -LARGO - 0.004), 0.066, 0.066, color("0c0b0a"), 12)
    for z in (-1.62, -1.9):
        m.torno([(0.0, 0.108), (-0.02, 0.12), (-0.1, 0.112), (-0.12, 0.102)], (0, 0, z), MANTA, 'z', 9)
    with En(m, mover(0, 0.12, -1.5)):
        red(m, 0.42, 1.2, 0.4, 0.12, -0.03, 33)
    m.marco = guardado
    # Mira y volante.
    m.caja((0.1, 0.22, 0.12), (-0.42, 0.98, 0.16), METAL, 0.015)
    m.torno([(-0.012, 0.13), (0.012, 0.13)], (-0.36, 0.72, 0.42), METAL, lados=14)
    miliciano(m, -0.52, 0.92, 0.7, True, 1)
    return m


def boca_obus():
    return (0, 0.62 + math.sin(ALZA) * LARGO, 0.3 - math.cos(ALZA) * LARGO)


# --- Blindado: ocho ruedas, casco de lancha y rejas soldadas ---

TORRETA_BLINDADO = (0, 1.5, -0.42)
EJES_BLINDADO = (-1.62, -0.72, 0.5, 1.4)


def corte(bajo, medio, alto, y0, y1, y2):
    return [(-bajo, y0), (bajo, y0), (medio, y1), (alto, y2), (-alto, y2), (-medio, y1)]


def blindado():
    m = nueva(2.2)
    # Quilla: proa larga en cuña, panza parada y popa recortada.
    m.tramos([(-2.42, corte(0.42, 0.6, 0.5, 0.84, 0.95, 1.02)), (-1.5, corte(0.66, 0.92, 0.72, 0.5, 1.0, 1.36)), (-1.0, corte(0.68, 0.98, 0.76, 0.44, 1.02, 1.5)),
              (1.3, corte(0.68, 0.98, 0.78, 0.44, 1.02, 1.52)), (2.16, corte(0.58, 0.86, 0.66, 0.66, 1.0, 1.32))], TELA, 0.02)
    for lado in (-1, 1):
        for i, z in enumerate(EJES_BLINDADO):
            guardabarros(m, 0.98 * lado, z, 0.42, 0.34, TELA_OSCURA, mella=(i + lado) % 4 == 1)
        # Panel entre los pares de ruedas con la puertita que ya nadie usa.
        m.caja((0.03, 0.5, 0.34), (1.0 * lado, 0.78, -0.11), TELA_OSCURA, 0.01)
        with En(m, placa(1.02 * lado, 0.8, -0.11, math.pi / 2 * lado)):
            brochazo(m, 0.3, 0.3, BANDO, 4 + lado)
        # Rejas contra cohetes en dos tramos; a la derecha, una doblada de un golpe.
        with En(m, placa(1.24 * lado, 1.2, -0.95, math.pi / 2 * lado)):
            reja(m, 1.5, 0.62, 7, 4, None, METAL, 0.2)
        with En(m, placa(1.24 * lado, 1.2, 0.72, math.pi / 2 * lado)):
            reja(m, 1.72, 0.62, 7, 4, 0.25 if lado > 0 else None, METAL, 0.2)
        # Lo que traen amarrado entre la reja y el casco.
        with En(m, sitio(1.06 * lado, 1.2, 0.62, 0, math.pi / 2)):
            bulto(m, 1.0, 0.1, LONA if lado > 0 else CAPOTE, 5 + lado)
        faro(m, 0.46 * lado, 1.16, -2.08, 0.095, FARO, roto=lado > 0)
        m.caja((0.36, 0.17, 0.03), (0.3 * lado, 1.41, -1.22), VIDRIO, 0.01, girar(x=0.9))
        with En(m, sitio(0.3 * lado, 1.5, -1.12, 0.35)):
            m.caja((0.42, 0.02, 0.24), (0, 0, 0), OXIDO if lado > 0 else TELA_OSCURA, 0.006)
        # Escapes largos a los lados del motor.
        m.tubo((0.86 * lado, 1.42, 1.1), (0.86 * lado, 1.42, 2.0), 0.06, 0.06, OXIDO, 10)
        m.tubo((0.86 * lado, 1.42, 1.98), (0.95 * lado, 1.5, 2.2), 0.055, 0.06, OXIDO, 10)
        for z in (1.2, 1.55, 1.9):
            m.tubo((0.86 * lado, 1.42, z), (0.86 * lado, 1.42, z + 0.03), 0.068, 0.068, METAL, 10)
        m.caja((0.1, 0.08, 0.04), (0.66 * lado, 1.14, 2.14), ROJO)
        costales(m, 0.62 * lado, 1.5, 0.18, 2, 0.42, semilla=3 * lado)
    # Rompeolas levantado con costales detrás, y la llanta de repuesto.
    with En(m, sitio(0, 1.2, -1.86, 0.62)):
        m.caja((1.2, 0.42, 0.025), (0, 0.12, 0), TELA_OSCURA, 0.008)
        with En(m, placa(0, 0.14, -0.015, math.pi)):
            brochazo(m, 0.86, 0.1, BANDO, 9)
    with En(m, sitio(0.0, 1.66, 1.42, 0, 0, math.pi / 2)):
        llanta(m, 0.4, 0.26)
    for x in (-0.34, 0.34):
        with En(m, sitio(x, 1.53, 1.0, -0.02)):
            rejilla(m, 0.52, 0.34, 5)
    escotilla(m, -0.36, 1.5, 0.5, 0.2, abierta=-1.4)
    escotilla(m, 0.36, 1.5, 0.5, 0.2)
    for x in (-0.42, -0.18, 0.18, 0.42):
        periscopio(m, x, 1.46, -1.02, 0, VIDRIO)
    # Popa: cuerda, pala, tronco y bidones en una canastilla de varilla.
    tronco(m, (-0.96, 0.9, 2.3), (0.9, 0.92, 2.32), 0.095)
    for i, x in enumerate((-0.42, -0.2, 0.32)):
        with En(m, sitio(x, 1.28, 2.06, -0.32, math.pi / 2)):
            bidon(m, [VERDE_VIEJO, VERDE_VIEJO, OXIDO][i])
    m.caja((1.3, 0.03, 0.03), (0, 1.62, 2.16), METAL)
    cable(m, [(-0.5, 1.0, -2.36), (-0.86, 1.06, -1.9), (-0.98, 1.12, -1.3), (-1.0, 1.12, 0.2), (-0.97, 1.12, 1.5)])
    with En(m, mover(-0.05, 1.62, 0.95)):
        red(m, 1.7, 1.1, 0.35, 0.13, 0.02, 12)
    antena(m, -0.6, 1.5, 1.1, 1.9, 0.1)
    return m


def torreta_blindado():
    """Cono chico con el cañón delgado, su jaulita y placas de donde fuera."""
    m = nueva(1.8)
    m.tubo((0, -0.03, 0), (0, 0.05, 0), 0.62, 0.62, METAL, 20)
    m.anillos([(0.04, 0.6, 0.62), (0.14, 0.6, 0.62), (0.4, 0.42, 0.45), (0.46, 0.32, 0.36), (0.48, 0.1, 0.12)], (0, 0, 0), TELA)
    m.caja((0.34, 0.27, 0.3), (0, 0.26, -0.52), TELA_OSCURA, 0.04)
    m.tubo((0, 0.27, -0.64), (0, 0.27, -1.0), 0.07, 0.055, METAL, 12)
    m.tubo((0, 0.27, -0.96), (0, 0.27, -1.9), 0.034, 0.03, METAL, 10)
    for z in (-1.2, -1.32):
        m.tubo((0, 0.27, z), (0, 0.27, z - 0.06), 0.042, 0.042, BANDO, 10)
    m.tubo((0, 0.27, -1.84), (0, 0.27, -2.06), 0.046, 0.058, METAL, 10)
    m.tubo((0.15, 0.24, -0.6), (0.15, 0.24, -1.02), 0.02, 0.02, METAL, 8)
    escotilla(m, 0.0, 0.47, 0.1, 0.2)
    m.caja((0.14, 0.16, 0.16), (-0.26, 0.5, -0.18), METAL, 0.015)
    m.caja((0.09, 0.08, 0.012), (-0.26, 0.51, -0.265), VIDRIO)
    for lado in (-1, 1):
        with En(m, placa(0.52 * lado, 0.26, -0.14, math.pi / 2 * lado + 0.35 * lado, 0.55)):
            ladrillos(m, 3, 1, (0.2, 0.2), (0.18, 0.2, 0.07), ((2, 0),) if lado > 0 else (), semilla=40 + lado)
        for i in range(3):
            m.tubo((0.5 * lado, 0.2, 0.16 + 0.12 * i), (0.64 * lado, 0.32, 0.12 + 0.12 * i), 0.036, 0.036, METAL, 7)
        for z in (-0.52, 0.6):
            m.tubo((0.44 * lado, 0.12, z * 0.8), (0.62 * lado, 1.0, z), 0.018, 0.018, OXIDO, 6)
        m.tubo((0.62 * lado, 1.0, -0.62), (0.62 * lado, 1.0, 0.76), 0.02, 0.02, OXIDO, 6)
    for z in (-0.62, 0.76):
        m.tubo((-0.62, 1.0, z), (0.62, 1.0, z), 0.02, 0.02, OXIDO, 6)
    with En(m, mover(0, 1.01, 0.07)):
        malla_soldada(m, 1.24, 1.38, 0.138, METAL, 0.012, 0.12, 6)
        with En(m, sitio(0.1, 0.03, 0.28, 0.03, 0.1)):
            lamina(m, 0.9, 0.66, (0, 0, 0), OXIDO, None, 8)
        with En(m, mover(0, 0.05, 0)):
            red(m, 1.4, 1.5, 0.45, 0.13, 0.02, 15)
    for (x0, z0), (x1, z1), n in (((-0.62, -0.62), (-0.62, 0.76), 14), ((0.62, -0.62), (0.62, 0.76), 14), ((-0.62, 0.76), (0.62, 0.76), 12)):
        flecos(m, (x0, 1.0, z0), (x1, 1.0, z1), 0.3, n, semilla=n + int(x0 * 10))
    with En(m, sitio(-0.24, 0.3, 0.6, 0, 0.1)):
        bulto(m, 0.7, 0.09, CAPOTE, 8)
    return m


# --- Transporte: cajón bajo de orugas con una caseta de lámina encima ---

TORRETA_TRANSPORTE = (0.42, 1.36, -0.98)
RUEDA_TRANSPORTE = 0.31


def transporte():
    m = nueva(2.3)
    vuelta = contorno_oruga((2.0, 0.5, 0.25), (-1.98, 0.52, 0.25), (-1.52, 1.58), 0.03, 3)
    for lado in (-1, 1):
        banda(m, 1.0 * lado, 0.36, vuelta, 0.15)
        dentada(m, 1.0 * lado, 0.52, -1.98, 0.25, 0.34, 10)
        m.torno([(-0.14, 0.17), (-0.12, 0.22), (0.12, 0.22), (0.14, 0.17)], (1.0 * lado, 0.5, 2.0), METAL, lados=14)
        # Hule colgado de lo que era banda de mina: tapa media oruga.
        for i in range(8):
            if (i, lado) in ((3, 1), (6, -1)):
                continue
            m.caja((0.02, 0.34 + 0.07 * ((i * 5) % 3), 0.42), (1.21 * lado, 0.74 - 0.035 * ((i * 5) % 3), -1.62 + i * 0.46), GOMA, 0.006, girar(z=0.07 * lado, y=0.05 * ((i % 3) - 1)))
        m.caja((0.44, 0.022, 4.1), (1.02 * lado, 0.94, 0.02), TELA_OSCURA, 0.006, girar(z=-0.02 * lado))
        faro(m, 0.68 * lado, 0.98, -2.0, 0.085, FARO, roto=lado < 0)
        m.caja((0.1, 0.08, 0.04), (0.78 * lado, 1.2, 2.12), ROJO)
    # Casco: trompa chata inclinada y caja derecha.
    m.perfil([(-2.2, 0.62), (-2.16, 0.86), (-1.42, 1.34), (2.02, 1.34), (2.12, 1.2), (2.12, 0.5), (-1.85, 0.36)], -0.82, 0.82, TELA, 'x', 0.02)
    with En(m, placa(0.0, 1.1, -1.79, math.pi, 1.0)):
        for x in (-0.36, 0.36):
            with En(m, mover(x, 0.1, 0)):
                m.caja((0.4, 0.2, 0.03), (0, 0, 0.0), VIDRIO, 0.008)
                m.caja((0.5, 0.05, 0.1), (0, 0.14, 0.04), OXIDO, 0.006)
        with En(m, mover(0, -0.22, 0.0)):
            brochazo(m, 1.2, 0.11, BANDO, 2)
    with En(m, placa(0, 0.68, -2.19, math.pi)):
        for x in (-0.46, 0.0, 0.46):
            with En(m, mover(x, 0, 0)):
                eslabones(m, 2, 0.38, 0.14)
    m.caja((0.5, 0.05, 0.56), (-0.42, 1.36, -0.98), TELA_OSCURA, 0.012)
    escotilla(m, -0.42, 1.37, -0.98, 0.2, abierta=1.9)
    # Caseta soldada: costados inclinados, cada lámina de otro lado, con troneras.
    m.tramos([(-0.62, corte(0.86, 0.96, 0.78, 1.3, 1.62, 2.02)), (1.98, corte(0.86, 0.96, 0.78, 1.3, 1.62, 2.02))], TELA_OSCURA, 0.015)
    tintes = [OXIDO, TELA, VERDE_VIEJO, TELA_CLARA, OXIDO_CLARO]
    for lado in (-1, 1):
        inclina = 0.42
        for i in range(4):
            with En(m, placa(0.885 * lado, 1.8, -0.3 + i * 0.66, math.pi / 2 * lado, inclina)):
                m.caja((0.64, 0.42 + 0.04 * (i % 2), 0.02), (0, 0, 0.012), tintes[(i * 2 + (lado > 0)) % 5], 0.006, girar(z=0.03 * ((i % 3) - 1)))
                m.caja((0.2, 0.07, 0.012), (0, 0.04, 0.028), color("0f0e0d"))
                for dx in (-0.27, 0.27):
                    m.tubo((dx, -0.15, 0.02), (dx, -0.15, 0.036), 0.016, 0.014, METAL, 6)
        with En(m, placa(0.975 * lado, 1.47, 0.66, math.pi / 2 * lado, -0.3)):
            brochazo(m, 1.5, 0.1, BANDO, 6 + lado)
        with En(m, placa(1.12 * lado, 1.62, 0.7, math.pi / 2 * lado)):
            reja(m, 2.4, 0.66, 7, 5, -0.5 if lado < 0 else None, METAL, 0.18)
        m.tubo((0.9 * lado, 1.2, -0.72), (0.9 * lado, 2.2, -0.72), 0.045, 0.045, OXIDO, 9)
    # Puertas de bodega atrás, una entreabierta.
    for x, abre in ((-0.36, 0.0), (0.36, 0.42)):
        with En(m, sitio(x * 2, 1.28, 2.06, 0, -abre) @ mover(-x, 0, 0)):
            m.caja((0.68, 1.1, 0.04), (0, 0, 0), OXIDO if abre else TELA, 0.01)
            m.caja((0.24, 0.12, 0.012), (0, 0.3, 0.024), color("0f0e0d"))
            m.tubo((x * 0.7, -0.4, 0.04), (x * 0.7, 0.4, 0.04), 0.018, 0.018, METAL, 6)
    # Techo: costales al frente, tablas, bultos y la red.
    costales(m, -0.52, 2.02, -0.46, 4, 0.33, True, 1, 7)
    for i in range(3):
        m.caja((0.17, 0.035, 1.7), (-0.52 + 0.03 * i, 2.04 + 0.04 * i, 0.9), tono(MADERA, 0.8 + 0.12 * i), 0, girar(y=0.05 * i))
    with En(m, sitio(0.3, 2.12, 0.42, 0, 0.12)):
        bulto(m, 0.84, 0.11, CAPOTE, 2)
    with En(m, sitio(0.34, 2.02, 1.3)):
        caja_estiba(m, (0.5, 0.24, 0.36), MADERA)
    for i in range(2):
        with En(m, sitio(0.1 - 0.2 * i, 2.02, 1.74, 0, math.pi / 2)):
            bidon(m, [OXIDO, VERDE_VIEJO][i])
    with En(m, mover(0, 2.08, 0.75)):
        red(m, 1.5, 2.3, 0.3, 0.13, 0.03, 19)
    antena(m, -0.7, 2.0, 1.86, 1.5, 0.05)
    tronco(m, (-1.0, 0.74, 2.26), (0.96, 0.74, 2.28), 0.09)
    return m


def torreta_transporte():
    """Torretita con ametralladora y su mampara: asoma quien tira, encogido."""
    m = nueva(1.6)
    m.tubo((0, -0.03, 0), (0, 0.03, 0), 0.4, 0.4, METAL, 18)
    m.torno([(0.02, 0.38), (0.12, 0.37), (0.3, 0.28)], (0, 0, 0), TELA, 'y', 14)
    with En(m, placa(0, 0.44, -0.3, math.pi, 0.15)):
        for lado in (-1, 1):
            m.caja((0.28, 0.44, 0.025), (0.2 * lado, 0, 0), OXIDO if lado > 0 else TELA_OSCURA, 0.008, girar(z=0.04 * lado))
        with En(m, mover(0, 0.16, 0.014)):
            brochazo(m, 0.56, 0.07, BANDO, 8)
    for lado in (-1, 1):
        with En(m, placa(0.37 * lado, 0.4, -0.04, math.pi / 2 * lado, 0.1)):
            m.caja((0.46, 0.36, 0.02), (0, 0, 0), METAL if lado > 0 else OXIDO_CLARO, 0.006)
    with En(m, mover(0, 0.4, 0.08)):
        boca = ametralladora_pesada(m)
    miliciano(m, 0, 0.5, 0.42, cabeza=1)
    return m


# --- Tanque: casco bajo, cazuela con ladrillos y una jaula contra drones ---

TORRETA_TANQUE = (0, 1.2, -0.08)
RUEDA_TANQUE = 0.36


def tanque():
    m = nueva(2.4)
    vuelta = contorno_oruga((2.06, 0.58, 0.3), (-2.02, 0.56, 0.27), (-1.56, 1.6), 0.05, 4)
    for lado in (-1, 1):
        banda(m, 1.06 * lado, 0.42, vuelta)
        dentada(m, 1.06 * lado, 0.6, 2.06, 0.3, 0.4)
        m.torno([(-0.17, 0.2), (-0.15, 0.25), (0.15, 0.25), (0.17, 0.2)], (1.06 * lado, 0.58, -2.02), METAL, lados=16)
        for z in (-1.1, -0.36, 0.38, 1.12):
            rodillo(m, 1.0 * lado, 0.82, z, 0.07, 0.24)
        # Salpicadera torcida, con la tolva de adelante de hule.
        for i, z in enumerate((-1.62, -0.55, 0.52, 1.6)):
            m.caja((0.54, 0.022, 1.05), (1.07 * lado, 0.985 + 0.012 * (i % 2), z), TELA_OSCURA, 0.006, girar(z=(0.03 if i % 2 else -0.05) * lado, x=0.012 * (i - 1.5)))
        m.caja((0.5, 0.34, 0.03), (1.07 * lado, 0.82, -2.2), GOMA, 0.01, girar(x=0.22))
        m.caja((0.48, 0.3, 0.025), (1.07 * lado, 0.8, 2.22), GOMA, 0.01, girar(x=-0.25))
        # Faldones de hule con ladrillos: a un lado ya le volaron dos.
        faltan = ((2, 0), (2, 1), (4, 0)) if lado > 0 else ((0, 0), (5, 1))
        for i in range(6):
            if lado > 0 and i == 4:
                continue
            m.caja((0.022, 0.42 - 0.05 * (i % 2), 0.6), (1.325 * lado, 0.77 + 0.025 * (i % 2), -1.6 + 0.62 * i), GOMA, 0.008, girar(z=0.05 * lado * (i % 3 - 1), x=0.02 * (i % 3 - 1)))
        with En(m, placa(1.335 * lado, 0.83, -0.2, math.pi / 2 * lado)):
            ladrillos(m, 6, 2, (0.5, 0.2), (0.44, 0.17, 0.07), faltan, semilla=4 + lado)
        # Lo que va sobre la salpicadera.
        with En(m, mover(1.1 * lado, 1.0, -0.62)):
            caja_estiba(m, (0.38, 0.2, 0.74))
        if lado > 0:
            for i in range(2):
                with En(m, sitio(1.08, 1.0, 0.08 + 0.36 * i, 0, 0.1 * i - 0.05)):
                    bidon(m, [VERDE_VIEJO, OXIDO][i])
            with En(m, sitio(1.08, 1.12, 1.18, 0, math.pi / 2 + 0.06)):
                bulto(m, 0.86, 0.12, LONA, 6)
        else:
            tambo(m, (-1.09, 1.16, 0.0), (-1.09, 1.16, 0.82), 0.155, OXIDO_CLARO)
            with En(m, mover(-1.08, 1.0, 1.3)):
                caja_estiba(m, (0.32, 0.17, 0.52), MADERA)
        faro(m, 0.6 * lado, 1.08, -1.94, 0.09, FARO, roto=lado < 0)
        # Ganchos y cable de remolque.
        m.caja((0.07, 0.1, 0.14), (0.52 * lado, 0.7, -2.28), METAL, 0.02)
    cable(m, [(-0.62, 0.98, -1.96), (-0.8, 1.05, -1.5), (-0.79, 1.2, -0.9), (-0.8, 1.22, 0.3), (-0.72, 1.2, 1.2), (-0.62, 1.14, 1.9)])
    # Casco.
    m.caja((1.62, 0.5, 3.9), (0, 0.62, 0.0), BAJOS, 0.02)
    m.perfil([(-2.26, 0.66), (-2.2, 0.8), (-1.05, 1.17), (1.32, 1.18), (2.12, 1.06), (2.24, 0.62), (-1.9, 0.36)], -0.84, 0.84, TELA, 'x', 0.02)
    # La proa va forrada de ladrillos; abajo, oruga de repuesto.
    with En(m, placa(0, 1.0, -1.66, math.pi, 1.26)):
        ladrillos(m, 5, 4, (0.32, 0.245), (0.285, 0.21, 0.075), ((1, 2), (4, 0), (0, 3)), semilla=8)
    with En(m, placa(0, 0.56, -2.13, math.pi, -0.72)):
        for x in (-0.42, 0.42):
            with En(m, mover(x, 0.02, 0)):
                eslabones(m, 2, 0.4, 0.15)
    for lado in (-1, 1):
        m.caja((0.8, 0.1, 0.02), (0.37 * lado, 1.2, -1.02), OXIDO, 0.004, girar(y=0.3 * lado, x=0.3))
    escotilla(m, 0, 1.17, -0.98, 0.19)
    for x in (-0.18, 0.0, 0.18):
        periscopio(m, x, 1.16, -1.2 + abs(x) * 0.2, -x, VIDRIO)
    # Motor: respiraderos, escape a la izquierda y tambos atrás.
    for x in (-0.4, 0.4):
        with En(m, sitio(x, 1.17, 1.42, 0.03)):
            rejilla(m, 0.7, 0.5, 6)
    m.caja((0.1, 0.16, 0.42), (-1.34, 0.98, 1.66), METAL, 0.02)
    m.tubo((-1.36, 0.98, 1.84), (-1.42, 1.0, 1.98), 0.05, 0.055, color("171513"), 8)
    tronco(m, (-1.02, 0.84, 2.42), (0.98, 0.86, 2.4), 0.105)
    tambo(m, (-0.8, 1.2, 2.2), (-0.06, 1.2, 2.2), 0.19, VERDE_VIEJO)
    tambo(m, (0.08, 1.2, 2.18), (0.8, 1.2, 2.24), 0.19, OXIDO)
    for x in (-0.62, -0.24, 0.26, 0.62):
        m.caja((0.04, 0.05, 0.34), (x, 1.03, 2.14), METAL)
    return m


def jaula_de_torreta(m):
    """Techo de varilla con lámina, red rota y tiras de hule: ahí truena el dron y no en la escotilla."""
    alto = 1.12
    esquinas = [(-0.92, -0.98), (0.92, -0.98), (0.92, 1.16), (-0.92, 1.16)]
    for (x0, z0), (x1, z1) in zip(esquinas, esquinas[1:] + esquinas[:1]):
        m.tubo((x0, alto, z0), (x1, alto, z1), 0.026, 0.026, OXIDO, 6)
    for x, z, px, pz in ((-0.88, -0.92, -0.62, -0.5), (0.88, -0.92, 0.62, -0.5), (0.9, 0.12, 0.78, 0.1), (-0.9, 0.12, -0.78, 0.1), (0.86, 1.1, 0.6, 0.8), (-0.86, 1.1, -0.6, 0.8)):
        m.tubo((px, 0.3, pz), (x, alto, z), 0.022, 0.022, METAL, 6)
    with En(m, mover(0, alto + 0.012, 0.09)):
        malla_soldada(m, 1.84, 2.12, 0.153, METAL, 0.013, 0.1)
    # Láminas de donde cayeron: una vencida.
    with En(m, sitio(-0.4, alto + 0.05, -0.42, 0.02, 0.06, 0.015)):
        lamina(m, 1.0, 1.0, (0, 0, 0), LAMINA, None, 9)
        with En(m, sitio(0.05, 0.034, 0.05, -math.pi / 2, 0.0)):
            brochazo(m, 0.8, 0.13, BANDO, 3)
            with En(m, mover(0, 0.24, 0)):
                brochazo(m, 0.72, 0.13, BANDO, 5)
    with En(m, sitio(0.5, alto + 0.045, 0.62, 0.05, -0.08, -0.05)):
        lamina(m, 0.8, 0.86, (0, 0, 0), OXIDO, None, 7)
    with En(m, mover(0.02, alto + 0.075, 0.1)):
        red(m, 1.98, 2.3, 0.4, 0.13, 0.03, 9)
    for (x0, z0), (x1, z1), n, l in ((esquinas[0], esquinas[1], 13, 0.24), (esquinas[1], esquinas[2], 17, 0.4), (esquinas[2], esquinas[3], 14, 0.42), (esquinas[3], esquinas[0], 17, 0.38)):
        flecos(m, (x0, alto, z0), (x1, alto, z1), l, n, semilla=int(x0 * 10 + z0 * 100) % 97)


def torreta_tanque():
    m = nueva(2.0)
    m.tubo((0, -0.05, 0), (0, 0.05, 0), 0.8, 0.8, METAL, 22)
    # Cazuela de fundición: ancha abajo y redonda arriba.
    m.anillos([(0.02, 0.8, 0.86), (0.1, 0.9, 0.98), (0.25, 0.86, 0.95), (0.4, 0.68, 0.76), (0.49, 0.44, 0.5), (0.52, 0.16, 0.2)], (0, 0, 0.06), TELA)
    # Ladrillos en cuña alrededor del cañón.
    for lado in (-1, 1):
        for i, (a, faltan) in enumerate(((0.5, ()), (0.98, ((1, 1),) if lado > 0 else ()), (1.46, () if lado > 0 else ((0, 0), (0, 1))))):
            r = 0.93
            with En(m, placa(math.sin(a) * r * lado, 0.24, 0.06 - math.cos(a) * r * 1.05, math.pi - a * lado, 0.42)):
                ladrillos(m, 2, 2, (0.21, 0.17), (0.19, 0.15, 0.1), faltan, semilla=20 + i * 3 + lado)
        with En(m, placa(0.34 * lado, 0.47, -0.36, math.pi, 1.28)):
            ladrillos(m, 2, 2, (0.2, 0.19), (0.18, 0.165, 0.06), ((1, 0),) if lado > 0 else (), semilla=31 + lado)
        # Lanzahumos.
        for i in range(3):
            m.tubo((0.84 * lado, 0.3, 0.16 + 0.13 * i), (0.98 * lado, 0.42, 0.1 + 0.13 * i), 0.042, 0.042, METAL, 8)
            m.tubo((0.975 * lado, 0.416, 0.1 + 0.13 * i), (0.985 * lado, 0.424, 0.1 + 0.13 * i), 0.03, 0.03, color("171513"), 8)
    # Cúpula del jefe con su ametralladora y escotilla del cargador.
    m.torno([(0.0, 0.27), (0.1, 0.26), (0.13, 0.22)], (0.34, 0.45, 0.14), TELA_OSCURA, 'y', 16)
    escotilla(m, 0.34, 0.57, 0.14, 0.18)
    for a in (-0.8, 0.0, 0.8):
        periscopio(m, 0.34 - math.sin(a) * 0.25, 0.53, 0.14 - math.cos(a) * 0.25, a, VIDRIO)
    escotilla(m, -0.34, 0.47, 0.12, 0.2, abierta=2.4)
    m.tubo((0.34, 0.56, -0.12), (0.34, 0.74, -0.14), 0.03, 0.025, METAL, 8)
    with En(m, sitio(0.34, 0.8, 0.1, 0.1, -0.12)):
        ametralladora_pesada(m)
    # Reflector infrarrojo junto al cañón y mira.
    m.tubo((0.36, 0.42, -0.86), (0.36, 0.42, -1.0), 0.1, 0.13, METAL, 14)
    m.tubo((0.36, 0.42, -0.998), (0.36, 0.42, -1.01), 0.115, 0.115, color("2a1512"), 14)
    m.caja((0.2, 0.16, 0.24), (-0.36, 0.55, -0.28), METAL, 0.02)
    m.caja((0.13, 0.08, 0.012), (-0.36, 0.56, -0.405), VIDRIO)
    # Cañón: fuelle de lona, camisa térmica en tramos con cinchos, extractor y marcas de bando.
    m.torno([(0.0, 0.25), (-0.1, 0.22), (-0.16, 0.24), (-0.24, 0.17), (-0.3, 0.18), (-0.36, 0.125)], (0, 0.31, -0.86), CAPOTE_OSCURO, 'z', 12)
    z = -1.2
    for i, (largo, radio) in enumerate(((0.52, 0.098), (0.42, 0.092), (0.34, 0.128), (0.5, 0.086), (0.42, 0.08))):
        m.tubo((0, 0.31, z), (0, 0.31, z - largo), radio, radio * 0.97, TELA_OSCURA if i % 2 else TELA, 14)
        m.tubo((0, 0.31, z - largo + 0.02), (0, 0.31, z - largo - 0.02), radio * 1.08, radio * 1.08, METAL, 14)
        z -= largo
    for z in (-2.62, -2.76):
        m.tubo((0, 0.31, z), (0, 0.31, z - 0.075), 0.096, 0.096, BANDO, 14)
    m.tubo((0, 0.31, -3.38), (0, 0.31, -3.45), 0.09, 0.09, METAL, 14)
    m.tubo((0, 0.31, -3.449), (0, 0.31, -3.455), 0.06, 0.06, color("0c0b0a"), 12)
    m.torno([(0.0, 0.112), (0.02, 0.12), (0.1, 0.116), (0.12, 0.108)], (0, 0.31, -1.95), MANTA, 'z', 10)
    # Canasta de atrás: cajones, cobijas y tubo para vadear.
    for x in (-0.5, 0.0, 0.5):
        with En(m, sitio(x, 0.12, 1.04 - abs(x) * 0.22, 0, -x * 0.45)):
            caja_estiba(m, (0.46, 0.3, 0.3), [TELA_OSCURA, OXIDO, TELA_OSCURA][int(x * 2) + 1])
    with En(m, sitio(-0.08, 0.5, 1.04, 0, 0.05)):
        bulto(m, 0.98, 0.1, CAPOTE, 3)
    with En(m, sitio(0.3, 0.52, 0.86, 0, -0.1)):
        bulto(m, 0.6, 0.085, LONA_CLARA, 9)
    m.tubo((-0.95, 0.24, -0.05), (-0.9, 0.26, 0.95), 0.075, 0.075, METAL, 10)
    antena(m, -0.56, 0.4, 0.66, 1.9, 0.14)
    jaula_de_torreta(m)
    return m


def crear():
    for nombre, casco, torreta, lugar, boca, llanta, de_oruga, extra in (
            ("camioneta", camioneta, ametralladora, (0, 0.92, 0.95), (0, 1.0, -1.38), (0.4, 0.26), False, None),
            ("antiaereo", camioneta_de_plataforma, doble_canon, (0, 0.92, 0.95), (0, 1.55, -1.78), (0.4, 0.26), False, None),
            ("camion", camion, None, None, None, (0.43, 0.26), False, carga_de_redilas),
            ("obus", obus, canon_viejo, (0, 1.12, 1.2), boca_obus(), (0.42, 0.26), False, None),
            ("blindado", blindado, torreta_blindado, TORRETA_BLINDADO, (0, 0.27, -2.06), (0.42, 0.28), False, None),
            ("transporte", transporte, torreta_transporte, TORRETA_TRANSPORTE, (0, 0.4, -1.38), (RUEDA_TRANSPORTE, 0.3), True, None),
            ("tanque", tanque, torreta_tanque, TORRETA_TANQUE, (0, 0.31, -3.45), (RUEDA_TANQUE, 0.34), True, None)):
        if SOLO and nombre not in SOLO:
            continue
        limpiar()
        casco().objeto("casco")
        if torreta:
            nodo = torreta().objeto("torreta", lugar=lugar)
            marca("boca", boca, nodo)
        if extra:
            extra(nueva()).objeto("carga")
        rueda(*llanta, de_oruga).objeto("rueda")
        exportar("unidades/%s_interior.glb" % nombre, camuflaje=True)
