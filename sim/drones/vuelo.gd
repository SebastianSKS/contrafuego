class_name Vuelo
extends RefCounted
## Drones: despegan, vigilan, se estrellan contra alguien o regresan
## (DISENO.md, "Operador de dron"). A quién le tiran lo decide Combate.

const TICKS_ENTRE_MIRADAS := 5
## Metros a los que se nota un dron enemigo, desde donde sea.
const SE_NOTA := 42.0
const LLEGO := 0.5
## Metros de más que puede alejarse el operador antes de que el dron regrese.
const HOLGURA := 6.0
const SUPRESION := 0.5
## Lo que aguanta un dron al ataque dentro de la interferencia antes de caer, y los metros
## que alcanza a entrar en ese tiempo. Lo que quede más adentro está a salvo.
const TICKS_SIN_SENAL := 7
const ENTRA := 6.0
## Metros entre un vistazo y otro al revisar un trayecto.
const PASO := 1.0


## Si puede mandar un dron ahora: lo tiene listo o ya vuela y no va de regreso.
static func disponible(sim: Simulacion, unidad: Unidad) -> bool:
	if unidad == null or unidad.datos.dron == null:
		return false
	var volando := sim.dron(unidad.dron)
	return not volando.regresa if volando else sim.tick >= unidad.dron_listo_en


## Manda el dron más próximo a ese punto o contra ese enemigo. El operador que no
## llegue tan lejos lo lleva hasta donde pueda; a un enemigo fuera de su alcance, no va.
func mandar(sim: Simulacion, operadores: Array[Unidad], destino: Vector2, contra: int) -> void:
	if contra:
		var blanco := sim.unidad(contra)
		if blanco == null or not sim.es_visible(blanco):
			return
		destino = blanco.posicion
	var elegido: Unidad = null
	var cerca := INF
	for unidad in operadores:
		if not disponible(sim, unidad) or (contra and (sim.unidad(contra).bando == unidad.bando
				or unidad.posicion.distance_to(destino) > unidad.datos.dron.alcance)):
			continue
		var volando := sim.dron(unidad.dron)
		var lejos := (volando.posicion if volando else unidad.posicion).distance_to(destino)
		if lejos < cerca:
			cerca = lejos
			elegido = unidad
	if elegido == null:
		return
	var dron := sim.dron(elegido.dron)
	if dron == null:
		dron = _despegar(sim, elegido)
	dron.objetivo = contra
	dron.destino = elegido.posicion.move_toward(destino, elegido.datos.dron.alcance)


## Los edificios y vehículos que cortan la señal de los drones de ese bando.
static func emisores(sim: Simulacion, bando: int, solo_conocidos := false) -> Array:
	var salen := []
	for edificio in sim.edificios:
		if edificio.bando != bando and edificio.interferencia() > 0.0 and edificio.vida > 0.0 and edificio.terminado() \
				and (edificio.descubierto or not solo_conocidos):
			salen.append(edificio)
	for unidad in sim.unidades:
		if unidad.bando != bando and unidad.datos.interferencia > 0.0 and unidad.vida > 0.0 \
				and (not solo_conocidos or sim.es_visible(unidad)):
			salen.append(unidad)
	return salen


static func sin_senal(cortan: Array, lugar: Vector2) -> bool:
	for emisor: Variant in cortan:
		var desde: Vector2 = emisor.fachada(lugar) if emisor is Edificio else emisor.posicion
		if desde.distance_to(lugar) <= (emisor.interferencia() if emisor is Edificio else emisor.datos.interferencia):
			return true
	return false


## Si un dron lanzado en línea recta llega antes de que se le corte la señal.
static func llega(cortan: Array, desde: Vector2, hasta: Vector2) -> bool:
	var dentro := 0.0
	var antes := false
	var lugar := desde
	while lugar != hasta:
		var sigue := lugar.move_toward(hasta, PASO)
		var tapado := sin_senal(cortan, sigue)
		dentro = dentro + lugar.distance_to(sigue) if tapado and antes else 0.0
		antes = tapado
		if dentro >= ENTRA:
			return false
		lugar = sigue
	return true


func avanzar(sim: Simulacion) -> void:
	if sim.drones.is_empty():
		return
	var siguen: Array[Dron] = []
	for dron in sim.drones:
		dron.posicion_anterior = dron.posicion
		var operador := sim.unidad(dron.operador)
		if operador and operador.vida <= 0.0:
			operador = null
		if dron.vida <= 0.0 or operador == null:
			sim.anotar({tipo = Simulacion.Evento.DRON_CAE, id = dron.id, lugar = dron.posicion, bando = dron.bando})
			_perder(sim, dron, operador, dron.datos.reposicion)
		elif _se_corta(sim, dron):
			sim.anotar({tipo = Simulacion.Evento.DRON_CAE, id = dron.id, lugar = dron.posicion, bando = dron.bando,
				interferencia = true})
			_perder(sim, dron, operador, dron.datos.reposicion)
		elif _volar(sim, dron, operador):
			siguen.append(dron)
			if (sim.tick + dron.id) % TICKS_ENTRE_MIRADAS == 0:
				_mirar(sim, dron)
	sim.drones = siguen


