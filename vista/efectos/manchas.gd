class_name Manchas
extends MultiMeshInstance3D
## La sangre que queda en el suelo. Al llenarse, la más vieja deja su lugar. Es solo dibujo.

const MAXIMO := 900
## De esos, los que se guardan para salpicaduras: hay tantas que borrarían los charcos.
const PARA_TIROS := 360
## Encima de los cráteres y debajo de los anillos de selección.
const ALTURA := 0.046
## De la hoja: desde cuál y cuántos dibujos hay de cada cosa.
const CHARCOS := Vector2i(0, 6)
const SALPICADURAS := Vector2i(6, 4)
const REVENTONES := Vector2i(10, 3)
const RASTROS := Vector2i(13, 3)
## Segundos que tarda en crecer el charco de un muerto y el de un herido.
const DE_MUERTO := 11.0
const DE_HERIDO := 34.0
## Metros que se arrastra a alguien entre una huella y otra.
const PASO := 0.75
const SIN_SANGRE: Array[MapaSim.Celda] = [MapaSim.Celda.AGUA, MapaSim.Celda.PUENTE, MapaSim.Celda.VADO, MapaSim.Celda.EDIFICIO, MapaSim.Celda.ESCOMBRO]

## Lo decide el jugador en las opciones.
static var se_ven := true

## De charcos y rastros, y de salpicaduras.
var _puestas: Array[int] = [0, 0]
var _reloj := 0.0
var _material := ShaderMaterial.new()
## Por dónde iba el rastro de cada herido que llevan a rastras.
var _rastros: Dictionary[int, Vector2] = {}


func _init() -> void:
	_material.shader = preload("res://vista/efectos/manchas.gdshader")
	_material.set_shader_parameter(&"hoja", preload("res://arte/texturas/manchas.png"))
	_material.render_priority = -4
	var plano := PlaneMesh.new()
	plano.size = Vector2(2, 2)
	plano.material = _material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = plano
	multimesh.instance_count = MAXIMO
	for i in MAXIMO:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	multimesh.custom_aabb = AABB(Vector3(-500, -5, -500), Vector3(1500, 50, 1500))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func actualizar(delta: float) -> void:
	_reloj += delta
	_material.set_shader_parameter(&"reloj", _reloj)
	visible = se_ven


func cuantas() -> int:
	return mini(_puestas[0], MAXIMO - PARA_TIROS) + mini(_puestas[1], PARA_TIROS)


## Lo que sale por el otro lado de un tiro. "hacia" es a dónde iba la bala.
func salpicar(mapa: MapaSim, lugar: Vector2, hacia: Vector2) -> void:
	var largo := randf_range(0.42, 0.85)
	_poner(mapa, lugar + hacia * largo * 0.8, SALPICADURAS, hacia.angle() + randf_range(-0.25, 0.25), Vector2(largo, largo * randf_range(0.6, 1.0)), 0.0, 1.0)


## El charco que crece debajo de alguien.
func charco(mapa: MapaSim, lugar: Vector2, radio: float, tarda: float) -> void:
	_poner(mapa, lugar, CHARCOS, randf() * TAU, Vector2.ONE * radio, tarda, randf_range(0.82, 0.95))


## Donde a alguien lo mató una explosión.
func reventar(mapa: MapaSim, lugar: Vector2, radio: float) -> void:
	_poner(mapa, lugar, REVENTONES, randf() * TAU, Vector2.ONE * radio, 0.0, 1.0)


## Lo que va dejando un herido al que llevan a rastras.
func arrastrar(mapa: MapaSim, id: int, lugar: Vector2) -> void:
	if not _rastros.has(id):
		_rastros[id] = lugar
	var desde := _rastros[id]
	if desde.distance_to(lugar) < PASO:
		return
	_rastros[id] = lugar
	_poner(mapa, (desde + lugar) * 0.5, RASTROS, desde.angle_to_point(lugar), Vector2(PASO * 0.62, 0.34), 0.0, 1.0)


func _poner(mapa: MapaSim, lugar: Vector2, dibujos: Vector2i, giro: float, talla: Vector2, tarda: float, llega: float) -> void:
	var celda := Vector2i(lugar.floor())
	if not mapa.contiene(celda) or mapa.tipo(celda) in SIN_SANGRE:
		return
	var de_tiro := int(dibujos == SALPICADURAS)
	var cual := MAXIMO - PARA_TIROS + _puestas[1] % PARA_TIROS if de_tiro else _puestas[0] % (MAXIMO - PARA_TIROS)
	# Cada una un poco más arriba que la anterior, para que no parpadeen al encimarse.
	var forma := Basis(Vector3.UP, -giro) * Basis.from_scale(Vector3(talla.x, 1.0, talla.y))
	multimesh.set_instance_transform(cual, Transform3D(forma, Vector3(lugar.x, ALTURA + cual * 0.00003, lugar.y)))
	multimesh.set_instance_custom_data(cual, Color(dibujos.x + randi() % dibujos.y, _reloj, tarda, llega))
	_puestas[de_tiro] += 1
