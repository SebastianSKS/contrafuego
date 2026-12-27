class_name Ingenieria
extends RefCounted
## Ingenieros y defensas (DISENO.md, "Ingeniero y defensas").
##
## Se paga al empezar a trabajar y no al ordenar. Una obra a medias no sirve de
## nada, pero se queda ahí: cualquier ingeniero propio la termina. Las minas solo
## estallan con el rival.

## Defensas por bando. Mantiene el juego fluido.
const MAXIMO := 30
## Metros hasta la obra a los que ya se trabaja.
const ALCANCE := 1.3
## Metros a los que un ingeniero sin órdenes va a trabajar.
const RADIO := 12.0
## Si ve a un enemigo más cerca que esto, no va por su cuenta.
const PELIGRO := 32.0
## Metros a los que un ingeniero descubre minas.
const DETECCION := 10.0
const TICKS_AL_RETIRAR := 4 * Simulacion.TICKS_POR_SEGUNDO
const TICKS_ENTRE_BUSQUEDAS := 10
## Vida por segundo que devuelve a los vehículos y a cuántos metros.
const REPARACION := 6.0
const RADIO_REPARACION := 5.0
## Metros alrededor de una explosión donde también sufren las defensas.
const RADIO_DE_GOLPE := 1.2
## Parte del daño de una explosión que recibe quien está en una trinchera.
const EN_ZANJA := 0.5
## Vida por segundo que recupera un puente. Repararlo solo cuesta tiempo.
const REPARACION_PUENTE := 40.0

## Qué defensa hay en cada celda.
var _de_celda: Dictionary[Vector2i, Defensa] = {}


static func es_ingeniero(datos: DatosUnidad) -> bool:
	return not datos.defensas.is_empty()


## Las celdas que ocuparía con el centro en ese punto.
static func zona_de(datos: DatosDefensa, vertical: bool, centro: Vector2) -> Rect2i:
	var tamano := Vector2i(1, datos.largo) if vertical else Vector2i(datos.largo, 1)
	return Rect2i(Vector2i((centro - Vector2(tamano) / 2.0).round()), tamano)


func en_celda(celda: Vector2i) -> Defensa:
	return _de_celda.get(celda)


## Lo que impide a ese bando poner esa defensa ahí ahora, o NINGUNO.
func impedimento(sim: Simulacion, datos: DatosDefensa, bando: int, zona: Rect2i) -> Simulacion.Impedimento:
	if not sim.mapa.esta_despejado(zona):
		return Simulacion.Impedimento.OCUPADO
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			var otra := en_celda(Vector2i(x, y))
			# De unas minas que no ha visto no se le dice nada.
			if otra and otra.la_conoce(bando):
				return Simulacion.Impedimento.OCUPADO
	if sim.defensas.reduce(func(suma: int, d: Defensa) -> int: return suma + int(d.bando == bando), 0) >= MAXIMO:
		return Simulacion.Impedimento.MUCHAS_DEFENSAS
	if sim.economia.suministros[bando] < datos.costo:
		return Simulacion.Impedimento.SIN_SUMINISTROS
	return Simulacion.Impedimento.NINGUNO


func avanzar(sim: Simulacion) -> void:
	for unidad in sim.unidades:
		if es_ingeniero(unidad.datos) and unidad.vida > 0.0:
			_atender(sim, unidad)
	if sim.defensas.is_empty():
		return
	for defensa in sim.defensas:
		if not defensa.descubierta and (sim.tick + defensa.id) % TICKS_ENTRE_BUSQUEDAS == 0:
			defensa.descubierta = _la_descubren(sim, defensa)
	for unidad in sim.unidades:
		_pisar(sim, unidad)


