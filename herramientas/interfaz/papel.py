"""Pinta lo de los menús: la barda de la portada, el rótulo, los carteles, el papel y sus botones.

Uso, desde la raíz:  python herramientas/interfaz/papel.py
Todo sale de aquí y de arte/anuncios/hoja.png. Deja los archivos en arte/interfaz/.
"""
import json
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

SALIDA = os.path.join("arte", "interfaz")
LETRA = os.path.join("arte", "letra", "SairaSemiCondensed-Bold.ttf")
CAL = (226, 219, 201)
TINTA = (38, 33, 30)
ROJO = (168, 38, 32)
azar = random.Random(1910)


def nubes(tamano, grano, contraste=1.0):
    """Manchas suaves de ese tamaño, de 0 a 255."""
    chica = Image.new("L", (max(tamano[0] // grano, 2), max(tamano[1] // grano, 2)))
    chica.putdata([azar.randrange(256) for _ in range(chica.width * chica.height)])
    grande = chica.resize(tamano, Image.BICUBIC)
    return ImageEnhance.Contrast(grande).enhance(contraste)


def mezcla(*capas):
    suma = capas[0]
    for i, capa in enumerate(capas[1:]):
        suma = Image.blend(suma, capa, 1.0 / (i + 2))
    return suma


def umbral(capa, desde, suave=6):
    return capa.point([min(max((v - desde) * 255 // suave, 0), 255) for v in range(256)])


def tenir(imagen, color, mascara, fuerza):
    imagen.paste(Image.new("RGB", imagen.size, color), (0, 0), mascara.point([round(v * fuerza) for v in range(256)]))


def ladrillos(tamano):
    pared = Image.new("RGB", tamano, (122, 108, 92))
    lapiz = ImageDraw.Draw(pared)
    ancho, alto = 92, 32
    for fila in range(tamano[1] // alto + 1):
        for k in range(-1, tamano[0] // ancho + 1):
            x = k * ancho + (fila % 2) * ancho // 2
            t = azar.randrange(-16, 17)
            lapiz.rectangle((x + 3, fila * alto + 3, x + ancho - 3, fila * alto + alto - 3), fill=(138 + t, 74 + t // 2, 54 + t // 2))
    pared = ImageChops.multiply(pared, Image.merge("RGB", [nubes(tamano, 5).point(lambda v: 185 + v * 70 // 255)] * 3))
    return pared.filter(ImageFilter.GaussianBlur(0.7))


def limpio(x, y):
    """Donde van pintadas las opciones y el crédito, la cal aguantó."""
    return max(0, min(200, (x - 40) * 2, (740 - x) * 2, (y - 200) * 2, (960 - y) * 2), min(200, (x - 40) * 2, (1130 - x) * 2, (y - 1050) * 4))


def barda():
    tamano = (1920, 1200)
    cal = Image.new("RGB", tamano, CAL)
    tenir(cal, (176, 164, 140), nubes(tamano, 160, 1.4), 0.42)
    tenir(cal, (244, 240, 228), nubes(tamano, 60, 1.6), 0.4)
    tenir(cal, (150, 138, 118), nubes(tamano, 3), 0.13)
    # Las juntas se adivinan debajo de la cal.
    pared = ladrillos(tamano)
    cal = Image.blend(cal, ImageChops.multiply(cal, pared.convert("L").filter(ImageFilter.FIND_EDGES).point(lambda v: 255 - min(v, 90)).convert("RGB")), 0.4)
    # Se cae más por la orilla y por abajo.
    orilla, sana = Image.new("L", tamano, 0), Image.new("L", tamano, 0)
    datos, entera = orilla.load(), sana.load()
    for y in range(tamano[1]):
        for x in range(tamano[0]):
            datos[x, y] = max(0, min(255, 46 + max(0, (y - 860) // 3) + max(0, (x - 1650) // 4) + max(0, (90 - y)) - max(0, min(46, (x - 60) // 3, (1200 - x) // 3, (y - 60) // 2, (960 - y) // 2))))
            entera[x, y] = limpio(x, y)
    caida = ImageChops.subtract(ImageChops.add(mezcla(nubes(tamano, 190, 1.5), nubes(tamano, 70, 1.5), nubes(tamano, 24)), orilla.point(lambda v: v // 3)), sana)
    aplanado = Image.new("RGB", tamano, (150, 138, 120))
    tenir(aplanado, (112, 102, 88), nubes(tamano, 8), 0.5)
    todo = cal
    # El filo de lo que se cayó hace sombra.
    todo.paste((92, 82, 68), (3, 4), umbral(caida, 170).crop((0, 0, tamano[0] - 3, tamano[1] - 4)))
    todo.paste(aplanado, (0, 0), umbral(caida, 170))
    todo.paste(ImageEnhance.Brightness(pared).enhance(0.6).crop((0, 0, tamano[0] - 3, tamano[1] - 4)), (3, 4), umbral(caida, 184).crop((0, 0, tamano[0] - 3, tamano[1] - 4)))
    todo.paste(pared, (0, 0), umbral(caida, 185))
    # Balazos, escurridos y mugre.
    for _ in range(26):
        x, y, r = azar.randrange(60, 1880), azar.randrange(60, 1100), azar.randrange(5, 12)
        lapiz = ImageDraw.Draw(todo)
        puntas = [(x + azar.uniform(0.8, 2.1) * r * c, y + azar.uniform(0.8, 2.1) * r * s) for c, s in
                  ((1, 0), (.7, .7), (0, 1), (-.7, .7), (-1, 0), (-.7, -.7), (0, -1), (.7, -.7))]
        lapiz.polygon(puntas, fill=(140, 126, 106))
        lapiz.ellipse((x - r * 0.6, y - r * 0.6, x + r * 0.6, y + r * 0.6), fill=(46, 40, 34))
    escurre = nubes((tamano[0], 4), 14, 2.0).resize(tamano)
    tenir(todo, (120, 106, 84), ImageChops.multiply(umbral(escurre, 186, 60), nubes(tamano, 120, 1.6)), 0.16)
    base = Image.linear_gradient("L").resize(tamano).point(lambda v: max(0, v - 190) * 3)
    tenir(todo, (70, 56, 42), ImageChops.multiply(base, nubes(tamano, 40).point(lambda v: 120 + v // 2)), 0.8)
    todo.save(os.path.join(SALIDA, "barda.webp"), quality=90)


def gastar(capa, desde=196):
    """A la pintura le faltan pedazos."""
    falta = umbral(mezcla(nubes(capa.size, 26, 1.5), nubes(capa.size, 5)), desde, 14)
    alfa = ImageChops.subtract(capa.getchannel("A"), falta)
    capa.putalpha(alfa)
    return capa


def rotulo():
    """El nombre, como lo pintaría un rotulista: letra roja, filo claro y sombra negra de bloque."""
    letra = ImageFont.truetype(LETRA, 232)
    x = 26
    letras = []
    for i, signo in enumerate("CONTRAFUEGO"):
        letras.append((x, 4 + (i * 5 % 4) * 2, signo))
        x += letra.getlength(signo) - 5
    capa = Image.new("RGBA", (round(x) + 40, 330), (0, 0, 0, 0))
    lapiz = ImageDraw.Draw(capa)
    for k in range(17, 0, -1):
        for a, b, signo in letras:
            lapiz.text((a + k, b + k), signo, font=letra, fill=TINTA + (255,), stroke_width=5, stroke_fill=TINTA + (255,))
    for a, b, signo in letras:
        lapiz.text((a, b), signo, font=letra, fill=(236, 190, 84, 255), stroke_width=5, stroke_fill=(236, 190, 84, 255))
    for a, b, signo in letras:
        lapiz.text((a, b), signo, font=letra, fill=ROJO + (255,))
    # Brochazo más claro en la mitad de arriba.
    luz = Image.new("RGBA", capa.size, (0, 0, 0, 0))
    ImageDraw.Draw(luz).rectangle((0, 60, capa.width, 168), fill=(206, 66, 44, 255))
    solo = Image.new("L", capa.size, 0)
    for a, b, signo in letras:
        ImageDraw.Draw(solo).text((a, b), signo, font=letra, fill=255)
    capa.paste(luz, (0, 0), ImageChops.multiply(solo, luz.getchannel("A").filter(ImageFilter.GaussianBlur(7))))
    capa = gastar(capa).crop((0, 40, capa.width, 300))
    capa.save(os.path.join(SALIDA, "rotulo.png"), optimize=True)


def orilla_rota(tamano, margen, brusco=3):
    """Máscara de un papel con la orilla mal cortada."""
    ancho, alto = tamano
    puntos = []
    for x in range(margen, ancho - margen, 7):
        puntos.append((x, margen + azar.uniform(-brusco, brusco) / 2))
    for y in range(margen, alto - margen, 7):
        puntos.append((ancho - margen + azar.uniform(-brusco, brusco) / 2, y))
    for x in range(ancho - margen, margen, -7):
        puntos.append((x, alto - margen + azar.uniform(-brusco, brusco) / 2))
    for y in range(alto - margen, margen, -7):
        puntos.append((margen + azar.uniform(-brusco, brusco) / 2, y))
    mascara = Image.new("L", tamano, 0)
    ImageDraw.Draw(mascara).polygon(puntos, fill=255)
    return mascara.filter(ImageFilter.GaussianBlur(0.6))


def con_sombra(papel, mascara, corrida=5, fuerza=0.5):
    capa = Image.new("RGBA", papel.size, (0, 0, 0, 0))
    sombra = Image.new("L", papel.size, 0)
    sombra.paste(mascara, (corrida // 2, corrida))
    capa.putalpha(sombra.filter(ImageFilter.GaussianBlur(corrida)).point(lambda v: round(v * fuerza)))
    capa.paste(papel, (0, 0), mascara)
    return capa


def hoja(tamano, color, margen=12):
    papel = Image.new("RGB", tamano, color)
    tenir(papel, tuple(max(v - 38, 0) for v in color), nubes(tamano, 34, 1.5), 0.26)
    tenir(papel, tuple(max(v - 60, 0) for v in color), nubes(tamano, 2), 0.13)
    return papel


def papel():
    """Con esto se arma cualquier tamaño: las orillas se quedan y el centro se repite."""
    tamano = (512, 512)
    con_sombra(hoja(tamano, (221, 209, 180)), orilla_rota(tamano, 14), 7, 0.6).save(os.path.join(SALIDA, "papel.png"), optimize=True)
    ficha = (96, 64)
    for nombre, relleno, borde in (("normal", (233, 224, 200), (92, 80, 66)), ("encima", (247, 240, 220), ROJO), ("elegido", (52, 47, 42), (30, 26, 24)),
                                   ("sello", ROJO, (120, 22, 20)), ("sello_encima", (196, 56, 42), (120, 22, 20)), ("apagado", (205, 196, 172), (160, 148, 124)), ("hundido", (206, 195, 166), (120, 106, 86))):
        cara = hoja(ficha, relleno)
        mascara = orilla_rota(ficha, 3, 1.6)
        borde_de = ImageChops.subtract(mascara, mascara.filter(ImageFilter.MinFilter(5 if nombre != "encima" else 7)))
        tenir(cara, borde, borde_de, 0.9)
        cara.putalpha(mascara)
        cara.save(os.path.join(SALIDA, "ficha_%s.png" % nombre), optimize=True)


def brochazo():
    """Lo que se pinta detrás de la opción señalada."""
    tamano = (420, 64)
    mascara = Image.new("L", tamano, 0)
    lapiz = ImageDraw.Draw(mascara)
    for y in range(6, 58, 2):
        desde, hasta = azar.randrange(2, 16), tamano[0] - azar.randrange(4, 46)
        lapiz.line((desde, y, hasta, y + azar.uniform(-1, 1)), fill=255, width=3)
    capa = Image.new("RGBA", tamano, ROJO + (0,))
    capa.putalpha(mascara.filter(ImageFilter.GaussianBlur(0.8)))
    gastar(capa, 214).save(os.path.join(SALIDA, "brochazo.png"), optimize=True)


def pegado(imagen, giro, margen=16):
    """Un cartel de papel pegado con engrudo: arrugas, orilla blanca y una esquina levantada."""
    ancho, alto = imagen.width + margen * 2 + 16, imagen.height + margen * 2 + 16
    papel = hoja((ancho, alto), (228, 220, 200))
    papel.paste(imagen, (margen + 8, margen + 8))
    arruga = mezcla(nubes((ancho, alto), 90, 1.6), nubes((ancho, alto), 30, 1.6)).filter(ImageFilter.EMBOSS).point(lambda v: min(255, max(0, 128 + (v - 128) * 5)))
    papel = Image.blend(papel, ImageChops.overlay(papel, arruga.convert("RGB")), 0.5)
    tenir(papel, (190, 172, 134), nubes((ancho, alto), 50, 1.8), 0.22)
    return con_sombra(papel, orilla_rota((ancho, alto), 8, 5), 6, 0.55).rotate(giro, Image.BICUBIC, expand=True)


def carteles():
    """Lo pegado a la derecha de la barda, debajo del cartel de cada ejército."""
    anuncios = Image.open(os.path.join("arte", "anuncios", "hoja.png")).convert("RGB")
    with open(os.path.join("arte", "anuncios", "hoja.json"), encoding="utf-8") as archivo:
        sitios = json.load(archivo)

    def tomar(nombre, ancho):
        u0, v0, u1, v1 = sitios[nombre]
        parte = anuncios.crop((round(u0 * anuncios.width), round(v0 * anuncios.height), round(u1 * anuncios.width), round(v1 * anuncios.height)))
        return parte.resize((ancho, round(parte.height * ancho / parte.width)), Image.LANCZOS)
    capa = Image.new("RGBA", (980, 560), (0, 0, 0, 0))
    for nombre, ancho, giro, lugar in (("afiche_cero", 250, 3.5, (690, 20)), ("afiche_suspiro", 230, -3, (10, 60)), ("campana_dinosaurio", 560, 1.5, (190, 320)),
                                       ("afiche_tiroteo", 215, -2.5, (450, 10))):
        cartel = pegado(tomar(nombre, ancho), giro, 7)
        capa.alpha_composite(cartel, lugar)
    capa.save(os.path.join(SALIDA, "carteles.webp"), quality=90)


if __name__ == "__main__":
    os.makedirs(SALIDA, exist_ok=True)
    for parte in (barda, rotulo, papel, brochazo, carteles):
        parte()
    print("LISTO", SALIDA)
