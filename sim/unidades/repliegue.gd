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


## Los de un mismo pelotón van al mismo lugar, aunque a alguno le quede más cerca otro.
static func mandar(sim: Simulacion, quienes: Array[Unidad], reservadas: Dictionary[Vector2i, bool]) -> void:
	var de_quien: Dictionary[int, Edificio] = {}
	var grupos: Dictionary[int, Array] = {}
	for unidad in quienes:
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
			if Acarreo.es_camion(unidad.datos):
				Acarreo.ordenar(sim, unidad, lugares[unidad.id])
			sim.asignar(unidad, Tarea.new(Orden.Tipo.REPLEGAR, lugares[unidad.id]), false)
