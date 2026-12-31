"""Lo que la guerra le pone encima a un vehículo: orugas, rejas, ladrillos, redes rotas, troncos y tambos.

Lo usan los dos ejércitos. Todo en coordenadas del juego: metros, Y arriba y frente hacia -Z.
"""
import math
import random

from mathutils import Matrix, Vector

from comun import BANDO, TELA, TELA_CLARA, TELA_OSCURA, color, girar, mover, tono

FIERRO = color("37342f")
PULIDO = color("6b6860")
HULE = color("1f1d1b")
OXIDO = color("4e3326")
OXIDO_CLARO = color("694a35")
CORTEZA = color("40342a")
MADERA_VIVA = color("8a7050")
CUERDA = color("7d7053")
LONA = color("4f4a38")
LONA_CLARA = color("6a624b")
VERDE_VIEJO = color("3e4031")
HOYO = color("0f0e0d")
RETAZOS = [color("393a26"), color("463c28"), color("2a2c1f"), color("574b33"), color("332a21")]
# Lo que no es lámina: ver Malla.de_blando.
BLANDOS = [HULE, CORTEZA, MADERA_VIVA, CUERDA, LONA, LONA_CLARA] + RETAZOS


def sitio(x, y, z, rx=0.0, ry=0.0, rz=0.0):
    return mover(x, y, z) @ girar(rx, ry, rz)


class En:
    """Cambia el marco de la malla mientras dura el bloque: with En(m, sitio(...)):"""

    def __init__(self, m, marco):
        self.m, self.marco = m, marco

    def __enter__(self):
        self.guardado = self.m.marco
        self.m.marco = self.guardado @ self.marco
        return self.m

    def __exit__(self, *_):
        self.m.marco = self.guardado


def placa(x, y, z, hacia, sube=0.0):
    """Marco pegado a una cara: su +z sale de ella. "hacia": 0 atrás, pi adelante, pi/2 a la derecha. "sube": cuánto mira al cielo."""
    return sitio(x, y, z, -sube, hacia)


# --- Orugas ---

# A qué altura va la placa de los eslabones que tocan el suelo.
PISO = 0.035


def contorno_oruga(motriz, tensora, suelo, colgado=0.05, sosten=3):
    """La vuelta que da la banda, en (z, y). "motriz" va atrás y "tensora" adelante: (z, y, radio).

    "suelo" son la z donde empieza y donde acaba el tramo pegado al piso.
    """
    zt, yt, rt = tensora
    zm, ym, rm = motriz
    puntos = []
    # Por arriba, de adelante hacia atrás, colgando entre los rodillos.
    pasos = sosten * 4
    for i in range(pasos + 1):
        t = i / pasos
        panza = abs(math.sin(math.pi * sosten * t)) * colgado
        puntos.append((zt + (zm - zt) * t, yt + rt + (ym + rm - yt - rt) * t - panza))
    for i in range(1, 7):
        a = math.pi / 2 - i * math.pi * 0.72 / 6
        puntos.append((zm + math.cos(a) * rm, ym + math.sin(a) * rm))
    puntos.append((suelo[1] + 0.06, PISO + 0.03))
    n = 8
    for i in range(n + 1):
        puntos.append((suelo[1] + (suelo[0] - suelo[1]) * i / n, PISO))
    puntos.append((suelo[0] - 0.06, PISO + 0.03))
    for i in range(6):
        a = math.pi * 1.22 - i * math.pi * 0.72 / 6
        puntos.append((zt + math.cos(a) * rt, yt + math.sin(a) * rt))
    return puntos


