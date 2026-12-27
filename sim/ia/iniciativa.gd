class_name Iniciativa
extends RefCounted
## Lo que un soldado sin órdenes decide más allá de cubrirse (DISENO.md, "Iniciativa"):
## apoyar a un compañero, flanquear a quien está cubierto y replegarse malherido.
##
## Nunca con una orden por cumplir ni manteniendo la posición. No se aleja más de RADIO
## de lo que cuida (Unidad.ancla no cambia) y vuelve cuando pasa el peligro.
## Cualquier orden la cancela en el mismo tick: ver Simulacion._dejar_a_quien_ayuda.

enum { NINGUNA, APOYA, FLANQUEA, SE_REPLIEGA }

const NOMBRES: Array[String] = ["", "apoya a un compañero", "flanquea", "se repliega"]

const RADIO := 15.0
const TICKS_ENTRE_DECISIONES := 10
## Tras no hallar nada que hacer, espera antes de volver a buscar.
const TICKS_DE_ESPERA := 3 * Simulacion.TICKS_POR_SEGUNDO
## Sin disparar ni recibir fuego este tiempo, regresa.
const TICKS_DE_CALMA := 6 * Simulacion.TICKS_POR_SEGUNDO
const TICKS_BAJO_FUEGO := 2 * Simulacion.TICKS_POR_SEGUNDO
## Hasta dónde se entera de que un compañero pelea.
const OIDO := 25.0
## Cuántos van contra un mismo enemigo, para no dejar solo lo que cuidan.
const APOYAN := 3
const FLANQUEAN := 1
## Compañeros que deben seguir tirándole mientras uno lo rodea.
const LO_ENTRETIENEN := 2
const MALHERIDO := 0.4
const AMENAZAS := 4
const DISTANCIA_AMENAZA := 45.0
## Un sitio debe tapar al menos esto de quienes lo amenazan.
const ABRIGO := 0.35
const PUNTOS_FLANCO := 40.0
const COSTO_POR_METRO := 2.0
## Cuántos de los mejores sitios revisa a fondo, y cuánto está dispuesto a caminar.
const SITIOS := 8
const CAMINATA := 24.0
## Prefiere disparar con algo de margen, no justo en el límite de su arma.
const MARGEN := 0.95

## Sitios con cobertura a RADIO de cada celda. Se calculan una vez.
var _sitios: Dictionary[Vector2i, PackedVector2Array] = {}


func avanzar(sim: Simulacion) -> void:
	for unidad in sim.unidades:
		if (sim.tick + unidad.id) % TICKS_ENTRE_DECISIONES != 0:
			continue
		if unidad.iniciativa:
			_seguir(sim, unidad)
		if unidad.iniciativa != SE_REPLIEGA and _puede(unidad) and _corre_peligro(sim, unidad):
			_replegarse(sim, unidad)
		elif unidad.iniciativa == NINGUNA and sim.tick >= unidad.piensa_en \
				and not unidad.se_mueve() and _puede(unidad):
			_buscar_pelea(sim, unidad)


## El mapa cambió: lo que se sabía de las coberturas ya no vale.
func olvidar_sitios() -> void:
	_sitios.clear()


func _puede(unidad: Unidad) -> bool:
	return unidad.tarea == null and not unidad.mantener and unidad.dentro == 0 and unidad.arrastra == 0 \
		and unidad.va_por == 0 and not unidad.datos.arma.indirecta and Rescate.puede_arrastrar(unidad.datos)


static func _bajo_fuego(sim: Simulacion, unidad: Unidad) -> bool:
	return sim.tick - unidad.bajo_fuego_en <= TICKS_BAJO_FUEGO


func _seguir(sim: Simulacion, unidad: Unidad) -> void:
	if unidad.se_mueve() or unidad.objetivo or _bajo_fuego(sim, unidad):
		unidad.calma_en = sim.tick + TICKS_DE_CALMA
	elif sim.tick >= unidad.calma_en:
		unidad.iniciativa = NINGUNA
		unidad.piensa_en = sim.tick + TICKS_DE_ESPERA
		unidad.motivo = "Vuelve a su puesto"
		sim.movimiento.ir_a(unidad, unidad.ancla)


func _empezar(sim: Simulacion, unidad: Unidad, cual: int, sitio: Vector2, motivo: String) -> void:
	unidad.iniciativa = cual
	unidad.calma_en = sim.tick + TICKS_DE_CALMA
	unidad.motivo = motivo
	unidad.plantada = false
	unidad.recien_llegada = false
	sim.movimiento.ir_a(unidad, sitio)


