"""Las bases del Mando Interior: lo que había en el campo, tomado y parchado.

Una hacienda, una bodega ejidal con sus graneros, un fierro viejo y un camión de ruta."""
import math
import random

from comun import BANDO, BANDO_OSCURO, Malla, color, girar, limpiar, marca, mover, tono
from edificios import (AVISO, BLOCK, CAL, CANTERA, CANTERA_OSCURA, CONCRETO, CONCRETO_OSCURO, CREMA, GOMA, HUECO, LAMINA,
                       LAMINA_OSCURA, LONA, MADERA, MADERA_OSCURA, METAL, OXIDO, SACO, VIDRIO, bandera, barricada, guardar,
                       impactos, por_lado, saco, tinaco)

ADOBE = color("b98c60")
ADOBE_OSCURO = color("8f6a45")
TEJA = color("a5532f")
TIERRA = color("7d6646")
BRONCE = color("8f6f34")
MAGUEY = color("6f8a68")
AZUL_VIEJO = color("4f7688")


def tejado(m, ancho, fondo, giro, lugar, semilla):
    """Tejas a lo ancho de una sola agua, con alguna rota. "giro" la inclina."""
    azar = random.Random(semilla)
    marco = m.marco.copy()
    m.marco = marco @ mover(*lugar) @ giro
    m.caja((ancho, 0.05, fondo), (0, 0, 0), tono(TEJA, 0.7))
    cuantas = round(ancho / 0.19)
    for i in range(cuantas):
        x = -ancho / 2 + (i + 0.5) * ancho / cuantas
        partes = 3 if azar.random() < 0.3 else 1
        for k in range(partes):
            largo = fondo / partes
            m.tubo((x, 0.04, -fondo / 2 + k * largo), (x, 0.04 + 0.012 * k, -fondo / 2 + (k + 1) * largo - (0.05 if partes > 1 else 0)),
                   0.075, 0.085, tono(TEJA, azar.uniform(0.82, 1.18)), 5)
    m.marco = marco


def almenas(m, desde, hasta, y, z, paso=0.52):
    cuantas = max(2, round((hasta - desde) / paso) + 1)
    for i in range(cuantas):
        x = desde + (hasta - desde) * i / (cuantas - 1)
        m.caja((0.27, 0.3, 0.34), (x, y + 0.15, z), tono(ADOBE, 1.04 + 0.05 * (i % 3)), 0.02)


def llanta(m, x, y, z, r=0.26, grosor=0.19, tinte=GOMA):
    m.tubo((x, y, z), (x, y + grosor, z), r, r, tinte, 12)
    m.tubo((x, y + grosor - 0.01, z), (x, y + grosor + 0.004, z), r * 0.55, r * 0.55, tono(tinte, 0.45), 10)


def lamina_parchada(m, desde, hasta, y0, alto, z, semilla):
    """Barda de láminas de distinto tamaño y color, clavadas a como se pudo."""
    azar = random.Random(semilla)
    x = desde
    while x < hasta - 0.05:
        ancho = min(azar.uniform(0.34, 0.62), hasta - x)
        h = alto * azar.uniform(0.82, 1.08)
        tinte = azar.choice((LAMINA, LAMINA_OSCURA, OXIDO, LAMINA, tono(OXIDO, 1.25), AZUL_VIEJO))
        m.caja((ancho, h, 0.03), (x + ancho / 2, y0 + h / 2, z + azar.uniform(-0.015, 0.015)), tinte, 0, girar(z=azar.uniform(-0.03, 0.03)))
        for k in range(int(ancho / 0.11)):
            m.caja((0.025, h * 0.98, 0.02), (x + 0.06 + k * 0.11, y0 + h / 2, z + 0.02), tono(tinte, 0.82))
        x += ancho


def corneta(m, x, y, z, giro):
    """La bocina del perifoneo."""
    marco = m.marco.copy()
    m.marco = marco @ mover(x, y, z) @ girar(y=giro)
    m.tubo((0, 0, 0), (0, 0, 0.16), 0.05, 0.06, METAL, 8)
    m.tubo((0, 0, 0.14), (0, 0, 0.42), 0.06, 0.2, LAMINA, 12)
    m.tubo((0, 0, 0.415), (0, 0, 0.42), 0.17, 0.17, HUECO, 12)
    m.marco = marco


