class_name Aviacion
extends RefCounted
## Ataques aéreos y helicópteros: se piden, llegan, atacan y se van. Ver DISENO.md,
## "Aire". A quién le tira un helicóptero y quién le tira a él lo decide Combate.

const AVION := 0
const HELICOPTERO := 1
const PARACAIDISTAS := 2
const CATALOGO: Array[DatosAereo] = [preload("res://datos/aire/avion.tres"), preload("res://datos/aire/helicoptero.tres"),
	preload("res://datos/aire/paracaidistas.tres")]
## Metros al Puesto del rival a los que nadie salta: ahí los esperan.
const LEJOS_DEL_PUESTO := 45.0
## Metros de su lugar a los que se busca suelo libre para caer.
const DERIVA := 14
const TICKS_ENTRE_MIRADAS := 5
## Metros a los que se nota uno enemigo, desde donde sea.
const SE_NOTA := 65.0
const LLEGO := 1.5
## Metros más allá del mapa donde aparecen y se pierden.
const AFUERA := 40.0
const TICKS_ENTRE_QUEMADAS := 10
## Parte del fuego que le llega a un vehículo, a quien está en una casa y en una zanja.
const A_VEHICULO := 0.6
const EN_CASA := 0.4
const EN_ZANJA := 0.8
const A_CONSTRUCCION := 1.2
const SUSTO := 0.35
## Metros de más que se alejan del fuego los que estaban sin hacer nada.
const HOLGURA := 2.5

## Todo lo que está en el aire, menos los drones.
var naves: Array[Aeronave] = []
## Lo que arde en el suelo: {lugar, radio, desde, hasta, bando, quema}. Desde y hasta, en ticks.
var fuegos: Array[Dictionary] = []
## Por bando y tipo, desde qué tick se puede volver a pedir.
var listo_en: Array[Array] = [[0, 0, 0], [0, 0, 0]]
## Los que vienen cayendo: {cual, bando, escuadra, lugar, desde, hasta}. "cual" es su lugar en gente().
var saltos: Array[Dictionary] = []
## Los paracaidistas de cada ejército. Vacío, los del catálogo.
var propios: Array[Array] = [[], []]


## Quiénes saltan de un avión de ese bando.
func gente(bando: int) -> Array:
	return propios[bando] if not propios[bando].is_empty() else CATALOGO[PARACAIDISTAS].soldados


## Los que ese bando trae en el aire: también cuentan para el máximo.
func por_caer(bando: int) -> int:
	var suma := 0
	for salto in saltos:
		suma += int(salto.bando == bando)
	for actual in naves:
		if actual.bando == bando and actual.datos.lleva_gente():
			suma += gente(bando).size() - actual.soltadas
	return suma


## Por qué ese bando no puede pedir ese apoyo ahora.
func impedimento(sim: Simulacion, bando: int, cual: int, lugar: Vector2) -> Simulacion.Impedimento:
	if not sim.mapa.contiene(Vector2i(lugar.floor())):
		return Simulacion.Impedimento.OCUPADO
	if sim.mapa.esta_cerrada(Vector2i(lugar.floor())):
		return Simulacion.Impedimento.ZONA_CERRADA
	if cual == HELICOPTERO and de(bando, HELICOPTERO):
		# Ya está pagado: solo cambia de lugar.
		return Simulacion.Impedimento.NINGUNO
	if not sim.edificios.any(func(e: Edificio) -> bool: return e.bando == bando and e.vida > 0.0 and e.terminado() and e.datos.repara):
		return Simulacion.Impedimento.SIN_TALLER
	if cual == PARACAIDISTAS:
		var suyo := sim.nucleo(1 - bando)
		if suyo and suyo.fachada(lugar).distance_to(lugar) < LEJOS_DEL_PUESTO:
			return Simulacion.Impedimento.JUNTO_AL_RIVAL
		if sim.tropas(bando) + gente(bando).size() > Simulacion.TROPAS_MAXIMAS:
			return Simulacion.Impedimento.MUCHAS_TROPAS
	if sim.tick < listo_en[bando][cual]:
		return Simulacion.Impedimento.EN_ESPERA
	if sim.economia.suministros[bando] < CATALOGO[cual].costo:
		return Simulacion.Impedimento.SIN_SUMINISTROS
	return Simulacion.Impedimento.NINGUNO


## La que ese bando tiene en el aire y aún puede recibir órdenes, o null.
func de(bando: int, cual: int) -> Aeronave:
	for nave in naves:
		if nave.bando == bando and nave.datos == CATALOGO[cual] and not nave.regresa and nave.vida > 0.0:
			return nave
	return null


func nave(id: int) -> Aeronave:
	for actual in naves:
		if actual.id == id:
			return actual
	return null


