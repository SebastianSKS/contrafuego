class_name Puente
extends Construccion
## Un puente del mapa. No es de nadie. Caído queda como un paso de escombro: a pie
## se cruza despacio y los vehículos no pasan. Un ingeniero lo vuelve a levantar.

enum Estado { ENTERO, DANADO, CAIDO }

## Lejos de los edificios y de las casas.
const PRIMER_ID := -200000
const VIDA_POR_CELDA := 60.0
const PARTE_DANADA := 0.6
## Un cohete perdido que cae en el puente apenas lo daña: tirarlo es una decisión.
const PARTE_PERDIDA := 0.25
## Al llegar a esta parte de su vida, el que reparan ya aguanta vehículos.
const PARTE_EN_PIE := 0.5
const DANO_AL_CAER := 45.0

var celdas: Array[Vector2i] = []
var caido := false
## Último tick en que un ingeniero trabajó en él.
var reparado_en := -1000


func vida_maxima() -> float:
	return celdas.size() * VIDA_POR_CELDA


func estado() -> Estado:
	if caido:
		return Estado.CAIDO
	return Estado.DANADO if vida < vida_maxima() * PARTE_DANADA else Estado.ENTERO


func centro() -> Vector2:
	var suma := Vector2.ZERO
	for celda in celdas:
		suma += Vector2(celda) + Vector2(0.5, 0.5)
	return suma / celdas.size()


## Los puentes no son rectos: se mide a la celda más próxima.
func fachada(desde: Vector2) -> Vector2:
	var mejor := Vector2.INF
	for celda in celdas:
		var punto := desde.clamp(Vector2(celda), Vector2(celda) + Vector2.ONE)
		if punto.distance_squared_to(desde) < mejor.distance_squared_to(desde):
			mejor = punto
	return mejor


func alcanzada_en(punto: Vector2) -> bool:
	return celdas.has(Vector2i(punto.floor()))


## Los de un mapa, enteros. Cada uno son las celdas de puente que se tocan.
static func de_mapa(mapa: MapaSim) -> Array[Puente]:
	var todos: Array[Puente] = []
	var vistas: Dictionary[Vector2i, bool] = {}
	for y in mapa.alto:
		for x in mapa.ancho:
			var origen := Vector2i(x, y)
			if vistas.has(origen) or mapa.tipo(origen) != MapaSim.Celda.PUENTE:
				continue
			vistas[origen] = true
			var puente := Puente.new()
			puente.id = PRIMER_ID - todos.size()
			puente.zona = Rect2i(origen, Vector2i.ONE)
			puente.celdas.append(origen)
			var i := 0
			while i < puente.celdas.size():
				for lado in MapaSim.LADOS:
					var vecina := puente.celdas[i] + lado
					if mapa.contiene(vecina) and not vistas.has(vecina) and mapa.tipo(vecina) == MapaSim.Celda.PUENTE:
						vistas[vecina] = true
						puente.celdas.append(vecina)
						puente.zona = puente.zona.merge(Rect2i(vecina, Vector2i.ONE))
				i += 1
			puente.vida = puente.vida_maxima()
			todos.append(puente)
	return todos
