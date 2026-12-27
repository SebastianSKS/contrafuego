class_name Convoyes
extends RefCounted
## Los camiones que mandan de la retaguardia (DISENO.md, "Camiones que llegan solos").
##
## El Puesto de Mando y cada base avanzada tienen el suyo sin pagarlo. Entra por la orilla
## del mapa, descarga en su base y regresa por más. Si lo destruyen, tarda en llegar otro.
## Lo que hace en cada viaje lo lleva Acarreo.

const TICKS_DE_REPUESTO := 60 * Simulacion.TICKS_POR_SEGUNDO
## Con camiones propios, el Puesto cobra menos por su cuenta.
const PAGO_BASE := 2
## Metros que cuenta el viaje más corto: una base pegada a la orilla también vive de algo.
const VIAJE_MINIMO := 30.0
## Parte de lo que cargaría uno comprado en el mismo viaje: estos no costaron nada.
const PARTE := 0.7
## Entre las entradas de dos bases: para que sus camiones no se estorben.
const ENTRE_ENTRADAS := 7.0

## Si en esta partida llegan. Las guardadas de antes siguen como eran.
var activos := false


## Si a ese edificio le mandan camiones.
static func recibe(edificio: Edificio) -> bool:
	return (edificio.datos.es_nucleo or edificio.datos.avanzada) and edificio.vida > 0.0 and edificio.terminado()


static func cupo(edificio: Edificio) -> int:
	return 1 + int(edificio.suma(&"camiones"))


## Los que llevan ahora a esa base.
static func de(sim: Simulacion, edificio: Edificio) -> Array[Unidad]:
	return sim.unidades.filter(func(u: Unidad) -> bool: return u.base == edificio.id and u.vida > 0.0)


func avanzar(sim: Simulacion) -> void:
	if not activos or sim.tick % Simulacion.TICKS_POR_SEGUNDO != 0:
		return
	for edificio in sim.edificios:
		# Por zonas, el enemigo ni construye ni cobra.
		if recibe(edificio) and not (sim.zonas.activa and edificio.bando == Zonas.RIVAL):
			_atender(sim, edificio)


func _atender(sim: Simulacion, edificio: Edificio) -> void:
	var tiene := de(sim, edificio).size()
	if tiene < edificio.camiones:
		edificio.camion_en = sim.tick + TICKS_DE_REPUESTO
	edificio.camiones = tiene
	if tiene >= cupo(edificio) or sim.tick < edificio.camion_en:
		return
	var datos := camion_de(sim, edificio.bando)
	if datos == null:
		return
	if edificio.entrada == Vector2.INF:
		edificio.entrada = _entrada_para(sim, edificio)
	if edificio.entrada == Vector2.INF:
		# Ni un camino hasta la orilla. Se vuelve a buscar después.
		edificio.camion_en = sim.tick + TICKS_DE_REPUESTO
		return
	if sim.unidades.any(func(u: Unidad) -> bool: return u.posicion.distance_to(edificio.entrada) < 3.5):
		return
	var nuevo := sim.crear_unidad(datos, edificio.bando, edificio.entrada)
	if nuevo == null:
		return
	nuevo.base = edificio.id
	# El primero ya viene cargado.
	nuevo.carga = carga_de(edificio, datos)
	nuevo.mirando = edificio.entrada.direction_to(edificio.centro())
	edificio.camiones = tiene + 1


## El camión de ese bando, o null si en esta partida no hay.
static func camion_de(sim: Simulacion, bando: int) -> DatosUnidad:
	for datos: DatosEdificio in sim.construibles[bando]:
		for suyo in datos.recluta:
			if Acarreo.es_camion(suyo):
				return suyo
	return null


## Lo que trae cada viaje: más cuanto más lejos esté la base de la orilla.
static func carga_de(edificio: Edificio, camion: DatosUnidad) -> int:
	return roundi(PARTE * Acarreo.por_metros(maxf(edificio.entrada.distance_to(edificio.centro()), VIAJE_MINIMO), camion))


## Suministros por minuto que le dejan a ese bando si nadie los detiene.
static func por_minuto(sim: Simulacion, bando: int) -> int:
	var suma := 0.0
	for edificio in sim.edificios:
		if edificio.bando != bando or not recibe(edificio) or edificio.entrada == Vector2.INF:
			continue
		for camion in de(sim, edificio):
			var metros := edificio.entrada.distance_to(edificio.centro())
			var segundos := 2.0 * metros / camion.datos.velocidad \
				+ float(Acarreo.TICKS_AL_CARGAR + Acarreo.TICKS_AL_DESCARGAR) / Simulacion.TICKS_POR_SEGUNDO
			suma += carga_de(edificio, camion.datos) * 60.0 / segundos
	return roundi(suma)


## El lugar de la orilla más cercano al Puesto desde donde un camión llega a esa base.
func _entrada_para(sim: Simulacion, edificio: Edificio) -> Vector2:
	var casa := sim.nucleo(edificio.bando)
	if casa == null:
		return Vector2.INF
	var zona := sim.zona_de_salida(edificio)
	var otras := sim.edificios.filter(func(e: Edificio) -> bool: return e.entrada != Vector2.INF and e != edificio and e.vida > 0.0)
	var mejor := Vector2.INF
	for celda in BuscadorRutas.contorno(Rect2i(2, 2, sim.mapa.ancho - 4, sim.mapa.alto - 4)):
		var lugar := Vector2(celda) + Vector2(0.5, 0.5)
		if sim.rutas_vehiculo.zona(celda) != zona or zona == 0 or sim.mapa.esta_cerrada(celda) \
				or lugar.distance_squared_to(casa.centro()) >= mejor.distance_squared_to(casa.centro()):
			continue
		if not otras.any(func(e: Edificio) -> bool: return e.entrada.distance_to(lugar) < ENTRE_ENTRADAS):
			mejor = lugar
	return mejor
