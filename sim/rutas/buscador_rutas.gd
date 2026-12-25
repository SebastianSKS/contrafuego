class_name BuscadorRutas
extends RefCounted
## Encuentra caminos en la rejilla y los endereza, para que las unidades
## caminen en línea recta en lugar de ir de celda en celda.

## Espacio que se deja a cada lado. Debe ser menor que media celda.
const HOLGURA := 0.32
const PASO := 0.2
const NINGUNA := Vector2i(-1, -1)

var _mapa: MapaSim
var _rejilla := AStarGrid2D.new()
## A qué zona conectada pertenece cada celda. 0 significa obstáculo.
var _zonas: PackedInt32Array
## 1 si la celda y sus ocho vecinas son transitables.
var _despejadas: PackedByteArray


func _init(mapa: MapaSim) -> void:
	_mapa = mapa
	_rejilla.region = Rect2i(0, 0, mapa.ancho, mapa.alto)
	_rejilla.offset = Vector2(0.5, 0.5)
	_rejilla.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_rejilla.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_rejilla.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_rejilla.update()
	revisar_mapa()


## Vuelve a leer el mapa. Hay que llamarlo si cambió por dónde se puede pasar.
func revisar_mapa() -> void:
	for y in _mapa.alto:
		for x in _mapa.ancho:
			_rejilla.set_point_solid(Vector2i(x, y), not _mapa.es_transitable(Vector2i(x, y)))
	_marcar_zonas()
	_marcar_despejadas()


## Pone o quita un obstáculo rodeado de celdas libres. Como siempre se puede pasar
## alrededor, las zonas conectadas no cambian y basta con revisar esas celdas.
func cambiar_bloque(bloque: Rect2i, ocupado: bool) -> void:
	var numero := 0 if ocupado else zona(bloque.position + Vector2i(-1, 0))
	for y in range(bloque.position.y, bloque.end.y):
		for x in range(bloque.position.x, bloque.end.x):
			_rejilla.set_point_solid(Vector2i(x, y), ocupado)
			_zonas[y * _mapa.ancho + x] = numero
	_revisar_despejadas(bloque.grow(1).intersection(Rect2i(0, 0, _mapa.ancho, _mapa.alto)))


## Puntos desde "desde" (sin incluirlo) hasta "hasta". Vacía si no hay camino.
## Sale celda por celda: enderezar() la mejora, pero cuesta más.
func ruta(desde: Vector2, hasta: Vector2) -> PackedVector2Array:
	var inicio := Vector2i(desde.floor())
	var fin := Vector2i(hasta.floor())
	if zona(inicio) == 0 or zona(inicio) != zona(fin):
		return []
	# El centro de la primera celda se conserva: ir directo al segundo punto podría rozar un muro.
	var puntos := _rejilla.get_point_path(inicio, fin)
	puntos.append(hasta)
	return puntos


## Endereza lo que queda de una ruta desde donde está la unidad.
func enderezar(desde: Vector2, puntos: PackedVector2Array) -> PackedVector2Array:
	var todos: PackedVector2Array = [desde]
	todos.append_array(puntos)
	return _enderezar(_sin_puntos_alineados(todos))


## La celda libre más cercana al punto dentro de la misma zona conectada.
## Así una orden sobre el agua o un edificio lleva al lugar más cercano posible.
func celda_cercana(punto: Vector2, en_zona: int, ocupadas: Dictionary[Vector2i, bool]) -> Vector2i:
	var halladas := celdas_cercanas(punto, en_zona, ocupadas, 1)
	return halladas[0] if halladas else NINGUNA


## Las celdas libres más cercanas al punto, de la más próxima a la más lejana.
## Puede devolver menos de las pedidas si la zona no tiene suficientes.
func celdas_cercanas(punto: Vector2, en_zona: int, ocupadas: Dictionary[Vector2i, bool],
		cuantas: int) -> Array[Vector2i]:
	var centro := Vector2i(punto.floor())
	var halladas: Array[Vector2i] = []
	var tope := maxi(_mapa.ancho, _mapa.alto) + _distancia_al_mapa(centro)
	var radio := 0
	while radio <= tope:
		for celda in _anillo(centro, radio):
			if zona(celda) == en_zona and not ocupadas.has(celda):
				halladas.append(celda)
		if halladas.size() >= cuantas:
			# Un anillo es cuadrado: sus esquinas quedan más lejos que el centro de
			# un lado de los anillos siguientes. Se revisan también esos.
			tope = mini(tope, ceili(radio * 1.42) + 1)
		radio += 1
	halladas.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var lejos_a := punto.distance_squared_to(Vector2(a) + Vector2(0.5, 0.5))
		var lejos_b := punto.distance_squared_to(Vector2(b) + Vector2(0.5, 0.5))
		# El desempate por posición mantiene la partida repetible.
		return a < b if lejos_a == lejos_b else lejos_a < lejos_b)
	return halladas.slice(0, cuantas)


