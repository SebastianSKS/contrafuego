class_name ModeloEdificio
extends Node3D
## Un edificio hecho en Blender (herramientas/blender/edificios.py). El origen es el
## centro de su base. Trae dos piezas: "base", y "alto", que se cae al derrumbarse.

const QUEMADO := Color(0.36, 0.33, 0.3)
const DURACION_DERRUMBE := 0.9
## Las ruinas se quedan este tiempo y luego se hunden.
const DURACION_RUINA := 6.0

const MEJORAS := preload("res://arte/edificios/mejoras.glb")
## A cuánto de la esquina del edificio se paran sus mejoras, y de qué altura sale un disparo
## de ahí o, si el edificio es una torre, de lo alto.
const FUERA := 0.75
const ALTO_NIDO := 0.7
const ALTO_TORRE := 5.2
## Desde esta altura un edificio cuenta como torre.
const ES_TORRE := 5.0

@export var figura: PackedScene

var color_bando := Color.WHITE

var _dano := 0.0
var _alto: MeshInstance3D
var _material := Figuras.nueva_superficie()
var _puestas: Dictionary[int, MeshInstance3D] = {}
## De dónde sale su disparo, desde su origen.
var _boca := Vector3.UP * 2.0


func _ready() -> void:
	_poner("base")
	_alto = _poner("alto")


func _poner(pieza: String) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	nodo.mesh = Figuras.malla(figura, pieza, color_bando)
	nodo.material_override = _material
	add_child(nodo)
	return nodo


## Junto a él aparece lo que se le va comprando. Mientras lo preparan, va creciendo.
func mejorar(edificio: Edificio) -> void:
	for cual in _puestas.keys():
		if cual != edificio.mejora and not edificio.mejoras.has(cual):
			_puestas[cual].queue_free()
			_puestas.erase(cual)
	for cual in edificio.mejoras:
		_plantar(edificio, cual).scale = Vector3.ONE
	if edificio.mejora != -1:
		_plantar(edificio, edificio.mejora).scale = Vector3(1.0, lerpf(0.15, 1.0, edificio.avance_mejora), 1.0)


func _plantar(edificio: Edificio, cual: int) -> MeshInstance3D:
	if not _puestas.has(cual):
		var suya := edificio.datos.mejoras[cual]
		var nodo := MeshInstance3D.new()
		nodo.mesh = Figuras.malla(MEJORAS, suya.pieza, color_bando)
		nodo.material_override = _material
		var esquina := Vector3([-1, 1, 1, -1][cual % 4], 0.0, [1, 1, -1, -1][cual % 4])
		var medio := Vector3(edificio.zona.size.x, 0.0, edificio.zona.size.y) / 2.0
		nodo.position = esquina * (medio + Vector3(FUERA, 0.0, FUERA))
		# Dan la espalda al edificio.
		nodo.rotation.y = atan2(-esquina.x, -esquina.z)
		add_child(nodo)
		_puestas[cual] = nodo
		if suya.arma:
			_boca = Vector3.UP * ALTO_TORRE if edificio.datos.altura > ES_TORRE else nodo.position + Vector3.UP * ALTO_NIDO
	return _puestas[cual]


## Dispara lo que tenga. Devuelve de dónde sale.
func disparar(_turno: int) -> Vector3:
	return global_position + _boca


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
	for puesta in _puestas.values():
		caida.tween_property(puesta, ^"rotation:x", 1.2, DURACION_DERRUMBE)
	caida.tween_property(self, ^"scale", Vector3(1.0, 0.62 * scale.y, 1.0), DURACION_DERRUMBE)
	caida.chain().tween_property(self, ^"position:y", -4.0, 2.5).set_delay(DURACION_RUINA)
	caida.chain().tween_callback(queue_free)
