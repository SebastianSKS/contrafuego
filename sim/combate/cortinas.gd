class_name Cortinas
## La cortina de humo que un vehículo suelta solo (DISENO.md, "Humo automático de los
## vehículos"). No cambia sus órdenes: solo tapa a quien le tira.

## Con esta parte de su vida o menos la suelta al recibir otro golpe. Si ya se aleja de
## quien le tira, basta con esta otra.
const MALHERIDO := 0.5
const AL_RETIRARSE := 0.85
## Un golpe que le quita menos que esta parte de su vida no la gasta.
const GOLPE := 0.01
## Metros desde el vehículo donde cae, hacia quien le tira.
const ADELANTE := 4.0
## Más cerca que esto se verían a través del humo.
const MUY_CERCA := 11.0


static func lista(sim: Simulacion, unidad: Unidad) -> bool:
	return unidad.datos.cortina != null and sim.tick >= unidad.lanza_en[Granadas.HUMO]


## Segundos que faltan para que tenga otra.
static func espera(sim: Simulacion, unidad: Unidad) -> int:
	return ceili(maxf(unidad.lanza_en[Granadas.HUMO] - sim.tick, 0.0) / Simulacion.TICKS_POR_SEGUNDO)


## Le acaban de hacer ese daño desde ahí. Si no se sabe de dónde, es su propio lugar.
static func revisar(sim: Simulacion, unidad: Unidad, desde: Vector2, dano: float) -> void:
	if not lista(sim, unidad) or unidad.vida <= 0.0 or dano < unidad.datos.vida * GOLPE:
		return
	# Con la orden de atacar a alguien, taparlo sería desobedecer.
	if unidad.tarea and unidad.tarea.tipo == Orden.Tipo.ATACAR:
		return
	var lejos := unidad.posicion.distance_to(desde)
	if lejos > 0.0 and lejos < MUY_CERCA:
		return
	var hacia := unidad.posicion.direction_to(desde)
	var se_va := unidad.camina() and unidad.marcha().dot(hacia) < 0.0
	if unidad.vida > unidad.datos.vida * (AL_RETIRARSE if se_va else MALHERIDO):
		return
	var datos := unidad.datos.cortina
	unidad.lanza_en[Granadas.HUMO] = sim.tick + roundi(datos.recarga * Simulacion.TICKS_POR_SEGUNDO)
	sim.granadas.soltar(sim, unidad.posicion + hacia * ADELANTE, datos.radio, datos.humo)
	sim.anotar({tipo = Simulacion.Evento.CORTINA, id = unidad.id, bando = unidad.bando, lugar = unidad.posicion})
