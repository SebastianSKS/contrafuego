"""Letreros de los comercios, anuncios de azotea y espectaculares.

Todas las marcas son inventadas por este proyecto: ver DISENO.md, secciones 6 y 9.
Los anuncios llevan las dos caras pintadas, porque la ciudad se repite girada.
"""
import json
import math
import os

from comun import RAIZ, Malla, color, girar, mover, tono

CORTINA = color("8d9699")
ACERO = color("5d6266")
OSCURO = color("2a2d2e")
CONCRETO = color("8c887d")
BLANCO = color("f3eee0")
LARGO_BARDA = 6
with open(os.path.join(RAIZ, "arte", "anuncios", "hoja.json"), encoding="utf-8") as _archivo:
    HOJA = json.load(_archivo)
# Lo ancho de una lona ilustrada entre lo alto.
PROPORCION = 636 / 312

# Clave, letrero del comercio, nombre en el anuncio, lema, fondo, letra, color del dibujo y dibujo.
CHUSCAS = (
    ("chusco_1", "DEPÓSITO/BURBUJÓN", "BURBUJÓN", "ERUCTA CON CONFIANZA", "5b3a86", "f4f1e6", "9fd34a", "botella"),
    ("chusco_2", "BOTANAS/DON BIGOTES", "DON BIGOTES", "MÁS AIRE QUE PAPA", "d9822b", "2b2320", "f3e2a8", "bolsa"),
    ("chusco_4", "FARMACIAS/MI SUEGRA", "EL REMEDIO DE MI SUEGRA", "PEOR NO TE VAS A PONER", "3f9a8a", "f7f3e6", "e8746a", "pastilla"),
    ("chusco_5", "BANCO/CASI SEGURO", "BANCO CASI SEGURO", "SU DINERO ESTABA AQUÍ", "24435e", "f1e3b4", "e0b040", "moneda"),
    ("chusco_6", "CELULARES/SIN SEÑAL", "CELULARES SIN SEÑAL", "¿BUENO? ¿BUENO?", "c9d957", "26323a", "4a5b66", "telefono"),
    ("chusco_7", "FUNERARIA/HASTA LUEGO", "FUNERARIA HASTA LUEGO", "AQUÍ LO ESPERAMOS", "3a3440", "d9cfe6", "b9a56a", "sombrero"),
    ("chusco_8", "LLANTERA/LA PONCHADA", "LLANTERA LA PONCHADA", "NOS VEMOS PRONTO", "e6c23a", "26221e", "26221e", "llanta"),
    ("chusco_9", "ESTÉTICA/YA NI MODO", "ESTÉTICA YA NI MODO", "EL PELO CRECE", "e79ab4", "5a2440", "f7f0f2", "tijeras"),
    ("chusco_10", "ABARROTES/HOY NO FÍO", "ABARROTES HOY NO FÍO", "MAÑANA TAMPOCO", "3c7d46", "f6efd6", "e8c24a", "lata"),
    ("chusco_11", "GIMNASIO/MAÑANA EMPIEZO", "MAÑANA EMPIEZO", "GIMNASIO DESDE 1998", "23282c", "f0813c", "c9ced0", "pesa"),
    ("chusco_12", "COLCHONES/QUINTO SUEÑO", "EL QUINTO SUEÑO", "LLEGUE TARDE CON JUSTIFICACIÓN", "2f4f8f", "f4f1e6", "f0d878", "luna"),
)
# Las que traen dibujo propio en la hoja de anuncios (arte/anuncios/): clave, letrero, fondo, letra,
# nombre en la hoja y qué va pintado en la cortina.
ILUSTRADAS = (
    ("chusco_3", "EL ÚLTIMO/SUSPIRO", "b8402c", "f6e7c4", "suspiro", "afiche"),
    ("chusco_13", "MUNICIONES/LA RÁPIDA", "56683f", "f0c659", "rapida", "mascota"),
    ("chusco_14", "SEGUROS/SI TE VI", "2f5876", "f6e7c4", "si_te_vi", "mascota"),
    ("chusco_15", "BLINDAJES/EL CONCHA", "4f7788", "f0c659", "concha", "mascota"),
    ("chusco_16", "FERRETERÍA/EL TIROTEO", "23231f", "f0dfae", "tiroteo", "afiche"),
    ("chusco_17", "CLÍNICA CERO/SUPERVIVIENTES", "e8d9b0", "3a2d20", "cero", "afiche"),
)
CAMPANAS = ("dinosaurio", "rabioso", "aguila")
AFICHES = ("suspiro", "tiroteo", "cero")


