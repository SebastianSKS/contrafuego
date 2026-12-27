class_name ModeloFortin
extends ModeloEdificio
## Un fortín con su gente a la vista. Se van quitando conforme caen.

## A cada quien, su lugar tras los costales.
const LUGARES: Array[Vector3] = [Vector3(0.0, 0.1, -0.85), Vector3(-0.95, 0.1, 0.65), Vector3(0.95, 0.1, 0.65)]
const RAPIDEZ_GIRO := 7.0

@export var gente: Array[PackedScene]

var _soldados: Array[ModeloUnidad] = []
var _mira := 0.0


func _ready() -> void:
	super()
	for i in gente.size():
		var soldado: ModeloUnidad = gente[i].instantiate()
		soldado.position = LUGARES[i]
		add_child(soldado)
		soldado.pintar(color_bando)
		# Los tapan los postes: sin esto se les marcaría la silueta.
		soldado.asomar(true)
		_soldados.append(soldado)


## "hacia" es a donde disparan, desde el centro. Cero si no tienen a nadie.
func guarnecer(cuantos: int, hacia: Vector2, delta: float) -> void:
	if hacia != Vector2.ZERO:
		_mira = atan2(-hacia.x, -hacia.y)
	for i in _soldados.size():
		var soldado := _soldados[i]
		soldado.visible = i < cuantos
		# Sin blanco, cada uno cuida un lado.
		var giro := _mira if hacia != Vector2.ZERO else atan2(-LUGARES[i].x, -LUGARES[i].z)
		soldado.rotation.y = lerp_angle(soldado.rotation.y, giro, 1.0 - exp(-RAPIDEZ_GIRO * delta))
		soldado.encarar(hacia != Vector2.ZERO)
		soldado.animar(0.0, delta)


func a_la_vista() -> int:
	return _soldados.filter(func(s: ModeloUnidad) -> bool: return s.visible).size()


## Dispara uno de los que quedan. Devuelve de dónde sale.
func disparar(turno: int) -> Vector3:
	var vivos := maxi(a_la_vista(), 1)
	var soldado := _soldados[turno % vivos]
	soldado.disparar()
	return soldado.boca_del_arma()


func derrumbar() -> void:
	for soldado in _soldados:
		soldado.hide()
	super()
