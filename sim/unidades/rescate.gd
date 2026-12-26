class_name Rescate
extends RefCounted
## Soldados que arrastran a un compañero herido (DISENO.md, "Heridos a cuestas y prisioneros").
##
## Por su cuenta, uno sin órdenes lo quita de la línea de fuego y vuelve a su sitio.
## Con orden de arrastrar lo lleva con el médico o al hospital más cercano.
## Cualquier otra orden hace que lo suelte donde esté.

## Hasta dónde se aleja de lo que cuida quien va por su cuenta.
const RADIO := 12.0
## A cuántos metros del herido busca un sitio a cubierto.
const RADIO_DE_ABRIGO := 9
## Cuánta más protección (de 0 a 1) debe dar ese sitio para que valga la pena.
const MEJORA := 0.3
const COSTO_POR_METRO := 0.03
## Metros que está dispuesto a caminar: hasta el herido, y de ahí al sitio.
const CAMINATA_MAXIMA := 20.0
const ARRASTRE_MAXIMO := 16.0
## Cuántos de los mejores sitios revisa.
const SITIOS := 5
## Compañeros que siguen peleando a su lado: si no, no puede dejar de disparar.
const LO_CUBREN := 2
const RADIO_DE_APOYO := 15.0
const AMENAZAS := 4
const RADIO_DE_AMENAZA := 45.0
## El cuerpo va a esta distancia de quien tira de él.
const A_RASTRAS := 0.95
const TICKS_ENTRE_BUSQUEDAS := 10


func avanzar(sim: Simulacion) -> void:
	for caido in sim.heridos:
		caido.posicion_anterior = caido.posicion
	for unidad in sim.unidades:
		if unidad.arrastra:
			_trabajar(sim, unidad)
		elif not sim.heridos.is_empty() and (sim.tick + unidad.id) % TICKS_ENTRE_BUSQUEDAS == 0:
			_buscar(sim, unidad)


## Quien puede dejar lo que hace: a pie, sin órdenes ni otro trabajo.
static func desocupado(unidad: Unidad) -> bool:
	return unidad.tarea == null and not unidad.mantener and unidad.dentro == 0 and unidad.arrastra == 0 \
		and unidad.va_por == 0 and unidad.iniciativa == 0 and puede_arrastrar(unidad.datos)


## El médico tiene algo mejor que hacer; el ingeniero y el operador, su propio trabajo.
static func puede_arrastrar(datos: DatosUnidad) -> bool:
	return not datos.es_vehiculo and not datos.sana and datos.dron == null and datos.defensas.is_empty()


## A dónde se lleva a un herido: el médico propio o la puerta del hospital más cercano. INF si no hay.
static func donde_atienden(sim: Simulacion, bando: int, desde: Vector2) -> Vector2:
	var mejor := Vector2.INF
	for unidad in sim.unidades:
		if unidad.bando == bando and unidad.datos.sana and unidad.dentro == 0 \
				and unidad.posicion.distance_squared_to(desde) < mejor.distance_squared_to(desde):
			mejor = unidad.posicion
	for edificio in sim.edificios:
		if edificio.bando == bando and edificio.datos.cura and edificio.vida > 0.0 and edificio.terminado() \
				and edificio.fachada(desde).distance_squared_to(desde) < mejor.distance_squared_to(desde):
			mejor = edificio.fachada(desde)
	return mejor


static func lo_arrastran(sim: Simulacion, caido: Unidad) -> bool:
	return sim.unidades.any(func(u: Unidad) -> bool: return u.arrastra == caido.id)


func _trabajar(sim: Simulacion, unidad: Unidad) -> void:
	var caido := sim.herido(unidad.arrastra)
	if caido == null or _ya_lo_atienden(sim, caido):
		_soltar(sim, unidad)
	elif not unidad.sujeta:
		if Sanidad.puede_tocar(sim, unidad, caido):
			_sujetar(sim, unidad, caido)
		elif not unidad.se_mueve():
			sim.movimiento.ir_a(unidad, caido.posicion)
			if not unidad.se_mueve():
				_soltar(sim, unidad)
	elif not unidad.se_mueve():
		_soltar(sim, unidad)
	else:
		_tirar_de(sim, unidad, caido)


func _ya_lo_atienden(sim: Simulacion, caido: Unidad) -> bool:
	return sim.unidades.any(func(u: Unidad) -> bool:
		return u.atiende == caido.id and Sanidad.puede_tocar(sim, u, caido))


func _sujetar(sim: Simulacion, unidad: Unidad, caido: Unidad) -> void:
	var meta := unidad.abrigo
	if unidad.tarea:
		meta = donde_atienden(sim, unidad.bando, caido.posicion)
		if meta == Vector2.INF:
			meta = _abrigo(sim, unidad, caido, false)
	if meta == Vector2.INF:
		_soltar(sim, unidad)
		return
	unidad.sujeta = true
	if unidad.tarea:
		sim.acercar(unidad, meta)
	else:
		sim.movimiento.ir_a(unidad, meta)


