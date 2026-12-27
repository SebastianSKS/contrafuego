"""Escribe los iconos de la interfaz en arte/iconos/ como SVG blancos: el juego los tiñe.

Uso, desde la raíz del proyecto:  python herramientas/iconos/generar.py
"""
from pathlib import Path

DESTINO = Path(__file__).resolve().parents[2] / "arte" / "iconos"
# Los de unidad se dibujan mirando a la izquierda, en una hoja de 48 x 48.
RUEDA = '<circle cx="{0}" cy="{1}" r="{2}"/><circle cx="{0}" cy="{1}" r="1.6" fill="#000"/>'


def ruedas(y, r, *xs):
    return "".join(RUEDA.format(x, y, r) for x in xs)


UNIDADES = {
    # Fusil inclinado.
    "fusilero": '<g transform="rotate(-28 24 24)"><path d="M3 22h15v-3h14v3l12 3v9h-7l-4-6h-6l-2 8h-5l1-8h-6v-3H3z"/></g>',
    # Más larga, con caja de munición y bípode.
    "ametrallador": '<path d="M2 20h16v-4h16v4h11v10h-8l-3-3h-4v9H20v-9h-6l5 13h-3l-4-11-6 11H3l7-14H2z"/>',
    # Tubo al hombro con la punta del cohete.
    "antiblindaje": '<g transform="rotate(-24 24 24)"><path d="M1 24l9-7v4h26l8-4v14l-8-4H10v4z"/><path d="M19 28h4v9h-4zM29 28h4v7h-4z"/></g>',
    "medico": '<path d="M18 7h12v11h11v12H30v11H18V30H7V18h11z"/>',
    # Mira.
    "tirador": '<path fill-rule="evenodd" d="M24 8a16 16 0 1 0 0 32 16 16 0 0 0 0-32zm0 4a12 12 0 1 1 0 24 12 12 0 0 1 0-24z"/>'
               '<path d="M22 3h4v15h-4zM22 30h4v15h-4zM3 22h15v4H3zM30 22h15v4H30z"/><circle cx="24" cy="24" r="2"/>',
    # Cuatro hélices.
    "operador_dron": '<path fill="none" stroke="#fff" stroke-width="4" d="M12 14l24 20M36 14L12 34"/><rect x="17" y="18" width="14" height="12" rx="3"/>'
                     '<g fill="none" stroke="#fff" stroke-width="3"><circle cx="11" cy="13" r="7"/><circle cx="37" cy="13" r="7"/>'
                     '<circle cx="11" cy="35" r="7"/><circle cx="37" cy="35" r="7"/></g>',
    # Pala y pico cruzados.
    "ingeniero": '<g transform="rotate(45 24 24)"><path d="M22 3h4v26h5v9c0 4-3 7-7 9-4-2-7-5-7-9v-9h5z"/></g>'
                 '<g transform="rotate(-45 24 24)"><path d="M22 8h4v37h-4z"/><path d="M6 14C12 4 36 4 42 14 34 9 14 9 6 14z"/></g>',
    # Tubo sobre su placa.
    "morterista": '<path d="M12 9l7-5 16 29-7 4z"/><path d="M22 40h20v4H22z"/><path fill="none" stroke="#fff" stroke-width="3" d="M20 21L9 43M20 21l-1 22"/>',
    "obus": '<path d="M2 12l3-4 25 14-3 6z"/><path d="M24 19h9v13h-9z"/><path d="M30 30l15 9-2 4-17-8z"/>' + ruedas(34, 9, 22),
    "blindado": '<path d="M2 17h15v-4h13v7h11l4 5v8H4l-2-6 5-6h10v-1H2z"/>' + ruedas(35, 5, 10, 20, 30, 40),
    "tanque": '<path d="M1 16h16l3-5h14l4 9H17v-1H1z"/><path d="M5 22h38l3 6H2z"/><path fill-rule="evenodd" d="M8 30h32a6 6 0 0 1 0 12H8a6 6 0 0 1 0-12z"/>'
              '<g fill="#000"><circle cx="10" cy="36" r="2.6"/><circle cx="19" cy="36" r="2.6"/><circle cx="29" cy="36" r="2.6"/><circle cx="38" cy="36" r="2.6"/></g>',
    # Pickup con ametralladora en la caja.
    "camioneta": '<path d="M2 28l8-3 5-8h11v9h20v9H2z"/><path d="M20 9h17v4H20zM34 9h6v7h-6zM35 15h4v11h-4z"/>' + ruedas(36, 5.5, 12, 37),
    # La misma con dos tubos hacia el cielo.
    "antiaereo": '<path d="M2 28l8-3 5-8h11v9h20v9H2z"/><path d="M29 24L41 3l3 2-11 21zM35 26L45 9l2 2-8 16z"/>' + ruedas(36, 5.5, 12, 37),
    # Cabina y caja cerrada.
    "camion": '<path d="M2 24l4-8h9v19H2z"/><path d="M17 9h29v26H17z"/>' + ruedas(37, 5, 9, 27, 38),
    # Casco cerrado con puertas y tropa.
    "transporte": '<path fill-rule="evenodd" d="M2 28l8-13h33l3 5v14H2zM17 19v8h5v-8zm8 0v8h5v-8zm8 0v8h5v-8z"/>' + ruedas(36, 5.5, 11, 24, 37),
}

