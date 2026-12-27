"""Los edificios de las bases, como construcciones de pueblo mexicano tomadas por la tropa.

Cada uno trae "base" y "alto"; al derrumbarse, lo alto se cae."""
import math
import random

from comun import BANDO, BANDO_OSCURO, Malla, color, exportar, girar, limpiar, mover, tono

CONCRETO = color("a09d90")
CONCRETO_OSCURO = color("77756b")
METAL = color("3b4044")
HUECO = color("1c2428")
VIDRIO = color("2f4650")
MADERA = color("94784f")
MADERA_OSCURA = color("6d5739")
LONA = color("757a5b")
LAMINA = color("8b959a")
LAMINA_OSCURA = color("6a7377")
AVISO = color("d0a52a")
SACO = color("b9a57a")
OXIDO = color("8a5236")
CANTERA = color("c9a98a")
CANTERA_OSCURA = color("9f8069")
CAL = color("dcd3bf")
BLOCK = color("a7a49b")
CREMA = color("f0e6cc")
TINACO = color("2a2d30")
GOMA = color("222428")
RED = color("66704a")


def saco(m, lugar, giro, largo=0.52):
    m.marco = mover(*lugar) @ girar(y=giro)
    m.tramos([(-largo / 2, [(-0.08, 0.03), (0.08, 0.03), (0.08, 0.12), (-0.08, 0.12)]),
              (-largo / 2 + 0.09, [(-0.14, 0), (0.14, 0), (0.13, 0.16), (-0.13, 0.16)]),
              (largo / 2 - 0.09, [(-0.14, 0), (0.14, 0), (0.13, 0.16), (-0.13, 0.16)]),
              (largo / 2, [(-0.08, 0.03), (0.08, 0.03), (0.08, 0.12), (-0.08, 0.12)])],
             tono(SACO, 0.92 + 0.16 * ((lugar[0] * 7.3 + lugar[1] * 3.1 + lugar[2] * 5.7) % 1.0)))
    m.marco = mover(0, 0, 0)


def por_lado(m, medidas, dibujar):
    """Repite en las cuatro fachadas. "dibujar" recibe el ancho, con la pared en z = 0."""
    ancho, fondo = medidas
    for giro, a, f in ((0, ancho, fondo), (1, fondo, ancho), (2, ancho, fondo), (3, fondo, ancho)):
        m.marco = girar(y=giro * math.pi / 2) @ mover(0, 0, f / 2)
        dibujar(a, giro)
    m.marco = mover(0, 0, 0)


def guardar(nombre, base, alto):
    base.sombra = (0.0, 1.4, 0.72)
    base.objeto("base")
    alto.objeto("alto")
    exportar("edificios/%s.glb" % nombre)


def tinaco(m, x, y, z):
    m.caja((0.8, 0.12, 0.8), (x, y + 0.06, z), BLOCK)
    m.tubo((x, y + 0.12, z), (x, y + 0.8, z), 0.36, 0.36, TINACO, 12)
    m.tubo((x, y + 0.8, z), (x, y + 0.95, z), 0.36, 0.14, tono(TINACO, 1.3), 12)
    m.tubo((x, y + 0.95, z), (x, y + 1.02, z), 0.12, 0.12, TINACO, 8)
    for h in (0.3, 0.55):
        m.tubo((x, y + h, z), (x, y + h + 0.05, z), 0.38, 0.38, tono(TINACO, 1.4), 12)


def varillas(m, x, y, z, alto=0.55):
    """Castillo sin terminar, con las varillas al aire."""
    m.caja((0.22, 0.25, 0.22), (x, y + 0.12, z), BLOCK)
    for dx, dz in ((-0.06, -0.06), (0.06, -0.06), (0.06, 0.06), (-0.06, 0.06)):
        m.tubo((x + dx, y + 0.2, z + dz), (x + dx * 1.7, y + 0.2 + alto, z + dz * 1.4), 0.013, 0.013, OXIDO, 4)


def impactos(m, semilla, xs, ys, cuantos=7):
    """Desconchones de bala y esquirla en una pared con la cara en z = 0."""
    azar = random.Random(semilla)
    for _ in range(cuantos):
        x, y, r = azar.uniform(*xs), azar.uniform(*ys), azar.uniform(0.05, 0.14)
        puntos = [(x + r * azar.uniform(0.7, 1.2) * math.cos(k * math.tau / 6),
                   y + r * azar.uniform(0.7, 1.2) * math.sin(k * math.tau / 6)) for k in range(6)]
        m.perfil(puntos, -0.03, 0.012, tono(BLOCK, azar.uniform(0.55, 0.8)))


