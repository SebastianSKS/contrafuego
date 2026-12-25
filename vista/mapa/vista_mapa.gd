class_name VistaMapa
extends Node3D
## Dibuja un MapaSim. Solo lo lee: el terreno manda y esto lo representa.

const Celda := MapaSim.Celda

const COLOR_SUELO := Color("6f7d4e")
const COLOR_CAMINO := Color("a08c68")
const COLOR_PUENTE := Color("8a6d4c")
const COLOR_CIMIENTO := Color("77705f")
const COLOR_BANQUETA := Color("948f82")
const COLOR_AFUERA := Color("39422f")
const COLORES_FACHADA: Array[Color] = [Color("cf8494"), Color("d9b45c"), Color("e0d6be"), Color("7f9cbb"),
	Color("b8675a"), Color("92ad7e"), Color("a98fb6"), Color("d8cdb4")]
const COLORES_GUARDAPOLVO: Array[Color] = [Color("8a3b36"), Color("3f5876"), Color("6b5a48"), Color("55703f")]

const COLORES_POSTIGO: Array[Color] = [Color("5c7a86"), Color("7a4a3a"), Color("5f7350")]
const ARBOLES: Array[String] = ["arbol_pino", "arbol_pino", "arbol_roble", "arbol_roble", "arbol_alamo", "arbol_jacaranda"]
## Cada bando tiene sus marcas, y llenan el lado de la ciudad más cercano a su base.
const MARCAS: Array[String] = ["comercio_litoral_%d", "comercio_interior_%d"]
const MARCAS_POR_BANDO := 4
const FIGURAS := preload("res://arte/entorno/entorno.glb")
## Cuánto suelo se dibuja más allá del borde, para no ver el vacío.
const EXTRA := 150.0

## Copias por dibujar de cada pieza: [sitio, tinte].
var _piezas: Dictionary[String, Array] = {}


func dibujar(mapa: MapaSim) -> void:
	for hijo in get_children():
		hijo.queue_free()
	_suelo(mapa)
	_muros(rectangulos(mapa, Celda.MURO_BAJO), "sacos")
	_muros(rectangulos(mapa, Celda.MURO_ALTO), "muro")
	_edificios(mapa, rectangulos(mapa, Celda.EDIFICIO))
	_arboles(mapa)
	_volcar()


## Junta las celdas de un tipo en rectángulos sin solaparse. Así un edificio
## se dibuja como una casa y no como decenas de celdas.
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
			var celda := Vector2i(x, y)
			imagen.set_pixel(x, y, COLOR_BANQUETA if _es_banqueta(mapa, celda) else _color_de(mapa.tipo(celda)))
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


## El metro de suelo libre que rodea a cada casa.
func _es_banqueta(mapa: MapaSim, celda: Vector2i) -> bool:
	if mapa.tipo(celda) != Celda.SUELO:
		return false
	for y in range(-1, 2):
		for x in range(-1, 2):
			var vecina := celda + Vector2i(x, y)
			if mapa.contiene(vecina) and mapa.tipo(vecina) == Celda.EDIFICIO:
				return true
	return false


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


## Un tramo de un metro por celda, girado a lo largo del muro.
func _muros(zonas: Array[Rect2i], pieza: String) -> void:
	for zona in zonas:
		var giro := PI / 2.0 if zona.size.y > zona.size.x else 0.0
		for y in range(zona.position.y, zona.end.y):
			for x in range(zona.position.x, zona.end.x):
				_poner(pieza, Transform3D(Basis(Vector3.UP, giro), Vector3(x + 0.5, 0.0, y + 0.5)))


