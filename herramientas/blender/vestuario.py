"""Cómo viste cada ejército. Aquí está la malla de los soldados; soldado.py pone esqueleto y animaciones.

Guardia del Litoral: tropa regular y pareja, de gris de humo, con placas, casco de corte alto y guantes.
Mando Interior: tropa irregular de invierno: capote, gorro tejido, ropa de trabajo, cuero y cananas. Todo
apagado y sucio: lo único con color es la cinta del bando.
"""
import math

from comun import BANDO, BANDO_OSCURO, INTERIOR, LITORAL, TELA, TELA_CLARA, TELA_OSCURA, Malla, color, girar, tono

METAL = color("34393d")
ACERO = color("8a9094")
POLIMERO = color("2f3538")
LENTE = color("16252c")
PANTALLA = color("4f9fa8")
BLANCO = color("b9b5a8")
AMARILLO = color("77673a")
COHETE = color("7b5a35")
HIERBA = color("6d6a3a")
HIERBA_SECA = color("93824f")
MANGO = color("9a7a4c")

# Litoral
PLACA = color("3b4341")
CORREA = color("262b2a")
GUANTE = color("272a2a")
BOTA = color("3f3c35")
CAJA_MUNICION = color("434a45")

# Interior
MEZCLILLA = color("3c4144")
MEZCLILLA_VIEJA = color("51544f")
GAMUZA = color("574b39")
CUERO = color("3d2d20")
CUERO_OSCURO = color("29201a")
LONA = color("625a45")
MANTA = color("87806c")
CAPOTE = color("454034")
CAPOTE_LODO = color("5b5040")
CAPOTE_OSCURO = color("322c26")
MADERA = color("5f4330")
LATON = color("957b43")
OXIDO = color("5f4434")
FRANELA = color("4e3531")
FRANELA_GRIS = color("4a4c49")

PIELES = [color("a87855"), color("8e6040"), color("b98a66"), color("7b5138")]
CEJA = color("2a1d17")

HOMBRO_X, HOMBRO_Y = 0.225, 1.38
BRAZO, ANTEBRAZO = 0.30, 0.36
CADERA_X = 0.1
TIPOS = ["fusilero", "ametrallador", "antiblindaje", "medico", "tirador", "operador_dron", "ingeniero", "morterista"]
LADOS = ((1, "d"), (-1, "i"))


def malla_de_soldado(ejercito):
    m = Malla()
    m.ejercito, m.rincones = ejercito, 0.2
    m.polvo = (0.0, 0.62, 0.55 if ejercito == INTERIOR else 0.4)
    # Brazos y arma se mueven aparte: al construirla están en otro sitio y no deben mancharse de sombra.
    m.grupos = {"brazo_d": 1, "antebrazo_d": 1, "brazo_i": 2, "antebrazo_i": 2, "arma": 3}
    m.de_metal(METAL, ACERO, LATON)
    m.de_vidrio(LENTE, PANTALLA)
    return m


def cuerpo(m, tipo, ejercito):
    piel = PIELES[(TIPOS.index(tipo) * 3 + ejercito) % len(PIELES)]
    (litoral if ejercito == LITORAL else interior)(m, tipo, piel)


# --- Partes comunes ---

def piernas(m, pantalon, bota, hueco=0.0, rodillera=None, suela=None):
    """Pantalón con bolsa sobre la bota. "hueco" lo hace más ancho."""
    for lado, s in LADOS:
        x = CADERA_X * lado
        m.hueso = "muslo_" + s
        m.anillos([(0.5, 0.071 + hueco, 0.075 + hueco), (0.6, 0.08 + hueco, 0.086 + hueco), (0.76, 0.093 + hueco, 0.102 + hueco),
                   (0.9, 0.098, 0.115), (0.96, 0.08, 0.09)], (x, 0, 0), pantalon)
        m.hueso = "canilla_" + s
        m.anillos([(0.2, 0.058, 0.06), (0.235, 0.076 + hueco, 0.08 + hueco), (0.3, 0.073 + hueco, 0.078 + hueco), (0.4, 0.074, 0.084),
                   (0.52, 0.074 + hueco, 0.076 + hueco), (0.56, 0.05, 0.05)], (x, 0, 0.006), pantalon)
        if rodillera:
            m.caja((0.108, 0.13, 0.045), (x, 0.505, -0.075), rodillera, 0.018)
            m.caja((0.07, 0.06, 0.02), (x, 0.51, -0.1), tono(rodillera, 1.35), 0.008)
            m.anillos([(0.49, 0.078, 0.083), (0.52, 0.078, 0.083)], (x, 0, 0.004), tono(rodillera, 0.7))
        m.anillos([(0.09, 0.056, 0.064), (0.16, 0.059, 0.067), (0.25, 0.064, 0.07)], (x, 0, 0.012), bota)
        m.hueso = "pie_" + s
        m.anillos([(0.022, 0.056, 0.138), (0.06, 0.056, 0.135), (0.1, 0.05, 0.09), (0.14, 0.047, 0.055)], (x, 0, -0.045), bota, 0.0)
        m.anillos([(0.0, 0.06, 0.145), (0.026, 0.06, 0.145)], (x, 0, -0.045), suela or tono(bota, 0.5))


def tronco(m, tela, ancho=1.0, panza=0.0):
    m.anillos([(0.95, 0.142 + panza * 0.4, 0.1 + panza * 0.6), (1.06, 0.147 + panza * 0.6, 0.106 + panza), (1.22, 0.166 * ancho, 0.116 + panza * 0.4),
               (1.35, 0.187 * ancho, 0.118), (1.42, 0.165 * ancho, 0.1), (1.47, 0.085, 0.075)], (0, 0, 0), tela)


def cadera(m, tela, cinto):
    m.anillos([(0.79, 0.135, 0.1), (0.86, 0.163, 0.118), (0.95, 0.158, 0.112), (1.0, 0.146, 0.104)], (0, 0, 0), tela)
    m.anillos([(0.93, 0.166, 0.12), (0.975, 0.166, 0.12)], (0, 0, 0), cinto)