def barricada(m, lado, xs):
    marco = m.marco.copy()
    for x in xs:
        for fila in range(2):
            punto = marco @ mover(x + 0.12 * fila, fila * 0.16, 0.1)
            saco(m, punto.translation, lado * math.pi / 2 + math.pi / 2)
    m.marco = marco


def bandera(m, x, y, z, alto):
    m.tubo((x, y, z), (x, y + alto, z), 0.045, 0.03, METAL, 6)
    onda = [(x - 0.03 - i * 0.24, z + 0.09 * math.sin(i * 1.4)) for i in range(6)]
    b, a = y + alto - 0.8, y + alto - 0.06
    for (x0, z0), (x1, z1) in zip(onda, onda[1:]):
        m.pieza([(x0, b, z0), (x1, b, z1), (x1, a, z1), (x0, a, z0),
                 (x0, b, z0 + 0.03), (x1, b, z1 + 0.03), (x1, a, z1 + 0.03), (x0, a, z0 + 0.03)],
                [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]], BANDO)


def puesto_de_mando():
    """Palacio municipal con portales, ocupado como cuartel general."""
    limpiar()
    b, a = Malla(), Malla()
    b.caja((4.9, 0.16, 4.9), (0, 0.08, 0), CANTERA_OSCURA, 0.03)
    b.caja((4.4, 1.7, 4.4), (0, 0.95, 0), CAL)

    def fachada(_ancho, lado):
        for x in (-1.45, 0, 1.45):
            # Arco de cantera y su sombra.
            b.arco(x, 0.1, 1.2, 1.42, 0.09, 0.2, CANTERA)
            b.arco(x, 0.12, 0.92, 1.26, 0.1, 0.2, HUECO)
        for x in (-2.12, -0.725, 0.725, 2.12):
            b.caja((0.26, 0.1, 0.24), (x, 0.92, 0.06), CANTERA_OSCURA, 0.02)
        b.caja((4.6, 0.28, 0.1), (0, 1.66, 0.05), BANDO, 0.02)
        b.texto("COMANDANCIA", 0.3, (0, 1.66, 0.108), CREMA)
        barricada(b, lado, (-2.0, -1.45, 1.45, 2.0))

    por_lado(b, (4.4, 4.4), fachada)
    b.caja((4.8, 0.14, 4.8), (0, 1.86, 0), CANTERA, 0.03)
    # Segundo piso con balcones, y torre del reloj.
    a.caja((3.1, 1.15, 3.1), (-0.4, 2.5, -0.4), CAL)
    for giro in range(4):
        a.marco = mover(-0.4, 0, -0.4) @ girar(y=giro * math.pi / 2) @ mover(0, 0, 1.55)
        for x in (-0.95, 0, 0.95):
            a.caja((0.62, 0.86, 0.08), (x, 2.44, 0.02), CANTERA)
            a.caja((0.42, 0.7, 0.1), (x, 2.4, 0.025), VIDRIO)
            a.caja((0.66, 0.06, 0.2), (x, 2.04, 0.1), CANTERA_OSCURA)
            for k in range(5):
                a.caja((0.02, 0.26, 0.02), (x - 0.28 + k * 0.14, 2.18, 0.18), METAL)
        impactos(a, 40 + giro, (-1.4, 1.4), (2.1, 2.95), 9)
        a.caja((3.3, 0.14, 0.22), (0, 3.1, 0.0), BANDO, 0.02)
    a.marco = mover(0, 0, 0)
    a.caja((3.0, 0.08, 3.0), (-0.4, 3.12, -0.4), tono(CAL, 0.72))
    a.caja((0.95, 1.05, 0.95), (-0.9, 3.65, -0.9), CANTERA, 0.03)
    for giro in range(4):
        a.marco = mover(-0.9, 3.72, -0.9) @ girar(y=giro * math.pi / 2)
        a.tubo((0, 0, 0.46), (0, 0, 0.5), 0.32, 0.32, CREMA, 14)
        a.caja((0.03, 0.24, 0.02), (0, 0.08, 0.51), METAL)
        a.caja((0.17, 0.03, 0.02), (0.06, 0, 0.51), METAL)
    a.marco = mover(0, 0, 0)
    a.caja((1.12, 0.1, 1.12), (-0.9, 4.2, -0.9), CANTERA_OSCURA, 0.02)
    a.anillos([(4.25, 0.46, 0.46), (4.5, 0.38, 0.38), (4.7, 0.16, 0.16)], (-0.9, 0, -0.9), BANDO)
    # Lo militar: antena, parabólica, red de camuflaje y sacos en la azotea.
    a.tubo((-1.6, 3.1, 0.7), (-1.6, 5.4, 0.7), 0.04, 0.02, METAL, 5)
    for i in range(3):
        a.caja((0.6 - i * 0.13, 0.03, 0.03), (-1.6, 4.5 + i * 0.35, 0.7), METAL)
    a.tubo((0.6, 3.1, -1.3), (0.6, 3.45, -1.3), 0.05, 0.05, METAL, 6)
    a.tubo((0.6, 3.47, -1.3), (0.8, 3.64, -1.1), 0.1, 0.4, CONCRETO, 12)
    for x, z in ((0.0, 0.0), (0.9, 0.0), (0.0, 0.9), (0.9, 0.9)):
        a.tubo((x, 3.1, z), (x, 3.75, z), 0.025, 0.025, METAL, 4)
    a.pieza([(-0.15, 3.72, -0.15), (1.05, 3.72, -0.15), (1.05, 3.72, 1.05), (-0.15, 3.72, 1.05), (0.45, 3.95, 0.45),
             (0.45, 3.68, 0.45)], [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4], [0, 1, 5], [1, 2, 5], [2, 3, 5], [3, 0, 5]], RED)
    bandera(a, 1.95, 1.9, 1.95, 2.6)
    guardar("puesto_de_mando", b, a)


