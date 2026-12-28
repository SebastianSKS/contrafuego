"""Los comandantes de los dos ejércitos, como en la foto de su expediente: de frente, en blanco
y negro y con una sola luz. Cada quien es una cabeza de números (Cara) más lo que lleva puesto.

    blender --background --python herramientas/blender/retratos.py -- [nombre…]

Escribe arte/oficiales/<nombre>.png. Son personas inventadas.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "arte", "oficiales")
LADO = 192
GRANDE = 2

# Una cabeza mide 2 de la barbilla a la coronilla; mira hacia -Y y su izquierda es +X.
NORMAL = dict(ancho=0.74, quijada=0.72, cachete=0.0, nariz=1.0, nariz_ancha=1.0, ceja=1.0, menton=1.0, labio=1.0, edad=0.3,
              ojo=0.42, cuello=0.5, hombro=1.0, piel=0.40, mujer=False, mira=(0.0, 0.0), giro=0.0, inclina=0.0, cicatriz=None)
PERSONAS = {
    # Guardia del Litoral: uniforme parejo.
    "saldana": dict(mujer=True, quijada=0.62, labio=1.25, edad=0.45, pelo=("recogido", 0.1), puesto=["gorra", "chaqueta"], giro=-0.16),
    "robles": dict(quijada=0.8, menton=1.25, edad=0.1, barba=("sombra", 0.12), puesto=["casco", "chaleco"], giro=0.22, inclina=0.05, cicatriz=(0.36, -0.12)),
    "ibarra": dict(ancho=0.7, quijada=0.66, nariz=1.15, edad=0.2, pelo=("corto", 0.1), puesto=["lentes", "chaqueta"], giro=-0.12),
    "quintero": dict(mujer=True, ancho=0.72, quijada=0.66, edad=0.3, pelo=("corto", 0.08), puesto=["tanquista", "chaqueta"], giro=0.2),
    "rosas": dict(ancho=0.8, quijada=0.92, cachete=0.05, cuello=0.68, hombro=1.15, edad=0.5, barba=("bigote", 0.07), puesto=["chaleco"], giro=-0.05, piel=0.34),
    "cedillo": dict(cachete=0.03, quijada=0.76, nariz=1.2, edad=1.0, barba=("bigote", 0.62), pelo=("corto", 0.6), puesto=["gorra", "orejeras", "chaqueta"], giro=0.14),
    "villasenor": dict(mujer=True, quijada=0.6, edad=0.35, pelo=("corto", 0.05), puesto=["diadema", "chaqueta"], giro=-0.22),
    "arce": dict(edad=0.1, quijada=0.7, puesto=["piloto", "chaqueta"], giro=0.12, barba=("sombra", 0.1)),
    "herran": dict(quijada=0.8, edad=0.55, barba=("cerrada", 0.12), pelo=("corto", 0.12), puesto=["diadema", "chaleco"], giro=-0.2, piel=0.36),
    # Mando Interior: cada quien con lo suyo.
    "medina": dict(ancho=0.7, edad=0.9, nariz=1.1, barba=("cerrada", 0.5), pelo=("corto", 0.5), puesto=["gorro", "lentes", "sueter"], giro=0.16),
    "luna": dict(mujer=True, quijada=0.62, edad=0.15, piel=0.5, pelo=("largo", 0.5), puesto=["paliacate", "sueter"], giro=-0.24, inclina=-0.04),
    "baeza": dict(ancho=0.8, quijada=0.86, cachete=0.09, nariz=0.62, nariz_ancha=1.6, edad=0.3, piel=0.32, barba=("sombra", 0.08), puesto=["cachucha", "sueter"], giro=0.08),
    "najera": dict(quijada=0.78, edad=0.5, barba=("cerrada", 0.05), pelo=("corto", 0.05), puesto=["gogles", "sueter"], giro=-0.14, piel=0.34),
    "pineda": dict(ancho=0.72, quijada=0.7, nariz=1.3, edad=1.0, cachete=-0.05, barba=("bigote", 0.85), pelo=("corto", 0.8), puesto=["tejana", "sueter"], giro=0.18, piel=0.32),
    "cardenas": dict(mujer=True, ancho=0.76, quijada=0.74, cachete=0.04, edad=0.55, piel=0.33, pelo=("recogido", 0.05), puesto=["panoleta", "orejeras", "sueter"], giro=-0.1),
    "maldonado": dict(ancho=0.66, quijada=0.6, cachete=-0.09, nariz=1.35, edad=0.4, pelo=("largo", 0.03), barba=("sombra", 0.08), puesto=["parche", "sueter"], giro=0.24),
    "ordaz": dict(mujer=True, ancho=0.66, quijada=0.56, cachete=-0.08, edad=0.25, pelo=("corto", 0.07), puesto=["gogles", "sueter"], giro=0.1, hombro=0.88),
    "benitez": dict(edad=0.85, quijada=0.74, cachete=-0.03, pelo=("corto", 0.7), barba=("sombra", 0.4), puesto=["alzacuello"], giro=-0.18, piel=0.42),
}


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def campana(x, z, cx, cz, sx, sz):
    return np.exp(-((x - cx) / sx) ** 2 - ((z - cz) / sz) ** 2)


def dos(x, z, cx, cz, sx, sz):
    return campana(np.abs(x), z, cx, cz, sx, sz)


# --- Mallas ---

def objeto(nombre, puntos, caras, material, liso=True):
    malla = bpy.data.meshes.new(nombre)
    malla.from_pydata([tuple(p) for p in puntos], [], [tuple(int(i) for i in c) for c in caras])
    malla.materials.append(material)
    if liso:
        malla.polygons.foreach_set("use_smooth", [True] * len(malla.polygons))
    nuevo = bpy.data.objects.new(nombre, malla)
    bpy.context.collection.objects.link(nuevo)
    return nuevo


def rejilla(nombre, x, y, z, material, cierra=True):
    """Superficie de una rejilla de puntos: filas de abajo a arriba, columnas alrededor."""
    filas, cols = x.shape
    puntos = np.stack([x, y, z], axis=-1).reshape(-1, 3)
    i, j = np.meshgrid(np.arange(filas - 1), np.arange(cols if cierra else cols - 1), indexing="ij")
    k = (j + 1) % cols
    caras = np.stack([i * cols + j, i * cols + k, (i + 1) * cols + k, (i + 1) * cols + j], axis=-1).reshape(-1, 4)
    return objeto(nombre, puntos, caras, material)


def bola(nombre, centro, radios, material, giro=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=32, location=centro, rotation=giro)
    nueva = bpy.context.object
    nueva.name = nombre
    nueva.scale = radios
    nueva.data.materials.append(material)
    bpy.ops.object.shade_smooth()
    return nueva


def aro(nombre, centro, radio, grueso, material, giro=(0, 0, 0), estira=(1, 1, 1)):
    bpy.ops.mesh.primitive_torus_add(major_radius=radio, minor_radius=grueso, location=centro, rotation=giro, major_segments=64, minor_segments=14)
    nuevo = bpy.context.object
    nuevo.scale = estira
    nuevo.data.materials.append(material)
    bpy.ops.object.shade_smooth()
    return nuevo


def tubo(nombre, puntos, grueso, material):
    curva = bpy.data.curves.new(nombre, "CURVE")
    curva.dimensions = "3D"
    curva.bevel_depth = grueso
    curva.bevel_resolution = 4
    trazo = curva.splines.new("NURBS")
    trazo.points.add(len(puntos) - 1)
    for punto, donde in zip(trazo.points, puntos):
        punto.co = (*donde, 1)
    trazo.use_endpoint_u = True
    nuevo = bpy.data.objects.new(nombre, curva)
    curva.materials.append(material)
    bpy.context.collection.objects.link(nuevo)
    return nuevo


# --- Materiales: solo importa lo claro, lo áspero y el relieve ---

def nodo(nodos, tipo):
    """Por su tipo: el nombre cambia con el idioma de Blender."""
    return next(n for n in nodos if n.type == tipo)


def materia(nombre, gris, aspero=0.7, relieve=0.0, escala=30.0, brillo=0.3, metal=0.0, trama=None):
    nuevo = bpy.data.materials.new(nombre)
    nuevo.use_nodes = True
    nodos, une = nuevo.node_tree.nodes, nuevo.node_tree.links
    base = nodo(nodos, "BSDF_PRINCIPLED")
    base.inputs["Base Color"].default_value = (gris, gris, gris, 1)
    base.inputs["Roughness"].default_value = aspero
    base.inputs["Specular IOR Level"].default_value = brillo
    base.inputs["Metallic"].default_value = metal
    if relieve:
        if trama == "tejido":
            ruido = nodos.new("ShaderNodeTexWave")
            ruido.wave_type = "BANDS"
            ruido.bands_direction = "X"
            ruido.inputs["Scale"].default_value = escala
            ruido.inputs["Distortion"].default_value = 1.6
        else:
            ruido = nodos.new("ShaderNodeTexNoise")
            ruido.inputs["Scale"].default_value = escala
            ruido.inputs["Detail"].default_value = 6
        lugar = nodos.new("ShaderNodeTexCoord")
        une.new(lugar.outputs["Object"], ruido.inputs["Vector"])
        bulto = nodos.new("ShaderNodeBump")
        bulto.inputs["Strength"].default_value = relieve
        bulto.inputs["Distance"].default_value = 0.05
        une.new(ruido.outputs[0], bulto.inputs["Height"])
        une.new(bulto.outputs["Normal"], base.inputs["Normal"])
        mezcla = nodos.new("ShaderNodeMapRange")
        mezcla.inputs["To Min"].default_value = gris * 0.72
        mezcla.inputs["To Max"].default_value = gris * 1.25
        une.new(ruido.outputs[0], mezcla.inputs["Value"])
        une.new(mezcla.outputs[0], base.inputs["Base Color"])
    return nuevo


def piel_de(cara):
    """La piel toma del vértice lo que oscurece: labios, ojeras, barba al ras."""
    nueva = materia("piel", cara["piel"], 0.52, 0.0, brillo=0.35)
    nodos, une = nueva.node_tree.nodes, nueva.node_tree.links
    base = nodo(nodos, "BSDF_PRINCIPLED")
    tinte = nodos.new("ShaderNodeVertexColor")
    tinte.layer_name = "tinte"
    poros = nodos.new("ShaderNodeTexNoise")
    poros.inputs["Scale"].default_value = 26
    poros.inputs["Detail"].default_value = 9
    poros.inputs["Roughness"].default_value = 0.72
    lugar = nodos.new("ShaderNodeTexCoord")
    une.new(lugar.outputs["Object"], poros.inputs["Vector"])
    bulto = nodos.new("ShaderNodeBump")
    bulto.inputs["Strength"].default_value = 0.16 + 0.22 * cara["edad"]
    bulto.inputs["Distance"].default_value = 0.04
    une.new(poros.outputs[0], bulto.inputs["Height"])
    une.new(bulto.outputs["Normal"], base.inputs["Normal"])
    une.new(tinte.outputs["Color"], base.inputs["Base Color"])
    return nueva


# --- La cabeza ---

def perfil(cara, z):
    """A esa altura (-1 la barbilla, 1 la coronilla), cuánto mide de lado, al frente y atrás."""
    ancho = cara["ancho"] * np.sqrt(np.clip(1 - np.abs(np.clip((z - 0.18) / 0.86, -2, 1)) ** 2.7, 0, 1))
    baja = suave(0.05, -1.0, z)
    ancho = np.where(z < 0.18, cara["ancho"] * (1 - (1 - 0.86 * cara["quijada"]) * baja ** 1.3) * np.sqrt(np.clip(1 - np.clip((-0.64 - z) / 0.40, 0, 1) ** 2.2, 0, 1)), ancho)
    frente = 0.80 * np.sqrt(np.clip(1 - np.abs(np.clip((z - 0.12) / 0.92, -2, 1)) ** 3.2, 0, 1))
    frente = np.where(z < 0.12, 0.80 * np.sqrt(np.clip(1 - np.clip((-0.68 - z) / 0.36, 0, 1) ** 2.2, 0, 1)), frente)
    atras = 0.98 * np.sqrt(np.clip(1 - np.abs(np.clip((z - 0.28) / 0.78, -2, 1)) ** 2.2, 0, 1))
    atras = np.where(z < 0.28, 0.98 - 0.62 * suave(0.28, -0.75, z), atras)
    return ancho, frente, atras


def forma(cara, z, vuelta):
    """Punto de la cabeza a esa altura y vuelta (0 al frente)."""
    ancho, frente, atras = perfil(cara, z)
    s, c = np.sin(vuelta), np.cos(vuelta)
    x = ancho * np.sign(s) * np.abs(s) ** 0.86
    y = np.where(c > 0, -frente * np.abs(c) ** 0.92, atras * np.abs(c) ** 0.92)
    return x, y, z


def fuera(cara, punto, holgura):
    """Saca del cráneo lo que haya entrado."""
    x, y, z = punto[:, 0], punto[:, 1], punto[:, 2]
    ancho, frente, atras = perfil(cara, np.clip(z, -1, 1.2))
    fondo = np.where(y < 0, frente, atras)
    dentro = (np.abs(x) / (ancho + holgura + 1e-4)) ** 2.2 + (np.abs(y) / (fondo + holgura + 1e-4)) ** 2.2
    crece = np.where((dentro < 1) & (z < 0.99) & (z > -0.95), np.clip(dentro, 1e-3, 1) ** (-1 / 2.2), 1.0)
    return np.stack([x * crece, y * crece, z], axis=1)


# Las facciones se dibujan en su propia altura; aquí se dice en cuál de la cabeza queda cada
# una. Los ojos van a la mitad de la cabeza.
EN_LA_CABEZA = [-1.0, -0.82, -0.58, -0.37, 0.05, 0.225, 0.40, 1.0]
EN_LA_CARA = [-1.0, -0.76, -0.41, -0.235, 0.15, 0.315, 0.49, 1.0]


def a_la_cara(z):
    return np.interp(z, EN_LA_CABEZA, EN_LA_CARA)


def a_la_cabeza(z):
    return float(np.interp(z, EN_LA_CARA, EN_LA_CABEZA))


def rasgos(cara, x, z):
    """Cuánto sale (+) o se hunde (-) la cara en cada punto, visto de frente."""
    z = a_la_cara(z)
    edad, fino = cara["edad"], 0.72 if cara["mujer"] else 1.0
    n = cara["nariz"]
    sale = np.zeros_like(x)
    # Nariz: el puente crece hacia la punta y se corta abajo.
    puente = np.interp(z, [-0.235, -0.185, -0.12, 0.05, 0.22, 0.33], [0.0, 0.21, 0.285, 0.16, 0.055, 0.0]) * n
    grueso = np.interp(z, [-0.2, -0.1, 0.1, 0.3], [0.085, 0.078, 0.052, 0.07]) * cara["nariz_ancha"]
    sale += puente * np.exp(-np.abs(x / grueso) ** 2.0)
    sale += 0.085 * dos(x, z, 0.105 * cara["nariz_ancha"], -0.155, 0.045, 0.05)
    sale -= 0.05 * dos(x, z, 0.05 * cara["nariz_ancha"], -0.228, 0.03, 0.018)
    # Cejas, cuencas, pómulos y cachetes.
    sale += 0.075 * fino * cara["ceja"] * dos(x, z, 0.27, 0.315, 0.19, 0.062)
    sale -= 0.15 * dos(x, z, 0.285, 0.155, 0.155, 0.105)
    sale -= 0.03 * dos(x, z, 0.12, 0.17, 0.05, 0.09)
    sale += 0.065 * dos(x, z, 0.45, -0.03, 0.16, 0.12)
    sale += (cara["cachete"] - 0.035) * dos(x, z, 0.42, -0.36, 0.17, 0.2)
    # Boca.
    sale += 0.062 * campana(x, z, 0, -0.42, 0.24, 0.17)
    sale += 0.040 * cara["labio"] * (campana(x, z, 0, -0.368, 0.17, 0.030) - 0.35 * campana(x, z, 0, -0.35, 0.025, 0.02))
    sale += 0.050 * cara["labio"] * campana(x, z, 0, -0.462, 0.135, 0.036)
    sale -= 0.060 * np.exp(-np.abs(x / 0.2) ** 4 - ((z + 0.412 + 0.35 * x * x) / 0.013) ** 2)
    sale -= 0.045 * campana(x, z, 0, -0.56, 0.15, 0.045)
    sale += 0.095 * cara["menton"] * fino * campana(x, z, 0, -0.76, 0.17, 0.12)
    # Lo que marcan los años.
    baja = np.clip((-0.14 - z) / 0.3, 0, 1.25)
    sale -= (0.014 + 0.032 * edad) * np.exp(-((np.abs(x) - (0.165 + 0.105 * baja)) / 0.026) ** 2) * suave(-0.12, -0.2, z) * suave(-0.62, -0.45, z)
    sale -= (0.012 + 0.020 * edad) * np.exp(-((z - 0.035 + 0.5 * (np.abs(x) - 0.28) ** 2) / 0.018) ** 2) * dos(x, z, 0.29, 0.03, 0.12, 0.2)
    for i in range(3):
        sale -= 0.016 * edad * np.exp(-((z - 0.49 - 0.105 * i + 0.12 * x * x) / 0.013) ** 2) * np.exp(-(x / 0.36) ** 4)
    sale -= 0.02 * edad * dos(x, z, 0.045, 0.31, 0.014, 0.06)
    if cara["cicatriz"]:
        cx, cz = cara["cicatriz"]
        a, b = (x - cx) * 0.4 + (z - cz) * 0.92, (x - cx) * 0.92 - (z - cz) * 0.4
        sale -= 0.035 * np.exp(-(b / 0.012) ** 2 - (a / 0.17) ** 4)
    return sale


def cabeza(cara):
    altos = np.linspace(-0.995, 0.998, 330)
    # Más puntos al frente, donde está la cara.
    v = np.linspace(-1, 1, 420, endpoint=False)
    vueltas = np.pi * np.sign(v) * np.abs(v) ** 1.35
    z, t = np.meshgrid(altos, vueltas, indexing="ij")
    x, y, z = forma(cara, z, t)
    de_frente = suave(0.0, 0.45, np.cos(t))
    y = y - rasgos(cara, x, z) * de_frente
    x = x + np.sign(x) * 0.35 * rasgos(cara, x, z) * de_frente * suave(0.25, 0.6, np.abs(x)) * (np.abs(z) < 0.6)
    malla = rejilla("cabeza", x, y, z, piel_de(cara))
    cabeza_z, z = z, a_la_cara(z)
    gris = np.full(x.shape, float(cara["piel"]))
    fuerte = 1.35 if cara["mujer"] else 1.0
    labio = np.clip(campana(x, z, 0, -0.372, 0.17, 0.032) + campana(x, z, 0, -0.458, 0.15, 0.036), 0, 1) * de_frente
    gris *= 1 - 0.32 * fuerte * labio
    gris *= 1 - (0.2 + 0.22 * cara["edad"]) * dos(x, z, 0.285, 0.12, 0.17, 0.11) * de_frente
    ceja = cejas(cara, x, z) * de_frente
    claro = cara.get("pelo", cara.get("barba", ("", 0.1)))[1]
    gris = gris * (1 - 0.85 * ceja) + 0.6 * claro * ceja
    if cara.get("barba"):
        cual, tono = cara["barba"]
        zona = barba_en(cual if cual != "sombra" else "cerrada", x, z) * suave(-0.1, 0.3, np.cos(t))
        gris = gris * (1 - (0.42 if cual == "sombra" else 0.7) * zona) + 0.25 * tono * zona
    if cara["cicatriz"]:
        cx, cz = cara["cicatriz"]
        lado = (x - cx) * 0.92 - (z - cz) * 0.4
        gris *= 1 + 0.35 * np.exp(-(lado / 0.018) ** 2 - (((x - cx) * 0.4 + (z - cz) * 0.92) / 0.17) ** 4)
    colores = malla.data.color_attributes.new("tinte", "FLOAT_COLOR", "POINT")
    plano = np.repeat(np.clip(gris, 0.01, 1).reshape(-1, 1), 4, axis=1)
    plano[:, 3] = 1
    colores.data.foreach_set("color", plano.ravel())
    return np.stack([x, y, cabeza_z], axis=-1), z, t


def cejas(cara, x, z, gruesa=0.8):
    alza = 0.055 if cara["mujer"] else 0.022
    arco = 0.30 + alza * np.sin(np.clip((np.abs(x) - 0.1) / 0.36, 0, 1) * np.pi) - 0.025 * suave(0.22, 0.08, np.abs(x)) - 0.03 * suave(0.36, 0.5, np.abs(x))
    return np.exp(-((z - arco) / ((0.017 if cara["mujer"] else 0.027) * gruesa)) ** 2) * suave(0.07, 0.13, np.abs(x)) * suave(0.5, 0.42, np.abs(x))


def barba_en(cual, x, z):
    boca = np.exp(-np.abs(x / 0.2) ** 4 - ((z + 0.415) / 0.055) ** 4)
    if cual == "bigote":
        return np.exp(-np.abs(x / 0.25) ** 4) * suave(-0.24, -0.27, z) * suave(-0.385, -0.35, z + 0.32 * np.abs(x) - 0.02)
    cachete = suave(-0.02, -0.16, z + 0.75 * np.clip(0.42 - np.abs(x), 0, 1) * (np.abs(x) > 0.2))
    return np.clip(np.where(np.abs(x) < 0.21, suave(-0.235, -0.27, z), cachete), 0, 1) * (1 - boca)


def ojos(cara):
    blanco = materia("blanco", 0.20, 0.25, brillo=0.5)
    iris = materia("iris", 0.012, 0.1, brillo=0.9)
    parpado = materia("parpado", cara["piel"] * 0.72, 0.6)
    r = 0.150
    for lado in (-1, 1):
        en = Vector((0.283 * lado, -0.555, a_la_cabeza(0.15)))
        bola("ojo", en, (0.138,) * 3, blanco)
        hacia = Vector((cara["mira"][0], -1, cara["mira"][1] - 0.04)).normalized()
        bola("iris", en + hacia * 0.084, (0.060, 0.060, 0.060), iris)
        # Los párpados: dos gajos de una esfera apenas mayor. Entre más cerrados, más cansancio.
        for signo, abre in ((1, 0.03 + 0.34 * cara["ojo"]), (-1, 0.16 + 0.16 * cara["ojo"])):
            a = np.linspace(0, 1, 22)
            b = np.linspace(-1.25, 1.25, 44)
            A, B = np.meshgrid(a, b, indexing="ij")
            # Se juntan en las dos esquinas del ojo.
            orilla = abre * np.clip(np.cos(B * 1.18), 0, 1) ** 0.7 - 0.03 * signo * B * lado
            alza = orilla + (1.45 - orilla) * A
            grueso = r + 0.012 * np.exp(-(A / 0.10) ** 2)
            rejilla("parpado", en.x + grueso * np.sin(B) * np.cos(alza), en.y - grueso * np.cos(B) * np.cos(alza),
                    en.z + signo * grueso * np.sin(alza), parpado, cierra=False)


def orejas(cara, piel):
    for lado in (-1, 1):
        x = cara["ancho"] * 0.985 * lado
        bola("oreja", (x, 0.06, -0.05), (0.05, 0.13, 0.205), piel, (0.15, 0.32 * lado, 0.22 * lado))
        aro("borde", (x + 0.03 * lado, 0.05, -0.04), 0.145, 0.03, piel, (math.pi / 2 + 0.1, 0, math.pi / 2 + 0.42 * lado), (0.72, 1.12, 1))


def cuello_y_hombros(cara, piel, tela, abierto=0.0):
    altos = np.linspace(-1.75, -0.45, 40)
    t = np.linspace(-math.pi, math.pi, 72, endpoint=False)
    z, v = np.meshgrid(altos, t, indexing="ij")
    r = cara["cuello"] * (1 + 0.2 * suave(-1.1, -1.75, z)) * (0.94 if cara["mujer"] else 1.0)
    x, y = r * np.sin(v), -r * 0.96 * np.cos(v) + 0.2 + 0.1 * suave(-1.2, -0.5, z)
    y = y - 0.03 * np.exp(-((np.abs(x) - 0.17) / 0.07) ** 2) * (np.cos(v) > 0)
    if not cara["mujer"]:
        y = y - 0.05 * campana(x, z, 0, -1.12, 0.07, 0.09) * (np.cos(v) > 0)
    rejilla("cuello", x, y, z, piel)
    altos = np.linspace(-3.2, -1.36, 60)
    z, v = np.meshgrid(altos, np.linspace(-math.pi, math.pi, 160, endpoint=False), indexing="ij")
    sube = suave(-3.0, -1.36, z)
    ancho = cara["hombro"] * (1.62 - 1.0 * sube ** 2.6) * (0.9 if cara["mujer"] else 1.0)
    fondo = 0.92 - 0.32 * sube ** 1.6
    arruga = 0.03 * np.sin(v * 7 + z * 4.2 + np.sin(z * 9)) * suave(-1.5, -2.2, z)
    rejilla("hombros", (ancho + arruga) * np.sin(v), -(fondo + arruga) * np.cos(v) + 0.3, z, tela)


def hebras(nombre, cara, puntos, zona, cuantas, largo, tono, hacia, parada=0.25, suelto=0.12, grosor=0.011, pasos=8, craneo=True):
    """Pelo hebra por hebra: nace donde diga "zona", sigue a "hacia" y no entra al cráneo."""
    azar = np.random.default_rng(11)
    filas, cols = zona.shape
    sig = np.roll(puntos, -1, axis=1)
    arriba = np.concatenate([puntos[1:], puntos[-1:]], axis=0)
    normal = np.cross(sig - puntos, arriba - puntos)
    area = np.linalg.norm(normal, axis=-1)
    normal = normal / (area[..., None] + 1e-12)
    peso = (np.clip(zona, 0, 1) * area)[:-1].ravel()
    if peso.sum() <= 0.0:
        return  # Todo queda bajo el gorro.
    cual = azar.choice(peso.size, cuantas, p=peso / peso.sum())
    a, b = azar.random((2, cuantas, 1))
    plano = lambda m: m[:-1].reshape(-1, 3)[cual]
    p = plano(puntos) + a * (plano(sig) - plano(puntos)) + b * (plano(arriba) - plano(puntos))
    n = plano(normal)
    paso = largo * azar.uniform(0.55, 1.1, (cuantas, 1)) / (pasos - 1)
    capricho = azar.normal(0, suelto, (cuantas, 3))
    holgura = azar.uniform(0.012, 0.055, cuantas)
    d, camino = n.copy(), [p]
    for k in range(1, pasos):
        meta = hacia(p)
        meta = meta / (np.linalg.norm(meta, axis=1, keepdims=True) + 1e-9)
        d = 0.35 * d + 0.65 * meta + capricho + n * parada * (1 - k / pasos)
        d = d / np.linalg.norm(d, axis=1, keepdims=True)
        p = p + d * paso
        if craneo:
            p = fuera(cara, p, holgura)
        camino.append(p)
    camino = np.stack(camino, axis=1)
    curvas = bpy.data.hair_curves.new(nombre)
    curvas.add_curves([pasos] * cuantas)
    curvas.position_data.foreach_set("vector", camino.astype(np.float32).ravel())
    fino = curvas.attributes.new("radius", "FLOAT", "POINT")
    fino.data.foreach_set("value", np.tile(grosor * np.linspace(1, 0.35, pasos), cuantas).astype(np.float32))
    curvas.materials.append(materia(nombre, max(tono, 0.012), 0.45, brillo=0.4))
    nuevo = bpy.data.objects.new(nombre, curvas)
    bpy.context.collection.objects.link(nuevo)


def lados(p, x, y, z):
    """Un vector por punto: cada parte es un número o una lista."""
    return np.stack([np.broadcast_to(np.asarray(c, float), len(p)) for c in (x, y, z)], axis=1)


def poner_pelo(cara, puntos, en_la_cara, t):
    x, z = puntos[..., 0], puntos[..., 2]
    de_frente = np.cos(t)
    tapa = min([ORILLA[que] for que in cara["puesto"] if que in ORILLA] + [9.0])
    if cara.get("pelo"):
        cual, tono = cara["pelo"]
        # Al frente nace en la frente y baja por la sien hasta la patilla.
        entradas = 0.0 if cara["mujer"] else 0.13 * cara["edad"] * suave(0.12, 0.4, np.abs(x))
        nace = 0.60 + 0.03 * np.cos(x * 7) + entradas
        zona = np.where(de_frente > 0.05, suave(nace - 0.02, nace + 0.04, z + 1.5 * suave(0.52, 0.76, np.abs(x)) * (z > -0.2)), suave(-0.68, -0.45, z))
        zona = zona * (1 - np.exp(-((z + 0.08) / 0.24) ** 4) * (np.abs(de_frente) < 0.3))
        # Lo que tapa un gorro no se ve, y le saldría por encima.
        zona = zona * suave(tapa + 0.02, tapa - 0.05, z)
        if cual == "recogido":
            hebras("pelo", cara, puntos, zona, 15000, 1.3, tono, lambda p: lados(p, -p[:, 0], 1.02 - p[:, 1], 0.05 - p[:, 2]), 0.05, 0.03, 0.007)
            bola("chongo", (0.0, 1.02, 0.02), (0.3, 0.24, 0.3), materia("chongo", max(tono, 0.02), 0.5, 0.8, 26, trama="tejido"))
        elif cual == "largo":
            def cae(p):
                lado = np.where(p[:, 0] >= -0.08, 1.0, -1.0)
                abre = np.clip(1 - np.abs(p[:, 0]) / 0.72, 0, 1) * suave(0.0, 0.5, p[:, 2])
                return lados(p, lado * 1.6 * abre, 0.25 * abre + 0.05, -1.0 + 0.8 * abre)
            hebras("pelo", cara, puntos, zona, 26000, 1.9, tono, cae, 0.12, 0.07, 0.006, pasos=16)
        else:
            def corto(p):
                arriba = suave(0.35, 0.75, p[:, 2])
                return lados(p, 0.75 * arriba, 0.45, -0.75 * (1 - arriba))
            hebras("pelo", cara, puntos, zona, 22000, 0.38 if cara["mujer"] else 0.2, tono, corto, 0.42, 0.14, 0.008)
    abajo = lambda p: lados(p, 0.25 * p[:, 0], -0.15, -1.0)
    if cara.get("barba") and cara["barba"][0] != "sombra":
        cual, tono = cara["barba"]
        zona = barba_en(cual, x, en_la_cara) * suave(-0.1, 0.25, de_frente)
        if cual == "bigote":
            hebras("barba", cara, puntos, zona, 2600, 0.13, tono, lambda p: lados(p, 2.4 * p[:, 0], -0.2, -1.0), 0.35, 0.08, 0.010, craneo=False)
        else:
            hebras("barba", cara, puntos, zona, 11000, 0.15, tono, abajo, 0.4, 0.14, 0.009, craneo=False)
    claro = cara.get("pelo", cara.get("barba", ("", 0.06)))[1]
    zona = cejas(cara, x, en_la_cara, 1.0) * suave(0.0, 0.3, de_frente)
    hebras("cejas", cara, puntos, zona, 420 if cara["mujer"] else 700, 0.07, claro * 0.8 + 0.02, lambda p: lados(p, np.sign(p[:, 0]), -0.1, 0.25), 0.3, 0.1, 0.007, craneo=False)


# Hasta dónde baja cada gorro: el pelo solo se ve por debajo.
ORILLA = {"gorra": 0.40, "cachucha": 0.36, "gorro": 0.26, "panoleta": -0.1, "casco": -0.1, "piloto": -2.0, "tanquista": -2.0, "tejana": 0.40}


# --- Lo que llevan puesto ---

def cupula(cara, nombre, material, desde, holgura, alto=0.0, ala=None, arruga=0.0):
    """Sigue la cabeza por fuera, de esa altura para arriba."""
    altos = np.linspace(0, 1, 70)
    t = np.linspace(-math.pi, math.pi, 220, endpoint=False)
    a, v = np.meshgrid(altos, t, indexing="ij")
    orilla = desde(v) if callable(desde) else np.full_like(v, desde)
    z = orilla + (0.996 - orilla) * np.sin(a * math.pi / 2)
    x, y, _ = forma(cara, np.clip(z, -0.99, 0.996), v)
    largo = np.sqrt(x * x + y * y) + 1e-6
    sale = holgura * np.cos(a * math.pi / 2) ** 0.5 + 0.0
    onda = arruga * np.sin(v * 9 + z * 11 + 2 * np.sin(v * 3)) * np.cos(a * math.pi / 2)
    x, y = x * (1 + (sale + onda) / largo), y * (1 + (sale + onda) / largo)
    z = z + holgura * np.sin(a * math.pi / 2) + alto * suave(0.35, 1.0, a)
    malla = rejilla(nombre, x, y, z, material)
    grueso = malla.modifiers.new("grueso", "SOLIDIFY")
    grueso.thickness = 0.035
    grueso.offset = 1
    return malla


def visera(cara, material, z, largo, cae=0.1, ancho=0.62):
    a = np.linspace(-1, 1, 60)
    b = np.linspace(0, 1, 16)
    B, A = np.meshgrid(b, a, indexing="ij")
    x = A * ancho * (1 - 0.06 * B)
    fondo = -0.80 * np.sqrt(np.clip(1 - (A * 0.8) ** 2, 0, 1)) - 0.03
    y = fondo - largo * B * np.sqrt(np.clip(1 - np.abs(A) ** 2.6, 0, 1))
    alto = z - cae * B - 0.17 * A * A
    malla = rejilla("visera", x, y, alto, material, cierra=False)
    grueso = malla.modifiers.new("grueso", "SOLIDIFY")
    grueso.thickness = 0.03


def vestir(cara, piel):
    puesto = cara["puesto"]
    lona = materia("lona", 0.13, 0.9, 0.35, 60)
    oscura = materia("oscura", 0.05, 0.85, 0.35, 50)
    negro = materia("negro", 0.012, 0.45, 0.1, 40)
    metal = materia("metal", 0.35, 0.3, metal=1.0)
    lana = materia("lana", 0.075, 0.95, 0.9, 9, trama="tejido")
    if "alzacuello" in puesto:
        cuello_y_hombros(cara, piel, negro)
        aro("cuello_negro", (0, 0.2, -1.40), cara["cuello"] * 1.12, 0.11, negro, (0.06, 0, 0), (1, 0.97, 1.35))
        tira = np.linspace(-0.3, 0.3, 14)
        V, Z = np.meshgrid(np.linspace(-1.48, -1.27, 6), tira, indexing="ij")
        r = cara["cuello"] * 1.12 + 0.125
        rejilla("tira", r * np.sin(Z), 0.2 - r * 0.97 * np.cos(Z), V, materia("tira", 0.8, 0.6), cierra=False)
    elif "sueter" in puesto:
        cuello_y_hombros(cara, piel, lana)
        for i in range(3):
            aro("vuelta", (0, 0.2, -1.42 + 0.115 * i), cara["cuello"] * (1.16 - 0.03 * i), 0.085, lana, (0.05, 0, 0))
        for lado in (-1, 1):
            tubo("solapa", [(0.42 * lado, 0.05, -1.32), (0.55 * lado, -0.42, -1.62), (0.42 * lado, -0.68, -2.2), (0.3 * lado, -0.72, -3.1)], 0.13, oscura)
    else:
        cuello_y_hombros(cara, piel, lona)
        for lado in (-1, 1):
            a = np.linspace(0.1, 2.9, 30)
            b = np.linspace(0, 1, 8)
            B, A = np.meshgrid(b, a, indexing="ij")
            r = cara["cuello"] * 1.13 + 0.16 * B
            z = -1.46 + 0.30 * np.sin(np.clip(A / 0.9, 0, 1) * math.pi / 2) - 0.36 * B * np.exp(-((A - 0.35) / 0.75) ** 2) - 0.12 * B
            cuello = rejilla("solapa", lado * r * np.sin(A), 0.2 - r * np.cos(A), z, lona, cierra=False)
            cuello.modifiers.new("grueso", "SOLIDIFY").thickness = 0.04
        if "chaleco" in puesto:
            for lado in (-1, 1):
                tubo("tirante", [(0.62 * lado, 0.5, -1.55), (0.68 * lado, 0.05, -1.55), (0.66 * lado, -0.45, -1.9), (0.6 * lado, -0.72, -2.6)], 0.17, oscura)
            bpy.ops.mesh.primitive_cube_add(size=1, location=(0, -0.62, -2.72))
            placa = bpy.context.object
            placa.scale = (1.7, 0.42, 1.1)
            placa.data.materials.append(oscura)
            borde = placa.modifiers.new("b", "BEVEL")
            borde.width = 0.12
            borde.segments = 4

    ceja = lambda v: 0.47 - 0.02 * np.cos(v)
    if "gorra" in puesto:
        cupula(cara, "gorra", lona, lambda v: 0.42 + 0.0 * v, 0.055, 0.12, arruga=0.006)
        aro("cinta", (0, 0.09, 0.47), cara["ancho"] * 1.06, 0.035, lona, estira=(1.0, 1.24, 1.4))
        visera(cara, lona, 0.46, 0.42, 0.12)
        bola("insignia", (0, -0.92, 0.70), (0.06, 0.03, 0.075), metal)
    if "cachucha" in puesto:
        cupula(cara, "cachucha", oscura, lambda v: 0.38 + 0.0 * v, 0.06, 0.05)
        visera(cara, oscura, 0.42, 0.56, 0.16, 0.6)
    if "gorro" in puesto:
        cupula(cara, "gorro", lana, lambda v: 0.38 - 0.30 * suave(0.6, 2.2, np.abs(v)), 0.07, 0.10, arruga=0.004)
        cupula(cara, "vuelta", lana, lambda v: 0.36 - 0.30 * suave(0.6, 2.2, np.abs(v)), 0.11).scale = (1, 1, 1)
    if "panoleta" in puesto:
        cupula(cara, "panoleta", oscura, lambda v: 0.50 - 0.75 * suave(0.7, 1.7, np.abs(v)), 0.05, 0.03, arruga=0.014)
    if "casco" in puesto:
        funda = materia("funda", 0.10, 0.92, 0.55, 14)
        cupula(cara, "casco", funda, lambda v: 0.36 - 0.46 * suave(0.75, 1.35, np.abs(v)), 0.17, 0.05, arruga=0.004)
        cupula(cara, "cincho", oscura, lambda v: 0.48 - 0.20 * suave(0.75, 1.35, np.abs(v)), 0.19).scale = (1.0, 1.0, 0.72)
        bola("soporte", (0, -1.02, 0.62), (0.12, 0.06, 0.12), negro)
        for lado in (-1, 1):
            tubo("barbiquejo", [(0.8 * lado, -0.12, 0.15), (0.72 * lado, -0.3, -0.45), (0.45 * lado, -0.55, -0.95), (0.0, -0.72, -1.06)], 0.032, negro)
    if "piloto" in puesto:
        blanco = materia("concha", 0.42, 0.35, brillo=0.5)
        cupula(cara, "concha", blanco, lambda v: 0.38 - 1.15 * suave(0.62, 1.05, np.abs(v)), 0.21, 0.06)
        cupula(cara, "visor", materia("visor", 0.015, 0.06, brillo=0.9), lambda v: 0.56 + 0.6 * suave(0.7, 1.0, np.abs(v)), 0.27).scale = (1.0, 1.02, 0.86)
        for lado in (-1, 1):
            tubo("barbiquejo", [(0.86 * lado, -0.15, -0.55), (0.6 * lado, -0.45, -0.95), (0.0, -0.66, -1.08)], 0.04, negro)
        tubo("micro", [(0.84 * -1, -0.3, -0.35), (-0.66, -0.78, -0.5), (-0.26, -0.98, -0.44)], 0.025, negro)
        bola("micro", (-0.2, -0.99, -0.43), (0.09, 0.055, 0.055), negro)
    if "tanquista" in puesto:
        cuero = materia("cuero", 0.035, 0.5, 0.25, 30)
        cupula(cara, "capucha", cuero, lambda v: 0.42 - 1.15 * suave(0.62, 1.05, np.abs(v)), 0.06)
        for i in (-2, -1, 0, 1, 2):
            a = np.linspace(0.12, 1.35, 9)
            tubo("rollo", [(0.27 * i * math.cos(s * 0.35), -0.86 * math.cos(s) - 0.02, 0.52 + 0.62 * math.sin(s) * (1 - 0.05 * i * i)) for s in a], 0.085, cuero)
        for lado in (-1, 1):
            bola("audifono", (0.86 * lado, 0.02, 0.0), (0.1, 0.24, 0.28), cuero)
    if "orejeras" in puesto or "diadema" in puesto:
        for lado in (-1, 1):
            bola("concha", (0.86 * lado, 0.03, -0.06), (0.13, 0.22, 0.28), negro)
            bola("tapa", (0.95 * lado, 0.03, -0.06), (0.07, 0.17, 0.22), oscura)
        a = np.linspace(-0.1, math.pi + 0.1, 24)
        tubo("arco", [(0.93 * math.cos(s), 0.06, 1.2 * math.sin(s)) for s in a], 0.045, negro)
    if "diadema" in puesto:
        tubo("micro", [(-0.9, -0.12, -0.2), (-0.74, -0.68, -0.56), (-0.34, -0.95, -0.68)], 0.022, negro)
        bola("micro", (-0.28, -0.97, -0.68), (0.075, 0.05, 0.05), negro)
    if "tejana" in puesto:
        fieltro = materia("fieltro", 0.10, 0.95, 0.3, 40)
        cupula(cara, "copa", fieltro, lambda v: 0.44 + 0.0 * v, 0.07, 0.42)
        aro("listón", (0, 0.09, 0.52), cara["ancho"] * 1.12, 0.05, negro, estira=(1.0, 1.24, 1.5))
        r = np.linspace(0, 1, 26)
        v = np.linspace(-math.pi, math.pi, 160, endpoint=False)
        R, V = np.meshgrid(r, v, indexing="ij")
        x = (cara["ancho"] * 1.02 + 0.74 * R) * np.sin(V)
        y = -(0.88 + 0.52 * R) * np.cos(V) + 0.09
        ala = rejilla("ala", x, y, 0.46 + 0.34 * R ** 1.6 * np.abs(np.sin(V)) ** 2.5 - 0.12 * R * np.abs(np.cos(V)) ** 2, fieltro)
        ala.modifiers.new("grueso", "SOLIDIFY").thickness = 0.03
    if "lentes" in puesto:
        vidrio = materia("vidrio", 0.02, 0.03, brillo=1.0)
        nodo(vidrio.node_tree.nodes, "BSDF_PRINCIPLED").inputs["Alpha"].default_value = 0.16
        for lado in (-1, 1):
            aro("armazón", (0.29 * lado, -0.905, 0.03), 0.215, 0.018, negro, (math.pi / 2, 0, 0.12 * lado), (1.0, 0.86, 1))
            bola("cristal", (0.29 * lado, -0.90, 0.03), (0.2, 0.012, 0.172), vidrio, (0, 0, 0.12 * lado))
            tubo("pata", [(0.49 * lado, -0.88, 0.06), (0.7 * lado, -0.5, 0.07), (0.79 * lado, 0.05, 0.07)], 0.017, negro)
        tubo("puente", [(-0.085, -0.935, 0.06), (0, -0.965, 0.09), (0.085, -0.935, 0.06)], 0.017, negro)
    if "gogles" in puesto:
        for lado in (-1, 1):
            aro("aro", (0.27 * lado, -0.90, 0.66), 0.2, 0.05, metal, (math.pi / 2 - 0.35, 0, 0.2 * lado))
            bola("cristal", (0.27 * lado, -0.89, 0.66), (0.19, 0.03, 0.19), materia("cristal", 0.01, 0.05, brillo=1.0), (-0.35, 0, 0.2 * lado))
        a = np.linspace(0.42, 2 * math.pi - 0.42, 40)
        tubo("correa", [((cara["ancho"] + 0.06) * math.sin(s), -0.90 * math.cos(s) + 0.05, 0.6) for s in a], 0.05, oscura)
    if "parche" in puesto:
        bola("parche", (0.285, -0.80, 0.06), (0.19, 0.075, 0.17), negro, (0, 0.2, 0.25))
        tubo("cordon", [(0.42, -0.80, 0.17), (0.62, -0.5, 0.45), (0.74, 0.1, 0.55)], 0.018, negro)
        tubo("cordon", [(0.16, -0.84, 0.18), (-0.12, -0.86, 0.5), (-0.5, -0.62, 0.74), (-0.72, 0.0, 0.8)], 0.018, negro)
    if "paliacate" in puesto:
        tela = materia("paliacate", 0.16, 0.9, 0.6, 16)
        for i in range(3):
            aro("tela", (0, 0.14 - 0.05 * i, -1.10 - 0.13 * i), cara["cuello"] * (1.12 + 0.12 * i), 0.10, tela, (0.22, 0.05 * (-1) ** i, 0))


# --- La foto ---

def limpiar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    escena = bpy.context.scene
    escena.render.engine = "CYCLES"
    escena.cycles.device = "CPU"
    escena.cycles.samples = 72
    escena.cycles.use_denoising = False
    escena.cycles.seed = 3
    escena.cycles.max_bounces = 4
    escena.render.threads_mode = "FIXED"
    escena.render.threads = int(os.environ.get("HILOS", 6))
    escena.render.resolution_x = escena.render.resolution_y = LADO * GRANDE
    escena.view_settings.view_transform = "Standard"
    escena.render.image_settings.file_format = "PNG"
    return escena


def luz(nombre, donde, hacia, fuerza, lado):
    datos = bpy.data.lights.new(nombre, "AREA")
    datos.energy = fuerza
    datos.size = lado
    nueva = bpy.data.objects.new(nombre, datos)
    nueva.location = donde
    nueva.rotation_euler = (Vector(hacia) - Vector(donde)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(nueva)


def revelar(ruta, salida, semilla):
    """De la imagen de Blender a la foto: contraste, grano, rayones y orillas quemadas."""
    imagen = bpy.data.images.load(ruta)
    lado = imagen.size[0]
    pixeles = np.empty(lado * lado * 4, np.float32)
    imagen.pixels.foreach_get(pixeles)
    gris = pixeles.reshape(lado, lado, 4)[:, :, 1].astype(float)
    gris = gris.reshape(LADO, GRANDE, LADO, GRANDE).mean(axis=(1, 3))
    azar = np.random.default_rng(semilla)
    gris = np.clip((gris - 0.05) / 0.80, 0, 1) ** 0.94
    gris = gris * gris * (3 - 2 * gris) * 0.55 + gris * 0.45
    y, x = np.mgrid[-1:1:LADO * 1j, -1:1:LADO * 1j]
    gris *= 1 - 0.34 * np.clip(x * x + y * y - 0.45, 0, 2)
    grano = azar.normal(0, 1, (LADO, LADO))
    grano = 0.6 * grano + 0.4 * np.roll(grano, 1, 0)
    gris += 0.045 * grano * (0.45 + 0.9 * gris * (1 - gris) * 2)
    for _ in range(5):
        cx, largo = azar.integers(6, LADO - 6), azar.integers(20, 90)
        desde = azar.integers(0, LADO - largo)
        gris[desde:desde + largo, cx] += azar.choice([-0.12, 0.16]) * azar.uniform(0.4, 1.0, largo)
    gris = np.clip(gris * 0.94 + 0.02, 0, 1)
    sale = np.stack([gris * 1.0, gris * 0.985, gris * 0.945, np.ones_like(gris)], axis=-1)
    nueva = bpy.data.images.new("foto", LADO, LADO)
    nueva.pixels.foreach_set(sale.astype(np.float32).ravel())
    nueva.filepath_raw = salida
    nueva.file_format = "PNG"
    nueva.save()


def retratar(nombre):
    escena = limpiar()
    cara = {**NORMAL, **PERSONAS[nombre]}
    puntos, en_la_cara, vuelta = cabeza(cara)
    cuello = materia("cuello", cara["piel"] * 0.92, 0.6, 0.12, 24)
    ojos(cara)
    orejas(cara, cuello)
    poner_pelo(cara, puntos, en_la_cara, vuelta)
    vestir(cara, cuello)
    # Todo lo de la cabeza gira junto; los hombros casi no.
    eje = bpy.data.objects.new("eje", None)
    eje.location = (0, 0.2, -0.9)
    bpy.context.collection.objects.link(eje)
    bpy.context.view_layer.update()
    del_cuerpo = ("cuello", "hombros", "solapa", "tirante", "Cube", "cuello_negro", "tira", "vuelta", "tela")
    for cosa in list(bpy.context.collection.objects):
        if cosa.type in ("MESH", "CURVE", "CURVES") and not (cosa.name.split(".")[0] in del_cuerpo and cosa.name.split(".")[0] != "vuelta") \
                and not (cosa.name.startswith("vuelta") and "gorro" not in cara["puesto"]) and not cosa.name.startswith("Torus"):
            cosa.parent = eje
            cosa.matrix_parent_inverse = eje.matrix_world.inverted()
    eje.rotation_euler = (0.03, cara["inclina"], cara["giro"])
    bpy.ops.mesh.primitive_plane_add(size=14, location=(0, 3.2, 0), rotation=(math.pi / 2, 0, 0))
    bpy.context.object.data.materials.append(materia("pared", 0.2, 0.95, 0.5, 1.6))
    camara = bpy.data.objects.new("camara", bpy.data.cameras.new("camara"))
    camara.data.lens = 85
    camara.data.sensor_width = 36
    camara.location = (0, -8.4, -0.18)
    camara.rotation_euler = (math.pi / 2, 0, 0)
    bpy.context.collection.objects.link(camara)
    escena.camera = camara
    luz("principal", (-3.3, -3.6, 2.6), (0, -0.4, -0.1), 430, 1.0)
    luz("orilla", (3.4, 1.6, 1.6), (0, 0, 0), 150, 0.8)
    luz("relleno", (3.0, -5.0, -0.6), (0, 0, -0.3), 34, 3.0)
    mundo = bpy.data.worlds.new("mundo")
    mundo.use_nodes = True
    nodo(mundo.node_tree.nodes, "BACKGROUND").inputs[0].default_value = (0.02, 0.02, 0.02, 1)
    escena.world = mundo
    cruda = os.path.join(bpy.app.tempdir, nombre + ".png")
    escena.render.filepath = cruda
    bpy.ops.render.render(write_still=True)
    os.makedirs(SALIDA, exist_ok=True)
    revelar(cruda, os.path.join(SALIDA, nombre + ".png"), sum(map(ord, nombre)))
    print("LISTO", nombre)


if __name__ == "__main__":
    pedidos = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for nombre in pedidos or PERSONAS:
        retratar(nombre)