def _cortina_pintada(m, nombre, que):
    """El dibujo sobre las tablillas de la cortina: cada una lleva su franja."""
    # El cartel de pie va más abajo: arriba lo taparía el toldo.
    ancho, tablas = (1.9, 10) if que == "mascota" else (1.3, 9)
    for i in range(tablas):
        hondo = 0.02 + (0.035 if i % 2 else 0.05) + 0.004
        m.imagen(HOJA[que + "_" + nombre], ancho, 0.19, (0, 0.12 + i * 0.19, hondo), (0.0, (tablas - 1 - i) / tablas, 1.0, (tablas - i) / tablas))


def banderola(m, fondo, pintar):
    """Letrero de canto, para verlo a lo largo de la calle. "pintar" dibuja una cara mirando hacia +Z."""
    x, y, z = 1.2, 1.78, 0.55
    m.caja((0.1, 0.76, 0.76), (x, y, z), fondo)
    for s in (-1, 1):
        m.caja((0.14, 0.06, 0.82), (x, y + 0.38 * s, z), ACERO)
    m.caja((0.05, 0.05, 0.95), (x, y + 0.43, 0.47), ACERO)
    for giro in (math.pi / 2, -math.pi / 2):
        m.marco = mover(x, y, z) @ girar(y=giro) @ mover(0, 0, 0.055)
        pintar()
    m.marco = mover(0, 0, 0)


def comercio(clave, frase, fondo, letra, emblema, caben=99, dibujado=None, ilustrado=None):
    """Cortina metálica con su letrero. Si un renglón pasa de "caben" letras, se achica.
    Con "dibujado" (un dibujo de los de abajo) o "ilustrado" (nombre y tipo en la hoja) lleva además banderola."""
    m = Malla()
    if dibujado:
        def pintar():
            m.marco = m.marco @ escala(0.4)
            dibujo(m, dibujado, color(emblema), color(letra))
        banderola(m, color(fondo), pintar)
    if ilustrado:
        nombre, que = ilustrado
        banderola(m, color(fondo), lambda: m.imagen(HOJA["mascota_" + nombre], 0.72, 0.72, (0, 0, 0)))
        _cortina_pintada(m, nombre, que)
    m.caja((2.36, 0.56, 0.12), (0, 2.42, 0.05), color(letra))
    m.caja((2.28, 0.48, 0.14), (0, 2.42, 0.05), color(fondo))
    if ilustrado:
        m.imagen(HOJA["mascota_" + ilustrado[0]], 0.44, 0.44, (-0.9, 2.42, 0.126))
    else:
        m.tubo((-0.9, 2.42, 0.1), (-0.9, 2.42, 0.14), 0.2, 0.2, color(letra), 12)
        m.tubo((-0.9, 2.42, 0.12), (-0.9, 2.42, 0.16), 0.12, 0.12, color(emblema), 6)
    renglones = frase.split("/")
    for k, renglon in enumerate(renglones):
        y = 2.42 + (0.11 - k * 0.22 if len(renglones) > 1 else 0.0)
        tamano = (0.25 if len(renglones) > 1 else 0.38) * min(1.0, caben / float(len(renglon)))
        m.texto(renglon, tamano, (0.2, y, 0.125), color(letra))
    for i in range(11):
        m.caja((1.9, 0.19, 0.07 if i % 2 else 0.1), (0, 0.12 + i * 0.19, 0.02), tono(CORTINA, 1.0 if i % 2 else 0.86))
    m.caja((2.1, 0.08, 0.5), (0, 2.12, 0.24), tono(color(fondo), 0.85), 0, girar(x=0.3))
    m.objeto("comercio_" + clave)