def cuartel():
    """Escuela rural convertida en dormitorio: muro bicolor, techo de lámina y tinaco."""
    limpiar()
    b, a = Malla(), Malla()
    b.caja((5.8, 0.14, 3.8), (0, 0.07, 0), CONCRETO_OSCURO, 0.03)
    b.caja((5.4, 1.75, 3.4), (0, 1.0, 0), CAL)
    # Guardapolvo del color del bando.
    b.caja((5.5, 0.62, 3.5), (0, 0.42, 0), BANDO)

    def fachada(ancho, lado):
        for x in (-ancho / 2 + 0.1, ancho / 2 - 0.1):
            b.caja((0.24, 1.8, 0.14), (x, 1.0, 0.03), BLOCK)
        if lado % 2:
            b.caja((1.6, 0.6, 0.08), (0, 1.25, 0.04), HUECO)
            for k in range(3):
                b.caja((1.7, 0.13, 0.05), (0, 1.07 + k * 0.18, 0.09), MADERA, 0, girar(z=0.04 * (k - 1)))
            return
        for x in (-1.75, 1.75):
            b.caja((1.35, 0.72, 0.08), (x, 1.28, 0.03), BLOCK)
            b.caja((1.2, 0.58, 0.1), (x, 1.28, 0.035), VIDRIO)
            for k in range(6):
                b.caja((0.03, 0.62, 0.03), (x - 0.5 + k * 0.2, 1.28, 0.11), METAL)
            b.caja((1.24, 0.03, 0.03), (x, 1.28, 0.11), METAL)
        b.caja((0.95, 1.4, 0.1), (0, 0.8, 0.07), METAL, 0.015)
        b.caja((0.78, 0.5, 0.12), (0, 1.15, 0.07), tono(METAL, 1.4))
        impactos(b, 5 + lado, (-2.6, -0.6), (0.85, 1.7))
        barricada(b, lado, (-1.0, 1.0))

    por_lado(b, (5.4, 3.4), fachada)
    # Lámina acanalada a dos aguas, con láminas oxidadas entre medio.
    alero, cumbre = 1.98, 0.72
    for lado in (-1, 1):
        angulo, largo = math.atan2(cumbre, alero), math.hypot(alero, cumbre)
        for i in range(16):
            tinte = OXIDO if (i * 7 + lado) % 11 == 0 else LAMINA
            a.caja((0.38, 0.05 if i % 2 else 0.09, largo), (-2.81 + i * 0.375, 1.86 + cumbre / 2, alero / 2 * lado),
                   tono(tinte, 1.0 if i % 2 else 1.12), 0, girar(x=angulo * lado))
        a.pieza([(2.65 * lado, 1.86, -1.7), (2.65 * lado, 1.86, 1.7), (2.65 * lado, 2.5, 0),
                 (2.55 * lado, 1.86, -1.7), (2.55 * lado, 1.86, 1.7), (2.55 * lado, 2.5, 0)],
                [[0, 1, 2], [3, 4, 5], [0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5]], CAL)
    a.perfil([(-0.36, 2.52), (0.36, 2.52), (0.1, 2.74), (-0.1, 2.74)], -3.0, 3.0, BANDO, 'x', 0.02)
    # Las llantas y piedras detienen la lámina, como en tantas casas.
    for x, z in ((-1.7, 0.9), (0.6, -1.0), (2.0, 1.1)):
        y = 1.95 + cumbre * (1 - abs(z) / alero)
        m = girar(x=(0.35 if z > 0 else -0.35))
        a.marco = mover(x, y, z) @ m
        a.tubo((0, 0, 0), (0, 0.13, 0), 0.24, 0.24, GOMA, 10)
        a.tubo((0, 0.12, 0), (0, 0.135, 0), 0.12, 0.12, tono(GOMA, 0.5), 8)
    a.marco = mover(0, 0, 0)
    guardar("cuartel", b, a)


