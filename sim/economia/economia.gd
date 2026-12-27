class_name Economia
extends RefCounted
## Suministros de cada bando, puntos que los dan, obras y reclutas en marcha.

const INICIALES := 200
## Cada cuánto se cobra.
const TICKS_POR_PAGO := 4 * Simulacion.TICKS_POR_SEGUNDO
const PAGO_BASE := 4
const PAGO_POR_PUNTO := 4
const TICKS_POR_REVISION := 5
## Vida que un taller devuelve cada segundo a los edificios propios dañados.
const REPARACION := 8.0
## Vida por segundo de un vehículo junto a un taller, y a cuántos metros cuenta.
const REPARACION_VEHICULO := 12.0
const RADIO_TALLER := 9.0
## Vida por segundo de un soldado junto a un hospital, y a cuántos metros cuenta.
const CURACION := 6.0
const RADIO_HOSPITAL := 9.0
## Lo que recibió fuego hace menos que esto no se repara ni se cura.
const TICKS_SIN_FUEGO := 6 * Simulacion.TICKS_POR_SEGUNDO
## Fracción de su vida con la que empieza una obra.
const VIDA_DE_OBRA := 0.1

var suministros: Array[int] = [INICIALES, INICIALES]
var puntos: Array[PuntoSuministro] = []
## Por bando y concepto, lo que entró o salió. Con INICIALES suma lo que hay en caja.
var cuentas: Array[Dictionary] = [{}, {}]


## Única forma de cobrar o gastar: así el informe final siempre cuadra.
func mover(bando: int, concepto: String, cuanto: int) -> void:
	suministros[bando] += cuanto
	cuentas[bando][concepto] = cuentas[bando].get(concepto, 0) + cuanto


## Lo que se produce, que en la preparación del modo por zonas tiene un tope. Devuelve lo que entró.
func producir(sim: Simulacion, bando: int, concepto: String, cuanto: int) -> int:
	var entra := sim.zonas.permitir(bando, cuanto)
	mover(bando, concepto, entra)
	return entra


func avanzar(sim: Simulacion) -> void:
	if (sim.tick + 1) % TICKS_POR_PAGO == 0:
		for bando in 2:
			# Por zonas, el enemigo ni construye ni recluta: no cobra.
			if sim.nucleo(bando) and not (sim.zonas.activa and bando == Zonas.RIVAL):
				producir(sim, bando, "base", PAGO_BASE)
				producir(sim, bando, "puntos", pago(bando) - PAGO_BASE)
	# Por zonas, las banderas son de quien tenga la zona.
	if sim.tick % TICKS_POR_REVISION == 0 and not sim.zonas.activa:
		_revisar_puntos(sim)
	for edificio in sim.edificios:
		if edificio.vida <= 0.0:
			continue
		if not edificio.terminado():
			_construir(sim, edificio)
		elif not edificio.cola.is_empty():
			_reclutar(sim, edificio)
		elif edificio.datos.cura:
			sim.pelotones.atender(sim, edificio)
	if sim.tick % Simulacion.TICKS_POR_SEGUNDO == 0:
		_reparar(sim)
		sim.pelotones.limpiar(sim)


## Lo que cobra ese bando cada vez.
func pago(bando: int) -> int:
	return PAGO_BASE + PAGO_POR_PUNTO * puntos_de(bando)


func pago_por_minuto(bando: int) -> int:
	return pago(bando) * 60 * Simulacion.TICKS_POR_SEGUNDO / TICKS_POR_PAGO


func puntos_de(bando: int) -> int:
	var suyos := 0
	for punto in puntos:
		suyos += int(punto.bando == bando)
	return suyos


## El punto que abarca ese lugar, o null.
func punto_en(lugar: Vector2) -> PuntoSuministro:
	for punto in puntos:
		if punto.contiene(lugar):
			return punto
	return null


