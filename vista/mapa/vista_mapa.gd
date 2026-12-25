class_name VistaMapa
extends Node3D
## Dibuja un MapaSim. Solo lo lee: el terreno manda y esto lo representa.

const Celda := MapaSim.Celda

const COLOR_SUELO := Color("6f7d4e")
const COLOR_CAMINO := Color("a08c68")
const COLOR_PUENTE := Color("8a6d4c")
const COLOR_CIMIENTO := Color("77705f")
const COLOR_AFUERA := Color("39422f")
const COLOR_SACOS := Color("b59f72")
const COLOR_MURO := Color("8f8c84")
const COLOR_TECHO := Color("8a5a44")
const COLOR_VENTANA := Color("2b3338")
const COLOR_TRONCO := Color("5b4634")
const COLOR_HOJAS := Color("4d6b3c")
const COLORES_FACHADA: Array[Color] = [Color("c9b892"), Color("b7a58a"), Color("a9a79c")]

const ALTO_SACOS := 1.0
const ALTO_MURO := 2.6
## Cuánto suelo se dibuja más allá del borde, para no ver el vacío.
const EXTRA := 150.0


func dibujar(mapa: MapaSim) -> void:
	for hijo in get_children():
		hijo.queue_free()
	_suelo(mapa)
	_bloques(rectangulos(mapa, Celda.MURO_BAJO), ALTO_SACOS, COLOR_SACOS)
	_bloques(rectangulos(mapa, Celda.MURO_ALTO), ALTO_MURO, COLOR_MURO)
	_edificios(rectangulos(mapa, Celda.EDIFICIO))
	_arboles(mapa)


## Junta las celdas de un tipo en rectángulos sin solaparse. Así un edificio
## se dibuja como una pieza y no como decenas de cubos.
static func rectangulos(mapa: MapaSim, tipo: MapaSim.Celda) -> Array[Rect2i]:
	var usadas: Dictionary[Vector2i, bool] = {}
	var libre := func(celda: Vector2i) -> bool:
		return mapa.contiene(celda) and mapa.tipo(celda) == tipo and not usadas.has(celda)
	var resultado: Array[Rect2i] = []
	for y in mapa.alto:
		for x in mapa.ancho:
			if not libre.call(Vector2i(x, y)):
				continue
			var ancho := 1
			while libre.call(Vector2i(x + ancho, y)):
				ancho += 1
			var alto := 1
			while range(ancho).all(func(i: int) -> bool: return libre.call(Vector2i(x + i, y + alto))):
				alto += 1
			for j in alto:
				for i in ancho:
					usadas[Vector2i(x + i, y + j)] = true
			resultado.append(Rect2i(x, y, ancho, alto))
	return resultado


func _suelo(mapa: MapaSim) -> void:
	var imagen := Image.create_empty(mapa.ancho, mapa.alto, false, Image.FORMAT_RGBA8)
	for y in mapa.alto:
		for x in mapa.ancho:
			imagen.set_pixel(x, y, _color_de(mapa.tipo(Vector2i(x, y))))
	var material := ShaderMaterial.new()
	material.shader = preload("res://vista/mapa/suelo.gdshader")
	material.set_shader_parameter(&"terreno", ImageTexture.create_from_image(imagen))
	material.set_shader_parameter(&"tamano", Vector2(mapa.ancho, mapa.alto))
	material.set_shader_parameter(&"color_afuera", COLOR_AFUERA)
	var plano := PlaneMesh.new()
	plano.size = Vector2(mapa.ancho + EXTRA * 2.0, mapa.alto + EXTRA * 2.0)
	plano.material = material
	var suelo := MeshInstance3D.new()
	suelo.mesh = plano
	suelo.position = Vector3(mapa.ancho / 2.0, 0.0, mapa.alto / 2.0)
	suelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(suelo)


func _color_de(tipo: MapaSim.Celda) -> Color:
	match tipo:
		Celda.CAMINO:
			return COLOR_CAMINO
		Celda.PUENTE:
			return COLOR_PUENTE
		Celda.AGUA:
			return Color(COLOR_SUELO, 0.0)
		Celda.EDIFICIO, Celda.MURO_ALTO:
			return COLOR_CIMIENTO
		_:
			return COLOR_SUELO


