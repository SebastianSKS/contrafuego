"""Los vehículos de apoyo de los dos ejércitos: cohetes, misiles, taller móvil y ligeros para mover gente.

El Litoral los trae de fábrica; el Interior los armó con lo que encontró.
"""
import math
import random

from mathutils import Matrix

import ligeros
import vehiculos_interior as patio
from blindado import contorno
from comun import BANDO, TELA, TELA_CLARA, TELA_OSCURA, color, exportar, girar, limpiar, marca, mover, tono
from guerra import (PULIDO, VERDE_VIEJO, En, antena, bidon, brochazo, bulto, cable, caja_estiba, costales, eslabones, faro, flecos, franjas, franjas_de_techo,
                    guardabarros, llanta, malla_soldada, parche, placa, red, rejilla, sitio, tambo)
from ligeros import BAJOS, ESCALA_CAMION, FARO, LONA, METAL, NEGRO, RIN, ROJO, VERDE, VERDES, VIDRIO

OXIDO = patio.OXIDO
LAMINA = patio.LAMINA
MADERA = patio.MADERA
AMBAR = color("a8772c")
OJIVA = color("8f7a3c")
GAS = color("6f3328")
OXIGENO = color("3d5a52")
HOYO = color("0d0d0c")


# --- Cohetes ---

ALZA = math.radians(33)


def tubos(m, columnas, filas, paso, radio, largo, tinte, vacios=(), parejos=True, semilla=1):
    """Tubos de lanzamiento a lo largo de z, centrados. Por la boca asoma la punta de cada cohete."""
    azar = random.Random(semilla)
    for i in range(columnas):
        for k in range(filas):
            x, y = (i - (columnas - 1) / 2) * paso, (k - (filas - 1) / 2) * paso
            suyo = largo if parejos else largo * azar.uniform(0.86, 1.04)
            tono_suyo = tinte if parejos else [tinte, METAL, OXIDO, tono(tinte, 0.8)][azar.randrange(4)]
            m.tubo((x, y, largo / 2), (x, y, largo / 2 - suyo), radio, radio, tono_suyo, 10)
            boca = largo / 2 - suyo
            m.tubo((x, y, boca - 0.004), (x, y, boca - 0.006), radio * 0.86, radio * 0.86, HOYO, 10)
            m.tubo((x, y, largo / 2 + 0.004), (x, y, largo / 2 + 0.006), radio * 0.86, radio * 0.86, HOYO, 10)
            if (i, k) not in vacios:
                m.tubo((x, y, boca - 0.006), (x, y, boca - 0.1), radio * 0.72, radio * 0.16, OJIVA, 8)


def cohetes():
    m = ligeros.nueva(2.5)
    m.marco = Matrix.Scale(ESCALA_CAMION, 4)
    ligeros.cabina_de_camion(m)
    m.caja((2.1, 0.14, 3.7), (0, 1.17, 1.0), TELA_OSCURA, 0.02)
    # Placa que protege la cabina del fogonazo.
    m.caja((1.9, 1.0, 0.07), (0, 1.72, -0.78), TELA, 0.02)
    for x in (-0.6, 0.0, 0.6):
        m.caja((0.08, 0.96, 0.06), (x, 1.72, -0.72), TELA_OSCURA, 0.01)
    for lado in (-1, 1):
        for z in (0.76, 1.85):
            guardabarros(m, 0.96 * lado, z, 0.52, 0.3)
        with En(m, sitio(0.96 * lado, 1.24, -0.42)):
            caja_estiba(m, (0.3, 0.36, 0.5), TELA)
        # Gatos que baja para no brincar.
        m.caja((0.16, 0.5, 0.16), (1.06 * lado, 1.0, 2.62), METAL, 0.02)
        m.tubo((1.06 * lado, 0.8, 2.62), (1.06 * lado, 0.12, 2.62), 0.055, 0.05, PULIDO, 10)
        m.torno([(0.0, 0.2), (0.06, 0.18)], (1.06 * lado, 0.06, 2.62), METAL, 'y', 12)
        with En(m, placa(1.055 * lado, 1.17, 1.2, math.pi / 2 * lado)):
            franjas(m, 0.7, 0.13)
    antena(m, -0.8, 2.35, -1.1, 1.4, 0.1, trapo=False)
    return m


def lanzador():
    m = ligeros.nueva(2.0)
    m.torno([(-0.02, 0.62), (0.08, 0.6), (0.14, 0.5)], (0, 0, 0), METAL, 'y', 22)
    for lado in (-1, 1):
        m.perfil([(-0.3, 0.1), (0.5, 0.1), (0.42, 0.74), (0.16, 0.8)], 0.5 * lado - 0.05, 0.5 * lado + 0.05, TELA_OSCURA, 'x', 0.02)
        m.tubo((0.3 * lado, 0.12, -0.5), (0.3 * lado, 0.72, -0.72), 0.05, 0.05, METAL, 10)
        m.tubo((0.3 * lado, 0.4, -0.6), (0.3 * lado, 0.76, -0.74), 0.034, 0.034, PULIDO, 10)
    with En(m, sitio(0, 0.98, 0.1, ALZA)):
        # Caja con marcos, abierta en las dos puntas.
        for lado in (-1, 1):
            m.caja((0.045, 0.72, 2.2), (0.72 * lado, 0, 0), TELA, 0.012)
            with En(m, placa(0.745 * lado, 0.0, 0.2, math.pi / 2 * lado)):
                franjas(m, 0.8, 0.22)
            for z in (-0.9, -0.3, 0.3, 0.9):
                m.caja((0.05, 0.76, 0.07), (0.755 * lado, 0, z), TELA_OSCURA, 0.01)
        for y in (-0.36, 0.36):
            m.caja((1.48, 0.045, 2.2), (0, y, 0), TELA_CLARA if y > 0 else TELA_OSCURA, 0.012)
            for z in (-1.08, 1.08):
                m.caja((1.54, 0.08, 0.07), (0, y, z), METAL, 0.01)
        for z in (-0.6, 0.0, 0.6):
            m.caja((1.5, 0.05, 0.08), (0, 0.39, z), TELA_OSCURA, 0.01)
        tubos(m, 6, 3, 0.225, 0.098, 2.3, METAL, ((5, 2), (0, 0)))
        with En(m, mover(0, 0.42, 0.36)):
            red(m, 1.3, 1.1, 0.32, 0.12, 0.0, 61, VERDES)
    return m


