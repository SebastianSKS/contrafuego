"""Junta en una sola hoja los anuncios de las marcas, a partir de arte/anuncios/originales/.

Uso, desde la raíz:  python herramientas/anuncios/preparar.py
Deja arte/anuncios/hoja.png y hoja.json (dónde quedó cada uno, de 0 a 1), que lee
herramientas/blender/marcas.py. Después hay que correr GENERAR_MODELOS.bat.
"""
import json
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

CARPETA = os.path.join("arte", "anuncios")
LADO = 2048
ALTO = 2560
# Lo que se repite de la orilla de cada anuncio, para que de lejos no se le meta el de al lado.
ORILLA = 8
LONA = (636, 312)
AFICHE = (656, 874)
MASCOTA = (312, 312)


def abrir(nombre):
    # Los de los políticos traen siglas de partidos reales: no van en el repositorio público.
    carpeta = os.path.join("arte", "privado", "politicos") if nombre.startswith("politico_") else os.path.join(CARPETA, "originales")
    return Image.open(os.path.join(carpeta, nombre + ".webp")).convert("RGB")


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


# Bardas de campaña: los seis metros completos.
BARDA = (948, 300)
CAL = (238, 233, 219)
LETRA = os.path.join("arte", "letra", "SairaSemiCondensed-Bold.ttf")
# Por dónde va el recorte de cada mascota, holgado: el dibujo termina en su contorno negro.
ORILLAS = {
    "dinosaurio": [(150, 298), (200, 300), (255, 480), (290, 470), (300, 385), (350, 366), (440, 366), (520, 400), (545, 480), (560, 560), (635, 575), (640, 640), (668, 740), (640, 825), (700, 820), (760, 800), (800, 850), (800, 900), (820, 960), (815, 1060), (740, 1080), (660, 1080), (660, 1125), (240, 1090), (240, 1050), (320, 960), (295, 900), (330, 800), (300, 775), (285, 700), (225, 690), (200, 655), (150, 620), (120, 560)],
    "rabioso": [(80, 470), (135, 440), (180, 490), (300, 530), (335, 560), (340, 480), (385, 400), (385, 345), (440, 395), (500, 400), (545, 335), (555, 460), (570, 520), (635, 390), (620, 350), (620, 300), (680, 285), (680, 330), (850, 480), (800, 570), (690, 540), (650, 560), (740, 570), (830, 680), (780, 720), (690, 660), (690, 740), (630, 750), (610, 830), (660, 880), (720, 870), (705, 790), (735, 810), (745, 880), (690, 930), (640, 900), (640, 1000), (770, 1100), (720, 1110), (650, 1060), (650, 1130), (690, 1152), (330, 1152), (370, 1060), (300, 1000), (290, 860), (320, 790), (280, 840), (210, 800), (210, 690), (195, 630), (95, 610)],
    "aguila": [(200, 280), (235, 275), (260, 395), (300, 400), (300, 420), (400, 410), (420, 310), (520, 315), (620, 400), (620, 450), (665, 445), (665, 540), (710, 600), (740, 760), (720, 830), (820, 800), (830, 1020), (660, 1050), (650, 1090), (540, 1100), (500, 1060), (480, 1110), (270, 1080), (270, 980), (340, 950), (340, 850), (370, 760), (260, 690), (250, 580), (205, 560), (210, 430), (230, 400)],
}
# Título en el cartel, hasta dónde baja el busto, colores y lemas. Sin siglas de partidos.
CAMPANAS = {
    "dinosaurio": ((40, 60, 826, 200), 590, (176, 32, 38), (30, 106, 62), "VOTA POR EL DINOSAURIO", "ROBAMOS CON EXPERIENCIA, GOBERNAMOS CON PACIENCIA"),
    "rabioso": ((60, 56, 810, 224), 600, (118, 22, 42), (30, 26, 28), "VOTA POR EL RABIOSO", "¡LA LUCHA SIGUE! CANDIDATO DEL PUEBLO"),
    "aguila": ((50, 40, 810, 232), 560, (22, 62, 120), (84, 152, 204), "VOTA POR EL ÁGUILA", "MENOS PUEBLO, MÁS BLINDAJE Y CUENTAS EN SUIZA"),
}


def _sin_fondo(cartel, mascara):
    """Le quita la pared clara, entrando desde la orilla de la máscara, y deja la mancha más grande."""
    ancho, alto = cartel.size
    color, queda = cartel.load(), mascara.load()
    pendientes = [(x, y) for y in range(alto) for x in range(ancho) if queda[x, y] == 0]
    while pendientes:
        x, y = pendientes.pop()
        for a, b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= a < ancho and 0 <= b < alto and queda[a, b] == 255:
                tono = color[a, b]
                if min(tono) > 150 and max(tono) - min(tono) < 42:
                    queda[a, b] = 0
                    pendientes.append((a, b))
    return mascara


