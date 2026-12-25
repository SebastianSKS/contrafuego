class_name Formacion
## Reparte lugares de llegada para un grupo.

## Distancia mínima entre dos lugares de llegada.
const SEPARACION := 0.75


## Destino de cada unidad, por id. Intenta conservar la forma del grupo: quien va
## adelante queda adelante y quien va a la izquierda queda a la izquierda.
## Así casi nadie se cruza al llegar.
static func repartir(unidades: Array[Unidad], punto: Vector2, rutas: BuscadorRutas,
		ocupadas: Dictionary[Vector2i, bool]) -> Dictionary[int, Vector2]:
	var destinos: Dictionary[int, Vector2] = {}
	var por_zona: Dictionary[int, Array] = {}
	for unidad in unidades:
		var zona := rutas.zona(Vector2i(unidad.posicion.floor()))
		if not por_zona.has(zona):
			por_zona[zona] = []
		por_zona[zona].append(unidad)
	for zona in por_zona:
		var grupo: Array = por_zona[zona]
		var celdas := rutas.celdas_cercanas(punto, zona, ocupadas, grupo.size())
		var lugares: PackedVector2Array = []
		for celda in celdas:
			lugares.append(Vector2(celda) + Vector2(0.5, 0.5))
		# El punto exacto solo se respeta con una unidad: en grupo, uno fuera
		# de la cuadrícula quedaría pegado a su vecino.
		if grupo.size() == 1 and rutas.zona(Vector2i(punto.floor())) == zona \
				and rutas.cabe(punto) and _hay_espacio(punto, ocupadas):
			lugares = [punto]
		_emparejar(grupo, lugares, destinos)
	return destinos


## Marca las celdas donde ya no cabe nadie más si alguien se para en ese punto.
static func reservar(punto: Vector2, ocupadas: Dictionary[Vector2i, bool]) -> void:
	var centro := Vector2i(punto.floor())
	for y in range(-1, 2):
		for x in range(-1, 2):
			var celda := centro + Vector2i(x, y)
			if punto.distance_to(Vector2(celda) + Vector2(0.5, 0.5)) < SEPARACION:
				ocupadas[celda] = true


static func _hay_espacio(punto: Vector2, ocupadas: Dictionary[Vector2i, bool]) -> bool:
	var pedidas: Dictionary[Vector2i, bool] = {}
	reservar(punto, pedidas)
	return not pedidas.keys().any(func(celda: Vector2i) -> bool: return ocupadas.has(celda))


static func _emparejar(grupo: Array, lugares: PackedVector2Array,
		destinos: Dictionary[int, Vector2]) -> void:
	var libres: Array[Unidad] = []
	var origenes: PackedVector2Array = []
	for unidad: Unidad in grupo:
		libres.append(unidad)
		origenes.append(unidad.destino_final() if unidad.se_mueve() else unidad.posicion)
	var centro_origen := _centro(origenes)
	var centro_lugares := _centro(lugares)
	# Un grupo disperso se encoge hasta el tamaño que tendrá al llegar.
	var escala := _dispersion(lugares, centro_lugares) / maxf(_dispersion(origenes, centro_origen), 0.1)
	for i in origenes.size():
		origenes[i] = (origenes[i] - centro_origen) * escala
	var avance := centro_lugares - centro_origen
	var orden := Array(lugares)
	# Primero se llenan los lugares del fondo.
	orden.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		var fondo_a := a.dot(avance)
		var fondo_b := b.dot(avance)
		return a < b if fondo_a == fondo_b else fondo_a > fondo_b)
	for lugar: Vector2 in orden:
		var relativo := lugar - centro_lugares
		var mejor := 0
		for i in range(1, libres.size()):
			if origenes[i].distance_squared_to(relativo) < origenes[mejor].distance_squared_to(relativo):
				mejor = i
		destinos[libres[mejor].id] = lugar
		libres.remove_at(mejor)
		origenes.remove_at(mejor)
	# Si no hubo lugar para todos, los demás se quedan donde están.
	for unidad in libres:
		destinos[unidad.id] = unidad.posicion


static func _centro(puntos: PackedVector2Array) -> Vector2:
	var suma := Vector2.ZERO
	for punto in puntos:
		suma += punto
	return suma / maxi(puntos.size(), 1)


static func _dispersion(puntos: PackedVector2Array, centro: Vector2) -> float:
	var suma := 0.0
	for punto in puntos:
		suma += punto.distance_squared_to(centro)
	return sqrt(suma / maxi(puntos.size(), 1))
