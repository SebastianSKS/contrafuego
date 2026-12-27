"""Hace arte/icono.ico, el del acceso directo: una mira sobre un muro con fuego detrás.

Se corre desde la carpeta del juego: python herramientas/iconos/icono_juego.py (pide Pillow).
"""
from PIL import Image, ImageDraw

L = 1024
imagen = Image.new("RGBA", (L, L), (0, 0, 0, 0))
d = ImageDraw.Draw(imagen)
d.rounded_rectangle((16, 16, L - 16, L - 16), 180, fill="#171d1c")
d.ellipse((232, 200, 792, 760), fill="#c4511d")
d.ellipse((312, 280, 712, 680), fill="#eb8b2f")
# Edificio roto, delante del fuego.
d.polygon([(170, 830), (170, 520), (270, 520), (270, 440), (380, 470), (430, 600), (560, 560), (640, 640),
           (740, 600), (740, 500), (854, 500), (854, 830)], fill="#28746f")
for x, y in ((225, 610), (225, 720), (345, 610), (345, 720), (490, 720), (620, 720), (770, 610), (770, 720)):
    d.rectangle((x - 28, y - 30, x + 28, y + 30), fill="#171d1c")
d.ellipse((262, 230, 762, 730), outline="#f3f1e6", width=34)
for a, b in (((512, 150), (512, 370)), ((512, 590), (512, 810)), ((182, 480), (402, 480)), ((622, 480), (842, 480))):
    d.line((*a, *b), fill="#f3f1e6", width=34)
imagen.save("arte/icono.ico", sizes=[(s, s) for s in (16, 32, 48, 64, 128, 256)])
