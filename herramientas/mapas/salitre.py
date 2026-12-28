"""Villa Salitre: una ciudad de 512 m partida por un río, con mina de sal y bodega de vino.

Se dibuja la mitad del oeste; la del este sale girada 180 grados.
Uso: python herramientas/mapas/salitre.py
"""
import math
import random

from dibujo import Mapa

LADO = 512
CALLE = 6
m = Mapa(".", 1702, LADO)

# --- El río baja de norte a sur, con curvas ---
MEDIO_RIO = 6


def centro_rio(y):
    d = y - (LADO - 1) / 2.0
    return (LADO - 1) / 2.0 + 24 * math.sin(d / 82.0) * min(1.0, abs(d) / 60.0)


for y in range(LADO):
    c = centro_rio(y)
    m.rellenar("~", math.ceil(c - MEDIO_RIO), y, 2 * MEDIO_RIO, 1)


def orilla(y, alto):
    """Primera celda de agua del lado oeste en esas filas."""
    return min(m.celdas[j].index("~") for j in range(y, y + alto))


# --- Calles: cinco cruzan el río y las demás llegan a él ---
COLUMNAS = (24, 74, 124, 174)
FILAS = (48, 98, 148, 200, 253, 306, 358, 408, 458)
PUENTES = (48, 148, 253)
for y in FILAS:
    m.rellenar(":", 0, y, orilla(y, CALLE) - (0 if y in PUENTES or LADO - CALLE - y in PUENTES else 5), CALLE)


def corrido(columna, y):
    """Las dos calles de afuera son viejas y no van derechas."""
    return round(5 * math.sin(y / 58.0 + columna * 2.1)) if columna < 2 else 0


for i, x in enumerate(COLUMNAS):
    for y in range(LADO):
        m.rellenar(":" if i > 1 else "=", x + corrido(i, y), y, CALLE, 1, ".")
for y in PUENTES:
    aguas = [i for j in range(y, y + CALLE) for i, c in enumerate(m.celdas[j]) if c == "~"]
    izquierda, derecha = min(aguas), max(aguas)
    if LADO - CALLE - y == y:
        izquierda = min(izquierda, LADO - 1 - derecha)
        derecha = LADO - 1 - izquierda
    m.rellenar("P", izquierda, y, derecha - izquierda + 1, CALLE)

# --- Manzanas: columna 1 a 4 y renglón 0 a 9. La 0 es campo ---
COLUMNA = [0] + [x + CALLE for x in COLUMNAS]
Y = [0] + [y + CALLE for y in FILAS]
ALTO = [b - a for a, b in zip(Y, list(FILAS) + [LADO])]
ANCHO = 44


