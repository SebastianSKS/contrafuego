class_name Maniobra
extends RefCounted
## Por dónde conviene llegarle a un enemigo: a cubierto, por donde nada lo tapa a él y sin
## cruzar el campo que está barriendo. La usan los comandantes: ver Mando.

## Rumbos que compara alrededor del enemigo, y cuántos de los mejores revisa con su camino real.
const RUMBOS := 12
const FINALISTAS := 3
## Parte de su alcance a la que se acerca: con algo de margen para que no se le escape.
const A_TIRO := 0.8
## Más próximo que esto ya no es rodear, es chocar. Un blindado se queda un poco más lejos.
const CERCA := 16.0
const LEJOS := 30.0
## Celdas alrededor de cada punto en las que busca con qué cubrirse.
const BUSCA := 3
const PUNTOS_ABRIGO := 60.0
const PUNTOS_DESCUBIERTO := 45.0
const PUNTOS_CRUCE := 30.0
const PUNTOS_VISTA := 15.0
const PUNTOS_ESPALDA := 50.0
const COSTO_POR_METRO := 0.6
## Lo que cuesta cada tramo del camino a la vista del enemigo, y cada cuántos metros se mira.
const COSTO_EXPUESTO := 7.0
const TRAMO := 6.0
const ALCANCE_ENEMIGO := 36.0
## Dos pelotones no llegan por el mismo lado: separados al menos estos radianes.
const APARTE := 0.7


## El lugar a donde mandar a ese grupo contra lo que hay en "blanco", o null si no hay por dónde.
## "apoyan" es donde están los que piden ayuda y "usados", los rumbos por los que ya va alguien.
## Devuelve {punto, rumbo, metros, expuesto}.
static func hacia(sim: Simulacion, grupo: Array[Unidad], blanco: Vector2, enemigos: Array[Unidad], apoyan: Vector2,
		flanquea: bool, usados: Array[float]) -> Variant:
	var guia := guia_de(grupo)
	var suyas := sim.rutas_de(guia.datos)
	var zona := suyas.zona(Vector2i(guia.posicion.floor()))
	var radio := clampf(guia.alcance() * A_TIRO, CERCA, LEJOS)
	var opciones: Array[Array] = []
	for i in RUMBOS:
		var rumbo := i * TAU / RUMBOS
		var punto := _con_que_cubrirse(sim, suyas, zona, blanco + Vector2.from_angle(rumbo) * radio, blanco)
		if punto == Vector2.INF:
			continue
		var vale := PUNTOS_ABRIGO * IASoldado.abrigo(sim.mapa, Vector2i(punto.floor()), punto.direction_to(blanco)) \
			+ (PUNTOS_VISTA if sim.mapa.vista_libre(punto, blanco) else 0.0) \
			- COSTO_POR_METRO * guia.posicion.distance_to(punto)
		if flanquea:
			vale += PUNTOS_DESCUBIERTO * _descubiertos(sim, enemigos, punto)
			# Lo mejor es tirarle desde un lado mientras los otros lo tienen ocupado de frente.
			vale += PUNTOS_CRUCE * absf(sin(angle_difference(blanco.angle_to_point(apoyan), rumbo)))
		for otro in usados:
			if absf(angle_difference(otro, rumbo)) < APARTE:
				vale -= PUNTOS_CRUCE
		opciones.append([vale, i, punto])
	opciones.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1] if a[0] == b[0] else a[0] > b[0])
	var mejor: Variant = null
	var vale_mejor := -INF
	for opcion in opciones.slice(0, FINALISTAS):
		var punto: Vector2 = opcion[2]
		var camino := suyas.ruta(guia.posicion, punto)
		if camino.is_empty():
			continue
		var metros := largo(guia.posicion, camino)
		var expuesto := _a_la_vista(sim, camino, guia.posicion, enemigos)
		# La distancia recta ya se contó: falta lo que rodea.
		var vale: float = opcion[0] - COSTO_POR_METRO * (metros - guia.posicion.distance_to(punto)) - COSTO_EXPUESTO * expuesto
		if vale > vale_mejor:
			vale_mejor = vale
			mejor = {punto = punto, rumbo = opcion[1] * TAU / RUMBOS, metros = metros, expuesto = expuesto}
	return mejor


## Quien representa al grupo: el más próximo a su centro. Con vehículos, el primero de ellos.
static func guia_de(grupo: Array[Unidad]) -> Unidad:
	var medio := centro_de(grupo)
	var mejor := grupo[0]
	for unidad in grupo:
		if unidad.datos.es_vehiculo:
			return unidad
		if unidad.posicion.distance_squared_to(medio) < mejor.posicion.distance_squared_to(medio):
			mejor = unidad
	return mejor


static func centro_de(grupo: Array[Unidad]) -> Vector2:
	var suma := Vector2.ZERO
	for unidad in grupo:
		suma += unidad.posicion
	return suma / grupo.size()


static func largo(desde: Vector2, camino: PackedVector2Array) -> float:
	var suma := 0.0
	var anterior := desde
	for punto in camino:
		suma += anterior.distance_to(punto)
		anterior = punto
	return suma


## La celda a la que se llega, cerca de ese punto, que mejor tapa del enemigo. INF si no hay.
static func _con_que_cubrirse(sim: Simulacion, suyas: BuscadorRutas, zona: int, punto: Vector2, blanco: Vector2) -> Vector2:
	var centro := Vector2i(punto.floor())
	var mejor := Vector2.INF
	var vale := -INF
	for y in range(-BUSCA, BUSCA + 1):
		for x in range(-BUSCA, BUSCA + 1):
			var celda := centro + Vector2i(x, y)
			if not sim.mapa.contiene(celda) or suyas.zona(celda) != zona or sim.mapa.esta_cerrada(celda):
				continue
			var sitio := Vector2(celda) + Vector2(0.5, 0.5)
			var tapa := IASoldado.abrigo(sim.mapa, celda, sitio.direction_to(blanco)) - 0.04 * Vector2(x, y).length()
			if tapa > vale:
				vale = tapa
				mejor = sitio
	return mejor


## De 0 a 1: cuántos de ellos no tienen nada que los tape de quien les tire desde ahí. Contra
## un blindado cuenta que sea por la espalda.
static func _descubiertos(sim: Simulacion, enemigos: Array[Unidad], desde: Vector2) -> float:
	if enemigos.is_empty():
		return 0.0
	var suma := 0.0
	for enemigo in enemigos:
		if enemigo.datos.es_vehiculo:
			suma += PUNTOS_ESPALDA / PUNTOS_DESCUBIERTO * clampf(
				-enemigo.posicion.direction_to(desde).dot(enemigo.mirando), 0.0, 1.0)
		elif enemigo.dentro == 0:
			suma += 1.0 - sim.mapa.proteccion(enemigo.posicion, desde)
	return suma / enemigos.size()


## Tramos del camino en los que alguno de ellos los tendría a tiro.
static func _a_la_vista(sim: Simulacion, camino: PackedVector2Array, desde: Vector2, enemigos: Array[Unidad]) -> int:
	var suma := 0
	var anterior := desde
	var falta := TRAMO
	for punto in camino:
		while anterior.distance_to(punto) >= falta:
			anterior = anterior.move_toward(punto, falta)
			falta = TRAMO
			for enemigo in enemigos:
				if enemigo.posicion.distance_to(anterior) <= ALCANCE_ENEMIGO and sim.mapa.vista_libre(enemigo.posicion, anterior):
					suma += 1
					break
		falta -= anterior.distance_to(punto)
		anterior = punto
	return suma