def mando():
    """Casco de hacienda: muralla de adobe, torreón, espadaña con su campana y patio."""
    limpiar()
    b, a = Malla(), Malla()
    b.caja((4.9, 0.14, 4.9), (0, 0.07, 0), tono(CANTERA_OSCURA, 0.8), 0.03)
    b.caja((3.8, 0.03, 3.8), (0, 0.15, 0), TIERRA)
    grueso, alto, cara = 0.44, 1.95, 2.26

    def muralla(_ancho, lado):
        # La cara de afuera queda en z = 0.
        b.caja((4.52, alto, grueso), (0, alto / 2 + 0.05, -grueso / 2), ADOBE, 0.02)
        b.caja((4.56, 0.42, 0.05), (0, 0.34, 0.01), BANDO)
        for x in (-2.1, 2.1):
            b.perfil([(0.0, 0.05), (0.24, 0.05), (0.03, 1.55), (0.0, 1.55)], x - 0.17, x + 0.17, ADOBE_OSCURO, 'x')
        # El portón y sus dos rejas.
        b.arco(0, 0.1, 1.62, 1.6, 0.07, 0.2, CANTERA)
        b.arco(0, 0.1, 1.3, 1.43, 0.09, 0.2, MADERA_OSCURA)
        for k in range(7):
            b.caja((0.02, 1.15 if 0 < k < 6 else 0.8, 0.02), (-0.57 + k * 0.19, 0.68, 0.09), tono(MADERA_OSCURA, 0.6))
        for y in (0.42, 0.95):
            b.caja((1.24, 0.06, 0.03), (0, y, 0.1), METAL)
        for x in (-1.42, 1.42):
            b.caja((0.62, 0.76, 0.06), (x, 1.12, 0.02), CANTERA)
            b.caja((0.44, 0.6, 0.08), (x, 1.12, 0.02), HUECO)
            for k in range(4):
                b.tubo((x - 0.15 + k * 0.1, 0.84, 0.09), (x - 0.15 + k * 0.1, 1.4, 0.09), 0.012, 0.012, METAL, 4)
        impactos(b, 60 + lado, (-2.0, 2.0), (0.65, 1.8), 9)
        barricada(b, lado, (-1.05, 1.05))
        almenas(a, -2.1, 2.1, alto + 0.04, -grueso / 2)
        a.caja((1.9, 0.3, 0.06), (0, 1.84, 0.03), BANDO, 0.01)
        a.texto("EL MANDO", 0.27, (0, 1.84, 0.064), CREMA)

    for giro in range(4):
        b.marco = girar(y=giro * math.pi / 2) @ mover(0, 0, cara)
        a.marco = b.marco.copy()
        muralla(4.52, giro)
    b.marco, a.marco = mover(0, 0, 0), mover(0, 0, 0)

    # Dos crujías con teja, que bajan hacia el patio.
    b.caja((3.6, 1.5, 1.15), (0, 0.85, -1.25), tono(ADOBE, 1.1))
    b.caja((1.0, 1.5, 2.4), (1.32, 0.85, 0.5), tono(ADOBE, 1.06))
    for x in (-0.9, 0.0):
        b.caja((0.46, 1.0, 0.04), (x, 0.65, -0.66), MADERA_OSCURA)
    b.caja((0.04, 0.95, 0.46), (0.81, 0.62, 0.7), MADERA_OSCURA)
    tejado(a, 3.75, 1.5, girar(x=0.3), (0, 1.84, -1.1), 1)
    a.marco = girar(y=-math.pi / 2)
    tejado(a, 2.5, 1.3, girar(x=0.3), (0.55, 1.8, -1.2), 2)
    a.marco = mover(0, 0, 0)

    # El torreón de la esquina.
    b.tubo((-1.62, 0.1, -1.62), (-1.62, 2.1, -1.62), 0.92, 0.86, ADOBE, 16)
    a.tubo((-1.62, 2.05, -1.62), (-1.62, 3.05, -1.62), 0.86, 0.8, ADOBE, 16)
    a.tubo((-1.62, 3.0, -1.62), (-1.62, 3.14, -1.62), 0.92, 0.92, CANTERA, 16)
    a.tubo((-1.62, 3.13, -1.62), (-1.62, 3.15, -1.62), 0.7, 0.7, tono(ADOBE, 0.7), 16)
    for i in range(9):
        g = i * math.tau / 9
        a.marco = mover(-1.62, 0, -1.62) @ girar(y=g)
        a.caja((0.3, 0.3, 0.2), (0, 3.28, 0.8), tono(ADOBE, 1.05), 0.02)
        if i % 3 == 0:
            a.caja((0.14, 0.42, 0.06), (0, 2.55, 0.8), HUECO)
    a.marco = mover(0, 0, 0)
    bandera(a, -1.62, 3.1, -1.62, 2.3)

    # La espadaña, sobre la entrada del frente, con su campana.
    a.perfil([(-0.8, 2.0), (0.8, 2.0), (0.8, 2.75), (0.62, 2.85), (0.5, 3.2), (0.0, 3.5), (-0.5, 3.2), (-0.62, 2.85), (-0.8, 2.75)],
             1.86, 2.2, CAL, 'z', 0.015)
    for z, fondo in ((2.21, 0.05), (1.9, 0.05)):
        a.arco(0, 2.2, 0.6, 0.86, z, fondo, HUECO)
    for z in (2.24, 1.82):
        a.tubo((0, 2.72, z), (0, 2.5, z), 0.07, 0.16, BRONCE, 10)
        a.tubo((0, 2.5, z), (0, 2.46, z), 0.19, 0.19, tono(BRONCE, 1.2), 10)
    a.caja((0.05, 0.34, 0.05), (0, 3.62, 2.03), METAL)
    a.caja((0.22, 0.05, 0.05), (0, 3.68, 2.03), METAL)

    # El patio: lona sobre la mesa de mapas, pozo, magueyes y cajas.
    for x, z in ((-1.55, -0.35), (-1.55, 1.45), (0.35, -0.35), (0.35, 1.45)):
        a.tubo((x, 0.15, z), (x, 2.05, z), 0.03, 0.03, MADERA_OSCURA, 5)
    a.pieza([(-1.65, 1.95, -0.45), (0.45, 2.1, -0.45), (0.45, 1.95, 1.55), (-1.65, 1.85, 1.55), (-0.6, 1.72, 0.55)],
            [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]], LONA)
    a.caja((0.5, 0.012, 1.95), (-0.6, 1.86, 0.55), BANDO, 0, girar(z=0.05))
    b.caja((0.95, 0.06, 0.6), (-0.7, 0.62, 0.4), MADERA)
    b.caja((0.8, 0.01, 0.46), (-0.7, 0.66, 0.4), CREMA)
    for x in (-1.1, -0.3):
        b.caja((0.05, 0.5, 0.5), (x, 0.37, 0.4), MADERA_OSCURA)
    for x, z, r in ((0.62, 1.55, 0.3), (-1.6, 1.62, 0.26)):
        for i in range(9):
            g = i * math.tau / 9
            b.tubo((x, 0.16, z), (x + r * math.cos(g), 0.16 + r * (1.5 if i % 2 else 1.0), z + r * math.sin(g)), 0.06, 0.008, tono(MAGUEY, 0.85 + 0.1 * (i % 3)), 4)
    for i in range(3):
        saco(a, (0.5 + i * 0.52, 2.0, -1.85), math.pi / 2)
    marca("radar", (1.35, 2.12, -1.3))
    guardar("puesto_de_mando_interior", b, a)


