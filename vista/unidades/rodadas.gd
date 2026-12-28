class_name Rodadas
extends Node3D
## Lo que dejan los vehículos al pasar: el polvo que levantan y la marca de sus llantas u
## orugas en la tierra. Las marcas se quedan toda la partida; al llenarse, la más vieja deja
## su lugar. Solo dibuja. En los mapas nevados la marca la pinta Invierno.

const MARCAS := 12000
## Metros de cada marca.
const LARGO := 0.9
const ALTURA := 0.02
const ANCHO_LLANTA := 0.3
const ANCHO_ORUGA := 0.44
## Un camino muy usado deja de juntar marcas: así alcanzan para toda la partida.
const POR_LUGAR := 5
const LUGAR := 0.75
## Qué tanto se marca y cuánto polvo sale de cada terreno. Los que no están no dan nada.
const TIERRAS: Dictionary[MapaSim.Celda, Vector2] = {
	MapaSim.Celda.SUELO: Vector2(1.0, 0.55),
	MapaSim.Celda.CAMINO: Vector2(0.85, 1.0),
	MapaSim.Celda.PATIO: Vector2(0.35, 0.35),
	MapaSim.Celda.ASFALTO: Vector2(0.3, 0.3),
	MapaSim.Celda.ESCOMBRO: Vector2(0.0, 0.9),
}
const COLOR_MARCA := Color(0.105, 0.078, 0.05)
const COLOR_POLVO := Color(0.68, 0.57, 0.41)
const COLOR_CALLE := Color(0.56, 0.54, 0.5)
const COLOR_NIEVE := Color(0.86, 0.9, 0.96)
const GRANOS := 1200
## Metros por segundo desde los que se levanta polvo.
const DESDE := 1.2
## Metros que avanza entre una bocanada y otra.
const PAUSA := 0.45

var _mapa: MapaSim
var _marcas := MultiMesh.new()
var _puestas := 0
var _usados: Dictionary[Vector2i, int] = {}
## Dónde puso cada vehículo su última marca y cuánto lleva desde su última bocanada.
var _ultimas: Dictionary[int, Vector2] = {}
var _faltan: Dictionary[int, float] = {}
var _polvo := GPUParticles3D.new()


func _init() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_texture = _dibujar_huella()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 1.0
	# Debajo de los cráteres.
	material.render_priority = -6
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE
	plano.material = material
	_marcas.transform_format = MultiMesh.TRANSFORM_3D
	_marcas.use_colors = true
	_marcas.mesh = plano
	_marcas.instance_count = MARCAS
	_marcas.visible_instance_count = 0
	_marcas.custom_aabb = AABB(Vector3(-500, -5, -500), Vector3(1500, 50, 1500))
	var suelo := MultiMeshInstance3D.new()
	suelo.multimesh = _marcas
	suelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(suelo)
	var humo := ShaderMaterial.new()
	humo.shader = preload("res://vista/efectos/humo.gdshader")
	humo.set_shader_parameter(&"hoja", preload("res://arte/texturas/humo.png"))
	humo.render_priority = 4
	var bocanada := QuadMesh.new()
	bocanada.size = Vector2(3, 3)
	bocanada.material = humo
	var proceso := ShaderMaterial.new()
	proceso.shader = preload("res://vista/efectos/polvo.gdshader")
	_polvo.process_material = proceso
	_polvo.draw_pass_1 = bocanada
	_polvo.amount = GRANOS
	_polvo.lifetime = 1.9
	_polvo.emitting = false
	_polvo.local_coords = false
	_polvo.custom_aabb = AABB(Vector3(-500, -5, -500), Vector3(1500, 50, 1500))
	_polvo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_polvo)


func preparar(mapa: MapaSim) -> void:
	_mapa = mapa


func marcas() -> int:
	return _marcas.visible_instance_count


func actualizar(simulacion: Simulacion, unidades: VistaUnidades, delta: float) -> void:
	_polvo.speed_scale = 0.0 if delta <= 0.0 else Ritmo.valor
	if delta <= 0.0:
		return
	for unidad in simulacion.unidades:
		if not unidad.datos.es_vehiculo:
			continue
		var modelo := unidades.modelo_de(unidad.id) as ModeloVehiculo
		if modelo == null or not modelo.visible:
			# Al volver a verlo no se traza una marca desde donde se perdió.
			_ultimas.erase(unidad.id)
			continue
		_marcar(unidad, modelo)
		_empolvar(unidad, modelo, delta)


