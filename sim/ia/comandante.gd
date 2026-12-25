class_name Comandante
extends RefCounted
## Dirige al bando de la computadora. No hace trampa: usa las mismas órdenes que
## el jugador y solo sabe de los enemigos que sus soldados están viendo. Los dos
## bandos conocen el mapa y dónde está el Puesto de Mando rival.
##
## Deja una guardia en casa y lanza asaltos: reúne al grupo junto a un paso del
## río, cruza combatiendo y va por el Puesto. Si lo destrozan, se retira y prueba
## por otro lado. Tras MAXIMO_RETIRADAS lo arriesga todo, guardia incluida:
## así ninguna partida queda en espera para siempre.

enum Fase { ESPERA, REUNION, ASALTO }

const TICKS_ENTRE_DECISIONES := 2 * Simulacion.TICKS_POR_SEGUNDO
## Tiempo para que el jugador se acomode antes del primer asalto.
const PRIMER_ASALTO := 60 * Simulacion.TICKS_POR_SEGUNDO
const DESCANSO := 25 * Simulacion.TICKS_POR_SEGUNDO
## Si alguien se retrasa, no se le espera más que esto.
const ESPERA_MAXIMA := 40 * Simulacion.TICKS_POR_SEGUNDO
const PARTE_DE_GUARDIA := 0.3
const MAXIMO_RETIRADAS := 2
## Metros desde el Puesto propio donde un enemigo cuenta como invasor.
const RADIO_DEFENSA := 45.0
const RADIO_REUNION := 10.0
## Qué tan lejos del paso se reúnen y a dónde salen tras cruzarlo.
const DISTANCIA_AL_PASO := 14.0
## Un invasor debe moverse esto para que la defensa cambie de rumbo.
const CAMBIO_DE_RUMBO := 8.0

var bando: int
var fase := Fase.ESPERA
var retiradas := 0
var asaltos := 0

var _azar := RandomNumberGenerator.new()
var _proximo_asalto := PRIMER_ASALTO
var _fase_desde := 0
var _grupo: PackedInt32Array = []
var _tamano_inicial := 0
var _paso := -1
var _defendiendo := false
var _invasor := Vector2.INF
## Centro de cada puente.
var _pasos: PackedVector2Array = []


func _init(que_bando: int, mapa: MapaSim, semilla: int) -> void:
	bando = que_bando
	_azar.seed = semilla
	_pasos = _buscar_pasos(mapa)


## Se llama antes de cada tick de la simulación.
func avanzar(sim: Simulacion) -> void:
	if sim.tick % TICKS_ENTRE_DECISIONES != 0 or not sim.desenlace.is_empty():
		return
	var casa := sim.nucleo(bando)
	var meta := sim.nucleo(1 - bando)
	if casa == null or meta == null:
		return
	var tropas: Array[Unidad] = []
	for unidad in sim.unidades:
		if unidad.bando == bando:
			tropas.append(unidad)
	var vivos: PackedInt32Array = []
	for id in _grupo:
		if sim.unidad(id):
			vivos.append(id)
	_grupo = vivos
	if tropas.is_empty() or _defender(sim, casa, tropas):
		return
	match fase:
		Fase.ESPERA:
			if sim.tick >= _proximo_asalto:
				_reunir(sim, casa, tropas)
		Fase.REUNION:
			_esperar_al_grupo(sim, casa, meta)
		Fase.ASALTO:
			_asaltar(sim, casa, meta)


## Si hay invasores, los que están en casa van contra el más cercano al Puesto.
## Un grupo que ya cruza el río sigue: volver solo lo dejaría a medio camino.
func _defender(sim: Simulacion, casa: Edificio, tropas: Array[Unidad]) -> bool:
	var invasor: Unidad = null
	for unidad in sim.unidades:
		if unidad.bando == bando or not sim.es_visible(unidad):
			continue
		var lejos := unidad.posicion.distance_to(casa.centro())
		if lejos <= RADIO_DEFENSA \
				and (invasor == null or lejos < invasor.posicion.distance_to(casa.centro())):
			invasor = unidad
	if invasor == null:
		if _defendiendo:
			_defendiendo = false
			_invasor = Vector2.INF
			_ordenar_mover(sim, _sin_grupo(tropas), casa.centro())
		return false
	if not _defendiendo or _invasor.distance_to(invasor.posicion) > CAMBIO_DE_RUMBO:
		_defendiendo = true
		_invasor = invasor.posicion
		if fase == Fase.REUNION:
			_descansar(sim)
		var defensores := _sin_grupo(tropas)
		if not defensores.is_empty():
			sim.ordenar(Orden.avanzar(bando, defensores, invasor.posicion))
	# El asalto sigue su curso aunque en casa se combata.
	return fase != Fase.ASALTO


