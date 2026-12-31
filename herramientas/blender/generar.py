"""Crea todos los modelos del juego. Se usa con GENERAR_MODELOS.bat.

Para hacer solo una parte: generar.py -- soldado blindado
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import aire  # noqa: E402
import albanil  # noqa: E402
import apoyo  # noqa: E402
import blindado  # noqa: E402
import dron  # noqa: E402
import edificios  # noqa: E402
import edificios_interior  # noqa: E402
import efectos  # noqa: E402
import entorno  # noqa: E402
import ligeros  # noqa: E402
import mejoras  # noqa: E402
import obra  # noqa: E402
import obus  # noqa: E402
import soldado  # noqa: E402
import tanque  # noqa: E402
import texturas  # noqa: E402
import transporte  # noqa: E402
import vehiculos_interior  # noqa: E402

PARTES = {"soldado": soldado.crear_todos, "interior": soldado.crear_interior,
          "blindado": blindado.crear, "apoyo": apoyo.crear, "dron": dron.crear, "aire": aire.crear, "ligeros": ligeros.crear,
          "tanque": tanque.crear, "obus": obus.crear, "transporte": transporte.crear, "vehiculos_interior": vehiculos_interior.crear,
          "edificios": edificios.crear, "edificios_interior": edificios_interior.crear, "obra": obra.crear, "albanil": albanil.crear_todos,
          "mejoras": mejoras.crear, "entorno": entorno.crear, "texturas": texturas.crear, "efectos": efectos.crear}

pedidas = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for nombre in pedidas or PARTES:
    PARTES[nombre]()
print("LISTO")