## Casas de pueblo con las marcas de la guerra. Todo sale de la posición: la
## ciudad se ve igual cada vez que se abre.
func _edificios(mapa: MapaSim, zonas: Array[Rect2i]) -> void:
	for zona in zonas:
		var variante := _variante(zona.position)
		var pisos := 1 + variante % 2
		var altura := pisos * 2.9 + 0.3
		var fachada := COLORES_FACHADA[variante / 11 % COLORES_FACHADA.size()]
		_poner("casa_muro", _estirado(Rect2(zona), 0.0, altura), fachada)
		# El guardapolvo: la franja baja pintada de otro color.
		_poner("casa_zocalo", _estirado(Rect2(zona).grow(0.05), 0.0, 0.95),
			COLORES_GUARDAPOLVO[variante / 5 % COLORES_GUARDAPOLVO.size()])
		_fachadas(zona, pisos, variante, MARCAS[lado_de(mapa, zona)])
		if variante / 3 % 4 == 0:
			_techo(zona, altura, fachada, variante)
		else:
			_azotea(zona, altura, fachada, variante)


## El bando cuya base queda más cerca.
static func lado_de(mapa: MapaSim, zona: Rect2i) -> int:
	var centro := zona.get_center()
	return int(centro.distance_squared_to(mapa.inicio_enemigo) < centro.distance_squared_to(mapa.inicio_jugador))


## Un hueco cada dos metros en las cuatro caras. En medio de las dos largas,
## la puerta o un comercio.
func _fachadas(zona: Rect2i, pisos: int, variante: int, marcas: String) -> void:
	var postigo := COLORES_POSTIGO[variante / 7 % COLORES_POSTIGO.size()]
	for lado in 4:
		var ancho := zona.size.x if lado % 2 == 0 else zona.size.y
		var es_larga := (ancho == maxi(zona.size.x, zona.size.y))
		var huecos := ancho / 2
		for piso in pisos:
			for i in huecos:
				var sitio := _en_pared(zona, lado, (i - (huecos - 1) / 2.0) * 2.0)
				var suerte := absi(hash([zona.position, lado, piso, i])) % 100
				if piso == 0 and es_larga and i == huecos / 2:
					_poner("casa_puerta" if suerte < 35 else marcas % (suerte % MARCAS_POR_BANDO + 1), sitio)
					continue
				var al_suelo := sitio
				sitio.origin.y = piso * 2.9 + 1.75
				if suerte < 9:
					_poner("boquete", sitio)
					_poner("escombro", al_suelo)
				elif suerte < 24:
					_poner("ventana_tapiada", sitio)
				elif suerte < 38:
					_poner("ventana_quemada", sitio)
				else:
					_poner("casa_ventana", sitio)
					if piso == 0:
						_poner("casa_reja", sitio)
					elif suerte < 75:
						_poner("casa_postigos", sitio, postigo)
				if suerte % 3 == 0 and i < huecos - 1:
					_poner("esquirlas", sitio.translated_local(Vector3(1.0, 0.5 - suerte % 7 * 0.15, 0.0)))


func _techo(zona: Rect2i, altura: float, fachada: Color, variante: int) -> void:
	var a_lo_ancho := zona.size.x > zona.size.y or (zona.size.x == zona.size.y and variante % 5 < 3)
	var largo := maxf(zona.size.x, zona.size.y)
	var corto := minf(zona.size.x, zona.size.y)
	var alto := corto * 0.3
	var centro := Rect2(zona).get_center()
	var forma := Basis(Vector3.UP, 0.0 if a_lo_ancho else PI / 2.0) \
		* Basis.from_scale(Vector3(largo + 0.7, alto, corto + 0.9))
	var sitio := Transform3D(forma, Vector3(centro.x, altura, centro.y))
	_poner("casa_techo", sitio)
	_poner("casa_hastial", sitio, fachada)
	var chimenea := sitio * Vector3(0.28 if variante % 2 else -0.28, 0.0, 0.2)
	_poner("casa_chimenea", Transform3D(Basis(), Vector3(chimenea.x, altura + alto * 0.45, chimenea.z)))