## Pone una defensa en obra. Quien llame ya comprobó que cabe.
func empezar(sim: Simulacion, datos: DatosDefensa, bando: int, zona: Rect2i, autor := 0) -> Defensa:
	# Solo puede haber minas del rival que nadie había visto.
	quitar_en(sim, zona)
	var nueva := Defensa.new()
	nueva.id = sim.nuevo_id()
	nueva.bando = bando
	nueva.datos = datos
	nueva.zona = zona
	nueva.vida = datos.vida
	nueva.autor = autor
	if datos.es_mina():
		# Una sí y una no: quien pase por ahí quizá tenga suerte.
		for i in range(0, datos.largo, 2):
			nueva.cargas.append(zona.position + (Vector2i(0, i) if zona.size.y > zona.size.x else Vector2i(i, 0)))
	sim.defensas.append(nueva)
	_marcar(nueva, nueva)
	return nueva


func terminar(sim: Simulacion, defensa: Defensa) -> void:
	defensa.trabajo = defensa.datos.duracion * Simulacion.TICKS_POR_SEGUNDO
	_asentar(sim, defensa.zona, defensa.datos)
	sim.anotar({tipo = Simulacion.Evento.DEFENSA_LISTA, id = defensa.id, bando = defensa.bando})


func quitar(sim: Simulacion, defensa: Defensa) -> void:
	sim.defensas.erase(defensa)
	_marcar(defensa, null)
	if defensa.terminada():
		_asentar(sim, defensa.zona, null)


func quitar_en(sim: Simulacion, zona: Rect2i) -> void:
	for defensa: Defensa in sim.defensas.filter(func(d: Defensa) -> bool: return d.zona.intersects(zona)):
		quitar(sim, defensa)


## Una explosión en ese lugar también daña costales y alambre.
func golpear(sim: Simulacion, lugar: Vector2, dano: float, radio := RADIO_DE_GOLPE) -> void:
	for defensa: Defensa in sim.defensas.duplicate():
		if defensa.datos.vida > 0.0 and defensa.distancia(lugar) <= radio:
			defensa.vida -= dano
			if defensa.vida <= 0.0:
				_deshacer(sim, defensa)


## Vuelve a poner en el terreno las defensas de una partida guardada.
func restaurar(sim: Simulacion) -> void:
	for defensa in sim.defensas:
		_marcar(defensa, defensa)
		if defensa.terminada():
			_asentar(sim, defensa.zona, defensa.datos)


## Lo que hace un ingeniero en este tick.
func _atender(sim: Simulacion, unidad: Unidad) -> void:
	if unidad.tarea:
		match unidad.tarea.tipo:
			Orden.Tipo.FORTIFICAR:
				_fortificar(sim, unidad)
			Orden.Tipo.RETIRAR:
				_cumplir_retiro(sim, unidad)
			Orden.Tipo.REPARAR:
				_reparar_puente(sim, unidad)
			Orden.Tipo.FORTIFICAR_CASA:
				_fortificar_casa(sim, unidad)
		return
	if unidad.labora == 0:
		if (sim.tick + unidad.id) % TICKS_ENTRE_BUSQUEDAS == 0:
			_buscar_trabajo(sim, unidad)
		if unidad.labora == 0 and unidad.objetivo == 0 and not unidad.camina() \
				and sim.tick % Simulacion.TICKS_POR_SEGUNDO == 0:
			_reparar(sim, unidad)
		return
	var defensa := sim.defensa(unidad.labora)
	if defensa == null or not _tiene_trabajo(defensa, unidad.bando):
		_volver(sim, unidad)
	elif not _llega(sim, unidad, defensa.zona):
		if not unidad.se_mueve():
			_volver(sim, unidad)
	elif defensa.bando == unidad.bando:
		_construir(sim, unidad, defensa)
	else:
		_desmontar(sim, unidad, defensa)


func _fortificar(sim: Simulacion, unidad: Unidad) -> void:
	var tarea := unidad.tarea
	var datos := unidad.datos.defensas[tarea.objetivo / 2]
	var zona := zona_de(datos, tarea.objetivo % 2 == 1, tarea.destino)
	var defensa := en_celda(zona.position)
	if defensa and (defensa.bando != unidad.bando or defensa.zona != zona or defensa.datos != datos):
		defensa = null
	if defensa and defensa.terminada():
		_cumplida(sim, unidad)
		return
	if not _llega(sim, unidad, zona):
		if not unidad.se_mueve():
			_renunciar(sim, unidad, Simulacion.Impedimento.SIN_CAMINO)
		return
	if defensa == null:
		var motivo := impedimento(sim, datos, unidad.bando, zona)
		if motivo != Simulacion.Impedimento.NINGUNO:
			_renunciar(sim, unidad, motivo)
			return
		sim.economia.mover(unidad.bando, "defensas", -datos.costo)
		defensa = empezar(sim, datos, unidad.bando, zona, unidad.id)
	_construir(sim, unidad, defensa)


