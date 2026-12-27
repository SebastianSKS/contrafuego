class_name Invierno
extends Node3D
## Lo que hace la nieve en pantalla: luz fría, copos y huellas de quien pasa.
## Solo dibuja: que en ella se ande más despacio lo decide MapaSim.

const LUZ := Color(0.9, 0.94, 1.0)
const FUERZA_LUZ := 1.35
const CIELO := Color(0.66, 0.75, 0.9)
const FUERZA_CIELO := 0.55
## Puntos por metro del dibujo de las huellas.
const DETALLE := 4
## Metros que se avanza entre una pisada y otra.
const ZANCADA := 0.55
const HUELLA_VEHICULO := 0.3
## Del centro de un vehículo a cada rodada.
const RODADA := 0.95
## Segundos entre un envío a la tarjeta gráfica y otro.
const INTERVALO := 0.15
const COPOS := 900
const ALTO_COPOS := 26.0

var _imagen: Image
var _textura: ImageTexture
var _ultimas: Dictionary[int, Vector2] = {}
var _lados: Dictionary[int, float] = {}
var _sucia := false
var _reloj := 0.0
var _copos := GPUParticles3D.new()


## Pinta de nieve casas, muros y árboles, o los deja como siempre.
static func cubrir(si: bool) -> void:
	RenderingServer.global_shader_parameter_set(&"nieve", 1.0 if si else 0.0)


func preparar(mapa: MapaSim, suelo: VistaMapa, sol: DirectionalLight3D, ambiente: Environment) -> void:
	sol.light_color = LUZ
	sol.light_energy = FUERZA_LUZ
	ambiente.ambient_light_color = CIELO
	ambiente.ambient_light_energy = FUERZA_CIELO
	_imagen = Image.create_empty(mapa.ancho * DETALLE, mapa.alto * DETALLE, false, Image.FORMAT_L8)
	_textura = ImageTexture.create_from_image(_imagen)
	suelo.poner_huellas(_textura)
	var forma := ParticleProcessMaterial.new()
	forma.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	forma.emission_box_extents = Vector3(45, 2, 45)
	forma.direction = Vector3(0.4, -1, 0.2)
	forma.spread = 12.0
	forma.initial_velocity_min = 3.0
	forma.initial_velocity_max = 4.5
	forma.gravity = Vector3.ZERO
	forma.turbulence_enabled = true
	forma.turbulence_noise_strength = 0.6
	forma.scale_min = 0.6
	forma.scale_max = 1.3
	var copo := QuadMesh.new()
	copo.size = Vector2(0.09, 0.09)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1, 1, 1, 0.75)
	copo.material = material
	_copos.process_material = forma
	_copos.draw_pass_1 = copo
	_copos.amount = COPOS
	_copos.lifetime = 7.0
	_copos.preprocess = 7.0
	_copos.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 50, 120))
	_copos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_copos)


## "hacia" es el punto del suelo que mira la cámara.
func actualizar(simulacion: Simulacion, hacia: Vector2, delta: float) -> void:
	_copos.position = Vector3(hacia.x, ALTO_COPOS, hacia.y)
	for unidad in simulacion.unidades:
		if unidad.dentro or not VistaUnidades.la_ve_el_jugador(simulacion, unidad):
			# Al volver a verlo no se traza una línea desde donde se perdió.
			_ultimas.erase(unidad.id)
			continue
		var antes: Vector2 = _ultimas.get(unidad.id, unidad.posicion)
		var paso := unidad.posicion - antes
		if paso.length() < (HUELLA_VEHICULO if unidad.datos.es_vehiculo else ZANCADA):
			if not _ultimas.has(unidad.id):
				_ultimas[unidad.id] = unidad.posicion
			continue
		_ultimas[unidad.id] = unidad.posicion
		var de_lado := paso.normalized().orthogonal()
		if unidad.datos.es_vehiculo:
			for lado: float in [-RODADA, RODADA]:
				_pisar(unidad.posicion + de_lado * lado, 2)
		else:
			_lados[unidad.id] = -_lados.get(unidad.id, 1.0)
			_pisar(unidad.posicion + de_lado * 0.16 * _lados[unidad.id], 1)
	_reloj += delta
	if _sucia and _reloj >= INTERVALO:
		_reloj = 0.0
		_sucia = false
		_textura.update(_imagen)


func _pisar(lugar: Vector2, tamano: int) -> void:
	_imagen.fill_rect(Rect2i(Vector2i(lugar * DETALLE), Vector2i(tamano, tamano)), Color.WHITE)
	_sucia = true


func pisado(lugar: Vector2) -> bool:
	return _imagen.get_pixelv(Vector2i(lugar * DETALLE)).r > 0.5
