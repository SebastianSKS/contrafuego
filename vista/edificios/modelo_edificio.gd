class_name ModeloEdificio
extends Node3D
## Un edificio hecho en Blender (herramientas/blender/edificios.py). El origen es el
## centro de su base. Trae dos piezas: "base", y "alto", que se cae al derrumbarse.

const QUEMADO := Color(0.36, 0.33, 0.3)
const DURACION_DERRUMBE := 0.9
## Las ruinas se quedan este tiempo y luego se hunden.
const DURACION_RUINA := 6.0

@export var figura: PackedScene

var color_bando := Color.WHITE

var _dano := 0.0
var _alto: MeshInstance3D
var _material := Figuras.nueva_superficie()


func _ready() -> void:
	_poner("base")
	_alto = _poner("alto")


func _poner(pieza: String) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	nodo.mesh = Figuras.malla(figura, pieza, color_bando)
	nodo.material_override = _material
	add_child(nodo)
	return nodo


## Cuánto daño enseña, de 0 a 1: hollín, boquetes y todo más oscuro.
func danar(cuanto: float) -> void:
	if absf(cuanto - _dano) > 0.005 or (cuanto == 0.0 and _dano > 0.0):
		_dano = cuanto
		_material.set_shader_parameter(&"dano", cuanto)
		_material.set_shader_parameter(&"tinte", Color.WHITE.lerp(QUEMADO, cuanto * cuanto * 0.45))


## Lo destruyeron: queda en ruinas un rato y desaparece.
func derrumbar() -> void:
	_material.set_shader_parameter(&"dano", 1.0)
	_material.set_shader_parameter(&"tinte", QUEMADO)
	var caida := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	caida.tween_property(_alto, ^"position", Vector3(0.5, -1.9, 0.4), DURACION_DERRUMBE)
	caida.tween_property(_alto, ^"rotation", Vector3(0.28, 0.2, -0.32), DURACION_DERRUMBE)
	caida.tween_property(self, ^"scale", Vector3(1.0, 0.62 * scale.y, 1.0), DURACION_DERRUMBE)
	caida.chain().tween_property(self, ^"position:y", -4.0, 2.5).set_delay(DURACION_RUINA)
	caida.chain().tween_callback(queue_free)