def _disco(m, x, y, radio, tinte, z=0.0, lados=16):
    m.tubo((x, y, z), (x, y, z + 0.05), radio, radio, tinte, lados)


def dibujo(m, cual, tinte, letra):
    """Lo que vende, en un cuadro de 1.6 m centrado en el origen y mirando hacia +Z."""
    if cual == "botella":
        m.perfil([(-0.3, -0.75), (0.3, -0.75), (0.3, 0.15), (0.12, 0.45), (0.12, 0.7), (-0.12, 0.7), (-0.12, 0.45), (-0.3, 0.15)], 0, 0.05, tinte)
        m.caja((0.3, 0.12, 0.08), (0, 0.76, 0.02), letra)
        m.caja((0.6, 0.35, 0.08), (0, -0.25, 0.03), letra)
        for x, y, r in ((0.5, 0.3, 0.1), (0.62, 0.6, 0.14), (-0.5, 0.5, 0.12), (-0.6, 0.1, 0.08)):
            _disco(m, x, y, r, tinte, 0, 10)
    elif cual == "bolsa":
        m.perfil([(-0.5, -0.7), (0.5, -0.7), (0.42, 0), (0.5, 0.7), (-0.5, 0.7), (-0.42, 0)], 0, 0.05, tinte)
        for y in (-0.66, 0.66):
            m.caja((1.04, 0.1, 0.08), (0, y, 0.03), letra)
        for s in (-1, 1):
            m.perfil([(0.02 * s, 0.1), (0.2 * s, 0.17), (0.4 * s, -0.02), (0.44 * s, 0.1), (0.36 * s, -0.12), (0.16 * s, -0.08), (0.02 * s, 0.0)][::s], 0.05, 0.08, letra)
    elif cual == "taco":
        m.perfil([(0.75 * math.cos(i * math.pi / 10), 0.8 * math.sin(i * math.pi / 10) - 0.3) for i in range(11)], 0, 0.05, tinte)
        for i, c in enumerate(("4f8a3c", "b23a2e", "4f8a3c", "f3eee0", "b23a2e", "4f8a3c", "b23a2e")):
            a = 0.35 + i * 0.4
            _disco(m, 0.68 * math.cos(a), 0.74 * math.sin(a) - 0.27, 0.13, color(c), 0.03, 8)
    elif cual == "pastilla":
        m.perfil([(-0.0, -0.28), (-0.45, -0.28), (-0.65, -0.18), (-0.73, 0), (-0.65, 0.18), (-0.45, 0.28), (0.0, 0.28)][::-1], 0, 0.05, tinte)
        m.perfil([(0.0, -0.28), (0.45, -0.28), (0.65, -0.18), (0.73, 0), (0.65, 0.18), (0.45, 0.28), (0.0, 0.28)], 0, 0.05, letra)
    elif cual == "moneda":
        _disco(m, 0, 0, 0.68, tinte)
        _disco(m, 0, 0, 0.55, tono(tinte, 0.8), 0.02)
        m.texto("$", 1.0, (0, 0, 0.08), letra)
    elif cual == "telefono":
        m.caja((0.75, 1.45, 0.06), (0, 0, 0.03), tinte, 0.02)
        m.caja((0.62, 1.05, 0.03), (0, 0.06, 0.06), BLANCO)
        for i in range(4):
            m.caja((0.1, 0.12 + i * 0.14, 0.03), (-0.21 + i * 0.14, -0.2 + i * 0.07, 0.075), tinte)
        for s in (-1, 1):
            m.caja((1.1, 0.12, 0.03), (0, 0.05, 0.095), color("c23a30"), 0, girar(z=0.8 * s))
    elif cual == "sombrero":
        m.caja((1.4, 0.14, 0.05), (0, -0.35, 0.025), tinte)
        m.caja((0.8, 0.85, 0.05), (0, 0.1, 0.025), tinte)
        m.caja((0.82, 0.16, 0.07), (0, -0.18, 0.03), letra)
    elif cual == "llanta":
        # Baja de aire: aplastada contra el suelo.
        m.perfil([(0.72 * math.cos(i * math.tau / 20), max(0.72 * math.sin(i * math.tau / 20), -0.5)) for i in range(20)], 0, 0.05, tinte)
        _disco(m, 0, 0, 0.36, BLANCO, 0.02)
        _disco(m, 0, 0, 0.12, tinte, 0.04)
    elif cual == "tijeras":
        for s in (-1, 1):
            m.caja((0.16, 1.15, 0.05), (0.16 * s, 0.2, 0.02 + 0.01 * s), tinte, 0, girar(z=0.32 * s))
            _disco(m, 0.36 * s, -0.55, 0.24, tinte, 0, 12)
    elif cual == "lata":
        m.caja((0.8, 1.15, 0.05), (0, 0, 0.025), tinte, 0.02)
        m.caja((0.8, 0.5, 0.03), (0, 0, 0.055), letra)
        for y in (-0.52, 0.52):
            m.caja((0.88, 0.1, 0.07), (0, y, 0.03), ACERO)
    elif cual == "pesa":
        m.caja((1.5, 0.12, 0.05), (0, 0, 0.025), tinte)
        for x, alto in ((0.42, 0.95), (0.6, 0.65)):
            for s in (-1, 1):
                m.caja((0.15, alto, 0.06), (x * s, 0, 0.03), tinte)
    elif cual == "luna":
        puntos = [(0.7 * math.cos(a), 0.7 * math.sin(a)) for a in (1.0 + i * 4.3 / 12 for i in range(13))]
        for i in range(12):
            t, u = i / 12.0, (i + 1) / 12.0
            a, b = 0.55 * math.sin(math.pi * t), 0.55 * math.sin(math.pi * u)
            (x0, y0), (x1, y1) = puntos[i], puntos[i + 1]
            m.perfil([(x0, y0), (x1, y1), (x1 * (1 - b), y1 * (1 - b)), (x0 * (1 - a) + 0.001, y0 * (1 - a))], 0, 0.05, tinte)
        for i in range(3):
            m.texto("Z", 0.3 + i * 0.14, (0.15 + i * 0.25, -0.1 + i * 0.3, 0.05), letra)


