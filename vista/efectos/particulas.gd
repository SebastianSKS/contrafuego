class_name Particulas
extends Node3D
## Humo, polvo, llamas, chispas y pedazos que saltan. Cada uno se suelta una vez y de ahí en
## adelante lo mueve la tarjeta de video: mientras dura no le cuesta nada al procesador. Si ya no
## caben más, los nuevos no salen.

const BOCANADAS := 3600
const PEDAZOS := 1600
const CHISPAS := 900
## Con esto Godot no las da por terminadas mientras alguna siga viva. Cada una lleva su cuenta.
const SIEMPRE := 36000.0
const TODO := GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_ROTATION_SCALE \
	| GPUParticles3D.EMIT_FLAG_VELOCITY | GPUParticles3D.EMIT_FLAG_COLOR | GPUParticles3D.EMIT_FLAG_CUSTOM

## Segundos que tarda en aparecer lo que se suelte de aquí en adelante. Quien lo cambie lo
## regresa a 0.
var espera := 0.0
## Cuántas de cada una se han soltado desde el principio.
var bocanadas := 0
var pedazos := 0
var chispas := 0

var _humo: GPUParticles3D
var _trozos: GPUParticles3D
var _brasas: GPUParticles3D


func _init() -> void:
	var hoja := QuadMesh.new()
	hoja.size = Vector2(2, 2)
	var humo := ShaderMaterial.new()
	humo.shader = preload("res://vista/efectos/humo.gdshader")
	humo.set_shader_parameter(&"hoja", preload("res://arte/texturas/bocanadas.png"))
	humo.render_priority = 5
	hoja.material = humo
	_humo = _crear(BOCANADAS, preload("res://vista/efectos/bocanada.gdshader"), hoja)
	# Las del fondo, primero.
	_humo.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	var trozo := _trozo()
	var opaco := StandardMaterial3D.new()
	opaco.vertex_color_use_as_albedo = true
	opaco.vertex_color_is_srgb = true
	opaco.roughness = 1.0
	trozo.surface_set_material(0, opaco)
	_trozos = _crear(PEDAZOS, preload("res://vista/efectos/pedazo.gdshader"), trozo)
	var raya := BoxMesh.new()
	var brilla := StandardMaterial3D.new()
	brilla.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brilla.vertex_color_use_as_albedo = true
	brilla.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	brilla.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	brilla.render_priority = 6
	raya.material = brilla
	_brasas = _crear(CHISPAS, preload("res://vista/efectos/chispa.gdshader"), raya)


## Un pedazo disparejo, como de un metro: un cubo con las esquinas corridas.
static func _trozo() -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	var esquinas: PackedVector3Array = []
	for i in 8:
		var punta := Vector3(i & 1, i >> 1 & 1, i >> 2 & 1) - Vector3.ONE * 0.5
		esquinas.append(punta * Vector3(azar.randf_range(0.45, 1.15), azar.randf_range(0.4, 1.1), azar.randf_range(0.45, 1.15)))
	var arma := SurfaceTool.new()
	arma.begin(Mesh.PRIMITIVE_TRIANGLES)
	arma.set_smooth_group(-1)
	for cara: Array in [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]:
		for i: int in [0, 1, 2, 0, 2, 3]:
			arma.add_vertex(esquinas[cara[i]])
	arma.generate_normals()
	return arma.commit()


func _crear(cuantas: int, mueve: Shader, malla: Mesh) -> GPUParticles3D:
	var grupo := GPUParticles3D.new()
	var proceso := ShaderMaterial.new()
	proceso.shader = mueve
	grupo.process_material = proceso
	grupo.draw_pass_1 = malla
	grupo.amount = cuantas
	grupo.lifetime = SIEMPRE
	grupo.fixed_fps = 0
	grupo.emitting = false
	grupo.local_coords = false
	grupo.custom_aabb = AABB(Vector3(-500, -5, -500), Vector3(1500, 60, 1500))
	grupo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grupo)
	return grupo


## Con delta 0, en pausa, todo se queda en el aire.
func actualizar(delta: float) -> void:
	for grupo: GPUParticles3D in [_humo, _trozos, _brasas]:
		grupo.speed_scale = 0.0 if delta <= 0.0 else Ritmo.valor


## Humo o polvo que va de un radio a otro mientras sube. "calor" de 0 a 1.3: empieza siendo fuego
## y se le acaba antes que el humo; arriba de 1.5 es un destello, que no deja humo. "impulso" es a dónde sale aventado y "frena", qué tan pronto se
## detiene. "edad", de 0 a 1, la suelta ya empezada.
func bocanada(lugar: Vector3, dura: float, color: Color, desde: float, hasta: float, sube := 0.0,
		calor := 0.0, impulso := Vector3.ZERO, frena := 2.5, edad := 0.0) -> void:
	bocanadas += 1
	_humo.emit_particle(Transform3D(Vector3(dura, desde, hasta), Vector3(frena, sube, 0.0), Vector3(edad, espera, 0.0), lugar),
		impulso, color, Color(calor, 0.0, 0.0, 0.0), TODO)


## Una lengua de fuego de ese alto, más o menos.
func llama(lugar: Vector3, dura: float, alto: float, sube := 0.4) -> void:
	bocanadas += 1
	_humo.emit_particle(Transform3D(Vector3(dura, alto * 0.24, alto * 0.36), Vector3(2.0, sube, 1.0), Vector3(0.0, espera, 0.0), lugar),
		Vector3.ZERO, Color.WHITE, Color(), TODO)


## Algo sólido que salta, gira y bota. "alargado" es lo largo entre lo ancho.
func pedazo(lugar: Vector3, velocidad: Vector3, tamano: float, color: Color, dura := 2.2, alargado := 1.0) -> void:
	pedazos += 1
	_trozos.emit_particle(Transform3D(Vector3(dura, tamano, alargado), Vector3.ZERO, Vector3(0.0, espera, 0.0), lugar),
		velocidad, color, Color(), TODO)


## Una raya de luz. "cae" es cuánto la jala el suelo.
func chispa(lugar: Vector3, velocidad: Vector3, dura := 0.35, grueso := 0.03, color := Color(3.2, 1.9, 0.7), cae := 12.0) -> void:
	chispas += 1
	_brasas.emit_particle(Transform3D(Vector3(dura, grueso, 0.035), Vector3(cae, 0.0, 0.0), Vector3(0.0, espera, 0.0), lugar),
		velocidad, color, Color(), TODO)
