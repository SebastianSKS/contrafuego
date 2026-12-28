class_name Pelotones
extends RefCounted
## Con quiénes salió cada pelotón. Junto a un hospital propio se le reponen, de uno en
## uno, los que le falten (DISENO.md, "Pelotones").

## Número de Unidad.escuadra: quiénes lo forman. Sin vehículos: a esos no los repone nadie.
var lista: Dictionary[int, Array] = {}
## Número de Unidad.escuadra: cuántos de su bando salieron antes. De ahí sale cómo se llama en
## la radio: ver DatosFaccion.indicativo().
var turnos: Dictionary[int, int] = {}
## Los que ha habido de cada bando.
var salieron: Array[int] = [0, 0]


## Desde ahora esos son un pelotón completo.
func formar(sim: Simulacion, ids: PackedInt32Array, numero: int) -> void:
	dar_turno(numero, sim.unidad(ids[0]).bando)
	for id in ids:
		sumar(numero, sim.unidad(id).datos)


## Le toca su nombre en la radio, si no lo tenía.
func dar_turno(numero: int, bando: int) -> void:
	if not turnos.has(numero):
		turnos[numero] = salieron[bando]
		salieron[bando] += 1


func sumar(numero: int, datos: DatosUnidad) -> void:
	if not datos.es_vehiculo:
		lista.get_or_add(numero, []).append(datos)


## Quien se va a otro pelotón deja de hacer falta en el suyo.
func separar(unidad: Unidad) -> void:
	if lista.has(unidad.escuadra):
		lista[unidad.escuadra].erase(unidad.datos)
	unidad.escuadra = 0


## Los que le faltan, en el orden en que salieron. Los heridos aún cuentan: se pueden salvar.
func faltan(sim: Simulacion, numero: int) -> Array[DatosUnidad]:
	var quedan: Array[DatosUnidad] = []
	if numero == 0 or not lista.has(numero):
		return quedan
	quedan.assign(lista[numero])
	for grupo: Array[Unidad] in [sim.unidades, sim.heridos, sim.a_bordo]:
		for unidad in grupo:
			if unidad.escuadra == numero:
				quedan.erase(unidad.datos)
	return quedan


## Lo mismo que cuesta dentro de su pelotón.
static func precio(datos: DatosUnidad) -> int:
	return roundi(datos.costo * DatosEscuadra.DESCUENTO / 5.0) * 5


## Un hospital terminado busca a quién completar y le prepara un soldado a la vez.
func atender(sim: Simulacion, hospital: Edificio) -> void:
	var revisa := sim.tick % Simulacion.TICKS_POR_SEGUNDO == 0
	if hospital.repone == 0:
		if revisa:
			_empezar(sim, hospital)
		return
	var pide := _pedido(hospital)
	if revisa and (pide == null or not faltan(sim, hospital.repone).has(pide) or _quien_espera(sim, hospital, hospital.repone) == null):
		# Se fueron o ya no hace falta: se devuelve lo pagado.
		devolver(sim, hospital)
		return
	if pide == null:
		return
	hospital.avance_recluta = minf(hospital.avance_recluta
		+ Simulacion.DURACION_TICK / (pide.duracion * DatosEscuadra.PRISA), 1.0)
	if hospital.avance_recluta < 0.9999:
		return
	var cerca := _quien_espera(sim, hospital, hospital.repone)
	if cerca == null:
		return
	var antes := sim.unidades.size()
	if not sim.desplegar([pide], hospital) or sim.unidades.size() == antes:
		return
	var nuevo: Unidad = sim.unidades[-1]
	nuevo.escuadra = hospital.repone
	# Queda a cargo de quien esté el resto.
	nuevo.de_reserva = cerca.de_reserva
	nuevo.encargo = cerca.encargo
	nuevo.vuelve_a = cerca.vuelve_a
	var alcanzarlos := Orden.mover(hospital.bando, [nuevo.id], cerca.posicion)
	alcanzarlos.mando = nuevo.de_reserva or nuevo.encargo != 0
	sim.ordenar(alcanzarlos)
	sim.anotar({tipo = Simulacion.Evento.REFUERZO, id = nuevo.id, lugar = nuevo.posicion, bando = nuevo.bando,
		escuadra = nuevo.escuadra, quien = Escalafon.tratamiento(nuevo)})
	_soltar(hospital)


