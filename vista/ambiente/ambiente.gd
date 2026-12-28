class_name Ambiente
extends Node3D
## Pone en pantalla el clima de un lugar: el sol, el tono de la imagen, la bruma, el viento, los
## charcos y lo que cae del cielo. Solo dibuja.

const NUBLADO: DatosClima = preload("res://datos/climas/nublado.tres")
const NEVADO: DatosClima = preload("res://datos/climas/nevado.tres")
## Metros a la redonda en que caen gotas, pavesas y copos, y de qué tan alto.
const ALCANCE := 46.0
const ALTO := 24.0

var clima: DatosClima
var _caen: Array[GPUParticles3D] = []


## El de ese mapa. Sin uno propio, cielo cerrado, o nieve si está nevado.
static func clima_de(datos: DatosMapa) -> DatosClima:
	return datos.clima if datos.clima else NEVADO if datos.nieve else NUBLADO


func preparar(nuevo: DatosClima, sol: DirectionalLight3D, entorno: Environment, niebla: NieblaGuerra) -> void:
	clima = nuevo
	sol.light_color = clima.sol
	sol.light_energy = clima.fuerza_sol
	sol.shadow_opacity = clima.sombra
	sol.rotation_degrees = Vector3(-clima.altura_sol, clima.rumbo_sol, 0.0)
	entorno.ambient_light_color = clima.cielo
	entorno.ambient_light_energy = clima.fuerza_cielo
	entorno.tonemap_exposure = clima.exposicion
	entorno.adjustment_contrast = clima.contraste
	entorno.adjustment_saturation = clima.saturacion
	entorno.adjustment_color_correction = _curva()
	niebla.poner_bruma(clima.bruma, clima.color_bruma, clima.viento)
	RenderingServer.global_shader_parameter_set(&"mojado", clima.mojado)
	RenderingServer.global_shader_parameter_set(&"lluvia", float(clima.gotas > 0))
	RenderingServer.global_shader_parameter_set(&"viento", clima.viento)
	if clima.gotas:
		_caer(clima.gotas, 1.3, Vector2(0.018, 0.85), Color(0.75, 0.8, 0.85, 0.2), 21.0, 0.0)
	if clima.pavesas:
		_caer(clima.pavesas, 11.0, Vector2(0.075, 0.05), Color(0.12, 0.115, 0.11, 0.9), 1.5, 0.9)
	if clima.copos:
		_caer(clima.copos, 7.0, Vector2(0.12, 0.12), Color(0.93, 0.95, 1.0, 0.75), 3.6, 0.6)


## Lo oscuro tira a un color y lo claro a otro, de forma pareja.
func _curva() -> GradientTexture1D:
	var tonos := Gradient.new()
	tonos.remove_point(1)
	for i in 9:
		var t := i / 8.0
		var tinte := clima.oscuros.lerp(clima.claros, t)
		var tono := Color(clampf(t * tinte.r, 0.0, 1.0), clampf(t * tinte.g, 0.0, 1.0), clampf(t * tinte.b, 0.0, 1.0))
		if i == 0:
			tonos.set_color(0, tono)
		else:
			tonos.add_point(t, tono)
	var curva := GradientTexture1D.new()
	curva.gradient = tonos
	return curva


## Algo que cae alrededor de lo que se mira. "revuelto" es cuánto lo mueve el aire; lo que cae
## derecho se estira hacia donde va.
func _caer(cuantos: int, dura: float, talla: Vector2, color: Color, rapidez: float, revuelto: float) -> void:
	var forma := ParticleProcessMaterial.new()
	forma.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	forma.emission_box_extents = Vector3(ALCANCE, 2.0, ALCANCE)
	forma.direction = Vector3(clima.viento.x * 0.6, -1.0, clima.viento.y * 0.6)
	forma.spread = 14.0 if revuelto else 1.5
	forma.initial_velocity_min = rapidez * 0.8
	forma.initial_velocity_max = rapidez * 1.2
	forma.gravity = Vector3.ZERO
	forma.scale_min = 0.55
	forma.scale_max = 1.3
	forma.turbulence_enabled = revuelto > 0.0
	forma.turbulence_noise_strength = revuelto
	forma.particle_flag_align_y = revuelto == 0.0
	var cuadro := QuadMesh.new()
	cuadro.size = talla
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if revuelto:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.albedo_color = color
	if revuelto:
		material.albedo_texture = copo()
	material.render_priority = 4
	cuadro.material = material
	var nuevas := GPUParticles3D.new()
	nuevas.process_material = forma
	nuevas.draw_pass_1 = cuadro
	nuevas.amount = cuantos
	nuevas.lifetime = dura
	nuevas.preprocess = dura
	nuevas.visibility_aabb = AABB(Vector3(-ALCANCE - 15.0, -40, -ALCANCE - 15.0), Vector3(ALCANCE * 2.0 + 30.0, 50, ALCANCE * 2.0 + 30.0))
	nuevas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nuevas)
	_caen.append(nuevas)


## Una motita de orillas suaves.
static func copo() -> GradientTexture2D:
	var tonos := Gradient.new()
	tonos.set_color(0, Color.WHITE)
	tonos.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	tonos.set_offset(0, 0.35)
	var dibujo := GradientTexture2D.new()
	dibujo.gradient = tonos
	dibujo.fill = GradientTexture2D.FILL_RADIAL
	dibujo.fill_from = Vector2(0.5, 0.5)
	dibujo.fill_to = Vector2(0.5, 0.0)
	dibujo.width = 16
	dibujo.height = 16
	return dibujo


## "hacia" es el punto del suelo que mira la cámara. Con delta 0, en pausa, todo queda en el aire.
func actualizar(hacia: Vector2, delta: float) -> void:
	for grupo in _caen:
		grupo.position = Vector3(hacia.x, ALTO, hacia.y)
		grupo.speed_scale = 0.0 if delta <= 0.0 else Ritmo.valor
