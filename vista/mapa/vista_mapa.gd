class_name VistaMapa
extends Node3D
## Dibuja un MapaSim. Solo lo lee: el terreno manda y esto lo representa.

const Celda := MapaSim.Celda

## Qué hay en cada celda, para suelo.gdshader: R tierra, G pasto, B cemento.
## Tierra y cemento a la vez son las tablas del puente; pasto y cemento, asfalto.
## A = 0 es agua.
const PASTO := Color(0, 1, 0)
const TIERRA := Color(1, 0, 0)
const CEMENTO := Color(0, 0, 1)
const PUENTE := Color(1, 0, 1)
const ASFALTO := Color(0, 1, 1)
## Un puente caído: agua baja, con los pedazos encima.
const VADO := Color(1, 0, 0, 0.3)
const LARGO_CONTENEDOR := 6
## Metros que mide el anuncio de una barda pintada.
const LARGO_BARDA := 6
## Candidatos con barda pintada: "barda_campana_<número>_<tramo>". De los muros largos, uno
## de cada cuántos es de campaña y uno de cada cuántos se queda solo con la cal.
const CAMPANAS := 3
const ENTRE_CAMPANAS := 5
const ENTRE_ENCALADAS := 4
const COLORES_CONTENEDOR: Array[Color] = [Color("8f3f31"), Color("3d6478"), Color("5d6b48"), Color("a07a35"),
	Color("8b8f8e"), Color("6d4a3a"), Color("35525a")]
## Cada cuántos metros de muelle hay una bita para amarrar.
const ENTRE_BITAS := 6
## Cuánto suelo se dibuja más allá del borde, para no ver el vacío.
const EXTRA := 150.0

var casas: VistaCasas
var destrozos: VistaDestrozos

var _piezas := PiezasMapa.new()
## Lo que se puede romper: celda -> [pieza, sitio, tinte, número de copia].
var _rompibles: Dictionary[Vector2i, Array] = {}
var _imagen: Image
var _textura: ImageTexture
var _material_suelo: ShaderMaterial


## "datos" trae el aspecto. Sin él, el de un pueblo de tierra adentro.
func dibujar(mapa: MapaSim, datos := DatosMapa.new()) -> void:
	for hijo in get_children():
		hijo.queue_free()
	_rompibles.clear()
	Invierno.cubrir(datos.nieve)
	_suelo(mapa, datos.mar)
	if datos.mar:
		_muelles(mapa)
	_muros(mapa.rectangulos(Celda.MURO_BAJO), "sacos")
	_muros(mapa.rectangulos(Celda.MURO_ALTO), "muro", datos.marcas)
	_arboles(mapa, datos.arboles)
	for pieza in datos.adornos:
		for sitio in datos.adornos[pieza]:
			_piezas.poner(pieza, Transform3D(Basis(Vector3.UP, deg_to_rad(sitio.z)), Vector3(sitio.x, 0.0, sitio.y)))
	var lugares := _piezas.volcar(self)
	for celda in _rompibles:
		var copia := _rompibles[celda]
		_rompibles[celda] = copia.slice(0, 3) + lugares[copia[0]][copia[3]]
	destrozos = VistaDestrozos.new()
	add_child(destrozos)
	destrozos.preparar(self, _rompibles)
	casas = VistaCasas.new()
	add_child(casas)
	casas.preparar(mapa, datos.marcas)