def banda(m, x, ancho, contorno, eslabon=0.155, tinte=FIERRO, gastado=PULIDO):
    """Oruga eslabón por eslabón: la placa, la costilla que muerde y el diente de en medio."""
    vuelta = [Vector((z, y)) for z, y in contorno]
    largos = [(vuelta[(i + 1) % len(vuelta)] - p).length for i, p in enumerate(vuelta)]
    total = sum(largos)
    cuantos = int(total / eslabon)
    paso = total / cuantos
    i, resto = 0, 0.0
    azar = random.Random(int(x * 100))
    for k in range(cuantos):
        while resto > largos[i]:
            resto -= largos[i]
            i += 1
        a, b = vuelta[i], vuelta[(i + 1) % len(vuelta)]
        p = a.lerp(b, resto / max(largos[i], 1e-6))
        giro = girar(x=-math.atan2(b.y - a.y, b.x - a.x))
        with En(m, mover(x, p.y, p.x) @ giro):
            # El recorrido va con lo de afuera hacia arriba en el tramo alto: "y" local mira hacia afuera.
            m.caja((ancho, 0.038, paso * 0.8), (0, 0.0, 0), tono(tinte, azar.uniform(0.85, 1.12)))
            m.caja((ancho * 1.02, 0.03, 0.035), (0, 0.03, 0), gastado if azar.random() < 0.5 else tinte)
            m.caja((0.05, 0.07, 0.05), (0, -0.045, 0), tinte)
        resto += paso


def dentada(m, x, y, z, radio, ancho, dientes=12, tinte=FIERRO):
    """La rueda que jala la banda."""
    for lado in (-1, 1):
        a = x + ancho * 0.36 * lado
        m.torno([(-0.02, radio * 0.86), (0.02, radio * 0.86)], (a, y, z), tinte, lados=16)
        for i in range(dientes):
            b = i * math.tau / dientes
            m.caja((0.035, 0.07, 0.06), (a, y + math.sin(b) * radio * 0.92, z + math.cos(b) * radio * 0.92), PULIDO, 0, girar(x=math.pi / 2 - b))
    m.torno([(-ancho * 0.44, radio * 0.3), (-ancho * 0.36, radio * 0.42), (ancho * 0.36, radio * 0.42), (ancho * 0.44, radio * 0.3)], (x, y, z), OXIDO, lados=12)


def rodillo(m, x, y, z, radio, ancho):
    m.torno([(-ancho / 2, radio * 0.7), (-ancho / 2 + 0.02, radio), (ancho / 2 - 0.02, radio), (ancho / 2, radio * 0.7)], (x, y, z), HULE, lados=10)


def rueda_de_oruga(m, radio, ancho, plato=VERDE_VIEJO, agujeros=6):
    """Doble, con hule en la orilla, plato hundido y su maza con tornillos."""
    for lado in (-1, 1):
        a = ancho * 0.27 * lado
        w = ancho * 0.2
        m.torno([(-w, radio * 0.8), (-w, radio * 0.95), (-w * 0.7, radio), (w * 0.7, radio), (w, radio * 0.95), (w, radio * 0.8)], (a, 0, 0), HULE, lados=20)
        f = ancho / 2 * lado
        m.torno([(f - 0.004 * lado, radio * 0.82), (f + 0.008 * lado, radio * 0.78), (f - 0.035 * lado, radio * 0.6), (f - 0.045 * lado, radio * 0.36),
                 (f + 0.01 * lado, radio * 0.3), (f + 0.03 * lado, radio * 0.2), (f + 0.032 * lado, 0.001)], (0, 0, 0), plato, lados=20, tapas=False)
        for i in range(agujeros):
            b = i * math.tau / agujeros
            m.caja((0.014, 0.062, 0.075), (f - 0.034 * lado, math.sin(b) * radio * 0.56, math.cos(b) * radio * 0.56), HOYO, 0, girar(x=-b))
            b += 0.3
            m.caja((0.014, 0.022, 0.022), (f + 0.014 * lado, math.sin(b) * radio * 0.25, math.cos(b) * radio * 0.25), FIERRO, 0, girar(x=-b))


# --- Llantas ---

