"""Texturas propias, hechas con ruido: suelo, desgaste, camuflaje, humo y cráter.

No usa ninguna imagen ajena. Todas se repiten sin costura, salvo el humo, el cráter y el camuflaje.
El relieve del suelo ya trae la sombra puesta: en el juego el sol no se mueve.
"""
import os
import struct
import zlib

import numpy as np

from comun import RAIZ

LADO = 1024
# Hacia el sol, en (x, altura, z) del juego. Va con el nodo Sol de principal.tscn.
SOL = np.array([0.74, 0.66, -0.13])


def guardar(nombre, *canales):
    """Escribe un PNG con esos canales, de 0 a 1."""
    datos = (np.clip(np.dstack(canales), 0, 1) * 255 + 0.5).astype(np.uint8)
    alto, ancho, n = datos.shape
    filas = b"".join(b"\0" + fila.tobytes() for fila in datos)

    def trozo(tipo, cuerpo):
        return struct.pack(">I", len(cuerpo)) + tipo + cuerpo + struct.pack(">I", zlib.crc32(tipo + cuerpo))

    destino = os.path.join(RAIZ, "arte", "texturas", nombre + ".png")
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    with open(destino, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + trozo(b"IHDR", struct.pack(">IIBBBBB", ancho, alto, 8, {3: 2, 4: 6}[n], 0, 0, 0))
                + trozo(b"IDAT", zlib.compress(filas, 9)) + trozo(b"IEND", b""))
    print("TEXTURA", nombre, datos.shape)


def ruido(azar, desde, hasta, caida=1.0, lado=LADO, estira=(1.0, 1.0)):
    """Ruido que se repite sin costura, con detalles de "desde" a "hasta" ondas por lado."""
    fx = np.fft.fftfreq(lado, 1.0 / lado) * estira[0]
    fy = np.fft.fftfreq(lado, 1.0 / lado) * estira[1]
    f = np.hypot(*np.meshgrid(fx, fy))
    peso = np.where((f >= desde) & (f <= hasta), 1.0 / np.maximum(f, 1.0) ** caida, 0.0)
    fase = np.fft.fft2(azar.standard_normal((lado, lado)))
    r = np.real(np.fft.ifft2(fase * peso))
    return r / r.std()


def parejo(r):
    """Lo lleva de 0 a 1 de modo que cada valor ocupe la misma superficie."""
    orden = np.argsort(np.argsort(r, axis=None))
    return (orden / (r.size - 1.0)).reshape(r.shape)


def luz(altura, fuerza):
    """Cuánto alumbra el sol cada punto de ese relieve; 0.5 es suelo plano."""
    dx = (np.roll(altura, -1, 1) - np.roll(altura, 1, 1)) * fuerza
    dz = (np.roll(altura, -1, 0) - np.roll(altura, 1, 0)) * fuerza
    brillo = (-dx * SOL[0] + SOL[1] - dz * SOL[2]) / np.sqrt(dx ** 2 + dz ** 2 + 1)
    return np.clip(brillo / SOL[1] * 0.5, 0, 1)


def piedras(azar, cuantas, radio_min, radio_max, forma=2.0):
    """Domos repartidos al azar. Devuelve el relieve y el tono de cada piedra."""
    altura, tono = np.zeros((LADO, LADO)), np.full((LADO, LADO), 0.5)
    for _ in range(cuantas):
        r = radio_min + (radio_max - radio_min) * azar.random() ** 3
        cx, cy = azar.integers(0, LADO, 2)
        n = int(r * 1.5) + 1
        yy, xx = np.mgrid[-n:n + 1, -n:n + 1]
        a, e = azar.random() * np.pi, azar.uniform(0.6, 1.0)
        u, v = xx * np.cos(a) + yy * np.sin(a), (yy * np.cos(a) - xx * np.sin(a)) / e
        domo = np.clip(1 - (np.abs(u) ** forma + np.abs(v) ** forma) / r ** forma, 0, 1) ** 0.5 * r * 0.6
        ix, iy = np.meshgrid((cx + np.arange(-n, n + 1)) % LADO, (cy + np.arange(-n, n + 1)) % LADO)
        encima = domo > altura[iy, ix]
        altura[iy, ix] = np.where(encima, domo, altura[iy, ix])
        tono[iy, ix] = np.where(encima, azar.uniform(0.2, 0.95), tono[iy, ix])
    return altura, tono