func zona(celda: Vector2i) -> int:
	return _zonas[celda.y * _mapa.ancho + celda.x] if _mapa.contiene(celda) else 0


## Si se puede caminar en línea recta sin rozar obstáculos.
func paso_libre(desde: Vector2, hasta: Vector2) -> bool:
	var pasos := ceili(desde.distance_to(hasta) / PASO)
	var salto := (hasta - desde) / maxi(pasos, 1)
	var punto := desde
	for i in pasos:
		punto += salto
		if not cabe(punto):
			return false
	return true


## Si un soldado puede estar parado ahí sin tocar obstáculos.
func cabe(punto: Vector2) -> bool:
	var x := floori(punto.x)
	var y := floori(punto.y)
	if x < 0 or y < 0 or x >= _mapa.ancho or y >= _mapa.alto:
		return false
	var i := y * _mapa.ancho + x
	# Casi todo el terreno está lejos de obstáculos y se resuelve aquí.
	if _despejadas[i]:
		return true
	return _zonas[i] != 0 \
		and zona(Vector2i(floori(punto.x - HOLGURA), floori(punto.y - HOLGURA))) != 0 \
		and zona(Vector2i(floori(punto.x + HOLGURA), floori(punto.y - HOLGURA))) != 0 \
		and zona(Vector2i(floori(punto.x - HOLGURA), floori(punto.y + HOLGURA))) != 0 \
		and zona(Vector2i(floori(punto.x + HOLGURA), floori(punto.y + HOLGURA))) != 0


func _sin_puntos_alineados(puntos: PackedVector2Array) -> PackedVector2Array:
	var resultado: PackedVector2Array = [puntos[0]]
	for i in range(1, puntos.size()):
		var es_esquina := i < puntos.size() - 1 \
			and puntos[i] - puntos[i - 1] != puntos[i + 1] - puntos[i]
		if es_esquina or i == puntos.size() - 1:
			resultado.append(puntos[i])
	return resultado


## Se salta los puntos intermedios mientras el siguiente se alcance en línea recta.
func _enderezar(puntos: PackedVector2Array) -> PackedVector2Array:
	var resultado: PackedVector2Array = []
	var actual := 0
	while actual < puntos.size() - 1:
		var siguiente := actual + 1
		while siguiente + 1 < puntos.size() and paso_libre(puntos[actual], puntos[siguiente + 1]):
			siguiente += 1
		resultado.append(puntos[siguiente])
		actual = siguiente
	return resultado


func _marcar_zonas() -> void:
	_zonas.resize(_mapa.ancho * _mapa.alto)
	_zonas.fill(0)
	var numero := 0
	for y in _mapa.alto:
		for x in _mapa.ancho:
			var origen := Vector2i(x, y)
			if not _mapa.es_transitable(origen) or zona(origen) != 0:
				continue
			numero += 1
			_zonas[y * _mapa.ancho + x] = numero
			var por_ver: Array[Vector2i] = [origen]
			while not por_ver.is_empty():
				var celda: Vector2i = por_ver.pop_back()
				for lado: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var vecina := celda + lado
					if _mapa.es_transitable(vecina) and zona(vecina) == 0:
						_zonas[vecina.y * _mapa.ancho + vecina.x] = numero
						por_ver.append(vecina)


func _marcar_despejadas() -> void:
	_despejadas.resize(_mapa.ancho * _mapa.alto)
	_revisar_despejadas(Rect2i(0, 0, _mapa.ancho, _mapa.alto))


func _revisar_despejadas(region: Rect2i) -> void:
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			var libre := 1
			for j in range(-1, 2):
				for i in range(-1, 2):
					if zona(Vector2i(x + i, y + j)) == 0:
						libre = 0
			_despejadas[y * _mapa.ancho + x] = libre


func _anillo(centro: Vector2i, radio: int) -> Array[Vector2i]:
	if radio == 0:
		return [centro]
	var celdas: Array[Vector2i] = []
	for i in range(-radio, radio):
		celdas.append(centro + Vector2i(i, -radio))
		celdas.append(centro + Vector2i(radio, i))
		celdas.append(centro + Vector2i(-i, radio))
		celdas.append(centro + Vector2i(-radio, -i))
	return celdas


func _distancia_al_mapa(celda: Vector2i) -> int:
	var dentro := celda.clamp(Vector2i.ZERO, Vector2i(_mapa.ancho - 1, _mapa.alto - 1))
	return maxi(absi(celda.x - dentro.x), absi(celda.y - dentro.y)) + 1
