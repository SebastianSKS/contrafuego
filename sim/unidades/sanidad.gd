class_name Sanidad
extends RefCounted
## Heridos y médicos (DISENO.md, "Heridos y médico").
##
## Un herido sale de Simulacion.unidades y espera en Simulacion.heridos: es la
## misma Unidad, con su id, así que al levantarse sigue siendo él.

const TICKS_DE_VIDA := 45 * Simulacion.TICKS_POR_SEGUNDO
const TICKS_DE_ATENCION := 4 * Simulacion.TICKS_POR_SEGUNDO
## Parte de su vida con la que se levanta.
const VIDA_AL_LEVANTARSE := 0.4
## Metros a los que un médico sin órdenes va por un herido.
const RADIO := 12.0
## Si para llegar hay que rodear más que esto, no va por su cuenta.
const RODEO_MAXIMO := 26.0
## A esta distancia ya lo puede atender.
const ALCANCE := 1.5
## Junto a un hospital propio se levanta sin médico, a este ritmo.
const EN_EL_HOSPITAL := 0.5
const TICKS_ENTRE_BUSQUEDAS := 10
## Vida por segundo que devuelve a quien sigue en pie, hasta dónde y a cuántos metros.
const CURACION := 5.0
const TOPE_DE_CURACION := 0.7
const RADIO_DE_CURACION := 6.0


func avanzar(sim: Simulacion) -> void:
	var en_manos: Dictionary[int, bool] = {}
	for unidad in sim.unidades:
		if unidad.datos.sana:
			_trabajar(sim, unidad, en_manos)
	if sim.heridos.is_empty():
		return
	var siguen: Array[Unidad] = []
	for caido in sim.heridos:
		if caido.atencion >= TICKS_DE_ATENCION:
			_levantar(sim, caido)
		elif not en_manos.has(caido.id) and Economia.atendido(sim, caido):
			caido.atencion += EN_EL_HOSPITAL
			caido.muere_en += 1
			siguen.append(caido)
		elif en_manos.has(caido.id):
			# Mientras lo atienden no empeora.
			caido.muere_en += 1
			siguen.append(caido)
		elif sim.tick >= caido.muere_en:
			sim.dar_por_muerta(caido)
		else:
			siguen.append(caido)
	sim.heridos = siguen


## Deja fuera de combate a un soldado que se quedó sin vida.
func derribar(sim: Simulacion, unidad: Unidad) -> void:
	# A quien cae dentro de una casa lo sacan a la puerta.
	sim.guarnicion.salir(sim, unidad)
	unidad.vida = 0.0
	unidad.muere_en = sim.tick + TICKS_DE_VIDA
	unidad.atencion = 0.0
	unidad.atiende = 0
	unidad.labora = 0
	unidad.arrastra = 0
	unidad.sujeta = false
	unidad.va_por = 0
	unidad.iniciativa = 0
	unidad.dron = 0
	unidad.objetivo = 0
	unidad.supresion = 0.0
	unidad.tarea = null
	unidad.pendientes.clear()
	unidad.ruta.clear()
	unidad.ruta_por_enderezar = false
	unidad.plantada = false
	unidad.mantener = false
	unidad.posicion_anterior = unidad.posicion
	sim.heridos.append(unidad)
	sim.anotar({tipo = Simulacion.Evento.HERIDO, id = unidad.id, lugar = unidad.posicion,
		bando = unidad.bando})


## Si algún combatiente cercano de su bando está detenido disparando.
static func pelean_a_su_lado(sim: Simulacion, medico: Unidad) -> bool:
	return sim.unidades.any(func(u: Unidad) -> bool:
		return u.objetivo != 0 and u.bando == medico.bando and not u.datos.sana and not u.datos.dron \
			and not u.camina() \
			and u.posicion.distance_squared_to(medico.posicion) <= RADIO * RADIO)


static func puede_tocar(sim: Simulacion, medico: Unidad, caido: Unidad) -> bool:
	return medico.posicion.distance_to(caido.posicion) <= ALCANCE \
		and sim.mapa.vista_libre(medico.posicion, caido.posicion)


func _levantar(sim: Simulacion, caido: Unidad) -> void:
	caido.vida = caido.datos.vida * VIDA_AL_LEVANTARSE
	caido.muere_en = -1
	caido.atencion = 0.0
	caido.puesto = caido.posicion
	caido.puesto_flexible = true
	caido.ancla = caido.posicion
	caido.recien_llegada = true
	sim.reincorporar(caido)


