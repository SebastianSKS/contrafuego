"""Recorta y mezcla los sonidos del juego a partir de grabaciones CC0.

    python herramientas/sonido/preparar.py <carpeta con los paquetes>

La carpeta trae cada paquete de CREDITOS.md, ya descomprimido, en una subcarpeta con
el nombre que tiene en su enlace. Escribe arte/sonido/<nombre>_<n>.wav, o .ogg si suena sin parar. Lo que se
calcula aquí (tonos, ruido, eco) es nuestro. Con las mismas fuentes sale lo mismo.
Los cortos van en .wav: empezar un .ogg cuesta tiempo, y hay muchos disparos por segundo.
"""
import glob
import os
import subprocess
import sys

import numpy as np

HZ = 44100
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "arte", "sonido")
ORIGEN = sys.argv[1]
azar = np.random.default_rng(8)


# --- Leer y escribir ---

def leer(patron):
    hallados = sorted(glob.glob(os.path.join(ORIGEN, patron), recursive=True))
    if len(hallados) != 1:
        raise SystemExit("Se esperaba un archivo con %s y hay %d" % (patron, len(hallados)))
    crudo = subprocess.run(["ffmpeg", "-v", "error", "-i", hallados[0], "-ac", "1", "-ar", str(HZ), "-f", "f32le", "-"],
                           capture_output=True, check=True).stdout
    return np.frombuffer(crudo, np.float32).astype(float)


def escribir(nombre, onda, pico=0.89, sin_parar=True):
    onda = onda - onda.mean()
    onda = onda * (pico / np.abs(onda).max())
    ruta = os.path.join(SALIDA, nombre + (".ogg" if sin_parar else ".wav"))
    formato = ["-c:a", "libvorbis", "-q:a", "5"] if sin_parar else ["-c:a", "pcm_s16le"]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(HZ), "-ac", "1", "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
                    *formato, ruta], input=onda.astype(np.float32).tobytes(), check=True)
    print("%-26s %.2f s" % (nombre, len(onda) / HZ))


def variantes(nombre, ondas, pico=0.89):
    for i, onda in enumerate(ondas):
        escribir("%s_%d" % (nombre, i + 1), onda, pico, sin_parar=False)


# --- Herramientas ---

def n(segundos):
    return int(segundos * HZ)


def tono(onda, veces):
    """Más de 1, más agudo y corto."""
    return np.interp(np.arange(0, len(onda) - 1, veces), np.arange(len(onda)), onda)


def filtro(onda, desde=0.0, hasta=22050.0):
    """Deja las frecuencias entre esas dos, con orillas suaves."""
    espectro = np.fft.rfft(onda, len(onda) + 2048)
    f = np.fft.rfftfreq(len(onda) + 2048, 1 / HZ)
    paso = 1 / (1 + (f / hasta) ** 6)
    if desde:
        paso *= 1 - 1 / (1 + (f / desde) ** 6)
    return np.fft.irfft(espectro * paso)[:len(onda)]


def apagar(onda, cola=0.3):
    """Sin chasquido al empezar y con un final que se desvanece."""
    onda = onda.copy()
    entra, sale = 40, min(int(len(onda) * 0.9), n(cola))
    onda[:entra] *= np.linspace(0, 1, entra)
    onda[-sale:] *= np.linspace(1, 0, sale) ** 2
    return onda


def corte(onda, desde, largo, cola=0.3):
    return apagar(onda[n(desde):n(desde + largo)], cola)


def cuerpo(onda, cuanto=4.0):
    """Aplasta el chasquido para que se oiga lo que viene detrás de él."""
    return np.tanh(onda / np.abs(onda).max() * cuanto)


def golpes(onda, separacion=1.2):
    """Cuándo empieza cada golpe fuerte que viene después de un rato de calma."""
    energia = np.sqrt(np.convolve(onda ** 2, np.ones(220) / 220, "same"))[::220]
    lugares, ultimo = [], -9.0
    for i in np.nonzero(energia > 0.25 * energia.max())[0]:
        t = i * 220 / HZ
        if t - ultimo > separacion:
            lugares.append(max(t - 0.006, 0.0))
        ultimo = t
    return lugares


def tiros(patron, largo, veces=1.0):
    onda = leer("the-free-firearm-sound-library/**/" + patron)
    return [tono(apagar(cuerpo(corte(onda, t, largo * veces, 0.01)), largo * veces * 0.6), veces) for t in golpes(onda) if n(t + largo * veces) < len(onda)]


