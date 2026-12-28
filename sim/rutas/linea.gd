class_name Linea
extends RefCounted
## Forma a un grupo a lo largo de una línea que trazó el jugador, viendo todos al mismo lado.
##
## Adelante van los que tiran de frente; tres pasos atrás, los médicos, ingenieros, morteros y
## operadores; al fondo, los vehículos. Cada escuadra conserva su tramo y cada quien se corre
## un poco si junto a su lugar hay con qué cubrirse de ese lado. Si la línea es corta, se
## forman en filas.

## Metros entre dos soldados de la misma fila, y entre una fila y la de atrás.
const ENTRE_DOS := 1.3
const ENTRE_FILAS := 1.6
const APOYO_ATRAS := 3.0
const VEHICULOS_ATRAS := 5.0
const ENTRE_VEHICULOS := 1.5
## Hasta dónde se corre alguien para cubrirse, y lo que le cuesta cada metro.
const CORRERSE := 2.3
const COSTO_POR_METRO := 0.12


## Hacia dónde mira la línea: trazada de izquierda a derecha, hacia arriba de la pantalla.
static func hacia(desde: Vector2, hasta: Vector2) -> Vector2:
	return (hasta - desde).orthogonal().normalized()


## El lugar de cada quien, por id. "ocupadas" son las celdas que ya tienen dueño.
static func repartir(sim: Simulacion, quienes: Array[Unidad], desde: Vector2, hasta: Vector2,
		ocupadas: Dictionary[Vector2i, bool]) -> Dictionary[int, Vector2]:
	var adelante: Array[Unidad] = []
	var apoyo: Array[Unidad] = []
	var vehiculos: Array[Unidad] = []
	for unidad in _de_lado_a_lado(quienes, desde.direction_to(hasta)):
		if unidad.datos.es_vehiculo:
			vehiculos.append(unidad)
		elif _tira_de_frente(unidad.datos):
			adelante.append(unidad)
		else:
			apoyo.append(unidad)
	if adelante.is_empty():
		adelante = apoyo
		apoyo = []
	var lugares: Dictionary[int, Vector2] = {}
	var mira := hacia(desde, hasta)
	var fondo := _formar(sim, adelante, desde, hasta, mira, 0.0, ocupadas, lugares)
	if apoyo:
		fondo = _formar(sim, apoyo, desde, hasta, mira, fondo + APOYO_ATRAS, ocupadas, lugares)
	_formar(sim, vehiculos, desde, hasta, mira, fondo + VEHICULOS_ATRAS if adelante else 0.0, ocupadas, lugares)
	return lugares


## De un lado al otro del trazo, con cada escuadra junta: así nadie se cruza con nadie.
static func _de_lado_a_lado(quienes: Array[Unidad], rumbo: Vector2) -> Array[Unidad]:
	var suma: Dictionary[int, float] = {}
	var cuantos: Dictionary[int, int] = {}
	for unidad in quienes:
		var de := unidad.escuadra if unidad.escuadra else -unidad.id
		suma[de] = suma.get(de, 0.0) + unidad.posicion.dot(rumbo)
		cuantos[de] = cuantos.get(de, 0) + 1
	var orden: Array[Array] = []
	for unidad in quienes:
		var de := unidad.escuadra if unidad.escuadra else -unidad.id
		orden.append([suma[de] / cuantos[de], de, unidad.posicion.dot(rumbo), unidad.id, unidad])
	orden.sort_custom(func(a: Array, b: Array) -> bool:
		for i in 4:
			if a[i] != b[i]:
				return a[i] < b[i]
		return false)
	var salen: Array[Unidad] = []
	for uno in orden:
		salen.append(uno[4])
	return salen


static func _tira_de_frente(datos: DatosUnidad) -> bool:
	return datos.arma.alcance > 0.0 and not datos.arma.indirecta and not datos.sana \
		and datos.dron == null and datos.defensas.is_empty()


## Los pone en una o más filas, la primera a "atras" metros de la línea. Devuelve a cuántos
## quedó la última.
static func _formar(sim: Simulacion, grupo: Array[Unidad], desde: Vector2, hasta: Vector2, mira: Vector2,
		atras: float, ocupadas: Dictionary[Vector2i, bool], lugares: Dictionary[int, Vector2]) -> float:
	if grupo.is_empty():
		return atras
	var ancho := ENTRE_DOS
	var hondo := ENTRE_FILAS
	for unidad in grupo:
		if unidad.datos.es_vehiculo:
			ancho = maxf(ancho, unidad.datos.radio * 2.0 + ENTRE_VEHICULOS)
			hondo = maxf(hondo, unidad.datos.radio * 2.0 + ENTRE_VEHICULOS)
	var columnas := clampi(floori(desde.distance_to(hasta) / ancho) + 1, 1, grupo.size())
	var filas := ceili(grupo.size() / float(columnas))
	for fila in filas:
		for i in grupo.size():
			var columna := i * columnas / grupo.size()
			if i - ceili(columna * grupo.size() / float(columnas)) != fila:
				continue
			var ideal := desde.lerp(hasta, 0.5 if columnas == 1 else columna / (columnas - 1.0)) - mira * (atras + fila * hondo)
			var lugar := _para_vehiculo(sim, grupo[i], ideal, ocupadas) if grupo[i].datos.es_vehiculo \
				else _para_soldado(sim, grupo[i], ideal, mira, ocupadas)
			lugares[grupo[i].id] = lugar
			Formacion.reservar(lugar, ocupadas, grupo[i].datos.radio)
	return atras + (filas - 1) * hondo


## Su lugar en la línea o, si a unos pasos queda mejor cubierto de ese lado, ese otro.
static func _para_soldado(sim: Simulacion, unidad: Unidad, ideal: Vector2, mira: Vector2,
		ocupadas: Dictionary[Vector2i, bool]) -> Vector2:
	var zona := sim.rutas.zona(Vector2i(unidad.posicion.floor()))
	var centro := Vector2i(ideal.floor())
	var mejor := Vector2.INF
	var puntos := -INF
	if sim.rutas.zona(centro) == zona and sim.rutas.cabe(ideal) and Formacion.hay_espacio(ideal, ocupadas):
		mejor = ideal
		puntos = IASoldado.abrigo(sim.mapa, centro, mira)
	var pasos := ceili(CORRERSE)
	for y in range(-pasos, pasos + 1):
		for x in range(-pasos, pasos + 1):
			var celda := centro + Vector2i(x, y)
			var lugar := Vector2(celda) + Vector2(0.5, 0.5)
			var lejos := lugar.distance_to(ideal)
			if lejos > CORRERSE or ocupadas.has(celda) or sim.rutas.zona(celda) != zona:
				continue
			var suyos := IASoldado.abrigo(sim.mapa, celda, mira) - lejos * COSTO_POR_METRO
			if suyos > puntos + 0.001:
				puntos = suyos
				mejor = lugar
	if mejor != Vector2.INF:
		return mejor
	var cerca := sim.rutas.celda_cercana(ideal, zona, ocupadas)
	return unidad.posicion if cerca == BuscadorRutas.NINGUNA else Vector2(cerca) + Vector2(0.5, 0.5)


static func _para_vehiculo(sim: Simulacion, unidad: Unidad, ideal: Vector2, ocupadas: Dictionary[Vector2i, bool]) -> Vector2:
	var solo: Array[Unidad] = [unidad]
	return Formacion.repartir(solo, ideal, sim.rutas, sim.rutas_vehiculo, ocupadas, sim.rutas_tanque)[unidad.id]
