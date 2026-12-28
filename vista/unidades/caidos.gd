class_name Caidos
extends Node3D
## Los cuerpos que se quedan en el campo. Al terminar de caer, cada uno se cambia por una figura
## quieta que comparten los que murieron igual: cientos cuestan casi lo mismo que uno.

## Cuántos quedan a la vez. Al llenarse se van los más viejos.
const TOPE := 220
## Segundos que duran si el jugador prefiere que no se queden, y los que tarda en hundirse uno.
const DURACION := 25.0
const SE_HUNDE := 2.5
## Segundos en que se empapa la ropa.
const SE_EMPAPA := 9.0

## Lo decide el jugador en las opciones.
static var se_quedan := true

static var _material: ShaderMaterial

var manchas: Manchas
var _cuerpos: Array[MeshInstance3D] = []


## Se hace cargo de un modelo que va a caer ahí. "empuje": los metros que lo avienta lo que lo mató.
func recibir(modelo: ModeloUnidad, mapa: MapaSim, empuje := Vector2.ZERO, quemado := false) -> void:
	modelo.reparent(self)
	modelo.caer(empuje)
	if not modelo is ModeloSoldado:
		get_tree().create_timer(DURACION).timeout.connect(modelo.queue_free)
		return
	var soldado: ModeloSoldado = modelo
	if empuje != Vector2.ZERO:
		manchas.reventar(mapa, Vector2(modelo.position.x, modelo.position.z), clampf(empuje.length() * 0.6, 0.8, 1.6))
	soldado.quedo_quieto.connect(_tender.bind(soldado, mapa, 1.0 if quemado else 0.75 if empuje.length() > 1.2 else 0.0), CONNECT_ONE_SHOT)


func cuantos() -> int:
	return _cuerpos.size()


func _tender(soldado: ModeloSoldado, mapa: MapaSim, quemado: float) -> void:
	var cuerpo := MeshInstance3D.new()
	cuerpo.mesh = soldado.quieta()
	cuerpo.material_override = _de_caido()
	cuerpo.transform = global_transform.affine_inverse() * soldado.lugar_de_la_malla()
	cuerpo.set_instance_shader_parameter(&"quemado", quemado)
	add_child(cuerpo)
	var pecho := soldado.pecho()
	soldado.queue_free()
	if quemado < 1.0:
		manchas.charco(mapa, Vector2(pecho.x, pecho.z), randf_range(0.75, 1.2), Manchas.DE_MUERTO)
		cuerpo.create_tween().tween_method(func(cuanto: float) -> void: cuerpo.set_instance_shader_parameter(&"empapado", cuanto), 0.0, 1.0, SE_EMPAPA)
	_cuerpos.append(cuerpo)
	if not se_quedan:
		get_tree().create_timer(DURACION).timeout.connect(_enterrar.bind(cuerpo))
	elif _cuerpos.size() > TOPE:
		_enterrar(_cuerpos[0])


func _enterrar(cuerpo: MeshInstance3D) -> void:
	if not cuerpo in _cuerpos:
		return
	_cuerpos.erase(cuerpo)
	var baja := cuerpo.create_tween()
	baja.tween_property(cuerpo, ^"position:y", cuerpo.position.y - 0.6, SE_HUNDE)
	baja.tween_callback(cuerpo.queue_free)


static func _de_caido() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://vista/unidades/caido.gdshader")
		_material.set_shader_parameter(&"camuflaje", Figuras.CAMUFLAJE)
		_material.set_shader_parameter(&"ruido", preload("res://arte/texturas/desgaste.png"))
	_material.set_shader_parameter(&"con_sangre", float(Manchas.se_ven))
	return _material
