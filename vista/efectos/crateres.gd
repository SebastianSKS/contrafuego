class_name Crateres
extends MultiMeshInstance3D
## Marcas que dejan las explosiones en el suelo. Se quedan toda la partida; al
## llenarse, la más vieja deja su lugar. Son adorno: no estorban ni dan cobertura.
## Los de antes de que llegaras no se borran.

const MAXIMO := 256
const ALTURA := 0.03
## Metros cuadrados de mapa por cada hoyo que ya estaba, y cuántos caben.
const TERRENO := 460.0
const VIEJOS := 420

var _puestos := 0
var _viejos := 0


func _init() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://vista/efectos/crater.gdshader")
	material.set_shader_parameter(&"hoja", preload("res://arte/texturas/crater.png"))
	# Debajo de los anillos de selección y del humo.
	material.render_priority = -5
	var plano := PlaneMesh.new()
	plano.size = Vector2(2, 2)
	plano.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = plano
	multimesh.instance_count = MAXIMO
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-500, -5, -500), Vector3(1500, 50, 1500))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func marcar(mapa: MapaSim, lugar: Vector2, radio: float) -> void:
	var celda := Vector2i(lugar.floor())
	if not mapa.contiene(celda) or mapa.tipo(celda) in [MapaSim.Celda.AGUA, MapaSim.Celda.PUENTE, MapaSim.Celda.VADO, MapaSim.Celda.HIELO]:
		return
	_poner(_viejos + _puestos % MAXIMO, lugar, radio, _puestos * 2.4)
	_puestos += 1
	multimesh.visible_instance_count = _viejos + mini(_puestos, MAXIMO)


## Los del bombardeo de antes: siempre los mismos en cada mapa. Hay que llamarla al empezar.
func sembrar(mapa: MapaSim) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = hash([mapa.ancho, mapa.alto, mapa.inicio_jugador])
	var sitios: Array[Vector3] = []
	for i in mini(int(mapa.ancho * mapa.alto / TERRENO), VIEJOS):
		var lugar := Vector2(azar.randf() * mapa.ancho, azar.randf() * mapa.alto)
		# Los grandes son pocos y vienen acompañados.
		var radio := lerpf(0.6, 2.5, pow(azar.randf(), 2.2))
		for cuantos in 1 + int(radio > 1.5) * azar.randi_range(1, 3):
			if _es_llano(mapa, lugar, radio):
				sitios.append(Vector3(lugar.x, radio, lugar.y))
			lugar += Vector2.from_angle(azar.randf() * TAU) * azar.randf_range(2.5, 7.0)
			radio *= azar.randf_range(0.45, 0.9)
	_viejos = sitios.size()
	multimesh.instance_count = _viejos + MAXIMO
	for i in _viejos:
		_poner(i, Vector2(sitios[i].x, sitios[i].z), sitios[i].y, i * 2.4)
	multimesh.visible_instance_count = _viejos


## Si el hoyo cabe sin meterse a una casa ni al agua.
static func _es_llano(mapa: MapaSim, lugar: Vector2, radio: float) -> bool:
	for lado: Vector2 in [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var celda := Vector2i((lugar + lado * radio * 0.8).floor())
		if not mapa.contiene(celda) or not mapa.tipo(celda) in [MapaSim.Celda.SUELO, MapaSim.Celda.CAMINO, MapaSim.Celda.ASFALTO, MapaSim.Celda.PATIO]:
			return false
	return true


## Cada uno un poco más arriba que el anterior, para que no parpadeen al encimarse.
func _poner(cual: int, lugar: Vector2, radio: float, giro: float) -> void:
	multimesh.set_instance_transform(cual, Transform3D(Basis(Vector3.UP, giro).scaled(Vector3(radio, 1.0, radio)),
		Vector3(lugar.x, ALTURA + cual * 0.00005, lugar.y)))


## Los que se han abierto en la partida.
func cuantos() -> int:
	return multimesh.visible_instance_count - _viejos


func viejos() -> int:
	return _viejos