def taller():
    """Taller mecánico de barrio: block, cortinas metálicas y llantas apiladas."""
    limpiar()
    b, a = Malla(), Malla()
    b.caja((5.8, 0.14, 5.8), (0, 0.07, 0), CONCRETO_OSCURO, 0.03)
    b.caja((5.3, 2.3, 5.3), (0, 1.2, 0), BLOCK)

    def fachada(ancho, lado):
        # Hiladas de block a la vista.
        for fila in range(6):
            b.caja((ancho + 0.04, 0.025, 0.03), (0, 0.45 + fila * 0.33, 0.01), tono(BLOCK, 0.72))
        for x in (-ancho / 2 + 0.12, -1.85, 1.85, ancho / 2 - 0.12):
            b.caja((0.26, 2.25, 0.12), (x, 1.2, 0.03), CONCRETO)
        b.caja((3.3, 0.6, 0.16), (0, 2.12, 0.05), BANDO, 0.02)
        b.texto("TALLER", 0.62, (0, 2.1, 0.14), CREMA)
        for i in range(12):
            b.caja((3.3, 0.14, 0.06 if i % 2 else 0.09), (0, 0.2 + i * 0.137, 0.03), LAMINA if i % 2 else LAMINA_OSCURA)
        b.caja((3.4, 0.12, 0.14), (0, 0.2, 0.05), AVISO)
        for k in range(3 if lado % 2 else 4):
            b.tubo((2.25, 0.12 + k * 0.17, 0.32), (2.25, 0.28 + k * 0.17, 0.32), 0.25, 0.25, GOMA if k % 2 else tono(GOMA, 1.4), 10)
        b.tubo((-2.25, 0.12, 0.3), (-2.25, 0.75, 0.3), 0.21, 0.21, OXIDO if lado % 2 else color("35596b"), 10)

    por_lado(b, (5.3, 5.3), fachada)
    a.caja((5.5, 0.14, 5.5), (0, 2.42, 0), CONCRETO, 0.02)
    # Nave alta de lámina en dientes de sierra.
    for i in range(3):
        x = -2.55 + i * 1.7
        a.perfil([(x, 2.45), (x + 1.7, 2.45), (x + 1.7, 3.2), (x + 1.6, 3.2)], -2.5, 1.5, LAMINA_OSCURA)
        for k in range(6):
            z = -2.15 + k * 0.66
            a.caja((0.05, 0.45, 0.54), (x + 1.71, 2.85, z), VIDRIO)
            a.caja((1.72, 0.05, 0.14), (x + 0.82, 2.87, z), OXIDO if (i + k) % 5 == 0 else tono(LAMINA, 1.05), 0,
                   girar(z=0.438))
        a.caja((0.2, 0.1, 4.1), (x + 1.64, 3.24, -0.5), BANDO, 0.02)
    tinaco(a, -1.9, 2.48, 2.1)
    varillas(a, 2.5, 2.45, 2.5)
    varillas(a, 0.6, 2.45, 2.5)
    a.tubo((1.6, 2.45, 2.0), (1.6, 3.9, 2.0), 0.12, 0.12, OXIDO, 8)
    a.tubo((1.6, 3.85, 2.0), (1.6, 3.95, 2.0), 0.17, 0.17, METAL, 8)
    guardar("taller", b, a)


