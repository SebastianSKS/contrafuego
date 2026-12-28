class_name Albanil
extends Node3D
## Un albañil de los que levantan un edificio. Solo se ve: la simulación no sabe de él, nadie
## le apunta y no se puede elegir. Mira hacia -Z.

## Metros por segundo a los que se grabó su andar: ver PASO en herramientas/blender/albanil.py.
const VELOCIDAD := 1.3 / 0.9
const MEZCLA := 0.22
const RAPIDEZ_GIRO := 9.0

var _animador: AnimationPlayer


static func de(figura: PackedScene, color: Color, turno: float) -> Albanil:
	var nuevo := Albanil.new()
	var cuerpo := figura.instantiate()
	nuevo.add_child(cuerpo)
	var malla: MeshInstance3D = cuerpo.find_child("figura", true, false)
	malla.mesh = Figuras.malla(figura, "figura", color)
	malla.material_override = Figuras.material_de_asomado()
	nuevo._animador = cuerpo.find_child("AnimationPlayer", true, false)
	# Avanza a mano: así respeta la pausa y el ritmo de la partida.
	nuevo._animador.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for nombre in nuevo._animador.get_animation_list():
		nuevo._animador.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
	nuevo._animador.play(&"quieto")
	nuevo._animador.seek(fmod(turno, 4.0), true)
	return nuevo


func hacer(que: StringName, delta: float) -> void:
	if _animador.current_animation != que:
		_animador.play(que, MEZCLA)
	_animador.advance(delta)


func que_hace() -> StringName:
	return _animador.current_animation


## Camina hacia allá con su bote. Devuelve si ya llegó.
func ir(hacia: Vector3, delta: float) -> bool:
	var falta := hacia - position
	var paso := VELOCIDAD * delta
	hacer(&"cargar", delta)
	if falta.length() <= paso:
		position = hacia
		return true
	encarar(falta, delta)
	position += falta.normalized() * paso
	return false


func encarar(hacia: Vector3, delta: float) -> void:
	if Vector2(hacia.x, hacia.z).length_squared() > 0.0001:
		rotation.y = lerp_angle(rotation.y, atan2(-hacia.x, -hacia.z), 1.0 - exp(-RAPIDEZ_GIRO * delta))