func _reunir(sim: Simulacion, casa: Edificio, tropas: Array[Unidad]) -> void:
	var a_todo := retiradas >= MAXIMO_RETIRADAS
	# Se quedan de guardia los que ya están más cerca de casa.
	var por_cercania := tropas.duplicate()
	por_cercania.sort_custom(func(a: Unidad, b: Unidad) -> bool:
		var lejos_a := a.posicion.distance_squared_to(casa.centro())
		var lejos_b := b.posicion.distance_squared_to(casa.centro())
		return a.id < b.id if lejos_a == lejos_b else lejos_a < lejos_b)
	var guardia := 0 if a_todo else ceili(tropas.size() * PARTE_DE_GUARDIA)
	_grupo = []
	for unidad: Unidad in por_cercania.slice(guardia):
		_grupo.append(unidad.id)
	if _grupo.is_empty():
		# Queda uno solo: también va.
		_grupo = _sin_grupo(tropas)
	_tamano_inicial = _grupo.size()
	_elegir_paso()
	asaltos += 1
	_cambiar_fase(sim, Fase.REUNION)
	_ordenar_mover(sim, _grupo, _punto_de_reunion(casa))


func _esperar_al_grupo(sim: Simulacion, casa: Edificio, meta: Edificio) -> void:
	if _grupo.is_empty():
		_descansar(sim)
		return
	var punto := _punto_de_reunion(casa)
	var listos := 0
	for id in _grupo:
		listos += int(sim.unidad(id).posicion.distance_to(punto) <= RADIO_REUNION)
	if listos < _grupo.size() and sim.tick - _fase_desde < ESPERA_MAXIMA:
		return
	_cambiar_fase(sim, Fase.ASALTO)
	if not _pasos.is_empty():
		var paso := _pasos[_paso]
		sim.ordenar(Orden.avanzar(bando, _grupo, paso))
		sim.ordenar(Orden.avanzar(bando, _grupo,
			paso + paso.direction_to(meta.centro()) * DISTANCIA_AL_PASO, true))
	# Avanzar y no atacar: así primero se ocupan de quien les dispara.
	sim.ordenar(Orden.avanzar(bando, _grupo, meta.centro(), not _pasos.is_empty()))


func _asaltar(sim: Simulacion, casa: Edificio, meta: Edificio) -> void:
	if _grupo.is_empty():
		retiradas += 1
		_descansar(sim)
		return
	var enemigos := 0
	for unidad in sim.unidades:
		enemigos += int(unidad.bando != bando and sim.es_visible(unidad))
	if retiradas < MAXIMO_RETIRADAS and _grupo.size() * 2 <= _tamano_inicial \
			and enemigos >= _grupo.size():
		retiradas += 1
		_ordenar_mover(sim, _grupo, casa.centro())
		_descansar(sim)
		return
	# Quien se quedó sin órdenes vuelve a la carga.
	var libres: PackedInt32Array = []
	for id in _grupo:
		if sim.unidad(id).tarea == null:
			libres.append(id)
	if not libres.is_empty():
		sim.ordenar(Orden.avanzar(bando, libres, meta.centro()))


func _descansar(sim: Simulacion) -> void:
	_grupo = []
	_proximo_asalto = sim.tick + DESCANSO
	_cambiar_fase(sim, Fase.ESPERA)


func _cambiar_fase(sim: Simulacion, nueva: Fase) -> void:
	fase = nueva
	_fase_desde = sim.tick


func _ordenar_mover(sim: Simulacion, ids: PackedInt32Array, punto: Vector2) -> void:
	if not ids.is_empty():
		sim.ordenar(Orden.mover(bando, ids, punto))


func _sin_grupo(tropas: Array[Unidad]) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for unidad in tropas:
		if not _grupo.has(unidad.id):
			ids.append(unidad.id)
	return ids


## Uno al azar, pero nunca el mismo dos veces seguidas.
func _elegir_paso() -> void:
	if _pasos.size() < 2:
		_paso = _pasos.size() - 1
		return
	var nuevo := _azar.randi() % (_pasos.size() - (0 if _paso == -1 else 1))
	_paso = nuevo + 1 if _paso != -1 and nuevo >= _paso else nuevo


func _punto_de_reunion(casa: Edificio) -> Vector2:
	if _pasos.is_empty():
		return casa.centro()
	var paso := _pasos[_paso]
	return paso + paso.direction_to(casa.centro()) * DISTANCIA_AL_PASO


## Junta las celdas de puente que se tocan y devuelve el centro de cada grupo.
static func _buscar_pasos(mapa: MapaSim) -> PackedVector2Array:
	var centros: PackedVector2Array = []
	var vistas: Dictionary[Vector2i, bool] = {}
	for y in mapa.alto:
		for x in mapa.ancho:
			var origen := Vector2i(x, y)
			if vistas.has(origen) or mapa.tipo(origen) != MapaSim.Celda.PUENTE:
				continue
			vistas[origen] = true
			var cola: Array[Vector2i] = [origen]
			var suma := Vector2.ZERO
			var cuantas := 0
			while not cola.is_empty():
				var celda: Vector2i = cola.pop_back()
				suma += Vector2(celda) + Vector2(0.5, 0.5)
				cuantas += 1
				for lado in MapaSim.LADOS:
					var vecina := celda + lado
					if mapa.contiene(vecina) and not vistas.has(vecina) \
							and mapa.tipo(vecina) == MapaSim.Celda.PUENTE:
						vistas[vecina] = true
						cola.append(vecina)
			centros.append(suma / cuantas)
	return centros