def mezcla(*partes):
    """Cada parte es (onda, volumen, segundo en que entra). Primero las iguala."""
    total = np.zeros(max(len(o) + n(t) for o, _, t in partes))
    for onda, volumen, t in partes:
        total[n(t):n(t) + len(onda)] += onda / np.abs(onda).max() * volumen
    return total


def eco(onda, segundos, parte, brillo=2500):
    """La calle devuelve el sonido: ruido que se apaga, más sordo que el golpe."""
    largo = n(segundos)
    cola = filtro(azar.standard_normal(largo), 80, brillo) * np.exp(-5.5 * np.linspace(0, 1, largo))
    cola[:n(0.03)] *= np.linspace(0, 1, n(0.03))
    total = len(onda) + largo
    vuelta = np.fft.irfft(np.fft.rfft(onda, total) * np.fft.rfft(cola, total), total)
    seco = np.concatenate([onda, np.zeros(largo)])
    return apagar(seco / np.abs(onda).max() + vuelta / np.abs(vuelta).max() * parte, segundos * 0.5)


def retumbo(segundos, desde, hasta):
    """El golpe en el pecho: un tono muy grave que baja."""
    t = np.linspace(0, 1, n(segundos))
    fase = np.cumsum(hasta + (desde - hasta) * np.exp(-6 * t)) / HZ
    return np.sin(2 * np.pi * fase) * np.exp(-5 * t)


def pitido(segundos, hz, armonico=0.25):
    t = np.arange(n(segundos)) / HZ
    onda = np.sin(2 * np.pi * hz * t) + armonico * np.sin(4 * np.pi * hz * t)
    orilla = np.minimum(1, np.minimum(t, segundos - t) / 0.012)
    return onda * orilla


def notas(*partes):
    """Una tonadita de radio: (hz, segundos)."""
    total = [np.concatenate([pitido(s, hz), np.zeros(n(0.03))]) for hz, s in partes]
    return eco(np.concatenate(total), 0.35, 0.12)


def vuelta(onda, cruce=0.25):
    """Que el final empalme con el principio."""
    c = n(cruce)
    sube = np.sqrt(np.linspace(0, 1, c))
    resultado = onda[:-c].copy()
    resultado[:c] = resultado[:c] * sube + onda[-c:] * sube[::-1]
    return resultado


def parejo(onda, ventana=0.35):
    """Quita los altibajos lentos de volumen, para que un motor no jadee."""
    v = n(ventana)
    nivel = np.sqrt(np.convolve(onda ** 2, np.ones(v) / v, "same"))
    return onda / np.maximum(nivel, nivel.max() * 0.15)


R = "75-cc0-breaking-falling-hit-sfx/bfh1_%s.ogg"
P = "25-cc0-bang-firework-sfx/%s.ogg"
C1 = "100-cc0-sfx/%s.ogg"
C2 = "100-cc0-sfx-2/sfx100v2_%s.ogg"


# --- Armas ---