def brazos(m, tela, mano, grueso=1.0, antebrazo=None, brazalete=True, codera=None):
    for lado, s in LADOS:
        x = HOMBRO_X * lado
        g = grueso
        m.hueso = "brazo_" + s
        m.anillos([(1.06, 0.05 * g, 0.054 * g), (1.14, 0.057 * g, 0.062 * g), (1.3, 0.066 * g, 0.072 * g), (1.39, 0.069 * g, 0.076 * g),
                   (1.435, 0.052 * g, 0.058 * g), (1.45, 0.02, 0.025)], (x, 0, 0), tela)
        if brazalete:
            # En la guerra moderna es lo que separa a unos de otros.
            m.anillos([(1.195, 0.071 * g, 0.077 * g), (1.205, 0.075 * g, 0.081 * g), (1.285, 0.077 * g, 0.083 * g), (1.295, 0.073 * g, 0.079 * g)],
                      (x, 0, 0), BANDO)
        m.hueso = "antebrazo_" + s
        manga = antebrazo or tela
        m.anillos([(0.775, 0.036, 0.038), (0.86, 0.044 * g, 0.046 * g), (0.99, 0.052 * g, 0.056 * g), (1.08, 0.054 * g, 0.056 * g),
                   (1.115, 0.035, 0.038)], (x, 0, 0), manga)
        if codera:
            m.caja((0.085, 0.11, 0.04), (x, 1.07, 0.05), codera, 0.016)
        # Palma, dedos doblados y pulgar.
        base = HOMBRO_Y - BRAZO - ANTEBRAZO
        m.caja((0.048, 0.085, 0.078), (x, base + 0.012, 0), mano, 0.016)
        m.caja((0.046, 0.055, 0.07), (x - 0.012 * lado, base - 0.045, -0.004), mano, 0.016)
        m.caja((0.03, 0.06, 0.028), (x - 0.02 * lado, base + 0.0, -0.045), mano, 0.01, girar(x=0.5))
        m.anillos([(base + 0.05, 0.041, 0.043), (base + 0.075, 0.041, 0.043)], (x, 0, 0), tono(mano, 0.75))


def craneo(m, piel, barba=None):
    """Cara con mentón, pómulos, nariz, cejas y orejas."""
    m.anillos([(1.4, 0.05, 0.055), (1.55, 0.049, 0.054)], (0, 0, 0.004), piel)
    m.anillos([(1.515, 0.03, 0.036), (1.535, 0.05, 0.066), (1.575, 0.066, 0.086), (1.63, 0.075, 0.096), (1.69, 0.078, 0.1), (1.74, 0.07, 0.09),
               (1.775, 0.04, 0.055)], (0, 0, -0.01), piel)
    m.perfil([(-0.1, 1.655), (-0.128, 1.6), (-0.1, 1.592)], -0.012, 0.012, piel, 'x', 0.003)
    for lado in (-1, 1):
        m.caja((0.036, 0.011, 0.014), (0.031 * lado, 1.664, -0.1), CEJA, 0.003, girar(y=-0.25 * lado))
        m.caja((0.02, 0.01, 0.01), (0.03 * lado, 1.642, -0.1), CEJA, 0.002)
        m.caja((0.014, 0.045, 0.03), (0.077 * lado, 1.635, 0.004), piel, 0.005)
    m.caja((0.034, 0.008, 0.01), (0, 1.565, -0.095), tono(piel, 0.55), 0.002)
    if barba:
        m.anillos([(1.505, 0.034, 0.044), (1.53, 0.056, 0.074), (1.575, 0.071, 0.091), (1.6, 0.07, 0.088)], (0, 0, -0.012), barba)
        m.caja((0.05, 0.012, 0.014), (0, 1.583, -0.104), barba, 0.004)


def cruz(m, centro, lado, frente):
    """Cruz blanca sobre un cuadro del bando. "frente" es el eje hacia donde mira: 1 arriba, 2 atrás.
    La roja sobre blanco es un emblema protegido y no se usa."""
    x, y, z = centro
    if frente == 1:
        m.caja((lado, 0.02, lado), centro, BANDO)
        m.caja((lado * 0.72, 0.02, lado * 0.24), (x, y + 0.008, z), BLANCO)
        m.caja((lado * 0.24, 0.022, lado * 0.72), (x, y + 0.008, z), BLANCO)
    else:
        m.caja((lado, lado, 0.02), centro, BANDO)
        m.caja((lado * 0.72, lado * 0.24, 0.02), (x, y, z + 0.008), BLANCO)
        m.caja((lado * 0.24, lado * 0.72, 0.022), (x, y, z + 0.008), BLANCO)


def matas(m, cuantas, abajo, arriba, radio, fondo, centro_z, detras=-0.05):
    for i in range(cuantas):
        a = i * 2.4
        x, z = radio * math.sin(a), centro_z + fondo * math.cos(a)
        if z < detras:
            continue
        m.caja((0.05, 0.15, 0.03), (x, abajo + (arriba - abajo) * i / cuantas, z), HIERBA if i % 3 else HIERBA_SECA, 0.0,
               girar(x=0.5 * math.cos(a), z=-0.5 * math.sin(a), y=a))


def rollo(m, y, z, medio, radio, tinte, cinta):
    m.tubo((-medio, y, z), (medio, y, z), radio, radio, tinte, 10)
    for x in (-medio * 0.55, medio * 0.55):
        m.tubo((x - 0.012, y, z), (x + 0.012, y, z), radio * 1.08, radio * 1.08, cinta, 10)


def mando(m):
    """El control del dron, colgado al pecho. Al pilotar pone ahí las manos."""
    m.caja((0.3, 0.05, 0.17), (0, 1.13, -0.29), POLIMERO, 0.016, girar(x=0.35))
    m.caja((0.17, 0.012, 0.1), (0, 1.162, -0.288), PANTALLA, 0, girar(x=0.35))
    for lado in (-1, 1):
        m.tubo((0.115 * lado, 1.15, -0.29), (0.115 * lado, 1.2, -0.305), 0.012, 0.012, METAL, 6)
        m.caja((0.022, 0.32, 0.01), (0.11 * lado, 1.29, -0.19), CORREA, 0, girar(x=-0.32))