def _mancha_mayor(mascara):
    ancho, alto = mascara.size
    queda, vistos, mayor = mascara.load(), set(), []
    for y in range(alto):
        for x in range(ancho):
            if queda[x, y] != 255 or (x, y) in vistos:
                continue
            grupo = [(x, y)]
            vistos.add((x, y))
            for a, b in grupo:
                for c in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
                    if 0 <= c[0] < ancho and 0 <= c[1] < alto and queda[c] == 255 and c not in vistos:
                        vistos.add(c)
                        grupo.append(c)
            mayor = max(mayor, grupo, key=len)
    sola = Image.new("L", mascara.size, 0)
    puntos = sola.load()
    for punto in mayor:
        puntos[punto] = 255
    return sola


def _recorte(cartel, mascara):
    parte = cartel.copy()
    parte.putalpha(mascara.filter(ImageFilter.GaussianBlur(0.8)))
    return parte.crop(mascara.getbbox())


def _a_mano(lona, texto, caja, tinte):
    """Rotulado: cada letra un pelo más arriba o más abajo, como con brocha."""
    x, y, ancho, alto = caja
    letra = ImageFont.truetype(LETRA, alto)
    while letra.getlength(texto) > ancho:
        alto -= 1
        letra = ImageFont.truetype(LETRA, alto)
    lapiz = ImageDraw.Draw(lona)
    x += (ancho - letra.getlength(texto)) / 2
    for i, signo in enumerate(texto):
        lapiz.text((x, y + (i * 7 % 3) - 1), signo, font=letra, fill=tinte)
        x += letra.getlength(signo)


def barda_de_campana(nombre):
    """Busto a un lado y nombre, voto y lema al otro, sobre la barda encalada."""
    titulo, hasta, fuerte, segundo, voto, lema = CAMPANAS[nombre]
    cartel = abrir("politico_" + nombre)
    lona = Image.new("RGB", BARDA, CAL)
    lapiz = ImageDraw.Draw(lona)
    lapiz.rectangle((0, 252, BARDA[0], BARDA[1]), fill=fuerte)
    lapiz.rectangle((0, 244, BARDA[0], 251), fill=segundo)
    mascara = Image.new("L", cartel.size, 0)
    ImageDraw.Draw(mascara).polygon(ORILLAS[nombre], fill=255)
    busto = _recorte(cartel, _mancha_mayor(_sin_fondo(cartel, mascara)))
    busto = busto.crop((0, 0, busto.width, min(busto.height, hasta)))
    alto = 292
    busto = busto.resize((round(busto.width * alto / busto.height), alto), Image.LANCZOS)
    a_la_izquierda = nombre != "aguila"
    lona.paste(busto, (6 if a_la_izquierda else BARDA[0] - busto.width - 6, BARDA[1] - alto), busto)
    x = busto.width + 22 if a_la_izquierda else 18
    ancho = BARDA[0] - busto.width - 40
    rotulo = cartel.crop(titulo)
    # Las juntas del ladrillo y las pintas de alrededor son grises; las letras, de color.
    grises = Image.new("L", rotulo.size, 0)
    grises.putdata([255 if max(p) - min(p) > 34 else 0 for p in rotulo.getdata()])
    rotulo = _recorte(rotulo, grises.filter(ImageFilter.MedianFilter(5)))
    escala = min(ancho / rotulo.width, 150 / rotulo.height)
    rotulo = rotulo.resize((round(rotulo.width * escala), round(rotulo.height * escala)), Image.LANCZOS)
    lona.paste(rotulo, (x + (ancho - rotulo.width) // 2, 14 + (150 - rotulo.height) // 2), rotulo)
    _a_mano(lona, voto, (x, 176, ancho, 52), segundo if nombre != "aguila" else fuerte)
    _a_mano(lona, lema, (x, 254, ancho, 34), CAL)
    return lona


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
    for nombre in CAMPANAS:
        yield "campana_" + nombre, barda_de_campana(nombre)


def main():
    hoja = Image.new("RGB", (LADO, ALTO), (90, 84, 74))
    sitios = {}
    x = y = alto = 0
    for nombre, imagen in sorted(todos(), key=lambda par: -par[1].height * 10000 - par[1].width):
        ancho_total, alto_total = imagen.width + ORILLA * 2, imagen.height + ORILLA * 2
        if x + ancho_total > LADO:
            x, y, alto = 0, y + alto, 0
        assert y + alto_total <= ALTO, "ya no cabe " + nombre
        hoja.paste(imagen.resize((ancho_total, alto_total)), (x, y))
        hoja.paste(imagen, (x + ORILLA, y + ORILLA))
        sitios[nombre] = [round(v / lado, 6) for v, lado in ((x + ORILLA, LADO), (y + ORILLA, ALTO), (x + ORILLA + imagen.width, LADO), (y + ORILLA + imagen.height, ALTO))]
        x, alto = x + ancho_total, max(alto, alto_total)
    hoja.save(os.path.join(CARPETA, "hoja.png"), optimize=True)
    with open(os.path.join(CARPETA, "hoja.json"), "w", encoding="utf-8", newline="\n") as archivo:
        json.dump(sitios, archivo, indent="\t", sort_keys=True)
        archivo.write("\n")
    print(len(sitios), "anuncios")


if __name__ == "__main__":
    main()
