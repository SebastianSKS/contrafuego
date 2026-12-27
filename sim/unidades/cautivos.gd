class_name Cautivos
extends RefCounted
## Soldados que se rinden y prisioneros (DISENO.md, "Heridos a cuestas y prisioneros").
##
## Quien se rinde sale de Simulacion.unidades y espera en Simulacion.rendidos: nadie le
## dispara. Un enemigo a pie que se acerque lo toma prisionero y él camina a la base de
## ese bando; si antes llega uno de los suyos, queda libre.
##
## Nunca se rinde quien tiene una orden por cumplir ni quien mantiene su posición.

const NADIE := -1
## Cuándo se rinde: malherido, clavado por el fuego, solo y contra varios.
const MALHERIDO := 0.45
const CLAVADO := 0.5
const SOLEDAD := 14.0
const RODEADO := 28.0
const CONTRA := 2
const TICKS_ENTRE_DUDAS := 10
## A esta distancia se le toma prisionero o se le libera.
const ALCANCE := 3.0
## Hasta dónde va por él quien no tiene órdenes, y qué tan lejos debe estar el peligro.
const RADIO := 10.0
const SIN_PELIGRO := 30.0
## Si en este tiempo ningún enemigo anda cerca, se escapa.
const TICKS_PARA_ESCAPAR := 30 * Simulacion.TICKS_POR_SEGUNDO
const VIGILADO := 25.0
const VELOCIDAD := 2.4
## Metros a la puerta de la base donde lo entregan, y lo que paga lo que cuenta.
const EN_LA_PUERTA := 3.0
const INFORMES := 40


func avanzar(sim: Simulacion) -> void:
	for unidad in sim.unidades:
		if (sim.tick + unidad.id) % TICKS_ENTRE_DUDAS == 0 and _se_rinde(sim, unidad):
			rendir(sim, unidad)
	if sim.unidades.any(func(u: Unidad) -> bool: return u.rendida_en >= 0):
		sim.unidades = sim.unidades.filter(func(u: Unidad) -> bool: return u.rendida_en < 0)
	for unidad in sim.unidades:
		if unidad.va_por:
			_ir_por_el(sim, unidad)
		elif not sim.rendidos.is_empty() and (sim.tick + unidad.id) % TICKS_ENTRE_DUDAS == 0:
			_buscar(sim, unidad)
	var siguen: Array[Unidad] = []
	for rendido in sim.rendidos:
		if _sigue(sim, rendido):
			siguen.append(rendido)
	sim.rendidos = siguen


func _se_rinde(sim: Simulacion, unidad: Unidad) -> bool:
	if unidad.tarea or unidad.mantener or unidad.patrulla or unidad.dentro or unidad.datos.es_vehiculo or unidad.arrastra \
			or unidad.vida > unidad.datos.vida * MALHERIDO or unidad.supresion < CLAVADO \
			or not sim.es_visible(unidad):
		return false
	var contra := 0
	for otra in sim.unidades:
		if otra == unidad:
			continue
		var lejos := otra.posicion.distance_to(unidad.posicion)
		if otra.bando == unidad.bando:
			if lejos <= SOLEDAD:
				return false
		elif lejos <= RODEADO and sim.es_visible(otra) and otra.datos.arma.alcance > 0.0:
			contra += 1
	return contra >= CONTRA


func rendir(sim: Simulacion, unidad: Unidad) -> void:
	sim.movimiento.detener(unidad)
	unidad.objetivo = 0
	unidad.dron = 0
	unidad.atiende = 0
	unidad.labora = 0
	unidad.va_por = 0
	unidad.iniciativa = 0
	unidad.supresion = 0.0
	unidad.rendida_en = sim.tick
	unidad.captor = NADIE
	unidad.posicion_anterior = unidad.posicion
	sim._por_id.erase(unidad.id)
	sim.rendidos.append(unidad)
	sim.anotar({tipo = Simulacion.Evento.RENDIDO, id = unidad.id, bando = unidad.bando,
		quien = Escalafon.tratamiento(unidad)})


## Devuelve si sigue rendido o preso después de este tick.
func _sigue(sim: Simulacion, rendido: Unidad) -> bool:
	rendido.posicion_anterior = rendido.posicion
	var cerca: Unidad = null
	for unidad in sim.unidades:
		var lejos := unidad.posicion.distance_to(rendido.posicion)
		if unidad.bando != rendido.bando and rendido.captor == NADIE and lejos <= VIGILADO:
			# Mientras lo tengan a la vista no se mueve de ahí.
			rendido.rendida_en = sim.tick
			if rendido.visto_hasta <= sim.tick + 2 and sim.mapa.vista_libre(unidad.posicion, rendido.posicion):
				rendido.visto_hasta = sim.tick + Simulacion.TICKS_POR_SEGUNDO
		if lejos <= ALCANCE and not unidad.datos.es_vehiculo and unidad.dentro == 0 \
				and (cerca == null or lejos < cerca.posicion.distance_to(rendido.posicion)) \
				and sim.mapa.vista_libre(unidad.posicion, rendido.posicion):
			cerca = unidad
	if cerca and cerca.bando == rendido.bando:
		_liberar(sim, rendido, false)
		return false
	if rendido.captor == NADIE:
		if cerca:
			rendido.captor = cerca.bando
			sim.anotar({tipo = Simulacion.Evento.PRESO, id = rendido.id, bando = rendido.bando,
				quien = Escalafon.tratamiento(rendido)})
		elif sim.tick - rendido.rendida_en >= TICKS_PARA_ESCAPAR:
			if sim.zonas.activa and rendido.bando == Zonas.RIVAL:
				# Ya no tiene con quién volver.
				sim.marcharse(rendido)
				return false
			_liberar(sim, rendido, true)
			return false
		return true
	return not _caminar(sim, rendido)