def cartuchos(m, puntos, largo=0.05):
    """Hilera de balas de latón: cada punto es (lugar, giro en z)."""
    for (x, y, z), giro in puntos:
        m.tubo((x - math.cos(giro) * largo / 2, y - math.sin(giro) * largo / 2, z),
               (x + math.cos(giro) * largo / 2, y + math.sin(giro) * largo / 2, z), 0.0085, 0.006, LATON, 5)


def antena(m, x, y, z, alto):
    m.tubo((x, y, z), (x * 1.15, y + alto, z + 0.04), 0.007, 0.003, METAL, 4)
    m.tubo((x, y - 0.03, z), (x, y + 0.04, z), 0.013, 0.011, POLIMERO, 6)


# --- Guardia del Litoral ---

def litoral(m, tipo, piel):
    pesado = tipo == "ametrallador"
    piernas(m, TELA_OSCURA, BOTA, 0.004, POLIMERO)
    m.hueso = "muslo_d"
    m.caja((0.045, 0.17, 0.085), (CADERA_X + 0.105, 0.77, 0.0), POLIMERO, 0.014)
    m.caja((0.03, 0.05, 0.05), (CADERA_X + 0.11, 0.88, 0.012), METAL, 0.008)
    m.hueso = "muslo_i"
    m.caja((0.04, 0.14, 0.11), (-CADERA_X - 0.1, 0.72, -0.005), TELA, 0.014)
    m.hueso = "pelvis"
    cadera(m, TELA_OSCURA, CORREA)
    m.caja((0.07, 0.11, 0.1), (-0.185, 0.93, 0.02), PLACA, 0.018)
    m.caja((0.12, 0.1, 0.06), (0.07, 0.92, 0.14), PLACA, 0.018)
    m.hueso = "torso"
    ancho = 1.12 if pesado else 1.0
    tronco(m, TELA, ancho)
    placas(m, ancho, tipo)
    {"fusilero": litoral_asalto, "ametrallador": litoral_municion, "antiblindaje": litoral_cohetes, "medico": litoral_botiquin,
     "tirador": litoral_red, "operador_dron": litoral_antenas, "ingeniero": litoral_zapador, "morterista": litoral_granadas}[tipo](m)
    m.hueso = "cabeza"
    craneo(m, piel)
    casco(m, tipo)
    brazos(m, TELA, GUANTE, 1.14 if pesado else 1.0, codera=POLIMERO)
    if pesado:
        for lado, s in LADOS:
            m.hueso = "brazo_" + s
            m.caja((0.035, 0.17, 0.15), (0.31 * lado, 1.36, 0.0), PLACA, 0.018, girar(z=0.12 * lado))


def placas(m, ancho, tipo):
    """Chaleco de placas: bloque al frente, bloque atrás, tirantes y costados."""
    m.caja((0.27 * ancho, 0.33, 0.055), (0, 1.225, -0.128), PLACA, 0.022)
    m.caja((0.29 * ancho, 0.37, 0.05), (0, 1.22, 0.125), PLACA, 0.022)
    m.anillos([(1.05, 0.165 * ancho, 0.125), (1.07, 0.172 * ancho, 0.132), (1.17, 0.177 * ancho, 0.134), (1.19, 0.17 * ancho, 0.127)], (0, 0, 0), tono(PLACA, 0.82))
    for lado in (-1, 1):
        m.caja((0.062, 0.035, 0.27), (0.102 * lado, 1.425, 0.0), PLACA, 0.012, girar(z=-0.22 * lado))
    if tipo in ("tirador", "operador_dron"):
        return
    for x in (-0.092, 0.0, 0.092):
        # Cargadores asomando de su funda.
        m.caja((0.076, 0.115, 0.04), (x, 1.115, -0.172), CORREA, 0.01)
        m.caja((0.055, 0.05, 0.026), (x, 1.185, -0.17), METAL, 0.006)
    m.caja((0.052, 0.1, 0.04), (0.098, 1.315, -0.168), POLIMERO, 0.01)
    m.tubo((0.098, 1.36, -0.168), (0.104, 1.47, -0.16), 0.007, 0.005, METAL, 5)
    m.caja((0.09, 0.045, 0.012), (-0.06, 1.335, -0.16), BANDO, 0.004)
    m.caja((0.05, 0.06, 0.05), (-0.185 * ancho, 1.12, -0.05), CORREA, 0.012)


def casco(m, tipo):
    if tipo == "tirador":
        capucha(m, TELA_CLARA, TELA_OSCURA)
        return
    if tipo == "operador_dron":
        gorra(m, TELA, TELA_OSCURA)
        # Gafas de vuelo subidas a la frente.
        m.caja((0.17, 0.085, 0.085), (0, 1.775, -0.125), POLIMERO, 0.02, girar(x=0.3))
        m.caja((0.13, 0.05, 0.01), (0, 1.786, -0.17), PANTALLA, 0.004, girar(x=0.3))
        orejeras(m)
        return
    # Corte alto: deja libre la oreja, con riel a los lados y montura al frente.
    m.anillos([(1.675, 0.099, 0.118), (1.69, 0.108, 0.128), (1.735, 0.112, 0.133), (1.785, 0.099, 0.118), (1.82, 0.066, 0.082), (1.835, 0.022, 0.03)],
              (0, 0, 0.004), TELA_CLARA)
    m.anillos([(1.6, 0.087, 0.06), (1.69, 0.105, 0.075)], (0, 0, 0.068), TELA)
    m.anillos([(1.692, 0.114, 0.134), (1.722, 0.117, 0.137)], (0, 0, 0.004), BANDO)
    m.caja((0.05, 0.05, 0.022), (0, 1.752, -0.128), POLIMERO, 0.007)
    m.caja((0.034, 0.03, 0.03), (0, 1.775, -0.135), METAL, 0.006)
    m.caja((0.075, 0.05, 0.026), (0, 1.735, 0.14), CORREA, 0.008)
    for lado in (-1, 1):
        m.caja((0.014, 0.024, 0.13), (0.117 * lado, 1.742, 0.01), POLIMERO, 0.004)
        m.caja((0.008, 0.13, 0.014), (0.078 * lado, 1.585, -0.035), CORREA, 0, girar(x=-0.35))
    m.caja((0.05, 0.02, 0.03), (0, 1.515, -0.068), CORREA, 0.006)
    # Lentes balísticos.
    m.anillos([(1.627, 0.079, 0.1), (1.662, 0.082, 0.104)], (0, 0, -0.013), LENTE)
    orejeras(m)
    if tipo == "medico":
        cruz(m, (0, 1.838, 0.004), 0.13, 1)
    elif tipo == "ametrallador":
        # Tapabocas y visera subida.
        m.anillos([(1.5, 0.05, 0.06), (1.54, 0.066, 0.084), (1.6, 0.078, 0.1)], (0, 0, -0.012), TELA_OSCURA)
        m.anillos([(1.44, 0.085, 0.085), (1.52, 0.07, 0.076)], (0, 0, 0.004), PLACA)
    elif tipo == "ingeniero":
        m.tubo((0.12, 1.755, -0.03), (0.12, 1.755, -0.12), 0.018, 0.022, AMARILLO, 8)
        m.anillos([(1.735, 0.115, 0.136), (1.75, 0.115, 0.136)], (0, 0, 0.004), AMARILLO)
    elif tipo == "antiblindaje":
        # Visor doble bajado: caza de noche.
        for lado in (-1, 1):
            m.tubo((0.03 * lado, 1.795, -0.13), (0.03 * lado, 1.81, -0.215), 0.02, 0.024, POLIMERO, 8)
            m.tubo((0.03 * lado, 1.81, -0.214), (0.03 * lado, 1.811, -0.219), 0.019, 0.019, LENTE, 8)


