class_name ModeloEdificio
extends Node3D
## Base de los edificios provisionales, hechos de cajas. Cada uno escribe _armar().
## El origen es el centro de su base. Las cajas de "alto" se caen al derrumbarse.

const CONCRETO := Color("8d8b80")
const CONCRETO_OSCURO := Color("6b6a62")
const METAL := Color("3a3f42")
const HUECO := Color("1d2326")
const QUEMADO := Color("33302c")
const DURACION_DERRUMBE := 0.9
## Las ruinas se quedan este tiempo y luego se hunden.
const DURACION_RUINA := 6.0

var color_bando := Color.WHITE
var alto := Node3D.new()

var _materiales: Array[StandardMaterial3D] = []


func _ready() -> void:
	add_child(alto)
	_armar()


func _armar() -> void:
	pass


## Lo destruyeron: queda en ruinas un rato y desaparece.
func derrumbar() -> void:
	for material in _materiales:
		material.albedo_color = material.albedo_color.lerp(QUEMADO, 0.75)
	var caida := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	caida.tween_property(alto, ^"position", Vector3(0.5, -1.9, 0.4), DURACION_DERRUMBE)
	caida.tween_property(alto, ^"rotation", Vector3(0.28, 0.2, -0.32), DURACION_DERRUMBE)
	caida.tween_property(self, ^"scale", Vector3(1.0, 0.62 * scale.y, 1.0), DURACION_DERRUMBE)
	caida.chain().tween_property(self, ^"position:y", -4.0, 2.5).set_delay(DURACION_RUINA)
	caida.chain().tween_callback(queue_free)


func caja(padre: Node3D, tamano: Vector3, lugar: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	_materiales.append(material)
	var malla := BoxMesh.new()
	malla.size = tamano
	malla.material = material
	var nodo := MeshInstance3D.new()
	nodo.mesh = malla
	nodo.position = lugar
	padre.add_child(nodo)
	return nodo
