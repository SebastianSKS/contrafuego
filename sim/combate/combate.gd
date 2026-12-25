class_name Combate
extends RefCounted
## Quién ve a quién, a quién se le dispara y qué daño hace.
##
## Una sola regla de visión sirve para todo: nadie dispara a lo que no puede ver
## en línea recta desde donde está parado.

## Cada unidad mira a su alrededor cuatro veces por segundo, por turnos.
const TICKS_ENTRE_MIRADAS := 5
## Un enemigo que se esconde se sigue viendo este tiempo.
const TICKS_RECUERDO := Simulacion.TICKS_POR_SEGUNDO
const PUNTERIA_EN_MARCHA := 0.5
## Fracción de la precisión que se pierde al alcance máximo.
const PERDIDA_POR_DISTANCIA := 0.5
## Metros que se desvía, como mucho, un disparo fallado.
const DESVIO := 1.4

## Solo tiene valor durante avanzar(). Guardarla siempre crearía un ciclo de
## referencias y la memoria de la partida nunca se liberaría.
var _sim: Simulacion
var _azar := RandomNumberGenerator.new()
## Proyectiles en vuelo: {llega, objetivo, dano, acierta, desde, hasta}.
var _en_vuelo: Array[Dictionary] = []


func _init(semilla: int) -> void:
	_azar.seed = semilla


func estado() -> Array:
	return [_azar.state, _en_vuelo]


func avanzar(simulacion: Simulacion) -> void:
	_sim = simulacion
	_resolver_vuelos()
	for unidad in _sim.unidades:
		if (_sim.tick + unidad.id) % TICKS_ENTRE_MIRADAS == 0:
			_mirar(unidad)
			_decidir(unidad)
	for unidad in _sim.unidades:
		if unidad.objetivo and _sim.tick >= unidad.listo_en:
			_disparar(unidad)
	_sim.retirar_bajas()
	_sim = null


## Si puede acertarle desde donde está: a su alcance y sin nada en medio.
func _a_tiro(unidad: Unidad, blanco: Unidad) -> bool:
	return unidad.posicion.distance_to(blanco.posicion) <= unidad.datos.arma.alcance \
		and _sim.mapa.vista_libre(unidad.posicion, blanco.posicion)


## Descubre enemigos y elige a quién apuntar. "cerca" guarda distancia, enemigo
## y si ya se comprobó que lo ve; a quien no ve ni lo anota.
func _mirar(unidad: Unidad) -> void:
	var cerca: Array[Array] = []
	for otra in _sim.unidades:
		if otra.bando == unidad.bando:
			continue
		var distancia := unidad.posicion.distance_to(otra.posicion)
		if distancia > unidad.datos.vision:
			continue
		# Si un compañero lo acaba de ver, no hace falta comprobarlo otra vez.
		var descubierto := otra.visto_hasta >= _sim.tick + TICKS_RECUERDO / 2
		if descubierto:
			cerca.append([distancia, otra, false])
		elif _sim.mapa.vista_libre(unidad.posicion, otra.posicion):
			otra.visto_hasta = _sim.tick + TICKS_RECUERDO
			cerca.append([distancia, otra, true])
	unidad.objetivo = _elegir_blanco(unidad, cerca)


func _elegir_blanco(unidad: Unidad, cerca: Array[Array]) -> int:
	# Primero el que ordenaron, luego el que ya tenía y al final el más cercano.
	var ordenado := unidad.tarea.objetivo if unidad.tarea else 0
	for id: int in [ordenado, unidad.objetivo]:
		var blanco := _sim.unidad(id)
		if blanco and _a_tiro(unidad, blanco):
			return id
	cerca.sort_custom(func(a: Array, b: Array) -> bool:
		return a[1].id < b[1].id if a[0] == b[0] else a[0] < b[0])
	for candidato in cerca:
		if candidato[0] > unidad.datos.arma.alcance:
			break
		var blanco: Unidad = candidato[1]
		if candidato[2] or _a_tiro(unidad, blanco):
			return blanco.id
	return 0