def orejeras(m):
    for lado in (-1, 1):
        m.anillos([(1.6, 0.012, 0.03), (1.612, 0.019, 0.04), (1.66, 0.019, 0.04), (1.672, 0.012, 0.03)], (0.092 * lado, 0, 0.004), POLIMERO)
    m.tubo((-0.092, 1.605, -0.02), (-0.045, 1.57, -0.11), 0.005, 0.004, METAL, 4)


def litoral_asalto(m):
    m.anillos([(1.02, 0.115, 0.05), (1.05, 0.137, 0.072), (1.3, 0.137, 0.072), (1.36, 0.1, 0.04)], (0, 0, 0.205), TELA_OSCURA)
    m.caja((0.19, 0.13, 0.045), (0, 1.13, 0.285), PLACA, 0.018)
    m.caja((0.17, 0.065, 0.02), (0, 1.275, 0.282), BANDO, 0.005)
    for lado in (-1, 1):
        m.caja((0.05, 0.17, 0.08), (0.15 * lado, 1.14, 0.2), PLACA, 0.018)
    antena(m, -0.12, 1.36, 0.22, 0.38)


def litoral_municion(m):
    """Mochila dura y cuadrada con la cinta que va al arma."""
    m.caja((0.38, 0.43, 0.2), (0, 1.17, 0.255), CAJA_MUNICION, 0.03)
    for x in (-0.12, 0.12):
        m.caja((0.045, 0.45, 0.215), (x, 1.17, 0.255), CORREA, 0.01)
    m.caja((0.3, 0.05, 0.16), (0, 1.4, 0.255), tono(CAJA_MUNICION, 1.25), 0.014)
    m.caja((0.19, 0.08, 0.02), (0, 1.2, 0.36), BANDO, 0.005)
    m.caja((0.19, 0.03, 0.02), (0, 1.1, 0.36), AMARILLO, 0.004)


def litoral_cohetes(m):
    """Dos tubos de repuesto, cuadrados de punta, cruzados a la espalda."""
    m.caja((0.26, 0.34, 0.1), (0, 1.17, 0.195), TELA_OSCURA, 0.025)
    for lado in (-1, 1):
        m.tubo((0.13 * lado, 0.95, 0.29), (-0.1 * lado, 1.62, 0.31 + 0.05 * lado), 0.045, 0.045, PLACA, 10)
        for a, b in ((0.93, 0.99), (1.58, 1.64)):
            t0, t1 = (a - 0.95) / 0.67, (b - 0.95) / 0.67
            m.tubo((lado * (0.13 - 0.23 * t0), a, 0.29 + (0.02 + 0.05 * lado) * t0), (lado * (0.13 - 0.23 * t1), b, 0.29 + (0.02 + 0.05 * lado) * t1),
                   0.058, 0.058, POLIMERO, 8)
    m.caja((0.16, 0.06, 0.02), (0, 1.03, 0.252), BANDO, 0.005)


def litoral_botiquin(m):
    m.caja((0.33, 0.43, 0.17), (0, 1.2, 0.235), TELA_OSCURA, 0.045)
    for lado in (-1, 1):
        m.caja((0.07, 0.25, 0.14), (0.195 * lado, 1.12, 0.235), PLACA, 0.025)
    rollo(m, 1.455, 0.22, 0.17, 0.05, tono(BLANCO, 0.75), CORREA)
    cruz(m, (0, 1.21, 0.33), 0.21, 2)
    m.caja((0.03, 0.05, 0.06), (0.17, 1.1, -0.1), color("a8433a"), 0.008)


def litoral_red(m):
    """Red de camuflaje: rompe la silueta y desde arriba parece un matorral."""
    m.anillos([(0.8, 0.235, 0.17), (0.92, 0.25, 0.19), (1.1, 0.243, 0.175), (1.36, 0.225, 0.15), (1.45, 0.13, 0.11)], (0, 0, 0.055), TELA_CLARA)
    matas(m, 20, 0.86, 1.42, 0.24, 0.17, 0.055)
    m.caja((0.16, 0.07, 0.02), (0, 1.27, 0.235), BANDO, 0.005)


def litoral_antenas(m):
    m.caja((0.31, 0.38, 0.16), (0, 1.19, 0.225), POLIMERO, 0.03)
    for y in (1.06, 1.12, 1.18):
        m.caja((0.24, 0.016, 0.014), (0, y, 0.306), METAL)
    m.caja((0.2, 0.065, 0.02), (0, 1.3, 0.308), BANDO, 0.005)
    for lado in (-1, 1):
        m.tubo((0.12 * lado, 1.36, 0.24), (0.15 * lado, 1.86, 0.27), 0.012, 0.009, METAL, 6)
        m.caja((0.055, 0.15, 0.018), (0.153 * lado, 1.93, 0.273), POLIMERO, 0.006)
    mando(m)