def llanta(m, radio, ancho, rin=VERDE_VIEJO, tacos=13, tornillos=6):
    """Hule con hombro redondo, taco grueso en espiga y rin hundido con lodo."""
    w = ancho / 2
    m.torno([(-w, radio * 0.6), (-w * 1.02, radio * 0.78), (-w * 0.94, radio * 0.93), (-w * 0.72, radio * 0.985), (w * 0.72, radio * 0.985),
             (w * 0.94, radio * 0.93), (w * 1.02, radio * 0.78), (w, radio * 0.6)], (0, 0, 0), HULE, lados=20)
    for i in range(tacos):
        for lado in (-1, 1):
            b = (i + (0.5 if lado > 0 else 0.0)) * math.tau / tacos
            with En(m, girar(x=-b) @ mover(0, radio, 0)):
                m.caja((w * 0.92, 0.05, radio * 0.2), (w * 0.5 * lado, 0, 0), tono(HULE, 0.86), 0, girar(y=0.42 * lado))
                m.caja((0.03, 0.1, radio * 0.17), (w * 0.98 * lado, -0.055, 0), tono(HULE, 0.86))
    for lado in (-1, 1):
        f = w * lado
        m.torno([(f + 0.006 * lado, radio * 0.62), (f + 0.012 * lado, radio * 0.56), (f - 0.04 * lado, radio * 0.5), (f - 0.05 * lado, radio * 0.34),
                 (f - 0.012 * lado, radio * 0.27), (f + 0.012 * lado, radio * 0.19), (f + 0.016 * lado, 0.001)], (0, 0, 0), rin, lados=18, tapas=False)
        for i in range(tornillos):
            b = i * math.tau / tornillos
            m.caja((0.018, 0.026, 0.026), (f - 0.028 * lado, math.sin(b) * radio * 0.36, math.cos(b) * radio * 0.36), PULIDO, 0, girar(x=-b))


# --- Blindaje añadido ---

def ladrillos(m, columnas, filas, paso, tamano, faltan=(), tinte=TELA, semilla=3):
    """Bloques reactivos sobre el plano xy del marco; +z es hacia afuera. Donde falta uno, quedan sus pernos."""
    azar = random.Random(semilla)
    for i in range(columnas):
        for k in range(filas):
            x, y = (i - (columnas - 1) / 2) * paso[0], (k - (filas - 1) / 2) * paso[1]
            if (i, k) in faltan:
                m.caja((tamano[0] * 0.92, tamano[1] * 0.92, 0.012), (x, y, 0.0), OXIDO)
                for dx in (-0.3, 0.3):
                    m.tubo((x + dx * tamano[0], y, 0), (x + dx * tamano[0], y, 0.05), 0.014, 0.014, FIERRO, 5)
                continue
            suelto = azar.random() < 0.07
            m.caja(tamano, (x, y, tamano[2] / 2 + 0.004), [tinte, TELA_OSCURA, TELA_CLARA][azar.randrange(3)] if tinte is TELA else tono(tinte, azar.uniform(0.85, 1.1)),
                   0.012, girar(z=azar.uniform(-0.03, 0.03) + (0.18 if suelto else 0.0), x=azar.uniform(-0.04, 0.04)))