func estado() -> Array:
	var datos: Array = [suministros]
	for punto in puntos:
		datos.append_array([punto.lugar, punto.bando, punto.dominio, punto.disputado])
	return datos


func _revisar_puntos(sim: Simulacion) -> void:
	for i in puntos.size():
		var punto := puntos[i]
		var capturan: Array[int] = [0, 0]
		var presentes: Array[int] = [0, 0]
		for unidad in sim.unidades:
			if punto.contiene(unidad.posicion):
				presentes[unidad.bando] += 1
				capturan[unidad.bando] += int(unidad.datos.captura)
		if punto.avanzar(capturan, presentes, TICKS_POR_REVISION * Simulacion.DURACION_TICK):
			punto.tomado_en = sim.tick
			sim.anotar({tipo = Simulacion.Evento.CAPTURA, punto = i, bando = punto.bando})
			if punto.bando != PuntoSuministro.NADIE:
				for unidad in sim.unidades:
					if unidad.bando == punto.bando and unidad.datos.captura and punto.contiene(unidad.posicion):
						Escalafon.premiar(sim, unidad, Escalafon.POR_CAPTURAR)


## La vida crece con la obra, pero el daño recibido no se perdona.
func _construir(sim: Simulacion, edificio: Edificio) -> void:
	var datos := edificio.datos
	var avance := minf(Simulacion.DURACION_TICK / datos.duracion, 1.0 - edificio.avance)
	edificio.vida += datos.vida * (1.0 - VIDA_DE_OBRA) * avance
	edificio.avance += avance
	if edificio.avance >= 0.9999:
		edificio.avance = 1.0
		sim.anotar({tipo = Simulacion.Evento.OBRA_TERMINADA, id = edificio.id})


func _reclutar(sim: Simulacion, edificio: Edificio) -> void:
	edificio.avance_recluta = minf(
		edificio.avance_recluta + Simulacion.DURACION_TICK / edificio.datos.duracion_de(edificio.cola[0]), 1.0)
	# Si no hubiera dónde ponerlo, espera ya listo y se vuelve a intentar.
	if edificio.avance_recluta >= 0.9999 and sim.desplegar(edificio.datos.miembros_de(edificio.cola[0]), edificio):
		edificio.cola.remove_at(0)
		edificio.avance_recluta = 0.0


func _reparar(sim: Simulacion) -> void:
	var talleres: Array[int] = [0, 0]
	for edificio in sim.edificios:
		if edificio.datos.repara and edificio.vida > 0.0 and edificio.terminado():
			talleres[edificio.bando] += 1
	for edificio in sim.edificios:
		if edificio.vida > 0.0 and edificio.terminado() \
				and sim.tick - edificio.atacado_en >= TICKS_SIN_FUEGO:
			edificio.vida = minf(edificio.vida + REPARACION * talleres[edificio.bando],
				edificio.datos.vida)
	for unidad in sim.unidades:
		if unidad.vida <= 0.0 or unidad.vida >= unidad.datos.vida \
				or sim.tick - unidad.bajo_fuego_en < TICKS_SIN_FUEGO or not atendido(sim, unidad):
			continue
		unidad.vida = minf(unidad.vida + (REPARACION_VEHICULO if unidad.datos.es_vehiculo else CURACION),
			unidad.datos.vida)


## Si está junto a un taller propio, siendo vehículo, o a un hospital, siendo soldado.
static func atendido(sim: Simulacion, unidad: Unidad) -> bool:
	var de_ruedas := unidad.datos.es_vehiculo
	return sim.edificios.any(func(e: Edificio) -> bool:
		return (e.datos.repara if de_ruedas else e.datos.cura) \
			and e.bando == unidad.bando and e.vida > 0.0 and e.terminado() \
			and e.fachada(unidad.posicion).distance_to(unidad.posicion) \
			<= (RADIO_TALLER if de_ruedas else RADIO_HOSPITAL))