def armas():
    variantes("fusil", [eco(x, 0.4, 0.07) for x in tiros("C_28P.wav", 0.45)[:4]])
    variantes("carabina", [eco(x, 0.6, 0.08) for x in tiros("U_19P.wav", 0.6, 1.08)[:3]])
    variantes("ametralladora", [eco(filtro(x, 0, 9000), 0.3, 0.06)
                                for x in tiros("D_24P.wav", 0.35, 0.92)[:2] + tiros("D_32P.wav", 0.35, 0.92)[:2]])
    variantes("ametralladora_pesada", [eco(mezcla((x, 1.0, 0), (retumbo(0.25, 110, 55), 0.5, 0)), 0.45, 0.09)
                                       for x in tiros("M_26P.wav", 0.42, 0.74)[:3]])
    variantes("precision", [eco(x, 2.2, 0.22) for x in tiros("W_24P.wav", 1.2, 0.95)[:2] + tiros("M_21P.wav", 1.2, 0.95)[:1]])
    variantes("pistola", [eco(x, 0.5, 0.06) for x in tiros("X_31P.wav", 0.5)[:2] + tiros("A_42P.wav", 0.5)[:1]])
    grandes = [tono(leer(P % "cannon_02"), 0.8), tono(leer(P % "cannon_04"), 0.7)]
    fondo = tiros("M_26P.wav", 0.8, 0.5)
    variantes("canon", [eco(mezcla((g, 0.8, 0), (fondo[i], 1.0, 0), (retumbo(0.6, 95, 38), 0.9, 0)), 2.0, 0.22)
                        for i, g in enumerate(grandes)])
    variantes("obus", [eco(mezcla((tono(g, 0.75), 0.9, 0), (tono(fondo[i], 0.8), 0.9, 0), (retumbo(0.9, 75, 30), 1.1, 0)), 2.8, 0.3, 1600)
                       for i, g in enumerate(grandes)])
    tubo = np.sin(2 * np.pi * 135 * np.arange(n(0.35)) / HZ) * np.exp(-np.arange(n(0.35)) / n(0.07))
    variantes("mortero", [eco(mezcla((filtro(tono(leer(P % b), 0.8), 0, 1800), 1.0, 0), (tubo, 0.7, 0.004)), 1.0, 0.14)
                          for b in ("bang_03", "bang_08")])
    soplos = []
    for b in ("cannon_05", "bang_05"):
        largo = np.linspace(0, 1, n(1.3))
        soplo = filtro(azar.standard_normal(len(largo)), 350, 3800) * np.minimum(largo / 0.03, 1) * np.exp(-3.2 * largo)
        soplos.append(eco(mezcla((leer(P % b), 1.0, 0), (soplo, 0.75, 0.03), (retumbo(0.4, 100, 45), 0.6, 0)), 1.2, 0.15))
    variantes("cohete", soplos)
    silbidos = []
    for alto in (1750, 1550):
        t = np.linspace(0, 1, n(1.3))
        fase = np.cumsum(alto - (alto - 620) * t ** 1.6) / HZ
        aire = filtro(azar.standard_normal(len(t)), 500, 2200)
        silbidos.append(apagar((np.sin(2 * np.pi * fase) * 0.5 + aire / np.abs(aire).max()) * t ** 2.2, 0.03))
    variantes("silbido", silbidos, 0.7)


# --- Golpes, explosiones y derrumbes ---

def cascajo(cuantos, segundos):
    """Piedras que siguen cayendo, cada vez menos."""
    piedras = [leer(R % p) for p in ("rock_falling_01", "rock_falling_03", "rock_falling_04", "rock_falling_09",
                                     "rock_breaking_01", "rock_breaking_02", "falling_04", "falling_07")]
    partes = []
    for i in range(cuantos):
        cuando = segundos * azar.random() ** 1.6
        partes.append((tono(piedras[i % len(piedras)], azar.uniform(0.6, 1.0)), azar.uniform(0.4, 1.0) * (1.15 - cuando / segundos), cuando))
    return filtro(mezcla(*partes), 60, 5200)