def litoral_zapador(m):
    """Mochila rígida, detector plegado y conos de cinta amarilla."""
    m.caja((0.31, 0.37, 0.15), (0, 1.17, 0.22), PLACA, 0.03)
    m.caja((0.2, 0.07, 0.02), (0, 1.22, 0.3), BANDO, 0.005)
    m.tubo((-0.17, 0.82, 0.31), (-0.13, 1.66, 0.31), 0.014, 0.014, METAL, 6)
    m.tubo((-0.17, 0.8, 0.3), (-0.17, 0.8, 0.33), 0.1, 0.1, POLIMERO, 12)
    m.tubo((0.13, 0.9, 0.31), (0.13, 1.56, 0.31), 0.016, 0.016, POLIMERO, 6)
    m.perfil([(0.05, 1.5), (0.21, 1.5), (0.21, 1.66), (0.13, 1.76), (0.05, 1.66)], 0.3, 0.32, ACERO)
    for x in (-0.05, 0.05):
        m.tubo((x, 1.06, 0.31), (x, 1.06, 0.345), 0.045, 0.045, AMARILLO, 10)


def litoral_granadas(m):
    m.caja((0.37, 0.3, 0.2), (0, 1.1, 0.24), CAJA_MUNICION, 0.03)
    m.caja((0.22, 0.07, 0.02), (0, 1.1, 0.345), BANDO, 0.005)
    granadas_de_mortero(m, PLACA, AMARILLO)


def granadas_de_mortero(m, cuerpo_granada, franja):
    for x in (-0.11, 0.0, 0.11):
        for z in (0.185, 0.29):
            m.tubo((x, 1.2, z), (x, 1.36, z), 0.044, 0.04, cuerpo_granada, 8)
            m.tubo((x, 1.3, z), (x, 1.325, z), 0.0445, 0.044, franja, 8)
            m.tubo((x, 1.36, z), (x, 1.45, z), 0.035, 0.016, cuerpo_granada, 8)
            m.caja((0.07, 0.06, 0.01), (x, 1.475, z), ACERO)
            m.caja((0.01, 0.06, 0.07), (x, 1.475, z), ACERO)


# --- Mando Interior ---

# (pantalón, camisa, antebrazo o None si es la manga, barba)
ROPA = {"fusilero": (MEZCLILLA, TELA, None, None), "ametrallador": (GAMUZA, TELA_OSCURA, "piel", CEJA),
        "antiblindaje": (MEZCLILLA_VIEJA, MANTA, None, CEJA), "medico": (GAMUZA, FRANELA_GRIS, "piel", None),
        "tirador": (LONA, TELA, None, CEJA), "operador_dron": (MEZCLILLA, tono(CAPOTE_OSCURO, 1.3), None, None),
        "ingeniero": (MEZCLILLA, FRANELA, "piel", CEJA), "morterista": (LONA, TELA, "piel", None)}


def interior(m, tipo, piel):
    pantalon, camisa, manga, barba = ROPA[tipo]
    pesado = tipo == "ametrallador"
    # Botas vaqueras, de trabajo o huaraches cerrados: nadie va igual.
    piernas(m, pantalon, CUERO if tipo in ("fusilero", "antiblindaje", "tirador") else CUERO_OSCURO, 0.01 if tipo != "fusilero" else 0.002,
            CUERO if tipo in ("ingeniero", "morterista") else None)
    m.hueso = "pelvis"
    cadera(m, pantalon, CUERO)
    m.caja((0.06, 0.05, 0.02), (0, 0.952, -0.122), LATON, 0.008)
    m.hueso = "torso"
    ancho = 1.12 if pesado else 1.0
    tronco(m, camisa, ancho, 0.03 if pesado else 0.0)
    {"fusilero": interior_miliciano, "ametrallador": interior_cananas, "antiblindaje": interior_capote, "medico": interior_partera,
     "tirador": interior_cazador, "operador_dron": interior_cables, "ingeniero": interior_herrero, "morterista": interior_mortero}[tipo](m)
    m.hueso = "cabeza"
    craneo(m, piel, barba)
    {"fusilero": tapado, "ametrallador": con_cinta, "antiblindaje": capucha_de_capote, "medico": gorra_cruz, "tirador": sombrero_roto,
     "operador_dron": capuchon, "ingeniero": careta, "morterista": casco_viejo}[tipo](m)
    brazos(m, camisa, CUERO if tipo in ("ingeniero", "tirador") else piel, 1.16 if pesado else 1.0, piel if manga == "piel" else None)
    if manga == "piel":
        for lado, s in LADOS:
            # Manga arremangada.
            m.hueso = "antebrazo_" + s
            m.anillos([(1.035, 0.06, 0.064), (1.05, 0.066, 0.07), (1.09, 0.066, 0.07), (1.1, 0.06, 0.063)], (HOMBRO_X * lado, 0, 0), tono(camisa, 0.85))


def paliacate(m):
    m.anillos([(1.4, 0.112, 0.102), (1.45, 0.106, 0.102), (1.5, 0.074, 0.08)], (0, 0, -0.004), BANDO)
    m.caja((0.1, 0.1, 0.018), (0, 1.385, -0.115), BANDO, 0.006, girar(z=math.pi / 4))
    m.caja((0.05, 0.11, 0.016), (0.02, 1.4, 0.112), BANDO_OSCURO, 0.004, girar(z=0.3))


def canana(m, giro, ancho, z=0.135):
    """Cinturón de balas cruzado, por delante y por detrás."""
    for lado, g in ((-1, giro), (1, -giro)):
        m.caja((0.05, 0.5, 0.014), (0, 1.22, z * lado), CUERO, 0.004, girar(z=g))
        cartuchos(m, [((-d * math.sin(g), 1.22 + d * math.cos(g), z * lado + 0.013 * lado), g) for d in (i * 0.036 - 0.2 for i in range(12))])
    m.caja((0.022, 0.05, 0.26), (math.copysign(0.165 * ancho, giro), 1.395, 0), CUERO, 0.006)


