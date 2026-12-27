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

    # Litoral: gris de mar, en cuadros.
    litoral = pintar((0.50, 0.57, 0.55), [(cuadros(4, 22, 0.55, 16), (0.36, 0.43, 0.43)), (cuadros(5, 40, 0.78, 8), (0.63, 0.68, 0.64)),
                                          (cuadros(4, 26, 0.84, 16), (0.22, 0.28, 0.31)), (cuadros(12, 60, 0.95, 8), (0.22, 0.28, 0.31))])
    # Interior: ocre de tierra con brochazos dados a mano.
    brocha = parejo(ruido(azar, 30, 200, 0.4, lado, (0.12, 1.0)))

    def brochazo(desde, hasta, corte):
        r = parejo(ruido(azar, desde, hasta, 1.0, lado, (1.0, 2.1)))
        return np.clip((r - corte + (brocha - 0.5) * 0.10) * 22, 0, 1)
    interior = pintar((0.68, 0.56, 0.37), [(brochazo(4, 16, 0.56), (0.40, 0.27, 0.16)), (brochazo(5, 18, 0.72), (0.36, 0.37, 0.22)),
                                           (brochazo(8, 34, 0.9), (0.83, 0.74, 0.55))])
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
    # G, qué tan áspero; B, qué tan metálico.
    alto = 64
    aspero, metal = np.full((alto, alto), 0.82), np.zeros((alto, alto))
    for desde, hasta, a, me in ((0.08, 0.24, 0.36, 0.65), (0.76, 0.94, 0.12, 0.35)):
        filas = slice(int((1 - hasta) * alto), int((1 - desde) * alto))
        aspero[filas, :5], metal[filas, :5] = a, me
    guardar("superficie", np.ones((alto, alto)), aspero, metal)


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
    """Tierra quemada y levantada. El centro es el hoyo; A dice cuánto tapa el suelo."""
    azar = np.random.default_rng(31)
    lado = 256
    yy, xx = np.mgrid[-1:1:lado * 1j, -1:1:lado * 1j]
    r, a = np.hypot(xx, yy), np.arctan2(yy, xx)
    rayos = sum(np.cos(a * k + azar.random() * 6.3) / k ** 0.5 for k in (3, 5, 8, 13, 21, 34)) * 0.09
    r2 = r + rayos * np.clip(r * 1.6 - 0.35, 0, 1) + ruido(azar, 6, 60, 0.9, lado) * 0.035
    altura = np.exp(-((r2 - 0.4) / 0.09) ** 2) * 14 - np.clip(0.4 - r2, 0, 1) * 45 + ruido(azar, 10, 90, 0.7, lado) * 0.9
    tono = luz(altura, 0.35) * (0.3 + 0.55 * np.clip(r2 * 1.7 - 0.2, 0, 1))
    tapa = np.clip((0.98 - r2) * 1.5, 0, 0.85) * np.clip((1 - r) * 8, 0, 1)
    guardar("crater", tono * 1.0, tono * 0.86, tono * 0.7, tapa)


def crear():
    suelo()
    desgaste()
    camuflaje()
    humo()
    crater()