def hospital(nombre, letrero, franja, muro):
    """Hospital público de dos pisos, ya castigado por la guerra. Marca inventada por bando."""
    limpiar()
    b, a = Malla(), Malla()
    blanco, tinte, letra = color(muro), color(franja), color("f8f3e6")
    b.caja((5.9, 0.14, 4.9), (0, 0.07, 0), CONCRETO_OSCURO, 0.03)
    b.caja((5.4, 1.75, 4.4), (0, 1.0, 0), blanco)
    b.caja((5.46, 0.4, 4.46), (0, 0.3, 0), tinte)
    a.caja((5.4, 1.6, 4.4), (0, 2.68, 0), blanco)

    def ventana(m, x, y, rota):
        m.caja((0.86, 0.78, 0.08), (x, y, 0.0), CREMA)
        m.caja((0.74, 0.66, 0.1), (x, y, 0.0), HUECO if rota else VIDRIO)
        if rota:
            # Vidrio perdido y hollín que sube por la pared.
            m.perfil([(x - 0.36, y + 0.37), (x + 0.36, y + 0.37), (x + 0.42, y + 0.62), (x + 0.08, y + 0.75),
                      (x - 0.38, y + 0.58)], -0.02, 0.012, color("35302c"))
        else:
            # Cinta en cruz contra las esquirlas.
            for g in (0.72, -0.72):
                m.caja((0.9, 0.045, 0.02), (x, y, 0.052), CREMA, 0, girar(z=g))

    def fachada(ancho, lado):
        frente = lado % 2 == 0
        b.caja((ancho + 0.1, 0.26, 0.1), (0, 1.86, 0.02), BANDO)
        xs = (-2.1, -1.15, 1.15, 2.1) if frente else (-1.4, 0.0, 1.4)
        for i, x in enumerate(xs):
            ventana(b, x, 1.15, (i + lado) % 5 == 4)
        for i, x in enumerate((-2.1, -1.05, 0.0, 1.05, 2.1) if frente else (-1.4, 0.0, 1.4)):
            ventana(a, x, 2.5, (i * 3 + lado) % 7 == 3)
        impactos(b, 20 + lado, (0.4, ancho / 2 - 0.1), (0.6, 1.7), 8)
        impactos(a, 30 + lado, (-ancho / 2 + 0.1, 0.0), (2.05, 2.95), 8)
        a.caja((ancho + 0.1, 0.52, 0.12), (0, 3.28, 0.02), tinte)
        a.texto(letrero, 0.46 if frente else 0.37, (0, 3.27, 0.09), letra)
        if frente:
            b.caja((1.15, 1.4, 0.1), (0, 0.82, 0.03), VIDRIO)
            b.caja((0.05, 1.4, 0.13), (0, 0.82, 0.03), CREMA)
            b.caja((1.7, 0.16, 0.42), (0, 1.66, 0.22), tinte, 0.02)
            b.texto("URGENCIAS", 0.2, (0, 1.66, 0.435), letra)
            barricada(b, lado, (-1.0, 1.0, 1.55))
        else:
            barricada(b, lado, (-0.9, -0.35, 0.35, 0.9))

    for m in (b, a):
        m.marco = mover(0, 0, 0)
    for giro, ancho, hondo in ((0, 5.4, 2.2), (1, 4.4, 2.7), (2, 5.4, 2.2), (3, 4.4, 2.7)):
        b.marco = girar(y=giro * math.pi / 2) @ mover(0, 0, hondo)
        a.marco = b.marco.copy()
        fachada(ancho, giro)
    b.marco, a.marco = mover(0, 0, 0), mover(0, 0, 0)
    a.caja((5.2, 0.06, 4.2), (0, 3.5, 0), CONCRETO)
    for x, z, w, f in ((0, 2.13, 5.4, 0.14), (0, -2.13, 5.4, 0.14), (2.63, 0, 0.14, 4.4), (-2.63, 0, 0.14, 4.4)):
        a.caja((w, 0.24, f), (x, 3.62, z), blanco)
    # Cruz en la azotea: se reconoce desde la cámara del juego.
    # Blanca sobre el color de la marca: la roja sobre blanco es un emblema protegido.
    a.caja((2.4, 0.05, 2.4), (0.95, 3.55, 0), letra)
    a.caja((2.2, 0.05, 2.2), (0.95, 3.57, 0), tinte)
    a.caja((1.7, 0.05, 0.56), (0.95, 3.61, 0), letra)
    a.caja((0.56, 0.05, 1.7), (0.95, 3.615, 0), letra)
    tinaco(a, -1.9, 3.52, -1.3)
    a.caja((0.8, 0.5, 0.6), (-1.7, 3.78, 1.1), LAMINA, 0.03)
    varillas(a, -2.4, 3.6, 1.95, 0.45)
    guardar(nombre, b, a)