func _cumplir_retiro(sim: Simulacion, unidad: Unidad) -> void:
	var defensa := sim.defensa(unidad.tarea.objetivo)
	if defensa == null or not defensa.la_conoce(unidad.bando):
		_cumplida(sim, unidad)
	elif _llega(sim, unidad, defensa.zona):
		_desmontar(sim, unidad, defensa)
	elif not unidad.se_mueve():
		_renunciar(sim, unidad, Simulacion.Impedimento.SIN_CAMINO)


func _reparar_puente(sim: Simulacion, unidad: Unidad) -> void:
	var puente := sim.puente(unidad.tarea.objetivo)
	if puente.vida >= puente.vida_maxima():
		_cumplida(sim, unidad)
		return
	var orilla := puente.fachada(unidad.posicion)
	if unidad.posicion.distance_to(orilla) > ALCANCE:
		if not unidad.se_mueve():
			_renunciar(sim, unidad, Simulacion.Impedimento.SIN_CAMINO)
		return
	if unidad.se_mueve():
		sim.movimiento.detener(unidad)
	unidad.labora = puente.id
	puente.reparado_en = sim.tick
	if unidad.posicion.distance_to(puente.centro()) > 0.1:
		unidad.mirando = unidad.posicion.direction_to(puente.centro())
	puente.vida = minf(puente.vida + REPARACION_PUENTE * Simulacion.DURACION_TICK * Escalafon.rapidez_al_atender(unidad),
		puente.vida_maxima())
	if puente.caido and puente.vida >= puente.vida_maxima() * Puente.PARTE_EN_PIE:
		sim.destrozos.levantar_puente(sim, puente)
		Escalafon.premiar(sim, unidad, Escalafon.POR_DEFENSA)
		sim.anotar({tipo = Simulacion.Evento.PUENTE_LISTO, id = puente.id, bando = unidad.bando})


## Se paga al empezar. Una obra a medias se queda como está y cualquiera la termina.
func _fortificar_casa(sim: Simulacion, unidad: Unidad) -> void:
	var casa := sim.casa(unidad.tarea.objetivo)
	if casa.vida <= 0.0 or casa.fortificada():
		_cumplida(sim, unidad)
		return
	if unidad.posicion.distance_to(casa.fachada(unidad.posicion)) > ALCANCE:
		if not unidad.se_mueve():
			_renunciar(sim, unidad, Simulacion.Impedimento.SIN_CAMINO)
		return
	if unidad.se_mueve():
		sim.movimiento.detener(unidad)
	if casa.obra == 0.0:
		if sim.economia.suministros[unidad.bando] < Casa.COSTO_OBRA:
			_renunciar(sim, unidad, Simulacion.Impedimento.SIN_SUMINISTROS)
			return
		sim.economia.mover(unidad.bando, "defensas", -Casa.COSTO_OBRA)
	unidad.labora = casa.id
	unidad.mirando = unidad.posicion.direction_to(casa.centro())
	casa.obra = minf(casa.obra + Escalafon.rapidez_al_atender(unidad), Casa.TICKS_OBRA)
	if casa.fortificada():
		Escalafon.premiar(sim, unidad, Escalafon.POR_DEFENSA)