def _lona(m, marca, ancho, alto, base):
    """El anuncio por las dos caras, con su marco. Queda centrado en X y Z."""
    fondo = marca[4]
    m.caja((ancho, alto, 0.16), (0, base + alto / 2, 0), color(fondo))
    for y in (base, base + alto):
        m.caja((ancho + 0.16, 0.12, 0.24), (0, y, 0), ACERO)
    for x in (-ancho / 2, ancho / 2):
        m.caja((0.12, alto, 0.24), (x, base + alto / 2, 0), ACERO)
    _pintar(m, marca, ancho, alto, base, 0.08)


def _lona_ilustrada(m, nombre, alto, base):
    ancho = alto * PROPORCION
    m.caja((ancho, alto, 0.16), (0, base + alto / 2, 0), OSCURO)
    for y in (base, base + alto):
        m.caja((ancho + 0.16, 0.12, 0.24), (0, y, 0), ACERO)
    for x in (-ancho / 2, ancho / 2):
        m.caja((0.12, alto, 0.24), (x, base + alto / 2, 0), ACERO)
    for giro in (0.0, math.pi):
        m.marco = girar(y=giro)
        m.imagen(HOJA["lona_" + nombre], ancho, alto, (0, base + alto / 2, 0.085))
    m.marco = mover(0, 0, 0)