def cohetes_interior():
    m = patio.nueva(2.5)
    m.marco = Matrix.Scale(ESCALA_CAMION, 4)
    for lado in (-1, 1):
        m.caja((0.12, 0.2, 5.3), (0.36 * lado, 0.72, 0.15), patio.BAJOS)
        for z in (0.76, 1.85):
            guardabarros(m, 0.98 * lado, z, 0.5, 0.28, patio.GOMA, mella=lado > 0)
        m.caja((0.14, 0.1, 0.05), (0.8 * lado, 0.86, 2.88), patio.ROJO)
        with En(m, sitio(0.9 * lado, 0.8, -0.44)):
            caja_estiba(m, (0.3, 0.32, 0.56), TELA_OSCURA)
        # Gatos de camión, uno calzado con tablas.
        m.tubo((0.98 * lado, 1.15, 2.6), (1.1 * lado, 0.2 if lado > 0 else 0.1, 2.66), 0.05, 0.05, METAL, 8)
        m.caja((0.3, 0.05, 0.3), (1.1 * lado, 0.17 if lado > 0 else 0.07, 2.66), METAL, 0.01)
    m.caja((0.4, 0.13, 0.36), (1.1, 0.07, 2.66), MADERA, 0.01)
    patio.trompa(m, 0.9)
    m.caja((2.1, 0.1, 3.75), (0, 1.22, 0.98), OXIDO, 0.012)
    for i in range(7):
        m.caja((0.27, 0.02, 3.7 - 0.08 * (i % 3)), (-0.93 + 0.31 * i, 1.28, 0.98), tono(patio.MADERA_OSCURA, 1.15 if i % 2 else 0.9))
    # Lámina y costales entre los tubos y la cabina.
    patio.lamina(m, 1.86, 1.0, (0, 1.78, -0.8), LAMINA, girar(x=math.pi / 2), 11)
    costales(m, 0, 1.3, -0.56, 5, 0.38, a_lo_ancho=True, pisos=2, semilla=31)
    # Cohetes en sus cajas, una abierta.
    for i, z in enumerate((2.36, 2.62)):
        with En(m, sitio(0.0, 1.3, z, 0, math.pi / 2)):
            m.caja((0.22, 0.2, 1.5), (0, 0.1, 0), MADERA, 0.01)
            for dz in (-0.5, 0.5):
                m.caja((0.24, 0.22, 0.05), (0, 0.1, dz), tono(MADERA, 0.7))
            if i:
                m.tubo((0, 0.24, 0.6), (0, 0.24, -0.4), 0.07, 0.07, VERDE_VIEJO, 10)
                m.tubo((0, 0.24, -0.4), (0, 0.24, -0.66), 0.07, 0.012, OJIVA, 10)
    with En(m, placa(0, 1.18, 2.865, 0.0)):
        brochazo(m, 1.3, 0.1, BANDO, 33)
    antena(m, -0.8, 2.2, -1.0, 1.7, 0.14)
    return m


def lanzador_de_patio():
    m = patio.nueva(2.0)
    m.torno([(-0.02, 0.58), (0.07, 0.56), (0.1, 0.5)], (0, 0, 0), OXIDO, 'y', 16)
    # Vigas de fierro soldadas en cruz; cada lado de una medida.
    for lado in (-1, 1):
        m.caja((0.09, 0.09, 1.3), (0.44 * lado, 0.14, 0.05), OXIDO, 0.01)
        m.tubo((0.44 * lado, 0.14, 0.62), (0.5 * lado, 0.56, 0.7), 0.045, 0.045, METAL, 6)
        m.tubo((0.44 * lado, 0.14, -0.55), (0.5 * lado, 1.2, -0.62), 0.045, 0.045, METAL, 6)
        m.tubo((0.44 * lado, 0.16, 0.6), (0.5 * lado, 1.14, -0.56), 0.026, 0.026, OXIDO, 6)
    m.tubo((-0.5, 0.72, -0.58), (0.5, 0.76, -0.58), 0.03, 0.03, METAL, 6)
    with En(m, sitio(0, 1.0, 0.06, ALZA)):
        with En(m, mover(0, 0.0, 0)):
            tubos(m, 7, 2, 0.235, 0.1, 2.5, VERDE_VIEJO, ((1, 1), (4, 0), (6, 1)), parejos=False, semilla=9)
        for z in (-0.85, 0.0, 0.85):
            for y in (-0.235, 0.0, 0.235):
                m.caja((1.72, 0.03, 0.06), (0, y, z), [OXIDO, METAL][int(y == 0.0)], 0.005)
            for lado in (-1, 1):
                m.caja((0.04, 0.52, 0.06), (0.85 * lado, 0, z), OXIDO, 0.005)
        # Alambres del encendido: van a dar a la cabina.
        for i in range(7):
            x = (i - 3) * 0.235
            m.tubo((x, 0.12, 1.24), (x * 0.6, -0.1, 1.38), 0.008, 0.008, [ROJO, NEGRO][i % 2], 4)
        with En(m, placa(0.875, 0.0, 0.42, math.pi / 2)):
            parche(m, 0.6, 0.34, LAMINA)
            brochazo(m, 0.5, 0.2, BANDO, 35)
        with En(m, mover(0, 0.27, -0.2)):
            red(m, 1.7, 1.3, 0.35, 0.12, 0.02, 62)
    with En(m, sitio(-0.78, 0.0, 0.5, 0, 0.4)):
        bidon(m, OXIDO)
    return m