def interior_miliciano(m):
    """Pechera de lona con cargadores curvos, cobija enrollada y morral."""
    m.anillos([(1.03, 0.158, 0.118), (1.05, 0.165, 0.127), (1.19, 0.174, 0.13), (1.21, 0.168, 0.122)], (0, 0, 0), LONA)
    for x in (-0.115, -0.038, 0.038, 0.115):
        m.caja((0.064, 0.16, 0.045), (x, 1.115, -0.142), tono(LONA, 0.84), 0.012)
        m.caja((0.066, 0.05, 0.052), (x, 1.175, -0.142), LONA, 0.01)
        m.caja((0.012, 0.03, 0.01), (x, 1.15, -0.17), CUERO)
    for lado in (-1, 1):
        m.caja((0.03, 0.02, 0.3), (0.1 * lado, 1.435, 0.0), CUERO, 0.005, girar(z=-0.25 * lado))
        m.caja((0.03, 0.26, 0.012), (0.1 * lado, 1.31, -0.128), CUERO, 0.004)
    paliacate(m)
    m.caja((0.27, 0.3, 0.12), (0, 1.15, 0.195), LONA, 0.04)
    m.caja((0.24, 0.12, 0.04), (0, 1.24, 0.25), tono(LONA, 0.8), 0.014)
    m.caja((0.13, 0.06, 0.02), (0, 1.12, 0.262), BANDO, 0.005)
    rollo(m, 1.37, 0.2, 0.19, 0.06, CAPOTE, CUERO)
    m.caja((0.05, 0.14, 0.12), (-0.2, 1.0, 0.05), MANTA, 0.02)


def interior_cananas(m):
    canana(m, 0.72, 1.12, 0.147)
    canana(m, -0.72, 1.12, 0.15)
    paliacate(m)
    m.caja((0.34, 0.36, 0.17), (0, 1.12, 0.245), OXIDO, 0.02)
    m.caja((0.35, 0.035, 0.18), (0, 1.26, 0.245), CUERO, 0.008)
    m.caja((0.35, 0.035, 0.18), (0, 1.0, 0.245), CUERO, 0.008)
    m.caja((0.18, 0.08, 0.02), (0, 1.13, 0.333), BANDO, 0.005)
    # La cinta de balas cae del cajón.
    cartuchos(m, [((0.12 + 0.012 * i, 1.31 + 0.05 * math.sin(i * 0.45), 0.2 - 0.026 * i), 0.2) for i in range(9)], 0.06)


def interior_capote(m):
    """Capote de lona hasta la rodilla, con el lodo seco en la orilla: la silueta más reconocible del Interior."""
    capas = [(0.8, 0.255, 0.215), (0.86, 0.262, 0.222), (1.0, 0.25, 0.208), (1.05, 0.247, 0.203), (1.09, 0.243, 0.198), (1.24, 0.228, 0.177),
             (1.28, 0.224, 0.172), (1.38, 0.205, 0.147), (1.46, 0.12, 0.105), (1.49, 0.075, 0.08)]
    franjas = [CAPOTE_LODO, CAPOTE_LODO, CAPOTE, CAPOTE, CAPOTE, BANDO, CAPOTE, CAPOTE, CAPOTE_OSCURO]
    for i in range(len(franjas)):
        m.anillos([capas[i], capas[i + 1]], (0, 0, 0.012), franjas[i])
    for x, alto in ((-0.11, 0.0), (0.0, 0.06), (0.11, 0.0)):
        # Cohetes de repuesto, de cabeza gorda.
        m.tubo((x, 0.98, 0.27), (x, 1.42 + alto, 0.27), 0.022, 0.022, MADERA, 8)
        m.tubo((x, 1.42 + alto, 0.27), (x, 1.5 + alto, 0.27), 0.025, 0.055, COHETE, 10)
        m.tubo((x, 1.5 + alto, 0.27), (x, 1.68 + alto, 0.27), 0.055, 0.012, COHETE, 10)
    m.caja((0.3, 0.05, 0.1), (0, 1.12, 0.265), CUERO, 0.012)


def interior_partera(m):
    """Chaleco de pesca con bolsas y un maletín de cuero terciado."""
    m.anillos([(1.0, 0.155, 0.117), (1.2, 0.174, 0.126), (1.36, 0.194, 0.127), (1.43, 0.16, 0.107)], (0, 0, 0), MANTA)
    for x in (-0.095, 0.095):
        for y in (1.08, 1.24):
            m.caja((0.09, 0.09, 0.03), (x, y, -0.133), tono(MANTA, 0.82), 0.01)
    m.caja((0.016, 0.4, 0.012), (0, 1.2, -0.128), CUERO)
    paliacate(m)
    m.caja((0.32, 0.34, 0.15), (0, 1.17, 0.215), CUERO, 0.035)
    m.caja((0.3, 0.05, 0.16), (0, 1.32, 0.215), tono(CUERO, 0.7), 0.014)
    cruz(m, (0, 1.17, 0.298), 0.2, 2)
    rollo(m, 1.4, 0.2, 0.16, 0.045, BLANCO, CUERO)


def interior_cazador(m):
    """Costal de yute abierto por la cabeza, con hierba amarrada."""
    m.anillos([(0.82, 0.245, 0.185), (0.95, 0.25, 0.192), (1.12, 0.24, 0.175), (1.36, 0.222, 0.15), (1.45, 0.13, 0.11)], (0, 0, 0.05), LONA)
    matas(m, 24, 0.86, 1.42, 0.24, 0.18, 0.05)
    m.caja((0.045, 0.52, 0.014), (0, 1.18, -0.13), CUERO, 0.004, girar(z=0.7))
    cartuchos(m, [((-d * math.sin(0.7), 1.18 + d * math.cos(0.7), -0.143), 0.7) for d in (i * 0.045 - 0.17 for i in range(8))], 0.055)
    m.caja((0.15, 0.08, 0.02), (0, 1.27, 0.23), BANDO, 0.005)


