class_name Economia
extends RefCounted
## Suministros de cada bando, puntos que los dan, obras y reclutas en marcha.

## Con lo que empieza quien no diga otra cosa: ver DatosFaccion.suministros_iniciales.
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
## Lo que atiende un taller móvil, contra 1 de un Taller de verdad.
const TALLER_MOVIL := 0.6
## Cada edificio igual de más apura a los otros en esta parte, hasta el doble.
const PRISA_POR_OTRO := 0.25
const PRISA_MAXIMA := 2.0
## Vida por segundo de un soldado junto a un hospital, y a cuántos metros cuenta.
const CURACION := 6.0
const RADIO_HOSPITAL := 9.0
## Lo que recibió fuego hace menos que esto no se repara ni se cura.
const TICKS_SIN_FUEGO := 6 * Simulacion.TICKS_POR_SEGUNDO
## Fracción de su vida con la que empieza una obra.
const VIDA_DE_OBRA := 0.1

var suministros: Array[int] = [INICIALES, INICIALES]
## Con cuánto empezó cada bando.
var iniciales: Array[int] = [INICIALES, INICIALES]
var puntos: Array[PuntoSuministro] = []
## Por bando y concepto, lo que entró o salió. Con los iniciales suma lo que hay en caja.
var cuentas: Array[Dictionary] = [{}, {}]
var convoyes := Convoyes.new()


func empezar_con(bando: int, cuanto: int) -> void:
	iniciales[bando] = cuanto
	suministros[bando] = cuanto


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
				producir(sim, bando, "base", pago_base())
				producir(sim, bando, "puntos", pago(bando) - pago_base())
	# Por zonas, las banderas son de quien tenga la zona.
	if sim.tick % TICKS_POR_REVISION == 0 and not sim.zonas.activa:
		_revisar_puntos(sim)
	for edificio in sim.edificios:
		if edificio.vida <= 0.0:
			continue
		if not edificio.terminado():
			construir(sim, edificio)
		elif not edificio.cola.is_empty():
			_reclutar(sim, edificio)
		elif edificio.repite != -1:
			if sim.tick % TICKS_POR_REVISION == 0:
				sim.encolar(edificio, edificio.repite)
		elif edificio.datos.cura:
			sim.pelotones.atender(sim, edificio)
		if edificio.mejora != -1:
			_mejorar(sim, edificio)
	convoyes.avanzar(sim)
	if sim.tick % Simulacion.TICKS_POR_SEGUNDO == 0:
		_reparar(sim)
		sim.pelotones.limpiar(sim)


## Lo que cobra ese bando cada vez.
func pago(bando: int) -> int:
	return pago_base() + PAGO_POR_PUNTO * puntos_de(bando)


func pago_base() -> int:
	return Convoyes.PAGO_BASE if convoyes.activos else PAGO_BASE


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
	var datos: Array = [suministros, convoyes.activos]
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


## Un tick de obra. La vida crece con ella, pero el daño recibido no se perdona. "cuanto" es la
## parte de lo normal: cada ingeniero que ayuda suma la suya.
func construir(sim: Simulacion, edificio: Edificio, cuanto := 1.0) -> void:
	var datos := edificio.datos
	var avance := minf(cuanto * Simulacion.DURACION_TICK / datos.duracion, 1.0 - edificio.avance)
	edificio.vida += datos.vida * (1.0 - VIDA_DE_OBRA) * avance
	edificio.avance += avance
	if edificio.avance >= 0.9999:
		edificio.avance = 1.0
		# Lo que se fue en redondeos: si no, saldría "dañado" por una millonésima.
		edificio.vida = minf(snappedf(edificio.vida, 0.01), datos.vida)
		sim.anotar({tipo = Simulacion.Evento.OBRA_TERMINADA, id = edificio.id})


## Por cuánto se multiplica lo rápido que trabaja: sus mejoras y los otros iguales.
static func rapidez(sim: Simulacion, edificio: Edificio) -> float:
	var otros := 0
	if not edificio.datos.avanzada:
		for otro in sim.edificios:
			otros += int(otro != edificio and otro.bando == edificio.bando and otro.datos == edificio.datos \
				and otro.vida > 0.0 and otro.terminado())
	return minf(1.0 + PRISA_POR_OTRO * otros, PRISA_MAXIMA) * edificio.producto(&"rapidez")


