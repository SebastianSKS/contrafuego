class_name Repliegue
extends RefCounted
## Volver corriendo a lo propio antes de perder al pelotón (DISENO.md, "Repliegue"). Mientras
## dura no tiran, corren más y cuesta darles. Cualquier otra orden lo corta.

## Cuánto más corre un soldado. Un vehículo ya va a todo lo que da.
const PRISA := 1.3
## Lo que lo protege ir corriendo en zigzag, de 0 a 1.
const ESQUIVA := 0.45
## De lo que frena el fuego enemigo, lo que todavía le pesa.
const LE_PESA := 0.35
## Un lugar donde lo curan o lo reparan vale como si estuviera a esta parte de la distancia.
const DONDE_SANA := 0.5
## Metros frente a la fachada donde se juntan.
const DELANTE := 4.0


static func va(unidad: Unidad) -> bool:
	return unidad.tarea != null and unidad.tarea.tipo == Orden.Tipo.REPLEGAR


## A dónde le conviene: hospital o taller si no quedan lejos; si no, la base más próxima. O null.
static func refugio(sim: Simulacion, unidad: Unidad) -> Edificio:
	var mejor: Edificio = null
	var cerca := INF
	for edificio in sim.edificios:
		if edificio.bando != unidad.bando or edificio.vida <= 0.0 or not edificio.terminado():
			continue
		var datos := edificio.datos
		var sana := datos.repara if unidad.datos.es_vehiculo else edificio.cura()
		if not (sana or datos.es_nucleo or datos.avanzada):
			continue
		var lejos := edificio.fachada(unidad.posicion).distance_to(unidad.posicion) * (DONDE_SANA if sana else 1.0)
		if lejos < cerca:
			cerca = lejos
			mejor = edificio
	return mejor


## El taller móvil parado y sin peligro que le quede más a la mano que cualquier edificio, o null.
static func taller_movil(sim: Simulacion, unidad: Unidad) -> Unidad:
	if not unidad.datos.es_vehiculo:
		return null
	var casa := refugio(sim, unidad)
	var cerca := INF
	if casa:
		cerca = casa.fachada(unidad.posicion).distance_to(unidad.posicion) * (DONDE_SANA if casa.datos.repara else 1.0)
	var mejor: Unidad = null
	for otra in sim.unidades:
		if otra == unidad or otra.bando != unidad.bando or not Economia.repara_ahora(otra) \
				or sim.tick - otra.bajo_fuego_en < Economia.TICKS_SIN_FUEGO:
			continue
		var lejos := otra.posicion.distance_to(unidad.posicion) * DONDE_SANA
		if lejos < cerca:
			cerca = lejos
			mejor = otra
	return mejor


## Si hay quien repare un vehículo de ese bando.
static func hay_taller(sim: Simulacion, bando: int) -> bool:
	return sim.edificios.any(func(e: Edificio) -> bool: return e.bando == bando and e.vida > 0.0 and e.terminado() and e.datos.repara) \
		or sim.unidades.any(func(u: Unidad) -> bool: return u.bando == bando and Economia.repara_ahora(u))


## Los de un mismo pelotón van al mismo lugar, aunque a alguno le quede más cerca otro.
static func mandar(sim: Simulacion, quienes: Array[Unidad], reservadas: Dictionary[Vector2i, bool]) -> void:
	var de_quien: Dictionary[int, Edificio] = {}
	var grupos: Dictionary[int, Array] = {}
	for unidad in quienes:
		var movil := taller_movil(sim, unidad)
		if movil:
			var solo: Array[Unidad] = [unidad]
			var junto := movil.posicion.move_toward(unidad.posicion, movil.datos.radio + unidad.datos.radio + 2.0)
			_volver(sim, unidad, Formacion.repartir(solo, junto, sim.rutas, sim.rutas_vehiculo, reservadas, sim.rutas_tanque)[unidad.id])
			continue
		var suyo := unidad.escuadra if unidad.escuadra and not unidad.datos.es_vehiculo else -unidad.id
		if not de_quien.has(suyo):
			de_quien[suyo] = refugio(sim, unidad)
		if de_quien[suyo]:
			grupos.get_or_add(de_quien[suyo].id, []).append(unidad)
	for id in grupos:
		var edificio := sim.edificio(id)
		var suyos: Array[Unidad] = []
		suyos.assign(grupos[id])
		var fachada := edificio.fachada(suyos[0].posicion)
		var punto := fachada + edificio.centro().direction_to(fachada) * DELANTE
		var lugares := Formacion.repartir(suyos, punto, sim.rutas, sim.rutas_vehiculo, reservadas, sim.rutas_tanque)
		for unidad in suyos:
			_volver(sim, unidad, lugares[unidad.id])


static func _volver(sim: Simulacion, unidad: Unidad, lugar: Vector2) -> void:
	if Acarreo.es_camion(unidad.datos):
		Acarreo.ordenar(sim, unidad, lugar)
	sim.asignar(unidad, Tarea.new(Orden.Tipo.REPLEGAR, lugar), false)