def interior_cables(m):
    """Mochila escolar con baterías pegadas con cinta y una antena de aluminio."""
    m.caja((0.29, 0.38, 0.15), (0, 1.17, 0.215), MEZCLILLA, 0.05)
    m.caja((0.22, 0.17, 0.06), (0, 1.09, 0.3), tono(MEZCLILLA, 0.75), 0.022)
    for x in (-0.07, 0.07):
        m.caja((0.1, 0.13, 0.05), (x, 1.27, 0.305), POLIMERO, 0.01)
        m.caja((0.104, 0.025, 0.054), (x, 1.27, 0.305), AMARILLO, 0.004)
    m.caja((0.2, 0.05, 0.02), (0, 1.075, 0.334), BANDO, 0.005)
    m.tubo((0.1, 1.34, 0.22), (0.11, 1.9, 0.24), 0.01, 0.008, ACERO, 6)
    for i, largo in enumerate((0.15, 0.13, 0.11, 0.09)):
        # Antena de televisión: hecha en casa.
        m.tubo((0.105 - largo, 1.62 + 0.08 * i, 0.235), (0.105 + largo, 1.62 + 0.08 * i, 0.235), 0.006, 0.006, ACERO, 5)
    mando(m)


def interior_herrero(m):
    """Mandil de cuero, pala y marro; alambre de púas al hombro."""
    m.caja((0.27, 0.44, 0.022), (0, 1.14, -0.128), CUERO, 0.012)
    m.caja((0.29, 0.26, 0.02), (0, 0.87, -0.135), CUERO, 0.01, girar(x=-0.06))
    m.caja((0.14, 0.09, 0.03), (0.02, 1.05, -0.145), tono(CUERO, 0.7), 0.01)
    for lado in (-1, 1):
        m.caja((0.03, 0.02, 0.27), (0.1 * lado, 1.435, 0.0), CUERO, 0.005, girar(z=-0.25 * lado))
    paliacate(m)
    m.caja((0.3, 0.3, 0.14), (0, 1.13, 0.21), LONA, 0.04)
    m.caja((0.2, 0.07, 0.02), (0, 1.1, 0.285), BANDO, 0.005)
    m.tubo((-0.13, 0.86, 0.31), (-0.13, 1.6, 0.31), 0.016, 0.016, MANGO, 6)
    m.perfil([(-0.22, 1.56), (-0.04, 1.56), (-0.04, 1.74), (-0.13, 1.84), (-0.22, 1.74)], 0.3, 0.325, OXIDO)
    m.tubo((0.13, 0.9, 0.31), (0.13, 1.62, 0.31), 0.016, 0.016, MANGO, 6)
    m.tubo((0.03, 1.62, 0.31), (0.23, 1.62, 0.31), 0.045, 0.045, ACERO, 8)
    for radio in (0.12, 0.095):
        puntos = [(radio * math.cos(i * math.tau / 9), 1.3 + radio * math.sin(i * math.tau / 9)) for i in range(9)]
        for (x0, y0), (x1, y1) in zip(puntos, puntos[1:] + puntos[:1]):
            m.tubo((x0, y0, 0.32 + radio * 0.3), (x1, y1, 0.32 + radio * 0.3), 0.011, 0.011, ACERO, 4)


def interior_mortero(m):
    canana(m, 0.75, 1.0, 0.128)
    paliacate(m)
    # Huacal de madera con las granadas paradas.
    for y in (1.02, 1.12, 1.22):
        m.caja((0.38, 0.05, 0.22), (0, y, 0.24), tono(MADERA, 0.9 + (y - 1.02)), 0.006)
    for x in (-0.18, 0.18):
        for z in (0.145, 0.335):
            m.caja((0.03, 0.29, 0.025), (x, 1.12, z), tono(MADERA, 0.75), 0.004)
    m.caja((0.16, 0.06, 0.012), (0, 1.12, 0.355), BANDO, 0.004)
    granadas_de_mortero(m, OXIDO, BLANCO)


def gorra(m, tela, visera, banda=True):
    m.anillos([(1.685, 0.083, 0.104), (1.72, 0.09, 0.112), (1.77, 0.086, 0.106), (1.8, 0.066, 0.082), (1.812, 0.025, 0.034)], (0, 0, 0.002), tela)
    m.anillos([(1.692, 0.05, 0.075), (1.704, 0.056, 0.082)], (0, 0, -0.115), visera)
    m.caja((0.014, 0.01, 0.014), (0, 1.814, 0.002), visera, 0.003)
    if banda:
        m.anillos([(1.688, 0.087, 0.108), (1.714, 0.092, 0.114)], (0, 0, 0.003), BANDO)


def capucha(m, tela, tapa):
    m.anillos([(1.43, 0.14, 0.135), (1.54, 0.118, 0.13), (1.68, 0.117, 0.135), (1.78, 0.094, 0.112), (1.83, 0.05, 0.065), (1.845, 0.015, 0.02)],
              (0, 0, 0.03), tela)
    # Velo sobre la cara: solo asoman los lentes.
    m.caja((0.165, 0.18, 0.075), (0, 1.6, -0.098), tapa, 0.025)
    m.caja((0.14, 0.042, 0.03), (0, 1.65, -0.116), LENTE, 0.012)
    # La capucha cae sobre la frente.
    m.caja((0.17, 0.085, 0.07), (0, 1.715, -0.088), tela, 0.025)
    matas(m, 10, 1.68, 1.8, 0.1, 0.1, 0.04, -0.2)
    m.caja((0.09, 0.025, 0.09), (0, 1.842, 0.03), BANDO, 0.008)


def gorro(m, tela, doblez=None):
    """Tejido y con la orilla doblada."""
    m.anillos([(1.7, 0.086, 0.106), (1.75, 0.087, 0.107), (1.79, 0.072, 0.09), (1.815, 0.042, 0.054), (1.824, 0.012, 0.018)], (0, 0, 0.004), tela)
    m.anillos([(1.672, 0.088, 0.107), (1.68, 0.093, 0.113), (1.716, 0.094, 0.114), (1.724, 0.088, 0.108)], (0, 0, 0.004), doblez or tono(tela, 0.8))


