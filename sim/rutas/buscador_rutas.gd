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


func _init(mapa: MapaSim) -> void:
	_mapa = mapa
	_rejilla.region = Rect2i(0, 0, mapa.ancho, mapa.alto)
	_rejilla.offset = Vector2(0.5, 0.5)
	_rejilla.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_rejilla.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_rejilla.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_rejilla.update()
	for y in mapa.alto:
		for x in mapa.ancho:
			_rejilla.set_point_solid(Vector2i(x, y), not mapa.es_transitable(Vector2i(x, y)))
	_marcar_zonas()


## Puntos desde "desde" (sin incluirlo) hasta "hasta". Vacía si no hay camino.
func ruta(desde: Vector2, hasta: Vector2) -> PackedVector2Array:
	var inicio := Vector2i(desde.floor())
	var fin := Vector2i(hasta.floor())
	if zona(inicio) == 0 or zona(inicio) != zona(fin):
		return []
	# El centro de la primera celda se conserva: ir directo al segundo punto podría rozar un muro.
	var puntos: PackedVector2Array = [desde]
	puntos.append_array(_sin_puntos_alineados(_rejilla.get_point_path(inicio, fin)))
	puntos.append(hasta)
	return _enderezar(puntos)


## La celda libre más cercana al punto dentro de la misma zona conectada.
## Así una orden sobre el agua o un edificio lleva al lugar más cercano posible.
func celda_cercana(punto: Vector2, en_zona: int, ocupadas: Dictionary[Vector2i, bool]) -> Vector2i:
	var centro := Vector2i(punto.floor())
	var mejor := NINGUNA
	var mejor_distancia := INF
	for radio in maxi(_mapa.ancho, _mapa.alto) + _distancia_al_mapa(centro):
		# Un anillo a "radio" celdas no puede mejorar algo más cercano que radio - 1.
		if mejor != NINGUNA and radio - 1.0 > mejor_distancia:
			break
		for celda in _anillo(centro, radio):
			if zona(celda) != en_zona or ocupadas.has(celda):
				continue
			var distancia := punto.distance_to(Vector2(celda) + Vector2(0.5, 0.5))
			if distancia < mejor_distancia:
				mejor_distancia = distancia
				mejor = celda
	return mejor


## El punto exacto si la unidad cabe ahí; si roza un muro, el centro de la celda.
func acomodar(punto: Vector2, celda: Vector2i) -> Vector2:
	if Vector2i(punto.floor()) == celda and _cabe(punto):
		return punto
	return Vector2(celda) + Vector2(0.5, 0.5)


func zona(celda: Vector2i) -> int:
	return _zonas[celda.y * _mapa.ancho + celda.x] if _mapa.contiene(celda) else 0


## Si se puede caminar en línea recta sin rozar obstáculos.
func paso_libre(desde: Vector2, hasta: Vector2) -> bool:
	var pasos := ceili(desde.distance_to(hasta) / PASO)
	for i in range(1, pasos + 1):
		if not _cabe(desde.lerp(hasta, float(i) / pasos)):
			return false
	return true


func _cabe(punto: Vector2) -> bool:
	for esquina: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		if zona(Vector2i((punto + esquina * HOLGURA).floor())) == 0:
			return false
	return true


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
