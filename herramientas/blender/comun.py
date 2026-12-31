"""Piezas comunes para armar los modelos.

Todo se escribe en las coordenadas del juego: metros, Y arriba y frente hacia -Z.
Cada pieza es un volumen cerrado de color plano. El color BANDO es una marca que el
juego cambia por el color de cada bando (vista/figuras.gd).
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
BANDO = (1.0, 0.0, 1.0)
BANDO_OSCURO = (0.65, 0.0, 0.65)
# Otra marca: tela o lámina con camuflaje, del tono de uniforme de cada bando.
TELA = (0.0, 1.0, 1.0)
TELA_OSCURA = (0.0, 0.78, 0.78)
TELA_CLARA = (0.0, 0.9, 0.9)
OCTAGONO = [(1, 0.5), (0.6, 1), (-0.6, 1), (-1, 0.5), (-1, -0.5), (-0.6, -1), (0.6, -1), (1, -0.5)]
# El mismo contorno, más redondo: lo usan las unidades, que se ven de cerca.
REDONDO = [(math.copysign(abs(math.cos(a)) ** 0.82, math.cos(a)), math.copysign(abs(math.sin(a)) ** 0.82, math.sin(a)))
           for a in (math.tau * (i + 0.5) / 12 for i in range(12))]
LITORAL, INTERIOR = 0, 1
# Renglón de la orilla izquierda de arte/texturas/superficie.png según de qué es la pieza.
RENGLON_MATE, RENGLON_METAL, RENGLON_VIDRIO, RENGLON_BLANDO = 0.5, 0.15, 0.85, 0.35
# El alfa de un filo gastado: ver vista/unidades/vehiculo.gdshader.
FILO = 0.4
# Hacia dónde se busca qué tapa la luz: repartido parejo en media esfera.
RAYOS = [Vector((math.sqrt(1 - h * h) * math.cos(i * 2.39996), math.sqrt(1 - h * h) * math.sin(i * 2.39996), h))
         for i, h in ((i, (i + 0.5) / 40) for i in range(40))]
# Del juego a Blender, que usa Z arriba.
A_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def color(hexa):
    return tuple(int(hexa[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def tono(base, factor):
    return tuple(min(c * factor, 1.0) for c in base)


def mover(x, y, z):
    return Matrix.Translation((x, y, z))


def girar(x=0.0, y=0.0, z=0.0):
    return Matrix.Rotation(y, 4, 'Y') @ Matrix.Rotation(x, 4, 'X') @ Matrix.Rotation(z, 4, 'Z')


def limpiar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


class Malla:
    """Junta piezas en una sola malla."""

    def __init__(self):
        self.vertices = []
        self.caras = []
        self.colores = []
        # Las caras de un filo limado: en los vehículos ahí se gasta primero la pintura.
        self.filos = set()
        # Las caras que llevan un anuncio de la hoja: {cara: [(u, v) de cada esquina]}.
        self.anuncios = {}
        self.huesos = []
        self.hueso = None
        self.marco = Matrix()
        # Cuánto se oscurece la parte baja: (altura desde, altura hasta, factor).
        self.sombra = None
        # Pared encalada: el juego la descascara. Se guarda como alfa 0.
        self.pared = False
        # Metros a la redonda que abarca el camuflaje.
        self.camuflaje = 1.0
        # De una unidad: de qué bando es su camuflaje. None para edificios y entorno.
        self.ejercito = None
        # Metros hasta donde una pieza le quita luz a otra. 0 no lo calcula.
        self.rincones = 0.0
        # Polvo pegado abajo: (altura donde es más, altura donde se acaba, cuánto).
        self.polvo = None
        # Huesos que no se dan sombra entre sí porque se mueven aparte. {hueso: grupo}
        self.grupos = {}
        self.metales = set()
        self.vidrios = set()
        # Madera, lona, hule, costal: ni se despintan ni se oxidan.
        self.blandos = []

    def de_metal(self, *tintes):
        self.metales.update(tintes)

    def de_vidrio(self, *tintes):
        self.vidrios.update(tintes)

    def de_blando(self, *tintes):
        self.blandos.extend(tintes)

    def _es_blando(self, tinte):
        """También si es uno de esos, más claro o más oscuro."""
        def parte(c):
            return [x / max(sum(c), 1e-6) for x in c]
        este = parte(tinte)
        return any(all(abs(a - b) < 2e-4 for a, b in zip(este, parte(otro[:3]))) for otro in self.blandos)

    def pieza(self, puntos, caras, tinte, bisel=0.0):
        forma = bmesh.new()
        nuevos = [forma.verts.new(self.marco @ Vector(p)) for p in puntos]
        for cara in caras:
            forma.faces.new([nuevos[i] for i in cara])
        limadas = set()
        if bisel > 0.0:
            limadas = set(bmesh.ops.bevel(forma, geom=list(forma.edges), offset=bisel, segments=1,
                                          affect='EDGES', profile=0.5, clamp_overlap=True)["faces"])
        bmesh.ops.recalc_face_normals(forma, faces=forma.faces)
        inicio = len(self.vertices)
        forma.verts.index_update()
        for v in forma.verts:
            self.vertices.append(v.co.copy())
            self.huesos.append(self.hueso)
        for cara in forma.faces:
            if cara in limadas:
                self.filos.add(len(self.caras))
            self.caras.append([inicio + v.index for v in cara.verts])
            self.colores.append(tinte)
        forma.free()

    def _unir(self, anillos, tinte, bisel=0.0, tapas=True):
        n = len(anillos[0])
        puntos = [p for anillo in anillos for p in anillo]
        caras = [list(range(n)), [(len(anillos) - 1) * n + i for i in range(n)]] if tapas else []
        for k in range(len(anillos) - 1):
            for i in range(n):
                j = (i + 1) % n
                caras.append([k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i])
        self.pieza(puntos, caras, tinte, bisel)

    def anillos(self, niveles, lugar, tinte, bisel=0.0):
        """Octágonos horizontales apilados: (altura, medio ancho, medio fondo). En las unidades, más redondos."""
        x, y, z = lugar
        contorno = OCTAGONO if self.ejercito is None else REDONDO
        self._unir([[(x + a * px, y + h, z + f * pz) for px, pz in contorno]
                    for h, a, f in niveles], tinte, bisel)

    def tubo(self, desde, hasta, radio, radio_final, tinte, lados=8):
        desde, hasta = Vector(desde), Vector(hasta)
        eje = (hasta - desde).normalized()
        lado = eje.cross(Vector((1, 0, 0)) if abs(eje.x) < 0.8 else Vector((0, 1, 0))).normalized()
        otro = lado.cross(eje)
        angulos = [(i + 0.5) * math.tau / lados for i in range(lados)]
        self._unir([[c + (lado * math.cos(a) + otro * math.sin(a)) * r for a in angulos]
                    for c, r in ((desde, radio), (hasta, radio_final))], tinte)

    def torno(self, perfil, centro, tinte, eje='x', lados=18, tapas=True):
        """Gira un contorno alrededor de un eje: [(a lo largo, radio), ...]. Sin tapas sirve para un plato hundido."""
        x, y, z = centro
        aros = []
        for largo, radio in perfil:
            aro = []
            for i in range(lados):
                a = (i + 0.5) * math.tau / lados
                c, s = math.cos(a) * radio, math.sin(a) * radio
                aro.append((x + largo, y + s, z + c) if eje == 'x' else (x + c, y + largo, z + s) if eje == 'y' else (x + c, y + s, z + largo))
            aros.append(aro)
        self._unir(aros, tinte, 0.0, tapas)

    def caja(self, tamano, centro, tinte, bisel=0.0, giro=None):
        guardado = self.marco
        self.marco = guardado @ mover(*centro) @ (giro or Matrix())
        x, y, z = (t / 2.0 for t in tamano)
        self._unir([[(-x, h, -z), (x, h, -z), (x, h, z), (-x, h, z)] for h in (-y, y)], tinte, bisel)
        self.marco = guardado

    def perfil(self, puntos, desde, hasta, tinte, eje='z', bisel=0.0):
        """Extruye un contorno. Con eje 'z' los puntos son (x, y); con 'x', (z, y)."""
        def en(p, d):
            return (p[0], p[1], d) if eje == 'z' else (d, p[1], p[0])
        self._unir([[en(p, d) for p in puntos] for d in (desde, hasta)], tinte, bisel)

    def tramos(self, secciones, tinte, bisel=0.0):
        """Une contornos (x, y) puestos en distintos z: [(z, [(x, y), ...]), ...]."""
        self._unir([[(x, y, z) for x, y in contorno] for z, contorno in secciones], tinte, bisel)

    def arco(self, x, y, ancho, alto, z, fondo, tinte):
        """Vano de medio punto, con la base en (x, y) y la cara en z."""
        r = ancho / 2
        puntos = [(x - r, y), (x + r, y)]
        puntos += [(x + r * math.cos(i * math.pi / 8), y + alto - r + r * math.sin(i * math.pi / 8)) for i in range(9)]
        self.perfil(puntos, z - fondo, z, tinte)

    def texto(self, frase, tamano, lugar, tinte):
        """Letrero plano que mira hacia +Z, centrado en "lugar". Usa DejaVu, que viene con Blender (ver CREDITOS.md)."""
        curva = bpy.data.curves.new("letrero", 'FONT')
        curva.font = bpy.data.fonts.load(
            os.path.join(bpy.utils.system_resource('DATAFILES', path="fonts"), "DejaVuSansMono.woff2"), check_existing=True)
        curva.body, curva.size, curva.resolution_u = frase, tamano * 1.3, 2
        curva.space_character, curva.offset = 0.95, 0.012
        curva.align_x, curva.align_y = 'CENTER', 'CENTER'
        nodo = bpy.data.objects.new("letrero", curva)
        malla = bpy.data.meshes.new_from_object(nodo)
        inicio = len(self.vertices)
        sitio = self.marco @ mover(*lugar)
        for v in malla.vertices:
            self.vertices.append(sitio @ v.co)
            self.huesos.append(self.hueso)
        for cara in malla.polygons:
            orden = list(cara.vertices)
            self.caras.append([inicio + i for i in (orden if cara.normal.z > 0 else reversed(orden))])
            self.colores.append(tinte)
        bpy.data.objects.remove(nodo)

    def imagen(self, sitio, ancho, alto, lugar, parte=(0.0, 0.0, 1.0, 1.0)):
        """Un anuncio de la hoja, plano y mirando hacia +Z. "parte" es qué pedazo, de 0 a 1 desde arriba a la izquierda."""
        x, y, z = lugar
        u0, v0, u1, v1 = sitio
        a0, b0, a1, b1 = parte
        inicio = len(self.vertices)
        esquinas = []
        for a, b in ((0, 0), (1, 0), (1, 1), (0, 1)):
            self.vertices.append(self.marco @ Vector((x + (a - 0.5) * ancho, y + (b - 0.5) * alto, z)))
            self.huesos.append(self.hueso)
            u, v = a0 + (a1 - a0) * a, b1 + (b0 - b1) * b
            esquinas.append((u0 + (u1 - u0) * u, v0 + (v1 - v0) * v))
        self.anuncios[len(self.caras)] = esquinas
        self.caras.append([inicio, inicio + 1, inicio + 2, inicio + 3])
        self.colores.append((1.0, 1.0, 1.0))

    def _poner_anuncios(self, malla):
        """La u corrida en 2 le dice al juego que esa cara va con la hoja de anuncios."""
        capa = malla.uv_layers.new(name="UV")
        for cara in malla.polygons:
            esquinas = self.anuncios.get(cara.index)
            for k, esquina in enumerate(cara.loop_indices):
                # En el archivo la v va al revés.
                capa.data[esquina].uv = (esquinas[k][0] + 2.0, 1.0 - esquinas[k][1]) if esquinas else (0.0, 0.0)

    def _poner_camuflaje(self, malla):
        """La orilla izquierda de la textura es blanca: ahí va todo lo que no es tela."""
        capa = malla.uv_layers.new(name="UV")
        for cara in malla.polygons:
            r, g, b = self.colores[cara.index][:3]
            for esquina in cara.loop_indices:
                x, y, z = (c / self.camuflaje for c in self.vertices[malla.loops[esquina].vertex_index])
                if r == 0.0 and g == b:
                    # Según hacia dónde mira la cara, para que el dibujo no se estire.
                    nx, nz, ny = (abs(c) for c in cara.normal)
                    a, alto = (z, x + 0.7) if ny > max(nx, nz) else (z, y) if nx > nz else (x, y)
                    capa.data[esquina].uv = (0.54 + 0.42 * a, 0.04 + 0.42 * alto)
                else:
                    capa.data[esquina].uv = (0.03, 0.5)

    def _poner_materia(self, malla):
        """Para las unidades: camuflaje de su bando, metal y vidrio en la primera capa; luz y polvo en la segunda."""
        capa = malla.uv_layers.new(name="UV")
        extra = malla.uv_layers.new(name="Luz")
        a_blender = A_BLENDER.to_3x3()
        luces = self._luz_de_rincones(malla) if self.rincones else {}
        for cara in malla.polygons:
            tinte = self.colores[cara.index][:3]
            r, g, b = tinte
            normal = a_blender.inverted() @ cara.normal
            for esquina in cara.loop_indices:
                punto = self.vertices[malla.loops[esquina].vertex_index]
                x, y, z = (c / self.camuflaje for c in punto)
                if r == 0.0 and g == b:
                    nx, ny, nz = (abs(c) for c in normal)
                    a, alto = (z, x + 0.7) if ny > max(nx, nz) else (z, y) if nx > nz else (x, y)
                    # Media hoja para cada bando.
                    v = min(max(0.04 + 0.42 * alto, 0.004), 0.996)
                    capa.data[esquina].uv = (min(max(0.54 + 0.42 * a, 0.09), 0.995), (v + self.ejercito) / 2)
                else:
                    renglon = RENGLON_METAL if tinte in self.metales else RENGLON_VIDRIO if tinte in self.vidrios \
                        else RENGLON_BLANDO if self._es_blando(tinte) else RENGLON_MATE
                    capa.data[esquina].uv = (0.03, renglon)
                polvo = 0.0
                # El color del bando va siempre limpio: es lo que lo identifica.
                if self.polvo and tinte not in (BANDO[:3], BANDO_OSCURO[:3]):
                    bajo, alto, cuanto = self.polvo
                    polvo = cuanto * min(max((alto - punto.y) / (alto - bajo), 0.0), 1.0)
                    if normal.y > 0.6:
                        polvo = max(polvo, cuanto * 0.35)
                extra.data[esquina].uv = (luces.get(esquina, 1.0), polvo)

    def _luz_de_rincones(self, malla):
        """Cuánta luz llega a cada esquina: los huecos y las uniones quedan oscuros."""
        def grupo(hueso):
            return self.grupos.get(hueso, 0)
        de_cara = [grupo(self.huesos[c[0]]) for c in self.caras]
        arboles = {}
        for cual in set(de_cara):
            arboles[cual] = BVHTree.FromPolygons([v.co for v in malla.vertices],
                                                 [c for c, g in zip(self.caras, de_cara) if g == cual])
        hechos, luces = {}, {}
        for cara in malla.polygons:
            n = cara.normal
            lado = n.orthogonal().normalized()
            base = Matrix((lado, n.cross(lado), n)).transposed()
            for esquina in cara.loop_indices:
                v = malla.loops[esquina].vertex_index
                clave = (de_cara[cara.index], tuple(round(c, 3) for c in malla.vertices[v].co), tuple(round(c, 1) for c in n))
                if clave not in hechos:
                    # Un poco hacia el centro de la cara: justo en la orilla, la pieza vecina taparía todo.
                    p = malla.vertices[v].co.lerp(cara.center, 0.12) + n * 0.004
                    tapa = 0.0
                    for rayo in RAYOS:
                        choca = arboles[clave[0]].ray_cast(p, base @ rayo, self.rincones)
                        if choca[0]:
                            tapa += (1.0 - choca[3] / self.rincones) * rayo.z * 2.0
                    hechos[clave] = max(1.0 - max(tapa / len(RAYOS) - 0.06, 0.0), 0.36)
                luces[esquina] = hechos[clave]
        return luces

    def _suavizar(self, malla):
        """Redondea lo curvo y deja vivas las aristas."""
        malla.polygons.foreach_set("use_smooth", [True] * len(malla.polygons))
        malla.set_sharp_from_angle(angle=math.radians(47))

    def objeto(self, nombre, padre=None, lugar=(0, 0, 0)):
        malla = bpy.data.meshes.new(nombre)
        malla.from_pydata([A_BLENDER @ v for v in self.vertices], [], self.caras)
        capa = malla.color_attributes.new("Color", 'FLOAT_COLOR', 'CORNER')
        for cara in malla.polygons:
            for esquina in cara.loop_indices:
                factor = 1.0
                if self.sombra:
                    bajo, alto, minimo = self.sombra
                    y = self.vertices[malla.loops[esquina].vertex_index].y
                    factor = minimo + (1.0 - minimo) * min(max((y - bajo) / (alto - bajo), 0.0), 1.0)
                capa.data[esquina].color = (*tono(self.colores[cara.index], factor),
                                            0.0 if self.pared else FILO if self.ejercito is not None and cara.index in self.filos else 1.0)
        if self.ejercito is not None:
            self._poner_materia(malla)
            self._suavizar(malla)
        elif self.anuncios:
            self._poner_anuncios(malla)
        elif any(c[0] == 0.0 and c[1] == c[2] and c[1] > 0.5 for c in self.colores):
            self._poner_camuflaje(malla)
        malla.validate()
        nodo = bpy.data.objects.new(nombre, malla)
        bpy.context.scene.collection.objects.link(nodo)
        nodo.location = A_BLENDER @ Vector(lugar)
        nodo.parent = padre
        for hueso in sorted({h for h in self.huesos if h}):
            grupo = nodo.vertex_groups.new(name=hueso)
            grupo.add([i for i, h in enumerate(self.huesos) if h == hueso], 1.0, 'REPLACE')
        triangulos = sum(len(c) - 2 for c in self.caras)
        print("MODELO %s: %d triángulos" % (nombre, triangulos))
        return nodo


def de_vehiculo(ejercito, camuflaje=2.4):
    """Malla lista para una pieza de vehículo."""
    m = Malla()
    m.ejercito, m.camuflaje, m.rincones = ejercito, camuflaje, 0.55
    m.polvo = (0.15, 1.15, 0.75 if ejercito == INTERIOR else 0.5)
    return m


def marca(nombre, lugar, padre=None):
    """Un punto con nombre, por ejemplo la boca de un cañón."""
    nodo = bpy.data.objects.new(nombre, None)
    bpy.context.scene.collection.objects.link(nodo)
    nodo.location = A_BLENDER @ Vector(lugar)
    nodo.parent = padre
    return nodo


def exportar(ruta, animado=False, camuflaje=False):
    destino = os.path.join(RAIZ, "arte", ruta)
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=destino, export_format='GLB', export_yup=True, export_materials='NONE',
        export_vertex_color='ACTIVE', export_texcoords=camuflaje, export_animations=animado,
        export_animation_mode='NLA_TRACKS', export_force_sampling=True, export_skins=animado,
        export_def_bones=False, export_optimize_animation_size=True)
    print("EXPORTADO", ruta)