func _marcar(unidad: Unidad, modelo: ModeloVehiculo) -> void:
	var va := Vector2(modelo.position.x, modelo.position.z)
	var antes: Vector2 = _ultimas.get_or_add(unidad.id, va)
	var paso := va - antes
	var largo := paso.length()
	if largo < LARGO:
		return
	_ultimas[unidad.id] = va
	var medio := (antes + va) / 2.0
	var se_marca := _tierra(medio).x
	if se_marca <= 0.0 or _mapa.nieve or largo > LARGO * 4.0:
		return
	var de_lado := paso.orthogonal() / largo
	var forma := Basis(Vector3.UP, atan2(-paso.x, -paso.y)).scaled_local(Vector3(
		ANCHO_ORUGA if unidad.datos.oruga else ANCHO_LLANTA, 1.0, largo * 1.08))
	for lado: float in [-modelo.via, modelo.via]:
		var lugar := medio + de_lado * lado
		var donde := Vector2i((lugar / LUGAR).floor())
		var hay: int = _usados.get(donde, 0)
		if hay >= POR_LUGAR:
			continue
		_usados[donde] = hay + 1
		var cual := _puestas % MARCAS
		# Cada una un poco más arriba que la anterior, para que no parpadeen al encimarse.
		_marcas.set_instance_transform(cual, Transform3D(forma, Vector3(lugar.x, ALTURA + (cual % 200) * 0.00005, lugar.y)))
		_marcas.set_instance_color(cual, Color(COLOR_MARCA, se_marca))
		_puestas += 1
	_marcas.visible_instance_count = mini(_puestas, MARCAS)


## El polvo sale de las ruedas de atrás, o de las de adelante si va en reversa.
func _empolvar(unidad: Unidad, modelo: ModeloVehiculo, delta: float) -> void:
	var rapidez := unidad.posicion.distance_to(unidad.posicion_anterior) * Simulacion.TICKS_POR_SEGUNDO
	if rapidez < DESDE:
		return
	var falta: float = _faltan.get(unidad.id, 0.0) - rapidez * delta
	_faltan[unidad.id] = falta
	if falta > 0.0:
		return
	_faltan[unidad.id] = PAUSA * randf_range(0.7, 1.3)
	var lugar := Vector2(modelo.position.x, modelo.position.z)
	var cuanto := 0.8 if _mapa.nieve else _tierra(lugar).y
	if cuanto <= 0.0:
		return
	var tono := COLOR_NIEVE if _mapa.nieve else COLOR_CALLE \
		if _mapa.tipo(Vector2i(lugar.floor())) in [MapaSim.Celda.ASFALTO, MapaSim.Celda.PATIO, MapaSim.Celda.ESCOMBRO] else COLOR_POLVO
	var fuerza := cuanto * clampf((rapidez - DESDE) / 3.5, 0.3, 1.0)
	var marcha := unidad.marcha()
	var atras := lugar - marcha * 1.7
	for lado: float in [-1.0, 1.0]:
		var de := atras + marcha.orthogonal() * lado * modelo.via * randf_range(0.6, 1.1)
		_polvo.emit_particle(Transform3D(Basis(), Vector3(de.x, 0.25, de.y)),
			Vector3(-marcha.x * 0.7 + randf_range(-0.4, 0.4), randf_range(0.25, 0.7), -marcha.y * 0.7 + randf_range(-0.4, 0.4)),
			Color(tono, 0.9 * fuerza), Color(lerpf(0.65, 1.3, fuerza), 0.0, 0.0, 0.0),
			GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY | GPUParticles3D.EMIT_FLAG_COLOR | GPUParticles3D.EMIT_FLAG_CUSTOM)


func _tierra(lugar: Vector2) -> Vector2:
	return TIERRAS.get(_mapa.tipo(Vector2i(lugar.floor())), Vector2.ZERO)


## El dibujo de una llanta: tacos en diagonal que se juntan al centro, con las orillas gastadas.
static func _dibujar_huella() -> ImageTexture:
	var imagen := Image.create_empty(32, 96, true, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 32:
			var orilla := absf(x - 15.5) / 15.5
			var taco := fposmod(y + absf(x - 15.5) * 0.55, 12.0)
			var alfa := 0.72 if taco < 6.5 else 0.34
			alfa *= 1.0 - smoothstep(0.72, 1.0, orilla)
			# Las puntas se desvanecen: así una marca se une con la que sigue.
			alfa *= smoothstep(0.0, 7.0, y) * smoothstep(0.0, 7.0, 95 - y)
			imagen.set_pixel(x, y, Color(1.0, 1.0, 1.0, alfa))
	imagen.generate_mipmaps()
	return ImageTexture.create_from_image(imagen)
