"""Hace el ruido del avión y del helicóptero. Todo se calcula aquí: es nuestro.

    python herramientas/sonido/aire.py

Suenan sin parar: el final embona con el principio porque el ruido se filtra en círculo.
"""
import os
import subprocess

import numpy as np

HZ = 44100
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "arte", "sonido")
azar = np.random.default_rng(10)


def ruido(largo, desde, hasta):
    """Ruido entre dos frecuencias, sin costura al repetirse."""
    espectro = np.fft.rfft(azar.standard_normal(largo))
    f = np.fft.rfftfreq(largo, 1 / HZ)
    espectro *= 1 / (1 + (f / hasta) ** 4) * (1 - 1 / (1 + (f / desde) ** 4))
    onda = np.fft.irfft(espectro, largo)
    return onda / np.abs(onda).max()


def tono(largo, hercios):
    """La frecuencia se ajusta para que quepan vueltas enteras."""
    vueltas = round(hercios * largo / HZ)
    return np.sin(2 * np.pi * vueltas * np.arange(largo) / largo)


def escribir(nombre, onda):
    onda = np.tanh(onda / np.abs(onda).max() * 1.4)
    onda *= 0.85 / np.abs(onda).max()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(HZ), "-ac", "1", "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "5",
                    os.path.join(SALIDA, nombre + "_1.ogg")], input=onda.astype(np.float32).tobytes(), check=True)
    print("%s: %.2f s" % (nombre, len(onda) / HZ))


# Turbina: soplido grave, soplido agudo y un silbido apenas.
largo = 4 * HZ
escribir("avion", ruido(largo, 60, 320) + 0.45 * ruido(largo, 700, 3200) + 0.05 * tono(largo, 2350) + 0.04 * tono(largo, 3120))

# Rotor: 13 golpes por segundo de aire grave sobre la turbina.
largo = 2 * HZ
fase = (np.arange(largo) * 26 / largo) % 1.0
golpe = np.exp(-fase * 7.0) * np.minimum(fase * 30.0, 1.0)
fuerza = np.repeat(azar.uniform(0.85, 1.0, 26), int(np.ceil(largo / 26)))[:largo]
escribir("helicoptero", 1.5 * golpe * fuerza * ruido(largo, 40, 420) + 0.3 * golpe * ruido(largo, 500, 1800)
         + 0.12 * ruido(largo, 900, 4000) + 0.05 * tono(largo, 1480))
