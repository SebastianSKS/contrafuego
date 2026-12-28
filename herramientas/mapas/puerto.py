"""Puerto Coral: muelles, patios de contenedores y un canal que parte la ciudad.

Uso: python herramientas/mapas/puerto.py
"""
from dibujo import Mapa

m = Mapa(",", 7)

# --- Mar, dársenas y canal ---
m.rellenar("~", 0, 0, 128, 10)
m.rellenar("~", 31, 10, 17, 30)
m.rellenar("~", 36, 102, 9, 16)
m.rellenar("~", 60, 10, 4, 108)
m.rellenar("~", 64, 10, 4, 54)

# --- La orilla de tierra adentro, con pasto ---
m.rellenar(".", 0, 12, 29, 104)
m.rellenar(".", 22, 62, 12, 38)

# --- Calles ---
for x, y, ancho, alto in ((4, 62, 56, 4), (20, 14, 4, 98), (24, 42, 32, 4), (51, 42, 4, 66), (24, 96, 32, 4),
                          (51, 18, 4, 28), (12, 90, 10, 4)):
    m.rellenar(":", x, y, ancho, alto)
# Los tres puentes: el del centro y uno en cada extremo.
for y in (20, 61):
    m.rellenar("P", 60, y, 8, 6)
m.rellenar(":", 55, 20, 5, 6)
m.rellenar(":", 55, 102, 5, 6)
m.rellenar(":", 55, 61, 5, 6)

# --- Barrio de pescadores ---
for x, y, ancho, alto in ((3, 14, 8, 6), (3, 24, 7, 7), (12, 16, 6, 8), (3, 48, 8, 6), (13, 49, 6, 8),
                          (25, 48, 7, 6), (26, 16, 4, 0), (3, 70, 8, 6), (13, 70, 6, 6)):
    if alto:
        m.rellenar("B", x, y, ancho, alto)

# --- Bodegas ---
for x, y, ancho, alto in ((34, 48, 14, 10), (26, 69, 10, 12), (39, 84, 11, 10)):
    m.rellenar("B", x, y, ancho, alto)

# --- Patios de contenedores: filas de 6 x 2 con pasillos de 3 metros o más ---
for x, y in ((40, 69), (40, 74), (40, 79), (56, 0)):
    if y:
        m.rellenar("#", x, y, 6, 2)
for x, y, ancho, alto in ((57, 38, 2, 6), (57, 50, 2, 6), (47, 77, 2, 6), (56, 72, 2, 6),
                          (56, 84, 2, 6), (56, 94, 2, 6)):
    m.rellenar("#", x, y, ancho, alto)

# --- Grúas del muelle: cuatro patas cada una ---
for y in (12, 28):
    for i, j in ((49, y), (49, y + 6), (56, y), (56, y + 6)):
        if m.en(i, j) in ",":
            m.rellenar("X", i, j, 1, 1)
    m.adorno("grua", 53, y + 3.5)
m.adorno("carguero", 39.5, 24)
m.adorno("camaronero", 38.5, 109, 90)
m.adorno("camaronero", 42, 114, 80)
m.adorno("lancha", 62, 45, 8)
m.adorno("lancha", 65.5, 34, 172)
m.adorno("lancha", 62, 75, 15)
# Depósitos de combustible.
for x, y in ((46, 110),):
    m.rellenar("X", x, y, 6, 6)
    m.adorno("deposito", x + 3, y + 3)

# --- Parapetos para cubrirse ---
for x, y, ancho, alto in ((50, 58, 5, 1), (46, 67, 1, 1), (30, 58, 1, 3), (26, 38, 4, 1), (14, 36, 4, 1), (27, 86, 1, 5),
                          (32, 92, 5, 1), (57, 18, 2, 1), (57, 109, 2, 1), (26, 104, 6, 1), (16, 44, 1, 3), (56, 59, 3, 1),
                          (56, 68, 3, 1), (45, 101, 4, 1)):
    m.rellenar("+", x, y, ancho, alto, ",.")
# Bardas de la aduana.
m.rellenar("#", 33, 104, 1, 8)
m.rellenar("#", 26, 32, 4, 1)

# --- Palmeras ---
for y in range(16, 112, 7):
    for x in (18, 25):
        m.rellenar("T", x, y, 1, 1, ".")
m.sembrar("T", 26, 0, 12, 30, 58, ".", 1)
m.sembrar("T", 14, 0, 100, 32, 15, ".", 1)

if __name__ == "__main__":
    m.guardar("puerto_coral.tres", "Puerto Coral",
              "Muelles, bodegas y contenedores. Un canal parte la ciudad: solo se cruza por tres puentes.",
              (20, 89), (10, 86), 5, [(38.5, 66.5), (14.5, 40.5)], ("palmera", "palmera", "palmera", "arbol_seco", "arbol_partido"), True,
              zonas=[("Tu base", (20.5, 89.5)), ("Las bodegas", (38.5, 66.5)), ("Muelle viejo", (14.5, 40.5)),
                     ("Los contenedores", (89.5, 61.5)), ("Muelle nuevo", (113.5, 87.5)), ("Base enemiga", (107.5, 38.5))], clima="neblina")
    print("\n".join("".join(f) for f in m.celdas))