func _bloques(zonas: Array[Rect2i], altura: float, color: Color) -> void:
	var piezas: Array[Transform3D] = []
	for zona in zonas:
		piezas.append(_caja(Rect2(zona), 0.0, altura))
	_repetir(BoxMesh.new(), color, piezas)


func _edificios(zonas: Array[Rect2i]) -> void:
	var techos: Array[Transform3D] = []
	var ventanas: Array[Transform3D] = []
	var fachadas: Array[Array] = []
	for _color in COLORES_FACHADA:
		var lista: Array[Transform3D] = []
		fachadas.append(lista)
	for zona in zonas:
		var variante := _variante(zona.position)
		var pisos := 1 + variante % 2
		var altura := pisos * 2.9 + 0.3
		fachadas[variante % fachadas.size()].append(_caja(Rect2(zona), 0.0, altura))
		techos.append(_caja(Rect2(zona).grow(0.25), altura, 0.35))
		for piso in pisos:
			_ventanas(zona, piso * 2.9 + 1.7, ventanas)
	for i in fachadas.size():
		_repetir(BoxMesh.new(), COLORES_FACHADA[i], fachadas[i])
	_repetir(BoxMesh.new(), COLOR_TECHO, techos)
	_repetir(BoxMesh.new(), COLOR_VENTANA, ventanas)


## Una ventana cada dos metros en las cuatro caras.
func _ventanas(zona: Rect2i, altura: float, ventanas: Array[Transform3D]) -> void:
	for i in range(1, zona.size.x, 2):
		for y: int in [zona.position.y, zona.end.y]:
			ventanas.append(Transform3D(Basis.from_scale(Vector3(0.9, 1.1, 0.1)),
				Vector3(zona.position.x + i, altura, y)))
	for i in range(1, zona.size.y, 2):
		for x: int in [zona.position.x, zona.end.x]:
			ventanas.append(Transform3D(Basis.from_scale(Vector3(0.1, 1.1, 0.9)),
				Vector3(x, altura, zona.position.y + i)))


func _arboles(mapa: MapaSim) -> void:
	var troncos: Array[Transform3D] = []
	var copas: Array[Transform3D] = []
	for y in mapa.alto:
		for x in mapa.ancho:
			if mapa.tipo(Vector2i(x, y)) != Celda.ARBOL:
				continue
			var variante := _variante(Vector2i(x, y))
			var escala := 0.8 + (variante % 100) / 200.0
			var forma := Basis(Vector3.UP, variante % 6).scaled(Vector3.ONE * escala)
			var sitio := Vector3(x + 0.5, 0.0, y + 0.5)
			troncos.append(Transform3D(forma, sitio + Vector3.UP * 0.6 * escala))
			copas.append(Transform3D(forma, sitio + Vector3.UP * 2.1 * escala))
			copas.append(Transform3D(forma.scaled(Vector3(0.7, 0.8, 0.7)), sitio + Vector3.UP * 3.3 * escala))
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.14
	tronco.bottom_radius = 0.2
	tronco.height = 1.2
	tronco.radial_segments = 6
	tronco.rings = 0
	var copa := CylinderMesh.new()
	copa.top_radius = 0.0
	copa.bottom_radius = 1.15
	copa.height = 2.2
	copa.radial_segments = 7
	copa.rings = 0
	_repetir(tronco, COLOR_TRONCO, troncos)
	_repetir(copa, COLOR_HOJAS, copas)


## Variación fija por posición: el mapa se ve igual cada vez que se abre.
func _variante(celda: Vector2i) -> int:
	return absi(hash(celda))


func _caja(zona: Rect2, base: float, altura: float) -> Transform3D:
	var centro := zona.get_center()
	return Transform3D(Basis.from_scale(Vector3(zona.size.x, altura, zona.size.y)),
		Vector3(centro.x, base + altura / 2.0, centro.y))


## Dibuja muchas copias de una malla en una sola orden a la tarjeta gráfica.
func _repetir(malla: PrimitiveMesh, color: Color, sitios: Array) -> void:
	if sitios.is_empty():
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	malla.material = material
	var grupo := MultiMesh.new()
	grupo.transform_format = MultiMesh.TRANSFORM_3D
	grupo.mesh = malla
	grupo.instance_count = sitios.size()
	for i in sitios.size():
		grupo.set_instance_transform(i, sitios[i])
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = grupo
	add_child(nodo)
