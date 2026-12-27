"""Junta en una sola hoja los anuncios de las marcas, a partir de arte/anuncios/originales/.

Uso, desde la raíz:  python herramientas/anuncios/preparar.py
Deja arte/anuncios/hoja.png y hoja.json (dónde quedó cada uno, de 0 a 1), que lee
herramientas/blender/marcas.py. Después hay que correr GENERAR_MODELOS.bat.
"""
import json
import os

from PIL import Image

CARPETA = os.path.join("arte", "anuncios")
LADO = 2048
# Lo que se repite de la orilla de cada anuncio, para que de lejos no se le meta el de al lado.
ORILLA = 8
LONA = (636, 312)
AFICHE = (656, 874)
MASCOTA = (312, 312)


def abrir(nombre):
    return Image.open(os.path.join(CARPETA, "originales", nombre + ".webp")).convert("RGB")


def lona_de(cartel, titulo, arte, franja, fondo):
    """Un cartel de pie vuelto lona acostada: título y lema a la izquierda, dibujo a la derecha."""
    lona = Image.new("RGB", LONA, fondo)
    ancho = LONA[0] - LONA[1]
    for caja, y, alto in ((titulo, 20, 176), (franja, 196, 96)):
        parte = cartel.crop(caja)
        escala = min(ancho / parte.width, alto / parte.height)
        parte = parte.resize((round(parte.width * escala), round(parte.height * escala)), Image.LANCZOS)
        lona.paste(parte, ((ancho - parte.width) // 2, y + (alto - parte.height) // 2))
    lona.paste(cartel.crop(arte).resize((LONA[1], LONA[1]), Image.LANCZOS), (ancho, 0))
    return lona


def sin_cruz_roja(cartel):
    """La cruz roja es un emblema protegido: la del botiquín se pinta de verde."""
    pixeles = cartel.load()
    for y in range(826, 962):
        for x in range(200, 312):
            r, g, b = pixeles[x, y]
            if r > 120 and r - g > 70 and r - b > 60:
                pixeles[x, y] = (round(g * 0.9), round(r * 0.62), round(b * 1.05))
    return cartel


def todos():
    marcas = abrir("marcas")
    suspiro, tiroteo, cero = abrir("ultimo_suspiro"), abrir("el_tiroteo"), sin_cruz_roja(abrir("cero_supervivientes"))
    for nombre, cartel in (("suspiro", suspiro), ("tiroteo", tiroteo), ("cero", cero)):
        yield "afiche_" + nombre, cartel.resize(AFICHE, Image.LANCZOS)
    for nombre, x, y, cara in (("suspiro", 26, 98, 372), ("rapida", 683, 98, 360), ("si_te_vi", 26, 427, 362), ("concha", 683, 427, 368)):
        lona = marcas.crop((x, y, x + LONA[0], y + LONA[1]))
        yield "lona_" + nombre, lona
        yield "mascota_" + nombre, lona.crop((cara, 13, cara + 246, 259)).resize(MASCOTA, Image.LANCZOS)
    yield "lona_tiroteo", lona_de(tiroteo, (38, 46, 826, 350), (560, 800, 826, 1110), (44, 630, 822, 850), (222, 150, 48))
    yield "mascota_tiroteo", tiroteo.crop((560, 806, 826, 1112)).resize(MASCOTA, Image.LANCZOS)
    yield "lona_cero", lona_de(cero, (60, 60, 804, 380), (556, 690, 806, 1090), (66, 378, 798, 458), (240, 225, 190))
    yield "mascota_cero", cero.crop((250, 470, 610, 830)).resize(MASCOTA, Image.LANCZOS)


def main():
    hoja = Image.new("RGB", (LADO, LADO), (90, 84, 74))
    sitios = {}
    x = y = alto = 0
    for nombre, imagen in sorted(todos(), key=lambda par: -par[1].height * 10000 - par[1].width):
        ancho_total, alto_total = imagen.width + ORILLA * 2, imagen.height + ORILLA * 2
        if x + ancho_total > LADO:
            x, y, alto = 0, y + alto, 0
        assert y + alto_total <= LADO, "ya no cabe " + nombre
        hoja.paste(imagen.resize((ancho_total, alto_total)), (x, y))
        hoja.paste(imagen, (x + ORILLA, y + ORILLA))
        sitios[nombre] = [round(v / LADO, 6) for v in (x + ORILLA, y + ORILLA, x + ORILLA + imagen.width, y + ORILLA + imagen.height)]
        x, alto = x + ancho_total, max(alto, alto_total)
    hoja.save(os.path.join(CARPETA, "hoja.png"), optimize=True)
    with open(os.path.join(CARPETA, "hoja.json"), "w", encoding="utf-8", newline="\n") as archivo:
        json.dump(sitios, archivo, indent="\t", sort_keys=True)
        archivo.write("\n")
    print(len(sitios), "anuncios")


if __name__ == "__main__":
    main()
