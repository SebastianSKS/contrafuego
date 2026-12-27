class_name Transporte
extends RefCounted
## Soldados a bordo de un vehículo (DISENO.md, "Transporte de tropas").
##
## Quien sube sale de Simulacion.unidades y espera en Simulacion.a_bordo: no ve, no
## dispara y nadie le tira. Si destruyen el vehículo, se pierde con él.

## Metros entre el soldado y el casco para poder subir.
const ALCANCE := 1.3
## Entre un soldado y el siguiente al bajar.
const TICKS_ENTRE_BAJADAS := 6
## A cuánto del casco pisa el suelo y a dónde camina después, para dejar lugar a los demás.
const RAMPA := 0.7
const DESPEJE := 4.5
## Bajan por atrás; si ahí no hay lugar, por el lado que quede libre.
const SALIDAS: Array[float] = [PI, PI * 0.75, -PI * 0.75, PI * 0.5, -PI * 0.5, PI * 0.25, -PI * 0.25, 0.0]
## Quien va a subir vuelve a mirar dónde está el vehículo cada tantos ticks.
const TICKS_ENTRE_MIRADAS := 10
const SE_MOVIO := 2.0
## Quien va encima salta si le tiraron al vehículo hace menos de estos ticks, uno tras otro.
const TICKS_DE_SUSTO := 20
const TICKS_ENTRE_SALTOS := 3


static func lleva_tropa(datos: DatosUnidad) -> bool:
	return datos.plazas > 0


## Si lo suyo es llevar gente. Un tanque solo la trae encima.
static func es_transporte(datos: DatosUnidad) -> bool:
	return datos.plazas > 0 and not datos.encima


static func puede_subir(datos: DatosUnidad) -> bool:
	return not datos.es_vehiculo


static func pasajeros(sim: Simulacion, vehiculo: Unidad) -> Array[Unidad]:
	var suyos: Array[Unidad] = []
	for unidad in sim.a_bordo:
		if unidad.transporte == vehiculo.id:
			suyos.append(unidad)
	return suyos


## Los que van hacia él para subir.
static func por_subir(sim: Simulacion, vehiculo: Unidad) -> Array[Unidad]:
	var suyos: Array[Unidad] = []
	for unidad in sim.unidades:
		if unidad.tarea and unidad.tarea.tipo == Orden.Tipo.SUBIR and unidad.tarea.objetivo == vehiculo.id:
			suyos.append(unidad)
	return suyos


static func libres(sim: Simulacion, vehiculo: Unidad) -> int:
	return vehiculo.datos.plazas - pasajeros(sim, vehiculo).size()


## Suben los más próximos mientras haya lugar. Devuelve a los que no caben.
func mandar(sim: Simulacion, unidades: Array[Unidad], vehiculo: Unidad, encadenar: bool) -> Array[Unidad]:
	var van: Array[Unidad] = []
	for unidad in unidades:
		if puede_subir(unidad.datos):
			van.append(unidad)
	van.sort_custom(func(a: Unidad, b: Unidad) -> bool:
		var lejos_a := a.posicion.distance_squared_to(vehiculo.posicion)
		var lejos_b := b.posicion.distance_squared_to(vehiculo.posicion)
		return a.id < b.id if lejos_a == lejos_b else lejos_a < lejos_b)
	var lugares := libres(sim, vehiculo)
	for unidad in por_subir(sim, vehiculo):
		lugares -= int(not van.has(unidad))
	lugares = maxi(lugares, 0)
	for unidad in van.slice(0, lugares):
		sim.asignar(unidad, Tarea.new(Orden.Tipo.SUBIR, vehiculo.posicion, vehiculo.id), encadenar)
	return van.slice(lugares)


func avanzar(sim: Simulacion) -> void:
	var suben := false
	var bajan: Array[Unidad] = []
	for unidad in sim.unidades:
		if unidad.datos.encima and not sim.a_bordo.is_empty() and unidad.vida > 0.0 \
				and sim.tick - unidad.bajo_fuego_en < TICKS_DE_SUSTO and sim.tick % TICKS_ENTRE_SALTOS == 0:
			# Le están tirando: saltan sin que nadie lo ordene y el vehículo sigue en lo suyo.
			var salta := _siguiente(sim, unidad)
			if salta:
				bajan.append(salta)
				continue
		if unidad.tarea == null:
			continue
		if unidad.tarea.tipo == Orden.Tipo.SUBIR:
			_acercarse(sim, unidad)
			suben = suben or unidad.transporte != 0
		elif unidad.tarea.tipo == Orden.Tipo.BAJAR:
			var baja := _descargar(sim, unidad)
			if baja:
				bajan.append(baja)
	if suben:
		sim.unidades = sim.unidades.filter(func(u: Unidad) -> bool: return u.transporte == 0)
	for unidad in bajan:
		sim.poner_en_tierra(unidad)


