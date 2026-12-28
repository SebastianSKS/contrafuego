"""Hace "Varn en invierno" a partir de Paso de Varn: el mismo trazo, nevado y con el río congelado.

Se corre desde la carpeta del juego: python herramientas/mapas/invierno.py
"""
import re

ORIGEN, DESTINO = "datos/mapas/paso_de_varn.tres", "datos/mapas/varn_invierno.tres"
CAMBIOS = {
    "nombre": '"Varn en invierno"',
    "descripcion": '"El mismo pueblo, nevado. El río se congeló: a pie se cruza por donde sea, despacio y sin cubierta. Los vehículos siguen necesitando los puentes."',
}
NUEVOS = '''nieve = true
arboles = PackedStringArray("arbol_pino", "arbol_pino", "arbol_pino", "arbol_pino", "arbol_seco", "arbol_seco", "arbol_quemado", "arbol_partido")
'''

texto = open(ORIGEN, encoding="utf-8").read()
for campo, valor in CAMBIOS.items():
    texto, veces = re.subn(r"^%s = .*$" % campo, lambda _: "%s = %s" % (campo, valor), texto, flags=re.M)
    assert veces == 1, campo
assert texto.count("\nfilas = ") == 1
open(DESTINO, "w", encoding="utf-8", newline="\n").write(texto.replace("\nfilas = ", "\n" + NUEVOS + "filas = "))
print("LISTO", DESTINO)
