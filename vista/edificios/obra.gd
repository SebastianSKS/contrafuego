class_name Obra
extends Node3D
## Lo que rodea a un edificio mientras lo levantan: el cordel del trazo, andamios que suben
## con los muros, varillas, material y dos albañiles. Solo se ve; el edificio lo corta
## ModeloEdificio a la altura que va. El origen es el centro del terreno, sin girar.

const PIEZAS := preload("res://arte/edificios/obra.glb")
## Lo que mide un tramo de andamio de largo y de alto.
const TRAMO := 1.5
const PISO := 1.6
## Del borde del terreno al medio del andamio, y al camino del que acarrea.
const ANDAMIO := 0.3
const VEREDA := 1.15
## Lo que la varilla queda metida del borde, y cada cuántos metros hay una.
const METIDA := 0.45
const ENTRE_VARILLAS := 1.4
## Hasta esta parte de la obra se ve el cordel. Las varillas, hasta esta parte de la altura.
const TRAZO := 0.12
const VARILLAS := 0.7
## Segundos que pega tabique antes de cambiar de lugar, y los que se agacha si les tiran.
const JORNADA := 6.0
const SUSTO := 3 * Simulacion.TICKS_POR_SEGUNDO
const DURA_RETIRO := 0.7

var _medio: Vector2
var _pisos := 1
var _por_piso := 0
var _andamios := MultiMeshInstance3D.new()
var _varillas := MultiMeshInstance3D.new()
var _trazo := Node3D.new()
var _corte := 0.0
## El que acarrea por la vereda y el que pega tabique en lo alto.
var _abajo: Albanil
var _arriba: Albanil
## A qué esquina de la vereda va el primero, y cuánto lleva parado.
var _esquina := 0
var _parado := 0.0
## En qué tramo trabaja el segundo, y cuánto lleva ahí.
var _tramo := 0
var _jornada := 0.0
var _tramos: Array[Transform3D] = []


static func de(edificio: Edificio, albanil: PackedScene, color: Color) -> Obra:
	var nueva := Obra.new()
	nueva.position = Vector3(edificio.centro().x, 0.0, edificio.centro().y)
	nueva._medio = Vector2(edificio.zona.size) / 2.0
	nueva._pisos = maxi(1, roundi((edificio.datos.altura - 0.5) / PISO))
	nueva._poner_andamios(color)
	nueva._poner_varillas(color)
	nueva._poner_trazo(color)
	nueva._poner_material(color)
	nueva._abajo = Albanil.de(albanil, color, absi(edificio.id) * 1.3)
	nueva._arriba = Albanil.de(albanil, color, absi(edificio.id) * 2.1 + 1.0)
	nueva._tramo = absi(edificio.id) % nueva._tramos.size()
	nueva.add_child(nueva._abajo)
	nueva.add_child(nueva._arriba)
	nueva._abajo.position = nueva._de_vereda(3)
	nueva._arriba.position = nueva._puesto_de(nueva._tramo)
	return nueva


## "corte" es la altura que ya tienen los muros.
func avanzar(edificio: Edificio, corte: float, tick: int, delta: float) -> void:
	_corte = corte
	_andamios.multimesh.visible_instance_count = _por_piso * _pisos_puestos()
	_varillas.position.y = corte - 0.06
	_varillas.visible = edificio.avance > TRAZO * 0.5 and corte < edificio.datos.altura * VARILLAS
	_trazo.visible = edificio.avance < TRAZO
	if delta <= 0.0:
		return
	if tick - edificio.atacado_en < SUSTO:
		_abajo.hacer(&"cubrirse", delta)
		_arriba.hacer(&"cubrirse", delta)
		return
	_acarrear(delta)
	_pegar(delta)


## Se acabó la obra: bajan los andamios y los albañiles se meten al edificio.
func retirar() -> void:
	_varillas.hide()
	_trazo.hide()
	var fin := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for nodo: Node3D in get_children():
		if nodo is Albanil:
			fin.tween_property(nodo, ^"position", Vector3(0.0, 0.0, 0.0), DURA_RETIRO * 1.6)
		else:
			fin.tween_property(nodo, ^"scale:y", 0.02, DURA_RETIRO)
	fin.chain().tween_callback(queue_free)


## Los pisos de andamio que ya hacen falta para la altura que lleva.
func _pisos_puestos() -> int:
	return clampi(floori((_corte + 0.75) / PISO) + 1, 1, _pisos) if _corte > 0.45 else 0