## "hacia" es el rumbo con el que el avión cruza la franja.
func pedir(sim: Simulacion, bando: int, cual: int, lugar: Vector2, hacia: Vector2) -> void:
	if cual < 0 or cual >= CATALOGO.size() or impedimento(sim, bando, cual, lugar) != Simulacion.Impedimento.NINGUNO:
		return
	var datos := CATALOGO[cual]
	var volando := de(bando, cual) if cual == HELICOPTERO else null
	if volando:
		volando.destino = lugar
		return
	sim.economia.mover(bando, "aire", -datos.costo)
	listo_en[bando][cual] = sim.tick + roundi(datos.espera * Simulacion.TICKS_POR_SEGUNDO)
	var nueva := Aeronave.new()
	nueva.id = sim.nuevo_id()
	nueva.bando = bando
	nueva.datos = datos
	nueva.vida = datos.vida
	nueva.destino = lugar
	if datos.bombas > 0:
		nueva.rumbo = hacia
		nueva.posicion = lugar - hacia * (datos.velocidad * datos.aviso + largo(datos) / 2.0)
	else:
		nueva.posicion = _orilla(sim, bando)
		nueva.rumbo = nueva.posicion.direction_to(lugar)
	nueva.posicion_anterior = nueva.posicion
	naves.append(nueva)
	sim.anotar({tipo = Simulacion.Evento.AIRE_VIENE, id = nueva.id, bando = bando, lugar = lugar, cual = cual})


## Metros que mide la franja que quema.
static func largo(datos: DatosAereo) -> float:
	return datos.paso * (datos.bombas - 1) + datos.radio * 2.0


func avanzar(sim: Simulacion) -> void:
	if not naves.is_empty():
		var siguen: Array[Aeronave] = []
		for actual in naves:
			actual.posicion_anterior = actual.posicion
			if actual.vida <= 0.0:
				var perdidos := gente(actual.bando).size() - actual.soltadas if actual.datos.lleva_gente() else 0
				sim.bajas[actual.bando] += perdidos
				sim.anotar({tipo = Simulacion.Evento.AIRE_CAE, id = actual.id, lugar = actual.posicion, bando = actual.bando,
					cual = CATALOGO.find(actual.datos), perdidos = perdidos})
				continue
			if _lanzar_gente(sim, actual) if actual.datos.lleva_gente() \
					else _bombardear(sim, actual) if actual.datos.bombas > 0 else _escoltar(sim, actual):
				siguen.append(actual)
				if (sim.tick + actual.id) % TICKS_ENTRE_MIRADAS == 0:
					_mirar(sim, actual)
		naves = siguen
	if not saltos.is_empty():
		_aterrizar(sim)
	if not fuegos.is_empty():
		fuegos = fuegos.filter(func(f: Dictionary) -> bool: return f.hasta > sim.tick)
		if sim.tick % TICKS_ENTRE_QUEMADAS == 0:
			_quemar(sim)


## Pasa de largo y va soltando. Devuelve si sigue en el aire.
func _bombardear(sim: Simulacion, avion: Aeronave) -> bool:
	var datos := avion.datos
	avion.posicion += avion.rumbo * datos.velocidad * Simulacion.DURACION_TICK
	var avance := (avion.posicion - avion.destino).dot(avion.rumbo)
	var primera := -datos.paso * (datos.bombas - 1) / 2.0
	while avion.soltadas < datos.bombas and avance >= primera + datos.paso * avion.soltadas:
		var lugar := avion.destino + avion.rumbo * (primera + datos.paso * avion.soltadas)
		avion.soltadas += 1
		if sim.mapa.contiene(Vector2i(lugar.floor())):
			_soltar(sim, avion, lugar)
	return avance < 0.0 or _sobre_el_mapa(sim, avion.posicion)


## Pasa de largo y van saltando. Devuelve si sigue en el aire.
func _lanzar_gente(sim: Simulacion, avion: Aeronave) -> bool:
	var datos := avion.datos
	var cuantos := gente(avion.bando).size()
	avion.posicion += avion.rumbo * datos.velocidad * Simulacion.DURACION_TICK
	var avance := (avion.posicion - avion.destino).dot(avion.rumbo)
	var primero := -datos.entre_saltos * (cuantos - 1) / 2.0
	while avion.soltadas < cuantos and avance >= primero + datos.entre_saltos * avion.soltadas:
		# De un lado y del otro del avión, para que no caigan en fila.
		var punto := avion.destino + avion.rumbo * (primero + datos.entre_saltos * avion.soltadas) \
			+ avion.rumbo.orthogonal() * (1.5 if avion.soltadas % 2 else -1.5)
		saltos.append({cual = avion.soltadas, bando = avion.bando, escuadra = avion.id, lugar = _donde_cae(sim, avion.bando, punto),
			desde = sim.tick, hasta = sim.tick + roundi(datos.caida * Simulacion.TICKS_POR_SEGUNDO)})
		avion.soltadas += 1
	return avance < 0.0 or _sobre_el_mapa(sim, avion.posicion)


