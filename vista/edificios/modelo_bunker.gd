class_name ModeloBunker
extends ModeloFortin
## Un búnker: su gente no se ve, solo las armas que asoman por las aspilleras. Se van
## quitando conforme caen.

## Donde asoma cada arma. Las cuatro primeras, una por lado; la última, por la torreta.
const ASPILLERAS: Array[Vector3] = [Vector3(0.0, 1.02, -2.2), Vector3(-2.2, 1.02, 0.0), Vector3(2.2, 1.02, 0.0),
	Vector3(0.0, 1.02, 2.2), Vector3(0.0, 2.2, 0.0)]
## Cuánto puede girar un arma dentro de su aspillera.
const APERTURA := 0.6
const LARGO_DEL_ARMA := 0.95

var _armas: Array[MeshInstance3D] = []


func _ready() -> void:
	super()
	for lugar in ASPILLERAS:
		var arma := _poner("arma")
		arma.position = lugar
		_armas.append(arma)


func guarnecer(cuantos: int, hacia: Vector2, delta: float) -> void:
	if hacia != Vector2.ZERO:
		_mira = atan2(-hacia.x, -hacia.y)
	for i in _armas.size():
		var suyo := _de_frente(i)
		var giro := suyo
		if hacia != Vector2.ZERO:
			giro = _mira if suyo == INF else suyo + clampf(angle_difference(suyo, _mira), -APERTURA, APERTURA)
		elif suyo == INF:
			giro = _armas[i].rotation.y
		# La de arriba es la última que calla: se ve de todos lados.
		_armas[i].visible = cuantos > (0 if i == _armas.size() - 1 else i + 1)
		_armas[i].rotation.y = lerp_angle(_armas[i].rotation.y, giro, 1.0 - exp(-RAPIDEZ_GIRO * delta))


## Hacia dónde da esa aspillera. INF: la torreta, que gira completa.
static func _de_frente(cual: int) -> float:
	var lugar := ASPILLERAS[cual]
	return INF if Vector2(lugar.x, lugar.z) == Vector2.ZERO else atan2(-lugar.x, -lugar.z)


func a_la_vista() -> int:
	return _armas.filter(func(a: MeshInstance3D) -> bool: return a.visible).size()


## Disparan por turnos las que alcanzan a apuntar hacia allá.
func disparar(turno: int) -> Vector3:
	var sirven: Array[MeshInstance3D] = []
	for i in _armas.size():
		var suyo := _de_frente(i)
		if _armas[i].visible and (suyo == INF or absf(angle_difference(suyo, _mira)) <= APERTURA + 0.4):
			sirven.append(_armas[i])
	if sirven.is_empty():
		return global_position + Vector3.UP
	return sirven[turno % sirven.size()].global_transform * Vector3(0.0, 0.0, -LARGO_DEL_ARMA)


func derrumbar() -> void:
	for arma in _armas:
		arma.hide()
	super()