func _suelo(mapa: MapaSim, mar: bool) -> void:
	_imagen = Image.create_empty(mapa.ancho, mapa.alto, false, Image.FORMAT_RGBA8)
	var colores: Dictionary[MapaSim.Celda, Color] = {}
	for tipo: Celda in Celda.values():
		colores[tipo] = _color_de(tipo)
	for y in mapa.alto:
		for x in mapa.ancho:
			_imagen.set_pixel(x, y, colores[mapa.tipo(Vector2i(x, y))])
	# La banqueta: el metro de suelo libre que rodea a cada casa.
	for casa in mapa.casas:
		var orilla := casa.grow(1).intersection(Rect2i(0, 0, mapa.ancho, mapa.alto))
		for y in range(orilla.position.y, orilla.end.y):
			for x in range(orilla.position.x, orilla.end.x):
				if mapa.tipo(Vector2i(x, y)) == Celda.SUELO:
					_imagen.set_pixel(x, y, CEMENTO)
	var material := ShaderMaterial.new()
	material.shader = preload("res://vista/mapa/suelo.gdshader")
	_textura = ImageTexture.create_from_image(_imagen)
	material.set_shader_parameter(&"terreno", _textura)
	material.set_shader_parameter(&"tamano", Vector2(mapa.ancho, mapa.alto))
	material.set_shader_parameter(&"mar", float(mar))
	material.set_shader_parameter(&"nevado", float(mapa.nieve))
	_material_suelo = material
	material.set_shader_parameter(&"detalle", preload("res://arte/texturas/suelo.png"))
	material.set_shader_parameter(&"desgaste", preload("res://arte/texturas/desgaste.png"))
	var plano := PlaneMesh.new()
	plano.size = Vector2(mapa.ancho + EXTRA * 2.0, mapa.alto + EXTRA * 2.0)
	plano.material = material
	var suelo := MeshInstance3D.new()
	suelo.mesh = plano
	suelo.position = Vector3(mapa.ancho / 2.0, 0.0, mapa.alto / 2.0)
	suelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(suelo)


## Dónde está pisada la nieve: blanco es lo pisado.
func poner_huellas(huellas: Texture2D) -> void:
	_material_suelo.set_shader_parameter(&"huellas", huellas)


## Cambia de qué es el suelo en esas celdas.
func pintar(celdas: Array[Vector2i], color: Color) -> void:
	for celda in celdas:
		_imagen.set_pixelv(celda, color)
	_textura.update(_imagen)


func _poner_rompible(celda: Vector2i, pieza: String, sitio: Transform3D, tinte := Color.WHITE) -> void:
	_rompibles[celda] = [pieza, sitio, tinte, _piezas.cuantas(pieza)]
	_piezas.poner(pieza, sitio, tinte)


func _color_de(tipo: MapaSim.Celda) -> Color:
	match tipo:
		Celda.CAMINO:
			return TIERRA
		Celda.PUENTE:
			return PUENTE
		Celda.AGUA, Celda.HIELO:
			return Color(PASTO, 0.0)
		Celda.ASFALTO:
			return ASFALTO
		Celda.EDIFICIO, Celda.MURO_ALTO, Celda.PATIO, Celda.ESTORBO:
			return CEMENTO
		_:
			return PASTO


## Un tramo de un metro por celda, girado a lo largo del muro. Los que miden dos
## metros o más de ancho son contenedores.
## Algunos muros largos llevan propaganda. Con una familia de marcas que traiga bardas,
## de los demás casi todos llevan un anuncio.
func _muros(zonas: Array[Rect2i], pieza: String, marcas := "") -> void:
	var pintadas := 0
	for zona in zonas:
		if mini(zona.size.x, zona.size.y) > 1:
			_contenedores(zona)
			continue
		var giro := PI / 2.0 if zona.size.y > zona.size.x else 0.0
		var suerte := VistaCasas.variante_de(zona.position) / 17
		var larga := pieza == "muro" and maxi(zona.size.x, zona.size.y) >= LARGO_BARDA
		if larga and suerte % ENTRE_CAMPANAS == 0:
			_barda(zona, giro, "barda_campana_%d" % (suerte / ENTRE_CAMPANAS % CAMPANAS + 1))
			continue
		if larga and marcas in VistaCasas.CON_ANUNCIOS:
			if suerte % ENTRE_ENCALADAS == 0:
				_barda(zona, giro, "")
				continue
			_barda(zona, giro, "barda_%s_%d" % [marcas, pintadas % VistaCasas.MARCAS[marcas] + 1])
			pintadas += 1
			continue
		for y in range(zona.position.y, zona.end.y):
			for x in range(zona.position.x, zona.end.x):
				_poner_rompible(Vector2i(x, y), pieza, Transform3D(Basis(Vector3.UP, giro), Vector3(x + 0.5, 0.0, y + 0.5)))