func _acercarse(sim: Simulacion, unidad: Unidad) -> void:
	var tarea := unidad.tarea
	var vehiculo := sim.unidad(tarea.objetivo)
	if vehiculo == null or vehiculo.vida <= 0.0:
		_terminar(sim, unidad)
		return
	if unidad.posicion.distance_to(vehiculo.posicion) <= vehiculo.datos.radio + unidad.datos.radio + ALCANCE \
			and sim.rutas.paso_libre(unidad.posicion, vehiculo.posicion):
		if libres(sim, vehiculo) > 0:
			_subir(sim, unidad, vehiculo)
		else:
			_terminar(sim, unidad)
		return
	if (sim.tick + unidad.id) % TICKS_ENTRE_MIRADAS != 0:
		return
	if tarea.destino.distance_to(vehiculo.posicion) > SE_MOVIO:
		tarea.destino = vehiculo.posicion
		tarea.buscando = false
		sim.acercar(unidad, vehiculo.posicion)
	elif not unidad.se_mueve():
		if tarea.buscando:
			# Ya lo intentó: no hay por dónde llegar.
			_terminar(sim, unidad)
			return
		tarea.buscando = true
		sim.acercar(unidad, vehiculo.posicion)


func _terminar(sim: Simulacion, unidad: Unidad) -> void:
	sim.movimiento.detener(unidad)
	unidad.tarea.destino = unidad.posicion
	sim.terminar_tarea(unidad)


func _subir(sim: Simulacion, unidad: Unidad, vehiculo: Unidad) -> void:
	sim.movimiento.detener(unidad)
	unidad.tarea = null
	unidad.pendientes.clear()
	unidad.objetivo = 0
	if unidad.dron:
		# Suelta los mandos: el dron cae y hay que armar otro.
		unidad.dron = 0
		unidad.dron_listo_en = sim.tick + roundi(unidad.datos.dron.reposicion * Simulacion.TICKS_POR_SEGUNDO)
	unidad.transporte = vehiculo.id
	sim.embarcar(unidad)
	sim.anotar({tipo = Simulacion.Evento.SUBE, id = unidad.id, vehiculo = vehiculo.id, bando = unidad.bando})


## Baja al siguiente si ya le toca. Devuelve quién bajó, o null.
func _descargar(sim: Simulacion, vehiculo: Unidad) -> Unidad:
	var tarea := vehiculo.tarea
	if tarea.objetivo > 0:
		tarea.objetivo -= 1
		return null
	var unidad := _siguiente(sim, vehiculo)
	if unidad == null:
		tarea.destino = vehiculo.posicion
		sim.terminar_tarea(vehiculo)
		return null
	tarea.objetivo = TICKS_ENTRE_BAJADAS
	return unidad


## Pone junto al casco al primero que subió. Null si va vacío o no hay por dónde bajar.
func _siguiente(sim: Simulacion, vehiculo: Unidad) -> Unidad:
	var dentro := pasajeros(sim, vehiculo)
	var salida := _salida(sim, vehiculo) if not dentro.is_empty() else Vector2.INF
	if salida == Vector2.INF:
		return null
	var unidad := dentro[0]
	unidad.transporte = 0
	unidad.posicion = salida
	unidad.posicion_anterior = salida
	unidad.puesto = salida
	unidad.ancla = salida
	unidad.mirando = vehiculo.posicion.direction_to(salida)
	unidad.supresion = 0.0
	unidad.atasco = 0
	unidad.faltaba = INF
	return unidad


## Un punto pisable junto al casco. INF si está encerrado.
func _salida(sim: Simulacion, vehiculo: Unidad) -> Vector2:
	for angulo in SALIDAS:
		var punto := vehiculo.posicion + vehiculo.mirando.rotated(angulo) * (vehiculo.datos.radio + RAMPA)
		if sim.rutas.cabe(punto) and sim.rutas.paso_libre(vehiculo.posicion, punto):
			return punto
	return Vector2.INF


## Destruyeron ese vehículo. Devuelve cuántos iban dentro.
func perder(sim: Simulacion, vehiculo: Unidad) -> int:
	var perdidos := pasajeros(sim, vehiculo)
	for unidad in perdidos:
		unidad.vida = 0.0
		unidad.sin_remedio = true
		unidad.posicion = vehiculo.posicion
		sim.dar_por_muerta(unidad)
	if not perdidos.is_empty():
		sim.a_bordo = sim.a_bordo.filter(func(u: Unidad) -> bool: return u.transporte != vehiculo.id)
	return perdidos.size()