def boca_de_cohetes(alto, medio):
    return (0, alto + math.sin(ALZA) * medio, 0.1 - math.cos(ALZA) * medio)


# --- Misiles ---

def portamisiles():
    m = ligeros.nueva(2.0)
    ligeros.todoterreno(m, plataforma=True)
    franjas_de_techo(m, 0, 1.785, -0.12, 0.62, 0.28)
    m.caja((1.7, 0.18, 1.76), (0, 0.9, 1.3), TELA_OSCURA, 0.025)
    for lado in (-1, 1):
        m.caja((0.1, 0.34, 1.7), (0.84 * lado, 1.02, 1.3), TELA, 0.02)
        for i in range(4):
            m.caja((0.03, 0.3, 0.05), (0.9 * lado, 1.02, 0.62 + 0.45 * i), TELA_OSCURA, 0.006)
        m.caja((0.1, 0.16, 0.04), (0.66 * lado, 0.82, 2.2), ROJO, 0.01)
        # Misiles de repuesto en sus tubos, a los costados.
        m.tubo((0.62 * lado, 1.1, 0.56), (0.62 * lado, 1.1, 2.06), 0.09, 0.09, VERDE, 12)
        for z in (0.58, 1.3, 2.02):
            m.tubo((0.62 * lado, 1.1, z), (0.62 * lado, 1.1, z + 0.05), 0.105, 0.105, METAL, 12)
    m.caja((1.66, 0.3, 0.06), (0, 1.0, 2.16), TELA_CLARA, 0.015)
    antena(m, -0.7, 1.7, 0.3, 1.5, 0.08, trapo=False)
    return m


def lanzamisiles():
    m = ligeros.nueva(1.8)
    m.torno([(-0.03, 0.42), (0.06, 0.4), (0.1, 0.3)], (0, 0, 0), METAL, 'y', 18)
    m.perfil([(-0.24, 0.08), (0.3, 0.08), (0.2, 0.86), (-0.14, 0.86)], -0.15, 0.15, TELA_OSCURA, 'x', 0.03)
    m.caja((1.06, 0.12, 0.24), (0, 0.9, 0.02), METAL, 0.02)
    # Mira: caja con dos vidrios, uno grande y uno chico.
    m.caja((0.3, 0.32, 0.36), (0, 1.12, -0.04), TELA, 0.04)
    m.caja((0.13, 0.14, 0.014), (-0.05, 1.14, -0.226), VIDRIO)
    m.caja((0.07, 0.07, 0.014), (0.09, 1.18, -0.226), color("5a2a22"))
    m.caja((0.34, 0.03, 0.16), (0, 1.3, -0.18), TELA_OSCURA, 0.008)
    for lado in (-1, 1):
        # Dos tubos por lado con su tapa.
        for k in range(2):
            x, y = 0.52 * lado, 0.82 + 0.27 * k
            m.tubo((x, y, 0.66), (x, y, -0.74), 0.115, 0.115, VERDE if k else TELA_CLARA, 14)
            for z in (0.62, 0.0, -0.62):
                m.tubo((x, y, z), (x, y, z - 0.06), 0.13, 0.13, METAL, 14)
            m.tubo((x, y, -0.742), (x, y, -0.76), 0.098, 0.09, OJIVA if k else HOYO, 14)
            m.tubo((x, y, 0.662), (x, y, 0.68), 0.098, 0.09, HOYO, 14)
        m.caja((0.05, 0.6, 0.5), (0.38 * lado, 0.95, 0.0), METAL, 0.012)
        with En(m, placa(0.645 * lado, 1.09, 0.32, math.pi / 2 * lado)):
            franjas(m, 0.3, 0.09)
    return m