ORDENES = {
    "avanzar": '<path d="M4 20l9-9H8V5h15v15h-6v-5l-9 9z" transform="translate(-1 0)"/>',
    "alto": '<path d="M8 3h8l5 5v8l-5 5H8l-5-5V8z"/>',
    "mantener": '<path d="M12 2l9 3v7c0 5-4 8-9 10-5-2-9-5-9-10V5z"/>',
    "patrullar": '<path d="M3 11l9-8 9 8v10h-6v-6H9v6H3z"/>',
    "dron": '<g fill="none" stroke="#fff" stroke-width="2.2"><circle cx="6" cy="6" r="3.6"/><circle cx="18" cy="6" r="3.6"/><circle cx="6" cy="18" r="3.6"/><circle cx="18" cy="18" r="3.6"/><path d="M8 8l8 8M16 8l-8 8"/></g>',
    "bombardear": '<path d="M12 1l2 6 5-3-2 6 6 2-6 2 2 6-5-3-2 6-2-6-5 3 2-6-6-2 6-2-2-6 5 3z"/>',
    "bajar": '<path d="M9 2h6v10h5l-8 8-8-8h5zM4 20h16v3H4z"/>',
    "granada": '<path d="M9 2h6v3h2l3 4-2 1.50-2-2.500h-1v1.300a7 7 0 1 1-6 0z"/>',
    "humo": '<path d="M7 19a5 5 0 0 1-.6-9.960A6 6 0 0 1 17.80 8.60 5.30 5.30 0 0 1 17 19z"/><path d="M5 21h14v1.500H5z"/>',
    "alto_el_fuego": '<path fill="none" stroke="#fff" stroke-width="2.4" d="M12 3a9 9 0 1 0 .01 0zM5.80 5.800l12.40 12.40"/><path d="M10.80 6h2.400v4.500l-2.40-2.400zM10.80 13.200l2.40 2.400V18h-2.400z"/>',
    "volar": '<path fill="none" stroke="#fff" stroke-width="2.4" d="M2 12s3.600-6 10-6 10 6 10 6-3.600 6-10 6S2 12 2 12z"/><path d="M12 8.500a3.500 3.500 0 1 0 .01 0z"/>',
    "orientar": '<path d="M12 1l5 7h-3.500v5h-3V8H7z"/><path fill="none" stroke="#fff" stroke-width="2.40" d="M4 13a8 8 0 0 0 16 0"/>',
}


def main():
    DESTINO.mkdir(parents=True, exist_ok=True)
    for lado, juego, antes in ((48, UNIDADES, "unidad_"), (24, ORDENES, "orden_")):
        for nombre, trazos in juego.items():
            (DESTINO / f"{antes}{nombre}.svg").write_text(
                f'<svg xmlns="http://www.w3.org/2000/svg" width="{lado}" height="{lado}" viewBox="0 0 {lado} {lado}" fill="#fff">'
                f"{trazos}</svg>\n", encoding="utf-8", newline="\n")
    print(len(UNIDADES) + len(ORDENES), "iconos")


if __name__ == "__main__":
    main()