def base_avanzada():
    """Puesto de campaña: contenedor, tienda de lona y un muro de costales alrededor."""
    limpiar()
    b, a = Malla(), Malla()
    b.caja((4.9, 0.08, 4.9), (0, 0.04, 0), tono(MADERA_OSCURA, 0.8), 0.02)

    def muro(ancho, lado):
        # Gaviones de tela y malla, con una entrada en cada lado.
        for x in (-1.95, -1.2, 1.2, 1.95):
            b.caja((0.7, 0.85, 0.5), (x, 0.48, -0.27), tono(SACO, 0.86), 0.04)
            for k in range(3):
                b.caja((0.72, 0.02, 0.52), (x, 0.26 + k * 0.24, -0.27), tono(SACO, 0.6))
            b.caja((0.56, 0.06, 0.36), (x, 0.92, -0.27), tono(MADERA_OSCURA, 0.95), 0.02)
        marco = b.marco.copy()
        for x in (-1.95, -1.4, 1.4, 1.95):
            punto = marco @ mover(x, 0.93, -0.27)
            saco(b, punto.translation, lado * math.pi / 2 + math.pi / 2)
        b.marco = marco

    por_lado(b, (4.9, 4.9), muro)
    # Contenedor de mando, con su puerta y el letrero del bando.
    b.caja((3.0, 1.55, 1.35), (-0.35, 0.86, -1.05), BANDO, 0.02)
    for i in range(14):
        x = -1.76 + i * 0.217
        for z in (-1.74, -0.36):
            b.caja((0.09, 1.4, 0.04), (x, 0.86, z), BANDO_OSCURO)
    b.caja((0.62, 1.2, 0.08), (0.65, 0.7, -0.35), METAL, 0.015)
    b.caja((0.9, 0.4, 0.08), (-0.7, 1.1, -0.34), VIDRIO)
    # Tienda de lona a dos aguas.
    a.perfil([(-1.15, 0.1), (1.15, 0.1), (1.1, 0.95), (0, 1.75), (-1.1, 0.95)], -0.05, 1.8, LONA, 'z', 0.02)
    a.perfil([(-0.36, 0.12), (0.36, 0.12), (0.26, 1.2), (-0.26, 1.2)], 1.78, 1.83, HUECO)
    for lado in (-1, 1):
        a.caja((1.42, 0.05, 1.95), (0.6 * lado, 1.38, 0.87), tono(LONA, 1.14), 0.01, girar(z=-0.63 * lado))
    a.caja((0.2, 0.06, 2.0), (0, 1.79, 0.87), BANDO, 0.01)
    # Techo del contenedor: costales, generador y antena.
    a.caja((3.05, 0.06, 1.4), (-0.35, 1.67, -1.05), CONCRETO_OSCURO)
    for i in range(5):
        saco(a, (-1.7 + i * 0.56, 1.7, -0.5), math.pi / 2)
        saco(a, (-1.7 + i * 0.56, 1.7, -1.6), math.pi / 2)
    a.caja((0.7, 0.45, 0.5), (0.6, 1.92, -1.05), LAMINA_OSCURA, 0.03)
    a.tubo((-1.3, 1.7, -1.05), (-1.3, 3.9, -1.05), 0.04, 0.02, METAL, 5)
    for i in range(3):
        a.caja((0.55 - i * 0.12, 0.03, 0.03), (-1.3, 3.0 + i * 0.32, -1.05), METAL)
    a.tubo((-0.5, 1.7, -1.05), (-0.5, 1.95, -1.05), 0.05, 0.05, METAL, 6)
    a.tubo((-0.5, 1.96, -1.05), (-0.3, 2.14, -0.85), 0.08, 0.34, CONCRETO, 12)
    # Cajas de munición y tambos.
    for x, z, t in ((1.65, 0.3, MADERA), (1.65, 0.85, MADERA_OSCURA), (-1.7, 0.4, MADERA)):
        b.caja((0.5, 0.34, 0.44), (x, 0.25, z), t, 0.02)
    b.caja((0.46, 0.3, 0.4), (1.62, 0.57, 0.5), MADERA, 0.02, girar(y=0.3))
    for x, z in ((-1.75, 1.05), (-1.62, 1.55)):
        b.tubo((x, 0.08, z), (x, 0.75, z), 0.2, 0.2, OXIDO if z > 1.2 else color("4d5a40"), 10)
    bandera(a, 1.55, 0.1, -1.55, 3.4)
    guardar("base_avanzada", b, a)


