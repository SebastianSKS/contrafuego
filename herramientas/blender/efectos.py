"""Las bocanadas de humo, polvo y fuego, hechas con ruido: dieciséis dibujos en una hoja de 4 x 4.

Cada una es una nube de verdad, de tres dimensiones, alumbrada desde arriba y retratada de frente.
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


def crear():
    azar = np.random.default_rng(77)
    hoja = np.zeros((LADO * POR_LADO, LADO * POR_LADO, 4))
    for k in range(POR_LADO ** 2):
        dibujo = np.dstack([agrandar(c, 2) for c in bocanada(azar)])
        y, x = k // POR_LADO * LADO, k % POR_LADO * LADO
        hoja[y:y + LADO, x:x + LADO] = dibujo
    guardar("bocanadas", *(hoja[..., c] for c in range(4)))