func _despegar(sim: Simulacion, operador: Unidad) -> Dron:
	var dron := Dron.new()
	dron.id = sim.nuevo_id()
	dron.bando = operador.bando
	dron.datos = operador.datos.dron
	dron.operador = operador.id
	dron.vida = dron.datos.vida
	dron.posicion = operador.posicion
	dron.posicion_anterior = dron.posicion
	dron.bateria = roundi(dron.datos.bateria * Simulacion.TICKS_POR_SEGUNDO)
	operador.dron = dron.id
	operador.objetivo = 0
	sim.drones.append(dron)
	return dron


## Dentro de la interferencia, el que vigila regresa solo y el que ataca cae. Devuelve si cayó.
func _se_corta(sim: Simulacion, dron: Dron) -> bool:
	if dron.regresa:
		return false
	if not sin_senal(emisores(sim, dron.bando), dron.posicion):
		dron.cortado = 0
		return false
	dron.cortado += 1
	if dron.objetivo:
		return dron.cortado >= TICKS_SIN_SENAL
	dron.regresa = true
	sim.anotar({tipo = Simulacion.Evento.DRON_SIN_SENAL, id = dron.id, lugar = dron.posicion, bando = dron.bando})
	return false


## Devuelve si sigue en el aire.
func _volar(sim: Simulacion, dron: Dron, operador: Unidad) -> bool:
	dron.bateria -= 1
	var blanco := sim.unidad(dron.objetivo) if dron.objetivo else null
	if blanco and sim.es_visible(blanco):
		dron.destino = blanco.posicion
	elif dron.objetivo and (blanco == null or dron.posicion.distance_to(dron.destino) <= LLEGO):
		# Murió, o ya no estaba donde se le vio por última vez: se queda vigilando.
		blanco = null
		dron.objetivo = 0
	if (dron.bateria <= 0 and blanco == null) \
			or dron.posicion.distance_to(operador.posicion) > dron.datos.alcance + HOLGURA:
		dron.regresa = true
		dron.objetivo = 0
		blanco = null
	var meta := operador.posicion if dron.regresa else dron.destino
	var rapidez := dron.datos.velocidad_ataque if blanco else dron.datos.velocidad
	dron.posicion = dron.posicion.move_toward(meta, rapidez * Simulacion.DURACION_TICK)
	if dron.posicion.distance_to(meta) > LLEGO:
		return true
	if blanco:
		if not sim.es_visible(blanco):
			return true
		if blanco.dentro == 0 and sim.ingenieria.atrapar(sim, blanco.bando, dron.posicion):
			# Se enredó en la red: ni estalla ni regresa.
			sim.anotar({tipo = Simulacion.Evento.DRON_CAE, id = dron.id, lugar = dron.posicion, bando = dron.bando})
		else:
			_estallar(sim, dron, operador)
		_perder(sim, dron, operador, dron.datos.reposicion)
		return false
	if dron.regresa:
		_perder(sim, dron, operador, dron.datos.recarga)
		return false
	return true


func _perder(sim: Simulacion, _dron: Dron, operador: Unidad, espera: float) -> void:
	if operador:
		operador.dron = 0
		operador.dron_listo_en = sim.tick + roundi(espera * Simulacion.TICKS_POR_SEGUNDO)


## Desde arriba no hay muro ni escondite que valga. El humo sí tapa.
func _mirar(sim: Simulacion, dron: Dron) -> void:
	for unidad in sim.unidades:
		if unidad.bando == dron.bando:
			continue
		var lejos := unidad.posicion.distance_to(dron.posicion)
		if lejos <= dron.datos.vision and not (sim.mapa.humos and sim.mapa.hay_humo(unidad.posicion, dron.posicion)):
			unidad.visto_hasta = maxi(unidad.visto_hasta, sim.tick + Combate.TICKS_RECUERDO)
		if lejos <= SE_NOTA:
			dron.visto_hasta = sim.tick + Combate.TICKS_RECUERDO
	for edificio in sim.edificios:
		if edificio.bando != dron.bando and edificio.vida > 0.0 \
				and edificio.fachada(dron.posicion).distance_to(dron.posicion) <= dron.datos.vision:
			edificio.descubierto = true


func _estallar(sim: Simulacion, dron: Dron, operador: Unidad) -> void:
	sim.anotar({tipo = Simulacion.Evento.DRON_ESTALLA, id = dron.id, lugar = dron.posicion, bando = dron.bando})
	sim.ingenieria.golpear(sim, dron.posicion, dron.datos.dano)
	for unidad in sim.unidades:
		var lejos := unidad.posicion.distance_to(dron.posicion)
		if unidad.bando == dron.bando or unidad.vida <= 0.0 or lejos > dron.datos.radio:
			continue
		var dano := dron.datos.dano
		if unidad.id != dron.objetivo:
			dano *= 1.0 - 0.5 * lejos / dron.datos.radio
		if unidad.datos.es_vehiculo:
			dano *= dron.datos.contra_vehiculos
		if unidad.dentro:
			dano *= Guarnicion.BAJO_TECHO
		elif not unidad.datos.es_vehiculo and sim.mapa.es_zanja(Vector2i(unidad.posicion.floor())):
			dano *= sim.ingenieria.en_zanja(Vector2i(unidad.posicion.floor()))
		dano *= unidad.refuerzo
		Escalafon.premiar_dano(sim, operador, unidad, dano)
		unidad.vida -= dano
		Cortinas.revisar(sim, unidad, unidad.posicion, dano)
		unidad.sin_remedio = unidad.vida <= 0.0
		unidad.supresion = minf(unidad.supresion + SUPRESION, 1.0)
		unidad.bajo_fuego_en = sim.tick
