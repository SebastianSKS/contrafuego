"""Las bocanadas de humo, polvo y fuego y las manchas del suelo, hechas con ruido: dieciséis dibujos
de cada cosa en una hoja de 4 x 4.

Cada bocanada es una nube de verdad, de tres dimensiones, alumbrada desde arriba y retratada de frente.
R: cuánta luz le da. G: qué tan gruesa es ahí; donde lo es más, el fuego quema más. B: ruido para
deshacerla de a poco. A: lo espeso.
"""
import numpy as np

from texturas import guardar

LADO = 256
FONDO = 72
POR_LADO = 4
# Metros de nube que caben en medio cuadro.
LLENA = 0.78
# Hacia la luz, en (derecha, arriba, hacia quien mira).
LUZ = np.array([-0.35, 0.80, 0.48])


def ruido_3d(azar, forma, desde, hasta, caida):
    ejes = [np.fft.fftfreq(n, 1.0 / n) for n in forma]
    z, y, x = np.meshgrid(*ejes, indexing="ij")
    f = np.sqrt(x ** 2 + y ** 2 + (z * forma[1] / forma[0]) ** 2)
    peso = np.where((f >= desde) & (f <= hasta), 1.0 / np.maximum(f, 1.0) ** caida, 0.0)
    r = np.real(np.fft.ifftn(np.fft.fftn(azar.standard_normal(forma)) * peso))
    return r / r.std()


def bocanada(azar, lado=128):
    """Una nube de coliflor: una bola a la que el ruido le saca y le mete bultos."""
    forma = (FONDO, lado, lado)
    # Casi llena su cuadro.
    z, y, x = np.meshgrid(*(np.linspace(a, -a, n) for a, n in ((-LLENA, FONDO), (LLENA, lado), (-LLENA, lado))), indexing="ij")
    # Cada una algo aplastada hacia un lado distinto.
    giro, chata = azar.uniform(0, np.pi), azar.uniform(0.78, 0.98)
    u, v = x * np.cos(giro) + y * np.sin(giro), -x * np.sin(giro) + y * np.cos(giro)
    lejos = np.sqrt((u / 1.0) ** 2 + (v / chata) ** 2 + (z / 0.92) ** 2)
    # El valor absoluto del ruido da bultos redondos separados por surcos.
    bultos = 1.0 - np.abs(ruido_3d(azar, forma, 2, 7, 1.7)) * 0.95
    fino = 1.0 - np.abs(ruido_3d(azar, forma, 6, 40, 1.75)) * 0.95
    orilla = 0.50 + 0.17 * bultos + 0.09 * fino - lejos
    denso = np.clip(orilla * 6.0, 0, 1) * np.clip((LLENA * 0.98 - np.sqrt(x ** 2 + y ** 2)) * 8, 0, 1)
    # Cuánta nube hay entre cada punto y la luz.
    tapa = np.zeros(forma)
    for i in range(1, 15):
        lejos_luz = i * 0.055 / LLENA
        tapa += np.roll(denso, (-round(LUZ[2] * lejos_luz * FONDO / 2), round(LUZ[1] * lejos_luz * lado / 2),
                                -round(LUZ[0] * lejos_luz * lado / 2)), (0, 1, 2)) * 0.055
    claro = 0.16 + 0.84 * np.exp(-tapa * 5.5)
    # De frente hacia atrás.
    queda = np.ones((lado, lado))
    luz, grueso = np.zeros((lado, lado)), np.zeros((lado, lado))
    for k in range(FONDO - 1, -1, -1):
        aqui = 1.0 - np.exp(-denso[k] * 9.0 * 2.0 * LLENA / FONDO)
        luz += queda * aqui * claro[k]
        queda *= 1.0 - aqui
        grueso += denso[k] * 2.0 * LLENA / FONDO
    espeso = 1.0 - queda
    luz = np.where(espeso > 0.004, luz / np.maximum(espeso, 0.004), 0.5)
    deshace = ruido_3d(azar, (8, lado, lado), 3, 34, 1.15)[0]
    deshace = np.argsort(np.argsort(deshace, axis=None)).reshape(lado, lado) / (lado * lado - 1.0)
    return luz, grueso / 1.35, deshace, espeso


def agrandar(hoja, veces):
    """Al doble, suavizando entre puntos."""
    n = hoja.shape[0]
    donde = np.clip((np.arange(n * veces) + 0.5) / veces - 0.5, 0, n - 1.001)
    i, t = donde.astype(int), donde % 1
    filas = hoja[i] * (1 - t)[:, None] + hoja[i + 1] * t[:, None]
    return filas[:, i] * (1 - t) + filas[:, i + 1] * t


def gotas(azar, cuantas, reparto, lado):
    """Muchas gotas alargadas. "reparto" da, de cada una, dónde cae, hacia dónde corre, qué tan ancha
    es y cuántas veces más larga. Devuelve cuánto cubren, de 0 a 1."""
    yy, xx = np.mgrid[-1:1:lado * 1j, -1:1:lado * 1j]
    cubre = np.zeros((lado, lado))
    for _ in range(cuantas):
        x, y, a, ancho, largo = reparto()
        u = (xx - x) * np.cos(a) + (yy - y) * np.sin(a)
        v = -(xx - x) * np.sin(a) + (yy - y) * np.cos(a)
        # Una punta más delgada que la otra, como corre el líquido.
        v = v * (1.0 + 0.6 * np.clip(u / (ancho * largo), -1, 1))
        lejos = np.sqrt((u / largo) ** 2 + v ** 2) / ancho
        cubre = np.maximum(cubre, np.clip((1.0 - lejos) * ancho * lado * 0.5, 0, 1) * np.clip(1.35 - lejos * 0.5, 0, 1))
    return cubre