def tapado(m):
    """Gorro tejido y el trapo subido a la nariz."""
    gorro(m, tono(MEZCLILLA, 0.8))
    m.anillos([(1.5, 0.05, 0.058), (1.53, 0.066, 0.084), (1.6, 0.079, 0.102), (1.612, 0.077, 0.099)], (0, 0, -0.012), BANDO)
    m.anillos([(1.57, 0.074, 0.08), (1.69, 0.082, 0.096)], (0, 0, 0.02), CEJA)


def con_cinta(m):
    """Gorro tejido con la cinta del bando amarrada."""
    gorro(m, CAPOTE_OSCURO, BANDO)
    m.caja((0.04, 0.05, 0.03), (0.0, 1.7, 0.116), BANDO_OSCURO, 0.01)
    for lado in (-1, 1):
        m.caja((0.03, 0.14, 0.01), (0.025 * lado, 1.63, 0.128), BANDO_OSCURO, 0.003, girar(z=0.22 * lado, x=0.15))


def ala(m, y, ancho, fondo, copa, tinte, cinta, caida=0.0):
    m.anillos([(y - 0.012 - caida, ancho, fondo), (y + 0.004 - caida, ancho * 1.02, fondo * 1.02), (y + 0.012, 0.1, 0.118)], (0, 0, 0.004), tinte)
    m.anillos([(y, 0.093, 0.112), (y + 0.06, 0.09, 0.108), (y + copa * 0.85, 0.074, 0.094), (y + copa, 0.045, 0.068), (y + copa - 0.012, 0.012, 0.035)],
              (0, 0, 0.004), tinte)
    m.anillos([(y + 0.008, 0.097, 0.116), (y + 0.042, 0.095, 0.113)], (0, 0, 0.004), cinta)


def capucha_de_capote(m):
    """La capucha puesta y una máscara con su filtro: por el humo."""
    m.anillos([(1.42, 0.15, 0.14), (1.54, 0.12, 0.134), (1.68, 0.119, 0.138), (1.78, 0.096, 0.116), (1.835, 0.05, 0.068), (1.85, 0.014, 0.02)], (0, 0, 0.026), CAPOTE)
    m.anillos([(1.735, 0.112, 0.13), (1.765, 0.108, 0.125)], (0, 0, 0.022), BANDO)
    m.caja((0.17, 0.09, 0.07), (0, 1.73, -0.086), CAPOTE, 0.026)
    m.caja((0.15, 0.2, 0.08), (0, 1.59, -0.088), POLIMERO, 0.03)
    for lado in (-1, 1):
        m.tubo((0.036 * lado, 1.652, -0.118), (0.036 * lado, 1.652, -0.142), 0.03, 0.026, LENTE, 9)
    m.tubo((0, 1.555, -0.12), (0, 1.53, -0.18), 0.036, 0.04, tono(LONA, 0.8), 10)


def sombrero_roto(m):
    ala(m, 1.695, 0.18, 0.2, 0.115, LONA, BANDO, 0.022)
    matas(m, 9, 1.72, 1.75, 0.13, 0.14, 0.004, -0.2)


def gorra_cruz(m):
    gorra(m, MANTA, tono(MANTA, 0.75))
    cruz(m, (0, 1.814, 0.004), 0.12, 1)
    m.anillos([(1.57, 0.074, 0.08), (1.69, 0.082, 0.096)], (0, 0, 0.02), CEJA)


def capuchon(m):
    """Sudadera con el gorro puesto y gafas de vuelo hechas con una careta."""
    tela = tono(CAPOTE_OSCURO, 1.3)
    m.anillos([(1.44, 0.12, 0.12), (1.54, 0.098, 0.115), (1.68, 0.1, 0.12), (1.77, 0.086, 0.104), (1.815, 0.045, 0.058), (1.825, 0.012, 0.016)], (0, 0, 0.022), tela)
    m.caja((0.16, 0.09, 0.09), (0, 1.76, -0.105), POLIMERO, 0.018, girar(x=0.35))
    m.caja((0.12, 0.05, 0.01), (0, 1.774, -0.152), PANTALLA, 0.004, girar(x=0.35))
    m.anillos([(1.735, 0.1, 0.12), (1.762, 0.1, 0.12)], (0, 0, 0.018), BANDO)


def careta(m):
    """Careta de soldar levantada sobre un casco de obra."""
    m.anillos([(1.68, 0.1, 0.12), (1.735, 0.105, 0.125), (1.79, 0.085, 0.104), (1.82, 0.03, 0.045)], (0, 0, 0.004), AMARILLO)
    m.anillos([(1.68, 0.125, 0.152), (1.692, 0.125, 0.152)], (0, 0, -0.012), AMARILLO)
    m.anillos([(1.7, 0.107, 0.127), (1.724, 0.109, 0.129)], (0, 0, 0.004), BANDO)
    guardado = m.marco
    m.marco = m.marco @ girar_en((0, 1.75, 0.0), x=1.05)
    m.caja((0.19, 0.2, 0.05), (0, 1.68, -0.15), color("3a3532"), 0.03)
    m.caja((0.11, 0.055, 0.01), (0, 1.71, -0.178), LENTE, 0.004)
    m.marco = guardado


def girar_en(centro, **giro):
    from comun import mover
    return mover(*centro) @ girar(**giro) @ mover(*(-c for c in centro))


def casco_viejo(m):
    """Olla de acero de otra guerra, abollada y pintada a mano."""
    m.anillos([(1.65, 0.118, 0.142), (1.665, 0.112, 0.134), (1.72, 0.107, 0.128), (1.775, 0.092, 0.112), (1.815, 0.055, 0.07), (1.828, 0.015, 0.02)],
              (0, 0, 0.004), OXIDO)
    m.anillos([(1.69, 0.112, 0.133), (1.725, 0.111, 0.132)], (0, 0, 0.004), BANDO)
    m.anillos([(1.57, 0.074, 0.08), (1.66, 0.082, 0.096)], (0, 0, 0.02), CEJA)
    for lado in (-1, 1):
        m.caja((0.008, 0.14, 0.014), (0.076 * lado, 1.59, -0.03), CUERO, 0, girar(x=-0.35))
