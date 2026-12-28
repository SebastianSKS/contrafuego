"""Pinta lo de los menús: el nombre del juego, el papel de los partes y sus botones.

Uso, desde la raíz:  python herramientas/interfaz/papel.py
Todo sale de aquí: no usa imágenes de nadie. Deja los archivos en arte/interfaz/.
"""
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

SALIDA = os.path.join("arte", "interfaz")
LETRA = os.path.join("arte", "letra", "SairaStencilOne-Regular.ttf")
HUESO = (224, 218, 204)
ROJO = (112, 26, 22)
HOJA = (172, 167, 153)
azar = random.Random(1910)


def nubes(tamano, grano, contraste=1.0):
    """Manchas suaves de ese tamaño, de 0 a 255."""
    chica = Image.new("L", (max(tamano[0] // grano, 2), max(tamano[1] // grano, 2)))
    chica.putdata([azar.randrange(256) for _ in range(chica.width * chica.height)])
    grande = chica.resize(tamano, Image.BICUBIC)
    return ImageEnhance.Contrast(grande).enhance(contraste)


def mugre(tamano, grano):
    """Manchas de orilla deshecha: cada capa trae la mitad del grano y la mitad del peso."""
    suma, paso, total = nubes(tamano, grano), 1.0, 1.0
    while grano > 1:
        grano, paso = grano // 2, paso * 0.62
        total += paso
        suma = Image.blend(suma, nubes(tamano, max(grano, 1)), paso / total)
    return ImageEnhance.Contrast(suma).enhance(2.2)


def umbral(capa, desde, suave=6):
    return capa.point([min(max((v - desde) * 255 // suave, 0), 255) for v in range(256)])


def tenir(imagen, color, mascara, fuerza):
    imagen.paste(Image.new("RGB", imagen.size, color), (0, 0), mascara.point([round(v * fuerza) for v in range(256)]))


def rotulo():
    """El nombre, estarcido y raspado, de un solo color."""
    letra = ImageFont.truetype(LETRA, 236)
    x, lugares = 8, []
    for signo in "CONTRAFUEGO":
        lugares.append((x, signo))
        x += letra.getlength(signo) + 9
    tamano = (round(x) + 8, 214)
    mascara = Image.new("L", tamano, 0)
    lapiz = ImageDraw.Draw(mascara)
    for lugar, signo in lugares:
        lapiz.text((lugar, -52), signo, font=letra, fill=255)
    # Le faltan pedacitos y trae rayones casi horizontales.
    falta = umbral(mugre(tamano, 40), 196, 26)
    rayas = Image.new("L", tamano, 0)
    lapiz = ImageDraw.Draw(rayas)
    for _ in range(120):
        a, b, largo = azar.randrange(tamano[0]), azar.randrange(tamano[1]), azar.randrange(20, 190)
        lapiz.line((a, b, a + largo, b + azar.uniform(-0.05, 0.05) * largo), fill=azar.randrange(70, 230), width=azar.choice((1, 1, 1, 2)))
    mascara = ImageChops.subtract(ImageChops.subtract(mascara, falta), rayas.filter(ImageFilter.GaussianBlur(0.5)))
    tinta = Image.new("RGB", tamano, HUESO)
    tenir(tinta, (150, 144, 130), nubes(tamano, 50, 1.6), 0.5)
    tinta.putalpha(mascara)
    tinta.save(os.path.join(SALIDA, "rotulo.png"), optimize=True)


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


def hoja(tamano, color, manchada=True):
    papel = Image.new("RGB", tamano, color)
    if manchada:
        tenir(papel, tuple(max(v - 30, 0) for v in color), nubes(tamano, 34, 1.5), 0.3)
    tenir(papel, tuple(max(v - 60, 0) for v in color), nubes(tamano, 2), 0.13)
    return papel


def ensuciar(papel, margen):
    """Lodo en las orillas: solo ahí, porque el centro se repite para llenar cualquier tamaño."""
    ancho, alto = papel.size
    cerca = Image.new("L", papel.size, 255)
    ImageDraw.Draw(cerca).rectangle((margen + 16, margen + 16, ancho - margen - 16, alto - margen - 16), fill=0)
    cerca = cerca.filter(ImageFilter.GaussianBlur(10))
    tenir(papel, (96, 84, 66), ImageChops.multiply(cerca, umbral(mugre(papel.size, 60), 104, 110)), 0.7)
    tenir(papel, (58, 48, 38), ImageChops.multiply(cerca, umbral(mugre(papel.size, 30), 168, 60)), 0.55)
    return papel


def papel():
    """Con esto se arma cualquier tamaño: las orillas se quedan y el centro se repite."""
    tamano = (512, 512)
    con_sombra(ensuciar(hoja(tamano, HOJA), 14), orilla_rota(tamano, 14, 2), 8, 0.75).save(os.path.join(SALIDA, "papel.png"), optimize=True)
    ficha = (96, 64)
    for nombre, relleno, borde in (("normal", (186, 181, 167), (78, 72, 63)), ("encima", (204, 199, 185), ROJO), ("elegido", (44, 42, 39), (24, 22, 21)),
                                   ("sello", ROJO, (70, 14, 12)), ("sello_encima", (140, 36, 30), (70, 14, 12)), ("apagado", (160, 155, 142), (128, 122, 110)),
                                   ("hundido", (152, 147, 133), (92, 86, 75))):
        # El centro se repite: con manchas se notaría el tablero.
        cara = hoja(ficha, relleno, False)
        mascara = orilla_rota(ficha, 3, 0.8)
        borde_de = ImageChops.subtract(mascara, mascara.filter(ImageFilter.MinFilter(3 if nombre != "encima" else 5)))
        tenir(cara, borde, borde_de, 0.9)
        cara.putalpha(mascara)
        cara.save(os.path.join(SALIDA, "ficha_%s.png" % nombre), optimize=True)


if __name__ == "__main__":
    os.makedirs(SALIDA, exist_ok=True)
    for parte in (rotulo, papel):
        parte()
    print("LISTO", SALIDA)