def bodega():
    """Bodega ejidal con dos graneros de cono: ahora duerme ahí la tropa."""
    limpiar()
    b, a = Malla(), Malla()
    b.caja((5.8, 0.14, 3.8), (0, 0.07, 0), CONCRETO_OSCURO, 0.03)
    largo, medio = 3.7, -0.9
    b.caja((largo, 1.6, 3.3), (medio, 0.92, 0), CAL)
    b.caja((largo + 0.08, 0.5, 3.38), (medio, 0.36, 0), BANDO)
    for lado in (0, 2):
        b.marco = girar(y=lado * math.pi / 2) @ mover(medio if lado == 0 else -medio, 0, 1.65)
        for x in (-largo / 2 + 0.1, largo / 2 - 0.1):
            b.caja((0.24, 1.66, 0.12), (x, 0.95, 0.02), BLOCK)
        # Portón corredizo con su riel.
        b.caja((1.42, 1.36, 0.08), (0, 0.8, 0.06), MADERA)
        for k in range(6):
            b.caja((0.02, 1.34, 0.02), (-0.58 + k * 0.232, 0.8, 0.1), tono(MADERA, 0.55))
        for g in (0.76, -0.76):
            b.caja((1.7, 0.1, 0.03), (0, 0.8, 0.11), MADERA_OSCURA, 0, girar(z=g))
        b.caja((2.7, 0.07, 0.08), (0.5, 1.52, 0.09), METAL)
        for x in (-1.28, 1.28):
            b.caja((0.62, 0.42, 0.06), (x, 1.2, 0.02), HUECO)
            for k in range(3):
                b.caja((0.7, 0.1, 0.04), (x, 1.06 + k * 0.14, 0.06), tono(MADERA, 0.9 + 0.1 * k), 0, girar(z=0.05 * (k - 1)))
        impactos(b, 70 + lado, (-1.7, -0.8), (0.7, 1.6), 6)
        # Costales de maíz junto a la entrada.
        marco = b.marco.copy()
        for fila in range(3):
            for i in range(3 - fila):
                punto = marco @ mover(0.98 + 0.27 * i + 0.13 * fila, fila * 0.16, 0.16)
                saco(b, punto.translation, lado * math.pi / 2, 0.4)
        b.marco = mover(0, 0, 0)
    # La cabecera, con el nombre a brocha.
    b.marco = girar(y=-math.pi / 2) @ mover(0, 0, 2.75)
    b.caja((1.0, 1.3, 0.08), (-0.7, 0.78, 0.02), METAL, 0.01)
    b.caja((0.84, 0.44, 0.1), (-0.7, 1.12, 0.02), tono(METAL, 1.5))
    b.texto("CUARTEL", 0.34, (0.55, 1.28, 0.012), color("a5322b"))
    b.marco = mover(0, 0, 0)

    # Techo de lámina a dos aguas, parchado.
    alero, cumbre = 1.92, 0.78
    angulo, hondo = math.atan2(cumbre, alero), math.hypot(alero, cumbre)
    azar = random.Random(12)
    for lado in (-1, 1):
        for i in range(11):
            tinte = azar.choice((LAMINA, LAMINA, LAMINA_OSCURA, OXIDO, tono(OXIDO, 1.2)))
            a.caja((0.37, 0.05 if i % 2 else 0.085, hondo), (medio - 1.86 + i * 0.372, 1.72 + cumbre / 2, alero / 2 * lado),
                   tinte, 0, girar(x=angulo * lado))
        a.caja((0.8, 0.03, 0.7), (medio - 0.8 * lado, 1.8 + cumbre * 0.5, alero * 0.5 * lado), AZUL_VIEJO, 0, girar(x=angulo * lado, y=0.1))
    for x in (medio - largo / 2 + 0.05, medio + largo / 2 - 0.05):
        a.perfil([(-1.65, 1.7), (1.65, 1.7), (0, 2.4)], x - 0.05, x + 0.05, CAL, 'x')
    a.perfil([(-0.32, 2.42), (0.32, 2.42), (0.08, 2.6), (-0.08, 2.6)], medio - 2.0, medio + 2.0, BANDO, 'x', 0.02)
    for lado in (-1, 1):
        a.marco = mover(medio, 1.98, 1.36 * lado) @ girar(y=0 if lado > 0 else math.pi)
        a.caja((2.5, 0.36, 0.05), (0, 0.06, 0.32), BANDO, 0.01)
        a.texto("BODEGA EJIDAL", 0.25, (0, 0.06, 0.352), CREMA)
        for x in (-1.0, 1.0):
            a.tubo((x, -0.2, 0.28), (x, 0.2, 0.28), 0.025, 0.025, METAL, 4)
    a.marco = mover(0, 0, 0)
    corneta(a, medio + 1.2, 2.72, 0.0, 0.5)
    corneta(a, medio + 1.2, 2.72, 0.0, 0.5 + math.pi)
    a.tubo((medio + 1.2, 2.5, 0), (medio + 1.2, 2.8, 0), 0.03, 0.03, METAL, 5)

    # Los graneros.
    for z, giro in ((-0.92, 0.0), (0.92, 0.6)):
        x = 1.92
        b.marco = mover(0, 0, 0)
        b.tubo((x, 0.1, z), (x, 0.55, z), 0.88, 0.86, CAL, 18)
        b.tubo((x, 0.55, z), (x, 1.5, z), 0.86, 0.6, CAL, 18)
        a.tubo((x, 1.5, z), (x, 1.95, z), 0.605, 0.475, BANDO, 18)
        a.tubo((x, 1.95, z), (x, 2.75, z), 0.47, 0.25, CAL, 18)
        a.tubo((x, 2.75, z), (x, 2.84, z), 0.31, 0.31, OXIDO, 14)
        a.tubo((x, 2.84, z), (x, 3.0, z), 0.3, 0.05, tono(OXIDO, 0.85), 14)
        b.marco = mover(x, 0, z) @ girar(y=giro + 0.5)
        b.caja((0.42, 0.62, 0.1), (0, 0.45, 0.84), MADERA_OSCURA, 0, girar(x=-0.1))
        # Escalera marina pegada al cono.
        b.marco = mover(x, 0, z) @ girar(y=giro + 1.7)
        for y in (0.6, 0.85, 1.1, 1.35):
            b.caja((0.24, 0.025, 0.03), (0, y, 0.88 - (y - 0.55) * 0.27), METAL)
    b.marco = mover(0, 0, 0)
    # El tendedero, entre la bodega y el granero.
    for x in (1.02, 2.82):
        a.tubo((x, 0.1, 1.86), (x, 1.62, 1.86), 0.025, 0.025, MADERA_OSCURA, 5)
    a.tubo((1.02, 1.56, 1.86), (2.82, 1.56, 1.86), 0.008, 0.008, CREMA, 3)
    for i, tinte in enumerate((CREMA, LONA, color("5d7a4e"), CREMA, AZUL_VIEJO)):
        x = 1.22 + i * 0.35
        if i % 2:
            # Pantalón.
            a.perfil([(x - 0.12, 1.55), (x + 0.12, 1.55), (x + 0.13, 1.05), (x + 0.03, 1.05), (x, 1.35), (x - 0.03, 1.05), (x - 0.13, 1.05)],
                     1.85, 1.87, tinte)
        else:
            a.perfil([(x - 0.18, 1.55), (x + 0.18, 1.55), (x + 0.2, 1.38), (x + 0.11, 1.38), (x + 0.11, 1.1), (x - 0.11, 1.1), (x - 0.11, 1.38), (x - 0.2, 1.38)],
                     1.85, 1.87, tinte)
    guardar("cuartel_interior", b, a)


