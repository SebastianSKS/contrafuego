class_name Ingenieria
extends RefCounted
## Ingenieros y defensas (DISENO.md, "Ingeniero y defensas").
##
## Se paga al empezar a trabajar y no al ordenar. Una obra a medias no sirve de
## nada, pero se queda ahí: cualquier ingeniero propio la termina. Las minas solo
## estallan con el rival.

## Defensas por bando, y aparte tramos de trinchera. Mantiene el juego fluido.
const MAXIMO := 30
const ZANJAS := 60
## Pozos de tirador por bando. Al pasarse, se tapa el más viejo que esté vacío.
const POZOS := 40
const POZO: DatosDefensa = preload("res://datos/defensas/pozo.tres")
## Cavar con el enemigo a la vista va más lento: también le tira.
const CAVAR_PELEANDO := 0.4
## Metros a los que se busca suelo libre para un pozo.
const CERCA_DEL_POZO := 3
## Tramos que caben en un solo trazo.
const TRAZO := 12
## Metros a los lados de una red que también cubre.
const VUELO_DE_RED := 1.0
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
## Metros desde donde se manda hasta la trinchera en la que se acomodan, y cuánto la siguen.
const JUNTO_A_ZANJA := 3.0
const LARGO_DE_ZANJA := 20
## Vida por segundo que recupera un puente. Repararlo solo cuesta tiempo.
const REPARACION_PUENTE := 40.0
## Lo mismo en un edificio propio, y cuánto apura la obra cada ingeniero que ayuda.
const REPARACION_EDIFICIO := 15.0
const AYUDA_EN_OBRA := 0.35

## Cuántas veces cambió algo: la vista solo vuelve a dibujar entonces.
var cambios := 0
## Qué defensa hay en cada celda, y cuál por encima. Donde se cruzan dos trincheras, la primera.
var _de_celda: Dictionary[Vector2i, Defensa] = {}
var _techos: Dictionary[Vector2i, Defensa] = {}


static func es_ingeniero(datos: DatosUnidad) -> bool:
	return not datos.defensas.is_empty()


## Las celdas que ocuparía con el centro en ese punto.
static func zona_de(datos: DatosDefensa, vertical: bool, centro: Vector2) -> Rect2i:
	var tamano := Vector2i(1, datos.largo) if vertical else Vector2i(datos.largo, 1)
	return Rect2i(Vector2i((centro - Vector2(tamano) / 2.0).round()), tamano)


## Los tramos que siguen la línea entre dos puntos, uno tras otro y sin dejar huecos.
## Como van a lo largo de X o de Y, una línea en diagonal sale escalonada.
static func trazo(datos: DatosDefensa, desde: Vector2, hasta: Vector2) -> Array[Rect2i]:
	var tramos: Array[Rect2i] = []
	var celda := Vector2i(desde.floor())
	var meta := Vector2i(hasta.floor())
	var fin := celda
	while tramos.size() < TRAZO:
		var mejor := Vector2i.ZERO
		var lejos := INF
		var falta := meta - fin
		for paso: Vector2i in [Vector2i(signi(falta.x), 0), Vector2i(0, signi(falta.y))]:
			var queda := absi((falta * paso).x + (falta * paso).y)
			if paso == Vector2i.ZERO or queda * 2 <= datos.largo:
				continue
			var punta := Vector2(fin + paso * datos.largo) + Vector2(0.5, 0.5)
			# Que no se separe de la línea y, a la par, por el lado al que más le falta.
			var separa := Geometry2D.get_closest_point_to_segment(punta, desde, hasta).distance_to(punta) - queda * 0.001
			if separa < lejos:
				lejos = separa
				mejor = paso
		if mejor == Vector2i.ZERO:
			break
		var primera := fin + mejor if not tramos.is_empty() else celda
		fin = primera + mejor * (datos.largo - 1)
		tramos.append(Rect2i(primera, Vector2i.ONE).merge(Rect2i(fin, Vector2i.ONE)))
	return tramos


func en_celda(celda: Vector2i) -> Defensa:
	return _de_celda.get(celda)


func techo_en(celda: Vector2i) -> Defensa:
	return _techos.get(celda)


## La que ocuparía el mismo lugar que una de ese tipo.
func _rival_de_lugar(datos: DatosDefensa, celda: Vector2i) -> Defensa:
	return techo_en(celda) if datos.techo else en_celda(celda)