## Malherido y recibiendo fuego. Si ya lo clavaron no puede irse.
func _corre_peligro(sim: Simulacion, unidad: Unidad) -> bool:
	return sim.tick >= unidad.piensa_en and unidad.vida <= unidad.datos.vida * MALHERIDO \
		and _bajo_fuego(sim, unidad) and not unidad.esta_suprimida()


## Va al sitio más próximo donde ningún enemigo a la vista lo tenga a tiro.
func _replegarse(sim: Simulacion, unidad: Unidad) -> void:
	unidad.piensa_en = sim.tick + TICKS_DE_ESPERA
	var amenazas := _amenazas(sim, unidad.bando, unidad.posicion)
	if amenazas.is_empty():
		return
	var cerca := unidad.posicion.distance_to(amenazas[0].posicion)
	var opciones: Array[Array] = []
	for sitio in _libres(sim, unidad):
		# Alejarse, no pasar junto a ellos.
		if sitio.distance_to(amenazas[0].posicion) >= cerca - 1.0:
			opciones.append([-unidad.posicion.distance_to(sitio), sitio])
	var elegido := _primero(sim, unidad, opciones, func(sitio: Vector2) -> bool:
		return not amenazas.any(func(a: Unidad) -> bool: return sim.mapa.vista_libre(a.posicion, sitio)))
	if elegido != Vector2.INF:
		_empezar(sim, unidad, SE_REPLIEGA, elegido, "Se repliega: está malherido")


func _buscar_pelea(sim: Simulacion, unidad: Unidad) -> void:
	if unidad.sin_fuego or unidad.esta_suprimida() or unidad.vida <= unidad.datos.vida * MALHERIDO:
		return
	var enemigo: Unidad = null
	var flanquea := unidad.objetivo != 0
	if flanquea:
		enemigo = sim.unidad(unidad.objetivo)
		if enemigo == null or enemigo.dentro or enemigo.datos.es_vehiculo \
				or sim.mapa.proteccion(enemigo.posicion, unidad.posicion) <= 0.0 \
				or _cuantos(sim, unidad, enemigo.id, NINGUNA) < LO_ENTRETIENEN \
				or _cuantos(sim, unidad, enemigo.id, FLANQUEA) >= FLANQUEAN:
			return
	else:
		enemigo = _contra_quien_pelean(sim, unidad)
		if enemigo == null:
			return
	unidad.piensa_en = sim.tick + TICKS_DE_ESPERA
	var elegido := _sitio_de_tiro(sim, unidad, enemigo, flanquea)
	if elegido == Vector2.INF:
		return
	unidad.contra = enemigo.id
	if flanquea:
		_empezar(sim, unidad, FLANQUEA, elegido, "Flanquea a un enemigo cubierto")
	else:
		_empezar(sim, unidad, APOYA, elegido, "Apoya a un compañero")


## Compañeros próximos que le tiran sin moverse de su lugar (NINGUNA) o que ya fueron por él.
func _cuantos(sim: Simulacion, unidad: Unidad, enemigo: int, cual: int) -> int:
	var suma := 0
	for otra in sim.unidades:
		if otra == unidad or otra.bando != unidad.bando or otra.iniciativa != cual:
			continue
		if cual == NINGUNA:
			suma += int(otra.objetivo == enemigo and otra.posicion.distance_to(unidad.ancla) <= OIDO)
		else:
			suma += int(otra.contra == enemigo)
	return suma


## El enemigo a la vista más próximo al que un compañero cercano le tira. null si no hay.
func _contra_quien_pelean(sim: Simulacion, unidad: Unidad) -> Unidad:
	var mejor: Unidad = null
	var cerca := INF
	for otra in sim.unidades:
		if otra == unidad or otra.bando != unidad.bando or otra.objetivo == 0 \
				or otra.posicion.distance_to(unidad.ancla) > OIDO:
			continue
		var enemigo := sim.unidad(otra.objetivo)
		if enemigo == null or enemigo == mejor or not sim.es_visible(enemigo) or not Combate.prefiere(unidad, enemigo):
			continue
		var lejos := enemigo.posicion.distance_to(unidad.ancla)
		if lejos < cerca and lejos <= unidad.datos.arma.alcance + RADIO \
				and _cuantos(sim, unidad, enemigo.id, APOYA) < APOYAN:
			mejor = enemigo
			cerca = lejos
	return mejor