def fierro_viejo():
    """Vulcanizadora y deshuesadero: medio techo de lámina, grúa de cadena y un coche sin llantas."""
    limpiar()
    b, a = Malla(), Malla()
    b.caja((5.8, 0.12, 5.8), (0, 0.06, 0), tono(TIERRA, 0.8), 0.03)
    b.caja((4.6, 0.03, 2.9), (0, 0.13, -1.1), CONCRETO_OSCURO)
    # La barda, abierta al frente.
    b.marco = girar(y=math.pi / 2) @ mover(0, 0, 2.68)
    lamina_parchada(b, -2.65, 2.65, 0.1, 1.5, 0, 5)
    b.marco = girar(y=-math.pi / 2) @ mover(0, 0, 2.68)
    lamina_parchada(b, -2.65, 2.65, 0.1, 1.5, 0, 6)
    b.marco = girar(y=math.pi) @ mover(0, 0, 2.68)
    lamina_parchada(b, -2.65, -0.8, 0.1, 1.6, 0, 7)
    lamina_parchada(b, 0.8, 2.65, 0.1, 1.6, 0, 8)
    b.marco = mover(0, 0, 2.68)
    lamina_parchada(b, -2.65, -1.75, 0.1, 1.3, 0, 9)
    lamina_parchada(b, 1.75, 2.65, 0.1, 1.3, 0, 10)
    b.marco = mover(0, 0, 0)

    # Contenedor de herramienta y su taller.
    b.caja((3.9, 1.75, 1.5), (-0.4, 1.0, -1.75), BANDO, 0.02)
    for i in range(17):
        for z in (-2.51, -0.99):
            b.caja((0.09, 1.6, 0.04), (-2.25 + i * 0.231, 1.0, z), BANDO_OSCURO)
    b.caja((1.5, 1.45, 0.06), (0.55, 0.88, -0.97), HUECO)
    b.caja((0.7, 1.45, 0.05), (1.5, 0.88, -0.62), BANDO_OSCURO, 0, girar(y=-1.1))
    b.texto("TALLER", 0.52, (-1.2, 1.3, -0.955), CREMA)
    b.caja((1.3, 0.07, 0.5), (0.5, 0.75, -0.55), MADERA)
    for x in (-0.08, 1.08):
        b.caja((0.07, 0.6, 0.45), (x, 0.42, -0.55), MADERA_OSCURA)
    b.caja((0.2, 0.18, 0.16), (0.15, 0.87, -0.5), METAL, 0.01)
    b.tubo((0.75, 0.79, -0.6), (0.75, 1.0, -0.6), 0.07, 0.07, OXIDO, 8)

    # Medio techo, a un agua y parchado.
    for x in (-2.55, 0.0, 2.55):
        a.tubo((x, 0.1, 0.55), (x, 2.5, 0.55), 0.07, 0.06, MADERA_OSCURA, 6)
        a.tubo((x, 0.1, -2.6), (x, 3.12, -2.6), 0.07, 0.06, MADERA_OSCURA, 6)
    azar = random.Random(21)
    angulo = math.atan2(0.62, 3.2)
    for i in range(14):
        x = -2.62 + i * 0.403
        for k in range(2):
            tinte = azar.choice((LAMINA, LAMINA, LAMINA_OSCURA, OXIDO, tono(OXIDO, 1.25), AZUL_VIEJO))
            z = -1.9 + k * 1.72
            a.caja((0.41, 0.05 if i % 2 else 0.085, 1.8), (x, 2.82 - (z + 1.05) * math.tan(angulo) + 0.03 * k, z), tinte, 0, girar(x=angulo))
    a.caja((5.5, 0.1, 0.1), (0, 2.46, 0.62), MADERA_OSCURA)
    a.caja((3.3, 0.52, 0.07), (0, 2.86, 0.74), BANDO, 0.015)
    a.texto("VULCANIZADORA", 0.36, (0, 2.87, 0.777), CREMA)
    a.marco = girar(y=math.pi)
    a.caja((3.3, 0.5, 0.07), (0, 3.16, 2.88), BANDO, 0.015)
    a.texto("FIERRO VIEJO", 0.4, (0, 3.16, 2.917), CREMA)
    a.marco = mover(0, 0, 0)
    for x, z in ((-1.4, -1.3), (1.6, -0.6), (0.4, -2.0)):
        a.marco = mover(x, 2.9 - (z + 1.05) * math.tan(angulo), z) @ girar(x=angulo)
        llanta(a, 0, 0, 0, 0.24, 0.13)
    a.marco = mover(0, 0, 0)
    a.tubo((-1.9, 2.4, -2.1), (-1.9, 3.75, -2.1), 0.1, 0.1, OXIDO, 8)
    a.tubo((-1.9, 3.7, -2.1), (-1.9, 3.85, -2.1), 0.17, 0.06, tono(OXIDO, 0.8), 8)
    marca("chimenea", (-1.9, 3.85, -2.1))

    # Un coche sobre blocks, con el cofre abierto.
    b.marco = mover(-1.15, 0, 1.62) @ girar(y=0.12)
    for x in (-0.75, 0.75):
        for z in (-0.38, 0.38):
            b.caja((0.3, 0.2, 0.2), (x, 0.22, z), BLOCK)
    b.caja((2.3, 0.36, 1.0), (0, 0.52, 0), AZUL_VIEJO, 0.06)
    b.tramos([(-0.45, [(-0.72, 0.69), (0.5, 0.69), (0.24, 1.06), (-0.5, 1.06)]), (0.45, [(-0.72, 0.69), (0.5, 0.69), (0.24, 1.06), (-0.5, 1.06)])],
             tono(AZUL_VIEJO, 0.9), 0.03)
    for z in (-0.46, 0.46):
        b.perfil([(-0.6, 0.73), (0.36, 0.73), (0.18, 1.0), (-0.44, 1.0)], z - 0.012, z + 0.012, HUECO)
    b.caja((0.62, 0.03, 0.92), (0.98, 1.0, 0), tono(AZUL_VIEJO, 0.8), 0, girar(z=1.0))
    b.caja((0.55, 0.06, 0.8), (0.82, 0.7, 0), HUECO)
    for x in (-0.75, 0.75):
        for z in (-0.51, 0.51):
            b.tubo((x, 0.45, z - 0.02), (x, 0.45, z + 0.02), 0.2, 0.2, HUECO, 10)
    b.caja((0.5, 0.05, 0.7), (-0.4, 1.09, 0.0), OXIDO, 0, girar(y=0.3))
    b.marco = mover(0, 0, 0)
    marca("soldadura", (-0.1, 0.8, 1.62))

    # Grúa de cadena con un motor colgando.
    for x in (0.75, 2.05):
        for z in (1.2, 2.0):
            a.tubo((x, 0.1, z), (x, 2.15, 1.6), 0.045, 0.045, AVISO, 6)
    a.tubo((0.6, 2.17, 1.6), (2.2, 2.17, 1.6), 0.055, 0.055, AVISO, 6)
    a.tubo((1.4, 2.15, 1.6), (1.4, 1.32, 1.6), 0.02, 0.02, METAL, 4)
    a.caja((0.55, 0.36, 0.38), (1.4, 1.14, 1.6), METAL, 0.03, girar(y=0.5))
    a.caja((0.3, 0.12, 0.42), (1.4, 1.36, 1.6), tono(OXIDO, 1.1), 0.01, girar(y=0.5))
    # Llantas, tambos y gas para soldar.
    for x, z, cuantas in ((2.3, 2.35, 4), (2.35, 0.95, 5), (-2.35, 0.75, 3), (-2.3, 2.4, 2)):
        for k in range(cuantas):
            llanta(b, x + 0.03 * (k % 2), 0.1 + k * 0.19, z, 0.26, 0.18, GOMA if k % 2 else tono(GOMA, 1.5))
    for x, z, tinte in ((1.95, -0.35, OXIDO), (2.35, -0.6, color("35596b")), (2.3, 0.1, tono(OXIDO, 0.8))):
        b.tubo((x, 0.12, z), (x, 0.78, z), 0.2, 0.2, tinte, 10)
    for x, tinte in ((-0.95, color("7d2b22")), (-0.72, color("3e6a4c"))):
        b.tubo((x, 0.12, -0.5), (x, 0.95, -0.5), 0.09, 0.09, tinte, 8)
        b.tubo((x, 0.95, -0.5), (x, 1.06, -0.5), 0.05, 0.03, METAL, 6)
    guardar("taller_interior", b, a)