def fortin():
    """Cuatro por cuatro metros: gaviones, troncos y una red encima. Adentro cabe la gente."""
    limpiar()
    b, a = Malla(), Malla()
    b.caja((3.9, 0.08, 3.9), (0, 0.04, 0), tono(MADERA_OSCURA, 0.7), 0.02)

    def muro(ancho, lado):
        for i in range(5):
            x = -1.56 + i * 0.78
            alto = 0.62 if i in (1, 3) else 0.95
            b.caja((0.74, alto, 0.5), (x, alto / 2 + 0.05, -0.27), tono(SACO, 0.8 + 0.05 * (i % 3)), 0.04)
            for k in range(int(alto / 0.24)):
                b.caja((0.76, 0.02, 0.52), (x, 0.24 + k * 0.24, -0.27), tono(SACO, 0.55))
        # Tablones que apuntalan por fuera.
        for x in (-1.2, 0.0, 1.2):
            b.caja((0.12, 0.95, 0.07), (x, 0.48, 0.03), MADERA_OSCURA, 0.01, girar(x=-0.12))
        marco = b.marco.copy()
        for i in (0, 2, 4):
            for d in (-0.2, 0.2):
                saco(b, (marco @ mover(-1.56 + i * 0.78 + d, 1.0, -0.27)).translation, lado * math.pi / 2 + math.pi / 2, 0.42)
        b.marco = marco

    por_lado(b, (3.9, 3.9), muro)
    # Cajas de parque en el centro.
    b.caja((0.55, 0.32, 0.4), (0.05, 0.24, 0.15), MADERA, 0.02, girar(y=0.4))
    b.caja((0.4, 0.22, 0.3), (0.05, 0.5, 0.15), color("4d5a40"), 0.02)
    # Cuatro postes, dos vigas y media cubierta: de este lado se ve a la gente.
    for x in (-1.6, 1.6):
        for z in (-1.6, 1.6):
            a.tubo((x, 0.1, z), (x, 2.2, z), 0.07, 0.06, MADERA_OSCURA, 6)
        a.tubo((x, 2.2, -1.8), (x, 2.2, 1.8), 0.06, 0.06, MADERA_OSCURA, 6)
    for i in range(9):
        z = -1.75 + i * 0.436
        a.tubo((-1.85, 2.28, z), (1.85, 2.28, z), 0.03, 0.03, tono(MADERA, 0.8), 5)
    # Jirones de red sobre las varas.
    azar = random.Random(4)
    for i in range(26):
        x, z = azar.uniform(-1.6, 1.6), azar.uniform(-1.6, 1.6)
        a.caja((azar.uniform(0.25, 0.5), 0.02, azar.uniform(0.2, 0.4)), (x, 2.33 + azar.uniform(0, 0.05), z),
               tono(RED, azar.uniform(0.75, 1.15)), 0.0, girar(y=azar.uniform(0, 3), x=azar.uniform(-0.2, 0.2)))
    bandera(a, 1.6, 2.2, 1.6, 1.7)
    guardar("fortin", b, a)