def destrozos():
    trueno = leer("chunky-explosion/*.mp3")
    lejos = leer("muffled-distant-explosion/*.wav")
    metal = leer("mechanical-explosion/*.wav")
    variantes("explosion_chica", [
        eco(mezcla((tono(leer(P % b), v), 1.0, 0), (corte(metal, 0, 0.8), 0.35, 0), (retumbo(0.4, 90, 42), 0.7, 0), (cascajo(5, 0.8), 0.22, 0.12)), 1.3, 0.16)
        for b, v in (("bang_10", 0.9), ("bang_06", 0.8), ("bang_01", 0.75))])
    variantes("explosion", [
        eco(mezcla((corte(tono(trueno, v), 0, 2.2, 1.2), 1.0, 0), (tono(leer(P % b), 0.7), 0.7, 0), (retumbo(0.7, 80, 34), 0.7, 0), (cascajo(9, 1.4), 0.25, 0.2)), 1.8, 0.16)
        for b, v in (("bang_10", 1.05), ("bang_06", 0.95), ("bang_02", 0.85))])
    variantes("explosion_grande", [
        eco(mezcla((corte(tono(trueno, v), 0, 3.0, 1.8), 1.0, 0), (corte(lejos, 0, 3.0, 1.5), 0.8, 0), (tono(leer(P % "bang_10"), 0.55), 0.7, 0), (cascajo(14, 2.2), 0.3, 0.25)), 2.4, 0.2, 1800)
        for v in (0.8, 0.7)])
    variantes("derrumbe", [
        eco(mezcla((corte(tono(trueno, 0.6), 0, 3.6, 2.0), 0.7, 0), (cascajo(34, 3.0), 1.0, 0.1),
                   (filtro(corte(tono(leer(C2 % "thunder_01"), 0.8), 1.0, 3.4, 2.0), 0, 500), 0.8, 0.1)), 1.8, 0.12, 1500)
        for _ in range(2)])
    variantes("rotura", [apagar(mezcla((leer(R % ("rock_breaking_0%d" % i)), 1.0, 0), (cascajo(6, 0.7), 0.6, 0.05), (retumbo(0.25, 90, 50), 0.5, 0)), 0.5)
                         for i in (1, 2, 3)])
    variantes("arbol", [apagar(mezcla((tono(leer(R % ("wood_breaking_0%d" % i)), 0.7), 1.0, 0), (tono(leer(R % f), 0.6), 0.6, 0.35)), 0.4)
                        for i, f in ((3, "wood_falling_01"), (4, "wood_falling_02"))])
    variantes("bala", [filtro(tono(corte(leer(R % ("rock_falling_0%d" % i)), 0, 0.35, 0.25), 0.85), 150, 4200) for i in (2, 5, 6, 8, 9)], 0.7)
    t = np.arange(n(0.35)) / HZ
    rebotes = []
    for i, hz in ((3, 2600), (4, 2100), (5, 3000)):
        zumbido = np.sin(2 * np.pi * np.cumsum(hz * np.exp(-2.4 * t)) / HZ) * np.exp(-11 * t)
        rebotes.append(apagar(mezcla((filtro(leer(R % ("metal_falling_0%d" % i)), 200, 5000), 0.7, 0), (zumbido, 0.45, 0.01)), 0.2))
    variantes("rebote", rebotes, 0.7)
    variantes("caida", [filtro(tono(leer(R % f), 0.55), 60, 900) for f in ("falling_06", "falling_03", "rock_falling_02")], 0.7)
    variantes("chatarra", [eco(mezcla((tono(leer(R % f), 0.7), 1.0, 0), (tono(leer(R % "metal_falling_05"), 0.6), 0.4, 0.3)), 0.6, 0.1)
                           for f in ("metal_falling_01", "metal_falling_02")])


# --- Trabajo, tropa e interfaz ---

def vida():
    variantes("obra", [apagar(leer(C1 % f), 0.2) for f in ("tools_01", "tools_02", "tools_03", "tools_05")]
              + [apagar(leer(R % "wood_hit_01"), 0.1)], 0.7)
    variantes("puerta", [apagar(leer(C1 % f), 0.15) for f in ("door_close_01", "door_close_02")], 0.7)
    paso = leer(C2 % "footstep_01")
    otro = leer(C2 % "footstep_02")
    variantes("recluta", [mezcla((filtro(paso, 0, 3000), 0.8, 0), (filtro(otro, 0, 3000), 0.8, 0.27), (filtro(paso, 0, 3000), 1.0, 0.54), (leer(C1 % "switch_01"), 0.5, 0.66))], 0.7)
    # Orden dada: el "clac" de soltar el botón del radio, con su soplo de estática.
    radios = []
    for hz, largo in ((1150, 0.07), (1050, 0.08), (1230, 0.06)):
        soplo = filtro(azar.standard_normal(n(largo + 0.09)), 700, 3200) * np.exp(-np.linspace(0, 3, n(largo + 0.09)))
        radios.append(apagar(mezcla((leer(C1 % "switch_01"), 0.5, 0), (soplo, 0.35, 0.01), (pitido(largo, hz), 0.35, 0.02)), 0.05))
    variantes("orden", radios, 0.6)
    variantes("eleccion", [apagar(filtro(leer(C1 % "switch_02"), 200, 6000), 0.2), apagar(filtro(leer(C1 % "switch_01"), 200, 6000), 0.1)], 0.5)
    variantes("negado", [notas((330, 0.07), (262, 0.12))], 0.5)
    variantes("listo", [notas((587, 0.08), (880, 0.16))], 0.5)
    variantes("captura", [notas((523, 0.09), (659, 0.09), (784, 0.2))], 0.55)
    variantes("perdido", [notas((523, 0.11), (415, 0.11), (349, 0.24))], 0.55)
    variantes("suministros", [apagar(mezcla((filtro(leer(C2 % "items_01"), 200, 6000), 0.7, 0), (notas((784, 0.06), (1047, 0.12)), 0.5, 0.05)), 0.2)], 0.5)
    sirena = np.concatenate([pitido(0.16, 740), pitido(0.16, 555)] * 3)
    variantes("alarma", [eco(filtro(sirena, 300, 3500), 0.5, 0.15)], 0.7)
    variantes("victoria", [notas((392, 0.16), (523, 0.16), (659, 0.16), (784, 0.6))], 0.7)
    variantes("derrota", [notas((392, 0.25), (370, 0.25), (311, 0.25), (262, 0.8))], 0.7)


