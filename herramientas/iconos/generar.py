"""Prepara los símbolos de la interfaz en arte/iconos/: blancos y sin fondo, para que el juego los tiña.

Los dibujos son de game-icons.net (CC BY 3.0, ver CREDITOS.md). Uso, desde la raíz del proyecto:
  python herramientas/iconos/generar.py <carpeta con los SVG originales, como autor_nombre.svg>
"""
import re
import sys
from pathlib import Path

DESTINO = Path(__file__).resolve().parents[2] / "arte" / "iconos"
LADO = 96
FONDO = '<path d="M0 0h512v512H0z"/>'
# Tachado: una raya con su hueco alrededor, para que se lea sobre el dibujo.
TACHA = ('<mask id="h"><path fill="#fff" d="M0 0h512v512H0z"/><path stroke="#000" stroke-width="104" d="M70 70l372 372"/></mask>'
         '<g mask="url(#h)">{}</g><path stroke="#fff" stroke-width="44" stroke-linecap="round" d="M70 70l372 372"/>')

SIMBOLOS = {
    "orden_avanzar": "lorc_crosshair-arrow",
    "orden_alto": "skoll_halt",
    "orden_mantener": "lorc_bordered-shield",
    "orden_patrullar": "delapouite_binoculars",
    "orden_orientar": "lorc_compass",
    "orden_granada": "lorc_grenade",
    "orden_humo": "darkzaitzev_smoke-bomb",
    "orden_alto_el_fuego": "sbed_rifle",
    "orden_dron": "delapouite_delivery-drone",
    "orden_volar": "delapouite_joystick",
    "orden_bombardear": "delapouite_mortar",
    "orden_bajar": "delapouite_exit-door",
    "casa": "delapouite_block-house",
    "suministros": "delapouite_wooden-crate",
    "bandera": "lorc_flying-flag",
    "tropas": "delapouite_person",
}
TACHADOS = {"orden_alto_el_fuego"}


def main():
    origen = Path(sys.argv[1])
    for nombre, dibujo in SIMBOLOS.items():
        texto = (origen / f"{dibujo}.svg").read_text(encoding="utf-8")
        trazos = "".join(re.findall(r"<path[^>]*/>", texto.replace(FONDO, "")))
        if nombre in TACHADOS:
            trazos = TACHA.format(trazos)
        (DESTINO / f"{nombre}.svg").write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{LADO}" height="{LADO}" viewBox="0 0 512 512">{trazos}</svg>\n',
            encoding="utf-8", newline="\n")
    print(len(SIMBOLOS), "símbolos")


if __name__ == "__main__":
    main()