## Si ya puede trabajar ahí. Si no, camina hacia allá.
func _llega(sim: Simulacion, unidad: Unidad, zona: Rect2i) -> bool:
	var cerca := unidad.posicion.clamp(Vector2(zona.position), Vector2(zona.end))
	if unidad.posicion.distance_to(cerca) <= ALCANCE and sim.mapa.vista_libre(unidad.posicion,
			unidad.posicion.clamp(Vector2(zona.position) + Vector2(0.1, 0.1), Vector2(zona.end) - Vector2(0.1, 0.1))):
		if unidad.se_mueve():
			sim.movimiento.detener(unidad)
		return true
	if not unidad.se_mueve() and not unidad.mantener:
		sim.movimiento.ir_a(unidad, Vector2(zona.position + zona.size / 2) + Vector2(0.5, 0.5))
	return false


func _construir(sim: Simulacion, unidad: Unidad, defensa: Defensa) -> void:
	_encarar(unidad, defensa)
	defensa.trabajo += Escalafon.rapidez_al_atender(unidad)
	if defensa.terminada():
		terminar(sim, defensa)
		Escalafon.premiar(sim, unidad, Escalafon.POR_DEFENSA)


func _desmontar(sim: Simulacion, unidad: Unidad, defensa: Defensa) -> void:
	_encarar(unidad, defensa)
	defensa.retiro += Escalafon.rapidez_al_atender(unidad)
	if defensa.retiro >= TICKS_AL_RETIRAR:
		quitar(sim, defensa)
		if defensa.bando != unidad.bando:
			Escalafon.premiar(sim, unidad, Escalafon.POR_DEFENSA)


func _encarar(unidad: Unidad, defensa: Defensa) -> void:
	unidad.labora = defensa.id
	if unidad.posicion.distance_to(defensa.centro()) > 0.1:
		unidad.mirando = unidad.posicion.direction_to(defensa.centro())


func _cumplida(sim: Simulacion, unidad: Unidad) -> void:
	unidad.labora = 0
	sim.movimiento.detener(unidad)
	unidad.tarea.destino = unidad.posicion
	sim.terminar_tarea(unidad)


func _renunciar(sim: Simulacion, unidad: Unidad, motivo: Simulacion.Impedimento) -> void:
	sim.anotar({tipo = Simulacion.Evento.DEFENSA_IMPEDIDA, bando = unidad.bando, motivo = motivo})
	_cumplida(sim, unidad)


## Terminó lo que hacía por su cuenta: regresa a donde estaba.
func _volver(sim: Simulacion, unidad: Unidad) -> void:
	unidad.labora = 0
	if unidad.posicion.distance_to(unidad.ancla) > 1.0 and not unidad.mantener:
		sim.movimiento.ir_a(unidad, unidad.ancla)


## Terminar una obra propia o quitar minas del rival que ya se descubrieron.
static func _tiene_trabajo(defensa: Defensa, bando: int) -> bool:
	return not defensa.terminada() if defensa.bando == bando \
		else defensa.descubierta and defensa.datos.es_mina()


func _buscar_trabajo(sim: Simulacion, unidad: Unidad) -> void:
	if sim.defensas.is_empty() or unidad.objetivo != 0 or unidad.camina() or unidad.dentro:
		return
	var mejor: Defensa = null
	var cerca := ALCANCE if unidad.mantener else RADIO
	for defensa in sim.defensas:
		var lejos := defensa.distancia(unidad.ancla)
		if lejos <= cerca and _tiene_trabajo(defensa, unidad.bando):
			mejor = defensa
			cerca = lejos
	if mejor and not sim.unidades.any(func(u: Unidad) -> bool: return u.bando != unidad.bando \
			and sim.es_visible(u) and u.posicion.distance_to(unidad.posicion) < PELIGRO):
		unidad.labora = mejor.id


## Al vehículo más dañado que tenga al lado.
func _reparar(sim: Simulacion, unidad: Unidad) -> void:
	var peor: Unidad = null
	for vehiculo in sim.unidades:
		if vehiculo.bando == unidad.bando and vehiculo.datos.es_vehiculo and vehiculo.vida > 0.0 \
				and vehiculo.vida < vehiculo.datos.vida \
				and vehiculo.posicion.distance_to(unidad.posicion) <= RADIO_REPARACION \
				and (peor == null or vehiculo.vida / vehiculo.datos.vida < peor.vida / peor.datos.vida):
			peor = vehiculo
	if peor:
		peor.vida = minf(peor.vida + REPARACION * Escalafon.rapidez_al_atender(unidad), peor.datos.vida)
		unidad.repara_hasta = sim.tick + Simulacion.TICKS_POR_SEGUNDO
		unidad.mirando = unidad.posicion.direction_to(peor.posicion)