def sin_retroceso():
    """La camioneta del Interior con un cañón de tubo sobre la caja."""
    m = patio.nueva(2.0)
    patio.cabina_de_camioneta(m)
    m.caja((1.56, 0.05, 1.72), (0, 0.72, 1.3), patio.MADERA_OSCURA)
    for lado in (-1, 1):
        m.caja((0.05, 0.36, 1.74), (0.8 * lado, 0.86, 1.3), TELA, 0.012)
        with En(m, placa(0.832 * lado, 0.88, 1.1, math.pi / 2 * lado)):
            brochazo(m, 0.8, 0.12, BANDO, 40 + lado)
        costales(m, 0.7 * lado, 0.76, 0.66, 3, 0.4, semilla=40 + 3 * lado)
        m.caja((0.1, 0.18, 0.04), (0.78 * lado, 0.86, 2.18), ROJO)
    m.caja((1.62, 0.3, 0.05), (0, 0.82, 2.17), OXIDO, 0.012, girar(x=0.5))
    # Granadas del cañón paradas junto a la cabina, y sus vainas agujereadas en el piso.
    for i in range(5):
        x = -0.52 + 0.17 * i
        m.tubo((x, 0.75, 0.56), (x, 1.12, 0.56), 0.058, 0.058, patio.LATON, 10)
        m.tubo((x, 1.12, 0.56), (x, 1.42, 0.56), 0.058, 0.01, [VERDE_VIEJO, OJIVA][i % 2], 10)
    azar = random.Random(12)
    for i in range(6):
        with En(m, sitio(azar.uniform(-0.5, 0.5), 0.8, azar.uniform(1.6, 2.05), 0, azar.uniform(0, 3.1))):
            m.tubo((0, 0, 0), (0, 0, 0.36), 0.055, 0.055, tono(patio.LATON, 0.75), 8)
    with En(m, sitio(0.0, 1.82, -0.02, 0, math.pi / 2)):
        bulto(m, 0.8, 0.1, LONA, 15)
    with En(m, mover(0, 1.76, -0.02)):
        red(m, 1.6, 0.9, 0.45, 0.12, 0.0, 63)
    flecos(m, (-0.8, 1.76, -0.46), (0.8, 1.76, -0.46), 0.18, 12, semilla=14)
    antena(m, 0.7, 1.7, 0.3, 1.6, 0.14)
    return m


def canon_de_tubo():
    m = patio.nueva(1.8)
    m.torno([(-0.02, 0.3), (0.05, 0.28)], (0, 0, 0), OXIDO, 'y', 12)
    for a in (0.0, 2.1, 4.2):
        m.tubo((math.sin(a) * 0.3, 0.02, math.cos(a) * 0.3), (0, 0.62, 0), 0.034, 0.034, METAL, 8)
    m.tubo((0, 0.5, 0), (0, 0.86, 0), 0.07, 0.06, METAL, 12)
    m.caja((0.2, 0.12, 0.3), (0, 0.88, 0), OXIDO, 0.02)
    # El tubo: liso adelante, recámara llena de agujeros y tobera de campana.
    m.torno([(-1.75, 0.07), (-1.72, 0.082), (-1.6, 0.078), (-0.1, 0.082), (-0.06, 0.1), (0.1, 0.13), (0.72, 0.135), (0.8, 0.09), (0.86, 0.075), (1.06, 0.15), (1.07, 0.13)],
            (0, 1.0, 0), VERDE_VIEJO, 'z', 16)
    m.tubo((0, 1.0, -1.752), (0, 1.0, -1.758), 0.056, 0.056, HOYO, 12)
    for i in range(4):
        for k in range(8):
            a = k * math.tau / 8 + (i % 2) * 0.39
            m.caja((0.03, 0.03, 0.05), (math.sin(a) * 0.128, 1.0 + math.cos(a) * 0.128, 0.2 + 0.13 * i), HOYO)
    for z in (-1.2, -0.7):
        m.tubo((0, 1.0, z), (0, 1.0, z - 0.05), 0.095, 0.095, METAL, 12)
    m.caja((0.06, 0.16, 0.1), (-0.14, 1.12, -0.05), METAL, 0.01)
    m.tubo((-0.16, 1.22, -0.18), (-0.16, 1.22, 0.1), 0.03, 0.03, METAL, 8)
    # Media puerta de otra camioneta como escudo.
    m.caja((0.52, 0.62, 0.03), (-0.42, 1.0, -0.42), LAMINA, 0.012, girar(y=0.12, x=-0.1))
    m.caja((0.4, 0.62, 0.03), (0.36, 0.98, -0.42), OXIDO, 0.012, girar(y=-0.15, x=-0.1))
    with En(m, placa(-0.42, 1.02, -0.45, math.pi - 0.12)):
        brochazo(m, 0.34, 0.12, BANDO, 44)
    patio.miliciano(m, -0.42, 0.92, 0.36, cabeza=3)
    return m


# --- Taller móvil ---