func _azotea(zona: Rect2i, altura: float, fachada: Color, variante: int) -> void:
	_poner("azotea_piso", _estirado(Rect2(zona).grow(-0.1), altura, 1.0))
	for lado in 4:
		var ancho := zona.size.x if lado % 2 == 0 else zona.size.y
		for i in ancho:
			var sitio := _en_pared(zona, lado, i - (ancho - 1) / 2.0)
			sitio.origin.y = altura
			_poner("azotea_pretil_roto" if absi(hash([zona.position, lado, i])) % 6 == 0 else "azotea_pretil",
				sitio, fachada)
	var centro := Rect2(zona).get_center()
	var arriba := altura + 0.1
	var esquina := Vector2(zona.size) / 2.0 - Vector2(0.9, 0.9)
	_poner("azotea_tinaco", Transform3D(Basis(), Vector3(centro.x - esquina.x, arriba, centro.y - esquina.y)))
	for lado: Vector2 in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var lugar := centro + (esquina + Vector2(0.5, 0.5)) * lado
		_poner("azotea_varillas", Transform3D(Basis(), Vector3(lugar.x, arriba, lugar.y)))
	if variante / 13 % 3 == 0:
		_poner("azotea_reventada", Transform3D(Basis(Vector3.UP, variante % 6), Vector3(centro.x + 0.6, arriba, centro.y + 0.3)))
	else:
		_poner("azotea_tendedero", Transform3D(Basis(Vector3.UP, 0.3), Vector3(centro.x, arriba, centro.y + 0.9)))


## Un punto de la pared, a "corrido" metros de su centro, mirando hacia afuera.
func _en_pared(zona: Rect2i, lado: int, corrido: float) -> Transform3D:
	var giro := Basis(Vector3.UP, lado * PI / 2.0)
	var centro := Rect2(zona).get_center()
	var hondo := (zona.size.y if lado % 2 == 0 else zona.size.x) / 2.0
	return Transform3D(giro, Vector3(centro.x, 0.0, centro.y) + giro * Vector3(corrido, 0.0, hondo))


func _arboles(mapa: MapaSim) -> void:
	for y in mapa.alto:
		for x in mapa.ancho:
			if mapa.tipo(Vector2i(x, y)) != Celda.ARBOL:
				continue
			var variante := _variante(Vector2i(x, y))
			var escala := 0.8 + (variante % 100) / 200.0
			# Pinos y robles revueltos, con alguna jacaranda en flor.
			var pieza: String = ARBOLES[variante / 100 % ARBOLES.size()]
			_poner(pieza, Transform3D(Basis(Vector3.UP, variante % 6).scaled(Vector3.ONE * escala),
				Vector3(x + 0.5, 0.0, y + 0.5)), Color.WHITE.darkened((variante / 1000 % 5) * 0.045))


## Variación fija por posición: el mapa se ve igual cada vez que se abre.
func _variante(celda: Vector2i) -> int:
	return absi(hash(celda))


## Una pieza de 1 x 1 x 1 estirada sobre una zona.
func _estirado(zona: Rect2, base: float, altura: float) -> Transform3D:
	var centro := zona.get_center()
	return Transform3D(Basis.from_scale(Vector3(zona.size.x, altura, zona.size.y)),
		Vector3(centro.x, base, centro.y))


func _poner(pieza: String, sitio: Transform3D, tinte := Color.WHITE) -> void:
	if not _piezas.has(pieza):
		_piezas[pieza] = []
	_piezas[pieza].append([sitio, tinte])


## Dibuja todas las copias de cada pieza en una sola orden a la tarjeta gráfica.
func _volcar() -> void:
	for pieza in _piezas:
		var grupo := MultiMesh.new()
		grupo.transform_format = MultiMesh.TRANSFORM_3D
		grupo.use_colors = true
		grupo.mesh = Figuras.malla(FIGURAS, pieza)
		grupo.instance_count = _piezas[pieza].size()
		for i in _piezas[pieza].size():
			grupo.set_instance_transform(i, _piezas[pieza][i][0])
			grupo.set_instance_color(i, _piezas[pieza][i][1])
		var nodo := MultiMeshInstance3D.new()
		nodo.name = pieza
		nodo.multimesh = grupo
		add_child(nodo)
	_piezas.clear()