## Las que cuentan para el mismo máximo que una de ese tipo.
static func cuantas(sim: Simulacion, bando: int, como: DatosDefensa) -> int:
	return sim.defensas.reduce(func(suma: int, d: Defensa) -> int:
		return suma + int(d.bando == bando and d.datos != POZO and d.datos.zanja == como.zanja), 0)


static func maximo(como: DatosDefensa) -> int:
	return ZANJAS if como.zanja else MAXIMO


## La de ese bando que ocupa justo esa zona, o null.
func igual(sim: Simulacion, datos: DatosDefensa, bando: int, zona: Rect2i) -> Defensa:
	for defensa in sim.defensas:
		if defensa.datos == datos and defensa.bando == bando and defensa.zona == zona:
			return defensa
	return null


## Si ahí se puede cavar. Una trinchera propia, unas minas ocultas y el suelo no lo impiden.
func _se_cava(sim: Simulacion, bando: int, celda: Vector2i) -> bool:
	var otra := en_celda(celda)
	return sim.mapa.esta_despejado(Rect2i(celda, Vector2i.ONE)) \
		and (otra == null or not otra.la_conoce(bando) or (otra.bando == bando and otra.datos.zanja))


## Lugares dentro de la trinchera que queda junto a ese punto, del más próximo al más lejano
## siguiendo la zanja. Vacío si no hay una que ese bando conozca.
func lugares_en_zanja(sim: Simulacion, bando: int, punto: Vector2, cerca: float) -> Array[Vector2i]:
	var primera := Vector2i.ZERO
	var mejor := cerca
	var centro := Vector2i(punto.floor())
	var alcance := ceili(cerca)
	for y in range(-alcance, alcance + 1):
		for x in range(-alcance, alcance + 1):
			var celda := centro + Vector2i(x, y)
			var lejos := punto.distance_to(Vector2(celda) + Vector2(0.5, 0.5)) - 0.5
			if lejos < mejor and _sirve_de_zanja(sim, bando, celda):
				mejor = lejos
				primera = celda
	if mejor == cerca:
		return []
	var lugares: Array[Vector2i] = [primera]
	var pasos: Dictionary[Vector2i, int] = {primera: 0}
	var i := 0
	while i < lugares.size():
		var actual := lugares[i]
		i += 1
		if pasos[actual] >= LARGO_DE_ZANJA:
			break
		for y in range(-1, 2):
			for x in range(-1, 2):
				var otra := actual + Vector2i(x, y)
				if not pasos.has(otra) and _sirve_de_zanja(sim, bando, otra):
					pasos[otra] = pasos[actual] + 1
					lugares.append(otra)
	return lugares


func _sirve_de_zanja(sim: Simulacion, bando: int, celda: Vector2i) -> bool:
	return sim.mapa.es_zanja(celda) and en_celda(celda) != null and en_celda(celda).la_conoce(bando)


## Parte de lo que cae de arriba que le llega a quien está en esa trinchera.
func en_zanja(celda: Vector2i, sin_techo := EN_ZANJA) -> float:
	var techo := techo_en(celda)
	return minf(techo.datos.deja_pasar, sin_techo) if techo and techo.datos.sobre_zanja and techo.terminada() else sin_techo


## Si una red de ese bando para lo que se lanza ahí. Se rompe al hacerlo.
func atrapar(sim: Simulacion, bando: int, lugar: Vector2) -> bool:
	for defensa in sim.defensas:
		if defensa.datos.para_drones and defensa.bando == bando and defensa.terminada() and defensa.distancia(lugar) <= VUELO_DE_RED:
			_deshacer(sim, defensa)
			return true
	return false


## Lo que impide a ese bando poner esa defensa ahí ahora, o NINGUNO.
## Una trinchera sí puede cruzar otra propia o toparse con algo: se cava solo lo que falte.
func impedimento(sim: Simulacion, datos: DatosDefensa, bando: int, zona: Rect2i) -> Simulacion.Impedimento:
	if datos.zanja:
		if _nuevas(sim, bando, zona) == 0:
			return Simulacion.Impedimento.OCUPADO
	elif not sim.mapa.esta_despejado(zona):
		return Simulacion.Impedimento.OCUPADO
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			var piso := en_celda(Vector2i(x, y))
			if datos.sobre_zanja and (piso == null or piso.bando != bando or not piso.datos.zanja or not piso.terminada()):
				return Simulacion.Impedimento.SIN_ZANJA
			var otra := _rival_de_lugar(datos, Vector2i(x, y))
			# De unas minas que no ha visto no se le dice nada.
			if otra and otra.la_conoce(bando) and not datos.zanja:
				return Simulacion.Impedimento.OCUPADO
	if datos != POZO and cuantas(sim, bando, datos) >= maximo(datos):
		return Simulacion.Impedimento.MUCHAS_DEFENSAS
	if sim.economia.suministros[bando] < datos.costo:
		return Simulacion.Impedimento.SIN_SUMINISTROS
	return Simulacion.Impedimento.NINGUNO