def _pintar(m, marca, ancho, alto, base, hondo):
    """Dibujo, nombre y lema por las dos caras, a "hondo" metros del centro."""
    _, _, nombre, lema, _, letra, emblema, cual = marca
    palabras = nombre.split(" ")
    renglones = [nombre]
    if len(nombre) > 11:
        # Los dos renglones más parejos.
        cortes = [(" ".join(palabras[:i]), " ".join(palabras[i:])) for i in range(1, len(palabras))]
        renglones = min(cortes, key=lambda c: max(len(c[0]), len(c[1])))
    libre = ancho - alto * 0.8 - 0.5
    largo = max(len(r) for r in renglones)
    tamano = min(libre / (largo * 0.54), alto * (0.4 if len(renglones) == 1 else 0.3))
    chico = min(libre / (len(lema) * 0.54), alto * 0.17)
    for giro in (0.0, math.pi):
        cara = girar(y=giro)
        m.marco = cara @ mover(-ancho / 2 + alto * 0.42 + 0.1, base + alto / 2, hondo) @ escala(alto / 1.9)
        dibujo(m, cual, color(emblema), color(letra))
        m.marco = cara
        x = alto * 0.4 + 0.1
        for k, renglon in enumerate(renglones):
            y = base + alto * (0.62 if len(renglones) == 1 else 0.76 - k * 0.29)
            m.texto(renglon, tamano, (x, y, hondo + 0.01), color(letra))
        m.texto(lema, chico, (x, base + alto * 0.17, hondo + 0.01), color(letra))
    m.marco = mover(0, 0, 0)


def escala(cuanto):
    matriz = mover(0, 0, 0)
    for i in range(3):
        matriz[i][i] = cuanto
    return matriz


def anuncio(clave, poner):
    """De azotea: 7.4 x 2.5 m sobre una estructura de ángulo."""
    m = Malla()
    m.sombra = (0.0, 0.5, 0.8)
    for x in (-2.8, 0, 2.8):
        m.caja((0.12, 1.0, 0.12), (x, 0.5, 0), ACERO)
        for s in (-1, 1):
            m.tubo((x, 1.6, 0), (x, 0.0, 0.9 * s), 0.05, 0.05, ACERO, 5)
    poner(m, 7.4, 2.5, 0.9)
    m.objeto("anuncio_" + clave)


def espectacular(clave, poner):
    """De calle: 9 x 3.6 m en un solo poste, a cinco metros de alto."""
    m = Malla()
    m.sombra = (0.0, 1.0, 0.7)
    m.caja((1.0, 0.8, 1.0), (0, 0.35, 0), CONCRETO, 0.05)
    m.tubo((0, 0.6, 0), (0, 5.3, 0), 0.3, 0.26, ACERO, 10)
    m.caja((8.2, 0.25, 0.3), (0, 5.2, 0), ACERO)
    for s in (-1, 1):
        m.caja((8.6, 0.05, 0.6), (0, 5.0, 0.45 * s), tono(ACERO, 0.8))
        for x in (-3, 0, 3):
            m.tubo((x, 5.1, 0.2 * s), (x, 4.95, 1.1 * s), 0.04, 0.04, OSCURO, 5)
            m.caja((0.4, 0.14, 0.22), (x, 4.98, 1.1 * s), OSCURO)
    poner(m, 9.0, 3.6, 5.3)
    m.objeto("espectacular_" + clave)


def _recortar(puntos, x, signo):
    """La parte de un polígono que queda de un lado del plano X = x."""
    salida = []
    for i, b in enumerate(puntos):
        a = puntos[i - 1]
        da, db = (a.x - x) * signo, (b.x - x) * signo
        if (da > 0) != (db > 0) and da != db:
            salida.append(a.lerp(b, da / (da - db)))
        if db > 0:
            salida.append(b)
    return salida


def _tramo_de_barda(m, fondo):
    """Un metro de barda aplanada, con guardapolvo y remate."""
    m.sombra = (0.0, 0.7, 0.72)
    m.caja((1.0, 2.36, 0.5), (0, 1.18, 0), fondo)
    m.caja((1.0, 0.3, 0.54), (0, 0.15, 0), tono(CONCRETO, 0.8))
    m.caja((1.0, 0.12, 0.64), (0, 2.42, 0), CONCRETO)