def manchas(azar, lado=128):
    """Lo que deja una herida en el suelo. De 0 a 5, charcos; de 6 a 9, salpicaduras hacia la derecha;
    de 10 a 12, reventones hacia todos lados; de 13 a 15, el rastro de quien se arrastra.
    R: cuándo se moja cada punto, de 0 al empezar a 1 al final. G: qué tan espesa queda ahí."""
    yy, xx = np.mgrid[-1:1:lado * 1j, -1:1:lado * 1j]
    r, a = np.hypot(xx, yy), np.arctan2(yy, xx)
    hojas = []

    def ruido(desde, hasta, caida=1.4):
        return ruido_3d(azar, (4, lado, lado), desde, hasta, caida)[0]

    for k in range(6):
        orilla = 0.60 + sum(np.cos(a * n + azar.uniform(0, 6.3)) * 0.13 / n ** 0.6 for n in (1, 2, 3, 4, 6)) + ruido(2, 9) * 0.06
        campo = r / np.maximum(orilla, 0.18) * 0.9
        suelta = gotas(azar, 9, lambda: (*((lambda t, d: (np.cos(t) * d, np.sin(t) * d))(azar.uniform(0, 6.3), azar.uniform(0.5, 0.85))),
                                         azar.uniform(0, 3), azar.uniform(0.015, 0.05), 1.3), lado)
        campo = np.minimum(campo, 1.0 - suelta * 0.75)
        hojas.append((campo, np.clip(1.15 - r / orilla, 0, 1)))
    for k in range(4):
        def lanzada():
            d = azar.random() ** 0.75 * 1.75
            t = azar.normal(0, 0.24 + 0.05 * k)
            return -0.88 + d * np.cos(t), d * np.sin(t), t, (0.085 * (1 - d / 2.1) ** 2 + 0.013) * azar.uniform(0.5, 1.4), 1.0 + 2.6 * azar.random() * min(d, 1.0)
        c = gotas(azar, 85, lanzada, lado)
        hojas.append((1.0 - c, np.clip(c * 0.8 - (xx + 0.9) * 0.2, 0.1, 1)))
    for k in range(3):
        def reventada():
            d, t = 0.05 + azar.random() ** 0.8 * 0.85, azar.uniform(0, 6.3)
            return d * np.cos(t), d * np.sin(t), t, (0.10 * (1 - d) ** 1.6 + 0.012) * azar.uniform(0.5, 1.5), 1.0 + 4.5 * azar.random() * d
        c = gotas(azar, 150, reventada, lado)
        centro = np.clip((0.33 + ruido(2, 9) * 0.09 - r) * 9, 0, 1)
        c = np.maximum(c, centro)
        hojas.append((1.0 - c, np.clip(c - r * 0.55, 0.1, 1)))
    for k in range(3):
        # Vetas a lo largo, deshilachadas en las orillas; las puntas se encajan una con otra.
        vetas = np.interp(yy[:, 0], np.linspace(-1, 1, 23), azar.random(23))[:, None]
        cuerpo = 0.44 + ruido(1, 6) * 0.07 - np.abs(yy)
        c = np.clip(cuerpo * 7, 0, 1) * np.clip(vetas * 1.5 - 0.1 + ruido(3, 24) * 0.16, 0, 1) * np.clip((0.98 - np.abs(xx)) * 7, 0, 1)
        hojas.append((1.0 - c * 0.96, c * 0.45))
    hoja = np.zeros((lado * 4, lado * 4, 2))
    # Que nada toque la orilla de su cuadro: se vería la de junto.
    margen = np.clip((1.0 - np.maximum(np.abs(xx), np.abs(yy))) * 14, 0, 1)
    for k, (campo, espesa) in enumerate(hojas):
        y, x = k // 4 * lado, k % 4 * lado
        hoja[y:y + lado, x:x + lado, 0] = 1.0 - (1.0 - np.clip(campo, 0, 1)) * margen
        hoja[y:y + lado, x:x + lado, 1] = np.clip(espesa, 0, 1)
    guardar("manchas", hoja[..., 0], hoja[..., 1], np.zeros_like(hoja[..., 0]))


def crear():
    manchas(np.random.default_rng(404))
    azar = np.random.default_rng(77)
    hoja = np.zeros((LADO * POR_LADO, LADO * POR_LADO, 4))
    for k in range(POR_LADO ** 2):
        dibujo = np.dstack([agrandar(c, 2) for c in bocanada(azar)])
        y, x = k // POR_LADO * LADO, k % POR_LADO * LADO
        hoja[y:y + LADO, x:x + LADO] = dibujo
    guardar("bocanadas", *(hoja[..., c] for c in range(4)))
