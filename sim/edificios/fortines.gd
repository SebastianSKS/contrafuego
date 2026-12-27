class_name Fortines
extends RefCounted
## Fortines (DISENO.md, "Fortín"): edificios con gente fija que dispara sola.
##
## Los disparos los resuelve Combate; aquí van la gente, sus relevos, quién se queda
## con uno vacío y la trinchera que lo une a la base avanzada.

const VIDA_DE_CADA_UNO := 100.0
## Metros hasta la base avanzada a los que se construye.
const RADIO := 20.0
const MAXIMO := 2
## Parte del daño que les llega a los de adentro: de una bala, de un cohete y de lo
## que estalla encima o al lado.
const DE_BALA := 0.25
const DE_COHETE := 0.6
const DE_EXPLOSION := 0.6
## Y parte del daño de una bala que recibe la obra: se queda en los costales.
const OBRA_A_BALAS := 0.25
## Un fortín vacío es de quien se quede junto a él este tiempo, sin rivales al lado.
const CERCA := 2.5
const TICKS_TOMA := 3 * Simulacion.TICKS_POR_SEGUNDO
## Lo que tarda en llegar cada relevo, con la base avanzada unida y sin ella.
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


## La base avanzada de su bando que lo surte, o null.
static func base_de(sim: Simulacion, bando: int, lugar: Vector2) -> Edificio:
	for edificio in sim.edificios:
		if edificio.bando == bando and edificio.datos.avanzada and edificio.vida > 0.0 and edificio.terminado() \
				and edificio.centro().distance_to(lugar) <= RADIO:
			return edificio
	return null


static func cuantos(sim: Simulacion, bando: int) -> int:
	return sim.edificios.reduce(func(suma: int, e: Edificio) -> int:
		return suma + int(e.bando == bando and e.vida > 0.0 and es_fortin(e)), 0)


func avanzar(sim: Simulacion) -> void:
	for edificio in sim.edificios:
		if not es_fortin(edificio) or edificio.vida <= 0.0 or not edificio.terminado():
			continue
		if edificio.gente < 0.0:
			# Recién terminado.
			edificio.gente = edificio.datos.dotacion * VIDA_DE_CADA_UNO
			_trazar_trinchera(sim, edificio)
		_cavar(sim, edificio)
		if edificio.gente == 0.0:
			_disputar(sim, edificio)
		elif sim.tick - edificio.atacado_en >= TICKS_SIN_FUEGO:
			var tarda := TICKS_RELEVO if base_de(sim, edificio.bando, edificio.centro()) else TICKS_RELEVO_SOLO
			edificio.gente = minf(edificio.gente + VIDA_DE_CADA_UNO / tarda, edificio.datos.dotacion * VIDA_DE_CADA_UNO)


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
	edificio.descubierto = true
	for defensa in sim.defensas:
		if defensa.autor == edificio.id:
			defensa.bando = quien
			defensa.descubierta = true
	sim.anotar({tipo = Simulacion.Evento.FORTIN_TOMADO, id = edificio.id, bando = quien})


## En escuadra, por el lado donde haya más suelo libre. Donde hay algo queda un hueco.
func _trazar_trinchera(sim: Simulacion, edificio: Edificio) -> void:
	var base := base_de(sim, edificio.bando, edificio.centro())
	if base == null or edificio.datos.trinchera == null:
		return
	var desde := Vector2i(edificio.centro().floor())
	var hasta := Vector2i(base.centro().floor())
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