def barda(marca):
    """Seis tramos de un metro: el muro se rompe por metros, y con él su pedazo del anuncio."""
    pintura = Malla()
    _pintar(pintura, marca, LARGO_BARDA, 1.9, 0.38, 0.25)
    for i in range(LARGO_BARDA):
        m = Malla()
        _tramo_de_barda(m, color(marca[4]))
        izquierda = i - LARGO_BARDA / 2
        for cara, tinte in zip(pintura.caras, pintura.colores):
            puntos = _recortar(_recortar([pintura.vertices[k] for k in cara], izquierda, 1), izquierda + 1, -1)
            if len(puntos) < 3:
                continue
            inicio = len(m.vertices)
            for p in puntos:
                m.vertices.append(mover(-izquierda - 0.5, 0, 0) @ p)
                m.huesos.append(None)
            m.caras.append(list(range(inicio, inicio + len(puntos))))
            m.colores.append(tinte)
        m.objeto("barda_%s_%d" % (marca[0], i + 1))


def barda_ilustrada(clave, nombre, fondo):
    """La lona pintada en los cuatro tramos de en medio, por las dos caras."""
    alto = 4.0 / PROPORCION
    for i in range(LARGO_BARDA):
        m = Malla()
        _tramo_de_barda(m, color(fondo))
        if 1 <= i <= 4:
            for giro, parte in ((0.0, i - 1), (math.pi, 4 - i)):
                m.marco = girar(y=giro)
                m.imagen(HOJA["lona_" + nombre], 1.0, alto, (0, 1.34, 0.255), (parte / 4.0, 0.0, (parte + 1) / 4.0, 1.0))
            m.marco = mover(0, 0, 0)
        m.objeto("barda_%s_%d" % (clave, i + 1))


def barda_de_campana(clave, nombre):
    """Propaganda pintada a todo lo largo, por las dos caras."""
    for i in range(LARGO_BARDA):
        m = Malla()
        _tramo_de_barda(m, tono(BLANCO, 0.9))
        for giro, parte in ((0.0, i), (math.pi, LARGO_BARDA - 1 - i)):
            m.marco = girar(y=giro)
            m.imagen(HOJA["campana_" + nombre], 1.0, 1.9, (0, 1.34, 0.255), (parte / LARGO_BARDA, 0.0, (parte + 1) / LARGO_BARDA, 1.0))
        m.marco = mover(0, 0, 0)
        m.objeto("barda_campana_%d_%d" % (clave, i + 1))


def afiche(nombre):
    """Papel pegado en la pared, de 0.78 x 1.04 m. Centrado en su lugar y algo chueco."""
    m = Malla()
    m.marco = girar(z=0.035 if nombre != "tiroteo" else -0.03)
    m.imagen(HOJA["afiche_" + nombre], 0.78, 1.04, (0, 0, 0.035))
    m.objeto("afiche_%d" % (AFICHES.index(nombre) + 1))


def crear():
    m = Malla()
    _tramo_de_barda(m, tono(BLANCO, 0.9))
    m.objeto("barda_encalada")
    for marca in CHUSCAS:
        clave, letrero, _, _, fondo, letra, emblema, cual = marca

        def poner(m, ancho, alto, base, marca=marca):
            _lona(m, marca, ancho, alto, base)
        comercio(clave, letrero, fondo, letra, emblema, 14, dibujado=cual)
        anuncio(clave, poner)
        espectacular(clave, poner)
        barda(marca)
    for clave, letrero, fondo, letra, nombre, que in ILUSTRADAS:
        def poner(m, ancho, alto, base, nombre=nombre):
            _lona_ilustrada(m, nombre, alto * 1.12, base)
        comercio(clave, letrero, fondo, letra, letra, 14, ilustrado=(nombre, que))
        anuncio(clave, poner)
        espectacular(clave, poner)
        barda_ilustrada(clave, nombre, fondo)
    for i, nombre in enumerate(CAMPANAS):
        barda_de_campana(i + 1, nombre)
    for nombre in AFICHES:
        afiche(nombre)
