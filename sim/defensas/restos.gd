class_name Restos
extends RefCounted
## Lo que queda de un vehículo destruido (DISENO.md, "Restos de vehículos"). Es una Defensa de
## nadie: tapa a quien se le pega y estorba sin cerrar el paso. Los tanques lo apartan, los
## explosivos lo deshacen, un ingeniero le saca chatarra y un taller móvil, el doble.

const DATOS: DatosDefensa = preload("res://datos/defensas/restos.tres")
## A la vez en todo el mapa. Al pasarse, se quita el más viejo.
const MAXIMO := 24
## La mitad de lo que mide un casco, a lo largo y a lo ancho.
const MEDIO_CASCO := Vector2(2.2, 1.05)
## Parte de lo que costó el vehículo que saca quien lo desarma, y lo que tarda.
const CHATARRA := 0.15
const TICKS_AL_DESARMAR := 10 * Simulacion.TICKS_POR_SEGUNDO
## Un taller móvil lo desarma solo, parado a menos de estos metros y si nadie le tira.
const REMOLQUE := 7.0
const DE_TALLER := 2.0


## Deja en el campo el casco de un vehículo que acaba de ser destruido. Devuelve null si no
## cabe: en el agua, o donde ya hay otra cosa.
static func dejar(sim: Simulacion, vehiculo: Unidad) -> Defensa:
	var suyas := _celdas_bajo(sim, vehiculo.posicion, vehiculo.mirando)
	if suyas.is_empty():
		return null
	var otros := sim.defensas.filter(func(d: Defensa) -> bool: return d.es_resto())
	if otros.size() >= MAXIMO:
		sim.ingenieria.quitar(sim, otros[0])
	var nuevos := Defensa.new()
	nuevos.bando = PuntoSuministro.NADIE
	nuevos.datos = DATOS
	nuevos.vida = DATOS.vida
	nuevos.trabajo = DATOS.duracion * Simulacion.TICKS_POR_SEGUNDO
	# El humo se ve desde lejos: los dos bandos saben que ahí quedó uno.
	nuevos.descubierta = true
	nuevos.vehiculo = vehiculo.datos
	nuevos.fue_de = vehiculo.bando
	nuevos.lugar = vehiculo.posicion
	nuevos.rumbo = vehiculo.mirando
	nuevos.desde = sim.tick
	nuevos.zona = Rect2i(suyas[0], Vector2i.ONE)
	for celda in suyas:
		nuevos.zona = nuevos.zona.merge(Rect2i(celda, Vector2i.ONE))
	for y in range(nuevos.zona.position.y, nuevos.zona.end.y):
		for x in range(nuevos.zona.position.x, nuevos.zona.end.x):
			if not suyas.has(Vector2i(x, y)):
				nuevos.huecos.append(Vector2i(x, y))
	sim.ingenieria.poner(sim, nuevos)
	return nuevos


## Las celdas libres que tapa el casco.
static func _celdas_bajo(sim: Simulacion, lugar: Vector2, rumbo: Vector2) -> Array[Vector2i]:
	var suyas: Array[Vector2i] = []
	var alcance := Vector2i.ONE * ceili(MEDIO_CASCO.length())
	var centro := Vector2i(lugar.floor())
	for y in range(centro.y - alcance.y, centro.y + alcance.y + 1):
		for x in range(centro.x - alcance.x, centro.x + alcance.x + 1):
			var celda := Vector2i(x, y)
			var desde := Vector2(celda) + Vector2(0.5, 0.5) - lugar
			if absf(desde.dot(rumbo)) <= MEDIO_CASCO.x and absf(desde.dot(rumbo.orthogonal())) <= MEDIO_CASCO.y \
					and sim.mapa.contiene(celda) and sim.mapa.esta_despejado(Rect2i(celda, Vector2i.ONE)) \
					and sim.ingenieria.en_celda(celda) == null:
				suyas.append(celda)
	return suyas


## Cada tick: los talleres móviles parados junto a un vehículo destruido.
static func desguazar(sim: Simulacion) -> void:
	for unidad in sim.unidades:
		if unidad.datos.repara_a <= 0.0:
			continue
		var suyo: Defensa = null
		if Economia.repara_ahora(unidad) and sim.tick - unidad.bajo_fuego_en >= Economia.TICKS_SIN_FUEGO:
			suyo = _junto_a(sim, unidad.posicion)
		if suyo == null:
			unidad.desguaza = 0
			continue
		unidad.desguaza += 1
		if unidad.desguaza >= TICKS_AL_DESARMAR:
			unidad.desguaza = 0
			aprovechar(sim, suyo, unidad)
			sim.ingenieria.quitar(sim, suyo)


static func _junto_a(sim: Simulacion, lugar: Vector2) -> Defensa:
	var mejor: Defensa = null
	var cerca := REMOLQUE
	for defensa in sim.defensas:
		if defensa.es_resto() and defensa.lugar.distance_to(lugar) < cerca:
			cerca = defensa.lugar.distance_to(lugar)
			mejor = defensa
	return mejor


## Alguien terminó de desarmarlos.
static func aprovechar(sim: Simulacion, restos: Defensa, ingeniero: Unidad) -> void:
	var chatarra := roundi(restos.vehiculo.costo * CHATARRA * (DE_TALLER if ingeniero.datos.repara_a > 0.0 else 1.0))
	sim.economia.mover(ingeniero.bando, "chatarra", chatarra)
	sim.anotar({tipo = Simulacion.Evento.CHATARRA, bando = ingeniero.bando, cantidad = chatarra,
		vehiculo = restos.vehiculo, lugar = restos.lugar})