func _poner_andamios(color: Color) -> void:
	for lado in 4:
		# Los de adelante y atrás pasan de largo en las esquinas; los otros dos llegan hasta ellos.
		var largo := _medio.x * 2.0 + 1.24 if lado % 2 == 0 else _medio.y * 2.0
		var fuera := (_medio.y if lado % 2 == 0 else _medio.x) + ANDAMIO
		var cuantos := maxi(1, roundi(largo / TRAMO))
		var giro := Basis(Vector3.UP, lado * PI / 2.0)
		for i in cuantos:
			var lugar := Vector3((i + 0.5) * largo / cuantos - largo / 2.0, 0.0, fuera)
			_tramos.append(Transform3D(giro * Basis.from_scale(Vector3(largo / cuantos / TRAMO, 1.0, 1.0)), giro * lugar))
	_por_piso = _tramos.size()
	var lugares: Array[Transform3D] = []
	for piso in _pisos:
		for i in _por_piso:
			var tramo := _tramos[i].translated(Vector3.UP * PISO * piso)
			# Arriba faltan algunos: no alcanzó el andamio.
			lugares.append(tramo.scaled_local(Vector3.ZERO) if piso > 0 and (i * 7 + piso * 3) % 5 == 0 else tramo)
	_llenar(_andamios, "andamio", color, lugares)


func _poner_varillas(color: Color) -> void:
	var lugares: Array[Transform3D] = []
	var dentro := _medio - Vector2.ONE * METIDA
	for lado in 4:
		var largo := (dentro.x if lado % 2 == 0 else dentro.y) * 2.0
		var fuera := dentro.y if lado % 2 == 0 else dentro.x
		var cuantas := maxi(2, roundi(largo / ENTRE_VARILLAS))
		var giro := Basis(Vector3.UP, lado * PI / 2.0)
		for i in cuantas:
			lugares.append(Transform3D(Basis.IDENTITY, giro * Vector3(i * largo / cuantas - largo / 2.0, 0.0, fuera)))
	_llenar(_varillas, "varillas", color, lugares)


func _poner_trazo(color: Color) -> void:
	add_child(_trazo)
	for i in 4:
		var esta := Vector3(_medio.x * [-1, 1, 1, -1][i], 0.0, _medio.y * [1, 1, -1, -1][i])
		var otra := Vector3(_medio.x * [1, 1, -1, -1][i], 0.0, _medio.y * [1, -1, -1, 1][i])
		_pieza(_trazo, "estaca", color, esta)
		var cordel := _pieza(_trazo, "cordel", color, esta + Vector3.UP * 0.48)
		cordel.rotation.y = i * PI / 2.0
		cordel.scale.x = esta.distance_to(otra)


func _poner_material(color: Color) -> void:
	_pieza(self, "material", color, Vector3(-_medio.x + 0.6, 0.0, _medio.y + 1.35))
	_pieza(self, "trompo", color, Vector3(_medio.x + 1.0, 0.0, -_medio.y + 0.7)).rotation.y = -0.6
	_pieza(self, "letrero", color, Vector3(_medio.x + 0.75, 0.0, _medio.y + 0.75)).rotation.y = PI / 4.0


static func _pieza(padre: Node3D, cual: String, color: Color, lugar: Vector3) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	nodo.mesh = Figuras.malla(PIEZAS, cual, color)
	nodo.position = lugar
	padre.add_child(nodo)
	return nodo


func _llenar(nodo: MultiMeshInstance3D, cual: String, color: Color, lugares: Array[Transform3D]) -> void:
	nodo.multimesh = MultiMesh.new()
	nodo.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	nodo.multimesh.mesh = Figuras.malla(PIEZAS, cual, color)
	nodo.multimesh.instance_count = lugares.size()
	for i in lugares.size():
		nodo.multimesh.set_instance_transform(i, lugares[i])
	add_child(nodo)


## Da vueltas a la obra con su bote. En la esquina del material lo llena; en las demás, vacía.
func _acarrear(delta: float) -> void:
	if _parado > 0.0:
		_parado -= delta
		_abajo.hacer(&"martillar" if _esquina == 1 else &"quieto", delta)
		_abajo.encarar(-_abajo.position, delta)
	elif _abajo.ir(_de_vereda(_esquina), delta):
		_parado = 3.6 if _esquina == 1 else 1.4 if _esquina == 3 else 0.0
		_esquina = (_esquina + 1) % 4


func _de_vereda(cual: int) -> Vector3:
	return Vector3((_medio.x + VEREDA) * [1, 1, -1, -1][cual], 0.0, (_medio.y + VEREDA) * [1, -1, -1, 1][cual])


## Donde se para quien trabaja en ese tramo, a la altura del último piso puesto.
func _puesto_de(cual: int) -> Vector3:
	return _tramos[cual].origin + Vector3.UP * (maxi(_pisos_puestos() - 1, 0) * PISO + (1.58 if _corte > 1.7 else 0.0))


## Pega tabique y, cada tanto, se pasa al tramo de junto. Sube cuando sube el andamio.
func _pegar(delta: float) -> void:
	var lugar := _puesto_de(_tramo)
	if _arriba.position.distance_to(lugar) > 0.05:
		_arriba.ir(lugar, delta)
		return
	_arriba.hacer(&"pegar" if _corte > 0.5 else &"martillar", delta)
	_arriba.encarar(-_tramos[_tramo].basis.z, delta)
	_jornada += delta
	if _jornada > JORNADA:
		_jornada = 0.0
		_tramo = (_tramo + 1) % _tramos.size()
