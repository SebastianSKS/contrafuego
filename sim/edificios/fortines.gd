class_name Fortines
extends RefCounted
## Fortines y búnkeres (DISENO.md, "Fortín"): edificios con gente fija que dispara sola.
##
## Los disparos los resuelve Combate; aquí van la gente, sus relevos, quién se queda
## con uno vacío, la trinchera que lo une a su apoyo y la cadena que forman desde la
## base avanzada.

const VIDA_DE_CADA_UNO := 100.0
## Metros hasta su apoyo: la base avanzada u otro fortín ya unido y con gente.
const RADIO := 20.0
## Un fortín vacío es de quien se quede junto a él este tiempo, sin rivales al lado.
const CERCA := 2.5
const TICKS_TOMA := 3 * Simulacion.TICKS_POR_SEGUNDO
## Lo que tarda en llegar cada relevo, unido a la cadena y aislado.
const TICKS_RELEVO := 12 * Simulacion.TICKS_POR_SEGUNDO
const TICKS_RELEVO_SOLO := 30 * Simulacion.TICKS_POR_SEGUNDO
## Bajo fuego no llega nadie.
const TICKS_SIN_FUEGO := 6 * Simulacion.TICKS_POR_SEGUNDO
## Metros más largos que tiene cada tramo de trinchera.
const TRAMO := 5


static func es_fortin(edificio: Edificio) -> bool:
	return edificio != null and edificio.datos.dotacion > 0


## Cuántos quedan de pie adentro.
static func gente(edificio: Edificio) -> int:
	return ceili(maxf(edificio.gente, 0.0) / VIDA_DE_CADA_UNO)


## En pie, terminado y sin nadie: el primero que llegue se lo queda.
static func esta_vacio(edificio: Edificio) -> bool:
	return es_fortin(edificio) and edificio.vida > 0.0 and edificio.terminado() and edificio.gente == 0.0


## De aquí se puede colgar otro fortín: la base avanzada, o un fortín unido y con gente.
static func es_apoyo(edificio: Edificio) -> bool:
	return edificio.vida > 0.0 and edificio.terminado() \
		and (edificio.datos.avanzada or (es_fortin(edificio) and edificio.eslabon > 0 and edificio.gente > 0.0))


## A un búnker, además, lo sostiene el Puesto de Mando.
static func sostiene(edificio: Edificio, datos: DatosEdificio) -> bool:
	return es_apoyo(edificio) or (datos.junto_al_nucleo and edificio.datos.es_nucleo and edificio.vida > 0.0)


## El apoyo de ese bando para algo en ese lugar, o null: el más cercano a la base
## avanzada contando eslabones y, entre iguales, el más próximo.
static func apoyo_de(sim: Simulacion, bando: int, lugar: Vector2, datos: DatosEdificio, menos: Edificio = null) -> Edificio:
	var elegido: Edificio = null
	var cerca := INF
	for edificio in sim.edificios:
		if edificio.bando != bando or edificio == menos \
				or not sostiene(edificio, datos):
			continue
		var lejos := edificio.centro().distance_to(lugar)
		var orden := edificio.eslabon * RADIO * 2.0 + lejos
		if lejos <= RADIO and orden < cerca:
			cerca = orden
			elegido = edificio
	return elegido


static func cuantos(sim: Simulacion, bando: int, datos: DatosEdificio) -> int:
	return sim.edificios.reduce(func(suma: int, e: Edificio) -> int:
		return suma + int(e.bando == bando and e.vida > 0.0 and e.datos == datos), 0)


func avanzar(sim: Simulacion) -> void:
	var listos: Array[Edificio] = []
	var nuevos: Array[Edificio] = []
	for edificio in sim.edificios:
		if es_fortin(edificio) and edificio.vida > 0.0 and edificio.terminado():
			listos.append(edificio)
			if edificio.gente < 0.0:
				edificio.gente = edificio.datos.dotacion * VIDA_DE_CADA_UNO
				nuevos.append(edificio)
	if listos.is_empty():
		return
	_enlazar(sim, listos)
	for edificio in nuevos:
		_trazar_trinchera(sim, edificio)
	for edificio in listos:
		_cavar(sim, edificio)
		if edificio.gente == 0.0:
			_disputar(sim, edificio)
		elif sim.tick - edificio.atacado_en >= TICKS_SIN_FUEGO:
			var tarda := TICKS_RELEVO if edificio.eslabon > 0 else TICKS_RELEVO_SOLO
			edificio.gente = minf(edificio.gente + VIDA_DE_CADA_UNO / tarda, edificio.datos.dotacion * VIDA_DE_CADA_UNO)


