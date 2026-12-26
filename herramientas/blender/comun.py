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

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
BANDO = (1.0, 0.0, 1.0)
BANDO_OSCURO = (0.65, 0.0, 0.65)
# Otra marca: tela o lámina con camuflaje, del tono de uniforme de cada bando.
TELA = (0.0, 1.0, 1.0)
TELA_OSCURA = (0.0, 0.78, 0.78)
TELA_CLARA = (0.0, 0.9, 0.9)
OCTAGONO = [(1, 0.5), (0.6, 1), (-0.6, 1), (-1, 0.5), (-1, -0.5), (-0.6, -1), (0.6, -1), (1, -0.5)]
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
        self.huesos = []
        self.hueso = None
        self.marco = Matrix()
        # Cuánto se oscurece la parte baja: (altura desde, altura hasta, factor).
        self.sombra = None
        # Pared encalada: el juego la descascara. Se guarda como alfa 0.
        self.pared = False
        # Metros a la redonda que abarca el camuflaje.
        self.camuflaje = 1.0

    def pieza(self, puntos, caras, tinte, bisel=0.0):
        forma = bmesh.new()
        nuevos = [forma.verts.new(self.marco @ Vector(p)) for p in puntos]
        for cara in caras:
            forma.faces.new([nuevos[i] for i in cara])
        if bisel > 0.0:
            bmesh.ops.bevel(forma, geom=list(forma.edges), offset=bisel, segments=1,
                            affect='EDGES', profile=0.5, clamp_overlap=True)
        bmesh.ops.recalc_face_normals(forma, faces=forma.faces)
        inicio = len(self.vertices)
        forma.verts.index_update()
        for v in forma.verts:
            self.vertices.append(v.co.copy())
            self.huesos.append(self.hueso)
        for cara in forma.faces:
            self.caras.append([inicio + v.index for v in cara.verts])
            self.colores.append(tinte)
        forma.free()

    def _unir(self, anillos, tinte, bisel=0.0):
        n = len(anillos[0])
        puntos = [p for anillo in anillos for p in anillo]
        caras = [list(range(n)), [(len(anillos) - 1) * n + i for i in range(n)]]
        for k in range(len(anillos) - 1):
            for i in range(n):
                j = (i + 1) % n
                caras.append([k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i])
        self.pieza(puntos, caras, tinte, bisel)

    def anillos(self, niveles, lugar, tinte, bisel=0.0):
        """Octágonos horizontales apilados: (altura, medio ancho, medio fondo)."""
        x, y, z = lugar
        self._unir([[(x + a * px, y + h, z + f * pz) for px, pz in OCTAGONO]
                    for h, a, f in niveles], tinte, bisel)

    def tubo(self, desde, hasta, radio, radio_final, tinte, lados=8):
        desde, hasta = Vector(desde), Vector(hasta)
        eje = (hasta - desde).normalized()
        lado = eje.cross(Vector((1, 0, 0)) if abs(eje.x) < 0.8 else Vector((0, 1, 0))).normalized()
        otro = lado.cross(eje)
        angulos = [(i + 0.5) * math.tau / lados for i in range(lados)]
        self._unir([[c + (lado * math.cos(a) + otro * math.sin(a)) * r for a in angulos]
                    for c, r in ((desde, radio), (hasta, radio_final))], tinte)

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
                capa.data[esquina].color = (*tono(self.colores[cara.index], factor), 0.0 if self.pared else 1.0)
        if any(c[0] == 0.0 and c[1] == c[2] and c[1] > 0.5 for c in self.colores):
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