## Las minas solo las nota un ingeniero que esté cerca. Lo demás, cualquiera que lo vea.
func _la_descubren(sim: Simulacion, defensa: Defensa) -> bool:
	var centro := defensa.centro()
	for unidad in sim.unidades:
		if unidad.bando == defensa.bando:
			continue
		if defensa.datos.es_mina():
			if es_ingeniero(unidad.datos) and defensa.distancia(unidad.posicion) <= DETECCION:
				return true
		elif unidad.posicion.distance_to(centro) <= unidad.vision() \
				and sim.mapa.vista_libre(unidad.posicion, centro):
			return true
	return false


func _pisar(sim: Simulacion, unidad: Unidad) -> void:
	if unidad.dentro:
		return
	var celda := Vector2i(unidad.posicion.floor())
	if not unidad.datos.es_vehiculo:
		_tocar(sim, unidad, celda)
		return
	for y in range(-1, 2):
		for x in range(-1, 2):
			_tocar(sim, unidad, celda + Vector2i(x, y))


func _tocar(sim: Simulacion, unidad: Unidad, celda: Vector2i) -> void:
	var defensa: Defensa = _de_celda.get(celda)
	if defensa == null or defensa.bando == unidad.bando or unidad.vida <= 0.0:
		return
	if defensa.datos.es_mina():
		if defensa.terminada() and defensa.cargas.has(celda):
			_estallar(sim, defensa, celda)
	elif defensa.datos.aplastable and unidad.datos.blindado:
		_deshacer(sim, defensa)


func _estallar(sim: Simulacion, defensa: Defensa, celda: Vector2i) -> void:
	var lugar := Vector2(celda) + Vector2(0.5, 0.5)
	defensa.cargas.erase(celda)
	defensa.descubierta = true
	sim.anotar({tipo = Simulacion.Evento.MINA, lugar = lugar, bando = defensa.bando})
	var autor := sim.unidad(defensa.autor)
	for unidad in sim.unidades:
		var lejos := unidad.posicion.distance_to(lugar)
		var alcance := defensa.datos.radio + (unidad.datos.radio if unidad.datos.es_vehiculo else 0.0)
		if unidad.bando == defensa.bando or unidad.vida <= 0.0 or lejos > alcance:
			continue
		var dano := defensa.datos.dano_a_blindado if unidad.datos.blindado \
			else defensa.datos.dano * (1.0 - 0.5 * lejos / alcance)
		if autor:
			Escalafon.premiar_dano(sim, autor, unidad, dano)
		unidad.vida -= dano
		unidad.sin_remedio = unidad.vida <= 0.0
		unidad.supresion = 1.0
		unidad.bajo_fuego_en = sim.tick
	if defensa.cargas.is_empty():
		quitar(sim, defensa)


func _deshacer(sim: Simulacion, defensa: Defensa) -> void:
	quitar(sim, defensa)
	sim.anotar({tipo = Simulacion.Evento.DEFENSA_CAE, id = defensa.id, bando = defensa.bando,
		lugar = defensa.centro(), a_la_vista = defensa.la_conoce(0)})


func _marcar(defensa: Defensa, valor: Defensa) -> void:
	for celda in defensa.celdas():
		if valor:
			_de_celda[celda] = valor
		else:
			_de_celda.erase(celda)


## Cambia el terreno. Con null lo deja como estaba.
func _asentar(sim: Simulacion, zona: Rect2i, datos: DatosDefensa) -> void:
	sim.mapa.fortificar(zona, datos)
	sim.rutas.pesar(zona)
	sim.ia_soldado.olvidar_sitios()
	sim.iniciativa.olvidar_sitios()
