class_name VistaUnidades
extends Node3D
## Dibuja las unidades de la simulación y los anillos de las seleccionadas.

const RAPIDEZ_GIRO := 12.0
const DURACION_CUERPO := 25.0
const COLOR_ANILLO := Color(0.55, 1.0, 0.75, 0.9)

var _modelos: Dictionary[int, ModeloUnidad] = {}
var _anillos: Dictionary[int, MeshInstance3D] = {}
var _malla_anillo: TorusMesh


func _ready() -> void:
	_malla_anillo = TorusMesh.new()
	_malla_anillo.inner_radius = 0.48
	_malla_anillo.outer_radius = 0.58
	_malla_anillo.rings = 24
	_malla_anillo.ring_segments = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = COLOR_ANILLO
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.render_priority = 9
	_malla_anillo.material = material


## "fraccion" es cuánto falta, de 0 a 1, para el siguiente tick.
## Los enemigos que el jugador no ve no se dibujan.
func actualizar(simulacion: Simulacion, facciones: Array[DatosFaccion], elegidas: Seleccion,
		fraccion: float, delta: float) -> void:
	for unidad in simulacion.unidades:
		if not _modelos.has(unidad.id):
			_crear(unidad, facciones[unidad.bando].color)
		var modelo := _modelos[unidad.id]
		modelo.visible = la_ve_el_jugador(simulacion, unidad)
		var lugar := lugar_visible(unidad, fraccion)
		modelo.position = Vector3(lugar.x, 0.0, lugar.y)
		var frente := _frente(simulacion, unidad)
		var giro := atan2(-frente.x, -frente.y)
		modelo.rotation.y = lerp_angle(modelo.rotation.y, giro, 1.0 - exp(-RAPIDEZ_GIRO * delta))
		modelo.agachar(_se_agacha(simulacion, unidad))
		modelo.animar(unidad.posicion.distance_to(unidad.posicion_anterior)
			* Simulacion.TICKS_POR_SEGUNDO, delta)
		_anillos[unidad.id].visible = elegidas.contiene(unidad.id)


## Quita de la vista a quien murió, dejando su cuerpo un rato.
func dar_de_baja(id: int) -> void:
	var modelo: ModeloUnidad = _modelos.get(id)
	if modelo == null:
		return
	_modelos.erase(id)
	_anillos[id].queue_free()
	_anillos.erase(id)
	if not modelo.visible:
		modelo.queue_free()
		return
	modelo.caer()
	get_tree().create_timer(DURACION_CUERPO).timeout.connect(modelo.queue_free)


func modelo_de(id: int) -> ModeloUnidad:
	return _modelos.get(id)


static func la_ve_el_jugador(simulacion: Simulacion, unidad: Unidad) -> bool:
	return unidad.bando == 0 or simulacion.es_visible(unidad)


## Quieto tras un muro bajo o clavado por el fuego. Tras una casa sigue de pie.
func _se_agacha(simulacion: Simulacion, unidad: Unidad) -> bool:
	return not unidad.camina() and (unidad.esta_suprimida() or simulacion.mapa.mejor_cobertura(
		Vector2i(unidad.posicion.floor())) == MapaSim.Cobertura.BAJA)


## Mira a quien le dispara; si no dispara, hacia donde camina.
func _frente(simulacion: Simulacion, unidad: Unidad) -> Vector2:
	var blanco := simulacion.punto_de_mira(unidad.objetivo, unidad.posicion)
	if blanco != Vector2.INF and (not unidad.camina() or unidad.datos.arma.dispara_en_marcha):
		return blanco - unidad.posicion
	return unidad.mirando


## Dónde se ve la unidad ahora mismo, entre el tick anterior y el actual.
static func lugar_visible(unidad: Unidad, fraccion: float) -> Vector2:
	return unidad.posicion_anterior.lerp(unidad.posicion, fraccion)


func _crear(unidad: Unidad, color: Color) -> void:
	var modelo: ModeloUnidad = unidad.datos.modelo.instantiate()
	modelo.pintar(color)
	modelo.rotation.y = atan2(-unidad.mirando.x, -unidad.mirando.y)
	add_child(modelo)
	_modelos[unidad.id] = modelo
	var anillo := MeshInstance3D.new()
	anillo.mesh = _malla_anillo
	anillo.scale.y = 0.2
	anillo.position.y = 0.04
	anillo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	modelo.add_child(anillo)
	_anillos[unidad.id] = anillo