def suelo():
    """R tierra pisada, G pasto seco, B cemento roto. 8 metros por lado."""
    azar = np.random.default_rng(5)
    chicas, tono = piedras(azar, 3400, 1.0, 7)
    terron = ruido(azar, 3, 220, 1.7) * 4.0
    tierra = luz(terron + chicas, 0.5) * 0.75 + tono * 0.12 + ruido(azar, 80, 500, 0.2) * 0.03 + 0.06
    # Pasto: miles de hojas finas, cada una con su tono.
    n, largo = 95000, 15
    x, y = azar.random(n) * LADO, azar.random(n) * LADO
    a = azar.normal(0.0, 1.0, n) + parejo(ruido(azar, 1, 6))[y.astype(int), x.astype(int)] * 6
    claro = azar.uniform(0.15, 1.0, n)
    pasto, alto = np.full((LADO, LADO), 0.12), np.zeros((LADO, LADO))
    tupido = parejo(ruido(azar, 2, 24, 0.9))
    vive = azar.random(n) < 0.35 + tupido[y.astype(int), x.astype(int)]
    for paso in range(largo):
        px = (x + np.cos(a) * paso).astype(int)[vive] % LADO
        py = (y + np.sin(a) * paso).astype(int)[vive] % LADO
        h = claro[vive] * 0.6 + paso / largo * 0.4
        gana = h > alto[py, px]
        alto[py[gana], px[gana]] = h[gana]
        pasto[py[gana], px[gana]] = 0.2 + h[gana] * 0.62
    pelon = np.clip((0.3 - tupido) * 5, 0, 1)
    pasto = pasto * (1 - pelon) + tierra * 0.9 * pelon
    # Cemento: losas gastadas con grietas y grava suelta.
    grieta = np.abs(ruido(azar, 2, 60, 1.3))
    cemento = 0.55 + ruido(azar, 3, 400, 0.8) * 0.06 - np.clip(0.035 - grieta, 0, 1) * 11
    grava, tono2 = piedras(azar, 800, 1.0, 5)
    cemento = np.where(grava > 0.4, luz(grava, 0.6) * 0.8 + tono2 * 0.15, cemento)
    guardar("suelo", tierra, pasto, cemento)


def desgaste():
    """R grano, G manchas parejas, B escurrimientos de arriba abajo. 6 metros por lado."""
    azar = np.random.default_rng(9)
    grano = parejo(ruido(azar, 30, 420, 0.55))
    manchas = parejo(ruido(azar, 2, 160, 1.25))
    chorro = parejo(ruido(azar, 6, 260, 0.7, estira=(1.0, 14.0)))
    chorro = np.clip((chorro - 0.55) * 2.2, 0, 1) * parejo(ruido(azar, 1, 8, 1.0))
    guardar("desgaste", grano, manchas, chorro)


def lamina():
    """Para los vehículos: R pintura que salta, G mugre, B lo que escurre, A salpicaduras. 3.2 metros por lado."""
    lado = 512
    azar = np.random.default_rng(33)
    salta = parejo(ruido(azar, 3, 90, 1.45, lado))
    # Rayones: casi todos a lo largo, como los deja lo que raspa al pasar.
    for _ in range(130):
        x, y, a = azar.random() * lado, azar.random() * lado, azar.normal(0.0, 0.25)
        for paso in range(int(azar.uniform(12, 70))):
            for ancho in range(azar.integers(1, 3)):
                fila, columna = int(y + np.sin(a) * paso + ancho) % lado, int(x + np.cos(a) * paso) % lado
                salta[fila, columna] = max(salta[fila, columna], 0.93)
    mugre = parejo(ruido(azar, 1, 26, 1.1, lado))
    chorro = parejo(ruido(azar, 8, 200, 0.6, lado, estira=(1.0, 16.0)))
    chorro = np.clip((chorro - 0.5) * 2.0, 0, 1) * parejo(ruido(azar, 1, 7, 1.0, lado))
    gotas = np.zeros((lado, lado))
    for _ in range(1500):
        r = 0.9 + 4.6 * azar.random() ** 6
        cx, cy, n = azar.integers(0, lado), azar.integers(0, lado), int(r) + 2
        yy, xx = np.mgrid[-n:n + 1, -n:n + 1]
        gota = np.clip((r - np.hypot(xx, yy * azar.uniform(0.6, 1.0))) * 0.8, 0, 1)
        iy, ix = np.meshgrid((cy + np.arange(-n, n + 1)) % lado, (cx + np.arange(-n, n + 1)) % lado, indexing="ij")
        gotas[iy, ix] = np.maximum(gotas[iy, ix], gota)
    guardar("lamina", salta, mugre, chorro, gotas)