## Olvida los pelotones de los que ya no queda nadie.
func limpiar(sim: Simulacion) -> void:
	var siguen: Dictionary[int, bool] = {}
	for grupo: Array[Unidad] in [sim.unidades, sim.heridos, sim.a_bordo, sim.rendidos]:
		for unidad in grupo:
			siguen[unidad.escuadra] = true
	for de_todos: Dictionary in [lista, turnos]:
		for numero: int in de_todos.keys():
			if not siguen.has(numero):
				de_todos.erase(numero)


## Las partidas anteriores no lo traen: cada pelotón queda como está.
func empezar_a_media(sim: Simulacion) -> void:
	for unidad in sim.unidades + sim.heridos + sim.a_bordo:
		if unidad.escuadra:
			sumar(unidad.escuadra, unidad.datos)


func estado() -> Array:
	return [turnos, lista.keys().map(func(n: int) -> Array:
		return [n, lista[n].map(func(d: DatosUnidad) -> String: return d.resource_path)])]


func guardar() -> Dictionary:
	var copia := {}
	for numero in lista:
		copia[numero] = lista[numero].map(func(d: DatosUnidad) -> String: return d.resource_path)
	return copia


## Devuelve si todos los soldados que nombra existen.
func restaurar(guardados: Dictionary) -> bool:
	for numero: int in guardados:
		lista[numero] = guardados[numero].map(EstadoPartida.recurso)
		if lista[numero].any(func(d: Resource) -> bool: return not d is DatosUnidad):
			return false
	return true


## Las partidas anteriores a la radio no los traen: se reparten en el orden en que están.
func restaurar_turnos(sim: Simulacion, guardados: Dictionary) -> void:
	if guardados.is_empty():
		for unidad in sim.unidades + sim.heridos + sim.a_bordo:
			if unidad.escuadra:
				dar_turno(unidad.escuadra, unidad.bando)
		return
	turnos.assign(guardados.turnos)
	salieron.assign(guardados.salieron)


func _empezar(sim: Simulacion, hospital: Edificio) -> void:
	if sim.tropas(hospital.bando) >= Simulacion.TROPAS_MAXIMAS:
		return
	for numero in lista:
		if sim.edificios.any(func(e: Edificio) -> bool: return e.repone == numero and e.vida > 0.0) \
				or _quien_espera(sim, hospital, numero) == null:
			continue
		var pide := faltan(sim, numero)
		if pide.is_empty() or sim.economia.suministros[hospital.bando] < precio(pide[0]):
			continue
		hospital.repone = numero
		hospital.repone_cual = lista[numero].find(pide[0])
		hospital.repone_pagado = precio(pide[0])
		sim.economia.mover(hospital.bando, "tropas", -hospital.repone_pagado)
		return


func _pedido(hospital: Edificio) -> DatosUnidad:
	var suyos: Array = lista.get(hospital.repone, [])
	return suyos[hospital.repone_cual] if hospital.repone_cual < suyos.size() else null


func devolver(sim: Simulacion, hospital: Edificio) -> void:
	sim.economia.mover(hospital.bando, "tropas", hospital.repone_pagado)
	_soltar(hospital)


func _soltar(hospital: Edificio) -> void:
	hospital.repone = 0
	hospital.repone_cual = 0
	hospital.repone_pagado = 0
	hospital.avance_recluta = 0.0


## El de ese pelotón más próximo al hospital, si está a su alcance y nadie les tira. O null.
func _quien_espera(sim: Simulacion, hospital: Edificio, numero: int) -> Unidad:
	var mejor: Unidad = null
	var cerca := Economia.radio_de(hospital)
	for unidad in sim.unidades:
		if unidad.escuadra != numero or unidad.bando != hospital.bando or unidad.datos.es_vehiculo:
			continue
		if sim.tick - unidad.bajo_fuego_en < Economia.TICKS_SIN_FUEGO:
			return null
		var lejos := hospital.fachada(unidad.posicion).distance_to(unidad.posicion)
		if lejos <= cerca:
			mejor = unidad
			cerca = lejos
	return mejor
