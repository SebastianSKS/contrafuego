"""Hace la radio: alguien que llama con prisa y alguien que contesta. No se entiende lo que
dicen, solo cómo lo dicen; el texto va en pantalla. Todo se calcula aquí: es nuestro.

    python herramientas/sonido/radio.py
"""
import os
import subprocess

import numpy as np

HZ = 44100
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "arte", "sonido")
azar = np.random.default_rng(32)
# Las tres primeras resonancias de a, e, i, o, u: con ellas el oído reconoce que es una voz.
VOCALES = ((760, 1300, 2500), (480, 1900, 2550), (310, 2250, 2950), (500, 900, 2450), (340, 760, 2300))


def filtrar(onda, desde, hasta):
    largo = len(onda) + HZ // 4
    f = np.fft.rfftfreq(largo, 1 / HZ)
    espectro = np.fft.rfft(onda, largo) / (1 + (f / hasta) ** 6) * (1 - 1 / (1 + (f / desde) ** 6))
    return np.fft.irfft(espectro, largo)[:len(onda)]


def voz(silabas, tono, prisa, sube):
    """Una frase de tantas sílabas. "prisa" son sílabas por segundo; "sube", cuánto cambia el tono."""
    dura = azar.uniform(0.75, 1.3, silabas) / prisa
    # Se junta por palabras: entre una y otra hay un respiro.
    for i in range(2, silabas - 1, 3):
        dura[i] *= 1.5
    cortes = np.concatenate(([0], np.cumsum(dura)))
    t = np.arange(int(cortes[-1] * HZ)) / HZ
    cual = azar.integers(0, len(VOCALES), silabas)
    en_medio = (cortes[:-1] + cortes[1:]) / 2
    alto = tono * (1 + sube * np.interp(t, en_medio, azar.uniform(-1, 1, silabas))) * np.interp(t, (0, t[-1]), (1.06, 0.88))
    alto *= 1 + 0.012 * np.sin(2 * np.pi * 5.6 * t)
    fase = 2 * np.pi * np.cumsum(alto) / HZ
    formantes = [np.interp(t, en_medio, [VOCALES[c][i] for c in cual]) for i in range(3)]
    onda = np.zeros(len(t))
    for k in range(1, int(3600 / tono) + 1):
        f = k * alto
        peso = sum(g / (1 + ((f - F) / b) ** 2) for F, b, g in zip(formantes, (90, 130, 190), (1.0, 0.62, 0.34)))
        onda += np.sin(k * fase) * peso / k ** 0.35
    fuerza = np.zeros(len(t))
    for i in range(silabas):
        dentro = (t >= cortes[i]) & (t < cortes[i + 1])
        x = (t[dentro] - cortes[i]) / dura[i]
        fuerza[dentro] = np.sin(np.pi * np.clip(x * 1.08, 0, 1)) ** 0.55 * azar.uniform(0.65, 1.0)
    onda = onda / np.abs(onda).max() * fuerza
    # Las consonantes: soplidos cortos al empezar cada sílaba.
    for i in range(silabas):
        largo = int(azar.uniform(0.02, 0.05) * HZ)
        donde = int(cortes[i] * HZ)
        soplo = filtrar(azar.standard_normal(largo), 1400, 5200) * np.hanning(largo)
        cabe = min(largo, len(onda) - donde)
        onda[donde:donde + cabe] += soplo[:cabe] * 0.22 * azar.uniform(0.4, 1.0)
    return onda


def soplido(segundos, cae):
    t = np.arange(int(segundos * HZ)) / HZ
    return filtrar(azar.standard_normal(len(t)), 500, 4200) * np.exp(-t * cae)


def transmitir(habla):
    """Entre que aprieta el botón y lo suelta: el golpe del botón, estática y la voz sin graves."""
    antes, despues = int(0.09 * HZ), int(0.2 * HZ)
    onda = np.zeros(antes + len(habla) + despues)
    onda[antes:antes + len(habla)] = habla
    # El aparato la recorta: por eso se oye rasposa.
    onda = np.tanh(filtrar(onda, 420, 2700) * 7.0)
    onda += 0.1 * filtrar(azar.standard_normal(len(onda)), 600, 3600) / 0.4
    onda[:int(0.045 * HZ)] += 1.1 * soplido(0.045, 60)[:int(0.045 * HZ)]
    cola = soplido(0.15, 16)
    onda[antes + len(habla):antes + len(habla) + len(cola)] = 1.0 * cola
    onda[antes + len(habla) + len(cola):] = 0.0
    return filtrar(onda, 380, 3300)


def escribir(nombre, onda, pico=0.8):
    onda = onda - onda.mean()
    onda *= pico / np.abs(onda).max()
    sale = int(0.02 * HZ)
    onda[-sale:] *= np.linspace(1, 0, sale)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(HZ), "-ac", "1", "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "pcm_s16le",
                    os.path.join(SALIDA, nombre + ".wav")], input=onda.astype(np.float32).tobytes(), check=True)
    print("%s: %.2f s" % (nombre, len(onda) / HZ))


for i, (silabas, tono) in enumerate(((8, 172), (6, 205), (9, 158), (7, 186))):
    escribir("radio_pide_%d" % (i + 1), transmitir(voz(silabas, tono, 7.4, 0.16)))
for i, (silabas, tono) in enumerate(((5, 112), (7, 104), (4, 128), (6, 118))):
    escribir("radio_contesta_%d" % (i + 1), transmitir(voz(silabas, tono, 5.6, 0.08)), pico=0.72)