## Va detrás como si tirara de una cuerda. Si no cabe ahí, queda a sus pies.
func _tirar_de(sim: Simulacion, unidad: Unidad, caido: Unidad) -> void:
	var tramo := caido.posicion - unidad.posicion
	if tramo.length() <= A_RASTRAS:
		return
	var lugar := unidad.posicion + tramo.normalized() * A_RASTRAS
	caido.posicion = lugar if sim.rutas.cabe(lugar) and sim.rutas.paso_libre(unidad.posicion, lugar) else unidad.posicion
	# Va boca arriba, con la cabeza hacia quien tira de él.
	caido.mirando = tramo.normalized()


## Lo deja donde está y sigue con su orden, o vuelve a lo que cuidaba.
func _soltar(sim: Simulacion, unidad: Unidad) -> void:
	unidad.arrastra = 0
	unidad.sujeta = false
	if unidad.tarea:
		sim.movimiento.detener(unidad)
		unidad.tarea.destino = unidad.posicion
		sim.terminar_tarea(unidad)
	elif unidad.posicion.distance_to(unidad.ancla) > 1.0:
		sim.movimiento.ir_a(unidad, unidad.ancla)


func _buscar(sim: Simulacion, unidad: Unidad) -> void:
	if not desocupado(unidad) or unidad.esta_suprimida():
		return
	for caido in sim.heridos:
		if caido.bando != unidad.bando or caido.posicion.distance_to(unidad.ancla) > RADIO \
				or not _lo_cubren(sim, unidad) \
				or lo_arrastran(sim, caido) \
				or sim.unidades.any(func(u: Unidad) -> bool: return u.atiende == caido.id) \
				or Sanidad.caminata(sim, unidad.posicion, caido.posicion) > CAMINATA_MAXIMA:
			continue
		var abrigo := _abrigo(sim, unidad, caido, true)
		if abrigo == Vector2.INF:
			continue
		unidad.arrastra = caido.id
		unidad.abrigo = abrigo
		unidad.plantada = false
		unidad.motivo = "Quita a un herido de la línea de fuego"
		sim.movimiento.ir_a(unidad, caido.posicion)
		return


func _lo_cubren(sim: Simulacion, unidad: Unidad) -> bool:
	var cuantos := 0
	for otra in sim.unidades:
		cuantos += int(otra != unidad and otra.bando == unidad.bando and otra.arrastra == 0
			and otra.posicion.distance_to(unidad.posicion) <= RADIO_DE_APOYO)
	return cuantos >= LO_CUBREN


## El sitio próximo que mejor lo tapa de los enemigos a la vista. INF si ya está bien donde
## cayó o no hay ninguno mejor. "atado" es no salirse de lo que cuida.
func _abrigo(sim: Simulacion, unidad: Unidad, caido: Unidad, atado: bool) -> Vector2:
	var amenazas: Array[Unidad] = []
	for otra in sim.unidades:
		if amenazas.size() < AMENAZAS and otra.bando != unidad.bando and sim.es_visible(otra) \
				and otra.posicion.distance_to(caido.posicion) <= RADIO_DE_AMENAZA:
			amenazas.append(otra)
	if amenazas.is_empty():
		return Vector2.INF
	var mejor := _proteccion(sim, caido.posicion, amenazas) + MEJORA
	var sitios: Array[Array] = []
	var centro := Vector2i(caido.posicion.floor())
	for y in range(-RADIO_DE_ABRIGO, RADIO_DE_ABRIGO + 1):
		for x in range(-RADIO_DE_ABRIGO, RADIO_DE_ABRIGO + 1):
			var celda := centro + Vector2i(x, y)
			var sitio := Vector2(celda) + Vector2(0.5, 0.5)
			var lejos := sitio.distance_to(caido.posicion)
			if lejos > RADIO_DE_ABRIGO or (atado and sitio.distance_to(unidad.ancla) > RADIO) \
					or not sim.mapa.contiene(celda) or not sim.mapa.mejor_cobertura(celda) \
					or not sim.rutas.cabe(sitio):
				continue
			var vale := _proteccion(sim, sitio, amenazas) - COSTO_POR_METRO * lejos
			if vale > mejor:
				sitios.append([vale, sitio])
	sitios.sort_custom(func(a: Array, b: Array) -> bool:
		return a[1] < b[1] if a[0] == b[0] else a[0] > b[0])
	for opcion in sitios.slice(0, SITIOS):
		if Sanidad.caminata(sim, caido.posicion, opcion[1]) <= ARRASTRE_MAXIMO:
			return opcion[1]
	return Vector2.INF


static func _proteccion(sim: Simulacion, lugar: Vector2, amenazas: Array[Unidad]) -> float:
	var suma := 0.0
	for amenaza in amenazas:
		suma += sim.mapa.proteccion(lugar, amenaza.posicion) if sim.mapa.vista_libre(amenaza.posicion, lugar) else 1.0
	return suma / amenazas.size()