## Cuántas celdas de esa zona faltan por cavar y se pueden.
func _nuevas(sim: Simulacion, bando: int, zona: Rect2i) -> int:
	var suma := 0
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			var otra := en_celda(Vector2i(x, y))
			suma += int(_se_cava(sim, bando, Vector2i(x, y)) and not (otra and otra.la_conoce(bando)))
	return suma


func avanzar(sim: Simulacion) -> void:
	for unidad in sim.unidades:
		if unidad.tarea and unidad.tarea.tipo == Orden.Tipo.ATRINCHERARSE:
			if unidad.vida > 0.0:
				_cavar(sim, unidad)
		elif es_ingeniero(unidad.datos) and unidad.vida > 0.0:
			_atender(sim, unidad)
	if sim.defensas.is_empty():
		return
	Restos.desguazar(sim)
	for defensa in sim.defensas:
		if not defensa.descubierta and (sim.tick + defensa.id) % TICKS_ENTRE_BUSQUEDAS == 0:
			defensa.descubierta = _la_descubren(sim, defensa)
	for unidad in sim.unidades:
		_pisar(sim, unidad)


## Pone una que no levantó nadie: los restos de un vehículo.
func poner(sim: Simulacion, nueva: Defensa) -> void:
	nueva.id = sim.nuevo_id()
	sim.defensas.append(nueva)
	_marcar(nueva)
	_asentar(sim, nueva, true)


## Lo que tarda un ingeniero en quitarla.
static func ticks_al_quitar(defensa: Defensa) -> int:
	return Restos.TICKS_AL_DESARMAR if defensa.es_resto() else TICKS_AL_RETIRAR


## Pone una defensa en obra. Quien llame ya comprobó que cabe.
func empezar(sim: Simulacion, datos: DatosDefensa, bando: int, zona: Rect2i, autor := 0) -> Defensa:
	var nueva := Defensa.new()
	if not datos.techo:
		for celda_y in range(zona.position.y, zona.end.y):
			for celda_x in range(zona.position.x, zona.end.x):
				var celda := Vector2i(celda_x, celda_y)
				var oculta := en_celda(celda)
				if datos.zanja and not _se_cava(sim, bando, celda):
					nueva.huecos.append(celda)
				elif datos.zanja and oculta and oculta.bando == bando:
					# Ya está cavada: solo se unen.
					nueva.trabajo += datos.duracion * Simulacion.TICKS_POR_SEGUNDO / datos.largo
				elif oculta:
					# Minas del rival que nadie había visto.
					quitar(sim, oculta)
		nueva.trabajo += nueva.huecos.size() * datos.duracion * Simulacion.TICKS_POR_SEGUNDO / datos.largo
	if datos == POZO:
		_tapar_pozo_viejo(sim, bando)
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
	_marcar(nueva)
	return nueva


func terminar(sim: Simulacion, defensa: Defensa) -> void:
	defensa.trabajo = defensa.datos.duracion * Simulacion.TICKS_POR_SEGUNDO
	_asentar(sim, defensa, true)
	sim.anotar({tipo = Simulacion.Evento.DEFENSA_LISTA, id = defensa.id, bando = defensa.bando})


func quitar(sim: Simulacion, defensa: Defensa) -> void:
	sim.defensas.erase(defensa)
	_borrar(sim, defensa, defensa.celdas())
	if defensa.terminada():
		_asentar(sim, defensa, false)
	_destapar(sim, defensa.celdas())


## Los refugios que se quedaron sin trinchera debajo.
func _destapar(sim: Simulacion, celdas: Array[Vector2i]) -> void:
	for celda in celdas:
		var encima := techo_en(celda)
		if encima and encima.datos.sobre_zanja and not sim.mapa.es_zanja(celda):
			quitar(sim, encima)


