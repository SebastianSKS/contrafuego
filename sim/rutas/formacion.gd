class_name Formacion
## Reparte lugares de llegada para un grupo.

## Distancia mínima entre dos lugares de llegada.
const SEPARACION := 0.75
## Radio de un soldado, para el que está pensada esa distancia.
const RADIO_SOLDADO := 0.35


## Destino de cada unidad, por id. Intenta conservar la forma del grupo: quien va
## adelante queda adelante y quien va a la izquierda queda a la izquierda.
## Así casi nadie se cruza al llegar. Los soldados llenan primero las celdas de "antes".
static func repartir(todas: Array[Unidad], punto: Vector2, rutas: BuscadorRutas,
		rutas_vehiculo: BuscadorRutas,
		ocupadas: Dictionary[Vector2i, bool], rutas_tanque: BuscadorRutas = null,
		antes: Array[Vector2i] = []) -> Dictionary[int, Vector2]:
	var destinos: Dictionary[int, Vector2] = {}
	var unidades: Array[Unidad] = []
	var vehiculos: Array[Unidad] = []
	for unidad in todas:
		if unidad.datos.es_vehiculo:
			vehiculos.append(unidad)
		else:
			unidades.append(unidad)
	# Primero los vehículos, que necesitan más sitio. Los soldados los rodean.
	if not vehiculos.is_empty():
		_emparejar(vehiculos, _lugares_amplios(vehiculos, punto, rutas_vehiculo, ocupadas, rutas_tanque), destinos)
	var por_zona: Dictionary[int, Array] = {}
	for unidad in unidades:
		var zona := rutas.zona(Vector2i(unidad.posicion.floor()))
		if not por_zona.has(zona):
			por_zona[zona] = []
		por_zona[zona].append(unidad)
	for zona in por_zona:
		var grupo: Array = por_zona[zona]
		var celdas: Array[Vector2i] = []
		for celda in antes:
			if celdas.size() < grupo.size() and rutas.zona(celda) == zona and not ocupadas.has(celda):
				celdas.append(celda)
		if celdas.size() < grupo.size():
			var tomadas := ocupadas.duplicate()
			for celda in celdas:
				tomadas[celda] = true
			celdas.append_array(rutas.celdas_cercanas(punto, zona, tomadas, grupo.size() - celdas.size()))
		var lugares: PackedVector2Array = []
		for celda in celdas:
			lugares.append(Vector2(celda) + Vector2(0.5, 0.5))
		# El punto exacto solo se respeta con una unidad: en grupo, uno fuera
		# de la cuadrícula quedaría pegado a su vecino.
		if antes.is_empty() and grupo.size() == 1 and rutas.zona(Vector2i(punto.floor())) == zona \
				and rutas.cabe(punto) and _hay_espacio(punto, ocupadas):
			lugares = [punto]
		_emparejar(grupo, lugares, destinos)
	return destinos


## Marca las celdas donde ya no cabe un soldado si alguien se para en ese punto.
static func reservar(punto: Vector2, ocupadas: Dictionary[Vector2i, bool],
		radio := RADIO_SOLDADO) -> void:
	var centro := Vector2i(punto.floor())
	var limite := SEPARACION + radio - RADIO_SOLDADO
	var celdas := ceili(limite)
	for y in range(-celdas, celdas + 1):
		for x in range(-celdas, celdas + 1):
			var celda := centro + Vector2i(x, y)
			if punto.distance_to(Vector2(celda) + Vector2(0.5, 0.5)) < limite:
				ocupadas[celda] = true


## Celdas donde un vehículo tocaría a alguien.
static func ensanchar(ocupadas: Dictionary[Vector2i, bool]) -> Dictionary[Vector2i, bool]:
	var anchas: Dictionary[Vector2i, bool] = {}
	for celda in ocupadas:
		for y in range(-1, 2):
			for x in range(-1, 2):
				anchas[celda + Vector2i(x, y)] = true
	return anchas


## Un tanque llega a donde otros no, pero no se estaciona sobre un muro si no hace falta.
static func _lugares_amplios(vehiculos: Array[Unidad], punto: Vector2, rutas_vehiculo: BuscadorRutas,
		ocupadas: Dictionary[Vector2i, bool], rutas_tanque: BuscadorRutas) -> PackedVector2Array:
	var lugares: PackedVector2Array = []
	var anchas := ensanchar(ocupadas)
	for vehiculo in vehiculos:
		var lugar := punto
		var rutas := rutas_vehiculo
		var zona := rutas.zona(Vector2i(vehiculo.posicion.floor()))
		if vehiculo.datos.aplasta and rutas_tanque:
			var alla := rutas.zona(Vector2i(punto.floor()))
			if alla != 0 and rutas_tanque.zona(Vector2i(punto.floor())) == rutas_tanque.zona(Vector2i(vehiculo.posicion.floor())):
				zona = alla
			elif zona == 0:
				rutas = rutas_tanque
				zona = rutas.zona(Vector2i(vehiculo.posicion.floor()))
		if vehiculos.size() > 1 or not rutas.cabe(punto) or anchas.has(Vector2i(punto.floor())) \
				or rutas.zona(Vector2i(punto.floor())) != zona:
			var celda := rutas.celda_cercana(punto, zona, anchas)
			if celda == BuscadorRutas.NINGUNA:
				break
			lugar = Vector2(celda) + Vector2(0.5, 0.5)
		lugares.append(lugar)
		var nuevas: Dictionary[Vector2i, bool] = {}
		reservar(lugar, nuevas, vehiculo.datos.radio)
		ocupadas.merge(nuevas)
		anchas.merge(ensanchar(nuevas))
	return lugares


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