def reja(m, largo, alto, barras=6, postes=4, golpe=None, tinte=FIERRO, fuera=0.16):
    """Barrotes contra cohetes en el plano xy del marco, con sus brazos hacia -z. "golpe": x donde quedó doblada."""
    for i in range(barras):
        y = (i / (barras - 1) - 0.5) * alto
        tramos = 1 if golpe is None else 6
        for t in range(tramos):
            x0, x1 = (-0.5 + t / tramos) * largo, (-0.5 + (t + 1) / tramos) * largo
            if golpe is not None:
                d0, d1 = (0.17 * math.exp(-((x - golpe) / 0.24) ** 2) * (1.0 - abs(y) / alto) for x in (x0, x1))
                if abs((x0 + x1) / 2 - golpe) < 0.16 and i in (barras // 2, barras // 2 - 1):
                    continue
            else:
                d0 = d1 = 0.0
            m.tubo((x0, y, -d0), (x1, y, -d1), 0.017, 0.017, tinte if (i + t) % 4 else OXIDO, 5)
    for i in range(postes):
        x = (i / (postes - 1) - 0.5) * (largo - 0.08)
        m.caja((0.035, alto + 0.08, 0.025), (x, 0, 0.012), OXIDO)
        for y in (-0.3, 0.3):
            m.tubo((x, y * alto, 0), (x, y * alto * 0.8, -fuera), 0.014, 0.014, FIERRO, 5)


def malla_soldada(m, ancho, fondo, paso=0.15, tinte=FIERRO, grueso=0.012, faltan=0.0, semilla=5):
    """Rejilla de varilla en el plano xz del marco."""
    azar = random.Random(semilla)
    for i in range(int(ancho / paso) + 1):
        x = -ancho / 2 + i * paso
        corta = fondo * (0.55 if azar.random() < faltan else 1.0)
        m.caja((grueso, grueso, corta), (x, 0, (corta - fondo) / 2), tinte)
    for i in range(int(fondo / paso) + 1):
        z = -fondo / 2 + i * paso
        corta = ancho * (0.6 if azar.random() < faltan else 1.0)
        m.caja((corta, grueso, grueso), ((corta - ancho) / 2, grueso, z), tinte)


def retazo(m, p, lado, alto, tinte, giro):
    """Un pedazo de trapo: pirámide casi plana, que se ve por los dos lados."""
    with En(m, mover(*p) @ giro):
        a, b = lado / 2, alto / 2
        m.pieza([(-a, -b, 0), (a, -b * 0.8, 0), (a * 0.8, b, 0), (-a * 0.9, b * 0.9, 0), (0, 0, 0.022)],
                [(3, 2, 1, 0), (0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], tinte)


def red(m, ancho, fondo, tupida=0.62, paso=0.13, cuelga=0.10, semilla=7, tintes=RETAZOS):
    """Red de camuflaje rota en el plano xz del marco: tiras amarradas que cuelgan entre los apoyos."""
    azar = random.Random(semilla)
    nx, nz = max(int(ancho / paso), 1), max(int(fondo / paso), 1)
    for i in range(nx):
        for k in range(nz):
            u, v = (i + 0.5) / nx, (k + 0.5) / nz
            # Rota por la orilla y con hoyos por dentro.
            orilla = min(u, 1 - u, v, 1 - v)
            if azar.random() > tupida + orilla * 0.7:
                continue
            baja = cuelga * (math.sin(u * math.pi) * math.sin(v * math.pi)) + azar.uniform(0, 0.03)
            retazo(m, ((u - 0.5) * ancho + azar.uniform(-0.03, 0.03), -baja, (v - 0.5) * fondo + azar.uniform(-0.03, 0.03)),
                   paso * azar.uniform(0.6, 1.5), paso * azar.uniform(0.5, 1.0), azar.choice(tintes),
                   girar(x=-math.pi / 2 + azar.uniform(-0.35, 0.35), y=0) @ girar(z=azar.uniform(0, math.tau)))


def flecos(m, desde, hasta, largo, cuantos, tintes=RETAZOS, semilla=11, ancho=0.075):
    """Tiras de hule o trapo colgando de una orilla."""
    azar = random.Random(semilla)
    a, b = Vector(desde), Vector(hasta)
    giro = math.atan2((b - a).x, (b - a).z)
    for i in range(cuantos):
        if azar.random() < 0.12:
            continue
        p = a.lerp(b, (i + 0.5) / cuantos)
        l = largo * azar.uniform(0.55, 1.15)
        m.caja((0.012, l, ancho * azar.uniform(0.7, 1.2)), (p.x, p.y - l / 2, p.z), azar.choice(tintes), 0,
               girar(y=giro + azar.uniform(-0.25, 0.25), x=azar.uniform(-0.12, 0.12)))


# --- Lo que se carga ---

def tronco(m, desde, hasta, radio):
    """Para desatascarse: corteza, puntas cortadas y dos amarres."""
    a, b = Vector(desde), Vector(hasta)
    azar = random.Random(4)
    cortes = [a.lerp(b, t) for t in (0, 0.22, 0.45, 0.7, 1.0)]
    radios = [radio * azar.uniform(0.9, 1.1) for _ in cortes]
    for i in range(4):
        m.tubo(cortes[i], cortes[i + 1], radios[i], radios[i + 1], tono(CORTEZA, azar.uniform(0.85, 1.15)), 9)
    eje = (b - a).normalized()
    for p, r, s in ((a, radios[0], -1), (b, radios[-1], 1)):
        m.tubo(p, p + eje * 0.012 * s, r * 0.9, r * 0.88, MADERA_VIVA, 9)
    for t in (0.2, 0.8):
        p = a.lerp(b, t)
        m.tubo(p - eje * 0.025, p + eje * 0.025, radio * 1.14, radio * 1.14, FIERRO, 9)


def tambo(m, desde, hasta, radio, tinte, amarre=True):
    """Doscientos litros: dos costillas, tapas hundidas y su cincho."""
    a, b = Vector(desde), Vector(hasta)
    eje = (b - a).normalized()
    largo = (b - a).length
    m.tubo(a, b, radio, radio, tinte, 14)
    for t in (0.0, 0.34, 0.66, 1.0):
        p = a + eje * largo * t
        m.tubo(p - eje * 0.012, p + eje * 0.012, radio * 1.045, radio * 1.045, tono(tinte, 0.85), 14)
    if amarre:
        for t in (0.17, 0.83):
            p = a + eje * largo * t
            m.tubo(p - eje * 0.018, p + eje * 0.018, radio * 1.07, radio * 1.07, FIERRO, 14)


def bidon(m, tinte=VERDE_VIEJO):
    """De veinte litros, parado en el origen del marco."""
    m.caja((0.16, 0.42, 0.33), (0, 0.21, 0), tinte, 0.03)
    for lado in (-1, 1):
        for giro in (0.72, -0.72):
            m.caja((0.012, 0.34, 0.03), (0.082 * lado, 0.21, 0), tono(tinte, 0.75), 0, girar(x=giro))
    m.caja((0.03, 0.03, 0.2), (0, 0.45, 0.02), tinte)
    m.tubo((0, 0.42, -0.12), (0, 0.47, -0.13), 0.028, 0.028, FIERRO, 6)


def bulto(m, largo, radio, tinte=LONA, semilla=2):
    """Lona o cobija enrollada a lo largo del eje x del marco, con sus mecates."""
    azar = random.Random(semilla)
    n = 6
    niveles = [(-largo / 2 + largo * i / n, radio * azar.uniform(0.86, 1.1) * (0.72 if i in (0, n) else 1.0)) for i in range(n + 1)]
    m.torno(niveles, (0, 0, 0), tinte, lados=10)
    for t in (-0.28, 0.27):
        m.torno([(-0.014, radio * 1.07), (0.014, radio * 1.07)], (largo * t, 0, 0), CUERDA, lados=10)


def costal(m, tinte=color("6b6048"), semilla=0):
    """Un costal vencido por su peso, acostado a lo largo de z."""
    azar = random.Random(semilla)
    a, h, f = 0.13 * azar.uniform(0.92, 1.08), 0.085, 0.24 * azar.uniform(0.92, 1.08)
    m.anillos([(0.0, a * 0.86, f * 0.88), (h * 0.45, a * 1.04, f * 1.02), (h * 1.05, a * 0.98, f * 0.96), (h * 1.6, a * 0.66, f * 0.7)], (0, 0, 0), tono(tinte, azar.uniform(0.8, 1.1)))


def costales(m, x, y, z, cuantos, paso, a_lo_ancho=False, pisos=1, semilla=0):
    for piso in range(pisos):
        for i in range(cuantos - piso):
            d = (i + piso * 0.5) * paso
            with En(m, sitio(x + (d if a_lo_ancho else 0), y + piso * 0.13, z + (0 if a_lo_ancho else d), 0, (math.pi / 2 if a_lo_ancho else 0) + 0.1 * ((i * 7 + piso) % 3 - 1))):
                costal(m, semilla=semilla + i + piso * 10)


def caja_estiba(m, tamano, tinte=TELA_OSCURA):
    """Cajón de lámina con tapa, bisagras y candado. El origen es el centro de su base."""
    x, y, z = tamano
    m.caja((x, y * 0.76, z), (0, y * 0.38, 0), tinte, 0.014)
    m.caja((x * 1.04, y * 0.2, z * 1.02), (0, y * 0.88, 0), tono(tinte, 1.08) if tinte not in (TELA, TELA_OSCURA, TELA_CLARA) else tinte, 0.014)
    for dz in (-0.28, 0.28):
        m.caja((x * 1.08, 0.05, 0.05), (0, y * 0.74, z * dz), FIERRO)


def cable(m, puntos, radio=0.018, tinte=FIERRO, ojos=True):
    """Cable de remolque: va por los puntos y acaba en dos ojillos."""
    puntos = [Vector(p) for p in puntos]
    for a, b in zip(puntos, puntos[1:]):
        m.tubo(a, b, radio, radio, tinte, 6)
    if ojos:
        for p in (puntos[0], puntos[-1]):
            m.caja((0.07, 0.05, 0.09), p, PULIDO, 0.012)


def eslabones(m, cuantos, ancho=0.36, paso=0.15):
    """Oruga de repuesto colgada como blindaje: en el plano xy del marco, hacia +z."""
    for i in range(cuantos):
        y = (i - (cuantos - 1) / 2) * paso
        m.caja((ancho, paso * 0.82, 0.035), (0, y, 0.02), tono(FIERRO, 1.0 + 0.12 * (i % 2)))
        m.caja((ancho * 1.02, 0.032, 0.03), (0, y, 0.05), PULIDO if i % 2 else FIERRO)
        m.caja((0.05, 0.05, 0.05), (0, y, 0.05), FIERRO)


def faro(m, x, y, z, radio, vidrio, roto=False):
    """Con su defensa de varilla."""
    m.tubo((x, y, z), (x, y, z - 0.09), radio * 0.8, radio, FIERRO, 12)
    m.tubo((x, y, z - 0.088), (x, y, z - 0.1), radio * 0.9, radio * 0.86, HOYO if roto else vidrio, 12)
    for d in (-0.5, 0.0, 0.5):
        m.tubo((x + d * radio * 1.6, y - radio * 1.25, z - 0.02), (x + d * radio * 1.6, y + radio * 1.25, z - 0.13), 0.008, 0.008, FIERRO, 4)


def escotilla(m, x, y, z, radio, tinte=TELA_OSCURA, abierta=None):
    """Aro, tapa y bisagra. "abierta" es hacia dónde (radianes) quedó levantada la tapa."""
    m.torno([(0.0, radio * 1.12), (0.035, radio * 1.1), (0.045, radio * 0.98)], (x, y, z), FIERRO, 'y', 16)
    if abierta is None:
        m.torno([(0.04, radio * 0.96), (0.075, radio * 0.9), (0.09, radio * 0.5)], (x, y, z), tinte, 'y', 16)
        m.caja((0.05, 0.03, radio * 0.7), (x, y + 0.1, z), FIERRO, 0.008)
    else:
        m.torno([(0.044, radio * 0.94), (0.048, radio * 0.94)], (x, y, z), HOYO, 'y', 16)
        with En(m, sitio(x, y + 0.05, z, 0, abierta, 0) @ mover(0, 0, radio) @ girar(x=-1.35) @ mover(0, 0, radio)):
            m.torno([(-0.025, radio * 0.94), (0.025, radio * 0.94)], (0, 0, 0), tinte, 'y', 16)


def periscopio(m, x, y, z, giro, vidrio):
    with En(m, sitio(x, y, z, 0, giro, 0)):
        m.caja((0.14, 0.08, 0.09), (0, 0.04, 0), FIERRO, 0.01)
        m.caja((0.11, 0.045, 0.01), (0, 0.045, -0.048), vidrio)


def antena(m, x, y, z, alto=1.7, inclina=0.12, trapo=True):
    m.tubo((x, y, z), (x, y + 0.12, z), 0.028, 0.018, FIERRO, 6)
    punta = (x - 0.03, y + alto, z + alto * inclina)
    m.tubo((x, y + 0.1, z), punta, 0.009, 0.004, FIERRO, 4)
    if trapo:
        p = Vector((x, y + 0.1, z)).lerp(Vector(punta), 0.72)
        m.caja((0.01, 0.13, 0.3), (p.x, p.y, p.z + 0.15), BANDO, 0, girar(x=0.22))


def brochazo(m, largo, ancho, tinte=BANDO, semilla=1):
    """Una franja pintada a mano: en el plano xy del marco, con las puntas disparejas."""
    azar = random.Random(semilla)
    n = 5
    puntos, caras = [], []
    for z in (0.0, 0.006):
        for k in range(n):
            y = (k / (n - 1) - 0.5) * ancho
            puntos.append((-largo / 2 + azar.uniform(-0.05, 0.05), y, z))
        for k in range(n):
            y = (0.5 - k / (n - 1)) * ancho
            puntos.append((largo / 2 + azar.uniform(-0.07, 0.07), y, z))
    m2 = 2 * n
    caras.append(list(range(m2 - 1, -1, -1)))
    caras.append(list(range(m2, 2 * m2)))
    for k in range(m2):
        caras.append([k, (k + 1) % m2, (k + 1) % m2 + m2, k + m2])
    m.pieza(puntos, caras, tinte)


def franjas(m, largo, ancho, tinte=BANDO):
    """La marca de un ejército regular: dos barras parejas, pintadas con plantilla. En el plano xy del marco."""
    m.caja((largo, ancho * 0.36, 0.008), (0, ancho * 0.3, 0.004), tinte)
    m.caja((largo * 0.6, ancho * 0.36, 0.008), (-largo * 0.2, -ancho * 0.3, 0.004), tinte)


def franjas_de_techo(m, x, y, z, largo, ancho):
    with En(m, sitio(x, y, z, -math.pi / 2)):
        franjas(m, largo, ancho)


def rejilla(m, ancho, fondo, persianas=7, tinte=FIERRO):
    """Respiradero del motor en el plano xz del marco."""
    m.caja((ancho, 0.02, fondo), (0, 0.0, 0), HOYO)
    for lado in (-1, 1):
        m.caja((0.05, 0.05, fondo + 0.06), (lado * ancho / 2, 0.02, 0), tinte, 0.008)
        m.caja((ancho + 0.06, 0.05, 0.05), (0, 0.02, lado * fondo / 2), tinte, 0.008)
    for i in range(persianas):
        z = (i + 0.5) / persianas * fondo - fondo / 2
        m.caja((ancho, 0.012, fondo / persianas * 0.8), (0, 0.025, z), tinte, 0, girar(x=0.5))


def parche(m, ancho, alto, tinte=OXIDO):
    """Placa soldada encima de un hoyo, en el plano xy del marco."""
    m.caja((ancho, alto, 0.02), (0, 0, 0.01), tinte, 0.005)
    for dx in (-0.42, 0.42):
        for dy in (-0.4, 0.4):
            m.tubo((dx * ancho, dy * alto, 0.015), (dx * ancho, dy * alto, 0.032), 0.016, 0.014, FIERRO, 6)


def guardabarros(m, x, z, radio, ancho, tinte=TELA_OSCURA, mella=False):
    """Arco de lámina sobre la rueda, con su ceja. Con "mella", le falta el último tramo."""
    tramos = 7
    for i in range(tramos - (1 if mella else 0)):
        a = math.pi * (0.06 + 0.88 * (i + 0.5) / tramos)
        largo = radio * 1.16 * math.pi * 0.88 / tramos * 1.08
        giro = girar(x=math.pi / 2 - a)
        y, zz = radio + math.sin(a) * radio * 1.16, z + math.cos(a) * radio * 1.16
        m.caja((ancho, 0.03, largo), (x, y, zz), tinte, 0.006, giro)
        lado = 1 if x > 0 else -1
        m.caja((0.025, 0.07, largo), (x + ancho / 2 * lado, y - 0.02, zz), tinte, 0.006, giro)


def ametralladora_pesada(m, tinte=FIERRO, caja_tinte=VERDE_VIEJO):
    """Con la culata en el origen del marco y el cañón hacia -z. Devuelve la z de la boca."""
    m.caja((0.1, 0.13, 0.62), (0, 0, -0.18), tinte, 0.012)
    m.caja((0.085, 0.05, 0.4), (0, 0.085, -0.2), tono(tinte, 1.25), 0.01)
    m.tubo((0, 0.0, -0.48), (0, 0.0, -0.86), 0.046, 0.042, tinte, 10)
    for i in range(5):
        m.tubo((0, 0, -0.52 - 0.065 * i), (0, 0, -0.535 - 0.065 * i), 0.058, 0.058, tinte, 10)
    m.tubo((0, 0.0, -0.84), (0, 0.0, -1.34), 0.022, 0.02, tinte, 8)
    m.tubo((0, 0.0, -1.3), (0, 0.0, -1.46), 0.036, 0.046, tinte, 8)
    m.caja((0.2, 0.2, 0.3), (0.17, -0.06, -0.16), caja_tinte, 0.018)
    m.caja((0.08, 0.03, 0.12), (0.09, 0.05, -0.16), color("8a7238"))
    for lado in (-1, 1):
        m.tubo((0.03 * lado, 0.0, 0.12), (0.09 * lado, 0.04, 0.22), 0.012, 0.012, tinte, 6)
        m.tubo((0.09 * lado, -0.03, 0.22), (0.09 * lado, 0.1, 0.22), 0.016, 0.016, HULE, 6)
    return -1.46
