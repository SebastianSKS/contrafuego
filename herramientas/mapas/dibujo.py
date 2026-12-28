"""Dibuja mapas con texto. Todo lo que se pone aparece también en el lugar opuesto:
así los dos bandos tienen siempre el mismo terreno."""
import os
import random

CARPETA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "datos", "mapas")


class Mapa:
    def __init__(self, fondo, semilla, lado=128):
        self.lado = lado
        self.celdas = [[fondo] * lado for _ in range(lado)]
        self.adornos = {}
        self.azar = random.Random(semilla)

    def en(self, x, y):
        return self.celdas[y][x]

    def rellenar(self, simbolo, x, y, ancho, alto, solo_sobre=None):
        for j in range(y, y + alto):
            for i in range(x, x + ancho):
                if solo_sobre is None or self.celdas[j][i] in solo_sobre:
                    self.celdas[j][i] = simbolo
                    self.celdas[self.lado - 1 - j][self.lado - 1 - i] = simbolo

    def adorno(self, pieza, x, z, giro=0):
        """Solo dibujo. El centro va en metros y el giro, en grados."""
        lista = self.adornos.setdefault(pieza, [])
        for nuevo in ((x, z, giro % 360), (self.lado - x, self.lado - z, (giro + 180) % 360)):
            if nuevo not in lista:
                lista.append(nuevo)

    def sembrar(self, simbolo, cuantos, x, y, ancho, alto, sobre, aire=1):
        """Reparte al azar, sin tapar pasos: deja libre todo alrededor."""
        puestos = 0
        for _ in range(cuantos * 40):
            i, j = self.azar.randrange(x, x + ancho), self.azar.randrange(y, y + alto)
            cerca = [self.celdas[b][a] for b in range(max(j - aire, 0), min(j + aire + 1, self.lado))
                     for a in range(max(i - aire, 0), min(i + aire + 1, self.lado))]
            if all(c in sobre for c in cerca):
                self.rellenar(simbolo, i, j, 1, 1)
                puestos += 1
                if puestos == cuantos:
                    return

    def guardar(self, archivo, nombre, descripcion, inicio, puesto, tamano_puesto, puntos, arboles=(), mar=False, marcas="", zonas=(), clima=""):
        def par(clase, p):
            return "%s(%s)" % (clase, ", ".join("%g" % v for v in p))
        for x, y in list(puntos):
            opuesto = (self.lado - x, self.lado - y)
            if opuesto not in puntos:
                puntos.append(opuesto)
        lineas = ['[gd_resource type="Resource" script_class="DatosMapa" format=3]', "",
                  '[ext_resource type="Script" path="res://datos/mapas/datos_mapa.gd" id="1"]',
                  *(['[ext_resource type="Resource" path="res://datos/climas/%s.tres" id="clima"]' % clima] if clima else []), "", "[resource]",
                  'script = ExtResource("1")', 'nombre = "%s"' % nombre, 'descripcion = "%s"' % descripcion,
                  "inicio_jugador = " + par("Vector2i", inicio),
                  "inicio_enemigo = " + par("Vector2i", (self.lado - 1 - inicio[0], self.lado - 1 - inicio[1])),
                  "puesto_jugador = " + par("Vector2i", puesto),
                  "puesto_enemigo = " + par("Vector2i", (self.lado - puesto[0] - tamano_puesto, self.lado - puesto[1] - tamano_puesto)),
                  "puntos_suministro = " + par("PackedVector2Array", [v for p in puntos for v in p])]
        if zonas:
            # Las del modo por zonas: nombre y centro.
            lineas.append("zonas = Dictionary[String, Vector2]({\n%s\n})" % ",\n".join(
                '"%s": %s' % (n, par("Vector2", c)) for n, c in zonas))
        if arboles:
            lineas.append("arboles = PackedStringArray(%s)" % ", ".join('"%s"' % a for a in arboles))
        if clima:
            lineas.append('clima = ExtResource("clima")')
        if mar:
            lineas.append("mar = true")
        if marcas:
            lineas.append('marcas = "%s"' % marcas)
        if self.adornos:
            lineas.append("adornos = Dictionary[String, PackedVector3Array]({\n%s\n})" % ",\n".join(
                '"%s": %s' % (pieza, par("PackedVector3Array", [v for p in lista for v in p]))
                for pieza, lista in self.adornos.items()))
        lineas.append("filas = PackedStringArray(\n%s)" % ",\n".join('"%s"' % "".join(f) for f in self.celdas))
        with open(os.path.join(CARPETA, archivo), "w", encoding="utf8", newline="\n") as salida:
            salida.write("\n".join(lineas) + "\n")