def recuperador():
    """El Litoral: casco de ocho ruedas con hoja al frente, grúa y todo su herramental en cajones."""
    m = ligeros.nueva(2.2)
    m.tramos([(-1.75, contorno(0.55, 0.75, 0.7, 0.62, 0.8, 0.95)), (-1.3, contorno(0.72, 0.8, 0.78, 0.38, 0.8, 1.0)),
              (1.95, contorno(0.72, 0.8, 0.78, 0.38, 0.8, 1.0))], BAJOS)
    m.tramos([(-2.1, contorno(0.7, 0.9, 0.82, 0.8, 0.94, 1.1)), (-1.5, contorno(0.96, 1.2, 1.0, 0.86, 1.1, 1.62)), (-1.1, contorno(1.0, 1.22, 1.02, 0.86, 1.14, 1.9)),
              (-0.1, contorno(1.0, 1.22, 1.02, 0.86, 1.14, 1.92)), (0.02, contorno(1.0, 1.22, 1.1, 0.86, 1.12, 1.32)), (2.0, contorno(1.0, 1.22, 1.1, 0.86, 1.12, 1.3))], TELA, 0.02)
    for lado in (-1, 1):
        m.caja((0.72, 0.26, 0.05), (0.42 * lado, 1.7, -1.31), VIDRIO, 0.012, girar(x=-0.95))
        m.caja((0.05, 0.24, 0.5), (1.085 * lado, 1.66, -0.6), VIDRIO, 0.01, girar(z=0.24 * lado))
        m.caja((0.36, 0.05, 3.7), (1.06 * lado, 0.94, 0.05), TELA_OSCURA, 0.015)
        for z in (-1.42, -0.47, 0.48, 1.43):
            guardabarros(m, 1.03 * lado, z, 0.44, 0.3, TELA_OSCURA)
        # Cajones de herramienta a los dos lados de la plataforma.
        for i in range(3):
            with En(m, mover(0.92 * lado, 1.32, 0.42 + 0.62 * i)):
                caja_estiba(m, (0.38, 0.36 if i != 1 else 0.26, 0.56), [TELA_OSCURA, VERDE, TELA][i])
        with En(m, placa(1.115 * lado, 1.5, 0.42, math.pi / 2 * lado)):
            franjas(m, 0.42, 0.16)
        m.caja((0.18, 0.1, 0.05), (0.86 * lado, 1.1, 2.04), ROJO)
        faro(m, 0.62 * lado, 1.22, -1.92, 0.08, FARO)
        # Torreta de luz ámbar.
        m.torno([(0.0, 0.06), (0.1, 0.055), (0.13, 0.03)], (0.7 * lado, 1.93, -0.3), AMBAR, 'y', 10)
        m.tubo((0.5 * lado, 0.8, -1.95), (0.62 * lado, 0.72, -2.4), 0.05, 0.05, METAL, 8)
    # Hoja para apartar escombro.
    m.perfil([(-2.5, 0.28), (-2.44, 0.52), (-2.46, 0.86), (-2.54, 1.02), (-2.58, 1.02), (-2.52, 0.86), (-2.5, 0.52), (-2.56, 0.28)], -1.16, 1.16, METAL, 'x', 0.0)
    m.caja((2.34, 0.06, 0.05), (0, 0.3, -2.54), PULIDO, 0.01)
    franjas_de_techo(m, -0.3, 1.94, -0.6, 0.7, 0.3)
    # Malacate, tanques de soldar y llantas de repuesto.
    m.tubo((-0.36, 1.5, 0.36), (0.36, 1.5, 0.36), 0.16, 0.16, METAL, 14)
    for x in (-0.4, 0.4):
        m.tubo((x, 1.5, 0.36), (x + 0.04 * (1 if x > 0 else -1), 1.5, 0.36), 0.22, 0.22, TELA_OSCURA, 14)
    for i, tinte in enumerate((GAS, OXIGENO)):
        m.tubo((-0.46 + 0.24 * i, 1.34, 1.88), (-0.46 + 0.24 * i, 2.0, 1.88), 0.1, 0.1, tinte, 12)
        m.tubo((-0.46 + 0.24 * i, 2.0, 1.88), (-0.46 + 0.24 * i, 2.12, 1.88), 0.1, 0.03, tinte, 12)
    with En(m, sitio(0.34, 1.44, 1.72, 0, 0, math.pi / 2)):
        llanta(m, 0.42, 0.24, RIN, 13, 8)
    # Grúa plegada hacia adelante, con su gancho.
    m.torno([(0.0, 0.3), (0.1, 0.28), (0.44, 0.2), (0.5, 0.2)], (0.0, 1.32, 1.0), METAL, 'y', 16)
    m.tubo((0, 1.86, 1.06), (0, 2.5, -0.5), 0.1, 0.085, TELA_CLARA, 10)
    m.tubo((0, 2.44, -0.36), (0, 2.86, -1.5), 0.066, 0.056, PULIDO, 10)
    m.tubo((0.0, 1.72, 0.78), (0.0, 2.26, 0.02), 0.045, 0.045, METAL, 8)
    m.caja((0.16, 0.16, 0.2), (0, 2.86, -1.52), METAL, 0.02)
    m.tubo((0, 2.8, -1.56), (0, 2.2, -1.56), 0.012, 0.012, METAL, 5)
    m.caja((0.09, 0.16, 0.06), (0, 2.14, -1.56), AMBAR, 0.02)
    m.tubo((0, 2.08, -1.56), (0.05, 2.0, -1.56), 0.02, 0.014, METAL, 6)
    cable(m, [(-0.7, 1.04, -2.06), (-0.9, 1.3, -1.6), (-1.0, 1.9, -1.0), (-1.02, 1.95, -0.2)])
    antena(m, 0.8, 1.9, -0.9, 1.4, 0.08, trapo=False)
    return m


