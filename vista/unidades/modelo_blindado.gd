extends ModeloUnidad
## Blindado de ocho ruedas. El casco sigue el camino y la torreta apunta por su
## cuenta. Las piezas salen de herramientas/blender/blindado.py.

const COLOR_QUEMADO := Color(0.28, 0.26, 0.24)
const RADIO_RUEDA := 0.44
const RAPIDEZ_TORRETA := 6.0
const RETROCESO := 0.07

var _casco: MeshInstance3D
var _torreta: MeshInstance3D
var _boca: Node3D
var _ruedas: Array[MeshInstance3D] = []
var _lugar_torreta := Vector3.ZERO
var _rodado := 0.0
var _empuje := 0.0


func pintar(color_bando: Color) -> void:
	if _casco == null:
		_preparar()
	_casco.mesh = Figuras.malla(figura, "casco", color_bando)
	_torreta.mesh = Figuras.malla(figura, "torreta", color_bando)
	for rueda in _ruedas:
		rueda.mesh = Figuras.malla(figura, "rueda", color_bando)
	_cubrir(Figuras.material_de_unidad())


func _preparar() -> void:
	var piezas := figura.instantiate()
	add_child(piezas)
	_casco = piezas.find_child("casco", true, false)
	_torreta = piezas.find_child("torreta", true, false)
	_boca = piezas.find_child("boca", true, false)
	_lugar_torreta = _torreta.position
	var modelo: MeshInstance3D = piezas.find_child("rueda", true, false)
	for i in 8:
		var rueda: MeshInstance3D = modelo if i == 0 else modelo.duplicate()
		if i > 0:
			modelo.get_parent().add_child(rueda)
		rueda.position = Vector3(-1.02 if i % 2 else 1.02, RADIO_RUEDA, -1.42 + (i / 2) * 0.95)
		_ruedas.append(rueda)


func _cubrir(material: Material) -> void:
	for pieza: MeshInstance3D in [_casco, _torreta] + _ruedas:
		pieza.material_override = material


func animar(velocidad: float, delta: float) -> void:
	_rodado = fmod(_rodado + velocidad * delta / RADIO_RUEDA, TAU)
	for rueda in _ruedas:
		rueda.rotation.x = -_rodado
	_empuje = move_toward(_empuje, 0.0, delta * 8.0)
	_torreta.position = _lugar_torreta + _torreta.basis.z * RETROCESO * _empuje


func apuntar(giro: float, delta: float) -> void:
	_torreta.rotation.y = lerp_angle(_torreta.rotation.y, giro - rotation.y,
		1.0 - exp(-RAPIDEZ_TORRETA * delta))


func disparar() -> void:
	_empuje = 1.0


## Queda quemado donde estaba, con la torreta caída.
func caer() -> void:
	_cubrir(Figuras.nuevo_material(COLOR_QUEMADO))
	var caida := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	caida.tween_property(self, ^"position:y", -0.22, 0.5)
	caida.tween_property(_torreta, ^"rotation:z", 0.35, 0.5)
	caida.tween_property(_torreta, ^"position", _lugar_torreta + Vector3(0.35, -0.12, 0.2), 0.5)


func boca_del_arma() -> Vector3:
	return _boca.global_position