def equis(c, r):
    """Dónde empieza la manzana: sigue a la calle que tiene a la izquierda."""
    return COLUMNA[c] + (corrido(c - 1, Y[r] + ALTO[r] // 2) if c else 0)


def casa(x, y, ancho, alto):
    m.rellenar("B", x, y, ancho, alto)


def barda(x, y, ancho, alto, simbolo="+"):
    m.rellenar(simbolo, x, y, ancho, alto, ".,")


def barrio(c, r):
    """Casas con patio: cuatro al frente y cuatro atrás. Las bardas siguen la calle y los linderos."""
    x0, y0, alto = equis(c, r), Y[r], ALTO[r]
    lote = 11
    filas = ([], [])
    for i in range(4):
        for atras in (0, 1):
            if m.azar.random() < 0.12:
                # Un lote baldío con árboles.
                m.sembrar("T", 3, x0 + 1 + i * lote, y0 + 3 + atras * (alto // 2), 9, alto // 2 - 6, ".")
                continue
            w, h = m.azar.choice(((8, 6), (6, 8), (8, 8), (7, 7), (7, 9), (6, 6)))
            x = x0 + 2 + i * lote + m.azar.randrange(0, 9 - w)
            hondo = m.azar.randrange(1, 5)
            y = y0 + hondo if not atras else y0 + alto - hondo - h
            # La que tapaba una calle se corre, o no se construye.
            for otra in (x, x + 2, x - 2, x + 4, x - 4):
                if all(m.en(a, b) == "." for a in range(otra - 1, otra + w + 1) for b in range(y, y + h)):
                    casa(otra, y, w, h)
                    filas[atras].append((otra, y, w, h))
                    break
    for atras, casas in enumerate(filas):
        for k, (x, y, w, h) in enumerate(casas):
            # La de la calle cierra el patio hasta la casa de junto, si no queda un portón.
            if k + 1 < len(casas):
                hueco = casas[k + 1][0] - x - w
                if m.azar.random() < (0.45 if hueco < 6 else 0.8):
                    barda(x + w, y if not atras else y + h - 1, hueco, 1, "#")
            # La del lindero sale de la esquina de atrás.
            if m.azar.random() < 0.5:
                largo = m.azar.randrange(3, 7)
                barda(x if k % 2 else x + w - 1, y + h if not atras else y - largo, 1, largo, m.azar.choice("+##"))
    # Al fondo de los patios, los árboles; en medio pasa el callejón.
    for y in (y0 + 13, y0 + alto - 17):
        m.sembrar("T", 5, x0 + 2, y, ANCHO - 4, 4, ".")


def centro(c, r, forma, ancho=ANCHO):
    """Departamentos y comercios sobre banqueta."""
    x0, y0, alto = equis(c, r), Y[r], ALTO[r]
    m.rellenar(",", x0, y0, ancho, alto, ".")
    if forma == 0:  # Dos largos y un jardín en medio.
        casa(x0 + 3, y0 + 4, 24, 8)
        casa(x0 + 3, y0 + alto - 12, 24, 8)
        casa(x0 + ancho - 11, y0 + 4, 8, 7)
        casa(x0 + ancho - 11, y0 + alto - 11, 8, 7)
        m.rellenar(".", x0 + 5, y0 + 16, ancho - 12, alto - 32)
        m.sembrar("T", 6, x0 + 5, y0 + 16, ancho - 12, alto - 32, ".")
        barda(x0 + 12, y0 + alto // 2, 6, 1)
    elif forma == 1:  # En U.
        casa(x0 + 3, y0 + 4, 8, 20)
        casa(x0 + 3, y0 + alto - 12, 20, 8)
        casa(x0 + ancho - 11, y0 + 4, 8, 20)
        casa(x0 + 16, y0 + 4, 7, 7)
        casa(x0 + ancho - 11, y0 + alto - 11, 8, 7)
        barda(x0 + 15, y0 + 18, 5, 1)
        barda(x0 + ancho - 16, y0 + 28, 1, 5)
    elif forma == 2:  # Comercios alrededor y un estacionamiento.
        for i in range(3):
            casa(x0 + 3 + i * 14, y0 + 4, 8 if i != 1 else 9, 7)
            casa(x0 + 3 + i * 14, y0 + alto - 11, 9 if i != 1 else 8, 7)
        casa(x0 + 3, y0 + alto // 2 - 4, 7, 8)
        m.rellenar(":", x0 + 14, y0 + 15, ancho - 19, alto - 30)
        barda(x0 + 18, y0 + 14, 6, 1)
        barda(x0 + 22, y0 + alto - 15, 6, 1)
    else:  # Mercado de lámina y un edificio.
        casa(x0 + 4, y0 + 5, 20, 14)
        casa(x0 + ancho - 11, y0 + 5, 8, 24)
        casa(x0 + 4, y0 + alto - 12, 18, 8)
        barda(x0 + 26, y0 + alto - 9, 5, 1)
        barda(x0 + 6, y0 + 24, 6, 1)
    # Árboles de banqueta, en la orilla de la calle.
    for x in range(x0 + 13, x0 + ancho - 3, 14):
        for y in (y0 + 1, y0 + alto - 2):
            if m.azar.random() < 0.6:
                m.rellenar("T", x, y, 1, 1, ",")


def plaza(c, r, ancho=ANCHO, con_kiosco=False):
    x0, y0, alto = equis(c, r), Y[r], ALTO[r]
    m.rellenar(",", x0, y0, ancho, alto)
    # Cuatro jardines con una jardinera al frente y, en medio, la fuente.
    w, h = (ancho - 18) // 2, (alto - 18) // 2
    for x in (x0 + 4, x0 + ancho - 4 - w):
        for y in (y0 + 4, y0 + alto - 4 - h):
            m.rellenar(".", x, y, w, h)
            m.sembrar("T", 11, x, y, w, h, ".")
            barda(x + 2, y - 1, 5, 1)
            barda(x + w - 7, y + h, 5, 1)
    cx, cy = x0 + ancho // 2, y0 + alto // 2
    m.rellenar(",", cx - 7, cy - 7, 14, 14)
    m.rellenar("X", cx - 3, cy - 2, 6, 4)
    m.rellenar("X", cx - 2, cy - 3, 4, 6)
    m.adorno("kiosco" if con_kiosco else "fuente", cx, cy)
    for dx, dy, giro in ((-6, -4, 90), (-6, 4, 90), (6, -4, 270), (6, 4, 270)):
        m.adorno("banca", cx + dx, cy + dy, giro)


def bloque(pieza, x, y, ancho, alto, giro=0):
    """Una pieza que estorba: sus celdas y su dibujo."""
    m.rellenar("X", x, y, ancho, alto)
    m.adorno(pieza, x + ancho / 2.0, y + alto / 2.0, giro)


def monton(x, y):
    """Las esquinas del cerro quedan libres."""
    m.rellenar("X", x + 1, y + 1, 6, 6)
    m.adorno("monton_sal", x + 4, y + 4, m.azar.randrange(4) * 90)


def vias(y, desde, hasta):
    for x in range(desde, hasta, 6):
        m.adorno("via", x + 3, y + 0.5)


# --- Al norte, el patio del tren y los cerros de sal ---
for y in (10, 18, 26):
    vias(y, 0, 210)
for x, y, pieza in ((34, 9, "tolva"), (45, 9, "tolva"), (56, 9, "tolva"), (84, 17, "caja"), (95, 17, "tolva"),
                    (106, 25, "caja"), (134, 25, "caja"), (145, 25, "caja"), (138, 9, "tolva"), (149, 9, "tolva"),
                    (160, 17, "tolva"), (6, 17, "caja"), (184, 9, "caja")):
    bloque("vagon_" + pieza, x, y, 10, 3)
for x, y in ((33, 33), (44, 35), (56, 33), (84, 34), (95, 33), (110, 35)):
    monton(x, y)
casa(134, 33, 16, 10)
casa(156, 34, 12, 10)
barda(184, 34, 8, 1)
barda(196, 24, 1, 6)

# --- La mina ---
m.rellenar(",", COLUMNA[1], Y[1], ANCHO, ALTO[1], ".")
m.rellenar(",", COLUMNA[2], Y[1], ANCHO, ALTO[1], ".")
bloque("castillete", 48, 70, 8, 8)
casa(33, 58, 12, 16)
casa(60, 58, 10, 14)
casa(34, 83, 18, 10)
monton(61, 82)
casa(84, 58, 24, 12)
casa(84, 80, 14, 12)
monton(104, 81)
monton(114, 76)
for x, y, ancho, alto in ((113, 56, 2, 12), (102, 74, 6, 2)):
    m.rellenar("#", x, y, ancho, alto)
barda(56, 90, 1, 5)
barda(46, 58, 6, 1)
barda(86, 75, 8, 1)

# --- Barrios y centro ---
for c, r in ((3, 1), (1, 2), (2, 2), (1, 3), (2, 3), (2, 5), (1, 6), (2, 6), (1, 7), (3, 8), (4, 1)):
    barrio(c, r)
for c, r, forma in ((3, 2, 2), (3, 3, 0), (3, 4, 1), (3, 5, 3), (3, 6, 0), (3, 7, 1), (2, 4, 2)):
    centro(c, r, forma)
for r, forma in ((2, 1), (3, 2), (6, 3), (7, 0), (8, 2)):
    centro(4, r, forma, min(ANCHO, orilla(Y[r], ALTO[r]) - COLUMNA[4] - 5))
plaza(4, 4, orilla(Y[4], ALTO[4]) - COLUMNA[4] - 6)
plaza(4, 5, orilla(Y[5], ALTO[5]) - COLUMNA[4] - 6, True)

# --- La bodega de vino, al sur, con sus viñedos ---
m.rellenar(",", COLUMNA[2], Y[7], ANCHO, ALTO[7], ".")
casa(83, 368, 24, 12)
casa(83, 392, 16, 12)
for i in range(3):
    bloque("tanque_vino", 111 + (i % 2) * 7, 368 + i * 6, 4, 4)
for x, y in ((102, 386), (108, 386), (104, 392), (112, 398), (104, 400)):
    bloque("barricas", x, y, 4, 2)
for r, columnas in ((8, (1, 2)), (9, (1, 2, 3))):
    for c in columnas:
        for y in range(Y[r] + 5, Y[r] + ALTO[r] - 4, 4):
            for x in range(equis(c, r) + 5, equis(c, r) + 36, 6):
                if m.azar.random() < 0.9:
                    m.adorno("vid", x + 3, y + 0.5)
        barda(COLUMNA[c] + 10, Y[r] + 2, 9, 1)
casa(35, 472, 7, 8)

# --- La base: la primera mitad, abierta; atrás, el barrio ---
barda(66, 262, 1, 6)
barda(66, 288, 1, 6)
barda(40, 236, 8, 1)
casa(33, 212, 8, 6)
casa(58, 210, 7, 8)
m.sembrar("T", 5, 32, 222, 12, 22, ".")

# --- Casas a la orilla del río, donde la ciudad queda lejos de él ---
for r in range(1, 9):
    desde, hasta = COLUMNA[4] + ANCHO + 4, orilla(Y[r], ALTO[r]) - 8
    if hasta - desde >= 8 and r not in (4, 5):
        for y in range(Y[r] + 3, Y[r] + ALTO[r] - 9, 13):
            casa(desde + m.azar.randrange(0, hasta - desde - 7), y, 8, m.azar.choice((6, 7, 8)))
m.rellenar("=", 200, 480, 6, 32, ".")
for x, y, ancho, alto in ((184, 470, 8, 7), (188, 490, 7, 8), (210, 474, 8, 6), (212, 492, 8, 8)):
    casa(x, y, ancho, alto)

# --- Campo: las orillas de la ciudad y las del río ---
for r in range(10):
    m.sembrar("T", 16, 1, Y[r] + 1, 22, ALTO[r] - 2, ".", 2)
m.sembrar("T", 10, 182, 466, 48, 44, ".", 2)
for y in range(4, 508, 6):
    if "~" not in m.celdas[y]:
        continue  # Un puente.
    x = orilla(y, 1) - 3
    if all(m.en(x + i, y + j) in ".," for i in (-1, 0, 1) for j in (-1, 0, 1)):
        m.rellenar("T", x, y, 1, 1)
        if y % 3 == 1 and y % 4 == 0:
            barda(x - 3, y + 4, 4, 1)
# Retenes de costales en las esquinas de las avenidas.
for x in COLUMNAS[1:]:
    for y in FILAS:
        if m.azar.random() < 0.6:
            barda(x + CALLE, y - 1, 4, 1)
        if m.azar.random() < 0.6:
            barda(x - 1, y + CALLE, 1, 4)


def revisar_rincones():
    """Avisa de lo que haya quedado encerrado entre muros."""
    libre = [[c in ".=P,:" for c in fila] for fila in m.celdas]
    pila = [(3, 252)]
    visto = {pila[0]}
    while pila:
        x, y = pila.pop()
        for i, j in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= i < LADO and 0 <= j < LADO and libre[j][i] and (i, j) not in visto:
                visto.add((i, j))
                pila.append((i, j))
    sueltas = [(x, y) for y in range(LADO) for x in range(LADO) if libre[y][x] and (x, y) not in visto]
    print("encerradas:", sueltas[:20], len(sueltas))


PUNTOS = [(52, 124), (149, 76), (76, 311), (177, 256), (103, 383), (226, 361)]

# --- La gente que vivía aquí. Con su propio azar: mover algo de esto no cambia la ciudad ---
gente = random.Random(77)
BASE = (28, 248, 50, 62)
puestos = []


def cabe(x, y, ancho, alto, sobre, aire):
    """Si ahí no hay nada, ni de lo que ya se puso, y no es la base ni un punto."""
    if x - aire < 0 or y - aire < 0 or x + ancho + aire > LADO or y + alto + aire > LADO:
        return False
    if x < BASE[0] + BASE[2] and x + ancho > BASE[0] and y < BASE[1] + BASE[3] and y + alto > BASE[1]:
        return False
    if any(px - 8 < x + ancho and x < px + 8 and py - 8 < y + alto and y < py + 8 for px, py in PUNTOS):
        return False
    if any(x < a + c and a < x + ancho and y < b + d and b < y + alto for a, b, c, d in puestos):
        return False
    return all(m.en(i, j) in sobre for j in range(y - aire, y + alto + aire) for i in range(x - aire, x + ancho + aire))


def dejar(pieza, x, y, ancho, alto, giro, estorba):
    if estorba:
        m.rellenar("X", x, y, ancho, alto)
    m.adorno(pieza, x + ancho / 2.0, y + alto / 2.0, giro)
    puestos.append((x, y, ancho, alto))


def junto_a_casa(x, y, w, h):
    """A tres pasos de una pared: la ropa, los juguetes y los coches son de alguien."""
    return any(m.en(min(max(i, 0), LADO - 1), min(max(j, 0), LADO - 1)) == "B" for j in range(y - 3, y + h + 3) for i in range(x - 3, x + w + 3))


def repartir(piezas, cuantas, zona, medida, sobre, aire=0, estorba=False, giros=(0, 90, 180, 270), vale=None, lejos=0):
    """Busca lugar al azar en la zona. "medida" es ancho y fondo sin girar."""
    x0, y0, ancho, alto = zona
    lugares = []
    for _ in range(cuantas * 150):
        if len(lugares) == cuantas:
            break
        giro = gente.choice(giros)
        w, h = medida if giro % 180 == 0 else medida[::-1]
        if w > ancho or h > alto:
            continue
        x, y = gente.randrange(x0, x0 + ancho - w + 1), gente.randrange(y0, y0 + alto - h + 1)
        if cabe(x, y, w, h, sobre, aire) and (vale is None or vale(x, y, w, h)) \
                and all(math.hypot(x - a, y - b) >= lejos for a, b in lugares):
            dejar(piezas[len(lugares) % len(piezas)], x, y, w, h, giro, estorba)
            lugares.append((x, y))
    return len(lugares)


COCHES = ("coche_1", "coche_2", "coche_3")
OESTE = (0, 0, 222, LADO)


def manzana(c, r):
    return (max(equis(c, r), 0), Y[r], ANCHO, ALTO[r])


# Espectaculares junto a las avenidas: ninguno pegado a una casa.
def junto_a_calle(x, y, w, h):
    cerca = any(0 <= x + i < LADO and 0 <= y + j < LADO and m.en(x + i, y + j) == ":" for i in range(-5, 6) for j in range(-5, 6))
    libre = all(m.en(min(max(x + i, 0), LADO - 1), min(max(y + j, 0), LADO - 1)) not in "BX" for i in range(-5, 6) for j in range(-5, 6))
    return cerca and libre


# Primero las ilustradas, que son las que más lucen en grande.
repartir(["espectacular_chusco_%d" % i for i in (3, 13, 14, 15, 16, 17, 1, 2, 4, 5, 7, 8, 10, 12)], 14, (26, 6, 206, 500), (1, 1), ".,", 2, True, (90, 90, 0),
         junto_a_calle, 46)

# Estacionamientos: el tianguis en dos y coches en los demás.
for n, (c, r) in enumerate(((3, 2), (2, 4), (4, 3), (4, 8))):
    x0, y0, ancho, alto = manzana(c, r)
    lote = (x0 + 14, y0 + 15, ancho - 19, alto - 30)
    if n in (1, 2):
        for fila in range(2):
            # Cinco metros entre puestos: más juntos, una pelea ahí dentro se vuelve lenta.
            for i in range(3):
                x, y = lote[0] + 2 + i * 8, lote[1] + 2 + fila * 8
                if x + 3 <= lote[0] + lote[2] and cabe(x, y, 3, 2, ":,", 1):
                    dejar("tianguis_%d" % (gente.randrange(3) + 1), x, y, 3, 2, 0, True)
        repartir(["puesto_tacos"], 1, manzana(c, r), (3, 2), ",:", 2, True, (0,))
    else:
        for i in range(5):
            x, y = lote[0] + 2 + i * 4, lote[1] + 1
            if gente.random() < 0.75 and cabe(x, y, 2, 4, ":,", 1):
                dejar(gente.choice(COCHES), x, y, 2, 4, gente.choice((90, 270)), True)
        repartir(["reparto_2", "reparto_12"], 1, lote, (7, 3), ":", 0, True, (0, 180))

# Las plazas: tacos, mesas puestas y lo que se quedó en el suelo.
for r in (4, 5):
    zona = (COLUMNA[4], Y[r], orilla(Y[r], ALTO[r]) - COLUMNA[4] - 6, ALTO[r])
    repartir(["puesto_tacos"], 1, zona, (3, 2), ",", 1, True, (0,))
    repartir(["mesas"], 2, zona, (5, 4), ",", 0, False)
    repartir(["maletas", "bicicleta", "juguetes"], 4, zona, (3, 3), ",.", 0, False)
    repartir(["poste_carteles"], 3, zona, (1, 1), ",", 1, True, (0, 90), None, 14)

# Los barrios: ropa tendida, juegos, bicicletas y coches a medio cargar.
for n, (c, r) in enumerate(((3, 1), (1, 2), (2, 2), (1, 3), (2, 3), (2, 5), (1, 6), (2, 6), (1, 7), (3, 8), (4, 1))):
    zona = manzana(c, r)
    if n % 2 == 0:
        repartir(["columpios"], 1, zona, (5, 2), ".", 0, False)
        repartir(["resbaladilla"], 1, zona, (2, 4), ".", 0, False, (0, 180))
    repartir(["tendedero"], 4, zona, (5, 1), ".", 0, False, vale=junto_a_casa)
    repartir(["juguetes", "bicicleta", "maletas"], 5, zona, (3, 3), ".", 0, False, vale=junto_a_casa)
    repartir(COCHES, 2, zona, (4, 2), ".", 1, True, vale=junto_a_casa)

# El centro: paradas de camión, carteles, y mesas afuera de los comercios.
for c, r in ((3, 2), (3, 3), (3, 4), (3, 5), (3, 6), (3, 7), (2, 4), (4, 2), (4, 3), (4, 6), (4, 7), (4, 8)):
    zona = manzana(c, r)
    x0, y0, ancho, alto = zona
    repartir(["parada_camion"], 1, (x0 + 2, y0 + alto - 3, ancho - 4, 3), (4, 2), ",", 0, True, (0,))
    repartir(["poste_carteles"], 2, zona, (1, 1), ",", 2, True, (0, 90), None, 15)
    repartir(["mesas"], 1, zona, (5, 4), ",", 0, False)
    repartir(["bicicleta", "maletas", "juguetes"], 3, zona, (3, 3), ",.", 0, False)

# Dos canchas de barrio.
orillas_del_rio = next(((x, y) for y in range(425, 370, -1) for x in range(236, 250) if cabe(x - 10, y - 6, 20, 12, ".", 0)), None)
for x, y in filter(None, ((57, 228), orillas_del_rio)):
    if cabe(x - 10, y - 6, 20, 12, ".", 0):
        dejar("cancha", x - 9, y - 5, 18, 10, 0, False)
        m.adorno("porteria", x - 9, y, 90)
        m.adorno("porteria", x + 9, y, 270)
        print("cancha en", x, y)

# Los repartidores que ya no terminaron la ruta, en los patios de la mina y la bodega de vino.
repartir(["reparto_1", "reparto_12"], 2, (COLUMNA[1], Y[1], 96, ALTO[1]), (7, 3), ",", 2, True)
repartir(["reparto_1"], 1, manzana(2, 7), (7, 3), ",", 2, True)


# Coches orillados en las avenidas: siempre quedan cuatro metros para pasar.
def orillado(x, y, w, h):
    if w > h:
        arriba = m.en(x, y - 1) in ".," and m.en(x, y + 6) not in ":P"
        abajo = m.en(x, y + 2) in ".," and m.en(x, y - 5) not in ":P"
        calle = range(y, y + 6) if arriba else range(y - 4, y + 2)
        return (arriba or abajo) and all(m.en(i, j) == ":" for j in calle for i in range(x - 5, x + w + 5))
    izquierda, derecha = m.en(x - 1, y) in ".,", m.en(x + 2, y) in ".,"
    calle = range(x, x + 6) if izquierda else range(x - 4, x + 2)
    return (izquierda or derecha) and all(m.en(i, j) == ":" for i in calle for j in range(y - 5, y + h + 5))


def orilla_de_calle(x, y, w, h):
    return any(0 <= x + i < LADO and 0 <= y + j < LADO and m.en(x + i, y + j) == ":" for i in range(-6, w + 6) for j in range(-6, h + 6))


def a_la_vista(x, y, w, h):
    """Sin casas que la tapen desde la cámara, ni a ella ni a su pareja girada."""
    return all(m.en(min(max(x + i + k, 0), LADO - 1), min(max(y + j + k, 0), LADO - 1)) != "B"
               for k in range(-16, 17) for i in range(w) for j in range(h))


def lejos_de_las_vides(x, y, w, h):
    return all(math.hypot(x + w / 2 - v[0], y + h / 2 - v[1]) > 9 for v in m.adornos["vid"])


print("coches", repartir(COCHES, 30, OESTE, (4, 2), ":", 0, True, (0, 90, 180, 270), orillado, 16))

# Bardas nuevas con anuncio, a la vista desde las calles. Las pinta VistaMapa, igual que las que ya había.
gente = random.Random(5)
for zona in ((26, 100, 46, 120), (76, 100, 46, 100), (76, 210, 46, 140), (130, 370, 90, 120)):
    x0, y0, ancho, alto = zona
    for _ in range(9000):
        w, h = gente.choice(((6, 1), (1, 6)))
        x, y = gente.randrange(x0, x0 + ancho - w), gente.randrange(y0, y0 + alto - h)
        # Sale de la esquina de una casa.
        puntas = ((x - 1, y), (x + w, y)) if w > h else ((x, y - 1), (x, y + h))
        if cabe(x, y, w, h, ".,", 0) and any(m.en(*p) == "B" for p in puntas) and orilla_de_calle(x, y, w, h) \
                and lejos_de_las_vides(x, y, w, h):
            m.rellenar("#", x, y, w, h)
            puestos.append((x, y, w, h))
            print("barda", x, y, w, h)
            break
# Alrededor de cada punto, nada que le estorbe a un blindado.
for x, y in PUNTOS:
    m.rellenar(".", x - 4, y - 4, 9, 9, "T+#")

if __name__ == "__main__":
    revisar_rincones()
    m.guardar("villa_salitre.tres", "Villa Salitre",
              "Una ciudad de 512 metros partida por un río, con mina de sal y bodega de vino. Se pelea casa por casa.",
              (56, 276), (44, 272), 5,
              PUNTOS,
              ("arbol_ralo", "arbol_ralo", "arbol_seco", "arbol_seco", "arbol_seco", "arbol_alamo", "arbol_pino", "arbol_quemado", "arbol_quemado", "arbol_partido", "arbol_partido"),
              marcas="chusco",
              zonas=[("Tu base", (56.5, 276.5)), ("Barrio norte", (149, 76)), ("El centro", (177, 256)),
                     ("La otra orilla", (335, 256)), ("Barrio sur", (363, 436)), ("Base enemiga", (455.5, 235.5))], clima="humareda")