def camuflaje():
    """La tela y la lámina de los dos bandos: la mitad de abajo es del Litoral y la de arriba, del Interior.
    La orilla izquierda es blanca: lo que no lleva camuflaje. superficie.png dice qué tanto brilla cada parte."""
    azar = np.random.default_rng(3)
    lado = 1024

    def pintar(base, capas):
        hoja = np.ones((lado, lado, 3)) * np.array(base)
        for mascara, tinte in capas:
            hoja += (np.array(tinte) - hoja) * mascara[..., None]
        return hoja

    def cuadros(desde, hasta, corte, tamano):
        """Manchas de píxeles grandes, como las de un camuflaje digital."""
        r = parejo(ruido(azar, desde, hasta, 0.75, lado // tamano, (0.6, 1.0)))
        return np.kron((r > corte).astype(float), np.ones((tamano, tamano)))

    # Litoral: gris de humo, en cuadros. Tonos cercanos: de lejos es una sola mancha apagada.
    litoral = pintar((0.36, 0.39, 0.37), [(cuadros(4, 22, 0.55, 16), (0.27, 0.30, 0.29)), (cuadros(5, 40, 0.78, 8), (0.44, 0.46, 0.42)),
                                          (cuadros(4, 26, 0.84, 16), (0.17, 0.19, 0.20)), (cuadros(12, 60, 0.95, 8), (0.17, 0.19, 0.20))])
    # Interior: ocre de tierra con brochazos dados a mano.
    brocha = parejo(ruido(azar, 30, 200, 0.4, lado, (0.12, 1.0)))

    def brochazo(desde, hasta, corte):
        r = parejo(ruido(azar, desde, hasta, 1.0, lado, (1.0, 2.1)))
        return np.clip((r - corte + (brocha - 0.5) * 0.10) * 22, 0, 1)
    interior = pintar((0.47, 0.39, 0.27), [(brochazo(4, 16, 0.56), (0.28, 0.20, 0.13)), (brochazo(5, 18, 0.72), (0.27, 0.27, 0.17)),
                                           (brochazo(8, 34, 0.9), (0.55, 0.48, 0.36))])
    trama = 0.92 + parejo(ruido(azar, 90, 480, 0.1, lado)) * 0.08
    mugre = 0.86 + parejo(ruido(azar, 2, 60, 1.2, lado)) * 0.14
    raspon = np.clip((parejo(ruido(azar, 14, 300, 0.75, lado, (0.35, 1.0))) - 0.985) * 90, 0, 1)
    hojas = []
    for hoja, oxido in ((litoral, (0.72, 0.73, 0.70)), (interior, (0.42, 0.23, 0.14))):
        hoja = hoja * (trama * mugre)[..., None]
        hoja += (np.array(oxido) - hoja) * raspon[..., None] * 0.8
        hoja[:, :80] = 1.0
        hojas.append(hoja)
    # La v de la textura sube y las filas bajan: la primera mitad de la v va al final.
    todo = np.vstack((hojas[1], hojas[0]))
    guardar("camuflaje", todo[..., 0], todo[..., 1], todo[..., 2])
    # R, si es lámina: se despinta y se oxida; G, qué tan áspero; B, qué tan metálico.
    alto = 64
    lamina_, aspero, metal = np.ones((alto, alto)), np.full((alto, alto), 0.82), np.zeros((alto, alto))
    blando = slice(int((1 - 0.42) * alto), int((1 - 0.28) * alto))
    lamina_[blando, :5], aspero[blando, :5] = 0.0, 0.93
    for desde, hasta, a, me in ((0.08, 0.24, 0.36, 0.65), (0.76, 0.94, 0.12, 0.35)):
        filas = slice(int((1 - hasta) * alto), int((1 - desde) * alto))
        aspero[filas, :5], metal[filas, :5] = a, me
    guardar("superficie", lamina_, aspero, metal)


def humo():
    """Cuatro bocanadas distintas en una hoja de 2 x 2: RGB es la luz y A, lo espeso."""
    azar = np.random.default_rng(21)
    lado = 256
    yy, xx = np.mgrid[-1:1:lado * 1j, -1:1:lado * 1j]
    hoja = np.zeros((lado * 2, lado * 2, 2))
    for k in range(4):
        bulto = np.zeros((lado, lado))
        for _ in range(110):
            # Muchas bolas encimadas dan la forma de coliflor de una explosión.
            a, d = azar.random() * 2 * np.pi, azar.random() ** 0.6 * 0.56
            r = azar.uniform(0.09, 0.3) * (1.15 - d * 0.75)
            h = 1 - ((xx - d * np.cos(a)) ** 2 + (yy - d * np.sin(a)) ** 2) / r ** 2
            bulto = np.maximum(bulto, np.sqrt(np.clip(h, 0, 1)) * r + (h > 0) * (0.62 - d) * 0.5)
        bulto += ruido(azar, 4, 40, 1.2, lado) * 0.014 * (bulto > 0)
        for _ in range(3):
            # Suaviza los cortes entre bolas.
            bulto = (bulto * 4 + sum(np.roll(bulto, p, e) for p in (-1, 1) for e in (0, 1))) / 8
        dy, dx = np.gradient(bulto)
        claro = np.clip(0.5 + (dy * 0.85 - dx * 0.5) * 9 + (bulto - 0.3) * 0.35, 0.06, 1)
        borde = np.clip((1 - np.hypot(xx, yy)) * 6, 0, 1)
        denso = np.clip(bulto * 2.6 - 0.12, 0, 1) * borde * (0.82 + 0.18 * parejo(ruido(azar, 4, 40, 1.0, lado)))
        y, x = k // 2 * lado, k % 2 * lado
        hoja[y:y + lado, x:x + lado] = np.dstack((claro, denso))
    guardar("humo", hoja[..., 0], hoja[..., 0], hoja[..., 0], hoja[..., 1])


def crater():
    """Cuatro hoyos de bomba. R y G, hacia dónde mira el suelo ahí; B, de quemado a tierra floja; A, cuánto tapa."""
    azar = np.random.default_rng(31)
    lado = 256
    hoja = np.zeros((lado * 2, lado * 2, 4))
    yy, xx = np.mgrid[-1:1:lado * 1j, -1:1:lado * 1j]
    for k in range(4):
        # Ninguno es redondo ni cae al centro.
        u, v = xx * azar.uniform(0.92, 1.12) + azar.uniform(-0.05, 0.05), yy * azar.uniform(0.92, 1.12) + azar.uniform(-0.05, 0.05)
        r, a = np.hypot(u, v), np.arctan2(v, u)
        borde = 0.40 + 0.05 * sum(np.cos(a * n + azar.random() * 6.3) / n for n in (2, 3, 5, 7)) + ruido(azar, 4, 24, 0.9, lado) * 0.012
        # El hoyo, el bordo de tierra levantada y lo que cayó alrededor, en terrones.
        hondo = -np.clip(1 - (r / borde) ** 2, 0, 1) * 0.34
        bordo = np.exp(-((r - borde * 1.08) / 0.085) ** 2) * (0.10 + 0.035 * ruido(azar, 3, 14, 0.8, lado))
        terrones = piedras_sueltas(azar, lado, 170, borde)
        altura = hondo + bordo + terrones * 0.055 + ruido(azar, 14, 90, 0.8, lado) * 0.0055
        dx = (np.roll(altura, -1, 1) - np.roll(altura, 1, 1)) * lado / 4
        dz = (np.roll(altura, -1, 0) - np.roll(altura, 1, 0)) * lado / 4
        largo = np.sqrt(dx ** 2 + dz ** 2 + 1)
        # Los rayos: lo que salió volando deja líneas de tierra y de tizne.
        rayos = parejo(sum(np.cos(a * n + azar.random() * 6.3) / n ** 0.4 for n in (5, 9, 14, 23, 37)) + ruido(azar, 5, 40, 0.8, lado) * 0.5)
        lejos = np.clip((0.97 - r - (1 - rayos) * 0.42) / 0.34, 0, 1)
        tapa = np.maximum(np.clip((borde * 1.22 - r) / 0.10, 0, 1), lejos * 0.72 * np.clip((1 - r) * 6, 0, 1))
        tapa = np.maximum(tapa, np.clip(terrones * 3, 0, 1) * np.clip((0.96 - r) * 9, 0, 1))
        tono = np.clip((r / borde - 0.35) * 0.62, 0, 1) * (0.72 + 0.28 * parejo(ruido(azar, 6, 50, 0.9, lado))) + terrones * 0.35
        y, x = k // 2 * lado, k % 2 * lado
        hoja[y:y + lado, x:x + lado] = np.dstack((0.5 - dx / largo / 2, 0.5 + dz / largo / 2, tono, tapa))
    guardar("crater", *(hoja[..., n] for n in range(4)))


def piedras_sueltas(azar, lado, cuantas, borde):
    """Bolas de tierra aventadas: muchas junto al bordo y cada vez menos."""
    yy, xx = np.mgrid[-1:1:lado * 1j, -1:1:lado * 1j]
    altura = np.zeros((lado, lado))
    cerca = float(np.mean(borde))
    for _ in range(cuantas):
        a, r = azar.uniform(0, 2 * np.pi), cerca * 0.95 + azar.exponential(0.16)
        radio = azar.uniform(0.010, 0.034)
        if r < 0.92:
            bola = 1 - ((xx - np.cos(a) * r) ** 2 + (yy - np.sin(a) * r) ** 2) / radio ** 2
            altura = np.maximum(altura, np.sqrt(np.clip(bola, 0, 1)) * radio * 28)
    return np.clip(altura, 0, 1)


def crear():
    suelo()
    desgaste()
    lamina()
    camuflaje()
    humo()
    crater()