## De una trinchera solo se pierde lo que quede ahí; lo demás se quita entero.
func quitar_en(sim: Simulacion, zona: Rect2i) -> void:
	for defensa: Defensa in sim.defensas.filter(func(d: Defensa) -> bool: return d.zona.intersects(zona)):
		if defensa.datos.zanja:
			_recortar(sim, defensa, defensa.celdas().filter(func(c: Vector2i) -> bool: return zona.has_point(c)))
		else:
			quitar(sim, defensa)


## Deja de ser trinchera en esas celdas. Si no le queda ninguna, desaparece.
func _recortar(sim: Simulacion, defensa: Defensa, celdas: Array[Vector2i]) -> void:
	if celdas.size() == defensa.celdas().size():
		quitar(sim, defensa)
		return
	defensa.huecos.append_array(celdas)
	_borrar(sim, defensa, celdas)
	if defensa.terminada():
		for celda in celdas:
			_allanar(sim, celda)
		_avisar_terreno(sim, defensa)
	_destapar(sim, celdas)


## Una explosión en ese lugar también daña costales y alambre.
func golpear(sim: Simulacion, lugar: Vector2, dano: float, radio := RADIO_DE_GOLPE) -> void:
	for defensa: Defensa in sim.defensas.duplicate():
		if defensa.datos.vida > 0.0 and defensa.distancia(lugar) <= radio:
			defensa.vida -= dano
			if defensa.vida > 0.0:
				continue
			if not defensa.datos.zanja:
				_deshacer(sim, defensa)
				continue
			# Se viene abajo solo donde pegó. Cavando encima se vuelve a unir.
			defensa.vida = defensa.datos.vida
			_recortar(sim, defensa, defensa.celdas().filter(func(c: Vector2i) -> bool:
				return lugar.distance_to(lugar.clamp(Vector2(c), Vector2(c) + Vector2.ONE)) <= radio))
			_anotar_caida(sim, defensa, lugar)


## Vuelve a poner en el terreno las defensas de una partida guardada.
func restaurar(sim: Simulacion) -> void:
	for defensa in sim.defensas:
		if defensa.datos.vida > 0.0 and defensa.vida <= 0.0:
			# De una partida de cuando las trincheras no se venían abajo.
			defensa.vida = defensa.datos.vida
		_marcar(defensa)
		if defensa.terminada():
			_asentar(sim, defensa, true)


## Dónde cavaría su pozo quien esté en ese punto: ahí mismo o en el suelo libre más
## próximo. En una trinchera propia no hace falta otro: es la misma celda. INF si no hay.
func lugar_de_pozo(sim: Simulacion, bando: int, punto: Vector2, tomados: Dictionary[Vector2i, bool]) -> Vector2:
	var origen := Vector2i(punto.floor())
	var mejor := Vector2.INF
	for y in range(-CERCA_DEL_POZO, CERCA_DEL_POZO + 1):
		for x in range(-CERCA_DEL_POZO, CERCA_DEL_POZO + 1):
			var celda := origen + Vector2i(x, y)
			var centro := Vector2(celda) + Vector2(0.5, 0.5)
			if tomados.has(celda) or (mejor != Vector2.INF and centro.distance_to(punto) >= mejor.distance_to(punto)):
				continue
			var ya := en_celda(celda)
			if (ya and ya.bando == bando and ya.datos.zanja) \
					or impedimento(sim, POZO, bando, Rect2i(celda, Vector2i.ONE)) == Simulacion.Impedimento.NINGUNO:
				mejor = centro
	return mejor


## Va a su lugar y cava hasta quedar dentro. Los demás no le ayudan.
func _cavar(sim: Simulacion, unidad: Unidad) -> void:
	var lugar := unidad.tarea.destino
	var celda := Vector2i(lugar.floor())
	var pozo := en_celda(celda)
	if unidad.posicion.distance_to(lugar) > 0.3:
		if not unidad.se_mueve():
			_renunciar(sim, unidad, Simulacion.Impedimento.SIN_CAMINO)
		return
	if unidad.se_mueve():
		sim.movimiento.detener(unidad)
	if pozo and pozo.bando == unidad.bando and pozo.datos.zanja and pozo.terminada():
		_cumplida(sim, unidad)
		return
	if pozo == null or pozo.bando != unidad.bando or not pozo.datos.zanja:
		var zona := Rect2i(celda, Vector2i.ONE)
		var motivo := impedimento(sim, POZO, unidad.bando, zona)
		if motivo != Simulacion.Impedimento.NINGUNO:
			_renunciar(sim, unidad, motivo)
			return
		pozo = empezar(sim, POZO, unidad.bando, zona, unidad.id)
	var pelea := unidad.objetivo != 0 or unidad.esta_suprimida()
	unidad.labora = 0 if pelea else pozo.id
	pozo.trabajo += Escalafon.rapidez_al_atender(unidad) * (CAVAR_PELEANDO if pelea else 1.0)
	if pozo.terminada():
		terminar(sim, pozo)
		_cumplida(sim, unidad)


