class_name VistaMapa
extends Node3D
## Dibuja un MapaSim. Solo lo lee: el terreno manda y esto lo representa.

const Celda := MapaSim.Celda

## Qué hay en cada celda, para suelo.gdshader: R tierra, G pasto, B cemento.
## Tierra y cemento a la vez son las tablas del puente. A = 0 es agua.
const PASTO := Color(0, 1, 0)
const TIERRA := Color(1, 0, 0)
const CEMENTO := Color(0, 0, 1)
const PUENTE := Color(1, 0, 1)
const ARBOLES: Array[String] = ["arbol_pino", "arbol_pino", "arbol_roble", "arbol_roble", "arbol_roble", "arbol_roble",
	"arbol_roble", "arbol_alamo", "arbol_alamo", "arbol_pino", "arbol_jacaranda", "arbol_quemado"]
## Cuánto suelo se dibuja más allá del borde, para no ver el vacío.
const EXTRA := 150.0

var casas: VistaCasas

var _piezas := PiezasMapa.new()


func dibujar(mapa: MapaSim) -> void:
	for hijo in get_children():
		hijo.queue_free()
	_suelo(mapa)
	_muros(mapa.rectangulos(Celda.MURO_BAJO), "sacos")
	_muros(mapa.rectangulos(Celda.MURO_ALTO), "muro")
	_arboles(mapa)
	_piezas.volcar(self)
	casas = VistaCasas.new()
	add_child(casas)
	casas.preparar(mapa)


func _suelo(mapa: MapaSim) -> void:
	var imagen := Image.create_empty(mapa.ancho, mapa.alto, false, Image.FORMAT_RGBA8)
	for y in mapa.alto:
		for x in mapa.ancho:
			var celda := Vector2i(x, y)
			imagen.set_pixel(x, y, CEMENTO if _es_banqueta(mapa, celda) else _color_de(mapa.tipo(celda)))
	var material := ShaderMaterial.new()
	material.shader = preload("res://vista/mapa/suelo.gdshader")
	material.set_shader_parameter(&"terreno", ImageTexture.create_from_image(imagen))
	material.set_shader_parameter(&"tamano", Vector2(mapa.ancho, mapa.alto))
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
			return TIERRA
		Celda.PUENTE:
			return PUENTE
		Celda.AGUA:
			return Color(PASTO, 0.0)
		Celda.EDIFICIO, Celda.MURO_ALTO:
			return CEMENTO
		_:
			return PASTO


## Un tramo de un metro por celda, girado a lo largo del muro.
func _muros(zonas: Array[Rect2i], pieza: String) -> void:
	for zona in zonas:
		var giro := PI / 2.0 if zona.size.y > zona.size.x else 0.0
		for y in range(zona.position.y, zona.end.y):
			for x in range(zona.position.x, zona.end.x):
				_piezas.poner(pieza, Transform3D(Basis(Vector3.UP, giro), Vector3(x + 0.5, 0.0, y + 0.5)))


func _arboles(mapa: MapaSim) -> void:
	for y in mapa.alto:
		for x in mapa.ancho:
			if mapa.tipo(Vector2i(x, y)) != Celda.ARBOL:
				continue
			var variante := VistaCasas.variante_de(Vector2i(x, y))
			var escala := 0.8 + (variante % 100) / 200.0
			# Pinos y robles revueltos, con alguna jacaranda en flor y algún quemado.
			var pieza: String = ARBOLES[variante / 100 % ARBOLES.size()]
			_piezas.poner(pieza, Transform3D(Basis(Vector3.UP, variante % 6).scaled(Vector3.ONE * escala),
				Vector3(x + 0.5, 0.0, y + 0.5)), Color.WHITE.darkened((variante / 1000 % 5) * 0.045))