## El suelo libre más próximo desde donde se pueda llegar a su Puesto: nadie se queda en un techo.
func _donde_cae(sim: Simulacion, bando: int, punto: Vector2) -> Vector2:
	var base := sim.rutas.zona(sim.mapa.inicio_jugador if bando == 0 else sim.mapa.inicio_enemigo)
	var celda := Vector2i(punto.floor())
	for radio in DERIVA:
		for vecina in BuscadorRutas.contorno(Rect2i(celda, Vector2i.ONE).grow(radio - 1)) if radio else [celda]:
			if sim.mapa.contiene(vecina) and sim.rutas.zona(vecina) == base and not sim.mapa.esta_cerrada(vecina):
				return Vector2(vecina) + Vector2(0.5, 0.5)
	return punto


## Los que ya tocaron el suelo entran a la partida, juntos en una escuadra.
func _aterrizar(sim: Simulacion) -> void:
	var siguen: Array[Dictionary] = []
	for salto in saltos:
		if salto.hasta > sim.tick:
			siguen.append(salto)
			continue
		var nuevo := sim.crear_unidad(gente(salto.bando)[salto.cual], salto.bando, salto.lugar)
		if nuevo:
			nuevo.escuadra = salto.escuadra
			sim.pelotones.dar_turno(salto.escuadra, salto.bando)
			sim.pelotones.sumar(salto.escuadra, nuevo.datos)
	saltos = siguen


func _soltar(sim: Simulacion, avion: Aeronave, lugar: Vector2) -> void:
	var datos := avion.datos
	sim.anotar({tipo = Simulacion.Evento.BOMBA, lugar = lugar, radio = datos.radio})
	var fuego := {lugar = lugar, radio = datos.radio, desde = sim.tick,
		hasta = sim.tick + roundi(datos.arde * Simulacion.TICKS_POR_SEGUNDO), bando = avion.bando, quema = datos.quema}
	fuegos.append(fuego)
	_danar_en(sim, fuego, datos.golpe)
	sim.ingenieria.golpear(sim, lugar, datos.golpe, datos.radio)


## Va a su lugar, lo cuida y regresa. Devuelve si sigue en el aire.
func _escoltar(sim: Simulacion, heli: Aeronave) -> bool:
	if heli.hasta and sim.tick >= heli.hasta:
		heli.regresa = true
	var meta := _orilla(sim, heli.bando) if heli.regresa else heli.destino
	var falta := heli.posicion.distance_to(meta)
	if falta <= LLEGO:
		if heli.regresa:
			return false
		if heli.hasta == 0:
			heli.hasta = sim.tick + roundi(heli.datos.estancia * Simulacion.TICKS_POR_SEGUNDO)
	else:
		# Frena al llegar.
		var rapidez := heli.datos.velocidad * clampf(falta / 12.0, 0.25, 1.0)
		heli.posicion = heli.posicion.move_toward(meta, rapidez * Simulacion.DURACION_TICK)
	var mira := sim.punto_de_mira(heli.objetivo, heli.posicion) if heli.objetivo else Vector2.INF
	var hacia := mira if mira != Vector2.INF else meta
	if heli.posicion.distance_to(hacia) > LLEGO:
		heli.rumbo = Vector2.from_angle(rotate_toward(heli.rumbo.angle(), heli.posicion.angle_to_point(hacia), 1.8 * Simulacion.DURACION_TICK))
	return true


## Por donde entra y sale: detrás de su Puesto, fuera del mapa.
func _orilla(sim: Simulacion, bando: int) -> Vector2:
	var centro := Vector2(sim.mapa.ancho, sim.mapa.alto) / 2.0
	var base := Vector2(sim.mapa.puesto_jugador if bando == 0 else sim.mapa.puesto_enemigo)
	return centro + centro.direction_to(base) * (centro.length() + AFUERA)


func _sobre_el_mapa(sim: Simulacion, lugar: Vector2) -> bool:
	return Rect2(0, 0, sim.mapa.ancho, sim.mapa.alto).grow(AFUERA).has_point(lugar)


