"""Villa Salitre: una ciudad de 512 m partida por un río, con mina de sal y bodega de vino.

Se dibuja la mitad del oeste; la del este sale girada 180 grados.
Uso: python herramientas/mapas/salitre.py
"""
import math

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
    """Casas con patio: cuatro al frente y cuatro atrás, y bardas a medias entre los patios."""
    x0, y0, alto = equis(c, r), Y[r], ALTO[r]
    lote = 11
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
                    break
        if i:
            largo = m.azar.randrange(5, 10)
            y = y0 + 13 + m.azar.randrange(0, alto - 26 - largo + 1)
            barda(x0 + i * lote, y, 1, largo, m.azar.choice("+++#"))
    for x in (x0 + 5, x0 + 26):
        if m.azar.random() < 0.75:
            barda(x, y0 + alto // 2, m.azar.randrange(5, 9), 1)
    m.sembrar("T", 9, x0 + 2, y0 + 13, ANCHO - 4, alto - 26, ".")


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


def plaza(c, r, ancho=ANCHO):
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
    m.adorno("fuente", cx, cy)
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
plaza(4, 5, orilla(Y[5], ALTO[5]) - COLUMNA[4] - 6)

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
# Alrededor de cada punto, nada que le estorbe a un blindado.
for x, y in PUNTOS:
    m.rellenar(".", x - 4, y - 4, 9, 9, "T+#")

if __name__ == "__main__":
    revisar_rincones()
    m.guardar("villa_salitre.tres", "Villa Salitre",
              "Una ciudad de 512 metros partida por un río, con mina de sal y bodega de vino. Se pelea casa por casa.",
              (56, 276), (44, 272), 5,
              PUNTOS,
              ("arbol_roble", "arbol_roble", "arbol_alamo", "arbol_alamo", "arbol_pino", "arbol_jacaranda", "arbol_quemado"))