## Numera la cadena desde cada base avanzada y, para los búnkeres, desde el Puesto. Uno vacío
## llega a unirse, pero no une a otros.
func _enlazar(sim: Simulacion, listos: Array[Edificio]) -> void:
	var antes: Dictionary[int, int] = {}
	var desde: Array[Edificio] = []
	for edificio in listos:
		antes[edificio.id] = edificio.eslabon
		edificio.eslabon = 0
	for edificio in sim.edificios:
		if (edificio.datos.avanzada and es_apoyo(edificio)) or (edificio.datos.es_nucleo and edificio.vida > 0.0):
			desde.append(edificio)
	while not desde.is_empty():
		var apoyo: Edificio = desde.pop_front()
		for edificio in listos:
			if edificio.eslabon == 0 and edificio.bando == apoyo.bando \
					and (edificio.datos.junto_al_nucleo or not apoyo.datos.es_nucleo) \
					and edificio.centro().distance_to(apoyo.centro()) <= RADIO:
				edificio.eslabon = apoyo.eslabon + 1
				if edificio.gente > 0.0:
					desde.append(edificio)
	for bando in 2:
		var sueltos: Array[int] = []
		for edificio in listos:
			if edificio.bando == bando and edificio.eslabon == 0 and antes[edificio.id] > 0 and edificio.gente > 0.0:
				sueltos.append(edificio.id)
		if sueltos:
			sim.anotar({tipo = Simulacion.Evento.CADENA_CORTADA, id = sueltos[0], ids = sueltos, bando = bando})


func herir(sim: Simulacion, edificio: Edificio, dano: float) -> void:
	if not es_fortin(edificio) or edificio.gente <= 0.0 or dano <= 0.0:
		return
	edificio.gente = maxf(edificio.gente - dano, 0.0)
	edificio.atacado_en = sim.tick
	if edificio.gente == 0.0:
		edificio.objetivo = 0
		sim.anotar({tipo = Simulacion.Evento.FORTIN_VACIO, id = edificio.id, bando = edificio.bando})


func _disputar(sim: Simulacion, edificio: Edificio) -> void:
	var junto := [false, false]
	for unidad in sim.unidades:
		if unidad.vida > 0.0 and not unidad.datos.es_vehiculo and unidad.dentro == 0 \
				and edificio.fachada(unidad.posicion).distance_to(unidad.posicion) <= CERCA:
			junto[unidad.bando] = true
	if junto[0] == junto[1]:
		edificio.toma = 0
		return
	var quien := 0 if junto[0] else 1
	if edificio.lo_toma != quien:
		edificio.toma = 0
		edificio.lo_toma = quien
	edificio.toma += 1
	if edificio.toma < TICKS_TOMA:
		return
	edificio.toma = 0
	edificio.gente = VIDA_DE_CADA_UNO
	if edificio.bando == quien:
		return
	edificio.bando = quien
	edificio.eslabon = 0
	edificio.descubierto = true
	for defensa in sim.defensas:
		if defensa.autor == edificio.id:
			defensa.bando = quien
			defensa.descubierta = true
	sim.anotar({tipo = Simulacion.Evento.FORTIN_TOMADO, id = edificio.id, bando = quien})


## En escuadra, por el lado donde haya más suelo libre. Donde hay algo queda un hueco.
func _trazar_trinchera(sim: Simulacion, edificio: Edificio) -> void:
	var apoyo := apoyo_de(sim, edificio.bando, edificio.centro(), edificio.datos, edificio)
	if apoyo == null or edificio.datos.trinchera == null:
		return
	var desde := Vector2i(edificio.centro().floor())
	var hasta := Vector2i(apoyo.centro().floor())
	var mejor: Array[Rect2i] = []
	var mas_celdas := 0
	for esquina: Vector2i in [Vector2i(hasta.x, desde.y), Vector2i(desde.x, hasta.y)]:
		var tramos := _tramos(sim, edificio.bando, desde, esquina) + _tramos(sim, edificio.bando, esquina, hasta)
		var celdas: int = tramos.reduce(func(suma: int, t: Rect2i) -> int: return suma + t.get_area(), 0)
		if celdas > mas_celdas:
			mas_celdas = celdas
			mejor = tramos
	for tramo in mejor:
		if sim.ingenieria.impedimento(sim, edificio.datos.trinchera, edificio.bando, tramo) == Simulacion.Impedimento.NINGUNO:
			sim.ingenieria.empezar(sim, edificio.datos.trinchera, edificio.bando, tramo, edificio.id)


static func _tramos(sim: Simulacion, bando: int, desde: Vector2i, hasta: Vector2i) -> Array[Rect2i]:
	var tramos: Array[Rect2i] = []
	var paso := (hasta - desde).sign()
	var largo := maxi(absi(hasta.x - desde.x), absi(hasta.y - desde.y))
	var actual := Rect2i()
	for i in largo:
		var celda := Rect2i(desde + paso * i, Vector2i.ONE)
		var ya := sim.ingenieria.en_celda(celda.position)
		var libre := sim.mapa.esta_despejado(celda) and not (ya and ya.la_conoce(bando)) \
			and not sim.economia.puntos.any(func(p: PuntoSuministro) -> bool: return p.contiene(Vector2(celda.position) + Vector2(0.5, 0.5)))
		if libre:
			actual = celda if actual.get_area() == 0 else actual.merge(celda)
		if actual.get_area() > 0 and (not libre or actual.get_area() == TRAMO or i == largo - 1):
			if actual.get_area() > 1:
				tramos.append(actual)
			actual = Rect2i()
	return tramos


## La gente del fortín cava sola, un tramo a la vez.
func _cavar(sim: Simulacion, edificio: Edificio) -> void:
	for defensa in sim.defensas:
		if defensa.autor == edificio.id and defensa.bando == edificio.bando and not defensa.terminada():
			defensa.trabajo += 1.0
			if defensa.terminada():
				sim.ingenieria.terminar(sim, defensa)
			return