func _trabajar(sim: Simulacion, medico: Unidad, en_manos: Dictionary[int, bool]) -> void:
	var caido := sim.herido(medico.atiende) if medico.atiende else null
	if medico.atiende and caido == null:
		_terminar(sim, medico)
	if medico.atiende == 0:
		if (sim.tick + medico.id) % TICKS_ENTRE_BUSQUEDAS == 0:
			_buscar(sim, medico)
		if medico.atiende == 0 and not medico.camina() and sim.tick % Simulacion.TICKS_POR_SEGUNDO == 0:
			_curar(sim, medico)
		return
	if puede_tocar(sim, medico, caido):
		if medico.se_mueve():
			sim.movimiento.detener(medico)
		if not en_manos.has(caido.id):
			# Entre dos no van más rápido.
			en_manos[caido.id] = true
			caido.atencion += Escalafon.rapidez_al_atender(medico)
			if caido.atencion >= TICKS_DE_ATENCION:
				Escalafon.premiar(sim, medico, Escalafon.POR_SALVAR)
	elif not medico.se_mueve():
		if not medico.mantener and not medico.dentro:
			sim.movimiento.ir_a(medico, caido.posicion)
		if not medico.se_mueve():
			_terminar(sim, medico)


## Ya no hay a quién atender: sigue con su orden o vuelve a donde estaba.
func _terminar(sim: Simulacion, medico: Unidad) -> void:
	medico.atiende = 0
	if medico.tarea == null:
		if medico.posicion.distance_to(medico.ancla) > 1.0:
			sim.movimiento.ir_a(medico, medico.ancla)
	elif medico.tarea.tipo == Orden.Tipo.ATENDER:
		sim.movimiento.detener(medico)
		medico.tarea.destino = medico.posicion
		sim.terminar_tarea(medico)


## El herido más cercano que nadie atiende, si sus órdenes le permiten ir.
func _buscar(sim: Simulacion, medico: Unidad) -> void:
	if sim.heridos.is_empty() \
			or (medico.tarea and medico.tarea.tipo != Orden.Tipo.AVANZAR):
		return
	var centro := medico.posicion if medico.tarea else medico.ancla
	var opciones: Array[Unidad] = []
	for caido in sim.heridos:
		if caido.bando == medico.bando and caido.posicion.distance_to(centro) <= RADIO \
				and (not (medico.mantener or medico.dentro) or puede_tocar(sim, medico, caido)) \
				and not sim.unidades.any(func(u: Unidad) -> bool: return u.atiende == caido.id):
			opciones.append(caido)
	opciones.sort_custom(func(a: Unidad, b: Unidad) -> bool:
		var lejos_a := a.posicion.distance_squared_to(medico.posicion)
		var lejos_b := b.posicion.distance_squared_to(medico.posicion)
		return a.id < b.id if lejos_a == lejos_b else lejos_a < lejos_b)
	for caido in opciones:
		if not puede_tocar(sim, medico, caido) and caminata(sim, medico.posicion, caido.posicion) > RODEO_MAXIMO:
			continue
		medico.atiende = caido.id
		medico.motivo = "Va por un herido"
		medico.plantada = false
		if medico.tarea:
			medico.tarea.desviada = true
		if not medico.mantener and not medico.dentro:
			sim.movimiento.ir_a(medico, caido.posicion)
		return


## Metros que hay que caminar de un punto a otro. INF si no hay por dónde.
static func caminata(sim: Simulacion, desde: Vector2, hasta: Vector2) -> float:
	var anterior := desde
	var suma := 0.0
	for punto in sim.rutas.ruta(desde, hasta):
		suma += anterior.distance_to(punto)
		anterior = punto
	return suma if suma > 0.0 else INF


## Al más lastimado de los que tiene cerca y ya están fuera de combate.
func _curar(sim: Simulacion, medico: Unidad) -> void:
	var peor: Unidad = null
	for unidad in sim.unidades:
		if unidad.bando == medico.bando and not unidad.datos.es_vehiculo and unidad.vida > 0.0 \
				and unidad.vida < unidad.datos.vida * TOPE_DE_CURACION \
				and sim.tick - unidad.bajo_fuego_en >= Economia.TICKS_SIN_FUEGO \
				and unidad.posicion.distance_to(medico.posicion) <= RADIO_DE_CURACION \
				and (peor == null or unidad.vida / unidad.datos.vida < peor.vida / peor.datos.vida):
			peor = unidad
	if peor:
		peor.vida = minf(peor.vida + CURACION, peor.datos.vida * TOPE_DE_CURACION)