def grua_de_patio():
    """El Interior: camión viejo con un tripié de fierro, un motor colgado y medio deshuesadero encima."""
    m = patio.nueva(2.5)
    m.marco = Matrix.Scale(ESCALA_CAMION, 4)
    for lado in (-1, 1):
        m.caja((0.12, 0.2, 5.3), (0.36 * lado, 0.72, 0.15), patio.BAJOS)
        for z in (0.76, 1.85):
            guardabarros(m, 0.98 * lado, z, 0.5, 0.28, patio.GOMA)
        m.caja((0.14, 0.1, 0.05), (0.8 * lado, 0.86, 2.88), patio.ROJO)
        # Redila baja de lámina, distinta de cada lado.
        m.caja((0.03, 0.42, 3.4), (1.05 * lado, 1.48, 0.9), LAMINA if lado > 0 else OXIDO, 0.006, girar(z=0.05 * lado))
        for z in (-0.6, 0.3, 1.2, 2.1):
            m.caja((0.05, 0.5, 0.06), (1.08 * lado, 1.48, z), METAL)
        with En(m, placa(1.08 * lado, 1.5, 1.66, math.pi / 2 * lado, -0.05)):
            brochazo(m, 0.7, 0.14, BANDO, 50 + lado)
    patio.trompa(m, 0.9)
    m.caja((2.1, 0.1, 3.75), (0, 1.22, 0.98), OXIDO, 0.012)
    # Banco de trabajo con prensa y llaves, atrás de la cabina.
    m.caja((1.7, 0.06, 0.5), (0, 1.86, -0.5), MADERA, 0.01)
    for x in (-0.78, 0.78):
        m.caja((0.07, 0.6, 0.4), (x, 1.56, -0.5), patio.MADERA_OSCURA)
    m.caja((0.16, 0.16, 0.2), (0.5, 1.96, -0.5), METAL, 0.02)
    for i in range(5):
        m.caja((0.03, 0.02, 0.24), (-0.62 + 0.14 * i, 1.9, -0.5), PULIDO, 0, girar(y=0.3 * (i - 2)))
    with En(m, sitio(0.3, 1.3, -0.5)):
        caja_estiba(m, (0.5, 0.3, 0.36), VERDE_VIEJO)
    # Tanques de soldar amarrados con cadena, y careta colgada.
    for i, tinte in enumerate((GAS, OXIGENO)):
        m.tubo((-0.84, 1.28, 0.1 + 0.26 * i), (-0.84, 2.1, 0.1 + 0.26 * i), 0.115, 0.115, tinte, 12)
        m.tubo((-0.84, 2.1, 0.1 + 0.26 * i), (-0.84, 2.24, 0.1 + 0.26 * i), 0.115, 0.03, tono(tinte, 0.7), 12)
    m.caja((0.28, 0.03, 0.56), (-0.84, 1.8, 0.23), PULIDO)
    # Tripié de vigas con polipasto: de él cuelga un motor.
    for lado in (-1, 1):
        m.tubo((0.86 * lado, 1.28, 2.0), (0.08 * lado, 3.1, 1.7), 0.05, 0.05, OXIDO, 8)
        m.tubo((0.8 * lado, 1.28, 0.7), (0.08 * lado, 3.1, 1.6), 0.045, 0.045, METAL, 8)
    m.tubo((0, 3.12, 1.2), (0, 3.06, 2.86), 0.06, 0.06, OXIDO, 8)
    m.torno([(-0.05, 0.14), (0.05, 0.14)], (0, 2.96, 2.6), METAL, 'x', 12)
    for x in (-0.05, 0.05):
        m.tubo((x, 2.9, 2.6), (x * 0.4, 2.2, 2.6), 0.011, 0.011, PULIDO, 4)
    with En(m, sitio(0, 1.92, 2.6, 0, 0.35, 0.08)):
        m.caja((0.4, 0.34, 0.62), (0, 0, 0), METAL, 0.03)
        m.caja((0.3, 0.12, 0.54), (0, 0.22, 0), OXIDO, 0.02)
        for i in range(4):
            m.tubo((0.2, 0.05, -0.22 + 0.15 * i), (0.32, -0.08, -0.22 + 0.15 * i), 0.034, 0.03, OXIDO, 7)
        m.tubo((0, -0.02, -0.32), (0, -0.02, -0.4), 0.14, 0.14, PULIDO, 12)
        m.tubo((0, 0.28, 0), (0, 0.42, 0), 0.02, 0.02, METAL, 5)
    # Fierros, llantas, un cofre y un tambo.
    for i in range(3):
        with En(m, sitio(0.58, 1.36 + 0.21 * i, 0.44, 0, 0, math.pi / 2)):
            llanta(m, 0.4 - 0.03 * i, 0.2, OXIDO, 11, 5)
    m.caja((0.9, 0.04, 0.8), (0.1, 1.42, 1.5), TELA_OSCURA, 0.015, girar(x=0.2, y=0.3))
    with En(m, sitio(-0.5, 1.34, 1.3, 0, 0.5)):
        eslabones(m, 3, 0.36, 0.15)
    tambo(m, (0.72, 1.3, 1.7), (0.72, 2.0, 1.7), 0.22, color("5d3a2c"), amarre=False)
    m.tubo((-0.9, 1.5, 0.7), (-0.7, 1.5, 2.7), 0.035, 0.035, METAL, 6)
    m.tubo((-0.8, 1.46, 0.6), (-0.84, 1.46, 2.5), 0.028, 0.028, OXIDO, 6)
    with En(m, sitio(-0.3, 1.36, 0.5, 0, 0.3)):
        bulto(m, 0.8, 0.1, LONA, 17)
    return m


# --- Ligeros: cuatro soldados encima ---

