"""Hace lo que se oye de una guerra que no para: cañones y ráfagas a lo lejos, lluvia y metal que
rechina. Todo se calcula aquí: es nuestro.

    python herramientas/sonido/guerra.py
"""
import os
import subprocess

import numpy as np

HZ = 44100
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "arte", "sonido")
azar = np.random.default_rng(30)


def ruido(largo, desde, hasta):
    """Ruido entre dos frecuencias, sin costura al repetirse."""
    espectro = np.fft.rfft(azar.standard_normal(largo))
    f = np.fft.rfftfreq(largo, 1 / HZ)
    espectro *= 1 / (1 + (f / hasta) ** 4) * (1 - 1 / (1 + (f / desde) ** 4))
    onda = np.fft.irfft(espectro, largo)
    return onda / np.abs(onda).max()


def filtrar(onda, desde, hasta):
    largo = len(onda) + HZ // 2
    f = np.fft.rfftfreq(largo, 1 / HZ)
    espectro = np.fft.rfft(onda, largo) / (1 + (f / hasta) ** 4) * (1 - 1 / (1 + (f / desde) ** 4))
    return np.fft.irfft(espectro, largo)[:len(onda)]


def poner(sobre, onda, segundo, fuerza=1.0):
    donde = int(segundo * HZ)
    cabe = min(len(onda), len(sobre) - donde)
    if cabe > 0:
        sobre[donde:donde + cabe] += onda[:cabe] * fuerza


def escribir(nombre, onda, continuo=False, pico=0.85, aprieta=1.4):
    onda = onda - onda.mean()
    onda = np.tanh(onda / np.abs(onda).max() * aprieta)
    onda *= pico / np.abs(onda).max()
    if not continuo:
        sale = int(0.25 * HZ)
        onda[-sale:] *= np.linspace(1, 0, sale)
    formato = ["-c:a", "libvorbis", "-q:a", "5"] if continuo else ["-c:a", "pcm_s16le"]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(HZ), "-ac", "1", "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", *formato,
                    os.path.join(SALIDA, nombre + (".ogg" if continuo else ".wav"))], input=onda.astype(np.float32).tobytes(), check=True)
    print("%s: %.2f s" % (nombre, len(onda) / HZ))


def golpe():
    """Un cañonazo a kilómetros: llega sin agudos y se queda rodando."""
    t = np.arange(int(4.2 * HZ)) / HZ
    baja = 56 + 70 * np.exp(-t * 7)
    cuerpo = np.sin(2 * np.pi * np.cumsum(baja) / HZ) * np.exp(-t * 3.4)
    cola = ruido(len(t), 80, 260) * np.exp(-t * 1.25) * (0.7 + 0.3 * np.sin(2 * np.pi * azar.uniform(1.6, 3.1) * t + azar.uniform(0, 6)))
    pega = ruido(len(t), 120, 480) * np.exp(-t * 9)
    return (0.6 * cuerpo + 1.3 * cola + 0.9 * pega) * np.minimum(t * 60, 1)


for i, cuantos in enumerate((1, 3, 2, 5)):
    onda = np.zeros(int((4.6 + cuantos * 0.7) * HZ))
    cuando = 0.05
    for _ in range(cuantos):
        poner(onda, golpe(), cuando, azar.uniform(0.55, 1.0))
        cuando += azar.uniform(0.28, 0.95)
    escribir("retumbo_%d" % (i + 1), filtrar(onda, 40, 620))

for i, tiros in enumerate(((7,), (4, 5), (13,))):
    onda = np.zeros(int(3.6 * HZ))
    cuando = 0.05
    for rafaga in tiros:
        paso = 1 / azar.uniform(8.5, 10.5)
        for _ in range(rafaga):
            t = np.arange(int(0.16 * HZ)) / HZ
            tiro = (ruido(len(t), 260, 1500) * np.exp(-t * 42) + 0.7 * ruido(len(t), 90, 260) * np.exp(-t * 22))
            poner(onda, tiro, cuando + azar.uniform(-0.006, 0.006), azar.uniform(0.75, 1.0))
            cuando += paso
        cuando += azar.uniform(0.35, 0.6)
    # Rebota en las casas y se va perdiendo.
    lejos = onda.copy()
    for tarda, queda in ((0.13, 0.5), (0.29, 0.36), (0.47, 0.25), (0.74, 0.16), (1.1, 0.09)):
        poner(lejos, filtrar(onda, 120, 900), tarda, queda)
    escribir("rafaga_lejos_%d" % (i + 1), filtrar(lejos, 110, 1300))

# Lámina que se dobla: se atora y se suelta muchas veces por segundo, y cada tirón la hace sonar.
for i, (segundos, base) in enumerate(((2.4, 210.0), (1.7, 330.0), (3.0, 150.0))):
    largo = int(segundos * HZ)
    t = np.arange(largo) / HZ
    paso = np.interp(t, np.linspace(0, segundos, 7), azar.uniform(18, 85, 7))
    fase = np.cumsum(paso) / HZ
    tirones = np.zeros(largo)
    donde = np.flatnonzero(np.diff(np.floor(fase)) > 0)
    tirones[donde] = azar.uniform(0.4, 1.0, len(donde))
    onda = np.zeros(largo)
    for vez, queda, fuerza in ((1.0, 26, 1.0), (2.41, 34, 0.7), (3.87, 45, 0.5), (5.93, 60, 0.34), (8.2, 80, 0.2)):
        s = np.arange(int(0.25 * HZ)) / HZ
        campana = np.sin(2 * np.pi * base * vez * azar.uniform(0.98, 1.02) * s) * np.exp(-s * queda)
        onda += fuerza * np.convolve(tirones, campana)[:largo]
    vaiven = np.interp(t, np.linspace(0, segundos, 6), np.concatenate(([0], azar.uniform(0.35, 1.0, 4), [0])))
    escribir("crujido_%d" % (i + 1), filtrar(onda * vaiven, 120, 3200), aprieta=1.1)

# Lluvia: el parejo de miles de gotas y, encima, las que pegan cerca.
largo = 8 * HZ
onda = 0.55 * ruido(largo, 900, 7500) + 0.35 * ruido(largo, 250, 1400)
for _ in range(1500):
    s = np.arange(int(0.02 * HZ)) / HZ
    gota = np.sin(2 * np.pi * azar.uniform(1400, 5200) * s) * np.exp(-s * azar.uniform(260, 700)) * azar.uniform(0.05, 0.5) ** 1.6
    donde = (azar.integers(largo) + np.arange(len(s))) % largo
    onda[donde] += gota
escribir("lluvia_1", onda, continuo=True, pico=0.7, aprieta=1.0)