## Con demasiados, se pierde el más viejo en el que no haya nadie.
func _tapar_pozo_viejo(sim: Simulacion, bando: int) -> void:
	var suyos := sim.defensas.filter(func(d: Defensa) -> bool: return d.bando == bando and d.datos == POZO)
	if suyos.size() < POZOS:
		return
	for pozo: Defensa in suyos:
		if not sim.unidades.any(func(u: Unidad) -> bool: return Vector2i(u.posicion.floor()) == pozo.zona.position):
			quitar(sim, pozo)
			return


## Lo que hace un ingeniero en este tick.
func _atender(sim: Simulacion, unidad: Unidad) -> void:
	if unidad.tarea:
		match unidad.tarea.tipo:
			Orden.Tipo.FORTIFICAR:
				_fortificar(sim, unidad)
			Orden.Tipo.RETIRAR:
				_cumplir_retiro(sim, unidad)
			Orden.Tipo.REPARAR:
				if sim.puente(unidad.tarea.objetivo):
					_reparar_puente(sim, unidad)
				else:
					_reparar_edificio(sim, unidad)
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
	if unidad.labora < 0:
		# Por su cuenta va a un edificio, y lo deja en cuanto hay que pelear.
		var edificio := sim.edificio(unidad.labora)
		if edificio == null or not edificio.le_falta() or unidad.objetivo != 0 or not _trabaja_en(sim, unidad, edificio):
			_volver(sim, unidad)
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
	var defensa := igual(sim, datos, unidad.bando, zona)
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


func _reparar_edificio(sim: Simulacion, unidad: Unidad) -> void:
	var edificio := sim.edificio(unidad.tarea.objetivo)
	if edificio == null or not edificio.le_falta():
		_cumplida(sim, unidad)
	elif not _trabaja_en(sim, unidad, edificio):
		_renunciar(sim, unidad, Simulacion.Impedimento.SIN_CAMINO)


## Un tick de trabajo en un edificio propio: apura la obra o repara. Devuelve falso si no hay
## por dónde llegar a él.
func _trabaja_en(sim: Simulacion, unidad: Unidad, edificio: Edificio) -> bool:
	if unidad.posicion.distance_to(edificio.fachada(unidad.posicion)) > ALCANCE:
		return unidad.se_mueve()
	if unidad.se_mueve():
		sim.movimiento.detener(unidad)
	unidad.labora = edificio.id
	unidad.mirando = unidad.posicion.direction_to(edificio.centro())
	var rapidez := Escalafon.rapidez_al_atender(unidad)
	if edificio.terminado():
		edificio.vida = minf(edificio.vida + REPARACION_EDIFICIO * Simulacion.DURACION_TICK * rapidez, edificio.datos.vida)
	else:
		sim.economia.construir(sim, edificio, AYUDA_EN_OBRA * rapidez)
	return true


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
	if defensa.retiro >= ticks_al_quitar(defensa):
		quitar(sim, defensa)
		if defensa.es_resto():
			Restos.aprovechar(sim, defensa, unidad)
		elif defensa.bando != unidad.bando:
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
	if unidad.objetivo != 0 or unidad.camina() or unidad.dentro:
		return
	var mejor := 0
	var edificio: Edificio = null
	var cerca := ALCANCE if unidad.mantener else RADIO
	for defensa in sim.defensas:
		var lejos := defensa.distancia(unidad.ancla)
		if lejos <= cerca and _tiene_trabajo(defensa, unidad.bando):
			mejor = defensa.id
			cerca = lejos
	for suyo in sim.edificios:
		var lejos := suyo.fachada(unidad.ancla).distance_to(unidad.ancla)
		if suyo.bando == unidad.bando and lejos <= cerca and suyo.le_falta():
			mejor = suyo.id
			edificio = suyo
			cerca = lejos
	if mejor == 0 or sim.unidades.any(func(u: Unidad) -> bool: return u.bando != unidad.bando \
			and sim.es_visible(u) and u.posicion.distance_to(unidad.posicion) < PELIGRO):
		return
	unidad.labora = mejor
	if edificio and unidad.posicion.distance_to(edificio.fachada(unidad.posicion)) > ALCANCE:
		_ir_junto_a(sim, unidad, edificio)