def arenero():
    """El Litoral: chasis de tubo, piloto al centro y barras de donde agarrarse."""
    m = ligeros.nueva(1.6)
    m.caja((1.0, 0.07, 2.9), (0, 0.42, 0.0), METAL, 0.015)
    # Trompa baja y salpicaderas cortas.
    m.tramos([(-1.62, contorno(0.3, 0.42, 0.34, 0.44, 0.56, 0.66)), (-1.3, contorno(0.42, 0.52, 0.42, 0.44, 0.62, 0.8)), (-0.7, contorno(0.5, 0.6, 0.5, 0.44, 0.66, 0.96))], TELA, 0.02)
    franjas_de_techo(m, 0, 0.885, -1.0, 0.44, 0.22)
    for lado in (-1, 1):
        guardabarros(m, 0.74 * lado, -1.08, 0.39, 0.24, TELA_OSCURA)
        guardabarros(m, 0.74 * lado, 1.1, 0.39, 0.24, TELA_OSCURA)
        # Jaula de tubo.
        for a, b in (((0.56, 0.46, -0.72), (0.5, 1.5, -0.36)), ((0.5, 1.5, -0.36), (0.5, 1.56, 0.36)), ((0.5, 1.56, 0.36), (0.6, 0.5, 0.62)), ((0.56, 0.62, -0.7), (0.62, 0.62, 1.5)),
                     ((0.62, 0.62, 1.5), (0.62, 1.02, 1.5)), ((0.5, 1.56, 0.36), (0.62, 1.02, 1.5)), ((0.44, 0.5, -1.5), (0.56, 0.62, -0.7)), ((0.74, 0.5, -0.66), (0.74, 0.5, 0.66))):
            m.tubo((a[0] * lado, a[1], a[2]), (b[0] * lado, b[1], b[2]), 0.027, 0.027, METAL, 8)
        # Horquillas y amortiguadores a la vista.
        for z in (-1.08, 1.1):
            m.tubo((0.34 * lado, 0.44, z), (0.7 * lado, 0.38, z), 0.03, 0.03, METAL, 6)
            m.tubo((0.42 * lado, 0.8, z + 0.05), (0.62 * lado, 0.42, z), 0.045, 0.045, AMBAR if z < 0 else METAL, 8)
        m.caja((0.16, 0.04, 1.2), (0.76 * lado, 0.44, 0.0), METAL, 0.01)
        faro(m, 0.26 * lado, 0.76, -1.46, 0.065, FARO)
        m.caja((0.1, 0.06, 0.04), (0.5 * lado, 0.7, 1.62), ROJO)
        # Banca corrida: van sentados mirando hacia afuera.
        m.caja((0.26, 0.08, 1.05), (0.3 * lado, 0.72, 0.98), LONA, 0.03)
    for z in (-0.36, 0.36):
        m.tubo((-0.5, 1.5 if z < 0 else 1.56, z), (0.5, 1.5 if z < 0 else 1.56, z), 0.027, 0.027, METAL, 8)
    m.tubo((-0.62, 1.02, 1.5), (0.62, 1.02, 1.5), 0.027, 0.027, METAL, 8)
    m.caja((1.16, 0.05, 1.1), (0, 0.6, 0.98), TELA_OSCURA, 0.012)
    m.caja((0.5, 0.36, 0.4), (0, 0.6, 1.56), METAL, 0.03)
    with En(m, sitio(0, 0.8, 1.56, math.pi / 2)):
        rejilla(m, 0.42, 0.3, 5, METAL)
    # Asientos, volante y piloto.
    for x in (-0.24, 0.24):
        m.caja((0.36, 0.12, 0.4), (x, 0.56, 0.0), NEGRO, 0.04)
        m.caja((0.36, 0.5, 0.1), (x, 0.84, 0.22), NEGRO, 0.04, girar(x=0.15))
    m.torno([(-0.012, 0.14), (0.012, 0.14)], (-0.24, 0.98, -0.42), NEGRO, 'z', 14)
    ligeros.guardia(m, -0.24, 0.84, 0.04)
    with En(m, sitio(0.24, 0.64, -0.02)):
        caja_estiba(m, (0.3, 0.24, 0.36), VERDE)
    for i in range(2):
        with En(m, sitio(0.66, 0.5, -0.14 + 0.22 * i)):
            bidon(m, VERDE)
    antena(m, 0.46, 1.5, 0.36, 1.5, 0.12, trapo=False)
    return m