## Si debe detenerse a disparar, seguir caminando o ir tras su objetivo.
func _decidir(unidad: Unidad) -> void:
	unidad.plantada = false
	if unidad.tarea == null:
		return
	match unidad.tarea.tipo:
		Orden.Tipo.AVANZAR:
			unidad.plantada = unidad.objetivo != 0
		Orden.Tipo.ATACAR:
			_perseguir(unidad)


func _perseguir(unidad: Unidad) -> void:
	var tarea := unidad.tarea
	var blanco := _sim.unidad(tarea.objetivo)
	if blanco == null:
		_sim.terminar_tarea(unidad)
	elif _sim.es_visible(blanco):
		tarea.destino = blanco.posicion
		tarea.buscando = false
		if unidad.objetivo == blanco.id:
			if unidad.se_mueve():
				_sim.movimiento.detener(unidad)
		elif not unidad.se_mueve() or unidad.ruta[-1].distance_to(blanco.posicion) > 3.0:
			# Solo recalcula cuando el objetivo se movió lo suficiente.
			_sim.acercar(unidad, blanco.posicion)
	elif not tarea.buscando:
		# Se escondió: va a donde lo vio por última vez.
		tarea.buscando = true
		_sim.acercar(unidad, tarea.destino)
	elif not unidad.se_mueve():
		_sim.terminar_tarea(unidad)


func _disparar(unidad: Unidad) -> void:
	var arma := unidad.datos.arma
	if unidad.camina() and not arma.dispara_en_marcha:
		return
	var blanco := _sim.unidad(unidad.objetivo)
	# Pudo morir o esconderse desde la última mirada.
	if blanco == null or blanco.vida <= 0.0 or not _a_tiro(unidad, blanco):
		unidad.objetivo = 0
		return
	if unidad.disparos_restantes <= 0:
		unidad.disparos_restantes = arma.disparos_por_rafaga
	unidad.disparos_restantes -= 1
	var espera := arma.intervalo if unidad.disparos_restantes > 0 else arma.pausa
	unidad.listo_en = _sim.tick + maxi(roundi(espera * Simulacion.TICKS_POR_SEGUNDO), 1)
	var distancia := unidad.posicion.distance_to(blanco.posicion)
	var acierta := _azar.randf() < probabilidad(unidad, distancia)
	var hasta := blanco.posicion
	if not acierta:
		hasta += Vector2.from_angle(_azar.randf() * TAU) * _azar.randf_range(0.4, DESVIO)
	var impacto := {objetivo = blanco.id, dano = arma.dano, acierta = acierta, hasta = hasta,
		proyectil = arma.velocidad_proyectil > 0.0}
	_sim.anotar({tipo = Simulacion.Evento.DISPARO, id = unidad.id, desde = unidad.posicion,
		hasta = hasta, blanco = blanco.id, velocidad = arma.velocidad_proyectil})
	if arma.velocidad_proyectil > 0.0:
		impacto.llega = _sim.tick + ceili(
			distancia / arma.velocidad_proyectil * Simulacion.TICKS_POR_SEGUNDO)
		_en_vuelo.append(impacto)
	else:
		_impactar(impacto)


## Probabilidad de acertar a esa distancia, tal como está la unidad ahora.
func probabilidad(unidad: Unidad, distancia: float) -> float:
	var arma := unidad.datos.arma
	var resultado := arma.precision * (1.0 - PERDIDA_POR_DISTANCIA * distancia / arma.alcance)
	return resultado * PUNTERIA_EN_MARCHA if unidad.camina() else resultado


func _resolver_vuelos() -> void:
	var siguen: Array[Dictionary] = []
	for impacto in _en_vuelo:
		if impacto.llega <= _sim.tick:
			_impactar(impacto)
		else:
			siguen.append(impacto)
	_en_vuelo = siguen


func _impactar(impacto: Dictionary) -> void:
	_sim.anotar({tipo = Simulacion.Evento.IMPACTO, lugar = impacto.hasta,
		acierta = impacto.acierta, proyectil = impacto.proyectil})
	var blanco := _sim.unidad(impacto.objetivo)
	if impacto.acierta and blanco:
		blanco.vida -= impacto.dano