## Va hacia la base de quien lo tomó. Devuelve si ya llegó.
func _caminar(sim: Simulacion, preso: Unidad) -> bool:
	var base := _base(sim, preso)
	if base == null:
		preso.ruta.clear()
		return false
	var puerta := base.fachada(preso.posicion)
	if puerta.distance_to(preso.posicion) <= EN_LA_PUERTA:
		sim.presos[preso.captor] += 1
		sim.economia.mover(preso.captor, "presos", INFORMES)
		sim.informe.perdio(sim, preso, true)
		sim.anotar({tipo = Simulacion.Evento.ENTREGADO, id = preso.id, bando = preso.bando, cantidad = INFORMES,
			quien = Escalafon.tratamiento(preso)})
		return true
	# De vez en cuando revisa el camino: pudo cambiar el mapa o caer la base.
	if preso.ruta.is_empty() or (sim.tick + preso.id) % (2 * Simulacion.TICKS_POR_SEGUNDO) == 0:
		var zona := sim.rutas.zona(Vector2i(preso.posicion.floor()))
		var celda := sim.rutas.celda_cercana(puerta, zona, {})
		if celda != BuscadorRutas.NINGUNA:
			preso.ruta = sim.rutas.enderezar(preso.posicion,
				sim.rutas.ruta(preso.posicion, Vector2(celda) + Vector2(0.5, 0.5)))
	var queda := VELOCIDAD * Simulacion.DURACION_TICK
	while queda > 0.0 and not preso.ruta.is_empty():
		var tramo := preso.ruta[0] - preso.posicion
		if tramo.length() > 0.01:
			preso.mirando = tramo.normalized()
		preso.posicion = preso.posicion.move_toward(preso.ruta[0], queda)
		if tramo.length() > queda:
			break
		queda -= tramo.length()
		preso.ruta.remove_at(0)
	return false


## El edificio terminado más cercano de quien lo tomó, o null.
func _base(sim: Simulacion, preso: Unidad) -> Edificio:
	var mejor: Edificio = null
	var cerca := INF
	for edificio in sim.edificios:
		var lejos := edificio.fachada(preso.posicion).distance_to(preso.posicion)
		if edificio.bando == preso.captor and edificio.vida > 0.0 and edificio.terminado() and lejos < cerca:
			mejor = edificio
			cerca = lejos
	return mejor


func _liberar(sim: Simulacion, rendido: Unidad, escapo: bool) -> void:
	rendido.rendida_en = -1
	rendido.captor = NADIE
	rendido.ruta.clear()
	rendido.puesto = rendido.posicion
	rendido.puesto_flexible = true
	rendido.ancla = rendido.posicion
	rendido.recien_llegada = true
	sim.unidades.append(rendido)
	sim._por_id[rendido.id] = rendido
	sim.anotar({tipo = Simulacion.Evento.LIBRE, id = rendido.id, bando = rendido.bando, escapo = escapo,
		quien = Escalafon.tratamiento(rendido)})


## Sin órdenes, va por el rendido más próximo si no hay enemigos cerca, sea ajeno o suyo.
func _buscar(sim: Simulacion, unidad: Unidad) -> void:
	if not Rescate.desocupado(unidad) or unidad.objetivo:
		return
	for rendido in sim.rendidos:
		if rendido.captor == NADIE and rendido.posicion.distance_to(unidad.ancla) <= RADIO \
				and not hay_peligro(sim, unidad.bando, rendido.posicion) \
				and not sim.unidades.any(func(u: Unidad) -> bool: return u.bando == unidad.bando and u.va_por == rendido.id) \
				and Sanidad.caminata(sim, unidad.posicion, rendido.posicion) <= Rescate.CAMINATA_MAXIMA:
			unidad.va_por = rendido.id
			unidad.motivo = "Va por alguien que se rindió"
			sim.movimiento.ir_a(unidad, rendido.posicion)
			return


## Si ese bando ve a un enemigo cerca de ahí.
static func hay_peligro(sim: Simulacion, bando: int, lugar: Vector2) -> bool:
	return sim.unidades.any(func(u: Unidad) -> bool:
		return u.bando != bando and sim.es_visible(u) and u.posicion.distance_to(lugar) <= SIN_PELIGRO)


func _ir_por_el(sim: Simulacion, unidad: Unidad) -> void:
	var rendido := sim.rendido(unidad.va_por)
	if rendido and rendido.captor == NADIE and unidad.se_mueve() and unidad.objetivo == 0:
		return
	unidad.va_por = 0
	if unidad.posicion.distance_to(unidad.ancla) > 1.0:
		sim.movimiento.ir_a(unidad, unidad.ancla)
	else:
		sim.movimiento.detener(unidad)
