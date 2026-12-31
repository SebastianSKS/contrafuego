"""Hace los cohetes de una batería y el misil de un portamisiles: el golpe al encender, el
rugido del motor y cómo se aleja. Todo se calcula aquí: es nuestro.

    python herramientas/sonido/cohetes.py
"""
import os
import subprocess

import numpy as np

HZ = 44100
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "arte", "sonido")
azar = np.random.default_rng(33)


def filtrar(onda, desde, hasta):
    largo = len(onda) + HZ // 4
    f = np.fft.rfftfreq(largo, 1 / HZ)
    espectro = np.fft.rfft(onda, largo) / (1 + (f / hasta) ** 4) * (1 - 1 / (1 + (f / desde) ** 4))
    return np.fft.irfft(espectro, largo)[:len(onda)]


def se_aleja(largo, de, a, tarda):
    """Soplido que va perdiendo los agudos: capas de ruido que se apagan una tras otra."""
    t = np.arange(largo) / HZ
    onda = np.zeros(largo)
    corte = a + (de - a) * np.exp(-t / tarda)
    bandas = np.geomspace(90, de, 9)
    ruido = azar.standard_normal(largo)
    for baja, alta in zip(bandas[:-1], bandas[1:]):
        onda += filtrar(ruido, baja, alta) * 1 / (1 + (baja / corte) ** 5)
    return onda / np.abs(onda).max()


def escribir(nombre, onda, pico=0.86, aprieta=1.5):
    onda = onda - onda.mean()
    onda = np.tanh(onda / np.abs(onda).max() * aprieta)
    onda *= pico / np.abs(onda).max()
    sale = int(0.2 * HZ)
    onda[-sale:] *= np.linspace(1, 0, sale)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(HZ), "-ac", "1", "-i", "-", "-map_metadata", "-1",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "pcm_s16le", os.path.join(SALIDA, nombre + ".wav")],
                   input=onda.astype(np.float32).tobytes(), check=True)
    print("%s: %.2f s" % (nombre, len(onda) / HZ))


def cohete(segundos, agudo, grave, tarda, golpe, chillido):
    largo = int(segundos * HZ)
    t = np.arange(largo) / HZ
    enciende = np.sin(2 * np.pi * np.cumsum(48 + 85 * np.exp(-t * 26)) / HZ) * np.exp(-t * 13)
    truena = filtrar(azar.standard_normal(largo), 180, 2600) * np.exp(-t * 30)
    truena /= np.abs(truena).max()
    motor = se_aleja(largo, agudo, grave, tarda) * np.minimum(t * 45, 1) * np.exp(-t / (segundos * 0.42))
    # El motor no quema parejo: tiembla.
    motor *= 1 + 0.3 * filtrar(azar.standard_normal(largo), 14, 60) / 0.05 * 0.06
    # Lo que chilla al pasar el aire por las aletas, cada vez más grave.
    silba = np.sin(2 * np.pi * np.cumsum(chillido * (0.55 + 0.45 * np.exp(-t * 1.6)) * (1 + 0.01 * np.sin(2 * np.pi * 31 * t))) / HZ) * np.exp(-t * 2.6) * np.minimum(t * 12, 1)
    return golpe * enciende + 0.6 * golpe * truena + 0.95 * motor + 0.1 * silba


for i, (agudo, chillido) in enumerate(((5200, 1150), (4400, 980), (6000, 1300), (4800, 1060))):
    escribir("salva_%d" % (i + 1), cohete(azar.uniform(1.5, 1.8), agudo, 420, 0.34, 0.8, chillido))
for i, agudo in enumerate((5600, 4900)):
    escribir("misil_%d" % (i + 1), cohete(2.2, agudo, 300, 0.55, 1.25, 720))
