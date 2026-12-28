class_name Voces
extends RefCounted
## Lo que los soldados se gritan entre ellos y que les cambia lo que hacen (DISENO.md, "Radio
## y comandantes"). Igual para los dos bandos.
##
## - Quien descubre al enemigo tras un rato de calma lo canta: los que cuidan algo cerca se
##   cubren de ese lado aunque todavía no lo tengan enfrente.
## - A quien están clavando pide que lo cubran: los compañeros con las manos libres le tiran
##   cada uno a uno distinto de los que lo tienen así, y no al más cercano. Al saberse
##   cubierto, se repone un poco.
##
## Nadie deja su puesto ni una orden por esto.

enum { CONTACTO, CUBRANME }

const TICKS_ENTRE_VOCES := 10
## Hasta dónde se oye un grito.
const OIDO := 30.0
## Lo que dura el aviso, y la calma que hace falta para volver a cantarlo.
const TICKS_ALERTA := 12 * Simulacion.TICKS_POR_SEGUNDO
## Los que están a menos de esto del que se descubrió se cuentan juntos.
const JUNTOS := 14.0
const CUBREN := 3
const TICKS_CUBRE := 4 * Simulacion.TICKS_POR_SEGUNDO
## Lo que tarda el mismo en volver a gritar que lo cubran. Mientras, lo siguen cubriendo.
const TICKS_REPITE := 10 * Simulacion.TICKS_POR_SEGUNDO
## La supresión que se le quita cuando le contestan.
const ALIVIO := 0.35


func avanzar(sim: Simulacion) -> void:
	for unidad in sim.unidades:
		if (sim.tick + unidad.id) % TICKS_ENTRE_VOCES != 0 or Acarreo.es_camion(unidad.datos):
			continue
		if sim.tick < unidad.alerta_hasta:
			if unidad.objetivo or sim.tick - unidad.bajo_fuego_en < TICKS_ENTRE_VOCES:
				# Sigue la pelea: no hay nada nuevo que cantar.
				unidad.alerta_hasta = sim.tick + TICKS_ALERTA
		else:
			_mirar(sim, unidad)
		if unidad.esta_suprimida() and not unidad.datos.es_vehiculo:
			_pedir_que_lo_cubran(sim, unidad)


## Si acaba de descubrir a alguien, avisa.
func _mirar(sim: Simulacion, unidad: Unidad) -> void:
	var visto: Unidad = sim.unidad(unidad.objetivo) if unidad.objetivo > 0 else null
	if visto == null:
		var cerca := unidad.vision()
		for otra in sim.unidades:
			if otra.bando == unidad.bando or not sim.es_visible(otra):
				continue
			var lejos := unidad.posicion.distance_to(otra.posicion)
			if lejos < cerca and sim.mapa.vista_libre(unidad.posicion, otra.posicion):
				cerca = lejos
				visto = otra
	if visto == null:
		return
	var cuantos := 0
	var blindado := false
	for otra in sim.unidades:
		if otra.bando == visto.bando and sim.es_visible(otra) and otra.posicion.distance_to(visto.posicion) <= JUNTOS:
			cuantos += 1
			blindado = blindado or otra.datos.blindado
	var contesta: Unidad = null
	for otra in sim.unidades:
		if otra.bando != unidad.bando or otra.posicion.distance_to(unidad.posicion) > OIDO:
			continue
		var tranquila := sim.tick >= otra.alerta_hasta
		otra.alerta = otra.posicion.direction_to(visto.posicion)
		otra.alerta_hasta = sim.tick + TICKS_ALERTA
		if otra == unidad or otra.datos.es_vehiculo:
			continue
		if tranquila and otra.tarea == null and not otra.se_mueve() and otra.iniciativa == 0:
			otra.recien_llegada = true
		if contesta == null or otra.posicion.distance_squared_to(unidad.posicion) < contesta.posicion.distance_squared_to(unidad.posicion):
			contesta = otra
	sim.anotar({tipo = Simulacion.Evento.VOZ, clase = CONTACTO, id = unidad.id, bando = unidad.bando, lugar = unidad.posicion,
		hacia = unidad.alerta, cuantos = cuantos, blindado = blindado, contesta = contesta.id if contesta else 0})


## Cada quien toma a uno distinto, y el que grita se repone. Si todos le tiraran al mismo, caerían
## de uno en uno y ganaría casi siempre el bando con más gente.
func _pedir_que_lo_cubran(sim: Simulacion, unidad: Unidad) -> void:
	var lo_clavan: Array[Unidad] = []
	for otra in sim.unidades:
		if otra.objetivo == unidad.id and otra.bando != unidad.bando and sim.es_visible(otra):
			lo_clavan.append(otra)
	if lo_clavan.is_empty():
		return
	var libres: Array[Unidad] = []
	for otra in sim.unidades:
		if otra.bando == unidad.bando and _puede_cubrir(sim, otra, unidad):
			libres.append(otra)
	if libres.is_empty():
		return
	lo_clavan.sort_custom(func(a: Unidad, b: Unidad) -> bool: return _mas_cerca(a, b, unidad))
	var primero: Unidad = null
	var contesta: Unidad = null
	var cubren := 0
	for rival in lo_clavan:
		var suyo: Unidad = null
		for otra in libres:
			if (suyo == null or _mas_cerca(otra, suyo, rival)) and Combate.prefiere(otra, rival) \
					and Combate.a_distancia(otra, otra.posicion, rival.posicion) and sim.mapa.vista_libre(otra.posicion, rival.posicion):
				suyo = otra
		if suyo == null:
			continue
		libres.erase(suyo)
		suyo.pedido = rival.id
		suyo.pedido_hasta = sim.tick + TICKS_CUBRE
		if contesta == null:
			contesta = suyo
			primero = rival
		cubren += 1
		if cubren == CUBREN or libres.is_empty():
			break
	if contesta == null or sim.tick < unidad.pide_en:
		return
	unidad.pide_en = sim.tick + TICKS_REPITE
	unidad.supresion = maxf(unidad.supresion - ALIVIO, 0.0)
	sim.anotar({tipo = Simulacion.Evento.VOZ, clase = CUBRANME, id = unidad.id, bando = unidad.bando, lugar = unidad.posicion,
		hacia = unidad.posicion.direction_to(primero.posicion), cuantos = cubren, blindado = primero.datos.blindado,
		contesta = contesta.id})


## Si ese compañero tiene las manos libres: no le tira a nadie, o a uno que ya agachó la cabeza.
func _puede_cubrir(sim: Simulacion, otra: Unidad, unidad: Unidad) -> bool:
	if otra == unidad or otra.posicion.distance_squared_to(unidad.posicion) > OIDO * OIDO or otra.esta_suprimida() \
			or otra.sin_fuego or otra.sujeta or otra.datos.arma.indirecta \
			or (otra.tarea and otra.tarea.tipo not in [Orden.Tipo.AVANZAR, Orden.Tipo.MOVER]):
		return false
	var blanco: Unidad = sim.unidad(otra.objetivo) if otra.objetivo > 0 else null
	return blanco == null or blanco.esta_suprimida() or blanco.objetivo == 0


static func _mas_cerca(a: Unidad, b: Unidad, de: Unidad) -> bool:
	var uno := a.posicion.distance_squared_to(de.posicion)
	var otro := b.posicion.distance_squared_to(de.posicion)
	return a.id < b.id if uno == otro else uno < otro