func _mejorar(sim: Simulacion, edificio: Edificio) -> void:
	edificio.avance_mejora += Simulacion.DURACION_TICK / edificio.datos.mejoras[edificio.mejora].duracion
	if edificio.avance_mejora < 0.9999:
		return
	edificio.mejoras.append(edificio.mejora)
	sim.anotar({tipo = Simulacion.Evento.MEJORA_LISTA, id = edificio.id, cual = edificio.mejora, bando = edificio.bando})
	edificio.mejora = -1
	edificio.avance_mejora = 0.0


func _reclutar(sim: Simulacion, edificio: Edificio) -> void:
	edificio.avance_recluta = minf(edificio.avance_recluta
		+ Simulacion.DURACION_TICK * rapidez(sim, edificio) / edificio.datos.duracion_de(edificio.cola[0]), 1.0)
	# Si no hubiera dónde ponerlo, espera ya listo y se vuelve a intentar.
	if edificio.avance_recluta >= 0.9999 and sim.desplegar(edificio.datos.miembros_de(edificio.cola[0]), edificio):
		edificio.cola.remove_at(0)
		edificio.avance_recluta = 0.0


func _reparar(sim: Simulacion) -> void:
	var talleres: Array[float] = [0.0, 0.0]
	for edificio in sim.edificios:
		if edificio.datos.repara and edificio.vida > 0.0 and edificio.terminado():
			talleres[edificio.bando] += edificio.producto(&"servicio")
	for edificio in sim.edificios:
		if edificio.vida > 0.0 and edificio.terminado() \
				and sim.tick - edificio.atacado_en >= TICKS_SIN_FUEGO:
			edificio.vida = minf(edificio.vida + REPARACION * talleres[edificio.bando],
				edificio.datos.vida)
	for unidad in sim.unidades:
		if unidad.vida <= 0.0 or unidad.vida >= unidad.datos.vida \
				or sim.tick - unidad.bajo_fuego_en < TICKS_SIN_FUEGO:
			continue
		unidad.vida = minf(unidad.vida + servicio(sim, unidad) * (REPARACION_VEHICULO if unidad.datos.es_vehiculo else CURACION),
			unidad.datos.vida)


## Si está junto a un taller propio, siendo vehículo, o a donde curen, siendo soldado.
static func atendido(sim: Simulacion, unidad: Unidad) -> bool:
	return servicio(sim, unidad) > 0.0


## Qué tan bien lo atienden donde está: 1 es lo normal y 0, nadie.
static func servicio(sim: Simulacion, unidad: Unidad) -> float:
	var mejor := 0.0
	for edificio in sim.edificios:
		if edificio.bando != unidad.bando or edificio.vida <= 0.0 or not edificio.terminado() \
				or not (edificio.datos.repara if unidad.datos.es_vehiculo else edificio.cura()):
			continue
		if edificio.fachada(unidad.posicion).distance_to(unidad.posicion) <= radio_de(edificio):
			mejor = maxf(mejor, edificio.producto(&"servicio"))
	if mejor < TALLER_MOVIL and unidad.datos.es_vehiculo:
		for otra in sim.unidades:
			if otra != unidad and otra.bando == unidad.bando and repara_ahora(otra) \
					and otra.posicion.distance_to(unidad.posicion) <= otra.datos.repara_a:
				return TALLER_MOVIL
	return mejor


## Si ese taller móvil tiene junto un vehículo dañado de los suyos.
static func repara_a_alguien(sim: Simulacion, taller: Unidad) -> bool:
	return repara_ahora(taller) and sim.unidades.any(func(u: Unidad) -> bool:
		return u != taller and u.bando == taller.bando and u.datos.es_vehiculo and u.vida < u.datos.vida \
			and u.posicion.distance_to(taller.posicion) <= taller.datos.repara_a)


## Un taller móvil trabaja parado.
static func repara_ahora(unidad: Unidad) -> bool:
	return unidad.datos.repara_a > 0.0 and unidad.vida > 0.0 and not unidad.camina()


## Hasta cuántos metros de sus muros atiende un hospital o un taller.
static func radio_de(edificio: Edificio) -> float:
	return (RADIO_TALLER if edificio.datos.repara else RADIO_HOSPITAL) * edificio.producto(&"radio")