## El anuncio va en medio, un tramo por celda, y lo que sobra del muro queda encalado.
func _barda(zona: Rect2i, giro: float, anuncio: String) -> void:
	var largo := maxi(zona.size.x, zona.size.y)
	var primero := (largo - LARGO_BARDA) / 2
	for i in largo:
		# Girada un cuarto de vuelta, la pieza avanza hacia -Z.
		var celda := zona.position + (Vector2i(i, 0) if giro == 0.0 else Vector2i(0, largo - 1 - i))
		var tramo := i - primero
		_poner_rompible(celda, "%s_%d" % [anuncio, tramo + 1] if anuncio and tramo >= 0 and tramo < LARGO_BARDA else "barda_encalada",
			Transform3D(Basis(Vector3.UP, giro), Vector3(celda.x + 0.5, 0.0, celda.y + 0.5)))


## Uno por cada seis metros, y a veces otro encima.
func _contenedores(zona: Rect2i) -> void:
	var a_lo_ancho := zona.size.x > zona.size.y
	var cuantos := maxi(zona.size.x, zona.size.y) / LARGO_CONTENEDOR
	for i in cuantos:
		var corrido := (i - (cuantos - 1) / 2.0) * LARGO_CONTENEDOR
		var centro := Rect2(zona).get_center() + (Vector2(corrido, 0) if a_lo_ancho else Vector2(0, corrido))
		var suerte := VistaCasas.variante_de(zona.position + Vector2i(i, 0))
		for nivel in 2 if suerte % 3 == 0 else 1:
			var giro := (0.0 if a_lo_ancho else PI / 2.0) + PI * (suerte / 7 % 2) + nivel * 0.05
			_piezas.poner("contenedor", Transform3D(Basis(Vector3.UP, giro), Vector3(centro.x, nivel * 2.46, centro.y)),
				COLORES_CONTENEDOR[(suerte / 13 + nivel * 3) % COLORES_CONTENEDOR.size()])


## La orilla de concreto donde el suelo firme da al mar.
func _muelles(mapa: MapaSim) -> void:
	for y in mapa.alto:
		for x in mapa.ancho:
			var celda := Vector2i(x, y)
			if not mapa.tipo(celda) in [Celda.PATIO, Celda.ASFALTO, Celda.SUELO, Celda.ARBOL, Celda.EDIFICIO, Celda.ESTORBO]:
				continue
			for lado in 4:
				# Al girar, el +Z de la pieza apunta a (seno, coseno).
				var giro := lado * PI / 2.0
				var afuera := Vector2(sin(giro), cos(giro)).round()
				var vecina := celda + Vector2i(afuera)
				if not mapa.contiene(vecina) or mapa.tipo(vecina) != Celda.AGUA:
					continue
				var orilla := Vector2(celda) + Vector2(0.5, 0.5) + afuera * 0.5
				_piezas.poner("muelle", Transform3D(Basis(Vector3.UP, giro), Vector3(orilla.x, 0.0, orilla.y)))
				if (x + y) % ENTRE_BITAS == 0:
					_piezas.poner("bita", Transform3D(Basis(Vector3.UP, giro), Vector3(orilla.x, 0.0, orilla.y)))


func _arboles(mapa: MapaSim, cuales: PackedStringArray) -> void:
	for y in mapa.alto:
		for x in mapa.ancho:
			if mapa.tipo(Vector2i(x, y)) != Celda.ARBOL:
				continue
			var variante := VistaCasas.variante_de(Vector2i(x, y))
			var escala := 0.8 + (variante % 100) / 200.0
			var pieza := cuales[variante / 100 % cuales.size()]
			_poner_rompible(Vector2i(x, y), pieza, Transform3D(Basis(Vector3.UP, variante % 6).scaled(Vector3.ONE * escala),
				Vector3(x + 0.5, 0.0, y + 0.5)), Color.WHITE.darkened((variante / 1000 % 5) * 0.045))