def bunker():
    """Cinco por cinco metros de concreto colado en cimbra, medio enterrado, con una aspillera
    por lado. La gente no se ve: el juego asoma un arma por cada una."""
    limpiar()
    b, a = Malla(), Malla()
    TIERRA = color("6f5b3f")
    CONCRETO = color("827f74")

    def ochavo(r, corte):
        return [(-r + corte, -r), (r - corte, -r), (r, -r + corte), (r, r - corte),
                (r - corte, r), (-r + corte, r), (-r, r - corte), (-r, -r + corte)]

    def losa(m, y0, r0, y1, r1, corte, tinte, bisel=0.0):
        abajo = [(x, y0, z) for x, z in ochavo(r0, corte)]
        arriba = [(x, y1, z) for x, z in ochavo(r1, corte)]
        m._unir([arriba, abajo], tinte, bisel)

    losa(b, 0.0, 2.48, 0.12, 2.42, 0.7, tono(TIERRA, 0.9))
    losa(b, 0.1, 2.3, 0.78, 2.2, 0.65, tono(CONCRETO, 0.92), 0.03)
    losa(b, 0.78, 1.75, 1.3, 1.75, 0.5, HUECO)
    losa(b, 1.26, 2.2, 1.6, 2.12, 0.65, CONCRETO, 0.03)

    def lado(_ancho, cual):
        # Pilares a los lados de la aspillera: lo demás es hueco.
        for x in (-1.18, 1.18):
            b.caja((0.86, 0.56, 0.5), (x, 1.03, -0.28), tono(CONCRETO, 0.96), 0.02)
        b.caja((1.5, 0.05, 0.36), (0, 0.8, -0.2), METAL, 0.01)
        b.caja((1.56, 0.07, 0.09), (0, 1.27, 0.0), tono(METAL, 1.4), 0.01)
        # Costuras de la cimbra y desconchones.
        for y in (0.32, 0.55):
            b.caja((2.9, 0.018, 0.02), (0, y, 0.055 - y * 0.12), CONCRETO_OSCURO)
        impactos(b, 40 + cual, (-1.3, 1.3), (0.2, 0.65), 6)
        # Tierra apisonada contra el muro.
        for i in range(5):
            x = -1.2 + i * 0.6
            b.perfil([(0.0, 0.0), (0.0, 0.3 + 0.07 * (i % 2)), (0.32, 0.12), (0.46, 0.0)], x - 0.32, x + 0.32,
                     tono(TIERRA, 0.85 + 0.07 * (i % 3)), 'x')

    # La cara de cada lado queda a 2.2 del centro.
    por_lado(b, (4.4, 4.4), lado)
    for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        b.caja((0.9, 0.56, 0.5), (x * 1.72, 1.03, z * 1.72), tono(CONCRETO, 0.96), 0.02, girar(y=math.pi / 4 * x * z))
    # La puerta de acero, atrás.
    b.caja((0.85, 0.72, 0.08), (-1.3, 0.46, 2.24), tono(METAL, 0.9), 0.015)
    b.caja((0.7, 0.06, 0.03), (-1.3, 0.6, 2.29), tono(METAL, 1.6))
    b.marco = mover(0.75, 0.47, 2.25) @ girar(x=-0.13)
    b.caja((1.75, 0.34, 0.03), (0, 0, 0), CREMA)
    b.texto("NO ESTACIONARSE", 0.13, (0, 0, 0.02), color("a5322b"))
    b.marco = mover(0, 0, 0)

    losa(a, 1.58, 2.36, 1.92, 2.3, 0.7, tono(CONCRETO, 1.05), 0.05)
    losa(a, 1.9, 1.75, 2.06, 1.6, 0.55, tono(CONCRETO, 0.94), 0.03)
    # Una franja en cada canto, para saber de quién es desde lejos.
    def franja(_ancho, _lado):
        a.caja((1.6, 0.16, 0.04), (0, 1.75, -0.02), BANDO, 0.005)
    por_lado(a, (4.68, 4.68), franja)
    # La torreta, por donde asoma la quinta arma.
    a.tubo((0, 2.02, 0), (0, 2.12, 0), 0.52, 0.52, METAL, 16)
    for k in range(-2, 3):
        a.marco = girar(y=math.pi + k * 0.5)
        a.caja((0.3, 0.3, 0.05), (0, 2.24, -0.48), tono(METAL, 1.25), 0.01)
    a.marco = mover(0, 0, 0)
    # Costales, tierra y ramas encima, ventilas y varilla que sobró.
    azar = random.Random(9)
    for i in range(16):
        g = i * math.tau / 16
        if i % 4 != 3:
            saco(a, (1.75 * math.cos(g), 1.92, 1.75 * math.sin(g)), -g, 0.5)
    for i in range(16):
        g, r = azar.uniform(0, math.tau), azar.uniform(0.75, 1.45)
        a.caja((azar.uniform(0.25, 0.5), 0.03, azar.uniform(0.18, 0.36)), (r * math.cos(g), 2.08 + azar.uniform(0, 0.03), r * math.sin(g)),
               tono(RED, azar.uniform(0.75, 1.15)), 0, girar(y=azar.uniform(0, 3), x=azar.uniform(-0.15, 0.15)))
    for x, z in ((1.2, -0.95), (-1.15, 0.95)):
        a.tubo((x, 2.0, z), (x, 2.42, z), 0.09, 0.09, METAL, 8)
        a.tubo((x, 2.42, z), (x, 2.5, z), 0.17, 0.05, tono(METAL, 1.3), 8)
    varillas(a, -1.95, 1.9, -1.2, 0.35)
    bandera(a, 1.6, 1.92, 1.55, 1.7)
    b.sombra = (0.0, 1.4, 0.72)
    b.objeto("base")
    a.objeto("alto")
    # Una ametralladora pesada que gira sobre su origen, hacia -Z.
    m = Malla()
    m.caja((0.13, 0.17, 0.5), (0, 0.02, -0.08), METAL, 0.015)
    m.caja((0.17, 0.14, 0.2), (0.15, 0, -0.06), color("4d5a40"), 0.01)
    m.tubo((0, 0.03, -0.3), (0, 0.03, -0.62), 0.05, 0.05, tono(METAL, 1.3), 10)
    m.tubo((0, 0.03, -0.6), (0, 0.03, -0.9), 0.028, 0.026, METAL, 8)
    m.tubo((0, 0.03, -0.88), (0, 0.03, -0.97), 0.045, 0.045, tono(METAL, 0.8), 8)
    m.caja((0.62, 0.3, 0.035), (0, 0.03, -0.32), tono(METAL, 1.15), 0.01)
    m.objeto("arma")
    exportar("edificios/bunker.glb")


def crear():
    fortin()
    bunker()
    puesto_de_mando()
    cuartel()
    taller()
    base_avanzada()
    hospital("hospital_litoral", "SALUD LITORAL", "1f6d63", "eceae0")
    hospital("hospital_interior", "SALUD INTERIOR", "7a2f3a", "e2d6b8")
