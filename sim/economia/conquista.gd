class_name Conquista
extends RefCounted
## Modo por puntos: cada bandera suma mientras se domine y la del centro suma más. Gana
## quien llegue primero a la meta. Perder el Puesto de Mando sigue siendo perder.

const TICKS_POR_CUENTA := 4 * Simulacion.TICKS_POR_SEGUNDO
const POR_BANDERA := 1
## Lo que suma de más cada bandera central.
const POR_CENTRAL := 2
## La meta crece con las banderas del mapa: así dura parecido en todos.
const META_POR_BANDERA := 200
## Dos banderas cuentan como igual de centrales si difieren menos que esto, en metros.
const PAREJAS := 2.0

var activa := false
var meta := 0
var tanteo: PackedInt32Array = [0, 0]
## Lugares en Economia.puntos. Si el mapa no tiene una en medio, las dos más parejas.
var centrales: PackedInt32Array = []


## Con los Puestos y las banderas ya en su lugar.
func empezar(sim: Simulacion) -> void:
	var puntos := sim.economia.puntos
	activa = true
	meta = META_POR_BANDERA * puntos.size()
	var ventaja: PackedFloat32Array = []
	for punto in puntos:
		ventaja.append(absf(punto.lugar.distance_to(sim.nucleo(0).centro()) - punto.lugar.distance_to(sim.nucleo(1).centro())))
	var menor := INF
	for cuanta in ventaja:
		menor = minf(menor, cuanta)
	centrales = []
	for i in ventaja.size():
		if ventaja[i] <= menor + PAREJAS:
			centrales.append(i)


func avanzar(sim: Simulacion) -> void:
	if not activa or not sim.desenlace.is_empty() or (sim.tick + 1) % TICKS_POR_CUENTA != 0:
		return
	for bando in 2:
		tanteo[bando] = mini(tanteo[bando] + ritmo(sim, bando), meta)
	if tanteo[0] >= meta or tanteo[1] >= meta:
		sim.desenlace = {ganador = Simulacion.EMPATE if tanteo[0] == tanteo[1] else int(tanteo[1] > tanteo[0]),
			tick = sim.tick, por_puntos = true}


## Lo que suma ese bando en cada cuenta.
func ritmo(sim: Simulacion, bando: int) -> int:
	var suma := 0
	for i in sim.economia.puntos.size():
		if sim.economia.puntos[i].bando == bando:
			suma += valor(i)
	return suma


func valor(punto: int) -> int:
	return POR_BANDERA + (POR_CENTRAL if centrales.has(punto) else 0)


## Segundos para que ese bando gane si nada cambia. INF si no tiene banderas.
func le_falta(sim: Simulacion, bando: int) -> float:
	var suma := ritmo(sim, bando)
	return INF if suma == 0 else ceilf(float(meta - tanteo[bando]) / suma) * TICKS_POR_CUENTA / Simulacion.TICKS_POR_SEGUNDO