def camion_de_ruta():
    """Base avanzada: un camión de pasajeros ponchado, entre bardas de llantas."""
    limpiar()
    b, a = Malla(), Malla()
    b.caja((4.9, 0.07, 4.9), (0, 0.035, 0), tono(TIERRA, 0.75), 0.02)

    def barda(_ancho, lado):
        for i, x in enumerate((-2.12, -1.6, -1.08, 1.08, 1.6, 2.12)):
            for k in range(4 if i % 2 else 3):
                llanta(b, x + 0.03 * ((i + k) % 2), 0.05 + k * 0.19, -0.27, 0.26, 0.18, GOMA if (i + k) % 2 else tono(GOMA, 1.55))
        # Tarimas paradas entre una y otra.
        for x in (-1.34, 1.86):
            for y in (0.2, 0.42, 0.64):
                b.caja((0.62, 0.11, 0.03), (x, y + 0.05, 0.02), tono(MADERA, 0.85 + 0.2 * y), 0, girar(x=-0.08, z=0.03))
        marco = b.marco.copy()
        for x in (-1.6, 1.6):
            saco(b, (marco @ mover(x, 0.82, -0.27)).translation, lado * math.pi / 2 + math.pi / 2, 0.46)
        b.marco = marco

    por_lado(b, (4.9, 4.9), barda)

    # El camión, a lo largo de X y con el frente hacia +X.
    z0 = -1.0
    b.caja((3.7, 0.62, 1.36), (-0.1, 0.72, z0), BANDO, 0.05)
    b.caja((3.7, 0.1, 1.4), (-0.1, 1.05, z0), CREMA, 0.01)
    b.caja((3.62, 0.62, 1.3), (-0.12, 1.38, z0), tono(BANDO_OSCURO, 1.1), 0.05)
    a.caja((3.72, 0.12, 1.4), (-0.1, 1.74, z0), CREMA, 0.05)
    for lado in (-1, 1):
        z = z0 + 0.655 * lado
        for i in range(6):
            x = -1.62 + i * 0.56
            tapada = (i + (lado > 0)) % 3 == 0
            b.caja((0.46, 0.44, 0.03), (x, 1.38, z), LAMINA_OSCURA if tapada else VIDRIO)
            if tapada:
                b.caja((0.4, 0.06, 0.02), (x, 1.4, z + 0.02 * lado), HUECO)
            else:
                b.caja((0.46, 0.025, 0.03), (x, 1.42, z + 0.01 * lado), CREMA)
        for x in (-1.25, 1.05):
            b.tubo((x, 0.3, z - 0.1 * lado), (x, 0.3, z + 0.05 * lado), 0.3, 0.3, GOMA, 14)
            b.tubo((x, 0.3, z + 0.045 * lado), (x, 0.3, z + 0.06 * lado), 0.15, 0.15, LAMINA, 10)
    b.caja((0.62, 1.15, 0.04), (0.55, 0.92, z0 + 0.69), HUECO)
    b.caja((0.04, 0.5, 1.1), (1.75, 1.36, z0), VIDRIO)
    b.caja((0.06, 0.2, 1.42), (1.78, 0.46, z0), METAL, 0.01)
    for z in (-0.45, 0.45):
        b.tubo((1.74, 0.72, z0 + z), (1.79, 0.72, z0 + z), 0.1, 0.1, CREMA, 10)
    a.caja((0.06, 0.34, 1.3), (1.74, 1.92, z0), HUECO, 0.01)
    a.marco = mover(1.773, 1.92, z0) @ girar(y=math.pi / 2)
    a.texto("AL FRENTE", 0.21, (0, 0, 0), AVISO)
    a.marco = mover(0, 0, 0)
    b.marco = mover(-0.75, 0.72, z0 + 0.683)
    b.texto("RUTA 8", 0.34, (0, 0, 0), CREMA)
    b.marco = girar(y=math.pi) @ mover(0.2, 0.72, -z0 + 0.683)
    b.texto("RUTA 8", 0.34, (0, 0, 0), CREMA)
    b.marco = mover(0, 0, 0)

    # Arriba: costales, bocina, antena y un tinaco amarrado.
    for i in range(5):
        saco(a, (-1.6 + i * 0.55, 1.8, z0 - 0.5), math.pi / 2)
        if i != 2:
            saco(a, (-1.6 + i * 0.55, 1.8, z0 + 0.5), math.pi / 2)
    corneta(a, 0.95, 1.98, z0 + 0.4, 0.5)
    corneta(a, 0.95, 1.98, z0 - 0.4, 2.7)
    a.tubo((-1.65, 1.8, z0), (-1.65, 3.9, z0), 0.035, 0.018, METAL, 5)
    for i in range(3):
        a.caja((0.5 - i * 0.12, 0.025, 0.025), (-1.65, 3.05 + i * 0.3, z0), METAL)
    a.marco = mover(0.3, 1.8, z0) @ girar(z=math.pi / 2)
    a.tubo((0.24, -0.4, 0), (0.24, 0.35, 0), 0.24, 0.24, color("2a2d30"), 12)
    a.marco = mover(0, 0, 0)

    # Toldo del camión a dos palos, con mesa y fogón debajo.
    for x in (-1.75, 0.9):
        a.tubo((x, 0.07, 1.42), (x, 1.5, 1.42), 0.03, 0.03, MADERA_OSCURA, 5)
    a.pieza([(-1.85, 1.76, z0 + 0.62), (1.0, 1.76, z0 + 0.62), (1.0, 1.47, 1.5), (-1.85, 1.47, 1.5), (-0.4, 1.46, 0.62)],
            [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]], LONA)
    a.caja((2.86, 0.16, 0.02), (-0.42, 1.41, 1.51), BANDO)
    b.caja((1.1, 0.06, 0.6), (-0.9, 0.6, 0.75), MADERA)
    for x in (-1.35, -0.45):
        b.caja((0.05, 0.52, 0.5), (x, 0.33, 0.75), MADERA_OSCURA)
    b.caja((0.3, 0.2, 0.22), (-1.15, 0.73, 0.75), METAL, 0.01)
    b.caja((0.42, 0.012, 0.36), (-0.65, 0.636, 0.75), CREMA)
    b.tubo((1.55, 0.07, 0.75), (1.55, 0.6, 0.75), 0.24, 0.24, tono(OXIDO, 0.8), 10)
    b.tubo((1.55, 0.6, 0.75), (1.55, 0.86, 0.75), 0.2, 0.23, tono(AZUL_VIEJO, 1.2), 12)
    b.tubo((1.55, 0.85, 0.75), (1.55, 0.862, 0.75), 0.2, 0.2, color("7a3a22"), 12)
    for x, z, t in ((1.65, 1.5, MADERA), (1.6, -0.02, MADERA_OSCURA)):
        b.caja((0.46, 0.32, 0.42), (x, 0.23, z), t, 0.02, girar(y=0.2))
    bandera(a, 1.95, 0.05, -1.95, 3.5)
    guardar("base_avanzada_interior", b, a)


def crear():
    mando()
    bodega()
    fierro_viejo()
    camion_de_ruta()