# --- Lo que suena sin parar ---

def continuos():
    motor = parejo(leer("engine-sounds2/engine_sound.mp3")[n(5):n(15)])
    otro = parejo(leer("engine-sounds2/engine_sound_1.mp3")[n(5):n(15)])
    escribir("motor_ligero_1", vuelta(filtro(tono(otro, 1.45), 40, 5000)[:n(4)]), 0.7)
    pesado = filtro(tono(motor, 1.05), 35, 4000)[:n(5)]
    escribir("motor_pesado_1", vuelta(pesado), 0.7)
    # La oruga: el mismo motor más grave y el golpeteo parejo de los eslabones.
    largo = n(5)
    eslabon = filtro(tono(leer(R % "metal_hit_01"), 0.6), 150, 2600)[:n(0.12)]
    golpeteo = np.zeros(largo + n(0.5))
    for i in range(int(5 / 0.11)):
        golpeteo[n(i * 0.11):n(i * 0.11) + len(eslabon)] += eslabon * azar.uniform(0.5, 1.0)
    grave = filtro(tono(motor, 0.85), 30, 3000)[:largo]
    escribir("motor_oruga_1", vuelta(grave / np.abs(grave).max() + 0.35 * golpeteo[:largo] / np.abs(golpeteo).max()), 0.75)
    # Cuatro hélices que no van exactamente igual. Vueltas enteras en 4 s: empalma solo.
    t = np.arange(n(4)) / HZ
    dron = sum(np.sin(2 * np.pi * hz * k * t + hz * k) / k ** 1.1 for hz in (182, 187.5, 193.25, 199) for k in range(1, 9))
    escribir("dron_1", filtro(np.tile(dron, 3), 150, 3500)[n(4):n(8)], 0.6)
    fuego = filtro(azar.standard_normal(n(5)), 60, 700)
    fuego = fuego / np.abs(fuego).max() * (0.7 + 0.3 * np.sin(2 * np.pi * np.arange(n(5)) / n(1.25)))
    for cuando in azar.uniform(0, 4.9, 90):
        chispa = azar.standard_normal(n(0.012)) * np.exp(-np.linspace(0, 6, n(0.012)))
        fuego[n(cuando):n(cuando) + len(chispa)] += chispa * azar.uniform(0.1, 0.5)
    escribir("fuego_1", vuelta(filtro(fuego, 50, 6000)), 0.7)
    escribir("viento_1", vuelta(filtro(leer(C2 % "loop_ambient_04"), 60, 2500), 1.0), 0.6)


# --- Granadas de mano: todo calculado ---

def granadas():
    suerte = np.random.default_rng(13)
    lanza, humo = [], []
    for i in range(2):
        # El seguro que salta y el brazo que corta el aire.
        clic = pitido(0.03, 3400 + 500 * i, 0.6) * np.exp(-np.linspace(0, 6, n(0.03)))
        aire = filtro(suerte.standard_normal(n(0.35)), 500, 2600) * np.sin(np.linspace(0, np.pi, n(0.35))) ** 2
        lanza.append(apagar(mezcla((clic, 0.8, 0), (clic[::-1], 0.4, 0.05), (aire, 0.6, 0.1))))
        # Un golpe sordo y el gas que sale a presión.
        gas = filtro(suerte.standard_normal(n(2.6)), 1500, 7500) * np.exp(-np.linspace(0, 3.2, n(2.6)))
        humo.append(apagar(mezcla((retumbo(0.25, 190, 70), 0.9, 0), (gas, 0.55, 0.04)), 0.8))
    variantes("lanza", lanza)
    variantes("humo", humo)


if __name__ == "__main__":
    os.makedirs(SALIDA, exist_ok=True)
    armas()
    destrozos()
    vida()
    continuos()
    granadas()