## Como un dron: desde arriba no hay muro que tape, solo el humo.
func _mirar(sim: Simulacion, actual: Aeronave) -> void:
	for unidad in sim.unidades:
		if unidad.bando == actual.bando:
			continue
		var lejos := unidad.posicion.distance_to(actual.posicion)
		if actual.datos.bombas == 0 and lejos <= actual.datos.vision \
				and not Combate.escondida(sim, unidad) \
				and not (sim.mapa.humos and sim.mapa.hay_humo(unidad.posicion, actual.posicion)):
			unidad.visto_hasta = maxi(unidad.visto_hasta, sim.tick + Combate.TICKS_RECUERDO)
		if lejos <= SE_NOTA:
			actual.visto_hasta = sim.tick + Combate.TICKS_RECUERDO
	if actual.datos.bombas == 0:
		for edificio in sim.edificios:
			if edificio.bando != actual.bando and edificio.vida > 0.0 \
					and edificio.fachada(actual.posicion).distance_to(actual.posicion) <= actual.datos.vision:
				edificio.descubierto = true


func _quemar(sim: Simulacion) -> void:
	# Donde se enciman dos fuegos no se quema el doble: cada quien cuenta una vez.
	var quemados: Dictionary[int, bool] = {}
	for fuego in fuegos:
		_danar_en(sim, fuego, fuego.quema * TICKS_ENTRE_QUEMADAS * Simulacion.DURACION_TICK, quemados)


## Como con las bombas y las minas, solo daña al rival. Las casas no son de nadie.
func _danar_en(sim: Simulacion, fuego: Dictionary, dano: float, ya: Dictionary[int, bool] = {}) -> void:
	for unidad in sim.unidades:
		if unidad.bando == fuego.bando or unidad.vida <= 0.0 or ya.has(unidad.id) \
				or unidad.posicion.distance_to(fuego.lugar) > fuego.radio:
			continue
		ya[unidad.id] = true
		var suyo := dano
		if unidad.datos.es_vehiculo:
			suyo *= A_VEHICULO
		elif unidad.dentro and not unidad.en_azotea:
			suyo *= EN_CASA
		elif sim.mapa.es_zanja(Vector2i(unidad.posicion.floor())):
			suyo *= sim.ingenieria.en_zanja(Vector2i(unidad.posicion.floor()), EN_ZANJA)
		unidad.vida -= suyo * unidad.refuerzo
		Cortinas.revisar(sim, unidad, unidad.posicion, suyo * unidad.refuerzo)
		unidad.supresion = minf(unidad.supresion + SUSTO, 1.0) if not unidad.datos.es_vehiculo else unidad.supresion
		unidad.bajo_fuego_en = sim.tick
		_apartar(sim, unidad, fuego)
	for pared: Construccion in sim.casas + sim.edificios:
		if ya.has(pared.id) or pared.vida <= 0.0 or (pared is Edificio and pared.bando == fuego.bando) \
				or pared.fachada(fuego.lugar).distance_to(fuego.lugar) > fuego.radio:
			continue
		ya[pared.id] = true
		sim.combate.danar_desde_el_aire(sim, pared, dano * A_CONSTRUCCION)
		if pared is Edificio:
			sim.fortines.herir(sim, pared, dano * pared.datos.de_explosion)


## Quien no tiene nada que hacer se quita del fuego y se queda afuera.
func _apartar(sim: Simulacion, unidad: Unidad, fuego: Dictionary) -> void:
	if unidad.tarea or unidad.mantener or unidad.dentro or unidad.se_mueve() or unidad.sujeta:
		return
	var salida: Vector2 = fuego.lugar.direction_to(unidad.posicion)
	if salida == Vector2.ZERO:
		salida = Vector2.RIGHT
	var peor := 0.0
	# De lado a la franja: hacia adelante seguiría en lo que arde.
	for lado: Vector2 in [salida, salida.orthogonal(), -salida.orthogonal(), -salida]:
		var punto: Vector2 = fuego.lugar + lado * (fuego.radio + HOLGURA)
		var libra := INF
		for otro in fuegos:
			libra = minf(libra, punto.distance_to(otro.lugar) - otro.radio)
		if libra > peor and sim.mapa.contiene(Vector2i(punto.floor())) and sim.mapa.es_transitable(Vector2i(punto.floor())):
			peor = libra
			salida = lado
	if peor > 0.0:
		unidad.ancla = fuego.lugar + salida * (fuego.radio + HOLGURA)
		sim.movimiento.ir_a(unidad, unidad.ancla)


func estado() -> Array:
	var datos: Array = [listo_en, fuegos, saltos]
	for actual in naves:
		datos.append_array([actual.id, actual.bando, actual.posicion, actual.destino, actual.rumbo, actual.vida, actual.soltadas,
			actual.hasta, actual.regresa, actual.objetivo, actual.listo_en, actual.disparos_restantes, actual.visto_hasta])
	return datos