def mototaxi():
    """El Interior: motocarro de reparto con jaula, tablas y costales."""
    m = patio.nueva(1.6)
    # Horquilla, tanque, manubrio y motor a la vista.
    for lado in (-1, 1):
        m.tubo((0.09 * lado, 0.28, -1.32), (0.07 * lado, 0.98, -1.02), 0.024, 0.024, METAL, 8)
        m.tubo((0.04 * lado, 1.02, -1.0), (0.34 * lado, 1.08, -0.86), 0.016, 0.016, METAL, 6)
        m.tubo((0.34 * lado, 1.08, -0.86), (0.42 * lado, 1.06, -0.78), 0.022, 0.022, NEGRO, 6)
        m.tubo((0.1 * lado, 0.4, -0.7), (0.3 * lado, 0.36, -0.5), 0.02, 0.02, METAL, 6)
    m.tubo((0, 0.98, -1.02), (0, 0.5, -0.5), 0.045, 0.045, TELA_OSCURA, 8)
    m.tubo((0, 0.5, -0.5), (0, 0.46, 0.2), 0.05, 0.05, METAL, 8)
    with En(m, girar(x=0.2)):
        pass
    m.anillos([(0.72, 0.09, 0.22), (0.8, 0.13, 0.26), (0.9, 0.11, 0.22), (0.94, 0.04, 0.1)], (0, 0, -0.62), TELA)
    m.caja((0.26, 0.09, 0.5), (0, 0.76, -0.24), patio.CUERO, 0.03)
    m.caja((0.2, 0.26, 0.26), (0, 0.48, -0.6), METAL, 0.03)
    for i in range(4):
        m.caja((0.24, 0.014, 0.22), (0, 0.56 + 0.04 * i, -0.62), PULIDO)
    m.tubo((0.1, 0.4, -0.7), (0.22, 0.3, 0.3), 0.026, 0.034, OXIDO, 8)
    m.caja((0.2, 0.03, 0.62), (0, 0.63, -1.3), OXIDO, 0.01, girar(x=0.1))
    faro(m, 0, 0.94, -1.12, 0.075, FARO)
    m.caja((0.4, 0.34, 0.02), (0, 1.26, -1.02), LAMINA, 0.008, girar(x=0.3))
    m.caja((0.22, 0.05, 0.012), (0, 1.3, -1.02), color("0f0e0d"), 0, girar(x=0.3))
    # Caja: bastidor, tablas y láminas atornilladas por fuera.
    m.caja((1.2, 0.08, 1.8), (0, 0.5, 0.72), OXIDO, 0.012)
    for i in range(5):
        m.caja((0.22, 0.02, 1.8), (-0.48 + 0.24 * i, 0.555, 0.72), tono(patio.MADERA_OSCURA, 1.15 if i % 2 else 0.9))
    for lado in (-1, 1):
        for k, alto in enumerate((0.66, 0.84)):
            m.caja((0.03, 0.14, 1.78), (0.62 * lado, alto, 0.72), tono(MADERA, [0.95, 0.7][k]), 0.006, girar(x=0.01 * lado))
        for z in (-0.1, 0.72, 1.56):
            m.tubo((0.64 * lado, 0.5, z), (0.64 * lado, 1.86, z), 0.022, 0.022, METAL, 6)
        with En(m, placa(0.645 * lado, 0.74, 0.34, math.pi / 2 * lado)):
            m.caja((0.6, 0.36, 0.016), (0, 0, 0.008), [LAMINA, OXIDO][int(lado > 0)], 0.006)
            brochazo(m, 0.44, 0.16, BANDO, 60 + lado)
        m.tubo((0.64 * lado, 1.86, -0.1), (0.64 * lado, 1.86, 1.56), 0.022, 0.022, OXIDO, 6)
        guardabarros(m, 0.66 * lado, 1.0, 0.33, 0.2, OXIDO, mella=lado < 0)
        m.caja((0.09, 0.07, 0.03), (0.5 * lado, 0.52, 1.64), patio.ROJO)
        flecos(m, (0.64 * lado, 1.86, -0.1), (0.64 * lado, 1.86, 0.7), 0.24, 7, semilla=60 + lado)
    for z in (-0.1, 0.72, 1.56):
        m.tubo((-0.64, 1.86, z), (0.64, 1.86, z), 0.022, 0.022, OXIDO, 6)
    with En(m, mover(0, 1.87, 0.73)):
        malla_soldada(m, 1.28, 1.66, 0.16, METAL, 0.01, 0.08, 14)
    with En(m, mover(0, 1.9, 0.12)):
        red(m, 1.4, 0.55, 0.5, 0.12, 0.02, 64)
    m.caja((1.2, 0.2, 0.03), (0, 0.66, 1.63), MADERA, 0.006)
    with En(m, sitio(0, 0.62, -0.02, 0, math.pi / 2)):
        bulto(m, 0.9, 0.09, LONA, 19)
    with En(m, sitio(-0.52, 0.5, 1.76, 0, 0)):
        bidon(m, OXIDO)
    patio.miliciano(m, 0, 1.24, -0.32, sentado=True, cabeza=1)
    antena(m, 0.6, 1.86, 1.5, 1.2, 0.16)
    return m


def crear():
    for nombre, nueva_rueda, medida, casco, torreta, lugar, boca in (
            ("cohetes", ligeros.rueda, (0.43, 0.3), cohetes, lanzador, (0, 1.06, 1.12), boca_de_cohetes(0.98, 1.2)),
            ("cohetes_interior", patio.rueda, (0.43, 0.26), cohetes_interior, lanzador_de_patio, (0, 1.11, 1.05), boca_de_cohetes(1.0, 1.3)),
            ("portamisiles", ligeros.rueda, (0.4, 0.28), portamisiles, lanzamisiles, (0, 0.98, 1.2), (0, 1.0, -0.78)),
            ("portamisiles_interior", patio.rueda, (0.4, 0.26), sin_retroceso, canon_de_tubo, (0, 0.76, 1.24), (0, 1.0, -1.76)),
            ("recuperador", ligeros.rueda, (0.44, 0.32), recuperador, None, None, None),
            ("recuperador_interior", patio.rueda, (0.43, 0.26), grua_de_patio, None, None, None),
            ("ligero", ligeros.rueda, (0.36, 0.24), arenero, None, None, None),
            ("ligero_interior", patio.rueda, (0.29, 0.15), mototaxi, None, None, None)):
        if patio.SOLO and nombre not in patio.SOLO:
            continue
        limpiar()
        casco().objeto("casco")
        if torreta:
            nodo = torreta().objeto("torreta", lugar=lugar)
            marca("boca", boca, nodo)
        nueva_rueda(*medida).objeto("rueda")
        exportar("unidades/%s.glb" % nombre, camuflaje=True)