## Un sitio a cubierto desde el que le puede tirar. Al flanquear, además por donde nada lo tapa.
func _sitio_de_tiro(sim: Simulacion, unidad: Unidad, enemigo: Unidad, flanquea: bool) -> Vector2:
	var amenazas := _amenazas(sim, unidad.bando, enemigo.posicion)
	if amenazas.is_empty():
		amenazas.append(enemigo)
	var arma := unidad.datos.arma
	var opciones: Array[Array] = []
	for sitio in _libres(sim, unidad):
		var lejos := sitio.distance_to(enemigo.posicion)
		if lejos > arma.alcance * MARGEN or lejos < arma.alcance_minimo:
			continue
		var descubierto := sim.mapa.proteccion(enemigo.posicion, sitio) <= 0.0
		if flanquea and not descubierto:
			continue
		var abrigo := 0.0
		for amenaza in amenazas:
			abrigo += sim.mapa.proteccion(sitio, amenaza.posicion)
		abrigo /= amenazas.size()
		if abrigo >= ABRIGO:
			opciones.append([100.0 * abrigo + (PUNTOS_FLANCO if descubierto else 0.0)
				- COSTO_POR_METRO * unidad.posicion.distance_to(sitio), sitio])
	return _primero(sim, unidad, opciones, func(sitio: Vector2) -> bool:
		return sim.mapa.vista_libre(sitio, enemigo.posicion))


## De los mejores sitios ({puntos, sitio}), el primero que sirve y queda a una caminata corta.
func _primero(sim: Simulacion, unidad: Unidad, opciones: Array[Array], sirve: Callable) -> Vector2:
	opciones.sort_custom(func(a: Array, b: Array) -> bool:
		return a[1] < b[1] if a[0] == b[0] else a[0] > b[0])
	var revisados := 0
	for opcion in opciones:
		if not sirve.call(opcion[1]):
			continue
		if Sanidad.caminata(sim, unidad.posicion, opcion[1]) <= CAMINATA:
			return opcion[1]
		revisados += 1
		if revisados >= SITIOS:
			break
	return Vector2.INF


## Los enemigos a la vista más cercanos a ese lugar, del más próximo al más lejano.
func _amenazas(sim: Simulacion, bando: int, lugar: Vector2) -> Array[Unidad]:
	var todas: Array[Unidad] = []
	for otra in sim.unidades:
		if otra.bando != bando and sim.es_visible(otra) and not otra.datos.arma.indirecta \
				and otra.posicion.distance_to(lugar) <= DISTANCIA_AMENAZA:
			todas.append(otra)
	todas.sort_custom(func(a: Unidad, b: Unidad) -> bool:
		var de_a := a.posicion.distance_squared_to(lugar)
		var de_b := b.posicion.distance_squared_to(lugar)
		return a.id < b.id if de_a == de_b else de_a < de_b)
	return todas.slice(0, AMENAZAS)


## Sitios con cobertura a RADIO de lo que cuida que nadie ocupa ni va a ocupar.
func _libres(sim: Simulacion, unidad: Unidad) -> PackedVector2Array:
	var celda := Vector2i(unidad.ancla.floor())
	if not _sitios.has(celda):
		_sitios[celda] = _buscar_sitios(sim, celda)
	var ocupadas: Dictionary[Vector2i, bool] = {}
	for otra in sim.unidades:
		if otra != unidad and otra.dentro == 0:
			ocupadas[Vector2i(otra.posicion.floor())] = true
			ocupadas[Vector2i(otra.destino_final().floor())] = true
	for defensa in sim.defensas:
		if defensa.datos.freno < 1.0:
			for ocupada in defensa.celdas():
				ocupadas[ocupada] = true
	# Quien cuida un punto de suministro no lo deja para ir a pelear.
	var punto := sim.economia.punto_en(unidad.ancla)
	var libres: PackedVector2Array = []
	for sitio in _sitios[celda]:
		if sitio.distance_to(unidad.ancla) <= RADIO and not ocupadas.has(Vector2i(sitio)) \
				and (punto == null or punto.contiene(sitio)):
			libres.append(sitio)
	return libres


func _buscar_sitios(sim: Simulacion, centro: Vector2i) -> PackedVector2Array:
	var hallados: PackedVector2Array = []
	var radio := ceili(RADIO)
	for y in range(-radio, radio + 1):
		for x in range(-radio, radio + 1):
			var celda := centro + Vector2i(x, y)
			var sitio := Vector2(celda) + Vector2(0.5, 0.5)
			if x * x + y * y <= (radio + 1) * (radio + 1) and sim.mapa.contiene(celda) \
					and sim.mapa.mejor_cobertura(celda) and sim.rutas.cabe(sitio):
				hallados.append(sitio)
	return hallados