static func _ir_junto_a(sim: Simulacion, unidad: Unidad, edificio: Edificio) -> void:
	var rutas := sim.rutas_de(unidad.datos)
	var celda := rutas.celda_cercana(edificio.fachada(unidad.posicion), rutas.zona(Vector2i(unidad.posicion.floor())), {})
	if celda != BuscadorRutas.NINGUNA:
		sim.movimiento.ir_a(unidad, Vector2(celda) + Vector2(0.5, 0.5))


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
	elif defensa.datos.aplastable and (unidad.datos.aplasta if defensa.es_resto() else unidad.datos.blindado):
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
		Cortinas.revisar(sim, unidad, unidad.posicion, dano)
		unidad.sin_remedio = unidad.vida <= 0.0
		unidad.supresion = 1.0
		unidad.bajo_fuego_en = sim.tick
	if defensa.cargas.is_empty():
		quitar(sim, defensa)


func _deshacer(sim: Simulacion, defensa: Defensa) -> void:
	quitar(sim, defensa)
	_anotar_caida(sim, defensa, defensa.centro())


static func _anotar_caida(sim: Simulacion, defensa: Defensa, lugar: Vector2) -> void:
	sim.anotar({tipo = Simulacion.Evento.DEFENSA_CAE, id = defensa.id, bando = defensa.bando,
		lugar = lugar, a_la_vista = defensa.la_conoce(0)})


func _marcar(defensa: Defensa) -> void:
	cambios += 1
	var donde := _techos if defensa.datos.techo else _de_celda
	for celda in defensa.celdas():
		if not donde.has(celda):
			donde[celda] = defensa


## Deja libres esas celdas o, si otra trinchera pasaba por ahí, se las deja a ella.
func _borrar(sim: Simulacion, defensa: Defensa, celdas: Array[Vector2i]) -> void:
	cambios += 1
	var donde := _techos if defensa.datos.techo else _de_celda
	for celda in celdas:
		if donde.get(celda) != defensa:
			continue
		donde.erase(celda)
		for otra in sim.defensas:
			if otra != defensa and otra.datos.techo == defensa.datos.techo and otra.ocupa(celda):
				donde[celda] = otra
				break


## Esa celda vuelve a ser suelo, salvo que otra trinchera terminada pase por ahí.
func _allanar(sim: Simulacion, celda: Vector2i) -> void:
	for otra in sim.defensas:
		if not otra.datos.techo and otra.ocupa(celda) and otra.terminada():
			sim.mapa.fortificar(Rect2i(celda, Vector2i.ONE), otra.datos)
			return
	sim.mapa.fortificar(Rect2i(celda, Vector2i.ONE), null)


## Cambia el terreno, o lo deja como estaba. Lo que va por encima no lo toca.
func _asentar(sim: Simulacion, defensa: Defensa, puesta: bool) -> void:
	if defensa.datos.techo:
		return
	for celda in defensa.celdas():
		if puesta:
			sim.mapa.fortificar(Rect2i(celda, Vector2i.ONE), defensa.datos)
		else:
			_allanar(sim, celda)
	_avisar_terreno(sim, defensa)


func _avisar_terreno(sim: Simulacion, defensa: Defensa) -> void:
	sim.rutas.pesar(defensa.zona)
	if defensa.datos.freno_vehiculos < 1.0:
		_frenar_vehiculos(sim, defensa.zona.grow(1).intersection(Rect2i(0, 0, sim.mapa.ancho, sim.mapa.alto)))
	sim.ia_soldado.olvidar_sitios()
	sim.iniciativa.olvidar_sitios()


## Un vehículo es más ancho que una celda: también cuentan las de al lado.
func _frenar_vehiculos(sim: Simulacion, zona: Rect2i) -> void:
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			var cuanto := 1.0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var cerca := en_celda(Vector2i(x + dx, y + dy))
					if cerca and cerca.terminada():
						cuanto = minf(cuanto, cerca.datos.freno_vehiculos)
			sim.mapa.frenar_vehiculos(Vector2i(x, y), cuanto)
	sim.rutas_vehiculo.pesar(zona)
	sim.rutas_tanque.pesar(zona)
